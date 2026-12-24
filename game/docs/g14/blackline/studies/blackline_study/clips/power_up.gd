extends RefCounted
## Boot: folded on one knee over its rifle, dark. Lights stutter on, the head comes up first, then the spine, link by link, then it stands. Ends in R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.0

static func info() -> Dictionary:
	return {"title": "Power up", "len": LEN, "loop": false}

static func lights(t: float) -> float:
	if t < 0.38:
		return 0.0
	for q: Array in [[0.38, 0.42, 0.35], [0.42, 0.50, 0.0], [0.50, 0.53, 0.7], [0.53, 0.57, 0.1], [0.57, 0.62, 0.55], [0.62, 0.70, 0.12]]:
		if t < float(q[1]):
			return q[2]
	return trk([[0.70, 0.25], [0.95, 0.75], [1.30, 0.8], [1.34, 1.0]], t)

static func pose(t: float) -> Dictionary:
	var p := R.ready()
	var b0 := bas(R.B.fx(R._T(), p.rp, p.rd, p.ru))
	var off0: Vector3 = (R.grip(p, "rifle", "r").p as Vector3) - (R.frames(p).shoulder_r as Vector3)
	var hum := 0.0025 * sin(t * 71.0) * R.ss(0.40, 0.55, t) * (1.0 - R.ss(0.75, 1.0, t))   # the motors shiver as power reaches them
	p.pel = trk([[0.0, Vector3(-0.13, 0.0, 0.500)], [1.30, Vector3(-0.13, 0.0, 0.500)], [1.52, Vector3(-0.10, -0.015, 0.515)], [1.85, Vector3(0.0, -0.075, 0.66)], [2.20, Vector3(0.035, -0.085, 0.985)], [2.46, Vector3(0.005, -0.015, 1.085)], [2.70, Vector3(0, 0, 1.118)], [2.85, Vector3(0, 0, 1.115)]], t)
	var a: Vector3 = trk([[0.0, Vector3(0.05, -0.50, 0.0)], [1.42, Vector3(0.05, -0.50, 0.0)], [1.66, Vector3(0.05, -0.26, 0.0)], [1.95, Vector3(0.10, -0.30, 0.02)], [2.30, Vector3(-0.04, -0.10, 0.0)], [2.62, Vector3.ZERO]], t)
	p.pyaw = a.x
	p.ppitch = a.y
	p.proll = a.z
	# chest: two ratchets, then the last few degrees with the stand
	p.cpitch = trk([[0.0, -1.22], [0.50, -1.22], [0.56, -1.195], [1.04, -1.21], [1.24, -0.78], [1.34, -0.80], [1.52, -0.30], [1.60, -0.33], [1.90, -0.42], [2.30, -0.10], [2.52, 0.0], [2.72, -0.05]], t) + hum * 3.0
	p.cyaw = trk([[0.0, 0.10], [1.04, 0.10], [1.60, 0.02], [2.10, 0.02], [2.60, 0.12]], t)
	p.croll = trk([[0.0, 0.04], [1.10, 0.04], [1.50, 0.0]], t)
	# head: hangs, jerks, lifts past level, then finds its line
	p.hpitch = trk([[0.0, -1.42], [0.50, -1.42], [0.545, -1.30], [0.62, -1.38], [0.74, -1.38], [0.90, -0.62], [0.98, -0.66], [1.10, 0.02], [1.22, -0.05], [1.90, -0.03], [2.30, -0.10]], t) + hum * 5.0
	p.hyaw = trk([[0.0, 0.10], [0.74, 0.10], [1.10, 0.0], [1.70, 0.0], [1.78, 0.42], [1.98, 0.42], [2.08, -0.38], [2.30, -0.38], [2.42, -0.10]], t)
	p.hroll = trk([[0.0, 0.10], [0.74, 0.12], [0.92, -0.16], [1.02, -0.16], [1.12, 0.0]], t)
	put_foot(p, "l", foot([[0, 9, Vector3(0.09, -0.175, 0), -0.22, 0]], [[0, 0.0]], [[0, 0.0]], t))
	put_foot(p, "r", foot([[0, 2.06, Vector3(-0.50, 0.150, 0), 0.10, 0.035], [2.40, 9, Vector3(-0.09, 0.175, 0), 0.30, 0]], [[0.0, -1.15], [1.45, -1.15], [1.85, -0.98], [2.06, -0.85], [2.24, -0.45], [2.40, -0.12], [2.50, 0.0]], [[0, 0.0]], t))
	legs(p)
	var q := qt([[0.0, Vector3(0.22, -0.52, 0.82), Vector3(-0.90, 0.10, 0.30)], [1.40, Vector3(0.22, -0.52, 0.82), Vector3(-0.90, 0.10, 0.30)], [1.90, Vector3(0.45, -0.84, 0.30), Vector3(-0.40, 0.10, 0.90)], [2.45, b0.x + Vector3(0.05, 0, 0.12), b0.z], [2.72, b0.x, b0.z]], t)
	hold(p, trk([[0.0, Vector3(0.17, -0.11, -0.40)], [1.04, Vector3(0.17, -0.11, -0.40)], [1.60, Vector3(0.29, -0.12, -0.33)], [2.10, Vector3(0.28, -0.10, -0.30)], [2.66, off0]], t), q)
	p.lgrip = trk([[0.0, 0.62], [1.5, 0.62], [2.5, p.lgrip]], t)
	p.polel = trk([[0.0, Vector3(-0.4, -0.8, -0.5)], [1.6, Vector3(-0.4, -0.8, -0.6)], [2.5, p.polel]], t)
	reach(p)
	p["lit"] = lights(t)
	return p

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	for i in 3:   # stale dust shaken off the shoulders as the spine opens
		haze(S, Vector3(0.02 - 0.05 * i, -0.18 + 0.18 * i, 0.92), t - 1.08 - 0.05 * i, 0.13, Vector3(-0.10, 0, -0.35), 0.8, 0.10)
	haze(S, Vector3(-0.05, 0.18, 0), t - 2.40, 0.14, Vector3.ZERO, 0.45)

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
