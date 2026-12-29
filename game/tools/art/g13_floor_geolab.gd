extends "res://tools/art/g13_geo_kit.gd"
## G13 RES-03-R - GEOLOGY + MATERIALS LAB, the first add-on lab. Layout v1: docs/g13/lab/layout_geolab_v1.json (tools/art/
## g13_geolab_layout.py). Local tiles: x 0 = the east edge of the main lab hall (world x 80 m), y as in the hall. The bay is
## 10 x 5 tiles (40 x 20 m) at tile (1, 2); all machine positions below are metres inside the bay, so the same functions draw it
## in any of the four equal bays. Research, sources and numbers: docs/g13/lab/GEOLAB.md.
##
## LOOP (18 s; PH 0..1)
##   core store    stacker takes a tray (.00-.08), lowers it to the roller table (.08-.30), the tray rolls under the scan arch
##                 (.32-.42), is scanned (.42-.62), rolls back (.62-.70) and goes home (.72-.98)
##   core saw      carriage feeds a core half past the wet blade, back empty; twice a loop
##   furnace       door up .20-.26, the arm lifts the glowing crucible to the cooling table .26-.44, door down .46-.52,
##                 the crucible fades and goes back cold .70-.92
##   press         crosshead comes down on the block, it cracks and sheds chips, crosshead lifts; each frame once a loop, half a loop apart
##   sealed cart   one rides in from the main lab to the suite dock while the other rides out; 36 m each, 2 m/s
##   plant         fan turns, bag filter pulses one row after another, dust falls into the drum
const BW := 10
const BD := 5
static var BX := 1
static var BY := 2

const FLOOR_LAB := Color8(150, 158, 160)
const FLOOR_WET := Color8(92, 122, 132)
const FLOOR_HOT := Color8(126, 104, 92)
const FLOOR_SEAL := Color8(190, 198, 200)
const MACH := Color8(84, 124, 128)        # lab machines: grey-teal
const MACH_D := Color8(52, 78, 84)
const HOT := Color8(255, 150, 40)
const DUCT := Color8(168, 176, 178)
const VAULT := Color8(70, 92, 112)
const CORES := [Color8(120, 118, 112), Color8(168, 142, 104), Color8(98, 92, 88), Color8(196, 190, 172), Color8(150, 92, 66), Color8(86, 100, 96)]
const LOOK_GEO := {"suit": Color8(236, 150, 44), "trousers": NAVY, "head": "hardhat", "hat": Color8(244, 244, 236), "boot": Color8(24, 24, 28), "glove": Color8(240, 200, 60)}
const LOOK_SUIT := {"suit": Color8(70, 130, 214), "trousers": Color8(70, 130, 214), "head": "cap", "hat": Color8(120, 176, 236), "boot": Color8(220, 200, 60), "glove": Color8(220, 200, 60)}


static func X(m: float) -> float:
	return BX + m / 4.0


static func Y(m: float) -> float:
	return BY + m / 4.0


