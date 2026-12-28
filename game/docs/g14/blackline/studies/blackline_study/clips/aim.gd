extends RefCounted
## R.ready() -> R.combat(). Eyes first, hips load onto the back leg, the front foot steps in while the gun comes up; the head drops the last centimetres as the gun meets the eye.
## The front foot does all the stepping, so the body travels GO metres (ground): move the unit by that much, or play it as a 0.23 m root move.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const LEN := 0.64
const GO := Vector2(0.23392, -0.00565)   # keeps the ball of the back foot exactly where it stood

static func info() -> Dictionary:
	return {"title": "Aim", "len": LEN, "loop": false}

static func go(t: float) -> float:
	return R.ss(0.03, 0.40, t)

static func ground(t: float) -> Vector2:
	return GO * go(t)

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

## fast start, soft landing
static func hit(a: float, b: float, t: float) -> float:
	var s := clampf((t - a) / (b - a), 0.0, 1.0)
	return lerpf(R.ss(0.0, 1.0, s), 1.0 - pow(1.0 - s, 3.0), 0.45)

## little spring after time a, exactly zero at the end of the clip
static func ring(a: float, t: float) -> float:
	var d := t - a
	return 0.0 if d <= 0.0 else exp(-d / 0.065) * sin(d * 34.0) * (1.0 - R.ss(0.50, LEN, t))

static func pose(t: float) -> Dictionary:
	var a := R.ready()
	var b := R.combat()
	var hips := R.ss(0.04, 0.38, t)
	var chest := hit(0.07, 0.37, t)
	var look := hit(0.0, 0.13, t)
	var nod := R.ss(0.15, 0.36, t)
	var gun := hit(0.06, 0.36, t)
	var load := sin(PI * clampf(t / 0.24, 0.0, 1.0))
	var d := {"cl": "", "cr": "ball", "lgrip": lerpf(a.lgrip, b.lgrip, R.ss(0.10, 0.34, t))}
	d.pel = (a.pel as Vector3).lerp(b.pel, hips) + Vector3(0.0, 0.022 * load, -0.016 * load - 0.020 * ring(0.33, t))
	for k in ["pyaw", "ppitch"]:
		d[k] = lerpf(a[k], b[k], hips)
	d["proll"] = 0.05 * load
	for k in ["cyaw", "cpitch"]:
		d[k] = lerpf(a[k], b[k], chest)
	d.cpitch += -0.035 * ring(0.33, t)
	d["croll"] = 0.0
	d.hyaw = lerpf(a.hyaw, b.hyaw, look)
	d.hpitch = lerpf(a.hpitch, -0.05, look * (1.0 - nod)) if nod <= 0.0 else lerpf(lerpf(a.hpitch, -0.05, look), b.hpitch, nod)
	d["hroll"] = lerpf(a.hroll, b.hroll, nod)
	d["hoff"] = (a.hoff as Vector3).lerp(b.hoff, nod)
	# back foot: turns on its ball
	var g := GO * go(t)
	var y1 := lerpf(a.fryaw, b.fryaw, hips)
	var q := -0.20 * sin(PI * hips)
	var ball: Vector3 = (a.fr as Vector3) + R.fwd(a.fryaw, 0.0) * 0.135 - Vector3(g.x, g.y, 0)
	d["fryaw"] = y1
	d["frpitch"] = q
	d["fr"] = ball - R.fwd(y1, q) * 0.135
	if t <= 0.03 or t >= 0.42:
		d.cr = "flat"
	# front foot: one quick low step
	var s := clampf((t - 0.05) / 0.25, 0.0, 1.0)
	var w := R.ss(0.0, 1.0, s)
	var p0: Vector3 = a.fl
	var p1: Vector3 = (b.fl as Vector3) + Vector3(GO.x, GO.y, 0)
	d["fl"] = p0.lerp(p1, w) + Vector3(0, 0, 0.060 * pow(sin(PI * pow(s, 0.85)), 1.3)) - Vector3(g.x, g.y, 0)
	d["flyaw"] = lerpf(a.flyaw, b.flyaw, w)
	d["flpitch"] = -0.30 * sin(PI * clampf(s / 0.55, 0.0, 1.0)) * (1.0 - s) + 0.12 * R.ss(0.45, 0.8, s) * (1.0 - R.ss(0.86, 1.0, s))
	if s <= 0.0 or s >= 1.0:
		d.cl = "flat"
	# rifle: rides the chest, then sweeps up into the eye line
	var low := d.duplicate()
	carry(low, a)
	var lg: float = d.lgrip
	var pit := 0.030 * ring(0.33, t)
	var top := d.duplicate()
	R.sight(top, Vector3(cos(pit), 0, sin(pit)), 0.010 * maxf(0.0, ring(0.34, t)))
	d["rp"] = (low.rp as Vector3).lerp(top.rp, gun) + Vector3(0.05, 0.0, -0.03) * sin(PI * gun)
	d["rd"] = R._dir(low.rd, top.rd, gun)
	d["ru"] = R._dir(low.ru, top.ru, gun)
	d["polel"] = (low.polel as Vector3).normalized().lerp(b.polel, gun)
	d["poler"] = (low.poler as Vector3).normalized().lerp(b.poler, gun)
	d.lgrip = lg
	return R.full(d)
