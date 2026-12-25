extends RefCounted
## Buildings, vehicles and base parts for the four raid clips (ship_raid, ship_rooftop, ship_sabotage, ship_fob).
## World metres, x right, y toward the viewer (seen at yaw 315), z up. Everything that stands still should be drawn through gunship_kit.still().
## Walls can be cut at any height (o.cut), so a building opens cleanly; the cut shows a dark section.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")
const K = preload("veh_kit.gd")
const Z := Vector3(0, 0, 1)
const NE := {"edge": false}

static var MUD := B.ramp([[74, 62, 48], [104, 88, 69], [134, 115, 91], [158, 138, 111], [176, 156, 128], [198, 180, 152]])
static var MUD2 := B.ramp([[62, 54, 44], [90, 78, 63], [117, 103, 84], [140, 124, 103], [158, 142, 120], [182, 167, 144]])
static var ROOM := B.ramp([[62, 68, 64], [90, 98, 92], [118, 127, 119], [140, 149, 140], [156, 165, 155], [180, 188, 178]])
static var ROOM2 := B.ramp([[74, 70, 60], [104, 99, 86], [134, 128, 112], [156, 150, 132], [172, 166, 148], [194, 188, 170]])
static var CON := B.ramp([[52, 54, 54], [76, 79, 78], [101, 104, 102], [124, 127, 124], [143, 146, 142], [170, 172, 167]])
static var CON2 := B.ramp([[42, 44, 45], [62, 65, 66], [83, 86, 87], [103, 106, 106], [120, 123, 122], [146, 149, 147]])
static var CAP := B.ramp([[66, 60, 52], [90, 83, 73], [114, 106, 94], [134, 126, 113], [148, 141, 128], [168, 161, 148]])
static var SOIL := B.ramp([[52, 46, 34], [76, 68, 51], [99, 89, 67], [119, 108, 83], [134, 123, 97], [156, 145, 118]])
static var CUT := B.ramp([[24, 23, 23], [28, 27, 27], [32, 31, 31], [36, 35, 34], [40, 38, 37], [50, 48, 46]])
static var WD := B.ramp([[44, 34, 24], [66, 52, 37], [90, 72, 51], [112, 91, 66], [132, 109, 81], [160, 136, 105]])
static var OL := B.ramp([[34, 38, 26], [52, 57, 40], [71, 77, 54], [90, 97, 69], [108, 115, 83], [136, 142, 107]])
static var OL2 := B.ramp([[42, 40, 28], [63, 60, 43], [85, 81, 59], [106, 101, 75], [125, 119, 90], [152, 146, 114]])
static var DT := B.ramp([[66, 56, 40], [94, 81, 59], [122, 106, 79], [145, 128, 97], [163, 145, 112], [186, 169, 135]])
static var HES := B.ramp([[74, 66, 50], [102, 92, 70], [129, 117, 90], [150, 137, 107], [166, 153, 121], [186, 174, 142]])
static var MT := B.ramp([[34, 37, 39], [52, 56, 59], [72, 77, 80], [94, 99, 102], [116, 121, 124], [152, 157, 160]])
static var RU := B.ramp([[46, 30, 22], [70, 46, 34], [94, 63, 47], [115, 79, 59], [132, 94, 72], [156, 118, 94]])
static var CL := B.ramp([[58, 60, 44], [82, 84, 62], [106, 108, 80], [128, 129, 97], [146, 147, 112], [168, 168, 133]])
static var GL := B.ramp([[14, 19, 23], [22, 29, 35], [32, 41, 48], [44, 55, 63], [60, 73, 82], [104, 120, 130]])
static var CLO := B.ramp([[50, 24, 22], [70, 34, 31], [89, 45, 41], [105, 56, 50], [118, 67, 60], [140, 88, 79]])
static var BLU := B.ramp([[30, 40, 54], [44, 58, 76], [60, 77, 98], [77, 96, 118], [94, 114, 136], [122, 141, 161]])
static var WHT := B.ramp([[92, 94, 92], [124, 126, 122], [156, 158, 152], [180, 181, 175], [198, 199, 192], [218, 218, 211]])
static var BK := B.ramp([[12, 12, 13], [22, 22, 24], [33, 33, 35], [45, 45, 47], [58, 58, 60], [84, 84, 86]])
static var LEAF := B.ramp([[26, 36, 20], [40, 54, 29], [55, 73, 39], [71, 91, 50], [87, 108, 62], [112, 132, 82]])
const INK := Color8(26, 24, 22)

static func hs(a: float, b := 0.0) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
static func rr(a: float, b: float) -> float:
	return B.rng.randf_range(a, b)
static func fr(T: Dictionary, o: Vector3, yaw := 0.0) -> Dictionary:
	return M.sub(T, o, yaw)
static func col(rp: Array, i: int, a := 1.0) -> Color:
	var c: Color = rp[i]
	return Color(c.r, c.g, c.b, a)

## Side profile [(x, z), ...] pulled across from y0 to y1. Any simple outline.
static func ext(pt: Dictionary, F: Dictionary, prof: Array, y0: float, y1: float, rp: Array, o := {}) -> void:
	var ar := 0.0
	for i in prof.size():
		ar += (prof[i] as Vector2).cross(prof[(i + 1) % prof.size()])
	var sg := 1.0 if ar > 0.0 else -1.0
	for y: float in [y0, y1]:
		M.face(pt, F, prof.map(func(q): return Vector3(q.x, y, q.y)), Vector3((prof[0] as Vector2).x, (y0 + y1) * 0.5, (prof[0] as Vector2).y), rp, o)
	for i in prof.size():
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[(i + 1) % prof.size()]
		var n := Vector2((b - a).y, -(b - a).x).normalized() * sg
		var m := (a + b) * 0.5 - n * 0.05
		M.face(pt, F, [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)], Vector3(m.x, (y0 + y1) * 0.5, m.y), rp, o)

static func bx(pt, F, c: Vector3, h: Vector3, rp: Array, bev := 0.0, o := {}) -> void:
	B.bx(pt, F, c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y, c.z - h.z, c.z + h.z, rp, bev, o)
static func b6(pt, F, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, rp: Array, bev := 0.0, o := {}) -> void:
	B.bx(pt, F, x0, x1, y0, y1, z0, z1, rp, bev, o)

## Uneven round patch lying on a face: c centre, u v half axes.
static func blot(pt, F, c: Vector3, u: Vector3, v: Vector3, n: Vector3, cl: Color, k := 9) -> void:
	var p: Array = []
	for i in k:
		var a := TAU * i / k
		var q := rr(0.68, 1.12)
		p.append(c + (u * cos(a) + v * sin(a)) * q + n * 0.007)
	M.dpoly(pt, F, p, cl, n)

# ================================================================ walls
## Wall from a to b (world x, y). ops: [{u, w, z0, z1, k: "door" / "win" / "hole", ang, lit, bars, rp}], u = start along the wall.
## Side A lies to the left of a->b seen from above with y down (local -y), side B to the right (local +y). o: ra, rb = ramps of the sides, cut = height it is cut at, z = floor height, cope = coping stone, old = weathering 0..1
static func wall(S: Array, T: Dictionary, a: Vector2, b: Vector2, h: float, th: float, ra: Array, ops := [], o := {}) -> void:
	var rb: Array = o.get("rb", ra)
	var z: float = o.get("z", 0.0)
	var top := minf(h, float(o.get("cut", h)))
	if top <= 0.02:
		return
	var is_cut := top < h - 0.01
	var F := fr(T, Vector3(a.x, a.y, z), (b - a).angle())
	var L := a.distance_to(b)
	var pt := M.part(S, 0)
	var y := th * 0.5
	var sol: Array = []
	var u := 0.0
	var os: Array = ops.duplicate()
	os.sort_custom(func(p, q): return float(p.u) < float(q.u))
	for q: Dictionary in os:
		sol.append([u, float(q.u), 0.0, h])
		if float(q.z0) > 0.01:
			sol.append([q.u, float(q.u) + float(q.w), 0.0, q.z0])
		if float(q.z1) < h - 0.01:
			sol.append([q.u, float(q.u) + float(q.w), q.z1, h])
		u = float(q.u) + float(q.w)
	sol.append([u, L, 0.0, h])
	for s: Array in sol:
		var u0: float = s[0]
		var u1: float = s[1]
		var z0: float = s[2]
		var z1 := minf(s[3], top)
		if u1 - u0 < 0.01 or z1 - z0 < 0.01:
			continue
		var c := Vector3((u0 + u1) * 0.5, 0, (z0 + z1) * 0.5)
		M.face(pt, F, [Vector3(u0, -y, z0), Vector3(u1, -y, z0), Vector3(u1, -y, z1), Vector3(u0, -y, z1)], c, ra, NE)
		M.face(pt, F, [Vector3(u0, y, z0), Vector3(u1, y, z0), Vector3(u1, y, z1), Vector3(u0, y, z1)], c, rb, NE)
		M.face(pt, F, [Vector3(u0, -y, z1), Vector3(u1, -y, z1), Vector3(u1, y, z1), Vector3(u0, y, z1)], c, CUT if is_cut and z1 >= top - 0.001 else ra, NE)
		for e: float in [u0, u1]:
			M.face(pt, F, [Vector3(e, -y, z0), Vector3(e, y, z0), Vector3(e, y, z1), Vector3(e, -y, z1)], c, ra, NE)
	# outlines
	for s: float in [-y, y]:
		var n := Vector3(0, signf(s), 0)
		M.dline(pt, F, Vector3(0, s + n.y * 0.004, top), Vector3(L, s + n.y * 0.004, top), INK, n)
		if float(o.get("old", 0.7)) > 0.0:
			_weather(pt, F, L, h, top, os, s, ra if s < 0.0 else rb, float(o.get("old", 0.7)))
	if o.get("cope", false) and not is_cut:
		var c2 := M.part(S, 0)
		var x := 0.0
		while x < L - 0.05:
			var w := minf(rr(0.7, 1.1), L - x)
			b6(c2, F, x + 0.01, x + w - 0.01, -y - 0.07, y + 0.07, h - 0.01, h + 0.11 + rr(0.0, 0.02), CAP, 0.02)
			x += w
	for q: Dictionary in os:
		_opening(S, F, q, y, top)

