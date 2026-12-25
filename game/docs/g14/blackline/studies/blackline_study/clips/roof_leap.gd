extends RefCounted
## Flat-out sprint, one foot on the edge, 5 m over the gap, lands on the far roof, folds straight into a shoulder roll and comes up aiming.
## Starts on phase 0 of `sprint` (left strike, 6.5 m/s), ends exactly in R.combat() at x = END. Air time and height follow gravity: up 0.6 m, 0.72 s from foot to foot.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const S = preload("sprint.gd")
const D = preload("dodge_roll.gd")
const V := 6.5
const TO := 0.755            # left boot leaves the edge
const TR := 1.475            # right boot lands
const E0 := 4.55             # edges of the gap
const E1 := 9.55
const OX := 10.30            # start of the roll: where the combat stance of dodge_roll stands
const END := OX + 2.0
const ROLL := [[TR, 0.0], [TR + 0.06, 0.040], [TR + 0.21, 0.205], [TR + 0.40, 0.450], [TR + 0.56, 0.640], [TR + 0.74, 0.810], [TR + 0.90, 0.950]]      # clip time -> time in dodge_roll
const LEN := TR + 1.15
const PX := [[0.45, 2.905], [0.60, 3.880], [0.755, 4.890], [TR, 9.590], [TR + 0.12, 10.270], [TR + 0.24, 10.860]]
const PT := [[0.45, 0.0, -0.44, 0.0], [0.62, 0.20, -0.42, 0.0], [0.755, -0.16, -0.30, 0.0], [0.95, -0.24, -0.22, 0.0], [1.20, -0.18, -0.16, 0.0], [TR, -0.10, -0.24, 0.0], [TR + 0.20, 0.0, -0.50, 0.0]]
const CT := [[0.45, 0.0, -0.60, 0.0], [0.62, -0.20, -0.56, 0.0], [0.755, 0.18, -0.38, 0.0], [0.95, 0.24, -0.34, 0.0], [1.20, 0.18, -0.46, 0.0], [TR, 0.10, -0.62, 0.0], [TR + 0.20, 0.0, -1.00, 0.0]]
const HT := [[0.45, 0.0, -0.10, 0.0], [0.75, 0.0, -0.02, 0.0], [1.00, 0.0, -0.18, 0.0], [1.25, 0.0, -0.36, 0.0], [TR, 0.0, -0.40, 0.0], [TR + 0.20, -0.10, -0.60, 0.0]]
# soles in the air, from the hips
const AR := [[0.45, -0.60, 0.075, -0.45], [0.60, -0.10, 0.080, -0.50], [0.72, 0.34, 0.085, -0.46], [0.84, 0.52, 0.090, -0.44], [1.00, 0.50, 0.090, -0.52], [1.22, 0.56, 0.095, -0.70], [1.40, 0.46, 0.12, -0.82], [TR, 0.40, 0.15, -0.89]]
const BR := [[0.45, 0.0, -1.40, 0.0], [0.60, 0.0, -1.10, 0.0], [0.72, 0.0, -0.35, 0.0], [0.86, 0.0, 0.10, 0.0], [1.10, 0.0, 0.20, 0.0], [1.30, 0.0, 0.12, 0.0], [TR, 0.10, -0.18, 0.0]]
const AL := [[TO, -0.62, -0.085, -0.92], [0.90, -0.78, -0.095, -0.62], [1.06, -0.60, -0.100, -0.52], [1.24, -0.24, -0.105, -0.56], [1.40, 0.10, -0.110, -0.66], [TR + 0.10, 0.45, -0.12, -0.76]]
const BL := [[TO, 0.0, -1.10, 0.0], [0.92, 0.0, -1.50, 0.0], [1.10, 0.0, -1.35, 0.0], [1.28, 0.0, -0.80, 0.0], [1.42, 0.0, -0.30, 0.0], [TR + 0.10, -0.04, 0.05, 0.0]]

static func info() -> Dictionary:
	return {"title": "Roof leap", "len": LEN, "loop": false, "cw": 74, "ch": 50, "px": 0.46, "py": 0.70}

