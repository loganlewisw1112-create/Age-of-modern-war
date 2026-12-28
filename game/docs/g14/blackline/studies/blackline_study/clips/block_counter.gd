extends RefCounted
## Block and counter: his rifle butt lands on the raised left forearm, the hand rolls over and rips the weapon out of his grip, the right elbow goes through his head. Combat to combat, no travel.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const LEN := 2.4
const D := 1.24
const BLOCK := 0.44
const CLAMP := 0.58
const RIP := 0.72
const AWAY := 0.84
const ELBOW := 0.98
const LIMP := 1.02
static var fall: Array = []
static var drop: Array = []
const K := {
	"pel": [[0.0, Vector3.ZERO], [0.22, Vector3(-0.03, 0.01, -0.05)], [BLOCK, Vector3(0.02, 0.0, -0.075)], [0.50, Vector3(-0.035, 0.03, -0.10)], [CLAMP, Vector3(-0.02, 0.02, -0.09)], [0.74, Vector3(0.0, -0.01, -0.12)], [0.86, Vector3(0.14, 0.01, -0.08)], [ELBOW, Vector3(0.355, 0.02, 0.015)], [1.08, Vector3(0.43, 0.01, 0.005)], [1.28, Vector3(0.28, 0.02, -0.08)], [1.52, Vector3(0.04, 0.01, -0.06)], [1.86, Vector3.ZERO]],
	"pr": [[0.0, Vector3.ZERO], [0.24, Vector3(0.10, 0.0, 0)], [BLOCK, Vector3(-0.16, -0.03, 0)], [CLAMP, Vector3(-0.12, -0.03, 0)], [0.78, Vector3(0.22, -0.06, 0)], [ELBOW, Vector3(-0.62, -0.05, 0), "x"], [1.10, Vector3(-0.72, -0.05, 0)], [1.50, Vector3(-0.10, -0.02, 0)], [1.80, Vector3.ZERO]],
	"cr": [[0.0, Vector3.ZERO], [0.24, Vector3(0.14, 0.03, 0.02)], [BLOCK, Vector3(-0.10, -0.04, 0.0)], [0.50, Vector3(-0.22, 0.05, 0.06)], [CLAMP, Vector3(-0.10, 0.0, 0.04)], [0.76, Vector3(0.42, -0.22, -0.10)], [0.84, Vector3(0.40, -0.16, -0.06)], [ELBOW, Vector3(-1.02, -0.06, 0.02), "x"], [1.10, Vector3(-1.20, -0.10, 0.04)], [1.34, Vector3(-0.60, -0.06, 0.02)], [1.80, Vector3.ZERO]],
	"hr": [[0.0, Vector3.ZERO], [0.16, Vector3(0.0, 0.05, -0.16)], [BLOCK, Vector3(-0.10, 0.03, -0.10)], [0.52, Vector3(-0.12, 0.08, -0.04)], [0.78, Vector3(-0.04, -0.04, -0.12)], [ELBOW, Vector3(0.0, 0.0, -0.18)], [1.14, Vector3(0.0, -0.10, -0.16)], [1.44, Vector3(0.02, -0.40, -0.10)], [1.70, Vector3(0.0, -0.30, -0.06)], [2.0, Vector3.ZERO]],
	"ho": [[0.0, Vector3.ZERO], [0.16, Vector3(-0.045, -0.050, 0.040)], [1.30, Vector3(-0.030, -0.050, 0.045)], [1.70, Vector3.ZERO]],
	"cf": 1.0,
	"ew": [[0.0, 1.0], [0.20, 0.0], [1.30, 0.0], [1.74, 1.0]],
	"gh": [[0.0, Vector3.ZERO], [0.20, Vector3(-0.13, 0.12, -0.14)], [CLAMP, Vector3(-0.13, 0.13, -0.15)], [0.74, Vector3(-0.15, 0.13, -0.16)], [1.30, Vector3(-0.10, 0.12, -0.12)], [1.74, Vector3.ZERO]],
	"gr": [[0.0, Vector3.ZERO], [0.20, Vector3(0, -0.42, 0.42)], [0.74, Vector3(0, -0.50, 0.50)], [1.30, Vector3(0, -0.30, 0.20)], [1.74, Vector3.ZERO]],
}

