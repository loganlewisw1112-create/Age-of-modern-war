extends "res://tests/air13c_base.gd"
## G13 slice 5: what the first two wing test files left open: a captured bunker, a storm, a floor under a raid that really came, a load let off again, a change of
## hangar, the turn-round order, the standing number, readiness switched off, and an enemy interceptor that hunts one of ours.

const AiController = preload("res://sim/ai/ai_controller.gd")


func test_captured_bunker() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk", "air_furies", "air_stores"])
	var c := _craft(w, e, W)
	var stay := _craft(w, e, W)
	var hawk: Dictionary = _hawks(w, e, 1)[0]
	Furies13.stock_now(w, _floor_id(e, F), "strix", 6)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 12)}), "move")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 6, "target": _spot(w, e, 8)}), "drones")
	_ok(w, _fl(e, W, "air_build"), "one on the line")
	_until(w, 900, "both outside", func(): return c.state == "out" and Furies13.state(w).flights.size() == 6)
	e.owner = 1
	_go(w, 2)
	var line: Array = _fac(w, e, W).line.duplicate()
	var shelf := Stores13.ammo_in(Stores13.of(w, int(e.id)))
	_go(w, 100)
	check_eq(_fac(w, e, W).line, line, "the line stands still")
	check_eq(Stores13.ammo_in(Stores13.of(w, int(e.id))), shelf, "and so do the stores")
	check_eq(w.preview_command(_fly(stay, "move", {"target": _spot(w, e, 12)})), "Another side holds its bunker.", "what is below cannot be sent")
	for type in ["air_build", "air_scramble", "air_drone_build", "air_shelf"]:
		check(w.preview_command(_fl(e, W, type).merged({"issuer": 1}, true)) != "", "%s does not work for the new holder" % type)
		check(w.preview_command(_fl(e, W, type).merged({"issuer": 0}, true)) != "", "%s nor for the old one" % type)
	check_eq(w.preview_command(_fly(c, "move", {"target": _spot(w, e, 14)})), "", "what is outside still listens")
	_ok(w, _to(c, "air_home"), "home")
	_go(w, 400)
	check(not Craft13.below(c), "it does not land in an enemy's bunker")
	check(Craft13.below(hawk), "no scramble for the enemy")
	var drones: Array = Furies13.state(w).flights.values()
	for R in drones:
		R.t = 480   # hardly any charge left: they want to go home
	_go(w, 200)
	check(Furies13.state(w).flights.size() == 6 and drones.all(func(R): return R.leg == "home"), "nor do the drones")
	var hatch: Vector2 = Craft13.portal_pos(w, int(e.id))
	check(drones.all(func(R): return w.entities[int(R.id)].pos.distance_to(hatch) > 3.0), "which keep away from it")
	e.owner = 0
	_until(w, 2500, "taken back, they come home", func(): return Craft13.below(c) and Furies13.state(w).flights.is_empty())
	_until(w, 100, "and the line runs", func(): return _fac(w, e, W).line != line)
	_books_ok()


func test_storm_keeps_aircraft_on_deck() -> void:
	var w := _air_world({"env": {"season": "summer"}})
	var e := _full(w)
	var c := _craft(w, e, W)
	var hawk: Dictionary = _hawks(w, e, 1)[0]
	w.sys_state.env12.storm_until = w.tick + 2000
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 12)}), "the order stands")
	_ok(w, _fly(hawk, "patrol", {"target": _spot(w, e, 12)}), "this one too")
	_until(w, 1000, "both stand armed on deck, with the reason", func(): return [c, hawk].all(func(x): return x.state == "deck" and x.why == "Grounded by the storm."))
	_go(w, 300)
	check([c, hawk].all(func(x): return x.state == "deck"), "and stay there")
	w.sys_state.env12.storm_until = w.tick
	_until(w, 600, "when it is over both go", func(): return c.state == "out" and hawk.state == "out")


