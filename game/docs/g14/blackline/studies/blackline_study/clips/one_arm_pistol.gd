extends RefCounted
## Left arm torn off at the elbow, bare strut and live cables; it walks on, bladed to the target, one arm out, unhurried pistol shots. Loop, four strides (join: any multiple of CYC, 0 = left heel strike).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const V := 1.0
const CYC := 0.90
const LEN := 3.6
const DUTY := 0.62
const X0 := 0.0
const HEELA := 0.22
const TOE := -0.52
const LIFT := 0.050
const SHOTS := [0.42, 0.60, 1.38, 1.56, 2.52, 2.70, 2.88]
const SNAPS := [[0.92, 0.06, -0.24], [1.98, -0.24, 0.30], [3.20, 0.30, 0.06]]
const SNAP_T := 0.17
const SPIT := [0.10, 0.46, 0.98, 1.42, 1.80, 2.22, 2.60, 3.10, 3.34]      # the stump arcs

static func info() -> Dictionary:
	return {"title": "One arm, pistol", "len": LEN, "loop": true, "cw": 56, "ch": 36, "px": 0.44, "py": 0.76}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

static func near(t: float, a: float) -> float:      # 1 at time a, gone within 0.12 s
	var d := fposmod(t - a, LEN)
	return exp(-d / 0.05) * minf(1.0, d / 0.03) if d < 0.35 else 0.0

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var p := fposmod(t / CYC, 1.0)
	var pr := fposmod(p + 0.5, 1.0)
	var fl := foot(p, -0.090)
	var fr := foot(pr, 0.095)
	var side := sin(TAU * (p - 0.06))
	var bob := cos(TAU * 2.0 * (p - 0.08))
	var limp := pow(maxf(0.0, cos(TAU * (p - 0.56))), 2.0)      # it falls a little onto the right leg: the balance on the left is gone
	var k := kick(t, 0.045)
	var slow := kick(t, 0.12)
	var ay := aim_yaw(t)
	var hips := aim_yaw(t - 0.05)
	var turn := (aim_yaw(t + 0.02) - aim_yaw(t - 0.02)) / 0.04
	var arc := 0.0
	for q: float in SPIT:
		arc += near(t, q)
	var d := R.full({"pel": Vector3(-0.015 - 0.005 * slow, -0.022 * side + 0.012 * limp, 0.985 - 0.010 * bob - 0.016 * limp),
		"pyaw": -0.12 + 0.30 * hips - 0.09 * cos(TAU * p), "ppitch": -0.09, "proll": 0.040 * side - 0.03 * limp,
		"cyaw": -0.50 + 0.85 * aim_yaw(t - 0.025) + 0.05 * cos(TAU * (p - 0.05)) + 0.018 * k, "cpitch": -0.20 + 0.020 * slow - 0.02 * limp, "croll": -0.055 - 0.030 * limp - 0.012 * side + 0.010 * turn,
		"hyaw": ay - 0.02, "hpitch": -0.11 + 0.010 * slow, "hroll": -0.05 + 0.05 * arc, "hoff": Vector3(0.040, 0.010, -0.030).rotated(Vector3(0, 0, 1), ay),
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.04 + 0.08 * ay, "fryaw": 0.16 + 0.08 * ay, "cl": contact(p), "cr": contact(pr)})
	# the pistol hangs in front of the eye, one straight arm; the step only just reaches it
	var flip := 0.20 * k + 0.025 * slow
	var up := Vector3(0, 0, 1)
	var f0 := R.fwd(ay, 0.0)
	var e := R.eye(d)
	d.pistol = R.item(e + f0 * (0.560 - 0.036 * k - 0.008 * slow) + up * (-0.052 + 0.014 * k - 0.004 * bob * 0.5), f0 * cos(flip) + up * sin(flip), (up * cos(flip) - f0 * sin(flip) - Vector3(-f0.y, f0.x, 0) * 0.10))
	d.rh = "pistol"
	d.poler = Vector3(-0.10, 0.75, -0.75).rotated(up, ay)
	for n in 4:
		var v: Vector3 = (R.frames(d).shoulder_r as Vector3) - (R.grip(d, "pistol", "r").p as Vector3)
		if v.length() > 0.600:
			d.pistol.p += v.normalized() * (v.length() - 0.600)
	# rifle across the back
	var c: Dictionary = R.frames(d).chest
	d.rp = B.bp(c, Vector3(-0.176, -0.215, 0.440))      # butt over the bad shoulder, so the stump stays clear of it
	d.rd = B.bd(c, Vector3(0.05, 0.52, -0.85))
	d.ru = B.bd(c, Vector3(0.0, -0.85, -0.52))
	# what is left of the left arm swings, and still tries to come up to the gun when it fires
	var want := 0.0
	for q: Array in [[0.30, 0.78], [1.26, 1.74], [2.38, 3.04]]:
		want = maxf(want, R.ss(float(q[0]) - 0.14, q[0], t) * (1.0 - R.ss(q[1], float(q[1]) + 0.30, t)))
	var sw := 0.26 * cos(TAU * (p - 0.12))
	var ud: Vector3 = Vector3(0.02 - sw, -0.34, -1.0).normalized().slerp(Vector3(0.80, -0.10, -0.62).normalized(), 0.62 * want)
	ud = (ud + Vector3(0.05, -0.04, 0.05) * arc).normalized()
	d.lh = {"p": (R.frames(d).shoulder_l as Vector3) + ud * 0.603, "x": ud, "z": Vector3(0, -1, 0), "curl": 0.5}
	d.polel = Vector3(-1.0, -0.2, 0.0)
	d.hide = ["arml"]
	d.lit = 1.0 - 0.55 * minf(1.0, arc) * (1.0 if int(t * 40.0) % 2 == 0 else 0.4)
	return d

