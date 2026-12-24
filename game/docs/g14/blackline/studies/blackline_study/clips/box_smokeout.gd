extends RefCounted
## Smoke first: the truck stops under fire, all sixteen roof tubes go off, and only when it stands in its own cloud do the ramp and the doors drop. The Blacklines come running out through the smoke and set up in front of it, the roof gun fires over their heads.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const MV = preload("../mastmove.gd")
const A = preload("box_assault.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 15.0
const STOP := 1.90
const POP := 1.75
const FLY := 1.05
const LATE := 1.70      # later than the plain assault
const E1 := Vector3(9.0, -30.0, 1.2)
const E2 := Vector3(24.0, -25.0, 1.2)
const WIND := Vector3(0.42, 0.10, 0)
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: smoke covers the unloading", "len": LEN, "loop": false, "cw": 404, "ch": 220, "px": 0.5, "py": 0.58, "K": 5, "views": [315, 160]}
static func speed(t: float) -> float:
	return V.path([[0.0, 9.0], [0.35, 8.6], [1.55, 1.2], [STOP, 0.0], [LEN + 1.0, 0.0]], t)
static func tab() -> Array:
	return V.drive("smokeout", LEN, speed, func(_t): return 0.0, STOP + 0.5)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t).lerp(Vector2(-2.5, 0.0), V.ss(1.0, 3.4, t))
static func when(b: int, i: int) -> float:
	return POP + 0.075 * i + 0.045 * b
static func shots() -> Array:
	return V.NM.bursts([[8.3, 7], [9.6, 6], [11.1, 8], [12.5, 7], [13.8, 7]])
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	for b in 4:
		for i in 4:
			var d := t - when(b, i)
			if d >= 0.0 and d < 0.04:
				o[3] -= 0.05
				o[4] += 0.03 * (-1.0 if b % 2 == 0 else 1.0)
	if t > 3.02 + LATE and t < 3.09 + LATE:
		o[3] += 0.10
	for q: float in shots():
		if t >= q and t < q + 0.03:
			o[4] += 0.02
	return o
static func springs(t: float) -> Array:
	return V.body("smokeout", tab(), t, more)
static func aim(t: float) -> Vector2:
	var q := V.gun_lay(E2).lerp(V.gun_lay(E1), V.ss(10.2, 11.0, t)).lerp(V.gun_lay(E2), V.ss(11.9, 12.4, t))
	return Vector2(q.x, q.y + V.gun_kick(shots(), t))
static func car(t: float) -> Dictionary:
	setup()
	var u := t - LATE
	var a := {"ramp": A.fall(u, 2.20, 3.02), "door": A.fall(u, 2.30, 3.02), "gun": snappedf(V.ss(5.6, 8.0, t) if t < 8.0 else 1.0, 0.01), "light": "white" if t < STOP else "off", "clamp": W.clamps(acts, t), "smoke": V.ss(POP - 0.45, POP - 0.10, t) * (1.0 - V.ss(4.4, 5.0, t))}
	var q := aim(t)
	a["gyaw"] = q.x
	a["gel"] = q.y
	return a
static var acts: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in A.plan():
		q["ga"] = float(q.ga) + LATE
		for l: Array in q.look:
			if float(l[0]) > 0.0:
				l[0] = float(l[0]) + LATE
		acts.append(W.leave(q))
	for n in 2:
		for c: Dictionary in acts:
			W.lay(c)
	for c: Dictionary in acts:
		if int(c.i) in [11, 8, 1, 6, 0, 10]:
			var t0 := float(c.gb) + 0.75 + 0.13 * (int(c.i) % 5)
			while t0 < LEN - 0.4:
				for k in 3:
					(c.shots as Array).append(t0 + 0.10 * k)
				t0 += 1.35 + 0.21 * (int(c.i) % 4)
			c["tr"] = [0, 3, 6, 9, 12, 15]
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func hull(t: float) -> Transform3D:
	return V.hulls(tab(), t, Vector2.ZERO, springs(t))[0]
static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	if t < 2.2 + LATE:
		return o
	for c: Dictionary in acts:
		if t >= float(c.ga) - 0.38:
			var p := W.rob(c, t)
			p["root"] = shift(t) * (p.root as Transform3D)
			o.append(p)
	return o
static func props(S: Array, _T: Dictionary, t: float) -> void:
	var c0 := car(t)
	if t < 2.18 + LATE:
		c0 = {"smoke": c0.smoke, "light": c0.light}
	var F: Array = V.rig(S, tab(), t, ground(t), springs(t), c0)
	if t > 2.2 + LATE:
		for c: Dictionary in acts:
			if t < float(c.ga) - 0.38:
				W.dock(S, int(c.i), F[0])
		if t > 7.3:
			V.gunner(S, car(t), F[0])
		V.stuff(S, F[0])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var G := Vector3(-g.x, -g.y, 0)
	V.dust(S, tab(), ground, t, 0.55)
	V.exhaust(S, tab(), ground, t)
	for b in 4:
		for i in 4:
			var t0 := when(b, i)
			if t < t0:
				continue
			var H := hull(t0)
			var q := V.tube(b, i)
			var v: Vector3 = H.basis * (q[1] as Vector3) * [5.6, 3.0, 4.2, 6.6][i] + Vector3(V.van(tab(), t0 + 0.01).x - V.van(tab(), t0 - 0.01).x, 0, 0) / 0.02
			MV.grenade(S, T, H * (q[0] as Vector3), v, t - t0, G + WIND * maxf(0.0, t - t0 - FLY), FLY, [3.2, 3.0, 3.1, 3.4][i], b * 4.3 + i * 1.7)
	for j in 5:      # the cloud closes over the roof
		var c := Vector3([-6.6, -3.2, 0.2, 3.6, 6.8][j], [0.7, -0.6, 0.5, -0.7, 0.4][j], 2.7)
		V.NM.cloud(S, c + G + WIND * maxf(0.0, t - POP - FLY), t - POP - FLY - 0.10 - 0.05 * j, 1.65, 2.3 + j * 1.9)
	V.under_fire(S, T, t, [[0.20, 5, E1, [-7.0, 6.0], -1.0], [0.75, 4, E2, [-2.0, 7.0], -1.0], [1.35, 5, E1, [-7.5, 5.0], -1.0], [2.00, 5, E2, [-6.0, 6.0], -1.0], [2.75, 5, E1, null, -1.0, Vector3(3, 5, 5)],
		[3.7, 5, E2, null, -1.0, Vector3(-14, 6, 4)], [4.8, 5, E1, null, -1.0, Vector3(-3, 6, 5.5)], [6.1, 4, E2, null, -1.0, Vector3(-16, 5, 3)], [7.6, 4, E1, null, -1.0, Vector3(2, 5, 5.5)], [9.4, 4, E2, null, -1.0, Vector3(-12, 6, 5)]], hull, ground)
	V.gunfire(S, T, t, shots(), aim, func(q: float) -> Transform3D: return V.hulls(tab(), q, ground(q), springs(q))[0], func(q: float, i: int) -> Vector3: return shift(q) * ((E1 if q > 10.6 and q < 12.0 else E2) + Vector3(2.0 * (FX.hs(i, 2.0) - 0.5), 1.2 * (FX.hs(i, 3.0) - 0.5), -1.0 + 1.1 * FX.hs(i, 6.0))), ground)
	Q.fx(S, T, t, acts.filter(func(c): return not (c.shots as Array).is_empty()), ground)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	W.report(acts, 4.0, LEN, 0.02, [int(q[0]), int(q[1])])
