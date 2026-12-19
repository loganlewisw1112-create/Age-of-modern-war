extends "res://tests/test_base.gd"
## G13 slice 2 LOG-01e: standing orders and shipments (s2-contracts D3, D5, D7, D13, D15; plan s2 e1, e4, e5, c3).
## Until WP8a's carrier trips land, a fake carrier trip (FakeTrips below, test-only) jumps through the trip phases and
## calls Freight13.on_trip_event as Trips13 will; with Trips13.start_carrier present the real trips run instead.
## Invariant L (Network13.count_check, Stock13.check) is checked after every tick of every run.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")

const LENGTH := 20
const RUN := 3000   # ticks a single carrier job needs at most (fake or real)

var first_error := ""
var fake: FakeTrips = null
var portals := {}   # entrance id -> [portal ids], the first built with the bunker


## Test-only carrier trips: a trip waits `leg` ticks per leg and the load time Freight13 sets in ship.ticks; the carrier stays
## parked where it was (its cargo is still counted there by Stock13.check). `hold` stops trips before the destination.
class FakeTrips extends RefCounted:
	const T = preload("res://sim/systems/trips13.gd")
	const F = preload("res://sim/systems/freight13.gd")
	var trips := {}
	var leg := 30
	var hold := false
	var next := 1

	func find_route(w: SimWorld, a: int, b: int) -> Array:
		return T.find_route(w, a, b)

	func carrier_busy(_w: SimWorld, uid: int) -> bool:
		for tid in trips:
			if int(trips[tid].unit_id) == uid:
				return true
		return false

	func home_of(_w: SimWorld, unit: Dictionary, here := -1) -> int:
		return int(unit.get("home13", here))

	func _parked_at(w: SimWorld, uid: int) -> int:
		for id in w.sys_state.network13.bunkers:
			for floor in w.entities.get(id, {}).get("understrike_floors", []):
				for u in floor.get("vehicles", []):
					if int(u.id) == uid:
						return int(id)
		return -1

	func carrier_unit(w: SimWorld, trip: Dictionary) -> Dictionary:
		var at := _parked_at(w, int(trip.unit_id))
		if at < 0:
			return {}
		for floor in w.entities[at].understrike_floors:
			for u in floor.get("vehicles", []):
				if int(u.id) == int(trip.unit_id):
					return u
		return {}

	func carrier_at(_w: SimWorld, trip: Dictionary) -> String:
		return String(trip.get("leg13", ""))

	func start_carrier(w: SimWorld, ship: Dictionary) -> String:
		var at := _parked_at(w, int(ship.carrier))
		if at < 0:
			return "Choose a carrier."
		if carrier_busy(w, int(ship.carrier)):
			return "This carrier is busy."
		if T.find_route(w, int(ship.from), int(ship.to)).is_empty():
			return "There is no open link to %s." % String(w.sys_state.network13.bunkers[int(ship.to)].name)
		var tid := 900000 + next
		next += 1
		trips[tid] = {"id": tid, "kind": "carrier", "job": int(ship.id), "unit_id": int(ship.carrier), "owner": int(ship.owner),
			"home": home_of(w, carrier_unit(w, {"unit_id": ship.carrier}), at), "leg13": "", "step": "go_source",
			"wait": w.tick + (1 if at == int(ship.from) else leg), "reason": ""}
		ship.trip = tid
		return ""

	func _ship_ticks(w: SimWorld, trip: Dictionary) -> int:
		return int(w.sys_state.network13.get("shipments", {}).get(int(trip.job), {}).get("ticks", 0))

	## One tick of every fake trip, in id order (after w.step, as Trips13.tick runs inside it).
	func step(w: SimWorld) -> void:
		var ids := trips.keys()
		ids.sort()
		for tid in ids:
			var t: Dictionary = trips[tid]
			if w.tick < int(t.wait):
				continue
			match String(t.step):
				"go_source":
					t.leg13 = "source"
					F.on_trip_event(w, t, "arrived_source")
					t.step = "loading"
					t.wait = w.tick + maxi(1, _ship_ticks(w, t))
				"loading":
					F.on_trip_event(w, t, "loaded")
					t.leg13 = ""
					t.step = "go_dest"
					t.wait = w.tick + leg
				"go_dest":
					if hold:
						t.reason = "The link is cut."
						F.on_trip_event(w, t, "held")
						continue
					t.leg13 = "dest"
					F.on_trip_event(w, t, "arrived_dest")
					t.step = "unloading"
					t.wait = w.tick + maxi(1, _ship_ticks(w, t))
				"unloading":
					F.on_trip_event(w, t, "unloaded")
					t.leg13 = ""
					t.step = "go_home"
					t.wait = w.tick + leg
				"go_home":
					t.leg13 = "home"
					F.on_trip_event(w, t, "home")
					trips.erase(tid)


