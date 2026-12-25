extends RefCounted
## Picked up under fire: the robots run back up the ramp, the roof gun fires over their heads, four of them hold the foot of the ramp and go in last; the ramp folds while the truck is already pulling away.
const V := preload("../../atlas_blackline_trailer/boxmove.gd")
const W := preload("../../atlas_blackline_trailer/boxwalk.gd")
const X := V.X
const R := W.R
const M = R.M
const LEN := 14.6
const GO := 9.15                  # everybody is off the ramp and inside: wheels turn
const FOE := [Vector3(-38.0, 9.0, 0.6), Vector3(-34.0, -8.0, 0.6), Vector3(-30.0, 21.0, 0.6)]
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: fast pickup under fire", "len": LEN, "loop": false, "cw": 326, "ch": 134, "px": 0.5, "py": 0.68, "K": 8, "views": [315, 160]}
static func ground(t: float) -> Vector2:
	return Vector2(-5.4 + 0.86 * van(t).x, 0.0)
static func speed(t: float) -> float:
	return 5.8 * R.curve([[GO, 0.0], [GO + 1.2, 0.20, "i"], [GO + 4.6, 1.0]], t) if t > GO else 0.0
static func tab() -> Array:
	return V.drive("pickup", LEN, speed, func(_q): return 0.0)
static func van(t: float) -> Vector3:
	return V.van(tab(), t)
static func gshots() -> Array:
	return V.NM.bursts([[0.35, 7], [1.35, 9], [2.75, 7], [3.80, 10], [5.35, 8], [6.35, 9], [7.55, 7], [8.90, 9], [10.2, 8], [11.4, 9], [12.6, 8]])
static func aim(t: float) -> Vector2:
	var a := V.gun_lay(FOE[0])
	var b := V.gun_lay(FOE[2])
	var c := V.gun_lay(FOE[1])
	c.x = a.x + wrapf(c.x - a.x, -PI, PI)
	var q := a.lerp(b, R.ss(2.15, 2.65, t)).lerp(c, R.ss(4.65, 5.25, t)).lerp(a, R.ss(7.05, 7.45, t))
	return Vector2(q.x + 0.010 * sin(t * 2.3), q.y + V.gun_kick(gshots(), t))
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	for s: float in gshots():
		if t >= s and t < s + 0.03:
			o[4] -= 0.02
	return o
static func springs(t: float) -> Array:
	return V.body("pickup", tab(), t, more)
static func hull(t: float) -> Transform3D:
	return V.hulls(tab(), t, Vector2.ZERO, springs(t))[0]
static func hull_pic(t: float) -> Transform3D:
	return V.hulls(tab(), t, ground(t), springs(t))[0]
static var acts: Array = []
const IN := [0, 1, 2, 3, 4, 12, 13, 14, 16]      # already in their docks; 15 is the gunner's
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Array in [[5, 0.0], [17, 0.35], [6, 0.6], [18, 0.95], [7, 1.2], [19, 1.5], [8, 1.8], [20, 2.15], [9, 2.45], [21, 2.75]]:      # runners: dock, how long after the first
		var s := -1.0 if int(q[0]) < 12 else 1.0
		var L: float = 1.5 + float(q[1]) * 3.35      # way to run before the ramp
		var side := 0.30 + 0.16 * V.FX.hs(int(q[0]), 1.0)
		acts.append(W.board({"i": q[0], "a": -0.5, "v": 3.35, "pts": [Vector2(-13.6 - L * cos(side), s * (0.9 + L * sin(side))), Vector2(-14.0, s * 0.95)]}))
	for q: Array in [[22, 3.75, Vector2(-14.9, 2.55), FOE[2], 1.0, [[0.5, 4], [1.6, 3], [2.5, 5]]], [10, 3.55, Vector2(-14.7, -2.45), FOE[1], 1.0, [[0.2, 3], [1.2, 5], [2.3, 4]]],
			[23, 4.55, Vector2(-17.0, 4.30), FOE[0], 0.0, [[0.7, 5], [1.9, 3], [2.9, 4], [3.7, 3]]], [11, 4.40, Vector2(-16.8, -4.10), FOE[1], 0.0, [[0.3, 4], [1.5, 4], [2.6, 3], [3.5, 5]]]]:
		var s := -1.0 if int(q[0]) < 12 else 1.0
		var c := W.board({"i": q[0], "a": q[1], "v": 3.35, "hold": 1.0, "k": q[4], "at": q[3], "pts": [q[2], Vector2(-14.0, s * 1.0)]})
		c["shots"] = V.NM.bursts(q[5])
		acts.append(c)