## [elbow, unit vector shoulder to elbow]
static func bone(p: Dictionary) -> Array:
	var s: Vector3 = R.frames(p).shoulder_l
	var e: Vector3 = B.ik(s, p.lh.p, B.UA, B.FA, p.polel)[0]
	return [e, (e - s).normalized()]

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	var p := pose(t)
	R.shots(S, T, t, LEN, SHOTS, [1, 3, 6], func(t0): return R.pistol_muzzle(pose(t0)), ground)
	# the upper arm, cut: every face past the tear is left out, the bare strut stays
	var f := R.frames(p, T)
	var b := bone(p)
	var el: Vector3 = b[0]
	var ax: Vector3 = b[1]
	var tmp: Array = []
	B.lit = float(p.lit)
	B.arm(tmp, T, f.chest, p.lh.p, p.polel, -1.0, true)
	for pt: Dictionary in tmp:
		pt.f = pt.f.filter(func(q): return ((q.c as Vector3) - el).dot(ax) < -0.075)
		pt.dec = pt.dec.filter(func(q): return ((q.a if q.has("a") else q.w[0]) as Vector3 - el).dot(ax) < -0.085)
		S.append(pt)
	B.lit = 1.0
	# torn cables, a beat behind the arm
	var lag: Vector3 = (el - (bone(pose(t - 0.06))[0] as Vector3))
	var pt := R.M.part(S, 5)
	var u := ax.cross(Vector3(1, 0, 0)).normalized()
	var w := ax.cross(u)
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		var o := (u * cos(a) + w * sin(a)) * 0.030
		var c0 := el - ax * 0.095 + o
		var L := 0.100 + 0.045 * ((i * 7) % 5) / 4.0
		var c1 := c0 + ax * L * 0.7 + o * 0.5
		var c2 := c1 + ax * L * 0.3 + o * 0.6 + Vector3(0, 0, -0.055 - 0.010 * i) - lag * (0.8 + 0.2 * i)
		B.cable(pt, T, [c0, c1, c2], 0.0065 if i % 2 == 0 else 0.0050, [B.CB, R.flat(Color8(150, 40, 30)), B.ST][i % 3])
	var tip := el - ax * 0.02
	for i in SPIT.size():
		var d := fposmod(t - float(SPIT[i]), LEN)
		if d < 0.36:
			var q: Vector3 = (bone(pose(SPIT[i]))[0] as Vector3) + R.gshift(ground, SPIT[i], d)
			R.sparks(S, T, q, d, 7 + 4 * (i % 3), 1.9, ax * 0.8 + Vector3(-0.2, -0.5, 0.2), 0.36, i + 2)
		if d < 0.09:
			var h := R.M.part(S, 8)
			R.puff(h, tip, 0.060, Color(0.70, 0.84, 1.0, 0.32))
			R.puff(h, tip, 0.022, Color(0.95, 0.98, 1.0, 0.92))
	for i in 6:      # oil
		var t0 := LEN * i / 6.0 + 0.07
		var d := fposmod(t - t0, LEN)
		var q: Vector3 = (bone(pose(t0))[0] as Vector3) + R.gshift(ground, t0, d) - Vector3(0, 0, 4.905 * d * d)
		if q.z > 0.02:
			R.puff(R.M.part(S, 8), q, 0.009, Color(0.04, 0.04, 0.05, 0.9))
	for j in 12:      # thin smoke left behind the shoulder
		var t0 := j * LEN / 12.0
		var age := fposmod(t - t0, LEN)
		if age < 1.1:
			var q: Vector3 = (bone(pose(t0))[0] as Vector3) + R.gshift(ground, t0, age) * 0.75 + Vector3(0, 0, 0.42 * age)
			R.puff(R.M.part(S, 8), q, 0.020 + 0.070 * age, Color(0.28, 0.28, 0.30, 0.22 * minf(1.0, age * 8.0) * (1.0 - age / 1.1)))

