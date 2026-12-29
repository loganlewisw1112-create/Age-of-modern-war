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
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")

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
	_move_blocker(w, s, home - Vector2(1.2, 0.0))   # B-311: a lone vehicle stops at the click itself: clicked 1.2 further left, the same scene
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
		if int(other.get("ufloor", -1)) == dest and String(other.get("uorder", {}).get("type", "")) != "hold":
			other.uorder = {"type": "hold"}   # B-288 (need B-288.tests): stepped off with no order it would drive clear of the landing; the player holds it there
		if (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id)) and int(other.get("ufloor", -1)) == dest:
			held += 1
	check_eq(bad.slice(0, 3), [], "the carrier's position is never INF or NaN")
	check(int(other.get("ufloor", -1)) == dest and String(other.get("uorder", {}).get("type", "hold")) == "hold", "the stopped vehicle stepped off and stands (held there: B-288)")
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


## B-237: lift_held on the floor itself: a Hold hull on the landing holds the carrier exactly as one with no order does; B-243 (A58): a driving one too, it still covers the landing until it has driven off.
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
	(a.understrike_transfer.unit_ids as Array).erase(int(other.id))   # it stands on the floor now, no longer a cabin rider (B-286: riders are no hulls)
	other.uorder = {"type": "hold"}
	check(Trips13.lift_held(w, a, dest, [int(car.id)]), "a Hold hull on the landing: held")
	other.uorder = {"type": "attack_move", "floor_id": int(dest.id), "target": Vector2(10, 6), "path": [], "phase": "plan"}
	check(Trips13.lift_held(w, a, dest, [int(car.id)]), "B-243: the same hull under an attack-move order still covers the landing: held")
	other.uorder = {"type": "hold"}
	var spots := Trips13.lift_spots(w, a, dest, [int(car.id)])
	check_eq(spots[int(car.id)], Vector2.INF, "no spot is given while the Hold hull covers them all")


## B-235: Trips13.lift_held directly. A carrier is held when a still hull on the floor, or a rider of its own cabin with no order (set down at
## its G12 spot first), covers all its landing spots; B-243: a rider with an order too (set down there on the same tick); a cabin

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
	# s2-dbg25 (A58.moving, B-258): a lift never sets a carrier down on a hull whatever its trip state, so the stopped rider, a carrier with no
	# trip, gets a decided spot too (cabin order first); before the ruling only the carrier on a trip did.
	check_eq(Trips13.lift_spots(w, a, dest, [int(other.id), int(car.id)]).keys(), [int(other.id), int(car.id)], "every carrier aboard gets a decided spot")
	check(not Trips13.lift_held(w, a, dest, [int(other.id)]), "no carrier aboard: never held (G12 sets riders down)")
	other.uorder = {"type": "move", "floor_id": int(dest.id), "target": Vector2(10, 6), "path": [], "phase": "lift"}
	check(Trips13.lift_held(w, a, dest, [int(other.id), int(car.id)]), "B-243: a rider with an order is set down on its spot on the same tick: held")
	other.uorder = {}
	var src := Floor11.floor_of(a, other)
	(src.vehicles as Array).erase(other)
	dest.vehicles.append(other)
	other.ufp = Floor11._landing(other, "lift")
	(a.understrike_transfer.unit_ids as Array).erase(int(other.id))   # it stands on the floor now, no longer a cabin rider (B-286: riders are no hulls)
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


## B-239 (reva30 probe30): a carrier held by a Leviathan lying across its way; the Leviathan is then moved, still standing, to a pose where a
## way round it exists while the floor's own path still lacks ROOM_GAP. The blocked answer the carrier remembers (block_sig) must not keep it
## waiting: the moved hull changes what the search reads.
func test_b239_a_parked_vehicle_moved_to_leave_a_way_frees_the_held_carrier() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _across, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	if not check(_start(w, s), "the trip starts"):
		return
	var held := _drive(w, s, 120)
	var trip := _trip_of(w)
	if not check(not bool(held.ended) and not (trip.get("block_sig", []) as Array).is_empty(), "held: the carrier waits with its blocked answer remembered"):
		return
	var pid := int(s.pid)
	var pfloor := Trips13._portal_floor(w, pid)
	var car: Dictionary = s.carrier
	var target: Vector2 = Trips13.approach_point(w, pid, car) if String(trip.get("stage", "")) == "approach" else Links13.eye(w, pid)
	var home: Vector2 = s.blocker.ufp
	var pick := Vector2.INF
	var pick_face := 0.0
	for face in [PI * 0.5, 0.0]:
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				if pick != Vector2.INF:
					break
				s.blocker.ufp = home + Vector2(0.5 * dx, 0.5 * dy)
				s.blocker.ufacing = face
				if not Floor11._enter(Floor11._grid(pfloor), Vector2i(floori(s.blocker.ufp.x), floori(s.blocker.ufp.y)), true):
					continue
				if Trips13._hull_room([car.ufp], [s.blocker], car) < 0.3:
					continue
				var way := Trips13._clear_way(w, pfloor, car, car.ufp, target, pid, true)
				if not bool(way.blocked) and not (way.path as Array).is_empty():
					pick = s.blocker.ufp
					pick_face = face
	if not check(pick != Vector2.INF, "fixture: a pose with a way round the Leviathan exists"):
		return
	s.blocker.ufp = pick
	s.blocker.ufacing = pick_face
	var freed := _drive(w, s, 3000)
	check(bool(freed.ended), "moved: the carrier takes the way round and ends its trip")
	check(int(freed.waited) <= Trips13.ROUTE_RETRY, "moved: it waits at most one retry window more (%d ticks)" % int(freed.waited))
	check(float(freed.worst) >= 0.0, "moved: it never touches (least gap %.3f at tick %d)" % [float(freed.worst), int(freed.tick)])


## B-239 / B-241: a pose for the vehicle `v` right ahead of the driving carrier, on the first leg of its way: clear of the carrier's hull now
## (gap >= 0.01, at its facing and at the leg's), inside it after the carrier's next step (speed x DT along the leg). INF when there is none.
func _right_ahead(car: Dictionary, v: Dictionary) -> Vector2:
	var path: Array = (car.get("uorder", {}) as Dictionary).get("path", [])
	var step := float(Trips13._def(car).get("speed", 2.0)) * SimWorld.DT
	if path.is_empty() or (car.ufp as Vector2).distance_to(path[0]) < step + 1.0:
		return Vector2.INF
	var dir: Vector2 = ((path[0] as Vector2) - car.ufp).normalized()
	var next: Vector2 = car.ufp + dir * step
	var half := Trips13._hull_half(car)
	var vf := float(v.get("ufacing", Trips13.PARKED_FACING))
	for k in range(1, 1200):
		var p: Vector2 = car.ufp + dir * (0.005 * float(k))
		var now := minf(Trips13._box_gap(car.ufp, float(car.get("ufacing", 0.0)), half, p, vf, Trips13._hull_half(v)),
			Trips13._box_gap(car.ufp, dir.angle(), half, p, vf, Trips13._hull_half(v)))
		if now >= 0.01:
			return p if Trips13._box_gap(next, dir.angle(), half, p, vf, Trips13._hull_half(v)) < 0.0 else Vector2.INF
	return Vector2.INF


## B-241: steps the trip until the carrier drives a way with a pose right ahead of it for `v` (crossing its way), inside the re-plan window
## (the next tick is before trip.replan_at); then `v` drives there, on `floor` of bunker `e`, and the player gives it Hold, which applies at the
## start of the next tick, before movement and after the trips pass that saw it driving. The pose, or INF when none came within `ticks`.
func _hold_right_ahead(w: SimWorld, s: Dictionary, e: Dictionary, ticks: int) -> Vector2:
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	for i in ticks:
		var trip: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if trip.is_empty():
			return Vector2.INF
		var order: Dictionary = car.get("uorder", {})
		if w.tick + 1 < int(trip.get("replan_at", 0)) and String(order.get("phase", "")) in ["final", "exit"] and not (order.get("path", []) as Array).is_empty():
			v.ufacing = ((order.path[0] as Vector2) - car.ufp).angle() + PI * 0.5
			var pose := _right_ahead(car, v)
			if pose != Vector2.INF:
				var floor := Floor11.floor_of(e, car)
				v.ufp = pose
				v.ufloor = int(floor.id)
				v.uorder = {"type": "move", "floor_id": int(floor.id), "target": pose + Vector2(0.0, 6.0), "path": [], "phase": "plan"}
				floor.vehicles.append(v)
				w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(e.id), "bunker_unit_ids": [int(v.id)], "order": "hold",
					"floor_id": int(floor.id)})
				return pose
		w.step()
	return Vector2.INF


## B-241 (A58) / B-239: in a whole trip the player gives Hold to a vehicle driving across right ahead of the carrier on its way to the portal,
## inside its re-plan window. The carrier never steps into it (movement sees the Hold, the trips pass before did not); it stops with no order
## and the vehicle named (the stop wiring of _tick_to_portal), and when the vehicle has gone it drives on and ends its trip.
func test_b241_hold_given_right_ahead_of_a_carrier_driving_to_the_portal_stops_it_before_a_touch() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _across, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	if not check(_start(w, s), "the trip starts"):
		return
	var held := _drive(w, s, 30)
	check(int(held.waited) > 0, "held by the Leviathan lying across its way")
	var car: Dictionary = s.carrier
	var floor := Floor11.floor_of(s.a, car)
	(floor.vehicles as Array).erase(s.blocker)   # the Leviathan drives off the floor: the carrier is given its way when its retry is due
	var pose := _hold_right_ahead(w, s, s.a, 80)
	if not check(pose != Vector2.INF, "fixture: the carrier drives with a pose right ahead of it inside its re-plan window"):
		return
	var trip := _trip_of(w)
	w.step()
	check_eq(String((s.blocker.get("uorder", {}) as Dictionary).get("type", "")), "hold", "the Hold order applies")
	check(_pose_gap(s.a, car) >= 0.0, "the carrier has not stepped into the vehicle (gap %.3f)" % _pose_gap(s.a, car))
	check(not car.has("uorder"), "it stops: no order")
	check_eq(String(trip.get("reason", "")), "Waiting: a parked %s%s" % [_name_of(s.blocker), Trips13.WAIT_PORTAL_TAIL], "with the vehicle named")
	check_eq(int(trip.get("route_retry", -1)), int(trip.get("replan_at", -2)), "and looks again when the re-plan is due")
	var waits := _drive(w, s, Trips13.ROUTE_RETRY + 5)
	check(float(waits.worst) >= 0.0, "while the vehicle holds there it is never touched (least gap %.3f at tick %d)" % [float(waits.worst), int(waits.tick)])
	(floor.vehicles as Array).erase(s.blocker)   # the vehicle drives away
	var freed := _drive(w, s, 3000)
	check(bool(freed.ended), "freed: the carrier drives on and ends its trip")
	check(float(freed.worst) >= 0.0, "freed: it never touches (least gap %.3f at tick %d)" % [float(freed.worst), int(freed.tick)])


## B-239: the stop wiring of _tick_to_bay, in a whole trip: inside the carrier's re-plan window a vehicle comes to rest right ahead of it as it
## drives off to its bay (the player's Hold). It stops with no order, keeps its drive in trip.exit13 (tried again when the re-plan is due) and
## names the vehicle; it never touches it, and when the vehicle has gone it drives on to its bay and only then arrives.
func test_b239_a_vehicle_held_right_ahead_of_a_carrier_driving_to_its_bay_stops_it_until_it_goes() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var v: Dictionary = s.blocker
	(Floor11.floor_of(s.a, v).vehicles as Array).erase(v)   # off the floors until it is put on the carrier's way
	if not check(_start(w, s), "the trip starts"):
		return
	var car: Dictionary = s.carrier
	var trip: Dictionary = {}
	var e: Dictionary = {}
	for i in 4000:
		w.step()
		trip = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if trip.is_empty():
			break
		e = w.entities.get(int(trip.get("to", -1)), {})
		var order: Dictionary = car.get("uorder", {})
		if String(trip.get("phase", "")) == "to_bay" and not trip.has("pend") and not e.is_empty() and not Floor11.floor_of(e, car).is_empty() \
				and String(order.get("phase", "")) in ["final", "exit"] and (order.get("path", []) as Array).size() >= 1:
			break
	if not check(not trip.is_empty() and String(trip.get("phase", "")) == "to_bay", "fixture: the carrier drives off to its bay (%s)" % str(trip.get("phase", "-"))):
		return
	var floor := Floor11.floor_of(e, car)
	# a vehicle comes to rest far along its way: the way is chosen again, which opens a re-plan window (or holds it, and the retry opens one)
	v.ufp = (car.ufp as Vector2).lerp((car.uorder.path as Array).back(), 0.7)
	v.ufloor = int(floor.id)
	v.uorder = {"type": "hold"}
	floor.vehicles.append(v)
	w.step()
	(floor.vehicles as Array).erase(v)
	var pose := _hold_right_ahead(w, s, e, 60)
	if not check(pose != Vector2.INF, "fixture: the carrier drives off with a pose right ahead of it inside its re-plan window"):
		return
	w.step()
	check_eq(String((v.get("uorder", {}) as Dictionary).get("type", "")), "hold", "the Hold order applies")
	check(_pose_gap(e, car) >= 0.0, "the carrier has not stepped into the vehicle (gap %.3f)" % _pose_gap(e, car))
	check(not car.has("uorder"), "it stops: no order")
	check(trip.has("exit13"), "its drive to the bay is kept (trip.exit13)")
	check_eq(String(trip.get("reason", "")), "Waiting: a parked %s%s" % [_name_of(v), Trips13.WAIT_OFF_TAIL], "with the vehicle named")
	check(w.sys_state.network13.trips.has(int(s.ship.trip)), "it has not arrived")
	var bay: Vector2 = (trip.get("exit13", {}) as Dictionary).get("target", Vector2.INF)
	var waits := _drive(w, s, Trips13.ROUTE_RETRY + 5)
	check(float(waits.worst) >= 0.0, "while the vehicle holds there it is never touched (least gap %.3f at tick %d)" % [float(waits.worst), int(waits.tick)])
	(floor.vehicles as Array).erase(v)   # the vehicle drives away
	var tid := int(trip.id)
	var worst := INF
	var arrived := false
	for i in 1500:
		w.step()
		if not w.sys_state.network13.trips.has(tid) or String(w.sys_state.network13.trips[tid].get("phase", "")) != "to_bay":
			arrived = true
			break
		worst = minf(worst, _gap(e, car))
	check(arrived, "freed: the carrier drives on and arrives")
	check(worst >= 0.0, "freed: it never touches (least gap %.3f)" % worst)
	check(bay != Vector2.INF and (car.ufp as Vector2).distance_to(bay) <= 0.5, "it arrives at its bay %s (at %s)" % [str(bay), str(car.ufp)])


## B-240: the blocked answer's signature holds the floor grid exactly: one cell of any of the four cell sets moved to another (every count kept),
## or the full-floor hall changed, gives another signature; the same grid built in another order gives the same one, and a save (var_to_bytes)
## keeps it equal. A signature of the older form (cell counts) never equals it, so an old save's carrier searches once.
func test_b240_the_blocked_signature_holds_the_grid_cells_and_the_hall_exactly() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _across, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var car: Dictionary = s.carrier
	var floor := Floor11.floor_of(s.a, car)
	var still := Trips13._still(floor, car)
	var lk := Floor11.locked(floor)
	var target := Links13.eye(w, int(s.pid))
	var g1 := Floor11._grid(floor)
	var sig1 := Trips13._block_sig(g1, lk, still, car, car.ufp, target, int(s.pid))
	check(not still.is_empty() and sig1 == Trips13._block_sig(Floor11._grid(floor), lk, still, car, car.ufp, target, int(s.pid)), "the same floor: the same signature")
	for key in ["blocked", "open", "doors", "foot"]:
		var base := g1.duplicate(true)
		base[key][Vector2i(-41, -41)] = true
		var moved := base.duplicate(true)
		moved[key].erase(Vector2i(-41, -41))
		moved[key][Vector2i(-40, -40)] = true
		check_eq((moved[key] as Dictionary).size(), (base[key] as Dictionary).size(), "%s: the move keeps the count" % key)
		check(Trips13._block_sig(base, lk, still, car, car.ufp, target, int(s.pid)) != Trips13._block_sig(moved, lk, still, car, car.ufp, target, int(s.pid)),
			"%s: a cell moved, every count kept: another signature" % key)
		var back := base.duplicate(true)
		var keys: Array = (base[key] as Dictionary).keys()
		keys.reverse()
		back[key] = {}
		for c in keys:
			back[key][c] = true
		check(Trips13._block_sig(base, lk, still, car, car.ufp, target, int(s.pid)) == Trips13._block_sig(back, lk, still, car, car.ufp, target, int(s.pid)),
			"%s: the same cells in another order: the same signature" % key)
	var hall := g1.duplicate(true)
	if hall.has("hall13"):
		hall.erase("hall13")
	else:
		hall.hall13 = "b240_other_hall"
	check(Trips13._block_sig(hall, lk, still, car, car.ufp, target, int(s.pid)) != sig1, "the full-floor hall changed: another signature")
	check(bytes_to_var(var_to_bytes(sig1)) == sig1, "a save keeps the signature equal")
	var old: Array = sig1.slice(0, 7)
	old.append_array([(g1.blocked as Dictionary).size(), (g1.open as Dictionary).size(), (g1.doors as Dictionary).size(), (g1.foot as Dictionary).size()])
	old.append_array(sig1.slice(12))
	check(old != sig1, "the older form (cell counts) never equals it: an old save searches once")
	var memo := {"block_sig": old}
	var way := Trips13._clear_way(w, floor, car, car.ufp, target, int(s.pid), true, memo)
	check(not memo.has("block_sig") or memo.block_sig == sig1, "an old save's signature is searched past and replaced (%s)" % str(way.blocked))


## B-242: like _right_ahead, for a short leg (the lift drive's legs are under a tile, shorter than a hull): the pose just clear of the carrier
## in its direction of travel, where its next step would bring the hull into `v` (the waypoint may lie nearer). INF when none.
func _right_ahead_near(car: Dictionary, v: Dictionary) -> Vector2:
	var path: Array = (car.get("uorder", {}) as Dictionary).get("path", [])
	if path.is_empty():
		return Vector2.INF
	var step := float(Trips13._def(car).get("speed", 2.0)) * SimWorld.DT
	var dir: Vector2 = ((path[0] as Vector2) - car.ufp).normalized()
	var next: Vector2 = car.ufp + dir * step
	var half := Trips13._hull_half(car)
	var vf := float(v.get("ufacing", Trips13.PARKED_FACING))
	for k in range(1, 1200):
		var d := 0.005 * float(k)
		var p: Vector2 = car.ufp + dir * d
		var now := minf(Trips13._box_gap(car.ufp, float(car.get("ufacing", 0.0)), half, p, vf, Trips13._hull_half(v)),
			Trips13._box_gap(car.ufp, dir.angle(), half, p, vf, Trips13._hull_half(v)))
		if now >= 0.01:
			return p if Trips13._box_gap(next, dir.angle(), half, p, vf, Trips13._hull_half(v)) < 0.0 else Vector2.INF
	return Vector2.INF


## B-242 (A58): the carrier on its lift-landing drive (stage "lift", a floor that is not the portal floor, which has no trips spoil check) is
## stopped by the movement-time check (Floor11._walk_clear -> Trips13.step_blocked) when a vehicle comes to rest right ahead of it. It must
## wait WITH the vehicle named (not stand silent), never touch it, and drive on once the vehicle has gone.
func test_b242_lift_drive_held_vehicle_is_named() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var other: Dictionary = s.a.understrike_floors[1]
	(Floor11.floor_of(s.a, car).vehicles as Array).erase(car)   # the carrier waits in a bay of another floor: its first drive is to the lift
	other.vehicles.append(car)
	car.ufloor = int(other.id)
	(Floor11.floor_of(s.a, v).vehicles as Array).erase(v)
	Floor11._ensure_positions(s.a)
	if not check(_start(w, s), "the trip starts"):
		return
	var trip: Dictionary = {}
	var pose := Vector2.INF
	for i in 400:
		trip = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		var order: Dictionary = car.get("uorder", {})
		if trip.is_empty() or String(trip.get("stage", "")) != "lift" and i > 5:
			break
		if String(trip.get("stage", "")) == "lift" and not (order.get("path", []) as Array).is_empty():
			v.ufacing = ((order.path[0] as Vector2) - car.ufp).angle() + PI * 0.5
			pose = _right_ahead_near(car, v)
			if pose != Vector2.INF:
				break
		w.step()
	if not check(pose != Vector2.INF, "fixture lift pose: stage %s phase %s cf %d hall %d q %s o %s" % [str(trip.get("stage", "-")), str(trip.get("phase", "-")), int(Floor11.floor_of(s.a, car).get("id", -1)), int(s.a.understrike_floors[0].id), str(trip.get("queued", false)), str(car.get("uorder", {})).substr(0, 60)]):
		return
	v.ufp = pose
	v.ufloor = int(other.id)
	v.uorder = {"type": "move", "floor_id": int(other.id), "target": pose + Vector2(0.0, 6.0), "path": [], "phase": "plan"}
	other.vehicles.append(v)
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.a.id), "bunker_unit_ids": [int(v.id)], "order": "hold",
		"floor_id": int(other.id)})
	w.step()
	check_eq(String((v.get("uorder", {}) as Dictionary).get("type", "")), "hold", "the Hold order applies")
	check(_pose_gap(s.a, car) >= 0.0, "the carrier has not stepped into the vehicle (gap %.3f)" % _pose_gap(s.a, car))
	# s2-dbg24 (B-246): the stood tick says the wait, named, on its way to the lift; the trips pass of that same tick may then find a way round
	# (A58: it waits only while no clear way exists), so the words are checked as said (the event), not as still standing after the tick.
	var named := "Waiting: a parked %s%s" % [_name_of(v), LIFT_TAIL]
	check(w.events.any(func(e): return String(e.get("type", "")) == "Network13TripWaiting" and String(e.get("reason", "")) == named), "it says it waits with the vehicle named (%s)" % String(trip.get("reason", "")))
	check(int(trip.get("step_block13", -1)) == w.tick, "the held tick is stored on the trip")
	check(bytes_to_var(var_to_bytes(trip)) == trip, "the trip survives a save (var_to_bytes)")
	var worst := INF
	var silent := 0
	for i in 10:
		w.step()
		worst = minf(worst, _pose_gap(s.a, car))
		var way: Array = (car.get("uorder", {}) as Dictionary).get("path", [])
		if not String(trip.get("reason", "")).begins_with("Waiting: a parked ") and (way.is_empty() or _gap(s.a, car) < 0.0):   # B-242: never stood silent
			silent += 1
	check(worst >= 0.0, "held: never touched (least gap %.3f)" % worst)
	check_eq(silent, 0, "held: on every tick it waits named or drives a clear way round (%s)" % String(trip.get("reason", "")))
	(other.vehicles as Array).erase(v)   # the vehicle drives away
	var freed := _drive(w, s, 3000)
	check(bool(freed.ended), "freed: the carrier drives on and ends its trip")
	check(float(freed.worst) >= 0.0, "freed: it never touches (least gap %.3f)" % float(freed.worst))


# ---------------------------------------------------------------- B-243: a vehicle released from the lift landing, a carrier overlapped
## B-243: the least hull-box gap of the carrier's pose to EVERY other vehicle on its floor, driving or not (a set-down onto a hull that has just
## been given an order is an overlap all the same). INF off the floors (in the link or the cabin).
func _all_gap(e: Dictionary, car: Dictionary) -> float:
	if car.is_empty() or not car.has("ufp"):
		return INF
	var floor := Floor11.floor_of(e, car)
	if floor.is_empty() or (e.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id)):
		return INF
	var gap := INF
	for v in floor.get("vehicles", []):
		if int(v.id) != int(car.id) and v.has("ufp"):
			gap = minf(gap, Trips13._box_gap(car.ufp, float(car.get("ufacing", 0.0)), Trips13._hull_half(car), v.ufp, float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v)))
	return gap


## The player's own floor command for one vehicle (the floor view's right-click move, its H key hold).
func _player_order(w: SimWorld, e: Dictionary, v: Dictionary, order: String, floor: Dictionary, at := Vector2.ZERO) -> void:
	var cmd := {"type": "understrike_order", "issuer": 0, "building_id": int(e.id), "bunker_unit_ids": [int(v.id)], "order": order,
		"floor_id": int(floor.id)}
	if order == "move":
		cmd.target_x = at.x
		cmd.target_y = at.y
	w.submit(cmd)


