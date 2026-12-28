extends "res://tests/air13d_base.gd"
## G13 slice 5: how the Seraph is drawn (presentation/view/air_surface13.gd): out of its own cradle portal, down beside the wounded, the litters, the winch, and home.

const Surface = preload("res://presentation/view/air_surface13.gd")
const AirArt13 = preload("res://presentation/art/air_art13.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const V13c = preload("res://tests/test_air_view13c.gd")
const Litter = preload("res://presentation/view/air_litter13.gd")
const EntityLayer = preload("res://presentation/view/entity_layer.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")


## The match as the real entity layer asks it, with the signal that tells the views what happened.
class Match:
	extends V13c.LayerView
	signal world_events(evs: Array)
	var seen := true
	var known := true
	func cell_visible(_c) -> bool:
		return seen
	func cell_explored(_c) -> bool:
		return known


## The real view; every part of a picture it draws is written down: [file, place on the canvas, opacity].
class Pen:
	extends Surface
	var parts: Array = []
	func _part(_ci: CanvasItem, rec: Dictionary, at_px: Vector2, _clip: PackedVector2Array, mod := Color.WHITE, _f := 0, _row := 0) -> void:
		parts.append([String(rec.file), at_px, mod.a])


func _screen(w: SimWorld, fid := 0) -> Dictionary:
	var v: Dictionary = V13c.new()._view(w, fid)
	RenderSnap.build(w)
	v.mv.snap = RenderSnap.latest(w)
	return v


func _shut(v: Dictionary) -> void:
	V13c.new()._drop(v)


## One tick as the screen shows it: {} not to be seen, else {way, h (pixels over its ground point), seq, i (place in the clip's sheet)}.
func _sight(w: SimWorld, v: Dictionary, c: Dictionary) -> Dictionary:
	var art = AirArt13.shared()
	v.s.t += 0.05
	v.s._tick = int(w.tick)
	v.s._read = v.s.t - 0.05
	for ev in w.events:
		v.s.on_event(ev)
	v.s.read(w, 0)
	v.s.begin(v.el)
	var q: Array = []
	var way := "air"
	var deep := 0.0
	if v.s.wing.has(int(c.id)):
		q = Surface.pose(v.s.wing[int(c.id)], v.s.t, art)
	else:
		for b in v.s.works:
			for x in v.s.works[b].crafts:
				if int(x.id) == int(c.id) and float(x.deep) < Surface.SEEN_DEEP:
					way = "tube" if not v.s.works[b].has("lift") else "lift"
					deep = float(x.deep)
					q = Surface.tube_pose("seraph", bool(x.up), way == "lift") + [false]
					check(way == "lift" or String(v.s.works[b].lane) == "cradle", "it uses its own tube")
	if q.is_empty():
		return {}
	var f: Dictionary = art.frame_at("seraph", String(q[0]), float(q[1]), bool(q[2]))
	var own: float = art.alt_of("seraph", f.sheet, f.frame) * 10.0
	var alt: float = Surface.alt_of(v.s.wing[int(c.id)], 1.0) if way == "air" else 0.0
	return {"way": way, "h": maxf(Surface.height(alt), own) if way == "air" else own - deep * Surface.M, "seq": String(q[0]), "i": art.manifest("seraph").sheets[f.sheet].frames.find(f.frame), "alt": alt}


## Follows it until `done`; every clip it was seen in by leg. Height never jumps, a clip never skips.
func _follow(w: SimWorld, v: Dictionary, c: Dictionary, n: int, done: Callable) -> Dictionary:
	var out := {}
	var last := {}
	for i in n:
		_go(w, 1)
		var d := _sight(w, v, c)
		if not d.is_empty():
			var leg := String(c.act) if String(c.act) != "mission" else String(c.leg)
			if String(c.state) != "out":
				leg = String(c.state)
			var seen: Array = out.get_or_add(leg, [])
			if not seen.has(d.seq):
				seen.append(d.seq)
			if not last.is_empty():
				var what := "%s to %s at tick %d (%s)" % [last, d, w.tick, leg]
				check(absf(float(d.h) - float(last.h)) < 24.0, "height without a jump: " + what)
				if d.seq == last.seq and d.seq in ["land", "launch"]:
					check(absi(int(d.i) - int(last.i)) <= 1, "no picture is left out: " + what)
		last = d
		if done.call():
			break
	return out


func test_the_cradle_portal_is_drawn_like_the_others() -> void:
	var w := _air_world()
	var e := _medics(w, 1, false)
	var r: Dictionary = Basilisk13.ramp(w, _floor_id(e, Q))
	var b: Dictionary = w.entities[int(r.portal)]
	check(Surface.is_flat(String(b.def)) and not Surface.is_craft(String(b.def)), "it lies flat")
	var v := _screen(w)
	v.s.read(w, 0)
	check(v.s.works.has(int(b.id)) and String(v.s.works[int(b.id)].lane) == "cradle", "read")
	check(not v.s.hides(b), "its owner sees it")
	v.s.begin(v.el)
	check(v.s.push_static(v.el, b, Vector2(500, 500), Color.WHITE) and v.s.items.size() == 1, "drawn by this view, shut")
	check_eq(Surface._kit(b), "cradle", "with its own pictures")
	_shut(v)
	v = _screen(w, 1)
	v.s.read(w, 1)
	check(v.s.hides(b) and v.s.hides_memory(int(b.id), b), "an enemy who has not found it sees nothing")
	v.s.on_event({"type": "EntityDestroyed", "def": b.def, "id": b.id, "pos": b.pos, "owner": 0, "kind": "building"})
	check(v.s.ruins.is_empty(), "nor its ruin")
	_shut(v)
	v = _screen(w)
	v.s.read(w, 0)
	v.s.on_event({"type": "EntityDestroyed", "def": b.def, "id": b.id, "pos": b.pos, "owner": 0, "kind": "building"})
	check(v.s.ruins.size() == 1 and int(v.s.ruins[0].size) == 8, "its owner does")
	_shut(v)


func test_a_seraph_fetches_the_wounded_as_the_sheets_show() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var c := _seraph(w, e)
	var ids := _hurt(w, _spot(w, e, 14), 2)
	var v := _screen(w)
	var seen := _follow(w, v, c, 4000, func(): return Craft13.below(c) and w.tick > 1500 and (c.unit.get("cargo", []) as Array).is_empty() and ids.all(func(id): return not w.entities.has(id)))
	check(seen.get("launch", []) == ["launch"] and seen.get("rise", []) == ["launch"], "out of its cradle: %s" % [seen])
	check((seen.get("down", []) as Array) == ["land"], "wheels and ramp on the way down")
	check((seen.get("board", []) as Array) == ["land"], "it stands with its doors open; the litter teams are drawn one by one (next test)")
	check((seen.get("up", []) as Array).has("land"), "ramp shut on the way up")
	check(seen.has("home") and seen.get("sink", []) == ["launch"], "and home into its own tube")
	_shut(v)


## Each team walks from the door to its own man, kneels there, and carries him in; the group on the ground gets smaller one by one.
func test_the_litter_teams_fetch_them_one_by_one() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var c := _seraph(w, e)
	var ids := _hurt(w, _spot(w, e, 14), 4)
	var v := _screen(w)
	_until(w, 3000, "on the ground", func(): return String(c.act) == "mission" and String(c.leg) == "board")
	var man: Dictionary = v.s._json("litter/litter.json")
	var on_ground := func() -> int: return ids.filter(func(id): return w.entities.has(id) and not w.entities[id].has("evac_by")).size()
	var last := {}       # man -> where his team was a tick ago
	var legs := {}       # man -> the legs his team was seen in
	var groups: Array = [on_ground.call()]
	var both := 0
	for i in 2000:
		_go(w, 1)
		if String(c.leg) != "board":
			break
		_sight(w, v, c)
		var r: Dictionary = v.s.wing[int(c.id)]
		check_eq(String(Surface.pose(r, v.s.t, AirArt13.shared())[0]), "land", "the aircraft itself stands still, doors open")
		both = maxi(both, r.teams.size())
		if on_ground.call() != groups[-1]:
			groups.append(on_ground.call())
		for k in r.teams.size():
			var L: Dictionary = r.teams[k]
			var id := int(c.litters[k].id)
			var q := Litter.team(L, r.pos, r.yaw, 1.0)
			check((man.frames as Array).has(q.frame), "that picture is there: %s" % q.frame)
			var seen: Array = legs.get_or_add(id, [])
			if not seen.has(L.leg):
				seen.append(L.leg)
				if L.leg == "out":
					check(float(q.a) < 0.3, "it comes out of the cabin")
			check(String(q.frame).begins_with({"out": "empty", "lift": "lay", "in": "full"}[L.leg]), "%s: %s" % [L.leg, q.frame])
			if L.leg == "lift":
				check((q.pos as Vector2).distance_to(L.to) < 0.6 and w.entities.has(id) and (w.entities[id].pos as Vector2).distance_to(L.to) < 0.6, "it kneels at the man, who is still there")
			elif L.leg == "in":
				check(w.entities[id].has("evac_by"), "carried: no longer on the ground")
			if last.has(id):
				check((q.pos as Vector2).distance_to(last[id]) < 0.4, "a team walks, it does not jump: %s to %s (%s)" % [last[id], q.pos, L])
			last[id] = q.pos
			var x: Vector2 = q.pos - r.pos
			check(absf(x.dot(Vector2.from_angle(r.yaw))) > 3.0 or absf(x.cross(Vector2.from_angle(r.yaw))) > 0.95 or float(q.a) < 1.0 or float(q.up) > 0.0, "round the hull or up the ramp, never through: %s" % x)
	check_eq(legs.size(), 4, "every one of them is fetched")
	for id in legs:
		check_eq(legs[id], ["out", "lift", "in"], "there, onto the stretcher, back")
	check_eq(groups, [4, 3, 2, 1, 0], "one by one the group gets smaller")
	check_eq(both, 2, "two teams at the most, side by side")
	_shut(v)


## On the screen: the teams and both guards beside the aircraft, those on the far side of the hull behind it, also when the camera is turned; and at a hospital the way out.
func test_the_people_round_a_seraph_are_drawn() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var c := _seraph(w, e)
	_hurt(w, _spot(w, e, 14), 3)
	var v := _screen(w)
	_until(w, 3000, "both teams out", func(): return String(c.act) == "mission" and String(c.leg) == "board" and c.litters.size() == 2)
	_sight(w, v, c)
	AirArt13.shared().finish()
	for turn in 4:
		ViewUtil.view_facing = turn
		v.s.begin(v.el)
		v.el.got.clear()
		var sp := Vector2(2000, 2000)
		check(v.s.push_craft(v.el, int(c.id), "a_ua04_seraph", sp, 1.0, Color.WHITE), "drawn")
		AirArt13.shared().finish()
		v.s.begin(v.el)
		v.el.got.clear()
		v.s.push_craft(v.el, int(c.id), "a_ua04_seraph", sp, 1.0, Color.WHITE)
		var body := INF
		for i in v.s.items.size():
			if (v.s.items[i] as Callable).get_method() == &"_body" and float(v.el.got[i][1]) > 0.0:
				body = v.el.got[i][1]
		var people := 0
		var guards := 0
		var door := ViewUtil.iso(Vector2.from_angle(float(v.s.wing[int(c.id)].yaw) - PI / 2.0) * 1.5)
		var left := ViewUtil.iso(Vector2.from_angle(float(c.unit.facing if c.unit.has("facing") else 0.0) - PI / 2.0))
		for i in v.s.items.size():
			var it: Callable = v.s.items[i]
			if it.get_method() != &"_draw":
				continue
			people += 1
			var at: Vector2 = it.get_bound_arguments()[3]
			if int(it.get_bound_arguments()[0]) == (v.s._json("litter/litter.json").frames as Array).find("guard"):
				guards += 1
				check(at.distance_to(sp + door) < at.distance_to(sp - door), "turn %d: a guard stands on the side of the open door: %s" % [turn, at - sp])
			if absf(at.y - sp.y) > 12.0:
				check((float(v.el.got[i][1]) > body) == (at.y > sp.y), "turn %d: in front of the hull or behind it as it stands (%s, %s against %s; %s)" % [turn, at, v.el.got[i], body, left])
		check_eq(people, 4, "two teams and two guards")
		check_eq(guards, 2, "both guards")
	ViewUtil.view_facing = 0
	var at := {"type": "seraph", "act": "mission", "leg": "out", "mission": {"kind": "medevac"}, "med": -1}
	var pics := {}
	for k in range(int(AirTube13.C5.craft("seraph").unload), 0, -1):
		at.t = k
		for L in Litter.teams(w, at):
			var q := Litter.team(L, Vector2(20, 20), 0.0, 1.0)
			pics[String(L.leg) + String(q.frame).get_slice("_", 0)] = true
			check((q.pos as Vector2).y < 20.0, "on the door's side")
	check_eq(pics.size(), 2, "with him out, with the empty stretcher back: %s" % [pics.keys()])
	check(pics.has("bringfull") and pics.has("backempty"), "in this order")
	_shut(v)


## A Gryphon takes wounded along: one team, down the ramp at its tail, round the hull to whoever lies beside it, and nobody of the Seraph's guards. No troops run out
## of it while it takes people in; they do where it lands to put them down.
func test_a_gryphon_takes_wounded_over_its_ramp() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var c := _craft(w, e, G)
	var ids := _hurt(w, _spot(w, e, 16), 3)
	var v := _screen(w)
	_go(w, 1)
	_sight(w, v, c)
	_ok(w, _fly(c, "extract", {"target": _spot(w, e, 16)}), "extract")
	_until(w, 3000, "on the ground", func(): return String(c.act) == "mission" and String(c.leg) == "board")
	var legs := {}
	var last := {}
	var most := 0
	for i in 2000:
		_go(w, 1)
		if String(c.leg) != "board":
			break
		_sight(w, v, c)
		var r: Dictionary = v.s.wing[int(c.id)]
		check_eq(Surface.pose(r, v.s.t, AirArt13.shared()).slice(0, 2), ["land", 99.0], "it stands with its ramp down, nobody runs out")
		if not r.has("teams"):
			check(false, "its teams are read")
			break
		most = maxi(most, r.teams.size())
		for k in r.teams.size():
			var L: Dictionary = r.teams[k]
			var id := int(c.litters[k].id)
			var q := Litter.team(L, r.pos, r.yaw, 1.0, "gryphon")
			var seen: Array = legs.get_or_add(id, [])
			if not seen.has(L.leg):
				seen.append(L.leg)
				if L.leg == "out":
					check(float(q.a) < 0.6 and float(q.up) > 0.3, "it comes out of the hold: %s" % [q])
			if L.leg == "lift":
				check((q.pos as Vector2).distance_to(w.entities[id].pos) < 0.6, "it kneels at the man")
			if last.has(id):
				check((q.pos as Vector2).distance_to(last[id]) < 0.4, "a team walks, it does not jump: %s to %s (%s)" % [last[id], q.pos, L])
			last[id] = q.pos
		var el = v.el
		for k in 2:   # the first asks for its picture
			el.got.clear()
			v.s.begin(el)
			v.s.push_craft(el, int(c.id), "a_ua02_gryphon", Vector2(2000, 2000), 1.0, Color.WHITE)
			AirArt13.shared().finish()
		var drawn: Array = v.s.items.filter(func(it): return (it as Callable).get_method() == &"_draw")
		check_eq(drawn.size(), r.teams.size(), "the team is drawn, no guards")
		for k in mini(drawn.size(), r.teams.size()):
			var q := Litter.team(r.teams[k], r.pos, r.yaw, v.s._u(), "gryphon")
			var at: Vector2 = (drawn[k] as Callable).get_bound_arguments()[3]
			check(at.distance_to(Vector2(2000, 2000) + ViewUtil.iso(q.pos) - ViewUtil.iso(r.pos) - Vector2(0, float(q.up) * 10.0)) < 1.0, "on the way over its own ramp, not a Seraph's: %s" % at)
	check_eq(most, 1, "one team")
	check_eq(legs.size(), 3, "everybody is fetched")
	for id in legs:
		check_eq(legs[id], ["out", "lift", "in"], "there, onto the stretcher, back")
	_shut(v)
	var out := {"type": "gryphon", "act": "out", "since": 0.0, "alt": 0.0}
	check_eq(Surface.pose(out, 1.0, AirArt13.shared())[0], "unload", "where it puts troops down they run out")
	check_eq(Surface.pose(out.merged({"teams": [{}]}), 1.0, AirArt13.shared())[0], "land", "not at a hospital: there the stretchers are carried out")
	var at := {"type": "gryphon", "act": "mission", "leg": "out", "mission": {"kind": "drop"}, "goal": "bring", "med": -1, "t": 80}
	check(Litter.teams(w, at).is_empty() and not Litter.needed(at), "no stretchers on a troop drop")
	at.mission = {"kind": "deliver"}
	check(Litter.teams(w, at).size() == 1 and Litter.needed(at), "one team at a hospital")
	var q := Litter.team(Litter.teams(w, at)[0], Vector2(20, 20), 0.0, 1.0, "gryphon")
	check((q.pos as Vector2).x < 18.6 and absf((q.pos as Vector2).y - 20.0) < 0.1 and String(q.frame).begins_with("full"), "out at the tail: %s" % [q])


## The way of a team from the ramp to a man anywhere round it: never through the hull, and never longer than round it.
func test_a_team_walks_round_the_hull() -> void:
	for type in ["seraph", "gryphon"]:
		var body := Vector2(3.0, 0.95) if type == "seraph" else Vector2(2.5, 1.2)   # half its length and width
		for turn in 16:
			var yaw := turn * PI / 8.0
			for i in 48:
				var to := Vector2.from_angle(i * TAU / 48.0)
				to = to * minf((body.x + 1.0) / maxf(absf(to.x), 0.001), (body.y + 1.0) / maxf(absf(to.y), 0.001))   # as near as a man can lie: a tile from the outline
				var path := Litter.way(Litter.DOORS[type], Vector2(30, 30), yaw, Vector2(30, 30) + to.rotated(yaw))
				var ramp: float = path[0].distance_to(path[1])
				var all := 0.0
				for k in path.size() - 1:
					all += path[k].distance_to(path[k + 1])
				for k in 60:
					var at: Array = Litter.along(path, k / 59.0)
					var x := ((at[0] as Vector2) - Vector2(30, 30)).rotated(-yaw)
					if float(at[2]) > ramp + 0.01 and not (type == "gryphon" and x.x < -1.9):   # beyond the ramp's foot a Gryphon has only its tail, high over their heads
						check(absf(x.x) > body.x or absf(x.y) > body.y - 0.01, "%s turned %d, man at %s: through the hull at %s" % [type, turn, to, x])
				check(all < 2.0 * (body.x + body.y) + 5.5, "%s: no detour to %s (%.1f tiles)" % [type, to, all])
				check(((path[-1] - Vector2(30, 30)).rotated(-yaw)).distance_to(to) < 0.5, "to the man himself")


## Put down in the editor or by a scenario it has no hangar and stands in no book: drawn as its kind in the air, no blank and no jump, and gone when it is gone.
func test_an_aircraft_without_a_hangar_is_drawn() -> void:
	var w := _air_world()
	var ids: Array = []
	for d in ["a_ua01_wyvern", "a_ua02_gryphon", "a_ua03_basilisk", "a_ua04_seraph", "a_ua05a_strix", "a_ua05b_harpy_j", "a_ua05c_halo"]:
		ids.append([w.spawn_unit(d, 0, Vector2(30 + ids.size() * 3, 40)), d])
	var v := _screen(w)
	v.s.read(w, 0)
	v.s._tick = int(w.tick)
	v.mv._world = w
	var draw := func(q) -> bool:
		v.s.begin(v.el)
		return v.s.push_craft(v.el, q[0], q[1], ViewUtil.iso(w.entities[q[0]].pos), 1.0, Color.WHITE)
	for q in ids:
		draw.call(q)
	v.s._look()   # the game stands still, as in the editor: the next frame has it
	for q in ids:
		check(draw.call(q), "%s is drawn" % q[1])
		AirArt13.shared().finish()
		draw.call(q)
		check(v.s.items.any(func(it): return (it as Callable).get_method() == &"_body"), "%s: its own picture" % q[1])
		check(float(v.s.lift.get(q[0], 0.0)) > 50.0, "%s: in the air" % q[1])
		var had: float = v.s.lift[q[0]]
		w.entities[q[0]].pos += Vector2(0.2, 0)
		_go(w, 1)
		v.s.t += 0.05
		v.s._look()
		check(draw.call(q) and absf(float(v.s.lift[q[0]]) - had) < 1.0, "%s: it keeps its height" % q[1])
	for q in ids:
		w.entities.erase(q[0])
	_go(w, 1)
	v.s._look()
	check(v.s._alone.is_empty() and v.s.wing.is_empty(), "and forgotten")
	_shut(v)


## On its station the rules look at an aircraft every fifth tick only: on the screen it hangs still, no twitch in place, height or picture.
func test_an_aircraft_at_rest_is_drawn_at_rest() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 12)}), "move")
	_until(w, 3000, "on its station", func(): return String(c.leg) == "hold" and float(c.v) == 0.0)
	_go(w, 60)
	var v := _screen(w)
	var had := {}
	for i in 60:
		_go(w, 1)
		var d := _sight(w, v, c)
		var r: Dictionary = v.s.wing[int(c.id)]
		var now := {"pos": r.pos, "yaw": r.yaw, "h": d.h, "seq": d.seq}
		if i > 1:
			check_eq(now, had, "tick %d" % i)
		had = now
	_shut(v)


