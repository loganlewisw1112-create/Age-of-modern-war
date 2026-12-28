extends RefCounted
## Command post: concrete block 22 x 8 m, three floors, stairs at the right end, flat roof the ship can hold its ramp on (left edge). Front (y 0) toward the viewer.
const P = preload("../place_kit.gd")
const M = P.M
const B = P.B
const R = P.R
const V = preload("../victims.gd")
const D = preload("../dropship2.gd")
const Z := Vector3(0, 0, 1)
const FH := 3.2
const X0 := -11.0
const X1 := 11.0
const YB := -8.0
const TOP := FH * 3.0

static func build(S: Array, T: Dictionary, st: String) -> void:
	around(S, T)
	var top := level(st)      # the floor now open to the sky; 3 = whole
	for f in mini(3, top + 1):
		floor_(S, T, f, f == top)
	if top == 3:
		roof(S, T)
	people(S, T, st)
	if st == "ship":
		D.build(S, T, {"door": 1.0, "ramp": 0.0, "gear": 0.0, "plume": 1.0, "gun": 0.5, "X": ship()})
static func level(st: String) -> int: return {"third": 2, "second": 1, "ground": 0}.get(st, 3)
static func ship() -> Transform3D:      # tail to the roof, door level with it
	var e := D.door_point(1.0, 0.0, 1.0, 0.0)
	return Transform3D(Basis(Z, PI), Vector3(X0 + 0.6, -4.0, TOP + 0.65) + Vector3(e.x, 0, -e.z))

static func w(u: float, wd := 1.5, lit := 0.0) -> Dictionary: return {"u": u, "w": wd, "z0": 1.0, "z1": 2.3, "k": "win", "lit": lit, "bars": false, "rp": P.MT, "in": -1.0}

static func floor_(S: Array, T: Dictionary, f: int, op: bool) -> void:
	var z := f * FH
	var o := {"z": z, "rb": [P.CON, P.ROOM, P.ROOM2][f], "old": 1.0}
	P.slab(S, T, X0, X1, YB, 0.0, z + 0.06, 0.26, P.CON2, 0.0)
	P.wall(S, T, Vector2(X0, YB), Vector2(X1, YB), FH, 0.3, P.CON, [w(2.0), w(6.0), w(10.4), w(14.6)], o)
	P.wall(S, T, Vector2(X0, 0), Vector2(X0, YB), FH, 0.3, P.CON, [w(3.2, 1.6)], o)
	var fr_ := [w(1.4, 1.6, [0, 1, 1][f]), w(5.0, 1.6, [1, 0, 1][f]), w(12.2, 1.6, [0, 1, 1][f]), w(15.6, 1.6, [1, 0, 1][f]), w(19.6, 1.0)]
	fr_.append(w(8.6, 1.6, [0, 0, 1][f]) if f > 0 else {"u": 8.7, "w": 1.7, "z0": 0.0, "z1": 2.3, "k": "door", "ang": 0.0, "dp": P.MT, "rp": P.MT})
	if not op:
		P.wall(S, T, Vector2(X1, YB), Vector2(X1, 0), FH, 0.3, P.CON, [w(3.0)], o)
		# front is written left to right: outside is local +y
		P.wall(S, T, Vector2(X0, 0), Vector2(X1, 0), FH, 0.3, o.rb, fr_, {"z": z, "rb": P.CON, "old": 1.0})
		var pt := M.part(S, 0)
		B.bx(pt, T, X0 - 0.2, X1 + 0.2, 0.10, 0.24, z + FH - 0.22, z + FH + 0.06, P.CON2, 0.02)
		return
	# open: front, right end and inner walls cut low
	var cut := {"z": z + 0.06, "cut": 1.0, "old": 0.4}
	P.wall(S, T, Vector2(X1, YB), Vector2(X1, 0), FH, 0.3, P.CON, [w(3.0)], cut.merged({"rb": o.rb}))
	P.wall(S, T, Vector2(X0, 0), Vector2(X1, 0), FH, 0.3, o.rb, fr_, cut.merged({"rb": P.CON}))
	B.bx(M.part(S, 0), T, X0 - 0.2, X1 + 0.2, 0.10, 0.24, z - 0.22, z + 0.06, P.CON2, 0.02)
	for x: float in [-3.6, 3.6, 7.4]:
		P.wall(S, T, Vector2(x, YB + 0.15), Vector2(x, -0.16), FH, 0.16, o.rb, [{"u": 5.2, "w": 1.1, "z0": 0.0, "z1": 2.1, "k": "door", "ang": 1.4, "side": 1.0 if x < 7 else -1.0, "dp": P.MT if x > 7 else P.WD}], cut.merged({"rb": o.rb}))
	for q: Array in [[X0 + 0.16, -3.7], [-3.5, 3.5], [3.7, 7.3], [7.5, X1 - 0.16]]:
		P.slab(S, T, q[0], q[1], YB + 0.16, -0.16, z + 0.07, 0.02, [P.CON, P.ROOM2, P.CON2][f] if q[0] < 7 else P.CON, 0.6 if f != 1 else 0.0, 1.0)
	stair(S, T, f)
	furnish(S, T, f)

