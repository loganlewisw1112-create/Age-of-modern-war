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
const Food12 = preload("res://sim/systems/food12.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")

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
	"mbt": 1.1, "logistics_truck": 0.95, "a_old_tank": 1.0, "a_apc": 0.95, "a_cg_apc": 2.1,
	"a_g13_splitter": 1.5, "a_g13_cask": 1.7, "a_g13_ejector": 1.95}   # slice 6: measured from assets/art/g13_splitter, g13_cask, g13_ejector
const RAID_CAUSE := "network13_raided"   # A43: UnitsLost / EntityDestroyed cause of a carrier the Machine destroys in a raided link
const CAUSE_WORDS := {"cave_in": "cave-in", "damage": "collapse", "sabotage": "sabotage"}
const TRAPPED_WORDS := "Both ends of the tunnel are in enemy hands."   # A23
const TRAPPED_ONE_DEAD_WORDS := "One end of the tunnel was destroyed and the other is in enemy hands."   # A24
const LANE_ZONE := 0.5     # a vehicle with less than this along the portal's axis stands in the chamber or the door (the hall wall is at 0)
const KNEEL_TICKS := 14    # A53 (PROPOSED): the carrier manifest kneel / rise clip, 4 frames at 6 Hz, in sim ticks (ceil(4 / 6 * TICK_RATE))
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


## D3 link.load: the trips kept as inside the link (LINK_CAPACITY); absent = the recount (a slice 1 save).
static func _load(w: SimWorld, link_id: int) -> int:
	var link: Dictionary = _net(w).links.get(link_id, {})
	return int(link.load) if link.has("load") else _link_load(w, link_id)


## The link the trip counts in now, or -1.
static func _in_lk(trip: Dictionary) -> int:
	return _leg_link(trip) if String(trip.get("phase", "")) in LINK_PHASES else -1


## D3 (revb1 S2): moves the trip's count in link.load from the link it was counted in (`was`; -2 = never counted: a slice 1 trip)
## to the one it is in now. `gone`: the trip was erased. A link without the key gets the recount at its first write.
static func _relink(w: SimWorld, trip: Dictionary, was: int, gone := false) -> void:
	var links: Dictionary = _net(w).links
	var now := -1 if gone else _in_lk(trip)
	if not gone:
		trip.lk = now
	if was == now:
		return
	if was == -2:   # where it was counted is unknown: recount every kept link and this one
		for lid in _sorted(links):
			if links[lid].has("load") or int(lid) == now:
				links[lid].load = _link_load(w, int(lid))
		return
	for pair in [[was, -1], [now, 1]]:
		var lid := int(pair[0])
		if lid < 0 or not links.has(lid):
			continue
		if links[lid].has("load"):
			links[lid].load = maxi(0, int(links[lid].load) + int(pair[1]))
		else:
			links[lid].load = _link_load(w, lid)


## {trip id: the link it is counted in} before an event that moves trips outside the tick.
## D3, once per tick before any trip moves: every kept link.load and trip.lk from the trips as they stand (one pass, no sort),
## so a trip added or erased outside Trips13 (a test, an old save) never leaves a kept load behind.
static func _resync_loads(w: SimWorld) -> void:
	var net := _net(w)
	var counts := {}
	for id in net.trips:
		var trip: Dictionary = net.trips[id]
		var lk := _in_lk(trip)
		trip.lk = lk
		if lk >= 0:
			counts[lk] = int(counts.get(lk, 0)) + 1
	for lid in net.links:
		if net.links[lid].has("load"):
			net.links[lid].load = int(counts.get(int(lid), 0))


static func _lks(w: SimWorld) -> Dictionary:
	var out := {}
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		out[id] = int(trips[id].get("lk", -2))
	return out


static func _relink_all(w: SimWorld, before: Dictionary) -> void:
	var trips: Dictionary = _net(w).trips
	for id in _sorted(before):
		if not trips.has(id):
			_relink(w, {}, int(before[id]), true)
	for id in _sorted(trips):
		_relink(w, trips[id], int(before.get(id, -1)))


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
## `rail`: "" for the road; a kind of track (slice 4) for a train, which takes only the links Rail13.passes.
static func find_route(w: SimWorld, from: int, to: int, rail := "") -> Array:
	if from == to:
		return []
	var net := _net(w)
	var edges := {}
	for lid in _sorted(net.links):
		var link: Dictionary = net.links[lid]
		if String(link.get("state", "")) != "open" or not net.portals.has(int(link.a)) or not net.portals.has(int(link.b)):
			continue
		var ba := int(net.portals[int(link.a)].bunker)
		var bb := int(net.portals[int(link.b)].bunker)
		for pair in [[ba, bb], [bb, ba]]:
			if not edges.has(pair[0]):
				edges[pair[0]] = []
			edges[pair[0]].append([int(lid), int(pair[1]), int(link.length)])
	var fit := {}   # slice 4: a link is judged (Links13.usable, Rail13.passes: both only read) when the search comes to it, not all of them each time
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
			if best.has(e[1]) and not _better(cand, best[e[1]]):
				continue
			if not fit.has(e[0]):
				fit[e[0]] = _usable(w, net.links[e[0]])
			if fit[e[0]] and (rail == "" or SimWorld.Network13.Rail13.passes(w, net.links[e[0]], node, e[1], from, to, rail)):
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
## The i-th parking spot of `floor` (D11: every bay position through Floor11.bay_points; a floor with no bays: the lift landing).
## B-249: `unit` of two bays on a floor with G12's two bays parks centred across both (_two_bay_spot).
static func _bay_spot(floor: Dictionary, i: int, unit: Dictionary = {}) -> Vector2:
	var pts: Array = Floor11.bay_points(floor)
	if pts.is_empty():
		return Floor11.lift_at(floor)
	if _two_bay(floor, unit):
		return _two_bay_spot()
	return (pts[i % pts.size()] as Vector2) + Vector2(0, float(i / pts.size()) * 1.2)


## B-249 (FULL_FLOORS.md: a Leviathan takes any two bays side by side): true when `unit` takes two bays and `floor` has G12's two (no full13
## room: FullFloor13.bay_spot already centres it there). G12 parks it at BAYS[0] (Floor11._home), where its 7.4-tile hull, nosed in from the
## portal, covers every lift-landing spot (LIFT_LANDING and the 3 x 2 spread): no carrier could ever land on that floor.
static func _two_bay(floor: Dictionary, unit: Dictionary) -> bool:
	return not unit.is_empty() and _bays(unit) >= 2 and not floor.get("room", {}).has("full13") and Floor11.bay_points(floor).size() == 2


## B-249: the centre of G12's two bays, where a two-bay vehicle on a trip parks (every heading leaves a lift-landing spot clear).
static func _two_bay_spot() -> Vector2:
	return ((Floor11.BAYS[0] as Vector2) + (Floor11.BAYS[1] as Vector2)) * 0.5


## B-260: where a G13 path sends a vehicle home on `floor` of `entrance` (a cancelled trip's drive out of the lane, a way made, a vehicle set
## down): a two-bay vehicle across G12's two bays (B-249), else G12's own spot with the bays a two-bay vehicle takes skipped (B-251).
## f5 (S2-fix20 review): with no claimable spot, G12's spot only while its hull there is clear of every other hull on the floor; else the
## vehicle waits where it stands (PARK_WHY says why), never parked onto a spot another vehicle covers.
## dbg35 (orch B-288.tests): with `w`, a vehicle driving off that spot (or riding a cabin) does not count, and a waiting vehicle is tried
## again every tick (retry_parks) until the spot is clear.
## B-297 (orch round21): only G13 parking a vehicle itself calls this (it writes PARK_WHY); a query asks _park_try, which writes nothing.
static func _park_spot(entrance: Dictionary, floor: Dictionary, unit: Dictionary, w: SimWorld = null) -> Vector2:
	return _park_mark(entrance, floor, unit, _park_try(entrance, floor, unit, w))


## B-297: where `unit` would park on `floor` (_park_spot's spot), Vector2.INF when it has no clear one. Pure: it writes nothing on the unit.
## s2-dbg42 (round24): `face` and `now` as _spot_clear (an instant set-down passes both).
static func _park_try(entrance: Dictionary, floor: Dictionary, unit: Dictionary, w: SimWorld = null, face := NAN, now := false) -> Vector2:
	var free := SimWorld.FullFloor13.claim_spot(entrance, floor, unit)   # B-280: a spot no other vehicle has or is promised
	if free != Vector2.INF and unit.has("ufp") and not _spot_clear(floor, unit, free, w, face, now):
		free = Vector2.INF   # B-304 (orch round22): every spot is checked before it is given (the re-check would stop it short: no flicker)
	if free == Vector2.INF:
		free = _two_bay_spot() if _two_bay(floor, unit) else Floor11._home(entrance, floor, unit, (floor.get("vehicles", []) as Array).find(unit), true)
		if not _spot_clear(floor, unit, free, w, face, now) and unit.has("ufp"):
			return Vector2.INF
	return free



