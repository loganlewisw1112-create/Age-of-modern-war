extends RefCounted
## A dead statue. Only the eye comes on. The head lifts and turns to the viewer, stares, and then the weapon comes up. Ends exactly in R.combat() (moves aim.gd's 0.23 m).
## Starts in the feet, hips and rifle of R.ready() with the head hanging and every light out.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const W = preload("walk.gd")
const A = preload("aim.gd")
const LEN := 4.6
const UP := 3.62           # the weapon starts to move
const SLOW := 1.18         # raised a little slower than in a fight: certain, not hurried

static func info() -> Dictionary:
	return {"title": "Dormant wake", "len": LEN, "loop": false, "cw": 48, "ch": 34, "py": 0.78}

static func at(t: float) -> float:
	return clampf((t - UP) / SLOW, 0.0, A.LEN)

static func ground(t: float) -> Vector2:
	return A.ground(at(t))

static func eye(t: float) -> float:
	for q: Array in [[0.90, 0.0], [0.94, 0.45], [1.10, 0.0], [1.14, 0.30], [1.18, 0.0]]:
		if t < float(q[0]):
			return q[1]
	return H.trk([[1.18, 0.0], [1.60, 0.70], [2.6, 0.85], [UP, 1.0]], t)

static func pose(t: float) -> Dictionary:
	if t >= UP + A.LEN * SLOW + 0.05:
		return R.combat()
	var p: Dictionary = R.ready() if t <= UP else R.full(A.pose(at(t)))
	var w := 1.0 - R.ss(UP, UP + 0.20, t)          # what is left of the statue
	var yaw: float = H.trk([[0.0, -0.34], [1.86, -0.34], [1.93, -0.28], [2.02, -0.29], [2.62, 0.68], [2.72, 0.74], [2.84, 0.72], [UP, 0.72]], t)
	var pit: float = H.trk([[0.0, -0.34], [1.86, -0.34], [1.93, -0.27], [2.02, -0.29], [2.40, -0.18], [2.66, -0.12], [2.80, -0.15], [3.30, -0.17]], t)
	var rol: float = H.trk([[0.0, 0.06], [1.93, 0.06], [2.50, -0.05], [2.75, 0.0], [3.02, 0.0], [3.12, 0.10], [UP, 0.10]], t)
	var up: float = H.trk([[0.0, 0.0], [2.05, 0.0], [2.75, 1.0]], t)
	var brace: float = H.trk([[3.30, 0.0], [UP, 1.0]], t) * w
	if w > 0.0:
		p.hyaw = lerpf(p.hyaw, yaw, w)
		p.hpitch = lerpf(p.hpitch, pit, w)
		p.hroll = lerpf(p.hroll, rol, w)
		p.hoff = (p.hoff as Vector3).lerp(Vector3(0.030, 0, -0.040) * (1.0 - up), w)
	if t <= UP:      # shoulders sag while it is off; the spine draws up a beat after the head
		var sag := 1.0 - R.ss(2.35, 2.95, t)
		p.cpitch = float(p.cpitch) - 0.10 * sag - 0.02 * brace
		p.cyaw = float(p.cyaw) + 0.07 * R.ss(2.30, 3.0, t) * (1.0 - R.ss(3.30, UP, t))
		p.pel = (p.pel as Vector3) + Vector3(-0.012, 0, -0.018) * sag
		p.ppitch = -0.04 * sag
		W.carry(p, R.ready())
		H.reach(p)
	p.lit = R.ss(UP - 0.10, UP + 0.02, t)
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var e := eye(t)
	if t >= UP or e <= 0.0:
		return
	var F: Dictionary = R.frames(pose(t), T).head      # the eye alone: everything else is still dark
	B.lit = e
	B.lamp(R.M.part(S, 5), F, Vector3(0.113, -0.032, 0.041), Vector3(1, 0, 0), 0.019, 3.0)
	B.lit = 1.0
	var pt := R.M.part(S, 8)      # a breath of red on the dead face
	var c: Vector3 = B.bp(F, Vector3(0.150, -0.032, 0.036))
	R.puff(pt, c, 0.030, Color(1.0, 0.20, 0.12, 0.45 * e))
	R.puff(pt, c, 0.085, Color(1.0, 0.12, 0.07, 0.20 * e))
