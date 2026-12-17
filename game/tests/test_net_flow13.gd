extends "res://tests/test_base.gd"
## G13 LOG-01b + LOG-01v + LOG-02a end to end on the real code: no hand-written links. Portals by build_portal_now,
## then the real Connect, bore and open, Send and arrive; a cave-in with a vehicle inside and the real Reopen; an end
## bunker destroyed with vehicles inside, waiting at the portal and heading for it, then a new Connect on the live
## portal; an end captured and retaken; both ends destroyed. Network13.count_check(w) is checked on every tick.

const SaveSystem = preload("res://sim/save_system.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")

var first_error := ""


## A three-floor practice bunker of side 0 at `cell` with its own power room, nothing parked, a portal on B1 at x 7.
func _bunker(w: SimWorld, cell: Vector2i) -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	e.portal = Links13.build_portal_now(w, e, e.understrike_floors[0], 7)
	return e


## n bunkers: the first near the HQ, the others 10-20 tiles from it and at least 9 from each other.
func _world(n: int) -> Dictionary:
	first_error = ""
	var w := make_world({"network13": true})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	w.factions[0].stock["ore"] = 20000
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var out: Array = []
	for ring in [4, 6, 8, 10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if out.size() >= n or not Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				continue
			var ok := true
			for i in out.size():
				var d: int = absi(cell.x - out[i].cell.x) + absi(cell.y - out[i].cell.y)
				ok = ok and d >= 9 and (i != 0 or d <= 20)
			if ok:
				out.append(_bunker(w, cell))
	return {"w": w, "bunkers": out}


## Step until done.call() is true or n ticks pass; count_check on every tick (first error kept).
func _run(w: SimWorld, n: int, done := Callable()) -> Array:
	var evs: Array = []
	for i in n:
		w.step()
		evs.append_array(w.events)
		if first_error == "":
			var errs := Network13.count_check(w)
			if not errs.is_empty():
				first_error = "tick %d: %s" % [w.tick, errs[0]]
		if done.is_valid() and done.call():
			break
	return evs


func _cmd(type: String, entrance: Dictionary, fields: Dictionary) -> Dictionary:
	var cmd := {"type": type, "issuer": 0, "building_id": int(entrance.id)}
	cmd.merge(fields, true)
	return cmd


func _count(evs: Array, type: String) -> int:
	return evs.filter(func(ev): return String(ev.type) == type).size()


## The real Connect a -> b with a Leviathan parked on a's B1, run until the link opens. Returns the link id or -1.
func _connect_open(w: SimWorld, a: Dictionary, b: Dictionary) -> int:
	var lev := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_leviathan")
	if lev.is_empty() and not a.understrike_floors[0].vehicles.is_empty():
		lev = a.understrike_floors[0].vehicles[0]
	var cmd := _cmd("network13_connect", a, {"portal_id": int(a.portal), "to_portal_id": int(b.portal), "vehicle_id": int(lev.get("id", -1))})
	if not check_eq(w.preview_command(cmd), "", "Connect accepted"):
		return -1
	do_cmd(w, 0, cmd)
	var lid := int(w.sys_state.network13.portals[int(a.portal)].link)
	var evs := _run(w, 4000, func(): return String(w.sys_state.network13.links.get(lid, {}).get("state", "")) == "open")
	check_eq(_count(evs, "Network13LinkOpened"), 1, "the bored link opens by itself")
	return lid


## A new IFV parked on floor index fi of `from`, sent to `to`. Returns {vid, tid} or {}.
func _send(w: SimWorld, from: Dictionary, fi: int, to: Dictionary) -> Dictionary:
	var unit := Understrike.park_practice_vehicle(w, from, from.understrike_floors[fi], "ifv")
	if not check(not unit.is_empty(), "an IFV parked on B%d" % (fi + 1)):
		return {}
	var cmd := _cmd("network13_send_vehicle", from, {"vehicle_id": int(unit.id), "to_bunker": int(to.id)})
	if not check_eq(w.preview_command(cmd), "", "Send accepted"):
		return {}
	do_cmd(w, 0, cmd)
	return {"vid": int(unit.id), "tid": int(Network13.trip_of(w, int(unit.id)).get("id", -1))}


func _phase(w: SimWorld, tid: int) -> String:
	return String(w.sys_state.network13.trips.get(tid, {}).get("phase", ""))


func test_connect_bore_send_arrive_with_a_save_in_the_middle() -> void:
	var s := _world(2)
	if not check_eq((s.bunkers as Array).size(), 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	if _connect_open(w, a, b) < 0:
		return
	var job := _send(w, a, 1, b)
	if job.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, job.tid) == "in_link")
	check_eq(_phase(w, job.tid), "in_link", "the IFV rides the lift to B1 and enters the link")
	var early: Array = []
	var path := "user://net_flow13.sav"
	check_eq(SaveSystem.save(w, path), "", "save mid-trip")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if check(loaded != null, "the save loads"):
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash after load")
		loaded.run_ticks(300)
		early = _run(w, 300)   # the IFV may already arrive inside these 300 ticks: keep their events
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash 300 ticks on")
	var evs := early + _run(w, 3000, func(): return not w.sys_state.network13.trips.has(job.tid))
	check_eq(_count(evs, "Network13TripArrived"), 1, "the IFV arrives")
	check(Floor11.floor_of(b, Floor11.find_unit(b, job.vid)) != {}, "parked in a bay of the far bunker")
	check_eq(first_error, "", "count_check clean on every tick")


