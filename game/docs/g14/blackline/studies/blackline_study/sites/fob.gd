extends RefCounted
## Frontline base, 124 x 88 m, dug in. Ships come from the left; the fight is past the right wall. Three marked pads, a hover zone inside the front wall, gate at the right.
const P = preload("../place_kit.gd")
const M = P.M
const B = P.B
const R = P.R
const V = preload("../victims.gd")
const FX = preload("../ship_fx.gd")
const D = preload("../dropship2.gd")
const J = preload("../jetpack.gd")
const TR = preload("../transport.gd")
const Z := Vector3(0, 0, 1)
const W := 62.0
const N := 44.0
const PADS := [Vector3(-33, -28, 0), Vector3(-29, 0, 0), Vector3(-33, 28, 0)]
const HOV := [Vector3(34, -20, 9.0), Vector3(34, 22, 9.0)]

static func build(S: Array, T: Dictionary, st: String) -> void:
	for q: Array in [[-W, -N, W, -N], [W, -N, W, -5.5], [W, 5.5, W, N], [W, N, -W, N], [-W, N, -W, 6], [-W, -6, -W, -N]]:
		P.hesco(S, T, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 2 if q[0] == W and q[2] == W else 1, 1.4, 1.5, false)
	for q: Array in [[W - 3.6, -N + 3.6, 0.0], [W - 3.6, N - 3.6, 0.0], [-W + 3.6, -N + 3.6, PI], [-W + 3.6, N - 3.6, PI], [W - 3.4, -9.4, 0.0], [W - 3.4, 9.4, 0.0]]:
		P.tower(S, T, Vector3(q[0], q[1], 0), 4.6, 1.4, q[2])
		V.build(S, T, P.at(V.stand(), Vector3(float(q[0]) + 0.3 * cos(q[2]), q[1], 4.6), q[2]))
	for i in 5:      # zigzag in front of the gate
		P.twall(S, T, Vector3(W + 5.0 + i * 3.6, -3.6 + 7.2 * (i % 2), 0), 0.0, 2.2, 5.0)
	for y: float in [-6.6, 6.6]:
		P.bagline(S, T, [Vector2(W - 4.4, y + signf(y) * 0.2), Vector2(W - 1.0, y + signf(y) * 0.2)], 6, y)
	# middle: command, tents, mortars, vehicles
	P.container(S, T, Vector3(6.0, -36.0, 0), 0.0, 6.0, P.OL, true)
	P.container(S, T, Vector3(6.0, -33.2, 0), 0.0, 6.0, P.OL2, true)
	P.container(S, T, Vector3(4.6, -34.8, 2.6), 0.0, 3.03, P.OL, true)
	P.net(S, T, -1.5, 13.5, -32.0, -27.4, 4.0, 5)
	P.mast(S, T, Vector3(15.6, -37.0, 0), 13.0, 0.4)
	P.dish(S, P.fr(T, Vector3(17.6, -31.0, 0), -2.0), 1.3, 0.7)
	P.dish(S, P.fr(T, Vector3(20.8, -33.4, 0), -2.3), 1.0, 0.6)
	P.genset(S, T, Vector3(-3.6, -36.6, 0), 1.5)
	P.genset(S, T, Vector3(-3.6, -33.4, 0), 1.5)
	P.bagline(S, T, [Vector2(-1.0, -26.6), Vector2(13.4, -26.6)], 5, 3.0)
	for i in 6:
		var c := Vector3(7.0 + 11.4 * (i % 3), 30.0 + 7.6 * int(i / 3), 0)
		P.tent(S, T, c, 0.0, 4.4, 2.6, P.CL if i % 2 else P.OL2)
	P.bagline(S, T, [Vector2(2.0, 26.0), Vector2(34.0, 26.0)], 4, 8.0)
	for c: Vector3 in [Vector3(9.0, -13.6, 0), Vector3(9.0, -6.0, 0)]:      # mortar pits
		var ps: Array = []
		for i in 11:
			var a := -0.5 * PI + 0.45 + i * (TAU - 0.9) / 10.0 + PI * 0.5 + 0.0
			ps.append(Vector2(c.x + cos(a + PI) * 2.7, c.y + sin(a + PI) * 2.7))
		P.bagline(S, T, ps, 5, c.y)
		P.mortar(S, T, c, 0.0)
		P.pile(S, T, c + Vector3(-1.4, 1.0, 0), 0.4, c.y)
		V.build(S, T, P.at(V.stand(), c + Vector3(-0.9, -0.7, 0), 0.6))
		V.build(S, T, P.at(V.stand(), c + Vector3(0.2, 1.3, 0), -1.2))
	for i in 3:
		TR.build(S, T, {"X": Transform3D(Basis(Z, 0.04 * (i - 1)), Vector3(3.0, 4.0 + i * 5.2, 0))})
	P.truck(S, T, Vector3(40.0, -36.0, 0), PI + 0.05, "tarp")
	P.truck(S, T, Vector3(40.6, -31.6, 0), PI - 0.04, "open", P.OL2)
	P.truck(S, T, Vector3(29.4, -36.2, 0), PI, "tank")
	P.bladder(S, T, Vector3(50.0, -35.0, 0))
	for i in 9:
		P.pile(S, T, Vector3(38.0 + (i % 3) * 2.0, 32.0 + int(i / 3) * 2.0, 0), 0.1 * (i % 2), i)
	P.bagline(S, T, [Vector2(36.0, 30.2), Vector2(44.6, 30.2), Vector2(44.6, 38.6)], 7, 2.0)
	P.container(S, T, Vector3(50.6, 34.6, 0), PI * 0.5, 3.03, P.OL)
	for q: Array in [[-10.0, -42.0], [-10.0, 41.5], [-52.0, -14.0], [-52.0, 14.0]]:
		P.lights(S, T, Vector3(q[0], q[1], 0), atan2(-q[1], 10.0), 7.0, 1.0)
	for i in 5:      # firing steps along the front wall
		var y := [-36.0, -27.0, -15.5, 16.0, 31.0][i] as float
		B.bx(M.part(S, 0), T, W - 2.6, W - 1.2, y - 2.0, y + 2.0, 0.0, 1.1, P.HES, 0.04)
		for s: float in [-1.0, 1.0]:
			V.build(S, T, P.at(V.aim(), Vector3(W - 1.8, y + s, 1.1), 0.0))
	for q: Array in [[-8.0, -14.0, 0.6], [-9.0, 15.0, -0.4], [22.0, -29.0, 1.9], [33.0, 28.4, 0.4], [-14.6, -34.0, 2.4], [48.0, -2.2, 0.0], [48.8, 2.4, 0.1]]:
		V.build(S, T, P.at(V.stand(), Vector3(q[0], q[1], 0), q[2]))
	# outside
	for q: Array in [[86, -20, 0.5], [97, 22, -2.6]]:
		P.wreck(S, T, Vector3(q[0], q[1], 0), q[2])
	for q: Array in [[-72, -30, 1.0], [-70, 24, 0.9], [-30, 54, 0.9], [20, 56, 0.8], [-10, -54, 1.0], [40, -52, 0.8], [75, 34, 0.7], [-78, 2, 1.2], [84, -44, 0.9]]:
		P.bush(S, T, Vector3(q[0], q[1], 0), q[2] * 1.3, float(q[0]), P.OL2)
	for i in 16:
		P.rock(S, T, Vector3(-95.0 + 200.0 * P.hs(i, 1.0), (52.0 + 20.0 * P.hs(i, 2.0)) * (1.0 if i % 2 else -1.0), 0), 0.5 + 0.9 * P.hs(i, 3.0), i, P.MUD2)
	if st == "ships":
		for i in 5:
			FX.shadow(S, ship(i))
		packs(S, T, true)

