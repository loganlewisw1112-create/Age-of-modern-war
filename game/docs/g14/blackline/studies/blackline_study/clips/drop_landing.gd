extends RefCounted
## Drops in from 2.8 m, both feet, folds into a three-point crouch with the left fist down, head snaps up, rises into combat. Starts in the air, ends in combat.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 1.5
const H0 := 2.8
const V0 := 4.5
const TC := 0.425            # touch-down: 2.8 - 4.5 t - 4.905 t^2 = 0
const FIST := Vector3(0.52, -0.25, 0.105)
const DOWN := 0.565
const UP := 0.96

static func info() -> Dictionary:
	return {"title": "Drop landing", "len": LEN, "loop": false, "ch": 66, "py": 0.83}

static func high(t: float) -> float:
	return maxf(0.0, H0 - V0 * t - 4.905 * t * t) if t < TC else 0.0

static func pose(t: float) -> Dictionary:
	var p := R.combat()
	var h := high(t)
	var z: float
	if t < TC:
		z = h + 0.985
	elif t < TC + 0.14:      # the legs take the whole fall: speed at touch-down runs out smoothly
		z = _h(0.985, 0.47, -(V0 + 9.81 * TC) * 0.14, 0.0, (t - TC) / 0.14)
	else:
		z = trk([[TC + 0.14, 0.47], [0.68, 0.465], [0.90, 0.452], [1.10, 0.76], [1.26, 0.955], [1.40, 0.945]], t)
	var xy: Vector3 = trk([[0.0, Vector3(-0.03, 0.01, 0)], [TC, Vector3(-0.05, 0.01, 0)], [0.57, Vector3(-0.065, 0.01, 0)], [0.90, Vector3(-0.055, 0.01, 0)], [1.12, Vector3(-0.035, 0.0, 0)], [1.38, Vector3(-0.055, 0, 0)]], t)
	p.pel = Vector3(xy.x, xy.y, z)
	var a: Vector3 = trk([[0.0, Vector3(0.10, 0.02, 0.0)], [TC, Vector3(0.16, -0.05, 0.0)], [0.58, Vector3(0.05, -0.90, 0.10)], [0.90, Vector3(0.05, -0.92, 0.10)], [1.12, Vector3(0.26, -0.32, 0.0)], [1.36, Vector3(0.24, -0.16, 0.0)]], t)
	p.pyaw = a.x
	p.ppitch = a.y
	p.proll = a.z
	a = trk([[0.0, Vector3(0.22, -0.02, 0.05)], [TC, Vector3(0.28, -0.22, 0.0)], [0.565, Vector3(-0.12, -1.33, 0.42)], [0.66, Vector3(-0.12, -1.29, 0.42)], [0.93, Vector3(-0.12, -1.32, 0.42)], [1.14, Vector3(0.40, -0.66, -0.05)], [1.38, Vector3(0.36, -0.46, 0.0)]], t)
	p.cyaw = a.x
	p.cpitch = a.y
	p["croll"] = a.z
	a = trk([[0.0, Vector3(0.0, -0.62, 0.0)], [TC, Vector3(0.0, -0.50, 0.0)], [0.62, Vector3(0.06, -1.12, 0.04)], [0.70, Vector3(0.06, -1.04, 0.04)], [0.775, Vector3(0.05, -1.07, 0.04)], [0.85, Vector3(-0.02, 0.05, 0.0)], [0.92, Vector3(0.0, -0.02, 0.0)], [1.30, Vector3(0.02, -0.20, 0.16)]], t)
	p.hyaw = a.x
	p.hpitch = a.y
	p.hroll = a.z
	p.hoff = trk([[0.92, Vector3.ZERO], [1.28, p.hoff]], t)
	for k in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var g := FL if k == "l" else FR
		var yw := -0.04 if k == "l" else 0.55
		var b: float = trk([[0.0, -0.62], [TC, -0.42], [TC + 0.045, 0.0]] if k == "l" else [[0.0, -0.80], [TC, -0.45], [TC + 0.05, -0.10], [0.62, -0.62], [0.95, -0.62], [1.25, 0.0]], t)
		var q := roll_sole(g, yw, yw, b)
		if t < TC:       # hanging legs: slightly tucked, uneven, reaching for the ground
			var u := 1.0 - R.ss(0.05, TC, t)
			q += Vector3(-0.05 * u, -s * 0.03 * u, h + (0.10 if k == "l" else 0.03) * u)
		put_foot(p, k, [q, yw, b, "" if t < TC else ("flat" if absf(b) < 0.004 else "ball")])
	if t >= TC and t < 1.25:
		p["kr"] = (R.frames(p).kd_r as Vector3).normalized().lerp(Vector3(0.85, 0.45, 0.0), trk([[TC, 0.0], [0.58, 1.0], [0.95, 1.0], [1.25, 0.0]], t))
	legs(p)
	var hw := R.ss(TC + 0.03, DOWN, t) * (1.0 - R.ss(UP, UP + 0.12, t))
	if hw > 0.0:
		var q0: Vector3 = p.pel
		for n in 4:      # the planted fist holds the body down
			var v: Vector3 = FIST - (R.frames(p).shoulder_l as Vector3)
			if v.length() > 0.597:
				p.pel += v.normalized() * (v.length() - 0.597)
		p.pel = q0.lerp(p.pel, hw)
	var gq := qt([[0.0, Vector3(0.45, -0.45, 0.77), Vector3(-0.7, 0.2, 0.6)], [TC, Vector3(0.62, -0.25, 0.74), Vector3(-0.7, 0.1, 0.7)], [0.60, Vector3(0.80, 0.42, 0.20), Vector3(0, 0, 1)], [0.92, Vector3(0.80, 0.42, 0.24), Vector3(0, 0, 1)], [1.12, Vector3(0.96, 0.14, 0.16), Vector3(0, 0, 1)], [1.32, Vector3(1, 0, 0), Vector3(0, 0, 1)]], t)
	hold(p, trk([[0.0, Vector3(0.24, -0.02, -0.34)], [TC, Vector3(0.22, 0.02, -0.38)], [0.60, Vector3(-0.02, 0.20, -0.40)], [0.92, Vector3(-0.02, 0.20, -0.39)], [1.15, Vector3(0.20, 0.06, -0.24)]], t), gq, trk([[0.96, 0.0], [1.30, 1.0]], t))
	# left arm: out for balance, fist to the ground, back to the gun
	if t < DOWN:
		var w := R.ss(TC - 0.02, DOWN, t)
		var sh: Vector3 = R.frames(p).shoulder_l
		var o: Vector3 = trk([[0.0, Vector3(0.10, -0.44, 0.24)], [0.25, Vector3(0.10, -0.46, 0.16)], [TC, Vector3(0.20, -0.44, 0.12)]], t)
		p["lh"] = R.mix_item({"p": sh + o, "x": Vector3(0.25, -0.9, 0.1), "z": Vector3(0, 0.1, 1), "curl": 0.25}, {"p": FIST, "x": Vector3(0.25, -0.05, -1), "z": Vector3(1, 0, 0.25), "curl": 1.0}, w)
		var v: Vector3 = (p.lh.p as Vector3) - sh
		p.lh.p = sh + v.limit_length(0.597)
	else:
		var f := {"p": FIST, "x": Vector3(0.25, -0.05, -1), "z": Vector3(1, 0, 0.25), "curl": 1.0}
		if t <= UP:
			p["lh"] = f
			p["pins"] = {"hand l": FIST}
		else:
			var w := R.ss(UP, 1.24, t)
			if w < 1.0:
				var i := R.mix_item(f, R.grip(p, "rifle", "l"), w)
				i.p += Vector3(0, -0.07, 0) * sin(PI * w)
				var sh: Vector3 = R.frames(p).shoulder_l
				i.p = sh + ((i.p as Vector3) - sh).limit_length(0.597)
				p["lh"] = i
	p.polel = trk([[0.0, Vector3(-0.3, -0.3, -1.0)], [0.60, Vector3(-0.5, -0.9, 0.1)], [0.95, Vector3(-0.5, -0.9, 0.1)], [1.25, p.polel]], t)
	p.poler = trk([[0.0, Vector3(-0.7, 0.7, -0.4)], [0.60, Vector3(-0.8, 0.6, 0.2)], [0.95, Vector3(-0.8, 0.6, 0.2)], [1.28, p.poler]], t)
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := t - TC
	for i in 12:
		var a := i * TAU / 12.0 + 0.2
		var u := Vector3(cos(a), sin(a), 0)
		haze(S, Vector3(-0.02, 0, 0) + u * 0.30, d, 0.26, u * 0.95 + Vector3(0, 0, 0.05), 0.75, 0.13)
	R.sparks(S, T, FL + Vector3(0.05, 0, 0.02), d, 5, 1.8, Vector3(0.6, -0.3, 0.5), 0.26, 5)
	R.sparks(S, T, FR + Vector3(0, 0, 0.02), d, 5, 1.8, Vector3(-0.6, 0.3, 0.5), 0.26, 9)
	haze(S, FIST * Vector3(1, 1, 0), t - DOWN, 0.14, Vector3(0.05, -0.05, 0), 0.40)

