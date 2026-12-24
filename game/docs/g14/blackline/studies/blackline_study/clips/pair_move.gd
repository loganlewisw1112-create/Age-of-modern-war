extends RefCounted
## The pair on the move, 1.4 m/s: the BG-60 rides in the jaws on the heavy's back, the carbine stays in its shoulder. The heavy checks left and right over the sight, the spotter covers the other way.
const P = preload("../pairmove.gd")
const R = P.R
const B = P.B
const LEN := 7.2
const V := 1.4
const CH := 1.20      # heavy: 6 strides in the loop
const CS := 0.90      # spotter: 8
const AT := Vector3(-0.45, -2.0, 0)

static func info() -> Dictionary:
	return {"title": "Pair: moving together", "len": LEN, "loop": false, "cyc": 1, "cw": 50, "ch": 50, "px": 0.26, "py": 0.755, "K": 18, "views": [0, 55]}
static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)
static func squad(_t: float) -> Array:
	return []
static func cyc(ks: Array, t: float) -> float:
	return P.V.path(ks, fposmod(t, LEN))

const UP := [[1.55, 0.0], [2.20, 1.0], [5.30, 1.0], [6.05, 0.0]]
const YAW := [[1.55, 0.0], [2.20, -0.06], [2.75, -0.20], [3.25, -0.18], [4.05, 0.50], [4.85, 0.47], [5.60, 0.0]]
const HEAD := [[0.0, 0.10], [0.45, 0.26], [0.95, 0.24], [1.55, 0.0], [5.7, 0.0], [6.25, -0.24], [6.75, -0.22], [7.2, 0.10]]
static func heavy(t: float) -> Dictionary:
	var p := fposmod(t / CH, 1.0)
	var v := V / P.KH
	var fl := P.gait(p, -0.150, v, CH, 0.64, -0.50, 0.20, 0.045)
	var fr := P.gait(p + 0.5, 0.150, v, CH, 0.64, -0.50, 0.20, 0.045)
	var side := sin(TAU * (p - 0.07))
	var up := cos(2.0 * TAU * (p - 0.31))
	var w := cyc(UP, t)
	var ay := cyc(YAW, t)
	var lead := cyc(YAW, t + 0.10)
	var thud := cos(2.0 * TAU * (p - 0.10))      # the big gun follows each step late
	var d := {"pel": Vector3(0.006 * sin(2.0 * TAU * (p - 0.05)), -0.030 * side, 0.992 + 0.013 * up - 0.012 * w),
		"pyaw": 0.06 + 0.085 * cos(TAU * (p - 0.02)) + 0.30 * lead, "ppitch": -0.14 - 0.02 * w, "proll": 0.040 * sin(TAU * (p - 0.02)),
		"cyaw": 0.20 - 0.040 * cos(TAU * (p - 0.07)) * (1.0 - 0.6 * w) + 0.80 * ay + 0.12 * lead, "cpitch": -0.21 - 0.06 * w + 0.010 * thud, "croll": -0.020 * sin(TAU * (p - 0.10)),
		"hyaw": ay + cyc(HEAD, t) * (1.0 - w), "hpitch": -0.03 - 0.03 * (1.0 - w), "hroll": 0.10 * w, "hoff": Vector3(0.0, 0.006 * side * (1.0 - w), -0.005 * up * (1.0 - w)),
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.05, "fryaw": 0.10,
		"polel": Vector3(0.10, -0.38, -1.0).rotated(P.Z, ay), "poler": Vector3(-0.30, 0.34, -1.0).rotated(P.Z, ay)}
	var rd := R._dir(P.LOW.rotated(P.Z, ay * 0.6) + Vector3(0, 0.012 * side, 0.016 * thud), Vector3(cos(ay), sin(ay), 0.004 * thud), w)
	d = P.carbine(d, rd, w)
	d["rh"] = P.sg_r(d.sg)
	d["lh"] = P.sg_l(d.sg)
	d["railu"] = 1.0
	d["hr"] = P.rail(d, 1.0)
	d["gun"] = {"recoil": 0.20, "handle": 0.0, "side": 0.0}
	return d

const SCAN := [[0.0, -0.12], [0.35, -0.12], [0.65, -0.62], [1.45, -0.60], [1.75, 0.05], [2.3, 0.08], [2.65, 0.78], [3.7, 0.74], [4.0, -0.10], [4.6, -0.12], [4.95, -0.85], [5.9, -0.80], [6.25, 0.18], [6.8, 0.16], [7.2, -0.12]]
static func spotter(t: float) -> Dictionary:
	var p := fposmod(t / CS + 0.32, 1.0)
	var fl := P.gait(p, -0.095, V, CS)
	var fr := P.gait(p + 0.5, 0.095, V, CS)
	var side := sin(TAU * (p - 0.06))
	var up := cos(2.0 * TAU * (p - 0.30))
	var look := cyc(SCAN, t)
	var fol := cyc(SCAN, t - 0.16)
	var d := {"pel": Vector3(0.005 * sin(2.0 * TAU * (p - 0.05)), -0.026 * side, 1.040 + 0.014 * up),
		"pyaw": 0.10 * cos(TAU * (p - 0.02)), "ppitch": -0.09, "proll": 0.045 * sin(TAU * (p - 0.02)),
		"cyaw": 0.14 - 0.075 * cos(TAU * (p - 0.07)) + 0.26 * fol, "cpitch": -0.20 + 0.012 * cos(2.0 * TAU * (p - 0.14)), "croll": -0.022 * sin(TAU * (p - 0.10)),
		"hyaw": look, "hpitch": -0.11 - 0.03 * absf(look), "hroll": 0.05 * look, "hoff": Vector3(0.030, 0.010 * side, -0.014 - 0.006 * up),
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.06, "fryaw": 0.10}
	P.WK.carry(d, R.ready(), Vector3(0, 0, 0.007 * cos(2.0 * TAU * (p - 0.38))), 0.022 * cos(2.0 * TAU * (p - 0.42)))
	d["root"] = P.K.at(AT + Vector3(0.05 * sin(TAU * t / LEN), 0.06 * sin(TAU * t / LEN + 1.0), 0), 0.0)
	return R.full(d)

static func props(S: Array, T: Dictionary, t: float) -> void:
	P.heavy(S, T, heavy(t), {"t": t})
	P.spotter(S, T, spotter(t), {"t": t, "plate": true})
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	for k in 12:      # heavy feet lift a little dust
		var born := k * CH * 0.5 + 0.03 * CH
		var d := fposmod(t - born, LEN)
		if d < 0.5:
			R.dust(S, Vector3(0.30 - V * d, (-0.18 if k % 2 == 0 else 0.18), 0.0), d, 0.10, Vector3(-0.06, 0, 0.01), 0.5)
