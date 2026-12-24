extends RefCounted
## Study stills of the Lifeline, the Blackline recovery vehicle. VSTAGE picks the scene, see props().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../lifeline.gd")
const N = preload("../nightline.gd")
const BR = preload("being_repaired.gd")      # approved: the sitting patient
const KN = preload("crouch_fire.gd")         # approved: kneeling fire stance
const SP = preload("sprint.gd")
const M = R.M
const LEN := 1.0
const Z := Vector3(0, 0, 1)

static func info() -> Dictionary:
	return {"title": "Lifeline study", "len": LEN, "loop": false, "cw": 40, "ch": 30, "py": 0.75}
static func squad(_t: float) -> Array:
	return []
static func ext(S: Array, a: int) -> Array:
	var lo := Vector3(99, 99, 99)
	var hi := -lo
	for i in range(a, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				lo = lo.min(w)
				hi = hi.max(w)
	return [lo, hi]

static func lb(d: Vector3, u: Vector3) -> Basis:
	d = d.normalized()
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)
## On its back, face up, head toward -x, back of the armour at z = 0.
static func lying(o := {}) -> Dictionary:
	var b := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	var p := R.full({"pel": Vector3(0, 0, 0.19), "pB": b, "cB": b, "hB": lb(Vector3(0.12, 0.25 * float(o.get("turn", 0.0)), 1), Vector3(-1, 0, 0.05)), "rifle": false, "lit": 0.0,
		"fl": Vector3(0.985 + B.ANK, -0.15, 0.10), "fr": Vector3(0.985 + B.ANK, 0.15, 0.10), "flB": lb(Vector3(0.35, -0.35, 1), Vector3(-1, 0, 0.3)), "frB": lb(Vector3(0.35, 0.35, 1), Vector3(-1, 0, 0.3)),
		"kl": Vector3(0, -0.3, 1), "kr": Vector3(0, 0.3, 1),
		"lh": {"p": Vector3(-0.20, -0.13, 0.40), "x": Vector3(0.55, 0.80, -0.10), "z": Vector3(0, 0.1, 1), "curl": 0.45}, "polel": Vector3(0.35, -0.16, -1.0),
		"rh": {"p": Vector3(-0.13, 0.13, 0.40), "x": Vector3(0.55, -0.80, -0.10), "z": Vector3(0, -0.1, 1), "curl": 0.45}, "poler": Vector3(0.35, 0.16, -1.0)})
	p.erase("cl")
	p.erase("cr")
	p.merge(o, true)
	return p
## Held from above by chest and hips: head, arms and legs hang.
static func limp() -> Dictionary:
	return lying({"pel": Vector3(0, 0, 0), "hB": lb(Vector3(-0.62, 0.15, 0.78), Vector3(-0.78, 0, -0.62)),
		"lh": {"p": Vector3(-0.44, -0.27, -0.56), "x": Vector3(0.15, 0.1, -1), "z": Vector3(-0.3, -1, 0), "curl": 0.35}, "polel": Vector3(-0.6, -1.0, 0),
		"rh": {"p": Vector3(-0.56, 0.24, -0.57), "x": Vector3(0.05, -0.1, -1), "z": Vector3(-0.3, 1, 0), "curl": 0.35}, "poler": Vector3(-0.6, 1.0, 0),
		"fl": Vector3(0.70, -0.17, -0.55), "flB": lb(Vector3(0.80, -0.1, -0.60), Vector3(-0.30, 0, 0.95)), "fr": Vector3(0.78, 0.15, -0.47), "frB": lb(Vector3(0.75, 0.1, -0.66), Vector3(-0.38, 0, 0.92)),
		"kl": Vector3(0.7, 0, 0.7), "kr": Vector3(0.7, 0, 0.7)})

