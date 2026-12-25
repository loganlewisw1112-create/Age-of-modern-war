extends RefCounted
## Blackline motion. Each clip: a pose for time t (seconds) in body space, plus world effects. x = the way it walks.
const M = preload("res://tools/art/g7_cn_mesh.gd")
static var B   # blackline_model.gd, set by the renderer

const V := 2.1           # fast combat glide, m/s
const CYC := 0.64        # one left + right step
const LEN := 3.2         # clip length: five cycles, loops
const DUTY := 0.60       # share of the cycle each foot is on the ground
const SHOTS := [0.36, 0.44, 0.52, 1.32, 1.40, 1.48, 2.36, 2.44, 2.52]   # a three-round burst on each target
const TRACER := [0, 2, 3, 5, 6, 8]                    # which rounds leave a red streak
const SNAPS := [[0.12, 0.0, -0.46], [1.08, -0.46, 0.40], [2.12, 0.40, 0.0]]   # [start, from, to] rad: the three targets
const SNAP_T := 0.15     # time to swing onto the next target

static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

## One foot at cycle phase p (0 = heel strike): [sole point under the ankle, foot pitch (toe up +), on ground].
static func foot(p: float, y: float) -> Array:
	var st := V * CYC * DUTY          # ground covered while planted
	var x0 := st * 0.5 + 0.03
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p      # planted: goes back exactly as fast as the body goes forward
		if u < 0.16:                    # heel strike, rolls flat about the heel
			var a := 0.22 * (1.0 - _ss(0.0, 0.16, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a, true]
		var b := -0.50 * _ss(0.62, 1.0, u)   # heel rises, rolls over the ball
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b, true]
	var s := (p - DUTY) / (1.0 - DUTY)
	var a0: Array = foot(DUTY - 0.00001, y)
	var a1: Array = foot(0.0, y)
	var dv := V * CYC * (1.0 - DUTY)   # leave and meet the ground at ground speed: no skid
	var q0: Vector3 = a0[0]
	var q1: Vector3 = a1[0]
	var h00 := 2 * s * s * s - 3 * s * s + 1
	var h10 := s * s * s - 2 * s * s + s
	var h01 := -2 * s * s * s + 3 * s * s
	var h11 := s * s * s - s * s
	var x := h00 * q0.x - h10 * dv + h01 * q1.x - h11 * dv
	var z := lerpf(q0.z, q1.z, _ss(0.0, 1.0, s)) + 0.055 * pow(sin(PI * pow(s, 0.85)), 1.5)
	return [Vector3(x, y, z), lerpf(-0.50, 0.22, _ss(0.05, 0.85, s)), false]

## Recoil left over at time t: sharp back, quick settle.
static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Where the gun points at time t (yaw, rad): dead still on a target, then a hard swing with a hair of overshoot.
static func aim_yaw(t: float) -> float:
	t = fposmod(t, LEN)
	var y := 0.0
	for q: Array in SNAPS:
		if t >= q[0]:
			var s := (t - float(q[0])) / SNAP_T
			var e := 1.0 - pow(1.0 - minf(s, 1.0), 3.0)
			if s < 1.0:
				e = _ss(0.0, 1.0, s) * 0.35 + e * 0.65
			e += 0.045 * sin(PI * clampf((s - 0.75) / 0.95, 0.0, 1.0))
			y = lerpf(q[1], q[2], e)
	return y

static func advance_fire(t: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var fl := foot(p, -0.080)
	var fr := foot(fposmod(p + 0.5, 1.0), 0.100)
	var side := sin(TAU * (p - 0.06))              # + while the left foot carries the weight
	var bob := cos(TAU * 2.0 * (p - 0.06))         # lowest just after each heel strike
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	var ay := aim_yaw(t)
	var turn := (aim_yaw(t + 0.02) - aim_yaw(t - 0.02)) / 0.04   # swing rate: hips load just before, chest leans in
	var sway := -0.022 * side
	var pel := Vector3(-0.055 - 0.004 * slow, sway, 0.915 - 0.007 * bob)   # low and level: the knees soak up the step
	var cy := 0.34 + ay + 0.010 * k
	var cp := -0.50 + 0.012 * slow                                  # chest driven forward over the front foot
	# head: chin down on the stock, in line with the gun
	var hy := ay + 0.02
	var hp := -0.20
	var hr := 0.16
	var hoff := Vector3(0.045, 0.060, -0.062).rotated(Vector3(0, 0, 1), ay)
	var d := {"pel": pel, "pyaw": 0.14 + 0.38 * aim_yaw(t - 0.03) - 0.10 * cos(TAU * p), "ppitch": -0.20, "proll": 0.030 * side,
		"cyaw": cy, "cpitch": cp, "croll": -0.010 * side + 0.010 * turn,
		"hyaw": hy, "hpitch": hp, "hroll": hr, "hoff": hoff,
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.02 + 0.12 * ay, "fryaw": 0.12 + 0.12 * ay,
		"lgrip": 0.63, "polel": Vector3(0.15, -0.30, -1.0).rotated(Vector3(0, 0, 1), ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(Vector3(0, 0, 1), ay)}
	# the rifle is hung from the eye: the optic always sits right in front of it
	var up := 0.006 * k + 0.009 * slow
	var gy := ay + 0.004 * slow
	var rd := Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up))
	var e: Vector3 = eye(d)
	d["rd"] = rd
	d["ru"] = Vector3(0, 0, 1)
	d["rp"] = e - rd * (0.262 + 0.016 * k) - Vector3(0, 0, 1) * 0.097
	return d

