extends RefCounted
## Knocked out: two rockets, the cab burns, the trailer burns inside. It rolls to a stop, the ramp drops and what can still walk comes out - six damaged Blacklines, two without an arm - and takes up a position away from the fire. Then the rest goes up behind them.
const R = preload("../rig.gd")
const K = preload("../../atlas_blackline_trailer/boxwreck.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const LM = preload("box_limp.gd")
const V = K.V
const MV = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const Q = W.Q
const RK = K.RK
const X = V.X
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 19.6
const H1 := 1.10      # tractor
const H2 := 1.85      # trailer
const STOP := 4.20
const DROP := 4.70
const GO := 5.35
const B := 16.70      # the magazine goes
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: knocked out, survivors climb out", "len": LEN, "loop": false, "cw": 440, "ch": 226, "px": 0.5, "py": 0.58, "K": 5, "views": [315, 160]}
static func speed(t: float) -> float:
	return V.path([[0.0, 7.6], [H1, 7.6], [H1 + 0.4, 6.4], [H2 + 0.3, 4.6], [STOP, 0.0], [LEN + 1.0, 0.0]], t)
static func curve(t: float) -> float:
	return 0.022 * V.ss(H1, H1 + 0.4, t)
static func tab() -> Array:
	return V.drive("wreck", LEN, speed, curve, STOP + 0.4)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t).lerp(Vector2(-3.2, 0.6), V.ss(3.2, 6.6, t))
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	if t > H1 and t < H1 + 0.07:
		o[0] += 0.35
		o[2] -= 0.30
	if t > H2 and t < H2 + 0.07:
		o[4] -= 0.40
		o[3] += 0.20
	if t > B and t < B + 0.08:
		o[3] += 0.55
		o[4] += 0.20
	var s := V.ss(H1 + 0.2, H1 + 1.8, t)
	o[0] -= 0.10 * s
	o[1] -= 0.018 * s
	o[2] -= 0.030 * s
	o[4] += 0.012 * V.ss(H2, STOP, t)
	return o
static func springs(t: float) -> Array:
	return V.body("wreck", tab(), t, more, 1.2)
static func hulls(t: float) -> Array:
	return V.hulls(tab(), t, ground(t), springs(t))
static func on(i: int, p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return (hulls(q)[i] as Transform3D) * p
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func shift(t: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-ground(t).x, -ground(t).y, 0))
static func ramp(t: float) -> float:      # one latch jams: it hangs for a moment, then falls
	return clampf(R.curve([[DROP, 0.0], [DROP + 0.25, 0.13, "o"], [DROP + 0.62, 0.15], [DROP + 1.25, 1.0, "i"], [DROP + 1.33, 0.975, "o"], [DROP + 1.42, 1.0, "i"]], t), 0.0, 1.0)

static var acts: Array = []
## what is wrong with each: "arm" = left arm gone, "dead" = left arm hangs
const HURT := {21: "arm", 9: "arm", 22: "dead", 10: "", 20: "dead", 8: ""}
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in [
		{"i": 10, "ga": GO + 0.60, "v": 2.60, "pts": [Vector2(-15.4, -1.4), Vector2(-20.8, -1.9)], "k": 1.0, "look": [[0.0, Vector2(-34, 12)]]},
		{"i": 22, "ga": GO + 1.20, "v": 2.25, "pts": [Vector2(-15.2, 1.3), Vector2(-20.0, 2.2)], "k": 0.0, "look": [[0.0, Vector2(-26, 24)]]},
		{"i": 9, "ga": GO + 1.90, "v": 2.10, "pts": [Vector2(-15.2, -1.5), Vector2(-19.2, -4.4)], "k": 0.0, "look": [[0.0, Vector2(-36, -12)]]},
		{"i": 21, "ga": GO + 2.55, "v": 2.10, "pts": [Vector2(-15.0, 1.5), Vector2(-18.6, 4.8)], "k": 1.0, "look": [[0.0, Vector2(-16, 30)]]},
		{"i": 8, "ga": GO + 3.25, "v": 2.45, "pts": [Vector2(-15.0, -1.8), Vector2(-17.0, -6.4)], "k": 1.0, "look": [[0.0, Vector2(-20, -32)]]},
		{"i": 20, "ga": GO + 3.85, "v": 2.05, "pts": [Vector2(-15.2, 1.2), Vector2(-18.2, 0.6)], "k": 0.0, "look": [[0.0, Vector2(-30, 9)]]}]:
		acts.append(W.leave(q))
	for n in 2:
		for c: Dictionary in acts:
			W.lay(c)
