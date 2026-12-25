extends RefCounted
## Rooftop takedown, first light. The ship comes up beside a three-storey command post, turns its tail to the roof and holds the door level with the edge; twelve step off in two files. Roof guards down, stair door blown,
## then top to bottom: four clear each floor and hold its stairs while the rest go on down. The ship circles to the front and its nose gun stops everyone who runs out of the door.
const RK = preload("../raid_kit.gd")
const C = preload("../sites/post.gd")
const P = C.P
const FX = RK.FX
const R = RK.R
const V = RK.V
const SD = RK.SD
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 44.4
const TB := 10.2                     # stair door goes
const RZ := 9.70
const T3 := 15.4                     # first robot goes for the rooms: third, second, ground floor
const T2 := 23.3
const T1 := 31.1
const S2 := 23.2                    # third floor comes off, second floor comes off
const S1 := 30.9
const OPEN := [["shut", 0.0], ["door", TB + 0.02], ["third", 14.95], ["second", S2], ["hall", S1]]
const VW := [{"name": "side", "k": 3.4, "w": 1920, "h": 1080, "bake": [3000, 1900, 1900, 1080]}, {"name": "close", "k": 6.0, "w": 1920, "h": 1080, "bake": [3700, 2500, 1950, 1560]}]

static func info() -> Dictionary: return {"title": "Dropship: rooftop takedown, top to bottom", "len": LEN, "grade": "dawn", "states": OPEN.map(func(q): return q[0]), "paint": C.paint(""), "views": VW}
static func bake(S: Array, T: Dictionary, st: String) -> void:
	C.around(S, T)
	var top: int = {"third": 2, "second": 1, "hall": 0}.get(st, 3)
	for f in mini(3, top + 1):
		C.floor_(S, T, f, f == top)
	if top == 3:
		C.roof(S, T, st == "shut")
static func look(t: float) -> Array:
	for i in range(OPEN.size() - 1, 0, -1):
		var a: float = OPEN[i][1]
		if t >= a:
			return [OPEN[i - 1][0], OPEN[i][0], clampf((t - a) / (0.06 if i == 1 else 0.6), 0.0, 1.0)]
	return ["shut", "shut", 0.0]
static func cam(t: float, v: String) -> Vector3:
	var a := t - TB
	var sh := Vector3(0, 0, 0.10) * exp(-a * 7.0) * sin(a * 44.0) if a > 0.0 and a < 0.7 else Vector3.ZERO
	var c := RK.Q.ch([[0.0, -16.0, 8.0, 5.0], [4.6, -11.0, 0.0, 7.6], [9.0, -5.0, -1.0, 8.0], [14.5, -6.0, 0.0, 6.5], [22.0, -6.0, 0.5, 5.0], [29.0, -6.5, 2.0, 3.0], [LEN, -6.5, 3.5, 2.0]] if v == "side"
		else [[0.0, -18.0, 6.0, 5.0], [4.4, -14.0, -2.0, 9.4], [7.0, -5.0, -4.0, 9.7], [9.6, 4.0, -4.6, 9.7], [15.0, 5.0, -3.6, 8.0], [18.4, 1.6, -3.6, 6.6], [21.4, -4.6, -3.4, 6.6], [23.4, 4.6, -3.4, 4.0], [26.2, 1.4, -3.4, 3.4], [29.2, -4.6, -3.4, 3.4], [30.9, 4.4, -2.4, 1.2], [34.0, 0.4, -1.0, 0.8], [37.0, -3.0, 0.6, 0.4], [LEN, -2.6, 3.0, 0.4]], t)
	return Vector3(c[0], c[1], c[2]) + sh

