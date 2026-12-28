extends RefCounted
## Both legs dead, left shin gone: hauls itself forward on its elbows, props the rifle on its magazines, fires one-handed, crawls on. Loop.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.0
const Z := Vector3(0, 0, 1)
const HAUL := [0.84, 1.30, 1.76, 2.22]      # start of each pull
const HT := 0.44
const STEP := 0.15                          # metres per pull
const SHOTS := [0.16, 0.24, 0.32, 0.58, 0.66]
const TRACER := [0, 2, 4]
const EL0 := Vector3(0.120, -0.285, 0.058)  # elbows on the ground at t = 0, body space
const ER0 := Vector3(0.160, 0.285, 0.058)
const GUN0 := Vector3(0.200, 0.085, 0.250)  # rifle butt at t = 0: the gun stands on its two magazines
const EYE := Vector3(0.262, 0, 0.097)

static func info() -> Dictionary:
	return {"title": "Crippled crawl", "len": LEN, "loop": true, "cw": 72, "ch": 36, "px": 0.60, "py": 0.62}

static func lp(t: float) -> float:
	return fposmod(t, LEN)

## How much of pull i is done at time t (0..1): a hard heave that friction stops.
static func haul(i: int, t: float) -> float:
	var s := clampf((t - float(HAUL[i])) / HT, 0.0, 1.0)
	return R.ss(0.0, 1.0, pow(s, 0.85))

static func swing(i: int, t: float) -> float:
	return clampf((t - float(HAUL[i]) + 0.05) / 0.36, 0.0, 1.0)

static func trav(t: float) -> float:
	var n := floorf(t / LEN)
	var u := t - n * LEN
	var s := 0.0
	for i in 4:
		s += STEP * haul(i, u)
	return s + n * STEP * 4.0

static func ground(t: float) -> Vector2:
	return Vector2(trav(t), 0)

## Something that rests on the ground and is carried forward in pulls a and b. Returns [offset from its t = 0 place, body space; airborne 0..1]
static func carried(t: float, a: int, b: int, lift: float, out: float) -> Array:
	var u := lp(t)
	var o := Vector3(-trav(u), 0, 0)
	var air := 0.0
	for i in [a, b]:
		var s := swing(i, u)
		o.x += STEP * 2.0 * R.ss(0.0, 1.0, s)
		var h := sin(PI * s)
		o += Vector3(0, out * h, lift * pow(h, 1.3))
		air = maxf(air, h)
	return [o, air]

## Prone basis: the body axis raised by a from the ground, turned by yaw, rolled about itself.
static func pr(a: float, yaw: float, roll: float) -> Basis:
	var up := Vector3(cos(a), 0, sin(a))
	return Basis(Z, yaw) * Basis(up, roll) * Basis(Vector3(sin(a), 0, -cos(a)), Vector3(0, 1, 0), up)

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := lp(t - q)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.5 + d / 0.02)
	return k

static func aimw(t: float) -> float:
	t = lp(t)
	return maxf(1.0 - R.ss(0.76, 0.98, t), R.ss(2.66, 2.94, t))

