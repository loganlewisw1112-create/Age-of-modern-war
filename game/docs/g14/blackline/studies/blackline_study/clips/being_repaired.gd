extends RefCounted
## Two robots: one sits wrecked, lights stuttering, thin smoke; the other kneels at its left, rifle slung, and welds the open chest plate. Loop.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 3.0
const Z := Vector3(0, 0, 1)
const WELD := [[0.12, 0.74], [0.98, 1.36], [2.10, 2.72]]      # arc on / off
const SPOT := [Vector3(0.150, -0.050, 0.300), Vector3(0.146, 0.040, 0.225), Vector3(0.060, -0.165, 0.345)]   # on the patient's chest frame
const REACH := 0.255                                          # wrist to welding tip

static func info() -> Dictionary:
	return {"title": "Being repaired", "len": LEN, "loop": true, "cw": 66, "ch": 40, "py": 0.66}

static func lp(t: float) -> float:
	return fposmod(t, LEN)

static func bas(yaw: float, pitch: float, roll := 0.0) -> Basis:
	var d := R.fwd(yaw, pitch)
	var u := Z + Vector3(-d.y, d.x, 0) * -roll
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)

## 1 while the arc burns, with fast edges.
static func arc(t: float) -> float:
	t = lp(t)
	var o := 0.0
	for q: Array in WELD:
		o = maxf(o, R.ss(q[0], q[0] + 0.02, t) * (1.0 - R.ss(q[1] - 0.02, q[1], t)))
	return o

static func jolt(t: float) -> float:      # the patient's servos jump when the arc strikes
	var o := 0.0
	for q: Array in WELD:
		var d := lp(t - float(q[0]) - 0.02)
		if d < 0.7:
			o += exp(-d / 0.09) * minf(1.0, d / 0.025) * cos(d * 46.0)
	return o

static func patient(t: float) -> Dictionary:
	t = lp(t)
	var br := sin(TAU * t / LEN * 2.0)
	var j := jolt(t)
	var j2 := jolt(t - 0.03)
	var p := R.full({})
	p.pel = Vector3(0.0, 0.0, 0.135)
	p.pB = bas(0.04, 0.42, 0.02)
	p.cB = bas(0.03 + 0.012 * j, 0.06 + 0.030 * j + 0.010 * br, 0.10)
	# head hangs, lifts a little when the current comes, sinks back
	var up: float = R.curve([[0.0, 0.0], [0.12, 0.0], [0.24, 0.55, "o"], [0.70, 0.42], [0.98, 0.10], [1.08, 0.75, "o"], [1.70, 0.80], [2.02, 0.15], [2.12, 0.15], [2.22, 0.60, "o"], [2.66, 0.45], [3.0, 0.0]], t)
	p.hB = bas(0.14 - 0.40 * up + 0.03 * j2, -0.80 + 0.62 * up + 0.05 * j2, 0.22 - 0.10 * up)
	p.hoff = Vector3(0.020, 0.0, -0.030)
	# left leg stretched out dead, right knee up
	p.flB = bas(-0.45, 1.25)
	p.fl = Vector3(0.900, -0.260, 0.152) - (p.flB as Basis).z * B.ANK
	p.kl = Vector3(0.1, -0.5, 1)
	p.fr = Vector3(0.500, 0.230, 0.0)
	p.fryaw = 0.22
	p.kr = Vector3(0.6, 0.30 + 0.02 * j2, 0.8)
	p.cr = "flat"
	var f := R.frames(p)
	# right forearm rests on the raised knee, the hand hangs off it and twitches; left hand lies dead in the lap
	var kn: Vector3 = f.knee_r
	p.rh = {"p": kn + Vector3(0.055, -0.035, 0.105 + 0.006 * j2), "x": Vector3(0.75, -0.25, -0.62 + 0.18 * j2), "z": Vector3(0.60, 0.10, 0.75), "curl": 0.40 + 0.25 * maxf(0.0, j)}
	p.poler = Vector3(-0.6, 0.9, -0.3)
	p.lh = {"p": Vector3(0.130, -0.095, 0.315 + 0.004 * j2), "x": Vector3(0.80, 0.50, -0.25), "z": Vector3(0.1, 0.25, 1.0), "curl": 0.45 + 0.20 * maxf(0.0, j2)}
	p.polel = Vector3(-0.5, -1.0, -0.5)
	# its rifle lies beside it
	p.rp = Vector3(-0.300, 0.520, 0.036)
	p.rd = Vector3(1, 0.10, 0)
	p.ru = Vector3(0.10, -1, 0)
	var fl := 0.36 + 0.30 * maxf(0.0, sin(t * TAU / LEN * 13.0) * sin(t * TAU / LEN * 5.0 + 0.6))
	if int(t * 25.0) % 11 in [2, 3, 7]:
		fl *= 0.15
	p.lit = lerpf(fl, 0.95, R.ss(1.05, 1.12, t) * (1.0 - R.ss(1.72, 1.80, t)))      # it catches for a moment
	return p