## revc17 (c)/(d) in the practice: the Leviathan is driven onto B3's lift landing and held there (Hold); the carrier waits on B2 for it, named.
## {a, car, lev, b3} with the carrier waiting, or {} when the practice does not get there.
func _held_on_landing(w: SimWorld) -> Dictionary:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)
	var lev := _find(a, LEVIATHAN)
	var b3: Dictionary = a.understrike_floors[2]
	if not check(not lev.is_empty() and Floor11.floor_of(a, lev) == b3, "fixture: the Leviathan stands on B3"):
		return {}
	_player_order(w, a, lev, "move", b3, Floor11.LIFT_LANDING)
	for i in 600:
		w.step()
		if i > 2 and (lev.get("uorder", {}) as Dictionary).is_empty():
			break
	_player_order(w, a, lev, "hold", b3)
	var waited := 0
	for i in 3000:
		w.step()
		if String(_trip_of(w).get("reason", "")).ends_with(Trips13.WAIT_LIFT_TAIL):
			waited += 1
			if waited > 40:
				break
	if not check(waited > 40, "fixture: the carrier waits for the held Leviathan on the landing (lev %s, trip %s)" % [str(lev.get("ufp")), str(_trip_of(w).get("reason", ""))]):
		return {}
	check_eq(String((lev.get("uorder", {}) as Dictionary).get("type", "")), "hold", "fixture: the Leviathan is under Hold")
	return {"a": a, "car": car, "lev": lev, "b3": b3}


## B-243 (A58): the player releases the held Leviathan from the lift landing (a real move order to BAY 1, as revc17 played). On the tick of the
## order it still stands on the landing: the cabin never sets the carrier down onto it. The order parks it at (7.3, 2.6) (G12 spreads a group
## order, slot 0 is 1.2 tiles left of the click), its hull over the landing again, so the carrier waits in the cabin, the Leviathan named. The
## player then drives it to bay 2: the carrier steps off and goes on into the link. On every tick its hull keeps gap >= 0 from every vehicle,
## moving or not, and the Leviathan only ever has the player's own orders.
func test_b243_a_held_vehicle_released_from_the_landing_is_never_landed_on() -> void:
	var w := _practice()
	var s := _held_on_landing(w)
	if s.is_empty():
		return
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var lev: Dictionary = s.lev
	var b3: Dictionary = s.b3
	_player_order(w, a, lev, "move", b3, (Floor11.BAYS[0] as Vector2) - Vector2(1.2, 0.0))   # B-311: a lone vehicle stops at the click itself: clicked 1.2 further left, the same scene
	var run := _watch_landing(w, a, car, lev, b3, 400)
	check(int(run.landed) < 0, "while the Leviathan covers the landing the carrier is not set down (tick %d)" % int(run.landed))
	check_eq(lev.ufp, Vector2(7.3, 2.6), "fixture: the release parks the Leviathan 1.2 tiles left of the click, over the landing")
	check_eq(String(_trip_of(w).get("reason", "")), "Waiting: a parked %s%s" % [_name_of(lev), Trips13.WAIT_LIFT_TAIL], "it waits, the Leviathan named")
	_player_order(w, a, lev, "move", b3, Floor11.BAYS[1])   # B-311: as above
	var on := _watch_landing(w, a, car, lev, b3, 4000)
	check(int(on.landed) > 0, "once the Leviathan has left the landing the carrier is set down on B3 (tick %d)" % int(on.landed))
	check(float(run.worst) >= 0.0 and float(on.worst) >= 0.0, "it never overlaps any vehicle, moving or not (least gaps %.3f at tick %d, %.3f at tick %d)" % [float(run.worst), int(run.at), float(on.worst), int(on.at)])
	check((run.orders as Array).is_empty() and (on.orders as Array).is_empty(), "the Leviathan only ever has the player's move orders (%s %s)" % [str(run.orders), str(on.orders)])
	check(int(on.linked) > 0, "the carrier drives on into the link (tick %d)" % int(on.linked))


## B-243: steps `ticks` (or until the carrier, set down on `b3`, has left the floors for the link): the tick it was set down there, the tick it
## left, its least gap to any vehicle (_all_gap) and that tick, and any order the Leviathan had but the player's move.
func _watch_landing(w: SimWorld, a: Dictionary, car: Dictionary, lev: Dictionary, b3: Dictionary, ticks: int) -> Dictionary:
	var out := {"landed": -1, "linked": -1, "worst": INF, "at": -1, "orders": []}
	for i in ticks:
		w.step()
		var order: Dictionary = lev.get("uorder", {})
		if not order.is_empty() and String(order.get("type", "")) != "move":
			out.orders.append(String(order.get("type", "")))
		if int(out.landed) < 0 and Floor11.floor_of(a, car) == b3 and not (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id)):
			out.landed = w.tick
		var g := _all_gap(a, car)
		if g < float(out.worst):
			out.worst = g
			out.at = w.tick
		if int(out.landed) > 0 and Floor11.floor_of(a, car).is_empty():
			out.linked = w.tick
			break
	return out


## B-243 (A58): a carrier on its way to the portal finds another hull overlapping its own (put there by no step of its own: here the Leviathan
## is set onto it, standing still with no order, as revc17's stood at t2203). It gets free by itself: no tick overlaps deeper than the one
## before, it stands clear within a few ticks and stays clear, the Leviathan is never moved or re-ordered, and the trip goes on into the link.
func test_b243_a_carrier_overlapped_by_another_hull_drives_itself_clear() -> void:
	var w := _practice()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)
	var lev := _find(a, LEVIATHAN)
	var b3: Dictionary = a.understrike_floors[2]
	var on_b3 := false
	for i in 3000:
		w.step()
		if Floor11.floor_of(a, car) == b3 and not (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id)) \
				and (car.ufp as Vector2).distance_to(Floor11.LIFT_LANDING) > 1.5:
			on_b3 = true
			break
	if not check(on_b3, "fixture: the carrier drives on B3 to the portal"):
		return
	lev.ufp = (car.ufp as Vector2) + Vector2(0.0, 0.9)   # revc17 t2203: the Leviathan 0.9 below the carrier's centre, nose east
	lev.ufacing = 0.0
	lev.erase("uorder")
	var at: Vector2 = lev.ufp
	var gap := _all_gap(a, car)
	if not check(gap < -0.5, "fixture: the hulls overlap (gap %.3f)" % gap):
		return
	var deeper := 0
	var freed := -1
	var touched_after := 0
	var linked := -1
	var t0 := w.tick
	for i in 3000:
		w.step()
		var g := _all_gap(a, car)
		if freed < 0:
			if g < gap - 0.000001:
				deeper += 1
			gap = g
			if g >= 0.0:
				freed = w.tick - t0
		elif g < 0.0:
			touched_after += 1
		if Floor11.floor_of(a, car).is_empty():
			linked = w.tick
			break
		if lev.ufp != at or not (lev.get("uorder", {}) as Dictionary).is_empty():
			check(false, "the Leviathan is never moved or re-ordered (%s %s)" % [str(lev.ufp), str(lev.get("uorder", {}))])
			return
	check_eq(deeper, 0, "no tick overlaps deeper than the tick before")
	check(freed > 0 and freed <= 60, "the carrier stands clear within 60 ticks (%d)" % freed)
	check_eq(touched_after, 0, "once clear it never touches again")
	check(linked > 0, "the trip goes on into the link (tick %d)" % linked)


# ---------------------------------------------------------------- s2-dbg24: B-243 escape guards, B-246 .. B-249
const LIFT_TAIL := " blocks the way to the lift."   # B-246: the words of a wait on the drive to the lift (Trips13.WAIT_LIFT_DRIVE_TAIL)
const PASSING := "Waiting: %s %s is passing."   # B-255: the words of a stand for a driving vehicle (Trips13.WAIT_PASSING); B-273: [article, name]


## The portal of bunker `e` (its first by id), or -1.
func _portal_of(w: SimWorld, e: Dictionary) -> int:
	var ids: Array = w.sys_state.network13.portals.keys()
	ids.sort()
	for p in ids:
		if int(w.sys_state.network13.portals[p].bunker) == int(e.id):
			return int(p)
	return -1


## B-243 (A58, kills s2-dbg23's M5): an overlapped carrier's way out never overlaps the hull deeper than it does now, the turn onto the way out
## included (Floor11 turns a vehicle to its leg at once). Here a parked Leviathan lies across the carrier's side, 0.2 deep: every heading that
## leaves it turns the carrier's long axis into it, and the two along it run longer than ESCAPE_REACH. So there is no way out (it waits), and
## never one that starts by turning deeper in.
func test_b243_an_escape_never_turns_the_carrier_deeper_into_the_hull_it_overlaps() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _off_lane, 0.0)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var car: Dictionary = s.carrier
	var lev: Dictionary = s.blocker
	var floor := Floor11.floor_of(s.a, car)
	var g := Floor11._grid(floor)
	var lk := Floor11.locked(floor)
	var found := false
	for yy in range(6, 20):
		for xx in range(8, 34):
			if found:
				break
			car.ufp = Vector2(0.5 * float(xx), 0.5 * float(yy))
			car.ufacing = 0.0
			lev.ufp = (car.ufp as Vector2) + Vector2(0.0, -1.3)
			lev.ufacing = 0.0
			# the floor itself lets it drive straight off the hull's side (no depth limit, so this run ignores the guard under test)
			found = Trips13._escape_run(g, lk, car, [lev], [-INF], PI * 0.5, Trips13.ROOM_GAP, Trips13.ESCAPE_REACH) < INF
	if not check(found, "fixture: a pose on the floor with open floor beside the hull"):
		return
	var now := Trips13._hull_room([car.ufp], [lev], car)
	check(absf(now + 0.2) < 0.001, "fixture: the hulls overlap 0.2 (%.3f)" % now)
	var free := Trips13._escape(floor, car, [lev])
	var worst := INF
	if not free.is_empty():
		var dist := (car.ufp as Vector2).distance_to(free.at)
		var d := 0.0
		while d <= dist + 0.000001:
			var p: Vector2 = (car.ufp as Vector2) + Vector2.from_angle(float(free.face)) * d
			worst = minf(worst, Trips13._box_gap(p, float(free.face), Trips13._hull_half(car), lev.ufp, 0.0, Trips13._hull_half(lev)))
			d += Trips13.ESCAPE_STEP
	check(free.is_empty() or worst >= now - 0.000001, "no way out that overlaps deeper than now (%s, least gap on it %.3f, now %.3f)" % [str(free), worst, now])


## B-243 (A58, kills s2-dbg23's M6): a carrier held by a vehicle that leaves it no way (the Leviathan across the chamber) has a second hull set
## onto its own (no step of its own put it there). When it looks again it drives itself out of that hull (its escape13 order) and waits there,
## clear of both, named; neither hull is ever moved or re-ordered.
func test_b243_a_held_carrier_overlapped_by_a_hull_drives_clear_and_waits_there() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _across, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	if not check(_start(w, s), "the trip starts"):
		return
	var held := _drive(w, s, 400)
	if not check(not bool(held.ended) and int(held.waited) > 100, "fixture: the carrier waits for the Leviathan (%d ticks)" % int(held.waited)):
		return
	var car: Dictionary = s.carrier
	var floor := Floor11.floor_of(s.a, car)
	var atlas := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[1], "a_mb_atlas")
	if not check(not atlas.is_empty(), "fixture: an Atlas to set onto the carrier"):
		return
	(s.a.understrike_floors[1].vehicles as Array).erase(atlas)
	floor.vehicles.append(atlas)
	atlas.ufloor = int(floor.id)
	atlas.erase("uorder")
	var placed := false
	for off in [Vector2(0.0, 0.8), Vector2(0.0, -0.8), Vector2(0.8, 0.0), Vector2(-0.8, 0.0)]:
		atlas.ufp = (car.ufp as Vector2) + off
		atlas.ufacing = 0.0 if off.x == 0.0 else PI * 0.5
		if _all_gap(s.a, car) < -0.1 and not Trips13._escape(floor, car, Trips13._still(floor, car)).is_empty():
			placed = true
			break
	if not check(placed, "fixture: the Atlas overlaps the carrier and a way out exists"):
		return
	var at: Vector2 = atlas.ufp
	var lev_at: Vector2 = s.blocker.ufp
	var freed := -1
	var after := 0
	var t0 := w.tick
	var trip: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
	for i in 200:
		w.step()
		var gap := _all_gap(s.a, car)
		if freed < 0 and gap >= 0.0:
			freed = w.tick - t0
		elif freed >= 0 and gap < 0.0:
			after += 1
		if atlas.ufp != at or s.blocker.ufp != lev_at or not (atlas.get("uorder", {}) as Dictionary).is_empty():
			check(false, "the hulls are never moved or re-ordered")
			return
	check(freed > 0 and freed <= Trips13.ROUTE_RETRY + 60, "it drives out of the Atlas within %d ticks (%d)" % [Trips13.ROUTE_RETRY + 60, freed])
	check_eq(after, 0, "once clear it never touches again")
	check(String(trip.get("reason", "")).begins_with("Waiting: a parked "), "it waits clear, named (%s)" % String(trip.get("reason", "")))
	check(not w.sys_state.network13.trips.get(int(s.ship.trip), {}).is_empty(), "the trip is not ended")


## B-242 / B-246: the fixture trip's carrier waits in a bay of B2 (not the portal floor), so its first drive is to the lift; a vehicle comes to
## rest right ahead of it on that drive, under the player's Hold. {s, car, v, other, trip} after the tick the Hold applied, else {}.
func _lift_drive_stood(w: SimWorld) -> Dictionary:
	var r := _lift_drive_pose(w)
	if r.is_empty():
		return {}
	var v: Dictionary = r.v
	var other: Dictionary = r.other
	var pose: Vector2 = r.pose
	v.ufp = pose
	v.ufloor = int(other.id)
	v.uorder = {"type": "move", "floor_id": int(other.id), "target": pose + Vector2(0.0, 6.0), "path": [], "phase": "plan"}
	other.vehicles.append(v)
	_player_order(w, r.s.a, v, "hold", other)
	w.step()
	if not check_eq(String((v.get("uorder", {}) as Dictionary).get("type", "")), "hold", "fixture: the Hold order applies"):
		return {}
	return r


## s2-dbg25: the set-up of _lift_drive_stood up to the pose right ahead of the carrier on its drive to the lift; the vehicle `v` is off every
## floor (facing across the way) until the test puts it there. {s, car, v, other, trip, pose}, else {}.
func _lift_drive_pose(w: SimWorld) -> Dictionary:
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return {}
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var other: Dictionary = s.a.understrike_floors[1]
	(Floor11.floor_of(s.a, car).vehicles as Array).erase(car)
	other.vehicles.append(car)
	car.ufloor = int(other.id)
	(Floor11.floor_of(s.a, v).vehicles as Array).erase(v)
	Floor11._ensure_positions(s.a)
	if not check(_start(w, s), "the trip starts"):
		return {}
	var trip: Dictionary = {}
	var pose := Vector2.INF
	for i in 400:
		trip = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		var order: Dictionary = car.get("uorder", {})
		if trip.is_empty() or String(trip.get("stage", "")) != "lift" and i > 5:
			break
		if String(trip.get("stage", "")) == "lift" and not (order.get("path", []) as Array).is_empty():
			v.ufacing = ((order.path[0] as Vector2) - car.ufp).angle() + PI * 0.5
			pose = _right_ahead_near(car, v)
			if pose != Vector2.INF:
				break
		w.step()
	if not check(pose != Vector2.INF, "fixture: a pose right ahead on the drive to the lift"):
		return {}
	return {"s": s, "car": car, "v": v, "other": other, "trip": trip, "pose": pose}


## B-246 (A58): the vehicle under Hold is never released, but a way round it to the lift exists. The carrier stands for it (named, on its way to
## the lift), then takes that way: it rides the lift off B2 and its hull keeps gap >= 0 on every tick; the held vehicle keeps its Hold and pose.
func test_b246_lift_drive_goes_round_a_vehicle_held_on_its_way() -> void:
	var w := make_world({"network13": true})
	var r := _lift_drive_stood(w)
	if r.is_empty():
		return
	var s: Dictionary = r.s
	var car: Dictionary = r.car
	var v: Dictionary = r.v
	var other: Dictionary = r.other
	var trip: Dictionary = r.trip
	var named := "Waiting: a parked %s%s" % [_name_of(v), LIFT_TAIL]
	check(w.events.any(func(e): return String(e.get("type", "")) == "Network13TripWaiting" and String(e.get("reason", "")) == named),
		"stood: it says it waits, the vehicle named, on its way to the lift (%s)" % String(trip.get("reason", "")))
	var at: Vector2 = v.ufp
	var worst := _pose_gap(s.a, car)
	var left := -1
	for i in 1500:
		w.step()
		if Floor11.floor_of(s.a, car) != other:
			left = w.tick
			break
		worst = minf(worst, _pose_gap(s.a, car))
		if v.ufp != at or String((v.get("uorder", {}) as Dictionary).get("type", "")) != "hold":
			check(false, "the held vehicle keeps its Hold and its pose")
			return
	check(left > 0, "a way round exists: the carrier takes it and rides the lift off B2 (tick %d, reason '%s')" % [left, String(trip.get("reason", ""))])
	check(worst >= 0.0, "it never touches the held vehicle (least gap %.3f)" % worst)


## B-247 (A58): a carrier that Floor11's step check stands keeps its order, but it is a still hull for every other vehicle's checks (_still), not
## one passing by (_drives), until its next free step.
func test_b247_a_carrier_stood_by_the_step_check_is_a_still_hull_for_others() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	if not check(_start(w, s), "the trip starts"):
		return
	w.step()
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var floor := Floor11.floor_of(s.a, car)
	var other := {"id": -1, "def": "ifv", "ufp": Vector2(-50, -50)}   # any other vehicle's view of the floor
	car.ufacing = 0.0
	v.ufacing = 0.0
	v.erase("uorder")
	v.ufp = (car.ufp as Vector2) + Vector2(Trips13._hull_half(car).x + Trips13._hull_half(v).x + 0.02, 0.0)
	var order := {"type": "move", "floor_id": int(floor.id), "target": (car.ufp as Vector2) + Vector2(4.0, 0.0), "path": [(car.ufp as Vector2) + Vector2(4.0, 0.0)],
		"phase": "final", "net13_trip": int(s.ship.trip)}
	car.uorder = order
	check(not Trips13._still(floor, other).has(car), "driving: not a still hull")
	check(Trips13.step_blocked(w, floor, car, order, 0.5), "fixture: its next step would touch the vehicle right ahead")
	check(Trips13._still(floor, other).has(car), "stood: a still hull for another vehicle's checks")
	check(not Trips13._drives(car, {}), "stood: not a vehicle passing by")
	v.ufp = (v.ufp as Vector2) + Vector2(0.0, 6.0)   # the way opens
	check(not Trips13.step_blocked(w, floor, car, order, 0.5), "the way open: it steps")
	check(not Trips13._still(floor, other).has(car), "stepping again: not a still hull")


## B-247 (A58, reva29 4c): two carriers on B2 drive to the lift at once, the second standing right on the first one's way. Each may stand for the
## other or go round it, but they never overlap, and neither waits for ever: both ride the lift off B2.
func test_b247_two_carriers_on_one_floor_never_overlap_and_both_reach_the_lift() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var a: Dictionary = s.a
	var car: Dictionary = s.carrier
	var other: Dictionary = a.understrike_floors[1]
	(Floor11.floor_of(a, s.blocker).vehicles as Array).erase(s.blocker)
	(Floor11.floor_of(a, car).vehicles as Array).erase(car)
	other.vehicles = [car]
	car.ufloor = int(other.id)
	car.erase("ufp")
	var car2 := Understrike.park_practice_vehicle(w, a, other, CARRIER)
	if not check(not car2.is_empty(), "fixture: a second carrier on B2"):
		return
	car2.erase("ufp")
	Floor11._ensure_positions(a)
	Stock13.put(w, a, "fuel", 100)
	var ship2: Dictionary = s.ship.duplicate(true)
	ship2.id = w._new_id()
	ship2.carrier = int(car2.id)
	ship2.want = {"fuel": 50}
	if not check(Trips13.start_carrier(w, s.ship) == "" and Trips13.start_carrier(w, ship2) == "", "both trips start"):
		return
	w.sys_state.network13.shipments = {int(s.ship.id): s.ship, int(ship2.id): ship2}
	var worst := INF
	var at := -1
	var off := {}
	for i in 3000:
		w.step()
		for c in [car, car2]:
			if not off.has(int(c.id)) and Floor11.floor_of(a, c) != other:
				off[int(c.id)] = w.tick
		if off.size() == 2:
			break
		var ride: Array = a.get("understrike_transfer", {}).get("unit_ids", [])
		if Floor11.floor_of(a, car) == other and Floor11.floor_of(a, car2) == other and not ride.has(int(car.id)) and not ride.has(int(car2.id)):
			var g := Trips13._box_gap(car.ufp, float(car.get("ufacing", 0.0)), Trips13._hull_half(car), car2.ufp, float(car2.get("ufacing", 0.0)), Trips13._hull_half(car2))
			if g < worst:
				worst = g
				at = w.tick
	check(worst >= 0.0, "the two carriers never overlap (least gap %.3f at tick %d)" % [worst, at])
	check_eq(off.size(), 2, "neither waits for ever: both ride the lift off B2 (%s)" % str(off))


## B-248 (kills reva31's M6): the wait the step check said holds only for the tick it stood the carrier (B-242); a tick later, after a free
## step, the trips pass clears it.
func test_b248_the_step_block_reason_clears_the_tick_after() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")) or not check(_start(w, s), "the trip starts"):
		return
	var trip: Dictionary = w.sys_state.network13.trips[int(s.ship.trip)]
	var said := "Waiting: a parked MB-12 Atlas%s" % Trips13.WAIT_PORTAL_TAIL
	trip.reason = said
	trip.step_block13 = w.tick
	Trips13._clear_wait(w, trip)
	check_eq(String(trip.get("reason", "")), said, "the tick it stood: the reason stays")
	trip.step_block13 = w.tick - 1
	Trips13._clear_wait(w, trip)
	check_eq(String(trip.get("reason", "")), "", "a tick later: the reason is cleared")


## B-248 (kills reva31's M8): a carrier whose pose already overlaps a still hull (a vehicle set onto it) may step away from it: a step that
## overlaps no deeper is not stood; a step deeper in is.
func test_b248_a_carrier_already_touching_may_step_away_but_not_deeper() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, PI * 0.5)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")) or not check(_start(w, s), "the trip starts"):
		return
	w.step()
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var floor := Floor11.floor_of(s.a, car)
	car.ufacing = 0.0
	v.ufacing = 0.0
	v.erase("uorder")
	v.ufp = (car.ufp as Vector2) - Vector2(Trips13._hull_half(car).x + Trips13._hull_half(v).x - 0.1, 0.0)   # 0.1 into its tail
	check(Trips13._hull_room([car.ufp], [v], car) < -0.05, "fixture: the hulls overlap")
	var away := {"type": "move", "floor_id": int(floor.id), "target": (car.ufp as Vector2) + Vector2(4.0, 0.0), "path": [(car.ufp as Vector2) + Vector2(4.0, 0.0)],
		"phase": "final", "net13_trip": int(s.ship.trip)}
	car.uorder = away
	check(not Trips13.step_blocked(w, floor, car, away, 0.5), "a step away from the hull it overlaps is taken")
	var into := {"type": "move", "floor_id": int(floor.id), "target": (car.ufp as Vector2) - Vector2(4.0, 0.0), "path": [(car.ufp as Vector2) - Vector2(4.0, 0.0)],
		"phase": "final", "net13_trip": int(s.ship.trip)}
	car.uorder = into
	check(Trips13.step_blocked(w, floor, car, into, 0.5), "a step deeper into it is stood")


