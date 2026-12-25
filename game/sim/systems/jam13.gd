extends RefCounted
## G13 s2-dbg52 (orch s2.jam_rule): the one guarantee that on a floor nobody who wants to move waits for ever, whatever holds it. The rules of the hall,
## the lane and the lift (Trips13) decide who goes first and end most waits themselves; this looks only at progress. A vehicle that wants to move (a trip,
## an order of any kind, a rider the lift cannot set down, one waiting for a bay there is) and stood too long is served: its bunker lets it go first, every
## hull on its way that may be moved steps aside, one after another, and it drives. The player's Hold, a borer at work and a carrier loading are never
## moved: where only they shut the way the wait is theirs and its line names them.
## State (saved, optional, gone when nobody stands): net.jam13 = {c: {unit id: [the tick it was first seen standing, what it did]}, s: {bunker id: the
## service there}}. Every loop in ascending id order; nothing here is random, and with nobody stuck no way is searched.
## Calls back into G13 through SimWorld.Network13 (no cyclic preload).

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")

const KEY := "jam13"
const LOOK := 10          # ticks between two looks
const STAND := 600        # one that stood this long is served, whatever the others do (a shorter wait is an ordinary one: a player may still clear it) ...
const SOONER := 100       # ... this much sooner for each one more than two that stand in its bunker, for they are served one after the other ...
const STAND_MIN := 300    # ... but never before this (the rule allows 900 for the last of them)
const RETRY := 40         # ticks a served one, or one stepping aside, may stand before the way is looked at again
const MOVES := 16         # steps aside in one service
const GOES := 2           # times one is let go without leaving its place
const AGAIN := 300        # B-351: ticks after which one nobody could be moved for is looked at again, though no hull stands elsewhere
const DEPTH := 3          # one that must step aside is shut in by another, and that one by a third
const GO := "go13"        # trip key: it is served: the rules of the hall do not hold it, and it minds every hull at every step (saved)
const THEN := "then13"    # order key of one that stepped aside: its own order ({}: none), given back after the service (saved)
const STAY := "stay13"    # order key: it has stepped aside and stands there until then (saved)
const BY := "jam13"       # order key: the unit it steps aside for (saved)
const AIM := "aim13"      # order key: where it goes, a spot this service chose (not a player's)
const WAIT_FULL := "Waiting: no free bay on B%d: a parked %s stands there."
const WAIT_FULL_MARK := "Waiting: no free bay on B"
const WAIT_LOST := "Waiting: B%d is out of action until it is secured and repaired."   # B-354
const WAIT_LOST_TAIL := " is out of action until it is secured and repaired."


