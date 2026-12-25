extends RefCounted
## On fire from the shoulders to the knees and it does not care: the approved firing walk, slower and taller, nothing hurried, nothing brushed off. Loop, four strides (join: any multiple of CYC, 0 = left heel strike).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V := 1.45
const CYC := 0.80
const LEN := 3.2
const DUTY := 0.61
const X0 := 0.02
const HEELA := 0.25
const TOE := -0.56
const LIFT := 0.055
const SHOTS := [0.40, 0.48, 0.56, 1.28, 1.36, 2.20, 2.28, 2.36, 2.44]
const SNAPS := [[0.86, 0.0, -0.34], [1.72, -0.34, 0.30], [2.84, 0.30, 0.0]]
const SNAP_T := 0.18

static func info() -> Dictionary:
	return {"title": "Burning, still advancing", "len": LEN, "loop": true, "cw": 58, "ch": 40, "px": 0.50, "py": 0.80}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var p := fposmod(t / CYC, 1.0)
	var pr := fposmod(p + 0.5, 1.0)
	var fl := foot(p, -0.090)
	var fr := foot(pr, 0.100)
	var side := sin(TAU * (p - 0.06))
	var bob := cos(TAU * 2.0 * (p - 0.07))
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	var ay := aim_yaw(t)
	var turn := (aim_yaw(t + 0.02) - aim_yaw(t - 0.02)) / 0.04
	var d := {"pel": Vector3(-0.045 - 0.004 * slow, -0.024 * side, 0.965 - 0.010 * bob), "pyaw": 0.16 + 0.36 * aim_yaw(t - 0.04) - 0.10 * cos(TAU * p), "ppitch": -0.13, "proll": 0.034 * side,
		"cyaw": 0.35 + ay + 0.010 * k, "cpitch": -0.38 + 0.012 * slow + 0.008 * bob, "croll": -0.014 * side + 0.010 * turn,
		"hyaw": ay + 0.02, "hpitch": -0.17, "hroll": 0.16, "hoff": Vector3(0.045, 0.060, -0.060).rotated(Vector3(0, 0, 1), ay),
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.02 + 0.10 * ay, "fryaw": 0.14 + 0.10 * ay, "cl": contact(p), "cr": contact(pr),
		"lgrip": 0.63, "polel": Vector3(0.15, -0.30, -1.0).rotated(Vector3(0, 0, 1), ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(Vector3(0, 0, 1), ay)}
	return R.sight(d, R.fwd(ay + 0.004 * slow, 0.006 * k + 0.009 * slow), 0.016 * k)

# ------------------------------------------------ fire
## [frame, place in it, width, height]: where it burns. Every spot is one living tongue of three solid skins (red, orange, yellow), so it stays crisp at game size.
const SPOTS := [["chest", Vector3(-0.115, -0.15, 0.33), 0.080, 0.46], ["chest", Vector3(-0.115, 0.13, 0.33), 0.082, 0.52], ["chest", Vector3(-0.140, -0.01, 0.26), 0.095, 0.62], ["chest", Vector3(-0.145, 0.09, 0.10), 0.070, 0.36], ["chest", Vector3(-0.145, -0.08, 0.10), 0.070, 0.38],
	["shoulder_l", Vector3(0.0, -0.045, 0.055), 0.066, 0.36], ["shoulder_r", Vector3(-0.01, 0.045, 0.055), 0.066, 0.38], ["head", Vector3(-0.08, 0.04, 0.17), 0.066, 0.36],
	["pelvis", Vector3(-0.13, 0.03, 0.07), 0.074, 0.34], ["elbow_r", Vector3(-0.02, 0.040, 0.02), 0.046, 0.24], ["elbow_l", Vector3(-0.02, -0.040, 0.02), 0.044, 0.22],
	["thigh_l", Vector3(-0.05, -0.085, 0.24), 0.050, 0.26], ["thigh_r", Vector3(-0.02, 0.150, 0.30), 0.052, 0.27], ["shin_l", Vector3(-0.07, -0.03, 0.36), 0.040, 0.19], ["shin_r", Vector3(-0.07, 0.04, 0.30), 0.042, 0.21],
	["chest", Vector3(0.125, 0.10, 0.10), 0.040, 0.17], ["pelvis", Vector3(0.10, -0.06, 0.03), 0.040, 0.17]]
const RED := Color(0.86, 0.20, 0.06)
const ORANGE := Color(1.0, 0.50, 0.10)
const YELLOW := Color(1.0, 0.85, 0.42)

static func hs(i: int, s: float) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233) * 43758.5453, 1.0)

