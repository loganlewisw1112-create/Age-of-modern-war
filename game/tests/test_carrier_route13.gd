extends "res://tests/test_base.gd"
## G13 slice 2 fix (B-219, CONTRACTS A58): a carrier keeps clear of the vehicles that stand still on its floor on every drive (approach, turn,
## final, the drive off to its bay) and at every pose it is set down at (the lift landing). Measured as A58 says, by the hull-box gap
## (Trips13._box_gap, boxes as the view draws them; the circles of Trips13._room swallow the portal itself when an MB stands beside it): on
## every tick of the trip the gap is >= 0. When a parked vehicle leaves no way the carrier waits with a reason and never drives through.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const LENGTH := 20
const CARRIER := "a_g13_carrier"
const LEVIATHAN := "a_mb_leviathan"
const FUEL := 5000
const WANT := 250
const HAVE := 300


# ---------------------------------------------------------------- the practice match (Bunker 1, B3, the parked Leviathan)
func _practice() -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	w.submit({"type": "network13_keep", "issuer": 0, "building_id": int(ids[1]), "key": "fuel", "amount": 200, "source": int(ids[0])})
	return w


func _trip_of(w: SimWorld) -> Dictionary:
	for t in w.sys_state.network13.get("trips", {}).values():
		return t
	return {}


## The carrier `def` on any floor of bunker `e`.
func _find(e: Dictionary, def: String) -> Dictionary:
	for floor in e.understrike_floors:
		for u in floor.get("vehicles", []):
			if String(u.def) == def:
				return u
	return {}


## The least hull-box gap of the carrier's pose (and of the way it was given, phase final or exit) to every vehicle standing still on its floor.
## INF when it is not on a floor of `e` (in the link) or nothing stands there.
func _gap(e: Dictionary, car: Dictionary) -> float:
	if car.is_empty() or not car.has("ufp"):
		return INF
	var floor := Floor11.floor_of(e, car)
	var still := _standing(floor, car)
	var gap := INF
	for v in still:
		gap = minf(gap, Trips13._box_gap(car.ufp, float(car.get("ufacing", 0.0)), Trips13._hull_half(car), v.ufp, float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v)))
	var order: Dictionary = car.get("uorder", {})
	if String(order.get("phase", "")) in ["final", "exit"] and not (order.get("path", []) as Array).is_empty() and not still.is_empty():
		gap = minf(gap, Trips13._hull_room([car.ufp] + (order.path as Array), still, car))
	return gap


## B-238: the least hull-box gap of the carrier's pose alone (not the way it was given: a way a vehicle has come to rest on stays given for up to
## ROUTE_RETRY ticks, the carrier stopping before its next step would touch) to every vehicle standing still on its floor. INF when none.
func _pose_gap(e: Dictionary, car: Dictionary) -> float:
	if car.is_empty() or not car.has("ufp"):
		return INF
	var gap := INF
	for v in _standing(Floor11.floor_of(e, car), car):
		gap = minf(gap, Trips13._box_gap(car.ufp, float(car.get("ufacing", 0.0)), Trips13._hull_half(car), v.ufp, float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v)))
	return gap


## B-237 (s2-dbg21): the vehicles standing on `floor` but `car`, by the test's own rule, not by Trips13._still (the code under test): every one
## with a position that is not driving (no move or attack-move order, no card march). A Hold order stands still (A58).
func _standing(floor: Dictionary, car: Dictionary) -> Array:
	var out: Array = []
	for v in floor.get("vehicles", []):
		var driving: bool = v.has("understrike_march") or String((v.get("uorder", {}) as Dictionary).get("type", "")) in ["move", "attack_move"]
		if int(v.id) != int(car.id) and v.has("ufp") and not driving:
			out.append(v)
	return out


## Fixed (s2-dbg16): fx78's version asked for the goods at Bunker 2, but this practice's scripted raid (practice13 _tick_s2, Q21/A55) cuts
## the link ahead of the first loaded carrier, which turns back; so the goods never arrive by design. What B-219 needs: no touch on any tick,
## and the carrier gets round the Leviathan into the link and home again.
func test_practice_b3_carrier_keeps_clear_of_the_parked_leviathan_all_trip() -> void:
	var w := _practice()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	var worst := INF
	var worst_tick := -1
	var seen := 0
	var in_link := -1
	var ended := -1
	var started := false
	for i in 2400:
		w.step()
		var t := _trip_of(w)
		started = started or not t.is_empty()
		if in_link < 0 and String(t.get("phase", "")) == "in_link":
			in_link = w.tick
		if started and t.is_empty():
			ended = w.tick
			break
		if not t.is_empty():
			var g := _gap(a, _find(a, CARRIER))
			if g < INF:
				seen += 1
				if g < worst:
					worst = g
					worst_tick = w.tick
	check(seen > 100, "the carrier was seen beside the Leviathan (%d ticks)" % seen)
	check(worst >= 0.0, "B-219: the carrier's hull never touches the parked Leviathan's, lift landing included (least gap %.3f at tick %d)" % [worst, worst_tick])
	check(in_link > 0, "it gets round the Leviathan into the link (tick %d)" % in_link)
	check(ended > 0, "the raid turns it back and it drives home to its bay; the trip ends (tick %d)" % ended)