# ================================================================ the ship
const T_ON := 4.9
const T_OFF := 9.0
static func edge() -> Vector3: return C.ship().origin
static func base(t: float) -> Dictionary:
	var e := edge()
	var A := FX.path("roof", [[0.0, -29.0, 40.0, 3.6, 270], [1.6, -29.0, 22.0, 4.2, 268], [2.8, -28.0, 8.0, 7.4, 246], [3.9, -24.4, -1.6, 10.2, 196], [T_ON, e.x, e.y, e.z, 180], [T_OFF, e.x, e.y, e.z, 180], [10.4, -27.0, -4.4, e.z + 1.4, 184], [11.8, -35.0, 1.0, 12.4, 232],
		[13.0, -35.0, 11.0, 10.8, 300], [14.4, -29.0, 17.0, 9.0, 338], [20.0, -27.6, 17.4, 8.2, 341], [28.0, -26.6, 17.0, 7.6, 338], [LEN, -26.0, 17.6, 7.6, 341]], LEN + 1.0, {"in": true, "bob": 0.3})
	return FX.fly(A, t, {"gear": 0.0, "wake": 1.0, "dim": 0.4, "ramp": 0.0, "door": RK.ss(2.9, 4.1, t) * (1.0 - RK.ss(9.3, 10.3, t))})
static var W := {}
static func st(t: float) -> Dictionary: return RK.armed(W, t)

# ================================================================ heights inside
const HUT := [Vector2(7.0, -6.05), Vector2(9.3, -6.1), Vector2(10.2, -5.5)]
const DOWN := [Vector2(8.6, -0.85), Vector2(8.35, -1.6), Vector2(8.35, -5.5), Vector2(8.9, -6.3), Vector2(9.8, -6.2), Vector2(10.2, -5.4)]
const FOOT := [Vector2(10.2, -1.5), Vector2(10.1, -1.0), Vector2(9.8, -0.75)]
static func zf(f: int) -> float: return f * C.FH + (0.08 if f < 3 else 0.10)
static func flight(y: float, foot: bool, up_from: float) -> float:      # 0..1 down a flight of nine steps
	var u := clampf((up_from - y) / 3.8, 0.0, 1.0)
	return u if not foot else clampf(ceilf(u * 9.0 - 0.25) / 9.0, 0.0, 1.0)
static func down(f: int, low := false) -> Callable:      # stairs from floor f to f - 1; f = 3: from the roof
	var z := zf(f)
	var h := C.FH * 0.5
	if f == 3:
		return func(p: Vector2, foot: bool) -> float:
			if p.y < -5.4 and p.x < 9.7:
				var u := clampf((p.x - 7.5) / 1.9, 0.0, 1.0)
				return z - h * (u if not foot else clampf(ceilf(u * 7.0 - 0.25) / 7.0, 0.0, 1.0))
			return z - h - h * (1.0 - flight(p.y, false, -1.6) if not foot else floorf((1.0 - flight(p.y, false, -1.6)) * 9.0 + 0.25) / 9.0)
	return func(p: Vector2, foot: bool) -> float:
		if low and p.x < 9.3 and p.y > -1.5:      # second half of the way: this corner belongs to the lower floor
			return z - 2.0 * h
		if p.x < 9.3:
			return z - h * flight(p.y, foot, -1.5)
		return z - h - h * (1.0 - flight(p.y, false, -1.6) if not foot else floorf((1.0 - flight(p.y, false, -1.6)) * 9.0 + 0.25) / 9.0)

