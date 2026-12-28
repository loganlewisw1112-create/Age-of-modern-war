extends "res://tests/test_base.gd"
## G13 LOG-01v: "Send this vehicle to Bunker B" (Trips13; CONTRACTS C4, C5, C7, C8 with A6, A10, A15, A16, R11).
## Fixture (plan/s1.md WP2b): bunkers from the G11.1 practice builder, portals by Links13.build_portal_now, and an open
## link written into sys_state exactly as C3 shows (WP2a's Connect is not needed to test trips).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")

const LENGTH := 20


func _world() -> SimWorld:
	return make_world({"network13": true})


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


## A three-floor bunker with its own power room on B3. `keep_ifv`: the practice IFV stays parked on B1.
func _bunker(w: SimWorld, keep_ifv: bool) -> Dictionary:
	var e := _entrance(w, 0)
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	if not keep_ifv:
		e.understrike_floors[0].vehicles = []
	return e


## An open link between two portals, written as C3 shows (route of LENGTH + 1 cells, hp 800).
func _link(w: SimWorld, pa: int, pb: int, length := LENGTH) -> int:
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in length + 1:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": length, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


## A (practice IFV on B1) and B (empty), portals on both B1 at x = 3, one open link. {a, b, pa, pb, lid, ifv}
func _pair(w: SimWorld, x0 := 3) -> Dictionary:
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], x0)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], x0)
	if pa < 0 or pb < 0:
		return {}
	return {"a": a, "b": b, "pa": pa, "pb": pb, "lid": _link(w, pa, pb), "ifv": a.understrike_floors[0].vehicles[0]}


func _send(w: SimWorld, entrance: Dictionary, unit: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(entrance.id), "vehicle_id": int(unit.get("id", -1)),
		"to_bunker": int(to.id)}


func _cancel(entrance: Dictionary, trip_id: int) -> Dictionary:
	return {"type": "network13_cancel_trip", "issuer": 0, "building_id": int(entrance.id), "trip_id": trip_id}


func _only_trip(w: SimWorld) -> Dictionary:
	var trips: Dictionary = w.sys_state.network13.trips
	return trips[trips.keys()[0]] if trips.size() == 1 else {}


## Step once; collect the tick's events and any count-once error.
func _step(w: SimWorld, events: Array, errors: Array) -> void:
	w.step()
	events.append_array(w.events)
	for e in Network13.count_check(w):
		errors.append("tick %d: %s" % [w.tick, e])


func _events(events: Array, type: String) -> Array:
	return events.filter(func(ev): return String(ev.type) == type)


func _in_vehicles(entrance: Dictionary, id: int) -> bool:
	for floor in entrance.understrike_floors:
		for u in floor.get("vehicles", []):
			if int(u.id) == id:
				return true
	return false


# ---------------------------------------------------------------- refusals (C5, R11)
func test_send_refusals() -> void:
	var w := _world()
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	if not check(not a.is_empty() and not b.is_empty(), "two bunkers"):
		return
	var ifv: Dictionary = a.understrike_floors[0].vehicles[0]
	check_eq(w.preview_command(_send(w, a, {}, b)), "Choose a parked vehicle.", "no vehicle")
	check_eq(w.preview_command(_send(w, a, Understrike.bunked_infantry(a)[0], b)), "Choose a parked vehicle.", "infantry is not a vehicle")
	check_eq(w.preview_command(_send(w, a, ifv, b)), "This bunker has no finished portal.", "no portal")
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	check_eq(w.preview_command(_send(w, a, ifv, a)), "Choose another of your bunkers.", "to its own bunker")
	check_eq(w.preview_command(_send(w, a, ifv, b)), "There is no open link to Bunker 2.", "no link yet")
	var lid := _link(w, pa, pb)
	var link: Dictionary = w.sys_state.network13.links[lid]
	link.state = "blocked"
	check_eq(w.preview_command(_send(w, a, ifv, b)), "There is no open link to Bunker 2.", "a blocked link is no way")
	link.state = "open"
	check_eq(w.preview_command(_send(w, a, ifv, b)), "", "the IFV can go")
	# too big for the link: a def with more bays than LINK_CLEARANCE (2)
	var def := Content.unit("ifv")
	def.understrike_bays = 3
	check_eq(w.preview_command(_send(w, a, ifv, b)), "This machine is too big for the link.", "3 bays > clearance 2")
	def.erase("understrike_bays")
	# a borer at work
	var lev := Understrike.park_practice_vehicle(w, a, a.understrike_floors[2], "a_mb_leviathan")
	if check(not lev.is_empty(), "a Leviathan on B3"):
		link.bore = {"from": pa, "borer": int(lev.id), "done": 0, "ticks": 40, "pause": ""}
		check_eq(w.preview_command(_send(w, a, lev, b)), "This borer is busy with another job.", "a boring Leviathan")
		link.erase("bore")
		check_eq(w.preview_command(_send(w, a, lev, b)), "This machine cannot use the lift: park it on B1, the portal's floor.",
			"a no-lift machine off the portal floor")
	# already on its way
	do_cmd(w, 0, _send(w, a, ifv, b))
	check_eq(w.preview_command(_send(w, a, ifv, b)), "This vehicle is already on its way.", "a second send of the same IFV")
	check_eq(Network13.count_check(w), [], "consistent after the refusals")


func test_lane_limit_and_full_destination() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	var riders: Array = []
	for i in 3:
		var u := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1 + i / 2], "ifv")
		check(not u.is_empty(), "lift rider %d parked" % i)
		riders.append(u)
	check_eq(w.preview_command(_send(w, a, riders[0], b)), "", "first lift rider may go")
	do_cmd(w, 0, _send(w, a, riders[0], b))
	do_cmd(w, 0, _send(w, a, riders[1], b))
	check_eq(w.preview_command(_send(w, a, riders[2], b)), "The portal floor is busy: wait for the vehicle ahead.",
		"LANE_LIMIT + 1th lift-riding send")
	check_eq(w.preview_command(_send(w, a, s.ifv, b)), "", "a vehicle already on the portal floor is not in the lane")
	# Bunker 2 has six bays, two reserved: fill all but one
	for i in 3:
		var floor: Dictionary = b.understrike_floors[i]
		while Floor11.arrival_free(floor) > (1 if i == 0 else 0):
			Understrike.park_practice_vehicle(w, b, floor, "ifv")
	check_eq(Floor11.arrival_free(b.understrike_floors[0]), 0, "B1 of Bunker 2: two reserved, none free")
	check_eq(Floor11.arrival_free(b.understrike_floors[1]) + Floor11.arrival_free(b.understrike_floors[2]), 0, "B2 and B3 full")
	check_eq(w.preview_command(_send(w, a, s.ifv, b)), "Bunker 2 has no free vehicle bay.", "R11: nothing fits anywhere")
	check_eq(Network13.count_check(w), [], "consistent")


func test_two_trips_never_claim_one_bay() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	Understrike.park_practice_vehicle(w, b, b.understrike_floors[0], "ifv")   # B1 of Bunker 2: one bay left
	# a Leviathan (2 bays, no lift) on the portal floor: only B1 may take it, and B1 has one bay
	a.understrike_floors[0].vehicles = []
	var lev := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_leviathan")
	check_eq(w.preview_command(_send(w, a, lev, b)), "Bunker 2 has 1 free vehicle bay on B1, its portal floor. The MB-10 Leviathan needs 2.",
		"a 2-bay no-lift send to a 1-free portal floor says what is free and what it needs (B-039)")
	a.understrike_floors[0].vehicles = [s.ifv]
	var second := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	for f in [1, 2]:   # Bunker 2's other floors full
		while Floor11.arrival_free(b.understrike_floors[f]) > 0:
			Understrike.park_practice_vehicle(w, b, b.understrike_floors[f], "ifv")
	do_cmd(w, 0, _send(w, a, s.ifv, b))
	var floor: Dictionary = b.understrike_floors[0]
	check_eq(Floor11.reserved_bays(floor), 1, "the first trip holds the last bay")
	check_eq(Floor11.arrival_free(floor), 0, "and B1 shows none free")
	check_eq(w.preview_command(_send(w, a, second, b)), "Bunker 2 has no free vehicle bay.", "the second trip finds no bay")
	check(Understrike.bays_used(floor) + Floor11.reserved_bays(floor) <= Floor11.arrival_bays(floor), "A6: no overfill")
	check_eq(Network13.count_check(w), [], "consistent")


# ---------------------------------------------------------------- the whole trip
func test_send_drives_rides_and_parks() -> void:
	var w := _world()
	var twin := _world()
	var s := _pair(w)
	var t := _pair(twin)
	if not check(not s.is_empty() and not t.is_empty(), "fixture in both worlds"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	var ifv: Dictionary = s.ifv
	var b1: Dictionary = b.understrike_floors[0]
	var free_before := Floor11.arrival_free(b1)
	var events: Array = []
	var errors: Array = []
	w.submit(_send(w, a, ifv, b))
	twin.step()
	_step(w, events, errors)
	var trip := _only_trip(w)
	if not check(not trip.is_empty(), "one trip"):
		return
	var tid := int(trip.id)
	check_eq(_events(events, "Network13TripStarted").size(), 1, "Network13TripStarted")
	check_eq(String(trip.phase), "to_portal", "phase to_portal")
	check(_in_vehicles(a, int(ifv.id)), "still in its floor's vehicles")
	check_eq(b1.get("net13_reserved", {}), {tid: 1}, "the destination floor holds its bay")
	check_eq(Floor11.arrival_free(b1), free_before - 1, "arrival_free dropped by it")
	var step := maxi(20, int(round(float(Content.unit("ifv").speed) * 1000.0)) / 20)
	check_eq(int(trip.step), step, "step = maxi(MIN_STEP, speed * 1000 / TICK_RATE)")
	var last_phase := "to_portal"
	var entered := -1
	var left := -1
	var pop_ok := true
	var placement_ok := true
	for i in 900:
		var was_on_floor := _in_vehicles(a, int(ifv.id))
		_step(w, events, errors)
		twin.step()
		pop_ok = pop_ok and int(w.factions[0].pop) == int(twin.factions[0].pop)
		trip = w.sys_state.network13.trips.get(tid, {})
		if trip.is_empty():
			break
		var phase := String(trip.phase)
		if phase == "in_link" and last_phase == "to_portal":
			entered = w.tick
			check(was_on_floor, "on the floor the tick before the eye")
			check(not _in_vehicles(a, int(ifv.id)) and int(trip.unit.id) == int(ifv.id), "in trip.unit the tick it enters")
		if phase == "to_bay" and last_phase == "in_link":
			left = w.tick
			check(_in_vehicles(b, int(ifv.id)) and (b1.vehicles as Array).any(func(u): return int(u.id) == int(ifv.id)),
				"out on Bunker 2's portal floor")
			check(not b1.has("net13_reserved"), "A15: the reservation ends when it is on the reserved floor")
		if phase == "to_portal":
			placement_ok = placement_ok and _in_vehicles(a, int(ifv.id)) and (trip.unit as Dictionary).is_empty()
		last_phase = phase
	check(placement_ok, "every to_portal tick: in the floor's vehicles, trip.unit empty")
	check(entered > 0 and left > 0, "entered the link (%d) and left it (%d)" % [entered, left])
	var expect := ceili(LENGTH * 1000.0 / float(step))
	check(absi((left - entered) - expect) <= 1, "link time %d == ceil(length*1000/step) %d +-1" % [left - entered, expect])
	check(not w.sys_state.network13.trips.has(tid), "trip erased at its bay")
	check_eq(_events(events, "Network13TripArrived").size(), 1, "one Network13TripArrived")
	check(_in_vehicles(b, int(ifv.id)) and not _in_vehicles(a, int(ifv.id)), "parked in Bunker 2")
	check(not ifv.has("uorder"), "no order left")
	check_eq(errors, [], "count_check == [] on every tick")
	check(pop_ok, "side population equal every tick to the run with the IFV parked")


func test_arrival_takes_a_bay_on_another_floor() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var b: Dictionary = s.b
	for i in 2:
		Understrike.park_practice_vehicle(w, b, b.understrike_floors[0], "ifv")
	var events: Array = []
	var errors: Array = []
	w.submit(_send(w, s.a, s.ifv, b))
	_step(w, events, errors)
	var trip := _only_trip(w)
	var b2: Dictionary = b.understrike_floors[1]
	check_eq(int(trip.get("reserve", {}).get("floor_id", -1)), int(b2.id), "R11: B1 full, the bay is on B2")
	for i in 1500:
		_step(w, events, errors)
		if w.sys_state.network13.trips.is_empty():
			break
	var arrived := _events(events, "Network13TripArrived")
	check_eq(arrived.size(), 1, "arrived")
	check(arrived.size() == 1 and int(arrived[0].floor_id) == int(b2.id), "on B2")
	check((b2.get("vehicles", []) as Array).any(func(u): return int(u.id) == int(s.ifv.id)), "parked on B2")
	check(not b2.has("net13_reserved"), "reservation gone")
	check_eq(errors, [], "count_check == [] on every tick")


func test_atlas_rides_the_lift_to_a_full_portal_floor() -> void:
	var w := _world()
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	if not check(not a.is_empty() and not b.is_empty(), "two bunkers"):
		return
	var b3: Dictionary = a.understrike_floors[2]
	var pa := Links13.build_portal_now(w, a, b3, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	var lev := Understrike.park_practice_vehicle(w, a, b3, "a_mb_leviathan")
	check(not lev.is_empty() and Floor11.arrival_free(b3) == 0, "a Leviathan fills B3, the portal floor")
	a.understrike_floors[0].vehicles = []
	var atlas := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
	check_eq(w.preview_command(_send(w, a, atlas, b)), "", "an Atlas on B1 may be sent to the portal on B3")
	var events: Array = []
	var errors: Array = []
	w.submit(_send(w, a, atlas, b))
	var entered := false
	for i in 1200:
		_step(w, events, errors)
		var trip := _only_trip(w)
		if not trip.is_empty() and String(trip.phase) == "in_link":
			entered = true
			break
	check(entered, "it rode the lift past the full floor (lane exemption) and entered the link")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- cancel and re-orders
func test_cancel_and_new_orders() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	var b1: Dictionary = b.understrike_floors[0]
	var events: Array = []
	var errors: Array = []
	do_cmd(w, 0, _send(w, a, s.ifv, b))
	var trip := _only_trip(w)
	check_eq(w.preview_command(_cancel(a, 987654)), "That trip has already arrived.", "no such trip")
	check_eq(w.preview_command(_cancel(b, int(trip.id))), "That trip has already left the bunker.", "from the wrong bunker")
	w.events = []
	do_cmd(w, 0, _cancel(a, int(trip.id)))
	check(w.sys_state.network13.trips.is_empty(), "cancel in to_portal erases the trip")
	check(not b1.has("net13_reserved"), "and clears the reservation")
	check(w.events.any(func(ev): return String(ev.type) == "Network13TripEnded" and String(ev.result) == "cancelled"), "TripEnded cancelled")
	check(not s.ifv.has("uorder"), "the IFV stops")
	# a floor order mid-to_portal cancels it
	do_cmd(w, 0, _send(w, a, s.ifv, b))
	trip = _only_trip(w)
	_step(w, events, errors)
	events.append_array(do_cmd(w, 0, {"type": "understrike_order", "building_id": int(a.id), "bunker_unit_ids": [int(s.ifv.id)],
		"floor_id": int(a.understrike_floors[0].id), "order": "move", "target_x": 9.0, "target_y": 3.0}))
	_step(w, events, errors)
	check(w.sys_state.network13.trips.is_empty(), "a floor order ends the trip")
	check(events.any(func(ev): return String(ev.type) == "Network13TripEnded" and String(ev.reason) == "New orders given."),
		"reason New orders given.")
	check(not b1.has("net13_reserved"), "reservation released")
	# in the link: cannot be stopped
	do_cmd(w, 0, _send(w, a, s.ifv, b))
	trip = _only_trip(w)
	for i in 400:
		_step(w, events, errors)
		if String(trip.phase) != "to_portal":
			break
	check_eq(String(trip.phase), "in_link", "in the link")
	check_eq(w.preview_command(_cancel(a, int(trip.id))), "That trip is in the link: it cannot be stopped now.", "A10: in_link refuses")
	check_eq(errors, [], "count_check == [] on every tick")


func test_sent_to_the_surface_cancels() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	do_cmd(w, 0, _send(w, s.a, s.ifv, s.b))
	var trip := _only_trip(w)
	var up := {"type": "understrike_lift", "issuer": 0, "building_id": int(s.a.id), "floor_id": int(s.a.understrike_floors[0].id),
		"up": true, "vehicle_id": int(s.ifv.id)}
	check_eq(w.preview_command(up), "", "the surface lift takes it")
	w.submit(up)
	for i in 3:
		_step(w, events, errors)
	check(w.sys_state.network13.trips.is_empty(), "trip ended")
	check(events.any(func(ev): return String(ev.type) == "Network13TripEnded" and String(ev.reason) == "Sent to the surface."),
		"A16: Sent to the surface.")
	check(not s.ifv.get("uorder", {}).has("net13_trip"), "no net13 key goes up with it")
	check(not s.b.understrike_floors[0].has("net13_reserved"), "reservation released")
	check_eq(errors, [], "count_check == [] on every tick")


func test_full_link_waits_and_far_floor_held() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var net: Dictionary = w.sys_state.network13
	var link: Dictionary = net.links[int(s.lid)]
	var fillers: Array = []
	for i in 4:   # LINK_CAPACITY trips already inside the link, crawling (step 1)
		var uid := w.spawn_unit("ifv", 0, s.a.pos)
		var unit: Dictionary = w.entities[uid]
		w.entities.erase(uid)
		w.cache.erase("sim_index")
		var tid := w._new_id()
		net.trips[tid] = {"id": tid, "owner": 0, "unit_id": uid, "from": int(s.a.id), "to": int(s.b.id), "route": [int(s.lid)],
			"leg": 0, "portal": int(s.pa), "phase": "in_link", "pos": 1000 + i, "dir": 1 if int(s.pa) == int(link.a) else -1,
			"step": 1, "wait_until": 0, "reserve": {}, "reason": "", "unit": unit}
		fillers.append(tid)
	var events: Array = []
	var errors: Array = []
	w.submit(_send(w, s.a, s.ifv, s.b))
	_step(w, events, errors)
	var trip := _only_trip_of(w, int(s.ifv.id))
	for i in 300:
		_step(w, events, errors)
		if String(trip.reason) != "":
			break
	check_eq(String(trip.reason), "The link is full: waiting at the portal.", "LINK_CAPACITY: waits at the eye")
	check_eq(String(trip.phase), "to_portal", "still on its floor")
	for tid in fillers:   # the link empties
		net.trips.erase(tid)
	_step(w, events, errors)
	check_eq(String(trip.phase), "in_link", "enters once there is room")
	var b1: Dictionary = s.b.understrike_floors[0]
	b1.repair_ticks = 2000   # the sector is being restored (U.sector_operational false)
	for i in 400:
		_step(w, events, errors)
		if String(trip.phase) == "held":
			break
	check_eq(String(trip.reason), "Waiting: B1 of Bunker 2 is being restored.", "A9: held at the far end")
	b1.erase("repair_ticks")
	for i in 3:
		_step(w, events, errors)
	check(String(trip.phase) == "to_bay" or not net.trips.has(int(trip.id)), "goes on once the floor is clear")
	check_eq(errors, [], "count_check == [] on every tick")


func _only_trip_of(w: SimWorld, unit_id: int) -> Dictionary:
	return Network13.trip_of(w, unit_id)


# ---------------------------------------------------------------- fx6: staging point, two at the portal, saves mid-approach
## One machine sent from the portal floor: where it stops to turn, and whether that is free floor and the trip gets through it.
func _stage_probe(def: String) -> Dictionary:
	var w := _world()
	var a := _bunker(w, false)
	var b := _bunker(w, false)
	var fa: Dictionary = a.understrike_floors[0]
	var pa := Links13.build_portal_now(w, a, fa, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	var u := Understrike.park_practice_vehicle(w, a, fa, def)
	if u.is_empty():
		return {"err": "no bay"}
	var at := Trips13.approach_point(w, pa, u)
	var eye := Links13.eye(w, pa)
	var out := {"at": at, "eye": eye, "walk": Floor11.walkable(fa, Vector2i(floori(at.x), floori(at.y))), "refusal": w.preview_command(_send(w, a, u, b))}
	if out.refusal != "":
		return out
	w.submit(_send(w, a, u, b))
	var stages := {}
	var reached := false
	for i in 2400:
		w.step()
		var trip := _only_trip(w)
		if trip.is_empty():
			break
		stages[String(trip.get("stage", ""))] = true
		if String(trip.phase) == "in_link":
			reached = true
			break
	out.reached = reached
	out.stages = stages.keys()
	out.cancel = w.events.filter(func(ev): return String(ev.type) == "Network13TripCancelled").size()
	out.final_pos = (u.get("ufp", Vector2.ZERO) as Vector2)
	return out


func test_staging_point_of_each_machine_is_free_floor_and_the_trip_reaches_the_mouth() -> void:
	for def in ["ifv", "a_mb_atlas", "a_mb_leviathan"]:
		var r := _stage_probe(def)
		if String(r.get("refusal", "")) != "":
			continue
		check(bool(r.get("walk", false)), "%s: the staging point %s is on walkable floor" % [def, str(r.get("at"))])
		check(bool(r.get("reached", false)), "%s: the trip reaches the link (stages %s)" % [def, str(r.get("stages"))])



## Where a vehicle of the trip is standing on a floor of its bunker, or null.
func _floor_pos(e: Dictionary, id: int) -> Variant:
	for f in e.understrike_floors:
		for u in f.get("vehicles", []):
			if int(u.id) == id:
				return [int(f.id), u.get("ufp", Vector2.ZERO)]
	return null


## Two leave the same portal one behind the other while a third comes out of it: all three get through, none waits forever at
## its staging point, and the count check holds on every tick. Returns the closest two machines got on the portal floor.
func _crowd(w: SimWorld, s: Dictionary, atlas: Dictionary, ifv_b: Dictionary, ticks: int) -> Dictionary:
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	w.submit(_send(w, a, s.ifv, b))
	w.submit(_send(w, a, atlas, b))
	w.submit(_send(w, b, ifv_b, a))
	var errors: Array = []
	var closest := 99.0
	var stage_ticks := {}
	var worst := 0
	for i in ticks:
		w.step()
		for e in Network13.count_check(w):
			errors.append("tick %d: %s" % [w.tick, e])
		for tid in w.sys_state.network13.trips:
			var trip: Dictionary = w.sys_state.network13.trips[tid]
			if String(trip.phase) == "to_portal" and String(trip.get("stage", "")) in ["approach", "turn"]:
				stage_ticks[tid] = int(stage_ticks.get(tid, 0)) + 1
				worst = maxi(worst, int(stage_ticks[tid]))
		var pa: Variant = _floor_pos(a, int(s.ifv.id))
		var pb: Variant = _floor_pos(a, int(atlas.id))
		if pa != null and pb != null and pa[0] == pb[0]:
			closest = minf(closest, (pa[1] as Vector2).distance_to(pb[1]))
		if w.sys_state.network13.trips.is_empty():
			break
	return {"errors": errors, "closest": closest, "worst_stage_ticks": worst, "ticks": w.tick}


func test_two_leave_one_portal_while_a_third_arrives_and_all_finish() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var atlas := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "a_mb_atlas")
	var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[0], "ifv")
	if not check(not atlas.is_empty() and not ifv_b.is_empty(), "an Atlas in A and an IFV in B"):
		return
	var r := _crowd(w, s, atlas, ifv_b, 6000)
	check_eq(r.errors, [], "count_check == [] on every tick")
	check(w.sys_state.network13.trips.is_empty(), "every trip finished (ended at tick %d)" % int(r.ticks))
	check(_in_vehicles(s.b, int(s.ifv.id)) and _in_vehicles(s.b, int(atlas.id)), "both from A parked in B")
	check(_in_vehicles(s.a, int(ifv_b.id)), "the one from B parked in A")
	check(int(r.worst_stage_ticks) < 1500, "no one waits at its staging point for ever (worst %d ticks)" % int(r.worst_stage_ticks))


## A save made while a vehicle stands at its staging point (stage turn), and one made while it is drawn in at the mouth, loads to
## the same hash and stays equal to the run that never saved.
func _save_at(what: String, wanted: Callable) -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture (%s)" % what):
		return
	var atlas := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "a_mb_atlas")
	s.a.understrike_floors[0].vehicles.erase(s.ifv)
	w.submit(_send(w, s.a, atlas, s.b))
	var hit := false
	for i in 3000:
		w.step()
		var trip := _only_trip(w)
		if trip.is_empty():
			break
		if bool(wanted.call(trip)):
			hit = true
			break
	if not check(hit, "reached the moment: %s" % what):
		return
	var path := "user://trips13-fx6-%s.sav" % what.replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "save (%s)" % what)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "the save loads (%s)" % what):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal hash after load (%s)" % what)
	for step in [1, 40, 400, 800]:
		w.run_ticks(step)
		loaded.run_ticks(step)
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash %d ticks on (%s)" % [step, what])


