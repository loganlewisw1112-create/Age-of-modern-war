extends RefCounted
## Sentry scan: the body stays put, the head sweeps in machine-exact jumps, tilts at something, locks on. Loops at R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.00
const YAW := [[0.16, 0.11, -0.62], [0.52, 0.08, -0.92], [0.92, 0.17, 0.30], [1.26, 0.09, 0.62], [1.60, 0.07, 0.54], [2.56, 0.15, -0.10]]
const PIT := [[0.16, 0.11, -0.13], [0.52, 0.08, -0.04], [0.92, 0.17, -0.12], [1.28, 0.09, -0.07], [1.62, 0.12, -0.19], [2.56, 0.15, -0.10]]
const TILT := [[1.60, 0.16, 0.20], [2.04, 0.10, 0.0]]

static func info() -> Dictionary:
	return {"title": "Head scan", "len": LEN, "loop": true}

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var w := TAU * t / LEN
	var p := R.ready()
	var yaw := snap(-0.10, YAW, t)
	# the chest follows a little, late
	var foll := 0.0
	for i in 5:
		foll += (snap(-0.10, YAW, t - 0.05 - 0.05 * i, 0.0) + 0.10) / 5.0
	foll *= 0.075
	var lock: float = R.curve([[1.62, 0.0], [1.76, 1.0], [2.50, 1.0], [2.72, 0.0]], t)
	var breath := sin(2.0 * w)
	p["pel"] = (p.pel as Vector3) + Vector3(0.004 * lock, 0.0035 * sin(w), 0.0020 * breath - 0.002 * lock)
	p["pyaw"] = 0.25 * foll
	p["cyaw"] = float(p.cyaw) + foll
	p["cpitch"] = float(p.cpitch) + 0.006 * breath - 0.025 * lock
	carry(p, foll, Vector3(0.004 * lock, 0.0035 * sin(w), 0.0035 * breath))
	p["rd"] = (p.rd as Vector3) + Vector3(0, 0, 0.012 * sin(2.0 * w - 0.7) + 0.012 * sin(0.7) + 0.05 * lock)
	p["hyaw"] = yaw
	p["hpitch"] = snap(-0.10, PIT, t)
	p["hroll"] = snap(0.0, TILT, t)
	p["hoff"] = Vector3(0.016, 0.004, -0.008) * lock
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
