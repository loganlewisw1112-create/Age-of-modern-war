extends "res://tests/test_base.gd"
## B-077 (A34): with hi-def art on, a moving vehicle on a bunker floor is the owner's hi-def frame, drawn once, crisp and opaque. The bunker
## view drew the HD12 frame (2x texels, mipmaps, linear filtering) as it was: at the view's scale (0.75 on a 1600x900 window) the GPU blended
## two mip levels of straight-alpha averages, so tracks, collar and edges let the floor through and every edge got a soft second outline.
## The screen is modelled from what the view draws (texture, filter, rect, the view's scale and whole-pixel position): an unfiltered texture
## is sampled at the texel under each pixel's centre, a mipmapped linear one trilinearly (the GPU's rule; tmp/fx35/gpu_check.log has the real
## GPU's counts for the same frames). Every texel that is opaque in the source frame must land on a pixel that is opaque on screen.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")

const VIEW := "res://presentation/view/under_floor_view.gd"
const SCALES := [0.75, 1.25]   # the films' scale (1600x900) and a larger window's
const DEFS := ["a_mb_leviathan", "a_mb_atlas", "ifv"]


## The view script; FLOOR_HD_VIEW names another copy (the fail-first run on an older view in a scratch folder).
func _view_script():
	var p := OS.get_environment("FLOOR_HD_VIEW")
	return load(p if p != "" else VIEW)


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


## A practice bunker with the IFV on B1 and a Leviathan and an Atlas each on the first floor that takes it, every vehicle driving (an order
## that is not "hold"), and a view on the bunker at `view_scale`.
func _fixture(view_scale: float) -> Dictionary:
	var w := make_world({"network13": true})
	var e := _entrance(w, 0)
	if e.is_empty():
		return {}
	Understrike.setup_practice(w, e)
	for def in ["a_mb_leviathan", "a_mb_atlas"]:
		var parked := false
		for fl in e.understrike_floors:
			if not parked:
				parked = not Understrike.park_practice_vehicle(w, e, fl, def).is_empty()
		check(parked, "a %s parked in the bunker" % def)
	for fl in e.understrike_floors:
		for u in fl.get("vehicles", []):
			u.uorder = {"type": "move", "target": Vector2(4, 4), "floor_id": int(fl.id), "path": []}
	var v: Node2D = _view_script().new()
	v.mv = {"_world": w}
	v.entrance_id = int(e.id)
	v.floor_index = 0
	v._scale = view_scale
	v.scale = Vector2(view_scale, view_scale)
	v.position = Vector2(37, 21)   # whole pixels, as _fit leaves it
	return {"w": w, "e": e, "view": v}


## What the view draws for `slot`: its unit_pictures, or for a view without them (G12 and HEAD before B-077) the sprite's texture at
## anchor + offset, which is what that _draw_unit drew.
func _pictures(v: Node2D, slot: Dictionary) -> Dictionary:
	if v.has_method("unit_pictures"):
		return v.unit_pictures(slot)
	var u: Dictionary = slot.unit
	var spr: Dictionary = ArtCatalog.entity_sprite({"id": int(u.id), "def": String(u.def), "kind": "unit", "facing": float(slot.facing),
		"moving": bool(slot.get("moving", false)), "firing": 0, "boring": String(slot.get("boring", ""))}, Color(0.5, 0.7, 0.9), v._t)
	var anchor: Vector2 = v.iso(slot.cell.x, slot.cell.y, float(slot.get("z", 0.0)))
	var out := {"texture": spr.texture, "at": anchor + (spr.offset as Vector2), "size": (spr.texture as Texture2D).get_size(), "flip": false,
		"sprite": spr, "hd": spr.has("hd")}
	var s12 = spr.get("spin")
	if s12 is Dictionary:
		out["spin"] = {"texture": s12.texture, "at": anchor + (s12.offset as Vector2), "size": (s12.texture as Texture2D).get_size(), "flip": false}
	return out


## Level 0 (and the mip chain) of a texture as RGBA8 images: [level0, level1, ...].
func _levels(tex: Texture2D) -> Array:
	var img: Image = (tex as CanvasTexture).diffuse_texture.get_image() if tex is CanvasTexture else tex.get_image()
	if img == null or img.is_empty():
		return []
	img = img.duplicate()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var out: Array = []
	var w := img.get_width()
	var h := img.get_height()
	var d := img.get_data()
	for l in img.get_mipmap_count() + 1:
		var ofs := img.get_mipmap_offset(l)
		out.append(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d.slice(ofs, ofs + w * h * 4)))
		w = maxi(1, w / 2)
		h = maxi(1, h / 2)
	return out


