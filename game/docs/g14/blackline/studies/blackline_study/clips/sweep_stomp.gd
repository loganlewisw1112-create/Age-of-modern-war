extends RefCounted
## Leg sweep and stomp: steps in, drops low, the rear leg scythes both his feet away, he lands flat, the same boot comes up and drives down on his chest and stays there with the muzzle in his face. Combat to combat, 0.24 m forward.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const LEN := 2.8
const D := 1.46
const E := Vector2(0.24, 0.0)
const HIT := 0.46
const STOMP := 1.10
const OFF := 1.90
static var fall: Array = []
static var lie_u: Vector3
static var lie_p: Vector3
const FLAT := 1.04
static var drop: Array = []
static var boot: Vector3
const K := {
	"pel": [[0.0, Vector3.ZERO], [0.12, Vector3(0.03, -0.01, -0.09)], [0.28, Vector3(0.22, -0.05, -0.26)], [HIT, Vector3(0.44, -0.08, -0.335)], [0.58, Vector3(0.44, -0.10, -0.30)], [0.74, Vector3(0.36, -0.11, -0.12)], [0.92, Vector3(0.36, -0.10, 0.025)], [1.02, Vector3(0.46, -0.06, -0.03)], [STOMP, Vector3(0.58, -0.02, -0.16)], [1.18, Vector3(0.60, -0.01, -0.19)], [1.36, Vector3(0.57, -0.02, -0.15)], [1.70, Vector3(0.58, -0.02, -0.16)], [OFF, Vector3(0.46, -0.06, -0.09)], [2.14, Vector3(0.28, -0.03, -0.07)], [2.50, Vector3(0.24, 0, 0)]],
	"pr": [[0.0, Vector3.ZERO], [0.24, Vector3(0.34, -0.06, 0.10)], [HIT, Vector3(-0.30, -0.04, 0.12), "x"], [0.58, Vector3(-0.78, -0.04, 0.06)], [0.78, Vector3(-0.48, 0.06, -0.06)], [0.94, Vector3(-0.30, 0.12, -0.10)], [STOMP, Vector3(-0.14, -0.10, 0.02), "x"], [1.70, Vector3(-0.14, -0.10, 0.02)], [2.10, Vector3.ZERO]],
	"cr": [[0.0, Vector3.ZERO], [0.22, Vector3(0.20, -0.16, 0.04)], [HIT, Vector3(0.05, -0.22, -0.10)], [0.60, Vector3(-0.22, -0.18, -0.12)], [0.80, Vector3(0.0, 0.05, -0.02)], [0.95, Vector3(0.05, 0.12, 0.0)], [STOMP + 0.02, Vector3(0.12, -0.34, 0.04), "x"], [1.24, Vector3(0.14, -0.40, 0.05)], [1.70, Vector3(0.14, -0.38, 0.05)], [2.14, Vector3(0.0, -0.05, 0.0)], [2.50, Vector3.ZERO]],
	"hr": [[0.0, Vector3.ZERO], [0.14, Vector3(0.0, 0.05, -0.16)], [HIT, Vector3(0.0, -0.05, -0.10)], [0.66, Vector3(0.10, -0.20, -0.10)], [0.94, Vector3(0.22, -0.50, -0.08)], [STOMP, Vector3(0.24, -0.62, -0.10)], [1.30, Vector3(0.26, -0.70, 0.0)], [1.74, Vector3(0.26, -0.70, 0.0)], [2.00, Vector3(0.24, -0.55, 0.0)], [2.44, Vector3.ZERO]],
	"ho": [[0.0, Vector3.ZERO], [0.14, Vector3(-0.030, -0.050, 0.045)], [1.10, Vector3(-0.030, -0.050, 0.045)], [1.40, Vector3.ZERO]],
	"cf": 0.80,
	"ew": [[0.0, 1.0], [0.15, 0.0], [1.98, 0.0], [2.40, 1.0]],
	"gh": [[0.0, Vector3.ZERO], [0.16, Vector3(-0.12, 0.10, -0.12)], [HIT, Vector3(-0.06, 0.12, -0.13)], [0.94, Vector3(-0.10, 0.10, -0.08)], [1.20, Vector3(-0.10, 0.08, -0.12)], [2.40, Vector3.ZERO]],
	"gr": [[0.0, Vector3.ZERO], [0.17, Vector3(0, -0.40, -0.32)], [HIT, Vector3(0, -0.46, -0.30)], [0.94, Vector3(0, -0.42, -0.36)], [1.16, Vector3(0, 0.10, -0.10)], [2.40, Vector3.ZERO]],
}

