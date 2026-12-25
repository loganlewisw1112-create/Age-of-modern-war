extends RefCounted
## Down a fast-rope from 4.4 m: rope between the boots, gloves braking; lands heavy, takes the rifle off its back while it steps clear of the rope, eye in the sight, gun up on the landing zone.
## Starts already sliding (rifle slung), ends exactly in R.combat() at (GE, GY) from the rope. The rope stands at the world origin.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 3.1
const H0 := 4.4
const V := 4.5
const VT := 1.4              # speed at touch-down
const TB := 0.55             # brakes from here
const TC := TB + (H0 - V * TB) / ((V + VT) * 0.5)
const GE := 0.85
const GY := 0.45
const PX := [[0.0, -0.30, 0.0], [0.6, -0.31, 0.0], [0.95, -0.335, 0.03], [TC, -0.30, 0.12], [1.40, -0.27, 0.19], [1.60, -0.16, 0.25], [1.85, 0.16, 0.35], [2.10, 0.52, 0.425], [2.35, GE - 0.050, GY], [2.60, GE - 0.055, GY]]
const PT := [[0.0, 0.05, 0.02, 0.0], [0.55, -0.05, 0.02, 0.0], [0.90, -0.02, 0.20, 0.0], [TC, 0.0, 0.02, 0.0], [TC + 0.20, 0.0, -0.42, 0.0], [1.60, 0.05, -0.30, 0.0], [1.90, 0.10, -0.20, 0.0], [2.20, 0.22, -0.16, 0.0], [2.55, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.08, -0.12, 0.0], [0.55, -0.06, -0.12, 0.0], [0.90, -0.04, 0.05, 0.0], [TC, -0.04, -0.16, 0.0], [TC + 0.22, -0.08, -0.52, 0.0], [1.60, 0.06, -0.50, 0.0], [1.90, 0.30, -0.46, 0.0], [2.20, 0.38, -0.44, 0.0], [2.55, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.12, -0.52, 0.0], [0.40, -0.05, -0.55, 0.0], [0.80, 0.20, -0.42, 0.0], [TC, 0.12, -0.50, 0.0], [1.36, 0.0, -0.10, 0.0], [1.52, 0.25, -0.04, 0.0], [1.76, 0.12, -0.06, 0.0], [2.08, 0.02, -0.18, 0.12], [2.35, 0.02, -0.20, K.HROLL]]
const HO := [[0.0, 0.02, 0.0, 0.0], [1.60, 0.02, 0.0, 0.0], [2.12, 0.045, 0.060, -0.062]]
const ZR := [[0.0, 0.76], [0.50, 0.74], [0.92, 0.84], [TC, 0.76], [1.36, 0.76]]      # gloves above the hips
const ZL := [[0.0, 0.52], [0.50, 0.50], [0.92, 0.61], [TC, 0.48], [1.40, 0.50]]

static func info() -> Dictionary:
	return {"title": "Fast rope", "len": LEN, "loop": false, "cw": 58, "ch": 100, "px": 0.40, "py": 0.88}

static func high(t: float) -> float:
	if t < TB:
		return H0 - V * t
	var u := minf((t - TB) / (TC - TB), 1.0)
	return maxf(0.0, H0 - V * TB - (TC - TB) * (V * u - (V - VT) * u * u * 0.5))

static func pz(t: float) -> float:
	if t < TC:
		return high(t) + K.c1([[0.0, 0.900], [0.55, 0.900], [0.95, 0.850], [TC - 0.02, 0.945]], t)
	return K.c1([[TC - 0.05, 0.945 + 0.075], [TC, 0.945], [TC + 0.05, 0.860], [TC + 0.21, 0.660], [TC + 0.32, 0.655], [1.75, 0.800], [2.0, 0.900], [2.25, 0.950], [2.50, 0.945]], t)