static func b(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> void:
	bx(pt, X(x0), X(x1), Y(y0), Y(y1), z0, z1, col)


static func v3(x: float, y: float, z: float) -> Vector3:
	return Vector3(X(x), Y(y), z)


static func scene() -> Dictionary:
	var paint: Array = []
	paint += rect_segs(X(16.2), Y(6.6), X(19.8), Y(20.0), PAINT_DIM, 0.3)
	var blue := Color(0.35, 0.6, 0.95, 0.7)
	paint += LB._pl([Vector2(0.0, 7.98), Vector2(X(18.9), 7.98), Vector2(X(18.9), Y(8.3)), Vector2(X(30.6), Y(8.3)), Vector2(X(30.6), Y(13.6))], blue)
	paint += LB._pl([Vector2(X(30.6), Y(8.3)), Vector2(X(30.6), Y(6.8)), Vector2(X(17.1), Y(6.8)), Vector2(X(17.1), 7.64), Vector2(0.0, 7.64)], blue)
	paint += hatch_segs(X(23.0), Y(9.0), X(29.0), Y(19.4), Color(0.86, 0.68, 0.24, 0.16), 0.5)
	return {"name": "geolab", "canvas": [1800, 960], "org": [560, 230], "ground": _ground, "paint": paint, "hall": _hall_geo, "sign": Vector2(1.35, 2.35),
		"machines": [{"at": [X(9.0), Y(9.0)]}, {"at": [X(12.0), Y(3.4)]}, {"at": [X(22.5), Y(3.4)]}, {"at": [X(26.0), Y(14.0)]}, {"at": [X(36.0), Y(13.0)]}, {"at": [X(5.5), Y(16.0)]}],
		"lamps": [[X(6.5), Y(7.5)], [X(17.8), Y(4.0)], [X(27.5), Y(7.5)], [X(18.0), Y(15.0)], [X(30.5), Y(17.0)], [3.0, 8.0]]}


# ------------------------------------------------------------------ the strip in the game: four bays, each at its own place
## Bays 0 and 1 lie north of the corridor, 2 and 3 south of it. The same machines stand in all four. Bay 0 has the high back walls of the sheet; a wall that
## would hide a bay behind it is cut down to 1.1 m like every inner wall (the west wall of 1, 2 and 3, the north wall of 2 and 3). 2 and 3 have their door in the north wall.
## Used by tools/art/g13_s6_rooms.gd. PART: "all" = corridor and bay, "corridor" = only the corridor (what the bay's layers leave out).
const AT := [[1, 2], [12, 2], [1, 9], [12, 9]]
const PHASE := [0, 12, 37, 61]      # pictures of the loop of 108 each bay runs ahead: with all four at work carts pass side by side with 0.3 m, one behind the other with 2 m
const CART_V := 8.1                 # tiles in a loop: 1.8 m/s
const DARK := -4.0                  # where the main lab's floor has faded away in this picture: the carts come out of the dark and go back into it
const LANE_IN := 8.02
const LANE_OUT := 7.64
static var SLOT := -1               # -1 = the design sheet's own picture
static var PART := "all"
static var CARTS := true
static var ROCK := false            # the bay is not built: its door's place in the corridor wall is closed
static var DOOR := 1.0              # the tunnel's door: 1 up, 0 down
static var LONG := 8.0              # the corridor's end (3 = the stub before the first lab)


static func low_n() -> bool:
	return SLOT > 1


static func low_w() -> bool:
	return SLOT > 0


static func bay_scene(slot: int) -> Dictionary:
	SLOT = slot
	BX = AT[slot][0]
	BY = AT[slot][1]
	LONG = 19.0 if BX > 1 else 8.0
	var paint: Array = []
	var blue := Color(0.35, 0.6, 0.95, 0.7)
	if low_n():
		paint += rect_segs(X(16.2), Y(0.2), X(18.7), Y(6.4), PAINT_DIM, 0.3)
	else:
		paint += rect_segs(X(16.2), Y(6.6), X(19.8), Y(20.0), PAINT_DIM, 0.3)
	for lane in [cart_in(), cart_out()]:
		var l: Array = (lane as Array).filter(func(q): return q.x > float(BX) and q.y > float(BY) and q.y < float(BY + BD))
		var door := Vector2((l[0] if lane[0].x < 0.0 else l[l.size() - 1]).x, float(BY) if low_n() else float(BY + BD) - 0.02)
		paint += LB._pl(([door] + l) if lane[0].x < 0.0 else (l + [door]), blue)
	paint += hatch_segs(X(23.0), Y(9.0), X(29.0), Y(19.4), Color(0.86, 0.68, 0.24, 0.16), 0.5)
	return {"name": "geolab%d" % slot, "canvas": [1800, 960], "org": [560, 230], "ground": _bay_ground, "paint": paint, "hall": _bay_hall, "sign": Vector2(BX + 0.35, BY + 0.35),
		"machines": [{"at": [X(9.0), Y(9.0)]}, {"at": [X(12.0), Y(3.4)]}, {"at": [X(22.5), Y(3.4)]}, {"at": [X(26.0), Y(14.0)]}, {"at": [X(36.0), Y(13.0)]}, {"at": [X(5.5), Y(16.0)]}],
		"lamps": [[X(6.5), Y(7.5)], [X(17.8), Y(4.0)], [X(27.5), Y(7.5)], [X(18.0), Y(15.0)], [X(30.5), Y(17.0)]]}


## The picture box in pixels round tile (0, 0), sides on multiples of 16 so that the four bays share their tiles. A bay's box holds the bay alone: its carts are
## pictures of their own (cart_list), "way" is the box they move in.
static func box(kind: String) -> Rect2i:
	match kind:
		"strip":
			return Rect2i(-528, -160, 1504, 816)
		"corridor":
			return Rect2i(-320, 48, 752, 432)
		"0":
			return Rect2i(-224, -176, 736, 480)
		"1":
			return Rect2i(144, 0, 720, 480)
		"2":
			return Rect2i(-432, 48, 512, 368)
		"way":
			return Rect2i(-448, -48, 1120, 640)
	return Rect2i(-80, 224, 512, 368)


static func cart_in() -> Array:
	if low_n():
		return [Vector2(DARK, LANE_IN), Vector2(X(16.7), LANE_IN), Vector2(X(16.7), Y(8.3)), Vector2(X(30.6), Y(8.3)), Vector2(X(30.6), Y(13.6))]
	return [Vector2(DARK, LANE_IN), Vector2(X(18.9), LANE_IN), Vector2(X(18.9), Y(8.3)), Vector2(X(30.6), Y(8.3)), Vector2(X(30.6), Y(13.6))]


static func cart_out() -> Array:
	if low_n():
		return [Vector2(X(30.6), Y(13.6)), Vector2(X(30.6), Y(6.8)), Vector2(X(18.25), Y(6.8)), Vector2(X(18.25), LANE_OUT), Vector2(DARK, LANE_OUT)]
	return [Vector2(X(30.6), Y(13.6)), Vector2(X(30.6), Y(6.8)), Vector2(X(17.1), Y(6.8)), Vector2(X(17.1), LANE_OUT), Vector2(DARK, LANE_OUT)]


## Full boxes come in, one in every loop (at .92), the hatch takes the box in (.94 to .985), the empty cart leaves at .08 and rides out again.
static func bay_carts(S: Array) -> void:
	for c in cart_list(PH):
		if c.kind == "box":
			sealed_box(S, M.sub(_T, w(Vector3(c.p.x, c.p.y, 0.0)), c.yaw))
		else:
			sealed_cart(S, c.p.x, c.p.y, c.yaw, c.kind == "full")


static func _length(way: Array) -> float:
	var out := 0.0
	for i in way.size() - 1:
		out += (way[i] as Vector2).distance_to(way[i + 1])
	return out


## The bay's carts at a moment of the loop: [{p: tile, yaw, kind: "full", "empty" or "box" (the box alone, on its way into the hatch)}].
static func cart_list(ph: float) -> Array:
	var out: Array = []
	var way := cart_in()
	var all := _length(way)
	for j in range(ceili(all / CART_V) + 1, -1, -1):
		var s := all - CART_V * maxf(0.0, 0.92 - ph + j)
		if s > 0.0:
			var a := along(way, s / all)
			out.append({"p": a.p, "yaw": float(a.yaw), "kind": "full" if j > 0 or ph < 0.94 else "empty"})
	if ph >= 0.94 and ph < 0.985:
		out.append({"p": Vector2(X(30.6 + 1.8 * (ph - 0.94) / 0.045), Y(13.6)), "yaw": PI / 2.0, "kind": "box"})
	way = cart_out()
	all = _length(way)
	for j in ceili(all / CART_V) + 1:
		var s := CART_V * maxf(0.0, ph - 0.08 + j)
		if s < all:
			var b2 := along(way, s / all)
			var back: bool = (b2.p as Vector2).x > X(30.0) and (b2.p as Vector2).y > Y(6.9)      # it leaves the hatch backwards, as far as the first corner
			out.append({"p": b2.p, "yaw": PI / 2.0 if back else float(b2.yaw), "kind": "empty"})
	return out


## Concrete floor cut to a rectangle that does not lie on whole tiles.
static func floor_cut(img: Image, x0: float, x1: float, y0: float, y1: float) -> void:
	for ty in range(floori(y0), ceili(y1)):
		for tx in range(floori(x0), ceili(x1)):
			var t := _tile("conc", tx - BX + 1, ty - BY + 2)
			var o := iso(tx, ty) - Vector2(32, 0)
			for py in t.get_height():
				for px in t.get_width():
					var c := t.get_pixel(px, py)
					if c.a < 0.5:
						continue
					var u := (float(px) + 0.5 - 32.0) / 32.0
					var v := (float(py) + 0.5) / 16.0
					var x := tx + (v + u) * 0.5
					var y := ty + (v - u) * 0.5
					if x >= x0 and x < x1 and y >= y0 and y < y1:
						img.set_pixelv(Vector2i(o) + Vector2i(px, py), c)


static func _corridor_ground(img: Image) -> void:
	floor_tiles(img, 0, LONG, 7.5, 8.5)
	var blue := Color(0.35, 0.6, 0.95, 0.7)
	if LONG > 3.0:
		_paint(img, LB._pl([Vector2(0.0, LANE_IN), Vector2(LONG - 1.9, LANE_IN)], blue) + LB._pl([Vector2(LONG - 1.9, LANE_OUT), Vector2(0.0, LANE_OUT)], blue))


## The rock over the bay's high back walls. It lies outside the lab: the lab's lights and a power cut do not touch it (g13_s6_rooms.gd _shot).
static func _bay_rock(img: Image) -> void:
	if SLOT == 0:
		rock_back(img, -1, BX + BW + 1, BY)
	elif SLOT == 1:      # bay 0's rock runs on into this one's: no fade between them
		for y in range(BY - 7, BY):
			for x in range(BX - 3, BX + BW + 1):
				rock_tile(img, x, y, WH, 0.78, clampf(1.05 - float(BY - y) * 0.15, 0.0, 1.0) * clampf(float(BX + BW + 1 - x) / 3.0, 0.0, 1.0))


static func _bay_ground(img: Image) -> void:
	_corridor_ground(img)
	if PART == "corridor" or ROCK:
		return
	_bay_rock(img)
	if BSTAGE == 1:
		for y in range(BY, BY + BD):
			for x in range(BX, BX + BW):
				_blit(img, _tile("rock", x - BX + 1, y - BY + 2), iso(x, y) - Vector2(32, 0), Color(0.92, 0.92, 0.92, 1.0))
	else:
		for y in range(BY, BY + BD):
			for x in range(BX, BX + BW):
				_blit(img, _tile("conc", x - BX + 1, y - BY + 2), iso(x, y) - Vector2(32, 0), Color.WHITE)
		if not low_n():
			if not low_w():
				_sprite(img, "wall_corner", Vector2(BX, BY))
			for x in range(BX, BX + BW):
				_sprite(img, "wall_x_" + _wall_deco(x - BX + 1), Vector2(x, BY))
		if not low_w():
			for y in range(BY, BY + BD):
				_sprite(img, "wall_y_" + _wall_deco(y - BY + 5), Vector2(BX, y))
	if low_n():
		floor_cut(img, X(16.0), X(20.0), 8.5, 9.0)
	else:
		floor_cut(img, X(16.0), X(20.0), 7.0, 7.5)


## The corridor with its cut walls; a gap at every door's place (a bay that is not built closes it with its look "rock").
static func corridor(S: Array) -> void:
	var pt := M.part(S, 0)
	var con := Color8(136, 138, 130)
	var cuts: Array = [0.0, LONG + 0.06]
	if LONG > 3.0:
		cuts = [0.0, 4.95, 6.05, LONG + 0.06] if LONG < 9.0 else [0.0, 4.95, 6.05, 15.95, 17.05, LONG + 0.06]
	for i in range(0, cuts.size(), 2):
		bx(pt, cuts[i], cuts[i + 1], 7.44, 7.5, 0.0, 1.1, con)
		bx(pt, cuts[i], cuts[i + 1], 8.5, 8.56, 0.0, 1.1, con)
	bx(pt, LONG, LONG + 0.06, 7.5, 8.5, 0.0, 2.6, con.darkened(0.15))
	_portal(S, "x", 0.55, 7.5, 8.5, DOOR)


static func bay_shell(S: Array) -> void:
	var pt := M.part(S, 0)
	var con := Color8(136, 138, 130)
	if ROCK:
		bx(pt, X(15.8), X(20.2), 8.5 if low_n() else 7.44, 8.56 if low_n() else 7.5, 0.0, 1.1, con)
		return
	var y1 := float(BY + BD)
	if BSTAGE >= 2:
		var gap := float(BY) - 0.06 if low_n() else y1
		bx(pt, X(0.0), X(15.8), gap, gap + 0.06, 0.0, 1.1, con)
		bx(pt, X(20.2), X(40.0), gap, gap + 0.06, 0.0, 1.1, con)
		if low_n():
			bx(pt, X(0.0), X(40.0), y1, y1 + 0.06, 0.0, 1.1, con)
		bx(pt, X(40.0), X(40.0) + 0.06, float(BY) - (0.06 if low_n() else 0.0), y1 + 0.06, 0.0, 1.1, con)
		if low_w():
			bx(pt, X(0.0) - 0.06, X(0.0), float(BY) - (0.06 if low_n() else 0.0), y1 + 0.06, 0.0, 1.1, con)
	_portal(S, "y", 8.75 if low_n() else 7.25, X(16.0), X(20.0), 1.0 if BSTAGE < 4 or WRECK or LSTATE == "work" else 0.0)


static func _bay_hall(S: Array) -> void:
	REC_SRC = "shell"
	corridor(S)
	if PART == "corridor":
		return
	bay_shell(S)
	if not ROCK:
		_bay_inside(S)


static func corridor_scene() -> Dictionary:
	SLOT = 0
	return {"name": "corridor", "canvas": [1800, 960], "org": [560, 230], "ground": _corridor_ground, "paint": [], "hall": corridor, "machines": [], "lamps": [[3.0, 8.0], [10.5, 8.0], [18.0, 8.0]]}


static func strip_scene() -> Dictionary:
	return {"name": "strip", "canvas": [1800, 960], "org": [560, 230], "ground": _strip_ground, "paint": [], "hall": func(_S: Array) -> void: pass, "machines": [], "lamps": []}


## The rock before anything is dug, cut level with the floors, with the survey lines of the four bays and the corridor; the main lab's hall runs on to the west.
static func _strip_ground(img: Image) -> void:
	for y in range(-6, 16):
		for x in range(-4, 24):
			if x < 0 and y >= 1 and y < 14:
				continue
			var a := clampf(minf(minf(float(24 - x) / 3.0, float(16 - y) / 3.0), minf(float(y + 7) / 4.0, float(x + 5) / 4.0)), 0.0, 1.0)
			rock_tile(img, x, y, 0.0, 0.5, a)
	floor_tiles(img, -4, -3, 3, 12, 0.5, 0.25)
	floor_tiles(img, -3, -2, 2, 13, 0.62, 0.5)
	floor_tiles(img, -2, -1, 1, 14, 0.8, 0.8)
	floor_tiles(img, -1, 0, 1, 14, 0.95)
	var ghost := Color(0.86, 0.68, 0.24, 0.32)
	var g: Array = rect_segs(0, 7.5, 19, 8.5, ghost, 0.4)
	for q in AT:
		g += rect_segs(q[0], q[1], q[0] + BW, q[1] + BD, ghost, 0.4)
	_paint(img, g)


# ------------------------------------------------------------------ rock, tunnel, corridor and bay
static func _ground(img: Image) -> void:
	var dig := BSTAGE == 1
	for y in range(-6, BY):                                # east of the bay the rock is cut level right through
		for x in range(BX + BW - 1, 24):
			rock_tile(img, x, y, 0.0, 0.5, clampf(minf(float(24 - x) / 3.0, float(y + 7) / 4.0), 0.0, 1.0) * clampf(float(x - 9) / 2.0, 0.0, 1.0))
	rock_back(img, -1, BX + BW + 1, BY)
	floor_tiles(img, -4, -3, 3, 12, 0.5, 0.25)          # the main lab hall runs on to the west
	floor_tiles(img, -3, -2, 2, 13, 0.62, 0.5)
	floor_tiles(img, -2, -1, 1, 14, 0.8, 0.8)
	floor_tiles(img, -1, 0, 1, 14, 0.95)
	for y in range(BY, 16):                                # rock cut level with the floors, darker than any floor
		for x in range(0, 24):
			var in_bay := x >= BX and x < BX + BW and y < BY + BD
			if in_bay:
				continue
			var a := clampf(minf(minf(float(24 - x) / 3.0, float(16 - y) / 3.0), 1.0), 0.0, 1.0)
			rock_tile(img, x, y, 0.0, 0.5, a)
	floor_tiles(img, 0, 8, 7.5, 8.5)                       # tunnel and corridor as far as the lab's own door
	if dig:
		for y in range(BY, BY + BD):
			for x in range(BX, BX + BW):
				rock_tile(img, x, y, 0.0, 0.92)
	else:
		floor_tiles(img, BX, BX + BW, BY, BY + BD)
		back_walls(img, BX, BX + BW, BY, BY + BD)
	floor_tiles(img, X(16.0), X(20.0), 7.0, 7.5)           # the bay door's sill
	var ghost := Color(0.86, 0.68, 0.24, 0.32)              # the three free bays, surveyed and not dug
	_paint(img, rect_segs(12, 2, 22, 7, ghost, 0.4) + rect_segs(1, 9, 11, 14, ghost, 0.4) + rect_segs(12, 9, 22, 14, ghost, 0.4) + rect_segs(8, 7.5, 22, 8.5, ghost, 0.4))


## Cut walls of the corridor and the bay (1.1 m, as every inner wall of the lab floor), and the two doors.
static func shell(S: Array) -> void:
	var pt := M.part(S, 0)
	var con := Color8(136, 138, 130)
	for r in [[0.0, X(15.8), 7.44, 7.5], [X(20.2), 8.06, 7.44, 7.5], [0.0, 8.06, 8.5, 8.56]]:
		bx(pt, r[0], r[1], r[2], r[3], 0.0, 1.1, con)
	bx(pt, 8.0, 8.06, 7.5, 8.5, 0.0, 2.6, con.darkened(0.15))   # the corridor's end, shut off until the next bay is dug
	if BSTAGE >= 2:
		bx(pt, X(0.0), X(15.8), 7.0, 7.06, 0.0, 1.1, con)
		bx(pt, X(20.2), X(40.0), 7.0, 7.06, 0.0, 1.1, con)
		bx(pt, X(40.0), X(40.0) + 0.06, float(BY), 7.06, 0.0, 1.1, con)
	var gone := WRECK
	# tunnel bay door (faces the main lab): a frame 4 m wide and 4.4 m high; the slab hangs in the frame head and drops
	var open := 0.0 if LSTATE in ["damaged", "power"] or gone else 1.0
	_portal(S, "x", 0.55, 7.5, 8.5, open)
	_portal(S, "y", 7.25, X(16.0), X(20.0), 1.0 if BSTAGE < 4 or gone or LSTATE == "work" else 0.0)


## Door frame across a passage: posts, head beam with drum, guide rails, armoured slab at height open (0 shut .. 1 up).
static func _portal(S: Array, ax: String, p: float, a0: float, a1: float, open: float) -> void:
	var pt := M.part(S, 1)
	var q := func(u0: float, u1: float, d0: float, d1: float, z0: float, z1: float, col: Color) -> void:
		if ax == "x":
			bx(pt, p + d0, p + d1, u0, u1, z0, z1, col)
		else:
			bx(pt, u0, u1, p + d0, p + d1, z0, z1, col)
	for u in [a0, a1 - 0.08]:
		q.call(u, u + 0.08, -0.09, 0.09, 0.0, 4.3, STEEL_D)
	q.call(a0, a1, -0.07, 0.07, 4.0, 4.6, STEEL_D)
	var slab := 0.35 + 0.0
	var zb := 3.1 * open
	q.call(a0 + 0.08, a1 - 0.08, -0.03, 0.03, zb, minf(zb + 3.9, 4.0 + 0.6 * open), Color8(96, 106, 110) if open < 0.5 else Color8(112, 122, 124))
	if ax == "x":
		haz(pt, Vector3(p + 0.031, a0 + 0.08, zb + slab), Vector3(p + 0.031, a1 - 0.08, zb + slab), 12, Vector3(1, 0, 0))
		haz(pt, Vector3(p + 0.031, a0 + 0.08, zb + slab - 0.12), Vector3(p + 0.031, a1 - 0.08, zb + slab - 0.12), 12, Vector3(1, 0, 0))
	else:
		haz(pt, Vector3(a0 + 0.08, p + 0.031, zb + slab), Vector3(a1 - 0.08, p + 0.031, zb + slab), 12, Vector3(0, 1, 0))
		haz(pt, Vector3(a0 + 0.08, p + 0.031, zb + slab - 0.12), Vector3(a1 - 0.08, p + 0.031, zb + slab - 0.12), 12, Vector3(0, 1, 0))
	q.call(a1 - 0.07, a1 - 0.01, 0.09, 0.12, 3.4, 3.8, lc(Color8(90, 230, 110)) if open > 0.5 else Color8(240, 60, 40))


static func pad(S: Array, x0: float, x1: float, y0: float, y1: float, col: Color) -> void:
	if BSTAGE < 2:
		return
	var gm := M.part(S, -1)
	pg(gm, [v3(x0, y0, 0.01), v3(x1, y0, 0.01), v3(x1, y1, 0.01), v3(x0, y1, 0.01)], col)


static func _hall_geo(S: Array) -> void:
	REC_SRC = "shell"
	shell(S)
	_bay_inside(S)


static func _bay_inside(S: Array) -> void:
	if BSTAGE == 1:
		dig_scene(S)
		return
	for f in [["core", core_store], ["saw", cutting_room], ["furnace", furnace_room], ["plant", plant], ["scope", microscope_room], ["press", press_hall], ["suite", suite]]:
		REC_SRC = f[0]
		(f[1] as Callable).call(S)
	if BSTAGE < 4:
		REC_SRC = "fit"
		fit_scene(S)
		return
	REC_SRC = "carts"
	if LSTATE == "work" and not WRECK:
		if SLOT < 0:
			carts(S)
		elif CARTS:
			bay_carts(S)
	if LSTATE == "damaged" and not WRECK:
		damage(S)
	if WRECK:
		wreck(S)
	if LSTATE == "work" and not WRECK and (CREW.is_empty() or CREW.has(true)):
		staff_geo(S)
		labels_geo()


static func labels_geo() -> void:
	for l in [[1, 2.0, 5.0, 5.2, "CORE STORE FOR 72 CRATES OF TRAYS - TRAY STACKER"], [2, 9.0, 10.0, 2.0, "LOGGING TABLE - SCAN ARCH"], [3, 12.0, 2.0, 2.4, "CORE SAW + LAPPING MACHINE + POLISHER (THIN SECTIONS)"],
			[4, 21.0, 2.0, 2.8, "BOX FURNACES TO 1700 C - CHARGING ARM - COOLING TABLE"], [5, 35.0, 2.0, 5.4, "FUME + DUST PLANT - BAG FILTER + SCRUBBER + DOUBLE FILTER + FAN"],
			[6, 6.0, 16.5, 2.0, "MICROSCOPE ROOM - POLARISED LIGHT ON THE SCREENS"], [7, 25.5, 12.0, 4.4, "TWO LOAD FRAMES - ROCK STRENGTH"],
			[8, 36.0, 12.5, 2.6, "SEALED SAMPLE SUITE - GLOVE BOXES + VAULT + OWN EXHAUST"], [9, 18.0, 20.6, 4.6, "BAY DOOR"], [10, -2.6, 23.2, 4.8, "TUNNEL AND DOOR TO THE MAIN LAB"]]:
		mark(l[0], X(l[1]), Y(l[2]), l[3], l[4])


# ------------------------------------------------------------------ 1 core store and logging
static func tray(pt: Dictionary, x: float, y: float, z: float, seed: int, along_x := false) -> void:
	var hx := 0.55 if along_x else 0.5
	var hy := 0.5 if along_x else 0.55
	b(pt, x - hx, x + hx, y - hy, y + hy, z, z + 0.14, Color8(196, 188, 160))
	for i in 4:
		var c: Color = CORES[ST.hs(seed, i, 4) % CORES.size()]
		if along_x:
			b(pt, x - hx + 0.05, x + hx - 0.05, y - 0.4 + 0.22 * i, y - 0.26 + 0.22 * i, z + 0.14, z + 0.24, c)
		else:
			b(pt, x - 0.4 + 0.22 * i, x - 0.26 + 0.22 * i, y - hy + 0.05, y + hy - 0.05, z + 0.14, z + 0.24, c)


static func core_store(S: Array) -> void:
	pad(S, 0.6, 5.0, 1.0, 11.0, Color8(112, 116, 114))
	var pt := M.part(S, 1)
	var up := Color8(58, 96, 150)
	for i in 5:      # rack uprights every 2.5 m
		var y := 1.05 + 2.45 * i
		for x in [0.65, 2.85]:
			b(pt, x, x + 0.1, y, y + 0.1, 0.0, 5.1, up)
	var lv := 9 if BSTAGE >= 3 else 4
	for k in lv:
		var z := 0.45 + 0.5 * k
		b(pt, 0.62, 2.95, 1.05, 10.95, z - 0.07, z, Color8(150, 84, 34))
		if BSTAGE < 4:
			continue
		for i in 8:   # one pallet-wide tray place: the tray's end faces the aisle, core ends show in it
			var y0 := 1.2 + 1.22 * i
			if WRECK and ST.hs(k, i, 2) % 3 > 0:
				continue
			if k == 5 and i == 2 and (PH > 0.05 and PH < 0.96) and LSTATE == "work":
				continue      # this tray is out
			var c: Color = Color8(196, 188, 160)
			b(pt, 0.8, 2.9, y0, y0 + 1.06, z, z + 0.3, c)
			for q in 4:
				var cc: Color = CORES[ST.hs(k * 9 + i, q, 4) % CORES.size()]
				pg(pt, [v3(2.905, y0 + 0.08 + 0.25 * q, z + 0.07), v3(2.905, y0 + 0.24 + 0.25 * q, z + 0.07), v3(2.905, y0 + 0.24 + 0.25 * q, z + 0.25), v3(2.905, y0 + 0.08 + 0.25 * q, z + 0.25)], cc, Vector3(1, 0, 0))
	if BSTAGE < 3 or WRECK:
		return
	# the stacker: floor rail, mast, carriage with telescopic fork
	var gm := M.part(S, -0.5)
	for x in [3.8, 4.4]:
		ln(gm, v3(x, 1.0, 0.03), v3(x, 11.0, 0.03), STEEL_L, Vector3(0, 0, 1))
	var y := 4.2
	var z := 3.0
	var reach := 0.0      # -1 into the rack .. +1 over the table
	var has := false
	if moving():
		y = trk([[0.0, 4.2], [0.08, 4.2], [0.22, 10.0], [0.32, 10.0], [0.72, 10.0], [0.78, 10.0], [0.92, 4.2], [1.0, 4.2]])
		z = trk([[0.0, 3.0], [0.1, 3.2], [0.24, 1.15], [0.30, 0.95], [0.72, 0.95], [0.76, 1.15], [0.92, 3.2], [1.0, 3.0]])
		reach = trk([[0.0, -1.0], [0.07, 0.0], [0.24, 0.0], [0.29, 1.0], [0.33, 0.0], [0.70, 0.0], [0.73, 1.0], [0.78, 0.0], [0.93, 0.0], [0.98, -1.0], [1.0, -1.0]])
		has = PH < 0.295 or PH > 0.725
	var q := M.part(S, 1)
	b(q, 3.5, 4.7, y - 0.7, y + 0.7, 0.1, 0.45, YEL)
	for s in [-0.62, 0.62]:
		b(q, 3.95, 4.2, y + s - 0.08, y + s + 0.08, 0.45, 5.2, YEL)
	b(q, 3.95, 4.2, y - 0.7, y + 0.7, 5.1, 5.3, YEL)
	b(q, 3.6, 4.55, y - 0.52, y + 0.52, z - 0.18, z - 0.04, STEEL_D)
	var fx := 4.05 + reach * 1.6
	b(q, minf(3.7, fx - 0.4), maxf(4.4, fx + 0.4), y - 0.3, y - 0.2, z - 0.05, z, STEEL_L)
	b(q, minf(3.7, fx - 0.4), maxf(4.4, fx + 0.4), y + 0.2, y + 0.3, z - 0.05, z, STEEL_L)
	if has:
		tray(q, fx, y, z, 47)
	logging(S)


static func logging(S: Array) -> void:
	var pt := M.part(S, 1)
	for x in [5.4, 7.6, 9.8, 12.5]:
		for yy in [9.4, 10.6]:
			b(pt, x, x + 0.12, yy - 0.06, yy + 0.06, 0.0, 0.72, STEEL_D)
	b(pt, 5.2, 12.9, 9.35, 10.65, 0.72, 0.84, STEEL)
	var i := 5.35
	while i < 12.8:
		ln(pt, v3(i, 9.4, 0.85), v3(i, 10.6, 0.85), STEEL_L, Vector3(0, 0, 1))
		i += 0.3
	# scan arch over the table, line light and camera
	b(pt, 9.7, 10.3, 9.05, 9.25, 0.0, 2.5, MACH)
	b(pt, 9.7, 10.3, 10.75, 10.95, 0.0, 2.5, MACH)
	b(pt, 9.7, 10.3, 9.05, 10.95, 2.2, 2.7, MACH)
	b(pt, 9.85, 10.15, 9.8, 10.2, 1.95, 2.2, HAZ_K)
	tray(pt, 12.2, 10.0, 0.86, 5, true)
	if BSTAGE < 4:
		return
	if moving():
		var x: float = trk([[0.0, 5.65], [0.31, 5.65], [0.42, 9.6], [0.62, 10.4], [0.71, 5.65], [1.0, 5.65]])
		if PH > 0.295 and PH < 0.725:
			tray(pt, x, 10.0, 0.86, 47)
		if PH > 0.42 and PH < 0.62:
			var g := M.part(S, 2)
			pg(g, [v3(10.0, 9.4, 1.12), v3(10.0, 10.6, 1.12), v3(10.0, 10.1, 1.95), v3(10.0, 9.9, 1.95)], Color(0.4, 1.0, 0.8, 0.4), Vector3.ZERO)
			ln(g, v3(10.0, 9.45, 1.13), v3(10.0, 10.55, 1.13), Color8(140, 255, 210))
	panel(S, X(7.0), X(8.4), Y(9.15), 2.0)


# ------------------------------------------------------------------ 2 cutting and thin sections
static func cutting_room(S: Array) -> void:
	pad(S, 8.0, 16.0, 0.8, 6.0, FLOOR_WET)
	var pt := M.part(S, 1)
	LB.wallx(pt, Y(6.0), X(8.0), X(16.0), [[X(13.2), X(14.8)]], 2.4 if BSTAGE >= 3 else 0.0)
	LB.wally(pt, X(8.0), Y(0.8), Y(6.0), [], 2.4 if BSTAGE >= 3 else 0.0)
	LB.wally(pt, X(16.0), Y(0.8), Y(6.0), [], 2.4 if BSTAGE >= 3 else 0.0)
	if BSTAGE < 3:
		return
	grate(S, X(8.4), X(15.6), Y(4.2), Y(4.6))
	# core saw: a bed 2.6 m long, blade in a hood with a water feed, sliding carriage with half a core
	b(pt, 8.6, 11.2, 1.6, 2.9, 0.0, 0.85, MACH)
	b(pt, 8.6, 11.2, 2.9, 3.0, 0.4, 0.6, MACH_D)
	var fx := 9.0
	if moving():
		fx = 9.0 + 1.3 * absf(sin(PH * TAU))
	b(pt, fx - 0.45, fx + 0.45, 2.3, 2.75, 0.85, 1.0, STEEL_L)
	if not WRECK:
		b(pt, fx - 0.4, fx + 0.4, 2.38, 2.62, 1.0, 1.2, CORES[1])
	var c := v3(10.0, 2.15, 1.25)
	var disc: Array = []
	for i in 14:
		disc.append(c + Vector3(cos(TAU * i / 14.0) * 0.5 / 4.0, 0.0, sin(TAU * i / 14.0) * 0.5))
	pg(pt, disc, Color8(206, 210, 208), Vector3(0, 1, 0))
	var sp := PH * 60.0 if moving() else 0.0
	for i in 3:
		ln(pt, c, c + Vector3(cos(sp + TAU * i / 3.0) * 0.48 / 4.0, 0.002, sin(sp + TAU * i / 3.0) * 0.48), STEEL_D, Vector3(0, 1, 0))
	b(pt, 9.4, 10.6, 1.85, 2.12, 1.35, 1.95, Color8(214, 160, 50))     # blade guard behind and above
	rod(pt, v3(10.0, 1.7, 1.9), v3(10.0, 1.7, 2.7), 0.06, BLUE)
	if moving():
		spray(S, X(10.0), Y(2.3), 1.3, Color8(190, 220, 230), 0.18, 0.12)
	# lapping machine: a turning iron plate with three weighted jigs, slurry tank below
	cz(pt, X(12.6), Y(2.2), 0.0, 0.8, 0.75, MACH, 16)
	cz(pt, X(12.6), Y(2.2), 0.8, 0.92, 0.8, Color8(150, 150, 144), 18)
	for i in 3:
		var a := TAU * i / 3.0 + (PH * TAU * 9.0 if moving() else 0.0)
		cz(pt, X(12.6 + 0.42 * cos(a)), Y(2.2 + 0.42 * sin(a)), 0.92, 1.12, 0.22, Color8(206, 170, 70), 10)
	rod(pt, v3(12.6, 1.35, 0.8), v3(12.6, 1.35, 2.0), 0.07, STEEL)
	cz(pt, X(12.6), Y(1.35), 2.0, 2.5, 0.24, Color8(214, 220, 214), 10)
	# polishing bench with glass slides in racks
	b(pt, 14.0, 15.6, 1.4, 2.5, 0.78, 0.9, Color8(214, 216, 208))
	for x in [14.05, 15.5]:
		b(pt, x, x + 0.08, 1.45, 2.45, 0.0, 0.78, STEEL)
	for i in 5:
		b(pt, 14.15 + 0.28 * i, 14.3 + 0.28 * i, 1.6, 1.9, 0.9, 1.05, [Color8(120, 200, 220), Color8(230, 170, 90), Color8(170, 130, 200)][i % 3])
	# mist hood and duct
	b(pt, 9.2, 10.8, 1.2, 2.4, 3.1, 3.4, DUCT)
	cz(pt, X(10.0), Y(1.5), 3.4, 5.6, 0.22, DUCT, 10)


# ------------------------------------------------------------------ 3 furnaces
static func furnace_room(S: Array) -> void:
	pad(S, 19.0, 26.0, 0.8, 6.0, FLOOR_HOT)
	var pt := M.part(S, 1)
	for r in [[19.0, 21.2], [23.4, 26.0]]:
		b(pt, r[0], r[1], 5.94, 6.06, 0.0, 1.1, Color8(170, 120, 92))
	b(pt, 18.94, 19.06, 0.8, 6.06, 0.0, 1.1, Color8(170, 120, 92))
	b(pt, 25.94, 26.06, 0.8, 6.06, 0.0, 1.1, Color8(170, 120, 92))
	if BSTAGE < 3:
		return
	var lift := 0.0
	if moving():
		lift = trk([[0.0, 0.0], [0.18, 0.0], [0.24, 1.0], [0.40, 1.0], [0.48, 0.0], [0.80, 0.0], [0.85, 1.0], [0.94, 1.0], [0.99, 0.0], [1.0, 0.0]])
	for i in 2:
		var x := 19.6 + 2.3 * i
		var up := lift if i == 1 else 0.0
		b(pt, x, x + 1.8, 1.0, 2.6, 0.0, 0.8, STEEL_D)
		b(pt, x, x + 1.8, 1.0, 2.6, 0.8, 2.6, Color8(188, 184, 172))
		b(pt, x + 0.1, x + 1.7, 1.1, 2.5, 2.6, 2.75, STEEL)
		var hot := LSTATE == "work" and not WRECK and BSTAGE >= 4
		pg(pt, [v3(x + 0.4, 2.605, 1.15), v3(x + 1.4, 2.605, 1.15), v3(x + 1.4, 2.605, 2.05), v3(x + 0.4, 2.605, 2.05)], (Color8(255, 176, 60) if hot else Color8(40, 34, 30)), Vector3(0, 1, 0))
		if hot and up > 0.2:
			pg(pt, [v3(x + 0.55, 2.607, 1.25), v3(x + 1.25, 2.607, 1.25), v3(x + 1.25, 2.607, 1.85), v3(x + 0.55, 2.607, 1.85)], Color8(255, 236, 170), Vector3(0, 1, 0))
			glow(M.part(S, 2), v3(x + 0.9, 3.2, 1.0), 1.7 * up, Color(1.0, 0.62, 0.2, 0.3))
		b(pt, x + 0.3, x + 1.5, 2.6, 2.72, 1.05 + 1.05 * up, 2.15 + 1.05 * up, Color8(150, 146, 136))
		b(pt, x + 0.75, x + 1.05, 2.72, 2.76, 1.5 + 1.05 * up, 1.62 + 1.05 * up, HOT if hot else STEEL_D)
		b(pt, x + 1.5, x + 1.72, 2.6, 2.64, 1.2, 1.9, HAZ_K)
		b(pt, x + 1.54, x + 1.68, 2.64, 2.66, 1.6, 1.8, HOT if hot else Color8(40, 44, 44))
	# hood over both, riser into the duct
	b(pt, 19.3, 24.0, 0.9, 3.0, 3.7, 3.95, DUCT)
	b(pt, 20.4, 22.9, 1.1, 2.4, 3.95, 4.5, DUCT.darkened(0.08))
	cz(pt, X(21.6), Y(1.5), 4.5, 5.6, 0.36, DUCT, 12)
	# charging arm and cooling table
	var cool := v3(24.9, 3.9, 0.95)
	b(pt, 24.3, 25.5, 3.4, 4.5, 0.0, 0.8, STEEL_D)
	b(pt, 24.35, 25.45, 3.45, 4.45, 0.8, 0.9, Color8(150, 96, 70))
	var a0 := Vector2(X(22.8), Y(2.95))        # at the furnace mouth
	var arm := Vector2(X(22.6), Y(4.7))
	var yaw_f := atan2(a0.y - arm.y, a0.x - arm.x)
	var yaw_c := atan2(cool.y - arm.y, cool.x - arm.x)
	var yaw := yaw_c - 0.9
	var heat := 0.0
	var hold := false
	if moving():
		yaw = trk([[0.0, yaw_c - 0.9], [0.18, yaw_f], [0.30, yaw_f], [0.40, yaw_c], [0.46, yaw_c], [0.54, yaw_c - 0.9], [0.68, yaw_c - 0.9], [0.74, yaw_c], [0.78, yaw_c], [0.86, yaw_f], [0.92, yaw_f], [1.0, yaw_c - 0.9]])
		heat = clampf(1.0 - (PH - 0.42) / 0.26, 0.0, 1.0) if PH > 0.28 else 0.0
		hold = (PH > 0.28 and PH < 0.44) or (PH > 0.76 and PH < 0.9)
	var tip := robot2(pt, arm.x, arm.y, yaw, 1.0, 0.25, STEEL_L)
	var cc := Color8(120, 104, 92).lerp(Color8(255, 190, 80), heat)
	if hold:
		cz(pt, tip.x, tip.y, tip.z - 0.4, tip.z + 0.05, 0.24, cc, 10, 0.3)
	elif PH >= 0.44 and PH <= 0.76 and moving():
		cz(pt, cool.x, cool.y, 0.9, 1.35, 0.24, cc, 10, 0.3)
	if heat > 0.1 and moving():
		var hp := Vector3(tip.x, tip.y, tip.z) if hold else cool
		glow(M.part(S, 2), hp, 1.1 * heat, Color(1.0, 0.6, 0.2, 0.35 * heat))


# ------------------------------------------------------------------ 4 fume and dust plant
static func plant(S: Array) -> void:
	pad(S, 29.0, 39.4, 0.8, 6.0, Color8(104, 106, 98))
	var pt := M.part(S, 1)
	if BSTAGE < 3:
		for r in [[29.4, 32.0, 1.2, 3.4], [33.0, 35.4, 1.0, 3.4], [36.2, 39.0, 1.4, 3.6]]:
			b(pt, r[0], r[1], r[2], r[3], 0.0, 0.25, PLINTH)
		return
	# main duct along the back wall, two risers feed it, then into the bag filter
	var run := M.part(S, 1)
	if low_n():      # the roof and the north wall are cut away here: only the hoods' own risers with a stub of the main duct
		for q in [[8.8, 11.2], [20.4, 22.8], [27.6, 30.6]]:
			if not WRECK or q[0] < 12.0:
				cyh(run, v3(q[0], 1.5, 5.6), v3(q[1], 1.5, 5.6), 0.34, DUCT, 10)
				cyh(run, v3(q[0], 1.5, 5.6), v3(q[0] + 0.12, 1.5, 5.6), 0.4, DUCT.darkened(0.25), 10)
	elif WRECK:      # torn down in the middle
		cyh(run, v3(1.0, 1.5, 5.6), v3(12.0, 1.5, 5.6), 0.34, DUCT, 10)
		cyh(run, v3(12.4, 1.6, 5.2), v3(19.0, 3.4, 0.6), 0.34, DUCT.darkened(0.3), 10)
	else:
		cyh(run, v3(1.0, 1.5, 5.6), v3(30.6, 1.5, 5.6), 0.34, DUCT, 10)
	var i := 2.0
	while i < (11.0 if WRECK else 30.0) and not low_n():
		cyh(run, v3(i, 1.5, 5.6), v3(i + 0.12, 1.5, 5.6), 0.4, DUCT.darkened(0.25), 10)
		i += 3.0
	# bag filter: legs, two hoppers, casing with bag doors, drum under a rotary valve
	for x in [29.5, 31.8]:
		for y in [1.1, 3.2]:
			b(pt, x, x + 0.14, y, y + 0.14, 0.0, 2.0, STEEL_D)
	for x in [30.1, 31.3]:
		var hp: Array = []
		cz(pt, X(x), Y(2.2), 1.0, 2.0, 0.16, Color8(186, 176, 120), 8, 0.62)
	b(pt, 29.4, 32.0, 1.0, 3.4, 2.0, 5.0, Color8(196, 186, 128))
	b(pt, 29.4, 32.0, 1.0, 3.4, 5.0, 5.12, Color8(140, 132, 90))
	for k in 4:
		var on := moving() and int(PH * 24.0) % 4 == k
		b(pt, 29.6 + 0.58 * k, 30.1 + 0.58 * k, 3.4, 3.44, 2.4, 4.6, Color8(224, 216, 160) if on else Color8(168, 158, 106))
	drum(S, X(30.1), Y(2.2), Color8(90, 96, 100), 0.85, 0.36)
	drum(S, X(31.3), Y(2.2), Color8(90, 96, 100), 0.85, 0.36)
	# wet scrubber
	tank(S, X(34.2), Y(2.2), 1.05, 4.4, Color8(96, 140, 136), 0.35, Color8(120, 190, 180))
	cyh(run, v3(32.0, 2.2, 4.3), v3(33.3, 2.2, 4.3), 0.3, DUCT, 10)
	cyh(run, v3(35.1, 2.2, 3.9), v3(36.3, 2.2, 3.0), 0.3, DUCT, 10)
	pump(S, X(34.2), Y(4.4), PUMPB, 0.7)
	# double filter housing and fan
	b(pt, 36.2, 38.0, 1.2, 3.2, 0.3, 3.4, Color8(214, 218, 214))
	for k in 2:
		b(pt, 36.35 + 0.85 * k, 37.0 + 0.85 * k, 3.2, 3.24, 0.6, 3.1, Color8(170, 178, 178))
		b(pt, 36.6 + 0.85 * k, 36.75 + 0.85 * k, 3.24, 3.27, 1.7, 2.0, lc(Color8(90, 220, 110)))
	var fc := v3(38.75, 3.0, 1.2)
	var ring: Array = []
	for k in 14:
		ring.append(fc + Vector3(0.0, cos(TAU * k / 14.0) * 0.95 / 4.0, sin(TAU * k / 14.0) * 0.95))
	b(pt, 38.2, 38.7, 2.1, 3.9, 0.2, 2.2, MACH)
	pg(pt, ring, Color8(40, 48, 50), Vector3(1, 0, 0))
	for k in 6:
		var a := TAU * k / 6.0 + (PH * TAU * 36.0 if moving() else 0.0)
		ln(pt, fc + Vector3(0.002, 0, 0), fc + Vector3(0.002, cos(a) * 0.85 / 4.0, sin(a) * 0.85), STEEL_L, Vector3(1, 0, 0))
	cz(pt, X(38.4), Y(1.4), 2.2, 7.2, 0.4, DUCT, 12)
	panel(S, X(32.6), X(33.6), Y(5.6), 1.9)


# ------------------------------------------------------------------ 5 microscopes
static func microscope_room(S: Array) -> void:
	pad(S, 1.0, 11.0, 14.0, 19.4, Color8(168, 158, 138))
	var pt := M.part(S, 1)
	var gh := 2.4 if BSTAGE >= 3 else 0.0
	LB.wallx(pt, Y(14.0), X(1.0), X(11.0), [[X(8.6), X(10.2)]], gh)
	LB.wallx(pt, Y(19.4), X(1.0), X(11.0), [], 0.0)
	LB.wally(pt, X(1.0), Y(14.0), Y(19.4), [], gh)
	LB.wally(pt, X(11.0), Y(14.0), Y(19.4), [], 0.0)
	if BSTAGE < 3:
		return
	for i in 3:
		var x := 2.0 + 2.6 * i
		b(pt, x, x + 1.9, 15.4, 16.4, 0.0, 0.2, HAZ_K)                   # anti-vibration feet
		b(pt, x + 0.1, x + 1.8, 15.5, 16.3, 0.2, 0.72, Color8(120, 124, 122))
		b(pt, x, x + 1.9, 15.4, 16.4, 0.72, 0.84, Color8(224, 226, 218))
		# microscope: base, arm, stage, tube, eyepieces
		b(pt, x + 0.35, x + 0.75, 15.7, 16.2, 0.84, 0.92, Color8(236, 238, 232))
		b(pt, x + 0.5, x + 0.62, 15.7, 15.8, 0.92, 1.5, Color8(236, 238, 232))
		b(pt, x + 0.4, x + 0.72, 15.85, 16.15, 1.1, 1.16, HAZ_K)
		b(pt, x + 0.48, x + 0.64, 15.75, 16.2, 1.4, 1.58, Color8(236, 238, 232))
		rod(pt, v3(x + 0.56, 16.1, 1.55), v3(x + 0.56, 16.35, 1.78), 0.07, HAZ_K)
		# monitor: the section in crossed polarised light
		b(pt, x + 1.0, x + 1.75, 15.55, 15.62, 0.95, 1.6, HAZ_K)
		if LSTATE == "work" and BSTAGE >= 4 and not WRECK:
			for k in 12:
				var u := (k % 4) / 4.0
				var v := (k / 4) / 3.0
				var h := fposmod(float(ST.hs(k, i, 8)) / 999.0 + PH * (1.0 if i == 0 else 0.0), 1.0)
				pg(pt, [v3(x + 1.04 + 0.67 * u, 15.625, 1.0 + 0.55 * v), v3(x + 1.04 + 0.67 * (u + 0.25), 15.625, 1.0 + 0.55 * v), v3(x + 1.04 + 0.67 * (u + 0.25), 15.625, 1.0 + 0.55 * (v + 0.33)),
					v3(x + 1.04 + 0.67 * u, 15.625, 1.0 + 0.55 * (v + 0.33))], Color.from_hsv(h, 0.6, 0.95), Vector3(0, 1, 0))
		cz(pt, X(x + 0.6), Y(17.1), 0.0, 0.5, 0.06, STEEL_D, 6)
		cz(pt, X(x + 0.6), Y(17.1), 0.5, 0.6, 0.24, Color8(60, 76, 110), 10)
	b(pt, 9.6, 10.8, 16.2, 19.0, 0.0, 1.5, Color8(150, 126, 88))      # slide cabinet: flat drawers
	for k in 5:
		ln(pt, v3(9.6, 19.001, 0.25 + 0.25 * k), v3(10.8, 19.001, 0.25 + 0.25 * k), Color8(96, 78, 50), Vector3(0, 1, 0))


# ------------------------------------------------------------------ 6 presses
static func press_u(off: float) -> float:
	return fposmod(PH + off, 1.0)


static func press_hall(S: Array) -> void:
	pad(S, 23.0, 29.0, 9.0, 19.4, Color8(118, 122, 118))
	var pt := M.part(S, 1)
	for i in 2:
		var y := 11.2 + 4.6 * i
		b(pt, 24.2, 27.0, y - 1.2, y + 1.2, 0.0, 0.35, PLINTH)
		if BSTAGE < 3:
			continue
		var u := press_u(0.5 * i)
		var dn := 0.0
		if moving():
			dn = trk([[0.0, 0.0], [0.15, 0.0], [0.40, 0.82], [0.56, 1.0], [0.62, 1.0], [0.85, 0.0], [1.0, 0.0]], false, u)
		var broke := moving() and u > 0.56 and u < 0.92
		b(pt, 24.6, 26.6, y - 0.8, y + 0.8, 0.35, 1.05, MACH)
		for x in [24.75, 26.35]:
			for yy in [y - 0.62, y + 0.5]:
				b(pt, x, x + 0.12, yy, yy + 0.12, 1.05, 4.3, STEEL_L)
		b(pt, 24.6, 26.6, y - 0.8, y + 0.8, 4.2, 4.8, MACH)
		cz(pt, X(25.6), Y(y), 4.8, 5.4, 0.42, MACH_D, 12)
		var zc := 3.3 - 0.95 * dn
		b(pt, 24.65, 26.55, y - 0.75, y + 0.75, zc, zc + 0.4, Color8(214, 160, 50))
		cz(pt, X(25.6), Y(y), zc + 0.4, 4.2, 0.2, STEEL_L, 10)
		cz(pt, X(25.6), Y(y), zc - 0.15, zc, 0.4, STEEL_D, 12)
		cz(pt, X(25.6), Y(y), 1.05, 1.2, 0.42, STEEL_D, 12)
		if not WRECK and BSTAGE >= 4:
			if broke:      # the block has split: two leaning halves and a skirt of chips
				shard(pt, v3(25.5, y - 0.1, 1.2), v3(25.32, y - 0.2, 1.95), 0.22, 0.2, CORES[3], 5)
				shard(pt, v3(25.75, y + 0.1, 1.2), v3(25.95, y + 0.2, 1.75), 0.2, 0.16, CORES[3].darkened(0.1), 5, 0.5)
				for k in 10:
					var f := clampf((u - 0.56) / 0.06, 0.0, 1.0)
					var a := k * 2.4
					var r := 0.3 + 0.55 * f * (0.5 + 0.05 * k)
					b(pt, 25.6 + r * cos(a) - 0.05, 25.6 + r * cos(a) + 0.05, y + r * 0.8 * sin(a) - 0.05, y + r * 0.8 * sin(a) + 0.05, 1.05 + 0.5 * sin(PI * f), 1.15 + 0.5 * sin(PI * f), CORES[3].lightened(0.1))
			elif u < 0.93:
				cz(pt, X(25.6), Y(y), 1.2, 2.18, 0.26, CORES[3 if i == 0 else 4], 12)
		# load dial on the crown
		if LSTATE == "work":
			b(pt, 26.6, 26.64, y - 0.5, y + 0.5, 4.32, 4.68, HAZ_K)
			b(pt, 26.64, 26.66, y - 0.45, y - 0.45 + 0.9 * dn, 4.4, 4.6, Color8(255, 90, 60) if dn > 0.8 else SCREEN)
		# blast screen on the aisle side
		pg(pt, [v3(27.4, y - 1.2, 0.3), v3(27.4, y + 1.2, 0.3), v3(27.4, y + 1.2, 2.4), v3(27.4, y - 1.2, 2.4)], Color(0.62, 0.82, 0.9, 0.2), Vector3(1, 0, 0))
		for yy in [y - 1.2, y + 1.14]:
			b(pt, 27.38, 27.44, yy, yy + 0.06, 0.0, 2.45, YEL)
	if BSTAGE < 3:
		return
	b(pt, 24.0, 26.0, 18.2, 19.2, 0.0, 1.3, Color8(60, 92, 150))       # hydraulic power pack
	cyh(pt, v3(24.4, 18.7, 1.6), v3(25.4, 18.7, 1.6), 0.3, STEEL, 10)
	panel(S, X(27.6), X(28.6), Y(19.2), 1.9)


# ------------------------------------------------------------------ 7 sealed sample suite
static func suite(S: Array) -> void:
	pad(S, 32.0, 39.4, 9.0, 19.4, FLOOR_SEAL)
	var pt := M.part(S, 1)
	var gh := 2.6 if BSTAGE >= 3 else 0.0
	LB.wallx(pt, Y(9.0), X(32.0), X(39.4), [], gh, Color8(190, 204, 214))
	LB.wallx(pt, Y(19.4), X(32.0), X(39.4), [], 0.0, Color8(190, 204, 214))
	LB.wally(pt, X(32.0), Y(9.0), Y(19.4), [[Y(12.6), Y(14.6)]], gh, Color8(190, 204, 214))
	LB.wally(pt, X(39.4), Y(9.0), Y(19.4), [], 0.0, Color8(190, 204, 214))
	if BSTAGE < 3:
		return
	# cart dock: a double hatch through the wall
	var hatch := 0.0
	if moving():
		hatch = trk([[0.0, 1.0], [0.06, 1.0], [0.1, 0.0], [0.9, 0.0], [0.94, 1.0], [1.0, 1.0]])
	b(pt, 31.7, 33.6, 12.5, 14.7, 0.0, 0.55, VAULT)
	b(pt, 31.8, 33.6, 12.5, 12.62, 0.55, 2.2, VAULT)
	b(pt, 31.8, 33.6, 14.58, 14.7, 0.55, 2.2, VAULT)
	b(pt, 31.8, 33.6, 12.5, 14.7, 2.2, 2.4, VAULT)
	haz(pt, v3(31.8, 14.71, 0.9), v3(33.6, 14.71, 0.9), 8, Vector3(0, 1, 0))
	pg(pt, [v3(32.3, 14.71, 1.3), v3(33.1, 14.71, 1.3), v3(33.1, 14.71, 1.9), v3(32.3, 14.71, 1.9)], lc(Color8(150, 220, 230)), Vector3(0, 1, 0))
	b(pt, 33.5, 33.6, 12.62, 14.58, 0.55, 2.2, Color8(150, 170, 184))
	if hatch < 0.5:
		b(pt, 31.8, 31.88, 12.62, 14.58, 0.55, 2.2, Color8(150, 170, 184))
	b(pt, 31.66, 31.72, 14.76, 14.9, 1.9, 2.2, lc(Color8(90, 220, 110)) if hatch > 0.5 else Color8(236, 170, 40))
	# glove-box line: three stainless boxes on one stand, sloping glass, two glove ports each
	for i in 3:
		var x := 34.3 + 1.7 * i
		b(pt, x + 0.05, x + 1.45, 10.1, 11.2, 0.0, 0.12, STEEL_D)
		for xx in [x + 0.1, x + 1.3]:
			b(pt, xx, xx + 0.1, 10.2, 11.1, 0.12, 0.95, STEEL)
		b(pt, x, x + 1.5, 10.0, 11.2, 0.95, 1.25, SS)
		b(pt, x, x + 1.5, 10.0, 10.6, 1.25, 2.1, SS)
		pg(pt, [v3(x + 0.05, 11.2, 1.25), v3(x + 1.45, 11.2, 1.25), v3(x + 1.45, 10.6, 2.1), v3(x + 0.05, 10.6, 2.1)], Color8(120, 176, 190) if LSTATE != "power" and not WRECK else Color8(50, 62, 68), Vector3.ZERO)
		if not WRECK and BSTAGE >= 4:
			var m: Color = [Color8(204, 176, 96), Color8(40, 44, 50), Color8(196, 110, 70)][i]
			shard(pt, v3(x + 0.75, 11.0, 1.28), v3(x + 0.8, 10.95, 1.78), 0.2, 0.1, m, 5, i)
		for g in [0.42, 1.08]:
			cyh(pt, v3(x + g, 11.2, 1.12), v3(x + g, 11.28, 1.12), 0.15, HAZ_K, 10)
		cz(pt, X(x + 0.75), Y(10.2), 2.1, 2.9, 0.12, DUCT, 8)
	cyh(pt, v3(34.6, 10.2, 2.9), v3(39.0, 10.2, 2.9), 0.16, DUCT, 8)
	cz(pt, X(39.0), Y(10.2), 2.9, 5.2, 0.16, DUCT, 8)
	cyh(pt, v3(39.0, 10.2, 5.2), v3(39.0, 3.2, 5.2), 0.16, DUCT, 8)      # the suite's own exhaust to the filter housing
	# sample vault: six thick doors with a lamp each
	b(pt, 34.2, 39.2, 17.4, 19.0, 0.0, 2.3, VAULT)
	for i in 6:
		var x := 34.3 + 0.82 * i
		b(pt, x, x + 0.7, 17.3, 17.4, 0.2, 2.1, VAULT.lightened(0.18))
	for i in 6:   # seen from the camera side: the back of the vault carries the lamps on top
		b(pt, 34.55 + 0.82 * i, 34.8 + 0.82 * i, 18.0, 18.25, 2.3, 2.42, (lc(Color8(90, 220, 110)) if i != 4 else lc(Color8(236, 170, 40))) if not WRECK else LB.LMP_OFF)


# ------------------------------------------------------------------ carts and people
## Orange robot cart with a sealed sample box (grey, clamped lid, yellow corners).
static func sealed_cart(S: Array, x: float, y: float, yaw: float, box := true) -> void:
	var T2 := amr(S, x, y, yaw)
	if box:
		sealed_box(S, T2)


static func sealed_box(S: Array, T2: Dictionary) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T2, -0.6, 0.6, -0.42, 0.42, 0.5, 1.15, L.rp(Color8(176, 186, 190)))
	L.bx(pt, T2, -0.64, 0.64, -0.46, 0.46, 1.15, 1.27, L.rp(Color8(112, 124, 132)))
	for s in [-0.5, 0.42]:
		L.bx(pt, T2, s, s + 0.1, -0.48, 0.48, 1.0, 1.3, L.rp(YEL))


