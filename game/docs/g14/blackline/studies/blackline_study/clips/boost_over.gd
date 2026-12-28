extends RefCounted
## Two robots and a 3 m wall. Robot 1 stands with its back to the wall, slings its rifle, sinks and cups its hands; robot 0 runs in, steps into them and is thrown up,
## presses out on top, spins round, squats at the edge and hauls robot 1 up by the forearm. Ends with both in R.combat() on top, back to back (0 covers the rear, 1 the front).
## Robot 0 starts at right foot contact of the run cycle (as `vault`), robot 1 in R.ready() facing it. World origin = foot of the wall.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const L = preload("ledge_pullup.gd")
const LEN := 5.0
const TOP := 3.0
const YA := 0.75             # lane of the first climber
const SB := 1.87             # robot 1 on the wall = ledge_pullup at t - SB
const XA := 0.53             # where robot 0 ends
const YE := 1.40
const X0 := -5.55
const GRAB := 3.10
const DROP := 4.02
const CUP := [[0.70, -0.95, 0.66], [1.08, -0.95, 0.66], [1.17, -0.95, 0.60], [1.32, -0.92, 0.93], [1.47, -0.88, 1.34], [1.56, -0.84, 1.46]]
const HAUL := [[3.10, -0.10, 0.66, 2.70], [3.28, -0.10, 0.65, 2.72], [3.58, -0.07, 0.62, 2.99], [3.80, 0.0, 0.60, 3.28], [3.95, 0.07, 0.62, 3.46], [4.02, 0.08, 0.63, 3.50]]

static func info() -> Dictionary:
	return {"title": "Boost over", "len": LEN, "loop": false, "cw": 104, "ch": 84, "px": 0.70, "py": 0.76}

static func cup(t: float) -> Vector3:
	var a := K.ch(CUP, t)
	return Vector3(a[0], YA, a[1])

# ---------------------------------------------------------------- robot 0: thrown, turns, hauls
const AX := [[0.56, X0 + 2.24], [0.84, X0 + 3.33], [1.12, -1.36], [1.24, -1.20], [1.36, -1.03], [1.48, -0.74], [1.60, -0.44], [1.72, -0.415], [1.88, -0.29], [2.04, -0.16], [2.22, 0.14], [2.42, 0.42], [2.60, 0.56], [2.80, 0.50], [3.05, 0.46], [3.30, 0.50], [3.60, 0.62], [3.90, 0.72], [4.20, 0.66], [4.45, XA + 0.055]]
const AY := [[0.0, YA + 0.012], [0.28, YA - 0.012], [0.56, YA + 0.010], [1.50, YA], [1.90, YA + 0.055], [2.10, YA + 0.20], [2.30, 1.12], [2.52, 1.28], [2.80, 1.16], [3.20, 1.12], [3.70, 1.22], [4.10, 1.36], [4.45, YE]]
const AZ := [[-0.08, 0.970], [0.0, 0.962], [0.09, 0.935], [0.20, 0.968], [0.28, 0.955], [0.37, 0.930], [0.48, 0.965], [0.56, 0.940], [0.66, 0.930], [0.76, 0.965], [0.84, 0.930], [0.93, 0.860], [1.04, 0.98], [1.12, 1.06], [1.20, 1.06], [1.32, 1.42], [1.47, 2.08], [1.60, 2.52], [1.72, 2.80], [1.84, 3.02], [1.96, 3.20], [2.12, 3.44], [2.32, 3.66], [2.56, 3.52], [2.80, 3.33], [3.12, 3.30], [3.26, 3.33], [3.58, 3.58], [3.86, 3.84], [4.05, 3.83], [4.28, 3.90], [4.55, 3.945]]
const AP := [[-0.14, 0.0, -0.22, 0.0], [0.0, -0.12, -0.22, 0.0], [0.28, 0.12, -0.20, 0.0], [0.56, -0.12, -0.20, 0.0], [0.84, 0.12, -0.18, 0.0], [1.12, -0.16, -0.16, 0.0], [1.30, -0.05, -0.06, 0.0], [1.47, 0.0, 0.02, 0.0], [1.60, 0.0, -0.14, 0.0], [1.74, 0.0, -0.45, 0.0], [1.90, 0.05, -0.76, -0.06], [2.10, 0.30, -0.60, 0.03], [2.30, 1.20, -0.35, 0.0], [2.52, 2.50, -0.45, 0.0], [2.72, 3.10, -0.80, 0.0], [2.90, 3.20, -1.05, 0.0], [3.20, 3.20, -1.08, 0.0], [3.60, 3.25, -0.70, 0.0], [3.90, 3.32, -0.30, 0.0], [4.20, 3.40, -0.20, 0.0], [4.55, PI + 0.24, -0.16, 0.0]]
const AC := [[-0.14, 0.0, -0.30, 0.0], [0.0, 0.07, -0.30, 0.0], [0.20, 0.16, -0.32, 0.0], [0.42, -0.10, -0.34, 0.0], [0.84, -0.06, -0.32, 0.0], [1.14, 0.08, -0.34, 0.0], [1.32, 0.03, -0.12, 0.0], [1.47, 0.0, 0.02, 0.0], [1.60, 0.0, -0.40, 0.0], [1.72, 0.0, -0.80, 0.0], [1.86, -0.04, -0.98, -0.08], [2.06, 0.20, -0.84, -0.04], [2.28, 1.45, -0.55, 0.0], [2.50, 2.75, -0.70, 0.0], [2.70, 3.10, -1.25, 0.0], [2.90, 3.12, -1.72, 0.0], [3.22, 3.12, -1.76, 0.0], [3.44, 3.14, -1.45, 0.0], [3.72, 3.20, -0.85, 0.0], [3.96, 3.30, -0.52, 0.0], [4.25, 3.50, -0.42, 0.0], [4.58, PI + 0.36, -0.46, 0.0]]
const AH := [[0.0, 0.0, -0.08, 0.0], [0.60, 0.0, -0.20, 0.0], [1.00, 0.0, -0.25, 0.0], [1.20, 0.0, 0.40, 0.0], [1.50, 0.0, 0.40, 0.0], [1.72, 0.02, -0.14, 0.0], [1.95, 0.30, -0.10, 0.0], [2.14, 1.30, -0.20, 0.0], [2.34, 2.70, -0.45, 0.0], [2.60, 3.20, -0.95, 0.0], [2.90, 3.30, -1.25, 0.0], [3.25, 3.30, -1.20, 0.0], [3.60, 3.30, -0.95, 0.0], [3.86, 3.40, -0.70, 0.0], [4.04, 3.05, -0.10, 0.0], [4.24, 3.22, -0.28, 0.0], [4.55, PI + 0.02, -0.20, K.HROLL]]

