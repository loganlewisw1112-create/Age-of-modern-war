extends "res://tests/test_base.gd"
## B-330, B-333, B-334: a damaged freight carrier looks damaged wherever the game draws it (bunker floor, portal ring, lift, surface), and the vehicle it
## carries is drawn at and in the portal ring, cut like the carrier. The pictures themselves are checked in test_floor_view13.gd (test_b330_*).
## Newer functions are called through `ffv` (untyped), so this file also loads, and fails, on code without the fix.

const FFV = preload("res://presentation/view/full_floor_view13.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const Overlay = preload("res://presentation/view/overlay_layer.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const PV = preload("res://presentation/view/portal_view13.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const CARRIER := "a_g13_carrier"
var ffv: Variant = FFV


func _carrier(w: SimWorld) -> Dictionary:
	var id: int = w.spawn_unit(CARRIER, 0, Vector2(20, 20))
	var u: Dictionary = w.entities[id]
	w.entities.erase(id)
	return u


# ---------------------------------------------------------------- the bunker view
## The view with its ring drawing written down instead of drawn.
class RingView extends "res://presentation/view/under_floor_view.gd":
	var cut: Array = []
	var lines: Array = []
	func _draw_in_ring(tex: Texture2D, at: Vector2, _flip: bool, mod: Color, ring: Dictionary, size_in := Vector2.ZERO) -> void:
		cut.append({"tex": tex, "at": at, "mod": mod, "ring": ring, "size": size_in})
	func _line_in_ring(a: Vector2, b: Vector2, col: Color, width: float, pieces: Array) -> void:
		lines.append([a, b, pieces, col, width])


func _ring_view(w: SimWorld) -> RingView:
	var v := RingView.new()
	v.mv = {"_world": w}
	v.content_rect = Rect2(0, 60, 1500, 640)
	return v


## The cut record _draw_unit gets for a carrier wholly behind the wall plane, so its fires are drawn through the opening too.
func _deep(zone: String) -> Dictionary:
	var at := Vector2(5.0, 3.0) if zone == "n" else Vector2(3.0, 5.0)
	var eye := Vector2(5.0, 5.8) if zone == "n" else Vector2(5.8, 5.0)
	return {"zone": zone, "plane": 5.0, "cell": at, "key_cell": eye, "half_len": 1.4, "hw": 0.9, "h": 88.0, "lead": 0.0}


func _load(u: Dictionary, load: String) -> void:
	u["cargo"] = {}
	if load == "goods":
		u.cargo["goods"] = {"fuel": SimWorld.Network13.Freight13.load_max()}
	elif load == "vehicle":
		u.cargo["vehicle"] = {"id": 990001, "def": "ifv", "owner": 0, "hp": 10.0, "max_hp": 10.0}


func test_b330_the_bunker_floor_draws_the_damage() -> void:
	var w := make_world({"network13": true})
	var u := _carrier(w)
	var v := _ring_view(w)
	for i in 8:
		var seen: Array = []
		for frac in [1.0, 0.40, 0.15, 1.0]:
			u.hp = float(u.max_hp) * frac
			seen.append(v.unit_pictures({"unit": u, "cell": Vector2(5, 5), "facing": float(i) * PI / 4.0, "side": 0}).sprite.texture)
		check(seen[0] != seen[1] and seen[0] != seen[2] and seen[1] != seen[2] and seen[0] == seen[3], "facing %d: whole, light, heavy, repaired" % i)
	v.free()


## The view on the open floor with its drawing written down (a hostile slot: no hp bar, nothing drawn natively).
class FloorView extends "res://presentation/view/under_floor_view.gd":
	var log: Array = []
	func _blit(_pic: Dictionary, _mod: Color) -> void:
		log.append("body")
	func _draw_passenger13(_slot: Dictionary, _pics: Dictionary, _mod: Color, _ring := {}) -> void:
		log.append("load")
	func _draw_fires13(slot: Dictionary, _pics: Dictionary, deck: String, _mod: Color, ring := {}) -> void:
		log.append("fires %s %d" % [deck, ring.size()])


func test_b330_the_open_floor_draws_the_fires_last() -> void:
	var w := make_world({"network13": true})
	var u := _carrier(w)
	u.hp = float(u.max_hp) * 0.15
	var v := FloorView.new()
	v.mv = {"_world": w}
	v._draw_unit({"unit": u, "cell": Vector2(5, 5), "facing": 0.0, "side": 0, "hostile": true})
	check_eq(v.log, ["body", "load", "fires  0"], "the body, its load, the fires over both")
	v.free()


const BAY_FAR := [0, 1, 5, 6, 7]   # facing rows where the blown battery bay is on the far side


## Four chains of two lines each (the dark one and the light one a pixel above it), every line cut like the carrier they lie on.
func _check_chains(v: RingView, loaded: bool, what: String) -> void:
	if not check_eq(v.lines.size(), 8 if loaded else 0, what + ": both lines of the four chains of a carried vehicle") or not loaded:
		return
	var pics_at: Vector2 = v.cut[0].at
	var pieces: Array = v._ring_cut(pics_at, v.cut[0].size, v.cut[0].ring)
	for i in 4:
		var dark: Array = v.lines[i * 2]
		var light: Array = v.lines[i * 2 + 1]
		check(light[0] == dark[0] + Vector2(0, -1) and light[1] == dark[1] + Vector2(0, -1), what + ": the light line lies on the dark one")
		check(dark[3] == Color(0.16, 0.17, 0.18) and dark[4] == 2.0 and light[3] == Color(0.55, 0.57, 0.6) and light[4] == 1.0, what + ": the chain's two colours")
		check(dark[2] == pieces and light[2] == pieces, what + ": cut and darkened like the carrier")


func test_b330_b334_the_ring_draws_damage_and_load() -> void:
	var w := make_world({"network13": true})
	var u := _carrier(w)
	var v := _ring_view(w)
	var parts := {"empty": 1, "goods": 1, "vehicle": 4}   # the carrier; with a vehicle: the carrier, the bed layer, the vehicle, the lash layer
	var fires := {"empty": 2, "goods": 1, "vehicle": 1}
	for zone in ["n", "w"]:
		var ring := _deep(zone)
		for load in parts:
			_load(u, load)
			for i in 8:
				var seen: Array = []
				for frac in [1.0, 0.40, 0.15, 1.0]:
					u.hp = float(u.max_hp) * frac
					v.cut = []
					v.lines = []
					v._draw_unit({"unit": u, "cell": ring.cell, "facing": float(i) * PI / 4.0, "side": 0, "moving": true, "ring": ring})
					seen.append(v.cut)
					_check_chains(v, load == "vehicle", "%s %s, facing %d" % [zone, load, i])
				var what := "%s %s, facing %d: " % [zone, load, i]
				var n: int = parts[load]
				var plumes: int = int(fires[load]) - int(i in BAY_FAR)   # b330.review3: a far-side plume is left out at the ring
				if not check_eq(seen.map(func(x): return x.size()), [n, n, n + plumes, n], what + "the carrier, its load, and the moving smoke when heavy"):
					continue
				check(seen[0][0].tex != seen[1][0].tex and seen[0][0].tex != seen[2][0].tex and seen[1][0].tex != seen[2][0].tex, what + "whole, light and heavy differ in the ring")
				check(seen[3][0].tex == seen[0][0].tex, what + "repaired, whole again")
				check(seen.all(func(x): return x.all(func(q): return q.ring == ring)), what + "every part is cut by the carrier's own record")
	v.free()


## The carried vehicle at the ring is the one the open floor draws: same layers, same order, same place (B-334).
func test_b334_the_vehicle_in_the_ring_sits_where_it_sits_on_the_floor() -> void:
	var w := make_world({"network13": true})
	var u := _carrier(w)
	_load(u, "vehicle")
	var v := _ring_view(w)
	var entry := FFV.carrier_entry()
	var ring := _deep("n")
	for i in 8:
		var facing := float(i) * PI / 4.0
		var slot := {"unit": u, "cell": ring.cell, "facing": facing, "side": 0, "moving": true, "ring": ring}
		v.cut = []
		v.lines = []
		v._draw_unit(slot)
		if not check_eq(v.cut.size(), 4, "facing %d: carrier, bed, vehicle, lash" % i):
			continue
		var pics: Dictionary = v.unit_pictures(slot)
		var row := ArtCatalog.facing_index(facing)
		var k: float = (pics.size as Vector2).x / float(entry.fw)
		var parts := FFV.carrier_parts(entry, row, 3, true)
		check(v.cut[1].tex == ffv.layer_pic("bed_3", row) and v.cut[3].tex == ffv.layer_pic("lash_3", row), "facing %d: the vehicle stands between the bed and the lash layer" % i)
		check(v.cut[1].at == pics.at and v.cut[3].at == pics.at and v.cut[1].size == pics.size and v.cut[3].size == pics.size, "facing %d: both layers on the carrier's own cell" % i)
		var spr := ArtCatalog.entity_sprite({"id": 990001, "def": "ifv", "kind": "unit", "facing": facing + PI}, Color(0.5, 0.7, 0.9), v._t)
		var spot: Dictionary = parts.filter(func(q): return String(q.kind) == "passenger")[0]
		var want: Dictionary = v.floor_pictures(spr, (pics.at as Vector2) + (spot.anchor as Vector2) * k)
		check(v.cut[2].at == want.at and v.cut[2].size == want.size, "facing %d: at the row's deck anchor" % i)
		var hull := Rect2(pics.at, pics.size)
		check(hull.encloses(Rect2(want.at, want.size).grow(-4.0)), "facing %d: over the carrier" % i)
		for q in v.lines:
			check(hull.grow(1.0).has_point(q[0]) and hull.grow(1.0).has_point(q[1]), "facing %d: chains over the carrier" % i)
	v.free()


## Whether `p` lies in the convex polygon `pts`, `slack` px outside allowed.
func _inside(pts: PackedVector2Array, p: Vector2, slack: float) -> bool:
	var sg := 1.0 if PV._signed_area(pts) >= 0.0 else -1.0
	for k in pts.size():
		var h: Array = PV._inner(pts[k], pts[(k + 1) % pts.size()], sg)
		if (h[0] * p.x + h[1] * p.y + h[2]) / maxf(Vector2(h[0], h[1]).length(), 0.0001) < -slack:
			return false
	return true


func test_b334_chains_are_cut_by_the_opening_and_darken() -> void:
	var pv: Variant = PV
	var rect := Rect2(0, 0, 200, 200)
	var centre := Vector2(5.0, 4.6)
	var at := Vector2((centre.x - centre.y) * 32.0, (centre.x + centre.y) * 16.0) - Vector2(100, 130)
	rect.position = at
	var pieces: Array = PV.ring_pieces(rect, "n", 5.0, centre, 1.4, 0.9, 88.0)
	check(pieces.size() > 3, "a carrier astride the wall is cut into pieces")
	var kept := 0
	var dark := 0
	for i in 40:
		var a := at + Vector2(5.0 * i, 20.0 + 3.0 * i)
		var b := at + Vector2(200.0 - 4.0 * i, 190.0 - 2.0 * i)
		var got: Array = pv.line_pieces(pieces, a, b)
		var long := 0.0
		for q in got:
			long += (q[0] as Vector2).distance_to(q[1])
			dark += int((q[2] as Color).r < 0.95)
			var mid := (q[0] as Vector2).lerp(q[1], 0.5)
			check(pieces.any(func(pc): return _inside(pc.pts, mid, 0.05)), "line %d: inside the cut picture" % i)
		var want := 0.0
		for s in 400:
			var p := a.lerp(b, (s + 0.5) / 400.0)
			if pieces.any(func(pc): return _inside(pc.pts, p, 0.0)):
				want += a.distance_to(b) / 400.0
		check(absf(long - want) < 2.0, "line %d: all of it that shows (%.1f of %.1f px)" % [i, long, want])
		kept += int(long > 0.0)
	check(kept > 10 and dark > 10, "lines shown %d, darkened pieces %d" % [kept, dark])


# ---------------------------------------------------------------- the lift and the surface (B-333)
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


## What the surface layer pushes for the world: [[page, src, size, dst, dsz, mod], ...] in drawing order.
func _drawn(el, w: SimWorld, t := 10.0) -> Array:
	RenderSnap.build(w)
	el.mv.snap = RenderSnap.latest(w).duplicate()
	el.mv.t = t
	el._refresh(false, false)
	var out: Array = []
	for k in el._sorted:
		var i: int = k % EntityLayer.IDX_MUL
		out.append([el._page[i], el._src[i], el._size[i], el._dst[i], el._dsz[i], el._mod[i]])
	return out


func _layer(hd: bool) -> ViewEL:
	var el := ViewEL.new()
	el.art.hd = hd
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	el.mv = StubMV.new()
	return el


## The carrier's own pushes: what is not in `base`, the drawing of the same world without it.
func _own(list: Array, base: Array) -> Array:
	return list.filter(func(q): return not base.has(q))


## The ground point a body push of unit `id` stands on (whole frames are stored cropped, damaged ones as the full cell).
func _ground(el, id: int, q: Array) -> Vector2:
	var c: Array = el.art._ec[id]
	if int(q[0]) >= 1 << 14:
		var pv: Array = ArtCatalog.manifest().vehicles[CARRIER].pivot
		return (q[3] as Vector2) + Vector2(float(pv[0]), float(pv[1]))
	var k: int = (c[38] as PackedVector2Array).find(q[1])
	return (q[3] as Vector2) - (c[6] if k < 0 else (c[40] as PackedVector2Array)[k])


func test_b333_the_surface_draws_the_damage_in_8_facings_standing_and_driving() -> void:
	for hd in [true, false]:
		var w := make_world()
		var el := _layer(hd)
		_drawn(el, w)
		var base := _drawn(el, w)
		var id: int = w.spawn_unit(CARRIER, 0, Vector2(20, 20))
		var u: Dictionary = w.entities[id]
		_drawn(el, w)
		for i in 8:
			u.facing = float(i) * PI / 4.0
			var seen: Array = []
			for frac in [1.0, 0.5, 0.40, 0.15, 1.0]:
				u.hp = float(u.max_hp) * frac
				seen.append(_own(_drawn(el, w), base))
			var what := "hd %s facing %d: " % [hd, i]
			if not check(seen.all(func(x): return not x.is_empty()), what + "drawn"):
				continue
			check(seen[0] == seen[1] and seen[0] == seen[4], what + "whole at full hp, at half and when repaired")
			check(seen[2][0][0] != seen[0][0][0] and seen[3][0][0] != seen[0][0][0] and seen[2][0][0] != seen[3][0][0], what + "light and heavy have their own pictures")
			check_eq([seen[0].size(), seen[2].size(), seen[3].size()], [1, 1, 3], what + "a body, and two fires when heavy")
			for s in [2, 3]:
				check(_ground(el, id, seen[s][0]).is_equal_approx(_ground(el, id, seen[0][0])), what + "the body does not move: %s, %s" % [_ground(el, id, seen[s][0]), _ground(el, id, seen[0][0])])
		el.free()


## The damaged body on the surface is the bunker's: the very frame the unit is drawn with, plus the approved layer (0 px differ), in every frame and facing.
func test_b333_the_surface_picture_is_the_bunkers() -> void:
	var art := BatchArt.new()
	var spec: Dictionary = ArtCatalog.manifest().vehicles[CARRIER]
	var team := Color(0.3, 0.5, 0.9)
	var a: Variant = art
	for lvl in [1, 2]:
		for row in 8:
			for fi in (spec.frames as Array).size():
				if not check(a.resolve_hurt(CARRIER, fi, row, lvl, false, team), "level %d row %d frame %d" % [lvl, row, fi]):
					return
				var whole := ArtCatalog._image(String(spec.file)).get_region(Rect2i(fi * 185, row * 148, 185, 148))
				var mask := ArtCatalog._image(String(spec.mask)).get_region(Rect2i(fi * 185, row * 148, 185, 148))
				ffv.hurt_cell(whole, mask, String(spec.frames[fi]), ffv.HURT_LEVELS[lvl], row, 1)
				ArtCatalog.tint_bytes(whole, mask, ArtCatalog.tint_lut(team))
				if (a.page_texture(a.out_page) as Texture2D).get_image().get_data() != whole.get_data():
					check(false, "level %d row %d frame %d differs" % [lvl, row, fi])
					return
	check_eq(art.atlas.pages.size() + art.hd_atlas.pages.size(), 0, "no packed page is touched")


## Other units: a damaged carrier beside them changes none of their pushes and no packed page.
func test_b333_other_units_are_drawn_as_before() -> void:
	var w := make_world()
	var ids: Array = []
	for d in ["ifv", "mbt", "rifleman", "logistics_truck"]:
		ids.append(w.spawn_unit(d, 0, Vector2(14 + 2 * ids.size(), 14)))
		w.entities[ids[-1]].hp = float(w.entities[ids[-1]].max_hp) * 0.2
	var id: int = w.spawn_unit(CARRIER, 0, Vector2(26, 26))
	var u: Dictionary = w.entities[id]
	var el := _layer(true)
	_drawn(el, w)
	w.entities.erase(id)
	var rest := _drawn(el, w)
	w.entities[id] = u
	_drawn(el, w)
	var before := _drawn(el, w)
	var pages: Array = el.art.atlas.pages.map(func(p): return (p.img as Image).get_data().size()) + [el.art.hd_atlas.pages.size()]
	u.hp = float(u.max_hp) * 0.15
	var after := _drawn(el, w)
	check(rest.size() > 3 and _own(before, rest).size() == 1, "%d other pushes, one for the carrier" % rest.size())
	check_eq(after.filter(func(q): return rest.has(q)), rest, "their pushes are the same, in the same order")
	check_eq(el.art.atlas.pages.map(func(p): return (p.img as Image).get_data().size()) + [el.art.hd_atlas.pages.size()], pages, "no page was added or grown")
	check(after.size() == before.size() + 2, "only the carrier's two fires are new")
	el.free()


func test_b333_the_lift_knows_and_shows_the_damage() -> void:
	var w := make_world()
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, hq.cell + Vector2i(8, 8), true)]
	w.sys_state[Understrike.OPERATIONS] = {int(e.id): true}
	var u := _carrier(w)
	u.hp = float(u.max_hp) * 0.15
	e["understrike_lift"] = {"phase": "roll_out", "ticks": 5, "up": true, "units": [u], "points": [Vector2(31, 33)]}
	RenderSnap.build(w)
	var shafts: Array = RenderSnap.latest(w).get("understrike_shafts", [])
	if not check_eq(shafts.size(), 1, "the shaft is in the snapshot"):
		return
	var v: Dictionary = shafts[0].vehicles[0]
	check(v.get("hp") == u.hp and v.get("max_hp") == u.max_hp, "with its vehicle's hp: %s" % str(v))
	var o: Variant = Overlay
	var proxy := {"id": u.id, "def": u.def, "kind": "unit", "facing": 0.0, "moving": true}
	var got: Dictionary = o._lift_sprite(v, proxy, Color.WHITE, 0.0)
	var whole: Dictionary = o._lift_sprite(v.merged({"hp": u.max_hp}, true), proxy, Color.WHITE, 0.0)
	check(got.texture != whole.texture and got.offset == whole.offset, "drawn damaged, at the same place")
