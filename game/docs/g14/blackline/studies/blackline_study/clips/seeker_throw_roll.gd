extends RefCounted
## Seeker away: from the aimed stance the right hand takes the seeker off the back magnet, a low lunge bowls it out on its edge, the rifle is back in the
## shoulder before it has settled. The seeker lands, wobbles, steadies, drives off on its own round a crate and a heap of bricks, stops at a house corner,
## puts its eye out, ducks back, then goes round. Robot starts and ends EXACTLY in R.combat(), same spot. World metres, camera fixed.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const G = preload("../gear.gd")
const K = preload("../terrain_kit.gd")
const LEN := 5.5
const Z := Vector3(0, 0, 1)
const HOME := Vector3(-2.20, 0.0, 0)      # where the robot stands
const T_TAKE := 0.70                      # hand closed on the seeker
const T_OFF := 0.80                       # leaves the magnet
const T_REL := 1.52                       # leaves the hand
const FULL := ["breach", "emp", "seeker"]
const EMPTY := ["breach", "emp", ""]
# house, crate, bricks
const HX0 := 1.10
const HX1 := 2.20
const HY0 := -1.50
const HY1 := -0.36

static func info() -> Dictionary: return {"title": "Seeker: bowled out", "len": LEN, "loop": false, "cw": 67, "ch": 47, "px": 0.5, "py": 0.68}

