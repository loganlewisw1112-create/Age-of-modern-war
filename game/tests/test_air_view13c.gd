extends "res://tests/air13c_base.gd"
## G13 slice 5: a whole fight watched through every air wing view beside the same fight nobody watches: the two worlds stay the same. And what stands in front of
## a low aircraft is drawn in front of it, while the entity layer's list keeps its order.

const Surface = preload("res://presentation/view/air_surface13.gd")
const AirFloor = preload("res://presentation/view/air_floor13.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const MatchViewScript = preload("res://presentation/match_view.gd")
const MinimapScript = preload("res://presentation/hud/minimap.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const CameraRig = preload("res://presentation/view/camera_rig.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const AirArt13 = preload("res://presentation/art/air_art13.gd")
const RenderSnap = preload("res://sim/render_snap.gd")


## Stands in for the entity layer and the effects layer: keeps what they are given.
class Layer:
	extends Node2D
	var vis_units: Array = []
	var vis_sp := PackedVector2Array()
	const Y_OFF := 65536
	var got: Array = []
	var air_dy12 := {}
	var air_shadowed := {}
	var _fx: Array = []
	func _push(layer: int, y: float, page: int, _s: Rect2, _d: Vector2, _z: Vector2, _m: Color) -> void:
		got.append([layer, y, page])
	func _e():
		return self
	func explosion(_at: Vector2, _size: float, _mark: String) -> void:
		pass


func _view(w: SimWorld, fid: int) -> Dictionary:
	var mv = MatchViewScript.new()
	mv.world = w
	mv.player_fid = fid
	mv.camera = CameraRig.new()
	var s = Surface.new()
	s.mv = mv
	mv.air13 = s
	mv.fx_layer = null
	return {"mv": mv, "s": s, "el": Layer.new()}


func _drop(v: Dictionary) -> void:
	v.mv.air13 = null
	v.el.free()
	v.s.free()
	v.mv.camera.free()
	v.mv.free()


## Everything the player's screen asks the air wing views in one tick: the map, a click, the small map, all air floors.
func _look_at_all(w: SimWorld, v: Dictionary, e: Dictionary) -> void:
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	v.s.t += 0.05
	v.s._tick = int(w.tick)
	v.s._read = v.s.t - 0.03
	for ev in w.events:
		v.s.on_event(ev)
	v.s.read(w, 0)
	v.el.got.clear()
	v.s.begin(v.el)
	for id in w.entities.keys():
		var u: Dictionary = w.entities[id]
		var at := ViewUtil.iso(u.pos)
		if u.kind == "unit":
			if v.s.push_craft(v.el, id, String(u.def), at, 1.0, Color.WHITE):
				v.s.nose(id)
				v.s.ground_kind(u.pos)
		else:
			v.s.push_static(v.el, u, at, Color.WHITE)
			v.s.stands(id, at, Vector2(-60, -160), Vector2(120, 180))
			if String(u.def) in [Surface.PORTAL, Surface.RAMP, Surface.PAD]:
				v.s.ground_color(u)
		v.mv.entity_visible(u)
	if w.tick % 20 == 0:
		v.mv.entity_at(e.pos, false)
		var mm = MinimapScript.new()
		mm.mv = v.mv
		mm.SIZE = 206
		mm._map_w = int(w.map.w)
		mm._map_h = int(w.map.h)
		mm._rebuild_dots(w)
		mm.free()
		for f in e.understrike_floors:
			if AirFloor.uses(f):
				AirFloor.bounds(f)
				FFV.prop_items(v.el, f, "hall", w, e, v.s.t, Color.WHITE)


func _order_both(ws: Array, cmd: Callable, what: String) -> void:
	for i in ws.size():
		_ok(ws[i].w, cmd.call(ws[i]), what)


func test_a_fight_that_is_watched_is_the_same_fight() -> void:
	var ws: Array = []
	for i in 2:
		var w := _air_world()
		var e := _full(w, ["air_basilisk", "air_furies"])
		var s := {"w": w, "e": e, "jet": _craft(w, e, W), "vtol": _craft(w, e, G), "hawk": _hawks(w, e, 2)[0]}
		Furies13.stock_now(w, int(_fury(w, e).id), "strix", 6)
		s["t"] = _target(w, _spot(w, e, 18), "generator", 9000.0)
		for k in 3:
			w.spawn_unit("rifleman", 1, _spot(w, e, 16) + Vector2(k, 1))
		ws.append(s)
	check_eq(ws[0].w.state_hash(), ws[1].w.state_hash(), "a fair start")
	_order_both(ws, func(s): return _fly(s.jet, "strike", {"target_id": int(s.t.id)}), "the jet attacks")
	_order_both(ws, func(s): return _fly(s.vtol, "move", {"target": _spot(s.w, s.e, 15)}), "the VTOL goes out")
	_order_both(ws, func(s): return _fly(s.hawk, "patrol", {"target": _spot(s.w, s.e, 14)}), "a Basilisk patrols")
	_order_both(ws, func(s): return _fl(s.e, F, "air_drone_launch", {"drone": "strix", "count": 3, "target_id": int(s.t.id)}), "three Strix")
	var v := _view(ws[0].w, 0)
	var acts := {}
	var fired := {}
	var parted := ""
	for i in 3600:
		if i == 1300:
			_order_both(ws, func(s): return _to(s.jet, "air_home"), "the jet home")
			_order_both(ws, func(s): return _to(s.vtol, "air_home"), "the VTOL home")
			_order_both(ws, func(s): return _to(s.hawk, "air_home"), "the Basilisk home")
		if i == 3300:   # and one end of everything: portal and pad gone
			for s in ws:
				s.w.destroy(int(_tube(s.w, s.e).portal), "test", -1)
				s.w.destroy(int(_tube(s.w, s.e).pad), "test", -1)
			for ev in ws[0].w.events:   # made between two steps: the next step starts a new list
				v.s.on_event(ev)
		for s in ws:
			s.w.step()
		_look_at_all(ws[0].w, v, ws[0].e)
		for id in v.s.wing:
			acts["%s %s" % [v.s.wing[id].type, v.s.wing[id].act]] = true
			if String(v.s.wing[id].shot) != "":
				fired[String(v.s.wing[id].type)] = true
		if i % 50 == 0 or i == 3599:
			if ws[0].w.state_hash() != ws[1].w.state_hash():
				parted = "tick %d: %s" % [ws[0].w.tick, _diff(ws[0].w.to_dict(), ws[1].w.to_dict(), "")]
				break
	check_eq(parted, "", "watched and unwatched stay the same")
	for a in ["wyvern rise", "wyvern home", "gryphon rise", "gryphon home", "basilisk rise", "basilisk home", "furies out"]:
		check(acts.has(a), "%s was seen (%s)" % [a, acts.keys()])
	check(fired.has("wyvern"), "it came to a fight: %s" % [fired.keys()])
	check(not v.s.ruins.is_empty(), "the ruins were drawn")
	_drop(v)


func _air_at(alt_dm: int) -> Dictionary:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	_go(w, 5)
	_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 12)}), "off")
	_until(w, 1500, "in the air", func(): return w.entities.has(int(c.id)) and int(c.alt) >= 500)
	var v := _view(w, 0)
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	v.s.read(w, 0)
	v.s.wing[int(c.id)].merge({"alt": float(alt_dm), "alt0": float(alt_dm), "act": "hold", "fly": false}, true)
	var u: Dictionary = w.entities[int(c.id)]
	v["sp"] = ViewUtil.iso(u.pos)
	v["put"] = func() -> Array:
		v.el.got.clear()
		v.s.begin(v.el)
		v.s.push_craft(v.el, int(c.id), String(u.def), v.sp, 1.0, Color.WHITE)
		return v.el.got[-1] if not v.el.got.is_empty() else []
	v.put.call()
	AirArt13.shared().finish()
	v["id"] = int(e.id)   # any building that stands
	return v


