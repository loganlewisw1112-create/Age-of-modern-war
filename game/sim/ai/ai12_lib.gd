extends RefCounted
## G12 close-out (ai12): small helpers shared by the computer player's G12 layer (tactical12.gd, strike12.gd,
## depth_ai12.gd, ops_ai12.gd). Fairness: only own units (U.own), the public map, w.visible_enemies(fid) and
## w.memory[fid]; every order goes through w.preview_command first and then w.submit, like a player's.

const U = preload("res://sim/ai/ai_util.gd")
const Terrain = preload("res://sim/terrain.gd")

const STAT_KEYS := ["pulled_back", "focus", "missions", "farms"]


static func bump(st: Dictionary, fid: int, what: String, n := 1) -> void:
	if not st.stats.has(fid):
		st.stats[fid] = {"pulled_back": 0, "focus": 0, "missions": 0, "farms": 0}
	st.stats[fid][what] = int(st.stats[fid].get(what, 0)) + n


## Checks the order the way the orders card does, then submits it. False (and nothing sent) when it would be refused.
static func order(w: SimWorld, st: Dictionary, fid: int, cmd: Dictionary) -> bool:
	cmd["issuer"] = fid
	if w.preview_command(cmd) != "":
		return false
	w.submit(cmd)
	bump(st, fid, "orders")
	return true


## Own live units for a list of ids, in the list's order.
static func own_list(w: SimWorld, fid: int, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var e = U.own(w, fid, int(id))
		if e != null and float(e.get("hp", 0.0)) > 0.0:
			out.append(e)
	return out


static func ids_of(units: Array) -> Array:
	var out: Array = []
	for e in units:
		out.append(int(e.id))
	return out


static func centroid(units: Array) -> Vector2:
	var c := Vector2.ZERO
	for e in units:
		c += e.pos as Vector2
	return c / maxf(1.0, float(units.size()))


static func hp_frac(e: Dictionary) -> float:
	return float(e.hp) / maxf(1.0, float(e.max_hp))


static func is_foot(e: Dictionary) -> bool:
	return String(Content.unit(String(e.def)).get("move_class", "foot")) == "foot"


static func order_type(e: Dictionary) -> String:
	return String((e.get("order", {}) as Dictionary).get("type", "idle"))


static func idle(e: Dictionary) -> bool:
	return order_type(e) == "idle" and not bool(e.get("moving", false))


## The ids of this side's launched wave (its own AI state), as a set.
static func wave_set(w: SimWorld, fid: int) -> Dictionary:
	var s := {}
	var ai: Dictionary = w.ai_state.get(fid, {})
	for id in ai.get("attack_group", []):
		s[int(id)] = true
	return s


## Map cell a point lies in, clamped onto the map.
static func cell(w: SimWorld, p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x), 0, int(w.map.w) - 1), clampi(floori(p.y), 0, int(w.map.h) - 1))


static func clamp_map(w: SimWorld, p: Vector2, margin := 3.0) -> Vector2:
	return p.clamp(Vector2(margin, margin), Vector2(float(w.map.w) - margin, float(w.map.h) - margin))


## Cover a foot soldier gets on this cell from the public map: 2 woods (cover and hidden from sight), 1 hill
## (light cover, sees further), 0 open. Buildings are added by cover_cells.
static func ground_cover(w: SimWorld, c: Vector2i) -> int:
	var t := w.terrain_at(c)
	if t == Terrain.FOREST:
		return 2
	if t == Terrain.HILL:
		return 1
	return 0


static func walkable(w: SimWorld, c: Vector2i) -> bool:
	if not w.in_bounds(c):
		return false
	var t := w.terrain_at(c)
	return t != Terrain.WATER and t != Terrain.DEEP and t != Terrain.RIDGE and t != Terrain.CLIFF \
		and t != Terrain.BUILDING and t != Terrain.CHASM


## Cells within r of p where a foot soldier is in cover, best first: woods, then next to one of its own buildings,
## then hills. Each entry is [cell centre, score].
## Ties are broken by distance and then by cell order, so the list is the same every run.
static func cover_cells(w: SimWorld, fid: int, p: Vector2, r: float) -> Array:
	var near_bld := {}
	var rects: Array = []
	for b in w.buildings_of(fid):
		if (b.pos as Vector2).distance_to(p) <= r + float(b.size) + 2.0:
			rects.append(Rect2(Vector2(Vector2i(b.cell)), Vector2(float(b.size), float(b.size))))
	for rc in rects:
		var g := (rc as Rect2).grow(0.9)
		for y in range(floori(g.position.y), ceili(g.end.y)):
			for x in range(floori(g.position.x), ceili(g.end.x)):
				var c := Vector2i(x, y)
				if not (rc as Rect2).has_point(Vector2(c) + Vector2(0.5, 0.5)):
					near_bld[c] = true
	var out: Array = []
	var x0 := floori(p.x - r)
	var y0 := floori(p.y - r)
	for y in range(y0, floori(p.y + r) + 1):
		for x in range(x0, floori(p.x + r) + 1):
			var c := Vector2i(x, y)
			var cc := Vector2(c) + Vector2(0.5, 0.5)
			var d := cc.distance_to(p)
			if d > r or not walkable(w, c):
				continue
			var s := 0.0
			var g := ground_cover(w, c)
			if g == 2:
				s = 3.0
			elif near_bld.has(c):
				s = 2.0
			elif g == 1:
				s = 1.0
			if s > 0.0:
				out.append([cc, s - d * 0.05, d, y * 100000 + x])
	out.sort_custom(func(a, b):
		if float(a[1]) != float(b[1]):
			return float(a[1]) > float(b[1])
		return int(a[3]) < int(b[3]))
	var res: Array = []
	for o in out:
		res.append([o[0], o[1]])
	return res


## True when the soldier stands in cover now (morale's own flag for woods and buildings, or a hill under it).
static func in_cover(w: SimWorld, e: Dictionary) -> bool:
	return bool(e.get("in_cover", false)) or ground_cover(w, w.cell_of(e.pos)) > 0
