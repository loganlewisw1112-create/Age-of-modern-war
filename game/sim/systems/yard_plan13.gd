extends RefCounted
## G13 slice 9 LOG-05d, pure rules of the maglev yard: where the bays, tables, lanes, underpasses and lifts are, which ways lead from place to place, and which
## blocks a way needs. Data: content13/maglev/yard.json, written by tools/g13_yard_data.gd from the owner's approved floor. No state, no world, whole numbers only.
## Positions are milli-tiles [x, y, z]: 4 m = 1 tile = 1000, x = f (along the tracks), y = r (across), z below 0 = in an underpass.
## How nobody waits for ever:
##   1 Every lane, ramp and underpass has one direction; a block holds one actor. An actor asks for ALL blocks of its next way at once and keeps the old one until it
##     is there, so whoever waits holds one block only.
##   2 An actor starts only when `book_error` lets it have its goal: then nobody queues on a lane for a tray.
##   3 MOVING_MAX vehicles and carts at most are under way: one fewer than the shortest ring of blocks (`ring_min`), so no ring can ever be full.
## Vehicles pass A1 and A2 only in the underpasses: no way at floor level touches a track.

const LAYOUT := preload("res://content13/maglev/yard.json")
const MOVING_MAX := 7               # ring_min() - 1, checked by test_yard_plan13
const TRAY_SIDES := ["in", "out"]   # "in": from the island into the car; "out": from the car to the bay lane, as in the approved swap
## Clear sizes of the approved floor in millimetres (docs/g13/MAGLEV.md 3.1, 3.4; portal height: g13_floor_maglev.gd, 4.6 m clear).
const LANE_MM := 7000
const PORTAL_MM := 4600
const SERVICE_MM := {"SV0": 9600, "SV1": 10000}   # length of the lift bay and of the charge and inspection bay
const PASS_GAP_MM := 1000   # the layout's own check: two vehicles side by side need 1 m more than both widths


static func _d() -> Dictionary:
	return LAYOUT.data


static func _ints(a: Array) -> Array:
	return a.map(func(n): return int(n))


static func _sorted(d: Dictionary) -> Array:
	var out := d.keys()
	out.sort()
	return out


# ---------------------------------------------------------------- the floor
static func size() -> Array:
	return _ints(_d().size)


static func track_rect(track: String) -> Array:   # [x0, y0, x1, y1] of A1, A2, BY, H1, H2
	return _ints(_d().tracks[track])


static func bays() -> Array:   # "A1:0" .. "A2:5"
	return _sorted(_d().bays)


## {track, slot, x0, x1, use "vehicle" | "supply" | "bulk" | "troop" | "air"}, {} when there is no such bay.
static func bay(id: String) -> Dictionary:
	var b: Dictionary = _d().bays.get(id, {})
	if b.is_empty():
		return {}
	return {"track": id.get_slice(":", 0), "slot": id.get_slice(":", 1).to_int(), "x0": int(b.x[0]), "x1": int(b.x[1]), "use": String(b.use)}


## The two trays of a vehicle bay on one side, [] for any other bay.
static func trays(bay_id: String, side: String) -> Array:
	return [0, 1].map(func(k): return "%s:%s:%d" % [bay_id, side, k]).filter(func(n): return _d().nodes.has(n))


## {rect, track, siding} of T1 or T2.
static func table(id: String) -> Dictionary:
	var t: Dictionary = _d().tables.get(id, {})
	return {} if t.is_empty() else {"rect": _ints(t.rect), "track": String(t.track), "siding": String(t.siding)}


static func lift_rect(id: String) -> Array:   # "main" | "terminal"
	return _ints(_d().lifts[id])


static func heavy_rect(id: String) -> Array:
	return _ints(_d().heavy[id])


## Where the middle of the car in this slot stands: [x, y].
static func car_at(track: String, slot: int) -> Array:
	var b := bay("%s:%d" % [track, slot])
	var r := track_rect(track)
	return [(int(b.x0) + int(b.x1)) / 2, (int(r[1]) + int(r[3])) / 2]


# ---------------------------------------------------------------- places, ways, blocks
static func places() -> Array:
	return _sorted(_d().nodes)


## {at [x, y, z], block, stop}. `block` is "" on the walks (any number of people); `stop`: a way starts or ends here, nobody passes through.
static func place(id: String) -> Dictionary:
	var n: Dictionary = _d().nodes.get(id, {})
	return {} if n.is_empty() else {"at": _ints(n.at), "block": String(n.block), "stop": bool(n.stop)}


static func block_names() -> Array:   # in the order of their numbers
	var out: Array = _d().blocks.keys()
	out.sort_custom(func(a, b): return int(_d().blocks[a].n) < int(_d().blocks[b].n))
	return out


