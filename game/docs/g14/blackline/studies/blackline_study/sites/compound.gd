extends RefCounted
## Raid compound: walled yard 44 x 30 m, one-storey house 20 x 12 m with six rooms and a passage, shed, gate toward the viewer.
const P = preload("../place_kit.gd")
const M = P.M
const B = P.B
const R = P.R
const V = preload("../victims.gd")
const Z := Vector3(0, 0, 1)
const H := 3.1
const HX0 := -14.0
const HX1 := 6.0
const HY0 := -10.0
const HY1 := 2.0

static func d(u: float, w := 1.0, ang := 0.0, side := 1.0, gone := false, dp: Array = P.WD) -> Dictionary: return {"u": u, "w": w, "z0": 0.0, "z1": 2.1, "k": "door", "ang": ang, "side": side, "gone": gone, "dp": dp}
static func w(u: float, wd := 1.1, lit := 0.0, bars := true) -> Dictionary: return {"u": u, "w": wd, "z0": 1.0, "z1": 2.2, "k": "win", "lit": lit, "bars": bars}

static func build(S: Array, T: Dictionary, st: String) -> void:
	yard(S, T, st)
	house(S, T, 1.0 if st == "open" else 0.0)
	people(S, T, st)

## op 0 whole .. 1 open: roof off, every wall but the two far ones cut low
static func house(S: Array, T: Dictionary, op: float) -> void:
	var c := lerpf(H, 1.05, op)
	var lit := 1.0
	P.slab(S, T, HX0, HX1, HY0, HY1, 0.05, 0.12, P.CON, 0.0)
	var o := {"rb": P.ROOM, "old": 0.8}
	P.wall(S, T, Vector2(HX0, HY0), Vector2(HX1, HY0), H, 0.32, P.MUD, [w(2.4, 1.1, lit), w(9.0, 1.1), w(15.6, 1.1, lit)], o)
	P.wall(S, T, Vector2(HX1, HY0), Vector2(HX1, HY1), H, 0.32, P.MUD, [w(2.2, 1.1, lit), w(9.2, 1.1, lit)], o.merged({"cut": c}))
	P.wall(S, T, Vector2(HX1, HY1), Vector2(HX0, HY1), H, 0.32, P.MUD, [w(1.6, 1.2, lit), w(4.2, 1.2, lit), d(9.0, 1.3, 1.9 if op > 0.5 else 0.0, 1.0, false, P.MT), w(11.6, 1.1), w(15.8, 1.3, lit)], o.merged({"cut": c}))
	P.wall(S, T, Vector2(HX0, HY1), Vector2(HX0, HY0), H, 0.32, P.MUD, [w(1.8, 1.1), w(8.6, 1.1)], o)
	if op > 0.0:
		var i := {"rb": P.ROOM, "cut": c, "old": 0.35}
		for y: float in [-4.4, -2.8]:
			var g: Array = [d(2.4, 1.0, 1.3, -1.0), d(9.2, 1.0, 1.7, -1.0), d(16.2, 1.0, 0.4, -1.0)] if y < -4.0 else [d(3.4, 1.0, 1.5), d(8.6, 1.4, 0, 1, true), d(16.0, 1.0, 1.2)]
			P.wall(S, T, Vector2(HX0, y), Vector2(HX1, y), H, 0.16, P.ROOM2, g, i.merged({"rb": P.ROOM2}, true))
		for x: float in [-8.0, -1.0]:
			P.wall(S, T, Vector2(x, HY0 + 0.16), Vector2(x, -4.48), H, 0.16, P.ROOM, [], i)
			P.wall(S, T, Vector2(x, -2.72), Vector2(x, HY1 - 0.16), H, 0.16, P.ROOM, [], i)
		rooms(S, T)
	else:
		roof(S, T)

