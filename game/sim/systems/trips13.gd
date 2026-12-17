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
const TRAPPED_ONE_DEAD_WORDS := "One end of the tunnel was destroyed and the other is in enemy hands."   # A24
const LANE_ZONE := 0.5     # a vehicle with less than this along the portal's axis stands in the chamber or the door (the hall wall is at 0)
const CLEAR_MARGIN := 3.0  # a cancelled vehicle within its own turning radius plus this of the lane drives itself home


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


## A23, A24 (B-036, B-052): the trip's unit is in a link and no end bunker is its side's any more, an end being captured or destroyed. It stands
## still, holds no bay and counts once for its own side, as a vehicle stored in a captured bunker does (population by unit owner, no effect on
## defeat, which looks at HQs only). Both ends destroyed is not trapped: the link is gone and its own rules apply.
static func trapped(w: SimWorld, trip: Dictionary, link: Dictionary) -> bool:
	if link.is_empty():
		return false
	var captured := 0
	for end in [int(link.a), int(link.b)]:
		var entrance := _portal_entrance(w, end)
		if entrance.is_empty():
			continue
		if int(entrance.owner) == int(trip.owner):
			return false
		captured += 1
	return captured > 0


## The words for a trapped vehicle: both ends taken, or one destroyed and the other taken.
static func _trapped_words(w: SimWorld, link: Dictionary) -> String:
	var gone := 0
	for end in [int(link.a), int(link.b)]:
		if _portal_entrance(w, end).is_empty():
			gone += 1
	return TRAPPED_ONE_DEAD_WORDS if gone > 0 else TRAPPED_WORDS


## TRAPPED_WORDS when trip `trip_id` of side `fid` is trapped, else "" (Network13.validate_command: a cancel is refused with the true reason).
static func trapped_reason(w: SimWorld, trip_id: int, fid: int) -> String:
	var trip: Dictionary = _net(w).trips.get(trip_id, {})
	if trip.is_empty() or int(trip.owner) != fid or not (String(trip.phase) in LINK_PHASES or String(trip.phase) == "at_portal"):
		return ""
	var link: Dictionary = _net(w).links.get(_leg_link(trip), {})
	return _trapped_words(w, link) if trapped(w, trip, link) else ""


## Stand still in the link, saying why once, with no bay kept at the destination.
static func _stand_trapped(w: SimWorld, trip: Dictionary) -> void:
	trip.trapped = true
	trip.phase = "held"
	trip.wait_until = w.tick + _rule("CUT_WAIT_TICKS")
	_release(w, trip)
	_say(w, trip, _trapped_words(w, _net(w).links.get(_leg_link(trip), {})))


## An end is ours again: drive to it, the destination first when both are (the old rules then settle it).
static func _leave_trapped(w: SimWorld, trip: Dictionary, link: Dictionary) -> void:
	trip.erase("trapped")
	var own := [int(link.a), int(link.b)].filter(func(end): return int(_portal_entrance(w, end).get("owner", -1)) == int(trip.owner))
	var end: int = own[0] if own.size() == 1 else _far_end(trip, link)
	trip.dir = 1 if end == int(link.b) else -1
	trip.phase = "in_link" if _heading_out(trip, link) else "returning"
	_say(w, trip, "")


## A floor that cannot take a vehicle (A9): not in working order or raided. No vehicle comes out onto one by any path (A24).
static func _floor_closed(floor: Dictionary) -> bool:
	return not U.sector_operational(floor) or floor.has("raid")