# ================================================================ who does what
static var acts: Array = []
static var men: Array = []
static var rs: Array = []
# per floor: robot 0 spot in the first room, 1 way to and 2 spot in the middle room, 3 way through both and into the last room
const LANE := {
	2: {"r3": [Vector2(6.8, -1.2), Vector2(4.6, -1.0)], "c0": [Vector2(6.7, -1.5), Vector2(4.5, -4.4)], "r2": [Vector2(2.6, -1.5), Vector2(-2.6, -1.4)], "c1": [Vector2(2.7, -1.6), Vector2(2.7, -4.9)], "c2": [Vector2(2.4, -1.4), Vector2(-1.9, -1.25), Vector2(-2.9, -3.3)], "c3": [Vector2(-4.7, -1.7), Vector2(-5.4, -1.3)], "c4": [Vector2(-4.6, -2.8), Vector2(-4.9, -4.6)]},
	1: {"r3": [Vector2(6.4, -1.4), Vector2(4.5, -1.3)], "c0": [Vector2(6.6, -1.8), Vector2(6.5, -4.8)], "r2": [Vector2(2.8, -1.0), Vector2(-2.8, -1.0)], "c1": [Vector2(2.9, -2.4), Vector2(2.9, -5.2)], "c2": [Vector2(2.7, -1.0), Vector2(-1.9, -1.25), Vector2(-2.9, -3.3)], "c3": [Vector2(-4.6, -1.7), Vector2(-5.4, -1.2)], "c4": [Vector2(-4.4, -2.9), Vector2(-4.5, -4.6)]},
	0: {"r3": [Vector2(6.4, -1.7), Vector2(4.5, -1.6)], "c0": [Vector2(6.7, -2.2), Vector2(6.7, -3.0)], "r2": [Vector2(2.8, -1.8), Vector2(-2.8, -1.8)], "c1": [Vector2(2.9, -2.4), Vector2(2.7, -4.7)], "c2": [Vector2(2.7, -1.7), Vector2(-1.9, -1.25), Vector2(-2.9, -3.3)], "c3": [Vector2(-4.6, -1.8), Vector2(-6.0, -1.5)], "c4": [Vector2(-4.4, -2.9), Vector2(-4.7, -4.4)]}}
static func sweep(f: int, F: float, g: Array) -> Array:      # four scripts from the bottom of the stairs; g = [man in the first room, middle room, last room, last room]
	var L: Dictionary = LANE[f]
	var z := zf(f)
	var d1 := Vector2(7.35, -2.1)
	var d2 := Vector2(3.65, -2.1)
	var d3 := Vector2(-3.65, -2.1)
	var V3 := func(i: int, h := 1.2) -> Vector3: return Vector3(g[i].x, g[i].y, z + h)
	var hd := func(i: int, p: Vector2) -> float: return ((g[i] as Vector2) - p).angle()
	return [
		[["till", F], ["walk", [d1] + L.c0, {"v": 2.7, "hf": hd.call(0, L.c0[1]), "hd": hd.call(0, L.c0[0]), "fire": [[0.80, 2, V3.call(0)], [1.12, 1, V3.call(0, 1.5)]]}]],
		[["till", F + 0.55], ["walk", [d1] + L.r3, {"v": 3.0, "hf": hd.call(1, L.r3[1])}], ["till", F + 2.75], ["walk", [d2] + L.c1, {"v": 2.7, "hf": hd.call(1, L.c1[1]), "hd": hd.call(1, d2), "fire": [[0.42, 3, V3.call(1)]]}]],
		[["till", F + 1.0], ["walk", [d1, L.r3[0], L.r3[1] + Vector2(1.0, 0.1)], {"v": 3.0, "hf": PI}], ["till", F + 2.95], ["walk", [L.r3[1], d2] + L.c2, {"v": 3.0, "hf": PI, "fire": [[1.35, 2, V3.call(1, 1.0)]]}], ["till", F + 6.15], ["walk", [d3] + L.c4, {"v": 2.9, "hf": hd.call(3, L.c4[1]), "hd": hd.call(3, d3), "fire": [[1.10, 3, V3.call(3)]]}]],
		[["till", F + 2.6], ["run", [d1] + L.r3 + [d2] + [L.r2[0], L.r2[1]], {"v": 4.0, "hf": PI, "lo": 1}], ["till", F + 5.85], ["walk", [d3] + L.c3, {"v": 2.7, "hf": hd.call(2, L.c3[1]), "hd": hd.call(2, d3), "fire": [[0.46, 3, V3.call(2)]]}]]]