static func _weather(pt, F, L: float, h: float, top: float, os: Array, s: float, rp: Array, k: float) -> void:
	var n := Vector3(0, signf(s), 0)
	var free := func(u0: float, u1: float, z0: float, z1: float) -> bool:
		if u0 < 0.03 or u1 > L - 0.03 or z1 > top - 0.03 or z0 < 0.0:
			return false
		for q: Dictionary in os:
			if u1 > float(q.u) - 0.1 and u0 < float(q.u) + float(q.w) + 0.1 and z1 > float(q.z0) - 0.1 and z0 < float(q.z1) + 0.1:
				return false
		return true
	var x := 0.0      # dirt splashed up from the ground
	while x < L - 0.2:
		var w := rr(0.5, 1.3)
		var z1 := rr(0.10, 0.34)
		if free.call(x + 0.04, minf(x + w, L - 0.04), 0.0, z1):
			var x1 := minf(x + w, L - 0.04)
			M.dpoly(pt, F, [Vector3(x + 0.04, s + n.y * 0.005, 0.0), Vector3(x1, s + n.y * 0.005, 0.0), Vector3(x1, s + n.y * 0.005, z1 * rr(0.5, 1.0)), Vector3(lerpf(x, x1, 0.5), s + n.y * 0.005, z1), Vector3(x + 0.04, s + n.y * 0.005, z1 * rr(0.4, 1.0))], col(rp, 0, 0.30), n)
		x += w
	for i in int(L * 0.9 * k):      # dark runs down from the top, blotches
		var u := rr(0.1, L - 0.1)
		var l := rr(0.3, 1.1)
		var w := rr(0.03, 0.10)
		if free.call(u, u + w, h - l, h - 0.05) and top >= h - 0.02:
			M.dpoly(pt, F, [Vector3(u, s + n.y * 0.005, h - 0.04), Vector3(u + w, s + n.y * 0.005, h - 0.04), Vector3(u + w * 0.6, s + n.y * 0.005, h - l), Vector3(u + w * 0.3, s + n.y * 0.005, h - l)], col(rp, 0, 0.22), n)
		var c := Vector3(rr(0.3, L - 0.3), s, rr(0.3, h - 0.3))
		var e := rr(0.12, 0.42)
		if free.call(c.x - e, c.x + e, c.z - e * 0.7, c.z + e * 0.7):
			blot(pt, F, c, Vector3(e, 0, 0), Vector3(0, 0, e * 0.6), n, col(rp, 1 if i % 2 == 0 else 5, 0.16))
	for i in int(L * 0.16 * k + 0.6):      # plaster gone, brick showing
		var c := Vector3(rr(0.5, L - 0.5), s, rr(0.4, h - 0.5))
		var e := rr(0.22, 0.48)
		if free.call(c.x - e, c.x + e, c.z - e * 0.7, c.z + e * 0.7) and L > 1.4:
			blot(pt, F, c, Vector3(e, 0, 0), Vector3(0, 0, e * 0.62), n, col(rp, 1), 11)
			for r in 5:
				var zz := c.z + (r - 2) * e * 0.22
				var hw := e * 0.72 * sqrt(maxf(0.0, 1.0 - pow((r - 2) * 0.36, 2.0)))
				M.dline(pt, F, Vector3(c.x - hw, s + n.y * 0.010, zz), Vector3(c.x + hw, s + n.y * 0.010, zz), col(rp, 0), n)
				for j in 3:
					var ux := c.x + (j - 1 + 0.5 * (r % 2)) * e * 0.5
					if absf(ux - c.x) < hw:
						M.dline(pt, F, Vector3(ux, s + n.y * 0.010, zz), Vector3(ux, s + n.y * 0.010, zz + e * 0.2), col(rp, 0), n)
	for i in int(L * 0.14 * k + 0.4):      # cracks
		var p := Vector3(rr(0.3, L - 0.3), s + n.y * 0.008, rr(h * 0.5, h - 0.1))
		for j in 5:
			var q := p + Vector3(rr(-0.16, 0.16), 0, rr(-0.24, -0.06))
			if not free.call(minf(p.x, q.x), maxf(p.x, q.x), q.z, p.z):
				break
			M.dline(pt, F, p, q, col(rp, 0), n)
			p = q
	if k > 0.9:      # bullet strikes
		for i in int(L * 0.8):
			var c := Vector3(rr(0.2, L - 0.2), s, rr(0.5, h - 0.4))
			if free.call(c.x - 0.1, c.x + 0.1, c.z - 0.1, c.z + 0.1):
				blot(pt, F, c, Vector3(0.09, 0, 0), Vector3(0, 0, 0.08), n, col(rp, 5, 0.45), 7)
				blot(pt, F, c + n * 0.002, Vector3(0.04, 0, 0), Vector3(0, 0, 0.04), n, Color(0.12, 0.11, 0.10), 6)

static func _opening(S: Array, F: Dictionary, q: Dictionary, y: float, top: float) -> void:
	var u0: float = q.u
	var u1 := u0 + float(q.w)
	var z0: float = q.z0
	var z1: float = q.z1
	var k: String = q.get("k", "hole")
	var rp: Array = q.get("rp", WD)
	var pt := M.part(S, 0)
	if k == "hole":
		return
	var e := y + 0.035
	var zt := minf(z1, top)
	if z0 < top:
		for u: float in [u0 + 0.04, u1 - 0.04]:
			b6(pt, F, u - 0.045, u + 0.045, -e, e, z0, zt, rp)
		if z1 <= top:
			b6(pt, F, u0 - 0.05, u1 + 0.05, -e, e, z1 - 0.07, z1 + 0.03, rp)
	if k == "win":
		if z0 >= top:
			return
		b6(pt, F, u0 - 0.08, u1 + 0.08, -e - 0.05, e + 0.05, z0 - 0.05, z0 + 0.02, rp)
		var lit: float = q.get("lit", 0.0)
		var gp: Array = R.flat(Color(1.0, 0.80, 0.45)) if lit > 0.5 else GL
		M.face(pt, F, [Vector3(u0, 0, z0), Vector3(u1, 0, z0), Vector3(u1, 0, zt), Vector3(u0, 0, zt)], Vector3(u0, -1, z0), gp, {"edge": false})
		M.face(pt, F, [Vector3(u0, 0, z0), Vector3(u1, 0, z0), Vector3(u1, 0, zt), Vector3(u0, 0, zt)], Vector3(u0, 1, z0), gp, {"edge": false})
		if lit > 0.5:      # dark seen from inside the room
			var si: float = q.get("in", 1.0)
			M.face(pt, F, [Vector3(u0, si * 0.006, z0), Vector3(u1, si * 0.006, z0), Vector3(u1, si * 0.006, zt), Vector3(u0, si * 0.006, zt)], Vector3(u0, -si, z0), GL, {"edge": false})
		if zt >= z1 - 0.01:
			var m := (u0 + u1) * 0.5
			b6(pt, F, m - 0.025, m + 0.025, -0.03, 0.03, z0, z1, rp)
			b6(pt, F, u0, u1, -0.03, 0.03, (z0 + z1) * 0.5 - 0.02, (z0 + z1) * 0.5 + 0.02, rp)
			if lit <= 0.5:
				for s: float in [-1.0, 1.0]:
					M.dline(pt, F, Vector3(lerpf(u0, u1, 0.12), s * 0.012, lerpf(z0, z1, 0.55)), Vector3(lerpf(u0, u1, 0.40), s * 0.012, lerpf(z0, z1, 0.92)), Color8(120, 138, 146), Vector3(0, s, 0))
			if q.get("bars", false):
				for i in int((u1 - u0) / 0.17):
					B.rod(pt, F, Vector3(u0 + 0.10 + i * 0.17, y + 0.03, z0), Vector3(u0 + 0.10 + i * 0.17, y + 0.03, z1), 0.013, BK, 4)
	elif k == "door" and not q.get("gone", false):
		var ang: float = q.get("ang", 0.0)
		var s: float = q.get("side", 1.0)
		var D := M.sub(F, Vector3(u0 + 0.07, s * y * 0.5, 0), ang * s)
		var w := u1 - u0 - 0.14
		var dp: Array = q.get("dp", rp)
		b6(pt, D, 0.0, w, -0.03, 0.03, z0 + 0.02, zt - 0.08 if zt >= z1 else zt, dp)
		if zt >= z1:
			for f: float in [-1.0, 1.0]:
				for zz: Array in [[0.12, 0.44], [0.54, 0.90]]:
					var h := z1 - z0
					K.seam(pt, D, [Vector3(w * 0.14, f * 0.032, z0 + h * zz[0]), Vector3(w * 0.86, f * 0.032, z0 + h * zz[0]), Vector3(w * 0.86, f * 0.032, z0 + h * zz[1]), Vector3(w * 0.14, f * 0.032, z0 + h * zz[1]), Vector3(w * 0.14, f * 0.032, z0 + h * zz[0])], Vector3(0, f, 0), col(dp, 0))
				B.rod(pt, D, Vector3(w * 0.90, f * 0.03, z0 + 1.02), Vector3(w * 0.90, f * 0.09, z0 + 1.02), 0.022, B.ST, 6)

## Floor slab: top at z. tile = size of the squares, 0 = none.
static func slab(S: Array, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float, th: float, rp: Array, tile := 0.0, dirt := 0.5) -> void:
	var pt := M.part(S, 0)
	b6(pt, T, x0, x1, y0, y1, z - th, z, rp)
	var e := z + 0.006
	if tile > 0.0:
		var i := 0
		var x := x0
		while x < x1 - 0.01:
			var y := y0
			var j := 0
			while y < y1 - 0.01:
				var h := hs(i + x0 * 3.1, j + y0 * 1.7)
				if h > 0.72:
					var a := minf(x + tile, x1)
					var b := minf(y + tile, y1)
					M.dpoly(pt, T, [Vector3(x, y, e), Vector3(a, y, e), Vector3(a, b, e), Vector3(x, b, e)], col(rp, 1 if h > 0.88 else 5, 0.13), Z)
				y += tile
				j += 1
			x += tile
			i += 1
		x = x0 + tile
		while x < x1 - 0.05:
			M.dline(pt, T, Vector3(x, y0, e), Vector3(x, y1, e), col(rp, 1), Z)
			x += tile
		var yy := y0 + tile
		while yy < y1 - 0.05:
			M.dline(pt, T, Vector3(x0, yy, e), Vector3(x1, yy, e), col(rp, 1), Z)
			yy += tile
	for i in int((x1 - x0) * (y1 - y0) * 0.10 * dirt + 1.0):
		var r := rr(0.25, 0.8)
		if x1 - x0 > r * 2.5 and y1 - y0 > r * 2.5:
			blot(pt, T, Vector3(rr(x0 + r * 1.15, x1 - r * 1.15), rr(y0 + r * 1.15, y1 - r * 1.15), z + 0.002), Vector3(r, 0, 0), Vector3(0, r * rr(0.5, 1.0), 0), Z, col(rp, 0, 0.13), 11)

## Soft dark patch under something that stands indoors or on a roof (real shadows fall on the ground only).
static func under(S: Array, T: Dictionary, c: Vector3, rx: float, ry: float, a := 0.30) -> void:
	var pt := M.part(S, 0)
	for k: float in [1.0, 0.72]:
		var p: Array = []
		for i in 14:
			p.append(c + Vector3(cos(TAU * i / 14) * rx * k + 0.12, sin(TAU * i / 14) * ry * k, 0.010))
		M.dpoly(pt, T, p, Color(0.03, 0.04, 0.03, a * 0.55), Z)

static func stairs(S: Array, F: Dictionary, n: int, run: float, rise: float, w: float, rp: Array, rail := true) -> void:      # local: climbs along +x from 0, y -w/2..w/2
	var pt := M.part(S, 0)
	for i in n:
		b6(pt, F, i * run, (i + 1) * run + 0.02, -w * 0.5, w * 0.5, maxf(0.0, (i - 1) * rise), (i + 1) * rise, rp)
	if rail:
		var a := Vector3(run * 0.5, w * 0.5 - 0.04, rise)
		var b := Vector3((n - 0.5) * run, w * 0.5 - 0.04, n * rise)
		B.rod(pt, F, a + Z * 0.95, b + Z * 0.95, 0.025, MT, 5)
		for i in range(0, n, 3):
			var q := a.lerp(b, float(i) / (n - 1))
			B.rod(pt, F, q, q + Z * 0.95, 0.018, MT, 4)

