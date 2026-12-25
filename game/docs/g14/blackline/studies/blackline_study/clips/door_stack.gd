extends RefCounted
## Two robots stacked on a wall beside a doorway: squeeze, nod, both flow in and take opposite corners. Each walks on world footsteps.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 2.7
const Z := Vector3(0, 0, 1)
const MID := Vector3(1.05, -0.25, 0)        # the picture is centred here
const D0 := 0.95                            # door jambs
const D1 := 2.20

# the first in: along the wall, through the door, right-hand corner
const F_GO := [[0.56, Vector3(0.45, 0.52, 0)], [0.92, Vector3(0.98, 0.60, 0)], [1.22, Vector3(1.50, 0.16, 0)], [1.50, Vector3(1.72, -0.48, 0)], [1.82, Vector3(2.05, -0.98, 0)], [2.16, Vector3(2.20, -1.15, 0)]]
const F_HD := [[0.55, 0.0], [0.86, -0.20], [1.14, -1.15], [1.45, -1.20], [1.95, -0.62]]
const F_AIM := [[0.0, -0.06], [0.62, -0.06], [0.84, -0.18], [1.14, -1.42], [1.30, -1.42], [1.50, -0.30], [1.72, -0.34], [2.10, -0.98], [2.36, -0.92], [2.6, -0.92]]
const F_L := [[0.84, 1.04], [1.30, 1.50], [1.74, 1.92]]
const F_R := [[0.60, 0.82], [1.07, 1.27], [1.52, 1.72], [1.96, 2.16]]
# the second: a beat later, left-hand corner
const S_GO := [[0.84, Vector3(-0.19, 0.52, 0)], [1.17, Vector3(0.36, 0.62, 0)], [1.48, Vector3(1.10, 0.52, 0)], [1.74, Vector3(1.46, 0.02, 0)], [2.00, Vector3(1.30, -0.58, 0)], [2.22, Vector3(1.02, -0.92, 0)], [2.48, Vector3(0.88, -1.04, 0)]]
const S_HD := [[0.82, 0.0], [1.24, -0.05], [1.62, -1.30], [1.87, -1.85], [2.32, -2.45]]
const S_AIM := [[0.00, 0.0], [1.04, 0.0], [1.28, -0.10], [1.58, -1.35], [1.70, -1.45], [1.92, -2.85], [2.10, -2.80], [2.46, -2.20], [2.70, -2.26]]
const S_L := [[1.10, 1.28], [1.52, 1.70], [1.94, 2.14]]
const S_R := [[0.88, 1.08], [1.31, 1.49], [1.73, 1.91], [2.17, 2.38]]

static func info() -> Dictionary:
	return {"title": "Door stack", "len": LEN, "loop": false, "cw": 104, "ch": 66, "py": 0.60}

static func f_go(t: float) -> Vector3: return path(F_GO, t)
static func f_hd(t: float) -> float: return path(F_HD, t)
static func s_go(t: float) -> Vector3: return path(S_GO, t)
static func s_hd(t: float) -> float: return path(S_HD, t)