func _bilinear_a(img: Image, uv: Vector2) -> float:
	var p := uv * Vector2(img.get_size()) - Vector2(0.5, 0.5)
	var x0 := floori(p.x)
	var y0 := floori(p.y)
	var fx := p.x - x0
	var fy := p.y - y0
	var a := 0.0
	for k in 4:
		var x := clampi(x0 + (k % 2), 0, img.get_width() - 1)
		var y := clampi(y0 + (k / 2), 0, img.get_height() - 1)
		a += img.get_pixel(x, y).a * (fx if k % 2 == 1 else 1.0 - fx) * (fy if k / 2 == 1 else 1.0 - fy)
	return a


## Alpha on screen at the centre of pixel `px` for a picture drawn on screen rect `sr` from `levels` of `tex`.
func _screen_a(tex: Texture2D, levels: Array, sr: Rect2, px: Vector2i) -> float:
	var uv := (Vector2(px) + Vector2(0.5, 0.5) - sr.position) / sr.size
	var l0: Image = levels[0]
	var filtered := tex is CanvasTexture and (tex as CanvasTexture).texture_filter in [CanvasItem.TEXTURE_FILTER_LINEAR, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS]
	if not filtered:   # the view's own filter: nearest, no mipmaps
		var t := Vector2i((uv * Vector2(l0.get_size())).floor())
		if t.x < 0 or t.y < 0 or t.x >= l0.get_width() or t.y >= l0.get_height():
			return 0.0
		return l0.get_pixelv(t).a
	var lod := 0.0
	if (tex as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		lod = clampf(log(float(l0.get_width()) / sr.size.x) / log(2.0), 0.0, float(levels.size() - 1))
	var lo := floori(lod)
	var hi := mini(lo + 1, levels.size() - 1)
	return lerpf(_bilinear_a(levels[lo], uv), _bilinear_a(levels[hi], uv), lod - lo)


## [source-opaque texels, of them on a pixel that is not opaque] for one picture whose source frame is `src_tex`.
func _coverage(v: Node2D, pic: Dictionary, src_tex: Texture2D) -> Array:
	var src_levels := _levels(src_tex)
	var drawn := _levels(pic.texture)
	if src_levels.is_empty() or drawn.is_empty():
		return [0, 0]
	var src: Image = src_levels[0]
	var sz: Vector2 = pic.size
	var sr := Rect2(v.position + (pic.at as Vector2) * v._scale, sz * v._scale)
	var need := 0
	var miss := 0
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a < 0.99:
				continue
			var u := (x + 0.5) / src.get_width()
			if bool(pic.flip):
				u = 1.0 - u
			var px := Vector2i((sr.position + Vector2(u, (y + 0.5) / src.get_height()) * sr.size).floor())
			need += 1
			if _screen_a(pic.texture, drawn, sr, px) < 0.99:
				miss += 1
	return [need, miss]


func test_a_moving_vehicle_on_the_floor_is_its_hd_frame_opaque_on_screen_and_drawn_once() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	for view_scale in SCALES:
		var f := _fixture(view_scale)
		if not check(not f.is_empty(), "fixture at %.2f" % view_scale):
			continue
		var v: Node2D = f.view
		var slots: Array = []
		for fl in f.e.understrike_floors:
			v.floor_index = (f.e.understrike_floors as Array).find(fl)
			var on_floor: Array = v._unit_slots(fl)
			# drawn once: each unit on the floor has one slot (one body picture, plus its spin layer, per slot: _draw_unit)
			var seen := {}
			for s in on_floor:
				seen[int(s.unit.id)] = int(seen.get(int(s.unit.id), 0)) + 1
			for u in fl.get("vehicles", []):
				check_eq(int(seen.get(int(u.id), 0)), 1, "%.2f: %s is listed to be drawn once on its floor" % [view_scale, u.def])
			slots.append_array(on_floor)
		for def in DEFS:
			var slot := {}
			for s in slots:
				if String(s.unit.def) == def:
					slot = s
			if not check(not slot.is_empty() and bool(slot.get("moving", false)), "%.2f: a moving %s on the floor" % [view_scale, def]):
				continue
			for turn in [0.0, PI]:
				var sl: Dictionary = slot.duplicate()
				sl.facing = float(slot.facing) + turn
				var pics := _pictures(v, sl)
				if not check(not pics.is_empty(), "%.2f %s: has a picture" % [view_scale, def]):
					continue
				var spr: Dictionary = pics.sprite
				if def != "ifv":
					check(spr.has("hd"), "%.2f %s: the source is the hi-def frame (HD on)" % [view_scale, def])
				var parts := [[pics, spr.texture]]
				if pics.has("spin"):
					parts.append([pics.spin, spr.spin.texture])
				for pn in parts.size():
					var part: Array = parts[pn]
					var pic: Dictionary = part[0]
					var drawn: Texture2D = pic.texture
					var cov := _coverage(v, pic, part[1])
					# a body has hundreds of solid texels; a spin layer seen from behind the machine only a few (110 for the Leviathan's cutter)
					check(cov[0] > (200 if pn == 0 else 0), "%.2f %s facing %.2f%s: the source frame has solid texels (%d)" % [view_scale, def, sl.facing, " spin" if pn > 0 else "", cov[0]])
					check_eq(cov[1], 0, "%.2f %s facing %.2f%s: source-opaque texels on a pixel that is not opaque on screen (of %d)" % [
						view_scale, def, sl.facing, " spin" if pn > 0 else "", cov[0]])
					# crisp: unfiltered, and where it is a rebuilt frame one texel per screen pixel on the pixel grid
					check(not (drawn is CanvasTexture), "%.2f %s: drawn unfiltered like the hall, not the mipmapped linear frame" % [view_scale, def])
					var spx: Vector2 = (pic.size as Vector2) * v._scale
					if drawn != part[1] and Vector2(drawn.get_size()).x < spx.x + 0.01:
						check(spx.is_equal_approx(Vector2(drawn.get_size())), "%.2f %s: %s texels for %s screen pixels" % [view_scale, def, drawn.get_size(), spx])
						var at_px: Vector2 = v.position + (pic.at as Vector2) * v._scale
						check(at_px.is_equal_approx(at_px.round()), "%.2f %s: on the pixel grid (%s)" % [view_scale, def, at_px])
		v.free()
	ArtCatalog.hd_on = was


## The surface keeps its own path: entity_sprite still gives the hi-def frame as it was (the CanvasTexture with mipmaps, linear filtering).
func test_the_surface_frame_is_unchanged() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	var spr: Dictionary = ArtCatalog.entity_sprite({"id": 5, "def": "a_mb_leviathan", "kind": "unit", "facing": 0.6, "moving": true, "firing": 0, "boring": ""}, Color(0.5, 0.7, 0.9), 0.3)
	check(spr.texture is CanvasTexture and (spr.texture as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		"entity_sprite's hi-def frame is the linear, mipmapped CanvasTexture")
	check_eq(int(spr.get("hd", 0)), 2, "it reports k = 2")
	ArtCatalog.hd_on = was


## B-079: every facing of the Leviathan, the Atlas and the IFV, still, driving and (the borers) boring, is drawn on the bunker floor as the frame of
## its own sheet row: a picture at the sheet's frame size, opaque wherever the source is, the same texture floor_frame gives for that source (no cache
## mix-up between frames), a different picture for each of the eight rows, and the spin layer at the body's anchor.
func test_every_facing_of_the_leviathan_atlas_and_ifv_is_its_own_solid_frame_in_the_bunker_view() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	var f := _fixture(0.75)
	if check(not f.is_empty(), "fixture"):
		var v: Node2D = f.view
		var slots: Array = []
		for fl in f.e.understrike_floors:
			slots.append_array(v._unit_slots(fl))
		for def in DEFS:
			var base := {}
			for s in slots:
				if String(s.unit.def) == def:
					base = s
			if not check(not base.is_empty(), "a %s on a floor" % def):
				continue
			ArtCatalog.load_all()
			var spec: Dictionary = ArtCatalog._man.get("vehicles", {}).get(def, {})
			var states := [["still", false, ""], ["driving", true, ""]]
			if def != "ifv":
				states.append(["boring", false, "up"])
			for st in states:
				var sigs := {}
				for k in 8:
					var sl: Dictionary = base.duplicate()
					sl.facing = float(k) * PI * 0.25 - PI
					sl.moving = bool(st[1])
					sl.boring = String(st[2])
					var tag := "%s %s facing %.2f" % [def, st[0], sl.facing]
					var pics: Dictionary = v.unit_pictures(sl)
					if not check(not pics.is_empty() and pics.texture != null, "%s: has a picture" % tag):
						continue
					var spr: Dictionary = pics.sprite
					check(Vector2(pics.size).distance_to(Vector2(float(spec.fw), float(spec.fh))) < 1.5, "%s: drawn at the sheet's frame size %s (got %s)" % [tag, Vector2(spec.fw, spec.fh), pics.size])
					check(pics.texture == v.floor_frame(spr.texture, v._scale).texture, "%s: the texture floor_frame keeps for this source" % tag)
					var cov := _coverage(v, pics, spr.texture)
					check(cov[0] > 200, "%s: the source frame has solid texels (%d)" % [tag, cov[0]])
					check_eq(cov[1], 0, "%s: source-opaque texels on a pixel that is not opaque on screen (of %d)" % [tag, cov[0]])
					if pics.has("spin"):
						var want: Vector2 = v._on_grid(Vector2(pics.anchor) + Vector2(spr.spin.offset))
						check(Vector2(pics.spin.at).is_equal_approx(want), "%s: the spin layer at the body's anchor (%s, want %s)" % [tag, pics.spin.at, want])
					var img: Image = (pics.texture as Texture2D).get_image()
					sigs[k] = hash(img.get_data()) if img != null else 0
				var distinct := {}
				for k in sigs:
					distinct[sigs[k]] = true
				check_eq(distinct.size(), 8, "%s %s: eight facings, eight different pictures" % [def, st[0]])
		v.free()
	ArtCatalog.hd_on = was


# ---------------------------------------------------------------- B-080: the rebuild off the frame
const MIXED := ["a_mb_delver", "a_mb_wraith", "a_mb_titan", "a_ugv"]   # parked next to the fixture's Leviathan, Atlas and IFV


## The B-077 rebuild as it was before B-080 (float sums over every texel): the reference the faster _reduce_solid must match byte for byte.
func _reduce_old(src: Image, px: Vector2i) -> PackedByteArray:
	var sw := src.get_width()
	var sh := src.get_height()
	var d := src.get_data()
	var n := px.x * px.y
	var acc := PackedFloat32Array()
	acc.resize(n * 4)
	var top := PackedByteArray()
	top.resize(n)
	var i := 0
	for y in sh:
		var row := mini(int((y + 0.5) * px.y / sh), px.y - 1) * px.x
		for x in sw:
			var a := d[i + 3]
			if a > 0:
				var o := row + mini(int((x + 0.5) * px.x / sw), px.x - 1)
				acc[o * 4] += d[i] * a
				acc[o * 4 + 1] += d[i + 1] * a
				acc[o * 4 + 2] += d[i + 2] * a
				acc[o * 4 + 3] += a
				top[o] = maxi(top[o], a)
			i += 4
	var res := PackedByteArray()
	res.resize(n * 4)
	for o in n:
		var s := acc[o * 4 + 3]
		if s > 0.0:
			for c in 3:
				res[o * 4 + c] = mini(255, int(acc[o * 4 + c] / s + 0.5))
			res[o * 4 + 3] = top[o]
	return res


## Sample sources: hi-def frames of four defs (first and last sheet frame, three rows) and the IFV's pixel-art frames (no hi-def sheet).
func _samples() -> Array:
	ArtCatalog.load_all()
	var out: Array = []
	for def in ["a_mb_leviathan", "a_mb_atlas", "a_timber_harwarder", "m_goliath", "ifv"]:
		var spec: Dictionary = ArtCatalog._man.get("vehicles", {}).get(def, {})
		if not check(not spec.is_empty(), "%s has a sheet" % def):
			continue
		var nf := (spec.frames as Array).size()
		for fi in [0, nf - 1]:
			for row in [0, 3, 5]:
				var s: Dictionary = ArtCatalog.hd_sprite(spec, Color(0.5, 0.7, 0.9), fi, row) if def != "ifv" else ArtCatalog._sheet_sprite(spec, Color(0.5, 0.7, 0.9), fi, row)
				if check(not s.is_empty(), "%s frame %d row %d has a picture" % [def, fi, row]):
					out.append(["%s f%d r%d" % [def, fi, row], s.texture])
	return out


## Pumps `v` as _process does, a frame every 5 ms, until no rebuild is queued or running (at most `frames`). The frames it took.
func _pump_until_done(v: Node2D, frames: int) -> int:
	for f in frames:
		v._pump_floor_frames()
		if v._ff_queue.is_empty() and v._ff_running.is_empty():
			return f
		OS.delay_msec(5)
	return frames


func test_a_queued_floor_frame_is_the_synchronous_one_byte_for_byte() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	var v: Node2D = _view_script().new()
	if check(v.has_method("_pump_floor_frames"), "the view rebuilds floor frames off the frame (B-080)"):
		var samples := _samples()
		check(samples.size() >= 30, "sampled %d frames" % samples.size())
		for view_scale in SCALES:
			v._scale = view_scale
			for smp in samples:
				var tex: Texture2D = smp[1]
				var key := [tex.get_instance_id(), view_scale]
				if not v._ff_direct(tex, view_scale).is_empty():   # pixel art at 1x and up: drawn as it is, nothing to rebuild or queue
					check(v._ff_live(tex, view_scale).texture == tex and v._ff_queue.is_empty(), "%s at %.2f: drawn as it is" % [smp[0], view_scale])
					continue
				v._hd_floor.erase(key)
				var sync: Dictionary = v.floor_frame(tex, view_scale)
				var sync_bytes: PackedByteArray = (sync.texture as Texture2D).get_image().get_data()
				v._hd_floor.erase(key)
				check(v._ff_live(tex, view_scale).is_empty(), "%s at %.2f: not built yet, queued (not built in the frame)" % [smp[0], view_scale])
				check(not v._hd_floor.has(key), "%s at %.2f: nothing built on the main thread by the lookup" % [smp[0], view_scale])
				check(_pump_until_done(v, 400) < 400, "%s at %.2f: the queued rebuild finished" % [smp[0], view_scale])
				var q: Dictionary = v._ff_live(tex, view_scale)
				if not check(not q.is_empty(), "%s at %.2f: installed by the pump" % [smp[0], view_scale]):
					continue
				check(Vector2(q.size).is_equal_approx(Vector2(sync.size)), "%s at %.2f: same size (%s, %s)" % [smp[0], view_scale, q.size, sync.size])
				check((q.texture as Texture2D).get_image().get_data() == sync_bytes, "%s at %.2f: queued frame equals the synchronous one byte for byte" % [smp[0], view_scale])
				# and both equal the rebuild as it was before B-080
				var src: Image = ((tex as CanvasTexture).diffuse_texture if tex is CanvasTexture else tex).get_image().duplicate()
				src.clear_mipmaps()
				src.convert(Image.FORMAT_RGBA8)
				var px := Vector2i(maxi(1, roundi(tex.get_size().x * view_scale)), maxi(1, roundi(tex.get_size().y * view_scale)))
				if px.x < src.get_width() and px.y < src.get_height():
					check(_reduce_old(src, px) == sync_bytes, "%s at %.2f: equal to the pre-B-080 rebuild byte for byte" % [smp[0], view_scale])
	v.free()
	ArtCatalog.hd_on = was


## B-083: the worker's output holder is the only thing it writes; the job and the task ids are never changed under it.
func test_floor_frame_jobs_share_nothing_the_worker_resizes_and_every_task_is_waited_once() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	var v: Node2D = _view_script().new()
	if check(v.has_method("_ff_wait"), "the view waits for tasks in one place (B-083)"):
		var jobs: Array = []
		var samples := _samples()
		v._scale = SCALES[0]
		var want := {}
		for smp in samples:
			var tex: Texture2D = smp[1]
			if not v._ff_direct(tex, SCALES[0]).is_empty():
				continue
			var key := [tex.get_instance_id(), SCALES[0]]
			v._hd_floor.erase(key)
			var sync: Dictionary = v.floor_frame(tex, SCALES[0])
			want[key] = (sync.texture as Texture2D).get_image().get_data()
			v._hd_floor.erase(key)
			v._ff_want(tex, SCALES[0], true)
		check(want.size() >= 10, "%d rebuilds queued" % want.size())
		var job_keys := {}
		var res_keys := {}
		var seen_running := {}
		var ids := {}
		var frames := 0
		while frames < 2000 and not (v._ff_queue.is_empty() and v._ff_running.is_empty()):
			v._pump_floor_frames()
			for job in v._ff_running:
				var jid := int(job.id)
				if not job_keys.has(jid):
					job_keys[jid] = (job.keys() as Array).duplicate()
					res_keys[jid] = (job.res.keys() as Array).duplicate()
				check(job.keys() == job_keys[jid] and job.res.keys() == res_keys[jid], "job %d: no key added to the job or its holder while running" % jid)
				check(v._ff_tasks.has(jid) and not job.has("task"), "job %d: its task id is in the main thread's map only" % jid)
				ids[jid] = int(v._ff_tasks[jid])
				if not seen_running.has(jid):
					seen_running[jid] = true
					check(not v._hd_floor.has(job.key) or want.has(job.key), "job %d: nothing read yet" % jid)
					check(not v._ff_waited.has(ids[jid]), "job %d: not waited before it is running" % jid)
			frames += 1
			OS.delay_msec(2)
		check(frames < 2000, "the pump finished the queue (%d frames)" % frames)
		check(seen_running.size() >= 10, "%d jobs went through the pool" % seen_running.size())
		var waited: Array = v._ff_waited.duplicate()
		waited.sort()
		var task_ids: Array = ids.values()
		task_ids.sort()
		check(waited == task_ids, "every task id waited on, once each (%d waited, %d started)" % [waited.size(), task_ids.size()])
		var dup := {}
		for w in waited:
			dup[w] = true
		check(dup.size() == waited.size(), "no task id waited twice")
		check(v._ff_tasks.is_empty(), "no task id left over")
		for jid in job_keys:
			check(job_keys[jid].has("res") and not job_keys[jid].has("image") and not job_keys[jid].has("out_size"), "job %d: results only in the holder" % jid)
			check(res_keys[jid] == ["image", "out_size"], "job %d: the holder's key set is the same before and after the run" % jid)
		for key in want:
			var got: Dictionary = v._hd_floor.get(key, {})
			if check(not got.is_empty(), "frame %s installed" % [key]):
				check((got.texture as Texture2D).get_image().get_data() == want[key], "frame %s: byte-identical to the synchronous floor_frame" % [key])
	v.free()
	ArtCatalog.hd_on = was


## The hi-def frames ArtCatalog has built are found by the key _ff_prefetch reads (a changed key would silently stop the prefetch).
func test_the_prefetch_finds_the_frames_art_catalog_built() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	var v: Node2D = _view_script().new()
	if check(v.has_method("_ff_art_key"), "the view prefetches (B-080)"):
		ArtCatalog.load_all()
		var spec: Dictionary = ArtCatalog._man.vehicles["a_mb_atlas"]
		var col := Color(0.25, 0.5, 0.75)
		for fr in [[0, 0], [2, 6]]:
			var s: Dictionary = ArtCatalog.hd_sprite(spec, col, fr[0], fr[1])
			check(s.texture == ArtCatalog._hdf.get(v._ff_art_key(spec.hd, col, fr[0], fr[1])), "frame %d row %d: found under the prefetch key" % fr)
	v.free()
	ArtCatalog.hd_on = was


## On entering a mixed bunker floor with no frame rebuilt yet, no frame spends more than 4 ms of main-thread time on floor-frame work (the
## lookups of every picture drawn plus the pump); until a picture is ready the frame's own level 0 is drawn unfiltered (no mipmaps: no ghost);
## every picture is ready within a few frames and is then floor_frame's; the queue, the jobs running and the cache stay within their limits.
func test_entering_a_mixed_bunker_floor_spends_under_4_ms_a_frame_on_floor_frames() -> void:
	var was: bool = ArtCatalog.hd_on
	ArtCatalog.hd_on = true
	var f := _fixture(0.75)
	if check(not f.is_empty(), "fixture") and check(f.view.has_method("_pump_floor_frames"), "the view rebuilds floor frames off the frame (B-080)"):
		var v: Node2D = f.view
		var parked := 0
		for def in MIXED:
			for fl in f.e.understrike_floors:
				if not Content.unit(def).is_empty() and Understrike.park_practice_vehicle(f.w, f.e, fl, def).size() > 0:
					parked += 1
					break
		var slots: Array = []
		for fl in f.e.understrike_floors:
			slots.append_array(v._unit_slots(fl))
		var hd := 0
		for i in slots.size():
			slots[i].facing = float(i) * 0.7   # mixed facings
			var pics: Dictionary = v.unit_pictures(slots[i])   # builds the art (ArtCatalog's cost, not floor work) and each floor frame
			hd += 1 if bool(pics.get("hd", false)) else 0
		check(hd >= 4, "a mixed bunker: %d vehicles with hi-def frames (%d slots, %d extra parked)" % [hd, slots.size(), parked])
		v._hd_floor.clear()   # entering with no floor frame built
		v.set_floor(0)
		var worst := 0
		var stand_ins := 0
		var ready := -1
		for fr in 200:
			v._pump_floor_frames()
			var pending := 0
			for sl in slots:
				var pics: Dictionary = v.unit_pictures(sl, true)
				if bool(pics.get("pending", false)):
					pending += 1
					var spr: Dictionary = pics.sprite
					var level0: Texture2D = (spr.texture as CanvasTexture).diffuse_texture if spr.texture is CanvasTexture else spr.texture
					check(pics.texture == level0 and not (pics.texture is CanvasTexture), "%s: the stand-in is the frame's level 0, unfiltered" % sl.unit.def)
				elif ready >= 0:
					check(pics.texture == v.floor_frame(pics.sprite.texture, v._scale).texture, "%s: ready, floor_frame's picture" % sl.unit.def)
			worst = maxi(worst, int(v.ff_usec))
			stand_ins += pending
			check(v._ff_queue.size() <= v.FF_QUEUE and v._ff_running.size() <= v.FF_RUNNING and v._hd_floor.size() <= v.FF_CACHE,
				"frame %d: queue %d, running %d, cache %d within limits" % [fr, v._ff_queue.size(), v._ff_running.size(), v._hd_floor.size()])
			if pending == 0 and ready < 0:
				ready = fr
			if ready >= 0 and fr > ready and v._ff_queue.is_empty() and v._ff_running.is_empty():
				break
			OS.delay_msec(10)
		check(stand_ins > 0, "the floor was entered with frames to rebuild (%d stand-in draws)" % stand_ins)
		check(ready >= 0 and ready <= 30, "every picture ready within 30 frames (frame %d)" % ready)
		check(worst <= 4000, "worst frame %.2f ms of floor-frame work (limit 4 ms)" % [worst / 1000.0])
		print("B-080 entry: worst frame %.2f ms of floor-frame work, all %d pictures ready at frame %d, %d stand-in draws" % [worst / 1000.0, slots.size(), ready, stand_ins])
		v.free()
	ArtCatalog.hd_on = was


## The rebuilt-frame cache keeps at most FF_CACHE frames, dropping the oldest (it used to empty itself at 401).
func test_the_floor_frame_cache_stays_bounded() -> void:
	var v: Node2D = _view_script().new()
	if check(v.get("FF_CACHE") != null, "the view has a cache limit"):
		v._hd_floor.clear()
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 0, 0, 1))
		var texs: Array = []
		for i in int(v.FF_CACHE) + 20:
			var t := ImageTexture.create_from_image(img)
			texs.append(t)
			v.floor_frame(t, 0.5)
		check_eq(v._hd_floor.size(), int(v.FF_CACHE), "cache size after %d frames" % texs.size())
		check(v._hd_floor.has([(texs[-1] as Texture2D).get_instance_id(), 0.5]), "the newest frame is kept")
		check(not v._hd_floor.has([(texs[0] as Texture2D).get_instance_id(), 0.5]), "the oldest frame is dropped")
		v._hd_floor.clear()
	v.free()


