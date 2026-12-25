extends RefCounted
## MASTODON for Blackline, 11.5 m. The approved 9 m crawler (desert_vehicle_study/crawler_model.gd, untouched) with 2.5 m more rear section,
## a new troop bay and new weapons. Entry: mastodon(S, T, a).
## Metres: x forward, y right, z up. Uses the game's own mesh kit read-only.
## Keys: hk (2+ = fine detail), tyaw / elev (turret), mis 0..1 (missile boxes up), dgyaw / dgel (door guns), mast 0..1, door, ramp, heave, pitch, roll,
##       light "white" | "red" | "off", mid (true = a third pair of pods), cut {"near": -1 left | 1 right, "front": bool} = opened-up view.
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
const STEEL := Color8(98, 103, 111)
const WHITE := Color8(112, 117, 126)
const YEL := Color8(92, 97, 106)
const RED := Color8(255, 44, 32)
const GLASS := Color8(15, 16, 20)
const CHIP := Color8(108, 113, 122)
const WR := 1.15          # wheel radius
const WY := 2.5           # wheel centre line
const FX := 2.35          # front axle
const RX := -6.05         # rear axle
const MX := -3.12         # optional middle axle
const XT := -7.15         # tail

static var rng := RandomNumberGenerator.new()
static var lamp := 1.0      # headlights 0..1
static var redl := 1.0      # red marker lamps 0..1
const BC := Vector3(-1.85, 0.0, 1.6)   # the sprung body turns about this point

## Paint. Every colour above is an old grey; here it lands on the Blackline armour ramp (blackline_model.gd PL): same black, same bright edges.
static var shade := 0.66      # 0.66 outside; a little lighter inside so black robots still show
static func rp(c: Color) -> Array:
	var b := Vector3(c.r, c.g, c.b) * 255.0 * shade
	var o: Array = []
	for m: float in ([0.36, 0.66, 1.0, 1.43, 2.0, 3.6] if b.y < 75.0 else [0.40, 0.68, 1.0, 1.36, 1.72, 2.2]):
		var v := b * m
		var k := minf(1.0, 206.0 / maxf(v.y, 1.0))
		o.append(Color8(int(v.x * k * 0.97), int(v.y * k), int(minf(255.0, v.z * k * 1.03))))
	return o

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
## Motion only: how far wheel (x, s) stands above the ground it is drawn on. a.g = [front left, front right, rear left, rear right]; missing = 0.
static func lift(a: Dictionary, x: float, s: float) -> Vector3:
	if not a.has("g"):
		return Vector3.ZERO
	return Vector3(0, 0, float(a.g[(0 if x > 0.0 else 2) + (0 if s < 0.0 else 1)]))


# ---------------------------------------------------------------- hull sections: x, then 4 (y, z): belly edge, chine, shoulder, roof edge
const ST := [
	[-7.15, [1.05, 2.45, 1.30, 2.72, 1.38, 3.10, 1.15, 3.28]],
	[-6.75, [1.15, 2.10, 1.60, 2.50, 1.68, 3.30, 1.36, 3.50]],
	[-5.65, [1.15, 2.00, 1.70, 2.42, 1.80, 3.42, 1.45, 3.64]],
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
		if rng.randf() < den * 0.55:
			var p := a.lerp(b, x / ln)
			var q := a.lerp(b, minf(1.0, (x + l) / ln))
			var m := p.lerp(q, rng.randf_range(0.25, 0.75))
			M.dpoly(pt, T, [p + n * 0.009, q + n * 0.009, m + d * w * 0.6 * rng.randf_range(0.35, 1.0) + n * 0.009], col.darkened(rng.randf_range(0.05, 0.5)), n)
		x += l + rng.randf_range(0.0, 0.08)

static func pline(pt, T, ps: Array, n: Vector3, col: Color, e := 0.008) -> void:
	for i in ps.size() - 1:
		M.dline(pt, T, ps[i] + n * e, ps[i + 1] + n * e, col, n)

static func pipe(pt, T, ps: Array, r: float, col: Color, n := 6) -> void:
	for i in ps.size() - 1:
		L.rod(pt, T, ps[i], ps[i + 1], r, rp(col), n)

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

## Row of small rivets from a to b.
static func rivets(pt, T, a: Vector3, b: Vector3, n: Vector3, gap := 0.115, r := 0.011) -> void:
	var k := int(a.distance_to(b) / gap)
	var u := (b - a).normalized() * r
	var v := u.cross(n)
	for i in k:
		var c := a.lerp(b, (i + 0.5) / k) + n * 0.010
		M.dpoly(pt, T, [c - u - v, c + u - v, c + u + v, c - u + v], CHIP.darkened(0.12), n)

## Red light strip on hull strip j, from x0 to x1 at height u.
static func hs(pt, T, s: float, x0: float, x1: float, j: int, u: float, e: float, w := 0.035, glow := 0.09) -> void:
	K.strip(pt, T, hp(s, x0, j, u, e), hp(s, x1, j, u, e), w, hn(s, (x0 + x1) * 0.5, j), glow)

## Flat plate: polygon pts, th thick behind the face, worn rim, corner bolts. up picks the outer side.
static func plate(S, T, pts: Array, th: float, col: Color, hd: bool, up: Vector3, bolts := true, den := 0.5, dt := 0) -> Dictionary:
	var pt := M.part(S, 1)
	var n := nrm(pts)
	if n.dot(up) < 0.0:
		n = -n
	M.prism(pt, T, pts, -n * th, rp(col), {"dt": dt})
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
				var p0 := a.lerp(c, minf(0.4, 0.075 / maxf(a.distance_to(c), 0.01)))
				var p1 := b.lerp(c, minf(0.4, 0.075 / maxf(b.distance_to(c), 0.01)))
				rivets(pt, T, p0, p1, n)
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
	if col.r < col.b + 0.15:      # greys sit in the black paint, red stays bright
		col = Color(col.r * 0.60, col.g * 0.60, col.b * 0.61, col.a)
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
			M.face(pt, T, q, c, rp(col), {"edge": false})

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
			M.face(pt, T, [c0 * p.x + a, c1 * p.x + a, c1 * q.x + b, c0 * q.x + b], ref, rp(col), {"edge": false})

static func pol(deg: float, r: float, y: float) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)) * r, y, sin(deg_to_rad(deg)) * r)

## Faceted band round the wheel through angles degs, between radii r0 and r1, y0..y1. lin = lining colour.
static func arc(pt, T, degs: Array, r0: float, r1: float, y0: float, y1: float, col: Color, lin: Color, edge := true) -> void:
	for i in degs.size() - 1:
		var a: float = degs[i]
		var b: float = degs[i + 1]
		var c := pol((a + b) * 0.5, (r0 + r1) * 0.5, (y0 + y1) * 0.5)
		var o := {"edge": edge}
		M.face(pt, T, [pol(a, r1, y0), pol(b, r1, y0), pol(b, r1, y1), pol(a, r1, y1)], c, rp(col), o)
		M.face(pt, T, [pol(a, r0, y0), pol(b, r0, y0), pol(b, r0, y1), pol(a, r0, y1)], c, rp(lin), {"edge": edge, "dt": 1})
		for y: float in [y0, y1]:
			M.face(pt, T, [pol(a, r0, y), pol(b, r0, y), pol(b, r1, y), pol(a, r1, y)], c, rp(col), {"edge": false})
		if i == 0:
			M.face(pt, T, [pol(a, r0, y0), pol(a, r1, y0), pol(a, r1, y1), pol(a, r0, y1)], c, rp(lin), {"edge": edge, "dt": 1})
		if i == degs.size() - 2:
			M.face(pt, T, [pol(b, r0, y0), pol(b, r1, y0), pol(b, r1, y1), pol(b, r0, y1)], c, rp(col), o)