# ---------------------------------------------------------------- a plain net13 trip with a vehicle parked in the way
func _bunker(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := {}
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if e.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				e = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	return e


## Bunkers A and B, one open link, a carrier in A's bay, a `blocker_def` vehicle standing still on A's portal floor at where(stop, eye) facing
## `face`, and a job A -> B. The trip is not started yet (`ship` is in s). {"error": why} when the set-up fails.
## Fixed (s2-dbg16): the blocker is parked on B2 and moved to B1, as a vehicle standing in the hall; parked on B1 it took the bays a
## Leviathan (2) and the carrier (1) do not both fit in (2), so the fixture was empty.
func _fixture(w: SimWorld, blocker_def: String, where: Callable, face: float) -> Dictionary:
	w.factions[0].stock["fuel"] = FUEL
	var a := _bunker(w)
	var b := _bunker(w)
	if a.is_empty() or b.is_empty():
		return {"error": "no bunker place"}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {"error": "no portal"}
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in LENGTH + 1:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": LENGTH, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	var hall: Dictionary = a.understrike_floors[0]
	var carrier := Understrike.park_practice_vehicle(w, a, hall, CARRIER)
	var blocker := Understrike.park_practice_vehicle(w, a, a.understrike_floors[1], blocker_def)
	if carrier.is_empty() or blocker.is_empty():
		return {"error": "park"}
	(a.understrike_floors[1].vehicles as Array).erase(blocker)
	hall.vehicles.append(blocker)
	blocker.ufloor = int(hall.id)
	if Stock13.put(w, a, "fuel", HAVE) != HAVE:
		return {"error": "stock"}
	Floor11._ensure_positions(a)
	var pid := mini(pa, pb) if int(net.portals[mini(pa, pb)].bunker) == int(a.id) else maxi(pa, pb)
	blocker.ufp = where.call(Trips13.approach_point(w, pid, carrier), Links13.eye(w, pid))
	blocker.ufacing = face
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(a.id), "to": int(b.id), "carrier": int(carrier.id), "trip": -1,
		"state": "assigned", "goods": {}, "want": {"fuel": WANT}, "ticks": 0, "reason": ""}
	return {"a": a, "b": b, "carrier": carrier, "blocker": blocker, "ship": ship, "pid": pid}


func _start(w: SimWorld, s: Dictionary) -> bool:
	if Trips13.start_carrier(w, s.ship) != "":
		return false
	w.sys_state.network13.shipments = {int(s.ship.id): s.ship}
	return true


## Fixed (s2-dbg16): fx78's blocker stood midway from the bay to the staging point, which is lying across row 0 of the floor, the only
## way between the hall and the portal chamber (x 3-7): no way existed, so the carrier rightly waited (that is the full-block case below).
## Here it stands upright in the chamber's right half, on the floor's own way in, and leaves the left half free.
func _beside(stop: Vector2, eye: Vector2) -> Vector2:
	return Vector2(eye.x + 1.8, stop.y - 0.8)


## B-237: beside the way (the same side as _beside) but three tiles clear of the portal lane.
func _off_lane(stop: Vector2, eye: Vector2) -> Vector2:
	return Vector2(eye.x + 4.8, stop.y - 0.8)


## Runs the trip; the least gap on any tick, ticks spent waiting for the parked vehicle, and whether the trip ended.
func _drive(w: SimWorld, s: Dictionary, ticks: int) -> Dictionary:
	var out := {"worst": INF, "tick": -1, "waited": 0, "way_waits": 0, "ended": false}
	for i in ticks:
		w.step()
		var t: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if t.is_empty():
			out.ended = true
			break
		var g := _gap(s.a, s.carrier)
		if g < float(out.worst):
			out.worst = g
			out.tick = w.tick
		if String(t.get("reason", "")).begins_with("Waiting: a parked "):
			out.waited = int(out.waited) + 1
		if Trips13._waits_route(String(t.get("reason", "")), Trips13.WAIT_OFF_TAIL) or Trips13._waits_route(String(t.get("reason", "")), Trips13.WAIT_PORTAL_TAIL):
			out.way_waits = int(out.way_waits) + 1
	return out


func test_plain_trip_with_a_vehicle_parked_on_its_way_goes_round_it() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _beside, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var floor := Floor11.floor_of(s.a, s.carrier)
	var stop := Trips13.approach_point(w, int(s.pid), s.carrier)
	var plain := Floor11.find_path(floor, s.carrier.ufp, stop, true) + Floor11.find_path(floor, stop, Links13.eye(w, int(s.pid)), true)
	check(Trips13._hull_room([s.carrier.ufp] + plain, [s.blocker], s.carrier) < 0.0, "fixture: the floor's own way to the portal runs through the parked vehicle")
	if not check(_start(w, s), "the trip starts"):
		return
	var r := _drive(w, s, 3000)
	check(float(r.worst) >= 0.0, "the carrier's hull never touches the parked vehicle's (least gap %.3f at tick %d)" % [float(r.worst), int(r.tick)])
	check_eq(int(r.waited), 0, "a way round exists, so it never waits")
	check(bool(r.ended), "the carrier reaches the portal, unloads and the trip ends")
	check_eq(Stock13.stock_of(w, s.b, "fuel"), WANT, "Bunker 2 has the goods")
	check_eq(Network13.count_check(w), [], "count-once holds")