## The queue is bounded and a picture wanted now goes first, also when it was already waiting as prefetch.
func test_the_rebuild_queue_is_bounded_and_wanted_pictures_go_first() -> void:
	var v: Node2D = _view_script().new()
	if check(v.has_method("_ff_want"), "the view queues rebuilds (B-080)"):
		v._hd_floor.clear()
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 1, 0, 1))
		var texs: Array = []
		for i in int(v.FF_QUEUE) + 10:
			texs.append(ImageTexture.create_from_image(img))
			v._ff_want(texs[-1], 0.5, false)   # prefetch
		check_eq(v._ff_queue.size(), int(v.FF_QUEUE), "prefetch beyond the limit is dropped")
		v._ff_want(texs[40], 0.5, true)
		check(v._ff_queue[0][0] == texs[40], "a waiting prefetch wanted now goes first")
		check_eq(v._ff_queue.size(), int(v.FF_QUEUE), "and is not queued twice")
		var extra := ImageTexture.create_from_image(img)
		v._ff_want(extra, 0.5, true)
		check(v._ff_queue[0][0] == extra and v._ff_queue.size() == int(v.FF_QUEUE), "a new wanted picture goes first and the last prefetch is dropped")
		v._ff_stop(false)
	v.free()


## B-086 (ad15 F2): the hall's light pools are additive (Lights, BLEND_MODE_ADD). A child draws after its parent, so the pools landed on every
## unit, wall and prop the view draws: the IFV on the stair/lift lane (pool at 3.4, 7.6) came out washed pale, the floor's hatch seeming to
## show through. Godot draws a node's show_behind_parent children first (in child order), then the node, then its other children. Headless
## has no pixels, so the draw order is checked: nothing additive draws after the view, nothing in floor space draws after it at all (the
## labels are screen space), and a floor layer is drawn before the pools, so they still light the floor, its markings and ground decals.
const LANE := Vector2(2.0, 7.0)   # on the stair/lift lane, under the hall pool at (3.4, 7.6)


