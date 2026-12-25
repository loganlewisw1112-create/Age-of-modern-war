extends RefCounted
## Blackline goes down behind cover and sets the seeker on the ground. It wakes under the hand, looks up, spins round and is off: across the open, flat and still
## while the gun swings over it, up the skirt of a parked enemy gun carrier, over the deck, onto the turret. Legs pull tight, the lamp blinks faster and faster,
## the turret throws itself about to shake it off, the ring goes, the gun hangs. Robot starts and ends EXACTLY in R.combat(), same spot. World metres, camera fixed.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const G = preload("../gear.gd")
const K = preload("../terrain_kit.gd")
const V = preload("../victims.gd")
const VK = preload("../veh_kit.gd")
const M = G.M
const LEN := 7.2
const Z := Vector3(0, 0, 1)
const HOME := Vector3(-1.75, 0.10, 0)
const T_TAKE := 0.60
const T_OFF := 0.66
const T_SET := 1.18                       # on the ground
const T_FREE := 1.27                      # hand comes off
const T_UP := 1.62
const T_TURN := 1.74
const T_GO := 1.98
const T_HIT := 4.40
const T_BOOM := 5.46
const SETB := Vector3(0.62, 0.42, 0.0175) # where it is set down, body space
const FULL := ["frag", "thermite", "seeker"]
const EMPTY := ["frag", "thermite", ""]

static func info() -> Dictionary: return {"title": "Seeker: latched on", "len": LEN, "loop": false, "cw": 65, "ch": 41, "px": 0.455, "py": 0.70}

# ---------------------------------------------------------------- the gun carrier. Its own space: x forward, y right, ground at 0
const VPOS := Vector3(1.02, -0.74, 0)
const VYAW := -0.30
const SK := 0.92         # skirt face
const DK := 0.80         # deck height
const TF := 0.47         # turret side face
const TT := 1.26         # turret roof
const BITE := Vector3(-0.12, TF, 1.03)

static func hull(t: float) -> Transform3D:   # rocks on its springs
	var X := Transform3D(Basis(Z, VYAW), VPOS)
	var d := t - T_BOOM
	var rl := 0.0
	var pt := 0.0
	var dz := 0.0
	if t > T_HIT:
		rl = 0.010 * sin((t - T_HIT) * 15.0) * R.ss(T_HIT + 0.1, T_HIT + 0.3, t) * (1.0 - R.ss(T_BOOM - 0.02, T_BOOM, t))
	if d > 0.0:
		var e := exp(-d * 4.2)
		rl = 0.050 * e * sin(d * 17.0)
		pt = 0.016 * e * sin(d * 14.0 + 0.8)
		dz = -0.030 * e * sin(d * 19.0)
	return X * Transform3D(Basis(Vector3(1, 0, 0), rl) * Basis(Vector3(0, 1, 0), pt), Vector3(0, 0, dz))

static func aim_yaw(t: float) -> float:   # searches, swings over the seeker's head, away again; then tries to throw it off
	var a := K.c1([[0.0, -0.10], [0.9, -0.55], [1.7, -0.45], [2.55, 0.55], [2.86, 0.95], [3.12, 0.92], [3.62, 0.10], [3.95, 0.0], [T_HIT, 0.0], [T_HIT + 0.09, 0.05], [T_HIT + 0.30, 0.62], [T_HIT + 0.38, 0.60], [T_HIT + 0.62, -0.28], [T_HIT + 0.70, -0.26], [T_HIT + 0.92, 0.44], [T_BOOM, 0.40], [T_BOOM + 0.10, 0.52], [T_BOOM + 0.4, 0.50]], t)
	return a

static func turret(t: float) -> Transform3D:   # in the hull's space
	var d := t - T_BOOM
	var up := 0.0
	var tl := 0.0
	if d > 0.0:      # thrown off its ring, comes down crooked
		up = maxf(0.035 * R.ss(0.0, 0.05, d), 1.05 * d - 4.905 * d * d)
		tl = 0.115 * R.ss(0.0, 0.10, d) + 0.05 * exp(-d * 7.0) * sin(d * 24.0)
	return Transform3D(Basis(Z, aim_yaw(t)) * Basis(Vector3(1, 0.35, 0).normalized(), tl), Vector3(0, 0, up))

static func gun_pitch(t: float) -> float:   # muzzle up +
	var d := t - T_BOOM
	if d < 0.0:
		return 0.05 + 0.02 * sin(t * 1.7)
	if d < 0.22:
		return 0.05 - 0.27 * pow(d / 0.22, 2.0)
	return -0.22 + 0.10 * exp(-(d - 0.22) * 6.0) * absf(sin((d - 0.22) * 13.0))

static func live(t: float) -> float:   # its lamps
	var d := t - T_BOOM
	if d < 0.0:
		return 1.0
	return 0.0 if d > 0.55 else (0.7 if fposmod(d * 9.0, 1.0) < 0.4 else 0.05)

