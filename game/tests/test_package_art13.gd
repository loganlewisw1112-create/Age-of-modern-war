extends "res://tests/rail13_base.gd"
## G13 slice 7 (VEH-02, VEH-03, drawing): the package kits on the map, on floors, lifts, trains and cards. The drawn vehicle is compared pixel by
## pixel with the art job's own composite (tools/art/g13_packages_look.gd); which kits a vehicle shows comes from the snapshot only.

const Design13 = preload("res://sim/systems/design13.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const Look = preload("res://presentation/view/package_look13.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")
const ViewFacing = preload("res://presentation/view/view_facing.gd")
const Hull = preload("res://tools/art/g13_packages_hull.gd")
const Composite = preload("res://tools/art/g13_packages_look.gd")
const KITS := "res://assets/art/g13_packages"
const TEAM := Color(0.3, 0.5, 0.9)
const SLOT := {"plates": "armour", "slat": "armour", "mast": "top", "cage": "top", "nose": "front"}
## Vehicle and kit of the pixel comparison: both split tanks, a roof-gun APC, a kit that stands out of the body's cell, trucks, a roster vehicle.
const PIXELS := [["mbt", "plates"], ["mbt", "cage"], ["ifv", "slat"], ["ifv", "mast"], ["g7_cn_strike_apc", "plates"], ["g7_cn_strike_apc", "cage"], ["a_laser_tank", "cage"],
	["a_spaag", "plates"], ["a_old_tank", "nose"], ["a_cg_apc", "slat"], ["logistics_truck", "plates"], ["a_recon_car", "plates"]]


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
		return TEAM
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


func _layer(hd: bool) -> ViewEL:
	var el := ViewEL.new()
	el.art.hd = hd
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	el.mv = StubMV.new()
	return el


## A bare world with one vehicle in it.
func _field(on := true) -> SimWorld:
	var w := _world({"design13": true} if on else {})
	for id in w.entities.keys():
		if w.entities[id].kind == "unit":
			w.destroy(id, "test")
	w.step()
	return w


func _fit(w: SimWorld, u: Dictionary, packs: Dictionary) -> void:
	Design13.fit(w, u, packs, "Test", 1, {})


func _packs(kits: String) -> Dictionary:
	var out := {}
	for p in kits.split("|", false):
		out[SLOT[p]] = p
	return out


## What the surface layer pushes for the world: [[page, src, size, dst, dsz, mod], ...] in drawing order.
func _drawn(el, w: SimWorld, t := 10.0, rc := false) -> Array:
	RenderSnap.build(w)
	el.mv.snap = RenderSnap.latest(w).duplicate()
	el.mv.t = t
	el._refresh(rc, rc)
	var out: Array = []
	for k in el._sorted:
		var i: int = k % EntityLayer.IDX_MUL
		out.append([el._page[i], el._src[i], el._size[i], el._dst[i], el._dsz[i], el._mod[i]])
	return out


func _own(list: Array, base: Array) -> Array:
	return list.filter(func(q): return not base.has(q))


## The kit pictures among pushes: [[file name, push], ...] in drawing order.
func _kits(el, list: Array) -> Array:
	var of_tex := {}
	for path in Look._sheets:
		for c in Look._sheets[path]:
			if c[3] != null:
				of_tex[c[3]] = String(path).get_file().trim_suffix(".png")
	var out: Array = []
	for q in list:
		if int(q[0]) >= BatchArt.HURT_BASE and int(q[0]) < 1 << 15 and of_tex.has(el.art.hurt_tex[q[0] - BatchArt.HURT_BASE]):
			out.append([of_tex[el.art.hurt_tex[q[0] - BatchArt.HURT_BASE]], q])
	return out


static func _pic(tex: Texture2D) -> Image:
	var im := ((tex as CanvasTexture).diffuse_texture if tex is CanvasTexture else tex).get_image()
	if im.has_mipmaps():
		im.clear_mipmaps()
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	return im


## Lays pushes on a canvas of density k whose pixel p is the drawing point sp.
func _paint(el, list: Array, size: Vector2i, p: Vector2i, sp: Vector2, k: int, half: Vector2) -> Image:
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for q in list:
		var pg := int(q[0])
		var src := Rect2(q[1], q[2])
		if (q[4] as Vector2) == Vector2.ZERO:
			continue
		var from: Image
		if pg >= Cut13.PAGE:
			var s: Dictionary = el.art.cut.sets[(pg - Cut13.PAGE) / Cut13.COLS]
			var tex: Texture2D = s.recs[(pg - Cut13.PAGE) % Cut13.COLS].tex
			if tex == null:
				continue
			from = _pic(tex)
			src = Rect2(src.position * float(s.k), src.size * float(s.k))
		elif pg >= BatchArt.HURT_BASE:
			from = _pic(el.art.hurt_tex[pg - BatchArt.HURT_BASE])
			src = Rect2(Vector2.ZERO, from.get_size())
		elif pg >= BatchArt.HD_BASE:   # the atlas pages themselves: a headless game's renderer keeps no later uploads
			from = el.art.hd_atlas.pages[pg - BatchArt.HD_BASE].img
			src = Rect2(src.position * 2.0, src.size * 2.0)
		else:
			from = el.art.atlas.pages[pg].img
		var one := from.get_region(Rect2i(src))
		if one.get_format() != Image.FORMAT_RGBA8:
			one.convert(Image.FORMAT_RGBA8)
		var want := Vector2i(((q[4] as Vector2) * k).round())
		if one.get_size() != want:
			one.resize(want.x, want.y, Image.INTERPOLATE_NEAREST)
		im.blend_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), p + Vector2i((((q[3] as Vector2) - sp) * k + half).floor()))
	return im


static func _far(a: PackedByteArray, b: PackedByteArray, i: int, near := 2) -> bool:
	if a[i + 3] < 3 and b[i + 3] < 3:
		return false
	if near > 2:   # by what is seen of it: the colour of a nearly clear pixel is rounded coarsely
		var m := maxi(a[i + 3], b[i + 3])
		return absi(a[i] - b[i]) * m > near * 255 or absi(a[i + 1] - b[i + 1]) * m > near * 255 or absi(a[i + 2] - b[i + 2]) * m > near * 255 or absi(a[i + 3] - b[i + 3]) > near
	return absi(a[i] - b[i]) > near or absi(a[i + 1] - b[i + 1]) > near or absi(a[i + 2] - b[i + 2]) > near or absi(a[i + 3] - b[i + 3]) > near


