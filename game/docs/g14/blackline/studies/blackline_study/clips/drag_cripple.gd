extends RefCounted
## One robot backs away in a crouch, left fist in the harness of a cripple, rifle covering one-handed; the cripple fires from its lap. Loop, 1 m/s backwards.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V := 1.0
const CYC := 0.80
const LEN := 3.2
const DUTY := 0.62
const Z := Vector3(0, 0, 1)
const SHOTS := [1.30, 1.38, 1.46, 2.72, 2.80]        # the one on its feet
const LAP := [0.34, 0.42, 0.50, 2.02, 2.10, 2.18]    # the one on the ground
const AIM := [[0.0, 0.0], [0.86, 0.0], [1.02, 0.30], [1.06, 0.285], [1.86, 0.285], [2.02, -0.10], [2.06, -0.09], [2.90, -0.09], [3.08, 0.0], [3.2, 0.0]]

static func info() -> Dictionary:
	return {"title": "Dragging a cripple", "len": LEN, "loop": true, "cw": 84, "ch": 42, "px": 0.42, "py": 0.66}

static func ground(t: float) -> Vector2:
	return Vector2(-V * t, 0)

static func lp(t: float) -> float:
	return fposmod(t, LEN)

static func bas(yaw: float, pitch: float, roll := 0.0) -> Basis:
	var d := R.fwd(yaw, pitch)
	var u := Z + Vector3(-d.y, d.x, 0) * -roll
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)

static func kick(times: Array, t: float, tau: float) -> float:
	var k := 0.0
	for q: float in times:
		var d := lp(t - q)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Backward step, phase 0 = the ball of the foot touches down behind. [sole point, pitch, contact]
static func foot(p: float, y: float) -> Array:
	const BALL := 0.135
	const HEEL := 0.11
	const X0 := -0.375
	if p < DUTY:
		var u := p / DUTY
		var gx := X0 + V * CYC * p
		if u < 0.24:
			var b := -0.42 * (1.0 - R.ss(0.0, 0.24, u))
			return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b, "ball"]
		var a := 0.30 * R.ss(0.74, 1.0, u)
		return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a, "flat" if u < 0.74 else "heel"]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = foot(DUTY - 0.00001, y)[0]
	var q1: Vector3 = foot(0.0, y)[0]
	var dv := V * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x + (s*s*s - 2*s*s + s) * dv + (3*s*s - 2*s*s*s) * q1.x + (s*s*s - s*s) * dv
	return [Vector3(x, y + 0.03 * sin(PI * s) * signf(y), lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + 0.075 * pow(sin(PI * pow(s, 0.9)), 1.4)), lerpf(0.30, -0.42, R.ss(0.05, 0.85, s)), ""]

## Two heaves per cycle: the load jerks after the step, then drags.
static func tug(t: float) -> float:
	return sin(2.0 * TAU * (t / CYC - 0.16)) + 0.28 * sin(4.0 * TAU * (t / CYC - 0.13))

static func cripple(t: float) -> Dictionary:
	t = lp(t)
	var g := tug(t)
	var g2 := tug(t - 0.06)
	var sw := sin(TAU * (t / CYC - 0.10))           # rocks from side to side with the steps
	var k := kick(LAP, t, 0.045)
	var slow := kick(LAP, t, 0.12)
	var up: float = R.curve([[0.0, 0.55], [0.22, 1.0, "o"], [0.62, 1.0], [1.05, 0.0], [1.66, 0.0], [1.86, 1.0, "o"], [2.34, 1.0], [2.80, 0.12], [3.0, 0.12], [3.2, 0.55]], t)   # drags itself awake to shoot
	var p := R.full({})
	p.pel = Vector3(0.830 - 0.022 * g2, -0.100 + 0.016 * sw, 0.140 + 0.007 * maxf(0.0, g2))
	p.pB = bas(0.05 * sw, 0.86 + 0.03 * g2, 0.06 * sw)
	p.cB = bas(0.05 + 0.05 * sw, 0.52 + 0.035 * g - 0.08 * up + 0.012 * slow, 0.05 * sw)
	p.hB = bas(lerpf(0.42 + 0.10 * sw, 0.05, up), lerpf(-0.42 + 0.09 * g2, -0.03 + 0.02 * g2 + 0.01 * slow, up), lerpf(-0.30 - 0.06 * sw, 0.06, up))
	p.hoff = Vector3(0.035, 0.0, -0.030)
	# legs trail, heels scraping
	var hop := maxf(0.0, sin(TAU * (t / CYC * 2.0 - 0.30)))
	p.flB = bas(-0.55 - 0.07 * sw, 1.10 + 0.05 * g2)
	p.fl = Vector3(1.800 - 0.012 * g2, -0.330 + 0.020 * sw, 0.158 + 0.008 * hop) - (p.flB as Basis).z * B.ANK
	p.kl = Vector3(0.1, -0.55, 1)
	p.frB = bas(0.62 - 0.08 * sw, 0.98 - 0.05 * g2)
	p.fr = Vector3(1.700 - 0.014 * g2, 0.110 + 0.024 * sw, 0.158) - (p.frB as Basis).z * B.ANK
	p.kr = Vector3(0.1, 0.45, 1)
	p.erase("cl")
	p.erase("cr")
	var f := R.frames(p)
	var c: Dictionary = f.chest
	# rifle clamped under the right arm, sagging between bursts
	var pit := lerpf(-0.10, 0.045, up) + 0.012 * k + 0.03 * slow
	var yw := 0.10 - 0.12 * up + 0.03 * sw * (1.0 - up)
	p.rd = R.fwd(yw, pit)
	p.ru = (Z + Vector3(0, 0.12, 0)).normalized()
	var sr: Vector3 = f.shoulder_r
	p.rp = sr + Vector3(0.055, 0.075, lerpf(-0.165, -0.115, up)) - (p.rd as Vector3) * 0.014 * k
	p.poler = Vector3(-0.5, 0.9, -0.6)
	# left arm dead, knuckles dragging
	var sl: Vector3 = f.shoulder_l
	p.lh = {"p": Vector3(sl.x + 0.265 - 0.02 * g2, sl.y - 0.115 + 0.015 * sw, 0.085 + 0.010 * hop), "x": Vector3(0.93, -0.15, -0.22), "z": Vector3(0.22, -0.25, 0.95), "curl": 0.35}
	p.polel = Vector3(-0.6, -0.9, -0.2)
	var fl := 0.55 + 0.35 * sin(t * TAU / LEN * 11.0) * sin(t * TAU / LEN * 4.0)
	if int(t * 25.0) % 13 in [4, 5, 9]:
		fl *= 0.25
	p.lit = lerpf(fl, 1.0, up)
	return p