func _order_faults(v: Node2D) -> Array:
	var faults: Array = []
	var floor_at := -1
	var lights := 0
	for i in v.get_child_count():
		var c := v.get_child(i) as CanvasItem
		if c == null or c.get_signal_connection_list("draw").is_empty():
			continue
		var mat := c.material as CanvasItemMaterial
		var additive := mat != null and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD
		if c.top_level:
			if additive:
				faults.append("%s: an additive layer over the whole screen" % c.name)
		elif not c.show_behind_parent:
			faults.append("%s draws after the view, over its units, walls and props%s" % [c.name, " (additive)" if additive else ""])
		elif additive:
			lights += 1
			if floor_at < 0:
				faults.append("%s: no floor layer is drawn before these pools, so they light nothing" % c.name)
		elif floor_at < 0:
			floor_at = i
	if lights == 0:
		faults.append("no light-pool layer")
	return faults


## A bunker with the practice IFV on B1 and, for zone "n" or "w", a link portal on B1 (the west one swapped as test_trips13's _make_west does).
func _lane_world(zone: String) -> Dictionary:
	var w := make_world({"network13": true})
	var e := _entrance(w, 0)
	if e.is_empty():
		return {}
	Understrike.setup_practice(w, e)
	if zone != "":
		e.understrike_floors[2].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
		var pid := Links13.build_portal_now(w, e, e.understrike_floors[0], 3)
		if pid < 0:
			return {}
		if zone == "w":
			var work := Works.find_work(e.understrike_floors[0], pid)
			var swap := func(c): return Vector2i(c.y, c.x)
			work.origin = swap.call(work.origin)
			work.size = swap.call(work.size)
			work.cells = (work.cells as Array).map(swap)
			work.doors = (work.doors as Array).map(swap)
	return {"w": w, "e": e}