func test_a_tower_in_front_hides_a_low_aircraft() -> void:
	var v := _air_at(100)
	var y: float = v.sp.y
	check_eq(int(v.put.call()[0]), 1, "nothing higher near: over everything")
	v.s.stands(v.id, v.sp + Vector2(0, 40), Vector2(-60, -260), Vector2(120, 290))
	var got: Array = v.put.call()
	check(int(got[0]) == 0 and float(got[1]) < y + 40.0 and float(got[1]) > y, "10 m up behind a tower of 23 m: before the tower in the list, after what is behind it (%s)" % [got])
	v.s.stands(v.id, v.sp + Vector2(0, 40), Vector2(-60, -110), Vector2(120, 140))
	check_eq(int(v.put.call()[0]), 1, "a building of 8 m: it is over it")
	v.s.stands(v.id, v.sp - Vector2(0, 40), Vector2(-60, -260), Vector2(120, 290))
	check_eq(int(v.put.call()[0]), 1, "a tower behind it never covers it")
	v.s.stands(v.id, v.sp + Vector2(400, 40), Vector2(-60, -260), Vector2(120, 290))
	check_eq(int(v.put.call()[0]), 1, "nor one beside it")
	_drop(v)
	v = _air_at(600)
	v.s.stands(v.id, v.sp + Vector2(0, 40), Vector2(-60, -260), Vector2(120, 290))
	check_eq(int(v.put.call()[0]), 1, "a jet at 60 m is over a tower of 23 m")
	_drop(v)


