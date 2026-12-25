extends RefCounted
## Desert crawler study, built from the owner's picture (futuristic-military-vehicle-desert-landscape 23221).
## Metres: x forward, y right, z up. Uses the game's own mesh kit read-only.
## Keys: hk (2+ = fine detail), tyaw / elev (turret, rad), steer.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const CREAM := Color8(62, 65, 70)
const TAN := Color8(47, 49, 53)
const OCHRE := Color8(98, 105, 114)
const POD := Color8(64, 67, 72)
const PODD := Color8(92, 98, 106)
const TYRE := Color8(46, 49, 54)
const DARK := Color8(38, 40, 43)
const BLK := Color8(17, 18, 20)
const BROWN := Color8(62, 67, 74)
const COPPER := Color8(116, 123, 132)
const GOLD := Color8(104, 111, 120)
const STEEL := Color8(150, 157, 166)
const WHITE := Color8(172, 180, 190)
const YEL := Color8(142, 150, 160)
const RED := Color8(226, 66, 38)
const GLASS := Color8(40, 50, 60)
const CHIP := Color8(122, 129, 138)
const WR := 1.15          # wheel radius
const WY := 2.5           # wheel centre line
const FX := 2.35          # front axle
const RX := -3.55         # rear axle

static var rng := RandomNumberGenerator.new()
static var lamp := 1.0      # headlights 0..1
static var redl := 1.0      # red marker lamps 0..1
const BC := Vector3(-0.5, 0.0, 1.6)   # the sprung body turns about this point

static func rl() -> Color:
	return Color8(70, 20, 16).lerp(RED, redl)

static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(M.sub(T, BC + Vector3(0, 0, f(a, "heave")), 0.0, f(a, "pitch"), f(a, "roll")), -BC)

## Vehicle-frame point expressed in the sprung body's frame, so arms stay joined to the wheels.
static func bi(a: Dictionary, p: Vector3) -> Vector3:
	var q := p - BC - Vector3(0, 0, f(a, "heave"))
	var c := cos(-f(a, "pitch"))
	var n := sin(-f(a, "pitch"))
	q = Vector3(q.x * c - q.z * n, q.y, q.x * n + q.z * c)
	c = cos(-f(a, "roll"))
	n = sin(-f(a, "roll"))
	return Vector3(q.x, q.y * c - q.z * n, q.y * n + q.z * c) + BC


# ---------------------------------------------------------------- hull sections: x, then 4 (y, z): belly edge, chine, shoulder, roof edge
const ST := [
	[-4.65, [1.05, 2.45, 1.30, 2.72, 1.38, 3.10, 1.15, 3.28]],
	[-4.25, [1.15, 2.10, 1.60, 2.50, 1.68, 3.30, 1.36, 3.50]],
	[-3.15, [1.15, 2.00, 1.70, 2.42, 1.80, 3.42, 1.45, 3.64]],
	[-1.46, [1.20, 2.05, 1.78, 2.45, 1.88, 3.50, 1.50, 3.78]],
	[-1.45, [1.25, 2.40, 1.92, 2.68, 2.00, 3.42, 1.52, 3.80]],
	[0.60, [1.30, 2.42, 1.95, 2.66, 2.02, 3.30, 1.52, 3.68]],
	[2.40, [1.30, 2.36, 1.86, 2.56, 1.92, 3.12, 1.40, 3.36]],
	[3.45, [1.28, 2.24, 1.70, 2.40, 1.76, 2.96, 1.26, 3.10]],
]

static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))

static func nrm(p: Array) -> Vector3:
	return ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()

static func sv(x: float, j: int) -> Vector2:
	for i in ST.size() - 1:
		if x <= float(ST[i + 1][0]) or i == ST.size() - 2:
			var t := clampf((x - float(ST[i][0])) / (float(ST[i + 1][0]) - float(ST[i][0])), 0.0, 1.0)
			var p: Array = ST[i][1]
			var q: Array = ST[i + 1][1]
			return Vector2(lerpf(p[j * 2], q[j * 2], t), lerpf(p[j * 2 + 1], q[j * 2 + 1], t))
	return Vector2.ZERO

static func hn(s: float, x: float, j: int) -> Vector3:
	var a := sv(x - 0.02, j)
	var b := sv(x + 0.02, j)
	var c := sv(x, j + 1)
	var m := sv(x, j)
	var n := Vector3(0.04, b.x - a.x, b.y - a.y).cross(Vector3(0, c.x - m.x, c.y - m.y)).normalized()
	if n.y < 0.0:
		n = -n
	return Vector3(n.x, n.y * s, n.z)

## Point on hull side strip j (0 lower bevel, 1 flank, 2 upper bevel) at x, u 0..1 up the strip, e metres proud.
static func hp(s: float, x: float, j: int, u: float, e := 0.0) -> Vector3:
	var p := sv(x, j).lerp(sv(x, j + 1), u)
	return Vector3(x, p.x * s, p.y) + hn(s, x, j) * e

static func roof(x: float, y: float, e := 0.0) -> Vector3:
	return Vector3(x, y, sv(x, 3).y + e)

# ---------------------------------------------------------------- helpers
static func disc(pt, T, c: Vector3, n: Vector3, r: float, col: Color, k := 12, r2 := -1.0) -> void:
	var u := n.cross(Vector3(0, 0, 1))
	if u.length() < 0.05:
		u = Vector3(0, 1, 0)
	u = u.normalized()
	var v := n.cross(u).normalized()
	var p: Array = []
	for i in k:
		var t := TAU * i / k
		p.append(c + u * cos(t) * r + v * sin(t) * (r if r2 < 0.0 else r2))
	M.dpoly(pt, T, p, col, n)

static func bolt(pt, T, c: Vector3, n: Vector3, r := 0.022) -> void:
	disc(pt, T, c + n * 0.007, n, r, Color8(14, 15, 17), 8)
	disc(pt, T, c + n * 0.013 + Vector3(0, 0, r * 0.25), n, r * 0.55, CHIP, 6)

static func wear(pt, T, a: Vector3, b: Vector3, n: Vector3, d: Vector3, w := 0.03, den := 0.6, col := CHIP) -> void:
	var ln := a.distance_to(b)
	var x := 0.0
	d = d.normalized()
	while x < ln:
		var l := rng.randf_range(0.03, 0.2)
		if rng.randf() < den:
			var p := a.lerp(b, x / ln)
			var q := a.lerp(b, minf(1.0, (x + l) / ln))
			var m := p.lerp(q, rng.randf_range(0.25, 0.75))
			M.dpoly(pt, T, [p + n * 0.009, q + n * 0.009, m + d * w * rng.randf_range(0.35, 1.0) + n * 0.009], col.darkened(rng.randf_range(0.0, 0.2)), n)
		x += l + rng.randf_range(0.0, 0.08)

static func pline(pt, T, ps: Array, n: Vector3, col: Color, e := 0.008) -> void:
	for i in ps.size() - 1:
		M.dline(pt, T, ps[i] + n * e, ps[i + 1] + n * e, col, n)

static func pipe(pt, T, ps: Array, r: float, col: Color, n := 6) -> void:
	for i in ps.size() - 1:
		L.rod(pt, T, ps[i], ps[i + 1], r, L.rp(col), n)

## Smooth hose through control points (Catmull-Rom).
static func hose(pt, T, ps: Array, r: float, col: Color, seg := 6) -> void:
	var out: Array = []
	for i in ps.size() - 1:
		var p0: Vector3 = ps[maxi(0, i - 1)]
		var p3: Vector3 = ps[mini(ps.size() - 1, i + 2)]
		for k in seg:
			out.append((ps[i] as Vector3).cubic_interpolate(ps[i + 1], p0, p3, float(k) / seg))
	out.append(ps[-1])
	pipe(pt, T, out, r, col, 6)

## Flat plate: polygon pts, th thick behind the face, worn rim, corner bolts. up picks the outer side.
static func plate(S, T, pts: Array, th: float, col: Color, hd: bool, up: Vector3, bolts := true, den := 0.5, dt := 0) -> Dictionary:
	var pt := M.part(S, 1)
	var n := nrm(pts)
	if n.dot(up) < 0.0:
		n = -n
	M.prism(pt, T, pts, -n * th, L.rp(col), {"dt": dt})
	if hd:
		var c := Vector3.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		for i in pts.size():
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[(i + 1) % pts.size()]
			wear(pt, T, a, b, n, c - (a + b) * 0.5, 0.035, den)
			if bolts:
				bolt(pt, T, a.lerp(c, 0.16), n, 0.016)
	return pt

## Armour plate lying on hull strip j between x0..x1, u0..u1, with cut corners.
static func hplate(S, T, s: float, x0: float, x1: float, j: int, u0: float, u1: float, th: float, col: Color, hd: bool, cut := 0.0, den := 0.45) -> Dictionary:
	var du := cut * 1.4
	var pts: Array
	if cut > 0.0:
		pts = [hp(s, x0 + cut, j, u0, th), hp(s, x1 - cut, j, u0, th), hp(s, x1, j, u0 + du, th), hp(s, x1, j, u1, th), hp(s, x0, j, u1, th), hp(s, x0, j, u0 + du, th)]
	else:
		pts = [hp(s, x0, j, u0, th), hp(s, x1, j, u0, th), hp(s, x1, j, u1, th), hp(s, x0, j, u1, th)]
	return plate(S, T, pts, th, col, hd, hn(s, (x0 + x1) * 0.5, j), true, den, 1 if j == 1 else 0)

## Quad decal on hull strip j.
static func hq(pt, T, s: float, x0: float, x1: float, j: int, u0: float, u1: float, col: Color, e := 0.012, sk := 0.0) -> void:
	M.dpoly(pt, T, [hp(s, x0, j, u0, e), hp(s, x1, j, u0, e), hp(s, x1 + sk, j, u1, e), hp(s, x0 + sk, j, u1, e)], col, hn(s, (x0 + x1) * 0.5, j))

## Rows of small stencil marks (unreadable at any size, like the picture).
static func stencil(pt, T, s: float, x0: float, x1: float, j: int, u: float, h: float, rows: int, col: Color, e := 0.012) -> void:
	for r in rows:
		var x := x0
		while x < x1:
			var w := rng.randf_range(0.025, 0.075)
			if rng.randf() < 0.85:
				hq(pt, T, s, x, minf(x + w, x1), j, u - r * h * 1.6, u - r * h * 1.6 + h, col, e)
			x += w + 0.022

## Ball or part of a ball: latitude lo..hi (rad).
static func ball(pt, T, c: Vector3, r: Vector3, col: Color, n := 12, lo := -PI / 2, hi := PI / 2, m := 6) -> void:
	for i in m:
		var a0 := lerpf(lo, hi, float(i) / m)
		var a1 := lerpf(lo, hi, float(i + 1) / m)
		for k in n:
			var t0 := TAU * k / n
			var t1 := TAU * (k + 1) / n
			var q: Array = []
			for v in [[a0, t0], [a0, t1], [a1, t1], [a1, t0]]:
				q.append(c + Vector3(cos(v[0]) * cos(v[1]) * r.x, cos(v[0]) * sin(v[1]) * r.y, sin(v[0]) * r.z))
			M.face(pt, T, q, c, L.rp(col), {"edge": false})

static func lathe(pt, T, prof: Array, s: float, rc: float, yc: float, n: int, col: Color) -> void:
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var tm := (t0 + t1) * 0.5
		var c0 := Vector3(cos(t0), 0, sin(t0))
		var c1 := Vector3(cos(t1), 0, sin(t1))
		var ref := Vector3(cos(tm) * rc, s * yc, sin(tm) * rc)
		for j in prof.size() - 1:
			var p: Vector2 = prof[j]
			var q: Vector2 = prof[j + 1]
			var a := Vector3(0, s * p.y, 0)
			var b := Vector3(0, s * q.y, 0)
			M.face(pt, T, [c0 * p.x + a, c1 * p.x + a, c1 * q.x + b, c0 * q.x + b], ref, L.rp(col), {"edge": false})

static func pol(deg: float, r: float, y: float) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)) * r, y, sin(deg_to_rad(deg)) * r)

## Faceted band round the wheel through angles degs, between radii r0 and r1, y0..y1. lin = lining colour.
static func arc(pt, T, degs: Array, r0: float, r1: float, y0: float, y1: float, col: Color, lin: Color, edge := true) -> void:
	for i in degs.size() - 1:
		var a: float = degs[i]
		var b: float = degs[i + 1]
		var c := pol((a + b) * 0.5, (r0 + r1) * 0.5, (y0 + y1) * 0.5)
		var o := {"edge": edge}
		M.face(pt, T, [pol(a, r1, y0), pol(b, r1, y0), pol(b, r1, y1), pol(a, r1, y1)], c, L.rp(col), o)
		M.face(pt, T, [pol(a, r0, y0), pol(b, r0, y0), pol(b, r0, y1), pol(a, r0, y1)], c, L.rp(lin), {"edge": edge, "dt": 1})
		for y: float in [y0, y1]:
			M.face(pt, T, [pol(a, r0, y), pol(b, r0, y), pol(b, r1, y), pol(a, r1, y)], c, L.rp(col), {"edge": false})
		if i == 0:
			M.face(pt, T, [pol(a, r0, y0), pol(a, r1, y0), pol(a, r1, y1), pol(a, r0, y1)], c, L.rp(lin), {"edge": edge, "dt": 1})
		if i == degs.size() - 2:
			M.face(pt, T, [pol(b, r0, y0), pol(b, r1, y0), pol(b, r1, y1), pol(b, r0, y1)], c, L.rp(col), o)

