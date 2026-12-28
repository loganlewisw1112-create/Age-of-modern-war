extends RefCounted
## Rocket buggy study, built from the owner's reference picture (concept art signed DAWNPU). Metres: x forward, y right, z up.
## Uses the game's own mesh kit read-only. Motion keys: wz [front L, front R, rear L, rear R wheel height], heave, pitch, roll, kick [L, R pod recoil], fired [L, R], whip.
## Keys: hk (2+ = fine detail), elev (launcher, rad), tyaw, steer, D (metres driven).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const MUD := Color8(112, 101, 85)
const MUD_D := Color8(84, 75, 63)
const PALE := Color8(142, 139, 131)
const STEEL := Color8(140, 140, 136)
const DARK := Color8(46, 47, 50)
const BLK := Color8(32, 33, 36)
const RUB := Color8(50, 50, 52)
const RIM := Color8(64, 58, 54)
const BRONZE := Color8(168, 98, 58)
const CHIP := Color8(178, 177, 170)
const LAMP := Color8(255, 250, 226)
const AMBER := Color8(238, 134, 44)
const TEAM := Color8(152, 152, 152)
const R := 0.78

static var dmg := 0.0     # 1 = damaged look (set from the pose for each build)
static var mend := -1.0   # repair clip frame: each damaged part is whole again once this passes its own frame
static var lit := 1.0     # lamps, 0 = dead
static var rng := RandomNumberGenerator.new()

static func glowc(off: Color, on: Color) -> Color:
	return on if lit >= 1.0 else off.lerp(on, lit)

## 1 while a damaged part is still broken, shrinking to 0 over the last 8 frames before it is mended.
static func broken(at: float) -> float:
	return clampf((at - mend) / 8.0, 0.0, 1.0) if dmg > 0.0 else 0.0

static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))

static func nrm(p: Array) -> Vector3:
	return ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()

# ---------------------------------------------------------------- hull side sections: x, then 7 (y, z)
const ST := [
	[-2.86, [0.62, 2.02, 0.96, 2.04, 1.10, 2.14, 1.12, 2.38, 1.02, 2.47, 0.62, 2.50]],
	[-2.66, [0.58, 1.82, 1.02, 1.86, 1.22, 2.06, 1.22, 2.42, 1.10, 2.52, 0.60, 2.56]],
	[-1.55, [0.55, 1.72, 1.04, 1.76, 1.25, 2.04, 1.24, 2.45, 1.12, 2.55, 0.60, 2.60]],
	[-0.95, [0.55, 1.70, 1.04, 1.74, 1.27, 2.02, 1.25, 2.47, 1.12, 2.57, 0.60, 2.64]],
	[-0.35, [0.55, 1.38, 1.02, 1.46, 1.27, 1.92, 1.25, 2.46, 1.10, 2.57, 0.58, 2.66]],
	[0.40, [0.55, 1.28, 1.00, 1.36, 1.23, 1.76, 1.20, 2.26, 1.04, 2.42, 0.56, 2.54]],
	[1.60, [0.55, 1.20, 0.97, 1.26, 1.15, 1.50, 1.12, 1.88, 0.98, 2.04, 0.56, 2.12]],
	[2.40, [0.55, 1.14, 0.95, 1.16, 1.08, 1.32, 1.06, 1.64, 0.94, 1.76, 0.56, 1.80]],
	[2.62, [0.60, 1.12, 0.92, 1.12, 1.02, 1.26, 1.00, 1.54, 0.90, 1.62, 0.60, 1.64]],
]

static func sv(x: float, j: int) -> Vector2:
	for i in ST.size() - 1:
		if x <= float(ST[i + 1][0]) or i == ST.size() - 2:
			var t := clampf((x - float(ST[i][0])) / (float(ST[i + 1][0]) - float(ST[i][0])), 0.0, 1.0)
			var p: Array = ST[i][1]
			var q: Array = ST[i + 1][1]
			return Vector2(lerpf(p[j * 2], q[j * 2], t), lerpf(p[j * 2 + 1], q[j * 2 + 1], t))
	return Vector2.ZERO

## Point on hull side strip j (between section points j and j+1) at x, u 0..1 up the strip, side s, e metres proud.
static func hp(s: float, x: float, j: int, u: float, e := 0.0) -> Vector3:
	var p := sv(x, j).lerp(sv(x, j + 1), u)
	var n := hn(s, x, j)
	return Vector3(x, p.x * s, p.y) + n * e

static func hn(s: float, x: float, j: int) -> Vector3:
	var a := sv(x - 0.02, j)
	var b := sv(x + 0.02, j)
	var c := sv(x, j + 1)
	var m := sv(x, j)
	var n := Vector3(0.04, b.x - a.x, b.y - a.y).cross(Vector3(0, c.x - m.x, c.y - m.y)).normalized()
	if n.y < 0.0 and j != 4 or j == 4 and n.z < 0.0:
		n = -n
	return Vector3(n.x, n.y * s, n.z)

# ---------------------------------------------------------------- small helpers
static func disc(pt, T, c: Vector3, n: Vector3, r: float, col: Color, k := 12, team := false) -> void:
	var u := n.cross(Vector3(0, 0, 1))
	if u.length() < 0.05:
		u = Vector3(0, 1, 0)
	u = u.normalized()
	var v := n.cross(u).normalized()
	var p: Array = []
	for i in k:
		var t := TAU * i / k
		p.append(c + (u * cos(t) + v * sin(t)) * r)
	M.dpoly(pt, T, p, col, n, team)

static func bolt(pt, T, c: Vector3, n: Vector3, r := 0.022) -> void:
	disc(pt, T, c + n * 0.006, n, r, Color8(38, 34, 30), 8)
	disc(pt, T, c + n * 0.012 + Vector3(0, 0, r * 0.25), n, r * 0.6, CHIP.darkened(0.15), 6)

## Worn paint along an edge a-b: broken bright chips on the face with normal n; w = depth of wear into the face (dir d).
static func wear(pt, T, a: Vector3, b: Vector3, n: Vector3, d: Vector3, w := 0.03, den := 0.6) -> void:
	var ln := a.distance_to(b)
	var x := 0.0
	d = d.normalized()
	while x < ln:
		var l := rng.randf_range(0.03, 0.17)
		if rng.randf() < den:
			var p := a.lerp(b, x / ln)
			var q := a.lerp(b, minf(1.0, (x + l) / ln))
			var m := p.lerp(q, rng.randf_range(0.25, 0.75))
			M.dpoly(pt, T, [p + n * 0.008, q + n * 0.008, m + d * w * rng.randf_range(0.35, 1.0) + n * 0.008], CHIP.darkened(rng.randf_range(0.0, 0.22)), n)
		x += l + rng.randf_range(0.0, 0.07)

static func seam(pt, T, a: Vector3, b: Vector3, n: Vector3, col := Color8(48, 40, 32)) -> void:
	M.dline(pt, T, a + n * 0.006, b + n * 0.006, col, n)

static func pipe(pt, T, ps: Array, r: float, col: Color, n := 6) -> void:
	for i in ps.size() - 1:
		L.rod(pt, T, ps[i], ps[i + 1], r, L.rp(col), n)

static func octx(pt, T, x0: float, x1: float, hy: float, hz: float, ch: float, col: Color, opt := {}) -> void:
	var q := PackedVector2Array([Vector2(-hy + ch, -hz), Vector2(hy - ch, -hz), Vector2(hy, -hz + ch), Vector2(hy, hz - ch),
		Vector2(hy - ch, hz), Vector2(-hy + ch, hz), Vector2(-hy, hz - ch), Vector2(-hy, -hz + ch)])
	M.loft(pt, T, [[x0, q], [x1, q]], L.rp(col), opt)

## Plate: convex polygon pts, th thick along -n, with worn rim and bolts at the corners.
static func plate(S, T, pts: Array, th: float, col: Color, hd: bool, bolts := true, up := Vector3.ZERO) -> void:
	var pt := M.part(S, 1)
	var n := nrm(pts)
	if up != Vector3.ZERO and n.dot(up) < 0.0:
		n = -n
	M.prism(pt, T, pts, -n * th, L.rp(col))
	if not hd:
		return
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		wear(pt, T, a, b, n, c - (a + b) * 0.5, 0.035, 0.55)
		if bolts:
			bolt(pt, T, a.lerp(c, 0.2), n, 0.018)

# ---------------------------------------------------------------- wheel
static func lathe(pt, T, prof: Array, s: float, rc: float, yc: float, n: int, col: Color, inward := false) -> void:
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
			M.face(pt, T, [c0 * p.x + Vector3(0, s * p.y, 0), c1 * p.x + Vector3(0, s * p.y, 0), c1 * q.x + Vector3(0, s * q.y, 0),
				c0 * q.x + Vector3(0, s * q.y, 0)], ref, L.rp(col), {"edge": false})

