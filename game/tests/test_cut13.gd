extends "res://tests/test_base.gd"
## G13 LOG-02a: a cut route with a vehicle in transit (Trips13.on_cut and the held / returning / at_portal phases;
## CONTRACTS C7 with A7, A9, A10, A18, R11). The fixture is the one of test_trips13.gd (same helpers, kept in step).

const SaveSystem = preload("res://sim/save_system.gd")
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




## Run until the trip is in the link at or past `permille` of its length (from its own start end).
func _run_to(w: SimWorld, tid: int, permille: int, events: Array, errors: Array) -> Dictionary:
	for i in 1200:
		var trip: Dictionary = w.sys_state.network13.trips.get(tid, {})
		if not trip.is_empty() and String(trip.phase) == "in_link":
			var link: Dictionary = w.sys_state.network13.links[int(trip.route[trip.leg])]
			var span := int(link.length) * 1000
			var done := int(trip.pos) if int(trip.dir) > 0 else span - int(trip.pos)
			if done * 1000 >= span * permille:
				return trip
		_step(w, events, errors)
	return {}


func _run_until(w: SimWorld, tid: int, phase: String, events: Array, errors: Array, limit := 1500) -> bool:
	for i in limit:
		var trip: Dictionary = w.sys_state.network13.trips.get(tid, {})
		if trip.is_empty() or String(trip.phase) == phase:
			return not trip.is_empty()
		_step(w, events, errors)
	return false


func _run_out(w: SimWorld, events: Array, errors: Array, limit := 2000) -> void:
	for i in limit:
		if w.sys_state.network13.trips.is_empty():
			return
		_step(w, events, errors)


func _fill(w: SimWorld, entrance: Dictionary) -> void:
	for floor in entrance.understrike_floors:
		while Floor11.arrival_free(floor) > 0:
			if Understrike.park_practice_vehicle(w, entrance, floor, "ifv").is_empty():
				break


func _started(w: SimWorld, s: Dictionary, events: Array, errors: Array) -> int:
	w.submit(_send(w, s.a, s.ifv, s.b))
	_step(w, events, errors)
	return int(_only_trip(w).get("id", -1))


# ---------------------------------------------------------------- cut ahead: wait, turn back, park
func test_cut_ahead_holds_then_turns_back_and_parks() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	if not check(not trip.is_empty(), "30 % into the link"):
		return
	check_eq(Links13.cut(w, int(s.lid), "cave_in"), "", "a cave-in in the middle")
	check_eq(String(trip.phase), "held", "the IFV ahead of the cut is held")
	check_eq(String(trip.reason), "Stopped: the link is blocked ahead (cave-in). Waiting.", "with the reason")
	var held_at := w.tick
	check(_run_until(w, tid, "returning", events, errors), "it turns back")
	check_eq(w.tick - held_at, 200, "after CUT_WAIT_TICKS")
	check_eq(String(trip.reason), "Turned back: the link is blocked.", "reason")
	check(not s.b.understrike_floors[0].has("net13_reserved"), "the bay at Bunker 2 is released")
	check_eq(_events(events, "Network13TripReturning").size(), 1, "one Network13TripReturning")
	_run_out(w, events, errors)
	var ended := _events(events, "Network13TripEnded")
	check(ended.size() == 1 and String(ended[0].result) == "returned", "TripEnded returned (%s)" % [ended])
	check(_in_vehicles(s.a, int(s.ifv.id)), "parked back in Bunker 1")
	check_eq(errors, [], "count_check == [] on every tick")


func test_no_free_bay_waits_at_the_portal_then_goes_on() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	_fill(w, s.a)
	check_eq(Links13.cut(w, int(s.lid), "cave_in"), "", "cut")
	check(_run_until(w, tid, "at_portal", events, errors), "back at its own portal with no bay free")
	check_eq(String(trip.reason), "Waiting at the portal: no free bay on B1.", "reason")
	check_eq(int(trip.unit.id), int(s.ifv.id), "the unit waits inside the trip")
	for i in 60:
		_step(w, events, errors)
	check_eq(String(trip.phase), "at_portal", "still waiting")
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	link.state = "open"   # the crews reopened it (Links13 reopen, WP2a)
	link.erase("cut")
	check(_run_until(w, tid, "in_link", events, errors, 21), "within 20 ticks it enters the link again")
	check_eq(int(s.b.understrike_floors[0].get("net13_reserved", {}).get(tid, 0)), 1, "with a new bay at Bunker 2")
	_run_out(w, events, errors)
	check_eq(_events(events, "Network13TripArrived").size(), 1, "and arrives")
	check(_in_vehicles(s.b, int(s.ifv.id)), "in Bunker 2")
	check_eq(errors, [], "count_check == [] on every tick, at_portal included")