# ---------------------------------------------------------------- shared helpers (copied between the close-combat clips)
## Smooth track through keys [[time, value, "x"?], ...] without stopping at each key. "x" = arrive at full speed (an impact).
static func trk(ks: Array, t: float):
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[n - 1][0]):
		return ks[n - 1][1]
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = float(ks[i + 1][0]) - float(ks[i][0])
	var s: float = (t - float(ks[i][0])) / h
	var hit: bool = ks[i + 1].size() > 2
	if ks[i][1] is Vector3:
		var o := Vector3.ZERO
		for c in 3:
			o[c] = _h(ks[i][1][c], ks[i + 1][1][c], _sl(ks, i, c) * h, (1.3 * (ks[i + 1][1][c] - ks[i][1][c])) if hit else _sl(ks, i + 1, c) * h, s)
		return o
	return _h(ks[i][1], ks[i + 1][1], _sl(ks, i, -1) * h, (1.3 * (float(ks[i + 1][1]) - float(ks[i][1]))) if hit else _sl(ks, i + 1, -1) * h, s)

static func _h(a: float, b: float, m0: float, m1: float, s: float) -> float:
	return a * (2 * s * s * s - 3 * s * s + 1) + m0 * (s * s * s - 2 * s * s + s) + b * (3 * s * s - 2 * s * s * s) + m1 * (s * s * s - s * s)