static func spring(S, T, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var pt := M.part(S, 0)
	var d := (b - a).normalized()
	L.rod(pt, T, a, b, r * 0.5, rp(DARK), 8)
	for i in 8:
		var c := a.lerp(b, 0.12 + 0.105 * i)
		L.rod(pt, T, c - d * 0.03, c + d * 0.03, r, rp(col if i % 2 == 0 else col.lightened(0.12)), 12)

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
			M.prism(tr, Tw, top, -pol(mid, 0.1, 0.0), rp(g))
			if hd:
				var n := pol(mid, 1.0, 0.0)
				M.dline(tr, Tw, pol(a0 + 7, 1.143, lerpf(y0, y1, 0.2)) + n * 0.004, pol(a0 + 7, 1.143, lerpf(y0, y1, 0.75)) + n * 0.004, TYRE.darkened(0.45), n)
				if (i * 5 + b) % 3 == 0:   # dust rubbed into the slabs
					M.dpoly(tr, Tw, [pol(a0 + 3, 1.15, lerpf(y0, y1, 0.15)) + n * 0.004, pol(a0 + 3, 1.15, lerpf(y0, y1, 0.7)) + n * 0.004, pol(a0 + 8, 1.142, lerpf(y0, y1, 0.5)) + n * 0.004], Color(0.20, 0.21, 0.23, 0.30), n)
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
		M.face(sh, Tw, [d0 * hole + ny * yo, d1 * hole + ny * yo, d1 * r1 + ny * yo, d0 * r0 + ny * yo], ref, rp(POD), {"edge": false})
		M.face(sh, Tw, [d0 * r0 + ny * yo, d1 * r1 + ny * yo, d1 * r1 + ny * 0.62, d0 * r0 + ny * 0.62], ref, rp(POD), {"edge": false})
		# tunnel wall, seen from inside
		M.face(sh, Tw, [d0 * hole + ny * yo, d1 * hole + ny * yo, d1 * hole + ny * 0.34, d0 * hole + ny * 0.34], (d0 + d1) * 0.8 + ny * 0.55, rp(COPPER.darkened(0.15)), {"edge": false})
		if hd:
			M.dline(sh, Tw, d0 * (r0 - 0.012) + ny * (yo + 0.006), d1 * (r1 - 0.012) + ny * (yo + 0.006), WHITE if (sin((t0 + t1) * 0.5) > 0.1) else POD.darkened(0.3), ny)
	var rg := M.part(S, 1)
	lathe(rg, Tw, [Vector2(0.67, 0.77), Vector2(0.655, 0.85), Vector2(0.60, 0.88)], s, 0.62, 0.78, 44, TAN)
	lathe(rg, Tw, [Vector2(0.60, 0.88), Vector2(0.555, 0.84), Vector2(0.545, 0.70)], s, 0.70, 0.74, 44, STEEL)
	# hub inside the opening
	L.cylr(rg, Tw, 0, 0, s * 0.30, s * 0.36, 0.55, rp(BROWN.darkened(0.35)), 32, {"edge": false})
	ball(rg, Tw, Vector3(-0.05, s * 0.36, -0.02), Vector3(0.34, 0.20, 0.34), PODD.darkened(0.15), 18)
	for i in 5:
		var t := TAU * i / 5.0 + 0.5 + spin
		var p := Vector3(cos(t) * 0.36, s * 0.36, sin(t) * 0.36)
		L.rod(rg, Tw, p, p + ny * 0.13, 0.07, rp(DARK), 10)
		L.rod(rg, Tw, p + ny * 0.10, p + ny * 0.16, 0.035, rp(STEEL), 8)
		L.beam(rg, Tw, Vector3(0, s * 0.42, 0), Vector3(cos(t) * 0.52, s * 0.42, sin(t) * 0.52), 0.06, 0.06, rp(COPPER.darkened(0.3)))
	L.cylr(rg, Tw, -0.05, -0.02, s * 0.54, s * 0.60, 0.09, rp(DARK), 14, {"edge": false})
	disc(rg, Tw, Vector3(-0.05, s * 0.606, -0.02), ny, 0.045, rl(), 12)
	if hd:
		for i in 8:   # clips on the ring
			var t := TAU * i / 8.0 + 0.2
			var p := Vector3(cos(t) * 0.615, s * 0.88, sin(t) * 0.615)
			L.rod(rg, Tw, p * Vector3(0.93, 1, 0.93), p * Vector3(1.06, 1, 1.06), 0.026, rp(WHITE if i % 2 == 0 else DARK), 6)
		# shell furniture: twin slots, oval ports, joints, stencils, rubbed patches, bolts
		var y := s * yo
		for x: float in [-0.42, -0.27]:
			M.dpoly(sh, Tw, [Vector3(x, y + s * 0.01, 0.98), Vector3(x + 0.08, y + s * 0.01, 0.98), Vector3(x + 0.08, y + s * 0.01, 1.28), Vector3(x, y + s * 0.01, 1.28)], BLK, ny)
			M.dline(sh, Tw, Vector3(x + 0.09, y + s * 0.012, 0.97), Vector3(x + 0.09, y + s * 0.012, 1.28), WHITE, ny)
		K.strip(sh, Tw, Vector3(-0.98, y, 0.86), Vector3(-0.62, y, 1.24), 0.035, ny, 0.09)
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
			var pc: Color = [Color(0.26, 0.27, 0.30), Color(0.05, 0.05, 0.06), Color(0.20, 0.21, 0.24)][i % 3]
			M.dpoly(sh, Tw, p, Color(pc.r, pc.g, pc.b, 0.26), ny)
	# drive and brake unit on the front of the tyre
	var Tu := M.sub(Tw, Vector3.ZERO, 0.0, deg_to_rad(20.0))
	var un := M.part(S, 1)
	var X := Vector3(1, 0, 0)
	L.bx(un, Tu, 1.02, 1.46, -0.34, 0.34, -0.22, 0.30, rp(DARK.lightened(0.08)), Vector3(0.14, 0, 0.07))
	L.bx(un, Tu, 1.02, 1.36, -0.46, -0.34, -0.20, 0.20, rp(PODD), Vector3(0.12, 0, 0.0))
	L.bx(un, Tu, 1.02, 1.36, 0.34, 0.46, -0.20, 0.20, rp(PODD), Vector3(0.12, 0, 0.0))
	ball(un, Tu, Vector3(1.34, s * 0.02, 0.30), Vector3(0.055, 0.055, 0.075), rl(), 10)
	L.cylz(un, Tu, 1.34, s * 0.02, 0.24, 0.29, 0.07, rp(COPPER.darkened(0.2)), 10, {"edge": false})
	if hd:
		var fc := func(y: float, z: float, e: float) -> Vector3: return Vector3(1.46 - 0.14 * (z + 0.22) / 0.52 + e, y, z)
		M.dpoly(un, Tu, [fc.call(-0.17, 0.05, 0.012), fc.call(0.17, 0.05, 0.012), fc.call(0.17, 0.17, 0.012), fc.call(-0.17, 0.17, 0.012)], STEEL.darkened(0.58), X)
		for r in 4:
			M.dline(un, Tu, fc.call(-0.17, -0.02 - r * 0.045, 0.01), fc.call(0.17, -0.02 - r * 0.045, 0.01), Color8(70, 73, 80), X)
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
			L.bx(gd, Tw, p.x - 0.03, p.x + 0.04, p.y - 0.065, p.y + 0.065, p.z - 0.04, p.z + 0.04, rp(COPPER.darkened(0.1) if i < 2 else BROWN.darkened(0.25)))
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
	L.cylr(ih, Tw, 0, 0, -s * 0.36, iy, 0.70, rp(BLK), 32, {"edge": false})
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
			M.face(ih, Tw, [g0 + yy, g1 + yy, h1 + yy, h0 + yy], rf, rp(OCHRE.darkened(0.12)), {"edge": false})
			M.face(ih, Tw, [h0 + yy, h1 + yy, h1 + yi, h0 + yi], rf, rp(OCHRE.darkened(0.12)), {"edge": false})
			M.face(ih, Tw, [g0 + yy, g1 + yy, g1 + yi, g0 + yi], (g0 + g1) * 0.8 - ny * 0.6, rp(BROWN), {"edge": false})
		if hd:
			bolt(ih, Tw, Vector3(cos(t0) * 0.6, -s * 0.68, sin(t0) * 0.6), -ny, 0.028)
			M.dline(ih, Tw, Vector3(cos(t0) * 0.71, -s * 0.686, sin(t0) * 0.71), Vector3(cos(t1) * 0.71, -s * 0.686, sin(t1) * 0.71), CHIP, -ny)
	for i in 3:
		L.bx(ih, Tw, -0.2 + i * 0.14, -0.13 + i * 0.14, minf(iy, -s * 0.60), maxf(iy, -s * 0.60), -0.24, 0.24, rp(COPPER if i == 1 else STEEL.darkened(0.3)))
	if hd:
		hose(ih, Tw, [Vector3(-0.62, iy, -0.4), Vector3(-0.2, -s * 0.60, -0.72), Vector3(0.34, -s * 0.60, -0.68), Vector3(0.70, iy, -0.30)], 0.03, DARK.lightened(0.2))

# ---------------------------------------------------------------- crew
# ---------------------------------------------------------------- turret
# ---------------------------------------------------------------- vehicle
## Burnt out: every colour goes to soot and rust.
static func _char(S, b: float) -> void:
	var memo := {}
	for p in S:
		for fc in p.f:
			var key: Color = fc.rp[2]
			if not memo.has(key):
				var lum := key.get_luminance()
				var c := Color(0.13, 0.115, 0.105).lerp(Color(0.30, 0.20, 0.14), clampf(lum * 1.1, 0.0, 1.0))
				memo[key] = rp(key.lerp(c, b))
			fc.rp = memo[key]
		for d in p.dec:
			var k: Color = d.col
			var c2 := k.lerp(Color(0.10, 0.09, 0.085), b * 0.8)
			d.col = Color(c2.r, c2.g, c2.b, k.a)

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
	disc(pt, T, o + n * 0.004, n, 0.145, Color8(34, 36, 41), 24, 0.265)
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	M.dpoly(pt, T, [o + n * 0.008 + X * -0.06 + Z * 0.20, o + n * 0.008 + X * 0.05 + Z * 0.14, o + n * 0.008 + X * 0.08 - Z * 0.08, o + n * 0.008 + X * 0.0 - Z * 0.21, o + n * 0.008 + X * -0.09 - Z * 0.03], WHITE, n)
	M.dpoly(pt, T, [o + n * 0.012 + X * -0.02 + Z * 0.08, o + n * 0.012 + X * 0.05 + Z * 0.02, o + n * 0.012 + X * 0.01 - Z * 0.12], GLASS, n)

## Point on the sloping nose face: v across (metres, right +), z height, e proud.
static func np(y: float, z: float, e := 0.0) -> Vector3:
	return Vector3(3.92 + (3.02 - z) * 0.22 + e, y, z)

static func _nose(S, T, hd: bool) -> void:
	var X := Vector3(1, 0, 0.21).normalized()
	var fc := Color8(52, 55, 60)
	var pt := M.part(S, 1)
	# solid nose block, upper face, cheeks swept back to the shoulder band
	M.prism(pt, T, [np(-1.36, 3.02), np(1.36, 3.02), np(1.44, 2.60), np(1.20, 2.24), np(-1.20, 2.24), np(-1.44, 2.60)], Vector3(-0.55, 0, 0), rp(fc), {"dt": 1})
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
		M.prism(lp, T, [np(s * 0.66, 2.95, 0.03), np(s * 0.16, 2.90, 0.03), np(s * 0.16, 2.76, 0.03), np(s * 0.42, 2.74, 0.03), np(s * 0.58, 2.81, 0.03)], Vector3(-0.05, 0, 0), rp(BLK))
		M.dpoly(lp, T, [np(s * 0.58, 2.915, 0.042), np(s * 0.20, 2.875, 0.042), np(s * 0.20, 2.80, 0.042), np(s * 0.40, 2.79, 0.042), np(s * 0.52, 2.83, 0.042)], Color8(40, 10, 9).lerp(Color8(150, 22, 16), lamp), X)
		M.dpoly(lp, T, [np(s * 0.54, 2.905, 0.048), np(s * 0.24, 2.87, 0.048), np(s * 0.24, 2.835, 0.048), np(s * 0.46, 2.85, 0.048)], Color8(60, 14, 12).lerp(RED, lamp), X)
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
	var ec := np(0.0, 2.84, 0.0)      # the eye: hooded drum with one big red lens, like the robots and the dropship
	L.rod(lp, T, ec - X * 0.05, ec + X * 0.13, 0.135, rp(DARK), 20)
	L.rod(lp, T, ec + X * 0.10, ec + X * 0.15, 0.115, rp(PODD), 20)
	disc(lp, T, ec + X * 0.152, X, 0.098, BLK, 20)
	disc(lp, T, ec + X * 0.156, X, 0.068, rl(), 18)
	disc(lp, T, ec + X * 0.160 + Vector3(0, 0.015, 0.018), X, 0.026, Color8(70, 20, 16).lerp(B.HOT, redl), 12)
	disc(lp, T, ec + X * 0.166, X, 0.20, Color(1.0, 0.12, 0.07, 0.13 * redl), 20)
	for s: float in [-1.0, 1.0]:
		K.strip(lp, T, np(s * 0.70, 2.985, 0.0), np(s * 1.18, 2.985, 0.0), 0.030, X, 0.09)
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
			M.face(li, T, q, np((v0 + v1) * 0.65, 2.36, -0.5), rp(Color8(30, 31, 34)), {"edge": false})
	if hd:
		for off: float in [0.30, 0.52, 0.72]:   # sheen along the moulding
			for i in N - 4:
				var v0 := -0.86 + 1.72 * i / (N - 4)
				var v1 := -0.86 + 1.72 * (i + 1) / (N - 4)
				M.dline(li, T, np(v0 * 1.30, lerpf(tp.call(v0), bt.call(v0), off), 0.02 + 0.17 * sin(PI * off)), np(v1 * 1.30, lerpf(tp.call(v1), bt.call(v1), off), 0.02 + 0.17 * sin(PI * off)), Color8(66, 69, 76) if off < 0.4 else Color8(26, 27, 30), X)
		for i in 5:
			disc(li, T, np(-0.24 + i * 0.12, 2.47, 0.155), X, 0.026, COPPER if i % 2 == 0 else TAN, 8)
	# chin: ochre box under the lip with hexagon badge and three slots
	var ch := M.part(S, 1)
	var g := func(y: float, z: float, e := 0.0) -> Vector3: return Vector3(4.10 - (2.16 - z) * 0.38 + e, y, z)
	M.prism(ch, T, [g.call(-1.12, 2.20), g.call(1.12, 2.20), g.call(1.16, 1.98), g.call(0.98, 1.52), g.call(-0.92, 1.52), g.call(-1.16, 1.98)], Vector3(-0.72, 0, 0), rp(OCHRE.lightened(0.04)), {"dt": 1})
	L.bx(ch, T, 3.70, 4.14, 0.42, 1.12, 2.16, 2.22, rp(PODD))
	L.bx(ch, T, 3.70, 4.14, -1.12, -0.42, 2.16, 2.22, rp(PODD))
	var Xc := Vector3(1, 0, -0.38).normalized()
	for i in 3:
		var y := 0.06 - i * 0.27
		var o := [g.call(y + 0.075, 2.02, 0.012), g.call(y - 0.075, 2.02, 0.012), g.call(y - 0.095, 1.95, 0.012), g.call(y - 0.095, 1.70, 0.012), g.call(y - 0.05, 1.64, 0.012), g.call(y + 0.075, 1.64, 0.012)]
		M.dpoly(ch, T, o, BLK, Xc)
		if hd:
			pline(ch, T, o + [o[0]], Xc, CHIP, 0.004)
			M.dline(ch, T, g.call(y - 0.02, 1.98, 0.02), g.call(y - 0.02, 1.68, 0.02), Color8(60, 63, 70), Xc)
	if hd:
		var hx: Array = []
		for i in 6:
			hx.append(g.call(0.68 + cos(TAU * i / 6.0) * 0.33, 1.84 + sin(TAU * i / 6.0) * 0.28, 0.012))
		M.dpoly(ch, T, hx, OCHRE.darkened(0.45), Xc)
		pline(ch, T, hx + [hx[0]], Xc, YEL, 0.004)
		var rr: Array = []
		var r2: Array = []
		for i in 16:   # rounded rectangle badge
			var t := TAU * i / 16.0
			var cx := 0.10 * signf(cos(t)) if absf(cos(t)) > 0.01 else 0.0
			rr.append(g.call(0.68 + cx + cos(t) * 0.075, 1.84 + sin(t) * 0.085, 0.02))
			r2.append(g.call(0.68 + cx + cos(t) * 0.045, 1.84 + sin(t) * 0.052, 0.026))
		M.dpoly(ch, T, rr, Color8(92, 97, 106), Xc)
		M.dpoly(ch, T, r2, OCHRE.darkened(0.5), Xc)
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
		L.rod(ch, T, Vector3(3.62, s * 1.30, 2.10), Vector3(3.98, s * 1.36, 2.12), 0.17, rp(DARK), 16)
		L.rod(ch, T, Vector3(3.96, s * 1.357, 2.119), Vector3(4.01, s * 1.365, 2.121), 0.12, rp(STEEL.darkened(0.35)), 14)

## Inward-facing wall: visible from inside the bay only.
static func _wall(pt, T, ps: Array, inward: Vector3, col: Color) -> void:
	var c := Vector3.ZERO
	for p in ps:
		c += p
	M.face(pt, T, ps, c / ps.size() - inward, rp(col))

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
		M.prism(li, D, [Vector3(x0 + 0.05, s * 1.93, 2.70), Vector3(x1 - 0.05, s * 1.93, 2.70), Vector3(x1 - 0.05, s * 1.96, 3.34), Vector3(x0 + 0.05, s * 1.96, 3.34)], Vector3(0, -s * 0.06, 0), rp(BROWN))
		M.prism(li, D, [Vector3(x0 + 0.05, s * 1.90, 2.62), Vector3(x1 - 0.05, s * 1.90, 2.62), Vector3(x1 - 0.05, s * 1.63, 1.70), Vector3(x0 + 0.05, s * 1.63, 1.70)], Vector3(0, -s * 0.06, 0), rp(BROWN))
		var xm := (x0 + x1) * 0.5
		for x: float in [x0 + 0.14, xm, x1 - 0.14]:
			L.beam(li, D, Vector3(x, s * 1.81, 2.60), Vector3(x, s * 1.55, 1.74), 0.05, 0.05, rp(OCHRE))
		pipe(li, D, [Vector3(xm - 0.25, s * 1.87, 3.0), Vector3(xm - 0.25, s * 1.79, 3.0), Vector3(xm + 0.25, s * 1.79, 3.0), Vector3(xm + 0.25, s * 1.87, 3.0)], 0.02, STEEL, 6)
		# hinge barrels sunk into the panel gap
		for z: float in [1.80, 2.42, 2.90, 3.24]:
			var y := lerpf(1.72, 2.03, (z - 1.63) / 1.04) if z < 2.67 else 2.06
			L.cylz(li, D, hx, s * y, z - 0.07, z + 0.07, 0.035, rp(OCHRE), 10, {"edge": false})
		# outside: gunmetal stripe carried on from the skirt, flush pull, stencils
		var sg := 1.0 if lf == 0 else -1.0
		var g0 := xm - 0.12 * sg
		plate(S, D, [lo.call(g0 - 0.17, 0.10, 0.03), lo.call(g0 + 0.17, 0.10, 0.03), lo.call(g0 + 0.17 + 0.18 * sg, 0.92, 0.03), lo.call(g0 - 0.17 + 0.18 * sg, 0.92, 0.03)], 0.05, OCHRE, hd, up, true, 0.4, 1)
		var px := x1 - 0.20 if lf == 0 else x0 + 0.20   # pulls meet at the centre split
		hq(pu, D, s, px - 0.10, px + 0.10, 1, 0.30, 0.52, BLK, 0.13)
		pipe(pu, D, [hp(s, px - 0.08, 1, 0.41, 0.12), hp(s, px - 0.07, 1, 0.41, 0.15), hp(s, px + 0.07, 1, 0.41, 0.15), hp(s, px + 0.08, 1, 0.41, 0.12)], 0.018, STEEL, 6)
		if hd:
			stencil(pu, D, s, x0 + 0.12, x0 + 0.50, 1, 0.78, 0.045, 2, STEEL, 0.13)
			K.strip(pu, D, hp(s, xm - 0.36 * sg, 1, 0.24, 0.12), hp(s, xm - 0.36 * sg, 1, 0.62, 0.12), 0.035, ny, 0.09)
			hq(pu, D, s, xm + 0.10, xm + 0.36, 1, 0.70, 0.84, OCHRE.darkened(0.35), 0.13)
			pline(pu, D, [hp(s, x0 + 0.05, 1, 0.12, 0.12), hp(s, x1 - 0.05, 1, 0.12, 0.12)], ny, BLK)
			for e: float in [0.10, 0.90]:
				bolt(pl, D, lo.call(xm + 0.30 * sg, e), ln, 0.02)
	if o > 0.02:   # boarding steps slide down from the sill as the doors open
		var st := M.part(S, 1)
		var z1 := lerpf(1.45, 0.42, o)
		for x: float in [-0.80, -0.02]:
			L.beam(st, T, Vector3(x, s * 1.72, 1.52), Vector3(x, s * (1.72 + 0.26 * o), z1), 0.05, 0.07, rp(OCHRE))
		for i in 3:
			var u := (i + 1) / 3.0
			L.bx(st, T, -0.80, -0.02, s * (1.72 + 0.26 * o * u) - 0.10, s * (1.72 + 0.26 * o * u) + 0.10, lerpf(1.52, z1, u) - 0.02, lerpf(1.52, z1, u) + 0.02, rp(PODD))

## Rear loading ramp, hinged at the floor. o 0 = shut and flush with the tail, 1 = down on the ground with its toe flap unfolded.
static func ramp_ang(a: Dictionary) -> float:
	return asin(clampf((1.55 + f(a, "heave")) / 2.42, 0.05, 0.9)) + f(a, "pitch")

static func _ramp(S, T, o: float, hd: bool, a := {}) -> void:
	var R := M.sub(T, Vector3(XT - 0.01, 0, 1.62), PI, lerpf(PI / 2, -ramp_ang(a), clampf(o / 0.75, 0.0, 1.0)))
	var pt := M.part(S, 1)
	var Z := Vector3(0, 0, 1)
	var W := 0.965
	L.bx(pt, R, 0.0, 1.50, -W, W, -0.10, 0.02, rp(TAN))
	L.cylr(pt, R, 0.0, -0.04, -W, W, 0.07, rp(OCHRE), 12, {"edge": false})
	for i in 11:   # grip bars on the walking side
		L.bx(pt, R, 0.10 + i * 0.13, 0.13 + i * 0.13, -W + 0.08, W - 0.08, 0.02, 0.035, rp(OCHRE))
	# outside face: louvred armour, gunmetal frame, latches
	L.bx(pt, R, 0.86, 1.36, -0.72, 0.72, -0.15, -0.09, rp(BLK))
	for i in 6:
		L.bx(pt, R, 0.89 + i * 0.08, 0.93 + i * 0.08, -0.68, 0.68, -0.185, -0.14, rp(OCHRE))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, R, 0.10, 0.74, minf(s * 0.08, s * 0.84), maxf(s * 0.08, s * 0.84), -0.15, -0.09, rp(CREAM))
		L.bx(pt, R, 0.30, 0.54, minf(s * 0.86, s * 0.95), maxf(s * 0.86, s * 0.95), -0.17, -0.09, rp(OCHRE))
		L.bx(pt, R, 1.05, 1.25, minf(s * 0.80, s * 0.93), maxf(s * 0.80, s * 0.93), -0.17, -0.09, rp(OCHRE))
		pipe(pt, R, [Vector3(0.62, s * 0.34, -0.14), Vector3(0.62, s * 0.36, -0.21), Vector3(0.62, s * 0.60, -0.21), Vector3(0.62, s * 0.62, -0.14)], 0.02, STEEL, 6)
		if hd:
			for x: float in [0.16, 0.68]:
				for y: float in [0.14, 0.78]:
					bolt(pt, R, Vector3(x, s * y, -0.15), -Z, 0.022)
			M.dline(pt, R, Vector3(0.10, s * 0.84, -0.155), Vector3(0.74, s * 0.84, -0.155), CHIP, -Z)
	# toe flap, folded against the inside until the ramp is most of the way down
	var F := M.sub(R, Vector3(1.50, 0, 0.055), 0.0, lerpf(PI, 0.0, clampf((o - 0.5) / 0.5, 0.0, 1.0)))
	L.bx(pt, F, 0.0, 0.92, -W + 0.06, W - 0.06, -0.06, 0.0, rp(DARK), Vector3(0.0, 0, 0))
	for i in 6:
		L.bx(pt, F, 0.10 + i * 0.14, 0.13 + i * 0.14, -W + 0.12, W - 0.12, 0.0, 0.015, rp(OCHRE))
	if o > 0.02:   # lift rams from the jambs to the ramp
		for s: float in [-1.0, 1.0]:
			var e := M.wm(R, Vector3(0.80, -s * 0.90, 0.03))
			var b := M.wm(T, Vector3(XT + 0.15, s * 0.93, 2.70))
			var I := M.pose(T.o, 0.0)
			L.rod(pt, I, b, b.lerp(e, 0.55), 0.045, rp(DARK), 8)
			L.rod(pt, I, b.lerp(e, 0.5), e, 0.026, rp(STEEL), 8)

