extends RefCounted
## Two smoke charges, right hand then left, in one turn of the body -> the white bank closes over the robot as it sinks to a crouch, only the red eye shows -> it walks low inside it
## -> muzzle, then head come out of the front of the bank, aimed. R.combat() to R.combat(), 2.6 m further on.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const G = preload("../gear.gd")
const C = preload("../charge_fx.gd")
const LEN := 6.0
const Z := Vector3(0, 0, 1)
const T_R := [0.36, 0.42, 0.76]      # right hand: touch, off the magnet, let go
const T_L := [1.14, 1.20, 1.54]
const D := 2.6
const GX := [[2.56, 0.0, 0.0], [2.98, 0.24, 0.0], [3.26, 0.64, 0.0], [3.54, 1.10, 0.0], [3.82, 1.58, 0.0], [4.12, 2.06, 0.0], [4.40, 2.44, 0.0], [4.66, D, 0.0]]
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.08, -0.050, 0.0, 0.930], [0.36, -0.075, 0.015, 0.840], [0.60, -0.050, 0.030, 0.800], [0.78, -0.020, 0.035, 0.780], [1.00, -0.050, 0.0, 0.790], [1.20, -0.070, -0.015, 0.800], [1.40, -0.050, -0.030, 0.780], [1.56, -0.025, -0.035, 0.765], [1.80, -0.060, -0.010, 0.720], [2.10, -0.080, 0.0, 0.575], [2.24, -0.080, 0.0, 0.555], [2.60, -0.075, 0.0, 0.565],
	[2.98, -0.020, 0.012, 0.600], [3.12, -0.020, -0.004, 0.615], [3.26, -0.020, -0.012, 0.610], [3.40, -0.020, 0.004, 0.640], [3.54, -0.020, 0.012, 0.670], [3.68, -0.020, -0.004, 0.735], [3.82, -0.020, -0.012, 0.785], [4.12, -0.030, 0.010, 0.880], [4.40, -0.045, 0.0, 0.928], [4.60, -0.055, 0.0, 0.947], [4.76, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.36, 0.34, -0.22, 0.0], [0.60, 0.40, -0.22, 0.0], [0.78, 0.14, -0.20, 0.0], [1.00, -0.02, -0.18, 0.0], [1.20, -0.16, -0.20, 0.0], [1.38, -0.20, -0.20, 0.0], [1.56, 0.06, -0.20, 0.0], [2.10, 0.22, -0.30, 0.0], [3.40, 0.22, -0.30, 0.0], [4.30, 0.24, -0.18, 0.0], [4.70, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.20, 0.46, -0.44, 0.0], [0.38, 0.62, -0.44, 0.04], [0.58, 0.68, -0.46, 0.04], [0.76, 0.22, -0.46, 0.04], [0.98, -0.10, -0.40, 0.0], [1.16, -0.44, -0.42, -0.04], [1.36, -0.50, -0.44, -0.04], [1.54, -0.02, -0.46, -0.04], [1.80, 0.26, -0.48, 0.0], [2.12, 0.36, -0.62, 0.0], [3.30, 0.36, -0.60, 0.0], [4.30, 0.36, -0.47, 0.0], [4.70, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.02, -0.20, 0.1587], [0.24, 0.10, -0.16, 0.06], [0.60, 0.16, -0.20, 0.0], [0.76, 0.42, -0.34, 0.0], [0.96, 0.04, -0.16, 0.0], [1.36, -0.10, -0.18, 0.0], [1.54, -0.38, -0.34, 0.0], [1.78, -0.02, -0.14, 0.0], [2.20, 0.0, -0.12, 0.0], [2.44, -0.16, -0.12, 0.0], [2.72, 0.12, -0.12, 0.0], [3.10, 0.0, -0.14, 0.05], [3.56, 0.02, -0.20, 0.1587]]