static func rooms(S: Array, T: Dictionary) -> void:
	var f := func(x: float, y: float, a := 0.0) -> Dictionary: return P.fr(T, Vector3(x, y, 0.05), a)
	for q: Array in [[-13.84, -8.08, -9.84, -4.48, P.ROOM2, 0.0], [-7.92, -1.08, -9.84, -4.48, P.CON2, 0.6], [-0.92, 5.84, -9.84, -4.48, P.CON, 0.0], [-13.84, 5.84, -4.32, -2.88, P.CON, 0.7], [-13.84, -8.08, -2.72, 1.84, P.WHT, 0.5], [-7.92, -1.08, -2.72, 1.84, P.CON, 0.7], [-0.92, 5.84, -2.72, 1.84, P.CON, 0.0]]:
		P.slab(S, T, q[0], q[1], q[2], q[3], 0.06, 0.02, q[4], q[5], 1.0)
	# the man's own room: rug, desk, sofa, bed, shelf
	P.rug(S, T, Vector3(-11.0, -6.9, 0.06), 1.7, 1.2)
	P.table(S, f.call(-11.0, -7.6, PI * 0.5), 1.9, 0.9)
	P.chair(S, f.call(-11.0, -8.4, PI * 0.5))
	P.sofa(S, f.call(-13.2, -6.3), 1.9)
	P.shelf(S, f.call(-12.6, -9.6, PI * 0.5), 1.8, 1.9, 2.0)
	P.bunk(S, f.call(-9.4, -9.2, PI), false, P.CLO)
	P.crate(S, f.call(-8.6, -5.2), Vector3(0.35, 0.25, 0.22), P.OL)
	# wireless room
	P.desk(S, f.call(-5.9, -9.3, -PI * 0.5), 2.0, 3)
	P.chair(S, f.call(-5.9, -8.5, -PI * 0.5), P.BK)
	P.desk(S, f.call(-3.6, -9.3, -PI * 0.5), 1.8, 2)
	P.chair(S, f.call(-3.6, -8.4, -PI * 0.7), P.BK)
	for i in 3:
		P.rack(S, f.call(-1.5, -9.0 + i * 0.72, PI), 1.9)
	P.table(S, f.call(-5.0, -6.1, 0.1), 1.8, 1.1)
	P.B.bx(P.M.part(S, 0), f.call(-5.0, -6.1, 0.1), -0.45, 0.45, -0.7, 0.7, 0.76, 0.775, P.DT)
	# bunks
	for i in 3:
		P.bunk(S, f.call(0.7 + i * 1.75, -8.6, PI * 0.5), true, P.OL if i != 1 else P.BLU)
	P.locker(S, f.call(5.4, -5.9, PI), 3)
	P.pile(S, T, Vector3(0.0, -5.3, 0.06), 0.0, 3.0)
	# kitchen
	P.B.bx(P.M.part(S, 0), T, -13.8, -13.15, -2.5, 1.2, 0.06, 0.92, P.WHT, 0.02)
	P.B.bx(P.M.part(S, 0), T, -13.75, -13.2, -1.9, -1.2, 0.92, 0.97, P.BK)
	P.table(S, f.call(-10.9, -0.4), 1.9, 1.0)
	for i in 4:
		P.chair(S, f.call(-10.9 + [-0.85, 0.85, -0.85, 0.85][i], -0.4 + [-0.5, -0.5, 0.5, 0.45][i], [0.0, PI, 0.1, 2.7][i]))
	P.locker(S, f.call(-8.5, 1.2, PI), 2, P.WHT)
	# hall
	P.rug(S, T, Vector3(-3.6, -0.2, 0.06), 0.9, 1.3, P.BLU)
	P.table(S, f.call(-7.3, -1.2), 1.4, 0.5)
	P.chair(S, f.call(-7.3, 0.6, 0.3))
	P.pile(S, T, Vector3(-1.9, 1.0, 0.06), 0.2, 6.0)
	# guard room
	P.table(S, f.call(2.4, -0.6, 0.15), 1.6, 1.0)
	for i in 3:
		P.chair(S, f.call(2.4 + [-0.9, 0.95, 0.1][i], -0.6 + [0.1, -0.2, 1.1][i], [0.0, PI, -1.5][i]))
	P.locker(S, f.call(-0.5, -0.4), 4, P.MT)
	P.sofa(S, f.call(5.2, -0.7, PI), 1.7, P.BLU)
	# ladder to the roof hatch at the end of the passage
	for s: float in [-0.2, 0.2]:
		B.rod(M.part(S, 0), T, Vector3(5.55, -3.6 + s, 0.06), Vector3(5.75, -3.6 + s, 1.9), 0.025, P.MT, 5)
	for i in 6:
		B.rod(M.part(S, 0), T, Vector3(5.57 + 0.033 * i, -3.8, 0.3 + i * 0.3), Vector3(5.57 + 0.033 * i, -3.4, 0.3 + i * 0.3), 0.018, P.MT, 4)