## B-237 (A58): beside the route but outside the portal lane, a Hold vehicle is a still hull to drive round: gap >= 0 every tick, and the trip ends.
func test_b237_a_vehicle_under_hold_beside_the_way_outside_the_lane_lets_the_carrier_pass() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	s.blocker.uorder = {"type": "hold"}
	var floor := Floor11.floor_of(s.a, s.carrier)
	check_eq(String(Trips13._lane_scan(w, floor, int(s.pid), s.carrier).busy), "", "fixture: the Hold vehicle is outside the portal lane")
	if not check(_start(w, s), "the trip starts"):
		return
	var r := _drive(w, s, 3000)
	check(float(r.worst) >= 0.0, "the carrier's hull never touches the Hold vehicle's (least gap %.3f at tick %d)" % [float(r.worst), int(r.tick)])
	check(bool(r.ended), "the carrier reaches the portal, unloads and the trip ends")
	check_eq(Stock13.stock_of(w, s.b, "fuel"), WANT, "Bunker 2 has the goods")


## B-237 (A58): a Hold vehicle in the portal lane is the player blocking the portal: the carrier waits and names it, gap >= 0 every tick,
## and once the vehicle is ordered away the trip goes on and ends. Where it is sent: the hall's lower left (OUT_OF_WAY), off the carrier's
## way from the portal (the door row, then along row 0 to the right) and off both bays (8.5, 2.6) and (12.5, 2.6).
func test_b237_a_vehicle_under_hold_in_the_portal_lane_holds_the_carrier_until_it_is_moved() -> void:
	var w := make_world({"network13": true})
	var s := _held_in_lane(w)
	if s.is_empty():
		return
	_move_blocker(w, s, OUT_OF_WAY)
	var freed := _drive(w, s, 3000)
	check(float(freed.worst) >= 0.0, "freed: the carrier never touches the vehicle (least gap %.3f at tick %d)" % [float(freed.worst), int(freed.tick)])
	check(bool(freed.ended), "freed: the carrier reaches the portal, unloads and the trip ends")
	check_eq(int(freed.way_waits), 0, "freed: the vehicle is out of the way, so the carrier never waits for a way past it")
	check((s.blocker.ufp as Vector2).distance_to(OUT_OF_WAY) < 2.0, "fixture: the vehicle drove to the hall's lower left (%s)" % str(s.blocker.ufp))
	check_eq(Stock13.stock_of(w, s.b, "fuel"), WANT, "freed: Bunker 2 has the goods")


## B-237 (A58): the Hold vehicle is sent onto the carrier's own end spot (the floor's last bay, where it parked) while the carrier comes home:
## it comes to rest there after the carrier's way was planned. The carrier never drives into it: it chooses its way and a free bay again.
func test_b237_a_vehicle_moved_onto_the_carriers_end_spot_is_never_overlapped() -> void:
	var w := make_world({"network13": true})
	var s := _held_in_lane(w)
	if s.is_empty():
		return
	var floor: Dictionary = s.a.understrike_floors[0]
	var home: Vector2 = Floor11.bay_points(floor).back()
	_move_blocker(w, s, home)
	var freed := _drive(w, s, 3000)
	check(float(freed.worst) >= 0.0, "freed: the carrier never touches the vehicle (least gap %.3f at tick %d)" % [float(freed.worst), int(freed.tick)])
	check(bool(freed.ended), "freed: the carrier ends its trip at a bay that is free")
	check(Trips13._hull_room([home], [s.blocker], s.carrier) < 0.0, "fixture: the vehicle rests over the carrier's own end spot %s" % str(home))
	var end := Trips13._box_gap(s.carrier.ufp, float(s.carrier.get("ufacing", 0.0)), Trips13._hull_half(s.carrier), s.blocker.ufp,
		float(s.blocker.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(s.blocker))
	check(end >= 0.0, "the carrier stands clear of the vehicle at the end (gap %.3f at %s)" % [end, str(s.carrier.ufp)])


## B-237 (A58): the Hold vehicle is sent to the first bay and comes to rest lying across the hall's door row, right of the door: the carrier
## coming home has no way along that row, but one round the hall (the door row to the left, down the left side, along the bottom, up to its
## bay). It takes that way, gap >= 0 every tick, and the trip ends.
func test_b237_a_vehicle_across_the_door_row_sends_the_carrier_the_long_way_round() -> void:
	var w := make_world({"network13": true})
	var s := _held_in_lane(w)
	if s.is_empty():
		return
	var floor: Dictionary = s.a.understrike_floors[0]
	_move_blocker(w, s, Floor11.bay_points(floor)[0])
	var freed := _drive(w, s, 3000)
	check(float(freed.worst) >= 0.0, "freed: the carrier never touches the vehicle (least gap %.3f at tick %d)" % [float(freed.worst), int(freed.tick)])
	check(bool(freed.ended), "freed: the carrier goes round the vehicle and the trip ends (%s)" % String(_trip_of(w).get("reason", "")))


const OUT_OF_WAY := Vector2(2.5, 5.5)


## The in-lane Hold fixture and its held phase: the carrier waits with the named reason, gap >= 0, the Hold kept. {} when a check failed.
func _held_in_lane(w: SimWorld) -> Dictionary:
	var s := _fixture(w, "a_mb_atlas", _beside, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return {}
	s.blocker.uorder = {"type": "hold"}
	if not check(_start(w, s), "the trip starts"):
		return {}
	var held := _drive(w, s, 1500)
	check(float(held.worst) >= 0.0, "held: the carrier never touches the Hold vehicle (least gap %.3f at tick %d)" % [float(held.worst), int(held.tick)])
	check(not bool(held.ended), "held: the trip has not been forced through")
	check_eq(String(_trip_of(w).get("reason", "")), "Waiting: a parked %s stands in the portal's lane." % _name_of(s.blocker), "the reason names the vehicle")
	check_eq(String(s.blocker.uorder.get("type", "")), "hold", "the player's Hold order is never overridden")
	return s


## The player orders the blocker to drive to `to` on its floor.
func _move_blocker(w: SimWorld, s: Dictionary, to: Vector2) -> void:
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(s.blocker.id)], "order": "move",
		"floor_id": int(s.blocker.ufloor), "target_x": to.x, "target_y": to.y})


