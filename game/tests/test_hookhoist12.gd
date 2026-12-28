extends "res://tests/test_base.gd"
## hookhoist12 (owner 2026-12-09: "fix the medevac hook the same way"), art and view of the Medevac Hook:
## - No base frame (idle, move, fire, landed, parked, bank, damaged, idle12, move12), wreck or icon shows the hoist
##   cable, the litter or the open cabin door (pixel counts, as tests/test_vtolrope12.gd).
## - The hoist is its own frame set (hoist12): door, boom, litter down to the ground, casualty strapped in, up, in, stow.
## - The view picks those frames only from the sim's hoist (snap.g7u[id].hoist12), tick for tick; the casualty is drawn
##   in the litter only while his unit is hidden (FLAG_ABOARD), never twice.
## Doc: docs/g12/close12/hookhoist12.md.

const VA = preload("res://presentation/view/veh_anim61.gd")
const RV = preload("res://tools/art/g12_roster_models_veh.gd")
const H = preload("res://sim/systems/hospital71.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const HOOK := "a_cg_medevac_hook"
const CABLE := Color8(34, 34, 32)
const CABIN := Color8(26, 28, 28)


func _sheet(key := "file") -> Array:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(HOOK, {})
	if spec.is_empty():
		return []
	var img: Image = ArtCatalog._image(String(spec[key]))
	if img == null:
		return []
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	return [spec, img]


static func _litter_px(c: Color) -> bool:   # litter orange (214, 120, 50) under any light
	return c.a8 >= 128 and c.r > 0.3 and c.g > 0.38 * c.r and c.g < 0.68 * c.r and c.b < 0.36 * c.r


static func _troop_px(c: Color) -> bool:   # casualty uniform (104, 112, 84) under any light
	return c.a8 >= 128 and c.g > c.r and c.b > 0.7 * c.g and c.b < 0.8 * c.g and c.g > 0.16


## Per row of column j (cell fw x fh at x0 / y0): [cable px, litter px, casualty px, open-cabin px, mean litter x, mean y].
func _stats(img: Image, fw: int, fh: int, j: int, rows := 8) -> Array:
	var out: Array = []
	for k in rows:
		var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh if rows == 8 else 0
		var n := [0, 0, 0, 0, 0.0, 0.0]
		for y in fh:
			for x in fw:
				var c := img.get_pixel(j * fw + x, y0 + y)
				if c.a8 < 128:
					continue
				if (c.r8 == CABLE.r8 and c.g8 == CABLE.g8 and c.b8 == CABLE.b8) or _wire_px(c):   # hookpic12: + the see-through wire
					n[0] += 1
				if _litter_px(c):
					n[1] += 1
					n[4] += x
					n[5] += y
				if _troop_px(c):
					n[2] += 1
				if c.r8 == CABIN.r8 and c.g8 == CABIN.g8 and c.b8 == CABIN.b8:
					n[3] += 1
		if n[1] > 0:
			n[4] = n[4] / n[1]
			n[5] = n[5] / n[1]
		out.append(n)
	return out


## 1. Base frames, wreck and icon: no cable, no litter, no casualty, the cabin door shut.
func test_no_hoist_in_any_base_frame() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "Hook sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var frames: Array = spec.frames
	var bad: Array = []
	var n := 0
	for j in frames.size():
		var f := String(frames[j])
		if f.begins_with("hoist12"):
			continue
		n += 1
		var st := _stats(sh[1], int(spec.fw), int(spec.fh), j)
		for k in 8:
			# casualty: 4 px or more (one hull pixel in row 5 shares the uniform's hue)
			if int(st[k][0]) > 0 or int(st[k][1]) > 0 or int(st[k][2]) >= 4 or int(st[k][3]) > 0:
				bad.append("%s row %d cable=%d litter=%d casualty=%d open=%d" % [f, k, st[k][0], st[k][1], st[k][2], st[k][3]])
	print("HOOKHOIST12 base frames checked=%d bad=%s" % [n, str(bad)])
	check(n >= 16, "the sheet has its base and ANIM12 body frames (%d)" % n)
	check(bad.is_empty(), "no cable, litter, casualty or open door in any base frame: %s" % str(bad.slice(0, 6)))
	var wk: Dictionary = ArtCatalog.manifest().get("vehicle_wrecks", {}).get(HOOK, {})
	var wi: Image = ArtCatalog._image(String(wk.get("file", ""))) if not wk.is_empty() else null
	if check(wi != null, "wreck sheet loads"):
		wi = wi.duplicate()
		wi.convert(Image.FORMAT_RGBA8)
		var ws := _stats(wi, wi.get_width(), wi.get_height(), 0, 1)
		check(int(ws[0][0]) == 0 and int(ws[0][1]) == 0, "wreck: no cable, no litter (%s)" % str(ws[0]))
	var ic = ArtCatalog.manifest().get("icons", {}).get(HOOK, "")
	var ip := String(ic.get("file", "")) if ic is Dictionary else String(ic)
	var ii: Image = ArtCatalog._image(ip) if ip != "" else null
	if check(ii != null, "icon loads"):
		ii = ii.duplicate()
		ii.convert(Image.FORMAT_RGBA8)
		var isx := _stats(ii, ii.get_width(), ii.get_height(), 0, 1)
		check(int(isx[0][0]) == 0 and int(isx[0][1]) == 0, "icon: no cable, no litter (%s)" % str(isx[0]))
	var spin: Dictionary = spec.get("spin12", {})
	if not spin.is_empty():   # the spin layer is rotor only
		var si: Image = ArtCatalog._image(String(spin.file))
		if check(si != null, "spin layer loads"):
			si = si.duplicate()
			si.convert(Image.FORMAT_RGBA8)
			var ss := _stats(si, si.get_width(), si.get_height(), 0, 1)
			check(int(ss[0][1]) == 0 and int(ss[0][2]) == 0, "spin layer: no litter, no casualty (%s)" % str(ss[0]))


## 2. The hoist frames exist in play order; the litter goes down to the ground and up; the casualty only in 6-12; the
## cable shows while the litter is out; the door is open in frames 1-12 (cabin px) and shut again in 13.
func test_hoist_frames_tell_the_rescue() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "Hook sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var frames: Array = spec.frames
	var names: Array = (spec.get("anim61", {}) as Dictionary).get("hoist12", [])
	check_eq(names.size(), VA.HOIST12_N, "anim61.hoist12 names %d frames" % VA.HOIST12_N)
	check_eq(RV.hook_hoist12().size(), VA.HOIST12_N, "the model's pose list has the view's frame count")
	if names.size() < VA.HOIST12_N:
		return
	var S: Array = []
	for i in VA.HOIST12_N:
		check_eq(String(names[i]), "hoist12_%d" % i, "frame %d in order" % i)
		S.append(_stats(sh[1], int(spec.fw), int(spec.fh), frames.find(String(names[i]))))
	var bad: Array = []
	for k in 8:
		for i in VA.HOIST12_N:
			var st: Array = S[i][k]
			var cas_want := VA.hoist12_cas(i)
			if FAR_ROWS.has(k) and not (i >= 4 and i <= 8):
				if int(st[2]) >= 4 and not cas_want:
					bad.append("f%d r%d casualty px %d" % [i, k, st[2]])
				continue   # the hoist door is the far side: the litter near the cabin is behind the hull
			if (int(st[2]) >= 4) != cas_want:
				bad.append("f%d r%d casualty px %d" % [i, k, st[2]])
			if i >= 2 and i <= 11 and int(st[0]) < 3:
				bad.append("f%d r%d no cable (%d)" % [i, k, st[0]])
			if i >= 1 and i <= 12 and int(st[1]) < 4:
				bad.append("f%d r%d no litter (%d)" % [i, k, st[1]])
			if (i == 0 or i == 13) and int(st[1]) > 0:
				bad.append("f%d r%d litter out with the door half shut" % [i, k])
		if FAR_ROWS.has(k):
			continue
		# down then up: the litter's mean y sinks frame by frame to the ground and rises again
		if not (float(S[2][k][5]) < float(S[5][k][5]) and float(S[3][k][5]) <= float(S[6][k][5]) + 0.5 and float(S[11][k][5]) < float(S[8][k][5])):
			bad.append("r%d litter y not down-then-up %.1f %.1f %.1f %.1f %.1f" % [k, S[2][k][5], S[5][k][5], S[6][k][5], S[8][k][5], S[11][k][5]])
	print("HOOKHOIST12 hoist frames bad=%s" % str(bad))
	check(bad.is_empty(), "hoist frames: litter, cable, casualty where they belong: %s" % str(bad.slice(0, 8)))


## Sheet rows where the hoist door (right side) faces away: the litter near the cabin (frames 1-3, 9-12) is hidden by
## the hull there, as it is from that side in life; low on the cable and on the ground (frames 4-8) it shows.
const FAR_ROWS := [0, 5, 6, 7]


## 3. The litter on the ground (frame 6) lies on the sim's hoist foot in every facing (3 px or less), and it is in view
## below the hull, not hidden under it.
func test_litter_lands_on_the_sim_foot() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "Hook sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var pv := Vector2(spec.pivot[0], spec.pivot[1])
	var st := _stats(sh[1], int(spec.fw), int(spec.fh), (spec.frames as Array).find("hoist12_6"))
	var out: Array = []
	for k in 8:
		var f: Vector2 = H.hoist_foot(Vector2.ZERO, k * PI / 4.0)
		var p := pv + Vector2((f.x - f.y) * 32.0, (f.x + f.y) * 16.0 + 20.0)
		out.append([int(st[k][1]), roundi(float(st[k][4]) - p.x), roundi(float(st[k][5]) - p.y)])
	print("HOOKHOIST12 litter on the ground per row [px, dx, dy] to the sim foot: %s" % str(out))
	for k in 8:
		check(int(out[k][0]) >= 12, "row %d: the litter on the ground is in view (%d px)" % [k, int(out[k][0])])
		check(absi(int(out[k][1])) <= 3 and absi(int(out[k][2])) <= 3, "row %d: litter on the sim foot (%s)" % [k, str(out[k])])


## A hoist entry as the snapshot gives it, starting at tick t0 (phases 60 / 40 / 60 / 20 ticks).
static func _entry(t0: int) -> Dictionary:
	var ts := {"lower": t0, "strap": t0 + 60, "up": t0 + 100, "stow": t0 + 160, "end": t0 + 180}
	return {"ph": "lower", "t0": t0, "t1": t0 + 60, "ts": ts, "end": t0 + 180, "at": Vector2.ZERO, "f": 0.0, "foot": Vector2.ZERO, "cas": 1}


## 4. The picker follows the phase ticks: door, boom, 4 down frames in lower, the strap pair, 4 up frames, in, stow;
## the climb starts at 0 (no jump from the base frame) and ends at 0; landed or no entry = base frame.
func test_view_follows_the_phase_ticks() -> void:
	var r := _entry(1000)
	var cols: Array = []
	for i in VA.HOIST12_N:
		cols.append(100 + i)
	var seq: Array = []
	var dys: Array = []
	for t in range(995, 1185):
		seq.append(VA.hoist12_col(cols, r, t, false) - 100 if VA.hoist12_col(cols, r, t, false) >= 0 else -1)
		dys.append(VA.hy12)
	var at := func(t: int) -> int: return int(seq[t - 995])
	check_eq(at.call(999), -1, "before the hoist: base frame")
	check_eq([at.call(1000), at.call(1005), at.call(1006), at.call(1013), at.call(1014)], [0, 0, 1, 1, 2], "door opens, boom out, litter goes")
	check_eq([at.call(1059), at.call(1060), at.call(1070), at.call(1099)], [5, 6, 7, 7], "on the ground from the strap tick")
	check_eq([at.call(1100), at.call(1159)], [8, 11], "winched up in the up phase")
	check_eq([at.call(1160), at.call(1170), at.call(1179), at.call(1180)], [12, 13, 13, -1], "pulled in, stowed, base again")
	var mono := true
	for i in range(1, seq.size()):
		if int(seq[i]) >= 0 and int(seq[i - 1]) >= 0 and int(seq[i]) < int(seq[i - 1]) and not (int(seq[i - 1]) == 7 and int(seq[i]) == 6):
			mono = false
	check(mono, "frames run forward (the strap pair alternates): %s" % str(seq))
	check(absf(float(dys[1000 - 995]) - VA.HOIST12_HZ_PX) < 0.01, "first hoist frame drawn at the base height (offset %.1f)" % float(dys[5]))
	check(float(dys[1179 - 995]) > VA.HOIST12_HZ_PX - 2.0, "last stow frame nearly back at the base height (offset %.2f)" % float(dys[184]))
	check(absf(float(dys[1120 - 995])) < 0.01, "mid-hoist the frame is drawn as is (craft 1.5 m higher, litter on the ground)")
	var jump := 0.0
	for i in range(1, dys.size()):
		if int(seq[i]) >= 0 and int(seq[i - 1]) >= 0:
			jump = maxf(jump, absf(float(dys[i]) - float(dys[i - 1])))
	check(jump <= 2.5, "the climb and sink move at most 2.5 px a tick (%.2f)" % jump)
	check_eq(VA.hoist12_col(cols, r, 1100, true), -1, "landed: no hoist frame")
	check_eq(VA.hoist12_col(cols, null, 1100, false), -1, "no hoist entry: no hoist frame")
	check_eq(VA.hoist12_col(cols.slice(0, 5), r, 1100, false), -1, "a sheet without the whole set: no hoist frame")


## 5. End to end, headless: a real lift is booked for a Hook; every tick the frame the view picks from the snapshot is
## checked against the sim's hoist phase, and the casualty is never both drawn in the litter and shown on the ground.
func test_end_to_end_picture_follows_the_sim() -> void:
	var T = load("res://tests/test_hooksim12.gd").new()
	var S: Dictionary = T._hook_world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var hk: int = S.hk
	var cid := int(S.e.id)
	T._book(S)
	var cols: Array = []
	for i in VA.HOIST12_N:
		cols.append(i)
	var seen := {}
	var bad: Array = []
	var started := false
	for n in 160 * SimWorld.TICK_RATE:
		w.step()
		var h: Dictionary = w.entities.get(hk, {})
		var sim_ph := String(h.get("hk12", {}).get("ph", "")) if h.has("hk12") else ""
		RenderSnap.build(w)
		var sn: Dictionary = RenderSnap.latest(w)
		var r = ((sn.get("g7u", {}) as Dictionary).get(hk, {}) as Dictionary).get("hoist12")
		var fl := 0
		var ids: PackedInt32Array = sn.ids
		var ci := Array(ids).find(cid)
		var hi := Array(ids).find(hk)
		if ci >= 0:
			fl = (sn.flags as PackedInt32Array)[ci]
		var landed := hi >= 0 and ((sn.flags as PackedInt32Array)[hi] & RenderSnap.FLAG_LANDED) != 0
		var f := VA.hoist12_col(cols, r, int(sn.tick), landed)
		if sim_ph != "":
			started = true
			var want: Array = {"lower": [0, 1, 2, 3, 4, 5], "strap": [6, 7], "up": [8, 9, 10, 11], "stow": [12, 13]}[sim_ph]
			if not want.has(f):
				bad.append("t%d sim %s frame %d" % [int(sn.tick), sim_ph, f])
			seen[f] = true
		elif f >= 0:
			bad.append("t%d no hoist in the sim, frame %d" % [int(sn.tick), f])
		var aboard := (fl & RenderSnap.FLAG_ABOARD) != 0
		var on_ground := ci >= 0 and not aboard
		if f >= 0 and VA.hoist12_cas(f) and on_ground:
			bad.append("t%d casualty drawn twice (litter + ground)" % int(sn.tick))
		if f >= 0 and not VA.hoist12_cas(f) and f < 6 and not on_ground:
			bad.append("t%d casualty nowhere (hidden, litter empty)" % int(sn.tick))
		if started and sim_ph == "" and H.ward_of(w.entities[cid]) == "triage":
			break
	check(started, "the Hook ran a hoist")
	check_eq(seen.size(), VA.HOIST12_N, "every hoist frame was shown (%s)" % str(seen.keys()))
	check_eq(bad.slice(0, 8), [], "the picture follows the sim every tick; nobody drawn twice")
	check_eq(H.ward_of(w.entities[cid]), "triage", "and he reached the hospital")


## The art side of the picker: the shipped sheet's hoist12 columns resolve by name, as BatchArt.frame_col does.
class FakeArt:
	var frames: Array = []
	func frame_col(_def: String, name: String) -> int:
		return frames.find(name)


func test_view_finds_the_hoist_columns_by_name() -> void:
	var spec: Dictionary = ArtCatalog.manifest().get("vehicles", {}).get(HOOK, {})
	var fa := FakeArt.new()
	fa.frames = spec.get("frames", [])
	VA._hcols.erase("hookhoist12_probe")
	var cols: Array = VA.hoist12_cols(fa, "hookhoist12_probe")
	check_eq(cols.size(), VA.HOIST12_N, "%d hoist columns in the shipped sheet" % VA.HOIST12_N)
	if cols.size() == VA.HOIST12_N:
		check_eq(int(cols[0]), (spec.frames as Array).find("hoist12_0"), "first hoist column")
	VA._hcols.erase("hookhoist12_probe")


# ================================================================ entity_layer hook
class StubMV:
	extends RefCounted
	var snap: Dictionary = {}
	var _world = null
	var player_fid := 0
	var camera = null
	var _alpha := 1.0
	var fog_layer = null
	var terrain_layer = null
	var _ally_fids: Array = []
	var t := 0.0
	func world_readable() -> bool:
		return false
	func anim_time() -> float:
		return t
	func team_color(_f: int) -> Color:
		return Color(0.3, 0.5, 0.9)
	func fog_of(_f: int) -> Dictionary:
		return {}
	func cell_visible(_c) -> bool:
		return true
	func cell_explored(_c) -> bool:
		return true
	func entity_visible(_e) -> bool:
		return true


class ViewEL:
	extends EntityLayer
	func _view_rect() -> Rect2:
		return Rect2(-1e6, -1e6, 2e6, 2e6)


## The hoist cells the layer pushed for unit id (by atlas source rect of the split block).
func _pushed(el, id: int, cols: Array) -> Array:
	var c = el.art._ec.get(id)
	if not (c is Array):
		return ["nocache"]
	if int(c[33]) >= Cut13.PAGE:   # G13 slice 7: a cut unit has a page for every picture, and the places in them repeat
		var pages := {}
		for col in cols:
			for r in 8:
				pages[int((c[43] as PackedInt32Array)[int(col) * 8 + r])] = int(col)
		var got: Array = []
		for ii in int(el._n):
			if pages.has(int(el._page[ii])):
				got.append(pages[int(el._page[ii])])
		return got
	var tb: PackedVector2Array = c[38]
	var dep := {}
	for col in cols:
		for r in 8:
			var k := int(col) * 8 + r
			if k < tb.size() and tb[k].x >= 0.0:
				dep[tb[k]] = int(col)
	var hit: Array = []
	for ii in int(el._n):
		var src: Vector2 = el._src[ii]
		if dep.has(src):
			hit.append(dep[src])
	return hit


## 6. EntityLayer._refresh draws a hoist column for a Hook whose snapshot carries a hoist12 entry (the column the
## phase ticks pick), and base columns without one, moving, or landed. Fails when the hook in _refresh is deleted.
func test_entity_layer_hook_draws_hoist_columns() -> void:
	var w := make_world()
	var id := w.spawn_unit(HOOK, 0, Vector2(20, 20))
	if not check(w.entities.has(id), "Hook spawned"):
		return
	for k in 3:
		w.step()
	RenderSnap.build(w)
	var base: Dictionary = RenderSnap.latest(w).duplicate()
	var ids: PackedInt32Array = base.ids
	var i := Array(ids).find(id)
	if not check(i >= 0 and (base.get("air", {}) as Dictionary).has(id), "the Hook is in the snapshot with an air record"):
		return
	var el = ViewEL.new()
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	var mv := StubMV.new()
	el.mv = mv
	var cols: Array = VA.hoist12_cols(el.art, HOOK)
	check_eq(cols.size(), VA.HOIST12_N, "the layer's art finds the hoist columns")
	var fl0: int = (base.flags as PackedInt32Array)[i] & ~(RenderSnap.FLAG_LANDED | RenderSnap.FLAG_MOVING)
	var tk := int(base.get("tick", 0))
	var run := func(fl: int, g7: Dictionary) -> Array:
		var sn := base.duplicate()
		var fa: PackedInt32Array = (base.flags as PackedInt32Array).duplicate()
		fa[i] = fl
		sn.flags = fa
		sn["g7u"] = g7
		mv.snap = sn
		var got: Array = []
		for s in 5:
			mv.t = 10.0 + 0.1 * s
			el._refresh(false, false)
			got.append_array(_pushed(el, id, cols))
		return got
	var g7: Dictionary = (base.get("g7u", {}) as Dictionary).duplicate(true)
	g7[id] = {"hoist12": _entry(tk - 70)}   # strap phase, 10 ticks in: frame 7
	var hov: Array = run.call(fl0, g7)
	check(not hov.is_empty() and hov.all(func(v): return v == int(cols[7])), "hoist in the snapshot: the strap frame is drawn (%s)" % str(hov))
	var blip: Array = run.call(fl0 | RenderSnap.FLAG_MOVING, g7)
	check(not blip.is_empty() and blip.all(func(v): return v == int(cols[7])), "a moving blip during the hoist does not flicker (%s)" % str(blip))
	var none: Array = run.call(fl0, (base.get("g7u", {}) as Dictionary).duplicate(true))
	check(none.is_empty(), "no hoist entry: base columns only (%s)" % str(none))
	var landed: Array = run.call(fl0 | RenderSnap.FLAG_LANDED, g7)
	check(landed.is_empty(), "landed: base columns only (%s)" % str(landed))
	el.free()


# ================================================================ hookpic12 (picture review findings_rv6p P1 - P3)
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")


## The layer with its spin-layer push recorded: spin_ii = index of the last spin sprite pushed (-1 none), spin_at the
## index it was to take (the body and any guns were pushed just before it).
class TopEL:
	extends ViewEL
	var spin_ii := -1
	var spin_at := -1
	func _push_spin12(id: int, c: Array, s12: Dictionary, fi: int, row: int, fl: int, airborne: bool, layer: int, ky: float,
			sp: Vector2, t: float, mod: Color) -> void:
		spin_at = _n
		var n0 := spin12_drawn
		super(id, c, s12, fi, row, fl, airborne, layer, ky, sp, t, mod)
		spin_ii = _n - 1 if spin12_drawn > n0 else -1


## Pushed sprite ii as [image region (as drawn: flipped for a mirrored row), screen rect].
static func sprite_img(el, ii: int) -> Array:
	var pi: int = el._page[ii]
	var src := Rect2(el._src[ii], el._size[ii])
	var page: Image
	if pi >= Cut13.PAGE:   # G13 slice 7: a cut unit's own picture
		var s: Dictionary = el.art.cut.sets[(pi - Cut13.PAGE) / Cut13.COLS]
		var tex: Texture2D = s.recs[(pi - Cut13.PAGE) % Cut13.COLS].tex
		page = (tex.diffuse_texture if tex is CanvasTexture else tex).get_image()
		src = Rect2(src.position * float(s.k), src.size * float(s.k))
	elif pi >= BatchArt.HD_BASE:
		page = el.art.hd_atlas.pages[pi - BatchArt.HD_BASE].img
		src = Rect2(src.position * BatchArt.HD_K, src.size * BatchArt.HD_K)
	else:
		page = el.art.atlas.pages[pi].img
	var im := page.get_region(Rect2i(src))
	var dsz: Vector2 = el._dsz[ii]
	if dsz.x < 0.0:
		im.flip_x()   # Godot draws a negative-width rect flipped, from the same position
	return [im, Rect2(el._dst[ii], Vector2(absf(dsz.x), dsz.y))]


## Screen y of the topmost opaque pixel of pushed sprite ii, over the screen columns x0..x1 (all columns when x0 > x1),
## and the screen x where it is: [y, x] (INF when none).
static func top_at(el, ii: int, x0 := 1.0, x1 := 0.0) -> Array:
	var s := sprite_img(el, ii)
	var im: Image = s[0]
	var r: Rect2 = s[1]
	var kx := r.size.x / float(im.get_width())
	var ky := r.size.y / float(im.get_height())
	for y in im.get_height():
		for x in im.get_width():
			var sx := r.position.x + (float(x) + 0.5) * kx
			if x0 <= x1 and (sx < x0 or sx > x1):
				continue
			if im.get_pixel(x, y).a8 >= 24:
				return [r.position.y + float(y) * ky, sx]
	return [INF, 0.0]


## One layer draw of unit `id` (snapshot base, row i) with flags fl, g7u g7 and snapshot tick tk at view time t:
## [body top y, spin top y] on screen ([] when no spin layer was drawn): the spin layer's topmost pixel, and the body's
## topmost pixel in the same screen columns (its still rotor disc). The body is the sprite pushed just before the spin layer.
static func rotor_tops(el: TopEL, mv, base: Dictionary, i: int, fl: int, g7: Dictionary, tk: int, t: float) -> Array:
	var sn := base.duplicate()
	var fa: PackedInt32Array = (base.flags as PackedInt32Array).duplicate()
	fa[i] = fl
	sn.flags = fa
	sn["g7u"] = g7
	sn["tick"] = tk
	mv.snap = sn
	mv.t = t
	el.spin_ii = -1
	el._refresh(false, false)
	if el.spin_ii < 0:
		return []
	var bi := el.spin_at - 1   # the Hook and the VTOL push no turret or gun sprite between body and spin layer
	if bi < 0:
		return []
	var st := top_at(el, el.spin_ii)   # the spin layer's top (far edge of a rotor disc) ...
	var bt := top_at(el, bi, float(st[1]) - 2.0, float(st[1]) + 2.0)   # ... and the body's top in the same screen columns
	return [float(bt[0]), float(st[0])]


## A fresh layer + snapshot for one airborne unit of def at facing k (0..7): [el, mv, base, i, fl0, tk] or [].
func one_unit_layer(def: String, k: int) -> Array:
	var w := make_world()
	var id := w.spawn_unit(def, 0, Vector2(20, 20))
	if not w.entities.has(id):
		return []
	w.entities[id].facing = k * PI / 4.0
	for s in 3:
		w.step()
	RenderSnap.build(w)
	var base: Dictionary = RenderSnap.latest(w).duplicate()
	var i := Array(base.ids as PackedInt32Array).find(id)
	if i < 0:
		return []
	var el := TopEL.new()
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	var mv := StubMV.new()
	el.mv = mv
	VA.forget(id)
	var fl0: int = (base.flags as PackedInt32Array)[i] & ~(RenderSnap.FLAG_LANDED | RenderSnap.FLAG_MOVING)
	return [el, mv, base, i, fl0, int(base.get("tick", 0)), id]


## 8. P1 (one rotor disc): in every facing the spin layer is drawn on the hub of the hoist frame, as on the base frame.
## The hoist frames draw the craft HOOK12_HZ higher in the cell; before the fix the spin layer stayed at the base
## frame's hub, about 15 px under it, so two discs showed. Fails when the spin offset in EntityLayer._refresh is removed.
func test_one_rotor_disc_on_the_hoist_frames() -> void:
	var out: Array = []
	for k in 8:
		var L := one_unit_layer(HOOK, k)
		if not check(not L.is_empty(), "facing %d: Hook layer" % k):
			return
		var base: Dictionary = L[2]
		var g0: Dictionary = (base.get("g7u", {}) as Dictionary).duplicate(true)
		var b := rotor_tops(L[0], L[1], base, L[3], L[4], g0, L[5], 10.0)
		var g7 := g0.duplicate(true)
		g7[int(L[6])] = {"hoist12": _entry(int(L[5]) - 70)}   # strap phase: frame 7, full hoist height
		var h := rotor_tops(L[0], L[1], base, L[3], L[4], g7, L[5], 10.0)
		(L[0] as Node).free()
		if not check(b.size() == 2 and h.size() == 2, "facing %d: body and spin layer drawn (%s %s)" % [k, str(b), str(h)]):
			continue
		var d0 := float(b[1]) - float(b[0])
		var d1 := float(h[1]) - float(h[0])
		out.append([k, snappedf(d0, 0.1), snappedf(d1, 0.1)])
		check(absf(d1 - d0) <= 2.0, "facing %d: the spin layer sits on the hoist frame's hub as on the base frame (spin - body top: base %.1f, hoist %.1f)" % [k, d0, d1])
	print("HOOKPIC12 spin-body top offset per facing [k, base, hoist]: %s" % str(out))


## 9. P2 (no jump): a hoist that ends early (the entry is gone in lower, strap, up or stow) draws the base frame still
## high and sinks back to the base height, at most 2.5 px a tick, within HOIST12_SINK_T ticks; the normal end too.
## Drawn height of the craft = HOIST12_HZ_PX on a hoist frame, 0 on a base frame, minus hy12. Fails when the sink is removed.
func test_hoist_cut_short_sinks_back() -> void:
	var cols: Array = []
	for i in VA.HOIST12_N:
		cols.append(100 + i)
	for cut in [1010, 1030, 1070, 1120, 1165, 1185]:   # lower (door), lower (litter going down), strap, up, stow, normal end
		var r := _entry(1000)
		VA.forget(77)
		var hs: Array = []
		for tk in range(995, int(cut) + 20):
			var c := VA.hoist12_col(cols, r if tk < int(cut) else null, tk, false, 77)
			hs.append((VA.HOIST12_HZ_PX if c >= 0 else 0.0) - VA.hy12)
		var jump := 0.0
		for j in range(1, hs.size()):
			jump = maxf(jump, absf(float(hs[j]) - float(hs[j - 1])))
		check(jump <= 2.5, "cut at %d: the craft moves at most 2.5 px a tick (%.2f)" % [cut, jump])
		var back: int = int(cut) - 995 + VA.HOIST12_SINK_T
		check(absf(float(hs[mini(back, hs.size() - 1)])) < 0.01 and absf(float(hs[hs.size() - 1])) < 0.01,
			"cut at %d: back at the base height within %d ticks" % [cut, VA.HOIST12_SINK_T])
	VA.forget(77)
	# landed during the sink: no offset; without an id nothing is remembered
	VA.hoist12_col(cols, _entry(1000), 1070, false, 78)
	VA.hoist12_col(cols, null, 1071, true, 78)
	check_eq(VA.hy12, 0.0, "landed: no sink offset")
	VA.hoist12_col(cols, _entry(1000), 1070, false)
	VA.hoist12_col(cols, null, 1071, false)
	check_eq(VA.hy12, 0.0, "the bare picker (no id) keeps no state")
	VA.forget(78)


## 10. P2 through the real layer: the hoist entry vanishes from the snapshot (lift cancelled in the strap phase) and
## the next tick the Hook's rotor top is still where it was (no 15 px drop), then it sinks to the base height.
## Fails when EntityLayer._refresh calls hoist12_col only while the entry is there.
func test_entity_layer_hoist_cut_short_does_not_jump() -> void:
	var L := one_unit_layer(HOOK, 3)
	if not check(not L.is_empty(), "Hook layer"):
		return
	var base: Dictionary = L[2]
	var tk: int = L[5]
	var g0: Dictionary = (base.get("g7u", {}) as Dictionary).duplicate(true)
	var g7 := g0.duplicate(true)
	g7[int(L[6])] = {"hoist12": _entry(tk - 70)}
	var ys: Array = []
	for s in 3:   # in the strap phase
		var r := rotor_tops(L[0], L[1], base, L[3], L[4], g7, tk + s, 10.0 + 0.05 * s)
		ys.append(float(r[0]) if r.size() == 2 else INF)
	for s in range(3, 3 + VA.HOIST12_SINK_T + 4):   # cancelled: no entry from here on
		var r := rotor_tops(L[0], L[1], base, L[3], L[4], g0, tk + s, 10.0 + 0.05 * s)
		ys.append(float(r[0]) if r.size() == 2 else INF)
	var rb := rotor_tops(L[0], L[1], base, L[3], L[4], g0, tk + 100, 15.0)
	(L[0] as Node).free()
	var steps: Array = []
	for j in range(1, ys.size()):
		steps.append(snappedf(float(ys[j]) - float(ys[j - 1]), 0.1))
	print("HOOKPIC12 rotor top per tick across the cancel: %s steps %s" % [str(ys), str(steps)])
	check(absf(float(ys[3]) - float(ys[2])) <= 3.5, "the tick the hoist is cut short the craft does not jump (%.1f px)" % (float(ys[3]) - float(ys[2])))
	check(steps.all(func(v): return absf(float(v)) <= 3.5), "it sinks a little each tick (%s)" % str(steps))
	if rb.size() == 2:
		check(absf(float(ys[ys.size() - 1]) - float(rb[0])) <= 2.5, "and ends at the base height (%.1f vs %.1f)" % [float(ys[ys.size() - 1]), float(rb[0])])


## 11. P3: the hoist cable is a thin steel wire that sways (not a black rod). hook12b (owner granted need 3834,
## board directive 4028): the wire is now one opaque pixel of light steel (RV.HOOK12_CORE) with the outline pass's dark
## edge on each side, so it reads over dark and light ground: in the frames with a long cable (3-5, 8-9) it shows as
## core-colour pixels under the hoist head, never more than 2 across in a pixel row, and it is not one straight
## vertical run.
func _wire_px(c: Color) -> bool:
	var w := RV.HOOK12_CORE
	return c.a8 == 255 and c.r8 == w.r8 and c.g8 == w.g8 and c.b8 == w.b8


func test_cable_is_a_thin_swaying_wire() -> void:
	var sh := _sheet()
	if not check(sh.size() == 2, "Hook sheet loads"):
		return
	var spec: Dictionary = sh[0]
	var img: Image = sh[1]
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var bad: Array = []
	var widest := 0
	var xs_spread: Array = []
	var tot := 0
	for f in [3, 4, 5, 8, 9]:
		var j := (spec.frames as Array).find("hoist12_%d" % f)
		for k in [1, 2, 3, 4]:   # the door side faces the camera
			var y0 := ArtCatalog.unit_sheet_row(k, 8) * fh
			var nw := 0
			var xs := {}
			for y in fh:
				var run := 0
				for x in fw:
					var c := img.get_pixel(j * fw + x, y0 + y)
					if _wire_px(c):
						nw += 1
						xs[x] = true
						run += 1
						widest = maxi(widest, run)
					else:
						run = 0
			if nw < 6:
				bad.append("f%d r%d wire=%d" % [f, k, nw])
			xs_spread.append(xs.size())
			tot += nw
	print("HOOKPIC12 cable: bad=%s wire px total=%d x-spread per cell=%s" % [str(bad), tot, str(xs_spread)])
	check(bad.is_empty(), "the cable is drawn as the thin light-core wire in every long-cable cell: %s" % str(bad.slice(0, 6)))
	check(widest <= 2, "the wire stays thin: at most 2 core px side by side in a pixel row (widest %d)" % widest)
	check(tot >= 8 * xs_spread.size(), "8 wire px a cell on average (%d px in %d cells)" % [tot, xs_spread.size()])
	check(xs_spread.filter(func(v): return int(v) >= 2).size() >= xs_spread.size() * 3 / 4, "the wire bows (spans 2+ columns) in most cells: %s" % str(xs_spread))


## 7. The Hook stays unarmed (muzzle7.json was left byte-identical by the regeneration; see the doc).
func test_hook_stays_unarmed() -> void:
	check_eq(String(Content.unit(HOOK).get("weapon", "")), "", "no weapon")


## hookhoist12r (second review rv6s): 5 again with the case the hospital card books, a G5 downed (wounded) soldier.
## G5 Medical moves an evac_by rider to his carrier every tick; the picture must still follow the sim, nobody drawn
## twice, and in strap and up his unit stays on the hoist foot where the litter is drawn.
func test_end_to_end_wounded_casualty() -> void:
	var T = load("res://tests/test_hooksim12.gd").new()
	var S: Dictionary = T._wounded_world()
	if S.is_empty():
		return
	var w: SimWorld = S.w
	var hk: int = S.hk
	var cid := int(S.e.id)
	check(bool(S.e.get("wounded", false)), "a downed soldier")
	T._book(S)
	var cols: Array = []
	for i in VA.HOIST12_N:
		cols.append(i)
	var seen := {}
	var bad: Array = []
	var started := false
	for n in 160 * SimWorld.TICK_RATE:
		w.step()
		var h: Dictionary = w.entities.get(hk, {})
		var sim_ph := String(h.get("hk12", {}).get("ph", "")) if h.has("hk12") else ""
		RenderSnap.build(w)
		var sn: Dictionary = RenderSnap.latest(w)
		var r = ((sn.get("g7u", {}) as Dictionary).get(hk, {}) as Dictionary).get("hoist12")
		var ids: PackedInt32Array = sn.ids
		var ci := Array(ids).find(cid)
		var hi := Array(ids).find(hk)
		var fl := (sn.flags as PackedInt32Array)[ci] if ci >= 0 else 0
		var landed := hi >= 0 and ((sn.flags as PackedInt32Array)[hi] & RenderSnap.FLAG_LANDED) != 0
		var f := VA.hoist12_col(cols, r, int(sn.tick), landed)
		if sim_ph != "":
			started = true
			var want: Array = {"lower": [0, 1, 2, 3, 4, 5], "strap": [6, 7], "up": [8, 9, 10, 11], "stow": [12, 13]}[sim_ph]
			if not want.has(f):
				bad.append("t%d sim %s frame %d" % [int(sn.tick), sim_ph, f])
			seen[f] = true
			if sim_ph in ["strap", "up"] and Vector2(w.entities[cid].pos).distance_to(Vector2(h.hk12.foot)) > 0.01:
				bad.append("t%d %s: casualty off the foot" % [int(sn.tick), sim_ph])
		elif f >= 0:
			bad.append("t%d no hoist in the sim, frame %d" % [int(sn.tick), f])
		var on_ground := ci >= 0 and (fl & RenderSnap.FLAG_ABOARD) == 0
		if f >= 0 and VA.hoist12_cas(f) and on_ground:
			bad.append("t%d casualty drawn twice (litter + ground)" % int(sn.tick))
		if f >= 0 and not VA.hoist12_cas(f) and f < 6 and not on_ground:
			bad.append("t%d casualty nowhere (hidden, litter empty)" % int(sn.tick))
		if started and sim_ph == "" and H.ward_of(w.entities[cid]) == "triage":
			break
	check(started, "the Hook ran a hoist")
	check_eq(seen.size(), VA.HOIST12_N, "every hoist frame was shown (%s)" % str(seen.keys()))
	check_eq(bad.slice(0, 8), [], "the picture follows the sim every tick; on the foot; nobody drawn twice")
	check_eq(H.ward_of(w.entities[cid]), "triage", "and he reached the hospital")