static func _unlike(a: Image, b: Image) -> int:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	for i in range(0, x.size(), 4):
		if x.decode_u32(i) != y.decode_u32(i) and _far(x, y, i):
			n += 1
	return n


## Compares a vehicle drawn with a kit (got) and without (bare) to the art job's composites with and without it (want, plain), which know no team
## colour. near: how far a colour value may be off (rounding of half clear edges). cover: what the game draws over the kit there is not judged.
## Returns [wrong pixels, pixels the kit changes, pixels in team colour: those are for _layered].
static func _judge(got: Image, bare: Image, want: Image, plain: Image, near := 2, cover: Image = null) -> Vector3i:
	var g := got.get_data()
	var b := bare.get_data()
	var w := want.get_data()
	var p := plain.get_data()
	var o := cover.get_data() if cover != null else PackedByteArray()
	var out := Vector3i.ZERO
	for i in range(0, g.size(), 4):
		if cover != null and o[i + 3] > 0:
			continue
		if w.decode_u32(i) == p.decode_u32(i):
			if _far(g, b, i, near) and _far(g, w, i, near):
				out.x += 1
			continue
		out.y += 1
		if _far(g, w, i, near):
			if _far(b, p, i):
				out.z += 1
			else:
				out.x += 1
	return out


## The bare vehicle's own pushes with the art job's kit laid where docs/g13/packages/README.md puts it: over the body, under turret and roof guns;
## the roof cage of the roof-gun carriers over the guns; the turret's kit over the turret.
func _layered(el, bare: Array, e: Dictionary, h, late: bool, nm: String, row: int, k: int, size: Vector2i, p: Vector2i, sp: Vector2, half: Vector2) -> Image:
	var im := _paint(el, bare.slice(0, 1), size, p, sp, k, half)
	var hull: String = h.e.anim61.turret13.bare.get(nm, nm) if Hull.SPLIT.has(h.id) else nm
	if e.has("file") and not late:
		Composite.lay(im, e, KITS, h.e.frames, hull, row, k, p)
	var rest := _paint(el, bare.slice(1), size, p, sp, k, half)
	im.blend_rect(rest, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	if e.has("file") and late:
		Composite.lay(im, e, KITS, h.e.frames, hull, row, k, p)
	if e.has("turret"):
		var ring: Array = h.e.anim61.turret13.ring[hull][row]
		var names: Array = ArtCatalog.manifest().vehicles[h.id + "_tur"].frames
		Composite.lay(im, e.turret, KITS, names, nm if names.has(nm) else "turret", row, k, p + Vector2i((Vector2(float(ring[0]), float(ring[1])) * k).round()))
	return im


# ---------------------------------------------------------------- the pixels
func test_the_map_shows_the_art_jobs_pictures() -> void:
	var at := Vector2(20, 20)
	var judged := 0
	for hd in [false, true]:
		var k := 2 if hd else 1
		var t := 10.0
		for pair in PIXELS:
			var w := _field()   # a world of its own: no wrecks of the one before
			var el := _layer(hd)
			_drawn(el, w)
			var base := _drawn(el, w)
			var def: String = pair[0]
			var h = Hull.new(def)
			var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")).packs13
			var id: int = w.spawn_unit(def, 0, at)
			var u: Dictionary = w.entities[id]
			for i in 8:
				u.facing = float(i) * PI / 4.0
				u.erase("design13")
				var what := "%s %s heading %d density %d" % [def, pair[1], i, k]
				_drawn(el, w, t)
				t += 5.0   # the turn is over
				Look.forget(id)   # its mast is down
				_drawn(el, w, t)
				var bare := _own(_drawn(el, w, t), base)
				_fit(w, u, _packs(pair[1]))
				var full := _own(_drawn(el, w, t), base)
				if not check(not _kits(el, full).is_empty(), what + ": the kit is drawn"):
					continue
				var row := ViewFacing.sheet_row(i)
				check_eq(el.drawn7[id][1], row, what + ": row")
				var sp: Vector2 = el.drawn7[id][2]
				var nm: String = h.e.frames[el.drawn7[id][0]]
				var names := [nm]
				var half := Vector2(0.5, 0.5)
				if Hull.SPLIT.has(def):   # the composite takes the name of the turret's frame and finds the hull's
					var bares: Dictionary = h.e.anim61.turret13.bare
					names.append_array(bares.keys().filter(func(x): return String(bares[x]) == nm))
					var ring: Array = h.e.anim61.turret13.ring[nm][row]   # ... and rounds a ring that lies on half a pixel away from zero
					half = Vector2(0.5 if float(ring[0]) >= 0.0 else 0.49, 0.5 if float(ring[1]) >= 0.0 else 0.49)
				var size := (Vector2i(int(h.e.fw), int(h.e.fh)) + Vector2i(100, 120)) * k
				var p := (Vector2i(50, 60) + Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1]))) * k
				var bare_im := _paint(el, bare, size, p, sp, k, half)
				var plain: Image
				var best := 1 << 30
				for x in names:   # the turret's own frame: the composite without a kit that is nearest to the bare vehicle
					var im := Composite.compose(h, {}, KITS, x, row, k)
					var d := _unlike(im, bare_im)
					if d < best:
						best = d
						plain = im
						nm = x
				var want := Composite.compose(h, man["%s|%s" % [def, pair[1]]], KITS, nm, row, k)
				var got := _paint(el, full, size, p, sp, k, half)
				var r := _judge(got, bare_im, want, plain, 2, _paint(el, bare.slice(1), size, p, sp, k, half) if Look.GUNS.has(def) else null)   # its roof guns
				check(r.x == 0 and r.y > 20 * k and r.z < r.y, "%s frame %s: %d pixels unlike the composite, %d of the kit, %d in team colour" % [what, nm, r.x, r.y, r.z])
				var n := _unlike(got, _layered(el, bare, man["%s|%s" % [def, pair[1]]], h, pair[1] == "cage" and Look.GUNS.has(def), nm, row, k, size, p, sp, half))
				check_eq(n, 0, "%s frame %s: pixels unlike the kit laid over the vehicle" % [what, nm])
				judged += 1
			el.free()
	check_eq(judged, PIXELS.size() * 16, "pictures compared")


