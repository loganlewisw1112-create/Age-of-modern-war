extends RefCounted
## Total loss: a rocket goes in through the side, everything inside goes off at once. Roof and walls fly, the truck is dragged to a stop by the burning wreck. Nobody gets out.
const R = preload("../rig.gd")
const K = preload("../../atlas_blackline_trailer/boxwreck.gd")
const V = K.V
const MV = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const RK = K.RK
const X = V.X
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 11.0
const H := 1.35
const B := 1.55
const B2 := 1.95
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: total loss", "len": LEN, "loop": false, "cw": 380, "ch": 250, "px": 0.5, "py": 0.62, "K": 5, "views": [315, 160]}
static func speed(t: float) -> float:
	return V.path([[0.0, 8.0], [B, 8.0], [B + 0.3, 6.4], [B + 2.9, 0.0], [LEN + 1.0, 0.0]], t)
static func curve(t: float) -> float:
	return 0.028 * V.ss(B, B + 0.4, t)
static func tab() -> Array:
	return V.drive("total", LEN, speed, curve)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t) + Vector2(-1.5, 0) * V.ss(B, B + 2.0, t)
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	if t > H and t < H + 0.05:
		o[4] += 0.16
	if t > B and t < B + 0.09:
		o[3] += 0.75
		o[1] -= 0.10
		o[4] += 0.25
	if t > B2 and t < B2 + 0.08:
		o[0] += 0.55
		o[1] += 0.10
	var s := V.ss(B + 0.2, B + 1.3, t)
	o[3] -= 0.20 * s
	o[4] += 0.035 * s
	var s2 := V.ss(B2 + 0.1, B2 + 1.2, t)
	o[0] -= 0.16 * s2
	o[1] -= 0.030 * s2
	o[2] += 0.05 * s2
	return o
static func springs(t: float) -> Array:
	return V.body("total", tab(), t, more, 1.3)
static func hulls(t: float) -> Array:
	return V.hulls(tab(), t, ground(t), springs(t))
static func world(t: float) -> Transform3D:
	return V.hulls(tab(), t, Vector2.ZERO, springs(t))[0]
static func on(i: int, p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return (hulls(q)[i] as Transform3D) * p
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func shift(t: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-ground(t).x, -ground(t).y, 0))
static func squad(_t: float) -> Array:
	return []
## [kind, width, x, side, speed out, turning, height it comes to rest on]
const ROOF := [[5.0, -5.7, Vector3(-4.5, 3.8, 11.0), Vector3(2.6, 1.1, 0.5)], [5.6, -0.3, Vector3(1.0, -7.2, 13.0), Vector3(-2.9, 0.7, 0.4)], [5.2, 5.2, Vector3(3.4, 5.9, 10.0), Vector3(3.1, -0.8, 0.6)]]
const WALL := [[4.0, -5.4, 1.0, Vector3(-1.6, 7.0, 5.2), Vector3(-2.9, 0.4, 0.3)], [4.4, -1.0, 1.0, Vector3(0.6, 9.2, 5.8), Vector3(-3.4, -0.5, 0.2)], [3.2, 3.6, 1.0, Vector3(2.5, 7.8, 4.8), Vector3(-2.7, 0.6, -0.4)],
	[4.2, -4.6, -1.0, Vector3(-1.0, -7.6, 5.4), Vector3(3.0, 0.5, 0.3)], [4.6, 0.4, -1.0, Vector3(1.8, -8.8, 6.0), Vector3(3.3, -0.4, 0.2)]]
static func sheets(S: Array, t: float) -> void:
	var W := world(B)
	var v0 := Vector3(5.0, 0, 0)
	for i in ROOF.size():
		var q: Array = ROOF[i]
		var P: Array = []
		K.sheet(P, 0, q[0], shift(t) * RK.thrown(K.roof_at(W, q[1]), (q[2] as Vector3) + v0, q[3], 0.0, t - B - 0.02 * i, 0.06))
		V.V.scorch(P, 0, 0.6)
		S.append_array(P)
	for i in WALL.size():
		var q: Array = WALL[i]
		var P: Array = []
		K.sheet(P, 1, q[0], shift(t) * RK.thrown(K.wall_at(W, q[1], q[2]), (q[3] as Vector3) + v0, q[4], 0.0, t - B - 0.015 * i, 0.06))
		V.V.scorch(P, 0, 0.6)
		S.append_array(P)
