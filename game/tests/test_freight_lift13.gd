extends "res://tests/rail13_base.gd"
## G13 slice 4 LOG-04: the freight lift: several vehicles board, travel and leave; whatever disturbs it, none teleports or is lost.


func _setup(w: SimWorld, floor := 1) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0]
	_station(w, e, floor)
	return e


func _lift(w: SimWorld, e: Dictionary) -> Dictionary:
	return w.sys_state.rail13.lifts[int(e.id)]


func _up(e: Dictionary, units: Array) -> Dictionary:
	return _cmd("rail13_lift", e, {"vehicle_ids": units.map(func(u): return int(u.id)), "to": "surface"})


func _down(w: SimWorld, e: Dictionary, ids: Array) -> Dictionary:
	return _cmd("rail13_lift", e, {"vehicle_ids": ids, "to": int(w.sys_state.rail13.stations[int(e.id)].floor_id)})


func _surface(w: SimWorld, e: Dictionary, def: String, n: int) -> Array:
	var out: Array = []
	var points := Understrike._lift_positions(w, e, true)
	for i in n:
		var p: Vector2 = points[i * 3]
		out.append(w.spawn_unit(def, 0, p + (p - Vector2(e.pos)).normalized() * 2.0))
	return out


func test_two_up_and_down_again() -> void:
	var w := _world()
	var e := _setup(w)
	var tanks := [_park(w, e, "mbt", 1), _park(w, e, "ifv", 1)]
	var ids := tanks.map(func(u): return int(u.id))
	if not _ok(w, _up(e, tanks), "two up"):
		return
	check_eq(w.preview_command(_up(e, tanks)), "The freight lift is in use.", "busy")
	var evs := _run(w, 2500, func(): return String(_lift(w, e).state) == "idle")
	check_eq(_count(evs, "Rail13LiftArrived"), 1, "one arrival")
	check(ids.all(func(i): return w.entities.has(i)), "both stand on the map")
	_run(w, 100)
	_ok(w, _down(w, e, ids), "and down again")
	_run(w, 3000, func(): return String(_lift(w, e).state) == "idle")
	check(ids.all(func(i): return _on_floor(e, i) == 1 and not w.entities.has(i)), "both on B2: %s" % [ids.map(func(i): return _on_floor(e, i))])
	_books_ok()


func test_refusals() -> void:
	var w := _world()
	var e := _setup(w)
	var tank := _park(w, e, "mbt", 0)
	check_eq(w.preview_command(_up(e, [tank])), "Park the vehicles on B2 of Bunker 1, the station's floor.", "wrong floor")
	check_eq(w.preview_command(_cmd("rail13_lift", e, {"vehicle_ids": [1, 2, 3, 4], "to": "surface"})), "The freight lift takes 3 vehicles at a time.", "four")
	check(w.preview_command(_cmd("rail13_lift", e, {"vehicle_ids": [int(tank.id)], "to": int(e.understrike_floors[2].id)})).begins_with("The freight lift runs between"), "no stop there")
	for junk in [null, "x", [], [{}], 7]:
		check(w.preview_command(_cmd("rail13_lift", e, {"vehicle_ids": junk, "to": "surface"})) != "", "junk refused: %s" % [junk])
	check(w.preview_command(_cmd("rail13_lift", e, {"vehicle_ids": [int(tank.id)], "to": null})) != "", "no goal")
	var wide := _park(w, e, "a_mb_leviathan", 1)
	if not wide.is_empty():
		check(w.preview_command(_up(e, [wide])).ends_with("is too big for the freight lift."), "a borer: %s" % w.preview_command(_up(e, [wide])))


func test_bays_below_limit_the_ride_down() -> void:
	var w := _world()
	var e := _setup(w)
	var ids := _surface(w, e, "mbt", 3)
	check_eq(w.preview_command(_down(w, e, ids)), "B2 of Bunker 1 has too few free vehicle bays.", "two bays below, three tanks")
	_ok(w, _down(w, e, ids.slice(0, 2)), "two go down")
	check_eq(Floor11.reserved_bays(e.understrike_floors[1]), 2, "their bays are held")
	_run(w, 3000, func(): return String(_lift(w, e).state) == "idle")
	_run(w, 300)
	_ok(w, _up(e, e.understrike_floors[1].vehicles), "both up again")
	_run(w, 3000, func(): return String(_lift(w, e).state) == "idle")
	check(ids.all(func(i): return w.entities.has(i)), "all three on the map")
	_books_ok()


