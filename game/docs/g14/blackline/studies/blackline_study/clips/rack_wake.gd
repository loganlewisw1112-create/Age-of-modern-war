extends RefCounted
## Six stand dark in the rack. The lamps run down the line, each one faster than the last; an eye lights under each. Then every head comes to the front at once, the clamps open, and the six step out on the same beat. Each ends in R.ready(), 1.30 m in front of where it stood.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const LEN := 5.4
const Z := Vector3(0, 0, 1)
const GAP := 0.98
const WAKE := [0.45, 0.83, 1.15, 1.41, 1.62, 1.79]
const FRONT := 2.42          # all heads snap level
const CLAMP := 2.72          # the rack lets go
const GO := 2.92             # first foot
const OUT := 1.30
const EYE := [0.0, 0.035, -0.020, 0.015, -0.030, 0.030]      # hair of difference in the beat

static func info() -> Dictionary:
	return {"title": "Rack wake (squad)", "len": LEN, "loop": false, "cw": 80, "ch": 60, "px": 0.44, "py": 0.67}

static func spot(i: int) -> Vector3:
	return Vector3(0, (i - 2.5) * GAP, 0)

static func light(i: int, t: float) -> float:
	var d := t - float(WAKE[i])
	if d < 0.0:
		return 0.0
	for q: Array in [[0.04, 0.6], [0.09, 0.0], [0.13, 0.5], [0.16, 0.15]]:
		if d < float(q[0]):
			return q[1]
	return H.trk([[0.16, 0.5], [0.40, 1.0]], d)

static func one(i: int, t: float) -> Dictionary:
	var r := R.ready()
	var j: float = EYE[i]
	var g := t - j
	if g > 4.86:
		return r.merged({"pel": (r.pel as Vector3) + Vector3(OUT, 0, 0), "fl": (r.fl as Vector3) + Vector3(OUT, 0, 0), "fr": (r.fr as Vector3) + Vector3(OUT, 0, 0), "rp": (r.rp as Vector3) + Vector3(OUT, 0, 0)}, true)
	var p := r.duplicate()
	var d := t - float(WAKE[i])
	var a := 1.0 if i % 2 == 0 else -1.0
	# asleep: chin on the chest, shoulders a little down; the wake is two servo jerks and a slow lift
	var up: float = H.trk([[0.0, 0.0], [0.10, 0.0], [0.15, 0.10], [0.24, 0.07], [0.34, 0.07], [0.62, 0.80], [0.70, 0.78]], d)
	var fin: float = H.trk([[FRONT, 0.0], [FRONT + 0.11, 1.03], [FRONT + 0.18, 1.0]], g)
	up = lerpf(up, 1.0, fin)
	var walk: float = R.ss(GO, GO + 0.3, g) * (1.0 - R.ss(4.40, 4.80, g))
	var x: float = H.trk([[GO - 0.10, 0.0], [GO + 0.12, 0.045], [GO + 0.42, 0.33], [GO + 0.98, 0.98], [GO + 1.42, 1.28], [GO + 1.62, OUT + 0.012], [4.80, OUT]], g)
	var ph := (g - GO) / 0.50      # one step
	var bob := (-0.022 + 0.020 * cos(TAU * (ph - 0.72))) * walk
	var sag: float = H.trk([[GO + 1.42, 0.0], [GO + 1.56, -0.030], [GO + 1.80, 0.0]], g)
	var side := 0.022 * sin(PI * (ph - 0.35)) * walk
	p.pel = (r.pel as Vector3) + Vector3(x, side, bob + sag - 0.010 * (1.0 - up))
	p.pyaw = 0.05 * sin(PI * (ph + 0.15)) * walk
	p.ppitch = -0.035 * walk
	p.cyaw = float(r.cyaw) - 0.05 * sin(PI * (ph + 0.15)) * walk
	p.cpitch = float(r.cpitch) - 0.085 * (1.0 - up) - 0.05 * walk
	p.hyaw = lerpf(lerpf(0.05, H.trk([[0.34, 0.02], [0.66, 0.10 + 0.10 * a], [0.95, 0.10 + 0.10 * a], [1.08, -0.05]], d), R.ss(0.30, 0.6, d)), float(r.hyaw), fin)
	p.hpitch = lerpf(-0.95, float(r.hpitch), up) - 0.02 * walk
	p.hroll = lerpf(0.06 * a, 0.0, up)
	# left, right, left into the stance
	var fl: Vector3 = r.fl
	var fr: Vector3 = r.fr
	H.put_foot(p, "l", H.foot([[0.0, GO + 0.03, fl, r.flyaw, 0.075], [GO + 0.45, GO + 1.02, Vector3(0.62, -0.150, 0), -0.06, 0.080], [GO + 1.44, 99.0, fl + Vector3(OUT, 0, 0), r.flyaw, 0]], [[GO - 0.08, 0.0], [GO + 0.03, -0.22], [GO + 0.30, 0.16], [GO + 0.45, 0.17], [GO + 0.53, 0.0], [GO + 0.76, 0.0], [GO + 1.02, -0.52], [GO + 1.30, 0.06], [GO + 1.44, 0.06], [GO + 1.50, 0.0]], [[0.0, 0.0]], g))
	H.put_foot(p, "r", H.foot([[0.0, GO + 0.54, fr, r.fryaw, 0.085], [GO + 0.95, 99.0, fr + Vector3(OUT, 0, 0), r.fryaw, 0]], [[GO + 0.20, 0.0], [GO + 0.54, -0.52], [GO + 0.80, 0.15], [GO + 0.95, 0.17], [GO + 1.03, 0.0]], [[0.0, 0.0]], g))
	H.legs(p)
	var c := R.frames(p)
	# the rifle rides on the chest
	var f0 := R.frames(r)
	var M := H.bas(c.chest) * H.bas(f0.chest).transposed()
	var o0: Vector3 = B.bp(f0.chest, Vector3.ZERO)
	var W := R.B.bp(c.chest, Vector3.ZERO) as Vector3
	var q := Basis(M.get_rotation_quaternion().slerp(Quaternion.IDENTITY, 0.35))
	p.rp = W + q * ((r.rp as Vector3) - o0) + Vector3(0, 0, 0.008 * sin(TAU * (ph - 0.6)) * walk)
	p.rd = q * (r.rd as Vector3)
	p.ru = q * (r.ru as Vector3)
	H.reach(p)
	return p

