extends RefCounted
## Fragmentation charge over the wall. R.combat() aimed over a 1.28 m wall -> drops under it, right hand to the dock, arms the charge -> drives up, strides, throws overarm -> down and braced, turned away -> blast
## -> up behind the sight, two aimed shots into the dust -> R.combat(). Feet travel nowhere: same spot at both ends.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const G = preload("../gear.gd")
const C = preload("../charge_fx.gd")
const V = preload("../victims.gd")
const LEN := 4.6
const TOUCH := 0.43          # hand on the charge
const OFF := 0.52            # leaves the magnet
const REL := 1.64            # leaves the hand
const BANG := 2.78

const SHOTS := [3.66, 3.92]
const TRACER := [0]

const AIM := [[3.44, 0.0], [3.60, 0.158], [3.65, 0.150], [4.12, 0.150], [4.34, 0.0]]
const WX := 0.84
const WT := 0.21
const WH := 1.28
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.07, -0.050, 0.0, 0.930], [0.20, -0.090, 0.0, 0.690], [0.33, -0.130, 0.0, 0.478], [0.39, -0.135, 0.0, 0.460], [0.50, -0.130, 0.004, 0.474], [0.80, -0.128, 0.004, 0.476], [1.06, -0.130, 0.004, 0.472], [1.16, -0.165, 0.012, 0.448],
	[1.34, -0.165, 0.030, 0.760], [1.47, -0.060, 0.012, 0.915], [1.60, 0.095, -0.020, 0.945], [1.70, 0.150, -0.030, 0.890], [1.84, 0.040, -0.012, 0.650], [1.98, -0.105, 0.0, 0.475], [2.05, -0.115, 0.0, 0.456], [2.18, -0.110, 0.0, 0.472], [2.76, -0.112, 0.0, 0.468], [2.83, -0.135, 0.004, 0.446], [2.96, -0.120, 0.0, 0.468], [3.06, -0.110, 0.0, 0.456],
	[3.26, -0.070, 0.0, 0.790], [3.40, -0.048, 0.0, 0.957], [3.50, -0.057, 0.0, 0.942], [3.60, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.33, 0.34, -0.26, 0.0], [1.08, 0.34, -0.26, 0.0], [1.32, 0.78, -0.10, 0.02], [1.44, 0.72, -0.06, 0.02], [1.54, 0.12, -0.14, -0.02], [1.63, -0.22, -0.22, -0.04], [1.72, -0.26, -0.28, -0.03], [1.98, 0.26, -0.28, 0.0], [2.90, 0.30, -0.26, 0.0], [3.22, 0.24, -0.24, 0.0], [3.44, 0.24, -0.15, 0.0], [3.56, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.18, 0.40, -0.54, 0.0], [0.36, 0.52, -0.62, 0.05], [0.60, 0.54, -0.58, 0.05], [0.86, 0.34, -0.62, 0.0], [1.08, 0.34, -0.60, 0.0], [1.34, 1.02, 0.02, 0.14], [1.47, 1.02, 0.08, 0.14], [1.62, 0.30, -0.12, -0.06], [1.72, -0.22, -0.38, -0.12], [1.83, -0.40, -0.60, -0.08], [1.98, 0.10, -0.72, 0.0], [2.20, 0.26, -0.80, 0.04], [2.74, 0.28, -0.78, 0.04], [2.83, 0.32, -0.90, 0.06], [3.00, 0.32, -0.74, 0.02], [3.26, 0.36, -0.54, 0.0], [3.44, 0.36, -0.445, 0.0], [3.58, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.02, -0.20, 0.1587], [0.10, 0.02, -0.18, 0.12], [0.34, 0.06, -0.22, 0.0], [0.62, 0.10, -0.24, 0.0], [0.80, 0.30, -0.62, 0.06], [1.02, 0.30, -0.62, 0.06], [1.16, 0.02, 0.10, 0.0], [1.36, -0.02, -0.06, 0.0], [1.60, 0.0, -0.10, -0.06], [1.74, -0.04, -0.16, -0.04], [1.96, 0.20, -0.30, 0.0], [2.16, 0.82, -0.52, 0.10], [2.72, 0.86, -0.54, 0.10], [2.82, 0.94, -0.70, 0.12], [3.00, 0.60, -0.36, 0.05], [3.18, 0.08, 0.00, 0.05], [3.38, 0.02, -0.20, 0.1587]]
