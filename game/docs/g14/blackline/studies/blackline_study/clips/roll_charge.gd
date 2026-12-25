extends RefCounted
## Bowls a fragmentation charge round a door corner. R.combat() beside a wall on its left -> drops low, takes the charge, arms it -> bowling lunge, underarm, released on its edge at floor height
## -> the charge leans into the curve, rolls through the gap, rings down like a coin -> robot back against the wall, turned away -> blast in the room, dust out of the gap -> in, rifle first, turning left.
## Ends exactly in R.combat() turned a quarter to the left, 1.78 m on and 0.98 m to the left (inside the gap).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const G = preload("../gear.gd")
const C = preload("../charge_fx.gd")
const V = preload("../victims.gd")
const LEN := 4.2
const TOUCH := 0.40
const OFF := 0.48
const REL := 1.18
const BANG := 2.46
const Z := Vector3(0, 0, 1)
const O := Vector3(1.78, -0.98, 0)      # where it ends
const WY := -0.56                       # wall face toward the robot
const WT := 0.20
const D0 := 1.16                        # the gap
const D1 := 2.40
const HEAD := [[2.72, 0.0], [2.98, -0.42], [3.20, -1.05], [3.42, -1.60], [3.52, -1.585], [3.70, -PI * 0.5]]
const GX := [[2.60, 0.0, 0.0], [2.90, 0.42, 0.0], [3.16, 1.12, -0.06], [3.40, 1.62, -0.34], [3.64, 1.78, -0.80], [3.86, 1.78, -0.98]]
# hips: world
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.07, -0.050, 0.0, 0.930], [0.22, -0.060, 0.0, 0.680], [0.36, -0.080, 0.0, 0.525], [0.44, -0.080, 0.0, 0.515], [0.74, -0.075, 0.0, 0.525], [0.92, -0.060, 0.010, 0.560], [1.06, 0.090, 0.0, 0.455], [1.18, 0.250, -0.020, 0.375], [1.28, 0.290, -0.020, 0.385], [1.46, 0.170, 0.0, 0.450],
	[1.70, -0.090, 0.0, 0.505], [1.80, -0.105, 0.0, 0.490], [1.94, -0.100, 0.0, 0.500], [2.44, -0.100, 0.0, 0.496], [2.51, -0.120, 0.012, 0.474], [2.62, -0.090, 0.0, 0.520], [2.76, 0.110, 0.0, 0.730], [2.92, 0.460, 0.0, 0.900], [3.04, 0.780, 0.0, 0.925], [3.16, 1.100, -0.050, 0.915], [3.28, 1.390, -0.160, 0.930], [3.40, 1.600, -0.330, 0.915], [3.52, 1.720, -0.560, 0.930], [3.64, 1.780, -0.760, 0.920], [3.76, 1.785, -0.900, 0.925], [3.90, 1.780, -0.950, 0.935], [4.05, 1.780, -0.925, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.34, 0.22, -0.34, 0.0], [0.74, 0.22, -0.34, 0.0], [0.92, 0.55, -0.30, 0.0], [1.06, 0.36, -0.50, 0.04], [1.18, -0.02, -0.66, 0.06], [1.30, -0.10, -0.60, 0.04], [1.72, 0.20, -0.30, 0.0], [2.44, 0.22, -0.30, 0.0], [2.80, 0.05, -0.28, 0.0], [3.10, 0.20, -0.22, 0.0], [3.60, 0.22, -0.18, 0.0], [3.95, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.16, 0.38, -0.56, 0.0], [0.36, 0.44, -0.78, 0.04], [0.58, 0.42, -0.76, 0.04], [0.76, 0.40, -0.80, 0.0], [0.94, 0.78, -0.82, 0.10], [1.08, 0.40, -1.14, 0.16], [1.18, 0.02, -1.26, 0.20], [1.28, -0.22, -1.14, 0.12], [1.46, -0.10, -0.92, 0.02], [1.72, 0.30, -0.74, 0.0], [2.00, 0.42, -0.86, 0.04], [2.44, 0.44, -0.84, 0.04], [2.51, 0.48, -0.98, 0.06], [2.64, 0.36, -0.70, 0.0], [2.90, 0.34, -0.52, 0.0], [3.30, 0.36, -0.47, 0.0], [3.95, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.02, -0.20, 0.1587], [0.28, 0.0, -0.16, 0.0], [0.50, -0.05, -0.10, 0.0], [0.62, 0.18, -0.62, 0.0], [0.76, 0.18, -0.60, 0.0], [0.90, -0.06, -0.06, 0.0], [1.10, -0.10, -0.16, 0.0], [1.28, -0.18, -0.12, 0.0], [1.44, -0.32, -0.10, 0.0], [1.66, -0.16, -0.14, 0.0], [1.90, 0.70, -0.52, 0.08], [2.42, 0.80, -0.56, 0.08], [2.51, 0.90, -0.72, 0.10], [2.62, 0.50, -0.30, 0.04], [2.76, 0.02, -0.12, 0.10], [2.92, 0.02, -0.20, 0.1587]]