## B-237: a Leviathan under Hold lying across the way: the carrier waits, says which vehicle, and never drives through.
func test_b237_a_hold_vehicle_that_leaves_no_way_holds_the_carrier_and_is_named() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _across, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	s.blocker.uorder = {"type": "hold"}
	if not check(_start(w, s), "the trip starts"):
		return
	var held := _drive(w, s, 400)
	check(float(held.worst) >= 0.0, "held: the carrier never touches the Leviathan (least gap %.3f at tick %d)" % [float(held.worst), int(held.tick)])
	check(not bool(held.ended), "held: the trip has not been forced through")
	check_eq(String(_trip_of(w).get("reason", "")), "Waiting: a parked %s blocks the way to the portal." % _name_of(s.blocker), "the reason names the Leviathan")


func _across(stop: Vector2, eye: Vector2) -> Vector2:
	return Vector2(eye.x, stop.y)


## A Leviathan lying along the portal's axis over the staging point: no way. The carrier waits, never drives into it, and goes on when it leaves.
func test_a_vehicle_that_leaves_no_way_holds_the_carrier_until_it_leaves() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _across, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	if not check(_start(w, s), "the trip starts"):
		return
	var held := _drive(w, s, 400)
	check(float(held.worst) >= 0.0, "held: the carrier never touches the Leviathan (least gap %.3f at tick %d)" % [float(held.worst), int(held.tick)])
	check(not bool(held.ended), "held: the trip has not been forced through")
	check(int(held.waited) > 100, "held: it says it waits for the parked vehicle (%d ticks)" % int(held.waited))
	var floor := Floor11.floor_of(s.a, s.carrier)
	(floor.vehicles as Array).erase(s.blocker)   # the Leviathan leaves
	var freed := _drive(w, s, 3000)
	check(bool(freed.ended), "freed: the carrier reaches the portal and unloads")
	check_eq(Stock13.stock_of(w, s.b, "fuel"), WANT, "freed: Bunker 2 has the goods")


## The lift landing (A58: any pose the carrier is set down at): with a vehicle standing still over its own spread spot, Trips13.lift_landing
## picks the next spot that is clear; with nothing parked it is Floor11's own spot (G12 unchanged).
func test_lift_landing_skips_a_spot_a_parked_hull_covers() -> void:
	var w := _practice()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)
	var b3: Dictionary = a.understrike_floors[2]
	var lev := _find(a, LEVIATHAN)
	check(not lev.is_empty() and Floor11.floor_of(a, lev) == b3, "the Leviathan stands on B3")
	var own := Floor11._landing(car, "lift")
	var still: Array = [lev]
	check(Trips13._hull_room([own], still, car) < 0.0, "fixture: the carrier's own landing spot lies in the Leviathan's hull")
	var spot := Trips13.lift_landing(b3, car)
	check(spot != Vector2.INF and Trips13._hull_room([spot], still, car) >= 0.0, "lift_landing gives a clear spot (%s)" % str(spot))
	check_eq(Trips13.lift_landing({"vehicles": []}, car), own, "nothing parked: Floor11's own spot")


