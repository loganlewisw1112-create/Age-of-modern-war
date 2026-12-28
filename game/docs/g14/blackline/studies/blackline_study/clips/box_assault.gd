extends RefCounted
## Fast assault: the truck brakes hard, the ramp and both side doors drop together, 23 Blacklines pour out of three openings and set up all round while the roof gun comes up and covers them.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const X = preload("../../atlas_blackline_trailer/trailer.gd")
const N = preload("../../atlas_blackline_trailer/ring_gun.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 13.0
const STOP := 2.10
const GO := 2.70      # first robots step off

static func info() -> Dictionary:
	return {"title": "Atlas box trailer: fast assault", "len": LEN, "loop": false, "cw": 384, "ch": 206, "px": 0.5, "py": 0.57, "K": 5, "views": [315, 160]}
static func speed(t: float) -> float:
	return V.path([[0.0, 9.5], [0.35, 9.0], [1.75, 1.2], [STOP, 0.0], [LEN + 1.0, 0.0]], t)
static func curve(_t: float) -> float:
	return 0.0
static func tab() -> Array:
	return V.drive("assault", LEN, speed, curve, STOP + 0.5)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t).lerp(Vector2(-1.2, 0.0), V.ss(1.0, 3.6, t))
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	if t > 3.02 and t < 3.09:      # ramp and doors hit the ground
		o[3] += 0.10
	for q: float in shots():
		if t >= q and t < q + 0.03:
			o[4] += 0.02
	return o
static func springs(t: float) -> Array:
	return V.body("assault", tab(), t, more)
static func fall(t: float, a: float, b: float) -> float:      # drops, bounces a hair
	return clampf(R.curve([[a, 0.0], [b, 1.0, "i"], [b + 0.08, 0.985, "o"], [b + 0.16, 1.0, "i"]], t), 0.0, 1.0)
const FOE := [Vector3(30.0, -20.0, 1.0), Vector3(-6.0, -34.0, 1.0)]
static func shots() -> Array:
	return V.NM.bursts([[5.3, 7], [6.5, 6], [8.6, 8], [9.9, 7], [11.4, 7]])
static func aim(t: float) -> Vector2:
	var q := V.gun_lay(FOE[0]).lerp(V.gun_lay(FOE[1]), V.ss(7.2, 8.4, t))
	return Vector2(q.x, q.y + V.gun_kick(shots(), t))
static func car(t: float) -> Dictionary:
	setup()
	var a := {"ramp": fall(t, 2.20, 3.02), "door": fall(t, 2.30, 3.02), "gun": snappedf(V.ss(2.5, 4.9, t) if t < 4.9 else 1.0, 0.01), "light": "white" if t < 2.2 else "off", "clamp": W.clamps(acts, t)}
	var q := aim(t)
	a["gyaw"] = q.x
	a["gel"] = q.y
	return a

static var acts: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in plan():
		acts.append(W.leave(q))
	for n in 2:
		for c: Dictionary in acts:
			W.lay(c)
	for c: Dictionary in acts:      # some of them open fire once they are set
		if int(c.i) in [11, 21, 8, 1, 14, 6]:
			var t0 := float(c.gb) + 0.75 + 0.13 * (int(c.i) % 5)
			while t0 < LEN - 0.4:
				for k in 3:
					(c.shots as Array).append(t0 + 0.10 * k)
				t0 += 1.35 + 0.21 * (int(c.i) % 4)
			c["tr"] = [0, 3, 6, 9, 12, 15]
