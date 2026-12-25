extends RefCounted
## Bounding overwatch: three run 6 m past the other three, who keep the enemy's heads down; then the halves swap. Loop; the group's centre moves on evenly.
## Every robot has its own clock (o): local time 0 = still down on its last position, about to go.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const LEN := 5.2
const D := 6.0
const GO := 0.34            # local time the run starts
const ST := 2.30            # stopped

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: bounding overwatch", "len": LEN, "loop": true, "cw": 176, "ch": 92, "px": 0.5, "py": 0.60}

static func ground(t: float) -> Vector2:
	return Vector2(D / LEN * t, 0)

## o clock, y lane, x place in the line, k kneels, e = seconds quicker or slower over the ground, bow = how far it swerves, b = bursts, ay = aim
static func cast() -> Array:
	return [
		{"o": 0.00, "x": 0.35, "y": -4.25, "k": 1.0, "e": 0.0, "n": 6, "ft": "r", "bow": -0.20, "b": [[2.62, 3], [3.30, 2], [4.02, 3], [4.70, 2]], "ay": [[2.45, 0.05], [3.15, 0.05], [3.24, -0.07], [3.85, -0.07], [3.95, 0.09], [4.55, 0.09], [4.63, -0.02]]},
		{"o": 0.17, "x": -0.35, "y": -0.85, "k": 0.0, "e": 0.08, "n": 6, "ft": "r", "bow": 0.22, "b": [[2.66, 2], [3.12, 3], [3.84, 2], [4.36, 3]], "ay": [[2.50, -0.04], [2.95, -0.04], [3.05, 0.08], [3.66, 0.08], [3.75, -0.06], [4.22, -0.06], [4.30, 0.03]]},
		{"o": 0.07, "x": 0.10, "y": 2.55, "k": 1.0, "e": -0.06, "n": 6, "ft": "r", "bow": 0.16, "b": [[2.78, 3], [3.48, 3], [4.20, 2], [4.78, 2]], "ay": [[2.40, -0.08], [3.25, -0.08], [3.36, 0.06], [4.02, 0.06], [4.12, -0.04]]},
		{"o": 2.60, "x": 0.15, "y": -2.55, "k": 0.0, "e": 0.03, "n": 6, "ft": "r", "bow": 0.18, "b": [[2.60, 3], [3.22, 2], [3.80, 3], [4.52, 3]], "ay": [[2.45, 0.06], [3.05, 0.06], [3.14, -0.06], [3.62, -0.06], [3.72, 0.03], [4.34, 0.03], [4.43, 0.08]]},
		{"o": 2.82, "x": -0.40, "y": 0.85, "k": 1.0, "e": 0.0, "n": 6, "ft": "r", "bow": -0.20, "b": [[2.55, 2], [2.98, 3], [3.72, 3], [4.44, 2]], "ay": [[2.40, -0.06], [2.82, -0.06], [2.92, 0.05], [3.52, 0.05], [3.62, -0.08], [4.26, -0.08], [4.36, 0.0]]},
		{"o": 2.70, "x": 0.45, "y": 4.25, "k": 1.0, "e": 0.10, "n": 6, "ft": "r", "bow": 0.22, "b": [[2.80, 3], [3.40, 2], [4.10, 3], [4.76, 2]], "ay": [[2.45, 0.02], [3.20, 0.02], [3.30, -0.07], [3.92, -0.07], [4.02, 0.07]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in cast():
		var a := q.duplicate()
		var x0: float = float(q.x) - D * 0.5
		var s: float = ST + float(q.e)
		if float(q.o) > 1.0:
			x0 += ground(q.o).x - D * 0.5 + D * 0.5
		else:
			x0 += ground(q.o).x
		a["go"] = [{"a": GO, "b": s, "n": q.n, "ft": q.ft, "ra": 0.55, "rb": 0.42, "pts": [Vector2(x0, q.y), Vector2(x0 + D * 0.5, float(q.y) + float(q.bow)), Vector2(x0 + D, q.y)]}]
		a["hu"] = 1.0
		a["seed"] = float(q.y) * 3.0
		# up off the knee as the back foot drives; gun drops to the run carry, comes up again while it brakes
		a["k"] = [[0.20, q.k], [0.62, 0.0], [s - 0.34, 0.0], [s + 0.10, float(q.k) * 1.03], [s + 0.20, q.k]]
		a["w"] = [[0.16, 1.0], [0.46, 0.0], [s - 0.42, 0.0], [s - 0.04, 1.0]]
		a["ay"] = [[0.0, a.ay[-1][1]], [0.2, 0.0]] + a.ay + [[LEN - 0.15, a.ay[-1][1]]]
		var out := signf(q.y)
		a["look"] = [[0.40, 0.0], [0.62, 0.22 * out], [0.95, 0.22 * out], [1.12, -0.30 * out], [1.38, -0.30 * out], [1.55, 0.0]]
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		acts.append(Q.compile(a))

static func rob(c: Dictionary, t: float) -> Dictionary:
	var n := floorf((t - float(c.o)) / LEN)
	return Q.actor(c, t - float(c.o) - n * LEN, ground(t) - Vector2(D * n, 0))

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return rob(c, t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	for c: Dictionary in acts:
		var o: float = c.o
		var n := floorf((t - o) / LEN)
		var g := func(x): return ground(x + o)
		R.shots(S, T, t - o - n * LEN, LEN, c.shots, c.tr, func(t0): return R.rifle_muzzle(Q.actor(c, t0, ground(t0 + o))), g)
		Q.kickup(S, c, t - o - n * LEN, ground(t) - Vector2(D * n, 0))