static func spring(S, T, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var pt := M.part(S, 0)
	var d := (b - a).normalized()
	L.rod(pt, T, a, b, r * 0.5, L.rp(DARK), 8)
	for i in 8:
		var c := a.lerp(b, 0.12 + 0.105 * i)
		L.rod(pt, T, c - d * 0.03, c + d * 0.03, r, L.rp(col if i % 2 == 0 else col.lightened(0.12)), 12)

# ---------------------------------------------------------------- wheel pod
const SHELL := [Vector2(0.34, 1.53), Vector2(-0.58, 1.50), Vector2(-1.24, 1.00), Vector2(-1.50, 0.22), Vector2(-1.16, -0.42), Vector2(-0.98, -0.72),
	Vector2(-0.68, -1.04), Vector2(0.0, -1.08), Vector2(0.14, -0.80), Vector2(0.52, -0.92), Vector2(0.80, -0.62), Vector2(0.84, 0.18), Vector2(0.66, 0.70), Vector2(0.42, 0.94)]

static func _ray(t: float) -> float:
	var d := Vector2(cos(t), sin(t))
	for i in SHELL.size():
		var a: Vector2 = SHELL[i]
		var e: Vector2 = SHELL[(i + 1) % SHELL.size()] - a
		var den := d.cross(e)
		if absf(den) < 0.00001:
			continue
		var r := a.cross(e) / den
		var u := a.cross(d) / den
		if r > 0.0 and u >= -0.0001 and u <= 1.0001:
			return r
	return 1.0

static func pod(S, T, c: Vector3, st: float, hd: bool, front: bool, spin := 0.0, lean := 0.0) -> void:
	var s := signf(c.y)
	var Tw := M.sub(T, c, st, 0.0, -s * lean)
	var ny := Vector3(0, s, 0)
	var spd := rad_to_deg(spin)
	# tyre
	var ty := M.part(S, 0)
	var hf := [Vector2(0.55, 0.40), Vector2(0.72, 0.49), Vector2(0.92, 0.51), Vector2(1.02, 0.44), Vector2(1.06, 0.26), Vector2(1.075, 0.0)]
	var prof := hf.duplicate()
	for i in range(hf.size() - 2, -1, -1):
		prof.append(Vector2(hf[i].x, -hf[i].y))
	lathe(ty, Tw, prof, s, 0.8, 0.0, 44 if hd else 24, TYRE.darkened(0.48))
	# overlapping tread slabs: three across, staggered, each lifted at its trailing edge
	var tr := M.part(S, 0)
	var nl := 22
	for i in nl:
		for b in 3:
			var y0: float = [-0.50, -0.17, 0.18][b]
			var y1: float = [-0.19, 0.16, 0.50][b]
			var a0: float = 360.0 * (i + [0.0, 0.5, 0.0][b]) / nl + spd
			var a1: float = a0 + 360.0 / nl * 0.97
			var ro := 1.15
			var ri := 1.134
			var oy0 := ro - (0.07 if b == 0 else 0.0)
			var oy1 := ro - (0.07 if b == 2 else 0.0)
			var sk := 4.0 * (b - 1)
			var top := [pol(a0, oy0, y0), pol(a0 + sk, oy1, y1), pol(a1 + sk, oy1 - (ro - ri), y1), pol(a1, oy0 - (ro - ri), y0)]
			var mid: float = (a0 + a1) * 0.5
			var g := TYRE.lightened(0.08 + 0.025 * ((i * 7 + b * 3) % 4)) if hd else TYRE.lightened(0.15)
			M.prism(tr, Tw, top, -pol(mid, 0.1, 0.0), L.rp(g))
			if hd:
				var n := pol(mid, 1.0, 0.0)
				M.dline(tr, Tw, pol(a0 + 7, 1.143, lerpf(y0, y1, 0.2)) + n * 0.004, pol(a0 + 7, 1.143, lerpf(y0, y1, 0.75)) + n * 0.004, TYRE.darkened(0.45), n)
				if (i * 5 + b) % 3 == 0:   # dust rubbed into the slabs
					M.dpoly(tr, Tw, [pol(a0 + 3, 1.15, lerpf(y0, y1, 0.15)) + n * 0.004, pol(a0 + 3, 1.15, lerpf(y0, y1, 0.7)) + n * 0.004, pol(a0 + 8, 1.142, lerpf(y0, y1, 0.5)) + n * 0.004], Color(0.42, 0.44, 0.47, 0.30), n)
	# hood over the back and top; open to the front with an ochre lining
	var ho := M.part(S, 1)
	var hc := POD.lightened(0.10)
	var ya := minf(-s * 0.60, s * 0.70)
	var yb := maxf(-s * 0.60, s * 0.70)
	arc(ho, Tw, [70, 92, 124, 157, 190], 1.33, 1.56, ya, yb, hc, OCHRE.darkened(0.05))
	if hd:
		for d in [[81.0, 0.62], [108.0, 0.5], [140.5, 0.62], [173.5, 0.5]]:   # vents, bolts and worn rims on the hood
			var n := pol(d[0], 1.0, 0.0)
			var h := 1.56 * cos(deg_to_rad(16.3 if d[0] > 90.0 else 11.0))
			for e: float in [-0.32, 0.30]:
				var o := pol(d[0], h, s * e)
				var tan_ := pol(d[0] + 90.0, 1.0, 0.0)
				M.dpoly(ho, Tw, [o + tan_ * 0.06 + ny * 0.14 + n * 0.012, o - tan_ * 0.05 + ny * 0.14 + n * 0.012, o - tan_ * 0.05 - ny * 0.14 + n * 0.012, o + tan_ * 0.06 - ny * 0.14 + n * 0.012], BLK, n)
				M.dline(ho, Tw, o - tan_ * 0.07 + ny * 0.15 + n * 0.014, o - tan_ * 0.07 - ny * 0.15 + n * 0.014, WHITE, n)
				for k: float in [-0.21, 0.21]:
					bolt(ho, Tw, o + ny * k + tan_ * 0.12, n, 0.018)
		for g: float in [70.0, 92.0, 124.0, 157.0]:
			var n := pol(g + 14.0, 1.0, 0.0)
			wear(ho, Tw, pol(g, 1.56, -s * 0.58), pol(g, 1.56, s * 0.68), n, pol(g + 90.0, 1.0, 0.0), 0.05, 0.7, WHITE)
	# outer shell with a real opening round the hub
	var sh := M.part(S, 1)
	var an: Array = []
	for i in 40:
		an.append(TAU * i / 40.0)
	for v: Vector2 in SHELL:
		an.append(fposmod(v.angle(), TAU))
	an.sort()
	var yo := 0.78
	var hole := 0.56
	for i in an.size():
		var t0: float = an[i]
		var t1: float = an[(i + 1) % an.size()] + (TAU if i == an.size() - 1 else 0.0)
		if t1 - t0 < 0.0005:
			continue
		var d0 := Vector3(cos(t0), 0, sin(t0))
		var d1 := Vector3(cos(t1), 0, sin(t1))
		var r0 := _ray(t0 + 0.00001)
		var r1 := _ray(t1 - 0.00001)
		var ref := (d0 + d1) * 0.4 + ny * 0.7
		M.face(sh, Tw, [d0 * hole + ny * yo, d1 * hole + ny * yo, d1 * r1 + ny * yo, d0 * r0 + ny * yo], ref, L.rp(POD), {"edge": false})
		M.face(sh, Tw, [d0 * r0 + ny * yo, d1 * r1 + ny * yo, d1 * r1 + ny * 0.62, d0 * r0 + ny * 0.62], ref, L.rp(POD), {"edge": false})
		# tunnel wall, seen from inside
		M.face(sh, Tw, [d0 * hole + ny * yo, d1 * hole + ny * yo, d1 * hole + ny * 0.34, d0 * hole + ny * 0.34], (d0 + d1) * 0.8 + ny * 0.55, L.rp(COPPER.darkened(0.15)), {"edge": false})
		if hd:
			M.dline(sh, Tw, d0 * (r0 - 0.012) + ny * (yo + 0.006), d1 * (r1 - 0.012) + ny * (yo + 0.006), WHITE if (sin((t0 + t1) * 0.5) > 0.1) else POD.darkened(0.3), ny)
	var rg := M.part(S, 1)
	lathe(rg, Tw, [Vector2(0.67, 0.77), Vector2(0.655, 0.85), Vector2(0.60, 0.88)], s, 0.62, 0.78, 44, TAN)
	lathe(rg, Tw, [Vector2(0.60, 0.88), Vector2(0.555, 0.84), Vector2(0.545, 0.70)], s, 0.70, 0.74, 44, STEEL)
	# hub inside the opening
	L.cylr(rg, Tw, 0, 0, s * 0.30, s * 0.36, 0.55, L.rp(BROWN.darkened(0.35)), 32, {"edge": false})
	ball(rg, Tw, Vector3(-0.05, s * 0.36, -0.02), Vector3(0.34, 0.20, 0.34), PODD.darkened(0.15), 18)
	for i in 5:
		var t := TAU * i / 5.0 + 0.5 + spin
		var p := Vector3(cos(t) * 0.36, s * 0.36, sin(t) * 0.36)
		L.rod(rg, Tw, p, p + ny * 0.13, 0.07, L.rp(DARK), 10)
		L.rod(rg, Tw, p + ny * 0.10, p + ny * 0.16, 0.035, L.rp(STEEL), 8)
		L.beam(rg, Tw, Vector3(0, s * 0.42, 0), Vector3(cos(t) * 0.52, s * 0.42, sin(t) * 0.52), 0.06, 0.06, L.rp(COPPER.darkened(0.3)))
	L.cylr(rg, Tw, -0.05, -0.02, s * 0.54, s * 0.60, 0.09, L.rp(DARK), 14, {"edge": false})
	if hd:
		for i in 8:   # clips on the ring
			var t := TAU * i / 8.0 + 0.2
			var p := Vector3(cos(t) * 0.615, s * 0.88, sin(t) * 0.615)
			L.rod(rg, Tw, p * Vector3(0.93, 1, 0.93), p * Vector3(1.06, 1, 1.06), 0.026, L.rp(WHITE if i % 2 == 0 else DARK), 6)
		# shell furniture: twin slots, oval ports, joints, stencils, rubbed patches, bolts
		var y := s * yo
		for x: float in [-0.42, -0.27]:
			M.dpoly(sh, Tw, [Vector3(x, y + s * 0.01, 0.98), Vector3(x + 0.08, y + s * 0.01, 0.98), Vector3(x + 0.08, y + s * 0.01, 1.28), Vector3(x, y + s * 0.01, 1.28)], BLK, ny)
			M.dline(sh, Tw, Vector3(x + 0.09, y + s * 0.012, 0.97), Vector3(x + 0.09, y + s * 0.012, 1.28), WHITE, ny)
		disc(sh, Tw, Vector3(-1.16, y + s * 0.01, 0.20), ny, 0.045, BLK, 12, 0.10)
		disc(sh, Tw, Vector3(0.62, y + s * 0.01, -0.62), ny, 0.05, BLK, 12, 0.13)
		disc(sh, Tw, Vector3(-0.10, y + s * 0.01, -0.88), ny, 0.04, BLK, 10, 0.08)
		pline(sh, Tw, [Vector3(-1.02, y, 0.80), Vector3(-0.60, y, 0.74), Vector3(0.0, y, 0.80), Vector3(0.62, y, 0.70)], ny, POD.darkened(0.42))
		pline(sh, Tw, [Vector3(-1.10, y, -0.40), Vector3(-0.68, y, -0.30)], ny, POD.darkened(0.42))
		pline(sh, Tw, [Vector3(0.14, y, -0.80), Vector3(0.12, y, -0.68)], ny, POD.darkened(0.42))
		pline(sh, Tw, [Vector3(-0.52, y, 1.46), Vector3(-0.60, y, 0.74)], ny, POD.darkened(0.42))
		for r in 4:
			M.dline(sh, Tw, Vector3(-1.0, y + s * 0.01, 0.62 - r * 0.045), Vector3(-1.0 + rng.randf_range(0.10, 0.24), y + s * 0.01, 0.62 - r * 0.045), DARK, ny)
		for v: Vector2 in [Vector2(0.18, 1.36), Vector2(-0.48, 1.36), Vector2(-1.08, 0.92), Vector2(-1.32, 0.24), Vector2(-1.06, -0.42), Vector2(-0.62, -0.94), Vector2(0.74, -0.52), Vector2(0.74, 0.16), Vector2(0.56, 0.68)]:
			bolt(sh, Tw, Vector3(v.x, y, v.y), ny, 0.022)
		for i in 26:
			var t := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(0.72, _ray(t) - 0.06)
			if r < 0.72:
				continue
			var o := Vector3(cos(t) * r, y + s * 0.008, sin(t) * r)
			var p: Array = []
			var m := rng.randf_range(0.03, 0.13)
			for k in 7:
				p.append(o + Vector3(cos(TAU * k / 7.0) * m * rng.randf_range(0.5, 1.2), 0, sin(TAU * k / 7.0) * m * rng.randf_range(0.4, 0.8)))
			var pc: Color = [Color(0.50, 0.53, 0.57), Color(0.12, 0.12, 0.13), Color(0.36, 0.39, 0.43)][i % 3]
			M.dpoly(sh, Tw, p, Color(pc.r, pc.g, pc.b, 0.26), ny)
	# drive and brake unit on the front of the tyre
	var Tu := M.sub(Tw, Vector3.ZERO, 0.0, deg_to_rad(20.0))
	var un := M.part(S, 1)
	var X := Vector3(1, 0, 0)
	L.bx(un, Tu, 1.02, 1.46, -0.34, 0.34, -0.22, 0.30, L.rp(DARK.lightened(0.08)), Vector3(0.14, 0, 0.07))
	L.bx(un, Tu, 1.02, 1.36, -0.46, -0.34, -0.20, 0.20, L.rp(PODD), Vector3(0.12, 0, 0.0))
	L.bx(un, Tu, 1.02, 1.36, 0.34, 0.46, -0.20, 0.20, L.rp(PODD), Vector3(0.12, 0, 0.0))
	ball(un, Tu, Vector3(1.34, s * 0.02, 0.30), Vector3(0.055, 0.055, 0.075), rl(), 10)
	L.cylz(un, Tu, 1.34, s * 0.02, 0.24, 0.29, 0.07, L.rp(COPPER.darkened(0.2)), 10, {"edge": false})
	if hd:
		var fc := func(y: float, z: float, e: float) -> Vector3: return Vector3(1.46 - 0.14 * (z + 0.22) / 0.52 + e, y, z)
		M.dpoly(un, Tu, [fc.call(-0.17, 0.05, 0.012), fc.call(0.17, 0.05, 0.012), fc.call(0.17, 0.17, 0.012), fc.call(-0.17, 0.17, 0.012)], STEEL.darkened(0.2), X)
		for r in 4:
			M.dline(un, Tu, fc.call(-0.17, -0.02 - r * 0.045, 0.01), fc.call(0.17, -0.02 - r * 0.045, 0.01), Color8(112, 116, 122), X)
		for r in 7:
			M.dline(un, Tu, fc.call(s * 0.23, 0.20 - r * 0.055, 0.01), fc.call(s * 0.28, 0.20 - r * 0.055, 0.01), WHITE, X)
		wear(un, Tu, fc.call(-0.27, 0.29, 0.0), fc.call(0.27, 0.29, 0.0), X, Vector3(0, 0, -1), 0.03, 0.7, STEEL)
	# bright bar looping from the shell round to the unit
	var br := M.part(S, 1)
	pipe(br, Tw, [Vector3(0.78, s * 0.80, 0.08), Vector3(1.20, s * 0.80, -0.02), Vector3(1.42, s * 0.60, -0.02), Vector3(1.45, s * 0.48, 0.10), Vector3(1.36, s * 0.46, 0.55)], 0.032, STEEL, 8)
	pipe(br, Tw, [Vector3(0.78, s * 0.76, 0.00), Vector3(1.18, s * 0.76, -0.10), Vector3(1.38, s * 0.58, -0.10)], 0.045, BLK, 8)
	# gold clamp band, then the front guard: fluted cheeks with copper internals between them
	var gd := M.part(S, 1)
	arc(gd, Tw, [-10, -5.5], 1.16, 1.385, -0.60, 0.66, GOLD if s < 0.0 else DARK, DARK)
	pipe(gd, Tw, [pol(-10.5, 1.39, -0.60), pol(-10.5, 1.39, 0.64)], 0.014, STEEL, 5)
	var gs := [-11, -32, -56]
	arc(gd, Tw, gs, 1.18, 1.36, minf(s * 0.20, s * 0.66), maxf(s * 0.20, s * 0.66), POD, BROWN)
	arc(gd, Tw, gs, 1.18, 1.36, minf(-s * 0.60, -s * 0.24), maxf(-s * 0.60, -s * 0.24), POD.darkened(0.08), BROWN)
	arc(gd, Tw, [-10, -34, -60], 1.16, 1.20, -0.26, 0.26, BLK, BLK)
	for i in 5:
		for e: float in [-0.09, 0.09]:
			var p := pol(-15.0 - i * 7.0, 1.24, e)
			L.bx(gd, Tw, p.x - 0.03, p.x + 0.04, p.y - 0.065, p.y + 0.065, p.z - 0.04, p.z + 0.04, L.rp(COPPER.darkened(0.1) if i < 2 else BROWN.darkened(0.25)))
	for e: float in [-0.19, 0.17]:
		pipe(gd, Tw, [pol(-11, 1.30, e), pol(-32, 1.31, e), pol(-56, 1.30, e)], 0.022, COPPER, 6)
	pipe(gd, Tw, [pol(-44, 1.34, -0.30), pol(-47, 1.44, -0.16), pol(-47, 1.46, 0.12), pol(-44, 1.36, 0.28)], 0.055, BROWN.lightened(0.05), 8)
	if hd:
		for e: float in [0.27, 0.33, 0.39, 0.45, 0.51, 0.57]:   # flutes
			for sd: float in [s, -s]:
				if sd == -s and e > 0.55:
					continue
				for k in 2:
					var g0: float = gs[k]
					var g1: float = gs[k + 1]
					var n := pol((g0 + g1) * 0.5, 1.0, 0.0)
					M.dline(gd, Tw, pol(g0, 1.36, sd * e) + n * 0.006, pol(g1, 1.36, sd * e) + n * 0.006, POD.darkened(0.4) if int(e * 100) % 4 else WHITE, n)
		var n2 := pol(-44.0, 1.0, 0.0)   # yellow-framed foot opening
		var q := [pol(-37, 1.335, s * 0.56), pol(-37, 1.335, s * 0.28), pol(-46, 1.33, s * 0.24), pol(-52, 1.34, s * 0.44)]
		for i in 4:
			q[i] += n2 * 0.014
		M.dpoly(gd, Tw, q, BLK, n2)
		pline(gd, Tw, q + [q[0]], n2, YEL, 0.006)
	# inner face: tan hub plate with a round opening, brake rings
	var ih := M.part(S, 0)
	var iy := -s * 0.52
	lathe(ih, Tw, [Vector2(0.80, -0.50), Vector2(0.76, -0.545), Vector2(0.72, -0.50)], s, 0.76, -0.45, 36, DARK.lightened(0.1))
	L.cylr(ih, Tw, 0, 0, -s * 0.36, iy, 0.70, L.rp(BLK), 32, {"edge": false})
	for i in 6:
		var t0 := TAU * i / 6.0 + 0.26 + spin
		var t1 := TAU * (i + 1) / 6.0 + 0.26 + spin
		for k in 4:   # hexagon plate with a real round hole
			var u0 := lerpf(t0, t1, k / 4.0)
			var u1 := lerpf(t0, t1, (k + 1) / 4.0)
			var h0 := Vector3(cos(t0), 0, sin(t0)).lerp(Vector3(cos(t1), 0, sin(t1)), k / 4.0) * 0.72
			var h1 := Vector3(cos(t0), 0, sin(t0)).lerp(Vector3(cos(t1), 0, sin(t1)), (k + 1) / 4.0) * 0.72
			var g0 := Vector3(cos(u0), 0, sin(u0)) * 0.34
			var g1 := Vector3(cos(u1), 0, sin(u1)) * 0.34
			var yy := Vector3(0, -s * 0.68, 0)
			var yi := Vector3(0, -s * 0.54, 0)
			var rf := (h0 + g0) * 0.5 - ny * 0.6
			M.face(ih, Tw, [g0 + yy, g1 + yy, h1 + yy, h0 + yy], rf, L.rp(OCHRE.darkened(0.12)), {"edge": false})
			M.face(ih, Tw, [h0 + yy, h1 + yy, h1 + yi, h0 + yi], rf, L.rp(OCHRE.darkened(0.12)), {"edge": false})
			M.face(ih, Tw, [g0 + yy, g1 + yy, g1 + yi, g0 + yi], (g0 + g1) * 0.8 - ny * 0.6, L.rp(BROWN), {"edge": false})
		if hd:
			bolt(ih, Tw, Vector3(cos(t0) * 0.6, -s * 0.68, sin(t0) * 0.6), -ny, 0.028)
			M.dline(ih, Tw, Vector3(cos(t0) * 0.71, -s * 0.686, sin(t0) * 0.71), Vector3(cos(t1) * 0.71, -s * 0.686, sin(t1) * 0.71), CHIP, -ny)
	for i in 3:
		L.bx(ih, Tw, -0.2 + i * 0.14, -0.13 + i * 0.14, minf(iy, -s * 0.60), maxf(iy, -s * 0.60), -0.24, 0.24, L.rp(COPPER if i == 1 else STEEL.darkened(0.3)))
	if hd:
		hose(ih, Tw, [Vector3(-0.62, iy, -0.4), Vector3(-0.2, -s * 0.60, -0.72), Vector3(0.34, -s * 0.60, -0.68), Vector3(0.70, iy, -0.30)], 0.03, DARK.lightened(0.2))

# ---------------------------------------------------------------- crew
static func man(S, T, p: Vector3, yaw: float, look: float, hd: bool, gun := true) -> void:
	var K := M.sub(T, p, yaw)
	var pt := M.part(S, 2)
	var cl := Color8(104, 112, 84)
	var cd := Color8(80, 86, 66)
	var vest := Color8(66, 62, 54)
	L.bx(pt, K, -0.15, 0.13, -0.21, 0.21, -0.25, 0.42, L.rp(cl), Vector3(0.03, 0.03, 0.03))
	L.bx(pt, K, -0.19, 0.18, -0.19, 0.19, -0.05, 0.36, L.rp(vest), Vector3(0.05, 0.03, 0.03))
	L.bx(pt, K, 0.13, 0.23, -0.15, 0.15, -0.02, 0.13, L.rp(vest.lightened(0.08)), Vector3(0.03, 0, 0.01))
	L.bx(pt, K, -0.32, -0.17, -0.15, 0.15, -0.05, 0.38, L.rp(cd), Vector3(0.0, 0.04, 0.03))
	for s: float in [-1.0, 1.0]:
		ball(pt, K, Vector3(-0.01, s * 0.255, 0.34), Vector3(0.10, 0.10, 0.11), cl, 10, -PI / 2, PI / 2, 5)
		L.rod(pt, K, Vector3(-0.01, s * 0.27, 0.33), Vector3(0.09, s * 0.34, 0.09), 0.072, L.rp(cl), 9)
		L.rod(pt, K, Vector3(0.03, s * 0.30, 0.23), Vector3(0.05, s * 0.315, 0.18), 0.082, L.rp(cd), 9)
		ball(pt, K, Vector3(0.09, s * 0.34, 0.08), Vector3(0.075, 0.075, 0.075), vest, 8, -PI / 2, PI / 2, 4)
		var h := Vector3(0.36 + 0.08 * s, s * 0.09, 0.13)
		L.rod(pt, K, Vector3(0.09, s * 0.34, 0.08), h, 0.058, L.rp(cl), 9)
		ball(pt, K, h, Vector3(0.055, 0.05, 0.055), Color8(72, 58, 46), 8, -PI / 2, PI / 2, 4)
		L.bx(pt, K, 0.12, 0.175, s * 0.12 - 0.03, s * 0.12 + 0.03, 0.12, 0.40, L.rp(Color8(92, 84, 66)))
	# head: neck, mask, goggles, helmet
	var H := M.sub(K, Vector3(0.02, 0, 0.42), look)
	var hd_ := M.part(S, 2)
	L.cylz(hd_, H, -0.01, 0, -0.04, 0.08, 0.07, L.rp(cd), 10, {"edge": false})
	ball(hd_, H, Vector3(0.01, 0, 0.16), Vector3(0.115, 0.095, 0.13), Color8(150, 96, 66), 12)
	ball(hd_, H, Vector3(0.05, 0, 0.09), Vector3(0.10, 0.08, 0.07), BLK, 10, -PI / 2, PI / 2, 5)
	ball(hd_, H, Vector3(-0.01, 0, 0.20), Vector3(0.155, 0.135, 0.14), Color8(112, 118, 92), 16, -0.15, PI / 2, 5)
	L.bx(hd_, H, -0.12, 0.02, -0.14, 0.14, 0.07, 0.20, L.rp(Color8(92, 98, 76)), Vector3(0.03, 0.03, 0.0))
	L.bx(hd_, H, 0.08, 0.145, -0.085, 0.085, 0.145, 0.205, L.rp(BLK), Vector3(0.01, 0, 0.005))
	L.bx(hd_, H, 0.12, 0.17, -0.03, 0.03, 0.26, 0.31, L.rp(DARK))
	if hd:
		var X := Vector3(1, 0, 0)
		M.dpoly(hd_, H, [Vector3(0.147, 0.01, 0.155), Vector3(0.147, 0.07, 0.155), Vector3(0.147, 0.07, 0.195), Vector3(0.147, 0.01, 0.195)], Color8(112, 72, 44), X)
		M.dline(hd_, H, Vector3(0.149, 0.02, 0.19), Vector3(0.149, 0.06, 0.19), WHITE, X)
		M.dline(pt, K, Vector3(0.232, -0.13, 0.115), Vector3(0.232, 0.13, 0.115), STEEL, X)
		for y: float in [-0.10, 0.0, 0.10]:
			L.bx(pt, K, 0.17, 0.225, y - 0.035, y + 0.035, 0.16, 0.24, L.rp(Color8(92, 84, 66)))
	if gun:
		var g := M.part(S, 2)
		var a := Vector3(0.32, 0.30, 0.10)
		var b := Vector3(0.50, -0.36, 0.20)
		L.beam(g, K, a, a.lerp(b, 0.55), 0.05, 0.09, L.rp(DARK))
		L.rod(g, K, a.lerp(b, 0.5), b, 0.018, L.rp(BLK), 6)
		L.beam(g, K, a.lerp(b, 0.3) + Vector3(0, 0, 0.06), a.lerp(b, 0.5) + Vector3(0, 0, 0.06), 0.03, 0.04, L.rp(BLK))

# ---------------------------------------------------------------- turret
static func turret(S, T, a: Dictionary, hd: bool) -> void:
	var Ty := M.sub(T, Vector3(1.10, 0, 4.16) + (a.get("toff", Vector3.ZERO) as Vector3), f(a, "tyaw"), f(a, "tpitch"), f(a, "troll"))
	var b := M.part(S, 2)
	L.cylz(b, Ty, 0, 0, -0.06, 0.05, 0.42, L.rp(TAN), 24, {"edge": false})
	L.cylz(b, Ty, 0, 0, 0.05, 0.10, 0.34, L.rp(DARK), 24, {"edge": false})
	L.cylz(b, Ty, 0, 0, 0.10, 0.42, 0.25, L.rp(PODD), 14, {}, 0.17)
	var G := M.sub(Ty, Vector3(0, 0, 0.62), 0.0, f(a, "elev", 0.16))
	var n := Vector3(0, 0, 1)
	var bd := M.part(S, 3)
	var gc := Color8(56, 59, 64)
	# keel, main body, rear tan magazine, angular nose block
	var sec := func(y: float, z0: float, z1: float, ch: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-y + ch, z0), Vector2(y - ch, z0), Vector2(y, z0 + ch), Vector2(y, z1 - ch), Vector2(y - ch, z1), Vector2(-y + ch, z1), Vector2(-y, z1 - ch), Vector2(-y, z0 + ch)])
	M.loft(bd, G, [[-1.02, sec.call(0.26, -0.20, 0.0, 0.05)], [-0.55, sec.call(0.32, -0.27, 0.02, 0.06)], [0.62, sec.call(0.32, -0.27, 0.02, 0.06)], [0.95, sec.call(0.26, -0.15, 0.0, 0.05)]], L.rp(gc.darkened(0.12)))
	M.loft(bd, G, [[-1.10, sec.call(0.32, -0.12, 0.26, 0.07)], [-0.95, sec.call(0.36, -0.14, 0.30, 0.07)], [0.70, sec.call(0.36, -0.14, 0.30, 0.07)]], L.rp(gc))
	M.loft(bd, G, [[-1.24, sec.call(0.26, 0.26, 0.50, 0.08)], [-1.10, sec.call(0.33, 0.20, 0.56, 0.09)], [-0.22, sec.call(0.33, 0.24, 0.52, 0.09)], [-0.12, sec.call(0.27, 0.26, 0.47, 0.08)]], L.rp(TAN.lightened(0.12)))
	M.loft(bd, G, [[0.50, sec.call(0.38, -0.12, 0.44, 0.10)], [0.72, sec.call(0.42, -0.16, 0.50, 0.12)], [1.08, sec.call(0.38, -0.14, 0.46, 0.13)], [1.24, sec.call(0.26, -0.02, 0.36, 0.10)]], L.rp(Color8(88, 95, 103)))
	L.bx(bd, G, -0.14, 0.52, -0.27, 0.27, 0.26, 0.40, L.rp(BLK))
	for i in 5:   # open bay: ribs and pale rods
		L.bx(bd, G, -0.08 + i * 0.13, -0.03 + i * 0.13, -0.29, 0.29, 0.36, 0.46, L.rp(STEEL.darkened(0.1 + 0.15 * (i % 2))))
	for s: float in [-1.0, 1.0]:
		var ny := Vector3(0, s, 0)
		pipe(bd, G, [Vector3(-0.12, s * 0.28, 0.48), Vector3(0.36, s * 0.28, 0.60), Vector3(0.74, s * 0.24, 0.52)], 0.022, STEEL, 6)
		# two gas bottles each side: copper domes in bright hoops, pale rods running forward
		for z: float in [0.19, -0.05]:
			var c := Vector3(-1.02, s * 0.43, z)
			L.rod(bd, G, c, Vector3(0.54, s * 0.43, z + 0.01), 0.095, L.rp(gc.darkened(0.2)), 14)
			ball(bd, G, c, Vector3(0.17, 0.125, 0.125), COPPER.darkened(0.12), 14)
			ball(bd, G, c + Vector3(-0.16, 0, 0), Vector3(0.05, 0.045, 0.045), TAN, 8, -PI / 2, PI / 2, 4)
			var hp_: Array = []
			for i in 13:
				var t := PI * 0.5 + PI * i / 12.0
				hp_.append(c + Vector3(cos(t) * 0.19 + 0.06, s * 0.05, sin(t) * 0.135))
			hp_.push_front(Vector3(0.54, s * 0.52, z + 0.09))
			hp_.append(Vector3(0.30 if z < 0.0 else 0.54, s * 0.52, z - 0.10))
			pipe(bd, G, hp_, 0.017, WHITE, 6)
			for x: float in [-0.6, -0.1, 0.35]:
				L.rod(bd, G, Vector3(x - 0.025, s * 0.43, z), Vector3(x + 0.025, s * 0.43, z), 0.107, L.rp(DARK), 14)
			ball(bd, G, Vector3(0.22, s * 0.53, z + 0.05), Vector3(0.035, 0.03, 0.035), RED if z > 0.0 else COPPER, 8, -PI / 2, PI / 2, 4)
		if hd:
			for i in 4:   # louvres on the keel
				var x := 0.02 + i * 0.15
				M.dpoly(bd, G, [Vector3(x, s * 0.328, -0.17), Vector3(x + 0.10, s * 0.328, -0.17), Vector3(x + 0.10, s * 0.328, -0.11), Vector3(x, s * 0.328, -0.11)], BLK, ny)
			M.dpoly(bd, G, [Vector3(0.78, s * 0.418, 0.02), Vector3(1.02, s * 0.396, 0.02), Vector3(1.02, s * 0.396, 0.16), Vector3(0.90, s * 0.408, 0.24)], DARK, ny)
			disc(bd, G, Vector3(0.76, s * 0.422, 0.32), ny, 0.045, WHITE, 12)
			disc(bd, G, Vector3(0.76, s * 0.428, 0.32), ny, 0.022, BLK, 8)
			disc(bd, G, Vector3(0.80, s * 0.422, -0.04), ny, 0.03, BLK, 8)
			wear(bd, G, Vector3(-1.08, s * 0.332, 0.47), Vector3(-0.24, s * 0.332, 0.43), ny, Vector3(0, 0, -1), 0.03, 0.7)
			pline(bd, G, [Vector3(-0.92, s * 0.332, 0.28), Vector3(-0.92, s * 0.332, 0.46)], ny, BROWN)
	# twin long barrels
	for y: float in [-0.13, 0.13]:
		var kk := float((a.get("kick", [0.0, 0.0]) as Array)[0 if y < 0.0 else 1])
		var o := Vector3(1.1 - kk, y, 0.17)
		L.rod(bd, G, o, o + Vector3(0.42, 0, 0), 0.062, L.rp(DARK), 12)
		for i in 5:
			L.rod(bd, G, o + Vector3(0.14 + i * 0.06, 0, 0), o + Vector3(0.165 + i * 0.06, 0, 0), 0.075, L.rp(STEEL.darkened(0.35)), 12)
		L.rod(bd, G, o + Vector3(0.4, 0, 0), o + Vector3(1.95, 0, 0), 0.036, L.rp(STEEL.darkened(0.08)), 10)
		L.rod(bd, G, o + Vector3(0.62, 0, 0), o + Vector3(0.74, 0, 0), 0.055, L.rp(DARK), 10)
		L.rod(bd, G, o + Vector3(1.90, 0, 0), o + Vector3(2.02, 0, 0), 0.06, L.rp(DARK), 10)
		L.bx(bd, G, 3.10 - kk, 3.24 - kk, y - 0.075, y + 0.075, 0.10, 0.24, L.rp(STEEL))
		disc(bd, G, Vector3(3.245 - kk, y, 0.17), Vector3(1, 0, 0), 0.05, BLK, 10)
	# upper gun on its own cradle
	var U := M.sub(G, Vector3(-0.72, 0, 0.76), -0.05 + f(a, "uyaw"), 0.10 + f(a, "uel"))
	var uk := f(a, "ukick")
	var ug := M.part(S, 3)
	for x: float in [-0.12, 0.18]:
		L.rod(ug, U, Vector3(x, 0.08, 0.0), Vector3(x, 0.10, -0.24), 0.035, L.rp(BLK), 6)
		L.rod(ug, U, Vector3(x, -0.08, 0.0), Vector3(x, -0.10, -0.24), 0.035, L.rp(BLK), 6)
	var uc := Color8(74, 79, 86)
	M.loft(ug, U, [[-0.52, sec.call(0.06, -0.02, 0.12, 0.02)], [-0.40, sec.call(0.15, -0.09, 0.19, 0.06)], [-0.12, sec.call(0.19, -0.12, 0.25, 0.08)], [0.26, sec.call(0.18, -0.11, 0.24, 0.07)], [0.52, sec.call(0.12, -0.06, 0.16, 0.05)], [0.62, sec.call(0.07, -0.02, 0.10, 0.03)]], L.rp(uc))
	M.prism(ug, U, [Vector3(-0.36, 0, 0.18), Vector3(0.02, 0, 0.24), Vector3(-0.02, 0, 0.36), Vector3(-0.18, 0, 0.34)], Vector3(0, 0.05, 0), L.rp(BROWN))
	L.rod(ug, U, Vector3(-0.02, 0.02, 0.3), Vector3(-0.02, 0.02, 0.56), 0.012, L.rp(DARK), 5)
	ball(ug, U, Vector3(-0.02, 0.02, 0.58), Vector3(0.028, 0.028, 0.04), RED, 8, -PI / 2, PI / 2, 4)
	L.rod(ug, U, Vector3(0.5, 0, 0.05), Vector3(0.78, 0, 0.05), 0.055, L.rp(BROWN), 10)
	L.rod(ug, U, Vector3(0.7 - uk, 0, 0.05), Vector3(1.86 - uk, 0, 0.05), 0.034, L.rp(STEEL.darkened(0.15)), 10)
	L.rod(ug, U, Vector3(0.8, 0, 0.10), Vector3(1.80, 0, 0.10), 0.013, L.rp(GOLD), 6)
	L.bx(ug, U, 1.82 - uk, 1.97 - uk, -0.07, 0.07, -0.02, 0.12, L.rp(WHITE))
	disc(ug, U, Vector3(1.975 - uk, 0, 0.05), Vector3(1, 0, 0), 0.045, BLK, 10)
	L.rod(ug, U, Vector3(0.3, 0.10, 0.20), Vector3(0.78, 0.10, 0.22), 0.028, L.rp(DARK), 8)
	L.rod(ug, U, Vector3(0.74, 0.10, 0.22), Vector3(0.84, 0.10, 0.222), 0.045, L.rp(BLK), 8)
	if hd:
		for z: float in [0.02, 0.10]:
			for s: float in [-1.0, 1.0]:
				L.rod(ug, U, Vector3(-0.10, s * 0.19, z), Vector3(0.24, s * 0.185, z), 0.026, L.rp(STEEL), 7)