static func ship(i: int) -> Dictionary:
	if i < 3:
		return {"door": 1.0, "ramp": 1.0, "gear": 1.0, "plume": 0.28, "t": 0.3 * i, "fine": 1.0, "X": Transform3D(Basis(Z, PI), PADS[i]), "spot": Transform3D(Basis(Z, PI), PADS[i])}
	return {"door": 1.0, "ramp": 0.0, "gear": 0.0, "plume": 0.8, "t": 0.2 * i, "fine": 1.0, "X": Transform3D(Basis(Z, PI + (0.12 if i == 3 else -0.12)), HOV[i - 3])}

static var _fall: Array = []
static func falling() -> Array:      # robots under the two hovering ships: [pose, burn]
	if _fall.is_empty():
		for i in 2:
			var X: Transform3D = ship(3 + i).X
			for k in 12:      # six in the air, six down and fanning out
				var h: float = [7.6, 6.0, 4.4, 2.8, 1.4, 0.4][k] if k < 6 else 0.0
				var e := X * D.door_point(1.0, 0.7 * (1.0 if k % 2 else -1.0), 1.0, 0.0)
				var p := R.ready() if h > 0.0 else R.combat()
				var o := Vector3(e.x + 0.4 + k * 0.62, e.y + (0.75 if k % 2 else -0.75), h) if k < 6 else Vector3(e.x + 1.5 + absf(k - 8.5) * -0.5 + 3.0, e.y + (k - 8.5) * 2.1, 0)
				_fall.append([P.at(p, o, 0.0), 1.0 if h > 0.5 and h < 6.0 else 0.0, h])
	return _fall

