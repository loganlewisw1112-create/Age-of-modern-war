extends RefCounted
## A silent shot from elsewhere drops the sentry: Blackline lunges, left arm under his back, right hand snatches the falling rifle out of the air, and both are laid down without a sound. Combat to combat, 0.22 m forward.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const LEN := 3.2
const D := 1.44
const E := Vector2(0.22, 0.0)
const SHOT := 0.20
const LIMP := 0.36
const DROP := 0.38
const CATCH := 0.72
const SNATCH := 0.74
const DOWN := 1.86
const LAID := 1.94
static var gun_fall: Array = []

static func info() -> Dictionary:
	return {"title": "Catching the fall", "len": LEN, "loop": false, "cw": 60, "ch": 40, "px": 0.40, "py": 0.68}

static func ground(t: float) -> Vector2:
	return E * float(trk([[0.40, 0.0], [2.70, 1.0]], t))

# ---------------------------------------------------------------- him
static func alive(t: float) -> Dictionary:
	var v := V.stand()
	v.root = V.place(1.20, Vector3(D, 0.02, 0))
	v.pel = trk([[0.0, Vector3(0, 0.004, 0.921)], [SHOT, Vector3(0, 0, 0.920)], [LIMP, Vector3(-0.045, -0.030, 0.885)]], t)
	ypr(v, "p", trk([[SHOT, Vector3.ZERO], [LIMP, Vector3(-0.06, -0.10, 0.05)]], t))
	ypr(v, "c", trk([[0.0, Vector3(-0.03, -0.05, 0)], [SHOT, Vector3(-0.03, -0.04, 0)], [0.27, Vector3(-0.40, 0.18, -0.10)], [LIMP, Vector3(-0.46, 0.20, -0.16)]], t))
	ypr(v, "h", trk([[0.0, Vector3(0.24, -0.04, 0)], [SHOT, Vector3(0.14, -0.04, 0)], [0.29, Vector3(0.05, 0.34, 0.10)], [LIMP, Vector3(0.0, 0.16, 0.18)]], t))
	v.kl = Vector3(1, -0.1, 0)
	v.kr = Vector3(1, 0.1, 0)
	return v

## From the buckle on he is authored, limp: hung by the strap in Blackline's fist, everything else lags and drags.
static func lean(a: float, u: Vector3, roll: float) -> Basis:
	var z := Vector3(0, 0, cos(a)) + u * sin(a)
	var x := Vector3(0, 0, sin(a)) - u * cos(a)
	return V._b3(x + z.cross(x) * roll, z)