func test_reopen_while_held_goes_on() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	Links13.cut(w, int(s.lid), "damage")
	check_eq(String(trip.reason), "Stopped: the link is blocked ahead (collapse). Waiting.", "damage reads as a collapse")
	for i in 50:
		_step(w, events, errors)
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	link.state = "open"
	link.erase("cut")
	_step(w, events, errors)
	check_eq(String(trip.phase), "in_link", "held trips resume at once")
	check_eq(String(trip.reason), "", "reason cleared")
	_run_out(w, events, errors)
	check_eq(_events(events, "Network13TripArrived").size(), 1, "arrives at Bunker 2")
	check_eq(errors, [], "count_check == [] on every tick")


func test_cut_behind_arrives() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 600, events, errors)
	Links13.cut(w, int(s.lid), "cave_in", 5)
	check_eq(String(trip.phase), "in_link", "past the cut: goes on")
	_run_out(w, events, errors)
	check_eq(_events(events, "Network13TripArrived").size(), 1, "arrives")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- reroute
func test_cut_reroutes_through_a_third_bunker() -> void:
	var w := _world()
	var a := _bunker(w, true)
	var b := _bunker(w, false)
	var c := _bunker(w, false)
	if not check(not a.is_empty() and not b.is_empty() and not c.is_empty(), "three bunkers"):
		return
	var p := {}
	for pair in [["a1", a, 3], ["a2", a, 9], ["b1", b, 3], ["b2", b, 9], ["c1", c, 3], ["c2", c, 9]]:
		p[pair[0]] = Links13.build_portal_now(w, pair[1], pair[1].understrike_floors[0], pair[2])
		check(int(p[pair[0]]) >= 0, "portal %s" % pair[0])
	var ab := _link(w, p.a1, p.b1, 20)
	_link(w, p.a2, p.c1, 20)
	_link(w, p.c2, p.b2, 20)
	var ifv: Dictionary = a.understrike_floors[0].vehicles[0]
	var events: Array = []
	var errors: Array = []
	w.submit(_send(w, a, ifv, b))
	_step(w, events, errors)
	var trip := _only_trip(w)
	check_eq(trip.route, [ab], "the direct link first (cheapest)")
	var tid := int(trip.id)
	_run_to(w, tid, 300, events, errors)
	Links13.cut(w, ab, "cave_in")
	_run_out(w, events, errors, 4000)
	var arrived := _events(events, "Network13TripArrived")
	check(arrived.size() == 1 and int(arrived[0].building_id) == int(b.id), "arrives at Bunker 2 by way of Bunker 3")
	check(_in_vehicles(b, int(ifv.id)), "parked in Bunker 2")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- lost bunkers and captures (A7, C7)
func test_destination_destroyed_mid_link() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	w.destroy(int(s.b.id), "test", 1)
	check_eq(String(trip.phase), "returning", "heading to the dead bunker: it turns back")
	check_eq(String(trip.reason), "Bunker 2 was destroyed.", "with the reason")
	check_eq(Network13.count_check(w), [], "consistent at once")
	_run_out(w, events, errors)
	check(_in_vehicles(s.a, int(s.ifv.id)), "parked back in Bunker 1")
	check_eq(errors, [], "count_check == [] on every tick")


func test_both_ends_destroyed_strands_the_unit() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	w.events = []
	w.destroy(int(s.a.id), "test", 1)
	check_eq(String(trip.phase), "in_link", "the far end lives: it goes on")
	w.destroy(int(s.b.id), "test", 1)
	var lost := w.events.filter(func(ev): return String(ev.type) == "Network13UnitsLost")
	check_eq(lost.size(), 1, "one Network13UnitsLost")
	check(lost.size() == 1 and int(lost[0].count) == 1 and int(lost[0].trip_id) == tid, "count 1, its trip")
	check(w.events.any(func(ev): return String(ev.type) == "EntityDestroyed" and int(ev.id) == int(s.ifv.id) and String(ev.cause) == "network13_stranded"),
		"destroyed with cause network13_stranded")
	check(w.sys_state.network13.trips.is_empty(), "trip gone")
	check(not w.entities.has(int(s.ifv.id)), "no ghost on the surface")
	check_eq(Network13.count_check(w), [], "consistent")