# ================================================================ new for the 11.5 m Blackline version
const B = preload("blackline_model.gd")
const G = preload("gear.gd")
const H = preload("breaker_gun.gd")
const K = preload("veh_kit.gd")
const TC := Vector3(0.92, 0.0, 4.15)      # turret ring centre, on the cab roof
const SECT := Color8(112, 117, 126)       # cut faces in the opened-up views
const FLOOR := 1.60

static func mastodon(S: Array, T: Dictionary, a := {}) -> void:
	rng.seed = 23
	lamp = f(a, "lamp", 1.0)
	redl = f(a, "redl", 1.0)
	var hd := f(a, "hk", 3.0) >= 2.0
	var cut: Dictionary = a.get("cut", {})
	var near := float(cut.get("near", 0.0))
	var front: bool = cut.get("front", true)
	var st: Array = a.get("steers", [f(a, "steer"), f(a, "steer"), -f(a, "steer"), -f(a, "steer")])
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		if s == near or (i < 2 and not front):
			continue
		pod(S, T, Vector3(FX if i < 2 else RX, s * WY, WR) + lift(a, FX if i < 2 else RX, s), float(st[i]), hd, i < 2, float(a.spin[i]) if a.has("spin") else 0.0, float(a.lean[i]) if a.has("lean") else 0.0)
	if a.get("mid", false):
		for s: float in [-1.0, 1.0]:
			if s != near:
				pod(S, T, Vector3(MX, s * WY, WR), 0.0, hd, false)
	var Bd := body(T, a)
	_under(S, Bd, hd, a, near, front)
	_bay(S, Bd, hd, a)
	_ramp(S, Bd, f(a, "ramp"), hd, a)
	if not cut.is_empty():
		_section(S, Bd, near, front, hd)
		return
	_hull(S, Bd, 0)
	for s: float in [-1.0, 1.0]:
		_side_front(S, Bd, s, hd)
		_side_rear(S, Bd, s, hd)
		_skirt(S, Bd, s, hd)
		if not a.get("nodoors", false):
			_doors(S, Bd, s, f(a, "door_l" if s < 0.0 else "door_r", f(a, "door")), hd)
		_door_gun(S, Bd, s, a, hd)
	_nose(S, Bd, hd)
	_cab(S, Bd, hd)
	_roof(S, Bd, hd)
	_tail(S, Bd, hd)
	_smoke(S, Bd, hd)
	_mast(S, Bd, f(a, "mast"), hd)
	if not a.get("noturret", false):
		turret(S, Bd, a, hd)
	if f(a, "burn") > 0.0:
		_char(S, f(a, "burn"))

static func _hull(S, T, from: int) -> void:
	var pt := M.part(S, 1)
	var secs: Array = []
	for e: Array in ST.slice(from):
		var p: Array = e[1]
		secs.append([e[0], PackedVector2Array([Vector2(-p[0], p[1]), Vector2(p[0], p[1]), Vector2(p[2], p[3]), Vector2(p[4], p[5]), Vector2(p[6], p[7]), Vector2(-p[6], p[7]), Vector2(-p[4], p[5]), Vector2(-p[2], p[3])])])
	M.loft(pt, T, secs, rp(TAN), {"edge": false, "skip": [[4, 1], [4, 2], [4, 6], [4, 7]] if from == 0 else [], "cap0": false})

## The opened-up body: near wall cut just above the floor, far wall whole, roof lifted off. Pale faces are cuts.
static func _section(S, T, near: float, front: bool, hd: bool) -> void:
	var pt := M.part(S, 1)
	var c := rp(SECT)
	for v: Array in [[XT, WX0, 0.98, 1.30], [WX0, -1.46, WALL, 1.66]]:
		L.bx(pt, T, v[0], v[1], minf(near * v[2], near * v[3]), maxf(near * v[2], near * v[3]), 1.45, 1.72, rp(TAN))
		M.dpoly(pt, T, [Vector3(v[0], near * v[2], 1.724), Vector3(v[1], near * v[2], 1.724), Vector3(v[1], near * v[3], 1.724), Vector3(v[0], near * v[3], 1.724)], SECT, Vector3(0, 0, 1))
	L.bx(pt, T, -1.46, 0.64, minf(near * 1.66, near * 1.76), maxf(near * 1.66, near * 1.76), 1.45, 1.66, rp(TAN))
	M.dpoly(pt, T, [Vector3(-1.46, near * 1.66, 1.664), Vector3(0.64, near * 1.66, 1.664), Vector3(0.64, near * 1.76, 1.664), Vector3(-1.46, near * 1.76, 1.664)], SECT, Vector3(0, 0, 1))
	var o := -near
	var rim := func(x0: float, x1: float, y0: float, z0: float, z1: float) -> void:
		var a := sv(x0, 3)
		var b := sv(x1, 3)
		M.prism(pt, T, [Vector3(x0, o * y0, z0), Vector3(x1, o * y0, z1), Vector3(x1, o * (b.x + 0.12), z1), Vector3(x0, o * (a.x + 0.12), z0)], Vector3(0, 0, -0.10), c)
	rim.call(XT, WX0, 0.98, 3.25, 3.42)
	M.prism(pt, T, [Vector3(WX0, o * 1.65, 3.30), Vector3(-1.46, o * 1.65, 3.36), Vector3(-1.46, o * 1.90, 3.36), Vector3(WX0, o * 1.82, 3.30)], Vector3(0, 0, -0.10), c)
	# far side door, shut: its ribbed inner face
	var w := M.part(S, 1)
	for lf in 2:
		var x0 := -1.435 if lf == 0 else -0.405
		var x1 := -0.425 if lf == 0 else 0.605
		var inn := Vector3(0, -o, 0)
		_wall(w, T, [Vector3(x0, o * 1.66, 1.63), Vector3(x1, o * 1.66, 1.63), Vector3(x1, o * 1.93, 2.66), Vector3(x0, o * 1.93, 2.66)], inn, BROWN)
		_wall(w, T, [Vector3(x0, o * 1.93, 2.66), Vector3(x1, o * 1.93, 2.66), Vector3(x1, o * 1.96, 3.34), Vector3(x0, o * 1.96, 3.34)], inn, BROWN.lightened(0.06))
		for x: float in [x0 + 0.14, (x0 + x1) * 0.5, x1 - 0.14]:
			L.beam(w, T, Vector3(x, o * 1.89, 2.60), Vector3(x, o * 1.63, 1.74), 0.05, 0.05, rp(OCHRE))
	rim.call(-1.46, 0.60, 1.90, 3.36, 3.36)
	if front:
		_hull(S, T, 5)
		for s: float in [-1.0, 1.0]:
			_side_front(S, T, s, hd, 0.72)
		_nose(S, T, hd)
		var o8 := [Vector3(0.80, -1.26, 3.60), Vector3(1.58, -1.26, 3.52), Vector3(2.02, -0.92, 3.46), Vector3(2.02, 0.92, 3.46), Vector3(1.58, 1.26, 3.52), Vector3(0.80, 1.26, 3.60)]
		for i in 5:      # where the cab stood
			L.beam(pt, T, o8[i] + Vector3(0, 0, 0.06), o8[i + 1] + Vector3(0, 0, 0.06), 0.09, 0.09, c)
		M.prism(pt, T, [Vector3(0.62, -1.50, 3.68), Vector3(0.74, -1.50, 3.68), Vector3(0.74, 1.50, 3.68), Vector3(0.62, 1.50, 3.68)], Vector3(0, 0, -0.10), c)

static func _under(S, T, hd: bool, a: Dictionary, near: float, front: bool) -> void:
	var pt := M.part(S, 0)
	if front:
		L.bx(pt, T, 0.66, 3.3, -0.92, 0.92, 1.45, 2.5, rp(BLK), Vector3(0.2, 0.0, 0.0))
		L.bx(pt, T, 0.66, 0.9, -1.55, 1.55, 1.55, 2.5, rp(BLK.lightened(0.05)))
		L.bx(pt, T, 1.7, 3.2, -0.62, 0.62, 1.15, 1.6, rp(BROWN), Vector3(0.1, 0.1, 0.05))
	L.bx(pt, T, XT + 0.03, 0.9 if front else 0.62, -1.0, 1.0, 1.38, 1.585, rp(DARK))
	L.bx(pt, T, -1.45, 0.62, -1.62, 1.62, 1.44, 1.585, rp(DARK))
	L.bx(pt, T, WX0, -1.44, -1.50, 1.50, 1.44, 1.585, rp(DARK))
	# flat belly keel: nothing hangs under 1.10 m, so the longer body still clears a crest
	L.bx(pt, T, -5.2, 0.4, -0.72, 0.72, 1.10, 1.42, rp(BROWN), Vector3(0.35, 0.22, -0.10))
	for i in 6:
		L.bx(pt, T, -4.7 + i * 0.82, -4.6 + i * 0.82, -0.76, 0.76, 1.08, 1.40, rp(DARK))
	var axles: Array = [FX, RX] + ([MX] if a.get("mid", false) else [])
	for s: float in [-1.0, 1.0]:
		var q := M.part(S, 0)
		for x: float in axles:
			if s == near or (x > 0.0 and not front):
				continue
			var up := lift(a, x, s)
			for d: float in [-0.36, 0.36]:
				L.beam(q, T, Vector3(x + d, s * 1.0, 1.72), bi(a, up + Vector3(x + d * 0.7, s * 1.86, 1.18)), 0.17, 0.30, rp(BROWN.lightened(0.06)))
			L.beam(q, T, Vector3(x + 0.42, s * 0.95, 1.30), bi(a, up + Vector3(x + 0.36, s * 1.84, 0.98)), 0.12, 0.34, rp(OCHRE.darkened(0.15)))
			for k in 2:
				L.cylr(q, T, x + 0.40, 1.16, s * (1.18 + 0.30 * k), s * (1.40 + 0.30 * k), 0.17, rp(OCHRE), 14, {"edge": false})
			L.rod(q, T, bi(a, up + Vector3(x, s * 1.55, WR)), bi(a, up + Vector3(x, s * 2.0, WR)), 0.24, rp(DARK), 16)
			spring(S, T, Vector3(x + 0.05, s * 1.02, 2.42), bi(a, up + Vector3(x + 0.12, s * 1.74, 1.40)), 0.13, COPPER)
			spring(S, T, Vector3(x - 0.45, s * 1.02, 2.40), bi(a, up + Vector3(x - 0.38, s * 1.74, 1.40)), 0.10, BROWN.lightened(0.15))
		if front:
			L.rod(q, T, Vector3(2.55, s * 1.28, 2.18), Vector3(3.62, s * 1.12, 2.02), 0.13, rp(COPPER), 14)
			L.rod(q, T, Vector3(3.30, s * 1.17, 2.07), Vector3(3.44, s * 1.15, 2.05), 0.16, rp(DARK), 14)
			L.rod(q, T, Vector3(1.6, s * 1.30, 2.22), Vector3(2.6, s * 1.28, 2.18), 0.07, rp(STEEL), 10)
			L.beam(q, T, Vector3(1.05, s * 1.30, 1.72), Vector3(0.76, s * 1.42, 2.60), 0.10, 0.16, rp(OCHRE.darkened(0.25)))
			L.beam(q, T, Vector3(0.95, s * 1.30, 1.72), Vector3(1.45, s * 1.42, 2.55), 0.10, 0.16, rp(OCHRE.darkened(0.25)))
			L.cylr(q, T, 1.02, 2.05, s * 1.2, s * 1.34, 0.26, rp(DARK), 20, {"edge": false})
			hose(q, T, [Vector3(3.2, s * 0.35, 1.45), Vector3(3.15, s * 0.7, 0.92), Vector3(2.95, s * 1.15, 0.62), bi(a, lift(a, FX, s) + Vector3(2.7, s * 1.85, 0.72))], 0.032, BLK)
			hose(q, T, [Vector3(1.5, s * 1.5, 2.5), Vector3(2.2, s * 1.62, 2.15), Vector3(2.9, s * 1.45, 1.75), Vector3(3.3, s * 0.9, 1.52)], 0.028, BLK)
		# drive tube from the rear wheel forward, with joint collars
		if s == near:
			continue
		var t0 := Vector3(-5.25, s * 1.62, 1.18)
		var t1 := Vector3(-0.72, s * 1.42, 1.44)
		L.rod(q, T, t0, t1, 0.15, rp(GOLD), 14)
		for u: float in [0.18, 0.50, 0.82]:
			L.rod(q, T, t0.lerp(t1, u - 0.035), t0.lerp(t1, u + 0.035), 0.178, rp(BROWN), 14)
			L.rod(q, T, t0.lerp(t1, u + 0.05), t0.lerp(t1, u + 0.065), 0.18, rp(STEEL), 14)
		for e: float in [-0.15, 0.15]:      # step ladder to the roof
			pipe(q, T, [Vector3(-4.30 + e, s * 1.80, 1.62), Vector3(-4.30 + e, s * 1.86, 0.66)], 0.018, STEEL.darkened(0.2), 5)
		for i in 5:
			L.rod(q, T, Vector3(-4.45, s * (1.808 + i * 0.011), 1.45 - i * 0.18), Vector3(-4.15, s * (1.808 + i * 0.011), 1.45 - i * 0.18), 0.014, rp(STEEL.darkened(0.2)), 5)