static func roof(S: Array, T: Dictionary) -> void:
	P.slab(S, T, HX0 - 0.16, HX1 + 0.16, HY0 - 0.16, HY1 + 0.16, H + 0.12, 0.14, P.MUD2, 0.0, 1.6)
	var c := {"z": H + 0.1, "cope": true, "old": 0.4}
	var a := [Vector2(HX0, HY0), Vector2(HX1, HY0), Vector2(HX1, HY1), Vector2(HX0, HY1)]
	for i in 4:
		P.wall(S, T, a[i], a[(i + 1) % 4], 0.62, 0.28, P.MUD, [], c)
	on_roof(S, T, [])

## What stands on the roof; op = cells ("WN" .. "ES") that are open: nothing there. The aerial is gone: the ship puts its ramp there.
static func on_roof(S: Array, T: Dictionary, op: Array) -> void:
	var z := H + 0.12
	var pt := M.part(S, 0)
	if not op.has("EC"):      # hatch
		B.bx(pt, T, 4.3, 5.7, -4.3, -2.9, z, z + 0.30, P.CON, 0.02)
		B.bx(pt, T, 4.4, 5.6, -4.2, -3.0, z + 0.30, z + 0.37, P.MT, 0.02)
		B.rod(pt, T, Vector3(5.0, -3.1, z + 0.40), Vector3(5.3, -3.1, z + 0.40), 0.02, B.ST, 5)
	for x: float in ([] if op.has("WN") else [-10.5, -8.9]):      # coolers
		P.under(S, T, Vector3(x, -7.6, z), 0.8, 0.6)
		var q := M.part(S, 0)
		B.bx(q, T, x - 0.6, x + 0.6, -8.0, -7.2, z + 0.1, z + 0.95, P.WHT, 0.02)
		M.cyl(q, T, Vector3(x, -7.6, z + 0.955), Z, 0.32, 0.012, 14, P.BK, P.NE)
		P.K.vent(q, T, Vector3(x, -7.195, z + 0.5), Vector3(0.45, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 1, 0), 6)
	if not op.has("MN"):
		P.under(S, T, Vector3(-1.5, -8.4, z), 0.9, 0.9)
		var tk := M.part(S, 0)      # water tank
		for x: float in [-0.6, 0.6]:
			for y: float in [-0.6, 0.6]:
				B.rod(tk, T, Vector3(-1.5 + x, -8.4 + y, z), Vector3(-1.5 + x, -8.4 + y, z + 0.9), 0.04, P.MT, 5)
		M.cyl(tk, T, Vector3(-1.5, -8.4, z + 1.55), Z, 0.85, 0.65, 18, P.BLU, P.NE)
		for h: float in [1.15, 1.55, 1.95]:
			M.cyl(tk, T, Vector3(-1.5, -8.4, z + h), Z, 0.87, 0.02, 18, P.BLU, P.NE)
	if not op.has("WN"):
		P.dish(S, P.fr(T, Vector3(-12.2, -3.0, z), 0.5), 0.8, 0.7)
	if not op.has("MS"):
		P.bagline(S, T, [Vector2(-7.2, 1.0), Vector2(-7.2, 1.55), Vector2(-3.9, 1.55), Vector2(-3.9, 0.9)], 4, 2.0, z)
		P.crate(S, P.fr(T, Vector3(-6.2, 0.4, z), 0.2), Vector3(0.4, 0.26, 0.2))
	if not op.has("WS"):
		var l := M.part(S, 0)      # washing line
		for x: float in [-13.0, -9.6]:
			B.rod(l, T, Vector3(x, 0.4, z), Vector3(x, 0.4, z + 1.7), 0.03, P.WD, 5)
		M.dline(l, T, Vector3(-13.0, 0.4, z + 1.68), Vector3(-9.6, 0.4, z + 1.68), P.INK)
		for i in 4:
			var x := -12.7 + i * 0.78
			var y := 0.4
			M.face(l, T, [Vector3(x, y, z + 1.67), Vector3(x + 0.6, y, z + 1.67), Vector3(x + 0.58, y + 0.06, z + 0.85), Vector3(x + 0.03, y + 0.05, z + 0.80)], Vector3(x, y - 1, z + 1), [P.WHT, P.CLO, P.DT, P.BLU][i], {})

