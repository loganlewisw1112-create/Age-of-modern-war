extends RefCounted
## Near explosion: blown off its feet, lands on its upper back, skids, lies with flickering lights, then rolls backwards over the left shoulder
## straight into a three-point crouch and up to combat. The right hand never lets go of the rifle. Combat to combat, travels G.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.0
const HIT := 0.04
const OFF := 0.09              # feet leave the ground
const TL := 0.757              # upper back hits the ground
const IN := 2.30               # crouch reached; from here on rise(t - IN + 0.80)
const G := Vector2(-2.85, 0.0)
# used by rise()
const H0 := 2.8
const V0 := 4.5
const TC := 0.425
const FIST := Vector3(0.52, -0.25, 0.105)
const DOWN := 0.565
const UP := 0.96

static func info() -> Dictionary:
	return {"title": "Thrown and up again", "len": LEN, "loop": false}

static func high(_t: float) -> float:
	return 0.0

## The three-point crouch and rise of drop_landing (its time 0.80 .. 1.50).
static func rise(t: float) -> Dictionary:
	var p := R.combat()
	var h := high(t)
	var z: float
	if t < TC:
		z = h + 0.985
	elif t < TC + 0.14:      # the legs take the whole fall: speed at touch-down runs out smoothly
		z = _h(0.985, 0.47, -(V0 + 9.81 * TC) * 0.14, 0.0, (t - TC) / 0.14)
	else:
		z = trk([[TC + 0.14, 0.47], [0.68, 0.465], [0.90, 0.452], [1.10, 0.76], [1.26, 0.955], [1.40, 0.945]], t)
	var xy: Vector3 = trk([[0.0, Vector3(-0.03, 0.01, 0)], [TC, Vector3(-0.05, 0.01, 0)], [0.57, Vector3(-0.065, 0.01, 0)], [0.90, Vector3(-0.055, 0.01, 0)], [1.12, Vector3(-0.035, 0.0, 0)], [1.38, Vector3(-0.055, 0, 0)]], t)
	p.pel = Vector3(xy.x, xy.y, z)
	var a: Vector3 = trk([[0.0, Vector3(0.10, 0.02, 0.0)], [TC, Vector3(0.16, -0.05, 0.0)], [0.58, Vector3(0.05, -0.90, 0.10)], [0.90, Vector3(0.05, -0.92, 0.10)], [1.12, Vector3(0.26, -0.32, 0.0)], [1.36, Vector3(0.24, -0.16, 0.0)]], t)
	p.pyaw = a.x
	p.ppitch = a.y
	p.proll = a.z
	a = trk([[0.0, Vector3(0.22, -0.02, 0.05)], [TC, Vector3(0.28, -0.22, 0.0)], [0.565, Vector3(-0.12, -1.33, 0.42)], [0.66, Vector3(-0.12, -1.29, 0.42)], [0.93, Vector3(-0.12, -1.32, 0.42)], [1.14, Vector3(0.40, -0.66, -0.05)], [1.38, Vector3(0.36, -0.46, 0.0)]], t)
	p.cyaw = a.x
	p.cpitch = a.y
	p["croll"] = a.z
	a = trk([[0.0, Vector3(0.0, -0.62, 0.0)], [TC, Vector3(0.0, -0.50, 0.0)], [0.62, Vector3(0.06, -1.12, 0.04)], [0.70, Vector3(0.06, -1.04, 0.04)], [0.775, Vector3(0.05, -1.07, 0.04)], [0.85, Vector3(-0.02, 0.05, 0.0)], [0.92, Vector3(0.0, -0.02, 0.0)], [1.30, Vector3(0.02, -0.20, 0.16)]], t)
	p.hyaw = a.x
	p.hpitch = a.y
	p.hroll = a.z
	p.hoff = trk([[0.92, Vector3.ZERO], [1.28, p.hoff]], t)
	for k in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var g := FL if k == "l" else FR
		var yw := -0.04 if k == "l" else 0.55
		var b: float = trk([[0.0, -0.62], [TC, -0.42], [TC + 0.045, 0.0]] if k == "l" else [[0.0, -0.80], [TC, -0.45], [TC + 0.05, -0.10], [0.62, -0.62], [0.95, -0.62], [1.25, 0.0]], t)
		var q := roll_sole(g, yw, yw, b)
		if t < TC:       # hanging legs: slightly tucked, uneven, reaching for the ground
			var u := 1.0 - R.ss(0.05, TC, t)
			q += Vector3(-0.05 * u, -s * 0.03 * u, h + (0.10 if k == "l" else 0.03) * u)
		put_foot(p, k, [q, yw, b, "" if t < TC else ("flat" if absf(b) < 0.004 else "ball")])
	if t >= TC and t < 1.25:
		p["kr"] = (R.frames(p).kd_r as Vector3).normalized().lerp(Vector3(0.85, 0.45, 0.0), trk([[TC, 0.0], [0.58, 1.0], [0.95, 1.0], [1.25, 0.0]], t))
	legs(p)
	var hw := R.ss(TC + 0.03, DOWN, t) * (1.0 - R.ss(UP, UP + 0.12, t))
	if hw > 0.0:
		var q0: Vector3 = p.pel
		for n in 4:      # the planted fist holds the body down
			var v: Vector3 = FIST - (R.frames(p).shoulder_l as Vector3)
			if v.length() > 0.597:
				p.pel += v.normalized() * (v.length() - 0.597)
		p.pel = q0.lerp(p.pel, hw)
	var gq := qt([[0.0, Vector3(0.45, -0.45, 0.77), Vector3(-0.7, 0.2, 0.6)], [TC, Vector3(0.62, -0.25, 0.74), Vector3(-0.7, 0.1, 0.7)], [0.60, Vector3(0.80, 0.42, 0.20), Vector3(0, 0, 1)], [0.92, Vector3(0.80, 0.42, 0.24), Vector3(0, 0, 1)], [1.12, Vector3(0.96, 0.14, 0.16), Vector3(0, 0, 1)], [1.32, Vector3(1, 0, 0), Vector3(0, 0, 1)]], t)
	hold(p, trk([[0.0, Vector3(0.24, -0.02, -0.34)], [TC, Vector3(0.22, 0.02, -0.38)], [0.60, Vector3(-0.02, 0.20, -0.40)], [0.92, Vector3(-0.02, 0.20, -0.39)], [1.15, Vector3(0.20, 0.06, -0.24)]], t), gq, trk([[0.96, 0.0], [1.30, 1.0]], t))
	# left arm: out for balance, fist to the ground, back to the gun
	if t < DOWN:
		var w := R.ss(TC - 0.02, DOWN, t)
		var sh: Vector3 = R.frames(p).shoulder_l
		var o: Vector3 = trk([[0.0, Vector3(0.10, -0.44, 0.24)], [0.25, Vector3(0.10, -0.46, 0.16)], [TC, Vector3(0.20, -0.44, 0.12)]], t)
		p["lh"] = R.mix_item({"p": sh + o, "x": Vector3(0.25, -0.9, 0.1), "z": Vector3(0, 0.1, 1), "curl": 0.25}, {"p": FIST, "x": Vector3(0.25, -0.05, -1), "z": Vector3(1, 0, 0.25), "curl": 1.0}, w)
		var v: Vector3 = (p.lh.p as Vector3) - sh
		p.lh.p = sh + v.limit_length(0.597)
	else:
		var f := {"p": FIST, "x": Vector3(0.25, -0.05, -1), "z": Vector3(1, 0, 0.25), "curl": 1.0}
		if t <= UP:
			p["lh"] = f
			p["pins"] = {"hand l": FIST}
		else:
			var w := R.ss(UP, 1.24, t)
			if w < 1.0:
				var i := R.mix_item(f, R.grip(p, "rifle", "l"), w)
				i.p += Vector3(0, -0.07, 0) * sin(PI * w)
				var sh: Vector3 = R.frames(p).shoulder_l
				i.p = sh + ((i.p as Vector3) - sh).limit_length(0.597)
				p["lh"] = i
	p.polel = trk([[0.0, Vector3(-0.3, -0.3, -1.0)], [0.60, Vector3(-0.5, -0.9, 0.1)], [0.95, Vector3(-0.5, -0.9, 0.1)], [1.25, p.polel]], t)
	p.poler = trk([[0.0, Vector3(-0.7, 0.7, -0.4)], [0.60, Vector3(-0.8, 0.6, 0.2)], [0.95, Vector3(-0.8, 0.6, 0.2)], [1.28, p.poler]], t)
	return p