func test_save_while_standing_at_the_staging_point_turning() -> void:
	_save_at("turning at the staging point", func(t): return String(t.get("stage", "")) == "turn")


func test_save_while_drawn_into_the_mouth() -> void:
	_save_at("drawn into the mouth", func(t): return String(t.phase) == "in_link" and t.has("entered"))


# ---------------------------------------------------------------- fx8: B-032, the staging body clear of the lift at every portal position
## Every machine that can ride a link, from the drawn-extent table.
func _link_vehicles() -> Array:
	var out: Array = []
	for def in Trips13.HALF_LEN:
		out.append(def)
	return out


## The staging body of `def` at every legal portal column 3..9: {x: {def: {at, clear}}}.
func _stage_table() -> Dictionary:
	var table := {}
	for x in range(3, 10):
		var w := _world()
		var a := _bunker(w, false)
		var pid := Links13.build_portal_now(w, a, a.understrike_floors[0], x)
		table[x] = {"ok": pid >= 0}
		if pid < 0:
			continue
		for def in _link_vehicles():
			var u := {"id": 1, "def": def}
			var at := Trips13.approach_point(w, pid, u)
			table[x][def] = {"at": at, "clear": Trips13.stage_clear(w, pid, u, at)}
	return table


func test_staging_body_clear_of_lift_landing_stairs_and_walls_at_every_portal_position() -> void:
	var table := _stage_table()
	var lines: Array = []
	for x in table:
		check(bool(table[x].ok), "a portal can stand at column %d" % x)
		for def in _link_vehicles():
			if table[x].has(def) and not bool(table[x][def].clear):
				lines.append("x=%d %s at %s" % [x, def, str(table[x][def].at)])
	check_eq(lines, [], "no machine stages on the lift, its landing, the stairs or a wall at any portal column")


func test_the_machine_that_waits_for_the_lift_is_never_bigger_than_the_clearance_assumes() -> void:
	for def in Trips13.HALF_LEN:
		var u := {"id": 1, "def": def}
		if bool(Trips13._def(u).get("understrike_no_lift", false)):
			continue
		check(Trips13.body_radius(u) <= Trips13.WAIT_BODY, "%s can wait for the lift and its body (%.2f) fits WAIT_BODY" % [def, Trips13.body_radius(u)])
	var lev := {"id": 1, "def": "a_mb_leviathan"}
	check(Trips13.body_radius(lev) >= 2.08, "the Leviathan's turning circle (%.2f tiles) covers its 14.6 x 7.8 m model" % Trips13.body_radius(lev))


## At every portal column no staging point is within reach of a vehicle waiting at the lift landing (any of the six places Floor11 stacks them).
func test_staging_body_is_clear_of_every_place_a_vehicle_waits_for_the_lift() -> void:
	var table := _stage_table()
	for x in table:
		for def in _link_vehicles():
			if not table[x].has(def):
				continue
			var need := Trips13.body_radius({"id": 1, "def": def}) + Trips13.WAIT_BODY
			for k in 6:
				var wait: Vector2 = Floor11.LIFT_LANDING + Vector2((k % 3) * 0.4, (k % 2) * 0.5)
				check((table[x][def].at as Vector2).distance_to(wait) >= need, "x=%d %s: stage %s is %.1f tiles from a waiter at %s" % [x, def, str(table[x][def].at), need, str(wait)])


## West zone: no portal can stand there (north wall only), so the west axis is never used.
func test_a_portal_cannot_be_planned_behind_the_west_wall() -> void:
	var w := _world()
	var a := _bunker(w, false)
	var cmd := {"type": "understrike_works", "issuer": 0, "building_id": int(a.id), "floor_id": int(a.understrike_floors[0].id), "kind": "wing",
		"template": "portal", "x": -6, "y": 3}
	var plan := Works.plan(w, a, a.understrike_floors[0], cmd)
	check(String(plan.error) != "", "a portal at x -6, y 3 (west zone) is refused: %s" % String(plan.error))


## One machine sent from every legal portal column: through approach, turn and final into the link without a cancel, on walkable
## floor all the way, and standing clear at its turning point.
func _drive_probe(def: String, x: int) -> Dictionary:
	var w := _world()
	var a := _bunker(w, false)
	var b := _bunker(w, false)
	var fa: Dictionary = a.understrike_floors[0]
	var pa := Links13.build_portal_now(w, a, fa, x)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	var u := Understrike.park_practice_vehicle(w, a, fa, def)
	if u.is_empty() or w.preview_command(_send(w, a, u, b)) != "":
		return {"skip": true}
	w.submit(_send(w, a, u, b))
	var out := {"stages": {}, "off_floor": 0, "turn_unclear": 0, "reached": false, "cancel": 0}
	for i in 3000:
		w.step()
		out.cancel += w.events.filter(func(ev): return String(ev.type) == "Network13TripEnded" and String(ev.result) in ["cancelled", "lost"]).size()
		var trip := _only_trip(w)
		if trip.is_empty():
			break
		out.stages[String(trip.get("stage", ""))] = true
		if String(trip.phase) == "in_link":
			out.reached = true
			break
		var p: Vector2 = u.get("ufp", Vector2.ZERO)
		if String(trip.phase) == "to_portal" and int(Floor11.floor_of(a, u).get("id", -1)) == int(fa.id) \
				and not Floor11.walkable(fa, Vector2i(floori(p.x), floori(p.y))):
			out.off_floor += 1
		if String(trip.get("stage", "")) == "turn" and not Trips13.stage_clear(w, pa, u, p):
			out.turn_unclear += 1
	return out


func test_every_machine_gets_through_every_portal_column_on_walkable_floor_and_turns_clear() -> void:
	for x in range(3, 10):
		for def in ["ifv", "a_mb_atlas", "a_mb_leviathan"]:
			var r := _drive_probe(def, x)
			if r.has("skip"):
				continue
			var tag := "%s at column %d" % [def, x]
			check(bool(r.reached), "%s: reaches the link (stages %s, %d cancelled)" % [tag, str(r.stages.keys()), int(r.cancel)])
			check_eq(int(r.off_floor), 0, "%s: never off walkable floor on the way" % tag)
			check_eq(int(r.turn_unclear), 0, "%s: clear of lift, landing, stairs and walls on every tick of the turn" % tag)


# ---------------------------------------------------------------- fx8: B-033, a closed way to the turning point has its own reason
## A (practice Atlas on B1) with a portal at column 3; the Atlas is ordered into the module room, the blast doors are sealed with it
## inside, and then it is sent. Every step is a command the player can give. {w, a, b, atlas, events}
func _sealed_in_room_trip() -> Dictionary:
	var w := _world()
	var a := _bunker(w, false)
	var b := _bunker(w, false)
	var fa: Dictionary = a.understrike_floors[0]
	var pa := Links13.build_portal_now(w, a, fa, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	var atlas := Understrike.park_practice_vehicle(w, a, fa, "a_mb_atlas")
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(atlas.id)], "floor_id": int(fa.id),
		"order": "move", "target_x": 12.5, "target_y": 10.5})
	w.run_ticks(400)
	w.submit({"type": "understrike_lockdown", "issuer": 0, "building_id": int(a.id), "floor_id": int(fa.id)})
	w.run_ticks(2)
	return {"w": w, "a": a, "b": b, "atlas": atlas, "fa": fa}


func test_a_trip_sealed_in_the_module_room_ends_with_the_reason_not_new_orders() -> void:
	var s := _sealed_in_room_trip()
	var w: SimWorld = s.w
	var atlas: Dictionary = s.atlas
	if not check(Floor11.in_room(atlas.get("ufp", Vector2.ZERO)) and Floor11.locked(s.fa), "the Atlas stands in the sealed module room at %s" % str(atlas.get("ufp"))):
		return
	var refusal := w.preview_command(_send(w, s.a, atlas, s.b))
	if refusal != "":
		check(false, "the send is refused (%s): the case is not reachable by commands, test by state instead" % refusal)
		return
	w.submit(_send(w, s.a, atlas, s.b))
	var events: Array = []
	for i in 600:
		w.step()
		events.append_array(w.events)
	var ended := _events(events, "Network13TripEnded")
	check_eq(ended.size(), 1, "the trip ended once")
	if not ended.is_empty():
		check_eq(String(ended[0].result), "cancelled", "it was cancelled")
		check(String(ended[0].reason).find("turning point") >= 0 and String(ended[0].reason).find("sealed") >= 0, "the reason says what blocks it: %s" % String(ended[0].reason))
		check(String(ended[0].reason) != "New orders given.", "not the words for new orders")


func test_save_while_driving_to_the_staging_point() -> void:
	_save_at("driving to the staging point", func(t): return String(t.get("stage", "")) == "approach")


func test_save_while_driving_the_last_run_to_the_eye() -> void:
	_save_at("driving the last run to the eye", func(t): return String(t.get("stage", "")) == "final")


## A save made by the old code sent the vehicle to the old staging point; the new point is elsewhere. It must arrive there, be
## sent on to the new point and finish, not be cancelled for "new orders".
func test_a_save_heading_for_the_old_staging_point_is_sent_on_to_the_new_one() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var atlas := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "a_mb_atlas")
	s.a.understrike_floors[0].vehicles.erase(s.ifv)
	w.submit(_send(w, s.a, atlas, s.b))
	w.run_ticks(2)
	var old := Links13.eye(w, s.pa) + Vector2(0, 2.0 * Trips13.half_len(atlas) + 0.5 + Trips13.EMERGE_CLEAR)
	check(old.distance_to(Trips13.approach_point(w, s.pa, atlas)) > 1.0, "the new staging point %s is not the old one %s" % [str(Trips13.approach_point(w, s.pa, atlas)), str(old)])
	atlas.uorder.target = old
	atlas.uorder.path = []
	atlas.uorder.phase = "plan"
	var events: Array = []
	var reached := false
	for i in 3000:
		w.step()
		events.append_array(w.events)
		var trip := _only_trip(w)
		if not trip.is_empty() and String(trip.phase) == "in_link":
			reached = true
			break
	check(reached, "the trip reaches the link")
	check_eq(_events(events, "Network13TripEnded").size(), 0, "no trip ended on the way")


# ---------------------------------------------------------------- fx8: B-007 root, a re-bored link still has its cut (R16)
## A collapsed link being re-bored has state "boring" while link.cut is still there (links13.gd, the re-bore command and _bore_done):
## a trip inside it must still stop before the cut and say why, not drive through the span that is not bored yet.
func test_a_trip_stops_at_the_cut_of_a_link_that_is_being_re_bored() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	w.submit(_send(w, s.a, s.ifv, s.b))
	var trip := {}
	for i in 3000:
		w.step()
		trip = _only_trip(w)
		if trip.is_empty() or String(trip.phase) == "in_link":
			break
	if not check(not trip.is_empty() and String(trip.phase) == "in_link", "the trip is inside the link"):
		return
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	trip.pos = 8000
	link.cut = {"at": 10, "cause": "collapse"}
	link.state = "boring"
	link.bore = {"from": int(link.a), "borer": -1, "owner": 0, "done": 9, "ticks": 100000, "pause": "", "span": [9, 11]}
	w.step()
	check_eq(String(trip.phase), "held", "it holds before the cut while the link is re-bored")
	check(String(trip.reason).find("blocked ahead") >= 0, "and says why: %s" % String(trip.reason))
	check(int(trip.pos) <= 10000, "it is still short of the cut (pos %d)" % int(trip.pos))


# ---------------------------------------------------------------- A22: nothing drives through a machine waiting or turning in the chamber
## A big machine on A's B1 (it fills both bays, so an arriving IFV takes a bay on B2) and an IFV on B's B2. `gap` ticks separate the two
## sends: gap >= 0 sends the big machine first and the IFV `gap` ticks later (the IFV comes out of A's mouth while the big one waits or turns);
## gap < 0 sends the IFV first (the big one sets off while the IFV is on the lane). `third`: a second IFV leaves A behind the big one.
## `cancel_at`: the big one's trip is cancelled that many ticks after its send, when it can still be (-1: never).
## Returns {worst: deepest overlap of two moving bodies on A's floors, both trips done, count errors, stage_with_arrival: ticks the big one was
## in the chamber (y < 0) with the IFV already on A's floor, setoff_on_lane: the big one started while the IFV was still on its way in,
## passed_parked: closest the IFV came to the big one while that was still in its bay, ticks, refusals}.
func _chamber_run(def: String, gap: int, third := false, cancel_at := -1, x0 := 3) -> Dictionary:
	var w := _world()
	var s := _pair(w, x0)
	if s.is_empty():
		return {"skip": true}
	var fa: Dictionary = s.a.understrike_floors[0]
	fa.vehicles.erase(s.ifv)
	var big := Understrike.park_practice_vehicle(w, s.a, fa, def)
	var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[1], "ifv")
	var ifv_a: Dictionary = {}
	if third:
		ifv_a = Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[1], "ifv")
	if big.is_empty() or ifv_b.is_empty() or (third and ifv_a.is_empty()):
		return {"skip": true}
	var t_big := maxi(0, -gap)
	var t_ifv := maxi(0, gap)
	var bay_start: Vector2 = big.get("ufp", Vector2.ZERO)
	var refusals: Array = []
	var worst := 0.0
	var hall_worst := 0.0
	var outbound_worst := 0.0
	var home_pos := Vector2(-99, -99)
	var stage_with_arrival := 0
	var setoff_on_lane := false
	var passed := 99.0
	var big_trip := -1
	var cancel_refusal := "-"
	var cancelled := false
	var mon := {"home": false, "made_way": false, "unsaid": 0, "deeper": INF, "at": "", "was": {}, "gaps": {}}   # orch expectation.cancelled_stager (1), (4), (5)
	var errors: Array = []
	var ticks := 0
	var done := false
	for i in 6000:
		if i == t_big:
			refusals.append(w.preview_command(_send(w, s.a, big, s.b)))
			w.submit(_send(w, s.a, big, s.b))
		if i == t_ifv:
			refusals.append(w.preview_command(_send(w, s.b, ifv_b, s.a)))
			w.submit(_send(w, s.b, ifv_b, s.a))
		if third and i == t_big + 40:
			refusals.append(w.preview_command(_send(w, s.a, ifv_a, s.b)))
			w.submit(_send(w, s.a, ifv_a, s.b))
		if cancel_at >= 0 and i == t_big + cancel_at and big_trip >= 0:
			cancel_refusal = w.preview_command(_cancel(s.a, big_trip))
			cancelled = cancel_refusal == ""
			w.submit(_cancel(s.a, big_trip))
		w.step()
		ticks = i
		if cancel_at >= 0:
			_watch_stager(w, [s.a, s.b], big, fa, home_pos, cancelled, mon)
		if i == 0:
			home_pos = ((Floor11.BAYS[0] as Vector2) + (Floor11.BAYS[1] as Vector2)) * 0.5 if Trips13._bays(big) >= 2 else big.get("ufp", Vector2(-99, -99))   # B-260: a two-bay vehicle goes home centred across both bays
		for e in Network13.count_check(w):
			errors.append(e)
		var trips: Dictionary = w.sys_state.network13.trips
		var phase_of := {}
		for k in trips:
			phase_of[int(trips[k].unit_id)] = String(trips[k].phase)
			if int(trips[k].unit_id) == int(big.id):
				big_trip = int(k)
		var moving: Array = []
		for u in [big, ifv_b, ifv_a]:
			if u.is_empty():
				continue
			var p: Variant = _floor_pos(s.a, int(u.id))
			var cancelled_driving: bool = cancelled and int(u.id) == int(big.id) and not (u.get("uorder", {}) as Dictionary).is_empty()
			if p == null or (not phase_of.has(int(u.id)) and not cancelled_driving):   # B-053: a cancelled stager is measured while it drives clear
				continue
			if int(u.id) == int(big.id) and (p[1] as Vector2).distance_to(bay_start) < 0.05:
				continue   # still in its bay: parked vehicles are G12's business, only measured below
			moving.append([u, p])
		for x in moving.size():
			for y in range(x + 1, moving.size()):
				var in_zone: bool = (moving[x][1][1] as Vector2).y < 0.5 and (moving[y][1][1] as Vector2).y < 0.5
				if moving[x][1][0] == moving[y][1][0]:
					if third and x0 >= 8 and moving[x][0] != ifv_b and moving[y][0] != ifv_b:   # two vehicles leaving behind each other: NOT FIXED (B-056), not asserted
						var both: float = Trips13.body_radius(moving[x][0]) + Trips13.body_radius(moving[y][0]) - (moving[x][1][1] as Vector2).distance_to(moving[y][1][1])
						outbound_worst = maxf(outbound_worst, both)
						continue
					var need := Trips13.body_radius(moving[x][0]) + Trips13.body_radius(moving[y][0])
					var over: float = need - (moving[x][1][1] as Vector2).distance_to(moving[y][1][1])
					if in_zone:
						worst = maxf(worst, over)
					else:
						hall_worst = maxf(hall_worst, over)
		var pb: Variant = _floor_pos(s.a, int(big.id))
		var pi: Variant = _floor_pos(s.a, int(ifv_b.id))
		if pb != null and pi != null:
			if pb[0] == pi[0] and (pb[1] as Vector2).distance_to(bay_start) < 0.05:
				passed = minf(passed, (pi[1] as Vector2).distance_to(bay_start))
		var ti: Dictionary = {}
		for k in trips:
			if int(trips[k].unit_id) == int(ifv_b.id):
				ti = trips[k]
		var arriving: bool = not ti.is_empty() and (String(ti.phase) in ["at_portal", "to_bay"] or (String(ti.phase) == "in_link" and int(ti.pos) < 3000))
		if pb != null and (pb[1] as Vector2).y < 0.0 and phase_of.has(int(big.id)) and arriving:
			stage_with_arrival += 1
		if i == t_big + 1 and arriving:
			setoff_on_lane = true
		if i > maxi(t_big, t_ifv) + 2 and trips.is_empty():
			done = true
			if cancelled:   # the cancelled one drives itself clear of the lane: let it get there
				for k in 600:
					w.step()
					_watch_stager(w, [s.a, s.b], big, fa, home_pos, cancelled, mon)
			break
	var end_pos: Variant = _floor_pos(s.a, int(big.id))
	var end_clear := end_pos != null
	if end_clear:
		for v in Floor11.floor_of(s.a, big).get("vehicles", []):
			if int(v.id) != int(big.id) and v.has("ufp") and not Trips13._aboard(w).has(int(v.id)) and _hull_gap(big, v) < 0.0:
				end_clear = false
	var ifv_end: Variant = _floor_pos(s.a, int(ifv_b.id))
	var ifv_bay := ifv_end != null and Network13.trip_of(w, int(ifv_b.id)).is_empty() and Floor11.BAYS.any(func(b): return (ifv_end[1] as Vector2).distance_to(b) < 0.6)
	return {"home_reached": bool(mon.home), "end_clear": end_clear, "ifv_bay": ifv_bay, "made_way": bool(mon.made_way), "unsaid": int(mon.unsaid), "deeper": float(mon.deeper), "deeper_at": String(mon.at),
		"big_home": end_pos != null and int(end_pos[0]) == int(fa.id) and (end_pos[1] as Vector2).distance_to(home_pos) < 0.6, "big_idle": big.get("uorder", {}).is_empty(),
		"worst": worst, "hall_worst": hall_worst, "done": done, "ticks": ticks, "errors": errors, "stage_with_arrival": stage_with_arrival,
		"setoff_on_lane": setoff_on_lane, "passed_parked": passed, "cancelled": cancelled, "cancel_refusal": cancel_refusal, "refusals": refusals.filter(func(r): return r != "")}


