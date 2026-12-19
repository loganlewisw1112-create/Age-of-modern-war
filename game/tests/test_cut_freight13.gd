extends "res://tests/test_base.gd"
## G13 slice 2 WP8a: freight in transit when the way is lost (LOG-02b b1-b3; s2-contracts D3, D5, D6; CONTRACTS C7, A7).
## A cut reroutes a loaded carrier via C, or holds it with the reason, then turns it back and its goods go into A's Storage;
## a destroyed destination turns it back; both ends destroyed: goods leave the ledger once and one Network13UnitsLost counts
## the passenger too; a captured far end holds then turns back. Goods are counted once on every tick (count_check, invariant L).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const LENGTH := 20
const CARRIER := "a_g13_carrier"
const FUEL := 5000


func _world() -> SimWorld:
	var w := make_world({"network13": true})
	w.factions[0].stock["fuel"] = FUEL
	return w


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


func _bunker(w: SimWorld) -> Dictionary:
	var e := _entrance(w, 0)
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	return e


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


## A and B with one link; a carrier on A's B1 carrying 200 fuel and an IFV. {a, b, lid, carrier, ifv}
func _pair(w: SimWorld) -> Dictionary:
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	var s := {"a": a, "b": b, "lid": _link(w, pa, pb)}
	return _loaded(w, s)


func _loaded(w: SimWorld, s: Dictionary) -> Dictionary:
	var a: Dictionary = s.a
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], CARRIER)
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	if carrier.is_empty() or ifv.is_empty():
		return {}
	(a.understrike_floors[0].vehicles as Array).erase(ifv)   # aboard, as a finished network13_load_vehicle leaves it
	carrier.cargo = {"goods": {"fuel": 200}, "vehicle": ifv}
	s.carrier = carrier
	s.ifv = ifv
	return s


func _send(e: Dictionary, unit: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(unit.id), "to_bunker": int(to.id)}


func _step(w: SimWorld, events: Array, errors: Array) -> void:
	w.step()
	events.append_array(w.events)
	for e in Network13.count_check(w):
		errors.append("tick %d: %s" % [w.tick, e])
	for lid in w.sys_state.network13.links:
		var link: Dictionary = w.sys_state.network13.links[lid]
		if int(link.get("load", Trips13._link_load(w, int(lid)))) != Trips13._link_load(w, int(lid)):
			errors.append("tick %d: link %d load %d != recount %d" % [w.tick, int(lid), int(link.load), Trips13._link_load(w, int(lid))])


func _events(events: Array, type: String) -> Array:
	return events.filter(func(ev): return String(ev.type) == type)


func _in_vehicles(entrance: Dictionary, id: int) -> bool:
	for floor in entrance.understrike_floors:
		for u in floor.get("vehicles", []):
			if int(u.id) == id:
				return true
	return false


func _started(w: SimWorld, s: Dictionary, events: Array, errors: Array) -> int:
	w.submit(_send(s.a, s.carrier, s.b))
	_step(w, events, errors)
	return int(Network13.trip_of(w, int(s.carrier.id)).get("id", -1))


func _run_to(w: SimWorld, tid: int, permille: int, events: Array, errors: Array) -> Dictionary:
	for i in 1500:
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


func _run_out(w: SimWorld, events: Array, errors: Array, limit := 4000) -> void:
	for i in limit:
		if w.sys_state.network13.trips.is_empty():
			return
		_step(w, events, errors)