static func hips(t: float) -> Vector3:
	if t < HIT:
		return Vector3(-0.055, 0, 0.945)
	if t < 0.08:
		var s := t - HIT
		return Vector3(-0.055 - 31.25 * s * s, 0, 0.945 + 28.75 * s * s)
	if t < TL:                 # free flight
		var s := t - 0.08
		return Vector3(-0.105 - 2.5 * s, 0, 0.991 + 2.3 * s - 4.905 * s * s)
	var e: Vector3 = rise(0.80).pel
	var z: float = trk([[TL, 0.300], [0.85, 0.165, "x"], [0.91, 0.205], [0.98, 0.165, "x"], [1.03, 0.172], [1.08, 0.165], [1.60, 0.165], [1.74, 0.175], [1.94, 0.58], [2.02, 0.735], [2.10, 0.72], [IN, e.z]], t)
	if t < 1.35:
		return Vector3(_h(-1.7975, -2.24, -1.55 * (1.35 - TL), 0.0, (t - TL) / (1.35 - TL)), 0, z)
	return trk([[1.35, Vector3(-2.24, 0, 0)], [1.60, Vector3(-2.24, 0, 0)], [1.74, Vector3(-2.18, 0, 0)], [1.94, Vector3(-2.46, 0, 0)], [2.10, Vector3(-2.72, 0.01, 0)], [IN, Vector3(G.x + e.x, e.y, 0)]], t) + Vector3(0, 0, z)