# ---------------------------------------------------------------- vehicle
static func crawler(S: Array, T: Dictionary, a := {}) -> void:
	rng.seed = 23
	lamp = f(a, "lamp", 1.0)
	redl = f(a, "redl", 1.0)
	var hd := f(a, "hk", 1.0) >= 2.0
	var wz: Array = a.get("wz", [0.0, 0.0, 0.0, 0.0])      # wheel lift: front L, front R, rear L, rear R
	var sp: Array = a.get("spin", [0.0, 0.0, 0.0, 0.0])    # metres rolled, same order
	var st: Array = a.get("steers", [f(a, "steer"), f(a, "steer"), 0.0, 0.0])
	var ln: Array = a.get("lean", [0.0, 0.0, 0.0, 0.0])
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		pod(S, T, Vector3(FX if i < 2 else RX, s * (WY + 0.7 * float(ln[i])), WR + float(wz[i])), float(st[i]), hd, i < 2, -float(sp[i]) / WR, float(ln[i]))
	var B := body(T, a)
	_under(S, B, hd, a)
	_bay(S, B, hd)
	_ramp(S, B, f(a, "ramp"), hd, a)
	_hull(S, B, hd)
	for s: float in [-1.0, 1.0]:
		_side(S, B, s, hd)
		_skirt(S, B, s, hd)
		_doors(S, B, s, f(a, "door"), hd)
	_nose(S, B, hd)
	_deck(S, B, hd, a)
	turret(S, B, a, hd)
	if f(a, "dmg") > 0.0:
		_harm(S, B, f(a, "dmg"))
	if f(a, "burn") > 0.0:
		_char(S, f(a, "burn"))