static func _side_rear(S, T, s: float, hd: bool) -> void:
	var ny := Vector3(0, s, 0)
	# tail plate, black pillar, two long plates
	var tp := hplate(S, T, s, -6.72, -5.74, 1, 0.0, 0.98, 0.05, TAN, hd, 0.12)
	var a := hplate(S, T, s, -5.54, -3.62, 1, 0.10, 0.98, 0.06, TAN.lightened(0.05), hd, 0.16)
	var b := hplate(S, T, s, -3.42, -1.48, 1, 0.10, 0.98, 0.05, TAN.lightened(0.03), hd, 0.16)
	var pl := M.part(S, 1)
	for x: float in [-5.71, -3.59]:
		M.prism(pl, T, [hp(s, x, 1, 0.0, 0.07), hp(s, x + 0.14, 1, 0.0, 0.07), hp(s, x + 0.14, 1, 1.0, 0.07), hp(s, x, 1, 1.0, 0.07)], Vector3(0, -s * 0.1, 0), rp(BLK))
	# raised armour block on the new plate, with a deep louvre (bay cooling)
	var ab := hplate(S, T, s, -5.20, -4.02, 1, 0.24, 0.88, 0.13, CREAM.darkened(0.04), hd, 0.10)
	hq(ab, T, s, -5.06, -4.52, 1, 0.38, 0.76, BLK, 0.14)
	for i in 5:
		var u := 0.40 + i * 0.075
		M.prism(ab, T, [hp(s, -5.04, 1, u, 0.150), hp(s, -4.54, 1, u, 0.150), hp(s, -4.54, 1, u + 0.040, 0.165), hp(s, -5.04, 1, u + 0.040, 0.165)], Vector3(0, -s * 0.02, 0), rp(PODD.darkened(0.15)))
	# upper bevel
	hplate(S, T, s, -6.70, -5.76, 2, 0.05, 0.92, 0.04, TAN.lightened(0.10), hd)
	var u1 := hplate(S, T, s, -5.50, -3.62, 2, 0.05, 0.92, 0.06, TAN.lightened(0.12), hd)
	var u2 := hplate(S, T, s, -3.42, -1.5, 2, 0.05, 0.92, 0.04, TAN.lightened(0.10), hd)
	# team mark: one small stripe by the side door
	M.dpoly(b, T, [hp(s, -1.72, 1, 0.80, 0.064), hp(s, -1.56, 1, 0.80, 0.064), hp(s, -1.56, 1, 0.92, 0.064), hp(s, -1.72, 1, 0.92, 0.064)], Color.WHITE, hn(s, -1.6, 1), true)
	if not hd:
		return
	stencil(tp, T, s, -6.48, -5.92, 1, 0.70, 0.055, 1, BLK, 0.062)
	hq(tp, T, s, -6.16, -5.84, 1, 0.55, 0.64, BLK, 0.062)
	stencil(tp, T, s, -6.42, -6.10, 1, 0.42, 0.035, 3, DARK, 0.062)
	K.strip(tp, T, hp(s, -6.62, 1, 0.42, 0.05), hp(s, -6.62, 1, 0.88, 0.05), 0.045, hn(s, -6.6, 1), 0.10)
	stencil(b, T, s, -2.20, -1.62, 1, 0.30, 0.05, 2, BROWN, 0.062)
	_wings(b, T, s, -2.95, 0.62)
	_oval(b, T, s, -2.10, 0.66)
	hq(ab, T, s, -4.40, -4.14, 1, 0.62, 0.76, DARK, 0.14)
	hq(ab, T, s, -4.37, -4.17, 1, 0.67, 0.71, rl(), 0.146)
	stencil(ab, T, s, -4.42, -4.12, 1, 0.50, 0.035, 2, STEEL, 0.14)
	hs(a, T, s, -5.40, -3.80, 1, 0.945, 0.06)
	hs(b, T, s, -3.28, -1.86, 1, 0.945, 0.05)
	hq(a, T, s, -3.92, -3.84, 1, 0.30, 0.86, OCHRE.darkened(0.4), 0.07)
	hq(a, T, s, -5.42, -5.34, 1, 0.30, 0.60, BLK, 0.07)
	for i in 9:
		hq(tp, T, s, -6.62 + i * 0.09, -6.56 + i * 0.09, 2, 0.55, 0.78, BLK, 0.052)
	for i in 4:
		hq(u1, T, s, -5.36 + i * 0.30, -5.12 + i * 0.30, 2, 0.30, 0.62, BLK, 0.072, 0.03)
	hq(u1, T, s, -4.02, -3.74, 2, 0.25, 0.70, OCHRE, 0.072)
	for i in 3:
		hq(u2, T, s, -3.30 + i * 0.26, -3.10 + i * 0.26, 2, 0.30, 0.62, BLK, 0.052, 0.03)
	hq(u2, T, s, -1.90, -1.58, 2, 0.25, 0.70, BLK, 0.052)
	for i in 26:
		var j := 1 if i % 3 else 2
		var x := rng.randf_range(-6.6, -1.7)
		var w := rng.randf_range(0.05, 0.20)
		var p: Array = []
		for k in 7:
			p.append(hp(s, x + cos(TAU * k / 7.0) * w * rng.randf_range(0.5, 1.0), j, clampf(0.5 + sin(TAU * k / 7.0) * 0.10 * rng.randf_range(0.5, 1.0) + rng.randf_range(-0.3, 0.3), 0.02, 0.98), 0.064))
		var c: Color = [CHIP, BROWN, OCHRE][i % 3]
		M.dpoly(b, T, p, Color(c.r * 0.5, c.g * 0.5, c.b * 0.52, 0.22), hn(s, x, j))

static func _side_front(S, T, s: float, hd: bool, from := -2.0) -> void:
	# ---- armoured shoulder: five stepped modules from amidships to the nose
	var c1 := CREAM.darkened(0.06)
	if from < 0.0:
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
		M.dline(Cc, T, hp(s, 0.91 + i * 0.23, 1, 0.745, 0.15), hp(s, 1.08 + i * 0.23, 1, 0.745, 0.15), rl(), ny)
	hs(Cc, T, s, 0.84, 1.52, 1, 0.26, 0.13)
	pipe(Cc, T, [hp(s, 1.52, 1, 0.45, 0.13), hp(s, 1.55, 1, 0.55, 0.19), hp(s, 1.55, 2, 0.12, 0.17), hp(s, 1.52, 2, 0.35, 0.14)], 0.026, BLK, 7)
	for i in 2:
		hq(Dd, T, s, 1.78, 2.06, 1, 0.66 - i * 0.24, 0.80 - i * 0.24, BLK, 0.12)
	for i in 3:   # white slashes
		K.strip(Dd, T, hp(s, 2.13 + i * 0.085, 1, 0.42, 0.11), hp(s, 2.16 + i * 0.085, 1, 0.70, 0.11), 0.026, hn(s, 2.2, 1), 0.06)
	disc(Dd, T, hp(s, 2.38, 1, 0.80, 0.12), hn(s, 2.3, 1), 0.04, BLK, 10)
	hq(E, T, s, 2.66, 3.12, 1, 0.34, 0.86, c1.lightened(0.10), 0.10)
	hs(E, T, s, 2.62, 3.36, 1, 0.16, 0.09)
	pline(E, T, [hp(s, 2.66, 1, 0.34, 0.10), hp(s, 3.12, 1, 0.34, 0.10), hp(s, 3.12, 1, 0.86, 0.10), hp(s, 2.66, 1, 0.86, 0.10), hp(s, 2.66, 1, 0.34, 0.10)], ny, WHITE)
	stencil(E, T, s, 2.70, 3.08, 1, 0.74, 0.05, 5, BROWN.lightened(0.15), 0.106)
	_chev(E, T, hp(s, 3.24, 1, 0.66, 0.10), hp(s, 3.36, 1, 0.66, 0.10) - hp(s, 3.24, 1, 0.66, 0.10), hn(s, 3.3, 1))
	for x: float in ([-1.0] if from < 0.0 else []) + [1.15, 2.1, 2.95]:   # recessed trays and vents along the top bevel
		hq(E, T, s, x - 0.26, x + 0.22, 2, 0.34, 0.80, OCHRE if x < 1.5 else PODD, 0.136 if x < 2.0 else 0.118)
		hq(E, T, s, x - 0.24, x - 0.10, 2, 0.10, 0.22, BLK, 0.14)
	for i in 34:   # rubbed paint over the whole flank
		var j := 1 if i % 3 else 2
		var x := rng.randf_range(1.0, 3.3)
		if j == 1 and x > -1.75 and x < 0.95:
			continue
		var u := rng.randf_range(0.15, 0.85)
		var e := 0.058 if x < -1.5 else 0.14
		var w := rng.randf_range(0.05, 0.24)
		var p: Array = []
		for k in 7:
			p.append(hp(s, x + cos(TAU * k / 7.0) * w * rng.randf_range(0.5, 1.0), j, clampf(u + sin(TAU * k / 7.0) * 0.10 * rng.randf_range(0.5, 1.0), 0.02, 0.98), e))
		var c: Color = [CHIP, BROWN, OCHRE][i % 3]
		M.dpoly(E, T, p, Color(c.r * 0.5, c.g * 0.5, c.b * 0.52, 0.22), hn(s, x, j))

static func _skirt(S, T, s: float, hd: bool) -> void:
	var up := Vector3(0, s, -0.2)
	var P := func(x: float, t: float, e := 0.0) -> Vector3: return Vector3(x, s * (lerpf(1.80, 1.56, t) + e), lerpf(2.50, 1.62, t))
	var q := M.part(S, 1)
	L.bx(q, T, -5.05, -1.47, minf(s * 1.53, s * 1.58), maxf(s * 1.53, s * 1.58), 1.50, 2.46, rp(BLK))
	# four flush locker doors between the wheels, each with a slanted gunmetal stripe like the side doors
	for i in 4:
		var x0 := -4.62 + i * 0.79
		var x1 := x0 + 0.74
		var pl := plate(S, T, [P.call(x0, 0.04), P.call(x1, 0.04), P.call(x1, 1.0), P.call(x0, 1.0)], 0.10, TAN.lightened(0.04 if i % 2 else 0.0), hd, up, true, 0.5, 1)
		var g := x0 + 0.24
		plate(S, T, [P.call(g, 0.14, 0.03), P.call(g + 0.20, 0.14, 0.03), P.call(g + 0.36, 0.88, 0.03), P.call(g + 0.16, 0.88, 0.03)], 0.05, OCHRE if i % 2 == 0 else DARK.lightened(0.08), hd, up, true, 0.4, 1)
		if hd:
			var n := Vector3(0, s, -0.27).normalized()
			M.dpoly(pl, T, [P.call(x0 + 0.06, 0.40, 0.012), P.call(x0 + 0.18, 0.40, 0.012), P.call(x0 + 0.18, 0.52, 0.012), P.call(x0 + 0.06, 0.52, 0.012)], BLK, n)
			if i % 2 == 1:
				K.strip(pl, T, P.call(x0 + 0.60, 0.20, 0.0), P.call(x0 + 0.60, 0.52, 0.0), 0.028, n, 0.06)
			pipe(pl, T, [P.call(x0 + 0.07, 0.46, 0.0), P.call(x0 + 0.075, 0.46, 0.035), P.call(x0 + 0.165, 0.46, 0.035), P.call(x0 + 0.17, 0.46, 0.0)], 0.013, STEEL, 6)
	# black fan panel, leaning, in front of the rear wheel
	var c := Vector3(-5.12, s * 1.86, 2.18)
	var ax := Vector3(0.88, 0.0, -0.40).normalized()
	var ay := Vector3(0.40, s * 0.10, 0.88).normalized()
	var n := ax.cross(ay).normalized()
	if n.y * s < 0.0:
		n = -n
	var fp := M.part(S, 1)
	var sq := [c - ax * 0.48 - ay * 0.54, c + ax * 0.48 - ay * 0.54, c + ax * 0.48 + ay * 0.52, c - ax * 0.48 + ay * 0.52]
	M.prism(fp, T, sq, -n * 0.16, rp(DARK))
	for i in 4:
		L.rod(fp, T, sq[i] + n * 0.01, sq[(i + 1) % 4] + n * 0.01, 0.035, rp(BLK.lightened(0.12)), 6)
	disc(fp, T, c + n * 0.010, n, 0.33, Color8(58, 61, 68), 28)
	disc(fp, T, c + n * 0.016, n, 0.28, BLK, 28)
	disc(fp, T, c + n * 0.022, n, 0.20, Color8(48, 51, 57), 24)
	disc(fp, T, c + n * 0.028, n, 0.15, BLK.lightened(0.06), 20)
	if hd:
		for i in 5:
			var t := TAU * i / 5.0
			var d := ax * cos(t) + ay * sin(t)
			M.dpoly(fp, T, [c + n * 0.034 + d * 0.03, c + n * 0.034 + (ax * cos(t + 0.5) + ay * sin(t + 0.5)) * 0.14, c + n * 0.034 + (ax * cos(t + 0.9) + ay * sin(t + 0.9)) * 0.12], STEEL.darkened(0.25), n)
		for v in sq:
			bolt(fp, T, (v as Vector3).lerp(c, 0.17), n, 0.026)
	plate(S, T, [Vector3(-6.12, s * 1.92, 2.96), Vector3(-5.96, s * 1.94, 2.90), Vector3(-5.48, s * 1.96, 1.98), Vector3(-5.60, s * 1.94, 1.86), Vector3(-5.84, s * 1.92, 2.20)], 0.10, TAN.lightened(0.05), hd, Vector3(0, s, 0))
	# walkway sill with hand rails
	var w := M.part(S, 1)
	L.bx(w, T, -4.95, 0.64, minf(s * 1.45, s * 1.80), maxf(s * 1.45, s * 1.80), 1.50, 1.60, rp(DARK))
	if hd:
		for i in 26:
			M.dpx(w, T, Vector3(-4.8 + i * 0.17, s * 1.805, 1.55), GOLD, Vector3(0, s, 0))