static func ground(t: float) -> Vector2:
	var v := hips(minf(t, IN))
	return Vector2(clampf(v.x + 0.055 * (1.0 - R.ss(0.0, 0.3, t)), G.x, 0.0), 0.0) if t < IN else Vector2(lerpf(maxf(v.x, G.x), G.x, R.ss(IN, 2.7, t)), 0.0)

## Orientation key: leaned back by deg (0 upright, 90 on its back, 180 upside down, 270 face down), turned by yaw, tilted over by tilt.
static func lean(t: float, deg: float, yaw := 0.0, tilt := 0.0) -> Array:
	var a := deg_to_rad(deg)
	var b := Basis(Vector3(0, 0, 1), yaw) * Basis(Vector3(0, -1, 0), a) * Basis(Vector3(1, 0, 0), tilt)
	return [t, b.x, b.z]

static func key(t: float, b: Basis) -> Array:
	return [t, b.x, b.z]

static func lights(t: float) -> float:
	if t < TL:
		return 1.0
	for q: Array in [[0.80, 0.0], [0.86, 0.7], [0.93, 0.1], [0.97, 0.8], [1.08, 0.25], [1.12, 0.0], [1.22, 0.05], [1.25, 0.6], [1.31, 0.0], [1.42, 0.1], [1.45, 0.8], [1.49, 0.3], [1.55, 0.9]]:
		if t < float(q[0]):
			return q[1]
	return 1.0