## false until WP8a posts wp8a.done; then true and the real carrier trips run every test here.
const REAL_TRIPS := true


static func _real_trips() -> bool:
	return REAL_TRIPS


# ---------------------------------------------------------------- fixtures
func _world(seed := 1) -> SimWorld:
	first_error = ""
	var w := make_world({"network13": true, "seed": seed})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	portals = {}
	fake = null if _real_trips() else FakeTrips.new()
	Freight13.fake_trips = fake
	return w


## A three-floor practice bunker of side 0 at `cell`, nothing parked, a power room on B2, a small Storage on B3, a portal on B1.
func _bunker(w: SimWorld, cell: Vector2i) -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	e.portal = Links13.build_portal_now(w, e, e.understrike_floors[0], 3)
	portals[int(e.id)] = [int(e.portal)]
	return e


## A portal of e with no link yet: the first free one, else a new one on B1 further along.
func _free_portal(w: SimWorld, e: Dictionary) -> int:
	var net: Dictionary = w.sys_state.network13
	for pid in portals[int(e.id)]:
		if int(net.portals[pid].get("link", -1)) < 0:
			return int(pid)
	for x in [9, 8, 10]:
		var pid := Links13.build_portal_now(w, e, e.understrike_floors[0], x)
		if pid >= 0:
			portals[int(e.id)].append(pid)
			return pid
	return -1