const ALL := ["pelvis", "belly", "chest", "head", "legl", "legr", "arml", "armr", "rifle", "mag", "carry"]
## One torn-off piece, its middle put at c and lying along x (then turned by yaw).
static func piece(S: Array, T: Dictionary, nm: String, c: Vector3, yaw: float, tip := 0.0) -> void:
	var n: int = S.size()
	var p := lying({"rifle": nm == "rifle", "lh": {"p": Vector3(0.0, -0.24, 0.16), "x": Vector3(1, 0, 0), "z": Vector3(0, 0, 1), "curl": 0.5}, "rh": {"p": Vector3(0.0, 0.24, 0.16), "x": Vector3(1, 0, 0), "z": Vector3(0, 0, 1), "curl": 0.5}})
	if nm == "rifle":
		p.rp = Vector3(0, 0, 0)
		p.rd = Vector3(1, 0, 0)
		p.ru = Vector3(0, -1, 0)
	p["hide"] = ALL.filter(func(q): return q != nm)
	R.build(S, T, p)
	var e := ext(S, n)
	var m: Vector3 = (e[0] + e[1]) * 0.5
	var b := Basis(Z, yaw) * Basis(Vector3(0, 1, 0), tip)
	R._move(S, n, S.size(), Transform3D(b, c - b * Vector3(m.x, m.y, e[0].z)))

static func inside(S: Array, T: Dictionary, a: Dictionary, near := 0.0) -> void:      # what the bay holds; drawn level, then moved with the body
	var n: int = S.size()
	var g := {0: {"hide": ["shinr"]}, 1: {"turn": 1.0}, 2: {"hide": ["arml"], "turn": -1.0}, 3: {"hide": ["legl"], "turn": 0.6}}
	for i: int in a.get("bunks", [0, 1, 2, 3]):
		var k: int = S.size()
		var p := lying(g[i])
		p["root"] = D.bunk(i)
		R.build(S, T, p)
		var e := ext(S, k)
		print("INFO bunk %d robot: x %.2f..%.2f, y %.2f..%.2f, above pad %.2f..%.2f" % [i, e[0].x, e[1].x, e[0].y, e[1].y, e[0].z - D.BUNK[i % 2], e[1].z - D.BUNK[i % 2]])
		if not i in a.get("loose", []):
			D.strap(S, T, i, -1.70, 0.40)
			D.strap(S, T, i, -2.55, 0.27)
	if a.get("patient", true):
		var k: int = S.size()
		var q := BR.patient(1.3)
		q["rifle"] = false
		q["root"] = D.cradle()
		q["hide"] = ["arml"]
		R.build(S, T, q)
		var e := ext(S, k)
		print("INFO patient x %.2f..%.2f, y %.2f..%.2f, top %.2f" % [e[0].x, e[1].x, e[0].y, e[1].y, e[1].z])
		var c := Vector3(0.20, -0.36, 1.38)
		D.slim_arm(S, T, Vector3(D.FW - 0.04, -0.16, 1.62), Vector3(0.58, -0.02, 1.80), Vector3(0.16, -0.16, 1.64), c)
		D.slim_arm(S, T, Vector3(D.FW - 0.04, -0.86, 1.56), Vector3(0.62, -0.86, 1.86), Vector3(0.20, -0.80, 1.66), Vector3(0.24, -0.68, 1.42))
		if a.get("weld", true):
			var pt := M.part(S, 8)
			R.puff(pt, c, 0.10, Color(0.62, 0.80, 1.0, 0.16))
			R.puff(pt, c, 0.045, Color(0.78, 0.90, 1.0, 0.45))
			R.puff(pt, c, 0.018, Color(1, 1, 1, 0.95))
			R.sparks(S, T, c, 0.10, 9, 1.4, Vector3(-0.6, 0.2, 0.5), 0.40, 4)
	if a.get("fill", 0.0) > 0.3:
		for v: Array in [["armr", 0.0, 0.62, 0.40, 0.2], ["legl", -0.36, 0.72, 0.42, 0.06], ["head", -0.60, 0.58, 0.46, 0.8], ["arml", -0.42, 0.56, 0.50, -0.12]]:
			piece(S, T, v[0], Vector3(-0.37 + (v[1] + 0.36) * 0.4, v[2], D.FLOOR + v[3]), v[4])
	for v: Array in [["arml", 1.33], ["armr", 1.75]]:      # spares on the rack
		piece(S, T, v[0], Vector3(D.FW - 0.11, 0.64, v[1]), PI / 2)
	if a.get("sled_in", true):
		D.sled(S, M.sub(T, Vector3(-1.95, 0, D.FLOOR + 0.012)))
	var h := f(a, "heave")
	var c0 := Vector3(0, 0, 1)
	var Bd := D.bayf(T, a)
	var o := M.wm(Bd, Vector3.ZERO)
	var X := Transform3D(Basis(M.wm(Bd, Vector3(1, 0, 0)) - o, M.wm(Bd, Vector3(0, 1, 0)) - o, M.wm(Bd, Z) - o), o)
	R._move(S, n, S.size(), X)