static func strap(t: float) -> Vector3:      # the grab handle behind its neck
	return B.bp(R.frames(cripple(t)).chest, Vector3(-0.105, 0.000, 0.445))

static func puller(t: float) -> Dictionary:
	t = lp(t)
	var ph := fposmod(t / CYC, 1.0)
	var fl := foot(ph, -0.150)
	var fr := foot(fposmod(ph + 0.5, 1.0), 0.150)
	var side := sin(TAU * (ph + 0.03))             # + while the left foot carries
	var g := tug(t + 0.05)
	var k := kick(SHOTS, t, 0.040)
	var slow := kick(SHOTS, t, 0.11)
	var ay: float = R.curve(AIM, t)
	var early: float = R.curve(AIM, lp(t + 0.04))
	var bob := cos(2.0 * TAU * (ph - 0.10))
	var p := R.full({})
	p.pel = Vector3(-0.070 - 0.014 * g, -0.026 * side, 0.760 - 0.010 * bob)
	p.pyaw = 0.20 + 0.30 * early + 0.07 * cos(TAU * ph)
	p.ppitch = -0.42 + 0.02 * g
	p.proll = -0.06 + 0.035 * side
	p.cyaw = 0.56 + 0.42 * ay + 0.010 * k
	p.cpitch = -0.84 + 0.030 * g + 0.012 * slow
	p.croll = -0.27 - 0.012 * side
	p.hyaw = ay + 0.02
	p.hpitch = -0.16
	p.hroll = 0.15
	p.hoff = Vector3(0.045, 0.060, -0.045).rotated(Z, ay)
	p.fl = fl[0]
	p.fr = fr[0]
	p.flpitch = fl[1]
	p.frpitch = fr[1]
	p.flyaw = -0.16
	p.fryaw = 0.34
	p.cl = fl[2]
	p.cr = fr[2]
	p.kl = Vector3(1, -0.22, 0)
	p.kr = Vector3(1, 0.34, 0)
	p.poler = Vector3(-0.35, 0.75, -1.0)
	var up := 0.010 * k + 0.014 * slow             # one hand on the gun: it climbs a little more
	R.sight(p, Vector3(cos(ay) * cos(up), sin(ay) * cos(up), sin(up)), 0.018 * k)
	var h := strap(t)
	p.lh = {"p": h + Vector3(-0.060, -0.005, 0.085), "x": Vector3(0.50, 0.05, -0.86), "z": Vector3(0.80, -0.30, 0.45), "curl": 1.0}
	p.polel = Vector3(-0.45, -1.0, 0.1)
	return p

static func squad(t: float) -> Array:
	return [puller(t), cripple(t)]

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, [0, 2, 4], func(t0): return R.rifle_muzzle(puller(t0)), ground)
	R.shots(S, T, t, LEN, LAP, [0, 2, 3, 5], func(t0): return R.rifle_muzzle(cripple(t0)), ground)
	var pt := R.M.part(S, 8)
	var c := cripple(t)
	for n in 14:      # dust off the heels and the hips; it stays behind on the ground
		var age := lp(t - n * LEN / 14.0)
		if age < 0.75:
			var g := age / 0.75
			for q: Array in [[Vector3(1.86, -0.34, 0.03), 0.045], [Vector3(1.78, 0.12, 0.03), 0.045], [Vector3(1.00, -0.13, 0.03), 0.07]]:
				R.puff(pt, (q[0] as Vector3) + Vector3(V * age, 0.03 * sin(n * 2.4), 0.10 * g), float(q[1]) + 0.09 * sqrt(g), Color(0.62, 0.60, 0.52, 0.15 * (1.0 - g)))
	var f := R.frames(c)
	for q: Array in [[0.10, 3], [0.92, 4], [1.62, 5], [2.55, 6]]:
		R.sparks(S, T, B.bp(f.thigh_l, Vector3(0.03, -0.05, 0.02)), lp(t - float(q[0])), 7, 1.5, Vector3(0.3, -0.5, 0.8), 0.30, q[1])
	for j in 12:      # smoke from its belly, left behind as they go
		var age := lp(t - j * LEN / 12.0)
		if age < 1.5:
			var g := age / 1.5
			R.puff(pt, B.bp(f.chest, Vector3(0.10, -0.05, 0.10)) + Vector3(0.55 * age, 0.04 * sin(j * 2.0), 0.50 * age), 0.025 + 0.075 * age, Color(0.30, 0.30, 0.32, 0.22 * minf(1.0, age * 6.0) * (1.0 - g)))