static func ax(t: float) -> float:
	return X0 + 4.0 * t - 0.03 * (1.0 - R.ss(0.3, 0.8, t)) if t <= 0.56 else K.c1(AX, t)

static func clasp(t: float, up: bool) -> Dictionary:      # forearm grip: both hands close round the same point from opposite sides
	var c := K.c3(HAUL, t)
	var u := Vector3(0.10, 0.12, 1.0).normalized()
	return K.grab(c, u if up else -u, Vector3(0, -1, 0) if up else Vector3(0, 1, 0), 0.75)

static func robot0(t: float) -> Dictionary:
	var d := {"pel": Vector3(ax(t), K.c1(AY, t), K.c1(AZ, t)), "pB": K.trk(AP, t), "cB": K.trk(AC, t), "hB": K.trk(AH, t),
		"hoff": K.c3([[4.10, 0.02, 0.0, 0.0], [4.50, -0.045, -0.060, -0.062]], t)}
	var n := Vector3(-1, 0, 0)
	var u := Vector3(0, 0, 1)
	var step_in := {"d": 1.10, "u": 1.48, "b": Vector3.ZERO, "mv": func(q: float) -> Vector3: return cup(q) + Vector3(-0.01, 0, 0.040), "L": 0.03, "q": [[1.10, K.trn(0.0, 0.12, 0.0)], [1.30, K.trn(0.0, 0.0, 0.0)], [1.48, K.trn(0.0, -0.55, 0.0)]]}
	step_in["via"] = [[0.45, Vector3(-0.62, YA + 0.08, 1.62), K.trn(0.0, -1.05, 0.0)]]
	var r2 := {"d": 1.64, "u": 1.76, "b": Vector3(-0.004, YA + 0.15, 2.02), "q": [[1.64, K.wallb(n, u, 0.35)], [1.76, K.wallb(n, u, 0.62)]], "via": [[0.36, Vector3(-0.34, YA + 0.38, TOP - 0.38), K.trn(0.40, -0.60, 0.0)], [0.70, Vector3(-0.02, YA + 0.52, TOP + 0.13), K.trn(0.55, -0.15, 0.0)]]}
	var l84: Dictionary = K.strike(0.84, 0.20, X0 + 3.33 + 0.36, YA - 0.085)
	l84["via"] = [[0.30, Vector3(-1.72, YA - 0.10, 0.45), K.trn(0.0, -1.25, 0.0)], [0.64, Vector3(-1.02, YA - 0.13, 1.18), K.trn(0.0, -1.00, 0.0)]]
	var l2 := {"d": 1.68, "u": 1.94, "b": Vector3(-0.004, YA - 0.13, 1.90), "q": [[1.68, K.wallb(n, u, 0.35)], [1.94, K.wallb(n, u, 0.80)]]}
	l2["via"] = [[0.26, Vector3(-0.38, YA - 0.05, TOP - 0.36), K.trn(0.0, -1.20, 0.0)], [0.46, Vector3(-0.08, YA + 0.06, TOP + 0.22), K.trn(0.35, -0.90, 0.0)], [0.70, Vector3(0.52, 1.12, TOP + 0.24), K.trn(1.55, -0.45, 0.0)], [0.88, Vector3(0.50, 1.46, TOP + 0.10), K.trn(2.60, -0.20, 0.0)]]
	var rs := [K.strike(0.0, 0.19, X0 + 0.36, YA + 0.085), K.strike(0.56, 0.19, X0 + 2.24 + 0.36, YA + 0.085), step_in, r2,
		{"d": 2.03, "u": 2.52, "s": Vector3(0.25, YA + 0.43, TOP), "y": 0.55, "yk": [[2.10, 0.55], [2.52, 2.20]], "p": [[2.03, -0.30], [2.14, -0.05], [2.40, -0.12], [2.52, -0.50]], "h": 0.10, "tk": 0.1},
		{"d": 2.72, "u": 4.08, "s": Vector3(0.26, 0.95, TOP), "y": PI + 0.10, "p": [[2.72, -0.20], [2.80, 0.0], [3.92, 0.0], [4.08, -0.45]], "h": 0.08},
		{"d": 4.34, "u": 9.0, "s": Vector3(XA + 0.31, YE - 0.15, TOP), "y": PI + 0.55, "p": [[4.34, -0.25], [4.42, 0.0]]}]
	var ls := [K.strike(-0.28, 0.19, X0 - 1.12 + 0.36, YA - 0.085), K.strike(0.28, 0.19, X0 + 1.12 + 0.36, YA - 0.085), l84, l2,
		{"d": 2.48, "u": 9.0, "s": Vector3(XA - 0.27, YE + 0.12, TOP), "y": PI - 0.04, "p": [[2.48, -0.22], [2.57, 0.0]]}]
	K.feet(d, "r", rs, t)
	K.feet(d, "l", ls, t)
	var kn := R.ss(1.22, 1.50, t) * (1.0 - R.ss(2.06, 2.30, t))
	for q: Array in [["l", -1.0], ["r", 1.0]]:
		var out := Vector3(0.25, float(q[1]) * 0.90, 0.35)
		if q[0] == "l":
			out = out.lerp(Vector3(0.15, -1.0, 0.15), R.ss(1.80, 1.96, t)).lerp(Vector3(0.70, 0.30, 0.60), R.ss(2.08, 2.20, t))
		else:
			out = out.lerp(Vector3(0.05, 0.50, 1.0), R.ss(1.76, 1.85, t))
		d["k" + q[0]] = K.kbase(d, q[0]).lerp(out, kn) + (d.cB as Basis).y * float(q[1]) * 0.95 * R.ss(2.36, 2.62, t) * (1.0 - R.ss(3.7, 4.2, t))
	var a := lerpf(0.72, 0.0, R.ss(1.56, 1.76, t))
	var o := Vector3(-L.W, YA, 0)
	var hr: Dictionary = L.hook(L.HR + o, a, 1.0)
	var hl: Dictionary = L.hook(L.HL + o, a, -1.0)
	var brace := K.palm(Vector3(0.10, 1.66, TOP), Vector3(-1, 0.25, 0), Vector3(0, 0, 1))
	var swing := K.off_hand(Vector3(0.24, 0.36, 0.14), Vector3(0.8, -0.1, -0.4), Vector3(0.1, 1, 0.1))
	var rh := [{"a": -1.0, "b": 0.47, "h": "rifle"}, {"a": 0.66, "b": 0.74, "h": K.off_hand(Vector3(0.16, 0.30, 0.04), Vector3(0.7, 0.0, 0.5), Vector3(-0.2, 1, 0)), "in": "chest"}, {"a": 0.98, "b": 1.10, "h": K.off_hand(Vector3(-0.14, 0.32, -0.14), Vector3(0.2, 0.0, -1), Vector3(-0.2, 1, 0)), "in": "chest", "arc": Vector3(-0.12, 0.14, 0.08)},
		{"a": 1.55, "b": 1.98, "h": hr, "pin": L.HR + o, "arc": Vector3(-0.05, 0.15, 0.10)}, {"a": 2.24, "b": 2.36, "h": swing, "in": "chest"}, {"a": 2.985, "b": 3.0, "h": K.grab(K.c3(HAUL, 3.1) + Vector3(0.0, 0.02, 0.05), Vector3(-0.10, -0.12, -1), Vector3(0, 1, 0), 0.15), "pin": Vector3.ZERO},
		{"a": GRAB, "b": DROP, "h": clasp(t, false), "pin": Vector3.ZERO, "arc": Vector3(0.10, -0.26, 0.04)}, {"a": 4.24, "b": 9.0, "h": "rifle"}]
	var lh := [{"a": -1.0, "b": 0.07, "h": "rifle", "arc": Vector3(0.05, -0.06, 0)}, {"a": 0.26, "b": 0.30, "h": K.off_hand(Vector3(0.16, -0.32, 0.02), Vector3(0.8, 0.2, 0.5), Vector3(-0.2, -1, 0.1)), "in": "chest"}, {"a": 0.54, "b": 0.62, "h": K.off_hand(Vector3(-0.12, -0.34, -0.12), Vector3(0.3, 0.0, -1), Vector3(-0.2, -1, 0)), "in": "chest"}, {"a": 0.84, "b": 1.10, "h": K.off_hand(Vector3(0.14, -0.32, 0.02), Vector3(0.7, 0.2, 0.5), Vector3(-0.2, -1, 0.1)), "in": "chest", "arc": Vector3(-0.05, -0.12, 0.10)},
		{"a": 1.57, "b": 2.03, "h": hl, "pin": L.HL + o, "arc": Vector3(0.0, -0.10, 0.10)}, {"a": 2.28, "b": 2.42, "h": K.off_hand(Vector3(0.24, -0.36, 0.14), Vector3(0.8, 0.1, -0.4), Vector3(0.1, -1, 0.1)), "in": "chest"}, {"a": 2.76, "b": 3.36, "h": brace, "pin": Vector3(0.10, 1.66, TOP), "arc": Vector3(0.06, 0.08, 0.04)}, {"a": 3.62, "b": 4.12, "h": K.off_hand(Vector3(0.14, -0.34, 0.0), Vector3(0.6, 0.1, -0.6), Vector3(0.1, -1, 0.1)), "in": "chest"}, {"a": 4.54, "b": 9.0, "h": "rifle"}]
	d["poler"] = K.c3([[0.0, -0.6, 0.6, -0.8], [0.40, -0.8, 0.9, 0.1], [0.66, -0.3, 0.6, -1.0], [1.55, -0.6, 0.5, -1.0], [1.76, -0.9, 0.35, 0.5], [2.02, -0.9, 0.40, 0.4], [2.40, 0.4, -0.9, -0.4], [2.80, 0.8, -0.6, 0.4], [3.70, 0.8, -0.7, 0.0], [4.16, 0.8, -0.9, 0.2], [4.52, 0.25, -0.42, -1.0]], t)
	d["polel"] = K.c3([[0.0, -0.2, -0.7, -1.0], [0.66, -0.3, -0.6, -1.0], [1.45, -0.6, -0.5, -1.0], [1.74, -0.9, -0.35, 0.5], [2.02, -0.9, -0.40, 0.2], [2.40, 0.4, 0.9, -0.4], [2.80, 0.6, 1.0, 0.3], [3.80, 0.6, 1.0, 0.0], [4.52, -0.15, 0.30, -1.0]], t)
	poles(d, R.ss(2.04, 2.18, t) * (1.0 - R.ss(2.55, 2.75, t)))
	d["lgrip"] = lerpf(0.60, 0.63, R.ss(1.0, 2.0, t))
	for i in 3:
		K.hang(d, [["r", hr.p, 1.55, 1.98], ["l", hl.p, 1.57, 2.03], ["r", clasp(t, false).p, GRAB, DROP]], t, 0.12, 0.14)
		K.fit(d, [])
	if t > 2.2:
		R.sight(d, Vector3(-1, 0, 0))
	else:
		K.gun(d, 0.0, Vector3(1, 0, 0), 0.0, L.LP, L.LD, L.LU)
	K.sling(d, R.ss(0.05, 0.46, t) * (1.0 - R.ss(4.20, 4.62, t)))
	K.hands(d, "r", rh, t, Vector3.ZERO, t < 2.2)
	K.hands(d, "l", lh, t)
	return R.full(d)