# ---------------------------------------------------------------- the robot
# rows: t, pel dx, dy, dz, pyaw, ppitch, cyaw, cpitch, croll, hyaw, hpitch  (all added to R.combat())
const BODY := [
	[0.26, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	[0.50, -0.020, 0.010, 0.030, 0.10, 0.03, 0.18, 0.18, 0.04, 0.0, 0.02],
	[0.78, -0.030, 0.012, 0.040, 0.16, 0.02, 0.26, 0.16, 0.05, 0.0, 0.00],
	[1.02, 0.000, 0.010, 0.000, 0.24, -0.02, 0.44, 0.02, 0.02, 0.0, -0.02],
	[1.26, 0.170, 0.000, -0.130, 0.20, -0.14, 0.46, -0.28, 0.02, 0.0, 0.02],
	[1.42, 0.300, -0.005, -0.235, -0.08, -0.24, 0.08, -0.56, 0.04, 0.0, 0.10],
	[1.54, 0.350, -0.010, -0.250, -0.34, -0.24, -0.46, -0.58, 0.02, 0.0, 0.14],
	[1.70, 0.350, -0.010, -0.215, -0.40, -0.16, -0.62, -0.36, 0.0, 0.0, 0.10],
	[1.94, 0.215, -0.005, -0.120, -0.18, -0.05, -0.20, -0.10, 0.0, 0.0, 0.03],
	[2.18, 0.040, 0.000, -0.030, -0.02, -0.01, 0.0, -0.03, 0.0, 0.0, 0.0],
	[2.40, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]]
const FL := Vector3(0.27, -0.12, 0)
const FR := Vector3(-0.31, 0.15, 0)

static func cover(t: float) -> float:   # the muzzle stays just ahead of the seeker, then on the corner
	return K.c1([[2.30, 0.0], [2.62, 0.085], [2.95, 0.05], [3.36, -0.055], [4.75, -0.065], [5.25, 0.0]], t)

static func body(t: float) -> Dictionary:   # everything but the arms and the rifle
	var p := R.full(R.combat(cover(t)))
	var a := K.ch(BODY, t)
	var br := sin(t * TAU * 0.45) * R.ss(2.3, 2.8, t) * (1.0 - R.ss(LEN - 0.5, LEN, t))
	p.pel = (p.pel as Vector3) + Vector3(a[0], a[1], float(a[2]) + 0.003 * br)
	p.pyaw += a[3]
	p.ppitch += a[4]
	p.cyaw += a[5]
	p.cpitch += float(a[6]) + 0.004 * br
	p.croll += a[7]
	p.hyaw += a[8]
	p.hpitch += a[9]
	var up := R.ss(0.28, 0.55, t) * (1.0 - R.ss(1.86, 2.20, t))   # head comes out of the gun while the hands work
	p.hoff = (p.hoff as Vector3).lerp(Vector3(0.03, 0, 0), up)
	p.hroll = lerpf(p.hroll, 0.0, up)
	K.feet(p, "l", [{"d": -1.0, "u": 1.00, "s": FL, "y": -0.04, "p": [[0.90, 0.0], [1.00, -0.25]], "h": 0.07}, {"d": 1.28, "u": 1.86, "s": FL + Vector3(0.40, -0.02, 0), "y": -0.02, "p": [[1.28, 0.16], [1.36, 0.0], [1.76, 0.0], [1.86, 0.12]], "L": 0.135, "h": 0.06}, {"d": 2.16, "u": 99.0, "s": FL, "y": -0.04, "p": [[2.16, -0.10], [2.24, 0.0]]}], t)
	K.feet(p, "r", [{"d": -1.0, "u": 99.0, "s": FR, "y": 0.55, "p": [[1.02, 0.0], [1.44, -0.62], [1.72, -0.62], [2.10, 0.0]], "yk": [[1.05, 0.55], [1.45, 0.25], [1.75, 0.25], [2.10, 0.55]]}], t)
	p["root"] = Transform3D(Basis.IDENTITY, HOME)
	return p

## The seeker in the hand, body space: off the magnet, back past the hip, down and forward along the leg.
static func b_hand(d: Vector3, lid: Vector3) -> Basis:   # fingers along d, lid toward lid
	var z := (lid - d.normalized() * lid.dot(d.normalized())).normalized()
	var x := -d.normalized()
	return Basis(x, z.cross(x), z)

static func swing(t: float) -> Dictionary:
	var ks := [
		[0.90, Vector3(-0.42, 0.20, 1.13), b_hand(Vector3(-0.10, 0.10, -1), Vector3(-1, 0.45, 0.1))],
		[1.06, Vector3(-0.54, 0.42, 1.02), b_hand(Vector3(-0.45, 0.10, -0.9), Vector3(-0.35, 1, 0))],
		[1.22, Vector3(-0.52, 0.46, 0.90), b_hand(Vector3(-0.60, 0.05, -0.8), Vector3(0, 1, 0))],
		[1.34, Vector3(-0.24, 0.42, 0.62), b_hand(Vector3(-0.30, 0.0, -0.95), Vector3(0, 1, 0))],
		[1.44, Vector3(0.24, 0.37, 0.35), b_hand(Vector3(0.15, 0.0, -1.0), Vector3(0, 1, 0))],
		[1.52, Vector3(0.56, 0.34, 0.33), b_hand(Vector3(0.55, 0.0, -0.85), Vector3(0, 1, 0))],
		[1.62, Vector3(0.92, 0.27, 0.50), b_hand(Vector3(0.95, -0.05, -0.20), Vector3(-0.05, 1, 0.1))],
		[1.74, Vector3(1.08, 0.17, 0.80), b_hand(Vector3(1.0, -0.15, 0.35), Vector3(-0.2, 1, 0.35))],
		[1.90, Vector3(0.95, 0.14, 1.00), b_hand(Vector3(1.0, -0.15, 0.25), Vector3(-0.2, 1, 0.4))]]
	var q := K.frm(ks, t)
	return {"p": q[0], "x": (q[1] as Basis).x, "z": (q[1] as Basis).z}

static func held(t: float, p: Dictionary) -> Dictionary:
	var a := G.dock(p, 2, 0.085 * R.ss(T_OFF, T_OFF + 0.15, t))
	var it := R.mix_item(a, swing(t), R.ss(T_OFF + 0.08, T_OFF + 0.26, t))
	# never past the arm's reach: hand and seeker come in together
	var h := G.hold(it, -(it.x as Vector3))
	var s: Vector3 = R.frames(p).shoulder_r
	var v: Vector3 = (h.p as Vector3) - s
	it.p = (it.p as Vector3) + v.limit_length(0.594) - v
	return it

## The left hand never lets go of the fore-end: a rifle carried too far out comes in with it.
static func reach(p: Dictionary) -> void:
	var v: Vector3 = (R.grip(p, "rifle", "l").p as Vector3) - (R.frames(p).shoulder_l as Vector3)
	var n := v.length()
	if n > 0.54:
		p.rp = (p.rp as Vector3) - v / n * (n - 0.54 - 0.055 * (1.0 - exp(-(n - 0.54) / 0.055)))

static func pose(t: float) -> Dictionary:
	var p := body(t)
	var c := R.combat(cover(t))
	var w := 1.0 - R.ss(0.28, 0.62, t) * (1.0 - R.ss(1.72, 2.20, t))
	# rifle: from the shoulder to a one-hand carry across the body, muzzle low and left, and back
	var low := R.ss(0.82, 1.06, t) * (1.0 - R.ss(1.65, 1.95, t))
	var dip := R.ss(1.24, 1.44, t) * (1.0 - R.ss(1.60, 1.86, t))      # deepest part of the lunge: over the front knee
	K.gun(p, w, R.fwd(cover(t), 0.0), 0.0, Vector3(0.215, 0.135, 0.185).lerp(Vector3(0.255, 0.10, 0.215), low).lerp(Vector3(0.27, 0.10, 0.265), dip), Vector3(0.36, -0.68, -0.60).lerp(Vector3(0.50, -0.84, 0.05), low).lerp(Vector3(0.42, -0.84, 0.30), dip), Vector3(0.40, -0.50, 0.75))
	p.polel = (c.polel as Vector3).lerp(Vector3(-0.2, -0.9, -0.7), 1.0 - w)
	reach(p)
	if t > 0.28 and t < 2.12:
		var it := held(t, p)
		var h := G.hold(it, -(it.x as Vector3), K.c1([[0.52, 0.12], [T_TAKE, 0.62], [T_REL - 0.03, 0.62], [T_REL + 0.05, 0.15], [1.9, 0.35]], t))
		if t < T_TAKE:      # comes in from outside, over the hip
			h.p = (h.p as Vector3) + Vector3(-0.02, 0.17, 0.03) * sin(PI * R.ss(0.30, T_TAKE - 0.02, t))
		var u := R.ss(0.30, 0.66, t) * (1.0 - R.ss(1.78, 2.10, t))
		p["rh"] = ["rifle", h, u] if u < 1.0 else h
		p.poler = (c.poler as Vector3).lerp(Vector3(-0.75, 0.75, -0.25), R.ss(0.28, 0.60, t) * (1.0 - R.ss(1.24, 1.44, t))).lerp(Vector3(-0.6, 0.55, 0.1), R.ss(1.24, 1.44, t) * (1.0 - R.ss(1.72, 2.05, t)))
		K.clamp_hand(p, "r")
	return p

# ---------------------------------------------------------------- the seeker, world space
static var C := {}      # baked once: release, landing, path samples, distance over time
const DT := 0.005
const T0 := 1.0
# speed after the first bounce: scrubs off while it wobbles, then the motor bites
const VT := [[0.0, 1.0], [0.55, 0.42], [0.70, 0.40], [1.10, 1.12], [1.90, 1.12]]

static func bake() -> void:
	if not C.is_empty():
		return
	var at := func(t: float) -> Dictionary:
		var it := held(t, body(t))
		it.p = (it.p as Vector3) + HOME
		return it
	var r: Dictionary = at.call(T_REL)
	var v: Vector3 = ((r.p as Vector3) - (at.call(T_REL - 0.02).p as Vector3)) / 0.02
	C["r"] = r
	C["v"] = Vector3(v.x, v.y * 0.4, minf(v.z, 0.1))
	v = C.v
	var h: float = (r.p as Vector3).z - G.TYRE
	var tf := (v.z + sqrt(v.z * v.z + 19.62 * h)) / 9.81
	C["land"] = T_REL + tf
	var L: Vector3 = (r.p as Vector3) + v * tf
	L.z = 0.0
	C["vin"] = 9.81 * tf - v.z
	var pts := [L - Vector3(v.x, v.y, 0) * 0.2, L, Vector3(-0.34, 0.40, 0), Vector3(0.20, 0.45, 0), Vector3(0.66, 0.31, 0), Vector3(1.06, 0.02, 0), Vector3(1.48, -0.16, 0), Vector3(1.92, -0.18, 0), Vector3(2.30, -0.26, 0), Vector3(2.46, -0.62, 0), Vector3(2.45, -1.10, 0), Vector3(2.38, -1.52, 0), Vector3(2.10, -1.78, 0), Vector3(1.6, -1.82, 0), Vector3(1.0, -1.82, 0), Vector3(0.0, -1.82, 0)]
	var P := PackedVector3Array()
	var D := PackedFloat32Array()
	var s := 0.0
	for i in range(1, pts.size() - 2):
		for j in 40:
			var u := j / 40.0
			var a: Vector3 = pts[i - 1]
			var b: Vector3 = pts[i]
			var c: Vector3 = pts[i + 1]
			var e: Vector3 = pts[i + 2]
			var q := 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - e) * u * u + (3.0 * b - a - 3.0 * c + e) * u * u * u)
			if P.size() > 0:
				s += q.distance_to(P[P.size() - 1])
			P.append(q)
			D.append(s)
	C["P"] = P
	C["D"] = D
	C["cor"] = 0.0
	for i in P.size():      # arc length where it first stops: just short of the corner
		if P[i].x > HX1 - 0.17 and float(C.cor) == 0.0:
			C["cor"] = D[i]