static func packs(S: Array, T: Dictionary, sh := false) -> void:
	var n := S.size()
	for q: Array in falling():
		if float(q[2]) > 0.0:
			var X := J.worn(q[0])
			J.build(S, T, X, {"burn": q[1], "vec": J.down(X, 0.2), "t": 0.3, "flame": not sh})
	if sh:
		P.K.shadow_only(S, n)

static func robots(st: String) -> Array:
	var o: Array = []
	if st != "ships":
		return o
	for i in 3:
		var toe: Vector3 = PADS[i] + Vector3(19.5, 0, 0)
		for k in 12:
			var a: Vector3 = toe + Vector3(1.0 + int(k / 2) * 2.1, (1.0 if k % 2 else -1.0) * (0.75 + 0.22 * int(k / 2)), 0)
			o.append(P.at(R.combat(), a, 0.06 * (1.0 if k % 2 else -1.0)))
	for q: Array in falling():
		o.append(q[0])
	return o

static func smoke(S: Array, c: Vector3, h: float, r: float, seed: float, dark := 0.12) -> void:
	var pt := M.part(S, 6)
	for i in 26:
		var u := i / 25.0
		FX.soft(pt, c + Vector3(h * 0.55 * u * u + (P.hs(i, seed) - 0.5) * r * (0.5 + u), (P.hs(seed, i) - 0.5) * r, h * u), r * (0.5 + 1.5 * u), Color(dark, dark * 0.96, dark * 0.9, 0.24 * (1.0 - u * 0.85)))

static func fx(S: Array, T: Dictionary, st: String) -> void:
	if st == "ships":
		for i in 5:
			FX.ship(S, T, ship(i))
		packs(S, T)
	smoke(S, Vector3(86, -20, 1.5), 26.0, 2.6, 1.0)
	smoke(S, Vector3(97, 22, 1.5), 24.0, 2.4, 2.0)
	smoke(S, Vector3(78, 40, 0.5), 18.0, 2.0, 3.0, 0.2)
	for q: Array in [[72, -30, 0.06, 1.9], [82, 14, 0.42, 2.2], [-2, -56, 0.10, 2.0], [70, 34, 0.7, 2.0], [22, 54.0, 1.1, 2.0]]:
		FX.blast(S, T, Vector3(q[0], q[1], 0), q[2], q[3])
	for i in 9:      # fire going out over the wall
		var y: float = [-36.0, -27.0, -15.5, 16.0, 31.0][i % 5] + (1.0 if i % 2 else -1.0)
		var a := Vector3(W + 4.0 + 26.0 * P.hs(i, 4.0), y * 1.0 + 1.5 * (P.hs(i, 5.0) - 0.5), 2.5)
		FX.streak(S, T, a, a + Vector3(4.0, 0.3 * (P.hs(i, 6.0) - 0.5), 0.0), 0.05, Color(1.0, 0.22, 0.12, 0.9), Color(1.0, 0.75, 0.6, 1.0))

