extends RefCounted
## No head. The neck spits; the body still holds the stance and still fires, in aimed fire along a sight nobody looks through: small, deliberate corrections, each one checked, held, and only then fired. Loop. Starts and ends in the feet of R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const LEN := 5.2
const Z := Vector3(0, 0, 1)
const SHOTS := [0.64, 0.72, 0.80, 1.66, 2.38, 2.46, 2.54, 2.62, 3.62, 3.70, 4.44]
const SPIT := [0.12, 0.40, 0.92, 1.58, 1.70, 2.10, 2.80, 3.16, 3.50, 4.00, 4.36, 4.82]
const FL := Vector3(0.27, -0.12, 0)
const FR := Vector3(-0.31, 0.15, 0)

static func info() -> Dictionary:
	return {"title": "Headless, still firing", "len": LEN, "loop": true, "cw": 56, "ch": 34, "px": 0.44, "py": 0.76}

static func near(t: float, a: float, tau := 0.05) -> float:
	var d := fposmod(t - a, LEN)
	return exp(-d / tau) * minf(1.0, d / 0.025) if d < 0.4 else 0.0

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := fposmod(t - q, LEN)
		if d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Muzzle yaw and pitch: a step, a hold, a finer correction, a hold; it never fires while it moves.
static func hunt(t: float) -> Vector2:
	t = fposmod(t, LEN)
	var y: float = H.trk([[0.0, 0.0], [0.20, 0.0], [0.36, -0.13], [0.46, -0.13], [0.56, -0.165], [0.96, -0.165], [1.12, -0.25], [1.26, -0.25], [1.46, -0.10], [1.56, -0.075], [1.84, -0.075], [2.06, 0.17], [2.16, 0.17], [2.28, 0.205], [2.76, 0.205], [2.92, 0.31], [3.12, 0.31], [3.24, 0.345], [3.34, 0.345], [3.52, 0.12], [3.58, 0.10], [3.88, 0.10], [4.08, -0.045], [4.22, -0.045], [4.34, -0.02], [4.66, -0.02], [LEN - 0.20, 0.0], [LEN, 0.0]], t)
	var q: float = H.trk([[0.0, 0.0], [0.20, 0.0], [0.38, 0.030], [0.56, 0.018], [0.96, 0.018], [1.14, -0.035], [1.26, -0.035], [1.52, 0.010], [1.84, 0.010], [2.08, -0.030], [2.28, -0.018], [2.76, -0.018], [2.94, 0.045], [3.34, 0.045], [3.56, -0.012], [3.88, -0.012], [4.10, 0.028], [4.34, 0.012], [4.66, 0.012], [LEN - 0.20, 0.0], [LEN, 0.0]], t)
	return Vector2(y, q)

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var h := hunt(t)
	var hl := hunt(t - 0.05)
	var hh := hunt(t - 0.11)
	var k := kick(t, 0.045)
	var slow := kick(t, 0.13)
	var arc := 0.0
	for q: float in SPIT:
		arc += near(t, q)
	var br := sin(TAU * t / LEN * 3.0)
	var c := R.full(R.combat())
	var p := c.duplicate()
	var step: float = H.trk([[1.30, 0.0], [1.55, 1.0], [3.36, 1.0], [3.62, 0.0]], t)
	p.pel = (c.pel as Vector3) + Vector3(-0.005 * slow + 0.020 * step, 0.030 * hh.x + 0.010 * step, 0.012 - 0.004 * br * 0.5 - 0.012 * absf(hl.x))
	p.pyaw = float(c.pyaw) + 0.42 * hh.x
	p.cyaw = float(c.cyaw) + hl.x + 0.012 * k
	p.cpitch = float(c.cpitch) + 0.10 + 0.6 * hl.y + 0.020 * slow
	p.croll = 0.10 * (h.x - hh.x) + 0.015 * arc
	H.put_foot(p, "l", H.foot([[0, 1.28, FL, -0.04, 0.05], [1.52, 3.34, FL + Vector3(0.02, 0.045, 0), 0.10, 0.04], [3.58, 9, FL, -0.04, 0]], [[0, 0.0]], [[0, 0.0]], t))
	H.put_foot(p, "r", H.foot([[0, 9, FR, 0.55, 0]], [[0.0, 0.0], [1.95, 0.0], [2.25, -0.16], [3.30, -0.16], [3.52, 0.0]], [[0, 0.0], [1.95, 0.0], [2.25, 0.20], [3.30, 0.20], [3.52, 0.0]], t))
	H.legs(p)
	# there is no eye any more: the rifle stays shouldered on the line where the eye would be
	p.hyaw = h.x + 0.02
	p.hoff = Vector3(0.045, 0.060, -0.062).rotated(Z, h.x)
	R.sight(p, R.fwd(h.x + 0.02 * k + 0.006 * slow, h.y + 0.012 * k + 0.016 * slow), 0.017 * k)
	for s in ["polel", "poler"]:
		p[s] = (c[s] as Vector3).rotated(Z, h.x)
	H.reach(p)
	p.hide = ["head"]
	p.lit = 0.95 - 0.70 * minf(1.0, arc) * (1.0 if int(t * 40.0) % 2 == 0 else 0.35)
	return p

