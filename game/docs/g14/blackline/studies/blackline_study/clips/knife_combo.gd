extends RefCounted
## Knife combination: left hand draws, slash across the arms, reverse slash at the throat, one thrust up under the plate, twist, rip out. Rifle stays in the right hand. Combat to combat, no travel.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const LEN := 2.5
const D := 1.30
const CUT1 := 0.42
const CUT2 := 0.64
const STAB := 0.92
const LIMP := 1.08
const GRAB := 0.14
const FREE := 1.56
static var fall: Array = []
static var drop: Array = []
const K := {
	"pel": [[0.0, Vector3.ZERO], [0.14, Vector3(-0.02, -0.015, -0.055)], [0.28, Vector3(-0.045, -0.02, -0.075)], [0.42, Vector3(0.18, -0.01, -0.075)], [0.56, Vector3(0.24, 0.02, -0.075)], [0.66, Vector3(0.27, -0.02, -0.065)], [0.80, Vector3(0.17, -0.02, -0.120)], [0.93, Vector3(0.32, -0.02, -0.100)], [1.02, Vector3(0.335, -0.02, -0.090)], [1.18, Vector3(0.20, -0.02, -0.080)], [1.42, Vector3(0.0, -0.01, -0.050)], [1.95, Vector3.ZERO]],
	"pr": [[0.0, Vector3.ZERO], [0.28, Vector3(-0.40, -0.05, -0.04)], [0.45, Vector3(0.16, -0.05, 0.0)], [0.55, Vector3(0.24, -0.05, 0.0)], [0.68, Vector3(-0.02, -0.05, 0.0)], [0.80, Vector3(-0.22, -0.08, 0.0)], [0.94, Vector3(0.32, -0.08, 0.0)], [1.04, Vector3(0.34, -0.08, 0.0)], [1.20, Vector3(-0.05, -0.04, 0.0)], [1.42, Vector3(-0.20, -0.03, -0.03)], [1.80, Vector3.ZERO]],
	"cr": [[0.0, Vector3.ZERO], [0.15, Vector3(-0.40, -0.02, -0.14)], [0.28, Vector3(-0.72, 0.04, -0.08)], [0.45, Vector3(0.40, -0.10, 0.06), "x"], [0.54, Vector3(0.52, -0.12, 0.08)], [0.68, Vector3(0.02, -0.06, -0.02)], [0.80, Vector3(-0.42, -0.14, -0.08)], [STAB, Vector3(0.62, -0.22, 0.04), "x"], [1.02, Vector3(0.70, -0.20, 0.06)], [1.18, Vector3(-0.10, -0.04, -0.04)], [1.42, Vector3(-0.40, -0.02, -0.14)], [1.88, Vector3.ZERO]],
	"hr": [[0.0, Vector3.ZERO], [0.14, Vector3(0.0, 0.05, -0.16)], [0.80, Vector3(0.0, 0.02, -0.16)], [0.94, Vector3(0.0, -0.06, -0.18)], [1.10, Vector3(0.0, -0.05, -0.22)], [1.34, Vector3(0.0, -0.22, -0.18)], [1.60, Vector3(0.0, -0.10, -0.10)], [1.90, Vector3.ZERO]],
	"ho": [[0.0, Vector3.ZERO], [0.14, Vector3(-0.030, -0.050, 0.045)], [1.58, Vector3(-0.030, -0.050, 0.045)], [1.86, Vector3.ZERO]],
	"cf": 0.65,
	"ew": [[0.0, 1.0], [0.16, 0.0], [1.54, 0.0], [1.86, 1.0]],
	"gh": [[0.0, Vector3.ZERO], [0.17, Vector3(-0.14, 0.13, -0.15)], [0.33, Vector3(-0.14, 0.14, -0.17)], [0.45, Vector3(-0.22, 0.12, -0.18)], [0.68, Vector3(-0.18, 0.13, -0.17)], [STAB, Vector3(-0.22, 0.11, -0.18)], [1.05, Vector3(-0.22, 0.11, -0.18)], [1.48, Vector3(-0.13, 0.13, -0.15)], [1.88, Vector3.ZERO]],
	"gr": [[0.0, Vector3.ZERO], [0.17, Vector3(0, -0.42, 0.42)], [0.30, Vector3(0, -0.58, 0.62)], [0.45, Vector3(0, -0.74, 0.10)], [0.68, Vector3(0, -0.70, 0.30)], [STAB, Vector3(0, -0.76, 0.0)], [1.05, Vector3(0, -0.76, 0.0)], [1.48, Vector3(0, -0.42, 0.40)], [1.70, Vector3(0, -0.14, 0.08)], [1.88, Vector3.ZERO]],
}
const KP := [[0.18, Vector3(0.00, -0.38, 1.12)], [0.28, Vector3(0.18, -0.52, 1.34)], [CUT1, Vector3(0.88, -0.12, 1.25), "x"], [0.48, Vector3(0.82, 0.13, 1.17)], [0.55, Vector3(0.78, 0.17, 1.34)], [CUT2, Vector3(1.02, -0.05, 1.50), "x"], [0.70, Vector3(0.86, -0.36, 1.50)], [0.80, Vector3(0.44, -0.42, 1.16)], [STAB, Vector3(1.02, -0.06, 1.13), "x"], [1.00, Vector3(1.05, -0.05, 1.165)], [1.08, Vector3(0.90, -0.10, 1.20)], [1.18, Vector3(0.52, -0.46, 1.30)], [1.34, Vector3(0.10, -0.42, 1.14)]]

