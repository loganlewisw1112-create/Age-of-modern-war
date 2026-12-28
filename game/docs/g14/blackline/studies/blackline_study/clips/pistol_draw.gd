extends RefCounted
## The rifle runs dry: dropped onto its sling, pistol out of the thigh holster, met by the left hand, punched out. Starts exactly at R.combat(), ends exactly at aimp() (= pistol_fire).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const LEN := 0.98
const SHOTS := [0.02]
const GRAB := 0.325     # right hand closes on the pistol
const MEET := 0.60      # left hand closes on it

static func info() -> Dictionary:
	return {"title": "Draw the pistol", "len": LEN, "loop": false}

static func pose(t: float) -> Dictionary:
	var a := R.combat()
	var b := aimp()
	var end := 1.0 - R.ss(LEN - 0.10, LEN, t)
	var k := kick(t, SHOTS, 0.040)
	var slow := kick(t, SHOTS, 0.11) * end
	var dry := bump(t, 0.10, 0.02, 0.05)          # dead trigger: a hard little twitch
	var hips: float = R.curve([[0.12, 0.0], [0.62, 1.0]], t)
	var ch: float = R.curve([[0.15, 0.0], [0.60, 1.0]], t)
	var hd: float = R.curve([[0.44, 0.0], [0.70, 1.0]], t)
	var up: float = R.curve([[0.13, 0.0], [0.27, 1.0, "o"], [0.42, 1.0], [0.68, 0.0]], t)          # head out of the gun, then down again
	var dip: float = R.curve([[0.14, 0.0], [GRAB, 1.0], [0.56, 0.0]], t)                          # body drops onto the holster side
	var punch := bump(t, 0.62, 0.09, 0.18)
	var p := full_mix(a, b, hips, ch, hd)
	p["pel"] = (p.pel as Vector3) + Vector3(-0.004 * slow - 0.012 * dip + 0.014 * punch, 0.018 * dip, -0.036 * dip - 0.005 * punch)
	p["cyaw"] = float(p.cyaw) + 0.20 * dip
	p["croll"] = -0.12 * dip
	p["cpitch"] = float(p.cpitch) + 0.012 * slow + 0.03 * dip - 0.035 * punch
	p["hoff"] = (p.hoff as Vector3).lerp(Vector3(0.024, 0.012, -0.024), 0.8 * up)
	p["hpitch"] = float(p.hpitch) + 0.02 * up - 0.03 * punch
	# rifle: hung from the eye while it fires, then falls onto the sling and swings
	var gun := a.duplicate()
	R.sight(gun, Vector3(1, 0, 0.006 * k + 0.009 * slow - 0.02 * dry), 0.016 * k)
	var w: float = R.curve([[0.15, 0.0], [0.47, 1.0, "i"]], t)
	var d := t - 0.47
	var sw := Vector2.ZERO
	if d > 0.0:
		sw = Vector2(-0.16 * sin(d * 15.0), -0.05 * sin(d * 13.0)) * exp(-d * 5.0) * end
	var h := hang(p.duplicate(), sw)
	p["rp"] = (gun.rp as Vector3).lerp(h.rp, R.ss(0.0, 1.0, sqrt(w))) + Vector3(0.10, -0.02, 0.02) * sin(PI * sqrt(w))
	p["rd"] = R._dir(gun.rd, h.rd, w)
	p["ru"] = R._dir(gun.ru, h.ru, w)
	# pistol: up out of the holster, turned level at the ribs, then straight out along the eye line
	if t >= GRAB:
		var hol := R.holstered(p)
		var clear := R.item((hol.p as Vector3) - (hol.x as Vector3) * 0.175, hol.x, hol.z)
		var ribs := R.item(Vector3(0.215, 0.130, 1.235), Vector3(1, -0.12, -0.05), Vector3(0.05, -0.15, 1))
		var out: Dictionary = b.pistol
		out = R.item((out.p as Vector3) + R.eye(p) - R.eye(b) + Vector3(0.012, 0, 0) * punch, out.x, out.z)
		p["pistol"] = hand(p, [[GRAB, hol], [0.415, clear, "i"], [0.50, ribs, "o", Vector3(0.0, 0.03, 0)], [0.71, out, "s"]], t, "r")
	var wait := {"p": Vector3(0.290, -0.115, 1.220), "x": Vector3(0.85, 0.50, 0.15), "z": Vector3(0.3, -0.9, 0.2), "curl": 0.25}
	p["rh"] = hand(p, [[0.13, "rifle"], [GRAB - 0.02, "pistol", "s", Vector3(-0.02, 0.09, 0.02)], [GRAB, "pistol"]], t, "r")
	p["lh"] = hand(p, [[0.21, "rifle"], [0.44, wait, "s", Vector3(0.02, -0.05, 0)], [MEET, "pistol"]], t)
	p["poler"] = R.curve([[0.13, a.poler], [0.28, Vector3(-0.9, 0.7, 0.1)], [0.42, Vector3(-0.9, 0.7, -0.2)], [0.62, b.poler]], t)
	p["polel"] = R.curve([[0.20, a.polel], [0.62, b.polel]], t)
	return p

## combat -> pistol stance, hips, chest and head each on their own clock.
static func full_mix(a: Dictionary, b: Dictionary, hips: float, ch: float, hd: float) -> Dictionary:
	var p := a.duplicate()
	for k in ["pel", "pyaw", "ppitch"]:
		p[k] = lerp(a[k], b[k], hips)
	for k in ["cyaw", "cpitch"]:
		p[k] = lerp(a[k], b[k], ch)
	for k in ["hyaw", "hpitch", "hroll", "hoff"]:
		p[k] = lerp(a[k], b[k], hd)
	return p

static func props(S: Array, T: Dictionary, t: float) -> void:
	if t > 0.16:
		sling(S, T, pose(t), R.ss(0.16, 0.30, t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, 0, SHOTS, [0], func(t0): return R.rifle_muzzle(pose(t0)))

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
