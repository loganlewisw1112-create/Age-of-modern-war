extends RefCounted
## Raised fist (freeze), then the flat hand chops forward (advance), then back on the handguard. Starts and ends exactly at R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 2.40
const FIST := 0.44
const CHOP := 1.34

static func info() -> Dictionary:
	return {"title": "Hand signals: freeze, advance", "len": LEN, "loop": false}

static func pose(t: float) -> Dictionary:
	var low: float = R.curve([[0.08, 0.0], [0.40, 1.0], [1.66, 1.0], [2.04, 0.0]], t)         # gun lowered a little, one-handed
	var up: float = R.curve([[0.04, 0.0], [0.30, 1.0], [1.70, 1.0], [2.06, 0.0]], t)          # head out of the gun
	var stop := bump(t, FIST - 0.03, 0.05, 0.22)
	var load := bump(t, 0.98, 0.20, 0.14)
	var drive := bump(t, CHOP - 0.10, 0.12, 0.34)
	var catch_ := bump(t, 1.95, 0.05, 0.18)
	var env := R.ss(0.2, 0.5, t) * (1.0 - R.ss(1.9, 2.3, t))
	var life := sin(t * 4.6) * env
	var p := R.combat()
	p["pel"] = (p.pel as Vector3) + Vector3(-0.022 * low - 0.012 * load + 0.034 * drive, 0.010 * low + 0.003 * life, 0.014 * low - 0.006 * stop - 0.010 * drive - 0.005 * catch_)
	p["pyaw"] = float(p.pyaw) - 0.05 * load + 0.07 * drive
	p["cyaw"] = float(p.cyaw) - 0.10 * low - 0.10 * load + 0.17 * drive
	p["cpitch"] = float(p.cpitch) + 0.11 * low + 0.02 * stop + 0.03 * load - 0.07 * drive - 0.015 * catch_
	p["croll"] = -0.03 * low
	R.sight(p, Vector3(1, 0, 0))
	rmove(p, Vector3(-0.012 * low + 0.010 * drive, 0.012 * low, -0.050 * low - 0.006 * stop - 0.004 * catch_ + 0.002 * life), 0.05 * low + 0.02 * drive, -0.15 * low - 0.03 * stop + 0.012 * life - 0.035 * drive - 0.02 * catch_, -0.06 * low)
	p["hoff"] = (p.hoff as Vector3).lerp(Vector3(0.034, 0.010, -0.028), 0.85 * up)
	p["hyaw"] = float(p.hyaw) - 0.03 * up + R.curve([[0.58, 0.0], [0.66, -0.26, "o"], [0.86, -0.24], [0.95, 0.0, "o"]], t)
	p["hpitch"] = float(p.hpitch) + 0.09 * up - 0.03 * stop - 0.05 * drive
	p["hroll"] = float(p.hroll) * (1.0 - 0.75 * up)
	var s: Vector3 = R.frames(p).shoulder_l
	var z := Vector3(0, 0, 1)
	var fist := {"p": s + Vector3(0.105, -0.215, 0.300 + 0.004 * life), "x": Vector3(0.10, 0.10, 1), "z": Vector3(-1, -0.10, 0.10), "curl": 1.0}
	var over := {"p": s + Vector3(0.112, -0.212, 0.316), "x": Vector3(0.16, 0.12, 1), "z": Vector3(-1, -0.12, 0.16), "curl": 1.0}
	var cock := {"p": s + Vector3(0.020, -0.200, 0.235), "x": Vector3(-0.10, 0.05, 1), "z": Vector3(-0.25, -1, 0), "curl": 0.0}
	var reach := {"p": s + Vector3(0.545, -0.020, -0.020), "x": Vector3(1, 0.04, -0.16), "z": Vector3(0, -1, 0.05), "curl": 0.0}
	var rest := {"p": s + Vector3(0.520, -0.030, 0.012), "x": Vector3(1, 0.04, -0.05), "z": Vector3(0, -1, 0.05), "curl": 0.0}
	p["lh"] = hand(p, [[0.11, "rifle"], [FIST - 0.03, over, "s", Vector3(0.08, -0.10, -0.05)], [FIST + 0.07, fist], [0.96, fist], [1.17, cock, "s", Vector3(-0.01, -0.03, -0.01)], [CHOP, reach, "s", Vector3(0.05, -0.02, 0.13)],
		[CHOP + 0.10, rest], [1.66, rest], [1.97, "rifle", "s", Vector3(0, -0.13, -0.04)]], t)
	p["polel"] = R.curve([[0.11, p.polel], [0.36, Vector3(0.05, -1.0, -0.75)], [1.17, Vector3(-0.1, -1.0, -0.75)], [CHOP + 0.05, Vector3(-0.1, -0.7, -1.0)], [1.66, Vector3(-0.1, -0.7, -1.0)], [1.97, p.polel]], t)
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
