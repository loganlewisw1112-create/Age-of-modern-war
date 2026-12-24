extends RefCounted
## Blackline, Machine AI elite assault robot, 2.1 m. Built from the owner's concept sheet V0.2 (ref_sheet.webp).
## Metres, body space: x forward, y right, z up. Everything hangs on a skeleton: build() takes a pose dictionary, the
## feet and the rifle are placed, legs and arms are solved to reach them. Uses the game's mesh kit read-only.
const M = preload("res://tools/art/g7_cn_mesh.gd")

const TH := 0.50   # thigh
const SH := 0.53   # shin
const UA := 0.30   # upper arm
const FA := 0.31   # forearm
const ANK := 0.12  # ankle height

# tone ramps, dark to light; the last entry is only reached by lit edges (the grey edge light)
static func ramp(a: Array) -> Array:
	return a.map(func(v): return Color8(v[0], v[1], v[2]))
static var PL := ramp([[15, 16, 19], [28, 29, 33], [42, 44, 49], [60, 63, 70], [84, 88, 96], [158, 164, 174]])     # armour
static var PH := ramp([[19, 20, 23], [38, 40, 45], [60, 63, 70], [88, 92, 101], [120, 125, 135], [196, 202, 212]])  # raised armour
static var FR := ramp([[10, 10, 12], [18, 19, 21], [27, 28, 31], [38, 40, 44], [54, 57, 62], [98, 102, 110]])      # frame
static var ST := ramp([[34, 36, 40], [58, 61, 66], [88, 92, 98], [122, 126, 133], [156, 160, 168], [206, 210, 216]]) # bare steel
static var GN := ramp([[14, 14, 16], [29, 30, 34], [47, 49, 54], [70, 73, 80], [102, 106, 114], [186, 192, 202]])     # rifle
static var CB := ramp([[8, 8, 9], [14, 14, 16], [22, 22, 25], [34, 35, 38], [48, 50, 54], [70, 72, 78]])           # cable
static var TM := ramp([[96, 96, 96], [124, 124, 124], [152, 152, 152], [176, 176, 176], [198, 198, 198], [226, 226, 226]])
static var KN := ramp([[44, 46, 51], [74, 77, 84], [108, 112, 120], [142, 147, 155], [176, 181, 189], [226, 230, 236]])  # worn knee steel
const RED := Color8(255, 44, 32)
const HOT := Color8(255, 170, 150)
const SEAM := Color8(9, 9, 11)
const CHIP := Color8(150, 155, 164)

static var fine := true
static var bold := 0.0   # 0 = true proportions, 1 = game-size caricature: larger head and eye, cleaner tones (never the rifle)
static var lit := 1.0   # lights, 0 = dead
static var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- frames
static func _fr(T: Dictionary, o: Vector3, X: Vector3, Y: Vector3, Z: Vector3) -> Dictionary:
	var pt := asin(clampf(X.z, -1.0, 1.0))
	if absf(X.z) > 0.9999:
		return M.sub(T, o, 0.0, pt, atan2(-Z.y, Y.y))
	return M.sub(T, o, atan2(X.y, X.x), pt, atan2(Y.z, Z.z))

## Frame with local z along z, local x as near xh as it can be.
static func fz(T: Dictionary, o: Vector3, z: Vector3, xh: Vector3) -> Dictionary:
	var Z := z.normalized()
	var X := (xh - Z * xh.dot(Z)).normalized()
	return _fr(T, o, X, Z.cross(X), Z)

static func fx(T: Dictionary, o: Vector3, x: Vector3, zh: Vector3) -> Dictionary:
	var X := x.normalized()
	var Z := (zh - X * zh.dot(X)).normalized()
	return _fr(T, o, X, Z.cross(X), Z)

## Local point of a frame in body space.
static func bp(F: Dictionary, p: Vector3) -> Vector3:
	return M._rot(F, p)

static func bd(F: Dictionary, d: Vector3) -> Vector3:
	return M._rot(F, d) - (F.pos as Vector3)