static func pose(t: float) -> Dictionary:
	t = lp(t)
	var L := carried(t, 0, 2, 0.085, -0.130)
	var G := carried(t, 1, 3, 0.080, 0.075)
	var el: Vector3 = EL0 + (L[0] as Vector3)
	var er: Vector3 = ER0 + (G[0] as Vector3)
	var w := aimw(t)
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	# which side is hauling: + left arm pulls (body yaws round it)
	var side := 0.0
	for i in 4:
		side += (-1.0 if i % 2 == 0 else 1.0) * sin(PI * clampf((t - float(HAUL[i]) + 0.04) / (HT + 0.10), 0.0, 1.0))
	var lag := 0.0
	for i in 4:
		lag += (-1.0 if i % 2 == 0 else 1.0) * sin(PI * clampf((t - float(HAUL[i]) - 0.07) / (HT + 0.12), 0.0, 1.0))
	var strain := absf(side)
	var br := sin(TAU * t / LEN * 3.0) * 0.003 * w
	var p := R.full({})
	p.pel = Vector3(-0.350 - 0.030 * strain - 0.004 * slow, 0.026 * lag, 0.132 + 0.010 * absf(lag))
	p.pB = pr(0.10, 0.17 * lag, -0.16 * lag)
	# the chest hangs between the two elbows: raise and roll are solved so both upper arms are exactly as long as they are
	var yaw := -0.17 * side + 0.10 * w
	var a := 0.45
	var ro := 0.0
	for n in 9:
		var e0 := miss(p, a, yaw, ro, el, er)
		if e0.length() < 0.00005:
			break
		var da := (miss(p, a + 0.002, yaw, ro, el, er) - e0) / 0.002
		var dr := (miss(p, a, yaw, ro + 0.002, el, er) - e0) / 0.002
		var det := da.x * dr.y - da.y * dr.x
		if absf(det) < 0.00001:
			break
		a -= clampf((e0.x * dr.y - e0.y * dr.x) / det, -0.3, 0.3)
		ro -= clampf((da.x * e0.y - da.y * e0.x) / det, -0.3, 0.3)
	p.cB = pr(a, yaw, ro)
	# rifle: rests on its magazines, swung forward with the right forearm
	var air: float = G[1]
	var rd := R.fwd(-0.05 * air, 0.05 * air + 0.007 * slow + 0.004 * k)
	p.rd = rd
	p.ru = (Z + Vector3(0, 0.20 * air, 0)).normalized()
	p.rp = GUN0 + (G[0] as Vector3) - rd * 0.013 * k
	# head: hunting forward, then down onto the sight
	var nod := 0.10 * strain
	var hyaw := lerpf(0.10 * sin(TAU * (t - 0.9) / 1.9) - 0.06 * side, 0.01, w)
	p.hB = Basis(Z, hyaw) * Basis(Vector3(0, 1, 0), -lerpf(0.10 - nod, -0.02 - 0.010 * slow, w)) * Basis(Vector3(1, 0, 0), lerpf(0.05 * side, 0.13, w))
	p.hoff = Vector3(0.02, 0, lerpf(-0.015, -0.045, w))
	var want: Vector3 = p.rp + p.rd * EYE.x + Z * (EYE.z + br)
	p.hoff += (want - R.eye(p)) * w
	# arms: elbow exactly where it is planted
	var f := R.frames(p)
	var sl: Vector3 = f.shoulder_l
	var sr: Vector3 = f.shoulder_r
	var ld := Vector3(0.93, 0.36, -0.02 + 0.25 * float(L[1])).normalized()
	p.lh = {"p": el + ld * B.FA, "x": Vector3(0.96, 0.25, -0.05 - 0.2 * float(L[1])), "z": Vector3(0.05, 0, 1), "curl": 0.25 + 0.35 * strain}
	p.rh = "rifle"
	p.polel = el - sl
	p.poler = er - sr
	# legs: dead weight, a beat behind the hips
	var hr: Vector3 = f.hip_r
	var ank := Vector3(-1.290, 0.265 - 0.035 * lag, 0.078)
	ank.x += 0.020 * strain
	p.frB = ob(Vector3(-0.55, 0.80, -0.10), Vector3(0.45, 0.30, -0.35))
	p.fr = ank - (p.frB as Basis).z * B.ANK
	p.kr = Vector3(0.1, 1.0, 0.10)
	var hl: Vector3 = f.hip_l
	p.flB = Basis(Vector3(1, 0, 0), PI)
	p.fl = hl + Vector3(-0.99, -0.10 - 0.05 * lag, -0.02 + 0.03 * absf(lag)).normalized() * 1.015 - (p.flB as Basis).z * B.ANK
	p.kl = Vector3(0, -1, 0.25)
	p.hide = ["shinl"]
	p.erase("cl")
	p.erase("cr")
	p.pins = {}
	if float(L[1]) <= 0.0001:
		p.pins["elbow l"] = B.ik(sl, p.lh.p, B.UA, B.FA, p.polel)[0]
		p.pins["hand l"] = p.lh.p
	if air <= 0.0001 and k < 0.0005:
		p.pins["hand r"] = R.grip(p, "rifle", "r").p
	p.lit = 0.95 - 0.35 * maxf(0.0, sin(t * 47.0) * sin(t * 13.0 + 1.0)) * R.ss(0.9, 1.0, t) * (1.0 - R.ss(2.5, 2.6, t))
	return p

static func ob(x: Vector3, z: Vector3) -> Basis:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	return Basis(x, z.cross(x), z)

static func miss(p: Dictionary, a: float, yaw: float, ro: float, el: Vector3, er: Vector3) -> Vector2:
	var pb: Basis = p.pB
	var c := (p.pel as Vector3) + pb.z * 0.265
	var b := pr(a, yaw, ro)
	return Vector2((c + b * Vector3(-0.005, -0.222, 0.300)).distance_to(el) - B.UA, (c + b * Vector3(-0.005, 0.222, 0.300)).distance_to(er) - B.UA)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)), ground)
	var st: Vector3 = R.frames(pose(t)).knee_l
	for q: Array in [[0.44, 2], [0.95, 3], [1.02, 4], [1.90, 5], [2.40, 6]]:
		var d := lp(t - float(q[0]))
		R.sparks(S, T, st + Vector3(-0.05, 0, 0.0), d, 7, 1.5, Vector3(-0.9, -0.2, 0.7), 0.28, q[1])
	for i in 4:      # grit pushed up by the drag
		var d := lp(t - float(HAUL[i]) - 0.10)
		if d < 0.6:
			var pt := R.M.part(S, 8)
			var g := d / 0.6
			var c := Vector3(-0.45 - (trav(lp(t)) - trav(float(HAUL[i]) + 0.10)) , 0.10 * (1 if i % 2 == 0 else -1), 0.03)
			for j in 5:
				R.puff(pt, c + Vector3(-0.16 * j * (0.4 + 0.6 * g), 0.05 * sin(j * 2.4), 0.02 + 0.10 * g), 0.05 + 0.08 * sqrt(g), Color(0.62, 0.60, 0.52, 0.16 * (1.0 - g)))
	R.smoke(S, st + Vector3(0.05, 0, 0.05), t, 0.03, 4.0, Color(0.30, 0.30, 0.32, 0.18), 0.35, -3.0)