## n bunkers of side 0 around its HQ, at least 9 tiles apart (A first).
func _bunkers(w: SimWorld, n: int) -> Array:
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var out: Array = []
	for ring in [4, 6, 8, 10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if out.size() >= n or not Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				continue
			var ok := true
			for o in out:
				ok = ok and absi(cell.x - o.cell.x) + absi(cell.y - o.cell.y) >= 9
			if ok:
				out.append(_bunker(w, cell))
	return out


## An open link between the portals of two bunkers (as C3 writes one).
func _link(w: SimWorld, a: Dictionary, b: Dictionary, length := LENGTH) -> int:
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in length + 1:
		cells.append(Vector2i(i, 0))
	var pa := _free_portal(w, a)
	var pb := _free_portal(w, b)
	if not check(pa >= 0 and pb >= 0, "a free portal at both ends"):
		return -1
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": length, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


func _carrier(w: SimWorld, e: Dictionary) -> Dictionary:
	var unit := Understrike.park_practice_vehicle(w, e, e.understrike_floors[0], Freight13.CARRIER)
	check(not unit.is_empty(), "a carrier parked on B1 of %s" % _nm(w, e))
	return unit


## n of `key` into the ledger and into this bunker's Storage.
func _fill(w: SimWorld, e: Dictionary, key: String, n: int) -> void:
	w.factions[0].stock[key] = int(w.factions[0].stock.get(key, 0)) + n
	check_eq(Stock13.put(w, e, key, n), n, "%d %s stored in %s" % [n, key, _nm(w, e)])


func _nm(w: SimWorld, e: Dictionary) -> String:
	return Network13.bunker_name(w, int(e.id))


func _st(w: SimWorld, e: Dictionary, key: String) -> int:
	return Stock13.stock_of(w, e, key)


func _keep(e: Dictionary, key, amount, source = null) -> Dictionary:
	var cmd := {"type": "network13_keep", "issuer": 0, "building_id": int(e.id), "key": key, "amount": amount}
	if source != null:
		cmd.source = source
	return cmd


func _ship(e: Dictionary, to, key, pallets) -> Dictionary:
	return {"type": "network13_ship", "issuer": 0, "building_id": int(e.id), "to_bunker": to, "key": key, "pallets": pallets}


func _order(w: SimWorld, e: Dictionary, key: String) -> Dictionary:
	return Freight13.order_at(w, int(e.id), key)


## Steps n ticks (or until done), fake trips after each step; count_check and Stock13.check after every tick.
func _run(w: SimWorld, n: int, done := Callable()) -> Array:
	var evs: Array = []
	for i in n:
		w.step()
		evs.append_array(w.events)
		if fake != null:
			var mark := w.events.size()
			fake.step(w)
			for j in range(mark, w.events.size()):
				evs.append(w.events[j])
		if first_error == "":
			var errs := Network13.count_check(w)
			errs.append_array(Stock13.check(w))
			if not errs.is_empty():
				first_error = "tick %d: %s" % [w.tick, errs[0]]
		if done.is_valid() and done.call():
			break
	return evs


func _count(evs: Array, type: String) -> int:
	return evs.filter(func(ev): return String(ev.type) == type).size()


func _cmd_ok(w: SimWorld, cmd: Dictionary, what: String) -> bool:
	if not check_eq(w.preview_command(cmd), "", what):
		return false
	var evs := do_cmd(w, 0, cmd)
	return check_eq(rejected_reason(evs), "", what + " applied")


func _idle(w: SimWorld) -> bool:
	return not w.sys_state.network13.has("shipments")


func _cleanup() -> void:
	Freight13.fake_trips = null


# ---------------------------------------------------------------- e1: keep -> one load, delivered, stops
func test_keep_200_fuel_at_b_from_a_ships_once() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return _cleanup()
	var a: Dictionary = bs[0]
	var b: Dictionary = bs[1]
	_link(w, a, b)
	_carrier(w, a)
	_fill(w, a, "fuel", 300)
	var ledger := int(w.factions[0].stock.fuel)
	if not _cmd_ok(w, _keep(b, "fuel", 200, int(a.id)), "Keep 200 fuel at B from A"):
		return _cleanup()
	var evs := _run(w, RUN, func(): return _st(w, b, "fuel") >= 200 and _idle(w))
	evs.append_array(_run(w, 1000))
	check_eq(_count(evs, "Network13ShipmentStarted"), 1, "one carrier load leaves")
	check_eq(_count(evs, "Network13ShipmentLoaded"), 1, "loaded once")
	check_eq(_count(evs, "Network13ShipmentDelivered"), 1, "delivered once")
	check_eq(_st(w, b, "fuel"), 200, "stock at B is 200")
	check_eq(_st(w, a, "fuel"), 100, "A gave 200")
	check_eq(int(w.factions[0].stock.fuel), ledger, "the ledger never changes on a move")
	check(_idle(w), "no shipment left after the job")
	check_eq(String(_order(w, b, "fuel").get("plan", "?")), "", "the order is met: no plan line")
	check_eq(first_error, "", "invariant L and count-once on every tick")
	_cleanup()


## A multi-leg route A - C - B: the order starts a job over the two links (e3 route choice is Trips13's; here: a route exists).
func test_keep_over_two_links_starts_a_job() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	if not check_eq(bs.size(), 3, "three bunkers"):
		return _cleanup()
	_link(w, bs[0], bs[2])
	_link(w, bs[2], bs[1])
	_carrier(w, bs[0])
	_fill(w, bs[0], "ore", 100)
	if not _cmd_ok(w, _keep(bs[1], "ore", 100, int(bs[0].id)), "Keep 100 ore at B from A"):
		return _cleanup()
	var evs := _run(w, RUN, func(): return _st(w, bs[1], "ore") >= 100 and _idle(w))
	check_eq(_count(evs, "Network13ShipmentStarted"), 1, "one job over A - C - B")
	check_eq(_st(w, bs[1], "ore"), 100, "delivered at B")
	check_eq(first_error, "", "invariant L on every tick")
	_cleanup()


# ---------------------------------------------------------------- Q5: source surface fills by intake only
func test_surface_source_fills_by_intake_only() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return _cleanup()
	var b: Dictionary = bs[1]
	_link(w, bs[0], b)
	_carrier(w, bs[0])
	_fill(w, bs[0], "fuel", 300)
	w.factions[0].stock.fuel = int(w.factions[0].stock.fuel) + 1000   # a surface pool of 1000
	if not _cmd_ok(w, _keep(b, "fuel", 200, "surface"), "Keep 200 fuel at B from the surface"):
		return _cleanup()
	var start := w.tick
	var evs: Array = []
	var over := ""
	for i in 600:
		evs.append_array(_run(w, 1))
		var most := Stock13.INTAKE_STEP * ((w.tick - start) / Stock13.INTAKE_TICKS + 1)
		if over == "" and _st(w, b, "fuel") > most:
			over = "tick %d: %d fuel, more than %d" % [w.tick, _st(w, b, "fuel"), most]
	check_eq(over, "", "never faster than INTAKE_STEP every INTAKE_TICKS")
	check_eq(_st(w, b, "fuel"), 200, "B filled to 200 from the surface")
	check_eq(_st(w, bs[0], "fuel"), 300, "A untouched")
	check_eq(_count(evs, "Network13ShipmentStarted"), 0, "no carrier job for a surface order")
	check_eq(first_error, "", "invariant L on every tick")
	_cleanup()


# ---------------------------------------------------------------- e5: every D15 plan, no goods moved
## Builds A and B (link, A 300 fuel), lets `setup` change it (returns the wanted plan line), sets the order, lets `post`
## change the world after it, and runs two planner passes. `prefix`: the line only starts with the wanted text.
func _plan_case(name: String, setup: Callable, source_a := true, amount := 200, prefix := false, post := Callable()) -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, name + ": two bunkers"):
		return
	var a: Dictionary = bs[0]
	var b: Dictionary = bs[1]
	var lid := _link(w, a, b)
	_fill(w, a, "fuel", 300)
	var want: String = setup.call(w, a, b, lid)
	if not _cmd_ok(w, _keep(b, "fuel", amount, int(a.id) if source_a else "surface"), name + ": Keep"):
		return
	if post.is_valid():
		post.call(w, a, b, lid)
	var before := [_st(w, a, "fuel"), _st(w, b, "fuel"), int(w.factions[0].stock.fuel)]
	var evs := _run(w, 2 * Freight13.ORDER_TICKS + 1)
	var plans := evs.filter(func(ev): return String(ev.type) == "Network13OrderPlan")
	var got := String(_order(w, b, "fuel").get("plan", ""))
	if prefix:
		check(got.begins_with(want), "%s: plan line (got %s)" % [name, got])
	else:
		check_eq(got, want, name + ": plan line")
	check_eq(plans.size(), 1, name + ": one OrderPlan event (once per change, not per pass)")
	check_eq([_st(w, a, "fuel"), _st(w, b, "fuel"), int(w.factions[0].stock.fuel)], before, name + ": no goods moved")
	check_eq(_count(evs, "Network13ShipmentStarted"), 0, name + ": no job")
	check_eq(first_error, "", name + ": invariant L on every tick")