## B-249 (A58): a Leviathan that comes out of the portal onto its own empty portal floor parks where its trip puts it (no click of the player's).
## A two-bay vehicle takes the two bays side by side (FULL_FLOORS.md), so it parks across both and leaves a lift-landing spot clear: a carrier
## can still land on that floor, whatever way it faces. (G12's spot for it, BAYS[0], covered all six: the carrier could never land there.)
func test_b249_a_leviathan_parked_by_its_trip_leaves_a_lift_landing_spot() -> void:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)
	var lev := _find(a, LEVIATHAN)
	var b3: Dictionary = a.understrike_floors[2]
	var pid := _portal_of(w, a)
	if not check(pid >= 0 and Floor11.floor_of(a, lev) == b3 and int(w.sys_state.network13.portals[pid].floor_id) == int(b3.id), "fixture: the Leviathan on B3, A's portal floor"):
		return
	(b3.vehicles as Array).erase(lev)
	lev.erase("uorder")
	var others := (b3.vehicles as Array).filter(func(u): return int(u.id) != int(car.id))
	if not check(others.is_empty(), "fixture: B3 is empty"):
		return
	var trip := {"id": w._new_id(), "kind": "vehicle", "unit": lev, "unit_id": int(lev.id), "owner": 0, "from": int(ids[1]), "to": int(a.id),
		"portal": pid, "phase": "in_link", "reserve": {"entrance": int(a.id), "floor_id": int(b3.id), "bays": 2}, "reason": ""}
	w.sys_state.network13.trips[int(trip.id)] = trip
	Trips13._to_bay(w, trip, a, b3, pid)
	w.sys_state.network13.trips.erase(int(trip.id))   # only its parking is under test: Floor11 drives it there
	lev.uorder = (trip.pend as Dictionary).duplicate(true)
	lev.uorder.erase("net13_trip")
	for i in 900:
		w.step()
		if (lev.get("uorder", {}) as Dictionary).is_empty():
			break
	check((lev.get("uorder", {}) as Dictionary).is_empty(), "fixture: the Leviathan has parked (%s)" % str(lev.get("ufp")))
	var held: Array = []
	for f in [0.0, PI * 0.5, PI, -PI * 0.5]:
		var ghost := car.duplicate()
		ghost.ufacing = f
		if Trips13.lift_landing({"vehicles": [lev]}, ghost) == Vector2.INF:
			held.append(f)
	check(held.is_empty(), "a carrier has a clear lift-landing spot on B3, any way it faces (Leviathan at %s facing %.2f; none for %s)" % [str(lev.ufp), float(lev.get("ufacing", 0.0)), str(held)])


# ---------------------------------------------------------------- s2-dbg25: B-251, B-252, B-254, B-255, B-258, B-260
## B-255 (A58.moving): a vehicle DRIVING right across the carrier's way to the lift (an order of its own; G12 has no vehicle collision): the
## carrier never steps into it. On every tick it stands, the vehicle named as passing, and the tick is marked (kills reva32's R3: a repeat stand
## on the next tick is said and marked too); once the vehicle has gone it drives on and ends its trip, never touching.
func test_b255_a_carrier_stands_for_a_vehicle_driving_across_its_way_and_says_so() -> void:
	var w := make_world({"network13": true})
	var r := _lift_drive_pose(w)
	if r.is_empty():
		return
	var s: Dictionary = r.s
	var car: Dictionary = r.car
	var v: Dictionary = r.v
	var other: Dictionary = r.other
	var trip: Dictionary = r.trip
	var pose: Vector2 = r.pose
	var along := Vector2.from_angle(float(v.ufacing))   # its long axis lies across the carrier's way: it drives along it, across that way
	v.ufloor = int(other.id)
	other.vehicles.append(v)
	var passing := PASSING % [_art(_name_of(v)), _name_of(v)]
	var worst := INF
	var stood := 0
	var silent := 0
	for i in 12:
		v.ufp = pose   # it keeps driving across, always right ahead of the carrier
		v.uorder = {"type": "move", "floor_id": int(other.id), "target": pose + along * 3.0, "path": [pose + along * 3.0], "phase": "final"}
		w.step()
		worst = minf(worst, _all_gap(s.a, car))
		if (car.get("uorder", {}) as Dictionary).has("stood13"):
			stood += 1
			if int(trip.get("step_block13", -1)) != w.tick or String(trip.get("reason", "")) != passing:
				silent += 1
	check(worst >= 0.0, "it never steps into the driving vehicle (least gap %.3f)" % worst)
	check(stood >= 11, "it stands while the vehicle drives across its way (%d of 12 ticks)" % stood)
	check_eq(silent, 0, "every tick it stands is marked and says '%s' (%s)" % [passing, String(trip.get("reason", ""))])
	(other.vehicles as Array).erase(v)   # the vehicle has driven on
	var freed := _drive(w, s, 3000)
	check(bool(freed.ended), "freed: the carrier drives on and ends its trip")
	check(float(freed.worst) >= 0.0, "freed: it never touches (least gap %.3f)" % float(freed.worst))


## B-258 (A58.moving): Cancel Trip while the carrier rides the lift clears its trip and its order, but the cabin still sets it down. A lift never
## sets a carrier down on a hull, whatever its trip state: a parked vehicle covers its own G12 landing spot, so it steps off where its hull is
## clear, or stays in the cabin; never onto the vehicle.
func test_b258_a_cancelled_carrier_in_the_cabin_is_never_set_down_on_a_hull() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, 0.0)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var hall := Floor11.floor_of(s.a, car)
	var dest: Dictionary = s.a.understrike_floors[1]
	(hall.vehicles as Array).erase(v)
	dest.vehicles.append(v)
	v.ufloor = int(dest.id)
	v.ufp = Floor11._landing(car, "lift")
	v.ufacing = 0.0
	v.erase("uorder")
	car.erase("uorder")   # its trip was cancelled while it rode: no trip, no order
	s.a.understrike_transfer = {"unit_ids": [int(car.id)], "from": int(hall.id), "to": int(dest.id), "ticks": 2, "total": 2}
	var worst := INF
	var landed := false
	for i in 40:
		w.step()
		worst = minf(worst, _all_gap(s.a, car))
		landed = landed or (Floor11.floor_of(s.a, car) == dest and _all_gap(s.a, car) < INF)
	check(worst >= 0.0, "the cabin never sets it down on the parked vehicle (least gap %.3f, landed %s at %s)" % [worst, str(landed), str(car.get("ufp"))])


## B-262 (test_p3 stall, RUN/tmp/s2-dbg26/p3probe.out; orch ruling B-262): a floor's fit-out moved its IFV and the carrier (no trip) off on one
## tick; both were sent to the same bay, by G12's lone-vehicle order 1.2 tiles short of it, so the IFV stood at (7.3, 2.6) on every lift-landing
## spot of B2 and the cabin held the carrier for good. Now each takes its own bay (the bays of vehicles already sent there count), at the bay
## spot itself, never on the lift landing; the carrier steps off clear and the IFV leaves a landing spot free.
func _b262() -> Dictionary:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)   # Bunker 1's carrier, parked on its B2 (practice13)
	var ifv := _find(a, "ifv")   # Bunker 1's IFV, parked on its B1 (the Workshop floor test_p3 fits out)
	if car.is_empty() or ifv.is_empty() or Floor11.floor_of(a, car) == Floor11.floor_of(a, ifv):
		return {}
	var src: Dictionary = Floor11.floor_of(a, ifv)
	(Floor11.floor_of(a, car).vehicles as Array).erase(car)   # test_p3: the carrier stands on B1 too when its fit-out moves both off
	src.vehicles.append(car)
	car.ufloor = int(src.id)
	car.ufp = Vector2(14.5, 6.0)
	car.erase("uorder")
	return {"w": w, "a": a, "car": car, "ifv": ifv, "src": src}


func test_b262_two_vehicles_moved_off_on_one_tick_take_their_own_bays_clear_of_the_lift_landing() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	FullFloor13._move_off(w, a, s.src)
	var to_car := int(car.get("uorder", {}).get("floor_id", -1))
	var to_ifv := int(ifv.get("uorder", {}).get("floor_id", -1))
	if not check(to_car >= 0 and to_car == to_ifv and to_car != int(s.src.id), "fixture: both are sent to the same other floor (%d, %d)" % [to_car, to_ifv]):
		return
	var dest := Understrike._floor(a, to_car)
	var spots: Array = [Floor11.BAYS[0], Floor11.BAYS[1]] if not dest.get("room", {}).has("full13") else FullFloor13.bay_points(dest)
	var t_car: Vector2 = car.uorder.target
	var t_ifv: Vector2 = ifv.uorder.target
	check(spots.has(t_car) and spots.has(t_ifv), "each goes to a bay spot itself, no group offset (carrier %s, IFV %s)" % [str(t_car), str(t_ifv)])
	check(t_car != t_ifv, "never the same bay")
	for u in [car, ifv]:
		var t: Vector2 = u.uorder.target
		for k in Trips13.LANDING_SPOTS:
			var p := Floor11._landing({"id": k}, "lift")
			check(t.distance_to(p) > Trips13._hull_half(u).length(), "%s's spot %s is off the lift-landing spot %s at any heading" % [_name_of(u), str(t), str(p)])
	var landed_gap := INF   # the hull gap at the pose the lift set the carrier down at (its landing spot, facing as it rode)
	var landed_at := ""
	var ride_face := 0.0
	var done := false
	for i in 3000:
		if Floor11.floor_of(a, car) != dest:
			ride_face = float(car.get("ufacing", 0.0))
		w.step()
		if landed_at == "" and Floor11.floor_of(a, car) == dest:
			var ghost := car.duplicate()
			ghost.ufacing = ride_face
			for j in Trips13.LANDING_SPOTS:
				var p := Floor11._landing({"id": int(car.id) + j}, "lift")
				if landed_at == "" and car.ufp.distance_to(p) <= 0.25:
					landed_gap = Trips13._hull_room([p], Trips13._hulls(dest, car), ghost)
					landed_at = "t%d spot %s f%.3f" % [w.tick, str(p), ride_face]
		if Floor11.floor_of(a, car) == dest and Floor11.floor_of(a, ifv) == dest and not a.has("understrike_transfer") \
				and not car.has("uorder") and not ifv.has("uorder"):
			done = true
			break
	if not check(done, "both parked on B%d (carrier at %s %s, IFV at %s, lift %s)" % [Floor11.floor_index(a, int(dest.id)) + 1, str(car.get("ufp")),
			str(car.get("uorder", {})), str(ifv.get("ufp")), str(a.get("understrike_transfer", {}))]):
		return
	check(landed_at != "" and landed_gap >= 0.0, "the lift set the carrier down clear (gap %.3f at %s)" % [landed_gap, landed_at])
	check(car.ufp.distance_to(t_car) < 0.3 and ifv.ufp.distance_to(t_ifv) < 0.3, "each stands at its bay (carrier %s, IFV %s)" % [str(car.ufp), str(ifv.ufp)])
	check(Trips13.lift_landing(dest, car) != Vector2.INF, "a carrier can still step off the lift there")


## B-262 (orch ruling): a carrier that truly has no clear floor waits in the cabin with a named reason, and the fit-out shows why it waits. Here
## a player-parked IFV stands in the middle of the lift-landing spots of the floor the carrier is moved to (a player move may end anywhere, B-257).
func test_b262_a_carrier_held_in_the_cabin_says_why_on_the_fit_out() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	(s.src.vehicles as Array).erase(ifv)
	var dest := {}
	for f in a.understrike_floors:
		if dest.is_empty() and f != s.src and FullFloor13._free_bays(a, f) >= 2 and not f.get("room", {}).has("full13"):
			dest = f
	if not check(not dest.is_empty(), "fixture: a G12 floor with two free bays"):
		return
	if not dest.has("vehicles"):
		dest.vehicles = []
	dest.vehicles.append(ifv)
	ifv.ufloor = int(dest.id)
	ifv.ufp = Vector2(6.0, 3.25)
	ifv.ufacing = 0.0
	if not check(Trips13.lift_landing(dest, car) == Vector2.INF, "fixture: the IFV covers every lift-landing spot there"):
		return
	FullFloor13._move_off(w, a, s.src)
	if not check(int(car.get("uorder", {}).get("floor_id", -1)) == int(dest.id), "fixture: the carrier is sent there (%s)" % str(car.get("uorder", {}))):
		return
	var held := false
	for i in 600:
		w.step()
		check(Floor11.floor_of(a, car) != dest, "never set down on the IFV (tick %d at %s)" % [w.tick, str(car.get("ufp"))])
		var t: Dictionary = a.get("understrike_transfer", {})
		if not t.is_empty() and int(t.ticks) == 0 and (t.unit_ids as Array).has(int(car.id)):
			held = true
			break
	if not check(held, "the carrier waits in the cabin at B%d" % [Floor11.floor_index(a, int(dest.id)) + 1]):
		return
	check_eq(FullFloor13._move_words(w, a, [car]), "Waiting: the %s waits in the lift: a parked %s covers B%d's lift landing." % [_name_of(car),
		_name_of(ifv), Floor11.floor_index(a, int(dest.id)) + 1], "the fit-out says why it waits")
	ifv.ufp = Vector2(14.5, 6.0)
	var landed := false
	for i in 60:
		w.step()
		if Floor11.floor_of(a, car) == dest:
			landed = true
			break
	check(landed, "it steps off once the landing is clear")
	check_eq(FullFloor13._move_words(w, a, []), "Waiting: moving 0 vehicle(s) off this floor.", "the plain wait line otherwise")


## B-262 (orch ruling): no G13-issued relocation leaves a vehicle standing on the lift-landing spots. An Atlas (half length 2.35) at G12's
## bay 1 (8.5, 2.6) reaches the spot (6.4, 3.0) at some heading, so the fit-out sends it to bay 2; an IFV fits bay 1.
func test_b262_a_long_vehicle_moved_off_skips_a_bay_that_would_cover_the_lift_landing() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var a: Dictionary = s.a
	var dest := {}
	for f in a.understrike_floors:
		if dest.is_empty() and f != s.src and FullFloor13._free_bays(a, f) >= 2 and not f.get("room", {}).has("full13") \
				and (f.get("vehicles", []) as Array).is_empty():
			dest = f
	if not check(not dest.is_empty(), "fixture: an empty G12 floor"):
		return
	var atlas: Dictionary = (s.ifv as Dictionary).duplicate(true)
	atlas.def = "a_mb_atlas"
	check(Trips13.on_landing(atlas, Floor11.BAYS[0]) and not Trips13.on_landing(atlas, Floor11.BAYS[1]), "fixture: bay 1 covers the landing for an Atlas")
	check_eq(FullFloor13._move_spot(a, dest, atlas), Floor11.BAYS[1], "the Atlas goes to bay 2")
	check_eq(FullFloor13._move_spot(a, dest, s.ifv), Floor11.BAYS[0], "the IFV to bay 1")


## B-260 / B-249: every G13 path that parks a two-bay vehicle on a floor with G12's two bays parks it across both: the drive out of the portal
## lane after Cancel Trip (_send_clear) and the bay spot on another floor or a drive on (_bay_spot; kills reva32's R5). A one-bay vehicle keeps
## its own bay.
func test_b260_a_two_bay_vehicle_sent_home_by_a_g13_path_parks_across_both_bays() -> void:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)
	var lev := _find(a, LEVIATHAN)
	var b3: Dictionary = a.understrike_floors[2]
	var pid := _portal_of(w, a)
	if not check(pid >= 0 and Floor11.floor_of(a, lev) == b3 and Floor11.bay_points(b3) == Floor11.BAYS, "fixture: the Leviathan on B3, G12's two bays"):
		return
	var centre := Trips13._two_bay_spot()
	Trips13._send_clear(w, a, b3, lev, pid)
	check_eq((lev.get("uorder", {}) as Dictionary).get("target"), centre, "Cancel Trip: the drive out of the lane parks it across both bays")
	check_eq(Trips13._bay_spot(b3, 0, lev), centre, "a bay spot for it (index 0) is across both bays")
	check_eq(Trips13._bay_spot(b3, 1, lev), centre, "a bay spot for it (index 1) is across both bays")
	check_eq(Trips13._bay_spot(b3, 1, car), Floor11.BAYS[1], "a one-bay vehicle keeps its own bay")


## B-251 (FULL_FLOORS.md: a Leviathan takes two bays side by side): on a floor with G12's two bays and a finished Workshop Wing (three spaces), a
## vehicle placed after a Leviathan parked across both bays (G12 _home: a vehicle with no place yet) takes the service bay, not BAYS[1] inside
## the Leviathan. G13 only: with G13 off, G12 places it at BAYS[1] as before.
func test_b251_a_vehicle_placed_after_a_leviathan_takes_the_service_bay() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _off_lane, 0.0)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var e: Dictionary = s.a
	var lev: Dictionary = s.blocker
	var floor: Dictionary = e.understrike_floors[1]
	(Floor11.floor_of(e, lev).vehicles as Array).erase(lev)
	floor.vehicles = []
	var x := Understrike.park_practice_vehicle(w, e, floor, "a_mb_atlas")
	lev.ufloor = int(floor.id)   # B2 holds the Leviathan (as a trip parks it), then the new vehicle
	lev.ufp = Trips13._two_bay_spot()
	lev.ufacing = 0.0
	if not floor.has("works"):
		floor.works = []
	floor.works.append({"id": w._new_id(), "kind": "wing", "template": "workshop", "origin": Vector2i(6, -4), "size": Vector2i(5, 4), "state": "done"})
	if not check(not x.is_empty() and Floor11.bay_points(floor) == Floor11.BAYS, "fixture: a new vehicle on B2, G12's two bays (%d vehicles, %s, room %s)" % [(floor.vehicles as Array).size(), str(Floor11.bay_points(floor)), str(floor.get("room", {}).keys())]):
		return
	floor.vehicles = [lev, x]
	x.erase("ufp")
	x.erase("uorder")
	w.step()
	var service: Vector2 = Vector2(6, -4) + (Floor11.Works.TEMPLATES.workshop.bay as Vector2)
	check_eq(x.get("ufp"), service, "G13: the vehicle after the Leviathan takes the service bay")
	check_eq(Floor11._home(e, floor, x, 1), Floor11.BAYS[1], "G13 off (G12 _home): BAYS[1], unchanged")


## B-252 (A58 liveness): a carrier held on its drive to the lift (trip.lift13) drives its own way out of a hull (escape13); a vehicle comes to
## rest across that leg, so the step check stands it. It says so with the lift's words (not the portal's: this is not the portal floor), and
## at route_retry it looks again (a new way, or a new wait), never standing on that escape for ever.
func test_b252_a_stood_escape_on_the_lift_drive_looks_again_with_the_lift_words() -> void:
	var w := make_world({"network13": true})
	var r := _lift_drive_stood(w)
	if r.is_empty():
		return
	var s: Dictionary = r.s
	var car: Dictionary = r.car
	var v: Dictionary = r.v
	var other: Dictionary = r.other
	var trip: Dictionary = r.trip
	var dir: Vector2 = ((v.ufp as Vector2) - car.ufp).normalized()
	trip.lift13 = true
	trip.route_retry = w.tick + Trips13.ROUTE_RETRY
	var esc := Trips13._escape_order(trip, other, (car.ufp as Vector2) + dir * 3.0)   # its leg runs into the held vehicle
	car.uorder = esc
	var named := "Waiting: a parked %s%s" % [_name_of(v), LIFT_TAIL]
	var wrong := 0
	var worst := INF
	var looked := -1
	for i in Trips13.ROUTE_RETRY + 5:
		w.step()
		worst = minf(worst, _pose_gap(s.a, car))
		var now: Dictionary = car.get("uorder", {})
		if looked < 0 and not (now.has("escape13") and now.get("target") == esc.target):
			looked = i
		if looked < 0 and now.has("stood13") and String(trip.get("reason", "")) != named:
			wrong += 1
	check(worst >= 0.0, "it never touches the held vehicle (least gap %.3f)" % worst)
	check_eq(wrong, 0, "stood on its escape it says '%s' (%s)" % [named, String(trip.get("reason", ""))])
	check(looked >= 0, "at route_retry it looks again instead of standing on its escape for ever (%s)" % str(car.get("uorder", {})).substr(0, 80))


## B-254 (kills reva32's R1): an overlapped carrier's way out never overlaps a hull deeper than the pose just before it. Here (found by
## RUN/tmp/s2-dbg25/r1probe.gd) the only way out within reach whose start pose is no deeper than now dips deeper on its way: it waits instead.
func test_b254_an_escape_never_overlaps_deeper_than_the_pose_before_it() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, 0.0)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var floor := Floor11.floor_of(s.a, car)
	car.ufp = Vector2(4.0, 3.0)
	car.ufacing = 0.0
	v.ufp = Vector2(6.6, 2.6)
	v.ufacing = 0.2
	v.erase("uorder")
	var now := Trips13._hull_room([car.ufp], [v], car)
	if not check(now < 0.0 and now > -0.5, "fixture: the hulls overlap a little (%.3f)" % now):
		return
	var free := Trips13._escape(floor, car, [v])
	var deeper := 0
	if not free.is_empty():
		var dist := (car.ufp as Vector2).distance_to(free.at)
		var last := INF
		var d := 0.0
		while d <= dist + 0.000001:
			var p: Vector2 = (car.ufp as Vector2) + Vector2.from_angle(float(free.face)) * d
			var gap := Trips13._box_gap(p, float(free.face), Trips13._hull_half(car), v.ufp, float(v.ufacing), Trips13._hull_half(v))
			if gap < 0.0 and (gap < now - 0.000001 or (last < INF and gap < last - 0.000001)):
				deeper += 1
			last = gap
			d += Trips13.ESCAPE_STEP
	check_eq(deeper, 0, "no pose on the way out overlaps deeper than the one before it (%s, now %.3f)" % [str(free), now])


## The poses on the way out `free` (from Trips13._escape) of `car` that overlap `v` deeper than `now` (the turn pose) or than the pose just
## before them, by more than `tol` tiles.
func _escape_dips(car: Dictionary, v: Dictionary, free: Dictionary, now: float, tol: float) -> int:
	var deeper := 0
	var dist := (car.ufp as Vector2).distance_to(free.at)
	var last := INF
	var d := 0.0
	while d <= dist + 0.000001:
		var p: Vector2 = (car.ufp as Vector2) + Vector2.from_angle(float(free.face)) * d
		var gap := Trips13._box_gap(p, float(free.face), Trips13._hull_half(car), v.ufp, float(v.ufacing), Trips13._hull_half(v))
		if gap < 0.0 and (gap < minf(0.0, now) - tol or (last < INF and gap < last - tol)):
			deeper += 1
		last = gap
		d += Trips13.ESCAPE_STEP
	return deeper


## B-254 (kills reva32's R1; RUN/tmp/s2-dbg26/r1probe3.out it=58): an escape that turns first can stand shallower in the hull right after
## its turn (-1.287) than where it stood (-1.471); bound by the start pose only (R1) it then drives on deeper again (-1.385) before it gets
## out. The way out is found and never overlaps deeper than the pose just before it, the turn pose included.
func test_b254_an_escape_never_dips_back_into_the_hull_after_its_turn() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _off_lane, 0.0)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var floor := Floor11.floor_of(s.a, car)
	car.ufp = Vector2(4.106483, 2.083724)
	car.ufacing = -2.780595
	v.ufp = Vector2(2.615537, 1.352485)
	v.ufacing = -2.48992896080017
	v.erase("uorder")
	var now := Trips13._hull_room([car.ufp], [v], car)
	if not check(now < -1.4 and now > -1.55, "fixture: the Leviathan's hull overlaps the carrier's deeply (%.3f)" % now):
		return
	var free := Trips13._escape(floor, car, [v])
	if not check(not free.is_empty(), "a way out is found"):
		return
	check_eq(_escape_dips(car, v, free, now, Trips13.ESCAPE_EPS), 0, "no pose on the way out overlaps deeper than the one before it (%s)" % str(free))