static func stair(S: Array, T: Dictionary, f: int) -> void:      # two flights in the end bay: up toward the back, turn, up toward the front
	var z := f * FH + 0.06
	if f == 2 or f < 3:      # the way down: a dark well with the first steps showing
		if f > 0:
			B.bx(M.part(S, 0), T, 7.7, 9.0, -5.3, -1.5, z + 0.012, z + 0.018, P.BK)
			for i in 6:
				B.bx(M.part(S, 0), T, 7.75, 8.95, -5.2 + i * 0.42, -4.8 + i * 0.42, z + 0.02, z + 0.026, [P.CON, P.CON, P.CON2, P.CON2, P.CUT, P.BK][5 - i])
	var n := 9
	var r := FH / (n * 2.0)
	P.stairs(S, P.fr(T, Vector3(10.2, -1.6, z), -PI * 0.5), n, 0.42, r, 1.3, P.CON, false)
	B.bx(M.part(S, 0), T, 7.6, 10.9, YB + 0.2, -5.4, z + n * r - 0.14, z + n * r, P.CON)
	if f < 2:      # and on up to the floor above
		P.stairs(S, P.fr(T, Vector3(8.35, -5.4, z + n * r), PI * 0.5), n, 0.42, r, 1.25, P.CON, false)
	else:      # to the head of the stairs on the roof
		P.stairs(S, P.fr(T, Vector3(9.4, -6.05, z + n * r), PI), 7, 0.27, FH / 14.0, 1.1, P.MT, false)
	var pt := M.part(S, 0)
	B.rod(pt, T, Vector3(9.55, -1.6, z + 1.0), Vector3(9.55, -5.4, z + n * r + 1.0), 0.025, P.MT, 5)
	B.rod(pt, T, Vector3(9.15, -5.3, z + 1.0), Vector3(9.15, -1.5, z + 1.0), 0.025, P.MT, 5)
	for i in 4:
		B.rod(pt, T, Vector3(9.15, -5.3 + i * 1.26, z), Vector3(9.15, -5.3 + i * 1.26, z + 1.0), 0.02, P.MT, 4)