## B-225: the plan event fires again, with the same words, when crews start or stop clearing the link the plan names: the HUD drops the
## "reopen it" line while they clear and must be told when they stop without the link opening (collapse, dead crews).
func test_plan_event_b225_fires_when_clearing_starts_and_stops_with_the_same_words() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return
	var lid := _link(w, bs[0], bs[1])
	_fill(w, bs[0], "fuel", 300)
	_no_link(w, bs[0], bs[1], lid)
	if not _cmd_ok(w, _keep(bs[1], "fuel", 200, int(bs[0].id)), "Keep"):
		return
	var link: Dictionary = w.sys_state.network13.links[lid]
	link.owner = 0
	var text := String(_run_plans(w, 2 * Freight13.ORDER_TICKS + 1).back().text)
	check(text.begins_with("No open link"), "the blocked link is planned: %s" % text)
	check(not _order(w, bs[1], "fuel").has("plan_clear"), "no clearing yet: no plan_clear key")
	link.clear = {"ticks": 100000}
	var started := _run_plans(w, 2 * Freight13.ORDER_TICKS)
	check_eq(started.size(), 1, "crews start clearing: one more plan event")
	check_eq(String(started[0].text) if started.size() == 1 else "?", text, "with the same words")
	check(bool(_order(w, bs[1], "fuel").get("plan_clear", false)), "the order remembers it")
	check_eq(_run_plans(w, 3 * Freight13.ORDER_TICKS).size(), 0, "clearing goes on: no repeat")
	link.erase("clear")
	var stopped := _run_plans(w, 2 * Freight13.ORDER_TICKS)
	check_eq(stopped.size(), 1, "clearing stops, link not open: the plan event fires again")
	check_eq(String(stopped[0].text) if stopped.size() == 1 else "?", text, "with the same words")
	check(not _order(w, bs[1], "fuel").has("plan_clear"), "plan_clear is gone")
	link.clear = {"ticks": 100000}
	link.owner = 1
	check_eq(_run_plans(w, 2 * Freight13.ORDER_TICKS).size(), 0, "the other side's crews on it: nothing to say")
	check_eq(first_error, "", "invariant L on every tick")