# ---------------------------------------------------------------- B-235: a rider with no order in the carrier's cabin
## Steps the practice until the carrier rides the lift on Bunker 1, then puts a second carrier-hull vehicle first in that cabin with a move
## order (as a boarded rider has) and the player's real Stop for it (accepted while riding: it erases the order and leaves it aboard), as
## reva26's probe (RUN/tmp/reva26/probe26.gd, mode inject). {a, car, other, dest} or {} when it does not get there.
func _ride_with_still_rider(w: SimWorld, order := "stop") -> Dictionary:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	for i in 400:
		w.step()
		var car := _find(a, CARRIER)
		var t: Dictionary = a.get("understrike_transfer", {})
		if car.is_empty() or not (t.get("unit_ids", []) as Array).has(int(car.id)):
			continue
		var src := Floor11.floor_of(a, car)
		var other := {}
		for f in [src] + a.understrike_floors:
			other = Understrike.park_practice_vehicle(w, a, f, CARRIER)
			if not other.is_empty():
				if f != src:
					(f.vehicles as Array).erase(other)
					src.vehicles.append(other)
					other.ufloor = int(src.id)
				break
		if other.is_empty():
			return {}
		Floor11._ensure_positions(a)
		(t.unit_ids as Array).insert(0, int(other.id))
		other.uorder = {"type": "move", "floor_id": int(t.to), "target": Vector2(10, 6), "path": [], "phase": "lift"}
		w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(other.id)], "order": order,
			"floor_id": int(t.to)})
		w.step()
		if (String((other.get("uorder", {}) as Dictionary).get("type", "")) in ["move", "attack_move"]) or (order == "stop" and not (other.get("uorder", {}) as Dictionary).is_empty()) or not (t.unit_ids as Array).has(int(other.id)):
			return {}
		return {"a": a, "car": car, "other": other, "dest": int(t.to)}
	return {}


## B-235 (A58): the stopped rider is set down first at its G12 spot and covers all six landing spots of the carrier. The carrier is never put
## at INF or NaN: it stays in the cabin with a reason, and steps off clear once the player has moved that vehicle away; its trip goes on.
func test_b235_a_still_rider_set_down_first_never_puts_the_carrier_at_inf() -> void:
	var w := _practice()
	var r := _ride_with_still_rider(w)
	if not check(not r.is_empty(), "fixture: the carrier rides with a stopped vehicle first in its cabin"):
		return
	var a: Dictionary = r.a
	var car: Dictionary = r.car
	var other: Dictionary = r.other
	var dest := int(r.dest)
	var bad := []
	var held := 0
	for i in 300:
		w.step()
		if not (car.get("ufp", Vector2.ZERO) as Vector2).is_finite():
			bad.append("tick %d %s" % [w.tick, str(car.ufp)])
		if (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id)) and int(other.get("ufloor", -1)) == dest:
			held += 1
	check_eq(bad.slice(0, 3), [], "the carrier's position is never INF or NaN")
	check(int(other.get("ufloor", -1)) == dest and (other.get("uorder", {}) as Dictionary).is_empty(), "the stopped vehicle stepped off and stands")
	check(held > 200, "the carrier waits in the cabin while that vehicle covers its landing (%d ticks)" % held)
	check_eq(String(_trip_of(w).get("reason", "")), "Waiting: a parked %s covers the lift landing." % _name_of(other), "it says why it waits, naming the vehicle")
	var pts: Array = Floor11.bay_points(Understrike._floor(a, dest))
	var far: Vector2 = pts[pts.size() - 1]
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(other.id)], "order": "move",
		"floor_id": dest, "target_x": far.x, "target_y": far.y})
	var landed := -1
	var gap := INF
	var left_lift := false
	for i in 3000:
		w.step()
		if not (car.get("ufp", Vector2.ZERO) as Vector2).is_finite():
			bad.append("tick %d %s" % [w.tick, str(car.ufp)])
		if landed < 0 and int(car.get("ufloor", -1)) == dest:
			landed = w.tick
			gap = _gap(a, car)
		var trip := _trip_of(w)
		if landed >= 0 and (trip.is_empty() or String(trip.get("stage", "")) != "lift"):
			left_lift = true
			break
	check_eq(bad.slice(0, 3), [], "never INF or NaN after the vehicle moved either")
	check(landed > 0, "the carrier steps off once there is room (tick %d)" % landed)
	check(gap >= 0.0, "it steps off clear of every still hull (least gap %.3f)" % gap)
	check(left_lift, "its trip goes on past the lift stage")
	check(not String(_trip_of(w).get("reason", "")).ends_with(" covers the lift landing."), "the lift wait is cleared")