static func carts(S: Array) -> void:
	# right-hand traffic, so the two ways never cross: in by the south and east side, out by the north and west side
	var inn := [Vector2(-0.6, 7.98), Vector2(X(18.9), 7.98), Vector2(X(18.9), Y(8.3)), Vector2(X(30.6), Y(8.3)), Vector2(X(30.6), Y(13.6))]
	var out := [Vector2(X(30.6), Y(13.6)), Vector2(X(30.6), Y(6.8)), Vector2(X(17.1), Y(6.8)), Vector2(X(17.1), 7.64), Vector2(-0.6, 7.64)]
	var u := clampf(PH / 0.92, 0.0, 1.0)
	var q := along(inn, u)
	var p := along(out, clampf((PH - 0.08) / 0.92, 0.0, 1.0))
	sealed_cart(S, (q.p as Vector2).x, (q.p as Vector2).y, float(q.yaw), PH < 0.95)
	sealed_cart(S, (p.p as Vector2).x, (p.p as Vector2).y, float(p.yaw), PH < 0.05)


static func staff_geo(S: Array) -> void:
	pads(S, [Vector2(X(10.4), Y(12.0)), Vector2(X(10.0), Y(3.9)), Vector2(X(24.6), Y(5.3)), Vector2(X(2.6), Y(17.1)), Vector2(X(28.2), Y(17.6)), Vector2(X(35.1), Y(12.1))])
	var t := PH * LOOP_S
	# geologist: watches the scan, walks to the panel, notes, walks back
	var ga := Vector2(X(10.4), Y(11.7))
	var gb := Vector2(X(7.8), Y(11.7))
	route(S, LOOK_GEO, [{"w": 1.0, "f": func(u: float) -> void: person(S, ga.x, ga.y, -PI / 2, LOOK_GEO, p_hands(2.6, -1.6, 2.8, 2.6, 1.6, 2.8, 0.0, 0.3, "tablet"))},
		{"walk": [ga, gb], "prop": "tablet"}, {"w": 1.6, "f": func(u: float) -> void: person(S, gb.x, gb.y, -PI / 2, LOOK_GEO, p_reach(gb.x, gb.y, -PI / 2, v3(7.6, 10.7, 1.1), v3(8.0, 10.7, 1.1 + 0.1 * osc(9))))},
		{"walk": [gb, ga], "prop": "tablet"}], t, LOOP_S)
	# saw operator pushes the carriage
	var sx := Vector2(X(9.6), Y(3.7))
	person(S, sx.x, sx.y, -PI / 2, LOOK_TECH, p_reach(sx.x, sx.y, -PI / 2, v3(8.7 + 1.3 * absf(sin(PH * TAU)), 2.9, 1.1), v3(9.3 + 1.0 * absf(sin(PH * TAU)), 2.9, 1.1), 0.0, 0.5))
	var fx := Vector2(X(25.4), Y(5.3))
	person(S, fx.x, fx.y, -PI * 0.75, LOOK_OPS, p_hands(2.4, -1.4, 2.6, 2.4, 1.4, 2.6 + 0.4 * osc(6), 0.0, 0.0, "tablet"))
	var mx := Vector2(X(2.6), Y(17.0))
	person(S, mx.x, mx.y, -PI / 2, LOOK_LAB, p_reach(mx.x, mx.y, -PI / 2, v3(2.3, 16.3, 1.2), v3(2.9, 16.3, 1.2), 0.45, 0.9 + 0.2 * osc(2)))
	# press operator: at the console, looks up when the block goes
	var px := Vector2(X(28.3), Y(17.7))
	var look := press_u(0.5) > 0.5 and press_u(0.5) < 0.7
	person(S, px.x, px.y, PI * 0.75 if look else PI / 2, LOOK_OPS, p_hands(2.4, -1.4, 2.0, 2.4, 1.4, 2.0 + 0.3 * osc(8)))
	var bx2 := Vector2(X(35.05), Y(11.75))
	person(S, bx2.x, bx2.y, -PI / 2, LOOK_SUIT, p_reach(bx2.x, bx2.y, -PI / 2, v3(34.72, 11.1, 1.15 + 0.12 * osc(5)), v3(35.38, 11.1, 1.15 - 0.12 * osc(5)), 0.0, 0.4))


