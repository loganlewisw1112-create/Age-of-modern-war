extends "res://tests/rail13_base.gd"
## G13 slice 4 FLR-04 (U3-38): the full Security + command floor: floor 1 only, eight guards, the blast lock, the reaction force and the three standing
## orders for the whole bunker; losing the floor ends them and leaves the single floors' own settings.

const Command13 = preload("res://sim/systems/command13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Garrison = preload("res://sim/systems/garrison.gd")


## A bunker of `n` floors whose first is the full post.
func _post(w: SimWorld, n := 3) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0]
	while e.understrike_floors.size() < n:
		_dig(w, e)
	e.understrike_infantry = []   # the practice setup's own squad
	Command13.build_now(w, e)
	return e


func _dig(w: SimWorld, e: Dictionary) -> void:
	var depth: int = e.understrike_floors.size() + 1
	e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))


func _squad(w: SimWorld, e: Dictionary, n: int, floor := 0, squad := -1) -> Array:
	var ids: Array = []
	for i in n:
		var id := w.spawn_unit("rifleman", 0, e.pos)
		w.entities[id].squad = squad
		ids.append(id)
	Understrike.quarter_squad(w, e, ids)
	for id in ids:
		Floor11.find_unit(e, id).understrike_floor_id = int(e.understrike_floors[floor].id)
	return ids


func _raid(w: SimWorld, floor: Dictionary, strength := 3) -> void:
	floor.raid = {"owner": 1, "strength": strength, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick}


func _stand(w: SimWorld, e: Dictionary, order: String, on := true) -> void:
	_ok(w, _cmd("command13_set", e, {"order": order, "on": on}), "%s %s" % [order, "on" if on else "off"])


func _join(w: SimWorld, e: Dictionary, ids: Array, on := true) -> void:
	_ok(w, _cmd("command13_force", e, {"bunker_unit_ids": ids, "on": on}), "force")


func _card(w: SimWorld, e: Dictionary) -> Dictionary:
	return Command13.page(w, int(e.id))


func _home(w: SimWorld, e: Dictionary) -> bool:
	return (w.sys_state.command13[int(e.id)].out as Array).is_empty()


func _all_on(e: Dictionary, ids: Array, index: int) -> bool:
	return ids.all(func(id): return _on_floor(e, int(id)) == index)


# ---------------------------------------------------------------- the floor
func test_built_only_on_floor_one_through_the_upgrade() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e)
	for i in 3:
		e.understrike_floors[i].room = {"id": w._new_id(), "type": "security", "remaining_ticks": 0}
	e.understrike_floors[3].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	var up := func(i): return _cmd("network13_upgrade_floor", e, {"floor_id": int(e.understrike_floors[i].id)})
	check_eq(w.preview_command(up.call(1)), "Security + command only fits on floor 1.", "below floor 1 it is refused")
	check_eq(w.preview_command(_cmd("command13_set", e, {"order": "auto", "on": true})), Command13.NO_POST, "no post yet")
	_ok(w, up.call(0), "upgrade floor 1")
	_run(w, 1700, func(): return e.understrike_floors[0].room.has("full13"))
	check(e.understrike_floors[0].room.has("full13") and not _card(w, e).is_empty(), "the finished floor is a command post")
	check_eq(Garrison.cap_of(e), 8, "eight guard positions")
	_books_ok()
	var off := _world({"rail13": false})
	var o: Dictionary = _bunkers(off, 1)[0]
	o.understrike_floors[0].room = {"id": off._new_id(), "type": "security", "remaining_ticks": 0}
	check_eq(off.preview_command(_cmd("network13_upgrade_floor", o, {"floor_id": int(o.understrike_floors[0].id)})), "Choose a floor with a small Storage or Workshop.",
		"without the slice 4 rule Security stays small")
	check_eq(Garrison.cap_of(o), 4, "with four guards")


