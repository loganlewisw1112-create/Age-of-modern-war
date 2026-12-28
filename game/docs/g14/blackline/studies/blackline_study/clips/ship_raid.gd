extends RefCounted
## Compound raid, night. Six robots come down by jetpack outside the gate, six walk off the ramp onto the roof. Sentries fall to suppressed shots, hatch and front door blow on the same instant, the house opens
## room by room as they go through it from both ends. The man they came for is taken alive, his wrists bound. Trucks arrive; a missile stops the first, the ship lands with its rear guns on the road and the ring brings him aboard.
const RK = preload("../raid_kit.gd")
const C = preload("../sites/compound.gd")
const P = C.P
const FX = RK.FX
const R = RK.R
const V = RK.V
const SD = RK.SD
const J = preload("../jetpack.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 48.6
const TB := 14.0                    # both doors go
const RZ := 3.24                    # roof
const FL := 0.06
const LZ := Vector2(-7.0, 21.6)     # hover for the jetpack drop
const OPEN := [["shut", 0.0], ["b1", TB + 0.05], ["b2", TB + 2.5], ["b3", TB + 3.3], ["b4", TB + 5.7], ["b5", TB + 6.4]]
const CELLS := {"b1": ["MS", "MC", "EC"], "b2": ["MS", "MC", "EC", "ES", "EN"], "b3": ["MS", "MC", "EC", "ES", "EN", "MN", "WC"], "b4": ["MS", "MC", "EC", "ES", "EN", "MN", "WC", "WS"], "b5": ["MS", "MC", "EC", "ES", "EN", "MN", "WC", "WS", "WN"]}

static func info() -> Dictionary:
	var l := {}
	for q: Array in OPEN:
		l[q[0]] = lamps(q[0])
	return {"title": "Dropship: compound raid, one man taken alive", "len": LEN, "grade": "night", "states": OPEN.map(func(q): return q[0]), "paint": C.paint(""), "lamps": l, "views": [
		{"name": "side", "k": 4.0, "w": 1920, "h": 1080, "bake": [3200, 2000, 1500, 900]}, {"name": "close", "k": 6.5, "w": 1920, "h": 1080, "bake": [3800, 2600, 1750, 1070]}]}
static func lamps(st: String) -> Array:
	var a := C.lamps("shut")
	var o := a.slice(0, 3)
	var c: Array = CELLS.get(st, [])
	for i in 3:
		if not c.has(["WS", "MS", "ES"][i]):
			o.append(a[3 + i])
	var b := C.lamps("open").slice(3)
	for i in 7:
		var k: String = ["WN", "MN", "MS", "ES", "MC", "EN", "WS"][i]
		if c.has(k):
			var q: Dictionary = (b[i] as Dictionary).duplicate(true)
			if k == "MC":
				q.room[0] = -13.84 if c.has("WC") else -7.92
			o.append(q)
	return o
static func bake(S: Array, T: Dictionary, st: String) -> void:
	C.yard(S, T, "nogate")
	if st == "shut":
		C.house(S, T, 0.0)
	else:
		house(S, T, CELLS[st])
static func house(S: Array, T: Dictionary, op: Array) -> void:
	var H: float = C.H
	var cx := [C.HX0, -8.0, -1.0, C.HX1]
	var ry := [C.HY0, -4.4, -2.8, C.HY1]
	var cut := func(a: String, b := "") -> float: return 1.05 if op.has(a) and (b == "" or op.has(b)) else H
	P.slab(S, T, C.HX0, C.HX1, C.HY0, C.HY1, 0.05, 0.12, P.CON, 0.0)
	var o := {"rb": P.ROOM, "old": 0.8}
	P.wall(S, T, Vector2(C.HX0, C.HY0), Vector2(C.HX1, C.HY0), H, 0.32, P.MUD, [C.w(2.4, 1.1, 1.0), C.w(9.0, 1.1), C.w(15.6, 1.1, 1.0)], o)
	P.wall(S, T, Vector2(C.HX0, C.HY1), Vector2(C.HX0, C.HY0), H, 0.32, P.MUD, [C.w(1.8, 1.1), C.w(8.6, 1.1)], o)
	P.wall(S, T, Vector2(6, -10), Vector2(6, -4.4), H, 0.32, P.MUD, [C.w(2.2, 1.1, 1.0)], o.merged({"cut": cut.call("EN")}))
	P.wall(S, T, Vector2(6, -4.4), Vector2(6, -2.8), H, 0.32, P.MUD, [], o.merged({"cut": cut.call("EC")}))
	P.wall(S, T, Vector2(6, -2.8), Vector2(6, 2), H, 0.32, P.MUD, [C.w(2.0, 1.1, 1.0)], o.merged({"cut": cut.call("ES")}))
	P.wall(S, T, Vector2(6, 2), Vector2(-1, 2), H, 0.32, P.MUD, [C.w(1.6, 1.2, 1.0), C.w(4.2, 1.2, 1.0)], o.merged({"cut": cut.call("ES")}))
	P.wall(S, T, Vector2(-1, 2), Vector2(-8, 2), H, 0.32, P.MUD, [C.d(2.0, 1.3, 0.0, 1.0, true, P.MT), C.w(4.6, 1.1)], o.merged({"cut": cut.call("MS")}))
	P.wall(S, T, Vector2(-8, 2), Vector2(-14, 2), H, 0.32, P.MUD, [C.w(1.8, 1.3, 1.0)], o.merged({"cut": cut.call("WS")}))
	var i := {"rb": P.ROOM2, "old": 0.35}
	for n in 3:
		var c: String = "WME"[n]
		var a: float = cx[n]
		var b: float = cx[n + 1]
		P.wall(S, T, Vector2(a, -4.4), Vector2(b, -4.4), H, 0.16, P.ROOM2, [[C.d(2.4, 1.0, 1.3 if op.has("WN") else 0.0, -1.0), C.d(3.2, 1.0, 1.7 if op.has("MN") else 0.0, -1.0), C.d(3.2, 1.0, 1.5 if op.has("EN") else 0.0, -1.0)][n]], i.merged({"cut": cut.call(c + "C", c + "N") if op.has(c + "C") else H}))
		P.wall(S, T, Vector2(a, -2.8), Vector2(b, -2.8), H, 0.16, P.ROOM2, [[C.d(3.4, 1.0, 1.5 if op.has("WS") else 0.0), C.d(2.6, 1.4, 0, 1, true), C.d(3.0, 1.0, 1.4 if op.has("ES") else 0.0)][n]], i.merged({"cut": cut.call(c + "S", c + "C") if op.has(c + "S") else H}))
	var j := {"rb": P.ROOM, "old": 0.35}
	for n in 2:
		var x: float = cx[n + 1]
		var a: String = "WME"[n]
		var b: String = "WME"[n + 1]
		P.wall(S, T, Vector2(x, -9.84), Vector2(x, -4.48), H, 0.16, P.ROOM, [], j.merged({"cut": cut.call(a + "N", b + "N")}))
		P.wall(S, T, Vector2(x, -2.72), Vector2(x, 1.84), H, 0.16, P.ROOM, [], j.merged({"cut": cut.call(a + "S", b + "S")}))
	C.rooms(S, T)
	var z := H + 0.12
	var pc := {"z": H + 0.1, "cope": true, "old": 0.4}
	for n in 3:
		for r in 3:
			var k: String = "WME"[n] + "NCS"[r]
			if op.has(k):
				continue
			var x0: float = cx[n] - (0.16 if n == 0 else 0.0)
			var x1: float = cx[n + 1] + (0.16 if n == 2 else 0.0)
			var y0: float = ry[r] - (0.16 if r == 0 else 0.0)
			var y1: float = ry[r + 1] + (0.16 if r == 2 else 0.0)
			P.slab(S, T, x0, x1, y0, y1, z, 0.14, P.MUD2, 0.0, 1.6)
			if r == 0:
				P.wall(S, T, Vector2(cx[n], -10), Vector2(cx[n + 1], -10), 0.62, 0.28, P.MUD, [], pc)
			if r == 2:
				P.wall(S, T, Vector2(cx[n + 1], 2), Vector2(cx[n], 2), 0.62, 0.28, P.MUD, [], pc)
			if n == 0:
				P.wall(S, T, Vector2(-14, ry[r + 1]), Vector2(-14, ry[r]), 0.62, 0.28, P.MUD, [], pc)
			if n == 2:
				P.wall(S, T, Vector2(6, ry[r]), Vector2(6, ry[r + 1]), 0.62, 0.28, P.MUD, [], pc)
	C.on_roof(S, T, op)

static func look(t: float) -> Array:
	for i in range(OPEN.size() - 1, 0, -1):
		var a: float = OPEN[i][1]
		if t >= a:
			return [OPEN[i - 1][0], OPEN[i][0], clampf((t - a) / (0.16 if i == 1 else 0.45), 0.0, 1.0)]
	return ["shut", "shut", 0.0]
static func cam(t: float, v: String) -> Vector3:
	var a := t - TB
	var sh := Vector3(0, 0, 0.12) * exp(-a * 7.0) * sin(a * 44.0) if a > 0.0 and a < 0.7 else Vector3.ZERO
	a = t - 28.0
	sh += Vector3(0, 0, 0.2) * exp(-a * 6.0) * sin(a * 44.0) if a > 0.0 and a < 0.8 else Vector3.ZERO
	var c := RK.Q.ch([[0.0, 6.0, 15.0, 4.0], [5.0, 3.0, 13.0, 3.0], [9.0, 2.0, 2.0, 3.0], [13.0, -1.0, 0.0, 2.0], [22.5, -2.0, 0.0, 1.0], [28.0, 0.0, 9.0, 1.0], [32.6, 4.0, 15.0, 2.0], [38.0, 2.0, 16.5, 1.0], [43.6, 3.0, 17.0, 1.0], [LEN, 9.0, 18.0, 5.0]] if v == "side"
		else [[0.0, 6.0, 20.0, 3.5], [6.6, 9.0, 18.0, 1.5], [8.0, 7.0, 12.0, 1.0], [10.4, 1.6, -4.0, 4.0], [13.0, -0.5, -1.0, 2.0], [17.6, -3.0, -2.6, 1.0], [20.0, -7.6, -4.0, 1.0], [25.4, -7.0, -3.0, 1.0], [29.0, 0.0, 8.0, 1.0], [32.0, 5.0, 14.0, 1.0], [36.5, 12.0, 21.0, 1.5], [LEN, 18.0, 23.0, 5.0]], t)
	return Vector3(c[0], c[1], c[2]) + sh

# ================================================================ the ship
const RAMP2 := 0.70
const HANG := Vector2(2.0, -25.3)
const PADC := Vector3(30.0, 25.0, 0.0)
const T_ON := 9.2
const T_OFF := 12.6
const TD := 32.6
const UP := 45.2
static func hangz() -> float: return RZ + 0.74 - (SD.HB + 0.03 + sin(SD.door_ang(1.0, RAMP2)) * 7.73)
static func base(t: float) -> Dictionary:
	var z := hangz()
	if t < 20.0:
		var A := FX.path("raid_a", [[0.0, 26.0, 24.0, 8.4, 180], [0.9, 9.0, 22.6, 6.6, 180], [1.7, -2.4, 21.8, 5.5, 180], [2.4, LZ.x, LZ.y, 5.2, 180], [4.8, LZ.x, LZ.y, 5.2, 180], [6.0, -8.0, 13.0, 8.4, 204], [7.3, -4.5, -5.0, 11.0, 246], [8.4, 0.8, -20.0, 7.0, 268], [T_ON, HANG.x, HANG.y, z, 270],
			[T_OFF, HANG.x, HANG.y, z, 270], [14.0, 2.6, -30.0, 6.6, 274], [15.6, 8.0, -44.0, 13.0, 296], [17.6, 26.0, -66.0, 17.0, 320], [20.0, 70.0, -90.0, 18.0, 330]], 20.0, {"in": true, "out": true, "bob": 0.35})
		return FX.fly(A, t, {"gear": 0.0, "wake": 0.0 if t < TB else 1.0, "dim": 0.75, "door": RK.ss(1.0, 2.0, t) * (1.0 - RK.ss(12.9, 14.0, t)), "ramp": RAMP2 * RK.ss(8.0, 9.1, t) * (1.0 - RK.ss(12.3, 12.9, t))})
	if t < UP:
		var A := FX.path("raid_b", [[21.0, 118.0, 6.0, 20.0, 186], [24.0, 64.0, 14.0, 14.0, 186], [25.6, 42.0, 19.0, 11.0, 184], [27.0, 32.0, 23.0, 9.6, 182], [28.6, 30.4, 24.0, 9.2, 200], [30.6, 30.0, 25.0, 6.0, 330], [31.6, 30.0, 25.0, 2.8, 360], [TD, PADC.x, PADC.y, 0.0, 360]], LEN, {"in": true, "touch": [TD, 1.0]})
		var s := FX.fly(A, t)
		var a := t - TD
		var idle := RK.ss(0.1, 1.0, a) * (1.0 - RK.ss(UP - 1.0, UP, t))
		s["plumes"] = (s.plumes as Array).map(func(x): return lerpf(x, 0.26, idle))
		s.merge({"spot": Transform3D(Basis.IDENTITY, PADC), "wake": 1.0, "dim": 0.9, "gear": RK.ss(-3.0, -1.4, a), "door": RK.ss(-1.7, -0.7, a), "ramp": RK.ss(-0.4, 0.8, a) * (1.0 - RK.ss(UP - 0.3, UP + 1.0, t)), "missiles": RK.ss(25.4, 26.3, t) * (1.0 - RK.ss(28.2, 29.4, t))}, true)
		return s
	var u := t - UP
	var A := FX.path("raid_c", [[UP - 0.2, PADC.x, PADC.y, 0.0, 0], [UP + 0.6, PADC.x, PADC.y, 0.4, 0], [UP + 1.8, PADC.x + 1.0, PADC.y, 5.0, 2], [UP + 3.4, PADC.x + 12.0, PADC.y - 1.0, 10.0, 4]], LEN + 3.0, {"out": true})
	return FX.fly(A, t, {"spot": Transform3D(Basis.IDENTITY, PADC), "wake": 1.0, "dim": 0.9, "gear": 1.0 - RK.ss(0.8, 2.2, u), "door": 1.0 - RK.ss(0.7, 1.9, u), "ramp": 1.0 - RK.ss(UP - 0.3, UP + 1.0, t)})
const TRUCK2 := Vector3(-13.5, 25.6, 0.0)
static var W := {}
static func st(t: float) -> Dictionary: return RK.armed(W, t)

# ================================================================ enemy trucks
static func truck(i: int, t: float) -> Transform3D:
	if i == 0:
		var x := -9.0 - 13.0 * maxf(0.0, W.hit - t)
		var a: float = t - float(W.hit)
		if a <= 0.0:
			return Transform3D(Basis(Z, 0.02 * sin(t * 2.0)), Vector3(x, 23.6, 0.03 * absf(sin(t * 9.0))))
		var tf := 0.95      # thrown up by its nose, comes down on its side
		var u := minf(a, tf)
		var k := u / tf
		return Transform3D(Basis(Z, 0.9 * k) * Basis(Vector3(1, 0, 0), -1.52 * RK.ss(0.0, 1.0, k)) * Basis(Vector3(0, 1, 0), -0.5 * sin(PI * k)), Vector3(x + 5.5 * k + 0.7 * (1.0 - exp(-4.0 * maxf(0.0, a - tf))), 23.6 - 1.2 * k, 4.66 * u - 4.905 * u * u + 0.86 * RK.ss(0.3, 1.0, k)))
	var T := 28.6
	var d := maxf(0.0, T - t)
	var x := 12.0 * maxf(0.0, d - 0.8) + (12.0 * d * d / 3.2 if d < 1.6 else 12.0 * 0.8)
	var y := RK.ss(1.8, 0.0, d)
	return Transform3D(Basis(Z, 0.75 * y) * Basis(Vector3(0, 1, 0), 0.05 * RK.ss(1.6, 0.8, d) * RK.ss(-0.35, 0.0, d if t < T else T - t)), Vector3(TRUCK2.x - x, TRUCK2.y, 0))

# ================================================================ who does what
static var acts: Array = []
static var men: Array = []
static var rs: Array = []
static var boss := {}
static var K2
static func setup() -> void:
	if not W.is_empty():
		return
	W = {"base": base, "g": {}, "shots": [], "fly": [], "hit": 28.0}
	W.merge(RK.arm(base, LEN, {"rear_l": [[33.2, 5, Vector3(-9.0, 24.6, 0.3), Vector3(-12.6, 25.0, 0.8)], [34.6, 5, Vector3(-12.4, 24.8, 1.0), Vector3(-15.0, 24.2, 0.8)], [36.5, 5, Vector3(-20.0, 24.6, 0.4), Vector3(-17.0, 24.0, 0.9)], [38.6, 5, Vector3(-19.0, 24.0, 0.4), Vector3(-16.0, 23.4, 0.9)], [40.0, 5, Vector3(-17.0, 24.4, 0.4), Vector3(-15.6, 23.8, 1.0)], [41.3, 5, Vector3(-15.0, 22.4, 0.4), Vector3(-13.0, 21.8, 1.0)], [43.1, 5, Vector3(-17.0, 23.0, 0.4), Vector3(-14.4, 22.8, 1.0)], [44.4, 5, Vector3(-19.0, 25.0, 0.5), Vector3(-14.0, 24.0, 0.9)]],
		"rear_r": [[33.9, 5, Vector3(-10.0, 27.4, 0.2), Vector3(-14.0, 26.6, 0.9)], [35.6, 5, Vector3(-14.6, 27.6, 0.8), Vector3(-12.0, 26.2, 0.9)], [37.6, 5, Vector3(-19.0, 26.4, 0.4), Vector3(-17.4, 27.0, 0.9)], [42.4, 6, Vector3(-18.0, 27.0, 0.5), Vector3(-16.2, 27.4, 1.0)]]},
		[[26.75, "belly_l", 1, Vector3(-9.6, 23.6, 0.6), 1.15]], {"chin": [[0.0, Vector2(0.0, -0.3)], [1.6, Vector2(-0.6, -0.3)], [25.0, Vector2(0.0, -0.2)], [29.0, Vector2(0.2, -0.2)]], "rear_l": [[1.0, Vector2(-PI + 0.25, -0.3)], [29.5, Vector2(-PI + 0.1, -0.05)]], "rear_r": [[1.0, Vector2(PI - 0.25, -0.3)], [29.5, Vector2(PI - 0.1, -0.05)]]}), true)
	W["hit"] = W.fly[0][5]
	# ---------------------------------------------------------------- men: [at, heading, z, script, end, velocity]
	men = [
		RK.man({"at": Vector2(-18.8, 11.8), "h": 1.6, "z": 3.9, "end": 7.12, "vel": Vector3(-1.4, -0.7, 0.2)}),
		RK.man({"at": Vector2(-5.4, 0.6), "h": 1.4, "z": RZ, "end": 7.30, "vel": Vector3(-0.9, -1.3, 0.2)}),
		RK.man({"at": Vector2(6.0, 8.4), "h": 2.6, "do": [["walk", [Vector2(3.6, 7.6)]], ["face", 1.2]], "t": 2.0, "end": 9.02, "vel": Vector3(-1.2, -1.0, 0.2)}),
		RK.man({"at": Vector2(-1.0, 5.4), "h": 0.4, "t": 8.6, "do": [["aim", Vector3(9, 13, 1.2)]], "end": 9.30, "vel": Vector3(-1.5, -0.9, 0.2)}),
		RK.man({"at": Vector2(-6.4, -1.9), "h": 1.2, "z": FL, "t": TB + 0.1, "do": [["aim", Vector3(-3.6, 1.8, 1.3)]], "end": TB + 0.86, "vel": Vector3(-1.4, -0.9, 0.2), "show": TB}),
		RK.man({"at": Vector2(-1.7, -1.7), "h": 2.0, "z": FL, "t": TB + 0.3, "do": [["aim", Vector3(-3.6, 1.8, 1.3)]], "end": TB + 1.66, "vel": Vector3(1.2, -1.1, 0.2), "show": TB}),
		RK.man({"at": Vector2(4.5, 0.9), "h": 3.6, "z": FL, "t": TB + 1.8, "do": [["aim", Vector3(2.5, -2.6, 1.2)]], "end": TB + 3.12, "vel": Vector3(1.0, 1.3, 0.2), "show": TB + 2.4}),
		RK.man({"at": Vector2(0.7, 1.0), "h": 4.6, "z": FL, "t": TB + 2.0, "do": [["aim", Vector3(2.5, -2.6, 1.2)]], "end": TB + 3.55, "vel": Vector3(-0.8, 1.4, 0.2), "show": TB + 2.4}),
		RK.man({"at": Vector2(1.6, -6.3), "h": 0.9, "z": FL, "t": TB + 2.8, "do": [["aim", Vector3(2.7, -4.4, 1.2)]], "end": TB + 4.12, "vel": Vector3(-0.8, -1.4, 0.2), "show": TB + 2.4}),
		RK.man({"at": Vector2(-3.0, -7.4), "h": 1.8, "z": FL, "t": TB + 3.0, "do": [["aim", Vector3(-4.3, -4.4, 1.2)]], "end": TB + 4.72, "vel": Vector3(0.6, -1.5, 0.2), "show": TB + 3.2}),
		RK.man({"at": Vector2(-11.9, 1.0), "h": 5.0, "z": FL, "t": TB + 5.4, "do": [["aim", Vector3(-10.1, -2.8, 1.2)]], "end": TB + 6.72, "vel": Vector3(-0.6, 1.4, 0.2), "show": TB + 5.5}),
		RK.man({"at": Vector2(-12.9, -8.4), "h": 1.0, "z": FL, "t": TB + 6.3, "do": [["aim", Vector3(-11.1, -4.4, 1.2)]], "end": TB + 7.62, "vel": Vector3(-0.8, -1.1, 0.2), "show": TB + 6.3})]
	var hop := [[Vector2(-14.6, 27.4), Vector2(-14.9, 27.0), 29.4], [Vector2(-15.4, 26.8), Vector2(-16.3, 26.6), 29.8], [Vector2(-14.0, 24.0), Vector2(-16.2, 23.4), 29.2]]      # men off the second truck, behind it
	for i in 3:
		var tg := [Vector3(10.6, 16.0, 1.2), Vector3(12.0, 20.0, 1.3), Vector3(9.0, 14.6, 1.2)]
		men.append(RK.man({"at": hop[i][0], "h": 0.0, "t": hop[i][2], "do": [["run", [hop[i][1]], {"v": 3.0}], ["fire", 4, tg[i]], ["wait", 0.5], ["fire", 4, tg[(i + 1) % 3]], ["wait", 0.4], ["fire", 4, tg[(i + 2) % 3]]], "end": [35.0, 35.95, 32.2][i], "vel": Vector3(-1.8, 0.6 - 0.5 * i, 0.4), "show": hop[i][2]}))
	men.append(RK.man({"at": Vector2(TRUCK2.x - 1.5, TRUCK2.y - 1.4), "h": 0.75, "z": 1.13, "end": 34.0, "vel": Vector3(-0.5, 0.2, 0.2), "show": 34.0}))      # the gunner
	for i in 4:      # more of them on foot, down the road, as the last pair backs up
		var a: Vector2 = [Vector2(-27.0, 24.4), Vector2(-28.0, 22.6), Vector2(-29.0, 26.6), Vector2(-30.0, 24.0)][i]
		var b: Vector2 = [Vector2(-15.6, 23.8), Vector2(-13.0, 21.8), Vector2(-16.4, 27.4), Vector2(-14.6, 22.8)][i]
		men.append(RK.man({"at": a, "h": 0.0, "t": 36.0 + 0.7 * i, "do": [["run", [b], {"v": 4.6}], ["fire", 3, Vector3(12.0, 24.0 + i * 0.5, 1.3)], ["wait", 0.5], ["fire", 3, Vector3(13.4, 24.4, 1.4)], ["wait", 0.5], ["fire", 3, Vector3(14.0, 25.4, 1.6)]], "end": [40.2, 41.5, 42.6, 43.3][i], "vel": Vector3(-1.7, 0.4 - 0.3 * i, 0.3), "show": 36.0 + 0.7 * i}))
	# ---------------------------------------------------------------- the man they came for
	var way := [Vector2(-9.5, -6.7), Vector2(-10.7, -5.3), Vector2(-11.1, -4.4), Vector2(-10.3, -3.6), Vector2(-5.6, -3.6), Vector2(-4.7, -2.7), Vector2(-4.0, 0.4), Vector2(-3.65, 2.2), Vector2(-1.6, 5.2), Vector2(3.4, 7.4), Vector2(8.8, 9.8), Vector2(10.4, 13.4), Vector2(10.6, 17.2), Vector2(11.6, 23.4), Vector2(13.8, 25.0), Vector2(25.4, 25.0)]
	var T_TIE := TB + 8.8
	var T_GO := TB + 10.4
	var pose := func(t: float) -> Dictionary:
		var up := RK.ss(TB + 7.1, TB + 7.55, t)
		var ti := RK.ss(T_TIE + 0.2, T_TIE + 0.8, t)
		var a := V.stand().merged({"rifle": false}, true)
		if up > 0.0:
			a = RK.hands_up(t) if up >= 1.0 else V.full(R.mix(a, RK.hands_up(t), up))
		if ti > 0.0:
			a = RK.bound(t) if ti >= 1.0 else V.full(R.mix(RK.hands_up(t), RK.bound(t), ti))
		a["rifle"] = false
		return a
	boss = RK.man({"at": Vector2(-10.0, -8.3), "h": 1.7, "look": "boss", "idle": pose, "hands": true, "t": T_TIE, "do": [["face", 2.6], ["till", T_GO], ["run", way, {"v": 3.9}], ["face", 0.0]], "show": TB + 6.3})
	boss["hz"] = RK.on_ship(Transform3D(Basis.IDENTITY, PADC), 1.0, hz)
	# ---------------------------------------------------------------- gate team: down by jetpack
	K2 = RK.copy("drop_kit.gd")
	K2.bay_open = 1.0
	var rows: Array = []
	var land := [Vector2(9.6, 20.8), Vector2(8.6, 22.8), Vector2(10.8, 19.9), Vector2(7.9, 20.4), Vector2(11.2, 22.0), Vector2(9.9, 24.0)]
	for k in 6:
		var s := -1.0 if k % 2 else 1.0
		var hd: float = [-1.5, -1.4, -1.3, 2.9, 2.7, 0.3][k]
		rows.append({"rack": 5 - int(k / 2) + (6 if s > 0 else 0), "y": 0.62 * s, "off": 2.55 + 0.38 * k, "land": land[k], "H": hd, "hop": 0.6 + 0.08 * (k % 3), "free": 0.88 + 0.03 * (k % 3), "v2": 2.2, "h3": 0.92, "fist": float(k == 1 or k == 4), "pop": 0.62 + 0.10 * (k % 3), "side": 0.9 * s, "up": 1.0, "mv": [[0.40, 0.5, [land[k] + Vector2(0.3, -0.2)], hd, 0.0]], "seed": k * 1.7})
	K2.setup(rows, base)
	var g := func(k: int, more: Array) -> Dictionary:
		var b: Dictionary = K2.bots[k]
		return RK.unit({"o": k, "at": land[k] + Vector2(0.3, -0.2), "h": rows[k].H, "t": float(b.T) + 1.30, "hz": hz, "do": more})
	var A2 := func(i: int, z := 1.2) -> Vector3: return Vector3(men[i].at.x, men[i].at.y, float(men[i].get("z", 0.0)) + z)
	var deck := func(x: float, side: float) -> Array: return [Vector2(13.6, 25.0 + 0.5 * side), Vector2(20.6, 25.0 + 0.62 * side), Vector2(x, 25.0 + 0.72 * side)]
	var OUT := [Vector2(-4.6, -2.7), Vector2(-3.9, 0.4), Vector2(-3.65, 2.3)]
	var YARD := [Vector2(-1.6, 5.2), Vector2(3.4, 7.4), Vector2(8.8, 9.8), Vector2(10.4, 13.4), Vector2(10.6, 17.2), Vector2(11.4, 23.2)]
	acts = [
		g.call(0, [["run", [Vector2(9.7, 16.1)], {"v": 3.4, "hf": -1.6}], ["till", 7.7], ["walk", [Vector2(9.7, 13.6)], {"v": 2.3, "hf": 3.8, "hd": -2.0}], ["fire", 2, A2.call(2)], ["fire", 1, A2.call(2, 0.9)], ["run", [Vector2(7.9, 9.0), Vector2(2.6, 5.0), Vector2(-2.5, 2.95)], {"v": 4.5, "hf": PI, "lo": 1}],
			["till", TB + 0.22], ["walk", [Vector2(-3.3, 2.1), Vector2(-4.6, 1.1), Vector2(-5.9, 0.6)], {"v": 2.9, "hf": 3.9, "hd": 3.9, "fire": [[0.42, 2, A2.call(4)]]}], ["till", TB + 3.9], ["walk", [Vector2(-4.7, -1.8), Vector2(-4.5, -3.8), Vector2(-4.3, -4.7), Vector2(-2.6, -5.4)], {"v": 2.7, "hf": -1.9}], ["till", TB + 8.6], ["face", 1.9], ["till", T_GO + 3.7], ["run", [Vector2(-4.3, -4.4), Vector2(-4.6, -3.2)] + OUT + YARD + deck.call(24.0, -1.0), {"v": 4.0, "hf": PI}]]),
		g.call(1, [["run", [Vector2(11.4, 16.6)], {"v": 3.4, "hf": -1.6}], ["till", 7.75], ["walk", [Vector2(11.4, 13.9)], {"v": 2.3, "hf": 3.75, "hd": -2.2}], ["fire", 3, A2.call(3)], ["till", 9.5], ["run", [Vector2(8.8, 8.8), Vector2(3.4, 5.0), Vector2(-0.8, 2.95)], {"v": 4.3, "hf": PI, "lo": 1}],
			["till", TB + 2.1], ["walk", [Vector2(-3.4, 2.0), Vector2(-4.4, -1.6), Vector2(-4.9, -3.2), Vector2(-6.2, -3.65), Vector2(-8.9, -3.7)], {"v": 3.7, "hf": 2.2}], ["till", TB + 6.0], ["walk", [Vector2(-10.1, -2.7), Vector2(-9.2, -1.8)], {"v": 2.4, "hf": 2.4, "hd": 2.2, "fire": [[0.52, 2, A2.call(10)]]}], ["till", TB + 9.0], ["face", -1.6], ["till", T_GO + 3.4], ["run", [Vector2(-10.1, -2.8), Vector2(-9.0, -3.6), Vector2(-5.6, -3.6)] + OUT + YARD + deck.call(23.1, 1.0), {"v": 4.0, "hf": PI}]]),
		g.call(2, [["till", 7.0], ["run", [Vector2(10.3, 18.0)], {"v": 3.6}], ["till", 8.5], ["run", [Vector2(10.4, 13.0), Vector2(7.0, 8.0), Vector2(0.4, 4.9), Vector2(-4.85, 3.0)], {"v": 4.6, "hf": 0.0, "lo": 1}],
			["till", TB + 1.0], ["walk", [Vector2(-3.9, 2.1), Vector2(-2.9, 0.9), Vector2(-2.2, -0.1)], {"v": 2.8, "hf": -1.3, "hd": -1.2, "fire": [[0.46, 2, A2.call(5)]]}], ["till", TB + 4.6], ["walk", [Vector2(-4.4, -1.7), Vector2(-4.9, -3.2), Vector2(-6.2, -3.6), Vector2(-9.0, -3.6)], {"v": 3.6, "hf": PI}], ["till", TB + 7.5], ["walk", [Vector2(-11.1, -4.4), Vector2(-12.4, -5.2)], {"v": 2.8, "hf": -1.0}], ["till", T_GO + 1.05], ["run", [Vector2(-11.1, -4.5), Vector2(-10.2, -3.6), Vector2(-5.6, -3.6)] + OUT + YARD + deck.call(24.8, -1.0), {"v": 3.9, "hf": PI}]]),
		g.call(3, [["face", 3.4], ["till", 6.75], ["fire", 3, A2.call(0)], ["till", 8.75], ["run", [Vector2(10.4, 16.8), Vector2(10.4, 12.6), Vector2(7.4, 8.2), Vector2(2.0, 4.6), Vector2(-1.65, 2.95)], {"v": 4.7, "hf": PI, "lo": 1}],
			["till", TB + 1.95], ["walk", [Vector2(-3.4, 2.0), Vector2(-4.4, -1.4), Vector2(-4.9, -3.2), Vector2(-6.2, -3.6), Vector2(-12.0, -3.6)], {"v": 3.6, "hf": -0.6}], ["till", TB + 6.55], ["walk", [Vector2(-11.1, -4.4), Vector2(-9.8, -5.5)], {"v": 2.5, "hf": -2.4, "hd": -2.2, "fire": [[0.78, 3, A2.call(11)]]}], ["till", TB + 8.0], ["walk", [Vector2(-9.15, -7.6)], {"v": 2.4, "hf": -2.6}], ["till", T_GO + 0.27], ["run", [Vector2(-9.2, -6.9)] + way.slice(1, 15) + [Vector2(24.4, 25.3)], {"v": 3.9, "hf": 0.0}]]),
		g.call(4, [["face", 4.0], ["till", 6.92], ["fire", 3, A2.call(1)], ["till", 9.15], ["run", [Vector2(10.5, 17.0), Vector2(10.5, 12.8), Vector2(6.6, 7.6), Vector2(-0.6, 5.4), Vector2(-5.8, 3.0)], {"v": 5.0, "hf": 0.0, "lo": 1}],
			["till", TB + 1.45], ["walk", [Vector2(-3.8, 2.0), Vector2(-4.4, -1.6), Vector2(-4.4, -3.5)], {"v": 3.8, "hf": -1.6}], ["walk", [Vector2(-4.3, -4.6), Vector2(-6.3, -5.4)], {"v": 2.6, "hf": -1.0, "hd": -1.2, "fire": [[0.40, 3, A2.call(9)]]}], ["till", T_GO + 3.0], ["run", [Vector2(-4.4, -4.5), Vector2(-4.6, -3.2)] + OUT + YARD + deck.call(24.0, 1.0), {"v": 4.0, "hf": PI}]]),
		g.call(5, [["face", 0.3], ["till", 9.75], ["run", [Vector2(10.6, 17.2), Vector2(10.6, 12.8), Vector2(8.0, 8.4), Vector2(1.4, 4.6)], {"v": 4.6, "hf": 1.0, "kn": 1.0}], ["till", TB + 9.4], ["run", [Vector2(5.6, 7.2), Vector2(9.0, 10.4), Vector2(11.4, 14.0), Vector2(13.0, 17.0), Vector2(13.8, 20.4)], {"v": 3.9, "to": Vector2(-10, 24)}], ["till", 29.4], ["fire", 3, Vector3(-15.0, 27.0, 1.1)], ["wait", 0.6], ["fire", 3, Vector3(-16.4, 23.6, 1.0)], ["wait", 0.7], ["fire", 3, Vector3(-15.0, 26.6, 1.0)], ["till", RK.gotime(Vector2(13.8, 20.4), [Vector2(12.6, 24.0), Vector2(13.6, 25.5)], 4.2, 36.5)], ["run", [Vector2(12.6, 24.0)] + deck.call(25.8, 1.0), {"v": 4.2, "hf": PI}]])]
	# ---------------------------------------------------------------- roof team: down the ramp, hatch
	var X := Transform3D(Basis(Z, -PI / 2.0), Vector3(HANG.x, HANG.y, hangz()))
	var hr := RK.on_ship(X, RAMP2, RK.flat(RZ))
	var w := func(x: float, y: float) -> Vector2:
		var q := X * Vector3(x, y, 0)
		return Vector2(q.x, q.y)
	var spot := [Vector2(4.05, -3.3), Vector2(4.0, -4.3), Vector2(3.1, -2.6), Vector2(3.0, -4.6), Vector2(0.7, -1.3), Vector2(4.8, -1.2)]
	var fc := [0.0, 0.2, 0.2, 0.0, 1.6, 1.2]
	for k in 6:
		var s := 1.0 if k % 2 else -1.0      # ship's y: + comes out on the left of the picture
		var n := int(k / 2)
		var u := {"o": 6 + k, "at": w.call(-9.5 + 1.25 * n, s * 0.62), "h": PI / 2.0, "t": 8.55 + 0.34 * n + 0.15 * (k % 2), "w0": false, "hz": hr, "ride": {"X": func(t: float) -> Transform3D: return base(t).X, "X0": X, "till": 10.9 + 0.5 * n + 0.15 * (k % 2)}}
		var do := [["run", [w.call(-13.0, s * 0.66), w.call(-16.4, s * 0.74), w.call(-17.3, s * 0.8)] + ([Vector2(1.9, -3.4), Vector2(2.6, -1.3)] if k == 5 else []) + [spot[k]], {"v": 3.5, "hf": fc[k], "lo": 1 if k < 4 else 0, "kn": 1.0 if k > 3 else 0.0}]]
		var home := [Vector2(-4.2, -3.6)] + OUT
		if k < 4:
			var fl := RK.flat(FL)
			do += [["till", TB + [0.30, 1.0, 1.75, 2.5][k]], ["jump", Vector2(4.72, -3.6), RZ, FL, {"hf": PI, "hz": hz, "hop": 0.22}]]
			do += [[["walk", [Vector2(3.3, -3.55)], {"v": 2.4, "hf": 1.7}], ["till", TB + 2.55], ["walk", [Vector2(2.5, -2.7), Vector2(3.6, -1.9)], {"v": 2.5, "hf": 1.2, "hd": 1.1, "fire": [[0.34, 2, A2.call(6)]]}], ["till", TB + 9.2], ["run", [Vector2(2.5, -2.8), Vector2(1.6, -3.6)] + home + [Vector2(-0.6, 5.6), Vector2(4.6, 7.4), Vector2(8.6, 10.6), Vector2(9.3, 13.9)], {"v": 4.2, "hf": 2.4}], ["till", 29.0], ["run", [Vector2(9.6, 18.0), Vector2(9.6, 22.9)], {"v": 4.2, "to": Vector2(-12, 25), "kn": 1.0}]],
				[["walk", [Vector2(2.2, -3.65)], {"v": 2.6, "hf": 1.4}], ["till", TB + 2.98], ["walk", [Vector2(2.5, -2.7), Vector2(1.2, -1.7)], {"v": 2.5, "hf": 1.9, "hd": 1.9, "fire": [[0.32, 2, A2.call(7)]]}], ["till", TB + 9.8], ["run", [Vector2(2.4, -2.8), Vector2(1.4, -3.6)] + home + [Vector2(0.4, 4.6), Vector2(5.4, 6.4), Vector2(10.0, 10.0), Vector2(11.9, 13.9)], {"v": 4.2, "hf": 2.4}], ["till", 29.3], ["run", [Vector2(11.4, 18.0), Vector2(10.8, 24.0), Vector2(10.0, 26.8)], {"v": 4.4, "to": Vector2(-12, 25)}]],
				[["walk", [Vector2(3.5, -3.65)], {"v": 2.4, "hf": -1.9}], ["till", TB + 3.55], ["walk", [Vector2(2.7, -4.5), Vector2(4.0, -5.4)], {"v": 2.5, "hf": -2.4, "hd": -2.2, "fire": [[0.36, 2, A2.call(8)]]}], ["till", TB + 10.2], ["run", [Vector2(2.7, -4.4), Vector2(1.8, -3.6)] + home + [Vector2(-1.6, 6.8), Vector2(3.6, 8.9), Vector2(7.6, 12.0), Vector2(8.7, 17.4)], {"v": 4.2, "to": Vector2(-12, 25), "kn": 1.0}]],
				[["walk", [Vector2(3.4, -3.6)], {"v": 2.4, "hf": -1.9}], ["till", TB + 4.25], ["walk", [Vector2(2.7, -4.5), Vector2(1.3, -5.0)], {"v": 2.5, "hf": -1.2, "hd": -1.4}], ["till", TB + 10.8], ["run", [Vector2(2.6, -4.4), Vector2(1.4, -3.6)] + home + [Vector2(-0.4, 4.2), Vector2(5.0, 5.8), Vector2(9.6, 9.4), Vector2(12.4, 13.2), Vector2(12.7, 17.0)], {"v": 4.2, "to": Vector2(-12, 25), "kn": 1.0}]]][k]
			do += [["till", [30.6, 31.1, 30.1, 30.4][k]], ["fire", 3, [Vector3(-14.8, 26.4, 1.1), Vector3(-16.0, 23.4, 1.0), Vector3(-14.2, 25.8, 1.2), Vector3(-15.0, 27.0, 1.0)][k]], ["wait", 0.55], ["fire", 3, Vector3(-15.2, 26.0, 1.0)], ["wait", 0.9 + 0.2 * k], ["fire", 3, Vector3(-16.0, 24.4, 1.0)]]
			if k < 2:      # the last two back up the ramp, rifles on the road
				do += [["till", 37.4 + 0.2 * k], ["fire", 3, Vector3(-15.4, 26.0, 1.0)], ["till", 39.35 + 0.1 * k], ["walk", [Vector2(13.6, 25.0 + (0.62 if k else -0.62)), Vector2(17.2, 25.0 + (0.62 if k else -0.62))], {"v": 2.6, "hd": PI, "fire": [[0.5, 3, Vector3(-15.6, 23.8, 1.1)], [1.8, 3, Vector3(-13.2, 21.9, 1.1)], [2.9, 3, Vector3(-16.3, 27.3, 1.1)]]}], ["run", [Vector2(20.4, 25.0 + (0.62 if k else -0.62)), Vector2(21.0 if k else 21.9, 25.0 + (0.72 if k else -0.72))], {"v": 4.0, "hf": PI}]]
			else:
				var q: Vector2 = [Vector2(8.7, 17.4), Vector2(12.7, 17.0)][k - 2]
				var v2: Array = [Vector2(10.6, 21.4), Vector2(12.0, 24.0)] if k == 2 else [Vector2(13.0, 23.4)]
				var sd := -1.0 if k == 2 else 1.0
				do += [["till", RK.gotime(q, v2 + [Vector2(13.6, 25.0 + 0.5 * sd)], 4.2, 35.8 + 0.05 * k)], ["run", v2 + deck.call(23.0 if k == 2 else 22.1, sd), {"v": 4.2, "hf": PI}]]
		else:      # two hold the roof until the hatch team is down, then drop off the front edge and hold the yard
			var x: float = [0.8, 4.6][k - 4]
			var post: Vector2 = [Vector2(-8.6, 5.6), Vector2(8.9, 5.0)][k - 4]
			var gp: Vector2 = [Vector2(12.2, 16.0), Vector2(9.0, 15.9)][k - 4]
			do += [["till", TB + 0.75 + 0.3 * (k - 4)], ["run", [Vector2(x, 1.5)], {"v": 3.0, "hf": PI / 2.0}], ["jump", Vector2(x, 3.4), RZ, 0.0, {"hop": 0.75, "hz": RK.flat(0.0), "hf": PI / 2.0}], ["run", [post], {"v": 3.8, "hf": [2.4, 0.9][k - 4], "kn": 1.0}], ["till", 23.6 + 0.4 * (k - 4)],
				["run", ([Vector2(-4.0, 7.2), Vector2(3.0, 8.8), Vector2(9.6, 11.6)] if k == 4 else [Vector2(9.0, 10.0)]) + [gp], {"v": 4.4, "to": Vector2(-12, 24)}], ["till", 27.0 + 0.2 * (k - 4)], ["fire", 3, Vector3(-19.0, 23.6, 1.6)], ["till", 29.6], ["fire", 3, Vector3(-14.6, 26.0, 1.4)], ["wait", 0.8], ["fire", 3, Vector3(-15.4, 26.6, 1.0)]]
			var sd := -1.0 if k == 5 else 1.0
			var v2: Array = [Vector2(12.4, 22.6)] if k == 4 else [Vector2(10.0, 20.4), Vector2(12.0, 23.8)]
			do += [["till", RK.gotime(gp, v2 + [Vector2(13.6, 25.0 + 0.5 * sd)], 4.4, 34.9 + 0.2 * (k - 4))], ["run", v2 + deck.call(27.6, sd), {"v": 4.4, "hf": PI}]]
		u["do"] = do
		acts.append(RK.unit(u))
	for i in acts.size():
		var c: Dictionary = acts[i]
		c["hz2"] = RK.on_ship(Transform3D(Basis.IDENTITY, PADC), 1.0, hz)
		c["lv"] = (c.lv as Array) + [[32.4, c.hz2]]
		var r: Dictionary = c.get("ride", {})
		c["ride"] = r.merged({"X": func(t: float) -> Transform3D: return base(t).X, "X0": r.X0}) if r.has("X0") else {"X": func(t: float) -> Transform3D: return base(t).X, "X0": Transform3D(Basis.IDENTITY, PADC), "from": UP - 0.4}
	(acts[3] as Dictionary)["mod"] = func(p: Dictionary, t: float) -> Dictionary:      # his hand on the man
		var w2 := RK.ss(T_TIE - 0.1, T_TIE + 0.25, t)
		return RK.hold(p, bpose(t).root * Vector3(-0.12, 0.10, 1.32), w2) if w2 > 0.0 else p
	rs = RK.rounds(acts)
static func hz(p: Vector2, _f: bool) -> float: return FL if p.x > -14.0 and p.x < 6.0 and p.y > -10.0 and p.y < 2.0 else 0.0
static func bpose(t: float) -> Dictionary:
	var p := RK.fpose(boss, t)
	var X: Transform3D = p.root
	X.origin.z += float(boss.hz.call(Vector2(X.origin.x, X.origin.y), false))
	if t > UP - 0.4:
		X = (base(t).X as Transform3D) * Transform3D(Basis.IDENTITY, PADC).affine_inverse() * X
	p["root"] = X
	return p

static func rpose(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	if i < 6:
		var b: Dictionary = K2.bots[i]
		var th := float(b.T) + 1.30
		if t < th:
			return K2.rob(i, t)
	elif t > UP - 0.4:
		var X: Transform3D = (base(t).X as Transform3D) * Transform3D(Basis.IDENTITY, PADC).affine_inverse()
		var p := RK.pose(c, t)
		p["root"] = X * (p.root as Transform3D)
		return p
	return RK.pose(c, t)
static func poses(t: float) -> Array:
	var o: Array = []
	for i in 12:
		if t > (float(K2.bots[i].T) + 1.0 if i < 6 else 11.9):
			o.append(["%s%d" % ["g" if i < 6 else "r", i % 6], rpose(i, t)])
	if t > TB + 5.6:
		o.append(["boss", bpose(t)])
	return o

# ================================================================ one picture
static func frame(D, t: float) -> void:
	setup()
	var S: Array = D.E
	var T: Dictionary = D.T
	var s := st(t)
	if t < 17.0 or t > 23.6:
		D.ship(s, [0.0, RZ] if t < 16.0 else [0.0])
		if s.alt < 13.0:
			FX.downwash(S, T, t, base, Callable(), 0.7)
		if t > TD and t < TD + 2.5:
			FX.thump(S, T, base(TD), t - TD, 0.8)
	RK.draw_arms(S, T, W, t)
	for i in 12:
		if t < (1.0 if i < 6 else 7.6):
			continue
		var p := rpose(i, t)
		var z: float = (p.root as Transform3D).origin.z
		D.robot(p, [0.0, RZ] if i >= 6 and t < 15.0 else ([0.0, FL] if z < 0.5 else RK.planes(z)), {"load": ["breach", "frag"]} if i % 3 == 0 else {})
		if i < 6:
			var b: Dictionary = K2.bots[i]
			var X: Transform3D = K2.pack(i, t)
			var bu: float = K2.burn(b, t)
			D.pack(X, {"lit": 1.0})
			if bu > 0.02:
				J.flame(S, T, X, [bu, bu], J.down(X, 0.10), t)
	if t > 1.0 and t < 12.0:
		K2.fx(S, T, t)
	for f: Dictionary in men:
		RK.draw_man(D, f, t)
		RK.man_shots(S, T, f, t)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (V.at(f.fall, 0.0).pel as Vector3) + Vector3(0, 0, 0.45 + float(f.get("z", 0.0))), (f.vel as Vector3).normalized() * 0.4 + Vector3(0, 0, 0.3), d, 0.6, int(float(f.end) * 7.0) % 9)
	if t > float(boss.show):
		var p := bpose(t)
		D.man(p, [0.0, FL], "boss")
	RK.K.draw_rounds(S, T, t, rs, true)
	RK.K.steps(S, t, acts)
	# gate leaves pushed in by the first two
	for k: float in [-1.0, 1.0]:
		var a: float = RK.ss(7.2, 8.35, t) * 1.45 + RK.ss(26.0, 27.0, t) * 0.0
		D.mesh("leaf", func(P1): C.leaf(P1, T, Vector3.ZERO, 0.0), Transform3D(Basis(Z, (PI if k > 0.0 else 0.0) + k * a), Vector3(10.5 + k * 2.42, 15, 0)))
	# doors
	var d := t - TB
	if d >= 0.0:
		var L := Transform3D(Basis(Z, PI), Vector3(-3.0, 1.95, 0.05))
		D.mesh("fdoor", func(P1): P.b6(M.part(P1, 0), T, 0.0, 1.3, -0.03, 0.03, 0.0, 2.05, P.MT, 0.01), RK.thrown(L, Vector3(-0.3, -4.2, 0.9), Vector3(1.35, 0.25, 0.1), FL, d, 0.03), [FL])
		var h := Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(4.4, -3.0, RZ + 0.34))
		D.mesh("hatch", func(P1): P.b6(M.part(P1, 0), T, 0.0, 1.2, -0.035, 0.035, -1.2, 0.0, P.MT, 0.01), RK.thrown(h, Vector3(3.6, -2.2, 3.4), Vector3(0.9, 1.6, 0.2), 0.0, d, 0.04))
		RK.breach(S, T, Vector3(-3.65, 2.1, 1.1), Vector3(0.0, 0.8, 0.3).normalized(), d, 1.1)
		RK.breach(S, T, Vector3(5.0, -3.6, RZ + 0.35), Z, d, 0.9)
	# trucks
	for i in 2:
		var a := t - (22.6 if i == 0 else 23.6)
		if a < 0.0:
			continue
		var X := truck(i, t)
		var hit: bool = i == 0 and t > float(W.hit)
		D.mesh("tr%d" % int(hit), func(P1): P.pickup(P1, T, Vector3.ZERO, 0.0, true, P.BK if hit else P.DT), X)
		if not hit and (i == 0 or t < 34.0):      # gunner at the mount
			var g := {"at": Vector2.ZERO, "h": 0.0, "a0": 1.0, "b": [], "sd": 0.3 + i, "go": [], "hk": [[0.0, 0.0]], "aw": [[0.0, 1.0]]}
			var p := RK.alive(g, t)
			p["root"] = X * Transform3D(Basis.IDENTITY, Vector3(-2.05, 0, 1.13))
			D.man(p)
		if hit:
			var o := X.origin
			RK.blaze(S, o + Z * 0.5, t, 1.5, 3.0, RK.ss(0.1, 0.5, t - float(W.hit)))
			RK.column(S, o + Z * 1.0, t, 13.0, 1.3, 5.0, Vector3(1.4, -0.6, 0), 0.10, int(60 * RK.ss(0.0, 3.0, t - float(W.hit))))
		elif t < 28.7:
			FX.soft(M.part(S, 6), X * Vector3(-3.2, 0, 0.5), 1.3, Color(0.42, 0.38, 0.31, 0.22))
			for y: float in [-0.62, 0.62]:
				R.puff(M.part(S, 8), X * Vector3(2.5, y, 0.78), 0.24, Color(1.0, 0.9, 0.62, 0.8))
	for q: Dictionary in truck_fire(t):
		FX.streak(S, T, q.a, q.b, 0.04, Color(0.45, 1.0, 0.35, 0.9), Color(0.85, 1.0, 0.75))
static func truck_fire(t: float) -> Array:      # heavy guns of the trucks: over the wall at the roof and the gate
	var o: Array = []
	for i in 56:
		var n := i % 6
		var t0 := 25.0 + int(i / 6) * 0.95 + n * 0.11
		var d := t - t0
		var k := 0 if t0 < 27.6 else 1
		if d < 0.0 or d > 0.7 or (k == 1 and (t0 < 29.0 or t0 > 33.6)):
			continue
		var a := truck(k, t0) * Vector3(-0.9, 0, 2.45)
		var b := Vector3(9.5 + 3.0 * FX.hs(i, 1.0), 15.0 + 3.0 * FX.hs(i, 2.0), 2.4 + 1.8 * FX.hs(i, 3.0)) if k == 1 or i % 2 else Vector3(3.0, 0.0, 5.0 + FX.hs(i, 4.0))
		var x := (b - a).normalized()
		var far := a.distance_to(b) + 24.0
		if d * 95.0 < far:
			o.append({"a": a + x * 95.0 * d, "b": a + x * (95.0 * d + 2.2)})
	return o