## The rest of the screen as the real entity layer asks for it.
class LayerView:
	extends RefCounted
	var snap: Dictionary = {}
	var world = null
	var _world = null
	var player_fid := 0
	var camera = null
	var _alpha := 1.0
	var fog_layer = null
	var terrain_layer = null
	var fx_layer = null
	var _ally_fids: Array = []
	var air13 = null
	func world_readable() -> bool:
		return false
	func anim_time() -> float:
		return 10.0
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
	func world_to_screen(p: Vector2) -> Vector2:
		return ViewUtil.iso(p)


class WholeLayer:
	extends EntityLayer
	func _view_rect() -> Rect2:
		return Rect2(-1e6, -1e6, 2e6, 2e6)


## What the real layer draws, in its order: "portal", "pad", "gun", "shadow" and "craft" for the air wing's own, else [page, place] of an ordinary picture.
func _order(el) -> Array:
	el._refresh(false, false)
	var s = el.mv.air13
	var names := {&"_iris": "portal", &"_pad": "pad", &"_gun": "gun", &"_shadow": "shadow", &"_body": "craft"}
	var out: Array = []
	for k in el._sorted:
		var i: int = k % EntityLayer.IDX_MUL
		var pi: int = el._page[i]
		out.append(names.get((s.items[pi - EntityLayer.AIR13_PAGE] as Callable).get_method(), "?") if pi >= EntityLayer.AIR13_PAGE else [pi, el._dst[i]])
	return out