# ---------------------------------------------------------------- roof
static func _cab(S, T, hd: bool) -> void:
	var Z := Vector3(0, 0, 1)
	# windscreen: one long smoked pane running from the cab down the bonnet
	var gl := M.part(S, 1)
	var gz := func(x: float) -> float: return sv(x, 3).y + 0.05
	M.prism(gl, T, [Vector3(1.78, -0.92, 3.80), Vector3(1.78, 0.92, 3.80), Vector3(3.30, 0.66, gz.call(3.30)), Vector3(3.30, -0.66, gz.call(3.30))], Vector3(0, 0, -0.10), rp(GLASS))
	if hd:
		var n := nrm([Vector3(1.78, -0.92, 3.80), Vector3(3.30, 0.66, gz.call(3.30)), Vector3(1.78, 0.92, 3.80)])
		if n.z < 0.0:
			n = -n
		var at := func(t: float, v: float) -> Vector3: return Vector3(lerpf(1.78, 3.30, t), v * lerpf(0.92, 0.66, t), lerpf(3.80, gz.call(3.30), t)) + n * 0.010
		M.dpoly(gl, T, [at.call(0.05, 0.9), at.call(0.05, 0.35), at.call(0.95, -0.35), at.call(0.95, 0.15)], Color(0.42, 0.45, 0.52, 0.16), n)
		M.dpoly(gl, T, [at.call(0.05, 0.15), at.call(0.05, 0.02), at.call(0.95, -0.65), at.call(0.95, -0.52)], Color(0.50, 0.53, 0.60, 0.18), n)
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
			M.face(cb, T, [va[k], va[m], b[m], b[k]], Vector3(0.9, 0, 3.8 if i != 1 else 3.6), rp(cc[i]))
	M.face(cb, T, lv[5], Vector3(0.9, 0, 3.5), rp(CREAM.lightened(0.06)))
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
			M.dpoly(cb, T, [Vector3(1.80, y, 3.86), Vector3(1.80, y + 0.2, 3.86), Vector3(1.775, y + 0.2, 3.97), Vector3(1.775, y, 3.97)], rl(), Vector3(1, 0, 0.1))

static func _roof(S, T, hd: bool) -> void:
	var Z := Vector3(0, 0, 1)
	var h := M.part(S, 2)
	var hatch := func(x0: float, x1: float, y0: float, y1: float, zt: float, hinge_back: bool) -> void:
		L.bx(h, T, x0 - 0.03, x1 + 0.03, y0 - 0.03, y1 + 0.03, 3.50, zt - 0.05, rp(BLK))
		L.bx(h, T, x0, x1, y0, y1, 3.55, zt, rp(CREAM), Vector3(0.05, 0.05, 0.05))
		var hx := x0 + 0.02 if hinge_back else x1 - 0.02
		for u: float in [0.2, 0.8]:
			var y := lerpf(y0, y1, u)
			L.rod(h, T, Vector3(hx, y - 0.09, zt - 0.005), Vector3(hx, y + 0.09, zt - 0.005), 0.035, rp(OCHRE), 8)
		var mx := (x0 + x1) * 0.5
		var my := (y0 + y1) * 0.5
		pipe(h, T, [Vector3(mx, my - 0.15, zt), Vector3(mx, my - 0.13, zt + 0.06), Vector3(mx, my + 0.13, zt + 0.06), Vector3(mx, my + 0.15, zt)], 0.018, STEEL, 6)
		for x: float in [x0 + 0.09, x1 - 0.09]:
			for y: float in [y0 + 0.09, y1 - 0.09]:
				bolt(h, T, Vector3(x, y, zt), Z, 0.022)
	# sealed armour, no openings: hatches over the bay
	hatch.call(-6.05, -5.44, -0.10, 1.18, 3.82, true)
	hatch.call(-5.40, -4.80, -0.10, 1.18, 3.84, false)
	hatch.call(-3.30, -2.62, -0.05, 1.18, 3.90, false)
	hatch.call(-0.84, -0.18, -0.10, 1.02, 3.96, true)
	L.cylz(h, T, -1.32, 0.40, 3.70, 3.89, 0.52, rp(PODD), 24, {"edge": false})
	L.cylz(h, T, -1.32, 0.40, 3.89, 3.95, 0.47, rp(CREAM), 24, {"edge": false}, 0.40)
	L.cylz(h, T, -1.32, 0.40, 3.95, 3.97, 0.17, rp(OCHRE), 16, {"edge": false})
	disc(h, T, Vector3(-1.32, 0.40, 3.975), Z, 0.06, rl(), 14)
	pipe(h, T, [Vector3(-1.06, 0.24, 3.93), Vector3(-1.02, 0.24, 4.01), Vector3(-1.02, 0.56, 4.01), Vector3(-1.06, 0.56, 3.93)], 0.02, STEEL, 6)
	# bay cooler: two round fans in a low block
	L.bx(h, T, -4.66, -3.46, 0.02, 1.16, 3.60, 3.86, rp(TAN.lightened(0.08)), Vector3(0.05, 0.06, 0.05))
	for x: float in [-4.36, -3.76]:
		var c := Vector3(x, 0.59, 3.862)
		disc(h, T, c, Z, 0.27, OCHRE, 28)
		disc(h, T, c + Z * 0.004, Z, 0.235, BLK, 28)
		for i in 7:
			var t := TAU * i / 7.0
			M.dpoly(h, T, [c + Z * 0.008 + Vector3(cos(t), sin(t), 0) * 0.05, c + Z * 0.008 + Vector3(cos(t + 0.25), sin(t + 0.25), 0) * 0.215, c + Z * 0.008 + Vector3(cos(t + 0.62), sin(t + 0.62), 0) * 0.205], STEEL.darkened(0.42), Z)
		disc(h, T, c + Z * 0.012, Z, 0.06, BLK, 14)
		disc(h, T, c + Z * 0.016, Z, 0.034, rl(), 12)
		for k: float in [-0.12, 0.0, 0.12]:
			var yy := sqrt(0.235 * 0.235 - k * k)
			L.rod(h, T, c + Vector3(k, -yy, 0.02), c + Vector3(k, yy, 0.02), 0.011, rp(STEEL.darkened(0.2)), 5)
	var r := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		pipe(r, T, [Vector3(-6.60, s * 1.15, 3.50), Vector3(-6.62, s * 1.12, 3.86), Vector3(-6.18, s * 1.12, 3.98), Vector3(-6.10, s * 1.12, 3.62)], 0.032, OCHRE, 7)
	pipe(r, T, [Vector3(-6.62, 1.12, 3.86), Vector3(-6.62, -1.12, 3.86)], 0.032, OCHRE, 7)
	L.bx(r, T, -6.52, -6.12, -0.9, 0.9, 3.50, 3.74, rp(TAN), Vector3(0.05, 0.08, 0.05))
	for i in 4:
		L.bx(r, T, -6.48, -6.16, -0.78 + i * 0.42, -0.46 + i * 0.42, 3.74, 3.86, rp([BROWN, DARK, PODD, BROWN][i]), Vector3(0.04, 0.04, 0.04))
	plate(S, T, [Vector3(-5.95, -0.30, 3.72), Vector3(-4.75, -0.30, 3.76), Vector3(-4.75, -1.28, 3.76), Vector3(-5.95, -1.25, 3.72)], 0.10, CREAM.darkened(0.08), hd, Z)
	plate(S, T, [Vector3(-2.30, -0.20, 3.86), Vector3(-1.3, -0.20, 3.89), Vector3(-1.3, -1.32, 3.89), Vector3(-2.30, -1.30, 3.86)], 0.10, CREAM, hd, Z)
	plate(S, T, [Vector3(-2.45, 1.34, 3.80), Vector3(-1.90, 1.34, 3.84), Vector3(-1.90, 0.0, 3.88), Vector3(-2.45, 0.0, 3.86)], 0.08, CREAM, hd, Z)
	if not hd:
		return
	for i in 5:
		M.dpoly(r, T, [Vector3(-5.70 + i * 0.18, -0.48, 3.745), Vector3(-5.60 + i * 0.18, -0.48, 3.748), Vector3(-5.60 + i * 0.18, -1.08, 3.748), Vector3(-5.70 + i * 0.18, -1.08, 3.745)], BLK, Z)
	var dk := M.part(S, 2)
	for x: float in [-6.35, -5.6, -4.72, -3.52, -2.52, -1.70, -0.95]:
		for k: float in [-1.0, 1.0]:
			M.dline(dk, T, roof(x, k * 1.40, 0.012), roof(x, k * 1.20, 0.012), TAN.darkened(0.4), Z)
	for k: float in [-1.0, 1.0]:
		for i in 22:
			bolt(dk, T, roof(-6.45 + i * 0.30, k * 1.38, 0.004), Z, 0.018)
		for x: float in [-4.9, -3.1, -1.75]:
			pipe(dk, T, [roof(x, k * 1.32, 0.0), roof(x, k * 1.32, 0.10), roof(x + 0.34, k * 1.32, 0.10), roof(x + 0.34, k * 1.32, 0.0)], 0.018, DARK, 6)
	L.bx(dk, T, -0.92, -0.26, -0.95, -0.49, 3.70, 3.86, rp(CREAM.darkened(0.05)), Vector3(0.03, 0.03, 0.03))
	L.rod(dk, T, Vector3(-0.82, -0.72, 3.89), Vector3(-0.36, -0.72, 3.89), 0.018, rp(DARK), 6)
	for i in 26:
		var x := rng.randf_range(-6.5, 0.0)
		var y := rng.randf_range(-1.35, 1.35)
		var p: Array = []
		var m := rng.randf_range(0.06, 0.22)
		for k in 7:
			p.append(roof(x + cos(TAU * k / 7.0) * m * rng.randf_range(0.6, 1.3), y + sin(TAU * k / 7.0) * m * rng.randf_range(0.4, 0.9), 0.012))
		var dc: Color = CHIP if i % 2 else BROWN
		M.dpoly(dk, T, p, Color(dc.r * 0.5, dc.g * 0.5, dc.b * 0.52, 0.22), Z)

static func _tail(S, T, hd: bool) -> void:
	# loop aerials with an orange tip on the far nose corner
	var ae := M.part(S, 2)
	for i in 3:
		var ps: Array = []
		var ca := Vector3(3.62, -1.36 + i * 0.09, 3.25)
		for k in 13:
			var t := -PI * 0.5 + TAU * k / 12.0
			ps.append(ca + Vector3(cos(t) * 0.10, cos(t) * 0.03, sin(t) * 0.15))
		pipe(ae, T, ps, 0.012, DARK, 5)
	L.rod(ae, T, Vector3(3.62, -1.27, 3.06), Vector3(3.62, -1.27, 3.46), 0.014, rp(DARK), 5)
	ball(ae, T, Vector3(3.62, -1.27, 3.49), Vector3(0.03, 0.03, 0.045), rl(), 8, -PI / 2, PI / 2, 4)
	var tl := M.part(S, 1)
	var Bk := Vector3(-1, 0, 0)
	var q := func(y: float, z: float) -> Vector3: return Vector3(XT, y, z)
	for s: float in [-1.0, 1.0]:
		M.prism(tl, T, [q.call(s * 0.98, 2.40), q.call(s * 1.08, 2.45), q.call(s * 1.30, 2.72), q.call(s * 1.38, 3.10), q.call(s * 1.17, 3.27), q.call(s * 0.98, 3.27)], Vector3(0.30, 0, 0), rp(TAN))
		L.bx(tl, T, XT, WX0, minf(s * 0.98, s * 1.08), maxf(s * 0.98, s * 1.08), 1.45, 2.60, rp(DARK))
		L.bx(tl, T, XT - 0.10, XT + 0.03, minf(s * 1.06, s * 1.29), maxf(s * 1.06, s * 1.29), 2.80, 2.97, rp(BLK))
		M.dpoly(tl, T, [Vector3(XT - 0.11, s * 1.09, 2.83), Vector3(XT - 0.11, s * 1.26, 2.83), Vector3(XT - 0.11, s * 1.26, 2.94), Vector3(XT - 0.11, s * 1.09, 2.94)], rl(), Bk)
		pipe(tl, T, [Vector3(XT + 0.15, s * 0.8, 1.50), Vector3(XT - 0.07, s * 0.8, 1.48), Vector3(XT - 0.11, s * 0.8, 1.34), Vector3(XT + 0.03, s * 0.8, 1.26)], 0.045, OCHRE, 7)
		if hd:
			for z: float in [2.55, 3.18]:
				bolt(tl, T, q.call(s * 1.06, z), Bk, 0.022)
	M.prism(tl, T, [q.call(-1.0, 3.13), q.call(1.0, 3.13), q.call(1.0, 3.27), q.call(-1.0, 3.27)], Vector3(0.30, 0, 0), rp(PODD))