static func furnish(S: Array, T: Dictionary, f: int) -> void:
	var z := f * FH + 0.08
	var g := func(x: float, y: float, a := 0.0) -> Dictionary: return P.fr(T, Vector3(x, y, z), a)
	if f == 2:      # operations floor
		P.table(S, g.call(0.0, -3.4, PI * 0.5), 3.4, 1.7, 0.86, P.MT)
		var pt := M.part(S, 0)
		var F: Dictionary = g.call(0.0, -3.4)
		B.bx(pt, F, -1.55, 1.55, -0.75, 0.75, 0.86, 0.875, P.DT)
		for i in 5:
			var a := Vector3(-1.4 + i * 0.6, -0.7, 0.885)
			M.dline(pt, F, a, a + Vector3(0.5 * P.hs(i), 1.35, 0), P.col(P.MUD, 1), Z)
			P.blot(pt, F, Vector3(-1.2 + 0.55 * i, 0.45 - 0.8 * P.hs(i, 2.0), 0.885), Vector3(0.12, 0, 0), Vector3(0, 0.10, 0), Z, Color8(150, 40, 34) if i % 2 else Color8(46, 74, 120), 6)
		for i in 4:
			var h := P.hs(i, 4.0)
			B.bx(pt, F, -1.2 + i * 0.7, -1.1 + i * 0.7, -0.4 + h * 0.7, -0.3 + h * 0.7, 0.88, 0.98, P.CLO if i % 2 else P.BLU)
		var wl := M.part(S, 0)      # wall of screens
		var W: Dictionary = g.call(0.0, YB + 0.20, PI * 0.5)
		for i in 5:
			P.screen(wl, W, Vector3(0.08, -2.5 + i * 1.25, 1.75), 0.58, 0.40, [Color8(96, 190, 150), Color8(110, 160, 210), Color8(230, 170, 80)][i % 3])
		for i in 3:
			P.desk(S, g.call(-9.8 + i * 2.1, YB + 0.75, -PI * 0.5), 1.8, 2)
			P.chair(S, g.call(-9.8 + i * 2.1, YB + 1.55, -PI * 0.5), P.BK)
		P.rack(S, g.call(-10.4, -4.6, 0.0), 2.0)
		P.rack(S, g.call(-10.4, -3.8, 0.0), 2.0)
		P.rack(S, g.call(-10.4, -3.0, 0.0), 2.0)
		P.table(S, g.call(-6.8, -2.6, 0.0), 1.8, 0.9)
		P.chair(S, g.call(-7.7, -2.6, 0.0))
		P.locker(S, g.call(5.5, YB + 0.5, PI * 0.5), 4, P.MT)
		P.desk(S, g.call(5.6, -2.8, -PI * 0.5), 1.6, 1)
		P.chair(S, g.call(5.6, -1.9, -PI * 0.5), P.BK)
	elif f == 1:      # sleeping rooms and arms store
		for i in 4:
			P.bunk(S, g.call(-9.9 + i * 1.75, YB + 1.35, PI * 0.5), true, [P.OL, P.OL2, P.BLU, P.OL][i])
		P.locker(S, g.call(-10.6, -2.6, 0.0), 4)
		P.table(S, g.call(-7.0, -2.2, PI * 0.5), 1.6, 0.8)
		P.chair(S, g.call(-7.3, -1.5, -1.4))
		P.chair(S, g.call(-6.5, -3.0, 1.6))
		for i in 2:
			P.shelf(S, g.call(-1.8 + i * 2.6, YB + 0.42, PI * 0.5), 2.3, 2.1, 3.0 + i)
		for i in 9:      # rifles in a stand
			var pt := M.part(S, 0)
			var F: Dictionary = g.call(-2.5 + i * 0.22, -5.2)
			B.bx(pt, F, -0.03, 0.03, -0.05, 0.05, 0.1, 0.55, P.WD)
			B.rod(pt, F, Vector3(0, 0, 0.5), Vector3(0, -0.12, 1.15), 0.025, P.BK, 5)
		B.bx(M.part(S, 0), T, -2.7, -0.55, -5.45, -5.0, z, z + 0.12, P.WD)
		P.pile(S, T, Vector3(1.6, -4.6, z), 0.1, 3.0)
		P.pile(S, T, Vector3(2.0, -2.2, z), 0.3, 8.0)
		P.crate(S, g.call(-1.6, -1.8, 0.2), Vector3(0.6, 0.3, 0.24))
		P.bunk(S, g.call(5.5, YB + 0.9, 0.0), false, P.CLO)
		P.table(S, g.call(5.4, -3.2, 0.0), 1.5, 0.8)
		P.chair(S, g.call(4.6, -3.2, 0.0))
	else:      # hall, store, guard room
		P.bagline(S, T, [Vector2(-1.9, -3.6), Vector2(1.9, -3.6)], 6, 2.0, z)
		P.rug(S, T, Vector3(0.0, -1.5, z), 0.9, 0.9, P.BLU)
		P.shelf(S, g.call(0.0, YB + 0.42, PI * 0.5), 2.6, 2.1, 9.0)
		for i in 4:
			P.pile(S, T, Vector3(-9.7 + (i % 2) * 2.0, -6.6 + int(i / 2) * 1.9, z), 0.1 * i, 5.0 + i)
		for i in 6:
			P.drum(S, T, Vector3(-5.6 + 0.64 * (i % 3), -7.2 + 0.64 * int(i / 3), z), P.OL if i % 3 else P.RU)
		P.genset(S, T, Vector3(-9.2, -2.0, z), 0.0)
		P.table(S, g.call(5.5, -4.4, PI * 0.5), 1.7, 0.9)
		for i in 3:
			P.chair(S, g.call(4.9 + i * 0.6, -3.6 if i % 2 else -5.2, -1.5 if i % 2 else 1.5))
		P.locker(S, g.call(5.4, YB + 0.5, PI * 0.5), 4)