# ---------------------------------------------------------------- order, frames, mast
func _one(def: String, kits: String, hd := true) -> Dictionary:
	var w := _field()
	var el := _layer(hd)
	var base := _drawn(el, w)
	var id: int = w.spawn_unit(def, 0, Vector2(20, 20))
	if kits != "":
		_fit(w, w.entities[id], _packs(kits))
	return {"w": w, "el": el, "id": id, "u": w.entities[id], "base": base}


func _names(kits: Array) -> Array:
	return kits.map(func(x): return x[0])


func test_the_order_of_kits_turret_and_guns() -> void:
	var o := _one("mbt", "nose|plates|cage")
	var list := _own(_drawn(o.el, o.w), o.base)
	var seq := []
	var kits := _kits(o.el, list)
	for q in list:
		var k = kits.filter(func(x): return x[1] == q)
		seq.append(k[0][0] if not k.is_empty() else ("body" if seq.is_empty() else "turret"))
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")).packs13
	var want := ["body"]
	for pid in ["plates", "nose", "cage"]:
		if man["mbt|" + pid].has("file"):
			want.append(String(man["mbt|" + pid].hd_file).trim_suffix(".png"))
	want.append("turret")
	for pid in ["plates", "nose", "cage"]:
		if man["mbt|" + pid].has("turret"):
			want.append(String(man["mbt|" + pid].turret.hd_file).trim_suffix(".png"))
	check_eq(seq, want, "main battle tank: hull, its kits, turret, its kits")
	o.el.free()
	for def in Look.GUNS:
		o = _one(def, "plates|cage")
		list = _own(_drawn(o.el, o.w), o.base)
		kits = _kits(o.el, list)
		if check_eq(kits.size(), 2, def + ": two kits"):
			check(list.size() >= 4, def + ": body, plates, roof gun, cage")
			check_eq(list.find(kits[0][1]), 1, def + ": the plates right over the body, under the guns")
			check_eq(list.find(kits[1][1]), list.size() - 1, def + ": the cage over the guns")
			check(String(kits[0][0]).contains("plates") and String(kits[1][0]).contains("cage"), "%s: %s" % [def, _names(kits)])
		o.el.free()


## Driving, turning, firing and damaged vehicles: every frame of every sheet that has a kit gets that frame's kit cell, and each push follows its body.
func test_every_frame_has_the_cell_of_the_manifest() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")).packs13
	Look.flush()
	var n := 0
	for key in man:
		var e: Dictionary = man[key]
		var def: String = String(key).get_slice("|", 0)
		var p := Look.plan(def, String(key).get_slice("|", 1))
		var parts: Array = p.hull + p.late + p.tur
		if not check_eq(parts.size(), (1 if e.has("file") else 0) + (1 if e.has("turret") else 0), "%s: its parts" % key):
			continue
		for part in parts:
			var m: Dictionary = e.turret if e.has("turret") and part.of != def else e
			var frames: Array = ArtCatalog.manifest().vehicles[part.of].frames
			check_eq(frames.size(), int(m.nf), "%s: made for the sheet in use" % key)
			for i in frames.size():
				var skip: bool = (m.get("skip", []) as Array).has(frames[i])
				if part.col[i] != (-1 if skip else int(m.col[i])):
					check(false, "%s frame %s: column %d" % [key, frames[i], part.col[i]])
				if skip:
					check(Look.cell(part, i, 0, 1) == null, "%s frame %s: no kit" % [key, frames[i]])
				for r in 8:
					if part.off[0][i * 8 + r] != Vector2(m.off[r][i][0], m.off[r][i][1]) or part.off[1][i * 8 + r] * 2.0 != Vector2(m.off2[r][i][0], m.off2[r][i][1]):
						check(false, "%s frame %s row %d: offset" % [key, frames[i], r])
			n += 1
	check(n >= 78, "kits looked at: %d" % n)


## The kit pictures as they are drawn are the sheet's cells, whole and in their place.
func test_cells_are_the_sheets_cells() -> void:
	var p := Look.plan("a_laser_tank", "slat")
	var part: Dictionary = p.hull[0]
	for k in [1, 2]:
		check(Look.ready("a_laser_tank", "slat", k), "read")
		var sheet := ArtCatalog.decode(part.file[k - 1])
		for r in 8:
			var size: Vector2i = Vector2i(part.fw, part.fh) * k
			var want := sheet.get_region(Rect2i(Vector2i(0, r) * size, size))
			var c = Look.cell(part, 0, r, k)
			var got := Image.create(size.x + 40, size.y + 40, false, Image.FORMAT_RGBA8)
			var im: Image = c[0]
			got.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((c[1] as Vector2) * k) + (part.pivot as Vector2i) * k + Vector2i(20, 20))
			check_eq(_unlike(got.get_region(Rect2i(Vector2i(20, 20), size)), want), 0, "row %d density %d" % [r, k])
			var u := im.get_used_rect()
			check(u.position.x > 0 and u.position.y > 0 and u.end.x < im.get_width() and u.end.y < im.get_height(), "a clear border for filtered drawing")
			check_eq((c[2] as Vector2) * k, Vector2(im.get_size()), "its size")


func test_the_mast_goes_up_while_standing() -> void:
	Look.forget(77)
	var seen := []
	for i in 40:
		seen.append(Look.mast(77, false, 100.0 + i * 0.1))
	check_eq(seen[14], 0, "down for a moment after it stopped")
	check_eq(seen[-1], 3, "up")
	for i in range(1, seen.size()):
		check(seen[i] - seen[i - 1] in [0, 1], "step by step up")
	var down := []
	for i in 10:
		down.append(Look.mast(77, true, 104.0 + i * 0.05))
	check_eq(down[-1], 0, "down again as it drives")
	for i in range(1, down.size()):
		check(down[i - 1] - down[i] in [0, 1], "step by step down")
	check_eq(Look.mast(77, true, 200.0), 0, "driving")
	check_eq(Look.mast(77, false, 200.5), 0, "the time counts from the stop")
	Look.forget(77)
	var o := _one("a_laser_tank", "mast")
	_drawn(o.el, o.w, 10.0)
	_drawn(o.el, o.w, 14.0)
	_drawn(o.el, o.w, 15.0)
	var up := _kits(o.el, _own(_drawn(o.el, o.w, 16.0), o.base))
	var part: Dictionary = Look.plan("a_laser_tank", "mast").hull[0]
	var row: int = o.el.drawn7[o.id][1]
	var tex: Texture2D = o.el.art.hurt_tex[up[0][1][0] - BatchArt.HURT_BASE]
	check(tex == Look.cell(part, 0, row, 2, 3)[3] and tex != Look.cell(part, 0, row, 2)[3], "the raised mast on the map")
	o.el.free()