const HO := [[0.04, 0.045, 0.060, -0.062], [0.22, 0.02, 0.0, 0.0], [3.10, 0.02, 0.0, 0.0], [3.38, 0.045, 0.060, -0.062]]
const FL := [{"d": -1.0, "u": 0.10, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[0.05, 0.0], [0.10, -0.10]], "h": 0.035},
	{"d": 0.29, "u": 1.24, "s": Vector3(0.05, -0.15, 0), "y": -0.06, "p": [[0.29, -0.15], [0.35, 0.0], [1.16, 0.0], [1.24, -0.12]], "h": 0.10},
	{"d": 1.46, "u": 1.86, "s": Vector3(0.30, -0.13, 0), "y": -0.02, "p": [[1.46, 0.16], [1.52, 0.0], [1.78, 0.0], [1.86, -0.12]], "h": 0.04},
	{"d": 2.02, "u": 3.10, "s": Vector3(0.05, -0.15, 0), "y": -0.06, "p": [[2.02, -0.12], [2.08, 0.0], [3.04, 0.0], [3.10, -0.12]], "h": 0.05},
	{"d": 3.30, "u": 9.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[3.30, 0.10], [3.36, 0.0]]}]
const FR := [{"d": -1.0, "u": 9.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.06, 0.0], [0.33, -0.62], [1.10, -0.62], [1.30, -0.10], [1.42, -0.14], [1.62, -0.80], [1.76, -0.85], [2.02, -0.62], [3.06, -0.62], [3.36, 0.0]],
	"yk": [[0.06, 0.55], [0.33, 0.40], [1.14, 0.40], [1.30, 0.62], [1.42, 0.60], [1.62, 0.12], [1.76, 0.10], [2.02, 0.40], [3.06, 0.40], [3.36, 0.55]]}]
# the charge in the chest's frame: centre, knuckles, back of the hand
const IT := [[0.76, Vector3(0.02, 0.500, -0.020), Vector3(0.55, 0.10, -0.80), Vector3(-0.25, 0.95, 0.0)], [0.90, Vector3(0.340, 0.185, 0.120), Vector3(0.62, -0.62, 0.48), Vector3(0.55, 0.78, 0.30)], [1.10, Vector3(0.345, 0.180, 0.130), Vector3(0.60, -0.62, 0.50), Vector3(0.60, 0.76, 0.26)],
	[1.24, Vector3(0.12, 0.52, 0.260), Vector3(0.20, 0.25, 0.95), Vector3(-0.30, 0.95, -0.1)], [1.38, Vector3(-0.270, 0.500, 0.520), Vector3(-0.45, 0.10, 0.89), Vector3(-0.85, 0.20, -0.45)], [1.47, Vector3(-0.300, 0.440, 0.600), Vector3(-0.80, 0.05, 0.60), Vector3(-0.60, 0.05, -0.80)],
	[1.565, Vector3(0.010, 0.340, 0.850), Vector3(-0.35, -0.02, 0.94), Vector3(-0.94, 0.0, -0.35)], [1.64, Vector3(0.360, 0.180, 0.760), Vector3(0.10, -0.05, 0.99), Vector3(-0.99, 0.0, 0.10)], [1.735, Vector3(0.470, -0.030, 0.530), Vector3(0.85, -0.25, -0.35), Vector3(0.30, -0.10, 0.94)], [1.83, Vector3(0.380, -0.200, 0.200), Vector3(0.60, -0.45, -0.66), Vector3(0.55, -0.30, 0.78)], [1.94, Vector3(0.320, -0.020, 0.190), Vector3(0.70, -0.45, -0.40), Vector3(0.45, 0.35, 0.80)]]
const EL := [[0.0, -0.35, 0.70, -0.80], [0.40, -0.70, 1.00, -0.10], [0.62, -0.70, 1.00, -0.20], [0.92, -0.40, 0.90, -0.60], [1.10, -0.40, 0.90, -0.60], [1.28, -0.30, 1.00, -0.30], [1.44, 0.20, 1.00, -0.30], [1.58, 0.30, 1.00, 0.10], [1.72, -0.10, 1.00, 0.20], [1.94, -0.45, 0.85, -0.60]]
const PORT := [Vector3(0.205, 0.150, 0.030), Vector3(0.30, -0.60, 0.74), Vector3(-0.62, 0.38, 0.56)]
const GUN := [[0.0, Vector3(0.220, 0.130, 0.020), Vector3(-0.15, -0.66, 0.73), Vector3(-0.62, 0.50, 0.40)], [1.10, Vector3(0.220, 0.120, 0.020), Vector3(-0.15, -0.66, 0.73), Vector3(-0.62, 0.50, 0.40)], [1.38, Vector3(0.225, 0.080, 0.050), Vector3(0.20, -0.72, 0.66), Vector3(-0.50, 0.50, 0.70)], [1.50, Vector3(0.220, 0.080, 0.050), Vector3(0.20, -0.72, 0.66), Vector3(-0.50, 0.50, 0.70)],
	[1.70, Vector3(0.160, 0.060, -0.040), Vector3(-0.05, -0.62, 0.78), Vector3(-0.60, 0.45, 0.50)], [1.96, Vector3(0.220, 0.130, 0.010), Vector3(-0.28, -0.62, 0.73), Vector3(-0.62, 0.50, 0.40)], [3.00, Vector3(0.220, 0.130, 0.010), Vector3(-0.28, -0.62, 0.73), Vector3(-0.62, 0.50, 0.40)]]
