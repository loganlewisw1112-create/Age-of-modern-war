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
func _pair(w: SimWorld) -> Dictionary:
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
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
	check_eq(w.preview_command(_send(w, a, lev, b)), "Bunker 2 has no free vehicle bay on B1, its portal floor.",
		"a 2-bay no-lift send to a 1-free portal floor")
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