static func roots(t: float) -> Array:
	var p := pose(t)
	var f := R.frames(p)
	for k in ["l", "r"]:
		f["elbow_" + k] = B.ik(f["shoulder_" + k], R.grip(p, "rifle", k).p, B.UA, B.FA, p["pole" + k])[0]
	return SPOTS.map(func(q): return (f[q[0]] as Vector3) + (q[1] as Vector3) if f[q[0]] is Vector3 else B.bp(f[q[0]], q[1]))

## Loops exactly: every wave has a whole number of turns per loop.
static func flick(t: float, i: int) -> float:
	var w := TAU * t / LEN
	return 0.5 + 0.22 * sin(w * (9 + i % 4) + i * 2.1) + 0.17 * sin(w * (17 + i % 5) + i * 4.7) + 0.11 * sin(w * (29 + i % 3) + i)

## Points of one tongue: [centre, radius] from root to tip. It leans back with the walk; waves climb it.
static func tongue(c0: Vector3, i: int, wd: float, ht: float, t: float) -> Array:
	var f := flick(t, i)
	var L := ht * (0.62 + 0.62 * f)
	var o: Array = []
	var n := 9
	for j in n:
		var s := j / float(n - 1)
		var w := TAU * t / LEN * (13 + i % 3)
		var sway := sin(w - s * 5.0 + i * 1.7) * 0.055 * s + sin(w * 2.0 - s * 9.0 + i) * 0.018 * s
		var cross := cos(w - s * 4.0 + i * 0.9) * 0.040 * s
		var c := c0 + Vector3(-L * (0.30 * s + 0.42 * s * s) + sway, cross, L * (s - 0.10 * s * s))
		o.append([c, wd * (0.62 + 0.55 * sin(PI * minf(1.0, s * 1.5 + 0.12))) * pow(1.0 - s, 0.62) * (0.88 + 0.24 * f) + 0.004])
	return o

