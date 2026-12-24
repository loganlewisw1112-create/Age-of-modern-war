extends RefCounted
## An enemy grenade bounces in and rolls to a stop at its feet: one glance, a flat side-foot kick off the planted left leg, the grenade skips back the way it came -> robot already turned and low when it bursts -> aiming again.
## R.combat() to R.combat(), no travel.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const G = preload("../gear.gd")
const C = preload("../charge_fx.gd")
const V = preload("../victims.gd")
const LEN := 3.3
const TH := 0.12             # leaves his hand
const HIT := 1.40            # boot meets it
const BANG := 2.06
const AT := Vector3(0.360, 0.075, 0.034)      # where it lies when the boot comes
const END := Vector3(4.02, 0.16, 0.034)
const Z := Vector3(0, 0, 1)
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.86, -0.055, 0.0, 0.945], [0.98, -0.030, -0.030, 0.922], [1.12, 0.050, -0.085, 0.905], [1.26, 0.130, -0.112, 0.900], [HIT, 0.175, -0.112, 0.925], [1.50, 0.180, -0.100, 0.940], [1.64, 0.090, -0.020, 0.840], [1.80, 0.000, 0.080, 0.580], [1.90, -0.015, 0.100, 0.495], [2.00, -0.015, 0.100, 0.512], [2.06, -0.015, 0.100, 0.510],
	[2.13, -0.045, 0.125, 0.470], [2.28, -0.030, 0.105, 0.505], [2.36, -0.030, 0.090, 0.500], [2.56, -0.040, 0.030, 0.800], [2.70, -0.048, 0.0, 0.957], [2.80, -0.057, 0.0, 0.942], [2.92, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.90, 0.24, -0.16, 0.0], [1.06, 0.36, -0.12, -0.02], [1.24, 0.66, -0.12, -0.05], [HIT, 0.20, 0.02, -0.08], [1.50, -0.04, 0.10, -0.08], [1.64, 0.50, -0.06, -0.02], [1.84, 1.36, -0.32, 0.0], [2.34, 1.36, -0.32, 0.0], [2.56, 0.66, -0.26, 0.0], [2.72, 0.24, -0.15, 0.0], [2.84, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.88, 0.36, -0.46, 0.0], [1.04, 0.30, -0.40, -0.02], [1.24, 0.06, -0.36, -0.10], [HIT, 0.34, -0.30, -0.12], [1.50, 0.46, -0.18, -0.10], [1.64, 0.80, -0.36, -0.03], [1.86, 1.52, -0.60, 0.04], [2.06, 1.54, -0.58, 0.04], [2.13, 1.60, -0.72, 0.08], [2.32, 1.50, -0.58, 0.02], [2.56, 0.84, -0.56, 0.0], [2.74, 0.36, -0.45, 0.0], [2.86, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.02, -0.20, 0.1587], [0.80, 0.02, -0.20, 0.1587], [0.90, 0.05, -0.66, 0.04], [1.00, 0.06, -0.84, 0.0], [1.30, 0.10, -1.02, 0.0], [HIT, 0.10, -0.92, 0.0], [1.50, 0.06, -0.30, 0.0], [1.60, 0.14, -0.12, 0.0], [1.84, 1.70, -0.46, 0.04], [2.05, 1.86, -0.58, 0.06], [2.13, 1.98, -0.76, 0.08], [2.30, 1.40, -0.40, 0.04], [2.46, 0.40, -0.16, 0.06], [2.66, 0.02, -0.20, 0.1587]]
