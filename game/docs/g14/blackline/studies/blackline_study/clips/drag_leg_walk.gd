extends RefCounted
## Right leg dead: the left one steps, the hips heave, the dead foot scrapes after on its edge and is only stood on like a post while the good leg swings. The head never leaves the gun. Loop, three strides (0 = left foot lands).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const C := 1.16
const LEN := 3.48
const D := 0.64            # metres per stride
const SURGE := 0.58        # the body moves in heaves
const PH := 0.09
const OFF := 0.66          # left toe leaves
const SET := 0.60          # dead foot takes the weight ...
const REL := 0.06          # ... until here in the next stride
const XL := 0.30
const XR := -0.40
const SHOTS := [0.34, 0.42, 0.50, 1.52, 1.60, 2.64, 2.72, 2.80]
const SNAPS := [[0.80, 0.0, -0.30], [1.94, -0.30, 0.26], [3.08, 0.26, 0.0]]
const SNAP_T := 0.17
const Z := Vector3(0, 0, 1)

static func info() -> Dictionary:
	return {"title": "Dead leg, still firing", "len": LEN, "loop": true, "cw": 58, "ch": 36, "px": 0.46, "py": 0.74}

static func trav(t: float) -> float:
	var p := t / C
	return D * (p + SURGE / TAU * (cos(TAU * -PH) - cos(TAU * (p - PH))))

static func ground(t: float) -> Vector2:
	return Vector2(trav(t), 0)

static func bas(yaw: float, pitch: float, roll := 0.0) -> Basis:
	var d := R.fwd(yaw, pitch)
	var u := Z + Vector3(-d.y, d.x, 0) * -roll
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)

## Good leg: [sole, pitch, contact], body space.
static func left(t: float) -> Array:
	var n := floorf(t / C)
	var p := t / C - n
	var g := trav(t)
	var w0 := trav(n * C) + XL
	if p < OFF:
		var u := p / OFF
		if u < 0.14:
			var a := 0.24 * (1.0 - R.ss(0.0, 0.14, u))
			return [Vector3(w0 - 0.11 + cos(a) * 0.11 - g, -0.115, sin(a) * 0.11), a, "heel" if a > 0.003 else "flat"]
		var b := -0.55 * pow(clampf((u - 0.62) / 0.38, 0.0, 1.0), 1.7)
		return [Vector3(w0 + 0.135 - cos(b) * 0.135 - g, -0.115, -sin(b) * 0.135), b, "flat" if b > -0.003 else "ball"]
	var s := (p - OFF) / (1.0 - OFF)
	var q0 := Vector3(w0 + 0.135 - cos(0.55) * 0.135, -0.115, sin(0.55) * 0.135)
	var q1 := Vector3(w0 + D - 0.11 + cos(0.24) * 0.11, -0.115, sin(0.24) * 0.11)
	var o := q0.lerp(q1, R.ss(0.0, 1.0, s))
	o.z += 0.060 * pow(sin(PI * pow(s, 0.8)), 1.3)
	return [o - Vector3(g, 0, 0), lerpf(-0.55, 0.24, R.ss(0.05, 0.85, s)), ""]

## 0..1 how far the dead foot has been pulled: it sticks, lets go, sticks again.
static func pull(s: float) -> float:
	s = clampf(s, 0.0, 1.0)
	return 0.22 * R.ss(0.0, 0.26, s) + 0.36 * R.ss(0.30, 0.58, s) + 0.42 * R.ss(0.62, 1.0, s)

## Dead foot: [x in the world, 1 while it is stood on]
static func dead(t: float) -> Array:
	var p := t / C - REL
	var n := floorf(p)
	p -= n
	var w0 := trav((n - 1.0 + SET) * C) + XR      # where it was set down last
	var span := SET - REL
	if p < span:
		return [w0 + D * pull(p / span), 0.0]
	return [w0 + D, 1.0]

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