static func wheel(S, T, c: Vector3, st: float, spin: float, hd: bool) -> void:
	var s := signf(c.y)
	var Tw := M.sub(T, c, st)
	var pt := M.part(S, 0)
	var half := [Vector2(0.48, 0.31), Vector2(0.54, 0.37), Vector2(0.63, 0.385), Vector2(0.70, 0.35), Vector2(0.74, 0.27), Vector2(0.757, 0.14), Vector2(0.762, 0.0)]
	var prof := half.duplicate()
	for i in range(half.size() - 2, -1, -1):
		prof.append(Vector2(half[i].x, -half[i].y))
	var n := 40 if hd else 20
	lathe(pt, Tw, prof, s, 0.6, 0.0, n, RUB)
	# chevron lugs: three jointed bars each side of the crown, running down on to the shoulder
	var nl := 15
	var lg := M.part(S, 0)
	var way := [Vector2(0.768, 0.02), Vector2(0.758, 0.16), Vector2(0.735, 0.285), Vector2(0.675, 0.372)]
	for ss: float in [-1.0, 1.0]:
		for i in nl:
			var t := spin + TAU * (i + (0.5 if ss > 0.0 else 0.0)) / nl
			for j in 3:
				var p: Vector2 = way[j]
				var q: Vector2 = way[j + 1]
				var ta := t + j * 0.085
				var tb := t + (j + 1) * 0.085
				var hw := 0.055
				var e := 0.028
				var g := func(v: Vector2, an: float) -> Vector3: return Vector3(cos(an) * (v.x + e), ss * (v.y + (e if j == 2 and v == q else 0.0)), sin(an) * (v.x + e))
				var pts := [g.call(p, ta - hw), g.call(q, tb - hw), g.call(q, tb + hw), g.call(p, ta + hw)]
				var am := (ta + tb) * 0.5
				M.prism(lg, Tw, pts, Vector3(-cos(am) * 0.05, -ss * (0.0 if j < 2 else 0.03), -sin(am) * 0.05), L.rp(RUB.lightened(0.05)), {"edge": hd})
	# rim: bead lip, deep dish, brake disc, spokes, hub
	var rm := M.part(S, 0)
	lathe(rm, Tw, [Vector2(0.49, 0.30), Vector2(0.475, 0.335), Vector2(0.445, 0.335)], s, 0.46, 0.2, n, RIM.lightened(0.12))
	lathe(rm, Tw, [Vector2(0.445, 0.335), Vector2(0.42, 0.10)], s, 0.6, 0.2, n, RIM)
	L.cylr(rm, Tw, 0, 0, s * 0.04, s * 0.09, 0.43, L.rp(BLK), 24, {"edge": false})
	L.cylr(rm, Tw, 0, 0, s * 0.09, s * 0.12, 0.31, L.rp(BRONZE), 24, {"edge": false})
	for i in 6:
		var t := spin + TAU * i / 6.0
		for d: float in [-0.1, 0.1]:
			L.beam(rm, Tw, Vector3(cos(t + d * 1.6) * 0.13, s * 0.2, sin(t + d * 1.6) * 0.13), Vector3(cos(t + d) * 0.44, s * 0.27, sin(t + d) * 0.44), 0.04, 0.045, L.rp(RIM.lightened(0.1)), {"edge": false})
	L.cylr(rm, Tw, 0, 0, s * 0.1, s * 0.27, 0.17, L.rp(DARK), 16, {"edge": false})
	L.cylr(rm, Tw, 0, 0, s * 0.27, s * 0.31, 0.10, L.rp(DARK.lightened(0.12)), 12, {"edge": false})
	var ny := Vector3(0, s, 0)
	if hd:
		for i in 6:
			var t := spin + TAU * i / 6.0
			disc(rm, Tw, Vector3(cos(t) * 0.135, s * 0.276, sin(t) * 0.135), ny, 0.015, STEEL, 6)
		for i in 18:
			var t := spin + TAU * i / 18.0
			disc(rm, Tw, Vector3(cos(t) * 0.46, s * 0.341, sin(t) * 0.46), ny, 0.009, STEEL.darkened(0.1), 5)
		for i in 40:   # raised ring on the sidewall
			var t := TAU * i / 40.0
			var t2 := TAU * (i + 1) / 40.0
			M.dline(pt, Tw, Vector3(cos(t) * 0.585, s * 0.386, sin(t) * 0.585), Vector3(cos(t2) * 0.585, s * 0.386, sin(t2) * 0.585), RUB.lightened(0.16), ny)

static func shock(S, T, a: Vector3, b: Vector3, r: float) -> void:
	var pt := M.part(S, 0)
	L.rod(pt, T, a, a.lerp(b, 0.55), r, L.rp(DARK), 8)
	L.rod(pt, T, a.lerp(b, 0.5), b, r * 0.55, L.rp(STEEL), 8)
	for i in 7:
		var c := a.lerp(b, 0.3 + 0.09 * i)
		var d := (b - a).normalized()
		L.rod(pt, T, c - d * 0.014, c + d * 0.014, r * 1.45, L.rp(DARK.lightened(0.14)), 8)

# ---------------------------------------------------------------- lamps and fittings
static func lampbox(S, T, c: Vector3, w: float, h: float, hd: bool) -> void:
	var pt := M.part(S, 2)
	L.bx(pt, T, c.x - 0.2, c.x, c.y - w, c.y + w, c.z - h, c.z + h, L.rp(BLK), Vector3(0, 0.05, 0.02))
	var n := Vector3(1, 0, 0)
	L.bx(pt, T, c.x, c.x + 0.05, c.y - w - 0.015, c.y + w + 0.015, c.z + h - 0.025, c.z + h + 0.01, L.rp(DARK))   # visor
	for s: float in [-1.0, 1.0]:
		var q := c + Vector3(0.008, s * w * 0.46, -0.005)
		var r := minf(w * 0.42, h * 0.76)
		disc(pt, T, q, n, r, STEEL, 14)
		disc(pt, T, q + n * 0.006, n, r * 0.8, glowc(Color8(58, 60, 62), LAMP) if broken(150.0) <= 0.0 or c.y < 0.0 else Color8(38, 40, 42), 14)
		if hd and lit > 0.5 and (broken(150.0) <= 0.0 or c.y < 0.0):
			disc(pt, T, q + n * 0.012, n, r * 0.28, Color8(196, 190, 170), 8)

static func smoke_tubes(S, T, c: Vector3, yaw: float, n: int, pitch: float, hd: bool) -> void:
	var pt := M.part(S, 2)
	var Tb := M.sub(T, c, yaw)
	L.bx(pt, Tb, -0.1, 0.1, -0.09 * n, 0.09 * n, -0.05, 0.03, L.rp(BLK))
	for i in n:
		var y := (i - (n - 1) * 0.5) * 0.15
		var d := Vector3(cos(pitch), 0.12 * (i - (n - 1) * 0.5), sin(pitch)).normalized()
		var p := Vector3(-0.02, y, 0.02)
		L.rod(pt, Tb, p, p + d * 0.42, 0.062, L.rp(DARK), 10)
		L.rod(pt, Tb, p + d * 0.34, p + d * 0.44, 0.073, L.rp(BLK), 10)
		L.rod(pt, Tb, p + d * 0.08, p + d * 0.11, 0.064, L.rp(DARK.lightened(0.15)), 10)
		if hd:
			disc(pt, Tb, p + d * 0.446, d, 0.05, DARK.lightened(0.25), 10)

# ---------------------------------------------------------------- launcher
static func pod(S, T, s: float, hd: bool, fired := 0) -> void:
	var pt := M.part(S, 3)
	var first: int = S.size() - 1
	var piv := M.wm(T, Vector3.ZERO)
	var c := Color8(54, 57, 63)
	octx(pt, T, -1.02, 0.80, 0.30, 0.37, 0.09, c)
	octx(pt, T, 0.74, 0.93, 0.325, 0.395, 0.10, c.lightened(0.06))
	octx(pt, T, -1.08, -0.98, 0.25, 0.32, 0.08, BLK)
	var n := Vector3(1, 0, 0)
	var q: Array = []
	for v in [Vector2(-0.2, -0.355), Vector2(0.2, -0.355), Vector2(0.285, -0.27), Vector2(0.285, 0.27), Vector2(0.2, 0.355), Vector2(-0.2, 0.355), Vector2(-0.285, 0.27), Vector2(-0.285, -0.27)]:
		q.append(Vector3(0.936, v.x, v.y))
	M.dpoly(pt, T, q, Color8(176, 172, 160), n)
	var rows := [3, 4, 3]
	var tn := -1
	for r in 3:
		for i in int(rows[r]):
			tn += 1
			var y: float = (i - (int(rows[r]) - 1) * 0.5) * (0.142 if r == 1 else 0.165)
			var p := Vector3(0.942, y, 0.215 - r * 0.215)
			disc(pt, T, p, n, 0.066, Color8(120, 116, 106), 14)
			disc(pt, T, p + n * 0.005, n, 0.054, Color8(24, 24, 26) if tn >= fired else Color8(9, 9, 10), 14)
			if hd and tn >= fired:   # the rocket's nose shows until that tube has fired
				disc(pt, T, p + n * 0.010 + Vector3(0, -0.006, -0.008), n, 0.032, Color8(74, 74, 74), 10)
				disc(pt, T, p + n * 0.014 + Vector3(0, -0.006, -0.004), n, 0.012, Color8(140, 134, 122), 6)
	var ny := Vector3(0, s, 0)
	for e: float in [-1.0, 1.0]:   # trunnion hub on both sides
		L.cylr(pt, T, 0.12, 0.05, e * 0.30, e * 0.335, 0.185, L.rp(c.lightened(0.05)), 20, {"edge": false})
		L.cylr(pt, T, 0.12, 0.05, e * 0.335, e * 0.36, 0.13, L.rp(BLK), 20, {"edge": false})
		L.cylr(pt, T, 0.12, 0.05, e * 0.36, e * 0.375, 0.075, L.rp(c.lightened(0.1)), 14, {"edge": false})
		M.dline(pt, T, Vector3(0.07, e * 0.38, 0.0), Vector3(0.17, e * 0.38, 0.1), BLK, Vector3(0, e, 0))
	if hd:
		_pod_detail(pt, T, s, c)
	for i in range(first, S.size()):
		var p: Dictionary = S[i]
		p.sum = p.sum * 1.17 - piv * 0.17 * float(p.n)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for k in w.size():
				w[k] = piv + (w[k] - piv) * 1.17
			fc.w = w
			fc.c = piv + (fc.c - piv) * 1.17
		for d in p.dec:
			for key in ["a", "b"]:
				if d.has(key):
					d[key] = piv + (d[key] - piv) * 1.17
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for k in dw.size():
					dw[k] = piv + (dw[k] - piv) * 1.17
				d.w = dw

