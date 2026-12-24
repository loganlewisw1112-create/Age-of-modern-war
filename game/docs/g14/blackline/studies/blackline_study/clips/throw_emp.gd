extends RefCounted
## EMP charge lobbed at a rival machine that keeps firing. R.combat() over a 1.28 m wall -> drops under it, takes and arms the charge -> underarm lob from the kneel, never above the wall
## -> turns its back, head down, optics shut -> pulse: the rival locks in mid burst, its lights die, it tips over stiff -> up behind the sight, two aimed shots into it -> R.combat(). No travel.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const G = preload("../gear.gd")
const C = preload("../charge_fx.gd")
const V = preload("../victims.gd")
const LEN := 4.8
const TOUCH := 0.43
const OFF := 0.52
const REL := 1.40
const BANG := 2.60
const TIP := 2.90            # it starts to go over
const SHOTS := [3.46, 3.70]
const TRACER := [0]
const Z := Vector3(0, 0, 1)
const AIM := [[3.10, 0.0], [3.40, -0.052], [3.48, -0.045], [3.66, 0.058], [3.72, 0.062], [4.10, 0.12], [4.45, 0.0]]
const PIT := [[3.14, 0.0], [3.40, -0.078], [3.48, -0.080], [3.66, -0.115], [3.72, -0.118], [4.10, -0.135], [4.45, 0.0]]
const WX := 0.84
const WT := 0.21
const WH := 1.28
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.07, -0.050, 0.0, 0.930], [0.20, -0.090, 0.0, 0.690], [0.33, -0.130, 0.0, 0.478], [0.39, -0.135, 0.0, 0.460], [0.50, -0.130, 0.004, 0.474], [0.94, -0.130, 0.004, 0.472], [1.10, -0.175, 0.020, 0.445], [1.22, -0.160, 0.020, 0.455], [1.40, -0.060, -0.010, 0.535], [1.48, -0.050, -0.012, 0.530],
	[1.66, -0.090, 0.040, 0.490], [1.86, -0.120, 0.100, 0.500], [1.98, -0.120, 0.105, 0.482], [2.10, -0.120, 0.105, 0.492], [2.60, -0.120, 0.105, 0.484], [2.66, -0.130, 0.110, 0.474], [2.84, -0.120, 0.100, 0.488], [2.96, -0.115, 0.080, 0.520], [3.16, -0.070, 0.015, 0.830], [3.28, -0.048, 0.0, 0.957], [3.38, -0.057, 0.0, 0.942], [3.48, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.33, 0.34, -0.26, 0.0], [0.92, 0.34, -0.26, 0.0], [1.12, 0.60, -0.20, 0.02], [1.24, 0.52, -0.20, 0.02], [1.40, 0.02, -0.20, -0.04], [1.50, 0.02, -0.22, -0.03], [1.70, 0.80, -0.26, 0.0], [1.92, 1.62, -0.30, 0.0], [2.82, 1.62, -0.30, 0.0], [3.02, 0.90, -0.26, 0.0], [3.26, 0.24, -0.15, 0.0], [3.38, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.18, 0.40, -0.54, 0.0], [0.36, 0.52, -0.62, 0.05], [0.60, 0.54, -0.58, 0.05], [0.80, 0.34, -0.62, 0.0], [0.92, 0.36, -0.60, 0.0], [1.12, 0.92, -0.50, 0.20], [1.24, 0.80, -0.48, 0.20], [1.40, -0.02, -0.34, 0.02], [1.50, -0.10, -0.42, -0.04], [1.70, 0.90, -0.56, 0.0], [1.96, 2.02, -0.62, 0.03], [2.58, 2.04, -0.62, 0.03], [2.66, 2.08, -0.74, 0.05], [2.84, 2.00, -0.60, 0.02], [3.04, 1.05, -0.54, 0.0], [3.26, 0.36, -0.45, 0.0], [3.40, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.02, -0.20, 0.1587], [0.10, 0.02, -0.18, 0.12], [0.34, 0.06, -0.22, 0.0], [0.60, 0.10, -0.24, 0.0], [0.72, 0.32, -0.62, 0.06], [0.92, 0.32, -0.62, 0.06], [1.08, 0.02, 0.06, 0.0], [1.36, 0.0, 0.10, 0.0], [1.52, 0.10, 0.02, 0.0], [1.70, 1.30, -0.20, 0.0], [1.96, 2.50, -0.50, 0.04], [2.58, 2.54, -0.56, 0.04], [2.66, 2.58, -0.74, 0.06], [2.82, 2.46, -0.46, 0.03], [3.00, 0.90, -0.12, 0.04], [3.20, 0.02, -0.20, 0.1587]]