## The approved combat crouch, carried along a path: aim = where the gun looks, hd = where the feet go.
static func mover(t: float, go: Callable, hd: Callable, aim: Callable, sl: Array, sr: Array, phase: float) -> Dictionary:
	var g: Vector3 = go.call(t)
	var v: Vector3 = (go.call(t + 0.02) - go.call(t - 0.02)) / 0.04
	var acc: Vector3 = (go.call(t + 0.06) - 2.0 * go.call(t) + go.call(t - 0.06)) / 0.0036
	var sp := v.length()
	var mv := clampf(sp / 2.0, 0.0, 1.0)
	var ay: float = aim.call(t)
	var early: float = aim.call(t + 0.05)
	var h: float = hd.call(t)
	var c := R.combat()
	var h0: float = hd.call(-1.0)
	var h1: float = hd.call(9.0)
	var g0: Vector3 = go.call(-1.0)
	var g1: Vector3 = go.call(9.0)
	var a0 := func(k: String) -> Array: return [g0 + (c["f" + k] as Vector3).rotated(Z, h0), h0 + float(c["f" + k + "yaw"])]
	var a1 := func(k: String) -> Array: return [g1 + (c["f" + k] as Vector3).rotated(Z, h1), h1 + float(c["f" + k + "yaw"])]
	var fl := step(t, sl, go, hd, -1.0, 0.095, a0.call("l"), a1.call("l"))
	var fr := step(t, sr, go, hd, 1.0, 0.095, a0.call("r"), a1.call("r"))
	var side := sin(phase)
	var bob := cos(2.0 * phase)
	var br := sin(t * TAU * 0.8) * (1.0 - mv)
	var p := c.duplicate()
	var lean := (acc * 0.010).limit_length(0.10)      # leans into speeding up and braking
	p.pel = g + Vector3(-0.055, -0.022 * side * mv, 0).rotated(Z, h) + Vector3(0, 0, 0.945 - 0.030 * mv - 0.010 * bob * mv + 0.002 * br) - lean * 0.25
	p.pyaw = 0.24 - 0.10 * mv + lerpf(h, early, 0.45)
	p.ppitch = c.ppitch - 0.05 * mv
	p.proll = 0.035 * side * mv
	p.cyaw = c.cyaw + ay
	p.cpitch = c.cpitch - 0.05 * mv - 0.35 * lean.dot(R.fwd(ay, 0.0)) + 0.004 * br
	p.croll = 0.45 * lean.dot(Vector3(-sin(ay), cos(ay), 0)) - 0.015 * side * mv
	p.hyaw = ay + 0.02
	p.hoff = Vector3(0.045, 0.060, -0.062).rotated(Z, ay)
	for q: Array in [["l", fl], ["r", fr]]:
		var k: String = q[0]
		p["f" + k] = q[1][0]
		p["f" + k + "yaw"] = q[1][1]
		p["f" + k + "pitch"] = q[1][2]
		p["c" + k] = q[1][3]
	p.polel = (c.polel as Vector3).rotated(Z, ay)
	p.poler = (c.poler as Vector3).rotated(Z, ay)
	return R.sight(p, R.fwd(ay, 0.0))

static func first(t: float) -> Dictionary:
	var aim := func(x: float) -> float: return path(F_AIM, x)
	var p := mover(t, f_go, f_hd, aim, F_L, F_R, TAU * (t - 0.72) / 0.45)
	# the squeeze pulls the shoulder down and back; then one short nod
	var sq := R.ss(0.13, 0.19, t) * (1.0 - R.ss(0.24, 0.36, t))
	var nod := sin(PI * clampf((t - 0.34) / 0.17, 0.0, 1.0)) - 0.25 * sin(PI * clampf((t - 0.50) / 0.12, 0.0, 1.0))
	if sq > 0.0 or nod != 0.0:
		var gun := [p.rp, p.rd]
		p.croll = float(p.croll) - 0.030 * sq
		p.cyaw = float(p.cyaw) - 0.035 * sq
		p.pel += Vector3(-0.006 * sq, 0, -0.006 * sq)
		p.hpitch = float(p.hpitch) - 0.26 * nod
		p.hoff += Vector3(0.018, 0, -0.022) * nod
		p.rp = gun[0] + Vector3(-0.004 * sq, 0, -0.010 * maxf(0.0, nod))
	p.root = Transform3D(Basis(), -MID)
	return p

