extends RefCounted
## Checks behind the left shoulder, then behind the right one; the right foot turns on its ball and is set down again with one small step. Loops at R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 4.00
const HEAD := [[0.12, 0.42, -1.55], [0.86, 0.09, -1.34], [1.10, 0.10, -1.72], [1.42, 0.56, 1.42], [2.24, 0.09, 1.20], [2.50, 0.10, 1.62], [2.86, 0.46, 0.06], [3.52, 0.10, -0.10]]
const PIT := [[0.12, 0.42, -0.04], [0.86, 0.09, -0.12], [1.10, 0.10, -0.02], [1.42, 0.28, -0.16], [1.70, 0.28, -0.05], [2.24, 0.09, -0.13], [2.50, 0.10, -0.02], [2.86, 0.46, -0.13], [3.52, 0.10, -0.10]]
const STEP := [1.56, 1.88]
const BALL := 0.135

static func info() -> Dictionary:
	return {"title": "Look around", "len": LEN, "loop": true}

static func turning(t: float) -> float:     # -1 left .. +1 right
	return R.curve([[0.24, 0.0], [0.78, -1.03], [0.92, -1.0], [1.54, -1.0], [2.16, 1.03], [2.30, 1.0], [2.96, 1.0], [3.50, -0.03], [3.68, 0.0]], t)

## Foot turned by dy and rolled up by r on a fixed ball.
static func onball(sole: Vector3, yaw0: float, dy: float, r: float) -> Array:
	var bp := sole + R.fwd(yaw0, 0.0) * BALL
	return [bp - R.fwd(yaw0 + dy, -r) * BALL, yaw0 + dy, -r]

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var w := TAU * t / LEN
	var p := R.ready()
	var ch := turning(t - 0.03)
	var hp := lerpf(turning(t + 0.02), turning(t - 0.08), R.ss(0.9, 1.3, t))
	var load := bump(t, 1.34, 0.18, 0.20)                    # sinks onto the left leg before the step
	var land := bump(t, STEP[1] - 0.03, 0.06, 0.20)
	var breath := sin(2.0 * w)
	p["pyaw"] = hp * (0.42 if hp < 0.0 else 0.32)
	p["cyaw"] = float(p.cyaw) + ch * 0.80
	p["cpitch"] = float(p.cpitch) - 0.05 * absf(ch) + 0.006 * breath - 0.03 * land
	p["croll"] = 0.03 * ch
	p["proll"] = 0.02 * hp
	var left: float = R.curve([[0.20, 0.0], [0.70, 1.0], [1.72, 1.15], [2.10, -0.9], [2.9, -0.9], [3.5, 0.0]], t)     # weight: + on the left leg
	var shift := Vector3(0.010 * absf(ch) * (1.0 if ch < 0.0 else -0.6), -0.034 * left, -0.014 * absf(ch) - 0.012 * load - 0.010 * land + 0.002 * breath)
	p["pel"] = (p.pel as Vector3) + shift
	carry(p, ch * 0.80, shift)
	p["rd"] = (p.rd as Vector3) + Vector3(0, 0, 0.05 * land - 0.05 * absf(ch))
	p["hyaw"] = snap(-0.10, HEAD, t, 0.03)
	p["hpitch"] = snap(-0.10, PIT, t, 0.03)
	p["hroll"] = 0.05 * ch
	# right foot: turns on the ball with the hips, then one short step sets it square again
	var a0 := onball(p.fr, p.fryaw, -0.50 * R.ss(0.30, 0.80, t), 0.42 * R.ss(0.28, 0.80, t))
	if t <= STEP[0]:
		p["cr"] = "ball" if t > 0.28 else "flat"
		p["fr"] = a0[0]
		p["fryaw"] = a0[1]
		p["frpitch"] = a0[2]
	elif t < STEP[1]:
		var s := (t - STEP[0]) / (STEP[1] - STEP[0])
		var e: float = R.ss(0.0, 1.0, s)
		p["fr"] = (a0[0] as Vector3).lerp(p.fr, e) + Vector3(-0.030, 0.045, 0.085) * pow(sin(PI * pow(s, 0.85)), 1.4)
		p["fryaw"] = lerpf(a0[1], p.fryaw, e)
		p["frpitch"] = lerpf(a0[2], 0.0, R.ss(0.0, 0.7, s)) + 0.10 * sin(PI * s)
		p.erase("cr")
	return p