const GW := [[0.02, 1.0], [0.26, 0.0], [3.14, 0.0], [3.42, 1.0]]

static func info() -> Dictionary:
	return {"title": "Frag over the wall", "len": LEN, "loop": false, "cw": 108, "ch": 62, "px": 0.5, "py": 0.60}

static func body(t: float) -> Dictionary:      # everything but the arms and the rifle
	var ay: float = K.c1(AIM, t)
	var early: float = K.c1(AIM, t + 0.03)
	var k := K.kicks(SHOTS, t, 0.040)
	var slow := K.kicks(SHOTS, t, 0.11) * (1.0 - R.ss(4.2, 4.5, t))
	var hold := R.ss(0.45, 0.6, t) * (1.0 - R.ss(1.0, 1.1, t)) + R.ss(2.1, 2.3, t) * (1.0 - R.ss(2.6, 2.75, t))
	var br := sin(t * 5.6) * hold
	var d := {"pel": K.c3(PEL, t) + Vector3(-0.002 * slow, 0, 0.002 * br)}
	var z := Vector3(0, 0, 1)
	d["pB"] = Basis(z, 0.38 * early) * K.trk(PT, t)
	d["cB"] = Basis(z, 0.4 * early + 0.6 * ay + 0.010 * k) * K.trk(CT, t) * Basis(Vector3(0, 1, 0), -0.012 * slow - 0.006 * br)
	d["hB"] = Basis(z, ay) * K.trk(HT, t)
	d["hoff"] = K.c3(HO, t).rotated(z, ay)
	K.step(d, "l", FL, t)
	K.step(d, "r", FR, t)
	var low := R.ss(0.08, 0.32, t) * (1.0 - R.ss(1.16, 1.36, t)) + R.ss(1.78, 1.98, t) * (1.0 - R.ss(3.06, 3.28, t))
	d["kl"] = K.kdef(d, "l").lerp(Vector3(1.0, -0.30, 0.30), low)
	d["kr"] = K.kdef(d, "r").lerp(Vector3(1.0, 0.55, -0.10), low)
	return d

static func item(d: Dictionary, t: float) -> Dictionary:
	return C.held(d, 2, OFF, IT, t)

static func pose(t: float) -> Dictionary:
	var ay: float = K.c1(AIM, t)
	var k := K.kicks(SHOTS, t, 0.040)
	var slow := K.kicks(SHOTS, t, 0.11) * (1.0 - R.ss(4.2, 4.5, t))
	var d := body(t)
	var w: float = K.c1(GW, t)
	var up := 0.006 * k + 0.009 * slow - 0.03 * sin(PI * R.ss(3.26, 3.50, t))
	d["lgrip"] = 0.63
	C.gun(d, w, Vector3(cos(ay) * cos(up), sin(ay) * cos(up), sin(up)), 0.016 * k, GUN, t)
	var z := Vector3(0, 0, 1)
	d["polel"] = Vector3(-0.30, -0.70, -1.0).lerp(Vector3(0.15, -0.30, -1.0).rotated(z, ay), w)
	d["poler"] = (C.chest(d).basis * K.c3(EL, t)).lerp(Vector3(-0.25, 0.42, -1.0).rotated(z, ay), w)
	if t > 0.12 and t < 2.08:
		var h := C.hand(item(d, t), K.c1([[TOUCH - 0.02, 0.12], [TOUCH + 0.08, 0.62], [REL - 0.015, 0.62], [REL + 0.03, 0.10], [1.86, 0.25]], t))
		h.p = C.reach(d, "r", h).p
		var a := R.ss(0.12, TOUCH, t) * (1.0 - R.ss(1.85, 2.06, t))
		if a < 1.0:
			h = R.mix_item(R.grip(d, "rifle", "r"), h, a)
			if t < 1.0:
				h.p += C.chest(d).basis * Vector3(-0.04, 0.24, -0.04) * sin(PI * a)
				h = C.reach(d, "r", h)
		d["rh"] = h
	d["load"] = 1
	d.erase("load")
	return d

