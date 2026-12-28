extends RefCounted
## G13 slice 5 AIR-02, launch control: the timetable of ONE tube ("lane"). Pure rules on a lane dictionary, no match and no random source, so the
## central tube, the pad lift, the Basilisk ramp, the Seraph cradle tube and the drones' recovery all use the same planner (AirTube13 owns the lanes).
##
## A lane is cut into segments, one a floor (0 = B1, 1 = B2 ...) and -1 for the portal or pad at the top. A booking claims segments for windows of ticks
## [from, to). Two bookings never hold one segment within MARGIN ticks of each other, and two aircraft on the move are never in neighbouring segments
## at once: at least one whole floor stays between them.
##   lane {name, iris {} or {pos, full, slow, since, mode, jam}, broken {seg: true}, held, rows {id: row}}
##   row  {id, kind, who, floor, req (tick asked), nb (not before), start (-1: no time yet), end, rel, claims, state wait | run | past, why}
##   rel, claims  [[seg, from, to, moving 0 or 1]]: relative to the start, and in match ticks
## Order (owner): the tick asked, then the shallowest floor, then the id. Each booking takes the earliest start that is free beside everything before it
## in that order, so a later one never delays an earlier one, and may use a gap in front of it.
## What cannot go on (a broken segment ahead, an iris not open yet) hovers where it is: its windows stretch, and those that would run into it wait too.

const C5 = preload("res://sim/systems/content13_s5.gd")
const PORTAL := -1
const LAUNCHES := ["launch", "eject"]


static func margin() -> int:
	return C5.ticks("margin")


static func new_lane(name: String, with_iris: bool) -> Dictionary:
	return {"name": name, "iris": {"pos": 0, "full": C5.ticks("iris_open"), "slow": false, "since": -1, "mode": "auto", "jam": false} if with_iris else {},
		"broken": {}, "held": false, "rows": {}}


# ---------------------------------------------------------------- profiles: what each move claims
## Deck out, lift off, climb a floor every `climb` ticks through the portal; the deck slides back behind it.
static func launch(floor: int, deck := -1, climb := -1) -> Array:
	var d := C5.ticks("deck") if deck < 0 else deck
	var c := C5.ticks("climb") if climb < 0 else climb
	var out: Array = [[floor, 0, 2 * d + c, 0]]
	for i in floor + 1:
		out.append([floor - i, d + c * i, d + c * (i + 1), 1])
	out.append([PORTAL, d + c * floor, d + c * (floor + 1), 1])
	return out


## Ticks between two aircraft that leave one deck in one booking: a whole floor stays between them.
static func deck_gap(climb := -1) -> int:
	return 2 * (C5.ticks("climb") if climb < 0 else climb)


## `n` aircraft from one deck, one behind the other: every window is held until the last is through.
static func launch_n(floor: int, n: int, deck := -1, climb := -1) -> Array:
	var more := (maxi(1, n) - 1) * deck_gap(climb)
	return launch(floor, deck, climb).map(func(c): return [c[0], c[1], c[2] + more, c[3]])


## Down the tube onto the deck, which is out by then; it slides in with the aircraft on it.
static func descend(floor: int, deck := -1, sink := -1) -> Array:
	var d := C5.ticks("deck") if deck < 0 else deck
	var c := C5.ticks("sink") if sink < 0 else sink
	var first := maxi(0, d - c * floor)   # a shallow floor: the deck comes out before the aircraft enters
	var out: Array = [[PORTAL, first, first + c, 1]]
	for i in floor + 1:
		out.append([i, first + c * i, first + c * (i + 1), 1])
	out.append([floor, first + c * floor - d, first + c * (floor + 1) + d, 0])
	return out


## A salvo of drones, one every `gap` ticks, each `out` ticks to the portal: the way up is theirs until the last is out.
static func eject(floor: int, count: int, gap := -1, out_ticks := -1) -> Array:
	var span := (maxi(1, count) - 1) * (C5.ticks("drone_gap") if gap < 0 else gap) + (C5.ticks("drone_out") if out_ticks < 0 else out_ticks)
	return range(PORTAL, floor + 1).map(func(s): return [s, 0, span, 1])


