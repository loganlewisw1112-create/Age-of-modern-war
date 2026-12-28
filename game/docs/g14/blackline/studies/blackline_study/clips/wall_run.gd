extends RefCounted
## Runs in at 4 m/s, takes off from the right foot, three steps along a wall on its left (left, right, left), pushes off, turns in the air
## with the rifle coming up, lands and brakes in two steps. Starts at right foot contact of the run cycle (start of `vault`), ends exactly in R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 2.75
const V := 4.0
const YW := -1.17            # wall face
const GE := 9.465
const GY := 0.30
const LP := Vector3(0.205, 0.150, 0.030)
const LD := Vector3(0.30, -0.60, 0.74)
const LU := Vector3(-0.62, 0.38, 0.56)
const WX := [[-0.28, -1.15], [0.0, -0.03], [0.28, 1.09], [0.56, 2.25], [0.84, 3.55], [1.06, 4.65], [1.28, 5.76], [1.46, 6.62], [1.66, 7.55], [1.86, 8.42], [2.02, 8.93], [2.20, 9.27], [2.40, 9.425], [2.58, 9.41]]
const WY := [[0.0, 0.0], [0.28, -0.03], [0.56, -0.18], [0.74, -0.36], [0.84, -0.46], [0.96, -0.54], [1.10, -0.565], [1.28, -0.53], [1.46, -0.38], [1.66, -0.07], [1.86, 0.18], [2.05, 0.31], [2.30, GY]]
const PZ := [[-0.08, 0.970], [0.0, 0.962], [0.09, 0.935], [0.20, 0.968], [0.28, 0.955], [0.37, 0.930], [0.48, 0.965], [0.56, 0.930], [0.645, 0.860], [0.74, 1.00], [0.84, 1.33], [0.96, 1.61], [1.10, 1.75], [1.24, 1.785], [1.36, 1.76], [1.46, 1.71], [1.58, 1.63], [1.72, 1.37], [1.86, 0.935], [1.97, 0.70], [2.07, 0.675], [2.24, 0.79], [2.44, 0.955], [2.60, 0.945]]
const PT := [[-0.14, 0.0, -0.22, 0.0], [0.0, -0.12, -0.22, 0.0], [0.28, 0.06, -0.20, 0.0], [0.56, -0.25, -0.16, 0.04], [0.68, -0.22, -0.14, 0.02], [0.84, 0.16, -0.06, -0.42], [0.96, 0.02, -0.12, -0.62], [1.10, -0.16, -0.10, -0.66], [1.24, 0.02, -0.12, -0.64], [1.34, 0.16, -0.12, -0.60], [1.46, 0.10, -0.16, -0.46], [1.66, 0.05, -0.10, -0.12], [1.86, 0.02, -0.16, 0.04], [2.04, 0.16, -0.32, 0.03], [2.26, 0.28, -0.22, 0.0], [2.50, 0.24, -0.16, 0.0]]
const CT := [[-0.14, 0.0, -0.30, 0.0], [0.0, 0.07, -0.30, 0.0], [0.28, -0.02, -0.30, 0.0], [0.50, -0.02, -0.34, 0.04], [0.66, -0.12, -0.38, 0.03], [0.86, 0.10, -0.14, -0.30], [0.98, 0.22, -0.24, -0.46], [1.12, 0.34, -0.22, -0.50], [1.26, 0.20, -0.24, -0.48], [1.38, 0.14, -0.26, -0.44], [1.52, 0.20, -0.26, -0.28], [1.70, 0.36, -0.28, -0.05], [1.88, 0.36, -0.40, 0.03], [2.06, 0.34, -0.66, 0.02], [2.28, 0.37, -0.50, 0.0], [2.50, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.0, -0.08, 0.0], [0.50, -0.10, -0.02, 0.0], [0.70, -0.06, 0.12, 0.0], [0.90, 0.02, -0.02, -0.18], [1.12, 0.04, -0.08, -0.24], [1.34, 0.06, -0.14, -0.22], [1.54, 0.04, -0.24, -0.08], [1.80, 0.02, -0.20, 0.10], [2.00, 0.02, -0.22, K.HROLL], [2.30, 0.02, -0.20, K.HROLL]]
const HO := [[0.0, 0.02, 0.0, 0.0], [1.40, 0.02, 0.0, 0.0], [1.88, 0.045, 0.060, -0.062]]

