extends RefCounted
## Last two of 60 rounds, both empty magazines dropped, a fresh pair from the left hip, slap, rack, back in the gun. Starts and ends exactly at R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 2.40
const SHOTS := [0.04, 0.12]
const REL := [0.385, 0.420]    # magazines let go (rear, front)
const TAKE := 0.68             # hand closes on the fresh pair
const SEAT := 1.17             # pair clicks home
const SLAP := 1.33
const RACK := [1.50, 1.60]     # bolt pulled, bolt released

static func info() -> Dictionary:
	return {"title": "Full reload", "len": LEN, "loop": false}

## Body and rifle only, no hands or magazines.
static func body(t: float) -> Dictionary:
	var k := kick(t, SHOTS, 0.040)
	var slow := kick(t, SHOTS, 0.11)
	var hips: float = R.curve([[0.16, 0.0], [0.36, 1.0], [1.60, 1.0], [1.86, 0.0]], t)
	var work: float = R.curve([[0.20, 0.0], [0.42, 1.0, "s"], [1.64, 1.0], [1.93, 0.0]], t)     # rifle in the workspace
	var look: float = R.curve([[0.24, 0.0], [0.40, 1.0], [1.68, 1.0], [1.90, 0.0]], t)            # head out of the gun
	var well: float = R.curve([[0.86, 0.0], [1.00, 1.0], [1.36, 1.0], [1.50, 0.0]], t)            # glance at the well
	var reach: float = R.curve([[0.40, 0.0], [0.64, 1.0], [0.74, 1.0], [1.04, 0.0]], t)           # left shoulder goes back to the hip
	var flick := bump(t, 0.33, 0.06, 0.14)
	var seat := bump(t, SEAT - 0.02, 0.03, 0.12)
	var hit := bump(t, SLAP - 0.008, 0.018, 0.14)
	var pull: float = R.curve([[RACK[0], 0.0], [RACK[1], 1.0, "i"], [RACK[1] + 0.035, 0.0, "o"]], t)
	var snap := bump(t, RACK[1] + 0.01, 0.025, 0.12)
	var plant := bump(t, 1.84, 0.10, 0.20)
	var env := R.ss(0.3, 0.5, t) * (1.0 - R.ss(1.9, 2.3, t))
	var sway := 0.004 * sin(t * 5.1) * env
	var p := R.combat(0.0)
	p["pel"] = (p.pel as Vector3) + Vector3(-0.004 * slow - 0.030 * hips + 0.016 * plant, sway - 0.016 * hips - 0.018 * reach, 0.012 * hips - 0.016 * reach - 0.010 * flick + 0.008 * seat + 0.008 * hit - 0.010 * plant)
	p["pyaw"] = float(p.pyaw) - 0.06 * hips - 0.10 * reach
	p["proll"] = 0.03 * reach
	p["cyaw"] = float(p.cyaw) + 0.010 * k - 0.10 * hips - 0.20 * reach + 0.03 * hit - 0.05 * pull
	p["cpitch"] = float(p.cpitch) + 0.012 * slow + 0.17 * hips - 0.05 * reach - 0.02 * flick + 0.025 * seat + 0.03 * hit + 0.02 * pull - 0.035 * plant
	p["croll"] = 0.09 * reach + 0.02 * hips
	var up := 0.006 * k + 0.009 * slow
	R.sight(p, Vector3(cos(up), 0, sin(up)), 0.016 * k)          # the gun is still hung from the aiming head ...
	rmove(p, Vector3(-0.055, 0.010, -0.105) * work + Vector3(0, 0, -0.018 * flick + 0.016 * seat + 0.018 * hit) + Vector3(-0.020 * pull + 0.012 * snap, 0, -0.004 * pull),
		-0.20 * work - 0.03 * pull, 0.36 * work + 0.07 * flick + 0.03 * seat + 0.04 * hit - 0.03 * pull + 0.03 * snap, -0.62 * work - 0.16 * flick + 0.05 * hit + 0.14 * R.ss(1.38, 1.5, t) * work, Vector3(0.10, 0, 0))
	# ... then the head comes up over it
	p["hoff"] = (p.hoff as Vector3) * (1.0 - look) + Vector3(0.026, 0.004, -0.022) * look
	p["hyaw"] = float(p.hyaw) + (-0.10 - 0.04 * reach) * look + 0.10 * well
	p["hpitch"] = float(p.hpitch) + 0.06 * look - 0.30 * well + 0.03 * hit
	p["hroll"] = float(p.hroll) * (1.0 - 0.8 * look) + 0.04 * reach
	return p