static func yard(S: Array, T: Dictionary, st: String) -> void:
	var o := {"cope": true, "old": 1.0}
	var gate := {"u": 9.0, "w": 5.0, "z0": 0.0, "z1": 3.0, "k": "hole"}
	P.wall(S, T, Vector2(-22, -15), Vector2(22, -15), 3.0, 0.36, P.MUD, [], o)
	P.wall(S, T, Vector2(22, -15), Vector2(22, 15), 3.0, 0.36, P.MUD, [], o)
	P.wall(S, T, Vector2(22, 15), Vector2(-22, 15), 3.0, 0.36, P.MUD, [gate], o)
	P.wall(S, T, Vector2(-22, 15), Vector2(-22, -15), 3.0, 0.36, P.MUD, [], o)
	for x: float in [7.75, 13.25]:      # gate posts
		B.bx(M.part(S, 0), T, x - 0.35, x + 0.35, 14.6, 15.4, 0, 3.5, P.MUD2, 0.04)
		B.bx(M.part(S, 0), T, x - 0.42, x + 0.42, 14.53, 15.47, 3.5, 3.62, P.CON)
	if st != "nogate":
		for s: float in [-1.0, 1.0]:      # steel leaves, shut
			leaf(S, T, Vector3(10.5 + s * 2.42, 15, 0), (PI if s > 0 else 0.0) + s * (0.0 if st == "shut" else 1.25))
	P.tower(S, T, Vector3(-18.8, 11.8, 0), 3.9, 1.2, -PI * 0.5)
	# shed with a corrugated roof, front open to the viewer
	P.wall(S, T, Vector2(11, -13), Vector2(20, -13), 2.8, 0.24, P.MUD2, [], {"rb": P.MUD2})
	P.wall(S, T, Vector2(20, -13), Vector2(20, -7), 2.8, 0.24, P.MUD2, [], {"rb": P.MUD2})
	P.wall(S, T, Vector2(11, -7), Vector2(11, -13), 2.8, 0.24, P.MUD2, [], {"rb": P.MUD2})
	for x: float in [11.1, 15.5, 19.9]:
		B.bx(M.part(S, 0), T, x - 0.1, x + 0.1, -7.1, -6.9, 0, 2.7, P.WD)
	var rf := M.part(S, 0)
	M.prism(rf, T, [Vector3(10.6, -13.4, 3.15), Vector3(20.4, -13.4, 3.15), Vector3(20.4, -6.5, 2.75), Vector3(10.6, -6.5, 2.75)], Vector3(0, 0, -0.07), P.MT)
	for i in 44:
		var x := 10.7 + i * 0.222
		M.dline(rf, T, Vector3(x, -13.4, 3.158), Vector3(x, -6.5, 2.758), P.col(P.MT, 1 if i % 2 else 3), Z)
	for i in 2:
		P.blot(rf, T, Vector3(13.2 + 4.6 * i, -9.95, 2.96), Vector3(0.7, 0, 0), Vector3(0, 1.6, -0.093), Z, Color(0.38, 0.23, 0.16, 0.30))
	P.pickup(S, T, Vector3(13.4, -9.0, 0), PI * 0.5, true)
	P.pile(S, T, Vector3(17.5, -11.6, 0), 0.1, 2.0)
	for i in 5:
		P.drum(S, T, Vector3(18.0 + 0.66 * (i % 3), -9.6 + 0.66 * (i / 3), 0), P.RU if i != 2 else P.BLU)
	P.pickup(S, T, Vector3(12.6, 2.6, 0), -2.4, false, P.BLU)
	P.truck(S, T, Vector3(17.2, 9.0, 0), PI * 0.5 + 0.06, "tarp", P.OL2)
	P.genset(S, T, Vector3(9.2, -3.2, 0), PI * 0.5)
	P.cable(S, T, [Vector3(9.2, -4.4, 0), Vector3(8.0, -5.2, 0), Vector3(6.3, -5.0, 0)])
	P.drum(S, T, Vector3(8.9, -1.4, 0), P.OL)
	P.drum(S, T, Vector3(9.6, -1.3, 0), P.RU)
	P.pile(S, T, Vector3(-16.6, -2.0, 0), 1.4, 5.0)
	P.pile(S, T, Vector3(-17.0, -4.0, 0), 1.7, 7.0)
	var lg := M.part(S, 0)      # firewood
	for i in 18:
		var r := int(i / 6)
		M.cyl(lg, T, Vector3(-18.6 + 0.04 * (i % 2), -9.0 + 0.27 * (i % 6) + 0.13 * r, 0.13 + 0.23 * r), Vector3(1, 0, 0), 0.13, 0.6, 7, P.WD, {"cap_dt": 1})
	var wl := M.part(S, 0)      # well
	P.K.ring(wl, T, Vector3(-9.0, 8.6, 0), Z, 0.95, 0, 0.92, 0.8, P.CON, false, 16)
	P.K.ring(wl, T, Vector3(-9.0, 8.6, 0), Z, 0.70, 0.8, 0.70, 0.0, P.CON2, true, 16)
	P.K.ring(wl, T, Vector3(-9.0, 8.6, 0), Z, 0.92, 0.8, 0.70, 0.8, P.CON, false, 16)
	P.B.disc(wl, T, Vector3(-9.0, 8.6, 0.12), Z, 0.7, Color8(12, 16, 18), 16)
	for s: float in [-0.85, 0.85]:
		B.rod(wl, T, Vector3(-9.0 + s, 8.6, 0.6), Vector3(-9.0 + s, 8.6, 1.9), 0.05, P.WD, 5)
	B.rod(wl, T, Vector3(-9.9, 8.6, 1.85), Vector3(-8.1, 8.6, 1.85), 0.07, P.WD, 6)
	P.bagline(S, T, [Vector2(4.4, 9.8), Vector2(4.4, 11.6), Vector2(7.0, 11.6)], 6, 4.0)
	P.tree(S, T, Vector3(-17.0, 4.6, 0), 5.6, 1.0)
	P.tree(S, T, Vector3(-2.2, 9.2, 0), 4.6, 3.0)
	P.tree(S, T, Vector3(-19.5, -12.6, 0), 5.2, 6.0)
	for q: Array in [[-13.2, 12.8, 0.7], [-20.4, 0.6, 0.6], [2.4, 13.6, 0.5], [21.0, -4.6, 0.5], [-24.6, 9.0, 0.9], [25.0, 4.0, 0.8], [-10.0, 18.6, 0.7], [20.0, 18.4, 0.8], [-25.0, -7.0, 0.8]]:
		P.bush(S, T, Vector3(q[0], q[1], 0), q[2], float(q[0]), P.OL2 if absf(q[0]) > 22 else P.LEAF)
	for q: Array in [[-23.8, 14.0, 0.5], [24.2, -9.0, 0.7], [2.0, 19.0, 0.4], [-18.0, 18.0, 0.5], [16.5, 19.6, 0.45]]:
		P.rock(S, T, Vector3(q[0], q[1], 0), q[2], float(q[1]), P.MUD2)
	for q: Array in [[7.2, 1.0, 0.0], [-15.2, 3.2, PI], [7.0, 13.4, 0.0]]:      # lamp posts
		var pt := M.part(S, 0)
		var c := Vector3(q[0], q[1], 0)
		B.rod(pt, T, c, c + Z * 4.6, 0.06, P.WD, 6)
		B.rod(pt, T, c + Z * 4.5, c + Vector3(0.5, 0.35, 4.6), 0.03, P.MT, 5)
		P.lamp(pt, T, c + Vector3(0.5, 0.35, 4.52), Vector3(0.1, 0.1, -1), 0.17, 1.0)

