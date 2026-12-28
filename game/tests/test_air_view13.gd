extends "res://tests/air13c_base.gd"
## G13 slice 5: what the surface map shows of the air wing (presentation/view/air_surface13.gd): an enemy portal nobody found is nowhere, the right picture for
## what an aircraft does, nothing that jumps between two pictures, and a world that is not touched.

const Surface = preload("res://presentation/view/air_surface13.gd")
const MatchViewScript = preload("res://presentation/match_view.gd")
const MinimapScript = preload("res://presentation/hud/minimap.gd")
const CameraRig = preload("res://presentation/view/camera_rig.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const AirArt13 = preload("res://presentation/art/air_art13.gd")
const RenderSnap = preload("res://sim/render_snap.gd")


## Stands in for the entity layer: keeps what is pushed.
class Layer:
	extends RefCounted
	const Y_OFF := 65536
	var got: Array = []
	var air_dy12 := {}
	var air_shadowed := {}
	func _push(layer: int, y: float, page: int, _s: Rect2, _d: Vector2, _z: Vector2, _m: Color) -> void:
		got.append([layer, y, page])


func _view(w: SimWorld, fid: int) -> Dictionary:
	var mv = MatchViewScript.new()
	mv.world = w
	mv.player_fid = fid
	mv.camera = CameraRig.new()
	RenderSnap.build(w)
	mv.snap = RenderSnap.latest(w)
	var s = Surface.new()
	s.mv = mv
	mv.air13 = s
	s.read(w, fid)
	return {"mv": mv, "s": s}


func _drop(v: Dictionary) -> void:
	v.mv.air13 = null
	v.s.free()
	v.mv.camera.free()
	v.mv.free()


func _dots(w: SimWorld, mv, at: Vector2) -> Color:
	var mm = MinimapScript.new()
	mm.mv = mv
	mm.SIZE = 206
	mm._map_w = int(w.map.w)
	mm._map_h = int(w.map.h)
	mm._rebuild_dots(w)
	var c: Color = mm._dot_img.get_pixelv(Vector2i(mm._to_mini(at)))
	mm.free()
	return c


## Sight anew for both sides (Fog.tick does it on two ticks of its round only).
func _sight(w: SimWorld) -> void:
	SimWorld.Fog.recompute(w, 0)
	SimWorld.Fog.recompute(w, 1)


func test_an_undiscovered_portal_is_nowhere() -> void:
	var w := _air_world()
	var e := _base(w)
	var portal: Dictionary = w.entities[int(_tube(w, e).portal)]
	var scout := w.spawn_unit("rifleman", 1, portal.pos + Vector2(0, 11.5))
	w.entities[scout].order = {}
	_go(w, 45)
	check(SimWorld.Fog._entity_visible0(w, 1, portal), "the scout looks right at it")
	var v := _view(w, 1)
	check(v.s.hides(portal), "hidden")
	check(not v.mv.entity_visible(portal), "not visible: not drawn, no overlay, no hover")
	check(not v.s.works.has(int(portal.id)), "its state is not even read")
	w.memory[1][int(portal.id)] = {"def": portal.def, "kind": "building", "owner": 0, "pos": portal.pos, "tick": 1}   # also when the side's memory of buildings holds it
	var el := Layer.new()
	check(v.s.push_static(el, portal, Vector2.ZERO, Color.WHITE, false) and el.got.is_empty(), "nor drawn as a remembered one")
	for q in [Vector2.ZERO, Vector2(3, 2), Vector2(-4, 1)]:
		var hit = v.mv.entity_at(portal.pos + q, false)
		check(hit == null or int(hit.id) != int(portal.id), "not selectable at %s" % q)
	check_eq(_dots(w, v.mv, portal.pos).a, 0.0, "not on the minimap")
	var near := w.spawn_unit("rifleman", 1, portal.pos + Vector2(0, 3))   # its very middle in sight, and nobody has found it yet: that takes a step of the world
	_sight(w)
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	check(v.mv.cell_visible(Vector2i(portal.pos)) and v.s.hides(portal), "in plain sight, not found")
	check_eq(_dots(w, v.mv, portal.pos).a, 0.0, "nor then on the minimap")
	w.entities.erase(near)
	w.entities.erase(scout)
	_sight(w)
	check(not SimWorld.Fog._entity_visible0(w, 1, portal), "nobody looks")
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	check_eq(_dots(w, v.mv, portal.pos).a, 0.0, "nor there as a memory when nobody looks")
	var gone := portal.duplicate()
	gone.owner = 0
	v.s.on_event({"type": "EntityDestroyed", "id": int(portal.id), "def": portal.def, "owner": 0, "pos": portal.pos, "kind": "building"})
	check(v.s.ruins.is_empty(), "nor does its end give it away")
	_drop(v)
	AirTube13.mark_found(w, 1, int(e.id))
	w.spawn_unit("rifleman", 1, portal.pos + Vector2(0, 11.5))   # and a scout looks at it again
	_sight(w)
	v = _view(w, 1)
	check(not v.s.hides(portal) and v.mv.entity_visible(portal), "found: it is seen")
	check(v.s.works.has(int(portal.id)), "and read")
	var hit2 = v.mv.entity_at(portal.pos, false)
	check(hit2 != null and int(hit2.id) == int(portal.id), "and selectable")
	check(_dots(w, v.mv, portal.pos).a > 0.0, "and on the minimap")
	_drop(v)
	v = _view(w, 0)
	check(not v.s.hides(portal) and v.mv.entity_visible(portal), "its owner always sees it")
	_drop(v)


func test_a_remembered_portal_lies_shut() -> void:
	var w := _air_world()
	var e := _base(w)
	AirTube13.mark_found(w, 1, int(e.id))
	var tube := _tube(w, e)
	tube.lanes.central.iris.pos = int(tube.lanes.central.iris.full)
	var portal: Dictionary = w.entities[int(tube.portal)]
	var v := _view(w, 1)
	check_eq(float(v.s.works[int(portal.id)].k), 1.0, "it stands open")
	var el := Layer.new()
	v.s.push_static(el, portal, Vector2.ZERO, Color.WHITE, false)
	check((v.s.items[0] as Callable).get_bound_arguments()[1].is_empty(), "out of sight it is drawn without its state: shut, no guns, nothing in the tube")
	check_eq(el.got.size(), 1, "one flat picture")
	_drop(v)


func _craft_rec(type: String, act: String, more := {}) -> Dictionary:
	return {"type": type, "name": "", "act": act, "since": 0.0, "alt": 100.0, "bank": 0, "sweep": 0, "hp": 1.0, "fly": true, "turned": -9.0, "shot": "", "shot_at": -9.0}.merged(more, true)


func test_the_picture_follows_the_phase() -> void:
	var art = AirArt13.shared()
	for t in ["wyvern", "gryphon", "basilisk", "seraph", "furies"]:
		check_eq(art.open(t), "", "%s opens" % t)
	for c in [["wyvern", "rise", {}, "launch"], ["wyvern", "land", {}, "launch"], ["gryphon", "land", {}, "land"], ["basilisk", "land", {}, "home"], ["wyvern", "go", {}, "move"],
			["wyvern", "hold", {"fly": false}, "idle"], ["wyvern", "go", {"bank": 35}, "bank_r"], ["wyvern", "go", {"bank": -35}, "bank_l"], ["wyvern", "run", {"shot": "gun", "shot_at": 9.95}, "gun"],
			["wyvern", "run", {"shot": "missile", "shot_at": 9.8}, "run"], ["wyvern", "station", {"shot": "missile", "shot_at": 9.8, "fly": false}, "station"], ["wyvern", "go", {"turned": 9.7}, "to_cruise"],
			["wyvern", "go", {"hp": 0.6}, "dmg1"], ["wyvern", "go", {"hp": 0.4}, "dmg2"], ["wyvern", "go", {"hp": 0.1}, "dmg3"], ["wyvern", "go", {"sweep": 1}, "ab"], ["wyvern", "", {"alt": 0.0}, "launch"],
			["gryphon", "go", {"sweep": 1}, "dash"], ["gryphon", "out", {"alt": 0.0}, "unload"], ["gryphon", "jump", {}, "drop"], ["gryphon", "go", {"shot": "missile", "shot_at": 9.8}, "salvo"],
			["gryphon", "go", {"shot": "chaff", "shot_at": 9.9}, "chaff"], ["basilisk", "go", {"shot": "missile", "shot_at": 9.8}, "shot"], ["basilisk", "rise", {}, "launch"], ["seraph", "rise", {}, "launch"],
			["basilisk", "", {"alt": 0.0}, "home"], ["basilisk", "rise", {"open": true}, "home"], ["gryphon", "rise", {"open": true}, "land"], ["wyvern", "rise", {"open": true}, "launch"],
			["seraph", "land", {}, "land"], ["furies", "go", {"name": "strix_w"}, "strix_w_move"], ["furies", "dive", {"name": "strix_w"}, "strix_w_dive"], ["furies", "wait", {"name": "halo_j", "fly": false}, "halo_j_hover"]]:
		var got: Array = Surface.pose(_craft_rec(c[0], c[1], c[2]), 10.0, art)
		check_eq(String(got[0]), String(c[3]), "%s %s %s" % [c[0], c[1], c[2]])
		check(not art.frame_at(c[0], got[0], got[1], got[2]).is_empty(), "that picture is there")
	check_eq(bool(Surface.pose(_craft_rec("wyvern", "land"), 1.0, art)[2]), true, "a jet's landing is its launch played backwards")


func test_height_never_jumps() -> void:
	var last := 0.0
	for dm in range(1, 700):
		var h := Surface.height(float(dm))
		check(h > last and h - last <= 1.01, "up without a jump at %d" % dm)
		last = h
	check(Surface.height(600.0) < 160.0, "a jet at 60 m stays on the screen with its shadow")


## One tick of the view, the way the game runs it.
func _see(w: SimWorld, v: Dictionary, el: Layer) -> void:
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	v.s.t += 0.05
	v.s._tick = int(w.tick)
	v.s._read = v.s.t - 0.05
	for ev in w.events:
		v.s.on_event(ev)
	v.s.read(w, 0)
	el.got.clear()
	v.s.begin(el)


## What is drawn of an aircraft now: [over the ground, in the tube or on the lift], height in pixels over its ground point, strength of its shadow.
func _drawn(w: SimWorld, v: Dictionary, el: Layer, id: int) -> Dictionary:
	var u: Dictionary = w.entities.get(id, {})
	if not u.is_empty():
		check(v.s.push_craft(el, id, String(u.def), ViewUtil.iso(u.pos), 1.0, Color.WHITE), "drawn")
		if not v.s.lift.has(id):   # its first picture was still being loaded
			AirArt13.shared().finish()
			v.s.push_craft(el, id, String(u.def), ViewUtil.iso(u.pos), 1.0, Color.WHITE)
		var dark := 0.0
		for i in v.s.items.size():
			if (v.s.items[i] as Callable).get_method() == &"_shadow":
				dark = (v.s.items[i] as Callable).get_bound_arguments()[2].a
		var q: Array = Surface.pose(v.s.wing[id], v.s.t, AirArt13.shared())
		return {"way": "air", "h": float(v.s.lift.get(id, 0.0)), "dark": dark, "q": q, "alt": Surface.alt_of(v.s.wing[id], 1.0)}
	for b in v.s.works:
		for x in v.s.works[b].crafts:
			if int(x.id) == id and float(x.deep) < Surface.SEEN_DEEP:
				var p := Surface.tube_pose(String(x.type), bool(x.up), v.s.works[b].has("lift"))
				var art = AirArt13.shared()
				var f: Dictionary = art.frame_at(String(x.type), String(p[0]), float(p[1]))
				var own: float = art.alt_of(String(x.type), f.sheet, f.frame) * 10.0   # the picture itself hangs that high over its ground point
				return {"way": "tube", "h": own - float(x.deep) * Surface.M, "h0": own - float(x.deep0) * Surface.M, "dark": 0.0, "q": []}
	return {}


## A flight from the hangar and back, read every tick the way the view does it: everything the aircraft and the portal show changes by small steps.
func test_a_whole_flight_is_drawn_and_changes_nothing() -> void:
	var w := _air_world()
	var e := _base(w)
	var twin := _air_world()
	var e2 := _base(twin)
	var c := _craft(w, e, W)
	var c2 := _craft(twin, e2, W)
	_go(w, 5)
	_go(twin, 5)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 14)}), "off it goes")
	_ok(twin, _fly(c2, "move", {"target": _spot(twin, e2, 14)}), "and its twin")   # the same call: _ok runs a tick
	check_eq(w.state_hash(), twin.state_hash(), "a fair start: the same tick, the same world")
	var v := _view(w, 0)
	var el := Layer.new()
	var art = AirArt13.shared()
	var acts := {}
	var in_tube := false
	var iris_open := false
	var hash_same := true
	var homing := false
	var folded := false
	var last := {}
	var sunk := false
	for i in 4000:
		w.step()
		twin.step()
		_see(w, v, el)
		art.finish()   # its pictures are there
		var r: Dictionary = v.s.works[int(_tube(w, e).portal)]
		iris_open = iris_open or float(r.k) >= 1.0
		in_tube = in_tube or not r.crafts.is_empty() and float(r.crafts[0].deep) < Surface.SEEN_DEEP
		check(absf(float(r.k) - float(r.k0)) < 0.2, "the iris turns by small steps")
		var u: Dictionary = w.entities.get(int(c.id), {})
		if not u.is_empty():
			acts[String(u.wing13.act)] = true
		var d := _drawn(w, v, el, int(c.id))
		if not d.is_empty() and not last.is_empty():
			var what := "%s to %s at tick %d (%s)" % [last, d, i, u.get("wing13", {}).get("act", "")]
			check(absf(float(d.get("h0", last.h)) - float(last.h)) < 2.5, "where one picture ends the next begins: " + what)
			check(absf(float(d.h) - float(last.h)) < 14.0, "height without a jump: " + what)
			check(absf(float(d.dark) - float(last.dark)) < 0.25, "the shadow comes and goes softly: " + what)
			if d.way == "tube" and last.way == "air":
				sunk = true
				check_eq(art.frame_at("wyvern", String(last.q[0]), float(last.q[1]), bool(last.q[2])).frame, art.frame_at("wyvern", "launch", 0.0).frame, "the picture at the rim is the one in the tube")
		if not d.is_empty() and d.way == "air" and String(u.wing13.act) == "home":
			folded = folded or bool(d.q[2]) and float(d.alt) < 20.0
			check(float(d.alt) > float(c.alt) - 1.0 or float(v.s.wing[int(c.id)].q) * (Surface.FOLD + Surface.DROP) >= Surface.FOLD, "it does not go down before its wings are in")
		last = d
		if i == 1200:
			w.submit(_to(c, "air_home"))
			twin.submit(_to(c2, "air_home"))
			homing = true
		if i % 100 == 0:
			hash_same = hash_same and w.state_hash() == twin.state_hash()
		if homing and String(c.state) == "stowed":
			break
	check(folded, "it folded its wings on the way down")
	check(sunk, "it was seen to go in")
	check(iris_open and in_tube, "the portal opened and the jet was seen in the tube")
	for a in ["rise", "home"]:
		check(acts.has(a), "phase %s seen (%s)" % [a, acts.keys()])
	check(homing and Craft13.below(c), "home again: %s" % c.state)
	check(hash_same and w.state_hash() == twin.state_hash(), "looking changes nothing: the world without a view is the same")
	_drop(v)