## B-261 (RUN/tmp/s2-dbg26/r1probe3.out NOISE it=2, 23, 38): a way out that slides along a hull at a steady overlap is not deeper. Vector2 is
## 32-bit, so the gap read along such a leg wobbles by rounding; read as "deeper" it left the carrier with no way out at all (Trips13._escape
## {}). Each carrier here, overlapped by another carrier, finds its way out, and it never overlaps deeper than the pose before it.
func test_b261_an_escape_sliding_along_a_hull_at_a_steady_overlap_is_found() -> void:
	var poses := [[Vector2(17.29193, 2.517503), 1.655913, Vector2(16.48588, 3.791852), -1.24685788154602],
		[Vector2(4.686537, 3.406819), -TAU / 16.0, Vector2(4.634018, 2.739128), 1.89066672325134],
		[Vector2(14.18759, 6.833913), 0.969979, Vector2(14.03971, 6.235543), -1.74083006381989]]
	for pose in poses:
		var w := make_world({"network13": true})
		var s := _fixture(w, CARRIER, _off_lane, 0.0)
		if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
			return
		var car: Dictionary = s.carrier
		var v: Dictionary = s.blocker
		car.ufp = pose[0]
		car.ufacing = pose[1]
		v.ufp = pose[2]
		v.ufacing = pose[3]
		v.erase("uorder")
		var now := Trips13._hull_room([car.ufp], [v], car)
		if not check(now < 0.0, "fixture: the hulls overlap (%.3f)" % now):
			continue
		var free := Trips13._escape(Floor11.floor_of(s.a, car), car, [v])
		if check(not free.is_empty(), "a way out is found from %s (now %.4f)" % [str(pose[0]), now]):
			check_eq(_escape_dips(car, v, free, now, Trips13.ESCAPE_EPS), 0, "it never overlaps deeper than the pose before it (%s)" % str(free))


## B-254 (kills reva32's R4): a carrier held on its drive to the lift (trip.lift13, no order) that the player gives an order of their own is no
## longer held: the player's order ends the trip (_tick_to_portal), as on every other stage.
func test_b254_a_player_order_ends_the_hold_on_the_lift_drive() -> void:
	var w := make_world({"network13": true})
	var r := _lift_drive_stood(w)
	if r.is_empty():
		return
	var car: Dictionary = r.car
	var other: Dictionary = r.other
	var trip: Dictionary = r.trip
	trip.lift13 = true
	trip.route_retry = w.tick + 1000
	car.erase("uorder")
	w.step()
	if not check(w.sys_state.network13.trips.has(int(trip.id)) and trip.has("lift13"), "fixture: the carrier is held on its drive to the lift"):
		return
	car.uorder = {"type": "move", "floor_id": int(other.id), "target": Floor11.BAYS[0], "path": [], "phase": "plan"}   # the player's own order
	for i in 3:
		w.step()
	check(not trip.has("lift13"), "the player's order ends the hold")
	check(not w.sys_state.network13.trips.has(int(trip.id)), "and the trip (%s)" % String(trip.get("reason", "")))


# ---------------------------------------------------------------- B-263 (orch carrier.g12move): a carrier with no trip under a plain order
## The hull a step of `car` on floor `floor_id` brought it into, from pose `was`/`face`, measured against where each vehicle stands after that
## same tick (a vehicle that drove into it is G12 movement, not counted): "" when the gap after the step is not below the gap standing would
## have kept, nor below 0.
func _own_step_into(a: Dictionary, car: Dictionary, was: Vector2, face: float, floor_id: int) -> String:
	if int(car.get("ufloor", -1)) != floor_id or car.get("ufp", was) == was:
		return ""
	var ghost := car.duplicate()
	ghost.ufp = was
	ghost.ufacing = face
	for v in Trips13._hulls(Understrike._floor(a, floor_id), car):
		var after := Trips13._hull_room([car.ufp], [v], car)
		var stay := Trips13._hull_room([was], [v], ghost)
		if after < 0.0 and after < minf(stay, 0.0) - 0.0001:
			return "%s gap %.3f (standing %.3f)" % [_name_of(v), after, stay]
	return ""


## dbg27's case: the fit-out moves the carrier off with a plain move order (no trip); after a clear set-down its first step went into the IFV
## (gap -0.068 at t152). Every step it takes on the floor it is moved to keeps clear, and the order is kept to its bay.
func test_b263_a_carrier_moved_off_by_a_fit_out_never_steps_into_a_hull_on_its_way_to_its_bay() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	FullFloor13._move_off(w, a, s.src)
	var dest := int(car.get("uorder", {}).get("floor_id", -1))
	if not check(dest >= 0 and not car.uorder.has("net13_trip"), "fixture: the carrier is moved off by a plain order, no trip"):
		return
	var target: Vector2 = car.uorder.target
	var bad: Array = []
	var stood := 0
	for i in 3000:
		var was: Vector2 = car.get("ufp", Vector2.INF)
		var face := float(car.get("ufacing", 0.0))
		var on := int(car.get("ufloor", -1))
		w.step()
		if on == dest:
			var hit := _own_step_into(a, car, was, face, dest)
			if hit != "":
				bad.append("t%d %s" % [w.tick, hit])
		if String(car.get("uorder", {}).get("wait13", "")) != "":
			stood += 1
		if not car.has("uorder") and not ifv.has("uorder") and int(car.ufloor) == dest and not a.has("understrike_transfer"):
			break
	check_eq(bad, [], "the carrier's own steps never go into a hull")
	check(not car.has("uorder") and car.ufp.distance_to(target) < 0.3, "its order was kept to its bay (at %s, bay %s, stood %d ticks, %s)" % [str(car.ufp),
		str(target), stood, str(car.get("uorder", {}))])


## A player's own move order for a carrier with no trip, onto a spot a parked IFV covers (no way there ends clear): the carrier stands short of it
## with a named reason, its order kept (not dropped, its end spot as given), and drives on by itself once the IFV is moved out of its way.
func test_b263_a_carrier_under_a_player_order_stands_for_a_hull_says_why_and_drives_on() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var floor_id := int(s.src.id)
	ifv.ufp = Vector2(11.0, 6.0)
	ifv.ufacing = 0.0
	ifv.erase("uorder")
	var target := Vector2(11.2, 6.0)   # G12 sets the end spot 1.2 tiles short, (10.0, 6.0): the carrier's hull there reaches into the IFV at (11, 6)
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(car.id)], "order": "move",
		"floor_id": floor_id, "target_x": target.x, "target_y": target.y})
	var bad: Array = []
	var least := INF
	var given: Variant = null   # the order as G12 keeps it (its group offset included)
	for i in 400:
		var was: Vector2 = car.ufp
		var face := float(car.get("ufacing", 0.0))
		w.step()
		var hit := _own_step_into(a, car, was, face, floor_id)
		if hit != "":
			bad.append("t%d %s" % [w.tick, hit])
		least = minf(least, Trips13._hull_room([car.ufp], [ifv], car))
		if i == 0:
			given = car.get("uorder", {}).get("target")
	if not check(given != null and Trips13._hull_room([given], [ifv], car) < 0.0, "fixture: the IFV covers the end spot the player gave (%s)" % str(given)):
		return
	check_eq(bad, [], "the carrier's own steps never go into the IFV")
	check(least >= 0.0, "its hull never touches the IFV (least gap %.3f)" % least)
	var order: Dictionary = car.get("uorder", {})
	if not check(String(order.get("type", "")) == "move" and given != null and order.get("target") == given and not order.has("net13_trip"),
			"the player's order is kept as given (%s)" % str(order)):
		return
	check(car.ufp.x > ifv.ufp.x, "it stands short of the IFV (carrier %s)" % str(car.ufp))
	check_eq(String(order.get("wait13", "")), "Waiting: a parked %s blocks its way." % _name_of(ifv), "it says why it stands, naming the vehicle")
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(ifv.id)], "order": "move",
		"floor_id": floor_id, "target_x": 11.0, "target_y": 2.6})
	for i in 1500:
		w.step()
		if not car.has("uorder"):
			break
	check(not car.has("uorder") and given != null and car.ufp.distance_to(given) < 0.3, "it drove on by itself to where the player sent it (%s, sent to %s)" % [str(car.ufp), str(given)])


## B-263 (s2-dbg29, need b263.b235): a player's own move order for a carrier with no trip, straight through a parked IFV with room round it: the
## carrier never steps into the IFV, goes round it to the end spot it was sent to (order type and end spot kept the whole way), and the IFV is
## never moved.
func test_b263_a_carrier_under_a_player_order_goes_round_a_parked_hull_to_its_end_spot() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var floor_id := int(s.src.id)
	ifv.ufp = Vector2(11.0, 6.0)
	ifv.ufacing = 0.0
	ifv.erase("uorder")
	var ifv_at: Vector2 = ifv.ufp
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(car.id)], "order": "move",
		"floor_id": floor_id, "target_x": 6.5, "target_y": 6.0})
	w.step()
	var given: Variant = car.get("uorder", {}).get("target")
	var bad: Array = []
	var changed: Array = []
	var least := INF
	for i in 1500:
		if not car.has("uorder"):
			break
		var order: Dictionary = car.uorder
		if String(order.get("type", "")) != "move" or order.get("target") != given or order.has("net13_trip"):
			changed.append("t%d %s" % [w.tick, str(order)])
		var was: Vector2 = car.ufp
		var face := float(car.get("ufacing", 0.0))
		w.step()
		var hit := _own_step_into(a, car, was, face, floor_id)
		if hit != "":
			bad.append("t%d %s" % [w.tick, hit])
		least = minf(least, Trips13._hull_room([car.ufp], [ifv], car))
	check(given != null, "fixture: the carrier took the player's order")
	check_eq(bad, [], "the carrier's own steps never go into the IFV")
	check(least >= 0.0, "its hull never touches the IFV (least gap %.3f)" % least)
	check_eq(changed.slice(0, 2), [], "its order keeps its type and end spot the whole way")
	check(not car.has("uorder") and given != null and car.ufp.distance_to(given) < 0.3, "it got round to where the player sent it (%s, sent to %s)" % [str(car.ufp), str(given)])
	check_eq(ifv.ufp, ifv_at, "the IFV was never moved")


# ---------------------------------------------------------------- s2-dbg30: B-269, B-270, B-271, B-272 (reva34 S2-fix18 code review)
## B-269 (orch B-262 ruling (1); reva34 probe test_p1): the IFV made an Atlas (one bay, its hull at bay 1 covers the lift landing) is moved off
## first and skips bay 1 for bay 2; the carrier moved off in the same pass never gets bay 2 too, and is not left standing for the Atlas.
func test_b269_two_vehicles_moved_off_in_one_pass_never_share_a_bay_when_the_first_skips_a_landing_bay() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var w: SimWorld = s.w
	var car: Dictionary = s.car
	var atlas: Dictionary = s.ifv
	atlas.def = "a_mb_atlas"
	FullFloor13._move_off(w, s.a, s.src)
	var oa: Dictionary = atlas.get("uorder", {})
	var oc: Dictionary = car.get("uorder", {})
	if not check(oa.get("target") is Vector2 and oc.get("target") is Vector2, "fixture: both are moved off (%s / %s)" % [str(oa), str(oc)]):
		return
	var same := int(oa.floor_id) == int(oc.floor_id) and (oa.target as Vector2).is_equal_approx(oc.target)
	check(not same, "never the same bay (Atlas %d %s, carrier %d %s)" % [int(oa.floor_id), str(oa.target), int(oc.floor_id), str(oc.target)])
	for i in 1500:
		w.step()
	check_eq(String(car.get("uorder", {}).get("wait13", "")), "", "the carrier is not left standing for the Atlas")


## B-269: a long vehicle already sent to bay 2 of a G12 floor (bay 1 would cover the lift landing) holds bay 2: a second one never gets it.
func test_b269_a_second_long_vehicle_never_gets_the_bay_the_first_was_sent_to() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture: a carrier and an IFV"):
		return
	var a: Dictionary = s.a
	var dest := {}
	for f in a.understrike_floors:
		if dest.is_empty() and f != s.src and FullFloor13._free_bays(a, f) >= 2 and not f.get("room", {}).has("full13") \
				and (f.get("vehicles", []) as Array).is_empty() and (f.get("works", []) as Array).is_empty():
			dest = f
	if not check(not dest.is_empty(), "fixture: an empty G12 floor"):
		return
	var first: Dictionary = s.ifv
	first.def = "a_mb_atlas"
	first.uorder = {"type": "move", "floor_id": int(dest.id), "target": Floor11.BAYS[1], "path": [], "phase": "plan"}
	var second: Dictionary = first.duplicate(true)
	second.erase("uorder")
	check(not FullFloor13._move_spot(a, dest, second).is_equal_approx(Floor11.BAYS[1]), "the second Atlas does not get bay 2 (%s)" % str(FullFloor13._move_spot(a, dest, second)))


## B-270 (reva34 probe test_p2): one "not deeper" rule. For the three B-261 poses, every tick's step along the escape _escape found, checked
## as Floor11's movement checks it (Trips13._step_blocker), is accepted.
func test_b270_no_step_of_a_found_escape_is_refused_by_the_step_check() -> void:
	var poses := [[Vector2(17.29193, 2.517503), 1.655913, Vector2(16.48588, 3.791852), -1.24685788154602],
		[Vector2(4.686537, 3.406819), -TAU / 16.0, Vector2(4.634018, 2.739128), 1.89066672325134],
		[Vector2(14.18759, 6.833913), 0.969979, Vector2(14.03971, 6.235543), -1.74083006381989]]
	for pose in poses:
		var w := make_world({"network13": true})
		var s := _fixture(w, CARRIER, _off_lane, 0.0)
		if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
			return
		var car: Dictionary = s.carrier
		var v: Dictionary = s.blocker
		car.ufp = pose[0]
		car.ufacing = pose[1]
		v.ufp = pose[2]
		v.ufacing = pose[3]
		v.erase("uorder")
		var free := Trips13._escape(Floor11.floor_of(s.a, car), car, [v])
		if not check(not free.is_empty(), "fixture: a way out from %s" % str(pose[0])):
			continue
		var step := float(Trips13._def(car).get("speed", 2.0)) * SimWorld.DT
		var at: Vector2 = free.at
		var p: Vector2 = car.ufp
		var refused: Array = []
		var n := 0
		while p.distance_to(at) > 0.0001 and n < 400:
			var ghost := car.duplicate()
			ghost.ufp = p
			ghost.ufacing = float(free.face) if n > 0 else float(pose[1])
			if not Trips13._step_blocker([v], ghost, {"path": [at]}, step).is_empty():
				refused.append(n)
			p = p + (at - p).limit_length(step)
			n += 1
		check_eq(refused, [], "no step out from %s is refused (%d steps)" % [str(pose[0]), n])


## B-270 (A58 liveness): driven through w.step(), each carrier of the three B-261 poses, overlapped by a parked carrier when its trip starts,
## drives out without ever standing while it overlaps, never deeper than it started, and gets clear.
func test_b270_an_overlapped_carrier_drives_its_way_out_without_standing() -> void:
	var poses := [[Vector2(17.29193, 2.517503), 1.655913, Vector2(16.48588, 3.791852), -1.24685788154602],
		[Vector2(4.686537, 3.406819), -TAU / 16.0, Vector2(4.634018, 2.739128), 1.89066672325134],
		[Vector2(14.18759, 6.833913), 0.969979, Vector2(14.03971, 6.235543), -1.74083006381989]]
	for pose in poses:
		var w := make_world({"network13": true})
		var s := _fixture(w, CARRIER, _off_lane, 0.0)
		if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
			return
		var car: Dictionary = s.carrier
		var v: Dictionary = s.blocker
		car.ufp = pose[0]
		car.ufacing = pose[1]
		v.ufp = pose[2]
		v.ufacing = pose[3]
		v.erase("uorder")
		var start := Trips13._hull_room([car.ufp], [v], car)
		if not check(start < 0.0 and _start(w, s), "fixture: overlapped (%.4f) and the trip starts" % start):
			continue
		var least := start
		var stood := 0
		var clear := -1
		for i in 600:
			w.step()
			if Floor11.floor_of(s.a, car) != Floor11.floor_of(s.a, v) or not car.has("ufp"):
				break
			var gap := Trips13._hull_room([car.ufp], [v], car)
			least = minf(least, gap)
			if gap < 0.0 and bool(car.get("uorder", {}).get("stood13", false)):
				stood += 1
			if gap >= 0.0:
				clear = w.tick
				break
		check(clear >= 0, "from %s it gets clear of the hull (least %.5f)" % [str(pose[0]), least])
		check_eq(stood, 0, "from %s it never stands while it overlaps" % str(pose[0]))
		check(least >= start - Trips13.OVERLAP_EPS, "from %s never deeper than it started (%.6f, start %.6f)" % [str(pose[0]), least, start])


## B-271 (orch ruling, reva34 probe test_p3): the player moves the carrier (no trip) to a floor whose lift landing a parked IFV covers. {} when
## it is not held in the cabin, else _b262's set with dest (that floor) and other (a third floor with a free bay).
func _b271() -> Dictionary:
	var s := _b262()
	if s.is_empty():
		return {}
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	(s.src.vehicles as Array).erase(ifv)
	var dest := {}
	var other := {}
	for f in a.understrike_floors:
		if f == s.src:
			continue
		if dest.is_empty() and FullFloor13._free_bays(a, f) >= 2 and not f.get("room", {}).has("full13"):
			dest = f
		elif other.is_empty() and FullFloor13._free_bays(a, f) >= 2:
			other = f
	if dest.is_empty() or other.is_empty():
		return {}
	if not dest.has("vehicles"):
		dest.vehicles = []
	dest.vehicles.append(ifv)
	ifv.ufloor = int(dest.id)
	ifv.ufp = Vector2(6.0, 3.25)
	ifv.ufacing = 0.0
	ifv.erase("uorder")
	_player_order(w, a, car, "move", dest, Floor11.BAYS[1])
	for i in 400:
		w.step()
		var t: Dictionary = a.get("understrike_transfer", {})
		if not t.is_empty() and int(t.ticks) == 0 and (t.unit_ids as Array).has(int(car.id)):
			return s.merged({"dest": dest, "other": other})
	return {}


const CABIN_MARK := " waits in the lift: a parked "   # B-271: the words of a lift user queued behind a held carrier (Trips13.WAIT_CABIN_MARK)


func _in_cabin(a: Dictionary, car: Dictionary) -> bool:
	return (a.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(car.id))


## B-271: held with no trip, it says why on its order (the trip lift wait's words) and keeps trying each tick; a lift user queued behind it says
## why too; once the IFV is gone it steps off, and both stop saying it.
func test_b271_a_carrier_held_in_the_cabin_with_no_trip_says_why_and_steps_off_once_the_landing_clears() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture: the carrier is held in the cabin"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	check(Network13.trip_of(w, int(car.id)).is_empty(), "fixture: it has no trip")
	var why := String(car.get("uorder", {}).get("wait13", ""))
	check(why.begins_with("Waiting: a parked ") and why.ends_with(Trips13.WAIT_LIFT_TAIL), "it says why on its order (%s)" % why)
	var x := Understrike.park_practice_vehicle(w, a, s.other, "ifv")
	if not check(not x.is_empty(), "fixture: a second IFV on the third floor"):
		return
	w.step()
	_player_order(w, a, x, "move", s.src, Floor11.BAYS[0])
	for i in 200:
		w.step()
	if not check(Floor11.waiting_for_lift(a, int(x.id)) and _in_cabin(a, car), "fixture: the second IFV waits for the lift behind the held carrier"):
		return
	check(String(x.get("uorder", {}).get("wait13", "")).contains(CABIN_MARK), "the queued IFV says why (%s)" % str(x.get("uorder", {}).get("wait13", "")))
	check(String(car.get("uorder", {}).get("wait13", "")) == why, "the carrier still says why")
	(s.dest.vehicles as Array).erase(ifv)   # the IFV goes: the landing is clear
	s.src.vehicles.append(ifv)
	ifv.ufloor = int(s.src.id)
	ifv.ufp = Vector2(14.5, 6.0)
	var off := -1
	for i in 120:
		w.step()
		if off < 0 and Floor11.floor_of(a, car) == s.dest:
			off = w.tick
	check(off >= 0 and not _in_cabin(a, car), "it steps off once the landing is clear")
	check(not String(car.get("uorder", {}).get("wait13", "")).ends_with(Trips13.WAIT_LIFT_TAIL), "and no longer says it waits for the landing")
	check(not String(x.get("uorder", {}).get("wait13", "")).contains(CABIN_MARK), "nor does the queued IFV")


## B-271 / B-278 (orch ruling): held with no trip, a new player order to another floor is obeyed: the cabin takes it there (it never leaves
## the cabin where it boarded) and it steps off there clear of every hull.
func test_b271_a_carrier_held_in_the_cabin_obeys_a_new_order_to_another_floor() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture: the carrier is held in the cabin"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	_player_order(w, a, car, "move", s.other, Floor11.BAYS[0])
	w.step()
	check(_in_cabin(a, car), "it stays in the cabin")
	check_eq(int(a.get("understrike_transfer", {}).get("to", -1)), int(s.other.id), "the cabin is bound for the new floor")
	check_eq(int(car.get("uorder", {}).get("floor_id", -1)), int(s.other.id), "its new order is kept")
	var got := -1
	var off_elsewhere := 0
	var gap := INF
	for i in 900:
		var was := _in_cabin(a, car)
		w.step()
		if was and not _in_cabin(a, car):
			gap = Trips13._hull_room([car.ufp], Trips13._hulls(Floor11.floor_of(a, car), car), car)
			if Floor11.floor_of(a, car) != s.other:
				off_elsewhere += 1
		if got < 0 and Floor11.floor_of(a, car) == s.other and not _in_cabin(a, car):
			got = w.tick
			break
	check(got >= 0, "it gets to the other floor (%s)" % str(car.get("uorder", {})))
	check_eq(off_elsewhere, 0, "it never leaves the cabin on another floor")
	check(gap >= 0.0, "it steps off clear of every hull (gap %.4f)" % gap)
	check(Floor11.floor_of(a, s.ifv) == s.dest and s.ifv.ufp == Vector2(6.0, 3.25), "the IFV was never moved")


## B-272 (reva34 f4): a trip started by a command (applied before Floor11's own tick places anything) places a vehicle with no place yet the
## G13 way (B-251): after a Leviathan across both G12 bays, the Workshop Wing's service bay, not BAYS[1] inside the Leviathan.
func test_b272_a_trip_start_places_a_vehicle_with_no_place_yet_on_g13_bays() -> void:
	var w := make_world({"network13": true})
	var s := _fixture(w, LEVIATHAN, _off_lane, 0.0)
	if not check(not s.has("error"), "fixture %s" % s.get("error", "")):
		return
	var e: Dictionary = s.a
	var lev: Dictionary = s.blocker
	var floor: Dictionary = e.understrike_floors[1]
	(Floor11.floor_of(e, lev).vehicles as Array).erase(lev)
	floor.vehicles = []
	var x := Understrike.park_practice_vehicle(w, e, floor, "a_mb_atlas")
	lev.ufloor = int(floor.id)
	lev.ufp = Trips13._two_bay_spot()
	lev.ufacing = 0.0
	if not floor.has("works"):
		floor.works = []
	floor.works.append({"id": w._new_id(), "kind": "wing", "template": "workshop", "origin": Vector2i(6, -4), "size": Vector2i(5, 4), "state": "done"})
	if not check(not x.is_empty(), "fixture: a new vehicle on B2"):
		return
	floor.vehicles = [lev, x]
	x.erase("ufp")
	x.erase("uorder")
	w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(s.carrier.id), "to_bunker": int(s.b.id)})
	w.step()
	if not check(Network13.trip_of(w, int(s.carrier.id)).size() > 0, "fixture: the send command started a trip"):
		return
	check_eq(x.get("ufp"), Vector2(6, -4) + (Floor11.Works.TEMPLATES.workshop.bay as Vector2), "the trip start placed it on the service bay")


## B-255 (A58.moving, kills reva34's M8): the step check is per hull. A carrier that overlaps one hull (A, -0.3) may not step into another
## (B, clear at its pose) by less than that overlap: the step is refused for B, not let through on A's depth.
func test_b255_an_overlap_with_one_hull_never_lets_the_carrier_step_into_another() -> void:
	var car := {"id": 9001, "def": CARRIER, "ufp": Vector2(10.0, 5.0), "ufacing": 0.0}
	var h := Trips13._hull_half(car)
	var a := {"id": 9002, "def": CARRIER, "ufp": Vector2(10.0, 5.0 - 2.0 * h.y + 0.3), "ufacing": 0.0}
	var b := {"id": 9003, "def": CARRIER, "ufp": Vector2(10.0 + 2.0 * h.x + 0.05, 5.0), "ufacing": 0.0}
	var on_a := Trips13._hull_room([car.ufp], [a], car)
	var on_b := Trips13._hull_room([car.ufp], [b], car)
	if not check(on_a < -0.2 and on_b > 0.0, "fixture: it overlaps A (%.3f) and is clear of B (%.3f)" % [on_a, on_b]):
		return
	var hit := Trips13._step_blocker([a, b], car, {"path": [Vector2(11.0, 5.0)]}, 0.1)
	check_eq(int(hit.get("id", -1)), 9003, "the step into B is refused, whatever its overlap with A")