# ---------------------------------------------------------------- weapons
## Low turret: twin 30 mm in slim sleeves, a day / night sight, and an armoured box on each flank that hides two missiles.
static func turret(S, T, a: Dictionary, hd: bool) -> void:
	var Ty := M.sub(T, TC, f(a, "tyaw"))
	var Z := Vector3(0, 0, 1)
	var X := Vector3(1, 0, 0)
	var gc := Color8(58, 61, 66)
	var b := M.part(S, 2)
	L.cylz(b, Ty, 0, 0, -0.10, 0.03, 0.66, rp(TAN), 32, {"edge": false})
	L.cylz(b, Ty, 0, 0, 0.03, 0.08, 0.58, rp(BLK), 32, {"edge": false})
	if hd:
		for i in 20:
			var t := TAU * i / 20.0
			bolt(b, Ty, Vector3(cos(t) * 0.62, sin(t) * 0.62, 0.03), Z, 0.014)
	var bd := M.part(S, 3)
	# faceted body: [x, half width at the waist, half width of the roof, z low, z waist, z roof]
	var sec := func(w: float, r: float, z0: float, zm: float, z1: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-w * 0.82, z0), Vector2(w * 0.82, z0), Vector2(w, zm), Vector2(r, z1), Vector2(-r, z1), Vector2(-w, zm)])
	M.loft(bd, Ty, [[-1.12, sec.call(0.40, 0.30, 0.20, 0.30, 0.42)], [-0.90, sec.call(0.56, 0.42, 0.10, 0.28, 0.54)], [0.10, sec.call(0.62, 0.46, 0.08, 0.26, 0.60)], [0.62, sec.call(0.58, 0.38, 0.08, 0.24, 0.55)], [0.98, sec.call(0.44, 0.30, 0.12, 0.24, 0.40)]], rp(gc))
	# roof armour, laid on in two plates
	for q: Array in [[[-0.86, 0.36, 0.545], [0.02, 0.41, 0.602]], [[0.08, 0.41, 0.605], [0.58, 0.34, 0.560]]]:
		plate(S, Ty, [Vector3(q[0][0], -q[0][1], q[0][2] + 0.035), Vector3(q[1][0], -q[1][1], q[1][2] + 0.035), Vector3(q[1][0], q[1][1], q[1][2] + 0.035), Vector3(q[0][0], q[0][1], q[0][2] + 0.035)], 0.05, CREAM.lightened(0.04), hd, Z)
	if hd:
		for i in 4:
			M.dpoly(bd, Ty, [Vector3(-0.74 + i * 0.13, -0.26, 0.596 + i * 0.008), Vector3(-0.67 + i * 0.13, -0.26, 0.600 + i * 0.008), Vector3(-0.67 + i * 0.13, 0.06, 0.600 + i * 0.008), Vector3(-0.74 + i * 0.13, 0.06, 0.596 + i * 0.008)], BLK, Z)
		for s: float in [-1.0, 1.0]:      # red threat lamps low on the cheeks
			M.dpoly(bd, Ty, [Vector3(0.70, s * 0.50, 0.33), Vector3(0.86, s * 0.45, 0.325), Vector3(0.86, s * 0.435, 0.350), Vector3(0.70, s * 0.485, 0.358)], rl(), Vector3(0.3, s, 0.4).normalized())
	# gun cradle
	var Gn := M.sub(Ty, Vector3(0.74, 0, 0.31), 0.0, f(a, "elev", 0.06))
	var g := M.part(S, 3)
	L.cylr(g, Ty, 0.74, 0.31, -0.33, 0.33, 0.17, rp(DARK), 18, {"edge": false})
	M.loft(g, Gn, [[-0.10, sec.call(0.30, 0.24, -0.15, 0.0, 0.17)], [0.34, sec.call(0.30, 0.24, -0.15, 0.0, 0.16)], [0.50, sec.call(0.25, 0.20, -0.11, 0.0, 0.11)]], rp(PODD.darkened(0.08)))
	for y: float in [-0.135, 0.135]:
		var kk := float((a.get("kick", [0.0, 0.0]) as Array)[0 if y < 0.0 else 1])
		var o := Vector3(0.44 - kk, y, 0.0)
		L.rod(g, Gn, Vector3(0.44, y, 0), Vector3(0.56, y, 0), 0.098, rp(DARK), 14)
		# six-sided shroud with cooling slots, slim barrel, short plain brake
		L.rod(g, Gn, o + X * 0.06, o + X * 0.98, 0.078, rp(gc.lightened(0.06)), 8)
		for x: float in [0.10, 0.52, 0.94]:
			L.rod(g, Gn, o + X * x, o + X * (x + 0.05), 0.090, rp(DARK), 12)
		if hd:
			for i in 4:
				for e: float in [-1.0, 1.0]:
					for r0: float in [0.20, 0.62]:
						var x0 := r0 + i * 0.075
						M.dpoly(g, Gn, [o + Vector3(x0, e * 0.078, -0.020), o + Vector3(x0 + 0.045, e * 0.078, -0.020), o + Vector3(x0 + 0.045, e * 0.078, 0.022), o + Vector3(x0, e * 0.078, 0.022)], BLK, Vector3(0, e, 0))
				M.dpoly(g, Gn, [o + Vector3(0.20 + i * 0.075, -0.020, 0.080), o + Vector3(0.245 + i * 0.075, -0.020, 0.080), o + Vector3(0.245 + i * 0.075, 0.020, 0.080), o + Vector3(0.20 + i * 0.075, 0.020, 0.080)], BLK, Z)
		L.rod(g, Gn, o + X * 0.98, o + X * 1.52, 0.046, rp(DARK.lightened(0.06)), 12)
		L.rod(g, Gn, o + X * 1.50, o + X * 1.74, 0.066, rp(gc), 14)
		L.rod(g, Gn, o + X * 1.56, o + X * 1.58, 0.070, rp(BLK), 14)
		L.rod(g, Gn, o + X * 1.65, o + X * 1.67, 0.070, rp(BLK), 14)
		disc(g, Gn, o + X * 1.745, X, 0.040, BLK, 14)
	# feed chutes from the magazine into the cradle
	for s: float in [-1.0, 1.0]:
		var ps := [Vector3(0.16, s * 0.40, 0.56), Vector3(0.34, s * 0.42, 0.63), Vector3(0.56, s * 0.36, 0.60), Vector3(0.72, s * 0.27, 0.47)]
		for i in 9:
			var u := i / 9.0 * 3.0
			var k := mini(int(u), 2)
			var p0: Vector3 = (ps[k] as Vector3).lerp(ps[k + 1], u - k)
			var p1: Vector3 = (ps[k] as Vector3).lerp(ps[k + 1], minf(1.0, u - k + 0.26))
			L.beam(g, Ty, p0, p1, 0.13, 0.055, rp(STEEL.darkened(0.45) if i % 2 else DARK))
	# sight head on the roof: two dark windows, one red eye
	var Sg := M.sub(Ty, Vector3(-0.02, 0.24, 0.66), f(a, "syaw"))
	var sg := M.part(S, 3)
	L.cylz(sg, Sg, 0, 0, -0.04, 0.05, 0.13, rp(BLK), 18, {"edge": false})
	L.bx(sg, Sg, -0.16, 0.18, -0.16, 0.16, 0.05, 0.27, rp(gc.lightened(0.04)), Vector3(0.04, 0.03, 0.04))
	M.dpoly(sg, Sg, [Vector3(0.165, -0.115, 0.09), Vector3(0.165, 0.02, 0.09), Vector3(0.165, 0.02, 0.21), Vector3(0.165, -0.115, 0.21)], BLK, X)
	M.dpoly(sg, Sg, [Vector3(0.170, -0.10, 0.105), Vector3(0.170, 0.005, 0.105), Vector3(0.170, 0.005, 0.195), Vector3(0.170, -0.10, 0.195)], GLASS.lightened(0.12), X)
	disc(sg, Sg, Vector3(0.170, 0.075, 0.155), X, 0.040, BLK, 14)
	disc(sg, Sg, Vector3(0.176, 0.075, 0.155), X, 0.026, rl(), 12)
	for s: float in [-1.0, 1.0]:
		_missiles(S, Ty, s, f(a, "mis"), hd, a.get("fired", []))

## One flank box. u 0 = sunk in its armoured pocket, lid flush; 1 = swung up on two arms, nose doors open.
static func _missiles(S, T, s: float, u: float, hd: bool, fired := []) -> void:
	var X := Vector3(1, 0, 0)
	var pk := M.part(S, 3)
	var y0 := s * 0.60
	var y1 := s * 1.06
	var ya := minf(y0, y1)
	var yb := maxf(y0, y1)
	# pocket: outer armour cheek, floor, end blocks
	M.prism(pk, T, [Vector3(-0.98, y1, 0.10), Vector3(0.42, y1, 0.10), Vector3(0.62, y1 - s * 0.10, 0.20), Vector3(0.52, y1 - s * 0.04, 0.44), Vector3(-0.98, y1 - s * 0.03, 0.46), Vector3(-1.06, y1 - s * 0.03, 0.26)], Vector3(0, -s * 0.05, 0), rp(CREAM.darkened(0.02)))
	L.bx(pk, T, -0.98, 0.46, ya, yb, 0.06, 0.12, rp(BLK))
	L.bx(pk, T, 0.40, 0.52, ya, yb, 0.10, 0.42, rp(TAN.lightened(0.1)), Vector3(0.03, 0.0, 0.03))
	L.bx(pk, T, -1.02, -0.92, ya, yb, 0.10, 0.44, rp(TAN.lightened(0.1)), Vector3(0.03, 0.0, 0.03))
	if hd:
		var n := Vector3(0, s, 0.06).normalized()
		for v: Vector2 in [Vector2(-0.88, 0.17), Vector2(-0.88, 0.39), Vector2(0.36, 0.17), Vector2(0.40, 0.38)]:
			bolt(pk, T, Vector3(v.x, y1 + s * 0.004, v.y), n, 0.018)
		M.dpoly(pk, T, [Vector3(-0.66, y1 + s * 0.006, 0.20), Vector3(-0.30, y1 + s * 0.006, 0.20), Vector3(-0.30, y1 + s * 0.006, 0.34), Vector3(-0.66, y1 + s * 0.006, 0.34)], DARK, n)
		for i in 3:
			M.dpoly(pk, T, [Vector3(-0.10 + i * 0.10, y1 + s * 0.006, 0.19), Vector3(-0.05 + i * 0.10, y1 + s * 0.006, 0.19), Vector3(0.0 + i * 0.10, y1 + s * 0.006, 0.35), Vector3(-0.05 + i * 0.10, y1 + s * 0.006, 0.35)], OCHRE, n)
	var ang := lerpf(0.0, 1.15, u)
	var ar := 0.52
	var piv := Vector3(-0.42, 0, 0.16)
	var off := Vector3(-cos(0.12 + ang) * ar + cos(0.12) * ar, 0, sin(0.12 + ang) * ar - sin(0.12) * ar)
	for x: float in [0.0, 0.52]:      # the pair of lifting arms, inside and outside
		for y: float in [y0 + s * 0.045, y1 - s * 0.075]:
			var p0 := Vector3(piv.x + x + 0.30, y, piv.z)
			var p1 := p0 + Vector3(-cos(0.12 + ang), 0, sin(0.12 + ang)) * ar
			L.beam(pk, T, p0, p1, 0.035, 0.07, rp(OCHRE))
			L.rod(pk, T, p1 - Vector3(0, 0.03, 0), p1 + Vector3(0, 0.03, 0), 0.035, rp(STEEL), 8)
	if u > 0.05:
		var r0 := Vector3(0.24, s * 0.83, 0.14)
		var r1 := Vector3(-0.10, s * 0.83, 0.22) + off
		L.rod(pk, T, r0, r0.lerp(r1, 0.55), 0.042, rp(DARK), 10)
		L.rod(pk, T, r0.lerp(r1, 0.5), r1, 0.024, rp(WHITE), 8)
	var Bx := M.sub(T, Vector3(-0.27, s * 0.83, 0.31) + off, 0.0, 0.10 * u)
	var bx := M.part(S, 3)
	L.bx(bx, Bx, -0.62, 0.62, -0.185, 0.185, -0.12, 0.125, rp(Color8(66, 70, 76)), Vector3(0.0, 0.03, 0.03))
	L.bx(bx, Bx, -0.60, 0.60, -0.17, 0.17, 0.12, 0.155, rp(CREAM.lightened(0.05)), Vector3(0.05, 0.04, 0.02))
	if hd:
		for x: float in [-0.5, 0.5]:
			for y: float in [-0.12, 0.12]:
				bolt(bx, Bx, Vector3(x, y, 0.157), Vector3(0, 0, 1), 0.018)
		for i in 3:
			M.dpoly(bx, Bx, [Vector3(-0.30 + i * 0.12, -0.07, 0.158), Vector3(-0.24 + i * 0.12, -0.07, 0.158), Vector3(-0.18 + i * 0.12, 0.07, 0.158), Vector3(-0.24 + i * 0.12, 0.07, 0.158)], BLK, Vector3(0, 0, 1))
	for e: float in [-0.085, 0.085]:      # two tubes: noses showing once the doors swing back
		disc(bx, Bx, Vector3(0.625, e, 0.0), X, 0.076, BLK, 18)
		if u > 0.5 and not ((0 if s < 0.0 else 2) + (0 if e < 0.0 else 1)) in fired:      # an empty tube stays dark
			ball(bx, Bx, Vector3(0.60, e, 0.0), Vector3(0.085, 0.058, 0.058), STEEL.darkened(0.15), 14)
			ball(bx, Bx, Vector3(0.655, e, 0.0), Vector3(0.045, 0.032, 0.032), RED.darkened(0.25), 12)
		disc(bx, Bx, Vector3(-0.625, e, 0.0), -X, 0.070, BLK, 18)
		disc(bx, Bx, Vector3(-0.630, e, 0.0), -X, 0.045, OCHRE, 14)
	# split nose door
	var da := lerpf(0.0, 1.75, smoothstep(0.55, 1.0, u))
	for e: float in [-1.0, 1.0]:
		var Dn := M.sub(Bx, Vector3(0.63, 0, e * 0.122), 0.0, da * e)
		L.bx(bx, Dn, 0.0, 0.022, -0.180, 0.180, minf(0.0, -e * 0.120), maxf(0.0, -e * 0.120), rp(PODD.darkened(0.1)))

## Small suppressed gun on a ring above a side door. It hangs over the edge, so it can fire straight down beside the hull.
static func _door_gun(S, T, s: float, a: Dictionary, hd: bool) -> void:
	var p := M.part(S, 3)
	var c := Vector3(-0.42, s * 1.60, 3.56)
	var gc := Color8(60, 63, 69)
	L.bx(p, T, c.x - 0.26, c.x + 0.26, minf(s * 1.36, s * 1.84), maxf(s * 1.36, s * 1.84), 3.42, 3.66, rp(DARK.lightened(0.06)), Vector3(0.05, 0.05, 0.05))
	L.cylz(p, T, c.x, c.y, 3.66, 3.72, 0.19, rp(OCHRE), 20, {"edge": false})
	var dg: Array = [a.dg[0 if s < 0.0 else 1].x, a.dg[0 if s < 0.0 else 1].y] if a.has("dg") else [f(a, "dgyaw", 0.0), f(a, "dgel", -0.30)]
	var yaw: float = s * PI / 2 + s * float(dg[0])
	var Y := M.sub(T, Vector3(c.x, c.y, 3.72), yaw)
	L.cylz(p, Y, 0, 0, 0.0, 0.05, 0.15, rp(BLK), 18, {"edge": false})
	for e: float in [-1.0, 1.0]:
		L.bx(p, Y, -0.09, 0.09, minf(e * 0.115, e * 0.150), maxf(e * 0.115, e * 0.150), 0.03, 0.34, rp(gc), Vector3(0.03, 0, 0.03))
		L.rod(p, Y, Vector3(0, e * 0.148, 0.27), Vector3(0, e * 0.172, 0.27), 0.045, rp(STEEL.darkened(0.2)), 12)
	var E := M.sub(Y, Vector3(0, 0, 0.27), 0.0, dg[1])
	L.bx(p, E, -0.26, 0.24, -0.095, 0.095, -0.075, 0.090, rp(gc.lightened(0.05)), Vector3(0.04, 0.02, 0.03))
	L.rod(p, E, Vector3(0.22, 0, 0.005), Vector3(0.40, 0, 0.005), 0.036, rp(DARK), 10)
	L.rod(p, E, Vector3(0.38, 0, 0.005), Vector3(0.78, 0, 0.005), 0.046, rp(BLK.lightened(0.10)), 14)      # suppressor
	L.rod(p, E, Vector3(0.40, 0, 0.005), Vector3(0.42, 0, 0.005), 0.051, rp(STEEL.darkened(0.3)), 14)
	L.rod(p, E, Vector3(0.74, 0, 0.005), Vector3(0.76, 0, 0.005), 0.051, rp(STEEL.darkened(0.3)), 14)
	disc(p, E, Vector3(0.785, 0, 0.005), Vector3(1, 0, 0), 0.018, BLK, 10)
	L.bx(p, E, -0.20, 0.06, -0.21, -0.095, -0.10, 0.07, rp(DARK.lightened(0.1)), Vector3(0.02, 0.02, 0.02))       # belt box
	L.bx(p, E, -0.02, 0.22, 0.04, 0.10, 0.09, 0.15, rp(BLK), Vector3(0.01, 0.01, 0.01))
	disc(p, E, Vector3(0.225, 0.07, 0.12), Vector3(1, 0, 0), 0.022, rl(), 10)
	if hd:
		for x: float in [-0.18, 0.16]:
			bolt(p, E, Vector3(x, 0, 0.092), Vector3(0, 0, 1), 0.014)