static func _sl(ks: Array, i: int, c: int) -> float:   # slope at key i; zero at the ends and at turning points, so nothing overshoots
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var v: Array = []
	for j in [i - 1, i, i + 1]:
		v.append(float(ks[j][1]) if c < 0 else float(ks[j][1][c]))
	var h0 := float(ks[i][0]) - float(ks[i - 1][0])
	var h1 := float(ks[i + 1][0]) - float(ks[i][0])
	var d0: float = (v[1] - v[0]) / h0
	var d1: float = (v[2] - v[1]) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var a := 2.0 * h1 + h0
	var b := h1 + 2.0 * h0
	return (a + b) / (a / d0 + b / d1)

static func rot(yaw: float, pitch: float, x := 1.0, z := 0.0) -> Vector3:   # foot-frame point (x along the sole, z above it)
	return R.fwd(yaw, pitch) * x + Vector3(-cos(yaw) * sin(pitch), -sin(yaw) * sin(pitch), cos(pitch)) * z

## Sole point of a foot that stands at flat point g, rolled about its ball (pitch < 0) or heel (pitch > 0).
static func roll_sole(g: Vector3, yaw0: float, yaw: float, b: float) -> Vector3:
	if b > 0.0:
		return g - R.fwd(yaw0, 0) * 0.11 + R.fwd(yaw, b) * 0.11
	return g + R.fwd(yaw0, 0) * 0.135 - R.fwd(yaw, b) * 0.135