static func info() -> Dictionary:
	return {"title": "Block and counter", "len": LEN, "loop": false, "cw": 58, "ch": 40, "px": 0.35, "py": 0.68}

static func ground(_t: float) -> Vector2: return Vector2.ZERO

# ---------------------------------------------------------------- him
static func gun_key(o: Vector3, x: Vector3, z: Vector3) -> Transform3D:
	return Transform3D(V._b3(x, z), o)

static func his_gun(t: float) -> Transform3D:      # world: butt at the origin, barrel along x
	if t > AWAY:
		if drop.is_empty():
			drop = V.toss(his_gun(AWAY), Vector3(1.25, -1.75, 0.35), Vector3(0.9, 2.2, 0.3), LEN)
		return V.at_x(drop, t - AWAY)
	var s := V.stand()
	s.root = V.place(PI, Vector3(D, 0, 0))
	var ks: Array = [[0.0, V.gun_x(V.bake(s))], [0.10, V.gun_x(V.bake(s))],
		[0.27, gun_key(Vector3(1.16, -0.44, 1.20), Vector3(-0.42, 0.66, 0.62), Vector3(-0.6, -0.7, 0.4))],
		[BLOCK, gun_key(Vector3(0.558, -0.325, 1.500), Vector3(0.64, 0.66, 0.30), Vector3(-0.30, -0.10, 0.95)), "x"],
		[0.50, gun_key(Vector3(0.570, -0.340, 1.480), Vector3(0.66, 0.65, 0.28), Vector3(-0.30, -0.10, 0.95))],
		[CLAMP, gun_key(Vector3(0.580, -0.350, 1.470), Vector3(0.68, 0.62, 0.28), Vector3(-0.30, -0.10, 0.95))],
		[RIP, gun_key(Vector3(0.490, -0.430, 1.210), Vector3(0.86, 0.30, 0.38), Vector3(-0.50, 0.30, 0.80))],
		[AWAY, gun_key(Vector3(0.420, -0.500, 1.150), Vector3(0.72, -0.62, 0.10), Vector3(-0.40, 0.10, 0.90))]]
	var o: Array = []
	var q: Array = []
	for k: Array in ks:
		var X: Transform3D = k[1]
		o.append([k[0], X.origin] + (["x"] if k.size() > 2 else []))
		q.append([k[0], X.basis.x, X.basis.z] + (["x"] if k.size() > 2 else []))
	var b := qt(q, t)
	return gun_key(trk(o, t), b.x, b.z)