const HO := [[0.04, 0.045, 0.060, -0.062], [0.22, 0.02, 0.0, 0.0], [2.62, 0.02, 0.0, 0.0], [2.90, 0.045, 0.060, -0.062]]
const GW := [[0.02, 1.0], [0.26, 0.0], [2.62, 0.0], [2.90, 1.0]]
const FL := [{"d": -1.0, "u": 0.80, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[0.70, 0.0], [0.80, -0.20]], "h": 0.07},
	{"d": 1.03, "u": 1.44, "s": Vector3(0.60, -0.11, 0), "y": -0.02, "p": [[1.03, 0.18], [1.09, 0.0], [1.36, 0.0], [1.44, 0.10]], "h": 0.05},
	{"d": 1.68, "u": 2.90, "s": Vector3(0.16, -0.13, 0), "y": -0.05, "p": [[1.68, -0.20], [1.74, 0.0], [2.70, 0.0], [2.90, -0.65]], "h": 0.10, "tk": 0.3},
	{"d": 3.13, "u": 3.37, "s": Vector3(1.24, -0.10, 0), "y": -0.42, "p": [[3.13, 0.14], [3.18, 0.0], [3.27, 0.0], [3.37, -0.55]], "h": 0.08, "tk": 0.25},
	{"d": 3.58, "u": 3.80, "s": Vector3(1.64, -0.80, 0), "y": -1.52, "p": [[3.58, 0.12], [3.63, 0.0], [3.72, 0.0], [3.80, -0.35]], "h": 0.05},
	{"d": 3.96, "u": 9.0, "s": Vector3(1.66, -1.25, 0), "y": -0.04 - PI * 0.5, "p": [[3.96, 0.10], [4.02, 0.0]]}]
const FR := [{"d": -1.0, "u": 2.68, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.06, 0.0], [0.34, -0.60], [0.78, -0.60], [0.94, -0.45], [1.18, -1.02], [1.36, -1.00], [1.72, -0.60], [2.48, -0.60], [2.68, -0.90]], "yk": [[0.06, 0.55], [0.34, 0.40], [0.94, 0.42], [1.18, 0.10], [1.72, 0.35], [2.52, 0.35], [2.68, 0.15]], "h": 0.10, "tk": 0.3},
	{"d": 2.92, "u": 3.16, "s": Vector3(0.66, 0.13, 0), "y": -0.02, "p": [[2.92, 0.14], [2.97, 0.0], [3.06, 0.0], [3.16, -0.60]], "h": 0.08, "tk": 0.25},
	{"d": 3.36, "u": 3.62, "s": Vector3(1.78, -0.02, 0), "y": -0.95, "p": [[3.36, 0.12], [3.41, 0.0], [3.52, 0.0], [3.62, -0.45]], "yk": [[3.535, -0.95], [3.62, -1.20]], "h": 0.06},
	{"d": 3.80, "u": 9.0, "s": Vector3(1.93, -0.67, 0), "y": 0.55 - PI * 0.5, "p": [[3.80, -0.12], [3.87, 0.0]]}]