## The red eye in body space for a pose (same frames as build()).
static func eye(p: Dictionary) -> Vector3:
	var T := M.pose(Vector2.ZERO, 0.0)
	var dir := func(y: float, q: float) -> Vector3: return Vector3(cos(y) * cos(q), sin(y) * cos(q), sin(q))
	var up := func(v: Vector3, r: float) -> Vector3: return Vector3(0, 0, 1) + Vector3(-v.y, v.x, 0) * -r
	var px: Vector3 = dir.call(p.pyaw, p.ppitch)
	var Fp: Dictionary = B.fx(T, p.pel, px, up.call(px, p.proll))
	var cx: Vector3 = dir.call(p.cyaw, p.cpitch)
	var Fc: Dictionary = B.fx(T, B.bp(Fp, Vector3(0, 0, 0.265)), cx, up.call(cx, p.croll))
	var hx: Vector3 = dir.call(p.hyaw, p.hpitch)
	var Fh: Dictionary = B.fx(T, B.bp(Fc, Vector3(0.018, 0, 0.482)) + (p.hoff as Vector3), hx, up.call(hx, p.hroll))
	return B.bp(Fh, Vector3(0.112, -0.032, 0.041))

static func flat(c: Color) -> Array:
	return [c, c, c, c, c, c]

