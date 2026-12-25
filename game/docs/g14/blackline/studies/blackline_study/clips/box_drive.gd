extends RefCounted
## The Atlas box trailer as plain cargo: comes down the road, takes a wide right-hand bend with the trailer cutting in behind the truck, straightens and drives off.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const M = R.M
const LEN := 10.0

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: road and a wide turn", "len": LEN, "loop": false, "cw": 324, "ch": 204, "px": 0.5, "py": 0.60, "K": 5, "views": [315, 160]}
static func speed(t: float) -> float:
	return V.path([[0.0, 9.0], [1.2, 8.6], [2.6, 6.2], [6.4, 6.2], [8.4, 8.4], [12.0, 10.0]], t)
static func curve(t: float) -> float:
	return -0.025 * V.ss(0.7, 1.4, t) * (1.0 - V.ss(1.7, 2.4, t)) + 0.055 * V.ss(2.3, 3.5, t) * (1.0 - V.ss(6.0, 7.4, t))
static func tab() -> Array:
	return V.drive("drive", LEN, speed, curve)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t)
static func squad(_t: float) -> Array:
	return []
static func wide(s: float) -> float:
	return 3.9 + 1.4 * R.ss(10.0, 24.0, s) * (1.0 - R.ss(46.0, 62.0, s))
static func props(S: Array, T: Dictionary, t: float) -> void:
	V.road(S, V.bend(6.95, -1.9, 21.0, 30.0, 1.1022), ground(t), 0.0, wide)      # the truck borrows the far lane, so that the trailer clears the inside of the bend
	V.rig(S, tab(), t, ground(t), V.body("drive", tab(), t), {}, V.steer(curve(t)))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.22)
	V.exhaust(S, tab(), ground, t)