const HO := [[0.04, 0.045, 0.060, -0.062], [0.24, 0.02, 0.0, 0.0], [3.10, 0.02, 0.0, 0.0], [3.56, 0.045, 0.060, -0.062]]
const GW := [[0.02, 1.0], [0.28, 0.0], [3.06, 0.0], [3.56, 1.0]]
const GUN := [[0.0, Vector3(0.215, 0.140, 0.010), Vector3(0.22, -0.66, 0.70), Vector3(-0.60, 0.40, 0.56)], [0.80, Vector3(0.215, 0.140, 0.010), Vector3(0.22, -0.66, 0.70), Vector3(-0.60, 0.40, 0.56)], [1.10, Vector3(0.215, 0.160, 0.000), Vector3(0.40, -0.60, 0.70), Vector3(-0.60, 0.30, 0.66)], [1.60, Vector3(0.215, 0.160, 0.000), Vector3(0.40, -0.60, 0.70), Vector3(-0.60, 0.30, 0.66)], [2.10, Vector3(0.200, 0.160, 0.060), Vector3(0.62, -0.52, 0.52), Vector3(-0.40, 0.20, 0.86)], [3.20, Vector3(0.200, 0.160, 0.060), Vector3(0.62, -0.52, 0.52), Vector3(-0.40, 0.20, 0.86)]]
const FL := [{"d": -1.0, "u": 2.98, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[2.72, 0.0], [2.98, -0.60]]},
	{"d": 3.24, "u": 3.54, "s": Vector3(1.05, -0.11, 0), "y": -0.03, "p": [[3.24, 0.10], [3.29, 0.0], [3.42, 0.0], [3.54, -0.60]], "h": 0.07, "tk": 0.25},
	{"d": 3.80, "u": 4.10, "s": Vector3(2.07, -0.11, 0), "y": -0.03, "p": [[3.80, 0.12], [3.85, 0.0], [3.96, 0.0], [4.10, -0.55]], "h": 0.07, "tk": 0.25},
	{"d": 4.38, "u": 9.0, "s": Vector3(0.27 + D, -0.12, 0), "y": -0.04, "p": [[4.38, 0.08], [4.47, 0.0]], "h": 0.06}]
const FR := [{"d": -1.0, "u": 2.70, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.10, 0.0], [0.60, -0.10], [1.60, -0.10], [2.12, -0.62], [2.50, -0.62], [2.70, -0.85]], "yk": [[1.60, 0.55], [2.12, 0.42]]},
	{"d": 2.96, "u": 3.26, "s": Vector3(0.55, 0.13, 0), "y": 0.10, "p": [[2.96, 0.08], [3.05, 0.0], [3.14, 0.0], [3.26, -0.60]], "h": 0.07, "tk": 0.25},
	{"d": 3.52, "u": 3.82, "s": Vector3(1.55, 0.13, 0), "y": 0.10, "p": [[3.52, 0.10], [3.57, 0.0], [3.70, 0.0], [3.82, -0.55]], "h": 0.07, "tk": 0.25},
	{"d": 4.10, "u": 9.0, "s": Vector3(-0.31 + D, 0.15, 0), "y": 0.55, "p": [[4.10, 0.0]], "h": 0.06}]
# the charge in the chest's frame for the right hand; the left hand mirrors it
const IT := [[0.60, Vector3(-0.060, 0.560, -0.200), Vector3(0.20, 0.25, -0.95), Vector3(-0.25, 0.95, 0.20)], [0.76, Vector3(0.210, 0.550, -0.150), Vector3(0.80, 0.30, -0.45), Vector3(-0.30, 0.94, 0.10)], [0.88, Vector3(0.330, 0.500, 0.020), Vector3(0.90, 0.10, 0.10), Vector3(-0.10, 0.94, 0.30)], [1.00, Vector3(0.320, 0.300, 0.020), Vector3(0.80, -0.30, 0.10), Vector3(0.20, 0.90, 0.30)]]

