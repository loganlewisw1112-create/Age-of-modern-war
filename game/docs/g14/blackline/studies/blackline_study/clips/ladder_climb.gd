extends RefCounted
## Fast ladder climb, two rungs per reach, left hand with right foot. Rifle locked on the back. Loop, one full cycle (0.60 m up).
## The body stays in place and the ladder runs down: raise the unit by climb(t). Phase 0 = left hand and right foot take their rung.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 0.72
const RUNG := 0.30
const XL := 0.36             # ladder plane
const YR := 0.215            # rails
const HD := 0.60             # part of the cycle a hand holds
const FD := 0.66
const HZ := 2.20             # rung height (body space) where a hand catches; feet land five rungs lower
const RAD := 0.016

static func info() -> Dictionary:
	return {"title": "Ladder climb", "len": LEN, "loop": true, "cw": 44, "ch": 50, "py": 0.86}

## Metres climbed: a surge with every push.
static func climb(t: float) -> float:
	return 0.60 * t / LEN + 0.017 * (sin(2.0 * TAU * (t / LEN - 0.17)) - sin(2.0 * TAU * -0.17))

static func rate(t: float) -> float:
	return (climb(t + 0.002) - climb(t - 0.002)) / 0.004

static func herm(a: float, b: float, m0: float, m1: float, s: float) -> float:
	return a * (2 * s * s * s - 3 * s * s + 1) + m0 * (s * s * s - 2 * s * s + s) + b * (3 * s * s - 2 * s * s * s) + m1 * (s * s * s - s * s)

## Where a limb's rung contact is: [height, swing 0..1 or -1 while holding]. off = its phase shift.
static func limb(t: float, off: float, duty: float, z0: float) -> Array:
	var p := fposmod(t / LEN - off, 1.0)
	var t0 := t - p * LEN                    # moment it took this rung
	if p < duty:
		return [z0 - (climb(t) - climb(t0)), -1.0]
	var s := (p - duty) / (1.0 - duty)
	var tu := t0 + duty * LEN
	var dt := (1.0 - duty) * LEN
	return [herm(z0 - (climb(tu) - climb(t0)), z0, -rate(tu) * dt, -rate(t0 + LEN) * dt, s), s]

static func pose(t: float) -> Dictionary:
	var p := t / LEN
	var w := sin(TAU * (p + 0.10))           # + while the left hand is high and pulling
	var w2 := sin(TAU * (p + 0.02))
	var push := sin(2.0 * TAU * (p - 0.17))
	var d := {"pel": Vector3(-0.165 + 0.012 * push, -0.030 * w2, 1.235),
		"pyaw": -0.10 * w2, "ppitch": -0.10, "proll": -0.11 * w2,
		"cyaw": 0.17 * w, "cpitch": -0.27 - 0.03 * push, "croll": 0.13 * w,
		"hyaw": 0.05 * w, "hpitch": 0.26 + 0.03 * push, "hroll": 0.03 * w, "hoff": Vector3(0.01, 0, 0)}
	for q: Array in [["l", 0.0, -1.0], ["r", 0.5, 1.0]]:
		var k: String = q[0]
		var s: float = q[2]
		var h := limb(t, q[1], HD, HZ)
		var u: float = h[1]
		var c := Vector3(XL, s * 0.135, h[0])
		var low := clampf((HZ - c.z) / 0.36, 0.0, 1.0)
		var x := Vector3(0.80, 0.0, 0.60).lerp(Vector3(0.95, 0, 0.10), low)
		var curl := 0.95
		if u >= 0.0:         # lets go, comes off the rung, reaches past the next one and hooks down on it
			var o := sin(PI * u)
			c += Vector3(-0.105 * pow(o, 0.9), s * 0.035 * o, 0.035 * sin(PI * R.ss(0.45, 1.0, u)))
			curl = 0.95 - 0.70 * R.ss(0.0, 0.18, u) * (1.0 - R.ss(0.86, 1.0, u))
		else:
			K.hold(d, "hand " + k, c)
		d[k + "h"] = K.grab(c, x, Vector3(-x.z, 0, x.x), curl)
		d["pole" + k] = Vector3(-0.35, s * 0.75, -1.0)
		var f := limb(t, float(q[1]) + 0.5, FD, HZ - 5.0 * RUNG)
		u = f[1]
		var z: float = float(f[0]) + RAD
		var a := -0.10 + 0.22 * clampf((HZ - 5.0 * RUNG - float(f[0])) / 0.38, 0.0, 1.0)      # the ankle rolls over the rung as the leg straightens
		var b := Vector3(XL, s * 0.105, z)          # contact: under the ball of the foot
		if u >= 0.0:
			var o := sin(PI * u)
			b += Vector3(-0.150 * pow(o, 0.8), s * 0.02 * o, 0.055 * sin(PI * R.ss(0.35, 1.0, u)))
			a = lerpf(0.12, -0.10, u) - 0.42 * sin(PI * pow(u, 0.7))
		else:
			K.hold(d, "foot " + k, b)
		d["f" + k] = b - R.fwd(s * 0.16, a) * 0.112
		d["f" + k + "yaw"] = s * 0.16
		d["f" + k + "pitch"] = a
		d["k" + k] = Vector3(0.62, s * 0.80, 0.25)      # knees travel outside the rails
	K.on_back(d)
	return R.full(d)

static func boxes(t: float) -> Array:
	return [[Vector3(XL, -YR, 1.7), Vector3(0.02, 0.012, 1.7)], [Vector3(XL, YR, 1.7), Vector3(0.02, 0.012, 1.7)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var h := climb(t)
	for s: float in [-1.0, 1.0]:
		R.block(S, T, Vector3(XL, s * (YR + 0.012), 1.72), Vector3(0.026, 0.012, 1.72), R.STEEL, 0.004)
	for i in range(0, 14):
		var z := i * RUNG + fposmod(HZ - h, RUNG)
		if z < 3.42:
			K.rod(S, T, Vector3(XL, -YR, z), Vector3(XL, YR, z), RAD, R.STEEL)
	for i in range(0, 7):       # wall brackets every second rung: they show the speed
		var z := i * 0.60 + fposmod(HZ + 0.15 - h, 0.60)
		if z < 3.40:
			for s: float in [-1.0, 1.0]:
				R.block(S, T, Vector3(XL + 0.03, s * (YR + 0.014), z), Vector3(0.055, 0.022, 0.030), R.CONCRETE, 0.004)
