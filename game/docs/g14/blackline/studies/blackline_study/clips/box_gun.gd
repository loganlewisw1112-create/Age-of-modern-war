extends RefCounted
## The hidden roof gun: two lids open in the plain roof, the ring comes up and swings round, a Blackline rides the lift up behind it, fires on two targets, sinks back in, and the roof is a plain roof again.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const N = preload("../../atlas_blackline_trailer/ring_gun.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 14.0
const UP := 0.9
const DOWN := 10.3
const FOE := [Vector3(30.0, 13.0, 0.4), Vector3(-9.0, 27.0, 0.4)]

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: roof gun up, fire, down", "len": LEN, "loop": false, "cw": 236, "ch": 150, "px": 0.5, "py": 0.70, "K": 8, "views": [315, 25]}
static func ground(_t: float) -> Vector2:
	return Vector2(6.4, 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func shots() -> Array:
	return V.NM.bursts([[4.55, 6], [5.45, 9], [7.75, 7], [8.65, 10]])
static func aim(t: float) -> Vector2:
	var q := V.gun_lay(FOE[0]).lerp(V.gun_lay(FOE[1]), R.curve([[6.45, 0.0], [7.45, 1.03, "io"], [7.65, 1.0, "io"]], t) if t > 6.45 else 0.0)
	return Vector2(q.x + 0.012 * sin(t * 2.1), q.y + V.gun_kick(shots(), t))
static func up(t: float) -> float:
	return V.ss(UP, UP + 3.0, t) * (1.0 - V.ss(DOWN, DOWN + 2.9, t))
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	for s: float in shots():
		if t >= s and t < s + 0.03:
			o[4] -= 0.03
	return o
static func springs(t: float) -> Array:
	return V.body("gun", tab_long(), t, more)
static func tab_long() -> Array:
	return V.drive("still_l", LEN, func(_q): return 0.0, func(_q): return 0.0)
static func squad(_t: float) -> Array:
	return []
static func hull(t: float) -> Transform3D:
	return V.hulls(tab_long(), t, ground(t), springs(t))[0]
static func props(S: Array, _T: Dictionary, t: float) -> void:
	var a := {}
	var u := up(t)
	if u > 0.004:
		var q := aim(t)
		a = {"gun": u, "gyaw": q.x, "gel": q.y, "light": "off"}
	var F: Array = V.rig(S, tab_long(), t, ground(t), springs(t), a)
	if u > 0.62:
		V.gunner(S, a, F[0])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.exhaust(S, tab_long(), ground, t, 0.5)
	V.gunfire(S, T, t, shots(), aim, hull, func(q: float, i: int) -> Vector3:
		var f: Vector3 = FOE[0] if q < 7.0 else FOE[1]
		return f + Vector3(2.4 * (FX.hs(i, 2.0) - 0.5) - ground(q).x, 1.6 * (FX.hs(i, 3.0) - 0.5), -0.35), ground)