func _name_of(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


## B-237 (A58): a vehicle under the player's Hold order stands still too. Set down first in the cabin with Hold, it covers the carrier's landing
## as a stopped one does: the carrier waits in the cabin with a reason naming it, then lands clear (gap >= 0) once the vehicle is ordered away.
func test_b237_a_vehicle_under_hold_covers_the_landing_until_it_moves() -> void:
	var w := _practice()
	var r := _ride_with_still_rider(w, "hold")
	if not check(not r.is_empty(), "fixture: the carrier rides with a Hold-order vehicle first in its cabin"):
		return
	var a: Dictionary = r.a
	var car: Dictionary = r.car
	var other: Dictionary = r.other
	var dest := int(r.dest)
	check_eq(String((other.uorder as Dictionary).get("type", "")), "hold", "fixture: the vehicle's order is Hold")
	var held := 0
	for i in 300:
		w.step()
		if not (car.get("ufp", Vector2.ZERO) as Vector2).is_finite():
			check(false, "the carrier's position is finite")
			return
		if (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id)) and int(other.get("ufloor", -1)) == dest:
			held += 1
	check(String((other.get("uorder", {}) as Dictionary).get("type", "")) == "hold" and int(other.get("ufloor", -1)) == dest, "the Hold vehicle stands on the landing floor")
	check(held > 200, "the carrier waits in the cabin while the Hold vehicle covers its landing (%d ticks)" % held)
	check_eq(String(_trip_of(w).get("reason", "")), "Waiting: a parked %s covers the lift landing." % _name_of(other), "the reason names the vehicle")
	var pts: Array = Floor11.bay_points(Understrike._floor(a, dest))
	var far: Vector2 = pts[pts.size() - 1]
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(other.id)], "order": "move",
		"floor_id": dest, "target_x": far.x, "target_y": far.y})
	var landed := -1
	var gap := INF
	for i in 3000:
		w.step()
		if landed < 0 and int(car.get("ufloor", -1)) == dest:
			landed = w.tick
			gap = _gap(a, car)
		var trip := _trip_of(w)
		if landed >= 0 and (trip.is_empty() or String(trip.get("stage", "")) != "lift"):
			break
	check(landed > 0, "the carrier steps off once the vehicle has moved (tick %d)" % landed)
	check(gap >= 0.0, "it steps off clear of every still hull (least gap %.3f)" % gap)
	check(not String(_trip_of(w).get("reason", "")).ends_with(" covers the lift landing."), "the lift wait is cleared")


## B-237: lift_held on the floor itself: a Hold hull on the landing holds the carrier exactly as one with no order does; a moving one does not.
func test_b237_lift_held_counts_a_hold_hull_on_the_floor() -> void:
	var w := _practice()
	var r := _ride_with_still_rider(w)
	if not check(not r.is_empty(), "fixture: the carrier rides in its cabin"):
		return
	var a: Dictionary = r.a
	var car: Dictionary = r.car
	var other: Dictionary = r.other
	var dest := Understrike._floor(a, int(r.dest))
	(Floor11.floor_of(a, other).vehicles as Array).erase(other)
	dest.vehicles.append(other)
	other.ufloor = int(dest.id)
	other.ufp = Floor11._landing(other, "lift")
	other.uorder = {"type": "hold"}
	check(Trips13.lift_held(w, a, dest, [int(car.id)]), "a Hold hull on the landing: held")
	other.uorder = {"type": "attack_move", "floor_id": int(dest.id), "target": Vector2(10, 6), "path": [], "phase": "plan"}
	check(not Trips13.lift_held(w, a, dest, [int(car.id)]), "the same hull under an attack-move order is driving: not held")
	other.uorder = {"type": "hold"}
	var spots := Trips13.lift_spots(w, a, dest, [int(car.id)])
	check_eq(spots[int(car.id)], Vector2.INF, "no spot is given while the Hold hull covers them all")


## B-235: Trips13.lift_held directly. A carrier is held when a still hull on the floor, or a rider of its own cabin with no order (set down at
## its G12 spot first), covers all its landing spots; a rider with an order, or a cabin without a carrier, never holds.
func test_b235_lift_held_counts_still_hulls_and_the_cabins_still_riders() -> void:
	var w := _practice()
	var r := _ride_with_still_rider(w)
	if not check(not r.is_empty(), "fixture: the carrier rides with a stopped vehicle first in its cabin"):
		return
	var a: Dictionary = r.a
	var car: Dictionary = r.car
	var other: Dictionary = r.other
	var dest := Understrike._floor(a, int(r.dest))
	check(not Trips13.lift_held(w, a, dest, [int(car.id)]), "alone, the carrier has a clear spot past the parked Leviathan")
	check(Trips13.lift_held(w, a, dest, [int(other.id), int(car.id)]), "a still rider set down first covers every spot: held")
	check(Trips13.lift_held(w, a, dest, [int(car.id), int(other.id)]), "in any cabin order")
	check_eq(Trips13.lift_spots(w, a, dest, [int(other.id), int(car.id)]).keys(), [int(car.id)], "only the carrier gets a decided spot")
	check(not Trips13.lift_held(w, a, dest, [int(other.id)]), "no carrier aboard: never held (G12 sets riders down)")
	other.uorder = {"type": "move", "floor_id": int(dest.id), "target": Vector2(10, 6), "path": [], "phase": "lift"}
	check(not Trips13.lift_held(w, a, dest, [int(other.id), int(car.id)]), "a rider with an order is not still: not held")
	other.uorder = {}
	var src := Floor11.floor_of(a, other)
	(src.vehicles as Array).erase(other)
	dest.vehicles.append(other)
	other.ufp = Floor11._landing(other, "lift")
	check(Trips13.lift_held(w, a, dest, [int(car.id)]), "the same hull standing still on the floor: held")


