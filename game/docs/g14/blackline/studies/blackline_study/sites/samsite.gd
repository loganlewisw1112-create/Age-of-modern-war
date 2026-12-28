extends RefCounted
## Air defence missile site: search radar on a mound, two launchers in earth horseshoes, control cabin under a net, fence, ridge on the left where the robots come in.
const P = preload("../place_kit.gd")
const M = P.M
const B = P.B
const R = P.R
const V = preload("../victims.gd")
const Z := Vector3(0, 0, 1)
const L1 := Vector3(-19.0, 3.0, 0)
const L2 := Vector3(19.5, 5.5, 0)
const RD := Vector3(0.0, -12.0, 0)
const CB := Vector3(0.5, 5.0, 0)

## o: {"clip": true, "dead": ["L1", "RD", "L2"]} = for the clip: nobody standing about, a gully through the ridge, one fence panel left out (y 0.9 .. 3.9), burnt-out trucks
static func build(S: Array, T: Dictionary, st: String, o := {}) -> void:
	var clip: bool = o.get("clip", false)
	var dead: Array = o.get("dead", [])
	P.berm(S, T, [Vector2(-29, 9), Vector2(-29.5, 1), Vector2(-26, -4.6), Vector2(-17, -5.6), Vector2(-10.5, -3.6)], 2.5, 5.0)
	P.berm(S, T, [Vector2(10.8, -0.6), Vector2(17, -3.2), Vector2(26, -2.6), Vector2(30, 2.8), Vector2(30, 10.5)], 2.5, 5.0)
	P.berm(S, T, [Vector2(-9.5, -14), Vector2(-7, -18.5), Vector2(0, -20), Vector2(7, -18.5), Vector2(9.5, -14)], 2.2, 4.6)
	P.tel(S, T, L1, 0.12, 0.16 if dead.has("L1") else 1.0, P.BK if dead.has("L1") else P.OL)
	P.tel(S, T, L2, PI - 0.16, 0.10 if dead.has("L2") else 1.0, P.BK if dead.has("L2") else P.OL)
	P.radar(S, T, RD, 0.0, 0.9, P.BK if dead.has("RD") else P.OL)
	P.cabin(S, T, CB, 0.0, 1.0 if st == "open" else 9.0, 1.9 if st == "open" else 0.0)
	P.net(S, T, -5.4, 4.4, -1.6, 1.6, 4.4, 2, 0.9)
	P.genset(S, T, Vector3(-3.6, 0.0, 0), 0.0)
	P.genset(S, T, Vector3(-0.8, -0.2, 0), 0.0)
	P.pile(S, T, Vector3(2.6, 0.1, 0), 0.1, 3.0)
	P.cable(S, T, [Vector3(-3.4, 1.0, 0), Vector3(-3.0, 2.4, 0), Vector3(-2.6, 3.8, 0)])
	P.cable(S, T, [Vector3(-1.2, -1.0, 0), Vector3(-2.0, -5.0, 0), Vector3(-0.6, -10.0, 0)])
	P.cable(S, T, [Vector3(-4.8, 0.4, 0), Vector3(-9.0, 2.0, 0), Vector3(-13.4, 2.6, 0)])
	P.cable(S, T, [Vector3(4.0, 5.2, 0), Vector3(8.0, 6.6, 0), Vector3(13.2, 6.0, 0)])
	P.spares(S, T, Vector3(12.8, -9.6, 0), 0.10, 3)
	P.truck(S, T, Vector3(14.0, -14.6, 0), 0.05, "tarp")
	P.truck(S, T, Vector3(-16.0, -13.4, 0), 0.2, "tank", P.OL2)
	P.tent(S, T, Vector3(26.0, -11.6, 0), 0.12, 3.6, 2.4)
	P.tent(S, T, Vector3(26.8, -18.0, 0), 0.08, 3.6, 2.4)
	P.mast(S, T, Vector3(7.0, -5.0, 0), 11.0)
	P.lights(S, T, Vector3(-9.0, 9.6, 0), -2.6, 6.0, 1.0)
	P.lights(S, T, Vector3(9.6, 10.8, 0), -0.6, 6.0, 1.0)
	P.tower(S, T, Vector3(-31.0, 15.4, 0), 4.0, 1.2, -PI * 0.5)
	P.fence(S, T, Vector2(-35, 19), Vector2(1, 19))
	P.fence(S, T, Vector2(9, 19), Vector2(35, 19))
	P.fence(S, T, Vector2(35, -24), Vector2(35, 19))
	P.fence(S, T, Vector2(-35, -24), Vector2(35, -24))
	if clip:
		P.fence(S, T, Vector2(-35, -24), Vector2(-35, 0.9))
		P.fence(S, T, Vector2(-35, 3.9), Vector2(-35, 19))
	else:
		P.fence(S, T, Vector2(-35, -24), Vector2(-35, 19))
	# gate: bar, hut, barriers
	P.bagline(S, T, [Vector2(-1.4, 21.4), Vector2(-1.4, 16.4), Vector2(0.6, 16.4)], 6, 1.0)
	var g := M.part(S, 0)
	B.bx(g, T, 8.6, 9.0, 18.4, 18.8, 0, 1.1, P.MT)
	B.rod(g, T, Vector3(9.4, 18.6, 1.0), Vector3(1.6, 18.6, 1.05), 0.055, P.WHT, 6)
	for i in 4:
		B.rod(g, T, Vector3(7.6 - i * 1.6, 18.6, 1.012 + 0.006 * i), Vector3(6.9 - i * 1.6, 18.6, 1.016 + 0.006 * i), 0.062, P.CLO, 6)
	P.jersey(S, T, Vector3(3.0, 23.4, 0), PI * 0.5)
	P.jersey(S, T, Vector3(6.6, 26.6, 0), PI * 0.5)
	P.pickup(S, T, Vector3(10.6, 14.8, 0), 0.3, true, P.OL2)
	P.bagline(S, T, [Vector2(-13.4, 11.6), Vector2(-15.8, 11.6), Vector2(-15.8, 9.2)], 5, 3.0)
	P.pile(S, T, Vector3(-24.6, -1.6, 0), 0.5, 5.0)
	P.pile(S, T, Vector3(25.6, 0.6, 0), 0.2, 7.0)
	for i in 4:
		P.drum(S, T, Vector3(-11.2 + 0.66 * (i % 2), -15.6 + 0.66 * int(i / 2), 0), P.OL if i else P.RU)
	# ridge
	if clip:
		P.berm(S, T, [Vector2(-52, -26), Vector2(-46, -12), Vector2(-45.4, -2.2)], 4.2, 11.0)
		P.berm(S, T, [Vector2(-45.6, 8.4), Vector2(-48, 16), Vector2(-54, 27)], 4.2, 11.0)
	else:
		P.berm(S, T, [Vector2(-52, -26), Vector2(-46, -12), Vector2(-45, 2), Vector2(-48, 16), Vector2(-54, 27)], 4.2, 11.0)
	for q: Array in [[-42.5, -6, 1.5], [-41.6, -3.6, 0.9], [-43.0, 7.5, 1.3], [-40.4, 12.2, 0.8], [-41.4, -15, 1.1], [39, 10, 0.9], [38.6, -9.5, 1.2]]:
		P.rock(S, T, Vector3(q[0], q[1], 0), q[2], float(q[1]))
	for q: Array in [[-39.6, 2.6, 0.8], [-40.6, 16.6, 0.9], [-38.8, -10.4, 0.7], [-24, 23.4, 0.7], [18.4, 24.0, 0.8], [38.4, 2.0, 0.8], [30.4, 15.0, 0.6], [-20.4, 14.0, 0.5], [16.0, 15.6, 0.5], [6.6, -22, 0.6], [-28, -19, 0.8]]:
		P.bush(S, T, Vector3(q[0], q[1], 0), q[2], float(q[0]), P.OL2 if int(q[0]) % 2 else P.LEAF)
	if clip:
		return
	for q: Array in [[-3.4, 17.4, 1.3, 0.0], [-31.0, 15.4, 1.6, 4.0], [8.6, 7.8, 2.2, 0.0], [12.6, -7.0, 1.0, 0.0]] + ([] if st == "open" else [[-14.6, 10.4, 2.0, 0.0]]):
		V.build(S, T, P.at(V.stand(), Vector3(q[0], q[1], q[3]), q[2]))
	if st == "open":
		V.build(S, T, P.at(V.aim(), Vector3(-0.2, 5.2, 1.0), 0.9))