## Down on the pad's lift, down with it, and up and off again: drawn all the way, one picture into the next.
func test_a_landing_on_the_pad_and_a_launch_from_it() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	_go(w, 5)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "off")
	_until(w, 1500, "there", func(): return w.entities.has(int(c.id)) and String(c.act) == "mission")
	_ok(w, _to(c, "air_home"), "home")
	var v := _view(w, 0)
	var el := Layer.new()
	var art = AirArt13.shared()
	var pad := int(_tube(w, e).pad)
	var last := {}
	var seen := {}
	var again := false
	var deck := -1.0   # how deep the lift's platform stood a tick ago
	for i in 4000:
		w.step()
		_see(w, v, el)
		art.finish()
		var d := _drawn(w, v, el, int(c.id))
		var r: Dictionary = v.s.works[pad]
		if r.busy and deck >= 0.0:
			check(absf(float(r.lift0) - deck) < 0.01, "the platform goes on from where it was: %.2f after %.2f" % [r.lift0, deck])
		deck = float(r.lift) if r.busy else -1.0
		if not d.is_empty() and not last.is_empty():
			var what := "%s to %s at tick %d (%s)" % [last, d, i, c.state]
			check(absf(float(d.get("h0", last.h)) - float(last.h)) < 2.5, "where one picture ends the next begins: " + what)
			check(absf(float(d.h) - float(last.h)) < 14.0, "height without a jump: " + what)
			if d.way == "air" and last.way == "air" and String(c.act) == "rise" and seen.has("off"):   # it stood there with its wings out
				check(_apart(art, "gryphon", last.q, d.q) <= 1, "no other picture as it leaves the pad: " + what)
				seen["pad rise"] = true
			if d.way != last.way:
				var q: Array = d.q if d.way == "air" else last.q
				check_eq(art.frame_at("gryphon", String(q[0]), float(q[1]), bool(q[2])).frame, art.frame_at("gryphon", "land", 99.0).frame, "on the lift and on the pad it stands the same: %s" % what)
		if d.get("way", "") == "tube":
			check(v.s.works[pad].busy and int(v.s.works[pad].crafts[0].id) == int(c.id), "on the pad's lift")
		if not d.is_empty():
			seen["%s %s" % [c.state, d.way]] = true
		last = d
		if not again and String(c.state) == "stowed":
			again = true
			_ok(w, _fly(c, "pad"), "up to the pad")
			last = {}
		if again and String(c.state) == "pad" and not seen.has("off"):
			seen["off"] = true
			_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "off from the pad")
		if seen.has("off") and int(c.alt) >= 250:
			break
	for s in ["out air", "lift_down tube", "lift_up tube", "lift_up air", "pad air", "off", "pad rise"]:
		check(seen.has(s), "%s seen: %s" % [s, seen.keys()])
	_drop(v)