## Sweeps `gaps` and checks every run that was accepted. Returns {runs, staged: runs where the IFV was at the mouth or on the lane while the big
## one was in the chamber, setoff: runs where the big one started with the IFV on its way in}.
func _chamber_sweep(def: String, gaps: Array, third := false, cancel_at := -1, x0 := 3) -> Dictionary:
	var out := {"runs": 0, "staged": 0, "setoff": 0, "hall": 0.0, "cancelled": 0}
	for gap in gaps:
		var r := _chamber_run(def, int(gap), third, cancel_at, x0)
		if r.has("skip"):
			continue
		var tag := "%s, x0 %d, gap %d, third %s, cancel %d" % [def, x0, int(gap), str(third), cancel_at]
		for reason in r.refusals:
			check(String(reason).begins_with("Bunker 2 has no free vehicle bay"), "%s: only a full bay may refuse a send (%s)" % [tag, String(reason)])
		if not r.refusals.is_empty():
			continue
		out.runs += 1
		out.staged += 1 if int(r.stage_with_arrival) > 0 else 0
		out.setoff += 1 if bool(r.setoff_on_lane) else 0
		out.cancelled += 1 if bool(r.cancelled) else 0
		out.hall = maxf(float(out.hall), float(r.hall_worst))
		check(float(r.worst) <= 0.0, "%s: no two bodies overlap in the chamber or on the lane (worst %.2f tiles)" % [tag, float(r.worst)])
		if x0 >= 8 and not third:   # the hall turn of A22. An arrival driving to its bay past a machine leaving its own (x0 3, or a third vehicle) is B-057, not asserted
			check(float(r.hall_worst) <= 0.0, "%s: nor in the hall in front of the door (worst %.2f tiles)" % [tag, float(r.hall_worst)])
		if bool(r.cancelled):   # orch expectation.cancelled_stager (round25: an idle hull plugging the door makes way, so the end state changed by ruling)
			check(bool(r.home_reached), "%s: the cancelled machine drove itself back to its own bay and stood idle there" % tag)
			check(bool(r.big_home) or bool(r.made_way), "%s: and it is still there, unless it made way" % tag)
			check(bool(r.big_idle) and bool(r.end_clear), "%s: at the end it is idle and stands clear of every hull" % tag)
			check(bool(r.ifv_bay), "%s: the arriving IFV reaches its bay" % tag)
			check(float(r.deeper) == INF, "%s: no G13-driven hull deepens an overlap with a standing one (%s)" % [tag, String(r.deeper_at)])
			check(int(r.unsaid) == 0, "%s: while it makes way its card says why (%d ticks without a reason; made way: %s)" % [tag, int(r.unsaid), str(r.made_way)])
		check(bool(r.done), "%s: both trips finished, no deadlock (tick %d)" % [tag, int(r.ticks)])
		check_eq(r.errors, [], "%s: count check clean" % tag)
	return out


## orch expectation.cancelled_stager: after each tick of a run with a cancel, what (1), (4) and (5) need: the cancelled machine `big` idle in its
## own bay (within 0.6 of `home`) on some tick; ticks it made way (a make-way order) with no reason on its order (its card reads wait13); and the
## deepest step a G13-driven hull on the floors of the bunkers `es` (the first is `big`'s) took into a standing one (as test_overlap13s2 _flow).
func _watch_stager(w: SimWorld, es: Array, big: Dictionary, fa: Dictionary, home: Vector2, cancelled: bool, mon: Dictionary) -> void:
	if cancelled:
		var bo: Dictionary = big.get("uorder", {})
		var bp: Variant = _floor_pos(es[0], int(big.id))
		if bp != null and int(bp[0]) == int(fa.id) and bo.is_empty() and Network13.trip_of(w, int(big.id)).is_empty() and (bp[1] as Vector2).distance_to(home) < 0.6:
			mon.home = true
		if bo.has("net13_way") or bool(bo.get(Trips13.WAY_KEY, false)):
			mon.made_way = true
			mon.unsaid = int(mon.unsaid) + (1 if String(bo.get("wait13", "")) == "" else 0)
	var now := {}
	var was: Dictionary = mon.was
	for floor in (es[0].understrike_floors as Array) + (es[1].understrike_floors as Array):
		var there: Array = (floor.get("vehicles", []) as Array).filter(func(v): return v.has("ufp") and not Trips13._aboard(w).has(int(v.id)))
		for v in there:
			var prev: Array = was.get(int(v.id), [])
			var same: bool = not prev.is_empty() and int(prev[0]) == int(floor.id) and prev[1] == v.ufp
			now[int(v.id)] = [int(floor.id), v.ufp, Trips13.g13_drive(v.get("uorder", {})) or (not prev.is_empty() and bool(prev[4])), int(prev[3]) if same else w.tick, Trips13.g13_drive(v.get("uorder", {}))]
		for x in there.size():
			for y in there.size():
				if x == y:
					continue
				var u: Dictionary = there[x]
				var v: Dictionary = there[y]
				var key := "%d/%d" % [int(u.id), int(v.id)]
				var g := _hull_gap(u, v)
				if bool(now[int(u.id)][2]) and int(now[int(u.id)][3]) == w.tick and int(now[int(v.id)][3]) < w.tick \
						and g < minf(0.0, float((mon.gaps as Dictionary).get(key, INF))) - Trips13.OVERLAP_EPS and g < float(mon.deeper):
					mon.deeper = g
					mon.at = "tick %d %s at %s into %s at %s" % [w.tick, u.def, str(u.ufp), v.def, str(v.ufp)]
				mon.gaps[key] = g
	mon.was = now


func _hull_gap(u: Dictionary, v: Dictionary) -> float:
	return Trips13._box_gap(u.ufp, float(u.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(u), v.ufp,
		float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v))


const CHAMBER_GAPS := [-300, -260, -220, -200, -160, -140, -60, 0, 100, 300, 340, 400]


func test_nothing_drives_through_a_machine_turning_in_the_chamber_and_both_trips_finish() -> void:
	var r := _chamber_sweep("a_mb_leviathan", CHAMBER_GAPS)
	check(int(r.runs) >= 9, "the sweep ran (%d runs)" % int(r.runs))
	check(int(r.staged) >= 3, "an arrival was at the mouth or on the lane while the Leviathan staged in the chamber (%d runs)" % int(r.staged))
	check(int(r.setoff) >= 3, "the Leviathan set off while an arrival was on its way in (%d runs)" % int(r.setoff))
	var atlas := _chamber_sweep("a_mb_atlas", [-200, -160, 0, 300])
	check(int(atlas.runs) >= 3, "the Atlas sweep ran (%d runs)" % int(atlas.runs))


func test_three_vehicles_through_one_portal_all_finish() -> void:
	var r := _chamber_sweep("a_mb_leviathan", [-200, -160, 0, 300], true)
	check(int(r.runs) >= 3, "three-vehicle sweep ran (%d runs)" % int(r.runs))


func test_a_stager_cancelled_while_an_arrival_waits_lets_it_in() -> void:
	for at in [10, 40, 80, 120]:
		var r := _chamber_sweep("a_mb_leviathan", [-160, -200], false, int(at))
		check(int(r.runs) >= 1, "cancel at %d: the sweep ran" % int(at))
		check(int(r.cancelled) >= 1, "cancel at %d: the cancel was accepted in %d runs" % [int(at), int(r.cancelled)])


## A22/A24 at every portal column: the chamber (x0 3..7) and the hall turn (8, 9), the Leviathan and the Atlas, two and three vehicles.
func test_a22_leviathan_at_every_portal_column_two_vehicles() -> void:
	for x0 in [4, 5, 6, 7, 8, 9]:
		var r := _chamber_sweep("a_mb_leviathan", [-200, -160, 0, 300], false, -1, x0)
		check(int(r.runs) >= 3, "x0 %d: the sweep ran (%d runs)" % [x0, int(r.runs)])
		check(int(r.staged) >= 1, "x0 %d: an arrival was at the mouth while the Leviathan staged (%d runs)" % [x0, int(r.staged)])


func test_a22_three_vehicles_at_the_hall_columns_and_the_atlas_everywhere() -> void:
	for x0 in [3, 8, 9]:
		var r := _chamber_sweep("a_mb_leviathan", [-200, 0], true, -1, x0)
		check(int(r.runs) >= 1, "three vehicles, x0 %d: ran (%d)" % [x0, int(r.runs)])
		var atlas := _chamber_sweep("a_mb_atlas", [-160, 0], false, -1, x0)
		check(int(atlas.runs) >= 1, "Atlas, x0 %d: ran (%d)" % [x0, int(atlas.runs)])
	var third := _chamber_sweep("a_mb_atlas", [-160], true, -1, 8)
	check(int(third.runs) >= 1, "Atlas with a third vehicle, x0 8: ran")


## B-053: a cancelled stager clears the lane by itself, in the chamber (x0 3) and the hall (x0 8, 9), and the arrival then comes in.
func test_a_cancelled_stager_clears_the_lane_at_every_hall_and_chamber_column() -> void:
	for x0 in [3, 8, 9]:
		for at in [40, 120]:
			var r := _chamber_sweep("a_mb_leviathan", [-160, -200], false, at, x0)
			check(int(r.cancelled) >= 1, "x0 %d, cancel at %d: accepted in %d runs" % [x0, at, int(r.cancelled)])


# ---------------------------------------------------------------- B-036, A23: a vehicle in a link whose ends are both captured
const TRAPPED := "Both ends of the tunnel are in enemy hands."


## A match whose side 1 is of `kind` from the start (a faction changed mid-match would leave its per-faction state out of a save).
func _trapped_fixture(kind: String, lined: bool) -> Dictionary:
	var cfg := SimWorld.default_config()
	cfg.network13 = true
	cfg.sides[1].ai = false
	cfg.sides[1].faction = kind
	var w := SimWorld.new_match(cfg)
	var s := _pair(w)
	if s.is_empty():
		return {}
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	link.owner = 0   # bored by side 0, as Links13 writes it
	link.lined = lined
	var third := _bunker(w, false)   # side 0 keeps one more bunker, where the Cancel order can be issued
	var events: Array = []
	var errors: Array = []
	var tid := int(_start(w, s, events, errors))
	return {"w": w, "s": s, "link": link, "third": third, "events": events, "errors": errors, "tid": tid}


func _start(w: SimWorld, s: Dictionary, events: Array, errors: Array) -> int:
	w.submit(_send(w, s.a, s.ifv, s.b))
	_step(w, events, errors)
	return int(_only_trip(w).get("id", -1))


func _drain(w: SimWorld, events: Array, errors: Array, limit := 3000) -> void:
	for i in limit:
		if w.sys_state.network13.trips.is_empty():
			return
		_step(w, events, errors)


func _in_link_at(f: Dictionary, permille: int) -> bool:
	for i in 1200:
		var trip: Dictionary = f.w.sys_state.network13.trips.get(f.tid, {})
		if not trip.is_empty() and String(trip.phase) == "in_link" and int(trip.pos) * 1000 >= LENGTH * 1000 * permille:
			return true
		_step(f.w, f.events, f.errors)
	return false


## Both ends go to side 1 while the vehicle is inside.
func _capture_both(f: Dictionary) -> void:
	f.s.a.owner = 1
	f.s.b.owner = 1


func _waiting_with(events: Array, words: String) -> int:
	return _events(events, "Network13TripWaiting").filter(func(ev): return String(ev.reason) == words).size()


func _check_trapped(kind: String, lined: bool) -> Dictionary:
	var tag := "%s captor, %s link" % [kind, "lined" if lined else "unlined"]
	var f := _trapped_fixture(kind, lined)
	if not check(not f.is_empty() and int(f.tid) >= 0, "%s: fixture" % tag):
		return {}
	if not check(_in_link_at(f, 300), "%s: in the link" % tag):
		return {}
	var w: SimWorld = f.w
	var before := w.events.size()
	_capture_both(f)
	for i in 80:
		_step(w, f.events, f.errors)
	var trip: Dictionary = w.sys_state.network13.trips.get(int(f.tid), {})
	if not check(not trip.is_empty(), "%s: the trip is still there" % tag):
		return {}
	check_eq(String(trip.phase), "held", "%s: it stands still" % tag)
	var pos := int(trip.pos)
	for i in 1500:
		_step(w, f.events, f.errors)
	trip = w.sys_state.network13.trips.get(int(f.tid), {})
	check(not trip.is_empty(), "%s: still in the link 1500 ticks on" % tag)
	check_eq(int(trip.get("pos", -1)), pos, "%s: it did not move" % tag)
	check_eq(String(trip.get("phase", "")), "held", "%s: still held" % tag)
	check_eq(String(trip.get("reason", "")), TRAPPED, "%s: its reason" % tag)
	check_eq(_waiting_with(f.events, TRAPPED), 1, "%s: said once" % tag)
	check_eq(f.errors, [], "%s: count_check is empty on every tick" % tag)
	check_eq(Network13.count_check(w), [], "%s: count_check now" % tag)
	var pop := {0: 0, 1: 0}
	Network13.add_transit_population(w, pop)
	check_eq(pop, {0: 3, 1: 0}, "%s: it still counts once, for its own side" % tag)
	check(trip.get("reserve", {}).is_empty(), "%s: it holds no bay" % tag)
	check(not f.third.is_empty(), "%s: side 0 has a third bunker" % tag)
	check_eq(w.preview_command(_cancel(f.third, int(f.tid))), TRAPPED, "%s: cancel is refused with the true reason" % tag)
	var via: int = Network13.cancel_via(w, trip)
	check_eq(via, int(f.third.id), "%s: the Network page issues the cancel from a bunker the side still holds" % tag)
	check_eq(w.preview_command(_cancel(w.entities[via], int(f.tid))), TRAPPED, "%s: and gets the same reason" % tag)
	var link: Dictionary = f.link
	check(not Links13.usable(w, link), "%s: the captured link is not usable" % tag)
	check_eq(Trips13.find_route(w, int(f.s.b.id), int(f.s.a.id)), [], "%s: the captor has no route" % tag)
	check_eq(Trips13.find_route(w, int(f.s.a.id), int(f.s.b.id)), [], "%s: nor the other way" % tag)
	var v := Understrike.park_practice_vehicle(w, f.s.a, f.s.a.understrike_floors[1], "ifv")
	var send := {"type": "network13_send_vehicle", "issuer": 1, "building_id": int(f.s.a.id), "vehicle_id": int(v.get("id", -1)), "to_bunker": int(f.s.b.id)}
	var refused := w.preview_command(send)
	check(refused != "", "%s: the captor's send is refused (%s)" % [tag, refused])
	if kind == "human_a":
		check_eq(refused, "That tunnel was bored by another side: a capture does not hand over its link.", "%s: with the true reason" % tag)
	check_eq(_events(f.events, "Network13TripEnded").size(), 0, "%s: the trip did not end" % tag)
	return f


func test_both_ends_captured_by_another_human_a_side_unlined() -> void:
	_check_trapped("human_a", false)


func test_both_ends_captured_by_another_human_a_side_lined() -> void:
	_check_trapped("human_a", true)


func test_both_ends_captured_by_a_machine_side_unlined() -> void:
	_check_trapped("machine", false)


func test_both_ends_captured_by_a_machine_side_lined() -> void:
	_check_trapped("machine", true)


## One end retaken: the vehicle drives to it (the destination first) and settles by the old rules.
func _retake(kind: String, lined: bool, end: String) -> void:
	var tag := "%s, %s, retaken %s" % [kind, "lined" if lined else "unlined", end]
	var f := _trapped_fixture(kind, lined)
	if not check(not f.is_empty() and _in_link_at(f, 300), "%s: fixture" % tag):
		return
	var w: SimWorld = f.w
	_capture_both(f)
	for i in 200:
		_step(w, f.events, f.errors)
	check_eq(String(w.sys_state.network13.trips[int(f.tid)].phase), "held", "%s: trapped first" % tag)
	f.s[end].owner = 0
	_drain(w, f.events, f.errors)
	check(w.sys_state.network13.trips.is_empty(), "%s: the trip ended" % tag)
	var home: Dictionary = f.s[end]
	check(_in_vehicles(home, int(f.s.ifv.id)), "%s: parked in the retaken bunker" % tag)
	check_eq(f.errors, [], "%s: count_check is empty on every tick" % tag)
	check_eq(Network13.count_check(w), [], "%s: count_check after" % tag)


func test_retaking_the_destination_lets_the_vehicle_drive_out_and_park() -> void:
	_retake("human_a", false, "b")
	_retake("machine", true, "b")


func test_retaking_the_origin_lets_the_vehicle_drive_back_and_park() -> void:
	_retake("human_a", true, "a")
	_retake("machine", false, "a")


func _save_trapped(kind: String, lined: bool) -> void:
	var tag := "%s, %s" % [kind, "lined" if lined else "unlined"]
	var f := _trapped_fixture(kind, lined)
	if not check(not f.is_empty() and _in_link_at(f, 300), "%s: fixture" % tag):
		return
	var w: SimWorld = f.w
	_capture_both(f)
	for i in 100:
		_step(w, f.events, f.errors)
	var path := "user://trips13-trapped-%s-%s.sav" % [kind, lined]
	check_eq(SaveSystem.save(w, path), "", "%s: save" % tag)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % tag):
		return
	var before: Dictionary = w.sys_state.network13.trips[int(f.tid)]
	check(bool(before.get("trapped", false)), "%s: the trip is marked trapped (it does not shuttle)" % tag)
	check_eq(String(before.reason), TRAPPED, "%s: and says so" % tag)
	var pos_before := int(before.pos)
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % tag)
	for step in [1, 40, 400, 800]:
		w.run_ticks(step)
		loaded.run_ticks(step)
		check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash %d ticks on" % [tag, step])
	check_eq(String(loaded.sys_state.network13.trips[int(f.tid)].phase), "held", "%s: still trapped after load" % tag)
	check(bool(loaded.sys_state.network13.trips[int(f.tid)].get("trapped", false)), "%s: still marked trapped after load" % tag)
	check_eq(int(loaded.sys_state.network13.trips[int(f.tid)].pos), pos_before, "%s: it never moved in 1241 ticks" % tag)
	check_eq(_events(f.events, "Network13TripReturning").size(), 0, "%s: it never turned back" % tag)
	check_eq(Network13.count_check(loaded), [], "%s: consistent" % tag)
	loaded.entities[int(f.s.b.id)].owner = 0   # a loaded trapped vehicle must still be freed
	var back: SimWorld = loaded
	back.run_ticks(3000)
	check(back.sys_state.network13.trips.is_empty(), "%s: a loaded trapped vehicle drives out once an end is retaken" % tag)
	check_eq(Network13.count_check(back), [], "%s: consistent after it drove out" % tag)


func test_save_and_load_while_trapped() -> void:
	for kind in ["human_a", "machine"]:
		for lined in [false, true]:
			_save_trapped(kind, lined)


# ---------------------------------------------------------------- A24: raided floor, one end destroyed, lane clearing, wording
const ONE_DEAD := "One end of the tunnel was destroyed and the other is in enemy hands."


func _raid(floor: Dictionary) -> void:
	floor.raid = {"owner": 1, "strength": 2, "pressure": 0}


## B-051: the trip stands at a portal mouth (constructed as _at_end / _settle leave it) while that bunker's portal floor is raided.
func _raided_mouth(arriving: bool) -> void:
	var tag := "arriving at its destination" if arriving else "back at its origin"
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "%s: fixture" % tag):
		return
	var w: SimWorld = f.w
	var trip: Dictionary = w.sys_state.network13.trips[int(f.tid)]
	var home: Dictionary = f.s.b if arriving else f.s.a
	trip.portal = int(f.s.pb) if arriving else int(f.s.pa)
	trip.pos = LENGTH * 1000 if arriving else 0
	trip.dir = 1 if arriving else -1
	trip.phase = "at_portal"
	if arriving:
		trip.arriving = true
	_raid(home.understrike_floors[0])
	var out := false
	for i in 120:
		_step(w, f.events, f.errors)
		out = out or _in_vehicles(home, int(f.s.ifv.id))
	check(not out, "%s: it never came out onto the raided floor" % tag)
	var t: Dictionary = w.sys_state.network13.trips.get(int(f.tid), {})
	check_eq(String(t.get("phase", "")), "at_portal", "%s: still at the portal" % tag)
	check(String(t.get("reason", "")).begins_with("Waiting at the portal: B1 of ") and String(t.get("reason", "")).ends_with("is held by the enemy."), "%s: with a true reason (%s)" % [tag, String(t.get("reason", ""))])
	check_eq(f.errors, [], "%s: count_check empty every tick" % tag)
	home.understrike_floors[0].erase("raid")
	_drain(w, f.events, f.errors)
	check(w.sys_state.network13.trips.is_empty(), "%s: the trip ended once the raid was over" % tag)
	check(_in_vehicles(f.s.b, int(f.s.ifv.id)), "%s: parked at its destination" % tag)
	check_eq(f.errors, [], "%s: count_check empty to the end" % tag)


func test_b051_an_arrival_waits_at_the_mouth_while_its_portal_floor_is_raided() -> void:
	_raided_mouth(true)


func test_b051_a_vehicle_back_at_its_origin_waits_while_that_floor_is_raided() -> void:
	_raided_mouth(false)


## B-052: one end destroyed, the other captured.
func _dead_and_captured(captured: String, destroyed: String) -> void:
	var tag := "%s captured, %s destroyed" % [captured, destroyed]
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "%s: fixture" % tag):
		return
	var w: SimWorld = f.w
	f.s[captured].owner = 1
	w.destroy(int(f.s[destroyed].id), "test", 1)
	for i in 80:
		_step(w, f.events, f.errors)
	var trip: Dictionary = w.sys_state.network13.trips.get(int(f.tid), {})
	if not check(not trip.is_empty(), "%s: the trip is still there" % tag):
		return
	var pos := int(trip.pos)
	for i in 1500:
		_step(w, f.events, f.errors)
	trip = w.sys_state.network13.trips.get(int(f.tid), {})
	check(not trip.is_empty(), "%s: still there 1500 ticks on" % tag)
	check_eq([String(trip.get("phase", "")), int(trip.get("pos", -1))], ["held", pos], "%s: stands still" % tag)
	check_eq(String(trip.get("reason", "")), ONE_DEAD, "%s: says what is true" % tag)
	check_eq(_waiting_with(f.events, ONE_DEAD), 1, "%s: said once" % tag)
	check_eq(_events(f.events, "Network13TripReturning").size(), 0, "%s: it does not shuttle" % tag)
	check_eq(_events(f.events, "Network13TripEnded").size(), 0, "%s: the trip did not end" % tag)
	var via: int = Network13.cancel_via(w, trip)
	check_eq(w.preview_command(_cancel(w.entities[via], int(f.tid))), ONE_DEAD, "%s: cancel is refused with that reason" % tag)
	check_eq(f.errors, [], "%s: count_check empty every tick" % tag)
	f.s[captured].owner = 0
	_drain(w, f.events, f.errors)
	check(w.sys_state.network13.trips.is_empty(), "%s: it leaves by the end that is retaken" % tag)
	check(_in_vehicles(f.s[captured], int(f.s.ifv.id)), "%s: and parks there" % tag)
	check_eq(f.errors, [], "%s: count_check empty to the end" % tag)


