extends RefCounted
## G13 slice 4 LOG-04: shapes that close and open round the railway: the drop gates in the tunnel mouths, the freight lift's shaft front on the floors above the
## station, and its hatch on the surface. Cut into sprites by tools/art/g13_rail_export.gd -- --gen=gates. Same scale and projection as g13_rail_rooms.gd.
## Real things they follow: the drop gates of underground railways (a ribbed steel leaf that falls in guides), the caged hoistway landing of a mine shaft,
## the deck-edge hatch of a ship's cargo lift (two leaves that sink a little and roll away under the apron).
const K = preload("res://tools/art/g13_floor_kit.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const R = preload("res://tools/art/g13_rail_rooms.gd")

const GATE_H := 6.35                 # the arch's crown (R.arch)
const LEAF := Color8(96, 102, 94)
const LEAF_D := Color8(66, 71, 66)
const OPEN := [3.2, 5.8]             # the shaft front's opening along the hall's west wall (floor tiles, y)
const OPEN_H := 5.9
const CURB := 0.22                   # width of the hatch's curb, tiles, outside the 12 x 12 m hole
const UPV := Vector3(0, 0, 1)


static func v(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


# ------------------------------------------------------------------ drop gates
## The leaf in a mouth of the back walls, standing 0.35 tiles inside it; k 0 shut .. 1 up (a hand's breadth of its lower edge still shows). Clip it with R.arch().
static func mouth_gate(S: Array, axis: String, c: float, u0: float, u1: float, k: float) -> void:
	var pt := M.part(S, 0.1)
	var nl := Vector3(0, 1, 0) if axis == "n" else Vector3(1, 0, 0)
	var z0 := (GATE_H - 0.35) * k
	var d := 0.35
	K.pg(pt, [R.at(axis, c, u0, d, z0), R.at(axis, c, u1, d, z0), R.at(axis, c, u1, d, z0 + GATE_H), R.at(axis, c, u0, d, z0 + GATE_H)], LEAF, nl)
	var z := z0 + 0.85
	while z < z0 + GATE_H:                                       # ribs across, with their shadow line
		K.pg(pt, [R.at(axis, c, u0, d - 0.02, z), R.at(axis, c, u1, d - 0.02, z), R.at(axis, c, u1, d - 0.02, z + 0.22), R.at(axis, c, u0, d - 0.02, z + 0.22)], LEAF.lightened(0.12), nl)
		K.ln(pt, R.at(axis, c, u0, d - 0.025, z - 0.08), R.at(axis, c, u1, d - 0.025, z - 0.08), LEAF_D.darkened(0.3), nl)
		z += 0.95
	for i in 5:                                                  # posts
		var u := lerpf(u0, u1, (i + 0.5) / 5.0)
		K.pg(pt, [R.at(axis, c, u - 0.03, d - 0.03, z0), R.at(axis, c, u + 0.03, d - 0.03, z0), R.at(axis, c, u + 0.03, d - 0.03, z0 + GATE_H), R.at(axis, c, u - 0.03, d - 0.03, z0 + GATE_H)], LEAF_D, nl)
	var n := 14                                                  # striped lower edge, 0.5 m
	for i in n:
		var a := lerpf(u0, u1, float(i) / n)
		var b := lerpf(u0, u1, float(i + 1) / n)
		K.pg(pt, [R.at(axis, c, a, d - 0.04, z0), R.at(axis, c, b, d - 0.04, z0), R.at(axis, c, b, d - 0.04, z0 + 0.45), R.at(axis, c, a, d - 0.04, z0 + 0.45)], R.YEL if i % 2 == 0 else Color8(36, 36, 34), nl)


## The same leaf in the station's south mouth, which the view cuts at 1.1 m: only its lowest metre can be seen, and only when it is nearly down.
static func near_gate(S: Array, k: float) -> void:
	var pt := M.part(S, 1)
	var z0 := (GATE_H - 0.35) * k
	K.bx(pt, 0.12, 2.9, R.LY - 0.2, R.LY - 0.12, -0.02, 0.03, R.STEEL_D)      # the sill in the slab
	if z0 >= R.CUT - 0.05:
		return
	K.bx(pt, 0.12, 2.9, R.LY - 0.2, R.LY - 0.12, z0, R.CUT, LEAF)
	for i in 5:
		var x := lerpf(0.12, 2.9, (i + 0.5) / 5.0)
		K.bx(pt, x - 0.03, x + 0.03, R.LY - 0.12, R.LY - 0.09, z0, R.CUT, LEAF_D)
	K.haz(pt, v(0.12, R.LY - 0.08, z0 + 0.2), v(2.9, R.LY - 0.08, z0 + 0.2), 14, Vector3(0, 1, 0))
	K.pg(pt, [v(0.12, R.LY - 0.2, R.CUT + 0.01), v(2.9, R.LY - 0.2, R.CUT + 0.01), v(2.9, R.LY - 0.12, R.CUT + 0.01), v(0.12, R.LY - 0.12, R.CUT + 0.01)], LEAF.lightened(0.25), UPV)


# ------------------------------------------------------------------ the shaft on a floor above the station: seen through the hall's west wall (x = 0, y 3 .. 6)
static func shaft_opening() -> Array:
	return [Vector2(OPEN[0], 0.0), Vector2(OPEN[1], 0.0), Vector2(OPEN[1], OPEN_H), Vector2(OPEN[0], OPEN_H)]


## Behind the opening: the shaft's lining, two guide columns with their racks, the edge of the pit. It has no floor: the deck comes by.
static func shaft_inside(S: Array, lit := true) -> void:
	var pt := M.part(S, 0)
	var k := 1.0 if lit else 0.45
	var f := func(c: Color, g: float) -> Color: return Color(c.r * g * k, c.g * g * k, c.b * g * k)
	for i in 6:                                                  # the north lining, darker with depth into the shaft
		var x0 := -0.5 * i
		K.pg(pt, [v(x0, 3.0, -3.0), v(x0 - 0.5, 3.0, -3.0), v(x0 - 0.5, 3.0, 8.0), v(x0, 3.0, 8.0)], f.call(R.WALL, 0.72 - i * 0.07), Vector3.ZERO)
		K.ln(pt, v(x0 - 0.5, 3.01, -3.0), v(x0 - 0.5, 3.01, 8.0), f.call(R.WALL_D, 0.5), Vector3.ZERO)
	for i in 6:                                                  # the back lining
		var z := -3.0 + i * 1.85
		K.pg(pt, [v(-3.0, 3.0, z), v(-3.0, 6.0, z), v(-3.0, 6.0, z + 1.85), v(-3.0, 3.0, z + 1.85)], f.call(R.WALL, 0.34 + 0.035 * (i % 2)), Vector3.ZERO)
	for y: float in [3.14, 5.86]:                                # guide columns with racks
		K.bx(pt, -2.9, -2.66, y - 0.1, y + 0.1, -3.0, 8.0, f.call(R.OLIVE, 0.8))
		for i in 22:
			K.ln(pt, v(-2.65, y - 0.05, -2.8 + i * 0.5), v(-2.65, y + 0.05, -2.8 + i * 0.5), f.call(R.RAIL, 0.8) if i % 2 == 0 else R.GROOVE, Vector3.ZERO)
	if lit:
		for y: float in [3.9, 5.1]:
			K.pg(pt, [v(-2.98, y - 0.16, 5.0), v(-2.98, y + 0.16, 5.0), v(-2.98, y + 0.16, 5.3), v(-2.98, y - 0.16, 5.3)], R.LAMP, Vector3.ZERO)
			K.glow(pt, v(-2.9, y, 5.1), 0.9, Color(1.0, 0.92, 0.7, 0.16))


## In the wall's plane: steel portal, head beam with its number plate and lamp, a fixed barred screen 2.2 m high over the whole 12 m and a mesh above it.
static func shaft_front(S: Array, lamp: int) -> void:
	var pt := M.part(S, 1)
	var a: float = OPEN[0]
	var b: float = OPEN[1]
	for y: float in [a - 0.1, b + 0.1]:
		K.bx(pt, 0.0, 0.14, y - 0.1, y + 0.1, 0.0, OPEN_H + 0.75, R.OLIVE)
		K.haz(pt, v(0.145, y - 0.02, 0.1), v(0.145, y - 0.02, 2.2), 6, Vector3(1, 0, 0))
	K.bx(pt, 0.0, 0.16, a - 0.2, b + 0.2, OPEN_H, OPEN_H + 0.75, R.OLIVE_D)
	K.ln(pt, v(0.165, a - 0.2, OPEN_H + 0.1), v(0.165, b + 0.2, OPEN_H + 0.1), R.YEL, Vector3(1, 0, 0))
	K.pg(pt, [v(0.17, 4.1, OPEN_H + 0.18), v(0.17, 4.9, OPEN_H + 0.18), v(0.17, 4.9, OPEN_H + 0.62), v(0.17, 4.1, OPEN_H + 0.62)], Color8(24, 26, 24), Vector3(1, 0, 0))
	for i in 3:                                                  # the plate: three bars of light, all three while the deck moves
		var on := lamp == 1
		var y := 4.26 + i * 0.24
		K.pg(pt, [v(0.175, y - 0.07, OPEN_H + 0.3), v(0.175, y + 0.07, OPEN_H + 0.3), v(0.175, y + 0.07, OPEN_H + 0.5), v(0.175, y - 0.07, OPEN_H + 0.5)], R.AMB if on else Color8(70, 56, 32), Vector3(1, 0, 0))
	if lamp == 1:
		K.glow(pt, v(0.3, 4.5, OPEN_H + 0.4), 1.3, Color(1.0, 0.7, 0.2, 0.2))
	for z: float in [0.1, 1.1, 2.2]:                             # the screen
		K.beam(pt, v(0.07, a, z), v(0.07, b, z), 0.08, 0.1, R.YEL)
	for i in 22:
		var y := lerpf(a, b, (i + 0.5) / 22.0)
		K.ln(pt, v(0.07, y, 0.0), v(0.07, y, 2.2), R.STEEL)
	for z: float in [3.1, 4.0, 4.9]:
		K.ln(pt, v(0.05, a, z), v(0.05, b, z), R.STEEL_D)
	for i in 6:
		var y := lerpf(a, b, (i + 0.5) / 6.0)
		K.ln(pt, v(0.05, y, 2.2), v(0.05, y, OPEN_H), R.STEEL_D)
	K.haz(pt, v(0.2, a, 0.012), v(0.2, b, 0.012), 16, UPV)        # painted line on the hall's floor


# ------------------------------------------------------------------ the hatch on the surface: hole at x 0 .. 3, y 0 .. 3
static func hatch_hole(S: Array) -> void:
	var pt := M.part(S, -1)
	for i in 6:
		var z := -float(i)
		var g := 0.8 - i * 0.12
		var c := Color(R.WALL.r * g, R.WALL.g * g, R.WALL.b * g)
		K.pg(pt, [v(0, 0, z), v(3, 0, z), v(3, 0, z - 1.0), v(0, 0, z - 1.0)], c, Vector3.ZERO)
		K.pg(pt, [v(0, 0, z), v(0, 3, z), v(0, 3, z - 1.0), v(0, 0, z - 1.0)], c.darkened(0.2), Vector3.ZERO)
	for p: Vector2 in [Vector2(0.15, 0.06), Vector2(2.85, 0.06), Vector2(0.06, 2.85)]:
		K.bx(pt, p.x - 0.08, p.x + 0.08, p.y - 0.05, p.y + 0.08, -6.0, -0.1, R.OLIVE)
	K.haz(pt, v(0, 0.02, -0.25), v(3, 0.02, -0.25), 12, Vector3(0, 1, 0))
	K.haz(pt, v(0.02, 0, -0.25), v(0.02, 3, -0.25), 12, Vector3(1, 0, 0))


## The concrete apron and steel curb, flush with the ground so that tracks and wheels pass; a beacon at two corners (on 0 / 1).
static func hatch_curb(S: Array, beacon: int) -> void:
	var pt := M.part(S, 0)
	var o := CURB + 0.2
	for r in [[-o, 3 + o, -o, 0.0], [-o, 3 + o, 3.0, 3 + o], [-o, 0.0, 0.0, 3.0], [3.0, 3 + o, 0.0, 3.0]]:
		K.pg(pt, [v(r[0], r[2], 0.0), v(r[1], r[2], 0.0), v(r[1], r[3], 0.0), v(r[0], r[3], 0.0)], R.SLAB_N.darkened(0.16), UPV)
	for r in [[-CURB, 3 + CURB, -CURB, 0.0], [-CURB, 3 + CURB, 3.0, 3 + CURB], [-CURB, 0.0, 0.0, 3.0], [3.0, 3 + CURB, 0.0, 3.0]]:
		K.pg(pt, [v(r[0], r[2], 0.01), v(r[1], r[2], 0.01), v(r[1], r[3], 0.01), v(r[0], r[3], 0.01)], R.STEEL_D, UPV)
	var m := CURB * 0.5
	for e in [[v(-m, -m, 0.02), v(3 + m, -m, 0.02)], [v(-m, 3 + m, 0.02), v(3 + m, 3 + m, 0.02)], [v(-m, -m, 0.02), v(-m, 3 + m, 0.02)], [v(3 + m, -m, 0.02), v(3 + m, 3 + m, 0.02)]]:
		K.haz(pt, e[0], e[1], 18, UPV)
	for p: Vector2 in [Vector2(-0.3, -0.3), Vector2(3.3, 3.3)]:
		K.cz(pt, p.x, p.y, 0.0, 0.9, 0.16, R.STEEL_D, 8)
		K.cz(pt, p.x, p.y, 0.9, 1.25, 0.2, R.AMB if beacon == 1 else Color8(120, 78, 30), 8)
		if beacon == 1:
			K.glow(pt, v(p.x, p.y, 1.1), 1.2, Color(1.0, 0.7, 0.2, 0.3))


## The two leaves, k 0 shut .. 1 rolled away under the apron. Clip them with the hole.
static func hatch_leaves(S: Array, k: float) -> void:
	var pt := M.part(S, 0.2)
	var z := -0.04 - 0.5 * minf(1.0, k * 4.0)                    # they sink first, then roll
	var go := 1.8 * clampf((k - 0.2) / 0.8, 0.0, 1.0)
	for s in 2:
		var y0 := -go if s == 0 else 1.5 + go
		var y1 := y0 + 1.5
		K.bx(pt, 0.0, 3.0, y0, y1, z - 0.3, z, LEAF)
		for i in 5:
			var x := 0.3 + i * 0.6
			K.pg(pt, [v(x - 0.05, y0 + 0.08, z + 0.01), v(x + 0.05, y0 + 0.08, z + 0.01), v(x + 0.05, y1 - 0.08, z + 0.01), v(x - 0.05, y1 - 0.08, z + 0.01)], LEAF.lightened(0.12), UPV)
			K.ln(pt, v(x + 0.06, y0 + 0.08, z + 0.012), v(x + 0.06, y1 - 0.08, z + 0.012), LEAF_D, UPV)
		var edge := y1 - 0.07 if s == 0 else y0 + 0.07
		K.haz(pt, v(0.02, edge, z + 0.015), v(2.98, edge, z + 0.015), 20, UPV)