## How many pictures of the same clip lie between two poses; 99: another clip, and not the same picture either.
func _apart(art, type: String, a: Array, b: Array) -> int:
	var fa: Dictionary = art.frame_at(type, String(a[0]), float(a[1]), a.size() > 2 and bool(a[2]))
	var fb: Dictionary = art.frame_at(type, String(b[0]), float(b[1]), b.size() > 2 and bool(b[2]))
	if fa.sheet == fb.sheet and fa.frame == fb.frame:
		return 0
	var row: Array = art.manifest(type).sheets[fa.sheet].frames
	return absi(row.find(fa.frame) - row.find(fb.frame)) if a[0] == b[0] and fa.sheet == fb.sheet else 99


## The Basilisk has a ramp of its own: thrown out nose up, home level and nose first. Neither way may it stand still in the opening or change its picture there.
func test_a_basilisk_leaves_by_its_ramp_and_comes_home_by_it() -> void:
	var w := _air_world()
	var e := _full(w)
	var c: Dictionary = _hawks(w, e, 1)[0]
	_go(w, 5)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "off")
	var v := _view(w, 0)
	var el := Layer.new()
	var art = AirArt13.shared()
	var ramp := int(Basilisk13.ramp(w, _floor_id(e, B)).portal)
	var last := {}
	var seen := {}
	for i in 4000:
		w.step()
		_see(w, v, el)
		art.finish()
		var d := _drawn(w, v, el, int(c.id))
		if d.get("way", "") == "tube":
			check(v.s.works[ramp].crafts.any(func(x): return int(x.id) == int(c.id)), "in its own ramp, not in the wing's tube")
			d.q = Surface.tube_pose("basilisk", String(c.state) == "launch", false)
		if not d.is_empty() and not last.is_empty():
			var what := "%s to %s at tick %d (%s)" % [last, d, i, c.state]
			if String(c.state) != "launch":   # the sled's shot is fast; everything after it goes by small steps
				check(absf(float(d.get("h0", last.h)) - float(last.h)) < 2.5, "where one picture ends the next begins: " + what)
				var step := maxf(14.0, 1.0 + Craft13.cruise_alt(c) / float(Craft13.kind(c).rise)) if String(c.act) == "rise" else 14.0   # thrown out it climbs 2 m a tick: 20 pixels
				check(absf(float(d.h) - float(last.h)) < step, "height without a jump: " + what)
			if d.way != last.way:
				seen["%s by %s" % ["out" if d.way == "air" else "in", c.state]] = true
				check_eq(_apart(art, "basilisk", last.q, d.q), 0, "the same picture in the opening: " + what)
			elif d.way == "tube":
				check(absf(float(d.h) - float(last.h)) > 3.0, "it does not stand still in its ramp: " + what)
				check((float(d.h) > float(last.h)) == (String(c.state) == "launch"), "one way only: " + what)
		if last.is_empty() and d.get("way", "") == "tube":
			seen["from below"] = true
		if d.is_empty() and last.get("way", "") == "tube":
			seen["gone below"] = true
		last = d
		if not seen.has("home") and String(c.act) == "mission":
			seen["home"] = true
			_ok(w, _to(c, "air_home"), "home")
		if seen.has("gone below"):
			break
	for s in ["from below", "out by out", "home", "in by sink", "gone below"]:
		check(seen.has(s), "%s seen: %s" % [s, seen.keys()])
	_drop(v)


