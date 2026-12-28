extends RefCounted
## G13 slice 9 LOG-05i, pure rule of the shared grid (docs/g13/POWER_GRID.md 3.2). No state, no world, whole units only. Two passes: every bunker first feeds itself
## (`own`), only then what is left is shared (`share`), so the answer depends on ids and never on the order of the rows.
## row {id, need {life, defense, production}, make, battery, reserve, rate}: rate = the most its battery gives in this step.
## line {id, a, b, limit}: a live line between two bunkers. Lines that are cut, tripped or warm are left out by the caller. Nothing is lost on the way.

const CLASSES := ["life", "defense", "production"]
const TURN := 5   # units a short bunker gets before the next one's turn; the caller may give another number


## One bunker alone: {short {class: n}, from_battery, refill, spare_make, spare_battery}. Its own make, then its own battery; the rest of the make fills the battery up to
## the reserve; what is still left, and charge above the reserve, is spare. Any shortage of its own: no spare.
static func own(row: Dictionary) -> Dictionary:
	var make := maxi(0, int(row.make))
	var battery := maxi(0, int(row.battery))
	var give := mini(battery, maxi(0, int(row.rate)))
	var used := 0
	var short := {}
	var missing := 0
	for c in CLASSES:
		var want := maxi(0, int(row.need.get(c, 0)))
		var fed := mini(want, make)
		make -= fed
		var more := mini(want - fed, give - used)
		used += more
		short[c] = want - fed - more
		missing += int(short[c])
	var refill := mini(make, maxi(0, int(row.reserve) - (battery - used)))
	make -= refill
	var above := maxi(0, mini(battery - used - int(row.reserve), give - used))
	return {"short": short, "from_battery": used, "refill": refill, "spare_make": make if missing == 0 else 0, "spare_battery": above if missing == 0 else 0}


## {sent {id: n}, got {id: n}, from {id: {donor id: n of `got`}}, by_class {id: {class: n}}, short {id: {class: n}}, from_battery {id: n of `sent` out of the battery}, line_use {line id: n},
## line_flow {line id: n, + from the lower bunker id to the higher}}. Every bunker and every line has its entry, in id order.
static func share(rows: Array, lines: Array, turn := TURN) -> Dictionary:
	var by_id := {}
	for r in rows:
		by_id[int(r.id)] = own(r)
	var ids := by_id.keys()
	ids.sort()
	var net := _net(ids, lines)
	var spare := {}
	var out := {"sent": {}, "got": {}, "from": {}, "by_class": {}, "short": {}, "from_battery": {}, "line_use": {}, "line_flow": {}}
	for id in ids:
		spare[id] = int(by_id[id].spare_make) + int(by_id[id].spare_battery)
		out.sent[id] = 0
		out.got[id] = 0
		out.from[id] = {}
		out.by_class[id] = {"life": 0, "defense": 0, "production": 0}
		out.short[id] = (by_id[id].short as Dictionary).duplicate()
	for c in CLASSES:
		var open := ids.filter(func(id): return int(out.short[id][c]) > 0)
		while not open.is_empty():
			var still: Array = []
			for id in open:
				var got := _draw(id, mini(maxi(1, turn), int(out.short[id][c])), spare, net, out.sent, out.from[id])
				out.got[id] += got
				out.by_class[id][c] += got
				out.short[id][c] -= got
				if got > 0 and int(out.short[id][c]) > 0:       # nothing came: no donor can reach it any more in this class
					still.append(id)
			open = still
	_cancel_rings(ids, net)
	for id in ids:
		out.from_battery[id] = maxi(0, int(out.sent[id]) - int(by_id[id].spare_make))
	for l in net.lines:
		out.line_use[l.id] = absi(int(l.flow))
		out.line_flow[l.id] = int(l.flow)
	return out