static func pose(t: float) -> Dictionary:
	if t >= IN:
		var q := rise(t - IN + 0.80)
		shift(q, ground(t) - G)
		return q
	var c := R.combat()
	var e := rise(0.80)
	var fc := R.frames(c)
	var fe := R.frames(e)
	var p := R.combat()
	p.pel = hips(t)
	p["pB"] = qt([key(0.0, bas(fc.pelvis)), key(HIT, bas(fc.pelvis)), lean(0.22, 28.0, 0.12, 0.05), lean(0.48, 66.0, 0.10, 0.08), lean(TL, 100.0, 0.05), lean(0.86, 88.0, 0.02), lean(0.98, 90.0), lean(1.60, 90.0), lean(1.74, 98.0), lean(1.94, 165.0, 0.0, 0.05), lean(2.10, 222.0, 0.0, 0.12), key(IN, bas(fe.pelvis))], t)
	p["cB"] = qt([key(0.0, bas(fc.chest)), key(HIT, bas(fc.chest)), lean(0.14, 16.0, 0.05, 0.10), lean(0.26, 44.0, -0.10, 0.12), lean(0.50, 74.0, -0.05, 0.10), lean(TL, 96.0, 0.0, 0.03), lean(0.87, 88.0), lean(0.98, 90.0), lean(1.60, 90.0), lean(1.74, 74.0, 0.0, 0.05), lean(1.92, 108.0, 0.0, 0.15), [2.10, Vector3(-0.97, 0.15, 0.05), Vector3(0.10, 0.74, -0.67)], key(IN, bas(fe.chest))], t)
	p["hB"] = qt([key(0.0, bas(fc.head)), key(HIT + 0.02, bas(fc.head)), lean(0.12, -22.0, 0.05), lean(0.26, 30.0, 0.0), lean(0.52, 58.0), lean(TL, 78.0), lean(0.82, 104.0, 0.0, 0.1), lean(0.92, 84.0, 0.0, 0.15), lean(1.02, 88.0, 0.0, 0.32), lean(1.40, 88.0, 0.0, 0.32), lean(1.47, 84.0, 0.0, 0.05), lean(1.60, 70.0), lean(1.74, 40.0), lean(1.92, 78.0, 0.0, 0.25), [2.10, Vector3(-0.55, -0.30, -0.78), Vector3(-0.30, 0.92, -0.20)], key(IN, bas(fe.head))], t)
	p.hoff = trk([[0.0, c.hoff], [HIT, c.hoff], [0.16, Vector3.ZERO], [1.74, Vector3.ZERO], [1.92, Vector3(0.02, 0, 0.01)], [2.02, Vector3(0, 0.04, 0.05)], [2.12, Vector3(0, 0.03, 0.03)], [IN, e.hoff]], t)
	# legs: soles relative to the hips
	if t < OFF:
		for k in ["l", "r"]:
			var b: float = trk([[0.05, 0.0], [OFF, 0.16 if k == "l" else -0.12]], t)
			put_foot(p, k, [roll_sole(FL if k == "l" else FR, -0.04 if k == "l" else 0.55, -0.04 if k == "l" else 0.55, b), -0.04 if k == "l" else 0.55, b, "flat" if absf(b) < 0.004 else ("heel" if b > 0.0 else "ball")])
	else:
		var h0 := hips(OFF)
		var h1 := hips(IN)
		var g := Vector3(G.x, G.y, 0)
		var l := [[OFF, roll_sole(FL, -0.04, -0.04, 0.16) - h0], [0.25, Vector3(0.60, -0.15, -0.74)], [0.50, Vector3(0.92, -0.17, -0.27)], [TL, Vector3(0.90, -0.19, 0.36)], [0.88, Vector3(1.02, -0.20, 0.14)], [0.98, Vector3(1.07, -0.20, -0.048), "x"], [1.60, Vector3(1.07, -0.20, -0.048)],
			[1.78, Vector3(0.55, -0.17, 0.52)], [1.94, Vector3(-0.30, -0.15, 0.66)], [2.03, Vector3(-0.64, -0.15, 0.22)], [2.11, Vector3(-0.50, -0.15, -0.26)], [2.19, Vector3(-0.08, -0.14, -0.44)], [IN, (e.fl as Vector3) + g - h1]]
		var r := [[OFF, roll_sole(FR, 0.55, 0.55, -0.12) - h0], [0.25, Vector3(0.36, 0.17, -0.84)], [0.50, Vector3(0.80, 0.19, -0.45)], [TL, Vector3(0.72, 0.21, 0.46)], [0.90, Vector3(0.70, 0.22, 0.10)], [1.02, Vector3(0.62, 0.22, -0.163), "x"], [1.60, Vector3(0.62, 0.22, -0.163)],
			[1.78, Vector3(0.46, 0.19, 0.46)], [1.94, Vector3(-0.42, 0.18, 0.55)], [2.10, Vector3(-0.68, 0.16, -0.12)], [2.22, (e.fr as Vector3) + g - hips(2.22)], [IN, (e.fr as Vector3) + g - h1]]
		p.fl = p.pel + (trk(l, t) as Vector3)
		p.fr = p.pel + (trk(r, t) as Vector3)
		var ef: Array = R._foot(e, "l")
		var er: Array = R._foot(e, "r")
		p["flB"] = qt([lean(OFF, 9.0, -0.04), lean(0.25, 6.0), lean(0.50, 42.0), lean(TL, 88.0), lean(0.98, 86.0, -0.10), lean(1.60, 86.0, -0.10), lean(1.78, 122.0), lean(1.94, 200.0), lean(2.03, 255.0), lean(2.11, 292.0), lean(2.19, 325.0), [IN, ef[1], ef[2]]], t)
		p["frB"] = qt([lean(OFF, -7.0, 0.55), lean(0.25, -14.0, 0.3), lean(0.50, 35.0, 0.15), lean(TL, 84.0, 0.1), lean(1.02, 0.0, 0.18), lean(1.60, 0.0, 0.18), lean(1.78, 105.0, 0.1), lean(1.94, 205.0), lean(2.10, 300.0), [2.22, er[1], er[2]], [IN, er[1], er[2]]], t)
		for k in ["l", "r"]:
			var stood: bool = k == "r" and t >= 2.22
			if stood:          # right foot is down: it stays exactly there while the hips settle
				p.fr = (e.fr as Vector3) + g
			p["c" + k] = "ball" if stood else ""
			for n in 4:        # a flying foot stays within the leg's reach
				var f := R.frames(p)
				var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
				if v.length() > 1.005:
					p["f" + k] -= v.normalized() * (v.length() - 1.005)
			var f := R.frames(p)
			var u: Vector3 = (bas(f.pelvis).inverse() * ((f["ankle_goal_" + k] as Vector3) - (f["hip_" + k] as Vector3))).normalized()
			var kd := bas(f.pelvis) * Vector3(-u.z, 0.18 * (-1.0 if k == "l" else 1.0), u.x)
			p["k" + k] = (fc["kd_" + k] as Vector3).normalized().lerp(kd, R.ss(OFF, 0.24, t)).lerp((fe["kd_" + k] as Vector3).normalized(), R.ss(2.22, IN, t))
	# the rifle stays in the right hand
	var go: Dictionary = R._T()
	var eb := bas(B.fx(go, e.rp, e.rd, e.ru))
	var eo: Vector3 = (R.grip(e, "rifle", "r").p as Vector3) - (fe.shoulder_r as Vector3)
	var z := Vector3(0, 0, 1)
	var gb := qt([[0.0, Vector3(1, 0, 0), z], [HIT, Vector3(1, 0, 0), z], [0.24, Vector3(0.70, 0.18, 0.69), Vector3(-0.7, 0, 0.7)], [0.52, Vector3(0.55, -0.10, 0.83), Vector3(-0.8, 0, 0.55)], [TL, Vector3(0.62, -0.45, 0.62), Vector3(-0.6, 0.2, 0.75)], [0.88, Vector3(0.64, -0.74, 0.06), z], [0.98, Vector3(0.64, -0.75, 0.13), z], [1.56, Vector3(0.64, -0.75, 0.12), z],
		[1.67, Vector3(0.55, -0.12, 0.83), Vector3(-0.7, 0, 0.6)], [1.78, Vector3(0.95, 0.27, 0.16), z], [1.94, Vector3(0.86, 0.36, 0.34), z], [2.10, Vector3(0.82, 0.42, 0.36), z], key(IN, eb)], t)
	hold(p, trk([[0.05, Vector3(0.27, -0.10, -0.10)], [0.24, Vector3(0.30, 0.10, -0.18)], [0.52, Vector3(0.36, 0.14, 0.06)], [TL, Vector3(0.34, 0.12, 0.26)], [0.90, Vector3(0.36, 0.07, 0.20)], [0.98, Vector3(0.36, 0.07, 0.225)], [1.56, Vector3(0.36, 0.07, 0.225)], [1.67, Vector3(0.33, 0.14, 0.32)], [1.78, Vector3(0.26, 0.34, 0.14)], [1.94, Vector3(0.30, 0.34, 0.14)], [2.10, Vector3(0.22, 0.34, 0.02)], [IN, eo]], t), gb, trk([[HIT, 1.0], [0.16, 0.0]], t))
	# left arm torn off the gun, slaps the ground, pushes through the roll
	var w := R.ss(0.06, 0.18, t)
	if w > 0.0:
		var hb := qt([[0.06, Vector3(0.75, 0.65, 0.1), Vector3(0, 0, -1)], [0.26, Vector3(0.35, -0.6, 0.7), Vector3(-0.8, 0, 0.4)], [0.52, Vector3(0.1, -0.7, 0.7), Vector3(-0.8, 0.1, 0.4)], [TL, Vector3(-0.3, -0.9, 0.2), z], [0.90, Vector3(-0.2, -0.95, 0.0), z], [1.60, Vector3(-0.2, -0.95, 0.0), z], [1.80, Vector3(0.4, -0.9, 0.0), z], [2.10, Vector3(0.6, -0.8, -0.1), z], [IN, Vector3(0.25, -0.05, -1), Vector3(1, 0, 0.25)]], t)
		var lo: Vector3 = trk([[0.06, Vector3(0.45, 0.15, -0.09)], [0.26, Vector3(0.30, -0.40, 0.22)], [0.52, Vector3(0.12, -0.42, 0.38)], [TL, Vector3(-0.12, -0.50, 0.10)], [0.87, Vector3(-0.14, -0.55, -0.085)], [1.60, Vector3(-0.14, -0.55, -0.085)], [1.80, Vector3(0.20, -0.52, -0.09)], [1.94, Vector3(0.28, -0.48, -0.03)], [2.10, Vector3(0.20, -0.50, 0.02)], [IN, FIST - (fe.shoulder_l as Vector3)]], t)
		free_hand(p, w, lo, hb.x, hb.z, trk([[0.1, 0.5], [0.3, 0.1], [1.2, 0.35], [1.8, 0.1], [IN, 1.0]], t))
		p.lh.p.z = maxf((p.lh.p as Vector3).z, 0.055)
	p.polel = trk([[0.05, c.polel], [0.26, Vector3(-0.3, -0.5, -0.9)], [TL, Vector3(-0.8, -0.3, 0.3)], [0.95, Vector3(0.5, -0.4, 0.4)], [1.60, Vector3(0.5, -0.4, 0.4)], [1.94, Vector3(-0.3, -0.6, 0.8)], [IN, e.polel]], t)
	p.poler = trk([[0.05, c.poler], [0.26, Vector3(-0.5, 0.8, -0.4)], [TL, Vector3(-0.2, 1.0, 0.1)], [1.60, Vector3(-0.2, 1.0, 0.1)], [1.94, Vector3(-0.3, 0.9, 0.4)], [IN, e.poler]], t)
	p["lit"] = lights(t)
	shift(p, ground(t))
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var o := Vector3(-ground(t).x, 0, 0)
	var d := t - HIT
	R.flash(S, o + Vector3(1.05, 0.15, 0.30), d + 0.03, 0.80, 0.15)
	R.sparks(S, T, o + Vector3(1.0, 0.12, 0.25), d + 0.02, 30, 5.5, Vector3(-0.8, 0.0, 0.8), 0.6, 7)
	haze(S, o + Vector3(1.05, 0.15, 0), d, 0.60, Vector3(-0.7, 0, 0.35), 1.1, 0.09)
	haze(S, o + Vector3(0.75, 0.10, 0), d - 0.03, 0.45, Vector3(-1.0, 0, 0.45), 1.0, 0.08)
	R.smoke(S, o + Vector3(1.05, 0.15, 0.10), t, 0.16, 9.0, Color(0.30, 0.29, 0.28, 0.11 * (1.0 - R.ss(0.7, 1.7, t))), 0.55, 0.08)
	haze(S, o + Vector3(-2.35, -0.25, 0), t - TL, 0.34, Vector3(-0.30, -0.20, 0.05), 0.7, 0.08)
	haze(S, o + Vector3(-2.35, 0.25, 0), t - TL, 0.34, Vector3(-0.30, 0.20, 0.05), 0.7, 0.08)
	for i in 4:      # skid
		var x := -2.35 - 0.13 * i
		haze(S, o + Vector3(x, 0.24 * (1 if i % 2 == 0 else -1), 0), t - TL - 0.05 - 0.09 * i, 0.20, Vector3(-0.15, 0.10 * (1 if i % 2 == 0 else -1), 0), 0.6, 0.07)
	R.sparks(S, T, o + Vector3(-2.35, 0.1, 0.05), t - TL, 12, 2.6, Vector3(-0.8, 0.1, 0.5), 0.36, 11)
	R.sparks(S, T, o + Vector3(-2.60, -0.15, 0.05), t - TL - 0.14, 7, 2.0, Vector3(-0.7, -0.3, 0.4), 0.30, 13)
	R.sparks(S, T, o + Vector3(-2.48, 0.05, 0.36), t - 1.43, 5, 1.2, Vector3(0.2, 0.1, 1.0), 0.28, 15)
	haze(S, o + FR + Vector3(G.x, 0, 0), t - 2.22, 0.24, Vector3(-0.15, 0, 0), 0.5, 0.13)
	haze(S, o + FL + Vector3(G.x, 0, 0), t - 2.30, 0.20, Vector3(0.12, 0, 0), 0.5, 0.13)