## Muzzle gas, tracers and spent cases. They belong to the world, so they fall behind as the robot walks on.
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var pt := M.part(S, 8)
	var brass := flat(Color8(196, 150, 70))
	brass[0] = Color8(120, 86, 40)
	brass[1] = Color8(150, 110, 52)
	for i in SHOTS.size():
		var d := fposmod(t - float(SHOTS[i]), LEN)
		if d > 1.5:
			continue
		var p0 := advance_fire(SHOTS[i])
		var R: Dictionary = B.fx(T, p0.rp, p0.rd, p0.ru)
		var back := Vector3(-V * d, 0, 0)
		var mz: Vector3 = B.bp(R, Vector3(1.07, 0, -0.004)) + back
		var rd: Vector3 = (p0.rd as Vector3).normalized()
		if TRACER.has(i) and d < 0.095:   # red streak, slowed so the eye can catch it
			var a := 0.12 + 46.0 * d
			var b := a + 1.15
			M.cyl(pt, T, mz + rd * (a + b) * 0.5, rd, 0.011, 0.575, 5, flat(Color8(255, 58, 36)), {"edge": false})
			M.dline(pt, T, mz + rd * (a + 0.45), mz + rd * b, Color8(255, 190, 160))
		if d < 0.03:   # suppressed: only a small dull glow at the mouth
			_puff(pt, mz + rd * 0.025, T, 0.034, Color(1.0, 0.34, 0.14, 0.42))
		if d < 0.42:   # thin gas
			var g := d / 0.42
			for j in 3:
				var o := rd * (0.05 + (0.10 + 0.09 * j) * sqrt(g)) + Vector3(0, 0.02 * (j - 1), 0.02 + 0.13 * g)
				_puff(pt, mz + o, T, 0.028 + (0.050 + 0.012 * j) * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		# spent case: out of the right side, two bounces, lies still
		var h := float((i * 37) % 11) / 11.0
		var c: Vector3 = B.bp(R, Vector3(0.40, 0.045, 0.012))
		var v := Vector3(V - 0.25 - 0.35 * h, 1.35 + 0.5 * h, 1.25 + 0.45 * h)
		var td := d
		var spin := 0.0
		for hop in 3:
			var land := (v.z + sqrt(maxf(0.0, v.z * v.z + 2.0 * 9.81 * (c.z - 0.008)))) / 9.81
			if td < land or hop == 2:
				if hop == 2:
					c.z = 0.008
				else:
					c += v * td - Vector3(0, 0, 4.905 * td * td)
				spin += td * (26.0 - hop * 12.0) if hop < 2 else 0.0
				break
			c += v * land
			c.z = 0.008
			spin += land * (26.0 - hop * 12.0)
			v = Vector3(v.x * 0.42, v.y * 0.42, absf(v.z - 9.81 * land) * 0.32)
			td -= land
		if d < 1.25:
			var ax := Vector3(cos(spin + h * 6.0), sin(h * 9.0), sin(spin) if c.z > 0.02 else 0.0).normalized()
			M.cyl(pt, T, c + back, ax, 0.0075, 0.026, 5, brass, {"edge": false})

static func _puff(pt, c: Vector3, T: Dictionary, r: float, col: Color) -> void:   # soft round patch facing the camera
	var yaw: float = T.yaw
	var vw := Vector3(0.6124, 0.6124, 0.5).rotated(Vector3(0, 0, 1), -yaw)
	var u := vw.cross(Vector3(0, 0, 1)).normalized()
	var w := u.cross(vw).normalized()
	var p: Array = []
	for i in 10:
		p.append(c + (u * cos(TAU * i / 10.0) + w * sin(TAU * i / 10.0)) * r)
	M.dpoly(pt, T, p, col)

## Numbers for the motion check: worst slip of a planted foot, worst dip below ground, worst leg over-reach, wrist gaps.
static func check() -> void:
	var slip := 0.0
	var dip := 0.0
	var reach := 0.0
	var arm := 0.0
	var jump := 0.0
	var prev := {}
	for i in 481:
		var t := LEN * i / 480.0
		var p := advance_fire(t)
		for s in ["l", "r"]:
			var ph := fposmod(t / CYC + (0.5 if s == "r" else 0.0), 1.0)
			var f := foot(ph, 0.0)
			var a: float = f[1]
			var q: Vector3 = f[0]
			var ball := q + Vector3(cos(a), 0, sin(a)) * 0.135
			var heel := q - Vector3(cos(a), 0, sin(a)) * 0.11
			dip = minf(dip, minf(ball.z, heel.z))
			var c := (ball if ph / DUTY > 0.16 else heel) + Vector3(V * t, 0, 0)
			if f[2] and prev.has(s) and prev[s][1] == (ph / DUTY > 0.16) and prev[s][2] < ph:
				slip = maxf(slip, absf(c.x - prev[s][0]))
			if f[2]:
				prev[s] = [c.x, ph / DUTY > 0.16, ph]
			else:
				prev.erase(s)
			var hip: Vector3 = p.pel + Vector3(0, -0.125 if s == "l" else 0.125, 0)
			var an: Vector3 = p["f" + s] + Vector3(-sin(a), 0, cos(a)) * 0.12
			reach = maxf(reach, hip.distance_to(an) / 1.03)
			var key: String = "x" + String(s)
			if prev.has(key):
				jump = maxf(jump, (an - prev[key]).length())
			prev[key] = an
	for i in 160:
		var p := advance_fire(LEN * i / 160.0)
		var T := M.pose(Vector2.ZERO, 0.0)
		var R: Dictionary = B.fx(T, p.rp, p.rd, p.ru)
		var cx := Vector3(cos(p.cyaw) * cos(p.cpitch), sin(p.cyaw) * cos(p.cpitch), sin(p.cpitch))
		var px := Vector3(cos(p.pyaw) * cos(p.ppitch), sin(p.pyaw) * cos(p.ppitch), sin(p.ppitch))
		var Fc: Dictionary = B.fx(T, (p.pel as Vector3) + B.fx(T, Vector3.ZERO, px, Vector3(0, 0, 1)).pos + B.bp(B.fx(T, Vector3.ZERO, px, Vector3(0, 0, 1)), Vector3(0, 0, 0.265)), cx, Vector3(0, 0, 1))
		for a in [[-1.0, Vector3(p.lgrip - 0.060, -0.030, -0.098)], [1.0, Vector3(0.195, 0.040, -0.105)]]:
			arm = maxf(arm, B.bp(Fc, Vector3(-0.005, float(a[0]) * 0.222, 0.300)).distance_to(B.bp(R, a[1])) / 0.61)
	print("OK arm stretch=%.3f of full" % arm)
	print("OK slip per 5 ms=%.5f m  below ground=%.4f m  leg stretch=%.3f of full  biggest ankle step per 5 ms=%.4f m" % [slip, dip, reach, jump])