## Steps. st = [[land, leave, flat point, yaw, lift of the step that follows], ...]; pit / yw = tracks of extra pitch and yaw. Returns [sole, yaw, pitch, contact].
static func foot(st: Array, pit: Array, yw: Array, t: float) -> Array:
	var b: float = trk(pit, t)
	var dy: float = trk(yw, t)
	for i in st.size():
		var q: Array = st[i]
		if t <= float(q[1]) or i == st.size() - 1:
			return [roll_sole(q[2], q[3], float(q[3]) + dy, b), float(q[3]) + dy, b, "flat" if absf(b) < 0.004 else ("ball" if b < 0.0 else "heel")]
		var n: Array = st[i + 1]
		if t < float(n[0]):
			var s := (t - float(q[1])) / (float(n[0]) - float(q[1]))
			var p0 := roll_sole(q[2], q[3], float(q[3]) + float(trk(yw, q[1])), trk(pit, q[1]))
			var p1 := roll_sole(n[2], n[3], float(n[3]) + float(trk(yw, n[0])), trk(pit, n[0]))
			var o := p0.lerp(p1, s * s * (3.0 - 2.0 * s))
			o.z += float(q[4]) * pow(sin(PI * s), 1.3)
			o.z = maxf(o.z, maxf(0.135 * sin(-b), 0.11 * sin(b)) + 0.002)
			return [o, lerpf(q[3], n[3], s * s * (3.0 - 2.0 * s)) + dy, b, ""]
	return []

static func put_foot(p: Dictionary, k: String, f: Array) -> void:
	p["f" + k] = f[0]
	p["f" + k + "yaw"] = f[1]
	p["f" + k + "pitch"] = f[2]
	p["c" + k] = f[3]

## Hips can never be further from a foot than the leg is long.
static func legs(p: Dictionary, reach := 1.012) -> void:
	for n in 4:
		var f := R.frames(p)
		for k in ["l", "r"]:
			var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
			if v.length() > reach:
				p.pel += v.normalized() * (v.length() - reach)

static func bas(F: Dictionary) -> Basis:
	return Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1)))

## Hold the rifle by its grip: wrist of the right hand at h, bore x, top z.
static func gun(p: Dictionary, h: Vector3, x: Vector3, z: Vector3) -> void:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	p["rd"] = x
	p["ru"] = z
	p["rp"] = h - x * 0.195 - z.cross(x) * 0.040 + z * 0.105

## The rifle never leaves the reach of the hands that hold it.
static func reach(p: Dictionary, mx := 0.598) -> void:
	for n in 6:
		var f := R.frames(p)
		for k in ["r", "l"]:
			if p.get(k + "h", "rifle") is String and p.get(k + "h", "rifle") == "rifle":
				var h: Dictionary = R.grip(p, "rifle", k)
				var v: Vector3 = f["shoulder_" + k] - h.p
				if v.length() > mx:
					p.rp += v.normalized() * (v.length() - mx)

## Combat stance plus tracks. K: pel (V3 shift), pr cr hr (V3 yaw pitch roll added to pelvis, chest, head), ho (V3 neck shift added),
## ew (1 = rifle hangs from the eye, 0 = carried), cf (carried rifle follows the chest 0..1), gh (V3 right hand shift), gr (V3 rotation vector of the rifle).
static func body(t: float, K: Dictionary) -> Dictionary:
	var p := R.combat()
	if K.has("pel"):
		p.pel += trk(K.pel, t)
	for q: Array in [["pr", "p"], ["cr", "c"], ["hr", "h"]]:
		if K.has(q[0]):
			var v: Vector3 = trk(K[q[0]], t)
			p[q[1] + "yaw"] = float(p.get(q[1] + "yaw", 0.0)) + v.x
			p[q[1] + "pitch"] = float(p.get(q[1] + "pitch", 0.0)) + v.y
			p[q[1] + "roll"] = float(p.get(q[1] + "roll", 0.0)) + v.z
	if K.has("ho"):
		p.hoff += trk(K.ho, t)
	return p