static func info() -> Dictionary:
	return {"title": "Into the smoke", "len": LEN, "loop": false, "cw": 104, "ch": 66, "px": 0.5, "py": 0.62}

static func ground(t: float) -> Vector2:
	var a := K.ch(GX, t)
	return Vector2(a[0], a[1])

static func body(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var hold := R.ss(2.1, 2.3, t) * (1.0 - R.ss(2.5, 2.7, t)) + R.ss(4.8, 5.1, t) * (1.0 - R.ss(5.6, 5.9, t))
	var br := sin(t * 4.4) * hold
	var d := {"pel": K.c3(PEL, t) + Z * 0.002 * br, "pB": K.trk(PT, t), "cB": K.trk(CT, t) * Basis(Vector3(0, 1, 0), -0.006 * br), "hB": K.trk(HT, t), "hoff": K.c3(HO, t)}
	K.step(d, "l", FL, t, g)
	K.step(d, "r", FR, t, g)
	var low := R.ss(1.70, 2.12, t) * (1.0 - R.ss(3.50, 4.10, t))
	d["kl"] = K.kdef(d, "l").lerp(Vector3(1.0, -0.30, 0.20), low)
	d["kr"] = K.kdef(d, "r").lerp(Vector3(1.0, 0.45, -0.05), low)
	K.kfloor(d, "l", 0.075)
	K.kfloor(d, "r", 0.075)
	return d

static func keys(k: String) -> Array:
	if k == "r":
		return IT
	var m := Vector3(1, -1, 1)
	var dt: float = T_L[2] - T_R[2]
	return IT.map(func(q): return [float(q[0]) + dt, (q[1] as Vector3) * m, (q[2] as Vector3) * m, (q[3] as Vector3) * m])

static func times(k: String) -> Array:
	return T_R if k == "r" else T_L

static func item(d: Dictionary, k: String, t: float) -> Dictionary:
	return C.held(d, 2 if k == "r" else 0, times(k)[1], keys(k), t)

static func pose(t: float) -> Dictionary:
	var d := body(t)
	var w: float = K.c1(GW, t)
	d["lgrip"] = 0.63
	C.gun(d, w, Vector3(1, 0, 0), 0.0, GUN, t)
	d["polel"] = (C.chest(d).basis * Vector3(-0.35, -0.90, -0.55)).lerp(Vector3(0.15, -0.30, -1.0), w)
	d["poler"] = (C.chest(d).basis * Vector3(-0.45, 0.90, -0.50)).lerp(Vector3(-0.25, 0.42, -1.0), w)
	for k: String in ["r", "l"]:
		var q := times(k)
		var a0: float = float(q[0]) - 0.26
		var a1: float = float(q[2]) + 0.08
		if t <= a0 or t >= a1 + 0.24:
			continue
		var h := C.hand(item(d, k, t), K.c1([[q[0] - 0.02, 0.12], [q[0] + 0.07, 0.62], [q[2] - 0.015, 0.62], [q[2] + 0.03, 0.10], [a1 + 0.2, 0.3]], t))
		h.p = C.reach(d, k, h).p
		var a := R.ss(a0, q[0], t) * (1.0 - R.ss(a1, a1 + 0.23, t))
		if a < 1.0:
			h = R.mix_item(R.grip(d, "rifle", k), h, a)
			if t < float(q[1]):
				h.p += C.chest(d).basis * Vector3(-0.04, 0.22 if k == "r" else -0.22, -0.06) * sin(PI * a)
				h = C.reach(d, k, h)
		d[k + "h"] = h
	return d

# ---------------------------------------------------------------- the two cans
static func can(k: String, t: float) -> Transform3D:
	var q := times(k)
	var s := 1.0 if k == "r" else -1.0
	return C.at(C.disc("smoke_" + k, G.X(item(pose(q[2]), k, q[2])), Vector3(1.45, 1.05 * s, 0.65), Vector3(-2.0 * s, 4.0, 1.0), 2.0), t - float(q[2]))

static var EYE := Vector3.INF
static func eye(d: Dictionary) -> Transform3D:
	if EYE == Vector3.INF:
		var f0: Dictionary = R.frames(R.combat()).head
		EYE = K.basf(f0).inverse() * (Vector3(0.364, 0.115, 1.581) - (f0.pos as Vector3))
	var f: Dictionary = R.frames(d).head
	return Transform3D(K.basf(f), B.bp(f, EYE))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var d := pose(t)
	G.mount(S, T, d, ["smoke" if t < T_L[1] else "", "emp", "smoke" if t < T_R[1] else ""])
	var e := eye(d)
	var inside := R.ss(1.9, 2.4, t) * (1.0 - R.ss(3.5, 3.95, t))
	for k: String in ["r", "l"]:
		var q := times(k)
		var arm := R.ss(float(q[1]) + 0.12, float(q[1]) + 0.26, t)
		if t < float(q[1]):
			continue
		if t < float(q[2]):
			G.charge(S, T, item(d, k, t), "smoke", {"armed": arm})
			continue
		var x := can(k, t)
		x.origin -= g
		G.charge(S, T, x, "smoke", {"armed": 1.0})
		G.shade(S, x.origin * Vector3(1, 1, 0), 0.06, 0.30 * clampf(1.0 - x.origin.z, 0.0, 1.0))
		var s := 1.0 if k == "r" else -1.0
		var from: Vector3 = can(k, minf(t, float(q[2]) + 1.2)).origin
		C.fume(S, from + Z * 0.05 - g, Vector3(0.74, 0.76 * s, 0.94) - g, Vector3(1.86, 1.25, 0.95), t - float(q[2]) - 0.18, 108, 0.21 * (1.0 - 0.22 * R.ss(4.6, 6.0, t)), 1.0 if k == "r" else 0.62, 0.50, Color(0.60, 0.62, 0.60), 3.0 if k == "r" else 40.0, Vector3(-0.05, 0.07, 0.03), [e.origin + e.basis.x * 0.22, 0.62, lerpf(1.0, 0.36, inside)])
	var glow := R.ss(2.0, 2.35, t) * (1.0 - R.ss(2.95, 3.30, t))
	if glow > 0.0:      # the optic lights the smoke round it; once he is out of the thick of it there is only the lens itself
		var pt := R.M.part(S, 8)
		for q: Array in [[Vector3(0.04, 0, 0), 0.075, 0.97], [Vector3(0.10, 0, 0), 0.100, 0.90], [Vector3(0.20, 0, 0), 0.125, 0.55]]:
			R.puff(pt, e * (q[0] as Vector3), q[1], Color(1.0, 0.10, 0.06, float(q[2]) * glow))
	for k: String in ["r", "l"]:      # and it keeps pouring from the vents
		var u := t - float(times(k)[2]) - 0.35
		if u > 0.0:
			var c := can(k, t).origin
			for i in 12:
				var v := fposmod(u * 1.1 + i / 12.0, 1.0)
				if u * 1.1 + i / 12.0 < 1.0 or u < 0.02:
					continue
				var h := C.hs(i, 5.0)
				R.puff(R.M.part(S, 8), c - g + Vector3(cos(i * 2.4) * 0.45 * v, sin(i * 2.4) * 0.40 * v, 0.06 + 0.75 * v), 0.07 + 0.30 * v, Color(0.62, 0.64, 0.62, 0.24 * sin(PI * minf(1.0, v + 0.12)) * (0.8 + 0.4 * h)))
	for q in [[2.96, FR[1].s], [3.24, FL[1].s], [3.52, FR[2].s], [3.80, FL[2].s], [4.38, FL[3].s]]:
		K.dust(S, (q[1] as Vector3) - g, t - float(q[0]), 0.08, Vector3(-0.05, 0, 0), 0.30, 0.08)

static func walls(_t: float) -> Array:
	return []
