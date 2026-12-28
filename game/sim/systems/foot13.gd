extends RefCounted
## G13 slice 8 (STK-01): the tiles of a building, for footprints that are not square (fact s8.footprint).
## Def:    `footprint: [w, h]` in tiles, w along world +x, h along world +y. A def without it is size x size, as before.
## Entity: `cell` = the top-left tile, `size` = the short side, `pos` = the centre of the whole footprint, and only for a
##         footprint that is not square `fp13: Vector2i(w, h)`. A square building has no fp13 and gives the same answers as
##         the old size x size loops everywhere (tests/test_strike_art13.gd walks every definition).
## `size` is the short side so that any system that still asks only for cell + size sees a square that lies inside the
## building and never tiles beside it. The camera turning (Q / E) changes nothing here: the footprint is fixed in the world.
## Pure functions, no state, safe on any thread. No class_name: preload by const.

const KEY := "fp13"
const CHUNK := 4   # marks(): the largest part of a footprint one contact mark stands for (smaller than the largest square building)


## Footprint of a definition in tiles.
static func of_def(d: Dictionary) -> Vector2i:
	var f = d.get("footprint")
	if f is Array and (f as Array).size() == 2:
		return Vector2i(int(f[0]), int(f[1]))
	var s := int(d.get("size", 1))
	return Vector2i(s, s)


## Footprint of a building entity (or of its snapshot copy) in tiles.
static func of(b: Dictionary) -> Vector2i:
	if b.has(KEY):
		return b[KEY]
	var s := int(b.get("size", 1))
	return Vector2i(s, s)


static func rect(b: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(b.cell), of(b))


static func rectf(b: Dictionary) -> Rect2:
	return Rect2(rect(b))


## Every tile of building b, row by row.
static func tiles(b: Dictionary) -> Array:
	return tiles_at(Vector2i(b.cell), of(b))


static func tiles_at(origin: Vector2i, wh: Vector2i) -> Array:
	var out := []
	for y in range(origin.y, origin.y + wh.y):
		for x in range(origin.x, origin.x + wh.x):
			out.append(Vector2i(x, y))
	return out


static func has_tile(b: Dictionary, c: Vector2i) -> bool:
	return rect(b).has_point(c)


## The footprint cut into squares that do not overlap, [[cell, size], ...]; the first is always [b.cell, b.size]. A square
## building is one square. For the callers that speak squares (Movement.on_footprint_changed and the native path finder).
static func squares(b: Dictionary) -> Array:
	var o := Vector2i(b.cell)
	var wh := of(b)
	if wh.x == wh.y:
		return [[o, wh.x]]   # also a size of 0 (bridge_span), as before
	var out := []
	while wh.x > 0 and wh.y > 0:
		var s := mini(wh.x, wh.y)
		out.append([o, s])
		if wh.x > wh.y:
			o.x += s
			wh.x -= s
		else:
			o.y += s
			wh.y -= s
	return out


static func overlaps(b: Dictionary, origin: Vector2i, wh: Vector2i) -> bool:
	return rect(b).intersects(Rect2i(origin, wh))


## The point of building b's footprint nearest to p (p itself inside).
static func nearest(p: Vector2, b: Dictionary) -> Vector2:
	var r := rectf(b)
	return Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))


## Distance from p to the edge of building b's footprint (0 inside).
static func dist(p: Vector2, b: Dictionary) -> float:
	return p.distance_to(nearest(p, b))


## Tiles of the ring `margin` tiles outside building b (row by row, as Construction.ring_cells).
static func ring(b: Dictionary, margin: int = 1) -> Array:
	var o := Vector2i(b.cell)
	var wh := of(b)
	var x1 := o.x + wh.x + margin - 1
	var y1 := o.y + wh.y + margin - 1
	var out := []
	for y in range(o.y - margin, y1 + 1):
		for x in range(o.x - margin, x1 + 1):
			if x == o.x - margin or x == x1 or y == o.y - margin or y == y1:
				out.append(Vector2i(x, y))
	return out


## Centres of the parts (CHUNK tiles at most) of a long footprint: one contact mark each (Tiers), so that the bucket size
## worked out from the G12 buildings holds for a longer one too.
static func marks(b: Dictionary) -> Array:
	var r := rect(b)
	var out := []
	for y in range(r.position.y, r.end.y, CHUNK):
		for x in range(r.position.x, r.end.x, CHUNK):
			out.append((Vector2(x, y) + Vector2(mini(x + CHUNK, r.end.x), mini(y + CHUNK, r.end.y))) * 0.5)
	return out


## Top-left tile for a footprint centred under point p (the build ghost); the old rule for a square one.
static func origin_at(d: Dictionary, p: Vector2) -> Vector2i:
	var wh := of_def(d)
	return Vector2i(floori(p.x - wh.x * 0.5 + 0.5), floori(p.y - wh.y * 0.5 + 0.5))


## Called by SimWorld.spawn_building on the new entity: a footprint that is not square gets its fp13, short side, centre and rally.
static func on_spawn(b: Dictionary, d: Dictionary) -> void:
	var wh := of_def(d)
	if wh.x == wh.y:
		return
	b[KEY] = wh
	b.size = mini(wh.x, wh.y)
	b.pos = Vector2(b.cell) + Vector2(wh) * 0.5
	b.rally = Vector2(b.cell) + Vector2(wh.x * 0.5, wh.y + 1.0)