func test_cave_in_with_a_vehicle_inside_then_the_real_reopen() -> void:
	var s := _world(2)
	if not check_eq((s.bunkers as Array).size(), 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var job := _send(w, a, 1, b)
	if job.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, job.tid) == "in_link")
	var link: Dictionary = w.sys_state.network13.links[lid]
	check_eq(Links13.cut(w, lid, "cave_in", int(link.length) - 1), "", "a cave-in ahead of the IFV")
	_run(w, 5)
	check_eq(_phase(w, job.tid), "held", "the IFV is stopped, not crushed")
	var reopen := _cmd("network13_reopen_link", a, {"link_id": lid, "vehicle_id": -1})
	check_eq(w.preview_command(reopen), "", "Reopen accepted")
	do_cmd(w, 0, reopen)
	var evs := _run(w, 3000, func(): return String(link.state) == "open" and not w.sys_state.network13.trips.has(job.tid))
	check_eq(String(link.state), "open", "crews reopen the link")
	check_eq(_count(evs, "Network13LinkReopened"), 1, "one Network13LinkReopened")
	check(not w.sys_state.network13.trips.has(job.tid), "the trip is over (arrived or turned back and parked)")
	check(not Network13.trip_of(w, job.vid).is_empty() or Floor11.find_unit(a, job.vid) != {} or Floor11.find_unit(b, job.vid) != {},
		"the IFV is parked in a bunker")
	var in_b := not Floor11.find_unit(b, job.vid).is_empty()   # where the first IFV really is: the second trip goes the other way
	var again := _send(w, b if in_b else a, 1, a if in_b else b)
	if not again.is_empty():
		var arrived := _run(w, 3000, func(): return not w.sys_state.network13.trips.has(again.tid))
		check_eq(_count(arrived, "Network13TripArrived"), 1, "a second trip goes through the reopened link")
	check_eq(first_error, "", "count_check clean on every tick")