static func carrier(S: Array, T: Dictionary, t: float) -> void:
	var n0 := S.size()
	B.rng.seed = 91
	V.lit = live(t)
	var F := B.fx(T, Vector3.ZERO, Vector3(1, 0, 0), Z)
	var TA: Array = V.TA
	var TB: Array = V.TB
	# tracks and wheels
	for s: float in [-1.0, 1.0]:
		var pt := M.part(S, 1)
		var y0 := s * 0.60
		var y1 := s * 0.885
		var lo := minf(y0, y1)
		var hi := maxf(y0, y1)
		var ol := [Vector2(-1.02, 0.0), Vector2(0.95, 0.0), Vector2(1.33, 0.27), Vector2(1.36, 0.46), Vector2(1.18, 0.62), Vector2(-1.15, 0.62), Vector2(-1.34, 0.46), Vector2(-1.32, 0.28)]
		M.prism(pt, F, ol.map(func(q): return Vector3(q.x, lo, q.y)), Vector3(0, hi - lo, 0), V.GU)
		for i in 26:      # links
			var x := -1.00 + i * 0.078
			B.bx(pt, F, x, x + 0.050, lo + 0.01, hi + 0.006 * maxf(0.0, s), 0.0, 0.035, TB if i % 2 == 0 else V.GU, 0.004)
		var w := M.part(S, 1)
		for i in 5:
			var c := Vector3(-0.86 + i * 0.43, s * 0.885, 0.185)
			M.cyl(w, F, c, Vector3(0, s, 0), 0.165, 0.022, 18, V.GU, {"edge": false})
			M.cyl(w, F, c + Vector3(0, s * 0.018, 0), Vector3(0, s, 0), 0.118, 0.012, 16, TB, {"edge": false})
			B.disc(w, F, c + Vector3(0, s * 0.032, 0), Vector3(0, s, 0), 0.040, B.SEAM, 10)
		for x: float in [-1.17, 1.19]:
			M.cyl(w, F, Vector3(x, s * 0.885, 0.40), Vector3(0, s, 0), 0.150, 0.022, 14, TB, {"edge": false})
			B.disc(w, F, Vector3(x, s * 0.910, 0.40), Vector3(0, s, 0), 0.055, B.SEAM, 10)
		# skirt: four hung plates
		var k := M.part(S, 2)
		for i in 4:
			var x0 := -1.24 + i * 0.62
			var x1 := x0 + 0.612
			VK.pl(k, F, [Vector3(x0, s * 0.897, 0.30 + (0.10 if i == 0 or i == 3 else 0.0)), Vector3(x1, s * 0.897, 0.30 + (0.10 if i == 3 else 0.0)), Vector3(x1, s * 0.897, DK - 0.02), Vector3(x0, s * 0.897, DK - 0.02)], Vector3(0, s, 0), 0.022, 0.010, TA, 0.22)
	# hull
	var h := M.part(S, 2)
	B.bx(h, F, -1.26, 1.02, -0.60, 0.60, 0.26, DK - 0.02, TB, 0.03)
	M.prism(h, F, [Vector3(1.02, -0.60, 0.26), Vector3(1.24, -0.60, 0.34), Vector3(1.40, -0.60, 0.50), Vector3(1.02, -0.60, DK - 0.02)], Vector3(0, 1.20, 0), TA)
	B.bx(h, F, -1.30, 1.04, -0.92, 0.92, DK - 0.035, DK, TA, 0.008)
	M.prism(h, F, [Vector3(1.04, -0.92, DK - 0.035), Vector3(1.36, -0.92, 0.62), Vector3(1.36, -0.92, 0.65), Vector3(1.04, -0.92, DK)], Vector3(0, 0.32, 0), TA)
	M.prism(h, F, [Vector3(1.04, 0.60, DK - 0.035), Vector3(1.36, 0.60, 0.62), Vector3(1.36, 0.60, 0.65), Vector3(1.04, 0.60, DK)], Vector3(0, 0.32, 0), TA)
	var e := M.part(S, 3)
	VK.vent(e, F, Vector3(-0.98, 0.0, DK + 0.003), Vector3(0, 0.40, 0), Vector3(0.20, 0, 0), Z, 7)
	VK.seam(e, F, [Vector3(-0.72, -0.92, DK), Vector3(-0.72, 0.92, DK)], Z)
	VK.seam(e, F, [Vector3(0.70, -0.92, DK), Vector3(0.70, 0.92, DK)], Z)
	B.bx(e, F, 0.20, 0.78, -0.90, -0.66, DK, DK + 0.13, TB, 0.012)      # box and rolled net on the far side
	B.rod(e, F, Vector3(-1.10, 0.74, DK + 0.055), Vector3(-0.80, 0.74, DK + 0.055), 0.055, V.CR, 10)
	for x: float in [-1.02, -0.88]:
		B.rod(e, F, Vector3(x - 0.012, 0.74, DK + 0.055), Vector3(x + 0.012, 0.74, DK + 0.055), 0.058, V.GU, 10)
	B.bx(e, F, -1.33, -1.26, -0.50, -0.20, 0.42, 0.62, V.GU, 0.01)      # exhaust, tail lamps, tow hook
	for s: float in [-1.0, 1.0]:
		V.amber(e, F, Vector3(-1.305, s * 0.80, DK - 0.10), Vector3(0, 0.045, 0), Vector3(0, 0, 0.016), Vector3(-1, 0, 0))
		V.amber(e, F, Vector3(0.90, s * 0.9205, DK - 0.10), Vector3(0.045, 0, 0), Vector3(0, 0, 0.012), Vector3(0, s, 0))
	M.cyl(e, F, Vector3(0, 0, DK + 0.015), Z, 0.44, 0.030, 28, V.GU, {"edge": false})
	# turret
	var n1 := S.size()
	var q := M.part(S, 4)
	var o2 := [Vector2(0.58, -0.22), Vector2(0.58, 0.22), Vector2(0.32, TF), Vector2(-0.46, TF), Vector2(-0.62, 0.30), Vector2(-0.62, -0.30), Vector2(-0.46, -TF), Vector2(0.32, -TF)]
	G.stack(q, F, o2, [[DK + 0.045, 0.94], [DK + 0.075, 1.0], [TT - 0.05, 1.0], [TT, 0.90]], TA)
	for s: float in [-1.0, 1.0]:
		VK.seam(q, F, [Vector3(-0.40, s * TF, DK + 0.09), Vector3(-0.40, s * TF, TT - 0.06)], Vector3(0, s, 0))
		VK.seam(q, F, [Vector3(0.24, s * TF, DK + 0.09), Vector3(0.24, s * TF, TT - 0.06)], Vector3(0, s, 0))
		V.amber(q, F, Vector3(0.12, s * TF, TT - 0.085), Vector3(0.06, 0, 0), Vector3(0, 0, 0.010), Vector3(0, s, 0), 0.05)
		for x: float in [-0.36, -0.28, 0.20, 0.28]:
			VK.bolt(q, F, Vector3(x, s * TF, DK + 0.105), Vector3(0, s, 0), 0.013)
	var u := M.part(S, 5)
	B.bx(u, F, -0.92, -0.60, -0.26, 0.26, DK + 0.12, TT - 0.04, TB, 0.02)      # ammunition box behind
	VK.seam(u, F, [Vector3(-0.92, -0.26, DK + 0.24), Vector3(-0.92, 0.26, DK + 0.24)], Vector3(-1, 0, 0))
	B.bx(u, F, 0.02, 0.24, -0.30, -0.10, TT, TT + 0.15, TB, 0.02)               # sight head
	V.amber(u, F, Vector3(0.241, -0.20, TT + 0.09), Vector3(0, 0.055, 0), Vector3(0, 0, 0.026), Vector3(1, 0, 0), 0.05)
	B.rod(u, F, Vector3(-0.48, -0.30, TT - 0.02), Vector3(-0.56, -0.32, TT + 0.62), 0.007, V.GU, 5)
	if t < T_BOOM:
		lid(S, T, Transform3D(Basis.IDENTITY, Vector3(-0.18, 0.12, TT)))
	else:
		B.disc(u, F, Vector3(-0.18, 0.12, TT + 0.004), Z, 0.165, B.SEAM, 18)
	# gun on its trunnion
	var n2 := S.size()
	var g := M.part(S, 5)
	B.bx(g, F, 0.40, 0.72, -0.13, 0.13, DK + 0.12, DK + 0.36, TB, 0.03)
	B.rod(g, F, Vector3(0.70, 0, 1.04), Vector3(1.02, 0, 1.04), 0.052, V.GU, 12)
	B.rod(g, F, Vector3(1.00, 0, 1.04), Vector3(1.50, 0, 1.04), 0.030, V.GU, 10)
	B.rod(g, F, Vector3(1.48, 0, 1.04), Vector3(1.62, 0, 1.04), 0.046, TB, 10)
	B.disc(g, F, Vector3(1.622, 0, 1.04), Vector3(1, 0, 0), 0.026, B.SEAM, 10)
	R._move(S, n2, S.size(), R.turn(Vector3(0, 1, 0), -gun_pitch(t), Vector3(0.45, 0, 1.04)))
	if t > T_BOOM:      # burnt hole where it sat
		var b := M.part(S, 6)
		for i in 6:
			V._disc(b, T, BITE + Vector3(0, 0.004 + 0.0004 * i, -0.02), Vector3(0, 1, 0), 0.20 * (1.0 - 0.13 * i), Color(0.09, 0.08, 0.07, 0.30 + 0.12 * i), 2)
		V._disc(b, T, BITE + Vector3(0, 0.008, -0.03), Vector3(0, 1, 0), 0.058, Color8(12, 11, 10), 5)
	R._move(S, n1, S.size(), turret(t))
	R._move(S, n0, S.size(), hull(t))
	if t >= T_BOOM:      # the hatch: blown up, tumbles, rings down on the ground
		var d := t - T_BOOM
		var X := hull(T_BOOM) * turret(T_BOOM) * Transform3D(Basis.IDENTITY, Vector3(-0.18, 0.12, TT))
		lid(S, T, X if d <= 0.0 else cast_off(X, d))