static func carry(p: Dictionary, t: float, K: Dictionary) -> void:
	var c := R.combat()
	var h0: Vector3 = R.grip(c, "rifle", "r").p
	var w: float = trk(K.ew, t) if K.has("ew") else 1.0
	var F0: Dictionary = R.frames(c).chest
	var F: Dictionary = R.frames(p).chest
	var cf: float = K.get("cf", 1.0)
	var Q := Basis.IDENTITY.slerp((bas(F) * bas(F0).inverse()).orthonormalized(), cf * (1.0 - w))
	var hc: Vector3 = h0.lerp(B.bp(F, Vector3.ZERO) + Q * (h0 - B.bp(F0, Vector3.ZERO)), cf)
	R.sight(p, Vector3(1, 0, 0))
	var ha: Vector3 = R.grip(p, "rifle", "r").p
	var g := hc.lerp(ha, w)
	if K.has("gh"):
		g += trk(K.gh, t)
	if K.has("gr"):
		var v: Vector3 = trk(K.gr, t)
		if v.length() > 0.0001:
			Q = Basis(v.normalized(), v.length()) * Q
	gun(p, g, Q.x, Q.z)

const FL := Vector3(0.27, -0.12, 0)     # combat feet
const FR := Vector3(-0.31, 0.15, 0)

## Smooth orientation track: ks = [[time, forward, up], ...] -> Basis(forward, right, up).
static func qt(ks: Array, t: float) -> Basis:
	var a: Array = []
	var b: Array = []
	var last := Quaternion.IDENTITY
	for k: Array in ks:
		var x: Vector3 = (k[1] as Vector3).normalized()
		var z: Vector3 = k[2]
		z = (z - x * z.dot(x)).normalized()
		var q := Basis(x, z.cross(x), z).get_rotation_quaternion()
		if not a.is_empty() and q.dot(last) < 0.0:
			q = -q
		last = q
		var hit: Array = ["x"] if k.size() > 3 else []
		a.append([k[0], Vector3(q.x, q.y, q.z)] + hit)
		b.append([k[0], q.w] + hit)
	var v: Vector3 = trk(a, t)
	return Basis(Quaternion(v.x, v.y, v.z, trk(b, t)).normalized())

## World -> body space: everything slides back by the ground already covered.
static func shift(p: Dictionary, g: Vector2) -> void:
	var v := Vector3(g.x, g.y, 0)
	for k in ["pel", "fl", "fr", "rp"]:
		p[k] -= v
	for k in ["lh", "rh"]:
		if p.has(k) and p[k] is Dictionary:
			p[k].p -= v
	for k in p.get("pins", {}):
		p.pins[k] -= v

## Left hand: from the rifle (w 0) to a free pose given from the shoulder (w 1).
static func free_hand(p: Dictionary, w: float, off: Vector3, x: Vector3, z: Vector3, curl: float) -> void:
	if w <= 0.0:
		return
	var h := {"p": (R.frames(p).shoulder_l as Vector3) + off.limit_length(0.597), "x": x, "z": z, "curl": curl}
	p["lh"] = R.mix_item(R.grip(p, "rifle", "l"), h, w) if w < 1.0 else h

## Soft dust without a hard rim: age d s, size metres, dir = drift.
static func haze(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6, a := 0.11) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 6:
		var an := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(an), sin(an), 0) * size * (0.35 + 0.75 * sqrt(g)) * (0.5 + 0.12 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.12 + 0.45 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.20 + 0.38 * sqrt(g)), Color(0.68, 0.65, 0.56, a * (1.0 - g)))

## Rifle in the right hand, placed from the right shoulder (off) with orientation b; w 1 = back in front of the eye.
static func hold(p: Dictionary, off: Vector3, b: Basis, w := 0.0) -> void:
	var h: Vector3 = (R.frames(p).shoulder_r as Vector3) + off.limit_length(0.597)
	if w > 0.0:
		R.sight(p, Vector3(1, 0, 0))
		h = h.lerp(R.grip(p, "rifle", "r").p, w)
	gun(p, h, b.x, b.z)