static func _pod_detail(pt, T, s: float, c: Color) -> void:
	for e: float in [-1.0, 1.0]:   # raised step: runs along the lower front, up and round the hub
		var ps := [Vector2(0.74, -0.12), Vector2(0.42, -0.24), Vector2(0.0, -0.24), Vector2(-0.14, -0.1), Vector2(-0.14, 0.18), Vector2(-0.02, 0.27), Vector2(0.26, 0.27), Vector2(0.38, 0.14), Vector2(0.74, 0.14)]
		for i in ps.size() - 1:
			var ne := Vector3(0, e, 0)
			M.dline(pt, T, Vector3(ps[i].x, e * 0.309, ps[i].y), Vector3(ps[i + 1].x, e * 0.309, ps[i + 1].y), c.lightened(0.3), ne)
			M.dline(pt, T, Vector3(ps[i].x - 0.012, e * 0.309, ps[i].y - 0.012), Vector3(ps[i + 1].x - 0.012, e * 0.309, ps[i + 1].y - 0.012), c.darkened(0.55), ne)
	for e: float in [-1.0, 1.0]:
		var ne := Vector3(0, e, 0)
		var y := e * 0.306
		var lc := c.darkened(0.5)
		for x in [-0.78, -0.3, 0.5]:
			M.dline(pt, T, Vector3(x, y, -0.27), Vector3(x, y, 0.27), lc, ne)
			M.dline(pt, T, Vector3(x + 0.014, y, -0.27), Vector3(x + 0.014, y, 0.27), c.lightened(0.16), ne)
			for z in [-0.23, 0.23]:
				disc(pt, T, Vector3(x + 0.07, y, z), ne, 0.014, STEEL.darkened(0.25), 6)
		M.dpoly(pt, T, [Vector3(-0.7, y, -0.21), Vector3(-0.4, y, -0.21), Vector3(-0.4, y, -0.13), Vector3(-0.7, y, -0.13)], BLK, ne)
		for i in 6:
			M.dline(pt, T, Vector3(-0.68 + i * 0.05, y + e * 0.004, -0.2), Vector3(-0.68 + i * 0.05, y + e * 0.004, -0.14), c.lightened(0.1), ne)
		M.dpoly(pt, T, [Vector3(-0.68, y, 0.02), Vector3(-0.42, y, 0.02), Vector3(-0.42, y, 0.17), Vector3(-0.68, y, 0.17)], TEAM, ne, true)
		wear(pt, T, Vector3(0.93, e * 0.329, -0.29), Vector3(0.93, e * 0.329, 0.29), ne, Vector3(-1, 0, 0), 0.025, 0.5)
		wear(pt, T, Vector3(-1.0, y, 0.28), Vector3(0.72, y, 0.28), ne, Vector3(0, 0, -1), 0.014, 0.3)
	var nz := Vector3(0, 0, 1)
	for x in [-0.78, -0.3, 0.3]:
		M.dline(pt, T, Vector3(x, -0.21, 0.376), Vector3(x, 0.21, 0.376), c.darkened(0.5), nz)
	for x in [-0.6, 0.45]:   # lifting eyes
		L.bx(pt, T, x - 0.06, x + 0.06, -0.03, 0.03, 0.37, 0.42, L.rp(BLK))
	pipe(pt, T, [Vector3(-1.08, -s * 0.12, -0.1), Vector3(-1.2, -s * 0.2, -0.22), Vector3(-1.05, -s * 0.4, -0.38), Vector3(-0.5, -s * 0.52, -0.42)], 0.022, BLK)

static func launcher(S, T, a: Dictionary, hd: bool) -> void:
	var Ty := M.sub(T, Vector3(-0.45, 0, 3.06), f(a, "tyaw"))
	var pt := M.part(S, 2)
	L.cylz(pt, Ty, 0, 0, -0.14, 0.02, 0.42, L.rp(DARK), 24, {"edge": false})
	L.cylz(pt, Ty, 0, 0, 0.02, 0.10, 0.34, L.rp(MUD_D), 20, {"edge": false})
	if hd:
		for i in 16:
			var t := TAU * i / 16.0
			L.cylz(pt, Ty, cos(t) * 0.38, sin(t) * 0.38, 0.02, 0.045, 0.02, L.rp(STEEL), 6, {"edge": false})
	L.bx(pt, Ty, -0.32, 0.34, -0.34, 0.34, 0.08, 0.26, L.rp(MUD), Vector3(0.10, 0.06, 0.05))
	for s: float in [-1.0, 1.0]:   # yoke cheeks
		var ck := M.part(S, 2)
		var p := [Vector3(-0.26, s * 0.27, 0.2), Vector3(0.28, s * 0.27, 0.2), Vector3(0.22, s * 0.27, 0.62), Vector3(0.10, s * 0.27, 0.74), Vector3(-0.08, s * 0.27, 0.74), Vector3(-0.18, s * 0.27, 0.6)]
		M.prism(ck, Ty, p, Vector3(0, -s * 0.12, 0), L.rp(MUD))
		if hd:
			var ny := Vector3(0, s, 0)
			wear(ck, Ty, p[2], p[1], ny, Vector3(-1, 0, 0), 0.05, 0.7)
			wear(ck, Ty, p[4], p[5], ny, Vector3(1, 0, 0), 0.05, 0.7)
		L.bx(ck, Ty, 0.24, 0.38, s * 0.24 - 0.05, s * 0.24 + 0.05, 0.12, 0.44, L.rp(PALE), Vector3(0.08, 0, 0.01))
		shock(S, Ty, Vector3(-0.28, s * 0.09, 0.16), Vector3(0.18, s * 0.09, 0.86), 0.045)       # elevation rams
	L.cylr(pt, Ty, 0.0, 0.58, -0.40, 0.40, 0.09, L.rp(STEEL), 14, {"edge": false})
	var el := f(a, "elev", 0.6)
	var Tp := M.sub(Ty, Vector3(0, 0, 0.58), 0.0, el)
	var br := M.part(S, 2)
	L.bx(br, Tp, -0.30, 0.42, -0.14, 0.14, 0.07, 0.2, L.rp(DARK), Vector3(0.05, 0.05, 0.03))      # cradle between the pods
	L.bx(br, Tp, 0.02, 0.24, -0.42, 0.42, -0.05, 0.12, L.rp(DARK))
	L.bx(br, Tp, 0.12, 0.42, -0.11, 0.11, 0.2, 0.38, L.rp(BLK), Vector3(0.02, 0.05, 0.02))        # sight
	disc(br, Tp, Vector3(0.426, 0.0, 0.29), Vector3(1, 0, 0), 0.06, Color8(60, 96, 116), 12)
	disc(br, Tp, Vector3(0.432, 0.015, 0.31), Vector3(1, 0, 0), 0.02, Color8(170, 206, 220), 8)
	for s: float in [-1.0, 1.0]:
		var sd := 0 if s < 0.0 else 1
		if (a.get("off", [false, false]) as Array)[sd]:
			continue
		pod(S, M.sub(Tp, Vector3(-float(a.get("kick", [0.0, 0.0])[sd]), s * 0.78, 0.0)), s, hd, int(a.get("fired", [0, 0])[sd]))

# ---------------------------------------------------------------- vehicle
const BC := Vector3(-0.1, 0.0, 1.2)   # the sprung body turns about this point

static func bp(a: Dictionary, v: Vector3) -> Vector3:
	return M._rot({"yaw": 0.0, "pitch": f(a, "pitch"), "roll": f(a, "roll"), "pos": BC + Vector3(0, 0, f(a, "heave"))}, v - BC)

static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	var B := M.sub(M.sub(T, BC + Vector3(0, 0, f(a, "heave")), 0.0, f(a, "pitch"), f(a, "roll")), -BC)
	B["px"] = f(a, "px", 1.0)
	return B

## Tube n (0-9) of the pod on side s: [muzzle, breech, direction] in world metres.
static func tube(T: Dictionary, a: Dictionary, s: float, n: int) -> Array:
	var Ty := M.sub(M.sub(body(T, a), Vector3(0, 0, 0.12)), Vector3(-0.45, 0, 3.06), f(a, "tyaw"))
	var Tp := M.sub(Ty, Vector3(0, 0, 0.58), 0.0, f(a, "elev", 0.6))
	var row := 0 if n < 3 else (1 if n < 7 else 2)
	var y: float = (n - 1.0) * 0.165 if row == 0 else ((n - 4.5) * 0.142 if row == 1 else (n - 8.0) * 0.165)
	var o := Vector3(0, s * 0.78 + y * 1.17, (0.215 - row * 0.215) * 1.17)
	return [M.wm(Tp, o + Vector3(1.12, 0, 0)), M.wm(Tp, o + Vector3(-1.28, 0, 0)), M.wdir(Tp, Vector3(1, 0, 0))]