# ---------------------------------------------------------------- s2-fx97: B-273 articles, B-277 no-order carrier held in the cabin
const SaveSystem = preload("res://sim/save_system.gd")
const AN_TABLE := {"IFV": "an", "APC": "an", "MB-10 Leviathan": "an", "MB-04 Delver": "an", "AT Gunner": "an", "EW Truck": "an", "SAM Site": "an", "Officer": "an", "Armored Carrier": "an",
	"Anvil": "an", "Orca": "an", "UGV": "a", "Dray Freight Carrier": "a", "Needle": "a", "Juggernaut": "a", "Unicorn": "a", "Humvee": "a", "Hound": "a", "Hour Glass": "an", "vehicle": "a", "TOW Launcher": "a", "Ugly": "an", "Umbra": "an"}


## The article a name takes, by its sound; spelled out here from the unit data (an MB, an IFV: letters said with a vowel sound; every other name by its first letter).
func _art(name: String) -> String:
	if AN_TABLE.has(name):
		return String(AN_TABLE[name])
	return "an" if name.substr(0, 1) in "AEIOU" or name.begins_with("MB") else "a"


## B-273 (revc20 S2-play-review-8 f1): "Waiting: a IFV is passing." One helper gives the article of every reason that names a vehicle: an IFV, an MB-10,
## an EW Truck, a UGV, a Dray; the passing sentence of every vehicle with a lift class (and the explicit names above) reads right.
func test_b273_a_vehicle_name_takes_the_article_its_sound_wants() -> void:
	for name in AN_TABLE:
		check_eq(Trips13.article(String(name)), String(AN_TABLE[name]), "'%s' takes '%s'" % [name, AN_TABLE[name]])
		check_eq(Trips13.with_article(String(name)), "%s %s" % [AN_TABLE[name], name], "with_article('%s')" % name)
		check_eq(Trips13.passing_words(String(name)), "Waiting: %s %s is passing." % [AN_TABLE[name], name], "the passing words for '%s'" % name)
	var seen := 0
	for id in Content.table("units"):
		var d: Dictionary = Content.unit(String(id))
		if d.has("understrike_lift_class") and String(d.get("name", "")) != "":
			seen += 1
			var name := String(d.name)
			check_eq(Trips13.article(name), _art(name), "lift-class vehicle '%s' (%s)" % [name, id])
			check_eq(Trips13.passing_words(name), "Waiting: %s %s is passing." % [_art(name), name], "its passing sentence")
	check(seen >= 7, "the unit data has the lift-class vehicles (%d)" % seen)


## The B-258 fixture, held: the carrier (no trip, no order) rides to a floor whose lift landing a parked Atlas covers, and stays in the cabin.
func _b277() -> Dictionary:
	var w := make_world({"network13": true})
	var s := _fixture(w, "a_mb_atlas", _off_lane, 0.0)
	if s.has("error"):
		return {}
	var car: Dictionary = s.carrier
	var v: Dictionary = s.blocker
	var hall := Floor11.floor_of(s.a, car)
	var dest: Dictionary = s.a.understrike_floors[1]
	(hall.vehicles as Array).erase(v)
	dest.vehicles.append(v)
	v.ufloor = int(dest.id)
	v.ufp = Floor11._landing(car, "lift")
	v.ufacing = 0.0
	v.erase("uorder")
	car.erase("uorder")   # its trip was cancelled while it rode: no trip, no order
	s.a.understrike_transfer = {"unit_ids": [int(car.id)], "from": int(hall.id), "to": int(dest.id), "ticks": 2, "total": 2}
	for i in 12:
		w.step()
	return s.merged({"w": w, "hall": hall, "dest": dest, "atlas": v})


## B-277 (orch ruling carrier.cabin_noorder): held with no order, the carrier says why on the unit; it is saved with the unit; it goes when it steps off.
func test_b277_a_carrier_held_in_the_cabin_with_no_order_keeps_its_reason_on_the_unit_and_loses_it_on_stepping_off() -> void:
	var s := _b277()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var car: Dictionary = s.carrier
	check(_in_cabin(s.a, car) and not car.has("uorder"), "fixture: held in the cabin with no order")
	var why := String(car.get(Trips13.CABIN_WHY, ""))
	check(why.begins_with("Waiting: a parked ") and why.contains("Atlas") and why.ends_with(Trips13.WAIT_LIFT_TAIL), "it says why on the unit (%s)" % why)
	var bytes := SaveSystem.encode_dict(w.to_dict())   # saved with the unit: the loaded copy has it and hashes the same. B-283: in memory, never a
	var dec := SaveSystem.decode_bytes(bytes)          # file in user:// (the owner's real save folder)
	check(bool(dec.ok), "save (%s)" % String(dec.get("reason", "")))
	var loaded: SimWorld = SimWorld.from_dict(dec.dict) if bool(dec.ok) else null
	if check(loaded != null, "the save loads"):
		var copy := Floor11.find_unit(loaded.entities[int(s.a.id)], int(car.id))
		check_eq(String(copy.get(Trips13.CABIN_WHY, "")), why, "the loaded unit has the reason")
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash after the load")
		loaded.run_ticks(5)
		check_eq(String(Floor11.find_unit(loaded.entities[int(s.a.id)], int(car.id)).get(Trips13.CABIN_WHY, "")), why, "and the loaded match keeps it while held")
	(s.dest.vehicles as Array).erase(s.atlas)   # the landing is clear
	for i in 20:
		w.step()
	check(not _in_cabin(s.a, car) and Floor11.floor_of(s.a, car) == s.dest, "it steps off")
	check(not car.has(Trips13.CABIN_WHY), "and the reason is gone from the unit")


## B-277: a new order to another floor, given to the held no-order carrier, is obeyed and the reason leaves with it.
func test_b277_a_new_order_takes_the_reason_off_a_held_carrier_with_no_order() -> void:
	var s := _b277()
	if not check(not s.is_empty(), "fixture"):
		return
	var car: Dictionary = s.carrier
	check(car.has(Trips13.CABIN_WHY), "fixture: it carries the reason")
	_player_order(s.w, s.a, car, "move", s.hall, Floor11.BAYS[0])
	s.w.step()
	check(_in_cabin(s.a, car) and int(s.a.understrike_transfer.to) == int(s.hall.id), "B-278: the cabin takes it to the new floor")
	check(not car.has(Trips13.CABIN_WHY), "and the reason is gone")


## B-278 (reva35 probe q2): a held carrier re-ordered to another floor while an IFV waits at its source floor's lift point is never set down
## on that IFV (it was put back where it boarded, gap -1.47): the cabin takes it to the new floor and it steps off there clear.
func test_b278_a_held_carrier_re_ordered_is_never_set_down_on_a_vehicle_waiting_for_the_lift() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var y := Understrike.park_practice_vehicle(w, a, s.src, "ifv")
	if not check(not y.is_empty(), "fixture: an IFV on the floor the carrier boarded on"):
		return
	w.step()
	_player_order(w, a, y, "move", s.other, Floor11.BAYS[0])
	var queued := false
	for i in 400:
		w.step()
		if Floor11.waiting_for_lift(a, int(y.id)):
			queued = true
			break
	if not check(queued and _in_cabin(a, car), "fixture: the IFV waits for the lift behind the held carrier"):
		return
	_player_order(w, a, car, "move", s.other, Floor11.BAYS[1])
	var least := INF
	var got := -1
	for i in 1500:
		w.step()
		if not _in_cabin(a, car):
			least = minf(least, Trips13._hull_room([car.ufp], Trips13._hulls(Floor11.floor_of(a, car), car), car))
			if got < 0:
				got = w.tick
				check(Floor11.floor_of(a, car) == s.other, "it first stands outside the cabin on the new floor (floor %d)" % int(Floor11.floor_of(a, car).get("id", -1)))
		if got >= 0 and not car.has("uorder"):
			break
	check(got >= 0, "it steps off")
	check(least >= -1e-6, "never on a hull from stepping off to its spot (least gap %.4f)" % least)


## B-278 (orch ruling): re-ordered back to its source floor, the cabin takes it there; with a parked IFV on that lift landing it waits in the
## cabin with the named reason (never set down on it, never driving), and steps off once the landing is clear.
func test_b278_a_held_carrier_sent_back_to_its_source_floor_rides_back_and_lands_only_when_clear() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var y := Understrike.park_practice_vehicle(w, a, s.src, "ifv")
	if not check(not y.is_empty(), "fixture: an IFV on the source floor"):
		return
	y.ufp = Vector2(6.0, 3.25)   # on the source floor's lift landing
	y.ufacing = 0.0
	y.erase("uorder")
	var at0: Vector2 = car.ufp
	_player_order(w, a, car, "move", s.src, Floor11.BAYS[1])
	for i in 400:
		w.step()
	var t: Dictionary = a.get("understrike_transfer", {})
	check(_in_cabin(a, car) and int(t.get("to", -1)) == int(s.src.id) and int(t.get("ticks", 1)) == 0, "it waits in the cabin at its source floor (%s)" % str(t))
	check(car.ufp == at0 and Floor11.waiting_for_lift(a, int(car.id)) == false, "it never drove nor queued while in the cabin")
	var why := String(car.get("uorder", {}).get("wait13", ""))
	check(why.begins_with("Waiting: a parked ") and why.ends_with(Trips13.WAIT_LIFT_TAIL), "it says why (%s)" % why)
	(s.src.vehicles as Array).erase(y)   # the landing clears
	var gap := INF
	for i in 120:
		var was := _in_cabin(a, car)
		w.step()
		if was and not _in_cabin(a, car):
			gap = Trips13._hull_room([car.ufp], Trips13._hulls(Floor11.floor_of(a, car), car), car)
	check(not _in_cabin(a, car) and Floor11.floor_of(a, car) == s.src, "it steps off on its source floor")
	check(gap >= 0.0, "clear of every hull (gap %.4f)" % gap)


## B-278 design check (s2-dbg32): two carriers re-ordered in the cabin to each other's floor, both landings covered, never send the cabin to
## and fro for ever (each re-send found the other held and sent it back): the cabin stays while a rider bound here waits, every rider says
## why, and once that landing clears the cabin takes the other one on, once.
func test_b278_two_held_carriers_re_ordered_to_each_others_floor_never_send_the_cabin_to_and_fro() -> void:
	for hold in [true, false]:   # s2-dbg53 (orch s2.jam_expectations): on Hold the two in the way stay for good, as ever; idle ones step aside by s2.jam_rule
		_b278_two(hold)


func _b278_two(hold: bool) -> void:
	var tag := "on Hold" if hold else "idle"
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var car2 := Understrike.park_practice_vehicle(w, a, s.src, String(car.def))
	var y := Understrike.park_practice_vehicle(w, a, s.other, "ifv")
	if not check(not car2.is_empty() and not y.is_empty(), "fixture: a second carrier and an IFV"):
		return
	car2.erase("uorder")
	(a.understrike_transfer.unit_ids as Array).append(int(car2.id))   # the second carrier rides in the same cabin
	y.ufp = Vector2(6.0, 3.25)   # on the other floor's lift landing
	y.ufacing = 0.0
	y.erase("uorder")
	_player_order(w, a, car, "move", s.other, Floor11.BAYS[1])
	_player_order(w, a, car2, "move", s.dest, Floor11.BAYS[0])
	if hold:
		_player_order(w, a, s.ifv, "hold", s.dest)
		_player_order(w, a, y, "hold", s.other)
	var to := int(a.understrike_transfer.to)
	var moves := 0
	var silent := 0
	for i in 1500:
		w.step()
		var t: Dictionary = a.get("understrike_transfer", {})
		if int(t.get("to", to)) != to:
			moves += 1
			to = int(t.get("to", to))
		if i > 2 and int(t.get("ticks", 1)) == 0:
			for u in [car, car2]:
				if _in_cabin(a, u) and String(u.get("uorder", {}).get("wait13", "")) == "":
					silent += 1
	check(moves <= 1, "%s: the cabin is not sent to and fro (%d re-sends in 1500 ticks)" % [tag, moves])
	check_eq(silent, 0, "%s: every carrier held in the cabin says why on every tick" % tag)
	if not hold:
		for i in 900:
			w.step()
		check(not _in_cabin(a, car) and Floor11.floor_of(a, car) == s.other and not _in_cabin(a, car2) and Floor11.floor_of(a, car2) == s.dest,
			"idle: the ones in the way stepped aside, both carriers got off on their floors")
		return
	check(_in_cabin(a, car) and _in_cabin(a, car2), "both still wait in the cabin")
	(s.dest.vehicles as Array).erase(s.ifv)   # the second carrier's landing clears
	moves = 0
	for i in 1500:
		w.step()
		var t: Dictionary = a.get("understrike_transfer", {})
		if int(t.get("to", to)) != to:
			moves += 1
			to = int(t.get("to", to))
	check(not _in_cabin(a, car2) and Floor11.floor_of(a, car2) == s.dest, "the second carrier steps off on its floor")
	check(_in_cabin(a, car) and to == int(s.other.id) and moves == 1, "the cabin then takes the first on to its floor, once (%d)" % moves)
	var why := String(car.get("uorder", {}).get("wait13", ""))
	check(why.begins_with("Waiting: a parked ") and why.ends_with(Trips13.WAIT_LIFT_TAIL), "where it waits with the named reason (%s)" % why)


## B-279 (reva35 probe q3): a held carrier re-ordered to a new spot on the floor it waits for neither drives on the floor it left nor joins the
## lift queue while in the cabin (it queued 200 ticks of 200); once the landing clears it steps off and carries out that order.
func test_b279_a_held_carrier_re_ordered_on_the_floor_it_waits_for_stays_in_the_cabin_and_then_obeys() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var at0: Vector2 = car.ufp
	_player_order(w, a, car, "move", s.dest, Floor11.BAYS[0])
	var moved := 0
	var queued := 0
	for i in 200:
		w.step()
		if _in_cabin(a, car) and car.ufp != at0:
			moved += 1
		if _in_cabin(a, car) and Floor11.waiting_for_lift(a, int(car.id)):
			queued += 1
	check(_in_cabin(a, car), "it waits in the cabin")
	check_eq(moved, 0, "ticks it moved while in the cabin")
	check_eq(queued, 0, "ticks it was queued for the lift while in the cabin")
	check_eq(String(car.get("uorder", {}).get("phase", "")), "lift", "its order stays in the lift phase while it is in the cabin (the card: Waiting for the lift)")
	(s.dest.vehicles as Array).erase(s.ifv)   # the landing clears
	s.src.vehicles.append(s.ifv)
	s.ifv.ufloor = int(s.src.id)
	s.ifv.ufp = Vector2(14.5, 6.0)
	for i in 900:
		w.step()
		if not car.has("uorder"):
			break
	check(Floor11.floor_of(a, car) == s.dest and not _in_cabin(a, car) and not Floor11.waiting_for_lift(a, int(car.id)), "it ends on its floor, out of the lift")
	check(not car.has("uorder") and car.ufp.distance_to(Floor11.BAYS[0]) < 1.5, "it carried out the new order (at %s)" % str(car.ufp))


## Mutant MD (S2-fix20 review): a unit in the lift cabin whose order is still in the plan phase (an order set by anything that does not
## know about the cabin) is never ticked as a floor unit: it plans no path and takes no step while it is in the cabin.
func test_md_a_cabin_rider_with_a_plan_phase_order_is_never_ticked_as_a_floor_unit() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	check(not Floor11.floor_of(a, car).is_empty(), "the rider has a floor (so the floor tick would reach it)")
	var at0: Vector2 = car.ufp
	car.uorder = {"type": "move", "floor_id": int(s.dest.id), "target": Floor11.BAYS[0], "path": [], "phase": "plan"}
	var moved := 0
	for i in 60:
		Floor11._tick_unit(w, a, car)
		if car.ufp != at0:
			moved += 1
	check(_in_cabin(a, car), "it is still in the cabin")
	check_eq(moved, 0, "ticks it moved while in the cabin")
	check_eq(String(car.uorder.get("phase", "")), "plan", "its order was not planned or followed while it is in the cabin")
	check((car.uorder.get("path", []) as Array).is_empty(), "no floor path was planned for it")


## B-280 (reva35 probe q1): a vehicle moved off earlier, now on its new floor driving to its bay, keeps that bay from a later move-off.
func test_b280_a_later_move_off_never_gives_the_bay_a_vehicle_on_that_floor_drives_to() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var atlas: Dictionary = s.ifv
	atlas.def = "a_mb_atlas"
	var car: Dictionary = s.car
	(s.src.vehicles as Array).erase(car)
	FullFloor13._move_off(w, a, s.src)
	s.src.vehicles.append(car)
	var oa: Dictionary = atlas.get("uorder", {})
	if not check(oa.get("target") is Vector2, "fixture: the Atlas is moved off (%s)" % str(oa)):
		return
	var dest := Understrike._floor(a, int(oa.floor_id))
	(s.src.vehicles as Array).erase(atlas)   # it rode the lift and stepped off: on its new floor, still under its order
	if not dest.has("vehicles"):
		dest.vehicles = []
	dest.vehicles.append(atlas)
	atlas.ufloor = int(dest.id)
	atlas.ufp = Floor11._landing(atlas, "lift")
	atlas.uorder.phase = "plan"
	var spot := FullFloor13._move_spot(a, dest, car)
	check(not spot.is_equal_approx(oa.target), "the carrier's spot %s is not the Atlas's bay %s" % [str(spot), str(oa.target)])
	var ghost: Dictionary = atlas.duplicate()   # the Atlas parked where it drives: the carrier there must keep clear of its hull (no shared bay)
	ghost.ufp = oa.target
	ghost.erase("ufacing")
	var cpark: Dictionary = car.duplicate()   # and the carrier as it would park there
	cpark.ufacing = Trips13.PARKED_FACING
	check(spot == Vector2.INF or Trips13._hull_room([spot], [ghost], cpark) >= 0.0, "the carrier's spot %s keeps off the Atlas's bays at %s" % [str(spot), str(oa.target)])
	var mine := _bays_at(dest, oa.target, FullFloor13._size(atlas))
	check(spot == Vector2.INF or _bays_at(dest, spot, FullFloor13._size(car)).all(func(b): return not mine.has(b)), "and is on none of its bays %s (spot %s)" % [str(mine), str(spot)])
	FullFloor13._move_off(w, a, s.src)
	var oc: Dictionary = car.get("uorder", {})
	check(not (int(oc.get("floor_id", -1)) == int(dest.id) and oc.get("target") is Vector2 and (oc.target as Vector2).is_equal_approx(oa.target)), "the carrier is not sent to the Atlas's bay (%s)" % str(oc))
	if int(oc.get("floor_id", -1)) == int(dest.id) and oc.get("target") is Vector2:
		check(Trips13._hull_room([oc.target], [ghost], cpark) >= 0.0, "nor to a spot on the Atlas's bays (%s)" % str(oc))
		check(_bays_at(dest, oc.target, FullFloor13._size(car)).all(func(b): return not mine.has(b)), "nor to one of its bays %s (%s)" % [str(mine), str(oc)])


## B-280 (reva35 probe q5): a vehicle parked in the service bay (no order) keeps it from a move-off.
func test_b280_the_service_bay_of_a_parked_vehicle_is_never_given() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var dest := {}
	for f in a.understrike_floors:
		if dest.is_empty() and f != s.src and not f.get("room", {}).has("full13") and (f.get("vehicles", []) as Array).is_empty():
			dest = f
	if not check(not dest.is_empty(), "fixture: an empty G12 floor"):
		return
	if not dest.has("works"):
		dest.works = []
	dest.works.append({"id": w._new_id(), "kind": "wing", "template": "workshop", "origin": Vector2i(6, -4), "size": Vector2i(5, 4), "state": "done"})
	var svc := FullFloor13.service_spot(dest)
	var v1 := Understrike.park_practice_vehicle(w, a, dest, "ifv")
	var v2 := Understrike.park_practice_vehicle(w, a, dest, "ifv")
	if not check(not v1.is_empty() and not v2.is_empty() and svc != Vector2.INF, "fixture: two IFVs and a service bay"):
		return
	v1.ufp = Floor11.BAYS[0]
	v2.ufp = svc
	v1.erase("uorder")
	v2.erase("uorder")
	var spot := FullFloor13._move_spot(a, dest, s.car)
	check(not spot.is_equal_approx(svc), "the carrier is never sent onto the IFV in the service bay (spot %s)" % str(spot))
	check(spot == Vector2.INF or spot.is_equal_approx(Floor11.BAYS[1]), "it gets the free bay or none (spot %s)" % str(spot))


## B-280 (s2-dbg32, mutant M2): a vehicle ordered from another floor to the service bay keeps it: with every bay taken, nobody else is given it.
func test_b280_the_service_bay_a_vehicle_is_ordered_to_from_another_floor_is_never_given() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var dest := {}
	for f in a.understrike_floors:
		if dest.is_empty() and f != s.src and not f.get("room", {}).has("full13") and (f.get("vehicles", []) as Array).is_empty():
			dest = f
	if not check(not dest.is_empty(), "fixture: an empty G12 floor"):
		return
	if not dest.has("works"):
		dest.works = []
	dest.works.append({"id": w._new_id(), "kind": "wing", "template": "workshop", "origin": Vector2i(6, -4), "size": Vector2i(5, 4), "state": "done"})
	var svc := FullFloor13.service_spot(dest)
	var v1 := Understrike.park_practice_vehicle(w, a, dest, "ifv")
	var v2 := Understrike.park_practice_vehicle(w, a, dest, "ifv")
	var v3: Dictionary = s.ifv   # the IFV on the source floor
	if not check(not v1.is_empty() and not v2.is_empty() and not v3.is_empty() and svc != Vector2.INF, "fixture: three IFVs and a service bay"):
		return
	v1.ufp = Floor11.BAYS[0]
	v2.ufp = Floor11.BAYS[1]
	v1.erase("uorder")
	v2.erase("uorder")
	v3.uorder = {"type": "move", "floor_id": int(dest.id), "target": svc, "path": [], "phase": "plan"}   # on its way down to the service bay
	var c := FullFloor13.claims(dest, a, -1, s.car)
	check(bool(c.service), "the table counts the service bay as promised")
	var spot := FullFloor13.claim_spot(a, dest, s.car)
	check(spot == Vector2.INF, "the carrier gets no spot: the bays are taken and the service bay is promised (spot %s)" % str(spot))


## B-278 (s2-dbg32, mutant M3): the cabin carries on only carriers (A58 is for carriers); an IFV re-ordered to another floor in the cabin is
## set down at the landing the G12 way and plans its order from there.
func test_b278_a_non_carrier_re_ordered_in_the_cabin_is_set_down_the_g12_way() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var y := Understrike.park_practice_vehicle(w, a, s.src, "ifv")
	if not check(not y.is_empty() and not Trips13.is_carrier(y), "fixture: an IFV"):
		return
	y.erase("uorder")
	(a.understrike_transfer.unit_ids as Array).append(int(y.id))   # it rides in the cabin with the held carrier
	_player_order(w, a, y, "move", s.other, Floor11.BAYS[0])
	for i in 3:
		w.step()
	check(_in_cabin(a, y) and int(a.understrike_transfer.to) == int(s.dest.id), "B-288: the parked IFV covers its G12 spot: it waits in the cabin at this landing, not carried on")
	check(String(y.get("uorder", {}).get("wait13", "")).ends_with(Trips13.WAIT_LIFT_TAIL), "it says why")
	(s.dest.vehicles as Array).erase(s.ifv)   # the parked IFV is moved away
	s.src.vehicles.append(s.ifv)
	s.ifv.ufloor = int(s.src.id)
	s.ifv.ufp = Vector2(14.5, 6.0)
	for i in 3:
		w.step()
	check(not _in_cabin(a, y) and Floor11.floor_of(a, y) == s.dest, "then it is set down at the landing the G12 way (floor %d)" % int(Floor11.floor_of(a, y).get("id", -1)))
	check(int(y.get("uorder", {}).get("floor_id", -1)) == int(s.other.id), "and keeps its order to the other floor")
	# B-278 (reva37 cosmetic, tightened): a held carrier lands only on a clear spot; else it waits in the cabin and says why
	if _in_cabin(a, s.car):
		check(String(s.car.get("uorder", {}).get("wait13", s.car.get(Trips13.CABIN_WHY, ""))).ends_with(Trips13.WAIT_LIFT_TAIL), "the held carrier still waits in the cabin and says why")
	else:
		check(Floor11.floor_of(a, s.car) == s.dest and Trips13._hull_room([s.car.ufp], Trips13._hulls(s.dest, s.car, w), s.car) >= 0.0, "or it landed there on a spot clear of every hull")