func _run_plans(w: SimWorld, ticks: int) -> Array:
	return _run(w, ticks).filter(func(ev): return String(ev.type) == "Network13OrderPlan")


func _no_carrier(w: SimWorld, a: Dictionary, _b: Dictionary, _lid: int) -> String:
	return "No carrier in %s: build one in its workshop." % _nm(w, a)


func _busy(w: SimWorld, a: Dictionary, b: Dictionary, _lid: int) -> String:
	var unit := _carrier(w, a)
	w.sys_state.network13.shipments = {77: {"id": 77, "owner": 0, "order": -1, "from": int(b.id), "to": int(a.id),
		"carrier": int(unit.get("id", -1)), "trip": -1, "state": "assigned", "goods": {}, "want": {"ore": 1}, "ticks": 0, "reason": ""}}
	return "All carriers are busy: next one free in about "


func _no_link(w: SimWorld, a: Dictionary, b: Dictionary, lid: int) -> String:
	_carrier(w, a)
	w.sys_state.network13.links[lid].state = "cut"
	return "No open link from %s to %s: reopen %s - %s." % [_nm(w, a), _nm(w, b), _nm(w, a), _nm(w, b)]


func _short(w: SimWorld, a: Dictionary, _b: Dictionary, _lid: int) -> String:
	_carrier(w, a)
	w.sys_state.network13.orders = {5: {"id": 5, "owner": 0, "bunker": int(a.id), "key": "fuel", "amount": 300,
		"source": "surface", "plan": ""}}
	return "%s has only 0 fuel above its own keep level." % _nm(w, a)


func _surface_empty(w: SimWorld, a: Dictionary, _b: Dictionary, _lid: int) -> String:
	_carrier(w, a)
	w.factions[0].stock.fuel = 300   # all of it sits in A
	return "The surface has no fuel left."


func _shut(w: SimWorld, _a: Dictionary, b: Dictionary, _lid: int) -> String:
	w.factions[0].stock.fuel = int(w.factions[0].stock.fuel) + 500
	b.understrike_floors[0].repair_ticks = 1000000
	return "%s's entrance is shut: goods cannot come down." % _nm(w, b)


func _full(w: SimWorld, a: Dictionary, b: Dictionary, _lid: int) -> String:
	_carrier(w, a)
	_fill(w, b, "fuel", 300)
	return "%s's Storage is full." % _nm(w, b)


## After the order: B's only Storage starts its fit-out, so it takes nothing new but keeps its 300.
func _fit_out(_w: SimWorld, _a: Dictionary, b: Dictionary, _lid: int) -> void:
	b.understrike_floors[2].room.up13 = {"type": "storage", "phase": "fit", "ticks": 1000000, "total": 1000000, "paid": {}, "owner": 0,
		"reason": ""}