# ---------------------------------------------------------------- b1: reroute via C
func test_cut_reroutes_freight_via_c() -> void:
	var w := _world()
	var a := _bunker(w)
	var b := _bunker(w)
	var c := _bunker(w)
	if not check(not a.is_empty() and not b.is_empty() and not c.is_empty(), "three bunkers"):
		return
	var p := {}
	for pair in [["a1", a, 3], ["a2", a, 9], ["b1", b, 3], ["b2", b, 9], ["c1", c, 3], ["c2", c, 9]]:
		p[pair[0]] = Links13.build_portal_now(w, pair[1], pair[1].understrike_floors[0], pair[2])
		check(int(p[pair[0]]) >= 0, "portal %s" % pair[0])
	var ab := _link(w, p.a1, p.b1, 20)
	_link(w, p.a2, p.c1, 20)
	_link(w, p.c2, p.b2, 20)
	var s := _loaded(w, {"a": a, "b": b})
	if not check(not s.is_empty(), "loaded carrier"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	check_eq(w.sys_state.network13.trips[tid].route, [ab], "the direct link first")
	_run_to(w, tid, 300, events, errors)
	check_eq(Links13.cut(w, ab, "cave_in"), "", "cut A-B")
	_run_out(w, events, errors)
	var arrived := _events(events, "Network13TripArrived")
	check(arrived.size() == 1 and int(arrived[0].building_id) == int(b.id), "arrives at Bunker 2 by way of Bunker 3")
	check_eq(Stock13.stock_of(w, b, "fuel"), 200, "the 200 fuel reached Bunker 2")
	check_eq(int(w.factions[0].stock.fuel), FUEL, "nothing lost")
	check_eq(int(Trips13.passenger_of(s.carrier).get("id", -1)), int(s.ifv.id), "the IFV still aboard")
	check_eq(errors, [], "count_check == [] on every tick (goods once, link.load)")


# ---------------------------------------------------------------- b2: held with the reason, then back; goods into A
func test_cut_with_no_other_route_holds_then_returns_goods_to_a() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	check_eq(Links13.cut(w, int(s.lid), "cave_in"), "", "a cave-in ahead")
	_step(w, events, errors)
	check_eq(String(trip.phase), "held", "held")
	check_eq(String(trip.reason), "Stopped: the link is blocked ahead (cave-in). Waiting.", "with the reason")
	check(_run_until(w, tid, "returning", events, errors), "then turns back")
	_run_out(w, events, errors)
	check(_in_vehicles(s.a, int(s.carrier.id)), "parked back in Bunker 1")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), 200, "its 200 fuel went into Bunker 1's Storage")
	check(Trips13.goods_of(s.carrier).is_empty(), "nothing left in the cargo")
	check_eq(int(w.factions[0].stock.fuel), FUEL, "the ledger is unchanged")
	check_eq(_events(events, "Network13TripEnded").filter(func(ev): return String(ev.result) == "returned").size(), 1, "one returned trip")
	check_eq(errors, [], "count_check == [] on every tick")


func test_sabotage_has_words() -> void:
	check_eq(String(Trips13.CAUSE_WORDS.get("sabotage", "")), "sabotage", "CAUSE_WORDS sabotage")


# ---------------------------------------------------------------- b3: ends destroyed or captured
func test_destination_destroyed_turns_back_with_the_goods() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	var trip := _run_to(w, tid, 300, events, errors)
	w.destroy(int(s.b.id), "test", 1)
	check_eq(String(trip.phase), "returning", "turns back")
	check_eq(Network13.count_check(w), [], "consistent at once")
	_run_out(w, events, errors)
	check(_in_vehicles(s.a, int(s.carrier.id)), "parked back in Bunker 1")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), 200, "goods back in Bunker 1")
	check_eq(int(w.factions[0].stock.fuel), FUEL, "the ledger is unchanged")
	check_eq(errors, [], "count_check == [] on every tick")


func test_both_ends_destroyed_loses_goods_once() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var events: Array = []
	var errors: Array = []
	var tid := _started(w, s, events, errors)
	_run_to(w, tid, 300, events, errors)
	w.events = []
	w.destroy(int(s.a.id), "test", 1)
	w.destroy(int(s.b.id), "test", 1)
	var lost := w.events.filter(func(ev): return String(ev.type) == "Network13UnitsLost")
	check_eq(lost.size(), 1, "one Network13UnitsLost")
	check(lost.size() == 1 and int(lost[0].count) == 2, "count 2: the carrier and its IFV")
	check_eq(int(w.factions[0].stock.fuel), FUEL - 200, "200 fuel left the ledger")
	check(w.events.any(func(ev): return String(ev.type) == "EntityDestroyed" and int(ev.id) == int(s.ifv.id)), "the IFV destroyed with it")
	check(not w.entities.has(int(s.carrier.id)) and not w.entities.has(int(s.ifv.id)), "no ghosts on the surface")
	check(w.sys_state.network13.trips.is_empty(), "trip gone")
	check_eq(Network13.count_check(w), [], "consistent")
	for i in 200:
		_step(w, events, errors)
	check_eq(int(w.factions[0].stock.fuel), FUEL - 200, "lost once only")
	check_eq(errors, [], "count_check == [] on every tick after")