# ---------------------------------------------------------------- the snapshot
func _look(w: SimWorld) -> Dictionary:
	RenderSnap.build(w)
	return RenderSnap.latest(w).get("kits13", {})


func test_the_snapshot_carries_what_is_seen() -> void:
	var w := _field()
	var a: int = w.spawn_unit("mbt", 0, Vector2(20, 20))
	var b: int = w.spawn_unit("ifv", 1, Vector2(24, 24))
	var c: int = w.spawn_unit("mbt", 1, Vector2(28, 28))
	check_eq(_look(w), {}, "no packages")
	_fit(w, w.entities[a], {"top": "mast", "armour": "plates", "front": "nose"})
	check_eq(_look(w), {a: "plates|nose|mast"}, "in drawing order")
	var inner := {"drive": "engine", "systems": "field_kit"}
	if check(not CS7.is_seen("engine") and not CS7.is_seen("field_kit"), "packages inside the hull"):
		_fit(w, w.entities[b], inner.merged({"armour": "slat"}))
		_fit(w, w.entities[c], inner)
		var s := _look(w)
		check_eq(s.get(b), "slat", "an enemy's hull shows the slat cage only")
		check(not s.has(c), "nothing seen, nothing told")
		check_eq(Look.of(w.entities[b]), "slat", "nor on a card")


func test_a_refit_shows_at_once() -> void:
	for hd in [false, true]:
		var o := _one("mbt", "plates", hd)
		var first := _names(_kits(o.el, _own(_drawn(o.el, o.w), o.base)))
		check(not first.is_empty() and first.all(func(x): return String(x).contains("plates")), "plates: %s" % [first])
		check_eq(_look(o.w), {o.id: "plates"}, "snapshot")
		var old := RenderSnap.latest(o.w)
		var spr: Dictionary = ArtCatalog.entity_sprite(o.u, TEAM, 0.0)
		var i1 := ArtCatalog.icon_of(o.u)
		_fit(o.w, o.u, {"armour": "slat"})
		check_eq(old.kits13, {o.id: "plates"}, "the snapshot of before is not touched")
		var second := _names(_kits(o.el, _own(_drawn(o.el, o.w), o.base)))
		check(not second.is_empty() and second.all(func(x): return String(x).contains("slat")), "slat: %s" % [second])
		var spr2: Dictionary = ArtCatalog.entity_sprite(o.u, TEAM, 0.0)
		check(spr.has("kit") and spr2.has("kit") and spr.kit.texture != spr2.kit.texture, "floor picture")
		check(i1 != ArtCatalog.icon_of(o.u) and i1 != ArtCatalog.icon("mbt"), "icon")
		o.u.erase("design13")
		check(_kits(o.el, _own(_drawn(o.el, o.w), o.base)).is_empty(), "taken off")
		check(not ArtCatalog.entity_sprite(o.u, TEAM, 0.0).has("kit"), "floor picture without")
		check_eq(ArtCatalog.icon_of(o.u), ArtCatalog.icon("mbt"), "icon without")
		o.el.free()


func test_save_and_load() -> void:
	var o := _one("ifv", "slat|mast")
	var before := _names(_kits(o.el, _own(_drawn(o.el, o.w), o.base)))
	var path := "user://test_package_art13.sav"
	check_eq(SaveSystem.save(o.w, path), "", "save")
	var w: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if check(w != null, "load"):
		check_eq(_look(w), {o.id: "slat|mast"}, "snapshot of the loaded match")
		check_eq(_names(_kits(o.el, _own(_drawn(o.el, w), o.base))), before, "drawn the same")
	o.el.free()


# ---------------------------------------------------------------- nothing where nothing belongs
func test_without_designs_nothing_changes() -> void:
	var w := _field(false)
	var id: int = w.spawn_unit("mbt", 0, Vector2(20, 20))
	RenderSnap.build(w)
	check(not RenderSnap.latest(w).has("kits13"), "no key in the snapshot")
	var el := _layer(true)
	var off := _drawn(el, w)
	var v := _field()
	check_eq(v.spawn_unit("mbt", 0, Vector2(20, 20)), id, "the same vehicle")
	var el2 := _layer(true)
	check_eq(_drawn(el2, v), off, "a vehicle without packages is drawn as before")
	var spr: Dictionary = ArtCatalog.entity_sprite(w.entities[id], TEAM, 0.0)
	check(not spr.has("kit"), "nor on a floor")
	el.free()
	el2.free()


func test_no_kit_without_its_vehicle() -> void:
	var o := _one("mbt", "plates|cage")
	check(not _kits(o.el, _drawn(o.el, o.w)).is_empty(), "drawn")
	o.w.destroy(o.id, "test")
	for i in 3:
		o.w.step()
		check(_kits(o.el, _drawn(o.el, o.w, 10.0 + i)).is_empty(), "no kit floats over a wreck")
	check(not _look(o.w).has(o.id), "nor stands in the snapshot")
	o.el.free()
	o = _one("mbt", "")   # a package without a picture for this vehicle
	_fit(o.w, o.u, {"armour": "plates"})
	o.u.def = "a_howitzer" if Content.table("units").has("a_howitzer") else "rifleman"
	check_eq(Look.plan(String(o.u.def), "plates").hull.size(), 0, "no kit picture for %s" % o.u.def)
	check(not ArtCatalog.entity_sprite(o.u, TEAM, 0.0).has("kit"), "nothing drawn")
	o.el.free()
	var part := Look.read(KITS + "/", {"mbt|plates": {"of": "mbt", "file": "mbt_plates.png", "hd_file": "mbt_plates_2x.png", "fw": 10, "fh": 10, "pivot": [5, 5], "cols": 1, "nf": 1,
		"col": [0], "off": [[[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]]], "off2": [[[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]], [[0, 0]]]}})
	check(not Look._fit(part["mbt|plates"].hull), "a kit made for another sheet is not used")