static func info() -> Dictionary:
	return {"title": "Sweep and stomp", "len": LEN, "loop": false, "cw": 60, "ch": 40, "px": 0.38, "py": 0.68}

static func ground(t: float) -> Vector2:
	return E * float(trk([[0.10, 0.0], [2.40, 1.0]], t))

# ---------------------------------------------------------------- him
static func alive(t: float) -> Dictionary:
	var v := V.stand()
	v.root = V.place(PI, Vector3(D, 0.02, 0))
	v.pel = trk([[0.0, Vector3(0, 0, 0.920)], [0.20, Vector3(0, 0, 0.918)], [0.34, Vector3(-0.030, 0, 0.880)], [HIT, Vector3(-0.045, 0, 0.870)]], t)
	ypr(v, "c", trk([[0.0, Vector3(0.0, -0.05, 0)], [0.20, Vector3(0.0, -0.05, 0)], [0.34, Vector3(0.05, 0.06, 0)], [HIT, Vector3(0.04, 0.08, 0)]], t))
	ypr(v, "h", trk([[0.0, Vector3(0.22, -0.05, 0)], [0.14, Vector3(0.20, -0.05, 0)], [0.26, Vector3(0.0, 0.0, 0)], [HIT, Vector3(0.0, -0.32, 0)]], t))
	v.kl = Vector3(1, -0.15, 0)
	v.kr = Vector3(1, 0.15, 0)
	return v

static func sim() -> void:
	fall = V.ragdoll(alive(HIT), {"all": Vector3(-0.05, 0.10, 0.25), "an_l": Vector3(-0.35, -3.9, 0.9), "an_r": Vector3(-0.35, -3.9, 0.9), "toe_l": Vector3(-0.35, -4.0, 0.9), "toe_r": Vector3(-0.35, -4.0, 0.9), "kn_l": Vector3(-0.2, -2.3, 0.7), "kn_r": Vector3(-0.2, -2.3, 0.7),
		"crown": Vector3(0.50, 1.05, 0.0), "neck": Vector3(0.45, 0.90, 0.0), "chest": Vector3(0.38, 0.65, 0.05), "sh_l": Vector3(0.40, 0.75, 0), "sh_r": Vector3(0.40, 0.75, 0)}, FLAT - HIT + 0.2, {"tone": 0.16, "fade": 0.5, "grip": 0.7})
	var p1 := V.at(fall, FLAT - HIT)
	var ax: Vector3 = V.pt(p1, "chest", V.NECK) - (p1.pel as Vector3)
	lie_u = Vector3(ax.x, ax.y, 0).normalized()
	lie_p = Vector3(p1.pel.x, p1.pel.y, 0)
	boot = V.pt(supine(STOMP - 0.001), "chest", Vector3(0.150, 0, 0.17))
	drop = V.toss(V.gun_x(alive(HIT + 0.04)), Vector3(0.5, 1.3, 1.1), Vector3(-2.0, 1.4, 3.0), LEN)

## Flat on his back; the boot folds him around it, his hands claw at it, then he goes slack.
static func supine(t: float) -> Dictionary:
	var u := lie_u
	var f := -u
	var rt := Vector3(-f.y, f.x, 0)
	var d := t - STOMP
	var jolt := R.ss(0.0, 0.09, d) * (1.0 - R.ss(0.10, 0.36, d))
	var lag := R.ss(0.03, 0.15, d) * (1.0 - R.ss(0.16, 0.44, d))
	var press := R.ss(0.0, 0.05, d) * (1.0 - R.ss(OFF - STOMP - 0.04, OFF - STOMP + 0.16, d))
	var claw := R.ss(0.12, 0.30, d) * (1.0 - R.ss(0.50, 0.70, d))
	var slack := R.ss(0.46, 0.72, d)
	var v := V.full({"rifle": false})
	v.pel = lie_p + Vector3(0, 0, 0.115 + 0.030 * jolt)
	v.pB = V._b3(Vector3(0, 0, 1) - f * (0.05 + 0.22 * jolt), u)
	v.cB = V._b3(Vector3(0, 0, 1) - u * (0.05 + 0.10 * jolt + 0.05 * press), u)
	var sq := sin(26.0 * d) * claw * 0.05
	v.hB = V._b3(Vector3(0, 0, 1) - u * (0.15 + 0.75 * lag + 0.35 * claw) + rt * (0.75 * slack + sq), u + Vector3(0, 0, 0.10 + 0.60 * lag + 0.28 * claw))
	v.hoff = Vector3(0, 0, 0.004)
	var F := V.frames(v)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var hip: Vector3 = F["hip_" + k]
		var len := (0.815 if k == "l" else 0.62) - 0.20 * lag - (0.06 if k == "l" else 0.0) * claw
		var an := Vector3(hip.x, hip.y, 0) + f * len + rt * s * (0.10 if k == "l" else 0.20) + Vector3(0, 0, 0.078 + (0.26 if k == "l" else 0.20) * lag)
		var be: float = 1.15 if k == "l" else 0.60
		v["f" + k + "B"] = V._b3(f * cos(be) + Vector3(0, 0, sin(be)) + rt * s * (0.35 + 0.35 * slack), Vector3(0, 0, cos(be)) - f * sin(be))
		v["f" + k] = an - (v["f" + k + "B"] as Basis).z * V.ANK
		v["k" + k] = Vector3(0, 0, 1) + rt * s * (0.12 + (0.0 if k == "l" else 0.85 * slack))
		var sh: Vector3 = F["shoulder_" + k]
		var fall_dir := (rt * s * 0.80 + (f * 0.55 if k == "l" else u * 0.45)).normalized()
		var rest := {"p": Vector3(sh.x, sh.y, 0.045 + 0.16 * lag) + fall_dir * (0.50 - 0.05 * lag), "x": fall_dir, "z": Vector3(0, 0, -1), "curl": 0.5}
		var grab := {"p": boot + Vector3(-0.055, 0, 0.085) + rt * s * 0.070 + f * 0.02 + Vector3(0, 0, 0.02 * s + sq), "x": (Vector3(0, 0, 0.55) - rt * s * 0.35 - f * 0.1).normalized(), "z": rt * s, "curl": 0.85}
		v[k + "h"] = R.mix_item(rest, grab, claw)
		v["pole" + k] = rt * s + Vector3(0, 0, 0.1) + f * 0.3
	return v