func test_a_seraph_winches_them_up_where_it_cannot_land() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var c := _seraph(w, e)
	var at := _spot(w, e, 14)
	_hurt(w, at, 2)
	var v := _screen(w)
	var hoisted := [0]
	var seen := _follow(w, v, c, 2500, func():
		if String(c.act) == "mission" and String(c.leg) == "go":
			c.hoist = true   # as when enemies are near
		hoisted[0] += 1 if String(c.leg) == "hoist" else 0
		return hoisted[0] > 60)
	check((seen.get("hoist", []) as Array) == ["hoist"], "the winch: %s" % [seen])
	var last := w.tick
	while (String(c.leg) != "hoist" or int(c.t) < int(Craft13.kind(c).hoist) - 1) and w.tick < last + 2500:   # the next man from the start
		if String(c.act) == "mission" and String(c.leg) == "go" and c.has("pick"):
			c.hoist = true
			c.at = w.entities[int(c.pick)].pos
		_go(w, 1)
	check(String(c.leg) == "hoist" and c.has("pick"), "the next one is winched up too")
	if not c.has("pick"):
		_shut(v)
		return
	c.t = int(Craft13.kind(c).hoist)
	var man := int(c.pick)
	var got: Array = []
	while String(c.leg) == "hoist" and int(c.get("pick", -1)) == man and got.size() < 500:
		var d := _sight(w, v, c)
		got.append(int(d.i))
		check(v.s.push_craft(v.el, man, "rifleman", Vector2.ZERO, 1.0, Color.WHITE), "he is in its picture and nowhere else")
		v.el.vis_units = [{"id": man + 1}, {"id": man}]
		v.el.vis_sp = PackedVector2Array([Vector2.ZERO, Vector2.ONE])
		check(v.s.push_craft(v.el, man, "rifleman", Vector2.ZERO, 1.0, Color.WHITE) and v.el.vis_units == [{"id": man + 1}] and v.el.vis_sp.size() == 1, "nor his health bar")
		check(not v.s.push_craft(v.el, man + 5000, "rifleman", Vector2.ZERO, 1.0, Color.WHITE), "all others are drawn as ever")
		v.el.vis_units = [{"id": man}, {"id": man + 1}]
		v.el.vis_sp = PackedVector2Array([Vector2.ZERO, Vector2.ONE])
		v.s.push_craft(v.el, man, "rifleman", Vector2.ZERO, 1.0, Color.WHITE)
		check_eq(v.el.vis_units.size(), 2, "the bar of whoever else was listed last stays")
		_go(w, 1)
	c.erase("pick")
	v.s._tick = int(w.tick)
	v.s.read(w, 0)
	check(not v.s.push_craft(v.el, man, "rifleman", Vector2.ZERO, 1.0, Color.WHITE), "off the winch, whoever lies there is drawn again")
	check(got.size() == int(Craft13.kind(c).hoist) and got[0] == got.min() and got[-1] == got.max() and got.max() - got.min() == 9, "the litter goes down and up once for one man: %s" % [got])
	for i in got.size() - 1:
		check(got[i + 1] - got[i] in [0, 1], "picture after picture, at tick %d" % i)
	var r := {"type": "seraph", "act": "hoist", "since": 0.0, "alt": 60.0, "hoist": 0.5, "step": 0.01, "out": true}
	check_eq(Surface.pose(r, 1.0, AirArt13.shared())[2], true, "at a hospital they go down with the winch")
	_shut(v)