## Every open tile of the full floor and of the hub is reached from the stairs; vehicles drive from the lift to the bays and to the station's door.
func test_open_tiles_are_reached() -> void:
	for type in ["security", "hub"]:
		var floor := {"id": 1, "room": {"type": type, "full13": type, "remaining_ticks": 0}}
		var stairs := Vector2i(Floor11.STAIR_LANDING)
		var seen := {stairs: true}
		var todo: Array = [stairs]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + d
				if n.x >= 0 and n.y >= 0 and n.x < 20 and n.y < 14 and not seen.has(n) and Floor11.walkable(floor, n):
					seen[n] = true
					todo.append(n)
		var cut: Array = []
		for y in 14:
			for x in 20:
				if Floor11.walkable(floor, Vector2i(x, y)) and not seen.has(Vector2i(x, y)):
					cut.append(Vector2i(x, y))
		check_eq(cut, [], "%s: no open tile is cut off" % type)
		var land := Floor11.lift_at(floor)
		for spot in [land, Floor11.STAIR_LANDING, Floor11.RAID_ENTRY]:
			check(seen.has(Vector2i(spot)), "%s: %s is open and reached" % [type, spot])
		for spot in [Vector2(0.5, 6.5)] + Floor11.bay_points(floor):   # x 0, y 6: before the station's door
			var path := Floor11.find_path(floor, land, spot, true)
			check(not path.is_empty() and (path[-1] as Vector2).distance_to(spot) < 0.75, "%s: a vehicle drives from the lift to %s" % [type, spot])
	var hub := FloorTypes13.blocked_cells("hub")
	for c in [Vector2i(7, 0), Vector2i(15, 4), Vector2i(19, 4), Vector2i(0, 12), Vector2i(5, 13), Vector2i(4, 11), Vector2i(5, 11), Vector2i(6, 6), Vector2i(16, 2)]:
		check(hub.has(c), "hub: %s is closed" % c)
	for c in [Vector2i(5, 0), Vector2i(6, 4), Vector2i(7, 5), Vector2i(19, 5), Vector2i(3, 11), Vector2i(3, 10)]:
		check(not hub.has(c), "hub: %s is open" % c)


func test_places_of_the_force_stand_on_open_floor() -> void:
	var post := {"id": 1, "room": {"type": "security", "full13": "security", "remaining_ticks": 0}}
	for k in 10:
		for fight in [false, true]:
			check(Floor11.walkable(post, Vector2i(Command13._place(post, k, fight))), "post place %d %s" % [k, fight])
			for type in ["storage", "workshop", "barracks", "power", "air"]:
				check(Floor11.walkable({"id": 2, "room": {"type": type, "remaining_ticks": 0}}, Vector2i(Command13._place({"id": 2}, k, fight))), "%s place %d %s" % [type, k, fight])


func test_eight_guards_and_the_aid_post() -> void:
	var w := _world()
	var e := _post(w)
	_squad(w, e, 9)
	_ok(w, _cmd("understrike_assign_guards", e), "assign")
	check_eq(Garrison.occupants(w, int(e.id)).size(), 8, "eight guards stand")
	check_eq(w.preview_command(_cmd("understrike_assign_guards", e)), "All eight guard positions are staffed.", "and no ninth")
	var card := _card(w, e)
	check_eq([card.guards, card.guard_max, card.posts.map(func(p): return p.guards)], [8, 8, [2, 2, 2, 2]], "two at each of the four posts")
	var guard: Dictionary = w.entities[int(Garrison.occupants(w, int(e.id))[0])]
	guard.hp = 40.0
	_run(w, 60)
	check_eq(float(guard.hp), 55.0, "the aid post heals five a second")
	var man: Dictionary = Understrike.bunked_infantry(e)[0]
	man.cn_exp = 3.0
	_run(w, 20)
	check(not man.has("cn_exp"), "the decontamination line cleans a soldier")


# ---------------------------------------------------------------- entrance
## Looks of 20 ticks until raiders hold floor 1 behind shut doors.
func _held_after(full: bool, strength := 6) -> int:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[0]
	floor.room = {"id": w._new_id(), "type": "security", "remaining_ticks": 0}
	if full:
		Command13.build_now(w, e)
	floor.lockdown = true
	_raid(w, floor, strength)
	var evs := _run(w, 1200, func(): return floor.has("occupied_by"))
	if full:
		check_eq(_count(evs, "Command13LockBreached"), 1, "the breach is told once")
	check(floor.has("occupied_by"), "the raiders win in the end (full %s)" % full)
	return w.tick / 20


func test_the_blast_lock_and_the_stronger_entrance() -> void:
	# strength 6, half the gain behind shut doors: small 5 -> 3 a look, 6 looks; full 4 -> 2 a look, 8 for the lock and 8 for the floor
	var small := _held_after(false)
	var full := _held_after(true)
	check(absi(small - 6) <= 1, "a small Security falls after 6 looks: %d" % small)
	check(absi(full - 16) <= 1, "the full floor after 16: %d" % full)