## Metres along the path at time t.
static func way(t: float) -> float:
	bake()
	var a: float = C.land
	var c: float = C.cor
	var v: float = (C.v as Vector3).x * 0.78
	return K.c1([[a - 0.2, -0.2 * v], [a, 0.0], [a + 0.14, 0.13 * v], [a + 0.34, 0.25 * v], [a + 0.56, 0.32 * v], [a + 0.74, 0.32 * v + 0.20], [T_COR - 0.34, c - 0.62], [T_COR - 0.12, c - 0.09], [T_COR + 0.02, c], [T_PEEK, c], [T_PEEK + 0.20, c + 0.235], [T_DUCK, c + 0.245], [T_DUCK + 0.13, c + 0.03], [T_RUN, c + 0.02], [T_RUN + 0.16, c + 0.20], [T_RUN + 0.40, c + 0.92], [T_RUN + 0.62, c + 1.68], [T_RUN + 0.84, c + 2.46], [T_RUN + 1.1, c + 3.3]], t)
const T_COR := 3.36
const T_PEEK := 3.58
const T_DUCK := 4.28
const T_RUN := 4.60

static func along(s: float) -> Vector3:
	var P: PackedVector3Array = C.P
	var D: PackedFloat32Array = C.D
	if s <= 0.0:
		return P[0] + (P[1] - P[0]).normalized() * s
	var i := clampi(D.bsearch(s), 1, D.size() - 1)
	return P[i - 1].lerp(P[i], clampf((s - D[i - 1]) / maxf(1e-6, D[i] - D[i - 1]), 0.0, 1.0))