## The pad lift, one platform. Down: touch down, ride, roll off, and the platform back to the top. Up: the platform down, board, ride, take off.
static func pad_move(floor: int) -> Array:
	var span := C5.ticks("pad_touch") + 2 * C5.ticks("pad_floor") * (floor + 1) + C5.ticks("pad_roll")
	return range(PORTAL, floor + 1).map(func(s): return [s, 0, span, 0])


## "" for claims a lane can plan, else what is wrong with them.
static func claims_error(rel: Variant) -> String:
	if not rel is Array or (rel as Array).is_empty():
		return "Nothing to book."
	for c in rel:
		if not c is Array or c.size() != 4 or c.any(func(v): return not v is int) or c[0] < PORTAL or c[1] < 0 or c[2] <= c[1]:
			return "This booking is not valid."
	return ""


# ---------------------------------------------------------------- the rule
## Ticks claim `c` started at `t` must move on so that it keeps clear of window `w`; 0 = clear.
static func _push(c: Array, t: int, w: Array, m: int) -> int:
	if c[0] == w[0]:
		return w[2] + m - (t + c[1]) if t + c[1] < w[2] + m and w[1] < t + c[2] + m else 0
	if absi(c[0] - w[0]) == 1 and c[3] == 1 and w[3] == 1 and t + c[1] < w[2] and w[1] < t + c[2]:
		return w[2] - (t + c[1])
	return 0


static func _clash(a: Array, b: Array) -> bool:
	var m := margin()
	for c in a:
		for w in b:
			if _push(c, 0, w, m) > 0:
				return true
	return false


static func _key_before(a: Dictionary, b: Dictionary) -> bool:
	if a.req != b.req:
		return a.req < b.req
	return a.floor < b.floor if a.floor != b.floor else a.id < b.id


static func sorted_ids(lane: Dictionary) -> Array:
	var ids: Array = lane.rows.keys()
	ids.sort()
	return ids


## The earliest start from `from` on that is clear of every row with a time. Every push is the least that clears one window, so nothing earlier fits.
static func earliest(lane: Dictionary, rel: Array, from: int, skip := -1) -> int:
	var by_seg := {}
	for id in lane.rows:
		if lane.rows[id].start >= 0 and id != skip:
			for w in lane.rows[id].claims:
				if not by_seg.has(w[0]):
					by_seg[w[0]] = []
				by_seg[w[0]].append(w)
	var m := margin()
	var t := from
	var moved := true
	while moved:
		moved = false
		for c in rel:
			for s in [c[0] - 1, c[0], c[0] + 1]:
				for w in by_seg.get(s, []):
					if w[2] + m <= t + c[1] or t + c[2] + m <= w[1]:
						continue   # clear, whatever moves; most are
					var d := _push(c, t, w, m)
					if d > 0:
						t += d
						moved = true
	return t


## The first tick anything may cross the portal: the iris fully open, and open for `iris_lead` ticks.
static func iris_ready(lane: Dictionary, now: int) -> int:
	var iris: Dictionary = lane.iris
	if iris.is_empty():
		return now + 1
	if iris.pos >= iris.full:
		return maxi(now + 1, iris.since + C5.ticks("iris_lead"))
	return now + 1 + (iris.full - iris.pos) * (2 if iris.slow else 1) + C5.ticks("iris_lead")


## Why a waiting row gets no time now, or "".
static func block(lane: Dictionary, row: Dictionary) -> String:
	if String(row.get("shut", "")) != "":
		return row.shut
	for c in row.rel:
		if lane.broken.has(c[0]):
			return "The %s is damaged%s: crews are repairing it." % [lane.name, "" if c[0] < 0 else " at B%d" % (c[0] + 1)]
		if c[0] == PORTAL and not lane.iris.is_empty():
			if lane.iris.jam:
				return "The portal is damaged and jammed: crews are repairing it."
			if lane.iris.mode == "shut":
				return "The portal is held shut."
	return ""


static func _set_time(row: Dictionary, start: int) -> void:
	row.start = start
	row.claims = row.rel.map(func(c): return [c[0], start + c[1], start + c[2], c[3]]) if start >= 0 else []
	row.end = -1
	for c in row.claims:
		row.end = maxi(row.end, c[2])