# ---------------------------------------------------------------- robot 1: braces, throws, turns, is hauled up
const BX := -0.45
const BP := [[0.0, PI, 0.0, 0.0], [0.62, PI, -0.30, 0.0], [0.90, PI, -0.42, 0.0], [1.08, PI, -0.42, 0.0], [1.18, PI, -0.50, 0.0], [1.34, PI, -0.22, 0.0], [1.50, PI, 0.02, 0.0], [1.68, PI + 0.25, -0.20, 0.0], [1.90, PI + 1.10, -0.25, 0.0], [2.16, PI + 2.30, -0.22, 0.0], [2.38, TAU - 0.10, -0.24, 0.0], [2.80, TAU - 0.05, -0.30, 0.0], [2.92, TAU, -0.36, 0.0], [3.12, TAU, 0.10, 0.0]]
const BC := [[0.0, PI + 0.12, -0.05, 0.0], [0.28, PI + 0.26, -0.12, 0.0], [0.60, PI + 0.05, -0.42, 0.0], [0.90, PI, -0.62, 0.0], [1.08, PI, -0.60, 0.0], [1.19, PI, -0.74, 0.0], [1.34, PI, -0.34, 0.0], [1.50, PI, 0.10, 0.0], [1.64, PI + 0.35, -0.10, 0.0], [1.84, PI + 1.45, -0.30, 0.0], [2.08, PI + 2.60, -0.30, 0.0], [2.32, TAU + 0.02, -0.26, 0.0], [2.78, TAU - 0.16, -0.16, 0.0], [2.92, TAU - 0.12, -0.34, 0.0], [3.10, TAU - 0.15, 0.12, 0.0]]
const BH := [[0.0, PI - 0.10, -0.10, 0.0], [0.30, PI, -0.06, 0.0], [0.80, PI, 0.04, 0.0], [1.08, PI, -0.02, 0.0], [1.20, PI, 0.05, 0.0], [1.40, PI, 0.75, 0.0], [1.54, PI, 0.95, 0.0], [1.72, PI + 1.10, 0.30, 0.0], [1.92, PI + 2.50, 0.10, 0.0], [2.12, TAU, 0.45, 0.0], [2.40, TAU + 0.16, 0.85, 0.0], [2.90, TAU + 0.16, 0.80, 0.0], [3.10, TAU + 0.05, 0.60, 0.0]]
const BPE := [[0.0, -0.45, 0.75, 1.115], [0.30, -0.45, 0.75, 1.10], [0.62, -0.47, 0.75, 0.82], [0.88, -0.47, 0.75, 0.715], [1.08, -0.47, 0.75, 0.715], [1.18, -0.47, 0.75, 0.660], [1.32, -0.47, 0.75, 0.84], [1.47, -0.45, 0.75, 1.085], [1.56, -0.46, 0.75, 1.10], [1.72, -0.54, 0.70, 0.92], [1.92, -0.63, 0.50, 0.86], [2.16, -0.66, 0.18, 0.92], [2.40, -0.60, 0.02, 0.90], [2.76, -0.58, 0.0, 0.86], [2.90, -0.56, 0.0, 0.70], [3.02, -0.48, 0.0, 1.08], [3.18, -0.36, 0.0, 1.72]]

