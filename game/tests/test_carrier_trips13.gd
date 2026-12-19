extends "res://tests/test_base.gd"
## G13 slice 2 WP8a: carrier trips (LOG-01d d2/d3 behaviour, LOG-01e e2/e3; s2-contracts D3, D6, D7, D11).
## Load / unload a vehicle on a floor (vehicle_ticks), set home, send a loaded carrier A -> B and A -> C -> B, a freight job's
## legs through Trips13.start_carrier, link.load kept, cargo counted once every tick (count_check + invariant L), save in every phase.
## Fixture: practice bunkers with a small Storage on B3, portals on B1, open links written as C3 shows (as test_trips13).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const SaveSystem = preload("res://sim/save_system.gd")

const LENGTH := 20
const CARRIER := "a_g13_carrier"


func _world() -> SimWorld:
	var w := make_world({"network13": true})
	w.factions[0].stock["fuel"] = 5000
	w.factions[0].stock["ore"] = 5000
	return w


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


## A three-floor practice bunker with a small Storage on B3 and nothing parked.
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


## A and B, portals on both B1 at x = 3, one open link, a carrier parked on A's B1. {a, b, pa, pb, lid, carrier}
func _pair(w: SimWorld) -> Dictionary:
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], CARRIER)
	if carrier.is_empty():
		return {}
	return {"a": a, "b": b, "pa": pa, "pb": pb, "lid": _link(w, pa, pb), "carrier": carrier}


func _cmd(type: String, e: Dictionary, extra: Dictionary) -> Dictionary:
	var c := {"type": type, "issuer": 0, "building_id": int(e.id)}
	c.merge(extra)
	return c


func _send(e: Dictionary, unit: Dictionary, to: Dictionary) -> Dictionary:
	return _cmd("network13_send_vehicle", e, {"vehicle_id": int(unit.get("id", -1)), "to_bunker": int(to.id)})


func _goods(w: SimWorld, carrier: Dictionary, goods: Dictionary) -> void:
	carrier.cargo = {"goods": goods.duplicate(), "vehicle": {}}


func _step(w: SimWorld, events: Array, errors: Array) -> void:
	w.step()
	events.append_array(w.events)
	for e in Network13.count_check(w):
		errors.append("tick %d: %s" % [w.tick, e])
	for lid in w.sys_state.network13.links:   # D3: link.load equals the recount every tick (count_check 4d checks it once kept)
		var link: Dictionary = w.sys_state.network13.links[lid]
		if int(link.get("load", Trips13._link_load(w, int(lid)))) != Trips13._link_load(w, int(lid)):
			errors.append("tick %d: link %d load %d != %d" % [w.tick, int(lid), int(link.load), Trips13._link_load(w, int(lid))])


func _events(events: Array, type: String) -> Array:
	return events.filter(func(ev): return String(ev.type) == type)


func _in_vehicles(entrance: Dictionary, id: int) -> bool:
	for floor in entrance.understrike_floors:
		for u in floor.get("vehicles", []):
			if int(u.id) == id:
				return true
	return false


func _run_out(w: SimWorld, events: Array, errors: Array, limit := 3000) -> void:
	for i in limit:
		if w.sys_state.network13.trips.is_empty() and w.sys_state.network13.get("loads", {}).is_empty():
			return
		_step(w, events, errors)


## Loads `vehicle` on the carrier and steps until it is aboard. Returns the tick it went aboard (-1: never).
func _load(w: SimWorld, s: Dictionary, vehicle: Dictionary, events: Array, errors: Array) -> int:
	w.submit(_cmd("network13_load_vehicle", s.a, {"carrier_id": int(s.carrier.id), "vehicle_id": int(vehicle.id)}))
	for i in 1000:
		var was := _in_vehicles(s.a, int(vehicle.id))
		_step(w, events, errors)
		if not (Trips13.passenger_of(s.carrier) as Dictionary).is_empty():
			check(was, "on the floor the tick before it goes aboard")
			check(not _in_vehicles(s.a, int(vehicle.id)), "out of floor.vehicles the tick it enters cargo")
			return w.tick
	return -1