## At far zoom only its symbol was drawn: its picture is read while it is still too deep to be seen, or the opening is empty for a moment.
func test_a_tube_picture_is_read_before_it_can_be_seen() -> void:
	var w := _air_world()
	var e := _medics(w, 1, false)
	var v := _screen(w)
	v.s.read(w, 0)
	var art = AirArt13.shared()
	art.finish()
	var had: Dictionary = art.stats()
	var x := {"id": 1, "type": "seraph", "deep": Surface.SEEN_DEEP + 10.0, "deep0": Surface.SEEN_DEEP + 10.0, "yaw": 0.0, "owner": int(e.owner), "up": false}
	v.s._tube(null, {"crafts": [x]}, Vector2.ZERO, 100.0, Color.WHITE)
	var now: Dictionary = art.stats()
	check(int(now.jobs) + int(now.loads) > int(had.jobs) + int(had.loads), "asked for: %s to %s" % [had, now])
	_shut(v)


## The ruin of every portal and of the pad is on the screen, from the world's own event to the picture: where it stood, under all that stands, two minutes long.
func test_the_ruins_are_drawn() -> void:
	for all in [true, false]:
		var w := _air_world()
		if all:
			_full(w, ["air_basilisk"])
		else:
			_medics(w, 1, false)
		var el := V13c.WholeLayer.new()
		el.art.norm_async = false
		el.art.hd_async = false
		el.icons.art = el.art
		var mv := Match.new()
		var s := Pen.new()
		el.mv = mv
		mv.world = w
		mv._world = w
		mv.air13 = s
		s.mv = mv
		s._ready()
		var show := func() -> Array:   # what the real entity layer has this view draw
			RenderSnap.build(w)
			mv.snap = RenderSnap.latest(w).duplicate()
			s.t += 0.05
			s._tick = int(w.tick)
			s.read(w, 0)
			el._refresh(false, false)
			s.parts.clear()
			for k in el._sorted:
				var page: int = el._page[k % EntityLayer.IDX_MUL]
				if page >= EntityLayer.AIR13_PAGE:
					s.draw_item(el, page - EntityLayer.AIR13_PAGE)
			return s.parts.filter(func(q): return String(q[0]).ends_with("ruin.png"))
		var flat: Array = w.entities.values().filter(func(b): return b.kind == "building" and Surface.is_flat(String(b.def)))
		check_eq(flat.map(func(b): return String(b.def)).filter(func(d): return d in ([Surface.PORTAL, Surface.RAMP, Surface.PAD] if all else [Surface.PORTAL, Surface.CRADLE, Surface.PAD])).size(), 3, "portal, pad and the floor's own portal stand")
		check((show.call() as Array).is_empty() and s.parts.size() >= 3, "whole: no ruin, their own pictures")
		for b in flat:
			w.destroy(int(b.id), "test", -1)
		mv.world_events.emit(w.events.duplicate())
		_go(w, 3)
		var got: Array = show.call()
		check_eq(got.size(), flat.size(), "one ruin each: %s" % [got])
		for b in flat:
			var file := "pad/ruin.png" if String(b.def) == Surface.PAD else "portal/%s_ruin.png" % Surface._kit(b)
			check(got.any(func(q): return q[0] == file and (q[1] as Vector2).is_equal_approx(ViewUtil.iso(b.pos)) and float(q[2]) == 1.0), "%s where it stood: %s" % [file, got])
			var im: Image = ArtCatalog.decode(AirArt13.DIR + file)
			var solid := 0
			for i in 4000:
				solid += int(im.get_pixel(i * 37 % im.get_width(), i * 91 % im.get_height()).a > 0.8)
			check(solid > 600, "%s can be seen: %d of 4000 points" % [file, solid])
		mv.seen = false
		check_eq((show.call() as Array).size(), flat.size(), "it stays in the fog: the eyes of a portal are gone with it")
		mv.known = false
		check((show.call() as Array).is_empty(), "not where nobody has ever been")
		mv.known = true
		s.ruins.map(func(q): q.seen = false)
		check((show.call() as Array).is_empty(), "somebody else's, destroyed while nobody looked: not known")
		mv.seen = true
		check_eq((show.call() as Array).size(), flat.size(), "until somebody looks")
		s.t += Surface.RUIN_S - 5.0
		got = show.call()
		check(got.size() == flat.size() and got.all(func(q): return float(q[2]) > 0.2 and float(q[2]) < 0.8), "it fades at the end: %s" % [got])
		s.t += 6.0
		check((show.call() as Array).is_empty() and s.ruins.is_empty(), "and is gone")
		mv.seen = false
		s.on_event({"type": "EntityDestroyed", "def": Surface.PAD, "id": 9998, "pos": Vector2(20, 20), "owner": 1, "kind": "building"})
		check((show.call() as Array).is_empty() and s.ruins.size() == 1, "an enemy's pad that fell where nobody looked: not known")
		s.on_event({"type": "EntityDestroyed", "def": Surface.PAD, "id": 9999, "pos": Vector2(30, 20), "owner": 0, "kind": "building"})
		check_eq((show.call() as Array).size(), 1, "his own is: he is told")
		mv.seen = true
		check_eq((show.call() as Array).size(), 2, "the other when somebody looks")
		mv.air13 = null
		el.mv = null
		el.free()
		s.free()


