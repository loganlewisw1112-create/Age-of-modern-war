extends RefCounted
## The Lifeline rolls in, both arms unfold on the move, each lifts a dead Blackline over the side and lays it on a rack through the open roof, and it drives off as the roof shuts.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const M = R.M
const LEN := 11.4
const G := V.GRIP
const PA := Vector3(-1.55, -3.05, 0.19)      # where the two lie
const PB := Vector3(-1.75, 3.00, 0.19)
const V0 := 4.4
const STOP := [0.25, 1.75]
const GO := [9.75, 11.6]
# wrist paths; the claw is shut on a body from GR[0] to GR[1]
const GL := [2.40, 5.50]
const GR := [3.95, 8.20]
const WL := [[1.0, Vector3(-1.55, -3.00, 2.10)], [1.80, Vector3(-1.55, -3.05, 1.42)], [2.10, Vector3(-1.55, -3.05, 1.12)], [2.40, Vector3(-1.55, -3.05, 0.83)], [2.55, Vector3(-1.55, -3.05, 0.86)],
	[3.15, Vector3(-1.95, -2.70, 2.15)], [3.80, Vector3(-2.45, -1.60, 3.42)], [4.30, Vector3(-2.35, -0.35, 3.55)], [4.75, Vector3(-2.03, 0.50, 3.10)], [5.35, Vector3(-2.0, 0.59, 2.17)], [5.50, Vector3(-2.0, 0.59, 2.15)],
	[5.80, Vector3(-2.0, 0.57, 2.55)], [6.15, Vector3(-2.15, 0.15, 3.40)], [6.60, Vector3(-2.45, -1.15, 3.55)], [7.15, Vector3(-2.05, -2.45, 2.75)], [7.9, Vector3(-1.75, -2.70, 2.35)], [9.6, Vector3(-1.70, -2.70, 2.35)]]
const WR := [[2.4, Vector3(-1.75, 2.95, 2.10)], [3.30, Vector3(-1.75, 3.00, 1.46)], [3.62, Vector3(-1.75, 3.00, 1.12)], [3.95, Vector3(-1.75, 3.00, 0.83)], [4.12, Vector3(-1.75, 3.00, 0.86)],
	[4.90, Vector3(-2.05, 2.75, 2.00)], [5.80, Vector3(-2.45, 2.15, 3.00)], [6.45, Vector3(-2.50, 1.45, 3.45)], [6.95, Vector3(-2.35, 0.30, 3.55)], [7.40, Vector3(-2.03, -0.50, 3.10)], [8.05, Vector3(-2.0, -0.59, 2.17)], [8.20, Vector3(-2.0, -0.59, 2.15)],
	[8.50, Vector3(-2.0, -0.57, 2.55)], [8.85, Vector3(-2.15, -0.15, 3.40)], [9.30, Vector3(-2.45, 1.15, 3.55)], [9.80, Vector3(-2.05, 2.40, 2.80)], [10.4, Vector3(-1.75, 2.60, 2.45)]]

static func info() -> Dictionary:
	return {"title": "Lifeline: roof pickup, both arms", "len": LEN, "loop": false, "cw": 132, "ch": 90, "px": 0.5, "py": 0.62, "K": 9, "views": [180, 0]}
static func ground(t: float) -> Vector2:
	var h: float = STOP[1] - STOP[0]
	var x := -V0 * h * 0.5
	if t < STOP[0]:
		x += V0 * (t - STOP[0])
	else:
		var s := clampf((t - STOP[0]) / h, 0.0, 1.0)
		x += V0 * h * (s - s * s * s + 0.5 * s * s * s * s)
	var q := maxf(0.0, t - GO[0])
	return Vector2(x + 0.95 * q * q * smoothstep(0.0, 0.6, q) , 0)
static func acc(t: float) -> float:
	var h := 0.03
	return (ground(t + h).x - 2.0 * ground(t).x + ground(t - h).x) / (h * h)
static func load_(t: float) -> Array:      # goal of the springs: heave, pitch, roll
	var o := [0.0, acc(t) * 0.0065, 0.0]
	for i in 2:
		var g: Array = [GL, GR][i]
		var w: Vector3 = V.path([WL, WR][i], t)
		var out: float = 1.0 - float((fold(i, t) as Array)[1])
		var kg := smoothstep(float(g[0]), float(g[0]) + 0.22, t) if t < float(g[1]) else 1.0
		o[2] += (0.0035 * out + 0.0050 * kg) * w.y * (1.0 if t < float(g[1]) else out * 0.4)
		o[0] -= 0.010 * kg
	return o