# ---------------------------------------------------------------- refusals (D7, A39)
func test_load_unload_and_set_home_refusals() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var carrier: Dictionary = s.carrier
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	var load := func(cid: int, vid: int) -> Dictionary:
		return _cmd("network13_load_vehicle", a, {"carrier_id": cid, "vehicle_id": vid})
	check_eq(w.preview_command(_cmd("network13_load_vehicle", a, {"carrier_id": "x", "vehicle_id": int(ifv.id)})), "This order is not valid.", "not an id")
	check_eq(w.preview_command(load.call(int(ifv.id), int(ifv.id))), "Choose a carrier.", "an IFV is no carrier")
	check_eq(w.preview_command(load.call(int(carrier.id), int(carrier.id))), "Park the vehicle on the carrier's floor.", "not itself")
	# a vehicle on another floor
	var far := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], "ifv")
	check_eq(w.preview_command(load.call(int(carrier.id), int(far.id))), "Park the vehicle on the carrier's floor.", "another floor")
	(a.understrike_floors[1].vehicles as Array).erase(far)
	# a vehicle that does not fit (a borer is not on CARRY_FITS)
	(a.understrike_floors[0].vehicles as Array).erase(ifv)
	var atlas := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
	check(not atlas.is_empty() and not Content13.CARRY_FITS.has("a_mb_atlas"), "an Atlas parked, not on the fit list")
	check_eq(w.preview_command(load.call(int(carrier.id), int(atlas.id))), "%s does not fit on the carrier." % String(Content.unit("a_mb_atlas").name), "too big")
	(a.understrike_floors[0].vehicles as Array).erase(atlas)
	a.understrike_floors[0].vehicles.append(ifv)
	check_eq(w.preview_command(load.call(int(carrier.id), int(ifv.id))), "", "the IFV may go aboard")
	check_eq(w.preview_command(_cmd("network13_unload_vehicle", a, {"carrier_id": int(carrier.id)})), "This carrier carries no vehicle.", "nothing aboard")
	# goods aboard: never both
	_goods(w, carrier, {"fuel": 100})
	check_eq(w.preview_command(load.call(int(carrier.id), int(ifv.id))), "This carrier already carries 100 fuel.", "goods aboard")
	carrier.erase("cargo")
	w.submit(load.call(int(carrier.id), int(ifv.id)))
	w.step()
	check_eq(w.preview_command(load.call(int(carrier.id), int(ifv.id))), "This carrier is busy.", "loading")
	check_eq(w.preview_command(_send(a, carrier, s.b)), "This carrier is busy.", "no send while loading")
	var events: Array = []
	var errors: Array = []
	for i in 900:
		_step(w, events, errors)
	check(not (Trips13.passenger_of(carrier) as Dictionary).is_empty(), "aboard after vehicle_ticks")
	var other := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	check(not other.is_empty(), "a second IFV parks in the freed bay")
	check_eq(w.preview_command(load.call(int(carrier.id), int(other.id))), "This carrier already carries %s." % String(Content.unit("ifv").name), "one vehicle at most")
	check_eq(w.preview_command(_cmd("network13_unload_vehicle", a, {"carrier_id": int(carrier.id)})), "No free bay on B1 to unload into.", "floor full")
	check_eq(w.preview_command(_cmd("network13_unload_vehicle", a, {"carrier_id": int(other.id)})), "Choose a carrier.", "unload from an IFV")
	# set home
	check_eq(w.preview_command(_cmd("network13_set_home", a, {"carrier_id": int(other.id)})), "Choose a carrier.", "home of an IFV")
	check_eq(w.preview_command(_cmd("network13_set_home", a, {"carrier_id": int(carrier.id)})), "This is already its home.", "built here: home here")
	check_eq(w.preview_command(_cmd("network13_set_home", s.b, {"carrier_id": int(carrier.id)})), "Choose a carrier.", "not parked in Bunker 2")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- load, unload, home (d3)