static func robots(st: String) -> Array:
	var o: Array = []
	var q := [[-37.4, 2.2, 0, -0.2], [-37.0, 4.6, 0, 0.1], [-39.0, 3.6, 0, 0.0]]
	if st == "open":
		q = [[-13.0, 5.4, 0, 2.9], [-15.4, 6.4, 0, -1.9], [3.2, 7.6, 0, -2.2], [1.6, 5.7, 1.0, PI], [-4.4, -9.6, 0, -0.6], [3.4, -9.0, 0, 1.2]]
	else:
		q += [[-15.2, 12.4, 0, -1.4], [-37.2, 7.4, 0, 0.2]]
	for p: Array in q:
		o.append(P.at(R.combat(), Vector3(p[0], p[1], p[2]), p[3]))
	return o

static func paint(_st: String) -> Array:
	return [{"k": "base", "c": [112, 118, 92], "d": [92, 100, 76], "l": [134, 134, 106], "grass": 0.6},
		{"k": "poly", "p": [[-33, -22], [33, -22], [33, 17], [-33, 17]], "c": [146, 131, 103, 150], "soft": 1.0},
		{"k": "line", "p": [[5, 60], [5, 26], [5, 18], [4, 12], [6, 8]], "w": 6.0, "c": [152, 136, 106, 235], "soft": 0.7},
		{"k": "line", "p": [[4, 13], [-6, 13], [-18, 11], [-22, 6]], "w": 5.0, "c": [152, 136, 106, 210], "soft": 0.7}, {"k": "line", "p": [[4, 13], [12, 12.6], [24, 11], [26, 8]], "w": 5.0, "c": [152, 136, 106, 210], "soft": 0.7},
		{"k": "line", "p": [[7, 12], [9, 0], [6, -8], [16, -12]], "w": 4.6, "c": [152, 136, 106, 210], "soft": 0.7}, {"k": "line", "p": [[6, -8], [-6, -8], [-16, -12]], "w": 4.4, "c": [152, 136, 106, 200], "soft": 0.7},
		{"k": "tracks", "p": [[5, 60], [5, 26], [4.6, 17], [-4, 13.2], [-18, 11], [-21, 5]], "w": 2.4}, {"k": "tracks", "p": [[5.6, 40], [5.4, 20], [12, 12.6], [22, 11], [22, 7]], "w": 2.4}, {"k": "tracks", "p": [[6.4, 14], [8.8, 0], [6, -8], [14, -11.6]], "w": 2.0},
		{"k": "spot", "x": -19, "y": 3, "r": 3.4, "c": [70, 62, 48, 90]}, {"k": "spot", "x": 19.5, "y": 5.5, "r": 3.4, "c": [70, 62, 48, 90]}, {"k": "spot", "x": 0, "y": -12, "r": 3.2, "c": [70, 62, 48, 90]}, {"k": "spot", "x": -24.8, "y": 2.4, "r": 1.7, "c": [44, 40, 34, 140]}, {"k": "spot", "x": 25.4, "y": 4.6, "r": 1.7, "c": [44, 40, 34, 140]}]

static func lamps(st: String) -> Array:      # two floodlit spots, the rest is dark: that is the way in
	var o: Array = [{"x": -6.0, "y": 13.0, "r": 9.0, "a": 0.62, "c": [0.96, 0.92, 0.78]}, {"x": 6.6, "y": 14.6, "r": 10.0, "a": 0.66, "c": [0.96, 0.92, 0.78]}]
	if st == "open":
		o.append({"room": [CB.x - 3.2, CB.x + 3.2, CB.y - 1.15, CB.y + 1.15, 1.0, 2.25], "a": 0.95, "left": true})
	return o