static func leaf(S: Array, T: Dictionary, c: Vector3, yaw: float) -> void:
	var F := P.fr(T, c, yaw)
	var g := M.part(S, 0)
	B.bx(g, F, 0.0, 2.4, -0.04, 0.04, 0.10, 2.75, P.MT)
	for f: float in [-1.0, 1.0]:
		for i in 8:
			M.dline(g, F, Vector3(0.15 + i * 0.3, f * 0.045, 0.14), Vector3(0.15 + i * 0.3, f * 0.045, 2.7), P.col(P.MT, 1 if i % 2 else 4), Vector3(0, f, 0))
		P.blot(g, F, Vector3(1.4, f * 0.045, 0.5), Vector3(0.7, 0, 0), Vector3(0, 0, 0.3), Vector3(0, f, 0), Color(0.36, 0.22, 0.15, 0.5))

static func man(S: Array, T: Dictionary, x: float, y: float, yaw: float, z := 0.0, aim := false) -> void:
	if z > 0.0:
		P.under(S, T, Vector3(x, y, z), 0.42, 0.30, 0.34)
	V.build(S, T, P.at(V.aim() if aim else V.stand(), Vector3(x, y, z), yaw))

static func people(S: Array, T: Dictionary, st: String) -> void:
	man(S, T, -18.8, 11.8, 1.6, 3.9)
	if st == "shut":
		man(S, T, -5.4, 0.7, 1.4, H + 0.12)
		man(S, T, 6.0, 10.4, 1.2)
		man(S, T, 1.0, 5.2, 2.6)
		man(S, T, 16.0, -5.4, 1.0)
		man(S, T, -12.4, 5.6, 0.4)
	else:
		man(S, T, -4.2, -7.0, 1.8, 0.06, true)
		man(S, T, 1.4, -6.4, 1.6, 0.06, true)
		man(S, T, 3.6, 0.6, 3.6, 0.06, true)
		var p := V.stand().merged({"rifle": false}, true)      # the man they came for
		p.merge({"rh": {"p": Vector3(0.30, 0.20, 1.42), "x": Vector3(0.3, 0.1, 0.9), "z": Vector3(-0.9, 0, 0.3), "curl": 0.1}, "lh": {"p": Vector3(0.30, -0.20, 1.42), "x": Vector3(0.3, -0.1, 0.9), "z": Vector3(-0.9, 0, 0.3), "curl": 0.1}}, true)
		P.under(S, T, Vector3(-10.0, -8.2, 0.06), 0.42, 0.3, 0.34)
		V.build(S, T, P.at(p, Vector3(-10.0, -8.3, 0.06), 1.4))