# ---------------------------------------------------------------- standing orders
func test_auto_defends_every_floor_and_writes_no_setting() -> void:
	var w := _world()
	var e := _post(w, 4)
	for i in [1, 2, 3]:
		_squad(w, e, 4, i)
	e.understrike_floors[3].auto_defense = true
	_stand(w, e, "auto")
	for i in [1, 2, 3]:
		_raid(w, e.understrike_floors[i])
	_run(w, 40)
	for i in [1, 2, 3]:
		check(not e.understrike_floors[i].has("raid"), "B%d threw the raiders out" % (i + 1))
		check_eq(bool(e.understrike_floors[i].get("auto_defense", false)), i == 3, "B%d keeps its own setting" % (i + 1))
	_stand(w, e, "auto", false)
	_raid(w, e.understrike_floors[1])
	_run(w, 40)
	check(e.understrike_floors[1].has("raid"), "with the order off B2 waits for its own")
	_books_ok()


func test_lock_down_closes_all_and_restores_what_was() -> void:
	var w := _world()
	var e := _post(w, 4)
	var fl: Array = e.understrike_floors
	_ok(w, _cmd("understrike_lockdown", e, {"floor_id": int(fl[1].id)}), "the player locks B2")
	var st := _station(w, e, 2)
	check_eq(Rail13.station_shut(w, st), "", "the station works")
	_stand(w, e, "lock")
	check(fl.all(func(f): return Floor11.locked(f)), "all four floors shut")
	check(Rail13.station_shut(w, st) != "", "trains hold: %s" % Rail13.station_shut(w, st))
	check_eq(SimWorld.FullFloor13.look_state(fl[0], w, e), "emergency", "the post shows its emergency look")
	_dig(w, e)
	_run(w, 2)
	check(Floor11.locked(fl[4]), "a new floor joins")
	_ok(w, _cmd("understrike_lockdown", e, {"floor_id": int(fl[2].id)}), "the player opens B3")
	_run(w, 30)
	check(not Floor11.locked(fl[2]), "and it stays open")
	_raid(w, fl[3])
	fl[3].raid.opens_at = w.tick + 100000
	_run(w, 2)
	_stand(w, e, "lock", false)
	check_eq(fl.map(func(f): return Floor11.locked(f)), [false, true, false, true, false], "open again, but B2 as the player had it and raided B4")
	fl[3].erase("raid")
	_run(w, 2)
	check(not Floor11.locked(fl[3]), "B4 opens when it is safe")
	_books_ok()


## The force goes to a raided floor by stairs and lift, fights, and comes home.
func test_the_force_goes_fights_and_returns() -> void:
	var w := _world()
	var e := _post(w, 4)
	var fl: Array = e.understrike_floors
	var men := _squad(w, e, 4, 0, 7) + _squad(w, e, 4, 1, 8)
	var car := _park(w, e, "ifv", 0)
	var all := men + [int(car.id)]
	check_eq(w.preview_command(_cmd("command13_set", e, {"order": "send", "on": true})), "Choose the reaction force first.", "no force yet")
	_join(w, e, all)
	_run(w, 900, func(): return _home(w, e))
	check(_all_on(e, men, 0), "both squads stand in the ready room")
	_stand(w, e, "send")
	_raid(w, fl[3], 8)
	fl[3].raid.opens_at = w.tick + 100000
	var evs := _run(w, 25)
	check_eq(_count(evs, "Command13Sent"), 1, "sent once")
	check_eq(_card(w, e).target_name, "B4", "the card names the floor")
	_run(w, 2500, func(): return _all_on(e, all, 3))
	check(_all_on(e, all, 3), "all reach B4: %s" % [_card(w, e).force])
	check(_card(w, e).force.all(func(f): return f.state == "fighting"), "and fight there")
	fl[3].raid.opens_at = 0
	evs = _run(w, 300, func(): return not fl[3].has("raid"))
	check(not fl[3].has("raid"), "the raid is thrown back")
	all = all.filter(func(id): return not Floor11.find_unit(e, int(id)).is_empty())
	evs += _run(w, 3000, func(): return _home(w, e) and w.sys_state.command13[int(e.id)].target < 0)
	check_eq(_count(evs, "Command13Recalled"), 1, "called back once")
	check(_all_on(e, all, 0), "all are home: %s %s" % [_card(w, e).force, _card(w, e).blocked])
	check(_card(w, e).force.all(func(f): return f.state == "ready"), "and ready")
	_books_ok()


