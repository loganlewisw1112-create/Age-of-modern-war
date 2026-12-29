extends RefCounted
## G13 slice 7 TPL-02 on the surface: base templates that are placed as a whole and built one after the other (CONTRACTS_S7 section 7.6). Tables: CS7.TEMPLATES.
## Reading (list, sites, check) writes nothing and tells only what the side can know: unexplored ground is refused before anything else is said about it, and
## a building nobody has seen is not mentioned. No random source: the same match gives the same places in the same order.
## A placed template is ONE line of Fortify's state, so its crews, prices and foundations are those of any wall line:
##   {id, owner, segs [[x, y, def, n, w, h]], next, builders, started, tpl13}; everything before `next` is begun, in that order.
##   tpl13 {id (word of CS7.TEMPLATES), name, origin, rot, skip [n] left out by the player, cut [[n, why]] cannot be built, undo_ids = the buildings begun,
##          at (part waited for, 0 = none), why, kind ("" at work | money | unit | need | crew), told (what was last reported), again (tick of the next look),
##          stop (only after a cancel that lets the crews finish what they began)}
## Fortify asks: pick (what comes next), help, crewless, finished. A part whose turn has not come yet (a building it needs, a unit on its place) lets later ones go
## first; a missing price stops the template, no cheaper part overtakes. Only a part whose ground is taken is given up, and that is said with its reason.
## A wall line the player adds to such a crew (build_line with append) joins the same line as [x, y, def]: its pieces have the number 0.