func test_capture_of_the_destination() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	w.factions[1].faction_def = "machine"
	s.b.owner = 1
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	check(not Links13.usable(w, link), "the link is unusable across owners")
	check(_run_until(w, tid, "held", events, errors, 21), "held within 20 ticks")
	check_eq(String(trip.reason), "Waiting: Bunker 2 is in enemy hands.", "reason")
	check(_run_until(w, tid, "returning", events, errors), "then turns back")
	check_eq(Trips13.find_route(w, int(s.b.id), int(s.a.id)), [], "no usable link for the captor")
	_run_out(w, events, errors)
	check(_in_vehicles(s.a, int(s.ifv.id)), "parked back in Bunker 1")
	check_eq(errors, [], "count_check == [] on every tick")


func test_lined_link_cannot_be_cut() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	w.sys_state.network13.links[int(s.lid)].lined = true
	check_eq(Links13.cut(w, int(s.lid), "damage"), "This link is lined and cannot collapse.", "lined")
	check_eq(String(trip.phase), "in_link", "the trip goes on")
	_run_out(w, events, errors)
	check_eq(_events(events, "Network13TripArrived").size(), 1, "arrives")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- save and load in every phase
func _save_check(w: SimWorld, label: String) -> void:
	var path := "user://trips13-%s.sav" % label
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(400)
	twin.run_ticks(400)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash 400 ticks on" % label)
	check_eq(Network13.count_check(loaded), [], "%s: consistent after load" % label)


func test_save_in_every_phase() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	_save_check(w, "to_portal")
	var trip := _run_to(w, tid, 300, events, errors)
	_save_check(w, "in_link")
	_fill(w, s.a)
	Links13.cut(w, int(s.lid), "cave_in")
	_save_check(w, "held")
	check(_run_until(w, tid, "returning", events, errors), "returning")
	_save_check(w, "returning")
	check(_run_until(w, tid, "at_portal", events, errors), "at_portal")
	_save_check(w, "at_portal")
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	link.state = "open"
	link.erase("cut")
	check(_run_until(w, tid, "to_bay", events, errors), "to_bay")
	_save_check(w, "to_bay")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- slice review B
## A vehicle past the cut that is turned back toward it (its destination is captured) never drives through the rock.
func test_turned_back_toward_a_cut_never_passes_it() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 600, events, errors)
	if not check(not trip.is_empty(), "60 % into the link"):
		return
	var dir := int(trip.dir)
	check_eq(Links13.cut(w, int(s.lid), "cave_in", 5 if dir > 0 else LENGTH - 5), "", "a cave-in behind it")
	var at := int(w.sys_state.network13.links[int(s.lid)].cut.at) * 1000
	w.factions[1].faction_def = "machine"
	s.b.owner = 1
	var turned := false
	var passed := false
	for i in 1500:
		_step(w, events, errors)
		turned = turned or int(trip.dir) == -dir
		passed = passed or (int(trip.pos) < at if dir > 0 else int(trip.pos) > at)
	check(turned, "it turned back toward the cut")
	check(not passed, "and never passed it")
	check(w.sys_state.network13.trips.has(tid), "the trip still holds the IFV")
	check_eq(errors, [], "count_check == [] on every tick")


## Waiting at the portal when that bunker is captured and the link is shut: the bay kept at the destination is given back.
func test_captured_while_waiting_gives_the_bay_back() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	_fill(w, s.a)
	Links13.cut(w, int(s.lid), "cave_in")
	if not check(_run_until(w, tid, "at_portal", events, errors), "waiting at Bunker 1's portal"):
		return
	check(Trips13._ensure_bay(w, trip, trip.unit, int(s.a.id), [int(s.lid)]), "with a bay kept at Bunker 2 (it waited for a full link)")
	check(s.b.understrike_floors[0].has("net13_reserved"), "the bay is reserved")
	w.factions[1].faction_def = "machine"
	s.a.owner = 1
	for i in 25:
		_step(w, events, errors)
	check(not s.b.understrike_floors[0].has("net13_reserved"), "the bay at Bunker 2 is free again")
	check_eq(String(trip.reason), "Waiting at the portal: Bunker 1 is in enemy hands.", "and the player is told why")
	var link: Dictionary = w.sys_state.network13.links[int(s.lid)]
	link.state = "open"
	link.erase("cut")
	_run_out(w, events, errors)
	check(_in_vehicles(s.b, int(s.ifv.id)), "once the link is open it drives to Bunker 2 and parks")
	check_eq(errors, [], "count_check == [] on every tick")