static func roof(S: Array, T: Dictionary, leaf := true) -> void:
	var z := TOP + 0.10
	P.slab(S, T, X0 - 0.15, X1 + 0.15, YB - 0.15, 0.15, z, 0.30, P.CON2, 2.2, 1.6)
	var a := [Vector2(X0, YB), Vector2(X1, YB), Vector2(X1, 0), Vector2(X0, 0)]
	for i in 3:      # left edge open for the ship: low kerb only
		P.wall(S, T, a[i], a[i + 1], 0.75, 0.28, P.CON, [], {"z": TOP, "old": 0.7})
	P.wall(S, T, a[3], a[0], 0.22, 0.28, P.CON, [], {"z": TOP, "old": 0.0})
	var o := {"z": z, "old": 0.5}      # head of the stairs
	var c := [Vector2(7.2, -7.8), Vector2(10.8, -7.8), Vector2(10.8, -4.2), Vector2(7.2, -4.2)]
	P.wall(S, T, c[0], c[1], 2.5, 0.2, P.CON, [], o)
	P.wall(S, T, c[1], c[2], 2.5, 0.2, P.CON, [], o)
	P.wall(S, T, c[3], c[2], 2.5, 0.2, P.CON, [], o)
	P.wall(S, T, c[0], c[3], 2.5, 0.2, P.CON, [{"u": 1.2, "w": 1.1, "z0": 0.0, "z1": 2.1, "k": "door" if leaf else "hole", "ang": 0.0, "dp": P.MT, "rp": P.MT}], o)
	B.bx(M.part(S, 0), T, 7.0, 11.0, -8.0, -4.0, z + 2.5, z + 2.68, P.CON2, 0.02)
	P.dish(S, P.fr(T, Vector3(9.0, -6.0, z + 2.68), 2.4), 1.1, 0.7)
	P.mast(S, T, Vector3(4.4, -7.0, z), 7.0, 0.28, false)
	P.whip(S, T, Vector3(2.2, -7.5, z), 4.4)
	P.whip(S, T, Vector3(0.6, -7.5, z), 3.4)
	for i in 3:
		var x := 0.6 + i * 1.7
		P.under(S, T, Vector3(x, -2.0, z), 0.9, 0.7)
		var q := M.part(S, 0)
		B.bx(q, T, x - 0.65, x + 0.65, -2.5, -1.5, z + 0.1, z + 1.0, P.WHT, 0.02)
		M.cyl(q, T, Vector3(x, -2.0, z + 1.005), Z, 0.36, 0.012, 14, P.BK, P.NE)
		P.K.vent(q, T, Vector3(x, -1.495, z + 0.55), Vector3(0.5, 0, 0), Vector3(0, 0, 0.32), Vector3(0, 1, 0), 6)
	P.bagline(S, T, [Vector2(8.6, -2.6), Vector2(8.6, -0.5), Vector2(10.6, -0.5)], 5, 2.0, z)
	P.bagline(S, T, [Vector2(-4.4, -0.55), Vector2(-1.4, -0.55), Vector2(-1.4, -1.8)], 5, 5.0, z)
	P.crate(S, P.fr(T, Vector3(-2.2, -1.5, z), 0.2), Vector3(0.4, 0.26, 0.2))
	P.pile(S, T, Vector3(5.6, -4.0, z), 0.0, 4.0)