static func info() -> Dictionary:
	return {"title": "Knife combination", "len": LEN, "loop": false, "cw": 58, "ch": 40, "px": 0.40, "py": 0.68}

static func ground(_t: float) -> Vector2: return Vector2.ZERO

static func blade(p: Dictionary, t: float) -> Dictionary:
	var s := R.sheathed(p)
	var out: float = trk([[GRAB, 0.0], [0.23, 0.25], [1.38, 0.25], [1.54, 0.0]], t)
	var o := R.item((s.p as Vector3) - (s.x as Vector3) * out, s.x, s.z)
	var b := qt([[0.18, Vector3(0.80, -0.30, -0.35), Vector3(0.35, 0, 0.85)], [0.28, Vector3(0.62, -0.62, 0.45), Vector3(-0.2, -0.75, -0.5)], [CUT1, Vector3(1.0, 0.0, -0.02), Vector3(0, -1, 0.1)], [0.48, Vector3(0.58, 0.80, -0.12), Vector3(0.7, -0.6, 0.1)], [0.55, Vector3(0.72, 0.68, 0.10), Vector3(-0.5, 0.6, 0.4)],
		[CUT2, Vector3(1.0, 0.0, 0.04), Vector3(0, 0.95, 0.3)], [0.70, Vector3(0.50, -0.86, 0.06), Vector3(0.7, 0.5, 0.5)], [0.80, Vector3(0.96, 0.16, 0.05), Vector3(0, 0, 1)], [STAB, Vector3(0.94, 0.05, 0.32), Vector3(-0.32, -0.1, 0.94)], [1.00, Vector3(0.93, 0.06, 0.34), Vector3(0.0, -0.99, 0.10)], [1.10, Vector3(0.90, -0.15, 0.36), Vector3(-0.2, -0.8, 0.4)], [1.20, Vector3(0.62, -0.70, 0.30), Vector3(0.0, -0.4, 0.9)], [1.36, Vector3(0.80, -0.20, -0.45), Vector3(0.45, 0, 0.85)]], t)
	var free := R.item(trk(KP, t), b.x, b.z)
	var w := R.ss(0.18, 0.29, t) * (1.0 - R.ss(1.24, 1.38, t))
	var k := R.mix_item(o, free, w)
	k["hot"] = R.ss(0.20, 0.34, t) * (1.0 - R.ss(1.24, 1.5, t))
	return k