static func buggy(S: Array, T: Dictionary, a := {}) -> void:
	rng.seed = 41
	dmg = f(a, "dmg")
	mend = f(a, "mend", -1.0)
	lit = f(a, "lamp", 1.0)
	T["px"] = f(a, "px", 1.0)
	var hd := f(a, "hk", 1.0) >= 2.0
	var spin := -f(a, "D") / R
	var rc := L.rp(MUD)
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	var wz: Array = a.get("wz", [0.0, 0.0, 0.0, 0.0])
	var Tb := body(T, a)
	for s: float in [-1.0, 1.0]:
		var zf := float(wz[0 if s < 0.0 else 1])
		var zr := float(wz[2 if s < 0.0 else 3])
		wheel(S, T, Vector3(1.72, s * 1.47, R + zf), f(a, "steer") + s * f(a, "splay") + (0.10 * dmg * (1.0 - f(a, "trued")) if s > 0.0 else 0.0), spin, hd)
		if s < 0.0 and a.has("wheel_off"):
			var q: Array = a.wheel_off   # [position, yaw, roll]
			wheel(S, M.sub(T, q[0], q[1], 0.0, q[2]), Vector3(0, -0.0001, 0), 0.0, spin, hd)
		else:
			wheel(S, T, Vector3(-2.0, s * 1.50, R + zr), f(a, "splay") * -0.5, spin, hd)
		var dz := Vector3(0, 0, zf)
		# front: double wishbones, upright, damper, steering link
		var fr := M.part(S, 0)
		for dx: float in [-0.34, 0.34]:
			L.rod(fr, T, Vector3(1.72, s * 1.32, 0.62) + dz, bp(a, Vector3(1.72 + dx, s * 0.5, 0.82)), 0.055, L.rp(DARK), 8)
			L.rod(fr, T, Vector3(1.72, s * 1.32, 0.98) + dz, bp(a, Vector3(1.72 + dx, s * 0.55, 1.18)), 0.045, L.rp(DARK), 8)
		L.bx(fr, T, 1.6, 1.84, s * 1.29 - 0.07, s * 1.29 + 0.07, 0.52 + zf, 1.06 + zf, L.rp(DARK))
		L.rod(fr, T, Vector3(1.95, s * 1.3, 0.8) + dz, bp(a, Vector3(2.0, s * 0.45, 0.92)), 0.03, L.rp(STEEL), 6)
		L.rod(fr, T, Vector3(1.72, s * 1.25, 0.78) + dz, bp(a, Vector3(1.72, s * 0.4, 0.9)), 0.06, L.rp(BLK), 8)
		shock(S, T, bp(a, Vector3(1.55, s * 0.62, 1.45)), Vector3(1.66, s * 1.15, 0.7) + dz, 0.075)
		# rear: heavy cranked swing arm from a pivot drum under the hull to the hub
		var sw := M.part(S, 0)
		var piv := Vector3(-0.92, s * 0.86, 1.46)
		# the arm swings about its pivot drum so its far end stays on the hub
		var rise := bp(a, piv).z - piv.z
		var Ts := M.sub(M.sub(Tb, piv, 0.0, -(zr - rise) / 1.08 - f(a, "pitch")), -piv)
		L.cylr(sw, Ts, piv.x, piv.z, s * 0.55, s * 1.08, 0.27, L.rp(DARK), 22, {"edge": false})
		L.cylr(sw, Ts, piv.x, piv.z, s * 1.08, s * 1.13, 0.19, L.rp(STEEL.darkened(0.25)), 18, {"edge": false})
		L.cylr(sw, Ts, piv.x, piv.z, s * 1.13, s * 1.16, 0.09, L.rp(BLK), 12, {"edge": false})
		L.beam(sw, Ts, piv + Vector3(0, s * 0.08, 0), Vector3(-1.34, s * 0.98, 0.72), 0.2, 0.34, L.rp(DARK))
		L.beam(sw, Ts, Vector3(-1.24, s * 0.98, 0.74), Vector3(-2.0, s * 1.02, 0.76), 0.2, 0.28, L.rp(DARK))
		L.cylr(sw, Ts, -1.32, 0.74, s * 0.86, s * 1.11, 0.19, L.rp(DARK.lightened(0.08)), 16, {"edge": false})
		L.cylr(sw, Ts, -2.0, R, s * 0.86, s * 1.4, 0.17, L.rp(DARK.lightened(0.05)), 14, {"edge": false})
		if hd:
			var ny := Vector3(0, s, 0)
			var c0 := piv + Vector3(0, s * 0.19, 0)
			wear(sw, Ts, c0 + Vector3(-0.2, 0, 0.0), Vector3(-1.46, s * 1.085, 0.9), ny, Vector3(1, 0, 0), 0.04, 0.8)
			wear(sw, Ts, Vector3(-1.5, s * 1.085, 0.88), Vector3(-1.9, s * 1.12, 0.89), ny, Vector3(0, 0, -1), 0.04, 0.7)
			for i in 6:
				var t := TAU * i / 6.0
				disc(sw, Ts, Vector3(piv.x + cos(t) * 0.14, s * 1.137, piv.z + sin(t) * 0.14), ny, 0.016, CHIP, 6)
			pipe(sw, Ts, [Vector3(-0.8, s * 0.9, 1.72), Vector3(-1.1, s * 1.12, 1.3), Vector3(-1.45, s * 1.13, 0.96), Vector3(-1.9, s * 1.2, 0.94)], 0.016, BLK, 5)
		shock(S, T, bp(a, Vector3(-1.75, s * 0.7, 1.8)), Vector3(-1.72, s * 0.95, 0.88 + zr * 0.75), 0.085)
	# belly, gearbox, axle housings
	var S0: Array = S
	S = []
	var bl := M.part(S, 0)
	L.bx(bl, Tb, -2.35, 2.25, -0.58, 0.58, 1.06, 1.9, L.rp(BLK), Vector3(0.1, 0.5, 0.0))
	L.bx(bl, Tb, -1.2, 1.3, -0.62, 0.62, 0.92, 1.2, L.rp(DARK), Vector3(0.25, 0.25, 0.12))
	L.bx(bl, Tb, -2.3, -1.6, -0.5, 0.5, 1.5, 1.86, L.rp(DARK), Vector3(0.1, 0.15, 0.06))
	L.cylf(bl, Tb, -2.2, -0.9, 0.16, 1.22, L.rp(DARK), 14, {"edge": false})
	L.bx(bl, Tb, 1.35, 2.1, -0.42, 0.42, 0.78, 1.1, L.rp(DARK), Vector3(0.12, 0.12, 0.06))
	# side bodies
	for s: float in [-1.0, 1.0]:
		var pt := M.part(S, 1)
		var secs: Array = []
		for e: Array in ST:
			var v := PackedVector2Array()
			for j in 6:
				v.append(Vector2(s * float(e[1][j * 2]), float(e[1][j * 2 + 1])))
			secs.append([float(e[0]), v])
		M.loft(pt, Tb, secs, rc)
		_side_detail(S, pt, Tb, s, hd)
	_centre(S, Tb, hd)
	_front(S, Tb, hd)
	_rear(S, Tb, hd, a.get("whip", Vector2.ZERO))
	if dmg > 0.0:
		_damage(S, Tb, hd)
	_shape(S, T)
	S0.append_array(S)
	launcher(S0, M.sub(Tb, Vector3(0, 0, 0.12)), a, hd)
	for q: Array in a.get("loose", []):   # pods off their mount: [position, yaw, pitch, roll, side, fired]
		pod(S0, M.sub(T, q[0], q[1], q[2], q[3]), q[4], hd, int(q[5]))
	if f(a, "burn") > 0.0:
		_burn(S0, f(a, "burn"))
	for q: Dictionary in a.get("men", []):
		man(S0, T, q)
	if a.has("wheel_off") or dmg > 0.0 or a.has("loose"):
		for p in S0:
			for fc in p.f:
				var w: PackedVector3Array = fc.w
				for i in w.size():
					w[i].z = maxf(w[i].z, 0.0)
				fc.w = w

static func _bend(T: Dictionary, w: Vector3) -> Vector3:
	var c := cos(float(T.yaw))
	var n := sin(float(T.yaw))
	var x := w.x * c + w.y * n
	var y := (-w.x * n + w.y * c) * 1.07
	var z := w.z + 0.12 + 0.24 * clampf((x - 0.3) / 2.2, 0.0, 1.0) * clampf((w.z - 1.22) / 0.5, 0.0, 1.0)
	return Vector3(x * c - y * n, x * n + y * c, z)

static func _shape(S: Array, T: Dictionary) -> void:
	for p in S:
		p.sum = Vector3.ZERO
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			var m := Vector3.ZERO
			for i in w.size():
				w[i] = _bend(T, w[i])
				m += w[i]
			fc.w = w
			fc.c = m / w.size()
			p.sum += fc.c
		for d in p.dec:
			for key in ["a", "b"]:
				if d.has(key):
					d[key] = _bend(T, d[key])
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = _bend(T, dw[i])
				d.w = dw