static func around(S: Array, T: Dictionary) -> void:
	for i in 10:
		if i != 4 and i != 5:
			P.twall(S, T, Vector3(-10.6 + i * 1.6 + (3.0 if i > 5 else 0.0), 6.4, 0), PI * 0.5, 2.8, 1.5)
	P.bagline(S, T, [Vector2(-3.9, 0.5), Vector2(-3.9, 2.6), Vector2(-2.6, 2.6)], 7, 1.0)
	P.bagline(S, T, [Vector2(1.4, 0.5), Vector2(1.4, 2.6), Vector2(0.2, 2.6)], 7, 6.0)
	B.bx(M.part(S, 0), T, -3.4, 1.0, 0.15, 1.7, 2.75, 2.90, P.CON2, 0.02)
	for x: float in [-3.2, 0.8]:
		B.rod(M.part(S, 0), T, Vector3(x, 1.55, 0), Vector3(x, 1.55, 2.76), 0.06, P.MT, 6)
	P.pickup(S, T, Vector3(-11.4, 14.2, 0), 0.1, true)
	P.pickup(S, T, Vector3(6.0, 9.6, 0), 0.05, true)
	P.truck(S, T, Vector3(16.6, 3.0, 0), PI * 0.5 + 0.15, "open")
	P.container(S, T, Vector3(17.5, -5.4, 0), 0.05, 3.03, P.OL2)
	P.container(S, T, Vector3(18.0, -8.4, 0), -0.03, 3.03, P.BLU)
	P.net(S, T, 20.6, 26.6, 2.6, 8.8, 3.6, 3)
	P.pile(S, T, Vector3(22.4, 4.4, 0), 0.1, 2.0)
	P.pile(S, T, Vector3(24.8, 4.6, 0), 0.2, 4.0)
	P.genset(S, T, Vector3(23.8, 7.4, 0), 0.1)
	P.lights(S, T, Vector3(13.6, 9.0, 0), -2.4, 5.6, 1.0)
	P.lights(S, T, Vector3(-13.4, 9.4, 0), -0.9, 5.6, 1.0)
	for q: Array in [[-6.4, 11.4, 0.1], [-3.6, 11.9, -0.05], [-0.8, 11.5, 0.12]]:
		P.jersey(S, T, Vector3(q[0], q[1], 0), PI * 0.5 + q[2])
	P.rubble(S, T, Vector3(13.0, -2.0, 0), 1.5, 22, 3.0)
	P.rubble(S, T, Vector3(-19.4, 8.0, 0), 2.0, 30, 5.0)
	var o := {"old": 1.0, "rb": P.MUD}      # ruin of the house next door
	P.wall(S, T, Vector2(-24, 6), Vector2(-24, 13), 2.6, 0.3, P.MUD, [{"u": 2.0, "w": 1.2, "z0": 1.0, "z1": 2.6, "k": "hole"}], o)
	P.wall(S, T, Vector2(-24, 6), Vector2(-20.6, 6), 1.7, 0.3, P.MUD, [], o)
	P.wall(S, T, Vector2(-24, 13), Vector2(-21.6, 13), 1.1, 0.3, P.MUD, [], o)
	for q: Array in [[21.5, 11.5, 0.6], [-21.0, -9.0, 0.9], [22.6, -1.0, 0.7], [-9.0, 14.6, 0.5]]:
		P.bush(S, T, Vector3(q[0], q[1], 0), q[2], float(q[0]), P.OL2)
	P.tree(S, T, Vector3(22.0, -11.0, 0), 6.0, 2.0)