static func setup() -> void:
	if not W.is_empty():
		return
	W = {"base": base, "g": {}, "shots": [], "fly": []}
	var roof := func(at: Vector2, h: float, aim: Vector3, end: float, vel: Vector3, t := 3.4) -> Dictionary: return RK.man({"at": at, "h": h, "z": RZ, "t": t, "do": [["aim", aim]], "end": end, "vel": vel, "tag": 902})
	men = [roof.call(Vector2(-2.6, -2.3), 1.5, Vector3(-11, -4, 11.2), 5.72, Vector3(1.8, 0.2, 0.2), 3.7), roof.call(Vector2(9.6, -1.7), 1.2, Vector3(-10, -4, 11.0), 6.35, Vector3(1.4, 0.6, 0.2), 4.2), roof.call(Vector2(3.4, -5.0), 0.3, Vector3(-10, -4, 11.0), 5.98, Vector3(1.6, -0.5, 0.2), 4.0)]
	var fl := {2: [Vector2(5.0, -5.2), Vector2(0.6, -5.5), Vector2(-8.3, -4.2), Vector2(-6.2, -4.9)], 1: [Vector2(4.9, -5.6), Vector2(0.2, -3.8), Vector2(-8.6, -3.8), Vector2(-6.6, -4.6)], 0: [Vector2(4.6, -2.6), Vector2(-0.8, -4.9), Vector2(-7.6, -3.2), Vector2(-6.2, -4.8)]}
	# outside: they shoot at the ship and the roof until it has come round
	var yard := [
		RK.man({"at": Vector2(0.9, 4.0), "h": 1.4, "t": 3.2, "do": [["fire", 4, Vector3(-14, -3, 11)], ["wait", 0.4], ["fire", 4, Vector3(-14, -3, 11)]], "end": 6.55, "vel": Vector3(1.4, 0.9, 0.2)}),
		RK.man({"at": Vector2(-5.2, 8.6), "h": 2.0, "t": 5.0, "do": [["run", [Vector2(-3.8, 13.2)], {"v": 4.0}], ["fire", 4, Vector3(-9, -1, 10.6)], ["wait", 0.7], ["fire", 4, Vector3(-9, -1, 10.6)], ["wait", 0.8], ["fire", 4, Vector3(-26, -2, 12)], ["wait", 0.6], ["aim", Vector3(-24, 14, 9)]], "end": 15.35, "vel": Vector3(1.6, -0.4, 0.4)}),
		RK.man({"at": Vector2(11.6, 6.2), "h": 1.0, "t": 5.6, "do": [["run", [Vector2(8.7, 8.0)], {"v": 3.8}], ["fire", 4, Vector3(-10, -3, 11.4)], ["wait", 0.9], ["fire", 4, Vector3(2, -3, 10.8)], ["wait", 1.0], ["fire", 4, Vector3(2, -3, 10.8)], ["wait", 2.2], ["fire", 4, Vector3(-24, 15, 9)]], "end": 17.6, "vel": Vector3(1.8, -0.5, 0.4)}),
		RK.man({"at": Vector2(22.0, 6.4), "h": 3.0, "t": 16.6, "do": [["run", [Vector2(14.6, 9.6), Vector2(9.6, 11.4)], {"v": 4.6}], ["fire", 4, Vector3(-22, 15, 8.4)]], "end": 20.35, "vel": Vector3(1.6, 0.4, 0.4), "show": 16.6}),
		RK.man({"at": Vector2(23.0, 7.4), "h": 3.0, "t": 17.4, "do": [["run", [Vector2(15.2, 10.4), Vector2(3.0, 12.4)], {"v": 4.4}]], "end": 21.2, "vel": Vector3(1.0, 0.6, 0.4), "show": 17.4})]
	var out := [[31.5, Vector2(-1.2, -2.4), [Vector2(-1.45, 0.3), Vector2(-1.2, 4.2), Vector2(-3.4, 9.4), Vector2(-9, 13)], 33.85], [32.2, Vector2(-0.8, -1.6), [Vector2(-1.4, 0.3), Vector2(-0.4, 4.6), Vector2(3.6, 9.8)], 34.6], [33.0, Vector2(-2.4, -2.6), [Vector2(-1.5, 0.2), Vector2(-1.5, 4.0), Vector2(-2.6, 8.4), Vector2(-4, 14)], 35.7]]
	for q: Array in out:
		yard.append(RK.man({"at": q[1], "h": 1.5, "t": q[0], "do": [["run", q[2], {"v": 4.5}]], "end": q[3], "vel": Vector3(2.4, -0.6, 0.5), "show": S1}))
	men += yard
	var where := func(f: Dictionary, h := 1.0) -> Vector3: return (RK.alive(f, f.end).root as Transform3D).origin + Z * h
	var chin: Array = []
	for i in range(1, yard.size()):
		var g: Vector3 = where.call(yard[i])
		chin.append([float(yard[i].end) - 0.42, 6, g + Vector3(-1.9, 1.0, -0.95), g + Vector3(0.1, 0, 0.05)])
	W.merge(RK.arm(base, LEN, {"chin": chin, "rear_l": [[6.1, 6, Vector3(-0.2, 3.8, 0.1), Vector3(1.0, 4.0, 1.0)]]}, [], {"chin": [[0.0, Vector2(0.0, -0.3)], [13.0, Vector2(0.1, -0.35)]], "rear_l": [[1.0, Vector2(-PI + 0.3, -0.4)]], "rear_r": [[1.0, Vector2(PI - 0.3, -0.3)]]}), true)
	# ---------------------------------------------------------------- twelve robots
	var X := C.ship()
	var hr := RK.on_ship(X, 0.0, RK.flat(RZ))
	var w := func(x: float, y: float) -> Vector2:
		var q := X * Vector3(x, y, 0)
		return Vector2(q.x, q.y)
	var spot := [Vector2(6.72, -4.95), Vector2(6.72, -7.2), Vector2(6.0, -4.95), Vector2(5.75, -7.05), Vector2(4.4, -5.95), Vector2(3.3, -6.6), Vector2(3.2, -4.4), Vector2(2.2, -5.7), Vector2(1.0, -4.5), Vector2(0.2, -5.9), Vector2(-1.4, -4.5), Vector2(-2.2, -5.9)]
	var face := [-1.4, 1.4, -1.0, 0.9, 0.0, 0.0, 1.3, -1.3, 1.6, -1.6, 2.2, -2.4]
	var bay := [Vector2(8.05, -0.92), Vector2(8.85, -0.7), Vector2(9.6, -0.85), Vector2(10.35, -0.7)]
	var up := [Vector2(10.2, -2.1), Vector2(10.2, -3.0), Vector2(10.2, -3.9), Vector2(10.2, -4.8)]      # waiting on the flight
	var land := [Vector2(10.35, -5.95), Vector2(10.3, -6.95), Vector2(9.55, -6.7), Vector2(8.6, -6.1)]
	for k in 12:
		var s := 1.0 if k % 2 else -1.0
		var n := int(k / 2)
		var u := {"o": k, "at": w.call(-9.8 + 1.18 * n, s * 0.62), "h": 0.0, "t": T_ON + 0.05 + 0.36 * n + 0.16 * (k % 2), "w0": k < 4, "hz": hr, "ride": {"X": func(t: float) -> Transform3D: return base(t).X, "X0": X, "till": T_ON + 0.02 + 0.36 * n + 0.16 * (k % 2)}}
		var wy := -4.0 - 0.62 * s
		var do: Array = []
		if k < 3:      # first off: rifle up, stop, shoot
			var tg: Vector3 = [Vector3(-2.6, -2.3, RZ + 1.2), Vector3(3.4, -5.0, RZ + 1.2), Vector3(9.6, -1.7, RZ + 1.2)][k]
			do += [["walk", [Vector2(-9.9, wy), [Vector2(-6.4, -3.3), Vector2(-6.2, -5.4), Vector2(-7.6, -3.0)][k]], {"v": 3.1, "hf": 0.0, "fire": [[[0.55, 0.62, 0.66][k], 3, tg]]}], ["run", [Vector2(-3.4, -4.3 - 0.8 * s), [Vector2(3.0, -4.6), Vector2(3.4, -5.7), Vector2(3.4, -3.75)][k]] + ([Vector2(4.7, -4.75)] if k == 2 else []) + [spot[k]], {"v": 5.2, "hf": face[k], "lo": 1}]]
		else:
			do += [["run", [Vector2(-9.9, wy), Vector2(-3.4, -4.3 - 0.8 * s)] + ([Vector2(3.0, [-6.75, -5.35, -6.2][k - 3])] if k < 6 else []) + [spot[k]], {"v": 4.3, "hf": face[k], "kn": 1.0 if k in [6, 7, 10, 11] else 0.0, "lo": 1 if k < 6 else 0}]]
		var go := TB + 0.72 + 0.345 * k      # through the door
		var e: Vector2 = [bay[k], up[k - 4] if k >= 4 else Vector2.ZERO, land[k - 8] if k >= 8 else Vector2.ZERO][int(k / 4)] if k < 4 else (up[k - 4] if k < 8 else land[k - 8])
		var way := HUT.slice(0, 3) + (FOOT if k < 3 else (FOOT.slice(0, 2) if k == 3 else [])) + [e]
		if k >= 8:
			way = [HUT[0], HUT[1], e] if k < 11 else [HUT[0], e]
		do += [["till", RK.gotime(spot[k], [HUT[0]], 3.4, go)], ["walk", way, {"v": 3.4, "hf": [PI, PI, PI, PI, 1.5, 1.5, 1.5, 1.5, 1.2, 0.9, 0.6, 0.2][k], "hz": [[0, down(3)]] + ([[4, RK.flat(zf(2))]] if k < 4 else [])}]]
		if k < 4:
			do += sweep(2, T3, fl[2])[k]
		elif k < 8:
			var j := k - 4
			do += [["till", 18.0 + 0.40 * j], ["walk", FOOT + DOWN + FOOT + [bay[j]], {"v": 3.4, "hf": PI, "hz": [[1, RK.flat(zf(2))], [3, down(2)], [6, down(2, true)], [10, RK.flat(zf(1))]]}]]
			do += sweep(1, T2, fl[1])[j]
		else:
			var j := k - 8
			do += [["till", 19.9 + 0.40 * j], ["walk", ([HUT[2]] if j > 0 else []) + FOOT + DOWN + [up[j]], {"v": 3.4, "hf": 1.5, "hz": [[1 + int(j > 0), RK.flat(zf(2))], [3 + int(j > 0), down(2)], [6 + int(j > 0), down(2, true)]]}]]
			do += [["till", 25.9 + 0.40 * j], ["walk", FOOT + DOWN + FOOT + [bay[j]], {"v": 3.4, "hf": PI, "hz": [[1, RK.flat(zf(1))], [3, down(1)], [6, down(1, true)], [10, RK.flat(zf(0))]]}]]
			do += sweep(0, T1, fl[0])[j]
			if j < 3:      # out of the front door, ring round it
				var g: Vector2 = [Vector2(0.7, 2.0), Vector2(-3.2, 1.9), Vector2(-1.6, 3.4)][j]
				do += [["till", [37.0, 36.4, 39.2][j]], ["walk", [Vector2(2.6, -1.9), Vector2(-0.6, -1.2), Vector2(-1.45, 0.2), Vector2(-1.45, 1.2), g] if j < 2 else [Vector2(-3.65, -2.1), Vector2(-1.9, -1.4), Vector2(-1.45, 0.2), g], {"v": 2.6, "hf": [0.9, 2.3, 1.6][j], "kn": 1.0 if j < 2 else 0.0}]]
		u["do"] = do
		acts.append(RK.unit(u))
	for f: int in [2, 1, 0]:      # inside: each falls to the burst meant for him
		for i in 4:
			var p: Vector2 = fl[f][i]
			var c: Dictionary = acts[(2 - f) * 4 + [0, 1, 3, 2][i]]
			var hit := 0.0
			for q: Array in c.fire:
				if Vector2(q[2].x, q[2].y).distance_to(p) < 0.01 and absf(float(q[2].z) - zf(f)) < 2.0 and hit == 0.0:
					hit = float(q[0]) + 0.10
			var door := Vector3([7.35, 3.65, -3.65, -3.65][i], -2.1, zf(f) + 1.3)
			var v := (p - Vector2(door.x, door.y)).normalized()
			men.append(RK.man({"at": p, "h": 0.3 + 0.7 * i, "z": zf(f), "t": hit - (1.2 if i == 0 else 2.7), "do": [["aim", door]] if i == 0 else [["fire", 4, door + Vector3(0, 0.5, 0.1)], ["wait", 0.25], ["fire", 3, door + Vector3(0, -0.4, 0.2)], ["wait", 0.1], ["aim", door]], "end": hit, "vel": Vector3(v.x * 1.6, v.y * 1.6, 0.2), "show": [S1, S2, 14.95][f], "tag": 902 + 3 - f}))
	rs = RK.rounds(acts)