static func flight() -> Array:
	var d := pose(REL)
	var it := item(d, REL)
	return C.disc("throw_frag", G.X(it), Vector3(4.60, -0.45, 0.0), Vector3(0.6, 9.0, 2.0), 1.6)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := pose(t)
	G.mount(S, T, d, ["smoke", "emp", "frag" if t < OFF else ""])
	var arm := R.ss(0.90, 1.08, t)
	if t >= OFF and t < REL:
		G.charge(S, T, item(d, t), "frag", {"armed": arm})
	elif t >= REL and t < BANG:
		var x := C.at(flight(), t - REL)
		G.charge(S, T, x, "frag", {"armed": 1.0, "lit": 1.0 if t < 2.2 else (1.0 if fposmod(t * 11.0, 1.0) < 0.5 else 0.25)})
		G.shade(S, Vector3(x.origin.x, x.origin.y, 0), 0.07, 0.30 * clampf(1.0 - x.origin.z, 0.0, 1.0))
	for q in C.knocks(flight(), 2):
		K.dust(S, q[1], t - REL - float(q[0]), 0.09, Vector3(0.12, 0, 0), 0.4)
	var p: Vector3 = C.at(flight(), BANG - REL).origin
	C.scorch(S, T, p, 0.42, t - BANG)
	C.frag(S, T, p, t - BANG)
	if t > BANG:      # the pressure lifts dust off the wall's top
		for i in 4:
			K.dust(S, Vector3(WX + WT * 0.5, -0.75 + 0.5 * i, WH), t - BANG - 0.03, 0.10, Vector3(-0.30, 0, 0.06), 0.55, 0.13)
	R.shots(S, T, t, 0.0, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)))
	for i in ERA.size():      # their fire strikes the wall
		C.chip(S, T, ERA[i][1], ERA[i][2], t - float(ERA[i][0]) - 0.01, i + 3)

const ERA := [[0.16, Vector3(1.05, -0.35, 1.22), Vector3(1, 0, 0.6)], [0.27, Vector3(0.94, 0.22, 1.28), Vector3(0.2, 0, 1)], [0.38, Vector3(1.05, 0.05, 1.16), Vector3(1, 0, 0.6)], [1.72, Vector3(0.95, -0.12, 1.28), Vector3(0.2, 0, 1)], [1.83, Vector3(1.05, 0.32, 1.20), Vector3(1, 0, 0.6)], [1.94, Vector3(0.92, 0.10, 1.28), Vector3(0.1, 0, 1)]]

# ---------------------------------------------------------------- the two men beyond the wall
static var fallen := {}
static func foe(t: float, n: int) -> Dictionary:
	var home := V.place(PI + (0.20 if n == 0 else -0.16), Vector3(3.86, -0.88, 0) if n == 0 else Vector3(4.05, 0.66, 0))
	var p := V.aim()
	p["root"] = home
	var see := R.ss(2.40, 2.62, t)      # sees it at his feet: starts to throw himself aside
	var k := 0.0
	for q in (ERA if n == 0 else []):
		var a := t - float(q[0])
		if a >= 0.0 and a < 0.2:
			k += exp(-a / 0.04)
	p.rp += Vector3(-0.018 * k, 0, 0)
	if see > 0.0 and n == 0:
		var q := V.full({"pel": Vector3(-0.10, 0.05, 0.74), "pyaw": 0.9, "ppitch": -0.2, "cyaw": 1.0, "cpitch": -0.5, "hyaw": 0.2, "hpitch": -0.55, "fl": p.fl, "fr": p.fr, "flyaw": p.flyaw, "fryaw": p.fryaw, "rp": Vector3(0.18, 0.20, 1.02), "rd": Vector3(0.45, -0.60, 0.40), "ru": Vector3(-0.3, 0.3, 0.9)})
		var m := R.mix(p, q, see)
		m["root"] = home
		p = m
	elif see > 0.0:
		var q := V.full({"pel": Vector3(-0.04, 0.02, 0.76), "pyaw": 0.5, "ppitch": -0.2, "cyaw": 0.6, "cpitch": -0.4, "hyaw": -0.5, "hpitch": -0.45, "fl": p.fl, "fr": p.fr, "flyaw": p.flyaw, "fryaw": p.fryaw, "rp": Vector3(0.12, 0.12, 1.20), "rd": Vector3(0.85, -0.35, -0.30), "ru": Vector3(0, 0, 1)})
		var m := R.mix(p, q, see)
		m["root"] = home
		p = m
	return p

