extends RefCounted
## EMP: a violent spasm, lights cut, it hangs like a cut puppet on locked knees; dead beat; flicker, the head jerks up, servos re-tension from the hips up. R.combat to R.combat.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.1
const HIT := 0.10
const DEAD := 0.30          # lights and servos are gone
const WAKE := 1.78          # first flicker
const Z := Vector3(0, 0, 1)

static func info() -> Dictionary:
	return {"title": "EMP and reboot", "len": LEN, "loop": false}

static func n1(i: int, s: float) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0

## Seizure noise: a new random target every 28 ms, joined smoothly.
static func jit(t: float, s: float) -> float:
	var u := (t - HIT) / 0.028
	if u < 0.0:
		return 0.0
	var i := int(u)
	return lerpf(n1(i, s) if i > 0 else 0.0, n1(i + 1, s), R.ss(0.0, 1.0, u - i))

## A swing that dies out: starts at t0, period per, decay tau.
static func swing(t: float, t0: float, per: float, tau: float) -> float:
	var d := t - t0
	return 0.0 if d <= 0.0 else sin(TAU * d / per) * exp(-d / tau) * R.ss(0.0, 0.08, d)

## Servo step 0 -> 1: snaps, runs over by a hair, locks.
static func servo(t: float, a: float, d: float, over := 0.10) -> float:
	var s := (t - a) / d
	if s <= 0.0:
		return 0.0
	return R.ss(0.0, 1.0, minf(s, 1.0)) + over * sin(PI * clampf((s - 0.72) / 0.9, 0.0, 1.0))