## A vehicle alone on a raided floor fights with the guns of two and takes the return fire; one that is no member only stands there, as before.
func test_a_vehicle_of_the_force_fights() -> void:
	for member in [true, false]:
		var w := _world()
		var e := _post(w)
		var floor: Dictionary = e.understrike_floors[1]
		var car := _park(w, e, "ifv", 1)
		var other := _park(w, e, "ifv", 1)
		_raid(w, floor, 5)
		if member:
			_join(w, e, [int(car.id)])
			_stand(w, e, "send")
		var hp := float(car.hp)
		_run(w, 21)
		check_eq(float(car.hp) < hp, member, "return fire falls on it only as a member (%s)" % member)
		check_eq(int(floor.get("raid", {}).get("strength", 0)) < 5, member, "it wears the raiders down only as a member (%s)" % member)
		check_eq(float(other.hp), float(other.max_hp), "a vehicle beside it that is not in the force takes no part (%s)" % member)
		if member:
			car.hp = 1.0
			_raid(w, floor, 8)
			var evs := _run(w, 21)
			check_eq(_count(evs, "Command13VehicleLost"), 1, "it can be lost")
			check_eq(floor.vehicles.map(func(u): return int(u.id)), [int(other.id)], "and is gone")
		_books_ok()


const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")


## The reaction force's one vehicle has left its bay on B1 to fight a raid there, and the raid is over: {e, car, floor, at (where it stands)}.
func _after_the_raid(w: SimWorld, send: bool) -> Dictionary:
	var e := _post(w)
	var floor: Dictionary = e.understrike_floors[0]
	var car := _park(w, e, "ifv", 0)
	_join(w, e, [int(car.id)])
	_run(w, 900, func(): return _home(w, e))
	check(_home(w, e) and _bay_gap(floor, car) < 0.8, "it starts in a bay: %s" % car.ufp)
	if send:
		_stand(w, e, "send")
	_raid(w, floor)
	floor.raid.breach13 = Command13.LOCK_BREACH   # through the blast lock: before that the force stays behind the shut gates
	_run(w, 900, func(): return _bay_gap(floor, car) > 0.9 or not floor.has("raid"))
	_run(w, 25, func(): return not floor.has("raid"))
	if floor.has("raid"):
		check_eq(_card(w, e).force.map(func(f): return f.state), ["fighting"], "send %s: it fights" % send)
		floor.erase("raid")
	check(_bay_gap(floor, car) > 0.8, "send %s: the raid ends with it off its bay, at %s" % [send, car.ufp])
	check_eq(_card(w, e).force.map(func(f): return f.state), ["coming back"], "send %s: not home yet" % send)
	return {"e": e, "car": car, "floor": floor, "at": car.ufp}


func _bay_gap(floor: Dictionary, unit: Dictionary) -> float:
	return FullFloor13.bay_points(floor).reduce(func(best, p): return minf(best, (unit.ufp as Vector2).distance_to(p)), INF)


## It does not stay where the raid ended (seen in the practice match: hidden in the sally port's shut inner gate).
func test_a_vehicle_goes_back_to_a_bay_after_the_raid() -> void:
	for send in [true, false]:
		var w := _world()
		var r := _after_the_raid(w, send)
		_run(w, 900, func(): return _home(w, r.e))
		check(_home(w, r.e) and _bay_gap(r.floor, r.car) < 0.8, "send %s: it stands in a bay: %s, %.2f from one" % [send, r.car.ufp, _bay_gap(r.floor, r.car)])
		check_eq([_card(w, r.e).force[0].state, _card(w, r.e).blocked], ["ready", []], "ready again")
		var at: Vector2 = r.car.ufp
		_run(w, 100)
		check(r.car.ufp == at and not r.car.has("uorder"), "and is left alone there")
	_books_ok()