static func robots(st: String) -> Array:
	var o: Array = []
	if st == "shut":      # stacked at both doors, roof team at the hatch, one pair watching the yard
		for q: Array in [[-2.1, 2.75, 0.05, PI], [-1.2, 2.85, 0.05, PI - 0.2], [-0.3, 2.8, 0.05, PI + 0.1], [-5.8, 2.8, 0.05, 0.1], [4.0, -2.4, H + 0.12, 0.5], [3.7, -4.3, H + 0.12, 0.2], [6.0 - 0.6, -5.2, H + 0.12, 1.8]]:
			o.append(P.at(R.combat(), Vector3(q[0], q[1], q[2]), q[3]))
	else:
		for q: Array in [[-6.4, -0.6, 0.06, -2.0], [-2.0, -1.0, 0.06, -0.9], [-4.4, -3.5, 0.06, -1.4], [-10.6, -5.7, 0.06, -1.5], [-12.6, -5.0, 0.06, -1.1], [-9.6, 0.9, 0.06, -2.4], [1.0, -1.9, 0.06, 0.8], [4.8, -3.6, 0.06, PI], [2.8, -5.1, 0.06, -2.2]]:
			o.append(P.at(R.combat(), Vector3(q[0], q[1], q[2]), q[3]))
	return o