static func arc(t: float) -> float:      # hips
	if t <= TO:
		return K.c1([[0.45, 1.020], [0.60, 0.965], [0.655, 0.935], [TO, 1.045], [TO + 0.02, 1.107]], t)
	var u := t - TO
	if t <= TR:
		return 1.045 + 3.35 * u - 4.905 * u * u
	var z1 := 1.045 + 3.35 * (TR - TO) - 4.905 * (TR - TO) * (TR - TO)
	return K.c1([[TR - 0.02, z1 + 0.072], [TR, z1], [TR + 0.08, 0.735], [TR + 0.18, 0.640], [TR + 0.26, 0.640]], t)

static func ox(t: float) -> float:
	return lerpf(K.c1(PX, t) + 0.02, OX + D.ground(roll(t)).x, late(t)) if t > 0.6 else V * t

static func roll(t: float) -> float:
	return clampf(K.c1(ROLL, t), 0.0, D.LEN) if t > TR else 0.0

static func late(t: float) -> float:
	return R.ss(TR + 0.03, TR + 0.20, t)

static func ground(t: float) -> Vector2:
	return Vector2(ox(t), 0)

static func leap(t: float) -> Dictionary:      # last stride, flight, touch-down; world space
	var pel := Vector3(K.c1(PX, t), 0.0, arc(t))
	var d := {"pel": pel, "pB": K.trk(PT, t), "cB": K.trk(CT, t), "hB": K.trk(HT, t), "hoff": Vector3(0.045, 0, -0.02)}
	# left: planted on the edge from 0.60, then trailing, then swinging through to land second
	var sl := Vector3(V * 0.60 + S.X0, -0.075, 0)
	if t <= TO:
		var q := {"d": 0.60, "u": TO, "s": sl, "y": -0.03, "p": [[0.60, 0.05], [0.625, 0.0], [0.66, 0.0], [TO, -1.10]]}
		K.feet(d, "l", [q], t)
	else:
		var a := pel + K.c3(AL, t)
		var end := K._pl({"s": sl, "y": -0.03, "p": [[0.60, 0.05], [0.625, 0.0], [0.66, 0.0], [TO, -1.10]]}, TO)
		var w0 := 1.0 - R.ss(TO, TO + 0.14, t)
		a = a.lerp((end[0] as Vector3) + (pel - Vector3(K.c1(PX, TO), 0, arc(TO))), w0)
		var b := K.trk(BL, t).orthonormalized()
		var w1 := R.ss(TR - 0.02, TR + 0.10, t)
		d["fl"] = a.lerp(Vector3(OX + 0.27, -0.12, 0), w1)
		d["flB"] = b.slerp(K.trn(-0.04, 0.0, 0), w1)
		if t >= TR + 0.10:
			d["cl"] = "flat"
	if t < TR:
		var w := R.ss(TR - 0.10, TR, t)
		var pr := {"s": Vector3(OX - 0.31, 0.15, 0), "y": 0.55, "p": [[TR, -0.25], [TR + 0.05, 0.0], [TR + 0.08, 0.0]]}
		var q := K.fat(pr, TR)
		d["fr"] = (pel + K.c3(AR, t)).lerp(q[0], w)
		d["frB"] = K.trk(BR, t).orthonormalized().slerp((q[1] as Basis).orthonormalized(), w)
	else:
		K.feet(d, "r", [{"d": TR, "u": 9.0, "s": Vector3(OX - 0.31, 0.15, 0), "y": 0.55, "p": [[TR, -0.25], [TR + 0.05, 0.0], [TR + 0.08, 0.0], [TR + 0.13, 0.0], [TR + 0.19, -0.45]]}], t)
	d["kl"] = Vector3(1, -0.10, 0.30)
	d["kr"] = Vector3(1, 0.14, 0.40)
	if t > TR - 0.12:
		K.fit(d, [])
	d["lgrip"] = 0.58
	d["poler"] = Vector3(-0.6, 0.6, -0.8)
	d["polel"] = Vector3(-0.2, -0.7, -1.0)
	var c := R.ss(1.0, TR, t)      # carried high, then pulled into the chest for the roll
	K.gun(d, 0.0, Vector3(1, 0, 0), 0.0, (S.GP as Vector3).lerp(D.LP, c), (S.GD as Vector3).lerp(D.LD, c), (S.GU as Vector3).lerp(D.LU, c))
	return K.solid(d)

