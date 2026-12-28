extends RefCounted
## Loading the pods, calm. A staging area; the ship stands on its legs, all six pods in their collars. The ship's own claws carry the six pods out and press them into the ground, let go, go back up.
## All 12 Blacklines step off together and walk to their pods, stop on their marks, the petals fall. They back in, sit, and then it ripples front to rear, half a second apart: plates draw the pair in,
## petals shut, claws take the ring, pull the pod out and lock it into its collar. The hull settles on its legs with every one. Red light runs along the pods, thrusters light, it lifts and leaves. Two guards stay.
## One-shot. Hoists, pods and boarding live in ../pod_hoist.gd (shared with ship_pods_load_combat).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const P = preload("../pod2.gd")
const W = preload("../pod_hoist.gd")
const FX = preload("../ship_fx.gd")
const Q = preload("squad_patrol.gd")
const M = R.M
const LEN := 19.0
const ORDER := [3, 0, 4, 1, 5, 2]
const LIT := [13.20, 12.65, 12.35, 12.95]      # front right, front left, rear right, rear left
const UP := 14.55              # weight off the legs
const RIPPLE := 13.45          # red light runs along the pods, front to rear

static func info() -> Dictionary:
	return {"title": "Loading the pods", "len": LEN, "loop": false, "cw": 300, "ch": 200, "px": 0.47, "py": 0.59, "views": [315, 0], "K": 6}

static var plans: Array = []
static func pods() -> Array:
	if plans.is_empty():
		for k in 6:
			var d := 0.25 + 0.11 * k
			var o := 4.45 + 0.07 * k
			var n := 6.05 + 0.09 * k
			var p := 7.35 + 0.50 * k
			plans.append({"slot": ORDER[k], "down": [d, d + 1.55], "open": [o, o + 0.62], "on": [n, n + 0.16 - 0.06 * (k % 3)], "pull": [p, p + 1.0], "shut": [p + 0.90, p + 1.62], "claw": [p + 1.30, p + 1.95], "lift": [p + 2.18, p + 3.55]})
	return plans

# ================================================================ the ship
static func path() -> Dictionary:
	return FX.path("podsload", [[0, 0, 0, 0, 0], [UP - 0.70, 0, 0, 0, 0], [UP, 0, 0, 0.15, 0], [UP + 0.50, 0, 0, 0.36, 0], [15.95, 0.2, 0, 3.4, 0], [16.75, 0.8, 0, 4.3, 0], [17.55, 5.5, -0.2, 4.9, -3], [18.4, 18.5, -2.0, 6.3, -13], [19.2, 36.5, -7.6, 8.2, -23], [20.3, 68.0, -26.0, 11.0, -36]], LEN, {"out": true, "mass": 0.34, "nose": 0.75})

static func ground(t: float) -> Vector2:
	return FX.travel(path(), t) * 0.20 * R.ss(16.9, LEN, t)

static func shipx(t: float) -> Transform3D:
	var st := FX.fly(path(), t)
	return hull(t, st.X, W.sag(pods(), t))

static func hull(t: float, X: Transform3D, g: Vector2) -> Transform3D:      # g = W.sag(): how the hull sits under its pods
	var free: float = R.ss(UP - 0.65, UP + 0.20, t)      # thrust takes the weight off the legs
	var roll: float = R.curve([[UP - 0.60, 0.0], [UP - 0.25, 0.020], [UP + 0.07, -0.016], [UP + 0.40, 0.012], [UP + 0.90, -0.006], [UP + 1.40, 0.0]], t)
	var nose: float = R.curve([[UP - 0.50, 0.0], [UP - 0.10, 0.013], [UP + 0.27, 0.004], [UP + 0.57, 0.015], [UP + 1.30, -0.005], [UP + 1.90, 0.0]], t)
	var v := ground(t)
	var Y := Transform3D(Basis(Vector3(0, 1, 0), -nose) * Basis(Vector3(1, 0, 0), g.y * (1.0 - free) - roll), Vector3(-v.x, -v.y, -g.x * (1.0 - free))) * X
	return FX.shake(Y, t, 0.7 * R.ss(12.4, 13.4, t) + 1.5 * R.ss(UP - 0.6, UP + 0.2, t) * (1.0 - 0.8 * R.ss(UP + 0.6, UP + 1.6, t)))

static func state(t: float) -> Dictionary:
	return leaving(t, W.sag(pods(), t))