static func paint(_st: String) -> Array:
	return [{"k": "base", "c": [139, 128, 104], "d": [118, 110, 88], "l": [156, 145, 119], "grass": 0.25},
		{"k": "poly", "p": [[-22, -15], [22, -15], [22, 15], [-22, 15]], "c": [160, 145, 117, 200], "soft": 0.4},
		{"k": "line", "p": [[10.5, 40], [10.5, 20], [10.4, 12], [12, 6], [15, 3]], "w": 4.6, "c": [150, 132, 104, 200], "soft": 0.9},
		{"k": "line", "p": [[-60, 25], [-20, 23], [10.5, 23], [40, 21], [70, 24]], "w": 5.5, "c": [150, 132, 104, 220], "soft": 0.8},
		{"k": "tracks", "p": [[10.5, 24], [10.4, 12], [12.0, 7], [15.0, 4.0]], "w": 1.6}, {"k": "tracks", "p": [[-60, 25], [-20, 23.4], [6, 23], [40, 21], [70, 24]], "w": 1.8}, {"k": "tracks", "p": [[10.9, 18], [11.0, 10], [13.4, 1], [13.4, -7]], "w": 1.6},
		{"k": "poly", "p": [[-7, 2], [-1.8, 2], [0, 9], [8, 13], [8, 15], [-3, 12], [-7.6, 6]], "c": [172, 157, 128, 170], "soft": 0.9},
		{"k": "poly", "p": [[-15.5, -11.5], [7.5, -11.5], [7.5, 3.4], [-15.5, 3.4]], "c": [120, 107, 84, 90], "soft": 0.7},
		{"k": "spot", "x": 9.4, "y": -2.6, "r": 1.5, "c": [52, 46, 38, 130]}, {"k": "spot", "x": 14, "y": -8, "r": 2.2, "c": [58, 50, 40, 110]}, {"k": "spot", "x": 15.6, "y": 4, "r": 1.4, "c": [60, 52, 42, 90]}]

static func lamps(st: String) -> Array:
	var o: Array = [{"x": 7.8, "y": 1.6, "r": 5.0, "a": 0.55}, {"x": -14.6, "y": 3.6, "r": 5.0, "a": 0.5}, {"x": 7.5, "y": 13.2, "r": 5.0, "a": 0.55}]
	if st == "open":
		for q: Array in [[-13.84, -8.08, -9.84, -4.48, 0.95], [-7.92, -1.08, -9.84, -4.48, 0.8], [-7.92, -1.08, -2.72, 1.84, 0.85], [-0.92, 5.84, -2.72, 1.84, 0.95], [-13.84, 5.84, -4.32, -2.88, 0.35], [-0.92, 5.84, -9.84, -4.48, 0.18], [-13.84, -8.08, -2.72, 1.84, 0.4]]:
			o.append({"room": [q[0], q[1], q[2], q[3], 0.05, 3.0 if q[2] < -9 else 1.0], "a": q[4], "left": q[0] < -13 and q[2] < -9})
	else:
		for x: float in [-9.6, 0.9, 3.7]:
			o.append({"x": x, "y": 3.6, "r": 3.0, "a": 0.55})
	return o