static func paint(_st: String) -> Array:
	var o: Array = [{"k": "base", "c": [128, 120, 92], "d": [106, 101, 77], "l": [147, 137, 107], "grass": 0.35},
		{"k": "poly", "p": [[-W, -N], [W, -N], [W, N], [-W, N]], "c": [152, 138, 109, 200], "soft": 1.2},
		{"k": "line", "p": [[-12, 0], [14, -1], [40, 0], [62, 0], [90, 3], [130, -4]], "w": 7.0, "c": [166, 151, 120, 220], "soft": 0.9},
		{"k": "line", "p": [[-12, -38], [-10, -20], [-11, 0], [-10, 20], [-12, 38]], "w": 6.5, "c": [166, 151, 120, 210], "soft": 0.9}, {"k": "line", "p": [[-10, -24], [20, -24], [44, -26], [50, -10], [48, 0]], "w": 5.5, "c": [166, 151, 120, 200], "soft": 0.9}, {"k": "line", "p": [[-10, 23], [20, 22], [46, 24], [50, 10], [48, 0]], "w": 5.5, "c": [166, 151, 120, 200], "soft": 0.9},
		{"k": "tracks", "p": [[-12, 0.4], [14, -0.6], [40, 0.4], [62, 0], [90, 3], [130, -4]], "w": 2.2}, {"k": "tracks", "p": [[-10, -24], [20, -24], [44, -26], [50, -10], [48, 0]], "w": 1.9}, {"k": "tracks", "p": [[-11, 36], [-10, 20], [-10.4, 0], [-10, -20], [-11.6, -36]], "w": 1.9}, {"k": "tracks", "p": [[7, 4.0], [18, 3.4], [30, 0.6]], "w": 2.4}, {"k": "tracks", "p": [[7, 9.2], [20, 7], [34, 1]], "w": 2.4}]
	for c: Vector3 in PADS:
		o.append({"k": "poly", "p": [[c.x - 15, c.y - 11.5], [c.x + 13, c.y - 11.5], [c.x + 13, c.y + 11.5], [c.x - 15, c.y + 11.5]], "c": [104, 105, 100, 245], "soft": 0.05, "rough": false})
		for i in 6:
			o.append({"k": "line", "p": [[c.x - 15 + i * 5.6, c.y - 11.5], [c.x - 15 + i * 5.6, c.y + 11.5]], "w": 0.12, "c": [74, 75, 72, 200], "soft": 0.0, "rough": false})
		for y: float in [-3.8, 3.8]:
			o.append({"k": "line", "p": [[c.x - 15, c.y + y], [c.x + 13, c.y + y]], "w": 0.12, "c": [74, 75, 72, 200], "soft": 0.0, "rough": false})
		o.append({"k": "ring", "x": c.x, "y": c.y, "r": 9.6, "w": 0.45, "c": [206, 202, 184, 210]})
		for i in 4:
			var a := PI * 0.25 + PI * 0.5 * i
			o.append({"k": "spot", "x": c.x + cos(a) * 7.6, "y": c.y + sin(a) * 6.0, "r": 2.2, "c": [46, 44, 42, 120]})
	for q: Array in [[74, -12, 2.0], [81, -34, 2.4], [70, 24, 1.8], [92, 6, 2.6], [88, 38, 2.0], [102, -26, 2.4], [76, 50, 1.6], [-20, 50, 1.6], [8, -52, 1.8], [108, 30, 2.2], [35, 51, 1.5], [98, -6, 1.8], [69, -40, 1.5], [38, 12, 1.5]]:
		o.append({"k": "crater", "x": q[0], "y": q[1], "r": q[2]})
	return o