## Battle damage: torn, scorched holes with bent bright rims on both flanks, the bonnet and the roof.
static func _harm(S, T, lv: float) -> void:
	var pt := M.part(S, 3)
	var g := RandomNumberGenerator.new()
	g.seed = 77
	var spots: Array = []
	for s: float in [-1.0, 1.0]:
		for v in [[2.05, 0.55, 0.30], [-2.25, 0.35, 0.34], [2.95, 0.40, 0.20], [-3.7, 0.5, 0.26]]:
			spots.append([hp(s, v[0], 1, v[1], 0.15), hn(s, v[0], 1), v[2]])
		spots.append([hp(s, 0.95, 2, 0.5, 0.17), hn(s, 0.95, 2), 0.26])
	spots.append([Vector3(-2.3, -0.75, 3.88), Vector3(0, 0, 1), 0.42])
	spots.append([Vector3(-3.0, 0.7, 3.90), Vector3(0, 0, 1), 0.30])
	for sp in spots:
		var c: Vector3 = sp[0]
		var n: Vector3 = sp[1]
		var u := n.cross(Vector3(1, 0, 0)).normalized()
		var v := n.cross(u).normalized()
		for ring in [[1.9, Color(0.05, 0.05, 0.05, 0.45), 0.0], [1.0, CHIP, 0.004], [0.80, Color8(8, 8, 9), 0.008]]:
			var p: Array = []
			for k in 11:
				var t := TAU * k / 11.0
				var rr: float = float(sp[2]) * float(ring[0]) * (0.7 + 0.45 * absf(sin(k * 2.4 + c.x * 3.0))) * lv
				p.append(c + (u * cos(t) + v * sin(t)) * rr + n * (0.01 + float(ring[2])))
			M.dpoly(pt, T, p, ring[1], n)

## Burnt out: every colour goes to soot and rust.
static func _char(S, b: float) -> void:
	var memo := {}
	for p in S:
		for fc in p.f:
			var key: Color = fc.rp[2]
			if not memo.has(key):
				var lum := key.get_luminance()
				var c := Color(0.13, 0.115, 0.105).lerp(Color(0.30, 0.20, 0.14), clampf(lum * 1.1, 0.0, 1.0))
				memo[key] = L.rp(key.lerp(c, b))
			fc.rp = memo[key]
		for d in p.dec:
			var k: Color = d.col
			var c2 := k.lerp(Color(0.10, 0.09, 0.085), b * 0.8)
			d.col = Color(c2.r, c2.g, c2.b, k.a)

## Muzzle point and direction in world metres. idx 0/1 = main barrels, 2 = top gun, 3 = ejection port.
static func muzzle(T: Dictionary, a: Dictionary, idx: int) -> Array:
	var Ty := M.sub(body(T, a), Vector3(1.10, 0, 4.16), f(a, "tyaw"))
	var G := M.sub(Ty, Vector3(0, 0, 0.62), 0.0, f(a, "elev", 0.16))
	if idx == 2:
		var U := M.sub(G, Vector3(-0.72, 0, 0.76), -0.05 + f(a, "uyaw"), 0.10 + f(a, "uel"))
		return [M.wm(U, Vector3(1.98, 0, 0.05)), M.wdir(U, Vector3(1, 0, 0))]
	if idx == 3:
		return [M.wm(G, Vector3(0.6, 0.45, 0.2)), M.wdir(G, Vector3(-0.2, 1, 0.35))]
	return [M.wm(G, Vector3(3.26, -0.13 if idx == 0 else 0.13, 0.17)), M.wdir(G, Vector3(1, 0, 0))]

## Walking or standing soldier, feet on the ground at p. ph = distance walked / stride: the loaded foot stays put.
static func trooper(S, T, p: Vector3, yaw: float, ph: float, hd: bool, still := false) -> void:
	var bob := 0.0 if still else 0.025 * cos(ph * TAU * 2.0)
	var K := M.sub(T, p, yaw)
	man(S, T, p + Vector3(0, 0, 0.99 + bob), yaw, 0.0, hd)
	var pt := M.part(S, 2)
	var tr := L.rp(Color8(92, 98, 78))
	var bt := L.rp(Color8(44, 40, 36))
	for s: float in [-1.0, 1.0]:
		var u := fposmod(ph + (0.5 if s > 0.0 else 0.0), 1.0)
		var fx := 0.0
		var fz := 0.0
		if still:
			fx = 0.10 * s
		elif u < 0.5:
			fx = 0.30 - 1.2 * u
		else:
			fx = -0.30 + 0.60 * smoothstep(0.5, 1.0, u)
			fz = 0.17 * sin((u - 0.5) * TAU)
		var hip := Vector3(0.0, s * 0.10, 0.80 + bob)
		var ft := Vector3(fx, s * 0.11, 0.10 + fz)
		var d := ft - hip
		var ln := minf(d.length(), 0.80)
		var kn := hip + d * 0.5 + Vector3(sqrt(maxf(0.0, 0.41 * 0.41 - ln * ln * 0.25)), 0, 0.02)
		L.rod(pt, K, hip, kn, 0.085, tr, 9)
		L.rod(pt, K, kn, ft, 0.065, tr, 9)
		ball(pt, K, kn, Vector3(0.075, 0.075, 0.08), Color8(66, 62, 54), 8, -PI / 2, PI / 2, 4)
		L.bx(pt, K, ft.x - 0.09, ft.x + 0.18, ft.y - 0.05, ft.y + 0.05, ft.z - 0.10, ft.z + 0.04, bt, Vector3(0.05, 0, 0.01))

## Strapped supply crate on a powered pallet. pitch follows the ramp.
static func crate(S, T, p: Vector3, pitch: float) -> void:
	var K := M.sub(T, p, 0.0, pitch)
	var pt := M.part(S, 2)
	L.bx(pt, K, -0.62, 0.62, -0.50, 0.50, 0.03, 0.16, L.rp(DARK.lightened(0.1)))
	L.bx(pt, K, -0.55, 0.55, -0.45, 0.45, 0.16, 0.95, L.rp(Color8(98, 104, 80)), Vector3(0.03, 0.03, 0.03))
	for x: float in [-0.28, 0.28]:
		L.bx(pt, K, x - 0.04, x + 0.04, -0.47, 0.47, 0.14, 0.975, L.rp(Color8(52, 52, 48)))
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, K, [Vector3(-0.16, s * 0.455, 0.42), Vector3(0.16, s * 0.455, 0.42), Vector3(0.16, s * 0.455, 0.68), Vector3(-0.16, s * 0.455, 0.68)], Color8(196, 190, 160), Vector3(0, s, 0))