static func hop(d: float) -> float:   # lowest point above ground, d s after landing
	var v: float = C.vin
	for e: float in [0.30, 0.13, 0.06]:
		var u := v * e
		var T := 2.0 * u / 9.81
		if d < T:
			return u * d - 4.905 * d * d
		d -= T
	return 0.0

static func seek(t: float) -> Array:
	bake()
	var a: float = C.land
	if t < T_REL:
		var it := held(t, body(t))
		it.p = (it.p as Vector3) + HOME
		return [it, {"spin": 0.0, "drive": R.ss(T_OFF + 0.05, T_OFF + 0.35, t), "eye": 0.0}]
	var d := t - a
	var s := way(t)
	var wob := exp(-maxf(0.0, d) * 2.7) * R.ss(-0.10, 0.08, d)
	var dv := along(s + 0.05) - along(s - 0.05)
	dv = dv.normalized().rotated(Z, 0.30 * wob * sin(d * 19.0 + 0.9))
	var pk := R.ss(T_PEEK, T_PEEK + 0.22, t) * (1.0 - R.ss(T_DUCK, T_DUCK + 0.14, t))      # turned to look round the corner
	var spin := s / G.TYRE
	if d < 0.0:
		var f := t - T_REL
		var c: Vector3 = (C.r.p as Vector3) + (C.v as Vector3) * f - Vector3(0, 0, 4.905 * f * f)
		var lv := G.roll_item(c - Z * G.TYRE, dv, 1.0, -0.16 * R.ss(0.0, 0.2, f))
		var it := R.mix_item(C.r, lv, R.ss(0.0, 0.16, f))
		it.p = c
		return [it, {"spin": 18.0 * d, "drive": 1.0, "eye": 0.0}]
	# leans into its turns like a motorcycle
	var h := 0.09
	var acc := (along(way(t + h)) - 2.0 * along(s) + along(way(t - h))) / (h * h)
	var right := Z.cross(dv)
	var lean := clampf(atan(-acc.dot(right) / 9.81), -0.58, 0.58) * R.ss(0.25, 0.5, d)
	lean += -0.42 * wob * cos(d * 17.0) + 0.030 * sin(t * 9.0) * R.ss(T_COR, T_COR + 0.2, t) * (1.0 - R.ss(T_RUN, T_RUN + 0.1, t))
	lean -= 0.10 * pk
	var c2 := along(s) + Z * hop(d)
	return [G.roll_item(c2, dv.rotated(Z, -0.55 * pk), 1.0, lean), {"spin": spin, "drive": 1.0, "eye": R.ss(T_COR + 0.04, T_COR + 0.24, t) * (1.0 - R.ss(T_RUN - 0.05, T_RUN + 0.10, t)), "look": 0.0}]