const HO := [[0.04, 0.045, 0.060, -0.062], [0.22, 0.02, 0.0, 0.0], [2.94, 0.02, 0.0, 0.0], [3.22, 0.045, 0.060, -0.062]]
const FL := [{"d": -1.0, "u": 0.10, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[0.05, 0.0], [0.10, -0.10]], "h": 0.035},
	{"d": 0.29, "u": 3.00, "s": Vector3(0.05, -0.15, 0), "y": -0.06, "p": [[0.29, -0.15], [0.35, 0.0], [1.50, 0.0], [1.60, -0.30], [1.90, -0.45], [2.84, -0.45], [3.00, -0.35]], "yk": [[1.50, -0.06], [1.90, 1.25], [2.84, 1.25], [3.00, 0.75]], "h": 0.10},
	{"d": 3.18, "u": 9.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[3.18, 0.10], [3.24, 0.0]]}]
const FR := [{"d": -1.0, "u": 1.58, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.06, 0.0], [0.33, -0.62], [1.10, -0.62], [1.40, -0.75], [1.58, -0.80]], "yk": [[0.06, 0.55], [0.33, 0.40], [1.14, 0.40], [1.40, 0.25]]},
	{"d": 1.84, "u": 2.88, "s": Vector3(-0.34, 0.44, 0), "y": 2.00, "p": [[1.84, -0.30], [1.92, -0.10], [2.70, -0.10], [2.88, -0.45]], "h": 0.06},
	{"d": 3.10, "u": 9.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[3.10, -0.35], [3.24, 0.0]], "h": 0.05}]
const IT := [[0.74, Vector3(0.02, 0.500, -0.020), Vector3(0.55, 0.10, -0.80), Vector3(-0.25, 0.95, 0.0)], [0.87, Vector3(0.340, 0.185, 0.120), Vector3(0.62, -0.62, 0.48), Vector3(0.55, 0.78, 0.30)], [0.96, Vector3(0.345, 0.180, 0.130), Vector3(0.60, -0.62, 0.50), Vector3(0.60, 0.76, 0.26)]]
const SW := [[0.94, Vector3(0.10, 0.52, 0.80), Vector3(0.10, 0.20, -0.97), Vector3(0.10, 0.99, 0.1)], [1.12, Vector3(-0.500, 0.500, 0.760), Vector3(-0.75, 0.10, -0.62), Vector3(0.10, 0.99, 0.0)], [1.20, Vector3(-0.440, 0.500, 0.650), Vector3(-0.62, 0.05, -0.78), Vector3(0.10, 0.99, 0.0)], [1.30, Vector3(0.020, 0.470, 0.540), Vector3(0.30, 0.0, -0.95), Vector3(0.05, 0.99, 0.0)],
	[REL, Vector3(0.390, 0.380, 0.900), Vector3(0.80, -0.10, 0.58), Vector3(0.05, 0.98, 0.10)], [1.475, Vector3(0.455, 0.270, 1.130), Vector3(0.40, -0.15, 0.90), Vector3(0.10, 0.97, 0.20)], [1.62, Vector3(0.330, 0.300, 1.000), Vector3(0.55, -0.40, 0.70), Vector3(0.30, 0.90, 0.30)], [1.80, Vector3(0.10, 0.45, 0.90), Vector3(0.20, 0.50, 0.70), Vector3(-0.30, 0.90, 0.30)]]
const EL := [[0.0, -0.35, 0.70, -0.80], [0.40, -0.70, 1.00, -0.10], [0.62, -0.70, 1.00, -0.20], [0.80, -0.40, 0.90, -0.60], [1.12, -0.40, 1.00, 0.10], [1.40, -0.40, 1.00, -0.50], [1.70, -0.45, 0.85, -0.60]]
const GUN := [[0.0, Vector3(0.220, 0.130, 0.020), Vector3(-0.15, -0.66, 0.73), Vector3(-0.62, 0.50, 0.40)], [1.10, Vector3(0.220, 0.100, 0.020), Vector3(-0.10, -0.66, 0.73), Vector3(-0.62, 0.50, 0.40)], [1.50, Vector3(0.220, 0.100, 0.020), Vector3(-0.15, -0.66, 0.73), Vector3(-0.62, 0.50, 0.40)], [1.86, Vector3(0.235, 0.120, 0.130), Vector3(0.16, -0.60, 0.78), Vector3(-0.62, 0.38, 0.56)], [3.00, Vector3(0.235, 0.120, 0.130), Vector3(0.10, -0.60, 0.78), Vector3(-0.62, 0.38, 0.56)]]
const GW := [[0.02, 1.0], [0.26, 0.0], [3.00, 0.0], [3.28, 1.0]]