func test_a_jet_flies_over_what_stands_and_is_picked_by_its_picture() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	_go(w, 5)
	_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 12)}), "off")
	_until(w, 1500, "in the air", func(): return w.entities.has(int(c.id)) and int(c.alt) >= 500)
	var v := _view(w, 0)
	var u: Dictionary = w.entities[int(c.id)]
	var el := Layer.new()
	v.s.begin(el)
	AirArt13.shared().finish()
	var sp: Vector2 = v.mv.world_to_screen(u.pos)
	v.s.push_craft(el, int(c.id), String(u.def), sp, 1.0, Color.WHITE)
	AirArt13.shared().finish()
	el.got.clear()
	v.s.push_craft(el, int(c.id), String(u.def), sp, 1.0, Color.WHITE)
	check_eq(el.got.size(), 2, "shadow and body")
	check(el.got[0][0] == 0 and el.got[0][1] < 0.0, "the shadow lies on the ground under everything")
	check_eq(el.got[1][0], 1, "the body over everything that stands")
	var h: float = v.s.lift[int(c.id)]
	check(h > 80.0 and el.air_dy12[int(c.id)] < -40.0, "its bar goes up with it")
	check_eq(int(v.s.at(sp - Vector2(0, h)).id), int(c.id), "picked by its picture")
	check(v.s.at(sp + Vector2(0, 200)) == null, "and not beside it")
	var hit = v.mv.entity_at(ViewUtil.iso_inv(sp - Vector2(0, h)), false)
	check(hit != null and int(hit.id) == int(c.id), "a click on the picture takes it")
	_drop(v)