# ---------------------------------------------------------------- density and loading
func test_both_sharp_or_both_soft() -> void:
	var o := {}
	for hd in [true, false]:   # the setting is read when a layer is made
		o = _one("ifv", "slat|mast", hd)
		var kits := _kits(o.el, _own(_drawn(o.el, o.w), o.base))
		check(kits.size() >= 2 and kits.all(func(x): return String(x[0]).ends_with("_2x") == hd), "hi-def %s: %s" % [hd, _names(kits)])
		check_eq(o.el.art.density(o.el.art._ec[o.id]), 2 if hd else 1, "the body's density")
		o.el.free()
	var was := ArtCatalog.hd_on
	for hd in [true, false]:
		ArtCatalog.hd_on = hd
		var spr: Dictionary = ArtCatalog.entity_sprite(o.u, TEAM, 0.0)
		check(spr.has("kit") and spr.has("hd") == hd and (spr.kit.texture is CanvasTexture) == hd, "floor picture, hi-def %s" % hd)
	ArtCatalog.hd_on = was


## In a windowed game: nothing waits for a file, only the pictures that are drawn are read, and new textures come a little at a time.
func test_loading_in_pieces() -> void:
	var o := _one("a_old_tank", "slat")
	Look.clear()
	Look.async = true
	var frames := 0
	var t0 := Time.get_ticks_msec()
	var kits := []
	while kits.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		var list := _own(_drawn(o.el, o.w), o.base)
		check(not list.is_empty(), "the vehicle itself is there from the first frame")
		kits = _kits(o.el, list)
		frames += 1
		OS.delay_msec(2)
	check(frames > 1 and not kits.is_empty(), "the kit came after %d frames" % frames)
	check_eq(Look._sheets.keys().map(func(p): return String(p).get_file()), ["a_old_tank_slat_2x.png"], "only what is drawn is read")
	var n := 0
	for c in Look._sheets.values()[0]:
		n += 1 if c[3] != null else 0
	check_eq(n, 1, "one heading is on the screen, one texture made")
	var made := 0
	var b0 := Look.made_bytes
	for c in Look._sheets.values()[0]:
		if c[0] != null and Look.texture(c, 2) != null:
			made += 1
	var most := 0
	for c in Look._sheets.values()[0]:
		if c[0] != null:
			most = maxi(most, (c[0] as Image).get_width() * (c[0] as Image).get_height() * 4)
	check(Look.made_bytes - b0 <= Look.UP_BYTES + most, "%d bytes of new textures in one frame" % (Look.made_bytes - b0))
	Look.async = false
	o.el.free()


## The records and the native loop of entity_layer skip the full drawing of a unit: they never serve one with kits.
func test_the_fast_paths_draw_the_same() -> void:
	var o := _one("g71_hunter_tank", "plates|cage")
	for i in 5:
		o.w.spawn_unit("a_old_tank", 0, Vector2(24 + i, 20))
	var slow := _drawn(o.el, o.w, 10.0)
	for i in 4:
		check_eq(_drawn(o.el, o.w, 10.0, true).size(), slow.size(), "record path, frame %d" % i)
	check_eq(_kits(o.el, _drawn(o.el, o.w, 10.0, true)).size(), 2, "both kits")
	o.el._sw_reg[o.id] = []
	o.el._sw_drop_kits({o.id: "plates"})
	check(not o.el._sw_reg.has(o.id), "out of the native loop")
	o.el.free()


# ---------------------------------------------------------------- floors, lifts, trains, cards
func test_the_single_picture_is_the_art_jobs() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")).packs13
	var was := ArtCatalog.hd_on
	for pair in PIXELS:
		var h = Hull.new(pair[0])
		var spec: Dictionary = ArtCatalog.manifest().vehicles[pair[0]]
		for k in [1, 2]:
			for row in 8:
				var a := Look.whole(pair[0], pair[1], row, Color.WHITE, k)
				var b := Look.whole(pair[0], "", row, Color.WHITE, k)
				var size: Vector2i = (Vector2i(int(h.e.fw), int(h.e.fh)) + Vector2i(100, 120)) * k
				var p: Vector2i = (Vector2i(50, 60) + Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1]))) * k
				var im := [Image.create(size.x, size.y, false, Image.FORMAT_RGBA8), Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)]
				im[0].blend_rect(a.image, Rect2i(Vector2i.ZERO, a.image.get_size()), p - a.pivot)
				im[1].blend_rect(b.image, Rect2i(Vector2i.ZERO, b.image.get_size()), p - b.pivot)
				if Hull.SPLIT.has(pair[0]):   # without a kit the vehicle is one picture; with one its turret is laid on: compare with that
					var cols := Look.columns(pair[0], spec, 0, false, 0, 1.0, 0.0)
					var hull := Look.body_image(spec, cols.x, row, Color.WHITE, k)
					var top := Look.over_image(pair[0], spec, "", cols, row, Color.WHITE, k)
					im[1].fill(Color(0, 0, 0, 0))
					im[1].blend_rect(hull, Rect2i(Vector2i.ZERO, hull.get_size()), p - b.pivot)
					im[1].blend_rect(top.image, Rect2i(Vector2i.ZERO, top.image.get_size()), p + Vector2i((top.offset as Vector2) * k))
				var nm := String(spec.frames[0])
				var r := _judge(im[0], im[1], Composite.compose(h, man["%s|%s" % pair], KITS, nm, row, k), Composite.compose(h, {}, KITS, nm, row, k), 8)
				check(r.x == 0 and r.y > 20 * k and r.z < r.y, "%s %s row %d density %d: %d pixels unlike the composite, %d of the kit, %d in team colour" % [pair[0], pair[1], row, k, r.x, r.y, r.z])
	ArtCatalog.hd_on = was