func test_plan_no_carrier() -> void:
	_plan_case("no carrier", _no_carrier)
	_cleanup()


func test_plan_all_carriers_busy() -> void:
	_plan_case("busy", _busy, true, 200, true)
	_cleanup()


func test_plan_no_link() -> void:
	_plan_case("no link", _no_link)
	_cleanup()


func test_plan_source_short() -> void:
	_plan_case("source short", _short)
	_cleanup()


func test_plan_surface_empty() -> void:
	_plan_case("surface empty", _surface_empty, false)
	_cleanup()


func test_plan_entrance_shut() -> void:
	_plan_case("entrance shut", _shut, false)
	_cleanup()


func test_plan_storage_full() -> void:
	_plan_case("full", _full, true, 400, false, _fit_out)
	_cleanup()


# ---------------------------------------------------------------- keep 0, refusals
func test_keep_zero_removes_the_order() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return _cleanup()
	_link(w, bs[0], bs[1])
	if not _cmd_ok(w, _keep(bs[1], "ore", 100, int(bs[0].id)), "Keep 100 ore"):
		return _cleanup()
	check_eq(int(_order(w, bs[1], "ore").get("amount", 0)), 100, "order stored")
	if not _cmd_ok(w, _keep(bs[1], "ore", 150, "surface"), "Keep 150 ore from the surface"):
		return _cleanup()
	check_eq(w.sys_state.network13.orders.size(), 1, "one order per bunker and good")
	check_eq(String(_order(w, bs[1], "ore").get("source", "")), "surface", "source changed in place")
	var evs: Array = []
	if not _cmd_ok(w, _keep(bs[1], "ore", 0), "Keep 0"):
		return _cleanup()
	evs.append_array(w.events)
	check(not w.sys_state.network13.has("orders"), "keep 0 removes the order (no empty orders key)")
	var set := evs.filter(func(ev): return String(ev.type) == "Network13OrderSet")
	check(set.size() == 1 and int(set[0].amount) == 0, "OrderSet amount 0")
	_run(w, 300)
	check_eq(_st(w, bs[1], "ore"), 0, "nothing comes after removal")
	_cleanup()