## The hatch in the air, then ringing down flat on the ground like a dropped coin.
static func cast_off(X: Transform3D, d: float) -> Transform3D:
	var v := Vector3(0.10, 1.12, 4.0)
	var c := X.origin
	var land := (v.z + sqrt(v.z * v.z + 19.62 * (c.z - 0.06))) / 9.81
	var ax := Vector3(1.0, 0.45, 0).normalized()
	if d < land:
		var w := (TAU * 2.0 + 0.42) / land
		var b := Basis(ax, w * d) * Basis.IDENTITY.slerp(X.basis.orthonormalized(), 1.0 - R.ss(0.0, 0.3, d))
		return Transform3D(b, c + v * d - Vector3(0, 0, 4.905 * d * d))
	var e := d - land
	var q := c + v * land
	var tilt := 0.42 * exp(-e * 5.0)
	var slide := (1.0 - exp(-e * 5.0)) * 0.16
	var a := ax.rotated(Z, 26.0 * e + 10.0 * e * e)
	return Transform3D(Basis(a, tilt), Vector3(q.x, q.y, 0.002 + 0.172 * sin(tilt)) + Vector3(v.x, v.y, 0) * slide)

static func lid(S: Array, T: Dictionary, X: Transform3D) -> void:
	var n := S.size()
	var pt := M.part(S, 5)
	var F := B.fx(T, Vector3.ZERO, Vector3(1, 0, 0), Z)
	M.cyl(pt, F, Vector3(0, 0, 0.014), Z, 0.175, 0.014, 18, V.TB, {"edge": false})
	M.cyl(pt, F, Vector3(0, 0, 0.034), Z, 0.120, 0.008, 16, V.TA, {"edge": false})
	B.rod(pt, F, Vector3(-0.05, -0.06, 0.055), Vector3(0.05, -0.06, 0.055), 0.008, V.GU, 6)
	R._move(S, n, S.size(), X)