static func robot1(t: float) -> Dictionary:
	if t >= 3.24:
		return late1(t)
	var d := {"pel": K.c3(BPE, t), "pB": K.trk(BP, t), "cB": K.trk(BC, t), "hB": K.trk(BH, t), "hoff": Vector3.ZERO}
	var wp := func(a: float, y: float, z: float) -> Dictionary:
		return {"d": a, "u": 9.0, "b": Vector3(-0.004, y, z), "q": [[a, K.wallb(Vector3(-1, 0, 0), Vector3(0, 0, 1), 0.25)]]}
	# facing the wall lane: R.ready() feet turned by half a turn
	var ls := [{"d": -1.0, "u": 0.40, "s": Vector3(BX - 0.09, 0.75 + 0.175, 0), "y": PI - 0.22, "h": 0.06}, {"d": 0.62, "u": 1.66, "s": Vector3(BX - 0.16, 0.75 + 0.27, 0), "y": PI - 0.35, "p": [[0.62, -0.2], [0.70, 0.0], [1.36, 0.0], [1.50, -0.30], [1.66, -0.10]], "h": 0.10},
		{"d": 1.94, "u": 2.22, "s": Vector3(-0.78, 0.44, 0), "y": PI + 1.75, "p": [[1.94, 0.12], [2.01, 0.0], [2.12, 0.0], [2.22, -0.5]], "h": 0.10}, {"d": 2.44, "u": 3.00, "s": Vector3(-0.44, -0.12, 0), "y": TAU - 0.06, "p": [[2.44, 0.1], [2.50, 0.0], [2.90, 0.0], [3.00, -0.75]], "h": 0.05}, wp.call(3.18, -0.13, 1.28)]
	var rs := [{"d": -1.0, "u": 0.56, "s": Vector3(BX + 0.09, 0.75 - 0.175, 0), "y": PI + 0.30, "h": 0.05}, {"d": 0.76, "u": 1.82, "s": Vector3(BX - 0.10, 0.75 - 0.28, 0), "y": PI + 0.38, "yk": [[1.56, PI + 0.38], [1.82, PI + 1.00]], "p": [[0.76, -0.15], [0.82, 0.0], [1.36, -0.02], [1.50, -0.30], [1.62, -0.05], [1.72, -0.05], [1.82, -0.5]], "h": 0.10},
		{"d": 2.10, "u": 2.98, "s": Vector3(-0.76, 0.17, 0), "y": TAU + 0.35, "p": [[2.10, -0.2], [2.18, 0.0], [2.88, 0.0], [2.98, -0.70]], "h": 0.05}, wp.call(3.20, 0.14, 1.36)]
	K.feet(d, "l", ls, t)
	K.feet(d, "r", rs, t)
	for q: Array in [["l", -1.0], ["r", 1.0]]:
		d["k" + q[0]] = (K.kbase(d, q[0]) + (d.pB as Basis).y * float(q[1]) * 0.30 * R.ss(0.4, 0.9, t) * (1.0 - R.ss(1.4, 1.7, t))).lerp(Vector3(0.25, float(q[1]) * 0.90, 0.35), R.ss(2.90, 3.12, t))
	K.gun_like(d, _ready())
	K.sling(d, R.ss(0.06, 0.52, t))
	d["poler"] = K.c3([[0.0, 0.6, -0.9, -0.5], [0.40, 0.8, -0.9, 0.1], [0.80, 0.4, -0.9, -0.5], [1.50, 0.5, -0.8, -0.6], [2.00, -0.2, -0.7, -0.8], [2.40, -0.5, 0.6, -0.9], [3.10, -0.3, 0.6, -1.0]], t)
	d["polel"] = K.c3([[0.0, 0.35, 1.0, -0.5], [0.80, 0.4, 0.9, -0.5], [1.50, 0.5, 0.8, -0.6], [2.00, 0.9, -0.2, -0.8], [2.40, -0.3, -0.6, -1.0]], t)
	poles(d, R.ss(1.50, 1.68, t) * (1.0 - R.ss(2.35, 2.55, t)))
	d["lgrip"] = 0.56
	var c := cup(t)
	var cr := {"p": c + Vector3(0.035, -0.085, 0.012), "x": Vector3(-0.30, 0.95, -0.10), "z": Vector3(0.0, -0.10, -1.0), "curl": 0.45}
	var cl := {"p": c + Vector3(0.020, 0.085, -0.016), "x": Vector3(-0.30, -0.95, -0.10), "z": Vector3(0.0, 0.10, -1.0), "curl": 0.45}
	var free_r := K.off_hand(Vector3(0.20, 0.32, -0.02), Vector3(0.8, -0.2, 0.3), Vector3(0, 1, 0.2))
	var free_l := K.off_hand(Vector3(0.20, -0.32, -0.02), Vector3(0.8, 0.2, 0.3), Vector3(0, -1, 0.2))
	var hr := [{"a": -1.0, "b": 0.53, "h": "rifle", "arc": Vector3(-0.05, -0.16, -0.05)}, {"a": 0.82, "b": 1.56, "h": cr}, {"a": 1.80, "b": 2.10, "h": free_r, "in": "chest"}, {"a": 2.62, "b": 2.86, "h": K.off_hand(Vector3(0.10, 0.22, 0.74), Vector3(0.15, 0.1, 1), Vector3(0, -1, 0), 0.1), "in": "chest"}, {"a": GRAB, "b": 9.0, "h": clasp(t, true)}]
	var hl := [{"a": -1.0, "b": 0.10, "h": "rifle", "arc": Vector3(-0.12, 0.05, 0.0)}, {"a": 0.78, "b": 1.56, "h": cl}, {"a": 1.84, "b": 2.16, "h": free_l, "in": "chest"}, {"a": 2.86, "b": 2.94, "h": K.off_hand(Vector3(0.22, -0.26, 0.12), Vector3(0.6, 0.1, 0.8), Vector3(0, -1, 0)), "in": "chest"}, {"a": 3.26, "b": 9.0, "h": L.hook(L.HL + Vector3(-L.W, 0, 0), 0.72, -1.0)}]
	for i in 3:
		K.hang(d, [["r", cr.p, 0.82, 1.56], ["l", cl.p, 0.78, 1.56], ["r", clasp(t, true).p, GRAB, 9.0]], t, 0.10, 0.14)
		K.fit(d, [])
	K.gun_like(d, _ready())
	K.sling(d, R.ss(0.06, 0.52, t))
	K.hands(d, "r", hr, t, Vector3.ZERO, false)
	K.hands(d, "l", hl, t, Vector3.ZERO, false)
	if t < 3.08:
		return R.full(d)
	var o := R.mix(d, late1(t), R.ss(3.08, 3.24, t))
	o.erase("pins")
	K.clamp_hand(o, "l")
	K.clamp_hand(o, "r")
	return o