static func ground(t: float) -> Vector2:
	return Vector2(GE, GY) * R.ss(1.36, 2.42, t)

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var xy := K.c3(PX.map(func(q): return [q[0], q[1], q[2], 0.0]), t)
	var pel := Vector3(xy.x, xy.y, pz(t))
	var d := {"pel": pel - g, "pB": K.trk(PT, t), "cB": K.trk(CT, t), "hB": K.trk(HT, t), "hoff": K.c3(HO, t)}
	var on := func(s: float) -> Dictionary:      # boot clamped on the rope, sliding with the body
		var b := K.bas(Vector3(0.93, s * 0.16, -0.36), Vector3(0.36, -s * 0.30, 0.90))
		return {"d": -1.0, "u": TC - 0.17, "b": Vector3.ZERO, "mv": func(u: float) -> Vector3: return Vector3(0.055, s * 0.066, high(u) + 0.03 + 0.03 * s), "q": [[0.0, b], [1.0, b]], "h": Vector3(0, 0, 0.02)}
	K.feet(d, "l", [on.call(-1.0), {"d": TC, "u": 1.84, "s": Vector3(-0.24, 0.03, 0), "y": 0.10, "p": [[TC, -0.30], [TC + 0.05, 0.0], [1.62, 0.0], [1.84, -0.62]], "h": Vector3(-0.02, 0.07, 0.12), "tk": 0.2}, {"d": 2.14, "u": 9.0, "s": Vector3(GE + 0.27, GY - 0.12, 0), "y": -0.04, "p": [[2.14, 0.16], [2.20, 0.0], [2.26, 0.0]]}], t, g)
	K.feet(d, "r", [on.call(1.0), {"d": TC + 0.03, "u": 1.50, "s": Vector3(-0.34, 0.37, 0), "y": 0.42, "p": [[TC + 0.03, -0.35], [TC + 0.08, 0.0], [1.36, 0.0], [1.50, -0.55]], "h": 0.10, "tk": 0.2}, {"d": 1.80, "u": 9.0, "s": Vector3(GE - 0.31, GY + 0.15, 0), "y": 0.55, "p": [[1.80, 0.14], [1.87, 0.0], [2.05, -0.14], [2.22, 0.0], [2.28, 0.0]]}], t, g)
	var kn := 1.0 - R.ss(TC - 0.1, TC + 0.25, t)
	d["kl"] = K.kbase(d, "l").lerp(Vector3(0.75, -0.62, 0.30), kn)
	d["kr"] = K.kbase(d, "r").lerp(Vector3(0.75, 0.62, 0.30), kn)
	K.fit(d, [])
	var w := R.ss(1.6, 2.2, t)
	d["lgrip"] = 0.63
	d["poler"] = K.c3([[0.0, -0.3, 0.7, -0.8], [1.00, -0.3, 0.7, -0.8], [1.24, -0.2, 1.0, -0.15], [1.36, -0.3, 1.0, -0.1], [1.62, -0.9, 0.40, 0.4], [1.86, -0.8, 0.9, 0.2], [2.22, -0.25, 0.42, -1.0]], t)
	d["polel"] = Vector3(-0.3, -0.7, -0.8).lerp(Vector3(0.15, -0.30, -1.0), w)
	var hr := K.grab(Vector3(0, 0, pel.z + K.c1(ZR, t)), Vector3(0.90, -0.30, 0.12), Vector3(0.25, 1.0, 0.0))
	var hl := K.grab(Vector3(0, 0, pel.z + K.c1(ZL, t)), Vector3(0.90, 0.30, 0.10), Vector3(0.25, -1.0, 0.0))
	var up := 1.0 - R.ss(1.62, 2.16, t)
	for n in 2:
		R.sight(d, Vector3(1, 0, 0))
		K.sling(d, up)
		K.hands(d, "r", [{"a": -1.0, "b": 1.34, "h": hr, "arc": Vector3(-0.06, 0.24, 0.06)}, {"a": 1.63, "b": 9.0, "h": "rifle"}], t, g, false)
		K.hands(d, "l", [{"a": -1.0, "b": 1.42, "h": hl, "arc": Vector3(0.06, -0.10, 0.0)}, {"a": 1.72, "b": 1.76, "h": K.off_hand(Vector3(0.22, -0.26, 0.08), Vector3(0.9, 0.2, 0.2), Vector3(-0.2, -1, 0.3)), "in": "chest"}, {"a": 2.10, "b": 9.0, "h": "rifle"}], t, g, false)
		if n == 0 and t > TC - 0.1:
			K.hang(d, [["r", (hr.p as Vector3) - g, -1.0, 1.34], ["l", (hl.p as Vector3) - g, -1.0, 1.42]], t, 0.0, 0.12)
	return R.full(d)

static func rope(z: float, t: float) -> Vector3:      # let go, it swings a little and hangs still
	var u := t - 1.42
	var a := 0.10 * sin(u * 5.0) * exp(-u * 1.6) if u > 0.0 else 0.0
	return Vector3(-0.4 * a, -a, 0) * sin(clampf(z / 11.0, 0.0, 1.0) * PI) + Vector3(0, 0, z)

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	for i in 44:
		K.rod(S, T, rope(i * 0.25, t) - g, rope((i + 1) * 0.25, t) - g, 0.021, R.CONCRETE, 7)
	for i in 14:         # the tail lies on the ground
		var a := i * 0.62
		var q := func(b: float) -> Vector3: return Vector3(0.11 * sin(b) * (1.0 + 0.05 * b), -0.11 + 0.11 * cos(b) * (1.0 + 0.05 * b), 0.022 + 0.004 * b)
		K.rod(S, T, q.call(a) - g, q.call(a + 0.62) - g, 0.021, R.CONCRETE, 6)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	for i in 5:          # hot gloves: a thread of smoke stays where they brake
		var tb := 0.62 + i * 0.11
		K.dust(S, Vector3(0, 0, pz(tb) + K.c1(ZR, tb)) - g, t - tb, 0.06, Vector3(-0.03, 0, 0.12), 0.55, 0.16)
	K.dust(S, Vector3(-0.15, 0.03, 0) - g, t - TC, 0.16, Vector3(0.08, -0.12, 0), 0.6)
	K.dust(S, Vector3(-0.28, 0.40, 0) - g, t - TC - 0.03, 0.16, Vector3(-0.08, 0.14, 0), 0.6)