static func limp(t: float) -> Dictionary:
	var a0 := V.bake(alive(LIMP))
	for k: String in ["l", "r"]:
		a0[k + "h"] = V.grip(a0, "rifle", k)
	var v := a0.duplicate()
	var az: float = trk([[LIMP, -1.94], [1.1, -1.92], [DOWN, -2.26]], t)
	var u := Vector3(cos(az), sin(az), 0)
	var f := -u
	var rt := Vector3(-f.y, f.x, 0)
	var q: Vector3 = trk([[LIMP, Vector3(0.0, 0.0, 0.885)], [0.54, Vector3(0.03, 0, 0.800)], [CATCH, Vector3(0.07, 0, 0.690)], [0.88, Vector3(0.12, 0, 0.575)], [1.04, Vector3(0.13, 0, 0.600)], [1.45, Vector3(0.22, 0, 0.290)], [1.72, Vector3(0.27, 0, 0.128)], [DOWN, Vector3(0.28, 0, 0.115)]], t)
	v.pel = Vector3(D - 0.03, 0.0, 0) + u * q.x + Vector3(0, 0, q.z)
	var w: Vector3 = trk([[LIMP, Vector3(-0.05, 0.10, 0.12)], [0.54, Vector3(0.12, 0.34, 0.34)], [CATCH, Vector3(0.36, 0.62, 0.80)], [0.88, Vector3(0.56, 0.84, 1.34)], [1.04, Vector3(0.54, 0.78, 1.10)], [1.45, Vector3(1.02, 1.02, 1.34)], [1.72, Vector3(1.46, 1.36, 1.62)], [DOWN, Vector3(1.52, 1.49, 1.58)], [DOWN + 0.14, Vector3(1.52, 1.49, 1.56)]], t)
	var rl: float = trk([[LIMP, 0.0], [0.88, 0.12], [1.45, 0.14], [DOWN, 0.03]], t)
	v.pB = lean(w.x, u, rl * 0.5)
	v.cB = lean(w.y, u, rl)
	v.hB = lean(w.z, u, float(trk([[LIMP, 0.1], [0.92, 0.10], [1.10, -0.18], [1.5, -0.10], [DOWN, -0.62], [2.02, -0.70]], t)))
	v.hoff = Vector3(0, 0, 0.006)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var stand: Vector3 = a0["f" + k] + Vector3(0, 0, V.ANK)
		var laid := Vector3(D - 0.03, 0, 0) + u * 0.28 + f * (0.825 if k == "l" else 0.64) + rt * (-0.17 if k == "l" else 0.26) + Vector3(0, 0, 0.078)
		var g := R.ss(1.08, DOWN - 0.04, t) if k == "l" else R.ss(1.22, DOWN + 0.06, t)
		var an := stand.lerp(laid, g) + Vector3(0, 0, 0.03 * sin(PI * g))
		var roll := R.ss(0.52, 0.9, t) * (1.0 - g) * 0.35 * s        # the ankles give way outwards
		var be := g * (1.25 if k == "l" else 0.55)
		var out := rt * s * (0.10 + 0.55 * g)
		v["f" + k + "B"] = V._b3(f * cos(be) + Vector3(0, 0, sin(be)) + out, Vector3(0, 0, cos(be)) - f * sin(be) + rt * roll)
		v["f" + k] = an - (v["f" + k + "B"] as Basis).z * V.ANK
		var bent := R.ss(0.42, 0.8, t)
		v["k" + k] = f * lerpf(1.0, 0.35, g) + Vector3(0, 0, 0.5 * bent + 0.5 * g) + rt * s * (0.10 + 0.30 * bent + (0.0 if k == "l" else 0.75 * g))
	var F := V.frames(v)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var sh: Vector3 = F["shoulder_" + k]
		var y := (v.cB as Basis).y * s
		var h := minf(0.525, sh.z - 0.045)
		var r := sqrt(maxf(0.0, 0.530 * 0.530 - h * h))
		var side := (Vector3(y.x, y.y, 0).normalized() + f * (0.45 if k == "l" else -0.10)).normalized()
		var sw: float = trk([[0.5, 0.0], [0.66, 0.16], [0.84, -0.10], [1.00, 0.07], [1.16, 0.0]], t)
		var g := {"p": sh + Vector3(0, 0, -h) + side * r + f * sw, "x": (Vector3(0, 0, -h) + side * r + f * sw * 0.5).normalized(), "z": y + Vector3(0, 0, -0.9 * (r / 0.53)), "curl": 0.5}
		if k == "r":
			var lapw := R.ss(0.95, 1.34, t)
			g = R.mix_item(g, local(F.chest, Vector3(0.165, -0.010, 0.075), Vector3(0.15, -0.95, -0.15), Vector3(1.0, 0.1, 0.0), 0.5), lapw)
			y = y.lerp(y * 0.8 - (v.cB as Basis).z * 0.7, lapw)
		var lo := R.ss(DROP, DROP + (0.26 if k == "l" else 0.20), t)
		v[k + "h"] = R.mix_item(a0[k + "h"], g, lo)
		v["pole" + k] = (a0["pole" + k] as Vector3).lerp(y * 0.6 + u * 0.7 + Vector3(0, 0, -0.1), lo)
	return V._mix(a0, v, R.ss(LIMP - 0.01, 0.50, t)) if t < 0.50 else v

## Turn one knee towards `want` by w, starting from where the rig points it by itself, so w = 0 is exactly the rig pose.
static func knee_to(p: Dictionary, k: String, want: Vector3, w: float) -> void:
	if w <= 0.0:
		return
	var f := R.frames(p)
	p["k" + k] = (f["kd_" + k] as Vector3).lerp(want, w)

static func him(t: float) -> Dictionary:
	if t <= LIMP:
		return alive(t)
	var v := limp(t)
	v.die = R.ss(0.5, 1.1, t)
	V.put_gun(v, his_gun(t))
	return v

