extends RefCounted
## G13 "send this vehicle to bunker B" trips (LOG-01v, LOG-02a; CONTRACTS C4, C5, C7, C8, A6, A7, A9, A10, A15, A16, R11).
## One order: the vehicle drives on its floor (lift included) to the portal's eye, rides the link inside `trip.unit`,
## leaves at the far eye and drives to a bay reserved for it at send. Cuts, captures and lost bunkers stop it, turn it
## back, reroute it or park it with a plain reason; it is counted once in every phase (Network13.count_check).
## Phases: to_portal (unit in a floor's `vehicles`), in_link / held / returning / at_portal (unit in `trip.unit`),
## to_bay (unit in the destination's `vehicles`). `trip.portal` is the portal the current leg starts from: a trip whose
## `dir` points away from it is heading out (in_link), toward it coming back (returning).
## Work per tick grows only with active trips; routing runs on events, retries every 20 ticks (tick % 20 == id % 20).
## Calls back into G13 through SimWorld.Network13 (no cyclic preload).

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")

const KEY := "network13"
const RECHECK_TICKS := 20
const EYE_REACH := 0.75
const LINK_PHASES := ["in_link", "held", "returning"]   # the unit is inside a link (counts against LINK_CAPACITY)
const EMERGE_CLEAR := 0.8   # tiles from the eye to the ring's plane (Content13 portal bay.y)
const TURN_DEG := 130.0     # degrees a second for a one-bay vehicle; bigger machines turn slower (turn_rate)
const LEAD_TICKS := 4       # ticks of drive kept as slack at each end of the ring drive: a view that draws every 3rd tick still sees the vehicle whole behind the wall
## Tiles from a vehicle's centre to its outer end as drawn (the widest picture extent beside its anchor over the four facings; measured from
## the sprites with RUN/tmp/fx5/size.gd). It includes the half width, so the run it gives is a little long, never short.
const HALF_LEN := {"a_mb_atlas": 2.35, "a_mb_leviathan": 3.7, "ifv": 0.95, "a_mb_delver": 2.2, "a_mb_badger": 1.25, "a_mb_striker": 1.55,
	"a_mb_watchdog": 1.55, "a_mb_ironclad": 2.2, "a_mb_titan": 2.0, "a_mb_wraith": 1.3, "a_mb_needle": 1.15, "a_mb_viper": 1.15, "a_mb_phantom": 1.8,
	"mbt": 1.1, "logistics_truck": 0.95, "a_old_tank": 1.0, "a_apc": 0.95, "a_cg_apc": 2.1}
const CAUSE_WORDS := {"cave_in": "cave-in", "damage": "collapse"}
const TRAPPED_WORDS := "Both ends of the tunnel are in enemy hands."   # A23