static func _under(S, T, hd: bool, a := {}) -> void:
	var wz: Array = a.get("wz", [0.0, 0.0, 0.0, 0.0])
	var pt := M.part(S, 0)
	L.bx(pt, T, 0.66, 3.3, -0.92, 0.92, 1.45, 2.5, L.rp(BLK), Vector3(0.2, 0.0, 0.0))
	L.bx(pt, T, 0.66, 0.9, -1.55, 1.55, 1.55, 2.5, L.rp(BLK.lightened(0.05)))
	L.bx(pt, T, -4.62, 0.9, -1.0, 1.0, 1.38, 1.585, L.rp(DARK))
	L.bx(pt, T, -1.5, -0.2, -0.75, 0.75, 0.92, 1.5, L.rp(BROWN), Vector3(-0.25, -0.25, -0.12))   # gearbox lump under the belly
	L.bx(pt, T, -1.1, -0.6, -0.5, 0.5, 0.78, 0.95, L.rp(BROWN.darkened(0.2)))
	L.bx(pt, T, 1.7, 3.2, -0.62, 0.62, 1.15, 1.6, L.rp(BROWN), Vector3(0.1, 0.1, 0.05))
	for s: float in [-1.0, 1.0]:
		var q := M.part(S, 0)
		for x: float in [FX, RX]:
			var dz := Vector3(0, 0, float(wz[(0 if x > 0.0 else 2) + (0 if s < 0.0 else 1)]))
			# paired swing arms with a two-hole lug at the hub, spring and ram
			for d: float in [-0.36, 0.36]:
				L.beam(q, T, Vector3(x + d, s * 1.0, 1.72), bi(a, Vector3(x + d * 0.7, s * 1.86, 1.18) + dz), 0.17, 0.30, L.rp(BROWN.lightened(0.06)))
			L.beam(q, T, Vector3(x + 0.42, s * 0.95, 1.30), bi(a, Vector3(x + 0.36, s * 1.84, 0.98) + dz), 0.12, 0.34, L.rp(OCHRE.darkened(0.15)))
			for k in 2:
				L.cylr(q, T, x + 0.40, 1.16, s * (1.18 + 0.30 * k), s * (1.40 + 0.30 * k), 0.17, L.rp(OCHRE), 14, {"edge": false})
				var nx := Vector3(1, 0, 0)
				disc(q, T, Vector3(x + 0.50, s * (1.05 + 0.34 * k), 1.20 - 0.09 * k), nx, 0.085, CHIP.darkened(0.2), 12)
				disc(q, T, Vector3(x + 0.505, s * (1.05 + 0.34 * k), 1.20 - 0.09 * k), nx, 0.065, BLK, 12)
			L.rod(q, T, bi(a, Vector3(x, s * 1.55, WR) + dz), bi(a, Vector3(x, s * 2.0, WR) + dz), 0.24, L.rp(DARK), 16)
			spring(S, T, Vector3(x + 0.05, s * 1.02, 2.42), bi(a, Vector3(x + 0.12, s * 1.74, 1.40) + dz), 0.13, COPPER)
			spring(S, T, Vector3(x - 0.45, s * 1.02, 2.40), bi(a, Vector3(x - 0.38, s * 1.74, 1.40) + dz), 0.10, BROWN.lightened(0.15))
		# orange rams tucked under the nose and along the front bay
		L.rod(q, T, Vector3(2.55, s * 1.28, 2.18), Vector3(3.62, s * 1.12, 2.02), 0.13, L.rp(COPPER), 14)
		L.rod(q, T, Vector3(3.30, s * 1.17, 2.07), Vector3(3.44, s * 1.15, 2.05), 0.16, L.rp(DARK), 14)
		L.rod(q, T, Vector3(1.6, s * 1.30, 2.22), Vector3(2.6, s * 1.28, 2.18), 0.07, L.rp(STEEL), 10)
		# wide brace struts and round drums in the dark bay behind the front wheel
		L.beam(q, T, Vector3(1.05, s * 1.30, 1.72), Vector3(0.76, s * 1.42, 2.60), 0.10, 0.16, L.rp(OCHRE.darkened(0.25)))
		L.beam(q, T, Vector3(0.95, s * 1.30, 1.72), Vector3(1.45, s * 1.42, 2.55), 0.10, 0.16, L.rp(OCHRE.darkened(0.25)))
		for v in [[1.02, 2.05, 0.26]]:
			L.cylr(q, T, v[0], v[1], s * 1.2, s * 1.34, v[2], L.rp(DARK), 20, {"edge": false})
			L.cylr(q, T, v[0], v[1], s * 1.34, s * 1.38, float(v[2]) * 0.55, L.rp(COPPER.darkened(0.2)), 16, {"edge": false})
		# hoses from the chassis to the front hub
		hose(q, T, [Vector3(3.2, s * 0.35, 1.45), Vector3(3.15, s * 0.7, 0.92), Vector3(2.95, s * 1.15, 0.62), bi(a, Vector3(2.7, s * 1.85, 0.72))], 0.032, BLK)
		hose(q, T, [Vector3(3.1, s * 0.45, 1.45), Vector3(3.05, s * 0.75, 1.05), Vector3(2.85, s * 1.15, 0.80), bi(a, Vector3(2.6, s * 1.85, 0.85))], 0.022, DARK.lightened(0.1))
		hose(q, T, [Vector3(1.5, s * 1.5, 2.5), Vector3(2.2, s * 1.62, 2.15), Vector3(2.9, s * 1.45, 1.75), Vector3(3.3, s * 0.9, 1.52)], 0.028, BLK)
		# long gold torque tube from the rear wheel to amidships, bright collar, step ladder
		L.rod(q, T, Vector3(-2.75, s * 1.62, 1.18), Vector3(-0.72, s * 1.42, 1.44), 0.15, L.rp(GOLD), 14)
		L.rod(q, T, Vector3(-1.75, s * 1.522, 1.308), Vector3(-1.45, s * 1.49, 1.348), 0.175, L.rp(BROWN), 14)
		L.rod(q, T, Vector3(-2.42, s * 1.588, 1.222), Vector3(-2.32, s * 1.578, 1.234), 0.18, L.rp(STEEL), 14)
		for e: float in [-0.13, 0.13]:
			pipe(q, T, [Vector3(-2.18 + e, s * 1.72, 1.62), Vector3(-2.18 + e, s * 1.78, 0.62)], 0.018, STEEL.darkened(0.2), 5)
		for i in 5:
			L.rod(q, T, Vector3(-2.31, s * (1.728 + i * 0.011), 1.45 - i * 0.18), Vector3(-2.05, s * (1.728 + i * 0.011), 1.45 - i * 0.18), 0.014, L.rp(STEEL.darkened(0.2)), 5)

static func _hull(S, T, hd: bool) -> void:
	var pt := M.part(S, 1)
	var secs: Array = []
	for e: Array in ST:
		var p: Array = e[1]
		secs.append([e[0], PackedVector2Array([Vector2(-p[0], p[1]), Vector2(p[0], p[1]), Vector2(p[2], p[3]), Vector2(p[4], p[5]), Vector2(p[6], p[7]), Vector2(-p[6], p[7]), Vector2(-p[4], p[5]), Vector2(-p[2], p[3])])])
	M.loft(pt, T, secs, L.rp(TAN), {"edge": false, "skip": [[4, 1], [4, 2], [4, 6], [4, 7]], "cap0": false})

static func _side(S, T, s: float, hd: bool) -> void:
	var F := M.part(S, 1)
	# ---- rear flank: one tall plate, black pillar, emblems, stencils
	hplate(S, T, s, -4.22, -3.24, 1, 0.0, 0.98, 0.05, TAN, hd, 0.12)
	var fl := hplate(S, T, s, -3.04, -1.48, 1, 0.12, 0.98, 0.05, TAN.lightened(0.03), hd, 0.16)
	var pl := M.part(S, 1)
	M.prism(pl, T, [hp(s, -3.21, 1, 0.0, 0.07), hp(s, -3.07, 1, 0.0, 0.07), hp(s, -3.07, 1, 1.0, 0.07), hp(s, -3.21, 1, 1.0, 0.07)], Vector3(0, -s * 0.1, 0), L.rp(BLK))
	if hd:
		stencil(fl, T, s, -3.98, -3.42, 1, 0.70, 0.055, 1, BLK, 0.062)
		hq(fl, T, s, -3.66, -3.34, 1, 0.55, 0.64, BLK, 0.062)
		stencil(fl, T, s, -3.64, -3.36, 1, 0.575, 0.04, 1, TAN.lightened(0.3), 0.07)
		stencil(fl, T, s, -3.92, -3.60, 1, 0.42, 0.035, 3, DARK, 0.062)
		hq(fl, T, s, -4.16, -4.08, 1, 0.45, 0.88, STEEL, 0.062)
		hq(fl, T, s, -4.16, -4.08, 1, 0.30, 0.42, YEL, 0.062)
		stencil(fl, T, s, -2.20, -1.62, 1, 0.30, 0.05, 2, BROWN, 0.062)
		for i in 9:   # rays scored into the paint
			var t := -0.4 + i * 0.32
			M.dline(fl, T, hp(s, -2.05 + cos(t) * 0.14, 1, 0.50 + sin(t) * 0.14, 0.06), hp(s, -2.05 + cos(t) * 0.42, 1, clampf(0.50 + sin(t) * 0.36, 0.14, 0.95), 0.06), CHIP, hn(s, -2.0, 1))
		_wings(fl, T, s, -2.62, 0.62)
		_oval(fl, T, s, -1.86, 0.70)
	# ---- upper rear bevel: slotted rail, vents
	hplate(S, T, s, -4.20, -3.26, 2, 0.05, 0.92, 0.04, TAN.lightened(0.10), hd)
	var ub := hplate(S, T, s, -3.0, -1.5, 2, 0.05, 0.92, 0.04, TAN.lightened(0.10), hd)
	if hd:
		for i in 9:
			hq(ub, T, s, -4.12 + i * 0.09, -4.06 + i * 0.09, 2, 0.55, 0.78, BLK, 0.052)
		for i in 3:
			hq(ub, T, s, -2.88 + i * 0.26, -2.68 + i * 0.26, 2, 0.30, 0.62, BLK, 0.052, 0.03)
		hq(ub, T, s, -1.90, -1.58, 2, 0.25, 0.70, BLK, 0.052)
	# ---- armoured shoulder: five stepped modules from amidships to the nose
	var c1 := CREAM.darkened(0.06)
	hplate(S, T, s, -1.42, -0.52, 2, 0.0, 0.94, 0.12, CREAM, hd)
	hplate(S, T, s, -0.46, 0.66, 2, 0.0, 0.94, 0.12, CREAM, hd)
	hplate(S, T, s, 0.63, 0.70, 1, 0.0, 1.0, 0.12, OCHRE.darkened(0.25), false)
	var Cc := hplate(S, T, s, 0.72, 1.62, 1, 0.04, 1.0, 0.13, c1.lightened(0.03), hd, 0.10)
	hplate(S, T, s, 0.72, 1.62, 2, 0.0, 0.94, 0.13, CREAM.lightened(0.04), hd)
	var Dd := hplate(S, T, s, 1.68, 2.46, 1, 0.0, 1.0, 0.11, c1, hd, 0.10)
	hplate(S, T, s, 1.68, 2.46, 2, 0.0, 0.94, 0.11, CREAM, hd)
	var E := hplate(S, T, s, 2.52, 3.42, 1, 0.04, 1.0, 0.09, c1.darkened(0.03), hd, 0.08)
	hplate(S, T, s, 2.52, 3.42, 2, 0.0, 0.94, 0.09, CREAM, hd)
	# stepped tabs hanging below the band
	for v in [[1.72, 2.38, 0.34], [2.62, 3.10, 0.14]]:
		var q := [hp(s, v[0], 1, 0.10, 0.08), hp(s, v[1], 1, 0.10, 0.08), hp(s, v[1] - 0.16, 1, 0.0, 0.08) - Vector3(0, 0, v[2]), hp(s, v[0] + 0.16, 1, 0.0, 0.08) - Vector3(0, 0, v[2])]
		plate(S, T, q, 0.10, TAN.lightened(0.06), hd, Vector3(0, s, 0), true, 0.5, 1)
	if not hd:
		return
	# module furniture
	var ny := Vector3(0, s, 0)
	hq(Cc, T, s, 0.86, 1.36, 1, 0.52, 0.80, c1.darkened(0.25), 0.14)
	for i in 2:
		hq(Cc, T, s, 0.90 + i * 0.23, 1.09 + i * 0.23, 1, 0.58, 0.74, BLK, 0.146)
		M.dline(Cc, T, hp(s, 0.91 + i * 0.23, 1, 0.745, 0.15), hp(s, 1.08 + i * 0.23, 1, 0.745, 0.15), Color8(150, 176, 186), ny)
	hq(Cc, T, s, 0.84, 1.50, 1, 0.24, 0.28, WHITE, 0.14)
	pipe(Cc, T, [hp(s, 1.52, 1, 0.45, 0.13), hp(s, 1.55, 1, 0.55, 0.19), hp(s, 1.55, 2, 0.12, 0.17), hp(s, 1.52, 2, 0.35, 0.14)], 0.026, BLK, 7)
	for i in 2:
		hq(Dd, T, s, 1.78, 2.06, 1, 0.66 - i * 0.24, 0.80 - i * 0.24, BLK, 0.12)
	for i in 3:   # white slashes
		hq(Dd, T, s, 2.12 + i * 0.075, 2.155 + i * 0.075, 1, 0.44, 0.66, WHITE, 0.12, 0.03 if i % 2 == 0 else -0.03)
	disc(Dd, T, hp(s, 2.38, 1, 0.80, 0.12), hn(s, 2.3, 1), 0.04, BLK, 10)
	hq(E, T, s, 2.66, 3.12, 1, 0.34, 0.86, c1.lightened(0.10), 0.10)
	pline(E, T, [hp(s, 2.66, 1, 0.34, 0.10), hp(s, 3.12, 1, 0.34, 0.10), hp(s, 3.12, 1, 0.86, 0.10), hp(s, 2.66, 1, 0.86, 0.10), hp(s, 2.66, 1, 0.34, 0.10)], ny, WHITE)
	stencil(E, T, s, 2.70, 3.08, 1, 0.74, 0.05, 5, BROWN.lightened(0.15), 0.106)
	_chev(E, T, hp(s, 3.24, 1, 0.66, 0.10), hp(s, 3.36, 1, 0.66, 0.10) - hp(s, 3.24, 1, 0.66, 0.10), hn(s, 3.3, 1))
	for x: float in [-1.0, 1.15, 2.1, 2.95]:   # recessed trays and vents along the top bevel
		hq(E, T, s, x - 0.26, x + 0.22, 2, 0.34, 0.80, OCHRE if x < 1.5 else PODD, 0.136 if x < 2.0 else 0.118)
		hq(E, T, s, x - 0.24, x - 0.10, 2, 0.10, 0.22, BLK, 0.14)
	for i in 34:   # rubbed paint over the whole flank
		var j := 1 if i % 3 else 2
		var x := rng.randf_range(-4.1, 3.3)
		if j == 1 and x > -1.75 and x < 0.95:
			continue
		var u := rng.randf_range(0.15, 0.85)
		var e := 0.058 if x < -1.5 else 0.14
		var w := rng.randf_range(0.05, 0.24)
		var p: Array = []
		for k in 7:
			p.append(hp(s, x + cos(TAU * k / 7.0) * w * rng.randf_range(0.5, 1.0), j, clampf(u + sin(TAU * k / 7.0) * 0.10 * rng.randf_range(0.5, 1.0), 0.02, 0.98), e))
		var c: Color = [CHIP, BROWN, OCHRE][i % 3]
		M.dpoly(E, T, p, Color(c.r, c.g, c.b, 0.24), hn(s, x, j))

static func _chev(pt, T, o: Vector3, dx: Vector3, n: Vector3) -> void:
	dx = dx.normalized()
	var up := n.cross(dx).normalized()
	if up.z < 0.0:
		up = -up
	for k in 2:
		var c := o + dx * (k * 0.10) + n * 0.012
		M.dpoly(pt, T, [c, c + dx * 0.05, c + dx * 0.10 + up * 0.13, c + dx * 0.05 + up * 0.13], WHITE, n)
		M.dpoly(pt, T, [c, c + dx * 0.05, c + dx * 0.10 - up * 0.10, c + dx * 0.05 - up * 0.10], WHITE, n)

static func _wings(pt, T, s: float, x: float, u: float) -> void:
	var n := hn(s, x, 1)
	var o := hp(s, x, 1, u, 0.066)
	var Z := Vector3(0, 0, 1)
	var X := Vector3(1, 0, 0)
	for k: float in [-1.0, 1.0]:
		for i in 4:   # feathers sweeping up and in to a point
			var r := 0.20 - i * 0.04
			var q := [o + X * k * r * 0.55 + Z * (-0.20 + i * 0.03), o + X * k * r + Z * (0.0 + i * 0.02), o + X * k * r * 0.35 + Z * (0.32 - i * 0.05), o + X * k * r * 0.72 + Z * (0.0 + i * 0.02)]
			M.dpoly(pt, T, q, YEL if i % 2 == 0 else BLK, n)
	disc(pt, T, o + n * 0.004, n, 0.075, YEL, 14)
	disc(pt, T, o + n * 0.008, n, 0.048, BLK, 12)
	disc(pt, T, o + n * 0.012, n, 0.024, YEL, 8)
	M.dpoly(pt, T, [o + X * -0.10 + Z * -0.22, o + X * 0.10 + Z * -0.22, o + Z * -0.34], YEL, n)

static func _oval(pt, T, s: float, x: float, u: float) -> void:
	var n := hn(s, x, 1)
	var o := hp(s, x, 1, u, 0.066)
	disc(pt, T, o, n, 0.20, YEL, 24, 0.33)
	disc(pt, T, o + n * 0.004, n, 0.145, Color8(70, 75, 82), 24, 0.265)
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	M.dpoly(pt, T, [o + n * 0.008 + X * -0.06 + Z * 0.20, o + n * 0.008 + X * 0.05 + Z * 0.14, o + n * 0.008 + X * 0.08 - Z * 0.08, o + n * 0.008 + X * 0.0 - Z * 0.21, o + n * 0.008 + X * -0.09 - Z * 0.03], WHITE, n)
	M.dpoly(pt, T, [o + n * 0.012 + X * -0.02 + Z * 0.08, o + n * 0.012 + X * 0.05 + Z * 0.02, o + n * 0.012 + X * 0.01 - Z * 0.12], GLASS, n)

