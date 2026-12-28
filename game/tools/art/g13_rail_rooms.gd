extends RefCounted
## G13 slice 4 LOG-04-R: the rail station wing, its freight lift, the hub floor and the track itself, as scenes in tile coordinates
## (x, y in tiles of 4 m, z in metres), drawn with the bunker's own kit (g13_floor_kit.gd). tools/art/g13_rail_export.gd cuts them into game sprites.
## Station: local tiles 0..6 x 0..9 (the wing stands at floor tiles x -6..0, y 3..12, so floor = local + (-6, 3)). Hub: the 20 x 14 hall.
const K = preload("res://tools/art/g13_floor_kit.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const LX := 6.0
const LY := 9.0
const TA := 0.80            # track A (wall side), centre line, local x
const TB := 2.20            # track B (platform side): 5.6 m from A, 3.2 m from the platform edge
const EDGE := 3.0           # platform edge
const SH := 3.0             # the freight lift takes local x 3..6, y 0..3
const DOOR := [3.0, 6.0]    # the 12 m vehicle door, local y
const CUT := 1.1            # walls on the camera's side are cut at 1.1 m
const WT := 7.35            # wall height
const RUNWAY := 6.3         # crane rail height
const HT := [6.9, 8.4, 10.6, 12.1]      # hub tracks, centre lines
const A22 := 0.41421356     # tan 22.5 deg: every turnout leaves at one facing step

const SLAB := Color8(98, 98, 92)
const SLAB_D := Color8(80, 80, 75)
const SLAB_N := Color8(142, 142, 132)      # fresh concrete
const RAIL := Color8(196, 198, 190)
const RAIL_N := Color8(236, 240, 236)
const GROOVE := Color8(34, 34, 32)
const WALL := Color8(116, 116, 108)
const WALL_D := Color8(92, 92, 86)
const YEL := Color8(214, 168, 58)
const RED := Color8(214, 52, 40)
const GREEN := Color8(70, 220, 110)
const AMB := Color8(255, 176, 48)
const LAMP := Color8(255, 236, 190)
const RUST := Color8(126, 82, 52)
const STEEL := Color8(120, 124, 122)
const STEEL_D := Color8(70, 74, 72)
const OLIVE := Color8(92, 98, 80)
const OLIVE_D := Color8(62, 66, 54)
const ROCK := Color8(88, 78, 66)
const SOOT := Color8(24, 22, 20)
const UP := Vector3(0, 0, 1)


static func v(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


# ================================================================== track (flush with the road: two grooved rails in a 4 m slab)
## a -> c centre line in tiles. mode: laid, relaid, bed (slab and fastenings only), prep (strip cut out of the floor, reinforcement).
static func track(pt: Dictionary, a: Vector2, c: Vector2, mode := "laid", slab := true, step := 0.1625) -> void:
	var d := (c - a)
	var ln := d.length()
	if ln < 0.01:
		return
	var u := d / ln
	var n := Vector2(-u.y, u.x)
	var z := 0.012
	var q := func(s: float, o: float, zz: float) -> Vector3:
		var p := a + u * s + n * o
		return Vector3(p.x, p.y, zz)
	if slab:
		var col := SLAB_N if mode == "relaid" else SLAB
		if mode == "prep":
			col = Color8(62, 56, 48)
		K.pg(pt, [q.call(0.0, -0.5, z), q.call(ln, -0.5, z), q.call(ln, 0.5, z), q.call(0.0, 0.5, z)], col)
		var j := 0.0
		while j <= ln + 0.001:                     # slab joints every 4 m
			K.ln(pt, q.call(j, -0.5, z + 0.002), q.call(j, 0.5, z + 0.002), SLAB_D if mode != "prep" else RUST, UP)
			j += 1.0
		for s: float in [-0.5, 0.5]:
			K.ln(pt, q.call(0.0, s, z + 0.002), q.call(ln, s, z + 0.002), SLAB_D, UP)
	if mode == "prep":                             # bars both ways
		var i := 0.15
		while i < ln:
			K.ln(pt, q.call(i, -0.42, z + 0.004), q.call(i, 0.42, z + 0.004), RUST, UP)
			i += 0.2
		for o: float in [-0.36, -0.12, 0.12, 0.36]:
			K.ln(pt, q.call(0.0, o, z + 0.004), q.call(ln, o, z + 0.004), RUST.lightened(0.15), UP)
		return
	var i2 := step * 0.5
	while i2 < ln:                                 # rail seats: a pale hump under each rail with its clip
		for o: float in [-0.25, 0.25]:
			K.ln(pt, q.call(i2, o - 0.075, z + 0.004), q.call(i2, o + 0.075, z + 0.004), SLAB_D.darkened(0.2) if mode != "relaid" else SLAB.darkened(0.1), UP)
		i2 += step
	K.ln(pt, q.call(0.0, 0.0, z + 0.004), q.call(ln, 0.0, z + 0.004), SLAB_D.darkened(0.25), UP)      # the drain and cable slot
	if mode == "bed":
		return
	for o: float in [-0.25, 0.25]:
		K.pg(pt, [q.call(0.0, o - 0.03, z + 0.005), q.call(ln, o - 0.03, z + 0.005), q.call(ln, o + 0.03, z + 0.005), q.call(0.0, o + 0.03, z + 0.005)], GROOVE)
		K.ln(pt, q.call(0.0, o, z + 0.007), q.call(ln, o, z + 0.007), RAIL_N if mode == "relaid" else RAIL, UP)
	if mode == "relaid":                           # fresh welds
		for s: float in [0.12, 0.88]:
			for o: float in [-0.25, 0.25]:
				K.pg(pt, [q.call(ln * s - 0.04, o - 0.05, z + 0.008), q.call(ln * s + 0.04, o - 0.05, z + 0.008), q.call(ln * s + 0.04, o + 0.05, z + 0.008), q.call(ln * s - 0.04, o + 0.05, z + 0.008)], RUST)


## A quarter curve inside one tile, from the middle of side s0 to the middle of side s1 (sides 0 +x, 1 +y, 2 -x, 3 -y), about the shared corner.
static func track_corner(pt: Dictionary, o: Vector2, s0: int, s1: int, mode := "laid") -> void:
	var dir := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]
	var c: Vector2 = o + Vector2(0.5, 0.5) + (dir[s0] + dir[s1]) * 0.5
	var a0: float = (-dir[s1] as Vector2).angle()
	var a1: float = (-dir[s0] as Vector2).angle()
	var da := wrapf(a1 - a0, -PI, PI)
	var n := 8
	var z := 0.012
	var p := func(i: float, r: float, zz: float) -> Vector3:
		var t := a0 + da * i / n
		return Vector3(c.x + cos(t) * r, c.y + sin(t) * r, zz)
	for i in n:
		var col := SLAB_N if mode == "relaid" else SLAB if mode != "prep" else Color8(62, 56, 48)
		K.pg(pt, [p.call(i, 0.02, z), p.call(i, 0.98, z), p.call(i + 1, 0.98, z), p.call(i + 1, 0.02, z)], col)
		if mode == "prep":
			K.ln(pt, p.call(i, 0.1, z + 0.004), p.call(i, 0.92, z + 0.004), RUST, UP)
			continue
		for r: float in [0.25, 0.75]:
			K.ln(pt, p.call(i + 0.5, r - 0.075, z + 0.004), p.call(i + 0.5, r + 0.075, z + 0.004), SLAB_D.darkened(0.2), UP)
			if mode != "bed":
				K.pg(pt, [p.call(i, r - 0.03, z + 0.005), p.call(i + 1, r - 0.03, z + 0.005), p.call(i + 1, r + 0.03, z + 0.005), p.call(i, r + 0.03, z + 0.005)], GROOVE)
				K.ln(pt, p.call(i, r, z + 0.007), p.call(i + 1, r, z + 0.007), RAIL_N if mode == "relaid" else RAIL, UP)


## The hole a cut leaves on a tile whose track runs along u: a crater through the slab, the rails torn up and bent, bars and lumps.
static func cut_mark(S: Array, o: Vector2, along_x: bool) -> void:
	var c := o + Vector2(0.5, 0.5)
	var pt := M.part(S, -1)
	for ring in 3:
		var pts: Array = []
		for i in 12:
			var t := TAU * i / 12.0
			var r: float = [0.46, 0.36, 0.22][ring] * (0.8 + 0.2 * sin(i * 2.7 + ring))
			pts.append(v(c.x + cos(t) * r, c.y + sin(t) * r, 0.03 + ring * 0.002))
		K.pg(pt, pts, [Color8(58, 50, 42), Color8(34, 29, 25), SOOT][ring])
	var p3 := M.part(S, 1)
	for s: float in [-0.25, 0.25]:
		for e: float in [-1.0, 1.0]:
			var a := Vector2(e * 0.5, s)
			var m := Vector2(e * 0.3, s * 1.05)
			var t := Vector2(e * 0.12, s * (1.7 if s > 0.0 else 1.25))
			if not along_x:
				a = Vector2(a.y, a.x)
				m = Vector2(m.y, m.x)
				t = Vector2(t.y, t.x)
			K.beam(p3, v(c.x + a.x, c.y + a.y, 0.03), v(c.x + m.x, c.y + m.y, 0.3), 0.14, 0.14, RAIL.darkened(0.25))
			K.beam(p3, v(c.x + m.x, c.y + m.y, 0.3), v(c.x + t.x, c.y + t.y, 1.05 + 0.3 * e * signf(s)), 0.14, 0.14, RUST)
	for i in 9:
		var t := TAU * i / 9.0 + 0.4
		var r := 0.38 + 0.06 * sin(i * 3.1)
		var h := 0.18 + 0.2 * absf(sin(i * 1.9))
		var w := 0.04 + 0.03 * absf(sin(i * 2.3))
		K.bx(p3, c.x + cos(t) * r - w, c.x + cos(t) * r + w, c.y + sin(t) * r - w * 0.8, c.y + sin(t) * r + w * 0.8, 0.0, h, SLAB_N.darkened(0.25) if i % 3 else ROCK, Vector3(0.06, 0.08, 0.05))


## Track-laying on a tile, k 0..3: 0 the strip cut out with its bars, 1 the slab cast with rail seats, 2 the rails lying in, gauge bars and clamps, 3 being welded.
static func lay_mark(S: Array, o: Vector2, along_x: bool, k: int) -> void:
	var a := o + (Vector2(0, 0.5) if along_x else Vector2(0.5, 0))
	var c := a + (Vector2(1, 0) if along_x else Vector2(0, 1))
	var pt := M.part(S, -1)
	track(pt, a, c, ["prep", "bed", "bed", "laid"][k])
	var p := M.part(S, 1)
	var q := func(s: float, off: float, z: float) -> Vector3: return v(a.x + s, a.y + off, z) if along_x else v(a.x + off, a.y + s, z)
	if k == 0:
		for i in 3:
			K.beam(p, q.call(0.15 + i * 0.3, -0.55, 0.1), q.call(0.15 + i * 0.3, 0.55, 0.1), 0.12, 0.1, K.STEEL_D if i % 2 else Color8(120, 98, 70))
	if k == 2:
		for off: float in [-0.25, 0.25]:
			K.beam(p, q.call(0.0, off, 0.16), q.call(1.0, off, 0.16), 0.12, 0.16, RAIL_N)
		for s: float in [0.2, 0.55, 0.9]:
			K.rod(p, q.call(s, -0.34, 0.3), q.call(s, 0.34, 0.3), 0.05, YEL)
	if k == 3:
		for off: float in [-0.25, 0.25]:
			var w: Vector3 = q.call(0.5, off, 0.1)
			K.bx(p, w.x - 0.06, w.x + 0.06, w.y - 0.06, w.y + 0.06, 0.0, 0.5, STEEL_D)
			K.glow(p, w + v(0, 0, 0.4), 0.4, Color(1.0, 0.75, 0.35, 0.4))
			K.pg(p, [w + v(-0.03, 0, 0.5), w + v(0.03, 0, 0.5), w + v(0, 0, 0.95)], Color8(255, 246, 214), Vector3.ZERO)


## A turnout: the straight track a -> c is drawn already; this adds the diverging rails, the frog, check rails and the two moving blades.
## p = the blade tips' place on the straight centre line, sx = way it diverges (+1 / -1 along x), sy = side (+1 / -1), t 0 straight .. 1 diverging.
static func turnout(pt: Dictionary, p: Vector2, sx: float, sy: float, t: float, what := "all", through := true) -> void:
	var z := 0.024
	var path := func(s: float, o: float) -> Vector2:       # centre line of the diverging route: a curve of 0.9 tiles, then 22.5 degrees
		var k := clampf(s / 0.9, 0.0, 1.0)
		var y := 0.5 * 0.9 * k * k * A22 + maxf(0.0, s - 0.9) * A22
		var g := A22 * k
		var nn := Vector2(-g, 1.0).normalized()
		return p + Vector2(sx * (s + nn.x * o), sy * (y + nn.y * o))
	if what != "blades":
		var n := 12
		var far := 1.9
		for i in n:
			var s0 := far * i / n
			var s1 := far * (i + 1) / n
			var a: Vector2 = path.call(s0, -0.5)
			var b: Vector2 = path.call(s1, -0.5)
			var c: Vector2 = path.call(s1, 0.5)
			var d: Vector2 = path.call(s0, 0.5)
			K.pg(pt, [v(a.x, a.y, 0.0122), v(b.x, b.y, 0.0122), v(c.x, c.y, 0.0122), v(d.x, d.y, 0.0122)], SLAB)
		for i in n:
			var s0 := far * i / n
			var s1 := far * (i + 1) / n
			for o: float in [-0.25, 0.25]:
				if s1 < 0.8:
					continue
				var a2: Vector2 = path.call(s0, o)
				var b2: Vector2 = path.call(s1, o)
				K.ln(pt, v(a2.x, a2.y + 0.02, z - 0.002), v(b2.x, b2.y + 0.02, z - 0.002), GROOVE, UP)
				K.ln(pt, v(a2.x, a2.y, z), v(b2.x, b2.y, z), RAIL, UP)
		if not through:
			return                              # a plain curve into the end of a road: no straight rails, no frog
		for o: float in [-0.25, 0.25]:      # the straight rails again, over the added slab
			K.ln(pt, v(p.x, p.y + o + 0.02, z), v(p.x + sx * far, p.y + o + 0.02, z), GROOVE, UP)
			K.ln(pt, v(p.x, p.y + o, z + 0.001), v(p.x + sx * far, p.y + o, z + 0.001), RAIL, UP)
			K.ln(pt, v(p.x + sx * 1.3, p.y + o * 0.8, z + 0.001), v(p.x + sx * 1.75, p.y + o * 0.8, z + 0.001), RUST, UP)      # check rail
		var fx := 0.9 + (0.5 - 0.5 * 0.9 * A22) / A22
		K.pg(pt, [v(p.x + sx * (fx - 0.12), p.y + sy * 0.25, z + 0.002), v(p.x + sx * (fx + 0.14), p.y + sy * 0.21, z + 0.002), v(p.x + sx * (fx + 0.14), p.y + sy * 0.29, z + 0.002)], RAIL_N)   # frog nose
	if what != "bed":
		var open := 0.085                   # 0.34 m drawn, twice the real throw, so it reads at 10 px a metre
		for o: float in [-0.25, 0.25]:
			var side := o * sy               # + the rail on the diverging side
			# the blade by the straight rail lies closed on the side opposite to the set route
			var gap: float = (1.0 - t) * open if side < 0.0 else t * open
			var tip := v(p.x, p.y + o - signf(o) * gap, z + 0.004)
			var heel2: Vector2 = path.call(0.8, o)
			var heel := v(heel2.x, heel2.y, z + 0.004) if side < 0.0 else v(p.x + sx * 0.8, p.y + o, z + 0.004)
			K.ln(pt, tip + v(0, 0.02), heel + v(0, 0.02), GROOVE, UP)
			K.ln(pt, tip, heel, RAIL_N, UP)
		for s: float in [0.05, 0.3]:        # stretcher bars move with them
			var y0 := p.y - 0.2 + (t - 0.5) * open
			K.ln(pt, v(p.x + sx * s, y0, z + 0.003), v(p.x + sx * s, y0 + 0.4, z + 0.003), YEL, UP)


## The point machine beside the blades with its rod and the target that shows how the road lies: a green bar along, a yellow arrow aside.
static func point_machine(S: Array, p: Vector2, sx: float, sy: float, t: float) -> void:
	var y := p.y - sy * 0.62
	var pt := M.part(S, 1)
	K.bx(pt, p.x + sx * 0.05 - 0.13, p.x + sx * 0.05 + 0.13, y - 0.09, y + 0.09, 0.0, 0.42, YEL)
	K.bx(pt, p.x + sx * 0.05 - 0.1, p.x + sx * 0.05 + 0.1, y - 0.07, y + 0.07, 0.42, 0.5, STEEL_D)
	K.rod(pt, v(p.x + sx * 0.05, y, 0.12), v(p.x + sx * 0.05, p.y - sy * (0.28 - 0.06 * (t - 0.5)), 0.12), 0.05, STEEL)
	K.rod(pt, v(p.x + sx * 0.12, y, 0.5), v(p.x + sx * 0.12, y, 1.25), 0.04, STEEL_D)
	var c := v(p.x + sx * 0.12, y, 1.45)
	var w := lerpf(0.09, 0.02, absf(t - 0.5) * 0.0 + (1.0 - absf(t * 2.0 - 1.0)))
	var col := GREEN if t < 0.5 else YEL
	K.pg(pt, [c + v(-w, -w * 0.4, 0.22), c + v(w, w * 0.4, 0.22), c + v(w, w * 0.4, -0.22), c + v(-w, -w * 0.4, -0.22)], Color8(20, 20, 18), Vector3.ZERO)
	K.pg(pt, [c + v(-w * 0.6, -w * 0.2, 0.12), c + v(w * 0.6, w * 0.2, 0.12), c + v(w * 0.6, w * 0.2, -0.12), c + v(-w * 0.6, -w * 0.2, -0.12)], col, Vector3.ZERO)


## A two-lamp tunnel signal on a post: aspect red, green or off (-1).
static func signal_mast(S: Array, x: float, y: float, aspect: int, h := 3.1) -> void:
	var pt := M.part(S, 1)
	K.cz(pt, x, y, 0.0, 0.18, 0.28, WALL_D, 8)
	K.rod(pt, v(x, y, 0.18), v(x, y, h - 0.9), 0.07, STEEL_D)
	K.bx(pt, x - 0.075, x + 0.075, y - 0.06, y + 0.06, h - 1.0, h + 0.1, Color8(26, 28, 26))
	for i in 2:
		var on := aspect == i
		var c: Color = [RED, GREEN][i]
		var z := h - 0.2 - i * 0.48
		for nl: Vector3 in [Vector3(1, 0, 0), Vector3(0, 1, 0)]:
			var o := v(0.08, 0.0) if nl.x > 0.0 else v(0.0, 0.065)
			var w := v(0.0, 0.04) if nl.x > 0.0 else v(0.045, 0.0)
			K.pg(pt, [v(x, y, z - 0.15) + o - w, v(x, y, z - 0.15) + o + w, v(x, y, z + 0.15) + o + w, v(x, y, z + 0.15) + o - w], c if on else c.darkened(0.75), nl)
		if on:
			K.glow(pt, v(x + 0.06, y + 0.06, z), 0.7, Color(c.r, c.g, c.b, 0.28))


# ================================================================== walls and the tunnel mouths
## Lined wall along x at y = c (axis "n") or along y at x = c ("w"), from a to b: panels, dado, cable tray, lamps.
static func wall(S: Array, axis: String, c: float, a: float, b: float, lit := true, gaps: Array = []) -> void:
	var pt := M.part(S, 0)
	var P := func(u: float, d: float, z: float) -> Vector3: return v(u, c + d, z) if axis == "n" else v(c + d, u, z)
	var nl := Vector3(0, 1, 0) if axis == "n" else Vector3(1, 0, 0)
	var spans: Array = []
	var x := a
	for g: Array in gaps:
		spans.append([x, g[0]])
		x = g[1]
	spans.append([x, b])
	for sp: Array in spans:
		if float(sp[1]) - float(sp[0]) < 0.05:
			continue
		if axis == "n":
			K.bx(pt, sp[0], sp[1], c - 0.3, c, 0.0, WT, WALL, Vector3.ZERO, {"edge": false})
		else:
			K.bx(pt, c - 0.3, c, sp[0], sp[1], 0.0, WT, WALL, Vector3.ZERO, {"edge": false})
		var u: float = ceil(float(sp[0]))
		while u < float(sp[1]):
			K.ln(pt, P.call(u, 0.01, 0.0), P.call(u, 0.01, WT), WALL_D, nl)
			u += 1.0
		for z: float in [2.4, 4.9]:
			K.ln(pt, P.call(sp[0], 0.01, z), P.call(sp[1], 0.01, z), WALL_D, nl)
		K.pg(pt, [P.call(sp[0], 0.012, 0.0), P.call(sp[1], 0.012, 0.0), P.call(sp[1], 0.012, 0.55), P.call(sp[0], 0.012, 0.55)], WALL_D.darkened(0.25), nl)
		K.ln(pt, P.call(sp[0], 0.014, 0.6), P.call(sp[1], 0.014, 0.6), YEL.darkened(0.2), nl)
		for z: float in [5.6, 5.75, 5.9]:
			K.ln(pt, P.call(sp[0], 0.02, z), P.call(sp[1], 0.02, z), [Color8(38, 38, 36), Color8(120, 60, 44), Color8(38, 38, 36)][int((z - 5.59) / 0.15)], nl)
		u = float(sp[0]) + 0.5
		while u < float(sp[1]):
			K.pg(pt, [P.call(u - 0.16, 0.02, 4.45), P.call(u + 0.16, 0.02, 4.45), P.call(u + 0.16, 0.02, 4.75), P.call(u - 0.16, 0.02, 4.75)], LAMP if lit else Color8(70, 70, 64), nl)
			if lit:
				K.pg(pt, [P.call(u - 0.42, 0.018, 3.2), P.call(u + 0.42, 0.018, 3.2), P.call(u + 0.22, 0.018, 4.45), P.call(u - 0.22, 0.018, 4.45)], Color(1.0, 0.92, 0.7, 0.10), nl)
			u += 2.0


## Points of the double-track arch in a wall (u along the wall in tiles, z metres): straight sides, then a segmental crown.
static func arch(u0: float, u1: float, spring := 3.4, crown := 6.35, n := 14) -> Array:
	var out: Array = [Vector2(u0, 0.0)]
	var m := (u0 + u1) * 0.5
	var h := (u1 - u0) * 0.5
	for i in n + 1:
		var t := PI - PI * i / n
		out.append(Vector2(m + cos(t) * h, spring + sin(t) * (crown - spring)))
	out.append(Vector2(u1, 0.0))
	return out


static func at(axis: String, c: float, u: float, d: float, z: float) -> Vector3:
	return v(u, c - d, z) if axis == "n" else v(c - d, u, z)


## What shows inside a mouth: floor with the tracks, the lined far side, going dark in 8 m. Draw it alone and clip it with arch().
static func bore(S: Array, axis: String, c: float, u0: float, u1: float, tracks: Array, lit := true) -> void:
	var pt := M.part(S, 0)
	var bands := 10
	var dep := 2.3
	var ring := arch(u0, u1)
	for i in bands:
		var d0 := dep * i / bands
		var d1 := dep * (i + 1) / bands
		var k := pow(1.0 - (i + 0.5) / bands, 1.7) * (1.0 if lit else 0.45)
		var f := func(col: Color) -> Color: return Color(col.r * k, col.g * k, col.b * k)
		K.pg(pt, [at(axis, c, u0, d0, 0.0), at(axis, c, u1, d0, 0.0), at(axis, c, u1, d1, 0.0), at(axis, c, u0, d1, 0.0)], f.call(SLAB_D), Vector3.ZERO)
		for tu: float in tracks:
			K.pg(pt, [at(axis, c, tu - 0.5, d0, 0.01), at(axis, c, tu + 0.5, d0, 0.01), at(axis, c, tu + 0.5, d1, 0.01), at(axis, c, tu - 0.5, d1, 0.01)], f.call(SLAB), Vector3.ZERO)
			for o: float in [-0.25, 0.25]:
				K.ln(pt, at(axis, c, tu + o, d0, 0.02), at(axis, c, tu + o, d1, 0.02), f.call(RAIL))
		for j in ring.size() - 1:
			if j > ring.size() / 2:
				break
			var a: Vector2 = ring[j]
			var b: Vector2 = ring[j + 1]
			var sh := 1.0 - 0.45 * float(j) / (ring.size() / 2.0)
			var wc := WALL.darkened(1.0 - sh) if i % 2 == 0 else WALL_D.darkened(1.0 - sh)
			K.pg(pt, [at(axis, c, a.x, d0, a.y), at(axis, c, b.x, d0, b.y), at(axis, c, b.x, d1, b.y), at(axis, c, a.x, d1, a.y)], f.call(wc), Vector3.ZERO)
		if i % 4 == 1 and lit:
			K.pg(pt, [at(axis, c, u0 + 0.02, d0, 3.3), at(axis, c, u0 + 0.02, d1, 3.3), at(axis, c, u0 + 0.02, d1, 3.65), at(axis, c, u0 + 0.02, d0, 3.65)], LAMP.darkened(0.3 * (1.0 - k)), Vector3.ZERO)
			K.ln(pt, at(axis, c, u0 + 0.02, d0, 1.2), at(axis, c, u0 + 0.02, d1, 1.2), f.call(YEL), Vector3.ZERO)


## The wall round a mouth and its ring of voussoirs (the wall itself is left out between u0 and u1, this fills it down to the arch).
static func mouth_frame(S: Array, axis: String, c: float, u0: float, u1: float) -> void:
	var pt := M.part(S, 0.2)
	var nl := Vector3(0, 1, 0) if axis == "n" else Vector3(1, 0, 0)
	var ring := arch(u0, u1)
	for j in ring.size() - 1:                       # spandrels
		var a: Vector2 = ring[j]
		var b: Vector2 = ring[j + 1]
		if absf(a.x - b.x) > 0.001:
			K.pg(pt, [at(axis, c, a.x, 0.0, a.y), at(axis, c, b.x, 0.0, b.y), at(axis, c, b.x, 0.0, WT), at(axis, c, a.x, 0.0, WT)], WALL.darkened(0.06), nl)
	var m := (u0 + u1) * 0.5
	var out: Array = []
	for q: Vector2 in ring:
		var o := Vector2((q.x - m) * 1.0, 0.0)
		out.append(Vector2(q.x + signf(q.x - m) * 0.14 * minf(1.0, absf(q.x - m) / 0.8 + 0.25), q.y + (0.0 if q.y <= 0.01 else 0.5 if q.y > 3.41 else 0.1)))
	for j in ring.size() - 1:
		K.pg(pt, [at(axis, c, ring[j].x, -0.02, ring[j].y), at(axis, c, ring[j + 1].x, -0.02, ring[j + 1].y), at(axis, c, out[j + 1].x, -0.02, out[j + 1].y), at(axis, c, out[j].x, -0.02, out[j].y)],
			SLAB_N.darkened(0.08 + 0.12 * (j % 2)), nl)
		K.ln(pt, at(axis, c, ring[j].x, -0.03, ring[j].y), at(axis, c, ring[j + 1].x, -0.03, ring[j + 1].y), GROOVE, nl)
	for e in [[u0, 1.0], [u1, -1.0]]:               # striped jambs and a red marker lamp
		for i in 6:
			K.ln(pt, at(axis, c, float(e[0]) - e[1] * 0.06, -0.035, 0.1 + i * 0.5), at(axis, c, float(e[0]) - e[1] * 0.06, -0.035, 0.6 + i * 0.5), YEL if i % 2 == 0 else GROOVE, nl)


static func low_wall(pt: Dictionary, x0: float, x1: float, y0: float, y1: float) -> void:
	K.bx(pt, x0, x1, y0, y1, 0.0, CUT, WALL)
	K.pg(pt, [v(x0 + 0.03, y0 + 0.03, CUT + 0.01), v(x1 - 0.03, y0 + 0.03, CUT + 0.01), v(x1 - 0.03, y1 - 0.03, CUT + 0.01), v(x0 + 0.03, y1 - 0.03, CUT + 0.01)], Color8(54, 52, 48))


# ================================================================== the station wing
## Floors: painted after the concrete tiles. what: "track" strip slabs etc.
static func station_floor(S: Array, tr := "laid") -> void:
	var pt := M.part(S, -2)
	K.pg(pt, [v(0, 0, 0.005), v(EDGE, 0, 0.005), v(EDGE, LY, 0.005), v(0, LY, 0.005)], Color8(72, 72, 67))
	for t: float in [TA, TB]:
		track(pt, Vector2(t, 0), Vector2(t, LY), tr)
	for y in range(0, 36):                                        # platform edge: a hazard strip and a pale safety line
		K.pg(pt, [v(EDGE, y * 0.25, 0.014), v(EDGE + 0.12, y * 0.25, 0.014), v(EDGE + 0.12, y * 0.25 + 0.25, 0.014), v(EDGE, y * 0.25 + 0.25, 0.014)], YEL if y % 2 == 0 else GROOVE)
	K.pg(pt, [v(EDGE + 0.3, SH, 0.014), v(EDGE + 0.36, SH, 0.014), v(EDGE + 0.36, LY, 0.014), v(EDGE + 0.3, LY, 0.014)], Color(0.85, 0.84, 0.76, 0.8))
	var dash := Color(0.86, 0.68, 0.24, 0.75)                     # lay-down box under the crane, lanes from the door to the lift and to the train
	for e in [[3.5, 4.1, 4.3, 4.1], [4.3, 4.1, 4.3, 7.1], [4.3, 7.1, 3.5, 7.1], [3.5, 7.1, 3.5, 4.1]]:
		K.ln(pt, v(e[0], e[1], 0.015), v(e[2], e[3], 0.015), dash, UP)
		K.ln(pt, v(e[0] + 0.02, e[1] + 0.02, 0.015), v(e[2] + 0.02, e[3] + 0.02, 0.015), dash, UP)
	for i in 6:
		K.ln(pt, v(3.6 + i * 0.12, 4.12, 0.015), v(3.5, 4.24 + i * 0.12, 0.015), Color(0.86, 0.68, 0.24, 0.4), UP)
	for lane: float in [4.5, 5.5]:                               # three lanes run onto the lift deck
		for i in 4:
			K.ln(pt, v(lane + 0.0, SH + 0.1 + i * 0.3, 0.015), v(lane, SH + 0.25 + i * 0.3, 0.015), Color(0.9, 0.9, 0.84, 0.7), UP)


static func station_back(S: Array, lit := true) -> void:
	wall(S, "w", 0.0, 0.0, LY, lit)
	wall(S, "n", 0.0, 0.0, LX, lit, [[0.12, 2.9]])
	mouth_frame(S, "n", 0.0, 0.12, 2.9)
	var pt := M.part(S, 0.4)
	# refuge walkway along the wall with its rail, and the west crane runway on brackets
	K.bx(pt, 0.0, 0.22, 0.0, LY, 0.0, 0.5, WALL_D)
	for i in 10:
		K.rod(pt, v(0.2, i * 1.0 + 0.05, 0.5), v(0.2, i * 1.0 + 0.05, 1.5), 0.04, YEL)
	K.rod(pt, v(0.2, 0.05, 1.5), v(0.2, LY - 0.05, 1.5), 0.04, YEL)
	K.bx(pt, 0.02, 0.14, SH + 0.1, LY, RUNWAY - 0.45, RUNWAY, OLIVE)
	for i in 6:
		K.beam(pt, v(0.0, SH + 0.5 + i * 1.05, RUNWAY - 1.2), v(0.1, SH + 0.5 + i * 1.05, RUNWAY - 0.45), 0.2, 0.15, OLIVE_D)
	K.ln(pt, v(0.08, SH + 0.1, RUNWAY + 0.01), v(0.08, LY, RUNWAY + 0.01), RAIL, UP)
	# destination board over the walkway: lamps only, no writing
	K.bx(pt, 0.02, 0.1, 1.1, 2.6, 3.0, 4.0, Color8(26, 28, 26))
	for i in 5:
		K.pg(pt, [v(0.105, 1.2 + i * 0.28, 3.5), v(0.105, 1.38 + i * 0.28, 3.5), v(0.105, 1.38 + i * 0.28, 3.8), v(0.105, 1.2 + i * 0.28, 3.8)], (AMB if i < 3 else Color8(70, 54, 26)) if lit else Color8(40, 36, 30), Vector3(1, 0, 0))


## The freight lift's fixed parts at this floor: the pit under the deck, guide columns on the far side, counterweight guides, head sheaves.
static func lift_back(S: Array, lit := true) -> void:
	var pt := M.part(S, 0.5)
	for x: float in [SH + 0.12, LX - 0.12]:                      # far columns: riveted H section with a rack
		K.bx(pt, x - 0.12, x + 0.12, 0.06, 0.3, 0.0, WT + 0.6, OLIVE)
		for i in 15:
			K.ln(pt, v(x - 0.06, 0.305, 0.3 + i * 0.5), v(x + 0.06, 0.305, 0.3 + i * 0.5), RAIL if i % 2 == 0 else GROOVE, Vector3(0, 1, 0))
	for x: float in [3.95, 5.05]:                                 # counterweight guides on the north wall
		K.bx(pt, x - 0.04, x + 0.04, 0.02, 0.12, 0.0, WT + 0.6, STEEL)
	K.bx(pt, SH, LX, 0.0, 0.34, WT + 0.15, WT + 0.6, OLIVE_D)     # head beam (the machine room is over the surface hatch; these are the floor's idlers)


static func lift_pit(S: Array) -> void:
	var pt := M.part(S, -1)
	K.bx(pt, SH, LX, -0.05, 0.02, -3.0, 0.0, WALL_D.darkened(0.3), Vector3.ZERO, {"edge": false})
	K.bx(pt, SH - 0.05, SH + 0.02, 0.0, SH, -3.0, 0.0, WALL_D.darkened(0.15), Vector3.ZERO, {"edge": false})
	K.bx(pt, SH, LX, 0.0, SH, -3.2, -3.0, Color8(34, 34, 32), Vector3.ZERO, {"edge": false})
	for x: float in [3.8, 5.2]:                                   # two buffer springs
		K.cz(pt, x, 1.5, -3.0, -1.4, 0.5, RUST, 10)
		K.cz(pt, x, 1.5, -1.4, -1.2, 0.7, STEEL, 10)
	K.haz(pt, v(SH, 0.02, -0.15), v(LX, 0.02, -0.15), 12, Vector3(0, 1, 0))
	K.haz(pt, v(SH + 0.02, 0.0, -0.15), v(SH + 0.02, SH, -0.15), 12, Vector3(1, 0, 0))


## Near guide columns: drawn sorted, in front of what stands on the deck.
static func lift_post(S: Array, x: float) -> void:
	var pt := M.part(S, 1)
	K.bx(pt, x - 0.12, x + 0.12, SH - 0.12, SH + 0.12, 0.0, WT + 0.6, OLIVE)
	for i in 15:
		K.ln(pt, v(x - 0.06, SH + 0.125, 0.3 + i * 0.5), v(x + 0.06, SH + 0.125, 0.3 + i * 0.5), RAIL if i % 2 == 0 else GROOVE, Vector3(0, 1, 0))
	K.haz(pt, v(x + 0.125, SH + 0.1, 0.0), v(x + 0.125, SH + 0.1, 2.4), 6, Vector3(1, 0, 0))


## The deck, top at z = 0 of its own sprite: 12 x 12 m truss, three lanes, brake wedges at the corners, rope sockets on the two sides.
static func lift_deck(S: Array, wedge := 0.0) -> void:
	var pt := M.part(S, 0.1)
	var x0 := SH + 0.05
	var x1 := LX - 0.05
	K.bx(pt, x0, x1, 0.05, SH - 0.02, -0.25, 0.0, STEEL_D)
	for y: float in [0.3, 1.5, 2.88]:
		K.bx(pt, x0 + 0.1, x1 - 0.1, y - 0.05, y + 0.05, -1.1, -0.25, OLIVE)
	K.bx(pt, x1 - 0.16, x1 - 0.06, 0.1, SH - 0.1, -1.1, -0.25, OLIVE)
	for i in 5:
		K.beam(pt, v(x0 + 0.2 + i * 0.55, SH - 0.06, -1.05), v(x0 + 0.45 + i * 0.55, SH - 0.06, -0.3), 0.08, 0.1, OLIVE_D)
		K.beam(pt, v(x1 - 0.05, 0.2 + i * 0.55, -1.05), v(x1 - 0.05, 0.45 + i * 0.55, -0.3), 0.08, 0.1, OLIVE_D)
	for i in 24:
		K.ln(pt, v(x0 + 0.06, 0.12 + i * 0.12, 0.004), v(x1 - 0.06, 0.12 + i * 0.12, 0.004), Color8(98, 100, 96) if i % 2 == 0 else Color8(66, 70, 68), UP)
	for x: float in [SH + 1.0, SH + 2.0]:
		K.pg(pt, [v(x - 0.02, 0.15, 0.006), v(x + 0.02, 0.15, 0.006), v(x + 0.02, SH - 0.1, 0.006), v(x - 0.02, SH - 0.1, 0.006)], YEL)
	K.haz(pt, v(x0, SH - 0.05, 0.008), v(x1, SH - 0.05, 0.008), 18, UP)
	K.haz(pt, v(x1 - 0.03, 0.05, 0.008), v(x1 - 0.03, SH, 0.008), 18, UP)
	for x: float in [x0 + 0.08, x1 - 0.08]:
		for y: float in [0.14, SH - 0.14]:                        # wedge brakes that bite the rack
			K.bx(pt, x - 0.09, x + 0.09, y - 0.09, y + 0.09, -0.3, 0.35, YEL if wedge < 0.5 else RED)
		for y: float in [0.8, 2.2]:                               # rope sockets
			K.bx(pt, x - 0.05, x + 0.05, y - 0.07, y + 0.07, 0.0, 0.5, STEEL)
	K.pg(pt, [v(4.3, 1.3, 0.007), v(4.7, 1.3, 0.007), v(4.7, 1.7, 0.007), v(4.3, 1.7, 0.007)], Color8(79, 125, 176))


## Hoist ropes for one metre of height at the four sockets (tiled upward by the game) or, for a sheet, zl metres long.
static func lift_ropes(S: Array, z0: float, z1: float) -> void:
	var pt := M.part(S, 0.3)
	for x: float in [SH + 0.13, LX - 0.13]:
		for y: float in [0.8, 2.2]:
			for o: float in [-0.03, 0.03]:
				K.ln(pt, v(x + o, y, z0), v(x + o, y, z1), Color8(44, 44, 42))
				K.ln(pt, v(x + o + 0.012, y, z0), v(x + o + 0.012, y, z1), Color8(128, 128, 120))


## The counterweight, its foot at z = 0 of the sprite: cast blocks in a yoke.
static func counterweight(S: Array) -> void:
	var pt := M.part(S, 0.6)
	K.bx(pt, 4.02, 4.98, 0.04, 0.22, 0.0, 2.6, Color8(74, 66, 58))
	for i in 6:
		K.ln(pt, v(4.02, 0.225, 0.4 + i * 0.4), v(4.98, 0.225, 0.4 + i * 0.4), GROOVE, Vector3(0, 1, 0))
	K.bx(pt, 3.98, 5.02, 0.03, 0.24, 2.6, 2.9, YEL)
	for x: float in [4.2, 4.8]:
		K.ln(pt, v(x, 0.12, 2.9), v(x, 0.12, 5.6), Color8(60, 60, 56))


## Head sheave of one rope group, turned by a (radians).
static func sheave(S: Array, x: float, a: float) -> void:
	var pt := M.part(S, 0.7)
	M.cyl(pt, K._T, Vector3(x * 4.0, 0.42 * 4.0, WT + 0.1), Vector3(0, 1, 0), 0.62, 0.12, 14, L.rp(STEEL), {"cap_t": 2, "edge": false})
	for i in 5:
		var t := a + TAU * i / 5.0
		K.ln(pt, v(x, 0.455, WT + 0.1), v(x + cos(t) * 0.13, 0.455, WT + 0.1 + sin(t) * 0.52), GROOVE, Vector3(0, 1, 0))
	K.pg(pt, [v(x - 0.03, 0.457, WT), v(x + 0.03, 0.457, WT), v(x + 0.03, 0.457, WT + 0.2), v(x - 0.03, 0.457, WT + 0.2)], YEL, Vector3(0, 1, 0))


## The gate between the lift and the platform: a barred leaf that sinks into the sill; k 0 up (shut) .. 1 down (open).
static func lift_gate(S: Array, k: float) -> void:
	var pt := M.part(S, 1)
	var h := 1.5 * (1.0 - k)
	K.bx(pt, SH + 0.12, LX - 0.12, SH + 0.02, SH + 0.1, -0.02, 0.05, STEEL_D)
	if h > 0.05:
		for z: float in [0.12, 0.8, 1.45]:
			if z < h + 0.01:
				K.beam(pt, v(SH + 0.14, SH + 0.06, minf(z, h)), v(LX - 0.14, SH + 0.06, minf(z, h)), 0.09, 0.12, YEL)
		K.haz(pt, v(SH + 0.14, SH + 0.075, h), v(LX - 0.14, SH + 0.075, h), 14, Vector3(0, 1, 0))
		for i in 13:
			K.ln(pt, v(SH + 0.2 + i * 0.215, SH + 0.06, 0.0), v(SH + 0.2 + i * 0.215, SH + 0.06, h), STEEL)


# ------------------------------------------------------------------ the platform crane (an overhead bridge crane over both tracks and the lay-down box)
static func runway_east(S: Array) -> void:
	var pt := M.part(S, 1)
	K.bx(pt, 5.76, 5.9, SH + 0.2, LY - 0.1, RUNWAY - 0.45, RUNWAY, OLIVE)
	K.ln(pt, v(5.83, SH + 0.2, RUNWAY + 0.01), v(5.83, LY - 0.1, RUNWAY + 0.01), RAIL, UP)
	for y: float in [6.25, LY - 0.3]:
		K.bx(pt, 5.76, 5.9, y - 0.07, y + 0.07, 0.0, RUNWAY - 0.45, OLIVE)
		K.haz(pt, v(5.905, y + 0.06, 0.1), v(5.905, y + 0.06, 1.7), 5, Vector3(1, 0, 0))


const CRANE_Z := RUNWAY + 0.25
## The bridge at y = 0 of its own sprite, spanning local x 0.08 .. 5.83.
static func crane_bridge(S: Array, y: float) -> void:
	var pt := M.part(S, 1)
	for o: float in [-0.16, 0.16]:
		K.bx(pt, 0.02, 5.92, y + o - 0.05, y + o + 0.05, CRANE_Z, CRANE_Z + 0.75, YEL)
		K.ln(pt, v(0.05, y + o, CRANE_Z + 0.76), v(5.9, y + o, CRANE_Z + 0.76), RAIL, UP)
	for x: float in [0.08, 5.83]:
		K.bx(pt, x - 0.08, x + 0.08, y - 0.4, y + 0.4, RUNWAY, CRANE_Z + 0.2, STEEL_D)
	for i in 11:
		K.ln(pt, v(0.3 + i * 0.5, y + 0.212, CRANE_Z + 0.05), v(0.55 + i * 0.5, y + 0.212, CRANE_Z + 0.7), YEL.darkened(0.3), Vector3(0, 1, 0))


static func crane_trolley(S: Array, x: float, y: float, a := 0.0) -> void:
	var pt := M.part(S, 1.1)
	K.bx(pt, x - 0.24, x + 0.24, y - 0.24, y + 0.24, CRANE_Z + 0.78, CRANE_Z + 1.1, OLIVE_D)
	M.cyl(pt, K._T, Vector3(x * 4.0, y * 4.0, CRANE_Z + 1.35), Vector3(1, 0, 0), 0.34, 0.6, 10, L.rp(STEEL), {"edge": false})
	for i in 3:
		var t := a + TAU * i / 3.0
		K.ln(pt, v(x + 0.152, y, CRANE_Z + 1.35), v(x + 0.152, y + cos(t) * 0.08, CRANE_Z + 1.35 + sin(t) * 0.3), YEL, Vector3(1, 0, 0))
	K.bx(pt, x - 0.3, x - 0.14, y - 0.12, y + 0.12, CRANE_Z + 1.1, CRANE_Z + 1.5, YEL)


## The grab for four pallets (two rows of the freight car), lifting point at z = 0 of its sprite, fork tips 1.9 m below; k 0 forks out .. 1 under the load.
static func crane_grab(S: Array, x: float, y: float, z: float, k: float, laden := false) -> void:
	var pt := M.part(S, 1.2)
	K.bx(pt, x - 0.36, x + 0.36, y - 0.05, y + 0.05, z - 0.22, z, YEL)
	for o: float in [-0.18, 0.18]:
		K.bx(pt, x + o - 0.04, x + o + 0.04, y - 0.28, y + 0.28, z - 0.32, z - 0.18, YEL)
	for sx: float in [-0.34, 0.34]:
		var px := x + sx + signf(sx) * 0.07 * (1.0 - k)
		for o: float in [-0.2, 0.2]:
			K.rod(pt, v(px, y + o, z - 0.3), v(px, y + o, z - 1.75), 0.05, STEEL)
			K.rod(pt, v(px, y + o, z - 1.75), v(px - signf(sx) * 0.2, y + o, z - 1.75), 0.05, STEEL)
	if laden:
		var R := load("res://tools/art/g13_rail_model.gd")
		var T2 := M.sub(K._T, Vector3(x * 4.0, y * 4.0, z - 1.72), PI * 0.5)
		for i in 4:
			R.pallet(S, T2, Vector3(-0.505 if i < 2 else 0.505, -0.72 if i % 2 == 0 else 0.72, 0.0), i % 4)


# ------------------------------------------------------------------ platform things
static func booth(S: Array, x: float, y: float, lit := true) -> void:      # the platform master's cabin, 2.8 x 2.8 m
	var pt := M.part(S, 1)
	K.bx(pt, x - 0.35, x + 0.35, y - 0.35, y + 0.35, 0.0, 1.05, OLIVE)
	K.bx(pt, x - 0.33, x + 0.33, y - 0.33, y + 0.33, 1.05, 2.3, Color8(52, 78, 82) if lit else Color8(34, 42, 42))
	for s: float in [-0.33, 0.0, 0.33]:
		K.bx(pt, x + s - 0.02, x + s + 0.02, y + 0.31, y + 0.35, 1.05, 2.3, OLIVE_D)
		K.bx(pt, x + 0.31, x + 0.35, y + s - 0.02, y + s + 0.02, 1.05, 2.3, OLIVE_D)
	if lit:
		K.pg(pt, [v(x + 0.05, y + 0.335, 1.15), v(x + 0.25, y + 0.335, 1.15), v(x + 0.25, y + 0.335, 1.5), v(x + 0.05, y + 0.335, 1.5)], Color8(120, 214, 176), Vector3(0, 1, 0))
		K.pg(pt, [v(x + 0.335, y - 0.2, 1.9), v(x + 0.335, y + 0.2, 1.9), v(x + 0.335, y + 0.2, 2.1), v(x + 0.335, y - 0.2, 2.1)], LAMP, Vector3(1, 0, 0))
	K.bx(pt, x - 0.4, x + 0.4, y - 0.4, y + 0.4, 2.3, 2.5, OLIVE_D)
	K.beacon(pt, x - 0.2, y - 0.2, 2.5, lit, 2.0)


## The door between the wing and the hall, drawn in the wall's cut: two leaves that run back along the stub wall. k 0 shut .. 1 open.
static func door(S: Array, k: float) -> void:
	var pt := M.part(S, 1)
	var half := (DOOR[1] - DOOR[0]) * 0.5
	for s: float in [-1.0, 1.0]:
		var mid: float = (DOOR[0] + DOOR[1]) * 0.5
		var a := mid + s * half * k
		var b := a + s * half
		var y0 := minf(a, b)
		var y1 := maxf(a, b)
		K.bx(pt, LX + 0.02, LX + 0.12, y0, y1, 0.0, CUT, Color8(88, 94, 86))
		for i in 6:
			K.ln(pt, v(LX + 0.125, lerpf(y0, y1, (i + 0.5) / 6.0), 0.1), v(LX + 0.125, lerpf(y0, y1, (i + 0.5) / 6.0), CUT), STEEL_D, Vector3(1, 0, 0))
		K.haz(pt, v(LX + 0.07, y0, CUT + 0.01), v(LX + 0.07, y1, CUT + 0.01), 10, UP)


static func station_near(S: Array) -> void:       # the walls on the camera's side, cut at 1.1 m, with the south mouth
	var pt := M.part(S, 2)
	low_wall(pt, LX - 0.22, LX, 0.0, DOOR[0])
	low_wall(pt, LX - 0.22, LX, DOOR[1], LY)
	low_wall(pt, EDGE, LX, LY - 0.22, LY)
	for y: float in DOOR:
		K.bx(pt, LX - 0.26, LX + 0.04, y - 0.1, y + 0.1, 0.0, CUT + 0.35, YEL)
	low_wall(pt, -0.05, 0.12, LY - 0.22, LY)
	K.bx(pt, EDGE - 0.1, EDGE + 0.1, LY - 0.26, LY + 0.04, 0.0, CUT + 0.35, YEL)


# ------------------------------------------------------------------ building stages of the wing: dig, shell, tracks (fit), and ruin
static func rough(S: Array, axis: String, c: float, a: float, b: float, h: float, seed := 1, col := ROCK) -> void:
	var pt := M.part(S, 0)
	var u := a
	var i := seed * 13
	while u < b - 0.02:
		var w := minf(b - u, 0.28 + 0.2 * absf(sin(i * 1.7)))
		var z := 0.0
		while z < h - 0.05:
			var hh := minf(h - z, 0.9 + 1.1 * absf(sin(i * 2.9 + 1.0)))
			var d := 0.02 + 0.13 * absf(sin(i * 4.3))
			var cc := col.darkened(0.16 * absf(sin(i * 3.3))).lightened(0.06 * float(i % 3 == 0))
			if axis == "n":
				K.bx(pt, u, u + w, c - 0.35, c - 0.12 + d, z, z + hh, cc, Vector3(0.05, 0.05, 0.05))
			else:
				K.bx(pt, c - 0.35, c - 0.12 + d, u, u + w, z, z + hh, cc, Vector3(0.05, 0.05, 0.05))
			z += hh
			i += 1
		u += w
		i += 1


static func heap(S: Array, x: float, y: float, r: float, h: float, n := 60, seed := 1, col := ROCK) -> void:
	var pt := M.part(S, 1)
	K.cz(pt, x, y, 0.0, h * 0.8, r * 4.0 * 0.85, col.darkened(0.18), 11, 0.35)
	for i in n:
		var t := i * 2.39996 + seed
		var q := sqrt((i + 0.5) / n)
		var w := 0.035 + 0.05 * absf(sin(i * 3.7 + seed))
		var z := maxf(0.0, h * (1.0 - q) - 0.1)
		K.bx(pt, x + cos(t) * r * q - w, x + cos(t) * r * q + w, y + sin(t) * r * q - w, y + sin(t) * r * q + w, z, z + 0.25 + w * 5.0, col.lightened(0.1 * float(i % 4 == 0)).darkened(0.18 * float(i % 3 == 0)), Vector3(0.09, 0.09, 0.09))


static func station_stage(S: Array, k: int) -> void:
	match k:
		0:       # dig: bare rock, muck, the drill holes of the next round, a tracked loader's heap
			rough(S, "w", 0.0, 0.0, LY, WT, 1)
			rough(S, "n", 0.0, 0.0, LX, WT, 2)
			heap(S, 1.3, 1.5, 0.95, 2.4, 80, 1)
			heap(S, 4.4, 1.2, 0.6, 1.4, 50, 3)
			heap(S, 1.0, 6.4, 0.45, 0.9, 30, 5)
		1:       # shell: sprayed concrete and mesh, the arch's steel ribs, slab reinforcement, forms
			rough(S, "w", 0.0, 0.0, LY, WT, 1, Color8(126, 124, 114))
			rough(S, "n", 0.0, 0.0, LX, WT, 2, Color8(126, 124, 114))
			var pt := M.part(S, 0.3)
			var ring := arch(0.12, 2.9)
			for d: float in [-0.03, -0.12]:
				for j in ring.size() - 1:
					K.beam(pt, v(ring[j].x, -d, ring[j].y), v(ring[j + 1].x, -d, ring[j + 1].y), 0.16, 0.2, RUST)
			for i in 12:
				K.ln(pt, v(0.05, 0.4 + i * 0.75, 0.4), v(0.05, 0.4 + i * 0.75, 6.8), RUST, Vector3(1, 0, 0))
			for z in 7:
				K.ln(pt, v(0.05, 0.0, 0.6 + z), v(0.05, LY, 0.6 + z), RUST, Vector3(1, 0, 0))
			var pf := M.part(S, -1)
			track(pf, Vector2(TA, 0), Vector2(TA, LY), "prep")
			track(pf, Vector2(TB, 0), Vector2(TB, LY), "prep")
			K.rack(M.part(S, 1), 4.0, 5.2, 4.2, 4.6, 1.2, [Color8(120, 98, 70), STEEL, RUST], 2)
		2:       # fit: walls lined, one track laid and one bedded, the crane runway up, columns of the lift standing, no deck
			wall(S, "w", 0.0, 0.0, LY, false)
			wall(S, "n", 0.0, 0.0, LX, false, [[0.12, 2.9]])
			mouth_frame(S, "n", 0.0, 0.12, 2.9)
			lift_back(S, false)
			var pf := M.part(S, -1)
			track(pf, Vector2(TA, 0), Vector2(TA, LY), "relaid")
			track(pf, Vector2(TB, 0), Vector2(TB, 4.0), "relaid")
			track(pf, Vector2(TB, 4.0), Vector2(TB, LY), "bed")
			var p := M.part(S, 1)
			for i in 4:
				K.beam(p, v(3.3 + i * 0.1, 4.3, 0.1), v(3.3 + i * 0.1, 7.4, 0.1), 0.12, 0.16, RAIL_N)
			K.bx(p, 4.6, 5.4, 6.6, 7.4, 0.0, 1.1, Color8(130, 108, 76))
			K.bx(p, 4.75, 5.3, 6.75, 7.2, 1.1, 1.9, OLIVE)


## Hit but working: a hole in the road slab, rubble off the arch, two red emergency lamps on the wall.
static func station_hurt(S: Array) -> void:
	heap(S, 2.75, 0.45, 0.35, 0.9, 30, 2, Color8(92, 90, 84))
	heap(S, 4.9, 7.4, 0.3, 0.6, 24, 4, Color8(92, 90, 84))
	hurt_marks(S, [Vector2(4.3, 6.9), Vector2(5.2, 5.2), Vector2(3.9, 8.2)])
	var pt := M.part(S, 1)
	for y: float in [2.6, 6.9]:
		K.bx(pt, 0.02, 0.08, y - 0.08, y + 0.08, 5.0, 5.3, RED)
		K.glow(pt, v(0.1, y, 5.1), 0.8, Color(1.0, 0.2, 0.15, 0.3))


static func hurt_marks(S: Array, at_pts: Array) -> void:
	var pt := M.part(S, -1)
	for c: Vector2 in at_pts:
		for ring in 2:
			var pts: Array = []
			for i in 11:
				var t := TAU * i / 11.0
				var r: float = [0.34, 0.17][ring] * (0.75 + 0.25 * sin(i * 2.3 + c.x * 7.0))
				pts.append(v(c.x + cos(t) * r, c.y + sin(t) * r, 0.03 + ring * 0.002))
			K.pg(pt, pts, [Color8(50, 46, 42), SOOT][ring])


static func hub_hurt(S: Array) -> void:
	cut_mark(S, Vector2(10.5, 6.4), true)
	hurt_marks(S, [Vector2(6.2, 5.4), Vector2(9.0, 9.7), Vector2(15.5, 13.2)])
	heap(S, 0.6, 9.2, 0.4, 0.9, 30, 2, Color8(92, 90, 84))
	heap(S, 13.0, 4.9, 0.4, 0.8, 30, 5, Color8(92, 90, 84))


static func station_ruin(S: Array) -> void:        # laid over the dark room: the crane bridge down across track B, slabs off the roof, a split pipe fire
	var pt := M.part(S, 1)
	K.beam(pt, v(0.1, 5.4, 5.2), v(4.3, 6.6, 0.4), 0.4, 0.75, YEL.darkened(0.35))
	K.beam(pt, v(0.1, 5.7, 5.2), v(4.3, 6.9, 0.4), 0.4, 0.75, YEL.darkened(0.45))
	K.bx(pt, 2.6, 3.1, 6.0, 6.5, 0.6, 1.3, OLIVE_D.darkened(0.3))
	heap(S, 1.6, 0.9, 0.9, 2.6, 70, 2, Color8(92, 90, 84))
	heap(S, 4.9, 7.9, 0.55, 1.2, 40, 4, Color8(92, 90, 84))
	for q in [[3.4, 3.5, 0.5], [2.0, 7.6, 0.4], [5.2, 4.6, 0.35]]:
		K.bx(pt, q[0] - q[2], q[0] + q[2], q[1] - q[2] * 0.7, q[1] + q[2] * 0.7, 0.0, 0.5, WALL.darkened(0.25), Vector3(0.1, 0.5, 0.1))
	var fl := M.part(S, 1.4)
	for c: Vector3 in [v(1.3, 1.6, 0.6), v(3.0, 6.2, 1.2), v(5.0, 7.7, 0.7)]:
		for i in 4:
			var o: Vector3 = c + v((i - 1.5) * 0.09, 0.03 * (i % 2), 0.0)
			var h := 0.9 + 0.5 * float(i % 2) + 0.4 * float(i == 2)
			K.pg(fl, [o + v(-0.05, 0, 0), o + v(0.05, 0, 0), o + v(0.0, 0, h)], Color8(255, 120, 30), Vector3.ZERO)
			K.pg(fl, [o + v(-0.025, 0, 0), o + v(0.025, 0, 0), o + v(0.0, 0, h * 0.5)], Color8(255, 226, 110), Vector3.ZERO)


# ================================================================== the hub floor
## The run of a diverging route between two centre lines dy tiles apart: x length from tip to tip (two curves and the straight).
static func cross_len(dy: float) -> float:
	return (dy - 2.0 * 0.5 * 0.9 * A22) / A22 + 1.8


## The hub's roads as polylines in floor tiles, west mouth to east edge. T3 and T4 leave T2 by the west ladder.
static func roads() -> Array:
	var x2 := 3.0
	var c1 := 0.45 * A22                 # what one 0.9 tile curve moves sideways
	var end3 := x2 + cross_len(HT[2] - HT[1])
	var end4 := 6.6 + cross_len(HT[3] - HT[2])
	return [[Vector2(-3, HT[0]), Vector2(23, HT[0])], [Vector2(-3, HT[1]), Vector2(23, HT[1])],
		[Vector2(-3, HT[1]), Vector2(x2 + 0.2, HT[1]), Vector2(x2 + 0.9, HT[1] + c1), Vector2(end3 - 0.9, HT[2] - c1), Vector2(end3 - 0.2, HT[2]), Vector2(23, HT[2])],
		[Vector2(-3, HT[1]), Vector2(x2 + 0.2, HT[1]), Vector2(x2 + 0.9, HT[1] + c1), Vector2(end3 - 0.9, HT[2] - c1), Vector2(end3 - 0.2, HT[2]), Vector2(end3 + 0.2, HT[2]), Vector2(end3 + 0.9, HT[2] + c1),
			Vector2(end3 + cross_len(HT[3] - HT[2]) - 0.9, HT[3] - c1), Vector2(end3 + cross_len(HT[3] - HT[2]) - 0.2, HT[3]), Vector2(23, HT[3])]]


## Turnouts really placed: tips at both ends of each crossover.
static func hub_turnouts() -> Array:
	var a := cross_len(HT[2] - HT[1])
	var b := cross_len(HT[3] - HT[2])
	var c := cross_len(HT[1] - HT[0])
	var e3 := 3.0 + a
	return [{"id": "w1", "p": Vector2(3.0, HT[1]), "sx": 1.0, "sy": 1.0, "to": Vector2(e3, HT[2])}, {"id": "w2", "p": Vector2(e3, HT[2]), "sx": 1.0, "sy": 1.0, "to": Vector2(e3 + b, HT[3])},
		{"id": "m1", "p": Vector2(8.4, HT[0]), "sx": 1.0, "sy": 1.0, "to": Vector2(8.4 + c, HT[1])}, {"id": "m2", "p": Vector2(8.4 + c, HT[1]), "sx": -1.0, "sy": -1.0, "to": Vector2(8.4, HT[0])},
		{"id": "e1", "p": Vector2(14.6, HT[2]), "sx": 1.0, "sy": 1.0, "to": Vector2(14.6 + b, HT[3])}, {"id": "e2", "p": Vector2(14.6 + b, HT[3]), "sx": -1.0, "sy": -1.0, "to": Vector2(14.6, HT[2])}]


static func hub_floor(S: Array, mode := "laid") -> void:
	var pt := M.part(S, -2)
	var e3: float = hub_turnouts()[1].p.x
	var e4: float = hub_turnouts()[1].to.x
	var st := [0.0, 0.0, e3, e4]
	for i in 4:
		track(pt, Vector2(st[i], HT[i]), Vector2(20.0, HT[i]), mode)
	for t: Dictionary in hub_turnouts():
		if String(t.id) in ["m2", "e2"]:
			continue
		var c1 := 0.45 * A22
		var a: Vector2 = t.p + Vector2(t.sx * 0.9, t.sy * c1)
		var b: Vector2 = t.to - Vector2(t.sx * 0.9, t.sy * c1)
		track(pt, a, b, mode)
	if mode == "laid":
		var p2 := M.part(S, -1)
		for t: Dictionary in hub_turnouts():
			turnout(p2, t.p, t.sx, t.sy, 0.0, "bed")
		turnout(p2, hub_turnouts()[1].p, -1.0, -1.0, 0.0, "bed", false)
		turnout(p2, hub_turnouts()[1].to, -1.0, -1.0, 0.0, "bed", false)
	var line := Color(0.86, 0.68, 0.24, 0.75)
	for y: float in [HT[0] - 0.75, HT[3] + 0.75]:                  # clearance lines, dashed; hatched road crossing at x 5..6
		for i in 26:
			var x := 6.0 + i * 0.54
			if x < 19.8:
				K.pg(pt, [v(x, y - 0.025, 0.016), v(x + 0.32, y - 0.025, 0.016), v(x + 0.32, y + 0.025, 0.016), v(x, y + 0.025, 0.016)], line)
	K.pg(pt, [v(10.6, 9.18, 0.014), v(18.0, 9.18, 0.014), v(18.0, 9.82, 0.014), v(10.6, 9.82, 0.014)], Color8(112, 114, 106))   # the island between T2 and T3


static func hub_back(S: Array, lit := true) -> void:                # the west mouth in the hall's own wall (the wall sprites are left out there)
	mouth_frame(S, "w", 0.0, 6.2, 9.0)


static func island(S: Array, lit := true) -> void:                 # charging posts, lamps and a tool rack between T2 and T3, east of the ladder
	var pt := M.part(S, 1)
	K.bx(pt, 15.5, 17.3, 9.32, 9.68, 0.0, 0.32, WALL)
	for x: float in [15.8, 17.0]:                                  # battery exchange posts for the engines
		K.bx(pt, x - 0.16, x + 0.16, 9.4, 9.6, 0.32, 2.1, OLIVE)
		K.pg(pt, [v(x - 0.1, 9.605, 1.3), v(x + 0.1, 9.605, 1.3), v(x + 0.1, 9.605, 1.8), v(x - 0.1, 9.605, 1.8)], Color8(120, 214, 176) if lit else Color8(40, 54, 48), Vector3(0, 1, 0))
		K.rod(pt, v(x + 0.12, 9.62, 1.9), v(x + 0.3, 9.72, 0.5), 0.05, Color8(24, 24, 22))
		K.rod(pt, v(x + 0.3, 9.72, 0.5), v(x + 0.12, 9.62, 0.75), 0.05, Color8(24, 24, 22))
	for x: float in [15.55, 17.25]:
		K.rod(pt, v(x, 9.5, 0.3), v(x, 9.5, 4.6), 0.07, STEEL_D)
		K.bx(pt, x - 0.18, x + 0.18, 9.44, 9.56, 4.55, 4.75, LAMP if lit else Color8(66, 66, 60))
		if lit:
			K.glow(pt, v(x, 9.5, 0.04), 2.6, Color(1.0, 0.9, 0.65, 0.12))


## The signal cabin (floor tiles x 16..20, y 0..3): on steel legs over the relay room, glazed toward the tracks, stair on its west side.
static func cabin(S: Array, lit := true) -> void:
	var pt := M.part(S, 1)
	K.bx(pt, 16.4, 19.6, 0.35, 2.3, 0.0, 2.6, WALL)
	for i in 4:
		K.bx(pt, 16.65 + i * 0.75, 17.15 + i * 0.75, 2.3, 2.34, 0.2, 2.1, OLIVE_D)                          # relay cupboards' doors
		K.ln(pt, v(16.9 + i * 0.75, 2.345, 0.3), v(16.9 + i * 0.75, 2.345, 2.0), OLIVE, Vector3(0, 1, 0))
	K.bx(pt, 16.2, 19.8, 0.25, 2.6, 2.6, 2.85, STEEL_D)
	K.bx(pt, 16.45, 19.55, 0.4, 2.35, 2.85, 3.75, OLIVE)
	K.bx(pt, 16.5, 19.5, 0.45, 2.3, 3.75, 5.2, Color8(58, 92, 96) if lit else Color8(30, 38, 38))
	for i in 7:
		var x := 16.5 + i * 0.5
		K.bx(pt, x - 0.03, x + 0.03, 2.27, 2.33, 3.75, 5.2, OLIVE_D)
	for i in 5:
		var y := 0.45 + i * 0.46
		K.bx(pt, 19.47, 19.53, y - 0.03, y + 0.03, 3.75, 5.2, OLIVE_D)
	if lit:                                                         # the track diagram glows on its board, lever frame below
		K.pg(pt, [v(16.9, 2.312, 4.1), v(18.9, 2.312, 4.1), v(18.9, 2.312, 4.75), v(16.9, 2.312, 4.75)], Color8(22, 40, 40), Vector3(0, 1, 0))
		for i in 4:
			K.ln(pt, v(17.0, 2.316, 4.2 + i * 0.14), v(18.8, 2.316, 4.2 + i * 0.14), [GREEN, AMB, GREEN, RED][i], Vector3(0, 1, 0))
	K.bx(pt, 16.3, 19.7, 0.3, 2.5, 5.2, 5.5, OLIVE_D)
	K.pg(pt, [v(17.4, 0.9, 5.51), v(18.6, 0.9, 5.51), v(18.6, 1.6, 5.51), v(17.4, 1.6, 5.51)], Color8(79, 125, 176))
	K.rod(pt, v(19.3, 0.6, 5.5), v(19.3, 0.6, 7.4), 0.05, STEEL_D)
	for i in 9:                                                    # stair
		K.bx(pt, 15.4 + i * 0.1, 15.5 + i * 0.1, 1.6, 2.1, 0.25 + i * 0.28, 0.33 + i * 0.28, STEEL)
	K.rod(pt, v(15.4, 2.1, 1.1), v(16.3, 2.1, 3.7), 0.04, YEL)
	K.rod(pt, v(16.25, 2.58, 2.85), v(16.25, 2.58, 3.8), 0.04, YEL)
	K.rod(pt, v(16.25, 2.58, 3.8), v(19.75, 2.58, 3.8), 0.04, YEL)
	for i in 8:
		K.ln(pt, v(16.25 + i * 0.5, 2.58, 2.85), v(16.25 + i * 0.5, 2.58, 3.8), YEL)


static func hub_ruin(S: Array) -> void:
	for q in [[4.5, 7.4], [11.0, 8.6], [16.4, 11.4]]:
		cut_mark(S, Vector2(q[0] - 0.5, q[1] - 0.5), true)
	heap(S, 1.0, 7.6, 0.9, 2.4, 70, 2, Color8(92, 90, 84))
	heap(S, 9.0, 11.8, 0.7, 1.3, 50, 5, Color8(92, 90, 84))
	heap(S, 17.6, 3.2, 0.8, 1.6, 50, 9, Color8(92, 90, 84))
	var pt := M.part(S, 1)
	K.beam(pt, v(15.0, 9.5, 0.2), v(16.9, 9.5, 2.6), 0.3, 0.3, STEEL_D)
	K.bx(pt, 6.4, 7.6, 9.9, 10.7, 0.0, 0.6, WALL.darkened(0.3), Vector3(0.2, 1.2, 0.2))
