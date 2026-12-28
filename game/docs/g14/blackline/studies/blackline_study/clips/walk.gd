extends RefCounted
## Patrol walk, 1.5 m/s. Four strides per loop so the head can scan. Phase 0 = LEFT heel strike. Join point: any multiple of CYC.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 1.5
const CYC := 1.04
const LEN := 4.16
const DUTY := 0.61
const TOE := -0.62      # heel lift at push-off
const HEELA := 0.27     # toe lift at heel strike
const SCAN := [[0.30, -0.10, 0.34], [1.55, 0.34, 0.16], [2.05, 0.16, -0.46], [3.35, -0.46, -0.10]]   # head snaps: start, from, to
const SCAN_T := 0.20

static func info() -> Dictionary:
	return {"title": "Patrol walk", "len": LEN, "loop": true}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## One foot at cycle phase p (0 = heel strike): [sole point, pitch].
static func foot(p: float, y: float) -> Array:
	var st := V * CYC * DUTY
	var x0 := st * 0.5 - 0.005
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p
		if u < 0.17:
			var a := HEELA * (1.0 - R.ss(0.0, 0.17, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a]
		var b := TOE * pow(clampf((u - 0.52) / 0.48, 0.0, 1.0), 1.9)
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = foot(DUTY - 0.00001, y)[0]
	var q1: Vector3 = foot(0.0, y)[0]
	var dv := V * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x - (s*s*s - 2*s*s + s) * dv + (-2*s*s*s + 3*s*s) * q1.x - (s*s*s - s*s) * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + 0.050 * pow(sin(PI * pow(s, 0.72)), 1.4)
	var a := lerpf(TOE, HEELA, R.ss(0.10, 0.86, s)) - 0.16 * sin(PI * clampf(s / 0.30, 0.0, 1.0))
	return [Vector3(x, y - signf(y) * 0.018 * sin(PI * s), z), a]

static func contact(p: float) -> String:
	return "" if p >= DUTY else ("heel" if p / DUTY < 0.17 else ("flat" if p / DUTY < 0.52 else "ball"))

static func scan(t: float) -> float:
	t = fposmod(t, LEN)
	var y := -0.10
	for q: Array in SCAN:
		if t >= q[0]:
			var s := minf((t - float(q[0])) / SCAN_T, 1.0)
			y = lerpf(q[1], q[2], 1.0 - pow(1.0 - R.ss(0.0, 1.0, s), 1.6))
	return y

## Rifle and elbows of a rest pose, carried along by the moving chest.
static func carry(p: Dictionary, rest: Dictionary, shift := Vector3.ZERO, tip := 0.0) -> void:
	var a: Dictionary = R.frames(rest).chest
	var b: Dictionary = R.frames(p).chest
	var X: Vector3 = B.bd(a, Vector3(1, 0, 0))
	var Y: Vector3 = B.bd(a, Vector3(0, 1, 0))
	var Z: Vector3 = B.bd(a, Vector3(0, 0, 1))
	var o: Vector3 = B.bp(a, Vector3.ZERO)
	var loc := func(v: Vector3) -> Vector3: return Vector3(v.dot(X), v.dot(Y), v.dot(Z))
	p.rp = B.bp(b, loc.call((rest.rp as Vector3) - o) + shift)
	for k in ["rd", "ru", "polel", "poler"]:
		p[k] = B.bd(b, loc.call(rest[k]))
	p.rd = ((p.rd as Vector3).normalized() + Vector3(0, 0, tip)).normalized()
	p.lgrip = rest.lgrip

static func pose(t: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var pr := fposmod(p + 0.5, 1.0)
	var fl := foot(p, -0.095)
	var fr := foot(pr, 0.095)
	var side := sin(TAU * (p - 0.06))                 # + while the left leg carries
	var up := cos(2.0 * TAU * (p - 0.30))             # highest over the planted leg, lowest just after heel strike
	var look := scan(t)
	var follow := scan(t - 0.16) + 0.10               # the chest joins the look late and only a little
	var d := {"pel": Vector3(0.006 * sin(2.0 * TAU * (p - 0.05)), -0.026 * side, 1.052 + 0.014 * up),
		"pyaw": 0.11 * cos(TAU * (p - 0.02)), "ppitch": -0.07, "proll": 0.045 * sin(TAU * (p - 0.02)),
		"cyaw": 0.12 - 0.085 * cos(TAU * (p - 0.07)) + 0.14 * follow, "cpitch": -0.18 + 0.014 * cos(2.0 * TAU * (p - 0.14)), "croll": -0.022 * sin(TAU * (p - 0.10)),
		"hyaw": look, "hpitch": -0.13 - 0.03 * absf(look), "hroll": 0.05 * look, "hoff": Vector3(0.034, 0.010 * side, -0.016 - 0.006 * up),
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.06, "fryaw": 0.10, "cl": contact(p), "cr": contact(pr)}
	carry(d, R.ready(), Vector3(0.0, 0.0, 0.007 * cos(2.0 * TAU * (p - 0.38))), 0.022 * cos(2.0 * TAU * (p - 0.42)))
	return R.full(d)