static func alive(t: float) -> Dictionary:
	var v := V.stand()
	v.root = V.place(PI, Vector3(D, 0, 0))
	v.pel = trk([[0.0, Vector3(0, 0, 0.920)], [0.10, Vector3(0, 0, 0.918)], [0.26, Vector3(-0.060, -0.02, 0.885)], [BLOCK, Vector3(0.090, 0.02, 0.870)], [0.52, Vector3(0.075, 0.02, 0.880)], [CLAMP, Vector3(0.080, 0.02, 0.880)], [RIP + 0.02, Vector3(0.155, 0.04, 0.850)], [0.88, Vector3(0.150, 0.03, 0.835)], [ELBOW, Vector3(0.150, 0.02, 0.835)], [LIMP, Vector3(0.110, 0.02, 0.850)]], t)
	ypr(v, "p", trk([[0.08, Vector3.ZERO], [0.26, Vector3(0.45, 0.02, 0)], [BLOCK, Vector3(-0.30, -0.05, 0)], [CLAMP, Vector3(-0.26, -0.05, 0)], [RIP, Vector3(0.05, -0.16, 0)], [0.90, Vector3(0.0, -0.05, 0)], [LIMP, Vector3(0.12, 0.0, 0)]], t))
	ypr(v, "c", trk([[0.0, Vector3(0.0, -0.05, 0)], [0.08, Vector3(0.0, -0.05, 0)], [0.26, Vector3(0.80, 0.05, 0.05)], [BLOCK, Vector3(-0.55, -0.20, 0.0), "x"], [0.51, Vector3(-0.44, -0.12, 0.0)], [CLAMP, Vector3(-0.42, -0.14, 0.0)], [RIP + 0.02, Vector3(0.20, -0.46, 0.14)], [0.88, Vector3(0.14, -0.42, 0.08)], [ELBOW - 0.01, Vector3(0.10, -0.36, 0.02)], [LIMP, Vector3(0.24, 0.10, 0.06)]], t))
	ypr(v, "h", trk([[0.0, Vector3(0.10, -0.05, 0)], [0.26, Vector3(0.0, -0.05, 0)], [BLOCK, Vector3(0.0, -0.10, 0)], [0.52, Vector3(-0.05, 0.02, 0)], [RIP, Vector3(0.12, -0.30, 0.05)], [0.88, Vector3(0.0, 0.05, 0)], [ELBOW - 0.005, Vector3(0.0, 0.02, 0)], [LIMP, Vector3(0.85, 0.12, 0.42)]], t))
	var st := R.ss(0.22, BLOCK - 0.02, t)          # his left foot steps into the blow
	v.fl = Vector3(0.05, -0.12, 0).lerp(Vector3(0.24, -0.14, 0), st) + Vector3(0, 0, 0.07 * sin(PI * st))
	var sb := R.ss(RIP, 0.92, t)
	v.fr = Vector3(-0.12, 0.13, 0).lerp(Vector3(0.06, 0.17, 0), sb) + Vector3(0, 0, 0.05 * sin(PI * sb))
	v.kl = Vector3(1, -0.2, 0)
	v.kr = Vector3(1, 0.3, 0)
	var X: Transform3D = (v.root as Transform3D).affine_inverse()
	V.put_gun(v, X * his_gun(minf(t, AWAY)))
	var fc: Dictionary = V.frames(v).chest
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var open := local(fc, Vector3(0.36, s * 0.20, 0.16 if k == "l" else 0.10), Vector3(0.85, s * 0.2, 0.35), Vector3(0.1, s * 0.6, 0.6), 0.25)
		open.p = X * (open.p as Vector3)
		open.x = X.basis * (open.x as Vector3)
		open.z = X.basis * (open.z as Vector3)
		var a := RIP - (0.06 if k == "l" else 0.01)
		v[k + "h"] = R.mix_item(V.grip(v, "rifle", k), open, R.ss(a, a + 0.12, t))
	v.polel = Vector3(0.1, -0.9, -0.5)
	v.poler = Vector3(-0.2, 0.9, -0.4)
	return v

static func him(t: float) -> Dictionary:
	if t <= LIMP:
		return alive(t)
	if fall.is_empty():
		fall = V.ragdoll(alive(LIMP), {"all": Vector3(0.55, -0.55, 0.1), "crown": Vector3(2.0, -2.6, 0.2), "neck": Vector3(1.5, -1.7, 0.2), "chest": Vector3(1.0, -1.1, 0.1), "sh_l": Vector3(1.4, -0.9, 0), "sh_r": Vector3(0.7, -1.2, 0)}, LEN - LIMP, {"tone": 0.08, "fade": 0.20, "grip": 1.2})
	var v := V.at(fall, t - LIMP)
	v.die = R.ss(1.05, 1.5, t)
	V.put_gun(v, his_gun(t))
	return v