# ---------------------------------------------------------------- the seeker
## Its way in the carrier's space, baked every centimetre: [surface point, normal]. Then smoothed, so it leans through every corner.
static var W: Array = []
static var D := PackedFloat32Array()
static var MARK := {}

static func bake() -> void:
	if not W.is_empty():
		return
	var X := hull(0.0).affine_inverse()
	var a: Vector3 = X * (HOME + Vector3(SETB.x, SETB.y, 0))
	var b := Vector3(-1.02, SK, 0)
	var raw: Array = []
	var line := func(p: Vector3, q: Vector3, n: Vector3) -> void:
		var k := maxi(1, int(p.distance_to(q) / 0.01))
		for i in k:
			raw.append([p.lerp(q, float(i) / k), n])
	var ctl := [a, a.lerp(b, 0.33) + Vector3(0, 0.26, 0), b + Vector3(-0.10, 0.46, 0), b]
	var last: Vector3 = a
	for i in range(1, 121):
		var u := i / 120.0
		var q: Vector3 = ctl[0] * pow(1 - u, 3) + ctl[1] * 3.0 * u * pow(1 - u, 2) + ctl[2] * 3.0 * u * u * (1 - u) + ctl[3] * pow(u, 3)
		line.call(last, q, Z)
		last = q
	MARK["foot"] = raw.size()
	line.call(b, Vector3(-0.86, SK, DK), Vector3(0, 1, 0))
	MARK["deck"] = raw.size()
	line.call(Vector3(-0.86, SK, DK), Vector3(-0.20, TF, DK), Z)
	MARK["tur"] = raw.size()
	line.call(Vector3(-0.20, TF, DK), Vector3(BITE.x, TF, BITE.z + 0.10), Vector3(0, 1, 0))
	const HW := 7
	var s := 0.0
	for i in raw.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		var c := 0.0
		for j in range(maxi(0, i - HW), mini(raw.size(), i + HW + 1)):
			p += raw[j][0]
			n += raw[j][1]
			c += 1.0
		p /= c
		n = n.normalized()
		var edge := 0.0      # over an outside edge the belly rides higher
		if absi(i - int(MARK.deck)) < HW:
			edge = 0.030 * (1.0 - absf(i - int(MARK.deck)) / HW)
		if W.size() > 0:
			s += p.distance_to(W[-1][0])
		W.append([p, n, edge])
		D.append(s)

static func way(t: float) -> float:   # metres along: dash, flat stop at the skirt, up in two bursts
	bake()
	var f := D[int(MARK.foot) - 14]
	var k := D[int(MARK.deck) - 8]
	var e := D[int(MARK.tur) + 23]
	return K.c1([[T_GO, 0.0], [T_GO + 0.14, 0.10], [2.88, f - 0.10], [2.98, f], [3.24, f], [3.36, f + 0.09], [3.78, k - 0.03], [3.88, k], [3.96, k + 0.02], [T_HIT - 0.06, e - 0.05], [T_HIT, e], [99.0, e]], t)

static func ride(t: float) -> Dictionary:   # carrier's space
	var s := way(t)
	var i := clampi(D.bsearch(s), 1, D.size() - 1)
	var u := clampf((s - D[i - 1]) / maxf(1e-6, D[i] - D[i - 1]), 0.0, 1.0)
	var n := ((W[i - 1][1] as Vector3).lerp(W[i][1], u)).normalized()
	var p := (W[i - 1][0] as Vector3).lerp(W[i][0], u)
	var i0 := maxi(0, i - 5)
	var i1 := mini(W.size() - 1, i + 5)
	var x := ((W[i1][0] as Vector3) - (W[i0][0] as Vector3))
	var v := clampf((way(t + 0.02) - way(t - 0.02)) / 0.04, 0.0, 1.0)
	x = (x - n * x.dot(n)).normalized().rotated(n, 0.14 * sin(t * 10.0) * v)
	if t < T_GO + 0.1:     # wakes up facing the robot, spins round
		x = x.rotated(n, PI * (1.0 - R.ss(T_TURN, T_GO + 0.02, t)))
	var flat := R.ss(2.94, 3.02, t) * (1.0 - R.ss(3.20, 3.28, t)) + 0.5 * R.ss(3.84, 3.90, t) * (1.0 - R.ss(3.94, 4.0, t))
	return {"p": p + n * (0.050 - 0.018 * flat + float(W[i][2]) + 0.003 * sin(t * 110.0) * v), "x": x, "z": n}