func test_load_and_unload_a_vehicle() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	var events: Array = []
	var errors: Array = []
	var start := w.tick
	var at := _load(w, s, ifv, events, errors)
	var ticks := int(Content.unit(CARRIER).carrier13.vehicle_ticks)
	check(at > 0 and absi(at - start - ticks) <= 1, "aboard after vehicle_ticks (%d ticks, want %d)" % [at - start, ticks])
	check_eq(int(Trips13.passenger_of(s.carrier).id), int(ifv.id), "cargo.vehicle is the IFV")
	check(not w.entities.has(int(ifv.id)), "not on the surface")
	w.submit(_cmd("network13_unload_vehicle", a, {"carrier_id": int(s.carrier.id)}))
	var out := -1
	for i in 1000:
		_step(w, events, errors)
		if _in_vehicles(a, int(ifv.id)):
			out = w.tick
			check((Trips13.passenger_of(s.carrier) as Dictionary).is_empty(), "out of cargo the tick it is back on the floor")
			break
	check(out > 0 and absi(out - at - ticks) <= 2, "unloaded after vehicle_ticks")
	check(not s.carrier.has("cargo"), "no empty cargo key left")
	check(w.sys_state.network13.get("loads", {}).is_empty(), "no load record left")
	# a new home
	w.submit(_cmd("network13_set_home", s.b, {"carrier_id": int(s.carrier.id)}))
	w.step()
	check_eq(Trips13.home_of(w, s.carrier, int(a.id)), int(a.id), "a carrier parked in A cannot be homed from B")
	w.submit(_cmd("network13_set_home", a, {"carrier_id": int(s.carrier.id)}))
	check_eq(w.preview_command(_cmd("network13_set_home", a, {"carrier_id": int(s.carrier.id)})), "This is already its home.", "home is A")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- send a loaded carrier (e2)
func test_send_loaded_carrier_a_to_b() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	var events: Array = []
	var errors: Array = []
	check(_load(w, s, ifv, events, errors) > 0, "IFV aboard")
	s.carrier.cargo = {"goods": {"fuel": 500}, "vehicle": ifv}
	check_eq(w.preview_command(_send(a, s.carrier, b)), "Bunker 2 has no room for this load.", "500 fuel > a small Storage's 400")
	s.carrier.cargo = {"goods": {"fuel": 200}, "vehicle": ifv}
	var aboard := ifv
	check_eq(w.preview_command(_send(a, s.carrier, b)), "", "200 fuel and an IFV may go")
	var fuel_before := int(w.factions[0].stock.fuel)
	w.submit(_send(a, s.carrier, b))
	_step(w, events, errors)
	var trip := Network13.trip_of(w, int(s.carrier.id))
	if not check(not trip.is_empty(), "a trip"):
		return
	check_eq(String(trip.kind), "carrier", "kind carrier")
	check_eq(int(trip.job), -1, "no job")
	check_eq(int(trip.home), int(a.id), "home = Bunker 1")
	var tid := int(trip.id)
	var seen_load := false
	for i in 3000:
		_step(w, events, errors)
		var t: Dictionary = w.sys_state.network13.trips.get(tid, {})
		if t.is_empty():
			break
		if String(t.phase) == "in_link":
			seen_load = seen_load or int(w.sys_state.network13.links[int(s.lid)].get("load", -1)) == 1
	check(seen_load, "link.load 1 while it is inside")
	check_eq(int(w.sys_state.network13.links[int(s.lid)].get("load", 0)), 0, "link.load 0 after")
	check_eq(_events(events, "Network13TripArrived").size(), 1, "arrived")
	check_eq(Stock13.stock_of(w, b, "fuel"), 200, "the fuel went into Bunker 2's Storage")
	check_eq(int(w.factions[0].stock.fuel), fuel_before, "the ledger is unchanged")
	check(_in_vehicles(b, int(s.carrier.id)), "carrier parked in Bunker 2")
	check_eq(int(Trips13.passenger_of(s.carrier).get("id", -1)), int(aboard.id), "the IFV is still aboard")
	check_eq(errors, [], "count_check == [] on every tick")