# ---------------------------------------------------------------- shared helpers (copied between the close-combat clips)
## Smooth track through keys [[time, value, "x"?], ...] without stopping at each key. "x" = arrive at full speed (an impact).
static func trk(ks: Array, t: float):
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[n - 1][0]):
		return ks[n - 1][1]
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = float(ks[i + 1][0]) - float(ks[i][0])
	var s: float = (t - float(ks[i][0])) / h
	var hit: bool = ks[i + 1].size() > 2
	if ks[i][1] is Vector3:
		var o := Vector3.ZERO
		for c in 3:
			o[c] = _h(ks[i][1][c], ks[i + 1][1][c], _sl(ks, i, c) * h, (1.3 * (ks[i + 1][1][c] - ks[i][1][c])) if hit else _sl(ks, i + 1, c) * h, s)
		return o
	return _h(ks[i][1], ks[i + 1][1], _sl(ks, i, -1) * h, (1.3 * (float(ks[i + 1][1]) - float(ks[i][1]))) if hit else _sl(ks, i + 1, -1) * h, s)

static func _h(a: float, b: float, m0: float, m1: float, s: float) -> float:
	return a * (2 * s * s * s - 3 * s * s + 1) + m0 * (s * s * s - 2 * s * s + s) + b * (3 * s * s - 2 * s * s * s) + m1 * (s * s * s - s * s)

