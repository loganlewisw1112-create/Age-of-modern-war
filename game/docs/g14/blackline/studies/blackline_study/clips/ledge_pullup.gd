extends RefCounted
## Runs at 4 m/s, swings the rifle onto its back, one kick off the wall, both hands catch the 3 m ledge; muscle-up, right foot on top, up into combat.
## Starts at right foot contact of the run cycle (same frame as the start of `vault`), ends exactly in R.combat() 3.0 m up (lift(t) = height, already in root).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 3.0
const V := 4.0
const W := 3.95              # wall face
const TOP := 3.0
const GE := W + 0.56         # where it stands at the end
const CATCH := 1.15
const GY := 0.28             # it mounts to the right of its right hand
const HL := Vector3(W + 0.045, -0.25, TOP + 0.035)      # knuckles: the point each hand turns about
const HR := Vector3(W + 0.045, 0.21, TOP + 0.035)
const LP := Vector3(0.205, 0.150, 0.030)
const LD := Vector3(0.30, -0.60, 0.74)
const LU := Vector3(-0.62, 0.38, 0.56)
const WX := [[-0.28, -1.15], [0.0, -0.03], [0.28, 1.09], [0.56, 2.21], [0.76, 2.90], [0.90, 3.27], [1.04, 3.50], [1.16, 3.57], [1.30, 3.60], [1.46, 3.60], [1.64, 3.550], [1.82, 3.535], [1.98, 3.66], [2.14, 3.78], [2.34, 4.06], [2.54, 4.37], [2.72, GE - 0.045], [2.86, GE - 0.055]]
const PZ := [[-0.08, 0.970], [0.0, 0.962], [0.09, 0.935], [0.20, 0.968], [0.28, 0.955], [0.37, 0.930], [0.48, 0.965], [0.56, 0.930], [0.645, 0.865], [0.76, 1.04], [0.90, 1.42], [1.04, 1.79], [1.16, 1.925], [1.31, 1.815], [1.42, 1.86], [1.60, 2.24], [1.76, 2.58], [1.92, 2.98], [2.06, 3.22], [2.22, 3.48], [2.42, 3.80], [2.62, 3.960], [2.76, 3.940], [2.90, 3.945]]
const PY := [[0.0, 0.012], [0.09, 0.018], [0.28, -0.012], [0.40, -0.018], [0.56, 0.010], [0.90, 0.0], [1.60, 0.0], [2.02, 0.055], [2.20, 0.180], [2.45, 0.285], [2.75, GY]]
const PT := [[-0.14, 0.0, -0.22, 0.0], [0.0, -0.12, -0.22, 0.0], [0.28, 0.12, -0.20, 0.0], [0.56, -0.10, -0.16, 0.0], [0.66, -0.06, -0.16, 0.0], [0.80, 0.10, 0.05, 0.0], [0.96, 0.06, 0.10, 0.0], [1.16, 0.0, 0.04, 0.0], [1.32, 0.0, 0.24, 0.0], [1.48, 0.0, 0.02, 0.05], [1.66, 0.0, -0.18, -0.05], [1.84, 0.0, -0.45, 0.0], [2.00, 0.05, -0.78, -0.06], [2.20, 0.16, -0.62, 0.03], [2.42, 0.28, -0.30, 0.0], [2.66, 0.24, -0.14, 0.0], [2.80, 0.24, -0.16, 0.0]]
const CT := [[-0.14, 0.0, -0.30, 0.0], [0.0, 0.07, -0.30, 0.0], [0.20, 0.16, -0.32, 0.0], [0.42, -0.10, -0.34, 0.0], [0.62, 0.05, -0.36, 0.0], [0.78, -0.04, 0.00, 0.0], [0.94, 0.0, 0.08, 0.0], [1.16, 0.0, 0.02, 0.0], [1.32, 0.0, 0.20, 0.0], [1.50, 0.03, -0.02, 0.04], [1.66, -0.03, -0.38, -0.04], [1.82, 0.0, -0.80, 0.0], [1.96, -0.04, -0.98, -0.10], [2.18, 0.12, -0.86, -0.06], [2.42, 0.30, -0.66, 0.0], [2.66, 0.38, -0.44, 0.0], [2.80, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.0, -0.08, 0.0], [0.45, 0.0, 0.05, 0.0], [0.66, 0.0, 0.42, 0.0], [1.00, 0.0, 0.55, 0.0], [1.20, 0.0, 0.42, 0.0], [1.34, 0.0, 0.46, 0.0], [1.62, 0.0, 0.15, 0.0], [1.80, 0.02, -0.14, 0.0], [1.96, -0.16, -0.04, 0.0], [2.16, 0.12, -0.06, 0.0], [2.40, 0.02, -0.10, 0.04], [2.66, 0.02, -0.20, K.HROLL]]
const HO := [[0.0, 0.02, 0.0, 0.0], [2.30, 0.02, 0.0, 0.0], [2.64, 0.045, 0.060, -0.062]]