## dbg39: the spot _park_try would try first for `unit` (a claim_spot spot, else the two-bay spot or G12's), unchecked: a carrier on its trip
## drives there by hulls (_drive_off, _free_spot) and its trip checks the spot every tick (_park_blocked), so it never ends its trip short of it.
static func _park_want(entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> Vector2:
	var free := SimWorld.FullFloor13.claim_spot(entrance, floor, unit)
	if free != Vector2.INF:
		return free
	return _two_bay_spot() if _two_bay(floor, unit) else Floor11._home(entrance, floor, unit, (floor.get("vehicles", []) as Array).find(unit), true)


## dbg39: true when `order` is a carrier's drive on its trip (net13_trip of a carrier trip). Its spot is checked each tick by the trip
## (_tick_to_bay: _park_blocked, then A58's re-plan, keep or stop), not by retry_parks, whose stop would end the trip where it stands.
static func _carrier_trip(w: SimWorld, order: Dictionary) -> bool:
	if w == null or not order.has("net13_trip") or not w.sys_state.has(SimWorld.Network13.KEY):
		return false
	return String(_net(w).trips.get(int(order.net13_trip), {}).get("kind", "")) == "carrier"


## dbg39 (B-304, orch round22): a carrier's G13 spot (PARK_KEY) on `floor` that a hull stands on or drives to now (_spot_clear): its trip
## chooses its way and bay again (_spoil_step), drives on while its next step is clear, or stops and waits with the vehicle named.
static func _park_blocked(floor: Dictionary, unit: Dictionary, order: Dictionary, w: SimWorld) -> bool:
	return bool(order.get(PARK_KEY, false)) and int(order.get("floor_id", floor.id)) == int(floor.id) and order.get("target") is Vector2 \
		and unit.has("ufp") and (order.target as Vector2).distance_to(unit.ufp) >= 0.01 and not _spot_clear(floor, unit, order.target, w)

## B-297: G13 parks `unit` at `free` (a _park_try result): with none it waits where it stands and PARK_WHY says why.
static func _park_mark(entrance: Dictionary, floor: Dictionary, unit: Dictionary, free: Vector2) -> Vector2:
	if on_hold(unit):
		return unit.ufp   # s2-dbg42 (orch round24.hold): it waits for no bay either: the player's Hold keeps it
	if free == Vector2.INF:
		unit[PARK_WHY] = WAIT_NO_BAY % _b(entrance, int(floor.id))
		return unit.ufp
	unit.erase(PARK_WHY)
	unit.erase(ASIDE_SIG)   # B-331: it waits for no spot any more
	return free


const PARK_WHY := "park_why13"   # f5: the unit key of the reason a vehicle with no spot on its floor waits where it stands (saved; G13 only)
const WAIT_NO_BAY := "Waiting: no free bay on %s."
const PARK_KEY := "park13"   # B-298: on the order of a vehicle G13 parks (saved with the order; G13 only): its spot is checked again each tick
const PARK_LOCK := "park_lock13"   # B-303: on a G13 park order the player has given that vehicle a command since (saved with the order; G13 only)
## B-303 (orch round22): the command fields that name a bunker vehicle (trip_id: the vehicle on that trip). test_carrier_route13 walks every
## command name in SimWorld.COMMANDS, so a new bunker command must be sorted in or out of this.
const CMD_VEHICLE_KEYS := ["vehicle_id", "carrier_id", "bunker_unit_ids", "trip_id"]


## B-303 (orch round22): every player command to a bunker vehicle ends G13's park wait for good, whatever the command. Called first in every
## apply a bunker command passes through (Understrike11, Floor11, Links13, Trips13, FullFloor13); G13 only. A carrier's passenger too.
static func player_command(w: SimWorld, cmd: Dictionary) -> void:
	if not w.sys_state.has(SimWorld.Network13.KEY):
		return
	var entrance: Dictionary = w.entities.get(int(cmd.get("building_id", -1)), {})
	if not entrance.has("understrike_floors"):
		return
	for vid in command_vehicles(w, cmd):
		var v := Floor11.find_unit(entrance, vid)
		if not v.is_empty():
			end_park_wait(v)
			if w.sys_state.has("reorg13") and not cmd.has("reorg13"):
				SimWorld.Reorg13.ordered(w, [vid])   # slice 7: a company refit lets go of it
			SimWorld.Network13.Rail13.Trains13.let_go(w, v)   # slice 4: nor does it wait for its train
			leave_hall_way(w, entrance, v)   # slice 9: nor drive on to the maglev hall
			if w.sys_state.has("finds13"):
				SimWorld.Finds13.ordered(w, cmd, vid)   # slice 6: any order of the player ends its work at a find
				SimWorld.Network13.Spoil13.ordered(w, entrance, cmd, vid)   # and a truck's spoil trip
			(SimWorld.Network13.trip_of(w, vid) as Dictionary).erase(HOLD_LATER)   # B-336: the newest order counts
			if not passenger_of(v).is_empty():
				end_park_wait(passenger_of(v))


## Slice 9: a vehicle that was let go on its drive to the maglev hall turns back to a bay. The hall lets nobody down whom it did not call: it would wait at the lift for ever.
static func leave_hall_way(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> void:
	var trains := SimWorld.Network13.Rail13.Trains13
	if SimWorld.Network13.Maglev13.on(w) and unit.get("uorder", {}).has(trains.BOARD_KEY) and not Floor11.in_cabin(entrance, int(unit.id)):
		trains._release(w, entrance, unit)


## B-303: the ids of the vehicles `cmd` names (CMD_VEHICLE_KEYS), in field order.
static func command_vehicles(w: SimWorld, cmd: Dictionary) -> Array:
	var out: Array = []
	for key in CMD_VEHICLE_KEYS:
		var val: Variant = cmd.get(key)
		if key == "trip_id" and typeof(val) in [TYPE_INT, TYPE_FLOAT]:
			val = _net(w).trips.get(int(val), {}).get("unit_id")
		if typeof(val) in [TYPE_INT, TYPE_FLOAT]:
			out.append(int(val))
		elif val is Array:
			for id in val:
				if typeof(id) in [TYPE_INT, TYPE_FLOAT]:
					out.append(int(id))
	return out


## B-303: `v` is the player's now: no park wait (retry_parks never moves it again), and a G13 park drive it is on may still stop short of a
## hull (PARK_LOCK) but never makes it wait for a spot again.
static func end_park_wait(v: Dictionary) -> void:
	v.erase(PARK_WHY)
	v.erase(ASIDE_SIG)
	var order: Dictionary = v.get("uorder", {})
	if bool(order.get(PARK_KEY, false)):
		order[PARK_LOCK] = true


## s2-dbg42 (orch round24.hold): true while the player's Hold stands on `v`.
static func on_hold(v: Dictionary) -> bool:
	return String((v.get("uorder", {}) as Dictionary).get("type", "")) == "hold"


## B-304 (orch round22): the one way a G13 order sends `unit` to a spot (`target` on floor `floor_id`; `extra`: the order's own keys). The order
## carries PARK_KEY, so retry_parks checks that spot again every tick once the vehicle is on that floor and stops it short if a hull stands there.
## s2-dbg42 (orch round24.hold): a vehicle on Hold is never moved by G13, by any path: this one writer leaves its Hold as it is.
static func _park_order(floor_id: int, unit: Dictionary, target: Vector2, extra: Dictionary = {}) -> void:
	if on_hold(unit) or unit.has("refit13"):   # slice 7: nor one that is being refitted
		return
	var order := {"type": "move", "floor_id": floor_id, "target": target, "path": [], "phase": "plan"}
	order.merge(extra, true)
	order[PARK_KEY] = true
	unit.uorder = order


## f5: true when the hull of `unit` at `spot` (facing as it parks) keeps clear of every other vehicle on `floor`.
## B-298 (orch round21): a spot is free only when no hull stands on it. Only a vehicle driving off (a move order to somewhere else) gives
## it up; a trip's phase alone never does (a held trip's vehicle still stands in its bay). The parker checks again (retry_parks).
## B-304 (orch round22): a hull driving TO the spot holds it as if it stood there (of two driving to one spot the lower id keeps it), and a
## hull leaves a spot only when it drives away from it (_drives_off with the spot), never toward it.
## s2-dbg42 (orch round24.overlap_class): the one hull-true spot test. The hull of `unit` is tested at the facing it will really have when it
## stops at `spot` (`face`, else _stop_facing: the last leg of the way it drives there), never at a fixed PARKED_FACING; a hull driving to a
## spot holds it at the facing it will stop at there. `now` (an instant set-down, _unboard): where hulls stand now, a hull driving off counts.
static func _spot_clear(floor: Dictionary, unit: Dictionary, spot: Vector2, w: SimWorld = null, face := NAN, now := false) -> bool:
	var half := _hull_half(unit)
	var fa := face
	for v in _hulls(floor, unit, w):
		var vh := _hull_half(v)
		var reach := half.length() + vh.length() + 0.01   # farther apart, two boxes cannot overlap
		var to := _heading_to(v, floor)
		if to != Vector2.INF and to.distance_to(spot) < reach:
			if is_nan(fa):
				fa = _stop_facing(floor, unit, spot)
			if _box_gap(spot, fa, half, to, _stop_facing(floor, v, to), vh) < 0.0 \
					and not (_heading_to(unit, floor).distance_to(spot) < 0.01 and int(unit.id) < int(v.id)):
				return false
		if not now and _drives_off(v, spot, half):
			continue
		if v.has("ufp") and (v.ufp as Vector2).distance_to(spot) < reach:
			if is_nan(fa):
				if _covers(v.ufp, float(v.get("ufacing", PARKED_FACING)), vh, spot, half):
					return false   # whatever its facing: the way there is not searched
				fa = _stop_facing(floor, unit, spot)
			if _box_gap(spot, fa, half, v.ufp, float(v.get("ufacing", PARKED_FACING)), vh) < 0.0:
				return false
	return true


## Slice 7 (speed): true when the hull at `at` reaches into the circle a hull of `half` covers at `spot` at every facing. A waiting repair line asks each tick for a
## spot another vehicle stands on, and the search for the way there (its facing) was most of that tick's time.
static func _covers(at: Vector2, facing: float, vh: Vector2, spot: Vector2, half: Vector2) -> bool:
	var off := ((spot - at).rotated(-facing).abs() - vh).max(Vector2.ZERO)
	return off.length() < minf(half.x, half.y) - 0.001


## s2-dbg42 (round24): the facing `unit` has when it stops at `spot` on `floor`: Floor11._walk turns it to each step it drives, so it is the
## last leg of its way there (its own order's path when that ends at the spot, else Floor11.find_path from where it stands, or from the lift
## landing when it is not on that floor); its own facing when it is there already.
static func _stop_facing(floor: Dictionary, unit: Dictionary, spot: Vector2) -> float:
	var on: bool = unit.has("ufp") and (floor.get("vehicles", []) as Array).has(unit) and (unit.ufp as Vector2).x > -50.0
	var from: Vector2 = unit.ufp if on else Floor11.lift_at(floor)
	var path: Array = (unit.get("uorder", {}) as Dictionary).get("path", []) if on else []
	if path.is_empty() or not path[path.size() - 1] is Vector2 or (path[path.size() - 1] as Vector2).distance_to(spot) >= 0.01:
		path = Floor11.find_path(floor, from, spot, true)
	var pts: Array = [from]
	pts.append_array(path)
	for k in range(pts.size() - 1, 0, -1):
		if (pts[k] as Vector2).distance_to(pts[k - 1]) > 0.001:
			return ((pts[k] as Vector2) - (pts[k - 1] as Vector2)).angle()
	return float(unit.get("ufacing", PARKED_FACING))


## B-304: where `v` drives to on `floor` (the target of its moving order there), Vector2.INF when it drives nowhere on this floor.
static func _heading_to(v: Dictionary, floor: Dictionary) -> Vector2:
	var order: Dictionary = v.get("uorder", {})
	if v.has("understrike_march") or not _moving(v) or not order.get("target") is Vector2 or int(order.get("floor_id", floor.id)) != int(floor.id):
		return Vector2.INF
	return order.target


## B-298: true while `v` drives away from where it stands (a march, or a move order whose target is elsewhere and that has not stood it).
## B-304 (orch round22): with `spot` (and the hull half `half` that would park there), only while its target is clear of that spot: a hull
## driving toward a spot never leaves it.
static func _drives_off(v: Dictionary, spot: Vector2 = Vector2.INF, half: Vector2 = Vector2.ZERO) -> bool:
	if v.has("understrike_march"):
		return true
	var order: Dictionary = v.get("uorder", {})
	if not _moving(v) or (order.get("target") is Vector2 and v.has("ufp") and (order.target as Vector2).distance_to(v.ufp) < 0.01):
		return false
	return spot == Vector2.INF or not order.get("target") is Vector2 \
		or _box_gap(spot, PARKED_FACING, half, order.target, PARKED_FACING, _hull_half(v)) >= 0.0


## dbg35 (orch B-288.tests): a vehicle waiting for a clear spot (PARK_WHY) is tried again each tick: once its spot is clear it drives there.
## Its order (if any) keeps its keys; only the target changes. Floor11.tick (G13 only), per bunker; floors and vehicles in their order.
## B-297 (orch round21): a player command erases PARK_WHY (Floor11.apply_command), so only a vehicle G13 itself holds is tried again.
## B-298: a vehicle G13 sends to a spot (PARK_KEY) checks it again each tick before it enters: if a hull stands there now (the leaver
## stopped, was held or its trip was cancelled) it stops where it is and waits, PARK_WHY saying why.
static func retry_parks(w: SimWorld, entrance: Dictionary) -> void:
	var aboard := _aboard(w)
	for floor in entrance.get("understrike_floors", []):
		for v in floor.get("vehicles", []):
			if aboard.has(int(v.id)) or not v.has("ufp"):
				continue
			var order: Dictionary = v.get("uorder", {})
			if order.has("stay13"):
				continue   # s2-dbg52: it stepped aside (Jam13)
			if not v.has(PARK_WHY):   # B-304: a spot on another floor is checked once the vehicle is on that floor
				if bool(order.get(PARK_KEY, false)) and not _carrier_trip(w, order) and int(order.get("floor_id", floor.id)) == int(floor.id) and order.get("target") is Vector2 \
						and (order.target as Vector2).distance_to(v.ufp) >= 0.01 and not _spot_clear(floor, v, order.target, w):
					order.target = v.ufp
					order.path = []
					order.phase = "plan"
					if not order.has(PARK_LOCK) and not order.has("then13"):   # B-303: the player's since: it stops short, but G13 never holds it again
						_park_mark(entrance, floor, v, Vector2.INF)
					U._track(w, entrance)
				continue
			if not order.is_empty() and not (order.get("target") is Vector2 and (order.target as Vector2).distance_to(v.ufp) < 0.01):
				continue   # it drives somewhere else now
			var spot := _park_spot(entrance, floor, v, w)
			if spot.distance_to(v.ufp) < 0.01:
				continue
			if order.is_empty():
				_park_order(int(floor.id), v, spot)
			else:
				order[PARK_KEY] = true
				order.target = spot
				order.path = []
				order.phase = "plan"
			U._track(w, entrance)


## The floor of `entrance` a vehicle of `bays` parks on: the arrival portal floor first, then the other floors by depth
## (a machine that cannot use the lift: the portal floor only). {} when none has room.
## `skip`: a trip whose own hold counts as free (it gives it up first).
## `unit` (D11, D7 send): a damaged vehicle that can ride the lift is held on a workshop with room first (FullFloor13.repair_target).
## `home` (A51b): a carrier's own floor (_home_pref) goes first, and a full workshop's repair bays last: a carrier is not a repair job.
static func _pick_bay(entrance: Dictionary, portal_floor_id: int, bays: int, lift_ok: bool, skip := -1, unit := {}, home := -1) -> Dictionary:
	if lift_ok and not unit.is_empty():
		var shop: Dictionary = SimWorld.FullFloor13.repair_target(entrance, unit)
		if not shop.is_empty() and not shop.has("raid") and SimWorld.FullFloor13.fits(shop, bays, {}, skip):
			return shop
	var order: Array = []
	var first := U._floor(entrance, portal_floor_id)
	if not first.is_empty():
		order.append(first)
	if lift_ok:
		for floor in entrance.get("understrike_floors", []):
			if int(floor.id) != portal_floor_id:
				order.append(floor)
	if home >= 0 and lift_ok:
		order = _carrier_order(entrance, order, home)
	for floor in order:
		if not U.sector_operational(floor) or floor.has("raid"):
			continue
		if SimWorld.FullFloor13.fits(floor, bays + _riding_to(entrance, floor), {}, skip):   # G13: a full floor's adjacent bays (G12 count otherwise)
			return floor
	return {}


## A51b: the floors a carrier tries, its home floor first, full workshops (repair bays) last; the rest keep their order.
static func _carrier_order(entrance: Dictionary, order: Array, home: int) -> Array:
	var out: Array = []
	var shops: Array = []
	var own := U._floor(entrance, home)
	if not own.is_empty() and not _is_full_shop(own):
		out.append(own)
	for floor in order:
		if floor == own and out.has(own):
			continue
		if _is_full_shop(floor):
			shops.append(floor)
		else:
			out.append(floor)
	return out + shops


static func _is_full_shop(floor: Dictionary) -> bool:
	return String(floor.get("room", {}).get("full13", "")) == "workshop"


## The floor a carrier trip goes back to (A51b), or -1 for any other trip: the floor it left, when the bunker it arrives at has it.
static func _home_pref(trip: Dictionary) -> int:
	return int(trip.get("home_floor", -1)) if String(trip.get("kind", "")) == "carrier" else -1


## s2-dbg52 (B-343): the bays of the vehicles in the lift cabin on their way to `floor` to stay there: they stand on no floor's list that `fits` counts, so a
## hold given while they rode promised their bay twice.
static func _riding_to(entrance: Dictionary, floor: Dictionary) -> int:
	var t: Dictionary = entrance.get("understrike_transfer", {})
	if int(t.get("to", -1)) != int(floor.id):
		return 0
	var n := 0
	for id in t.unit_ids:
		var u := Floor11.find_unit(entrance, int(id))
		if not u.is_empty() and Floor11.is_vehicle(entrance, u) and not (u.get("uorder", {}) as Dictionary).has("net13_trip"):
			n += _bays(u)
	return n


## Hold `bays` on `floor` for this trip. Refuses (false) unless the bays are really free (A6).
static func _reserve(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, bays: int) -> bool:
	if not SimWorld.FullFloor13.fits(floor, bays + _riding_to(entrance, floor), {}, int(trip.id)):
		return false
	_release(w, trip)   # s2-dbg52: one hold a trip: the one it had elsewhere is given back (it stayed for ever, a bay lost)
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
	var floor := _pick_bay(dest, arrive_floor, _bays(unit), _lift_ok(unit), -1, unit, _home_pref(trip))
	if floor.is_empty() or not _reserve(w, trip, dest, floor, _bays(unit)):
		return false
	if _lift_ok(unit):
		SimWorld.FullFloor13.queue_for_repair(w, dest, floor, unit)   # D11: workshops full -> the full workshop's queue
	return true


# ---------------------------------------------------------------- commands (C5, A10, R11)
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	match String(cmd.type):
		"network13_cancel_trip": return _cancel_error(w, cmd, entrance)
		"network13_load_vehicle": return _load_error(w, cmd, entrance)
		"network13_unload_vehicle": return _unload_error(w, cmd, entrance)
		"network13_set_home": return _home_error(w, cmd, entrance)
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
	if is_carrier(unit) and _net(w).get("loads", {}).has(vid):
		return "This carrier is busy."
	if SimWorld.Finds13.works(w, vid):
		return "This machine works a find: stop it first."   # slice 6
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
	if not _room_for(w, dest, goods_of(unit)):   # D7: a loaded carrier unloads into the destination's Storage
		return "%s has no room for this load." % _name(w, to)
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
	if trip.has("kneel") and String(trip.phase) == "to_bay":   # B-345: it does not drive, and takes no order until it stands again
		return "This carrier is kneeling to unload at the portal: once it has risen it drives to its bay and takes orders again."
	if String(trip.phase) == "to_bay":   # still on its way: out of the link, driving to its bay
		return "That vehicle is out of the link and driving to its bay: give it a new order to stop it."
	if String(trip.phase) in LINK_PHASES:
		return "That trip is in the link: it cannot be stopped now."
	if _where(w, trip) != int(entrance.id):
		return "That trip has already left the bunker."
	return ""


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	player_command(w, cmd)   # B-303 (orch round22): first, for every trip and carrier command
	var before := _lks(w)
	_apply_cmd(w, cmd, entrance)
	_relink_all(w, before)   # D3: link.load after the trips this moved


static func _apply_cmd(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	if String(cmd.type) == "network13_cancel_trip":
		_apply_cancel(w, _net(w).trips[int(cmd.trip_id)], entrance)
		return
	if String(cmd.type) in ["network13_load_vehicle", "network13_unload_vehicle", "network13_set_home"]:
		_apply_carrier(w, cmd, entrance)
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
		"wait_until": 0, "reserve": {}, "reason": "", "unit": {}, "home": int(Floor11.floor_of(entrance, unit).get("id", -1))}
	if is_carrier(unit):   # D3: a carrier sent by the player keeps its cargo; no job
		trip.merge({"kind": "carrier", "job": -1, "home": home_of(w, unit, int(entrance.id)), "home_floor": trip.home, "leg13": ""}, true)
	net.trips[id] = trip
	_ensure_bay(w, trip, unit, int(entrance.id), route)
	Floor11._dequeue(entrance, vid)
	var drive: Dictionary = unit.get("uorder", {})
	if drive.has(PARK_KEY) and int(drive.get("floor_id", -1)) == int(trip.home):   # s2-dbg50: a drive G13 gave it on this floor (making way, to its bay) is driven to its end, as that of a queued one (_make_way): stopped half way it would stand in the hall
		drive.net13_way = id
	else:
		unit.erase("uorder")   # B-332 (orch round26b): a Send is the player's newest order: it replaces a Hold (or a drive) at once, also when the trip must queue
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
			_drive_on(w, trip, entrance, unit)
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


## A29 (B-067): a vehicle that rode the lift onto the portal floor (the lane rule lets it past the holds there) and whose trip ends on that floor
## without going through drives on by lift to a floor of its bunker with room, its home floor first, when it would leave that floor over its
## arrival bays. The order is marked as a lane clear, so the lane and the hall count it until it is gone.
static func _drive_on(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	var floor := Floor11.floor_of(entrance, unit) if not unit.is_empty() else {}
	if floor.is_empty() or _home_floor(trip, int(floor.id)) == int(floor.id) \
			or not _over_full(floor):
		return
	var order: Array = []
	var home := U._floor(entrance, _home_floor(trip, -1))
	if not home.is_empty():
		order.append(home)
	for f in entrance.get("understrike_floors", []):
		if int(f.id) != _home_floor(trip, -1) and int(f.id) != int(floor.id):
			order.append(f)
	for to in order:
		if U.sector_operational(to) and not to.has("raid") and SimWorld.FullFloor13.fits(to, _bays(unit)):
			var i := (to.get("vehicles", []) as Array).size()
			var spot := _clear_bay(w, to, unit, i)   # B-309 (orch round23): a bay checked clear before it is given
			if spot == Vector2.INF:
				continue
			_park_order(int(to.id), unit, spot, {"net13_clear": int(trip.portal)})   # B-304: checked again once it is on that floor
			U._track(w, entrance)
			return


## B-309 (orch round23): the bay `_drive_on` gives `unit` on `to`: its i-th bay (_bay_spot) when clear (_spot_clear), else the first clear one of
## the floor's bays, Vector2.INF when none is.
static func _clear_bay(w: SimWorld, to: Dictionary, unit: Dictionary, i: int) -> Vector2:
	var tries: Array = [_bay_spot(to, i, unit)]
	for k in Floor11.bay_points(to).size():
		tries.append(_bay_spot(to, k, unit))
	for spot in tries:
		if _spot_clear(to, unit, spot, w):
			return spot
	return Vector2.INF


## Drive to the eye of the portal the current leg starts from, in two parts (B-026): first to a staging point on the tunnel axis
## in front of the mouth (`approach_point`), where it turns on the spot to face the mouth, then straight in along the axis.
static func _order_to_eye(w: SimWorld, trip: Dictionary, unit: Dictionary) -> void:
	var pid := int(trip.portal)
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var on_floor := int(Floor11.floor_of(_portal_entrance(w, pid), unit).get("id", -1)) == int(_net(w).portals[pid].floor_id)
	if not on_floor:   # A25: it rides the lift to the portal floor first and drives the hall only once that is clear (_start_or_queue)
		trip.stage = "lift"
		trip.erase("turn_until")
		unit.uorder = {"type": "move", "floor_id": int(_net(w).portals[pid].floor_id), "target": Floor11.lift_at(_portal_floor(w, pid)), "path": [],
			"phase": "plan", "net13_trip": int(trip.id)}
		return
	var home := (unit.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(eye) <= EYE_REACH
	trip.stage = "final" if home else "approach"   # already at the eye: nothing to turn for
	trip.erase("turn_until")
	if home and (unit.ufp as Vector2).distance_to(eye) < 0.01:   # s2-dbg44: on the eye itself: no drive (a path of zero tiles could lead it off the eye, into a hull)
		unit.erase("uorder")
		return
	_drive_to(w, trip, unit, _portal_floor(w, pid), eye if home else approach_point(w, pid, unit))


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
	for seg in ([] if grid.has("hall13") else [[Vector2(room.position), Vector2(Floor11.W, room.position.y)], [Vector2(room.position), Vector2(room.position.x, Floor11.D)]]):
		if Geometry2D.get_closest_point_to_segment(at, seg[0], seg[1]).distance_to(at) < r:
			return false
	var lift := Floor11.lift_of(String(grid.get("hall13", "")))   # B-352: this floor's own landing
	var wait := Vector2(clampf(at.x, lift.x, lift.x + WAIT_ZONE.x), clampf(at.y, lift.y, lift.y + WAIT_ZONE.y))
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
		if _turn_held(w, trip, unit, pfloor, face):
			return true
		var turn := absf(angle_difference(float(unit.get("ufacing", face)), face))
		unit.ufacing = face
		trip.stage = "turn"
		trip.turn_until = w.tick + ceili(turn / (turn_rate(unit) * SimWorld.DT)) + 2
	if w.tick < int(trip.turn_until):
		return true
	for v in _lane_scan(w, pfloor, pid, unit).idle:   # A27: the sim's own tick sends an idle vehicle out of the run to the eye
		_send_clear(w, _portal_entrance(w, pid), pfloor, v, pid)
	_make_way(w, trip, unit, pfloor)   # B-098: and a queued one, which waits for this one's drive
	var held := _mouth_out_busy(w, trip, unit, pfloor)   # A28: not into the eye while another comes out of it or stands there
	if held.ends_with(EYE_TAIL) or held.ends_with(MOVE_TAIL):
		var act := _eye_way(w, trip, unit, pfloor)
		if act == "back":
			return true
		if act == "go":
			held = ""
	if held != "":
		_say(w, trip, held)
		return true
	trip.stage = "final"
	trip.erase("turn_until")
	_drive_to(w, trip, unit, pfloor, SimWorld.Network13.Links13.eye(w, pid))
	return true


## s2-dbg46 (A58): the hull that `unit`, turned on the spot to `face`, would touch deeper than it does now ({}: none). s2-dbg53: any hull, as in a
## step (step_blocked): a Badger turned into the carrier that was driving by. Pure.
static func _turn_blocker(w: SimWorld, floor: Dictionary, unit: Dictionary, face: float) -> Dictionary:
	var ghost := unit.duplicate()
	ghost.ufacing = face
	for v in _hulls(floor, unit, w):
		if _hull_room([unit.ufp], [v], ghost) < _room_floor(minf(0.0, _hull_room([unit.ufp], [v], unit))):
			return v
	return {}


## B-327 (orch round26): true for a vehicle whose local defence moves (Floor11._tick_unit) G13 answers for: on a trip, or with no order of the
## player's. A player's order (a Hold too) and infantry stay G12.
static func defends_careful(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> bool:
	var order: Dictionary = unit.get("uorder", {})
	return Floor11.is_vehicle(entrance, unit) and (order.is_empty() or g13_drive(order) or not SimWorld.Network13.trip_of(w, int(unit.id)).is_empty())


## B-327: true when `unit` standing at `at` turned to `face` touches no hull of `floor` deeper than it does now (no tolerance: this is asked
## every tick of a raid, and a hair a tick would add up). Pure.
static func pose_clear(w: SimWorld, floor: Dictionary, unit: Dictionary, at: Vector2, face: float) -> bool:
	var ghost := unit.duplicate()
	ghost.ufp = at
	ghost.ufacing = face
	return _hulls(floor, unit, w).all(func(v): return _hull_room([at], [v], ghost) >= minf(0.0, _hull_room([unit.ufp], [v], unit)))


## s2-dbg46 (A58, round24 (3)): true while the turn on the spot at the staging point would swing the hull into another: it stands and says who is in
## the way; a passing one drives on, an idle one makes way (_unblock), one on Hold is named.
static func _turn_held(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary, face: float) -> bool:
	var v := _turn_blocker(w, floor, unit, face)
	if v.is_empty():
		return false
	var name := _unit_name(v)
	_say(w, trip, passing_words(name) if _moving(v) else "Waiting: a parked %s%s" % [name, WAIT_PORTAL_TAIL])
	if not _moving(v) and w.tick % HALL_RECHECK == int(trip.id) % HALL_RECHECK:
		_unblock(w, trip, _portal_entrance(w, int(trip.portal)), floor, v, unit, int(trip.portal), func(f): return _turn_blocker(w, f, unit, face), true)
	return true


## s2-dbg43 (orch round25.right_of_way): `unit` at its staging point waits for the eye while a vehicle there that G13 drives clear stands because
## `unit` is in its way (step_blocked). "go": the drive into the eye keeps clear of it, so going frees it. Else the one at the eye has the right of
## way and `unit` backs off ("back") to the first clear spot of its own floor off that way: its bay, any bay, or further out along the axis; it
## queues again there (as _make_way sends a queued vehicle). "": neither.
static func _eye_way(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary) -> String:
	var pid := int(trip.portal)
	for v in _hulls(floor, unit, w):
		var order: Dictionary = v.get("uorder", {})
		var shut: bool = int(order.get("net13_clear", -1)) == pid and v.has(PARK_WHY) and order.get("target") == v.ufp   # s2-dbg44: sent clear, but every spot it could take is covered (by `unit`, where one is clear with `unit` gone)
		if not shut and (not order.has("stood13") or not g13_drive(order) or (order.get("path", []) as Array).is_empty() \
				or _step_blocker([unit], v, order, float(_def(v).get("speed", 2.0)) * SimWorld.DT).is_empty()):
			continue
		var still := _still(floor, unit, w)
		if not still.any(func(u): return is_same(u, v)):
			still.append(v)   # it stands, though its order says it drives
		var own := minf(0.0, _hull_room([unit.ufp], still, unit))
		if _hull_room([unit.ufp, SimWorld.Network13.Links13.eye(w, pid)], still, unit) >= own:
			return "go"
		var entrance := _portal_entrance(w, pid)
		if shut and not _layout_new(w, entrance, pid, unit, trip):
			continue
		var out := Vector2(1, 0) if portal_zone(w, pid) == "w" else Vector2(0, 1)
		var tries: Array = [_park_try(entrance, floor, unit, w)]
		if shut:
			tries.append_array(_aside(floor, unit, ASIDE_REACH, out))
		tries.append_array(Floor11.bay_points(floor))
		for k in range(1, 9):
			tries.append((unit.ufp as Vector2) + out * float(k))
		for spot in tries:
			if spot == Vector2.INF:
				continue
			var path := Floor11.find_path(floor, unit.ufp, spot, true)
			if path.is_empty() or (path.back() as Vector2).distance_to(spot) > 0.01 or not _spot_clear(floor, unit, spot, w) \
					or _hull_room([unit.ufp] + path, still, unit) < own:
				continue
			var ghost := unit.duplicate()
			ghost.ufacing = _stop_facing(floor, unit, spot)
			ghost.ufp = spot
			if shut:
				var room := floor.duplicate()
				room.vehicles = (floor.vehicles as Array).map(func(u): return ghost if is_same(u, unit) else u)
				var free := _park_try(entrance, room, v, w)
				if free == Vector2.INF or bool(_hull_way(w, room, v, v.ufp, free, pid).blocked):
					continue
			elif _hull_room([v.ufp] + (order.path as Array), [ghost], v) < 0.0:
				continue
			trip.erase("stage")
			trip.erase("turn_until")
			trip.queued = true
			trip.erase(ASIDE_SIG)
			_say(w, trip, MOUTH_WAIT_EYE % _unit_name(v))
			_park_order(int(floor.id), unit, spot, {"net13_clear": pid, "net13_way": int(trip.id)})
			U._track(w, entrance)
			return "back"
	return ""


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
		_drive_on(w, trip, entrance, unit)
		return true
	if w.tick >= int(trip.get("route_retry", 0)):   # B-219: a held vehicle looks again every ROUTE_RETRY ticks
		_drive_to(w, trip, unit, pfloor, target)
	return true


## B-219: the order to drive on `pfloor` to `target` (the staging point or the eye), past the vehicles standing still there as the exit drive does
## (B-070, _clear_way). The floor's own path is used while it keeps ROOM_GAP clear of them. A way with room is followed as given (phase final);
## when a still vehicle leaves no way at all the carrier is held (no order, a Waiting reason, tried again every ROUTE_RETRY ticks): it never
## drives through a parked hull. True when it was given the order.
static func _drive_to(w: SimWorld, trip: Dictionary, unit: Dictionary, pfloor: Dictionary, target: Vector2) -> bool:
	if String(trip.get("kind", "")) != "carrier":   # A58 is for carriers: other vehicles keep the floor's own path, as before B-219
		unit.uorder = {"type": "move", "floor_id": int(pfloor.id), "target": target, "path": [], "phase": "plan", "net13_trip": int(trip.id)}
		var given := _hull_way(w, pfloor, unit, unit.ufp, target, int(trip.portal))
		if bool(given.search):   # s2-dbg43 (round25): the floor's own path touches a standing hull: the way the gate found clear
			unit.uorder.path = given.path
			unit.uorder.phase = "final"
		return true
	var way := _clear_way(w, pfloor, unit, unit.ufp, target, int(trip.portal), true, trip)
	if bool(way.blocked):
		unit.erase("uorder")
		if way.has("escape"):   # B-243: it drives itself out of the hull it was overlapped by, and waits clear of it
			unit.uorder = _escape_order(trip, pfloor, way.escape)
		trip.route_retry = w.tick + ROUTE_RETRY
		_say(w, trip, "Waiting: a parked %s%s" % [_blocker_name([unit.ufp, target], _still(pfloor, unit, w), unit), WAIT_PORTAL_TAIL])
		return false
	if trip.has("route_retry"):   # B-238: it was held and looks again: the way it is given now stands for ROUTE_RETRY ticks (_spoil_step)
		trip.replan_at = w.tick + ROUTE_RETRY
	trip.erase("route_retry")
	if _waits_route(String(trip.get("reason", "")), WAIT_PORTAL_TAIL):
		_say(w, trip, "")
	unit.uorder = {"type": "move", "floor_id": int(pfloor.id), "target": target, "path": way.path, "phase": "plan", "net13_trip": int(trip.id)}
	if not (way.path as Array).is_empty():
		unit.uorder.phase = "final"
	return true


## B-246 (A58): a carrier's drive to the lift on a floor that is not its portal floor (stage lift, Floor11 phase exit) keeps clear of the vehicles
## standing still there as the portal and bay stages do: a vehicle that came to rest on its way is gone round (_spoil_step: a re-plan at most once
## per ROUTE_RETRY ticks, _drive_lift); with no clear way it waits, the vehicle named, and looks again every ROUTE_RETRY ticks (trip.lift13).
## True when it acted.
static func _tick_lift_drive(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary, pfloor: Dictionary) -> bool:
	if String(trip.get("kind", "")) != "carrier" or String(trip.get("stage", "")) != "lift":
		return false
	var floor := Floor11.floor_of(entrance, unit)
	if floor.is_empty() or int(floor.id) == int(pfloor.id):
		return false
	var order: Dictionary = unit.get("uorder", {})
	if trip.has("lift13"):   # held: no order (or its own way out of a hull, escape13) until the next look
		if not order.is_empty() and int(order.get("net13_trip", -1)) != int(trip.id):   # the player's order: _tick_to_portal ends the trip
			trip.erase("lift13")
			trip.erase("route_retry")
			return false
		if (order.is_empty() or order.has("escape13")) and w.tick >= int(trip.get("route_retry", 0)):   # B-252: a stood escape looks again too
			_drive_lift(w, trip, unit, floor, pfloor)
		return true
	if int(order.get("net13_trip", -1)) != int(trip.id) or not _lift_drive(trip, order) or not _way_spoiled(floor, unit, order, w):
		return false
	var act := _spoil_step(w, trip, floor, unit, order, WAIT_LIFT_DRIVE_TAIL)
	if act == "keep":
		return false
	if act == "replan":
		unit.erase("uorder")
		_drive_lift(w, trip, unit, floor, pfloor)
	else:
		trip.lift13 = true
	return true


## B-246: true while the carrier of `trip` drives `order` to the lift to leave its floor for the portal floor (stage lift, Floor11 phase exit).
static func _lift_drive(trip: Dictionary, order: Dictionary) -> bool:
	return String(trip.get("stage", "")) == "lift" and String(order.get("phase", "")) == "exit"


## B-246 (A58): the order that drives carrier `unit` on `floor` to the lift landing and up to its portal floor `pfloor`, past the vehicles standing
## still there by hull boxes (_clear_way), as _drive_off does to a bay on another floor (phase exit, the way given; Floor11 follows it and queues
## for the lift). No way: no order (an overlapped carrier: its own way out, escape13), trip.lift13, the vehicle named, a look again in ROUTE_RETRY.
static func _drive_lift(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary, pfloor: Dictionary) -> void:
	var way := _clear_way(w, floor, unit, unit.ufp, Floor11.lift_at(floor), int(trip.portal), true, trip)
	if bool(way.blocked):
		unit.erase("uorder")
		if way.has("escape"):   # B-243: as in _drive_to
			unit.uorder = _escape_order(trip, floor, way.escape)
		trip.lift13 = true
		trip.route_retry = w.tick + ROUTE_RETRY
		_say(w, trip, "Waiting: a parked %s%s" % [_blocker_name([unit.ufp, Floor11.lift_at(floor)], _still(floor, unit, w), unit), WAIT_LIFT_DRIVE_TAIL])
		return
	if trip.has("route_retry"):   # B-238: as in _drive_to
		trip.replan_at = w.tick + ROUTE_RETRY
	trip.erase("lift13")
	trip.erase("route_retry")
	if _waits_route(String(trip.get("reason", "")), WAIT_LIFT_DRIVE_TAIL):
		_say(w, trip, "")
	var order := {"type": "move", "floor_id": int(pfloor.id), "target": Floor11.lift_at(pfloor), "path": [], "phase": "plan", "net13_trip": int(trip.id)}
	if not (way.path as Array).is_empty():   # Floor11._follow keeps an exit way whose route and landing are the lift's
		order.path = way.path
		order.phase = "exit"
		order.route = "lift"
		order.exit_pos = Floor11.lift_at(floor)
	unit.uorder = order


## B-219 / A55: ticks a vehicle on its portal floor still drives to the eye along the way it was given: the rest of its order's path to
## its target, then (stage approach) the turn at the staging point and the leg from there to the eye; (stage turn) the turn left and that
## leg. No stops or waits counted; the corners the floor rounds make it up to ~15 ticks long early on. The straight line to the eye misses
## the way round a parked hull (B-219, practice B3 keep 1: straight line says entry ~t235, the way t336, this t334-350).
static func eye_ticks(w: SimWorld, trip: Dictionary, unit: Dictionary) -> int:
	var pid := int(trip.portal)
	var eye: Vector2 = SimWorld.Network13.Links13.eye(w, pid)
	var at: Vector2 = unit.get("ufp", eye)
	var stage := String(trip.get("stage", ""))
	var order: Dictionary = unit.get("uorder", {})
	var stop := approach_point(w, pid, unit)
	var goal: Vector2 = order.get("target", stop if stage == "approach" else eye)
	var pts: Array = [at]
	pts.append_array(order.get("path", []))
	pts.append(goal)
	var d := 0.0
	for i in range(1, pts.size()):
		d += (pts[i - 1] as Vector2).distance_to(pts[i])
	if stage == "lift" and goal != stop:   # stepped off the lift: the drive on from its landing to the staging point, the way _drive_to will give
		var pfloor := _portal_floor(w, pid)
		var way: Array = _clear_way(w, pfloor, unit, goal, stop, pid, true).path
		pts = [goal] + way if not way.is_empty() else _drive_pts(pfloor, goal, stop)
		if (pts[pts.size() - 1] as Vector2) != stop:
			pts.append(stop)
		for i in range(1, pts.size()):
			d += (pts[i - 1] as Vector2).distance_to(pts[i])
		goal = stop
	var turn := 0
	if stage == "approach" or stage == "turn" or stage == "lift":
		if goal != eye:
			d += goal.distance_to(eye)
		var face := wrapf(exit_angle(w, pid) + PI, -PI, PI)
		if stage == "turn":
			turn = maxi(0, int(trip.get("turn_until", w.tick)) - w.tick)
		else:
			var last: Vector2 = pts[pts.size() - 2]
			var head := (goal - last).angle() if goal.distance_to(last) > 0.01 else float(unit.get("ufacing", face))
			turn = ceili(absf(angle_difference(head, face)) / (turn_rate(unit) * SimWorld.DT)) + 2
	return int(ceil(d * 1000.0 / float(maxi(1, int(trip.step))))) + turn


## B-219 (A58): a carrier drives off from the portal eye to its bay (after it came out, or once it has risen from an unload) past the vehicles
## standing still on that floor, by hull boxes as on the way in. To a bay on another floor it drives to the lift landing (phase exit, the way
## given; Floor11 follows it and rides up); to one on this floor, the way as given (phase final). No way: it stays at the eye, the order kept in
## trip.exit13 and tried again every ROUTE_RETRY ticks (_tick_to_bay). Other vehicles take `order` as it is (B-070 chose their way in _to_bay).
static func _drive_off(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary, order: Dictionary) -> void:
	if String(trip.get("kind", "")) != "carrier" or order.is_empty() or not unit.has("ufp"):
		unit.uorder = order
		return
	var floor := Floor11.floor_of(entrance, unit)
	var here := int(order.get("floor_id", floor.id)) == int(floor.id)
	if here:   # its home by list index can be the spot a vehicle parked before it still stands on (Floor11 keeps poses, not indices)
		order.target = _free_spot(floor, unit, order.target, w)
	var way := _clear_way(w, floor, unit, unit.ufp, order.target if here else Floor11.lift_at(floor), int(trip.portal), true, trip)
	if bool(way.blocked):
		trip.exit13 = order
		if way.has("escape"):   # B-243: as in _drive_to
			unit.uorder = _escape_order(trip, floor, way.escape)
		trip.route_retry = w.tick + ROUTE_RETRY
		_say(w, trip, "Waiting: a parked %s%s" % [_blocker_name([unit.ufp, order.target if here else Floor11.lift_at(floor)], _still(floor, unit, w), unit), WAIT_OFF_TAIL])
		return
	if trip.has("route_retry"):   # B-238: as in _drive_to
		trip.replan_at = w.tick + ROUTE_RETRY
	trip.erase("exit13")
	trip.erase("route_retry")
	if _waits_route(String(trip.get("reason", "")), WAIT_OFF_TAIL):
		_say(w, trip, "")
	if not (way.path as Array).is_empty():
		order.path = way.path
		order.phase = "final" if here else "exit"
		if not here:   # Floor11._follow keeps an exit way whose route and landing are the lift's
			order.route = "lift"
			order.exit_pos = Floor11.lift_at(floor)
	unit.uorder = order


const WAIT_OFF := "Waiting: a parked vehicle blocks the way to its bay."   # the words with no vehicle to name
const WAIT_OFF_TAIL := " blocks the way to its bay."
const WAIT_PORTAL_TAIL := " blocks the way to the portal."
const WAIT_LIFT_DRIVE_TAIL := " blocks the way to the lift."   # B-246: the drive to the lift on a floor that is not the portal floor


## B-237: true when `reason` is the route wait that ends in `tail`, whichever vehicle it names.
static func _waits_route(reason: String, tail: String) -> bool:
	return reason.begins_with("Waiting: a parked ") and reason.ends_with(tail)


## B-237 (A58): true when a vehicle came to rest, after the carrier `unit` was given `order`, on the way it still has to drive on `floor` (the
## rest of the order's path, the pose it stops at): that way touches a still hull, and touches it more than the carrier's own pose does.
static func _way_spoiled(floor: Dictionary, unit: Dictionary, order: Dictionary, w: SimWorld = null) -> bool:
	if not (String(order.get("phase", "")) in ["final", "exit"]) or (order.get("path", []) as Array).is_empty() or not unit.has("ufp"):
		return false
	var still := _still(floor, unit, w)
	if still.is_empty():
		return false
	var room := _hull_room([unit.ufp] + (order.path as Array), still, unit)
	return room < _room_floor(_hull_room([unit.ufp], still, unit))   # B-238: its own pose only when the way touches (min(0, .) is then the pose)


## B-238 (A58): `_way_spoiled` has said a vehicle came to rest on the carrier's way. A carrier re-plans at most once per ROUTE_RETRY ticks
## (trip.replan_at): "replan" when the time is due; else "keep" while its next step stays clear, else "stop": it stops with no order, a named
## reason, and looks again when the time is due (route_retry). Never a step into a hull.
static func _spoil_step(w: SimWorld, trip: Dictionary, floor: Dictionary, unit: Dictionary, order: Dictionary, tail: String) -> String:
	if w.tick >= int(trip.get("replan_at", 0)):
		trip.replan_at = w.tick + ROUTE_RETRY
		return "replan"
	if not _way_imminent(floor, unit, order, w):
		return "keep"
	var still := _still(floor, unit, w)
	unit.erase("uorder")
	trip.route_retry = int(trip.replan_at)
	_say(w, trip, "Waiting: a parked %s%s" % [_blocker_name([unit.ufp] + (order.path as Array), still, unit), tail])
	return "stop"


## B-238: true when the way ahead of the carrier, as far as one tick takes it plus IMMINENT_SLACK tiles, touches a still hull more than its own pose.
static func _way_imminent(floor: Dictionary, unit: Dictionary, order: Dictionary, w: SimWorld = null) -> bool:
	return _touches_ahead(_still(floor, unit, w), unit, order, float(_def(unit).get("speed", 2.0)) * SimWorld.DT + IMMINENT_SLACK)


## B-241 (A58): true when the step a carrier `unit` is about to take along `order.path` (`speed` tiles, this tick) on `floor` brings its hull into
## a still vehicle, more than its own pose touches one. Floor11 movement asks it right before the step: a vehicle can come to rest after the last
## trips pass (a Hold given this tick, an order that ended earlier in the same movement pass), which _spoil_step has not seen yet. The carrier
## then stands this tick, its order kept; the trips pass after movement stops it or finds a way round (_spoil_step). s2-dbg42: every G13-driven vehicle (g13_drive) too; a player's own order: false.
## B-242: it also says why (_note_step_block), so every drive stage shows the wait, not only those with a trips spoil check.
static func step_blocked(w: SimWorld, floor: Dictionary, unit: Dictionary, order: Dictionary, speed: float) -> bool:
	order.erase("stood13")   # B-247: decided again at every step
	var plain := plain_drive(unit, order)   # B-263: a carrier with no trip; s2-dbg53: any vehicle under a plain order
	if plain:
		order.erase("wait13")   # decided again at every step, as stood13
	if order.has(BLOCK_WAS):   # s2-dbg42: the stand is decided again at every step; its own reason comes back once it may step
		if String(order[BLOCK_WAS]) != "":
			order.wait13 = order[BLOCK_WAS]
		else:
			order.erase("wait13")
		order.erase(BLOCK_WAS)
	if not (plain or carrier_order(w, unit) or g13_drive(order)) or (order.get("path", []) as Array).is_empty() or not unit.has("ufp"):
		return false
	var any: bool = plain or carrier_order(w, unit) or _net(w).trips.get(int(order.get("net13_trip", -1)), {}).has("go13")   # s2-dbg52: one the jam rule lets go past the hall's rules minds every hull; A58.moving: a carrier counts every hull; round24 (3): any other G13-driven vehicle the standing ones
	var v := _step_blocker(_hulls(floor, unit, w), unit, order, speed)   # B-255 (A58.moving): a driving one too; s2-dbg53: for every vehicle, whatever its order
	if v.is_empty() and not any and not _makes_way(order):   # s2-dbg46: nor any step while one that makes way still drives across the rest of its way
		v = _step_blocker(_hulls(floor, unit, w).filter(func(m): return _moving(m) and _makes_way(m.uorder)), unit, order, INF)
	if v.is_empty():
		order.erase(PASSING)
		return false
	if (plain or not carrier_order(w, unit)) and not _moving(v) and _replan_plain(w, floor, unit, order):   # B-263: a way round the still hulls to the same end spot (A58.moving: planning uses standing hulls)
		v = _step_blocker(_hulls(floor, unit, w), unit, order, speed)
		if v.is_empty():
			order.erase(PASSING)
			return false
	var waits := false
	if _moving(v) and not is_carrier(unit):   # s2-dbg53: for one that drives by it only waits: it is no standing hull yet, or that one, whose spot is beside it, stopped for it too
		if not order.has(PASSING):
			order[PASSING] = w.tick
		waits = w.tick - int(order[PASSING]) < PASS_WAIT
	if not waits:
		order.stood13 = true   # B-247: it stands this tick; others see its hull as still (_moving)
	if not plain and not order.has("net13_trip"):
		order[BLOCK_WAS] = order.get("wait13", "")   # s2-dbg42: its own reason (a make-way order's) is kept under the stand's
	_note_step_block(w, unit, order, v)
	return true


## s2-dbg46: true for the order of a vehicle that backs off (net13_way) or makes way (WAY_KEY). The one it goes for stands until its whole way is
## clear of it (step_blocked): creeping after it took the room the mover's hull needs to turn. A mover that stands itself (stood13) is a standing
## hull again, judged step by step, so the two never wait for each other here.
static func _makes_way(order: Dictionary) -> bool:
	return order.has("net13_way") or bool(order.get(WAY_KEY, false))


## s2-dbg42 (orch round24.overlap_class (3)): true when `order` was written by G13 itself (a trip leg of any vehicle, a G13 park order, a
## borer's drive to the eye): Floor11._walk_clear gives its every step the A58 check (step_blocked): a step that deepens an overlap with any hull
## is not taken; the vehicle stands and its trip or order names the vehicle in its way. A player's own order is G12 movement (A58.moving).
static func g13_drive(order: Dictionary) -> bool:
	return G13_KEYS.any(func(k): return order.has(k))


const G13_KEYS := ["net13_trip", PARK_KEY, "net13_bore", "net13_line", "find13", "haul13"]   # s2-dbg42 (slice 6: the last two): the keys of the orders G13 writes: a trip leg, a park order, a borer's drive to the eye (Links13._send_to_eye)
const BLOCK_WAS := "block_was13"   # s2-dbg42: an order's own wait13 while a stand's reason shows (saved with the order; G13 only)


const PASSING := "pass13"   # s2-dbg53: order key: the tick it first stood for one that drives by (saved; gone at its next step)
const PASS_WAIT := 20       # ticks it does so before it counts as standing: two that stand for each other then look for a way round
const WAIT_PASSING := "Waiting: a %s is passing."   # B-255 (A58.moving): a driving vehicle right ahead; the carrier stands and looks again
const WAIT_PASSING_AN := "Waiting: an %s is passing."   # B-273: the same for a name said with a vowel sound (IFV, MB-10 ...)

## B-273: "a" or "an" before a vehicle name, by how it is said: an initialism letter by letter (an IFV, an APC, an MB-10, an SAM, a UGV, a TOW),
## a word by its first sound (an Anvil, an Orca, a Unicorn, an Umbra, an hour-class, a Dray).
const AN_LETTERS := "AEFHILMNORSX"   # letters whose name starts with a vowel sound
const A_PREFIXES := ["uni", "use", "usu", "uti", "ute", "eu", "one", "once"]   # a vowel letter said with a consonant sound
const AN_PREFIXES := ["hour", "honest", "honor", "heir"]   # a silent h
static func article(name: String) -> String:
	var head := name.strip_edges().split(" ")[0].split("-")[0]
	if head == "":
		return "a"
	var low := head.to_lower()
	if head.length() >= 2 and head == head.to_upper() and head != low:
		return "an" if AN_LETTERS.contains(head.substr(0, 1)) else "a"
	for p in AN_PREFIXES:
		if low.begins_with(String(p)):
			return "an"
	for p in A_PREFIXES:
		if low.begins_with(String(p)):
			return "a"
	return "an" if "aeiou".contains(low.substr(0, 1)) else "a"


## B-273: "a <name>" / "an <name>".
static func with_article(name: String) -> String:
	return "%s %s" % [article(name), name]


## B-255 / B-273: the words of a stand for a driving vehicle `name`.
static func passing_words(name: String) -> String:
	return (WAIT_PASSING_AN if article(name) == "an" else WAIT_PASSING) % name
const WAIT_PLAIN_TAIL := " blocks its way."   # B-263: a carrier with no trip, under a plain order, stands for a parked hull


## B-263 (orch carrier.g12move): true for a carrier with no trip driving under a plain move order (the player's own, or a G13 move-off).
## It gets the A58 step check too; the order is kept (its type and end spot as given, not dropped) and its reason sits on the order (wait13).
## s2-dbg53 (orch s2.jam_rule: no vehicle ever drives into another, whichever order moves it): so does any vehicle under the player's own order: an IFV sent
## to a bay drove through the slower carrier that was stepping aside for it.
static func plain_drive(unit: Dictionary, order: Dictionary) -> bool:
	return not order.has("net13_trip") and String(order.get("type", "")) in MOVING_ORDERS and (is_carrier(unit) or not g13_drive(order))


## B-263: a plain carrier order (the player's own, or a fit-out's move-off, FullFloor13._move_off) whose carrier a still hull stands in front of
## gets a way round the still hulls to the end of its path, as a trip's drive does (the hull corners, then the long way round past them), looked
## for at most once every ROUTE_RETRY ticks; its type and end spot stay as given (s2-dbg29, need b263.b235). None that ends clear: it stands with its
## reason and looks again. True when a way was found: order.path is then that way.
static func _replan_plain(w: SimWorld, floor: Dictionary, unit: Dictionary, order: Dictionary) -> bool:
	if w.tick < int(order.get("replan13", -1)):
		return false
	order.replan13 = w.tick + ROUTE_RETRY
	var path: Array = order.path
	var from: Vector2 = unit.ufp
	var target: Vector2 = path[path.size() - 1]
	var still := _still(floor, unit, w)
	var g := Floor11._grid(floor)
	var lk := Floor11.locked(floor)
	var side := 0.5 * float(_bays(unit)) + 0.1   # as _clear_way_run
	var nodes: Array = [from, target]
	for p in _hull_nodes(unit, still, true):
		if Floor11._enter(g, Vector2i(floori(p.x), floori(p.y)), true):
			nodes.append(p)
	var start := _own_room(_hull_room([from], still, unit))
	var found := _find_way(nodes, g, lk, still, unit, side, _hull_room([from] + path, still, unit), true, start)
	if float(found.best) < start or (found.way as Array).is_empty():
		return false
	var pts: Array = []
	for i in (found.way as Array).slice(1):
		pts.append(nodes[i])
	order.path = pts
	order.erase("back13")
	return true


## B-242 (A58): the carrier stands this tick for hull `v` right ahead: its trip says "Waiting: a parked <name> ..." (the tail follows the drive:
## to its bay, else to the portal, the lift landing included) and remembers the tick (trip.step_block13, an int), so that the trips pass of
## this same tick does not clear the wait (_clear_wait); the tick after a free step it does.
## B-255 (A58.moving): `v` driving: "Waiting: a <name> is passing." B-252: an escape13 order on the lift drive (trip.lift13) has the lift tail.
static func _note_step_block(w: SimWorld, unit: Dictionary, order: Dictionary, v: Dictionary) -> void:
	var name := String(_def(v).get("name", v.get("def", "vehicle")))
	if not order.has("net13_trip"):   # B-263: no trip; it says why on its order, and stands until the step is clear
		order.wait13 = passing_words(name) if _moving(v) else "Waiting: a parked %s%s" % [name, WAIT_PLAIN_TAIL]
		return
	var trip: Dictionary = _net(w).trips.get(int(order.net13_trip), {})
	if trip.is_empty():
		return
	trip.step_block13 = w.tick
	if _moving(v):
		_say(w, trip, passing_words(name))
		return
	var tail := WAIT_OFF_TAIL if String(trip.get("phase", "")) == "to_bay" else WAIT_PORTAL_TAIL
	if tail == WAIT_PORTAL_TAIL and (_lift_drive(trip, order) or trip.has("lift13")):   # B-246: on its way to the lift on another floor
		tail = WAIT_LIFT_DRIVE_TAIL
	_say(w, trip, "Waiting: a parked %s%s" % [name, tail])


## B-238 / B-241: true when the way of `unit` along `order.path`, as far as `left` tiles, touches a hull of `still` more than its own pose does.
static func _touches_ahead(still: Array, unit: Dictionary, order: Dictionary, left: float) -> bool:
	return not _step_blocker(still, unit, order, left).is_empty()


const CORNER_LOOK := 0.002   # B-354 (dbg56): tiles past a corner always measured: a step that ends a hair behind one turns the vehicle (Floor11._walk), and _hull_room takes the old facing for so short a leg


## B-255 (A58.moving): the hull of `hulls` that the way of `unit` along `order.path`, as far as `left` tiles, touches more than its own pose
## touches that same hull (each hull on its own: an overlap with one never lets the carrier into another); the one it comes nearest, or {}.
static func _step_blocker(hulls: Array, unit: Dictionary, order: Dictionary, left: float) -> Dictionary:
	var at: Vector2 = unit.ufp
	var pts: Array = [at]
	for p in order.path:
		var d := at.distance_to(p)
		if d >= left:
			pts.append(at.move_toward(p, maxf(left, CORNER_LOOK)))
			break
		pts.append(p)
		left -= d
		at = p
	var best := {}
	var least := INF
	for v in hulls:
		var room := _hull_room(pts, [v], unit)
		if room < _deep_floor(unit, v) and room < least:
			least = room
			best = v
	return best


## B-238 / B-243: the least room a carrier's way may keep against the still hulls: 0 while its pose is clear (it never touches), else as deep as
## its pose already overlaps one (never deeper; B-243 _escape drives it out). The pose measured again along a leg (facing from the leg, not the
## stored one) differs by float noise, OVERLAP_EPS, which does not count as deeper.
## B-270: the one "not deeper" rule, the same tolerance as _escape_run's (ESCAPE_EPS is OVERLAP_EPS): a way out _escape found is never
## refused step by step when driven. A clear pose still keeps 0: no step into a hull it does not already overlap (A58).
static func _room_floor(pose: float) -> float:
	return pose - OVERLAP_EPS if pose < OVERLAP_EPS else 0.0   # s2-dbg53: one that just touches: _own_room


## s2-dbg53: the least room a way or a step from a pose with `pose` to spare needs: none, less than nothing only where it overlaps already. Two hulls a tile
## wide in lanes a tile apart touch exactly (gap 0.0000001): along that hull the rounding of the measure alone (OVERLAP_EPS) never holds one.
static func _own_room(pose: float) -> float:
	return pose - OVERLAP_EPS if pose >= 0.0 and pose < OVERLAP_EPS else minf(0.0, pose)


const OVERLAP_EPS := 0.0001   # B-243 / B-270: tiles a pose may read deeper by rounding alone (Vector2 is 32-bit; overlapped carriers only)
const OVERLAP_START := "overlap13"   # B-284: the unit key {hull id: the shallowest room reached against it} while they overlap (saved, G13; pruned every tick)


## B-284 (orch ruling, supersedes escape.creep): the step check's "not deeper" floor against hull `v`, a ratchet kept on the carrier per hull
## (OVERLAP_START, gone once clear): the shallowest room its pose has reached since the overlap began, minus OVERLAP_EPS. It only gets
## shallower, so a step that ends deeper than the best so far is refused, a player order across the hull too. The pose is measured as the step
## is: Floor11 turns the carrier to the leg it drives, so its pose stands at that leg's facing; a way's first pose at a new leg's facing (a turn)
## counts as a step. Only a pose reached raises it, never a way only asked about. A pose more than OVERLAP_EPS below it was not reached by a step
## of its own (each ends no deeper than the floor): something else drove it deeper, and it starts again from there (B-243 / B-270 get it out).
static func _deep_floor(unit: Dictionary, v: Dictionary) -> float:
	var id := int(v.id)
	var pose := _hull_room([unit.ufp], [v], unit)
	var start: Dictionary = unit.get(OVERLAP_START, {})
	if pose >= 0.0:
		if start.erase(id) and start.is_empty():
			unit.erase(OVERLAP_START)
		return _room_floor(pose)
	if not start.has(id) or pose < float(start[id]) - OVERLAP_EPS:
		start[id] = pose
	else:
		start[id] = maxf(float(start[id]), pose)   # the ratchet
	unit[OVERLAP_START] = start
	return _room_floor(float(start[id]))


## B-285 (orch ruling): every tick, the OVERLAP_START entries of the vehicles of `entrance` go for each hull that does not overlap them now
## (gone, dead, on another floor, in a lift cabin, moved away); a unit in the cabin keeps none. Floor11.tick calls it (G13 only).
static func prune_overlaps(w: SimWorld, entrance: Dictionary) -> void:
	for floor in entrance.get("understrike_floors", []):
		for unit in floor.get("vehicles", []):
			if not unit.has(OVERLAP_START):
				continue
			var start: Dictionary = unit[OVERLAP_START]
			var hulls := [] if Floor11.in_cabin(entrance, int(unit.id)) or not unit.has("ufp") else _hulls(floor, unit, w)
			for id in _sorted(start):
				var keep := false
				for v in hulls:
					if int(v.id) == int(id):
						keep = _hull_room([unit.ufp], [v], unit) < 0.0
						break
				if not keep:
					start.erase(id)
			if start.is_empty():
				unit.erase(OVERLAP_START)


## B-219: `target` when the hull of `unit` there is clear of every still vehicle on `floor`, else the first bay of the floor that is, else `target`.
static func _free_spot(floor: Dictionary, unit: Dictionary, target: Vector2, w: SimWorld = null) -> Vector2:
	var still := _still(floor, unit, w)
	if still.is_empty() or _hull_room([target], still, unit) >= 0.0:
		return target
	for p in Floor11.bay_points(floor):
		if _hull_room([p], still, unit) >= 0.0:
			return p
	return target


## B-219 (A58): where a vehicle on a trip steps off the lift onto `floor`: the first of the landing's spread spots (Floor11._landing, its own
## first, then the next ids') whose hull, facing as it rode, keeps clear of every vehicle standing still there; Vector2.INF when none does
## (lift_held). With nothing parked there it is the vehicle's own spot, as G12 sets it. `riders`: more hulls that will stand still there
## (lift_spots: the cabin's own riders, at the spot G12 sets them down on).
## B-243 (A58): every hull on the floor counts, a driving one too: a vehicle given an order this tick still covers the landing until it has
## driven off it, so the carrier stays in the cabin until it has.
static func lift_landing(floor: Dictionary, unit: Dictionary, riders: Array = [], w: SimWorld = null) -> Vector2:
	var still := _hulls(floor, unit, w)
	for r in riders:
		if int(r.id) != int(unit.id):
			still.append(r)
	for j in LANDING_SPOTS:
		var p := Floor11._landing({"id": int(unit.id) + j}, "lift", floor)
		if still.is_empty() or _hull_room([p], still, unit) >= 0.0:
			return p
	return Vector2.INF


## B-235 (A58): where each carrier in the cabin for `floor` steps off, by id, decided once for the whole cabin before anyone gets off: clear of
## the vehicles standing still there and of the cabin's own vehicles with no order (they are set down at their G12 spot, Floor11._landing,
## and stand still there). Vector2.INF for a carrier with no clear spot: it stays in the cabin and is tried again (Floor11._tick_transfer).
## B-243 (A58): clear of every hull there, driving or not, and of every rider that is not a carrier (with an order or not, it is set down at
## its G12 spot on this same tick and covers it until it drives off).
static func lift_spots(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit_ids: Array) -> Dictionary:
	var riders: Array = []
	for id in unit_ids:
		var r := Floor11.find_unit(entrance, int(id))
		if not r.is_empty() and Floor11.is_vehicle(entrance, r) and not _lands_clear(w, r):
			var ghost := r.duplicate()
			ghost.ufp = Floor11._landing(r, "lift", floor)
			riders.append(ghost)
	var spots := {}
	for id in unit_ids:
		var unit := Floor11.find_unit(entrance, int(id))
		if not unit.is_empty() and Floor11.is_vehicle(entrance, unit) and not _lands_clear(w, unit):
			# B-288 (orch ruling): any other vehicle is set down at its G12 spot only when no hull standing on the floor covers it; else it waits
			# in the cabin and says why (its cabin-mates are not counted: G12 sets them down side by side)
			var own := Floor11._landing(unit, "lift", floor)
			var still := _hulls(floor, unit, w)
			var clear := still.is_empty() or _hull_room([own], still, unit) >= 0.0
			var spot := own
			if not clear:   # B-288.tests (orch): a clear spot at the landing if one exists, the same search carriers use; else it waits
				spot = lift_landing(floor, unit, riders, w)
				for g in riders:
					if int(g.id) == int(unit.id):
						g.ufp = spot if spot != Vector2.INF else Vector2(-99, -99)   # its ghost stands where it is set down (or nowhere)
			spots[int(id)] = spot
			_note_lift_block(w, floor, unit, [], spot == Vector2.INF)
		elif not unit.is_empty() and Floor11.is_vehicle(entrance, unit):
			var spot := lift_landing(floor, unit, riders, w)
			spots[int(id)] = spot
			_note_lift_block(w, floor, unit, riders, spot == Vector2.INF)
			if spot != Vector2.INF:   # B-236: the next carrier keeps clear of the spot just chosen (cabin order, same A58 gap rule)
				var ghost := unit.duplicate()
				ghost.ufp = spot
				riders.append(ghost)
	return spots


## B-288 (orch ruling): a vehicle the lift sets down on `floor` with no order (its trip cancelled while it rode, or a Stop in the cabin) drives
## off the landing to its own spot there (_park_spot: never on the landing), so the next rider is never set down on it. Floor11._tick_transfer.
static func clear_landing(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> void:
	var spot := _park_spot(entrance, floor, unit, w)
	if spot.distance_to(unit.ufp) < 0.01:
		return   # no spot (it says why: PARK_WHY) or already there
	_park_order(int(floor.id), unit, spot)
	U._track(w, entrance)


## dbg35 (orch B-288.tests): each tick a vehicle held in the cabin for `floor` (`blocked`: no clear spot at the landing; not a carrier) has
## the landing cleared for it: a vehicle (not a carrier: A58 moves it) standing there with no order whose hull covers one of the rider's landing spots drives to the first
## of its own spot (_park_spot) and the floor's bays where, facing as it drives there, it keeps clear of the other hulls and leaves a landing
## spot clear for the rider. The rider is never set down on a hull and never waits for ever behind a vehicle that can make way.
## Floor11._tick_transfer (G13 only), the cabin's riders in their order, the floor's vehicles in theirs.
## dbg36: it never moves a vehicle the player told to stay (Hold is an order, so it is never picked); it moves one vehicle
## at a time per floor (none while one is still making way: no two vehicles shuffled back and forth), and that vehicle's order says why
## (wait13, named for the rider: its card shows it). A rider nothing can make way for waits in the cabin and says why (_note_lift_block).
static func make_landing_way(w: SimWorld, entrance: Dictionary, floor: Dictionary, blocked: Array) -> void:
	for v in floor.get("vehicles", []):
		if bool(v.get("uorder", {}).get(WAY_KEY, false)):
			return   # one vehicle makes way at a time; the rest is decided again once it has
	for id in blocked:
		var rider := Floor11.find_unit(entrance, int(id))
		if rider.is_empty() or _lands_clear(w, rider):
			continue
		var pts: Array = []
		for j in LANDING_SPOTS:
			pts.append(Floor11._landing({"id": int(rider.id) + j}, "lift", floor))
		var hulls := _hulls(floor, rider, w)
		for v in hulls:
			if not (v.get("uorder", {}) as Dictionary).is_empty() or is_carrier(v) or v.has("refit13") \
					or not pts.any(func(p): return _hull_room([p], [v], rider) < 0.0):
				continue
			var spot := _way_spot(entrance, floor, v, hulls, pts, rider, w)
			if spot != Vector2.INF:
				_park_order(int(floor.id), v, spot, {WAY_KEY: true, "wait13": WAIT_WAY % _unit_name(rider)})   # B-309 (orch round23): checked again each tick (retry_parks), like every G13 order to a spot
				U._track(w, entrance)
				return


const WAY_KEY := "way13"   # dbg36: on the order of a vehicle making way at the lift landing (make_landing_way; saved with the order; G13 only)
const WAIT_WAY := "Making way: the %s needs the lift landing."


## dbg35: where `v` makes way (make_landing_way), Vector2.INF when nowhere will do. Its hull there faces the way it drives.
static func _way_spot(entrance: Dictionary, floor: Dictionary, v: Dictionary, hulls: Array, pts: Array, rider: Dictionary, w: SimWorld) -> Vector2:
	var tries: Array = ([_park_try(entrance, floor, v, w)] as Array).filter(func(c): return c != Vector2.INF)   # B-297: a query: nothing written on `v`
	tries.append_array(Floor11.bay_points(floor))
	for c in tries:
		var spot: Vector2 = c
		if spot.distance_to(v.ufp) < 0.01 or Floor11.find_path(floor, v.ufp, spot, true).is_empty() or not _spot_clear(floor, v, spot, w):   # B-309 (orch round23): free by the same test as every G13 spot (a hull driving to it holds it)
			continue
		var ghost: Dictionary = (v as Dictionary).duplicate()
		ghost.ufp = spot
		ghost.ufacing = (spot - (v.ufp as Vector2)).angle()
		var others: Array = hulls.filter(func(u): return not is_same(u, v))
		if not others.is_empty() and _hull_room([spot], others, ghost) < 0.0:
			continue
		others.append(ghost)
		if pts.any(func(p): return _hull_room([p], others, rider) >= 0.0):
			return spot
	return Vector2.INF


## B-262 (orch ruling): true when the hull of `unit` standing at `at`, at any heading, would cover one of the lift-landing spots (the
## LANDING_SPOTS spread of Floor11._landing). No G13-issued relocation leaves a vehicle there (FullFloor13._move_spot).
static func on_landing(unit: Dictionary, at: Vector2, floor := {}) -> bool:
	var reach := _hull_half(unit).length()
	for k in LANDING_SPOTS:
		if at.distance_to(Floor11._landing({"id": k}, "lift", floor)) <= reach:
			return true
	return false


## B-219 (A58): true while a carrier in the cabin for `floor` has no clear spot to step off onto: it stays on the lift (lift_spots).
static func lift_held(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit_ids: Array) -> bool:
	return lift_spots(w, entrance, floor, unit_ids).values().has(Vector2.INF)


const WAIT_LIFT := "Waiting: a parked vehicle covers the lift landing."   # the words with no vehicle to name
const WAIT_LIFT_TAIL := " covers the lift landing."
const CABIN_WHY := "cabin_why13"   # B-277: the unit key of that reason (saved with the unit; G13 only)


## B-237: remembers (or forgets) on the carrier's trip which vehicle covers its landing, for the reason lift_wait says.
## B-271 (orch ruling): every carrier held in the cabin, trip or not, also says it on its order (wait13, the trip lift wait's words), and
## stops saying it when it steps off.
static func _note_lift_block(w: SimWorld, floor: Dictionary, unit: Dictionary, riders: Array, held: bool) -> void:
	var order: Dictionary = unit.get("uorder", {})
	var trip: Dictionary = _net(w).trips.get(int(order.get("net13_trip", -1)), {})
	if not held:
		unit.erase(CABIN_WHY)
		trip.erase("lift_block13")
		if _waits_lift(String(order.get("wait13", ""))):
			order.erase("wait13")
		return
	var all := _hulls(floor, unit, w)   # B-243: the same hulls lift_landing keeps clear of
	for r in riders:
		if int(r.id) != int(unit.id):
			all.append(r)
	var name := _blocker_name([Floor11._landing(unit, "lift", floor)], all, unit)
	if not trip.is_empty():
		trip.lift_block13 = name
	var why := "Waiting: a parked %s%s" % [name, WAIT_LIFT_TAIL]
	if unit.has("uorder"):
		order.wait13 = why
		unit.erase(CABIN_WHY)   # B-278: an order given in the cabin carries the reason from now on
	else:
		unit[CABIN_WHY] = why   # B-277: no order (its trip was cancelled while it rode) to carry it: it sits on the unit until it steps off


const WAIT_CABIN := "Waiting: the %s waits in the lift: a parked %s covers B%d's lift landing."   # B-271: lift users queued behind a held carrier (FullFloor13._move_words' words)
const WAIT_CABIN_MARK := " waits in the lift: a parked "


## B-271 (orch ruling): while a carrier waits in the cabin at `dest` (`held`, its ids; a parked hull covers its landing), every lift user queued
## behind it says why on its order (wait13), and so does every carrier `aboard` re-ordered to another floor (the cabin stays while one is
## held, B-278); with none held it clears those words. Floor11._tick_transfer calls it at the landing (G13 only).
static func cabin_wait(w: SimWorld, entrance: Dictionary, dest: Dictionary, held: Array, aboard: Array = []) -> void:
	var words := ""
	if not held.is_empty():
		var car := Floor11.find_unit(entrance, int(held[0]))
		words = WAIT_CABIN % [String(_def(car).get("name", car.get("def", "carrier"))), _blocker_name([Floor11._landing(car, "lift", dest)], _hulls(dest, car, w), car), Floor11.floor_index(entrance, int(dest.id)) + 1]
	var ids: Array = aboard.duplicate()   # B-278: carriers re-ordered in the cabin wait behind it too (the cabin stays while it is held)
	for q in entrance.get("understrike_transfer_queue", []):
		ids.append(int(q.id))
	for id in ids:
		var u := Floor11.find_unit(entrance, int(id))
		if not u.has("uorder"):
			continue
		if words != "":
			u.uorder.wait13 = words
		elif String(u.uorder.get("wait13", "")).contains(WAIT_CABIN_MARK):
			u.uorder.erase("wait13")


## B-278 (orch ruling): true when carrier `id`, in the lift cabin stopped at floor `to`, has an order to another floor of this bunker (one
## given in the cabin, or its source floor): it is never set down at `to` and never leaves the cabin there; the cabin takes it to that floor,
## where it steps off only onto a clear spot (lift_spots). Floor11._tick_transfer.
static func rides_on(w: SimWorld, entrance: Dictionary, id: int, to: int) -> bool:
	var unit := Floor11.find_unit(entrance, id)
	if unit.is_empty() or not Floor11.is_vehicle(entrance, unit) or not _lands_clear(w, unit):
		return false
	var order: Dictionary = unit.get("uorder", {})
	return order.has("floor_id") and int(order.floor_id) != to and Floor11.floor_index(entrance, int(order.floor_id)) >= 0 \
		and U.sector_operational(U._floor(entrance, int(order.floor_id)))   # B-354: a lost floor would keep the cabin: it waits for the lift outside


## B-354: those of the riders `ids` the cabin stopped at floor `to` can take to the floor they are ordered to instead: that floor works and has room for
## them (the floor they boarded on still counts them). A vehicle ordered back while it rode, with its landing covered, stayed in the cabin for ever.
static func takes_along(w: SimWorld, entrance: Dictionary, ids: Array, to: int) -> Array:
	var out: Array = []
	var taken := {}
	for id in ids:
		var unit := Floor11.find_unit(entrance, int(id))
		var dest := U._floor(entrance, int((unit.get("uorder", {}) as Dictionary).get("floor_id", -1)))
		if dest.is_empty() or int(dest.id) == to or not U.sector_operational(dest):
			continue
		if Floor11.is_vehicle(entrance, unit) and int(Floor11.floor_of(entrance, unit).get("id", -1)) != int(dest.id) and not SimWorld.Network13.passing_to(w, unit, dest):
			var n := int(taken.get(int(dest.id), 0)) + _bays(unit)
			if Floor11.vehicle_capacity(dest) - U.bays_used(dest) - Floor11.reserved_bays(dest) < n:
				continue
			taken[int(dest.id)] = n
		out.append(int(id))
	return out


static func _waits_lift(reason: String) -> bool:
	return reason == WAIT_LIFT or (reason.begins_with("Waiting: a parked ") and reason.ends_with(WAIT_LIFT_TAIL))


## B-235: says (held) or clears the carrier trip's lift-landing wait.
static func lift_wait(w: SimWorld, unit: Dictionary, held: bool) -> void:
	var trip: Dictionary = _net(w).trips.get(int((unit.get("uorder", {}) as Dictionary).get("net13_trip", -1)), {})
	if trip.is_empty():
		return
	if held:
		_say(w, trip, "Waiting: a parked %s%s" % [String(trip.get("lift_block13", "vehicle")), WAIT_LIFT_TAIL])
	elif _waits_lift(String(trip.get("reason", ""))):
		trip.erase("lift_block13")
		_say(w, trip, "")


## B-219: true when `unit` drives a carrier trip (its order names one). A58 is for carriers: other trip vehicles step off where G12 sets them.
static func carrier_order(w: SimWorld, unit: Dictionary) -> bool:
	var order: Dictionary = unit.get("uorder", {})
	if not order.has("net13_trip"):
		return false
	return String((_net(w).trips.get(int(order.net13_trip), {}) as Dictionary).get("kind", "")) == "carrier"


## B-258 (A58.moving): a lift never sets a carrier down on a hull, whatever its trip state: a carrier whose trip was cancelled while it rode
## the cabin (no order left) steps off clear too, or stays in the cabin until a spot is clear (lift_spots).
static func _lands_clear(w: SimWorld, unit: Dictionary) -> bool:
	return carrier_order(w, unit) or is_carrier(unit)


const LANDING_SPOTS := 6   # Floor11._landing spreads lift arrivals over 3 x 2 spots by id


const MOVING_ORDERS := ["move", "attack_move"]   # the orders that drive a vehicle (Floor11._follow); no order, "hold" and any other stand still


## B-237 (A58): true when `v` is driving: a move order of any kind, or the march of a G12 unit. A Hold order leaves it standing.
## B-247 (A58): a carrier that Floor11 stood at its last step (step_blocked: order.stood13) keeps its order but stands: it is a still hull for
## every other carrier's checks (_still, _drives), not one passing by, until its next free step.
## s2-dbg53: so does one that waits for the lift at its landing, or that finds no way: an Atlas on a trip drove into a Striker queued for a full floor.
const STANDING := ["lift", "blocked"]   # the phases of a move order in which Floor11 does not drive it
static func _moving(v: Dictionary) -> bool:
	var order: Dictionary = v.get("uorder", {})
	return v.has("understrike_march") or String(order.get("type", "")) in MOVING_ORDERS and not order.has("stood13") and not order.has("stay13") \
		and not String(order.get("phase", "")) in STANDING


## The vehicles standing still on `floor` (a position, and no order or a Hold order), but `unit`. B-286: never one riding a lift cabin (_aboard).
static func _still(floor: Dictionary, unit: Dictionary, w: SimWorld = null) -> Array:
	var aboard := _aboard(w)
	var still: Array = []
	for v in floor.get("vehicles", []):
		if int(v.id) != int(unit.id) and v.has("ufp") and not _moving(v) and not aboard.has(int(v.id)):
			still.append(v)
	return still


## B-243 (A58): every vehicle with a position on `floor` but `unit`, driving or not (what a set-down must keep clear of). B-286: never one in a cabin.
static func _hulls(floor: Dictionary, unit: Dictionary, w: SimWorld = null) -> Array:
	var aboard := _aboard(w)
	var out: Array = []
	for v in floor.get("vehicles", []):
		if int(v.id) != int(unit.id) and v.has("ufp") and not aboard.has(int(v.id)):
			out.append(v)
	return out


## B-286 (orch): the ids of the units riding a lift cabin in any network bunker. Floor11 keeps a rider on the floor it boarded from until it steps
## off, at its boarding spot, but it stands on no floor: no hull list counts it (none with no world: the old callers and tests).
static func _aboard(w: SimWorld) -> Array:
	var out: Array = []
	if w == null or not w.sys_state.has(SimWorld.Network13.KEY):
		return out
	for id in _sorted(_net(w).bunkers):
		out.append_array(w.entities.get(id, {}).get("understrike_transfer", {}).get("unit_ids", []))
	return out


## B-237: the display name of the still vehicle whose hull comes nearest to (or into) the hull of `unit` along `pts`; "vehicle" with none.
static func _blocker_name(pts: Array, still: Array, unit: Dictionary) -> String:
	var best := INF
	var name := "vehicle"
	for v in still:
		var room := _hull_room(pts, [v], unit)
		if room < best:
			best = room
			name = String(_def(v).get("name", v.get("def", "vehicle")))
	return name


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
	if _waits_lift(String(trip.get("reason", ""))):
		return   # B-235: Floor11._tick_transfer clears it when the carrier steps off the lift (lift_wait)
	if int(trip.get("step_block13", -1)) == w.tick:
		return   # B-242: movement held the carrier for a hull right ahead this tick (_note_step_block); the wait ends with a free step
	if String(trip.get("reason", "")).begins_with("Waiting") or String(trip.get("reason", "")).begins_with("Stopped"):
		_say(w, trip, "")


static func _end(w: SimWorld, trip: Dictionary, result: String, reason: String) -> void:
	var where := _where(w, trip)
	if String(trip.get("kind", "")) == "carrier":   # its goods go into the bunker it stands in (lost: already gone); the job failed
		trip.reason = reason
		_carrier_ended(w, trip, where)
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
## B-325 (orch round26): the waiting line names the vehicle it waits for (_hall_line); at the portal: still in the link.
const HALL_WAIT := "Waiting: the %s is driving across the hall."
const HALL_WAIT_FIRST := "Waiting: the %s goes first across the hall."
const HALL_WAIT_PORTAL := "Waiting at the portal: the %s is driving across the hall."
const HALL_WAIT_PORTAL_FIRST := "Waiting at the portal: the %s goes first across the hall."
const HALL_TAIL := " is driving across the hall."
const HALL_TAIL_FIRST := " goes first across the hall."     # B-098: the one it yields to is not driving (yet)
const WORDS_HOLD := 3     # B-104: rechecks a queued vehicle's blocker must be seen driving before "driving across the hall" shows again
const HALL_RECHECK := 5   # ticks between two looks at a hall wait (tick % 5 == id % 5)
const LANE_HOLD_TAIL := " stands in the portal's lane."   # B-237: a vehicle under the player's Hold order; it is never moved, so it is named
## s2-dbg49 (orch round26b.words): each names the vehicle it waits for (the first by id of several); the sim knows a line by its tail (*_TAIL), so a
## line of an older save, which names none, is known too.
const LANE_TAIL := " is turning in front of it."
const LANE_STAND_TAIL := " is standing in front of it."
const BORER_TAIL := " is working at the mouth."
const MOUTH_TAIL := " is in the mouth."
const EYE_TAIL := " is standing at the portal eye."
const MOVE_TAIL := " is driving clear of the portal eye."
const LANE_WAIT := "Waiting at the portal: the %s is turning in front of it."
const LANE_WAIT_STAND := "Waiting at the portal: the %s is standing in front of it."   # B-341: it does not drive now
const BORER_WAIT := "Waiting at the portal: the %s is working at the mouth."
const BORER_WAIT_OUT := "Waiting: the %s is working at the mouth."
const MOUTH_WAIT := "Waiting at the portal: the %s is in the mouth."   # A28: still in the link
const MOUTH_WAIT_OUT := "Waiting: the %s is coming out of the portal."      # A28: at its staging point
const MOUTH_WAIT_EYE := "Waiting: the %s is standing at the portal eye."       # A28 (B-092, B-100): one that stands there, no order
const MOUTH_WAIT_MOVE := "Waiting: the %s is driving clear of the portal eye."   # B-100: one sent out of the way drives off
const MOUTH_WAIT_DRIVE := "Waiting: the %s is driving by the portal eye."        # B-100: any other vehicle driving there
## The tails of the lines of a vehicle that waits in a link only for the traffic at the eye: it stands in the one queue of the hall (A30).
const TRAFFIC := [LANE_TAIL, LANE_STAND_TAIL, BORER_TAIL, MOUTH_TAIL, HALL_TAIL, HALL_TAIL_FIRST]


## B-237: is `reason` a wait for the traffic at the eye: one of TRAFFIC, or a Hold hull named as standing in the portal's lane.
static func _traffic(reason: String) -> bool:
	return reason.begins_with("Waiting at the portal") and TRAFFIC.any(func(tail): return reason.ends_with(tail)) or _waits_route(reason, LANE_HOLD_TAIL)


## True for a wait in the link for a vehicle in the hall, whichever it names (a save made before B-325 names none).
static func _hall_wait_portal(reason: String) -> bool:
	return reason.begins_with("Waiting at the portal") and (reason.ends_with(HALL_TAIL) or reason.ends_with(HALL_TAIL_FIRST))


## B-325: the waiting line for the vehicle `v` in the hall: it drives, or it goes first.
static func _hall_line(v: Dictionary, first: bool, in_link: bool) -> String:
	var line := (HALL_WAIT_PORTAL_FIRST if first else HALL_WAIT_PORTAL) if in_link else (HALL_WAIT_FIRST if first else HALL_WAIT)
	return line % _unit_name(v)


## A27: the Trips13 functions that write nothing. Presentation calls no other (test_trips13 checks every call in presentation/).
const PURE := ["emerge_block", "find_route", "portal_zone", "exit_angle", "half_len", "run_tiles", "drive_ticks", "turn_rate", "body_radius",
	"stage_clear", "approach_point", "path_gap", "trapped", "trapped_reason", "floor_closed_words", "_floor_closed", "_lane_busy",
	"_bays", "_lift_ok", "_end_at", "_last_portal", "_lane_count", "is_carrier", "goods_of", "passenger_of", "home_of", "carrier_at",
	"link_of", "portal_view"]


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
## owns the run from its staging point to the eye too (it turns there and drives on); one on its way to the lift owns its drive to the landing
## (the portal floor's part is claimed there, _off_floor_claim); one driving out of the ring owns its pending order.
static func _claim(w: SimWorld, floor: Dictionary, v: Dictionary, trip: Dictionary) -> Array:
	var at: Vector2 = v.get("ufp", Vector2(-99, -99))
	var order: Dictionary = v.get("uorder", {})
	if not trip.is_empty() and String(trip.phase) == "to_portal":
		var pid := int(trip.portal)
		if int(_net(w).portals.get(pid, {}).get("floor_id", -1)) != int(floor.id):
			return _drive_pts(floor, at, Floor11.lift_at(floor))
		var eye := SimWorld.Network13.Links13.eye(w, pid)
		var stage := String(trip.get("stage", ""))
		var given: Array = order.get("path", []) if String(order.get("phase", "")) == "final" and int(order.get("floor_id", -1)) == int(floor.id) else []
		if stage == "approach" or stage == "turn":
			var stop := approach_point(w, pid, v)
			var first := [at] + given if not given.is_empty() else _drive_pts(floor, at, stop)   # B-219: the way it was given
			return first + _drive_pts(floor, stop, eye).slice(1)
		return [at] + given if not given.is_empty() else _drive_pts(floor, at, eye)
	if order.is_empty() and not trip.is_empty() and trip.has("pend"):
		order = trip.pend
	if order.is_empty() or not (order.has("net13_trip") or order.has("net13_clear")):
		return []
	if String(order.get("phase", "")) == "final" and int(order.get("floor_id", -1)) == int(floor.id) and not (order.get("path", []) as Array).is_empty():
		return [at] + (order.path as Array)   # the way it was given (B-070: chosen to keep clear of parked vehicles)
	if String(order.get("phase", "")) == "exit" and order.has("net13_trip") and not (order.get("path", []) as Array).is_empty():
		return [at] + (order.path as Array)   # B-219: a carrier's way to the lift landing, as given
	var target: Vector2 = order.target if int(order.get("floor_id", floor.id)) == int(floor.id) else Floor11.lift_at(floor)
	return _drive_pts(floor, at, target)


## True when the drive `pts` of `unit` (trip `trip`) would bring its body within reach of another trip vehicle's on `floor`.
static func _hall_conflict(w: SimWorld, floor: Dictionary, unit: Dictionary, trip: Dictionary, pts: Array) -> bool:
	return _hall_block(w, floor, unit, trip, pts) != ""


## What the drive `pts` of `unit` (trip `trip`) meets on `floor`: "" when nothing, "drive" when the vehicle it would touch is driving (an order,
## or coming out of the ring), "first" when that one stands or waits and goes first. A vehicle already driving owns its whole remaining drive
## (here, or the run from the lift landing for one riding the lift to a portal of this floor, A29); so does a started departure standing at its
## staging point or eye. Vehicles that wait, departures in their bays and arrivals in a link at an eye of this floor, are one queue (A30) in
## the order of _queue_key: `trip` yields to the whole next drive of one before it and never to one after it, so nothing waits behind an
## endless convoy and two waiting vehicles never wait for each other. A queued vehicle sent out of a started one's way (_make_way) is driving:
## its drive counts for everyone (B-098). A vehicle still in a link has no body in the hall. Pure.
static func _hall_block(w: SimWorld, floor: Dictionary, unit: Dictionary, trip: Dictionary, pts: Array) -> String:
	return String(_hall_find(w, floor, unit, trip, pts).get("kind", ""))


## _hall_block with the vehicle it names: {} when clear, else {kind, vid} (vid: the vehicle in the way, -1 for one on another floor). Pure.
static func _hall_find(w: SimWorld, floor: Dictionary, unit: Dictionary, trip: Dictionary, pts: Array) -> Dictionary:
	var trips: Dictionary = _net(w).trips
	var by_unit := {}
	for id in _sorted(trips):
		by_unit[int(trips[id].unit_id)] = trips[id]
	var mine := body_radius(unit)
	var my_key := _queue_key(w, trip, unit)
	for v in floor.get("vehicles", []):
		var at: Vector2 = v.get("ufp", Vector2(-99, -99))
		if int(v.id) == int(unit.id) or at.x < -50.0:
			continue
		var other: Dictionary = by_unit.get(int(v.id), {})
		var order: Dictionary = v.get("uorder", {})
		if other.is_empty() and not order.has("net13_clear"):
			continue
		var claim: Array
		if bool(other.get("queued", false)):
			if not order.is_empty():
				claim = _drive_pts(floor, at, order.target) if int(order.get("floor_id", -1)) == int(floor.id) else []
			elif int(other.get(YIELD, -1)) == int(trip.get("id", -2)) or _before(my_key, _queue_key(w, other, v)):   # B-325: one that gave way to this trip goes after it
				continue
			else:
				claim = _next_drive(w, floor, at, int(other.portal), v)
		else:
			claim = _claim(w, floor, v, other)
		if not claim.is_empty() and path_gap(pts, claim) < mine + body_radius(v):
			var drives := _rolls(w, v, false) and not (String(other.get("stage", "")) == "final" and String(order.get("phase", "")) == "plan")   # s2-dbg44: one beside the eye that has not moved yet goes first
			return {"kind": "drive" if drives or other.has("pend") else "first", "vid": int(v.id), "unit": v, "tid": int(other.get("id", -1))}
	for id in _sorted(trips):
		if int(id) == int(trip.get("id", -1)) or int(trips[id].get(YIELD, -1)) == int(trip.get("id", -2)):
			continue
		var c := _off_floor_claim(w, floor, trips[id], my_key)
		if not c.is_empty() and path_gap(pts, c.pts) < mine + body_radius(c.unit):
			return {"kind": "first", "vid": -1, "unit": c.unit, "tid": int(id)}
	return {}


## B-098 (A30, A25): the place of a waiting trip in the one queue of the hall, [rank, 0 or 1, trip id]; a smaller key goes first (_before). It
## is [id, 1, id], except for a departure whose vehicle stands in the lane of an arrival with a lower id waiting in its link at an eye of the
## vehicle's floor: that arrival cannot come out before the vehicle has gone, so the vehicle takes the arrival's place just before it,
## [arrival id, 0, id] (the old exception for that one arrival, made to hold for every vehicle the departure waits for). Pure.
## s2-dbg43 (round25): the same for a departure whose hull keeps any waiting trip from setting off (trip.hull13): just before that trip's place.
static func _queue_key(w: SimWorld, trip: Dictionary, unit: Dictionary, depth := 0) -> Array:
	var id := int(trip.get("id", -1))
	if String(trip.get("phase", "")) != "to_portal" or unit.is_empty():
		return [id, 1, id]
	var entrance := _portal_entrance(w, int(trip.portal))
	var fid := int(Floor11.floor_of(entrance, unit).get("id", -1)) if not entrance.is_empty() else -1
	var best := id
	var net := _net(w)
	for oid in _sorted(net.trips):
		var o: Dictionary = net.trips[oid]
		if int(o.id) >= best or String(o.phase) != "at_portal" or (o.get("unit", {}) as Dictionary).is_empty() or not _traffic(String(o.get("reason", ""))):
			continue
		var portal: Dictionary = net.portals.get(int(o.portal), {})
		if not portal.is_empty() and int(portal.bunker) == int(entrance.get("id", -2)) and int(portal.floor_id) == fid and _in_lane(w, int(o.portal), unit, o.unit):
			best = int(o.id)
	var key: Array = [best, 0, id] if best < id else [id, 1, id]
	if depth < KEY_DEPTH:
		for oid in _sorted(net.trips):
			var o: Dictionary = net.trips[oid]
			if int(o.get("hull13", -1)) != int(unit.id) or int(o.id) == id:
				continue
			var ou: Dictionary = o.get("unit", {})
			var k := _queue_key(w, o, ou if not ou.is_empty() else Floor11.find_unit(_portal_entrance(w, int(o.portal)), int(o.unit_id)), depth + 1)
			if _before(k, key):
				key = [k[0], int(k[1]) - 1, id]
	return key


const KEY_DEPTH := 6   # waiting trips one behind the other's hull that _queue_key follows


## True when queue key `a` comes before `b` (lexicographic).
static func _before(a: Array, b: Array) -> bool:
	for i in mini(a.size(), b.size()):
		if int(a[i]) != int(b[i]):
			return int(a[i]) < int(b[i])
	return a.size() < b.size()


## The drive on `floor` of trip `o` whose vehicle is not on that floor, as `_hall_block` counts it for a trip with queue key `my_key`: {pts, unit},
## or {}. A vehicle of this bunker on its way to a portal of this floor from another floor (riding, or waiting in its bay there before `my_key`)
## owns the run from the lift landing (A29); an arrival waiting in a link at an eye of this floor for the traffic, before `my_key`, owns its drive
## to its bay (A30). A departure standing in that arrival's lane is before it (_queue_key): the arrival cannot come out before it has gone (A25).
static func _off_floor_claim(w: SimWorld, floor: Dictionary, o: Dictionary, my_key: Array) -> Dictionary:
	var portal: Dictionary = _net(w).portals.get(int(o.get("portal", -1)), {})
	if portal.is_empty() or int(portal.floor_id) != int(floor.id):
		return {}
	var entrance := _portal_entrance(w, int(o.portal))
	if String(o.phase) == "to_portal":
		var unit := Floor11.find_unit(entrance, int(o.unit_id)) if not entrance.is_empty() else {}
		if unit.is_empty() or int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(floor.id) \
				or (bool(o.get("queued", false)) and _before(my_key, _queue_key(w, o, unit))):
			return {}
		return {"pts": _portal_run(w, floor, Floor11.lift_at(floor), int(o.portal), unit), "unit": unit}
	if String(o.phase) == "at_portal" and not (o.get("unit", {}) as Dictionary).is_empty() and _traffic(String(o.get("reason", ""))) \
			and _before(_queue_key(w, o, o.unit), my_key):
		return {"pts": _drive_pts(floor, SimWorld.Network13.Links13.eye(w, int(o.portal)), _bay_target(o, entrance, floor)), "unit": o.unit}
	return {}


## True when vehicle `v` (on the portal floor) stands within reach of the lane an arrival `arriving` drives out along from the eye of `end`
## (the same reach as _lane_scan). Pure.
static func _in_lane(w: SimWorld, end: int, v: Dictionary, arriving: Dictionary) -> bool:
	var at: Vector2 = v.get("ufp", Vector2(-99, -99))
	if at.x < -50.0:
		return false
	var eye := SimWorld.Network13.Links13.eye(w, end)
	var out := Vector2(1, 0) if portal_zone(w, end) == "w" else Vector2(0, 1)
	var far := eye + out * (EMERGE_CLEAR + 4.4)
	return Geometry2D.get_closest_point_to_segment(at, eye, far).distance_to(at) < body_radius(v) + body_radius(arriving)


## "" when the whole drive of the vehicle of `trip` from where it stands to its portal's eye is clear of the others' drives, else the Waiting
## words (HALL_TAIL while the one in the way drives, HALL_TAIL_FIRST while it stands or waits and goes first). On another floor (A29) both parts
## must be clear, to the lift on its own floor and from the lift landing on the portal floor: it waits in its own bay till they are.
static func _drive_block(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> String:
	return _block_words(w, _drive_blocker(w, trip, entrance, unit))


static func _block_words(w: SimWorld, found: Dictionary) -> String:
	var kind := String(found.get("kind", ""))
	if kind == "hull":
		return _hull_words(w, found.hull, false, WAIT_PORTAL_TAIL)
	return "" if kind == "" else _hall_line(found.unit, kind != "drive", false)


## The one look of a departure that wants to set off (_start_or_queue, _tick_queued): its Waiting words, "" to go; a hull in its way is dealt
## with (_unblock).
static func _look_to_go(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> String:
	var first: Dictionary = SimWorld.Network13.Jam13.served(w, int(entrance.id), trip)
	if not first.is_empty():   # s2-dbg52: a jam is being cleared here: nobody else sets off
		return _hall_line(first, true, false)
	var found := _drive_blocker(w, trip, entrance, unit)
	var floor := Floor11.floor_of(entrance, unit)
	var pfloor := _portal_floor(w, int(trip.portal))
	var v: Dictionary = found.get("hull", {})
	if not v.is_empty() and int(v.get("ufloor", floor.id)) == int(pfloor.get("id", -1)) and int(floor.id) != int(pfloor.id):   # a lift rider: the hull stands on the portal floor
		_unblock(w, trip, entrance, pfloor, v, unit, int(trip.portal), func(f): return _go_block(w, trip, unit, floor, f))
	else:
		_unblock(w, trip, entrance, floor, v, unit, int(trip.portal), func(f): return _go_block(w, trip, unit, f, pfloor))
	if found.is_empty():
		trip.erase(RING_SIG)
		return ""
	var ring := _break_ring(w, trip, found)
	return ring if ring != "" else _block_words(w, found)


# ---- s2-dbg48 (B-325, orch round26): no ring of waits lasts
## The trip that `trip` waits for now, as its last look left it (hull13) or as the hall stands: the one it gave way to, the one whose hull is in its
## way, the one that goes first across the hall or stands in its lane. -1: none, or something that ends by itself (a vehicle that drives) or that is
## no trip (a vehicle on Hold, which its reason names). `found`: what this tick's look of a queued one found already (_drive_blocker). Pure.
static func _waits_for(w: SimWorld, trip: Dictionary, found: Variant = null) -> int:
	var trips: Dictionary = _net(w).trips
	var phase := String(trip.phase)
	var vid := int(trip.get("hull13", -1))
	var entrance := _portal_entrance(w, int(trip.portal))
	if entrance.is_empty() or not phase in ["to_portal", "at_portal", "to_bay"] or on_hold(_trip_unit(w, trip)):   # B-336: on Hold it waits for the player
		return -1
	if phase == "to_bay":   # s2-dbg50: an arriving vehicle stopped on its way to its bay by the hull _stand_way names (a carrier plans its own way: A58)
		pass
	elif phase == "at_portal":
		if vid < 0:
			var pfloor := _portal_floor(w, int(trip.portal))
			var lane := int(_lane_scan(w, pfloor, int(trip.portal), trip.unit).get("tid", -1))
			if lane >= 0 or not _traffic(String(trip.get("reason", ""))):
				return lane
			var eye := SimWorld.Network13.Links13.eye(w, int(trip.portal))
			return _first_tid(_hall_find(w, pfloor, trip.unit, trip, _drive_pts(pfloor, eye, _bay_target(trip, entrance, pfloor))))
	else:
		var unit := Floor11.find_unit(entrance, int(trip.unit_id))
		if unit.is_empty() or not unit.has("ufp") or _moving(unit):
			return -1
		if trip.has(YIELD) and trips.has(int(trip[YIELD])):
			return int(trip[YIELD])
		if vid < 0 and bool(trip.get("queued", false)):
			return _first_tid(found if found != null else _hall_part(w, trip, entrance, unit))
		if vid < 0 and trip.has("route_retry"):   # a carrier held on its way (_drive_to): the hull its reason names
			vid = int(_held_by(w, trip, unit, Floor11.floor_of(entrance, unit)).get("id", -1))
	return int(SimWorld.Network13.trip_of(w, vid).get("id", -1)) if vid >= 0 else -1


static func _first_tid(found: Dictionary) -> int:
	return int(found.get("tid", -1)) if String(found.get("kind", "")) == "first" else -1


## The standing hull that holds the started carrier of `trip` (as _drive_to and _drive_lift name it). Pure.
static func _held_by(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary) -> Dictionary:
	return _nearest_hull(_still(floor, unit, w), [unit.ufp, _held_target(w, trip, unit, floor)], unit)


static func _held_target(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary) -> Vector2:
	var pid := int(trip.portal)
	if int(_net(w).portals[pid].floor_id) != int(floor.id):
		return Floor11.lift_at(floor)
	return SimWorld.Network13.Links13.eye(w, pid) if String(trip.get("stage", "")) == "final" else approach_point(w, pid, unit)


## The queued `trip` looks for a ring of waits it is part of (each waits for the next, the last for the first, any length) and breaks it: one vehicle
## of the ring, chosen by saved ids (_ring_order), gives way: it drives to a spot clear of every hull where the one that waits for it is free of it,
## keeps its trip, says for whom, and sets off again after that one (YIELD). Every member finds the same ring and chooses the same vehicle. None has
## such a spot: the words name the vehicle and say what the player can do. "" with no ring.
static func _break_ring(w: SimWorld, trip: Dictionary, found: Variant = null) -> String:
	var trips: Dictionary = _net(w).trips
	var ring: Array = [trip]
	while true:
		var next := _waits_for(w, ring.back(), found if ring.size() == 1 else null)
		if next == int(trip.id):
			break
		if next < 0 or not trips.has(next) or ring.any(func(t): return int(t.id) == next):   # no ring, or one further on: its own members break it
			trip.erase(RING_SIG)
			return ""
		ring.append(trips[next])
	if ring.size() < 2:
		return ""
	var sig := _ring_sig(w, ring)
	if int(trip.get(RING_SIG, 0)) != sig:   # none had a spot and nothing has moved since: not searched again
		for m in _ring_order(w, ring):
			var i := ring.find(m)
			if _give_way(w, m, ring[(i + ring.size() - 1) % ring.size()], ring):
				trip.erase(RING_SIG)
				return String(m.reason) if is_same(m, trip) else ""
		trip[RING_SIG] = sig
	return RING_STUCK % _unit_name(_trip_unit(w, ring[1]))


## The vehicle of `trip`, on a floor or in its link.
static func _trip_unit(w: SimWorld, trip: Dictionary) -> Dictionary:
	var unit: Dictionary = trip.get("unit", {})
	return unit if not unit.is_empty() else Floor11.find_unit(_portal_entrance(w, int(trip.portal)), int(trip.unit_id))


## The members of `ring` that may give way, in the order they are asked: those still waiting in their bay before those that had set off, the one sent
## last first. Never one in a link or the lift, one working, or one the player holds.
static func _ring_order(w: SimWorld, ring: Array) -> Array:
	var out: Array = ring.filter(func(t):
		if String(t.phase) != "to_portal":
			return false
		var e := _portal_entrance(w, int(t.portal))
		var u := Floor11.find_unit(e, int(t.unit_id))
		return not u.is_empty() and u.has("ufp") and not on_hold(u) and not _moving(u) and not Floor11.in_cabin(e, int(u.id)) \
			and not Floor11.waiting_for_lift(e, int(u.id)) and not kneeling(w, int(u.id)))
	out.sort_custom(func(a, b):
		var qa := bool(a.get("queued", false))
		return int(a.id) > int(b.id) if qa == bool(b.get("queued", false)) else qa)
	return out


## Where the hulls of the floors the ring stands on are, as one number (the bunker's vehicles in floor order).
static func _ring_sig(w: SimWorld, ring: Array) -> int:
	var sig: Array = []
	for t in ring:
		sig.append(int(t.id))
		for floor in _portal_entrance(w, int(t.portal)).get("understrike_floors", []):
			for v in floor.get("vehicles", []):
				sig.append([int(v.id), v.get("ufp", Vector2.INF), float(v.get("ufacing", PARKED_FACING)), _moving(v)])
	return maxi(1, sig.hash())


## The vehicle of `m` gives way to that of `pred`, which waits for it: to the first spot (its own bay, the floor's bays, a few tiles aside; nearest
## tries as _unblock) it can drive to, clear of every hull, where it no longer keeps `pred` waiting; one off the runs of the whole `ring` first.
static func _give_way(w: SimWorld, m: Dictionary, pred: Dictionary, ring: Array) -> bool:
	var entrance := _portal_entrance(w, int(m.portal))
	var v := Floor11.find_unit(entrance, int(m.unit_id))
	var floor := Floor11.floor_of(entrance, v)
	var tries: Array = [_park_try(entrance, floor, v, w)]
	if _two_bay(floor, v):
		tries.append(_two_bay_spot())
	tries.append_array(Floor11.bay_points(floor))
	tries.append_array(_far_aside(floor, v))
	var second := Vector2.INF
	for spot in tries:
		if spot == Vector2.INF or (spot as Vector2).distance_to(v.ufp) < 0.01 or not _spot_clear(floor, v, spot, w):
			continue
		var ghost := v.duplicate()
		ghost.ufacing = _stop_facing(floor, v, spot)
		ghost.ufp = spot
		ghost.erase("uorder")
		var pu := _trip_unit(w, pred)
		if _hull_room([Floor11.lift_at(floor)], [ghost], pu) < 0.0 or Floor11.find_path(floor, v.ufp, spot, true).is_empty() \
				or bool(_hull_way(w, floor, v, v.ufp, spot, int(m.portal)).blocked) or not _frees(w, pred, pu, floor, v, ghost):
			continue
		if ring.all(func(t): return is_same(t, m) or _off_run(w, t, floor, ghost)):
			second = spot
			break
		if second == Vector2.INF:
			second = spot
	if second == Vector2.INF:
		return false
	for k in ["stage", "turn_until", "route_retry", "replan_at", "lift13", "hull13", "wdrive", ASIDE_SIG]:
		m.erase(k)
	m.queued = true
	m[YIELD] = int(pred.id)
	if int(pred.get(YIELD, -1)) == int(m.id):
		pred.erase(YIELD)   # it gave way itself before and is still in the way: never both for each other
	var why := WAIT_WAY_HALL % _unit_name(_trip_unit(w, pred))
	_say(w, m, why)
	_park_order(int(floor.id), v, second, {WAY_KEY: true, "net13_clear": int(m.portal), "net13_way": int(m.id), "wait13": why})
	U._track(w, entrance)
	return true


## True when `pred` (its vehicle `pu`) is not kept waiting by `v` once that one stands as `ghost` on `floor`. Pure but for the trip's memo (SHUT).
static func _frees(w: SimWorld, pred: Dictionary, pu: Dictionary, floor: Dictionary, v: Dictionary, ghost: Dictionary) -> bool:
	var room := floor.duplicate()
	room.vehicles = (floor.vehicles as Array).map(func(u): return ghost if is_same(u, v) else u)
	var entrance := _portal_entrance(w, int(pred.portal))
	var pid := int(pred.portal)
	var by: Dictionary = {}
	if String(pred.phase) == "at_portal":
		by = _out_block(w, pred, entrance, room, pid)
		if by.is_empty() and _in_lane(w, pid, ghost, pu):
			return false
	elif String(pred.phase) == "to_bay":   # as _stand_way looks at it
		var path: Array = (pu.get("uorder", {}) as Dictionary).get("path", [])
		by = _way_blocker(w, room, pu, pu.ufp, path.back(), pid) if not path.is_empty() else {}
	else:
		var on := Floor11.floor_of(entrance, pu)
		var here: Dictionary = room if int(on.id) == int(floor.id) else on
		var pfloor := _portal_floor(w, pid)
		if int(pfloor.id) == int(floor.id):
			pfloor = room
		if String(pred.get("kind", "")) != "carrier":
			by = _go_block(w, pred, pu, here, pfloor)
		else:   # A58: a carrier plans its own way
			var to := _held_target(w, pred, pu, here)
			var still := _still(here, pu, w)
			if bool(_clear_way(w, here, pu, pu.ufp, to, pid, true).blocked):
				by = _nearest_hull(still, [pu.ufp, to], pu)
			elif int(pfloor.id) == int(here.id) and _hull_room([to, SimWorld.Network13.Links13.eye(w, pid)], [ghost], pu) < 0.0:
				return false
	return by.is_empty() or int(by.id) != int(v.id)


## True when `ghost` standing on `floor` is off the plain run of the departure `t` there (its own floor's way to the staging point and the eye).
static func _off_run(w: SimWorld, t: Dictionary, floor: Dictionary, ghost: Dictionary) -> bool:
	var u := _trip_unit(w, t)
	if String(t.phase) != "to_portal" or not u.has("ufp") or int(Floor11.floor_of(_portal_entrance(w, int(t.portal)), u).get("id", -1)) != int(floor.id):
		return true
	return _hull_room(_next_drive(w, floor, u.ufp, int(t.portal), u), [ghost], u) >= 0.0


## True while the vehicle of `trip`, which gave way (_give_way), lets the other go first: until that one has left the hall or its trip ended, or waits
## itself for a vehicle no trip will move (one on Hold: then this one need not wait too).
static func _yields(w: SimWorld, trip: Dictionary) -> bool:
	var o: Dictionary = _net(w).trips.get(int(trip.get(YIELD, -1)), {})
	if not o.is_empty() and String(o.phase) in ["to_portal", "at_portal"] and not o.has("entered") and not on_hold(_trip_unit(w, o)):
		var hull := Floor11.find_unit(_portal_entrance(w, int(o.portal)), int(o.get("hull13", -1)))
		if not o.has("hull13") or _moving(hull) or (not on_hold(hull) and not SimWorld.Network13.trip_of(w, int(o.hull13)).is_empty()):
			return true
	trip.erase(YIELD)
	return false


const YIELD := "yield13"      # trip key: the trip it gave way to and lets go first (saved)
const RING_SIG := "ring_sig13"   # trip key: how the hulls stood when no vehicle of its ring had a spot to give way to (saved)
const RING_STUCK := "Waiting: the %s and this vehicle block each other and neither has room to give way. Move one of them, or cancel its trip."


## The part of _drive_blocker that looks at the other trips' drives (no hulls): {} or as _hall_find. Pure.
static func _hall_part(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> Dictionary:
	var floor := Floor11.floor_of(entrance, unit)
	var pid := int(trip.portal)
	var pfid := int(_net(w).portals[pid].floor_id)
	if floor.is_empty():
		return {}
	var found := _hall_find(w, floor, unit, trip, _next_drive(w, floor, unit.get("ufp", Vector2(-99, -99)), pid, unit))
	var pfloor := U._floor(entrance, pfid)
	if found.is_empty() and int(floor.id) != pfid and not pfloor.is_empty():
		found = _hall_find(w, pfloor, unit, trip, _portal_run(w, pfloor, Floor11.lift_at(pfloor), pid, unit))
	return found


## _drive_block with the vehicle its words name: {} when clear, else {kind, vid} as _hall_find. Pure.
static func _drive_blocker(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> Dictionary:
	var floor := Floor11.floor_of(entrance, unit)
	var pid := int(trip.portal)
	var pfid := int(_net(w).portals[pid].floor_id)
	var at: Vector2 = unit.get("ufp", Vector2(-99, -99))
	if floor.is_empty():
		return {}
	if int(floor.id) == pfid and at.distance_to(SimWorld.Network13.Links13.eye(w, pid)) <= EYE_REACH:
		return _eye_first(w, trip, floor, at)
	var found := _hall_part(w, trip, entrance, unit)
	var pfloor := U._floor(entrance, pfid)
	if found.is_empty():   # s2-dbg43 (round25): and no hull stands in its way
		var v := _go_block(w, trip, unit, floor, pfloor)
		if not v.is_empty():
			return {"kind": "hull", "vid": int(v.id), "hull": v}
	return found


## B-349: a vehicle within reach of the eye has nothing left to drive, but it does not set off while a started one nearer to that eye is on its last tiles
## into it: that one goes first. (Making way for it, a queued one came within reach, turned back to the eye, and the two stood there for each other.) Pure.
static func _eye_first(w: SimWorld, trip: Dictionary, floor: Dictionary, at: Vector2) -> Dictionary:
	var pid := int(trip.portal)
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	for v in floor.get("vehicles", []):
		var o := SimWorld.Network13.trip_of(w, int(v.id))
		if o.is_empty() or int(o.id) == int(trip.id) or String(o.phase) != "to_portal" or int(o.portal) != pid or bool(o.get("queued", false)) or on_hold(v) \
				or String(o.get("stage", "")) != "final" or not v.has("ufp") or (v.ufp as Vector2).distance_to(eye) >= at.distance_to(eye):
			continue
		return {"kind": "first", "vid": int(v.id), "unit": v, "tid": int(o.id)}
	return {}


## What a vehicle standing at `at` on `floor` drives to reach portal `pid`: to its staging point, then the eye; or only to the lift when
## the portal is on another floor.
static func _next_drive(w: SimWorld, floor: Dictionary, at: Vector2, pid: int, unit: Dictionary) -> Array:
	if int(_net(w).portals[pid].floor_id) != int(floor.id):
		return _drive_pts(floor, at, Floor11.lift_at(floor))
	return _portal_run(w, floor, at, pid, unit)


## From `from` on portal `pid`'s floor: to the staging point, then the eye.
static func _portal_run(w: SimWorld, floor: Dictionary, from: Vector2, pid: int, unit: Dictionary) -> Array:
	var stop := approach_point(w, pid, unit)
	return _drive_pts(floor, from, stop) + _drive_pts(floor, stop, SimWorld.Network13.Links13.eye(w, pid)).slice(1)


## A hall wait (_hall_line) when the vehicle (still in the link, at the eye of portal `end`) would touch another trip vehicle driving from there to
## portal `pid` of the same bunker; "" when it is clear. Pure (A27): the sim gives vehicles their places first (_prepare_mouth).
static func _next_busy(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int, pid: int, asked: Variant = null) -> String:
	var unit: Dictionary = trip.unit
	var words := "" if trip.has("go13") else _portal_words(_hall_find(w, floor, unit, trip, _next_drive(w, floor, SimWorld.Network13.Links13.eye(w, end), pid, unit)))
	return words if words != "" else _hull_words(w, _out_block(w, trip, entrance, floor, end, pid, asked), true, WAIT_PORTAL_TAIL)


## The Waiting words of a vehicle in a link for a _hall_find result.
static func _portal_words(found: Dictionary) -> String:
	return "" if found.is_empty() else _hall_line(found.unit, String(found.kind) != "drive", true)


## Gives the order to drive to the eye now, or keeps the vehicle where it stands (queued) until the hall is clear of the drives it would touch.
static func _start_or_queue(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	Floor11._ensure_positions(entrance, true)   # a vehicle parked this tick has no place yet (B-272: G13's bays, B-251)
	var block := _look_to_go(w, trip, entrance, unit)
	if block == "":
		trip.erase("queued")
		_order_to_eye(w, trip, unit)
		return
	trip.queued = true
	_say(w, trip, block)


static func _tick_queued(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	var order: Dictionary = unit.get("uorder", {})
	if not order.is_empty() and int(order.get("net13_way", -1)) != int(trip.id):   # the player gave it an order meanwhile
		_end(w, trip, "cancelled", "New orders given.")
		return
	if w.tick % HALL_RECHECK != int(trip.id) % HALL_RECHECK:
		return
	if trip.has(YIELD) and _moving(unit):
		return   # B-325: it is giving way: it looks again where it stops
	if trip.has(YIELD) and _yields(w, trip):
		if _break_ring(w, trip) == "":   # the one it lets go first may wait for it once more
			_say(w, trip, WAIT_WAY_HALL % _unit_name(_trip_unit(w, _net(w).trips[int(trip[YIELD])])))
		return
	var block := _look_to_go(w, trip, entrance, unit)
	if block == "":
		trip.erase("queued")
		trip.erase("wdrive")
		_clear_wait(w, trip)
		_order_to_eye(w, trip, unit)
	else:
		_say(w, trip, _steady_words(trip, block))   # B-098: the words follow what it waits for now


## B-104: the words of a queued vehicle follow its blocker, but "driving across the hall" returns only after the blocker has been seen driving at
## WORDS_HOLD rechecks in a row, so a blocker that stops and starts does not make the text flip. "Goes first" is true whether the one in front
## drives or stands, so it is shown at once. `wdrive` counts the rechecks; it is erased when the wait ends or the words change.
static func _steady_words(trip: Dictionary, block: String) -> String:
	if not block.ends_with(HALL_TAIL) or not String(trip.get("reason", "")).ends_with(HALL_TAIL_FIRST):
		trip.erase("wdrive")
		return block
	var n := int(trip.get("wdrive", 0)) + 1
	if n >= WORDS_HOLD:
		trip.erase("wdrive")
		return block
	trip.wdrive = n
	return block.trim_suffix(HALL_TAIL) + HALL_TAIL_FIRST


## The words for a Waiting reason when the drive of an arriving vehicle (trip.unit, still in the link) from the eye to its bay would touch
## another trip vehicle's drive or the next drive of a lower id waiting in the queue; "" when it is clear. Pure (A27). s2-dbg53: one the jam rule lets go
## (go13) minds hulls only, here and in _next_busy: the lower id waits for it.
static func _hall_busy(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int, asked: Variant = null) -> String:
	var eye := SimWorld.Network13.Links13.eye(w, end)
	var words := "" if trip.has("go13") else _portal_words(_hall_find(w, floor, trip.unit, trip, _drive_pts(floor, eye, _bay_target(trip, entrance, floor))))
	return words if words != "" else _hull_words(w, _out_block(w, trip, entrance, floor, end, -1, asked), true, WAIT_OFF_TAIL)


# ---- s2-dbg43 (orch round25.right_of_way): the hulls a trip vehicle would meet standing in its way, looked at before it sets off
## The way `unit` drives on `floor` from `from` to `target` (portal `end`) by hulls: {path (as _clear_way: [] is the floor's own), search: that way
## must be given (the floor's own touches a standing hull), blocked: every way touches one}. The way of B-070 stands while its hull keeps clear.
## Pure. The sim (`asked` null) searches anew at every call; a query (emerge_block, asked by the view every frame) reuses its own last answers, kept in
## the asker's own dictionary `asked`, by all the inputs (_block_sig). B-328: nothing about a query is static: the view asks on the main thread while
## the sim may step on its own.
static func _hull_way(w: SimWorld, floor: Dictionary, unit: Dictionary, from: Vector2, target: Vector2, end: int, asked: Variant = null) -> Dictionary:
	var still := _still(floor, unit, w)
	if still.is_empty():
		return {"path": [], "search": false, "blocked": false}
	if asked == null:
		return _hull_way_run(w, floor, unit, from, target, end, still)
	var sig := _block_sig(Floor11._grid(floor), Floor11.locked(floor), still, unit, from, target, end)
	if not asked.has(sig):
		if asked.size() >= ASKED_MAX:
			asked.clear()
		asked[sig] = _hull_way_run(w, floor, unit, from, target, end, still)
	return (asked[sig] as Dictionary).duplicate(true)


const ASKED_MAX := 64   # answers one asker keeps


static func _hull_way_run(w: SimWorld, floor: Dictionary, unit: Dictionary, from: Vector2, target: Vector2, end: int, still: Array) -> Dictionary:
	var path: Array = _clear_way(w, floor, unit, from, target, end, false).path
	var own := _own_room(_hull_room([from], still, unit))
	var plain := _hull_room([from] + floor_way(floor, unit, from, target), still, unit) >= own
	var out := {"path": path, "search": not path.is_empty() and not plain, "blocked": false}   # s2-dbg44: a B-070 way past a hull the floor's own touches is given too
	if (not plain) if path.is_empty() else _hull_room([from] + path, still, unit) < own:
		var way := _clear_way(w, floor, unit, from, target, end, true, {"laned13": true})   # B-353: the lanes were tried just now
		out = {"path": way.path, "search": not (way.path as Array).is_empty(), "blocked": bool(way.blocked)}
	return out


## The standing vehicle that keeps `unit`, at `from` on `floor`, off its drive to `target` (portal `end`), or {}: the one its floor's own way
## touches most, when no way keeps clear.
## s2-dbg44: in the sim's own looks the last blocked answer stays with `trip` (SHUT, saved, as B-238's block_sig): the same layout is not searched again.
static func _way_blocker(w: SimWorld, floor: Dictionary, unit: Dictionary, from: Vector2, target: Vector2, end: int, trip := {}, asked: Variant = null) -> Dictionary:
	var still := _still(floor, unit, w)
	if still.is_empty():
		return {}
	var keep := asked == null and not trip.is_empty()
	var key := "%d:%s:%s" % [int(floor.id), str(from.round()), str(target)]
	var sig := _block_sig(Floor11._grid(floor), Floor11.locked(floor), still, unit, from, target, end).hash() if keep else 0
	if not keep or int((trip.get(SHUT, {}) as Dictionary).get(key, -1)) != sig:
		if not bool(_hull_way(w, floor, unit, from, target, end, asked).blocked):
			if keep and trip.has(SHUT):
				(trip[SHUT] as Dictionary).erase(key)
				if (trip[SHUT] as Dictionary).is_empty():
					trip.erase(SHUT)
			return {}
		if keep:
			if not trip.has(SHUT) or (trip[SHUT] as Dictionary).size() >= 6:
				trip[SHUT] = {}
			trip[SHUT][key] = sig
	return _nearest_hull(still, [from] + floor_way(floor, unit, from, target), unit)


const SHUT := "shut13"   # trip key: {look: signature of the layout it was blocked in}


## The hull of `hulls` that `unit` driving `pts` touches most (or comes nearest to), {} with none.
static func _nearest_hull(hulls: Array, pts: Array, unit: Dictionary) -> Dictionary:
	var best := {}
	var least := INF
	for v in hulls:
		var room := _hull_room(pts, [v], unit)
		if room < least:
			least = room
			best = v
	return best


## The vehicle that keeps the arrival of `trip` in its link at the eye of `end`: it stands in its way to its bay (or the lift landing, or with
## `pid` the staging point of that next portal) or on every bay it could take; {} when it may come out. A carrier comes
## out and plans its own way (A58, _drive_off), but not past a queued trip vehicle, which goes first. Pure.
static func _out_block(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int, pid := -1, asked: Variant = null) -> Dictionary:
	var eye := SimWorld.Network13.Links13.eye(w, end)
	var ghost: Dictionary = (trip.unit as Dictionary).duplicate()
	ghost.ufp = eye
	ghost.ufacing = exit_angle(w, end)
	ghost.erase("uorder")
	var carrier := String(trip.get("kind", "")) == "carrier"
	var target := Floor11.lift_at(floor)
	if pid >= 0:
		target = approach_point(w, pid, ghost) if int(_net(w).portals[pid].floor_id) == int(floor.id) else target
	elif _hold_ok(trip, entrance, floor) and int(trip.reserve.floor_id) != int(floor.id):
		pass
	elif not _hold_ok(trip, entrance, floor) and int(_pick_bay(entrance, int(floor.id), _bays(ghost), _lift_ok(ghost), int(trip.id), ghost, _home_pref(trip)).get("id", -1)) != int(floor.id):
		if _pick_bay(entrance, int(floor.id), _bays(ghost), _lift_ok(ghost), int(trip.id), ghost, _home_pref(trip)).is_empty():
			return {}   # no bay at all: the plan's own words follow
	else:
		var room := floor.duplicate()   # as it will be when the vehicle stands at the eye
		room.vehicles = (floor.get("vehicles", []) as Array) + [ghost]
		target = _bay_here(w, entrance, room, ghost)
		if target == Vector2.INF:
			var want := _two_bay_spot() if _two_bay(floor, ghost) else _park_want(entrance, room, ghost)
			var on := _nearest_hull(_hulls(floor, ghost, w), [want], ghost)
			return on if not carrier or _queued(w, on) else {}
	var v := _way_blocker(w, floor, ghost, eye, target, end, trip, asked)
	return v if not carrier or _queued(w, v) or _idle(v) else {}


## s2-dbg44: a parked vehicle with no order (not a carrier): it makes way (_unblock) for an arriving carrier too, which stays in its link till then.
static func _idle(v: Dictionary) -> bool:
	return not v.is_empty() and (v.get("uorder", {}) as Dictionary).is_empty() and not is_carrier(v)


## True for a trip vehicle that waits in its bay for the hall.
static func _queued(w: SimWorld, v: Dictionary) -> bool:
	return not v.is_empty() and not on_hold(v) and bool(SimWorld.Network13.trip_of(w, int(v.id)).get("queued", false))


## The Waiting words of a trip vehicle a standing hull `v` keeps from setting off ("" for {}): "goes first" for one that will go by itself (a
## trip of its own, or driving), else it is named (a Hold, or a parked one nothing makes way for).
static func _hull_words(w: SimWorld, v: Dictionary, in_link: bool, tail: String) -> String:
	if v.is_empty():
		return ""
	if _goes_first(w, v):
		return _hall_line(v, true, in_link)
	return "Waiting: a parked %s%s" % [String(_def(v).get("name", v.get("def", "vehicle"))), tail]


## True for a vehicle that leaves where it stands by itself: on a trip, or driving (one stood by the step check too).
static func _goes_first(w: SimWorld, v: Dictionary) -> bool:
	return String((v.get("uorder", {}) as Dictionary).get("type", "")) in MOVING_ORDERS or (not on_hold(v) and not SimWorld.Network13.trip_of(w, int(v.id)).is_empty())


## What keeps the departure of `trip` (its vehicle on `floor` of `entrance`, not a carrier: A58) in its bay: the hull in its way to the staging
## point (or the lift landing, then from there on the portal floor `pfloor`); {} when it may set off. Pure.
static func _go_block(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary, pfloor: Dictionary) -> Dictionary:
	if String(trip.get("kind", "")) == "carrier" or not unit.has("ufp"):
		return {}
	var pid := int(trip.portal)
	if int(floor.id) == int(pfloor.id):
		var stop := approach_point(w, pid, unit)
		var v := _way_blocker(w, floor, unit, unit.ufp, stop, pid, trip)
		if not v.is_empty():
			return v
		var still := _still(floor, unit, w)   # its end spot: turned there to face the mouth, and on into the eye
		var run := [stop, SimWorld.Network13.Links13.eye(w, pid)]
		return _nearest_hull(still, run, unit) if _hull_room(run, still, unit) < 0.0 else {}
	var v := _way_blocker(w, floor, unit, unit.ufp, Floor11.lift_at(floor), pid, trip)
	if not v.is_empty() or pfloor.is_empty():
		return v
	return _way_blocker(w, pfloor, unit, Floor11.lift_at(pfloor), approach_point(w, pid, unit), pid, trip)   # s2-dbg44: and its run on the portal floor, off the lift


## What the sim does about the hull `v` that keeps `trip` waiting ({}: none), in its own tick: the trip remembers it (trip.hull13: _queue_key lets
## a queued one go first), and an idle vehicle (no order, no trip, no carrier, no borer at work) makes way as at the lift landing (make_landing_way:
## one at a time on a floor) to the first spot where it stands clear and `block` (the same look with it there) no longer names a hull. Its
## drive is one of the hall's (net13_clear: portal `end`), so `trip` waits till it is out of the way.
const UNBLOCK_WAYS := 14   # ways to a spot _unblock searches for one layout ...
const UNBLOCK_STEP := 2    # ... of them in one look; the next look goes on from there (s2-dbg53: all in one tick took up to a second)
const ASIDE_NEXT := "aside_next13"   # trip key: where that search goes on: [the spot, ways searched, looks used] (saved; gone when the layout is new)


static func _unblock(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, v: Dictionary, unit: Dictionary, end: int, block: Callable, driving := false) -> void:
	if v.is_empty():
		trip.erase("hull13")
		return
	trip.hull13 = int(v.id)
	var queued := driving and _queued(w, v)   # s2-dbg44: `unit` is on its way already, so a queued one cannot go first: it makes way and stays queued (_make_way)
	if not (v.get("uorder", {}) as Dictionary).is_empty() or is_carrier(v) or SimWorld.Network13.busy(w, int(v.id)) or (_goes_first(w, v) and not queued) \
			or (floor.get("vehicles", []) as Array).any(func(u): return bool(u.get("uorder", {}).get(WAY_KEY, false))):
		return
	if _layout_new(w, entrance, end, v, trip):
		trip.erase(ASIDE_NEXT)
	elif not trip.has(ASIDE_NEXT):
		return   # it found no spot for it, and nothing on the floor has moved since
	var next: Array = trip.get(ASIDE_NEXT, [0, 0, 0])
	trip.erase(ASIDE_NEXT)
	var tries: Array = [_park_try(entrance, floor, v, w)]
	if _two_bay(floor, v):
		tries.append(_two_bay_spot())
	tries.append_array(Floor11.bay_points(floor))
	tries.append_array(_aside(floor, v, ASIDE_REACH, Vector2(1, 0) if portal_zone(w, end) == "w" else Vector2(0, 1)))
	var looks := int(next[2])
	var asked := int(next[1])
	var near := tries.size()   # B-325: then farther off, on both axes, as one that gives way in a ring (_give_way): an idle one never shuts a trip in for good
	for i in near + FAR_LOOKS:
		if i == near:
			tries.append_array(_far_aside(floor, v))
		if i >= tries.size():
			break
		if i < int(next[0]):
			continue
		var spot: Vector2 = tries[i]
		if i < near and looks >= ASIDE_LOOKS:
			continue
		if spot == Vector2.INF or (spot as Vector2).distance_to(v.ufp) < 0.01 or not _spot_clear(floor, v, spot, w) or Floor11.find_path(floor, v.ufp, spot, true).is_empty():
			continue
		var ghost := v.duplicate()
		ghost.ufacing = _stop_facing(floor, v, spot)
		ghost.ufp = spot
		if _hull_room([Floor11.lift_at(floor)], [ghost], unit) < 0.0:
			continue
		asked += 1
		if asked > UNBLOCK_WAYS:
			return   # s2-dbg52: enough (it took 4 s): one shut in like this is Jam13's
		if asked > int(next[1]) + UNBLOCK_STEP:
			trip[ASIDE_NEXT] = [i, asked - 1, looks]
			return
		if bool(_hull_way(w, floor, v, v.ufp, spot, end).blocked):   # never onto the lift landing, nor past a hull it cannot pass
			continue
		looks += 1
		var room := floor.duplicate()
		room.vehicles = (floor.vehicles as Array).map(func(u): return ghost if is_same(u, v) else u)
		if (block.call(room) as Dictionary).is_empty():
			var extra := {WAY_KEY: true, "net13_clear": end, "wait13": WAIT_WAY_HALL % _unit_name(unit)}
			if queued:
				extra.net13_way = int(SimWorld.Network13.trip_of(w, int(v.id)).id)
			trip.erase(ASIDE_SIG)
			_park_order(int(floor.id), v, spot, extra)
			U._track(w, entrance)
			return


## s2-dbg44: true when what a search for a spot aside for `unit` (portal `end`) reads is not as at the last look kept in `memo` (a trip or a unit:
## saved): a search that found none is made again only then (as B-238's block_sig). B-331: that is the portal, and of every floor of the bunker (a
## departure's way may cross two) its walls and doors, its lock and where its vehicles stand.
static func _layout_new(w: SimWorld, entrance: Dictionary, end: int, unit: Dictionary, memo: Dictionary) -> bool:
	var sig: Array = [int(unit.id), end, SimWorld.Network13.Links13.eye(w, end), portal_zone(w, end)]
	for floor in entrance.get("understrike_floors", []):
		var g := Floor11._grid(floor)
		sig.append([int(floor.id), Floor11.locked(floor), _sorted_cells(g.blocked), _sorted_cells(g.open), _sorted_cells(g.doors), _sorted_cells(g.foot),
			String(g.get("hall13", ""))].hash())
		for v in floor.get("vehicles", []):
			if v.has("ufp"):
				sig.append([int(v.id), v.ufp, float(v.get("ufacing", PARKED_FACING)), _moving(v) and int(v.id) != int(unit.id)])
	if memo.get(ASIDE_SIG, []) == sig:
		return false
	memo[ASIDE_SIG] = sig
	return true


## s2-dbg44: where an idle vehicle can stand a few tiles aside when no bay is clear: the ASIDE_LOOKS nearest tile centres of its floor within
## `reach` where its hull, along or across the hall, touches none (with `out`: off the lane of that portal axis).
static func _aside(floor: Dictionary, v: Dictionary, reach := ASIDE_REACH, out_axis := Vector2.ZERO, looks := ASIDE_LOOKS) -> Array:
	var half := _hull_half(v)
	var hulls: Array = (floor.get("vehicles", []) as Array).filter(func(u): return not is_same(u, v) and int(u.id) != int(v.id) and u.has("ufp"))
	var g := Floor11._grid(floor)
	var at: Vector2 = v.ufp
	var c := Vector2i(floori(at.x), floori(at.y))
	var out: Array = []
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var cell := c + Vector2i(dx, dy)
			if Floor11._enter(g, cell, true) and (out_axis == Vector2.ZERO or (Vector2(cell) + Vector2(0.5, 0.5)).dot(out_axis) >= LANE_ZONE):
				out.append([(Vector2(cell) + Vector2(0.5, 0.5)).distance_squared_to(at), out.size(), Vector2(cell) + Vector2(0.5, 0.5)])
	out.sort()
	var spots: Array = []
	for e in out:
		if spots.any(func(p): return (p as Vector2).distance_to(e[2]) < 2.0):
			continue   # spread out: a spot right beside one looked at answers the same
		if [0.0, PI * 0.5].any(func(f): return hulls.all(func(u): return _box_gap(e[2], f, half, u.ufp, float(u.get("ufacing", PARKED_FACING)), _hull_half(u)) >= 0.0)):
			spots.append(e[2])
			if spots.size() >= looks:
				break
	return spots


## True when `v` can drive to `spot` past the hulls standing now and does not stand on the lift landing there.
static func _aside_ok(w: SimWorld, floor: Dictionary, v: Dictionary, spot: Vector2, end: int) -> bool:
	var ghost := v.duplicate()
	ghost.ufacing = _stop_facing(floor, v, spot)
	ghost.ufp = spot
	return _box_gap(spot, ghost.ufacing, _hull_half(v), Floor11.lift_at(floor), 0.0, Vector2(1.0, 1.0)) >= 0.0 \
		and not Floor11.find_path(floor, v.ufp, spot, true).is_empty() and not bool(_hull_way(w, floor, v, v.ufp, spot, end).blocked)


## s2-dbg44 (round25): the vehicle of `trip` was stopped on its way by a standing hull (step_blocked) and found no way round: that hull makes way.
static func _stand_way(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	var order: Dictionary = unit.get("uorder", {})
	var path: Array = order.get("path", [])
	if String(trip.get("kind", "")) == "carrier":   # A58: it plans round standing hulls itself
		return
	if int(trip.get("step_block13", -9)) < w.tick - 1 or path.is_empty():
		trip.erase("hull13")
		return
	if w.tick % HALL_RECHECK != int(trip.id) % HALL_RECHECK:
		return
	var floor := Floor11.floor_of(entrance, unit)
	var look := func(f): return _way_blocker(w, f, unit, unit.ufp, path.back(), int(trip.portal), trip)
	var v: Dictionary = look.call(floor)
	if v.is_empty():
		var way := _hull_way(w, floor, unit, unit.ufp, path.back(), int(trip.portal))
		if bool(way.search):   # a way round after all (the one the gate knows; _replan_plain looks at the hulls' corners only)
			order.path = way.path
			return
	_unblock(w, trip, entrance, floor, v, unit, int(trip.portal), look, true)


## B-325: clear spots as _aside's, twice as far off and off the lanes of either portal wall.
static func _far_aside(floor: Dictionary, v: Dictionary) -> Array:
	return _aside(floor, v, 2 * ASIDE_REACH, Vector2(0, 1), FAR_LOOKS / 2) + _aside(floor, v, 2 * ASIDE_REACH, Vector2(1, 0), FAR_LOOKS / 2)


const FAR_LOOKS := 24     # clear spots looked at farther off, when none nearby will do
const ASIDE_REACH := 7    # tiles an idle vehicle steps aside at most (a Leviathan is 7.4 long) PROVISIONAL
const ASIDE_LOOKS := 4    # clear spots looked at in one search
const ASIDE_SIG := "aside_sig13"   # the layout of the last search aside
const WAIT_WAY_HALL := "Making way: the %s needs to pass."


## Where an arriving vehicle drives from the eye: the next bay of this floor, or the lift landing when its bay is held on another floor.
static func _bay_target(trip: Dictionary, entrance: Dictionary, floor: Dictionary) -> Vector2:
	var r: Dictionary = trip.get("reserve", {})
	if not r.is_empty() and int(r.entrance) == int(entrance.get("id", -1)) and int(r.floor_id) != int(floor.id):
		return Floor11.lift_at(floor)
	var free := SimWorld.FullFloor13.claim_spot(entrance, floor, trip.get("unit", {}), int(trip.get("id", -1)))   # B-280: the one table
	if free != Vector2.INF:
		return free
	var i := (floor.get("vehicles", []) as Array).size()
	var spot := _bay_spot(floor, i, trip.get("unit", {}))
	return spot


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
	if int(trip.get("job", -1)) >= 0 and on_hold(unit):   # B-336: not in the ring: it holds at its next stop (_job_held)
		trip[HOLD_LATER] = true
		unit.erase("uorder")
	if gone or unit.has("uorder") or w.tick - int(trip.emerge.at) >= drive_ticks(unit):
		var order: Dictionary = trip.pend   # an order given meanwhile (new orders) is left for the normal checks to end the trip
		trip.erase("pend")
		trip.erase("emerge")
		if gone:
			_unit_gone(w, trip, entrance)
		elif not unit.has("uorder"):
			if _unload_here(trip, unit, entrance):   # A53: the goods come off at the portal floor, then it drives to its bay
				_start_kneel(w, trip, "unload", order)
			else:
				_drive_off(w, trip, entrance, unit, order)   # B-219: past the parked vehicles (a carrier)


# ---------------------------------------------------------------- tick (C7)
## Every trip, in ascending id order.
static func tick(w: SimWorld) -> void:
	var net := _net(w)
	_resync_loads(w)
	if net.has("loads"):
		_tick_loads(w)
	var trips: Dictionary = net.trips
	for id in _sorted(trips):
		var trip: Dictionary = trips.get(id, {})
		if trip.is_empty():
			continue
		var was := int(trip.get("lk", -2))
		_tick_trip(w, trip)
		_relink(w, trip, was, not trips.has(id))   # D3: link.load follows every phase change of this trip


static func _tick_trip(w: SimWorld, trip: Dictionary) -> void:
	if trip.has("kneel") and _tick_kneel(w, trip):   # A53: kneeling at the portal floor to load or unload
		return
	if _job_held(w, trip):
		return
	if trip.has("stop"):   # a carrier stopped at a bunker for its job (load, unload, arrival)
		_tick_stop(w, trip)
		return
	if trip.has("entered") and ((trip.unit as Dictionary).is_empty() or w.tick >= int(trip.entered.at) + int(trip.entered.turn) + drive_ticks(trip.unit)):
		trip.erase("entered")   # the view has finished drawing it drive into the mouth
	if trip.has("pend"):   # driving out of the ring: no orders yet
		_tick_emerge(w, trip)
		return
	match String(trip.phase):
		"to_portal": _tick_to_portal(w, trip)
		"in_link", "returning": _tick_move(w, trip)
		"held": _tick_held(w, trip)
		"at_portal":
			var every := HALL_RECHECK if _hall_wait_portal(String(trip.get("reason", ""))) or String(trip.get("reason", "")).ends_with(MOUTH_TAIL) else RECHECK_TICKS
			if w.tick % every == int(trip.id) % every:
				_settle(w, trip)
		"to_bay": _tick_to_bay(w, trip)


const HOLD_LATER := "hold13"   # trip key: the player's Hold came where the carrier must not stop (in the ring); it holds at its next stop (saved)
const WAIT_HOLD := "Waiting: the %s is on Hold. Take it off Hold."


## B-336 (orch round26d): the player's Hold on the carrier of a freight job: true while the job waits for it. It stops where it is on a floor, keeps its trip
## and goods, both lines say why, and it goes on by itself once the Hold is lifted (as a queued one, or from its stop). On its last tiles into the ring or
## coming out of it (_tick_emerge) it drives on and holds at its next stop: in its bay, or on its way to the next portal. A job on its way home has
## nothing left to wait for: it ends.
static func _job_held(w: SimWorld, trip: Dictionary) -> bool:
	var out := String(trip.phase) == "to_portal"
	if int(trip.get("job", -1)) < 0 or not (out or String(trip.phase) == "to_bay") or trip.has("pend"):
		return false
	var entrance: Dictionary = w.entities.get(_where(w, trip), {})
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty():
		return false
	var line := WAIT_HOLD % _unit_name(unit)
	var last := out and String(trip.get("stage", "")) == "final"
	if trip.has(HOLD_LATER) and not last and (out or ((unit.get("uorder", {}) as Dictionary).is_empty() and not trip.has("exit13"))):
		trip.erase(HOLD_LATER)
		unit.uorder = {"type": "hold"}
	if not on_hold(unit):
		if String(trip.get("reason", "")) == line:
			if Floor11.in_cabin(entrance, int(unit.id)):
				return true   # it goes on once the lift has set it down
			if out and (unit.get("uorder", {}) as Dictionary).has(PARK_KEY):
				unit.uorder.net13_way = int(trip.id)   # its drive off the lift landing (clear_landing) is G13's, no new order
			_say(w, trip, "")
			var job := _ship(w, trip)
			if not job.is_empty():
				job.reason = ""
		return false
	if last:
		trip[HOLD_LATER] = true
		var eye := SimWorld.Network13.Links13.eye(w, int(trip.portal))
		if (unit.ufp as Vector2).distance_to(eye) <= EYE_REACH:
			_order_to_eye(w, trip, unit)
		else:
			_drive_to(w, trip, unit, _portal_floor(w, int(trip.portal)), eye)
		return false
	if not out and (String(trip.get("leg13", "")) == "home" or bool(trip.get("returned", false))):
		return false
	if String(trip.get("reason", "")) != line:
		for k in ["stage", "turn_until", "route_retry", "replan_at", "lift13", "hull13", "wdrive", "exit13", YIELD, ASIDE_SIG]:
			trip.erase(k)
		if out:
			trip.queued = true
		else:
			_release(w, trip, entrance)
		_say(w, trip, line)
		var ship := _ship(w, trip)
		if not ship.is_empty():
			ship.reason = line
	return true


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
	if not at_eye and w.tick % HALL_RECHECK == int(trip.id) % HALL_RECHECK and _shut_out(w, trip, entrance, unit, pfloor) and _reroute(w, trip, entrance, unit):
		return
	if trip.get("queued", false):   # A25: waiting in its bay for the hall
		_tick_queued(w, trip, entrance, unit)
		return
	if String(trip.get("stage", "")) == "lift" and (unit.get("uorder", {}) as Dictionary).is_empty() \
			and int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(pfloor.id):   # off the lift: on into the hall
		# A29/A30: it set off from its bay only when its run from the landing was clear too, and others have yielded to that run since
		# (_off_floor_claim). It is already driving: it does not queue again on the landing, where it would stand in the lane.
		_order_to_eye(w, trip, unit)
		return
	if _tick_lift_drive(w, trip, entrance, unit, pfloor):   # B-246: the drive to the lift on another floor
		return
	if not at_eye and _approach_step(w, trip, unit, pfloor):
		return
	if String(trip.get("stage", "")) == "final" and (int(trip.get("step_block13", -9)) >= w.tick - 1 \
			or (trip.has("route_retry") and w.tick % HALL_RECHECK == int(trip.id) % HALL_RECHECK)):   # s2-dbg51: a carrier is held without a step (_spoil_step) and waited for ever; s2-dbg44 (round25): on its last tiles to the eye a hull stopped it: what stands there idle or queued makes way, as at the staging point (_approach_step)
		for v in _lane_scan(w, pfloor, int(trip.portal), unit).idle:
			_send_clear(w, entrance, pfloor, v, int(trip.portal))
		_make_way(w, trip, unit, pfloor)
	_stand_way(w, trip, entrance, unit)
	var order: Dictionary = unit.get("uorder", {})
	if not at_eye and order.is_empty() and _stopped_short(w, trip, entrance, unit, pfloor):
		return
	if int(order.get("net13_trip", -1)) != int(trip.id):
		if not at_eye or not order.is_empty():   # floor11 erases uorder at the target: away from the eye it was re-ordered
			_end(w, trip, "cancelled", "New orders given.")
			return
	if String(trip.get("kind", "")) == "carrier" and String(trip.get("stage", "")) in ["approach", "final"] \
			and int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(pfloor.id) and _way_spoiled(pfloor, unit, order, w):
		var act := _spoil_step(w, trip, pfloor, unit, order, WAIT_PORTAL_TAIL)   # B-238: once per ROUTE_RETRY, else on while clear, else it waits
		if act != "keep":
			if act == "replan":
				unit.erase("uorder")   # B-237 (A58): a vehicle came to rest on its way; the way is chosen again, or it waits (_stopped_short)
				_drive_to(w, trip, unit, pfloor, order.target)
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
	if _reroute(w, trip, entrance, unit):
		return
	var link: Dictionary = _net(w).links[_leg_link(trip)]
	if bool(trip.get("load13", false)):   # A53: a freight job's goods go aboard here, on the portal floor, not in the bay
		_start_kneel(w, trip, "load")
		return
	for v in _lane_scan(w, pfloor, int(trip.portal), unit).idle:   # A27 (B-092): the same idle send as _approach_step, before the gate looks
		_send_clear(w, entrance, pfloor, v, int(trip.portal))
	var held := _mouth_out_busy(w, trip, unit, pfloor, true)   # A28 (B-085): one more gate for a vehicle that was at the eye already and never staged
	if held != "":
		_say(w, trip, held)
		return
	if _load(w, int(link.id)) >= _rule("LINK_CAPACITY") or SimWorld.Network13.Rail13.fills(w, int(link.id), unit):   # slice 4: too wide to pass a train
		_say(w, trip, "The link is full: waiting at the portal.")
		return
	_enter(w, trip, entrance, pfloor, unit, link)


## C7: the vehicle of `trip` is at its portal and looks at its link. Open: false, it goes in. Else another route is taken (from this portal: false; from
## another one: it drives there, true) or the trip ends and says why (true).
static func _reroute(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary) -> bool:
	var net := _net(w)
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	if _open_for(w, link, int(trip.owner)):
		return false
	var route := find_route(w, int(entrance.id), int(trip.to))
	if route.is_empty() or not _ensure_bay(w, trip, unit, int(entrance.id), route):
		var far := -1 if link.is_empty() else _other_end(link, int(trip.portal))
		var far_name := _name(w, int(net.portals.get(far, {}).get("bunker", trip.to)))
		if String(trip.get("dead_name", "")) != "":
			far_name = String(trip.dead_name)   # the record of a destroyed bunker is gone
		_end(w, trip, "cancelled", _no_link_words(w, trip, entrance, link, far_name))
		_drive_on(w, trip, entrance, unit)
		return true
	trip.route = route
	trip.leg = 0
	var first := _end_at(w, net.links[int(route[0])], int(entrance.id))
	if first == int(trip.portal):
		return false
	trip.portal = first   # another portal of this bunker: drive there
	_start_or_queue(w, trip, entrance, unit)
	if not trip.get("queued", false):
		_clear_wait(w, trip)
	return true


## B-329: true when the vehicle of `trip` stands on its portal's floor with its link gone or shut and a borer at work covers the rest of its way: it gets no
## nearer to the eye than here while the bore lasts, so it looks at its link from here (C7, _reroute) instead of waiting for the borer. Pure.
static func _shut_out(w: SimWorld, trip: Dictionary, entrance: Dictionary, unit: Dictionary, pfloor: Dictionary) -> bool:
	if _open_for(w, _net(w).links.get(_leg_link(trip), {}), int(trip.owner)) or _moving(unit) or not unit.has("ufp") \
			or int(Floor11.floor_of(entrance, unit).get("id", -1)) != int(pfloor.id):
		return false
	var pid := int(trip.portal)
	var run := [unit.ufp, approach_point(w, pid, unit), SimWorld.Network13.Links13.eye(w, pid)]
	return _still(pfloor, unit, w).any(func(v): return SimWorld.Network13.busy(w, int(v.id)) and SimWorld.Network13.trip_of(w, int(v.id)).is_empty() \
		and _hull_room(run, [v], unit) < 0.0)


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
	_job_event(w, trip, "held")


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
## (whether it is on a trip or not), nor through one turning or waiting for this portal in the hall. {busy: the words for a Waiting reason, ""
## when the lane from the eye to the hall wall is clear; idle: the vehicles standing idle in the lane with no trip}. Pure (A27).
static func _lane_scan(w: SimWorld, floor: Dictionary, end: int, unit: Dictionary) -> Dictionary:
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
	var working: Array = []
	var idle_in_lane: Array = []
	var held: Array = []
	var others: Array = []
	var tid := -1   # B-325: the lowest trip whose vehicle stands in the lane
	for v in floor.get("vehicles", []):
		var at: Vector2 = v.get("ufp", Vector2(-99, -99))
		if int(v.id) == int(unit.get("id", -1)) or int(v.get("ufloor", floor.id)) != int(floor.id) or at.x < -50.0:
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
			working.append(v)
		elif idle and in_zone:
			idle_in_lane.append(v)
		if (not on_trip.has(int(v.id)) or on_hold(v)) and not idle and not clearing and not _moving(v) and not (v.get("uorder", {}) as Dictionary).has("net13_way"):
			held.append(v)   # B-237: the player's Hold order: it stays, and the wait says which vehicle
		else:
			others.append(v)
			if on_trip.has(int(v.id)):
				tid = int(SimWorld.Network13.trip_of(w, int(v.id)).id) if tid < 0 else mini(tid, int(SimWorld.Network13.trip_of(w, int(v.id)).id))
	if working.is_empty() and others.is_empty() and not held.is_empty():
		return {"busy": "Waiting: a parked %s%s" % [_blocker_name([eye, far], held, unit), LANE_HOLD_TAIL], "idle": idle_in_lane}
	var busy := ""
	if not others.is_empty():
		var o := _first_by_id(others)
		busy = (LANE_WAIT if _rolls(w, o) else LANE_WAIT_STAND) % _unit_name(o)
	return {"busy": busy if working.is_empty() else BORER_WAIT % _unit_name(_first_by_id(working)), "idle": idle_in_lane, "tid": tid}


## B-341: true while `v` really drives or turns: _moving, but not one that waits for the lift or finds no way, and one that turns on the spot at its staging
## point or is coming out of a ring too. B-349: not one that stands for another passing by (PASSING); one that turns on the spot does not drive across the
## hall (`turns` false). For the words only.
static func _rolls(w: SimWorld, v: Dictionary, turns := true) -> bool:
	var trip: Dictionary = SimWorld.Network13.trip_of(w, int(v.id))
	if trip.has("pend") or (turns and String(trip.get("stage", "")) == "turn" and w.tick < int(trip.get("turn_until", 0))):
		return true
	return _moving(v) and not (v.get("uorder", {}) as Dictionary).has(PASSING)


## Of the vehicles `list` (not empty) the one with the lowest saved id.
static func _first_by_id(list: Array) -> Dictionary:
	return list.reduce(func(a, b): return a if int(a.id) <= int(b.id) else b)


## The lane's Waiting words, or "" when it is clear (pure, A27; the view may ask it).
static func _lane_busy(w: SimWorld, floor: Dictionary, end: int, unit: Dictionary) -> String:
	return String(_lane_scan(w, floor, end, unit).busy)


## s2-dbg52: the lane's words for the arrival of `trip`, or those for the vehicle the jam rule lets go first in this bunker. The one it lets go (go13) is not
## held by the lane: its whole way was looked at by hulls. s2-dbg53: those that stand; one that drives in the lane keeps it in its link as anyone (a Badger
## came out into an Atlas on its run to the eye), till it is through or stands. Pure.
static func _jam_or_lane(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> String:
	var first: Dictionary = SimWorld.Network13.Jam13.served(w, int(entrance.id), trip)
	if not first.is_empty():
		return _hall_line(first, true, true)
	if trip.has("go13"):
		floor = floor.duplicate()
		floor.vehicles = (floor.get("vehicles", []) as Array).filter(func(v): return _moving(v))
	return _lane_busy(w, floor, end, trip.unit)


## A27 (B-066): what the sim does before it looks at a mouth, in its own tick and never in a query: places for vehicles parked this tick, and an
## idle vehicle standing in the lane sent home (it must never block a portal for ever).
static func _prepare_mouth(w: SimWorld, trip: Dictionary, end: int) -> void:
	var portal: Dictionary = _net(w).portals.get(end, {})
	var entrance: Dictionary = {} if portal.is_empty() else w.entities.get(int(portal.bunker), {})
	if entrance.is_empty() or (trip.get("unit", {}) as Dictionary).is_empty():
		return
	Floor11._ensure_positions(entrance, true)   # B-272: G13's bays (B-251)
	var floor := U._floor(entrance, int(portal.floor_id))
	if int(entrance.owner) != int(trip.owner) or _floor_closed(floor):
		return
	for v in _lane_scan(w, floor, end, trip.unit).idle:
		_send_clear(w, entrance, floor, v, end)


## The vehicle drives home (its own bay position on this floor) out of the lane of portal `end`; the order says why, so the lane counts it
## until it is clear.
static func _send_clear(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, end: int) -> void:
	if entrance.is_empty():
		return
	var spot := _park_try(entrance, floor, unit, w)
	if spot == Vector2.INF and not on_hold(unit) and _layout_new(w, entrance, end, unit, unit):   # s2-dbg44 (round25): no clear bay (the one waiting for it may cover them): a few tiles aside, off the lane
		var eye := SimWorld.Network13.Links13.eye(w, end)
		var out := Vector2(1, 0) if portal_zone(w, end) == "w" else Vector2(0, 1)
		for c in _aside(floor, unit, 2 * ASIDE_REACH, out):
			if c.distance_to(eye) > 2.0 * body_radius(unit) and _spot_clear(floor, unit, c, w) and _aside_ok(w, floor, unit, c, end):
				spot = c
				break
	if spot != Vector2.INF:
		unit.erase(ASIDE_SIG)   # B-331: the step aside is found: its memo goes
	_park_order(int(floor.id), unit, spot if spot != Vector2.INF else _park_spot(entrance, floor, unit, w), {"net13_clear": end})
	U._track(w, entrance)


## A28 (B-069): the mouth of portal `end` is one lane. The Waiting words for `trip`, still in its link, while it may not come out there: another
## vehicle drives into that mouth (its `entered` drive, or it is still within its own length inside the link from that end) or comes out of it, or
## one with a lower trip id waits at that eye for the traffic (A30); "" when the mouth is free. Pure.
static func _mouth_busy(w: SimWorld, trip: Dictionary, end: int) -> String:
	var net := _net(w)
	for id in _sorted(net.trips):
		var o: Dictionary = net.trips[id]
		if int(o.id) == int(trip.id):
			continue
		if (o.has("entered") and int(o.entered.portal) == end) or (o.has("emerge") and int(o.emerge.portal) == end):
			return MOUTH_WAIT % _mouth_name(w, o, end)
		var unit: Dictionary = o.get("unit", {})
		if unit.is_empty():
			continue
		if String(o.phase) == "at_portal":
			if int(o.portal) == end and not trip.has("go13") and int(o.id) < int(trip.id) and _traffic(String(o.get("reason", ""))):
				return MOUTH_WAIT % _mouth_name(w, o, end)
			continue
		var link: Dictionary = net.links.get(_leg_link(o), {})
		if String(o.phase) in LINK_PHASES and not link.is_empty() and (int(link.a) == end or int(link.b) == end) and _far_end(o, link) != end:
			var from_end := int(o.pos) if end == int(link.a) else int(link.length) * 1000 - int(o.pos)
			if from_end < ceili(run_tiles(unit) * 1000.0):
				return MOUTH_WAIT % _mouth_name(w, o, end)
	return ""


## The name of the vehicle of trip `o` at the mouth of portal `end`: still in its link, or on that floor.
static func _mouth_name(w: SimWorld, o: Dictionary, end: int) -> String:
	var unit: Dictionary = o.get("unit", {})
	return _unit_name(unit if not unit.is_empty() else Floor11.find_unit(_portal_entrance(w, end), int(o.unit_id)))


## A28: a vehicle at its staging point does not drive into the eye of its portal while another comes out of that mouth or stands at the eye
## (in the chamber or the door). The words for its wait, "" when it may go. B-098: a started departure owns its run and the mouth, so it waits
## only for what never waits for it: a vehicle coming out (B-085), one driving there (an order: it ends), a departure at that eye about to go in
## (it waits only for a vehicle coming out and for room in the link), a borer at work, or a started departure with a lower trip id standing
## there (A28 ties). A queued vehicle there was sent out of the way by the tick (_make_way) and counts while it drives; one with a higher id
## does not count. From the eye itself (`at_eye`) it drives into the mouth, away from every vehicle in the hall: only one coming out is in its
## way. Pure.
static func _mouth_out_busy(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary, at_eye := false) -> String:
	var pid := int(trip.portal)
	var net := _net(w)
	for id in _sorted(net.trips):
		var o: Dictionary = net.trips[id]
		if int(o.id) != int(trip.id) and o.has("emerge") and int(o.emerge.portal) == pid:
			return MOUTH_WAIT_OUT % _mouth_name(w, o, pid)
	if at_eye:
		return ""
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	if trip.has("go13") and _hull_room([unit.ufp, eye], _hulls(floor, unit, w), unit) >= 0.0:
		return ""   # s2-dbg52: let go by the jam rule: only a hull on its way holds it
	var out := Vector2(1, 0) if portal_zone(w, pid) == "w" else Vector2(0, 1)
	var line := ""   # why, by the first of the floor's list; of several with that same why the lowest id is named
	var named: Dictionary = {}
	for v in floor.get("vehicles", []):
		var at: Vector2 = v.get("ufp", Vector2(-99, -99))
		if int(v.id) == int(unit.id) or at.x < -50.0 or at.dot(out) >= LANE_ZONE or at.distance_to(eye) >= body_radius(v) + body_radius(unit):
			continue
		var order: Dictionary = v.get("uorder", {})
		var o := SimWorld.Network13.trip_of(w, int(v.id))
		var why := ""
		if _drives(v, o):
			why = MOUTH_WAIT_DRIVE if not order.has("net13_clear") else (MOUTH_WAIT_MOVE if _rolls(w, v) else MOUTH_WAIT_EYE)
		elif o.is_empty():
			why = BORER_WAIT_OUT if SimWorld.Network13.busy(w, int(v.id)) else MOUTH_WAIT_EYE
		elif not bool(o.get("queued", false)) \
				and ((String(o.phase) == "to_portal" and int(o.portal) == pid and at.distance_to(eye) <= EYE_REACH) or int(o.id) < int(trip.id)):
			why = MOUTH_WAIT_EYE
		if why != "" and (line == "" or (why == line and int(v.id) < int(named.id))):
			line = why
			named = v
	return line if line == "" else line % _unit_name(named)


## B-103: does the vehicle `v` (trip `o`, {} for none) drive now? An order counts, but a make-way order (`net13_way`) only while it moves: it has
## not been planned yet, or its path is not empty. One whose path failed would be erased by the floor next tick and given again by _make_way.
static func _drives(v: Dictionary, o: Dictionary) -> bool:
	var order: Dictionary = v.get("uorder", {})
	if order.has("net13_way"):   # a make-way order (_make_way) drives while it is planned or has a path left
		return o.has("pend") or String(order.get("phase", "")) == "plan" or not (order.get("path", []) as Array).is_empty()
	return _moving(v) or o.has("pend")   # B-237 (A58): a Hold order is a standing hull, never one passing by


## B-098 (A28): a started departure at its staging point owns its run to the eye. A queued trip vehicle standing where the gate looks
## (_mouth_out_busy) waits in "its bay" for the hall and yields to this one's drive, so it can never be the one to move first: it is sent to
## its home bay out of the way, keeping its trip, its queue and its place in the queue (_tick_queued keeps the order). Tick only (A27).
static func _make_way(w: SimWorld, trip: Dictionary, unit: Dictionary, floor: Dictionary) -> void:
	var pid := int(trip.portal)
	var entrance := _portal_entrance(w, pid)
	if entrance.is_empty():
		return
	var eye := SimWorld.Network13.Links13.eye(w, pid)
	var out := Vector2(1, 0) if portal_zone(w, pid) == "w" else Vector2(0, 1)
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var o: Dictionary = trips[id]
		if int(o.id) == int(trip.id) or not bool(o.get("queued", false)):
			continue
		var v := Floor11.find_unit(entrance, int(o.unit_id))
		if v.is_empty() or not (v.get("uorder", {}) as Dictionary).is_empty() or int(Floor11.floor_of(entrance, v).get("id", -1)) != int(floor.id):
			continue
		var at: Vector2 = v.get("ufp", Vector2(-99, -99))
		if at.x > -50.0 and at.dot(out) < LANE_ZONE and at.distance_to(eye) < body_radius(v) + body_radius(unit):
			var got := _park_try(entrance, floor, v, w)   # B-297: a query until it is sent: nothing written on `v` before
			var home: Vector2 = at if got == Vector2.INF else got
			if Floor11.find_path(floor, at, home, Floor11.is_vehicle(entrance, v)).is_empty():
				continue   # B-103: it cannot get out; it stands and the gate does not count it (the floor would erase the order and it is given again)
			_park_mark(entrance, floor, v, got)
			_park_order(int(floor.id), v, home, {"net13_clear": pid, "net13_way": int(o.id)})
			U._track(w, entrance)


## A27 (R15, B-066, B-068): does the vehicle of `trip`, inside its link, come out at the eye it drives to (or waits at) now? "" when it does,
## else why not, in the words the trip shows. It covers every gate the sim checks before a vehicle leaves a link (a cut, the owner, a closed
## floor, the lane, the mouth (A28), the hall (A25, A30), the next bunker, a void hold), as if it stood at that eye now. Pure: it writes nothing
## (no orders, no places, no tracking), so the view may ask it every frame; the sim's _at_end and _settle act on the same plans.
## B-328: `asked` is the asker's own store of answers (_hull_way), handed down as an argument to every look; the sim's looks get null. The asker looks
## only while no step runs (MatchView.world_readable).
static func emerge_block(w: SimWorld, trip: Dictionary, asked := {}) -> String:
	var phase := String(trip.get("phase", ""))
	if (trip.get("unit", {}) as Dictionary).is_empty():
		return "Not in a link."
	if phase == "at_portal":
		return String(_settle_plan(w, trip, int(trip.portal), bool(trip.get("arriving", false)), asked).block)
	if phase == "held":
		return String(trip.reason) if String(trip.get("reason", "")) != "" else "Stopped in the link."
	if phase != "in_link" and phase != "returning":
		return "Not in a link."
	var link: Dictionary = _net(w).links.get(_leg_link(trip), {})
	if link.is_empty():
		return "The link is gone."
	if _cut_ahead(trip, link):
		return _cut_reason(link)
	var plan := _end_plan(w, trip, link, asked)
	if String(plan.kind) != "settle":
		return String(plan.block)
	return String(_settle_plan(w, trip, _far_end(trip, link), false, asked).block)


static func _with(plan: Dictionary, kind: String, block: String) -> Dictionary:
	plan.kind = kind
	plan.block = block
	return plan


## What _at_end does when the trip reaches the far end of its link (pure): {kind, block, ...}. kind: trapped, dead, enemy, closed, wait (the
## lane, the mouth or the hall: at_portal, `arriving`), arrive / arrive_nobay (its destination), next (an intermediate bunker), settle (_settle_plan).
static func _end_plan(w: SimWorld, trip: Dictionary, link: Dictionary, asked: Variant = null) -> Dictionary:
	var net := _net(w)
	if trapped(w, trip, link):
		return {"kind": "trapped", "block": _trapped_words(w, link)}
	var end := _far_end(trip, link)
	var portal: Dictionary = net.portals.get(end, {})
	var entrance: Dictionary = {} if portal.is_empty() else w.entities.get(int(portal.bunker), {})
	if entrance.is_empty():   # that bunker is gone: back toward the other end
		return {"kind": "dead", "block": _dead_reason(trip)}
	var floor := U._floor(entrance, int(portal.floor_id))
	var plan := {"entrance": entrance, "floor": floor}
	if int(entrance.owner) != int(trip.owner):
		return _with(plan, "enemy", "Waiting: %s is in enemy hands." % _name(w, int(entrance.id)))
	if _floor_closed(floor):   # A9
		return _with(plan, "closed", "Waiting: %s." % floor_closed_words(w, entrance, floor))
	if String(trip.phase) != "in_link":
		return _with(plan, "settle", "")
	var dest := int(portal.bunker) == int(trip.to)
	var busy := _jam_or_lane(w, trip, entrance, floor, end)
	if busy == "":
		busy = _mouth_busy(w, trip, end)
	if busy == "" and dest:
		busy = _hall_busy(w, trip, entrance, floor, end, asked)   # A25: its drive to the bay must not touch another trip vehicle's
	if busy != "":
		plan.arriving = dest   # _settle comes out at the eye once the way is clear
		return _with(plan, "wait", busy)
	if dest:
		return _arrive_plan(trip, entrance, floor, plan)
	var route: Array = trip.route
	if int(trip.leg) + 1 < route.size():
		var next: Dictionary = net.links.get(int(route[int(trip.leg) + 1]), {})
		var next_pid := -1 if next.is_empty() else _end_at(w, next, int(entrance.id))
		if next_pid >= 0 and _next_busy(w, trip, entrance, floor, end, next_pid, asked) == "":
			plan.next_pid = next_pid
			return _with(plan, "next", "")
	return _with(plan, "settle", "")


## s2-dbg43 (round25): the sim's own look (_at_end, _settle) at the hull that keeps an arrival in its link (_out_block), when that is what its
## plan waits for: the trip remembers it and an idle vehicle makes way (_unblock).
static func _note_out_block(w: SimWorld, trip: Dictionary, plan: Dictionary, end: int) -> void:
	trip.erase("hull13")
	if not String(plan.kind) in ["wait", "wait_here", "wait_across"] or _lane_busy(w, plan.floor, end, trip.unit) != "" or _mouth_busy(w, trip, end) != "":
		return
	var pid := int(plan.first) if String(plan.kind) == "wait_across" else -1
	var look := func(f): return _out_block(w, trip, plan.entrance, f, end, pid)
	_unblock(w, trip, plan.entrance, plan.floor, look.call(plan.floor), trip.unit, end, look)


## The trip reached the end of its link (pos at 0 or length * 1000).
static func _at_end(w: SimWorld, trip: Dictionary, link: Dictionary) -> void:
	var end := _far_end(trip, link)
	_prepare_mouth(w, trip, end)
	var plan := _end_plan(w, trip, link)
	_note_out_block(w, trip, plan, end)
	match String(plan.kind):
		"trapped":
			_stand_trapped(w, trip)
		"dead":
			_turn_from_dead(w, trip, link, end, String(plan.block))
		"enemy", "closed":
			_hold(w, trip, String(plan.block))
		"wait":
			trip.portal = end
			trip.phase = "at_portal"
			trip.arriving = bool(plan.arriving)
			_say(w, trip, String(plan.block))
		"arrive", "arrive_nobay":
			_arrive(w, trip, plan.entrance, plan.floor, end)
		"next":   # an intermediate bunker: out at this eye, on to the next leg's portal
			var entrance: Dictionary = plan.entrance
			trip.leg = int(trip.leg) + 1
			_exit(w, trip, entrance, plan.floor, end)
			trip.portal = int(plan.next_pid)
			trip.phase = "to_portal"
			_order_to_eye(w, trip, Floor11.find_unit(entrance, int(trip.unit_id)))
			_hold_emerge(w, trip, Floor11.find_unit(entrance, int(trip.unit_id)), end)
			_clear_wait(w, trip)
		_:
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


## What _settle does for the trip at the eye of `here_portal` with its unit still in trip.unit (pure): {kind, block, ...}. kind: gone, trapped,
## back (a captured end: into the link toward our own end), enemy, closed, wait (the lane or the mouth; arriving: the hall too), arrive /
## arrive_nobay, reenter / full / wait_across / across (a route on), wait_here / nobay / bay (a bay in this bunker).
static func _settle_plan(w: SimWorld, trip: Dictionary, here_portal: int, arriving: bool, asked: Variant = null) -> Dictionary:
	var net := _net(w)
	var portal: Dictionary = net.portals.get(here_portal, {})
	var entrance: Dictionary = {} if portal.is_empty() else w.entities.get(int(portal.bunker), {})
	if entrance.is_empty():
		return {"kind": "gone", "block": _dead_reason(trip)}
	var floor := U._floor(entrance, int(portal.floor_id))
	var here := int(entrance.id)
	var unit: Dictionary = trip.unit
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	var plan := {"entrance": entrance, "floor": floor, "link": link, "arriving": arriving}
	if trapped(w, trip, link):   # A23: no end of its own; it stays at the portal it reached
		return _with(plan, "trapped", _trapped_words(w, link))
	if int(entrance.owner) != int(trip.owner):   # this end was captured: back into the link toward our own end
		if not link.is_empty() and int(_portal_entrance(w, _other_end(link, here_portal)).get("owner", -1)) == int(trip.owner) \
				and String(link.state) == "open" and _load(w, int(link.id)) < _rule("LINK_CAPACITY"):
			return _with(plan, "back", "Turned back: %s is in enemy hands." % _name(w, here))
		return _with(plan, "enemy", "Waiting at the portal: %s is in enemy hands." % _name(w, here))
	if _floor_closed(floor):   # A24 (B-051): nothing comes out onto a raided floor; a closed portal floor has no usable link either
		return _with(plan, "closed", "Waiting at the portal: %s." % floor_closed_words(w, entrance, floor))
	var busy := _jam_or_lane(w, trip, entrance, floor, here_portal)
	if busy == "":
		busy = _mouth_busy(w, trip, here_portal)
	if busy == "" and arriving:   # it was held at the mouth of its own destination: its bay is still reserved
		busy = _hall_busy(w, trip, entrance, floor, here_portal, asked)
	if busy != "":
		return _with(plan, "wait", busy)
	if arriving:
		return _arrive_plan(trip, entrance, floor, plan)
	var route := find_route(w, here, int(trip.to))
	plan.route = route
	if not route.is_empty() and _bay_possible(w, trip, unit, here, route):
		var first := _end_at(w, net.links[int(route[0])], here)
		plan.first = first
		if first == here_portal:
			if _load(w, int(route[0])) < _rule("LINK_CAPACITY"):
				return _with(plan, "reenter", "Going on through the link.")
			return _with(plan, "full", "The link is full: waiting at the portal.")
		var across := _next_busy(w, trip, entrance, floor, here_portal, first, asked)   # A25: not through another trip vehicle on the way
		return _with(plan, "wait_across" if across != "" else "across", across)
	plan.release = not route.is_empty()   # _ensure_bay gives up the hold at the destination
	var hall_words := _hall_busy(w, trip, entrance, floor, here_portal, asked)
	if hall_words != "":
		return _with(plan, "wait_here", hall_words)
	if _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit)).is_empty():
		return _with(plan, "nobay", "Waiting at the portal: no free bay on %s." % _b(entrance, int(floor.id)))
	return _with(plan, "bay", "")


## At the trip's own portal with the unit still in trip.unit (returning, or at_portal retried, C7, A10): a usable route to `to` (with a bay
## there) goes on; else a free bay in this bunker; else wait at the portal (_settle_plan decides).
static func _settle(w: SimWorld, trip: Dictionary) -> void:
	var here_portal := int(trip.portal)
	_prepare_mouth(w, trip, here_portal)
	var arriving := bool(trip.get("arriving", false))
	trip.erase("arriving")
	var plan := _settle_plan(w, trip, here_portal, arriving)
	_note_out_block(w, trip, plan, here_portal)
	var kind := String(plan.kind)
	if kind == "gone":
		return   # on_entrance_destroyed deals with it
	if kind == "trapped":
		trip.trapped = true
		_release(w, trip)
		_say(w, trip, String(plan.block))
		return
	trip.erase("trapped")
	var entrance: Dictionary = plan.entrance
	var floor: Dictionary = plan.floor
	var unit: Dictionary = trip.unit
	match kind:
		"back":
			var link: Dictionary = plan.link
			trip.pos = 0 if here_portal == int(link.a) else int(link.length) * 1000
			trip.dir = 1 if here_portal == int(link.a) else -1
			trip.phase = "in_link"
			trip.route = [int(link.id)]
			trip.leg = 0
			_say(w, trip, String(plan.block), "Network13TripReturning")
		"enemy":
			_release(w, trip)   # shut in: no bay is kept at the destination meanwhile
			_say(w, trip, String(plan.block))
		"closed", "wait":
			trip.arriving = arriving
			_say(w, trip, String(plan.block))
		"arrive", "arrive_nobay":
			_arrive(w, trip, entrance, floor, here_portal)
		"reenter", "full", "wait_across", "across":
			var route: Array = plan.route
			_ensure_bay(w, trip, unit, int(entrance.id), route)
			trip.route = route
			trip.leg = 0
			var first := int(plan.first)
			if kind == "reenter":
				var next: Dictionary = _net(w).links[int(route[0])]
				trip.pos = 0 if first == int(next.a) else int(next.length) * 1000
				trip.dir = 1 if first == int(next.a) else -1
				trip.phase = "in_link"
				_say(w, trip, "")
			elif kind == "across":
				_exit(w, trip, entrance, floor, here_portal)   # another portal of this bunker: drive across the floors to it
				trip.portal = first
				trip.phase = "to_portal"
				_order_to_eye(w, trip, unit)
				_hold_emerge(w, trip, unit, here_portal)
				_say(w, trip, "")
			else:
				trip.phase = "at_portal"
				_say(w, trip, String(plan.block))
		_:
			if bool(plan.get("release", false)):
				_release(w, trip)
			var bay := _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit), -1, {}, _home_pref(trip)) if kind == "bay" else {}
			if bay.is_empty() or not _reserve(w, trip, entrance, bay, _bays(unit)):
				trip.phase = "at_portal"
				_say(w, trip, String(plan.block) if kind != "bay" else "Waiting at the portal: no free bay on %s." % _b(entrance, int(floor.id)))
				return
			var here := int(entrance.id)
			var turned_back := here != int(trip.to)   # false: held at its own destination's mouth while both ends were captured (A23)
			trip.to = here
			trip.returned = turned_back
			if turned_back and not String(trip.reason).begins_with("Turned back") and not String(trip.reason).ends_with("was destroyed."):   # keep the lost bunker's name
				_say(w, trip, "Turned back: no open way to go on.", "Network13TripReturning")
			_to_bay(w, trip, entrance, floor, here_portal)


## Whether _ensure_bay keeps or finds a bay at the destination for `route` from `here` (pure: the trip's own hold counts as free).
static func _bay_possible(w: SimWorld, trip: Dictionary, unit: Dictionary, here: int, route: Array) -> bool:
	var dest: Dictionary = w.entities.get(int(trip.to), {})
	if dest.is_empty():
		return false
	var arrive_floor := int(_net(w).portals[_last_portal(w, here, route)].floor_id)
	var r: Dictionary = trip.get("reserve", {})
	if not r.is_empty() and int(r.entrance) == int(trip.to) and (_lift_ok(unit) or int(r.floor_id) == arrive_floor):
		return true
	return not _pick_bay(dest, arrive_floor, _bays(unit), _lift_ok(unit), int(trip.id)).is_empty()


## The bays of the vehicles on `floor` that stay there (one already driving off to another floor is leaving it, A29).
static func _staying_bays(floor: Dictionary) -> int:
	var n := 0
	for v in floor.get("vehicles", []):
		if int(v.get("uorder", {}).get("floor_id", floor.id)) == int(floor.id):
			n += _bays(v)
	return n


## The floor holds more than it has room for: G12's count of the vehicles staying here plus the holds over its arrival bays;
## a full floor (A48d) when its holds no longer fit in adjacent free bays after the parked vehicles (FullFloor13.fits).
static func _over_full(floor: Dictionary) -> bool:
	if floor.get("room", {}).has("full13"):
		return not SimWorld.FullFloor13.fits(floor, 0)
	return _staying_bays(floor) + Floor11.reserved_bays(floor) > Floor11.arrival_bays(floor)


## The trip's hold in this bunker is still good: its floor works, fits a no-lift machine and is not over full with it (the hold was taken by
## something that ignores it).
static func _hold_ok(trip: Dictionary, entrance: Dictionary, floor: Dictionary) -> bool:
	var r: Dictionary = trip.get("reserve", {})
	if r.is_empty() or int(r.entrance) != int(entrance.id):
		return false
	var held := U._floor(entrance, int(r.floor_id))
	return not held.is_empty() and U.sector_operational(held) and not held.has("raid") \
		and (_lift_ok(trip.unit) or int(held.id) == int(floor.id)) \
		and not _over_full(held)


static func _arrive_plan(trip: Dictionary, entrance: Dictionary, floor: Dictionary, plan: Dictionary) -> Dictionary:
	var unit: Dictionary = trip.unit
	if _hold_ok(trip, entrance, floor) or not _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit), int(trip.id)).is_empty():
		return _with(plan, "arrive", "")
	return _with(plan, "arrive_nobay", "Waiting at the portal: no free bay on %s." % _b(entrance, int(floor.id)))


## in_link reached the destination (C4, R11): out at the far eye, on to the reserved bay.
static func _arrive(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> void:
	var unit: Dictionary = trip.unit
	if not _hold_ok(trip, entrance, floor):
		_release(w, trip)
		var bay := _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit), -1, unit, _home_pref(trip))
		if bay.is_empty() or not _reserve(w, trip, entrance, bay, _bays(unit)):
			trip.portal = end
			trip.phase = "at_portal"
			_say(w, trip, "Waiting at the portal: no free bay on %s." % _b(entrance, int(floor.id)))
			return
	_clear_wait(w, trip)
	_to_bay(w, trip, entrance, floor, end)


## The spot an arrival standing on `floor` (its bay floor) drives to: B-249 the two bays' centre for a two-bay vehicle, else _park_try's;
## Vector2.INF when no clear one (B-304, orch round22: never two two-bay vehicles there). Pure.
static func _bay_here(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> Vector2:
	if not _two_bay(floor, unit):
		return _park_try(entrance, floor, unit, w)
	var two := _two_bay_spot()
	return two if not unit.has("ufp") or _spot_clear(floor, unit, two, w) else Vector2.INF


## s2-dbg43 (round24 (1)): the spot of an arrival whose bay is held on another floor `to`: checked clear before it is given (_clear_bay); with
## none clear now, the bay it holds, checked again once it is on that floor (retry_parks).
static func _bay_there(w: SimWorld, to: Dictionary, unit: Dictionary) -> Vector2:
	var i := (to.get("vehicles", []) as Array).size()
	var spot := _clear_bay(w, to, unit, i)
	return spot if spot != Vector2.INF else _bay_spot(to, i, unit)


## Out of the link at `end` onto `floor`, then to the reserved bay (A15: the reservation ends when it reaches that floor).
static func _to_bay(w: SimWorld, trip: Dictionary, entrance: Dictionary, floor: Dictionary, end: int) -> void:
	var unit: Dictionary = trip.unit
	trip.portal = end
	_exit(w, trip, entrance, floor, end)
	var bay_floor := U._floor(entrance, int(trip.reserve.floor_id))
	var target: Vector2
	if int(bay_floor.id) == int(floor.id):
		target = _park_mark(entrance, floor, unit, _bay_here(w, entrance, floor, unit))
	else:
		target = _bay_there(w, bay_floor, unit)
	if int(bay_floor.id) == int(floor.id) and String(trip.get("kind", "")) == "carrier" and unit.has(PARK_WHY):
		unit.erase(PARK_WHY)   # dbg39: a carrier never ends its trip where it came out; it drives on and its trip checks the spot each tick
		target = _free_spot(floor, unit, _two_bay_spot() if _two_bay(floor, unit) else _park_want(entrance, floor, unit), w)   # (_tick_to_bay, A58)
	_park_order(int(bay_floor.id), unit, target, {"net13_trip": int(trip.id)})   # B-304: its spot is checked again every tick (retry_parks)
	if int(bay_floor.id) == int(floor.id) and String(trip.get("kind", "")) != "carrier":   # a carrier: _drive_off, by hulls (B-219)
		var way: Array = _hull_way(w, floor, unit, SimWorld.Network13.Links13.eye(w, end), target, end).path
		if not way.is_empty():   # B-070: the way that keeps clear of the vehicles parked on the floor, followed as given
			unit.uorder.path = way
			unit.uorder.phase = "final"
	elif int(bay_floor.id) != int(floor.id) and String(trip.get("kind", "")) != "carrier":   # s2-dbg43 (round25): the way to the lift the gate found clear
		var off := _hull_way(w, floor, unit, SimWorld.Network13.Links13.eye(w, end), Floor11.lift_at(floor), end)
		if bool(off.search):
			unit.uorder.merge({"path": off.path, "phase": "exit", "route": "lift", "exit_pos": Floor11.lift_at(floor)}, true)
	_hold_emerge(w, trip, unit, end)
	trip.phase = "to_bay"
	if int(bay_floor.id) == int(floor.id):
		_release(w, trip, entrance)


## B-073 (A33): the shortest way whose least room is at least ROOM_GAP; else the widest way.
## B-070 (A32): the drive from the eye of `end` to `target` on `floor` past the vehicles standing still there, computed once when the vehicle
## comes out. [] when the floor's own path keeps clear of them (the order plans it as usual). Else a search over a graph of the eye, the target,
## points along the door (in the chamber, on the hall wall, just inside the hall) and two rings of points around each still vehicle, joined by the
## straight legs the floor allows (_leg_ok): the shortest way with room to every still vehicle; where none has room, the widest way (largest
## least room), shortest of those. Never a way with less room than the floor's own path. Pure and deterministic (fixed node order, ties by index).
static func _clear_drive(w: SimWorld, floor: Dictionary, unit: Dictionary, end: int, target: Vector2) -> Array:
	return _clear_way(w, floor, unit, SimWorld.Network13.Links13.eye(w, end), target, end, false).path


## The one search behind B-070 (the exit drive, from the eye of portal `end`) and B-219 (a drive to portal `end`, `obb`: the bodies are
## measured as hulls, not circles, since the portal itself can lie within a parked hull's circle). {path: [] when the floor's own path keeps clear
## (the order plans it as usual), blocked: no way keeps the room the plain path had, or none that does not touch (obb only)}.
## `memo` (B-238): the trip of a carrier held by a parked vehicle. Its blocked answer is kept in `memo.block_sig` with every input the search
## reads (_block_sig); the same inputs ten ticks later are blocked again without a search. The key sits in the trip, so a save keeps it; a trip
## without it searches and answers the same.
static func _clear_way(w: SimWorld, floor: Dictionary, unit: Dictionary, from: Vector2, target: Vector2, end: int, obb: bool, memo := {}) -> Dictionary:
	var prior: Array = memo.get("block_sig", [])
	memo.erase("block_sig")
	var out := _clear_way_run(w, floor, unit, from, target, end, obb, prior, memo)
	return out


static func _clear_way_run(w: SimWorld, floor: Dictionary, unit: Dictionary, from: Vector2, target: Vector2, end: int, obb: bool, prior: Array,
		memo: Dictionary) -> Dictionary:
	var still := _still(floor, unit, w)
	var out := {"path": [], "blocked": false}
	if still.is_empty():
		return out
	if obb and from == unit.get("ufp", Vector2.INF) and _hull_room([from], still, unit) < 0.0:   # B-243: overlapped where it stands
		var free := _escape(floor, unit, still)
		if not free.is_empty():
			return _escape_way(w, floor, unit, free, target, end)
	var g := Floor11._grid(floor)
	var plain := floor_way(floor, unit, from, target)
	var room := _room_of([from] + plain, still, unit, obb)
	if room >= ROOM_GAP or plain.is_empty():
		return out
	if not obb and FloorTypes13.HALL_SOLIDS.has(g.get("hall13", "")) and _hull_room([from] + plain, still, unit, ROOM_GAP) >= ROOM_GAP:
		return out   # B-353: circles send a vehicle off a straight way that is clear, in between the crane's legs
	var lk := Floor11.locked(floor)
	var sig := _block_sig(g, lk, still, unit, from, target, end)
	if obb and not prior.is_empty() and prior == sig:   # B-238: nothing the search reads has changed since it found no way
		memo.block_sig = sig
		out.blocked = true
		return out
	var side := 0.5 * float(_bays(unit)) + 0.1   # the hull's half width and a margin: how far inside a door end its centre crosses the wall
	var nodes := _drive_nodes(w, floor, g, unit, from, end, target, still, side, obb)
	var start := _own_room(_room_of([from], still, unit, obb))
	var found := _find_way(nodes, g, lk, still, unit, side, room, obb, start, not memo.has("laned13"))
	var pts: Array = []
	for i in (found.way as Array).slice(1):
		pts.append(nodes[i])
	out.path = pts
	if obb and float(found.best) < start:   # touching all the way; a start already touching is not made worse
		out.path = []
		out.blocked = true
		memo.block_sig = sig
	return out


## The way of _search over `nodes` (the start, the target, the points near the parked hulls; the points tried after them are added to it), shared by
## _clear_way_run and _replan_plain. B-353: on a floor with drawn solids (HALL_SOLIDS) first the lanes of its aisle, off every solid and keeping ROOM_GAP; where
## no lane does (a vehicle stands across them, or in the bay asked for) the points near the hulls, then those with the lanes' if that way enters a solid. With
## no way off the solids that one stands: nobody is shut in.
static func _find_way(nodes: Array, g: Dictionary, lk: bool, still: Array, unit: Dictionary, side: float, room: float, obb: bool, start: float,
		by_lanes := true) -> Dictionary:
	if by_lanes and FloorTypes13.HALL_SOLIDS.has(g.get("hall13", "")):
		var g2 := _with_solids(g, unit, nodes[0])
		var lanes: Array = [nodes[0], nodes[1]] + _lane_nodes(g, unit)
		var way := _lane_way(lanes, g2, lk, still, unit, side)
		if not way.is_empty():
			nodes.assign(lanes)
			return {"way": way, "best": ROOM_GAP}
		if not obb:
			return {"way": [], "best": room}   # by hulls next (_hull_way_run): by circles nothing in front of the bays has room
	var legs := {}   # B-238: the rooms of the legs, shared by both searches (keyed by the two points, not by node indices)
	var found := _search(nodes, legs, g, lk, still, unit, side, room, obb, start if obb else -INF)
	if obb and float(found.best) < start:   # B-237: none near the parked hulls; the long way round the floor, past them
		var turns := _detour_nodes(g, lk, nodes[0], nodes[1], still, unit)
		if not turns.is_empty():   # B-238: no turn, no new node and leg: the first answer stands
			nodes.append_array(turns)
			found = _search(nodes, legs, g, lk, still, unit, side, room, obb, start)
	var g3 := _with_solids(g, unit, nodes[0]) if obb else {}
	var on: Array = found.way
	if range(1, on.size()).any(func(i): return _meets_solid(g3.get("solids13", []), unit, nodes[on[i - 1]], nodes[on[i]])):
		nodes.append_array(_lane_nodes(g, unit))
		var clear := _shortest_way(nodes, legs, g3, lk, still, unit, side, start, true, true, _node_caps(nodes, still, unit, true), start,
			_cut_boxes(still, unit, start), _in_boxes(nodes, still))
		if not clear.is_empty():
			return {"way": clear, "best": start}
	return found


## B-353: the shortest way over the aisle's lanes (node indices) that enters no solid of `g` and keeps ROOM_GAP from `still`, or [].
## One that stands nearer than that to a parked hull, or drives to a spot that is, need only touch none.
static func _lane_way(lanes: Array, g: Dictionary, lk: bool, still: Array, unit: Dictionary, side: float) -> Array:
	var caps := _node_caps(lanes, still, unit, true)
	var pose := _hull_room([lanes[0]], still, unit)
	var need := ROOM_GAP if minf(pose, caps[1]) >= ROOM_GAP else _own_room(pose)
	return _shortest_way(lanes, {}, g, lk, still, unit, side, need, true, true, caps, need, _cut_boxes(still, unit, need), _in_boxes(lanes, still))


## B-353: the floor's own way for the vehicle `unit` (Floor11.find_path, which knows no hull). On a hall with drawn solids, where that way leads its hull into
## one (a long borer turning beside the hall wall in front of bay 4), the way by the aisle's lanes instead, if there is one. With `w` (a drive that sets off)
## also where it comes nearer than ROOM_GAP to a parked vehicle: seen only at its nose, there is no room left to turn away between the solids.
static func floor_way(floor: Dictionary, unit: Dictionary, from: Vector2, to: Vector2, w: SimWorld = null) -> Array:
	var path := Floor11.find_path(floor, from, to, true)
	if path.is_empty() or not FloorTypes13.HALL_SOLIDS.has(Floor11._full_type(floor)):
		return path
	var g := _with_solids(Floor11._grid(floor), unit, from)
	var pts := [from] + path
	var still := _still(floor, unit, w) if w != null else []
	var touches := range(1, pts.size()).any(func(i): return _meets_solid(g.solids13, unit, pts[i - 1], pts[i]))
	if not touches and _hull_room(pts, still, unit, ROOM_GAP) >= ROOM_GAP:
		return path
	var lanes: Array = [from, path.back()] + _lane_nodes(g, unit)
	var way := _lane_way(lanes, g, Floor11.locked(floor), still, unit, 0.5 * float(_bays(unit)) + 0.1)
	if way.is_empty() and touches and not still.is_empty():   # a parked vehicle shuts every lane (it stands in the bay asked for): at least past the solids
		way = _lane_way(lanes, g, Floor11.locked(floor), [], unit, 0.5 * float(_bays(unit)) + 0.1)
	return path if way.is_empty() else way.slice(1).map(func(i): return lanes[i])


## B-353: the grid `g` for a search that keeps off the drawn solids (_leg_room; meets13: its answers).
static func _with_solids(g: Dictionary, unit: Dictionary, from: Vector2) -> Dictionary:
	var out := g.duplicate()
	out.merge({"solids13": _solids(g, unit, from), "meets13": {}})
	return out


## B-353: the drawn solids of the hall as [middle, half size] in tiles, without those `unit` stands in at `from` (an older save): it may drive out of them.
static func _solids(g: Dictionary, unit: Dictionary, from: Vector2) -> Array:
	var out: Array = []
	for r in FloorTypes13.HALL_SOLIDS.get(String(g.get("hall13", "")), []):
		var half := Vector2(r[2], r[3]) * 0.5
		var mid := Vector2(r[0], r[1]) + half
		if _box_gap(from, _pose_face(unit, from), _hull_half(unit), mid, 0.0, half) >= -SOLID_SLACK:
			out.append([mid, half])
	return out


const SOLID_SLACK := 0.06   # B-353: tiles a hull may reach into a drawn solid (half a crane leg): the floor's own lane at y 5.5 runs that close to the legs


## B-353: true when the hull of `unit` driving straight from `a` to `b`, nose first, enters one of `solids`: what it sweeps is one box.
static func _meets_solid(solids: Array, unit: Dictionary, a: Vector2, b: Vector2) -> bool:
	var half := _hull_half(unit) + Vector2(0.5 * a.distance_to(b), 0.0)
	var face := (b - a).angle() if a.distance_to(b) > 0.001 else _pose_face(unit, a)
	var mid := (a + b) * 0.5
	var ux := Vector2.from_angle(face).abs()
	var reach := Vector2(ux.x * half.x + ux.y * half.y, ux.y * half.x + ux.x * half.y) - Vector2.ONE * SOLID_SLACK   # half the upright box round it
	for s in solids:
		var d: Vector2 = (s[0] - mid).abs() - s[1] - reach
		if d.x < 0.0 and d.y < 0.0 and _box_gap(mid, face, half, s[0], 0.0, s[1]) < -SOLID_SLACK:
			return true
	return false


## B-353: the points of the drive aisle in front of the lift and of each bay, on each of its lanes, that a vehicle may stand on; for `unit` too long to turn
## there beside the hall wall also the points it swings by.
static func _lane_nodes(g: Dictionary, unit: Dictionary) -> Array:
	var type: Dictionary = FloorTypes13.TYPES[g.hall13]
	var out: Array = []
	for at in [type.landing] + type.bays:
		for y in FloorTypes13.AISLE_ROWS[g.hall13]:
			out.append(Vector2(at.x, y))
		var away := float(at.x - half_len(unit) < 0.0) - float(at.x + half_len(unit) > Floor11.W)
		for s in FloorTypes13.AISLE_SWING if away != 0.0 else []:
			out.append(Vector2(at.x + away * s.x, s.y))
	return out.filter(func(p): return Floor11._enter(g, Vector2i(floori(p.x), floori(p.y)), true))


## B-243 (A58): a carrier whose pose a still hull overlaps came there by no step of its own (a vehicle driven or set onto it). It gets free by
## itself and never moves the other vehicle: the nearest pose on a straight leg from where it stands, over ESCAPE_HEADINGS headings (its facing
## first, then round in turn), whose hull keeps ROOM_GAP (else 0) from every still hull. On the way no hull it overlaps is overlapped more than
## at the start and no other hull is touched (so Floor11's step check never stands it: _touches_ahead), over floor a vehicle may drive.
## {} when there is none, else {"at": pose, "face": heading}. The same pose always gives the same answer.
static func _escape(floor: Dictionary, unit: Dictionary, still: Array) -> Dictionary:
	var from: Vector2 = unit.ufp
	var face := float(unit.get("ufacing", PARKED_FACING))   # B-324: as every other hull that never drove
	var g := Floor11._grid(floor)
	var lk := Floor11.locked(floor)
	var least: Array = []   # per still hull: how deep it may overlap on the way (as deep as now, or not at all)
	for v in still:
		least.append(minf(0.0, _hull_room([from], [v], unit)))
	for want in [ROOM_GAP, 0.0]:
		var best := {}
		var best_d := INF
		for k in ESCAPE_HEADINGS:
			var head := wrapf(face + TAU * float(k) / float(ESCAPE_HEADINGS), -PI, PI)
			var d := _escape_run(g, lk, unit, still, least, head, want, minf(best_d - ESCAPE_STEP, ESCAPE_REACH))
			if d < best_d:
				best_d = d
				best = {"at": from + Vector2.from_angle(head) * d, "face": head}
		if not best.is_empty():
			return best
	return {}


## B-243: how far along `head` the hull of `unit` first keeps `want` from every hull of `still`, each never nearer than `least` allows on the
## way, posed every ESCAPE_STEP tiles up to `reach` over cells a vehicle may enter; INF when not within reach.
static func _escape_run(g: Dictionary, lk: bool, unit: Dictionary, still: Array, least: Array, head: float, want: float, reach: float) -> float:
	var from: Vector2 = unit.ufp
	var dir := Vector2.from_angle(head)
	var half := _hull_half(unit)
	var cell := Vector2i(floori(from.x), floori(from.y))
	var last: Array = []
	var d := 0.0
	while d <= reach + 0.000001:
		var p := from + dir * d
		var c := Vector2i(floori(p.x), floori(p.y))
		if c != cell:
			if not _cell_step(g, lk, cell, c):
				return INF
			cell = c
		var room := INF
		for i in still.size():
			var v: Dictionary = still[i]
			var gap := _box_gap(p, head, half, v.ufp, float(v.get("ufacing", PARKED_FACING)), _hull_half(v))
			if gap < float(least[i]) - ESCAPE_EPS or (i < last.size() and gap < 0.0 and gap < float(last[i]) - ESCAPE_EPS):   # never deeper, never into another
				return INF
			if last.size() < still.size():
				last.append(gap)
			else:
				last[i] = gap
			room = minf(room, gap)
		if d > 0.0 and room >= want:
			return d
		d += ESCAPE_STEP
	return INF


## B-243: true when a vehicle may drive from cell `a` into the next cell `b` (one step, a diagonal as Floor11.find_path allows one).
static func _cell_step(g: Dictionary, lk: bool, a: Vector2i, b: Vector2i) -> bool:
	if not Floor11._enter(g, b, true) or absi(b.x - a.x) > 1 or absi(b.y - a.y) > 1:
		return false
	if b.x == a.x or b.y == a.y:
		return Floor11._cross(g, a, b, lk)
	var p := Vector2i(b.x, a.y)
	var q := Vector2i(a.x, b.y)
	return Floor11._enter(g, p, true) and Floor11._enter(g, q, true) and Floor11._cross(g, a, p, lk) and Floor11._cross(g, a, q, lk) \
		and Floor11._cross(g, p, b, lk) and Floor11._cross(g, q, b, lk)


## B-243: the way of a carrier that gets free first (`free`, from _escape): the leg out, then the way on from there as _clear_way finds it.
## When there is no way on it is still blocked, and `escape` says where it drives to stand clear while it waits (_escape_order).
static func _escape_way(w: SimWorld, floor: Dictionary, unit: Dictionary, free: Dictionary, target: Vector2, end: int) -> Dictionary:
	var ghost := unit.duplicate()
	ghost.ufp = free.at
	ghost.ufacing = free.face
	var on := _clear_way_run(w, floor, ghost, free.at, target, end, true, [], {})
	if bool(on.blocked):
		return {"path": [], "blocked": true, "escape": free.at}
	var rest: Array = on.path if not (on.path as Array).is_empty() else floor_way(floor, ghost, free.at, target)
	return {"path": [free.at] + rest, "blocked": false}


## B-243: the order that drives a carrier out of a hull to `at` on `floor` while its trip waits (escape13: not the player's order).
static func _escape_order(trip: Dictionary, floor: Dictionary, at: Vector2) -> Dictionary:
	return {"type": "move", "floor_id": int(floor.id), "target": at, "path": [at], "phase": "final", "net13_trip": int(trip.id), "escape13": true}


const ESCAPE_HEADINGS := 16   # B-243: headings an overlapped carrier tries to drive out along
const ESCAPE_REACH := 4.0   # B-243: tiles it looks along each one for a clear pose
const ESCAPE_STEP := 0.05   # B-243: tiles between the poses an escape leg is checked at (finer than a tick's drive)
const ESCAPE_EPS := OVERLAP_EPS   # B-261 / B-270: a leg at a steady overlap is not deeper; one tolerance with the step check (_room_floor)


## B-238: everything a blocked search reads, to compare exactly (no hash, so no collision): the carrier's hull and pose, the way asked for, the
## floor's grid (B-240: its four cell sets, each sorted, its full-floor hall and the lock) and each still vehicle's hull and pose, in floor order.
## Values only; the same on every load. A signature of the older form (cell counts) never equals one of these: an old save searches once.
static func _block_sig(g: Dictionary, lk: bool, still: Array, unit: Dictionary, from: Vector2, target: Vector2, end: int) -> Array:
	var sig: Array = [int(unit.id), String(unit.get("def", "")), _pose_face(unit, from), from, target, end, lk,
		_sorted_cells(g.blocked), _sorted_cells(g.open), _sorted_cells(g.doors), _sorted_cells(g.foot), String(g.get("hall13", ""))]
	for v in still:
		sig.append([int(v.id), String(v.get("def", "")), v.ufp, float(v.get("ufacing", PARKED_FACING))])
	return sig


## B-240: the cells of a grid set (Vector2i keys), sorted: the same list for the same set, however the grid was built.
static func _sorted_cells(cells: Dictionary) -> Array:
	var out := cells.keys()
	out.sort()
	return out


## The way over `nodes` (indices) and its least room: the shortest with ROOM_GAP, else the widest when it beats `room` (the plain path's).
## s2-dbg52: `least`: a way with less room than this is no use to the caller (it reads "blocked" then); its legs are not measured to the end. The answer is
## that of measuring all of them.
static func _search(nodes: Array, legs: Dictionary, g: Dictionary, lk: bool, still: Array, unit: Dictionary, side: float, room: float, obb: bool, least := -INF) -> Dictionary:
	var caps := _node_caps(nodes, still, unit, obb)
	var seen := _in_boxes(nodes, still) if obb else []
	var cuts := _cut_boxes(still, unit, ROOM_GAP) if obb else []
	var way := _shortest_way(nodes, legs, g, lk, still, unit, side, ROOM_GAP, true, obb, caps, least, cuts, seen)
	if not way.is_empty():
		return {"way": way, "best": ROOM_GAP}
	var widest := _widest_room(nodes, legs, g, lk, still, unit, side, obb, caps, room + 0.001, least,
		_cut_boxes(still, unit, maxf(least, room + 0.001)) if obb else [], seen)
	if widest > room + 0.001:
		return {"way": _shortest_way(nodes, legs, g, lk, still, unit, side, widest - 0.000001, true, obb, caps, least,
			_cut_boxes(still, unit, widest - 0.000001) if obb else [], seen), "best": widest}
	return {"way": [], "best": room}


## s2-dbg52: per node, more room than any leg that starts or ends there can have (a hair over the bound: legs are measured in 32-bit vectors): the hull holds a
## disc of its half width at any heading, so its gap to a box is at most the point's distance to that box less that disc. Pure.
static func _node_caps(nodes: Array, still: Array, unit: Dictionary, obb: bool) -> Array:
	var half := _hull_half(unit)
	var disc := minf(half.x, half.y) if obb else body_radius(unit)
	var boxes: Array = []
	for v in still:
		boxes.append([v.ufp, -float(v.get("ufacing", PARKED_FACING)), _hull_half(v), body_radius(v)])
	var caps: Array = []
	for p in nodes:
		var cap := INF
		for b in boxes:
			var d: Vector2 = (p as Vector2) - (b[0] as Vector2)
			if obb:
				var q := d.rotated(b[1]).abs() - (b[2] as Vector2)
				cap = minf(cap, q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - disc)
			else:
				cap = minf(cap, d.length() - float(b[3]) - disc)
		caps.append(cap + 0.001)
	return caps


const SUB := 4             # parts of a cell's side in _middles
const SUB_SIDE := 40       # cells a side of its field ...
const SUB_AT := 12         # ... which begins this many cells before (0, 0)


static func _sub(p: Vector2) -> int:
	var x := floori(p.x * SUB) + SUB_AT * SUB
	var y := floori(p.y * SUB) + SUB_AT * SUB
	return y * SUB_SIDE * SUB + x if x >= 0 and y >= 0 and x < SUB_SIDE * SUB and y < SUB_SIDE * SUB else 0


## s2-dbg52: the quarter cells the middle of `unit` may get to from `from` with a room of `need` to every still hull (1 in the field by _sub), over cells and
## walls a vehicle may cross. Never too few: a quarter cell is shut only when no point of it has that room (its middle is within half its diagonal of each
## point of it; the hull holds a disc of its half width). So where this does not reach no way leads. [] when the floor does not fit the field.
static func _middles(g: Dictionary, lk: bool, still: Array, unit: Dictionary, need: float, from: Vector2) -> PackedByteArray:
	var row := SUB_SIDE * SUB
	var field := PackedByteArray()
	if _sub(from) == 0:
		return field
	field.resize(row * row)
	var half := _hull_half(unit)
	var r := need + minf(half.x, half.y) - 0.5 * sqrt(2.0) / SUB - 0.002
	for v in still:   # 2: shut by a hull
		var vh := _hull_half(v)
		var at: Vector2 = v.ufp
		var turn := -float(v.get("ufacing", PARKED_FACING))
		var reach := vh.length() + maxf(r, 0.0)
		var ax := Vector2.RIGHT.rotated(turn) / SUB
		for y in range(maxi(-SUB_AT * SUB, floori((at.y - reach) * SUB)), mini((SUB_SIDE - SUB_AT) * SUB - 1, floori((at.y + reach) * SUB)) + 1):
			var x0 := maxi(-SUB_AT * SUB, floori((at.x - reach) * SUB))
			var q := (Vector2(x0 + 0.5, y + 0.5) / SUB - at).rotated(turn)
			for x in range(x0, mini((SUB_SIDE - SUB_AT) * SUB - 1, floori((at.x + reach) * SUB)) + 1):
				var dx := absf(q.x) - vh.x
				var dy := absf(q.y) - vh.y
				q += ax
				if (dx < r and dy < r) if dx <= 0.0 or dy <= 0.0 or r <= 0.0 else dx * dx + dy * dy < r * r:
					field[(y + SUB_AT * SUB) * row + x + SUB_AT * SUB] = 2
	var cross := {}   # cell * 4 + side -> true when a vehicle may go over it
	var steps := [1, -1, row, -row]
	var sides := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var start := _sub(from)
	var queue := PackedInt32Array([start])
	field[start] = 1
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var x := c % row
		var y := c / row
		for k in 4:
			var to: int = c + steps[k]
			if to < 0 or to >= field.size() or field[to] != 0 or (k < 2 and to / row != y):
				continue
			var part := x % SUB if k < 2 else y % SUB
			if part == (SUB - 1 if k % 2 == 0 else 0):   # into the next cell
				var key := (y / SUB * SUB_SIDE + x / SUB) * 4 + k
				if not cross.has(key):
					var a := Vector2i(x / SUB - SUB_AT, y / SUB - SUB_AT)
					cross[key] = Floor11._enter(g, a + sides[k], true) and Floor11._cross(g, a, a + sides[k], lk)
				if not cross[key]:
					continue
			field[to] = 1
			queue.append(to)
	return field


## s2-dbg52: every node as each still hull sees it (its own axes), for _cut_off: [per hull: [per node: Vector3]].
static func _in_boxes(nodes: Array, still: Array) -> Array:
	var out: Array = []
	for v in still:
		var at: Vector2 = v.ufp
		var turn := -float(v.get("ufacing", PARKED_FACING))
		var on: Array = []
		for p in nodes:
			var q := ((p as Vector2) - at).rotated(turn)
			on.append(Vector3(q.x, q.y, 0.0))
		out.append(on)
	return out


## s2-dbg52: per still hull the boxes (in its own axes) no leg with a room of `need` can cross with the middle of `unit`: it holds a disc of its half width at
## any heading, so its gap to a hull is at most the way from its middle to that hull less the disc (a hair less: 32-bit vectors).
static func _cut_boxes(still: Array, unit: Dictionary, need: float) -> Array:
	var half := _hull_half(unit)
	var r := need + minf(half.x, half.y) - 0.002
	var out: Array = []
	for v in still:
		var vh := _hull_half(v)
		var on: Array = []
		for grow in ([Vector2(r, 0.0), Vector2(0.0, r)] if r > 0.0 else [Vector2(r, r)]):
			var h: Vector2 = vh + grow
			if h.x > 0.0 and h.y > 0.0:
				on.append(AABB(Vector3(-h.x, -h.y, -1.0), Vector3(2.0 * h.x, 2.0 * h.y, 2.0)))
		out.append(on)
	return out


## s2-dbg52: true when the leg from node i to node j crosses one of `cuts`: it has less room than they were made for, whatever its cells say.
static func _cut_off(cuts: Array, seen: Array, i: int, j: int) -> bool:
	for k in cuts.size():
		for box in cuts[k]:
			if (box as AABB).intersects_segment(seen[k][i], seen[k][j]) != null:
				return true
	return false


## B-237 (A58): the turns of the floor's own way from `from` to `target` that keeps off every cell a still hull covers: nodes for a way round
## along the floor's walls, where the points near the parked hulls give none (a hull lying across the hall's door row). [] when there is none.
static func _detour_nodes(g: Dictionary, lk: bool, from: Vector2, target: Vector2, still: Array, unit: Dictionary) -> Array:
	var start := Vector2i(floori(from.x), floori(from.y))
	var goal := Vector2i(floori(target.x), floori(target.y))
	var g2 := g.duplicate()
	g2.blocked = (g.blocked as Dictionary).duplicate()
	for v in still:
		var vh := _hull_half(v)
		var vf := float(v.get("ufacing", PARKED_FACING))
		var r := ceili(vh.length()) + 1
		var at := Vector2i(floori(v.ufp.x), floori(v.ufp.y))
		for y in range(at.y - r, at.y + r + 1):
			for x in range(at.x - r, at.x + r + 1):
				var c := Vector2i(x, y)
				if c != start and c != goal and _box_gap(Vector2(c) + Vector2(0.5, 0.5), 0.0, Vector2(0.5, 0.5), v.ufp, vf, vh) < 0.0:
					g2.blocked[c] = true
	var prev := {start: start}
	var queue: Array = [start]
	var head := 0
	while head < queue.size() and not prev.has(goal):
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not prev.has(n) and Floor11._enter(g2, n, true) and Floor11._cross(g2, c, n, lk):
				prev[n] = c
				queue.append(n)
	if not prev.has(goal):
		return []
	var cells: Array = [goal]
	while cells[0] != start:
		cells.push_front(prev[cells[0]])
	var out: Array = []
	for i in range(1, cells.size() - 1):   # the cells where the way turns
		if cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			out.append(Vector2(cells[i]) + Vector2(0.5, 0.5))
	return out


const ROOM_GAP := 0.25   # tiles: the least room a drive to the bay aims for, a gap the player can see (A33)
const IMMINENT_SLACK := 0.5   # tiles past one step that a spoiled way is looked at before the carrier stops (B-238)
const ROUTE_RETRY := 10   # ticks a carrier held by a parked vehicle waits before it looks for a way again (B-219)
const PARKED_FACING := PI * 0.25   # a vehicle that never drove has no facing: the bunker view stands it this way (under_floor_view)
const HULL_MARGINS := [0.45, 0.65]   # tiles a hull is grown by for the tight nodes of a drive that squeezes along it (B-219)
const HULL_STEP := 0.25   # tiles between the poses _hull_room tries along a drive
const RING_POINTS := 16
const RING_EXTRA := [0.02, 0.3]   # tiles outside the touching circle (after the chords' sag) of the two rings around a still vehicle
const DOOR_STEP := 0.2

## The graph's nodes: [eye, target, door points..., ring points...], only those whose cell can take the vehicle (B-070).
static func _drive_nodes(w: SimWorld, floor: Dictionary, g: Dictionary, unit: Dictionary, from: Vector2, end: int, target: Vector2, still: Array,
		side: float, obb := false) -> Array:
	if end < 0:   # s2-dbg52: no portal on this floor: past the hulls only
		return [from, target] + _hull_nodes(unit, still, obb).filter(func(p): return Floor11._enter(g, Vector2i(floori(p.x), floori(p.y)), true))
	var out := Vector2(1, 0) if portal_zone(w, end) == "w" else Vector2(0, 1)
	var door := _door_span(floor, end, out)
	var spots: Array = []
	var k := 0
	while door.x + side + DOOR_STEP * k < door.y - side - 0.001:
		spots.append(door.x + side + DOOR_STEP * k)
		k += 1
	spots.append(door.y - side)
	var cand: Array = []
	for depth in [-0.6, 0.0, 0.6]:
		for s in spots:
			cand.append(Vector2(s, depth) if out.y > 0.5 else Vector2(depth, s))
	cand.append_array(_hull_nodes(unit, still, obb))
	var nodes: Array = [from, target]
	for p in cand:
		if Floor11._enter(g, Vector2i(floori(p.x), floori(p.y)), true):
			nodes.append(p)
	return nodes


## The way-round points of `still` for `unit` (no portal door: B-263 uses them alone): hull corners when `obb`, else rings.
static func _hull_nodes(unit: Dictionary, still: Array, obb: bool) -> Array:
	var cand: Array = []
	for v in still:
		if obb:   # B-219: the corners and side middles of the hull grown by a margin: tight ones for a way squeezed along it, the unit's own reach for any heading
			var reach := _hull_half(unit).length()
			for margin in [HULL_MARGINS[0], HULL_MARGINS[1], reach + RING_EXTRA[0], reach + RING_EXTRA[1]]:
				var grown := _hull_half(v) + Vector2.ONE * float(margin)
				for sx in [-1.0, 0.0, 1.0]:
					for sy in [-1.0, 0.0, 1.0]:
						if sx != 0.0 or sy != 0.0:
							cand.append((v.ufp as Vector2) + Vector2(sx * grown.x, sy * grown.y).rotated(float(v.get("ufacing", PARKED_FACING))))
			continue
		var need := body_radius(v) + body_radius(unit)
		for extra in RING_EXTRA:
			var rad := need / cos(PI / RING_POINTS) + float(extra)
			for i in RING_POINTS:
				cand.append((v.ufp as Vector2) + Vector2.from_angle(TAU * i / RING_POINTS) * rad)
	return cand


## The least room of the straight leg between nodes i and j (cached in `legs`); -INF when the floor does not allow it.
## `stop`: below it any value below it will do. `need` (s2-dbg53): below that too, for this asker only: such a leg is not kept.
static func _leg_room(nodes: Array, legs: Dictionary, i: int, j: int, g: Dictionary, lk: bool, still: Array, unit: Dictionary, side: float,
		obb := false, stop := -INF, need := -INF) -> float:
	var a: Vector2 = nodes[i]
	var b: Vector2 = nodes[j]
	var key := Vector4(a.x, a.y, b.x, b.y) if (a.x < b.x or (a.x == b.x and a.y <= b.y)) else Vector4(b.x, b.y, a.x, a.y)   # B-238: by the points, so a longer node list keeps the legs
	if not legs.has(key):
		var room := (_hull_room([nodes[i], nodes[j]], still, unit, maxf(stop, need)) if obb else _room([nodes[i], nodes[j]], still, unit)) if _leg_ok(g, lk, nodes[i], nodes[j], side) else -INF
		if obb and room < need and room >= stop:
			return room
		legs[key] = room
	if g.has("solids13") and float(legs[key]) >= stop:   # B-353: asked last, once a leg
		if not g.meets13.has(key):
			g.meets13[key] = _meets_solid(g.solids13, unit, a, b)
		if g.meets13[key]:
			return -INF
	return float(legs[key])


## Dijkstra by length from node 0 (the eye) to node 1 (the target) over legs with more room than `least` (at least, when `or_equal`):
## the node indices of the way, or [] when there is none. Ties by the lower index.
static func _shortest_way(nodes: Array, legs: Dictionary, g: Dictionary, lk: bool, still: Array, unit: Dictionary, side: float, least: float,
		or_equal: bool, obb: bool, caps: Array, stop: float, cuts: Array, seen: Array) -> Array:
	var n := nodes.size()
	if caps[0] < least or caps[1] < least:   # s2-dbg52: no leg from the start, or into the end, has that room
		return []
	var use: Array = []
	for i in n:
		if caps[i] >= least:
			use.append(i)
	var dist: Array = []
	var prev: Array = []
	var done: Array = []
	for i in n:
		dist.append(INF)
		prev.append(-1)
		done.append(false)
	dist[0] = 0.0
	while true:
		var u := -1
		for i in use:
			if not done[i] and dist[i] < INF and (u < 0 or dist[i] < dist[u]):
				u = i
		if u < 0:
			return []
		if u == 1:
			break
		done[u] = true
		for v in use:
			if done[v] or v == u:
				continue
			var d: float = dist[u] + (nodes[u] as Vector2).distance_to(nodes[v])
			if d >= dist[v] or d >= dist[1]:   # s2-dbg52: no shorter way through here: its room is not asked
				continue
			if _cut_off(cuts, seen, u, v):
				continue
			var r := _leg_room(nodes, legs, u, v, g, lk, still, unit, side, obb, stop)
			if r > least or (or_equal and r >= least):
				dist[v] = d
				prev[v] = u
	var way: Array = [1]
	while way[0] != 0:
		way.push_front(prev[way[0]])
	return way


## The largest least room of any way from node 0 to node 1 (widest-path Dijkstra); -INF when none has more than `over` and at least `stop`.
static func _widest_room(nodes: Array, legs: Dictionary, g: Dictionary, lk: bool, still: Array, unit: Dictionary, side: float, obb: bool, caps: Array,
		over: float, stop: float, cuts: Array, seen: Array) -> float:
	var n := nodes.size()
	if caps[0] < stop or caps[1] < stop or minf(caps[0], caps[1]) <= over:
		return -INF
	var use := range(n)
	if obb:   # s2-dbg52: only the nodes a middle can get to at all; the end is not among them on most floors that are shut
		var got := _middles(g, lk, still, unit, maxf(stop, over), nodes[0])
		if not got.is_empty():
			if got[_sub(nodes[1])] != 1:
				return -INF
			use = use.filter(func(i): return caps[i] >= stop and caps[i] > over and got[_sub(nodes[i])] == 1)
	var best: Array = []
	var done: Array = []
	for i in n:
		best.append(-INF)
		done.append(false)
	best[0] = INF
	while true:
		var u := -1
		for i in use:
			if not done[i] and best[i] > -INF and (u < 0 or best[i] > best[u]):
				u = i
		if u < 0 or u == 1:
			break
		done[u] = true
		for v in use:
			if not done[v] and v != u:
				var most := minf(minf(best[u], caps[u]), caps[v])
				if most <= best[v] or most <= over or most < stop or most <= best[1]:   # s2-dbg52: this leg cannot make a wider way to it, or to the end
					continue
				if _cut_off(cuts, seen, u, v):
					continue
				var need := maxf(maxf(best[v], best[1]), maxf(over, stop))   # s2-dbg53: with less this leg is no use here, and is not measured to its end
				var r := minf(best[u], _leg_room(nodes, legs, u, v, g, lk, still, unit, side, obb, stop, need))
				if r > over and r >= need:
					best[v] = r
	return best[1]


## True when a vehicle drives straight from `a` to `b` on the floor grid `g` (lk: sealed partitions): every cell it passes takes a vehicle,
## every step between cells is open (the room's partitions; a hall wall only through a door, as Floor11._cross), it never cuts a corner where a
## hall wall meets, and it crosses a hall wall with its centre at least `side` inside the door's ends (the hull fits through). Pure.
static func _leg_ok(g: Dictionary, lk: bool, a: Vector2, b: Vector2, side: float) -> bool:
	var c := Vector2i(floori(a.x), floori(a.y))
	var goal := Vector2i(floori(b.x), floori(b.y))
	if not Floor11._enter(g, c, true) or not Floor11._enter(g, goal, true):
		return false
	var d := b - a
	var sx := 1 if d.x > 0.0 else -1
	var sy := 1 if d.y > 0.0 else -1
	var tx := INF if is_zero_approx(d.x) else (floorf(a.x) + (1.0 if d.x > 0.0 else 0.0) - a.x) / d.x
	var ty := INF if is_zero_approx(d.y) else (floorf(a.y) + (1.0 if d.y > 0.0 else 0.0) - a.y) / d.y
	var stx := INF if is_zero_approx(d.x) else 1.0 / absf(d.x)
	var sty := INF if is_zero_approx(d.y) else 1.0 / absf(d.y)
	var guard := absi(goal.x - c.x) + absi(goal.y - c.y) + 2
	while c != goal:
		guard -= 1
		if guard < 0 or minf(tx, ty) > 1.0 + 0.000001:
			return false
		if absf(tx - ty) < 0.000001:   # through a cell corner: both side cells too, and never across a hall wall
			var nc := c + Vector2i(sx, sy)
			var hx := c + Vector2i(sx, 0)
			var hy := c + Vector2i(0, sy)
			for p in [hx, hy, nc]:
				if not Floor11._enter(g, p, true) or Works.is_hall(p) != Works.is_hall(c):
					return false
			if not (Floor11._cross(g, c, hx, lk) and Floor11._cross(g, c, hy, lk) and Floor11._cross(g, hx, nc, lk) and Floor11._cross(g, hy, nc, lk)):
				return false
			c = nc
			tx += stx
			ty += sty
			continue
		var n := c + (Vector2i(sx, 0) if tx < ty else Vector2i(0, sy))
		if not Floor11._enter(g, n, true) or not Floor11._cross(g, c, n, lk):
			return false
		if Works.is_hall(c) != Works.is_hall(n):
			var at := a + d * minf(tx, ty)
			var out_cell := n if Works.is_hall(c) else c
			if not _door_fits(g, out_cell, at.y if tx < ty else at.x, tx < ty, side):
				return false
		if tx < ty:
			tx += stx
		else:
			ty += sty
		c = n
	return true


## True when every cell along the hall wall within `side` of `along` is a door, on the wall side of `out_cell` (the cell outside the hall);
## `vertical`: the wall runs along y (the cells differ in x).
static func _door_fits(g: Dictionary, out_cell: Vector2i, along: float, vertical: bool, side: float) -> bool:
	for k in range(floori(along - side + 0.000001), floori(along + side - 0.000001) + 1):
		if not g.doors.has(Vector2i(out_cell.x, k) if vertical else Vector2i(k, out_cell.y)):
			return false
	return true


## `_hull_room` when `obb`, else the circles' `_room`.
static func _room_of(pts: Array, still: Array, unit: Dictionary, obb: bool) -> float:
	return _hull_room(pts, still, unit) if obb else _room(pts, still, unit)


## Half the hull of a vehicle: along its facing (half_len) and across it (half its bays wide), tiles.
## B-324 (orch round26): the facing of `unit` at the pose `p`: its own; one that never drove (no ufacing) stands where it was put as every other hull
## reads it (PARKED_FACING). Taken as 0 there, a clear pose read as an overlap and its first step might swing into the hull beside it. A pose it
## does not stand at yet (a lift landing) keeps G12's 0.
static func _pose_face(unit: Dictionary, p: Vector2) -> float:
	return float(unit.get("ufacing", PARKED_FACING if p == unit.get("ufp", Vector2.INF) else 0.0))


static func _hull_half(unit: Dictionary) -> Vector2:
	return Vector2(half_len(unit), 0.5 * float(_bays(unit)))


## B-219: the least gap (tiles, negative when they touch) between the hull of `unit` driving `pts`, nose along each leg and posed every HULL_STEP
## tiles, and the hulls of `still`. Hulls are boxes, as the view draws them: the circles of `_room` swallow the portal a parked MB stands beside.
## s2-dbg52: `stop`: once the gap is below it, it is not measured further (the value is then only known to be below it).
static func _hull_room(pts: Array, still: Array, unit: Dictionary, stop := -INF) -> float:
	var room := INF
	var half := _hull_half(unit)
	var reach := half.length()
	for v in still:
		var vh := _hull_half(v)
		var vf := float(v.get("ufacing", PARKED_FACING))
		for i in maxi(1, pts.size() - 1):   # one pose for a single point
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[mini(i + 1, pts.size() - 1)]
			var off := Geometry2D.get_closest_point_to_segment(v.ufp, p, q).distance_to(v.ufp)
			if off > vh.length() + reach + 1.0:
				continue   # too far to hold the least gap of this drive
			if off * GAP_AXIS - vh.length() - reach > room + 0.001:
				continue   # no pose of this leg can beat the least gap so far
			var face := (q - p).angle() if p.distance_to(q) > 0.001 else _pose_face(unit, p)
			var steps := maxi(1, ceili(p.distance_to(q) / HULL_STEP))
			var step := p.distance_to(q) / float(steps)
			var last := INF
			var k := 0
			while k <= steps:   # s2-dbg49: poses that cannot hold the least gap are not measured; the result is that of all of them
				var gap := _box_gap(p.lerp(q, float(k) / float(steps)), face, half, v.ufp, vf, vh)
				room = minf(room, gap)
				if room < stop:
					return room
				if gap > last + 0.0001:
					break   # along a straight leg the gap is convex: once it grows it never shrinks again
				last = gap
				k += 1 + (floori(maxf(0.0, gap - room - 0.001) / step) if step > 0.0001 else 0)   # and it shrinks by no more than the way driven
	return room


## s2-dbg49: the gap of two boxes (_box_gap) is at least this share of the distance of their centres less both half diagonals: one of the two axes of a box
## lies within 45 degrees of the line between the centres.
const GAP_AXIS := 0.70710678


## The gap between two boxes (centre, facing, half sizes) on the best separating axis; negative when they overlap, by how far.
static func _box_gap(ca: Vector2, fa: float, ha: Vector2, cb: Vector2, fb: float, hb: Vector2) -> float:
	var ua := Vector2.from_angle(fa)
	var ub := Vector2.from_angle(fb)
	var d := cb - ca
	var best := -INF
	for ax in [ua, ua.orthogonal(), ub, ub.orthogonal()]:
		var ra := absf(ax.dot(ua)) * ha.x + absf(ax.dot(ua.orthogonal())) * ha.y
		var rb := absf(ax.dot(ub)) * hb.x + absf(ax.dot(ub.orthogonal())) * hb.y
		best = maxf(best, absf(ax.dot(d)) - ra - rb)
	return best


## The least room (tiles) the drive `pts` of `unit` leaves between its body and those of the vehicles `still`; negative when they touch.
static func _room(pts: Array, still: Array, unit: Dictionary) -> float:
	var room := INF
	for v in still:
		room = minf(room, path_gap(pts, [v.ufp]) - body_radius(v) - body_radius(unit))
	return room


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
	if (unit.get("uorder", {}) as Dictionary).has("then13"):
		return   # s2-dbg52: it steps aside and gets its own drive back after that (Jam13)
	if trip.has("exit13"):   # B-219: held at the eye by a parked vehicle; looks again every ROUTE_RETRY ticks
		var now: Dictionary = unit.get("uorder", {})
		if not now.is_empty() and not now.has("escape13"):   # the player gave it a new order meanwhile (B-243: not its own way out)
			trip.erase("exit13")
			trip.erase("route_retry")
		elif w.tick >= int(trip.get("route_retry", 0)):
			_drive_off(w, trip, entrance, unit, trip.exit13)
			return
		else:
			return
	var floor := Floor11.floor_of(entrance, unit)
	var r: Dictionary = trip.get("reserve", {})
	if not r.is_empty() and int(floor.id) == int(r.floor_id):
		_release(w, trip, entrance)
		r = {}
	var order: Dictionary = unit.get("uorder", {})
	if int(order.get("net13_trip", -1)) != int(trip.id):   # at its bay, or the player gave it a new order
		_release(w, trip, entrance)
		if String(trip.get("kind", "")) == "carrier":
			_carrier_arrived(w, trip, entrance)
			return
		_net(w).trips.erase(int(trip.id))
		if bool(trip.get("returned", false)):
			w.emit("Network13TripEnded", {"building_id": int(entrance.id), "trip_id": int(trip.id), "result": "returned",
				"reason": String(trip.reason)})
		else:
			w.emit("Network13TripArrived", {"building_id": int(entrance.id), "trip_id": int(trip.id), "floor_id": int(floor.id)})
		return
	if String(trip.get("kind", "")) == "carrier" and (_way_spoiled(floor, unit, order, w) or _park_blocked(floor, unit, order, w)):   # B-237 (A58): its way and bay are chosen again
		var again := {"type": "move", "floor_id": int(order.floor_id), "target": order.target, "path": [], "phase": "plan", "net13_trip": int(trip.id), PARK_KEY: true}
		var act := _spoil_step(w, trip, floor, unit, order, WAIT_OFF_TAIL)   # B-238: once per ROUTE_RETRY, else on while clear, else it waits
		if act == "replan":
			unit.erase("uorder")
			_drive_off(w, trip, entrance, unit, again)
		if act != "keep":
			if act == "stop":
				trip.exit13 = again
			return
	_stand_way(w, trip, entrance, unit)
	if r.is_empty():
		_clear_wait(w, trip)
		return
	var held := U._floor(entrance, int(r.floor_id))
	if not U.sector_operational(held) or held.has("raid"):   # A15: next free floor, tried every 20 ticks
		_say(w, trip, "Waiting: %s is held by the enemy." % _b(entrance, int(held.id)))
		if w.tick % RECHECK_TICKS == int(trip.id) % RECHECK_TICKS:
			_release(w, trip, entrance)
			var bay := _pick_bay(entrance, int(floor.id), _bays(unit), _lift_ok(unit), -1, {}, _home_pref(trip))
			if bay.is_empty() or not _reserve(w, trip, entrance, bay, _bays(unit)):
				_reserve(w, trip, entrance, held, _bays(unit))   # keep the old hold until a floor frees up
			else:
				order.floor_id = int(bay.id)
				order.target = _bay_there(w, bay, unit)
				order.path = []
				order.phase = "plan"
				order[PARK_KEY] = true   # B-304 (orch round22): checked again once it is on that floor
	elif Floor11.waiting_for_lift(entrance, int(unit.id)) and not U.bunker_has_power(w, entrance):
		_say(w, trip, "Waiting: no power for the lift in %s." % _name(w, int(entrance.id)))
	else:
		_clear_wait(w, trip)


# ---------------------------------------------------------------- cuts, lost links, lost bunkers
## A link was cut at tile `at`: trips ahead of the cut stop and wait; trips past it go on (C7).
static func on_cut(w: SimWorld, link: Dictionary, at: int) -> void:
	var before := _lks(w)
	_on_cut(w, link, at)
	_relink_all(w, before)   # D3: link.load after the trips this moved


static func _on_cut(w: SimWorld, link: Dictionary, at: int) -> void:
	var trips: Dictionary = _net(w).trips
	for id in _sorted(trips):
		var trip: Dictionary = trips[id]
		if String(trip.phase) in ["in_link", "returning"] and _leg_link(trip) == int(link.id) and _ahead(trip, at):
			_hold(w, trip, _cut_reason(link))


## A link is gone for good (WP2a erases it only when no trip is inside; kept safe if one is).
static func on_link_lost(w: SimWorld, link_id: int) -> void:
	var before := _lks(w)
	_on_link_lost(w, link_id)
	_relink_all(w, before)   # D3: link.load after the trips this moved


static func _on_link_lost(w: SimWorld, link_id: int) -> void:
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


## A43: an enemy destroys a trip's vehicle (and what it carries) inside its link, at the cell it stands on; one Network13UnitsLost
## naming `cause`, link.load kept (D3). Raids13 calls this, never the private functions below.
static func destroy_in_link(w: SimWorld, trip: Dictionary, killer: int, why: String, cause: String) -> void:
	var net := _net(w)
	var link: Dictionary = net.links.get(_leg_link(trip), {})
	var route: Array = link.get("route", [])
	var at: Vector2 = trip.get("unit", {}).get("pos", Vector2.ZERO)
	if not route.is_empty():
		at = Vector2(route[clampi(int(trip.get("pos", 0)) / 1000, 0, route.size() - 1)]) + Vector2(0.5, 0.5)
	var portal: Dictionary = net.portals.get(int(trip.get("portal", -1)), {})
	var was := _in_lk(trip)
	_strand(w, trip, at, killer, int(portal.get("bunker", -1)), why, cause)
	_relink(w, trip, was, true)


## A43: empties a carrier's goods in its link (Human B looting) and keeps its passenger. The ledger is the caller's.
static func empty_cargo(w: SimWorld, trip: Dictionary) -> void:
	var unit: Dictionary = trip.get("unit", {})
	_set_cargo(w, trip, unit, {}, passenger_of(unit))


## A43: the link a trip is counted in now, or -1 (read-only).
static func link_of(trip: Dictionary) -> int:
	return _leg_link(trip)


## C7 stranded rule: the unit comes back to the world at `pos` and is destroyed; one Network13UnitsLost.
static func _strand(w: SimWorld, trip: Dictionary, pos: Vector2, killer: int, building_id: int, why := "", cause := "network13_stranded") -> void:
	var unit: Dictionary = trip.unit
	var name := _unit_name(unit)
	var count := 1 + _cargo_count(unit)
	trip.unit = {}
	_release(w, trip)
	_net(w).trips.erase(int(trip.id))
	_wreck(w, trip, unit, pos, killer, building_id, cause)
	_job_event(w, trip, "failed")
	unit.erase("uorder")
	unit.pos = pos
	w.entities[int(unit.id)] = unit
	w.cache.erase("sim_index")
	w.destroy(int(unit.id), cause, killer)
	Transport._invalidate(w)
	w.emit("Network13UnitsLost", {"building_id": building_id, "trip_id": int(trip.id), "count": count,
		"cause": cause, "goods_lost": trip.get("lost", {})})
	w.emit("Network13TripEnded", {"building_id": building_id, "trip_id": int(trip.id), "result": "lost",
		"reason": ("Lost in the link: %s. Both ends were destroyed." % name) if why == "" else ("Lost in the link: %s. %s" % [name, why])})


static func _cargo_count(unit: Dictionary) -> int:
	var n := 0
	var cargo = unit.get("cargo", [])
	if cargo is Dictionary:   # a carrier (D3): its one passenger
		var p: Dictionary = cargo.get("vehicle", {})
		return 0 if p.is_empty() else 1 + _cargo_count(p)
	for inner in cargo:
		if inner is Dictionary:
			n += 1 + _cargo_count(inner)
	return n


## Network13.on_entrance_destroyed, before G12 destroys what is on the floors (C7, A7).
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var before := _lks(w)
	_on_entrance_destroyed(w, entrance, killer)
	_relink_all(w, before)   # D3: link.load after the trips this moved


static func _on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var net := _net(w)
	var id := int(entrance.id)
	var name := _name(w, id)
	var gone := ("%s was destroyed." % name) if name != "" else "The bunker was destroyed."
	_carriers_die_with(w, entrance)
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
				_wreck(w, trip, unit, entrance.pos, killer, id, "bunker_entrance_destroyed")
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


# ---------------------------------------------------------------- carriers (slice 2 WP8a: D3, D6, D7; LOG-01d, LOG-01e e2/e3, LOG-02b)
## A carrier trip is a trip with kind "carrier", `job` (shipment id or -1), `home` (entrance id), `home_floor` (the floor it left, A29) and
## `leg13` ("source" | "dest" | "home" for a job, "" when the player sent it). Between legs it stays a to_bay trip parked in its bunker with
## `stop = {what: "arrive" | "load" | "unload" | "home", until}`. Goods ride in `unit.cargo.goods`, a vehicle in `unit.cargo.vehicle` (D6),
## never both. A load or unload of a vehicle waits vehicle_ticks in `network13.loads[carrier_id]` (the vehicle stays on the floor till then).
const CARGO_LOST := "network13_cargo_lost"


static func is_carrier(unit: Dictionary) -> bool:
	return not unit.is_empty() and not (_def(unit).get("carrier13", {}) as Dictionary).is_empty()


static func goods_of(unit: Dictionary) -> Dictionary:
	var cargo = unit.get("cargo", null)
	return cargo.get("goods", {}) if cargo is Dictionary else {}


static func passenger_of(unit: Dictionary) -> Dictionary:
	var cargo = unit.get("cargo", null)
	return cargo.get("vehicle", {}) if cargo is Dictionary else {}


## The bunker a carrier goes back to after a job: set by network13_set_home, else `here` (where it stands).
static func home_of(_w: SimWorld, unit: Dictionary, here := -1) -> int:
	return int(unit.get("home13", here))


## The floor a trip's vehicle came from (A29 _drive_on): slice 1 trips keep it in `home`, carrier trips in `home_floor`.
static func _home_floor(trip: Dictionary, fallback: int) -> int:
	if String(trip.get("kind", "")) == "carrier":
		return int(trip.get("home_floor", fallback))
	return int(trip.get("home", fallback))


## On a trip or a job, boring or lining, or loading / unloading a vehicle.
static func carrier_busy(w: SimWorld, unit_id: int) -> bool:
	return _net(w).get("loads", {}).has(unit_id) or SimWorld.Network13.busy(w, unit_id)


## The carrier of a trip: in the link (trip.unit) or parked / driving in its bunker.
static func carrier_unit(w: SimWorld, trip: Dictionary) -> Dictionary:
	if not (trip.get("unit", {}) as Dictionary).is_empty():
		return trip.unit
	var entrance: Dictionary = w.entities.get(_where(w, trip), {})
	return Floor11.find_unit(entrance, int(trip.get("unit_id", -1))) if not entrance.is_empty() else {}


## Where a job's carrier stands for its job: "source" (loading), "dest" (unloading), "home" (back, at the home event); "" while moving.
## A53: loading and unloading happen kneeling on the portal floor, so "source" / "dest" hold only through the kneel (trip.kneel).
static func carrier_at(_w: SimWorld, trip: Dictionary) -> String:
	if trip.has("kneel"):   # A53: kneeling on the portal floor to load (source) or unload (dest)
		return "source" if String(trip.kneel.op) == "load" else "dest"
	if trip.is_empty() or not trip.has("stop") or String(trip.stop.get("what", "")) == "arrive":
		return ""
	var leg := String(trip.get("leg13", ""))
	return leg if leg in ["source", "dest", "home"] else ""


static func _ship(w: SimWorld, trip: Dictionary) -> Dictionary:
	var job := int(trip.get("job", -1))
	return {} if job < 0 else _net(w).get("shipments", {}).get(job, {})


## Tests only: an Array here collects the name of every job event sent (never read by the sim, never hashed).
static var job_event_spy = null


## Tells the job's shipment what happened (Freight13, through Network13: no preload cycle).
static func _job_event(w: SimWorld, trip: Dictionary, what: String) -> void:
	if job_event_spy is Array:
		job_event_spy.append(what)
	if int(trip.get("job", -1)) >= 0:
		SimWorld.Network13.Freight13.on_trip_event(w, trip, what)


static func _goods_words(goods: Dictionary) -> String:
	var parts: Array = []
	for key in _sorted(goods):
		parts.append("%d %s" % [int(goods[key]), SimWorld.Network13.Freight13._words(String(key))])
	return ", ".join(parts)


## Every key of `goods` fits in the free Storage of `dest` (D7 send refusal).
static func _room_for(w: SimWorld, dest: Dictionary, goods: Dictionary) -> bool:
	for key in _sorted(goods):
		var free: int = SimWorld.Network13.Stock13.capacity(w, dest, String(key)) - SimWorld.Network13.Stock13.stock_of(w, dest, String(key))
		if int(goods[key]) > free:
			return false
	return true


## Writes the cargo in the D3 shape (no key while empty) and mirrors the goods into the job's shipment (D6: one truth, cargo.goods).
static func _set_cargo(w: SimWorld, trip: Dictionary, unit: Dictionary, goods: Dictionary, vehicle: Dictionary) -> void:
	if goods.is_empty() and vehicle.is_empty():
		unit.erase("cargo")
	else:
		unit.cargo = {"goods": goods, "vehicle": vehicle}
	var ship := _ship(w, trip)
	if not ship.is_empty():
		ship.goods = goods.duplicate()


## The carrier's goods leave the cargo into this bunker's Storage (what does not fit stays in the surface pool: goods go up the lift).
static func _goods_home(w: SimWorld, trip: Dictionary, unit: Dictionary, entrance: Dictionary) -> void:
	var goods := goods_of(unit).duplicate()
	if goods.is_empty():
		return
	_set_cargo(w, trip, unit, {}, passenger_of(unit))
	if entrance.is_empty() or int(entrance.owner) != int(unit.owner):
		return
	for key in _sorted(goods):
		SimWorld.Network13.Stock13.put(w, entrance, String(key), int(goods[key]))


## The carrier's goods leave the side's ledger (D5; food through Food12). Once: the cargo is emptied first. trip.lost says what went.
## `building_id` >= 0 (the carrier died on a floor of that bunker, A41): one Network13StockLost per key says so.
static func _lose_goods(w: SimWorld, trip: Dictionary, unit: Dictionary, building_id := -1) -> void:
	var goods := goods_of(unit).duplicate()
	if goods.is_empty():
		return
	_set_cargo(w, trip, unit, {}, passenger_of(unit))
	var fid := int(unit.owner)
	var lost := {}
	for key in _sorted(goods):
		var n := mini(int(goods[key]), SimWorld.Network13.Stock13.ledger(w, fid, String(key)))
		if n <= 0:
			continue
		if String(key) == "food":
			Food12.take(w, fid, n, CARGO_LOST)
		elif not w.spend(fid, {String(key): n}, CARGO_LOST):
			continue
		lost[String(key)] = n
		if building_id >= 0:
			w.emit("Network13StockLost", {"owner": fid, "owners": [fid], "key": String(key), "amount": n, "building_id": building_id,
				"cause": "destroyed", "unit_id": int(unit.id)})
	if not trip.is_empty():
		trip.lost = lost


## A carrier dies away from any floor (stranded, or at a dead portal): its goods leave the ledger and its passenger is destroyed with it.
static func _wreck(w: SimWorld, trip: Dictionary, unit: Dictionary, pos: Vector2, killer: int, _building_id: int, cause: String) -> void:
	if not (unit.get("cargo", null) is Dictionary):
		return
	_lose_goods(w, trip, unit)
	var p := passenger_of(unit)
	unit.erase("cargo")   # no D3 cargo ever reaches a surface entity (G12 reads cargo as an Array)
	if p.is_empty():
		return
	p.erase("uorder")
	p.pos = pos
	w.entities[int(p.id)] = p
	w.cache.erase("sim_index")
	w.destroy(int(p.id), cause, killer)


## Before G12 destroys a bunker's floors: every carrier there loses its goods, and its passenger is put on the floor to die with the rest.
static func _carriers_die_with(w: SimWorld, entrance: Dictionary) -> void:
	var lists: Array = []
	for floor in entrance.get("understrike_floors", []):
		lists.append(floor.get("vehicles", []))
	lists.append(entrance.get("understrike_lift", {}).get("units", []))
	for list in lists:
		for unit in (list as Array).duplicate():
			if not (unit.get("cargo", null) is Dictionary):
				continue
			_lose_goods(w, SimWorld.Network13.trip_of(w, int(unit.id)), unit, int(entrance.id))
			var p := passenger_of(unit)
			unit.erase("cargo")
			if not p.is_empty():
				p.ufloor = unit.get("ufloor", p.get("ufloor", -1))
				p.ufp = unit.get("ufp", p.get("ufp", Vector2.ZERO))
				(list as Array).append(p)


## _end of a carrier trip (cancelled, lost, no link): a carrier still standing in a bunker puts its goods there; the job failed.
static func _carrier_ended(w: SimWorld, trip: Dictionary, where: int) -> void:
	if (trip.get("unit", {}) as Dictionary).is_empty():
		var entrance: Dictionary = w.entities.get(where, {})
		var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
		if not unit.is_empty():
			_goods_home(w, trip, unit, entrance)
	_job_event(w, trip, "failed")


## The trip is over in `entrance`: "arrived" (Network13TripArrived) or a TripEnded result ("returned", "cancelled").
static func _finish(w: SimWorld, trip: Dictionary, entrance: Dictionary, kind: String) -> void:
	var unit := Floor11.find_unit(entrance, int(trip.unit_id))
	_release(w, trip, entrance)
	_net(w).trips.erase(int(trip.id))
	if kind == "arrived":
		w.emit("Network13TripArrived", {"building_id": int(entrance.id), "trip_id": int(trip.id),
			"floor_id": int(Floor11.floor_of(entrance, unit).get("id", -1)) if not unit.is_empty() else -1})
	else:
		w.emit("Network13TripEnded", {"building_id": int(entrance.id), "trip_id": int(trip.id), "result": kind, "reason": String(trip.reason)})


# ---------------------------------------------------------------- carrier commands (D7)
## The carrier `cid` parked (not in the lift) in this bunker, or {}.
static func _carrier_here(entrance: Dictionary, cid: int) -> Dictionary:
	var unit := Floor11.find_unit(entrance, cid)
	if unit.is_empty() or not is_carrier(unit) or Floor11.floor_of(entrance, unit).is_empty() or _in_lift(entrance, cid):
		return {}
	return unit


static func _boarding(w: SimWorld, vid: int) -> bool:
	var loads: Dictionary = _net(w).get("loads", {})
	for cid in _sorted(loads):
		if String(loads[cid].op) == "load" and int(loads[cid].vehicle) == vid:
			return true
	return false


static func _bay_free(floor: Dictionary, unit: Dictionary) -> bool:
	return U.sector_operational(floor) and not floor.has("raid") \
		and SimWorld.FullFloor13.fits(floor, _bays(unit))


static func _load_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var carrier := _carrier_here(entrance, int(cmd.get("carrier_id", -1)))
	if carrier.is_empty():
		return "Choose a carrier."
	if carrier_busy(w, int(carrier.id)):
		return "This carrier is busy."
	var p := passenger_of(carrier)
	if not p.is_empty() or not goods_of(carrier).is_empty():
		return "This carrier already carries %s." % (_unit_name(p) if not p.is_empty() else _goods_words(goods_of(carrier)))
	var vid := int(cmd.get("vehicle_id", -1))
	var v := Floor11.find_unit(entrance, vid)
	if v.is_empty() or vid == int(carrier.id) or not Floor11.is_vehicle(entrance, v) or _in_lift(entrance, vid) \
			or int(Floor11.floor_of(entrance, v).get("id", -1)) != int(Floor11.floor_of(entrance, carrier).id) \
			or SimWorld.Network13.busy(w, vid) or _boarding(w, vid):
		return "Park the vehicle on the carrier's floor."
	if not Content13.CARRY_FITS.has(String(v.def)):
		return "%s does not fit on the carrier." % _unit_name(v)
	if not SimWorld.Design13.fits_carrier(v):
		return "%s does not fit on the carrier with its packages." % _unit_name(v)   # slice 7
	return ""


static func _unload_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var carrier := _carrier_here(entrance, int(cmd.get("carrier_id", -1)))
	if carrier.is_empty():
		return "Choose a carrier."
	var p := passenger_of(carrier)
	if p.is_empty():
		return "This carrier carries no vehicle."
	if carrier_busy(w, int(carrier.id)):
		return "This carrier is busy."
	var floor := Floor11.floor_of(entrance, carrier)
	if not _bay_free(floor, p):
		return "No free bay on %s to unload into." % _b(entrance, int(floor.id))
	return ""


static func _home_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var machine: Dictionary = SimWorld.Finds13.machine_here(entrance, int(cmd.get("carrier_id", -1)))   # slice 6: a splitter, cask carrier or ejector truck
	if not machine.is_empty():
		return SimWorld.Finds13.home_error(entrance, machine)
	var carrier := _carrier_here(entrance, int(cmd.get("carrier_id", -1)))
	if carrier.is_empty():
		return "Choose a carrier."
	if home_of(w, carrier, int(entrance.id)) == int(entrance.id):
		return "This is already its home."
	return ""


static func _apply_carrier(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	var cid := int(cmd.carrier_id)
	var carrier := _carrier_here(entrance, cid)
	if carrier.is_empty():   # slice 6: only a machine's home order gets here without a carrier (_home_error)
		SimWorld.Finds13.set_home(entrance, SimWorld.Finds13.machine_here(entrance, cid))
		return
	if String(cmd.type) == "network13_set_home":
		carrier.home13 = int(entrance.id)
		return
	var net := _net(w)
	if not net.has("loads"):
		net.loads = {}
	var load := String(cmd.type) == "network13_load_vehicle"
	net.loads[cid] = {"op": "load" if load else "unload", "vehicle": int(cmd.vehicle_id) if load else int(passenger_of(carrier).id),
		"until": w.tick + int(_def(carrier).get("carrier13", {}).get("vehicle_ticks", 800)), "entrance": int(entrance.id),
		"floor_id": int(Floor11.floor_of(entrance, carrier).id), "owner": int(entrance.owner)}


## Each tick while a load or unload waits: at `until` the vehicle goes aboard (out of floor.vehicles in the same tick) or comes off
## onto a free bay of the carrier's floor (an unload waits for one). A carrier that left its floor, died or changed hands drops the order.
static func _tick_loads(w: SimWorld) -> void:
	var net := _net(w)
	var loads: Dictionary = net.loads
	for cid in _sorted(loads):
		var rec: Dictionary = loads[cid]
		var entrance: Dictionary = w.entities.get(int(rec.entrance), {})
		var carrier := _carrier_here(entrance, int(cid)) if not entrance.is_empty() and int(entrance.owner) == int(rec.owner) else {}
		if carrier.is_empty() or int(Floor11.floor_of(entrance, carrier).get("id", -1)) != int(rec.floor_id):
			loads.erase(cid)
			continue
		if w.tick < int(rec.until):
			continue
		if String(rec.op) == "load":
			_board(w, entrance, carrier, int(rec.vehicle))
			loads.erase(cid)
		elif _unboard(w, entrance, carrier):
			loads.erase(cid)
	if loads.is_empty():
		net.erase("loads")


static func _board(w: SimWorld, entrance: Dictionary, carrier: Dictionary, vid: int) -> void:
	var v := Floor11.find_unit(entrance, vid)
	var floor := Floor11.floor_of(entrance, carrier)
	if v.is_empty() or int(Floor11.floor_of(entrance, v).get("id", -1)) != int(floor.id) or _in_lift(entrance, vid) \
			or SimWorld.Network13.busy(w, vid) or not passenger_of(carrier).is_empty() or not goods_of(carrier).is_empty():
		return
	Floor11._dequeue(entrance, vid)
	(floor.vehicles as Array).erase(v)
	v.erase("uorder")
	carrier.cargo = {"goods": {}, "vehicle": v}
	U._track(w, entrance)


static func _unboard(w: SimWorld, entrance: Dictionary, carrier: Dictionary) -> bool:
	var p := passenger_of(carrier)
	if p.is_empty():
		return true
	var floor := Floor11.floor_of(entrance, carrier)
	if not _bay_free(floor, p):
		return false
	if not floor.has("vehicles"):
		floor.vehicles = []
	# dbg36: the pose it had where it was loaded means nothing here (as its own it would win a bay another vehicle, or its carrier, stands
	# on); off the floor while its spot is chosen. With no clear spot it stays aboard and is tried again (never set down onto a hull).
	var was: Variant = p.get("ufp")
	p.ufp = Vector2(-99, -99)
	floor.vehicles.append(p)
	var spot := _park_try(entrance, floor, p, w, float(carrier.get("ufacing", 0.0)), true)   # B-297: a query until it is set down: nothing written on `p`; s2-dbg42 (round24): an instant set-down, at the facing it is set down with, tested against where hulls stand now
	if spot == Vector2.INF:
		(floor.vehicles as Array).erase(p)
		if was is Vector2:
			p.ufp = was
		return false
	p.erase(PARK_WHY)
	_set_cargo(w, {}, carrier, goods_of(carrier), {})
	p.ufloor = int(floor.id)
	p.ufp = spot
	p.ufacing = float(carrier.get("ufacing", 0.0))
	p.erase("uorder")
	U._track(w, entrance)
	return true


# ---------------------------------------------------------------- freight jobs (API frozen for WP8b: start_carrier, carrier_at, on_trip_event)
## {entrance, unit}: carrier `cid` of side `fid` parked in one of fid's bunkers, or {}.
static func _parked(w: SimWorld, cid: int, fid: int) -> Dictionary:
	var net := _net(w)
	for id in _sorted(net.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty() or int(entrance.owner) != fid:
			continue
		var unit := _carrier_here(entrance, cid)
		if not unit.is_empty():
			return {"entrance": entrance, "unit": unit}
	return {}


## Starts the shipment's carrier toward its source (ship.from). "" or the plain reason it cannot go.
static func start_carrier(w: SimWorld, ship: Dictionary) -> String:
	if not SimWorld.Network13.on(w):
		return "UNDERSTRIKE III is not on in this match."
	var cid := int(ship.get("carrier", -1))
	var found := _parked(w, cid, int(ship.get("owner", -1)))
	if found.is_empty():
		return "Choose a carrier."
	var unit: Dictionary = found.unit
	var entrance: Dictionary = found.entrance
	if carrier_busy(w, cid):
		return "This carrier is busy."
	if not passenger_of(unit).is_empty():
		return "This carrier already carries %s." % _unit_name(passenger_of(unit))
	var net := _net(w)
	var here := int(entrance.id)
	var id := w._new_id()
	var speed := float(_def(unit).get("speed", 2.0))
	var trip := {"id": id, "owner": int(unit.owner), "unit_id": cid, "from": here, "to": here, "route": [], "leg": 0, "portal": -1,
		"phase": "to_bay", "pos": 0, "dir": 1, "step": maxi(_rule("MIN_STEP"), int(round(speed * 1000.0)) / SimWorld.TICK_RATE),
		"wait_until": 0, "reserve": {}, "reason": "", "unit": {}, "kind": "carrier", "job": int(ship.get("id", -1)),
		"home": home_of(w, unit, here), "home_floor": int(Floor11.floor_of(entrance, unit).get("id", -1)), "leg13": "source", "lk": -1,
		"dest13": int(ship.get("to", -1))}
	net.trips[id] = trip
	var err := _carrier_go(w, trip, int(ship.get("from", -1)))
	if err != "":
		_release(w, trip)
		net.trips.erase(id)
		return err
	ship.trip = id
	w.emit("Network13TripStarted", {"building_id": here, "trip_id": id, "to": int(trip.to)})
	return ""


## Sends the parked carrier of `trip` from the bunker it stands in (trip.to) to `target`. Already there: an arrival next tick.
## "" or why it cannot go (nothing changed then).
static func _carrier_go(w: SimWorld, trip: Dictionary, target: int) -> String:
	var net := _net(w)
	var entrance: Dictionary = w.entities.get(int(trip.to), {})
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty():
		return "Choose a carrier."
	var here := int(entrance.id)
	if target == here:
		trip.stop = {"what": "arrive", "until": w.tick + 1}
		trip.phase = "to_bay"
		return ""
	if not net.bunkers.has(target) or int(w.entities.get(target, {}).get("owner", -1)) != int(trip.owner):
		return "There is no open link to %s." % (_name(w, target) if net.bunkers.has(target) else "the other bunker")
	var route := find_route(w, here, target)
	if route.is_empty():
		return "There is no open link to %s." % _name(w, target)
	var floor := Floor11.floor_of(entrance, unit)
	var portal_floor := int(net.portals[_end_at(w, net.links[int(route[0])], here)].floor_id)
	if int(floor.id) != portal_floor and _lane_count(w, entrance, portal_floor) >= _rule("LANE_LIMIT"):
		return "The portal floor is busy: wait for the vehicle ahead."
	var arrive_floor := int(net.portals[_last_portal(w, here, route)].floor_id)
	if _pick_bay(w.entities[target], arrive_floor, _bays(unit), _lift_ok(unit)).is_empty():
		return SimWorld.Network13.bay_refusal(w, target, arrive_floor, unit)
	trip.erase("stop")
	trip.merge({"from": here, "to": target, "route": route, "leg": 0, "portal": _end_at(w, net.links[int(route[0])], here),
		"phase": "to_portal", "pos": 0, "dir": 1, "home_floor": int(floor.id), "returned": false, "reason": ""}, true)
	_ensure_bay(w, trip, unit, here, route)
	Floor11._dequeue(entrance, int(unit.id))
	_start_or_queue(w, trip, entrance, unit)
	U._track(w, entrance)
	return ""


## _tick_to_bay: a carrier trip reached its bay. A player's send, or a trip turned back to another bunker: its goods go into this bunker
## (and a job failed). A job's leg: the stop for it.
static func _carrier_arrived(w: SimWorld, trip: Dictionary, entrance: Dictionary) -> void:
	var returned := bool(trip.get("returned", false))
	if returned or String(trip.get("leg13", "")) == "":
		_goods_home(w, trip, Floor11.find_unit(entrance, int(trip.unit_id)), entrance)
		if returned:
			_job_event(w, trip, "failed")
		_finish(w, trip, entrance, "returned" if returned else "arrived")
		return
	trip.stop = {"what": "arrive", "until": w.tick}
	_tick_stop(w, trip)


static func _tick_stop(w: SimWorld, trip: Dictionary) -> void:
	var entrance: Dictionary = w.entities.get(int(trip.to), {})
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty():
		trip.erase("stop")
		_unit_gone(w, trip, entrance)
		return
	if w.tick < int(trip.stop.until):
		return
	match String(trip.stop.what):
		"arrive":
			match String(trip.get("leg13", "")):
				"source":   # A53: nothing is loaded in the bay: it drives to the portal floor and loads there (_tick_to_portal)
					trip.load13 = true
					trip.erase("stop")
					_next_leg(w, trip, entrance, int(trip.get("dest13", _ship(w, trip).get("to", -1))), "dest")
				"dest":
					if bool(trip.get("unloaded13", false)) or goods_of(unit).is_empty():   # A53: already unloaded at the portal floor
						if not bool(trip.get("unloaded13", false)):
							_job_event(w, trip, "unloaded")   # B-152: the kneel's rise already fired it once
						trip.erase("unloaded13")
						if _net(w).trips.has(int(trip.id)):
							_next_leg(w, trip, entrance, int(trip.home), "home")
					else:
						_stop_for(w, trip, "arrived_dest", "unload")
				_:
					trip.stop = {"what": "home", "until": w.tick}
					_job_event(w, trip, "home")
					_finish(w, trip, entrance, "arrived")
		"load":
			_job_event(w, trip, "loaded")
			if _net(w).trips.has(int(trip.id)):
				_next_leg(w, trip, entrance, int(trip.get("dest13", _ship(w, trip).get("to", -1))), "dest")
		"unload":
			_job_event(w, trip, "unloaded")
			if _net(w).trips.has(int(trip.id)):
				_next_leg(w, trip, entrance, int(trip.home), "home")


## A53: does this carrier trip unload at the portal floor it just came out on? A freight job's destination, goods aboard, not turned back.
static func _unload_here(trip: Dictionary, unit: Dictionary, entrance: Dictionary) -> bool:
	if String(trip.get("kind", "")) != "carrier" or int(entrance.get("id", -1)) != int(trip.to) or goods_of(unit).is_empty():
		return false
	if bool(trip.get("returned", false)):   # B-157 (A56): a turned-back carrier puts its goods into the bunker it came back to, kneeling on the portal floor
		return true
	return int(trip.get("job", -1)) >= 0 and String(trip.get("leg13", "")) == "dest"


static func _goods_total(goods: Dictionary) -> int:
	var n := 0
	for key in _sorted(goods):
		n += int(goods[key])
	return n


## A53: the carrier kneels on the portal floor (stage kneel), the goods move between stock and deck in the same tick the work stage starts,
## the work lasts Freight13's ticks, then it rises (stage rise). `op` is "load" (at the first portal of the job's route) or "unload" (at the far
## portal, with the order to its bay kept in kneel.order until it has risen). Stock plus cargo is the same in every tick of it.
static func _start_kneel(w: SimWorld, trip: Dictionary, op: String, order := {}) -> void:
	trip.kneel = {"op": op, "stage": "kneel", "at": w.tick, "until": w.tick + KNEEL_TICKS, "moved": 0, "total": 0}
	if not order.is_empty():
		trip.kneel.order = order


## One tick of the kneel; true while it holds the trip. A vehicle that was re-ordered or is gone ends it and the usual checks run.
static func _tick_kneel(w: SimWorld, trip: Dictionary) -> bool:
	var k: Dictionary = trip.kneel
	var entrance := _portal_entrance(w, int(trip.portal))
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty():
		trip.erase("kneel")
		_unit_gone(w, trip, entrance)
		return true
	if unit.has("uorder"):
		trip.erase("kneel")
		return false
	if String(k.stage) == "work" and bool(trip.get("returned", false)) and String(k.op) == "unload":
		_turn_back_step(w, trip, unit, k)   # B-229: the crates come off a few at a time, stock and cargo move together
	if w.tick < int(k.until):
		return true
	var load := String(k.op) == "load"
	match String(k.stage):
		"kneel":
			if not load:
				k.moved = _goods_total(goods_of(unit))
			if not load and bool(trip.get("returned", false)):   # B-157: no delivery, the goods go home into this bunker's Storage
				var turn_ticks := _stop_ticks(w, trip, "unload") if int(k.moved) > 0 else 1   # counted while the goods are still aboard
				k.stage = "work"   # B-229: the goods stay aboard; _turn_back_step moves them into Storage over the work stage
				k.total = turn_ticks
				k.at = w.tick
				k.until = w.tick + turn_ticks
				return true
			_job_event(w, trip, "arrived_source" if load else "arrived_dest")
			if load:
				k.moved = _goods_total(goods_of(unit))
			var ticks := _stop_ticks(w, trip, String(k.op)) if int(k.moved) > 0 else 1
			k.stage = "work"
			k.total = ticks
			k.at = w.tick
			k.until = w.tick + ticks
		"work":
			k.stage = "rise"
			k.at = w.tick
			k.until = w.tick + KNEEL_TICKS
		_:
			trip.erase("kneel")
			if load:
				trip.erase("load13")
				_job_event(w, trip, "loaded")
			else:
				if not bool(trip.get("returned", false)):   # a turned-back carrier delivered nothing: _carrier_arrived fails the job
					trip.unloaded13 = true
					_job_event(w, trip, "unloaded")
				if k.has("order"):
					_drive_off(w, trip, entrance, unit, k.order)   # B-219
	return true


## B-229 (A53, A56): during the work stage of a turn-back the cargo falls to what the pallets show (portal_view `shown`) and the difference goes into
## this bunker's Storage in the same tick, so stock + cargo is whole every tick and the deck and the stock agree. The last work tick leaves 0 aboard.
static func _turn_back_step(w: SimWorld, trip: Dictionary, unit: Dictionary, k: Dictionary) -> void:
	var span := maxi(1, int(k.until) - int(k.at))
	var prog := clampi((w.tick - int(k.at)) * 1000 / span, 0, 1000)
	var goods := goods_of(unit).duplicate()
	var give := _goods_total(goods) - int(k.moved) * (1000 - prog) / 1000
	if give <= 0:
		return
	var home := _portal_entrance(w, int(trip.portal))
	var put := {}
	for key in _sorted(goods):
		var n := mini(give, int(goods[key]))
		if n <= 0:
			continue
		give -= n
		goods[key] = int(goods[key]) - n
		if int(goods[key]) <= 0:
			goods.erase(key)
		put[key] = n
	_set_cargo(w, trip, unit, goods, passenger_of(unit))
	if home.is_empty() or int(home.owner) != int(unit.owner):
		return
	for key in _sorted(put):
		SimWorld.Network13.Stock13.put(w, home, String(key), int(put[key]))


## B-154: is this carrier kneeling on a portal floor to load or unload (a move order is refused until it has risen)?
static func kneeling(w: SimWorld, unit_id: int) -> bool:
	return SimWorld.Network13.on(w) and (SimWorld.Network13.trip_of(w, unit_id) as Dictionary).has("kneel")


## A53: what the view draws of a carrier at its portal floor. {} when the trip is not kneeling. op: "load" / "unload"; stage: "kneel" / "work" /
## "rise"; progress: 0..1000 through the stage; cargo: goods on the deck now; capacity: the deck's goods limit; shown: goods the pallets show
## (ramps with the work stage); pallet_step: ceil(6 x shown / capacity) in 0..6 (the manifest `pallets` clip: 0 = empty bed).
static func portal_view(w: SimWorld, trip: Dictionary) -> Dictionary:
	if not trip.has("kneel"):
		return {}
	var k: Dictionary = trip.kneel
	var span := maxi(1, int(k.until) - int(k.at))
	var prog := clampi((w.tick - int(k.at)) * 1000 / span, 0, 1000)
	var load := String(k.op) == "load"
	var moved := int(k.moved)
	var shown := 0
	match String(k.stage):
		"kneel":
			shown = 0 if load else moved
		"work":
			shown = moved * prog / 1000 if load else moved * (1000 - prog) / 1000
		_:
			shown = moved if load else 0
	var cap := maxi(1, SimWorld.Network13.Freight13.load_max())
	var unit := carrier_unit(w, trip)
	return {"op": String(k.op), "stage": String(k.stage), "progress": prog, "cargo": _goods_total(goods_of(unit)), "capacity": cap,
		"shown": shown, "pallet_step": 0 if shown <= 0 else clampi((shown * 6 + cap - 1) / cap, 1, 6)}


## Stops for loading or unloading: the event first (Freight13 moves the goods and may set ship.ticks), then the wait.
static func _stop_for(w: SimWorld, trip: Dictionary, event: String, what: String) -> void:
	trip.stop = {"what": what, "until": w.tick}
	_job_event(w, trip, event)
	trip.stop.until = w.tick + _stop_ticks(w, trip, what)


## Ticks a stop lasts: the shipment's own `ticks` when Freight13 set them, else picking (D6): pallets x load_ticks_pallet.
static func _stop_ticks(w: SimWorld, trip: Dictionary, what: String) -> int:
	var ship := _ship(w, trip)
	if int(ship.get("ticks", 0)) > 0:
		return int(ship.ticks)
	var unit := carrier_unit(w, trip)
	var c: Dictionary = _def(unit).get("carrier13", {})
	var goods: Dictionary = goods_of(unit) if what == "unload" or not ship.has("want") else ship.want
	var n := 0
	for key in _sorted(goods):
		n += int(goods[key])
	var pallet := maxi(1, int(c.get("pallet", 25)))
	return maxi(1, ((n + pallet - 1) / pallet) * int(c.get("load_ticks_pallet", 20)))


## The next leg of a job from where the carrier stands. No way: on the home leg it stays (the job is done); else the goods go into
## this bunker and the job failed, with the reason.
static func _next_leg(w: SimWorld, trip: Dictionary, entrance: Dictionary, target: int, leg: String) -> void:
	trip.leg13 = leg
	var err := "There is no open link to the other bunker." if target < 0 else _carrier_go(w, trip, target)
	if err == "":
		if String(trip.phase) == "to_portal":
			w.emit("Network13TripStarted", {"building_id": int(entrance.id), "trip_id": int(trip.id), "to": target})
		return
	trip.erase("stop")
	trip.reason = err
	if leg == "home":
		trip.stop = {"what": "home", "until": w.tick}
		_job_event(w, trip, "home")
		_finish(w, trip, entrance, "arrived")
		return
	_goods_home(w, trip, Floor11.find_unit(entrance, int(trip.unit_id)), entrance)
	_job_event(w, trip, "failed")
	_finish(w, trip, entrance, "cancelled")