func test_floors_trains_and_cards() -> void:
	var o := _one("a_spaag", "plates|cage")
	var view = load("res://presentation/view/under_floor_view.gd").new()
	view.mv = {"_world": o.w}
	view._scale = 1.5
	var slot := {"unit": o.u, "cell": Vector2(3, 3), "facing": 0.8, "moving": false}
	var with: Dictionary = view.unit_pictures(slot)
	check(with.has("kit"), "a parked vehicle on a floor shows its kits")
	o.u.erase("design13")
	var bare: Dictionary = view.unit_pictures(slot)
	check(not bare.has("kit"), "and without packages none")
	check_eq([bare.at, bare.size], [with.at, with.size], "the vehicle itself stands where it stood")
	_fit(o.w, o.u, _packs("plates"))
	check_eq(preload("res://presentation/view/rail_view13.gd")._unit(o.u).get("kits13"), "plates", "on a train")
	check(Look.card("a_spaag", {"armour": "plates"}, TEAM) != Look.card("a_spaag", {}, TEAM), "the card of a design")
	check_eq(Look.card("a_spaag", {"armour": "plates"}, TEAM), Look.card("a_spaag", {"armour": "plates"}, TEAM), "kept")
	check_eq(Look.icon("a_spaag", {"armour": "plates"}), Look.icon("a_spaag", o.u), "the icon of a design and of its vehicle")
	check(Look.icon("a_spaag", {"armour": "plates"}) != ArtCatalog.icon("a_spaag"), "an icon of its own")
	check(Look.has("mbt", "slat") and not Look.has("logistics_truck", "slat"), "which pictures there are")
	view.free()
	o.el.free()


## Borer branches come in the same format from a folder of their own. The stand-in here uses a kit picture that exists, in the test only.
func test_a_borer_branch() -> void:
	var def := "a_mb_atlas"
	var frames: Array = ArtCatalog.manifest().vehicles[def].frames
	var zero := []
	for r in 8:
		var line := []
		for i in frames.size():
			line.append([0, 0])
		zero.append(line)
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")).packs13
	var e: Dictionary = (man["a_old_tank|plates"] as Dictionary).duplicate(true)
	var col := []
	col.resize(frames.size())
	col.fill(0)
	var branch := "continuous_liner"
	check(CS7.is_seen(branch), "a branch is seen")
	e.merge({"of": def, "nf": frames.size(), "col": col, "off": zero, "off2": zero}, true)
	Look.clear()
	Look.man(true).merge(Look.read(KITS + "/", {def + "|" + branch: e}), true)
	var w := _field()
	var el := _layer(true)
	var base := _drawn(el, w)
	var id: int = w.spawn_unit(def, 0, Vector2(20, 20))
	_fit(w, w.entities[id], {"branch": branch})
	check_eq(_look(w), {id: branch}, "in the snapshot")
	check_eq(_names(_kits(el, _own(_drawn(el, w), base))), ["a_old_tank_plates_2x"], "over the borer on the map")
	check(ArtCatalog.entity_sprite(w.entities[id], TEAM, 0.0).has("kit"), "and on a floor")
	el.free()
	Look.clear()


# ---------------------------------------------------------------- kept pushes
## The kit pushes of a layer that has long been drawing this world must be the ones a layer made this moment pushes.
func _as_fresh(o: Dictionary, what: String, hd := true, t := 10.0) -> Array:
	var rows := []
	var up: Array = (Look._mast.get(o.id, [0, t]) as Array).duplicate()
	for el in [o.el, _layer(hd)]:
		if el != o.el:
			_drawn(el, _field(), t)
			Look._mast[o.id] = up.duplicate()
		var kits := _kits(el, _drawn(el, o.w, t))
		rows.append(kits.map(func(x): return [x[0], el.art.hurt_tex[x[1][0] - BatchArt.HURT_BASE]] + x[1].slice(1)))
		if el != o.el:
			el.free()
	check_eq(rows[0], rows[1], what + ": the kept pushes are the ones a new layer makes")
	return rows[0]


func test_a_kept_push_is_never_stale() -> void:
	for def in ["mbt", "a_laser_tank", "g7_cn_strike_apc"]:
		var o := _one(def, "plates|cage")
		var first := _as_fresh(o, def + " new")
		check(first.size() >= 2, def + ": its kits")
		check_eq(_as_fresh(o, def + " drawn again"), first, def + ": the same again")
		var bk: Dictionary = Look.book(o.el.art, def, "plates|cage", 2)
		check(not bk.hull.is_empty() and bk.wait.is_empty(), def + ": kept")
		_fit(o.w, o.u, _packs("slat"))
		var slat := _as_fresh(o, def + " refitted")
		check(not slat.is_empty() and slat.all(func(x): return String(x[0]).contains("slat")), def + ": the slat cage alone")
		_fit(o.w, o.u, _packs("plates|cage"))
		check_eq(_as_fresh(o, def + " refitted back"), first, def + ": the first kits again")
		o.u.hp = o.u.max_hp * 0.3
		_as_fresh(o, def + " badly damaged")
		o.u.hp = o.u.max_hp
		check_eq(_as_fresh(o, def + " repaired"), first, def + ": as before the damage")
		for i in 8:
			o.u.facing = i * PI / 4.0
			_drawn(o.el, o.w, 20.0 + i * 5.0)
			_as_fresh(o, "%s heading %d" % [def, i], true, 25.0 + i * 5.0)
		o.u.owner = 1
		_as_fresh(o, def + " taken over", true, 70.0)
		o.w.destroy(o.id, "test")
		o.w.step()
		check(_kits(o.el, _drawn(o.el, o.w, 75.0)).is_empty(), def + ": nothing over its wreck")
		o.el.free()


func test_kept_pushes_after_loading_clearing_and_in_the_other_density() -> void:
	var o := _one("ifv", "slat|mast")
	var first := _as_fresh(o, "new")
	var path := "user://test_package_keep13.sav"
	check_eq(SaveSystem.save(o.w, path), "", "save")
	_fit(o.w, o.u, _packs("plates"))
	check(_as_fresh(o, "refitted after the save") != first, "other kits")
	var w: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if check(w != null, "load"):
		check_eq(_as_fresh({"w": w, "el": o.el, "id": o.id}, "loaded into the same view"), first, "the kits of the save")
	_fit(o.w, o.u, _packs("slat|mast"))
	check_eq(_as_fresh(o, "back"), first, "as at first")
	# soft pictures and back in the same view
	o.el.art.hd = false
	o.el.art._ec.clear()
	var soft := _as_fresh(o, "soft", false)
	check(not soft.is_empty() and soft.all(func(x): return not String(x[0]).ends_with("_2x")), "soft kits: %s" % [soft.map(func(x): return x[0])])
	o.el.art.hd = true
	o.el.art._ec.clear()
	check_eq(_as_fresh(o, "sharp again"), first, "sharp kits")
	# the pictures are forgotten and read again: other textures
	Look.clear()
	var again := _as_fresh(o, "read again")
	check_eq(again.map(func(x): return x[0]), first.map(func(x): return x[0]), "the same kits")
	check(again.size() == first.size() and again[0][1] != first[0][1], "in new textures")
	# out of the view and back
	var id2: int = o.w.spawn_unit("ifv", 0, Vector2(26, 20))
	check_eq(_as_fresh(o, "a second, bare vehicle").size(), first.size(), "kits on the first only")
	o.w.destroy(id2, "test")
	_fit(o.w, o.u, {})
	check(_as_fresh(o, "taken off").is_empty(), "none")
	o.el.free()