static func pose(t: float) -> Dictionary:
	var c := R.full(R.combat())
	if t <= HIT or t >= LEN - 0.02:
		return R.combat()
	var arc := R.ss(HIT, HIT + 0.055, t) * (1.0 - R.ss(DEAD - 0.02, DEAD + 0.12, t))      # spasm strength
	var off := func(a: float, b: float) -> float:      # 1 while this joint has no power: falls from a to b with gravity
		var s := clampf((t - a) / (b - a), 0.0, 1.0)
		return s * s
	var hips: float = off.call(0.28, 0.62) + 0.05 * swing(t, 0.62, 0.30, 0.10) - servo(t, 2.08, 0.34, 0.06)
	var knees: float = hips
	var tors: float = off.call(0.26, 0.70) + 0.045 * swing(t, 0.70, 0.62, 0.35) - servo(t, 2.20, 0.34, 0.08)
	var neck: float = off.call(0.24, 0.58) + 0.09 * swing(t, 0.58, 0.40, 0.28) - servo(t, 1.98, 0.13, 0.16)
	var arms: float = off.call(0.30, 0.74) - servo(t, 2.36, 0.36, 0.05)
	var sway := swing(t, 0.45, 1.05, 0.70)
	# the twitch at wake-up: two small false starts before the head comes up
	var tick := 0.0
	for q: float in [1.80, 1.89]:
		var d := t - q
		if d > 0.0:
			tick += exp(-d / 0.035) * minf(1.0, d / 0.012)
	var p := c.duplicate()
	p.pel = (c.pel as Vector3) + Vector3(-0.012, 0.012, -0.135) * hips + Vector3(0.012 * sway, 0.020 * sway, -0.03 * tick * 0.1) + Vector3(jit(t, 1.0) * 0.012, jit(t, 2.0) * 0.016, 0.010 * jit(t, 3.0) + 0.018) * arc
	p.pyaw = c.pyaw - 0.06 * hips + 0.04 * sway + 0.10 * jit(t, 4.0) * arc
	p.ppitch = c.ppitch - 0.26 * hips + 0.10 * arc
	p.proll = 0.07 * hips + 0.03 * sway
	p.cyaw = c.cyaw - 0.10 * tors + 0.09 * sway + 0.13 * jit(t, 5.0) * arc
	p.cpitch = c.cpitch - 0.66 * tors + (0.52 + 0.10 * jit(t, 6.0)) * arc + 0.03 * tick
	p.croll = 0.12 * tors + 0.05 * sway + 0.10 * jit(t, 7.0) * arc
	# head: thrown back, then hangs from the neck; comes up first and looks before it goes back down on the stock
	var look := servo(t, 1.98, 0.13, 0.16) * (1.0 - R.ss(2.52, 2.80, t))
	p.hyaw = c.hyaw + 0.16 * neck + 0.12 * sway + 0.22 * jit(t, 8.0) * arc + 0.10 * tick + look * float(R.curve([[1.98, 0.10], [2.16, 0.10], [2.24, -0.22, "o"], [2.38, -0.22], [2.46, 0.10, "o"]], t))
	p.hpitch = c.hpitch - 1.12 * neck + (0.75 + 0.15 * jit(t, 9.0)) * arc + 0.16 * tick + 0.10 * look
	p.hroll = c.hroll + 0.12 * neck - 0.10 * look + 0.16 * jit(t, 10.0) * arc
	p.hoff = (c.hoff as Vector3).lerp(Vector3(0.030, 0.0, -0.040), clampf(neck, 0.0, 1.0)).lerp(Vector3(0.005, 0.01, 0.0), clampf(look + arc, 0.0, 1.0))
	# knees buckle inward and lock
	p.kl = Vector3(1.0, 0.0 + 0.30 * knees, 0)
	p.kr = Vector3(0.88, 0.42 - 0.34 * knees, 0)
	var f := R.frames(p)
	var sr: Vector3 = f.shoulder_r
	var sl: Vector3 = f.shoulder_l
	# rifle: hangs from the dead right fist, the muzzle finds the ground
	var hang := clampf(arms, 0.0, 1.0)
	var pit := -0.74 + 0.03 * swing(t, 0.74, 0.22, 0.10)
	var hd := R.fwd(-0.20 + 0.03 * sway, pit)
	var hu := (Vector3(0, 0.35, 1) - hd * hd.dot(Vector3(0, 0.35, 1))).normalized()
	var wr := sr + Vector3(0.075 + 0.015 * sway, 0.015, -0.575)
	var hb := wr - hd * 0.195 - hu.cross(hd) * 0.040 + hu * 0.105
	hb.z += maxf(0.0, 0.012 - (hb.z + hd.z * 1.06 - 0.03 * hu.z))
	var rd := R._dir(c.rd, hd, hang)
	rd = (rd + Vector3(0, 0.10 * jit(t, 11.0), 0.20 + 0.10 * jit(t, 12.0)) * arc).normalized()
	p.rd = rd
	p.ru = R._dir(c.ru, hu, hang)
	p.rp = ((c.rp as Vector3) + (sr - (R.frames(c).shoulder_r as Vector3)) * 0.92).lerp(hb, hang) + Vector3(0.0, 0.02 * jit(t, 13.0), 0.02) * arc
	p.rh = "rifle"
	# left hand: jolted off the fore-end, dangles, comes back last
	var lo := R.ss(0.13, 0.22, t) - R.ss(2.44, 2.70, t)
	var dang: Vector3 = sl + Vector3(0.035 + 0.05 * swing(t, 0.60, 0.95, 0.60), -0.03 + 0.02 * sway, -0.590)
	var fling: Vector3 = sl + Vector3(0.36, -0.20, -0.18)
	dang = fling.lerp(dang, R.ss(0.26, 0.62, t))
	if t > 2.2:
		dang = dang.lerp(sl + Vector3(0.36, -0.16, -0.30), R.ss(2.30, 2.58, t))      # elbow drives it up before it reaches
	var hl := {"p": dang, "x": R.curve([[0.20, Vector3(0.8, -0.3, 0.2)], [0.60, Vector3(0.12, 0.05, -1)], [2.30, Vector3(0.12, 0.05, -1)], [2.58, Vector3(0.9, 0.2, 0.0)]], t), "z": R.curve([[0.25, Vector3(0, -0.6, 0.8)], [0.60, Vector3(0.3, -1, 0)], [2.30, Vector3(0.3, -1, 0)], [2.58, Vector3(0.0, -0.7, -0.6)]], t),
		"curl": R.curve([[0.2, 0.85], [0.28, 0.05], [0.60, 0.40], [2.25, 0.40], [2.32, 0.95], [2.48, 0.10]], t)}
	p.lh = "rifle" if lo <= 0.0 else (hl if lo >= 1.0 else ["rifle", hl, lo])
	p.polel = (c.polel as Vector3).lerp(Vector3(-0.75, -0.45, -0.4), clampf(lo, 0.0, 1.0))
	p.poler = (c.poler as Vector3).lerp(Vector3(-0.8, 0.45, -0.4), hang)
	p.lit = light(t)
	return p

