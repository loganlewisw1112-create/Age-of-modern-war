extends RefCounted
## Fighting retreat, 1 m/s away from the enemy (+x). One backs off dragging a cripple who shoots from its lap; the other four peel in turn: hold and fire,
## turn, run 6.4 m back past the others, turn in on the brakes, down and firing again. Never more than two of them run at once. Loop.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const Drag = preload("drag_cripple.gd")      # 3.2 s loop at 1 m/s: runs twice
const LEN := 6.4
const D := 6.4
const PULL := Vector3(-2.35, 0.05, 0)
const GO := 0.32

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: fighting retreat", "len": LEN, "loop": true, "cw": 150, "ch": 84, "px": 0.47, "py": 0.58}

static func ground(t: float) -> Vector2:
	return Vector2(-D / LEN * t, 0)

## o = its clock (0 = about to go), y lane, x middle of its place in the group, s = stopped again, k kneels, b bursts, ay aim (both in its own time)
static func cast() -> Array:
	return [
		{"o": 0.00, "x": 0.90, "y": -1.95, "s": 3.08, "k": 1.0, "n": 8, "ft": "r", "bow": -0.30, "b": [[3.26, 3], [3.80, 2], [4.30, 2], [4.78, 4], [5.50, 3], [6.06, 2]], "ay": [[3.08, 0.02], [3.62, 0.02], [3.72, -0.08], [4.62, -0.08], [4.72, 0.05], [5.35, 0.05], [5.44, -0.03]]},
		{"o": 1.66, "x": 0.70, "y": 2.50, "s": 3.02, "k": 0.0, "n": 8, "ft": "r", "bow": 0.32, "b": [[3.16, 2], [3.56, 3], [4.06, 3], [4.70, 2], [5.14, 3], [5.86, 3]], "ay": [[3.02, -0.03], [3.40, -0.03], [3.49, 0.09], [4.52, 0.09], [4.62, -0.05], [5.70, -0.05], [5.79, 0.03]]},
		{"o": 3.20, "x": 1.10, "y": -4.05, "s": 3.12, "k": 0.0, "n": 8, "ft": "r", "bow": -0.20, "b": [[3.30, 3], [3.86, 2], [4.26, 3], [4.98, 3], [5.62, 2], [6.02, 2]], "ay": [[3.12, 0.07], [3.70, 0.07], [3.80, -0.05], [4.82, -0.05], [4.92, 0.10], [5.48, 0.10], [5.57, 0.02]]},
		{"o": 4.88, "x": 0.80, "y": 4.60, "s": 3.06, "k": 1.0, "n": 8, "ft": "r", "bow": 0.22, "b": [[3.24, 3], [3.84, 3], [4.40, 3], [5.10, 2], [5.66, 3]], "ay": [[3.06, -0.06], [3.66, -0.06], [3.76, 0.05], [4.94, 0.05], [5.03, -0.09], [5.52, -0.09], [5.61, -0.01]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in cast():
		var a := q.duplicate()
		var s: float = q.s
		# it stands still for the rest of the loop while the group drifts on: centre that spell on x
		var x0 := ground(float(q.o) + (s + GO + LEN) * 0.5 - LEN).x + float(q.x)
		a["go"] = [{"a": GO, "b": s, "n": q.n, "ft": q.ft, "ra": 0.50, "rb": 0.50, "pts": [Vector2(x0, q.y), Vector2(x0 - D * 0.5, float(q.y) + float(q.bow)), Vector2(x0 - D, q.y)]}]
		a["seed"] = float(q.y) * 2.0
		a["hu"] = 1.0
		var out: float = -1.0 if q.ft == "l" else 1.0      # turns over the foot that moves first
		a["h"] = [[GO - 0.10, 0.0], [GO + 0.90, PI * out], [s - 1.06, PI * out], [s - 0.10, 0.0]]
		a["k"] = [[0.10, q.k], [0.48, 0.0], [s - 0.26, 0.0], [s + 0.14, float(q.k) * 1.03], [s + 0.24, q.k]]
		a["w"] = [[0.12, 1.0], [0.36, 0.0], [s - 0.34, 0.0], [s + 0.04, 1.0]]
		a["ay"] = [[0.0, a.ay[-1][1]], [0.2, 0.0]] + a.ay
		a["look"] = [[0.10, 0.0], [0.24, 0.9 * out], [0.80, 0.55 * out], [1.25, 0.0], [s - 1.20, 0.0], [s - 1.02, -1.1 * out], [s - 0.62, -0.9 * out], [s - 0.24, 0.0]]
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		acts.append(Q.compile(a))

static func wrap_(c: Dictionary, t: float) -> Array:      # [local time, where the group is in that lap]
	var n := floorf((t - float(c.o)) / LEN)
	return [t - float(c.o) - n * LEN, ground(t) + Vector2(D * n, 0)]

static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	for p: Dictionary in Drag.squad(t):
		p["root"] = Transform3D(Basis.IDENTITY, PULL) * (p.get("root", Transform3D.IDENTITY) as Transform3D)
		o.append(p)
	for c: Dictionary in acts:
		var w := wrap_(c, t)
		o.append(Q.actor(c, w[0], w[1]))
	return o

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var n := S.size()
	Drag.effects(S, T, t)
	R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, PULL))
	for c: Dictionary in acts:
		var w := wrap_(c, t)
		var o: float = c.o
		R.shots(S, T, w[0], LEN, c.shots, c.tr, func(t0): return R.rifle_muzzle(Q.actor(c, t0, ground(t0 + o))), func(x): return ground(x + o))
		Q.kickup(S, c, w[0], w[1])