## Saved within two minutes of a destruction and loaded: the event is long gone, the ruin lies there and goes when it would have gone. A site that was called off
## never stood there; what fell unseen stays unknown until somebody looks.
func test_a_ruin_is_there_after_loading() -> void:
	var w := _air_world()
	_medics(w, 1, false)
	var flat: Array = w.entities.values().filter(func(b): return b.kind == "building" and Surface.is_flat(String(b.def)))
	for b in flat:
		w.destroy(int(b.id), "test", -1)
	_go(w, 400)
	var again := SimWorld.from_dict(w.to_dict())
	for fid in [0, 1]:
		var v := _screen(again, fid)
		v.s.t = 7.0
		v.s.read(again, fid)
		check_eq(v.s.ruins.size(), flat.size(), "one each")
		for b in flat:
			check(v.s.ruins.any(func(q): return q.def == b.def and (q.pos as Vector2).is_equal_approx(b.pos) and int(q.size) == int(b.size) and absf(float(q.t) + 13.0) < 0.2 and bool(q.seen) == (fid == 0)), "%s: where it stood, 20 s old" % b.def)
		v.s.read(again, fid)
		check_eq(v.s.ruins.size(), flat.size(), "not twice")
		_shut(v)
	for x in again.entities.values():
		if x.kind == "wreck":
			x.tick = int(again.tick) - int(Surface.RUIN_S * 20.0)
	var v := _screen(again)
	v.s.read(again, 0)
	check(v.s.ruins.is_empty(), "two minutes later it is gone")
	check_eq(Surface.RUIN_S, 120.0, "two minutes")
	v.s.on_event({"type": "EntityDestroyed", "def": Surface.PAD, "id": 9999, "pos": Vector2(20, 20), "owner": 0, "kind": "building", "cause": "cancelled"})
	check(v.s.ruins.is_empty(), "a site that was called off leaves none")
	_shut(v)