## The real entity layer with a real match: portal and pad lie flat under everything, a shadow lies on them, a high house in front covers a low aircraft and not a high one.
func test_the_entity_layer_draws_the_air_wing_in_its_place() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	_go(w, 5)
	_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 12)}), "off")
	_until(w, 1500, "in the air", func(): return w.entities.has(int(c.id)) and int(c.alt) >= 500)
	var el := WholeLayer.new()
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	var mv := LayerView.new()
	el.mv = mv
	var s = Surface.new()
	s.mv = mv
	mv.world = w
	mv._world = w
	mv.air13 = s
	var show := func(alt: int) -> Array:
		RenderSnap.build(w)
		mv.snap = RenderSnap.latest(w).duplicate()
		s.t += 0.05
		s._tick = int(w.tick)
		s.read(w, 0)
		s.wing[int(c.id)].merge({"alt": float(alt), "alt0": float(alt), "act": "hold", "fly": false}, true)
		_order(el)
		AirArt13.shared().finish()
		return _order(el)
	var bare: Array = show.call(60)
	for n in ["portal", "pad", "shadow"]:
		check_eq(bare.count(n), 1, "%s once: %s" % [n, bare.filter(func(q): return q is String)])
	check(bare.has("craft"), "and the aircraft")
	var flat: int = maxi(bare.find("portal"), bare.find("pad"))
	check(flat < bare.find("shadow"), "its shadow lies on the portal and the pad")
	check(range(bare.find("shadow") + 1).all(func(i): return bare[i] is String), "nothing that stands is under a flat picture")
	check_eq(bare.rfind("craft"), bare.size() - 1, "with nothing high in front it is over everything")
	var u: Dictionary = w.entities[int(c.id)]
	var hq := w.spawn_building("hq", 0, w.cell_of(u.pos + Vector2(1.5, 1.5)), true)   # near enough that its picture covers the jet's
	var low: Array = show.call(60)
	var house: Array = low.filter(func(q): return q is Array and not bare.has(q))
	check(w.entities.has(hq) and not house.is_empty(), "a high house stands in front")
	if not house.is_empty():
		check(low.rfind("craft") < low.find(house[-1]), "6 m up it is behind the house: craft %d, house %s at %d of %d, %s" % [low.rfind("craft"), house, low.find(house[-1]), low.size(), s._tall.get(hq)])
		var high: Array = show.call(600)
		check(high.rfind("craft") > high.find(house[-1]), "60 m up it is over the house")
	var asked: Array = []
	for i in s.items.size():
		s.items[i] = func(ci): asked.append([ci == el, i])
	el._sorted = PackedInt64Array(Array(el._sorted).filter(func(k): return el._page[k % EntityLayer.IDX_MUL] >= EntityLayer.AIR13_PAGE))
	el._badges.clear()
	el._draw_body()
	check(asked.size() == s.items.size() and asked.all(func(q): return q[0]), "each of its pictures is drawn once, on the layer itself (%d of %d)" % [asked.size(), s.items.size()])
	# what a side only remembers: a portal it never found is not there either, a house is
	el._n = 0
	s.items.clear()
	s._known.clear()   # the other side's screen: it has found nothing yet
	s._shown.clear()
	mv.player_fid = 1
	var portal: Dictionary = w.entities[int(_tube(w, e).portal)]
	var mem := {int(portal.id): {"def": portal.def, "owner": 0, "pos": portal.pos}}
	el._push_ghosts({}, mem, el._view_rect(), Color.WHITE)
	check_eq(el._n, 0, "an enemy portal nobody found is no memory")
	mem = {hq: {"def": "hq", "owner": 0, "pos": w.entities[hq].pos}}
	el._push_ghosts({}, mem, el._view_rect(), Color.WHITE)
	check_eq(el._n, 1, "a house is")
	mv.air13 = null
	el.mv = null
	el.free()
	s.free()


class NightSky:
	extends Node2D
	var night := 0.0
	func night_amount() -> float:
		return night
	func _tint() -> Color:
		return Color.WHITE.lerp(Color(0.27, 0.31, 0.50), night)


class LightProbe:
	extends "res://presentation/view/air_light13.gd"
	var order: Array = []
	func _dark(el, i: int, _pi: int, _at: Rect2) -> void:
		order.append(["dark", el._dst[i]])