static func props(S: Array, T: Dictionary, t: float) -> void:
	V.road(S, V.bend(0.0, -1.9, 200.0, 10.0, 0.0), ground(t), 0.0, 3.9, 50.0)
	if t < B:
		var F: Array = V.rig(S, tab(), t, ground(t), springs(t))
		if t >= H:
			var n := S.size()
			MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(-0.6, 1.906, 2.9), Vector3(0, 1, 0), 0.26, t - H, 3.0)
			R._move(S, n, S.size(), F[0])
		return
	var F := hulls(t)
	var n := S.size()
	var skip := []
	for i in 4:
		skip.append_array(["r%d-1" % i, "r%d1" % i])
	V.wheels(S, tab(), t, ground(t), V.steer(curve(t)), skip)
	V.cab(S, F[1], 1.0 if t < B2 else 0.0)
	V.hoses(S, F)
	V.V.scorch(S, n, 0.15 + 0.68 * V.ss(B2, B2 + 0.6, t) + 0.12 * V.ss(B2 + 1.0, LEN, t))
	n = S.size()
	K.gutted(S, F[0], 1.0, ["r21", "r01"])
	V.V.scorch(S, n, 0.80 + 0.15 * V.ss(B + 1.0, LEN, t))
	sheets(S, t)
	var W := world(B)
	n = S.size()
	K.wheel(S, W * Vector3(-4.56, 1.7, 0.6), Vector3(4.6, 5.0, 4.4), t - B, ground(t), 2.9)
	K.wheel(S, W * Vector3(-7.20, 1.7, 0.6), Vector3(-1.0, 4.2, 5.4), t - B, ground(t), 2.2)
	V.V.scorch(S, n, 0.5)
	n = S.size()
	var nm := ["arml", "head", "legr", "chest", "armr", "rifle", "legl", "arml", "head", "chest", "legr", "rifle", "armr", "pelvis"]
	for i in nm.size():
		var a := i * 2.399 + 0.6
		var h := K.hs(i, 12.0)
		var sp := 3.0 + 4.2 * h
		K.part_at(S, T, nm[i], W * Vector3(-6.0 + 0.9 * i, 0.8 * sin(a), 2.6), Vector3(4.0 + cos(a) * sp, sin(a) * (sp + 2.5), 5.0 + 4.5 * K.hs(i, 15.0)), t - B, h, ground(t))
	V.V.scorch(S, n, 0.7)
	V.NM.scraps(S, T, on(0, Vector3(0, 0, 3.0)).call(B), Vector3(0.3, 0, 0.5), t - B, 26, 9.0, back(B, t), 1.7)
	V.NM.scraps(S, T, on(1, Vector3(1.5, 0, 2.4)).call(B2), Vector3(0.3, 0.5, 0.3), t - B2, 16, 4.0, back(B2, t), 1.4)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.45)
	V.exhaust(S, tab(), ground, minf(t, B2), 1.0 - V.ss(B2, B2 + 0.05, t))
	var hp: Vector3 = on(0, Vector3(-0.6, 1.9, 2.9)).call(H)
	MV.rocket(S, T, t, H, Vector3(16.0, 34.0, 2.4), hp, back(H, t))
	FX.blast(S, T, hp + back(H, t), t - H, 0.45, {"air": true})
	for i in 5:      # it runs through the whole box in a tenth of a second
		var q: Array = [[-0.6, 0.0, 2.1], [-5.2, 0.05, 1.55], [3.8, 0.05, 1.6], [6.9, 0.12, 1.3], [-7.6, 0.14, 1.1]][i]
		FX.blast(S, T, (on(0, Vector3(q[0], 0, 3.0)).call(B) as Vector3) + back(B, t), t - B - float(q[1]), q[2], {"air": true})
	FX.blast(S, T, (on(1, Vector3(1.8, 0, 2.2)).call(B2) as Vector3) + back(B2, t), t - B2, 1.35, {"air": true})
	var c0 := on(0, Vector3(-0.6, 0, 0)).call(B) + back(B, t) as Vector3
	K.ring(S, c0, t - B, 13.0)
	for i in 3:
		K.fireball(S, c0 + Vector3([-4.6, 0.6, 5.0][i] + 2.0 * minf(1.0, t - B), 0, 2.4), t - B - [0.05, 0.0, 0.06][i], [3.6, 5.0, 3.5][i], [2.0, 7.0, 11.0][i], 3.0)
	K.fireball(S, (on(1, Vector3(1.6, 0, 2.4)).call(B2) as Vector3) + back(B2, t), t - B2, 2.9, 16.0)
	RK.column(S, on(0, Vector3(-1.4, 0, 3.4)).call(t), t, 11.0 * V.ss(B + 0.8, B + 6.0, t), 1.5, 3.0, Vector3(-1.2, 0.5, 0), 0.10, 54, 0.115)
	var fire := [[0, Vector3(-6.4, 0.3, 1.9), 0.25, 1.35, 0.9], [0, Vector3(-3.4, -0.5, 1.9), 0.3, 1.7, 1.1], [0, Vector3(-0.4, 0.4, 1.9), 0.2, 2.0, 1.25], [0, Vector3(2.8, -0.3, 1.9), 0.3, 1.7, 1.1], [0, Vector3(5.6, 0.3, 1.9), 0.35, 1.45, 0.9], [1, Vector3(1.7, 0.2, 3.3), 0.65, 1.35, 1.0], [1, Vector3(3.6, 0.7, 2.4), 0.9, 0.85, 0.6], [1, Vector3(-3.6, 1.2, 1.0), 0.8, 0.8, 0.5]]
	for i in fire.size():
		var q: Array = fire[i]
		V.V.burn(S, T, on(q[0], q[1]), t, B + float(q[2]), float(q[3]), q[4], 2 + 3 * i)
	for i in 3:      # where the big sheets land
		var q: Array = ROOF[i]
		var X1: Transform3D = RK.thrown(K.roof_at(world(B), q[1]), (q[2] as Vector3) + Vector3(5, 0, 0), q[3], 0.0, 4.0, 0.06)
		var vz: float = (q[2] as Vector3).z
		var tf := (vz + sqrt(vz * vz + 19.62 * 4.3)) / 9.81
		for k in 5:
			var a := TAU * k / 5.0
			var c := shift(t) * X1.origin
			R.dust(S, Vector3(c.x + 1.8 * cos(a), c.y + 1.4 * sin(a), 0.06), t - B - 0.02 * i - tf, 0.95, Vector3(cos(a), sin(a), 0) * 0.6, 1.1)