static func skin(p: Vector3) -> Vector3:   # nearest point on ground, skirt, deck or turret side
	var c := [Vector3(p.x, maxf(p.y, SK + 0.004), 0), Vector3(p.x, SK, clampf(p.z, 0.004, DK)), Vector3(p.x, clampf(p.y, TF + 0.004, SK), DK), Vector3(p.x, TF, clampf(p.z, DK + 0.004, TT))]
	var b: Vector3 = c[0]
	for q: Vector3 in c:
		if p.distance_to(q) < p.distance_to(b):
			b = q
	return b

static func clamp_at(u: float) -> Array:   # carrier's space, turret at rest
	var up: Vector3 = ride(T_HIT).x
	return G.latch(BITE, Vector3(0, 1, 0), Vector3(up.x, 0, up.z), u, func(p: Vector3) -> Vector3: return Vector3(p.x, TF, p.z))

static func seek(t: float) -> Array:   # [item, options], world
	bake()
	var X := hull(t)
	if t < T_SET:
		var p := body(t)
		var it := held(t, p)
		it.p = (it.p as Vector3) + HOME
		return [it, {"spin": 0.0, "drive": R.ss(T_OFF + 0.05, T_OFF + 0.35, t), "eye": 0.0}]
	if t < T_UP + 0.02:
		var u := R.ss(T_FREE, T_UP, t) * 0.7 + 0.3 * clampf((t - T_FREE) / (T_UP - T_FREE), 0.0, 1.0)
		var st := ride(T_UP)
		var g := X * G.X(st)
		var it := G.to_item(g)
		var h := lerpf(0.0185, 0.050, R.ss(0.30, 1.0, u)) + 0.008 * sin(PI * R.ss(0.6, 1.0, u))
		it.p = Vector3(g.origin.x, g.origin.y, h)
		return [it, {"open": u, "feet": G.stance(G.to_item(g)), "eye": R.ss(0.6, 1.0, u), "drive": 1.0}]
	if t < T_HIT:
		var it := G.to_item(X * G.X(ride(t)))
		var feet: Array = G.skitter(ride, t, 0.072, 0.050, skin).map(func(q): return X * (q as Vector3))
		var still := R.ss(2.96, 3.02, t) * (1.0 - R.ss(3.18, 3.24, t))
		return [it, {"open": 1.0, "feet": feet, "look": 0.6 * still * sin((t - 2.98) * 13.0)}]
	var u2 := (t - T_HIT) / 0.12
	var k := clamp_at(u2)
	var it1: Dictionary = k[0]
	var toes: Array = k[1]
	if u2 < 1.0:      # last steps run into the grip
		var w := R.ss(0.0, 0.8, u2)
		it1 = R.mix_item(ride(T_HIT), it1, w)
		var f0 := G.skitter(ride, T_HIT, 0.072, 0.050, skin)
		for i in 6:
			toes[i] = (f0[i] as Vector3).lerp(toes[i], w) + Vector3(0, 0.02 * sin(PI * w), 0)
	var Y := X * turret(t) if t < T_BOOM else X * turret(T_BOOM)
	return [G.to_item(Y * G.X(it1)), {"open": 1.0, "feet": toes.map(func(q): return Y * (q as Vector3)), "lit": G.beep(t - T_HIT - 0.16, T_BOOM - T_HIT - 0.16)}]