static func f(a: Dictionary, k: String) -> float:
	return float(a.get(k, 0.0))

static func kneel_gun(S, T, at: Vector3, yaw: float, k := 1.32) -> void:
	var p := R.full(KN.pose(k))
	p.erase("pins")
	p["root"] = K.at(at, yaw)
	R.build(S, T, p)

static func turn_on_spot() -> Array:
	var o: Array = []
	for i in 6:
		var y := (-1.0 if i < 3 else 1.0) * D.WY
		o.append(atan(-float(D.WX[i % 3]) / y))
	return o

## Both arms at the tail lift a dead robot that lies across; pickers gather the pieces, two Blacklines guard.
static func lift(S: Array, T: Dictionary) -> void:
	var c := Vector3(-4.62, 0.0, 1.98)
	var a := {"cover": 1.0, "ramp": 1.0, "fill": 0.45, "pickers": [false, false], "bunks": [0, 2, 3], "gun": 1.0, "gyaw": 0.35}
	a.merge(DOWN)
	a["arms"] = [{"to": c + Vector3(0, -0.29, 0.56), "ax": Vector3(0, 1, 0), "r": 0.215}, {"to": c + Vector3(0, 0.26, 0.54), "ax": Vector3(0, 1, 0), "r": 0.19}]
	D.lifeline(S, T, a)
	inside(S, T, a)
	var p := limp()
	p["hide"] = ["rifle", "shinl"]
	p["root"] = K.at(c, PI / 2)
	R.build(S, T, p)
	for v: Array in [["legl", -6.75, -1.95, 0.5], ["arml", -5.95, -3.15, 1.9], ["rifle", -7.2, 0.35, -0.7], ["head", -5.9, 2.75, 0.9], ["armr", -6.5, 3.05, -0.4]]:
		piece(S, T, v[0], Vector3(v[1], v[2], 0.0), v[3])
	D.picker(S, M.sub(T, Vector3(-5.92, -2.55, 0), -1.72), {"reach": 1.0, "load": true})
	D.picker(S, M.sub(T, Vector3(-6.85, 2.25, 0), 0.72), {"reach": 0.55, "load": true})
	kneel_gun(S, T, Vector3(-8.7, -2.0, 0), PI + 0.15)
	kneel_gun(S, T, Vector3(-8.4, 2.2, 0), PI - 0.2, 1.0)

## Loading through the roof, step k: 1 grab, 2 lift, 3 over the bay, 4 lower, 5 let go, 6 shut. One arm does it; the tail stays closed.
const RACK := Vector3(-2.0, 0.59, 0)
static func load_roof(S: Array, T: Dictionary, k: int, o := {}) -> void:
	var a := {"fill": 0.45, "bunks": [0, 1, 2], "cover": [0.0, 0.0, 0.20, 0.62, 0.62, 0.62, 0.0][k]}
	a.merge(o, true)
	var c: Vector3 = [Vector3.ZERO, Vector3(-1.55, -3.05, 0.0), Vector3(-1.85, -2.45, 2.40), Vector3(-2.0, 0.10, 2.85), Vector3(-2.0, 0.56, 2.08), RACK, RACK][k]
	c = a.get("at", c)
	var w: Vector3 = c + Vector3(0, 0, 0.56)
	var arm := {"to": w, "ax": Vector3(1, 0, 0), "r": 0.20}
	match k:
		1: arm = {"to": c + Vector3(0, 0, 1.02), "ax": Vector3(1, 0, 0), "r": 0.27}
		5: arm = {"to": RACK + Vector3(0, 0, 2.86), "ax": Vector3(1, 0, 0), "r": 0.32}
		6: arm = {}
	if k >= 5:
		a["bunks"] = [0, 1, 2, 3]
		if k == 5:
			a["loose"] = [3]
	if not a.has("arms"):
		a["arms"] = [arm, a.get("right", {})]
	D.lifeline(S, T, a)
	inside(S, T, a)
	if k < 5:
		var n: int = S.size()
		var p := lying({"turn": 0.8}) if k == 1 else limp()
		p["hide"] = ["rifle", "shinl"]
		p["root"] = K.at(c, PI)
		R.build(S, T, p)
		var e := ext(S, n)
		print("INFO load %d: body x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f, roof edge at %.2f" % [k, e[0].x, e[1].x, e[0].y, e[1].y, e[0].z, e[1].z, lerpf(-3.25, 0.98, a.cover)])