static func info() -> Dictionary:
	return {"title": "Lights out", "len": LEN, "loop": false, "cw": 108, "ch": 62, "px": 0.5, "py": 0.60}

static func pitch(b: Basis, t: float, k: float) -> Basis:
	return Basis(Vector3(0, 1, 0), -k * K.c1(PIT, t)) * b

static func body(t: float) -> Dictionary:
	var ay: float = K.c1(AIM, t)
	var early: float = K.c1(AIM, t + 0.03)
	var k := K.kicks(SHOTS, t, 0.040)
	var slow := K.kicks(SHOTS, t, 0.11) * (1.0 - R.ss(4.4, 4.7, t))
	var hold := R.ss(0.45, 0.6, t) * (1.0 - R.ss(0.9, 1.0, t)) + R.ss(2.0, 2.2, t) * (1.0 - R.ss(2.5, 2.58, t))
	var br := sin(t * 5.6) * hold
	var d := {"pel": K.c3(PEL, t) + Vector3(-0.002 * slow, 0, 0.002 * br)}
	d["pB"] = Basis(Z, 0.38 * early) * pitch(K.trk(PT, t), t, 0.4)
	d["cB"] = Basis(Z, 0.4 * early + 0.6 * ay + 0.010 * k) * pitch(K.trk(CT, t), t, 0.85) * Basis(Vector3(0, 1, 0), -0.012 * slow - 0.006 * br)
	d["hB"] = Basis(Z, ay) * pitch(K.trk(HT, t), t, 1.0)
	d["hoff"] = K.c3(HO, t).rotated(Z, ay)
	K.step(d, "l", FL, t)
	K.step(d, "r", FR, t)
	var low := R.ss(0.08, 0.32, t) * (1.0 - R.ss(1.54, 1.96, t))
	var turn := R.ss(1.54, 1.96, t) * (1.0 - R.ss(2.88, 3.12, t))
	d["kl"] = K.kdef(d, "l").lerp(Vector3(1.0, -0.30, 0.30), low).lerp(Vector3(0.45, 0.85, 0.20), turn)
	d["kr"] = K.kdef(d, "r").lerp(Vector3(1.0, 0.55, -0.10), low).lerp(Vector3(-0.70, 0.90, 0.0), turn)
	K.kfloor(d, "l", 0.07)
	K.kfloor(d, "r", 0.07)
	d["lit"] = K.c1([[2.36, 1.0], [2.42, 0.0], [2.86, 0.0], [2.90, 0.7], [2.93, 0.2], [2.98, 1.0]], t)      # optics shut for the pulse
	return d

static func item(d: Dictionary, t: float) -> Dictionary:
	var w := R.ss(0.92, 1.06, t)
	var a := C.held(d, 2, OFF, IT, t) if w < 1.0 else {}
	if w <= 0.0:
		return a
	var b := C.track(Transform3D.IDENTITY, SW, t)
	return b if w >= 1.0 else R.mix_item(a, b, w)

static func pose(t: float) -> Dictionary:
	var ay: float = K.c1(AIM, t)
	var k := K.kicks(SHOTS, t, 0.040)
	var slow := K.kicks(SHOTS, t, 0.11) * (1.0 - R.ss(4.4, 4.7, t))
	var d := body(t)
	var w: float = K.c1(GW, t)
	var up: float = K.c1(PIT, t) + 0.006 * k + 0.009 * slow - 0.03 * sin(PI * R.ss(3.14, 3.38, t))
	d["lgrip"] = 0.63
	C.gun(d, w, Vector3(cos(ay) * cos(up), sin(ay) * cos(up), sin(up)), 0.016 * k, GUN, t)
	d["polel"] = (C.chest(d).basis * Vector3(-0.10, -0.80, -0.75)).lerp(Vector3(0.15, -0.30, -1.0).rotated(Z, ay), w)
	d["poler"] = (C.chest(d).basis * K.c3(EL, t)).lerp(Vector3(-0.25, 0.42, -1.0).rotated(Z, ay), w)
	if t > 0.12 and t < 1.86:
		var h := C.hand(item(d, t), K.c1([[TOUCH - 0.02, 0.12], [TOUCH + 0.08, 0.62], [REL - 0.015, 0.62], [REL + 0.03, 0.10], [1.70, 0.25]], t))
		h.p = C.reach(d, "r", h).p
		var a := R.ss(0.12, TOUCH, t) * (1.0 - R.ss(1.56, 1.84, t))
		if a < 1.0:
			h = R.mix_item(R.grip(d, "rifle", "r"), h, a)
			if t < 1.0:
				h.p += C.chest(d).basis * Vector3(-0.04, 0.24, -0.04) * sin(PI * a)
				h = C.reach(d, "r", h)
		d["rh"] = h
	return d