func test_b052_destination_captured_origin_destroyed() -> void:
	_dead_and_captured("b", "a")


func test_b052_origin_captured_destination_destroyed() -> void:
	_dead_and_captured("a", "b")


func test_b052_the_captured_end_destroyed_too_strands_the_vehicle() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	f.s.b.owner = 1
	w.destroy(int(f.s.a.id), "test", 1)
	for i in 60:
		_step(w, f.events, f.errors)
	check_eq(String(w.sys_state.network13.trips[int(f.tid)].phase), "held", "trapped first")
	w.destroy(int(f.s.b.id), "test", 1)
	f.events.append_array(w.events)   # emitted outside a step
	for i in 60:
		_step(w, f.events, f.errors)
	check(w.sys_state.network13.trips.is_empty(), "both ends destroyed: the link-gone result stands")
	var ended := _events(f.events, "Network13TripEnded")
	check_eq(ended.size(), 1, "one ending")
	check_eq(String(ended[0].result) if not ended.is_empty() else "", "lost", "lost in the link")
	check_eq(f.errors, [], "count_check empty every tick")


## A trapped vehicle: the link collapses, or its side is defeated.
func test_a_link_collapse_while_a_vehicle_is_trapped() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	_capture_both(f)
	for i in 100:
		_step(w, f.events, f.errors)
	Links13.damage(w, int(f.s.lid), 100000, "test")
	for i in 1200:
		_step(w, f.events, f.errors)
	check_eq(String(f.link.state), "collapsed", "the link collapsed")
	var trip: Dictionary = w.sys_state.network13.trips.get(int(f.tid), {})
	check(not trip.is_empty() and String(trip.phase) == "held" and String(trip.reason) == TRAPPED, "it stays where it is and says why")
	check_eq(f.errors, [], "count_check empty every tick")
	check_eq(Network13.count_check(w), [], "and now")


func test_the_side_of_a_trapped_vehicle_is_defeated() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	_capture_both(f)
	for i in 100:
		_step(w, f.events, f.errors)
	preload("res://sim/systems/victory.gd").eliminate_side(w, 0)
	for i in 1500:
		_step(w, f.events, f.errors)
	check(bool(w.match_state.get("ended", false)) and int(w.match_state.get("winner", -9)) == 1, "the captor wins as it would without the vehicle")
	check(w.sys_state.network13.trips.has(int(f.tid)) and String(w.sys_state.network13.trips[int(f.tid)].phase) == "held", "the vehicle stands still")
	check_eq(f.errors, [], "count_check empty every tick")


## A captor holding an end orders on a link it did not bore: refused with the true reason.
func test_a_captor_cannot_line_reopen_or_resume_a_link_it_did_not_bore() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	var link: Dictionary = f.link
	var lid := int(f.s.lid)
	var atlas := Understrike.park_practice_vehicle(w, f.s.b, f.s.b.understrike_floors[0], "a_mb_atlas")
	for fid in [0, 1]:
		w.factions[fid].stock["ore"] = 5000
		w.factions[fid].stock["credits"] = 5000
		w.factions[fid].stock["timber"] = 500
	var line := {"type": "network13_line_link", "issuer": 1, "building_id": int(f.s.b.id), "link_id": lid, "vehicle_id": int(atlas.id)}
	var reopen := {"type": "network13_reopen_link", "issuer": 1, "building_id": int(f.s.b.id), "link_id": lid}
	var resume := {"type": "network13_connect", "issuer": 1, "building_id": int(f.s.b.id), "portal_id": int(f.s.pb), "vehicle_id": int(atlas.id)}
	var own := "That tunnel was bored by another side: a capture does not hand over its link."
	_capture_both(f)
	check_eq(w.preview_command(line), own, "line from a captured end")
	link.state = "blocked"
	check_eq(w.preview_command(reopen), own, "reopen a blocked link")
	link.state = "collapsed"
	check_eq(w.preview_command(reopen), own, "reopen a collapsed link")
	link.state = "boring"
	link.bore = {"from": int(f.s.pb), "borer": -1, "done": 3, "ticks": 5, "pause": "Paused: x"}
	check_eq(w.preview_command(resume), own, "resume a bore")
	link.state = "open"
	link.erase("bore")
	f.s.a.owner = 0
	f.s.b.owner = 0
	line.issuer = 0
	check_eq(w.preview_command(line), "", "control: the side that bored it may line it")


## B-054: a vehicle that waited for a bay at its own destination ends as arrived, not returned.
func test_turned_back_is_false_for_a_vehicle_that_waited_for_a_bay_at_its_destination() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	var trip: Dictionary = w.sys_state.network13.trips[int(f.tid)]
	Trips13._release(w, trip)
	var filler: Array = []
	for floor in f.s.b.understrike_floors:
		for k in 4:
			var v := Understrike.park_practice_vehicle(w, f.s.b, floor, "ifv")
			if not v.is_empty():
				filler.append([floor, v])
	trip.portal = int(f.s.pb)
	trip.pos = 20000
	trip.phase = "at_portal"
	for i in 120:
		_step(w, f.events, f.errors)
	check(String(w.sys_state.network13.trips[int(f.tid)].get("reason", "")).begins_with("Waiting at the portal: no free bay"), "it waits for a bay (%s)" % String(w.sys_state.network13.trips[int(f.tid)].get("reason", "")))
	for pair in filler:
		(pair[0].vehicles as Array).erase(pair[1])
	_drain(w, f.events, f.errors)
	check_eq(_events(f.events, "Network13TripArrived").size(), 1, "it ended as arrived")
	check_eq(_events(f.events, "Network13TripEnded").size(), 0, "not as returned")
	check_eq(_events(f.events, "Network13TripReturning").size(), 0, "and never 'turned back'")
	check_eq(f.errors, [], "count_check empty every tick")


## B-055: wording.
func test_b055_a_raided_floor_is_named_as_raided_not_as_full() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	s.a.understrike_floors[0].vehicles.erase(s.ifv)
	var lev := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "a_mb_leviathan")
	var plain := Network13.bay_refusal(w, int(s.b.id), int(s.b.understrike_floors[0].id), lev)
	check_eq(plain, "", "control: a free portal floor takes it")
	_raid(s.b.understrike_floors[0])
	var raided := Network13.bay_refusal(w, int(s.b.id), int(s.b.understrike_floors[0].id), lev)
	check(raided.contains("is held by the enemy") and not raided.contains("no free vehicle bay"), "raided, not full: %s" % raided)


func test_b055_the_ended_trip_says_when_both_bunkers_were_taken() -> void:
	for both in [true, false]:
		var f := _trapped_fixture("human_a", false)
		if not check(not f.is_empty(), "fixture"):
			return
		var w: SimWorld = f.w
		f.s.b.owner = 1
		if both:
			f.s.a.owner = 1
		for i in 1500:
			if w.sys_state.network13.trips.is_empty():
				break
			_step(w, f.events, f.errors)
		var ended := _events(f.events, "Network13TripEnded")
		check_eq(ended.size(), 1, "both %s: one ending" % str(both))
		var reason := String(ended[0].reason) if not ended.is_empty() else ""
		if both:
			check(reason.begins_with("Both bunkers were taken by the enemy:"), "both taken: %s" % reason)
		else:
			check(reason.begins_with("The link to ") and reason.ends_with("held by the enemy."), "one taken: %s" % reason)


## B-053: an idle vehicle standing in the chamber is sent home by an arrival, not driven through, not left to block it.
func _idle_in_chamber(def: String) -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "%s: fixture" % def):
		return
	var fa: Dictionary = s.a.understrike_floors[0]
	fa.vehicles.erase(s.ifv)
	var idle := Understrike.park_practice_vehicle(w, s.a, fa, def)
	var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[1], "ifv")
	w.step()
	var home: Vector2 = ((Floor11.BAYS[0] as Vector2) + (Floor11.BAYS[1] as Vector2)) * 0.5 if Trips13._bays(idle) >= 2 else idle.ufp   # B-260: centred across both bays
	idle.ufp = Links13.eye(w, int(s.pa)) + Vector2(0, 2.0)
	w.submit(_send(w, s.b, ifv_b, s.a))
	var events: Array = []
	var errors: Array = []
	for i in 3000:
		_step(w, events, errors)
		if w.sys_state.network13.trips.is_empty():
			break
	check(w.sys_state.network13.trips.is_empty(), "%s: the arrival got in (no deadlock)" % def)
	check(_waiting_with(events, "Waiting at the portal: the %s is turning in front of it." % Trips13._unit_name(idle)) >= 1, "%s: it waited with a reason" % def)
	for k in 400:
		w.step()
	check((idle.ufp as Vector2).distance_to(home) < 0.6 and (idle.get("uorder", {}) as Dictionary).is_empty(), "%s: the idle machine went home (%s)" % [def, str(idle.ufp)])
	check_eq(errors, [], "%s: count_check empty every tick" % def)


func test_an_idle_ifv_standing_in_the_chamber_is_sent_home() -> void:
	_idle_in_chamber("ifv")


func test_an_idle_leviathan_standing_in_the_chamber_is_sent_home_to_its_two_bays() -> void:
	_idle_in_chamber("a_mb_leviathan")


# ---------------------------------------------------------------- save and load at every new waiting state (equal hashes)
func _save_eq(w: SimWorld, tag: String) -> void:
	var path := "user://trips13-wait-%s.sav" % tag.replace(" ", "-")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % tag)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % tag):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % tag)
	for step in [1, 20, 400, 1200]:
		w.run_ticks(step)
		loaded.run_ticks(step)
		check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash %d ticks on" % [tag, step])
	check_eq(Network13.count_check(loaded), [], "%s: consistent" % tag)
	check_eq(w.sys_state.network13.trips.size(), loaded.sys_state.network13.trips.size(), "%s: same trips" % tag)


func test_save_and_load_while_waiting_at_a_raided_mouth() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	var trip: Dictionary = w.sys_state.network13.trips[int(f.tid)]
	trip.portal = int(f.s.pb)
	trip.pos = LENGTH * 1000
	trip.phase = "at_portal"
	trip.arriving = true
	_raid(f.s.b.understrike_floors[0])
	for i in 60:
		_step(w, f.events, f.errors)
	check(String(w.sys_state.network13.trips[int(f.tid)].reason).ends_with("is held by the enemy."), "it waits at the raided mouth")
	_save_eq(w, "raided mouth")


func test_save_and_load_while_one_end_is_destroyed_and_the_other_captured() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty() and _in_link_at(f, 300), "fixture"):
		return
	var w: SimWorld = f.w
	f.s.b.owner = 1
	w.destroy(int(f.s.a.id), "test", 1)
	for i in 100:
		_step(w, f.events, f.errors)
	check_eq(String(w.sys_state.network13.trips[int(f.tid)].reason), ONE_DEAD, "it stands trapped")
	_save_eq(w, "dead and captured")


func test_save_and_load_during_a_lane_wait_and_while_an_idle_machine_drives_clear() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var fa: Dictionary = s.a.understrike_floors[0]
	fa.vehicles.erase(s.ifv)
	var big := Understrike.park_practice_vehicle(w, s.a, fa, "a_mb_leviathan")
	var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[1], "ifv")
	w.submit(_send(w, s.a, big, s.b))
	var saved := 0
	for i in 3000:
		if i == 300:
			w.submit(_send(w, s.b, ifv_b, s.a))
		w.step()
		var waiting := false
		for k in w.sys_state.network13.trips:
			waiting = waiting or _plain_words(String(w.sys_state.network13.trips[k].get("reason", ""))).begins_with("Waiting at the portal: a vehicle is turning")
		if waiting:
			saved += 1
			_save_eq(w, "lane wait")
			break
	check_eq(saved, 1, "a lane wait was reached and saved")
	var w2 := _world()
	var s2 := _pair(w2)
	var fa2: Dictionary = s2.a.understrike_floors[0]
	var idle: Dictionary = s2.ifv
	w2.step()
	idle.ufp = Links13.eye(w2, int(s2.pa)) + Vector2(0, 2.0)
	var ifv2 := Understrike.park_practice_vehicle(w2, s2.b, s2.b.understrike_floors[1], "ifv")
	w2.submit(_send(w2, s2.b, ifv2, s2.a))
	var seen := false
	for i in 3000:
		w2.step()
		if (idle.get("uorder", {}) as Dictionary).has("net13_clear"):
			seen = true
			_save_eq(w2, "driving clear")
			break
	check(seen, "an idle machine in the lane was sent home and saved while it drove")


# ---------------------------------------------------------------- A25 (B-056, B-057): trip vehicles do not drive through each other
const A25_WAIT := "Waiting: another vehicle is driving across the hall."
const A25_WAIT_PORTAL := "Waiting at the portal: another vehicle is driving across the hall."
## B-098 (dbg1): the same waits while the vehicle it yields to stands or waits and goes first (the words must be true).
const A25_WAIT_FIRST := "Waiting: another vehicle goes first across the hall."
const A25_WAIT_PORTAL_FIRST := "Waiting at the portal: another vehicle goes first across the hall."


## B-325 (orch round26, round26b): the waiting sentences name the vehicle ("Waiting: the Atlas goes first across the hall."). The sentence with the name put back
## to the old general words, so every check on them stays as it was; a sentence that names none stays "unnamed" and matches nothing. The whole
## sentences with the name are checked in test_overlap13s2 (test_words_at_the_mouth_name_the_vehicle).
const PLAIN_TAILS := {" is driving across the hall.": "another vehicle", " goes first across the hall.": "another vehicle", " is in the mouth.": "another vehicle",
	" is turning in front of it.": "a vehicle", " is working at the mouth.": "a borer", " is coming out of the portal.": "a vehicle",
	" is standing at the portal eye.": "a vehicle", " is driving clear of the portal eye.": "a vehicle", " is driving by the portal eye.": "a vehicle"}


func _plain_words(why: String) -> String:
	for tail in PLAIN_TAILS:
		for lead in ["Waiting: ", "Waiting at the portal: "]:
			if why.begins_with(lead) and why.ends_with(tail):
				return lead + String(PLAIN_TAILS[tail]) + tail if why.begins_with(lead + "the ") and why.length() > (lead + "the " + tail).length() else "unnamed: " + why
	return why
const A25_EPS := 0.001


## Runs `specs` on a fresh pair of bunkers with the portals at `x0` and measures what the trip vehicles do on both portal floors (B1). A spec:
## {side "a"|"b", floor 0..2, def, p: tick it is parked (default 0), s: tick it is sent (default p), to: stays out of the other bunker's
## count}. Every vehicle goes to the other bunker. Returns {worst: the deepest two vehicles that BOTH moved in one tick got into each other (tiles),
## worst_at, done, ticks, errors, refused, both_moving: ticks with two vehicles moving at once, ids}. `stop_on_wait`: stops the run, with the
## world, at the first A25 waiting reason (for the save tests).
func _hall_run(specs: Array, x0: int, stop_on_wait := false, limit := 6000, watch := Callable()) -> Dictionary:
	var w := _world()
	var s := _pair(w, x0)
	if s.is_empty():
		return {"skip": true}
	s.a.understrike_floors[0].vehicles.erase(s.ifv)
	var units: Array = []   # [{spec, unit, sent}]
	var errors: Array = []
	var refused: Array = []
	for spec in specs:
		units.append({"spec": spec, "unit": {}, "sent": false})
	var prev := {}
	var worst := -99.0
	var worst_at := ""
	var both_moving := 0
	var ticks := 0
	var done := false
	var waited := false
	for i in limit:
		for u in units:   # every park of this tick first, so a send sees the bays the others hold
			var spec: Dictionary = u.spec
			var side: Dictionary = s.a if String(spec.side) == "a" else s.b
			var until := int(spec.get("until", spec.get("p", 0)))   # "until": it parks at the first tick from "p" with a free bay, by then
			if i >= int(spec.get("p", 0)) and i <= until and u.unit.is_empty():
				u.unit = Understrike.park_practice_vehicle(w, side, side.understrike_floors[int(spec.get("floor", 0))], String(spec.def))
				if not u.unit.is_empty():
					u.at = i
				elif i == until:
					refused.append("park %s at %d" % [spec.def, i])
		for u in units:
			var spec: Dictionary = u.spec
			var side: Dictionary = s.a if String(spec.side) == "a" else s.b
			var other: Dictionary = s.b if String(spec.side) == "a" else s.a
			if i == int(spec.get("s", u.get("at", spec.get("p", 0)))) and not u.unit.is_empty() and not u.sent:
				u.sent = true
				var why := w.preview_command(_send(w, side, u.unit, other))
				if why != "":
					refused.append("%s at %d: %s" % [spec.def, i, why])
				w.submit(_send(w, side, u.unit, other))
		w.step()
		ticks = i
		if watch.is_valid():
			watch.call(w, s)
		for e in Network13.count_check(w):
			errors.append("tick %d: %s" % [w.tick, e])
		var moving: Array = []
		for u in units:
			if u.unit.is_empty():
				continue
			var p: Variant = _floor_pos(s.a, int(u.unit.id))
			var bunker := 0
			if p == null:
				p = _floor_pos(s.b, int(u.unit.id))
				bunker = 1
			if p == null or int(p[0]) != int((s.a if bunker == 0 else s.b).understrike_floors[0].id):
				prev.erase(int(u.unit.id))
				continue
			var at: Vector2 = p[1]
			if prev.has(int(u.unit.id)) and (prev[int(u.unit.id)] as Array)[0] == bunker and (prev[int(u.unit.id)] as Array)[1] != at:
				moving.append([u.unit, bunker, at])
			prev[int(u.unit.id)] = [bunker, at]
		if moving.size() >= 2:
			both_moving += 1
		for x in moving.size():
			for y in range(x + 1, moving.size()):
				if moving[x][1] != moving[y][1]:
					continue
				var over: float = Trips13.body_radius(moving[x][0]) + Trips13.body_radius(moving[y][0]) - (moving[x][2] as Vector2).distance_to(moving[y][2])
				if over > worst:
					worst = over
					worst_at = "tick %d %s/%s at %s %s" % [i, moving[x][0].def, moving[y][0].def, str(moving[x][2]), str(moving[y][2])]
		if stop_on_wait:
			for k in w.sys_state.network13.trips:
				var r := String(w.sys_state.network13.trips[k].get("reason", ""))
				waited = waited or _plain_words(r) in [A25_WAIT, A25_WAIT_PORTAL, A25_WAIT_FIRST, A25_WAIT_PORTAL_FIRST]
			if waited:
				break
		var all_sent := units.all(func(u): return u.sent or (u.unit.is_empty() and i > int(u.spec.get("s", u.spec.get("p", 0)))))
		if all_sent and w.sys_state.network13.trips.is_empty():
			done = true
			break
	return {"w": w, "s": s, "worst": worst, "worst_at": worst_at, "done": done, "ticks": ticks, "errors": errors, "refused": refused,
		"both_moving": both_moving, "waited": waited, "units": units}


func _a25_check(tag: String, specs: Array, x0: int, watch := Callable()) -> Dictionary:
	var r := _hall_run(specs, x0, false, 6000, watch)
	if not check(not r.has("skip"), "%s: fixture" % tag):
		return r
	check_eq(r.refused, [], "%s: every park and send accepted" % tag)
	check(r.done, "%s: every vehicle got to its bay (no vehicle waits for ever), %d ticks" % [tag, r.ticks])
	check_eq(r.errors, [], "%s: count_check empty every tick" % tag)
	check(float(r.worst) <= A25_EPS, "%s: no two moving vehicles touch (worst %.2f tiles, %s)" % [tag, float(r.worst), r.worst_at])
	return r


func test_a25_two_vehicles_at_every_portal_column_both_directions() -> void:
	for x0 in range(3, 10):
		_a25_check("L+ifv x0 %d" % x0, [{"side": "a", "def": "a_mb_leviathan", "s": 200}, {"side": "b", "def": "ifv"}], x0)
		_a25_check("ifv+ifv x0 %d" % x0, [{"side": "a", "def": "ifv"}, {"side": "b", "def": "a_mb_atlas"}], x0)


func test_a25_two_leave_one_portal_one_after_the_other() -> void:
	for x0 in [3, 5, 7, 8, 9]:
		_a25_check("atlas then ifv x0 %d" % x0, [{"side": "a", "def": "a_mb_atlas"}, {"side": "a", "def": "ifv", "s": 20}], x0)
		_a25_check("leviathan then ifv x0 %d" % x0, [{"side": "a", "def": "a_mb_leviathan", "s": 250}, {"side": "b", "def": "ifv"},
			{"side": "b", "def": "a_mb_badger"}], x0)


func test_a25_three_vehicles_mixed_size_leaving_and_arriving_together() -> void:
	for x0 in [3, 4, 6, 8, 9]:
		_a25_check("three x0 %d" % x0, [{"side": "a", "def": "a_mb_leviathan", "s": 250}, {"side": "b", "def": "ifv"}, {"side": "b", "def": "a_mb_atlas", "s": 10}], x0)


func _five(x0: int, tag: String) -> Dictionary:
	return _a25_check("five %s x0 %d" % [tag, x0], [{"side": "a", "def": "a_mb_leviathan", "s": 350}, {"side": "b", "def": "ifv"}, {"side": "b", "def": "a_mb_atlas", "s": 5},
		{"side": "a", "def": "a_mb_badger", "p": 700, "until": 1500}, {"side": "b", "def": "a_mb_striker", "p": 130}], x0)


func test_a25_five_vehicles_mixed_size_full_bays_both_directions() -> void:
	for x0 in [3, 6, 8, 9]:
		_five(x0, "full")


## s2-dbg50: the Leviathan makes way for the arriving Atlas when the player sends it (`stop`: the player stops it half way first). {r, seen: what was looked at}.
func _sent_while_making_way(stop: bool) -> Dictionary:
	var seen := {"sent": false, "way": [], "words": {}, "ended": []}
	var watch := func(w: SimWorld, s: Dictionary) -> void:
		var big: Dictionary = {}
		for v in s.a.understrike_floors[0].get("vehicles", []):
			if String(v.def) == "a_mb_leviathan":
				big = v
		for ev in w.events:
			if String(ev.type) == "Network13TripEnded":
				seen.ended.append(String(ev.reason))
		if big.is_empty():
			return
		var order: Dictionary = big.get("uorder", {})
		if not seen.has("go") and bool(order.get(Trips13.WAY_KEY, false)) and (big.ufp as Vector2).x > 9.4:
			seen.go = w.tick
			if stop:
				w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(big.id)], "order": "stop"})
			else:
				seen.target = order.target
				w.submit(_send(w, s.a, big, s.b))
		elif seen.has("go") and not seen.sent:
			seen.sent = true
			if stop:
				w.submit(_send(w, s.a, big, s.b))
			else:
				seen.way = [order.get("target"), int(order.get("net13_way", -1)) == int(Network13.trip_of(w, int(big.id)).get("id", -2))]
		var trip: Dictionary = Network13.trip_of(w, int(big.id))
		if not trip.is_empty() and String(trip.phase) == "to_portal":
			seen.words[String(trip.reason)] = true
	seen.r = _hall_run([{"side": "a", "def": "a_mb_leviathan", "s": 99999}, {"side": "b", "def": "ifv"}, {"side": "b", "def": "a_mb_atlas", "s": 5}, {"side": "b", "def": "a_mb_striker", "p": 130}],
		3, false, 1500, watch)
	return seen