## B-138: link.load is right the moment a link event moves a trip, before the next tick's resync could repair it. Trips13.tick
## recounts every kept load first, so only a check made between events and the tick can see a dropped `_relink_all`.
func test_link_load_is_kept_by_the_link_event_itself() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	var events: Array = []
	var errors: Array = []
	s.carrier.cargo = {"goods": {"fuel": 100}, "vehicle": {}}
	w.submit(_send(a, s.carrier, b))
	_step(w, events, errors)
	var trip := Network13.trip_of(w, int(s.carrier.id))
	if not check(not trip.is_empty(), "a trip"):
		return
	var lid := int(s.lid)
	var links: Dictionary = w.sys_state.network13.links
	for i in 3000:
		if String(trip.phase) == "in_link":
			break
		_step(w, events, errors)
	if not check(String(trip.phase) == "in_link", "the trip is inside the link"):
		return
	check_eq(int(links[lid].get("load", -1)), 1, "link.load 1 while it is inside")
	w.sys_state.network13.portals.erase(int(trip.portal))   # no portal to go back to: the trip is stranded out of the link
	Trips13.on_link_lost(w, lid)   # the event only: no tick, so no resync
	check(not w.sys_state.network13.trips.has(int(trip.id)) or String(trip.phase) != "in_link", "the lost link took the trip out of it (%s)" % String(trip.phase))
	check_eq(int(links[lid].get("load", -1)), Trips13._link_load(w, lid), "link.load follows the event at once (before any resync)")
	check_eq(int(links[lid].get("load", -1)), 0, "and it is 0")


# ---------------------------------------------------------------- A -> C -> B (e3)
func test_route_a_c_b() -> void:
	var w := _world()
	var a := _bunker(w)
	var b := _bunker(w)
	var c := _bunker(w)
	if not check(not a.is_empty() and not b.is_empty() and not c.is_empty(), "three bunkers"):
		return
	var p := {}
	for pair in [["a2", a, 9], ["b2", b, 9], ["c1", c, 3], ["c2", c, 9]]:
		p[pair[0]] = Links13.build_portal_now(w, pair[1], pair[1].understrike_floors[0], pair[2])
	var ac := _link(w, p.a2, p.c1, 20)
	var cb := _link(w, p.c2, p.b2, 20)
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], CARRIER)
	_goods(w, carrier, {"fuel": 120})
	var events: Array = []
	var errors: Array = []
	w.submit(_send(a, carrier, b))
	_step(w, events, errors)
	var trip := Network13.trip_of(w, int(carrier.id))
	check_eq(trip.get("route", []), [ac, cb], "A -> C -> B")
	_run_out(w, events, errors)
	check(_in_vehicles(b, int(carrier.id)), "parked in Bunker 2")
	check_eq(Stock13.stock_of(w, b, "fuel"), 120, "the fuel is in Bunker 2")
	check_eq(Stock13.stock_of(w, c, "fuel"), 0, "none left in Bunker 3")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- a freight job's legs (start_carrier, carrier_at)
