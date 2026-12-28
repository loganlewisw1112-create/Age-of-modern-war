extends RefCounted
## Starts exactly at squad_patrol t = 0 (all of it BACK metres further back). At TC the point robot's head snaps onto the enemy; he brakes onto one knee firing while the other five burst out of the
## file into a staggered line, each into a free lane. One-shot; ends firing, everyone in the R.combat() or crouch_fire hold.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const LEN := 5.0
const V := 1.5
const TC := 0.86
const BACK := 2.2      # the whole scene sits this far back, so march and firing line share the picture's centre

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: contact front", "len": LEN, "loop": false, "cw": 176, "ch": 104, "px": 0.5, "py": 0.57}

## m = when it leaves the march (a step boundary of its own gait), e = in place, to = its place in the line, n steps, hd = heading while it runs, k = kneels, wr = keeps the rifle up all the way
static func cast() -> Array:
	return [
		{"m": 1.04, "e": 1.62, "to": Vector2(6.70, -1.30), "n": 2, "hd": 0.0, "k": 1.0, "wr": true, "b": [[1.50, 3], [1.96, 4], [2.62, 3], [3.28, 3], [3.86, 4], [4.56, 3]], "ay": [[1.30, 0.0], [1.84, 0.0], [1.93, 0.10], [2.48, 0.10], [2.58, -0.08], [3.72, -0.08], [3.82, 0.04]]},
		{"m": 1.26, "e": 1.98, "to": Vector2(5.85, 2.95), "n": 3, "hd": 0.40, "k": 0.0, "wr": true, "b": [[1.88, 2], [2.34, 3], [2.90, 3], [3.58, 2], [4.10, 3], [4.72, 3]], "ay": [[1.98, 0.0], [2.20, 0.0], [2.30, -0.07], [3.42, -0.07], [3.52, 0.09], [4.56, 0.09], [4.66, 0.02]]},
		{"m": 1.37, "e": 2.24, "to": Vector2(4.85, -3.45), "n": 4, "hd": -0.62, "k": 1.0, "wr": false, "b": [[2.32, 3], [2.94, 2], [3.50, 3], [4.24, 3], [4.86, 2]], "ay": [[2.24, 0.06], [2.80, 0.06], [2.90, 0.14], [4.08, 0.14], [4.18, 0.03]]},
		{"m": 1.36, "e": 2.14, "to": Vector2(3.95, 0.80), "n": 4, "hd": -0.18, "k": 0.0, "wr": false, "b": [[2.16, 3], [2.76, 3], [3.40, 2], [3.94, 3], [4.62, 2]], "ay": [[2.14, 0.05], [2.60, 0.05], [2.70, -0.06], [3.80, -0.06], [3.90, 0.05]]},
		{"m": 1.01, "e": 2.26, "to": Vector2(2.10, -5.45), "n": 6, "hd": -0.80, "k": 0.0, "wr": false, "b": [[2.36, 2], [2.70, 3], [3.16, 3], [3.72, 2], [4.38, 3]], "ay": [[2.26, 0.03], [2.52, 0.03], [2.62, -0.05], [3.58, -0.05], [3.68, 0.05]]},
		{"m": 1.11, "e": 2.48, "to": Vector2(1.65, 5.05), "n": 6, "hd": 0.70, "k": 1.0, "wr": false, "b": [[2.62, 3], [3.16, 3], [3.80, 3], [4.48, 2]], "ay": [[2.48, -0.04], [3.02, -0.04], [3.11, 0.06], [4.30, 0.06], [4.40, -0.05]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var file := Q.cast()
	var mine := cast()
	for i in 6:
		var q: Dictionary = mine[i]
		q.to = (q.to as Vector2) - Vector2(BACK, 0)
		var a: Dictionary = q.duplicate()
		var f: Dictionary = file[i]
		var t0 := -float(f.o) - 2.08
		var n := int(round((float(q.m) - t0) / 0.52))
		var m := t0 + 0.52 * n
		var e: float = q.e
		var p0 := Vector2(float(f.x) - BACK + V * m, f.y)
		var L := p0.distance_to(q.to)
		a["o"] = f.o
		a["go"] = [{"a": t0, "b": m, "n": n, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(float(f.x) - BACK + V * t0, f.y), p0]},
			{"a": m, "b": e, "n": q.n, "ft": "l" if n % 2 == 0 else "r", "v0": V, "ra": 0.24, "rb": 0.34, "pts": [p0, q.to], "bez": [p0 + Vector2(L * 0.30, 0), (q.to as Vector2) - Vector2(L * 0.32, 0)]}]
		# the word goes round: heads first, then hips, then the gun
		var d: float = TC + [0.0, 0.10, 0.16, 0.13, 0.08, 0.19][i]
		a["look"] = before(f.look, d) + [[d + 0.09, -0.02 * i + 0.04], [e, 0.0]]
		a["lk"] = [[d, -0.13], [d + 0.12, -0.06]]
		a["lo"] = [[d, f.lo[0][1]], [d + 0.25, 1.0]]
		a["ay"] = before(f.ay, m - 0.10) + ([[m + 0.20, -float(q.hd) * 0.9], [e - 0.30, -float(q.hd) * 0.9], [e - 0.02, q.ay[0][1]]] if q.wr else [[m + 0.15, 0.0], [e - 0.08, q.ay[0][1]]]) + (q.ay as Array).slice(1)
		a["h"] = [[m - 0.04, 0.0], [m + 0.26, q.hd], [e - 0.36, q.hd], [e - 0.02, 0.0]]
		a["w"] = [[m - 0.12, 0.0], [m + 0.20, 1.0]] if q.wr else [[e - 0.42, 0.0], [e - 0.04, 1.0]]
		a["hu"] = 0.9
		a["k"] = [[e - 0.34, 0.0], [e + 0.08, float(q.k) * 1.03], [e + 0.19, q.k]]
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		acts.append(Q.compile(a))

## Key list cut off at time t (its value there becomes the last key).
static func before(ks: Array, t: float) -> Array:
	var o: Array = ks.filter(func(k): return float(k[0]) < t - 0.05)
	return o + [[t, Q.c1(ks, t)]]

static func hunch(c: Dictionary, t: float) -> Dictionary:      # upright on the march, low once the word is out
	var d := c.duplicate()
	d["hu"] = 0.9 * R.ss(TC, TC + 0.35, t)
	return d

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return Q.actor(hunch(c, t), t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	Q.fx(S, T, t, acts)