## s2-dbg50: a vehicle sent while it makes way drives that way to its end: it does not stop in the way of the one it makes way for, and its trip stands.
func test_a_send_does_not_stop_a_vehicle_that_makes_way() -> void:
	var seen := _sent_while_making_way(false)
	if not check(seen.sent, "it was sent while it made way"):
		return
	check_eq(seen.way, [seen.target, true], "the drive goes on, now as that of its queued trip")
	check_eq(seen.ended, [], "no trip ends")
	check(seen.r.w.sys_state.network13.trips.is_empty(), "every vehicle got to its bay: %s" % str(seen.words.keys()))


## s2-dbg50 (orch round26, "or arriving"): the player stops it half way, then sends it: it stands in the arriving vehicle's way and waits for it itself.
## A ring of two: the one that waits in the hall gives way, the other drives to its bay, then it goes on.
func test_a_ring_with_an_arriving_vehicle_ends() -> void:
	var seen := _sent_while_making_way(true)
	if not check(seen.sent, "it was sent"):
		return
	check(seen.words.has(Trips13.WAIT_WAY_HALL % "MB-12 Atlas"), "it gives way and says for whom: %s" % str(seen.words.keys()))
	check(seen.r.w.sys_state.network13.trips.is_empty(), "every vehicle got to its bay")


## An arrival is sent while the bay a departure is still leaving is the only one free: it drives to that bay while the departure drives out.
func test_a25_an_arrival_needs_the_bay_a_departure_is_leaving() -> void:
	for x0 in [3, 8]:
		for t in [200, 260, 320, 380, 440]:
			_a25_check("arrival into a leaving bay x0 %d t %d" % [x0, t], [{"side": "a", "def": "ifv"}, {"side": "a", "def": "a_mb_atlas", "s": t},
				{"side": "b", "def": "ifv", "s": 150}], x0)


func test_a25_save_and_load_while_a_vehicle_waits_for_the_hall() -> void:
	for x0 in [3, 9]:
		var r := _hall_run([{"side": "a", "def": "a_mb_leviathan"}, {"side": "b", "def": "ifv"}, {"side": "b", "def": "a_mb_atlas"}], x0, true)
		if check(not r.has("skip") and r.waited, "x0 %d: a wait was reached" % x0):
			_save_eq(r.w, "a25 wait %d" % x0)
	var q := _hall_run([{"side": "a", "def": "ifv"}, {"side": "a", "def": "a_mb_atlas"}], 8, true)
	if check(q.waited, "two departures: the second waits in its bay"):
		_save_eq(q.w, "a25 queued")


# ---------------------------------------------------------------- reva4 cases: a lane wait meets a destroyed bunker, a reserved bay is taken meanwhile
## The Leviathan stages in A's chamber while the IFV from B waits at A's mouth (the lane wait of the save test). Returns {w, s, big, ifv_b} at the wait.
func _lane_wait_fixture(west := false) -> Dictionary:
	var w := _world()
	var s := _west_pair(w) if west else _pair(w)
	if s.is_empty():
		return {}
	var fa: Dictionary = s.a.understrike_floors[0]
	fa.vehicles.erase(s.ifv)
	var big := Understrike.park_practice_vehicle(w, s.a, fa, "a_mb_leviathan")
	var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[1], "ifv")
	w.submit(_send(w, s.a, big, s.b))
	for i in 3000:
		if i == (350 if west else 300):   # a west wing is reached a little later: the IFV must still be on its way when the Leviathan stages
			w.submit(_send(w, s.b, ifv_b, s.a))
		w.step()
		for k in w.sys_state.network13.trips:
			if _plain_words(String(w.sys_state.network13.trips[k].get("reason", ""))).begins_with("Waiting at the portal: a vehicle is turning"):
				return {"w": w, "s": s, "big": big, "ifv_b": ifv_b}
	return {}


## `destroyed` is "a" (the Leviathan's start, the IFV's destination) or "b" (the IFV's start, the Leviathan's destination). The events of
## w.destroy are emitted outside a step and the next step clears them, so they are collected before stepping.
func _after_destroy(destroyed: String) -> void:
	var f := _lane_wait_fixture()
	if not check(not f.is_empty(), "%s: a lane wait was reached" % destroyed):
		return
	var w: SimWorld = f.w
	var s: Dictionary = f.s
	var events: Array = []
	var errors: Array = []
	var big_trip: Dictionary = {}
	for k in w.sys_state.network13.trips:
		if int(w.sys_state.network13.trips[k].unit_id) == int(f.big.id):
			big_trip = w.sys_state.network13.trips[k]
	w.destroy(int((s.a if destroyed == "a" else s.b).id), "test", 1)
	events.append_array(w.events)
	var hold_lost := false
	# B-084: count_check keeps running for a fixed 1500 ticks after the trips are gone (late faults: holds left on floors, portal/link
	# disagreement, stranded drives), in both branches; an empty trip list never cuts it short
	var gone_at := -1
	for i in 4500:
		_step(w, events, errors)
		if big_trip.has("unit") and not (big_trip.unit as Dictionary).is_empty() and (big_trip.get("reserve", {}) as Dictionary).is_empty():
			hold_lost = true
		if gone_at < 0 and w.sys_state.network13.trips.is_empty():
			gone_at = w.tick
		if gone_at >= 0 and w.tick - gone_at >= 1500:
			break
	check(gone_at >= 0 and w.tick - gone_at >= 1500, "%s destroyed: count_check ran 1500 ticks after the trips were gone" % destroyed)
	check_eq(errors, [], "%s destroyed: count_check (with the A29 over-full check) empty every tick" % destroyed)
	var ended := _events(events, "Network13TripEnded")
	if destroyed == "b":   # the Leviathan waits at B's mouth and the IFV is on B's floors: both are lost with it, once each
		check(w.sys_state.network13.trips.is_empty(), "b destroyed: no trip is left hanging")
		check_eq(ended.size(), 2, "b destroyed: both trips end once")
		check_eq(ended.map(func(ev): return String(ev.result)), ["lost", "lost"], "b destroyed: both are lost with the bunker")
		check(not w.entities.has(int(f.big.id)), "b destroyed: the Leviathan at the mouth is destroyed with it")
		return
	# A is gone: the IFV's trip ends (its link is lost). It rode the lift onto B1 past the two bays held there for the Leviathan (the lane rule lets
	# a vehicle on its way to the portal pass), or it waited for the hall in its own bay on B2 (A29). Either way it ends on B2: one that rode past a
	# hold and whose trip ends on that floor drives on by lift to its home floor (A29). So the Leviathan arrives in the bays held for it: nobody
	# moves anything by hand, the hold is never given up, it never waits for a free bay and no floor is ever over its arrival bays.
	check_eq(ended.map(func(ev): return String(ev.result)), ["cancelled"], "a destroyed: one trip ends, cancelled")
	check(ended.size() == 1 and int(ended[0].trip_id) != int(big_trip.get("id", -1)), "a destroyed: it is the IFV's, not the Leviathan's")
	check(w.sys_state.network13.trips.is_empty(), "a destroyed: the Leviathan arrives with no help")
	check_eq(_events(events, "Network13TripArrived").size(), 1, "a destroyed: it arrives once")
	check(not hold_lost, "a destroyed: the Leviathan's hold on B1 is never given up")
	check(_events(events, "Network13TripWaiting").all(func(ev): return not String(ev.reason).begins_with("Waiting at the portal: no free bay")),
		"a destroyed: it never waits for a free bay")
	var at_big: Variant = _floor_pos(s.b, int(f.big.id))
	check(at_big != null and int(at_big[0]) == int(s.b.understrike_floors[0].id), "a destroyed: the Leviathan is parked on B1")
	var at_ifv: Variant = _floor_pos(s.b, int(f.ifv_b.id))
	check(at_ifv != null and int(at_ifv[0]) == int(s.b.understrike_floors[1].id), "a destroyed: the IFV is back on B2, its home floor")


func test_the_portal_bunker_destroyed_during_a_lane_wait() -> void:
	_after_destroy("a")


func test_the_far_bunker_destroyed_during_a_lane_wait() -> void:
	_after_destroy("b")


func test_a_reserved_bay_taken_meanwhile_sends_the_arrival_elsewhere() -> void:
	var f := _lane_wait_fixture()
	if not check(not f.is_empty(), "a lane wait was reached"):
		return
	var w: SimWorld = f.w
	var s: Dictionary = f.s
	var trip: Dictionary = {}
	for k in w.sys_state.network13.trips:
		if int(w.sys_state.network13.trips[k].unit_id) == int(f.ifv_b.id):
			trip = w.sys_state.network13.trips[k]
	var held: Dictionary = U_floor(s.a, int(trip.reserve.floor_id)) if not trip.reserve.is_empty() else {}
	check(not held.is_empty(), "the arrival holds a bay at A")
	if not held.has("vehicles"):
		held.vehicles = []
	for n in 2:   # two vehicles that ignore the hold, put straight on the floor: with the arrival's one bay the floor would hold 3 of 2
		var squatter := w.spawn_unit("ifv", 0, s.a.pos)
		var unit: Dictionary = w.entities[squatter]
		w.entities.erase(squatter)
		held.vehicles.append(unit)
	var events: Array = []
	var errors: Array = []
	for i in 3000:
		_step(w, events, errors)
		if w.sys_state.network13.trips.is_empty():
			break
	check(w.sys_state.network13.trips.is_empty(), "the arrival finished")
	var overfull := errors.filter(func(e): return String(e).contains("bays of parked vehicles"))
	check_eq(errors.filter(func(e): return not String(e).contains("bays of parked vehicles")), [], "count_check: nothing but the over-full floor the squatters made")
	check(overfull.size() > 0, "A29: count_check flags the floor the squatters filled over the arrival's hold (%d ticks)" % overfull.size())
	check(Network13.count_check(w).is_empty(), "nothing is flagged once the arrival has given up that hold")
	for fl in s.a.understrike_floors:
		check(Understrike.bays_used(fl) <= Floor11.arrival_bays(fl), "B%d is not over full by the arrival" % (Floor11.floor_index(s.a, int(fl.id)) + 1))
	check_eq((held.vehicles as Array).size(), 2, "the taken floor holds only the two vehicles that took it")
	check(_floor_pos(s.a, int(f.ifv_b.id)) != null and int(_floor_pos(s.a, int(f.ifv_b.id))[0]) != int(held.id), "the arrival parked on another floor, not in the taken bay")


func U_floor(entrance: Dictionary, id: int) -> Dictionary:
	return Understrike._floor(entrance, id)


# ---------------------------------------------------------------- B-058: every order a captor can give about a link or portal it did not bore
func test_b058_a_captor_is_refused_every_network_order_with_the_true_reason() -> void:
	var f := _trapped_fixture("human_a", false)
	if not check(not f.is_empty(), "fixture"):
		return
	var w: SimWorld = f.w
	var lid := int(f.s.lid)
	var atlas := Understrike.park_practice_vehicle(w, f.s.b, f.s.b.understrike_floors[0], "a_mb_atlas")
	for fid in [0, 1]:
		w.factions[fid].stock["ore"] = 5000
		w.factions[fid].stock["credits"] = 5000
		w.factions[fid].stock["timber"] = 500
	var own := Links13.NOT_BORED_BY_YOU
	var third := _bunker(w, false)
	w.step()
	f.s.a.owner = 1
	f.s.b.owner = 1
	third.owner = 1
	var pb_other := Links13.build_portal_now(w, third, third.understrike_floors[0], 3)
	var cmds := {
		"connect over a portal that has a link": {"type": "network13_connect", "issuer": 1, "building_id": int(f.s.b.id), "portal_id": int(f.s.pb), "to_portal_id": pb_other, "vehicle_id": int(atlas.id)},
		"line": {"type": "network13_line_link", "issuer": 1, "building_id": int(f.s.b.id), "link_id": lid, "vehicle_id": int(atlas.id)},
		"reopen": {"type": "network13_reopen_link", "issuer": 1, "building_id": int(f.s.b.id), "link_id": lid}}
	for name in cmds:
		check_eq(w.preview_command(cmds[name]), own, "captor: %s" % name)
	var to_taken := {"type": "network13_connect", "issuer": 1, "building_id": int(third.id), "portal_id": pb_other, "to_portal_id": int(f.s.pb), "vehicle_id": int(atlas.id)}
	var why := w.preview_command(to_taken)
	check(why != "", "captor: connect to a portal that already has a bored link is refused (%s)" % why)
	var send := {"type": "network13_send_vehicle", "issuer": 1, "building_id": int(f.s.b.id), "vehicle_id": int(atlas.id), "to_bunker": int(f.s.a.id)}
	check_eq(w.preview_command(send), "That tunnel was bored by another side: a capture does not hand over its link.", "captor: send through the tunnel")
	for i in Network13.OWNER_SYNC_TICKS + 1:   # the page lists a bunker's links once its owner scan has seen the capture
		w.step()
	var page := Network13.page_data(w, 1)
	check(page.links.any(func(l): return int(l.id) == lid), "the captor's page lists the link, whose buttons preview the reason above")


# ---------------------------------------------------------------- A26: the eye of a west portal
func test_a26_a_west_portal_has_its_eye_on_the_tunnel_axis() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var work := Works.find_work(s.a.understrike_floors[0], int(s.pa))
	var north := Links13.eye(w, int(s.pa))
	check_eq(Trips13.portal_zone(w, int(s.pa)), "n", "a north wing")
	check(absf(north.x - (float(work.origin.x) + 2.5)) <= 0.0001, "north eye x")
	work.origin = Vector2i(-6, 4)   # a west wing: the north wing with x and y swapped
	work.size = Vector2i(6, 5)
	check_eq(Trips13.portal_zone(w, int(s.pa)), "w", "a west wing")
	var eye := Links13.eye(w, int(s.pa))
	check(absf(eye.x - (-6.0 + 0.8)) <= 0.0001, "west eye x is the origin plus bay.y")
	check(absf(eye.y - (4.0 + 2.5)) <= 0.0001, "west eye y is the origin plus bay.x")
	var stop := Trips13.approach_point(w, int(s.pa), s.ifv)
	check(absf(stop.y - eye.y) <= 0.0001, "the staging point is on the tunnel's axis (the row of the eye)")
	check(absf(Trips13.exit_angle(w, int(s.pa))) <= 0.0001, "it comes out facing +x, along the axis")


# ---------------------------------------------------------------- A25 gaps (fx21): the lift, a crossing bunker, a second portal of the bunker, a turn-back
## Trips on the portal floor of each of `bunkers` are watched every tick; returns the worst overlap in tiles of two vehicles that moved this tick.
func _watch(bunkers: Array, prev: Dictionary, worst: Array) -> void:
	var moving: Array = []
	for bi in bunkers.size():
		for v in bunkers[bi].understrike_floors[0].get("vehicles", []):
			var at: Vector2 = v.get("ufp", Vector2(-99, -99))
			var key := "%d/%d" % [bi, int(v.id)]
			if at.x > -50.0 and prev.has(key) and prev[key] != at:
				moving.append([bi, v, at])
			prev[key] = at
	for x in moving.size():
		for y in range(x + 1, moving.size()):
			if moving[x][0] != moving[y][0]:
				continue
			var over: float = Trips13.body_radius(moving[x][1]) + Trips13.body_radius(moving[y][1]) - (moving[x][2] as Vector2).distance_to(moving[y][2])
			if over > float(worst[0]):
				worst[0] = over
				worst[1] = "bunker %d %s/%s at %s %s" % [moving[x][0], moving[x][1].def, moving[y][1].def, str(moving[x][2]), str(moving[y][2])]


## A (practice IFV) - C - B: A's portal at x 3 to C's at x 3, C's second portal (x 9, on floor `c_floor`) to B's at x 3.
func _chain(c_floor: int) -> Dictionary:
	var w := _world()
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	var c := _bunker(w, false)
	if a.is_empty() or b.is_empty() or c.is_empty():
		return {}
	var p := {"a": Links13.build_portal_now(w, a, a.understrike_floors[0], 3), "c1": Links13.build_portal_now(w, c, c.understrike_floors[0], 3),
		"c2": Links13.build_portal_now(w, c, c.understrike_floors[c_floor], 9), "b": Links13.build_portal_now(w, b, b.understrike_floors[0], 3)}
	for k in p:
		if int(p[k]) < 0:
			return {}
	_link(w, p.a, p.c1, 20)
	_link(w, p.c2, p.b, 20)
	return {"w": w, "a": a, "b": b, "c": c, "p": p, "ifv": a.understrike_floors[0].vehicles[0]}


## The IFV goes A to B by way of C; the Atlas goes B to A by way of C; a Badger parked in C leaves for A, sent `t` ticks after them.
func _chain_run(c_floor: int, t: int) -> Dictionary:
	var f := _chain(c_floor)
	if f.is_empty():
		return {}
	var w: SimWorld = f.w
	var atlas := Understrike.park_practice_vehicle(w, f.b, f.b.understrike_floors[0], "a_mb_atlas")
	var badger := Understrike.park_practice_vehicle(w, f.c, f.c.understrike_floors[0], "a_mb_badger")
	var events: Array = []
	var errors: Array = []
	var prev := {}
	var worst := [-99.0, ""]
	var refused: Array = []
	for i in 6000:
		if i == 0:
			for cmd in [_send(w, f.a, f.ifv, f.b), _send(w, f.b, atlas, f.a)]:
				var why := w.preview_command(cmd)
				if why != "":
					refused.append(why)
				w.submit(cmd)
		if i == t:
			var why2 := w.preview_command(_send(w, f.c, badger, f.a))
			if why2 != "":
				refused.append(why2)
			w.submit(_send(w, f.c, badger, f.a))
		_step(w, events, errors)
		_watch([f.a, f.b, f.c], prev, worst)
		if i > t and w.sys_state.network13.trips.is_empty():
			return {"worst": worst[0], "at": worst[1], "errors": errors, "refused": refused, "done": true, "ticks": i}
	return {"worst": worst[0], "at": worst[1], "errors": errors, "refused": refused, "done": false, "ticks": 6000}


func test_a25_a_vehicle_riding_the_lift_to_the_portal_floor_waits_for_the_hall() -> void:
	for x0 in [3, 8]:
		for t in [200, 260, 290, 320]:
			_a25_check("lift ride x0 %d t %d" % [x0, t], [{"side": "a", "def": "ifv", "floor": 1, "s": t}, {"side": "b", "def": "a_mb_atlas", "floor": 1}], x0)
		_a25_check("lift ride behind a departure x0 %d" % x0, [{"side": "a", "def": "a_mb_atlas"}, {"side": "a", "def": "ifv", "floor": 1, "s": 10}], x0)


func test_a25_vehicles_crossing_a_bunker_on_a_three_bunker_route() -> void:
	for c_floor in [0, 1]:
		for t in [0, 60, 120, 180, 240, 300, 360, 420]:
			var r := _chain_run(c_floor, t)
			var tag := "crossing, C's second portal on B%d, third vehicle at %d" % [c_floor + 1, t]
			if not check(not r.is_empty(), "%s: fixture" % tag):
				return
			check_eq(r.refused, [], "%s: every send accepted" % tag)
			check(r.done, "%s: every vehicle got through, %d ticks" % [tag, r.ticks])
			check_eq(r.errors, [], "%s: count_check empty every tick" % tag)
			check(float(r.worst) <= A25_EPS, "%s: no two moving vehicles touch (worst %.2f tiles, %s)" % [tag, float(r.worst), r.at])


## A has two portals (x 3 to B, x 9 to C). The IFV leaves for B and the link is cut: it turns back at A's first portal. With
## `via_c` a second way (C to B) exists and it drives across the hall to A's second portal; without it, it turns back to a bay of A.
## An Atlas parked in A is sent to C `t` ticks after the cut (ten ticks after the IFV entered the link) and drives across the same hall.
func _reroute_run(via_c: bool, t: int) -> Dictionary:
	var w := _world()
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	var c := _bunker(w, false)
	if a.is_empty() or b.is_empty() or c.is_empty():
		return {}
	var a1 := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var a2 := Links13.build_portal_now(w, a, a.understrike_floors[0], 9)
	var b1 := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	var c1 := Links13.build_portal_now(w, c, c.understrike_floors[0], 3)
	var c2 := Links13.build_portal_now(w, c, c.understrike_floors[0], 9)
	var ab := _link(w, a1, b1, 20)
	_link(w, a2, c1, 20)
	if via_c:
		_link(w, c2, Links13.build_portal_now(w, b, b.understrike_floors[1], 3), 20)
	var ifv: Dictionary = a.understrike_floors[0].vehicles[0]
	var atlas := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
	var events: Array = []
	var errors: Array = []
	var prev := {}
	var worst := [-99.0, ""]
	w.submit(_send(w, a, ifv, b))
	var reasons := {}
	var cut_at := -1   # ten ticks after the IFV entered the link
	for i in 6000:
		if cut_at < 0:
			for k in w.sys_state.network13.trips:
				if String(w.sys_state.network13.trips[k].phase) == "in_link":
					cut_at = i + 10
		if i == cut_at:
			Links13.cut(w, ab, "cave_in")
		if cut_at >= 0 and i == cut_at + t:
			w.submit(_send(w, a, atlas, c))
		_step(w, events, errors)
		_watch([a, b, c], prev, worst)
		for k in w.sys_state.network13.trips:
			reasons[String(w.sys_state.network13.trips[k].get("reason", ""))] = true
		if cut_at >= 0 and i > cut_at + t and w.sys_state.network13.trips.is_empty():
			return {"worst": worst[0], "at": worst[1], "errors": errors, "done": true, "ticks": i, "reasons": reasons.keys(), "events": events}
	return {"worst": worst[0], "at": worst[1], "errors": errors, "done": false, "ticks": 6000, "reasons": reasons.keys(), "events": events}