# ================================================================ things in rooms (local frame: stands on z 0, front = +x)
static func table(S: Array, F: Dictionary, l := 1.6, w := 0.8, h := 0.76, rp := WD) -> void:
	var pt := M.part(S, 0)
	b6(pt, F, -w * 0.5, w * 0.5, -l * 0.5, l * 0.5, h - 0.05, h, rp, 0.01)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			bx(pt, F, Vector3(x * (w * 0.5 - 0.06), y * (l * 0.5 - 0.06), (h - 0.05) * 0.5), Vector3(0.03, 0.03, (h - 0.05) * 0.5), rp)

static func chair(S: Array, F: Dictionary, rp := WD) -> void:
	var pt := M.part(S, 0)
	b6(pt, F, -0.22, 0.22, -0.22, 0.22, 0.42, 0.47, rp)
	b6(pt, F, -0.23, -0.18, -0.22, 0.22, 0.47, 0.95, rp)
	for x: float in [-0.19, 0.19]:
		for y: float in [-0.19, 0.19]:
			bx(pt, F, Vector3(x, y, 0.21), Vector3(0.02, 0.02, 0.21), rp)

static func screen(pt, F, c: Vector3, hw: float, hh: float, on := Color8(96, 190, 150)) -> void:      # faces +x
	b6(pt, F, c.x - 0.05, c.x, c.y - hw, c.y + hw, c.z - hh, c.z + hh, BK, 0.01)
	var x := c.x + 0.006
	M.dpoly(pt, F, [Vector3(x, c.y - hw * 0.88, c.z - hh * 0.84), Vector3(x, c.y + hw * 0.88, c.z - hh * 0.84), Vector3(x, c.y + hw * 0.88, c.z + hh * 0.84), Vector3(x, c.y - hw * 0.88, c.z + hh * 0.84)], on.darkened(0.55), Vector3(1, 0, 0))
	for i in 4:
		var z := c.z + hh * (0.55 - 0.36 * i)
		M.dline(pt, F, Vector3(x + 0.004, c.y - hw * 0.75, z), Vector3(x + 0.004, c.y - hw * 0.75 + hw * 1.5 * hs(c.y * 9.0 + i, c.z), z), on, Vector3(1, 0, 0))

static func desk(S: Array, F: Dictionary, l := 1.8, n := 2) -> void:      # radio / computer desk, operator sits at -x looking +x... screens face -x
	table(S, F, l, 0.75, 0.76, MT)
	var G := M.sub(F, Vector3(0.18, 0, 0.76), PI)
	var pt := M.part(S, 0)
	for i in n:
		screen(pt, G, Vector3(0.0, (i - (n - 1) * 0.5) * 0.62, 0.27), 0.27, 0.20, Color8(96, 190, 150) if i % 2 == 0 else Color8(110, 160, 210))
	b6(pt, F, -0.28, -0.12, -0.24, 0.24, 0.76, 0.79, BK)

static func rack(S: Array, F: Dictionary, h := 1.9) -> void:      # radio / server rack, lamps toward +x
	var pt := M.part(S, 0)
	b6(pt, F, -0.32, 0.30, -0.32, 0.32, 0.0, h, BK, 0.02)
	for i in int(h / 0.24):
		var z := 0.14 + i * 0.24
		K.seam(pt, F, [Vector3(0.302, -0.28, z), Vector3(0.302, 0.28, z)], Vector3(1, 0, 0), Color8(70, 72, 76))
		for j in 5:
			if hs(i * 5 + j, h) > 0.4:
				M.dpoly(pt, F, [Vector3(0.308, -0.22 + j * 0.09, z + 0.06), Vector3(0.308, -0.18 + j * 0.09, z + 0.06), Vector3(0.308, -0.18 + j * 0.09, z + 0.10), Vector3(0.308, -0.22 + j * 0.09, z + 0.10)], [Color8(90, 220, 120), Color8(240, 170, 60), Color8(90, 220, 120)][(i + j) % 3], Vector3(1, 0, 0))

static func bunk(S: Array, F: Dictionary, two := true, rp := OL) -> void:      # lies along x
	var pt := M.part(S, 0)
	for z: float in ([0.42, 1.42] if two else [0.42]):
		b6(pt, F, -1.0, 1.0, -0.42, 0.42, z - 0.05, z, MT)
		b6(pt, F, -0.96, 0.96, -0.39, 0.39, z, z + 0.12, ROOM2, 0.03)
		b6(pt, F, -0.96, 0.35, -0.41, 0.41, z + 0.06, z + 0.15, rp, 0.03)
		b6(pt, F, 0.58, 0.92, -0.26, 0.26, z + 0.10, z + 0.21, WHT, 0.04)
	for x: float in [-0.99, 0.99]:
		for y: float in [-0.41, 0.41]:
			B.rod(pt, F, Vector3(x, y, 0), Vector3(x, y, 1.75 if two else 0.75), 0.024, MT, 5)

static func shelf(S: Array, F: Dictionary, l := 1.6, h := 1.9, seed := 1.0) -> void:      # open toward +x
	var pt := M.part(S, 0)
	for i in 4:
		b6(pt, F, -0.20, 0.20, -l * 0.5, l * 0.5, 0.08 + i * (h - 0.14) / 3.0, 0.12 + i * (h - 0.14) / 3.0, WD)
	for y: float in [-l * 0.5, l * 0.5]:
		b6(pt, F, -0.20, 0.20, y - 0.02, y + 0.02, 0.0, h, WD)
	for i in 3:
		var y := -l * 0.5 + 0.06
		while y < l * 0.5 - 0.25:
			var w := 0.12 + 0.22 * hs(y * 7.0 + i, seed)
			var q := hs(y * 3.0, seed + i)
			if q > 0.25:
				b6(pt, F, -0.14, 0.14, y, y + w, 0.12 + i * (h - 0.14) / 3.0, 0.12 + i * (h - 0.14) / 3.0 + 0.16 + 0.26 * q, [OL, DT, MT, CLO, BLU][int(q * 4.99)], 0.01)
			y += w + 0.05

static func locker(S: Array, F: Dictionary, n := 3, rp := OL) -> void:
	for i in n:
		var pt := M.part(S, 0)
		var y := (i - (n - 1) * 0.5) * 0.46
		b6(pt, F, -0.24, 0.24, y - 0.22, y + 0.22, 0.0, 1.85, rp, 0.01)
		K.seam(pt, F, [Vector3(0.241, y - 0.17, 0.10), Vector3(0.241, y + 0.17, 0.10), Vector3(0.241, y + 0.17, 1.75), Vector3(0.241, y - 0.17, 1.75), Vector3(0.241, y - 0.17, 0.10)], Vector3(1, 0, 0), col(rp, 0))
		for j in 3:
			K.seam(pt, F, [Vector3(0.241, y - 0.10, 1.50 + j * 0.06), Vector3(0.241, y + 0.10, 1.50 + j * 0.06)], Vector3(1, 0, 0), col(rp, 0))

static func sofa(S: Array, F: Dictionary, l := 1.9, rp := CLO) -> void:
	var pt := M.part(S, 0)
	b6(pt, F, -0.40, 0.42, -l * 0.5, l * 0.5, 0.08, 0.40, rp, 0.04)
	b6(pt, F, -0.45, -0.18, -l * 0.5, l * 0.5, 0.30, 0.86, rp, 0.07)
	for s: float in [-1.0, 1.0]:
		b6(pt, F, -0.42, 0.44, s * l * 0.5 - 0.11, s * l * 0.5 + 0.11, 0.08, 0.60, rp, 0.06)
	K.seam(pt, F, [Vector3(-0.17, 0, 0.402), Vector3(0.40, 0, 0.402)], Z, col(rp, 0))

static func rug(S: Array, T: Dictionary, c: Vector3, hx: float, hy: float, rp := CLO) -> void:
	var pt := M.part(S, 0)
	for q: Array in [[1.0, col(rp, 1)], [0.90, col(rp, 3)], [0.74, col(rp, 1)], [0.66, col(DT, 4)], [0.58, col(rp, 2)]]:
		var a := hx - (1.0 - float(q[0])) * minf(hx, hy)
		var b := hy - (1.0 - float(q[0])) * minf(hx, hy)
		M.dpoly(pt, T, [c + Vector3(-a, -b, 0.012), c + Vector3(a, -b, 0.012), c + Vector3(a, b, 0.012), c + Vector3(-a, b, 0.012)], q[1], Z)
	var p: Array = []
	for i in 4:
		p.append(c + Vector3([hx * 0.4, 0, -hx * 0.4, 0][i], [0, hy * 0.4, 0, -hy * 0.4][i], 0.013))
	M.dpoly(pt, T, p, col(DT, 4), Z)

static func crate(S: Array, F: Dictionary, h: Vector3, rp := OL, bands := true) -> void:
	var pt := M.part(S, 0)
	b6(pt, F, -h.x, h.x, -h.y, h.y, 0.0, h.z * 2.0, rp, 0.015)
	if bands:
		for x: float in [-0.62, 0.62]:
			for f: float in [-1.0, 1.0]:
				M.dpoly(pt, F, [Vector3((x - 0.09) * h.x, f * (h.y + 0.006), 0), Vector3((x + 0.09) * h.x, f * (h.y + 0.006), 0), Vector3((x + 0.09) * h.x, f * (h.y + 0.006), h.z * 2.0), Vector3((x - 0.09) * h.x, f * (h.y + 0.006), h.z * 2.0)], col(rp, 1), Vector3(0, f, 0))
			M.dpoly(pt, F, [Vector3((x - 0.09) * h.x, -h.y, h.z * 2.0 + 0.006), Vector3((x + 0.09) * h.x, -h.y, h.z * 2.0 + 0.006), Vector3((x + 0.09) * h.x, h.y, h.z * 2.0 + 0.006), Vector3((x - 0.09) * h.x, h.y, h.z * 2.0 + 0.006)], col(rp, 2), Z)
		for f: float in [-1.0, 1.0]:
			M.dline(pt, F, Vector3(-h.x, f * (h.y + 0.004), h.z * 1.45), Vector3(h.x, f * (h.y + 0.004), h.z * 1.45), col(rp, 0), Vector3(0, f, 0))
			M.dline(pt, F, Vector3(f * (h.x + 0.004), -h.y, h.z * 1.45), Vector3(f * (h.x + 0.004), h.y, h.z * 1.45), col(rp, 0), Vector3(f, 0, 0))

static func pile(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, seed := 1.0) -> void:      # a few ammunition crates on a pallet
	var F := fr(T, c, yaw)
	b6(M.part(S, 0), F, -0.72, 0.72, -0.62, 0.62, 0.0, 0.12, WD)
	for i in 6:
		var lv := i / 4
		crate(S, M.sub(F, Vector3([-0.34, 0.34, -0.34, 0.34, -0.30, 0.28][i], [-0.30, -0.30, 0.30, 0.30, -0.2, 0.1][i], 0.12 + 0.40 * lv), rr(-0.07, 0.07)), Vector3(0.31, 0.26, 0.195), OL if hs(i, seed) > 0.35 else OL2)

static func drum(S: Array, T: Dictionary, c: Vector3, rp := RU) -> void:
	var pt := M.part(S, 0)
	M.cyl(pt, T, c + Z * 0.44, Z, 0.29, 0.44, 12, rp, NE)
	for h: float in [0.30, 0.60]:
		M.cyl(pt, T, c + Z * h, Z, 0.303, 0.016, 12, rp, NE)
	B.disc(pt, T, c + Z * 0.886, Z, 0.24, col(rp, 2), 12)