# ---------------------------------------------------------------- gait (from advance_fire, with its own speed)
## One foot at cycle phase p (0 = heel strike): [sole point under the ankle, foot pitch, ].
static func foot(p: float, y: float) -> Array:
	var st := V * CYC * DUTY
	var x0 := st * 0.5 + X0
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p
		if u < 0.16:
			var a := HEELA * (1.0 - R.ss(0.0, 0.16, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a]
		var b := TOE * pow(clampf((u - 0.56) / 0.44, 0.0, 1.0), 1.7)
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = foot(DUTY - 0.00001, y)[0]
	var q1: Vector3 = foot(0.0, y)[0]
	var dv := V * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x - (s*s*s - 2*s*s + s) * dv + (-2*s*s*s + 3*s*s) * q1.x - (s*s*s - s*s) * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + LIFT * pow(sin(PI * pow(s, 0.78)), 1.4)
	return [Vector3(x, y, z), lerpf(TOE, HEELA, R.ss(0.08, 0.86, s)) - 0.10 * sin(PI * clampf(s / 0.30, 0.0, 1.0))]

static func contact(p: float) -> String:
	return "" if p >= DUTY else ("heel" if p / DUTY < 0.16 else ("flat" if p / DUTY < 0.56 else "ball"))

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Where the gun points: dead still on a target, then a hard swing with a hair of overshoot.
static func aim_yaw(t: float) -> float:
	t = fposmod(t, LEN)
	var y: float = SNAPS[-1][2]
	for q: Array in SNAPS:
		if t >= q[0]:
			var s := (t - float(q[0])) / SNAP_T
			var e := 1.0 - pow(1.0 - minf(s, 1.0), 3.0)
			if s < 1.0:
				e = R.ss(0.0, 1.0, s) * 0.35 + e * 0.65
			e += 0.045 * sin(PI * clampf((s - 0.75) / 0.95, 0.0, 1.0))
			y = lerpf(q[1], q[2], e)
	return y