static func leaving(t: float, g: Vector2) -> Dictionary:      # also used by ship_pods_load_combat, with its own pods and its own clock
	var st := FX.fly(path(), t)
	st["X"] = hull(t, st.X, g)
	st["pod"] = [2.0, 2.0, 2.0, 2.0, 2.0, 2.0]
	st["fine"] = 0.0
	var pl: Array = []
	var tl: Array = []
	for i in 4:
		var a := t - float(LIT[i])
		var base := FX.light_up(a) + R.ss(UP - 0.85, UP + 0.25, t) * 0.45 + 0.03 * sin(t * 9.0 + i * 1.7) * R.ss(UP - 1.0, UP - 0.4, t) * (1.0 - R.ss(UP + 0.6, UP + 1.3, t))
		pl.append(lerpf(base, st.plumes[i], R.ss(UP + 0.0, UP + 0.9, t)))
		var b: float = t - 11.45 - 0.13 * [2, 0, 3, 1][i]      # nozzles run through their travel before they are lit
		tl.append(0.5 * sin(clampf(b / 0.62, 0.0, 1.0) * TAU) + float(st.tilts[i]) * R.ss(UP + 0.55, UP + 1.15, t))
	st["plumes"] = pl
	st["tilts"] = tl
	st["wake"] = 1.0
	st["gear"] = clampf(1.0 - (t - 15.85) / 1.5, 0.0, 1.0)
	st["guns"] = {"rear_l": Vector2(-PI * 0.80 + 0.22 * sin(t * 0.7), 0.04), "rear_r": Vector2(PI * 0.74 + 0.30 * sin(t * 0.55 + 1.0), 0.05 + 0.03 * sin(t * 0.9)),
		"chin": Vector2(0.42 * sin(t * 0.5 - 0.6), -0.16 + 0.05 * sin(t * 0.8))}
	return st

# ================================================================ the squad
static func v(x: float, y: float) -> Vector2:
	return Vector2(x, y)

## Ways to the marks. Four come under the belly, two from the front, two from the rear: their marks lie between the rows. The other eight walk in from both sides.
static func ways(slot: int, w: int) -> Dictionary:
	var s := -1.0 if slot < 3 else 1.0
	var j := 0.0 if slot < 3 else 1.0
	match (slot % 3) * 2 + w:
		0: return {"a": 0.75 + 0.10 * j, "b": 4.05 + 0.12 * j, "lead": false, "turn": 1.0, "rb": 1.0, "pts": [v(6.9 + 0.5 * j, 0.62 * s), v(4.0, 0.70 * s), v(1.3, 0.72 * s), v(-0.25, 1.05 * s)]}
		1: return {"a": 0.70 + 0.13 * j, "b": 4.20 - 0.15 * j, "pts": [v(5.2, 9.3 * s), v(4.75, 5.6 * s)]}
		2: return {"a": 0.85 + 0.10 * j, "b": 4.30 - 0.12 * j, "pts": [v(-5.4, 10.4 * s), v(-4.9, 7.0 * s)]}
		3: return {"a": 0.78 + 0.12 * j, "b": 4.12 + 0.10 * j, "pts": [v(2.6, 10.2 * s), v(2.3, 7.0 * s)]}
		4: return {"a": 0.72 + 0.14 * j, "b": 4.35 - 0.10 * j, "pts": [v(-9.2, 8.9 * s), v(-8.6, 5.5 * s), v(-7.6, 2.9 * s)]}
	return {"a": 0.80 + 0.10 * j, "b": 4.25 + 0.08 * j, "lead": false, "turn": 1.0, "rb": 1.0, "pts": [v(-9.0 - 0.5 * j, 0.60 * s), v(-6.0, 0.70 * s), v(-3.5, 0.72 * s), v(-2.0, 1.05 * s)]}