## B-280 (s2-dbg32, mutant MF280): a vehicle on the floor under a plain order, driving to a bay (no trip, no hold), keeps that bay.
func test_b280_a_vehicle_driving_to_a_bay_on_its_floor_keeps_it_with_no_hold() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var dest := {}
	for f in a.understrike_floors:
		if dest.is_empty() and f != s.src and not f.get("room", {}).has("full13") and (f.get("vehicles", []) as Array).is_empty():
			dest = f
	if not check(not dest.is_empty(), "fixture: an empty G12 floor"):
		return
	var v := Understrike.park_practice_vehicle(w, a, dest, "ifv")
	if not check(not v.is_empty() and (dest.get("net13_reserved", {}) as Dictionary).is_empty(), "fixture: an IFV and no holds"):
		return
	v.ufp = Floor11._landing(v, "lift")
	v.uorder = {"type": "move", "floor_id": int(dest.id), "target": Floor11.BAYS[0], "path": [], "phase": "plan"}   # driving to bay 1
	var spot := FullFloor13.claim_spot(a, dest, s.car)
	check(spot != Vector2.INF and not _bays_at(dest, spot, FullFloor13._size(s.car)).has(0), "the carrier is not given the bay the IFV drives to (spot %s)" % str(spot))


## The bays (or "svc") a spot on `floor` stands for: the run of `size` bays whose centre is within FullFloor13.AT_SPOT, the service bay; [] when none.
func _bays_at(floor: Dictionary, spot: Vector2, size: int) -> Array:
	var points := FullFloor13.bay_points(floor)
	for b in range(0, points.size() - size + 1):
		if FullFloor13._run_spot(points, b, size).distance_to(spot) <= FullFloor13.AT_SPOT:
			return range(b, b + size)
	var svc := FullFloor13.service_spot(floor)
	if svc != Vector2.INF and svc.distance_to(spot) <= FullFloor13.AT_SPOT:
		return ["svc"]
	return []


## Every bay of a floor taken or promised twice: [floor id, bay, first unit, second unit] per clash. A parked vehicle counts where it stands,
## a vehicle ordered to the floor (from anywhere, riding the lift too) where its order sends it.
func _bay_clashes(a: Dictionary) -> Array:
	var out: Array = []
	for f in a.understrike_floors:
		var owner := {}
		for g in a.understrike_floors:
			for v in g.get("vehicles", []):
				var o: Dictionary = v.get("uorder", {})
				var spot: Variant = null
				if String(o.get("type", "")) in Trips13.MOVING_ORDERS and int(o.get("floor_id", g.id)) == int(f.id):
					spot = o.get("target")
				elif g == f and not (String(o.get("type", "")) in Trips13.MOVING_ORDERS) and v.has("ufp"):
					spot = v.ufp
				if spot is Vector2:
					for b in _bays_at(f, spot, FullFloor13._size(v)):
						if owner.has(b):
							out.append([int(f.id), b, int(owner[b]), int(v.id)])
						owner[b] = int(v.id)
	return out


## B-280 (orch ruling): randomized, fixed seeds. Mixes of one-bay (IFV) and two-bay (Leviathan) vehicles parked by home parking, sent to other
## floors through the one table (claim_spot), and moved off (_move_off): no two ever get one bay or service bay, and nobody waits forever.
func test_b280_random_mixes_never_give_two_vehicles_one_spot_and_nobody_waits_forever() -> void:
	var clashes := 0
	var mixes := 0
	var stuck := 0
	for seed in [11, 23, 37, 41, 59]:
		var s := _b262()
		if not check(not s.is_empty(), "fixture seed %d" % seed):
			return
		var w: SimWorld = s.w
		var a: Dictionary = s.a
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var floors: Array = a.understrike_floors
		var made: Array = []
		for k in 10:
			var f: Dictionary = floors[rng.randi() % floors.size()]
			var v := Understrike.park_practice_vehicle(w, a, f, "a_mb_leviathan" if rng.randi() % 3 == 0 else "ifv")
			if v.is_empty():
				continue
			v.ufloor = int(f.id)
			var home := Trips13._park_spot(a, f, v)
			v.ufp = home if home != Vector2.INF else Floor11.LIFT_LANDING
			v.erase("uorder")
			made.append(v)
		for k in 14:
			mixes += 1
			var v: Dictionary = made[rng.randi() % made.size()] if not made.is_empty() else {}
			var pick := rng.randi() % 3
			if pick == 0 and not v.is_empty() and not v.has("uorder"):
				var to: Dictionary = floors[rng.randi() % floors.size()]
				var spot := FullFloor13.claim_spot(a, to, v)
				if to != Floor11.floor_of(a, v) and spot != Vector2.INF and FullFloor13._free_bays(a, to) > 0:
					_player_order(w, a, v, "move", to, spot)
					if v.has("uorder"):
						v.uorder.target = spot
			elif pick == 1:
				FullFloor13._move_off(w, a, floors[rng.randi() % floors.size()])
			for i in 5 + rng.randi() % 50:
				w.step()
			var c := _bay_clashes(a)
			if not c.is_empty():
				clashes += 1
				check(false, "seed %d mix %d: one bay twice %s" % [seed, k, str(c)])
		for i in 1500:
			w.step()
			if made.all(func(v): return not String(v.get("uorder", {}).get("type", "")) in Trips13.MOVING_ORDERS):
				break
		for v in made:
			var o: Dictionary = v.get("uorder", {})
			if String(o.get("type", "")) in Trips13.MOVING_ORDERS:
				stuck += 1
				check(false, "seed %d: %s %d still under way after 1500 ticks (%s)" % [seed, String(v.def), int(v.id), str(o)])
	print("B280 PROPERTY mixes=%d clash_mixes=%d stuck=%d" % [mixes, clashes, stuck])
	check_eq(clashes, 0, "mixes with one bay twice")
	check_eq(stuck, 0, "vehicles waiting forever")


## escape.creep (orch ruling): an overlapped carrier driving a path tangent to the hull it overlaps, each step OVERLAP_EPS-ish deeper than its
## last pose (rounding alone), is never let deeper in 1000 ticks than the depth when the overlap began, less one OVERLAP_EPS. Before the fix
## each tick's floor was the last pose's, so the steps added up (1000 x 0.6e-4 = 0.06 tile).
func test_escape_creep_a_tangent_path_never_creeps_deeper_over_1000_ticks() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var car: Dictionary = s.car
	var v: Dictionary = s.ifv
	v.ufp = Vector2(10.0, 5.0)
	v.ufacing = 0.0
	v.erase("uorder")
	car.ufacing = 0.0
	car.erase(Trips13.OVERLAP_START)
	var y := 5.0
	while y < 12.0 and Trips13._hull_room([Vector2(10.0, y)], [v], car) < -0.01:
		y += 0.01
	car.ufp = Vector2(10.0, y - 0.01)   # overlapping by a little, beside the hull; it drives to and fro along that side (never past it)
	var start := Trips13._hull_room([car.ufp], [v], car)
	if not check(start < 0.0, "fixture: overlapped (%.5f)" % start):
		return
	var order := {"type": "move", "path": []}
	var taken := 0
	var beside := 0
	var dir := 1.0
	for tick in 1000:
		if car.ufp.x > v.ufp.x + 0.25:
			dir = -1.0
		elif car.ufp.x < v.ufp.x - 0.25:
			dir = 1.0
		for j in 21:   # the deepest step along x the step check lets it take, 0.6e-4 at most deeper than this pose (rounding alone); steps under
			# 0.001 keep the hull facing (_hull_room), so the 3e-6 side shifts do not turn it into the hull
			var p: Vector2 = car.ufp + Vector2(0.0009 * dir, signf(v.ufp.y - car.ufp.y) * float(20 - j) * 3e-6)
			order.path = [p]
			if Trips13._step_blocker([v], car, order, 0.001).is_empty():
				car.ufp = p
				taken += 1
				break
		if Trips13._hull_room([car.ufp], [v], car) < 0.0:
			beside += 1
	var end := Trips13._hull_room([car.ufp], [v], car)
	print("CREEP start %.6f end %.6f steps taken %d of 1000, overlapped beside the hull %d of 1000" % [start, end, taken, beside])
	check(beside == 1000, "fixture: it stays beside the hull, overlapped, on every tick (%d)" % beside)
	check(taken >= 900, "it keeps driving along the hull (%d steps)" % taken)
	check(end >= start - 2.0 * Trips13.OVERLAP_EPS, "never deeper than the start less the rounding (start %.6f end %.6f)" % [start, end])


## B-284 / B-285 fixture: the carrier overlapping the IFV by `depth` on B1, its nose along +y (its way out keeps its facing), the IFV still.
func _b284(depth: float) -> Dictionary:
	var s := _b262()
	if s.is_empty():
		return {}
	var car: Dictionary = s.car
	var v: Dictionary = s.ifv
	v.ufp = Vector2(10.0, 5.0)
	v.ufacing = 0.0
	v.erase("uorder")
	car.ufacing = PI / 2.0
	car.erase(Trips13.OVERLAP_START)
	_b284_place(car, v, depth)
	return s


func _b284_place(car: Dictionary, v: Dictionary, depth: float) -> void:
	var y := 5.0
	while y < 12.0 and Trips13._hull_room([Vector2(10.0, y)], [v], car) < depth:
		y += 0.001
	car.ufp = Vector2(10.0, y)


## B-284 (orch ruling, supersedes escape.creep; reva36 f1): the not-deeper floor is a ratchet, the shallowest depth reached since the overlap
## began, less OVERLAP_EPS. Before, it was the start depth: a carrier that had got out to -0.05 from -0.30 was let back in down to -0.30.
func test_b284_an_escaped_carrier_is_refused_any_step_deeper_than_its_best_depth() -> void:
	var s := _b284(-0.30)
	if not check(not s.is_empty(), "fixture"):
		return
	var car: Dictionary = s.car
	var v: Dictionary = s.ifv
	var start := Trips13._hull_room([car.ufp], [v], car)
	var order := {"type": "move", "path": []}
	var n := 0
	while Trips13._hull_room([car.ufp], [v], car) < -0.05 and n < 400:
		order.path = [car.ufp + Vector2(0.0, 0.01)]
		if not check(Trips13._step_blocker([v], car, order, 0.01).is_empty(), "a step out is never refused (%.4f)" % Trips13._hull_room([car.ufp], [v], car)):
			return
		car.ufp = order.path[0]
		n += 1
	var best := Trips13._hull_room([car.ufp], [v], car)
	if not check(start < -0.29 and best >= -0.05 and best < 0.0, "fixture: out from %.4f to %.4f in %d steps" % [start, best, n]):
		return
	var back := {"type": "move", "path": [car.ufp + Vector2(0.0, -0.10)]}   # straight back in: deeper than its best, not as deep as the start
	var room := Trips13._hull_room([car.ufp, back.path[0]], [v], car)
	check(room < best - 0.05 and room > start + 0.05, "fixture: the way back in reads %.4f (best %.4f, start %.4f)" % [room, best, start])
	check(not Trips13._step_blocker([v], car, back, 0.10).is_empty(), "a step back in to %.4f, deeper than its best %.4f, is refused" % [room, best])
	var across := {"type": "move", "path": [v.ufp + Vector2(0.0, -3.0)]}   # a player order straight across the hull
	check(not Trips13._step_blocker([v], car, across, 0.5).is_empty(), "an order straight across the hull is refused")
	var side := {"type": "move", "path": [car.ufp + Vector2(1.0, 0.0)]}   # turning across its nose: measured at the leg's facing, as the step
	var turn := Trips13._box_gap(car.ufp, 0.0, Trips13._hull_half(car), v.ufp, float(v.ufacing), Trips13._hull_half(v))
	check_eq(Trips13._step_blocker([v], car, side, 0.01).is_empty(), turn >= best - Trips13.OVERLAP_EPS, "a turn (its first pose at the leg facing) is let through only when no deeper than the best (%.4f, best %.4f)" % [turn, best])
	order.path = [car.ufp + Vector2(0.0, 0.01)]
	check(Trips13._step_blocker([v], car, order, 0.01).is_empty(), "the next step out is still taken (a way only asked about never raises the ratchet)")
	var e := float(car.get(Trips13.OVERLAP_START, {}).get(int(v.id), -INF))
	check(e >= best - Trips13.OVERLAP_EPS and e < 0.0, "the kept best is the shallowest pose reached (%.4f, now %.4f)" % [e, best])


## B-284: a pose that something else drives deeper (the hull moves into it) starts the ratchet again from there, so the carrier can still get out
## (B-243 / B-270); never a turn deeper than that pose.
func test_b284_a_carrier_driven_deeper_by_another_starts_again_from_there() -> void:
	var s := _b284(-0.05)
	if not check(not s.is_empty(), "fixture"):
		return
	var car: Dictionary = s.car
	var v: Dictionary = s.ifv
	var order := {"type": "move", "path": [car.ufp + Vector2(0.0, 0.01)]}
	check(Trips13._step_blocker([v], car, order, 0.01).is_empty(), "fixture: a step out is taken")
	v.ufp = v.ufp + Vector2(0.0, 0.25)   # the IFV drives into it
	var now := Trips13._hull_room([car.ufp], [v], car)
	order.path = [car.ufp + Vector2(0.0, 0.01)]
	check(now < -0.25 and Trips13._step_blocker([v], car, order, 0.01).is_empty(), "driven in to %.4f, its step out is still taken" % now)
	var back := {"type": "move", "path": [car.ufp + Vector2(0.0, -0.05)]}
	check(not Trips13._step_blocker([v], car, back, 0.05).is_empty(), "and no step deeper than that pose")


## B-285 (orch ruling; reva36 f2): an OVERLAP_START entry was erased only when the step check measured that hull clear. Floor11.tick now prunes,
## every tick (G13), each entry whose hull does not overlap the carrier now: gone from the floor, moved away; one that still overlaps stays.
func test_b285_an_overlap_entry_goes_once_its_hull_no_longer_overlaps() -> void:
	var s := _b284(-0.30)
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var v: Dictionary = s.ifv
	var tiny := {"type": "move", "path": [car.ufp + Vector2(0.0, 0.001)]}
	Trips13._step_blocker([v], car, tiny, 0.001)
	Trips13.prune_overlaps(w, a)
	check(car.get(Trips13.OVERLAP_START, {}).has(int(v.id)), "kept while the hull overlaps it")
	(s.src.vehicles as Array).erase(v)   # it leaves the floor (lift, link, death)
	w.step()
	check(not car.has(Trips13.OVERLAP_START), "gone the tick after the hull left the floor (%s)" % str(car.get(Trips13.OVERLAP_START, {})))
	s.src.vehicles.append(v)
	v.erase("uorder")
	_b284_place(car, v, -0.05)   # it comes back and stands just overlapping: the old deep floor is gone
	var back := {"type": "move", "path": [car.ufp + Vector2(0.0, -0.10)]}
	check(not Trips13._step_blocker([v], car, back, 0.10).is_empty(), "a later shallow overlap is not given the old deep floor")
	v.ufp = v.ufp + Vector2(0.0, -6.0)   # it drives away, never measured clear by a step check
	Trips13.prune_overlaps(w, a)
	check(not car.has(Trips13.OVERLAP_START), "gone once the hull moved away")
	var saved: Dictionary = bytes_to_var(var_to_bytes(car))
	check(not saved.has(Trips13.OVERLAP_START), "a save keeps no stale entry")


## B-286 (reva36 f3): two carriers that boarded on the source floor, held at a covered landing and both re-ordered back to it. Each stayed on the
## source floor's list at its boarding spot while it rode, and the other's landing counted it as a parked hull: both waited for good. A unit
## riding the cabin stands on no floor and is no hull anywhere (Trips13._aboard).
func test_b286_two_carriers_sent_back_to_their_source_floor_both_land() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var car2 := Understrike.park_practice_vehicle(w, a, s.src, String(car.def))
	if not check(not car2.is_empty(), "fixture: a second carrier"):
		return
	car2.erase("uorder")
	car2.ufp = car.ufp   # it boarded at the same link point
	car2.ufacing = float(car.get("ufacing", 0.0))
	(a.understrike_transfer.unit_ids as Array).append(int(car2.id))
	check(not Trips13._hulls(s.src, car2, w).has(car) and not Trips13._still(s.src, car2, w).has(car), "a rider is no hull on the floor it boarded from")
	_player_order(w, a, car, "move", s.src, Floor11.BAYS[1])
	_player_order(w, a, car2, "move", s.src, Floor11.BAYS[0])
	var off := {}
	for i in 600:
		w.step()
		for u in [car, car2]:
			if not off.has(int(u.id)) and not _in_cabin(a, u):
				off[int(u.id)] = Trips13._hull_room([u.ufp], Trips13._hulls(Floor11.floor_of(a, u), u, w), u)
	check_eq(off.size(), 2, "both carriers step off on their source floor (%s; %s / %s)" % [str(off), String(car.get("uorder", {}).get("wait13", "")),
		String(car2.get("uorder", {}).get("wait13", ""))])
	for id in off:
		check(float(off[id]) >= 0.0, "carrier %d lands clear of every hull (gap %.4f)" % [int(id), float(off[id])])
	check(Floor11.floor_of(a, car) == s.src and Floor11.floor_of(a, car2) == s.src, "both on the source floor")


## f5 (S2-fix20 review): with no spot to claim on a full floor, a vehicle sent home there is never parked onto a spot another vehicle covers:
## it waits where it stands and says why (Trips13.PARK_WHY); its hull never overlaps one parked there.
func test_f5_a_vehicle_with_no_spot_on_a_full_floor_waits_where_it_stands_and_never_parks_onto_another() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var f: Dictionary = s.src
	var probe: Dictionary = (s.ifv as Dictionary).duplicate(true)
	probe.id = 899999
	if not check(FullFloor13.claim_spot(a, f, probe) == Vector2.INF, "fixture: the floor is full (the IFV and the carrier have its two bays)"):
		return
	var x: Dictionary = (s.ifv as Dictionary).duplicate(true)
	x.id = 909999
	x.ufloor = int(f.id)
	x.ufp = Floor11.LIFT_LANDING + Vector2(0.0, 2.0)
	x.erase("uorder")
	f.vehicles.append(x)
	var at0: Vector2 = x.ufp
	var spot: Vector2 = Trips13._park_spot(a, f, x)
	check_eq(spot, at0, "no spot: it waits where it stands")
	check_eq(String(x.get(Trips13.PARK_WHY, "")), Trips13.WAIT_NO_BAY % Trips13._b(a, int(f.id)), "it says why")
	x.uorder = {"type": "move", "floor_id": int(f.id), "target": spot, "path": [], "phase": "plan"}
	var worst := INF
	for i in 300:
		w.step()
		for v in f.vehicles:
			if v != x and v.has("ufp") and not _in_cabin(a, v):
				worst = minf(worst, Trips13._box_gap(x.ufp, float(x.get("ufacing", 0.0)), Trips13._hull_half(x), v.ufp, float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v)))
	check(worst >= 0.0, "its hull never overlaps a vehicle on the floor (least gap %.3f)" % worst)
	(f.vehicles as Array).erase(s.car)   # a bay frees: now it has a spot and stops saying why
	var spot2: Vector2 = Trips13._park_spot(a, f, x)
	check(spot2 != x.ufp and not x.has(Trips13.PARK_WHY), "with a bay free it gets a spot (%s) and no reason" % str(spot2))


## B-288 (orch ruling; revc22 part e): a carrier held in the cabin whose order is taken away there (Stop; Cancel Trip leaves it the same) steps
## off once the landing clears and drives clear of the landing to its own spot: it never stands on a lift-landing spot.
func test_b288_a_carrier_with_no_order_stepping_off_the_lift_clears_the_landing_fully() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	_player_order(w, a, car, "stop", s.dest)
	w.step()
	check(_in_cabin(a, car) and not car.has("uorder"), "fixture: held in the cabin with no order")
	(s.dest.vehicles as Array).erase(s.ifv)   # the landing clears
	s.src.vehicles.append(s.ifv)
	s.ifv.ufloor = int(s.src.id)
	s.ifv.ufp = Vector2(14.5, 6.0)
	var off := -1
	for i in 900:
		w.step()
		if off < 0 and not _in_cabin(a, car):
			off = w.tick
		if off >= 0 and not car.has("uorder"):
			break
	check(off >= 0 and Floor11.floor_of(a, car) == s.dest, "it stepped off onto its floor")
	check(not car.has("uorder"), "it reached its spot")
	check(not Trips13.on_landing(car, car.ufp), "it stands clear of every lift-landing spot (at %s)" % str(car.ufp))


## B-288 (orch ruling; revc22 part e t1640): the lift never sets any rider down on a spot a standing vehicle covers: an IFV bound for a floor
## where a carrier stands half a tile off the landing waits in the cabin, says why, and steps off once the carrier has gone.
func test_b288_the_lift_never_sets_a_vehicle_down_on_a_standing_hull() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var t: Dictionary = a.get("understrike_transfer", {})
	t.unit_ids.erase(int(car.id))   # the carrier stands on B-dest as in the play: half a tile off the IFV's landing spot, no order
	if t.unit_ids.is_empty():
		a.erase("understrike_transfer")
	(s.src.vehicles as Array).erase(car)
	(s.dest.vehicles as Array).erase(ifv)
	s.dest.vehicles.append(car)
	car.ufloor = int(s.dest.id)
	car.ufp = Floor11._landing(ifv, "lift") + Vector2(0.0, 0.5)
	car.ufacing = 0.0
	car.erase("uorder")
	car.erase(Trips13.CABIN_WHY)
	s.src.vehicles.append(ifv)
	ifv.ufloor = int(s.src.id)
	ifv.ufp = Vector2(14.5, 6.0)
	_player_order(w, a, ifv, "move", s.dest, Floor11.BAYS[0])
	var worst := INF
	var held := 0
	var said := ""
	for i in 700:
		w.step()
		if Floor11.floor_of(a, ifv) == s.dest and not _in_cabin(a, ifv):
			worst = minf(worst, Trips13._box_gap(ifv.ufp, float(ifv.get("ufacing", 0.0)), Trips13._hull_half(ifv), car.ufp, float(car.ufacing), Trips13._hull_half(car)))
		if _in_cabin(a, ifv) and int(a.understrike_transfer.ticks) == 0:
			held += 1
			said = String(ifv.get("uorder", {}).get("wait13", ifv.get(Trips13.CABIN_WHY, "")))
	check(held > 0 and _in_cabin(a, ifv), "it waits in the cabin at the covered landing")
	check(said.ends_with(Trips13.WAIT_LIFT_TAIL), "it says why ('%s')" % said)
	check(worst == INF or worst >= 0.0, "it was never set down on the carrier (least gap %s)" % str(worst))
	car.ufp = Floor11.BAYS[1]   # the carrier has gone to a bay
	for i in 400:
		w.step()
		if not _in_cabin(a, ifv):
			break
	check(not _in_cabin(a, ifv) and Floor11.floor_of(a, ifv) == s.dest, "once clear it steps off onto its floor")


