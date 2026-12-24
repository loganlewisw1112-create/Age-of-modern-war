extends RefCounted
## Fired on while driving: the roof opens at speed, the gun comes up, and the gunner answers to the side and then behind while the truck keeps going.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 12.0
const UP := 1.0

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: roof gun fires while driving", "len": LEN, "loop": false, "cw": 340, "ch": 206, "px": 0.5, "py": 0.58, "K": 5, "views": [315, 25]}
static func speed(t: float) -> float:
	return V.path([[0.0, 11.0], [1.0, 11.4], [3.0, 13.4], [LEN + 1.0, 14.0]], t)
static func curve(t: float) -> float:      # a small swerve when the first rounds come in
	return 0.010 * (V.ss(0.9, 1.5, t) - V.ss(1.6, 2.2, t)) - 0.010 * (V.ss(2.2, 2.8, t) - V.ss(2.9, 3.5, t))
static func tab() -> Array:
	return V.drive("gundrive", LEN, speed, curve)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t)
## Two enemy positions beside the road, on the ground.
static func foes() -> Array:
	return [Vector3(mx(5.4) + 4.0, 24.0, 0.3), Vector3(mx(8.6) - 24.0, 13.0, 0.3)]
static func mx(t: float) -> float:
	return V.van(tab(), t).x
static func shots() -> Array:
	return V.NM.bursts([[4.35, 7], [5.25, 9], [6.15, 6], [8.10, 8], [9.05, 9], [10.2, 8]])
static func aim(t: float) -> Vector2:
	var H := V.fr(V.van(tab(), t))
	var f := foes()
	var a := V.gun_lay(H.affine_inverse() * (f[0] as Vector3))
	var b := V.gun_lay(H.affine_inverse() * (f[1] as Vector3))
	var q := a.lerp(b, V.ss(6.85, 7.85, t))
	return Vector2(q.x, q.y + V.gun_kick(shots(), t))
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	for s: float in shots():
		if t >= s and t < s + 0.03:
			o[4] -= 0.03
	return o
static func springs(t: float) -> Array:
	return V.body("gundrive", tab(), t, more, 1.3)
static func hull(t: float) -> Transform3D:
	return V.hulls(tab(), t, ground(t), springs(t))[0]
static func hull_w(t: float) -> Transform3D:
	return V.hulls(tab(), t, Vector2.ZERO, springs(t))[0]
static func straight() -> Array:      # the road stays straight, only the truck swerves
	var y := V.truck(tab(), 0.0).y
	var o: Array = []
	for i in 300:
		o.append([float(i - 60), y, 0.0, float(i - 60)])
	return o
static func squad(_t: float) -> Array:
	return []
static func car(t: float) -> Dictionary:
	var u := V.ss(UP, UP + 3.0, t)
	if u < 0.004:
		return {}
	var q := aim(t)
	return {"gun": u, "gyaw": q.x, "gel": q.y, "light": "off"}
static func props(S: Array, _T: Dictionary, t: float) -> void:
	V.road(S, straight(), ground(t))
	var a := car(t)
	var F: Array = V.rig(S, tab(), t, ground(t), springs(t), a, V.steer(curve(t)))
	if float(a.get("gun", 0.0)) > 0.62:
		V.gunner(S, a, F[0])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.30)
	V.exhaust(S, tab(), ground, t)
	var f := foes()
	V.gunfire(S, T, t, shots(), aim, hull, func(q: float, i: int) -> Vector3:
		var g := ground(q)
		return (f[0] if q < 7.3 else f[1]) + Vector3(2.4 * (FX.hs(i, 2.0) - 0.5) - g.x, 1.8 * (FX.hs(i, 3.0) - 0.5) - g.y, -0.25), ground)
	var e0: Vector3 = f[0] + Vector3(0, 0, 1.0)
	var e1: Vector3 = f[1] + Vector3(0, 0, 1.0)
	V.under_fire(S, T, t, [[0.55, 5, e0, [-7.0, 5.0], 1.0], [1.25, 5, e0, [-4.0, 6.0], 1.0], [2.3, 5, e0, [-7.0, 6.0], 1.0], [3.5, 4, e0, [-6.0, 4.0], 1.0], [4.9, 3, e0, [-7.0, 4.0], 1.0], [6.9, 5, e1, [-7.5, 2.0], 1.0], [7.7, 4, e1, [-7.5, 0.0], 1.0], [8.7, 3, e1, [-7.5, -1.0], 1.0]], hull_w, ground)
