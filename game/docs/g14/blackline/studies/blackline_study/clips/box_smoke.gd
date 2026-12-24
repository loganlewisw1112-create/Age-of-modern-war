extends RefCounted
## Caught in the open: fire comes in from the left, the roof tubes at all four corners go off in a ripple, the truck brakes inside its own cloud, turns away unseen and drives out of the far side.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const MV = preload("../mastmove.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 12.6
const POP := 1.75
const FLY := 1.05
const E1 := Vector3(9.0, -26.0, 1.2)
const E2 := Vector3(24.0, -25.0, 1.2)

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: smoke covers its escape", "len": LEN, "loop": false, "cw": 340, "ch": 220, "px": 0.5, "py": 0.60, "K": 5, "views": [315, 25]}
static func speed(t: float) -> float:
	return V.path([[0.0, 9.0], [POP, 8.8], [POP + 0.25, 8.2], [POP + 1.8, 0.5], [POP + 2.2, 0.0], [POP + 3.5, 0.0], [POP + 4.6, 1.2], [POP + 7.4, 5.0], [LEN + 2.0, 8.0]], t)
static func curve(t: float) -> float:
	return 0.050 * V.ss(4.6, 6.0, t) * (1.0 - V.ss(9.0, 10.8, t))
static func tab() -> Array:
	return V.drive("smoke", LEN, speed, curve)
static func ground(t: float) -> Vector2:      # follows, holds the cloud, then goes with the truck
	return V.mid(tab(), t) + Vector2(-2.0, 0) * V.ss(2.0, 4.0, t) * (1.0 - V.ss(6.5, 9.5, t))
static func when(b: int, i: int) -> float:
	return POP + 0.075 * i + 0.045 * b
static func more(t: float) -> Array:      # every shot pushes the roof down a little
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	for b in 4:
		for i in 4:
			var d := t - when(b, i)
			if d >= 0.0 and d < 0.04:
				o[3] -= 0.05
				o[4] += 0.03 * (-1.0 if b % 2 == 0 else 1.0)
	return o
static func springs(t: float) -> Array:
	return V.body("smoke", tab(), t, more, 1.6)
static func hull(t: float) -> Transform3D:
	return V.hulls(tab(), t, Vector2.ZERO, springs(t))[0]
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	V.rig(S, tab(), t, ground(t), springs(t), {"smoke": V.ss(POP - 0.45, POP - 0.10, t) * (1.0 - V.ss(4.4, 5.0, t))}, V.steer(curve(t)))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	var W := Vector3(-g.x, -g.y, 0)
	V.dust(S, tab(), ground, t, 0.45)
	V.exhaust(S, tab(), ground, t)
	for b in 4:
		for i in 4:
			var t0 := when(b, i)
			if t < t0:
				continue
			var H := hull(t0)
			var q := V.tube(b, i)
			var v: Vector3 = H.basis * (q[1] as Vector3) * [5.6, 3.0, 4.2, 6.6][i] + Vector3(8.8, 0, 0)
			MV.grenade(S, T, H * (q[0] as Vector3), v, t - t0, W + Vector3(0.75, 0, 0) * maxf(0.0, t - t0 - FLY), FLY, [3.5, 3.3, 3.4, 3.7][i], b * 4.3 + i * 1.7)
	for j in 5:      # the tubes throw high as well: the cloud closes over the roof
		var c := hull(POP + FLY + 0.55 + 0.1 * j) * Vector3([-6.6, -3.2, 0.2, 3.6, 6.8][j], [0.7, -0.6, 0.5, -0.7, 0.4][j], 2.7)
		V.NM.cloud(S, c + W + Vector3(0.75, 0, 0) * maxf(0.0, t - POP - FLY), t - POP - FLY - 0.10 - 0.05 * j, 1.75, 2.3 + j * 1.9)
	V.under_fire(S, T, t, [[0.25, 5, E1, [-7.0, 6.0], -1.0], [0.75, 4, E2, [-2.0, 7.0], -1.0], [1.15, 5, E1, [-7.5, 5.0], -1.0], [1.80, 5, E2, [-6.0, 6.0], -1.0], [2.45, 5, E1, [-7.0, 5.0], -1.0],
		[3.30, 5, E2, null, -1.0, Vector3(18, 4, 2)], [4.10, 5, E1, null, -1.0, Vector3(20, 5, 2)], [4.95, 5, E2, null, -1.0, Vector3(24, 6, 1.5)], [5.9, 4, E1, null, -1.0, Vector3(15, 6, 2)], [6.9, 4, E2, null, -1.0, Vector3(22, 6, 2)]], hull, ground)