## With every bay taken it waits and says so; the first bay that is free takes it.
func test_a_vehicle_without_a_free_bay_waits_and_says_so() -> void:
	var w := _world()
	var r := _after_the_raid(w, true)
	var others: Array = []
	for p in FullFloor13.bay_points(r.floor):
		var id := w.spawn_unit("ifv", 0, r.e.pos)
		var other: Dictionary = w.entities[id]
		w.entities.erase(id)
		w.cache.erase("sim_index")
		other.ufp = p
		r.floor.vehicles.append(other)
		others.append(other)
	_run(w, 60)
	check_eq(_card(w, r.e).blocked, ["B1 has no free vehicle bay for %s." % Command13._name(r.car)], "it says why")
	check((r.car.ufp as Vector2).distance_to(r.at) < 0.1 and _card(w, r.e).force[0].state == "coming back", "and waits: %s" % r.car.ufp)
	r.floor.vehicles.erase(others[0])
	_run(w, 900, func(): return _home(w, r.e))
	check(_home(w, r.e) and (r.car.ufp as Vector2).distance_to(FullFloor13.bay_points(r.floor)[0]) < 0.8, "the free one takes it: %s" % r.car.ufp)
	check_eq(_card(w, r.e).blocked, [], "nothing left to say")


## Raiders before the shut gates of B1: `ticks` ticks, or until `done`; neither side wins meanwhile.
func _siege(w: SimWorld, floor: Dictionary, ticks: int, done := Callable()) -> void:
	for i in ticks:
		if not floor.has("raid") or (done.is_valid() and done.call()):
			return
		floor.raid.strength = 8
		floor.raid.breach13 = 0
		floor.raid.pressure = 0
		w.step()


## Behind the shut gates a vehicle of the force stays in its bay and does not shoot; caught in the gateway it goes back (seen in the
## practice match, 2026-12-25: it stood unseen in the shut gate all the raid long). Through the breached lock it fights.
func test_the_shut_gate_keeps_a_vehicle_in_its_bay() -> void:
	for send in [true, false]:
		var w := _world()
		var e := _post(w)
		var floor: Dictionary = e.understrike_floors[0]
		var car := _park(w, e, "ifv", 0)
		_join(w, e, [int(car.id)])
		_run(w, 900, func(): return _home(w, e))
		if send:
			_stand(w, e, "send")
		var shot := func(): return int(car.get("ufire", -1))
		var before: int = shot.call()
		var at: Vector2 = car.ufp
		_raid(w, floor, 8)
		_siege(w, floor, 100)
		check(floor.has("raid") and Floor11.locked(floor), "send %s: the raid shuts the doors" % send)
		check(car.ufp == at and shot.call() == before, "send %s: it stays in its bay: %s, was %s" % [send, car.ufp, at])
		check_eq(_card(w, e).force[0].state, "fighting", "send %s: and counts in the defence" % send)
		floor.erase("lockdown")   # the player's own switch
		_siege(w, floor, 200, func(): return _bay_gap(floor, car) > 1.4)
		check(floor.has("raid") and _bay_gap(floor, car) > 1.4, "send %s: the doors open: it drives out into the gateway: %s" % [send, car.ufp])
		floor.lockdown = true
		_siege(w, floor, 200, func(): return _bay_gap(floor, car) < 0.8 and not car.has("uorder"))
		check(floor.has("raid") and _bay_gap(floor, car) < 0.8, "send %s: they shut on it: back in a bay: %s, %.2f from one" % [send, car.ufp, _bay_gap(floor, car)])
		at = car.ufp
		before = shot.call()
		_siege(w, floor, 60)
		check(floor.has("raid") and car.ufp == at and shot.call() == before, "send %s: and stays: %s, was %s" % [send, car.ufp, at])
		floor.raid.breach13 = Command13.LOCK_BREACH
		_run(w, 100, func(): return shot.call() > before)
		check(shot.call() > before, "send %s: the lock is breached: it fights" % send)
		_books_ok()