func test_a_portal_is_picked_on_its_ground_and_nowhere_above() -> void:
	var w := _air_world()
	var e := _base(w)
	var v := _view(w, 0)
	for id in [int(_tube(w, e).portal), int(_tube(w, e).pad)]:
		var b: Dictionary = w.entities[id]
		var half := float(b.size) * 0.5
		var got = v.mv.entity_at(b.pos + Vector2(half - 0.6, half - 0.6), false)
		check(got != null and int(got.id) == id, "%s: on its ground" % b.def)
		for out in [0.6, 2.0, 4.0]:
			got = v.mv.entity_at(b.pos - Vector2(half + out, half + out), false)
			check(got == null or int(got.id) != id, "%s: the ground %.1f tiles behind it is free to click" % [b.def, out])
	_drop(v)


func test_off_without_the_air_wing() -> void:
	check_eq(preload("res://presentation/view/entity_layer.gd").AIR13_PAGE, Surface.PAGE, "the entity layer knows this node's pictures")
	const Cut13 := preload("res://presentation/art/cut13.gd")
	check(Surface.PAGE >= Cut13.PAGE + 100000 * Cut13.COLS, "the pages of the Anvil and Juggernaut sheets are not taken for pictures of this node")
	check(Surface.PAGE < 1 << 31, "a page number fits the packed list")
	var w := _world()
	var mv = MatchViewScript.new()
	mv.world = w
	check(Surface.attach(mv, null) == null and mv.air13 == null, "no node, no hook does anything")
	mv.free()


func test_every_surface_picture_is_there() -> void:
	for f in ["portal/big.json", "portal/ramp.json", "portal/cradle.json", "portal/guns.json", "pad/pad.json"]:
		var m = JSON.parse_string(FileAccess.get_file_as_string(AirArt13.DIR + f))
		check(m is Dictionary, f)
		for k in m.parts:
			var img := Image.new()
			var ok := img.load_png_from_buffer(FileAccess.get_file_as_bytes(AirArt13.DIR + String(m.parts[k].file)))
			check(ok == OK and img.get_width() % int(m.parts[k].w) == 0 and img.get_height() % int(m.parts[k].h) == 0, "%s %s" % [f, k])