static func _net(w: SimWorld) -> Dictionary:
	return w.sys_state["network13"]


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## Network13.tick, after every trip has had its turn.
static func tick(w: SimWorld) -> void:
	var net := _net(w)
	var jam: Dictionary = net.get(KEY, {"c": {}, "s": {}})
	if w.tick % LOOK != 0 and not (jam.s as Dictionary).values().any(func(s): return s.has("more")):
		return
	var by_unit := {}
	for id in _sorted(net.trips):
		by_unit[int(net.trips[id].unit_id)] = net.trips[id]
	var seen := {}
	var links := Trips13._lks(w)
	for id in _sorted(net.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.has("understrike_floors"):
			_bunker(w, jam, int(id), entrance, by_unit, seen)
	Trips13._relink_all(w, links)   # link.load after the trips this moved
	for id in jam.c.keys():
		if not seen.has(id):
			jam.c.erase(id)
	for id in _sorted(jam.s):
		if not w.entities.has(id):
			jam.s.erase(id)
	if jam.c.is_empty() and jam.s.is_empty():
		net.erase(KEY)
	else:
		net[KEY] = jam


## The vehicle bunker `id` serves now, {} when none, or when it is that of `trip` itself. Pure.
static func served(w: SimWorld, id: int, trip: Dictionary) -> Dictionary:
	var s: Dictionary = _net(w).get(KEY, {}).get("s", {}).get(id, {})
	if s.is_empty() or int(s.v) == int(trip.get("unit_id", -1)):
		return {}
	var t: Dictionary = SimWorld.Network13.trip_of(w, int(s.v))
	return t.unit if not (t.get("unit", {}) as Dictionary).is_empty() else Floor11.find_unit(w.entities.get(id, {}), int(s.v))


# ---------------------------------------------------------------- who stands
## Everyone of the bunker who wants to move, in ascending unit id order: [{v, trip, floor}]; those in a link at one of its eyes too (floor: the portal's).
static func _wanting(w: SimWorld, id: int, entrance: Dictionary, by_unit: Dictionary) -> Array:
	var out: Array = []
	var net := _net(w)
	for floor in entrance.understrike_floors:
		for v in floor.get("vehicles", []):
			var trip: Dictionary = by_unit.get(int(v.id), {})
			var order: Dictionary = v.get("uorder", {})
			if not v.has("ufp") or v.has("understrike_march") or (Trips13.on_hold(v) and not Floor11.in_cabin(entrance, int(v.id))) or order.has(STAY) or order.has(BY):
				continue
			if not trip.is_empty() or String(order.get("type", "")) in Trips13.MOVING_ORDERS or v.has(Trips13.PARK_WHY) or v.has(Trips13.CABIN_WHY) \
					or Trips13.on_hold(v):   # B-354: one told to hold while it rides is still set down: the cabin is the others' too
				out.append({"v": v, "trip": trip, "floor": floor})
	for tid in _sorted(net.trips):
		var trip: Dictionary = net.trips[tid]
		if String(trip.phase) == "at_portal" and not (trip.unit as Dictionary).is_empty() and int(net.portals.get(int(trip.portal), {}).get("bunker", -1)) == id:
			out.append({"v": trip.unit, "trip": trip, "floor": Trips13._portal_floor(w, int(trip.portal))})
	out.sort_custom(func(a, b): return int(a.v.id) < int(b.v.id))
	return out


## True when the vehicle of `e` does not get on now: it stands (a drive the step check stopped, a blocked one and one queued for the lift too).
static func _stands(w: SimWorld, entrance: Dictionary, e: Dictionary) -> bool:
	var trip: Dictionary = e.trip
	if trip.has("kneel") or trip.has("stop") or trip.has("pend"):
		return false
	if String(trip.get("phase", "")) == "at_portal":
		return true
	if String(trip.get("stage", "")) == "turn" and w.tick < int(trip.get("turn_until", 0)):
		return false
	if Floor11.in_cabin(entrance, int(e.v.id)):
		return int(entrance.understrike_transfer.get("ticks", 1)) == 0
	return not Trips13._moving(e.v)


static func _bunker(w: SimWorld, jam: Dictionary, id: int, entrance: Dictionary, by_unit: Dictionary, seen: Dictionary) -> void:
	var all := _wanting(w, id, entrance, by_unit)
	var standing := 0
	for e in all:
		var uid := int(e.v.id)
		_say_full(w, entrance, e)
		if not _stands(w, entrance, e):
			continue
		seen[uid] = true
		standing += 1
		var now := [String(e.trip.get("phase", "")), int(e.floor.id), e.v.get("ufp"), Floor11.in_cabin(entrance, uid)]
		if (jam.c.get(uid, []) as Array).slice(1, 5) != now:
			jam.c[uid] = [w.tick] + now
	if jam.s.has(id):
		if _serve(w, jam, id, entrance, all):
			return
		_done(w, jam, id, entrance)
	if all.is_empty():
		return
	var after := clampi(STAND - SOONER * (standing - 2), STAND_MIN, STAND)
	var due: Array = all.filter(func(e): return w.tick - int(jam.c.get(int(e.v.id), [w.tick])[0]) >= after)
	if due.is_empty():
		return
	due.sort_custom(func(a, b):   # s2-dbg53: the one that stood longest goes first (one service at a time: the last of four waited 980 ticks); then the trip sent first, orders after the trips
		var x := [int(jam.c[int(a.v.id)][0]), _rank(a)]
		var y := [int(jam.c[int(b.v.id)][0]), _rank(b)]
		return x < y)
	var sig := _layout(w, entrance)
	for e in due:
		var uid := int(e.v.id)
		if (jam.c[uid] as Array).size() > 6 and int(jam.c[uid][5]) == sig and w.tick - int(jam.c[uid][6]) < AGAIN:
			continue   # nobody could be moved for it, and nothing has moved since
		jam.s[id] = {"v": uid, "at": w.tick, "n": 0, "go": 0, "f": _stage(entrance, e)}
		var got := _step(w, jam, id, entrance, e)
		if got != "":
			return
		jam.s.erase(id)
		jam.c[uid] = (jam.c[uid] as Array).slice(0, 5) + [sig, w.tick]
	if due.all(func(e): return w.tick - int(jam.c[int(e.v.id)][0]) >= STAND):
		_give_up(w, entrance, due)


static func _rank(e: Dictionary) -> int:
	return int(e.trip.id) if not (e.trip as Dictionary).is_empty() else (1 << 40) + int(e.v.id)


## Where every hull of the bunker stands, as one number (never 0).
static func _layout(w: SimWorld, entrance: Dictionary) -> int:
	var sig: Array = []
	for floor in entrance.understrike_floors:
		sig.append([int(floor.id), Floor11.locked(floor)])
		for v in floor.get("vehicles", []):
			sig.append([int(v.id), v.get("ufp"), v.get("ufacing"), Trips13.on_hold(v), Trips13._moving(v)])
	return maxi(1, sig.hash())


# ---------------------------------------------------------------- one service
## One look at the service of bunker `id`: false when it is over.
static func _serve(w: SimWorld, jam: Dictionary, id: int, entrance: Dictionary, all: Array) -> bool:
	var s: Dictionary = jam.s[id]
	var found: Array = all.filter(func(e): return int(e.v.id) == int(s.v))
	if found.is_empty():   # through: it is in its link, in its bay, or the player has it
		return false
	for floor in entrance.understrike_floors:   # one steps aside now
		for v in floor.get("vehicles", []):
			var order: Dictionary = v.get("uorder", {})
			if order.has(BY) and not order.has(STAY):
				if Trips13._moving(v):
					s.at = w.tick
					return true
				if w.tick - int(s.at) < RETRY:
					return true
				_give_back(v)   # it stands before another hull: it is asked again, or another is
	if int(s.f) != _stage(entrance, found[0]):   # it is off that floor (or out of the cabin): the hall is the others' again
		return false
	if not jam.c.has(int(s.v)):   # it drives
		s.at = w.tick
		s.go = 0
		return true
	if not s.has("more") and w.tick - maxi(int(s.at), int(jam.c[int(s.v)][0])) < RETRY:
		return true
	if int(s.n) < MOVES and _step(w, jam, id, entrance, found[0]) != "":
		return true
	jam.c[int(s.v)] = (jam.c[int(s.v)] as Array).slice(0, 5) + [_layout(w, entrance), w.tick]   # not now: another is looked at until something has moved
	return false


## Where the vehicle of `e` is, as one number: its floor, -1 in the lift cabin.
static func _stage(entrance: Dictionary, e: Dictionary) -> int:
	return -1 if Floor11.in_cabin(entrance, int(e.v.id)) else int(e.floor.id)


## What the service does now for `e`: "go" (its way is clear: it drives), "ask" (one steps aside), "wait" (WAYS ways were searched: it goes on in the next
## tick), "" (nothing can be done).
static func _step(w: SimWorld, jam: Dictionary, id: int, entrance: Dictionary, e: Dictionary) -> String:
	var s: Dictionary = jam.s[id]
	var need := _need(w, entrance, e)
	if need.is_empty():
		return ""
	s.at = w.tick
	if not s.has("more"):
		s.n = int(s.n) + 1
	s.erase("more")
	s.asked = 0
	var stand := Trips13._still(need.floor, {"id": -1}, w).map(func(v): return [int(v.id), v.ufp, v.get("ufacing"), _fixed(w, entrance, v)]).hash()
	if int(s.get("stand", 0)) != stand:   # another floor, or a hull there stands elsewhere now: what was found no longer holds
		s.stand = stand
		s.ways = {}
	if need.has("spots"):
		return "ask" if _clear_a_spot(w, entrance, need, e, s) else _searched(s)
	var way := _way(w, need, need.floor)
	if not way.is_empty():
		if int(s.go) > 0:   # s2-dbg53: it was let go and stands: a hull its way touches no deeper than it does now (it cannot turn at its staging point)
			if _clear_the_way(w, entrance, need, e, s):
				return "ask"
			if s.has("more"):
				return "wait"
		s.go = int(s.go) + 1
		if int(s.go) > GOES:
			return ""   # its way is clear and it does not leave: what holds it is no hull here (one before it at its eye): that one is served
		return "go" if _go(w, entrance, e, need, way) else ""
	return "ask" if _clear_the_way(w, entrance, need, e, s) else _searched(s)


## s2-dbg53: nobody was found to step aside: "wait" when that is only because this tick's ways are used up.
static func _searched(s: Dictionary) -> String:
	return "wait" if s.has("more") else ""


## s2-dbg53: the way `find` gives, kept with the service under `key` while the hulls there stand as they do (s.ways, saved); [] too when this tick's searches
## are used up (s.more: the same look is made again in the next tick, and gets one way further).
static func _asked(s: Dictionary, key: String, find: Callable) -> Array:
	if not s.ways.has(key):
		if int(s.asked) >= WAYS or s.has("more"):
			s.more = true
			return []
		s.asked = int(s.asked) + 1
		s.ways[key] = find.call()
	return (s.ways[key] as Array).duplicate()


## The service is over: those who stepped aside get their own orders back.
static func _done(w: SimWorld, jam: Dictionary, id: int, entrance: Dictionary) -> void:
	var trip: Dictionary = SimWorld.Network13.trip_of(w, int(jam.s[id].v))
	trip.erase(GO)
	jam.s.erase(id)
	for floor in entrance.understrike_floors:
		for v in floor.get("vehicles", []):
			if (v.get("uorder", {}) as Dictionary).has(BY):
				_give_back(v)
	U._track(w, entrance)


static func _give_back(v: Dictionary) -> void:
	var order: Dictionary = v.uorder
	if not order.has(THEN):   # it had none: it stays where it stands (or drives on to its spot)
		order.erase(BY)
		if order.has(STAY) or not Trips13._moving(v):
			v.erase("uorder")
		return
	var own: Dictionary = order[THEN]
	v.erase(Trips13.PARK_WHY)
	if own.is_empty():
		v.erase("uorder")
	else:
		v.uorder = own


# ---------------------------------------------------------------- the way
## What the vehicle of `e` has to drive next: {floor, unit (as it stands there), from, legs: [the points it drives to], pid: a portal of that floor or -1},
## or {floor, unit, spots: [...]} for a rider of the lift that needs one of them clear; {} when no hull holds it (no power, the enemy, a full link ...).
static func _need(w: SimWorld, entrance: Dictionary, e: Dictionary) -> Dictionary:
	var v: Dictionary = e.v
	var trip: Dictionary = e.trip
	var floor: Dictionary = e.floor
	var order: Dictionary = v.get("uorder", {})
	var net := _net(w)
	if Floor11.in_cabin(entrance, int(v.id)):
		var dest := U._floor(entrance, int(entrance.understrike_transfer.to))
		if dest.is_empty() or not U.sector_operational(dest):
			return {}
		var here := int(order.get("floor_id", dest.id)) == int(dest.id)
		if not here and not bool(entrance.understrike_transfer.get("reserve", false)) \
				and (Trips13.rides_on(w, entrance, int(v.id), int(dest.id)) or not Trips13.takes_along(w, entrance, [int(v.id)], int(dest.id)).is_empty()):
			return {}   # B-354: the cabin takes it there, once nobody aboard waits for this landing; any other is set down here first
		var spots: Array = []
		for j in Trips13.LANDING_SPOTS:
			spots.append(Floor11._landing({"id": int(v.id) + j}, "lift", dest))
		return {"floor": dest, "unit": v, "spots": spots, "goal": order.get("target") if here else null}
	if Floor11.waiting_for_lift(entrance, int(v.id)) or Floor11.locked(floor):
		return {}
	var out := {"floor": floor, "unit": v, "from": v.get("ufp"), "legs": [], "pid": _a_portal(w, floor)}
	match String(trip.get("phase", "")):
		"at_portal":
			return _need_out(w, entrance, e, out)
		"to_portal":
			var pid := int(trip.portal)
			var pfloor := Trips13._portal_floor(w, pid)
			if pfloor.is_empty() or not U.sector_operational(pfloor) or pfloor.has("raid"):
				return {}
			if int(pfloor.id) != int(floor.id):   # it leaves its bay only when the hall it rides to lets it through too (a Hold there keeps it where it is)
				var there := v.duplicate()
				there.ufp = Floor11.lift_at(pfloor)
				there.ufacing = 0.0
				there.erase("uorder")
				var hall := {"floor": pfloor, "unit": there, "from": there.ufp, "pid": pid, "legs": [Trips13.approach_point(w, pid, there), SimWorld.Network13.Links13.eye(w, pid)]}
				if _way(w, hall, pfloor).is_empty():
					return hall
				out.legs = [Floor11.lift_at(floor)]
				return out
			var eye: Vector2 = SimWorld.Network13.Links13.eye(w, pid)
			var near := (v.ufp as Vector2).distance_to(eye) <= Trips13.EYE_REACH
			if near and (order.is_empty() or (v.ufp as Vector2).distance_to(eye) < 0.05):   # it waits for the mouth or the link; B-349: under an order it still drives its last tiles
				return {}
			out.pid = pid
			var stop := Trips13.approach_point(w, pid, v)
			out.legs = [eye] if near or String(trip.get("stage", "")) == "final" or (v.ufp as Vector2).distance_to(stop) < 0.05 else [stop, eye]
			return out
		"to_bay":
			if order.is_empty():
				order = trip.get("exit13", {})
			out.pid = int(trip.portal)
	if order.is_empty() and v.has(Trips13.PARK_WHY):   # it waits for a bay: is there one, with a hull across it?
		var bay: Vector2 = SimWorld.FullFloor13.claim_spot(entrance, floor, v)
		if bay == Vector2.INF or bay.distance_to(v.ufp) < 0.01:
			return {}
		out.legs = [bay]
		return out
	if not order.get("target") is Vector2:
		return {}
	if int(order.get("floor_id", floor.id)) != int(floor.id):
		out.legs = [Floor11.lift_at(floor)]
	else:   # B-350: a spot in a closed cell (the stairs, a wall): it drives to where the floor's own way there ends
		var own := Trips13.floor_way(floor, v, v.ufp, order.target)
		out.legs = [order.target if own.is_empty() else own.back()]
	return out


## The part of _need for one in its link at an eye: out along the lane to its bay, the lift, or the portal it goes on from.
static func _need_out(w: SimWorld, entrance: Dictionary, e: Dictionary, out: Dictionary) -> Dictionary:
	var trip: Dictionary = e.trip
	var pid := int(trip.portal)
	var plan := Trips13._settle_plan(w, trip, pid, bool(trip.get("arriving", false)))
	if String(plan.kind) == "nobay" or String(plan.kind) == "arrive_nobay":
		return {}
	if not String(plan.kind) in ["wait", "wait_here", "wait_across", "arrive", "across", "bay"]:
		return {}
	var ghost: Dictionary = (trip.unit as Dictionary).duplicate()
	ghost.ufp = SimWorld.Network13.Links13.eye(w, pid)
	ghost.ufacing = Trips13.exit_angle(w, pid)
	ghost.erase("uorder")
	out.unit = ghost
	out.from = ghost.ufp
	out.pid = pid
	var floor: Dictionary = out.floor
	var here := bool(plan.get("arriving", false)) or int(entrance.id) == int(trip.to)
	if not here:
		var route := Trips13.find_route(w, int(entrance.id), int(trip.to))
		if not route.is_empty() and Trips13._bay_possible(w, trip, trip.unit, int(entrance.id), route):
			var next := Trips13._end_at(w, _net(w).links[int(route[0])], int(entrance.id))
			if next == pid:
				return {}
			var far := int(_net(w).portals[next].floor_id) != int(floor.id)
			out.legs = [Floor11.lift_at(floor)] if far else [Trips13.approach_point(w, next, ghost), SimWorld.Network13.Links13.eye(w, next)]
			return out
	var r: Dictionary = trip.get("reserve", {})
	var bay_floor := int(r.floor_id) if Trips13._hold_ok(trip, entrance, floor) else \
		int(Trips13._pick_bay(entrance, int(floor.id), Trips13._bays(ghost), Trips13._lift_ok(ghost), int(trip.id), ghost, Trips13._home_pref(trip)).get("id", -1))
	if bay_floor < 0:
		return {}
	if bay_floor != int(floor.id):
		out.legs = [Floor11.lift_at(floor)]
		return out
	var room := floor.duplicate()
	room.vehicles = (floor.get("vehicles", []) as Array) + [ghost]
	var spot := Trips13._bay_here(w, entrance, room, ghost)
	if spot == Vector2.INF:
		spot = SimWorld.FullFloor13.claim_spot(entrance, floor, ghost, int(trip.id))
	if spot == Vector2.INF:
		spot = Trips13._bay_target(trip, entrance, floor)
	out.legs = [spot]
	return out


static func _a_portal(w: SimWorld, floor: Dictionary) -> int:
	for pid in _sorted(_net(w).portals):
		if int(_net(w).portals[pid].floor_id) == int(floor.id):
			return int(pid)
	return -1


## The way of `need` on `floor` (its floor, or that floor with fewer hulls on it): [from, points ...] clear of every hull standing there, [] when there is none.
static func _way(w: SimWorld, need: Dictionary, floor: Dictionary) -> Array:
	var unit: Dictionary = need.unit
	var pts: Array = [need.from]
	for to in need.legs:
		var from: Vector2 = pts.back()
		if pts.size() > 1:   # from the staging point it turns on the spot and drives straight in
			if Trips13._hull_room([from, to], Trips13._still(floor, unit, w), unit) < 0.0:
				return []
			pts.append(to)
			continue
		var leg := _drive(w, floor, unit, from, to, int(need.pid))
		if leg.is_empty():
			return []
		pts.append_array(leg)
	return pts


## The points `unit` drives from `from` to `to` clear of the hulls standing on `floor`, [] when there is no such way.
static func _drive(w: SimWorld, floor: Dictionary, unit: Dictionary, from: Vector2, to: Vector2, pid: int) -> Array:
	var plain := Trips13.floor_way(floor, unit, from, to)
	if plain.is_empty():
		return [] if from.distance_to(to) > 0.01 else [to]
	if to == Floor11.lift_at(floor):
		to = plain.back()   # s2-dbg53: where the floor's way to the lift ends (beside a landing whose cell is shut): there it queues
	if (plain.back() as Vector2).distance_to(to) > 1.0:
		return []
	var way := Trips13._hull_way(w, floor, unit, from, to, pid)
	if bool(way.blocked):
		return []
	return way.path if not (way.path as Array).is_empty() else plain


# ---------------------------------------------------------------- stepping aside
## True for a hull nobody but the player, or its own work, may move.
static func _fixed(w: SimWorld, entrance: Dictionary, v: Dictionary) -> bool:
	if Trips13.on_hold(v) or v.has("understrike_march") or Floor11.in_cabin(entrance, int(v.id)):
		return true
	var trip: Dictionary = SimWorld.Network13.trip_of(w, int(v.id))
	if trip.has("kneel") or trip.has("stop") or trip.has("pend"):
		return true
	return trip.is_empty() and SimWorld.Network13.busy(w, int(v.id))


## The hulls that stand on the way of `need`, found past those that cannot be moved, in the order they are asked; each asked until one can step aside.
static func _clear_the_way(w: SimWorld, entrance: Dictionary, need: Dictionary, e: Dictionary, s: Dictionary) -> bool:
	var floor: Dictionary = need.floor
	var hulls: Array = Trips13._hulls(floor, need.unit, w)
	var fixed: Array = hulls.filter(func(v): return _fixed(w, entrance, v))
	var room := floor.duplicate()
	room.vehicles = fixed
	var way := _way(w, need, room)
	if way.is_empty():
		return false
	return _ask(w, entrance, floor, e, _on(way, need.unit, hulls, fixed), [[way, need.unit]], DEPTH, s)


## A rider needs one of `need.spots` clear: the one the fewest hulls cover, none of them fixed.
static func _clear_a_spot(w: SimWorld, entrance: Dictionary, need: Dictionary, e: Dictionary, s: Dictionary) -> bool:
	var hulls: Array = Trips13._hulls(need.floor, need.unit, w)
	var fixed: Array = hulls.filter(func(v): return _fixed(w, entrance, v))
	var tries: Array = []
	for p in need.spots:
		if fixed.is_empty() or Trips13._hull_room([p], fixed, need.unit) >= 0.0:
			var on := _on([p], need.unit, hulls, fixed)
			tries.append([on.size(), tries.size(), on, p])
	tries.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for on_way in ([true, false] if need.goal is Vector2 else [false]):   # nobody steps onto the way it drives from there, when there is another spot
		for t in tries:
			var on: Array = [t[3]] + (Trips13.floor_way(need.floor, need.unit, t[3], need.goal) if on_way else [])
			if s.has("more"):
				return false
			if not (t[2] as Array).is_empty() and _ask(w, entrance, need.floor, e, t[2], [[on, need.unit]], DEPTH, s):
				return true
	return false


## The hulls of `hulls`, not `fixed`, that `unit` driving `way` would touch (more than where it starts), in the order they step aside: idle ones first, then
## those with an order, then those on a trip, the one sent last first.
static func _on(way: Array, unit: Dictionary, hulls: Array, fixed: Array) -> Array:
	var out: Array = hulls.filter(func(v): return not fixed.any(func(f): return is_same(f, v)) and Trips13._hull_room(way, [v], unit) < 0.0)
	return out


static func _class(w: SimWorld, v: Dictionary) -> Array:
	var trip: Dictionary = SimWorld.Network13.trip_of(w, int(v.id))
	if not trip.is_empty():
		return [2, -int(trip.id)]
	return [0 if (v.get("uorder", {}) as Dictionary).is_empty() else 1, int(v.id)]


## Asks `movers` in turn to step off the ways of `keep` ([[way, unit]...]) for the vehicle of `e`; one that is shut in has the one in its way asked first.
## s2-dbg53: that one to a spot off all those ways, or when there is none off the way of the one it shuts in only: it is asked again after that.
static func _ask(w: SimWorld, entrance: Dictionary, floor: Dictionary, e: Dictionary, movers: Array, keep: Array, depth: int, s: Dictionary) -> bool:
	var order: Array = movers.duplicate()
	order.sort_custom(func(a, b):
		var x := _class(w, a)
		var y := _class(w, b)
		return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	for v in order:
		var shut: Array = []
		var spot := _spot_off(w, entrance, floor, v, keep, shut, s)
		if not spot.is_empty():
			_aside(w, entrance, floor, v, spot, e)
			return true
		if s.has("more"):
			return false
		if depth <= 1:
			continue
		for t in shut:   # a spot it would have, with other hulls on its way there
			var hulls: Array = Trips13._hulls(floor, v, w)
			var fixed: Array = hulls.filter(func(u): return _fixed(w, entrance, u))
			var room := floor.duplicate()
			room.vehicles = fixed
			var way := _asked(s, "past %d %s" % [int(v.id), str(t)], func(): return _drive(w, room, v, v.ufp, t, _a_portal(w, floor)))
			if s.has("more"):
				return false
			if way.is_empty():
				continue
			way = [v.ufp] + way
			var others := _on(way, v, hulls, fixed)
			if others.is_empty():
				continue
			var ways: Array = keep.filter(func(k): return others.all(func(u): return int(u.id) != int(k[1].id)))
			if _ask(w, entrance, floor, e, others, ways + [[way, v]], depth - 1, s) or (not ways.is_empty() and _ask(w, entrance, floor, e, others, [[way, v]], 1, s)):
				return true
			if s.has("more"):
				return false
	return false


const SPOTS := 24      # clear spots looked at for one
const SHUT_IN := 3     # of those it cannot reach, how many are tried by moving others
const WAYS := 2        # s2-dbg53: ways searched in one tick for those who step aside; the search goes on in the next (_asked)


## Where `v` stands clear of every hull and off the ways of `keep`, and can drive to now: {at, path} ({}: none; `shut`: spots it cannot reach now).
static func _spot_off(w: SimWorld, entrance: Dictionary, floor: Dictionary, v: Dictionary, keep: Array, shut: Array, s: Dictionary) -> Dictionary:
	var tries: Array = [Trips13._park_try(entrance, floor, v, w)]
	if Trips13._two_bay(floor, v):
		tries.append(Trips13._two_bay_spot())
	else:
		tries.append_array(Floor11.bay_points(floor))
	tries.append_array(Trips13._aside(floor, v, 2 * Trips13.ASIDE_REACH, Vector2.ZERO, SPOTS))
	tries.append_array(_straight(floor, v))
	var hall: Array = tries.filter(func(p): return minf(p.x, p.y) >= Trips13.LANE_ZONE)   # B-351: a portal's chamber last: who stands there is sent home for the next arrival, onto the way again
	tries = hall + tries.filter(func(p): return minf(p.x, p.y) < Trips13.LANE_ZONE)
	var pid := _a_portal(w, floor)
	for spot in tries:
		if spot == Vector2.INF or (spot as Vector2).distance_to(v.ufp) < 0.3 or Floor11.find_path(floor, v.ufp, spot, true).is_empty() \
				or not Trips13._spot_clear(floor, v, spot, w):
			continue
		var ghost := v.duplicate()
		ghost.ufp = spot
		ghost.ufacing = Trips13._stop_facing(floor, v, spot)
		if not keep.all(func(k): return Trips13._hull_room(k[0], [ghost], k[1]) >= 0.0) or Trips13._hull_room([Floor11.lift_at(floor)], [ghost], keep[0][1]) < 0.0:
			continue
		var path := _asked(s, "to %d %s" % [int(v.id), str(spot)], func(): return _drive(w, floor, v, v.ufp, spot, pid))
		if s.has("more"):
			return {}
		if path.is_empty():
			if shut.size() < SHUT_IN:
				shut.append(spot)
			continue
		ghost.ufacing = ((path.back() as Vector2) - (path[path.size() - 2] if path.size() > 1 else v.ufp)).angle()   # as the way given ends
		if not keep.all(func(k): return Trips13._hull_room(k[0], [ghost], k[1]) >= 0.0) or not Trips13._spot_clear(floor, v, spot, w, ghost.ufacing):
			continue
		return {"at": spot, "path": path}
	return {}


const STRAIGHT := 4   # tiles straight on or back in _straight

## B-351: spots straight ahead of `v` and straight behind it: two side by side with no room to turn away from each other leave each other that way.
static func _straight(floor: Dictionary, v: Dictionary) -> Array:
	var g := Floor11._grid(floor)
	var nose := Vector2.from_angle(float(v.get("ufacing", Trips13.PARKED_FACING)))
	var out: Array = []
	for d in range(1, STRAIGHT + 1):
		for p in [v.ufp + nose * d, v.ufp - nose * d]:
			if Floor11._enter(g, Vector2i(floori(p.x), floori(p.y)), true):
				out.append(p)
	return out


## `v` steps aside to `spot` for the vehicle of `e`. A departure waits there in the queue; any other keeps its order and gets it back after the service.
static func _aside(w: SimWorld, entrance: Dictionary, floor: Dictionary, v: Dictionary, spot: Dictionary, e: Dictionary) -> void:
	var trip: Dictionary = SimWorld.Network13.trip_of(w, int(v.id))
	var why := Trips13.WAIT_WAY_HALL % Trips13._unit_name(e.v)
	var extra := {Trips13.WAY_KEY: true, BY: int(e.v.id), "wait13": why}
	if String(trip.get("phase", "")) == "to_portal":
		for k in ["stage", "turn_until", "route_retry", "replan_at", "lift13", "hull13", "wdrive", Trips13.YIELD, Trips13.ASIDE_SIG]:
			trip.erase(k)
		trip.queued = true
		extra.net13_way = int(trip.id)
		Trips13._say(w, trip, why)
	elif not trip.is_empty() or not (v.get("uorder", {}) as Dictionary).is_empty():
		var own: Dictionary = (v.get("uorder", {}) as Dictionary).duplicate(true)
		for k in ["stood13", "wait13", Trips13.BLOCK_WAS]:
			own.erase(k)
		if not own.is_empty():
			own.path = []
			own.phase = "plan"
		extra[THEN] = own
		if not trip.is_empty():
			Trips13._say(w, trip, why)
	Floor11._dequeue(entrance, int(v.id))
	Trips13._park_order(int(floor.id), v, spot.at, extra)
	v.uorder.path = (spot.path as Array).duplicate()
	v.uorder.phase = "final"
	if ((spot.path as Array)[0] - v.ufp as Vector2).normalized().dot(Vector2.from_angle(float(v.get("ufacing", 0.0)))) < -0.999:
		v.uorder.back13 = true   # straight back: it does not turn round for that
	U._track(w, entrance)


# ---------------------------------------------------------------- going
## The vehicle of `e` sets off along `way`, clear of every standing hull. False when it cannot.
static func _go(w: SimWorld, entrance: Dictionary, e: Dictionary, need: Dictionary, way: Array) -> bool:
	var v: Dictionary = e.v
	var trip: Dictionary = e.trip
	if not trip.is_empty():
		trip[GO] = true
	match String(trip.get("phase", "")):
		"at_portal":
			Trips13._settle(w, trip)
			return true
		"to_portal":
			for k in ["queued", "route_retry", "replan_at", "lift13", "hull13", "wdrive", Trips13.YIELD, Trips13.ASIDE_SIG]:
				trip.erase(k)
			Trips13._clear_wait(w, trip)
			v.erase("uorder")
			Trips13._order_to_eye(w, trip, v)
			return true
	var order: Dictionary = v.get("uorder", {})
	if order.is_empty():
		order = trip.get("exit13", {})
	if order.is_empty():
		v.erase(Trips13.PARK_WHY)
		Trips13._park_order(int(need.floor.id), v, way.back())
		order = v.uorder
	trip.erase("exit13")
	trip.erase("route_retry")
	order.erase("stood13")
	order.path = way.slice(1)
	order.phase = "final"
	if int(order.get("floor_id", need.floor.id)) != int(need.floor.id):
		order.phase = "exit"
		order.route = "lift"
		order.exit_pos = Floor11.lift_at(need.floor)
	v.uorder = order
	return true


# ---------------------------------------------------------------- when nobody can be moved
## None of `due` has a way, and nobody who may be moved has a spot to step to: the one sent last turns back into its link or ends its trip, and says who is in
## its way. Where only a hull that must stay (Hold, at work) is in the way, the wait is the player's and lasts.
static func _give_up(w: SimWorld, entrance: Dictionary, due: Array) -> void:
	var late: Array = due.duplicate()
	late.sort_custom(func(a, b): return _rank(a) > _rank(b))
	for e in late:
		var trip: Dictionary = e.trip
		if String(trip.get("phase", "")) != "at_portal":
			continue
		var need := _need(w, entrance, e)
		if not need.is_empty():
			var room: Dictionary = (need.floor as Dictionary).duplicate()
			room.vehicles = Trips13._hulls(need.floor, need.unit, w).filter(func(v): return _fixed(w, entrance, v))
			if _way(w, need, room).is_empty():
				continue   # only the player (Hold) or a borer at work is in its way: it waits, and its line names it
		if _turn_back(w, trip):
			return


## The arrival of `trip`, which cannot come out here, goes back through its link to a bay in the bunker at the other end. False when it cannot.
static func _turn_back(w: SimWorld, trip: Dictionary) -> bool:
	var net := _net(w)
	var link: Dictionary = net.links.get(Trips13._leg_link(trip), {})
	if link.is_empty() or not Trips13._open_for(w, link, int(trip.owner)):
		return false
	var here := int(trip.portal)
	if here != int(link.a) and here != int(link.b):
		return false
	var far := Trips13._other_end(link, here)
	var home: Dictionary = Trips13._portal_entrance(w, far)
	var unit: Dictionary = trip.unit
	if home.is_empty() or Trips13._load(w, int(link.id)) >= Trips13._rule("LINK_CAPACITY"):
		return false
	var bay := Trips13._pick_bay(home, int(net.portals[far].floor_id), Trips13._bays(unit), Trips13._lift_ok(unit), int(trip.id), {}, Trips13._home_pref(trip))
	if bay.is_empty() or not Trips13._reserve(w, trip, home, bay, Trips13._bays(unit)):
		return false
	trip.to = int(home.id)
	trip.returned = true
	trip.pos = 0 if here == int(link.a) else int(link.length) * 1000
	trip.dir = 1 if here == int(link.a) else -1
	trip.route = [int(link.id)]
	trip.leg = 0
	trip.phase = "in_link"
	for k in ["arriving", "hull13", GO]:
		trip.erase(k)
	Trips13._say(w, trip, "Turned back: no way out of the portal at %s." % Trips13._name(w, int(net.portals[here].bunker)), "Network13TripReturning")
	return true


## One queued for the lift to a floor with no free bay says so, and who stands there; one bound for a lost floor says that (B-354).
static func _say_full(w: SimWorld, entrance: Dictionary, e: Dictionary) -> void:
	var order: Dictionary = e.v.get("uorder", {})
	if String(order.get("phase", "")) != "lift":
		if String(order.get("wait13", "")).ends_with(WAIT_LOST_TAIL):
			order.erase("wait13")
		return
	var dest := U._floor(entrance, int(order.get("floor_id", -1)))
	var full: bool = not dest.is_empty() and not Floor11.in_cabin(entrance, int(e.v.id)) and Floor11.vehicle_capacity(dest) - U.bays_used(dest) - Floor11.reserved_bays(dest) <= 0 \
		and not SimWorld.Network13.passing_to(w, e.v, dest) and not (dest.get("vehicles", []) as Array).is_empty()
	if not dest.is_empty() and not U.sector_operational(dest):
		order.wait13 = WAIT_LOST % (Floor11.floor_index(entrance, int(dest.id)) + 1)
	elif full:
		order.wait13 = WAIT_FULL % [Floor11.floor_index(entrance, int(dest.id)) + 1, Trips13._unit_name(Trips13._first_by_id(dest.vehicles))]
	elif String(order.get("wait13", "")).begins_with(WAIT_FULL_MARK) or String(order.get("wait13", "")).ends_with(WAIT_LOST_TAIL):
		order.erase("wait13")