func test_capture_of_the_far_end_holds_then_brings_the_goods_back() -> void:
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
	check(_run_until(w, tid, "held", events, errors, 21), "held within 20 ticks")
	check_eq(String(trip.reason), "Waiting: Bunker 2 is in enemy hands.", "reason")
	check(_run_until(w, tid, "returning", events, errors), "then turns back")
	_run_out(w, events, errors)
	check(_in_vehicles(s.a, int(s.carrier.id)), "parked back in Bunker 1")
	check_eq(Stock13.stock_of(w, s.a, "fuel"), 200, "goods back in Bunker 1")
	check_eq(int(Trips13.passenger_of(s.carrier).get("id", -1)), int(s.ifv.id), "the IFV still aboard")
	check_eq(errors, [], "count_check == [] on every tick")


func test_bunker_destroyed_with_a_parked_loaded_carrier() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	w.events = []
	w.destroy(int(s.a.id), "test", 1)
	check_eq(int(w.factions[0].stock.fuel), FUEL - 200, "its cargo left the ledger with it")
	check(w.events.any(func(ev): return String(ev.type) == "EntityDestroyed" and int(ev.id) == int(s.ifv.id)), "the passenger died with it")
	check_eq(Network13.count_check(w), [], "consistent")


# A41: G12 combat destroys the bunker while a carrier on a job stands loaded on its floor: the goods leave the ledger exactly once,
# with one Network13StockLost naming them; the job's trip ends and nothing is counted twice afterwards.
func test_carrier_killed_on_a_floor_loses_its_goods_once() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	a.understrike_floors[0].vehicles.append(s.ifv)   # the IFV gets off: a job carrier carries goods only
	s.carrier.cargo = {"goods": {"fuel": 200}, "vehicle": {}}
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(a.id), "to": int(s.b.id), "carrier": int(s.carrier.id),
		"trip": -1, "state": "assigned", "goods": {}, "want": {"fuel": 200}, "ticks": 0, "reason": ""}
	check_eq(Trips13.start_carrier(w, ship), "", "job started")
	var events: Array = []
	var errors: Array = []
	for i in 600:   # A53: it drives to the portal floor and kneels there, goods aboard
		_step(w, events, errors)
		if Trips13.carrier_at(w, w.sys_state.network13.trips.get(int(ship.trip), {})) == "source":
			break
	check_eq(Trips13.carrier_at(w, w.sys_state.network13.trips.get(int(ship.trip), {})), "source", "loading on the floor")
	w.events = []
	w.destroy(int(a.id), "combat", 1)
	var lost := w.events.filter(func(ev): return String(ev.type) == "Network13StockLost" and int(ev.get("unit_id", -1)) == int(s.carrier.id))
	check_eq(lost.size(), 1, "one loss alert for the carrier's goods")
	if lost.size() == 1:
		check_eq([String(lost[0].key), int(lost[0].amount), int(lost[0].building_id)], ["fuel", 200, int(a.id)], "it names the goods and the bunker")
	check(w.events.any(func(ev): return String(ev.type) == "EntityDestroyed" and int(ev.id) == int(s.carrier.id)), "the carrier died")
	check_eq(int(w.factions[0].stock.fuel), FUEL - 200, "its cargo left the ledger")
	check(not w.sys_state.network13.trips.has(int(ship.trip)), "the job's trip is over")
	for i in 300:
		_step(w, events, errors)
	check_eq(int(w.factions[0].stock.fuel), FUEL - 200, "only once")
	check_eq(_events(events, "Network13StockLost").filter(func(ev): return int(ev.get("unit_id", -1)) == int(s.carrier.id)).size(), 0,
		"no second loss alert")
	check_eq(errors, [], "count_check == [] on every tick")