# ---------------------------------------------------------------- the charge
static func flight() -> Array:
	var d := pose(REL)
	return C.disc("throw_emp", G.X(item(d, REL)), Vector3(2.80, -0.50, 4.55), Vector3(0.6, 7.0, 1.5), 1.6)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := pose(t)
	G.mount(S, T, d, ["smoke", "frag", "emp" if t < OFF else ""])
	var arm := R.ss(0.82, 0.96, t)
	if t >= OFF and t < REL:
		G.charge(S, T, item(d, t), "emp", {"armed": arm, "t": t})
	elif t >= REL:
		var x := C.at(flight(), minf(t, BANG) - REL)
		G.charge(S, T, x, "emp", {"armed": 1.0 if t < BANG else 0.0, "lit": 1.0 if t < BANG else 0.0, "t": t})
		G.shade(S, Vector3(x.origin.x, x.origin.y, 0), 0.07, 0.30 * clampf(1.0 - x.origin.z * 0.6, 0.0, 1.0))
	for q in C.knocks(flight(), 2):
		if REL + float(q[0]) < BANG:
			K.dust(S, q[1], t - REL - float(q[0]), 0.09, Vector3(0.10, 0, 0), 0.4)
	C.emp(S, T, C.at(flight(), BANG - REL).origin, t - BANG, 2.3)
	R.shots(S, T, t, 0.0, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)))
	for i in ERA.size():
		C.chip(S, T, ERA[i][1], ERA[i][2], t - float(ERA[i][0]) - 0.01, i + 3)

const ERA := [[0.16, Vector3(1.05, -0.35, 1.22), Vector3(1, 0, 0.6)], [0.27, Vector3(0.94, 0.22, 1.28), Vector3(0.2, 0, 1)], [0.38, Vector3(1.05, 0.05, 1.16), Vector3(1, 0, 0.6)], [0.96, Vector3(0.95, -0.12, 1.28), Vector3(0.2, 0, 1)], [1.07, Vector3(1.05, 0.32, 1.20), Vector3(1, 0, 0.6)], [1.18, Vector3(0.92, 0.10, 1.28), Vector3(0.1, 0, 1)],
	[1.70, Vector3(1.05, 0.20, 1.10), Vector3(1, 0, 0.6)], [1.81, Vector3(0.96, -0.30, 1.28), Vector3(0.2, 0, 1)], [1.92, Vector3(1.05, -0.08, 1.24), Vector3(1, 0, 0.6)], [2.36, Vector3(0.94, 0.28, 1.28), Vector3(0.2, 0, 1)], [2.47, Vector3(1.05, 0.06, 1.18), Vector3(1, 0, 0.6)], [2.58, Vector3(1.05, -0.22, 1.12), Vector3(1, 0, 0.6)]]

# ---------------------------------------------------------------- the rival machine
const HOME := Vector3(3.72, -0.42, 0)
const DIR := Vector3(0.22, 0.975, 0)      # the way it goes over
static var fallc := []
static var flat := 0.0
static func stiff(t: float) -> Dictionary:      # its last pose, held for good
	var p := V.aim()
	var j := R.ss(BANG, BANG + 0.05, t)      # every motor pulls at once, then nothing moves
	p.cpitch = float(p.cpitch) + 0.11 * j
	p.hpitch = float(p.hpitch) + 0.16 * j
	p.hroll = float(p.hroll) - 0.10 * j
	p.rp += Vector3(-0.012, 0, 0.022) * j
	p.rd = (Vector3(1, 0, 0) + Vector3(0, 0.03, 0.10) * j).normalized()
	return p

static func over(a: float) -> Transform3D:      # turned by a about the edge of its feet
	var pv := HOME + Vector3(0, 0.17, 0)
	return Transform3D(Basis(IDENT_AXIS(), a), pv) * Transform3D(Basis.IDENTITY, -pv) * V.place(PI + 0.06, HOME)

static func IDENT_AXIS() -> Vector3:
	return Vector3(0, 0, 1).cross(DIR).normalized()

