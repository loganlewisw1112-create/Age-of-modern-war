extends RefCounted
## Last two rounds of the first magazine, the rifle clicks over to the second one, two rounds from it. Starts and ends exactly at R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 1.34
const SHOTS := [0.05, 0.13, 0.92, 1.00]
const PULL := 0.40      # rear magazine clicks down
const SLAP := 0.55      # palm drives the pair home

static func info() -> Dictionary:
	return {"title": "Switch to the second magazine", "len": LEN, "loop": false}

static func pose(t: float) -> Dictionary:
	var end := 1.0 - R.ss(LEN - 0.12, LEN, t)
	var k := kick(t, SHOTS, 0.040) * end
	var slow := kick(t, SHOTS, 0.11) * end
	var work: float = R.curve([[0.20, 0.0], [0.34, 1.0, "o"], [0.60, 1.0], [0.80, 0.0]], t)       # rifle canted, magazines toward the left hand
	var chw: float = R.curve([[0.17, 0.0], [0.36, 1.0], [0.58, 1.0], [0.78, 0.0]], t)          # chest gives a little earlier
	var hit := bump(t, SLAP, 0.018, 0.13)
	var tug := bump(t, PULL - 0.03, 0.035, 0.07)
	var plant := bump(t, 0.74, 0.09, 0.14)       # leans back into the gun before it fires
	var p := R.combat(0.0)
	p["pel"] = (p.pel as Vector3) + Vector3(-0.004 * slow - 0.012 * chw + 0.012 * plant, -0.010 * chw, -0.012 * chw - 0.010 * tug + 0.007 * hit - 0.006 * plant)
	p["pyaw"] = float(p.pyaw) - 0.05 * chw
	p["cyaw"] = float(p.cyaw) + 0.010 * k - 0.10 * chw + 0.03 * hit
	p["cpitch"] = float(p.cpitch) + 0.012 * slow + 0.05 * chw - 0.03 * tug + 0.03 * hit - 0.03 * plant
	p["croll"] = -0.05 * chw
	p["hpitch"] = float(p.hpitch) - 0.05 * work
	p["hroll"] = float(p.hroll) + 0.05 * work
	var up := 0.006 * k + 0.009 * slow
	R.sight(p, Vector3(cos(up) * cos(0.004 * slow), sin(0.004 * slow) * cos(up), sin(up)), 0.016 * k)
	rmove(p, Vector3(-0.010 * work, 0.0, -0.012 * work - 0.012 * tug + 0.016 * hit), -0.05 * work, 0.07 * work - 0.03 * tug + 0.035 * hit, -0.50 * work + 0.07 * hit, Vector3(0.33, 0, 0.096))
	# the magazines: rear one clicks down with the pull, both driven home by the palm
	var drop: float = R.curve([[PULL - 0.035, 0.0], [PULL, 1.0, "i"], [SLAP - 0.02, 1.0], [SLAP + 0.012, 0.0, "i"]], t)
	if drop > 0.0:
		p["mags"] = [false, true]
		var a := R.magslot(p, 0)
		a.p = (a.p as Vector3) - (a.z as Vector3) * 0.030 * drop
		p["loose"] = [a]
	var pinch := onrifle(p, Vector3(0.352, -0.046, -0.200 - 0.030 * drop), Vector3(1, 0.06, 0.1), Vector3(0, -1, 0), 0.75)
	var under := onrifle(p, Vector3(0.400, -0.030, -0.330), Vector3(0.95, 0.25, 0.1), Vector3(0, 0.1, -1), 0.12)
	var palm := onrifle(p, Vector3(0.408, -0.022, -0.262), Vector3(0.96, 0.22, 0.08), Vector3(0, 0.1, -1), 0.12)
	p["lh"] = hand(p, [[0.19, "rifle"], [0.34, pinch, "s", Vector3(0, -0.035, -0.030)], [PULL + 0.02, pinch], [0.50, under, "s", Vector3(0, -0.02, -0.02)], [SLAP, palm, "i"], [SLAP + 0.05, palm], [0.76, "rifle", "s", Vector3(0, -0.075, -0.035)]], t)
	p["polel"] = (p.polel as Vector3) + Vector3(-0.2, -0.25, 0) * chw
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, 0, SHOTS, [1, 2], func(t0): return R.rifle_muzzle(pose(t0)))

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