static func neck(t: float) -> Vector3:
	return B.bp(R.frames(pose(t)).chest, Vector3(0.0, 0.01, 0.51))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	R.shots(S, T, t, LEN, SHOTS, [0, 2, 3, 4, 7, 8, 10], func(t0): return R.rifle_muzzle(pose(t0)))
	var F: Dictionary = R.frames(pose(t), T).chest
	var pt := R.M.part(S, 5)
	# the broken neck: strut bent to one side, a collar ring torn open, two rams, loose cable
	B.rod(pt, F, Vector3(-0.008, 0, 0.38), Vector3(-0.004, 0.008, 0.475), 0.028, B.FR, 8)
	R.M.cyl(pt, F, Vector3(-0.006, 0.002, 0.415), Vector3(0.10, 0.10, 1), 0.040, 0.007, 10, B.PL)
	R.M.cyl(pt, F, Vector3(-0.004, 0.006, 0.452), Vector3(-0.15, 0.25, 1), 0.041, 0.007, 10, B.PH)
	B.rod(pt, F, Vector3(-0.004, 0.008, 0.470), Vector3(0.012, 0.036, 0.545), 0.015, B.ST, 6, 0.004)
	B.rod(pt, F, Vector3(0.030, -0.045, 0.385), Vector3(0.050, -0.058, 0.455), 0.008, B.ST)
	B.rod(pt, F, Vector3(0.030, 0.045, 0.385), Vector3(0.044, 0.072, 0.430), 0.008, B.ST)
	var a: Dictionary = R.frames(pose(t - 0.07)).chest
	for i in 6:
		var an := i * TAU / 6.0 + 0.5
		var o := Vector3(cos(an) * 0.032, sin(an) * 0.036, 0.40)
		var tip := o + Vector3(cos(an) * (0.085 + 0.015 * (i % 3)), sin(an) * (0.085 + 0.010 * (i % 2)), 0.085 - 0.055 * (i % 3))
		var mid := o + Vector3(cos(an) * 0.022, sin(an) * 0.022, 0.090 + 0.015 * (i % 2))
		var lag: Vector3 = ((B.bp(F, tip) as Vector3) - (B.bp(a, tip) as Vector3)) * 0.9
		B.cable(pt, T, [B.bp(F, o), B.bp(F, mid), (B.bp(F, tip) as Vector3) - lag.limit_length(0.06)], 0.0065 if i % 2 == 0 else 0.0048, [B.CB, R.flat(Color8(150, 40, 30)), B.ST][i % 3])
	for i in SPIT.size():
		var d := fposmod(t - float(SPIT[i]), LEN)
		if d < 0.45:
			R.sparks(S, T, neck(SPIT[i]), d, 9 + 5 * (i % 3), 2.2, Vector3(-0.15, 0.25 * ((i % 3) - 1), 1.0), 0.45, i + 2)
		if d < 0.10:
			var h := R.M.part(S, 8)
			var c: Vector3 = B.bp(F, Vector3(0.0, 0.020, 0.510))
			R.puff(h, c, 0.085, Color(0.66, 0.82, 1.0, 0.30 * (1.0 - d / 0.10)))
			R.puff(h, c, 0.030, Color(0.95, 0.98, 1.0, 0.92))
	for j in 18:
		var t0 := j * LEN / 18.0
		var age := fposmod(t - t0, LEN)
		if age < 1.4:
			var w := fposmod(sin(j * 91.7) * 43758.5, 1.0)
			R.puff(R.M.part(S, 8), neck(t0) + Vector3(-0.10 * age + 0.03 * sin(age * 4.0 + j), 0.08 * (w - 0.5) * age, 0.03 + 0.52 * age), 0.026 + 0.080 * age, Color(0.26, 0.26, 0.28, 0.24 * minf(1.0, age * 7.0) * (1.0 - age / 1.4)))
