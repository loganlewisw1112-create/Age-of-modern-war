extends RefCounted
## Docked. It stands against the wall unit with a power line in its spine; charge runs down the cable in beads, the lights breathe with it, and the machine quietly tests itself: a finger, a wrist, three exact turns of the head. Loop. Feet of R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const LEN := 5.6
const BEAT := 1.4           # one pulse of charge; four to the loop
const Z := Vector3(0, 0, 1)
const PORT := Vector3(-0.165, 0.0, 0.215)      # chest frame
const BLUE := Color(1.0, 0.24, 0.12)

static func info() -> Dictionary:
	return {"title": "Recharge", "len": LEN, "loop": true, "cw": 40, "ch": 40, "px": 0.52, "py": 0.76}

static func pulse(t: float) -> float:      # reaches the robot at each beat
	var d := fposmod(t, BEAT)
	return exp(-d / 0.34) * minf(1.0, d / 0.05)

static func tick(ks: Array, t: float) -> float:      # servo steps: quick move, dead stop
	var o: float = ks[0][1]
	for i in range(1, ks.size()):
		o = lerpf(o, ks[i][1], R.ss(float(ks[i][0]), float(ks[i][0]) + 0.10, t))
	return o

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var p := R.ready()
	var br := sin(TAU * t / (BEAT * 2.0))
	var k := pulse(t)
	p.rifle = false
	p.pel = (p.pel as Vector3) + Vector3(-0.004, 0, -0.012 + 0.0025 * br)
	p.cpitch = 0.015 + 0.006 * br + 0.006 * k
	p.cyaw = 0.0
	# head: rest with the chin down, then zero, left, right, up, back to rest
	p.hyaw = tick([[0, 0.0], [1.02, 0.42], [1.42, 0.38], [1.92, -0.40], [2.30, -0.36], [2.74, 0.0]], t)
	p.hpitch = tick([[0, -0.40], [0.62, -0.06], [2.74, 0.12], [3.10, -0.06], [3.62, -0.40]], t) + 0.012 * br
	p.hroll = tick([[0, 0.0], [3.10, 0.14], [3.36, -0.14], [3.62, 0.0]], t)
	var f := R.frames(p)
	# forearms rest in the dock, palms inward; right hand works first, then the left
	var tr := R.ss(3.86, 4.0, t) * (1.0 - R.ss(4.94, 5.08, t))
	var cr := tick([[0, 0.42], [3.90, 0.05], [4.14, 0.95], [4.34, 0.05], [4.50, 0.95], [4.66, 0.10], [5.00, 0.42]], t)
	var cl := tick([[0, 0.42], [0.30, 0.10], [0.52, 0.80], [0.72, 0.10], [0.92, 0.42], [2.30, 0.10], [2.52, 0.42]], t)
	var wr := tick([[0, 0.0], [4.50, 0.75], [4.80, -0.55], [5.04, 0.0]], t)
	var wl := tick([[0, 0.0], [2.00, -0.65], [2.30, 0.50], [2.56, 0.0]], t)
	for s: float in [-1.0, 1.0]:
		var n := "l" if s < 0.0 else "r"
		var c: Vector3 = (f["shoulder_" + n] as Vector3) + Vector3(0.270 + (0.02 * tr if s > 0.0 else 0.0), s * 0.045, -0.330 + (0.035 * tr if s > 0.0 else 0.0) + 0.002 * br)
		var x := Vector3(1.0, -0.10 * s, 0.10 + (0.12 * tr if s > 0.0 else 0.0)).normalized()
		var w: float = wr if s > 0.0 else wl
		p[n + "h"] = {"p": c, "x": x, "z": Basis(x, w) * Vector3(0, s, 0.25), "curl": cr if s > 0.0 else cl}
		p["pole" + n] = Vector3(-1.0, 0.45 * s, -0.25)
	p.lit = 0.42 + 0.58 * k
	return p

static func line(t: float) -> Array:      # the cable: unit -> spine
	var f := R.frames(pose(t))
	var b: Vector3 = B.bp(f.chest, PORT)
	var u: Vector3 = B.bd(f.chest, Vector3(-1, 0, 0))
	return [Vector3(-0.50, 0.44, 1.42), Vector3(-0.40, 0.47, 1.13), Vector3(-0.33, 0.34, 1.02), b + u * 0.17 + Vector3(0, 0.10, -0.12), b + u * 0.035]

static func along(c: Array, s: float) -> Vector3:
	var x := clampf(s, 0.0, 0.9999) * (c.size() - 1)
	var i := int(x)
	return (c[i] as Vector3).cubic_interpolate(c[i + 1], c[maxi(0, i - 1)], c[mini(c.size() - 1, i + 2)], x - i)

