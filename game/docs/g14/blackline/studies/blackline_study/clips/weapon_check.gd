extends RefCounted
## Calm weapon check: chamber, magazine bases tapped home, a tug on the suppressor. Starts and ends exactly at R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.20
const TAPS := [1.40, 1.60]
const TUG := 2.14

static func info() -> Dictionary:
	return {"title": "Weapon check", "len": LEN, "loop": false}

static func pose(t: float) -> Dictionary:
	var p := R.ready()
	var tap := bump(t, TAPS[0] - 0.01, 0.02, 0.12) + 1.25 * bump(t, TAPS[1] - 0.01, 0.02, 0.15)
	var tug := bump(t, TUG, 0.07, 0.10) - 0.45 * bump(t, TUG + 0.13, 0.06, 0.12)
	var env := R.ss(0.1, 0.5, t) * (1.0 - R.ss(2.7, 3.15, t))
	var life := sin(t * 3.9) * env
	var on: float = R.curve([[0.06, 0.0], [0.50, 1.0], [2.40, 1.0], [2.90, 0.0]], t)
	var toe: float = R.curve([[0.95, 0.0], [1.30, 1.0], [2.35, 1.0], [2.80, 0.0]], t)
	# hips carry the weight over, chest opens after them
	p["pel"] = (p.pel as Vector3) + Vector3(-0.012 * on, 0.022 * on - 0.034 * toe, -0.016 * on - 0.004 * tap) + Vector3(0.0015, 0.002, 0.002) * life
	p["pyaw"] = 0.05 * on - 0.09 * toe
	p["proll"] = -0.025 * on + 0.045 * toe
	p["cyaw"] = float(p.cyaw) + R.curve([[0.10, 0.0], [0.55, 0.08], [0.98, 0.10], [1.36, -0.04], [1.72, -0.06], [2.08, 0.16], [2.38, 0.16], [2.92, 0.0]], t) - 0.03 * tug
	p["cpitch"] = float(p.cpitch) + R.curve([[0.08, 0.0], [0.52, -0.10], [1.70, -0.09], [2.06, 0.01], [2.40, 0.01], [2.90, 0.0]], t) - 0.015 * tap
	p["croll"] = 0.03 * on - 0.05 * toe
	# rifle: ready -> port up under the eyes -> magazines swung to the left hand -> muzzle high -> ready
	var a := R.item(p.rp, (p.rd as Vector3).normalized(), p.ru)
	var c1 := R.item(Vector3(0.200, 0.180, 1.430), Vector3(0.66, -0.72, 0.02).normalized(), Vector3(-0.42, -0.36, 0.83))
	var c2 := R.item(Vector3(0.205, 0.178, 1.436), Vector3(0.68, -0.70, 0.06).normalized(), Vector3(-0.58, -0.52, 0.62))
	var m1 := R.item(Vector3(0.205, 0.190, 1.350), Vector3(0.56, -0.66, 0.42).normalized(), Vector3(0.30, 0.36, 0.86))
	var s1 := R.item(Vector3(0.170, 0.205, 1.225), Vector3(0.44, -0.58, 0.60).normalized(), Vector3(-0.30, 0.30, 0.85))
	var ks := [[0.08, a], [0.50, c1], [0.66, c1], [0.80, c2], [0.96, c2], [1.32, m1], [1.72, m1], [2.06, s1], [2.42, s1], [2.90, a]]
	var g: Dictionary = hand(p, ks, t)
	p["rp"] = g.p
	p["rd"] = g.x
	p["ru"] = g.z
	rmove(p, Vector3(0, 0, 0.014 * tap + 0.003 * life) + (g.x as Vector3).normalized() * 0.020 * tug, -0.02 * tug, 0.02 * tap - 0.03 * tug + 0.006 * life, 0.04 * tap)
	# eyes: down on the port, along to the magazines, out to the suppressor, then the front again before the gun is home
	p["hyaw"] = R.curve([[0.02, -0.10], [0.26, -0.34, "o"], [0.62, -0.34], [0.72, -0.46], [0.98, -0.46], [1.14, -0.30], [1.68, -0.32], [1.88, -0.62, "o"], [2.34, -0.60], [2.52, 0.10, "o"], [2.78, 0.10], [2.94, -0.10]], t)
	p["hpitch"] = R.curve([[0.02, -0.10], [0.28, -0.56, "o"], [0.98, -0.52], [1.14, -0.62], [1.68, -0.58], [1.88, -0.08, "o"], [2.34, -0.10], [2.52, -0.06, "o"], [2.94, -0.10]], t) - 0.02 * tap
	p["hroll"] = R.curve([[0.10, 0.0], [0.40, 0.10], [0.98, 0.10], [1.20, -0.09], [1.70, -0.09], [1.92, 0.05], [2.34, 0.05], [2.56, 0.0]], t)
	p["hoff"] = Vector3(0.014, 0, -0.010) * R.ss(0.1, 0.4, t) * (1.0 - R.ss(1.70, 1.95, t))
	# left hand
	var away := onrifle(p, Vector3(0.385, -0.045, -0.315), Vector3(0.95, 0.22, 0.1), Vector3(0, 0.1, -1), 0.45)
	var hit := onrifle(p, Vector3(0.405, -0.020, -0.263), Vector3(0.96, 0.20, 0.08), Vector3(0, 0.1, -1), 0.20)
	var near := onrifle(p, Vector3(0.402, -0.034, -0.305), Vector3(0.96, 0.20, 0.08), Vector3(0, 0.1, -1), 0.35)
	var open := onrifle(p, Vector3(0.900, -0.090, -0.095), Vector3(0.20, 0.97, 0.10), Vector3(0, 0.1, -1), 0.20)
	var can := onrifle(p, Vector3(0.900, -0.060, -0.043), Vector3(0.20, 0.97, 0.0), Vector3(0, 0.0, -1), 0.95)
	p["lh"] = hand(p, [[1.00, "rifle"], [1.34, away, "s", Vector3(-0.04, 0.0, -0.05)], [TAPS[0], hit, "i"], [TAPS[0] + 0.02, hit], [1.51, near, "o"], [TAPS[1], hit, "i"], [TAPS[1] + 0.04, hit],
		[2.00, open, "s", Vector3(-0.02, -0.08, 0.0)], [TUG - 0.03, can, "o"], [2.32, can], [2.62, "rifle", "s", Vector3(0, -0.05, -0.02)]], t)
	p["polel"] = R.curve([[0.95, p.polel], [1.30, Vector3(-0.3, -0.9, -0.8)], [2.40, Vector3(-0.2, -0.9, -0.9)], [2.80, p.polel]], t)
	return p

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