static func pose(c: Dictionary, t: float) -> Dictionary:
	return W.home(c, t)
static func shut(t: float) -> float:
	return 1.0 - V.ss(GO - 0.60, GO + 1.80, t)
static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	var g := ground(t)
	if shut(t) > 0.02:
		for c: Dictionary in acts:
			if t < float(c.shut) + 1.0:
				var p := pose(c, t)
				if t > GO:
					p["root"] = hull(t) * (p.root as Transform3D)
				p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
				o.append(p)
	return o
static func props(S: Array, _T: Dictionary, t: float) -> void:
	setup()
	var q := aim(t)
	var cl: Array = []
	cl.resize(24)
	cl.fill(1.0)
	for c: Dictionary in acts:
		cl[int(c.i)] = snappedf(R.ss(float(c.shut), float(c.shut) + 0.22, t), 0.1)
	var a := {"gun": 1.0, "gyaw": q.x, "gel": q.y, "ramp": snappedf(shut(t), 0.01), "light": "off", "clamp": cl if shut(t) > 0.0 else 1.0}
	var F: Array = V.rig(S, tab(), t, ground(t), springs(t), a)
	V.gunner(S, a, F[0])
	if shut(t) > 0.02:
		for i: int in IN:
			W.dock(S, i, F[0])
		for c: Dictionary in acts:
			if t >= float(c.shut) + 1.0:
				W.dock(S, c.i, F[0])
		V.stuff(S, F[0], 0.0, 0, [])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var P := Vector3(-g.x, -g.y, 0)
	V.exhaust(S, tab(), ground, t)
	V.dust(S, tab(), ground, t, 0.45)
	V.gunfire(S, T, t, gshots(), aim, hull_pic, func(u: float, i: int) -> Vector3:
		var f: Vector3 = FOE[0] if u < 2.4 or u > 7.2 else (FOE[2] if u < 5.0 else FOE[1])
		return f + Vector3(3.0 * (V.FX.hs(i, 2.0) - 0.5) - ground(u).x, 2.4 * (V.FX.hs(i, 3.0) - 0.5), -0.45), ground)
	var l: Array = []
	for c: Dictionary in acts:
		if not (c.shots as Array).is_empty():
			l.append([func(u: float) -> Dictionary: return pose(c, u), c.shots, 26.0])
	W.rifles(S, T, t, l, ground)
	V.under_fire(S, T, t, [[0.15, 4, FOE[2], [-7.5, 2.0], 1.0], [0.9, 4, FOE[0], null, 1.0, Vector3(-18, 6.5, 0.0)], [1.7, 5, FOE[2], [-8.0, 0.0], 1.0], [2.3, 4, FOE[0], null, 1.0, Vector3(-16.5, -6.0, 0.0)], [3.1, 4, FOE[2], [-6.0, 4.0], 1.0], [3.95, 4, FOE[0], null, 1.0, Vector3(-19.5, 2.0, 0.0)],
		[4.9, 5, FOE[2], [-8.0, -1.0], 1.0], [5.9, 4, FOE[2], null, 1.0, Vector3(-15.5, 5.0, 0.0)], [6.8, 5, FOE[2], [-7.0, 3.0], 1.0], [8.2, 4, FOE[2], [-8.0, 2.0], 1.0], [9.3, 5, FOE[0], null, 1.0, Vector3(-12.0, 4.5, 0.0)], [10.6, 4, FOE[2], [-8.0, 2.0], 1.0], [11.9, 4, FOE[0], null, 1.0, Vector3(-7.0, 4.0, 0.0)]], hull, ground)
	for c: Dictionary in acts:      # small dust under the running feet
		for k: String in ["l", "r"]:
			for f: Dictionary in c.pl[k]:
				var s: Vector3 = f.s
				if s.x < W.XT - 0.2 and float(f.get("d", -9.0)) > 0.0 and t > float(f.d) and t < float(f.d) + 0.8:
					R.dust(S, Vector3(s.x, s.y, 0.01) + P, t - float(f.d), 0.13, Vector3(0, 0, 0.05), 0.5)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	if q[0] == "0":
		print("NOTE last docked %.2f" % acts.map(func(c): return float(c.shut)).max())
	W.report(acts, 0.0, 10.4, 0.02, [int(q[0]), int(q[1])])