# the charge: chest frame while it is carried, then the ground's own frame for the swing
const IT := [[0.66, Vector3(0.20, 0.46, 0.02), Vector3(0.75, 0.0, -0.66), Vector3(0.10, 0.98, 0.10)], [0.80, Vector3(0.28, 0.30, 0.06), Vector3(0.80, -0.25, -0.55), Vector3(0.25, 0.92, 0.10)]]
const SW := [[0.78, Vector3(0.36, 0.34, 0.52), Vector3(0.45, -0.10, -0.88), Vector3(0.10, 0.99, 0.0)], [0.94, Vector3(-0.240, 0.460, 0.760), Vector3(-0.72, 0.10, -0.68), Vector3(0.10, 0.99, 0.0)], [1.00, Vector3(-0.220, 0.450, 0.690), Vector3(-0.62, 0.10, -0.78), Vector3(0.10, 0.99, 0.0)], [1.10, Vector3(0.330, 0.310, 0.220), Vector3(0.25, 0.02, -0.96), Vector3(0.0, 1.0, 0.0)],
	[REL, Vector3(0.760, 0.250, 0.066), Vector3(0.86, 0.0, -0.50), Vector3(0.0, 1.0, 0.0)], [1.27, Vector3(1.050, 0.130, 0.300), Vector3(0.90, -0.22, 0.36), Vector3(0.10, 0.97, 0.20)], [1.38, Vector3(0.940, 0.080, 0.520), Vector3(0.80, -0.40, 0.44), Vector3(0.20, 0.90, 0.35)], [1.52, Vector3(0.62, 0.14, 0.62), Vector3(0.80, -0.40, 0.30), Vector3(0.30, 0.90, 0.20)]]
const EL := [[0.0, -0.35, 0.70, -0.80], [0.38, -0.70, 1.00, -0.10], [0.60, -0.70, 1.00, -0.20], [0.80, -0.60, 1.00, -0.40], [1.18, -0.50, 1.00, -0.10], [1.40, -0.60, 1.00, -0.30], [1.62, -0.45, 0.85, -0.60]]
const GUN := [[0.0, Vector3(0.215, 0.02, -0.08), Vector3(0.30, -0.09, 0.95), Vector3(-0.94, 0.0, 0.25)], [2.60, Vector3(0.215, 0.02, -0.08), Vector3(0.30, -0.09, 0.95), Vector3(-0.94, 0.0, 0.25)], [2.8, Vector3(0.205, 0.10, 0.03), Vector3(0.55, -0.30, 0.75), Vector3(-0.70, 0.10, 0.60)]]

static func info() -> Dictionary:
	return {"title": "Charge round the corner", "len": LEN, "loop": false, "cw": 84, "ch": 58, "px": 0.5, "py": 0.62}

static func ground(t: float) -> Vector2:
	var a := K.ch(GX, t)
	return Vector2(a[0], a[1])