static func props(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	var pt := R.M.part(S, 0)
	var k := pulse(t)
	# the unit: a slab with a head box, side tanks, a kick plate
	R.block(S, T, Vector3(-0.72, 0, 1.22), Vector3(0.17, 0.50, 1.14), R.STEEL, 0.030)
	R.block(S, T, Vector3(-0.64, 0, 2.42), Vector3(0.27, 0.42, 0.085), R.STEEL, 0.025)
	R.block(S, T, Vector3(-0.62, 0, 0.05), Vector3(0.30, 0.60, 0.05), R.CONCRETE, 0.02)
	for s: float in [-1.0, 1.0]:
		B.rod(pt, T, Vector3(-0.74, s * 0.60, 0.30), Vector3(-0.74, s * 0.60, 1.95), 0.085, R.STEEL, 10)
		for z: float in [0.55, 1.70]:
			B.rod(pt, T, Vector3(-0.74, s * 0.60, z - 0.03), Vector3(-0.74, s * 0.60, z + 0.03), 0.095, R.STEEL, 10)
		# arm rests
		B.rod(pt, T, Vector3(-0.56, s * 0.40, 1.312), Vector3(0.20, s * 0.375, 1.312), 0.020, R.STEEL)
		R.block(S, T, Vector3(0.10, s * 0.350, 1.325), Vector3(0.105, 0.045, 0.012), R.STEEL, 0.004)
		B.rod(pt, T, Vector3(-0.56, s * 0.40, 1.00), Vector3(-0.10, s * 0.385, 1.302), 0.014, R.STEEL)
	# charge bars on the face, filling from the bottom with each beat
	var pn := R.M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var on := clampf(1.0 - absf(fposmod(t / BEAT + 0.30, 1.0) * 13.0 - i - 1.0) / 2.6, 0.0, 1.0)
			R.M.box(pn, T, Vector3(-0.545, s * 0.385, 0.42 + i * 0.075), Vector3(0.008, 0.050, 0.022), R.flat(Color8(66, 22, 18).lerp(Color8(255, 82, 48), on)), Vector3(0.003, 0.003, 0.003))
	R.M.box(pn, T, Vector3(-0.365, 0, 2.42), Vector3(0.008, 0.26, 0.018), R.flat(Color8(96, 28, 20).lerp(Color8(255, 96, 60), k)), Vector3(0.003, 0.003, 0.003))
	# socket, cable, plug
	var c := line(t)
	B.rod(pn, T, Vector3(-0.56, 0.44, 1.46), c[0], 0.040, R.STEEL, 8)
	B.cable(pn, T, c, 0.021, B.CB, 7)
	var f := R.frames(pose(t))
	var b: Vector3 = B.bp(f.chest, PORT)
	B.rod(pn, T, c[4], b + B.bd(f.chest, Vector3(0.02, 0, 0)), 0.034, R.STEEL, 8)
	# the rifle in its clips, on the side of the unit
	B.rifle(S, B.fx(T, Vector3(-0.47, -0.435, 0.98), Vector3(0.02, 0.10, 1.0), Vector3(-1.0, 0.0, 0.02)))
	for z: float in [1.12, 1.72]:
		R.block(S, T, Vector3(-0.525, -0.435, z), Vector3(0.045, 0.055, 0.016), R.STEEL, 0.004)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	var pt := R.M.part(S, 8)
	var k := pulse(t)
	var c := line(t)
	for n in 2:      # a bead of charge runs along the line and arrives on the beat
		var u := fposmod(t / BEAT + 0.5 * n, 1.0)
		if n == 0 or u > 1.0:
			var s := (u - 0.45) / 0.55
			if s > 0.0:
				for j in 5:
					var q := s - 0.035 * j
					if q > 0.0:
						R.puff(pt, along(c, q), 0.030 - 0.004 * j, Color(1.0, 0.62 - 0.09 * j, 0.36 - 0.06 * j, 0.99 if j < 2 else 0.5))
				for j in 3:
					R.puff(pt, along(c, s), 0.10 - 0.025 * j, Color(BLUE.r, BLUE.g, BLUE.b, 0.13))
	var f := R.frames(pose(t))
	var b: Vector3 = B.bp(f.chest, PORT)
	for j in 4:      # the port glows as it lands
		R.puff(pt, b + Vector3(-0.03, 0, 0), 0.17 - 0.035 * j, Color(BLUE.r, BLUE.g, BLUE.b, 0.13 * k))
	var h: Vector3 = B.bp(f.chest, Vector3(0.165, -0.072, 0.210))
	for j in 3:
		R.puff(pt, h, 0.09 - 0.022 * j, Color(1.0, 0.18, 0.10, 0.12 * k))
	R.sparks(S, T, b, fposmod(t - 2.0 * BEAT - 0.02, LEN), 5, 1.2, Vector3(-0.5, 0.5, 0.4), 0.28, 5)
	for i in 4:      # vented heat, once every beat
		var a := fposmod(t - i * BEAT - 0.25, LEN)
		H.haze(S, Vector3(-0.62, 0.30, 2.52), a, 0.10, Vector3(0, 0.02, 0.30), 0.9, 0.09)
