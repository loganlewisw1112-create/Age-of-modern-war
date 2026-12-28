extends RefCounted
## Butt stroke to the head. Rear foot -> hips -> chest -> rifle; ends exactly where it began (combat to combat, no travel).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 0.9
const HIT := 0.34

const K := {
	"pel": [[0.0, Vector3.ZERO], [0.12, Vector3(-0.055, 0.015, -0.045)], [0.30, Vector3(0.20, -0.02, -0.015)], [0.37, Vector3(0.225, -0.025, 0.0)], [0.44, Vector3(0.215, -0.02, -0.01)], [0.66, Vector3(0.01, 0.0, -0.030)], [0.82, Vector3.ZERO], [0.9, Vector3.ZERO]],
	"pr": [[0.0, Vector3.ZERO], [0.13, Vector3(0.26, 0.02, 0.03)], [0.29, Vector3(-0.72, 0.06, -0.05)], [0.40, Vector3(-0.80, 0.06, -0.05)], [0.66, Vector3(0.03, 0.0, 0.0)], [0.80, Vector3.ZERO]],
	"cr": [[0.0, Vector3.ZERO], [0.15, Vector3(0.42, 0.10, 0.10)], [HIT, Vector3(-1.12, 0.20, -0.10), "x"], [0.42, Vector3(-1.19, 0.18, -0.11)], [0.68, Vector3(0.05, -0.02, 0.0)], [0.83, Vector3.ZERO]],
	"hr": [[0.0, Vector3.ZERO], [0.12, Vector3(0.0, 0.08, -0.16)], [0.33, Vector3(-0.04, 0.10, -0.10)], [0.37, Vector3(-0.04, 0.02, -0.10)], [0.45, Vector3(0.0, 0.08, -0.12)], [0.74, Vector3.ZERO]],
	"ho": [[0.0, Vector3.ZERO], [0.12, Vector3(-0.035, -0.060, 0.050)], [0.33, Vector3(-0.035, 0.02, 0.030)], [0.46, Vector3(-0.035, 0.02, 0.030)], [0.72, Vector3.ZERO]],
	"cf": 0.0,
	"ew": [[0.0, 1.0], [0.08, 0.0], [0.56, 0.0], [0.74, 1.0]],
	"gh": [[0.0, Vector3.ZERO], [0.15, Vector3(-0.13, 0.20, -0.27)], [0.25, Vector3(0.25, 0.18, -0.13)], [HIT, Vector3(0.58, -0.20, 0.29), "x"], [0.41, Vector3(0.595, -0.22, 0.305)], [0.55, Vector3(0.18, 0.03, 0.03)], [0.72, Vector3(-0.012, 0.0, -0.008)], [0.84, Vector3.ZERO]],
}
## The rifle turns muzzle up and back over the left shoulder while the butt comes through.
const TURN := [[0.0, Vector3(1, 0, 0), Vector3(0, 0, 1)], [0.15, Vector3(0.45, -0.60, 0.66), Vector3(-0.66, 0.27, 0.70)], [0.25, Vector3(-0.10, -0.80, 0.60), Vector3(-0.72, 0.47, 0.50)],
	[HIT, Vector3(-0.78, -0.58, 0.22), Vector3(-0.30, 0.65, 0.70), "x"], [0.41, Vector3(-0.80, -0.56, 0.20), Vector3(-0.30, 0.65, 0.70)], [0.55, Vector3(0.45, -0.66, 0.60), Vector3(-0.60, 0.30, 0.74)], [0.72, Vector3(1, 0, -0.012), Vector3(0, 0, 1)], [0.83, Vector3(1, 0, 0), Vector3(0, 0, 1)]]

static func info() -> Dictionary:
	return {"title": "Rifle butt", "len": LEN, "loop": false}

static func pose(t: float) -> Dictionary:
	var p := body(t, K)
	put_foot(p, "l", foot([[0, 0.13, FL, -0.04, 0.07], [0.27, 0.50, FL + Vector3(0.24, -0.02, 0), -0.10, 0.06], [0.67, 9, FL, -0.04, 0]],
		[[0.12, 0.0], [0.20, 0.16], [0.27, 0.13], [0.31, 0.0], [0.44, 0.0], [0.50, -0.25], [0.60, -0.10], [0.67, 0.0]], [[0, 0.0]], t))
	put_foot(p, "r", foot([[0, 9, FR, 0.55, 0]], [[0.08, 0.0], [0.28, -0.72], [0.42, -0.78], [0.66, 0.0]], [[0.10, 0.0], [0.30, -0.50], [0.44, -0.55], [0.64, 0.0]], t))
	legs(p)
	carry(p, t, K)
	var q := qt(TURN, t)
	gun(p, R.grip(p, "rifle", "r").p, q.x, q.z)
	var e: float = trk([[0.0, 0.0], [0.2, 1.0], [0.45, 1.0], [0.7, 0.0]], t)
	p.poler = (p.poler as Vector3).lerp(Vector3(-0.3, 1.0, -0.35), e)
	p.polel = (p.polel as Vector3).lerp(Vector3(0.1, -1.0, -0.5), e)
	reach(p)
	return p

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	haze(S, FL + Vector3(0.30, -0.02, 0), t - 0.27, 0.16, Vector3(0.10, 0, 0), 0.45)
	haze(S, FR + Vector3(0.05, 0.05, 0), t - 0.20, 0.12, Vector3(-0.15, 0, 0), 0.40)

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