static func seat() -> Transform3D:      # where the repairer kneels: at the patient's left, facing it
	return Transform3D(Basis(Z, deg_to_rad(104.0)), Vector3(0.294, -0.808, 0))

static func tip(t: float) -> Vector3:      # welding point in the world
	t = lp(t)
	var c: Dictionary = R.frames(patient(t)).chest
	var s: Vector3 = R.curve([[0.0, SPOT[0]], [0.74, SPOT[0] + Vector3(0, 0.030, -0.025), "l"], [0.98, SPOT[1]], [1.36, SPOT[1] + Vector3(0, -0.025, 0.020), "l"], [2.08, SPOT[2]], [2.72, SPOT[2] + Vector3(0.030, 0.020, 0.010), "l"], [3.0, SPOT[0]]], t)
	var off: float = R.curve([[0.0, 0.03], [0.11, 0.0, "i"], [0.74, 0.0], [0.86, 0.07], [0.97, 0.0, "i"], [1.36, 0.0], [1.52, 0.17], [1.86, 0.17], [2.09, 0.0, "i"], [2.72, 0.0], [2.86, 0.08], [3.0, 0.03]], t)
	return B.bp(c, s) + Vector3(0.45, -0.45, 0.45) * off + Vector3(sin(t * 61.0), cos(t * 53.0), 0) * 0.0015 * arc(t)

static func tdir(t: float) -> Vector3:      # the tool points into the plate (world)
	var w: float = R.curve([[0.0, 0.0], [1.40, 0.0], [2.05, 1.0], [2.72, 1.0], [3.0, 0.0]], lp(t))
	return Vector3(-0.62, 0.62, -0.36).normalized().slerp(Vector3(-0.30, 0.60, -0.74).normalized(), w)

static func medic(t: float) -> Dictionary:
	t = lp(t)
	var X := seat()
	var I := X.affine_inverse()
	var br := sin(TAU * t / LEN * 2.0 + 1.0)
	var look: float = R.curve([[1.38, 0.0], [1.52, 1.0, "o"], [1.84, 1.0], [2.02, 0.0]], t)      # one sharp look over the shoulder for threats
	var early: float = R.curve([[1.44, 0.0], [1.62, 1.0], [1.80, 1.0], [2.08, 0.0]], t)
	var lean: float = R.curve([[0.0, 0.7], [0.20, 1.0], [0.70, 1.0], [0.90, 0.95], [1.06, 1.0], [1.36, 1.0], [1.60, 0.45], [1.84, 0.45], [2.14, 1.1], [2.70, 1.1], [3.0, 0.7]], t)
	var p := R.full({})
	p.pel = Vector3(0.030 + 0.022 * lean, 0.060, 0.512 - 0.004 * lean + 0.002 * br)
	p.pB = bas(0.16 - 0.06 * early, -0.24 - 0.06 * lean, 0.03)
	p.cB = bas(0.02 - 0.16 * early + 0.05 * lean, -0.34 - 0.24 * lean + 0.008 * br, 0.05)
	p.fl = Vector3(0.300, -0.160, 0)
	p.flyaw = -0.12
	p.frB = bas(0.30, -1.35)
	p.fr = Vector3(-0.392, 0.150, 0.215)
	p.kr = Vector3(1.0, 0.25, -0.75)
	p.cl = "flat"
	p.erase("cr")
	# eyes on the weld, except during the look
	var c := R.frames(p)
	var neck: Vector3 = B.bp(c.chest, Vector3(0.018, 0, 0.482))
	var aim := (I * tip(t) - neck).normalized()
	var hy := atan2(aim.y, aim.x)
	var hp := asin(aim.z)
	p.hB = bas(lerpf(hy, -1.05, look), lerpf(hp * 0.92, -0.06, look), 0.16 * (1.0 - look) + 0.02 * br)
	p.hoff = Vector3(0.045, 0.0, -0.030) * (1.0 - 0.5 * look)
	c = R.frames(p)
	# rifle slung flat across the back, muzzle down
	var q: Dictionary = c.chest
	p.rp = B.bp(q, Vector3(-0.176, 0.215, 0.440))
	p.rd = B.bd(q, Vector3(0.05, -0.52, -0.85))
	p.ru = B.bd(q, Vector3(0.0, 0.85, -0.52))
	# right hand: the tool; left hand: braced on the patient's shoulder
	var d := I.basis * tdir(t)
	var tp := I * tip(t)
	p.rh = {"p": tp - d * REACH - Vector3(0, 0, 0.01), "x": d, "z": Vector3(0.25, 0.75, 0.6), "curl": 0.90}
	p.poler = Vector3(-0.35, 0.85, -0.55)
	var pf: Dictionary = R.frames(patient(t)).chest
	var sh := I * (B.bp(pf, Vector3(0.030, -0.262, 0.415)) as Vector3)
	p.lh = {"p": sh + Vector3(-0.075, 0.0, 0.050), "x": Vector3(0.80, 0.30, -0.45), "z": Vector3(0.40, 0.0, 0.90), "curl": 0.35}
	p.polel = Vector3(-0.3, -1.0, -0.6)
	p.lit = 1.0
	p.root = X
	return p

