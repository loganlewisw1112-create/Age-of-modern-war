extends RefCounted
## Controlled double taps on two targets, rifle hanging on its sling. Loops; starts and ends in the last pose of pistol_draw (= aimp()).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const LEN := 1.80
const SHOTS := [0.18, 0.33, 0.98, 1.13]
const SNAPS := [[0.66, 0.0, -0.30], [1.42, -0.30, 0.0]]
const SNAP_T := 0.15

static func info() -> Dictionary:
	return {"title": "Pistol double taps", "len": LEN, "loop": true}

static func aim_yaw(t: float) -> float:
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
	t = fposmod(t, LEN)
	var k := kick(t, SHOTS, 0.045)
	var slow := kick(t, SHOTS, 0.10)
	var ay := aim_yaw(t)
	var lag := aim_yaw(maxf(0.0, t - 0.05)) - ay
	var turn := (aim_yaw(t + 0.02) - aim_yaw(maxf(0.0, t - 0.02))) / 0.04
	var life := sin(TAU * t / LEN)
	var late := kick(t - 0.05, SHOTS, 0.16)
	var p := aimp(ay, 0.0, slow)
	p["pel"] = (p.pel as Vector3) + Vector3(0, 0.0025 * life - 0.004 * turn, 0.0015 * sin(2.0 * TAU * t / LEN) - 0.0015 * absf(turn))
	p["pyaw"] = float(p.pyaw) + 0.25 * lag
	p["cyaw"] = float(p.cyaw) + 0.35 * lag + 0.006 * k
	p["croll"] = 0.008 * turn
	var q := aimp(ay, k, slow)
	# keep the gun on the eye of the moving body
	var d := R.eye(p) - R.eye(q)
	q.pistol.p = (q.pistol.p as Vector3) + d
	p["pistol"] = q.pistol
	return hang(p, Vector2(0.030 * late * sin(t * 21.0) + 0.010 * life, 0.35 * lag))

static func props(S: Array, T: Dictionary, t: float) -> void:
	sling(S, T, pose(t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, [1, 3], func(t0): return R.pistol_muzzle(pose(t0)))

# ---------------------------------------------------------------- the pistol stance (the same block in pistol_draw and pistol_fire)
## Square and low behind the pistol, both arms out, head down on the sights, aimed along yaw ay. Feet exactly as in R.combat().
## k / slow = recoil, sw = swing of the hanging rifle (rad: x fore-aft, y sideways).
static func aimp(ay := 0.0, k := 0.0, slow := 0.0, sw := Vector2.ZERO) -> Dictionary:
	var up := Vector3(0, 0, 1)
	var p := {"pel": Vector3(-0.035 - 0.005 * slow, 0, 0.935 - 0.004 * slow), "pyaw": 0.12 + 0.38 * ay, "ppitch": -0.17, "cyaw": 0.07 + ay, "cpitch": -0.44 + 0.022 * slow,
		"hyaw": ay, "hpitch": -0.17 + 0.015 * slow, "hroll": 0.07, "hoff": Vector3(0.048 - 0.004 * k, 0.018, -0.066 + 0.003 * slow).rotated(up, ay),
		"fl": Vector3(0.27, -0.12, 0), "fr": Vector3(-0.31, 0.15, 0), "flyaw": -0.04, "fryaw": 0.55, "cl": "flat", "cr": "flat", "lgrip": 0.63,
		"rh": "pistol", "lh": "pistol", "polel": Vector3(-0.1, -0.75, -1.0).rotated(up, ay), "poler": Vector3(-0.1, 0.75, -1.0).rotated(up, ay)}
	var flip := 0.155 * k + 0.02 * slow
	var x := Vector3(cos(ay) * cos(flip), sin(ay) * cos(flip), sin(flip))
	var z := Vector3(-cos(ay) * sin(flip), -sin(ay) * sin(flip), cos(flip))
	var e := R.eye(p)
	p["pistol"] = R.item(e + Vector3(cos(ay), sin(ay), 0) * (0.350 - 0.030 * k - 0.006 * slow) + up * (-0.050 + 0.010 * k), x, z)
	return hang(p, sw)

## The rifle on its sling: butt under the left collar, muzzle down along the outside of the left leg, magazines turned out to the left.
static func hang(p: Dictionary, sw := Vector2.ZERO) -> Dictionary:
	p["rp"] = B.bp(R.frames(p).chest, Vector3(0.170, -0.135, 0.135))
	p["rd"] = Vector3(0.07 + sw.x, -0.17 + sw.y, -1.0).normalized()
	p["ru"] = Vector3(0.78, 0.62, 0.0)
	return p

## The sling: left collar to the rear of the rifle.
static func sling(S: Array, T: Dictionary, p: Dictionary, w := 1.0) -> void:
	var f := R.frames(p, T)
	var a: Vector3 = B.bp(f.chest, Vector3(0.095, -0.120, 0.300))
	var b: Vector3 = B.bp(f.rifle, Vector3(0.200, 0.0, 0.040))
	var out: Vector3 = B.bd(f.chest, Vector3(0.05, -0.02, -0.03)) * w
	B.cable(M.part(S, 6), T, [a, a.lerp(b, 0.5) + out, b], 0.0075)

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