static func _net(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _rule(k: String) -> int:
	return int(Content13.rule(k))


static func _usable(w: SimWorld, link: Dictionary) -> bool:
	return SimWorld.Network13.Links13.usable(w, link)


static func _name(w: SimWorld, entrance_id: int) -> String:
	return SimWorld.Network13.bunker_name(w, entrance_id)


# ---------------------------------------------------------------- geometry
static func _portal_entrance(w: SimWorld, portal_id: int) -> Dictionary:
	var portal: Dictionary = _net(w).portals.get(portal_id, {})
	return {} if portal.is_empty() else w.entities.get(int(portal.bunker), {})


static func _portal_floor(w: SimWorld, portal_id: int) -> Dictionary:
	var entrance := _portal_entrance(w, portal_id)
	return {} if entrance.is_empty() else U._floor(entrance, int(_net(w).portals[portal_id].floor_id))


## "B3": the floor's place in its bunker.
static func _b(entrance: Dictionary, floor_id: int) -> String:
	return "B%d" % (Floor11.floor_index(entrance, floor_id) + 1)


## The end of `link` that stands in bunker `bunker_id`, or -1.
static func _end_at(w: SimWorld, link: Dictionary, bunker_id: int) -> int:
	for end in [int(link.a), int(link.b)]:
		if int(_net(w).portals.get(end, {}).get("bunker", -1)) == bunker_id:
			return end
	return -1


static func _other_end(link: Dictionary, portal_id: int) -> int:
	return int(link.b) if portal_id == int(link.a) else int(link.a)


## The portal the trip is driving toward inside its link.
static func _far_end(trip: Dictionary, link: Dictionary) -> int:
	return int(link.b) if int(trip.dir) > 0 else int(link.a)


static func _heading_out(trip: Dictionary, link: Dictionary) -> bool:
	return (int(trip.portal) == int(link.a)) == (int(trip.dir) > 0)


## A cut at tile `at` lies ahead of the trip (C7); a unit inside the cut cell is ahead too.
static func _ahead(trip: Dictionary, at: int) -> bool:
	return (int(trip.dir) > 0 and int(trip.pos) < (at + 1) * 1000) or (int(trip.dir) < 0 and int(trip.pos) > at * 1000)


static func _cut_ahead(trip: Dictionary, link: Dictionary) -> bool:
	return link.has("cut") and _ahead(trip, int(link.cut.at))   # R16: link.cut is the truth, whatever the state says (severed, re-bored)


static func _cut_reason(link: Dictionary) -> String:
	var cause := String(link.get("cut", {}).get("cause", ""))
	return "Stopped: the link is blocked ahead (%s). Waiting." % String(CAUSE_WORDS.get(cause, cause.replace("_", " ")))


## Trips inside the link (LINK_CAPACITY).
static func _link_load(w: SimWorld, link_id: int) -> int:
	var n := 0
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var trip: Dictionary = trips[id]
		if String(trip.phase) in LINK_PHASES and _leg_link(trip) == link_id:
			n += 1
	return n


static func _leg_link(trip: Dictionary) -> int:
	var route: Array = trip.get("route", [])
	var leg := int(trip.get("leg", 0))
	return int(route[leg]) if leg >= 0 and leg < route.size() else -1


## The link is open to side fid: usable (A9) and its bunkers are fid's.
static func _open_for(w: SimWorld, link: Dictionary, fid: int) -> bool:
	if not _usable(w, link):
		return false
	return int(_portal_entrance(w, int(link.a)).get("owner", -1)) == fid


## A23 (B-036): the trip's unit is in a link and neither end bunker is its side's any more. It stands still, holds no bay and counts once for
## its own side, as a vehicle stored in a captured bunker does (population by unit owner, no effect on defeat, which looks at HQs only).
static func trapped(w: SimWorld, trip: Dictionary, link: Dictionary) -> bool:
	if link.is_empty():
		return false
	for end in [int(link.a), int(link.b)]:
		var entrance := _portal_entrance(w, end)
		if entrance.is_empty() or int(entrance.owner) == int(trip.owner):
			return false
	return true


## TRAPPED_WORDS when trip `trip_id` of side `fid` is trapped, else "" (Network13.validate_command: a cancel is refused with the true reason).
static func trapped_reason(w: SimWorld, trip_id: int, fid: int) -> String:
	var trip: Dictionary = _net(w).trips.get(trip_id, {})
	if trip.is_empty() or int(trip.owner) != fid or not (String(trip.phase) in LINK_PHASES or String(trip.phase) == "at_portal"):
		return ""
	return TRAPPED_WORDS if trapped(w, trip, _net(w).links.get(_leg_link(trip), {})) else ""


## Stand still in the link, saying why once, with no bay kept at the destination.
static func _stand_trapped(w: SimWorld, trip: Dictionary) -> void:
	trip.trapped = true
	trip.phase = "held"
	trip.wait_until = w.tick + _rule("CUT_WAIT_TICKS")
	_release(w, trip)
	_say(w, trip, TRAPPED_WORDS)


## An end is ours again: drive to it, the destination first when both are (the old rules then settle it).
static func _leave_trapped(w: SimWorld, trip: Dictionary, link: Dictionary) -> void:
	trip.erase("trapped")
	var own := [int(link.a), int(link.b)].filter(func(end): return int(_portal_entrance(w, end).get("owner", -1)) == int(trip.owner))
	var end: int = own[0] if own.size() == 1 else _far_end(trip, link)
	trip.dir = 1 if end == int(link.b) else -1
	trip.phase = "in_link" if _heading_out(trip, link) else "returning"
	_say(w, trip, "")


## The trip's bunker for events: where its current leg starts, else where it was sent from.
static func _where(w: SimWorld, trip: Dictionary) -> int:
	if String(trip.phase) == "to_bay":
		return int(trip.to)
	var portal: Dictionary = _net(w).portals.get(int(trip.get("portal", -1)), {})
	return int(portal.bunker) if not portal.is_empty() else int(trip.from)


static func _def(unit: Dictionary) -> Dictionary:
	return Content.unit(String(unit.def))


static func _bays(unit: Dictionary) -> int:
	return int(_def(unit).get("understrike_bays", 1))


static func _lift_ok(unit: Dictionary) -> bool:
	return not bool(_def(unit).get("understrike_no_lift", false))


static func _unit_name(unit: Dictionary) -> String:
	return String(_def(unit).get("name", unit.get("def", "vehicle")))


# ---------------------------------------------------------------- routing (C7)
## Cheapest route over usable links from bunker `from` to bunker `to`: [link_id, ...]; [] when there is none.
## Dijkstra on bunkers, cost = sum of lengths, ties broken by the sorted list of link ids.
static func find_route(w: SimWorld, from: int, to: int) -> Array:
	if from == to:
		return []
	var net := _net(w)
	var edges := {}
	for lid in _sorted(net.links):
		var link: Dictionary = net.links[lid]
		if not _usable(w, link):
			continue
		var ba := int(net.portals[int(link.a)].bunker)
		var bb := int(net.portals[int(link.b)].bunker)
		for pair in [[ba, bb], [bb, ba]]:
			if not edges.has(pair[0]):
				edges[pair[0]] = []
			edges[pair[0]].append([int(lid), int(pair[1]), int(link.length)])
	var best := {from: {"cost": 0, "path": []}}
	var done := {}
	while true:
		var node := -1
		for b in _sorted(best):
			if not done.has(b) and (node < 0 or _better(best[b], best[node])):
				node = int(b)
		if node < 0:
			return []
		if node == to:
			return best[to].path
		done[node] = true
		for e in edges.get(node, []):
			if done.has(e[1]):
				continue
			var cand := {"cost": int(best[node].cost) + int(e[2]), "path": (best[node].path as Array) + [e[0]]}
			if not best.has(e[1]) or _better(cand, best[e[1]]):
				best[e[1]] = cand
	return []


static func _better(x: Dictionary, y: Dictionary) -> bool:
	if int(x.cost) != int(y.cost):
		return int(x.cost) < int(y.cost)
	var px: Array = (x.path as Array).duplicate()
	var py: Array = (y.path as Array).duplicate()
	px.sort()
	py.sort()
	for i in mini(px.size(), py.size()):
		if int(px[i]) != int(py[i]):
			return int(px[i]) < int(py[i])
	return px.size() < py.size()


## The portal where `route`, started in bunker `from`, comes out at its end.
static func _last_portal(w: SimWorld, from: int, route: Array) -> int:
	var net := _net(w)
	var here := from
	var out := -1
	for lid in route:
		var link: Dictionary = net.links[int(lid)]
		out = _other_end(link, _end_at(w, link, here))
		here = int(net.portals[out].bunker)
	return out


# ---------------------------------------------------------------- bays (R11, A6, A15)
## The floor of `entrance` a vehicle of `bays` parks on: the arrival portal floor first, then the other floors by depth
## (a machine that cannot use the lift: the portal floor only). {} when none has room.
static func _pick_bay(entrance: Dictionary, portal_floor_id: int, bays: int, lift_ok: bool) -> Dictionary:
	var order: Array = []
	var first := U._floor(entrance, portal_floor_id)
	if not first.is_empty():
		order.append(first)
	if lift_ok:
		for floor in entrance.get("understrike_floors", []):
			if int(floor.id) != portal_floor_id:
				order.append(floor)
	for floor in order:
		if not U.sector_operational(floor) or floor.has("raid"):
			continue
		if U.bays_used(floor) + Floor11.reserved_bays(floor) + bays <= Floor11.arrival_bays(floor):
			return floor
	return {}


## Hold `bays` on `floor` for this trip. Refuses (false) unless the bays are really free (A6).
static func _reserve(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, bays: int) -> bool:
	if U.bays_used(floor) + Floor11.reserved_bays(floor) + bays > Floor11.arrival_bays(floor):
		return false
	if not floor.has("net13_reserved"):
		floor.net13_reserved = {}
	floor.net13_reserved[int(trip.id)] = bays
	trip.reserve = {"entrance": int(entrance.id), "floor_id": int(floor.id), "bays": bays}
	U._track(w, entrance)
	return true


static func _release(w: SimWorld, trip: Dictionary, entrance: Dictionary = {}) -> void:
	var r: Dictionary = trip.get("reserve", {})
	if r.is_empty():
		return
	var owner_entrance: Dictionary = entrance if not entrance.is_empty() and int(entrance.id) == int(r.entrance) \
		else w.entities.get(int(r.entrance), {})
	var floor := U._floor(owner_entrance, int(r.floor_id)) if not owner_entrance.is_empty() else {}
	if floor.has("net13_reserved"):
		floor.net13_reserved.erase(int(trip.id))
		if (floor.net13_reserved as Dictionary).is_empty():
			floor.erase("net13_reserved")
	trip.reserve = {}


## The trip holds a bay at its destination that fits a route from `here` (a no-lift machine only on the arrival
## portal floor); else it takes one. False (no reservation left) when none is free.
static func _ensure_bay(w: SimWorld, trip: Dictionary, unit: Dictionary, here: int, route: Array) -> bool:
	var dest: Dictionary = w.entities.get(int(trip.to), {})
	if dest.is_empty():
		_release(w, trip)
		return false
	var arrive_floor := int(_net(w).portals[_last_portal(w, here, route)].floor_id)
	var r: Dictionary = trip.get("reserve", {})
	if not r.is_empty() and int(r.entrance) == int(trip.to) and (_lift_ok(unit) or int(r.floor_id) == arrive_floor):
		return true
	_release(w, trip)
	var floor := _pick_bay(dest, arrive_floor, _bays(unit), _lift_ok(unit))
	return not floor.is_empty() and _reserve(w, trip, dest, floor, _bays(unit))


# ---------------------------------------------------------------- commands (C5, A10, R11)
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if String(cmd.type) == "network13_cancel_trip":
		return _cancel_error(w, cmd, entrance)
	return _send_error(w, cmd, entrance)


static func _send_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var net := _net(w)
	var vid := int(cmd.get("vehicle_id", -1))
	var unit := Floor11.find_unit(entrance, vid)
	var floor := Floor11.floor_of(entrance, unit) if not unit.is_empty() else {}
	if unit.is_empty() or floor.is_empty() or not Floor11.is_vehicle(entrance, unit) or _in_lift(entrance, vid):
		return "Choose a parked vehicle."
	if not SimWorld.Network13.trip_of(w, vid).is_empty():
		return "This vehicle is already on its way."
	if SimWorld.Network13.busy(w, vid):
		return "This borer is busy with another job."
	if not _sorted(net.portals).any(func(p): return int(net.portals[p].bunker) == int(entrance.id)):
		return "This bunker has no finished portal."
	var to := int(cmd.get("to_bunker", -1))
	if to == int(entrance.id) or not net.bunkers.has(to) or int(w.entities.get(to, {}).get("owner", -1)) != int(cmd.issuer):
		return "Choose another of your bunkers."
	var route := find_route(w, int(entrance.id), to)
	if route.is_empty():
		if _borne_by_another(w, int(entrance.id), to, int(cmd.issuer)):
			return "That tunnel was bored by another side: a capture does not hand over its link."
		return "There is no open link to %s." % _name(w, to)
	if _bays(unit) > _rule("LINK_CLEARANCE"):
		return "This machine is too big for the link."
	var portal_floor := int(net.portals[_end_at(w, net.links[int(route[0])], int(entrance.id))].floor_id)
	var rides := int(floor.id) != portal_floor
	if rides and not _lift_ok(unit):
		return "This machine cannot use the lift: park it on %s, the portal's floor." % _b(entrance, portal_floor)
	if rides and _lane_count(w, entrance, portal_floor) >= _rule("LANE_LIMIT"):
		return "The portal floor is busy: wait for the vehicle ahead."
	var dest: Dictionary = w.entities[to]
	var arrive_floor := int(net.portals[_last_portal(w, int(entrance.id), route)].floor_id)
	if _pick_bay(dest, arrive_floor, _bays(unit), _lift_ok(unit)).is_empty():
		return SimWorld.Network13.bay_refusal(w, to, arrive_floor, unit)   # B-039: says how many bays are free and how many it needs
	return ""


## An open link joins these two bunkers, both the issuer's, but another side bored it (A23).
static func _borne_by_another(w: SimWorld, from: int, to: int, fid: int) -> bool:
	var net := _net(w)
	for lid in _sorted(net.links):
		var link: Dictionary = net.links[lid]
		var ends := [int(net.portals.get(int(link.a), {}).get("bunker", -1)), int(net.portals.get(int(link.b), {}).get("bunker", -1))]
		if String(link.state) == "open" and link.has("owner") and int(link.owner) != fid and ends.has(from) and ends.has(to):
			return true
	return false


static func _in_lift(entrance: Dictionary, id: int) -> bool:
	if Floor11.waiting_for_lift(entrance, id):
		return true
	return (entrance.get("understrike_transfer", {}).get("unit_ids", []) as Array).any(func(u): return int(u) == id)


## Trips of this bunker in to_portal that still have to ride the lift to portal floor `floor_id` (lane rule, C7).
static func _lane_count(w: SimWorld, entrance: Dictionary, floor_id: int) -> int:
	var net := _net(w)
	var n := 0
	for id in _sorted(net.trips):
		var trip: Dictionary = net.trips[id]
		var portal: Dictionary = net.portals.get(int(trip.portal), {})
		if String(trip.phase) != "to_portal" or portal.is_empty() or int(portal.bunker) != int(entrance.id) \
				or int(portal.floor_id) != floor_id:
			continue
		var unit := Floor11.find_unit(entrance, int(trip.unit_id))
		if not unit.is_empty() and int(Floor11.floor_of(entrance, unit).get("id", -1)) != floor_id:
			n += 1
	return n


static func _cancel_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var trip: Dictionary = _net(w).trips.get(int(cmd.get("trip_id", -1)), {})
	if trip.is_empty() or int(trip.owner) != int(cmd.issuer):
		return "That trip has already arrived."
	var stuck := trapped_reason(w, int(trip.id), int(cmd.issuer))
	if stuck != "":
		return stuck
	if String(trip.phase) == "to_bay":   # still on its way: out of the link, driving to its bay
		return "That vehicle is out of the link and driving to its bay: give it a new order to stop it."
	if String(trip.phase) in LINK_PHASES:
		return "That trip is in the link: it cannot be stopped now."
	if _where(w, trip) != int(entrance.id):
		return "That trip has already left the bunker."
	return ""


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	if String(cmd.type) == "network13_cancel_trip":
		_apply_cancel(w, _net(w).trips[int(cmd.trip_id)], entrance)
		return
	var net := _net(w)
	var vid := int(cmd.vehicle_id)
	var unit := Floor11.find_unit(entrance, vid)
	var to := int(cmd.to_bunker)
	var route := find_route(w, int(entrance.id), to)
	var id := w._new_id()
	var speed := float(_def(unit).get("speed", 2.0))
	var trip := {"id": id, "owner": int(entrance.owner), "unit_id": vid, "from": int(entrance.id), "to": to,
		"route": route, "leg": 0, "portal": _end_at(w, net.links[int(route[0])], int(entrance.id)), "phase": "to_portal",
		"pos": 0, "dir": 1, "step": maxi(_rule("MIN_STEP"), int(round(speed * 1000.0)) / SimWorld.TICK_RATE),
		"wait_until": 0, "reserve": {}, "reason": "", "unit": {}}
	net.trips[id] = trip
	_ensure_bay(w, trip, unit, int(entrance.id), route)
	Floor11._dequeue(entrance, vid)
	_order_to_eye(w, trip, unit)
	U._track(w, entrance)
	w.emit("Network13TripStarted", {"building_id": int(entrance.id), "trip_id": id, "to": to})


static func _apply_cancel(w: SimWorld, trip: Dictionary, entrance: Dictionary) -> void:
	if String(trip.phase) == "at_portal":   # A10: back on its portal floor at the eye, even over the bay count
		_exit(w, trip, entrance, _portal_floor(w, int(trip.portal)), int(trip.portal))
	else:
		var unit := Floor11.find_unit(entrance, int(trip.unit_id))
		if not unit.is_empty():
			Floor11._dequeue(entrance, int(unit.id))
			unit.erase("uorder")
	_end(w, trip, "cancelled", "Trip cancelled.")


## Drive to the eye of the portal the current leg starts from, in two parts (B-026): first to a staging point on the tunnel axis
## in front of the mouth (`approach_point`), where it turns on the spot to face the mouth, then straight in along the axis.
static func _order_to_eye(w: SimWorld, trip: Dictionary, unit: Dictionary) -> void:
	var pid := int(trip.portal)
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var home := (unit.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(eye) <= EYE_REACH \
		and int(Floor11.floor_of(_portal_entrance(w, pid), unit).get("id", -1)) == int(_net(w).portals[pid].floor_id)
	trip.stage = "final" if home else "approach"   # already at the eye: nothing to turn for
	trip.erase("turn_until")
	unit.uorder = {"type": "move", "floor_id": int(_net(w).portals[pid].floor_id), "target": eye if home else approach_point(w, pid, unit),
		"path": [], "phase": "plan", "net13_trip": int(trip.id)}


## Free floor kept all round a turning body, tiles; how far the staging point moves out along the axis in one try; the largest
## machine that can wait for the lift (a one-bay machine: the Leviathan cannot use it).
const STAGE_CLEAR := 0.15
const STAGE_STEP := 0.25
const STAGE_MAX := 16.0
const WAIT_BODY := 1.6
const WAIT_ZONE := Vector2(0.8, 0.5)   # waiting vehicles stand at LIFT_LANDING + up to this (Floor11._landing)


## Radius of the circle a vehicle sweeps when it turns on the spot, tiles from the centre of its body. Physical, not the drawn reach
## HALF_LEN: a hull of (1.2 + bays) x bays tiles (the Leviathan's model is 14.6 x 7.8 m = 3.65 x 1.95 tiles), plus a margin; never
## less than 0.55 of the drawn reach. An estimate for every machine but the Leviathan, which was checked against its model.
static func body_radius(unit: Dictionary) -> float:
	var bays := float(_bays(unit))
	return maxf(0.5 * Vector2(1.2 + bays, bays).length() + 0.3, 0.55 * half_len(unit))


## Where a vehicle stops to turn toward the mouth: on the axis through the eye, a full body length plus the ring's clearance out
## (the nose is never within half a length of the ring), or the nearest point of the axis to that where the whole turning body is on walkable
## floor clear of the lift, the vehicles waiting for it, the stairs and the module room's walls (B-032). If no point of the axis is
## clear (`stage_clear` says so) it stays at the first one.
static func approach_point(w: SimWorld, portal_id: int, unit: Dictionary) -> Vector2:
	var out := Vector2(1, 0) if portal_zone(w, portal_id) == "w" else Vector2(0, 1)
	var eye := SimWorld.Network13.Links13.eye(w, portal_id)
	var base := 2.0 * half_len(unit) + 0.5 + EMERGE_CLEAR
	var floor := _portal_floor(w, portal_id)
	if floor.is_empty():
		return eye + out * base
	var grid := Floor11._grid(floor)
	var door := _door_span(floor, portal_id, out)
	var radius := body_radius(unit)
	var nearest := EMERGE_CLEAR + radius + STAGE_CLEAR   # closer than this the turning body crosses the ring's plane
	var k := 0
	while base + k * STAGE_STEP <= STAGE_MAX or base - k * STAGE_STEP >= nearest:
		for d in [base + k * STAGE_STEP, base - k * STAGE_STEP]:
			if d <= STAGE_MAX and d >= nearest and _stage_clear(grid, eye + out * d, radius, out, door):
				return eye + out * d
		k += 1
	return eye + out * base


## True when a vehicle of this size can stand and turn at `at` on the portal's floor.
static func stage_clear(w: SimWorld, portal_id: int, unit: Dictionary, at: Vector2) -> bool:
	var floor := _portal_floor(w, portal_id)
	if floor.is_empty():
		return false
	var out := Vector2(1, 0) if portal_zone(w, portal_id) == "w" else Vector2(0, 1)
	return _stage_clear(Floor11._grid(floor), at, body_radius(unit), out, _door_span(floor, portal_id, out))


## The door of the portal wing across the axis: [low, high] along the wall, tiles.
static func _door_span(floor: Dictionary, portal_id: int, out: Vector2) -> Vector2:
	var work := Works.find_work(floor, portal_id)
	var low := 99999.0
	var high := -99999.0
	for c in work.get("doors", []):
		var across := float((c as Vector2i).x if out.y > 0.5 else (c as Vector2i).y)
		low = minf(low, across)
		high = maxf(high, across + 1.0)
	return Vector2(low, high)


static func _stage_clear(grid: Dictionary, at: Vector2, radius: float, out: Vector2, door: Vector2) -> bool:
	var r := radius + STAGE_CLEAR
	var along := at.dot(out)
	var across := at.y if out.x > 0.5 else at.x
	if along - r < 0.0 and along + r > 0.0:   # straddles the hall wall: only through the door, and its chord must fit in it
		var half := sqrt(maxf(0.0, r * r - along * along))
		if across - half < door.x or across + half > door.y:
			return false
	for cy in range(floori(at.y - r), floori(at.y + r) + 1):
		for cx in range(floori(at.x - r), floori(at.x + r) + 1):
			var near := Vector2(clampf(at.x, cx, cx + 1.0), clampf(at.y, cy, cy + 1.0))
			if near.distance_to(at) < r and not Floor11._enter(grid, Vector2i(cx, cy), true):
				return false
	var room := Floor11.ROOM
	for seg in [[Vector2(room.position), Vector2(Floor11.W, room.position.y)], [Vector2(room.position), Vector2(room.position.x, Floor11.D)]]:
		if Geometry2D.get_closest_point_to_segment(at, seg[0], seg[1]).distance_to(at) < r:
			return false
	var wait := Vector2(clampf(at.x, Floor11.LIFT_LANDING.x, Floor11.LIFT_LANDING.x + WAIT_ZONE.x),
		clampf(at.y, Floor11.LIFT_LANDING.y, Floor11.LIFT_LANDING.y + WAIT_ZONE.y))
	return wait.distance_to(at) >= r + WAIT_BODY and Floor11.STAIR_LANDING.distance_to(at) >= r


## At the staging point: turn on the spot toward the mouth (the view turns the drawn facing at turn_rate), then order the straight
## run to the eye. True while this tick was spent on it.
static func _approach_step(w: SimWorld, trip: Dictionary, unit: Dictionary, pfloor: Dictionary) -> bool:
	var stage := String(trip.get("stage", ""))
	if stage == "" or stage == "final" or not unit.get("uorder", {}).is_empty():
		return false
	var pid := int(trip.portal)
	var at := approach_point(w, pid, unit)
	if int(Floor11.floor_of(_portal_entrance(w, pid), unit).get("id", -1)) != int(pfloor.id) \
			or (unit.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(at) > 1.0:
		return false
	var face := wrapf(exit_angle(w, pid) + PI, -PI, PI)
	if stage == "approach":
		var turn := absf(angle_difference(float(unit.get("ufacing", face)), face))
		unit.ufacing = face
		trip.stage = "turn"
		trip.turn_until = w.tick + ceili(turn / (turn_rate(unit) * SimWorld.DT)) + 2
	if w.tick < int(trip.turn_until):
		return true
	trip.stage = "final"
	trip.erase("turn_until")
	unit.uorder = {"type": "move", "floor_id": int(pfloor.id), "target": SimWorld.Network13.Links13.eye(w, pid), "path": [],
		"phase": "plan", "net13_trip": int(trip.id)}
	return true


## The floor ended the vehicle's order away from where this trip wants it (B-033): its way to the staging point, or from there to
## the eye, is closed or ends short of the point, or it came from a save made for a staging point that has since moved. Open way:
## the order is given again. Closed: the trip ends and says what blocks it, not that someone gave new orders. True when it acted.
static func _stopped_short(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary, pfloor: Dictionary) -> bool:
	var stage := String(trip.get("stage", ""))
	if (stage != "approach" and stage != "final") or int(Floor11.floor_of(entrance, unit).get("id", -1)) != int(pfloor.id):
		return false
	var pid := int(trip.portal)
	var target := approach_point(w, pid, unit) if stage == "approach" else SimWorld.Network13.Links13.eye(w, pid)
	var path := Floor11.find_path(pfloor, unit.ufp, target, true)
	var why := ""
	if path.is_empty():
		why = "the blast doors are sealed" if Floor11.locked(pfloor) else "the way there is blocked"
	elif (path.back() as Vector2).distance_to(target) > 1.0:
		why = "there is no clear floor to stop on"
	if why != "":
		_end(w, trip, "cancelled", "The vehicle cannot reach its %s on %s: %s." % ["turning point in front of the portal" if stage == "approach" else "portal", _b(entrance, int(pfloor.id)), why])
		return true
	unit.uorder = {"type": "move", "floor_id": int(pfloor.id), "target": target, "path": [], "phase": "plan", "net13_trip": int(trip.id)}
	return true


# ---------------------------------------------------------------- events and endings
## Waiting / Returning are emitted once per change of reason (C11).
static func _say(w: SimWorld, trip: Dictionary, reason: String, event := "Network13TripWaiting") -> void:
	if String(trip.get("reason", "")) == reason:
		return
	trip.reason = reason
	if reason != "":
		w.emit(event, {"building_id": _where(w, trip), "trip_id": int(trip.id), "reason": reason})


## Clears a "Waiting" reason once the wait is over; keeps a "Turned back" one.
static func _clear_wait(w: SimWorld, trip: Dictionary) -> void:
	if String(trip.get("reason", "")).begins_with("Waiting") or String(trip.get("reason", "")).begins_with("Stopped"):
		_say(w, trip, "")


static func _end(w: SimWorld, trip: Dictionary, result: String, reason: String) -> void:
	var where := _where(w, trip)
	_release(w, trip)
	_net(w).trips.erase(int(trip.id))
	w.emit("Network13TripEnded", {"building_id": where, "trip_id": int(trip.id), "result": result, "reason": reason})


## The unit left the bunker floors without the trip: up the surface lift (A16) or killed.
static func _unit_gone(w: SimWorld, trip: Dictionary, entrance: Dictionary) -> void:
	var uid := int(trip.unit_id)
	var surface: Dictionary = w.entities.get(uid, {})
	if surface.is_empty() and not entrance.is_empty():
		for u in entrance.get("understrike_lift", {}).get("units", []):
			if int(u.id) == uid:
				surface = u
	if surface.is_empty():
		_end(w, trip, "lost", "The vehicle was lost.")
		return
	var order: Dictionary = surface.get("uorder", {})
	order.erase("net13_trip")   # no G13 key ever reaches a surface entity
	if order.is_empty():
		surface.erase("uorder")
	_end(w, trip, "cancelled", "Sent to the surface.")


# ---------------------------------------------------------------- the mouth (B-026): the way a vehicle drives through the ring
## Zone of a portal wing: "n" behind the north wall (the tunnel runs along +y, out of the mouth), "w" behind the west wall (+x).
static func portal_zone(w: SimWorld, portal_id: int) -> String:
	var floor := _portal_floor(w, portal_id)
	var work := Works.find_work(floor, portal_id) if not floor.is_empty() else {}
	return "w" if not work.is_empty() and Vector2i(work.origin).y >= 0 else "n"


## Direction a vehicle faces coming out of the mouth, radians (cell space).
static func exit_angle(w: SimWorld, portal_id: int) -> float:
	return 0.0 if portal_zone(w, portal_id) == "w" else PI * 0.5


## Tiles from the centre of a vehicle to its outer end as drawn (HALF_LEN; the body-length guess for a def with no measurement).
static func half_len(unit: Dictionary) -> float:
	return float(HALF_LEN.get(String(unit.def), 0.5 * (1.2 + float(_bays(unit)))))


## Tiles the centre of a vehicle travels from the eye until it is wholly behind the ring (or, coming out, from there to the eye).
static func run_tiles(unit: Dictionary) -> float:
	return EMERGE_CLEAR + half_len(unit) + LEAD_TICKS * maxf(0.001, float(_def(unit).get("speed", 2.0)) * SimWorld.DT)


## Ticks that run takes at the vehicle's own speed.
static func drive_ticks(unit: Dictionary) -> int:
	var step := maxf(0.001, float(_def(unit).get("speed", 2.0)) * SimWorld.DT)
	return maxi(1, ceili(run_tiles(unit) / step))


## Radians a second a vehicle turns on a floor: heavier machines slowly (the view limits the drawn facing to this).
static func turn_rate(unit: Dictionary) -> float:
	return deg_to_rad(TURN_DEG) / float(maxi(1, _bays(unit)))


## Keeps the order the caller just gave `unit` back until it has driven out of the ring (the view draws that drive).
static func _hold_emerge(w: SimWorld, trip: Dictionary, unit: Dictionary, end: int) -> void:
	if unit.is_empty() or not unit.has("uorder"):
		return
	trip.pend = unit.uorder
	trip.emerge = {"at": w.tick, "portal": end}
	unit.erase("uorder")


static func _tick_emerge(w: SimWorld, trip: Dictionary) -> void:
	var entrance := _portal_entrance(w, int(trip.emerge.portal))
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	var gone := unit.is_empty()
	if gone or unit.has("uorder") or w.tick - int(trip.emerge.at) >= drive_ticks(unit):
		var order: Dictionary = trip.pend   # an order given meanwhile (new orders) is left for the normal checks to end the trip
		trip.erase("pend")
		trip.erase("emerge")
		if gone:
			_unit_gone(w, trip, entrance)
		elif not unit.has("uorder"):
			unit.uorder = order


# ---------------------------------------------------------------- tick (C7)
## Every trip, in ascending id order.
static func tick(w: SimWorld) -> void:
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var trip: Dictionary = trips.get(id, {})
		if trip.is_empty():
			continue
		if trip.has("entered") and ((trip.unit as Dictionary).is_empty() or w.tick >= int(trip.entered.at) + int(trip.entered.turn) + drive_ticks(trip.unit)):
			trip.erase("entered")   # the view has finished drawing it drive into the mouth
		if trip.has("pend"):   # driving out of the ring: no orders yet
			_tick_emerge(w, trip)
			continue
		match String(trip.phase):
			"to_portal": _tick_to_portal(w, trip)
			"in_link", "returning": _tick_move(w, trip)
			"held": _tick_held(w, trip)
			"at_portal":
				if w.tick % RECHECK_TICKS == int(trip.id) % RECHECK_TICKS:
					_settle(w, trip)
			"to_bay": _tick_to_bay(w, trip)


static func _tick_to_portal(w: SimWorld, trip: Dictionary) -> void:
	var entrance := _portal_entrance(w, int(trip.portal))
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty():
		_unit_gone(w, trip, entrance)
		return
	var pfloor := _portal_floor(w, int(trip.portal))
	var eye := SimWorld.Network13.Links13.eye(w, int(trip.portal))
	var at_eye := int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(pfloor.id) \
		and (unit.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(eye) <= EYE_REACH
	if not at_eye and _approach_step(w, trip, unit, pfloor):
		return
	var order: Dictionary = unit.get("uorder", {})
	if not at_eye and order.is_empty() and _stopped_short(w, trip, entrance, unit, pfloor):
		return
	if int(order.get("net13_trip", -1)) != int(trip.id):
		if not at_eye or not order.is_empty():   # floor11 erases uorder at the target: away from the eye it was re-ordered
			_end(w, trip, "cancelled", "New orders given.")
			return
	if not at_eye:
		if String(order.get("phase", "")) == "blocked":
			_say(w, trip, "Waiting: the way to the portal is blocked.")
		elif Floor11.waiting_for_lift(entrance, int(unit.id)) and not U.bunker_has_power(w, entrance):
			_say(w, trip, "Waiting: no power for the lift in %s." % _name(w, int(entrance.id)))
		elif not U.sector_operational(pfloor) or pfloor.has("raid"):
			_say(w, trip, "Waiting: %s is held by the enemy." % _b(entrance, int(pfloor.id)))
		else:
			_clear_wait(w, trip)
		return
	if not order.is_empty():   # within reach, still driving: it goes into the mouth from the eye itself, not from short of it
		return
	var net := _net(w)
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	if not _open_for(w, link, int(trip.owner)):
		var route := find_route(w, int(entrance.id), int(trip.to))
		if route.is_empty() or not _ensure_bay(w, trip, unit, int(entrance.id), route):
			var far := -1 if link.is_empty() else _other_end(link, int(trip.portal))
			var far_name := _name(w, int(net.portals.get(far, {}).get("bunker", trip.to)))
			if String(trip.get("dead_name", "")) != "":
				far_name = String(trip.dead_name)   # the record of a destroyed bunker is gone
			_end(w, trip, "cancelled", "The link to %s is %s." % [far_name if far_name != "" else "the other bunker", _state_words(w, link)])
			return
		trip.route = route
		trip.leg = 0
		var first := _end_at(w, net.links[int(route[0])], int(entrance.id))
		if first != int(trip.portal):   # another portal of this bunker: drive there
			trip.portal = first
			_order_to_eye(w, trip, unit)
			_clear_wait(w, trip)
			return
		link = net.links[int(route[0])]
	if _link_load(w, int(link.id)) >= _rule("LINK_CAPACITY"):
		_say(w, trip, "The link is full: waiting at the portal.")
		return
	_enter(w, trip, entrance, pfloor, unit, link)


static func _state_words(w: SimWorld, link: Dictionary) -> String:
	if link.is_empty():
		return "gone"
	if String(link.state) != "open":
		return String(link.state)
	return "held by the enemy"


## to_portal -> in_link (C4): out of the floor's vehicles and into trip.unit in the same tick.
static func _enter(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, unit: Dictionary, link: Dictionary) -> void:
	Floor11._dequeue(entrance, int(unit.id))
	(floor.vehicles as Array).erase(unit)
	unit.erase("uorder")
	var face := exit_angle(w, int(trip.portal)) + PI   # nose to the mouth: the view turns it, then drives it into the dark
	var turn := PI   # the view's drawn facing may lag the sim's by up to a half turn: the record outlives the longest turn
	trip.entered = {"at": w.tick, "portal": int(trip.portal), "turn": ceili(turn / (turn_rate(unit) * SimWorld.DT))}
	unit.ufacing = wrapf(face, -PI, PI)
	trip.unit = unit
	trip.phase = "in_link"
	var from_a := int(trip.portal) == int(link.a)
	trip.pos = 0 if from_a else int(link.length) * 1000
	trip.dir = 1 if from_a else -1
	_say(w, trip, "")
	U._track(w, entrance)


static func _tick_move(w: SimWorld, trip: Dictionary) -> void:
	var link: Dictionary = _net(w).links.get(_leg_link(trip), {})
	if link.is_empty():
		_link_gone(w, trip)
		return
	if trapped(w, trip, link):
		_stand_trapped(w, trip)
		return
	if _cut_ahead(trip, link):
		_hold(w, trip, _cut_reason(link))
		return
	if w.tick % RECHECK_TICKS == int(trip.id) % RECHECK_TICKS:   # a capture of the end it drives to (C7)
		var far := _portal_entrance(w, _far_end(trip, link))
		if not far.is_empty() and int(far.owner) != int(trip.owner):
			_hold(w, trip, "Waiting: %s is in enemy hands." % _name(w, int(far.id)))
			return
	var span := int(link.length) * 1000
	trip.pos = clampi(int(trip.pos) + int(trip.step) * int(trip.dir), 0, span)
	if (int(trip.dir) > 0 and int(trip.pos) == span) or (int(trip.dir) < 0 and int(trip.pos) == 0):
		_at_end(w, trip, link)


static func _hold(w: SimWorld, trip: Dictionary, reason: String) -> void:
	trip.phase = "held"
	trip.wait_until = w.tick + _rule("CUT_WAIT_TICKS")
	_say(w, trip, reason)


static func _tick_held(w: SimWorld, trip: Dictionary) -> void:
	var net := _net(w)
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	if link.is_empty():
		_link_gone(w, trip)
		return
	if trapped(w, trip, link):
		_stand_trapped(w, trip)
		return
	if trip.has("trapped"):
		_leave_trapped(w, trip, link)
		return
	if _open_for(w, link, int(trip.owner)):   # reopened or recaptured: go on at once
		trip.phase = "in_link" if _heading_out(trip, link) else "returning"
		_say(w, trip, "")
		return
	if w.tick < int(trip.wait_until):
		return
	trip.dir = -int(trip.dir)
	trip.phase = "in_link" if _heading_out(trip, link) else "returning"
	var why := "the link is blocked" if link.has("cut") else "the way ahead is held by the enemy"
	if String(trip.phase) == "returning":
		_release(w, trip)   # the bay at the destination goes back to its bunker
		_say(w, trip, "Turned back: %s." % why, "Network13TripReturning")
	else:
		_say(w, trip, "Turned back again: %s." % why, "Network13TripReturning")


## A22: a vehicle coming out of the mouth must not drive through one that is turning or waiting in the portal's chamber or door. Returns the
## words for a Waiting reason, or "" when the lane from the eye to the hall wall is clear of every other vehicle on a trip to this portal.
static func _lane_busy(w: SimWorld, floor: Dictionary, end: int, unit: Dictionary) -> String:
	var eye := SimWorld.Network13.Links13.eye(w, end)
	var out := Vector2(1, 0) if portal_zone(w, end) == "w" else Vector2(0, 1)
	var far := eye + out * (EMERGE_CLEAR + 4.4)   # to the hall wall: the chamber is 6 tiles deep, the eye 0.8 from its back face
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var other: Dictionary = trips[id]
		if String(other.phase) != "to_portal" or int(other.unit_id) == int(unit.id):
			continue
		for v in floor.get("vehicles", []):
			if int(v.id) == int(other.unit_id) and int(other.portal) == end:
				var gap := Geometry2D.get_closest_point_to_segment(v.get("ufp", Vector2(-99, -99)), eye, far).distance_to(v.get("ufp", Vector2(-99, -99)))
				if gap < body_radius(v) + body_radius(unit):
					return "Waiting at the portal: a vehicle is turning in front of it."
	return ""


## The trip reached the end of its link (pos at 0 or length * 1000).
static func _at_end(w: SimWorld, trip: Dictionary, link: Dictionary) -> void:
	var net := _net(w)
	if trapped(w, trip, link):
		_stand_trapped(w, trip)
		return
	var end := _far_end(trip, link)
	var portal: Dictionary = net.portals.get(end, {})
	if portal.is_empty():   # that bunker is gone: back toward the other end
		_turn_from_dead(w, trip, link, end, _dead_reason(trip))
		return
	var entrance: Dictionary = w.entities.get(int(portal.bunker), {})
	if entrance.is_empty():
		_turn_from_dead(w, trip, link, end, _dead_reason(trip))
		return
	var floor := U._floor(entrance, int(portal.floor_id))
	if int(entrance.owner) != int(trip.owner):
		_hold(w, trip, "Waiting: %s is in enemy hands." % _name(w, int(entrance.id)))
		return
	if not U.sector_operational(floor) or floor.has("raid"):   # A9
		var how := "is being restored" if not floor.has("occupied_by") and not floor.has("raid") else "is held by the enemy"
		_hold(w, trip, "Waiting: %s of %s %s." % [_b(entrance, int(floor.id)), _name(w, int(entrance.id)), how])
		return
	var busy := _lane_busy(w, floor, end, trip.unit) if String(trip.phase) == "in_link" else ""
	if busy != "":
		trip.portal = end
		trip.phase = "at_portal"
		trip.arriving = int(portal.bunker) == int(trip.to)   # _settle comes out at the eye once the lane is clear
		_say(w, trip, busy)
		return
	if String(trip.phase) == "in_link" and int(portal.bunker) == int(trip.to):
		_arrive(w, trip, entrance, floor, end)
		return
	if String(trip.phase) == "in_link" and int(trip.leg) + 1 < (trip.route as Array).size():
		trip.leg = int(trip.leg) + 1   # an intermediate bunker: out at this eye, on to the next leg's portal
		_exit(w, trip, entrance, floor, end)
		trip.portal = _end_at(w, net.links[_leg_link(trip)], int(entrance.id))
		trip.phase = "to_portal"
		_order_to_eye(w, trip, Floor11.find_unit(entrance, int(trip.unit_id)))
		_hold_emerge(w, trip, Floor11.find_unit(entrance, int(trip.unit_id)), end)
		_clear_wait(w, trip)
		return
	trip.portal = end
	trip.phase = "at_portal"
	_settle(w, trip)


## A7: the end it drove to is destroyed; back toward the live end, or stranded when that is gone too.
static func _turn_from_dead(w: SimWorld, trip: Dictionary, link: Dictionary, dead: int, reason: String) -> void:
	var live := _other_end(link, dead)
	if not _net(w).portals.has(live):
		_strand(w, trip, (trip.unit.get("pos", Vector2.ZERO) as Vector2), -1, int(trip.from))
		return
	trip.portal = live
	trip.dir = 1 if live == int(link.b) else -1
	trip.phase = "returning"
	_release(w, trip)
	_say(w, trip, reason, "Network13TripReturning")


## At the trip's own portal with the unit still in trip.unit (returning, or at_portal retried every 20 ticks, C7, A10):
## a usable route to `to` (with a bay there) goes on; else a free bay in this bunker; else wait at the portal.
static func _settle(w: SimWorld, trip: Dictionary) -> void:
	var net := _net(w)
	var here_portal := int(trip.portal)
	var portal: Dictionary = net.portals.get(here_portal, {})
	if portal.is_empty():
		return   # on_entrance_destroyed deals with it
	var entrance: Dictionary = w.entities.get(int(portal.bunker), {})
	var floor := U._floor(entrance, int(portal.floor_id))
	var here := int(entrance.id)
	var unit: Dictionary = trip.unit
	var arriving := bool(trip.get("arriving", false))
	trip.erase("arriving")
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	if trapped(w, trip, link):   # A23: no end of its own; it stays at the portal it reached
		trip.trapped = true
		_release(w, trip)
		_say(w, trip, TRAPPED_WORDS)
		return
	trip.erase("trapped")
	if int(entrance.owner) != int(trip.owner):   # this end was captured: back into the link toward our own end
		if not link.is_empty() and int(_portal_entrance(w, _other_end(link, here_portal)).get("owner", -1)) == int(trip.owner) \
				and String(link.state) == "open" and _link_load(w, int(link.id)) < _rule("LINK_CAPACITY"):
			trip.pos = 0 if here_portal == int(link.a) else int(link.length) * 1000
			trip.dir = 1 if here_portal == int(link.a) else -1
			trip.phase = "in_link"
			trip.route = [int(link.id)]
			trip.leg = 0
			_say(w, trip, "Turned back: %s is in enemy hands." % _name(w, here), "Network13TripReturning")
		else:
			_release(w, trip)   # shut in: no bay is kept at the destination meanwhile
			_say(w, trip, "Waiting at the portal: %s is in enemy hands." % _name(w, here))
		return
	var busy := _lane_busy(w, floor, here_portal, unit)
	if busy != "":
		trip.arriving = arriving
		_say(w, trip, busy)
		return
	if arriving:   # it was held at the mouth of its own destination: its bay is still reserved
		_arrive(w, trip, entrance, floor, here_portal)
		return
	var route := find_route(w, here, int(trip.to))
	if not route.is_empty() and _ensure_bay(w, trip, unit, here, route):
		trip.route = route
		trip.leg = 0
		var first := _end_at(w, net.links[int(route[0])], here)
		if first == here_portal:
			var next: Dictionary = net.links[int(route[0])]
			if _link_load(w, int(next.id)) < _rule("LINK_CAPACITY"):
				trip.pos = 0 if first == int(next.a) else int(next.length) * 1000
				trip.dir = 1 if first == int(next.a) else -1
				trip.phase = "in_link"
				_say(w, trip, "")
				return
			trip.phase = "at_portal"
			_say(w, trip, "The link is full: waiting at the portal.")
			return
		_exit(w, trip, entrance, floor, here_portal)   # another portal of this bunker: drive across the floors to it
		trip.portal = first
		trip.phase = "to_portal"
		_order_to_eye(w, trip, unit)
		_hold_emerge(w, trip, unit, here_portal)
		_say(w, trip, "")
		return
	var bay := _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit))
	if bay.is_empty() or not _reserve(w, trip, entrance, bay, _bays(unit)):
		trip.phase = "at_portal"
		_say(w, trip, "Waiting at the portal: no free bay on %s." % _b(entrance, int(floor.id)))
		return
	var turned_back := here != int(trip.to)   # false: held at its own destination's mouth while both ends were captured (A23)
	trip.to = here
	trip.returned = turned_back
	if turned_back and not String(trip.reason).begins_with("Turned back") and not String(trip.reason).ends_with("was destroyed."):   # keep the lost bunker's name
		_say(w, trip, "Turned back: no open way to go on.", "Network13TripReturning")
	_to_bay(w, trip, entrance, floor, here_portal)


## in_link reached the destination (C4, R11): out at the far eye, on to the reserved bay.
static func _arrive(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> void:
	var unit: Dictionary = trip.unit
	var r: Dictionary = trip.get("reserve", {})
	var ok := not r.is_empty() and int(r.entrance) == int(entrance.id)
	if ok:
		var held := U._floor(entrance, int(r.floor_id))
		ok = not held.is_empty() and U.sector_operational(held) and not held.has("raid") \
			and (_lift_ok(unit) or int(held.id) == int(floor.id))
	if not ok:
		_release(w, trip)
		var bay := _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit))
		if bay.is_empty() or not _reserve(w, trip, entrance, bay, _bays(unit)):
			trip.portal = end
			trip.phase = "at_portal"
			_say(w, trip, "Waiting at the portal: no free bay on %s." % _b(entrance, int(floor.id)))
			return
	_clear_wait(w, trip)
	_to_bay(w, trip, entrance, floor, end)


## Out of the link at `end` onto `floor`, then to the reserved bay (A15: the reservation ends when it reaches that floor).
static func _to_bay(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> void:
	var unit: Dictionary = trip.unit
	trip.portal = end
	_exit(w, trip, entrance, floor, end)
	var bay_floor := U._floor(entrance, int(trip.reserve.floor_id))
	var target: Vector2
	if int(bay_floor.id) == int(floor.id):
		target = Floor11._home(entrance, floor, unit, (floor.vehicles as Array).size() - 1)
	else:
		var i := (bay_floor.get("vehicles", []) as Array).size()
		target = Floor11.BAYS[i % Floor11.BAYS.size()] + Vector2(0, float(i / Floor11.BAYS.size()) * 1.2)
	unit.uorder = {"type": "move", "floor_id": int(bay_floor.id), "target": target, "path": [], "phase": "plan",
		"net13_trip": int(trip.id)}
	_hold_emerge(w, trip, unit, end)
	trip.phase = "to_bay"
	if int(bay_floor.id) == int(floor.id):
		_release(w, trip, entrance)


## trip.unit back onto `floor` at the eye of portal `end` (to_bay, an intermediate bunker, A10 cancel).
static func _exit(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> void:
	var unit: Dictionary = trip.unit
	trip.unit = {}
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	unit.ufp = SimWorld.Network13.Links13.eye(w, end)
	unit.ufacing = exit_angle(w, end)   # nose first, along the tunnel's axis
	unit.ufloor = int(floor.id)
	unit.erase("uorder")
	U._track(w, entrance)


static func _tick_to_bay(w: SimWorld, trip: Dictionary) -> void:
	var entrance: Dictionary = w.entities.get(int(trip.to), {})
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty():
		_unit_gone(w, trip, entrance)
		return
	var floor := Floor11.floor_of(entrance, unit)
	var r: Dictionary = trip.get("reserve", {})
	if not r.is_empty() and int(floor.id) == int(r.floor_id):
		_release(w, trip, entrance)
		r = {}
	var order: Dictionary = unit.get("uorder", {})
	if int(order.get("net13_trip", -1)) != int(trip.id):   # at its bay, or the player gave it a new order
		_release(w, trip, entrance)
		_net(w).trips.erase(int(trip.id))
		if bool(trip.get("returned", false)):
			w.emit("Network13TripEnded", {"building_id": int(entrance.id), "trip_id": int(trip.id), "result": "returned",
				"reason": String(trip.reason)})
		else:
			w.emit("Network13TripArrived", {"building_id": int(entrance.id), "trip_id": int(trip.id), "floor_id": int(floor.id)})
		return
	if r.is_empty():
		_clear_wait(w, trip)
		return
	var held := U._floor(entrance, int(r.floor_id))
	if not U.sector_operational(held) or held.has("raid"):   # A15: next free floor, tried every 20 ticks
		_say(w, trip, "Waiting: %s is held by the enemy." % _b(entrance, int(held.id)))
		if w.tick % RECHECK_TICKS == int(trip.id) % RECHECK_TICKS:
			_release(w, trip, entrance)
			var bay := _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit))
			if bay.is_empty() or not _reserve(w, trip, entrance, bay, _bays(unit)):
				_reserve(w, trip, entrance, held, _bays(unit))   # keep the old hold until a floor frees up
			else:
				order.floor_id = int(bay.id)
				var i := (bay.get("vehicles", []) as Array).size()
				order.target = Floor11.BAYS[i % Floor11.BAYS.size()] + Vector2(0, float(i / Floor11.BAYS.size()) * 1.2)
				order.path = []
				order.phase = "plan"
	elif Floor11.waiting_for_lift(entrance, int(unit.id)) and not U.bunker_has_power(w, entrance):
		_say(w, trip, "Waiting: no power for the lift in %s." % _name(w, int(entrance.id)))
	else:
		_clear_wait(w, trip)


# ---------------------------------------------------------------- cuts, lost links, lost bunkers
## A link was cut at tile `at`: trips ahead of the cut stop and wait; trips past it go on (C7).
static func on_cut(w: SimWorld, link: Dictionary, at: int) -> void:
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var trip: Dictionary = trips[id]
		if String(trip.phase) in ["in_link", "returning"] and _leg_link(trip) == int(link.id) and _ahead(trip, at):
			_hold(w, trip, _cut_reason(link))


## A link is gone for good (WP2a erases it only when no trip is inside; kept safe if one is).
static func on_link_lost(w: SimWorld, link_id: int) -> void:
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var trip: Dictionary = trips[id]
		if String(trip.phase) in LINK_PHASES and _leg_link(trip) == link_id:
			_link_gone(w, trip)


## The link under a trip vanished: back out at the portal its leg started from, else stranded.
static func _link_gone(w: SimWorld, trip: Dictionary) -> void:
	if not _net(w).portals.has(int(trip.portal)):
		_strand(w, trip, (trip.unit.get("pos", Vector2.ZERO) as Vector2), -1, int(trip.from))
		return
	trip.phase = "at_portal"
	_settle(w, trip)


## C7 stranded rule: the unit comes back to the world at `pos` and is destroyed; one Network13UnitsLost.
static func _strand(w: SimWorld, trip: Dictionary, pos: Vector2, killer: int, building_id: int, why := "") -> void:
	var unit: Dictionary = trip.unit
	var name := _unit_name(unit)
	trip.unit = {}
	_release(w, trip)
	_net(w).trips.erase(int(trip.id))
	unit.erase("uorder")
	unit.pos = pos
	w.entities[int(unit.id)] = unit
	w.cache.erase("sim_index")
	w.destroy(int(unit.id), "network13_stranded", killer)
	Transport._invalidate(w)
	w.emit("Network13UnitsLost", {"building_id": building_id, "trip_id": int(trip.id), "count": 1 + _cargo_count(unit),
		"cause": "network13_stranded"})
	w.emit("Network13TripEnded", {"building_id": building_id, "trip_id": int(trip.id), "result": "lost",
		"reason": ("Lost in the link: %s. Both ends were destroyed." % name) if why == "" else ("Lost in the link: %s. %s" % [name, why])})


static func _cargo_count(unit: Dictionary) -> int:
	var n := 0
	for inner in unit.get("cargo", []):
		if inner is Dictionary:
			n += 1 + _cargo_count(inner)
	return n


## Network13.on_entrance_destroyed, before G12 destroys what is on the floors (C7, A7).
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var net := _net(w)
	var id := int(entrance.id)
	var name := _name(w, id)
	var gone := ("%s was destroyed." % name) if name != "" else "The bunker was destroyed."
	for tid in _sorted(net.trips):
		var trip: Dictionary = net.trips.get(tid, {})
		if trip.is_empty():
			continue
		if int(trip.get("reserve", {}).get("entrance", -1)) == id:
			_release(w, trip, entrance)
		var phase := String(trip.phase)
		if phase in ["to_portal", "to_bay"]:
			if not Floor11.find_unit(entrance, int(trip.unit_id)).is_empty():
				_end(w, trip, "lost", gone)   # G12 destroys the unit with the bunker (the Lost alert shows)
			else:
				_mark_dead_far_end(w, net, trip, id, name, gone)
			continue
		if phase == "at_portal":
			if _dead_end(net, int(trip.portal), id):
				var unit: Dictionary = trip.unit
				trip.unit = {}
				_end(w, trip, "lost", gone)
				unit.erase("uorder")
				unit.pos = entrance.pos
				w.entities[int(unit.id)] = unit
				w.cache.erase("sim_index")
				w.destroy(int(unit.id), "bunker_entrance_destroyed", killer)
				Transport._invalidate(w)
			continue
		var link: Dictionary = net.links.get(_leg_link(trip), {})
		if link.is_empty():
			continue
		var dead_a := _dead_end(net, int(link.a), id)
		var dead_b := _dead_end(net, int(link.b), id)
		if dead_a and dead_b:
			_strand(w, trip, entrance.pos, killer, id)
			continue
		if dead_a or dead_b:
			trip.dead_name = name   # the bunker's record is gone later: reasons keep its name
			var dead := int(link.a) if dead_a else int(link.b)
			# the way to the surviving end: a is at 0, b at the far end
			if link.has("cut") and _ahead({"dir": 1 if dead == int(link.a) else -1, "pos": trip.pos}, int(link.cut.at)):
				# R16: the only surviving end lies beyond the cut: no way out, the stranded rule at once
				var words := String(CAUSE_WORDS.get(String(link.cut.cause), String(link.cut.cause).replace("_", " ")))
				_strand(w, trip, entrance.pos, killer, id, "%s was destroyed and the %s blocks the way out." % [name, words])
				continue
			if _far_end(trip, link) == dead:
				_turn_from_dead(w, trip, link, dead, gone)
			elif String(trip.phase) == "held":   # heading for the live end with nothing ahead: go on
				trip.phase = "in_link" if _heading_out(trip, link) else "returning"
				_say(w, trip, "")


static func _dead_reason(trip: Dictionary) -> String:
	var dead := String(trip.get("dead_name", ""))
	return ("%s was destroyed." % dead) if dead != "" else "The bunker was destroyed."


## A trip still on its live floors whose destination or next link end just died keeps the dead bunker's name:
## its record is gone by the time the trip reaches the portal (C7: it learns at the eye that the link is unusable).
static func _mark_dead_far_end(w: SimWorld, net: Dictionary, trip: Dictionary, id: int, name: String, gone: String) -> void:
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	var far_dead := not link.is_empty() and _dead_end(net, _other_end(link, int(trip.portal)), id)
	if int(trip.to) != id and not far_dead:
		return
	trip.dead_name = name
	_say(w, trip, gone)


static func _dead_end(net: Dictionary, portal_id: int, entrance_id: int) -> bool:
	return not net.portals.has(portal_id) or int(net.portals[portal_id].bunker) == entrance_id