func test_b086_the_light_pools_light_the_floor_under_a_unit_and_never_the_unit() -> void:
	for zone in ["", "n", "w"]:
		var tag: String = "practice floor" if zone == "" else "portal floor, zone " + zone
		var f := _lane_world(zone)
		if not check(not f.is_empty(), "%s: fixture" % tag):
			continue
		var v: Node2D = _view_script().new()
		v.mv = {"_world": f.w}
		v.entrance_id = int(f.e.id)
		v.floor_index = 0
		v._scale = 0.75
		v.scale = Vector2(0.75, 0.75)
		v.position = Vector2(37, 21)
		v._ready()
		v._load_art()
		if zone != "":
			v._update_portals(0.0)
			check(not v._portals.is_empty() and String(v._portals[0].zone) == zone, "%s: the view shows the portal" % tag)
		var faults := _order_faults(v)
		check(faults.is_empty(), "%s: draw order: %s" % [tag, "; ".join(faults)])
		var slot := {}
		for s in v._unit_slots(f.e.understrike_floors[0]):
			if String(s.unit.def) == "ifv":
				slot = s.duplicate()
				slot.cell = LANE
		if check(not slot.is_empty(), "%s: the IFV is on the floor" % tag):
			var pics := _pictures(v, slot)
			var pool := false
			for c in v.LIGHTS_HALL:
				var g: Texture2D = v._tex.get("glow_cool")
				if g != null and Rect2(v.iso(c.x, c.y) - g.get_size() * 0.5, g.get_size()).intersects(Rect2(pics.at, pics.size)):
					pool = true
			check(pool, "%s: a hall light pool lies over the IFV's picture on the lane (the case B-086 washed pale)" % tag)
			check(not bool(slot.get("ghost", false)), "%s: the IFV is drawn live (modulate alpha 1), not as a ghost" % tag)
			var cov := _coverage(v, pics, pics.sprite.texture)
			check(cov[0] > 200, "%s: the IFV's picture has solid texels (%d)" % [tag, cov[0]])
			check_eq(cov[1], 0, "%s: source-opaque IFV texels on a pixel that is not opaque on screen (of %d)" % [tag, cov[0]])
		if v.has_method("_ff_stop"):
			v._ff_stop(false)
		v.free()