func _riding(w: SimWorld, e: Dictionary) -> Array:
	var tanks := [_park(w, e, "mbt", 1), _park(w, e, "ifv", 1)]
	_ok(w, _up(e, tanks), "two up")
	var lift := _lift(w, e)
	_run(w, 1500, func(): return String(lift.state) == "moving" and int(lift.pos) < 300)
	check_eq(lift.units.size(), 2, "both aboard, half way")
	return tanks.map(func(u): return int(u.id))


func test_jammed_mid_trip_goes_on() -> void:
	var w := _world()
	var e := _setup(w)
	var ids := _riding(w, e)
	var lift := _lift(w, e)
	Lift13.jam(w, int(e.id), 100)
	var pos := int(lift.pos)
	_run(w, 50)
	check_eq(int(lift.pos), pos, "the brakes hold it")
	check_eq(String(lift.reason), "Crews are freeing the freight lift.", "and it says why")
	_run(w, 400, func(): return String(lift.state) == "idle")
	check(ids.all(func(i): return w.entities.has(i)), "both arrive")
	_books_ok()


func test_no_power_mid_trip_creeps_to_the_door() -> void:
	var w := _world()
	var e := _setup(w)
	var ids := _riding(w, e)
	var lift := _lift(w, e)
	e.understrike_floors[1].room.type = "barracks"
	w.factions[0].power_prod = 0
	if not check(not Understrike.bunker_has_power(w, e), "the power is out"):
		return
	var pos := int(lift.pos)
	var dark := func():
		w.factions[0].power_prod = 0
		return String(lift.state) == "idle"
	_run(w, 30, dark)
	check_eq(int(lift.pos), pos, "the brakes hold")
	_run(w, 100, dark)
	check(String(lift.reason).begins_with("No power: crews wind"), "then crews wind it: %s" % lift.reason)
	_run(w, 1000, dark)
	check(ids.all(func(i): return w.entities.has(i)), "wound to the surface: both out")
	_books_ok()


func test_both_doors_shut_then_open() -> void:
	var w := _world()
	var e := _setup(w)
	var hq: Array = _surface(w, e, "ifv", 1)
	_ok(w, _down(w, e, hq), "one down")
	var lift := _lift(w, e)
	_run(w, 1500, func(): return String(lift.state) == "moving")
	e.understrike_floors[1].lockdown = true
	_run(w, 800, func(): return String(lift.state) == "idle")
	check(w.entities.has(int(hq[0])), "it came back up and out: the floor was locked down")
	_books_ok()


func test_captured_mid_trip_and_destroyed() -> void:
	var w := _world()
	var e := _setup(w)
	var ids := _riding(w, e)
	e.owner = 1
	_run(w, 400, func(): return String(_lift(w, e).state) == "idle")
	check(ids.all(func(i): return w.entities.has(i) and int(w.entities[i].owner) == 0), "its owner's vehicles get out at the top")
	_books_ok()
	var w2 := _world()
	var e2 := _setup(w2)
	var ids2 := _riding(w2, e2)
	w2.destroy(int(e2.id), "test")
	var evs: Array = w2.events.duplicate()
	evs.append_array(_run(w2, 5))
	check(ids2.all(func(i): return not w2.entities.has(i)), "destroyed with the bunker")
	check_eq(_count(evs, "Rail13LiftLost"), 1, "said once")
	_books_ok()


func test_a_vehicle_ordered_away_is_left_behind() -> void:
	var w := _world()
	var e := _setup(w)
	var tanks := [_park(w, e, "mbt", 1), _park(w, e, "ifv", 1)]
	_ok(w, _up(e, tanks), "two up")
	tanks[1].erase("uorder")
	_run(w, 2500, func(): return String(_lift(w, e).state) == "idle")
	check(w.entities.has(int(tanks[0].id)), "the first is up")
	check_eq(_on_floor(e, int(tanks[1].id)), 1, "the second stayed")
	_books_ok()