static func second(t: float) -> Dictionary:
	var aim := func(x: float) -> float: return path(S_AIM, x)
	var p := mover(t, s_go, s_hd, aim, S_L, S_R, TAU * (t - 0.98) / 0.42)
	# waiting: upright behind its partner, muzzle up, left hand on the partner's shoulder
	var w := 1.0 - R.ss(0.50, 0.92, t)
	var hi := 1.0 - R.ss(1.62, 1.90, t)      # the muzzle stays up until the partner is out of the line of fire
	var ay: float = path(S_AIM, t)
	if hi > 0.0:
		var sq := R.ss(0.08, 0.18, t) * (1.0 - R.ss(0.24, 0.36, t))
		p.pel += Vector3(0.050, 0.0, 0.040) * w
		p.cpitch = lerpf(p.cpitch, -0.20, w)
		p.cyaw = lerpf(p.cyaw, 0.30 + 0.05 * sq, w)
		p.hyaw = lerpf(p.hyaw, 0.10, w)
		p.hpitch = lerpf(p.hpitch, -0.08 - 0.05 * sq, w)
		p.hroll = lerpf(p.hroll, 0.0, w)
		p.hoff = (p.hoff as Vector3).lerp(Vector3(0.02, 0, 0), w)
		var f := R.frames(p)
		var sr: Vector3 = f.shoulder_r
		var up := Vector3(0.20, -0.16, 0.95).normalized().rotated(Z, ay)
		p.rp = (p.rp as Vector3).lerp(sr + Vector3(0.185, -0.055, -0.46).rotated(Z, ay), hi)
		p.rd = R._dir(p.rd, up, hi)
		p.ru = R._dir(Z, Vector3(-1.0, 0.0, 0.2).normalized().rotated(Z, ay), hi)
		p.poler = (p.poler as Vector3).lerp(Vector3(-0.7, 0.8, -0.6), hi)
		# the hand: rests, squeezes twice as hard for a moment, lifts off and catches the fore-end
		var a := first(minf(t, 0.52))
		var s := B.bp(R.frames(a).chest, Vector3(-0.055, -0.225, 0.425)) as Vector3
		var hand := {"p": s + Vector3(-0.100, -0.010, 0.035 - 0.006 * sq), "x": Vector3(0.94, 0.05, -0.18 - 0.20 * sq), "z": Vector3(0.18, 0.0, 0.98), "curl": 0.30 + 0.45 * sq}
		var off := R.ss(0.38, 0.52, t)
		hand.p += Vector3(-0.05, -0.02, 0.05) * sin(PI * clampf((t - 0.36) / 0.34, 0.0, 1.0))
		var go := R.ss(0.42, 0.74, t)
		p.lh = hand if go <= 0.0 else ([hand, "rifle", go] if go < 1.0 else "rifle")
		p.polel = Vector3(-0.2, -0.75, -0.8).lerp(p.polel, off * (1.0 - hi))
	p.root = Transform3D(Basis(), -MID)
	return p

static func squad(t: float) -> Array:
	return [first(t), second(t)]

static func props(S: Array, T: Dictionary, _t: float) -> void:      # wall cut down to 1.05 m so the entry can be seen; full-height steel door frame
	var h := 1.05
	for q: Array in [[-1.15, D0 - 0.07], [D1 + 0.07, 3.35]]:
		R.block(S, T, Vector3((q[0] + q[1]) * 0.5, 0, h * 0.5) - MID, Vector3((q[1] - q[0]) * 0.5, 0.09, h * 0.5))
	for x: float in [D0 - 0.035, D1 + 0.035]:
		R.block(S, T, Vector3(x, 0, 1.12) - MID, Vector3(0.04, 0.115, 1.12), R.STEEL, 0.01)
	R.block(S, T, Vector3((D0 + D1) * 0.5, 0, 2.27) - MID, Vector3((D1 - D0) * 0.5 + 0.075, 0.115, 0.04), R.STEEL, 0.01)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	for q: Array in [[f_go, F_R, 0.0], [f_go, F_L, 0.0], [s_go, S_R, 0.0], [s_go, S_L, 0.0]]:
		for st: Array in q[1]:
			var d := t - float(st[1])
			if d >= 0.0 and d < 0.45:
				var c: Vector3 = (q[0] as Callable).call(float(st[1])) - MID
				dust(S, Vector3(c.x, c.y, 0.0), d + 0.05, 0.08, Vector3.ZERO, 0.45)

static func dust(S: Array, c: Vector3, d: float, size: float, dir: Vector3, life: float) -> void:      # thinner than R.dust, so it never clots into an outline
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 5:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.5 + 1.1 * sqrt(g)) * (0.6 + 0.1 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.15 + 0.5 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.35 + 0.60 * sqrt(g)), Color(0.62, 0.60, 0.52, 0.12 * (1.0 - g)))

