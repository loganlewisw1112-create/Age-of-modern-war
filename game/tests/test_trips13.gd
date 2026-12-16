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
func _chamber_run(def: String, gap: int, third := false, cancel_at := -1) -> Dictionary:
	var w := _world()
	var s := _pair(w)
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
	var stage_with_arrival := 0
	var setoff_on_lane := false
	var passed := 99.0
	var big_trip := -1
	var cancel_refusal := "-"
	var cancelled := false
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
			if p == null or not phase_of.has(int(u.id)):
				continue
			if int(u.id) == int(big.id) and (p[1] as Vector2).distance_to(bay_start) < 0.05:
				continue   # still in its bay: parked vehicles are G12's business, only measured below
			moving.append([u, p])
		for x in moving.size():
			for y in range(x + 1, moving.size()):
				var in_zone: bool = (moving[x][1][1] as Vector2).y < 0.5 and (moving[y][1][1] as Vector2).y < 0.5
				if moving[x][1][0] == moving[y][1][0]:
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
			break
	return {"worst": worst, "hall_worst": hall_worst, "done": done, "ticks": ticks, "errors": errors, "stage_with_arrival": stage_with_arrival,
		"setoff_on_lane": setoff_on_lane, "passed_parked": passed, "cancelled": cancelled, "cancel_refusal": cancel_refusal, "refusals": refusals.filter(func(r): return r != "")}


## Sweeps `gaps` and checks every run that was accepted. Returns {runs, staged: runs where the IFV was at the mouth or on the lane while the big
## one was in the chamber, setoff: runs where the big one started with the IFV on its way in}.
func _chamber_sweep(def: String, gaps: Array, third := false, cancel_at := -1) -> Dictionary:
	var out := {"runs": 0, "staged": 0, "setoff": 0, "hall": 0.0, "cancelled": 0}
	for gap in gaps:
		var r := _chamber_run(def, int(gap), third, cancel_at)
		if r.has("skip"):
			continue
		var tag := "%s, gap %d, third %s, cancel %d" % [def, int(gap), str(third), cancel_at]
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
		check(bool(r.done), "%s: both trips finished, no deadlock (tick %d)" % [tag, int(r.ticks)])
		check_eq(r.errors, [], "%s: count check clean" % tag)
	return out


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
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % tag)
	for step in [1, 40, 400, 800]:
		w.run_ticks(step)
		loaded.run_ticks(step)
		check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash %d ticks on" % [tag, step])
	check_eq(String(loaded.sys_state.network13.trips[int(f.tid)].phase), "held", "%s: still trapped after load" % tag)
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