## The winch pulls a crippled but living robot up the ramp on the sled.
static func winch(S: Array, T: Dictionary) -> void:
	var a := {"cover": 1.0, "ramp": 1.0, "fill": 0.45, "bunks": [1, 2], "sled_in": false}
	a.merge(DOWN)
	D.lifeline(S, T, a)
	inside(S, T, a)
	var n: int = S.size()
	D.sled(S, T)
	var k: int = S.size()
	var p := lying({"hide": ["shinl"], "lit": 0.9, "turn": -0.6, "hB": lb(Vector3(0.45, -0.25, 1), Vector3(-1, 0, 0.45))})
	p["root"] = K.at(Vector3(0.03, 0, 0.085), PI)
	R.build(S, T, p)
	R._move(S, n, S.size(), K.at(Vector3(-6.15, 0, 0)))
	D.cable(S, T, a, Vector3(-4.99, 0, 0.13))
	kneel_gun(S, T, Vector3(-8.7, -0.9, 0), PI + 0.1)
	var w := R.combat(0.25)
	w["root"] = K.at(Vector3(-6.7, 2.2, 0), PI - 0.45)
	R.build(S, T, w)

## Each missile is kicked out cold, then its motor lights well ahead of the vehicle. Tube 1 is away, tube 3 has just left.
static func launch(S: Array, T: Dictionary) -> void:
	var a := {"pods": 1.0, "fill": 0.6, "shot": [2, 3]}
	D.lifeline(S, T, a)
	var Bd := D.body(T, a)
	for v: Array in [[1.0, -0.103, 3.9, true], [-1.0, 0.103, 0.95, false]]:
		var F := D.pod_frame(Bd, v[0], 1.0)
		var c := Vector3(float(v[2]), v[1], -0.004 - 0.02 * float(v[2]))
		D.missile(M.part(S, 7), F, c, true)
		var pt := M.part(S, 8)
		for i in 7:      # cold gas at the tube mouth
			var g := i / 6.0
			R.puff(pt, M.wm(F, Vector3(0.32 + g * 0.55, float(v[1]) + 0.05 * sin(i * 2.4), 0.03 * cos(i * 2.4))), 0.05 + 0.11 * g, Color(0.80, 0.82, 0.84, (0.34 if not v[3] else 0.14) * (1.0 - 0.6 * g)))
		if v[3]:
			for i in 16:      # motor smoke from where it lit
				var g := i / 15.0
				R.puff(pt, M.wm(F, c + Vector3(-0.25 - g * 2.5, 0.04 * sin(i * 1.9) * g, 0.05 * cos(i * 2.7) * g)), 0.05 + 0.15 * g, Color(0.74, 0.74, 0.74, 0.34 * (1.0 - 0.75 * g)))
			for w: Array in [[0.05, 0.115, Color(1.0, 0.55, 0.18, 0.35)], [0.10, 0.075, Color(1.0, 0.72, 0.30, 0.65)], [0.04, 0.045, Color(1.0, 0.92, 0.70, 0.80)], [0.20, 0.060, Color(1.0, 0.60, 0.22, 0.45)], [0.30, 0.040, Color(1.0, 0.50, 0.18, 0.30)]]:
				R.puff(pt, M.wm(F, c - Vector3(float(w[0]), 0, 0)), w[1], w[2])

## Two sentries on the tail step. Everything is worked out for the right-hand one; the left-hand one is its mirror image.
static func mirror(S: Array, a: int) -> void:
	var X := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)), Vector3.ZERO)
	R._move(S, a, S.size(), X)
	for i in range(a, S.size()):
		for fc in S[i].f:
			var w: PackedVector3Array = fc.w
			w.reverse()
			fc.w = w
## Left hand on the grab rail, x = distance from the hinge. X = the robot's root.
static func hold(X: Transform3D, x: float) -> Dictionary:
	var b := D.door_pt(1.0, x, D.RAIL.y, D.RAIL.z)
	var hx := Vector3(0.90, 0.0, -0.36).normalized()
	var hz := Vector3(0.36, 0.0, 0.90).normalized()
	var I := X.affine_inverse()
	return {"p": I * (b - hx * 0.082 + hz * 0.036), "x": I.basis * hx, "z": I.basis * hz, "curl": 0.95}