static func _sl(ks: Array, i: int, c: int) -> float:   # slope at key i; zero at the ends and at turning points, so nothing overshoots
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var v: Array = []
	for j in [i - 1, i, i + 1]:
		v.append(float(ks[j][1]) if c < 0 else float(ks[j][1][c]))
	var h0 := float(ks[i][0]) - float(ks[i - 1][0])
	var h1 := float(ks[i + 1][0]) - float(ks[i][0])
	var d0: float = (v[1] - v[0]) / h0
	var d1: float = (v[2] - v[1]) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var a := 2.0 * h1 + h0
	var b := h1 + 2.0 * h0
	return (a + b) / (a / d0 + b / d1)

static func rot(yaw: float, pitch: float, x := 1.0, z := 0.0) -> Vector3:   # foot-frame point (x along the sole, z above it)
	return R.fwd(yaw, pitch) * x + Vector3(-cos(yaw) * sin(pitch), -sin(yaw) * sin(pitch), cos(pitch)) * z

## Sole point of a foot that stands at flat point g, rolled about its ball (pitch < 0) or heel (pitch > 0).
static func roll_sole(g: Vector3, yaw0: float, yaw: float, b: float) -> Vector3:
	if b > 0.0:
		return g - R.fwd(yaw0, 0) * 0.11 + R.fwd(yaw, b) * 0.11
	return g + R.fwd(yaw0, 0) * 0.135 - R.fwd(yaw, b) * 0.135