const HO := [[0.80, 0.045, 0.060, -0.062], [0.96, 0.02, 0.0, 0.0], [2.44, 0.02, 0.0, 0.0], [2.70, 0.045, 0.060, -0.062]]
const GW := [[0.86, 1.0], [1.08, 0.0], [2.44, 0.0], [2.74, 1.0]]
const GUN := [[0.0, Vector3(0.205, 0.150, 0.030), Vector3(0.20, -0.62, 0.76), Vector3(-0.62, 0.38, 0.56)], [1.24, Vector3(0.215, 0.140, 0.010), Vector3(0.20, -0.62, 0.76), Vector3(-0.62, 0.38, 0.56)], [1.50, Vector3(0.225, 0.110, 0.030), Vector3(0.26, -0.72, 0.64), Vector3(-0.55, 0.40, 0.60)], [1.80, Vector3(0.235, 0.120, 0.150), Vector3(0.16, -0.60, 0.78), Vector3(-0.62, 0.38, 0.56)], [2.40, Vector3(0.235, 0.120, 0.150), Vector3(0.16, -0.60, 0.78), Vector3(-0.62, 0.38, 0.56)]]
const FL := [{"d": -1.0, "u": 9.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[1.44, 0.0], [1.54, -0.30], [1.86, -0.42], [2.34, -0.42], [2.60, -0.25], [2.70, 0.0]], "yk": [[1.455, -0.04], [1.84, 1.02], [2.34, 1.02], [2.66, -0.04]]}]

static func info() -> Dictionary:
	return {"title": "Grenade back to sender", "len": LEN, "loop": false, "cw": 108, "ch": 58, "px": 0.5, "py": 0.60}

static func rfoot() -> Array:
	return [{"d": -1.0, "u": 1.12, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.96, 0.0], [1.12, -0.70]],
			"via": [[0.20, Vector3(-0.560, 0.230, 0.230), K.trn(0.85, -0.70, 0)], [0.325, Vector3(-0.210, 0.150, 0.070), K.trn(1.22, -0.12, 0)], [0.412, Vector3(0.262, 0.070, 0.022), K.trn(1.36, 0.04, 0)], [0.56, Vector3(0.760, -0.015, 0.270), K.trn(1.20, 0.18, 0)], [0.76, Vector3(0.330, 0.270, 0.220), K.trn(1.40, -0.25, 0)]]},
		{"d": 1.80, "u": 2.40, "s": Vector3(-0.30, 0.44, 0), "y": 1.72, "p": [[1.80, -0.35], [1.88, -0.15], [2.10, -0.15], [2.40, -0.45]], "h": 0.07},
		{"d": 2.60, "u": 9.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[2.60, -0.25], [2.70, 0.0]]}]

static func pose(t: float) -> Dictionary:
	var hold := 1.0 - R.ss(0.7, 0.85, t)
	var d := {"pel": K.c3(PEL, t), "pB": K.trk(PT, t), "cB": K.trk(CT, t) * Basis(Vector3(0, 1, 0), -0.004 * sin(t * 5.7) * hold), "hB": K.trk(HT, t), "hoff": K.c3(HO, t)}
	K.feet(d, "l", FL, t)
	K.feet(d, "r", rfoot(), t)
	var low := R.ss(1.62, 1.84, t) * (1.0 - R.ss(2.38, 2.60, t))
	var sw := R.ss(1.06, 1.22, t) * (1.0 - R.ss(1.58, 1.76, t))
	d["kl"] = K.kbase(d, "l").normalized().lerp(Vector3(0.75, 0.55, 0.30), low)
	d["kr"] = K.kbase(d, "r").normalized().lerp(Vector3(0.85, 0.62, 0.10), sw).lerp(Vector3(-0.35, 1.0, -0.10), low)
	K.fit(d, [])
	K.kfloor(d, "l", 0.07)
	K.kfloor(d, "r", 0.07)
	var w: float = K.c1(GW, t)
	d["lgrip"] = lerpf(0.58, 0.63, w)
	C.gun(d, w, Vector3(1, 0, 0), 0.0, GUN, t)
	d["polel"] = (C.chest(d).basis * Vector3(-0.10, -0.80, -0.75)).lerp(Vector3(0.15, -0.30, -1.0), w)
	d["poler"] = (C.chest(d).basis * Vector3(-0.45, 0.85, -0.60)).lerp(Vector3(-0.25, 0.42, -1.0), w)
	return d

# ---------------------------------------------------------------- the grenade
static func inn() -> Array:
	return C.disc("kick_in", Transform3D(K.trn(0.4, 0.3, 1.1), Vector3(3.53, -0.80, 1.82)), Vector3(-3.05, 1.18, 1.30), Vector3(3.0, -12.0, 2.0), 1.4, 0.34, 0.45, 0.030, 0.036, 0.62)

static func out() -> Array:
	return C.disc("kick_out", nade(HIT), Vector3(8.6, 0.25, 1.35), Vector3(1.0, 24.0, 3.0), 0.8, 0.36, 0.35, 0.030, 0.036, 0.80)