static func plan() -> Array:
	var o: Array = []
	var ramp := [[Vector2(-15.0, 1.6), Vector2(-18.4, 2.4), Vector2(-40, 5)], [Vector2(-14.6, 2.6), Vector2(-16.6, 5.6), Vector2(-36, 16)], [Vector2(-14.0, 3.0), Vector2(-13.8, 7.8), Vector2(-26, 30)], [Vector2(-15.0, 1.2), Vector2(-20.2, 5.2), Vector2(-40, 14)],
		[Vector2(-13.8, 3.0), Vector2(-10.6, 8.6), Vector2(-14, 34)], [Vector2(-14.6, 1.9), Vector2(-16.0, 2.6), Vector2(-40, 8)], [Vector2(-13.6, 3.2), Vector2(-7.0, 7.4), Vector2(-4, 34)], [Vector2(-13.6, 2.8), Vector2(-9.6, 5.2), Vector2(-10, 34)]]
	for n in 8:
		for s: float in [-1.0, 1.0]:
			var q: Array = ramp[n]
			o.append({"i": 11 - n if s < 0.0 else 23 - n, "ga": GO + 0.46 * n + (0.0 if s < 0.0 else 0.16), "v": 3.2, "pts": [Vector2(q[0].x, q[0].y * s), Vector2(q[1].x + (0.0 if s < 0.0 else 0.5), q[1].y * s)], "k": float((n + (0 if s < 0.0 else 1)) % 2), "look": [[0.0, Vector2(q[2].x, q[2].y * s)], [9.0 + 0.2 * n, Vector2(q[2].x + 7.0, q[2].y * s * 1.1)], [11.2 + 0.1 * n, Vector2(q[2].x - 3.0, q[2].y * s)]]})
	var side := [[Vector2(6.4, 7.2), Vector2(9.8, 9.4), Vector2(24, 26)], [Vector2(3.6, 7.0), Vector2(-0.4, 9.0), Vector2(-4, 34)], [Vector2(6.8, 6.4), Vector2(14.4, 7.2), Vector2(34, 16)], [Vector2(4.8, 7.4), Vector2(4.6, 9.6), Vector2(8, 34)]]
	for n in 4:
		for s: float in [-1.0, 1.0]:
			if n == 3 and s > 0.0:      # this one takes the roof gun
				continue
			var q: Array = side[n]
			o.append({"i": n if s < 0.0 else 12 + n, "side": true, "ga": GO + 0.10 + 0.54 * n + (0.0 if s < 0.0 else 0.18), "v": 3.3, "pts": [Vector2(q[0].x, q[0].y * s), Vector2(q[1].x, q[1].y * s)], "k": float(n % 2), "look": [[0.0, Vector2(q[2].x, q[2].y * s)], [9.4 + 0.3 * n, Vector2(q[2].x + 6.0, q[2].y * s)], [11.6, Vector2(q[2].x - 2.0, q[2].y * s)]]})
	return o
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func squad(t: float) -> Array:
	setup()
	if t < 2.2:
		return []
	var o: Array = []
	for c: Dictionary in acts:
		if t >= float(c.ga) - 0.38:
			var p := W.rob(c, t)
			p["root"] = shift(t) * (p.root as Transform3D)
			o.append(p)
	return o
static func props(S: Array, T: Dictionary, t: float) -> void:
	var F: Array = V.rig(S, tab(), t, ground(t), springs(t), car(t) if t > 2.18 else {})
	if t > 2.2:
		for c: Dictionary in acts:
			if t < float(c.ga) - 0.38:
				W.dock(S, int(c.i), F[0])
		if t > 4.2:
			V.gunner(S, car(t), F[0])
		V.stuff(S, F[0])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.55)
	V.exhaust(S, tab(), ground, t)
	setup()
	V.gunfire(S, T, t, shots(), aim, func(q: float) -> Transform3D: return V.hulls(tab(), q, ground(q), springs(q))[0], func(q: float, i: int) -> Vector3: return shift(q) * ((FOE[0] if q < 7.8 else FOE[1]) + Vector3(2.0 * (FX.hs(i, 2.0) - 0.5), 1.2 * (FX.hs(i, 3.0) - 0.5), -1.0 + 1.1 * FX.hs(i, 6.0))), ground)
	Q.fx(S, T, t, acts.filter(func(c): return not (c.shots as Array).is_empty()), ground)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	W.report(acts, 2.2, LEN, 0.02, [int(q[0]), int(q[1])])