static func _skirt(S, T, s: float, hd: bool) -> void:
	# lower side between the wheels: ochre panels falling inward, dark stripes, tilted black fan panel, fin, walkway
	var up := Vector3(0, s, -0.2)
	var P := func(x: float, t: float, e := 0.0) -> Vector3: return Vector3(x, s * (lerpf(1.80, 1.56, t) + e), lerpf(2.50, 1.62, t))
	var q := M.part(S, 1)
	L.bx(q, T, -2.55, -1.47, minf(s * 1.0, s * 1.58), maxf(s * 1.0, s * 1.58), 1.50, 2.46, L.rp(BLK))
	plate(S, T, [P.call(-2.18, 0.12), P.call(-1.98, 0.12), P.call(-1.80, 1.0), P.call(-2.04, 1.0)], 0.10, OCHRE, hd, up, true, 0.5, 1)
	for i in 3:
		plate(S, T, [P.call(-1.93 + i * 0.09, 0.12), P.call(-1.88 + i * 0.09, 0.12), P.call(-1.70 + i * 0.09, 1.0), P.call(-1.75 + i * 0.09, 1.0)], 0.08, DARK.lightened(0.08), false, up, false)
	plate(S, T, [Vector3(-1.86, s * 1.84, 2.62), Vector3(-1.72, s * 1.86, 2.60), Vector3(-1.86, s * 1.90, 2.26), Vector3(-2.10, s * 1.88, 2.18)], 0.09, PODD, hd, Vector3(0, s, 0))
	# black fan panel, leaning
	var c := Vector3(-2.72, s * 1.86, 2.18)
	var ax := Vector3(0.88, 0.0, -0.40).normalized()
	var ay := Vector3(0.40, s * 0.10, 0.88).normalized()
	var n := ax.cross(ay).normalized()
	if n.y * s < 0.0:
		n = -n
	var fp := M.part(S, 1)
	var sq := [c - ax * 0.48 - ay * 0.54, c + ax * 0.48 - ay * 0.54, c + ax * 0.48 + ay * 0.52, c - ax * 0.48 + ay * 0.52]
	M.prism(fp, T, sq, -n * 0.16, L.rp(DARK))
	for i in 4:
		L.rod(fp, T, sq[i] + n * 0.01, sq[(i + 1) % 4] + n * 0.01, 0.035, L.rp(BLK.lightened(0.12)), 6)
	disc(fp, T, c + n * 0.010, n, 0.33, Color8(84, 90, 98), 28)
	disc(fp, T, c + n * 0.016, n, 0.28, BLK, 28)
	disc(fp, T, c + n * 0.022, n, 0.20, Color8(92, 98, 106), 24)
	disc(fp, T, c + n * 0.028, n, 0.15, BLK.lightened(0.06), 20)
	if hd:
		for i in 5:
			var t := TAU * i / 5.0
			var d := ax * cos(t) + ay * sin(t)
			M.dpoly(fp, T, [c + n * 0.034 + d * 0.03, c + n * 0.034 + (ax * cos(t + 0.5) + ay * sin(t + 0.5)) * 0.14, c + n * 0.034 + (ax * cos(t + 0.9) + ay * sin(t + 0.9)) * 0.12], STEEL.darkened(0.25), n)
		for v in sq:
			bolt(fp, T, (v as Vector3).lerp(c, 0.17), n, 0.026)
	# tan fin standing behind it
	plate(S, T, [Vector3(-3.62, s * 1.92, 2.96), Vector3(-3.46, s * 1.94, 2.90), Vector3(-2.98, s * 1.96, 1.98), Vector3(-3.10, s * 1.94, 1.86), Vector3(-3.34, s * 1.92, 2.20)], 0.10, TAN.lightened(0.05), hd, Vector3(0, s, 0))
	# walkway sill with a hand rail
	var w := M.part(S, 1)
	L.bx(w, T, -2.60, 0.64, minf(s * 1.45, s * 1.80), maxf(s * 1.45, s * 1.80), 1.50, 1.60, L.rp(DARK))
	pipe(w, T, [Vector3(-2.40, s * 1.77, 1.60), Vector3(-2.40, s * 1.77, 1.80), Vector3(-1.56, s * 1.77, 1.80), Vector3(-1.56, s * 1.77, 1.60)], 0.018, OCHRE, 5)
	pipe(w, T, [Vector3(-2.62, s * 1.90, 1.98), Vector3(-2.50, s * 1.96, 1.92), Vector3(-2.28, s * 1.92, 1.40), Vector3(-2.40, s * 1.86, 1.28)], 0.024, WHITE, 6)
	if hd:
		for i in 12:
			M.dpx(w, T, Vector3(-2.4 + i * 0.17, s * 1.805, 1.55), GOLD, Vector3(0, s, 0))

## Point on the sloping nose face: v across (metres, right +), z height, e proud.
static func np(y: float, z: float, e := 0.0) -> Vector3:
	return Vector3(3.92 + (3.02 - z) * 0.22 + e, y, z)

static func _nose(S, T, hd: bool) -> void:
	var X := Vector3(1, 0, 0.21).normalized()
	var fc := Color8(52, 55, 60)
	var pt := M.part(S, 1)
	# solid nose block, upper face, cheeks swept back to the shoulder band
	M.prism(pt, T, [np(-1.36, 3.02), np(1.36, 3.02), np(1.44, 2.60), np(1.20, 2.24), np(-1.20, 2.24), np(-1.44, 2.60)], Vector3(-0.55, 0, 0), L.rp(fc), {"dt": 1})
	for s: float in [-1.0, 1.0]:
		var a := np(s * 1.36, 3.02)
		var b := np(s * 1.44, 2.60)
		var c := np(s * 1.20, 2.24)
		var up := Vector3(0.6, s, 0)
		var ck := plate(S, T, [a, Vector3(3.40, s * 1.84, 2.98), Vector3(3.40, s * 1.80, 2.62), b], 0.12, fc.lightened(0.06), hd, up, true, 0.5, 1)
		plate(S, T, [b, Vector3(3.40, s * 1.80, 2.62), Vector3(3.36, s * 1.62, 2.26), c], 0.12, TAN, hd, Vector3(0.6, s, -0.5), true, 0.5, 1)
		if hd:
			var n := nrm([a, Vector3(3.40, s * 1.84, 2.98), Vector3(3.40, s * 1.80, 2.62)])
			if n.dot(up) < 0.0:
				n = -n
			_chev(ck, T, a.lerp(Vector3(3.40, s * 1.82, 2.80), 0.42) - Vector3(0, 0, 0.12), b - Vector3(3.40, s * 1.80, 2.62), n)
		# deck sweeping down to the face
		plate(S, T, [Vector3(3.40, s * 1.80, 3.00), Vector3(3.40, s * 0.95, 3.13), np(s * 0.95, 3.06), np(s * 1.36, 3.03)], 0.10, CREAM, hd, Vector3(0, 0, 1))
	plate(S, T, [Vector3(3.40, -0.95, 3.13), Vector3(3.40, 0.95, 3.13), np(0.95, 3.06), np(-0.95, 3.06)], 0.10, CREAM.darkened(0.04), hd, Vector3(0, 0, 1))
	# headlamps: a shallow dark brow with two slanted eyes
	var lp := M.part(S, 1)
	M.dpoly(lp, T, [np(-0.68, 2.96, 0.012), np(0.68, 2.96, 0.012), np(0.60, 2.80, 0.012), np(0.36, 2.72, 0.012), np(-0.36, 2.72, 0.012), np(-0.60, 2.80, 0.012)], fc.darkened(0.45), X)
	for s: float in [-1.0, 1.0]:
		M.prism(lp, T, [np(s * 0.66, 2.95, 0.03), np(s * 0.16, 2.90, 0.03), np(s * 0.16, 2.76, 0.03), np(s * 0.42, 2.74, 0.03), np(s * 0.58, 2.81, 0.03)], Vector3(-0.05, 0, 0), L.rp(BLK))
		M.dpoly(lp, T, [np(s * 0.58, 2.915, 0.042), np(s * 0.20, 2.875, 0.042), np(s * 0.20, 2.80, 0.042), np(s * 0.40, 2.79, 0.042), np(s * 0.52, 2.83, 0.042)], Color8(30, 36, 42).lerp(Color8(120, 158, 190), lamp), X)
		M.dpoly(lp, T, [np(s * 0.54, 2.905, 0.048), np(s * 0.24, 2.87, 0.048), np(s * 0.24, 2.835, 0.048), np(s * 0.46, 2.85, 0.048)], Color8(38, 46, 54).lerp(Color8(240, 248, 252), lamp), X)
		if hd:
			for i in 3:
				M.dline(lp, T, np(s * (0.29 + i * 0.09), 2.80, 0.05), np(s * (0.29 + i * 0.09), 2.90, 0.05), BLK, X)
			# scored seams stepping round the lamps
			var dk := fc.darkened(0.5)
			pline(lp, T, [np(s * 1.12, 3.0), np(s * 1.10, 2.78), np(s * 1.04, 2.72), np(s * 1.04, 2.62)], X, dk, 0.012)
			pline(lp, T, [np(s * 0.92, 3.0), np(s * 0.90, 2.80), np(s * 0.80, 2.70), np(s * 0.78, 2.64)], X, WHITE, 0.012)
			pline(lp, T, [np(s * 0.76, 3.0), np(s * 0.72, 2.76), np(s * 0.44, 2.65), np(0, 2.645)], X, WHITE, 0.012)
			disc(lp, T, np(s * 1.24, 2.80, 0.012), X, 0.045, BLK, 10)
			disc(lp, T, np(s * 1.04, 2.60, 0.012), X, 0.028, BLK, 8)
			disc(lp, T, np(s * 0.56, 2.67, 0.012), X, 0.026, BLK, 8)
			wear(lp, T, np(0, 3.01), np(s * 1.34, 3.01), X, Vector3(0, 0, -1), 0.04, 0.8)
			wear(lp, T, np(s * 1.36, 3.0), np(s * 1.43, 2.62), X, Vector3(0, -s, 0), 0.05, 0.6)
	M.dpoly(lp, T, [np(-0.11, 2.88, 0.03), np(0.11, 2.88, 0.03), np(0.11, 2.80, 0.03), np(-0.11, 2.80, 0.03)], COPPER.darkened(0.3), X)
	# black moulded intake lip: thick drooping shape across the whole face
	var li := M.part(S, 2)
	var N := 28
	var tp := func(v: float) -> float: return 2.56 + 0.07 * smoothstep(0.35, 0.85, absf(v)) - 0.05 * smoothstep(0.85, 1.0, absf(v))
	var bt := func(v: float) -> float: return 2.10 + 0.24 * smoothstep(0.30, 0.68, absf(v)) + 0.14 * smoothstep(0.82, 1.0, absf(v))
	var K := 7
	for i in N:
		var v0 := -1.0 + 2.0 * i / N
		var v1 := -1.0 + 2.0 * (i + 1) / N
		for k in K:
			var q: Array = []
			for w in [[v0, k], [v1, k], [v1, k + 1], [v0, k + 1]]:
				var u := float(w[1]) / K
				var z := lerpf(tp.call(w[0]), bt.call(w[0]), u)
				q.append(np(w[0] * 1.30, z, 0.01 + 0.17 * sin(PI * u) * sqrt(maxf(0.06, 1.0 - pow(absf(w[0]), 6.0)))))
			M.face(li, T, q, np((v0 + v1) * 0.65, 2.36, -0.5), L.rp(Color8(30, 31, 34)), {"edge": false})
	if hd:
		for off: float in [0.30, 0.52, 0.72]:   # sheen along the moulding
			for i in N - 4:
				var v0 := -0.86 + 1.72 * i / (N - 4)
				var v1 := -0.86 + 1.72 * (i + 1) / (N - 4)
				M.dline(li, T, np(v0 * 1.30, lerpf(tp.call(v0), bt.call(v0), off), 0.02 + 0.17 * sin(PI * off)), np(v1 * 1.30, lerpf(tp.call(v1), bt.call(v1), off), 0.02 + 0.17 * sin(PI * off)), Color8(122, 128, 128) if off < 0.4 else Color8(26, 27, 30), X)
		for i in 5:
			disc(li, T, np(-0.24 + i * 0.12, 2.47, 0.155), X, 0.026, COPPER if i % 2 == 0 else TAN, 8)
	# chin: ochre box under the lip with hexagon badge and three slots
	var ch := M.part(S, 1)
	var g := func(y: float, z: float, e := 0.0) -> Vector3: return Vector3(4.10 - (2.16 - z) * 0.38 + e, y, z)
	M.prism(ch, T, [g.call(-1.12, 2.20), g.call(1.12, 2.20), g.call(1.16, 1.98), g.call(0.98, 1.52), g.call(-0.92, 1.52), g.call(-1.16, 1.98)], Vector3(-0.72, 0, 0), L.rp(OCHRE.lightened(0.04)), {"dt": 1})
	L.bx(ch, T, 3.70, 4.14, 0.42, 1.12, 2.16, 2.22, L.rp(PODD))
	L.bx(ch, T, 3.70, 4.14, -1.12, -0.42, 2.16, 2.22, L.rp(PODD))
	var Xc := Vector3(1, 0, -0.38).normalized()
	for i in 3:
		var y := 0.06 - i * 0.27
		var o := [g.call(y + 0.075, 2.02, 0.012), g.call(y - 0.075, 2.02, 0.012), g.call(y - 0.095, 1.95, 0.012), g.call(y - 0.095, 1.70, 0.012), g.call(y - 0.05, 1.64, 0.012), g.call(y + 0.075, 1.64, 0.012)]
		M.dpoly(ch, T, o, BLK, Xc)
		if hd:
			pline(ch, T, o + [o[0]], Xc, CHIP, 0.004)
			M.dline(ch, T, g.call(y - 0.02, 1.98, 0.02), g.call(y - 0.02, 1.68, 0.02), Color8(96, 92, 112), Xc)
	if hd:
		var hx: Array = []
		for i in 6:
			hx.append(g.call(0.68 + cos(TAU * i / 6.0) * 0.33, 1.84 + sin(TAU * i / 6.0) * 0.28, 0.012))
		M.dpoly(ch, T, hx, OCHRE.lightened(0.16), Xc)
		pline(ch, T, hx + [hx[0]], Xc, YEL.lightened(0.25), 0.004)
		var rr: Array = []
		var r2: Array = []
		for i in 16:   # rounded rectangle badge
			var t := TAU * i / 16.0
			var cx := 0.10 * signf(cos(t)) if absf(cos(t)) > 0.01 else 0.0
			rr.append(g.call(0.68 + cx + cos(t) * 0.075, 1.84 + sin(t) * 0.085, 0.02))
			r2.append(g.call(0.68 + cx + cos(t) * 0.045, 1.84 + sin(t) * 0.052, 0.026))
		M.dpoly(ch, T, rr, Color8(176, 184, 194), Xc)
		M.dpoly(ch, T, r2, OCHRE.lightened(0.10), Xc)
		M.dline(ch, T, g.call(0.52, 1.66, 0.02), g.call(0.84, 1.66, 0.02), OCHRE.darkened(0.4), Xc)
		wear(ch, T, g.call(-0.90, 1.53), g.call(0.96, 1.53), Xc, Vector3(0, 0, 1), 0.05, 0.7)
		wear(ch, T, g.call(-1.14, 1.98), g.call(-0.92, 1.54), Xc, Vector3(0, 1, 0), 0.05, 0.7)
		wear(ch, T, g.call(1.14, 1.98), g.call(0.98, 1.54), Xc, Vector3(0, -1, 0), 0.05, 0.7)
		for y: float in [-0.72, -0.98]:
			disc(ch, T, g.call(y, 2.06, 0.012), Xc, 0.032, BLK, 8)
		pline(ch, T, [g.call(-0.72, 2.0), g.call(-0.78, 1.60)], Xc, OCHRE.darkened(0.4), 0.012)
		pline(ch, T, [g.call(-0.86, 1.92), g.call(-0.94, 1.70)], Xc, CHIP, 0.012)
	# ribbed drums either side of the chin
	for s: float in [-1.0, 1.0]:
		L.rod(ch, T, Vector3(3.62, s * 1.30, 2.10), Vector3(3.98, s * 1.36, 2.12), 0.17, L.rp(DARK), 16)
		L.rod(ch, T, Vector3(3.96, s * 1.357, 2.119), Vector3(4.01, s * 1.365, 2.121), 0.12, L.rp(STEEL.darkened(0.35)), 14)