func test_malformed_and_refused_orders() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	if not check_eq(bs.size(), 3, "three bunkers"):
		return _cleanup()
	var a: Dictionary = bs[0]
	var b: Dictionary = bs[1]
	var c: Dictionary = bs[2]
	_link(w, a, b)
	var bad := "This order is not valid."
	for cmd in [_keep(b, 5, 100, int(a.id)), _keep(b, "fuel", "100", int(a.id)), _keep(b, "fuel", -1, int(a.id)),
			_keep(b, "fuel", 1.5, int(a.id)), _keep(b, "fuel", 100, "x"), _keep(b, "fuel", 100, [1]), _keep(b, "fuel", 100),
			_keep(b, "fuel", 100, 1.5), _ship(a, int(b.id), "fuel", 0), _ship(a, int(b.id), "fuel", 19), _ship(a, int(b.id), "fuel", "2"),
			_ship(a, "x", "fuel", 1), _ship(a, int(b.id), null, 1), _ship(a, int(b.id), "fuel", 2.5)]:
		check_eq(w.preview_command(cmd), bad, "malformed %s" % str(cmd))
	check_eq(w.preview_command(_keep(b, "credits", 100, int(a.id))), "Choose a stored good.", "credits are not stored")
	check_eq(w.preview_command(_keep(b, "food", 100, int(a.id))), "Choose a stored good.", "no food with land use off")
	b.understrike_floors[2].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	check_eq(w.preview_command(_keep(b, "fuel", 100, int(a.id))), "This bunker has no Storage: build one to hold goods.", "no Storage")
	b.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	check_eq(w.preview_command(_keep(b, "fuel", 401, int(a.id))), "Keep at most 400 fuel here: that is this bunker's Storage.", "cap")
	check_eq(w.preview_command(_keep(b, "fuel", 100, int(b.id))), "Choose another bunker of yours as the source.", "itself")
	check_eq(w.preview_command(_keep(b, "fuel", 100, 999999)), "Choose another bunker of yours as the source.", "not a bunker")
	check_eq(w.preview_command(_keep(b, "fuel", 100, int(c.id))), "There is no open link to %s." % _nm(w, c), "never joined")
	var lid := int(w.sys_state.network13.portals[int(a.portal)].link)
	w.sys_state.network13.links[lid].state = "cut"
	check_eq(w.preview_command(_keep(b, "fuel", 100, int(a.id))), "", "a cut link is a plan, not a refusal")
	check_eq(w.preview_command(_keep(b, "fuel", 0)), "", "keep 0 needs no source")
	# ship
	check_eq(w.preview_command(_ship(a, int(b.id), "credits", 1)), "Choose a stored good.", "ship credits")
	check_eq(w.preview_command(_ship(a, int(b.id), "fuel", 1)), "Only 0 fuel is stored here.", "nothing stored")
	_fill(w, a, "fuel", 100)
	_fill(w, b, "fuel", 400)
	check_eq(w.preview_command(_ship(a, int(b.id), "fuel", 1)), "%s has no room for fuel." % _nm(w, b), "no room")
	check_eq(Stock13.take(w, b, "fuel", 400), 400, "B emptied")
	check_eq(w.preview_command(_ship(a, int(b.id), "fuel", 1)), "No free carrier in %s: build one in the workshop." % _nm(w, a),
		"no carrier")
	_carrier(w, a)
	check_eq(w.preview_command(_ship(a, int(b.id), "fuel", 1)), "There is no open link to %s." % _nm(w, b), "cut link")
	w.sys_state.network13.links[lid].state = "open"
	check_eq(w.preview_command(_ship(a, int(b.id), "fuel", 2)), "", "Ship 2 pallets accepted")
	check_eq(w.preview_command(_ship(a, int(a.id), "fuel", 2)), "Choose another bunker of yours as the destination.", "to itself")
	check(not w.sys_state.network13.has("orders") and not w.sys_state.network13.has("shipments"), "refusals store nothing")
	_cleanup()


func test_ship_one_load_moves_up_to_the_pallets() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return _cleanup()
	_link(w, bs[0], bs[1])
	_carrier(w, bs[0])
	_fill(w, bs[0], "ammo", 120)
	if not _cmd_ok(w, _ship(bs[0], int(bs[1].id), "ammo", 2), "Ship 2 pallets of ammo"):
		return _cleanup()
	var evs := _run(w, RUN, func(): return _idle(w))
	check_eq(_count(evs, "Network13ShipmentDelivered"), 1, "delivered")
	check_eq([_st(w, bs[0], "ammo"), _st(w, bs[1], "ammo")], [70, 50], "2 pallets of 25 moved")
	check_eq(first_error, "", "invariant L on every tick")
	_cleanup()


# ---------------------------------------------------------------- e4: determinism, no ping-pong
## Three bunkers in a triangle of equal links, two orders, three carriers; the shipment log with ids made relative.
func _log_for(seed: int) -> Array:
	var w := _world(seed)
	var bs := _bunkers(w, 3)
	if bs.size() != 3:
		return ["no site"]
	_link(w, bs[0], bs[1])
	_link(w, bs[1], bs[2])
	_link(w, bs[0], bs[2])
	_carrier(w, bs[0])
	_carrier(w, bs[0])
	_carrier(w, bs[2])
	_fill(w, bs[0], "fuel", 400)
	_fill(w, bs[2], "ore", 400)
	_cmd_ok(w, _keep(bs[1], "fuel", 300, int(bs[0].id)), "keep fuel")
	_cmd_ok(w, _keep(bs[1], "ore", 250, int(bs[2].id)), "keep ore")
	_cmd_ok(w, _keep(bs[0], "ore", 100, int(bs[2].id)), "keep ore at A")
	var ids := {}
	for i in bs.size():
		ids[int(bs[i].id)] = "B%d" % i
	var out: Array = []
	for ev in _run(w, 2 * RUN):
		var t := String(ev.type)
		if not t.begins_with("Network13Shipment") and t != "Network13OrderPlan":
			continue
		var sid := int(ev.get("ship_id", -1))
		if sid >= 0 and not ids.has(sid):
			ids[sid] = "S%d" % ids.size()
		out.append([t, ids.get(sid, ""), ids.get(int(ev.get("from", -1)), ""), ids.get(int(ev.get("to", -1)), ""),
			ids.get(int(ev.get("building_id", -1)), ""), str(ev.get("goods", {})), String(ev.get("text", ""))])
	out.append([_st(w, bs[0], "fuel"), _st(w, bs[1], "fuel"), _st(w, bs[1], "ore"), _st(w, bs[0], "ore"), first_error])
	return out