## B-236 (A58): two carriers in one cabin are never given landing spots whose hulls touch: the later one keeps clear of the spot chosen for the
## earlier one. With one clear spot on the floor, the first (cabin order) lands there, the other gets INF (it waits, WAIT_LIFT) and lands once a spot frees.
func test_b236_two_carriers_in_one_cabin_get_spots_with_a_clear_gap() -> void:
	var w := _practice()
	var r := _ride_with_still_rider(w)
	if not check(not r.is_empty(), "fixture: the carrier rides with a second hull in its cabin"):
		return
	var a: Dictionary = r.a
	var car: Dictionary = r.car
	var other: Dictionary = r.other
	other.uorder = (car.uorder as Dictionary).duplicate()   # the second hull drives a carrier trip too
	check(Trips13.carrier_order(w, other) and Trips13.carrier_order(w, car), "fixture: both riders are carriers")
	var dest := Understrike._floor(a, int(r.dest))
	dest.vehicles = []
	var ids := [int(other.id), int(car.id)]
	var spots := Trips13.lift_spots(w, a, dest, ids)
	check(spots[ids[0]] != Vector2.INF, "an empty floor: the first carrier has a spot (%s)" % str(spots))
	var ghost := other.duplicate()
	ghost.ufp = spots[ids[0]]
	# the six lift spots lie 0.4 apart, so a second hull may find none clear: then it waits (INF), never a spot that touches
	check(spots[ids[1]] == Vector2.INF or Trips13._hull_room([spots[ids[1]]], [ghost], car) >= 0.0, "the second has no spot or one with a gap >= 0 (%s)" % str(spots))
	var ids2 := [int(car.id), int(other.id)]
	var spots2 := Trips13.lift_spots(w, a, dest, ids2)
	var ghost2 := car.duplicate()
	ghost2.ufp = spots2[ids2[0]]
	check(spots2[ids2[1]] == Vector2.INF or Trips13._hull_room([spots2[ids2[1]]], [ghost2], other) >= 0.0, "in the other cabin order too (%s)" % str(spots2))
	# One clear spot: still hulls cover five of the six.
	var all: Array = []
	for j in Trips13.LANDING_SPOTS:
		all.append(Floor11._landing({"id": j}, "lift"))
	var stills: Array = []
	var centre := Floor11.LIFT_LANDING
	for gy in range(-12, 13):   # one parked hull, set beside the spots (they lie 0.4 apart) so that exactly one stays clear
		for gx in range(-12, 13):
			if not stills.is_empty():
				break
			var s := car.duplicate()
			s.id = 900001
			s.erase("uorder")
			s.ufp = centre + Vector2(gx, gy) * 0.25
			var clear := 0
			for p in all:
				if Trips13._hull_room([p], [s], car) >= 0.0 and Trips13._hull_room([p], [s], other) >= 0.0:
					clear += 1
			if clear == 1:
				stills = [s]
	var left := 0
	for p in all:
		if Trips13._hull_room([p], stills, car) >= 0.0 and Trips13._hull_room([p], stills, other) >= 0.0:
			left += 1
	if not check_eq(left, 1, "fixture: exactly one lift spot is clear for both carriers"):
		return
	dest.vehicles = stills.duplicate()
	var one := Trips13.lift_spots(w, a, dest, ids)
	var lands := ids.filter(func(i): return one[i] != Vector2.INF)
	check_eq(lands.size(), 1, "one clear spot: one carrier lands (%s)" % str(one))
	check_eq(lands[0] if not lands.is_empty() else -1, ids[0], "the first in cabin order takes it")
	check(Trips13.lift_held(w, a, dest, ids), "the other is held (waits with WAIT_LIFT)")
	dest.vehicles = []
	var after := Trips13.lift_spots(w, a, dest, [ids[1]])
	check(after[ids[1]] != Vector2.INF, "once the floor has room it lands")