static func _place(lane: Dictionary, row: Dictionary, now: int) -> void:
	_set_time(row, -1)
	row.why = block(lane, row)
	if row.why != "":
		return
	var from := maxi(now + 1, row.nb)
	for c in row.rel:
		if c[0] == PORTAL and not lane.iris.is_empty():
			from = maxi(from, iris_ready(lane, now) - c[1])
	_set_time(row, earliest(lane, row.rel, from, row.id))


## Every row that has not begun gets a new time, in order; `after`: only those behind this row (and itself).
static func replan(lane: Dictionary, now: int, after := {}) -> void:
	var todo: Array = []
	for id in sorted_ids(lane):
		var row: Dictionary = lane.rows[id]
		if row.state == "wait" and (after.is_empty() or not _key_before(row, after)):
			_set_time(row, -1)
			todo.append(row)
	todo.sort_custom(_key_before)
	for row in todo:
		_place(lane, row, now)


## A new request. Times of rows behind it in the order may move, never those of rows before it.
static func add(lane: Dictionary, id: int, kind: String, who: int, floor: int, rel: Array, now: int, not_before := 0, shut := "") -> Dictionary:
	var row := {"id": id, "kind": kind, "who": who, "floor": floor, "req": now, "nb": not_before, "start": -1, "end": -1, "rel": rel.duplicate(true), "claims": [],
		"state": "wait", "why": ""}
	if shut != "":
		row.shut = shut
	lane.rows[id] = row
	replan(lane, now, row)
	return row


## A return may use the tube only when it is through before the next launch begins (AIR-09's fallback to the pad).
static func in_the_way(lane: Dictionary, row: Dictionary) -> bool:
	for id in lane.rows:
		var other: Dictionary = lane.rows[id]
		if id != row.id and other.state == "wait" and LAUNCHES.has(other.kind) and (row.start < 0 or other.start < 0 or other.start < row.end + margin()):
			return true
	return false


## The aircraft is gone, or the order is taken back. It held its segments up to and in tick `now`; they are free again after the margin.
static func drop(lane: Dictionary, id: int, now: int) -> void:
	var row: Dictionary = lane.rows.get(id, {})
	if row.is_empty() or row.state == "past":
		return
	if row.state == "wait":
		lane.rows.erase(id)
	else:
		row.claims = row.claims.filter(func(c): return c[1] <= now)
		for c in row.claims:
			c[2] = mini(c[2], now + 1)
		row.end = now + 1
		row.state = "past"
	replan(lane, now)


# ---------------------------------------------------------------- tick
const QUIET := {"began": [], "ended": [], "opened": false, "shut": false}   # nobody in the lane, its iris shut: most lanes most of the time


## Moves the lane on to tick `now`. {began: [ids], ended: [ids], opened, shut}. `broken`: segments nothing may enter now.
static func quiet(lane: Dictionary, broken: Dictionary) -> bool:
	return lane.rows.is_empty() and (lane.iris.is_empty() or lane.iris.pos == 0 and lane.iris.mode != "open") and lane.broken == broken


static func tick(lane: Dictionary, now: int, broken: Dictionary) -> Dictionary:
	if quiet(lane, broken):
		return QUIET
	var out := {"began": [], "ended": [], "opened": false, "shut": false}
	if lane.broken != broken:
		lane.broken = broken.duplicate()
		replan(lane, now - 1)
	if not lane.rows.is_empty():
		_hold(lane, now)
		var m := margin()
		for id in sorted_ids(lane):
			var row: Dictionary = lane.rows[id]
			if row.state == "wait" and row.start >= 0 and row.start <= now:
				row.state = "run"
				row.why = ""
				out.began.append(id)
			if row.state == "run" and row.end <= now:
				row.state = "past"
				out.ended.append(id)
			if row.state == "past" and row.end + m <= now:
				lane.rows.erase(id)
	if not lane.iris.is_empty():
		_iris(lane, now, out)
	return out


## True when a row stands before a window it may not enter this tick.
static func _stopped(lane: Dictionary, row: Dictionary, now: int) -> bool:
	for c in row.claims:
		if c[1] == now and c[3] == 1 and (lane.broken.has(c[0]) or c[0] == PORTAL and not lane.iris.is_empty() and lane.iris.pos < lane.iris.full):
			return true
	return false