func test_five_seeds_identical_shipment_logs() -> void:
	var first := _log_for(11)
	check(first.size() > 4, "the log has shipments (%d lines)" % first.size())
	check_eq(first[first.size() - 1], [100, 300, 250, 100, ""], "all three orders met, invariant L every tick")
	for seed in [22, 33, 44, 55]:
		check_eq(_log_for(seed), first, "seed %d gives the same shipment log" % seed)
	_cleanup()


func test_two_orders_on_one_key_never_ping_pong() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return _cleanup()
	var a: Dictionary = bs[0]
	var b: Dictionary = bs[1]
	_link(w, a, b)
	_carrier(w, a)
	_carrier(w, b)
	_fill(w, a, "fuel", 300)
	_cmd_ok(w, _keep(b, "fuel", 200, int(a.id)), "keep at B from A")
	_cmd_ok(w, _keep(a, "fuel", 200, int(b.id)), "keep at A from B")
	var evs := _run(w, 3 * RUN)
	check_eq(_count(evs, "Network13ShipmentStarted"), 1, "one job only: never back and forth")
	check_eq([_st(w, a, "fuel"), _st(w, b, "fuel")], [200, 100], "A keeps its own level, B gets the rest")
	check_eq(String(_order(w, b, "fuel").plan), "%s has only 0 fuel above its own keep level." % _nm(w, a), "B's plan says why")
	check_eq(first_error, "", "invariant L on every tick")
	_cleanup()


# ---------------------------------------------------------------- held / failed trips (fake only: the real ones are WP8a's tests)
func test_held_then_failed_trip_tells_the_job() -> void:
	var w := _world()
	if fake == null:
		return _cleanup()   # real trips: test_cut_freight13 covers held and failed
	var bs := _bunkers(w, 2)
	if not check_eq(bs.size(), 2, "two bunkers"):
		return _cleanup()
	_link(w, bs[0], bs[1])
	_carrier(w, bs[0])
	_fill(w, bs[0], "fuel", 100)
	fake.hold = true
	_cmd_ok(w, _ship(bs[0], int(bs[1].id), "fuel", 4), "ship 4 pallets")
	var evs := _run(w, 400)
	check_eq(_count(evs, "Network13ShipmentHeld"), 1, "held once, not every tick")
	var ships: Dictionary = w.sys_state.network13.shipments
	var ship: Dictionary = ships[ships.keys()[0]]
	check_eq([String(ship.state), String(ship.reason)], ["held", "The link is cut."], "held with the trip's words")
	check_eq(int(ship.goods.get("fuel", 0)), 100, "goods ride on the carrier")
	check_eq(Stock13.located(w, 0, "fuel"), 100, "counted once")
	# Trips13 puts the goods back before it fires failed (wp8a.api); the fake does the same here.
	var trip: Dictionary = fake.trips[int(ship.trip)]
	var unit: Dictionary = fake.carrier_unit(w, trip)
	unit.erase("cargo")
	ship.goods = {}
	check_eq(Stock13.put(w, bs[0], "fuel", 100), 100, "goods back in A")
	trip.reason = "No route."
	Freight13.on_trip_event(w, trip, "failed")
	check(_idle(w), "a failed job is closed")
	fake.trips.erase(int(trip.id))
	check_eq(Stock13.check(w), [] as Array[String], "invariant L after the failure")
	_cleanup()