# ---------------------------------------------------------------- drawing
static func puffs(S: Array, c: Vector3, d: float, size: float, dir: Vector3, life := 0.5) -> void:
	K.dust(S, c, d, size, dir, life, 0.12)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	bake()
	var p := pose(t)
	G.mount(S, T, p, FULL if t < T_OFF else EMPTY)
	if t >= T_OFF:
		var q := seek(t)
		G.seeker(S, T, q[0], q[1])
		var c: Vector3 = q[0].p
		if t > T_REL:
			G.halo(R.M.part(S, 6), G.X(q[0]), Vector3.ZERO, 0.115, G.RED, 0.14 + 0.16 * float(q[1].get("eye", 0.0)))
		G.shade(S, c, 0.075, 0.36 * clampf(1.0 - (c.z - 0.06) * 1.8, 0.0, 1.0))
	var a: float = C.land
	puffs(S, along(0.0), t - a, 0.075, Vector3(0.12, 0, 0.02), 0.5)
	puffs(S, along(way(a + 0.70)), t - a - 0.68, 0.07, Vector3(-0.18, 0, 0.02), 0.5)
	puffs(S, along(way(T_COR - 0.2)), t - T_COR + 0.22, 0.06, Vector3(0.14, 0, 0.01), 0.45)
	puffs(S, along(way(T_RUN)), t - T_RUN - 0.03, 0.06, Vector3(-0.12, 0.06, 0.02), 0.45)
	puffs(S, HOME + Vector3(0.72, -0.14, 0), t - 1.30, 0.10, Vector3(0.10, 0, 0), 0.5)

static func props(S: Array, T: Dictionary, _t: float) -> void:
	# house corner, cut down so everything stays in view
	var hy := (HY0 + HY1) * 0.5
	R.block(S, T, Vector3((HX0 + HX1) * 0.5, hy, 0.06), Vector3((HX1 - HX0) * 0.5 + 0.03, (HY1 - HY0) * 0.5 + 0.03, 0.06), R.STEEL, 0.01)
	R.block(S, T, Vector3((HX0 + HX1) * 0.5, hy, 0.66), Vector3((HX1 - HX0) * 0.5, (HY1 - HY0) * 0.5, 0.60))
	R.block(S, T, Vector3((HX0 + HX1) * 0.5, hy, 1.30), Vector3((HX1 - HX0) * 0.5 + 0.04, (HY1 - HY0) * 0.5 + 0.04, 0.05))
	# crate
	R.block(S, T, Vector3(0.16, -0.06, 0.24), Vector3(0.26, 0.26, 0.24), WOOD, 0.015)
	for x: float in [-0.04, 0.36]:
		R.block(S, T, Vector3(x, 0.21, 0.24), Vector3(0.04, 0.012, 0.24), WOOD, 0.004)
	# bricks
	for q: Array in [[0.98, 0.40, 0.05, 0.2], [1.20, 0.44, 0.05, -0.3], [1.10, 0.58, 0.05, 0.9], [1.08, 0.45, 0.15, 0.6]]:
		var n := S.size()
		R.block(S, T, Vector3.ZERO, Vector3(0.12, 0.06, 0.048), BRICK, 0.008)
		R._move(S, n, S.size(), Transform3D(Basis(Z, q[3]), Vector3(q[0], q[1], q[2])))
const WOOD := [Color8(52, 40, 28), Color8(78, 61, 42), Color8(104, 83, 58), Color8(130, 106, 76), Color8(152, 127, 94), Color8(182, 158, 124)]
const BRICK := [Color8(58, 34, 28), Color8(86, 50, 40), Color8(112, 66, 53), Color8(136, 83, 67), Color8(158, 102, 84), Color8(186, 134, 114)]

static func report() -> void:
	bake()
	print("land ", C.land, " v ", C.v, " cor ", C.cor)

## Point a close camera follows (world metres, as in effects()): chest, then hand and seeker, then the seeker alone; stays on the corner once it is out of sight.
static func focus(t: float) -> Vector3:
	var o := Vector3.ZERO
	var s := 0.0
	for i in range(-6, 7):
		var w := exp(-i * i / 13.0)
		o += look_at_(clampf(t + i * 0.050, 0.0, LEN)) * w
		s += w
	return o / s

static func look_at_(t: float) -> Vector3:
	var c: Vector3 = (seek(minf(t, T_RUN + 0.32))[0] as Dictionary).p
	if t >= 0.7:
		return c
	var p := body(t)
	return (HOME + B.bp(R.frames(p).chest, Vector3(0.05, 0, 0.05))).lerp(c, R.ss(0.15, 0.70, t))