static func lowest(a: float) -> float:
	var p := stiff(9.0)
	p["root"] = over(a)
	var q := V.points(p)
	var m := 9.0
	for i in q.size():
		m = minf(m, q[i].z - (0.03 if i > 17 else (0.07 if i >= 10 else 0.11)))
	return m

static func angle(t: float) -> float:
	if fallc.is_empty():
		flat = 1.0
		while flat < 1.7 and lowest(flat) > 0.0:
			flat += 0.01
		var a := 0.015
		var w := 0.42
		for i in 480:
			fallc.append(a)
			for s in 4:
				w += 7.4 * sin(a) / 480.0
				a += w / 480.0
				if a > flat:
					a = flat
					w = -0.16 * w if w > 0.35 else 0.0
	return fallc[clampi(int((t - TIP) * 120.0), 0, fallc.size() - 1)] * R.ss(TIP - 0.10, TIP, t)

static func man(t: float) -> Dictionary:
	var p := stiff(t)
	var live := 1.0 - R.ss(BANG - 0.01, BANG, t)
	var k := 0.0
	for q in ERA:
		var a := t - float(q[0])
		if a >= 0.0 and a < 0.2:
			k += exp(-a / 0.035)
	p.rp += Vector3(-0.014 * k * live, 0, 0)
	p.cyaw = float(p.cyaw) + 0.012 * sin(t * 3.1) * live
	p["root"] = over(angle(t) if t > TIP - 0.10 else 0.0)
	p["die"] = K.c1([[BANG, 0.0], [BANG + 0.02, 1.0], [BANG + 0.06, 1.0], [BANG + 0.08, 0.25], [BANG + 0.12, 1.0], [BANG + 0.20, 1.0], [BANG + 0.22, 0.6], [BANG + 0.25, 1.0]], t)
	return p

static func walls(_t: float) -> Array:
	return [[Vector3(WX + WT * 0.5, 0.0, WH * 0.5), Vector3(WT * 0.5, 1.15, WH * 0.5)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	R.block(S, T, Vector3(WX + WT * 0.5, 0.0, WH * 0.5), Vector3(WT * 0.5, 1.15, WH * 0.5))
	if V.none():
		return
	V.kind = "robot"
	var m := man(t)
	for i in SHOTS.size():      # holes where the two rounds went in
		if t > SHOTS[i] + 0.01:
			m["wet"] = m.get("wet", []) + [["chest", V.STERNUM + Vector3(0, 0.03 - 0.07 * i, -0.08 + 0.12 * i), Vector3(1, 0, 0), 0.032]]
	V.build(S, T, m)
	for q in ERA:
		var a := t - float(q[0])
		if a >= 0.0 and a < 0.035:
			var f: Dictionary = V.frames(man(t)).rifle
			C.flash(S, T, B.bp(f, Vector3(0.84, 0, 0)), B.bd(f, Vector3(1, 0, 0)), a)
	if t > BANG and t < BANG + 1.0:
		var f := V.frames(m)
		var am := 1.0 - 0.85 * R.ss(BANG + 0.10, BANG + 1.0, t)
		C.arcs(S, T, [f.knee_l, f.hip_l, B.bp(f.chest, Vector3(0.13, -0.10, 0.10)), B.bp(f.chest, Vector3(0.12, 0.08, 0.28)), f.shoulder_r, f.elbow_r, f.wrist_r], t, am, 3)
		C.arcs(S, T, [f.shoulder_l, B.bp(f.head, Vector3(0.10, -0.05, 0.08)), B.bp(f.head, Vector3(0.10, 0.06, 0.18)), B.bp(f.rifle, Vector3(0.30, 0, 0.03)), B.bp(f.rifle, Vector3(0.65, 0, 0.02))], t, am * 0.8, 11)
	var land := TIP
	for i in fallc.size():
		if float(fallc[i]) >= flat - 0.001:
			land = TIP + i / 120.0
			break
	if t > land and land > TIP:
		V.thud(S, (V.pt(m, "chest", Vector3.ZERO)) * Vector3(1, 1, 0) + DIR * 0.1, t - land, 0.28)
		V.thud(S, (V.frames(m).hip_l as Vector3) * Vector3(1, 1, 0), t - land, 0.20)
	for i in SHOTS.size():
		V.hurt(S, T, V.pt(man(SHOTS[i]), "chest", V.STERNUM), Vector3(-1, 0, 0.3), t - SHOTS[i] - 0.01, 1.0, i + 2)
