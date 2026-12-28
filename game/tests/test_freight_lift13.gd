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


## They come out where the raised deck shows them, nose to the back of the hatch, and drive off it; nothing jumps to the ring.
func test_they_drive_off_the_deck() -> void:
	var w := _world()
	var e := _setup(w)
	var at := Lift13.hatch_cell(w, e)
	check(at != Vector2i(-1, -1), "there is ground for the hatch")
	var ids := _riding(w, e)
	_run(w, 1500, func(): return String(_lift(w, e).state) == "idle")
	for i in 2:
		var unit: Dictionary = w.entities[ids[i]]
		var place := Vector2(at) + Vector2(1.5 + [0.0, -0.95][i], 1.6)
		check((unit.pos as Vector2).distance_to(place) < 0.15 and absf(float(unit.facing) + PI / 2.0) < 0.01, "%d on the deck: %s for %s, facing %.2f" % [i, unit.pos, place, unit.facing])
	var before := ids.map(func(id): return w.entities[id].pos)
	var most := 0.0
	for i in 200:
		w.step()
		for k in 2:
			most = maxf(most, (w.entities[ids[k]].pos as Vector2).distance_to(before[k]))
			before[k] = w.entities[ids[k]].pos
	check(most < 0.4, "no step longer than a drive: %.2f" % most)
	for id in ids:
		var c: Vector2i = w.cell_of(w.entities[id].pos)
		check(not Rect2i(at, Vector2i(3, 3)).has_point(c), "%d has left the hatch: %s" % [id, c])
	check(not _lift(w, e).has("off"), "nothing left to do for the lift")
	_books_ok()


## The player's order given on the deck stands.
func test_an_order_on_the_deck_stands() -> void:
	var w := _world()
	var e := _setup(w)
	var ids := _riding(w, e)
	_run(w, 1500, func(): return String(_lift(w, e).state) == "idle")
	var to := Vector2(w.entities[ids[0]].pos) + Vector2(0.0, 12.0)
	do_cmd(w, 0, {"type": "move", "unit_ids": [ids[0]], "target": to})
	w.destroy(int(ids[1]), "killed", 1)
	_run(w, 300)
	check((w.entities[ids[0]].pos as Vector2).distance_to(to) < 1.5, "it went where it was sent: %s for %s" % [w.entities[ids[0]].pos, to])


func test_a_blocked_hatch_is_not_driven_into() -> void:
	var w := _world()
	var e := _setup(w)
	var at := Lift13.hatch_cell(w, e)
	var ids := _riding(w, e)
	var block := w.spawn_unit("mbt", 0, Vector2(at) + Vector2(1.5, 1.6))
	check_eq(Lift13.deck_places(w, e, 2), [], "something stands on the deck's place")
	_run(w, 1500, func(): return String(_lift(w, e).state) == "idle")
	check(ids.all(func(id): return w.entities.has(id) and (w.entities[id].pos as Vector2).distance_to(w.entities[block].pos) >= 0.9), "they come out beside it")
	for id in ids + [block]:
		w.entities.erase(int(id))   # not destroyed: a crew would climb out
	w.cache.erase("sim_index")
	check_eq(Lift13.deck_places(w, e, 3).size(), 3, "free again: hatch %s, units near %s" % [Lift13.hatch_cell(w, e), w.entities.values().filter(func(u): return u.kind == "unit" and (u.pos as Vector2).distance_to(Vector2(at)) < 4.0).map(func(u): return [u.id, u.def, u.pos])])
	_books_ok()


func test_without_ground_for_a_hatch_they_come_out_at_the_ring() -> void:
	var w := _world()
	var e := _setup(w)
	for c in SimWorld.Construction.ring_cells(e.cell, int(e.size), 2):
		if not Rect2i(e.cell - Vector2i.ONE, Vector2i.ONE * (int(e.size) + 2)).has_point(c):
			w.map.terrain[c.y * int(w.map.w) + c.x] = Terrain.RIDGE
	SimWorld.Movement.rebuild_nav(w)
	check_eq([Lift13.hatch_cell(w, e), Lift13.deck_places(w, e, 1)], [Vector2i(-1, -1), []], "one free tile round the entrance: no hatch")
	var ids := _riding(w, e)
	_run(w, 1500, func(): return String(_lift(w, e).state) == "idle")
	check(ids.all(func(id): return w.entities.has(id) and SimWorld.Construction.ring_cells(e.cell, int(e.size), 1).has(w.cell_of(w.entities[id].pos))), "both on the ring, as before")
	_books_ok()


## G3: a ground drone without a control link would stand where it is: refused with the reason. In range of a command vehicle it rides down and up again.
func test_a_drone_without_a_link_is_refused() -> void:
	for def in ["a_ugv_l_picket", "a_ugv_h_breaker"]:
		var w := _world({"strike13": true})
		w.factions[0].power_prod = 5000
		var e := _setup(w)
		var drone := int(_surface(w, e, def, 1)[0])
		_run(w, 30)
		var down := _down(w, e, [drone])
		check(not SimWorld.Ugv13.linked(w, w.entities[drone].ugv13), "fixture: no link")
		check(w.preview_command(down).contains("has no control link: it does not drive onto the lift."), "%s: %s" % [def, w.preview_command(down)])
		w.spawn_unit("a_command_vehicle", 0, Vector2(w.entities[drone].pos) + Vector2(1.5, 1.5))
		_run(w, 30)
		if not _ok(w, down, "%s with a link" % def):
			continue
		_run(w, 2500, func(): return String(_lift(w, e).state) == "idle")
		check_eq(_on_floor(e, drone), 1, "it rode down")
		_ok(w, _cmd("rail13_lift", e, {"vehicle_ids": [drone], "to": "surface"}), "and up")
		_run(w, 2500, func(): return String(_lift(w, e).state) == "idle")
		check(w.entities.has(drone), "on the map again")
		_books_ok()