## B-288.tests (orch): a rider that is not a carrier, whose own landing spot a standing vehicle covers, is set down on a clear spot at the
## landing (the same search carriers use) when one exists: it does not wait in the cabin, and it is never set down on the hull.
func test_b288_a_non_carrier_rider_is_set_down_on_a_clear_landing_spot_when_its_own_is_covered() -> void:
	var s := _b271()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var t: Dictionary = a.get("understrike_transfer", {})
	t.unit_ids.erase(int(car.id))   # the carrier goes back to its own floor, out of the way
	if t.unit_ids.is_empty():
		a.erase("understrike_transfer")
	car.ufp = Floor11.BAYS[1]
	car.erase("uorder")
	car.erase(Trips13.CABIN_WHY)
	(s.dest.vehicles as Array).erase(ifv)
	s.src.vehicles.append(ifv)
	ifv.ufloor = int(s.src.id)
	ifv.ufp = Vector2(14.5, 6.0)
	_player_order(w, a, ifv, "move", s.dest, Floor11.BAYS[0])
	for i in 400:
		w.step()
		if _in_cabin(a, ifv):
			break
	if not check(_in_cabin(a, ifv), "fixture: the IFV rides the cabin"):
		return
	var own := Floor11._landing(ifv, "lift")
	var block: Dictionary = (ifv as Dictionary).duplicate(true)
	block.id = 909998
	block.erase("uorder")
	block.ufloor = int(s.dest.id)
	block.ufacing = 0.0
	var placed := false
	for d in [Vector2(1.9, 0.0), Vector2(-1.9, 0.0), Vector2(0.0, 1.1), Vector2(0.0, -1.1)]:
		block.ufp = own + d
		var free := false
		for j in range(1, Trips13.LANDING_SPOTS):
			free = free or Trips13._hull_room([Floor11._landing({"id": int(ifv.id) + j}, "lift")], [block], ifv) >= 0.0
		if Trips13._hull_room([own], [block], ifv) < 0.0 and free:
			placed = true
			break
	if not check(placed, "fixture: a vehicle covers the IFV's own landing spot and leaves another clear"):
		return
	s.dest.vehicles.append(block)
	var held := 0
	for i in 400:
		if _in_cabin(a, ifv) and int(a.get("understrike_transfer", {}).get("ticks", 1)) == 0:
			held += 1
		w.step()
		if not _in_cabin(a, ifv):
			break
	check_eq(held, 0, "it never waits in the cabin while a landing spot is clear")
	check(not _in_cabin(a, ifv) and Floor11.floor_of(a, ifv) == s.dest, "it steps off onto its floor")
	check((ifv.ufp as Vector2).distance_to(own) > 0.01, "set down off its covered own spot")
	check(Trips13._box_gap(ifv.ufp, float(ifv.get("ufacing", 0.0)), Trips13._hull_half(ifv), block.ufp, 0.0, Trips13._hull_half(block)) >= 0.0,
		"never set down on the standing hull")


## f5 + B-288.tests (orch: the wait must retry): a vehicle waiting where it stands for want of a clear spot is tried again each tick and,
## once a bay frees, drives there by itself and stops saying why.
func test_f5_a_waiting_vehicle_drives_to_its_spot_once_one_is_clear() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var f: Dictionary = s.src
	var x: Dictionary = (s.ifv as Dictionary).duplicate(true)
	x.id = 909997
	x.ufloor = int(f.id)
	x.ufp = Floor11.LIFT_LANDING + Vector2(0.0, 2.0)
	x.erase("uorder")
	f.vehicles.append(x)
	var at0: Vector2 = x.ufp
	x.uorder = {"type": "move", "floor_id": int(f.id), "target": Trips13._park_spot(a, f, x, w), "path": [], "phase": "plan"}
	if not check(x.has(Trips13.PARK_WHY), "fixture: no clear spot, it waits"):
		return
	w.run_ticks(50)
	check(x.has(Trips13.PARK_WHY) and (x.ufp as Vector2).distance_to(at0) < 0.01, "still waiting where it stands while the floor is full")
	(f.vehicles as Array).erase(s.car)   # a bay frees
	for i in 400:
		w.step()
		if not x.has(Trips13.PARK_WHY) and not Trips13._moving(x):
			break
	check(not x.has(Trips13.PARK_WHY), "it stops saying why")
	check((x.ufp as Vector2).distance_to(at0) > 0.5 and not Trips13._moving(x), "it drove to its spot by itself (%s)" % str(x.ufp))


## dbg36 (_unboard): a passenger set down never takes the pose it had where it was loaded as its spot. Here that pose is where its carrier
## now stands: it is set down clear of the carrier, or stays aboard while no spot is clear, never on it.
func test_dbg36_a_passenger_is_never_set_down_at_its_old_pose_on_its_carrier() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var old: Vector2 = ifv.ufp
	Trips13._board(w, a, car, int(ifv.id))
	if not check(is_same(Trips13.passenger_of(car), ifv), "fixture: the IFV is aboard"):
		return
	car.ufp = old   # the carrier parks in the bay the IFV left
	car.ufacing = Trips13.PARKED_FACING
	var down := Trips13._unboard(w, a, car)
	if down:
		check(Floor11.floor_of(a, ifv) == s.src, "set down on its carrier's floor")
		var gap := Trips13._box_gap(ifv.ufp, float(ifv.get("ufacing", 0.0)), Trips13._hull_half(ifv), car.ufp, float(car.ufacing), Trips13._hull_half(car))
		check(gap >= 0.0, "never set down on its carrier (at %s, gap %.3f)" % [str(ifv.ufp), gap])
	else:
		check(is_same(Trips13.passenger_of(car), ifv) and not (s.src.vehicles as Array).has(ifv), "with no clear spot it stays aboard")
	# dbg39: the thing itself, whichever check catches it: its old pose means nothing. A twin set up the same, its old pose far off every bay,
	# is set down (or kept aboard) the same, at the same spot.
	var t := _b262()
	if not check(not t.is_empty(), "fixture: the twin"):
		return
	Trips13._board(t.w, t.a, t.car, int(t.ifv.id))
	t.car.ufp = old
	t.car.ufacing = Trips13.PARKED_FACING
	t.ifv.ufp = Vector2(-40.0, -40.0)
	var down2 := Trips13._unboard(t.w, t.a, t.car)
	check_eq(down2, down, "set down or kept aboard whatever its old pose")
	if down and down2:
		check((t.ifv.ufp as Vector2).distance_to(ifv.ufp) < 0.01, "set down at one spot whatever its old pose (%s, twin %s)" % [str(ifv.ufp), str(t.ifv.ufp)])


## dbg35/dbg36 (f5, MLV): a spot a vehicle is driving off (a move order) or leaving on a trip counts as clear for the vehicle that parks
## there next; the same hull standing still there does not.
func test_dbg36_a_hull_driving_off_a_spot_leaves_it_clear_a_still_one_does_not() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var f: Dictionary = s.src
	var ifv: Dictionary = s.ifv
	var x: Dictionary = (ifv as Dictionary).duplicate(true)
	x.id = 909996
	x.erase("uorder")
	var spot: Vector2 = ifv.ufp
	ifv.erase("uorder")
	check(not Trips13._spot_clear(f, x, spot, w), "a still hull on the spot: not clear")
	ifv.uorder = {"type": "move", "floor_id": int(f.id), "target": spot + Vector2(0.0, 6.0), "path": [], "phase": "plan"}
	check(Trips13._spot_clear(f, x, spot, w), "the same hull driving off it: clear")
	ifv.uorder = {"type": "hold"}
	check(not Trips13._spot_clear(f, x, spot, w), "on Hold it stays: not clear")


## B-297 (orch round21, reva37 P1): a vehicle G13 once left waiting for a spot (PARK_WHY), then moved by the player to a free point, stays
## where the player put it when a bay frees later: the player's command ended G13's park wait for good.
func test_b297_a_player_move_ends_the_park_wait_for_good() -> void:
	var s := _b297_waiter(909991)
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var x: Dictionary = s.x
	_player_order(w, s.a, x, "move", s.src, Floor11.LIFT_LANDING + Vector2(0.0, 3.0))
	for i in 300:
		w.step()
		if not x.has("uorder"):
			break
	check(not x.has(Trips13.PARK_WHY), "the player's order cleared the park wait")
	var at: Vector2 = x.ufp
	(s.src.vehicles as Array).erase(s.car)   # a bay frees
	w.run_ticks(300)
	check((x.ufp as Vector2).distance_to(at) < 0.05, "it stays where the player sent it (moved %.2f)" % (x.ufp as Vector2).distance_to(at))


## B-297 (reva37 P1s): the same after a player Stop.
func test_b297_a_player_stop_ends_the_park_wait_for_good() -> void:
	var s := _b297_waiter(909992)
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var x: Dictionary = s.x
	x.uorder = {"type": "move", "floor_id": int(s.src.id), "target": x.ufp, "path": [], "phase": "plan"}
	_player_order(w, s.a, x, "stop", s.src)
	w.run_ticks(5)
	check(not x.has(Trips13.PARK_WHY), "Stop cleared the park wait")
	var at: Vector2 = x.ufp
	(s.src.vehicles as Array).erase(s.car)
	w.run_ticks(300)
	check((x.ufp as Vector2).distance_to(at) < 0.05, "after Stop it stays (moved %.2f)" % (x.ufp as Vector2).distance_to(at))


## B-297: a probe or query never writes the park wait on a unit (_park_try, _way_spot), so an idle vehicle that was only asked about is
## never driven off later by retry_parks.
func test_b297_a_park_query_writes_nothing_on_the_unit() -> void:
	var s := _b297_waiter(909993)
	if s.is_empty():
		return
	var x: Dictionary = s.x
	x.erase(Trips13.PARK_WHY)
	check(Trips13._park_try(s.a, s.src, x, s.w) == Vector2.INF, "fixture: it has no clear spot")
	check(not x.has(Trips13.PARK_WHY), "_park_try wrote nothing")
	Trips13._way_spot(s.a, s.src, x, Trips13._hulls(s.src, x, s.w), [Floor11.LIFT_LANDING], s.car, s.w)
	check(not x.has(Trips13.PARK_WHY), "_way_spot wrote nothing")
	var at: Vector2 = x.ufp
	(s.src.vehicles as Array).erase(s.car)
	s.w.run_ticks(300)
	check((x.ufp as Vector2).distance_to(at) < 0.05, "never asked to park, it is never driven off (moved %.2f)" % (x.ufp as Vector2).distance_to(at))


## _b262 plus a second IFV `x` standing below the lift landing that G13 left waiting for a spot (PARK_WHY set by _park_spot).
func _b297_waiter(id: int) -> Dictionary:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return {}
	var f: Dictionary = s.src
	var x: Dictionary = (s.ifv as Dictionary).duplicate(true)
	x.id = id
	x.ufloor = int(f.id)
	x.ufp = Floor11.LIFT_LANDING + Vector2(0.0, 2.0)
	x.erase("uorder")
	f.vehicles.append(x)
	Trips13._park_spot(s.a, f, x, s.w)
	if not check(x.has(Trips13.PARK_WHY), "fixture: G13 left it waiting (PARK_WHY)"):
		return {}
	s.x = x
	return s


## B-298 (orch round21): a real trip. The IFV is sent to the other bunker and drives off its bay; a vehicle G13 parks (PARK_KEY) is
## promised that spot. The player stops the IFV in its bay: the spot is not free any more (phase alone never frees it), the parker checks
## again, stops short and waits with a reason; never two vehicles on one spot.
func test_b298_a_parker_promised_a_leaving_vehicles_spot_waits_when_the_leaver_stops() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var f: Dictionary = s.src
	var ifv: Dictionary = s.ifv
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	ifv.erase("uorder")
	var spot: Vector2 = ifv.ufp
	w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(a.id), "vehicle_id": int(ifv.id), "to_bunker": int(ids[1])})
	var trip := {}
	for i in 60:
		w.step()
		trip = Network13.trip_of(w, int(ifv.id))
		if not trip.is_empty() and Trips13._drives_off(ifv):
			break
	if not check(not trip.is_empty() and Trips13._drives_off(ifv), "fixture: a real trip; the IFV drives off its bay (phase %s)" % trip.get("phase", "-")):
		return
	var x: Dictionary = (ifv as Dictionary).duplicate(true)
	x.id = 909995
	x.ufp = Floor11.LIFT_LANDING + Vector2(0.0, 2.0)
	x.ufacing = Trips13.PARKED_FACING
	x.uorder = {"type": "move", "floor_id": int(f.id), "target": spot, "path": [], "phase": "plan", Trips13.PARK_KEY: true}
	f.vehicles.append(x)
	check(Trips13._spot_clear(f, x, spot, w), "promised: the IFV is driving off that spot")
	_player_order(w, a, ifv, "stop", f)
	w.step()
	var phase := String(Network13.trip_of(w, int(ifv.id)).get("phase", "none"))
	print("B298 after Stop: trip phase=", phase, " ifv at ", ifv.ufp, " (bay ", spot, ")")
	check(not Trips13._spot_clear(f, x, ifv.ufp, w), "the stopped IFV's spot is not free (trip phase %s)" % phase)
	var worst := INF
	for i in 300:
		w.step()
		worst = minf(worst, Trips13._box_gap(x.ufp, float(x.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(x), ifv.ufp,
			float(ifv.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(ifv)))
	check(worst >= 0.0, "the parker never drives into the stopped IFV (worst gap %.2f)" % worst)
	check((x.ufp as Vector2).distance_to(spot) > 0.5, "it never took the IFV's spot")
	check(x.has(Trips13.PARK_WHY) or (x.get("uorder", {}).get("target", spot) as Vector2).distance_to(spot) > 0.5, "it waits saying why, or parks elsewhere")


## B-298: a vehicle standing still in its bay on a real trip that has not left (queued, held, at the portal) still covers that bay.
func test_b298_a_standing_trip_vehicle_still_covers_its_bay() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var f: Dictionary = s.src
	var ifv: Dictionary = s.ifv
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	ifv.erase("uorder")
	w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(a.id), "vehicle_id": int(ifv.id), "to_bunker": int(ids[1])})
	w.step()
	var trip: Dictionary = Network13.trip_of(w, int(ifv.id))
	if not check(not trip.is_empty() and String(trip.phase) in ["to_portal", "at_portal", "held"], "fixture: a real trip that has not left (%s)" % trip.get("phase", "-")):
		return
	ifv.uorder = {"type": "hold"}   # it stands in its bay, its trip still on the books (as a queued or held one does)
	var x: Dictionary = (ifv as Dictionary).duplicate(true)
	x.id = 909996
	x.erase("uorder")
	check(not Trips13._spot_clear(f, x, ifv.ufp, w), "its bay is not free while its hull stands there (trip phase %s)" % trip.phase)


# ---------------------------------------------------------------- s2-dbg38: B-303, B-304 (orch round22)
const B303_NO_VEHICLE := ["network13_keep", "network13_ship", "understrike_plan", "understrike_work_decision", "understrike_blockage"]
## Slice 7 (Network13.DESIGN_COMMANDS): these two name a vehicle and Retrofit13.apply ends the wait first (test_retrofit13 plays it); reorg13_refit names
## companies and must end it for each member it takes (test_reorg13). The others name designs, plans, ground or companies, never a vehicle in a bunker.
const B303_S7_ENDS := ["retrofit13_order", "retrofit13_cancel", "reorg13_refit"]
const B303_S7_NO_VEHICLE := ["design13_save", "design13_rename", "design13_delete", "blueprint13_copy", "blueprint13_delete", "blueprint13_go", "blueprint13_change", "blueprint13_cancel", "template13_place", "template13_cancel", "reorg13_split", "reorg13_merge", "reorg13_transfer", "reorg13_cancel"]


## B-303: frees the first bay that lets the waiting vehicle park (reva38's R38d: the first other vehicle whose removal gives it a spot).
func _b303_free_a_bay(s: Dictionary) -> bool:
	var f: Dictionary = s.src
	var x: Dictionary = s.x
	for i in (f.vehicles as Array).size():
		var v: Dictionary = f.vehicles[i]
		if int(v.id) == int(x.id) or int(v.id) == int(s.car.id):
			continue
		(f.vehicles as Array).remove_at(i)
		if Trips13._park_try(s.a, f, x, s.w) != Vector2.INF:
			return true
		(f.vehicles as Array).insert(i, v)
	return false


## B-303 (orch round22; reva38's R38d rebuilt): a vehicle G13 left waiting (PARK_WHY) is ordered aboard a carrier; a bay then frees. During the
## load wait G13 never drives it anywhere (it was driven 7.31 tiles away from the carrier).
func test_b303_a_load_order_ends_the_park_wait_for_good() -> void:
	var s := _b297_waiter(909983)
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var x: Dictionary = s.x
	w.submit({"type": "network13_load_vehicle", "issuer": 0, "building_id": int(s.a.id), "carrier_id": int(s.car.id), "vehicle_id": int(x.id)})
	w.step()
	if not check((w.sys_state.network13.get("loads", {}) as Dictionary).has(int(s.car.id)), "fixture: the load order was taken"):
		return
	check(not x.has(Trips13.PARK_WHY), "the load order ends the park wait")
	if not check(_b303_free_a_bay(s), "fixture: a bay frees for it"):
		return
	var at: Vector2 = x.ufp
	for i in 200:
		w.step()
	check((x.ufp as Vector2).distance_to(at) < 0.05, "G13 never drives it off (moved %.2f)" % (x.ufp as Vector2).distance_to(at))


## B-303: the same for a service order (the Workshop repairs this vehicle first): G13 never drives it off once a bay frees.
func test_b303_a_service_order_ends_the_park_wait_for_good() -> void:
	var s := _b297_waiter(909984)
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var x: Dictionary = s.x
	var f: Dictionary = s.src
	w.submit({"type": "understrike_service", "issuer": 0, "building_id": int(s.a.id), "floor_id": int(f.id), "vehicle_id": int(x.id)})
	w.step()
	if not check(int(f.get("room", {}).get("priority_vehicle", -1)) == int(x.id), "fixture: the service order was taken (room %s)" % str(f.get("room", {}).get("type", "-"))):
		return
	check(not x.has(Trips13.PARK_WHY), "the service order ends the park wait")
	if not check(_b303_free_a_bay(s), "fixture: a bay frees for it"):
		return
	var at: Vector2 = x.ufp
	for i in 200:
		w.step()
	check((x.ufp as Vector2).distance_to(at) < 0.05, "G13 never drives it off (moved %.2f)" % (x.ufp as Vector2).distance_to(at))


## B-303: a vehicle on a G13 park drive the player then gives a command still stops short of a hull on its spot, but G13 never makes it
## wait for a spot again: once the spot is clear it stays where it stopped.
func test_b303_a_park_drive_the_player_commanded_stops_short_but_never_waits() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var f: Dictionary = s.src
	var ifv: Dictionary = s.ifv
	ifv.erase("uorder")
	var spot: Vector2 = ifv.ufp
	var x: Dictionary = (ifv as Dictionary).duplicate(true)
	x.id = 909985
	x.ufp = Floor11.LIFT_LANDING + Vector2(0.0, 2.0)
	x.ufacing = Trips13.PARKED_FACING
	x.uorder = {"type": "move", "floor_id": int(f.id), "target": spot, "path": [], "phase": "plan", Trips13.PARK_KEY: true}
	(f.vehicles as Array).erase(ifv)
	f.vehicles.append(x)
	w.submit({"type": "network13_load_vehicle", "issuer": 0, "building_id": int(s.a.id), "carrier_id": int(s.car.id), "vehicle_id": int(x.id)})
	w.step()
	if not check((w.sys_state.network13.get("loads", {}) as Dictionary).has(int(s.car.id)), "fixture: the load order was taken"):
		return
	f.vehicles.append(ifv)   # a hull stands on its spot again
	w.step()
	w.step()
	check(not x.has(Trips13.PARK_WHY), "it stops short but G13 does not hold it (no park wait)")
	(f.vehicles as Array).erase(ifv)
	var at: Vector2 = x.ufp
	for i in 150:
		w.step()
	check((x.ufp as Vector2).distance_to(at) < 0.05, "G13 never drives it on once the spot is clear (moved %.2f)" % (x.ufp as Vector2).distance_to(at))


## B-303 (orch round22: no exceptions): every command name the sim accepts that can reach a bunker vehicle goes through an apply that ends the
## park wait first (Understrike11, Floor11, and Network13's link, trip, carrier and floor orders), or is listed here as naming no vehicle. A new
## command fails this until it is sorted. Each vehicle field of a command ends the wait.
func test_b303_every_bunker_command_passes_the_one_park_wait_end() -> void:
	for type in SimWorld.COMMANDS:
		var t := String(type)
		var h = SimWorld.COMMANDS[type]
		if h == Understrike or h == Floor11:
			continue
		if h == Network13:
			check(Network13.LINK_COMMANDS.has(t) or Network13.TRIP_COMMANDS.has(t) or Network13.CARRIER_COMMANDS.has(t)
				or Network13.FLOOR_COMMANDS.has(t) or B303_NO_VEHICLE.has(t) or Network13.s6_of(t) != null or B303_S7_ENDS.has(t) or B303_S7_NO_VEHICLE.has(t), "%s: routed through an apply that ends the park wait" % t)
			continue
		check(not (t.begins_with("understrike_") or t.begins_with("network13_")) or B303_NO_VEHICLE.has(t), "%s: a bunker command outside the park-wait end" % t)
	var s := _b297_waiter(909988)
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var x: Dictionary = s.x
	w.sys_state.network13.trips[909989] = {"id": 909989, "unit_id": int(x.id), "phase": "held"}
	var t13 = load("res://sim/systems/trips13.gd")   # untyped: the RED run on old code fails here, not at parse
	for key in ["vehicle_id", "carrier_id", "bunker_unit_ids", "trip_id"]:
		x[Trips13.PARK_WHY] = "Waiting: test."
		var cmd := {"type": "any", "issuer": 0, "building_id": int(s.a.id)}
		cmd[key] = [int(x.id)] if key == "bunker_unit_ids" else (909989 if key == "trip_id" else int(x.id))
		t13.call("player_command", w, cmd)
		check(not x.has(Trips13.PARK_WHY), "a command naming it by %s ends its park wait" % key)
	w.sys_state.network13.trips.erase(909989)


## B-304 (orch round22): a hull driving TOWARD a spot never leaves it: it holds the spot (two G13 parkers never head for one spot), and a hull
## standing on a spot with a target on that spot still covers it. Driving elsewhere it gives the spot up.
func test_b304_a_hull_driving_toward_a_spot_never_leaves_it() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var f: Dictionary = s.src
	var ifv: Dictionary = s.ifv
	ifv.erase("uorder")
	var spot: Vector2 = ifv.ufp
	(f.vehicles as Array).erase(ifv)
	var x: Dictionary = (ifv as Dictionary).duplicate(true)
	x.id = 909986
	x.erase("uorder")
	x.ufp = Floor11.LIFT_LANDING + Vector2(0.0, 2.0)
	var y: Dictionary = (ifv as Dictionary).duplicate(true)
	y.id = 909987
	y.ufp = Floor11.LIFT_LANDING
	y.ufacing = Trips13.PARKED_FACING
	if not check(Trips13._box_gap(spot, Trips13.PARKED_FACING, Trips13._hull_half(x), y.ufp, y.ufacing, Trips13._hull_half(y)) >= 0.0, "fixture: y starts clear of the spot"):
		return
	y.uorder = {"type": "move", "floor_id": int(f.id), "target": spot, "path": [], "phase": "plan", Trips13.PARK_KEY: true}
	f.vehicles.append(y)
	check(not Trips13._spot_clear(f, x, spot, w), "a hull driving to the spot holds it")
	y.uorder = {"type": "move", "floor_id": int(f.id), "target": Floor11.LIFT_LANDING + Vector2(0.0, 0.5), "path": [], "phase": "plan"}
	check(Trips13._spot_clear(f, x, spot, w), "driving elsewhere (and clear of it) it does not")
	y.ufp = spot
	y.uorder = {"type": "move", "floor_id": int(f.id), "target": spot + Vector2(0.3, 0.0), "path": [], "phase": "plan"}
	check(not Trips13._spot_clear(f, x, spot, w), "on the spot with a target on it, it still covers the spot")
	x.uorder = {"type": "move", "floor_id": int(f.id), "target": spot, "path": [], "phase": "plan", Trips13.PARK_KEY: true}
	check(not Trips13._spot_clear(f, x, spot, w), "and it covers it for a parker (lower id) already driving there: it does not drive off it")


## B-304 (orch round22): a vehicle G13 moves off a floor in fit-out (FullFloor13._move_off) gets a checked park order (park13) for its bay
## on the other floor.
func test_b304_a_vehicle_moved_off_a_fit_out_floor_has_a_checked_park_order() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	FullFloor13._move_off(s.w, s.a, s.src)
	var sent := 0
	for v in [s.car, s.ifv]:
		var o: Dictionary = v.get("uorder", {})
		if int(o.get("floor_id", int(s.src.id))) != int(s.src.id):
			sent += 1
			check(bool(o.get(Trips13.PARK_KEY, false)), "%s: its move off is a checked park order" % v.def)
	check(sent > 0, "fixture: a vehicle is moved off")


