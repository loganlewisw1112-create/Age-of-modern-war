extends RefCounted
## Starts exactly at squad_patrol t = 0 (BACK metres further back). The word goes round and the file snaps into a closed ring on one knee, backs to the middle, muzzles out.
## The two in front back up firing to cover the rest, the middle pair just turns and drops, the last two sprint in and spin to the rear. Then they fire by sectors,
## opposite guns in turn. One-shot; ends in the crouch_fire hold, everyone facing out.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const Con = preload("squad_contact.gd")
const LEN := 5.4
const V := 1.5
const TC := 0.44
const BACK := 1.35
const MID := Vector2(1.95 - BACK, 0.0)
const RING := 1.26

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: all-round defence", "len": LEN, "loop": false, "cw": 134, "ch": 76, "px": 0.5, "py": 0.58}

## g = leaves the march about here, e = in place, a = its bearing (deg), n steps, b bursts, ay = aim off that bearing, via = heading on the way
static func cast() -> Array:
	return [
		{"g": 0.72, "e": 2.16, "a": -28.0, "n": 4, "wr": true, "b": [[1.06, 3], [1.52, 2], [2.46, 3], [3.30, 3], [4.36, 4]], "ay": [[2.95, 0.06], [3.08, -0.16], [4.05, -0.16], [4.20, 0.10]]},
		{"g": 0.80, "e": 1.86, "a": 32.0, "n": 3, "wr": true, "b": [[1.28, 2], [2.08, 3], [2.94, 2], [3.72, 4], [4.72, 3]], "ay": [[1.86, -0.08], [2.60, -0.08], [2.74, 0.14], [3.40, 0.14], [3.55, -0.04], [4.40, -0.04], [4.52, 0.16]]},
		{"g": 0.62, "e": 1.68, "a": -91.0, "n": 2, "wr": false, "b": [[1.88, 3], [2.62, 3], [3.52, 2], [4.10, 3], [5.02, 3]], "ay": [[1.68, 0.04], [2.24, 0.04], [2.38, -0.18], [3.18, -0.18], [3.30, 0.12], [4.62, 0.12], [4.75, -0.05]]},
		{"g": 0.66, "e": 1.94, "a": 89.0, "n": 3, "wr": false, "b": [[2.14, 2], [2.48, 3], [3.10, 4], [3.98, 2], [4.54, 3]], "ay": [[1.94, -0.05], [2.60, -0.05], [2.76, 0.18], [3.62, 0.18], [3.75, -0.10], [4.25, -0.10], [4.38, 0.05]]},
		{"g": 0.60, "e": 2.18, "a": -149.0, "n": 5, "wr": false, "b": [[2.54, 3], [3.12, 2], [3.88, 3], [4.60, 3]], "ay": [[2.18, 0.0], [2.78, 0.0], [2.92, -0.16], [3.46, -0.16], [3.60, 0.14], [4.26, 0.14], [4.40, -0.04]]},
		{"g": 0.64, "e": 2.50, "a": 151.0, "n": 6, "wr": false, "b": [[2.84, 3], [3.44, 3], [4.22, 2], [4.86, 3]], "ay": [[2.50, 0.05], [3.10, 0.05], [3.24, 0.18], [3.86, 0.18], [4.00, -0.12], [4.52, -0.12], [4.66, 0.02]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var file := Q.cast()
	var mine := cast()
	for i in 6:
		var q: Dictionary = mine[i]
		var f: Dictionary = file[i]
		var a: Dictionary = {"o": f.o, "seed": float(f.o) * 7.0}
		var al := deg_to_rad(float(q.a))
		var to := MID + Vector2(cos(al), sin(al)) * RING
		var t0 := -float(f.o) - 2.08
		var n := int(round((float(q.g) - t0) / 0.52))
		var m := t0 + 0.52 * n
		var e: float = q.e
		var p0 := Vector2(float(f.x) - BACK + V * m, f.y)
		var L := p0.distance_to(to)
		var go := {"a": m, "b": e, "n": q.n, "ft": "l" if n % 2 == 0 else "r", "v0": V, "ra": 0.30, "rb": 0.36, "pts": [p0, to]}
		if i > 3:
			go["bez"] = [p0 + Vector2(L * 0.35, 0), to - Vector2(L * 0.30, -signf(float(q.a)) * 0.12)]
		else:      # brakes on one step, then comes back
			var br := {"a": m, "b": m + 0.40, "n": 1, "ft": go.ft, "v0": V, "ra": 0.01, "rb": 0.30, "pts": [p0, p0 + Vector2(V * 0.25, 0)]}
			p0 = p0 + Vector2(V * 0.25, 0)
			go = {"a": m + 0.40, "b": e, "n": q.n, "ft": "r" if br.ft == "l" else "l", "ra": minf(0.34, 0.42 * (e - m - 0.40)), "rb": minf(0.34, 0.42 * (e - m - 0.40)), "pts": [p0, to]}
			a["go"] = [{"a": t0, "b": m, "n": n, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(float(f.x) - BACK + V * t0, f.y), br.pts[0]]}, br, go]
		if i > 3:
			a["go"] = [{"a": t0, "b": m, "n": n, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(float(f.x) - BACK + V * t0, f.y), p0]}, go]
		var d: float = TC + [0.0, 0.07, 0.10, 0.14, 0.05, 0.16][i]
		a["look"] = Con.before(f.look, d) + [[d + 0.12, [0.0, 0.3, -1.2, 1.2, -0.7, 0.8][i]], [maxf(d + 0.3, e - 0.62), [0.0, 0.1, -0.9, 0.9, -0.5, 0.5][i]], [e - 0.10, 0.0]]
		a["lk"] = [[d, -0.13], [d + 0.12, -0.06]]
		a["lo"] = [[d, f.lo[0][1]], [d + 0.25, 1.0]]
		if q.wr:
			a["ay"] = Con.before(f.ay, d) + [[d + 0.35, 0.0], [e - 0.30, 0.0], [e - 0.02, q.ay[0][1] if float(q.ay[0][0]) <= e else 0.0]] + (q.ay as Array).slice(1 if float(q.ay[0][0]) <= e else 0)
			a["w"] = [[d + 0.02, 0.0], [d + 0.34, 1.0]]
			a["h"] = [[m + 0.25, 0.0], [e - 0.02, al]]
		else:
			a["ay"] = Con.before(f.ay, d) + [[d + 0.35, 0.0], [e - 0.06, q.ay[0][1]]] + (q.ay as Array).slice(1)
			a["w"] = [[e - 0.34, 0.0], [e - 0.02, 1.0]] if i > 3 else [[e - 0.62, 0.0], [e - 0.28, 1.0]]
			a["h"] = [[m + 0.02, 0.0], [e - 0.02, al]] if i < 4 else [[m, 0.0], [m + 0.25, -signf(al) * 0.10], [e - 0.95, 0.0], [e - 0.04, al]]
		a["k"] = [[e - 0.24, 0.0], [e + 0.16, 1.03], [e + 0.27, 1.0]]
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		acts.append(Q.compile(a))

static func hunch(c: Dictionary, t: float) -> Dictionary:
	var d := c.duplicate()
	d["hu"] = 0.9 * R.ss(TC, TC + 0.35, t)
	return d

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return Q.actor(hunch(c, t), t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	Q.fx(S, T, t, acts)