## Steps. st = [[land, leave, flat point, yaw, lift of the step that follows], ...]; pit / yw = tracks of extra pitch and yaw. Returns [sole, yaw, pitch, contact].
static func foot(st: Array, pit: Array, yw: Array, t: float) -> Array:
	var b: float = trk(pit, t)
	var dy: float = trk(yw, t)
	for i in st.size():
		var q: Array = st[i]
		if t <= float(q[1]) or i == st.size() - 1:
			return [roll_sole(q[2], q[3], float(q[3]) + dy, b), float(q[3]) + dy, b, "flat" if absf(b) < 0.004 else ("ball" if b < 0.0 else "heel")]
		var n: Array = st[i + 1]
		if t < float(n[0]):
			var s := (t - float(q[1])) / (float(n[0]) - float(q[1]))
			var p0 := roll_sole(q[2], q[3], float(q[3]) + float(trk(yw, q[1])), trk(pit, q[1]))
			var p1 := roll_sole(n[2], n[3], float(n[3]) + float(trk(yw, n[0])), trk(pit, n[0]))
			var o := p0.lerp(p1, s * s * (3.0 - 2.0 * s))
			o.z += float(q[4]) * pow(sin(PI * s), 1.3)
			o.z = maxf(o.z, maxf(0.135 * sin(-b), 0.11 * sin(b)) + 0.002)
			return [o, lerpf(q[3], n[3], s * s * (3.0 - 2.0 * s)) + dy, b, ""]
	return []

static func put_foot(p: Dictionary, k: String, f: Array) -> void:
	p["f" + k] = f[0]
	p["f" + k + "yaw"] = f[1]
	p["f" + k + "pitch"] = f[2]
	p["c" + k] = f[3]

## Hips can never be further from a foot than the leg is long.
static func legs(p: Dictionary, reach := 1.012) -> void:
	for n in 4:
		var f := R.frames(p)
		for k in ["l", "r"]:
			var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
			if v.length() > reach:
				p.pel += v.normalized() * (v.length() - reach)

static func bas(F: Dictionary) -> Basis:
	return Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1)))

## Hold the rifle by its grip: wrist of the right hand at h, bore x, top z.
static func gun(p: Dictionary, h: Vector3, x: Vector3, z: Vector3) -> void:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	p["rd"] = x
	p["ru"] = z
	p["rp"] = h - x * 0.195 - z.cross(x) * 0.040 + z * 0.105

## The rifle never leaves the reach of the hands that hold it.
static func reach(p: Dictionary, mx := 0.598) -> void:
	for n in 6:
		var f := R.frames(p)
		for k in ["r", "l"]:
			if p.get(k + "h", "rifle") is String and p.get(k + "h", "rifle") == "rifle":
				var h: Dictionary = R.grip(p, "rifle", k)
				var v: Vector3 = f["shoulder_" + k] - h.p
				if v.length() > mx:
					p.rp += v.normalized() * (v.length() - mx)