static func his_gun(t: float) -> Transform3D:
	if gun_fall.is_empty():
		gun_fall = V.toss(V.gun_x(alive(DROP)), Vector3(-1.25, -0.14, 0.60), Vector3(0.9, 1.1, -0.8), 1.0)
	if t < DROP:
		return V.gun_x(alive(t))
	if t < SNATCH:
		return V.at_x(gun_fall, t - DROP)
	var a := V.at_x(gun_fall, SNATCH - DROP)
	var flat := Basis(Vector3(0.52, 0.85, 0.0).normalized(), Vector3(0, 0, -1), Vector3(-0.85, 0.52, 0).normalized())
	if flat.determinant() < 0.0:
		flat.y = -flat.y
	var up := V._b3(Vector3(0.45, 0.88, -0.10), Vector3(-0.15, 0.05, 1.0))
	var p: Vector3 = trk([[SNATCH, a.origin], [0.94, a.origin + Vector3(-0.02, 0.0, -0.10)], [1.12, a.origin + Vector3(-0.04, 0.02, -0.04)], [1.50, Vector3(1.00, 0.08, 0.40)], [LAID, Vector3(1.05, 0.05, 0.034)]], t)
	var q := a.basis.orthonormalized().slerp(up, R.ss(SNATCH, 1.14, t)).slerp(flat, R.ss(1.36, LAID - 0.02, t))
	return Transform3D(q, p)