func test_force_limits_and_refusals() -> void:
	var w := _world()
	var e := _post(w, 4)
	var a := _squad(w, e, 4, 0, 7)
	var b := _squad(w, e, 3)
	var c := _squad(w, e, 2)
	var cars := [_park(w, e, "ifv", 0), _park(w, e, "mbt", 1), _park(w, e, "ifv", 1)].map(func(u): return int(u.id))
	var dray := _park(w, e, "a_g13_carrier", 3)
	var why := func(ids, on := true): return String(w.preview_command(_cmd("command13_force", e, {"bunker_unit_ids": ids, "on": on})))
	check_eq(why.call(cars), "The reaction force takes two vehicles.", "three vehicles")
	check_eq(why.call(a + b + c), "The reaction force takes two squads.", "a squad and five loose soldiers")
	check(why.call([int(dray.id)]).ends_with("does not fight: it cannot join the reaction force."), "a carrier: %s" % why.call([int(dray.id)]))
	check_eq(why.call([999999]), "Those units are no longer in the bunker.", "a stranger")
	check_eq(why.call([]), "Select units in this bunker.", "nobody")
	check_eq(why.call(["x"]), Command13.NOT_VALID, "not an id")
	_join(w, e, a + cars.slice(0, 2))
	check(why.call([cars[0]]).ends_with("is already in the reaction force."), "twice")
	var first := {"floor_id": int(e.understrike_floors[0].id), "up": true, "vehicle_id": cars[0]}
	_station(w, e, 1)
	var bars := {"the lift": _cmd("understrike_lift", e, first), "the freight lift": _cmd("rail13_lift", e, {"vehicle_ids": [cars[1]], "to": "surface"}),
		"a trip": _cmd("network13_send_vehicle", e, {"vehicle_id": cars[1], "to_bunker": int(e.id)}),
		"the way out": _cmd("understrike_deploy_infantry", e, {"floor_id": int(e.understrike_floors[0].id)})}
	for id in b + c:
		Floor11.find_unit(e, id).understrike_floor_id = int(e.understrike_floors[2].id)
	for what in bars:
		check(String(w.preview_command(bars[what])).ends_with("is in the reaction force: take it off first."), "%s does not take the force: %s" % [what, w.preview_command(bars[what])])
	check_eq(Understrike._available_reserve_guards(e).size(), 5, "its squad is no reserve for the guard posts")
	check(Understrike._squad_for_march(e, int(e.understrike_floors[3].id)).all(func(u): return not u.has("force13")), "nor for a march")
	_join(w, e, [cars[0]], false)
	check(not String(w.preview_command(_cmd("understrike_lift", e, first))).ends_with("take it off first."), "off the force it goes where it is sent")
	check(why.call([cars[0]], false).ends_with("is not in the reaction force."), "and cannot leave twice")


func test_a_closed_way_is_named() -> void:
	var w := _world()
	var e := _post(w, 4)
	var fl: Array = e.understrike_floors
	var men := _squad(w, e, 4, 0, 7)
	var car := _park(w, e, "ifv", 0)
	_join(w, e, men + [int(car.id)])
	_stand(w, e, "send")
	fl[1].blockage = {"cause": "raid"}
	fl[2].occupied_by = 1
	fl[2].occupation_strength = 3
	_run(w, 21)
	var said: Array = _card(w, e).blocked
	check(said.has("The way from B2 to B3 is closed: the stairs have collapsed, and the lift does not stop on B3."), "the stairs: %s" % [said])
	check(said.any(func(t): return String(t).ends_with("cannot reach B3: the lift does not stop on B3.")), "the vehicle: %s" % [said])
	fl[1].erase("blockage")
	car.uorder = {"type": "hold"}
	_run(w, 21)
	said = _card(w, e).blocked
	check(said.size() == 1 and String(said[0]).ends_with("is on Hold."), "the stairs are free, a vehicle on Hold is named: %s" % [said])
	_run(w, 800, func(): return _all_on(e, men, 2))
	check(_all_on(e, men, 2), "the squad fights its way in by the stairs")
	check_eq(_on_floor(e, int(car.id)), 0, "the vehicle on Hold is not moved")
	_books_ok()


## The player's order to a member is carried out first, and it stays there; a raid calls it from where it is.
func test_the_players_order_comes_first() -> void:
	var w := _world()
	var e := _post(w, 4)
	var men := _squad(w, e, 4, 0, 7)
	_join(w, e, men)
	_run(w, 400, func(): return _home(w, e))
	_ok(w, _cmd("understrike_order", e, {"bunker_unit_ids": men, "order": "move", "floor_id": int(e.understrike_floors[1].id), "target_x": 6.0, "target_y": 6.0}), "move to B2")
	_run(w, 600, func(): return _all_on(e, men, 1))
	_run(w, 100)
	check(_all_on(e, men, 1), "they stay where the player put them")
	_stand(w, e, "send")
	_raid(w, e.understrike_floors[2])
	e.understrike_floors[2].raid.opens_at = w.tick + 100000
	_run(w, 600, func(): return _all_on(e, men, 2))
	check(_all_on(e, men, 2), "a raid calls them from there")