## Two-bone reach: middle joint for a chain a -> c, bending toward pole. Returns [mid, end] (end pulled in if too far).
static func ik(a: Vector3, c: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := c - a
	var n := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	var u := d.normalized()
	var x := (l1 * l1 - l2 * l2 + n * n) / (2.0 * n)
	var v := (pole - u * pole.dot(u)).normalized()
	return [a + u * x + v * sqrt(maxf(0.0, l1 * l1 - x * x)), a + u * n]

# ---------------------------------------------------------------- solids
static func _ring(s: Array) -> Array:   # [z, cx, cy, hx, hy, chamfer] -> 8 points
	var c: float = s[5]
	var p: Array = []
	for q in [[1, -1, 0, c], [1, 1, 0, -c], [1, 1, -c, 0], [-1, 1, c, 0], [-1, 1, 0, -c], [-1, -1, 0, c], [-1, -1, c, 0], [1, -1, -c, 0]]:
		p.append(Vector3(s[1] + q[0] * s[3] + q[2], s[2] + q[1] * s[4] + q[3], s[0]))
	return p

## Stacked chamfered boxes up local z.
static func lz(pt, F, secs: Array, rp: Array, o := {}) -> void:
	for i in secs.size() - 1:
		var a := _ring(secs[i])
		var b := _ring(secs[i + 1])
		var ref := Vector3((secs[i][1] + secs[i + 1][1]) * 0.5, (secs[i][2] + secs[i + 1][2]) * 0.5, (secs[i][0] + secs[i + 1][0]) * 0.5)
		for j in 8:
			var k := (j + 1) % 8
			M.face(pt, F, [a[j], a[k], b[k], b[j]], ref, rp, o)
	var n := secs.size()
	M.face(pt, F, _ring(secs[0]), Vector3(secs[0][1], secs[0][2], secs[0][0] + 0.01 * signf(secs[1][0] - secs[0][0])), rp, o)
	M.face(pt, F, _ring(secs[n - 1]), Vector3(secs[n - 1][1], secs[n - 1][2], secs[n - 1][0] - 0.01 * signf(secs[n - 1][0] - secs[n - 2][0])), rp, o)

## Box from corner to corner with chamfered long edges (along x).
static func bx(pt, F, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, rp: Array, c := 0.0, o := {}) -> void:
	c = maxf(c, 0.0005)
	var s := PackedVector2Array([Vector2(y0, z0 + c), Vector2(y0 + c, z0), Vector2(y1 - c, z0), Vector2(y1, z0 + c),
		Vector2(y1, z1 - c), Vector2(y1 - c, z1), Vector2(y0 + c, z1), Vector2(y0, z1 - c)])
	M.loft(pt, F, [[x0, s], [x1, s]], rp, o)

## Armour plate: outline pts, raised th along n, edge bevelled by bev.
static func plate(pt, F, pts: Array, n: Vector3, th: float, bev: float, rp: Array, o := {}) -> Array:
	n = n.normalized()
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var top: Array = []
	for p in pts:
		var d: Vector3 = c - p
		top.append(p + d.normalized() * minf(bev, d.length() * 0.5) + n * th)
	var ref := c - n * 0.05
	for i in pts.size():
		var k := (i + 1) % pts.size()
		M.face(pt, F, [pts[i], pts[k], top[k], top[i]], ref, rp, o)
	M.face(pt, F, top, ref, rp, o)
	if fine and not o.has("team"):   # rim: the upper edges of every plate catch the light
		for i in top.size():
			var a: Vector3 = top[i]
			var b: Vector3 = top[(i + 1) % top.size()]
			if M.wdir(F, ((a + b) * 0.5 - (c + n * th)).normalized()).dot(Vector3(-0.35, 0.2, 0.9)) > 0.45:
				M.dline(pt, F, a + n * 0.002, b + n * 0.002, rp[4], n)
	return top

static func rod(pt, F, a: Vector3, b: Vector3, r: float, rp: Array, n := 6, r2 := -1.0) -> void:
	M.cyl(pt, F, (a + b) * 0.5, b - a, r, a.distance_to(b) * 0.5, n, rp, {}, 0.3, r2)

## Cable through body-space points, drawn as short round lengths on a smooth curve.
static func cable(pt, T, p: Array, r: float, rp: Array = CB, n := 4) -> void:
	var last: Vector3 = p[0]
	for i in p.size() - 1:
		var p0: Vector3 = p[maxi(0, i - 1)]
		var p3: Vector3 = p[mini(p.size() - 1, i + 2)]
		for k in range(1, n + 1):
			var q: Vector3 = (p[i] as Vector3).cubic_interpolate(p[i + 1], p0, p3, float(k) / n)
			rod(pt, T, last, q, r, rp, 5)
			last = q

static func disc(pt, F, c: Vector3, n: Vector3, r: float, col: Color, k := 10) -> void:
	var u := n.cross(Vector3(0, 0, 1))
	if u.length() < 0.05:
		u = Vector3(0, 1, 0)
	u = u.normalized()
	var v := n.cross(u).normalized()
	var p: Array = []
	for i in k:
		p.append(c + (u * cos(TAU * i / k) + v * sin(TAU * i / k)) * r)
	M.dpoly(pt, F, p, col, n)

static func bolt(pt, F, c: Vector3, n: Vector3, r := 0.006) -> void:
	if fine:
		disc(pt, F, c + n * 0.003, n, r, SEAM, 7)
		disc(pt, F, c + n * 0.005, n, r * 0.55, CHIP.darkened(0.25), 6)

static func seam(pt, F, p: Array, n: Vector3, col := SEAM) -> void:
	if fine:
		for i in p.size() - 1:
			M.dline(pt, F, p[i] + n * 0.003, p[i + 1] + n * 0.003, col, n)

## Worn edge: short bright chips along a-b.
static func wear(pt, F, a: Vector3, b: Vector3, n: Vector3, den := 0.35) -> void:
	if not fine:
		return
	var ln := a.distance_to(b)
	var x := 0.0
	while x < ln:
		var l := rng.randf_range(0.006, 0.03)
		if rng.randf() < den:
			M.dline(pt, F, a.lerp(b, x / ln) + n * 0.004, a.lerp(b, minf(1.0, (x + l) / ln)) + n * 0.004, CHIP.darkened(rng.randf_range(0.0, 0.35)), n)
		x += l + 0.006

static func wearp(pt, F, top: Array, n: Vector3, den := 0.3) -> void:
	for i in top.size():
		wear(pt, F, top[i], top[(i + 1) % top.size()], n, den)

## A red lamp: dark bezel, red body, hot centre and a soft halo.
static func lamp(pt, F, c: Vector3, n: Vector3, r: float, halo := 2.6) -> void:
	if not fine:   # game size: the eye is drawn larger so it survives
		r *= 1.9
	disc(pt, F, c + n * 0.004, n, r * 1.45, SEAM, 12)
	disc(pt, F, c + n * 0.007, n, r, Color8(60, 14, 12).lerp(RED, lit), 12)
	if lit > 0.3:
		disc(pt, F, c + n * 0.010, n, r * 0.5, HOT, 8)
		for i in 3:
			disc(pt, F, c + n * (0.016 + i * 0.002), n, r * (1.3 + (halo - 1.3) * (i + 1) / 3.0), Color(1.0, 0.12, 0.07, 0.13 * lit), 14)

static func bar(pt, F, c: Vector3, u: Vector3, v: Vector3, n: Vector3) -> void:   # flat red light
	M.dpoly(pt, F, [c - u - v + n * 0.004, c + u - v + n * 0.004, c + u + v + n * 0.004, c - u + v + n * 0.004], Color8(60, 14, 12).lerp(RED, lit), n)

## Round joint across local y: drum, stepped caps, centre bolt.
static func joint(pt, F, c: Vector3, r: float, hw: float, s := 0.0) -> void:
	M.cyl(pt, F, c, Vector3(0, 1, 0), r, hw, 12, PL)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var q := c + n * hw
		M.cyl(pt, F, q + n * 0.005, n, r * 0.72, 0.006, 12, PH)
		if fine:
			disc(pt, F, q + n * 0.013, n, r * 0.5, SEAM, 12)
			disc(pt, F, q + n * 0.015, n, r * 0.36, Color8(70, 73, 80), 10)
			disc(pt, F, q + n * 0.017, n, r * 0.16, SEAM, 8)

# ---------------------------------------------------------------- legs
static func foot(S, F) -> void:   # frame at the ankle, x along the foot, sole at z = -ANK
	var pt := M.part(S, 1)
	lz(pt, F, [[-0.12, 0.045, 0, 0.150, 0.050, 0.02], [-0.095, 0.045, 0, 0.150, 0.052, 0.02]], FR)
	for y: float in [-0.027, 0.027]:   # split toe
		plate(pt, F, [Vector3(0.09, y - 0.024, -0.095), Vector3(0.215, y - 0.018, -0.105), Vector3(0.215, y + 0.018, -0.105), Vector3(0.09, y + 0.024, -0.095)], Vector3(0.25, 0, 1), 0.034, 0.012, PL)
	lz(pt, F, [[-0.095, 0.03, 0, 0.085, 0.050, 0.02], [-0.055, 0.015, 0, 0.065, 0.043, 0.018], [-0.02, -0.005, 0, 0.038, 0.034, 0.012]], PL)
	plate(pt, F, [Vector3(0.125, -0.04, -0.075), Vector3(0.125, 0.04, -0.075), Vector3(0.03, 0.036, -0.015), Vector3(0.03, -0.036, -0.015)], Vector3(0.55, 0, 0.8), 0.014, 0.012, PH)
	lz(pt, F, [[-0.115, -0.095, 0, 0.03, 0.034, 0.01], [-0.05, -0.08, 0, 0.022, 0.028, 0.01]], PH)   # heel
	joint(pt, F, Vector3.ZERO, 0.036, 0.040)
	seam(pt, F, [Vector3(-0.09, 0.053, -0.107), Vector3(0.18, 0.053, -0.107)], Vector3(0, 1, 0), Color8(60, 62, 68))
	seam(pt, F, [Vector3(-0.09, -0.053, -0.107), Vector3(0.18, -0.053, -0.107)], Vector3(0, -1, 0), Color8(60, 62, 68))

static func shin(S, F, s: float) -> void:   # z 0 ankle .. SH knee
	var pt := M.part(S, 2)
	rod(pt, F, Vector3(0, 0, 0), Vector3(0, 0, SH), 0.026, FR, 8)
	rod(pt, F, Vector3(-0.045, 0.012, 0.03), Vector3(-0.055, 0.012, 0.22), 0.010, ST, 6)     # calf rams
	rod(pt, F, Vector3(-0.045, -0.012, 0.03), Vector3(-0.055, -0.012, 0.22), 0.010, ST, 6)
	lz(pt, F, [[0.055, 0.010, 0, 0.038, 0.036, 0.012], [0.16, 0.010, 0, 0.046, 0.042, 0.014], [0.34, -0.004, 0, 0.062, 0.053, 0.018], [0.42, -0.004, 0, 0.060, 0.052, 0.018], [0.455, 0.0, 0, 0.044, 0.044, 0.014]], PL)
	var n := Vector3(1, 0, 0.06)
	var t := plate(pt, F, [Vector3(0.050, -0.026, 0.09), Vector3(0.050, 0.026, 0.09), Vector3(0.058, 0.040, 0.33), Vector3(0.056, 0.028, 0.44), Vector3(0.056, -0.028, 0.44), Vector3(0.058, -0.040, 0.33)], n, 0.020, 0.012, PH)
	wearp(pt, F, t, n)
	seam(pt, F, [t[0].lerp(t[5], 0.55), t[1].lerp(t[2], 0.55)], n)
	for e: float in [-1.0, 1.0]:   # side plates
		var m := Vector3(0, e, 0)
		var q := plate(pt, F, [Vector3(-0.045, e * 0.050, 0.23), Vector3(0.035, e * 0.050, 0.21), Vector3(0.042, e * 0.052, 0.37), Vector3(-0.02, e * 0.052, 0.41), Vector3(-0.050, e * 0.052, 0.36)], m, 0.014, 0.010, PL)
		wearp(pt, F, q, m, 0.25)
		bolt(pt, F, Vector3(-0.026, e * 0.066, 0.345), m)
		bolt(pt, F, Vector3(0.020, e * 0.066, 0.245), m)
		seam(pt, F, [Vector3(-0.03, e * 0.066, 0.30), Vector3(0.03, e * 0.066, 0.315)], m)
	lz(pt, F, [[0.24, -0.066, 0, 0.014, 0.030, 0.008], [0.40, -0.072, 0, 0.018, 0.036, 0.008]], PH)  # calf block
	for i in 3:
		seam(pt, F, [Vector3(-0.092, -0.022, 0.28 + i * 0.03), Vector3(-0.092, 0.022, 0.28 + i * 0.03)], Vector3(-1, 0, 0))
	bar(pt, F, Vector3(0.030, s * 0.066, 0.355), Vector3(0.006, 0, 0), Vector3(0, 0, 0.004), Vector3(0, s, 0))

static func thigh(S, F, s: float) -> void:   # z 0 knee .. TH hip
	var pt := M.part(S, 2)
	rod(pt, F, Vector3(0, 0, 0), Vector3(0, 0, TH), 0.032, FR, 8)
	rod(pt, F, Vector3(-0.055, 0, 0.03), Vector3(-0.060, 0, 0.26), 0.013, ST, 6)
	lz(pt, F, [[0.085, 0.0, 0, 0.046, 0.044, 0.014], [0.17, 0.0, 0, 0.062, 0.056, 0.018], [0.34, 0.0, 0, 0.074, 0.066, 0.022], [0.44, 0.0, 0, 0.064, 0.058, 0.022]], PL)
	var n := Vector3(1, 0, -0.06)
	var t := plate(pt, F, [Vector3(0.056, -0.030, 0.115), Vector3(0.056, 0.030, 0.115), Vector3(0.074, 0.048, 0.30), Vector3(0.066, 0.034, 0.43), Vector3(0.066, -0.034, 0.43), Vector3(0.074, -0.048, 0.30)], n, 0.022, 0.014, PH)
	wearp(pt, F, t, n)
	seam(pt, F, [t[0].lerp(t[5], 0.7), t[1].lerp(t[2], 0.7)], n)
	bolt(pt, F, t[3] + Vector3(0, -0.012, -0.02), n)
	bolt(pt, F, t[4] + Vector3(0, 0.012, -0.02), n)
	var m := Vector3(0, s, 0)
	var q := plate(pt, F, [Vector3(-0.050, s * 0.060, 0.17), Vector3(0.040, s * 0.058, 0.14), Vector3(0.052, s * 0.066, 0.31), Vector3(0.018, s * 0.066, 0.42), Vector3(-0.056, s * 0.066, 0.38)], m, 0.018, 0.012, PH)
	wearp(pt, F, q, m)
	seam(pt, F, [q[0].lerp(q[4], 0.45), q[1].lerp(q[2], 0.55)], m)
	bolt(pt, F, q[3] + Vector3(-0.012, 0, -0.018), m)
	bolt(pt, F, q[0] + Vector3(0.014, 0, 0.012), m)
	var k := plate(pt, F, [Vector3(-0.03, -s * 0.052, 0.17), Vector3(0.03, -s * 0.052, 0.15), Vector3(0.04, -s * 0.060, 0.34), Vector3(-0.04, -s * 0.060, 0.34)], -m, 0.010, 0.010, PL)
	wearp(pt, F, k, -m, 0.2)

static func knee(S, F, s: float) -> void:   # frame between thigh and shin directions
	var pt := M.part(S, 3)
	joint(pt, F, Vector3.ZERO, 0.052, 0.052)
	var n := Vector3(1, 0, 0)
	lz(pt, F, [[-0.060, 0.052, 0, 0.016, 0.026, 0.008], [-0.02, 0.064, 0, 0.020, 0.040, 0.010], [0.045, 0.060, 0, 0.018, 0.038, 0.010], [0.075, 0.048, 0, 0.012, 0.024, 0.006]], KN)
	wear(pt, F, Vector3(0.084, -0.03, -0.02), Vector3(0.078, -0.03, 0.045), n, 0.6)
	wear(pt, F, Vector3(0.084, 0.03, -0.02), Vector3(0.078, 0.03, 0.045), n, 0.6)
	seam(pt, F, [Vector3(0.082, -0.03, 0.012), Vector3(0.082, 0.03, 0.012)], n)

static func leg(S, T, hip: Vector3, ank: Vector3, fdir: Vector3, fup: Vector3, kdir: Vector3, s: float, sole := true) -> Array:
	var r := ik(hip, ank, TH, SH, kdir)
	var kn: Vector3 = r[0]
	var an: Vector3 = r[1]
	var Ft := fz(T, kn, hip - kn, kdir)
	var Fs := fz(T, an, kn - an, kdir)
	thigh(S, Ft, s)
	shin(S, Fs, s)
	var mid := ((hip - kn).normalized() + (kn - an).normalized())
	knee(S, fz(T, kn, mid, kdir), s)
	foot(S, fz(T, an, fup, fdir))
	var pt := M.part(S, 2)
	for e: float in [-1.0, 1.0]:   # hoses past the knee and the ankle
		cable(pt, T, [bp(Ft, Vector3(-0.05, e * 0.03, 0.15)), bp(Ft, Vector3(-0.088, e * 0.042, 0.04)), bp(Fs, Vector3(-0.085, e * 0.042, SH - 0.05)), bp(Fs, Vector3(-0.05, e * 0.034, SH - 0.15))], 0.008)
	cable(pt, T, [bp(Fs, Vector3(-0.04, s * 0.036, 0.12)), bp(Fs, Vector3(-0.065, s * 0.046, 0.04)), bp(fz(T, an, fup, fdir), Vector3(-0.06, s * 0.034, -0.05))], 0.007)
	return [Ft, Fs]

# ---------------------------------------------------------------- body
static func pelvis(S, F) -> void:   # frame at the middle of the hips
	var pt := M.part(S, 2)
	lz(pt, F, [[-0.075, 0.0, 0, 0.040, 0.030, 0.01], [-0.03, 0.0, 0, 0.066, 0.056, 0.02], [0.05, 0.0, 0, 0.076, 0.094, 0.025], [0.10, 0.0, 0, 0.070, 0.100, 0.025]], PL)
	var n := Vector3(1, 0, -0.1)
	var t := plate(pt, F, [Vector3(0.050, -0.022, -0.085), Vector3(0.050, 0.022, -0.085), Vector3(0.074, 0.052, 0.01), Vector3(0.074, 0.050, 0.075), Vector3(0.074, -0.050, 0.075), Vector3(0.074, -0.052, 0.01)], n, 0.024, 0.014, PH)
	wearp(pt, F, t, n, 0.4)
	seam(pt, F, [t[5].lerp(t[4], 0.4), t[2].lerp(t[3], 0.4)], n)
	for s: float in [-1.0, 1.0]:
		joint(pt, F, Vector3(0, s * 0.115, 0), 0.050, 0.032)
		var m := Vector3(0.2, s, 0.25)
		var q := plate(pt, F, [Vector3(-0.055, s * 0.098, 0.045), Vector3(0.060, s * 0.092, 0.045), Vector3(0.056, s * 0.100, 0.115), Vector3(-0.055, s * 0.106, 0.115)], m, 0.024, 0.014, PL)   # hip guard
		wearp(pt, F, q, m)
		bx(pt, F, 0.055, 0.092, s * 0.082 - 0.026, s * 0.082 + 0.026, 0.045, 0.112, PL, 0.006)   # belt pouch
		seam(pt, F, [Vector3(0.093, s * 0.082 - 0.024, 0.09), Vector3(0.093, s * 0.082 + 0.024, 0.09)], Vector3(1, 0, 0))
		rod(pt, F, Vector3(-0.06, s * 0.06, -0.01), Vector3(-0.05, s * 0.10, -0.08), 0.012, ST)
	bx(pt, F, -0.115, -0.066, -0.075, 0.075, 0.02, 0.115, PL, 0.012)   # rear power cell
	for i in 4:
		seam(pt, F, [Vector3(-0.116, -0.05, 0.04 + i * 0.018), Vector3(-0.116, 0.05, 0.04 + i * 0.018)], Vector3(-1, 0, 0))
	bar(pt, F, Vector3(0.093, -0.082, 0.068), Vector3(0, 0.008, 0), Vector3(0, 0, 0.004), Vector3(1, 0, 0))

static func abdomen(S, T, Fp, Fc) -> void:   # between pelvis and chest frames; bends with both
	var pt := M.part(S, 2)
	var a := bp(Fp, Vector3(0, 0, 0.09))
	var b := bp(Fc, Vector3(0, 0, 0.03))
	var F := fz(T, a, b - a, (bd(Fp, Vector3(1, 0, 0)) + bd(Fc, Vector3(1, 0, 0))))
	var h := a.distance_to(b)
	rod(pt, F, Vector3(-0.02, 0, 0), Vector3(-0.02, 0, h), 0.040, FR, 10)
	for i in 4:   # stacked waist segments
		var z := h * (0.08 + 0.235 * i)
		var w := 0.074 + 0.007 * absf(i - 1.0)
		lz(pt, F, [[z, 0.0, 0, 0.052, w, 0.024], [z + h * 0.09, 0.004, 0, 0.060, w + 0.006, 0.026], [z + h * 0.18, 0.0, 0, 0.052, w, 0.024]], PL if i % 2 == 0 else FR)
	for s: float in [-1.0, 1.0]:
		rod(pt, T, bp(Fp, Vector3(0.045, s * 0.085, 0.10)), bp(Fc, Vector3(0.055, s * 0.105, 0.07)), 0.009, ST)   # side rams
		rod(pt, T, bp(Fp, Vector3(0.045, s * 0.085, 0.10)), bp(Fp, Vector3(0.045, s * 0.085, 0.10)).lerp(bp(Fc, Vector3(0.055, s * 0.105, 0.07)), 0.5), 0.015, PL)
		cable(pt, T, [bp(Fp, Vector3(-0.05, s * 0.07, 0.10)), bp(F, Vector3(-0.055, s * 0.105, h * 0.5)), bp(Fc, Vector3(-0.05, s * 0.09, 0.06))], 0.010)
		cable(pt, T, [bp(Fp, Vector3(0.06, s * 0.035, 0.09)), bp(F, Vector3(0.076, s * 0.040, h * 0.5)), bp(Fc, Vector3(0.06, s * 0.05, 0.05))], 0.007)

static func chest(S, F) -> void:   # frame at the bottom of the rib cage; shoulders at z 0.33
	var pt := M.part(S, 3)
	lz(pt, F, [[0.0, 0.0, 0, 0.060, 0.085, 0.03], [0.07, 0.0, 0, 0.088, 0.120, 0.04], [0.20, 0.004, 0, 0.108, 0.155, 0.045], [0.31, 0.0, 0, 0.098, 0.165, 0.045], [0.375, -0.012, 0, 0.066, 0.110, 0.035]], PL)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(1, s * 0.22, 0.08)
		var t := plate(pt, F, [Vector3(0.108, s * 0.014, 0.165), Vector3(0.102, s * 0.105, 0.150), Vector3(0.086, s * 0.148, 0.20), Vector3(0.080, s * 0.150, 0.300), Vector3(0.092, s * 0.100, 0.335), Vector3(0.100, s * 0.014, 0.325)], n, 0.030, 0.016, PH)
		wearp(pt, F, t, n, 0.45)
		seam(pt, F, [t[0].lerp(t[5], 0.62), t[1].lerp(t[4], 0.62), t[2].lerp(t[3], 0.62)], n.normalized())
		bolt(pt, F, t[4] + Vector3(0, -s * 0.004, -0.018), n.normalized())
		bolt(pt, F, t[1] + Vector3(0, -s * 0.004, 0.018), n.normalized())
		var n2 := Vector3(1, s * 0.45, -0.3)
		var u := plate(pt, F, [Vector3(0.082, s * 0.020, 0.060), Vector3(0.076, s * 0.085, 0.060), Vector3(0.090, s * 0.118, 0.140), Vector3(0.104, s * 0.020, 0.150)], n2, 0.016, 0.012, PL)   # rib plate
		wearp(pt, F, u, n2.normalized(), 0.3)
		var m := Vector3(0, s, 0)
		for i in 3:   # open ribs under the arm
			rod(pt, F, Vector3(-0.06, s * (0.128 + i * 0.010), 0.07 + i * 0.05), Vector3(0.07, s * (0.118 + i * 0.010), 0.06 + i * 0.05), 0.011, FR)
		var c := plate(pt, F, [Vector3(-0.055, s * 0.075, 0.362), Vector3(0.050, s * 0.075, 0.356), Vector3(0.060, s * 0.150, 0.322), Vector3(-0.060, s * 0.155, 0.326)], Vector3(0, s * 0.35, 1), 0.020, 0.012, PL)   # trapezius plate
		wearp(pt, F, c, Vector3(0, s * 0.33, 0.94), 0.35)
		var b := plate(pt, F, [Vector3(-0.100, s * 0.030, 0.11), Vector3(-0.092, s * 0.115, 0.13), Vector3(-0.090, s * 0.145, 0.27), Vector3(-0.082, s * 0.100, 0.345), Vector3(-0.094, s * 0.030, 0.345)], Vector3(-1, s * 0.12, 0.05), 0.026, 0.014, PL)   # shoulder blade
		wearp(pt, F, b, Vector3(-0.99, s * 0.12, 0.05), 0.3)
		seam(pt, F, [b[0].lerp(b[4], 0.4), b[1].lerp(b[2], 0.5)], Vector3(-1, 0, 0))
		bolt(pt, F, b[3] + Vector3(0, 0, -0.02), Vector3(-1, 0, 0))
		cable(pt, F.par, [bp(F, Vector3(0.05, s * 0.05, 0.37)), bp(F, Vector3(0.075, s * 0.065, 0.41)), bp(F, Vector3(0.02, s * 0.052, 0.46))], 0.007)
	lz(pt, F, [[0.15, 0.112, 0, 0.012, 0.012, 0.004], [0.34, 0.104, 0, 0.012, 0.012, 0.004]], FR)   # sternum channel
	for i in 6:   # spine
		lz(pt, F, [[0.05 + i * 0.052, -0.112, 0, 0.020, 0.024, 0.008], [0.088 + i * 0.052, -0.112, 0, 0.020, 0.024, 0.008]], PH if i % 2 == 0 else FR)
	# chest light on the left breast
	bx(pt, F, 0.112, 0.146, -0.100, -0.044, 0.182, 0.238, FR, 0.006)
	var q := Vector3(0.146, -0.072, 0.210)
	var g := 0.017 if fine else 0.027
	bar(pt, F, q, Vector3(0, g, 0), Vector3(0, 0, g), Vector3(1, 0, 0))
	if lit > 0.3:
		disc(pt, F, q + Vector3(0.007, 0, 0), Vector3(1, 0, 0), 0.008, HOT, 8)
		for i in 2:
			disc(pt, F, q + Vector3(0.012 + i * 0.002, 0, 0), Vector3(1, 0, 0), 0.030 + i * 0.014, Color(1, 0.12, 0.07, 0.13 * lit), 14)
	lz(pt, F, [[0.36, -0.005, 0, 0.050, 0.058, 0.02], [0.395, -0.005, 0, 0.044, 0.050, 0.018]], FR)   # collar

static func head(S, T, Fc, F) -> void:   # frame at the top of the neck, x where it looks
	var pt := M.part(S, 4)
	var nb := bp(Fc, Vector3(-0.008, 0, 0.38))
	var nt := bp(F, Vector3(-0.015, 0, 0.02))
	rod(pt, T, nb, nt, 0.030, FR, 8)
	for i in 3:
		var c := nb.lerp(nt, 0.25 + i * 0.27)
		M.cyl(pt, T, c, nt - nb, 0.040, 0.007, 10, PL)
	for s: float in [-1.0, 1.0]:
		rod(pt, T, bp(Fc, Vector3(0.030, s * 0.045, 0.385)), bp(F, Vector3(0.035, s * 0.030, 0.02)), 0.008, ST)
		cable(pt, T, [bp(Fc, Vector3(-0.045, s * 0.045, 0.385)), bp(F, Vector3(-0.085, s * 0.055, -0.03)), bp(F, Vector3(-0.075, s * 0.050, 0.06))], 0.009)
	# narrow face under the housing
	lz(pt, F, [[-0.015, 0.030, 0, 0.040, 0.030, 0.012], [0.03, 0.025, 0, 0.066, 0.046, 0.016], [0.085, 0.015, 0, 0.078, 0.056, 0.016]], FR)
	plate(pt, F, [Vector3(0.068, 0.004, -0.008), Vector3(0.068, 0.036, 0.0), Vector3(0.090, 0.044, 0.07), Vector3(0.090, 0.006, 0.07)], Vector3(1, 0.1, 0), 0.012, 0.008, PL)
	bx(pt, F, 0.082, 0.112, -0.060, -0.004, 0.012, 0.070, PL, 0.010)    # eye housing, left of centre as on the sheet
	lamp(pt, F, Vector3(0.112, -0.032, 0.041), Vector3(1, 0, 0), 0.019, 3.0)
	cable(pt, T, [bp(F, Vector3(0.095, -0.058, 0.035)), bp(F, Vector3(0.080, -0.085, 0.0)), bp(F, Vector3(0.02, -0.070, -0.03)), bp(Fc, Vector3(0.03, -0.05, 0.385))], 0.006)
	# the housing: a wide flat camera box, deeper at the back, brim over the eye
	var top := func(z: float, xb: float, xf: float, hy: float, c: float) -> Array: return [z, (xb + xf) * 0.5, 0.0, (xf - xb) * 0.5, hy, c]
	lz(pt, F, [top.call(0.074, -0.112, 0.130, 0.094, 0.010), top.call(0.092, -0.128, 0.150, 0.106, 0.012), top.call(0.178, -0.130, 0.140, 0.106, 0.014), top.call(0.196, -0.118, 0.118, 0.094, 0.012)], PH)
	var u := Vector3(0, 0, 1)
	var t := plate(pt, F, [Vector3(-0.09, -0.060, 0.194), Vector3(0.075, -0.060, 0.194), Vector3(0.085, 0.0, 0.194), Vector3(0.075, 0.060, 0.194), Vector3(-0.09, 0.060, 0.194)], u, 0.014, 0.012, PL)
	wearp(pt, F, t, u, 0.45)
	seam(pt, F, [Vector3(-0.05, -0.03, 0.208), Vector3(0.03, -0.03, 0.208), Vector3(0.03, 0.03, 0.208), Vector3(-0.05, 0.03, 0.208), Vector3(-0.05, -0.03, 0.208)], u)
	for x: float in [-0.066, 0.052]:
		M.dpoly(pt, F, [Vector3(x, -0.022, 0.212), Vector3(x + 0.010, -0.022, 0.212), Vector3(x + 0.010, 0.022, 0.212), Vector3(x, 0.022, 0.212)], SEAM, u)
	var n := Vector3(1, 0, 0.12).normalized()
	for i in 3:   # three brow lights
		var c := Vector3(0.147, -0.026 + i * 0.026, 0.132)
		bar(pt, F, c, Vector3(0, 0.0055, 0), Vector3(-0.0008, 0, 0.0065), n)
	wear(pt, F, Vector3(0.147, -0.08, 0.099), Vector3(0.147, 0.08, 0.099), n, 0.55)
	wear(pt, F, Vector3(0.137, -0.076, 0.163), Vector3(0.137, 0.076, 0.163), n, 0.45)
	seam(pt, F, [Vector3(0.145, 0.05, 0.10), Vector3(0.138, 0.05, 0.163)], n)
	for s: float in [-1.0, 1.0]:
		var m := Vector3(0, s, 0)
		var e := plate(pt, F, [Vector3(-0.045, s * 0.106, 0.103), Vector3(0.085, s * 0.106, 0.103), Vector3(0.095, s * 0.106, 0.135), Vector3(0.070, s * 0.106, 0.160), Vector3(-0.045, s * 0.106, 0.160)], m, 0.012, 0.010, PL)
		wearp(pt, F, e, m, 0.4)
		seam(pt, F, [Vector3(0.0, s * 0.119, 0.114), Vector3(0.0, s * 0.119, 0.15)], m)
		for i in 3:
			bar(pt, F, Vector3(0.025 + i * 0.016, s * 0.118, 0.132), Vector3(0.0045, 0, 0), Vector3(0, 0, 0.0045), m)
		for i in 3:   # sensor knobs behind the ear
			M.cyl(pt, F, Vector3(-0.088, s * 0.108, 0.098 + i * 0.030), m, 0.014, 0.012, 8, PL)
			disc(pt, F, Vector3(-0.088, s * 0.121, 0.098 + i * 0.030), m, 0.007, SEAM, 7)
	for i in 4:
		seam(pt, F, [Vector3(-0.127, -0.05, 0.11 + i * 0.013), Vector3(-0.127, 0.05, 0.11 + i * 0.013)], Vector3(-1, 0, 0))

# ---------------------------------------------------------------- arms
static func arm(S, T, Fc, wr: Vector3, pole: Vector3, s: float, team: bool) -> Array:
	var sh := bp(Fc, Vector3(-0.005, s * 0.222, 0.300))
	var r := ik(sh, wr, UA, FA, pole)
	var el: Vector3 = r[0]
	var w: Vector3 = r[1]
	var out := bd(Fc, Vector3(0, s, 0))
	var side := (el - sh).cross(w - el)
	# local y of both arm bones = the elbow axle, x = toward the forearm's front
	var ax := side.normalized() if side.length() > 0.001 else out
	if ax.dot(out) * s < 0.0:
		ax = -ax
	var Fu := fz(T, el, sh - el, ax.cross((sh - el).normalized()))
	var Ff := fz(T, w, el - w, ax.cross((el - w).normalized()))
	var pt := M.part(S, 4)
	# shoulder: drum and a layered cap
	var Fs := fz(T, sh, (sh - el).normalized() * 0.6 + bd(Fc, Vector3(0, 0, 1)) * 0.4, bd(Fc, Vector3(1, 0, 0)))
	joint(pt, Fs, Vector3(0, -s * 0.020, 0), 0.052, 0.040)
	lz(pt, Fs, [[-0.055, 0.0, s * 0.026, 0.046, 0.034, 0.014], [0.0, 0.0, s * 0.028, 0.056, 0.042, 0.016], [0.045, 0.0, s * 0.014, 0.050, 0.042, 0.016], [0.068, 0.0, -s * 0.004, 0.036, 0.030, 0.014]], PH)
	var m := Vector3(0, s, 0.05).normalized()
	wear(pt, Fs, Vector3(-0.044, s * 0.073, 0.0), Vector3(0.044, s * 0.073, 0.0), m, 0.6)
	seam(pt, Fs, [Vector3(-0.045, s * 0.073, 0.002), Vector3(0.045, s * 0.073, 0.002)], m)
	if team:   # the one owner-colour mark: a small metal plate on the left shoulder
		var o := {"team": true}
		var q := plate(pt, Fs, [Vector3(-0.043, s * 0.070, -0.050), Vector3(0.043, s * 0.070, -0.050), Vector3(0.048, s * 0.074, 0.030), Vector3(0.030, s * 0.066, 0.046), Vector3(-0.030, s * 0.066, 0.046), Vector3(-0.048, s * 0.074, 0.030)], m, 0.014, 0.008, TM, o)
		for c in [q[0] + Vector3(0.009, 0, 0.009), q[1] + Vector3(-0.009, 0, 0.009)]:
			bolt(pt, Fs, c, m)
	# upper arm
	rod(pt, Fu, Vector3.ZERO, Vector3(0, 0, UA), 0.024, FR, 8)
	lz(pt, Fu, [[0.055, 0, 0, 0.034, 0.032, 0.010], [0.11, 0, 0, 0.045, 0.041, 0.014], [0.20, 0, 0, 0.047, 0.043, 0.014], [0.24, 0, 0, 0.036, 0.034, 0.010]], PL)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var q := plate(pt, Fu, [Vector3(-0.030, e * 0.040, 0.085), Vector3(0.030, e * 0.040, 0.085), Vector3(0.034, e * 0.043, 0.19), Vector3(-0.034, e * 0.043, 0.19)], n, 0.012, 0.010, PH)
		wearp(pt, Fu, q, n, 0.3)
		bolt(pt, Fu, q[0].lerp(q[2], 0.16), n)
		bolt(pt, Fu, q[0].lerp(q[2], 0.84), n)
	rod(pt, Fu, Vector3(0.046, 0, 0.03), Vector3(0.050, 0, 0.20), 0.009, ST)
	# elbow and forearm
	joint(pt, Fu, Vector3.ZERO, 0.040, 0.040)
	rod(pt, Ff, Vector3.ZERO, Vector3(0, 0, FA), 0.022, FR, 8)
	lz(pt, Ff, [[0.030, 0, 0, 0.030, 0.030, 0.010], [0.10, 0, 0, 0.038, 0.037, 0.012], [0.21, 0, 0, 0.050, 0.046, 0.015], [0.255, 0, 0, 0.040, 0.038, 0.012]], PL)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var q := plate(pt, Ff, [Vector3(-0.024, e * 0.034, 0.055), Vector3(0.024, e * 0.034, 0.055), Vector3(0.038, e * 0.045, 0.20), Vector3(0.0, e * 0.045, 0.245), Vector3(-0.036, e * 0.045, 0.21)], n, 0.012, 0.009, PH)
		wearp(pt, Ff, q, n, 0.35)
		seam(pt, Ff, [q[0].lerp(q[4], 0.6), q[1].lerp(q[2], 0.6)], n)
		bolt(pt, Ff, q[3] + Vector3(0, 0, -0.016), n)
	M.cyl(pt, Ff, Vector3(0, 0, 0.012), Vector3(0, 0, 1), 0.029, 0.010, 10, PH)   # wrist ring
	cable(pt, T, [bp(Fu, Vector3(-0.035, s * 0.02, 0.10)), bp(Fu, Vector3(-0.062, s * 0.02, 0.0)), bp(Ff, Vector3(-0.045, s * 0.02, FA - 0.08))], 0.007)
	return [Fu, Ff, w]

## Hand in frame F: origin at the wrist, x toward the knuckles, z the back of the hand; fingers close toward -z by curl.
static func hand(S, F, s: float, curl: float) -> void:
	var pt := M.part(S, 5)
	bx(pt, F, 0.0, 0.074, -0.036, 0.036, -0.014, 0.014, PL, 0.007)
	plate(pt, F, [Vector3(0.008, -0.028, 0.013), Vector3(0.066, -0.032, 0.013), Vector3(0.066, 0.032, 0.013), Vector3(0.008, 0.028, 0.013)], Vector3(0, 0, 1), 0.009, 0.008, PH)
	for i in 4:
		var y := -0.029 + i * 0.0193
		var p := Vector3(0.074, y, 0.002)
		var a := 0.15
		for j in 3:
			a += curl * float([0.75, 1.15, 0.9][j])
			var q: Vector3 = p + Vector3(cos(a), 0, -sin(a)) * float([0.036, 0.028, 0.022][j])
			rod(pt, F, p, q, 0.0098 - j * 0.0008, PH if j == 0 else PL, 6)
			p = q
	var a := Vector3(0.012, -s * 0.036, -0.004)
	var b := a + Vector3(0.030, -s * 0.018, -0.020)
	rod(pt, F, a, b, 0.0115, PL)
	rod(pt, F, b, b + Vector3(0.024, s * 0.012 * curl, -0.024 * curl), 0.0100, PH)

# ---------------------------------------------------------------- weapons
## PR-20: x along the bore, 0 = butt, 1.06 = suppressor mouth. th = 1.05: owner 2026-12-22, "only 5% thicker than on my sheet", at every size.
static func rifle(S, F, mags := [true, true], th := 1.05) -> void:
	var pt := M.part(S, 6)
	var y := 0.026 * th
	# stock: butt pad, top bar, diagonal strut, open between
	bx(pt, F, 0.0, 0.030, -y, y, -0.145, 0.036, FR, 0.006)
	bx(pt, F, 0.028, 0.20, -y * 0.85, y * 0.85, -0.022, 0.036, GN, 0.008)
	M.prism(pt, F, [Vector3(0.028, -y * 0.8, -0.138), Vector3(0.060, -y * 0.8, -0.138), Vector3(0.235, -y * 0.8, -0.020), Vector3(0.185, -y * 0.8, -0.020)], Vector3(0, y * 1.6, 0), GN)
	bx(pt, F, 0.028, 0.056, -y * 0.8, y * 0.8, -0.138, -0.02, GN, 0.003)
	# receiver
	bx(pt, F, 0.185, 0.60, -y * 1.12, y * 1.12, -0.055, 0.045, GN, 0.010)
	bx(pt, F, 0.24, 0.42, -y * 1.25, y * 1.25, -0.020, 0.036, GN, 0.008)
	bx(pt, F, 0.385, 0.545, -y * 1.2, y * 1.2, -0.085, -0.050, GN, 0.006)      # twin magazine well
	# handguard with vents
	bx(pt, F, 0.60, 0.775, -y * 1.2, y * 1.2, -0.060, 0.048, GN, 0.014)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		for i in 6:
			var x := 0.575 + i * 0.031
			M.dpoly(pt, F, [Vector3(x, e * (y * 1.2 + 0.002), -0.022), Vector3(x + 0.015, e * (y * 1.2 + 0.002), -0.022), Vector3(x + 0.019, e * (y * 1.2 + 0.002), 0.014), Vector3(x + 0.004, e * (y * 1.2 + 0.002), 0.014)], SEAM, n)
		for i in 4:   # four status bars
			bar(pt, F, Vector3(0.482 + i * 0.018, e * (y * 1.13 + 0.001), 0.000), Vector3(0.0055, 0, 0), Vector3(0, 0, 0.012), n)
		seam(pt, F, [Vector3(0.20, e * y * 1.13, -0.03), Vector3(0.59, e * y * 1.13, -0.03)], n)
		seam(pt, F, [Vector3(0.44, e * y * 1.13, -0.03), Vector3(0.44, e * y * 1.13, 0.04)], n)
		bolt(pt, F, Vector3(0.225, e * y * 1.13, 0.01), n, 0.007)
		bolt(pt, F, Vector3(0.40, e * y * 1.20, -0.066), n)
		wear(pt, F, Vector3(0.19, e * y * 1.13, 0.036), Vector3(0.60, e * y * 1.13, 0.036), n, 0.4)
		wear(pt, F, Vector3(0.60, e * y * 1.21, 0.034), Vector3(0.775, e * y * 1.21, 0.034), n, 0.5)
	# top rail
	for i in 17:
		bx(pt, F, 0.25 + i * 0.030, 0.268 + i * 0.030, -0.014, 0.014, 0.044, 0.060, FR)
	# grip and trigger guard
	M.prism(pt, F, [Vector3(0.255, -0.019, -0.05), Vector3(0.315, -0.019, -0.05), Vector3(0.275, -0.019, -0.200), Vector3(0.215, -0.019, -0.190)], Vector3(0, 0.038, 0), FR)
	rod(pt, F, Vector3(0.31, 0, -0.095), Vector3(0.385, 0, -0.088), 0.006, GN)
	# twin magazines side by side along the rifle
	for i in 2:
		if mags[i]:
			magazine(pt, F, Vector3(0.427 + i * 0.077, 0, -0.080), y)
	# optic
	bx(pt, F, 0.335, 0.455, -0.019, 0.019, 0.058, 0.072, FR, 0.003)
	bx(pt, F, 0.330, 0.460, -0.027, 0.027, 0.070, 0.122, GN, 0.012)
	bx(pt, F, 0.445, 0.470, -0.030, 0.030, 0.066, 0.126, PH, 0.013)
	disc(pt, F, Vector3(0.471, 0, 0.096), Vector3(1, 0, 0), 0.019, Color8(120, 22, 18), 10)
	disc(pt, F, Vector3(0.329, 0, 0.096), Vector3(-1, 0, 0), 0.016, Color8(120, 22, 18), 10)
	for e: float in [-1.0, 1.0]:
		bar(pt, F, Vector3(0.420, e * 0.028, 0.080), Vector3(0.016, 0, 0), Vector3(0, 0, 0.004), Vector3(0, e, 0))
	# barrel and the big suppressor
	rod(pt, F, Vector3(0.77, 0, -0.004), Vector3(0.82, 0, -0.004), 0.011, ST, 10)
	M.cyl(pt, F, Vector3(0.798, 0, -0.004), Vector3(1, 0, 0), 0.018, 0.008, 10, PH)
	var r := 0.023   # owner 2026-12-22: a realistic slim can, same length (46 mm across; the sheet drew 92)
	M.cyl(pt, F, Vector3(0.940, 0, -0.004), Vector3(1, 0, 0), r, 0.120, 12, GN)
	M.cyl(pt, F, Vector3(0.834, 0, -0.004), Vector3(1, 0, 0), r * 1.10, 0.010, 12, PH)
	disc(pt, F, Vector3(1.061, 0, -0.004), Vector3(1, 0, 0), 0.008, SEAM, 10)
	for i in 8:   # slots cut round the mouth
		var a := TAU * i / 8.0
		var n := Vector3(0, cos(a), sin(a))
		var v := Vector3(0, -sin(a), cos(a)) * 0.0035
		var c := n * (r * 0.97 + 0.002) + Vector3(0, 0, -0.004)
		M.dpoly(pt, F, [Vector3(0.96, 0, 0) + c - v, Vector3(1.02, 0, 0) + c - v, Vector3(1.03, 0, 0) + c + v, Vector3(0.97, 0, 0) + c + v], SEAM, n)

static func magazine(pt, F, c: Vector3, y: float) -> void:
	M.prism(pt, F, [c + Vector3(-0.034, -y, 0), c + Vector3(0.034, -y, 0), c + Vector3(0.030, -y, -0.150), c + Vector3(-0.038, -y, -0.150)], Vector3(0, y * 2, 0), PL)
	bx(pt, F, c.x - 0.042, c.x + 0.034, -y * 1.12, y * 1.12, c.z - 0.166, c.z - 0.146, GN, 0.004)
	for e: float in [-1.0, 1.0]:
		seam(pt, F, [c + Vector3(-0.012, e * (y + 0.001), -0.02), c + Vector3(-0.015, e * (y + 0.001), -0.135)], Vector3(0, e, 0))
		wear(pt, F, c + Vector3(0.033, e * y, -0.02), c + Vector3(0.029, e * y, -0.14), Vector3(0, e, 0), 0.4)
		bar(pt, F, c + Vector3(-0.004, e * (y * 1.12), -0.156), Vector3(0.022, 0, 0), Vector3(0, 0, 0.0045), Vector3(0, e, 0))

static func pistol(pt, F) -> void:   # x bore, origin at the grip top
	bx(pt, F, -0.05, 0.15, -0.016, 0.016, 0.0, 0.040, GN, 0.006)
	M.prism(pt, F, [Vector3(-0.045, -0.015, 0.0), Vector3(0.008, -0.015, 0.0), Vector3(-0.010, -0.015, -0.105), Vector3(-0.065, -0.015, -0.100)], Vector3(0, 0.030, 0), FR)
	rod(pt, F, Vector3(0.0, 0, -0.04), Vector3(0.05, 0, -0.004), 0.005, GN)
	for e: float in [-1.0, 1.0]:
		bar(pt, F, Vector3(0.10, e * 0.0165, 0.022), Vector3(0.010, 0, 0), Vector3(0, 0, 0.003), Vector3(0, e, 0))

static func knife(pt, F, hot := 0.0) -> void:   # x along the blade, 0 = guard; 0.35 m in all
	rod(pt, F, Vector3(-0.12, 0, 0), Vector3(0, 0, 0), 0.013, FR, 8)
	bx(pt, F, -0.006, 0.006, -0.012, 0.012, -0.028, 0.028, PH, 0.003)
	M.prism(pt, F, [Vector3(0, -0.004, 0.018), Vector3(0.18, -0.004, 0.018), Vector3(0.235, -0.004, -0.006), Vector3(0.19, -0.004, -0.018), Vector3(0, -0.004, -0.018)], Vector3(0, 0.008, 0), GN)
	var c := Color8(205, 210, 218).lerp(RED, hot)
	for e: float in [-1.0, 1.0]:
		M.dpoly(pt, F, [Vector3(0.0, e * 0.005, -0.011), Vector3(0.19, e * 0.005, -0.011), Vector3(0.235, e * 0.005, -0.005), Vector3(0.19, e * 0.005, -0.019), Vector3(0.0, e * 0.005, -0.019)], c, Vector3(0, e, 0))

static func carry(S, Fr, Fl, gun: bool, blade: bool) -> void:   # right thigh holster, left thigh sheath
	var pt := M.part(S, 3)
	for z: float in [0.23, 0.35]:
		lz(pt, Fr, [[z, 0, 0, 0.082, 0.072, 0.022], [z + 0.018, 0, 0, 0.082, 0.072, 0.022]], FR)
		lz(pt, Fl, [[z, 0, 0, 0.082, 0.072, 0.022], [z + 0.018, 0, 0, 0.082, 0.072, 0.022]], FR)
	bx(pt, Fr, -0.045, 0.045, 0.084, 0.098, 0.18, 0.42, PL, 0.004)
	lz(pt, Fr, [[0.17, 0.010, 0.118, 0.028, 0.020, 0.008], [0.23, 0.006, 0.118, 0.036, 0.024, 0.008], [0.37, 0.0, 0.118, 0.040, 0.024, 0.008]], PL)
	seam(pt, Fr, [Vector3(-0.036, 0.143, 0.33), Vector3(0.038, 0.143, 0.33)], Vector3(0, 1, 0), CHIP.darkened(0.4))
	bolt(pt, Fr, Vector3(0.0, 0.143, 0.25), Vector3(0, 1, 0), 0.008)
	if gun:
		pistol(pt, M.sub(Fr, Vector3(0.0, 0.118, 0.385), 0.0, -PI / 2.0))
	bx(pt, Fl, -0.028, 0.028, -0.094, -0.082, 0.17, 0.42, PL, 0.004)
	lz(pt, Fl, [[0.135, 0.004, -0.106, 0.012, 0.011, 0.004], [0.17, 0.0, -0.106, 0.027, 0.013, 0.006], [0.385, 0.0, -0.106, 0.029, 0.014, 0.006]], PH)
	wear(pt, Fl, Vector3(0.024, -0.120, 0.18), Vector3(0.026, -0.120, 0.38), Vector3(0, -1, 0), 0.5)
	seam(pt, Fl, [Vector3(-0.024, -0.120, 0.345), Vector3(0.026, -0.120, 0.345)], Vector3(0, -1, 0))
	if blade:
		rod(pt, Fl, Vector3(0, -0.106, 0.40), Vector3(0, -0.106, 0.515), 0.014, FR, 8)
		bx(pt, Fl, -0.030, 0.030, -0.119, -0.093, 0.388, 0.402, PH, 0.003)
		disc(pt, Fl, Vector3(0, -0.106, 0.516), Vector3(0, 0, 1), 0.008, CHIP, 7)

# ---------------------------------------------------------------- poses and the whole robot
## Low ready: weight on both feet, rifle across the body, muzzle down past the left hip.
static func low_ready() -> Dictionary:
	return {"pel": Vector3(0, 0, 1.138), "pyaw": 0.0, "ppitch": 0.0, "proll": 0.0, "cyaw": 0.05, "cpitch": -0.02, "croll": 0.0,
		"hyaw": -0.10, "hpitch": -0.10, "hroll": 0.0,
		"fl": Vector3(0.09, -0.175, 0), "fr": Vector3(-0.09, 0.175, 0), "flyaw": -0.22, "fryaw": 0.30,
		"rp": Vector3(0.205, 0.165, 1.590), "rd": Vector3(0.42, -0.62, -0.66), "ru": Vector3(0.35, -0.55, 0.75), "lgrip": 0.60,
		"polel": Vector3(-0.35, -1.0, -0.5), "poler": Vector3(-0.6, 0.9, -0.5)}

## Shouldered aim: left foot forward, knees bent, chest turned side-on behind the rifle.
static func aim() -> Dictionary:
	return {"pel": Vector3(-0.02, 0, 1.015), "pyaw": 0.35, "ppitch": -0.04, "proll": 0.0, "cyaw": 0.50, "cpitch": -0.13, "croll": 0.0,
		"hyaw": 0.03, "hpitch": -0.10, "hroll": 0.12,
		"fl": Vector3(0.37, -0.12, 0), "fr": Vector3(-0.36, 0.17, 0), "flyaw": -0.02, "fryaw": 0.75,
		"rp": Vector3(0.100, 0.085, 1.628), "rd": Vector3(1, 0, 0), "ru": Vector3(0, 0, 1), "lgrip": 0.66,
		"polel": Vector3(0.1, -0.45, -1.0), "poler": Vector3(-0.35, 0.75, -0.75)}

static func build(S: Array, T: Dictionary, p: Dictionary) -> void:
	rng.seed = 41
	lit = float(p.get("lit", 1.0))
	var fwd := func(y: float, pt: float) -> Vector3: return Vector3(cos(y) * cos(pt), sin(y) * cos(pt), sin(pt))
	var rolled := func(d: Vector3, r: float) -> Vector3: return Vector3(0, 0, 1) + Vector3(-d.y, d.x, 0) * -r
	var px: Vector3 = fwd.call(p.pyaw, p.ppitch)
	var Fp := fx(T, p.pel, px, rolled.call(px, p.proll))
	var cx: Vector3 = fwd.call(p.cyaw, p.cpitch)
	var up: Vector3 = rolled.call(cx, p.croll)
	var Fc := fx(T, bp(Fp, Vector3(0, 0, 0.265)) + cx * 0.0, cx, up)
	var hx: Vector3 = fwd.call(p.hyaw, p.hpitch)
	var Fh := fx(T, bp(Fc, Vector3(0.018, 0, 0.482)) + (p.get("hoff", Vector3.ZERO) as Vector3), hx, rolled.call(hx, p.hroll))
	pelvis(S, Fp)
	abdomen(S, T, Fp, Fc)
	chest(S, Fc)
	var n0 := S.size()
	head(S, T, Fc, Fh)
	if bold > 0.0:
		var o := M.wm(Fh, Vector3(0, 0, 0.0))
		for p2 in S.slice(n0):
			for fc in p2.f:
				var w: PackedVector3Array = fc.w
				for i in w.size():
					w[i] = o + (w[i] - o) * (1.0 + 0.32 * bold)
				fc.w = w
				fc.c = o + (fc.c - o) * (1.0 + 0.32 * bold)
			for d in p2.dec:
				for key in ["a", "b"]:
					if d.has(key):
						d[key] = o + (d[key] - o) * (1.0 + 0.32 * bold)
				if d.has("w"):
					var w: PackedVector3Array = d.w
					for i in w.size():
						w[i] = o + (w[i] - o) * (1.0 + 0.32 * bold)
					d.w = w
	var fr := {}
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var fy: float = p["f" + k + "yaw"]
		var fp: float = p.get("f" + k + "pitch", 0.0)
		var fd: Vector3 = fwd.call(fy, fp)
		var fu := Vector3(-cos(fy) * sin(fp), -sin(fy) * sin(fp), cos(fp))
		var hip := bp(Fp, Vector3(0, s * 0.125, 0))
		var kd: Vector3 = (fd * Vector3(1, 1, 0)).normalized() * 0.65 + px * 0.35
		fr[k] = leg(S, T, hip, (p["f" + k] as Vector3) + fu * ANK, fd, fu, kd, s)
	carry(S, fr.r[0], fr.l[0], p.get("holstered", true), p.get("sheathed", true))
	# rifle first, then the hands go to it
	var R := fx(T, p.rp, p.rd, p.ru)
	rifle(S, R, p.get("mags", [true, true]))
	var gx := bd(R, Vector3(1, 0, 0))
	var gy := bd(R, Vector3(0, 1, 0))
	var gz := bd(R, Vector3(0, 0, 1))
	# right hand round the pistol grip: palm on its right side, fingers wrap forward and across
	var wr := bp(R, Vector3(0.195, 0.040, -0.105))
	arm(S, T, Fc, wr, p.poler, 1.0, false)
	hand(S, fx(T, wr, gx * 0.95 - gz * 0.12, gy), 1.0, 0.95)
	# left hand under the handguard: palm up, fingers up the far side
	var g: float = p.lgrip
	var wl := bp(R, Vector3(g - 0.060, -0.030, -0.098))
	arm(S, T, Fc, wl, p.polel, -1.0, true)
	hand(S, fx(T, wl, gx * 0.75 + gy * 0.65 + gz * 0.1, -gz), 1.0, 0.85)