# ---------------------------------------------------------------- Blackline
static func pose(t: float) -> Dictionary:
	var p := body(t, K)
	put_foot(p, "l", foot([[0, 9, FL, -0.04, 0]], [[0.82, 0.0], [ELBOW, -0.10], [1.12, -0.12], [1.30, 0.0]], [[0.80, 0.0], [ELBOW, -0.35], [1.12, -0.40], [1.34, 0.0]], t))
	put_foot(p, "r", foot([[0, 0.74, FR, 0.55, 0.08], [0.95, 1.20, Vector3(0.52, 0.20, 0), 0.12, 0.07], [1.52, 9, FR, 0.55, 0]],
		[[0.40, 0.0], [0.50, 0.0], [0.62, 0.0], [0.74, -0.50], [0.88, 0.10], [0.95, 0.06], [1.00, 0.0], [1.12, 0.0], [1.20, 0.16], [1.40, -0.28], [1.52, -0.18], [1.64, 0.0]], [[0, 0.0]], t))
	legs(p)
	carry(p, t, K)
	var f := R.frames(p)
	# the right arm folds: rifle upright against the chest, elbow in front
	var w := R.ss(0.70, 0.88, t) * (1.0 - R.ss(1.12, 1.44, t))
	if w > 0.0:
		var q := p.duplicate()
		var b := bas(f.chest)
		gun(q, B.bp(f.chest, Vector3(0.200, 0.035, 0.260)), b * Vector3(-0.10, -0.42, 0.90), b * Vector3(0.45, -0.75, -0.30))
		var a := V._b3(p.rd, p.ru).slerp(V._b3(q.rd, q.ru), w)
		var ga: Vector3 = R.grip(p, "rifle", "r").p
		gun(p, ga.lerp(R.grip(q, "rifle", "r").p, w), a.x, a.z)
	reach(p) if t < 0.10 or t > 1.70 else null
	f = R.frames(p)
	var gl := R.grip(p, "rifle", "l")
	var G := his_gun(t)
	var F := B.fx(R._T(), G.origin, G.basis.x, G.basis.z)
	if t < 0.12 or t > 1.70:
		p["lh"] = "rifle"
	else:
		var guard := {"p": Vector3(0.500, -0.235, 1.610), "x": Vector3(-0.05, 0.40, 0.92), "z": Vector3(0.75, -0.62, 0.20), "curl": 0.80}
		var give := {"p": Vector3(0.440, -0.225, 1.590), "x": Vector3(-0.15, 0.42, 0.88), "z": Vector3(0.75, -0.62, 0.20), "curl": 0.6}
		var clamp := local(F, Vector3(0.105, 0.0, 0.050), Vector3(0.25, 0.90, -0.20), Vector3(-0.10, 0.15, 1.0), 0.95)
		var chest_l := local(f.chest, Vector3(0.30, -0.22, 0.12), Vector3(0.6, 0.5, 0.5), Vector3(0.4, -0.8, 0.2), 0.6)
		var ks: Array = [[0.12, gl], [0.30, local(f.chest, Vector3(0.33, -0.16, 0.24), Vector3(0.1, 0.35, 0.9), Vector3(0.6, -0.75, 0.2), 0.7)], [BLOCK, guard, "x"], [0.50, give], [CLAMP, clamp]]
		if t > CLAMP:
			ks = [[AWAY, clamp], [ELBOW, chest_l], [1.22, chest_l], [1.70, gl]]
		p["lh"] = path(ks, t)
		tie(p, "l")
	p.polel = trk([[0.12, p.polel], [0.30, Vector3(0.0, -0.7, -1.0)], [BLOCK, Vector3(0.15, -0.55, -1.0)], [CLAMP, Vector3(-0.2, -0.8, -0.8)], [AWAY, Vector3(-0.7, -0.6, -0.5)], [1.2, Vector3(-0.4, -0.8, -0.7)], [1.66, p.polel]], t)
	var fwd := B.bd(f.chest, Vector3(0.30, 0.90, 0.52))
	p.poler = trk([[0.0, p.poler], [0.20, Vector3(-0.8, 0.8, -0.6)], [0.72, Vector3(-0.8, 0.8, -0.6)], [0.86, Vector3(-0.2, 1.0, -0.1)], [ELBOW - 0.02, fwd], [1.12, fwd], [1.40, Vector3(-0.6, 0.8, -0.7)], [1.70, p.poler]], t)
	return p

static func world(t: float) -> Dictionary: return pose(t)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	haze(S, FR + Vector3(0.05, 0.05, 0), t - 0.76, 0.12, Vector3(-0.2, 0, 0), 0.40)
	haze(S, Vector3(0.62, 0.20, 0), t - 0.95, 0.13, Vector3(0.12, 0, 0), 0.40)