static func _deck(S, T, hd: bool, a := {}) -> void:
	var Z := Vector3(0, 0, 1)
	# windscreen: one long smoked pane running from the cab down the bonnet
	var gl := M.part(S, 1)
	var gz := func(x: float) -> float: return sv(x, 3).y + 0.05
	M.prism(gl, T, [Vector3(1.78, -0.92, 3.80), Vector3(1.78, 0.92, 3.80), Vector3(3.30, 0.66, gz.call(3.30)), Vector3(3.30, -0.66, gz.call(3.30))], Vector3(0, 0, -0.10), L.rp(GLASS))
	if hd:
		var n := nrm([Vector3(1.78, -0.92, 3.80), Vector3(3.30, 0.66, gz.call(3.30)), Vector3(1.78, 0.92, 3.80)])
		if n.z < 0.0:
			n = -n
		var at := func(t: float, v: float) -> Vector3: return Vector3(lerpf(1.78, 3.30, t), v * lerpf(0.92, 0.66, t), lerpf(3.80, gz.call(3.30), t)) + n * 0.010
		M.dpoly(gl, T, [at.call(0.05, 0.9), at.call(0.05, 0.35), at.call(0.95, -0.35), at.call(0.95, 0.15)], Color(0.68, 0.76, 0.80, 0.30), n)
		M.dpoly(gl, T, [at.call(0.05, 0.15), at.call(0.05, 0.02), at.call(0.95, -0.65), at.call(0.95, -0.52)], Color(0.80, 0.86, 0.88, 0.34), n)
		for v: float in [-0.97, 0.97]:
			pline(gl, T, [at.call(0.0, v), at.call(1.0, v)], n, WHITE, 0.004)
		for x in 14:
			M.dline(gl, T, at.call(0.97, -0.9 + x * 0.13), at.call(0.99, -0.9 + x * 0.13), BLK, n)
	for s: float in [-1.0, 1.0]:   # long cream wings framing the glass
		plate(S, T, [Vector3(1.70, s * 0.95, 3.84), Vector3(1.70, s * 1.40, 3.56), Vector3(3.38, s * 1.22, 3.18), Vector3(3.38, s * 0.68, 3.20)], 0.10, CREAM, hd, Z)
	# cab: low faceted turtle roof with a deep slit window all the way round
	var cb := M.part(S, 2)
	var o8 := func(xb: float, xf: float, y: float, ch: float, z: float) -> Array:
		return [Vector3(xf, -y + ch, z), Vector3(xf, y - ch, z), Vector3(xf - ch * 1.3, y, z), Vector3(xb + ch, y, z), Vector3(xb, y - ch, z), Vector3(xb, -y + ch, z), Vector3(xb + ch, -y, z), Vector3(xf - ch * 1.3, -y, z)]
	var lv := [o8.call(-0.10, 2.02, 1.26, 0.34, 3.62), o8.call(-0.02, 1.90, 1.16, 0.32, 3.82), o8.call(0.06, 1.78, 1.06, 0.30, 3.84), o8.call(0.08, 1.74, 1.04, 0.30, 3.99), o8.call(0.00, 1.94, 1.14, 0.32, 4.00), o8.call(0.20, 1.60, 0.86, 0.26, 4.16)]
	var cc := [CREAM, CREAM, Color8(20, 24, 28), CREAM, CREAM.lightened(0.06)]
	for i in 5:
		for k in 8:
			var va: Array = lv[i]
			var b: Array = lv[i + 1]
			var m := (k + 1) % 8
			M.face(cb, T, [va[k], va[m], b[m], b[k]], Vector3(0.9, 0, 3.8 if i != 1 else 3.6), L.rp(cc[i]))
	M.face(cb, T, lv[5], Vector3(0.9, 0, 3.5), L.rp(CREAM.lightened(0.06)))
	if hd:
		var tp: Array = lv[5]
		pline(cb, T, [tp[2] * Vector3(1, 0.8, 1), tp[3] * Vector3(1, 0.8, 1)], Z, BROWN)
		pline(cb, T, [Vector3(1.50, -0.55, 4.16), Vector3(1.30, -0.62, 4.16), Vector3(1.30, 0.62, 4.16), Vector3(1.50, 0.55, 4.16)], Z, BROWN)
		for k in 8:
			var n := nrm([lv[4][k], lv[4][(k + 1) % 8], lv[5][k]])
			if n.z < 0.0:
				n = -n
			wear(cb, T, lv[4][k], lv[4][(k + 1) % 8], n, Z, 0.06, 0.7)
			wear(cb, T, tp[k], tp[(k + 1) % 8], Z, Vector3(0.9, 0, 4.16) - tp[k], 0.04, 0.6)
			bolt(cb, T, (tp[k] as Vector3).lerp(Vector3(0.9, 0, 4.16), 0.12), Z, 0.022)
		for i in 5:   # dark panes set in the front slit
			var y := -0.62 + i * 0.27
			M.dpoly(cb, T, [Vector3(1.80, y, 3.86), Vector3(1.80, y + 0.2, 3.86), Vector3(1.775, y + 0.2, 3.97), Vector3(1.775, y, 3.97)], Color8(34, 52, 64), Vector3(1, 0, 0.1))
	# searchlight on the far shoulder, tilted up and forward
	var sl := M.part(S, 2)
	var c := Vector3(2.05, -1.20, 3.66)
	L.bx(sl, T, 1.93, 2.17, -1.32, -1.08, 3.48, 3.68, L.rp(DARK), Vector3(0.05, 0.05, 0.05))
	var d := Vector3(0.62, -0.50, 0.52).normalized().rotated(Vector3(0, 0, 1), f(a, "slyaw"))
	ball(sl, T, c + Vector3(0, 0, 0.13), Vector3(0.15, 0.15, 0.15), DARK, 12)
	L.rod(sl, T, c + Vector3(0, 0, 0.13), c + Vector3(0, 0, 0.13) + d * 0.52, 0.15, L.rp(Color8(78, 84, 91)), 16)
	L.rod(sl, T, c + Vector3(0, 0, 0.13) + d * 0.46, c + Vector3(0, 0, 0.13) + d * 0.62, 0.175, L.rp(BLK), 16)
	disc(sl, T, c + Vector3(0, 0, 0.13) + d * 0.63, d, 0.14, Color8(150, 170, 180), 16)
	for i in 3:
		L.rod(sl, T, c + Vector3(0, 0, 0.13) + d * (0.14 + 0.09 * i), c + Vector3(0, 0, 0.13) + d * (0.17 + 0.09 * i), 0.165, L.rp(DARK), 16)
	# loop aerials with an orange tip on the far nose corner
	var ae := M.part(S, 2)
	for i in 3:
		var ps: Array = []
		var ca := Vector3(3.62, -1.36 + i * 0.09, 3.25)
		for k in 13:
			var t := -PI * 0.5 + TAU * k / 12.0
			ps.append(ca + Vector3(cos(t) * 0.10, cos(t) * 0.03, sin(t) * 0.15))
		pipe(ae, T, ps, 0.012, DARK, 5)
	L.rod(ae, T, Vector3(3.62, -1.27, 3.06), Vector3(3.62, -1.27, 3.46), 0.014, L.rp(DARK), 5)
	ball(ae, T, Vector3(3.62, -1.27, 3.49), Vector3(0.03, 0.03, 0.045), Color8(240, 120, 50), 8, -PI / 2, PI / 2, 4)
	# ---- three sealed roof hatches, no openings
	var h := M.part(S, 2)
	L.cylz(h, T, -1.32, 0.40, 3.70, 3.89, 0.52, L.rp(PODD), 24, {"edge": false})
	L.cylz(h, T, -1.32, 0.40, 3.89, 3.95, 0.47, L.rp(CREAM), 24, {"edge": false}, 0.40)
	L.cylz(h, T, -1.32, 0.40, 3.95, 3.97, 0.17, L.rp(OCHRE), 16, {"edge": false})
	L.bx(h, T, -1.92, -1.72, 0.22, 0.58, 3.80, 3.94, L.rp(OCHRE), Vector3(0.02, 0.02, 0.02))
	pipe(h, T, [Vector3(-1.06, 0.24, 3.93), Vector3(-1.02, 0.24, 4.01), Vector3(-1.02, 0.56, 4.01), Vector3(-1.06, 0.56, 3.93)], 0.02, STEEL, 6)
	for v in [[-3.55, -2.94, -0.10, 1.18], [-2.90, -2.30, -0.10, 1.18], [-0.84, -0.18, -0.10, 1.02]]:
		var zt := 3.84 if v[0] < -1.0 else 3.96
		L.bx(h, T, v[0] - 0.03, v[1] + 0.03, v[2] - 0.03, v[3] + 0.03, 3.55, zt - 0.05, L.rp(BLK))
		L.bx(h, T, v[0], v[1], v[2], v[3], 3.60, zt, L.rp(CREAM), Vector3(0.05, 0.05, 0.05))
		for y: float in [0.12, 0.88]:   # hinges and dogs
			var hx: float = v[0] + 0.02 if v[0] > -3.0 else v[1] - 0.02
			if v[0] > -2.95 and v[0] < -1.0:
				hx = v[1] - 0.02
			elif v[0] < -3.0:
				hx = v[0] + 0.02
			L.rod(h, T, Vector3(hx, y - 0.09, zt - 0.005), Vector3(hx, y + 0.09, zt - 0.005), 0.035, L.rp(OCHRE), 8)
		var mx: float = (v[0] + v[1]) * 0.5
		pipe(h, T, [Vector3(mx, 0.36, zt), Vector3(mx, 0.38, zt + 0.06), Vector3(mx, 0.64, zt + 0.06), Vector3(mx, 0.66, zt)], 0.018, STEEL, 6)
		for x: float in [v[0] + 0.09, v[1] - 0.09]:
			for y: float in [v[2] + 0.09, v[3] - 0.09]:
				bolt(h, T, Vector3(x, y, zt), Z, 0.022)
	var r := M.part(S, 2)
	pipe(r, T, [Vector3(-4.10, 1.15, 3.50), Vector3(-4.12, 1.12, 3.86), Vector3(-3.68, 1.12, 3.98), Vector3(-3.60, 1.12, 3.62)], 0.032, OCHRE, 7)
	pipe(r, T, [Vector3(-4.10, -1.15, 3.50), Vector3(-4.12, -1.12, 3.86), Vector3(-3.68, -1.12, 3.98), Vector3(-3.60, -1.12, 3.62)], 0.032, OCHRE, 7)
	pipe(r, T, [Vector3(-4.12, 1.12, 3.86), Vector3(-4.12, -1.12, 3.86)], 0.032, OCHRE, 7)
	L.bx(r, T, -4.02, -3.62, -0.9, 0.9, 3.50, 3.74, L.rp(TAN), Vector3(0.05, 0.08, 0.05))
	for i in 4:
		L.bx(r, T, -3.98, -3.66, -0.78 + i * 0.42, -0.46 + i * 0.42, 3.74, 3.86, L.rp([BROWN, DARK, PODD, BROWN][i]), Vector3(0.04, 0.04, 0.04))
	# spine plates and hatch on the far half of the deck
	plate(S, T, [Vector3(-3.4, -0.35, 3.72), Vector3(-2.2, -0.35, 3.80), Vector3(-2.2, -1.30, 3.80), Vector3(-3.4, -1.25, 3.72)], 0.10, CREAM.darkened(0.08), hd, Z)
	plate(S, T, [Vector3(-2.1, -0.20, 3.84), Vector3(-1.3, -0.20, 3.88), Vector3(-1.3, -1.32, 3.88), Vector3(-2.1, -1.30, 3.84)], 0.10, CREAM, hd, Z)
	plate(S, T, [Vector3(-2.2, 1.34, 3.78), Vector3(-1.75, 1.34, 3.82), Vector3(-1.75, 0.2, 3.86), Vector3(-2.2, 0.2, 3.84)], 0.08, CREAM, hd, Z)
	if hd:
		for i in 5:
			M.dpoly(r, T, [Vector3(-3.2 + i * 0.18, -0.5, 3.80), Vector3(-3.1 + i * 0.18, -0.5, 3.81), Vector3(-3.1 + i * 0.18, -1.1, 3.81), Vector3(-3.2 + i * 0.18, -1.1, 3.80)], BLK, Z)
	if hd:
		var dk := M.part(S, 2)
		for x: float in [-3.85, -3.15, -2.25, -1.70, -0.95]:
			for k: float in [-1.0, 1.0]:
				M.dline(dk, T, roof(x, k * 1.40, 0.012), roof(x, k * 1.20, 0.012), TAN.darkened(0.4), Z)
		for k: float in [-1.0, 1.0]:
			for i in 14:
				bolt(dk, T, roof(-3.95 + i * 0.30, k * 1.38, 0.004), Z, 0.018)
			for x: float in [-1.15, -0.10]:   # grab handles
				pipe(dk, T, [roof(x, k * 1.30, 0.0), roof(x, k * 1.30, 0.10), roof(x + 0.34, k * 1.30, 0.10), roof(x + 0.34, k * 1.30, 0.0)], 0.018, DARK, 6)
		for v in [[-0.92, -0.72, 0.66, 0.46], [-0.02, -1.05, 0.30, 0.22]]:   # access hatches
			L.bx(dk, T, v[0], v[0] + v[2], v[1] - v[3] * 0.5, v[1] + v[3] * 0.5, 3.70, 3.86, L.rp(CREAM.darkened(0.05)), Vector3(0.03, 0.03, 0.03))
			L.rod(dk, T, Vector3(v[0] + 0.10, v[1], 3.89), Vector3(v[0] + v[2] - 0.10, v[1], 3.89), 0.018, L.rp(DARK), 6)
		for i in 22:   # dust lying on the roof
			var x := rng.randf_range(-4.0, 0.0)
			var y := rng.randf_range(-1.35, 1.35)
			var p: Array = []
			var m := rng.randf_range(0.06, 0.22)
			for k in 7:
				p.append(roof(x + cos(TAU * k / 7.0) * m * rng.randf_range(0.6, 1.3), y + sin(TAU * k / 7.0) * m * rng.randf_range(0.4, 0.9), 0.012))
			var dc: Color = CHIP if i % 2 else BROWN
			M.dpoly(dk, T, p, Color(dc.r, dc.g, dc.b, 0.20), Z)
	# tail frame round the loading opening: jambs, lintel, lamps, tow hooks
	var tl := M.part(S, 1)
	var B := Vector3(-1, 0, 0)
	var q := func(y: float, z: float) -> Vector3: return Vector3(-4.65, y, z)
	for s: float in [-1.0, 1.0]:
		M.prism(tl, T, [q.call(s * 0.98, 2.40), q.call(s * 1.08, 2.45), q.call(s * 1.30, 2.72), q.call(s * 1.38, 3.10), q.call(s * 1.17, 3.27), q.call(s * 0.98, 3.27)], Vector3(0.30, 0, 0), L.rp(TAN))
		L.bx(tl, T, -4.65, -1.47, minf(s * 0.98, s * 1.08), maxf(s * 0.98, s * 1.08), 1.45, 2.60, L.rp(DARK))
		L.bx(tl, T, -4.75, -4.62, minf(s * 1.06, s * 1.29), maxf(s * 1.06, s * 1.29), 2.80, 2.97, L.rp(BLK))
		M.dpoly(tl, T, [Vector3(-4.76, s * 1.09, 2.83), Vector3(-4.76, s * 1.26, 2.83), Vector3(-4.76, s * 1.26, 2.94), Vector3(-4.76, s * 1.09, 2.94)], rl(), B)
		pipe(tl, T, [Vector3(-4.5, s * 0.8, 1.50), Vector3(-4.72, s * 0.8, 1.48), Vector3(-4.76, s * 0.8, 1.34), Vector3(-4.62, s * 0.8, 1.26)], 0.045, OCHRE, 7)
		if hd:
			for z: float in [2.55, 3.18]:
				bolt(tl, T, q.call(s * 1.06, z), B, 0.022)
	M.prism(tl, T, [q.call(-1.0, 3.13), q.call(1.0, 3.13), q.call(1.0, 3.27), q.call(-1.0, 3.27)], Vector3(0.30, 0, 0), L.rp(PODD))

