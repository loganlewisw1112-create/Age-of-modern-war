extends RefCounted
## The creeping file of squad_creep (starts exactly at its t = 0). The leader's fist goes up: six machines stop dead within 0.3 s, sink onto a knee, lights out, motionless.
## The fist opens forward, they rise and creep on. Ends exactly in squad_creep at t = 0 again. One-shot. ground() stops with them.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const C = preload("squad_creep.gd")
const V := C.V
const CYC := C.CYC
const HALF := CYC * 0.5
const LEN := 6.0
const F := 1.36                # the fist is up and seen
const S := 3.56                # the first one rises

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: freeze", "len": LEN, "loop": false, "cw": 122, "ch": 70, "px": 0.5, "py": 0.63}

## e = stops this long after the fist, kd = starts to sink, ay = where the gun freezes, up = rises this long after S
static func cast() -> Array:
	return [
		{"e": 0.02, "kd": 0.52, "up": 0.02, "ay": 0.0},
		{"e": 0.17, "kd": 0.22, "up": 0.17, "ay": -0.62},
		{"e": 0.22, "kd": 0.34, "up": 0.22, "ay": 0.58},
		{"e": 0.26, "kd": 0.26, "up": 0.26, "ay": -0.66},
		{"e": 0.24, "kd": 0.44, "up": 0.24, "ay": 0.72},
		{"e": 0.29, "kd": 0.38, "up": 0.29, "ay": 0.70}]

static func ground(t: float) -> Vector2:      # the picture brakes and starts with the middle of the file
	var a := F - 0.10
	var b := S + 0.41
	var x := V * minf(t, a)
	if t > a:
		x += V * 0.30 * (minf(1.0, (t - a) / 0.30) - Q._si((t - a) / 0.30))
	if t > b:
		x += V * 0.60 * Q._si((t - b) / 0.60) + V * maxf(0.0, t - b - 0.60)
	return Vector2(x, 0)

static func setup() -> void:
	if not acts.is_empty():
		return
	var file := C.cast()
	var mine := cast()
	var gone := ground(LEN).x
	for i in 6:
		var f: Dictionary = file[i]
		var q: Dictionary = mine[i]
		var o: float = f.o
		var a := {"o": o, "seed": o * 7.0}
		# march to the last footfall before the stop, one shortened step into the stand
		var e: float = F + float(q.e)
		var t0 := -o - 2.0 * CYC
		var n := int(floor((e - 0.40 - t0) / HALF))
		var m := t0 + HALF * n
		var p0 := Vector2(float(f.x) + V * m, f.y)
		var p1 := p0 + Vector2(V * (e - m - 0.11), 0)
		# off again: accelerate into the footfalls of the loop's start
		var s: float = S + float(q.up) + 0.30
		var tl: float = LEN - o + HALF * ceil((s + 0.92 - LEN + o) / HALF)
		var p2 := Vector2(float(f.x) + gone + V * (tl - LEN), f.y)
		var n2 := int(round((tl - s) / HALF))
		var ft1 := "l" if n % 2 == 0 else "r"
		var k2 := int(round((tl - (LEN - o)) / HALF))
		var nxt := "l" if k2 % 2 == 0 else "r"      # the loop steps left first at -o
		var ft2 := nxt if n2 % 2 == 0 else ("r" if nxt == "l" else "l")
		if ft2 == "l":      # the knee side always comes up first
			a["ex"] = [[S + float(q.up) - 0.06, S + float(q.up) + 0.36, "r"]]
		a["go"] = [{"a": t0, "b": m, "n": n, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(float(f.x) + V * t0, f.y), p0]},
			{"a": m, "b": e, "n": 1 if e - m < 0.90 else 2, "ft": ft1, "v0": V, "ra": 0.01, "rb": 0.22, "pts": [p0, p1]},
			{"a": s, "b": tl, "n": n2, "ft": ft2, "ra": 0.50, "rb": 0.0, "pts": [p1, p2]},
			{"a": tl, "b": tl + 10.0 * HALF, "n": 10, "ft": nxt, "v0": V, "ra": 0.01, "rb": 0.0, "pts": [p2, p2 + Vector2(V * 10.0 * HALF, 0)]}]

		var h0: float = f.h[0][1]
		a["h"] = [[0.0, h0]] if i < 5 else [[0.90, 0.0], [1.50, 0.75], [3.9, 0.75], [4.9, 0.0]]
		a["w"] = f.get("w", [[0.0, 1.0]])
		a["w"] = [[0.0, a.w[0][1]], [F - 0.1, a.w[0][1]], [F + 0.30, 1.0]] if i in [3, 5] else [[0.0, 1.0]]
		if i in [3, 5]:
			a.w += [[4.2, 1.0], [LEN - 0.5, 0.0]]
			a["look"] = [[0.0, f.look[0][1]], [0.3, f.look[0][1]], [0.75, 0.9 if i == 5 else 0.2], [1.2, 0.0], [4.4, 0.0], [LEN - 0.4, f.look[0][1]]]
		a["ay"] = contact_ay(f.ay, F - 0.05) + [[F + 0.28 + 0.03 * i, q.ay], [S + 0.4, q.ay], [LEN - 0.2, f.ay[0][1]]]
		a["k"] = [[F + float(q.kd), 0.0], [F + float(q.kd) + 0.42, 1.02], [F + float(q.kd) + 0.56, 1.0], [S + float(q.up) - 0.12, 1.0], [S + float(q.up) + 0.42, 0.0]]
		a["still"] = [[F + 0.2, 0.0], [F + 0.9, 1.0], [S - 0.3, 1.0], [S + 0.3, 0.0]]
		var d: float = F + 0.30 + 0.06 * [0, 2, 1, 4, 3, 5][i]
		a["lit"] = [[d, 1.0], [d + 0.12, 0.10], [S + float(q.up) - 0.10, 0.10], [S + float(q.up) + 0.10, 1.0]]
		if i == 0:
			a["fist"] = [[F - 0.36, 0.0], [F, 1.0], [S + 0.22, 1.0], [S + 0.62, 0.0]]
			a["open"] = [[S - 0.30, 0.0], [S - 0.10, 1.0], [S + 0.4, 1.0], [S + 0.7, 0.6]]
			a["gp"] = [[F - 0.3, 0.0], [F, -0.05], [S + 0.2, -0.05], [S + 0.6, 0.0]]
		acts.append(Q.compile(a))

static func contact_ay(ks: Array, t: float) -> Array:
	return ks.filter(func(k): return float(k[0]) < t - 0.05) + [[t, Q.c1(ks, t)]]

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return C.low(c, t, ground(t)))