static func _side_detail(S, pt, T, s: float, hd: bool) -> void:
	var ny := Vector3(0, s, 0)
	# grab rail along the front shoulder
	var rl := M.part(S, 2)
	if broken(106.0) > 0.0 and s > 0.0:
		pipe(rl, T, [hp(s, -0.18, 3, 0.5, 0.02), hp(s, -0.12, 3, 0.7, 0.12), hp(s, 0.4, 3, 0.7, 0.13), hp(s, 0.78, 3, 0.35, 0.24), hp(s, 0.95, 2, 0.9, 0.34)], 0.032, BLK, 8)
	else:
		pipe(rl, T, [hp(s, -0.18, 3, 0.5, 0.02), hp(s, -0.12, 3, 0.7, 0.12), hp(s, 0.4, 3, 0.7, 0.12), hp(s, 1.6, 3, 0.7, 0.11), hp(s, 1.9, 3, 0.7, 0.11), hp(s, 1.98, 3, 0.5, 0.01)], 0.032, BLK, 8)
	for x in [0.42, 1.2]:
		L.rod(rl, T, hp(s, x, 3, 0.5, 0.0), hp(s, x, 3, 0.7, 0.12), 0.024, L.rp(BLK), 6)
	# cooling louvre box with a black intake cowl
	var lv := M.part(S, 2)
	M.prism(lv, T, [hp(s, -2.06, 2, 0.22, 0.05), hp(s, -1.42, 2, 0.22, 0.05), hp(s, -1.42, 2, 0.82, 0.05), hp(s, -2.06, 2, 0.82, 0.05)], Vector3(0, -s * 0.06, 0), L.rp(BLK))
	for i in 4:
		var u := 0.31 + i * 0.12
		var b0 := hp(s, -1.76, 2, u, 0.065)
		var b1 := hp(s, -1.48, 2, u, 0.065)
		L.rod(lv, T, b0, b1, 0.017, L.rp(STEEL), 5)
	L.bx(lv, T, -2.12, -1.84, minf(s * 1.24, s * 1.36), maxf(s * 1.24, s * 1.36), 2.13, 2.39, L.rp(BLK), Vector3(0.03, 0.03, 0.02))
	# steel door handle / step
	var hs := M.part(S, 2)
	M.prism(hs, T, [hp(s, -0.52, 2, 0.12, 0.05), hp(s, -0.38, 2, 0.12, 0.05), hp(s, -0.38, 2, 0.86, 0.05), hp(s, -0.52, 2, 0.86, 0.05)], Vector3(0, -s * 0.05, 0), L.rp(STEEL))
	# amber side marker
	M.dpoly(pt, T, [hp(s, -0.2, 2, 0.0, 0.012), hp(s, -0.04, 2, 0.0, 0.012), hp(s, -0.04, 2, 0.2, 0.012), hp(s, -0.2, 2, 0.2, 0.012)], AMBER, ny)
	# team panel
	M.dpoly(pt, T, [hp(s, -2.56, 2, 0.32, 0.01), hp(s, -2.2, 2, 0.32, 0.01), hp(s, -2.2, 2, 0.74, 0.01), hp(s, -2.56, 2, 0.74, 0.01)], TEAM, ny, true)
	# lower armour strip on the front fender
	M.dpoly(pt, T, [hp(s, 0.35, 1, 0.42, 0.01), hp(s, 1.75, 1, 0.35, 0.01), hp(s, 1.75, 1, 0.95, 0.01), hp(s, 0.35, 1, 0.92, 0.01)], MUD_D.darkened(0.1), hn(s, 1.0, 1))
	if not hd:
		return
	M.dpoly(hs, T, [hp(s, -0.475, 2, 0.24, 0.062), hp(s, -0.425, 2, 0.24, 0.062), hp(s, -0.425, 2, 0.74, 0.062), hp(s, -0.475, 2, 0.74, 0.062)], BLK, ny)
	# dust and rubbed patches: soft, irregular
	for i in 20:
		var j := [1, 2, 2, 2, 3, 4][i % 6] as int
		var x := rng.randf_range(-2.6, 2.3)
		var u := rng.randf_range(0.15, 0.85)
		var w := rng.randf_range(0.14, 0.48)
		var h := rng.randf_range(0.05, 0.16)
		var p: Array = []
		for k in 8:
			var t := TAU * k / 8.0
			var rr := rng.randf_range(0.55, 1.0)
			p.append(hp(s, clampf(x + cos(t) * w * rr, -2.62, 2.36), j, clampf(u + sin(t) * h * rr / 0.42, 0.02, 0.98), 0.007))
		var c := MUD.lightened(0.16) if i % 3 else MUD.darkened(0.22)
		M.dpoly(pt, T, p, Color(c.r, c.g, c.b, 0.22), hn(s, x, j))
	# panel joints that follow the hull, with bolts either side
	for x in [-1.15, -0.62, 0.02, 1.05, 2.1]:
		for j in [1, 2, 3, 4]:
			seam(pt, T, hp(s, x, j, 0.0), hp(s, x, j, 1.0), hn(s, x, j))
	for x in [-2.45, -2.28, -1.24, -1.06, -0.7, 0.11, 0.96, 1.14, 2.02, 2.2]:
		bolt(pt, T, hp(s, x, 2, 0.12), hn(s, x, 2), 0.017)
		bolt(pt, T, hp(s, x, 2, 0.9), hn(s, x, 2), 0.017)
	for x in [0.45, 0.85, 1.3, 1.65]:
		bolt(pt, T, hp(s, x, 1, 0.66), hn(s, x, 1), 0.026)
	# engraved door: inset outline on the cab side
	var dr := [[-0.02, 0.1], [0.86, 0.1], [0.86, 0.86], [-0.02, 0.86]]
	# worn paint along the shoulder, chine, lower edge and tail
	for i in ST.size() - 1:
		var x0: float = ST[i][0]
		var x1: float = ST[i + 1][0]
		var xm := (x0 + x1) * 0.5
		wear(pt, T, hp(s, x0, 2, 1.0), hp(s, x1, 2, 1.0), hn(s, xm, 2), Vector3(0, 0, -1), 0.035, 0.26)
		wear(pt, T, hp(s, x0, 3, 0.0), hp(s, x1, 3, 0.0), hn(s, xm, 3), hp(s, xm, 3, 1.0) - hp(s, xm, 3, 0.0), 0.03, 0.2)
		wear(pt, T, hp(s, x0, 3, 1.0), hp(s, x1, 3, 1.0), hn(s, xm, 3), hp(s, xm, 3, 0.0) - hp(s, xm, 3, 1.0), 0.03, 0.3)
		wear(pt, T, hp(s, x0, 2, 0.0), hp(s, x1, 2, 0.0), hn(s, xm, 2), Vector3(0, 0, 1), 0.03, 0.22)
		wear(pt, T, hp(s, x0, 1, 0.0), hp(s, x1, 1, 0.0), hn(s, xm, 1), Vector3(0, s, 1), 0.045, 0.4)
	for i in 16:   # scratches
		var x := rng.randf_range(-2.6, 2.2)
		var u := rng.randf_range(0.1, 0.9)
		var d := rng.randf_range(0.03, 0.16)
		M.dline(pt, T, hp(s, x, 2, u, 0.008), hp(s, x + d, 2, clampf(u + rng.randf_range(-0.12, 0.12), 0.02, 0.98), 0.008), Color(CHIP.r, CHIP.g, CHIP.b, 0.55), ny)
	# rear access hatch outline, tie-downs
	for x: float in [-2.5, 2.25]:
		var h := M.part(S, 2)
		pipe(h, T, [hp(s, x - 0.06, 1, 0.8, 0.0), hp(s, x - 0.05, 1, 0.8, 0.07), hp(s, x + 0.05, 1, 0.8, 0.07), hp(s, x + 0.06, 1, 0.8, 0.0)], 0.014, BLK, 5)

