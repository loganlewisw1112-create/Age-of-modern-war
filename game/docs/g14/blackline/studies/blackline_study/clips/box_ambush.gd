extends RefCounted
## Ambush: a lone trailer on the verge. A patrol walks past; one man slaps the side and moves on. Behind their backs the door and the ramp come down without a sound, the Blacklines slip out, set up and open fire all at once.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const W = preload("../../atlas_blackline_trailer/boxwalk.gd")
const RK = preload("../raid_kit.gd")
const VI = preload("../victims.gd")
const X = V.X
const Q = W.Q
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 17.0
const DROP := 5.3
const GO := 6.75
const FIRE := 12.0
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: ambush from a parked trailer", "len": LEN, "loop": false, "cw": 392, "ch": 172, "px": 0.5, "py": 0.55, "K": 5, "views": [315, 340]}
static func ground(t: float) -> Vector2:
	return Vector2(-1.0, 3.0).lerp(Vector2(4.4, 3.6), V.ss(4.0, 11.0, t))
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func hull(t: float) -> Transform3D:
	return shift(t)
static var acts: Array = []
static var men: Array = []
## [robot, man it hits, first round]; two of them take a second man
const HITS := [[12, 0, FIRE], [13, 1, FIRE + 0.06], [23, 2, FIRE + 0.10], [22, 3, FIRE + 0.17], [12, 4, FIRE + 1.02], [13, 5, FIRE + 1.10]]
const V0 := 1.42
static func setup() -> void:
	if not acts.is_empty():
		return
	var L := [Vector2(20.4, 9.6), Vector2(18.4, 8.0), Vector2(16.6, 10.0), Vector2(14.4, 8.3), Vector2(13.0, 10.3), Vector2(11.0, 8.8)]      # where they are when it starts
	for i in 6:
		var e: Vector2 = L[i]
		var on := e + Vector2(3.0, 0.0)
		var q := {"i": i, "h": 0.0, "end": float(HITS[i][2]) + 0.14, "vel": [Vector3(2.0, 0.5, 0.3), Vector3(1.8, 0.8, 0.3), Vector3(1.9, 0.3, 0.3), Vector3(1.9, 0.2, 0.3), Vector3(1.4, 0.9, 0.3), Vector3(1.3, 0.8, 0.3)][i]}
		if i == 3:      # this one goes to the trailer, slaps it, walks on
			q["at"] = Vector2(-2.6, 6.4)
			q["do"] = [["walk", [Vector2(-0.8, 4.9), Vector2(0.4, 2.50)], {"v": 1.9}], ["till", 3.15], ["face", 0.7], ["run", [Vector2(3.4, 5.2), Vector2(7.6, 8.0)], {"v": 2.7}], ["walk", [on], {"v": 1.35}]]
			q["mod"] = slap
		else:
			var v := V0 + 0.02 * i
			q["at"] = e - Vector2(v * FIRE, 0.4 * sin(i * 2.0))
			q["do"] = [["walk", [e - Vector2(6.0, 0.25 * sin(i * 3.0)), e if i > 3 else on], {"v": v}]]
		if i > 3:      # the last two spin round
			(q.do as Array).append_array([["till", FIRE + 0.10], ["fire", 4, [Vector3(6.0, 4.6, 1.2), Vector3(3.0, 5.2, 1.4)][i - 4]], ["wait", 1.0]])
		men.append(RK.man(q))
	for q: Dictionary in plan():
		acts.append(W.leave(q))
	for n in 3:
		for c: Dictionary in acts:
			W.lay(c)
	for h: Array in HITS:
		for c: Dictionary in acts:
			if int(c.i) == int(h[0]):
				for k in 4:
					(c.shots as Array).append(float(h[2]) + 0.09 * k)
				c["tr"] = [0, 2, 4, 6]
static func spot(i: int) -> Vector2:      # where man i stands when he is hit
	return _xy(((RK.alive(men[i], float(men[i].end)) as Dictionary).root as Transform3D).origin)
static func _xy(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)
static func slap(p: Dictionary, t: float) -> Dictionary:      # left hand off the carbine, two flat slaps on the wall
	if t < 2.05 or t > 3.55:
		return p
	var g := (p.rp as Vector3) + (p.rd as Vector3).normalized() * 0.33
	var w := V.ss(2.05, 2.45, t) * (1.0 - V.ss(3.15, 3.55, t))
	var back := 0.0
	for q: float in [2.45, 2.80]:
		back = maxf(back, exp(-pow((t - q + 0.12) / 0.07, 2.0)))
	p["lh"] = {"p": g.lerp(Vector3(0.53 - 0.15 * back, -0.14, 1.50), w), "x": Vector3(0.45, 0.35, 0.3).lerp(Vector3(0.08 - 0.3 * back, 0, 1), w), "z": Vector3(-0.5, -0.7, 0.4).lerp(Vector3(-1, 0, 0.1), w), "curl": 0.6 - 0.55 * w}
	p["cpitch"] = float(p.get("cpitch", 0.0)) - 0.06 * w
	return p