func test_end_destroyed_with_vehicles_inside_waiting_and_heading_then_a_new_connect() -> void:
	var s := _world(3)
	if not check_eq((s.bunkers as Array).size(), 3, "three bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var c: Dictionary = s.bunkers[2]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var inside := _send(w, a, 1, b)
	if inside.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, inside.tid) == "in_link")
	# fill every bay the IFV could come back to, so it must wait at the portal
	for fi in [1, 2]:
		while not Understrike.park_practice_vehicle(w, a, a.understrike_floors[fi], "ifv").is_empty():
			pass
	var heading := {}
	(a.understrike_floors[2].vehicles as Array).pop_back()
	heading = _send(w, a, 2, b)
	check_eq(_phase(w, int(heading.get("tid", -1))), "to_portal", "a second IFV is heading for the portal")
	var evs: Array = []
	var b_name := Network13.bunker_name(w, int(b.id))
	check(b_name != "", "the bunker has a name")
	w.destroy(int(b.id), "test", 1)
	evs.append_array(w.events)
	evs.append_array(_run(w, 400, func(): return _phase(w, inside.tid) == "at_portal"))
	check_eq(_phase(w, inside.tid), "at_portal", "the IFV inside turned back and waits at the portal: no free bay")
	# C7: a trip still on its floors learns at the eye that the link is unusable (it is not ended at once); the player sees the lost bunker
	check(w.sys_state.network13.trips.has(int(heading.get("tid", -1))), "the trip heading for the portal goes on until it reaches the eye")
	check_eq(String(w.sys_state.network13.trips.get(int(heading.get("tid", -1)), {}).get("reason", "")), b_name + " was destroyed.",
		"it already says which bunker was lost")
	_run(w, 40)
	check(not w.sys_state.network13.links.has(lid), "the severed link is gone although a trip waits at the portal (B-003)")
	check_eq(int(w.sys_state.network13.portals[int(a.portal)].link), -1, "the live portal is free")
	var lev: Dictionary = a.understrike_floors[0].vehicles[0]
	var cmd := _cmd("network13_connect", a, {"portal_id": int(a.portal), "to_portal_id": int(c.portal), "vehicle_id": int(lev.id)})
	check_eq(w.preview_command(cmd), "", "a new Connect on the live portal")
	do_cmd(w, 0, cmd)
	check_eq(String(w.sys_state.network13.links.get(int(w.sys_state.network13.portals[int(a.portal)].link), {}).get("state", "")), "boring",
		"the new link is being bored")
	evs.append_array(_run(w, 3000, func(): return not w.sys_state.network13.trips.has(int(heading.get("tid", -1)))))
	var ended: Array = evs.filter(func(ev): return String(ev.type) == "Network13TripEnded" and int(ev.trip_id) == int(heading.get("tid", -1)))
	check_eq(ended.size(), 1, "the trip heading for the portal ends at the eye")
	if not ended.is_empty():
		check_eq(String(ended[0].result), "cancelled", "it is cancelled, not lost")
		check(b_name in String(ended[0].reason), "the reason names the destroyed bunker (got '%s')" % ended[0].reason)
	_run(w, 200)
	check_eq(first_error, "", "count_check clean on every tick")


func test_end_captured_and_retaken() -> void:
	var s := _world(2)
	if not check_eq((s.bunkers as Array).size(), 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var link: Dictionary = w.sys_state.network13.links[lid]
	b.owner = 1
	_run(w, 25)
	check(not Links13.usable(w, link), "a captured end makes the link unusable")
	check_eq(String(link.state), "open", "without changing its state")
	var unit := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], "ifv")
	check(w.preview_command(_cmd("network13_send_vehicle", a, {"vehicle_id": int(unit.id), "to_bunker": int(b.id)})) != "", "no trip to a captured bunker")
	b.owner = 0
	_run(w, 25)
	check(Links13.usable(w, link), "retaken: usable again with no order")
	var cmd := _cmd("network13_send_vehicle", a, {"vehicle_id": int(unit.id), "to_bunker": int(b.id)})
	check_eq(w.preview_command(cmd), "", "Send accepted again")
	do_cmd(w, 0, cmd)
	var evs := _run(w, 4000, func(): return Network13.trip_of(w, int(unit.id)).is_empty())
	check_eq(_count(evs, "Network13TripArrived"), 1, "the IFV arrives")
	check_eq(first_error, "", "count_check clean on every tick")


func test_both_ends_destroyed_with_a_vehicle_inside() -> void:
	var s := _world(2)
	if not check_eq((s.bunkers as Array).size(), 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var job := _send(w, a, 1, b)
	if job.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, job.tid) == "in_link")
	var evs: Array = []
	w.destroy(int(a.id), "test", 1)
	evs.append_array(w.events)
	w.destroy(int(b.id), "test", 1)
	evs.append_array(w.events)
	evs.append_array(_run(w, 30))
	check(not w.sys_state.network13.trips.has(job.tid), "the trip is over")
	check_eq(_count(evs, "Network13UnitsLost"), 1, "one Network13UnitsLost")
	check(not w.entities.has(job.vid), "the IFV is gone")
	check(not w.sys_state.network13.links.has(lid), "the link is gone")
	check_eq(first_error, "", "count_check clean on every tick")