# ---------------------------------------------------------------- the robot
# t, pel dx, dy, dz, pyaw, ppitch, cyaw, cpitch, croll, hyaw, hpitch (added to R.combat()); croll - = right shoulder down
const BODY := [
	[0.06, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	[0.36, 0.000, 0.0, -0.150, 0.06, -0.02, 0.16, 0.06, 0.0, 0.0, 0.0],
	[0.62, 0.010, 0.0, -0.350, 0.10, -0.12, 0.22, -0.06, -0.05, 0.05, -0.05],
	[0.86, 0.030, 0.0, -0.480, 0.04, -0.30, 0.06, -0.42, -0.22, 0.15, -0.30],
	[1.08, 0.060, 0.01, -0.548, -0.02, -0.42, -0.14, -0.84, -0.46, 0.25, -0.62],
	[T_SET, 0.070, 0.01, -0.558, -0.04, -0.44, -0.16, -0.90, -0.50, 0.28, -0.70],
	[T_FREE, 0.070, 0.01, -0.556, -0.04, -0.44, -0.16, -0.89, -0.49, 0.28, -0.68],
	[1.62, 0.030, 0.0, -0.490, 0.02, -0.22, 0.0, -0.40, -0.16, 0.30, -0.45],
	[1.96, 0.012, 0.0, -0.442, 0.04, -0.10, 0.02, -0.06, 0.0, 0.10, -0.04],
	[2.16, 0.010, 0.0, -0.440, 0.04, -0.10, 0.0, -0.02, 0.0, 0.0, 0.0],
	[4.86, 0.010, 0.0, -0.440, 0.04, -0.10, 0.0, -0.02, 0.0, 0.0, 0.0],
	[5.14, 0.030, 0.0, -0.482, 0.0, -0.16, -0.14, -0.32, 0.0, -0.45, -0.32],
	[T_BOOM + 0.01, 0.034, 0.0, -0.490, -0.02, -0.16, -0.18, -0.36, 0.0, -0.62, -0.36],
	[T_BOOM + 0.08, 0.012, 0.0, -0.500, -0.03, -0.17, -0.20, -0.42, 0.0, -0.62, -0.42],
	[T_BOOM + 0.30, 0.028, 0.0, -0.490, 0.0, -0.16, -0.14, -0.36, 0.0, -0.20, -0.20],
	[6.02, 0.030, 0.0, -0.260, 0.05, -0.08, -0.03, -0.10, 0.0, 0.0, -0.02],
	[6.34, 0.0, 0.0, 0.006, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[6.60, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]]
const BUSY := [[0.06, 0.0], [0.44, 1.0], [1.62, 1.0], [2.02, 0.0], [4.84, 0.0], [5.12, 1.0], [5.86, 1.0], [6.30, 0.0]]      # 1 = head out of the gun

static func cover(t: float) -> float:   # he covers the carrier over the box while it works
	return K.c1([[1.7, 0.0], [2.1, -0.16], [4.7, -0.14], [6.4, -0.16], [6.62, -0.14], [7.1, 0.0]], t)

static func body(t: float) -> Dictionary:
	var c := R.combat(cover(t))
	var p := R.full(c)
	var a := K.ch(BODY, t)
	var busy: float = K.c1(BUSY, t)
	var br := sin(t * 2.8) * R.ss(1.9, 2.3, t) * (1.0 - R.ss(LEN - 0.6, LEN - 0.1, t))
	p.pel = (p.pel as Vector3) + Vector3(a[0], a[1], float(a[2]) + 0.003 * br)
	p.pyaw += a[3]
	p.ppitch += a[4]
	p["cB"] = K.trn(float(p.cyaw) + float(a[5]), float(p.cpitch) + float(a[6]) + 0.004 * br, a[7])
	p.hyaw += a[8]
	p.hpitch += a[9]
	p.hoff = (p.hoff as Vector3).lerp((p.cB as Basis) * Vector3(0.02, 0, 0), busy)
	p.hroll = lerpf(p.hroll, 0.0, busy)
	var kn := R.ss(0.20, 0.70, t) * (1.0 - R.ss(5.84, 6.28, t))
	K.feet(p, "l", [{"d": -1.0, "u": 99.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04}], t)
	K.feet(p, "r", [{"d": -1.0, "u": 99.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.14, 0.0], [0.70, -0.98], [5.84, -0.98], [6.32, 0.0]], "yk": [[0.14, 0.55], [0.70, 0.12], [5.84, 0.12], [6.32, 0.55]]}], t)
	if kn > 0.0:
		p["kr"] = K.kdef({"fryaw": p.fryaw, "pB": K.trn(p.pyaw, p.ppitch, 0.0)}, "r").lerp(Vector3(1.0, 0.18, -0.15), kn)
		K.kfloor(p, "r", 0.075)
	p["root"] = Transform3D(Basis.IDENTITY, HOME)
	return p

static func b_hand(d: Vector3, lid_: Vector3) -> Basis:   # fingers along d, lid toward lid_
	var z := (lid_ - d.normalized() * lid_.dot(d.normalized())).normalized()
	var x := -d.normalized()
	return Basis(x, z.cross(x), z)

static func carry(t: float) -> Dictionary:   # off the back, round the hip, down to the ground, then the empty hand draws back
	var ks := [
		[0.76, Vector3(-0.34, 0.26, 0.84), b_hand(Vector3(0.0, 0.12, -1), Vector3(-1, 0.6, 0.1))],
		[0.90, Vector3(-0.02, 0.56, 0.60), b_hand(Vector3(0.45, 0.10, -0.8), Vector3(0.1, 1, 0.45))],
		[1.04, Vector3(0.40, 0.52, 0.24), b_hand(Vector3(0.9, 0.0, -0.45), Vector3(0.25, 0.45, 1))],
		[T_SET, SETB, b_hand(Vector3(1, 0, 0), Z)],
		[T_FREE, SETB, b_hand(Vector3(1, 0, 0), Z)],
		[1.42, SETB + Vector3(-0.10, 0.03, 0.17), b_hand(Vector3(1, 0, -0.35), Vector3(0.3, 0.15, 1))],
		[1.62, Vector3(0.40, 0.36, 0.46), b_hand(Vector3(1, -0.2, 0.1), Vector3(-0.1, 0.5, 1))],
		[1.90, Vector3(0.36, 0.22, 0.86), b_hand(Vector3(1, -0.2, 0.1), Vector3(0, 1, 0.4))]]
	var q := K.frm(ks, t)
	return {"p": q[0], "x": (q[1] as Basis).x, "z": (q[1] as Basis).z}