static func squad(t: float) -> Array:
	var o: Array = []
	for i in 6:
		var p := one(i, t)
		p.lit = light(i, t)
		p.root = Transform3D(Basis(), spot(i))
		o.append(p)
	return o

static func pose(t: float) -> Dictionary:
	return squad(t)[0]

static func plug(i: int, t: float) -> Array:      # umbilical: from the rack to the back; let go, it swings home
	var s := spot(i)
	var a := s + Vector3(-0.60, 0.20, 1.98)
	var g := t - CLAMP - float(EYE[i])
	var b: Vector3
	if g < 0.0:
		var p := one(i, t)
		b = s + (B.bp(R.frames(p).chest, Vector3(-0.165, 0.045, 0.20)) as Vector3)
		return [a, a.lerp(b, 0.45) + Vector3(-0.08, 0.10, -0.26), b]
	var w := 1.05 * exp(-g / 0.55) * cos(g * 6.5) * (1.0 if g > 0.0 else 0.0)
	b = a + Vector3(sin(w) * 0.52 + 0.04, -0.10 * exp(-g / 0.5), -cos(w) * 0.52)
	return [a, a.lerp(b, 0.5) + Vector3(-0.03, 0.02, 0.0), b]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var pt := R.M.part(S, 0)
	var w := 3.0 * GAP + 0.05
	R.block(S, T, Vector3(-0.66, 0, 0.05), Vector3(0.24, w + 0.06, 0.05), R.CONCRETE, 0.02)
	R.block(S, T, Vector3(-0.60, 0, 2.60), Vector3(0.12, w + 0.04, 0.075), R.STEEL, 0.02)
	B.rod(pt, T, Vector3(-0.72, -w, 1.30), Vector3(-0.72, w, 1.30), 0.030, R.STEEL)
	for i in 7:
		var y := (i - 3) * GAP
		R.block(S, T, Vector3(-0.70, y, 1.32), Vector3(0.045, 0.040, 1.28), R.STEEL, 0.010)
		B.rod(pt, T, Vector3(-0.92, y, 0.05), Vector3(-0.72, y, 1.0), 0.022, R.STEEL)
	for i in 6:
		var s := spot(i)
		var op := R.ss(CLAMP + float(EYE[i]), CLAMP + float(EYE[i]) + 0.12, t)
		var d := t - float(WAKE[i])
		# spine of the bay, two claws at the shoulders
		R.block(S, T, s + Vector3(-0.60, 0, 1.55), Vector3(0.050, 0.090, 0.30), R.STEEL, 0.010)
		for k: float in [-1.0, 1.0]:
			var h := s + Vector3(-0.50, k * 0.19, 1.62)
			var tip := h + Basis(Z, k * 0.95 * op) * Vector3(0.265, k * 0.115, 0.0)
			B.rod(pt, T, s + Vector3(-0.58, k * 0.09, 1.62), h, 0.024, R.STEEL)
			B.rod(pt, T, h, tip, 0.022, R.STEEL, 6, 0.016)
			B.rod(pt, T, tip, tip + Basis(Z, k * 0.95 * op) * Vector3(0.075, -k * 0.050, 0.0), 0.017, F_AMBER, 6, 0.012)
		# lamp over the bay
		R.block(S, T, s + Vector3(-0.455, 0, 2.60), Vector3(0.030, 0.17, 0.045), R.STEEL, 0.008)
		var on := light(i, t)
		var col := Color8(58, 18, 16).lerp(Color8(255, 70, 44), on)
		R.M.box(R.M.part(S, 1), T, s + Vector3(-0.418, 0, 2.60), Vector3(0.010, 0.13, 0.022), R.flat(col), Vector3(0.004, 0.004, 0.004))
		var c := plug(i, t)
		B.cable(R.M.part(S, 1), T, c, 0.017, B.CB, 6)
		var u: Vector3 = ((c[2] as Vector3) - (c[1] as Vector3)).normalized()
		B.rod(R.M.part(S, 1), T, (c[2] as Vector3) - u * 0.05, c[2], 0.027, R.STEEL, 7)
		if d > 0.0 and on > 0.1:      # its light on the floor in front of the bay
			for n in 5:
				var e: Array = []
				for m in 16:
					var an := m * TAU / 16.0
					e.append(s + Vector3(0.10 + cos(an) * 0.42 * (1.0 - n * 0.17), sin(an) * 0.36 * (1.0 - n * 0.17), 0.003))
				R.M.dpoly(R.M.part(S, 0), T, e, Color(1.0, 0.25, 0.14, 0.050 * on), Z)

