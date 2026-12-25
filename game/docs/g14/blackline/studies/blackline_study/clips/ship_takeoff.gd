extends RefCounted
## Cold start and take-off: lights wake along the hull, guns self-test, thrusters light one after another, spool, weight comes off the legs one by one, lift, short hover, gear folds, thrusters lean, away in a left bank.
const FX = preload("../ship_fx.gd")
const R = preload("../rig.gd")
const K = preload("../veh_kit.gd")
const B = preload("../blackline_model.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const LEN := 12.0
const LIT := [3.95, 3.30, 2.95, 3.65]      # front right, front left, rear right, rear left

static func info() -> Dictionary:
	return {"title": "Dropship take-off", "len": LEN, "loop": false, "cw": 440, "ch": 300, "px": 0.46, "py": 0.76, "views": [315, 0], "K": 4}

static func P() -> Dictionary:
	return FX.path("takeoff", [[0, 0, 0, 0, 0], [5.00, 0, 0, 0, 0], [5.70, 0, 0, 0.15, 0], [6.25, 0, 0, 0.36, 0], [7.6, 0.2, 0, 3.6, 0], [8.8, 0.6, 0, 4.4, 0], [9.9, 5.5, -0.2, 4.9, -3], [11.0, 18.5, -2.0, 6.3, -13], [12.0, 36.5, -7.6, 8.2, -23], [13.3, 68.0, -26.0, 11.0, -36]], LEN, {"out": true, "mass": 0.34, "nose": 0.75})

static func ground(t: float) -> Vector2:      # the camera follows late: the ship runs out of the picture
	return FX.travel(P(), t) * 0.22 * R.ss(9.0, 12.0, t)

static func plume(i: int, t: float, fly: float) -> float:
	var a := t - float(LIT[i])
	var idle := FX.light_up(a)
	var spool := R.ss(4.60, 5.90, t) * 0.45
	var hunt := 0.03 * sin(t * 9.0 + i * 1.7) * R.ss(4.45, 5.05, t) * (1.0 - R.ss(6.25, 7.05, t))
	return lerpf(idle + spool + hunt, fly, R.ss(5.65, 6.55, t))

static func state(t: float) -> Dictionary:
	var st := FX.fly(P(), t)
	var g := ground(t)
	var X: Transform3D = st.X
	# weight comes off the legs one corner after another: small lurches round the pads that still hold
	var roll: float = R.curve([[5.10, 0.0], [5.45, 0.022], [5.77, -0.018], [6.10, 0.013], [6.60, -0.007], [7.15, 0.0]], t)
	var nose: float = R.curve([[5.20, 0.0], [5.60, 0.014], [5.97, 0.004], [6.27, 0.016], [7.05, -0.006], [7.75, 0.0]], t)
	var sag := -0.045 * (R.ss(2.9, 4.1, t) - R.ss(4.65, 5.25, t))      # idle thrust and the first heave load the struts
	X = Transform3D(Basis(Vector3(0, 1, 0), -nose) * Basis(Vector3(1, 0, 0), -roll), Vector3(-g.x, -g.y, sag)) * X
	var buzz := 0.9 * R.ss(2.9, 4.1, t) + 1.6 * R.ss(4.65, 5.75, t) * (1.0 - 0.75 * R.ss(6.25, 7.25, t))
	st["X"] = FX.shake(X, t, buzz * (1.0 - 0.7 * R.ss(6.5, 7.5, t)))
	var pl: Array = []
	var tl: Array = []
	for i in 4:
		pl.append(plume(i, t, st.plumes[i]))
		var a: float = t - 2.10 - 0.15 * [2, 0, 3, 1][i]      # every nozzle runs through its travel once before it is lit
		var test := 0.55 * sin(clampf(a / 0.62, 0.0, 1.0) * TAU) * (1.0 if a < 0.31 else 0.7)
		tl.append(test + float(st.tilts[i]) * R.ss(6.25, 6.85, t))
	st["plumes"] = pl
	st["tilts"] = tl
	st["wake"] = R.ss(0.0, 1.0, (t - 0.75) / 1.35) if t < 2.1 else 1.0
	st["gear"] = 1.0 if t < 7.55 else clampf(1.0 - (t - 7.55) / 1.75, 0.0, 1.0)
	st["guns"] = {
		"rear_l": FX.track("rear_l", [[1.70, Vector2(-PI * 0.52, 0.10), 0.42], [2.20, Vector2(-PI * 0.52, 0.80), 0.32], [2.62, Vector2(-PI * 0.86, 0.12), 0.40], [3.10, null, 0.35], [9.5, Vector2(-PI * 0.74, 0.0), 0.7]], t, st),
		"rear_r": FX.track("rear_r", [[1.92, Vector2(PI * 0.52, 0.10), 0.42], [2.44, Vector2(PI * 0.52, 0.80), 0.32], [2.86, Vector2(PI * 0.86, 0.12), 0.40], [3.36, null, 0.35], [9.8, Vector2(PI * 0.72, 0.0), 0.7]], t, st),
		"chin": FX.track("chin", [[1.45, Vector2(0.75, -0.30), 0.34], [1.90, Vector2(-0.75, -0.30), 0.46], [2.45, Vector2(0.0, -0.75), 0.34], [2.88, null, 0.30], [9.2, Vector2(-0.30, -0.28), 0.6], [10.4, Vector2(-0.45, -0.20), 0.6]], t, st)}
	return st

static func squad(t: float) -> Array:      # two of the ground guard: they turn away and brace in the blast
	var o: Array = []
	var g := ground(t)
	for i in 2:
		var w := R.ss(4.8 + 0.3 * i, 5.8 + 0.3 * i, t) * (1.0 - 0.8 * R.ss(9.0 + 0.2 * i, 10.4, t))
		var a: Dictionary = R.ready()
		var b: Dictionary = R.mix(a, R.combat(), 0.0)
		b["pel"] = (a.pel as Vector3) + Vector3(0.03, 0, -0.13)
		b["cpitch"] = float(a.get("cpitch", 0.0)) - 0.20
		b["hpitch"] = float(a.get("hpitch", 0.0)) - 0.16
		var p := R.mix(a, b, w)
		p["hyaw"] = float(p.get("hyaw", 0.0)) + [0.45, -0.35][i] * (R.ss(1.0 + 0.4 * i, 1.7 + 0.4 * i, t) - R.ss(4.5 + 0.2 * i, 5.1 + 0.2 * i, t)) + 0.03 * sin(t * 1.3 + i * 2.0)
		p["pel"] = (p.pel as Vector3) + Vector3(0.004 * sin(t * 1.7 + i), 0.003 * sin(t * 1.1 + i), 0.004 * sin(t * 2.1 + i) + 0.006 * w * sin(t * 13.0 + i))
		p["cl"] = "flat"
		p["cr"] = "flat"
		p["root"] = K.at([Vector3(3.0, 11.3, 0), Vector3(-7.6, 10.6, 0)][i] - Vector3(g.x, g.y, 0), [-1.15, -2.05][i])
		o.append(p)
	return o

static func props(S: Array, T: Dictionary, t: float) -> void:
	FX.shadow(S, state(t))
	var g := ground(t)
	var o := Vector3(-g.x, -g.y, 0)
	var crate := [Color8(38, 42, 36), Color8(54, 60, 50), Color8(70, 78, 64), Color8(86, 95, 78), Color8(104, 114, 95), Color8(136, 146, 124)]
	for q: Array in [[Vector3(-15.6, 9.6, 0.45), Vector3(0.75, 0.5, 0.45)], [Vector3(-13.8, 9.9, 0.45), Vector3(0.75, 0.5, 0.45)], [Vector3(-14.7, 9.7, 1.25), Vector3(0.6, 0.45, 0.35)], [Vector3(13.6, -10.8, 0.5), Vector3(0.9, 0.6, 0.5)], [Vector3(15.7, -10.4, 0.5), Vector3(0.9, 0.6, 0.5)], [Vector3(-16.5, -11.5, 0.45), Vector3(1.6, 0.4, 0.45)]]:
		R.block(S, T, (q[0] as Vector3) + o, q[1], crate, 0.05)
	for q: Vector3 in [Vector3(-11.6, 10.2, 0), Vector3(-10.9, 9.5, 0), Vector3(12.0, -11.3, 0)]:
		M.cyl(M.part(S, 0), T, q + o + Vector3(0, 0, 0.45), Vector3(0, 0, 1), 0.30, 0.45, 12, B.PH)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var st := state(t)
	FX.ship(S, T, st)
	for i in 4:
		FX.light_up_fx(S, st, i, t - float(LIT[i]))
	FX.downwash(S, T, t, state, ground)