## B-304 (orch round22; reva38's R38a with real reach): a borer whose job is over is sent home (Links13._send_home) to the spot a carrier is
## driving off; the player then stops the carrier there. The borer checks again and never drives into it.
func test_b304_a_borer_sent_home_never_drives_into_a_leaver_the_player_stopped() -> void:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var car := _find(a, CARRIER)
	var lev := _find(a, LEVIATHAN)
	var b3: Dictionary = a.understrike_floors[2]
	var pid := _portal_of(w, a)
	if not check(pid >= 0 and Floor11.floor_of(a, lev) == b3 and int(w.sys_state.network13.portals[pid].floor_id) == int(b3.id), "fixture: the Leviathan on B3, A's portal floor"):
		return
	(Floor11.floor_of(a, car).vehicles as Array).erase(car)
	car.ufloor = int(b3.id)
	var eye: Vector2 = Links13.eye(w, pid)
	lev.erase("uorder")
	lev.ufp = eye   # its bore is over: it stands at the portal eye
	lev.ufacing = Trips13.PARKED_FACING
	var t := Trips13._park_try(a, b3, lev, w)
	if not check(t != Vector2.INF and t.distance_to(eye) > 1.0, "fixture: a spot for it off the eye (%s)" % str(t)):
		return
	car.ufp = t
	car.ufacing = Trips13.PARKED_FACING
	var away := Floor11.LIFT_LANDING
	for cand in [Floor11.LIFT_LANDING, t + Vector2(0.0, 6.0), t + Vector2(0.0, -6.0), t + Vector2(10.0, 0.0), t + Vector2(-10.0, 0.0)]:
		if Trips13._box_gap(t, Trips13.PARKED_FACING, Trips13._hull_half(lev), cand, Trips13.PARKED_FACING, Trips13._hull_half(car)) >= 0.0:
			away = cand
			break
	car.uorder = {"type": "move", "floor_id": int(b3.id), "target": away, "path": [], "phase": "plan"}
	b3.vehicles.append(car)
	Links13._send_home(w, pid, int(lev.id))
	if not check((lev.get("uorder", {}).get("target", eye) as Vector2).distance_to(t) < 0.01, "reach: _send_home sends it to the spot the carrier drives off (%s)" % str(lev.get("uorder", {}).get("target"))):
		return
	_player_order(w, a, car, "stop", b3)
	w.step()
	var worst := INF
	for i in 300:
		w.step()
		worst = minf(worst, Trips13._box_gap(lev.ufp, float(lev.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(lev), car.ufp,
			float(car.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(car)))
	check(worst >= 0.0, "the borer never drives into the stopped carrier (worst gap %.2f)" % worst)


## B-304 (orch round22): a trip that ends in its bunker (_to_bay) gives a two-bay vehicle the two-bay spot only while no hull stands on or
## drives to it: of two Leviathans the second waits, saying why; the order is a checked park order (park13).
func test_b304_two_two_bay_vehicles_are_never_given_the_two_bay_spot() -> void:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[int(ids[0])]
	w.step()
	var lev := _find(a, LEVIATHAN)
	var b3: Dictionary = a.understrike_floors[2]
	var pid := _portal_of(w, a)
	if not check(pid >= 0 and Floor11.floor_of(a, lev) == b3 and Floor11.bay_points(b3) == Floor11.BAYS, "fixture: the Leviathan on B3, G12's two bays"):
		return
	var two := Trips13._two_bay_spot()
	(b3.vehicles as Array).erase(lev)
	lev.erase("uorder")
	var lev2: Dictionary = (lev as Dictionary).duplicate(true)
	lev2.id = w._new_id()
	lev2.ufacing = Trips13.PARKED_FACING
	var placed := false
	for cand in [Floor11.LIFT_LANDING, two + Vector2(0.0, 7.0), two + Vector2(0.0, -7.0), two + Vector2(12.0, 0.0), two + Vector2(-12.0, 0.0)]:
		if Trips13._box_gap(two, Trips13.PARKED_FACING, Trips13._hull_half(lev), cand, Trips13.PARKED_FACING, Trips13._hull_half(lev2)) >= 0.0:
			lev2.ufp = cand
			placed = true
			break
	if not check(placed, "fixture: the first Leviathan starts clear of the two-bay spot"):
		return
	lev2.uorder = {"type": "move", "floor_id": int(b3.id), "target": two, "path": [], "phase": "plan", Trips13.PARK_KEY: true}
	b3.vehicles.append(lev2)
	var trip := {"id": w._new_id(), "kind": "vehicle", "unit": lev, "unit_id": int(lev.id), "owner": 0, "from": int(ids[1]), "to": int(a.id),
		"portal": pid, "phase": "in_link", "reserve": {"entrance": int(a.id), "floor_id": int(b3.id), "bays": 2}, "reason": ""}
	w.sys_state.network13.trips[int(trip.id)] = trip
	Trips13._to_bay(w, trip, a, b3, pid)
	w.sys_state.network13.trips.erase(int(trip.id))
	var got: Dictionary = trip.get("pend", lev.get("uorder", {}))
	check((got.get("target", two) as Vector2).distance_to(two) > 0.5, "the second is never given the spot the first drives to (target %s)" % str(got.get("target")))
	check(lev.has(Trips13.PARK_WHY), "it waits saying why")
	check(bool(got.get(Trips13.PARK_KEY, false)), "its order is a checked park order (park13)")
	lev2.ufp = two
	lev2.erase("uorder")
	check(Trips13._park_try(a, b3, lev, w).distance_to(two) > 0.5, "a Leviathan standing there: the spot is never given either")


## B-304 (orch round22): a vehicle that would leave its floor over the arrival bays drives on (_drive_on) to another floor with a checked
## park order (park13), so its spot there is checked again once it is on that floor.
func test_b304_a_drive_on_to_another_floor_is_a_checked_park_order() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var f: Dictionary = s.src
	var car: Dictionary = s.car
	var home := {}
	for fl in a.understrike_floors:
		if int(fl.id) != int(f.id) and Understrike.sector_operational(fl) and FullFloor13.fits(fl, 1):
			home = fl
			break
	var n := 0
	while not Trips13._over_full(f) and n < 12:
		var d: Dictionary = (car as Dictionary).duplicate(true)
		d.id = 909900 + n
		d.ufp = Vector2(2.0 + n, 9.0)
		d.erase("uorder")
		f.vehicles.append(d)
		n += 1
	if not check(not home.is_empty() and Trips13._over_full(f), "fixture: another floor with room, and this one over its arrival bays"):
		return
	var trip := {"id": w._new_id(), "kind": "vehicle", "unit_id": int(car.id), "portal": _portal_of(w, a), "home": int(home.id)}
	car.erase("uorder")
	Trips13._drive_on(w, trip, a, car)
	var o: Dictionary = car.get("uorder", {})
	if not check(int(o.get("floor_id", int(f.id))) != int(f.id), "fixture: it drives on to another floor (%s)" % str(o)):
		return
	check(bool(o.get(Trips13.PARK_KEY, false)), "the drive on is a checked park order (park13)")


## B-304 (orch round22): a checked park order to a spot on another floor (a drive on, a trip to a bay on another floor) is checked on that
## floor only: a hull standing at the same place on the floor it leaves never stops it.
func test_b304_a_spot_on_another_floor_is_checked_only_there() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var other := {}
	for fl in a.understrike_floors:
		if int(fl.id) != int(s.src.id):
			other = fl
			break
	ifv.erase("uorder")
	car.uorder = {"type": "move", "floor_id": int(other.id), "target": ifv.ufp, "path": [], "phase": "plan", Trips13.PARK_KEY: true}
	Trips13.retry_parks(s.w, a)
	check((car.uorder.target as Vector2).distance_to(ifv.ufp) < 0.01 and not car.has(Trips13.PARK_WHY), "its spot on the other floor is not checked against this floor's hulls (order %s)" % str(car.uorder))


## dbg40 (MUB, B-237 design point b): the pose a passenger had where it was loaded means nothing on the floor it is set down on. Its
## old pose is the floor's first run of bays (the other vehicles moved to B3; the bay it keeps is the last), and its carrier stands right there, driving off it (a move order away):
## a spot that hull drives off counts as clear (B-298), so only the old pose itself being left out keeps the passenger off its carrier.
func test_dbg40_a_passenger_is_set_down_off_its_old_pose_and_clear_of_every_hull() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var src: Dictionary = s.src
	var pts := FullFloor13.bay_points(src)
	var n := FullFloor13._size(ifv)
	var off: Dictionary = s.a.understrike_floors[2]   # the other vehicles on its floor are parked on B3: the runs before the last are free
	for v in (src.vehicles as Array).duplicate():
		if not is_same(v, car) and not is_same(v, ifv):
			(src.vehicles as Array).erase(v)
			off.vehicles.append(v)
			v.ufloor = int(off.id)
	check(pts.size() >= 2 * n, "fixture: its floor has a run of bays after the first")
	var old := FullFloor13._run_spot(pts, 0, n)   # not the bay it keeps (G12 _assign: the last): set down off a run, that one is its own
	ifv.ufp = old
	ifv.ufacing = Trips13.PARKED_FACING
	check(not Trips13.on_landing(ifv, old), "fixture: the old pose %s is off the lift landing" % str(old))
	Trips13._board(w, a, car, int(ifv.id))
	if not check(is_same(Trips13.passenger_of(car), ifv), "fixture: the IFV is aboard"):
		return
	car.ufp = old
	car.ufacing = Trips13.PARKED_FACING
	car.uorder = {"type": "move", "floor_id": int(src.id), "target": Vector2(14.5, 6.0), "path": [], "phase": "plan"}
	var on := Trips13._box_gap(old, Trips13.PARKED_FACING, Trips13._hull_half(ifv), car.ufp, float(car.ufacing), Trips13._hull_half(car))
	check(on < 0.0, "fixture: the old pose is on the carrier (gap %.3f)" % on)
	for v in src.vehicles:
		if not is_same(v, car):
			check(Trips13._box_gap(old, Trips13.PARKED_FACING, Trips13._hull_half(ifv), v.ufp, float(v.get("ufacing", Trips13.PARKED_FACING)),
				Trips13._hull_half(v)) >= 0.0, "fixture: the old pose is clear of %s" % _name_of(v))
	if not check(Trips13._unboard(w, a, car), "set down: the bay it keeps is free"):
		return
	check(Floor11.floor_of(a, ifv) == src, "set down on its carrier's floor")
	check((ifv.ufp as Vector2).distance_to(old) >= 0.01, "never set down at its old pose (at %s, old %s)" % [str(ifv.ufp), str(old)])
	for v in src.vehicles:
		if not is_same(v, ifv) and v.has("ufp"):
			var gap := Trips13._box_gap(ifv.ufp, float(ifv.get("ufacing", 0.0)), Trips13._hull_half(ifv), v.ufp,
				float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v))
			check(gap >= 0.0, "set down clear of %s%s (at %s, gap %.3f)" % [_name_of(v), " (its carrier)" if is_same(v, car) else "", str(ifv.ufp), gap])


## dbg40 (Mc3, orch answer carrier.trip_spot_check): a carrier driving home to its bay has that spot re-checked every tick by its trip. A
## real sequence: the Atlas held in the portal lane is ordered onto the hall's first bay; the trip goes on; once the carrier comes home and
## drives to its own bay, the player orders the Atlas onto that bay and it stands there before the carrier arrives. The carrier never
## touches it, and ends its trip at a clear spot (another bay), or waits with the vehicle named.
func test_dbg40_a_hull_moved_onto_the_bay_a_carrier_drives_to_is_never_driven_onto() -> void:
	var w := make_world({"network13": true})
	var s := _held_in_lane(w)
	if s.is_empty():
		return
	var hall: Dictionary = s.a.understrike_floors[0]
	var first: Vector2 = Floor11.bay_points(hall)[0]
	_move_blocker(w, s, first)
	var target := Vector2.INF
	var stood := -1
	var worst := INF
	var ended := false
	var reason := ""
	for i in 5000:
		w.step()
		var t: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if t.is_empty():
			ended = true
			break
		reason = String(t.get("reason", ""))
		worst = minf(worst, _pose_gap(s.a, s.carrier))   # B-238: its pose alone (a way given through a hull that came to rest stays given for up to ROUTE_RETRY ticks)
		var o: Dictionary = s.carrier.get("uorder", {})
		if target == Vector2.INF and int(o.get("net13_trip", -1)) == int(s.ship.trip) and bool(o.get(Trips13.PARK_KEY, false)) \
				and int(o.get("floor_id", -1)) == int(hall.id) and Floor11.floor_of(s.a, s.carrier) == hall and o.get("target") is Vector2 \
				and (o.target as Vector2).distance_to(first) > 1.0 and not Trips13._moving(s.blocker):
			target = o.target
			_move_blocker(w, s, target)
		if target != Vector2.INF and stood < 0 and not Trips13._moving(s.blocker) and Trips13._box_gap(target, Trips13.PARKED_FACING,
				Trips13._hull_half(s.carrier), s.blocker.ufp, float(s.blocker.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(s.blocker)) < 0.0:
			stood = w.tick
	if not check(target != Vector2.INF, "fixture: the carrier came home and drove to its bay"):
		return
	check(stood >= 0, "fixture: the Atlas came to rest over the carrier's bay %s before the trip ended (at %s)" % [str(target), str(s.blocker.ufp)])
	check(worst >= 0.0, "the carrier never touches a hull (least gap %.3f)" % worst)
	var end := Trips13._box_gap(s.carrier.ufp, float(s.carrier.get("ufacing", 0.0)), Trips13._hull_half(s.carrier), s.blocker.ufp,
		float(s.blocker.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(s.blocker))
	check(end >= 0.0, "the carrier stands clear of the Atlas (gap %.3f at %s)" % [end, str(s.carrier.ufp)])
	check(ended or reason.contains(_name_of(s.blocker)), "it ends its trip at another clear spot or waits with the Atlas named (ended %s, at %s, reason '%s')" \
		% [str(ended), str(s.carrier.ufp), reason])
	if ended:
		check((s.carrier.ufp as Vector2).distance_to(target) >= 0.01, "it ends off the bay the Atlas took (at %s)" % str(s.carrier.ufp))


## s2-dbg42 (orch round24.overlap_class (2), handover.dbg40 item 2): an instant set-down tests against where hulls stand NOW. The carrier
## stands on the very bay its passenger would be given, with a move order away (a hull driving off: B-298 counts it clear for a parker that
## drives there later, never for a set-down this tick). HEAD set the IFV down on its own carrier (gap -1.000).
func test_dbg42_a_passenger_is_never_set_down_on_a_hull_driving_off_its_spot() -> void:
	var s := _b262()
	if not check(not s.is_empty(), "fixture"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.a
	var car: Dictionary = s.car
	var ifv: Dictionary = s.ifv
	var src: Dictionary = s.src
	var off: Dictionary = s.a.understrike_floors[2]
	for v in (src.vehicles as Array).duplicate():
		if not is_same(v, car) and not is_same(v, ifv):
			(src.vehicles as Array).erase(v)
			off.vehicles.append(v)
			v.ufloor = int(off.id)
	Trips13._board(w, a, car, int(ifv.id))
	if not check(is_same(Trips13.passenger_of(car), ifv), "fixture: the IFV is aboard"):
		return
	ifv.ufp = Vector2(-99, -99)   # as _unboard asks: off the floor while its spot is chosen
	src.vehicles.append(ifv)
	var kept := Trips13._park_try(a, src, ifv, w)
	(src.vehicles as Array).erase(ifv)
	ifv.erase("ufp")
	if not check(kept != Vector2.INF, "fixture: with its carrier elsewhere it has a spot (%s)" % str(kept)):
		return
	car.ufp = kept
	car.uorder = {"type": "move", "floor_id": int(src.id), "target": kept + Vector2(0.0, 4.0), "path": [], "phase": "plan"}
	check(Trips13._drives_off(car), "fixture: the carrier drives off that spot (a move order away)")
	var done := Trips13._unboard(w, a, car)
	if not done:
		check(not (src.vehicles as Array).has(ifv), "with no clear spot it stays aboard")
		return
	for v in src.vehicles:
		if not is_same(v, ifv) and v.has("ufp"):
			var gap := Trips13._box_gap(ifv.ufp, float(ifv.get("ufacing", 0.0)), Trips13._hull_half(ifv), v.ufp,
				float(v.get("ufacing", Trips13.PARKED_FACING)), Trips13._hull_half(v))
			check(gap >= 0.0, "set down clear of %s%s where it stands now (at %s, gap %.3f)" % [_name_of(v), " (its carrier)" if is_same(v, car) else "", str(ifv.ufp), gap])


## s2-dbg42 (Mc3, orch carrier.trip_spot_check): what the trip's _park_blocked re-check adds over _way_spoiled is a hull still DRIVING to
## the carrier's bay (a still hull on it spoils the way the carrier was given, which ends there; a driving one is in no still list). The dbg40
## sequence; the Atlas is ordered onto the carrier's bay from more than 3 tiles away. Once its hull, still driving, covers the bay, the
## carrier's trip chooses its way and bay again (_park_blocked: a hull that has not given the spot up), before the Atlas comes to rest there.
func test_dbg42_a_carrier_chooses_again_while_a_hull_is_still_driving_to_its_bay() -> void:
	var w := make_world({"network13": true})
	var s := _held_in_lane(w)
	if s.is_empty():
		return
	var hall: Dictionary = s.a.understrike_floors[0]
	var first: Vector2 = Floor11.bay_points(hall)[0]
	_move_blocker(w, s, first)
	var target := Vector2.INF
	var sent := -1
	var chose := -1
	var rest := -1
	for i in 5000:
		w.step()
		var t: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if t.is_empty():
			break
		var o: Dictionary = s.carrier.get("uorder", {})
		if target == Vector2.INF and int(o.get("net13_trip", -1)) == int(s.ship.trip) and bool(o.get(Trips13.PARK_KEY, false)) \
				and int(o.get("floor_id", -1)) == int(hall.id) and Floor11.floor_of(s.a, s.carrier) == hall and o.get("target") is Vector2 \
				and (o.target as Vector2).distance_to(first) > 1.0 and not Trips13._moving(s.blocker) \
				and (s.blocker.ufp as Vector2).distance_to(o.target) > 3.0:
			target = o.target
			_move_blocker(w, s, target)
			sent = w.tick
			continue
		if sent >= 0 and rest < 0 and not Trips13._moving(s.blocker):
			rest = w.tick
		if sent >= 0 and chose < 0 and (int(t.get("replan_at", -1)) > sent or not (o.get("target") is Vector2 and (o.target as Vector2).distance_to(target) < 0.01)):
			chose = w.tick
		if rest >= 0 and chose >= 0:
			break
	if not check(sent >= 0, "fixture: the carrier came home and drove to its bay, the Atlas sent there from more than 3 tiles"):
		return
	check(chose >= 0 and (rest < 0 or chose < rest), "its trip chose again while the Atlas still drove to the bay (sent t%d, chose t%d, at rest t%d)" % [sent, chose, rest])


## s2-dbg46: three older checks the round24 step guard now covers too, each on its own. `_b262` with only the carrier and the IFV on their floor.
func _b262_alone() -> Dictionary:
	var s := _b262()
	if s.is_empty():
		return s
	var off: Dictionary = s.a.understrike_floors[2]
	for v in (s.src.vehicles as Array).duplicate():
		if not is_same(v, s.car) and not is_same(v, s.ifv):
			(s.src.vehicles as Array).erase(v)
			off.vehicles.append(v)
			v.ufloor = int(off.id)
	return s


## MUB (_unboard): the pose a passenger had where it was loaded does not choose its bay, also when that pose is a free bay: it is set down where
## a twin with no pose on this floor is.
func test_dbg46_a_passengers_old_pose_never_chooses_its_bay() -> void:
	var spots: Array = []
	for old_bay in [true, false]:
		var s := _b262_alone()
		if not check(not s.is_empty(), "fixture"):
			return
		var ifv: Dictionary = s.ifv
		var old := FullFloor13._run_spot(FullFloor13.bay_points(s.src), 0, FullFloor13._size(ifv))
		ifv.ufp = old if old_bay else Vector2(-40.0, -40.0)
		Trips13._board(s.w, s.a, s.car, int(ifv.id))
		if not check(is_same(Trips13.passenger_of(s.car), ifv) and Trips13._unboard(s.w, s.a, s.car), "aboard, and set down again"):
			return
		spots.append(ifv.ufp)
		check((ifv.ufp as Vector2).distance_to(old) >= 0.01, "fixture: the bay it is given is not the old one (%s)" % str(ifv.ufp))
	check((spots[0] as Vector2).distance_to(spots[1]) < 0.01, "one bay, whatever its old pose (%s)" % str(spots))


## MWH (make_landing_way): a vehicle on Hold that covers a part of the lift landing is passed over, and the idle one that covers the rest makes way.
func test_dbg46_a_hold_at_the_landing_does_not_keep_an_idle_one_from_making_way() -> void:
	var s := _b262_alone()
	if not check(not s.is_empty(), "fixture"):
		return
	var a: Dictionary = s.a
	var floor: Dictionary = s.src
	var rider: Dictionary = s.ifv
	(floor.vehicles as Array).clear()
	a.understrike_floors[2].vehicles = [rider]   # it rides up from there
	rider.ufloor = int(a.understrike_floors[2].id)
	var held := Understrike.park_practice_vehicle(s.w, a, floor, "a_old_tank")
	var idle := Understrike.park_practice_vehicle(s.w, a, floor, "a_old_tank")
	if not check(not held.is_empty() and not idle.is_empty(), "fixture: two tanks"):
		return
	held.uorder = {"type": "hold"}
	idle.erase("uorder")
	held.ufacing = 0.0
	idle.ufacing = 0.0
	var pts: Array = []
	for j in Trips13.LANDING_SPOTS:
		pts.append(Floor11._landing({"id": int(rider.id) + j}, "lift"))
	var found := false
	for k in 900:
		held.ufp = Floor11.LIFT_LANDING + Vector2(-2.0 + 0.25 * float(k % 30 % 15), -2.0 + 0.25 * float(k / 30 % 15))
		for m in 225:
			idle.ufp = Floor11.LIFT_LANDING + Vector2(-2.0 + 0.3 * float(m % 15), -2.0 + 0.3 * float(m / 15))
			if Trips13._hull_room([held.ufp], [idle], held) >= 0.0 and pts.any(func(p): return Trips13._hull_room([p], [held], rider) < 0.0) \
					and pts.any(func(p): return Trips13._hull_room([p], [held], rider) >= 0.0) and pts.all(func(p): return Trips13._hull_room([p], [held, idle], rider) < 0.0) \
					and Trips13._way_spot(a, floor, idle, Trips13._hulls(floor, rider, s.w), pts, rider, s.w) != Vector2.INF \
					and Trips13._way_spot(a, floor, held, Trips13._hulls(floor, rider, s.w), pts, rider, s.w) != Vector2.INF:
				found = true
				break
		if found:
			break
	if not check(found and (floor.vehicles as Array).find(held) < (floor.vehicles as Array).find(idle), "fixture: together they cover the landing, either could clear it, the one on Hold comes first"):
		return
	Trips13.make_landing_way(s.w, a, floor, [int(rider.id)])
	check_eq(held.uorder, {"type": "hold"}, "the one on Hold keeps its order")
	check(bool(idle.get("uorder", {}).get(Trips13.WAY_KEY, false)), "the idle one makes way (%s)" % str(idle.get("uorder", {})))


## M304claim (_park_try, B-304): a bay that is free by count but covered by a hull standing across it is never given.
func test_dbg46_a_bay_free_by_count_but_covered_is_never_given() -> void:
	var s := _b262_alone()
	if not check(not s.is_empty(), "fixture"):
		return
	var floor: Dictionary = s.src
	var ifv: Dictionary = s.ifv
	var car: Dictionary = s.car
	ifv.ufp = Vector2(14.5, 6.0)
	ifv.erase("uorder")
	car.uorder = {"type": "hold"}
	var hit := 0
	for bay in FullFloor13.bay_points(floor):
		for k in 49:
			car.ufp = (bay as Vector2) + Vector2(-1.8 + 0.6 * float(k % 7), -1.8 + 0.6 * float(k / 7))
			var claim := FullFloor13.claim_spot(s.a, floor, ifv)
			if claim == Vector2.INF or Trips13._spot_clear(floor, ifv, claim, s.w):
				continue
			hit += 1
			var got := Trips13._park_try(s.a, floor, ifv, s.w)
			if not check(got == Vector2.INF or Trips13._spot_clear(floor, ifv, got, s.w), "the carrier at %s: given %s, which it covers" % [str(car.ufp), str(got)]):
				return
	check(hit > 0, "fixture: some place of the carrier covers the bay the count gives (%d)" % hit)