# ================================================================ field works
static func bagline(S: Array, T: Dictionary, pts: Array, rows := 5, seed := 1.0, z0 := 0.0) -> void:      # sandbag wall along points [Vector2, ...]
	for s in pts.size() - 1:
		var a: Vector2 = pts[s]
		var b: Vector2 = pts[s + 1]
		var L := a.distance_to(b)
		var n := maxi(1, int(round(L / 0.50)))
		var w := L / n
		var F := fr(T, Vector3(a.x, a.y, z0), (b - a).angle())
		for r in rows:
			var k := n + 1 if r % 2 == 1 else n
			for j in k:
				var x := (j + 0.5) * w - (0.5 * w if r % 2 == 1 else 0.0)
				var h := hs(j + s * 7.0 + a.x, r + seed)
				var pt := M.part(S, 0)
				M.box(pt, M.sub(F, Vector3(clampf(x, 0.10, L - 0.10), 0.05 * (h - 0.5), 0.090 + 0.172 * r), 0.10 * (h - 0.5)), Vector3.ZERO, Vector3(w * 0.5, 0.17, 0.094), DT if h > 0.45 else HES, Vector3.ONE * 0.05)

## Wire baskets filled with earth, side by side from a to b. rows = layers (second layer set back).
static func hesco(S: Array, T: Dictionary, a: Vector2, b: Vector2, rows := 1, sz := 1.1, hh := 1.35, fine := true) -> void:
	var L := a.distance_to(b)
	var F := fr(T, Vector3(a.x, a.y, 0), (b - a).angle())
	for r in rows:
		var n := int(round((L - r * sz) / sz))
		for i in n:
			var x := (i + 0.5) * sz + r * sz * 0.5
			var h := hs(i + a.x * 1.3 + a.y, r + 2.0)
			var pt := M.part(S, 0)
			var z := r * hh
			var hw := sz * 0.5 - 0.02
			var top := z + hh - 0.05 * h
			b6(pt, F, x - hw, x + hw, -hw, hw, z, top, HES if h > 0.4 else DT, 0.05 if fine else 0.0, NE)
			blot(pt, F, Vector3(x, 0, top + 0.002), Vector3(hw * 0.72, 0, 0), Vector3(0, hw * 0.72, 0), Z, col(DT, 2, 0.75), 8)
			for f: float in [-1.0, 1.0]:
				var y := f * (hw + 0.012)
				var g := col(HES, 0, 1.0)
				M.dline(pt, F, Vector3(x - hw, y, z), Vector3(x - hw, y, top), g, Vector3(0, f, 0))
				M.dline(pt, F, Vector3(x - hw, y, top), Vector3(x + hw, y, top), g, Vector3(0, f, 0))
				if fine:
					for j in 3:
						M.dline(pt, F, Vector3(x - hw + (j + 1) * sz * 0.25, y, z), Vector3(x - hw + (j + 1) * sz * 0.25, y, top), Color(g.r, g.g, g.b, 0.5), Vector3(0, f, 0))
						M.dline(pt, F, Vector3(x - hw, y, z + (j + 1) * hh * 0.25), Vector3(x + hw, y, z + (j + 1) * hh * 0.25), Color(g.r, g.g, g.b, 0.5), Vector3(0, f, 0))
				M.dline(pt, F, Vector3(x + f * (hw + 0.012), -hw, top), Vector3(x + f * (hw + 0.012), hw, top), g, Vector3(f, 0, 0))

static func twall(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, h := 3.0, w := 1.5) -> void:      # tall concrete slab on a foot; faces +x
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	ext(pt, F, [Vector2(-0.42, 0), Vector2(0.42, 0), Vector2(0.42, 0.18), Vector2(0.15, 0.55), Vector2(0.09, h), Vector2(-0.09, h), Vector2(-0.15, 0.55), Vector2(-0.42, 0.18)], -w * 0.5 + 0.02, w * 0.5 - 0.02, CON)
	for f: float in [-1.0, 1.0]:
		blot(pt, F, Vector3(f * 0.13, rr(-0.3, 0.3), h * 0.55), Vector3(0, w * 0.25, 0), Vector3(0, 0, h * 0.12), Vector3(f, 0, 0), col(CON, 1, 0.25))

static func jersey(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, l := 2.0) -> void:
	ext(M.part(S, 0), fr(T, c, yaw), [Vector2(-0.32, 0), Vector2(0.32, 0), Vector2(0.32, 0.10), Vector2(0.14, 0.34), Vector2(0.09, 0.85), Vector2(-0.09, 0.85), Vector2(-0.14, 0.34), Vector2(-0.32, 0.10)], -l * 0.5, l * 0.5, CON)

## Guard tower on four legs: deck height h, half width w, corrugated roof, bag parapet.
static func tower(S: Array, T: Dictionary, c: Vector3, h := 4.0, w := 1.25, yaw := 0.0, rp := WD, bags := true) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	var q: Array = []
	for i in 4:
		var s := Vector3([-1, 1, 1, -1][i], [-1, -1, 1, 1][i], 0)
		q.append([s * w * 1.12, s * w * 0.92 + Z * h, s * w * 0.92 + Z * (h + 2.35)])
		B.rod(pt, F, q[i][0], q[i][1], 0.085, rp, 6)
		B.rod(pt, F, q[i][1], q[i][2], 0.055, rp, 6)
	for i in 4:
		var a: Array = q[i]
		var b: Array = q[(i + 1) % 4]
		B.rod(pt, F, (a[0] as Vector3).lerp(a[1], 0.06), (b[0] as Vector3).lerp(b[1], 0.50), 0.04, rp, 5)
		B.rod(pt, F, (b[0] as Vector3).lerp(b[1], 0.52), (a[0] as Vector3).lerp(a[1], 0.96), 0.04, rp, 5)
	var pd := M.part(S, 0)
	b6(pd, F, -w, w, -w, w, h - 0.14, h, rp)
	for i in 6:
		M.dline(pd, F, Vector3(-w + (i + 0.5) * w / 3.0, -w, h + 0.006), Vector3(-w + (i + 0.5) * w / 3.0, w, h + 0.006), col(rp, 0), Z)
	if bags:
		bagline(S, F, [Vector2(-w + 0.15, -w + 0.17), Vector2(w - 0.17, -w + 0.17), Vector2(w - 0.17, w - 0.17), Vector2(-w + 0.15, w - 0.17)], 5, 3.0, h)
	else:
		for s: Array in [[-w, w, -w, -w + 0.06], [-w, w, w - 0.06, w], [w - 0.06, w, -w, w]]:
			b6(M.part(S, 0), F, s[0], s[1], s[2], s[3], h, h + 0.95, rp)
	var rf := M.part(S, 0)
	var e := w + 0.35
	M.prism(rf, F, [Vector3(-e, -e, h + 2.30), Vector3(e, -e, h + 2.62), Vector3(e, e, h + 2.62), Vector3(-e, e, h + 2.30)], Vector3(0, 0, -0.06), MT)
	for i in 11:
		var y := lerpf(-e, e, (i + 0.5) / 11.0)
		M.dline(rf, F, Vector3(-e, y, h + 2.306), Vector3(e, y, h + 2.626), col(MT, 1), Z)
	blot(rf, F, Vector3(0.3, 0.2, h + 2.49), Vector3(0.6, 0, 0.075), Vector3(0, 0.4, 0), Z, Color(0.36, 0.22, 0.15, 0.35))
	var ld := M.part(S, 0)      # ladder at the back
	for s: float in [-0.2, 0.2]:
		B.rod(ld, F, Vector3(-w - 0.75, s, 0), Vector3(-w - 0.02, s, h + 0.15), 0.028, rp, 5)
	for i in int(h / 0.32):
		var u := (i + 0.7) * 0.32 / (h + 0.15)
		B.rod(ld, F, Vector3(lerpf(-w - 0.75, -w - 0.02, u), -0.2, u * (h + 0.15)), Vector3(lerpf(-w - 0.75, -w - 0.02, u), 0.2, u * (h + 0.15)), 0.018, rp, 4)

## Army tent along x: half length l, half width w.
static func tent(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, l := 4.0, w := 2.6, rp := CL) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	var pr := [Vector2(-w, 0), Vector2(-w * 0.97, 1.35), Vector2(-w * 0.52, 2.30), Vector2(0, 2.65), Vector2(w * 0.52, 2.30), Vector2(w * 0.97, 1.35), Vector2(w, 0)]
	var bays := int(round(l * 2.0 / 1.6))
	for b in bays:
		var x0 := -l + 2.0 * l * b / bays
		var x1 := -l + 2.0 * l * (b + 1) / bays
		for i in pr.size() - 1:
			var p: Vector2 = pr[i]
			var q: Vector2 = pr[i + 1]
			var sg := 0.0
			M.face(pt, F, [Vector3(x0, p.x, p.y), Vector3(x1, p.x, p.y), Vector3(x1, q.x, q.y - sg), Vector3(x0, q.x, q.y - sg)], Vector3((x0 + x1) * 0.5, 0, 0.6), rp, NE)
		if b > 0:
			for i in pr.size() - 1:
				var p: Vector2 = pr[i]
				var q: Vector2 = pr[i + 1]
				var n := Vector3(0, -(q.y - p.y), q.x - p.x).normalized() * (1.0 if q.x > p.x or true else -1.0)
				M.dline(pt, F, Vector3(x0, p.x, p.y) + n * 0.012, Vector3(x0, q.x, q.y) + n * 0.012, col(rp, 1), n)
	for e: float in [-l, l]:
		M.face(pt, F, pr.map(func(q): return Vector3(e, q.x, q.y)), Vector3(0, 0, 1), rp, {})
		var n := Vector3(signf(e), 0, 0)
		M.dpoly(pt, F, [Vector3(e + n.x * 0.01, -0.55, 0), Vector3(e + n.x * 0.01, 0.55, 0), Vector3(e + n.x * 0.01, 0.42, 1.95), Vector3(e + n.x * 0.01, -0.42, 1.95)], Color8(30, 31, 24), n)
	for i in int(l * 2.0):
		blot(pt, F, Vector3(rr(-l * 0.8, l * 0.8), w * 0.26, 2.475), Vector3(0.4, 0, 0), Vector3(0, 0.45, -0.30), Vector3(0, 0.55, 0.83), col(rp, 1 if i % 2 else 5, 0.16), 8)
	for s: float in [-1.0, 1.0]:      # guy lines
		for i in 4:
			var x := lerpf(-l * 0.92, l * 0.92, i / 3.0)
			M.dline(pt, F, Vector3(x, s * w * 0.97, 1.35), Vector3(x, s * (w + 1.0), 0.02), Color8(70, 66, 52))