const F_AMBER := [Color8(92, 52, 20), Color8(134, 78, 26), Color8(176, 106, 34), Color8(208, 134, 46), Color8(228, 164, 74), Color8(244, 200, 130)]

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var pt := R.M.part(S, 8)
	for i in 6:
		var s := spot(i)
		var d := t - float(WAKE[i])
		if d > 0.0 and d < 0.60:      # the eye strikes: a short red glare
			var q := one(i, t)
			var e: Vector3 = s + R.eye(q) + (B.bd(R.frames(q).head, Vector3(0.03, 0, 0)) as Vector3)
			var k := (1.0 - d / 0.60) * (0.5 + 0.5 * light(i, t))
			for n in 4:
				R.puff(pt, e, 0.13 - 0.028 * n, Color(1.0, 0.16, 0.08, 0.13 * k))
		var g := t - CLAMP - float(EYE[i])
		if g > 0.0 and g < 0.7:
			var c: Vector3 = plug(i, CLAMP + float(EYE[i]) - 0.001)[2]
			R.sparks(S, T, c, g, 7, 1.5, Vector3(-0.6, 0.4, 0.3), 0.30, i + 1)
			for k: float in [-1.0, 1.0]:
				H.haze(S, s + Vector3(-0.30, k * 0.24, 1.60), g, 0.085, Vector3(-0.06, k * 0.20, -0.05), 0.50, 0.20)
		var j: float = EYE[i]
		H.haze(S, s + Vector3(0.66, -0.15, 0.02), t - GO - 0.45 - j, 0.12, Vector3(0.05, 0, 0), 0.45, 0.12)
		H.haze(S, s + Vector3(OUT - 0.05, 0.175, 0.02), t - GO - 0.95 - j, 0.12, Vector3(0.05, 0, 0), 0.45, 0.12)
		H.haze(S, s + Vector3(OUT + 0.10, -0.175, 0.02), t - GO - 1.44 - j, 0.15, Vector3(0.05, 0, 0), 0.5, 0.14)