## The rifle, elbows and all, carried round with the chest by dy (rad).
static func carry(p: Dictionary, dy: float, shift := Vector3.ZERO) -> Dictionary:
	var z := Vector3(0, 0, 1)
	p["rp"] = (p.rp as Vector3).rotated(z, dy) + shift
	for k in ["rd", "ru", "polel", "poler"]:
		p[k] = (p[k] as Vector3).rotated(z, dy)
	return p

## Machine saccades: ks = [[start, duration, value], ...]: fast swing, a hair past, dead stop.
static func snap(v0: float, ks: Array, t: float, over := 0.05) -> float:
	var v := v0
	for q: Array in ks:
		var s := (t - float(q[0])) / float(q[1])
		if s <= 0.0:
			break
		var e: float = R.ss(0.0, 1.0, minf(s, 1.0))
		e = lerpf(e, 1.0 - pow(1.0 - minf(s, 1.0), 2.5), 0.45)
		e += over * sin(PI * clampf((s - 0.8) / 1.1, 0.0, 1.0))
		v = lerpf(v, q[2], e)
	return v

# ---------------------------------------------------------------- helpers (the same block in every weapon-handling clip)
## Damped kick from a list of shot times.
static func kick(t: float, times: Array, tau: float) -> float:
	var k := 0.0
	for q: float in times:
		var d := t - q
		if d >= 0.0 and d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## One bump: 0 -> 1 -> 0, up in a, down in b seconds.
static func bump(t: float, t0: float, a: float, b: float) -> float:
	return R.ss(t0, t0 + a, t) * (1.0 - R.ss(t0 + a, t0 + a + b, t))

## Move the rifle: turn it in its own frame (yaw, pitch up +, cant + = top leans left) about point piv (rifle space), then shift it (body space).
static func rmove(p: Dictionary, off: Vector3, yaw: float, pitch: float, cant: float, piv := Vector3(0.10, 0, 0)) -> Dictionary:
	var x: Vector3 = (p.rd as Vector3).normalized()
	var z: Vector3 = ((p.ru as Vector3) - x * (p.ru as Vector3).dot(x)).normalized()
	var q := Basis(x, z.cross(x), z)
	var w: Vector3 = (p.rp as Vector3) + q * piv
	var n := q * (Basis(Vector3(0, 0, 1), yaw) * Basis(Vector3(0, 1, 0), -pitch) * Basis(Vector3(1, 0, 0), cant))
	p["rp"] = w + off - n * piv
	p["rd"] = n.x
	p["ru"] = n.z
	return p

## A hand target in rifle space, as a body-space grip.
static func onrifle(p: Dictionary, w: Vector3, x: Vector3, z: Vector3, curl: float) -> Dictionary:
	return R._g(R.frames(p).rifle, w, x, z, curl)

## A hand travelling through targets that may themselves move: ks = [[t, grip, ease?, arc?], ...]; arc = extra swing (m) at mid travel INTO that key.
static func hand(p: Dictionary, ks: Array, t: float, side := "l"):
	if t <= float(ks[0][0]):
		return ks[0][1]
	for i in range(1, ks.size()):
		if t <= float(ks[i][0]):
			var s := (t - float(ks[i - 1][0])) / (float(ks[i][0]) - float(ks[i - 1][0]))
			var o: Dictionary = R.mix_item(R.grip(p, ks[i - 1][1], side), R.grip(p, ks[i][1], side), R.ease_(s, ks[i][2] if ks[i].size() > 2 else "s"))
			if ks[i].size() > 3:
				o.p = (o.p as Vector3) + (ks[i][3] as Vector3) * pow(sin(PI * s), 1.2)
			return o
	return ks[-1][1]