## No frame waits for a portal's pictures: they are read as soon as it stands there, a few of them come in at a time, and they stay as long as it does.
func test_a_portals_pictures_are_there_before_its_iris_moves() -> void:
	var w := _air_world()
	_full(w, ["air_basilisk"])
	var v := _screen(w)
	v.s.read(w, 0)
	check(v.s._wait.size() > 40 and v.s._tex.is_empty(), "asked for on worker threads: %d" % v.s._wait.size())
	for q in v.s._wait.values():   # all of them ready at once, as after a slow frame
		while not WorkerThreadPool.is_task_completed(int(q[0])):
			OS.delay_msec(1)
	var most := 0
	for i in 5000:
		var had: int = v.s.bytes()
		v.s._pictures()
		most = maxi(most, v.s.bytes() - had)
		if v.s._wait.is_empty():
			break
		OS.delay_msec(1)
	check(v.s._wait.is_empty() and most > 0 and most < 2 * Surface.LAND_BYTES, "in small steps: %d bytes at most in a frame" % most)
	var files := {}
	for j in ["portal/big.json", "portal/ramp.json", "portal/guns.json", "pad/pad.json"]:
		for p in v.s._json(j).parts.values():
			if not String(p.file).ends_with("site.png"):
				files[String(p.file)] = true
	for f in files:
		check(v.s._picture(f) != null, f)
	check_eq(v.s.late, 0, "none was read by the frame that draws it")
	v.s.t += Surface.IDLE_S * 0.8
	while int(w.tick) % 100 != 0:
		_go(w, 1)
	v.s._tick = int(w.tick)
	v.s.read(w, 0)
	v.s.t += Surface.IDLE_S * 0.8
	v.s._pictures()
	check_eq(v.s._tex.size(), files.size(), "they stay while the portal stands, drawn or not")
	v.s.t += Surface.IDLE_S
	v.s._pictures()
	check_eq(v.s._tex.size(), 0, "and go when none has stood there for a while")
	_shut(v)