static func nade(t: float) -> Transform3D:
	if t <= HIT:
		var a := inn()
		var x := C.at(a, t - TH)
		var e: Vector3 = AT - C.at(a, HIT - TH).origin
		x.origin += e * R.ss(0.82, HIT, t) * Vector3(1, 1, 0)
		return x
	var a := out()
	var x := C.at(a, t - HIT)
	var e: Vector3 = END - C.at(a, BANG - HIT).origin
	x.origin += e * (t - HIT) / (BANG - HIT) * Vector3(1, 1, 0)
	return x

static var OL := [Color8(26, 30, 22), Color8(38, 44, 31), Color8(54, 62, 43), Color8(70, 80, 56), Color8(90, 102, 72), Color8(136, 148, 110)]
static func draw_nade(S: Array, T: Dictionary, x: Transform3D) -> void:
	var pt := R.M.part(S, 6)
	var u := x.basis.z
	R.M.cyl(pt, T, x.origin - u * 0.004, u, 0.031, 0.024, 10, OL, {"edge": false}, 0.0, 0.024)
	R.M.cyl(pt, T, x.origin - u * 0.026, u, 0.020, 0.010, 10, OL, {"edge": false}, 0.0, 0.031)
	R.M.cyl(pt, T, x.origin + u * 0.030, u, 0.012, 0.012, 8, R.STEEL, {"edge": false})
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		R.M.dline(pt, T, x * Vector3(cos(a) * 0.032, sin(a) * 0.032, 0.006), x * Vector3(cos(b) * 0.032, sin(b) * 0.032, 0.006), Color8(196, 170, 60))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	G.mount(S, T, pose(t), ["smoke", "emp", "frag"])
	if t > TH and t < BANG:
		var x := nade(t)
		draw_nade(S, T, x)
		G.shade(S, x.origin * Vector3(1, 1, 0), 0.045, 0.32 * clampf(1.0 - x.origin.z, 0.0, 1.0))
	for q in C.knocks(inn(), 3):
		var u := TH + float(q[0])
		if u < HIT:
			K.dust(S, nade(u).origin * Vector3(1, 1, 0), t - u, 0.09, Vector3(-0.08, 0.02, 0), 0.4)
	K.dust(S, AT * Vector3(1, 1, 0) + Vector3(-0.12, 0, 0), t - HIT, 0.13, Vector3(0.35, 0, 0.03), 0.45, 0.12)      # the boot scuffs the ground
	for q in C.knocks(out(), 3):
		var u := HIT + float(q[0])
		if u < BANG:
			K.dust(S, nade(u).origin * Vector3(1, 1, 0), t - u, 0.10, Vector3(0.25, 0, 0), 0.4)
	K.dust(S, Vector3(-0.30, 0.44, 0), t - 1.80, 0.15, Vector3(-0.05, 0.05, 0), 0.5)
	C.scorch(S, T, END, 0.42, t - BANG)
	C.frag(S, T, END, t - BANG)