# ---------------------------------------------------------------- Blackline, in the world
static func world(t: float) -> Dictionary:
	var e := Vector3(E.x, E.y, 0)
	var p := R.combat()
	p.pel = trk([[0.24, PEL], [0.38, Vector3(-0.01, -0.02, 0.870)], [0.56, Vector3(0.32, -0.01, 0.800)], [CATCH, Vector3(0.58, 0.01, 0.750)], [0.96, Vector3(0.63, 0.01, 0.690)], [1.12, Vector3(0.61, 0.01, 0.700)], [1.50, Vector3(0.60, -0.02, 0.540)], [DOWN, Vector3(0.61, -0.02, 0.412)], [LAID, Vector3(0.62, 0.0, 0.412)], [2.12, Vector3(0.59, -0.02, 0.450)],
		[2.34, Vector3(0.46, 0.02, 0.690)], [2.62, PEL + e + Vector3(0.06, 0.01, -0.07)], [2.92, PEL + e]], t)
	ypr(p, "p", trk([[0.24, CP], [0.48, Vector3(-0.25, -0.30, 0)], [CATCH, Vector3(-0.42, -0.34, 0)], [1.5, Vector3(-0.30, -0.42, 0)], [DOWN, Vector3(-0.20, -0.70, 0)], [LAID, Vector3(-0.20, -0.70, 0)], [2.14, Vector3(-0.22, -0.54, 0)], [2.70, CP]], t))
	ypr(p, "c", trk([[0.24, CC], [0.40, Vector3(0.10, -0.55, 0)], [0.56, Vector3(0.02, -0.52, 0)], [CATCH, Vector3(0.02, -0.56, 0)], [0.98, Vector3(0.02, -0.72, 0)], [1.12, Vector3(0.02, -0.62, 0)], [1.50, Vector3(0.0, -0.92, 0.08)], [DOWN, Vector3(-0.04, -1.44, 0.14)], [LAID, Vector3(0.02, -1.46, 0.0)], [2.10, Vector3(0.06, -1.05, 0.05)], [2.34, Vector3(0.40, -0.62, 0)], [2.74, CC]], t))
	ypr(p, "h", trk([[0.0, CH], [0.24, CH], [0.36, Vector3(0.0, -0.10, 0.03)], [CATCH, Vector3(0.0, -0.36, 0)], [1.10, Vector3(-0.10, -0.42, 0)], [1.34, Vector3(-0.12, -0.38, 0)], [1.52, Vector3(0.55, -0.08, 0)], [1.70, Vector3(0.55, -0.08, 0)], [1.88, Vector3(0.05, -0.45, 0)], [2.06, Vector3(-0.60, -0.06, 0)], [2.24, Vector3(-0.55, -0.06, 0)], [2.50, CH]], t))
	p.hoff = trk([[0.24, CO], [0.42, Vector3(0.02, 0.02, -0.02)], [2.40, Vector3(0.02, 0.02, -0.01)], [2.78, CO]], t)
	put_foot(p, "r", foot([[0, 0.36, FR, 0.55, 0.10], [0.70, 2.14, Vector3(0.88, 0.40, 0), 0.30, 0.07], [2.60, 9, FR + e, 0.55, 0]],
		[[0.24, 0.0], [0.36, -0.60], [0.54, 0.10], [0.66, 0.24], [0.78, 0.0], [2.04, 0.0], [2.14, 0.20], [2.36, 0.0], [2.56, -0.30], [2.70, 0.0]], [[0, 0.0]], t))
	put_foot(p, "l", foot([[0, 2.60, FL, -0.04, 0.04], [2.84, 9, FL + e, -0.04, 0]],
		[[0.40, 0.0], [CATCH, -0.62], [1.12, -0.66], [1.60, -0.95], [DOWN, -1.0], [2.12, -0.96], [2.40, -0.30], [2.54, 0.0], [2.60, -0.10], [2.84, 0.0]], [[0.4, 0.0], [CATCH, -0.10], [2.2, -0.10], [2.6, 0.0]], t))
	legs(p)
	var op: float = R.ss(0.5, 0.8, t) * (1.0 - R.ss(2.2, 2.6, t))
	knee_to(p, "r", Vector3(1.0, 0.55, 0.0), op)
	var w: float = trk([[0.24, 0.0], [0.42, 0.45], [0.66, 1.0], [2.08, 1.0], [2.34, 0.45], [2.74, 0.0]], t)
	stow(p, w)
	var f := R.frames(p)
	var v := him(t)
	var fv := V.frames(v)
	var back := local(fv.chest, Vector3(-0.030, 0.118, 0.372), Vector3(0.55, -0.70, -0.35), Vector3(-0.30, 0.45, 0.85), 0.95)
	var hold := local(fv.rifle, Vector3(lerpf(0.300, 0.250, R.ss(1.3, 1.8, t)), -0.005, 0.062), Vector3(0.10, -1.0, -0.35), Vector3(0.0, -0.20, 1.0), 0.92)
	if t < 0.42 or t > 2.34:
		p["rh"] = "rifle"
	else:
		var out := local(f.chest, Vector3(0.40, 0.24, 0.12), Vector3(0.9, 0.0, 0.2), Vector3(0.1, 0.5, 0.9), 0.15)
		var ks: Array = [[0.42, flank(p)], [0.58, out], [SNATCH, hold, "x"]]
		if t > SNATCH:
			ks = [[LAID + 0.04, hold], [2.14, local(f.chest, Vector3(0.34, 0.26, 0.02), Vector3(0.7, 0.0, -0.6), Vector3(0.4, 0.8, 0.4), 0.3)], [2.34, flank(p)]]
		p["rh"] = path(ks, t)
		tie(p, "r")
	var gl := R.grip(R.full(p), "rifle", "l")
	if t < 0.26 or t > 2.72:
		p["lh"] = "rifle"
	else:
		var out := local(f.chest, Vector3(0.36, -0.24, 0.12), Vector3(0.85, 0.2, -0.2), Vector3(-0.1, -0.5, -0.9), 0.15)
		var under := {"p": (back.p as Vector3) + Vector3(-0.15, -0.03, 0.05), "x": Vector3(0.9, 0.1, 0.1), "z": Vector3(-0.2, -0.3, 0.9), "curl": 0.15}
		var ks: Array = [[0.26, gl], [0.46, out], [0.60, under], [CATCH, back, "x"]]
		if t > CATCH:
			ks = [[DOWN, back], [2.02, local(f.chest, Vector3(0.40, -0.20, 0.06), Vector3(0.9, 0.0, -0.4), Vector3(0.0, -0.9, -0.3), 0.25)], [2.36, out], [2.72, gl]]
		p["lh"] = path(ks, t)
		tie(p, "l")
	p.polel = trk([[0.26, p.polel], [0.50, Vector3(-0.3, -0.8, -0.7)], [CATCH, Vector3(-0.3, -0.7, -0.9)], [2.0, Vector3(-0.4, -0.9, -0.1)], [2.66, p.polel]], t)
	p.poler = trk([[0.26, p.poler], [0.42, Vector3(-0.7, 0.8, -0.3)], [0.60, Vector3(-0.4, 0.9, -0.6)], [CATCH, Vector3(-0.3, 0.9, 0.0)], [LAID, Vector3(-0.4, 0.9, 0.2)], [2.34, Vector3(-0.8, 0.8, -0.2)], [2.70, p.poler]], t)
	return p

static func pose(t: float) -> Dictionary:
	return to_body(world(t), ground(t))

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	var o := Vector3(g.x, g.y, 0)
	sling(S, T, pose(t), R.ss(0.26, 0.40, t) * (1.0 - R.ss(2.52, 2.72, t)))
	if V.none():
		return
	var v := V.bake(him(t))
	v.root = Transform3D(Basis.IDENTITY, -o)
	v.wet = [["chest", Vector3(0.142, 0.035, 0.215), Vector3(1, 0, 0), 0.016 * R.ss(SHOT, SHOT + 0.03, t) + 0.034 * R.ss(SHOT + 0.05, 1.6, t)]]
	V.build(S, T, v)
	V.hurt(S, T, V.pt(alive(SHOT + 0.01), "chest", Vector3(0.15, 0.035, 0.215)) - o, Vector3(0.15, 0.9, 0.3), t - SHOT, 0.8, 7)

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