# ---------------------------------------------------------------- him
static func alive(t: float) -> Dictionary:
	var v := V.stand()
	v.root = V.place(PI, Vector3(D, 0, 0))
	v.pel = trk([[0.0, Vector3(0, 0, 0.920)], [0.22, Vector3(0.0, 0, 0.918)], [0.40, Vector3(-0.030, 0, 0.900)], [0.50, Vector3(-0.055, -0.02, 0.890)], [0.66, Vector3(-0.075, 0.01, 0.895)], [0.86, Vector3(-0.055, 0.0, 0.865)], [STAB + 0.03, Vector3(-0.120, 0.0, 0.900)], [1.01, Vector3(-0.115, 0.0, 0.880)], [LIMP, Vector3(-0.060, 0.0, 0.840)]], t)
	ypr(v, "p", trk([[0.2, Vector3.ZERO], [0.40, Vector3(0.05, 0.05, 0)], [0.50, Vector3(-0.15, 0.06, 0)], [0.68, Vector3(0.10, 0.08, 0)], [0.90, Vector3(0.0, -0.05, 0)], [STAB + 0.04, Vector3(0.0, -0.26, 0)], [LIMP, Vector3(0.0, -0.14, 0)]], t))
	ypr(v, "c", trk([[0.0, Vector3(0.0, -0.05, 0)], [0.22, Vector3(0.0, -0.04, 0)], [0.40, Vector3(0.08, 0.10, 0)], [0.49, Vector3(-0.42, 0.02, -0.06)], [CUT2 - 0.02, Vector3(-0.24, 0.02, 0)], [0.71, Vector3(0.26, 0.20, 0.06)], [0.88, Vector3(0.08, -0.06, 0)], [STAB + 0.03, Vector3(-0.06, -0.52, 0.02)], [1.02, Vector3(-0.10, -0.48, 0.02)], [LIMP, Vector3(0.05, -0.34, 0.04)]], t))
	ypr(v, "h", trk([[0.0, Vector3(0.25, -0.05, 0)], [0.18, Vector3(0.22, -0.05, 0)], [0.32, Vector3(0.0, 0.0, 0)], [0.50, Vector3(-0.15, -0.22, -0.05)], [CUT2 - 0.01, Vector3(-0.05, 0.0, 0)], [0.72, Vector3(0.50, 0.42, 0.12)], [0.88, Vector3(0.12, 0.10, 0.05)], [STAB + 0.05, Vector3(0.0, 0.16, 0)], [1.02, Vector3(0.0, 0.0, 0)], [LIMP, Vector3(0.05, -0.30, 0.05)]], t))
	var back := R.ss(0.44, 0.62, t)
	v.fl = Vector3(0.05, -0.12, 0)
	v.fr = Vector3(-0.05, 0.12, 0).lerp(Vector3(-0.30, 0.17, 0), back) + Vector3(0, 0, 0.07 * sin(PI * back))
	v.kl = Vector3(1, -0.15, 0)
	v.kr = Vector3(1, 0.25, 0)
	var X: Transform3D = (v.root as Transform3D).affine_inverse()
	var fv := V.frames(v)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		# the first cut throws both arms aside, the second brings them up to his throat
		var flung := local(fv.chest, Vector3(0.34, -0.30 if k == "l" else -0.02, 0.10), Vector3(0.7, -0.6, 0.2), Vector3(0.2, -0.4, 0.9), 0.35)
		var throat := local(fv.chest, Vector3(0.105, s * 0.030, 0.375 - (0.045 if k == "r" else 0.0)), Vector3(0.30, -s * 0.85, 0.45), Vector3(0.90, s * 0.25, -0.25), 0.75)
		for h: Dictionary in [flung, throat]:
			h.p = X * (h.p as Vector3)
			h.x = X.basis * (h.x as Vector3)
			h.z = X.basis * (h.z as Vector3)
		var a := R.mix_item(V.grip(v, "rifle", k), flung, R.ss(CUT1 - 0.005, 0.50, t))
		v[k + "h"] = R.mix_item(a, throat, R.ss(CUT2 + 0.01, 0.80 + (0.05 if k == "r" else 0.0), t))
	v.polel = Vector3(0.1, -0.8, -0.8)
	v.poler = Vector3(0.1, 0.8, -0.8)
	return v

static func him(t: float) -> Dictionary:
	if t <= LIMP:
		return alive(t)
	if fall.is_empty():
		var f0 := V.frames(alive(LIMP))
		var plant := func(d: float) -> Dictionary: return {"an_l": f0.ankle_l} if d < 0.45 else {}      # the front boot stays under him until he is down
		fall = V.ragdoll(alive(LIMP), {"all": Vector3(0.15, -0.05, 0.0), "crown": Vector3(0.95, -0.30, 0), "chest": Vector3(0.65, -0.22, 0), "neck": Vector3(0.80, -0.26, 0)}, LEN - LIMP, {"tone": 0.12, "fade": 0.22, "grip": 1.0, "pin": plant})
	var v := V.at(fall, t - LIMP)
	v.die = R.ss(1.1, 1.7, t)
	V.put_gun(v, his_gun(t))
	return v

static func his_gun(t: float) -> Transform3D:      # struck out of his hands by the first cut
	var h := alive(minf(t, CUT1 + 0.01))
	if t <= CUT1 + 0.01:
		return V.gun_x(h)
	if drop.is_empty():
		drop = V.toss(V.gun_x(h), Vector3(0.75, 1.75, 0.8), Vector3(-1.2, 1.0, 4.6), LEN)
	return V.at_x(drop, t - CUT1 - 0.01)