static var acts: Array = []
static var guards: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in pods():
		var a: Array = []
		for w in 2:
			a.append(W.walker(q, w, [ways(q.slot, w)], {}))
		acts.append(a)
	guards = [Q.compile({"at": v(11.2, 8.6), "seed": 1.0, "h": [[0.0, 0.75], [12.6, 0.75], [13.3, 0.55]], "lo": [[0.0, 1.0]], "w": [[0.0, 0.0], [1.6, 0.0], [2.2, 1.0], [5.6, 1.0], [6.2, 0.0], [8.8, 0.0], [9.3, 1.0]], "k": [[0.0, 0.0], [13.0, 0.0], [13.9, 1.0]], "ay": [[0.0, -0.25], [2.2, -0.30], [3.6, 0.35], [6.4, 0.40], [7.6, 0.0], [9.6, -0.05], [10.8, -0.45], [13.0, -0.40], [14.2, 0.1]]}),
		Q.compile({"at": v(-11.3, 10.2), "seed": 4.0, "h": [[0.0, 2.35]], "lo": [[0.0, 1.0]], "w": [[0.0, 0.0], [6.0, 0.0], [6.5, 1.0], [8.9, 1.0], [9.5, 0.0], [13.2, 0.0], [13.8, 1.0]], "k": [[0.0, 0.0], [13.3, 0.0], [14.2, 1.0]], "ay": [[0.0, 0.1], [6.0, 0.1], [6.6, -0.35], [8.8, -0.25], [9.8, 0.1]], "look": [[0.0, 0.5], [1.6, 0.55], [2.1, -0.5], [4.6, -0.4], [5.1, 0.1], [6.0, -0.3], [9.4, -0.2], [10.0, 0.6], [12.4, 0.55], [12.9, -0.4]]})]

static func squad(t: float) -> Array:      # the pair that is shut in first stands last in the list
	setup()
	var g := ground(t)
	var o: Array = guards.map(func(c): return Q.actor(c, t, g))
	for k in range(5, -1, -1):
		var q: Dictionary = pods()[k]
		if t < float(q.shut[1]):
			for w in 2:
				o.append(W.boarder(q, w, acts[k][w], t, shipx(t)))
	return o

# ================================================================ drawing
static func hardware(S: Array, T: Dictionary, t: float) -> void:
	var X := shipx(t)
	for q: Dictionary in pods():
		W.pod(S, T, q, t, X)
		W.hoist(S, T, q, t, X)

static func scenery(S: Array, T: Dictionary, o: Vector3) -> void:
	var crate := [Color8(38, 42, 36), Color8(54, 60, 50), Color8(70, 78, 64), Color8(86, 95, 78), Color8(104, 114, 95), Color8(136, 146, 124)]
	for q: Array in [[Vector3(-13.6, 9.8, 0.45), Vector3(0.75, 0.5, 0.45)], [Vector3(-13.9, 11.0, 0.45), Vector3(0.75, 0.5, 0.45)], [Vector3(-13.7, 10.3, 1.25), Vector3(0.6, 0.45, 0.35)], [Vector3(12.6, -9.8, 0.5), Vector3(0.9, 0.6, 0.5)], [Vector3(14.7, -9.4, 0.5), Vector3(0.9, 0.6, 0.5)], [Vector3(-14.5, -9.5, 0.45), Vector3(1.6, 0.4, 0.45)]]:
		R.block(S, T, (q[0] as Vector3) + o, q[1], crate, 0.05)
	for q: Vector3 in [Vector3(13.2, 5.8, 0), Vector3(13.9, 6.3, 0), Vector3(11.0, -10.3, 0)]:
		M.cyl(M.part(S, 0), T, q + o + Vector3(0, 0, 0.45), Vector3(0, 0, 1), 0.30, 0.45, 12, B.PH)

static func props(S: Array, T: Dictionary, t: float) -> void:
	W.seed_tubes()
	FX.shadow(S, state(t))
	var n := S.size()
	hardware(S, T, t)
	K.shadow_only(S, n)
	var g := ground(t)
	var o := Vector3(-g.x, -g.y, 0)
	for q: Dictionary in pods():
		W.hole(S, T, q, t, o)
	scenery(S, T, o)

static func ripple(S: Array, t: float, X: Transform3D, t0: float) -> void:
	var pt := M.part(S, 8)
	for i in 6:
		W.latches(pt, X * D.pod_slot(i) * P.HANG, t - t0 - 0.16 * (i % 3) - 0.04 * (i / 3), 0.018, 0.75)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	W.seed_tubes()
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		var g0 := ground(t)
		scenery(S, T, Vector3(-g0.x, -g0.y, 0))
	var st := state(t)
	FX.ship(S, T, st)
	hardware(S, T, t)
	for q: Dictionary in pods():
		W.kick(S, q, t)
		W.glows(S, T, q, t, st.X)
	ripple(S, t, st.X, RIPPLE)
	if t > 12.0:
		for i in 4:
			FX.light_up_fx(S, st, i, t - float(LIT[i]))
		FX.downwash(S, T, t, state, ground)