## Combat stance plus tracks. K: pel (V3 shift), pr cr hr (V3 yaw pitch roll added to pelvis, chest, head), ho (V3 neck shift added),
## ew (1 = rifle hangs from the eye, 0 = carried), cf (carried rifle follows the chest 0..1), gh (V3 right hand shift), gr (V3 rotation vector of the rifle).
static func body(t: float, K: Dictionary) -> Dictionary:
	var p := R.combat()
	if K.has("pel"):
		p.pel += trk(K.pel, t)
	for q: Array in [["pr", "p"], ["cr", "c"], ["hr", "h"]]:
		if K.has(q[0]):
			var v: Vector3 = trk(K[q[0]], t)
			p[q[1] + "yaw"] = float(p.get(q[1] + "yaw", 0.0)) + v.x
			p[q[1] + "pitch"] = float(p.get(q[1] + "pitch", 0.0)) + v.y
			p[q[1] + "roll"] = float(p.get(q[1] + "roll", 0.0)) + v.z
	if K.has("ho"):
		p.hoff += trk(K.ho, t)
	return p

static func carry(p: Dictionary, t: float, K: Dictionary) -> void:
	var c := R.combat()
	var h0: Vector3 = R.grip(c, "rifle", "r").p
	var w: float = trk(K.ew, t) if K.has("ew") else 1.0
	var F0: Dictionary = R.frames(c).chest
	var F: Dictionary = R.frames(p).chest
	var cf: float = K.get("cf", 1.0)
	var Q := Basis.IDENTITY.slerp((bas(F) * bas(F0).inverse()).orthonormalized(), cf * (1.0 - w))
	var hc: Vector3 = h0.lerp(B.bp(F, Vector3.ZERO) + Q * (h0 - B.bp(F0, Vector3.ZERO)), cf)
	R.sight(p, Vector3(1, 0, 0))
	var ha: Vector3 = R.grip(p, "rifle", "r").p
	var g := hc.lerp(ha, w)
	if K.has("gh"):
		g += trk(K.gh, t)
	if K.has("gr"):
		var v: Vector3 = trk(K.gr, t)
		if v.length() > 0.0001:
			Q = Basis(v.normalized(), v.length()) * Q
	gun(p, g, Q.x, Q.z)

const FL := Vector3(0.27, -0.12, 0)     # combat feet
const FR := Vector3(-0.31, 0.15, 0)

## Smooth orientation track: ks = [[time, forward, up], ...] -> Basis(forward, right, up).
static func qt(ks: Array, t: float) -> Basis:
	var a: Array = []
	var b: Array = []
	var last := Quaternion.IDENTITY
	for k: Array in ks:
		var x: Vector3 = (k[1] as Vector3).normalized()
		var z: Vector3 = k[2]
		z = (z - x * z.dot(x)).normalized()
		var q := Basis(x, z.cross(x), z).get_rotation_quaternion()
		if not a.is_empty() and q.dot(last) < 0.0:
			q = -q
		last = q
		var hit: Array = ["x"] if k.size() > 3 else []
		a.append([k[0], Vector3(q.x, q.y, q.z)] + hit)
		b.append([k[0], q.w] + hit)
	var v: Vector3 = trk(a, t)
	return Basis(Quaternion(v.x, v.y, v.z, trk(b, t)).normalized())

## World -> body space: everything slides back by the ground already covered.
static func shift(p: Dictionary, g: Vector2) -> void:
	var v := Vector3(g.x, g.y, 0)
	for k in ["pel", "fl", "fr", "rp"]:
		p[k] -= v
	for k in ["lh", "rh"]:
		if p.has(k) and p[k] is Dictionary:
			p[k].p -= v
	for k in p.get("pins", {}):
		p.pins[k] -= v

## Left hand: from the rifle (w 0) to a free pose given from the shoulder (w 1).
static func free_hand(p: Dictionary, w: float, off: Vector3, x: Vector3, z: Vector3, curl: float) -> void:
	if w <= 0.0:
		return
	var h := {"p": (R.frames(p).shoulder_l as Vector3) + off.limit_length(0.597), "x": x, "z": z, "curl": curl}
	p["lh"] = R.mix_item(R.grip(p, "rifle", "l"), h, w) if w < 1.0 else h

## Soft dust without a hard rim: age d s, size metres, dir = drift.
static func haze(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6, a := 0.11) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 6:
		var an := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(an), sin(an), 0) * size * (0.35 + 0.75 * sqrt(g)) * (0.5 + 0.12 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.12 + 0.45 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.20 + 0.38 * sqrt(g)), Color(0.68, 0.65, 0.56, a * (1.0 - g)))

## Rifle in the right hand, placed from the right shoulder (off) with orientation b; w 1 = back in front of the eye.
static func hold(p: Dictionary, off: Vector3, b: Basis, w := 0.0) -> void:
	var h: Vector3 = (R.frames(p).shoulder_r as Vector3) + off.limit_length(0.597)
	if w > 0.0:
		R.sight(p, Vector3(1, 0, 0))
		h = h.lerp(R.grip(p, "rifle", "r").p, w)
	gun(p, h, b.x, b.z)