const Fortify = preload("res://sim/systems/fortify.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const Fog = preload("res://sim/systems/fog.gd")
const Elevation = preload("res://sim/systems/elevation.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")

const KEY := "tpl13"
const HUMAN_A := "human_a"
const ENTRANCE := "a_understrike_entrance"
const NOT_HERE := "Only Modern Human sides with this option can place templates."
const UNKNOWN := "Unknown template."
const NO_CREW := "No work crew is on this template. Place it again on the same ground with a crew to go on."
const RING := 10        # sites: tiles around the chosen place
const PLACES := 400     # and how many of them, turned places counted one by one, are looked at
const OFFERS := 3
const FLOODS := 40      # how many of the best places get the look at their roads
const APART := 4        # two offers of the same turning lie at least this far apart
const OUT := 6          # a road counts as open when it leads this far out of the template
const RETRY := 10       # ticks between two looks of a waiting template
const TAKEN := "Blocked by another building."   # Construction.placement_error
## What the ground says, in the words of Construction.placement_error where it has them.
enum {OK, OUTSIDE, UNKNOWN_GROUND, ROAD, WATER, RIDGE, FOREST, ROUGH, BUILDING, DEPOSIT, QUEUED, LANDING}
const GROUND := ["", "Outside the map.", "That area has not been explored yet.", "Cannot build on a road, bridge or ford.", "Cannot build on water.",
	"Cannot build on a ridge.", "Cannot build in dense forest.", "Terrain is not buildable here.", TAKEN, "Blocked by a resource deposit.",
	"This ground is kept for a building that is ordered already.", "This is the landing of a bunker entrance."]


# ================================================================ tables
static func _may(w: SimWorld, fid: int) -> bool:
	return SimWorld.Design13.on(w) and w.factions.has(fid) and bool(w.factions[fid].alive) and String(w.factions[fid].faction_def) == HUMAN_A


## A template turned `rot` quarters to the right: {size, middle, lanes [Rect2i], parts [{n, def, at: Rect2i}]}, tiles from its own corner. {} = unknown.
static func plan(template: String, rot: int) -> Dictionary:
	var t: Dictionary = CS7.TEMPLATES.get(template, {})
	if t.is_empty() or rot < 0 or rot > 3:
		return {}
	var size := Vector2i(int(t.size[0]), int(t.size[1]))
	var out := {"size": size if rot % 2 == 0 else Vector2i(size.y, size.x), "lanes": [], "parts": []}
	out.middle = _turn(Rect2i(int(t.middle[0]), int(t.middle[1]), 1, 1), size, rot).position
	for l in t.lanes:
		out.lanes.append(_turn(Rect2i(int(l[0]), int(l[1]), int(l[2]), int(l[3])), size, rot))
	for p in t.parts:
		var wh := Foot13.of_def(Content.building(String(p[0])))
		var a := Vector2i(int(p[1]), int(p[2]))
		var b := Vector2i(int(p[3]), int(p[4])) if (p as Array).size() > 3 else a
		var step := (b - a).sign()
		while true:
			var r := _turn(Rect2i(a, wh), size, rot)
			out.parts.append({"n": out.parts.size() + 1, "def": String(p[0]), "at": Rect2i(r.position, wh)})   # a building itself does not turn (all of them are square)
			if a == b:
				break
			a += step
	return out


static func _turn(r: Rect2i, size: Vector2i, rot: int) -> Rect2i:
	for i in rot:
		r = Rect2i(size.y - r.position.y - r.size.y, r.position.x, r.size.y, r.size.x)
		size = Vector2i(size.y, size.x)
	return r


static func words(def: String) -> String:
	return String(Content.building(def).get("name", def))


## The templates side fid can place: [{id, name, desc, size [w, h], entrance (must stand around one), parts, cost, seconds (one crew), power}]; [] for a side that may not.
static func list(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not _may(w, fid):
		return out
	for id in CS7.TEMPLATES:
		var t: Dictionary = CS7.TEMPLATES[id]
		var row := {"id": id, "name": t.name, "desc": t.desc, "size": (t.size as Array).duplicate(), "entrance": t.entrance, "parts": 0, "cost": {}, "seconds": 0, "power": 0}
		for p in plan(id, 0).parts:
			row.parts += 1
			_add(row, w.cost_of(fid, p.def), _seconds(w, p.def), int(Content.building(p.def).get("power", 0)))
		out.append(row)
	return out


static func _add(sum: Dictionary, cost: Dictionary, seconds: int, power: int) -> void:
	for k in SimWorld.LEDGER_KEYS:
		if int(cost.get(k, 0)) > 0:
			sum.cost[k] = int(sum.cost.get(k, 0)) + int(cost[k])
	sum.seconds += seconds
	sum.power += power


static func _seconds(w: SimWorld, def: String) -> int:
	return ceili(float(Content.building(def).get("build_time", 1)) * w.econ("build_time_mult"))


# ================================================================ the ground as a side knows it
## Every tile of `area`: {area, code [see GROUND], open [1 = a vehicle can pass]}. Row by row, as in `area`.
static func _ground(w: SimWorld, fid: int, area: Rect2i) -> Dictionary:
	var g := {"area": area, "code": PackedByteArray(), "open": PackedByteArray()}
	var code := PackedByteArray()
	var open := PackedByteArray()
	code.resize(area.size.x * area.size.y)
	open.resize(area.size.x * area.size.y)
	var mw := int(w.map.w)
	var fog = w.fog.get(fid)
	var explored: PackedByteArray = fog.explored if fog != null else PackedByteArray()
	var i := -1
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			i += 1
			if x < 0 or y < 0 or x >= mw or y >= int(w.map.h):
				code[i] = OUTSIDE
				continue
			if not explored.is_empty() and explored[y * mw + x] == 0:
				code[i] = UNKNOWN_GROUND
				open[i] = 1   # nobody knows better
				continue
			var t: int = w.map.terrain[y * mw + x]
			open[i] = 1 if Terrain.passable(t, "vehicle") else 0
			if not Terrain.buildable(t):
				code[i] = ROAD if t in [Terrain.ROAD, Terrain.BRIDGE, Terrain.FORD] else WATER if t == Terrain.WATER else RIDGE if t == Terrain.RIDGE \
					else FOREST if t == Terrain.FOREST else ROUGH
	g.code = code
	g.open = open
	for r in _landings(w, fid):
		_mark(g, r, LANDING, -1)
	for ln in w.sys_state.get("fortify", {}).get("lines", []):
		if int(ln.owner) == fid:
			for k in range(int(ln.next), (ln.segs as Array).size()):
				var s: Array = ln.segs[k]
				_mark(g, _seg_rect(s), QUEUED, 1 if Fortify.kind_of(String(s[2])) == "gate" else 0)
	for r in SimIndex.of(w, "resource"):
		if SimIndex.alive(w, r):
			_mark(g, Rect2i(w.cell_of(r.pos), Vector2i.ONE), DEPOSIT, -1)
	for b in _known_buildings(w, fid):
		_mark(g, b[0], BUILDING, 1 if b[1] else 0)
	return g


## The number of a segment's part, 0 for a wall piece the player added.
static func _n(s: Array) -> int:
	return int(s[3]) if s.size() > 3 else 0


static func _seg_rect(s: Array) -> Rect2i:
	return Rect2i(int(s[0]), int(s[1]), int(s[4]) if s.size() > 4 else 1, int(s[5]) if s.size() > 5 else 1)


## Writes a reason on explored tiles; the plain ground stays the first reason. open: 0 or 1, -1 = as it was.
static func _mark(g: Dictionary, r: Rect2i, why: int, open: int) -> void:
	var a: Rect2i = g.area
	r = r.intersection(a)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i := (y - a.position.y) * a.size.x + x - a.position.x
			if g.code[i] == OUTSIDE or g.code[i] == UNKNOWN_GROUND:
				continue
			if g.code[i] == OK or g.code[i] >= BUILDING:
				g.code[i] = why
			if open >= 0:
				g.open[i] = open


## [[footprint, a gate that opens for this side]] of every building side fid knows of: its own and allied ones, the neutral ones, and of the enemy's those it
## remembers, where it saw them.
static func _known_buildings(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for b in SimIndex.of(w, "building"):
		if SimIndex.alive(w, b) and not w.is_enemy(fid, int(b.owner)):
			var mine := int(b.owner) != SimWorld.NEUTRAL
			out.append([Foot13.rect(b), mine and Fortify.kind_of(String(b.def)) == "gate"])
	var mem: Dictionary = w.memory.get(fid, {})
	var ids := mem.keys()
	ids.sort()
	for id in ids:
		var m: Dictionary = mem[id]
		var now = w.entities.get(id)
		if now != null and not w.is_enemy(fid, int(now.owner)):
			continue   # taken since
		var wh := Foot13.of_def(Content.building(String(m.def)))
		out.append([Rect2i(Vector2i((Vector2(m.pos) - Vector2(wh) * 0.5).round()), wh), false])
	return out


## The tiles around side fid's bunker entrances and breakouts where people and vehicles come up.
static func _landings(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for b in w.buildings_of(fid, ENTRANCE):
		out.append(Foot13.rect(b).grow(1))
		for f in b.get("understrike_floors", []):
			if f.has("surface_exit"):
				out.append(Rect2i(Vector2i(f.surface_exit), Vector2i.ONE).grow(1))
	return out


## The first reason on a rectangle of the ground, 0 = free.
static func _worst(g: Dictionary, r: Rect2i) -> int:
	var a: Rect2i = g.area
	var worst := OK
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not a.has_point(Vector2i(x, y)):
				return OUTSIDE
			var c: int = g.code[(y - a.position.y) * a.size.x + x - a.position.x]
			if c != OK and (worst == OK or c < worst):
				worst = c
	return worst


static func _near(mine: Array, r: Rect2i) -> bool:
	var center := Vector2(r.position) + Vector2(r.size) * 0.5
	for p in mine:
		if center.distance_to(p) <= Construction.MAX_BUILD_RANGE:
			return true
	return false


static func _mine(w: SimWorld, fid: int) -> Array:
	return w.buildings_of(fid).map(func(b): return Vector2(b.pos))


## "" or why the lanes of a plan at `origin` are no roads: they must be free, hang together and lead out into the open, and so must every landing beside it.
## solid: the tiles that will carry a building.
static func _lanes_why(w: SimWorld, fid: int, g: Dictionary, pl: Dictionary, origin: Vector2i, solid: Dictionary) -> String:
	var lanes := {}
	for l in pl.lanes:
		for c in Foot13.tiles_at(origin + l.position, l.size):
			lanes[c] = true
	var a: Rect2i = g.area
	for c in lanes:
		if not a.has_point(c):
			return "A road of this template would lie outside the map."
		var i: int = (c.y - a.position.y) * a.size.x + c.x - a.position.x
		match int(g.code[i]):
			OUTSIDE:
				return "A road of this template would lie outside the map."
			UNKNOWN_GROUND:
				return "A road of this template would lie on ground that has not been explored yet."
			BUILDING:
				return "A building stands on a road of this template."
			DEPOSIT:
				return "A resource deposit lies on a road of this template."
			QUEUED:
				return "A building that is ordered already would stand on a road of this template."
		if g.open[i] == 0:
			return "No vehicle can cross the ground of a road of this template."
	var rect := Rect2i(origin, pl.size)
	var start: Vector2i = lanes.keys()[0]
	var seen := {}
	if not _leads_out(w, g, rect, start, solid, seen):
		return "The roads of this template would not reach open ground."
	for c in lanes:
		if not seen.has(c) and not _leads_out(w, g, rect, c, solid, seen):
			return "The roads of this template would not hang together."
	for land in _landings(w, fid):
		if not rect.grow(1).intersects(land):
			continue
		var shut := true
		var was_open := false
		for c in Foot13.tiles_at(land.position, land.size):
			if not a.has_point(c) or g.open[(c.y - a.position.y) * a.size.x + c.x - a.position.x] == 0:
				continue
			if not solid.has(c) and _leads_out(w, g, rect, c, solid, {}):
				shut = false
				break
			was_open = was_open or _leads_out(w, g, rect, c, {}, {})
		if shut and was_open:
			return "This would shut in a bunker entrance."
	return ""


## Whether a vehicle gets from tile `from` to OUT tiles beyond the template. seen: the tiles reached (all of them, for the caller).
static func _leads_out(w: SimWorld, g: Dictionary, rect: Rect2i, from: Vector2i, solid: Dictionary, seen: Dictionary) -> bool:
	var a: Rect2i = g.area
	var far := rect.grow(OUT - 1)
	var todo: Array = [from]
	seen[from] = true
	var out := false
	var k := 0
	while k < todo.size():
		var c: Vector2i = todo[k]
		k += 1
		if not far.has_point(c):
			out = true
			continue
		for d in Fortify.DIRS:
			var n: Vector2i = c + d
			if seen.has(n) or solid.has(n) or not a.has_point(n) or g.open[(n.y - a.position.y) * a.size.x + n.x - a.position.x] == 0:
				continue
			if w.map.has("height") and _known(g, c) and _known(g, n) and not Elevation.edge_ok(w, c, n):
				continue
			seen[n] = true
			todo.append(n)
	return out


static func _known(g: Dictionary, c: Vector2i) -> bool:
	var a: Rect2i = g.area
	return g.code[(c.y - a.position.y) * a.size.x + c.x - a.position.x] != UNKNOWN_GROUND


## "" or why a template that belongs around an entrance cannot stand here.
static func _entrance_why(w: SimWorld, fid: int, template: String, middle: Vector2i) -> String:
	if not bool(CS7.TEMPLATES[template].entrance):
		return ""
	for b in w.buildings_of(fid, ENTRANCE):
		if Foot13.rect(b).get_center() == middle:
			return ""
	return "The %s stands around a bunker entrance: put its middle on one of yours." % CS7.TEMPLATES[template].name


# ================================================================ check
## What would happen here: {parts [{n, def, words, cell, size, state, why, cost, seconds, power}], ready, blocked (counts), lanes_ok, cost, seconds (one crew), power,
## missing ("" or what the store lacks for the whole of it: no hindrance, the crews wait), why ("" or why the order is refused)}. Pure.
## state: ready | later (waits for `why` first) | no (cannot be built, `why`) | skip (left out by the player). cost, seconds and power count ready and later.
static func check(w: SimWorld, fid: int, template: String, origin: Vector2i, rot: int, skip: Array) -> Dictionary:
	var out := {"parts": [], "ready": 0, "blocked": 0, "lanes_ok": false, "cost": {}, "seconds": 0, "power": 0, "missing": "", "why": ""}
	if not _may(w, fid):
		out.why = NOT_HERE
		return out
	var pl := plan(template, rot)
	if pl.is_empty():
		out.why = "A template can be turned to four sides only." if CS7.TEMPLATES.has(template) else UNKNOWN
		return out
	for n in skip:
		if n < 1 or n > pl.parts.size():
			out.why = "This template has no part %d." % n
			return out
	var g := _ground(w, fid, Rect2i(origin, pl.size).grow(OUT + 1))
	var mine := _mine(w, fid)
	var units := {}
	_units_on(w, fid, Rect2i(origin, pl.size), units)
	var gates := {}   # building -> what the rules say about it, wherever it stands
	for p in pl.parts:
		var r := Rect2i(origin + p.at.position, p.at.size)
		var row := {"n": p.n, "def": p.def, "words": words(p.def), "cell": r.position, "size": r.size, "state": "ready", "why": "", "cost": w.cost_of(fid, p.def),
			"seconds": _seconds(w, p.def), "power": int(Content.building(p.def).get("power", 0))}
		out.parts.append(row)
		if skip.has(p.n):
			row.state = "skip"
			continue
		row.why = GROUND[_worst(g, r)]
		if row.why == "" and not _near(mine, r):
			row.why = "Too far from your base (build within %d tiles of a friendly building)." % int(Construction.MAX_BUILD_RANGE)
		if row.why == "":
			if not gates.has(p.def):
				gates[p.def] = _rule_why(w, fid, p.def, r.position)
			row.why = gates[p.def]
		if row.why != "":
			row.state = "no"
	_needs(w, fid, out.parts)
	var solid := {}
	var first := ""
	for row in out.parts:
		if row.state == "no" and first == "":
			first = row.why
		if row.state == "no":
			out.blocked += 1
		if not row.state in ["ready", "later"]:
			continue
		out.ready += 1
		_add(out, row.cost, row.seconds, row.power)
		var there := _on(units, Rect2i(row.cell, row.size))
		if row.state == "ready" and there != "":
			row.state = "later"
			row.why = there
		if Fortify.kind_of(row.def) != "gate":
			for c in Foot13.tiles_at(row.cell, row.size):
				solid[c] = true
	out.missing = w.can_afford(fid, out.cost)
	var lanes := _lanes_why(w, fid, g, pl, origin, solid)
	out.lanes_ok = lanes == ""
	out.why = _entrance_why(w, fid, template, origin + pl.middle)
	if out.why == "" and out.ready == 0:
		out.why = first if first != "" else "Leave at least one building in."
	if out.why == "":
		out.why = lanes
	return out


## What the game's own placement rule says about a building on ground that is free as far as the side knows, without the buildings it needs (see _needs).
static func _rule_why(w: SimWorld, fid: int, def: String, cell: Vector2i) -> String:
	var why := Construction.placement_error(w, fid, def, cell)
	return "" if why == TAKEN or _is_need(why) else why   # TAKEN here: by something the side has not seen, so it is not told


static func _is_need(why: String) -> bool:
	return why.begins_with("Requires a completed ")


## Buildings that need others: later when the template or a foundation will bring them, no when nothing does.
static func _needs(w: SimWorld, fid: int, parts: Array) -> void:
	var built := {}
	var coming := {}
	for b in w.buildings_of(fid):
		coming[String(b.def)] = true
		if bool(b.built):
			built[String(b.def)] = true
	var open: Array = parts.filter(func(row): return row.state == "ready")
	var again := true
	while again:
		again = false
		for row in open.duplicate():
			if (Content.building(row.def).get("requires", []) as Array).all(func(q): return coming.has(String(q))):
				coming[row.def] = true
				open.erase(row)
				again = true
	for row in parts:
		if row.state != "ready":
			continue
		for q in Content.building(row.def).get("requires", []):
			if built.has(String(q)):
				continue
			row.state = "no" if open.has(row) else "later"
			row.why = "Requires a completed %s first." % words(String(q))
			if row.state == "later" or not coming.has(String(q)):
				break


## Fills `out` with tile -> words for the units that stand still inside `area` and that side fid can see; its own work crews step aside and do not count.
static func _units_on(w: SimWorld, fid: int, area: Rect2i, out: Dictionary) -> void:
	for e in SimIndex.of(w, "unit"):
		var c := w.cell_of(e.pos)
		if not area.has_point(c) or bool(e.get("moving", false)) or not SimIndex.alive(w, e):
			continue
		var d := Content.unit(String(e.def))
		if e.has("garrisoned_in") or Elevation.is_air(e) or not Fog.entity_visible(w, fid, e) or int(e.owner) == fid and bool(d.get("can_build", false)):
			continue
		if not out.has(c):
			out[c] = ("The %s stands in the way: move it." if int(e.owner) == fid else "A %s stands in the way.") % d.get("name", e.def)


static func _on(units: Dictionary, r: Rect2i) -> String:
	if units.is_empty():
		return ""
	for c in Foot13.tiles_at(r.position, r.size):
		if units.has(c):
			return units[c]
	return ""


# ================================================================ sites
## The best places around a tile: [{origin, rot, score, blocked}], at most OFFERS. Fewest parts that cannot be built, then nearest, then the order they are looked
## at: rings outwards, each row by row, each place turned 0 to 3. A place whose roads are not open is not offered. A template that belongs around an entrance
## is tried on those within RING tiles. Pure.
static func sites(w: SimWorld, fid: int, template: String, around: Vector2i) -> Array:
	var out: Array = []
	if not _may(w, fid) or not CS7.TEMPLATES.has(template):
		return out
	var plans: Array = range(4).map(func(rot): return plan(template, rot))
	var longest: int = maxi(plans[0].size.x, plans[0].size.y) + 8   # the middle may lie outside
	var g := _ground(w, fid, Rect2i(around, Vector2i.ONE).grow(RING + longest + OUT + 1))
	var mine := _mine(w, fid)
	var found: Array = []
	for off in _places(w, fid, template, around):
		for rot in 4:
			if found.size() >= PLACES:
				break
			var pl: Dictionary = plans[rot]
			var origin: Vector2i = around + off - pl.middle
			var blocked := 0
			for p in pl.parts:
				var r := Rect2i(origin + p.at.position, p.at.size)
				if _worst(g, r) != OK or not _near(mine, r):
					blocked += 1
			found.append([blocked * 10000 + off.length_squared(), found.size(), origin, rot, blocked, pl])
	found.sort()   # score, then the order above
	var floods := 0
	for f in found:
		if out.size() >= OFFERS or floods >= FLOODS:
			break
		var pl: Dictionary = f[5]
		if f[4] >= pl.parts.size() or out.any(func(o): return o.rot == f[3] and maxi(absi(o.origin.x - f[2].x), absi(o.origin.y - f[2].y)) < APART):
			continue
		if pl.lanes.any(func(l): return not _worst(g, Rect2i(f[2] + l.position, l.size)) in [OK, ROAD, FOREST, ROUGH, WATER, LANDING]):
			continue   # cheap: something stands there
		floods += 1
		var c := check(w, fid, template, f[2], f[3], [])
		if c.why == "":
			out.append({"origin": f[2], "rot": f[3], "score": f[0], "blocked": c.blocked})
	return out


## How far from `around` the middle is tried, in order.
static func _places(w: SimWorld, fid: int, template: String, around: Vector2i) -> Array:
	var out: Array = []
	if bool(CS7.TEMPLATES[template].entrance):
		for b in w.buildings_of(fid, ENTRANCE):
			var off := Foot13.rect(b).get_center() - around
			if maxi(absi(off.x), absi(off.y)) <= RING:
				out.append(off)
		out.sort_custom(func(p, q): return p.length_squared() < q.length_squared() if p.length_squared() != q.length_squared() else [p.y, p.x] < [q.y, q.x])
		return out
	for ring in [0, 2, 4, 6, 8, 10]:   # every second tile, every fifth in the last ring: 97 places
		var step := 5 if ring == RING else 2
		for y in range(-ring, ring + 1, step):
			for x in range(-ring, ring + 1, step):
				if maxi(absi(x), absi(y)) == ring:
					out.append(Vector2i(x, y))
	return out


# ================================================================ orders
## Network13.validate_command for the template13_* orders: side and field types are checked, unit_ids holds only own live units (world._common_validate).
static func validate(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	if cmd.type == "template13_cancel":
		var ln := _line(w, fid, cmd.job_id)
		if ln.is_empty():
			return "That template is finished or gone."
		return "This template is cancelled already: the crews finish what they began." if ln.tpl13.has("stop") and not cmd.undo else ""
	if _crews(w, cmd.unit_ids).is_empty():
		return "Only work crews can build a template."
	if not CS7.TEMPLATES.has(cmd.template):
		return UNKNOWN
	var same := _same(w, fid, cmd)
	if not same.is_empty():
		return "" if same.tpl13.skip == _skip(cmd.skip) else "This template is being built here with other parts left out. Cancel it first to change it."
	return String(check(w, fid, cmd.template, cmd.origin, cmd.rot, cmd.skip).why)


static func apply(w: SimWorld, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	if cmd.type == "template13_cancel":
		_cancel(w, _line(w, fid, cmd.job_id), cmd.undo)
		return
	var crews := _crews(w, cmd.unit_ids)
	var same := _same(w, fid, cmd)
	if not same.is_empty():
		_attach(w, same, crews)
		return
	var c := check(w, fid, cmd.template, cmd.origin, cmd.rot, cmd.skip)
	var st := Fortify.state(w)
	var t := {"id": cmd.template, "name": CS7.TEMPLATES[cmd.template].name, "origin": cmd.origin, "rot": cmd.rot, "skip": _skip(cmd.skip), "cut": [], "undo_ids": [],
		"at": 0, "why": "", "kind": "", "told": "", "again": 0}
	var ln := {"id": int(st.next_line), "owner": fid, "segs": [], "next": 0, "builders": [], "started": [], KEY: t}
	for row in c.parts:
		if row.state == "no":
			t.cut.append([row.n, row.why])
		elif row.state != "skip":
			ln.segs.append([row.cell.x, row.cell.y, row.def, row.n, row.size.x, row.size.y])
	st.next_line = int(st.next_line) + 1
	st.lines.append(ln)
	_attach(w, ln, crews)
	w.emit("Template13Placed", {"owners": [fid], "job_id": ln.id, "template": t.id, "name": t.name, "origin": t.origin, "rot": t.rot, "parts": ln.segs.size(), "cost": c.cost})


static func _skip(raw: Array) -> Array:
	var out: Array = []
	for n in raw:
		if not out.has(n):
			out.append(n)
	out.sort()
	return out


static func _crews(w: SimWorld, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var e = w.entities.get(id)
		if e != null and e.kind == "unit" and not e.has("garrisoned_in") and bool(Content.unit(String(e.def)).get("can_build", false)) and not out.has(id):
			out.append(id)
	return out


static func _line(w: SimWorld, fid: int, job_id: int) -> Dictionary:
	for ln in w.sys_state.get("fortify", {}).get("lines", []):
		if int(ln.id) == job_id and int(ln.owner) == fid and ln.has(KEY):
			return ln
	return {}


## The running order for the same template on the same ground, turned the same way: new crews join it.
static func _same(w: SimWorld, fid: int, cmd: Dictionary) -> Dictionary:
	for ln in w.sys_state.get("fortify", {}).get("lines", []):
		if int(ln.owner) == fid and ln.has(KEY) and not ln.tpl13.has("stop") and ln.tpl13.id == cmd.template and ln.tpl13.origin == cmd.origin and ln.tpl13.rot == cmd.rot:
			return ln
	return {}


## Crews start on a line as Fortify._apply_build_line lets them: off the line they were on, and at rest unless they are at one of its foundations.
static func _attach(w: SimWorld, ln: Dictionary, ids: Array) -> void:
	for id in ids:
		var e: Dictionary = w.entities[id]
		var old = Fortify._line(w.sys_state.fortify, int(e.get("fort_line", -1)))
		if old != null and int(old.id) != int(ln.id):
			old.builders.erase(id)
		e.fort_line = int(ln.id)
		if not ln.builders.has(id):
			ln.builders.append(id)
		if e.order.type == "build" and ln.started.has(int(e.order.get("building_id", -1))):
			e.fort_bid = int(e.order.building_id)
		else:
			Construction.make_idle(e)
			e.fort_bid = -1
	ln.builders.sort()
	ln.tpl13.again = 0
	_say(w, ln, 0, "", "")


## Parts not begun are dropped. undo: the unfinished foundations go too, each by the game's own cancel order, so with its refund.
static func _cancel(w: SimWorld, ln: Dictionary, undo: bool) -> void:
	ln.segs.resize(int(ln.next))
	ln.tpl13.stop = true
	var left := 0
	for bid in ln.tpl13.undo_ids:
		var b = w.entities.get(bid)
		if b == null or b.kind != "building" or int(b.owner) != int(ln.owner) or bool(b.built):
			continue
		if undo:
			Construction.apply_command(w, {"type": "cancel_building", "issuer": int(ln.owner), "building_id": bid})
		else:
			left += 1
	if left > 0 and not ln.builders.is_empty():
		return   # the crews finish them; then Fortify ends the line
	for id in ln.builders:
		var e = w.entities.get(id)
		if e == null or int(e.get("fort_line", -1)) != int(ln.id):
			continue
		if e.order.type == "build" and int(e.order.get("building_id", -1)) == int(e.get("fort_bid", -1)):
			Construction.make_idle(e)
		Fortify._leave(e)
	var lines: Array = w.sys_state.fortify.lines
	for i in lines.size():
		if int(lines[i].id) == int(ln.id):
			lines.remove_at(i)
			break
	finished(w, ln)


# ================================================================ asked by Fortify
## Brings the next part that can be begun to segs[next] and gives true; true as well when nothing is left. False: the template waits, tpl13.why says for what.
static func pick(w: SimWorld, ln: Dictionary) -> bool:
	var t: Dictionary = ln.tpl13
	if w.tick < int(t.again):
		return false
	var segs: Array = ln.segs
	var fid := int(ln.owner)
	var units := {}
	var looked := false
	var landings := _landings(w, fid)   # an entrance or a breakout can be newer than the order
	var wait := []   # [n, kind, why] of the first part that has to wait
	var i := int(ln.next)
	while i < segs.size():
		var s: Array = segs[i]
		var r := _seg_rect(s)
		var why := Construction.placement_error(w, fid, String(s[2]), r.position)
		var kind := "need"
		if why == "" and landings.any(func(l): return l.intersects(r)):
			why = GROUND[LANDING]
		if _gone(why):
			segs.remove_at(i)
			t.cut.append([_n(s), why])
			w.emit("Template13Skipped", {"owners": [fid], "job_id": int(ln.id), "name": t.name, "n": _n(s), "words": words(String(s[2])), "why": why})
			continue
		if why == "":
			if not looked:
				looked = true
				_units_on(w, fid, _bounds(ln), units)
			why = _on(units, r)
			kind = "unit"
		if why == "":
			why = w.can_afford(fid, w.cost_of(fid, String(s[2])))
			if why != "":
				wait = [_n(s), "money", why]
				break
			segs.remove_at(i)
			segs.insert(int(ln.next), s)
			_say(w, ln, 0, "", "")
			return true
		if wait.is_empty():
			wait = [_n(s), kind, why]
		i += 1
	if wait.is_empty():
		_say(w, ln, 0, "", "")
		return true
	t.again = w.tick + RETRY
	_say(w, ln, wait[0], wait[1], wait[2])
	return false


## The ground is taken for good: the building or the deposit there, a landing, or the ground itself.
static func _gone(why: String) -> bool:
	return why == TAKEN or why == GROUND[DEPOSIT] or why == GROUND[LANDING] or why == GROUND[OUTSIDE] or why == GROUND[ROUGH] or why.begins_with("Cannot build ")


static func _bounds(ln: Dictionary) -> Rect2i:
	var out := _seg_rect(ln.segs[int(ln.next)])
	for i in range(int(ln.next) + 1, (ln.segs as Array).size()):
		out = out.merge(_seg_rect(ln.segs[i]))
	return out


## What the template waits for; reported once for each part and kind, not for every coin.
static func _say(w: SimWorld, ln: Dictionary, n: int, kind: String, why: String) -> void:
	var t: Dictionary = ln.tpl13
	t.at = n
	t.why = why
	t.kind = kind
	var told := "%d %s" % [n, kind] if why != "" else ""
	if told != t.told and why != "":
		w.emit("Template13Waits", {"owners": [int(ln.owner)], "job_id": int(ln.id), "name": t.name, "n": n, "kind": kind, "why": why})
	t.told = told


## A crew with nothing to begin lends a hand at the oldest foundation while the template waits for a building or a unit. For a price it stands ready.
static func help(w: SimWorld, ln: Dictionary, e: Dictionary) -> bool:
	if ln.tpl13.kind != "money":
		for bid in ln.started:
			var b = w.entities.get(int(bid))
			if b != null and b.kind == "building" and not bool(b.built):
				Fortify._assign(w, e, b)
				break
	return true   # it stays on the line


## A template without a crew: true = it stays, with words, until a crew is sent or the player cancels it.
static func crewless(w: SimWorld, ln: Dictionary) -> bool:
	var fid := int(ln.owner)
	if ln.tpl13.has("stop") or not w.factions.has(fid) or not bool(w.factions[fid].alive):
		return false
	if int(ln.next) >= (ln.segs as Array).size() and ln.started.is_empty():
		return false
	_say(w, ln, 0, "crew", NO_CREW)
	return true


## The line is over. built: what stands complete; lost: begun and gone or never completed; skipped: [[n, why]] of what could not be built.
static func finished(w: SimWorld, ln: Dictionary) -> void:
	var t: Dictionary = ln.tpl13
	var built := 0
	for bid in t.undo_ids:
		var b = w.entities.get(bid)
		if b != null and b.kind == "building" and int(b.owner) == int(ln.owner) and bool(b.built):
			built += 1
	w.emit("Template13Done", {"owners": [int(ln.owner)], "job_id": int(ln.id), "name": t.name, "built": built, "lost": t.undo_ids.size() - built,
		"skipped": t.cut.duplicate(true), "cancelled": t.has("stop")})


# ================================================================ the page
## The templates side fid is building: [{job_id, template, name, origin, rot, skip, crews, at, why, kind, built, parts [{n, def, words, cell, size, state, why}]}], oldest first.
## state: done | work (a foundation stands) | gone (begun, then destroyed or cancelled) | wait | no. Pure.
static func jobs(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not _may(w, fid):
		return out
	for ln in w.sys_state.get("fortify", {}).get("lines", []):
		if int(ln.owner) != fid or not ln.has(KEY):
			continue
		var t: Dictionary = ln.tpl13
		var job := {"job_id": int(ln.id), "template": t.id, "name": t.name, "origin": t.origin, "rot": t.rot, "skip": t.skip.duplicate(), "crews": ln.builders.size(),
			"at": t.at, "why": t.why, "kind": t.kind, "stopped": t.has("stop"), "built": 0, "parts": []}
		for i in ln.segs.size():
			var s: Array = ln.segs[i]
			var r := _seg_rect(s)
			var row := {"n": _n(s), "def": s[2], "words": words(s[2]), "cell": r.position, "size": r.size, "state": "wait", "why": t.why if t.at > 0 and _n(s) == t.at else ""}
			if i < int(ln.next):
				var b = w.entities.get(t.undo_ids[i])
				row.state = "gone" if b == null or b.kind != "building" or int(b.owner) != fid else "done" if bool(b.built) else "work"
				job.built += 1 if row.state == "done" else 0
			job.parts.append(row)
		for c in t.cut:
			if int(c[0]) > 0:
				job.parts.append(_cut_row(t, c))
		job.parts.sort_custom(func(a, b): return a.n < b.n)
		out.append(job)
	return out


static func _cut_row(t: Dictionary, c: Array) -> Dictionary:
	var p: Dictionary = plan(t.id, t.rot).parts[int(c[0]) - 1]
	return {"n": int(c[0]), "def": p.def, "words": words(p.def), "cell": t.origin + p.at.position, "size": p.at.size, "state": "no", "why": c[1]}