static func squad(t: float) -> Array:
	return [patient(t), medic(t)]

static func props(S: Array, T: Dictionary, t: float) -> void:      # the welding tool: a grip in the fist and a steel nozzle
	var a := tip(t)
	var d := tdir(t)
	var pt := R.M.part(S, 6)
	R.M.cyl(pt, T, a - d * 0.030, d, 0.006, 0.030, 6, B.ST, {"edge": false})
	R.M.cyl(pt, T, a - d * 0.115, d, 0.014, 0.056, 7, B.GN)

static func h(i: int, s: float) -> float:
	return fposmod(sin(i * 12.9898 + s) * 43758.5453, 1.0)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = lp(t)
	var a := tip(t)
	if arc(t) > 0.2:      # white-hot point, hard flicker, small glow on the plates
		var k := 0.65 + 0.35 * h(int(t * 50.0), 3.0)
		var pt := R.M.part(S, 8)
		R.puff(pt, a, 0.130 * k, Color(0.62, 0.80, 1.0, 0.16))
		R.puff(pt, a, 0.060 * k, Color(0.78, 0.90, 1.0, 0.40))
		R.puff(pt, a, 0.022 * k, Color(1.0, 1.0, 1.0, 0.95))
	for q: Array in WELD:      # a steady drizzle of sparks while it burns
		var n := int((float(q[1]) - float(q[0])) / 0.07)
		for i in n:
			var d := lp(t - float(q[0]) - i * 0.07)
			if d < 0.40:
				R.sparks(S, T, tip(float(q[0]) + i * 0.07), d, 5, 1.7, Vector3(0.6, -0.35, 0.45), 0.40, i + 3)
	var f: Dictionary = R.frames(patient(t)).chest
	for q: Array in [[0.88, 21], [1.92, 22]]:      # the wound spits by itself
		R.sparks(S, T, B.bp(f, Vector3(0.09, 0.16, 0.36)), lp(t - float(q[0])), 6, 1.3, Vector3(0.4, 0.6, 0.7), 0.30, q[1])
	for j in 12:      # thin smoke, loops exactly
		var age := lp(t - j * LEN / 12.0)
		if age < 1.7:
			var g := age / 1.7
			R.puff(R.M.part(S, 8), B.bp(f, Vector3(0.08, 0.10, 0.36)) + Vector3(-0.08 * age + 0.03 * sin(age * 4.0 + j), 0.05 * age, 0.42 * age), 0.022 + 0.062 * age, Color(0.30, 0.30, 0.32, 0.24 * minf(1.0, age * 6.0) * (1.0 - g)))