## Turn one knee towards `want` by w, starting from where the rig points it by itself, so w = 0 is exactly the rig pose.
static func knee_to(p: Dictionary, k: String, want: Vector3, w: float) -> void:
	if w <= 0.0:
		return
	var f := R.frames(p)
	p["k" + k] = (f["kd_" + k] as Vector3).lerp(want, w)

static func him(t: float) -> Dictionary:
	if t <= HIT:
		return alive(t)
	if fall.is_empty():
		sim()
	var w := R.ss(0.90, STOMP - 0.005, t)
	var v := supine(t) if w >= 1.0 else V._mix(V.at(fall, minf(t, FLAT + 0.15) - HIT), supine(t), w) if w > 0.0 else V.at(fall, t - HIT)
	v.die = R.ss(1.6, 1.9, t)
	V.put_gun(v, his_gun(t))
	return v

static func his_gun(t: float) -> Transform3D:
	if t <= HIT + 0.04:
		return V.gun_x(alive(t))
	if drop.is_empty():
		sim()
	return V.at_x(drop, t - HIT - 0.04)

# ---------------------------------------------------------------- Blackline
static func leg(t: float) -> Array:           # right boot: [sole point, yaw, pitch]
	var e := Vector3(E.x, E.y, 0)
	if fall.is_empty():
		sim()
	var top := boot + Vector3(-0.055, 0.0, 0.006)
	var down := top + Vector3(0.0, 0, -0.030)
	var p: Vector3 = trk([[0.24, roll_sole(FR, 0.55, 0.55, -0.45)], [0.34, Vector3(0.16, 0.66, 0.085)], [0.41, Vector3(0.92, 0.66, 0.055)], [HIT, Vector3(D - 0.12, 0.27, 0.050)], [0.53, Vector3(D - 0.16, -0.32, 0.075)], [0.61, Vector3(0.98, -0.62, 0.150)], [0.74, Vector3(0.66, -0.30, 0.42)], [0.92, Vector3(0.80, 0.02, 0.74)], [0.99, Vector3(0.94, 0.06, 0.72)], [STOMP, top, "x"], [1.15, down], [OFF - 0.06, down], [2.02, Vector3(0.62, 0.20, 0.30)], [2.28, FR + e]], t)
	var a: Vector3 = trk([[0.24, Vector3(0.55, -0.45, 0)], [0.34, Vector3(0.80, -0.10, 0)], [0.42, Vector3(0.55, 0.05, 0)], [HIT, Vector3(0.10, 0.06, 0)], [0.53, Vector3(-0.60, 0.05, 0)], [0.62, Vector3(-0.95, 0.0, 0)], [0.76, Vector3(-0.30, -0.25, 0)], [0.94, Vector3(0.12, 0.30, 0)], [STOMP, Vector3(0.16, 0.05, 0)], [OFF - 0.06, Vector3(0.16, 0.03, 0)], [2.02, Vector3(0.40, -0.25, 0)], [2.22, Vector3(0.55, -0.12, 0)], [2.28, Vector3(0.55, 0.0, 0)]], t)
	return [p, a.x, a.y]