static func man(S: Array, T: Dictionary, x: float, y: float, yaw: float, z := 0.0, aim := false) -> void:
	if z > 0.0:
		P.under(S, T, Vector3(x, y, z), 0.42, 0.30, 0.34)
	V.build(S, T, P.at(V.aim() if aim else V.stand(), Vector3(x, y, z), yaw))
static func people(S: Array, T: Dictionary, st: String) -> void:
	man(S, T, -1.3, 3.6, 1.4)
	man(S, T, -5.2, 8.6, 2.0)
	man(S, T, 11.6, 6.2, 1.0)
	var z := FH * level(st) + 0.08
	match st:
		"shut":
			man(S, T, 9.6, -1.7, 1.2, TOP + 0.10)
			man(S, T, -2.6, -1.9, 1.5, TOP + 0.10)
		"ship":
			man(S, T, 9.6, -1.7, 1.2, TOP + 0.10)
		"third":
			man(S, T, 1.0, -5.6, 1.2, z, true)
			man(S, T, -7.6, -4.6, 0.3, z, true)
		"second":
			man(S, T, -8.4, -3.9, 0.4, z, true)
			man(S, T, 0.4, -3.4, 0.2, z, true)
		"ground":
			man(S, T, -0.9, -4.9, 0.2, z, true)
			man(S, T, 4.9, -2.4, 0.3, z, true)

static func robots(st: String) -> Array:
	var o: Array = []
	var q: Array = []
	if st == "ship":
		var z := TOP + 0.10
		q = [[-9.6, -3.3, z, 0.1], [-8.0, -5.0, z, -0.1], [-5.9, -3.0, z, 0.15], [-4.0, -5.4, z, 0.0], [-1.2, -4.2, z, 0.1], [2.8, -4.8, z, 0.05], [6.4, -7.4, z, 0.2], [6.5, -4.9, z, -0.3]]
	elif level(st) < 3:
		var z := FH * level(st) + 0.08
		q = [[6.6, -2.2, z, PI + 0.1], [4.5, -1.0, z, PI + 0.3], [2.7, -1.6, z, PI + 0.5], [2.5, -3.6, z, PI - 0.1], [8.2, -2.4, z, PI], [9.6, -6.6, z + FH * 0.5 - 0.02, 1.7], [-4.6, -2.2, z, PI + 0.2]]
	for p: Array in q:
		o.append(P.at(R.combat(), Vector3(p[0], p[1], p[2]), p[3]))
	return o

static func paint(_st: String) -> Array:
	return [{"k": "base", "c": [126, 121, 106], "d": [104, 100, 88], "l": [144, 139, 122], "grass": 0.25},
		{"k": "poly", "p": [[-20, -11], [21, -11], [21, 13], [-20, 13]], "c": [138, 137, 130, 215], "soft": 0.35},
		{"k": "line", "p": [[-70, 19], [-20, 18.6], [30, 19.4], [80, 18]], "w": 7.5, "c": [98, 98, 96, 235], "soft": 0.25},
		{"k": "line", "p": [[4, 20], [4.4, 14], [6, 10]], "w": 6.0, "c": [104, 104, 101, 220], "soft": 0.4},
		{"k": "tracks", "p": [[-60, 20.4], [-10, 20], [4, 16], [6, 10]], "w": 1.6, "c": [58, 56, 52, 80]}, {"k": "tracks", "p": [[18, 17], [16.8, 8], [16.4, 0]], "w": 1.9, "c": [58, 56, 52, 90]},
		{"k": "spot", "x": 16.6, "y": 1.5, "r": 1.8, "c": [52, 50, 47, 110]}, {"k": "spot", "x": -11.4, "y": 14.2, "r": 1.4, "c": [52, 50, 47, 110]}, {"k": "spot", "x": 0, "y": 8.4, "r": 2.4, "c": [92, 90, 84, 90]},
		{"k": "crater", "x": 29.5, "y": 11.5, "r": 1.5}, {"k": "crater", "x": -17.0, "y": 14.5, "r": 1.2}]