static func container(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, l := 3.03, rp := OL, door := false) -> void:      # shipping container along x, half length l
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	b6(pt, F, -l, l, -1.22, 1.22, 0.0, 2.59, rp)
	for f: float in [-1.0, 1.0]:
		var n := int(l * 2.0 / 0.28)
		for i in n:
			var x := -l + 0.16 + i * (l * 2.0 - 0.3) / (n - 1)
			M.dline(pt, F, Vector3(x, f * 1.226, 0.16), Vector3(x, f * 1.226, 2.42), col(rp, 1 if i % 2 == 0 else 4), Vector3(0, f, 0))
		for z: float in [0.12, 2.46]:
			M.dline(pt, F, Vector3(-l, f * 1.226, z), Vector3(l, f * 1.226, z), col(rp, 0), Vector3(0, f, 0))
		for y: float in [-0.62, -0.12, 0.12, 0.62]:
			M.dline(pt, F, Vector3(f * (l + 0.006), y, 0.15), Vector3(f * (l + 0.006), y, 2.45), col(MT, 4), Vector3(f, 0, 0))
		M.dline(pt, F, Vector3(f * (l + 0.006), 0, 0.12), Vector3(f * (l + 0.006), 0, 2.47), col(rp, 0), Vector3(f, 0, 0))
	for i in 3:
		blot(pt, F, Vector3(rr(-l * 0.7, l * 0.7), rr(-0.6, 0.6), 2.592), Vector3(0.6, 0, 0), Vector3(0, 0.35, 0), Z, Color(0.34, 0.21, 0.14, 0.30))
	if door:
		b6(pt, F, 0.4, 1.4, 1.22, 1.25, 0.12, 2.15, MT)
		b6(pt, F, -l + 0.6, -l + 1.6, 1.22, 1.26, 1.15, 1.95, GL)

## Lattice mast with guy wires.
static func mast(S: Array, T: Dictionary, c: Vector3, h := 12.0, w := 0.35, guys := true) -> void:
	var pt := M.part(S, 0)
	var n := int(h / 1.0)
	for i in 3:
		var a := TAU * i / 3.0
		var b := TAU * (i + 1) / 3.0
		var p := Vector3(cos(a), sin(a), 0) * w
		var q := Vector3(cos(b), sin(b), 0) * w
		B.rod(pt, T, c + p, c + p * 0.5 + Z * h, 0.030, MT, 5)
		for j in n:
			var u := float(j) / n
			var v := float(j + 1) / n
			M.dline(pt, T, c + p * lerpf(1.0, 0.5, u) + Z * h * u, c + q * lerpf(1.0, 0.5, v) + Z * h * v, col(MT, 1))
			M.dline(pt, T, c + p * lerpf(1.0, 0.5, u) + Z * h * u, c + q * lerpf(1.0, 0.5, u) + Z * h * u, col(MT, 1))
		if guys:
			M.dline(pt, T, c + Z * h * 0.92, c + Vector3(cos(a + 0.5), sin(a + 0.5), 0) * h * 0.42 + Z * 0.02, Color8(44, 46, 46))
	B.rod(pt, T, c + Z * h, c + Z * (h + 1.6), 0.022, BK, 4)
	for z: float in [0.72, 0.84, 0.95]:
		for s: float in [-1.0, 1.0]:
			B.rod(pt, T, c + Z * h * z, c + Z * h * z + Vector3(s * 0.75, 0.2 * s, 0), 0.018, BK, 4)
			B.rod(pt, T, c + Z * (h * z - 0.35) + Vector3(s * 0.75, 0.2 * s, 0), c + Z * (h * z + 0.35) + Vector3(s * 0.75, 0.2 * s, 0), 0.016, BK, 4)

static func whip(S: Array, T: Dictionary, c: Vector3, h := 3.0) -> void:
	var pt := M.part(S, 0)
	bx(pt, T, c + Z * 0.12, Vector3(0.10, 0.10, 0.12), OL)
	B.rod(pt, T, c + Z * 0.2, c + Z * h, 0.016, BK, 4)

static func dish(S: Array, F: Dictionary, r := 0.9, el := 0.7, rp := WHT) -> void:      # looks along +x, up by el
	var pt := M.part(S, 0)
	B.rod(pt, F, Vector3.ZERO, Vector3(0, 0, 0.55 + r * 0.6), 0.06, MT, 6)
	for s: float in [-1.0, 1.0]:
		B.rod(pt, F, Vector3(0.45 * s, 0.35, 0), Vector3(0, 0, 0.5), 0.03, MT, 5)
	var c := Vector3(0, 0, 0.6 + r * 0.7)
	var ax := Vector3(cos(el), 0, sin(el))
	K.ring(pt, F, c, ax, 0.05, 0.02, r * 0.6, 0.10 * r, rp, true, 16)
	K.ring(pt, F, c, ax, r * 0.6, 0.10 * r, r, 0.32 * r, rp, true, 16)
	K.ring(pt, F, c, ax, 0.05, -0.03, r * 0.6, 0.06 * r, rp, false, 16)
	K.ring(pt, F, c, ax, r * 0.6, 0.06 * r, r, 0.31 * r, rp, false, 16)
	var u := ax.cross(Vector3(0, 1, 0)).normalized()
	for q: Vector3 in [u, Vector3(0, 1, 0), Vector3(0, -1, 0)]:
		B.rod(pt, F, c + ax * r * 0.3 + q * r * 0.92, c + ax * r * 0.95, 0.014, MT, 4)
	bx(pt, F, c + ax * r * 0.97, Vector3.ONE * 0.06, BK)

static func genset(S: Array, T: Dictionary, c: Vector3, yaw := 0.0) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	b6(pt, F, -1.1, 1.1, -0.5, 0.5, 0.10, 0.22, BK)
	b6(pt, F, -1.05, 1.05, -0.48, 0.48, 0.22, 1.35, OL2, 0.04)
	for f: float in [-1.0, 1.0]:
		K.vent(pt, F, Vector3(-0.55, f * 0.482, 0.80), Vector3(0.36, 0, 0), Vector3(0, 0, 0.34), Vector3(0, f, 0), 7)
		K.seam(pt, F, [Vector3(0.05, f * 0.482, 0.30), Vector3(0.05, f * 0.482, 1.25)], Vector3(0, f, 0))
	screen(pt, M.sub(F, Vector3(0.6, 0.49, 0.9), PI * 0.5), Vector3.ZERO, 0.22, 0.14, Color8(240, 170, 60))
	B.rod(pt, F, Vector3(-0.8, 0.1, 1.35), Vector3(-0.8, 0.1, 1.80), 0.06, RU, 8)
	bx(pt, F, Vector3(0.35, 0, 1.36), Vector3(0.28, 0.28, 0.02), BK)

static func cable(S: Array, T: Dictionary, pts: Array) -> void:      # lies on the ground
	var pt := M.part(S, 0)
	for i in pts.size() - 1:
		M.dline(pt, T, pts[i] + Z * 0.03, pts[i + 1] + Z * 0.03, Color8(24, 24, 24))
		M.dline(pt, T, pts[i] + Vector3(0, 0.05, 0.03), pts[i + 1] + Vector3(0, 0.05, 0.03), Color8(34, 34, 33))

## Light mast on a trailer. lit 0/1.
static func lights(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, h := 6.0, lit := 0.0) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	b6(pt, F, -0.7, 0.7, -0.45, 0.45, 0.35, 1.05, OL2, 0.03)
	for s: float in [-0.52, 0.52]:
		wheel(pt, F, Vector3(0, s, 0.32), 0.32, 0.10)
		B.rod(pt, F, Vector3(0.6, s * 0.9, 0.4), Vector3(1.0, s * 2.2, 0.02), 0.03, MT, 5)
		B.rod(pt, F, Vector3(-0.6, s * 0.9, 0.4), Vector3(-1.0, s * 2.2, 0.02), 0.03, MT, 5)
	B.rod(pt, F, Vector3(0, 0, 1.0), Vector3(0, 0, h * 0.6), 0.07, MT, 6)
	B.rod(pt, F, Vector3(0, 0, h * 0.6), Vector3(0, 0, h), 0.045, MT, 6)
	B.rod(pt, F, Vector3(0, -0.75, h), Vector3(0, 0.75, h), 0.035, MT, 5)
	for i in 4:
		lamp(pt, F, Vector3(0.06, -0.62 + i * 0.413, h - 0.05), Vector3(0.75, 0, -0.66), 0.17, lit)

static func lamp(pt, F, c: Vector3, d: Vector3, r: float, lit: float) -> void:
	d = d.normalized()
	M.cyl(pt, F, c, d, r * 0.75, r * 0.45, 10, BK, NE, 0.0, r)
	M.cyl(pt, F, c + d * r * 0.46, d, r * 0.88, 0.008, 10, R.flat(Color(1.0, 0.95, 0.78) if lit > 0.5 else Color(0.55, 0.58, 0.56)), NE)

## Camouflage net on poles over a rectangle; h = height at the poles.
static func net(S: Array, T: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, seed := 1, den := 0.86) -> void:
	var nx := maxi(2, int(round((x1 - x0) / 0.85)))
	var ny := maxi(2, int(round((y1 - y0) / 0.85)))
	var ht := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / ny
		var sag := 0.35 * sin(u * PI * 3.0) * sin(v * PI * 2.0) + 0.16 * (hs(i, j + seed) - 0.5)
		var edge := minf(minf(u, 1.0 - u) * nx, minf(v, 1.0 - v) * ny)
		return Vector3(lerpf(x0, x1, u) + 0.2 * (hs(j, i) - 0.5), lerpf(y0, y1, v) + 0.2 * (hs(i, j) - 0.5), h - 0.18 + sag * 0.6 - (0.55 if edge < 0.5 else 0.0))
	var pt := M.part(S, 0)
	for i in nx:
		for j in ny:
			if hs(i * 3.0 + seed, j * 5.0) > den:
				continue
			var q := [ht.call(i, j), ht.call(i + 1, j), ht.call(i + 1, j + 1), ht.call(i, j + 1)]
			var c: Array = [OL, OL2, LEAF, OL][int(hs(i + seed, j * 1.7) * 3.99)]
			M.face(pt, T, [q[0], q[1], q[2]], (q[0] as Vector3) - Z, c, NE)
			M.face(pt, T, [q[0], q[2], q[3]], (q[0] as Vector3) - Z, c, NE)
			for n in 3:
				var p: Vector3 = (q[0] as Vector3).lerp(q[2], hs(i + n, j)).lerp(q[1 if n % 2 else 3], 0.4 * hs(j, n))
				blot(pt, T, p + Z * 0.03, Vector3(0.17, 0, 0), Vector3(0, 0.12, 0), Z, col([LEAF, OL2, OL][n], 1 + n), 6)
	var pl := M.part(S, 0)
	for x: float in [x0 + 0.15, (x0 + x1) * 0.5, x1 - 0.15]:
		for y: float in [y0 + 0.15, y1 - 0.15]:
			B.rod(pl, T, Vector3(x, y, 0), Vector3(x, y, h - 0.35), 0.04, WD, 5)

static func bush(S: Array, T: Dictionary, c: Vector3, r := 0.7, seed := 1.0, rp := LEAF) -> void:
	var pt := M.part(S, 0)
	for i in 16:
		var a := hs(i, seed) * TAU
		var d := r * sqrt(hs(seed, i)) * 0.75
		var p := c + Vector3(cos(a) * d, sin(a) * d, r * (0.16 + 0.55 * (1.0 - d / r) * hs(i, seed + 3.0)))
		var s := r * (0.24 + 0.18 * hs(i, seed + 5.0))
		M.cyl(pt, T, p, Vector3(hs(i, 1.0) - 0.5, hs(i, 2.0) - 0.5, 1.2), s, s * 0.35, 6, rp, NE, 0.0, s * 0.45)