# ------------------------------------------------------------------ states
## Bare rock: the bay blasted out, muck being loaded, the corridor already lined.
static func dig_scene(S: Array) -> void:
	var pt := M.part(S, 0)
	if not low_n():
		ST.rock_wall(pt, "y", float(BY), float(BX), float(BX + BW), 0.0, 7.2, 11, ST.ROCKS)
	if not low_w():
		ST.rock_wall(pt, "x", float(BX), float(BY), float(BY + BD), 0.0, 7.2, 12, ST.ROCKS)
	if not low_n():
		ST.mesh_wall(pt, "y", float(BY) + 0.02, float(BX), X(22.0), 0.6, 7.0)
	var q := M.part(S, 1)
	ST.mound(q, X(32.0), Y(6.5), 1.4, 0.8, 2.3, 5)
	ST.mound(q, X(36.0), Y(12.5), 0.6, 0.8, 1.6, 6)
	if not low_n():
		ST.lamp_string(q, v3(0.5, 0.6, 5.2), v3(39.0, 0.6, 5.2), 0.9)
		ST.duct(q, v3(1.4, 0.8, 6.3), v3(27.0, 0.8, 6.3), 0.4)
	ST.tyre_marks(M.part(S, -0.5), [Vector2(X(18.0), Y(0.2 if low_n() else 20.0)), Vector2(X(18.0), Y(8.0 if low_n() else 12.0)), Vector2(X(26.0), Y(9.0))])
	ST.lhd(S, X(24.6), Y(8.6), -0.1, -0.05, 0.05, 0.0, ST.ORANGE_M, 5)
	ST.jumbo(S, X(9.0), Y(6.8), -PI / 2, 1.0, 0.5)
	ST.crew(S, ST.HAT, X(14.0), Y(8.5), 5, true)
	ST.crew(S, ST.HAT, X(20.0), Y(5.0), 1, false)