static func props(S: Array, T: Dictionary, t: float) -> void:
	if V.none():
		return
	var v := V.bake(him(t))
	V.put_gun(v, his_gun(t))
	v.wet = [["head", Vector3(0.085, 0.045, 0.060), Vector3(0.9, 0.4, 0), 0.026 * R.ss(ELBOW + 0.01, ELBOW + 0.3, t)]]
	V.build(S, T, v)
	V.hurt(S, T, V.pt(alive(ELBOW), "head", Vector3(0.09, 0.03, 0.06)), Vector3(0.6, -0.8, 0.35), t - ELBOW - 0.005, 0.7, 6)
	V.thud(S, Vector3(D + 0.35, -0.55, 0), t - 1.50, 0.20)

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



# ---------------------------------------------------------------- takedown helpers (copied between the takedown clips)
const CP := Vector3(0.24, -0.16, 0)     # R.combat(): yaw pitch roll of pelvis, chest, head; neck shift; hips
const CC := Vector3(0.36, -0.46, 0)
const CH := Vector3(0.02, -0.20, 0.16)
const CO := Vector3(0.045, 0.060, -0.062)
const PEL := Vector3(-0.055, 0, 0.945)

static func ypr(p: Dictionary, k: String, v: Vector3) -> void:
	p[k + "yaw"] = v.x
	p[k + "pitch"] = v.y
	p[k + "roll"] = v.z

## Everything placed in the world slides back by the ground already covered.
static func to_body(p: Dictionary, g: Vector2) -> Dictionary:
	var v := Vector3(g.x, g.y, 0)
	for k in ["pel", "fl", "fr", "rp"]:
		if p.has(k):
			p[k] -= v
	for k in ["lh", "rh", "knife", "pistol"]:
		if p.has(k) and p[k] is Dictionary:
			p[k] = p[k].duplicate()
			p[k].p -= v
	return p

static func local(F: Dictionary, p: Vector3, x: Vector3, z: Vector3, curl := 0.9) -> Dictionary:   # hand or item given in a frame
	return {"p": B.bp(F, p), "x": B.bd(F, x), "z": B.bd(F, z), "curl": curl}

static func elbow(p: Dictionary, k: String) -> Vector3:
	return B.ik(R.frames(p)["shoulder_" + k], R.grip(R.full(p), p.get(k + "h", "rifle"), k).p, B.UA, B.FA, p["pole" + k])[0]

## Rifle on its sling: w 0 = in front of the eye, 1 = flat across the back, muzzle down to the left. It swings round the right side.
static func stow(p: Dictionary, w: float) -> void:
	R.sight(p, Vector3(1, 0, 0))
	if w <= 0.0:
		return
	var F: Dictionary = R.frames(p).chest
	var C := bas(F)
	var o := B.bp(F, Vector3.ZERO)
	var up := (p.ru as Vector3)
	up = (up - (p.rd as Vector3) * up.dot(p.rd)).normalized()
	var x0: Vector3 = C.inverse() * (p.rd as Vector3)
	var z0: Vector3 = C.inverse() * up
	var b := qt([[0.0, x0, z0], [0.45, Vector3(0.10, 0.22, -1.0), Vector3(0.45, -0.9, 0)], [0.72, Vector3(-0.06, -0.06, -1.0), Vector3(-0.20, -1.0, 0)], [1.0, Vector3(0.0, -0.50, -0.86), Vector3(0.0, -0.86, 0.50)]], w)
	var q: Vector3 = trk([[0.0, C.inverse() * ((p.rp as Vector3) - o)], [0.45, Vector3(0.10, 0.375, 0.36)], [0.72, Vector3(-0.200, 0.345, 0.44)], [1.0, Vector3(-0.186, 0.200, 0.460)]], w)
	p["rp"] = o + C * q
	p["rd"] = C * b.x
	p["ru"] = C * b.z

## The sling strap, for props().
static func sling(S: Array, T: Dictionary, p: Dictionary, w: float) -> void:
	if w <= 0.02:
		return
	var f := R.frames(p, T)
	var q: Array = [B.bp(f.rifle, Vector3(0.05, 0.0, 0.036))]
	for c in [Vector3(-0.02, 0.092, 0.430), Vector3(0.120, 0.030, 0.345), Vector3(0.138, -0.075, 0.150), Vector3(0.030, -0.158, 0.080), Vector3(-0.115, -0.090, 0.060)]:
		q.append(B.bp(f.chest, c))
	q.append(B.bp(f.rifle, Vector3(0.62, 0.0, 0.045)))
	B.cable(R.M.part(S, 6), T, q, 0.0075)

