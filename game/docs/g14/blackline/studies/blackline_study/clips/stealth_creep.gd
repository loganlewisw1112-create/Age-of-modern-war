extends RefCounted
## Silent advance, 0.7 m/s, very low, gun up. Feet come down ball and outside edge first, then roll flat. Two strides, then a freeze to listen. Loop.
## Phase 0 = left foot touches down. ground() stops during the freeze: drive the unit from it.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 0.70
const CYC := 1.70
const DUTY := 0.70
const HOLD := 0.80      # dead still
const RAMP := 0.40      # braking / starting time
const T1 := 1.70        # starts to brake
const LEN := 4.6        # 2 * CYC + HOLD + RAMP
const DOWN := -0.24     # toe-down angle when the ball touches
const EDGE := 0.24      # rolled onto the outside edge
const TOE := -0.48
const LOOK := [[2.24, 0.0, 0.34], [2.78, 0.34, 0.0]]     # the gun checks one side during the freeze

static func info() -> Dictionary:
	return {"title": "Stealth creep", "len": LEN, "loop": true}

## Walk-cycle phase: runs evenly, brakes to a stop, starts again.
static func phase(t: float) -> float:
	var n := floorf(t / LEN)
	t -= n * LEN
	var g := minf(t, T1)
	var x := clampf((t - T1) / RAMP, 0.0, 1.0)
	g += RAMP * (x - x*x*x + 0.5 * x*x*x*x)
	var t2 := T1 + RAMP + HOLD
	x = clampf((t - t2) / RAMP, 0.0, 1.0)
	g += RAMP * (x*x*x - 0.5 * x*x*x*x)
	g += maxf(0.0, t - t2 - RAMP)
	return 2.0 * n + g / CYC

static func ground(t: float) -> Vector2:
	return Vector2(V * CYC * phase(t), 0)

## [sole point, pitch, roll onto the outside edge]
static func foot(p: float, y: float) -> Array:
	const BALL := 0.135
	var x0 := V * CYC * DUTY * 0.5 + 0.02
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p
		var a := DOWN * (1.0 - R.ss(0.02, 0.24, u)) + TOE * R.ss(0.66, 1.0, u)
		var e := EDGE * (1.0 - R.ss(0.03, 0.20, u))
		return [Vector3(gx + BALL - cos(a) * BALL, y, -sin(a) * BALL + 0.045 * sin(e)), a, e]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = foot(DUTY - 0.00001, y)[0]
	var q1: Vector3 = foot(0.0, y)[0]
	var dv := V * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x - (s*s*s - 2*s*s + s) * dv + (-2*s*s*s + 3*s*s) * q1.x - (s*s*s - s*s) * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + 0.105 * pow(sin(PI * s), 1.5)      # lifts clear, comes down slowly
	var a := lerpf(TOE, DOWN, R.ss(0.45, 1.0, s)) + 0.34 * sin(PI * R.ss(0.05, 1.0, s))
	return [Vector3(x, y - signf(y) * 0.030 * sin(PI * s), z), a, EDGE * R.ss(0.35, 0.95, s)]

static func contact(p: float) -> String:
	return "" if p >= DUTY else ("flat" if p / DUTY > 0.24 and p / DUTY < 0.66 else "ball")

static func look(t: float) -> float:
	t = fposmod(t, LEN)
	var y := 0.0
	for q: Array in LOOK:
		if t >= float(q[0]):
			var s := (t - float(q[0])) / 0.20
			y = lerpf(q[1], q[2], R.ss(0.0, 1.0, s) + 0.03 * sin(PI * clampf((s - 0.8) / 1.0, 0.0, 1.0)))
	return y

static func sole(f: Array, yaw: float, s: float) -> Basis:
	var x: Vector3 = R.fwd(yaw, f[1])
	var y := Vector3(-sin(yaw), cos(yaw), 0)
	return Basis(x, y, x.cross(y)).rotated(x, float(f[2]) * s)

static func pose(t: float) -> Dictionary:
	var p := fposmod(phase(t), 1.0)
	var pr := fposmod(p + 0.5, 1.0)
	var fl := foot(p, -0.085)
	var fr := foot(pr, 0.095)
	var side := sin(TAU * (p - 0.10))
	var ay := look(t)
	var lead := look(t + 0.04)
	var z := Vector3(0, 0, 1)
	var life := sin(TAU * t / LEN * 3.0)
	var d := {"pel": Vector3(-0.070 + 0.008 * cos(2.0 * TAU * (p - 0.2)), -0.034 * side, 0.785 + 0.0015 * life),
		"pyaw": 0.16 + 0.10 * cos(TAU * (p - 0.02)) + 0.35 * lead, "ppitch": -0.30, "proll": 0.035 * side,
		"cyaw": 0.36 + ay, "cpitch": -0.60 + 0.004 * life, "croll": -0.015 * side,
		"hyaw": ay + 0.02, "hpitch": -0.20, "hroll": 0.17, "hoff": Vector3(0.045, 0.060, -0.062).rotated(z, ay),
		"fl": fl[0], "fr": fr[0], "flB": sole(fl, -0.05, 1.0), "frB": sole(fr, 0.20, -1.0), "cl": contact(p), "cr": contact(pr),
		"lgrip": 0.63, "polel": Vector3(0.15, -0.30, -1.0).rotated(z, ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(z, ay)}
	return R.sight(d, Vector3(cos(ay), sin(ay), 0.002 * life))