## Sensor mast. u 0 = lying in its roof cradle, 1 = up, second stage run out.
static func _mast(S, T, u: float, hd: bool) -> void:
	var p := M.part(S, 3)
	var o := Vector3(-2.66, -0.78, 3.86)
	L.bx(p, T, -2.86, -2.46, -0.99, -0.57, 3.64, 3.80, rp(TAN.lightened(0.1)), Vector3(0.04, 0.04, 0.04))
	for e: float in [-1.0, 1.0]:
		L.bx(p, T, -2.76, -2.56, o.y + minf(e * 0.10, e * 0.145), o.y + maxf(e * 0.10, e * 0.145), 3.76, 4.00, rp(OCHRE), Vector3(0.03, 0, 0.03))
	L.rod(p, T, o + Vector3(0, -0.16, 0.06), o + Vector3(0, 0.16, 0.06), 0.045, rp(STEEL), 10)
	L.bx(p, T, -4.52, -4.40, -0.94, -0.62, 3.60, 3.84, rp(DARK), Vector3(0.02, 0.02, 0.0))       # cradle
	var an := lerpf(PI, PI / 2, smoothstep(0.0, 0.6, u))
	var ex := 1.05 * smoothstep(0.5, 1.0, u)
	var d := Vector3(cos(an), 0, sin(an))
	var b := o + Vector3(0, 0, 0.06)
	L.rod(p, T, b, b + d * 1.50, 0.062, rp(Color8(70, 74, 80)), 14)
	L.rod(p, T, b + d * 1.42, b + d * 1.52, 0.080, rp(DARK), 14)
	L.rod(p, T, b + d * 0.30, b + d * 0.38, 0.078, rp(DARK), 14)
	if ex > 0.02:
		L.rod(p, T, b + d * 1.50, b + d * (1.52 + ex), 0.040, rp(STEEL), 12)
	if u > 0.05:
		L.rod(p, T, o + Vector3(-0.52, 0, -0.10), (o + Vector3(-0.52, 0, -0.10)).lerp(b + d * 0.46, 0.55), 0.040, rp(DARK), 10)
		L.rod(p, T, (o + Vector3(-0.52, 0, -0.10)).lerp(b + d * 0.46, 0.5), b + d * 0.46, 0.022, rp(WHITE), 8)
	# head: flat radar panel on one face, two lenses on the other
	var Hd := M.sub(T, b + d * (1.60 + ex), 0.0, an - PI / 2)
	var hp0 := M.part(S, 3)
	L.bx(hp0, Hd, -0.10, 0.10, -0.23, 0.23, -0.04, 0.30, rp(Color8(66, 70, 76)), Vector3(0.03, 0.05, 0.04))
	var X := Vector3(1, 0, 0)
	for i in 6:
		for k in 4:
			M.dpoly(hp0, Hd, [Vector3(0.102, -0.185 + i * 0.063, 0.02 + k * 0.060), Vector3(0.102, -0.135 + i * 0.063, 0.02 + k * 0.060), Vector3(0.102, -0.135 + i * 0.063, 0.065 + k * 0.060), Vector3(0.102, -0.185 + i * 0.063, 0.065 + k * 0.060)], STEEL.darkened(0.45) if (i + k) % 2 else STEEL.darkened(0.62), X)
	for y: float in [-0.10, 0.09]:
		disc(hp0, Hd, Vector3(-0.102, y, 0.15), -X, 0.075, BLK, 18)
		disc(hp0, Hd, Vector3(-0.106, y, 0.15), -X, 0.050, rl() if y > 0.0 else GLASS.lightened(0.2), 16)
	L.rod(hp0, Hd, Vector3(0, 0.17, 0.30), Vector3(0, 0.17, 0.62), 0.010, rp(DARK), 5)

## Four smoke tubes at each corner of the roof.
static func _smoke(S, T, hd: bool) -> void:
	var p := M.part(S, 3)
	for v: Array in [[2.98, 1.0], [2.98, -1.0], [-6.72, 1.0], [-6.72, -1.0]]:
		var fr: float = signf(v[0] + 1.0)
		var s: float = v[1]
		var e := sv(v[0], 3)
		var c := Vector3(v[0], s * (e.x + 0.06), e.y + 0.06)
		L.bx(p, T, c.x - 0.26, c.x + 0.26, c.y - 0.12, c.y + 0.12, c.z - 0.14, c.z + 0.03, rp(DARK.lightened(0.08)), Vector3(0.03, 0.03, 0.02))
		for i in 4:
			var d := Vector3(fr * (0.55 - 0.18 * i), s * (0.40 + 0.18 * i), 0.62).normalized()
			var o := c + Vector3(fr * (0.18 - 0.12 * i), s * 0.01, 0.02)
			L.rod(p, T, o, o + d * 0.24, 0.056, rp(Color8(66, 70, 76)), 12)
			L.rod(p, T, o + d * 0.20, o + d * 0.255, 0.063, rp(BLK), 12)
			disc(p, T, o + d * 0.258, d, 0.042, OCHRE, 12)

# ---------------------------------------------------------------- troop bay
const WX0 := -5.62        # the bay is wide from here ...
const WX1 := -1.46        # ... to the dock dividers; behind it is the open space at the ramp
const PITCH := 0.69
const WALL := 1.50        # inner wall at the floor
const HD := Vector3(-0.42, -0.98, 1.60)      # heavy's dock, facing the left door
const SD := Vector3(-0.42, 1.02, 1.60)       # spotter's dock, facing the right door

## Seat of Blackline i: 0-5 left wall, 6-11 right wall, 0 and 6 at the front. Backs to the wall, facing the walkway.
static func seat(i: int) -> Transform3D:
	var s := -1.0 if i < 6 else 1.0
	return K.at(Vector3(WX1 - 0.05 - PITCH * (i % 6 + 0.5), s * 1.13, FLOOR), -s * PI / 2)

static func _bay(S, T, hd: bool, a: Dictionary) -> void:
	shade = 0.80
	var cut: Dictionary = a.get("cut", {})
	var near := float(cut.get("near", 0.0))
	var front: bool = cut.get("front", true)
	var w := M.part(S, 0)
	var Z := Vector3(0, 0, 1)
	var wc := Color8(58, 62, 68)
	var fl := DARK.lightened(0.10)
	var lc := {"white": Color8(236, 242, 246), "red": Color8(222, 52, 36), "off": Color8(66, 70, 76)}[String(a.get("light", "white"))] as Color
	_wall(w, T, [Vector3(XT + 0.03, -0.98, 1.60), Vector3(WX0, -0.98, 1.60), Vector3(WX0, 0.98, 1.60), Vector3(XT + 0.03, 0.98, 1.60)], Z, fl)
	_wall(w, T, [Vector3(WX0, -WALL, 1.60), Vector3(WX1, -WALL, 1.60), Vector3(WX1, WALL, 1.60), Vector3(WX0, WALL, 1.60)], Z, fl)
	_wall(w, T, [Vector3(WX1, -1.66, 1.60), Vector3(0.62, -1.66, 1.60), Vector3(0.62, 1.66, 1.60), Vector3(WX1, 1.66, 1.60)], Z, fl)
	_wall(w, T, [Vector3(0.62, -1.62, 1.60), Vector3(0.62, 1.62, 1.60), Vector3(0.62, 1.94, 2.66), Vector3(0.62, 1.98, 3.32), Vector3(0.62, 1.50, 3.66), Vector3(0.62, -1.50, 3.66), Vector3(0.62, -1.98, 3.32), Vector3(0.62, -1.94, 2.66)], Vector3(-1, 0, 0), wc)
	# walkway: ribbed grip strip, lit edges all the way to the ramp
	var wk := M.part(S, 0)
	L.bx(wk, T, XT + 0.06, -1.40, -0.50, 0.50, 1.60, 1.612, rp(DARK.lightened(0.02)))
	for i in 28:
		L.bx(wk, T, XT + 0.16 + i * 0.20, XT + 0.20 + i * 0.20, -0.44, 0.44, 1.612, 1.622, rp(BROWN))
	for s: float in [-1.0, 1.0]:
		L.bx(wk, T, XT + 0.06, -1.40, s * 0.515 - 0.012, s * 0.515 + 0.012, 1.60, 1.612, rp(DARK))
		K.strip(wk, T, Vector3(XT + 0.06, s * 0.515, 1.614), Vector3(-1.40, s * 0.515, 1.614), 0.030, Z, 0.06)
	for s: float in [-1.0, 1.0]:
		if s == near:      # that wall is cut away: nothing may hang in the air
			continue
		var ny := Vector3(0, -s, 0)
		var b := M.part(S, 0)
		# wide part, wall in two leaves, then the step in to the ramp opening
		_wall(w, T, [Vector3(WX0, s * WALL, 1.60), Vector3(WX1, s * WALL, 1.60), Vector3(WX1, s * 1.63, 2.50), Vector3(WX0, s * 1.63, 2.50)], ny, wc)
		_wall(w, T, [Vector3(WX0, s * 1.63, 2.50), Vector3(WX1, s * 1.63, 2.50), Vector3(WX1, s * 1.67, 3.36), Vector3(WX0, s * 1.67, 3.30)], ny, wc.lightened(0.05))
		_wall(w, T, [Vector3(WX0, s * 0.98, 1.60), Vector3(WX0, s * WALL, 1.60), Vector3(WX0, s * 1.63, 2.50), Vector3(WX0, s * 1.67, 3.30), Vector3(WX0, s * 0.98, 3.42)], Vector3(1, 0, 0), wc)
		_wall(w, T, [Vector3(XT + 0.03, s * 0.98, 1.60), Vector3(WX0, s * 0.98, 1.60), Vector3(WX0, s * 0.98, 3.42), Vector3(XT + 0.03, s * 0.98, 3.25)], ny, wc)
		for i in 7:      # ribs between the seats
			var x := WX1 - 0.05 - PITCH * i
			L.beam(b, T, Vector3(x, s * 1.485, 1.60), Vector3(x, s * 1.61, 2.50), 0.05, 0.05, rp(BROWN))
			L.beam(b, T, Vector3(x, s * 1.61, 2.50), Vector3(x, s * 1.65, 3.28), 0.05, 0.05, rp(BROWN))
		for i in 6:      # charging box over each seat, lead to the back of the rack
			var x := WX1 - 0.05 - PITCH * (i + 0.5)
			L.bx(b, T, x - 0.13, x + 0.13, minf(s * 1.55, s * 1.66), maxf(s * 1.55, s * 1.66), 3.00, 3.16, rp(DARK), Vector3(0.015, 0.0, 0.015))
			for k in 3:
				M.dpoly(b, T, [Vector3(x - 0.09 + k * 0.05, s * 1.548, 3.09), Vector3(x - 0.06 + k * 0.05, s * 1.548, 3.09), Vector3(x - 0.06 + k * 0.05, s * 1.548, 3.12), Vector3(x - 0.09 + k * 0.05, s * 1.548, 3.12)], STEEL, ny)
			hose(b, T, [Vector3(x + 0.08, s * 1.57, 3.00), Vector3(x + 0.10, s * 1.52, 2.86), Vector3(x + 0.04, s * 1.46, 2.78)], 0.014, BLK, 4)
		L.rod(b, T, Vector3(WX0 + 0.05, s * 1.62, 3.24), Vector3(WX1 - 0.05, s * 1.62, 3.30), 0.030, rp(lc), 6)
		L.rod(b, T, Vector3(XT + 0.25, s * 0.94, 3.14), Vector3(WX0 - 0.05, s * 0.94, 3.24), 0.028, rp(lc), 6)
		if s < 0.0:      # charge shelves by the ramp, grabbed on the way out
			for z: float in [2.30, 2.62]:
				L.bx(b, T, -6.75, -5.80, -0.98, -0.80, z, z + 0.03, rp(OCHRE))
				L.rod(b, T, Vector3(-6.75, -0.80, z + 0.10), Vector3(-5.80, -0.80, z + 0.10), 0.010, rp(STEEL), 6)
			for x: float in [-6.75, -5.80]:
				L.bx(b, T, x - 0.015, x + 0.015, -0.98, -0.80, 2.24, 2.92, rp(BROWN))
		else:            # rack for a crippled robot, folded flat on the wall
			L.bx(b, T, -6.46, -6.16, 0.90, 0.97, 1.66, 2.90, rp(Color8(82, 87, 95)), Vector3(0.02, 0, 0.02))
			L.bx(b, T, -6.45, -6.17, 0.85, 0.90, 1.82, 2.16, rp(DARK.lightened(0.12)), Vector3(0.02, 0, 0.02))
			for x: float in [-6.44, -6.18]:
				L.rod(b, T, Vector3(x, 0.88, 2.82), Vector3(x, 0.88, 2.44), 0.022, rp(PODD), 6)
			for x: float in [-6.60, -6.02]:
				L.bx(b, T, x - 0.04, x + 0.04, 0.92, 0.98, 2.30, 2.44, rp(BLK))
	if hd and front:
		var X := Vector3(-1, 0, 0)
		var ps := [Vector3(0.61, 0.30, 1.95), Vector3(0.61, 0.98, 1.95), Vector3(0.61, 0.98, 3.25), Vector3(0.61, 0.30, 3.25)]
		M.dpoly(w, T, ps, DARK, X)
		pline(w, T, ps + [ps[0]], X, OCHRE, 0.006)
		for k in 4:
			disc(w, T, Vector3(0.60, 0.46 + k * 0.12, 3.40), X, 0.025, Color8(120, 200, 150) if k < 3 else RED, 8)
		for y: float in [-1.4, -0.7, 1.4]:
			L.rod(w, T, Vector3(0.58, y - 0.16, 3.50), Vector3(0.58, y + 0.16, 3.50), 0.030, rp(lc), 6)
	_racks(S, T)
	_dividers(S, T, near, bool(cut.get("div", true)))
	if front:
		_gun_cradle(S, T)
	_dock(S, T, HD, -PI / 2, 0.53, 1.98, true, float(a.get("clamp", 1.0)))
	_dock(S, T, SD, PI / 2, 0.45, 1.72, false, float(a.get("clamp", 1.0)))
	shade = 0.66