static func info() -> Dictionary:
	return {"title": "Ledge pull-up", "len": LEN, "loop": false, "cw": 70, "ch": 78, "px": 0.42, "py": 0.86}

static func wx(t: float) -> float:
	return V * t - 0.03 if t <= 0.56 else K.c1(WX, t)

static func ground(t: float) -> Vector2:
	return Vector2(wx(t) + lerpf(0.03, 0.055, R.ss(0.6, 2.4, t)), GY * R.ss(1.90, 2.60, t))

## Height of the unit's feet level: 0 on the ground, 3 on top.
static func lift(t: float) -> float:
	return TOP * R.ss(CATCH, 2.30, t)

static func hook(p: Vector3, a: float, s: float) -> Dictionary:   # a: hand direction above level
	var x := Vector3(cos(a), -s * 0.10, sin(a))
	return {"p": p - x.normalized() * 0.085, "x": x, "z": Vector3(-sin(a), 0, cos(a)), "curl": lerpf(0.10, 0.55, clampf(a / 0.72, 0.0, 1.0))}

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var d := {"pel": Vector3(wx(t), K.c1(PY, t), K.c1(PZ, t)) - g, "pB": K.trk(PT, t), "cB": K.trk(CT, t), "hB": K.trk(HT, t), "hoff": K.c3(HO, t)}
	var n := Vector3(-1, 0, 0)
	var u := Vector3(0, 0, 1)
	var wp := func(a: float, b: float, y: float, z: float, a0: float, a1: float) -> Dictionary:
		return {"d": a, "u": b, "b": Vector3(W - 0.004, y, z), "q": [[a, K.wallb(n, u, a0)], [b, K.wallb(n, u, a1)]], "h": Vector3(-0.10, 0, 0.0), "tk": 0.25}
	var r2: Dictionary = wp.call(1.62, 1.84, 0.13, 1.93, 0.30, 0.62)
	r2["via"] = [[0.36, Vector3(W - 0.34, 0.38, TOP - 0.40), K.trn(0.40, -0.60, 0.0)], [0.70, Vector3(W - 0.02, 0.52, TOP + 0.13), K.trn(0.55, -0.15, 0.0)]]
	var l2: Dictionary = wp.call(1.76, 2.04, -0.13, 1.86, 0.30, 0.80)
	l2["via"] = [[0.38, Vector3(W - 0.40, -0.05, TOP - 0.36), K.trn(0.0, -1.20, 0.0)], [0.64, Vector3(W - 0.10, 0.04, TOP + 0.17), K.trn(0.0, -0.95, 0.0)], [0.84, Vector3(W + 0.42, 0.12, TOP + 0.15), K.trn(-0.02, -0.25, 0.0)]]
	var rs := [K.strike(0.0, 0.19, 0.36, 0.085), K.strike(0.56, 0.21, 0.56 * V + 0.36, 0.10), wp.call(1.24, 1.50, 0.14, 1.36, 0.25, 0.55), r2, {"d": 2.13, "u": 9.0, "s": Vector3(GE - 0.31, GY + 0.15, TOP), "y": 0.55, "p": [[2.13, -0.30], [2.24, 0.0]]}]
	var l0: Dictionary = K.strike(0.28, 0.19, 0.28 * V + 0.36, -0.085)
	l0["via"] = [[0.24, Vector3(1.98, -0.09, 0.40), K.trn(0.0, -1.35, 0.0)], [0.50, Vector3(2.58, -0.10, 0.36), K.trn(0.0, -0.75, 0.0)], [0.78, Vector3(W - 0.50, -0.10, 0.80), K.trn(0.0, 0.45, 0.0)]]
	var ls := [K.strike(-0.28, 0.19, -0.28 * V + 0.36, -0.085), l0, wp.call(0.87, 1.05, -0.10, 1.12, 0.10, 0.75), wp.call(1.31, 1.62, -0.13, 1.28, 0.25, 0.60), l2, {"d": 2.50, "u": 9.0, "s": Vector3(GE + 0.27, GY - 0.12, TOP), "y": -0.04, "p": [[2.50, 0.14], [2.58, 0.0]]}]
	K.feet(d, "r", rs, t, g)
	K.feet(d, "l", ls, t, g)
	var kn := R.ss(0.66, 0.90, t) * (1.0 - R.ss(2.20, 2.50, t))
	for q: Array in [["l", -1.0], ["r", 1.0]]:
		var base := K.kbase(d, q[0])
		var out := Vector3(0.25, float(q[1]) * 0.90, 0.35)
		if q[0] == "l":
			out = out.lerp(Vector3(0.15, -1.0, 0.15), R.ss(1.90, 2.06, t)).lerp(Vector3(0.70, -0.25, 0.60), R.ss(2.22, 2.36, t))
		else:
			out = out.lerp(Vector3(0.05, 0.50, 1.0), R.ss(1.86, 1.95, t))
		d["k" + q[0]] = base.lerp(out, kn)
	# rifle: port -> right side -> back; at the top the same way home, into the eye
	var up := R.ss(0.05, 0.46, t) * (1.0 - R.ss(2.28, 2.78, t))
	var press := R.ss(1.66, 1.86, t)
	var a := lerpf(0.72, 0.0, press)
	d["lgrip"] = lerpf(0.60, 0.63, R.ss(1.0, 2.0, t))
	d["poler"] = K.c3([[0.0, -0.6, 0.6, -0.8], [0.40, -0.8, 0.9, 0.1], [0.66, -0.3, 0.6, -1.0], [1.55, -0.6, 0.5, -1.0], [1.84, -0.9, 0.35, 0.5], [2.10, -0.9, 0.40, 0.4], [2.34, -0.8, 0.9, 0.2], [2.74, -0.25, 0.42, -1.0]], t)
	d["polel"] = K.c3([[0.0, -0.2, -0.7, -1.0], [0.66, -0.3, -0.6, -1.0], [1.55, -0.6, -0.5, -1.0], [1.84, -0.9, -0.35, 0.5], [2.26, -0.9, -0.40, 0.2], [2.74, 0.15, -0.30, -1.0]], t)
	var rh := [{"a": -1.0, "b": 0.47, "h": "rifle"}, {"a": 0.66, "b": 0.72, "h": K.off_hand(Vector3(-0.10, 0.34, -0.20), Vector3(0.2, 0.0, -1), Vector3(-0.2, 1, 0)), "in": "chest", "arc": Vector3(-0.10, 0.10, 0)}, {"a": CATCH, "b": 2.06, "h": hook(HR, a, 1.0), "pin": HR, "arc": Vector3(-0.08, 0.24, 0.16)}, {"a": 2.34, "b": 9.0, "h": "rifle"}]
	rh[2]["arc"] = Vector3(-0.16, 0.22, 0.10)
	var lh := [{"a": -1.0, "b": 0.07, "h": "rifle", "arc": Vector3(0.05, -0.06, 0)}, {"a": 0.26, "b": 0.30, "h": K.off_hand(Vector3(0.16, -0.32, 0.02), Vector3(0.8, 0.2, 0.5), Vector3(-0.2, -1, 0.1)), "in": "chest"}, {"a": 0.54, "b": 0.64, "h": K.off_hand(Vector3(-0.12, -0.34, -0.12), Vector3(0.3, 0.0, -1), Vector3(-0.2, -1, 0)), "in": "chest", "arc": Vector3(-0.14, -0.20, 0.10)}, {"a": CATCH + 0.02, "b": 2.13, "h": hook(HL, a, -1.0), "pin": HL, "arc": Vector3(0.10, -0.10, 0.10)}, {"a": 2.74, "b": 9.0, "h": "rifle"}]
	for n2 in 2:
		var w := R.ss(1.2, 2.2, t)
		if w >= 1.0:
			R.sight(d, Vector3(1, 0, 0))
		else:
			K.gun(d, 0.0, Vector3(1, 0, 0), 0.0, LP, LD, LU)
		K.sling(d, up)
		K.hands(d, "r", rh, t, g)
		K.hands(d, "l", lh, t, g)
		if n2 == 0 and t > 0.66 and t < 2.72:
			for i in 3:
				K.hang(d, [["r", hook(HR, a, 1.0).p - g, CATCH, 2.06], ["l", hook(HL, a, -1.0).p - g, CATCH + 0.02, 2.13]], t, 0.10, 0.14)
				K.fit(d, [])
	K.raise(d, lift(t))
	return R.full(d)

static func boxes(t: float) -> Array:
	return [[Vector3(W + 1.0 - ground(t).x, 0.10 - ground(t).y, TOP * 0.5), Vector3(1.0, 0.95, TOP * 0.5)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var b: Array = boxes(t)[0]
	R.block(S, T, b[0] - Vector3(0, 0, 0.09), b[1] - Vector3(0.03, 0.03, 0.09))
	R.block(S, T, Vector3((b[0] as Vector3).x, (b[0] as Vector3).y, TOP - 0.09), Vector3(1.0, 0.95, 0.09))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t).x
	K.dust(S, Vector3(0.56 * V + 0.50 - g, 0.10, 0), t - 0.72, 0.13, Vector3(-0.12, 0, 0), 0.45)
	K.dust(S, Vector3(W - 0.03 - g, -0.10, 1.12), t - 0.89, 0.10, Vector3(-0.08, 0, -0.08), 0.45)
	K.dust(S, Vector3(W - g, 0.25, TOP), t - CATCH, 0.08, Vector3(-0.05, 0, -0.10), 0.5)
	K.dust(S, Vector3(W - g, -0.25, TOP), t - CATCH - 0.02, 0.08, Vector3(-0.05, 0, -0.10), 0.5)