static func world(t: float) -> Dictionary:
	var e := Vector3(E.x, E.y, 0)
	var p := body(t, K)
	put_foot(p, "l", foot([[0, 0.09, FL, -0.04, 0.05], [0.25, 9, FL + e, -0.04, 0]],
		[[0.08, 0.0], [0.16, 0.14], [0.25, 0.10], [0.30, 0.0], [0.36, -0.06], [0.60, -0.10], [0.80, -0.04], [0.95, 0.0], [STOMP, -0.30], [1.70, -0.30], [2.05, 0.0]], [[0.26, 0.0], [HIT, -0.25], [0.60, -0.55], [0.95, -0.32], [STOMP, -0.10], [2.0, 0.0]], t))
	if t < 0.24 or t > 2.28:
		put_foot(p, "r", foot([[0, 1.0, FR, 0.55, 0], [1.4, 9, FR + e, 0.55, 0]], [[0.10, 0.0], [0.24, -0.45], [0.5, 0.0]], [[0, 0.0]], t))
	else:
		var l := leg(t)
		p.fr = l[0]
		p.fryaw = l[1]
		p.frpitch = l[2]
		p.cr = ""
	knee_to(p, "l", Vector3(1.0, -0.70, 0), R.ss(0.2, 0.45, t) * (1.0 - R.ss(0.7, 0.95, t)))
	var kr: Vector3 = trk([[0.24, Vector3(0.85, 0.5, 0.0)], [HIT, Vector3(0.7, 0.45, 0.55)], [0.62, Vector3(0.7, 0.10, 0.6)], [0.92, Vector3(1.0, 0.15, 0.4)], [STOMP, Vector3(1.0, 0.22, 0.5)], [OFF, Vector3(1.0, 0.25, 0.4)], [2.3, Vector3(0.85, 0.5, 0.0)]], t)
	knee_to(p, "r", kr, R.ss(0.14, 0.34, t) * (1.0 - R.ss(2.0, 2.4, t)))
	legs(p)
	carry(p, t, K)
	# muzzle on his face while the boot holds him
	var w := R.ss(1.08, 1.34, t) * (1.0 - R.ss(1.86, 2.36, t))
	if w > 0.0:
		var q := p.duplicate()
		var eye: Vector3 = R.frames(p).head.pos
		R.sight(q, (V.pt(him(maxf(t, STOMP + 0.2)), "head", Vector3(0.05, 0, 0.09)) - eye).normalized())
		p.rp = (p.rp as Vector3).lerp(q.rp, w)
		p.rd = (p.rd as Vector3).lerp(q.rd, w).normalized()
		p.ru = (p.ru as Vector3).lerp(q.ru, w).normalized()
	p.poler = trk([[0.0, p.poler], [0.18, Vector3(-0.7, 0.8, -0.6)], [1.10, Vector3(-0.7, 0.8, -0.6)], [1.40, p.poler]], t)
	reach(p)
	return p

static func pose(t: float) -> Dictionary: return to_body(world(t), ground(t))

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	var g := ground(t)
	var o := Vector3(g.x, g.y, 0)
	haze(S, Vector3(0.55, 0.70, 0) - o, t - 0.34, 0.14, Vector3(0.6, -0.1, 0), 0.40)
	haze(S, Vector3(D - 0.1, 0.0, 0) - o, t - 0.47, 0.18, Vector3(0.0, -0.7, 0), 0.50)
	if not V.none():
		V.thud(S, Vector3(D + 0.05, 0.25, 0) - o, t - 0.94, 0.26)
		V.thud(S, Vector3(D - 0.05, 0.25, 0) - o, t - STOMP, 0.24)

static func props(S: Array, T: Dictionary, t: float) -> void:
	if V.none():
		return
	var g := ground(t)
	var v := V.bake(him(t))
	V.put_gun(v, his_gun(t))
	v.root = Transform3D(Basis.IDENTITY, -Vector3(g.x, g.y, 0))
	v.wet = [["head", V.MOUTH + Vector3(0.0, 0.01, -0.02), Vector3(1, 0, 0), 0.020 * R.ss(STOMP + 0.02, STOMP + 0.25, t)]]
	V.build(S, T, v)
	if t > STOMP:
		V.hurt(S, T, V.pt(him(STOMP + 0.05), "head", V.MOUTH) - Vector3(g.x, g.y, 0), Vector3(0.1, 0.1, 1.0), t - STOMP - 0.05, 0.5, 3)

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
