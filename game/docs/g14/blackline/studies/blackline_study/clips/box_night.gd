extends RefCounted
## Silent at night: no lights, the truck coasts in, ramp and doors come down slowly, 23 Blacklines slip out low and quiet and vanish into the dark; the trailer shuts and rolls away as plain cargo.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const X = preload("../../atlas_blackline_trailer/trailer.gd")
const N = preload("../../atlas_blackline_trailer/ring_gun.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 20.4
const STOP := 2.60
const GO := 4.60      # first robots step off

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: silent at night", "len": LEN, "loop": false, "night": 1, "cw": 384, "ch": 206, "px": 0.5, "py": 0.57, "K": 5, "views": [315, 160]}
static func speed(t: float) -> float:
	return V.path([[0.0, 3.4], [0.8, 2.8], [2.1, 0.5], [STOP, 0.0], [LEAVE, 0.0], [LEAVE + 1.4, 1.2], [LEN + 1.0, 4.2]], t)
static func curve(_t: float) -> float:
	return 0.0
static func tab() -> Array:
	return V.drive("night", LEN, speed, curve, STOP + 0.5)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t).lerp(Vector2(-1.2, 0.0), V.ss(1.0, 3.6, t) * (1.0 - 0.6 * V.ss(17.6, 20.4, t)))
static func more(_t: float) -> Array:
	return [0.0, 0.0, 0.0, 0.0, 0.0]
static func springs(t: float) -> Array:
	return V.body("night", tab(), t, more)
const LEAVE := 17.4
static func open(t: float, a: float, b: float) -> float:      # let down slowly on the rams, up again when all are out
	return V.ss(a, b, t) * (1.0 - V.ss(15.2, 17.0, t))
static func car(t: float) -> Dictionary:
	setup()
	return {"ramp": open(t, 2.7, 5.1), "door": open(t, 2.9, 5.0), "light": "off", "clamp": W.clamps(acts, t)}

static var acts: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in plan():
		acts.append(W.leave(q))
	for n in 2:
		for c: Dictionary in acts:
			W.lay(c)
static func plan() -> Array:
	var o: Array = []
	var ramp := [[Vector2(-15.0, 1.6), Vector2(-18.4, 2.4), Vector2(-40, 5)], [Vector2(-14.6, 2.6), Vector2(-16.6, 5.6), Vector2(-36, 16)], [Vector2(-14.0, 3.0), Vector2(-13.8, 7.8), Vector2(-26, 30)], [Vector2(-15.0, 1.2), Vector2(-20.2, 5.2), Vector2(-40, 14)],
		[Vector2(-13.8, 3.0), Vector2(-10.6, 8.6), Vector2(-14, 34)], [Vector2(-14.6, 1.9), Vector2(-16.0, 2.6), Vector2(-40, 8)], [Vector2(-13.6, 3.2), Vector2(-7.0, 7.4), Vector2(-4, 34)], [Vector2(-13.6, 2.8), Vector2(-9.6, 5.2), Vector2(-10, 34)]]
	for n in 8:
		for s: float in [-1.0, 1.0]:
			var q: Array = ramp[n]
			o.append({"i": 11 - n if s < 0.0 else 23 - n, "ga": GO + 0.62 * n + (0.0 if s < 0.0 else 0.24), "v": 2.35, "hu": 1.0, "pts": [Vector2(q[0].x, q[0].y * s), Vector2(q[1].x + (0.0 if s < 0.0 else 0.5), q[1].y * s)], "k": 1.0 if n != 2 and n != 6 else 0.0, "look": [[0.0, Vector2(q[2].x, q[2].y * s)], [9.0 + 0.2 * n, Vector2(q[2].x + 7.0, q[2].y * s * 1.1)], [11.2 + 0.1 * n, Vector2(q[2].x - 3.0, q[2].y * s)]]})
	var side := [[Vector2(6.4, 7.2), Vector2(9.8, 9.4), Vector2(24, 26)], [Vector2(3.6, 7.0), Vector2(-0.4, 9.0), Vector2(-4, 34)], [Vector2(6.8, 6.4), Vector2(14.4, 7.2), Vector2(34, 16)], [Vector2(4.8, 7.4), Vector2(4.6, 9.6), Vector2(8, 34)]]
	for n in 4:
		for s: float in [-1.0, 1.0]:
			if n == 3 and s > 0.0:      # this one takes the roof gun
				continue
			var q: Array = side[n]
			o.append({"i": n if s < 0.0 else 12 + n, "side": true, "ga": GO + 0.30 + 0.80 * n + (0.0 if s < 0.0 else 0.30), "v": 2.2, "vs": 1.55, "hu": 1.0, "pts": [Vector2(q[0].x, q[0].y * s), Vector2(q[1].x, q[1].y * s)], "k": 1.0, "look": [[0.0, Vector2(q[2].x, q[2].y * s)], [9.4 + 0.3 * n, Vector2(q[2].x + 6.0, q[2].y * s)], [11.6, Vector2(q[2].x - 2.0, q[2].y * s)]]})
	return o
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func squad(t: float) -> Array:
	V.dull = true
	setup()
	if t < 2.7:
		return []
	var o: Array = []
	for c: Dictionary in acts:
		if t >= float(c.ga) - 0.38:
			var p := W.rob(c, t)
			p["root"] = shift(t) * (p.root as Transform3D)
			o.append(p)
	return o
static func props(S: Array, T: Dictionary, t: float) -> void:
	V.dull = true
	var F: Array = V.rig(S, tab(), t, ground(t), springs(t), car(t) if t > 2.65 and t < 17.1 else {}, 0.0, 0.0)
	if t > 2.65 and t < 17.1:
		for c: Dictionary in acts:
			if t < float(c.ga) - 0.38:
				W.dock(S, int(c.i), F[0])
		V.stuff(S, F[0])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.exhaust(S, tab(), ground, t, 0.35)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	W.report(acts, 4.0, LEN, 0.02, [int(q[0]), int(q[1])])