static func light(t: float) -> float:
	if t < DEAD:
		return R.curve([[HIT, 1.0], [HIT + 0.02, 0.2], [HIT + 0.05, 1.0], [HIT + 0.08, 0.1], [HIT + 0.13, 0.8], [DEAD - 0.02, 0.0]], t)
	return R.curve([[WAKE, 0.0], [WAKE + 0.02, 0.55], [WAKE + 0.05, 0.0], [WAKE + 0.10, 0.0], [WAKE + 0.12, 0.75], [WAKE + 0.16, 0.10], [WAKE + 0.20, 0.30], [WAKE + 0.23, 1.0]], t)

static func arcs(S: Array, T: Dictionary, f: Dictionary, i: int, n: int) -> void:      # small bright discharges crawling over the plates
	var pt := R.M.part(S, 8)
	var at := [["chest", Vector3(0.15, 0.0, 0.25)], ["chest", Vector3(0.0, 0.24, 0.36)], ["chest", Vector3(0.0, -0.24, 0.36)], ["head", Vector3(0.12, 0.0, 0.12)], ["head", Vector3(-0.02, 0.12, 0.16)], ["pelvis", Vector3(0.10, 0.08, 0.05)], ["thigh_l", Vector3(0.08, 0, 0.25)], ["thigh_r", Vector3(0.08, 0.05, 0.25)], ["shin_l", Vector3(0.07, 0, 0.30)], ["shin_r", Vector3(0.05, 0.05, 0.30)], ["rifle", Vector3(0.55, 0.03, 0.05)], ["rifle", Vector3(0.90, 0.02, 0.03)]]
	for j in n:
		var q: Array = at[int((n1(i, j + 20.0) * 0.5 + 0.5) * 11.99)]
		var a := B.bp(f[q[0]], q[1])
		for k in 4:
			var b := a + Vector3(n1(i, j * 7.0 + k + 0.1), n1(i, j * 7.0 + k + 0.2), n1(i, j * 7.0 + k + 0.3)) * 0.085
			R.M.dline(pt, T, a, b, Color8(200, 226, 255) if k % 2 == 0 else Color8(120, 176, 255))
			a = b

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := t - HIT
	if d < 0.0:
		return
	var pt := R.M.part(S, 8)
	if d < 0.16:      # the pulse: a pale ring that runs out along the ground
		var g := d / 0.16
		for i in 22:
			var a := i * TAU / 22.0
			R.puff(pt, Vector3(cos(a), sin(a), 0.0) * (0.25 + 1.5 * g) + Z * 0.05, 0.10 + 0.05 * g, Color(0.62, 0.80, 1.0, 0.17 * (1.0 - g)))
	var i := int(d / 0.03)
	var f := R.frames(pose(t))
	if d < 0.30:
		arcs(S, T, f, i, 6)
	elif d < 1.45 and int(d * 33.0) % 9 < 2:      # leftovers while it hangs there
		arcs(S, T, f, i, 1)
	R.sparks(S, T, B.bp(f.head, Vector3(0.05, 0.10, 0.02)), d - 0.05, 10, 2.2, Vector3(0.2, 0.6, 0.8), 0.35, 1)
	R.sparks(S, T, B.bp(f.pelvis, Vector3(0, 0.15, 0)), d - 0.12, 8, 2.0, Vector3(0, 1, 0.5), 0.35, 2)
	R.sparks(S, T, B.bp(f.chest, Vector3(0.02, -0.22, 0.30)), t - 2.02, 6, 1.4, Vector3(0, -1, 0.6), 0.25, 3)
	if t > 0.35:
		R.smoke(S, B.bp(f.chest, Vector3(-0.10, 0, 0.40)), t, 0.035, 6.0, Color(0.34, 0.34, 0.36, 0.22 * (1.0 - R.ss(1.3, 2.3, t))), 0.45, 0.35)