## Three soldiers of a live side stand at the floor's surface exit: the raid is the game's own.
func test_a_floor_under_a_raid() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies", "air_stores"])
	w.factions[1].faction_def = "human_b"
	w.ai_state[1] = AiController.new_state(w, 1)
	w.ai_state[1].next_think_tick = 1 << 40
	var floor: Dictionary = e.understrike_floors[W]
	var c := _craft(w, e, W)
	var g := _craft(w, e, G)
	_ok(w, _fl(e, W, "air_build"), "one on the line")
	_go(w, 20)
	floor.surface_exit = w.cell_of(_spot(w, e, 9))
	floor.raid_after = 0
	Understrike._track(w, e)
	var foes: Array = []
	for i in 4:
		var t: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(floor.surface_exit) + Vector2(i * 0.6, 0.5))]
		t.stance = "hold"
		t.hp = 100000.0
		foes.append(t)
	_until(w, 200, "the raid is found", func(): return floor.has("raid"))
	_go(w, 1)
	var line: Array = _fac(w, e, W).line.duplicate()
	_go(w, 60)
	check_eq(_fac(w, e, W).line, line, "the line stands still")
	check_eq(AirWing13.floor_off(w, _fac(w, e, W)), "This sector is raided, held or damaged.", "and says why")
	check_eq(w.preview_command(_fl(e, W, "air_build")), "This sector is raided, held or damaged.", "no new order")
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 12)}), "an aircraft may be told to go")
	_ok(w, _fly(g, "move", {"target": _spot(w, e, 12)}), "one from the floor above too")
	_go(w, 200)
	check_eq(c.state, "stowed", "but nothing on the raided floor moves")
	Stores13.of(w, int(e.id)).racks[int(floor.id)].ammo = 0
	check(Stores13.draw(w, int(e.id), int(floor.id), 10).contains("this floor is raided"), "no load comes to it")
	_until(w, 4000, "nobody defends it: it is held", func(): return floor.has("occupied_by"))
	check(AirWing13.floor_off(w, _fac(w, e, W)) != "", "held: still shut")
	for t in foes:
		w.destroy(int(t.id), "test", 0)
	for key in ["raid", "occupied_by", "occupation_strength", "repair_ticks"]:
		floor.erase(key)   # won back
	_until(w, 900, "then it goes", func(): return c.state == "out")
	_books_ok()


func test_unload_below_and_outside() -> void:
	var w := _air_world()
	var e := _full(w)
	var g := _craft(w, e, G)
	check_eq(w.preview_command(_to(g, "air_unload")), "It has nobody aboard.", "empty")
	var ids := _squad(w, e, 4)
	_ok(w, _to(g, "air_load", {"troop_ids": ids}), "load")
	_until(w, 300, "aboard", func(): return g.unit.cargo.size() == 4)
	_ok(w, _to(g, "air_unload"), "off again")
	_go(w, 2)
	check(g.unit.cargo.is_empty(), "nobody aboard")
	check(ids.all(func(id): return not Floor11.find_unit(e, id).is_empty()), "all four stand in the bunker again")
	_ok(w, _to(g, "air_load", {"troop_ids": ids}), "and on board")
	_until(w, 300, "aboard", func(): return g.unit.cargo.size() == 4)
	_ok(w, _fly(g, "pad"), "up to the pad")
	_until(w, 1500, "it stands on the pad", func(): return g.state == "pad")
	_ok(w, _to(g, "air_unload"), "off")
	_until(w, 300, "they stand outside", func(): return ids.all(func(id): return w.entities.has(id)))
	_books_ok()


func test_rebase_to_another_bunker() -> void:
	var w := _air_world()
	var pair := _bunkers(w, 2)
	for x in pair:
		_fit(w, x)
	var c := _craft(w, pair[0], W)
	var to := _floor_id(pair[1], W)
	var order := _to(c, "air_rebase", {"building_id": int(pair[1].id), "floor_id": to})
	check_eq(w.preview_command(order), "Send it up first: it changes its hangar from the air.", "not from below")
	_ok(w, _fly(c, "move", {"target": _spot(w, pair[0], 6)}), "up")
	_until(w, 900, "outside", func(): return c.state == "out")
	check(w.preview_command(order.merged({"floor_id": _floor_id(pair[1], G)}, true)).contains("Wyvern"), "only a floor of its kind")
	_ok(w, order, "a new home")
	_ok(w, _to(c, "air_home"), "home")
	_until(w, 2500, "in the other bunker", func(): return Craft13.below(c) and c.state in ["stowed", "service"])
	check_eq([int(c.bunker), int(c.floor)], [int(pair[1].id), to], "that is its hangar now")
	check_eq([AirWing13.crafts_of(w, _floor_id(pair[0], W)).size(), AirWing13.crafts_of(w, to).size()], [0, 1], "counted there")
	while AirWing13.free_place(w, _fac(w, pair[0], W)) >= 0:
		_craft(w, pair[0], W)
	_ok(w, _fly(c, "move", {"target": _spot(w, pair[1], 6)}), "up again")
	_until(w, 1500, "outside", func(): return c.state == "out")
	check_eq(w.preview_command(_to(c, "air_rebase", {"building_id": int(pair[0].id), "floor_id": _floor_id(pair[0], W)})), "That hangar is full.", "its old place is taken")
	_books_ok()