## Inward-facing wall: visible from inside the bay only.
static func _wall(pt, T, ps: Array, inward: Vector3, col: Color) -> void:
	var c := Vector3.ZERO
	for p in ps:
		c += p
	M.face(pt, T, ps, c / ps.size() - inward, L.rp(col))

## Troop and cargo bay behind the doors: floor 1.60 m, about 5.2 m long and 1.5 m high.
static func _bay(S, T, hd: bool) -> void:
	var w := M.part(S, 0)
	var Z := Vector3(0, 0, 1)
	var wc := Color8(58, 62, 68)
	_wall(w, T, [Vector3(-4.62, -0.98, 1.60), Vector3(-1.46, -0.98, 1.60), Vector3(-1.46, 0.98, 1.60), Vector3(-4.62, 0.98, 1.60)], Z, DARK.lightened(0.10))
	_wall(w, T, [Vector3(-1.46, -1.66, 1.60), Vector3(0.62, -1.66, 1.60), Vector3(0.62, 1.66, 1.60), Vector3(-1.46, 1.66, 1.60)], Z, DARK.lightened(0.10))
	_wall(w, T, [Vector3(0.62, -1.62, 1.60), Vector3(0.62, 1.62, 1.60), Vector3(0.62, 1.94, 2.66), Vector3(0.62, 1.98, 3.32), Vector3(0.62, 1.50, 3.66), Vector3(0.62, -1.50, 3.66), Vector3(0.62, -1.98, 3.32), Vector3(0.62, -1.94, 2.66)], Vector3(-1, 0, 0), wc)
	for s: float in [-1.0, 1.0]:
		_wall(w, T, [Vector3(-4.62, s * 0.98, 1.60), Vector3(-1.46, s * 0.98, 1.60), Vector3(-1.46, s * 0.98, 3.60), Vector3(-4.62, s * 0.98, 3.25)], Vector3(0, -s, 0), wc)
		_wall(w, T, [Vector3(-1.455, s * 0.98, 1.60), Vector3(-1.455, s * 1.62, 1.60), Vector3(-1.455, s * 1.92, 2.68), Vector3(-1.455, s * 1.98, 3.42), Vector3(-1.455, s * 0.98, 3.70)], Vector3(1, 0, 0), wc)
		# fold-up bench seats with harness backs
		var b := M.part(S, 0)
		L.bx(b, T, -4.10, -1.62, minf(s * 0.55, s * 0.97), maxf(s * 0.55, s * 0.97), 2.00, 2.08, L.rp(OCHRE))
		for i in 5:
			var x := -4.05 + i * 0.49
			L.bx(b, T, x, x + 0.42, minf(s * 0.57, s * 0.95), maxf(s * 0.57, s * 0.95), 2.08, 2.14, L.rp(BROWN), Vector3(0.02, 0.02, 0.02))
			L.bx(b, T, x, x + 0.42, minf(s * 0.88, s * 0.97), maxf(s * 0.88, s * 0.97), 2.18, 2.72, L.rp(BROWN), Vector3(0.02, 0.02, 0.0))
			for d: float in [0.11, 0.31]:
				M.dline(b, T, Vector3(x + d, s * 0.875, 2.2), Vector3(x + d, s * 0.875, 2.7), RED.darkened(0.25), Vector3(0, -s, 0))
			L.rod(b, T, Vector3(x + 0.05, s * 0.6, 1.60), Vector3(x + 0.05, s * 0.6, 2.0), 0.02, L.rp(STEEL), 6)
		L.rod(b, T, Vector3(-4.4, s * 0.93, 3.08), Vector3(-1.5, s * 0.93, 3.36), 0.03, L.rp(Color8(240, 244, 246)), 6)   # light strip
	if hd:
		var X := Vector3(-1, 0, 0)
		for i in 9:   # cargo rails and tie-downs
			M.dline(w, T, Vector3(-4.6, -0.48 + i * 0.12, 1.606), Vector3(0.6, -0.48 + i * 0.12, 1.606), OCHRE if i % 4 == 0 else BLK, Z)
		for i in 10:
			for y: float in [-0.42, 0.42]:
				disc(w, T, Vector3(-4.3 + i * 0.5, y, 1.608), Z, 0.045, STEEL, 10)
				disc(w, T, Vector3(-4.3 + i * 0.5, y, 1.612), Z, 0.025, BLK, 8)
		for v in [[-0.45, 2.1, 0.45, 3.2], [-1.3, 2.3, -0.7, 3.0], [0.7, 2.3, 1.3, 3.0]]:   # bulkhead: cab door, equipment panels
			var ps := [Vector3(0.61, v[0], v[1]), Vector3(0.61, v[2], v[1]), Vector3(0.61, v[2], v[3]), Vector3(0.61, v[0], v[3])]
			M.dpoly(w, T, ps, DARK, X)
			pline(w, T, ps + [ps[0]], X, OCHRE, 0.006)
		for k in 4:
			disc(w, T, Vector3(0.60, 0.85 + k * 0.12, 2.8), X, 0.025, Color8(120, 200, 150) if k < 3 else RED, 8)

## Two flank doors on one side. o 0 = shut and flush, 1 = open. The leaves are the hull's own armour panels, hinged on the outer edges.
static func _doors(S, T, s: float, o: float, hd: bool) -> void:
	var ang := deg_to_rad(96.0) * o
	for lf in 2:
		var x0 := -1.435 if lf == 0 else -0.405
		var x1 := -0.425 if lf == 0 else 0.605
		var hx := x0 if lf == 0 else x1
		var hg := Vector3(hx, s * 2.06, 0)
		var D := M.sub(M.sub(T, hg, ang * s * (1.0 if lf == 0 else -1.0)), -hg)
		var c1 := CREAM.darkened(0.06)
		var pu := hplate(S, D, s, x0, x1, 1, 0.0, 1.0, 0.12, c1, hd)
		var ny := Vector3(0, s, 0)
		var lo := func(x: float, t: float, e := 0.0) -> Vector3: return Vector3(x, s * (lerpf(2.03, 1.72, t) + e), lerpf(2.67, 1.63, t))
		var up := Vector3(0, s, -0.3)
		var pl := plate(S, D, [lo.call(x0, 0.0), lo.call(x1, 0.0), lo.call(x1, 1.0), lo.call(x0, 1.0)], 0.10, TAN.lightened(0.03), hd, up, true, 0.5, 1)
		var ln := nrm([lo.call(x0, 0.0), lo.call(x1, 0.0), lo.call(x1, 1.0)])
		if ln.dot(up) < 0.0:
			ln = -ln
		# inner liner with ribs, grab bar and latch
		var li := M.part(S, 1)
		M.prism(li, D, [Vector3(x0 + 0.05, s * 1.93, 2.70), Vector3(x1 - 0.05, s * 1.93, 2.70), Vector3(x1 - 0.05, s * 1.96, 3.34), Vector3(x0 + 0.05, s * 1.96, 3.34)], Vector3(0, -s * 0.06, 0), L.rp(BROWN))
		M.prism(li, D, [Vector3(x0 + 0.05, s * 1.90, 2.62), Vector3(x1 - 0.05, s * 1.90, 2.62), Vector3(x1 - 0.05, s * 1.63, 1.70), Vector3(x0 + 0.05, s * 1.63, 1.70)], Vector3(0, -s * 0.06, 0), L.rp(BROWN))
		var xm := (x0 + x1) * 0.5
		for x: float in [x0 + 0.14, xm, x1 - 0.14]:
			L.beam(li, D, Vector3(x, s * 1.81, 2.60), Vector3(x, s * 1.55, 1.74), 0.05, 0.05, L.rp(OCHRE))
		pipe(li, D, [Vector3(xm - 0.25, s * 1.87, 3.0), Vector3(xm - 0.25, s * 1.79, 3.0), Vector3(xm + 0.25, s * 1.79, 3.0), Vector3(xm + 0.25, s * 1.87, 3.0)], 0.02, STEEL, 6)
		# hinge barrels sunk into the panel gap
		for z: float in [1.80, 2.42, 2.90, 3.24]:
			var y := lerpf(1.72, 2.03, (z - 1.63) / 1.04) if z < 2.67 else 2.06
			L.cylz(li, D, hx, s * y, z - 0.07, z + 0.07, 0.035, L.rp(OCHRE), 10, {"edge": false})
		# outside: gunmetal stripe carried on from the skirt, flush pull, stencils
		var sg := 1.0 if lf == 0 else -1.0
		var g0 := xm - 0.12 * sg
		plate(S, D, [lo.call(g0 - 0.17, 0.10, 0.03), lo.call(g0 + 0.17, 0.10, 0.03), lo.call(g0 + 0.17 + 0.18 * sg, 0.92, 0.03), lo.call(g0 - 0.17 + 0.18 * sg, 0.92, 0.03)], 0.05, OCHRE, hd, up, true, 0.4, 1)
		var px := x1 - 0.20 if lf == 0 else x0 + 0.20   # pulls meet at the centre split
		hq(pu, D, s, px - 0.10, px + 0.10, 1, 0.30, 0.52, BLK, 0.13)
		pipe(pu, D, [hp(s, px - 0.08, 1, 0.41, 0.12), hp(s, px - 0.07, 1, 0.41, 0.15), hp(s, px + 0.07, 1, 0.41, 0.15), hp(s, px + 0.08, 1, 0.41, 0.12)], 0.018, STEEL, 6)
		if hd:
			stencil(pu, D, s, x0 + 0.12, x0 + 0.50, 1, 0.78, 0.045, 2, STEEL, 0.13)
			hq(pu, D, s, xm + 0.10, xm + 0.36, 1, 0.70, 0.84, OCHRE, 0.13)
			pline(pu, D, [hp(s, x0 + 0.05, 1, 0.12, 0.12), hp(s, x1 - 0.05, 1, 0.12, 0.12)], ny, BLK)
			for e: float in [0.10, 0.90]:
				bolt(pl, D, lo.call(xm + 0.30 * sg, e), ln, 0.02)
	if o > 0.02:   # boarding steps slide down from the sill as the doors open
		var st := M.part(S, 1)
		var z1 := lerpf(1.45, 0.42, o)
		for x: float in [-0.80, -0.02]:
			L.beam(st, T, Vector3(x, s * 1.72, 1.52), Vector3(x, s * (1.72 + 0.26 * o), z1), 0.05, 0.07, L.rp(OCHRE))
		for i in 3:
			var u := (i + 1) / 3.0
			L.bx(st, T, -0.80, -0.02, s * (1.72 + 0.26 * o * u) - 0.10, s * (1.72 + 0.26 * o * u) + 0.10, lerpf(1.52, z1, u) - 0.02, lerpf(1.52, z1, u) + 0.02, L.rp(PODD))

## Rear loading ramp, hinged at the floor. o 0 = shut and flush with the tail, 1 = down on the ground with its toe flap unfolded.
static func ramp_ang(a: Dictionary) -> float:
	return asin(clampf((1.55 + f(a, "heave")) / 2.42, 0.05, 0.9)) + f(a, "pitch")

static func _ramp(S, T, o: float, hd: bool, a := {}) -> void:
	var R := M.sub(T, Vector3(-4.66, 0, 1.62), PI, lerpf(PI / 2, -ramp_ang(a), clampf(o / 0.75, 0.0, 1.0)))
	var pt := M.part(S, 1)
	var Z := Vector3(0, 0, 1)
	var W := 0.965
	L.bx(pt, R, 0.0, 1.50, -W, W, -0.10, 0.02, L.rp(TAN))
	L.cylr(pt, R, 0.0, -0.04, -W, W, 0.07, L.rp(OCHRE), 12, {"edge": false})
	for i in 11:   # grip bars on the walking side
		L.bx(pt, R, 0.10 + i * 0.13, 0.13 + i * 0.13, -W + 0.08, W - 0.08, 0.02, 0.035, L.rp(OCHRE))
	# outside face: louvred armour, gunmetal frame, latches
	L.bx(pt, R, 0.86, 1.36, -0.72, 0.72, -0.15, -0.09, L.rp(BLK))
	for i in 6:
		L.bx(pt, R, 0.89 + i * 0.08, 0.93 + i * 0.08, -0.68, 0.68, -0.185, -0.14, L.rp(OCHRE))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, R, 0.10, 0.74, minf(s * 0.08, s * 0.84), maxf(s * 0.08, s * 0.84), -0.15, -0.09, L.rp(CREAM))
		L.bx(pt, R, 0.30, 0.54, minf(s * 0.86, s * 0.95), maxf(s * 0.86, s * 0.95), -0.17, -0.09, L.rp(OCHRE))
		L.bx(pt, R, 1.05, 1.25, minf(s * 0.80, s * 0.93), maxf(s * 0.80, s * 0.93), -0.17, -0.09, L.rp(OCHRE))
		pipe(pt, R, [Vector3(0.62, s * 0.34, -0.14), Vector3(0.62, s * 0.36, -0.21), Vector3(0.62, s * 0.60, -0.21), Vector3(0.62, s * 0.62, -0.14)], 0.02, STEEL, 6)
		if hd:
			for x: float in [0.16, 0.68]:
				for y: float in [0.14, 0.78]:
					bolt(pt, R, Vector3(x, s * y, -0.15), -Z, 0.022)
			M.dline(pt, R, Vector3(0.10, s * 0.84, -0.155), Vector3(0.74, s * 0.84, -0.155), CHIP, -Z)
	# toe flap, folded against the inside until the ramp is most of the way down
	var F := M.sub(R, Vector3(1.50, 0, 0.055), 0.0, lerpf(PI, 0.0, clampf((o - 0.5) / 0.5, 0.0, 1.0)))
	L.bx(pt, F, 0.0, 0.92, -W + 0.06, W - 0.06, -0.06, 0.0, L.rp(DARK), Vector3(0.0, 0, 0))
	for i in 6:
		L.bx(pt, F, 0.10 + i * 0.14, 0.13 + i * 0.14, -W + 0.12, W - 0.12, 0.0, 0.015, L.rp(OCHRE))
	if o > 0.02:   # lift rams from the jambs to the ramp
		for s: float in [-1.0, 1.0]:
			var e := M.wm(R, Vector3(0.80, -s * 0.90, 0.03))
			var b := M.wm(T, Vector3(-4.50, s * 0.93, 2.70))
			var I := M.pose(T.o, 0.0)
			L.rod(pt, I, b, b.lerp(e, 0.55), 0.045, L.rp(DARK), 8)
			L.rod(pt, I, b.lerp(e, 0.5), e, 0.026, L.rp(STEEL), 8)
