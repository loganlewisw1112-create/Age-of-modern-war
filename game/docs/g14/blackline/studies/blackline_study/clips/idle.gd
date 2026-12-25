extends RefCounted
## Standing guard in R.ready(): weight settles onto one leg and back, the head scans in quick exact snaps, everything else holds. Loop, starts and ends at R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const LEN := 4.0
const SCAN := [[0.50, 0.0, 0.50], [1.22, 0.50, 0.38], [1.84, 0.38, -0.52], [2.62, -0.52, -0.66], [3.28, -0.66, 0.0]]   # head snaps: start, from, to (added to the ready head)
const TILT := [[0.50, 0.0, -0.06], [1.22, -0.06, 0.02], [1.84, 0.02, -0.02], [2.62, -0.02, -0.10], [3.28, -0.10, 0.0]]
const SNAP_T := 0.15

static func info() -> Dictionary:
	return {"title": "Idle", "len": LEN, "loop": true}

static func snap(ks: Array, t: float, dur: float) -> float:
	t = fposmod(t, LEN)
	var y := 0.0
	for q: Array in ks:
		if t >= float(q[0]):
			var s := (t - float(q[0])) / dur
			var e := R.ss(0.0, 1.0, s) + 0.05 * sin(PI * clampf((s - 0.8) / 1.2, 0.0, 1.0))   # a hair past, then locked
			y = lerpf(q[1], q[2], e)
	return y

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

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var d := R.ready()
	var w := R.ss(0.75, 1.75, t) - R.ss(2.45, 3.55, t)              # weight onto the right leg and back
	var wc := R.ss(0.90, 1.95, t) - R.ss(2.60, 3.72, t)             # the chest answers later
	var br := 0.5 - 0.5 * cos(TAU * t / LEN * 2.0)                  # hydraulics breathing
	var tw := sin(TAU * t / LEN)
	var body := snap(SCAN, t - 0.08, 0.31)                          # chest drifts after the head
	d.pel += Vector3(0.004 * tw, 0.034 * w, -0.012 * w - 0.003 * br)
	d.pyaw += 0.05 * w
	d.proll = 0.045 * w
	d.cyaw += 0.13 * body
	d.cpitch += -0.012 * wc - 0.010 * br
	d.croll = -0.030 * wc
	d.hyaw += snap(SCAN, t, SNAP_T)
	d.hpitch += snap(TILT, t, SNAP_T)
	d.hroll = 0.05 * snap(SCAN, t - 0.03, SNAP_T)
	carry(d, R.ready(), Vector3(0, 0, -0.004 * br), 0.010 * wc)
	return d