## His slung weapon, fixed to his chest: from where he held it (w 0) to hanging down his front (w 1).
static func vgun(v: Dictionary, held: Transform3D, w: float, sw := 0.0) -> void:
	var F: Dictionary = V.frames(v).chest
	var h := Transform3D(Basis(Vector3(0.08 + sw, -0.42, -0.90).normalized(), Vector3.ZERO, Vector3.ZERO), Vector3(0.190, 0.130, 0.250))
	var x: Vector3 = R._dir(held.basis.x, h.basis.x, w)
	var z: Vector3 = R._dir(held.basis.z, Vector3(0.95, 0.10, 0.05), w)
	var X: Transform3D = (v.get("root", Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var a: Vector3 = B.bp(F, held.origin.lerp(h.origin, w))
	var d: Vector3 = B.bd(F, x)
	d.z = lerpf(d.z, minf(d.z, 0.06), R.ss(0.45, 0.25, a.z))       # on the ground it lies flat
	x = V.fb(F).inverse() * lift(a, d, 0.84, 0.035)
	v.rp = X * a
	v.rd = X.basis * (B.bd(F, x) as Vector3)
	v.ru = X.basis * (B.bd(F, z) as Vector3)

## Direction d turned up just enough that the far end of a stick of length n stays lo above the ground.
static func lift(a: Vector3, d: Vector3, n: float, lo: float) -> Vector3:
	d = d.normalized()
	var s := maxf(d.z, (lo - a.z) / n)
	if s <= d.z:
		return d
	var f := Vector3(d.x, d.y, 0)
	return f.normalized() * sqrt(maxf(0.0, 1.0 - s * s)) + Vector3(0, 0, s)

## Right hand on the grip when the rifle hangs at the right side (half way to the back).
static func flank(p: Dictionary) -> Dictionary:
	var q := R.full(p)
	stow(q, 0.45)
	return R.grip(q, "rifle", "r")

static func gun_local(v: Dictionary) -> Transform3D:     # his rifle in his chest frame
	var F := V.frames(v)
	var C := Transform3D(V.fb(F.chest), B.bp(F.chest, Vector3.ZERO))
	return C.affine_inverse() * V.gun_x(v)

## Smooth path of a hand or item through [[time, {"p","x","z","curl"?}, "x"?], ...].
static func path(ks: Array, t: float) -> Dictionary:
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[-1][0]):
		return ks[-1][1]
	var a: Array = []
	var b: Array = []
	var c: Array = []
	var h: Array = []
	for k: Array in ks:
		var e: Array = ["x"] if k.size() > 2 else []
		a.append([k[0], k[1].p] + e)
		b.append([k[0], k[1].x, k[1].z] + e)
		c.append([k[0], float(k[1].get("curl", 0.9))])
		h.append([k[0], float(k[1].get("hot", 0.0))])
	var q := qt(b, t)
	return {"p": trk(a, t), "x": q.x, "z": q.z, "curl": trk(c, t), "hot": trk(h, t)}

## A free hand never leaves the reach of its arm (the item it holds goes with it).
static var cut := {"l": 0.0, "r": 0.0}        # how far a free hand had to be pulled back into reach
static func tie(p: Dictionary, k: String, mx := 0.600) -> void:
	var f := R.frames(p)
	var h: Dictionary = R.grip(R.full(p), p[k + "h"], k)
	var v: Vector3 = f["shoulder_" + k] - h.p
	if v.length() <= mx:
		return
	v = v.normalized() * (v.length() - mx)
	cut[k] = v.length()
	if p[k + "h"] is String and p.has(p[k + "h"]):
		p[p[k + "h"]] = p[p[k + "h"]].duplicate()
		p[p[k + "h"]].p += v
	elif p[k + "h"] is Dictionary:
		p[k + "h"] = p[k + "h"].duplicate()
		p[k + "h"].p += v