# ---------------------------------------------------------------- the man who threw it
const HOME := Vector3(3.95, -0.66, 0)
static var fallen := []
static var gun := []
static func man(t: float) -> Dictionary:
	if t > BANG + 0.02:
		if fallen.is_empty():
			var p0 := man(BANG + 0.02)
			fallen = V.ragdoll(p0, {"all": Vector3(0.2, -1.1, 1.4)}, 1.4, {"tone": 0.30, "fade": 0.5})
			gun = V.toss(V.gun_x(p0), Vector3(-0.2, -0.8, 1.5), Vector3(1.0, 2.0, -3.0), 1.4)
		var m := V.at(fallen, t - BANG - 0.02)
		V.put_gun(m, V.at_x(gun, t - BANG - 0.02))
		return m
	var base := {"fl": Vector3(0.24, -0.12, 0), "fr": Vector3(-0.24, 0.14, 0), "flyaw": -0.05, "fryaw": 0.6, "polel": Vector3(-0.3, -0.8, -0.8), "poler": Vector3(-0.3, 1.0, -0.2)}
	var th0 := V.full(base.merged({"pel": Vector3(-0.05, 0, 0.86), "pyaw": 0.6, "cyaw": 0.75, "cpitch": 0.05, "hyaw": 0.0, "hpitch": 0.05, "rp": Vector3(0.10, -0.10, 1.08), "rd": Vector3(0.55, -0.50, 0.45), "ru": Vector3(-0.4, 0, 0.9), "rh": {"p": Vector3(-0.32, 0.32, 1.70), "x": Vector3(-0.5, 0, 0.85), "z": Vector3(-0.8, 0, -0.5), "curl": 0.7}}))
	var th1 := V.full(base.merged({"pel": Vector3(0.05, 0, 0.86), "pyaw": 0.1, "cyaw": 0.0, "cpitch": -0.20, "hyaw": 0.0, "hpitch": 0.0, "rp": Vector3(0.08, -0.12, 1.04), "rd": Vector3(0.45, -0.60, 0.40), "ru": Vector3(-0.4, 0, 0.9), "rh": {"p": Vector3(0.36, 0.15, 1.72), "x": Vector3(0.3, 0, 0.95), "z": Vector3(-0.95, 0, 0.3), "curl": 0.4}}))
	var th2 := V.full(base.merged({"pel": Vector3(0.09, 0, 0.80), "pyaw": -0.1, "cyaw": -0.35, "cpitch": -0.50, "hyaw": 0.05, "hpitch": -0.05, "rp": Vector3(0.08, -0.12, 0.98), "rd": Vector3(0.45, -0.60, 0.40), "ru": Vector3(-0.4, 0, 0.9), "rh": {"p": Vector3(0.46, -0.08, 1.10), "x": Vector3(0.8, -0.3, -0.5), "z": Vector3(0.4, 0.2, 0.9), "curl": 0.3}}))
	var duck := V.full(base.merged({"pel": Vector3(-0.10, 0, 0.42), "pyaw": 0.3, "ppitch": -0.2, "cyaw": 0.3, "cpitch": -0.45, "hyaw": 0.05, "hpitch": 0.0, "frpitch": -0.7, "rp": Vector3(0.14, 0.13, 0.78), "rd": Vector3(0.55, -0.45, 0.62), "ru": Vector3(-0.4, 0, 0.9)}))
	var see := V.full(base.merged({"pel": Vector3(-0.14, -0.02, 0.50), "pyaw": 0.0, "ppitch": -0.15, "cyaw": -0.45, "cpitch": -0.30, "croll": 0.15, "hyaw": -1.1, "hpitch": -0.45, "frpitch": -0.6, "rp": Vector3(0.13, 0.10, 0.88), "rd": Vector3(0.50, 0.10, 0.75), "ru": Vector3(-0.5, 0, 0.7)}))
	var up := V.full(base.merged({"pel": Vector3(-0.10, 0.16, 0.74), "pyaw": 0.5, "ppitch": -0.25, "cyaw": 0.6, "cpitch": -0.45, "croll": 0.25, "hyaw": -0.8, "hpitch": -0.40, "rp": Vector3(0.14, 0.22, 1.04), "rd": Vector3(0.50, 0.0, 0.70), "ru": Vector3(-0.5, 0, 0.7)}))
	var p := R.keys([[0.0, th0], [TH, th1, "i"], [0.26, th2, "o"], [0.62, duck], [1.62, duck], [1.78, see, "o"], [1.88, see], [2.06, up, "i"]], t)
	p["root"] = V.place(PI, HOME)
	return p

static func walls(_t: float) -> Array:
	return []

static func props(S: Array, T: Dictionary, t: float) -> void:
	for i in 3:
		R.block(S, T, Vector3(3.36, -0.98 + 0.47 * i - 0.10, 0.20), Vector3(0.16, 0.23, 0.20), R.CONCRETE, 0.05)
		if i < 2:
			R.block(S, T, Vector3(3.36, -0.85 + 0.47 * i, 0.59), Vector3(0.15, 0.23, 0.19), R.CONCRETE, 0.05)
	if V.none():
		return
	if t <= TH:
		var h: Dictionary = V.frames(man(t)).hand_r
		draw_nade(S, T, Transform3D(K.trn(0.4, 0.3, 1.1), B.bp(h, Vector3(0.09, 0.0, -0.03))))
	V.build(S, T, man(t))