## The tint belongs to the moment, not to the picture: the same book draws both.
func test_a_tint_is_not_kept() -> void:
	var o := _one("a_old_tank", "plates")
	var bk: Dictionary = Look.book(o.el.art, "a_old_tank", "plates", 2)
	for c in [Color.WHITE, Color(1, 1, 1, 0.4), Color(0.5, 1, 0.5)]:
		o.el._n = 0
		Look.push(o.el, bk, "hull", 0, 1, Vector2(40, 30), 1, 7.0, c)
		check_eq([o.el._n, o.el._mod[0]], [1, c], "tint")
		o.el._n = 0
		Look.push(o.el, bk, "hull", 0, 1, Vector2(140, 30), 0, 9.0, c)
		check_eq(o.el._dst[0].x, 140.0 + (bk.hull[4][0][2] as Vector2).x, "its place")
	o.el.free()


## A frame whose picture is not there yet is asked for again until it is; only then it is kept.
func test_no_push_is_kept_while_a_picture_is_missing() -> void:
	var o := _one("a_laser_tank", "slat|cage")
	Look.clear()
	check(Look.ready("a_laser_tank", "slat|cage", 2), "both sheets read")
	Look.async = true
	Look._up_frame = Engine.get_process_frames()   # the renderer has got enough in this frame
	Look._up_bytes = Look.UP_BYTES + 1
	check(_kits(o.el, _drawn(o.el, o.w)).is_empty(), "no texture yet")
	var bk: Dictionary = Look.book(o.el.art, "a_laser_tank", "slat|cage", 2)
	check(bk.hull.is_empty() and bk.wait.size() == 1, "not kept")
	Look._up_bytes = Look.UP_BYTES   # room for exactly one more
	OS.delay_msec(Look.WAIT_MS + 5)
	check_eq(_kits(o.el, _drawn(o.el, o.w)).size(), 1, "the first of the two")
	check(bk.hull.is_empty(), "half a list is not kept")
	check_eq(_kits(o.el, _drawn(o.el, o.w)).size(), 1, "it stays until the next look")
	Look._up_bytes = 0
	OS.delay_msec(Look.WAIT_MS + 5)
	check_eq(_kits(o.el, _drawn(o.el, o.w)).size(), 2, "both")
	check(bk.hull.size() == 1 and bk.wait.is_empty(), "kept now")
	Look.async = false
	_as_fresh(o, "after loading in pieces")
	o.el.free()


## Hi-def kits have offsets of their own, half a pixel finer: wherever the two differ, each density uses its own.
func test_each_density_has_its_own_offsets() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")).packs13
	var els := [_layer(false), _layer(true)]
	var n := 0
	for key in man:
		var def: String = String(key).get_slice("|", 0)
		var pid: String = String(key).get_slice("|", 1)
		var e: Dictionary = man[key]
		var found := 0
		if not e.has("file") or not def in ["mbt", "ifv", "a_old_tank", "a_apc", "logistics_truck", "a_spaag"]:
			continue
		var part: Dictionary = Look.plan(def, pid).hull[0]
		for fi in int(e.nf):
			for row in 8:
				var one := Vector2(e.off[row][fi][0], e.off[row][fi][1])
				var two := Vector2(e.off2[row][fi][0], e.off2[row][fi][1]) * 0.5
				if one == two or part.col[fi] < 0 or found >= 3:
					continue
				found += 1
				for k in [1, 2]:
					var bk := Look.book(els[k - 1].art, def, pid, k)
					els[k - 1]._n = 0
					Look.push(els[k - 1], bk, "hull", fi, row, Vector2(100, 100), 0, 5.0, Color.WHITE)
					var c = Look.cell(part, fi, row, k)
					check_eq(els[k - 1]._dst[0], Vector2(100, 100) + (c[1] as Vector2) + (one if k == 1 else two), "%s frame %d row %d density %d" % [key, fi, row, k])
		n += found
	check(n >= 6, "places where they differ: %d" % n)
	for el in els:
		el.free()


## On a floor the turret of a split tank is laid over the hull's kits; the body under them is the one without a turret.
func test_a_floor_picture_has_one_turret() -> void:
	var was := ArtCatalog.hd_on
	for hd in [false, true]:
		ArtCatalog.hd_on = hd
		for def in ["mbt", "ifv"]:
			var o := _one(def, "plates")
			var spec: Dictionary = ArtCatalog.manifest().vehicles[def]
			var spr: Dictionary = ArtCatalog.entity_sprite(o.u, TEAM, 0.0)
			var fi := maxi(0, ArtCatalog.unit_frame(o.u, spec, 0.0))
			var row := ArtCatalog.facing_index(float(o.u.facing))
			var bare: int = Look.columns(def, spec, fi, false, o.id, 1.0, 0.0).x
			check(bare != fi, "%s: a frame without the turret" % def)
			var got := _pic(spr.texture)
			check_eq(_unlike(got, Look.body_image(spec, bare, row, TEAM, 2 if hd else 1)), 0, "%s: the hull alone" % def)
			check(_unlike(got, Look.body_image(spec, fi, row, TEAM, 2 if hd else 1)) > 100, "%s: not the whole tank" % def)
			o.el.free()
	ArtCatalog.hd_on = was