## Elbows follow the turning chest (w) instead of the world.
static func poles(d: Dictionary, w: float) -> void:
	var c: Basis = d.cB
	d["poler"] = (d.poler as Vector3).lerp(c * Vector3(-0.7, 0.9, -0.7), w)
	d["polel"] = (d.polel as Vector3).lerp(c * Vector3(-0.7, -0.9, -0.7), w)

static func _ready() -> Dictionary:
	return R.ready()

static func late1(t: float) -> Dictionary:
	var q := t - SB
	var g := L.ground(q)
	var d := K.moved(L.pose(q), Vector3(g.x - L.W, g.y, L.lift(q)))
	d.erase("root")
	if t < 4.34:
		var h := clasp(minf(t, DROP), true)
		if t > DROP:
			var s := R.ss(DROP, 4.34, t)
			h = R.mix_item(h, R.grip(d, d.rh, "r"), s)
			h.p = (h.p as Vector3) + Vector3(-0.08, 0.26, 0.12) * sin(PI * s)
		d["rh"] = h
		(d.pins as Dictionary).erase("hand r")
		K.clamp_hand(d, "r")
	return d

static func squad(t: float) -> Array:
	return [robot0(t), robot1(t)]

static func boxes(_t: float) -> Array:
	return [[Vector3(1.0, 0.75, TOP * 0.5), Vector3(1.0, 1.45, TOP * 0.5)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var b: Array = boxes(t)[0]
	R.block(S, T, b[0] - Vector3(0, 0, 0.09), b[1] - Vector3(0.03, 0.03, 0.09))
	R.block(S, T, Vector3((b[0] as Vector3).x, (b[0] as Vector3).y, TOP - 0.09), Vector3(1.0, 1.45, 0.09))

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	K.dust(S, Vector3(X0 + 3.75, YA - 0.085, 0), t - 1.0, 0.13, Vector3(-0.12, 0, 0), 0.45)
	K.dust(S, Vector3(-0.52, 1.0, 0), t - 1.18, 0.12, Vector3(-0.05, 0.06, 0), 0.5)
	K.dust(S, Vector3(-0.60, 0.05, 0), t - 3.0, 0.16, Vector3(-0.08, 0, 0), 0.5)
	K.dust(S, Vector3(-0.02, -0.13, 1.3), t - 3.2, 0.08, Vector3(-0.08, 0, -0.10), 0.45)