static func plan() -> Array:
	var o: Array = []
	var far := [Vector2(34, 14), Vector2(36, 8), Vector2(30, 20), Vector2(34, 11), Vector2(33, 18), Vector2(28, 24), Vector2(-6, 34)]
	var side := [[Vector2(6.3, 4.8), 1.0], [Vector2(2.9, 5.4), 0.0], [Vector2(8.6, 3.9), 1.0]]
	for n in 3:
		var l := [[0.0, spot(n)], [FIRE + 0.62, spot(4 + n)], [FIRE + 2.2, far[n]]] if n < 2 else [[0.0, far[2]]]
		o.append({"i": 12 + n, "side": true, "ga": GO + 0.62 * n, "v": 3.0, "vs": 2.1, "hu": 1.0, "pts": [side[n][0]], "k": side[n][1], "look": l})
	var ramp := [Vector2(-8.4, 4.3), Vector2(-10.6, 6.1), Vector2(-12.7, 7.5), Vector2(-15.6, 6.4)]
	for n in 4:
		o.append({"i": 23 - n, "ga": GO + 0.05 + 0.55 * n, "v": 3.0, "hu": 1.0, "pts": [Vector2(-14.2, 2.9), ramp[n]], "k": float((n + 1) % 2), "look": [[0.0, spot(2 + n)], [FIRE + 1.6 + 0.2 * n, far[3 + n]]] if n < 2 else [[0.0, far[3 + n]]]})
	for n in 4:      # the left wall follows and covers the other side
		o.append({"i": 11 - n, "ga": GO + 2.40 + 0.50 * n, "v": 2.8, "hu": 1.0, "pts": [Vector2(-14.8, -1.6), [Vector2(-17.6, -2.4), Vector2(-15.8, -5.0), Vector2(-18.6, 1.4), Vector2(-13.2, -6.6)][n]], "k": float(n % 2), "look": [[0.0, [Vector2(-40, -5), Vector2(-26, -26), Vector2(-40, 8), Vector2(-10, -30)][n]]]})
	return o
static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	for c: Dictionary in acts:
		if t >= float(c.ga) - 0.38:
			var p := W.rob(c, t)
			p["root"] = shift(t) * (p.root as Transform3D)
			o.append(p)
	return o
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	V.road(S, V.bend(0.0, 9.6, 90.0, 10.0, 0.0), g, 0.0, 3.9, 46.0)
	var a := {"legs": 1.0, "light": "off"}
	if t > DROP - 0.02:
		a["ramp"] = V.ss(DROP, DROP + 1.75, t)
		a["door"] = [0.0, V.ss(DROP + 0.45, DROP + 1.75, t)]
		a["clamp"] = W.clamps(acts, t)
	V.trailer_wheels(S, shift(t))
	V.box(S, hull(t), a)
	if t > DROP:
		var out := {}
		for c: Dictionary in acts:
			out[int(c.i)] = float(c.ga) - 0.38
		for i in 24:
			if t < float(out.get(i, 1e9)):
				W.dock(S, i, hull(t))
		V.stuff(S, hull(t))
	var n := S.size()
	for f: Dictionary in men:
		VI.build(S, T, RK.fpose(f, t))
	R._move(S, n, S.size(), shift(t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	Q.fx(S, T, t, acts.filter(func(c): return not (c.shots as Array).is_empty()), ground)
	var n := S.size()
	for f: Dictionary in men:
		RK.man_shots(S, T, f, t)
	R._move(S, n, S.size(), shift(t))
	for k in 7:      # ramp and door slam into the dust
		R.dust(S, Vector3(-12.9 - g.x, -1.5 + 0.5 * k - g.y, 0.05), t - DROP - 1.75, 0.20, Vector3(-0.2, 0, 0.05), 0.9)
		if k < 3:
			R.dust(S, Vector3(4.5 + 0.5 * k - g.x, 3.4 - g.y, 0.05), t - DROP - 1.55, 0.18, Vector3(0, 0.2, 0.05), 0.8)
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	if q[0] == "0":
		for c: Dictionary in acts:
			print("NOTE robot %d out %.2f set %.2f shots %s" % [c.i, c.ga, c.gb, str(c.shots)])
		for f: Dictionary in men:
			print("NOTE man fires %s end %.2f" % [str((f.b as Array).map(func(b): return snappedf(b[0], 0.01))), f.end])
	W.report(acts, 6.0, LEN, 0.02, [int(q[0]), int(q[1])])