static func fold(i: int, t: float) -> Array:
	if i == 0:
		return [1.0 - V.ss(0.35, 1.55, t) + V.ss(8.70, 10.35, t), 1.0 - V.ss(0.50, 1.85, t) + V.ss(8.55, 10.10, t)]
	return [1.0 - V.ss(1.75, 3.05, t) + V.ss(9.55, 11.15, t), 1.0 - V.ss(1.90, 3.35, t) + V.ss(9.45, 10.95, t)]
static func jaw(g: Array, t: float) -> float:
	return lerpf(0.25, 0.32, V.ss(float(g[0]) - 1.0, float(g[0]) - 0.5, t)) - 0.12 * V.ss(float(g[0]) - 0.30, float(g[0]) + 0.02, t) + 0.12 * V.ss(float(g[1]) - 0.02, float(g[1]) + 0.25, t) - 0.07 * V.ss(float(g[1]) + 0.9, float(g[1]) + 1.5, t)
static func car(t: float) -> Dictionary:
	var q := V.spring("roof", load_, t)
	return {"fill": 0.45, "spin": ground(t).x / 0.70, "heave": q[0], "pitch": q[1], "roll": q[2], "cover": 0.64 * (V.ss(2.65, 3.85, t) - V.ss(8.80, 10.0, t))}

static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var a := car(t)
	var Bd := D.body(T, a)
	var arms: Array = []
	for i in 2:
		var f := fold(i, t)
		arms.append(V.arm(Bd, -1.0 if i == 0 else 1.0, V.path([WL, WR][i], t), f[0], f[1], jaw([GL, GR][i], t)))
	a["arms"] = arms
	D.lifeline(S, T, a)
	var X := V.frame(Bd)
	var g := ground(t)
	var bunks := [[0, ["shinr"], 0.0, "strap", 1.0], [2, ["arml"], -1.0, "strap", 1.0]]
	for i in 2:
		var gg: Array = [GL, GR][i]
		var hide: Array = [["shinl"], ["arml"]][i]
		var rk: int = [3, 1][i]
		var turn: float = [0.8, -0.8][i]
		if t >= float(gg[1]):
			bunks.append([rk, hide, turn, "rack", V.ss(float(gg[1]) + 0.35, float(gg[1]) + 0.85, t)])
			continue
		var P: Vector3 = [PA, PB][i] - Vector3(g.x, g.y, 0)
		var sw := Vector3.ZERO
		if t > float(gg[0]):
			var ks: Array = [WL, WR][i]
			P = V.path(ks, t) - Vector3(0, 0, G)
			var end: Vector3 = X * V.rack(rk)
			P += (end - V.rack(rk)) * V.ss(float(gg[0]) + 0.4, float(gg[0]) + 1.4, t)
			sw = V.swing("sw%d" % i, func(q: float): return V.path(ks, q), t)
		V.held(S, T, P, 0.19, V.rack(rk).z + (X * Vector3.ZERO).z, sw, hide + ["rifle"], turn)
	V.inside(S, T, a, t, bunks)
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	var g := ground(t).x
	for v: Array in [[0.0, 0.5], [0.25, 0.7], [0.5, 0.9], [0.75, 0.9], [1.0, 0.8], [1.25, 0.6], [1.5, 0.4], [10.0, 0.5], [10.3, 0.6], [10.6, 0.7], [10.9, 0.7], [11.2, 0.7]]:
		for y: float in [-1.86, 1.86]:
			for x: float in [-2.75, 0.1]:
				R.dust(S, Vector3(x + ground(v[0]).x - g, y, 0.06), t - float(v[0]), 0.42 * float(v[1]), Vector3(0.3 if v[0] < 5.0 else -0.4, 0, 0), 0.9)
	for v: Array in [[2.5, PA], [4.1, PB]]:      # dust as the bodies leave the ground
		for x: float in [-0.7, 0.0, 0.7]:
			R.dust(S, (v[1] as Vector3) + Vector3(x - g, 0, -0.15), t - float(v[0]), 0.22, Vector3.ZERO, 0.8)