## The lines in id order, lower bunker first, and each bunker's neighbours by (bunker id, line id).
static func _net(ids: Array, lines: Array) -> Dictionary:
	var list: Array = []
	for l in lines:
		var a := mini(int(l.a), int(l.b))
		var b := maxi(int(l.a), int(l.b))
		if a != b and ids.has(a) and ids.has(b):
			list.append({"id": int(l.id), "a": a, "b": b, "limit": maxi(0, int(l.limit)), "flow": 0})
	list.sort_custom(func(p, q): return p.id < q.id)
	var next := {}
	for id in ids:
		next[id] = []
	for i in list.size():
		next[list[i].a].append([list[i].b, list[i].id, i])
		next[list[i].b].append([list[i].a, list[i].id, i])
	for id in ids:
		next[id].sort()
	return {"lines": list, "next": next, "turn": 0, "ways": {}}   # ways {bunker: [turn, way]}: a way found holds until `turn` moves on


static func _room(l: Dictionary, from: int) -> int:   # what the line still carries away from this bunker; what flows against it makes room
	return int(l.limit) - (int(l.flow) if from == int(l.a) else -int(l.flow))


## Up to n units for one bunker from the nearest donor that can reach it (fewest lines, then the lowest id), then the next one. Returns what came.
static func _draw(to: int, n: int, spare: Dictionary, net: Dictionary, sent: Dictionary, from: Dictionary) -> int:
	var got := 0
	while got < n:
		if not net.ways.has(to) or int(net.ways[to][0]) != int(net.turn):
			net.ways[to] = [net.turn, _nearest(to, spare, net)]
		var way: Dictionary = net.ways[to][1]
		if way.is_empty():
			break
		var part := mini(n - got, int(spare[way.donor]))
		for q in way.steps:
			part = mini(part, _room(net.lines[q[0]], q[1]))
		for q in way.steps:
			var l: Dictionary = net.lines[q[0]]
			var back: int = int(l.b) if q[1] == int(l.a) else int(l.a)
			var opens := _room(l, back) == 0
			l.flow += part if q[1] == int(l.a) else -part
			if opens or _room(l, q[1]) == 0:   # a line filled up, or one that was full the other way has room again: every way is looked for anew
				net.turn += 1
		spare[way.donor] -= part
		if int(spare[way.donor]) == 0:
			net.turn += 1
		sent[way.donor] += part
		from[way.donor] = int(from.get(way.donor, 0)) + part
		got += part
	return got


## {donor, steps [[line index, bunker it leaves]]}: looks outwards from the short bunker, one line further each round.
static func _nearest(to: int, spare: Dictionary, net: Dictionary) -> Dictionary:
	var via := {to: []}
	var ring: Array = [to]
	while not ring.is_empty():
		var out: Array = []
		for here in ring:
			for q in net.next[here]:
				if not via.has(q[0]) and _room(net.lines[q[2]], q[0]) > 0:
					via[q[0]] = [[q[2], q[0]]] + via[here]
					out.append(q[0])
		out.sort()
		for id in out:
			if int(spare[id]) > 0:
				return {"donor": id, "steps": via[id]}
		ring = out
	return {}


## Units that would only go round in a circle of lines are taken off all of them; nobody sends or gets less.
static func _cancel_rings(ids: Array, net: Dictionary) -> void:
	for start in ids:
		var ring := _ring(start, net)
		while not ring.is_empty():
			var least := -1
			for i in ring:
				var f := absi(int(net.lines[i].flow))
				least = f if least < 0 else mini(least, f)
			for i in ring:
				net.lines[i].flow -= least * signi(int(net.lines[i].flow))
			ring = _ring(start, net)


static func _ring(start: int, net: Dictionary) -> Array:   # line indexes of a flow that leaves this bunker and comes back to it
	var via := {}
	var line: Array = [start]
	while not line.is_empty():
		var here: int = line.pop_front()
		for q in net.next[here]:
			var l: Dictionary = net.lines[q[2]]
			var goes: bool = int(l.flow) > 0 if here == int(l.a) else int(l.flow) < 0
			if not goes:
				continue
			if q[0] == start:
				return [q[2]] + via.get(here, [])
			if not via.has(q[0]):
				via[q[0]] = [q[2]] + via.get(here, [])
				line.append(q[0])
	return []
