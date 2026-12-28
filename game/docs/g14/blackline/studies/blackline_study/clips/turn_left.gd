extends RefCounted
## 90 degrees to the LEFT in R.ready(). Head snaps round first, chest and gun follow, hips last; the front (left) foot swings back and plants open,
## the right foot drives and pivots on its ball, then steps round into the lead-side place.
## No root: the last frame is R.ready() turned by exactly -90 deg about the unit's own centre.
## Game: when the clip ends add -90 deg to the unit's facing and go on with idle / walk / aim in the same frame.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const LEN := 1.0
const Q := -PI / 2.0
const S1 := [0.13, 0.41]     # left foot in the air
const S2 := [0.47, 0.78]     # right foot in the air
const PIV := -0.66           # how far the right foot pivots while it carries the weight (rad)
const PEEL := -0.30
const PUSH := -0.38

static func info() -> Dictionary:
	return {"title": "Turn left 90", "len": LEN, "loop": false}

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
	return Vector3(v.y, -v.x, v.z)

static func bump(a: float, b: float, t: float) -> float:
	return sin(PI * clampf((t - a) / (b - a), 0.0, 1.0))

static func pose(t: float) -> Dictionary:
	var a := R.ready()
	var d := R.ready()
	var over := bump(0.66, LEN, t)
	var head := 0.72 * (1.0 - pow(1.0 - R.ss(0.0, 0.20, t), 1.5)) + 0.28 * R.ss(0.20, 0.58, t)
	var chest := R.ss(0.06, 0.70, t) + 0.020 * over
	var hips := R.ss(0.13, 0.82, t)
	d.hyaw = a.hyaw + Q * head
	d.hpitch = a.hpitch - 0.04 * bump(0.0, 0.7, t)
	d.hroll = -0.09 * bump(0.0, 0.45, t)
	d.cyaw = a.cyaw + Q * chest
	d.cpitch = a.cpitch - 0.08 * bump(0.05, 0.85, t)
	d.croll = -0.07 * bump(0.05, 0.65, t)
	d.pyaw = Q * hips
	d.ppitch = -0.05 * bump(0.0, 0.85, t)
	# weight: back onto the right leg, over to the planted left, then centred
	d.pel = R.curve([[0.0, a.pel], [0.19, Vector3(-0.030, 0.085, 1.085)], [0.35, Vector3(-0.035, 0.075, 1.078)], [0.55, Vector3(-0.085, -0.045, 1.076)], [0.70, Vector3(-0.060, -0.030, 1.085)], [0.86, Vector3(0.006, 0.0, 1.104)], [LEN, a.pel]], t)
	# left foot: heel peels, swings back, plants facing its final way
	var bl: Vector3 = (a.fl as Vector3) + R.fwd(a.flyaw, 0.0) * 0.135
	var s := clampf((t - S1[0]) / (S1[1] - S1[0]), 0.0, 1.0)
	if s <= 0.0:
		var q := PEEL * R.ss(0.04, S1[0], t)
		d.fl = bl - R.fwd(a.flyaw, q) * 0.135
		d.flpitch = q
		d.cl = "ball"
	else:
		var w := R.ss(0.0, 1.0, s)
		d.fl = (bl - R.fwd(a.flyaw, PEEL) * 0.135).lerp(rz(a.fl), w) + Vector3(-0.015, -0.050, 0) * sin(PI * w) + Vector3(0, 0, 0.062 * pow(sin(PI * pow(s, 0.8)), 1.2))
		d.flyaw = a.flyaw + Q * R.ss(0.0, 0.92, s)
		d.flpitch = PEEL * (1.0 - R.ss(0.0, 0.55, s)) + 0.10 * R.ss(0.45, 0.8, s) * (1.0 - R.ss(0.85, 1.0, s))
		d.cl = "flat" if s >= 1.0 else ""
	# right foot: pivots on the ball under load, pushes off, steps round
	var y0: float = a.fryaw
	var br: Vector3 = (a.fr as Vector3) + R.fwd(y0, 0.0) * 0.135
	var s2 := clampf((t - S2[0]) / (S2[1] - S2[0]), 0.0, 1.0)
	if s2 <= 0.0:
		var qp := -0.10 * bump(0.16, 0.44, t) + PUSH * R.ss(0.34, S2[0], t)
		d.fryaw = y0 + PIV * R.ss(0.16, S2[0], t)
		d.frpitch = qp
		d.fr = br - R.fwd(d.fryaw, qp) * 0.135
		d.cr = "ball"
	else:
		var w2 := R.ss(0.0, 1.0, s2)
		d.fr = (br - R.fwd(y0 + PIV, PUSH) * 0.135).lerp(rz(a.fr), w2) + Vector3(0.030, 0.040, 0) * sin(PI * w2) + Vector3(0, 0, 0.068 * pow(sin(PI * pow(s2, 0.85)), 1.2))
		d.fryaw = lerpf(y0 + PIV, y0 + Q, R.ss(0.0, 0.92, s2))
		d.frpitch = PUSH * (1.0 - R.ss(0.0, 0.55, s2)) + 0.10 * R.ss(0.45, 0.8, s2) * (1.0 - R.ss(0.85, 1.0, s2))
		d.cr = "flat" if s2 >= 1.0 else ""
	# the muzzle side leads this turn: the gun lifts a little so it clears the left thigh as that leg swings under it
	carry(d, a, Vector3(0.015 * bump(0.08, 0.70, t), 0, -0.010 * over), 0.10 * bump(0.05, 0.70, t))
	return d