## Stands where the match has its world while the next step runs on its own thread: whoever asks it for anything is written down.
class Running:
	extends RefCounted
	var asked: Array = []
	func _get(what: StringName) -> Variant:
		asked.append(what)
		return {} if what in [&"map", &"entities", &"sys_state", &"cache"] else 0


class Tiles:
	extends RefCounted
	var kinds := {}
	func _tile_for(kind: int, _v: int, _x: int, _y: int) -> Image:
		kinds[kind] = true
		var im := Image.create(16, 8, false, Image.FORMAT_RGBA8)
		im.fill(Color(0.2, 0.4, 0.1))
		return im


## A frame that is drawn while a step runs shows what was read before it: the live state is not touched, not even the map under an aircraft or a portal.
func test_nothing_is_read_while_a_step_runs() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	_go(w, 5)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "off")
	_until(w, 1500, "in the air", func(): return w.entities.has(int(c.id)) and String(c.act) == "mission")
	RenderSnap.build(w)
	var mv := Match.new()
	mv.snap = RenderSnap.latest(w)
	mv.terrain_layer = Tiles.new()
	var s = Surface.new()
	s.mv = mv
	mv.air13 = s
	s._tick = int(w.tick)
	s.read(w, 0)
	var id := int(c.id)
	var at: Vector2 = w.entities[id].pos
	s.wing[id].merge({"alt": 40.0, "alt0": 40.0, "act": "down"}, true)   # low: it blows up the dust of the ground below it
	var el = V13c.Layer.new()
	var own: Array = w.entities.values().filter(func(u): return Surface.is_flat(String(u.def))).map(func(u): return u.duplicate(true))
	check_eq(own.size(), 2, "a portal and the pad stand there")
	var run := Running.new()
	mv.world = run
	mv._world = run
	for k in 2:   # the first time its pictures are only asked for
		s._process(0.05)
		s.begin(el)
		check(s.push_craft(el, id, "a_ua02_gryphon", ViewUtil.iso(at), 1.0, Color.WHITE), "the aircraft is drawn")
		for u in own:
			check(s.push_static(el, u, ViewUtil.iso(u.pos), Color.WHITE), "%s is drawn" % u.def)
		AirArt13.shared().finish()
	for u in own:
		check(s.ground_color(u).is_equal_approx(Color(0.2, 0.4, 0.1)) or absf(s.ground_color(u).g - 0.4) < 0.01, "the ground's colour round %s" % u.def)
	check_eq(run.asked, [], "nobody asked the state the rules are working on")
	check(s.counts.craft == 1 and s.lift.has(id), "low over the ground: %s" % s.lift)
	# what lies there is what the last look between two steps said
	var cell := w.cell_of(at)
	var i := cell.y * int(w.map.w) + cell.x
	for q in [[Surface.Terrain.WATER, "water"], [Surface.Terrain.FOREST, "leaves"]]:
		w.map.terrain[i] = q[0]
		s.read(w, 0)
		check_eq(s.ground_kind(at), q[1], "ground")
	check_eq(s.ground_kind(Vector2(-1, 3)), "dust", "off the map")
	mv.air13 = null
	el.free()
	s.free()