static func info() -> Dictionary:
	return {"title": "Wall run", "len": LEN, "loop": false, "cw": 66, "ch": 52, "py": 0.76}

static func wx(t: float) -> float:
	return V * t - 0.03 if t <= 0.28 else K.c1(WX, t)

static func ground(t: float) -> Vector2:
	return Vector2(wx(t) + lerpf(0.03, 0.055, R.ss(1.0, 2.0, t)), K.c1(WY, t))

static func wall(a: float, b: float, x: float, z: float, a1: float, up := Vector3(0.90, 0, 0.44)) -> Dictionary:
	var n := Vector3(0, 1, 0)
	return {"d": a, "u": b, "b": Vector3(x, YW + 0.006, z), "q": [[a, K.wallb(n, up.normalized(), 0.05)], [lerpf(a, b, 0.4), K.wallb(n, up.normalized(), 0.12)], [b, K.wallb(n, Vector3(0.97, 0, 0.24).normalized(), a1)]]}

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var d := {"pel": Vector3(wx(t) - g.x, 0.012 * (1.0 - R.ss(0.0, 0.2, t)), K.c1(PZ, t)), "pB": K.trk(PT, t), "cB": K.trk(CT, t), "hB": K.trk(HT, t), "hoff": K.c3(HO, t)}
	var l0: Dictionary = K.strike(0.28, 0.19, 1.47, -0.13, -0.10)
	l0["via"] = [[0.24, Vector3(2.02, -0.22, 0.38), K.trn(-0.10, -1.35, 0.0)], [0.50, Vector3(2.72, -0.44, 0.42), K.trn(0.0, -0.70, -0.2)], [0.80, Vector3(3.62, -0.88, 0.86), K.bas(Vector3(0.95, 0.05, 0.30), Vector3(-0.15, 0.70, 0.70))]]
	var r0: Dictionary = K.strike(0.56, 0.20, 2.60, -0.09, -0.12)
	r0["via"] = [[0.30, Vector3(2.92, -0.30, 0.52), K.trn(0.0, -1.10, -0.2)], [0.62, Vector3(3.98, -0.62, 0.98), K.trn(0.05, -0.55, -0.45)], [0.86, Vector3(4.78, -0.95, 1.28), K.bas(Vector3(0.95, 0.10, 0.25), Vector3(-0.10, 0.90, 0.40))]]
	var l1 := wall(0.84, 1.00, 3.98, 0.94, 0.75)
	l1["via"] = [[0.35, Vector3(4.30, -0.70, 1.20), K.bas(Vector3(0.75, -0.45, -0.45), Vector3(0.55, 0.75, 0.20))], [0.72, Vector3(5.58, -0.74, 1.30), K.bas(Vector3(0.95, 0.0, 0.10), Vector3(-0.05, 0.85, 0.50))]]
	var r1 := wall(1.06, 1.22, 5.08, 1.20, 0.75)
	r1["via"] = [[0.22, Vector3(5.55, -0.66, 1.36), K.bas(Vector3(0.80, -0.30, -0.50), Vector3(0.45, 0.70, 0.45))], [0.58, Vector3(7.12, 0.02, 0.98), K.trn(0.10, -0.50, -0.10)], [0.85, Vector3(8.38, 0.27, 0.32), K.trn(0.20, 0.05, 0.0)]]
	var l2 := wall(1.28, 1.47, 6.20, 1.12, 0.85)
	l2["via"] = [[0.24, Vector3(6.62, -0.62, 1.16), K.trn(0.0, -1.00, -0.25)], [0.60, Vector3(7.92, -0.05, 0.52), K.trn(0.0, -0.75, 0.0)], [0.88, Vector3(9.42, 0.17, 0.20), K.trn(-0.02, 0.05, 0.0)]]
	var rs := [K.strike(0.0, 0.19, 0.36, 0.085), r0, r1, {"d": 1.86, "u": 2.13, "s": Vector3(8.74, GY + 0.05, 0), "y": 0.30, "p": [[1.86, 0.20], [1.91, 0.0], [2.02, 0.0], [2.13, -0.55]], "h": 0.07, "tk": 0.15}, {"d": 2.33, "u": 9.0, "s": Vector3(GE - 0.31, GY + 0.15, 0), "y": 0.55, "p": [[2.33, -0.22], [2.42, 0.0]]}]
	var ls := [K.strike(-0.28, 0.19, -0.28 * V + 0.36, -0.085), l0, l1, l2, {"d": 2.05, "u": 9.0, "s": Vector3(GE + 0.27, GY - 0.12, 0), "y": -0.04, "p": [[2.05, 0.26], [2.12, 0.0]]}]
	K.feet(d, "r", rs, t, g)
	K.feet(d, "l", ls, t, g)
	var kn := R.ss(0.70, 0.88, t) * (1.0 - R.ss(1.50, 1.74, t))
	for k in ["l", "r"]:
		d["k" + k] = K.kbase(d, k).lerp(Vector3(0.75, 0.05, 0.35) if k == "l" else Vector3(0.70, 0.45, 0.80), kn)
	var w := R.ss(1.50, 1.92, t)
	var one := R.ss(0.62, 0.86, t)
	d["lgrip"] = lerpf(0.60, 0.63, w)
	d["polel"] = Vector3(-0.2, -0.7, -1.0).lerp(Vector3(0.15, -0.30, -1.0), w)
	d["poler"] = Vector3(-0.6, 0.6, -0.8).lerp(Vector3(-0.25, 0.42, -1.0), w)
	for i in 3:
		K.fit(d, [])
	var dip: float = K.c1([[1.86, 0.0], [2.00, -0.05], [2.16, 0.012], [2.34, 0.0]], t)
	K.gun(d, w, Vector3(cos(dip), 0, sin(dip)), 0.0, LP + Vector3(-0.02, 0.0, 0.01) * one, LD.lerp(Vector3(0.55, -0.50, 0.66), one), LU.lerp(Vector3(-0.55, 0.15, 0.75), one))
	return R.full(d)