static func tree(S: Array, T: Dictionary, c: Vector3, h := 5.0, seed := 1.0) -> void:      # dry, wind-bent tree with a loose crown
	var pt := M.part(S, 0)
	var a := c
	var d := Vector3(hs(seed) - 0.5, hs(seed, 2.0) - 0.5, 2.6).normalized()
	var tip: Array = []
	for i in 4:
		var b := a + d * h * 0.16
		B.rod(pt, T, a, b, 0.16 - 0.028 * i, WD, 6)
		a = b
		d = (d + Vector3(hs(seed, i + 3.0) - 0.5, hs(seed, i + 7.0) - 0.5, 0.2) * 0.7).normalized()
		if i > 0:
			for k in 2:
				var e := (d + Vector3(cos(seed * 3.0 + i * 2.1 + k * PI), sin(seed * 3.0 + i * 2.1 + k * PI), 0.1) * 1.1).normalized()
				var q := a + e * h * (0.26 - 0.03 * i)
				B.rod(pt, T, a, q, 0.05, WD, 5)
				tip.append(q)
	tip.append(a)
	for i in tip.size():
		bush(S, T, (tip[i] as Vector3) - Z * h * 0.05, h * (0.15 + 0.05 * hs(i, seed)), seed + i * 1.7)

static func rock(S: Array, T: Dictionary, c: Vector3, r: float, seed := 1.0, rp := CON2) -> void:
	var pt := M.part(S, 0)
	var n := 7
	var lo: Array = []
	var hi: Array = []
	for i in n:
		var a := TAU * (i + 0.5 * hs(i, seed)) / n
		var q := r * (0.75 + 0.45 * hs(seed, i))
		lo.append(c + Vector3(cos(a) * q, sin(a) * q * 0.8, 0))
		hi.append(c + Vector3(cos(a) * q * 0.55, sin(a) * q * 0.45, r * (0.45 + 0.35 * hs(i, seed + 2.0))))
	var m := c + Z * r * 0.72
	for i in n:
		var k := (i + 1) % n
		M.face(pt, T, [lo[i], lo[k], hi[k]], c, rp, NE)
		M.face(pt, T, [lo[i], hi[k], hi[i]], c, rp, NE)
		M.face(pt, T, [hi[i], hi[k], m], c, rp, NE)

static func rubble(S: Array, T: Dictionary, c: Vector3, r: float, n := 14, seed := 1.0, rp := CON) -> void:
	for i in n:
		var a := hs(i, seed) * TAU
		var d := r * sqrt(hs(seed, i))
		var s := 0.07 + 0.20 * hs(i, seed + 1.0) * (1.2 - d / r)
		M.box(M.part(S, 0), fr(T, c + Vector3(cos(a) * d, sin(a) * d, s * 0.6), hs(i, 9.0) * 3.0), Vector3.ZERO, Vector3(s * 1.3, s, s * 0.6), rp, Vector3.ONE * s * 0.25)

# ================================================================ vehicles (x forward)
static func wheel(pt, F, c: Vector3, r: float, hw: float, hub := OL) -> void:
	M.cyl(pt, F, c, Vector3(0, 1, 0), r, hw, 14, K.RB, NE)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, s, 0)
		B.disc(pt, F, c + n * (hw + 0.004), n, r * 0.60, col(hub, 1), 12)
		B.disc(pt, F, c + n * (hw + 0.007), n, r * 0.48, col(hub, 3), 12)
		B.disc(pt, F, c + n * (hw + 0.010), n, r * 0.20, col(hub, 1), 8)

static func cab(S: Array, F: Dictionary, x0: float, x1: float, w: float, z0: float, z1: float, rp: Array) -> void:      # flat-nosed army cab
	var pt := M.part(S, 0)
	var h := z1 - z0
	ext(pt, F, [Vector2(x0, z0), Vector2(x1 - 0.05, z0), Vector2(x1, z0 + h * 0.50), Vector2(x1 - 0.22, z1 - 0.06), Vector2(x1 - 0.36, z1), Vector2(x0, z1)], -w, w, rp)
	var a := Vector2(x1, z0 + h * 0.52)
	var b := Vector2(x1 - 0.21, z1 - 0.09)
	var n := Vector3((b - a).y, 0, -(b - a).x).normalized()
	for s: float in [-1.0, 1.0]:      # two windscreens, side window, door seam, lamp, mirror
		M.dpoly(pt, F, [Vector3(a.x, s * 0.05, a.y) + n * 0.012, Vector3(a.x, s * (w - 0.10), a.y) + n * 0.012, Vector3(b.x, s * (w - 0.14), b.y) + n * 0.012, Vector3(b.x, s * 0.05, b.y) + n * 0.012], col(GL, 2), n)
		M.dline(pt, F, Vector3(a.x, s * 0.20, a.y) + n * 0.016 + Z * 0.08, Vector3(b.x, s * 0.45, b.y) + n * 0.016, col(GL, 5), n)
		var y := s * (w + 0.008)
		M.dpoly(pt, F, [Vector3(x1 - 0.18, y, z0 + h * 0.54), Vector3(x0 + 0.28, y, z0 + h * 0.54), Vector3(x0 + 0.28, y, z1 - 0.14), Vector3(x1 - 0.42, y, z1 - 0.14)], col(GL, 2), Vector3(0, s, 0))
		K.seam(pt, F, [Vector3(x0 + 0.16, y, z1 - 0.06), Vector3(x0 + 0.16, y, z0 + 0.10), Vector3(x1 - 0.16, y, z0 + 0.10), Vector3(x1 - 0.12, y, z0 + h * 0.5)], Vector3(0, s, 0), col(rp, 0))
		B.disc(pt, F, Vector3(x1 - 0.03, s * (w - 0.22), z0 + h * 0.24), Vector3(1, 0, 0), 0.11, Color8(188, 188, 170), 10)
		B.rod(pt, F, Vector3(x1 - 0.25, s * w, z0 + h * 0.62), Vector3(x1 - 0.10, s * (w + 0.26), z0 + h * 0.72), 0.015, BK, 4)
		bx(pt, F, Vector3(x1 - 0.10, s * (w + 0.27), z0 + h * 0.72), Vector3(0.02, 0.08, 0.17), BK)
	b6(pt, F, x1 - 0.06, x1 + 0.08, -w, w, z0 - 0.12, z0 + 0.14, BK)
	for i in 5:
		M.dline(pt, F, Vector3(x1 - 0.045 + 0.045 * (i * 0.13), -0.42, z0 + 0.22 + i * 0.07), Vector3(x1 - 0.045 + 0.045 * (i * 0.13), 0.42, z0 + 0.22 + i * 0.07), INK, Vector3(1, 0, 0))

## Cargo truck, 7.6 m. load: "tarp", "open", "tank".
static func truck(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, load := "tarp", rp := OL) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	b6(pt, F, -3.7, 3.4, -0.45, 0.45, 0.62, 0.86, BK)
	for x: float in [2.55, -1.55, -2.85]:
		for s: float in [-1.0, 1.0]:
			wheel(pt, F, Vector3(x, s * 0.98, 0.55), 0.55, 0.17, rp)
			b6(pt, F, x - 0.62, x + 0.62, s * 0.98 - 0.20, s * 0.98 + 0.20, 1.12, 1.17, rp)
	b6(pt, F, 0.8, 1.6, 0.55, 1.05, 0.55, 1.0, rp, 0.03)
	cab(S, F, 1.55, 3.75, 1.18, 0.95, 2.75, rp)
	var bd := M.part(S, 0)
	if load == "tank":
		M.cyl(bd, F, Vector3(-1.25, 0, 1.98), Vector3(1, 0, 0), 0.98, 2.35, 18, rp, NE)
		for x: float in [-3.0, -1.9, -0.7, 0.4]:
			M.cyl(bd, F, Vector3(x, 0, 1.98), Vector3(1, 0, 0), 1.0, 0.03, 18, rp, NE)
		bx(bd, F, Vector3(-1.25, 0, 3.0), Vector3(0.4, 0.3, 0.09), rp)
		return
	b6(bd, F, -3.8, 1.35, -1.20, 1.20, 1.18, 1.30, WD)
	for s: float in [-1.0, 1.0]:
		b6(bd, F, -3.8, 1.35, s * 1.20 - 0.03, s * 1.20 + 0.03, 1.25, 1.85, rp)
		for i in 6:
			M.dline(bd, F, Vector3(-3.6 + i * 0.95, s * 1.235, 1.27), Vector3(-3.6 + i * 0.95, s * 1.235, 1.83), col(rp, 0), Vector3(0, s, 0))
	b6(bd, F, -3.83, -3.77, -1.2, 1.2, 1.25, 1.85, rp)
	b6(bd, F, 1.32, 1.38, -1.2, 1.2, 1.25, 2.1, rp)
	if load == "tarp":
		var pr := [Vector2(-1.21, 1.80), Vector2(-1.18, 2.85), Vector2(-0.75, 3.18), Vector2(0.75, 3.18), Vector2(1.18, 2.85), Vector2(1.21, 1.80)]
		for b in 5:
			var x0 := -3.8 + b * 1.03
			for i in pr.size() - 1:
				var p: Vector2 = pr[i]
				var q: Vector2 = pr[i + 1]
				M.face(bd, F, [Vector3(x0, p.x, p.y), Vector3(x0 + 1.03, p.x, p.y), Vector3(x0 + 1.03, q.x, q.y), Vector3(x0, q.x, q.y)], Vector3(x0 + 0.5, 0, 2.0), CL, NE)
				var n := Vector3(0, -(q.y - p.y), q.x - p.x).normalized()
				M.dline(bd, F, Vector3(x0, p.x, p.y) + n * 0.012, Vector3(x0, q.x, q.y) + n * 0.012, col(CL, 1), n)
		M.face(bd, F, pr.map(func(q): return Vector3(1.35, q.x, q.y)), Vector3(0, 0, 2.2), CL, {})
		M.face(bd, F, pr.map(func(q): return Vector3(-3.8, q.x, q.y)), Vector3(0, 0, 2.2), BK, {})
	else:
		pile(S, F, Vector3(-2.6, 0, 1.30), 0.0, 4.0)
		pile(S, F, Vector3(-0.8, 0.1, 1.30), 0.1, 9.0)