func test_a25_a_vehicle_turned_back_across_the_hall_or_to_its_bay_waits_for_the_hall() -> void:
	for via_c in [true, false]:
		for t in [0, 20, 40, 60, 90, 130, 180]:
			var r := _reroute_run(via_c, t)
			var tag := "turn-back %s, Atlas %d ticks after the cut" % ["to the second portal" if via_c else "to a bay", t]
			if not check(not r.is_empty(), "%s: fixture" % tag):
				return
			check(r.done, "%s: every vehicle got through, %d ticks" % [tag, r.ticks])
			check_eq(r.errors, [], "%s: count_check empty every tick" % tag)
			check(float(r.worst) <= A25_EPS, "%s: no two moving vehicles touch (worst %.2f tiles, %s)" % [tag, float(r.worst), r.at])
			check(_events(r.events, "Network13TripReturning").size() >= 1, "%s: the IFV turned back" % tag)


# ---------------------------------------------------------------- A26 (fx21): a west portal at both ends, driven through and back
## Turns the finished north wing of portal `pid` (on B1 of `entrance`) into a west wing: the same wing with x and y swapped (origin, size,
## cells, doors). The wing's props are not moved, so a west fixture only approximates the finished art: its geometry is what the sim reads.
func _make_west(entrance: Dictionary, pid: int) -> void:
	var work := Works.find_work(entrance.understrike_floors[0], pid)
	var swap := func(c): return Vector2i(c.y, c.x)
	work.origin = swap.call(work.origin)
	work.size = swap.call(work.size)
	work.cells = (work.cells as Array).map(swap)
	work.doors = (work.doors as Array).map(swap)


func _west_pair(w: SimWorld, y0 := 3) -> Dictionary:
	var s := _pair(w, y0)
	if s.is_empty():
		return s
	_make_west(s.a, int(s.pa))
	_make_west(s.b, int(s.pb))
	return s


func test_a26_an_ifv_drives_through_two_west_portals_and_back() -> void:
	for y0 in [3, 5, 8, 9]:
		var w := _world()
		var s := _west_pair(w, y0)
		if not check(not s.is_empty(), "y0 %d: fixture" % y0):
			continue
		check_eq(Trips13.portal_zone(w, int(s.pa)), "w", "y0 %d: A's portal is a west one" % y0)
		check_eq(Trips13.portal_zone(w, int(s.pb)), "w", "y0 %d: B's portal is a west one" % y0)
		var eye_a := Links13.eye(w, int(s.pa))
		var eye_b := Links13.eye(w, int(s.pb))
		check(absf(eye_a.y - (float(y0) + 2.5)) <= 0.0001 and absf(eye_a.x - (-6.0 + 0.8)) <= 0.0001, "y0 %d: the eye is on the tunnel's axis" % y0)
		var events: Array = []
		var errors: Array = []
		var ifv: Dictionary = s.ifv
		for leg in 2:   # A to B, then B to A
			var from: Dictionary = s.a if leg == 0 else s.b
			var to: Dictionary = s.b if leg == 0 else s.a
			var eye_from: Vector2 = eye_a if leg == 0 else eye_b
			var eye_to: Vector2 = eye_b if leg == 0 else eye_a
			var why := w.preview_command(_send(w, from, ifv, to))
			check_eq(why, "", "y0 %d leg %d: the send is accepted" % [y0, leg])
			w.submit(_send(w, from, ifv, to))
			var staged := false
			var entered_at := Vector2(-99, -99)
			var out_at := Vector2(-99, -99)
			var out_face := 99.0
			for i in 2500:
				_step(w, events, errors)
				var trips: Dictionary = w.sys_state.network13.trips
				if trips.is_empty():
					break
				var trip: Dictionary = trips[trips.keys()[0]]
				var u := Floor11.find_unit(from, int(ifv.id))
				if String(trip.phase) == "to_portal" and not u.is_empty() and u.has("ufp"):
					staged = staged or String(trip.get("stage", "")) == "turn"
					if staged and String(trip.get("stage", "")) == "turn":
						check(absf((u.ufp as Vector2).y - eye_from.y) <= 0.05, "y0 %d leg %d: it turns on the axis in front of the mouth (y %.2f, axis %.2f)" % [y0, leg, u.ufp.y, eye_from.y])
						check((u.ufp as Vector2).x > eye_from.x + 1.0, "y0 %d leg %d: and in front of it, in the hall" % [y0, leg])
					entered_at = u.ufp
				if String(trip.phase) == "to_bay" and out_face > 90.0:
					var o := Floor11.find_unit(to, int(ifv.id))
					if not o.is_empty() and o.has("ufp"):
						out_at = o.ufp
						out_face = float(o.get("ufacing", 99.0))
			check(staged, "y0 %d leg %d: it stopped to turn at a staging point" % [y0, leg])
			check(entered_at.distance_to(eye_from) <= 0.6, "y0 %d leg %d: it went into the mouth from the eye (last seen %s, eye %s)" % [y0, leg, str(entered_at), str(eye_from)])
			check(out_at.distance_to(eye_to) <= 0.6 and out_face < 90.0 and absf(out_face) <= 0.05, "y0 %d leg %d: it came out at the far eye facing +x along the axis (%s, %.2f)" % [y0, leg, str(out_at), out_face])
			check(_in_vehicles(to, int(ifv.id)), "y0 %d leg %d: parked in the far bunker" % [y0, leg])
		check_eq(errors, [], "y0 %d: count_check empty every tick" % y0)
		check_eq(_events(events, "Network13TripArrived").size(), 2, "y0 %d: both legs arrived" % y0)


func test_a26_the_lane_gate_works_at_two_west_portals() -> void:
	var f := _lane_wait_fixture(true)
	if not check(not f.is_empty(), "a lane wait was reached at the west portals"):
		return
	var w: SimWorld = f.w
	var events: Array = []
	var errors: Array = []
	for i in 3000:
		_step(w, events, errors)
		if w.sys_state.network13.trips.is_empty():
			break
	check(w.sys_state.network13.trips.is_empty(), "the Leviathan waited for the IFV's turn and both finished")
	check_eq(_events(events, "Network13TripArrived").size(), 2, "both arrived")
	check_eq(errors, [], "count_check empty every tick")
	check(f.s.a.understrike_floors[0].vehicles.any(func(u): return int(u.id) == int(f.ifv_b.id)) and _in_vehicles(f.s.b, int(f.big.id)), "the IFV is in A and the Leviathan in B")


# ---------------------------------------------------------------- fx26: A27 the view only reads, A28 one-lane mouth, A29 lift riders, A30 one queue, B-070
## The reasons of a vehicle that waits in a link only for the traffic at the eye (Trips13.TRAFFIC; written out so the file loads on old code).
const A30_TRAFFIC := ["Waiting at the portal: a vehicle is turning in front of it.", "Waiting at the portal: a borer is working at the mouth.",
	"Waiting at the portal: another vehicle is driving across the hall.", "Waiting at the portal: another vehicle is in the mouth.",
	"Waiting at the portal: another vehicle goes first across the hall."]


## A27 (B-066): one match three times: alone, with the bunker view of B updating after every step (UnderFloorView._update_ring, as reva5's probe
## p1.gd), and with Trips13.emerge_block asked for every trip after every step. An idle IFV stands in B's chamber lane while an IFV comes A -> B.
## Equal hashes at every step, and the sim alone sends the idle IFV out of the lane, at the same tick in all three.
func test_a27_the_view_and_the_query_change_nothing() -> void:
	var view_script: GDScript = load("res://presentation/view/under_floor_view.gd")
	if not check(view_script != null, "the bunker view loads"):
		return
	var runs := {}
	for mode in ["alone", "view", "query"]:
		var w := _world()
		var s := _pair(w)
		if not check(not s.is_empty(), "%s: fixture" % mode):
			return
		var fb: Dictionary = s.b.understrike_floors[0]
		var eye := Links13.eye(w, int(s.pb))
		var idle: Dictionary = (s.ifv as Dictionary).duplicate(true)
		idle.id = w._new_id()
		idle.erase("uorder")
		idle.ufp = Vector2(eye.x, minf(eye.y + 2.0, 0.0))
		idle.ufloor = int(fb.id)
		(fb.vehicles as Array).append(idle)
		var v: Node2D = null
		if mode == "view":
			v = view_script.new()
			v.mv = {"_world": w}
			v.entrance_id = int(s.b.id)
			v.floor_index = 0
		w.submit(_send(w, s.a, s.ifv, s.b))
		var hashes: Array = []
		var first_clear := -1
		var done := -1
		var waits := 0
		for i in 1200:
			w.step()
			if v != null:
				v._update_ring(w)
			if mode == "query":
				for id in w.sys_state.network13.trips:
					(Trips13 as GDScript).call("emerge_block", w, w.sys_state.network13.trips[id])
			for id in w.sys_state.network13.trips:
				if String(w.sys_state.network13.trips[id].phase) == "at_portal":
					waits += 1
			if first_clear < 0 and (idle.get("uorder", {}) as Dictionary).has("net13_clear"):
				first_clear = w.tick
			if done < 0 and w.sys_state.network13.trips.is_empty():
				done = w.tick
			hashes.append(w.state_hash())
		if v != null:
			v.free()
		runs[mode] = {"hashes": hashes, "first_clear": first_clear, "done": done, "waits": waits}
	check(int(runs.alone.first_clear) > 0, "alone: the sim sends the idle IFV out of the lane itself (tick %d)" % int(runs.alone.first_clear))
	check(int(runs.alone.waits) > 0, "alone: the arrival waited at the mouth for it (%d ticks)" % int(runs.alone.waits))
	check(int(runs.alone.done) > 0, "alone: the arrival finished (tick %d)" % int(runs.alone.done))
	for mode in ["view", "query"]:
		check_eq(runs[mode].first_clear, runs.alone.first_clear, "%s: the idle IFV is sent out at the same tick" % mode)
		var differs := -1
		for i in (runs.alone.hashes as Array).size():
			if runs[mode].hashes[i] != runs.alone.hashes[i]:
				differs = i + 1
				break
		check_eq(differs, -1, "%s: equal hashes at every step (-1: no step differs)" % mode)


## A27: every Trips13 or Links13 function presentation calls (by name, through `sim.call`, or listed in a SIM_GATES list) is on the list of
## functions that write nothing (Trips13.PURE, Links13.PURE).
func test_a27_presentation_calls_only_pure_sim_functions() -> void:
	var found := {}
	_scan_calls("res://presentation", found)
	check(found.size() >= 5, "presentation calls sim functions (%d found)" % found.size())
	var pure := {"Trips13": (Trips13 as GDScript).get_script_constant_map().get("PURE", []),
		"Links13": (Links13 as GDScript).get_script_constant_map().get("PURE", [])}
	var keys := found.keys()
	keys.sort()
	for k in keys:
		var parts := String(k).split(".")
		check((pure[parts[0]] as Array).has(parts[1]), "%s (in %s) is on the pure list" % [k, found[k]])


func _scan_calls(dir: String, found: Dictionary) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	var by_name := RegEx.create_from_string("(Trips13|Links13)\\.([A-Za-z_0-9]+)\\(")
	var by_call := RegEx.create_from_string("sim\\.call\\(\"([A-Za-z_0-9]+)\"")
	var gates := RegEx.create_from_string("SIM_GATES\\s*:?=\\s*\\[([^\\]]*)\\]")
	var quoted := RegEx.create_from_string("\"([A-Za-z_0-9]+)\"")
	for f in d.get_files():
		if not f.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string(dir + "/" + f)
		for m in by_name.search_all(text):
			found["%s.%s" % [m.get_string(1), m.get_string(2)]] = f
		for m in by_call.search_all(text):
			found["Trips13.%s" % m.get_string(1)] = f
		for g in gates.search_all(text):
			for m in quoted.search_all(g.get_string(1)):
				found["Trips13.%s" % m.get_string(1)] = f
	for sub in d.get_directories():
		_scan_calls(dir + "/" + sub, found)


## A28: in this tick a vehicle starts to come out of an eye while another is in that mouth (driving into it, coming out of it, or still within its
## own length inside the link from that end), or one starts into a mouth while another comes out of it. What it saw goes to `bad`.
func _mouth_watch(w: SimWorld, bad: Array) -> void:
	var net: Dictionary = w.sys_state.network13
	for id in net.trips:
		var t: Dictionary = net.trips[id]
		var out_now: bool = t.has("emerge") and int(t.emerge.at) == w.tick
		var in_now: bool = t.has("entered") and int(t.entered.at) == w.tick
		if not (out_now or in_now):
			continue
		var e := int(t.emerge.portal) if out_now else int(t.entered.portal)
		for id2 in net.trips:
			var o: Dictionary = net.trips[id2]
			if int(id2) == int(id):
				continue
			var coming: bool = o.has("emerge") and int(o.emerge.portal) == e
			var going: bool = o.has("entered") and int(o.entered.portal) == e
			var inside := false
			if not (o.get("unit", {}) as Dictionary).is_empty() and String(o.phase) in Trips13.LINK_PHASES:
				var link: Dictionary = net.links.get(int(o.route[int(o.leg)]), {})
				if not link.is_empty() and (int(link.a) == e or int(link.b) == e):
					var far := int(link.b) if int(o.dir) > 0 else int(link.a)
					var from_end := int(o.pos) if e == int(link.a) else int(link.length) * 1000 - int(o.pos)
					inside = far != e and from_end < ceili(Trips13.run_tiles(o.unit) * 1000.0)
			if coming or (out_now and (going or inside)):
				bad.append("t%d: trip %d %s portal %d while trip %d is %s" % [w.tick, int(id), "comes out of" if out_now else "goes into", e, int(id2),
					"coming out" if coming else ("driving in" if going else "in the link within its length")])


## A28 (B-069; revc4 f_twom: IFV #75 went into A's link at t265 and the arrival #76 was put at the same eye at t268). An IFV leaves A while another
## arrives from B through the same portal, the departure sent `lead` ticks after the arrival, over the leads that make them meet at the mouth.
func test_a28_the_mouth_is_one_lane() -> void:
	var met := 0
	for x0 in [3, 8]:
		for lead in range(20, 120, 5):
			var bad: Array = []
			var seen := [0]
			var r := _hall_run([{"side": "b", "def": "ifv"}, {"side": "a", "def": "ifv", "s": lead}], x0, false, 4000,
				func(w, _s): _mouth_watch(w, bad); seen[0] += _waits_at_mouth(w))
			check(r.done, "x0 %d lead %d: both trips finish (%d ticks)" % [x0, lead, r.ticks])
			check_eq(r.errors, [], "x0 %d lead %d: count_check empty every tick" % [x0, lead])
			check_eq(bad, [], "x0 %d lead %d: the mouth is one lane" % [x0, lead])
			check(float(r.worst) <= A25_EPS, "x0 %d lead %d: no two moving vehicles touch (worst %.2f, %s)" % [x0, lead, float(r.worst), r.worst_at])
			if seen[0] > 0:
				met += 1
	check(met > 0, "the two met at the mouth and one waited, in %d runs" % met)


## B-085 (reva6 F3; A28): a departure whose vehicle already stands at the eye gets no staging drive and goes straight to the mouth. It must
## pass the same mouth check as one that drives in from its staging point: while an arrival is coming out of that portal it waits, and
## goes once the mouth is clear. An IFV from B comes out of A's portal; an idle IFV is put at A's eye in the tick the emerge starts and sent to B.
func _b085_run(west: bool) -> Dictionary:
	var w := _world()
	var s := _west_pair(w) if west else _pair(w)
	if s.is_empty():
		return {}
	var fa: Dictionary = s.a.understrike_floors[0]
	fa.vehicles.erase(s.ifv)   # A's practice IFV is out of the way: the idle one put at the eye is the only one there
	var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[0], "ifv")
	w.submit(_send(w, s.b, ifv_b, s.a))
	var out := {"s": s, "bad": [], "waited": 0, "entered_at": -1, "emerge_end": -1, "errors": [], "events": [], "w": w}
	var dep_id := -1
	var started := -1
	for i in 4000:
		_step(w, out.events, out.errors)
		var net: Dictionary = w.sys_state.network13
		var emerging := false
		for id in net.trips:
			if net.trips[id].has("emerge") and int(net.trips[id].emerge.portal) == int(s.pa) and int(net.trips[id].id) != dep_id:
				emerging = true
		if dep_id < 0 and emerging:
			var idle := Understrike.park_practice_vehicle(w, s.a, fa, "ifv")
			idle.ufp = Links13.eye(w, int(s.pa))
			idle.erase("uorder")
			w.submit(_send(w, s.a, idle, s.b))
			started = w.tick
			dep_id = int(idle.id)
			continue
		if dep_id < 0:
			continue
		var dep: Dictionary = {}
		for id in net.trips:
			if int(net.trips[id].unit_id) == dep_id:
				dep = net.trips[id]
		if emerging and out.emerge_end < 0:
			if not dep.is_empty() and (dep.has("entered") or String(dep.phase) == "in_link"):
				out.bad.append("t%d: the departure went into the mouth while the arrival was coming out" % w.tick)
			if not dep.is_empty() and String(dep.get("reason", "")).begins_with("Waiting"):
				out.waited += 1
		if not emerging and out.emerge_end < 0:
			out.emerge_end = w.tick
		if not dep.is_empty() and (dep.has("entered") or String(dep.phase) == "in_link") and out.entered_at < 0:
			out.entered_at = w.tick
		if net.trips.is_empty():
			break
	out.started = started
	return out


func test_b085_a_departure_at_the_eye_waits_for_an_arrival_coming_out() -> void:
	for west in [false, true]:
		var r := _b085_run(west)
		var tag := "west" if west else "north"
		if not check(not r.is_empty() and int(r.started) > 0, "%s: an arrival began to come out and the IFV was put at the eye" % tag):
			continue
		check_eq(r.bad, [], "%s: it never goes into the mouth while the other comes out" % tag)
		check(int(r.waited) > 0, "%s: it waited at the eye (%d ticks)" % [tag, int(r.waited)])
		check(int(r.entered_at) > 0 and int(r.emerge_end) > 0 and int(r.entered_at) >= int(r.emerge_end), "%s: it went in only once the mouth was clear (emerge over t%d, in at t%d)" % [tag, int(r.emerge_end), int(r.entered_at)])
		check(r.w.sys_state.network13.trips.is_empty(), "%s: both trips finished" % tag)
		check_eq(r.errors, [], "%s: count_check empty every tick" % tag)


## B-092 (reva7 A-code-7 F1): an idle vehicle standing in the chamber beside the eye must not hold a departure at the eye for ever. The sim's
## own tick sends it home (A27); the departure goes, and "coming out" is never shown while no vehicle is coming out. Player orders only.
## B-099 (reva8 F2): the departing vehicle really stands at the eye (within EYE_REACH) in both wings: in the north wing an order to the eye
## itself ends 1.2 tiles off it, half a tile across the axis ends 0.7 off (dbg1 reach probe). "Standing at the portal eye" only while one does.
func _b092_run(west: bool, gap: float) -> Dictionary:
	var w := _world()
	var s: Dictionary = _west_pair(w) if west else _pair(w)
	if s.is_empty():
		return {}
	var fa: Dictionary = s.a.understrike_floors[0]
	var eye: Vector2 = Links13.eye(w, int(s.pa))
	var out := Vector2(1, 0) if Trips13.portal_zone(w, int(s.pa)) == "w" else Vector2(0, 1)
	var v2 := Understrike.park_practice_vehicle(w, s.a, fa, "ifv")
	for pair in [[s.ifv, eye + Vector2(out.y, out.x) * 0.5], [v2, eye + out * gap]]:
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(pair[0].id)], "floor_id": int(fa.id),
			"order": "move", "target_x": (pair[1] as Vector2).x, "target_y": (pair[1] as Vector2).y})
		w.run_ticks(600)
	var go: Dictionary = s.ifv if (s.ifv.ufp as Vector2).distance_to(eye) <= (v2.ufp as Vector2).distance_to(eye) else v2
	var idle: Dictionary = v2 if go == s.ifv else s.ifv
	var idle_from: Vector2 = idle.ufp
	w.submit(_send(w, s.a, go, s.b))
	var r := {"w": w, "done_at": -1, "moved": false, "wrong": 0, "standing": 0, "standing_false": 0, "at_eye": (go.ufp as Vector2).distance_to(eye) <= Trips13.EYE_REACH}
	for i in 1500:
		w.step()
		var net: Dictionary = w.sys_state.network13
		var coming := false
		for id in net.trips:
			if (net.trips[id] as Dictionary).has("emerge"):
				coming = true
		for id in net.trips:
			var why := _plain_words(String(net.trips[id].get("reason", "")))
			if why == "Waiting: a vehicle is coming out of the portal." and not coming:
				r.wrong += 1
			elif why == B098_STAND:
				r.standing += 1
				if not _stands_at_eye(fa, eye, Floor11.find_unit(s.a, int(net.trips[id].unit_id))):
					r.standing_false += 1
		if (idle.ufp as Vector2).distance_to(idle_from) > 0.5:
			r.moved = true
		if net.trips.is_empty():
			r.done_at = w.tick
			break
	return r


func test_b092_an_idle_vehicle_beside_the_eye_does_not_hold_a_departure() -> void:
	for west in [false, true]:
		for gap in [1.2, 1.6]:
			var tag := "%s gap %.1f" % ["west" if west else "north", gap]
			var r := _b092_run(west, gap)
			if not check(not r.is_empty(), "%s: the bunkers were built" % tag):
				continue
			check(int(r.done_at) > 0, "%s: the trip finished (done at t%d)" % [tag, int(r.done_at)])
			check(bool(r.moved), "%s: the idle vehicle was sent out of the lane" % tag)
			check_eq(int(r.wrong), 0, "%s: 'coming out of the portal' is never shown while none comes out" % tag)
			check(bool(r.at_eye), "%s: the departing vehicle stood at the eye when it was sent (B-099)" % tag)
			check_eq(int(r.standing_false), 0, "%s: 'standing at the portal eye' only while a vehicle stands there (%d ticks shown)" % [tag, int(r.standing)])


## True when a vehicle other than `own` stands (no order) on `floor` within the two bodies' reach of the eye: what "a vehicle is standing at
## the portal eye" says.
func _stands_at_eye(floor: Dictionary, eye: Vector2, own: Dictionary) -> bool:
	for v in floor.get("vehicles", []):
		if int(v.id) != int(own.get("id", -1)) and (v.get("uorder", {}) as Dictionary).is_empty() \
				and (v.ufp as Vector2).distance_to(eye) < Trips13.body_radius(v) + Trips13.body_radius(own) + 0.01:
			return true
	return false