static func block_kind(name: String) -> String:   # ramp, underpass, crossover, lane, gate, place, crossing, air, tray; "" unknown
	return String(_d().blocks.get(name, {}).get("kind", ""))


static func ways() -> Array:   # [[from, to]], sorted
	return _sorted(_d().ways).map(func(k): return [String(k).get_slice(">", 0), String(k).get_slice(">", 1)])


static func has_way(a: String, b: String) -> bool:
	return _d().ways.has(a + ">" + b)


## Who may use this way: "v" vehicle, "c" munition cart, "a" airframe cart, "s" people on foot (one or more letters).
static func who(a: String, b: String) -> String:
	return String(_d().ways[a + ">" + b].who)


## The blocks an actor must get, all at once, before it starts from a to b.
static func need(a: String, b: String) -> Array:
	return _d().ways[a + ">" + b].need.map(func(n): return String(n))


static func points(a: String, b: String) -> Array:   # the whole line from a to b, corners included
	var out: Array = [place(a).at]
	for p in _d().ways[a + ">" + b].pts:
		out.append(_ints(p))
	out.append(place(b).at)
	return out


static func isqrt(n: int) -> int:   # whole-number square root, rounded down
	if n < 2:
		return maxi(0, n)
	var x := n
	var y := (x + 1) >> 1
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


static func _gap(p: Array, q: Array) -> int:   # length on the ground: the slope of a ramp adds 1 percent and is left out, as in the approved film
	var dx: int = q[0] - p[0]
	var dy: int = q[1] - p[1]
	return isqrt(dx * dx + dy * dy)


static func length(a: String, b: String) -> int:
	var pts := points(a, b)
	var n := 0
	for i in range(1, pts.size()):
		n += _gap(pts[i - 1], pts[i])
	return n


## Where an actor is after `dist` milli-tiles of the way from a to b: {at [x, y, z], dir [dx, dy]} (dir: the leg's own direction, not of length 1).
static func pose(a: String, b: String, dist: int) -> Dictionary:
	var pts := points(a, b)
	var left := maxi(0, dist)
	var dir := [0, 0]
	for i in range(1, pts.size()):
		var p: Array = pts[i - 1]
		var q: Array = pts[i]
		var leg := _gap(p, q)
		if leg > 0:
			dir = [q[0] - p[0], q[1] - p[1]]
			if left < leg:
				return {"at": [p[0] + (q[0] - p[0]) * left / leg, p[1] + (q[1] - p[1]) * left / leg, p[2] + (q[2] - p[2]) * left / leg], "dir": dir}
		left -= leg
	return {"at": pts[-1], "dir": dir}


## The shortest way: {nodes [from .. to], length}, {} when there is none. Equal lengths: the place with the lower name first, so every machine picks the same.
static func route(from: String, to: String, kind := "v") -> Dictionary:
	var d := _d()
	if not d.nodes.has(from) or not d.nodes.has(to):
		return {}
	var next := {}
	for k in _sorted(d.ways):
		if String(d.ways[k].who).contains(kind):
			var a := String(k).get_slice(">", 0)
			if not next.has(a):
				next[a] = []
			next[a].append(String(k).get_slice(">", 1))
	var far := {from: 0}
	var back := {}
	var open := {from: true}
	while not open.is_empty():
		var here := ""
		for n in _sorted(open):
			if here == "" or far[n] < far[here]:
				here = n
		open.erase(here)
		if here == to:
			var line: Array = [to]
			while back.has(line[0]):
				line.push_front(back[line[0]])
			return {"nodes": line, "length": far[to]}
		if here != from and bool(d.nodes[here].stop):
			continue
		for n in next.get(here, []):
			var l: int = far[here] + length(here, n)
			if not far.has(n) or l < far[n]:
				far[n] = l
				back[n] = here
				open[n] = true
	return {}


# ---------------------------------------------------------------- who may go. `lanes` {block: actor id} is the yard's own record
## The lowest actor id that stands in the way from a to b, -1 when it is free for this actor.
static func blocked_by(lanes: Dictionary, actor: int, a: String, b: String) -> int:
	var out := -1
	for n in need(a, b):
		var by := int(lanes.get(n, -1))
		if by >= 0 and by != actor and (out < 0 or by < out):
			out = by
	return out


## Takes every block of the way, or none. True when the actor may start.
static func take(lanes: Dictionary, actor: int, a: String, b: String) -> bool:
	if blocked_by(lanes, actor, a, b) >= 0:
		return false
	for n in need(a, b):
		lanes[n] = actor
	return true


