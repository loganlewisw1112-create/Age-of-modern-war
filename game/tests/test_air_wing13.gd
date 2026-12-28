extends "res://tests/wing13_base.gd"
## G13 slice 5 AIR-03 and AIR-04: whole round trips of the Wyvern and the Gryphon, launches side by side, weapons, loads. Homecoming, hangars, unlocks and saves:
## test_air_wing13b.gd.


func test_wyvern_round_trip_and_again() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var t := _target(w, _spot(w, e, 22))
	if not _ok(w, _fly(c, "strike", {"target_id": int(t.id)}), "strike"):
		return
	var log := _track_states(w, c, 4000, func(): return c.state == "deck" and w.tick > 600 and not c.am.values().any(func(n): return n == 0) and bool(c.go))
	print("WING13_TRACE wyvern ", log)
	check(float(t.hp) < 4000.0, "its missiles hit (%.0f left)" % float(t.hp))
	check(log.filter(func(x): return x[1].ends_with("run")).size() <= 6, "a handful of cannon passes empties it")
	check(log.any(func(x): return x[1].ends_with("station")), "nobody guards a fixed target: it hovers at stand-off range")
	_until(w, 3000, "it goes again until the target is gone", func(): return c.state == "out" and c.act == "mission")
	t.hp = 1.0
	_until(w, 4000, "home, serviced and stowed", func(): return c.state == "stowed" and Craft13.full(c))
	check(not w.entities.has(int(t.id)), "the target is destroyed")
	_books_ok()


func test_gryphon_drops_a_squad() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var ids := _squad(w, e, 8)
	var at := _spot(w, e, 18)
	check_eq(w.preview_command(_fly(c, "drop", {"target": at})), "It has nobody aboard.", "an empty drop")
	if not _ok(w, _to(c, "air_load", {"troop_ids": ids}), "load") or not _ok(w, _fly(c, "drop", {"target": at}), "drop"):
		return
	check_eq((c.unit.cargo as Array).size(), 8, "eight aboard")
	var log := _track_states(w, c, 6000, func(): return c.state == "stowed" and w.tick > 900)
	print("WING13_TRACE gryphon ", log)
	check(log.any(func(x): return x[1].ends_with("jump")), "troops alone jump from the hover")
	check(ids.all(func(id): return w.entities.has(id) and Vector2(w.entities[id].pos).distance_to(at) < 6.0), "all eight stand at the landing zone")
	check_eq(String(c.state), "stowed", "and it is in its hangar again")
	check(not log.any(func(x): return x[1].begins_with("repair")), "a whole aircraft does not go to the repair bay")
	_books_ok()


func test_strafes_where_anti_air_reaches() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var at := _spot(w, e, 22)
	var t := _target(w, at, "generator", 9000.0)
	var gun: int = w.spawn_unit("ifv", 1, at + Vector2(0, -4))
	w.run_ticks(2)
	check(AirWing13.aa_covers(w, 0, t.pos), "its autocannon reaches aircraft over the target")
	_ok(w, _fly(c, "strike", {"target_id": int(t.id)}), "strike")
	var log := _track_states(w, c, 2500, func(): return c.state == "out" and String(c.leg) == "past")
	check(log.any(func(x): return x[1].ends_with("run")), "it comes in on a strafing run and overshoots")
	check(int(c.am.cannon) < 180, "with its cannon (%d rounds left)" % int(c.am.cannon))
	w.destroy(gun, "test", 0)
	_books_ok()


func test_two_wyverns_and_a_gryphon_at_once() -> void:
	var w := _air_world()
	var e := _base(w)
	var a := _craft(w, e, W)
	var b := _craft(w, e, W)
	var g := _craft(w, e, G)
	for c in [a, b, g]:
		_ok(w, _to(c, "air_ready", {"level": "ready"}), "ready")
	_until(w, 1500, "all three stand on their decks", func(): return [a, b, g].all(func(c): return c.state == "deck" and bool(c.armed)))
	var at := _spot(w, e, 10)
	w.submit({"type": "air_mission", "issuer": 0, "craft_ids": [int(a.id), int(b.id), int(g.id)], "kind": "move", "target": at})
	var out := {}
	var near := INF
	for i in 2500:
		_go(w, 1)
		for c in [a, b, g]:
			if c.state == "out" and not out.has(int(c.id)):
				out[int(c.id)] = w.tick
		var inside := [a, b, g].filter(func(c): return c.state == "launch" and c.has("moved"))
		for x in inside:
			for y in inside:
				if x != y and Craft13.depth(w, x) < 3.9 and Craft13.depth(w, y) < 3.9:
					near = minf(near, absf(Craft13.depth(w, x) - Craft13.depth(w, y)))
		if out.size() == 3:
			break
	check_eq(out.size(), 3, "all three are out")
	check_eq(absi(int(out.get(int(a.id), 0)) - int(out.get(int(b.id), 0))), 40, "the second Wyvern leaves a few seconds behind the first")
	check(near >= 1.0, "never less than a floor between two in the tube (%.2f)" % near)
	_books_ok()