static func gun1(p: Dictionary, rp: Vector3, rd: Vector3) -> void:      # rifle in the right hand only
	p["rp"] = rp
	p["rd"] = rd
	p["ru"] = Vector3(0, 0, 1)
	p["poler"] = Vector3(-0.8, 0.75, -0.6)
## Riding: feet along the step, knees bent, leaning out against the left arm, rifle ready in the right hand, watching the flank and rear.
static func rider(S, T, s: float, look := 0.0, low := 0.0) -> void:
	var n: int = S.size()
	var X := K.at(Vector3(-3.70, 0.50, D.STEP), PI / 2 + 0.10)
	var p := {"pel": Vector3(-0.02, 0.15, 0.90 - low), "pyaw": 0.15, "ppitch": -0.08, "proll": -0.14, "cyaw": 0.38, "cpitch": -0.12, "croll": -0.24, "hyaw": 0.45 + look, "hpitch": -0.06, "hroll": 0.0,
		"fl": Vector3(0.20, -0.075, 0), "fr": Vector3(-0.22, 0.045, 0), "flyaw": -0.05, "fryaw": 0.10, "kl": Vector3(1, -0.10, 0.1), "kr": Vector3(1, 0.35, 0.1),
		"cl": "flat", "cr": "flat", "polel": Vector3(-0.7, 0.1, -0.7)}
	gun1(p, Vector3(0.00, 0.56, 1.17 - low), Vector3(0.90, 0.25, -0.34))
	p["lh"] = hold(X, 0.42)
	p["root"] = X
	put(S, T, p, n, s, "rider")