static func pose(c: Dictionary, t: float) -> Dictionary:
	var p := W.rob(c, t)
	var kind: String = HURT[int(c.i)]
	var on_ := V.ss(float(c.ga) + 0.2, float(c.ga) + 0.7, t) * (1.0 - V.ss(float(c.gb) - 0.6, float(c.gb), t))
	if on_ > 0.0:
		var dip := pow(0.5 + 0.5 * sin(TAU * Q.phase(c, t) + (0.0 if int(c.i) % 2 == 0 else PI)), 2.0) * on_
		p["pel"] = (p.pel as Vector3) + Vector3(0, 0, -0.045 * dip)
		p["croll"] = float(p.croll) + (0.11 if int(c.i) % 2 == 0 else -0.09) * dip
		p["cpitch"] = float(p.cpitch) - 0.08 * on_
	if kind == "arm":
		p["hide"] = ["arml"]
	elif kind == "dead":
		p["lh"] = LM.dead_arm(p, t, on_)
	p["lit"] = 1.0 if kind == "" else 0.55 + 0.45 * float(FX.hs(int(t * 9.0) + int(c.i), 2.0) > 0.35)
	return p
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	V.road(S, V.bend(-60.0, -1.9, 200.0, 10.0, 0.0), ground(t), 0.0, 3.9, 50.0)
	var n := S.size()
	var flick := 1.0 if t < H1 else (0.0 if t > H1 + 1.2 or FX.hs(floorf(t * 13.0), 5.0) < 0.5 else 1.0)
	var a := {"light": "white" if t < H2 else "off"}
	if t > DROP - 0.02:
		a["ramp"] = ramp(t)
		a["clamp"] = W.clamps(acts, t)
	var F: Array
	if t < B:
		F = V.rig(S, tab(), t, ground(t), springs(t), a, V.steer(curve(t)), flick)
	else:
		F = hulls(t)
		var skip := []
		for i in 4:
			skip.append_array(["r%d-1" % i, "r%d1" % i])
		V.wheels(S, tab(), t, ground(t), V.steer(curve(t)), skip)
		V.cab(S, F[1], 0.0)
		V.hoses(S, F)
		K.gutted(S, F[0], 1.0)
	V.V.scorch(S, n, 0.30 * V.ss(H1, H1 + 1.5, t) + 0.22 * V.ss(STOP, B, t) + 0.33 * V.ss(B, B + 0.4, t))
	n = S.size()
	if t >= H1:
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(1.55, 1.62, 1.95), Vector3(0, 1, 0), 0.30, t - H1, 3.0)
		R._move(S, n, S.size(), F[1])
	n = S.size()
	if t >= H2 and t < B:
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(1.4, 1.906, 2.9), Vector3(0, 1, 0), 0.42, t - H2, 6.0)
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(2.5, 1.906, 2.5), Vector3(0, 1, 0), 0.14, t - H2, 2.0)
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(0.3, 1.906, 3.4), Vector3(0, 1, 0), 0.11, t - H2, 8.0)
		R._move(S, n, S.size(), F[0])
	if t > DROP and t < B:
		var out := {}
		for c: Dictionary in acts:
			out[int(c.i)] = float(c.ga) - 0.38
		for i: int in [11, 23, 10, 22, 9, 21, 8, 20, 7, 19, 6, 18]:
			if t < float(out.get(i, 1e9)):
				if out.has(i):
					W.dock(S, i, F[0])
				else:      # these stay behind, dark
					V.put(S, V.store("gone%d" % i, func(P: Array, T2: Dictionary) -> void:
						var p := W.docked(i)
						p["lit"] = 0.0
						p["hpitch"] = -0.55
						p["hroll"] = 0.2 * (1.0 if i % 2 else -1.0)
						R.build(P, T2, p)), F[0])
	n = S.size()
	for c: Dictionary in acts:
		if t >= float(c.ga) - 0.38 and t > DROP:
			var p := pose(c, t)
			R.build(S, T, p)
			if HURT[int(c.i)] != "":
				LM.hurt(S, T, p, LM.G if HURT[int(c.i)] == "arm" else 100 + int(c.i), t)
	R._move(S, n, S.size(), shift(t))
	V.NM.scraps(S, T, on(1, Vector3(1.5, 1.7, 2.0)).call(H1), Vector3(0.3, 0.9, 0.1), t - H1, 10, 4.0, back(H1, t), 1.1)
	V.NM.scraps(S, T, on(0, Vector3(1.4, 1.9, 2.9)).call(H2), Vector3(0.3, 0.9, 0.1), t - H2, 12, 8.0, back(H2, t), 1.1)
	if t >= B:
		var H := V.hulls(tab(), B, Vector2.ZERO, springs(B))[0] as Transform3D
		for i in 3:
			var P: Array = []
			K.sheet(P, 0, [5.0, 5.6, 5.2][i], shift(t) * RK.thrown(K.roof_at(H, [-5.7, -0.3, 5.2][i]), [Vector3(0.6, -6.6, 8.6), Vector3(1.6, 6.8, 10.0), Vector3(2.6, -5.4, 9.0)][i], [Vector3(-2.4, 0.5, 0.3), Vector3(2.8, 0.5, 0.4), Vector3(-2.7, -0.5, 0.4)][i], 0.0, t - B, 0.06))
			V.V.scorch(P, 0, 0.7)
			S.append_array(P)
		for i in 4:
			var P: Array = []
			var s := 1.0 if i < 2 else -1.0
			K.sheet(P, 1, 4.4, shift(t) * RK.thrown(K.wall_at(H, [-2.6, 3.2, -3.0, 3.0][i], s), Vector3([0.8, 1.8, 0.6, 1.9][i], s * [6.6, 7.6, 7.0, 6.4][i], [4.6, 5.2, 5.0, 4.4][i]), Vector3(-s * [2.8, 3.2, 3.0, 2.7][i], 0.4, 0.3), 0.0, t - B, 0.06))
			V.V.scorch(P, 0, 0.7)
			S.append_array(P)
		V.NM.scraps(S, T, on(0, Vector3(1, 0, 3.0)).call(B), Vector3(0.6, 0, 0.5), t - B, 22, 9.0, back(B, t), 1.5)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	V.dust(S, tab(), ground, t, 0.40)
	V.exhaust(S, tab(), ground, minf(t, H1 + 0.05), 1.0 - V.ss(H1, H1 + 0.05, t))
	var p1: Vector3 = on(1, Vector3(1.55, 1.62, 1.95)).call(H1)
	var p2: Vector3 = on(0, Vector3(1.4, 1.92, 2.9)).call(H2)
	MV.rocket(S, T, t, H1, Vector3(22.0, 33.0, 2.4), p1, back(H1, t))
	MV.rocket(S, T, t, H2, Vector3(17.0, 34.0, 2.4), p2, back(H2, t))
	FX.blast(S, T, p1 + back(H1, t), t - H1, 0.80, {"air": true})
	FX.blast(S, T, p2 + back(H2, t), t - H2, 0.95, {"air": true})
	var up := V.ss(STOP, B, t)
	var out := 1.0 if t < B else 1.35
	V.V.burn(S, T, on(1, Vector3(1.7, 0.6, 3.2)), t, H1 + 0.25, 1.05 + 0.45 * up, 0.85, 2)
	V.V.burn(S, T, on(1, Vector3(1.4, 1.75, 1.9)), t, H1 + 0.15, 0.75 + 0.2 * up, 0.35, 5)
	V.V.burn(S, T, on(1, Vector3(3.4, -0.3, 2.9)), t, STOP + 0.8, 0.95 + 0.4 * up, 0.7, 8)
	if t < B:
		V.V.burn(S, T, on(0, Vector3(1.4, 1.98, 2.7)), t, H2 + 0.15, 0.62 + 0.45 * up, 0.75, 11)
		V.V.burn(S, T, on(0, Vector3(2.4, 1.98, 2.4)), t, STOP, 0.40 + 0.3 * up, 0.25, 13)
		for k in 34:      # smoke rolls out over the ramp and under the roof edge
			var b := DROP + 0.5 + (floorf((t - DROP - 0.5) / 0.09) - k) * 0.09
			var d := t - b
			if b < DROP + 0.5 or d < 0.0:
				continue
			var h := K.hs(roundf(b / 0.09), 3.0)
			var c := on(0, Vector3(-8.2, 1.1 * (h - 0.5) * 2.0, 3.9)).call(b) + back(b, t) + Vector3(-1.1 * d, 0.25 * d, 1.25 * d) as Vector3
			FX.soft(M.part(S, 8), c, 0.30 + 0.42 * d, Color(0.13, 0.12, 0.12, (0.20 + 0.16 * up) * minf(1.0, d * 4.0) * maxf(0.0, 1.0 - d / 3.0)))
	else:
		for i in 5:
			V.V.burn(S, T, on(0, Vector3([-6.2, -3.4, -0.4, 2.8, 5.6][i], [0.3, -0.5, 0.4, -0.3, 0.3][i], 1.9)), t, B + 0.25, [1.3, 1.6, 1.9, 1.7, 1.4][i], 0.9, 20 + 3 * i)
		var c: Vector3 = on(0, Vector3(1.5, 0, 0)).call(B) + back(B, t)
		K.ring(S, c, t - B, 11.0)
		K.fireball(S, c + Vector3(2.4, 0, 2.4), t - B, 4.0, 7.0, 3.0)
		K.fireball(S, c + Vector3(-3.4, 0, 2.4), t - B - 0.06, 3.2, 3.0, 2.5)
		FX.blast(S, T, c + Z * 3.0, t - B, 1.6, {"air": true})
	for k in 5:
		var e := on(0, Vector3(-12.9, -1.2 + 0.6 * k, 0)).call(t) as Vector3
		R.dust(S, Vector3(e.x, e.y, 0.05), t - DROP - 1.25, 0.55, Vector3(-0.5, 0, 0.05), 1.0)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	if q[0] == "0":
		print("NOTE set ", acts.map(func(c): return "%d %.2f" % [c.i, c.gb]))
	W.report(acts, 4.0, B, 0.02, [int(q[0]), int(q[1])])