func test_a_raid_waits_for_the_players_order_to_end() -> void:
	var w := _world()
	var e := _post(w, 4)
	var men := _squad(w, e, 4, 0, 7)
	_join(w, e, men)
	_run(w, 400, func(): return _home(w, e))
	_stand(w, e, "send")
	_ok(w, _cmd("understrike_order", e, {"bunker_unit_ids": men, "order": "move", "floor_id": int(e.understrike_floors[1].id), "target_x": 6.0, "target_y": 6.0}), "move to B2")
	_raid(w, e.understrike_floors[2])
	e.understrike_floors[2].raid.opens_at = w.tick + 100000
	var taken := {}
	var reached := {}
	for i in 600:
		w.step()
		for id in men:
			var order: Dictionary = Floor11.find_unit(e, int(id)).get("uorder", {})
			if order.is_empty():
				reached[id] = true
			elif order.has("force13") and not reached.has(id):
				taken[id] = true
		if reached.size() == men.size():
			break
	check(taken.is_empty(), "nobody is called off the player's order: %s" % [taken.keys()])
	_run(w, 900, func(): return _all_on(e, men, 2))
	check(_all_on(e, men, 2), "then they go to the raid")


# ---------------------------------------------------------------- losing it
func test_losing_the_floor_ends_all_orders_only() -> void:
	var w := _world()
	var e := _post(w, 4)
	var fl: Array = e.understrike_floors
	var men := _squad(w, e, 4, 0, 7)
	_join(w, e, men)
	for order in Command13.ORDERS:
		_stand(w, e, order)
	fl[1].auto_defense = true
	fl[0].occupied_by = 1
	fl[0].occupation_strength = 8
	var evs := _run(w, 2)
	check_eq(_count(evs, "Command13Lost"), 1, "told once")
	var card := _card(w, e)
	check_eq(Command13.ORDERS.map(func(o): return card.orders[o].on), [false, false, false], "all three orders are gone")
	check(fl.slice(1).all(func(f): return not Floor11.locked(f)), "the doors it had shut open")
	check(bool(fl[1].auto_defense), "B2 keeps its own auto-defend")
	check(men.all(func(id): return not Floor11.find_unit(e, id).has("force13")), "the force is ordinary again")
	check_eq(Garrison.cap_of(e), 0, "no guard positions")
	for order in Command13.ORDERS:
		check_eq(w.preview_command(_cmd("command13_set", e, {"order": order, "on": true})), "Raiders hold B1: the command post is lost.", "%s refused" % order)
	var out := _cmd("understrike_deploy_infantry", e, {"floor_id": int(fl[0].id)})
	check_eq(w.preview_command(out), "", "the escape shaft still leads out")
	fl[0].room.erase("by13")
	check_eq(w.preview_command(out), "Secure the occupied stairwell before deploying infantry.", "without it the stairs are the only way")
	_books_ok()


func test_no_power_rests_the_orders_and_a_capture_ends_them() -> void:
	var w := _world()
	var e := _post(w)
	_squad(w, e, 4, 1)
	_stand(w, e, "auto")
	var turn := func(on): _ok(w, _cmd("network13_floor_switch", e, {"floor_id": int(e.understrike_floors[0].id), "on": on}), "switch %s" % on)
	turn.call(false)
	_raid(w, e.understrike_floors[1])
	_run(w, 40)
	check(e.understrike_floors[1].has("raid"), "switched off, the order rests")
	check_eq([_card(w, e).shut, Garrison.cap_of(e)], ["The Security + command floor is switched off.", 0], "and the card says so")
	turn.call(true)
	_run(w, 40)
	check(not e.understrike_floors[1].has("raid"), "on again it works")
	_stand(w, e, "lock")
	e.owner = 1
	_run(w, 2)
	check(w.sys_state.command13.is_empty(), "a captured post commands nothing")
	check(e.understrike_floors.all(func(f): return not Floor11.locked(f)), "and its doors open")
	check_eq(Garrison.cap_of(e), 4, "the new holder has a small Security module's four positions")