static func body(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var ay: float = K.c1(HEAD, t)
	var hip: float = K.c1(HEAD, t - 0.05)
	var early: float = K.c1(HEAD, t + 0.03)
	var hold := R.ss(1.9, 2.05, t) * (1.0 - R.ss(2.3, 2.42, t))
	var br := sin(t * 6.0) * hold
	var walk := R.ss(2.80, 3.0, t) * (1.0 - R.ss(3.6, 3.85, t))
	var st := sin(TAU * (t - 2.92) / 0.44) * walk      # sways over the foot that carries
	var d := {"pel": K.c3(PEL, t) - g + Vector3(0.018 * st, 0, 0).rotated(Z, ay + PI * 0.5) + Z * 0.002 * br}
	d["pB"] = Basis(Z, hip) * K.trk(PT, t) * Basis(Vector3(1, 0, 0), 0.03 * st)
	d["cB"] = Basis(Z, 0.5 * early + 0.5 * hip) * K.trk(CT, t) * Basis(Vector3(0, 1, 0), -0.006 * br)
	d["hB"] = Basis(Z, ay) * K.trk(HT, t)
	d["hoff"] = K.c3(HO, t).rotated(Z, ay)
	K.step(d, "l", FL, t, g)
	K.step(d, "r", FR, t, g)
	var low := R.ss(0.08, 0.32, t) * (1.0 - R.ss(2.60, 2.86, t))
	var lunge := R.ss(0.90, 1.14, t) * (1.0 - R.ss(1.36, 1.62, t))
	d["kl"] = K.kdef(d, "l").lerp(Vector3(1.0, -0.30, 0.30), low).lerp(Vector3(1.0, -0.75, 0.35), lunge)
	d["kr"] = K.kdef(d, "r").lerp(Vector3(1.0, 0.50, -0.10), low).lerp(Vector3(1.0, 0.12, -0.60), lunge)
	K.kfloor(d, "r", 0.075)
	return d

static func item(d: Dictionary, t: float) -> Dictionary:
	var w := R.ss(0.72, 0.86, t)
	var a := C.held(d, 2, OFF, IT, t) if w < 1.0 else {}
	if w <= 0.0:
		return a
	var b := C.track(Transform3D.IDENTITY, SW, t)
	return b if w >= 1.0 else R.mix_item(a, b, w)

static func pose(t: float) -> Dictionary:
	var ay: float = K.c1(HEAD, t)
	var d := body(t)
	var w: float = K.c1(GW, t)
	d["lgrip"] = 0.63
	C.gun(d, w, Vector3(cos(ay), sin(ay), 0), 0.0, GUN, t)
	d["polel"] = (C.chest(d).basis * Vector3(0.05, -0.80, -0.75)).lerp(Vector3(0.15, -0.30, -1.0).rotated(Z, ay), w)
	d["poler"] = (C.chest(d).basis * K.c3(EL, t)).lerp(Vector3(-0.25, 0.42, -1.0).rotated(Z, ay), w)
	if t > 0.12 and t < 1.72:
		var h := C.hand(item(d, t), K.c1([[TOUCH - 0.02, 0.12], [TOUCH + 0.08, 0.62], [REL - 0.02, 0.60], [REL + 0.03, 0.08], [1.50, 0.25]], t))
		h.p = C.reach(d, "r", h).p
		var a := R.ss(0.12, TOUCH, t) * (1.0 - R.ss(1.44, 1.70, t))
		if a < 1.0:
			h = R.mix_item(R.grip(d, "rifle", "r"), h, a)
			if t < 1.0:
				h.p += C.chest(d).basis * Vector3(-0.04, 0.24, -0.04) * sin(PI * a)
				h = C.reach(d, "r", h)
		d["rh"] = h
	return d

# ---------------------------------------------------------------- the charge
static func path() -> Array:
	var it := item(pose(REL), REL)
	return C.bowl("roll_charge", Vector3(it.p.x, it.p.y, 0), 0.06, 3.7, 1.9, [[0.0, 0.0], [0.38, -0.25], [0.62, -1.25], [1.75, -1.30], [2.05, -0.5], [2.6, -0.9]], 0.86, 0.46, it.x)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	var d := pose(t)
	G.mount(S, T, d, ["smoke", "breach", "frag" if t < OFF else ""])
	var arm := R.ss(0.62, 0.78, t)
	if t >= OFF and t < REL:
		G.charge(S, T, item(d, t), "frag", {"armed": arm})
	elif t >= REL and t < BANG:
		var x := C.at(path(), t - REL)
		x.origin -= g
		G.charge(S, T, x, "frag", {"armed": 1.0, "lit": 1.0 if t < 1.9 else (1.0 if fposmod(t * 11.0, 1.0) < 0.5 else 0.25)})
		G.shade(S, Vector3(x.origin.x, x.origin.y, 0), 0.06, 0.30)
	for i in 5:
		var u := REL + 0.10 + 0.12 * i
		K.dust(S, C.at(path(), u - REL).origin * Vector3(1, 1, 0) - g, t - u, 0.05, Vector3(0, 0, 0.02), 0.30, 0.09)
	var p: Vector3 = C.at(path(), BANG - REL).origin
	C.scorch(S, T, p - g, 0.42, t - BANG)
	C.frag(S, T, p - g, t - BANG)
	var a := t - BANG
	if a > 0.045:
		C.bank(S, p + Vector3(0.05, 0.30, 0) - g, Vector3(1.05, 0.85, 1.25), t, 1.0 - exp(-7.0 * a), 34, 0.18 * (1.0 - 0.35 * R.ss(0.8, 1.8, a)), Color(0.55, 0.56, 0.50), 0.36, 3.0)
		for i in 16:      # the room breathes out through the gap
			var h := C.hs(i, 21.0)
			var b := a - 0.03 - 0.05 * h
			if b < 0.0 or b > 1.3:
				continue
			var o := 1.0 - exp(-3.6 * b)
			var q := Vector3(lerpf(D0 + 0.15, D1 - 0.15, C.hs(i, 22.0)), WY - WT, 0.15 + 1.0 * C.hs(i, 23.0)) + Vector3((h - 0.5) * 0.9, 0.35 + 0.95 * h, 0.25) * o
			R.puff(R.M.part(S, 8), q - g, 0.13 + 0.34 * o, Color(0.58, 0.58, 0.50, 0.15 * pow(1.0 - b / 1.3, 1.1)))
		for i in 6:      # grit shaken off the top of the wall, beside the robot
			K.dust(S, Vector3(-1.0 + 0.42 * i, WY - 0.05, top(-1.0 + 0.42 * i)) - g, a - 0.02 - 0.01 * i, 0.09, Vector3(0, 0.16, -0.10), 0.6, 0.12)
	for q in [[2.92, FR[1].s], [3.13, FL[3].s], [3.36, FR[2].s]]:
		K.dust(S, (q[1] as Vector3) - g, t - float(q[0]), 0.10, Vector3(-0.05, 0, 0), 0.35, 0.08)

# ---------------------------------------------------------------- the wall with its gap, and a man in the room
const WALL := [[-1.70, -0.55, 1.62], [-0.55, 0.10, 1.74], [0.10, 0.72, 1.56], [0.72, D0, 1.70], [D1, 2.78, 1.50], [2.78, 3.30, 1.18]]
static func top(x: float) -> float:
	for q in WALL:
		if x >= float(q[0]) and x < float(q[1]):
			return q[2]
	return 0.0

static func walls(t: float) -> Array:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	return WALL.map(func(q): return [Vector3((q[0] + q[1]) * 0.5, WY - WT * 0.5, q[2] * 0.5) - g, Vector3((q[1] - q[0]) * 0.5, WT * 0.5, q[2] * 0.5)])

static var fallen := []
static var gun := []
static func man(t: float) -> Dictionary:
	var home := V.place(PI * 0.80, Vector3(2.95, -1.95, 0))
	if t > BANG + 0.02:
		if fallen.is_empty():
			var p0 := man(BANG + 0.02)
			fallen = V.ragdoll(p0, {"all": Vector3(1.15, -0.45, 1.3), "crown": Vector3(0.6, -0.2, 0.0)}, 1.9, {"tone": 0.30, "fade": 0.2})
			gun = V.toss(V.gun_x(p0), Vector3(0.7, -0.2, 1.3), Vector3(1.0, 2.0, -3.0), 1.9)
		var m := V.at(fallen, t - BANG - 0.02)
		V.put_gun(m, V.at_x(gun, t - BANG - 0.02))
		return m
	var see := R.ss(1.72, 1.92, t)
	var q := V.full({"pel": Vector3(-0.08, 0.02, 0.80), "ppitch": -0.15, "cpitch": -0.30, "cyaw": 0.15, "hyaw": 0.25, "hpitch": -0.62, "fl": Vector3(0.05, -0.12, 0), "fr": Vector3(-0.05, 0.12, 0), "rp": Vector3(0.16, 0.15, 1.16), "rd": Vector3(0.55, -0.62, -0.30), "ru": Vector3(0.2, -0.3, 0.9)})
	var p := R.mix(V.stand(), q, see)
	p.hyaw = float(p.hyaw) + 0.25 * sin(t * 1.6) * (1.0 - see)
	p["root"] = home
	return p

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, ground(t).y, 0)
	for q in walls(t):
		R.block(S, T, q[0], q[1], R.CONCRETE, 0.02)
	for q in [[2.62, -0.36, 0.13], [2.86, -0.30, 0.09], [-1.35, -0.38, 0.10], [3.12, -0.42, 0.07]]:
		R.block(S, T, Vector3(q[0], q[1], float(q[2]) * 0.8) - g, Vector3(q[2], float(q[2]) * 0.8, float(q[2]) * 0.8), R.CONCRETE, 0.03)
	if not V.none():
		var m := man(t)
		m["root"] = Transform3D(Basis.IDENTITY, -g) * (m.get("root", Transform3D.IDENTITY) as Transform3D)
		V.build(S, T, m)