static func poses(t: float) -> Array:
	var o: Array = []
	for i in 12:
		if t > T_ON + 0.4:
			o.append(["%s%d" % ["abc"[int(i / 4)], i % 4], RK.pose(acts[i], t)])
	return o

# ================================================================ one picture
static func below(z: float) -> float:      # the level it stands on or over
	var o := 0.0
	for q: float in [0.0, zf(0), zf(0) + 1.6, zf(1), zf(1) + 1.6, zf(2), zf(2) + 1.6, RZ]:
		if q < z + 0.35:
			o = q
	return o
static func frame(D, t: float) -> void:
	setup()
	var S: Array = D.E
	var T: Dictionary = D.T
	D.ship(st(t), [0.0, RZ] if t < 14.0 else [0.0])
	FX.downwash(S, T, t, base, Callable(), 0.6)
	RK.draw_arms(S, T, W, t)
	for i in 12:
		if t < 2.8:
			continue
		var p := RK.pose(acts[i], t)
		D.robot(p, [below((p.root as Transform3D).origin.z), [903, 904, 999][int(i / 4)]], {"load": ["breach", "frag"]} if i % 4 == 0 else {})
	for f: Dictionary in men:
		if t < float(f.get("show", -1.0)):
			continue
		var z: float = f.get("z", 0.0)
		var p := RK.fpose(f, t)
		p["root"] = Transform3D(Basis.IDENTITY, Z * z) * (p.get("root", Transform3D.IDENTITY) as Transform3D)
		if int(f.get("tag", 999)) - 900 > [0, 1, 2, 3, 4][now(t)]:
			D.man(p, [z, f.get("tag", 999)])
		RK.man_shots(S, T, f, t)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (V.at(f.fall, 0.0).pel as Vector3) + Vector3(0, 0, 0.45 + z), (f.vel as Vector3).normalized() * 0.4 + Z * 0.3, d, 0.6, int(float(f.end) * 7.0) % 9)
	RK.K.draw_rounds(S, T, t, rs, true)
	var d := t - TB
	if d >= 0.0 and t < 15.2:
		var L := Transform3D(Basis(Z, PI / 2.0), Vector3(7.1, -6.6, RZ + 0.02))
		D.mesh("leaf", func(P1): P.b6(M.part(P1, 0), T, 0.0, 1.1, -0.03, 0.03, 0.0, 2.05, P.MT, 0.01), RK.thrown(L, Vector3(-2.6, 0.2, 1.0), Vector3(0.15, -1.9, 0.2), RZ, d, 0.03), [RZ, 902])
		RK.breach(S, T, Vector3(7.05, -6.05, RZ + 1.1), Vector3(-1.0, 0.0, 0.25).normalized(), d, 1.1)
static func now(t: float) -> int:      # state fully gone below this
	var l := look(t)
	for i in OPEN.size():
		if OPEN[i][0] == (l[1] if float(l[2]) >= 1.0 else l[0]):
			return i
	return 0