## B-098 (reva8 A-code-8 F1): departures parked in the eye area and sent in the same tick, player orders only. A28 gives the mouth to one at a
## time by trip id; a vehicle in its way that does not own it is moved or does not count, so all finish. A floor holds two vehicles
## (arrival_bays), so a third departure comes from B2 by the lift (A29). Cases: reva8's two (the near one at the eye in the west wing, staged
## 1.2 off it in the north); two with the near one really at the eye; three (the two and a B2 rider); mixed (one at the eye, an idle IFV beside
## it, a B2 rider and an arrival from B); mixed2 (reva8's two and an arrival from B). Words: "standing at the portal eye" only while one stands there; "driving across the hall" only while a
## vehicle drives (an order, coming out of the ring or going into it) within the last HALL_RECHECK ticks (the queue looks every 5 ticks).
const B098_DRIVE := ["Waiting: another vehicle is driving across the hall.", "Waiting at the portal: another vehicle is driving across the hall."]
const B098_STAND := "Waiting: a vehicle is standing at the portal eye."


func _b098_run(west: bool, kind: String, stop_at_way := false) -> Dictionary:
	var w := _world()
	var s: Dictionary = _west_pair(w) if west else _pair(w)
	if s.is_empty():
		return {}
	var fa: Dictionary = s.a.understrike_floors[0]
	var eye: Vector2 = Links13.eye(w, int(s.pa))
	var out := Vector2(1, 0) if Trips13.portal_zone(w, int(s.pa)) == "w" else Vector2(0, 1)
	var spots: Array = [eye + Vector2(out.y, out.x) * 0.5 if kind == "two_eye" else eye, eye + out * 1.2]
	var units: Array = [s.ifv]
	while units.size() < spots.size():
		units.append(Understrike.park_practice_vehicle(w, s.a, fa, "ifv"))
	for i in units.size():
		if (units[i] as Dictionary).is_empty():
			return {}
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(units[i].id)], "floor_id": int(fa.id),
			"order": "move", "target_x": (spots[i] as Vector2).x, "target_y": (spots[i] as Vector2).y})
		w.run_ticks(600)
	var idle: Dictionary = units.pop_back() if kind == "mixed" else {}
	if kind == "three" or kind == "mixed":
		var rider := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[1], "ifv")
		if rider.is_empty():
			return {}
		units.append(rider)
	var want := units.size()
	for u in units:
		w.submit(_send(w, s.a, u, s.b))
	if kind == "mixed" or kind == "mixed2":
		var ifv_b := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[0], "ifv")
		w.submit(_send(w, s.b, ifv_b, s.a))
		want += 1
	var r := {"w": w, "done_at": -1, "sent": -1, "bad": [], "errors": [], "events": [], "start": w.tick, "idle_moved": false}
	var idle_from: Vector2 = idle.get("ufp", Vector2.ZERO)
	var named_at := {}   # B-105: trip id -> last tick the vehicle its wait names was seen driving
	var drove := -100
	for i in 1500:
		_step(w, r.events, r.errors)
		var net: Dictionary = w.sys_state.network13
		if r.sent < 0:
			r.sent = net.trips.size()
		for e in [s.a, s.b]:
			for f in e.understrike_floors:
				for v in f.get("vehicles", []):
					if not (v.get("uorder", {}) as Dictionary).is_empty():
						drove = w.tick
		for id in net.trips:
			if net.trips[id].has("pend") or net.trips[id].has("entered"):
				drove = w.tick
		for id in net.trips:
			var t: Dictionary = net.trips[id]
			var why := _plain_words(String(t.get("reason", "")))
			var named := _named_blocker(w, t) if bool(t.get("queued", false)) else {"vid": -1, "kind": "", "drives": false}   # B-105
			if bool(named.drives):
				named_at[int(id)] = w.tick
			if why == B098_STAND and not _stands_at_eye(fa, eye, Floor11.find_unit(s.a, int(t.unit_id))):
				r.bad.append("t%d trip %d: '%s' while none stands at the eye" % [w.tick, int(id), why])
			elif why in B098_DRIVE and w.tick - drove > Trips13.HALL_RECHECK:
				r.bad.append("t%d trip %d: '%s' while nothing drives" % [w.tick, int(id), why])
			elif why in B098_DRIVE and bool(t.get("queued", false)) and w.tick - int(named_at.get(int(id), -1000)) > Trips13.HALL_RECHECK:
				r.bad.append("t%d trip %d: '%s' but the vehicle it names (%d, %s) did not drive in the last %d ticks" % [w.tick, int(id), why, int(named.vid), String(named.kind), Trips13.HALL_RECHECK])
		if not idle.is_empty() and (idle.ufp as Vector2).distance_to(idle_from) > 0.5:
			r.idle_moved = true
		if stop_at_way and fa.vehicles.any(func(v): return (v.get("uorder", {}) as Dictionary).has("net13_way")):
			r.way = true
			break
		if net.trips.is_empty():
			r.done_at = w.tick
			break
	r.want = want
	var left := []
	for id in w.sys_state.network13.trips:
		var t: Dictionary = w.sys_state.network13.trips[id]
		left.append("%d:%s/%s/%s" % [int(id), t.phase, t.get("stage", ""), t.get("reason", "")])
	r.left = left
	return r


func test_b098_departures_parked_at_the_eye_and_sent_together_all_finish_with_true_words() -> void:
	for west in [false, true]:
		for kind in ["two", "two_eye", "three", "mixed", "mixed2"]:
			var tag := "%s %s" % ["west" if west else "north", kind]
			var r := _b098_run(west, kind)
			if not check(not r.is_empty(), "%s: the vehicles were parked" % tag):
				continue
			check_eq(int(r.sent), int(r.want), "%s: every send was taken" % tag)
			check(int(r.done_at) > 0, "%s: all trips finished within 1500 ticks (done at t%d, sent t%d, left %s)" % [tag, int(r.done_at), int(r.start), str(r.left)])
			var bad: Array = r.bad
			check_eq(bad.slice(0, 3), [], "%s: the waiting words are true (%d false ticks)" % [tag, bad.size()])
			check_eq(r.errors, [], "%s: count_check empty every tick" % tag)
			if kind == "mixed":
				check(bool(r.idle_moved), "%s: the idle IFV beside the eye was sent out of the lane" % tag)


## B-098: a queued vehicle driving out of a started one's way keeps that order and its trip through a save (the order is the only new state).
func test_b098_save_and_load_while_a_queued_vehicle_makes_way() -> void:
	var r := _b098_run(false, "two_eye", true)   # B-311 (orch expectation.b098_save): a vehicle clicked onto the eye stands on it now, so the queued one makes way in this kind
	if check(not r.is_empty() and bool(r.get("way", false)), "north two: a queued vehicle was sent out of the way"):
		_save_eq(r.w, "b098 way")


## B-105: the vehicle the wait of queued trip `t` names now (Trips13._drive_blocker): {vid, kind, drives}; `drives` is true when that vehicle has an order
## or is coming out of the ring (kind "drive"). {vid -1, kind "", drives false} when nothing blocks it.
func _named_blocker(w: SimWorld, t: Dictionary) -> Dictionary:
	var none := {"vid": -1, "kind": "", "drives": false}
	var e := Trips13._portal_entrance(w, int(t.portal))
	var unit := Floor11.find_unit(e, int(t.unit_id)) if not e.is_empty() else {}
	if unit.is_empty():
		return none
	var blocker := Callable(Trips13, "_drive_blocker")
	var found = blocker.call(w, t, e, unit) if blocker.is_valid() else null   # checked by test_b105 (a missing function is a failure there)
	if found == null or (found as Dictionary).is_empty():
		return none
	var named := Floor11.find_unit(e, int(found.vid)) if int(found.vid) >= 0 else {}
	var drives: bool = String(found.kind) == "drive" and not named.is_empty() \
		and (not (named.get("uorder", {}) as Dictionary).is_empty() or SimWorld.Network13.trip_of(w, int(named.id)).has("pend"))
	return {"vid": int(found.vid), "kind": String(found.kind), "drives": drives}


## B-103: fences a floor vehicle in with four finished stair wells round the tile it stands on, so Floor11.find_path from there is []. Returns the works.
func _wall_in(floor: Dictionary, at: Vector2) -> Array:
	var c := Vector2i(floori(at.x), floori(at.y))
	if not floor.has("works"):
		floor.works = []
	var out: Array = []
	for o in [Vector2i(-2, -1), Vector2i(1, -1), Vector2i(-1, -3), Vector2i(-1, 1)]:
		var work := {"kind": "stair", "state": "done", "template": "", "origin": c + o, "size": Vector2i(2, 3), "cells": [], "done": 0, "doors": [], "fx51": true}
		floor.works.append(work)
		out.append(work)
	return out


## B-103 (A36): "two" of _b098_run (the first vehicle at the eye is started, the other queued 1.2 tiles out, in the gate's circle), but the queued one
## is fenced in, so its make-way drive has no path. The started one must still leave the floor (it drives through the stander, as the design's "As
## built" says); then the fence comes down and the queued one must go too. {first_out: tick the first trip left the hall, stuck: ticks the first
## trip said MOUTH_WAIT_MOVE, way_orders: make-way orders seen, left}.
func _b103_run(west: bool) -> Dictionary:
	var w := _world()
	var s: Dictionary = _west_pair(w) if west else _pair(w)
	if s.is_empty():
		return {}
	var fa: Dictionary = s.a.understrike_floors[0]
	var eye: Vector2 = Links13.eye(w, int(s.pa))
	var out := Vector2(1, 0) if Trips13.portal_zone(w, int(s.pa)) == "w" else Vector2(0, 1)
	var units: Array = [s.ifv, Understrike.park_practice_vehicle(w, s.a, fa, "ifv")]
	if (units[1] as Dictionary).is_empty():
		return {}
	var spots: Array = [eye, eye + out * 1.2]
	for i in 2:
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(units[i].id)], "floor_id": int(fa.id),
			"order": "move", "target_x": (spots[i] as Vector2).x, "target_y": (spots[i] as Vector2).y})
		w.run_ticks(600)
	var walls := _wall_in(fa, units[1].ufp)
	var r := {"w": w, "first_out": -1, "stuck": 0, "way_orders": 0, "errors": [], "events": [], "done_at": -1, "left": [], "no_path": Floor11.find_path(fa, units[1].ufp, Floor11.BAYS[1], true).is_empty()}
	for u in units:
		w.submit(_send(w, s.a, u, s.b))
	var first_id := -1
	for i in 2500:
		_step(w, r.events, r.errors)
		var net: Dictionary = w.sys_state.network13
		for id in net.trips:
			var t: Dictionary = net.trips[id]
			if int(t.unit_id) == int(units[0].id):
				first_id = int(id)
				if _plain_words(String(t.get("reason", ""))) == "Waiting: a vehicle is driving clear of the portal eye.":
					r.stuck += 1
				if r.first_out < 0 and not String(t.phase) in ["to_portal", "waiting"]:
					r.first_out = w.tick
		if first_id >= 0 and not net.trips.has(first_id) and r.first_out < 0:
			r.first_out = w.tick
		if fa.vehicles.any(func(v): return (v.get("uorder", {}) as Dictionary).has("net13_way")):
			r.way_orders += 1
		if r.first_out >= 0 and not walls.is_empty():
			for work in walls:
				fa.works.erase(work)
			walls = []
		if net.trips.is_empty():
			r.done_at = w.tick
			break
	for id in w.sys_state.network13.trips:
		var t: Dictionary = w.sys_state.network13.trips[id]
		r.left.append("%d:%s/%s/%s/q=%s" % [int(id), t.phase, t.get("stage", ""), t.get("reason", ""), str(t.get("queued", false))])
	return r


func test_b103_a_queued_stander_that_cannot_make_way_does_not_hold_the_started_vehicle() -> void:
	var r := _b103_run(false)
	if not check(not r.is_empty(), "north: the fixture was built"):
		return
	check(bool(r.no_path), "north: the fenced-in stander has no path out (the fence works)")
	check(int(r.first_out) > 0, "north: the started vehicle left the hall (first_out t%d, stuck %d ticks on 'driving clear', left %s)" % [int(r.first_out), int(r.stuck), str(r.left)])
	check(int(r.done_at) > 0, "north: both trips finished once the fence was down (left %s)" % str(r.left))
	# B-112: "left" and "finished" above also count a trip that was cancelled; both trips must really arrive.
	check_eq(_events(r.events, "Network13TripArrived").size(), 2, "north: both trips arrived (Network13TripArrived x2)")
	var bad: Array = r.events.filter(func(ev): return String(ev.type) == "Network13TripEnded" and String(ev.get("result", "")) in ["cancelled", "lost"])
	check_eq(bad.size(), 0, "north: no trip was cancelled or lost (%s)" % str(bad.map(func(ev): return String(ev.get("reason", "")))))
	check_eq(r.errors, [], "north: count_check empty every tick")
	check(int(r.stuck) < 50, "north: 'driving clear of the portal eye' did not stand for ever (%d ticks)" % int(r.stuck))


## B-103: a make-way order only counts for the gate while it moves (not planned yet, or a path left).
func test_b103_a_make_way_order_counts_only_while_it_moves() -> void:
	if not check(Callable(Trips13, "_drives").is_valid(), "the gate asks Trips13._drives whether a vehicle moves"):
		return
	var o := {"id": 1}
	var planned := {"uorder": {"net13_way": 1, "net13_clear": 0, "phase": "plan", "path": []}}
	var moving := {"uorder": {"net13_way": 1, "net13_clear": 0, "phase": "final", "path": [Vector2(1, 1)]}}
	var dead := {"uorder": {"net13_way": 1, "net13_clear": 0, "phase": "final", "path": []}}
	var player := {"uorder": {"type": "move", "phase": "final", "path": []}}
	check(bool(Callable(Trips13, "_drives").call(planned, o)), "a make-way order not yet planned counts")
	check(bool(Callable(Trips13, "_drives").call(moving, o)), "a make-way order with a path counts")
	check(not bool(Callable(Trips13, "_drives").call(dead, o)), "a make-way order with no path does not count")
	check(bool(Callable(Trips13, "_drives").call(player, o)), "any other order counts")
	check(bool(Callable(Trips13, "_drives").call(dead, {"id": 1, "pend": {}})), "a vehicle coming out of the ring counts")


static var _b105_runs := {}   # "west mode" -> the run: test_b105 and test_b104 judge the same four runs, each made once


func _b105_run(west: bool, mode: String) -> Dictionary:
	var key := "%s %s" % [west, mode]
	if not _b105_runs.has(key):
		_b105_runs[key] = _b105_full_run(west, mode)
	return _b105_runs[key]


## B-104/B-105: probe9 "full": a link of 160 with four arrivals B -> A while A's two departures stand in A's lane (one at the eye, one 1.2 out).
## `mode` arr_first: the four arrivals are sent first and the departures when the link is full; same_tick: all six at once. Every tick the
## "driving across the hall" words of a queued departure are checked against the vehicle the wait names (_drive_blocker): it must really drive.
func _b105_full_run(west: bool, mode: String) -> Dictionary:
	var w := _world()
	var s: Dictionary = _west_pair(w) if west else _pair(w)
	if s.is_empty():
		return {}
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	var cells: Array = []
	for i in 161:
		cells.append(Vector2i(i, 0))
	link.length = 160
	link.route = cells
	var fa: Dictionary = s.a.understrike_floors[0]
	var eye: Vector2 = Links13.eye(w, int(s.pa))
	var out := Vector2(1, 0) if Trips13.portal_zone(w, int(s.pa)) == "w" else Vector2(0, 1)
	var dep: Array = [s.ifv, Understrike.park_practice_vehicle(w, s.a, fa, "ifv")]
	var spots: Array = [eye, eye + out * 1.2]
	for i in 2:
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(dep[i].id)], "floor_id": int(fa.id),
			"order": "move", "target_x": (spots[i] as Vector2).x, "target_y": (spots[i] as Vector2).y})
		w.run_ticks(600)
	var arr: Array = []
	for fi in [0, 1]:
		for k in 2:
			arr.append(Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[fi], "ifv"))
	var r := {"refused": [], "errors": [], "events": [], "done_at": -1, "maxload": 0, "bad": [], "checked": 0, "left": []}
	var sends: Array = []
	if mode == "arr_first":
		for v in arr:
			sends.append([s.b, v, s.a])
	for e in sends:
		var cmd := _send(w, e[0], e[1], e[2])
		if w.preview_command(cmd) != "":
			r.refused.append(int(e[1].id))
		w.submit(cmd)
	if mode == "arr_first":
		for i in 1500:
			_step(w, r.events, r.errors)
			if Trips13._link_load(w, int(s.lid)) >= 4:
				break
	sends = [[s.a, dep[0], s.b], [s.a, dep[1], s.b]]
	if mode == "same_tick":
		for v in arr:
			sends.append([s.b, v, s.a])
	for e in sends:
		var cmd := _send(w, e[0], e[1], e[2])
		if w.preview_command(cmd) != "":
			r.refused.append(int(e[1].id))
		w.submit(cmd)
	var verified := {}   # trip id -> last tick the vehicle its wait names was seen driving
	for i in 9000:
		_step(w, r.events, r.errors)
		var net: Dictionary = w.sys_state.network13
		r.maxload = maxi(r.maxload, Trips13._link_load(w, int(s.lid)))
		for id in net.trips:
			var t: Dictionary = net.trips[id]
			if not bool(t.get("queued", false)):
				continue
			var named := _named_blocker(w, t)
			if bool(named.drives):
				verified[int(id)] = w.tick
			if _plain_words(String(t.get("reason", ""))) in B098_DRIVE:
				r.checked += 1
				if w.tick - int(verified.get(int(id), -1000)) > Trips13.HALL_RECHECK:
					r.bad.append("t%d trip %d: '%s' but the vehicle it names (%d, %s) did not drive in the last %d ticks" % [w.tick, int(id), t.reason, int(named.vid), str(named.kind), Trips13.HALL_RECHECK])
		if net.trips.is_empty():
			r.done_at = w.tick
			break
	for id in w.sys_state.network13.trips:
		var t: Dictionary = w.sys_state.network13.trips[id]
		r.left.append("%d:%s/%s/%s/q=%s" % [int(id), t.phase, t.get("stage", ""), t.get("reason", ""), str(t.get("queued", false))])
	return r


## B-105: the full link with departures standing in the far lane (dbg1-design "Not covered") finishes, in both wings and both send orders.
func test_b105_full_link_with_departures_in_the_far_lane_all_trips_finish() -> void:
	check(Callable(Trips13, "_drive_blocker").is_valid(), "the sim names the vehicle a queued wait is for (Trips13._drive_blocker)")
	for west in [false, true]:
		for mode in ["arr_first", "same_tick"]:
			var tag := "%s %s" % ["west" if west else "north", mode]
			var r := _b105_run(west, mode)
			if not check(not r.is_empty(), "%s: the fixture was built" % tag):
				continue
			check_eq(r.refused, [], "%s: every send was taken" % tag)
			check(int(r.done_at) > 0, "%s: all six trips finished (done at t%d, left %s)" % [tag, int(r.done_at), str(r.left)])
			if mode == "arr_first":
				check(int(r.maxload) >= 4, "%s: the link was full at some point (max load %d)" % [tag, int(r.maxload)])
			check_eq(r.errors, [], "%s: count_check empty every tick" % tag)
			check_eq((r.bad as Array).slice(0, 3), [], "%s: 'driving across the hall' only while the vehicle it names drives (%d checked, %d false)" % [tag, int(r.checked), (r.bad as Array).size()])


## B-104: a queued vehicle's words do not flip between "driving across the hall" and "goes first across the hall" faster than WORDS_HOLD rechecks: after
## "goes first", "driving" does not come back within 3 rechecks (the same full-link runs).
func test_b104_queue_words_do_not_flicker() -> void:
	for west in [false, true]:
		for mode in ["arr_first", "same_tick"]:
			var tag := "%s %s" % ["west" if west else "north", mode]
			var r := _b105_run(west, mode)
			if not check(not r.is_empty(), "%s: the fixture was built" % tag):
				continue
			var last_first := {}   # trip id -> tick of its last switch to "goes first"
			var quick: Array = []
			var tick_of := {}
			for ev in _events(r.events, "Network13TripWaiting"):
				var id := int(ev.trip_id)
				var why := _plain_words(String(ev.reason))
				var at := int(ev.get("tick", -1))
				if why == A25_WAIT_FIRST:
					last_first[id] = at
				elif why == B098_DRIVE[0] and last_first.has(id) and at >= 0 and at - int(last_first[id]) < 3 * Trips13.HALL_RECHECK:
					quick.append("trip %d: first t%d, driving t%d" % [id, int(last_first[id]), at])
			check_eq(quick.slice(0, 3), [], "%s: 'driving' never returns within 3 rechecks of 'goes first' (%d quick flips)" % [tag, quick.size()])


func _waits_at_mouth(w: SimWorld) -> int:
	var n := 0
	for id in w.sys_state.network13.trips:
		var r := String(w.sys_state.network13.trips[id].get("reason", ""))
		if _plain_words(r) in A30_TRAFFIC or _plain_words(r) == "Waiting: a vehicle is coming out of the portal.":
			n += 1
	return n


## A29 (B-067; reva5 p2 LIFT rows: up to 103 ticks on the landing): a vehicle riding the lift to the portal floor waits for the hall in its own bay on
## its own floor, never on the portal floor's lift landing. The Leviathan comes A -> B while the IFV from B's B2 is sent `t` ticks later. From
## t 470 the Leviathan is out of the link and driving across B's hall when the rider is due to set off (fx31 probe: in B's hall t 455-648 at x0 3),
## so at each column the rider must wait for the hall in its own bay at least once.
func test_a29_a_lift_rider_waits_for_the_hall_in_its_own_bay() -> void:
	for x0 in [3, 8]:
		var in_bay := 0
		for t in [200, 260, 290, 320, 380, 470, 530]:
			var seen := {"landing": 0, "bay": 0}
			_a25_check("lift rider x0 %d t %d" % [x0, t], [{"side": "a", "def": "a_mb_leviathan"}, {"side": "b", "floor": 1, "def": "ifv", "s": t}], x0,
				func(w, s): _rider_watch(w, s, seen))
			check_eq(seen.landing, 0, "x0 %d t %d: it never waits for the hall on the lift landing" % [x0, t])
			in_bay += int(seen.bay)
		check(in_bay > 0, "x0 %d: a rider did wait for the hall, in its own bay (%d ticks)" % [x0, in_bay])