## A dropped magazine: slides out of the well, falls, tumbles, bounces, lies flat.
static func fallen(i: int, t: float) -> Dictionary:
	var out := 0.045
	var t0: float = REL[i]
	var d := t - t0
	if d <= 0.0:
		return R.magslot(body(t), i)
	var a := R.magslot(body(minf(t, t0 + out)), i)
	var s := minf(d, out) / out
	a.p = (a.p as Vector3) - (a.z as Vector3) * 0.045 * s * s
	d -= out
	if d <= 0.0:
		return a
	var x: Vector3 = a.x
	var z: Vector3 = a.z
	var c0: Vector3 = (a.p as Vector3) - z * 0.083
	var v := -z * 1.7 + (Vector3(0.22, 0.12, 0) if i == 0 else Vector3(0.62, -0.18, 0))
	var b: Array = R.bounce(c0, v, d, 0.029, 0.40, 0.24)
	var c: Vector3 = b[0]
	var g := 1.0 - pow(1.0 - minf(d / 0.74, 1.0), 1.7)
	var e := lerpf(PI * 0.5 + 0.7, 0.0 if i == 0 else TAU, g)
	var f := -PI * 0.5 + (0.75 if i == 0 else -0.5) * g
	var zz := Vector3(cos(f) * cos(e), sin(f) * cos(e), sin(e))
	var xx := Vector3(-sin(f), cos(f), 0)
	var q := Basis(xx, zz.cross(xx), zz)
	var q0 := Basis(x, z.cross(x), z).orthonormalized()
	q = q0.slerp(q.orthonormalized(), R.ss(0.0, 0.16, d))
	c.z = maxf(c.z, 0.029 + 0.058 * absf(q.z.z))
	return R.item(c + q.z * 0.083, q.x, q.z)

## The fresh pair, as the point between the two magazines.
static func pair(p: Dictionary, t: float) -> Dictionary:
	var a := R.pouch(p)
	var m0 := R.magslot(p, 0)
	var seated := R.item((m0.p as Vector3).lerp(R.magslot(p, 1).p, 0.5), m0.x, m0.z)
	var under := R.item((seated.p as Vector3) - (seated.z as Vector3) * 0.110, seated.x, seated.z)
	var lift := R.item((a.p as Vector3) + Vector3(0.03, -0.075, 0.055), Vector3(1, 0, 0.25), Vector3(-0.25, 0.10, 1))
	return hand(p, [[TAKE + 0.03, a], [0.83, lift, "i"], [1.08, under, "o", Vector3(0.0, -0.045, -0.02)], [SEAT, seated, "i"]], t)

static func pose(t: float) -> Dictionary:
	var p := body(t)
	var loose: Array = []
	p["mags"] = [t < REL[0] or t >= SEAT, t < REL[1] or t >= SEAT]
	for i in 2:
		if t >= REL[i]:
			loose.append(fallen(i, t))
	var pr := pair(p, t)
	if t >= TAKE and t < SEAT:
		for s: float in [-1.0, 1.0]:
			loose.append(R.item((pr.p as Vector3) + (pr.x as Vector3).normalized() * 0.0385 * s, pr.x, pr.z))
	if not loose.is_empty():
		p["loose"] = loose
	var held := R._g(R._itf(pr), Vector3(-0.088, -0.043, -0.098), Vector3(1, 0.05, 0.1), Vector3(0, -1, 0), 0.72)
	var open := held.duplicate()
	open.curl = 0.15
	open.p = (held.p as Vector3) + Vector3(-0.02, -0.055, 0.02)
	var under := onrifle(p, Vector3(0.392, -0.040, -0.350), Vector3(0.95, 0.2, 0.1), Vector3(0, 0.1, -1), 0.12)
	var palm := onrifle(p, Vector3(0.405, -0.018, -0.263), Vector3(0.96, 0.18, 0.08), Vector3(0, 0.1, -1), 0.12)
	var bolt := onrifle(p, Vector3(0.430, -0.140, 0.040), Vector3(0.12, 0.98, -0.25), Vector3(0.0, 0.25, 1), 0.80)
	var back := onrifle(p, Vector3(0.325, -0.145, 0.040), Vector3(0.12, 0.98, -0.25), Vector3(0.0, 0.25, 1), 0.80)
	var past := onrifle(p, Vector3(0.305, -0.175, 0.030), Vector3(0.20, 0.95, -0.2), Vector3(0.0, 0.25, 1), 0.35)
	p["lh"] = hand(p, [[0.27, "rifle"], [0.60, open, "s", Vector3(0.0, -0.10, -0.03)], [TAKE, held, "o"], [SEAT + 0.035, held], [1.265, under, "s", Vector3(0, -0.05, 0)],
		[SLAP, palm, "i"], [SLAP + 0.03, palm], [1.475, bolt, "s", Vector3(-0.02, -0.10, 0)], [RACK[0], bolt], [RACK[1], back, "i"], [RACK[1] + 0.06, past, "o"], [1.90, "rifle", "s", Vector3(0.02, -0.07, -0.03)]], t)
	p["polel"] = R.curve([[0.24, p.polel], [0.40, Vector3(-0.9, -0.9, -0.25)], [0.80, Vector3(-0.9, -0.9, -0.25)], [1.06, Vector3(-0.5, -0.8, -0.7)], [1.36, Vector3(-0.3, -0.9, -0.7)], [1.48, Vector3(-0.1, -0.9, -0.9)], [1.68, Vector3(-0.1, -0.9, -0.9)], [1.90, p.polel]], t)
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, 0, SHOTS, [0], func(t0): return R.rifle_muzzle(pose(t0)))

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