static func _centre(S, T, hd: bool) -> void:
	# spine hull between the side bodies: rear deck, cab, long armoured bonnet
	var pt := M.part(S, 1)
	var secs: Array = []
	for e: Array in [[-2.7, 0.62, 0.55, 2.1, 2.50], [-1.5, 0.66, 0.6, 2.1, 2.62], [-1.25, 0.74, 0.62, 2.1, 2.88], [0.15, 0.74, 0.58, 2.1, 2.92], [0.75, 0.68, 0.5, 1.9, 2.62], [1.55, 0.60, 0.44, 1.7, 2.18], [2.3, 0.58, 0.42, 1.55, 1.82]]:
		secs.append([e[0], PackedVector2Array([Vector2(-e[1], e[3]), Vector2(e[1], e[3]), Vector2(e[1], lerpf(e[3], e[4], 0.6)), Vector2(e[2], e[4]), Vector2(-e[2], e[4]), Vector2(-e[1], lerpf(e[3], e[4], 0.6))])])
	M.loft(pt, T, secs, L.rp(MUD))
	# armour shell round the launcher ring: pale worn shoulder plates with a dark gap below them
	L.bx(pt, T, -1.3, 0.35, -0.92, 0.92, 2.56, 2.72, L.rp(BLK), Vector3(0.1, 0.1, 0.04))
	for s: float in [-1.0, 1.0]:
		var A := Vector3(-1.42, s * 1.04, 2.70)
		var B := Vector3(0.10, s * 1.08, 2.68)
		var C := Vector3(0.62, s * 0.86, 2.62)
		var D := Vector3(0.24, s * 0.44, 2.99)
		var E := Vector3(-1.12, s * 0.46, 3.02)
		plate(S, T, [A, B, D, E], 0.09, PALE, hd, true, Vector3(0, s, 1))
		plate(S, T, [B, C, Vector3(0.66, s * 0.5, 2.78), D], 0.09, MUD.lightened(0.08), hd, false, Vector3(1, s, 1))
		plate(S, T, [A, B, Vector3(0.06, s * 1.1, 2.58), Vector3(-1.38, s * 1.06, 2.60)], 0.05, MUD, hd, false, Vector3(0, s, 0.0))
		# reactive bricks lying on the shoulder
		for i in 2:
			var x := -1.16 + i * 0.44
			var p := [Vector3(x, s * 0.98, 2.80), Vector3(x + 0.38, s * 0.98, 2.80), Vector3(x + 0.38, s * 0.62, 3.03), Vector3(x, s * 0.62, 3.03)]
			plate(S, T, p, 0.07, PALE.lightened(0.06), hd, true, Vector3(0, s, 1))
		# deep bevelled port in the front cheek
		var n := nrm([B, C, D])
		if n.dot(Vector3(1, s, 1)) < 0.0:
			n = -n
		var cc := (B + C + D + Vector3(0.66, s * 0.5, 2.78)) * 0.25
		var pp := M.part(S, 1)
		var q: Array = []
		for w: Vector3 in [B, C, Vector3(0.66, s * 0.5, 2.78), D]:
			q.append(cc.lerp(w, 0.4) + n * 0.015)
		M.dpoly(pp, T, q, Color8(30, 27, 24), n)
	var top := M.part(S, 1)
	M.prism(top, T, [Vector3(-1.12, -0.46, 3.02), Vector3(0.24, -0.46, 2.99), Vector3(0.24, 0.46, 2.99), Vector3(-1.12, 0.46, 3.02)], Vector3(0, 0, -0.12), L.rp(MUD))
	# twin armoured rails from the roof down to the nose, vision block between them
	var path := [Vector2(0.10, 3.12), Vector2(0.72, 2.86), Vector2(1.55, 2.42), Vector2(2.42, 2.00)]
	for s: float in [-1.0, 1.0]:
		var rp := M.part(S, 2)
		for i in 3:
			var p: Vector2 = path[i]
			var q: Vector2 = path[i + 1]
			var y0 := s * (0.44 - i * 0.02)
			L.beam(rp, T, Vector3(p.x, y0, p.y - 0.05), Vector3(q.x, y0, q.y - 0.05), 0.17, 0.24, L.rp(MUD.lightened(0.05) if i != 1 else PALE.darkened(0.08)))
			var up := Vector3(-(q.y - p.y), 0, q.x - p.x).normalized()
			if hd:
				for e: float in [-0.085, 0.085]:
					wear(rp, T, Vector3(p.x, y0 + e, p.y - 0.05) + up * 0.121, Vector3(q.x, y0 + e, q.y - 0.05) + up * 0.121, up, Vector3(0, -e, 0), 0.04, 0.75)
				for k in 2:
					bolt(rp, T, Vector3(lerpf(p.x, q.x, 0.25 + 0.5 * k), y0, lerpf(p.y, q.y, 0.25 + 0.5 * k) - 0.05) + up * 0.121, up, 0.024)
		# hinge drums where the rail breaks
		L.cylr(rp, T, 0.72, 2.84, s * 0.32, s * 0.60, 0.11, L.rp(DARK), 12, {"edge": false})
		L.cylr(rp, T, 1.55, 2.39, s * 0.32, s * 0.60, 0.10, L.rp(STEEL), 12, {"edge": false})
		L.bx(rp, T, 0.95, 1.35, s * 0.62 - 0.05, s * 0.62 + 0.05, 2.34, 2.46, L.rp(DARK), Vector3(0.1, 0.05, 0.01))
	var vb := M.part(S, 2)
	L.beam(vb, T, Vector3(0.45, 0, 2.83), Vector3(0.86, 0, 2.62), 0.62, 0.12, L.rp(BLK))
	var vn := Vector3(0.21, 0, 0.41).normalized()
	for i in 3:
		var y := -0.2 + 0.2 * i
		var g := [Vector3(0.52, y - 0.08, 2.80), Vector3(0.79, y - 0.08, 2.662), Vector3(0.79, y + 0.08, 2.662), Vector3(0.52, y + 0.08, 2.80)]
		var gg: Array = []
		for w: Vector3 in g:
			gg.append(w + vn * 0.075)
		M.dpoly(vb, T, gg, Color8(34, 46, 54), vn)
		M.dline(vb, T, gg[0] + vn * 0.005, gg[3] + vn * 0.005, Color8(96, 122, 132), vn)
	# overlapping steel bonnet plates
	for i in 3:
		var x0 := 0.98 + i * 0.44
		var x1 := x0 + 0.47
		var z0 := 2.625 - i * 0.215
		var z1 := z0 - 0.235
		var hw := 0.33
		for k: float in [-1.0, 1.0]:
			plate(S, T, [Vector3(x0, k * 0.015, z0), Vector3(x1, k * 0.015, z1), Vector3(x1, k * (hw - 0.03 * i), z1 - 0.015), Vector3(x0, k * hw, z0 - 0.015)], 0.07, STEEL if i != 0 else PALE, hd, true, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:   # clamps and tow eyes on the bonnet sides
		var tw := M.part(S, 2)
		L.bx(tw, T, 1.78, 2.0, s * 0.74 - 0.04, s * 0.74 + 0.04, 1.96, 2.12, L.rp(DARK), Vector3(0.08, 0.02, 0))
		pipe(tw, T, [Vector3(1.86, s * 0.68, 2.1), Vector3(1.88, s * 0.68, 2.2), Vector3(1.88, s * 0.80, 2.2), Vector3(1.86, s * 0.80, 2.1)], 0.018, STEEL)
	smoke_tubes(S, T, Vector3(0.88, 0.76, 2.42), 0.25, 3, 1.0, hd)
	smoke_tubes(S, T, Vector3(0.88, -0.76, 2.42), -0.25, 2, 1.2, hd)
	smoke_tubes(S, T, Vector3(-1.62, 0.92, 2.66), 1.15, 4, 0.7, hd)
	smoke_tubes(S, T, Vector3(-1.62, -0.92, 2.66), -1.15, 4, 0.7, hd)
	# glass dome beacon in a steel seat, left shoulder
	var dm := M.part(S, 2)
	L.cylz(dm, T, 1.72, -0.86, 2.02, 2.13, 0.13, L.rp(STEEL), 16, {"edge": false})
	L.cylz(dm, T, 1.72, -0.86, 2.13, 2.27, 0.095, L.rp(Color8(188, 196, 198)), 16, {"edge": false})
	L.cylz(dm, T, 1.72, -0.86, 2.27, 2.35, 0.095, L.rp(Color8(210, 218, 220)), 16, {"edge": false}, 0.05)
	L.cylz(dm, T, 1.72, -0.86, 2.35, 2.375, 0.05, L.rp(Color8(236, 240, 240)), 12, {"edge": false}, 0.01)

static func _front(S, T, hd: bool) -> void:
	var X := Vector3(1, 0, 0)
	var pt := M.part(S, 1)
	# recessed radiator between the fender horns
	L.bx(pt, T, 2.1, 2.36, -0.56, 0.56, 1.2, 1.84, L.rp(BLK))
	for i in 6:
		L.bx(pt, T, 2.36, 2.42, -0.36, 0.36, 1.42 + i * 0.062, 1.447 + i * 0.062, L.rp(DARK.lightened(0.05)), Vector3.ZERO, {"edge": false})
	L.bx(pt, T, 2.34, 2.46, -0.42, 0.42, 1.79, 1.86, L.rp(STEEL))
	L.bx(pt, T, 2.2, 2.66, -0.62, 0.62, 1.06, 1.24, L.rp(MUD), Vector3(0.08, 0, 0.02))
	L.bx(pt, T, 2.3, 2.58, -0.17, 0.17, 1.22, 1.42, L.rp(MUD), Vector3(0.14, 0, 0.04))
	for s: float in [-1.0, 1.0]:
		lampbox(S, T, Vector3(2.76, s * 0.83, 1.68), 0.17, 0.115, hd)
		lampbox(S, T, Vector3(2.60, s * 0.37, 1.33), 0.135, 0.085, hd)
		# black vertical duct in the horn face
		var d := M.part(S, 2)
		L.bx(d, T, 2.60, 2.67, s * 0.80 - 0.09, s * 0.80 + 0.09, 1.22, 1.53, L.rp(BLK), Vector3(0.02, 0, 0.02))
		M.dpoly(d, T, [Vector3(2.50, s * 0.60 - 0.05, 1.50), Vector3(2.50, s * 0.60 + 0.05, 1.50), Vector3(2.50, s * 0.60 + 0.05, 1.56), Vector3(2.50, s * 0.60 - 0.05, 1.56)], AMBER, X)
		# hook under the horn
		pipe(d, T, [Vector3(2.55, s * 0.8, 1.13), Vector3(2.58, s * 0.8, 1.02), Vector3(2.7, s * 0.8, 1.0), Vector3(2.75, s * 0.8, 1.05)], 0.028, BLK)
		if hd:
			wear(pt, T, Vector3(2.621, s * 0.6, 1.63), Vector3(2.621, s * 0.6, 1.14), X, Vector3(0, s, 0), 0.05, 0.8)
			wear(pt, T, Vector3(2.621, s * 1.01, 1.52), Vector3(2.621, s * 1.01, 1.27), X, Vector3(0, -s, 0), 0.05, 0.8)
			wear(pt, T, Vector3(2.621, s * 0.62, 1.12), Vector3(2.621, s * 0.91, 1.12), X, Vector3(0, 0, 1), 0.05, 0.8)
			for z in [1.16, 1.58]:
				bolt(pt, T, Vector3(2.622, s * 0.66, z), X, 0.02)
			pipe(d, T, [Vector3(2.4, s * 0.5, 1.72), Vector3(2.52, s * 0.52, 1.66), Vector3(2.46, s * 0.55, 1.5), Vector3(2.4, s * 0.5, 1.3)], 0.018, BLK, 5)
	if hd:
		wear(pt, T, Vector3(2.655, -0.6, 1.075), Vector3(2.655, 0.6, 1.075), X, Vector3(0, 0, 1), 0.05, 0.8)
		for y in [-0.45, -0.15, 0.15, 0.45]:
			bolt(pt, T, Vector3(2.64, y, 1.13), X, 0.022)
	# hinged steel skid plate slung under the nose, on two struts
	for s: float in [-1.0, 1.0]:
		var st := M.part(S, 0)
		L.rod(st, T, Vector3(2.3, s * 0.36, 1.08), Vector3(2.62, s * 0.36, 0.84), 0.06, L.rp(DARK), 8)
		plate(S, T, [Vector3(2.76, s * 0.52, 0.86), Vector3(2.5, s * 1.0, 0.98), Vector3(2.2, s * 0.98, 0.94), Vector3(2.3, s * 0.52, 0.78)], 0.07, DARK, hd, true, Vector3(0, 0, 1))
	plate(S, T, [Vector3(2.86, -0.66, 0.87), Vector3(2.86, 0.66, 0.87), Vector3(2.62, 0.66, 0.92), Vector3(2.62, -0.66, 0.92)], 0.08, STEEL, hd, true, Vector3(0, 0, 1))
	plate(S, T, [Vector3(2.86, -0.66, 0.86), Vector3(2.86, 0.66, 0.86), Vector3(2.5, 0.54, 0.32), Vector3(2.5, -0.54, 0.32)], 0.09, DARK.lightened(0.05), hd, true, X)
	for s: float in [-1.0, 1.0]:
		plate(S, T, [Vector3(2.86, s * 0.66, 0.86), Vector3(2.5, s * 0.54, 0.32), Vector3(1.9, s * 0.54, 0.42), Vector3(2.2, s * 0.72, 0.84)], 0.06, DARK, hd, false, Vector3(0, s, 0))
		var sh := M.part(S, 2)
		L.bx(sh, T, 2.66, 2.80, s * 0.32 - 0.05, s * 0.32 + 0.05, 0.6, 0.7, L.rp(STEEL))
		var q: Array = []
		for i in 9:
			var t := PI * 0.5 + TAU * i / 8.0
			q.append(Vector3(2.82, s * 0.32 + cos(t) * 0.075, 0.56 + sin(t) * 0.085))
		pipe(sh, T, q, 0.02, STEEL)

static func _rear(S, T, hd: bool, whip := Vector2.ZERO) -> void:
	var Z := Vector3(0, 0, 1)
	var pt := M.part(S, 2)
	# engine deck: raised cover with grille, fan and hatches
	L.bx(pt, T, -2.6, -1.58, -0.52, 0.52, 2.5, 2.70, L.rp(MUD), Vector3(0.12, 0.08, 0.08))
	M.dpoly(pt, T, [Vector3(-2.42, -0.36, 2.706), Vector3(-1.80, -0.36, 2.706), Vector3(-1.80, 0.36, 2.706), Vector3(-2.42, 0.36, 2.706)], BLK, Z)
	for i in (9 if hd else 4):
		var x := lerpf(-2.38, -1.84, float(i) / (8.0 if hd else 3.0))
		L.bx(pt, T, x - 0.018, x + 0.018, -0.36, 0.36, 2.705, 2.73, L.rp(STEEL.darkened(0.25)), Vector3.ZERO, {"edge": false})
	for s: float in [-1.0, 1.0]:   # black deck rails
		pipe(pt, T, [Vector3(-2.62, s * 0.58, 2.55), Vector3(-2.58, s * 0.58, 2.84), Vector3(-1.72, s * 0.58, 2.88), Vector3(-1.66, s * 0.58, 2.62)], 0.03, BLK, 8)
	# air bottle on the right shoulder in two clamps, stowage bin on the left
	var bt := M.part(S, 2)
	L.cylf(bt, T, -2.72, -2.02, 0.145, 2.70, L.rp(MUD), 20, {"edge": false}, -1.0, 0.90)
	L.cylf(bt, T, -2.02, -1.94, 0.145, 2.70, L.rp(DARK), 20, {"edge": false}, 0.10, 0.90)
	L.cylf(bt, T, -2.80, -2.72, 0.09, 2.70, L.rp(MUD), 20, {"edge": false}, 0.145, 0.90)
	for x in [-2.56, -2.2]:
		L.cylf(bt, T, x - 0.025, x + 0.025, 0.156, 2.70, L.rp(BLK), 20, {"edge": false}, -1.0, 0.90)
		L.bx(bt, T, x - 0.05, x + 0.05, 0.78, 1.02, 2.52, 2.58, L.rp(BLK))
	L.bx(bt, T, -2.62, -1.98, -1.06, -0.70, 2.52, 2.80, L.rp(MUD_D), Vector3(0.02, 0.02, 0.03))
	pipe(bt, T, [Vector3(-1.94, 0.9, 2.7), Vector3(-1.84, 0.86, 2.72), Vector3(-1.78, 0.7, 2.64), Vector3(-1.72, 0.5, 2.62)], 0.018, BLK)
	# whip aerial, bent back by the wind
	var an := M.part(S, 2)
	var b := Vector3(-2.66, 1.0, 2.52)
	L.cylz(an, T, b.x, b.y, 2.50, 2.86, 0.045, L.rp(BLK), 10, {"edge": false})
	for i in 4:
		L.cylz(an, T, b.x, b.y, 2.86 + i * 0.035, 2.88 + i * 0.035, 0.05 - i * 0.005, L.rp(DARK), 10, {"edge": false})
	var q := Vector3(b.x, b.y, 2.98)
	for i in range(1, 6 if broken(148.0) > 0.0 else 13):
		var t := i / 12.0
		var p := Vector3(b.x - (0.75 + whip.x) * t * t, b.y + whip.y * t * t, 2.98 + 1.5 * t - 0.12 * t * t)
		L.rod(an, T, q, p, lerpf(0.020, 0.012, t) if f(T, "px", 1.0) > 2.0 else 0.052 / minf(1.0, f(T, "px", 1.0)), L.rp(DARK), 6)
		q = p
	# tail: door, lamps, tow gear
	var tl := M.part(S, 2)
	var nx := Vector3(-1, 0, 0)
	L.bx(tl, T, -2.86, -2.66, -0.62, 0.62, 1.98, 2.46, L.rp(MUD_D), Vector3(0, 0.06, 0.03))
	L.bx(tl, T, -2.92, -2.84, -0.44, 0.44, 2.04, 2.36, L.rp(MUD), Vector3(0, 0.02, 0.02))
	for i in 5:
		L.bx(tl, T, -2.94, -2.91, -0.34, 0.34, 2.10 + i * 0.045, 2.125 + i * 0.045, L.rp(BLK), Vector3.ZERO, {"edge": false})
	for s: float in [-1.0, 1.0]:
		L.bx(tl, T, -2.93, -2.84, s * 0.84 - 0.1, s * 0.84 + 0.1, 2.12, 2.36, L.rp(BLK))
		disc(tl, T, Vector3(-2.936, s * 0.84, 2.29), nx, 0.05, glowc(Color8(74, 24, 22), Color8(206, 44, 34)), 12)
		disc(tl, T, Vector3(-2.936, s * 0.84, 2.18), nx, 0.04, AMBER, 12)
		L.rod(tl, T, Vector3(-2.3, s * 0.4, 1.7), Vector3(-2.72, s * 0.4, 1.52), 0.055, L.rp(DARK), 8)
		if hd:
			for z in [2.06, 2.42]:
				bolt(tl, T, Vector3(-2.866, s * 0.55, z), nx, 0.02)
	L.bx(tl, T, -2.78, -2.66, -0.56, 0.56, 1.45, 1.6, L.rp(STEEL), Vector3(0, 0.02, 0.02))
	L.rod(tl, T, Vector3(-2.78, 0, 1.52), Vector3(-2.92, 0, 1.52), 0.05, L.rp(DARK), 8)
	if hd:
		var c := M.part(S, 2)
		for s: float in [-1.0, 1.0]:
			L.cylf(c, T, -2.62, -1.5, 0.075, 1.72, L.rp(STEEL.darkened(0.35)), 12, {"edge": false}, -1.0, s * 0.42)
			L.cylf(c, T, -2.72, -2.62, 0.085, 1.72, L.rp(STEEL.darkened(0.55)), 12, {"edge": false}, -1.0, s * 0.42)

# ---------------------------------------------------------------- damage
static func ragged(pt, T, c: Vector3, n: Vector3, r: float, col: Color, k := 11, squash := 1.0) -> void:
	var u := n.cross(Vector3(0, 0, 1))
	u = Vector3(0, 1, 0) if u.length() < 0.05 else u.normalized()
	var v := n.cross(u).normalized()
	var p: Array = []
	for i in k:
		var t := TAU * i / k
		p.append(c + (u * cos(t) + v * sin(t) * squash) * r * rng.randf_range(0.55, 1.0))
	M.dpoly(pt, T, p, col, n)

## Shell hole: soot halo, torn black hole, bright bent metal at its rim.
static func hole(pt, T, c: Vector3, n: Vector3, r: float) -> void:
	ragged(pt, T, c + n * 0.014, n, r * 2.7, Color(0.10, 0.09, 0.08, 0.50), 12)
	ragged(pt, T, c + n * 0.016, n, r * 1.9, Color(0.08, 0.07, 0.065, 0.62), 11)
	ragged(pt, T, c + n * 0.020, n, r * 1.18, CHIP, 9)
	ragged(pt, T, c + n * 0.026, n, r, Color8(16, 14, 13), 9)

static func _damage(S, T, hd: bool) -> void:
	var pt := M.part(S, 3)
	var none := M.part([], 3)   # mended parts are drawn here and dropped, so the random wear after them stays put
	# last number: the repair frame that closes it
	for q: Array in [[1.0, -1.75, 2, 0.6, 0.15, 144], [1.0, 0.30, 2, 0.45, 0.20, 108], [1.0, 1.30, 2, 0.6, 0.11, 62], [1.0, -0.9, 3, 0.5, 0.09, 120], [-1.0, -0.75, 2, 0.5, 0.17, 60], [-1.0, 1.55, 3, 0.4, 0.13, 36], [-1.0, -2.2, 2, 0.4, 0.10, 80], [1.0, 2.0, 3, 0.5, 0.13, 68]]:
		var b := broken(q[5])
		hole(pt if b > 0.0 else none, T, hp(q[0], q[1], q[2], q[3]), hn(q[0], q[1], q[2]), q[4] * maxf(b, 0.01))
	# oil and soot streaks running down from the holes
	for q: Array in [[1.0, 0.30, 108], [1.0, -1.75, 144], [-1.0, -0.75, 60]]:
		var s: float = q[0]
		var x: float = q[1]
		if broken(q[2]) > 0.0:
			M.dpoly(pt, T, [hp(s, x - 0.13, 2, 0.45, 0.012), hp(s, x + 0.13, 2, 0.45, 0.012), hp(s, x + 0.05, 2, 0.02, 0.012), hp(s, x - 0.04, 2, 0.02, 0.012)], Color(0.07, 0.06, 0.05, 0.6 * broken(q[2])), hn(s, x, 2))
	# engine deck: blown grille with a torn cover plate standing up
	var dk := broken(142.0)
	ragged(pt if dk > 0.0 else none, T, Vector3(-2.1, 0.05, 2.745), Vector3(0, 0, 1), 0.46 * maxf(dk, 0.01), Color(0.07, 0.06, 0.06, 0.9), 12)
	plate(S if dk > 0.0 else [], T, [Vector3(-2.52, -0.4, 2.72), Vector3(-1.95, -0.48, 2.74), Vector3(-2.0, -0.62, 2.74 + 0.42 * dk), Vector3(-2.45, -0.60, 2.72 + 0.34 * dk)], 0.05, MUD_D.darkened(0.25), hd, false, Vector3(0, 1, 0.4))
	# bonnet plate buckled upward, bare hole beneath
	var bn := broken(70.0)
	ragged(pt if bn > 0.0 else none, T, Vector3(1.95, 0.17, 2.19), Vector3(0.42, 0, 0.9).normalized(), 0.26 * maxf(bn, 0.01), Color8(18, 16, 15), 9)
	plate(S if bn > 0.0 else [], T, [Vector3(1.72, 0.04, 2.36), Vector3(2.12, 0.02, 2.20 + 0.22 * bn), Vector3(2.16, 0.33, 2.18 + 0.32 * bn), Vector3(1.76, 0.36, 2.34 + 0.06 * bn)], 0.05, STEEL.darkened(0.3), hd, false, Vector3(0, 0, 1))
	# roof armour cracked on the right
	var rf := broken(114.0)
	hole(pt if rf > 0.0 else none, T, Vector3(-0.72, 0.80, 2.90), Vector3(0, 0.45, 0.89), 0.15 * maxf(rf, 0.01))
	if broken(144.0) > 0.0:
		pipe(M.part(S, 2), T, [Vector3(-1.9, 0.95, 2.56), Vector3(-1.75, 1.22, 2.5), Vector3(-1.68, 1.36, 2.2), Vector3(-1.72, 1.35, 1.9)], 0.022, BLK)

## Burnt out: every colour sinks to char, with rust and pale ash patches left by the heat.
static func _burn(S: Array, amt: float) -> void:
	var cache := {}
	for p in S:
		var i := 0
		for fc in p.f:
			i += 1
			fc.team = false
			var v := posmod(i * 7 + int(p.n) * 3, 9)
			var tint := Color8(30, 28, 27) if v < 6 else (Color8(66, 44, 32) if v < 8 else Color8(74, 72, 68))
			if (fc.w as PackedVector3Array).size() == 4 and p.f.size() > 200:
				tint = Color8(26, 25, 25)
			var key := str(fc.rp[2]) + str(v if tint != Color8(26, 25, 25) else -1)
			if not cache.has(key):
				var n: Array = []
				for c: Color in fc.rp:
					var g := c.get_luminance()
					n.append(c.lerp(tint * (0.55 + g * 1.3), amt * 0.9))
				for q in n.size():
					n[q].a = 1.0
				cache[key] = n
			fc.rp = cache[key]
		for d in p.dec:
			d.team = false
			var c: Color = d.col
			var g := c.get_luminance() * 0.38
			var e := c.lerp(Color(g + 0.03, g + 0.022, g + 0.018), amt)
			e.a = c.a
			d.col = e

# ---------------------------------------------------------------- soldier (sizes in real metres, drawn at the vehicle's scale)
const Q := 1.0 / 0.42
const UNI := Color8(104, 112, 84)
const VEST := Color8(74, 80, 62)

## q: p (feet), yaw, step (walk phase, 1 = one step), amp (0-1 stride), dir (walk direction), crouch, hands [L, R] or none.
static func man(S, T, q: Dictionary) -> void:
	var pt := M.part(S, 2)
	pt["obj"] = 5 + int(q.get("id", 0))
	var yaw: float = q.yaw
	var fw := Vector3(cos(yaw), sin(yaw), 0)
	var sd := Vector3(-sin(yaw), cos(yaw), 0)
	var up := Vector3(0, 0, 1)
	var p: Vector3 = q.p
	var cr: float = q.get("crouch", 0.0)
	var am: float = q.get("amp", 0.0)
	var dir: Vector3 = q.get("dir", fw)
	var bob := 0.025 * am * absf(sin(PI * float(q.step)))
	var hip := p + up * (0.93 - 0.42 * cr - 0.03 * am + bob) * Q - fw * 0.20 * cr * Q
	var ln := 0.10 + 0.85 * cr
	var chest := hip + (up * cos(ln) + fw * sin(ln)) * 0.50 * Q
	for s: float in [-1.0, 1.0]:
		var u := fposmod(float(q.step) * 0.5 + (0.0 if s < 0.0 else 0.5), 1.0)
		var along := lerpf(0.30, -0.30, u * 2.0) if u < 0.5 else lerpf(-0.30, 0.30, smoothstep(0.0, 1.0, u * 2.0 - 1.0))
		var lift := 0.0 if u < 0.5 else 0.13 * sin(PI * (u * 2.0 - 1.0))
		var ft := p + sd * 0.13 * s * Q + (dir * along + up * lift) * am * Q + fw * 0.10 * s * cr * Q + up * 0.07 * Q
		var h := hip + sd * 0.10 * s * Q
		var kn := _bend2(h, ft, 0.45 * Q, 0.43 * Q, fw)
		L.rod(pt, T, h, kn, 0.085 * Q, L.rp(UNI.darkened(0.08)), 7)
		L.rod(pt, T, kn, ft, 0.066 * Q, L.rp(UNI.darkened(0.14)), 7)
		L.rod(pt, T, kn - up * 0.02 * Q + fw * 0.02 * Q, kn + up * 0.09 * Q + fw * 0.01 * Q, 0.082 * Q, L.rp(VEST), 6)
		L.beam(pt, T, ft - fw * 0.09 * Q - up * 0.02 * Q, ft + fw * 0.18 * Q - up * 0.02 * Q, 0.10 * Q, 0.10 * Q, L.rp(Color8(58, 52, 44)), {"edge": false})
	L.rod(pt, T, hip - up * 0.06 * Q, hip + (chest - hip) * 0.4, 0.155 * Q, L.rp(UNI), 8)
	L.rod(pt, T, hip + (chest - hip) * 0.30, chest, 0.185 * Q, L.rp(VEST), 8)
	var bk := (chest - hip).normalized()
	L.rod(pt, T, hip + bk * 0.16 * Q - fw * 0.20 * Q, hip + bk * 0.46 * Q - fw * 0.20 * Q, 0.12 * Q, L.rp(Color8(84, 80, 60)), 6)   # pack
	for i in 3:
		L.rod(pt, T, hip + bk * 0.14 * Q + fw * 0.17 * Q + sd * (i - 1) * 0.11 * Q, hip + bk * 0.27 * Q + fw * 0.17 * Q + sd * (i - 1) * 0.11 * Q, 0.05 * Q, L.rp(Color8(92, 88, 66)), 5)
	var hc := chest + (up * 0.85 + fw * (0.15 + 0.25 * cr)) * 0.23 * Q
	L.rod(pt, T, hc - up * 0.10 * Q, hc + up * 0.06 * Q, 0.092 * Q, L.rp(Color8(150, 112, 86)), 9)
	L.rod(pt, T, hc + up * 0.015 * Q, hc + up * 0.10 * Q, 0.130 * Q, L.rp(Color8(92, 98, 76)), 10)
	L.rod(pt, T, hc + up * 0.10 * Q, hc + up * 0.15 * Q, 0.100 * Q, L.rp(Color8(92, 98, 76)), 10)
	L.rod(pt, T, hc + fw * 0.09 * Q - sd * 0.06 * Q, hc + fw * 0.09 * Q + sd * 0.06 * Q, 0.035 * Q, L.rp(Color8(50, 58, 60)), 6)   # goggles
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := chest - bk * 0.05 * Q + sd * 0.21 * s * Q
		var sw := 0.16 * am * sin(PI * float(q.step) + (0.0 if s < 0.0 else PI))
		var hd: Vector3 = q.hands[i] if q.has("hands") else sh - up * 0.52 * Q + fw * (0.08 + sw) * Q + sd * 0.05 * s * Q
		var el := _bend2(sh, hd, 0.30 * Q, 0.29 * Q, sd * s * 0.5 - up)
		L.rod(pt, T, sh, el, 0.062 * Q, L.rp(UNI), 6)
		L.rod(pt, T, el, hd, 0.052 * Q, L.rp(UNI.lightened(0.04)), 6)
		L.rod(pt, T, hd - up * 0.04 * Q, hd + up * 0.05 * Q, 0.052 * Q, L.rp(Color8(56, 52, 44)), 6)   # glove
		L.rod(pt, T, sh - sd * 0.02 * s * Q, sh + sd * 0.05 * s * Q, 0.082 * Q, L.rp(VEST), 6)
	if q.has("tool"):   # welding torch: [grip, tip]
		var g: Vector3 = q.tool[0]
		var tp: Vector3 = q.tool[1]
		L.rod(pt, T, g, g.lerp(tp, 0.55), 0.075, L.rp(DARK), 6)
		L.rod(pt, T, g.lerp(tp, 0.55), tp, 0.04, L.rp(BRONZE), 6)

## Middle joint of a two-part limb from a to b (lengths l1, l2), bending toward hint.
static func _bend2(a: Vector3, b: Vector3, l1: float, l2: float, hint: Vector3) -> Vector3:
	var d := b - a
	var ln := minf(d.length(), (l1 + l2) * 0.999)
	var n := d.normalized()
	var x := (l1 * l1 - l2 * l2 + ln * ln) / (2.0 * maxf(ln, 0.01))
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	return a + n * x + (hint - n * hint.dot(n)).normalized() * h
