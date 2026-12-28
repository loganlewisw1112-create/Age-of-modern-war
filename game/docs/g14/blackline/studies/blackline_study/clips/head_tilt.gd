extends RefCounted
## Something moved in front of its feet. It looks down, tilts its head slowly, holds far too long, tilts one notch further, straightens in a snap. R.ready to R.ready.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")      # trk: smooth tracks
const W = preload("walk.gd")          # carry: rifle rides on the chest
const LEN := 4.6

static func info() -> Dictionary:
	return {"title": "Head tilt", "len": LEN, "loop": false, "cw": 42, "ch": 34, "py": 0.78}

static func ring(t: float, t0: float, f: float, tau: float) -> float:
	var d := t - t0
	return 0.0 if d <= 0.0 else sin(d * f) * exp(-d / tau)

static func pose(t: float) -> Dictionary:
	if t <= 0.0 or t >= LEN:
		return R.ready()
	var p := R.ready()
	var live := R.ss(0.0, 0.3, t) * (1.0 - R.ss(LEN - 0.35, LEN, t))
	var br := sin(t * 3.1) * live
	# the eye finds it first, the neck follows down, then the tilt creeps in; a second small notch late in the hold
	var look: float = H.trk([[0.18, 0.0], [0.30, 0.30], [0.36, 0.30], [0.62, 1.0], [3.62, 1.0], [3.80, 0.35], [3.96, 0.0]], t)
	var tilt: float = H.trk([[0.92, 0.0], [1.30, 0.30], [2.02, 0.80], [2.30, 0.84], [2.96, 0.84], [3.05, 1.06], [3.13, 1.0], [3.58, 1.0], [3.74, 0.0]], t)
	var lean: float = H.trk([[0.45, 0.0], [1.10, 0.35], [2.10, 1.0], [3.05, 1.0], [3.55, 1.05], [3.95, 0.05], [4.10, -0.05], [4.35, 0.0]], t)
	var hip: float = H.trk([[0.60, 0.0], [2.00, 1.0], [3.66, 1.0], [4.16, 0.0]], t)
	var snap := ring(t, 3.74, 26.0, 0.10) * (1.0 - R.ss(4.2, LEN, t))
	p.pel = (p.pel as Vector3) + Vector3(-0.020 * lean, 0.034 * hip, -0.026 * hip + 0.0015 * br)
	p.pyaw = 0.05 * hip
	p.proll = -0.050 * hip
	p.ppitch = -0.05 * lean
	p.cyaw = float(p.cyaw) - 0.10 * lean
	p.cpitch = float(p.cpitch) - 0.200 * lean + 0.004 * br
	p.croll = 0.075 * lean
	p.hyaw = float(p.hyaw) + 0.12 * look + 0.05 * tilt - 0.03 * snap
	p.hpitch = float(p.hpitch) - 0.50 * look + 0.05 * tilt + 0.035 * snap
	p.hroll = 0.52 * tilt + 0.02 * snap + 0.006 * br
	p.hoff = Vector3(0.056, 0.0, -0.026) * look + Vector3(0.012, -0.030, -0.006) * tilt
	W.carry(p, R.ready(), Vector3(0, 0, 0.002 * br), -0.05 * lean)
	# one finger-width of life in the gun: the muzzle drifts toward the thing it looks at
	p.rd = R._dir(p.rd, Vector3(0.70, -0.30, -0.66), 0.45 * lean)
	H.reach(p)
	return p
