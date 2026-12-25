extends RefCounted
## 90 degrees to the RIGHT in R.ready(). Head snaps round first, chest follows, hips last; right foot opens and plants, left foot pivots on its ball, then steps round.
## No root: the last frame is R.ready() turned by exactly +90 deg about the unit's own centre (feet, hips, gun).
## Game: when the clip ends add +90 deg to the unit's facing and go on with idle / walk / aim in the same frame. A left turn needs its own clip (the rifle side does not mirror).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const LEN := 1.0
const Q := PI / 2.0
const S1 := [0.14, 0.42]     # right foot in the air
const S2 := [0.48, 0.78]     # left foot in the air
const PIV := 0.62            # how far the left foot pivots while it carries the weight (rad)

static func info() -> Dictionary:
	return {"title": "Turn right 90", "len": LEN, "loop": false}

## Rifle and elbows of a rest pose, carried along by the moving chest.
static func carry(p: Dictionary, rest: Dictionary, shift := Vector3.ZERO, tip := 0.0) -> void:
	var a: Dictionary = R.frames(rest).chest
	var b: Dictionary = R.frames(p).chest
	var X: Vector3 = B.bd(a, Vector3(1, 0, 0))
	var Y: Vector3 = B.bd(a, Vector3(0, 1, 0))
	var Z: Vector3 = B.bd(a, Vector3(0, 0, 1))
	var o: Vector3 = B.bp(a, Vector3.ZERO)
	var loc := func(v: Vector3) -> Vector3: return Vector3(v.dot(X), v.dot(Y), v.dot(Z))
	p.rp = B.bp(b, loc.call((rest.rp as Vector3) - o) + shift)
	for k in ["rd", "ru", "polel", "poler"]:
		p[k] = B.bd(b, loc.call(rest[k]))
	p.rd = ((p.rd as Vector3).normalized() + Vector3(0, 0, tip)).normalized()
	p.lgrip = rest.lgrip

static func rz(v: Vector3) -> Vector3:
	return Vector3(-v.y, v.x, v.z)

static func pose(t: float) -> Dictionary:
	var a := R.ready()
	var d := R.ready()
	var over := sin(PI * clampf((t - 0.66) / 0.34, 0.0, 1.0))
	var head := 0.74 * (1.0 - pow(1.0 - R.ss(0.0, 0.20, t), 1.5)) + 0.26 * R.ss(0.22, 0.60, t)
	var chest := R.ss(0.06, 0.70, t) + 0.020 * over
	var hips := R.ss(0.13, 0.82, t)
	d.hyaw = a.hyaw + Q * head
	d.hpitch = a.hpitch - 0.04 * sin(PI * clampf(t / 0.7, 0.0, 1.0))
	d.hroll = 0.09 * sin(PI * clampf(t / 0.45, 0.0, 1.0))
	d.cyaw = a.cyaw + Q * chest
	d.cpitch = a.cpitch - 0.07 * sin(PI * clampf((t - 0.05) / 0.80, 0.0, 1.0))
	d.croll = 0.07 * sin(PI * clampf((t - 0.05) / 0.60, 0.0, 1.0))          # leans into the turn
	d.pyaw = Q * hips
	d.ppitch = -0.05 * sin(PI * clampf(t / 0.85, 0.0, 1.0))
	# weight: onto the left leg, then onto the right, then centred
	d.pel = R.curve([[0.0, a.pel], [0.20, Vector3(0.045, -0.085, 1.085)], [0.36, Vector3(0.030, -0.085, 1.080)], [0.56, Vector3(-0.085, -0.050, 1.078)], [0.70, Vector3(-0.065, -0.030, 1.085)], [0.86, Vector3(0.006, 0.0, 1.104)], [LEN, a.pel]], t)
	# right foot: heel peels, opens, plants facing its final way
	var r1 := rz(a.fr)
	var s := clampf((t - S1[0]) / (S1[1] - S1[0]), 0.0, 1.0)
	var w := R.ss(0.0, 1.0, s)
	if t < S1[0]:
		var q := -0.32 * R.ss(0.05, S1[0], t)
		d.fr = (a.fr as Vector3) + R.fwd(a.fryaw, 0.0) * 0.135 - R.fwd(a.fryaw, q) * 0.135
		d.frpitch = q
		d.cr = "ball"
	else:
		var f0: Vector3 = (a.fr as Vector3) + R.fwd(a.fryaw, 0.0) * 0.135 - R.fwd(a.fryaw, -0.32) * 0.135
		d.fr = f0.lerp(r1, w) + Vector3(-0.045 * sin(PI * w), 0.02 * sin(PI * w), 0.062 * pow(sin(PI * pow(s, 0.8)), 1.2))
		d.fryaw = a.fryaw + Q * R.ss(0.0, 0.92, s)
		d.frpitch = -0.32 * (1.0 - R.ss(0.0, 0.55, s)) + 0.10 * R.ss(0.45, 0.8, s) * (1.0 - R.ss(0.85, 1.0, s))
		d.cr = "flat" if s >= 1.0 else ""
	# left foot: pivots on the ball under load, then steps round
	var y0: float = a.flyaw
	var bl: Vector3 = (a.fl as Vector3) + R.fwd(y0, 0.0) * 0.135
	var piv := R.ss(0.18, S2[0], t)
	var qp := -0.10 * sin(PI * clampf((t - 0.18) / 0.28, 0.0, 1.0)) - 0.34 * R.ss(0.36, S2[0], t)
	var s2 := clampf((t - S2[0]) / (S2[1] - S2[0]), 0.0, 1.0)
	if s2 <= 0.0:
		d.flyaw = y0 + PIV * piv
		d.flpitch = qp
		d.fl = bl - R.fwd(d.flyaw, qp) * 0.135
		d.cl = "ball"
	else:
		var w2 := R.ss(0.0, 1.0, s2)
		d.fl = (bl - R.fwd(y0 + PIV, -0.34) * 0.135).lerp(rz(a.fl), w2) + Vector3(0.055 * sin(PI * w2), 0, 0.066 * pow(sin(PI * pow(s2, 0.85)), 1.2))
		d.flyaw = lerpf(y0 + PIV, y0 + Q, R.ss(0.0, 0.92, s2))
		d.flpitch = -0.34 * (1.0 - R.ss(0.0, 0.55, s2)) + 0.10 * R.ss(0.45, 0.8, s2) * (1.0 - R.ss(0.85, 1.0, s2))
		d.cl = "flat" if s2 >= 1.0 else ""
	carry(d, a, Vector3(0, 0, -0.012 * over), -0.05 * sin(PI * clampf((t - 0.10) / 0.55, 0.0, 1.0)))
	return d