static func put(S, T, p: Dictionary, n: int, s: float, nm: String) -> void:
	R.build(S, T, p)
	var F := R.frames(p)
	var h: Dictionary = p.lh if p.get("lh") is Dictionary else {}
	if not h.is_empty():
		print("INFO %s %.0f left arm needs %.3f m of 0.61, " % [nm, s, (F.shoulder_l as Vector3).distance_to(h.p)], "legs %.2f %.2f of 1.03" % [(F.hip_l as Vector3).distance_to(F.ankle_goal_l), (F.hip_r as Vector3).distance_to(F.ankle_goal_r)])
	var e := ext(S, n)
	print("INFO %s x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [nm, e[0].x, e[1].x, e[0].y, e[1].y, e[0].z, e[1].z])
	if s < 0.0:
		mirror(S, n)
## Hopping on: left foot up on the step, left hand on the rail, right foot just off the ground.
static func hop_on(S, T, s: float) -> void:
	var n: int = S.size()
	var X := K.at(Vector3(-4.12, 0.60, 0), 0.30)
	var I := X.affine_inverse()
	var fl := I * Vector3(-3.70, 0.42, D.STEP)
	var p := {"pel": Vector3(-0.02, -0.02, 1.08), "pyaw": 0.0, "ppitch": -0.30, "cyaw": 0.15, "cpitch": -0.36, "hyaw": 0.0, "hpitch": 0.05,
		"fl": fl, "flyaw": 0.55, "fr": Vector3(-0.42, 0.13, 0.10), "fryaw": 0.1, "frpitch": -0.75, "kl": Vector3(1, 0.0, 0.5), "kr": Vector3(1, 0.1, -0.2), "polel": Vector3(-0.2, -0.8, -0.8)}
	gun1(p, Vector3(-0.10, 0.38, 1.26), Vector3(0.80, 0.30, -0.52))
	p["lh"] = hold(X, 0.50)
	p["root"] = X
	put(S, T, p, n, s, "hop on")
## Hopping off: in the air, facing out and back, both hands back on the rifle.
static func hop_off(S, T, s: float) -> void:
	var n: int = S.size()
	var p := {"pel": Vector3(0, 0, 1.22), "pyaw": 0.15, "ppitch": -0.22, "cyaw": 0.30, "cpitch": -0.34, "hyaw": 0.05, "hpitch": -0.12, "lgrip": 0.60,
		"fl": Vector3(0.36, -0.14, 0.20), "flyaw": -0.05, "flpitch": 0.10, "fr": Vector3(-0.30, 0.15, 0.40), "fryaw": 0.35, "frpitch": -0.65, "kl": Vector3(1, -0.1, 0.3), "kr": Vector3(1, 0.2, 0.0),
		"rp": Vector3(0.06, 0.15, 1.52), "rd": Vector3(0.90, -0.10, -0.32), "ru": Vector3(0, 0, 1), "polel": Vector3(0.0, -0.6, -1.0), "poler": Vector3(-0.4, 0.8, -0.8)}
	p["root"] = K.at(Vector3(-4.42, 0.95, 0), PI - 0.55)
	put(S, T, p, n, s, "hop off")
static func runner(S, T, s: float) -> void:
	var n: int = S.size()
	var p := R.full(SP.pose(0.10))
	p.erase("pins")
	p["root"] = K.at(Vector3(-5.75, 2.25, 0), -0.55)
	put(S, T, p, n, s, "runner")
static func trail(S) -> void:      # dust off the rear and middle wheels while it drives
	for y: float in [-1.86, 1.86]:
		for v: Array in [[-3.55, 0.42, 0.36], [-4.10, 0.54, 0.50], [-0.80, 0.44, 0.24]]:
			R.dust(S, Vector3(v[0], y, 0.06), v[1], v[2], Vector3(-1, 0, 0), 0.8)

const DOWN := {"pitch": 0.035, "heave": -0.07, "walls": 1.0}      # rear kneels, nose stays up

static func props(S: Array, T: Dictionary, _t: float) -> void:
	var st := K.env("VSTAGE")
	match st:
		"closed":
			D.lifeline(S, T, {"fill": 0.6})
			print("INFO outside size ", ext(S, 0))
		"climb":
			var a := {"g": [0.0, 0.17, 0.0, 0.34, 0.0, 0.17], "heave": 0.08, "fill": 0.6}
			D.lifeline(S, T, a)
			R.block(S, T, Vector3(2.40, 1.86, 0.17), Vector3(0.58, 0.46, 0.17))
			R.block(S, T, Vector3(-0.05, -1.86, 0.085), Vector3(0.66, 0.44, 0.085))
			R.block(S, T, Vector3(-2.40, 1.86, 0.085), Vector3(0.60, 0.40, 0.085))
		"gun": D.lifeline(S, T, {"gun": 1.0, "gyaw": -0.5, "fill": 0.6})
		"podhalf": D.lifeline(S, T, {"pods": [0.62, 0.22], "fill": 0.6})
		"pods", "podsall":
			var a := {"pods": 1.0, "fill": 0.6}
			if st == "podsall":
				a.merge({"gun": 1.0, "cover": 1.0, "st": [0.9, 0.0, -0.9, 0.9, 0.0, -0.9]})
			D.lifeline(S, T, a)
			var P: Array = []
			D._pods(P, D.body(T, a), a)
			var e := ext(P, 0)
			var G: Array = []
			D._gun(G, D.body(T, a), {"gun": 1.0, "gyaw": 1.2})
			for yy: float in [0.30, 0.45, 0.80]:
				var zl := 9.0
				for u in G:
					for fc in u.f:
						for w: Vector3 in fc.w:
							if absf(w.y) > yy and w.z > 1.66 and absf(w.x - 2.76) < 0.9:
								zl = minf(zl, w.z)
				print("INFO gun turned aside: lowest part past y %.2f is at %.2f" % [yy, zl])
			print("INFO cover front edge 2.44, pod back %.2f" % (D.PODC.x - 0.27))
			print("INFO pods and lids x %.2f..%.2f y %.2f..%.2f top %.2f" % [e[0].x, e[1].x, e[0].y, e[1].y, e[1].z])
		"launch": launch(S, T)
		"pivot": D.lifeline(S, T, {"st": turn_on_spot(), "fill": 0.6})
		"crab": D.lifeline(S, T, {"st": [0.6, 0.6, 0.6, 0.6, 0.6, 0.6], "fill": 0.6})
		"lost": D.lifeline(S, T, {"lost": 1, "fill": 0.6})
		"open":
			var a := {"cover": 1.0, "ramp": 1.0, "fill": 0.6}
			a.merge(DOWN)
			D.lifeline(S, T, a)
			inside(S, T, a)
		"empty":
			var a := {"cover": 1.0, "ramp": 1.0}
			a.merge(DOWN)
			D.lifeline(S, T, a)
		"lift": lift(S, T)
		"load1", "load2", "load3", "load4", "load5", "load6": load_roof(S, T, int(st.right(1)))
		"both":      # left arm drops one in while the right arm grabs the next
			var c := Vector3(-1.55, 3.05, 0.0)
			load_roof(S, T, 4, {"gun": 1.0, "right": {"to": c + Vector3(0, 0, 1.02), "ax": Vector3(1, 0, 0), "r": 0.27}})
			var p := lying({"turn": -0.8, "hide": ["rifle", "arml"], "root": K.at(c, PI)})
			R.build(S, T, p)
			piece(S, T, "arml", Vector3(-3.6, 3.5, 0), 0.7)
			kneel_gun(S, T, Vector3(-5.6, -2.0, 0), PI + 0.15)
			kneel_gun(S, T, Vector3(-5.9, 2.1, 0), PI - 0.2, 1.0)
		"low": load_roof(S, T, 4, {"bunks": [0, 1], "fold": [3], "at": Vector3(-2.0, 0.40, 1.54)})
		"winch": winch(S, T)
		"step":
			D.lifeline(S, T, {"fill": 0.6})
			for v: float in [0.0, 0.5, 1.0]:      # does the step on an open door clear the rear wheel at any steering angle?
				var W: Array = []
				D._walls(W, D.body(T, {}), v)
				var lo := 9.0
				for st6: float in [-0.91, -0.6, -0.3, 0.0, 0.3, 0.6, 0.91]:
					var Q: Array = []
					D._corner(Q, T, D.body(T, {}), 5, {"st": [st6, st6, st6, st6, st6, st6]})
					for u in W:
						for fw in u.f:
							for a0: Vector3 in fw.w:
								if a0.y < 0.0:
									continue
								for z in Q:
									for fq in z.f:
										lo = minf(lo, a0.distance_to(fq.c))
				print("INFO doors %.1f open: step or door to nearest wheel face %.2f m" % [v, lo])
		"on":
			D.lifeline(S, T, {"fill": 0.6})
			hop_on(S, T, 1.0)
			runner(S, T, -1.0)
		"ride", "ridenear":
			D.lifeline(S, T, {"fill": 0.6, "g": [0.05, 0.0, 0.03, 0.0, 0.05, 0.0], "heave": 0.02})
			rider(S, T, 1.0, 0.05)
			rider(S, T, -1.0, -0.25, 0.04)
			if st == "ride":
				trail(S)
		"off":
			D.lifeline(S, T, {"fill": 0.6})
			hop_off(S, T, 1.0)
			var n: int = S.size()
			kneel_gun(S, T, Vector3(-5.1, 1.75, 0), PI - 0.75)
			mirror(S, n)
		"guard", "work":
			var a := {"pickers": [st != "work", st != "work"], "cover": 0.62, "fill": 0.45, "bunks": [0, 1, 2], "gun": 1.0, "gyaw": 0.35}
			var c := Vector3(-1.85, -2.45, 2.40)
			a["arms"] = [{"to": c + Vector3(0, 0, 0.56), "ax": Vector3(1, 0, 0), "r": 0.20}, {}]
			D.lifeline(S, T, a)
			inside(S, T, a)
			var p := limp()
			p["hide"] = ["rifle", "shinl"]
			p["root"] = K.at(c, PI)
			R.build(S, T, p)
			kneel_gun(S, T, Vector3(-5.2, 1.9, 0), PI - 0.55)
			kneel_gun(S, T, Vector3(-4.6, -2.9, 0), -PI + 0.75, 1.0)
			if st == "work":
				for v: Array in [["legl", -1.1, -4.85, 0.5], ["arml", -2.75, -4.30, 1.9], ["rifle", 0.9, -4.3, -0.5], ["head", -6.9, 0.2, 0.9], ["armr", -6.55, -0.75, -0.4]]:
					piece(S, T, v[0], Vector3(v[1], v[2], 0.0), v[3])
				D.picker(S, M.sub(T, Vector3(-2.35, -3.75, 0), -2.2), {"reach": 1.0, "load": true})
				D.picker(S, M.sub(T, Vector3(-6.1, -0.35, 0), PI), {"reach": 0.55, "load": true})
		"size":
			D.lifeline(S, T, {"fill": 0.6})
			N.nightline(S, M.sub(T, Vector3(0.6, -5.2, 0)), {"light": "red"})
			var p := R.combat(0.0)
			p["root"] = K.at(Vector3(3.2, 3.7, 0))
			R.build(S, T, p)
		"cut_left", "cut_right":
			var a := {"cut": {"near": -1.0 if st == "cut_left" else 1.0}, "fill": 0.6}
			D.lifeline(S, T, a)
			inside(S, T, a)