## Pickup with a heavy machine gun on the bed (or none).
static func pickup(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, gun := true, rp := DT) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	ext(pt, F, [Vector2(-2.55, 0.52), Vector2(2.40, 0.52), Vector2(2.48, 0.80), Vector2(2.38, 1.04), Vector2(1.18, 1.16), Vector2(0.62, 1.78), Vector2(-0.62, 1.80), Vector2(-0.82, 1.10), Vector2(-2.55, 1.08)], -0.86, 0.86, rp)
	b6(pt, F, -2.45, -0.86, -0.74, 0.74, 1.06, 1.13, BK)
	for s: float in [-1.0, 1.0]:
		for x: float in [1.62, -1.55]:
			wheel(pt, F, Vector3(x, s * 0.80, 0.39), 0.39, 0.13, MT)
			var n := Vector3(0, s, 0)
			var p: Array = []
			for i in 9:
				var a := PI * i / 8.0
				p.append(Vector3(x + cos(a) * 0.50, s * 0.868, 0.46 + sin(a) * 0.42))
			M.dpoly(pt, F, p, col(BK, 1), n)
		var y := s * 0.870
		M.dpoly(pt, F, [Vector3(1.02, y, 1.20), Vector3(0.62, y, 1.68), Vector3(0.10, y, 1.70), Vector3(0.10, y, 1.20)], col(GL, 2), Vector3(0, s, 0))
		M.dpoly(pt, F, [Vector3(0.02, y, 1.20), Vector3(0.02, y, 1.70), Vector3(-0.58, y, 1.71), Vector3(-0.70, y, 1.20)], col(GL, 2), Vector3(0, s, 0))
		K.seam(pt, F, [Vector3(1.05, y, 0.62), Vector3(1.05, y, 1.17)], Vector3(0, s, 0), col(rp, 0))
		K.seam(pt, F, [Vector3(0.06, y, 0.62), Vector3(0.06, y, 1.72)], Vector3(0, s, 0), col(rp, 0))
		K.seam(pt, F, [Vector3(-0.80, y, 0.62), Vector3(-0.80, y, 1.10)], Vector3(0, s, 0), col(rp, 0))
		b6(pt, F, -2.5, -0.84, s * 0.83 - 0.04, s * 0.83 + 0.04, 1.06, 1.42, rp)
		B.disc(pt, F, Vector3(2.45, s * 0.62, 0.86), Vector3(1, 0, 0.1), 0.10, Color8(196, 196, 180), 9)
	var n1 := Vector3(0.62, 0, 0.56).normalized()
	M.dpoly(pt, F, [Vector3(1.16, -0.74, 1.20) + n1 * 0.012, Vector3(1.16, 0.74, 1.20) + n1 * 0.012, Vector3(0.68, 0.70, 1.73) + n1 * 0.012, Vector3(0.68, -0.70, 1.73) + n1 * 0.012], col(GL, 2), n1)
	b6(pt, F, -2.53, -2.45, -0.86, 0.86, 1.06, 1.42, rp)
	b6(pt, F, 2.38, 2.56, -0.84, 0.84, 0.48, 0.66, BK)
	if gun:
		B.rod(pt, F, Vector3(-1.6, 0, 1.12), Vector3(-1.6, 0, 1.95), 0.05, MT, 6)
		b6(pt, F, -1.95, -1.15, -0.07, 0.07, 1.95, 2.12, BK)
		B.rod(pt, F, Vector3(-1.15, 0, 2.05), Vector3(0.05, 0, 2.08), 0.028, BK, 6)
		b6(pt, F, -1.35, -1.30, -0.34, 0.34, 1.80, 2.35, OL)
		b6(pt, F, -1.75, -1.45, 0.07, 0.30, 1.88, 2.12, OL)

## Eight-wheeled missile launcher, 13 m. up 0..1 raises the four tubes.
static func tel(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, up := 1.0, rp := OL) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	ext(pt, F, [Vector2(-6.2, 0.85), Vector2(6.0, 0.85), Vector2(6.0, 1.50), Vector2(-6.2, 1.50)], -1.25, 1.25, rp)
	for x: float in [4.6, 2.6, -2.6, -4.6]:
		for s: float in [-1.0, 1.0]:
			wheel(pt, F, Vector3(x, s * 1.22, 0.72), 0.72, 0.24, rp)
			b6(pt, F, x - 0.85, x + 0.85, s * 1.24 - 0.27, s * 1.24 + 0.27, 1.48, 1.55, rp)
	for s: float in [-1.0, 1.0]:      # boxes between the axles, jacks
		b6(pt, F, -1.5, 1.4, s * 1.30 - 0.22, s * 1.30 + 0.22, 0.60, 1.45, rp, 0.03)
		K.vent(pt, F, Vector3(-0.7, s * 1.522, 1.0), Vector3(0.45, 0, 0), Vector3(0, 0, 0.25), Vector3(0, s, 0), 5)
		for x: float in [-5.9, 0.0, 5.6]:
			B.rod(pt, F, Vector3(x, s * 1.35, 1.35), Vector3(x, s * 1.75, 1.15), 0.10, MT, 6)
			B.rod(pt, F, Vector3(x, s * 1.75, 1.25), Vector3(x, s * 1.75, 0.10), 0.09, MT, 8)
			M.cyl(pt, F, Vector3(x, s * 1.75, 0.06), Z, 0.30, 0.05, 10, MT, NE)
	cab(S, F, 4.0, 6.5, 1.30, 1.30, 3.05, rp)
	var eq := M.part(S, 0)
	b6(eq, F, 1.6, 3.85, -1.25, 1.25, 1.5, 2.85, rp, 0.04)
	for s: float in [-1.0, 1.0]:
		K.vent(eq, F, Vector3(2.7, s * 1.255, 2.2), Vector3(0.6, 0, 0), Vector3(0, 0, 0.40), Vector3(0, s, 0), 7)
	b6(eq, F, 2.0, 3.4, -0.7, 0.7, 2.85, 2.98, MT)
	whip(S, F, Vector3(3.6, 1.0, 2.85), 3.0)
	# tubes hinge at the tail
	var H := M.sub(F, Vector3(-5.75, 0, 1.75), 0.0, up * PI * 0.5)
	var tb := M.part(S, 0)
	for y: float in [-0.95, -0.32, 0.32, 0.95]:
		var yy := y * 0.98
		var z := 0.40
		M.cyl(tb, H, Vector3(3.65, yy, z), Vector3(1, 0, 0), 0.30, 3.55, 14, rp, NE)
		for x: float in [0.25, 1.9, 3.6, 5.3, 7.0]:
			M.cyl(tb, H, Vector3(x, yy, z), Vector3(1, 0, 0), 0.335, 0.055, 14, rp, NE)
		M.cyl(tb, H, Vector3(7.24, yy, z), Vector3(1, 0, 0), 0.27, 0.05, 14, CON, NE)
	for x: float in [0.7, 3.0, 5.6]:
		b6(tb, H, x - 0.10, x + 0.10, -1.28, 1.28, -0.06, 0.14, MT)
	for s: float in [-1.0, 1.0]:
		b6(tb, H, 0.0, 6.2, s * 0.62 - 0.07, s * 0.62 + 0.07, -0.10, 0.04, MT)
		var foot := Vector3(-3.0, s * 0.62, 1.55)
		var hd := _hp(up, Vector3(2.6, s * 0.62, -0.05))
		K.ram(eq, F, foot, hd, 0.10, 1.6)

static func _hp(up: float, p: Vector3) -> Vector3:      # point of the tube frame in the truck's frame
	var a := up * PI * 0.5
	return Vector3(-5.75 + p.x * cos(a) - p.z * sin(a), p.y, 1.75 + p.x * sin(a) + p.z * cos(a))

## Search radar on an eight-wheeler: big flat panel. turn = heading of the panel, up 0..1.
static func radar(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, turn := 0.0, rp := OL) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	ext(pt, F, [Vector2(-5.4, 0.85), Vector2(5.2, 0.85), Vector2(5.2, 1.50), Vector2(-5.4, 1.50)], -1.25, 1.25, rp)
	for x: float in [3.9, 2.1, -2.3, -4.1]:
		for s: float in [-1.0, 1.0]:
			wheel(pt, F, Vector3(x, s * 1.22, 0.68), 0.68, 0.24, rp)
			b6(pt, F, x - 0.80, x + 0.80, s * 1.24 - 0.27, s * 1.24 + 0.27, 1.46, 1.53, rp)
	for s: float in [-1.0, 1.0]:
		b6(pt, F, -1.2, 1.1, s * 1.30 - 0.22, s * 1.30 + 0.22, 0.60, 1.45, rp, 0.03)
		for x: float in [-5.2, 0.0, 5.0]:
			B.rod(pt, F, Vector3(x, s * 1.30, 1.3), Vector3(x, s * 2.05, 1.05), 0.10, MT, 6)
			B.rod(pt, F, Vector3(x, s * 2.05, 1.2), Vector3(x, s * 2.05, 0.10), 0.09, MT, 8)
			M.cyl(pt, F, Vector3(x, s * 2.05, 0.06), Z, 0.32, 0.05, 10, MT, NE)
	cab(S, F, 3.3, 5.7, 1.30, 1.30, 3.0, rp)
	var eq := M.part(S, 0)
	b6(eq, F, 0.3, 3.0, -1.25, 1.25, 1.5, 3.2, rp, 0.04)
	for s: float in [-1.0, 1.0]:
		K.vent(eq, F, Vector3(1.0, s * 1.255, 2.4), Vector3(0.45, 0, 0), Vector3(0, 0, 0.45), Vector3(0, s, 0), 8)
		b6(eq, F, 1.8, 2.6, s * 1.25 - 0.02, s * 1.25 + 0.03, 1.6, 3.0, rp)
	M.cyl(eq, F, Vector3(-2.6, 0, 1.75), Z, 1.05, 0.25, 18, MT, NE)
	M.cyl(eq, F, Vector3(-2.6, 0, 2.6), Z, 0.42, 0.65, 14, rp, NE, 0.0, 0.34)
	var A := M.sub(F, Vector3(-2.6, 0, 3.2), turn)
	var an := M.part(S, 0)
	b6(an, A, -0.65, 0.35, -0.75, 0.75, 0.0, 0.85, rp, 0.04)
	for s: float in [-1.0, 1.0]:
		B.rod(an, A, Vector3(-0.45, s * 0.6, 0.3), Vector3(0.10, s * 1.2, 3.1), 0.07, MT, 6)
	var P := M.sub(A, Vector3(0.45, 0, 0.35), 0.0, -0.18)      # panel leans back
	b6(an, P, -0.30, 0.0, -2.3, 2.3, 0.0, 4.4, rp, 0.05)
	b6(an, P, 0.0, 0.05, -2.18, 2.18, 0.12, 4.28, CON2)
	for i in 12:
		for j in 11:
			var y := -2.0 + i * 0.364
			var z := 0.30 + j * 0.38
			M.dpoly(an, P, [Vector3(0.058, y - 0.14, z - 0.13), Vector3(0.058, y + 0.14, z - 0.13), Vector3(0.058, y + 0.14, z + 0.13), Vector3(0.058, y - 0.14, z + 0.13)], col(CON2, 1 if (i + j) % 2 else 2), Vector3(1, 0, 0))
	for i in 5:
		b6(an, P, -0.42, -0.30, -2.2, 2.2, 0.4 + i * 0.85, 0.52 + i * 0.85, MT)
	b6(an, P, -0.34, 0.06, -1.3, 1.3, 4.42, 4.78, rp, 0.03)

