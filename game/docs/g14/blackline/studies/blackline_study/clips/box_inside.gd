extends RefCounted
## Inside view of the unloading, near wall cut away: the light goes out, the clamps swing open pair by pair from the back, 24 Blacklines step out of their docks, file down the walkway and out over the ramp. The heavy pair waits.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const M = R.M
const LEN := 12.0
const GO := 2.60

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: unloading seen from inside", "len": LEN, "loop": false, "cw": 340, "ch": 172, "px": 0.5, "py": 0.62, "K": 6, "views": [315, 340]}
static func ground(_t: float) -> Vector2:
	return Vector2(0.2, 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func car(t: float) -> Dictionary:
	setup()
	return {"cut": {"near": 1.0}, "ramp": clampf(R.curve([[1.35, 0.0], [2.35, 1.0, "i"], [2.43, 0.985, "o"], [2.51, 1.0, "i"]], t), 0.0, 1.0), "light": "white" if t < 1.15 else "off", "clamp": W.clamps(acts, t)}
static var acts: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	var out := [[Vector2(-16.5, 1.4), Vector2(-24.0, 3.0)], [Vector2(-16.0, 2.6), Vector2(-22.0, 9.0)], [Vector2(-15.2, 3.0), Vector2(-17.0, 13.0)], [Vector2(-16.0, 2.0), Vector2(-24.0, 6.5)]]
	for n in 12:
		for s: float in [-1.0, 1.0]:
			var q: Array = out[n % 4]
			acts.append(W.leave({"i": 11 - n if s < 0.0 else 23 - n, "ga": GO + 0.48 * n + (0.0 if s < 0.0 else 0.17), "v": 2.9, "pts": [Vector2(q[0].x, q[0].y * s), Vector2(q[1].x, q[1].y * s)], "look": [[0.0, Vector2(-40, 9 * s)]]}))
static func gone(c: Dictionary, t: float) -> bool:      # out of the picture
	return W.Q.pos(c, t).x < -19.0
static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for c: Dictionary in acts:
		if t >= float(c.ga) - 0.38 and not gone(c, t):
			var p := W.rob(c, t)
			p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
			o.append(p)
	return o
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var F: Array = V.rig(S, tab(), 0.0, ground(t), [0.0, 0.0, 0.0, 0.0, 0.0], car(t))
	for c: Dictionary in acts:
		if t < float(c.ga) - 0.38:
			W.dock(S, int(c.i), F[0])
	V.stuff(S, F[0], 1.0)
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	var g := ground(t)
	for k in 5:
		R.dust(S, Vector3(W.XT - g.x, 0.65 * (k - 2), 0.05), t - 2.35, 0.55, Vector3(-0.6, 0.15 * (k - 2), 0), 1.0)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	W.report(acts, 2.2, LEN - 1.0, 0.02, [int(q[0]), int(q[1])])