## In the link, the destination is destroyed: it turns back and the reason still names the lost bunker.
func test_destination_destroyed_in_the_link_names_the_bunker() -> void:
	var s := _world(2)
	if not check_eq((s.bunkers as Array).size(), 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var job := _send(w, a, 1, b)
	if job.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, job.tid) == "in_link")
	var b_name := Network13.bunker_name(w, int(b.id))
	w.destroy(int(b.id), "test", 1)
	var trip: Dictionary = w.sys_state.network13.trips.get(job.tid, {})
	check_eq(String(trip.get("phase", "")), "returning", "it turns back")
	check(b_name in String(trip.get("reason", "")), "the reason names the destroyed bunker (got '%s')" % trip.get("reason", ""))
	var evs := _run(w, 3000, func(): return not w.sys_state.network13.trips.has(job.tid))
	var ended: Array = evs.filter(func(ev): return String(ev.type) == "Network13TripEnded" and int(ev.trip_id) == job.tid)
	check_eq(ended.size(), 1, "one TripEnded")
	if not ended.is_empty():
		check(b_name in String(ended[0].reason), "the end text still names the destroyed bunker (got '%s')" % ended[0].reason)
	check(not w.sys_state.network13.trips.has(job.tid), "the trip ends back in the live bunker")
	check(not Floor11.find_unit(a, job.vid).is_empty(), "the IFV is parked at home")
	check_eq(first_error, "", "count_check clean on every tick")


## R16: a link with a cut keeps it when an end is destroyed. A vehicle whose only surviving end lies beyond the cut is lost at once
## (naming the bunker and the cut); one with an uncut way turns back or goes on and parks in the live bunker.
## `dead` 0 = a (the start) is destroyed, 1 = b; `side` -1 = the vehicle is before the cut (nearer a), 1 = past it; `dirn` +1 = heading to b.
func _cut_then_destroy(dead: int, side: int, dirn: int) -> void:
	var tag := "dead %s, %s the cut, heading %s" % ["a" if dead == 0 else "b", "before" if side < 0 else "past", "b" if dirn > 0 else "a"]
	var s := _world(3)
	if not check_eq((s.bunkers as Array).size(), 3, "three bunkers (%s)" % tag):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var job := _send(w, a, 1, b)
	if job.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, job.tid) == "in_link")
	var link: Dictionary = w.sys_state.network13.links[lid]
	var at := int(link.length) / 2
	var trip: Dictionary = w.sys_state.network13.trips[job.tid]
	trip.pos = (at - 3 if side < 0 else at + 3) * 1000
	trip.dir = dirn
	trip.phase = "in_link" if dirn > 0 else "returning"
	check_eq(Links13.cut(w, lid, "cave_in", at), "", "a cave-in at %d (%s)" % [at, tag])
	_run(w, 3)
	var victim := b if dead == 1 else a
	var survivor := a if dead == 1 else b
	var victim_name := Network13.bunker_name(w, int(victim.id))
	w.destroy(int(victim.id), "test", 1)
	var evs: Array = w.events.duplicate()
	evs.append_array(_run(w, 1500, func(): return not w.sys_state.network13.trips.has(job.tid) and not w.sys_state.network13.links.has(lid)))
	# live end is b when a died: the vehicle must pass the cut iff it lies before it (and the other way round)
	var stranded := (dead == 0 and side < 0) or (dead == 1 and side > 0)
	check(not w.sys_state.network13.trips.has(job.tid), "the trip is over (%s)" % tag)
	check(not w.sys_state.network13.links.has(lid), "the severed link is lost (%s)" % tag)
	var live_portal := int(survivor.portal)
	check_eq(int(w.sys_state.network13.portals[live_portal].link), -1, "the live portal is free (%s)" % tag)
	if stranded:
		check_eq(_count(evs, "Network13UnitsLost"), 1, "one Network13UnitsLost (%s)" % tag)
		check(not w.entities.has(job.vid), "the vehicle is gone (%s)" % tag)
		var ended: Array = evs.filter(func(ev): return String(ev.type) == "Network13TripEnded" and int(ev.trip_id) == job.tid)
		check_eq(ended.size(), 1, "one TripEnded (%s)" % tag)
		if not ended.is_empty():
			check_eq(String(ended[0].result), "lost", "result lost (%s)" % tag)
			check(victim_name in String(ended[0].reason) and "cave-in" in String(ended[0].reason),
				"the reason names the bunker and the cut (got '%s', %s)" % [ended[0].reason, tag])
	else:
		check_eq(_count(evs, "Network13UnitsLost"), 0, "nobody is lost (%s)" % tag)
		check(not Floor11.find_unit(survivor, job.vid).is_empty(), "the vehicle is parked in the live bunker (%s)" % tag)
	check_eq(first_error, "", "count_check clean on every tick (%s)" % tag)


