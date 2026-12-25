extends RefCounted
## APPROVED by the owner 2026-12-22: the reference for every aiming / firing clip. Head in the gun, low glide, snaps between three targets.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 2.1
const CYC := 0.64
const LEN := 3.2
const DUTY := 0.60
const SHOTS := [0.36, 0.44, 0.52, 1.32, 1.40, 1.48, 2.36, 2.44, 2.52]
const TRACER := [0, 2, 3, 5, 6, 8]
const SNAPS := [[0.12, 0.0, -0.46], [1.08, -0.46, 0.40], [2.12, 0.40, 0.0]]   # [start, from, to]
const SNAP_T := 0.15

static func info() -> Dictionary:
	return {"title": "Firing while walking", "len": LEN, "loop": true}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## One foot at cycle phase p (0 = heel strike): [sole point under the ankle, foot pitch (toe up +), on ground].
static func foot(p: float, y: float) -> Array:
	var st := V * CYC * DUTY          # ground covered while planted
	var x0 := st * 0.5 + 0.03
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p      # planted: goes back exactly as fast as the body goes forward
		if u < 0.16:                    # heel strike, rolls flat about the heel
			var a := 0.22 * (1.0 - R.ss(0.0, 0.16, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a, true]
		var b := -0.50 * R.ss(0.62, 1.0, u)   # heel rises, rolls over the ball
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b, true]
	var s := (p - DUTY) / (1.0 - DUTY)
	var a0: Array = foot(DUTY - 0.00001, y)
	var a1: Array = foot(0.0, y)
	var dv := V * CYC * (1.0 - DUTY)   # leave and meet the ground at ground speed: no skid
	var q0: Vector3 = a0[0]
	var q1: Vector3 = a1[0]
	var h00 := 2 * s * s * s - 3 * s * s + 1
	var h10 := s * s * s - 2 * s * s + s
	var h01 := -2 * s * s * s + 3 * s * s
	var h11 := s * s * s - s * s
	var x := h00 * q0.x - h10 * dv + h01 * q1.x - h11 * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + 0.055 * pow(sin(PI * pow(s, 0.85)), 1.5)
	return [Vector3(x, y, z), lerpf(-0.50, 0.22, R.ss(0.05, 0.85, s)), false]

## What the foot stands on at phase p, for the checker.
static func contact(p: float) -> String:
	return "" if p >= DUTY else ("heel" if p / DUTY < 0.16 else ("flat" if p / DUTY < 0.62 else "ball"))

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Where the gun points at time t (yaw, rad): dead still on a target, then a hard swing with a hair of overshoot.
static func aim_yaw(t: float) -> float:
	t = fposmod(t, LEN)
	var y := 0.0
	for q: Array in SNAPS:
		if t >= q[0]:
			var s := (t - float(q[0])) / SNAP_T
			var e := 1.0 - pow(1.0 - minf(s, 1.0), 3.0)
			if s < 1.0:
				e = R.ss(0.0, 1.0, s) * 0.35 + e * 0.65
			e += 0.045 * sin(PI * clampf((s - 0.75) / 0.95, 0.0, 1.0))
			y = lerpf(q[1], q[2], e)
	return y

static func pose(t: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var fl := foot(p, -0.080)
	var fr := foot(fposmod(p + 0.5, 1.0), 0.100)
	var side := sin(TAU * (p - 0.06))              # + while the left foot carries the weight
	var bob := cos(TAU * 2.0 * (p - 0.06))         # lowest just after each heel strike
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	var ay := aim_yaw(t)
	var turn := (aim_yaw(t + 0.02) - aim_yaw(t - 0.02)) / 0.04   # swing rate: hips load just before, chest leans in
	var sway := -0.022 * side
	var pel := Vector3(-0.055 - 0.004 * slow, sway, 0.915 - 0.007 * bob)   # low and level: the knees soak up the step
	var cy := 0.34 + ay + 0.010 * k
	var cp := -0.50 + 0.012 * slow                                  # chest driven forward over the front foot
	# head: chin down on the stock, in line with the gun
	var hy := ay + 0.02
	var hp := -0.20
	var hr := 0.16
	var hoff := Vector3(0.045, 0.060, -0.062).rotated(Vector3(0, 0, 1), ay)
	var d := {"pel": pel, "pyaw": 0.14 + 0.38 * aim_yaw(t - 0.03) - 0.10 * cos(TAU * p), "ppitch": -0.20, "proll": 0.030 * side,
		"cyaw": cy, "cpitch": cp, "croll": -0.010 * side + 0.010 * turn,
		"hyaw": hy, "hpitch": hp, "hroll": hr, "hoff": hoff,
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.02 + 0.12 * ay, "fryaw": 0.12 + 0.12 * ay,
		"lgrip": 0.63, "polel": Vector3(0.15, -0.30, -1.0).rotated(Vector3(0, 0, 1), ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(Vector3(0, 0, 1), ay)}
	# the rifle is hung from the eye: the optic always sits right in front of it
	var up := 0.006 * k + 0.009 * slow
	var gy := ay + 0.004 * slow
	var rd := Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up))
	d["cl"] = contact(p)
	d["cr"] = contact(fposmod(p + 0.5, 1.0))
	return R.sight(d, rd, 0.016 * k)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)), ground)