static func fall(n: int) -> Array:
	if not fallen.has(n):
		if n == 0:
			fallen[n] = V.ragdoll(foe(BANG + 0.02, 0), {"all": Vector3(-0.1, -1.05, 1.6), "crown": Vector3(-0.2, -0.8, 0.0)}, 1.8, {"tone": 0.30, "fade": 0.2})
		else:
			fallen[n] = V.ragdoll(reel(SHOTS[0] + 0.01), {"all": Vector3(0.1, 0.1, -0.2), "sh_l": Vector3(1.2, 0, 0)}, 1.0, {"tone": 0.55, "fade": 0.3})
	return fallen[n]

static func reel(t: float) -> Dictionary:      # the second man: blown onto one knee, comes up with his rifle
	var a := foe(BANG, 1)
	var home: Transform3D = a.root
	var low := V.full({"pel": Vector3(-0.16, 0.16, 0.50), "pyaw": 0.5, "ppitch": -0.35, "cyaw": 0.7, "cpitch": -0.95, "croll": 0.15, "hyaw": 0.7, "hpitch": -0.7, "fl": a.fl, "fr": Vector3(-0.36, 0.22, 0.0), "flyaw": -0.03, "fryaw": 0.6, "frpitch": -0.9, "kr": Vector3(0.6, 0.2, -0.6), "rp": Vector3(0.16, 0.26, 0.84), "rd": Vector3(0.80, -0.35, -0.42), "ru": Vector3(0.3, 0, 0.9)})
	var up := V.aim()
	up.fr = Vector3(-0.36, 0.22, 0.0)
	up.pel = Vector3(-0.06, 0.04, 0.80)
	var p := R.keys([[BANG, a], [BANG + 0.20, low, "o"], [BANG + 0.52, low], [BANG + 0.92, up]], t)
	p["root"] = home
	return p

static var guns := {}
static func dropped(n: int, t: float) -> Transform3D:      # his rifle goes its own way
	if not guns.has(n):
		var a := foe(BANG + 0.02, 0) if n == 0 else reel(SHOTS[0] + 0.05)
		guns[n] = V.toss(V.gun_x(a), Vector3(0.1, -0.7, 1.2) if n == 0 else Vector3(0.5, 0.35, 0.2), Vector3(1.0, 2.0, -3.0) if n == 0 else Vector3(0.6, 1.4, 0.5), 1.8)
	return V.at_x(guns[n], t - (BANG + 0.02 if n == 0 else SHOTS[0] + 0.05))

static func man(t: float, n: int) -> Dictionary:
	if n == 0:
		if t < BANG + 0.02:
			return foe(t, 0)
		var m := V.at(fall(0), t - BANG - 0.02)
		V.put_gun(m, dropped(0, t))
		return m
	if t < BANG:
		return foe(t, 1)
	if t < SHOTS[0] + 0.01:
		return reel(t)
	var m := V.at(fall(1), t - SHOTS[0] - 0.01)
	if t > SHOTS[0] + 0.05:
		V.put_gun(m, dropped(1, t))
	return m

static func walls(_t: float) -> Array:
	return [[Vector3(WX + WT * 0.5, 0.0, WH * 0.5), Vector3(WT * 0.5, 1.15, WH * 0.5)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	R.block(S, T, Vector3(WX + WT * 0.5, 0.0, WH * 0.5), Vector3(WT * 0.5, 1.15, WH * 0.5))
	if V.none():
		return
	for n in 2:
		V.build(S, T, man(t, n))
	for q in ERA:
		var a := t - float(q[0])
		if a >= 0.0 and a < 0.035:
			var p := foe(t, 0)
			var f: Dictionary = V.frames(p).rifle
			C.flash(S, T, B.bp(f, Vector3(0.84, 0, 0)), B.bd(f, Vector3(1, 0, 0)), a)
	V.thud(S, (V.at(fall(0), 0.62).pel as Vector3) * Vector3(1, 1, 0), t - BANG - 0.60, 0.25)
	V.hurt(S, T, V.pt(man(SHOTS[0], 1), "chest", V.STERNUM), Vector3(-1, 0, 0.2), t - SHOTS[0] - 0.01)