## Aircraft that cannot go on hover: their windows stretch by this tick, and so do those of everyone who would then come too near.
static func _hold(lane: Dictionary, now: int) -> void:
	var ids := sorted_ids(lane)
	var held := {}
	for id in ids:
		if lane.rows[id].state == "run" and _stopped(lane, lane.rows[id], now):
			held[id] = true
	if held.is_empty():
		if lane.held:
			lane.held = false
			replan(lane, now - 1)
		return
	lane.held = true
	var todo: Array = held.keys()
	while not todo.is_empty():
		var row: Dictionary = lane.rows[todo.pop_front()]
		for c in row.claims:
			if c[1] >= now:
				c[1] += 1
			if c[2] >= now:
				c[2] += 1
		row.end += 1
		if row.state == "wait":
			row.start += 1
		for id in ids:
			var other: Dictionary = lane.rows[id]
			if not held.has(id) and other.start >= 0 and other.state != "past" and _clash(other.claims, row.claims):
				held[id] = true
				todo.append(id)


## The iris opens in time for the first crossing, stays open while another comes within `iris_hold`, and shuts behind the last.
static func _iris(lane: Dictionary, now: int, out: Dictionary) -> void:
	var iris: Dictionary = lane.iris
	if iris.jam:
		return
	var step := 2 if iris.slow else 1
	var want: bool = iris.mode == "open"
	var soon: int = (iris.full - iris.pos) * step + C5.ticks("iris_lead")
	if iris.pos == iris.full:
		soon = maxi(soon, C5.ticks("iris_hold"))
	for id in lane.rows:
		if want:
			break
		var row: Dictionary = lane.rows[id]
		if row.start < 0 or row.state == "past":
			continue
		for c in row.claims:
			if c[0] == PORTAL and c[2] > now and c[1] - now <= soon:
				want = true
				break
	if iris.slow and now % 2 == 1:
		return
	if want and iris.pos < iris.full:
		iris.pos += 1
		if iris.pos == iris.full:
			iris.since = now
			out.opened = true
	elif not want and iris.pos > 0:
		iris.pos -= 1
		out.shut = iris.pos == 0


# ---------------------------------------------------------------- read side
## Where the aircraft of a row is at tick `now`, in floors below ground (B1 = 0, the portal -1): {depth, moving}.
static func where(row: Dictionary, now: int) -> Dictionary:
	var up: bool = LAUNCHES.has(row.kind) or bool(row.get("up", false))
	if row.kind == "pad" and row.start >= 0 and now >= row.start and now < row.end:
		var ride: int = C5.ticks("pad_floor") * (row.floor + 1)
		var part := clampf(float(now - row.start - (ride + C5.ticks("pad_roll") if up else C5.ticks("pad_touch"))) / float(ride), 0.0, 1.0)
		return {"depth": (row.floor + 1) * (1.0 - part if up else part) - 1.0, "moving": part > 0.0 and part < 1.0}
	var at := {"depth": float(row.floor) if up or row.end <= now else -1.0, "moving": false}
	for c in row.claims:
		if c[3] == 1 and c[1] <= now and now < c[2] and c[0] >= 0:
			var part := float(now - c[1]) / float(c[2] - c[1])
			return {"depth": float(c[0]) - (part if up else 1.0 - part), "moving": true}
	if up and row.start >= 0 and (row.end <= now or row.claims.any(func(c): return c[0] == PORTAL and c[2] <= now)):
		at.depth = -1.0   # out: a shallow floor's deck may still be sliding in
	return at


## [from, to) of the tick window in which the row crosses the portal, or [-1, -1].
static func cross(row: Dictionary) -> Array:
	for c in row.claims:
		if c[0] == PORTAL:
			return [c[1], c[2]]
	return [-1, -1]


## Broken rules in plain words, [] when the timetable is sound.
static func check(lane: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var ids := sorted_ids(lane)
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var a: Dictionary = lane.rows[ids[i]]
			var b: Dictionary = lane.rows[ids[k]]
			if a.start >= 0 and b.start >= 0 and _clash(a.claims, b.claims):
				errors.append("%s: bookings %d and %d come too near each other." % [lane.name, ids[i], ids[k]])
	return errors