## Why a closed floor takes nothing: "B1 of Bunker 2 is held by the enemy" (a raid counts: B-055), or "is being restored".
static func floor_closed_words(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var how := "is being restored" if not floor.has("occupied_by") and not floor.has("raid") else "is held by the enemy"
	return "%s of %s %s" % [_b(entrance, int(floor.id)), _name(w, int(entrance.id)), how]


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
	_start_or_queue(w, trip, entrance, unit)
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
			_clear_after_cancel(w, trip, entrance, unit)
	_end(w, trip, "cancelled", "Trip cancelled.")


## A24 (B-053): a vehicle cancelled while staging in front of its portal does not stay in the lane: it drives itself to its bay position.
static func _clear_after_cancel(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	if String(trip.phase) != "to_portal" or not _net(w).portals.has(int(trip.portal)):
		return
	var pid := int(trip.portal)
	var floor := Floor11.floor_of(entrance, unit)
	if floor.is_empty() or int(floor.id) != int(_net(w).portals[pid].floor_id) or not unit.has("ufp"):
		return
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var out := Vector2(1, 0) if portal_zone(w, pid) == "w" else Vector2(0, 1)
	var at: Vector2 = unit.ufp
	var gap := Geometry2D.get_closest_point_to_segment(at, eye, eye + out * (EMERGE_CLEAR + 4.4)).distance_to(at)
	if gap < body_radius(unit) + CLEAR_MARGIN:
		_send_clear(w, entrance, floor, unit, pid)


## Drive to the eye of the portal the current leg starts from, in two parts (B-026): first to a staging point on the tunnel axis
## in front of the mouth (`approach_point`), where it turns on the spot to face the mouth, then straight in along the axis.
static func _order_to_eye(w: SimWorld, trip: Dictionary, unit: Dictionary) -> void:
	var pid := int(trip.portal)
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var on_floor := int(Floor11.floor_of(_portal_entrance(w, pid), unit).get("id", -1)) == int(_net(w).portals[pid].floor_id)
	if not on_floor:   # A25: it rides the lift to the portal floor first and drives the hall only once that is clear (_start_or_queue)
		trip.stage = "lift"
		trip.erase("turn_until")
		unit.uorder = {"type": "move", "floor_id": int(_net(w).portals[pid].floor_id), "target": Floor11.LIFT_LANDING, "path": [],
			"phase": "plan", "net13_trip": int(trip.id)}
		return
	var home := (unit.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(eye) <= EYE_REACH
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


# ---------------------------------------------------------------- the hall (A25, B-056, B-057): trip vehicles do not drive through each other
const HALL_WAIT := "Waiting: another vehicle is driving across the hall."
const HALL_WAIT_PORTAL := "Waiting at the portal: another vehicle is driving across the hall."
const HALL_RECHECK := 5   # ticks between two looks at a hall wait (tick % 5 == id % 5)


## Shortest distance between two paths (polylines; a single point is a path too). 0 when they cross.
static func path_gap(a: Array, b: Array) -> float:
	var best := INF
	for i in maxi(1, a.size() - 1):
		var p: Vector2 = a[i]
		var q: Vector2 = a[mini(i + 1, a.size() - 1)]
		for j in maxi(1, b.size() - 1):
			var r: Vector2 = b[j]
			var s: Vector2 = b[mini(j + 1, b.size() - 1)]
			if Geometry2D.segment_intersects_segment(p, q, r, s) != null:
				return 0.0
			for pair in [[p, r, s], [q, r, s], [r, p, q], [s, p, q]]:
				best = minf(best, Geometry2D.get_closest_point_to_segment(pair[0], pair[1], pair[2]).distance_to(pair[0]))
	return best


## `from`, then the waypoints of the floor's own path to `to` (the same search the vehicle will use).
static func _drive_pts(floor: Dictionary, from: Vector2, to: Vector2) -> Array:
	return [from] + Floor11.find_path(floor, from, to, true)


## What a trip vehicle `v` still has to drive on `floor`, from where it stands: [] when it is not driving. A vehicle on its way to a portal
## owns the run from its staging point to the eye too (it turns there and drives on); one driving out of the ring owns its pending order.
static func _claim(w: SimWorld, floor: Dictionary, v: Dictionary, trip: Dictionary) -> Array:
	var at: Vector2 = v.get("ufp", Vector2(-99, -99))
	var order: Dictionary = v.get("uorder", {})
	if not trip.is_empty() and String(trip.phase) == "to_portal":
		var pid := int(trip.portal)
		var eye := SimWorld.Network13.Links13.eye(w, pid)
		var stage := String(trip.get("stage", ""))
		if stage == "approach" or stage == "turn":
			var stop := approach_point(w, pid, v)
			return _drive_pts(floor, at, stop) + _drive_pts(floor, stop, eye).slice(1)
		return _drive_pts(floor, at, eye)
	if order.is_empty() and not trip.is_empty() and trip.has("pend"):
		order = trip.pend
	if order.is_empty() or not (order.has("net13_trip") or order.has("net13_clear")):
		return []
	var target: Vector2 = order.target if int(order.get("floor_id", floor.id)) == int(floor.id) else Floor11.LIFT_LANDING
	return _drive_pts(floor, at, target)


## True when the drive `pts` of `unit` (trip `trip`) would bring its body within reach of another trip vehicle on `floor`: one that is driving
## (its whole remaining drive), or one waiting in its bay for its own turn. The lower trip id goes first among those waiting, so two
## vehicles standing in each other's way never wait for each other; a vehicle still in a link has no body in the hall.
static func _hall_conflict(w: SimWorld, floor: Dictionary, unit: Dictionary, trip: Dictionary, pts: Array) -> bool:
	var trips: Dictionary = _net(w).trips
	var by_unit := {}
	for id in _sorted(trips):
		by_unit[int(trips[id].unit_id)] = trips[id]
	var mine := body_radius(unit)
	for v in floor.get("vehicles", []):
		var at: Vector2 = v.get("ufp", Vector2(-99, -99))
		if int(v.id) == int(unit.id) or at.x < -50.0:
			continue
		var other: Dictionary = by_unit.get(int(v.id), {})
		if other.is_empty() and not (v.get("uorder", {}) as Dictionary).has("net13_clear"):
			continue
		var claim: Array
		if bool(other.get("queued", false)):
			if bool(trip.get("queued", false)) and int(trip.id) < int(other.id):
				continue
			claim = [at]
		else:
			claim = _claim(w, floor, v, other)
		if not claim.is_empty() and path_gap(pts, claim) < mine + body_radius(v):
			return true
	return false


## True when the whole drive of a vehicle standing on the portal floor (to its staging point, then to the eye) is clear of the others.
static func _drive_clear(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> bool:
	var floor := Floor11.floor_of(entrance, unit)
	var pid := int(trip.portal)
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var at: Vector2 = unit.get("ufp", Vector2(-99, -99))
	if floor.is_empty() or int(floor.id) != int(_net(w).portals[pid].floor_id) or at.distance_to(eye) <= EYE_REACH:
		return true
	return not _hall_conflict(w, floor, unit, trip, _next_drive(w, floor, at, pid, unit))


## What a vehicle standing at `at` on `floor` drives to reach portal `pid`: to its staging point, then the eye; or only to the lift when
## the portal is on another floor (the rest is gated once it is on the portal floor).
static func _next_drive(w: SimWorld, floor: Dictionary, at: Vector2, pid: int, unit: Dictionary) -> Array:
	if int(_net(w).portals[pid].floor_id) != int(floor.id):
		return _drive_pts(floor, at, Floor11.LIFT_LANDING)
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var stop := approach_point(w, pid, unit)
	return _drive_pts(floor, at, stop) + _drive_pts(floor, stop, eye).slice(1)


## HALL_WAIT_PORTAL when the vehicle (still in the link, at the eye of portal `end`) would touch another trip vehicle driving from there to
## portal `pid` of the same bunker; "" when it is clear.
static func _next_busy(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int, pid: int) -> String:
	Floor11._ensure_positions(entrance)
	var unit: Dictionary = trip.unit
	return HALL_WAIT_PORTAL if _hall_conflict(w, floor, unit, trip, _next_drive(w, floor, SimWorld.Network13.Links13.eye(w, end), pid, unit)) else ""


## Gives the order to drive to the eye now, or keeps the vehicle where it stands (queued) until the hall is clear of the drives it would touch.
static func _start_or_queue(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	Floor11._ensure_positions(entrance)   # a vehicle parked this tick has no place yet
	if _drive_clear(w, trip, entrance, unit):
		trip.erase("queued")
		_order_to_eye(w, trip, unit)
		return
	trip.queued = true
	_say(w, trip, HALL_WAIT)


static func _tick_queued(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	if not (unit.get("uorder", {}) as Dictionary).is_empty():   # the player gave it an order meanwhile
		_end(w, trip, "cancelled", "New orders given.")
		return
	if w.tick % HALL_RECHECK == int(trip.id) % HALL_RECHECK and _drive_clear(w, trip, entrance, unit):
		trip.erase("queued")
		_clear_wait(w, trip)
		_order_to_eye(w, trip, unit)


## The words for a Waiting reason when the drive of an arriving vehicle (trip.unit, still in the link) from the eye to its bay would touch
## another trip vehicle's drive or one waiting in its bay; "" when it is clear.
static func _hall_busy(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> String:
	var unit: Dictionary = trip.unit
	Floor11._ensure_positions(entrance)
	var eye := SimWorld.Network13.Links13.eye(w, end)
	var r: Dictionary = trip.get("reserve", {})
	var i := (floor.get("vehicles", []) as Array).size()
	var target: Vector2 = Floor11.BAYS[i % Floor11.BAYS.size()] + Vector2(0, float(i / Floor11.BAYS.size()) * 1.2)
	if not r.is_empty() and int(r.entrance) == int(entrance.id) and int(r.floor_id) != int(floor.id):
		target = Floor11.LIFT_LANDING
	return HALL_WAIT_PORTAL if _hall_conflict(w, floor, unit, trip, _drive_pts(floor, eye, target)) else ""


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
				var every := HALL_RECHECK if String(trip.get("reason", "")) == HALL_WAIT_PORTAL else RECHECK_TICKS
				if w.tick % every == int(trip.id) % every:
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
	if trip.get("queued", false):   # A25: waiting in its bay for the hall
		_tick_queued(w, trip, entrance, unit)
		return
	if String(trip.get("stage", "")) == "lift" and (unit.get("uorder", {}) as Dictionary).is_empty() \
			and int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(pfloor.id):   # off the lift: now the hall
		_start_or_queue(w, trip, entrance, unit)
		return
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
			_end(w, trip, "cancelled", _no_link_words(w, trip, entrance, link, far_name))
			return
		trip.route = route
		trip.leg = 0
		var first := _end_at(w, net.links[int(route[0])], int(entrance.id))
		if first != int(trip.portal):   # another portal of this bunker: drive there
			trip.portal = first
			_start_or_queue(w, trip, entrance, unit)
			if not trip.get("queued", false):
				_clear_wait(w, trip)
			return
		link = net.links[int(route[0])]
	if _link_load(w, int(link.id)) >= _rule("LINK_CAPACITY"):
		_say(w, trip, "The link is full: waiting at the portal.")
		return
	_enter(w, trip, entrance, pfloor, unit, link)


## B-055: the ended trip names both bunkers when both were taken, else says what is wrong with the link.
static func _no_link_words(w: SimWorld, trip: Dictionary, entrance: Dictionary, link: Dictionary, far_name: String) -> String:
	var far := _portal_entrance(w, _other_end(link, int(trip.portal))) if not link.is_empty() else {}
	if int(entrance.owner) != int(trip.owner) and not far.is_empty() and int(far.owner) != int(trip.owner):
		return "Both bunkers were taken by the enemy: %s and %s." % [_name(w, int(entrance.id)), _name(w, int(far.id))]
	return "The link to %s is %s." % [far_name if far_name != "" else "the other bunker", _state_words(w, link)]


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


## A22, A24 (B-053): a vehicle coming out of the mouth must not drive through any other vehicle standing in the portal's chamber or door
## (whether it is on a trip or not), nor through one turning or waiting for this portal in the hall. Returns the words for a Waiting reason,
## or "" when the lane from the eye to the hall wall is clear. A vehicle standing idle in the lane with no trip is sent home: it must never
## block a portal for ever.
static func _lane_busy(w: SimWorld, floor: Dictionary, end: int, unit: Dictionary) -> String:
	var eye := SimWorld.Network13.Links13.eye(w, end)
	var out := Vector2(1, 0) if portal_zone(w, end) == "w" else Vector2(0, 1)
	var far := eye + out * (EMERGE_CLEAR + 4.4)   # to the hall wall: the chamber is 6 tiles deep, the eye 0.8 from its back face
	var trips: Dictionary = _net(w).trips
	var on_trip := {}    # unit id -> true: on some trip
	var staging := {}    # unit id -> true: on its way to this portal
	for id in _sorted(trips):
		var other: Dictionary = trips[id]
		on_trip[int(other.unit_id)] = true
		if String(other.phase) == "to_portal" and int(other.portal) == end:
			staging[int(other.unit_id)] = true
	var busy := ""
	var working := false
	for v in (floor.get("vehicles", []) as Array).duplicate():
		var at: Vector2 = v.get("ufp", Vector2(-99, -99))
		if int(v.id) == int(unit.id) or int(v.get("ufloor", floor.id)) != int(floor.id) or at.x < -50.0:
			continue
		var clearing := int(v.get("uorder", {}).get("net13_clear", -1)) == end
		var idle := not on_trip.has(int(v.id)) and (v.get("uorder", {}) as Dictionary).is_empty()
		var in_zone := at.dot(out) < LANE_ZONE
		if not (staging.has(int(v.id)) or clearing or in_zone):
			continue
		var gap := Geometry2D.get_closest_point_to_segment(at, eye, far).distance_to(at)
		if gap >= body_radius(v) + body_radius(unit):
			continue
		if SimWorld.Network13.busy(w, int(v.id)) and not on_trip.has(int(v.id)):   # a borer standing at the mouth on a link job: never moved off it
			working = true
		elif idle and in_zone:
			_send_clear(w, _portal_entrance(w, end), floor, v, end)
		busy = "Waiting at the portal: a vehicle is turning in front of it."
	return "Waiting at the portal: a borer is working at the mouth." if working else busy


## The vehicle drives home (its own bay position on this floor) out of the lane of portal `end`; the order says why, so the lane counts it
## until it is clear.
static func _send_clear(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, end: int) -> void:
	if entrance.is_empty():
		return
	unit.uorder = {"type": "move", "floor_id": int(floor.id), "target": Floor11._home(entrance, floor, unit, (floor.vehicles as Array).find(unit)),
		"path": [], "phase": "plan", "net13_clear": end}
	U._track(w, entrance)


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
	if _floor_closed(floor):   # A9
		_hold(w, trip, "Waiting: %s." % floor_closed_words(w, entrance, floor))
		return
	var busy := _lane_busy(w, floor, end, trip.unit) if String(trip.phase) == "in_link" else ""
	if busy == "" and String(trip.phase) == "in_link" and int(portal.bunker) == int(trip.to):
		busy = _hall_busy(w, trip, entrance, floor, end)   # A25: its drive to the bay must not touch another trip vehicle's
	if busy != "":
		trip.portal = end
		trip.phase = "at_portal"
		trip.arriving = int(portal.bunker) == int(trip.to)   # _settle comes out at the eye once the lane is clear
		_say(w, trip, busy)
		return
	if String(trip.phase) == "in_link" and int(portal.bunker) == int(trip.to):
		_arrive(w, trip, entrance, floor, end)
		return
	if String(trip.phase) == "in_link" and int(trip.leg) + 1 < (trip.route as Array).size() \
			and _next_busy(w, trip, entrance, floor, end, _end_at(w, net.links[int((trip.route as Array)[int(trip.leg) + 1])], int(entrance.id))) == "":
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
		_say(w, trip, _trapped_words(w, link))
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
	if _floor_closed(floor):   # A24 (B-051): nothing comes out onto a raided floor; a closed portal floor has no usable link either
		trip.arriving = arriving
		_say(w, trip, "Waiting at the portal: %s." % floor_closed_words(w, entrance, floor))
		return
	var busy := _lane_busy(w, floor, here_portal, unit)
	if busy != "":
		trip.arriving = arriving
		_say(w, trip, busy)
		return
	if arriving:   # it was held at the mouth of its own destination: its bay is still reserved
		var hall := _hall_busy(w, trip, entrance, floor, here_portal)
		if hall != "":
			trip.arriving = true
			_say(w, trip, hall)
			return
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
		var across := _next_busy(w, trip, entrance, floor, here_portal, first)   # A25: not through another trip vehicle on the way
		if across != "":
			trip.phase = "at_portal"
			_say(w, trip, across)
			return
		_exit(w, trip, entrance, floor, here_portal)   # another portal of this bunker: drive across the floors to it
		trip.portal = first
		trip.phase = "to_portal"
		_order_to_eye(w, trip, unit)
		_hold_emerge(w, trip, unit, here_portal)
		_say(w, trip, "")
		return
	var hall_words := _hall_busy(w, trip, entrance, floor, here_portal)
	if hall_words != "":
		trip.phase = "at_portal"
		_say(w, trip, hall_words)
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
			and (_lift_ok(unit) or int(held.id) == int(floor.id)) \
			and U.bays_used(held) + Floor11.reserved_bays(held) <= Floor11.arrival_bays(held)   # the hold was taken by something that ignores it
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