## At night flames and lamps are drawn over the tint, in the entity layer's own order, so that a house in front still hides them; by day nothing is drawn twice.
func test_lights_are_drawn_over_the_night_and_behind_what_stands_in_front() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	_go(w, 5)
	_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 12)}), "off")
	_until(w, 1500, "in the air", func(): return w.entities.has(int(c.id)) and int(c.alt) >= 500)
	var u: Dictionary = w.entities[int(c.id)]
	var hq := w.spawn_building("hq", 0, w.cell_of(u.pos + Vector2(1.5, 1.5)), true)
	var far := w.spawn_building("hq", 0, w.cell_of(_spot(w, e, 40)), true)
	var el := WholeLayer.new()
	el.art.norm_async = false
	el.art.hd_async = false
	el.icons.art = el.art
	var mv := NightView.new()
	var sky := NightSky.new()
	mv.fac_atmo7 = sky
	mv.entity_layer = el
	el.mv = mv
	var s = Surface.new()
	s.mv = mv
	mv.world = w
	mv._world = w
	mv.air13 = s
	var lamp := LightProbe.new()
	lamp.setup(s)
	s.light = lamp
	check_eq([lamp.z_index, lamp.pen.get_parent() == lamp], [3, true], "at the height of the tint; it is added after it")
	for k in 2:
		RenderSnap.build(w)
		mv.snap = RenderSnap.latest(w).duplicate()
		s.t += 0.05
		s._tick = int(w.tick)
		s.read(w, 0)
		s.wing[int(c.id)].merge({"alt": 60.0, "alt0": 60.0, "act": "hold", "fly": false}, true)
		el._refresh(false, false)
		AirArt13.shared().finish()
	check(not s.shine.is_empty(), "the jet has lights")
	lamp.refresh()
	check(not lamp.visible, "nothing by day")
	sky.night = 1.0
	lamp.refresh()
	check(lamp.visible, "but at night")
	var lost: Vector3 = lamp.pen.material.get_shader_parameter("lost")
	check(lost.is_equal_approx(Vector3(0.73, 0.69, 0.50)), "it gives back what the tint takes: %s" % lost)
	for i in s.items.size():
		s.items[i] = func(ci): lamp.order.append(["air", ci == lamp.pen, i])
	lamp._paint()
	var air: Array = lamp.order.filter(func(q): return q[0] == "air")
	check(air.size() == s.items.size() and air.all(func(q): return q[1]), "each of its pictures once more, on the light layer (%d of %d)" % [air.size(), s.items.size()])
	var home: Vector2 = mv.world_to_screen(w.entities[hq].pos)
	var there: Vector2 = mv.world_to_screen(w.entities[far].pos)
	var front: Array = lamp.order.filter(func(q): return q[0] == "dark" and (q[1] as Vector2).distance_to(home) < 220.0)
	check(not front.is_empty(), "the house beside the jet is drawn as something dark")
	check(not front.is_empty() and lamp.order.find(front[-1]) > lamp.order.find(air[-1]), "after the jet: it hides its flames")
	check(not lamp.order.any(func(q): return q[0] == "dark" and (q[1] as Vector2).distance_to(there) < 220.0), "a house with no light near it is not drawn again")
	check_eq(s._lamps(lamp.pen, Color.WHITE, 2.0).r, 3.0, "the lamps of a shaft are marked for the light layer")
	check_eq(s._lamps(el, Color.WHITE, 2.0), Color.WHITE, "and not for the ordinary picture")
	sky.night = 1.0
	s.begin(el)
	lamp.refresh()
	check(not lamp.visible, "no light, no layer")
	s.light = null
	mv.air13 = null
	el.mv = null
	lamp.free()
	el.free()
	sky.free()
	s.free()


class NightView:
	extends LayerView
	var fac_atmo7 = null
	var entity_layer = null


## An open portal has lights in its shaft, a shut one nothing to show; the pad has its lamps; what flies and what bursts has flames.
func test_what_shines() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var v := _view(w, 0)
	var s = v.s
	var portal: Dictionary = w.entities[int(_tube(w, e).portal)]
	var pad: Dictionary = w.entities[int(_tube(w, e).pad)]
	s.read(w, 0)
	s.begin(v.el)
	s.push_static(v.el, portal, Vector2(500, 500), Color.WHITE)
	check_eq(s.shine.size(), 0, "a shut portal is dark")
	s.works[int(portal.id)].k = 0.4
	s.push_static(v.el, portal, Vector2(500, 500), Color.WHITE)
	check(s.shine.size() == 1 and s.shine[0].has_point(Vector2(500, 500)) and s.shine[0].size.x > 470.0, "an open one shines over its whole opening: %s" % [s.shine])
	s.begin(v.el)
	s.push_static(v.el, pad, Vector2(900, 500), Color.WHITE)
	check(s.shine.size() == 1 and s.shine[0].size == Vector2(512, 256), "the pad has lamps round it")
	s.begin(v.el)
	s.push_static(v.el, pad, Vector2(900, 500), Color.WHITE, false)
	check_eq(s.shine.size(), 0, "a remembered pad has none")
	_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 12)}), "off")
	_until(w, 1500, "in the air", func(): return w.entities.has(int(c.id)) and int(c.alt) >= 300)
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	s.read(w, 0)
	for k in 2:
		s.begin(v.el)
		s.push_craft(v.el, int(c.id), "a_ua01_wyvern", Vector2(500, 500), 1.0, Color.WHITE)
		AirArt13.shared().finish()
	check(s.shine.size() == 1 and s.shine[0].end.y < 500.0 + 60.0 and s.shine[0].position.y < 440.0, "a jet where its picture is, not on the ground: %s" % [s.shine])
	var near: Dictionary = Surface.AirLight13.cells([Rect2(0, 0, 300, 100), Rect2(-10, 0, 5, 5)])
	check_eq(near.keys(), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0)], "the cells the lights lie in")
	_drop(v)