## B-238 (A58): the carrier of a trip is driving a way and a vehicle comes to rest on it, ticks on end (the player switching it between Hold and
## Move, or an orderless vehicle stepping each tick: the still set is new every tick). `_spoil_step` decides: a re-plan at most once per ROUTE_RETRY
## ticks; between them the carrier drives on while its next step is clear, and stops, with no order and the named reason, when it is not.
func test_b238_a_spoiled_way_is_replanned_once_per_retry_and_stops_the_carrier_before_a_touch() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _beside, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	s.blocker.uorder = {"type": "hold"}
	if not check(_start(w, s), "the trip starts"):
		return
	for i in 3:
		w.step()
	var trip: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
	var car: Dictionary = s.carrier
	var floor := Floor11.floor_of(s.a, car)
	var order: Dictionary = car.get("uorder", {})
	if not check(String(order.get("phase", "")) == "final" and (order.get("path", []) as Array).size() >= 2, "fixture: the carrier drives a way (%s)" % str(order)):
		return
	var way: Array = order.path
	var tail := Trips13.WAIT_PORTAL_TAIL
	trip.erase("route_retry")
	# a vehicle on the way, far ahead: spoiled, not close. 40 ticks, each with a new pose of the vehicle.
	var replans: Array = []
	for i in 40:
		w.tick += 1
		s.blocker.ufp = (way[0] as Vector2) + Vector2(0.0, 0.05 * float(i % 2))
		car.uorder = order
		check(Trips13._way_spoiled(floor, car, order), "tick %d: the way is spoiled" % w.tick)
		var act := Trips13._spoil_step(w, trip, floor, car, order, tail)
		if act == "replan":
			replans.append(w.tick)
		else:
			check_eq(act, "keep", "tick %d: between re-plans the carrier drives on while its step is clear" % w.tick)
			check(not car.get("uorder", {}).is_empty(), "tick %d: and keeps its order" % w.tick)
	check_eq(replans.size(), 4, "40 ticks of a new pose each: a re-plan every ROUTE_RETRY ticks, no more (%s)" % str(replans))
	for i in range(1, replans.size()):
		check_eq(int(replans[i]) - int(replans[i - 1]), Trips13.ROUTE_RETRY, "re-plans %d and %d are ROUTE_RETRY apart" % [int(replans[i - 1]), int(replans[i])])
	# the vehicle comes to rest right ahead (the nearest clear pose to the carrier whose next step would touch it): inside a retry window, it stops
	var ahead: Vector2 = (way[0] as Vector2) - (car.ufp as Vector2)
	var near := -1.0
	for k in range(8, 40):
		s.blocker.ufp = car.ufp + ahead.normalized() * (0.1 * float(k))
		if Trips13._hull_room([car.ufp], [s.blocker], car) >= 0.0 and Trips13._way_spoiled(floor, car, order) and Trips13._way_imminent(floor, car, order):
			near = 0.1 * float(k)
			break
	if not check(near > 0.0, "fixture: a clear pose right ahead of the carrier whose next step touches it exists"):
		return
	var due := int(trip.replan_at)
	w.tick = due - 3
	check(w.tick > int(replans.back()), "inside the re-plan window")
	car.uorder = order
	var stop := Trips13._spoil_step(w, trip, floor, car, order, tail)
	check_eq(stop, "stop", "the next step would touch: the carrier stops")
	check(not car.has("uorder"), "it has no order")
	check_eq(int(trip.get("route_retry", -1)), due, "and looks again when the re-plan is due")
	check_eq(String(trip.get("reason", "")), "Waiting: a parked %s%s" % [_name_of(s.blocker), tail], "with the vehicle named")
	check(Trips13._hull_room([car.ufp], [s.blocker], car) >= 0.0, "it stands clear of the vehicle")
	w.tick = due
	car.uorder = order
	check_eq(Trips13._spoil_step(w, trip, floor, car, order, tail), "replan", "when the window is over it re-plans")


## B-238 (A58): in a whole trip, a vehicle put down in the carrier's portal lane and lifted out of it again on every third tick: no tick has the
## carrier touching it (a pose that would land on the carrier itself is not taken), and no two re-plans of a driving carrier are less than
## ROUTE_RETRY ticks apart.
func test_b238_a_vehicle_switched_in_and_out_of_the_lane_never_costs_an_overlap_or_a_burst_of_replans() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _beside, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	s.blocker.uorder = {"type": "hold"}
	var home: Vector2 = s.blocker.ufp
	var onway := Trips13.approach_point(w, int(s.pid), s.carrier).lerp(Links13.eye(w, int(s.pid)), 0.6)   # on the final drive, in the lane
	if not check(_start(w, s), "the trip starts"):
		return
	var replans: Array = []
	var prev: Dictionary = {}
	var worst := INF
	var worst_tick := -1
	for i in 400:
		var want := onway if i % 3 == 1 else home
		if Trips13._box_gap(s.carrier.ufp, float(s.carrier.get("ufacing", 0.0)), Trips13._hull_half(s.carrier), want, float(s.blocker.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(s.blocker)) >= 0.6:
			s.blocker.ufp = want
		w.step()
		if w.sys_state.network13.trips.get(int(s.ship.trip), {}).is_empty():
			break
		var order: Dictionary = s.carrier.get("uorder", {})
		if not prev.is_empty() and String(prev.get("phase", "")) in ["final", "exit"] and not (prev.get("path", []) as Array).is_empty() \
				and not order.is_empty() and not is_same(prev, order):
			replans.append(w.tick)
		prev = order
		var g := _pose_gap(s.a, s.carrier)
		if g < worst:
			worst = g
			worst_tick = w.tick
	check(worst >= 0.0, "the carrier's hull never touches the vehicle's (least gap %.3f at tick %d)" % [worst, worst_tick])
	for i in range(1, replans.size()):
		check(int(replans[i]) - int(replans[i - 1]) >= Trips13.ROUTE_RETRY, "re-plans at ticks %d and %d are at least ROUTE_RETRY apart" % [int(replans[i - 1]), int(replans[i])])