static func held(t: float, p: Dictionary) -> Dictionary:
	var a := G.dock(p, 2, 0.085 * R.ss(T_OFF, T_OFF + 0.12, t))
	var it := R.mix_item(a, carry(t), R.ss(T_OFF + 0.07, T_OFF + 0.22, t))
	if t >= T_SET and t <= T_FREE:
		return it
	var h := G.hold(it, -(it.x as Vector3))
	var s: Vector3 = R.frames(p).shoulder_r
	var v: Vector3 = (h.p as Vector3) - s
	it.p = (it.p as Vector3) + v.limit_length(0.594) - v
	return it

static func reach(p: Dictionary) -> void:
	var v: Vector3 = (R.grip(p, "rifle", "l").p as Vector3) - (R.frames(p).shoulder_l as Vector3)
	var n := v.length()
	if n > 0.54:
		p.rp = (p.rp as Vector3) - v / n * (n - 0.54 - 0.055 * (1.0 - exp(-(n - 0.54) / 0.055)))

static func pose(t: float) -> Dictionary:
	var p := body(t)
	var c := R.combat(cover(t))
	var w := 1.0 - K.c1(BUSY, t)
	var bow := R.ss(0.70, 1.00, t) * (1.0 - R.ss(1.36, 1.70, t))
	K.gun(p, w, R.fwd(cover(t), 0.0), 0.0, Vector3(0.215, 0.200, 0.200).lerp(Vector3(0.235, 0.10, 0.24), bow), Vector3(0.22, -0.80, 0.62).lerp(Vector3(-0.12, -0.95, 0.28), bow), Vector3(0.55, -0.15, 0.80))
	p.polel = Vector3(-0.1, -0.8, -0.7).lerp(c.polel, w)
	p.poler = Vector3(-0.8, 0.6, -0.5).lerp(c.poler, w)
	reach(p)
	if t > 0.10 and t < 2.0:
		var it := held(t, p)
		var h := G.hold(it, -(it.x as Vector3), K.c1([[0.44, 0.12], [T_TAKE, 0.62], [T_SET + 0.01, 0.62], [T_FREE, 0.10], [1.9, 0.45]], t))
		if t < T_TAKE:
			h.p = (h.p as Vector3) + Vector3(0.03, 0.25, 0.02) * sin(PI * R.ss(0.16, T_TAKE - 0.02, t))
		var u := R.ss(0.16, 0.56, t) * (1.0 - R.ss(1.62, 1.94, t))
		p["rh"] = ["rifle", h, u] if u < 1.0 else h
		p.poler = (p.poler as Vector3).lerp(Vector3(-0.7, 0.8, 0.0), R.ss(0.16, 0.5, t) * (1.0 - R.ss(1.6, 1.9, t)))
		if t > T_SET and t < T_FREE:
			K.pin(p, "hand r", h.p)
		K.clamp_hand(p, "r")
	return p

# ---------------------------------------------------------------- effects
static func h01(i: float) -> float: return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

## A 12 cm charge: two frames of flash, fragments, a pressure ring over the ground, thin smoke. n = the way it is shaped to blow.
static func blast(S: Array, T: Dictionary, c: Vector3, n: Vector3, d: float, k := 1.0) -> void:
	if d < 0.0:
		return
	var pt := M.part(S, 8)
	if d < 0.055:
		var g := d / 0.055
		R.puff(pt, c, k * (0.34 + 0.20 * g), Color(1.0, 0.55, 0.22, 0.34 * (1.0 - 0.6 * g)))
		R.puff(pt, c, k * (0.23 + 0.10 * g), Color(1.0, 0.80, 0.50, 0.55 * (1.0 - 0.6 * g)))
		R.puff(pt, c, k * 0.13, Color(1.0, 0.97, 0.90, 0.95 * (1.0 - 0.5 * g)))
	if d < 0.20:
		for i in 16:
			var v := (Vector3(h01(i) - 0.5, h01(i + 40.0) - 0.5, h01(i + 80.0) - 0.35).normalized() + n * 0.45) * (9.0 + 9.0 * h01(i + 9.0))
			if d < 0.07 + 0.13 * h01(i + 3.0):
				var q := c + v * d
				if q.z > 0.01:
					M.dline(pt, T, c + v * maxf(0.0, d - 0.018), q, Color8(255, 214, 150) if d < 0.06 else Color8(226, 120, 60))
	if d < 0.65:     # dust lifted off the ground by the pressure
		var g := d / 0.65
		var r := k * 1.25 * (1.0 - exp(-d * 7.0))
		for i in 18:
			var a := TAU * i / 18.0 + 0.3 * h01(i)
			R.puff(pt, Vector3(c.x, c.y, 0.04 + 0.12 * g) + Vector3(cos(a), sin(a), 0) * r * (0.85 + 0.25 * h01(i + 5.0)), k * (0.07 + 0.17 * sqrt(g)), Color(0.64, 0.61, 0.53, 0.15 * (1.0 - g)))
	if d > 0.02 and d < 1.9:
		var g := d / 1.9
		for i in 13:
			var a := i * 2.399
			var o := Vector3(cos(a), sin(a), 0) * (0.35 + 0.65 * h01(i + 20.0)) * k * 0.42 * (1.0 - exp(-d * 6.0))
			var up := (0.10 + 0.34 * h01(i + 31.0)) * k * (1.0 - exp(-d * 5.0)) + 0.32 * d * (0.5 + h01(i + 2.0))
			var sh := lerpf(0.26, 0.52, clampf(d * 2.2, 0.0, 1.0))
			R.puff(pt, c + o + n * 0.25 * k * (1.0 - exp(-d * 6.0)) + Vector3(0.10 * d, 0.05 * d, up - 0.10), k * (0.09 + 0.22 * sqrt(g)), Color(sh, sh, sh * 0.98, 0.22 * pow(1.0 - g, 1.5) * minf(1.0, d * 22.0)))