## A low rack for each robot: post, saddle, shoulder bars.
static func _racks(S, T) -> void:
	for i in 12:
		var at := seat(i)
		var F := M.sub(T, at.origin, atan2(at.basis.x.y, at.basis.x.x))
		var q := M.part(S, 1)
		L.bx(q, F, -0.34, -0.27, -0.15, 0.15, 0.0, 1.24, rp(Color8(82, 87, 95)), Vector3(0.02, 0.02, 0.02))
		L.bx(q, F, -0.28, -0.25, -0.09, 0.09, 0.52, 0.66, rp(BLK))
		L.bx(q, F, -0.29, 0.05, -0.14, 0.14, 0.20, 0.285, rp(DARK.lightened(0.1)), Vector3(0.02, 0.02, 0.02))
		L.rod(q, F, Vector3(-0.10, 0, 0.0), Vector3(-0.10, 0, 0.22), 0.05, rp(STEEL.darkened(0.3)), 8)
		for s: float in [-1.0, 1.0]:
			var h := Vector3(-0.28, s * 0.13, 1.17)
			var e := h + Vector3(cos(0.15), 0, sin(0.15)) * 0.34
			L.rod(q, F, h, e, 0.022, rp(PODD), 6)
			L.rod(q, F, e, e + Vector3(0.18, 0, -0.98).normalized() * 0.20, 0.020, rp(STEEL.darkened(0.2)), 6)

## Walls between the seats and the docks. Their front faces hold the stores: 60 mm magazines on the heavy's side, shells and drones on the spotter's.
static func _dividers(S, T, near: float, full: bool) -> void:
	for s: float in [-1.0, 1.0]:
		var p := M.part(S, 1)
		var y0 := minf(s * 0.62, s * 1.64)
		var y1 := maxf(s * 0.62, s * 1.64)
		if not full:      # opened-up view from behind: only the foot of the wall is left
			L.bx(p, T, -1.49, -1.43, y0, y1, 1.60, 1.72, rp(TAN))
			M.dpoly(p, T, [Vector3(-1.49, y0, 1.724), Vector3(-1.43, y0, 1.724), Vector3(-1.43, y1, 1.724), Vector3(-1.49, y1, 1.724)], SECT, Vector3(0, 0, 1))
			continue
		L.bx(p, T, -1.49, -1.43, y0, y1, 1.60, 3.44, rp(Color8(58, 62, 68)))
		L.bx(p, T, -1.52, -1.40, s * 0.62 - 0.03, s * 0.62 + 0.03, 1.60, 3.46, rp(BROWN))
		var zs: Array = [2.02, 2.46, 2.90] if s < 0.0 else [1.98, 2.46, 2.78, 3.08]
		for z: float in zs:
			L.bx(p, T, -1.43, -1.17, minf(s * 0.78, s * 1.58), maxf(s * 0.78, s * 1.58), z, z + 0.03, rp(OCHRE))
			L.rod(p, T, Vector3(-1.18, s * 0.78, z + 0.12), Vector3(-1.18, s * 1.58, z + 0.12), 0.011, rp(STEEL), 6)
		for y: float in [0.78, 1.58]:
			L.bx(p, T, -1.43, -1.17, s * y - 0.014, s * y + 0.014, 1.93, 3.30, rp(BROWN))

## Both halves of the BG-60 lie in arms on the front wall, on the heavy's right hand.
const GUNS := [[-1.72, -0.12, 2.52], [-1.62, 0.10, 3.02]]      # y from, y to, bore height: body, barrel
static func _gun_cradle(S, T) -> void:
	var p := M.part(S, 1)
	for y: float in [-1.42, -0.34]:      # two upright rails that carry the arms
		L.bx(p, T, 0.54, 0.61, y - 0.05, y + 0.05, 1.70, 3.40, rp(BROWN), Vector3(0.01, 0.01, 0.0))
	for v: Array in GUNS:
		for y: float in [-1.42, -0.34]:
			var z: float = v[2]
			L.bx(p, T, 0.32, 0.60, y - 0.04, y + 0.04, z - 0.21, z - 0.13, rp(OCHRE), Vector3(0.02, 0.01, 0.02))
			L.bx(p, T, 0.29, 0.34, y - 0.04, y + 0.04, z - 0.18, z - 0.02, rp(OCHRE), Vector3(0.01, 0.01, 0.01))
			L.rod(p, T, Vector3(0.58, y, z - 0.42), Vector3(0.40, y, z - 0.18), 0.022, rp(STEEL), 8)

## Kneeling dock. o = point under the robot, yaw = the way it faces, hw = half the gate's width, h = height of the beam. big = the heavy's.
## A gate stands behind the robot; its lower leg passes between the posts. Back clamp, two side arms, hip rests, a pad for the knee, a shoe for the front foot.
static func _dock(S, T, o: Vector3, yaw: float, hw: float, h: float, big: bool, shut: float) -> void:
	var F := M.sub(T, o, yaw)
	var k := 1.225 if big else 1.0
	var bk := -0.50 if big else -0.54      # gate, behind the back
	var gc := Color8(74, 79, 86)
	var p := M.part(S, 1)
	var Z := Vector3(0, 0, 1)
	# base plate with a lit outline
	var bx0 := bk - 0.10
	var bx1 := 0.60 if big else 0.52
	L.bx(p, F, bx0, bx1, -hw, hw, 0.0, 0.025, rp(TAN.darkened(0.1)), Vector3(0.02, 0.02, 0.01))
	for e: float in [-1.0, 1.0]:
		K.strip(p, F, Vector3(bx0 + 0.05, e * (hw - 0.05), 0.026), Vector3(bx1 - 0.05, e * (hw - 0.05), 0.026), 0.024, Z, 0.05)
	K.strip(p, F, Vector3(bx1 - 0.06, -hw + 0.05, 0.026), Vector3(bx1 - 0.06, hw - 0.05, 0.026), 0.024, Z, 0.05)
	# shoe for the front foot, soft pad for the knee
	var fx := 0.30 * k
	var fy := -0.155 * k
	for e: float in [-1.0, 1.0]:
		L.bx(p, F, fx - 0.14, fx + 0.10, fy + e * 0.105 - 0.012, fy + e * 0.105 + 0.012, 0.02, 0.085, rp(OCHRE), Vector3(0.02, 0, 0.0))
	L.bx(p, F, -0.24, 0.10, 0.06 * k, 0.32 * k, 0.02, 0.040, rp(BLK.lightened(0.06)), Vector3(0.03, 0.03, 0.02))
	# gate
	for e: float in [-1.0, 1.0]:
		var pw := 0.075 if big else 0.045
		L.bx(p, F, bk - 0.06, bk + 0.05, e * hw - pw, e * hw + pw, 0.0, h, rp(gc), Vector3(0.0, 0.01, 0.0))
		L.bx(p, F, bk - 0.09, bk + 0.075, e * hw - pw - 0.025, e * hw + pw + 0.025, 0.0, 0.16, rp(DARK), Vector3(0.02, 0.02, 0.02))
		L.bx(p, F, bk - 0.075, bk + 0.065, e * hw - pw - 0.015, e * hw + pw + 0.015, 0.62 * k, 0.70 * k, rp(DARK), Vector3(0.01, 0.01, 0.01))
		L.beam(p, F, Vector3(bk, e * (hw - 0.02), 0.30), Vector3(bk + 0.26, e * (hw - 0.02), 0.02), 0.05, 0.06, rp(BROWN))
		M.dpoly(p, F, [Vector3(bk + 0.052, e * hw - 0.012, 0.55), Vector3(bk + 0.052, e * hw + 0.012, 0.55), Vector3(bk + 0.052, e * hw + 0.012, h - 0.30), Vector3(bk + 0.052, e * hw - 0.012, h - 0.30)], rl(), Vector3(1, 0, 0))
	L.bx(p, F, bk - 0.07, bk + 0.06, -hw - 0.05, hw + 0.05, h - 0.10, h + 0.04, rp(gc.lightened(0.05)), Vector3(0.02, 0.03, 0.02))
	L.bx(p, F, bk - 0.05, bk + 0.03, -hw, hw, 0.86 * k, 0.96 * k, rp(BROWN), Vector3(0.01, 0, 0.01))
	# back clamp: a ram pushes the block onto the robot's back mount
	var reach := lerpf(0.02, 0.10, shut)
	L.rod(p, F, Vector3(bk, 0, 0.91 * k), Vector3(bk + 0.05 + reach, 0, 0.91 * k), 0.045, rp(STEEL), 12)
	L.bx(p, F, bk + 0.02 + reach, bk + 0.08 + reach, -0.13 * k, 0.13 * k, 0.80 * k, 1.03 * k, rp(DARK.lightened(0.1)), Vector3(0.01, 0.02, 0.02))
	# side arms swing in under the arms and hold the ribs (heavy) or the pack (spotter)
	var ang := lerpf(1.0, 0.0, shut)
	for e: float in [-1.0, 1.0]:
		var za := 0.93 * k if big else 1.12
		var q0 := Vector3(bk + 0.05, e * (hw - 0.06), za)
		var ln := 0.30 if big else 0.22
		var q1 := q0 + Vector3(cos(ang), e * sin(ang), 0) * ln
		L.beam(p, F, q0, q1, 0.06, 0.09, rp(PODD))
		L.rod(p, F, q0 - Z * 0.07, q0 + Z * 0.07, 0.045, rp(STEEL), 10)
		var tip := q1 + Vector3(0.0, -e * (hw - 0.06 - (0.36 if big else 0.31)), 0) * shut
		L.beam(p, F, q1, tip + Vector3(0.02, 0, 0), 0.05, 0.07, rp(PODD))
		L.bx(p, F, tip.x - 0.07, tip.x + 0.07, tip.y - 0.02, tip.y + 0.02, za - 0.09, za + 0.09, rp(BLK.lightened(0.05)))
		# hip rest
		var hz := 0.46 * k
		L.beam(p, F, Vector3(bk, e * (hw - 0.04), hz), Vector3(bk + 0.34, e * 0.25 * k, hz), 0.045, 0.06, rp(OCHRE.darkened(0.15)))
		# power leads from the beam down to the clamp
		hose(p, F, [Vector3(bk + 0.02, e * hw * 0.55, h - 0.10), Vector3(bk + 0.10, e * hw * 0.62, h - 0.34), Vector3(bk + 0.06 + reach, e * 0.08, 1.00 * k)], 0.016, BLK, 6)
	# screen on one post, name plate and a red lock lamp on the beam
	var sy := hw + 0.03
	L.bx(p, F, bk + 0.05, bk + 0.09, sy - 0.10, sy + 0.08, h - 0.52, h - 0.30, rp(BLK), Vector3(0.0, 0.01, 0.01))
	M.dpoly(p, F, [Vector3(bk + 0.092, sy - 0.08, h - 0.50), Vector3(bk + 0.092, sy + 0.06, h - 0.50), Vector3(bk + 0.092, sy + 0.06, h - 0.32), Vector3(bk + 0.092, sy - 0.08, h - 0.32)], Color8(46, 66, 78), Vector3(1, 0, 0))
	for i in 3:
		M.dline(p, F, Vector3(bk + 0.094, sy - 0.06, h - 0.46 + i * 0.045), Vector3(bk + 0.094, sy + 0.01 + 0.02 * i, h - 0.46 + i * 0.045), Color8(150, 196, 206), Vector3(1, 0, 0))
	M.dpoly(p, F, [Vector3(bk + 0.062, -0.09, h - 0.055), Vector3(bk + 0.062, 0.09, h - 0.055), Vector3(bk + 0.062, 0.09, h - 0.010), Vector3(bk + 0.062, -0.09, h - 0.010)], RED.lerp(Color8(120, 200, 150), 1.0 - shut), Vector3(1, 0, 0))
	if big:
		_dock_heavy(p, F, bk, hw, h, shut)
	else:
		_dock_spotter(p, F, bk, hw, h, shut)

## Only on the heavy's dock: a padded yoke that comes down on both shoulders, and braces up to the beam. It takes the weight while driving.
static func _dock_heavy(p, F, bk: float, hw: float, h: float, shut: float) -> void:
	var dz := lerpf(0.16, 0.0, shut)
	L.bx(p, F, bk - 0.05, bk + 0.05, -hw + 0.06, hw - 0.06, h - 0.24, h - 0.16, rp(BROWN), Vector3(0.01, 0, 0.01))
	for e: float in [-1.0, 1.0]:
		var y := e * 0.315
		var a := Vector3(bk + 0.04, y, h - 0.05)
		var b := Vector3(-0.06, y, h - 0.07)
		L.beam(p, F, a, b, 0.09, 0.09, rp(PODD))
		L.beam(p, F, Vector3(bk + 0.04, y, h - 0.30), Vector3(-0.20, y, h - 0.10), 0.05, 0.05, rp(OCHRE.darkened(0.15)))
		L.rod(p, F, b + Vector3(0, 0, 0.03), Vector3(-0.06, y, 1.69 + dz), 0.034, rp(STEEL), 10)
		L.rod(p, F, b + Vector3(0, 0, 0.05), b + Vector3(0, 0, -0.10), 0.052, rp(DARK), 12)
		L.bx(p, F, -0.17, 0.07, y - 0.085, y + 0.085, 1.61 + dz, 1.68 + dz, rp(BLK.lightened(0.07)), Vector3(0.03, 0.02, 0.02))
		L.beam(p, F, Vector3(bk, e * (hw - 0.06), h - 0.34), Vector3(bk, e * (hw - 0.30), h - 0.10), 0.05, 0.06, rp(BROWN))

## Only on the spotter's dock: jaws round the backpack, a shell rack either side of it and a charging plate over the drone tubes.
static func _dock_spotter(p, F, bk: float, hw: float, h: float, shut: float) -> void:
	var dz := lerpf(0.14, 0.0, shut)
	for e: float in [-1.0, 1.0]:
		L.bx(p, F, bk - 0.045, bk + 0.045, minf(e * 0.12, e * 0.40), maxf(e * 0.12, e * 0.40), 0.955, 0.985, rp(OCHRE))
		L.bx(p, F, bk + 0.035, bk + 0.045, minf(e * 0.12, e * 0.40), maxf(e * 0.12, e * 0.40), 1.12, 1.15, rp(STEEL))
		L.bx(p, F, bk + 0.035, bk + 0.045, minf(e * 0.12, e * 0.40), maxf(e * 0.12, e * 0.40), 1.30, 1.33, rp(STEEL))
	L.beam(p, F, Vector3(bk + 0.03, 0.07, h - 0.05), Vector3(-0.30, 0.07, h - 0.05), 0.08, 0.06, rp(PODD))
	L.rod(p, F, Vector3(-0.30, 0.07, h - 0.04), Vector3(-0.30, 0.07, 1.435 + dz), 0.026, rp(STEEL), 10)
	L.bx(p, F, -0.40, -0.20, -0.03, 0.17, 1.385 + dz, 1.435 + dz, rp(DARK.lightened(0.08)), Vector3(0.02, 0.02, 0.01))
	for i in 4:
		disc(p, F, Vector3(-0.34 if i < 2 else -0.26, 0.03 if i % 2 else 0.11, 1.438 + dz), Vector3(0, 0, 1), 0.026, Color8(130, 176, 190), 12)