func test_gryphon_vehicle_setup_touches_down() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var ids := _squad(w, e, 12)
	var truck := _park(w, e, "logistics_truck", 0)
	var tank := _park(w, e, "mbt", 0)
	var load := func(v: Dictionary): return _to(c, "air_load", {"vehicle_id": int(v.id)})
	check_eq(w.preview_command(load.call(truck)), "None of these can board it.", "set up for troops it takes no vehicle")
	_ok(w, _to(c, "air_setup", {"setup": "vehicle"}), "changed over")
	check_eq(int(c.hold), 399, "20 seconds in the bay")
	check_eq(w.preview_command(load.call(tank)), "None of these can board it.", "a tank is no light vehicle")
	check(not AirWing13.Lift13.light("ifv"), "nor is an infantry fighting vehicle, for all its light armour")
	var truck_def := Content.unit("logistics_truck")
	truck_def.armor = "medium"
	check(not AirWing13.Lift13.light("logistics_truck"), "nor anything with more than light armour")
	truck_def.armor = "light"
	_ok(w, load.call(truck), "the truck")
	_ok(w, _to(c, "air_load", {"troop_ids": ids}), "and troops")
	check_eq((c.unit.cargo as Array).size(), 9, "eight troops and the truck")
	var at := _spot(w, e, 18)
	check(w.preview_command(_fly(c, "drop", {"target": at, "mode": "jump"})).contains("cannot jump"), "a truck does not jump")
	_ok(w, _fly(c, "drop", {"target": at}), "drop")
	var log := _track_states(w, c, 4000, func(): return c.state == "out" and String(c.leg) == "up")
	check(log.any(func(x): return x[1].ends_with("down")), "it touches down")
	check(w.entities.has(int(truck.id)) and Vector2(w.entities[int(truck.id)].pos).distance_to(at) < 9.0, "the truck drives off there")
	_books_ok()


func test_gryphon_extracts() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var at := _spot(w, e, 16)
	var ids: Array = []
	for i in 6:
		ids.append(w.spawn_unit("rifleman", 0, at + Vector2(i % 3, i / 3)))
	w.run_ticks(2)
	_ok(w, _fly(c, "extract", {"target": at, "unit_ids": ids}), "extract")
	_until(w, 5000, "all six are aboard and it is up", func(): return String(c.leg) == "up" and (Craft13.unit_of(w, c).get("cargo", []) as Array).size() == 6)
	_until(w, 4000, "home", func(): return c.state == "stowed")
	var inside: Array = Understrike.bunked_infantry(e).map(func(u): return int(u.id))
	check(ids.all(func(id): return inside.has(id)), "the six are in the bunker's reserve")
	_books_ok()


func test_launchers_and_defences() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var at := _spot(w, e, 14)
	_ok(w, _fly(c, "move", {"target": at}), "move")
	_until(w, 2500, "it holds there", func(): return String(c.leg) == "hold" and Vector2(w.entities[int(c.id)].pos).distance_to(at) < 1.0)
	var heli: int = w.spawn_unit("a_vtol_dropship", 1, at + Vector2(6, 0))
	_until(w, 200, "the launchers pop out at an enemy aircraft by themselves", func(): return int(c.am.launchers) < 8)
	w.destroy(heli, "test", 0)
	_go(w, 60)
	c.am.launchers = 8
	var t: Dictionary = w.entities[w.spawn_building("generator", 1, w.cell_of(at + Vector2(-5, 0)), true)]
	w.run_ticks(12)
	_ok(w, _to(c, "air_fire", {"target_id": int(t.id), "missile": "frag"}), "a salvo at the ground")
	_go(w, 100)
	check_eq(int(c.am.launchers), 4, "four missiles")
	check(not Craft13.unit_of(w, c).wing13.pop, "and the box folds away")
	var u: Dictionary = w.entities[int(c.id)]
	var src: Dictionary = {"id": 1, "pos": at, "owner": 1}
	var missile := {"guided": true, "aa": true, "cls": "at", "range": 9.0}
	var had := int(c.am.flares)
	check(not AirWing13.shot_blocked(w, src, {"guided": false, "aa": true, "cls": "autocannon"}, u), "guns are not fooled")
	check(AirWing13.shot_blocked(w, src, missile, u), "flares take the first missile")
	check_eq(int(c.am.flares), had - 1, "one flare less")
	check(AirWing13.shot_blocked(w, src, missile, u), "the jammer takes the second")
	check(not AirWing13.shot_blocked(w, src, missile, u), "the third gets through")
	_books_ok()