func test_freight_job_legs() -> void:
	var w := _world()
	var s := _pair(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var b: Dictionary = s.b
	var net: Dictionary = w.sys_state.network13
	check_eq(Stock13.put(w, a, "fuel", 300), 300, "300 fuel in Bunker 1")
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(a.id), "to": int(b.id), "carrier": int(s.carrier.id),
		"trip": -1, "state": "assigned", "goods": {}, "want": {"fuel": 250}, "ticks": 0, "reason": ""}
	# the shipment stays out of network13.shipments: Freight13 (WP8b) then ignores the events and this test moves the goods itself
	check_eq(Trips13.start_carrier(w, {"id": 999, "owner": 0, "carrier": -5, "from": int(a.id), "to": int(b.id)}),
		"Choose a carrier.", "no such carrier")
	check_eq(Trips13.start_carrier(w, ship), "", "started")
	check(Trips13.carrier_busy(w, int(s.carrier.id)), "busy")
	check_eq(Trips13.start_carrier(w, ship), "This carrier is busy.", "only once")
	var tid := int(ship.trip)
	var stages: Array = []
	var events: Array = []
	var errors: Array = []
	for i in 6000:
		_step(w, events, errors)
		var t: Dictionary = net.trips.get(tid, {})
		if t.is_empty():
			break
		var at := Trips13.carrier_at(w, t)
		if at != "" and (stages.is_empty() or stages[-1] != at):
			stages.append(at)
			if at == "source":   # Freight13's part (fixture): take from Bunker 1 into the cargo, mirrored in the shipment
				var got := Stock13.take(w, a, "fuel", 250)
				s.carrier.cargo = {"goods": {"fuel": got}, "vehicle": {}}
				ship.goods = {"fuel": got}
			elif at == "dest":   # cargo -> Bunker 2
				s.carrier.erase("cargo")
				ship.goods = {}
				Stock13.put(w, b, "fuel", 250)
		if String(t.phase) == "in_link" and int(t.dir) != 0:
			check(at == "", "carrier_at is empty while moving")
	check_eq(stages, ["source", "dest"], "stopped at the source, then at the destination (home ends the trip)")
	check(not net.trips.has(tid), "trip over at home")
	check(_in_vehicles(a, int(s.carrier.id)), "back home in Bunker 1")
	check_eq(Stock13.stock_of(w, a, "fuel"), 50, "Bunker 1 keeps 50")
	check_eq(Stock13.stock_of(w, b, "fuel"), 250, "Bunker 2 has 250")
	check(not Trips13.carrier_busy(w, int(s.carrier.id)), "free again")
	check_eq(errors, [], "count_check == [] on every tick")


# ---------------------------------------------------------------- save in every phase (incl. loading / unloading)
func _save_check(w: SimWorld, label: String) -> void:
	var path := "user://carrier13-%s.sav" % label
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
	var a: Dictionary = s.a
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	var events: Array = []
	var errors: Array = []
	w.submit(_cmd("network13_load_vehicle", a, {"carrier_id": int(s.carrier.id), "vehicle_id": int(ifv.id)}))
	for i in 100:
		_step(w, events, errors)
	_save_check(w, "loading")
	for i in 900:
		_step(w, events, errors)
	_goods(w, s.carrier, {"fuel": 150})
	s.carrier.cargo.vehicle = ifv
	w.submit(_send(a, s.carrier, s.b))
	_step(w, events, errors)
	var tid := int(Network13.trip_of(w, int(s.carrier.id)).get("id", -1))
	_save_check(w, "to_portal")
	var phases := {}
	for i in 3000:
		var t: Dictionary = w.sys_state.network13.trips.get(tid, {})
		if t.is_empty():
			break
		var ph := String(t.phase)
		if not phases.has(ph) and ph in ["in_link", "to_bay"]:
			phases[ph] = true
			_save_check(w, ph)
		_step(w, events, errors)
	check_eq(phases.keys().size(), 2, "saved in_link and to_bay")
	w.submit(_cmd("network13_unload_vehicle", s.b, {"carrier_id": int(s.carrier.id)}))
	for i in 50:
		_step(w, events, errors)
	_save_check(w, "unloading")
	# a job stopped for loading at its source
	var net: Dictionary = w.sys_state.network13
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(s.b.id), "to": int(a.id), "carrier": int(s.carrier.id),
		"trip": -1, "state": "assigned", "goods": {}, "want": {"fuel": 100}, "ticks": 0, "reason": ""}
	for i in 900:
		_step(w, events, errors)
	check_eq(Trips13.start_carrier(w, ship), "", "job started at its source")
	for i in 600:   # A53: parked at its source it drives to the portal floor and kneels there (the load wait may be 1 tick without a shipment)
		_step(w, events, errors)
		if Trips13.carrier_at(w, net.trips.get(int(ship.trip), {})) == "source":
			break
	check_eq(Trips13.carrier_at(w, net.trips.get(int(ship.trip), {})), "source", "stopped at the source")
	_save_check(w, "job_loading")
	check_eq(errors, [], "count_check == [] on every tick")