## A lamp post at the corner of every building would show an enemy where a hidden portal lies, and its light would fall round a house that is not there.
func test_no_lamp_post_gives_a_portal_away() -> void:
	var a = load("res://presentation/view/fac_atmo7.gd").new()
	var st := {}
	for d in [["a_powerplant", 3, 4], ["a_g13_air_portal", 10, 13], ["a_g13_air_ramp", 30, 6], ["a_g13_air_pad", 40, 8], ["a_g13_air_cradle", 60, 8]]:
		st[st.size() + 1] = {"kind": "building", "def": d[0], "built": true, "cell": Vector2i(d[1], 10), "size": d[2]}
	a._base_lights(st)
	var lamps: Array = a._bfix.filter(func(f): return String(f.k) == "bpole")
	check_eq(lamps.size(), 1, "only the house has a lamp post")
	st[9] = {"kind": "building", "def": "a_powerplant", "built": true, "cell": Vector2i(8, 8), "size": 2}
	a._base_lights(st)
	check_eq(a._bfix.filter(func(f): return String(f.k) == "bpole").size(), 1, "and none stands on the portal's ground")
	a.free()


## Drones come out of the portal and climb to 12 m, and come down to it again; what they carry is what their picture shows.
func test_drones_climb_out_with_their_own_nose_and_come_down_home() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 6)
	var at := _spot(w, e, 10)
	var t := _target(w, at)
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "nose": "bomblet", "count": 2, "target_id": int(t.id)}), "two with bomblets")
	var v := _view(w, 0)
	var last := {}
	var first := {}
	var top := 0
	var low := 999
	for i in 2400:
		w.step()
		_look_at_all(w, v, e)
		var now := {}
		for id in v.s.wing:
			var c: Dictionary = v.s.wing[id]
			if String(c.type) != "furies":
				continue
			now[id] = float(c.alt)
			check_eq(String(c.name), "strix_b", "drawn with bomblets")
			if last.has(id):
				check(absf(now[id] - float(last[id])) <= 10.0, "height by small steps (%s to %s at tick %d)" % [last[id], now[id], i])
			else:
				first[id] = now[id]
			top = maxi(top, int(now[id]))
		for id in last:
			if not now.has(id):
				low = mini(low, int(last[id]))
		last = now
		if not first.is_empty() and now.is_empty():
			break
	check(not first.is_empty() and first.values().all(func(h): return h <= 20.0), "out of the opening from below: %s" % [first])
	check_eq(top, 120, "up to 12 m")
	check(low <= 40, "down over the portal before it goes in (%d dm)" % low)
	_drop(v)


## The effects layer asks the air wing for the height of its aircraft, and leaves their crash to it.
func test_the_effects_layer_leaves_the_air_wing_to_its_own_view() -> void:
	var fx = load("res://presentation/view/fx_layer.gd").new()
	var mv := LayerView.new()
	var s = Surface.new()
	s.mv = mv
	mv.air13 = s
	fx.mv = mv
	s.lift[7] = 88.0
	check_eq(fx._snap_lift(7), [88.0, true], "a hit is drawn at the height the aircraft is drawn at")
	check_eq(fx._snap_lift(8)[1], false, "another unit is on the ground")
	fx.on_destroyed({"kind": "unit", "def": "a_ua01_wyvern", "id": 7, "pos": Vector2(5, 5)})
	check(fx._fx.is_empty(), "no second crash over its own")
	fx.on_destroyed({"kind": "building", "def": "generator", "id": 9, "pos": Vector2(5, 5)})
	check(not fx._fx.is_empty(), "a building goes up as before")
	mv.air13 = null
	fx.mv = null
	fx.free()
	s.free()