func test_turn_round_order() -> void:
	var w := _air_world()
	var e := _full(w)
	var c := _craft(w, e, W)
	check_eq(w.preview_command(_to(c, "air_turn", {"turn": "paint"})), "This order is not valid.", "no such work")
	c.unit.hp = float(c.unit.max_hp) - 20.0
	_ok(w, _to(c, "air_turn", {"turn": "repair"}), "repair")
	_go(w, 1)
	check(c.has("repair"), "a scratch that would not send it there by itself")
	_until(w, 900, "whole again", func(): return c.unit.hp == c.unit.max_hp and c.state == "stowed")
	var t := _target(w, _spot(w, e, 12))
	t.hp = 100000.0
	t.max_hp = 100000.0
	var ways := {}
	for turn in ["pit", "service"]:
		_ok(w, _to(c, "air_turn", {"turn": turn}), turn)
		_ok(w, _fly(c, "strike", {"target_id": int(t.id)}), "strike")
		_until(w, 1500, "out", func(): return c.state == "out")
		_until(w, 4000, "in with its work undone", func(): return c.state == "sink")
		var seen := {}
		for i in 900:
			_go(w, 1)
			seen[c.state] = true
			if c.state in ["launch", "service"]:
				break
		ways[turn] = seen.has("tow")
		_ok(w, _to(c, "air_home"), "stay") if c.state == "launch" else null
		_until(w, 2500, "at rest", func(): return c.state == "stowed" and Craft13.full(c) or c.state == "out")
		if c.state == "out":
			_ok(w, _to(c, "air_home"), "home")
			_until(w, 2500, "at rest below", func(): return Craft13.below(c) and c.state == "stowed")
		c.go = false
		c.mission = {}
	check_eq(ways, {"pit": false, "service": true}, "a pit stop on the deck, or down into the hangar")


func test_keep_a_number() -> void:
	var w := _air_world()
	var e := _full(w)
	var f := _fac(w, e, W)
	check(w.preview_command(_fl(e, W, "air_keep", {"keep": 99})).begins_with("Its hangar holds"), "no more than fit")
	_craft(w, e, W)
	_ok(w, _fl(e, W, "air_keep", {"keep": 3}), "keep three")
	_go(w, 60)
	check_eq(AirWing13._count(w, f), 3, "two are ordered by itself")
	_until(w, 9000, "built", func(): return AirWing13.crafts_of(w, int(f.id)).size() == 3)
	_go(w, 200)
	check_eq(AirWing13._count(w, f), 3, "and no more")
	Craft13.lose(w, AirWing13.crafts_of(w, int(f.id))[0], "test", 1)
	_go(w, 60)
	check_eq(AirWing13._count(w, f), 3, "a lost one is replaced")


func test_readiness_switched_off() -> void:
	var w := _air_world()
	var e := _full(w)
	var c := _craft(w, e, W)
	_ok(w, _fl(e, W, "air_auto", {"on": false}), "off")
	check_eq(w.preview_command(_fl(e, W, "air_auto", {"on": false})), "This order already stands.", "once")
	var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, _spot(w, e, 6))]
	foe.stance = "hold"
	foe.hp = 100000.0
	_go(w, 300)
	check_eq([c.level, c.state], ["stowed", "stowed"], "it stays in its place")
	_ok(w, _fl(e, W, "air_auto", {"on": true}), "on")
	_until(w, 400, "now it comes up", func(): return c.state == "deck")


func test_an_enemy_interceptor_hunts_a_gryphon() -> void:
	var w := _air_world()
	var e := _full(w)
	var g := _craft(w, e, G)
	_ok(w, _fly(g, "move", {"target": _spot(w, e, 14)}), "out")
	_until(w, 1500, "it hovers there", func(): return g.state == "out" and w.entities[int(g.id)].pos.distance_to(_spot(w, e, 14)) < 1.0)
	var at: Vector2 = w.entities[int(g.id)].pos
	var foe: Dictionary = w.entities[w.spawn_unit("a_interceptor", 1, at + Vector2(9, 0))]
	_until(w, 100, "it picks our Gryphon", func(): return _seen("AirEngage") > 0)
	check_eq(int(foe.target), int(g.id), "the Gryphon")
	_ok(w, _fly(g, "move", {"target": at + Vector2(-12, 6)}), "it flees")
	var had := int(g.am.flares)
	var shots := 0
	var near := 99.0
	for i in 500:
		_go(w, 1)
		shots += evs.filter(func(x): return x.type == "ShotFired" and int(x.shooter) == int(foe.id) and int(x.target) == int(g.id)).size()
		if not w.entities.has(int(g.id)) or not w.entities.has(int(foe.id)):
			break
		if i > 100:
			near = minf(near, float(foe.pos.distance_to(w.entities[int(g.id)].pos)))
	check(near < 9.0, "it stays behind it (%.1f tiles)" % near)
	check(shots > 0, "and fires (%d)" % shots)
	check(not w.entities.has(int(g.id)) or int(g.am.flares) < had or float(w.entities[int(g.id)].hp) < float(w.entities[int(g.id)].max_hp), "it cost flares or armour")
	_books_ok()