## Command cabin on a trailer bed, with steps. open = door angle.
static func cabin(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, cut := 9.0, open := 0.0) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	b6(pt, F, -3.4, 3.4, -1.0, 1.0, 0.62, 0.86, BK)
	for x: float in [-2.2, -1.1, 2.2]:
		for s: float in [-1.0, 1.0]:
			wheel(pt, F, Vector3(x, s * 1.02, 0.48), 0.48, 0.16)
	for x: float in [-3.1, 3.1]:
		for s: float in [-1.0, 1.0]:
			B.rod(pt, F, Vector3(x, s * 1.1, 0.8), Vector3(x, s * 1.1, 0.06), 0.07, MT, 6)
	slab(S, F, -3.3, 3.3, -1.25, 1.25, 1.0, 0.14, MT, 0.0, 0.2)
	var q := func(k: String, u: float, w: float, z0: float, z1: float) -> Dictionary: return {"u": u, "w": w, "z0": z0, "z1": z1, "k": k, "rp": MT, "ang": open, "side": 1.0, "dp": OL, "lit": 1.0 if k == "win" else 0.0}
	wall(S, F, Vector2(-3.25, -1.2), Vector2(3.25, -1.2), 2.3, 0.10, OL, [], {"rb": ROOM, "z": 1.0, "old": 0.3})
	wall(S, F, Vector2(3.25, -1.2), Vector2(3.25, 1.2), 2.3, 0.10, OL, [], {"rb": ROOM, "z": 1.0, "cut": cut, "old": 0.3})
	wall(S, F, Vector2(3.25, 1.2), Vector2(-3.25, 1.2), 2.3, 0.10, OL, [q.call("door", 0.7, 0.95, 0.0, 1.95), q.call("win", 3.6, 0.9, 1.15, 1.70)], {"rb": ROOM, "z": 1.0, "cut": cut, "old": 0.3, "ra": OL})
	wall(S, F, Vector2(-3.25, 1.2), Vector2(-3.25, -1.2), 2.3, 0.10, OL, [], {"rb": ROOM, "z": 1.0, "old": 0.3})
	for i in 3:
		desk(S, M.sub(F, Vector3(-2.2 + i * 1.5, -0.75, 1.0), -PI * 0.5), 1.35, 2)
		chair(S, M.sub(F, Vector3(-2.2 + i * 1.5, 0.05, 1.0), -PI * 0.5), BK)
	rack(S, M.sub(F, Vector3(2.85, -0.75, 1.0), PI * 0.5), 1.8)
	if cut > 2.3:
		var rf := M.part(S, 0)
		b6(rf, F, -3.38, 3.38, -1.33, 1.33, 3.28, 3.42, OL, 0.03)
		b6(rf, F, -2.6, -1.3, -0.6, 0.6, 3.42, 3.80, MT, 0.03)
		M.cyl(rf, F, Vector3(-1.95, 0, 3.81), Z, 0.42, 0.015, 14, BK, NE)
		whip(S, F, Vector3(3.0, -1.0, 3.42), 3.2)
		whip(S, F, Vector3(3.0, 1.0, 3.42), 2.4)
	var st := M.part(S, 0)
	for i in 4:
		b6(st, F, 1.65, 2.60, 1.28 + i * 0.26, 1.55 + i * 0.26, 0.74 - i * 0.24, 0.80 - i * 0.24, MT)
	for x: float in [1.65, 2.60]:
		B.rod(st, F, Vector3(x, 1.3, 0.95), Vector3(x, 2.35, 0.02), 0.03, MT, 5)
		B.rod(st, F, Vector3(x, 1.3, 1.90), Vector3(x, 2.30, 0.95), 0.02, MT, 5)
		B.rod(st, F, Vector3(x, 2.30, 0.0), Vector3(x, 2.30, 0.95), 0.02, MT, 5)

static func mortar(S: Array, T: Dictionary, c: Vector3, yaw := 0.0) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	M.cyl(pt, F, Vector3(0, 0, 0.04), Z, 0.36, 0.04, 12, MT, NE)
	B.rod(pt, F, Vector3(0, 0, 0.08), Vector3(0.62, 0, 1.45), 0.075, OL, 8)
	for s: float in [-1.0, 1.0]:
		B.rod(pt, F, Vector3(0.45, 0, 1.05), Vector3(0.95, s * 0.42, 0.0), 0.025, MT, 5)

## A person at o facing yaw with pose p (victims.gd), root handled here.
static func at(p: Dictionary, o: Vector3, yaw: float) -> Dictionary:
	p["root"] = Transform3D(Basis(Z, yaw), o)
	return p

## Earth bank along points [Vector2, ...]: h high, w wide at the foot, rounded top.
static func berm(S: Array, T: Dictionary, pts: Array, h := 2.2, w := 5.0, rp := SOIL, closed := false) -> void:
	var pr := [[-0.5, 0.0], [-0.33, 0.55], [-0.13, 0.95], [0.10, 1.0], [0.32, 0.58], [0.5, 0.0]]
	var rows: Array = []
	var fine_: Array = []
	for i in pts.size() - 1:
		var n := maxi(1, int((pts[i] as Vector2).distance_to(pts[i + 1]) / 1.6))
		for j in n:
			fine_.append((pts[i] as Vector2).lerp(pts[i + 1], float(j) / n))
	fine_.append(pts[-1])
	for i in fine_.size():
		var a: Vector2 = fine_[maxi(0, i - 1)]
		var b: Vector2 = fine_[mini(fine_.size() - 1, i + 1)]
		var d := (b - a).normalized()
		var nn := Vector2(-d.y, d.x)
		var e := minf(1.0, minf(i, fine_.size() - 1 - i) * 0.34 + 0.12) if not closed else 1.0
		var r: Array = []
		for q: Array in pr:
			var o := float(q[0]) * w * (0.45 + 0.55 * e) + 0.28 * (hs(i, float(q[0]) + 3.0) - 0.5)
			var c: Vector2 = (fine_[i] as Vector2) + nn * o
			r.append(Vector3(c.x, c.y, float(q[1]) * h * e * (0.88 + 0.22 * hs(i * 1.3, float(q[0])))))
		rows.append(r)
	for i in rows.size() - 1:
		var pt := M.part(S, 0)
		for j in pr.size() - 1:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i + 1][j]
			var c: Vector3 = rows[i + 1][j + 1]
			var d: Vector3 = rows[i][j + 1]
			var m := (a + b + c + d) * 0.25
			M.face(pt, T, [a, b, c], m - Z * 3.0, rp, NE)
			M.face(pt, T, [a, c, d], m - Z * 3.0, rp, NE)
			if hs(i, j + 11.0) > 0.45:
				var nr := (c - a).cross(d - b).normalized()
				nr = nr if nr.z > 0 else -nr
				blot(pt, T, m + nr * 0.03, (b - a) * 0.22, (d - a) * 0.2, nr, col(rp, 1 if hs(j, i) > 0.5 else 4, 0.30), 7)

static func fence(S: Array, T: Dictionary, a: Vector2, b: Vector2, h := 2.3) -> void:
	var L := a.distance_to(b)
	var F := fr(T, Vector3(a.x, a.y, 0), (b - a).angle())
	var n := maxi(1, int(round(L / 3.0)))
	for i in n + 1:
		var x := L * i / n
		var pt := M.part(S, 0)
		B.rod(pt, F, Vector3(x, 0, 0), Vector3(x, 0, h), 0.035, MT, 5)
		B.rod(pt, F, Vector3(x, 0, h), Vector3(x, 0.28, h + 0.32), 0.022, MT, 4)
		if i == n:
			break
		var x1 := L * (i + 1) / n
		var c := Color(0.62, 0.65, 0.66, 0.34)
		var m := 9
		for j in m:
			var u := (x1 - x) * j / m
			M.dline(pt, F, Vector3(x + u, 0, 0.05), Vector3(minf(x1, x + u + h * 0.8), 0, minf(h, (x1 - x - u) / 0.8)), c)
			M.dline(pt, F, Vector3(x1 - u, 0, 0.05), Vector3(maxf(x, x1 - u - h * 0.8), 0, minf(h, (x1 - x - u) / 0.8)), c)
		for z: float in [0.05, h]:
			M.dline(pt, F, Vector3(x, 0, z), Vector3(x1, 0, z), col(MT, 1))
		for k in 3:
			M.dline(pt, F, Vector3(x, 0.09 * (k + 1), h + 0.105 * (k + 1)), Vector3(x1, 0.09 * (k + 1), h + 0.105 * (k + 1)), Color8(54, 55, 55))

## Spare missile tubes on a two-axle trailer.
static func spares(S: Array, T: Dictionary, c: Vector3, yaw := 0.0, n := 3) -> void:
	var F := fr(T, c, yaw)
	var pt := M.part(S, 0)
	b6(pt, F, -4.0, 4.0, -1.1, 1.1, 0.95, 1.12, BK)
	for x: float in [-2.9, -1.8, 2.6]:
		for s: float in [-1.0, 1.0]:
			wheel(pt, F, Vector3(x, s * 1.02, 0.5), 0.5, 0.16)
	B.rod(pt, F, Vector3(4.0, 0, 1.0), Vector3(5.4, 0, 0.6), 0.06, MT, 6)
	for i in n:
		var y := (i - (n - 1) * 0.5) * 0.72
		M.cyl(pt, F, Vector3(0, y, 1.50), Vector3(1, 0, 0), 0.31, 3.7, 14, OL, NE)
		for x: float in [-3.3, -1.1, 1.1, 3.3]:
			M.cyl(pt, F, Vector3(x, y, 1.50), Vector3(1, 0, 0), 0.34, 0.06, 14, OL, NE)
		M.cyl(pt, F, Vector3(3.75, y, 1.50), Vector3(1, 0, 0), 0.27, 0.05, 14, CON, NE)

## Burnt-out tank.
static func wreck(S: Array, T: Dictionary, c: Vector3, yaw := 0.0) -> void:
	var F := fr(T, c, yaw)
	var rp := B.ramp([[22, 19, 17], [38, 32, 28], [56, 46, 40], [74, 61, 52], [92, 76, 65], [120, 102, 88]])
	var pt := M.part(S, 0)
	ext(pt, F, [Vector2(-3.4, 0.7), Vector2(-3.2, 1.45), Vector2(2.2, 1.5), Vector2(3.5, 1.0), Vector2(3.0, 0.5), Vector2(-3.0, 0.45)], -1.15, 1.15, rp)
	for s: float in [-1.0, 1.0]:
		ext(pt, F, [Vector2(-3.5, 0.6), Vector2(-3.0, 0.02), Vector2(2.7, 0.02), Vector2(3.4, 0.6), Vector2(3.0, 1.05), Vector2(-3.2, 1.05)], s * 1.45 - 0.30, s * 1.45 + 0.30, BK)
		for i in 5:
			wheel(pt, F, Vector3(-2.3 + i * 1.12, s * 1.60, 0.42), 0.36, 0.17, RU)
	var G := M.sub(F, Vector3(-0.3, 0.3, 1.5), 0.6, -0.06, 0.07)
	ext(pt, G, [Vector2(-1.5, 0), Vector2(1.4, 0), Vector2(1.7, 0.35), Vector2(1.0, 0.75), Vector2(-1.3, 0.75), Vector2(-1.8, 0.4)], -1.0, 1.0, rp)
	B.rod(pt, G, Vector3(1.4, 0, 0.38), Vector3(4.6, 0, 0.10), 0.09, rp, 8)
	B.disc(pt, G, Vector3(-0.4, 0.4, 0.756), Z, 0.32, Color8(12, 11, 10), 10)

static func bladder(S: Array, T: Dictionary, c: Vector3, hx := 3.0, hy := 2.0) -> void:      # fuel bag in a low bank
	bagline(S, T, [Vector2(c.x - hx - 0.7, c.y - hy - 0.7), Vector2(c.x + hx + 0.7, c.y - hy - 0.7), Vector2(c.x + hx + 0.7, c.y + hy + 0.7), Vector2(c.x - hx - 0.7, c.y + hy + 0.7), Vector2(c.x - hx - 0.7, c.y - hy - 0.7)], 2, c.x)
	b6(M.part(S, 0), T, c.x - hx, c.x + hx, c.y - hy, c.y + hy, 0.0, 0.75, OL2, 0.35)
	B.rod(M.part(S, 0), T, c + Vector3(hx, 0, 0.3), c + Vector3(hx + 1.6, 0.4, 0.1), 0.06, BK, 6)