## At b: gives back everything but the block it now stands in.
static func arrive(lanes: Dictionary, actor: int, b: String) -> void:
	var keep := String(place(b).block)
	for n in _sorted(lanes):
		if int(lanes[n]) == actor and n != keep:
			lanes.erase(n)


static func leave(lanes: Dictionary, actor: int) -> void:   # the actor is gone: into a car, up a lift, back to the Floor11 grid
	for n in _sorted(lanes):
		if int(lanes[n]) == actor:
			lanes.erase(n)


## The trays or places a goal takes: itself and the trays before it, which the way in must pass.
static func goal_blocks(to: String) -> Array:
	var out := {}
	for k in _d().ways:
		if String(k).ends_with(">" + to):
			for n in _d().ways[k].need:
				if block_kind(n) in ["tray", "place", "air"]:
					out[String(n)] = true
	return _sorted(out)


## "" when an actor may set off, else why not: "full" (MOVING_MAX are under way), "taken" (the goal or a tray it must pass is held, or another who is under way needs it) or
## "no_way". `booked` {actor id: [goal, place it stands in or left last]}: the vehicles and carts under way; people on foot are not booked. The main lift's landing takes any
## number: whoever arrives there is handed over at once. Trays of one row are filled from the far end; a follower may set off behind the one who goes to the far tray.
## An actor keeps its goal until it is there: on the island's west lanes nobody can turn round.
static func book_error(lanes: Dictionary, booked: Dictionary, actor: int, from: String, to: String, kind := "v") -> String:
	var others := _sorted(booked).filter(func(id): return int(id) != actor)
	if kind != "s" and others.size() >= MOVING_MAX:
		return "full"
	var mine := goal_blocks(to)
	if mine.any(func(n): return int(lanes.get(n, actor)) != actor):
		return "taken"
	var behind: Array = []
	for id in others:
		var goal := String(booked[id][0])
		if mine.has(String(place(goal).block)):
			return "taken"
		if goal_blocks(goal).has(String(place(to).block)):
			behind.append(booked[id])
	var way: Array = [] if from == to else route(from, to, kind).get("nodes", [])   # the dear question last
	if way.is_empty():
		return "no_way"
	return "" if behind.all(func(q): return _follows(way, String(q[1]), String(q[0]))) else "taken"


## True when the other one, at `at` on its way to `goal`, is ahead on this very way: in single file nobody gets past it.
static func _follows(way: Array, at: String, goal: String) -> bool:
	var ahead: Array = route(at, goal).get("nodes", [])
	var i := way.find(at)
	return i >= 0 and ahead.size() > 1 and way.slice(i, i + ahead.size() - 1) == ahead.slice(0, -1)


## The number of blocks in the shortest ring that lane traffic could fill. Trays, service bays and lifts are no part of a ring: rule 2 keeps them free for who comes.
static func ring_min() -> int:
	var next := {}
	for w in ways():
		var a := String(place(w[0]).block)
		if a == "" or block_kind(a) in ["tray", "place", "air"]:
			continue
		for n in need(w[0], w[1]):
			if n != a and not block_kind(n) in ["tray", "place", "air", "gate", "crossing"]:
				if not next.has(a):
					next[a] = {}
				next[a][n] = true
	var best := next.size() + 1
	for s in _sorted(next):
		var far := {s: 0}
		var line: Array = [s]
		while not line.is_empty():
			var here: String = line.pop_front()
			for n in _sorted(next.get(here, {})):
				if n == s:
					best = mini(best, far[here] + 1)
				elif not far.has(n):
					far[n] = far[here] + 1
					line.append(n)
	return best


## The gated crossing opens for the airframe cart only while its block is the cart's and no train that has A1 booked could still reach the hall:
## `a1_left`: how far the nearest one is from A1 (-1: none booked, or it stands there), `brake`: the way it needs to stop.
static func crossing_open(lanes: Dictionary, cart: int, a1_left: int, brake: int) -> bool:
	return int(lanes.get("XC", -1)) == cart and (a1_left < 0 or a1_left > brake)


# ---------------------------------------------------------------- sizes, in millimetres
## "" when a vehicle of this size may drive in the hall, else "wide" or "high".
static func hall_error(width: int, height: int) -> String:
	if width + PASS_GAP_MM > LANE_MM:
		return "wide"
	return "high" if height > PORTAL_MM else ""


static func service_error(bay_id: String, vehicle_length: int) -> String:
	return "long" if vehicle_length > int(SERVICE_MM[bay_id]) else ""


static func may_pass(width_a: int, width_b: int) -> bool:   # side by side in one 7 m lane; the lanes above never ask for it
	return width_a + width_b + PASS_GAP_MM <= LANE_MM