# ------------------------------------------------ walking on world footsteps (same text in door_stack and bounding_pairs)
## Smooth path through timed points [[t, value], ...] (float or Vector3), at rest at both ends.
static func path(ks: Array, t: float):
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[n - 1][0]):
		return ks[n - 1][1]
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h := float(ks[i + 1][0]) - float(ks[i][0])
	var u := (t - float(ks[i][0])) / h
	var m0 = _slope(ks, i)
	var m1 = _slope(ks, i + 1)
	return ks[i][1] * (2*u*u*u - 3*u*u + 1) + m0 * (h * (u*u*u - 2*u*u + u)) + ks[i + 1][1] * (3*u*u - 2*u*u*u) + m1 * (h * (u*u*u - u*u))

static func _slope(ks: Array, j: int):
	if j == 0 or j == ks.size() - 1:
		return ks[0][1] * 0.0
	var a := float(ks[j][0]) - float(ks[j - 1][0])
	var b := float(ks[j + 1][0]) - float(ks[j][0])
	return ((ks[j][1] - ks[j - 1][1]) * (b / a) + (ks[j + 1][1] - ks[j][1]) * (a / b)) / (a + b)

## One foot. st = [[lift, land], ...]; go(t) -> ground point under the body, hd(t) -> heading; a0, a1 = [sole point, yaw] at the start and the end.
## Between steps the foot stands still in the world, under where the body is halfway through that stance. Returns [sole, yaw, pitch, contact].
static func step(t: float, st: Array, go: Callable, hd: Callable, side: float, wide: float, a0: Array, a1: Array) -> Array:
	var i := 0
	while i < st.size() and t >= float(st[i][1]):
		i += 1
	var here := _plant(i, st, go, hd, side, wide, a0, a1)
	if i < st.size() and t > float(st[i][0]):
		var nx := _plant(i + 1, st, go, hd, side, wide, a0, a1)
		var far := (here[0] as Vector3).distance_to(nx[0])
		var s := (t - float(st[i][0])) / (float(st[i][1]) - float(st[i][0]))
		var b := _off(far)
		var a := _on(far)
		var q0 := _roll(here, b)
		var q1 := _roll(nx, a)
		var e := R.ss(0.0, 1.0, s)
		var run := clampf((far - 1.1) / 1.2, 0.0, 1.0)
		var z := lerpf(q0.z, q1.z, e) + (0.045 + 0.05 * minf(far, 1.0)) * pow(sin(PI * pow(s, 0.85)), 1.5) + 0.30 * run * pow(sin(PI * pow(s, 0.62)), 2.0)
		var q := q0.lerp(q1, e)
		return [Vector3(q.x, q.y, z), lerpf(here[1], nx[1], e), lerpf(b, a, R.ss(0.05, 0.85, s)) - 0.75 * run * sin(PI * pow(s, 0.6)), ""]
	var pit := 0.0
	if i > 0:
		var far0 := (here[0] as Vector3).distance_to(_plant(i - 1, st, go, hd, side, wide, a0, a1)[0])
		pit = _on(far0) * (1.0 - R.ss(0.0, 0.07, t - float(st[i - 1][1])))
	if i < st.size():
		var far1 := (here[0] as Vector3).distance_to(_plant(i + 1, st, go, hd, side, wide, a0, a1)[0])
		pit += _off(far1) * R.ss(-0.11, 0.0, t - float(st[i][0]))
	return [_roll(here, pit), here[1], pit, "flat" if absf(pit) < 0.001 else ("ball" if pit < 0.0 else "heel")]

static func _off(far: float) -> float:
	return -0.62 * clampf(far / 0.8, 0.0, 1.35)

static func _on(far: float) -> float:
	return 0.20 * clampf(far / 0.8 - 0.2, 0.0, 1.0)

static func _roll(a: Array, pit: float) -> Vector3:      # sole point of a foot rolled about its ball (toe down) or heel (toe up)
	var c := 0.135 if pit < 0.0 else -0.11
	return (a[0] as Vector3) + R.fwd(a[1], 0.0) * c - R.fwd(a[1], pit) * c

static func _plant(i: int, st: Array, go: Callable, hd: Callable, side: float, wide: float, a0: Array, a1: Array) -> Array:
	if i <= 0:
		return a0
	if i >= st.size():
		return a1
	var m := (float(st[i - 1][1]) + float(st[i][0])) * 0.5
	var h: float = hd.call(m)
	return [(go.call(m) as Vector3) + Vector3(0.04, side * wide, 0).rotated(Vector3(0, 0, 1), h), h + side * 0.08]