static func boxes(t: float) -> Array:
	var g := ground(t)
	return [[Vector3(5.15 - g.x, YW - 0.15 - g.y, 1.35), Vector3(2.2, 0.15, 1.35)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var b: Array = boxes(t)[0]
	for i in 4:      # panels: the joints show the speed
		R.block(S, T, (b[0] as Vector3) + Vector3(-1.65 + 1.1 * i, 0, -0.08), Vector3(0.545, 0.15, 1.27), R.CONCRETE, 0.02)
	R.block(S, T, (b[0] as Vector3) + Vector3(0, 0, 1.27), Vector3(2.22, 0.19, 0.08))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	K.dust(S, Vector3(2.72, -0.09, 0) - g, t - 0.70, 0.13, Vector3(-0.15, 0, 0), 0.45)
	for q: Array in [[0.85, 3.98, 0.94], [1.07, 5.08, 1.20], [1.30, 6.20, 1.12]]:
		K.dust(S, Vector3(q[1], YW + 0.05, q[2]) - g, t - float(q[0]) - 0.06, 0.10, Vector3(-0.16, 0.08, -0.10), 0.42, 0.13)
	K.dust(S, Vector3(8.80, GY + 0.05, 0) - g, t - 1.86, 0.19, Vector3(0.14, 0.05, 0), 0.6)
	K.dust(S, Vector3(GE + 0.36, GY - 0.12, 0) - g, t - 2.06, 0.16, Vector3(0.16, 0, 0), 0.55)
