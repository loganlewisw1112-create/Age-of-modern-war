extends "res://tests/air13d_base.gd"
## G13 slice 5: a match saved in the middle of every sequence of the air wing goes on exactly as the one that was never saved. The live match is the witness: a copy is
## saved and loaded in each new state it comes through, and AHEAD ticks later both must have the same hash.

const AHEAD := 150

var _due: Array = []    # [tick, label, loaded world]
var _seen_states := {}
var _live: Dictionary = {}


func _save(w: SimWorld, label: String) -> void:
	var path := "user://save13s5.sav"
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if check(loaded != null, "%s: loads" % label) and check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label):
		_due.append([w.tick + AHEAD, label, loaded])


## What is going on, as words; each new one is saved once.
func _states(w: SimWorld, e: Dictionary) -> Array:
	var out: Array = []
	for c in w.sys_state[AirWing13.KEY].crafts.values():
		out.append("%s %s %s %s" % [c.type, c.state, c.act if c.state == "out" else "", c.leg if c.state == "out" else ""])
	for name in _tube(w, e).get("lanes", {}):
		for row in _tube(w, e).lanes[name].rows.values():
			out.append("lane %s %s %s" % [name, row.kind, row.state])
	for name in Stores13.of(w, int(e.id)).get("lifts", {}):
		out.append("lift %s %s" % [name, Stores13.of(w, int(e.id)).lifts[name].state])
	for F2 in Furies13.state(w).floors.values():
		out.append("magazine %s" % F2.mag.state)
		if int(F2.chain_t) > 0:
			out.append("magazine chain")   # a canister is being hung on it
	var H := _hosp(w, e)
	if not H.is_empty():
		for lift in Hospital13.lifts(H):
			out.append("medlift %s %s" % [lift.state, lift.what])
		for P in H.pats.values():
			out.append("ward %s" % P.ward)
	for f in w.sys_state[AirWing13.KEY].floors.values():
		if int(f.hall_t) > 0:
			out.append("module")
		if not (f.line as Array).is_empty():
			out.append("line %s" % f.type)
	for r in Basilisk13.all(w).values():
		if not r.job.is_empty():
			out.append("portal job %s" % r.lane)
	if _tube(w, e).has("raid13"):
		out.append("raid")
	for floor in e.understrike_floors:
		if floor.has("air_held13"):
			out.append("held")
	return out


func _watch(w: SimWorld, e: Dictionary, n: int, done := Callable()) -> void:
	for i in n:
		_go(w, 1)
		for s in _states(w, e):
			if not _seen_states.has(s):
				_seen_states[s] = w.tick
				_save(w, s)
		_check_due(w)
		if done.is_valid() and done.call():
			break


func _check_due(w: SimWorld) -> void:
	while not _due.is_empty() and int(_due[0][0]) <= w.tick:
		var row: Array = _due.pop_front()
		var loaded: SimWorld = row[2]
		loaded.run_ticks(AHEAD)
		if not check_eq(loaded.state_hash(), w.state_hash(), "saved in \"%s\": the same %d ticks on" % [row[1], AHEAD]):
			print("AIR13C_DIFF ", row[1], " ", _diff(loaded.to_dict().sys_state, w.to_dict().sys_state, ""), " || ", _diff(loaded.to_dict(), w.to_dict(), ""))
		check_eq(Network13.count_check(loaded), [], "%s: sound" % row[1])


func _end(w: SimWorld) -> void:
	while not _due.is_empty():
		_go(w, 1)
		_check_due(w)


func _want(list: Array) -> void:
	for s in list:
		check(_seen_states.keys().any(func(k): return String(k).begins_with(s)), "saved in \"%s\"" % s)