static func pose(t: float) -> Dictionary:
	var o: Dictionary
	if t < 0.60:
		o = K.solid(S.pose(t), Vector3(V * t, 0, 0))
	elif t < TR + 0.20:
		o = leap(t)
		if t < 0.72:
			o = K.blend(K.solid(S.pose(t), Vector3(V * t, 0, 0)), o, R.ss(0.60, 0.70, t))
		if t > TR + 0.03:
			o = K.blend(o, K.solid(D.pose(roll(t)), Vector3(OX + D.ground(roll(t)).x, 0, 0)), late(t))
	else:
		var s := roll(t)
		var d := D.pose(s)
		if s >= D.LEN:
			return R.full(d)
		return R.full(K.solid(d))
	return R.full(K.moved(o, Vector3(-ground(t).x, 0, 0)))

## Scenery is painted flat (no shadows): the roofs are the ground itself, between them the drop to the street.
static func quad(pt: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, g: Vector3) -> void:
	pt.dec.append({"k": "poly", "w": PackedVector3Array([a - g, b - g, c - g, d - g]), "col": col, "n": Vector3.ZERO})

static func props(Q: Array, _T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, 0, 0)
	var pt := R.M.part(Q, 0)
	var y0 := -2.2
	var y1 := 1.5
	var seam := Color8(52, 54, 55)
	quad(pt, Vector3(E0, y0, -0.004), Vector3(E1, y0, -0.004), Vector3(E1, y1, -0.004), Vector3(E0, y1, -0.004), Color(0.285, 0.325, 0.285), g)      # the street, far below
	quad(pt, Vector3(E0, y1, 0), Vector3(E1, y1, 0), Vector3(E1, y1, -4.0), Vector3(E0, y1, -4.0), Color(0.285, 0.325, 0.285), g)
	quad(pt, Vector3(E0, y0, -0.003), Vector3(E1, y0, -0.003), Vector3(E1, y0 + 0.16, -0.003), Vector3(E0, y0 + 0.16, -0.003), Color(0.235, 0.270, 0.235), g)
	for s: Array in [[E0 - 8.0, E0], [E1, E1 + 9.0]]:
		quad(pt, Vector3(s[0], y1, 0), Vector3(s[1], y1, 0), Vector3(s[1], y1, -4.0), Vector3(s[0], y1, -4.0), Color8(84, 86, 86), g)      # house front
		quad(pt, Vector3(s[0], y1 - 0.20, 0.001), Vector3(s[1], y1 - 0.20, 0.001), Vector3(s[1], y1, 0.001), Vector3(s[0], y1, 0.001), Color8(136, 138, 136), g)
		for i in 4:
			quad(pt, Vector3(s[0], y1 + 0.004, -0.22 - i * 0.9), Vector3(s[1], y1 + 0.004, -0.22 - i * 0.9), Vector3(s[1], y1 + 0.004, -0.25 - i * 0.9), Vector3(s[0], y1 + 0.004, -0.25 - i * 0.9), seam, g)
	for x: Array in [[E0 - 0.22, E0], [E1, E1 + 0.22]]:
		quad(pt, Vector3(x[0], y0, 0.002), Vector3(x[1], y0, 0.002), Vector3(x[1], y1, 0.002), Vector3(x[0], y1, 0.002), Color8(142, 144, 142), g)
	quad(pt, Vector3(E0 - 0.03, y0, 0.003), Vector3(E0, y0, 0.003), Vector3(E0, y1, 0.003), Vector3(E0 - 0.03, y1, 0.003), seam, g)
	quad(pt, Vector3(E1, y0, 0.003), Vector3(E1 + 0.03, y0, 0.003), Vector3(E1 + 0.03, y1, 0.003), Vector3(E1, y1, 0.003), seam, g)

static func effects(Q: Array, _T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, 0, 0)
	K.dust(Q, Vector3(V * 0.60 + S.X0 + 0.05, -0.08, 0) - g, t - TO + 0.03, 0.16, Vector3(-0.35, 0, 0), 0.55)
	K.dust(Q, Vector3(OX - 0.31, 0.15, 0) - g, t - TR, 0.20, Vector3(0.20, 0.10, 0), 0.6)
	for q: Array in [[0.20, 0.45, 0.16], [0.32, 0.80, 0.05], [0.44, 1.25, -0.08], [0.60, 1.95, -0.05]]:
		K.dust(Q, Vector3(OX + float(q[1]), q[2], 0) - g, t - TR - float(q[0]), 0.15, Vector3(0.12, 0, 0), 0.55)