static func fit_scene(S: Array) -> void:
	var pt := M.part(S, 1)
	if BSTAGE == 2:
		ST.scaffold2(pt, X(22.0), X(26.5), Y(0.5), Y(1.7), 4.6)
		ST.cable_drum(pt, X(13.5), Y(9.2), 0.8, Color8(200, 90, 40))
		ST.crate_b(pt, X(31.0), Y(8.0), 0.5, 0.35, 1.6, 4)
		ST.crate_b(pt, X(6.8), Y(12.4), 0.6, 0.4, 1.8, 7)
		robot_hoist(S, X(18.0), Y(10.0))
		ST.crew(S, ST.FITTER, X(15.0), Y(10.4), 3, true)
		ST.crew(S, ST.FITTER, X(24.2), Y(3.2), 5, true)
	else:
		ST.wrapped_crate(pt, X(17.0), X(19.0), Y(8.0), Y(9.6), 2.0, 3)
		ST.welder(S, X(28.8), Y(7.0), X(28.6), Y(6.2), 1.4, 2)
		ST.crew(S, ST.HIVIS, X(13.8), Y(12.4), 6, true)
		ST.crew(S, ST.FITTER, X(21.5), Y(8.0), 5, false)
	ST.crew(S, ST.HIVIS, X(18.8), Y(14.0), 1, false)