static func shadow(S: Array, p: Vector3, n: Vector3, r: float, a := 0.30) -> void:   # contact shadow on any surface
	var pt := M.part(S, 0)
	for i in 12:
		B.disc(pt, R._T(), p + n * (0.0015 + 0.0001 * i), n, r * (1.0 - 0.07 * i), Color(0.03, 0.04, 0.03, a / 8.0), 22)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	bake()
	var p := pose(t)
	G.mount(S, T, p, FULL if t < T_OFF else EMPTY)
	var X := hull(t)
	if t >= T_OFF and t < T_BOOM:
		var q := seek(t)
		G.seeker(S, T, q[0], q[1])
		var c: Vector3 = q[0].p
		if t > T_SET - 0.3 and t < T_HIT:
			var f := Vector3(c.x, c.y, 0)
			var n := Z
			if t > T_GO:
				f = X * skin(X.affine_inverse() * c)
				n = (c - f).normalized()
			shadow(S, f, n, lerpf(0.075, 0.105, R.ss(T_FREE, T_UP, t)), 0.34 * R.ss(T_SET - 0.3, T_SET, t))
		if t > T_FREE:
			G.halo(M.part(S, 6), G.X(q[0]), Vector3(0, 0, 0.01 if t < T_HIT else 0.035), 0.12, G.RED, 0.10 * R.ss(T_FREE, T_UP, t) if t < T_HIT else 0.30 * float(q[1].lit))
	var d := t - T_BOOM
	var c1: Vector3 = hull(0.0) * turret(T_BOOM) * (BITE + Vector3(0, 0.02, 0))
	var out: Vector3 = (hull(0.0).basis * turret(T_BOOM).basis) * Vector3(0, 1, 0)
	blast(S, T, c1, out * 0.8 + Vector3(0, 0, 0.35), d, 1.1)
	R.sparks(S, T, c1, d - 0.03, 16, 3.4, out + Vector3(0, 0, 0.6), 0.5, 4)
	if d > 0.0:
		var hole: Vector3 = X * turret(t) * (BITE + Vector3(0, 0.03, 0))
		var top: Vector3 = X * turret(t) * Vector3(-0.18, 0.12, TT + 0.02)
		R.smoke(S, hole, t, 0.055, 6.0, Color(0.25, 0.25, 0.26, 0.20), 0.45, T_BOOM + 0.12)
		R.smoke(S, top, t, 0.080, 6.0, Color(0.22, 0.22, 0.23, 0.22), 0.65, T_BOOM + 0.05)
		R.sparks(S, T, hole, d - 0.50, 8, 1.7, out + Vector3(0, 0, 0.5), 0.4, 9)
		R.sparks(S, T, hole, d - 1.05, 6, 1.4, out + Vector3(0, 0, 0.7), 0.35, 15)
		for i in 4:      # dust shaken out along the tracks
			K.dust(S, X * Vector3(-0.9 + 0.6 * i, SK + 0.05, 0.02), d - 0.03, 0.14, out * 0.12, 0.7, 0.10)
	K.dust(S, HOME + Vector3(SETB.x - 0.05, SETB.y, 0), t - T_GO - 0.04, 0.05, Vector3(-0.10, 0, 0.01), 0.4, 0.12)

static func props(S: Array, T: Dictionary, t: float) -> void:
	carrier(S, T, t)
	for q: Array in [[Vector3(-0.60, -0.38, 0.37), Vector3(0.24, 0.34, 0.37)], [Vector3(-0.57, 0.16, 0.24), Vector3(0.21, 0.19, 0.24)]]:      # cover
		R.block(S, T, q[0], q[1], WOOD, 0.015)
		for e: float in [-0.8, 0.8]:
			R.block(S, T, (q[0] as Vector3) + Vector3((q[1] as Vector3).x * e, (q[1] as Vector3).y + 0.006, 0), Vector3(0.035, 0.010, (q[1] as Vector3).z), WOOD, 0.004)
const WOOD := [Color8(52, 40, 28), Color8(78, 61, 42), Color8(104, 83, 58), Color8(130, 106, 76), Color8(152, 127, 94), Color8(182, 158, 124)]

## Point a close camera follows (world metres, as in effects()): chest, then hand and seeker, then the seeker, then the spot where it went off.
static func focus(t: float) -> Vector3:
	var o := Vector3.ZERO
	var s := 0.0
	for i in range(-6, 7):
		var w := exp(-i * i / 13.0)
		o += look_at_(clampf(t + i * 0.030, 0.0, LEN)) * w
		s += w
	return o / s

static func look_at_(t: float) -> Vector3:
	var c: Vector3 = (seek(minf(t, T_BOOM - 0.001))[0] as Dictionary).p
	if t >= 0.6:
		return c
	return (HOME + B.bp(R.frames(body(t)).chest, Vector3(0.05, 0, 0.05))).lerp(c, R.ss(0.10, 0.60, t))
