extends RefCounted
## Four on one knee, backs to the wounded, each owns a quarter; in the middle one welds a sitting comrade's chest shut (being_repaired, twice through).
## They sweep, stop on something, fire a short aimed burst, sweep on; the one behind the repairer takes a look over its shoulder to see how long it still needs. Loop.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const Fix = preload("being_repaired.gd")
const LEN := 6.0               # = 2 x being_repaired
const MID := Vector2(0.10, -0.36)

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: covering a repair", "len": LEN, "loop": true, "cw": 104, "ch": 64, "px": 0.5, "py": 0.58}

static func cast() -> Array:
	return [
		{"a": 28.0, "r": 1.95, "b": [[1.62, 3], [2.14, 2]], "w": [[0.0, 1.0]],
			"ay": [[0.0, -0.22], [0.50, -0.26], [1.20, 0.14], [2.45, 0.15], [2.95, 0.36], [3.70, 0.34], [4.60, -0.12], [5.30, -0.22]]},
		{"a": 118.0, "r": 1.80, "b": [[4.42, 2], [4.86, 3]], "w": [[0.0, 1.0]],
			"ay": [[0.0, 0.10], [0.90, 0.30], [1.50, 0.30], [2.30, -0.28], [3.10, -0.30], [3.90, 0.06], [5.20, 0.06], [5.70, 0.10]]},
		{"a": 206.0, "r": 1.80, "b": [[2.92, 2]], "w": [[0.0, 1.0]],
			"ay": [[0.0, -0.05], [0.60, -0.30], [1.40, -0.32], [2.40, 0.18], [3.25, 0.18], [4.10, 0.34], [4.90, 0.30], [5.60, -0.05]]},
		{"a": 297.0, "r": 1.98, "b": [[5.10, 3]], "w": [[0.0, 1.0], [2.86, 1.0], [3.20, 0.35], [4.00, 0.35], [4.36, 1.0]], "look": [[2.86, -0.24], [3.24, -2.05], [3.62, -2.12], [3.94, -2.05], [4.34, -0.10]], "lk": [[2.86, -0.13], [3.24, -0.30], [3.94, -0.30], [4.30, -0.13]],
			"ay": [[0.0, 0.16], [1.00, 0.20], [1.80, -0.24], [2.80, -0.24], [4.40, -0.10], [4.90, 0.16], [5.50, 0.16]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var i := 0
	for q: Dictionary in cast():
		var a := q.duplicate()
		var al := deg_to_rad(float(q.a))
		a["at"] = MID + Vector2(cos(al), sin(al)) * float(q.r)
		a["go"] = [{"a": -9.0, "b": -8.0, "n": 2, "ft": "l", "pts": [a.at - Vector2(0.4, 0), a.at]}]
		a["h"] = [[-10.0, al]]
		a["k"] = [[-9.0, 1.0]]
		a["seed"] = 0.9 + i * 1.9
		a["still"] = 1
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		acts.append(Q.compile(a))
		i += 1

static func guard(i: int, t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var c: Dictionary = acts[i].duplicate()
	c["shots"] = (acts[i].shots as Array).map(func(x): return float(x) - LEN) + (acts[i].shots as Array)
	var life := sin(TAU * t / LEN * (3 + i % 2) + i * 1.7)
	var p := Q.actor(c, t)
	p["pel"] = (p.pel as Vector3) + Vector3(0, 0, 0.003 * life)
	p["cpitch"] = float(p.cpitch) + 0.007 * life
	var w := Q.key(c, "w", t)
	if w > 0.0:
		var ay := Q.key(c, "ay", t)
		var k := Q.kicks(c.shots, t, 0.040)
		var pu := 0.006 * k + 0.009 * Q.kicks(c.shots, t, 0.11)
		if w >= 1.0:
			R.sight(p, Vector3(cos(ay) * cos(pu), sin(ay) * cos(pu), sin(pu)), 0.016 * k)
	return p

static func squad(t: float) -> Array:
	setup()
	var o := Fix.squad(fposmod(t, Fix.LEN))
	for i in 4:
		o.append(guard(i, t))
	return o

static func props(S: Array, T: Dictionary, t: float) -> void:
	Fix.props(S, T, fposmod(t, Fix.LEN))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	t = fposmod(t, LEN)
	Fix.effects(S, T, fposmod(t, Fix.LEN))
	for i in 4:
		R.shots(S, T, t, LEN, acts[i].shots, acts[i].tr, func(t0): return R.rifle_muzzle(guard(i, t0)))