func test_the_medevac_from_the_field_to_the_reserve() -> void:
	_due = []
	_seen_states = {}
	var w := _air_world()
	var e := _medics(w, 2)
	_hosp(w, e).doses = 0
	var at := _spot(w, e, 13)
	_fac(w, e, Q).auto = false
	var ids := _hurt(w, at, 5, 700) + _hurt(w, at + Vector2(0, 3), 1)
	var hot := _spot(w, e, 20)
	_ok(w, _fly(_seraph(w, e), "medevac", {"target": at}), "go")
	_watch(w, e, 2600, func(): return _reserve(e, ids).size() == 6)
	_end(w)   # an order goes to the live match only: the copies must be through first
	w.spawn_unit("recon", 0, hot + Vector2(0, 3))
	w.entities[w.spawn_unit("mbt", 1, hot + Vector2(5, 0))].stance = "hold"
	ids += _hurt(w, hot, 2)
	_ok(w, _fly(_seraph(w, e, 1), "medevac", {"target": hot}), "under fire")
	_watch(w, e, 4000, func(): return _reserve(e, ids).size() + ids.filter(func(id): return _where(w, id).is_empty()).size() == 8)
	_end(w)
	_want(["seraph tow", "seraph deck", "seraph launch", "seraph out mission go", "seraph out mission flare", "seraph out mission down", "seraph out mission board", "seraph out mission hoist", "seraph out home", "seraph sink",
		"lane cradle launch wait", "lane cradle launch run", "lane cradle", "medlift load stretchers", "medlift ride stretchers", "medlift unload stretchers", "medlift back", "medlift ride stores", "ward theatre", "ward icu", "ward ward", "ward hall"])


func test_the_module_the_portal_and_a_line() -> void:
	_due = []
	_seen_states = {}
	var w := _air_world({"instant_build": false})
	var e := _full(w, [])
	AirTube13.build_floor_now(w, e, e.understrike_floors[Q], "air_seraph")
	AirWing13._sync(w)
	_watch(w, e, 200)
	_end(w)
	_ok(w, _fl(e, Q, "air_hangar"), "module")
	_watch(w, e, 200)
	_go(w, 4700)
	_end(w)
	_ok(w, _fl(e, Q, "air_build"), "build")
	_watch(w, e, 60)
	_end(w)
	_want(["portal job cradle", "module", "line air_seraph"])


func test_launch_catapult_salvo_and_loads() -> void:
	_due = []
	_seen_states = {}
	var w := _air_world()
	var e := _full(w, ["air_basilisk", "air_furies", "air_stores"])
	Stores13.fill_now(w, int(e.id))
	Furies13.stock_now(w, _floor_id(e, F), "strix", 24)
	_fury(w, e).chain.strix = 12   # the rest is hung on it while the match runs
	for rack in Stores13.of(w, int(e.id)).racks.values():
		rack.ammo = int(rack.ammo) / 2   # so that the weapons lifts run
	_hawks(w, e, 3)
	var t := _target(w, _spot(w, e, 18))
	var wyvern := _craft(w, e, W)
	var gryphon := _craft(w, e, G)
	_ok(w, _fly(wyvern, "strike", {"target_id": int(t.id)}), "strike")
	_ok(w, _fly(gryphon, "move", {"target": _spot(w, e, 10)}), "move")
	_ok(w, _fl(e, B, "air_scramble", {"target": _spot(w, e, 12)}), "scramble")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 12, "target": t.pos}), "salvo")
	_watch(w, e, 900)
	_end(w)
	_ok(w, _to(gryphon, "air_home", {"way": "tube"}), "home")
	_watch(w, e, 1500, func(): return gryphon.state == "service" and wyvern.state == "service")
	_end(w)
	_want(["wyvern launch", "gryphon launch", "basilisk launch", "wyvern out mission", "wyvern sink", "gryphon service", "gryphon sink", "lane ramp launch run", "lane central launch wait", "lane central launch run", "lift shared load", "lift shared up", "magazine fire", "magazine chain", "magazine cool"])


func test_a_raid() -> void:
	_due = []
	_seen_states = {}
	var w := _air_world()
	w.factions[1].faction_def = "machine"
	w.ai_state[1] = preload("res://sim/ai/ai_controller.gd").new_state(w, 1)
	var e := _medics(w, 2)
	AirTube13.mark_found(w, 1, int(e.id))
	for i in 4:
		var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(w.entities[int(_tube(w, e).pad)].pos) + Vector2(i, 0))]
		foe.stance = "hold"
		foe.hp = 100000.0
	e.understrike_floors[Q].occupied_by = 1
	e.understrike_floors[Q].occupation_strength = 3
	_watch(w, e, 500)
	_end(w)
	_want(["raid", "held"])