static func damage(S: Array) -> void:
	scorch(S, X(22.5), Y(7.4), 2.2)
	flames(S, X(22.6), Y(2.9), 1.2, 1.0)
	smoke(S, X(22.6), Y(2.6), 3.0)
	spray(S, X(12.0), Y(3.2), 1.2, Color8(170, 206, 220), 0.6, 0.5)
	puddle(S, X(12.5), Y(7.4), 0.7, 0.35)
	var pt := M.part(S, 1)
	for i in 5:      # trays off the rack
		tray(pt, 5.6 + 0.9 * i, 6.9 + 0.5 * (i % 3), 0.02, i + 3, i % 2 == 0)
	ST.mound(pt, X(17.4), Y(1.6), 0.35, 0.28, 0.9, 9)
	var a := Vector2(X(20.4), Y(8.6))
	person(S, a.x, a.y, -PI / 4, LOOK_OPS, p_hands(3.4, -1.0, 2.6, 3.4, 1.0, 2.6))
	var e := M.part(S, 2)
	for k in 6:      # extinguisher jet
		glow(e, Vector3(a.x + 0.12 + 0.09 * k, a.y - 0.13 - 0.17 * k, 1.0 + 0.06 * k), 0.12 + 0.1 * k, Color(0.9, 0.94, 0.94, 0.5))


static func wreck(S: Array) -> void:
	var pt := M.part(S, 1)
	for m in [[20.5, 4.5, 1.7, 1.0, 3.0, 3], [31.5, 5.0, 1.2, 0.9, 2.5, 4], [9.0, 5.5, 1.0, 0.7, 1.8, 8], [26.0, 16.0, 0.9, 0.7, 1.5, 12], [18.0, 17.0, 0.7, 0.5, 1.1, 14]]:
		ST.mound(pt, X(m[0]), Y(m[1]), m[2], m[3], m[4], m[5])
	for g in [[4.0, 8.0, 17.0, 3.0], [24.0, 12.5, 35.0, 7.0]]:      # roof steel lying across the room
		beam(pt, v3(g[0], g[1], 0.5), v3(g[2], g[3], 2.6), 0.3, 0.4, Color8(92, 70, 56))
	for p in [[22.0, 8.5, 2.4], [35.0, 14.0, 1.8], [9.0, 9.5, 2.0]]:
		scorch(S, X(p[0]), Y(p[1]), p[2])
	smoke(S, X(24.0), Y(5.0), 1.5)