static func aim_yaw(t: float) -> float:
	t = fposmod(t, LEN)
	var y: float = SNAPS[-1][2]
	for q: Array in SNAPS:
		if t >= q[0]:
			var s := (t - float(q[0])) / SNAP_T
			var e := 1.0 - pow(1.0 - minf(s, 1.0), 3.0)
			if s < 1.0:
				e = R.ss(0.0, 1.0, s) * 0.35 + e * 0.65
			e += 0.045 * sin(PI * clampf((s - 0.75) / 0.95, 0.0, 1.0))
			y = lerpf(q[1], q[2], e)
	return y

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var p := fposmod(t / C, 1.0)
	var fl := left(t)
	var dr := dead(t)
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	var ay := aim_yaw(t)
	var post := R.ss(0.56, 0.74, p) * (1.0 - R.ss(0.98, 1.0, p)) + (1.0 - R.ss(0.0, 0.10, p)) * 1.0      # weight on the dead leg
	post = clampf(post, 0.0, 1.0)
	var heave := pow(maxf(0.0, sin(PI * clampf((p - 0.02) / 0.52, 0.0, 1.0))), 1.4)
	var drop := maxf(0.0, sin(PI * clampf((p - 0.60) / 0.34, 0.0, 1.0)))
	var d := {"pel": Vector3(-0.045 + 0.030 * heave - 0.004 * slow, -0.040 * heave + 0.050 * drop, 0.930 + 0.026 * heave - 0.055 * drop),
		"pyaw": 0.16 + 0.30 * aim_yaw(t - 0.03) - 0.17 * heave + 0.10 * drop, "ppitch": -0.18 - 0.05 * heave, "proll": 0.110 * heave - 0.150 * drop,
		"cyaw": 0.35 + ay + 0.010 * k + 0.03 * heave, "cpitch": -0.47 - 0.05 * heave + 0.012 * slow, "croll": 0.075 * heave - 0.085 * drop,
		"hyaw": ay + 0.02, "hpitch": -0.20, "hroll": 0.16 + 0.03 * heave - 0.03 * drop, "hoff": Vector3(0.045, 0.060, -0.062).rotated(Z, ay),
		"fl": fl[0], "flpitch": fl[1], "flyaw": -0.05, "cl": fl[2], "lgrip": 0.63,
		"polel": Vector3(0.15, -0.30, -1.0).rotated(Z, ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(Z, ay)}
	# the dead foot lies on its inner edge, toe out, heel up; stood on, it folds flat without rolling through
	var lie: float = 1.0 - float(dr[1]) * minf(R.ss(SET, SET + 0.10, p) + (1.0 if p < 0.5 else 0.0), 1.0) * (1.0 - R.ss(0.0, REL, p) * (1.0 if p < 0.5 else 0.0))
	var jolt := sin(TAU * p * 9.0) * 0.05 * heave
	d["frB"] = bas(1.02 + 0.22 * lie + jolt, -0.10 - 0.42 * lie, 0.10 + 0.42 * lie)
	var bb: Basis = d.frB
	var lo := 0.0
	for q: Vector3 in [Vector3(0.135, -0.045, 0), Vector3(0.135, 0.045, 0), Vector3(-0.11, -0.04, 0), Vector3(-0.11, 0.04, 0)]:
		lo = minf(lo, (bb * q).z)
	d["fr"] = Vector3(float(dr[0]) - trav(t), 0.165 + 0.025 * heave, -lo)
	d["kr"] = Vector3(0.70, 0.70, 0.0)
	var up := 0.006 * k + 0.009 * slow
	return R.sight(d, R.fwd(ay + 0.004 * slow, up), 0.016 * k)

static func toe(t: float) -> Vector3:      # where the dead toe touches, body space at t
	var p := pose(t)
	var q: Vector3 = (p.fr as Vector3) + (p.frB as Basis) * Vector3(0.135, -0.02, 0)
	return Vector3(q.x, q.y, 0.004)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	R.shots(S, T, t, LEN, SHOTS, [0, 2, 3, 5, 7], func(t0): return R.rifle_muzzle(pose(t0)), ground)
	# the furrow it leaves: scraped earth and a line of oil, fading
	var pt := R.M.part(S, 0)
	var a := Vector3.ZERO
	for i in 34:
		var e := i * 0.06 + fposmod(t, 0.06)
		var q := toe(t - e) + R.gshift(ground, t - e, e)
		if i > 0 and q.distance_to(a) > 0.004:
			var n := Vector3(0, 0.014, 0)
			R.M.dpoly(pt, T, [a - n, a + n, q + n, q - n], Color(0.10, 0.10, 0.09, 0.40 * (1.0 - e / 2.1)), Z)
		a = q
	for i in 3:      # grit pushed along by each pull
		for j in 3:
			var t0: float = C * i + C * (REL + (SET - REL) * [0.14, 0.44, 0.80][j])
			var d := fposmod(t - t0, LEN)
			if d < 0.5:
				var h := R.M.part(S, 8)
				var g := d / 0.5
				var q := toe(t0) + R.gshift(ground, t0, d)
				for m in 4:
					R.puff(h, q + Vector3(0.06 * m * sqrt(g) - 0.06, 0.05 * sin(m * 2.4), 0.02 + 0.09 * g + 0.01 * m), 0.030 + 0.075 * sqrt(g), Color(0.62, 0.60, 0.52, 0.15 * (1.0 - g)))
				if j > 0:
					R.sparks(S, T, q + Vector3(0, 0, 0.01), d, 6, 1.3, Vector3(-0.9, 0.2, 0.5), 0.24, i * 3 + j)
	# the knee: torn hose ends, arcs when the weight comes on
	var p := pose(t)
	var f := R.frames(p, T)
	var kn: Vector3 = f.knee_r
	var c := R.M.part(S, 4)
	var lag: Vector3 = (kn - (R.frames(pose(t - 0.07)).knee_r as Vector3))
	for i in 3:
		var s0: Vector3 = B.bp(f.thigh_r, Vector3(0.030 - 0.03 * i, 0.055, 0.10 + 0.02 * i))
		B.cable(c, T, [s0, s0 + Vector3(0.02 - 0.03 * i, 0.055, -0.03), s0 + Vector3(0.03 - 0.05 * i, 0.062, -0.13 - 0.02 * i) - lag * 1.2], 0.0065, [B.CB, R.flat(Color8(150, 40, 30)), B.ST][i])
	for q: Array in [[0.72, 9], [0.95, 6], [1.88, 10], [2.30, 5], [3.02, 9], [3.30, 6]]:
		var d := fposmod(t - float(q[0]), LEN)
		if d < 0.34:
			var at: Vector3 = (R.frames(pose(q[0])).knee_r as Vector3) + R.gshift(ground, q[0], d) + Vector3(0, 0.05, 0.02)
			R.sparks(S, T, at, d, q[1], 1.9, Vector3(0.1, 0.9, 0.5), 0.34, int(q[1]) + int(float(q[0]) * 9.0))
			if d < 0.07:
				R.puff(R.M.part(S, 8), at, 0.055, Color(0.75, 0.86, 1.0, 0.38))
	for j in 12:
		var t0 := j * LEN / 12.0
		var age := fposmod(t - t0, LEN)
		if age < 1.2:
			var q: Vector3 = (R.frames(pose(t0)).knee_r as Vector3) + R.gshift(ground, t0, age) * 0.75 + Vector3(-0.03, 0.03, 0.05 + 0.40 * age)
			R.puff(R.M.part(S, 8), q, 0.022 + 0.070 * age, Color(0.28, 0.28, 0.30, 0.22 * minf(1.0, age * 8.0) * (1.0 - age / 1.2)))