func _rider_watch(w: SimWorld, s: Dictionary, seen: Dictionary) -> void:
	var net: Dictionary = w.sys_state.network13
	for id in net.trips:
		var t: Dictionary = net.trips[id]
		if String(t.phase) != "to_portal" or not (bool(t.get("queued", false)) or _plain_words(String(t.get("reason", ""))) == A25_WAIT):
			continue
		var e: Dictionary = s.a if not Floor11.find_unit(s.a, int(t.unit_id)).is_empty() else s.b
		var unit := Floor11.find_unit(e, int(t.unit_id))
		var fl := Floor11.floor_of(e, unit)
		if unit.is_empty() or fl.is_empty():
			continue
		var pfid := int(net.portals[int(t.portal)].floor_id)
		if int(fl.id) == pfid and (unit.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(Floor11.LIFT_LANDING) < 1.5:
			seen.landing += 1
		elif int(fl.id) != pfid:
			seen.bay += 1


## A30 (reva5 note): arrivals waiting in a link and departures waiting in their bays are one queue by trip id. An IFV arrives from B (the lowest id)
## while three IFVs leave A one after the other (higher ids, sent `t` ticks later): no departure on A's portal floor starts its drive while the
## arrival waits at A's eye for the traffic and their drives touch; everyone finishes.
func test_a30_a_departure_crossing_a_waiting_arrival_waits_its_turn_by_id() -> void:
	var crossed := 0
	for x0 in [3, 8]:
		for t in range(120, 260, 20):
			var st := {"had": {}, "bad": [], "crossed": 0}
			_a25_check("a30 x0 %d t %d" % [x0, t], [{"side": "b", "def": "ifv"}, {"side": "a", "def": "ifv", "s": t}, {"side": "a", "def": "ifv", "s": t + 3},
				{"side": "a", "floor": 1, "def": "ifv", "s": t + 6}], x0, func(w, s): _a30_watch(w, s, st))
			check_eq(st.bad, [], "x0 %d t %d: no departure with a higher id goes ahead of the waiting arrival" % [x0, t])
			crossed += int(st.crossed)
	check(crossed > 0, "a departure waited while the arrival waited at the eye (%d ticks)" % crossed)


func _a30_watch(w: SimWorld, s: Dictionary, st: Dictionary) -> void:
	var net: Dictionary = w.sys_state.network13
	var arr := {}
	for id in net.trips:
		if int(net.trips[id].from) == int(s.b.id):
			arr = net.trips[id]
	var fa: Dictionary = s.a.understrike_floors[0]
	var waiting := not arr.is_empty() and String(arr.phase) == "at_portal" and int(arr.portal) == int(s.pa) and _plain_words(String(arr.get("reason", ""))) in A30_TRAFFIC
	var drive: Array = _arrival_drive(w, arr, s.a, fa) if waiting else []
	for id in net.trips:
		var d: Dictionary = net.trips[id]
		if int(d.from) != int(s.a.id) or String(d.phase) != "to_portal":
			continue
		var unit := Floor11.find_unit(s.a, int(d.unit_id))
		var on_fa := not unit.is_empty() and int(Floor11.floor_of(s.a, unit).get("id", -1)) == int(fa.id)
		var has_order := not unit.is_empty() and (unit.get("uorder", {}) as Dictionary).has("net13_trip")
		var started := has_order and not bool(st.had.get(int(d.id), false))   # its first order of the trip (later legs, after the turn at
		st.had[int(d.id)] = bool(st.had.get(int(d.id), false)) or has_order   # its staging point, are the same drive going on)
		var was_queued := bool(st.get("q", {}).get(int(d.id), false))
		st.get_or_add("q", {})[int(d.id)] = bool(d.get("queued", false))
		if waiting and on_fa and bool(d.get("queued", false)):
			st.crossed += 1
		# a departure given its order by the player's command in the tick the arrival got to the eye was driving first (commands run before the
		# trips); one let out of its queue in that tick, or any start while the arrival already waited, went ahead of it
		if waiting and on_fa and started and int(d.id) > int(arr.id) and (bool(st.get("was_waiting", false)) or was_queued):
			var claim := Trips13._claim(w, fa, unit, d)
			if Trips13.path_gap(claim, drive) < Trips13.body_radius(unit) + Trips13.body_radius(arr.unit):
				st.bad.append("t%d: departure %d started across the drive of arrival %d waiting at the eye" % [w.tick, int(d.id), int(arr.id)])
	st.was_waiting = waiting


## The drive of an arrival standing in its link at the eye of trip.portal on `floor`: to the next bay there, or to the lift landing when its bay is
## held on another floor.
func _arrival_drive(w: SimWorld, t: Dictionary, e: Dictionary, floor: Dictionary) -> Array:
	var r: Dictionary = t.get("reserve", {})
	var target: Vector2
	if not r.is_empty() and int(r.entrance) == int(e.id) and int(r.floor_id) != int(floor.id):
		target = Floor11.LIFT_LANDING
	else:
		var i := (floor.get("vehicles", []) as Array).size()
		target = Floor11.BAYS[i % Floor11.BAYS.size()] + Vector2(0, float(i / Floor11.BAYS.size()) * 1.2)
	return Trips13._drive_pts(floor, Links13.eye(w, int(t.portal)), target)


## B-070 (revc4 f_two_cave: 0.12 tile; A32): an arrival drives from the eye to the far bay past an IFV parked in the near bay. At every portal
## column it gets the best room the geometry allows (positive where any way has room), found here by a search of its own: the widest way over a
## 0.1-tile lattice of the floor (_b070_best). No column is left out; the drive keeps min(ROOM_GAP, best) - tolerance (A33); a column with no positive way is printed for the owner's taste list.
func test_b070_an_arrival_passes_a_parked_ifv_with_room() -> void:
	var got := {}
	var best := {}
	for x0 in range(3, 10):
		var w := _world()
		var s := _pair(w, x0)
		if not check(not s.is_empty(), "x0 %d: fixture" % x0):
			return
		var fb: Dictionary = s.b.understrike_floors[0]
		var parked := Understrike.park_practice_vehicle(w, s.b, fb, "ifv")
		w.submit(_send(w, s.a, s.ifv, s.b))
		var room := INF
		for i in 2500:
			w.step()
			var p: Variant = _floor_pos(s.b, int(s.ifv.id))
			if p != null and int(p[0]) == int(fb.id) and parked.has("ufp"):
				room = minf(room, (p[1] as Vector2).distance_to(parked.ufp) - Trips13.body_radius(s.ifv) - Trips13.body_radius(parked))
			if w.sys_state.network13.trips.is_empty():
				break
		if not check(w.sys_state.network13.trips.is_empty(), "x0 %d: the arrival parks" % x0):
			continue
		var bay: Vector2 = _floor_pos(s.b, int(s.ifv.id))[1]
		got[x0] = snappedf(room, 0.001)
		best[x0] = snappedf(_b070_best(fb, Links13.eye(w, s.pb), bay, parked.ufp, Trips13.body_radius(s.ifv) + Trips13.body_radius(parked),
			0.5 * float(Trips13._bays(s.ifv)) + 0.1), 0.001)
	print("B070 least room to the parked IFV by portal column, drive: %s" % str(got))
	print("B070 best room the geometry allows by portal column:       %s" % str(best))
	for x0 in got:
		var want := minf(Trips13.ROOM_GAP, float(best[x0]))
		print("B070 x0 %d: drive room %.3f, best %.3f, wanted at least %.3f" % [x0, float(got[x0]), float(best[x0]), want - B070_TOL])
		check(float(got[x0]) >= want - B070_TOL, "x0 %d: a visible gap where the geometry allows one (%.3f tiles, best %.3f, gap %.2f)" % [x0,
			float(got[x0]), float(best[x0]), Trips13.ROOM_GAP])
		if float(best[x0]) <= 0.0:
			print("B070 TASTE NOTE x0 %d: no way with room exists; the widest way touches the parked IFV by %.3f tiles" % [x0, -float(best[x0])])


const B070_TOL := 0.02   # tiles: the drive's graph and the lattice (0.1 apart) both sample the floor


## The largest least room `room = |p - at| - need` over every way a vehicle centre can take on `floor` from `from` to `to`: points of a 0.1-tile
## lattice (whole tenths, so it holds the cell edges and the door's ends exactly) on cells a vehicle may stand on, joined to their four neighbours where the floor lets it step (Floor11._cross), crossing a hall wall
## only with `side` of door on both hands. Union-find over the points in order of falling room: the room at which the two ends join.
func _b070_best(floor: Dictionary, from: Vector2, to: Vector2, at: Vector2, need: float, side: float) -> float:
	var g := Floor11._grid(floor)
	var lk := Floor11.locked(floor)
	var nx := 280   # x -8.0 .. 19.9
	var ny := 220   # y -8.0 .. 13.9
	var pos: Array = []
	var cell: Array = []
	var room: Array = []
	var ok: Array = []
	for j in ny:
		for i in nx:
			var p := Vector2(float(i - 80) / 10.0, float(j - 80) / 10.0)
			var c := Vector2i(floori(float(i - 80) / 10.0), floori(float(j - 80) / 10.0))
			pos.append(p)
			cell.append(c)
			ok.append(Floor11._enter(g, c, true))
			room.append(p.distance_to(at) - need)
	var order: Array = []
	for k in pos.size():
		if ok[k]:
			order.append(k)
	order.sort_custom(func(a, b): return room[a] > room[b] or (room[a] == room[b] and a < b))
	var a_k := _b070_nearest(pos, ok, from)
	var b_k := _b070_nearest(pos, ok, to)
	var parent: Array = []
	parent.resize(pos.size())
	var added: Array = []
	added.resize(pos.size())
	added.fill(false)
	for k in order:
		added[k] = true
		parent[k] = k
		var i: int = k % nx
		var j: int = k / nx
		for nb in [[i - 1, j], [i + 1, j], [i, j - 1], [i, j + 1]]:
			if nb[0] < 0 or nb[0] >= nx or nb[1] < 0 or nb[1] >= ny:
				continue
			var m: int = nb[1] * nx + nb[0]
			if added[m] and _b070_step(g, lk, pos[k], cell[k], cell[m], side):
				parent[_b070_root(parent, m)] = _b070_root(parent, k)
		if added[a_k] and added[b_k] and _b070_root(parent, a_k) == _b070_root(parent, b_k):
			return float(room[k])
	return -INF


func _b070_root(parent: Array, k: int) -> int:
	while parent[k] != k:
		parent[k] = parent[parent[k]]
		k = parent[k]
	return k


func _b070_nearest(pos: Array, ok: Array, p: Vector2) -> int:
	var best := -1
	for k in pos.size():
		if ok[k] and (best < 0 or (pos[k] as Vector2).distance_to(p) < (pos[best] as Vector2).distance_to(p)):
			best = k
	return best


## One lattice step from p (in cell cp) to its neighbour in cell cq: the cells' own rule, and through a hall wall only where the door is open for
## `side` on either side of the crossing.
func _b070_step(g: Dictionary, lk: bool, p: Vector2, cp: Vector2i, cq: Vector2i, side: float) -> bool:
	if cp == cq:
		return true
	if not Floor11._cross(g, cp, cq, lk):
		return false
	if Works.is_hall(cp) == Works.is_hall(cq):
		return true
	var outside := cq if Works.is_hall(cp) else cp
	var across := p.x if cp.y != cq.y else p.y
	var u := floorf(across - side + 0.000001)
	while u < across + side - 0.000001:
		if not g.doors.has(Vector2i(int(u), outside.y) if cp.y != cq.y else Vector2i(outside.x, int(u))):
			return false
		u += 1.0
	return true



## dbg36 (make_landing_way, owner rule: G13 never moves a vehicle the player told to stay): a Leviathan on Hold covering the lift landing is
## never moved; the Atlas waits in the cabin, says why and is never set down on it. With no order the same Leviathan makes way, its order
## naming the Atlas (its card shows it), and the Atlas rides on into the link.
func test_dbg36_a_vehicle_on_hold_at_the_landing_is_never_moved_and_one_with_no_order_says_why_it_moves() -> void:
	for hold in [true, false]:
		var w := _world()
		var a := _bunker(w, true)
		var b := _bunker(w, false)
		if not check(not a.is_empty() and not b.is_empty(), "two bunkers"):
			return
		var b3: Dictionary = a.understrike_floors[2]
		var pa := Links13.build_portal_now(w, a, b3, 3)
		var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
		_link(w, pa, pb)
		var lev := Understrike.park_practice_vehicle(w, a, b3, "a_mb_leviathan")
		a.understrike_floors[0].vehicles = []
		var atlas := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
		if not check(not lev.is_empty() and not atlas.is_empty(), "fixture: a Leviathan on B3, an Atlas on B1"):
			return
		w.step()
		if not check(lev.has("ufp") and atlas.has("ufp"), "fixture: both stand on their floors"):
			return
		if hold:
			lev.uorder = {"type": "hold"}
		var at0: Vector2 = lev.ufp
		var events: Array = []
		var errors: Array = []
		w.submit(_send(w, a, atlas, b))
		var entered := false
		var moved := false
		var said := ""
		var why := ""
		var worst := INF
		for i in 1200:
			_step(w, events, errors)
			moved = moved or (lev.ufp as Vector2).distance_to(at0) > 0.01
			var o: Dictionary = lev.get("uorder", {})
			if String(o.get("wait13", "")) != "":
				said = String(o.wait13)
			var aboard := (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(atlas.id))
			if aboard:
				var w13 := String(atlas.get("uorder", {}).get("wait13", atlas.get(Trips13.CABIN_WHY, "")))
				if w13 != "":
					why = w13
			elif atlas.has("ufp") and Floor11.floor_of(a, atlas) == b3:
				worst = minf(worst, Trips13._box_gap(atlas.ufp, float(atlas.get("ufacing", 0.0)), Trips13._hull_half(atlas), lev.ufp,
					float(lev.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(lev)))
			var trip := _only_trip(w)
			if not trip.is_empty() and String(trip.phase) == "in_link":
				entered = true
				break
		check_eq(errors, [], "count_check == [] on every tick (hold %s)" % str(hold))
		check(worst >= 0.0, "the Atlas is never set down on the Leviathan (hold %s, least gap %.3f)" % [str(hold), worst])
		w.step()
		if not check(lev.has("ufp") and atlas.has("ufp"), "fixture: both stand on their floors"):
			return
		if hold:
			check(not moved, "a Leviathan on Hold is never moved")
			check_eq(String(lev.get("uorder", {}).get("type", "")), "hold", "it is still on Hold")
			check(not entered and why.contains("lift landing"), "the Atlas waits in the cabin and says why (%s)" % why)
		else:
			check(moved and entered, "with no order it makes way and the Atlas rides on into the link")
			check_eq(said, Trips13.WAIT_WAY % Trips13._unit_name(atlas), "its order says why it moves, naming the Atlas")


## dbg41 (B-309): the dbg36 make-way fixture (hold off), with a small tank `p` made first on B2 (so its id is lower than the Leviathan's).
func _way_fixture() -> Dictionary:
	var w := _world()
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	if a.is_empty() or b.is_empty():
		return {}
	var b3: Dictionary = a.understrike_floors[2]
	var pa := Links13.build_portal_now(w, a, b3, 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	_link(w, pa, pb)
	var p := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], "a_old_tank")
	var lev := Understrike.park_practice_vehicle(w, a, b3, "a_mb_leviathan")
	a.understrike_floors[0].vehicles = []
	var atlas := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
	if p.is_empty() or lev.is_empty() or atlas.is_empty():
		return {}
	w.step()
	w.submit(_send(w, a, atlas, b))
	return {"w": w, "a": a, "b3": b3, "p": p, "lev": lev, "atlas": atlas}


## dbg41: the loop index of the step in which the Leviathan of _way_fixture is sent to make way, and where to; -1 when it never is.
func _way_give() -> Dictionary:
	var f := _way_fixture()
	if f.is_empty():
		return {"i": -1}
	for i in 1200:
		f.w.step()
		var o: Dictionary = f.lev.get("uorder", {})
		if bool(o.get(Trips13.WAY_KEY, false)):
			return {"i": i, "target": o.target}
	return {"i": -1}


## dbg41: moves `v` from its floor onto `to` at `at`, standing still facing as it parks (the test puts it there: a vehicle that came by lift).
func _put(a: Dictionary, v: Dictionary, to: Dictionary, at: Vector2) -> void:
	Floor11.floor_of(a, v).vehicles.erase(v)
	to.vehicles.append(v)
	v.ufloor = int(to.id)   # so Floor11 does not set it down at a bay as a new arrival
	v.ufp = at
	v.ufacing = Trips13.PARKED_FACING
	v.erase("uorder")


func _lev_gap(f: Dictionary) -> float:
	return Trips13._box_gap(f.p.ufp, float(f.p.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(f.p), f.lev.ufp,
		float(f.lev.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(f.lev))


## dbg41 (B-309 a, orch round23): a lower-id G13 parker already driving to a spot the make-way spot overlaps keeps it (its exemption), so the
## make-way spot is not free (_way_spot asks _spot_clear: a hull driving to a spot holds it). The dbg36 sequence up to the tick before the
## Leviathan is sent; the practice floor is one hull deep, so the tank is put where it could not stand (a query: nothing steps).
func test_dbg41_a_make_way_spot_a_lower_id_parker_drives_to_is_not_given() -> void:
	var give := _way_give()
	if not check(int(give.i) >= 1, "fixture: the Leviathan makes way in the dbg36 sequence (%s)" % str(give)):
		return
	var f := _way_fixture()
	check(int(f.p.id) < int(f.lev.id), "fixture: the tank has the lower id")
	var w: SimWorld = f.w
	for i in int(give.i):
		w.step()
	var to: Vector2 = (give.target as Vector2) + Vector2(2.0, 0.0)   # the tank's spot: clear of the Leviathan now, under it at the make-way spot
	_put(f.a, f.p, f.b3, to + Vector2(3.0, 0.0))
	Trips13._park_order(int(f.b3.id), f.p, to)
	check(Trips13._spot_clear(f.b3, f.p, to, w), "fixture: the tank's spot is clear for it (it keeps it: lower id)")
	check(Trips13._box_gap(give.target, Trips13.PARKED_FACING, Trips13._hull_half(f.lev), to, Trips13.PARKED_FACING, Trips13._hull_half(f.p)) < 0.0,
		"fixture: the make-way spot overlaps the tank's spot")
	var pts: Array = []
	for j in Trips13.LANDING_SPOTS:
		pts.append(Floor11._landing({"id": int(f.atlas.id) + j}, "lift"))
	var spot := Trips13._way_spot(f.a, f.b3, f.lev, Trips13._hulls(f.b3, f.atlas, w), pts, f.atlas, w)
	check(spot.distance_to(give.target) >= 0.01, "the Leviathan is not sent to the spot over the tank's (%s)" % spot)
	check(spot == Vector2.INF or Trips13._spot_clear(f.b3, f.lev, spot, w), "any spot it is sent to is clear by the one test (%s)" % spot)


## dbg41 (B-309 b, orch round23): a vehicle that stops under the make-way spot after the Leviathan was sent there: the make-way order is a
## G13 park order (PARK_KEY), checked again each tick, so the Leviathan stops short and never drives into it on that drive.
func test_dbg41_a_make_way_drive_stops_short_of_a_vehicle_held_on_its_spot() -> void:
	var give := _way_give()
	if not check(int(give.i) >= 1, "fixture: the Leviathan makes way in the dbg36 sequence (%s)" % str(give)):
		return
	var f := _way_fixture()
	var w: SimWorld = f.w
	var worst := INF
	var stopped := false
	for i in int(give.i) + 400:
		var waying := bool(f.lev.get("uorder", {}).get(Trips13.WAY_KEY, false))   # the make-way drive, up to and with the tick it ends
		w.step()
		if i == int(give.i):
			check(bool(f.lev.get("uorder", {}).get(Trips13.WAY_KEY, false)), "fixture: the Leviathan was just sent to make way")
			check(bool(f.lev.get("uorder", {}).get(Trips13.PARK_KEY, false)), "its make-way order is a G13 park order (park13)")
			_put(f.a, f.p, f.b3, (give.target as Vector2) + Vector2(2.0, 0.0))
			check(_lev_gap(f) >= 0.0, "fixture: the stopped tank is clear of the Leviathan where it stands now")
		if i > int(give.i) and waying:
			worst = minf(worst, _lev_gap(f))
		stopped = stopped or (i > int(give.i) and waying and f.lev.has(Trips13.PARK_WHY))
	check(worst >= 0.0, "its make-way drive never drives into the stopped tank (least gap %.3f)" % worst)
	check(stopped, "it stops short and waits (PARK_WHY)")
	check(f.p.get("uorder", {}).is_empty() and (f.p.ufp as Vector2).distance_to((give.target as Vector2) + Vector2(2.0, 0.0)) < 0.01, "the tank still stands where it stopped")


## dbg41 (B-309 drive-on, orch round23): a vehicle that drives on by lift to its home floor is given a bay checked clear (_spot_clear), not
## the bay of its list index when a hull stands there.
func test_dbg41_drive_on_gives_a_bay_no_hull_stands_on() -> void:
	var w := _world()
	var a := _bunker(w, true)
	if not check(not a.is_empty(), "a bunker"):
		return
	var f1: Dictionary = a.understrike_floors[0]
	var f2: Dictionary = a.understrike_floors[1]
	var b3: Dictionary = a.understrike_floors[2]
	var x := Understrike.park_practice_vehicle(w, a, f2, "a_old_tank")
	var u := Understrike.park_practice_vehicle(w, a, b3, "a_old_tank")
	var u2 := Understrike.park_practice_vehicle(w, a, b3, "a_old_tank")
	if not check(not x.is_empty() and not u.is_empty() and not u2.is_empty(), "fixture: three tanks"):
		return
	w.step()
	var bays: Array = Floor11.bay_points(f1)
	_put(a, u, f1, bays[0])
	_put(a, u2, f1, bays[bays.size() - 1])
	if not check(Trips13._over_full(f1), "fixture: B1 is over full (%d vehicles)" % f1.vehicles.size()):
		return
	var i := (f2.vehicles as Array).size()
	var listed := Trips13._bay_spot(f2, i, u)
	x.ufp = listed   # it stands in the bay of the next list index
	x.ufacing = Trips13.PARKED_FACING
	check(not Trips13._spot_clear(f2, u, listed, w), "fixture: the bay of its list index is not clear")
	Trips13._drive_on(w, {"id": 1, "kind": "send", "home": int(f2.id), "portal": 0}, a, u)
	var o: Dictionary = u.get("uorder", {})
	if not check(o.get("target") is Vector2 and int(o.get("floor_id", -1)) == int(f2.id), "it drives on to its home floor: %s" % str(o)):
		return
	check(bool(o.get(Trips13.PARK_KEY, false)), "with a G13 park order")
	check(Trips13._box_gap(o.target, Trips13.PARKED_FACING, Trips13._hull_half(u), x.ufp, Trips13.PARKED_FACING, Trips13._hull_half(x)) >= 0.0,
		"its bay is clear of the tank standing in B2 (%s vs %s)" % [o.target, x.ufp])