# ---------------------------------------------------------------- Blackline
static func pose(t: float) -> Dictionary:
	var p := body(t, K)
	put_foot(p, "l", foot([[0, 0.27, FL, -0.04, 0.05], [0.40, 1.16, FL + Vector3(0.27, -0.02, 0), -0.02, 0.05], [1.34, 9, FL, -0.04, 0]],
		[[0.26, 0.0], [0.33, 0.16], [0.40, 0.12], [0.45, 0.0], [1.08, 0.0], [1.16, -0.22], [1.27, -0.08], [1.34, 0.0]], [[0, 0.0]], t))
	put_foot(p, "r", foot([[0, 9, FR, 0.55, 0]], [[0.26, 0.0], [0.45, -0.60], [0.56, -0.62], [0.80, -0.42], [0.94, -0.84], [1.06, -0.84], [1.36, 0.0]], [[0.26, 0.0], [0.46, 0.15], [0.70, 0.05], [0.94, 0.18], [1.06, 0.18], [1.36, 0.0]], t))
	legs(p)
	carry(p, t, K)
	if t >= GRAB and t <= FREE:
		p["knife"] = blade(p, t)
	var w: float = trk([[0.0, 0.0], [GRAB, 1.0], [FREE, 1.0], [1.84, 0.0]], t)
	if w >= 1.0:
		p["lh"] = "knife"
		for n in 4:
			var v: Vector3 = (R.frames(p).shoulder_l as Vector3) - (R.grip(p, "knife", "l").p as Vector3)
			if v.length() > 0.597:
				cut["l"] = maxf(cut.l, v.length() - 0.597)
				p.knife.p += v.normalized() * (v.length() - 0.597)
	elif w > 0.0:
		var h := R.mix_item(R.grip(p, "rifle", "l"), R.grip(p, "knife", "l"), w)
		h.p += Vector3(0.0, -0.13, 0.02) * sin(PI * w)
		h["curl"] = lerpf(0.85, 1.0, w) - 0.65 * sin(PI * w)
		p["lh"] = h
	p.polel = trk([[0.0, p.polel], [0.15, Vector3(-0.8, -0.75, -0.55)], [0.28, Vector3(-0.7, -0.7, -0.6)], [CUT1, Vector3(-0.1, -0.9, -0.5)], [0.55, Vector3(-0.1, -0.9, -0.6)], [0.70, Vector3(-0.5, -0.7, -0.7)], [0.80, Vector3(-0.8, -0.5, -0.6)], [STAB, Vector3(-0.2, -0.6, -0.95)], [1.05, Vector3(-0.2, -0.7, -0.8)], [1.36, Vector3(-0.8, -0.75, -0.55)], [1.58, Vector3(-0.8, -0.75, -0.55)], [1.84, p.polel]], t)
	p.poler = trk([[0.0, p.poler], [0.18, Vector3(-0.8, 0.8, -0.6)], [1.56, Vector3(-0.8, 0.8, -0.6)], [1.86, p.poler]], t)
	reach(p)
	return p

static func world(t: float) -> Dictionary: return pose(t)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	haze(S, FL + Vector3(0.32, -0.02, 0), t - 0.40, 0.13, Vector3(0.10, 0, 0), 0.40)
	haze(S, FR + Vector3(0.05, 0.05, 0), t - 0.30, 0.11, Vector3(-0.15, 0, 0), 0.35)

static func props(S: Array, T: Dictionary, t: float) -> void:
	if V.none():
		return
	var v := V.bake(him(t))
	V.put_gun(v, his_gun(t))
	v.wet = [["chest", Vector3(0.070, 0.01, 0.392), Vector3(1, 0, 0.1), 0.030 * R.ss(CUT2, CUT2 + 0.05, t) + 0.016 * R.ss(0.8, 1.6, t)], ["chest", Vector3(0.135, 0.01, 0.035), Vector3(1, 0, -0.1), 0.022 * R.ss(STAB, STAB + 0.05, t) + 0.032 * R.ss(1.0, 1.8, t)]]
	V.build(S, T, v)
	V.hurt(S, T, V.pt(alive(CUT2 + 0.01), "chest", Vector3(0.075, 0.0, 0.395)), Vector3(-0.35, -0.9, 0.25), t - CUT2 - 0.01, 0.8, 5)
	V.hurt(S, T, V.pt(alive(1.03), "chest", Vector3(0.14, 0.0, 0.04)), Vector3(-0.8, -0.5, 0.1), t - 1.03, 0.6, 9)
	V.thud(S, Vector3(D + 0.35, -0.2, 0), t - 1.72, 0.16)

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