func test_r16_cut_and_destroyed_end_every_side_and_heading() -> void:
	for dead in [0, 1]:
		for side in [-1, 1]:
			for dirn in [1, -1]:
				_cut_then_destroy(dead, side, dirn)


## Two vehicles on opposite sides of one cut, the end behind the first destroyed: the near one gets out, the far one is lost.
## A save in the middle loads to the same hashes.
func test_r16_two_vehicles_on_opposite_sides_of_one_cut_with_a_save() -> void:
	var s := _world(3)
	if not check_eq((s.bunkers as Array).size(), 3, "three bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[1]
	var b: Dictionary = s.bunkers[2]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	# Both leave from B1 (the borer is taken off it to make room): two lift riders from B2 can no longer be in a 16-tile link at once, as the
	# second waits in its bay until the first is in the link (A29) and then rides the lift (fx31 probe: in at t878 and t1029, the first out at t950).
	a.understrike_floors[0].vehicles = []
	var near := _send(w, a, 0, b)
	var far := _send(w, a, 0, b)
	if near.is_empty() or far.is_empty():
		return
	_run(w, 4000, func(): return _phase(w, near.tid) == "in_link" and _phase(w, far.tid) == "in_link")
	check(_phase(w, near.tid) == "in_link" and _phase(w, far.tid) == "in_link", "both IFVs are in the link")
	var link: Dictionary = w.sys_state.network13.links[lid]
	var at := int(link.length) / 2
	w.sys_state.network13.trips[near.tid].pos = (at - 3) * 1000
	w.sys_state.network13.trips[far.tid].pos = (at + 3) * 1000
	check_eq(Links13.cut(w, lid, "cave_in", at), "", "a cave-in between them")
	_run(w, 3)
	var b_name := Network13.bunker_name(w, int(b.id))
	w.destroy(int(b.id), "test", 1)
	var evs: Array = w.events.duplicate()
	_run(w, 5)
	check(w.entities.has(far.vid) or not w.sys_state.network13.trips.has(far.tid), "the far vehicle is dealt with at once")
	var path := "user://net_flow13_r16.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if check(loaded != null, "the save loads"):
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash after load")
		loaded.run_ticks(900)
		evs.append_array(_run(w, 900))
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash 900 ticks on")
	check_eq(_count(evs, "Network13UnitsLost"), 1, "exactly one vehicle is lost")
	check(not w.entities.has(far.vid), "the vehicle past the cut is gone")
	var ended: Array = evs.filter(func(ev): return String(ev.type) == "Network13TripEnded" and int(ev.trip_id) == far.tid)
	if check_eq(ended.size(), 1, "its trip ended once"):
		check(b_name in String(ended[0].reason), "the reason names the destroyed bunker (got '%s')" % ended[0].reason)
	check(not Floor11.find_unit(a, near.vid).is_empty(), "the near vehicle is parked at home")
	check(not w.sys_state.network13.trips.has(near.tid), "its trip is over")
	check(not w.sys_state.network13.links.has(lid), "the link is lost")
	check_eq(int(w.sys_state.network13.portals[int(a.portal)].link), -1, "the live portal accepts a new Connect")
	check_eq(first_error, "", "count_check clean on every tick")


## The order reversed: the bunker is destroyed first, then a cave-in on the severed link is refused.
func test_r16_a_cave_in_on_a_severed_link_is_refused() -> void:
	var s := _world(2)
	if not check_eq((s.bunkers as Array).size(), 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var lid := _connect_open(w, a, b)
	if lid < 0:
		return
	var job := _send(w, a, 1, b)
	if job.is_empty():
		return
	_run(w, 3000, func(): return _phase(w, job.tid) == "in_link")
	w.destroy(int(b.id), "test", 1)
	var link: Dictionary = w.sys_state.network13.links.get(lid, {})
	check_eq(String(link.get("state", "")), "severed", "the link is severed while the vehicle is inside")
	check(Links13.cut(w, lid, "cave_in") != "", "a cave-in on a severed link is refused")
	check(not link.has("cut"), "no cut was recorded")
	_run(w, 3000, func(): return not w.sys_state.network13.trips.has(job.tid))
	check(not Floor11.find_unit(a, job.vid).is_empty(), "the vehicle came home")
	check(not w.sys_state.network13.links.has(lid), "the link is lost")
	check_eq(first_error, "", "count_check clean on every tick")