static func skin(S: Array, tg: Array, k: float, upto: float, col: Color, up := 0.0) -> void:
	var pt := R.M.part(S, 8)
	var n := tg.size() - 1
	for j in n * 4 + 1:      # more discs than points: a smooth edge
		var s := j * 0.25 / n
		if s > upto:
			break
		var a: Array = tg[j / 4]
		var b: Array = tg[mini(j / 4 + 1, n)]
		var w := 0.25 * (j % 4)
		var r := lerpf(a[1], b[1], w) * k * pow(maxf(0.0, 1.0 - s / upto), 0.40)
		if r > 0.004:
			R.puff(pt, (a[0] as Vector3).lerp(b[0], w) + Vector3(0, 0, up), r, col)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	R.shots(S, T, t, LEN, SHOTS, [0, 2, 3, 5, 7], func(t0): return R.rifle_muzzle(pose(t0)), ground)
	var ro := roots(t)
	var tg: Array = []
	for i in SPOTS.size():
		tg.append(tongue(ro[i], i, SPOTS[i][2], SPOTS[i][3], t))
	for q: Array in tg:      # tongue by tongue: the depth buffer then sorts whole flames, not their colours
		skin(S, q, 1.0, 1.0, RED)
		skin(S, q, 0.74, 0.80, ORANGE, 0.010)
		skin(S, q, 0.44, 0.55, YELLOW, 0.020)
	# licks that tear off the big tongues and burn out in the air
	var lick := R.M.part(S, 8)
	for n in 32:
		var t0 := n * LEN / 32.0
		var age := fposmod(t - t0, LEN)
		var life := 0.26 + 0.16 * hs(n, 1.0)
		if age < life:
			var i: int = [2, 1, 0, 6, 2, 7, 5, 8][n % 8]
			var q := tongue(roots(t0)[i], i, SPOTS[i][2], SPOTS[i][3], t0)
			var g := age / life
			var c: Vector3 = (q[6][0] as Vector3) + Vector3(-V * age * 0.65, 0.03 * sin(age * 20.0 + n), 1.25 * age)
			var r := float(SPOTS[i][2]) * 0.46 * pow(1.0 - g, 0.6)
			for m in 3:
				R.puff(lick, c + Vector3(-0.015 * m, 0, 0.028 * m), r * (1.0 - 0.27 * m), RED)
			if g < 0.55:
				R.puff(lick, c + Vector3(0, 0, 0.006), r * 0.62, ORANGE)
	# glow on the air round it, then the smoke
	var glow := R.M.part(S, 8)
	var gl := 0.8 + 0.2 * flick(t, 3)
	R.puff(glow, (ro[2] as Vector3) + Vector3(-0.05, 0, 0.12), 0.42 * gl, Color(1.0, 0.45, 0.12, 0.09))
	R.puff(glow, (ro[2] as Vector3) + Vector3(-0.03, 0, 0.08), 0.27 * gl, Color(1.0, 0.55, 0.18, 0.10))
	var smoke := R.M.part(S, 7)
	for n in 40:
		var t0 := n * LEN / 40.0
		var age := fposmod(t - t0, LEN)
		if age > 0.14 and age < 1.25:
			var g := (age - 0.14) / 1.11
			var c: Vector3 = (roots(t0)[[2, 1, 0, 7][n % 4]] as Vector3) + Vector3(-V * age * 0.72 - 0.10, 0.10 * (hs(n, 5.0) - 0.5) * (1.0 + age), 0.30 + 1.02 * age)
			R.puff(smoke, c, 0.07 + 0.17 * g, Color(0.11, 0.10, 0.10, 0.18 * minf(1.0, g * 4.0) * (1.0 - g)))
	for n in 16:      # embers
		var t0 := n * LEN / 16.0
		var age := fposmod(t - t0, LEN)
		if age < 0.8:
			var c: Vector3 = (roots(t0)[n % 3] as Vector3) + Vector3(-V * 0.7 * age - 0.06 + 0.06 * sin(age * 11.0 + n), 0.10 * sin(age * 8.0 + n * 2.0), 0.2 + 1.35 * age)
			R.M.dline(glow, T, c, c + Vector3(-0.012, 0, 0.022), Color8(255, 170, 80) if age < 0.4 else Color8(230, 80, 30))

# ---------------------------------------------------------------- gait (from advance_fire, with its own speed)
## One foot at cycle phase p (0 = heel strike): [sole point under the ankle, foot pitch, ].
static func foot(p: float, y: float) -> Array:
	var st := V * CYC * DUTY
	var x0 := st * 0.5 + X0
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p
		if u < 0.16:
			var a := HEELA * (1.0 - R.ss(0.0, 0.16, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a]
		var b := TOE * pow(clampf((u - 0.56) / 0.44, 0.0, 1.0), 1.7)
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = foot(DUTY - 0.00001, y)[0]
	var q1: Vector3 = foot(0.0, y)[0]
	var dv := V * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x - (s*s*s - 2*s*s + s) * dv + (-2*s*s*s + 3*s*s) * q1.x - (s*s*s - s*s) * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + LIFT * pow(sin(PI * pow(s, 0.78)), 1.4)
	return [Vector3(x, y, z), lerpf(TOE, HEELA, R.ss(0.08, 0.86, s)) - 0.10 * sin(PI * clampf(s / 0.30, 0.0, 1.0))]

static func contact(p: float) -> String:
	return "" if p >= DUTY else ("heel" if p / DUTY < 0.16 else ("flat" if p / DUTY < 0.56 else "ball"))

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Where the gun points: dead still on a target, then a hard swing with a hair of overshoot.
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