## The cropped pictures of many sheets do not pile up: older ones are kept packed and come out as they went in.
func test_old_sheets_are_kept_packed() -> void:
	Look.clear()
	var man: Dictionary = Look.man(true)
	var first := Look.plan("a_laser_tank", "slat").hull[0] as Dictionary
	var was := []
	for r in 8:
		was.append((Look.cell(first, 0, r, 2)[0] as Image).get_data())
	var over := false
	for key in man:
		Look.ready(String(key).get_slice("|", 0), String(key).get_slice("|", 1), 2)
		check(Look._img_bytes <= maxi(Look.IMG_MAX, Look._img.values().max()), "no more than IMG_MAX")
		over = over or not Look._img.has(first.file[1])
		if over:
			break
	check(over, "the first sheet was packed")
	var sum := 0
	for path in Look._sheets:
		for c in Look._sheets[path]:
			sum += (c[0] as Image).get_data().size() if c[0] != null else 0
	check_eq(sum, Look._img_bytes, "bytes counted")
	for r in 8:
		var c: Array = Look._cell(first, 0, r, 2)
		check(c[0] == null, "packed")
		var tex: Texture2D = Look.texture(c, 2)
		check_eq(_pic(tex).get_data(), was[r], "its texture, heading %d" % r)
		check_eq(Look.image(c).get_data(), was[r], "for a floor picture, heading %d" % r)
		check_eq((Look.cell(first, 0, r, 2)[0] as Image).get_data(), was[r], "unpacked, heading %d" % r)
	Look.clear()


# ---------------------------------------------------------------- the twelve borer branches
## Every branch lies on its own borer, last of all its pictures (over the cutter), where its manifest puts it.
func test_the_twelve_branches() -> void:
	Look.clear()
	var dir: String = Look.DIRS[1]
	if not check(FileAccess.file_exists(dir + "manifest.json"), "the art job's manifest"):
		return
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json")).packs13
	var spins := 0
	var borers := {}
	for key in man:
		var def: String = String(key).get_slice("|", 0)
		var branch: String = String(key).get_slice("|", 1)
		borers[def] = true
		check(CS7.is_seen(branch), "%s is seen" % branch)
		check_eq(String(CS7.BRANCHES.get(branch, {}).get("base", "")), def, "%s: the game knows it for this borer" % branch)
		var o := _one(def, "")
		o.u.facing = 0.0
		_drawn(o.el, o.w, 10.0)
		var bare := _own(_drawn(o.el, o.w, 20.0), o.base)
		_fit(o.w, o.u, {"branch": branch})
		var full := _own(_drawn(o.el, o.w, 20.0), o.base)
		var kits := _kits(o.el, full)
		if check_eq(_names(kits), [String(man[key].hd_file).trim_suffix(".png")], "%s: its picture" % key):
			check_eq(full.slice(0, -1), bare, "%s: the borer itself is drawn as before" % key)
			check_eq(full.find(kits[0][1]), full.size() - 1, "%s: over everything else" % key)
			spins += 1 if bare.size() > 1 else 0
			var fi: int = o.el.drawn7[o.id][0]
			var row: int = o.el.drawn7[o.id][1]
			var cell: Array = Look.cell(Look.plan(def, branch).hull[0], fi, row, 2)
			var off := Vector2(man[key].off2[row][fi][0], man[key].off2[row][fi][1]) * 0.5
			check_eq(kits[0][1][3], (o.el.drawn7[o.id][2] as Vector2) + (cell[1] as Vector2) + off, "%s: its place" % key)
		var spr: Dictionary = ArtCatalog.entity_sprite(o.u, TEAM, 0.0)
		check(spr.has("kit"), "%s: on a floor" % key)
		check(Look.card(def, {"branch": branch}, TEAM) != Look.card(def, {}, TEAM), "%s: on its card" % key)
		o.w.destroy(o.id, "test")
		o.w.step()
		check(_kits(o.el, _drawn(o.el, o.w, 21.0)).is_empty(), "%s: none on its wreck" % key)
		o.el.free()
	check_eq([man.size(), borers.size()], [12, 12], "twelve branches for twelve borers")
	check(spins >= 10, "borers with a cutter picture: %d" % spins)
	Look.clear()


## While the pictures of its kits are being read, a parked vehicle is drawn as it is, whole, and not as an empty or a wrong frame.
func test_a_floor_picture_before_its_kits_are_read() -> void:
	for def in ["mbt", "a_old_tank"]:
		var o := _one(def, "plates")
		var plain: Dictionary = o.u.duplicate()
		plain.erase("design13")
		var want := _pic(ArtCatalog.entity_sprite(plain, TEAM, 0.0).texture)
		Look.clear()
		Look.async = true
		var spr: Dictionary = ArtCatalog.entity_sprite(o.u, TEAM, 0.0)
		check(not spr.has("kit"), "%s: no kit yet" % def)
		check_eq(_unlike(_pic(spr.texture), want), 0, "%s: the vehicle itself" % def)
		var t0 := Time.get_ticks_msec()
		while not ArtCatalog.entity_sprite(o.u, TEAM, 0.0).has("kit") and Time.get_ticks_msec() - t0 < 20000:
			OS.delay_msec(2)
		check(ArtCatalog.entity_sprite(o.u, TEAM, 0.0).has("kit"), "%s: then with its kit" % def)
		Look.async = false
		o.el.free()


## Frames that look alike share one floor picture: never those of two different sets of packages, wherever their pictures lie.
func test_two_sets_of_packages_never_share_a_picture() -> void:
	var by_def := {}
	for key in (JSON.parse_string(FileAccess.get_file_as_string(KITS + "/manifest.json")) as Dictionary).packs13:
		var def := String(key).get_slice("|", 0)
		by_def[def] = by_def.get(def, []) + [String(key).get_slice("|", 1)]
	var n := 0
	var twins := 0
	for def in by_def:
		var seen := {}
		var places := {}
		for pid in by_def[def]:
			if Look.plan(def, pid).hull.is_empty() and Look.plan(def, pid).late.is_empty():
				continue
			for row in 8:
				var sig := Look._sig(def, pid, Vector2i(0, -1), row, 1)
				check(not seen.has(sig), "%s: %s and %s" % [def, pid, seen.get(sig, "")])
				seen[sig] = pid
				var place := sig.replace("|%s|" % pid, "|")
				twins += 1 if places.has(place) else 0
				places[place] = true
				n += 1
	check(n >= 200, "pictures compared: %d" % n)
	print("    package_art13: %d floor pictures, %d of them differ from another in the package alone" % [n, twins])