## A worker that needs the renderer, as reading a picture does in an exported game, while the main thread waits for it: both go on. It gives up after three seconds.
func test_waiting_for_a_picture_never_stops_the_game() -> void:
	var ask := func(out: Array) -> void:
		var served := [false]
		RenderingServer.call_on_render_thread(func() -> void: served[0] = true)
		for i in 300:
			if served[0]:
				break
			OS.delay_msec(10)
		out.append(Image.create(4, 4, false, Image.FORMAT_RGBA8) if served[0] else null)
	var s = Surface.new()
	var got: Array = []
	s._wait["a.png"] = [WorkerThreadPool.add_task(ask.bind(got)), got]
	check(s._picture("a.png") != null, "a frame that needs the picture now gets it")
	check_eq(s.late, 1, "and had to wait for it")
	var last: Array = []
	s._wait["b.png"] = [WorkerThreadPool.add_task(ask.bind(last)), last]
	s.free()
	check(last.size() == 1 and last[0] != null, "the match can end while pictures are being read")


## The pad's lift takes a carrier down as it stood when it landed, wings out; one without room for that has them in, and a Basilisk lies level.
func test_on_the_lift_an_aircraft_stays_as_it_landed() -> void:
	var a = Surface.AirArt13.new()
	for type in ["gryphon", "seraph"]:
		var end: String = a.frame_at(type, "land", float(a.seconds_of(type, "land")) * 0.999).frame
		for up in [true, false]:
			var q: Array = Surface.tube_pose(type, up, true)
			check(q[0] == "land" and a.frame_at(type, q[0], float(q[1])).frame == end, "%s on the lift: %s" % [type, q])
			q = Surface.tube_pose(type, up, false)
			check_eq(q, ["launch", 0.0], "%s in the tube has its wings in" % type)
	check_eq(Surface.tube_pose("wyvern", false, true), ["launch", 0.0], "wings in")
	check_eq(Surface.tube_pose("basilisk", true, true), ["home", 99.0], "level")
