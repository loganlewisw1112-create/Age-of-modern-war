extends RefCounted
## HR-25 breaker rifle of the Blackline heavy (Deadline). True size, metres: x along the bore (0 = butt, 2.20 = mouth), y right, z up.
## Ideas taken from real big-bore rifles (no single one copied): the barrel and its action slide in an open tray on two dampers
## (NTW-20, Steyr 25 mm), rear support foot (XM109), scope on a tall forward mount.
## H.rifle(S, F, {recoil 0..0.15 m, mag, rounds 0..5, bipod 0..1, foot 0..1, only "" | "body" | "barrel"})
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")

static var DS := B.ramp([[20, 21, 24], [36, 38, 43], [56, 59, 65], [80, 84, 92], [112, 117, 126], [192, 198, 208]])   # dark gun steel
const LEN := 2.20
const EYE := Vector3(0.330, 0.0, 0.150)          # where the eye sits behind the optic
const REST := Vector3(1.17, 0.0, -0.066)         # underside of the front collar: what lies on the guard plate
const GR := Vector3(0.325, 0.046, -0.128)        # right wrist at the pistol grip
const GL := Vector3(0.752, -0.046, -0.142)       # left wrist at the fore handle

static func oct(r: float, z := 0.0, w := 1.0) -> PackedVector2Array:      # octagon section (y, z)
	var o := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		o.append(Vector2(cos(a) * r * w, sin(a) * r + z))
	return o

static func side(pt, F, e: float, y: float, ps: Array, col: Color) -> void:      # flat mark on a side wall
	M.dpoly(pt, F, ps.map(func(q: Vector2): return Vector3(q.x, e * (y + 0.0015), q.y)), col, Vector3(0, e, 0))

static func rifle(S, F, o := {}) -> void:
	var only := String(o.get("only", ""))
	var rec := float(o.get("recoil", 0.0))
	if only != "barrel":
		_body(S, F, o, rec, only == "body")
	if only != "body":
		_barrel(S, M.sub(F, Vector3(-rec, 0, 0)))

static func magazine(S, F, rounds := 5) -> void:       # frame: x forward, z up, origin at the centre of its top; five 25 mm rounds
	var pt := M.part(S, 6)
	var y := 0.029
	M.prism(pt, F, [Vector3(-0.120, -y, 0.01), Vector3(0.120, -y, 0.01), Vector3(0.140, -y, -0.205), Vector3(-0.092, -y, -0.205)], Vector3(0, y * 2, 0), B.PL)
	B.bx(pt, F, -0.100, 0.150, -y * 1.16, y * 1.16, -0.232, -0.200, B.GN, 0.006)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var t := B.plate(pt, F, [Vector3(-0.106, e * y, -0.012), Vector3(0.012, e * y, -0.012), Vector3(0.030, e * y, -0.120), Vector3(0.012, e * y, -0.190), Vector3(-0.076, e * y, -0.190)], n, 0.006, 0.008, B.PH)
		B.wearp(pt, F, t, n, 0.35)
		for i in 5:     # one light for each round left
			var x := 0.070 + i * 0.0040
			B.bar(pt, F, Vector3(x, e * y, -0.030 - i * 0.036), Vector3(0.026, 0, 0), Vector3(0, 0, 0.0075), n) if i < rounds else side(pt, F, e, y, [Vector2(x - 0.026, -0.038 - i * 0.036), Vector2(x + 0.026, -0.038 - i * 0.036), Vector2(x + 0.026, -0.022 - i * 0.036), Vector2(x - 0.026, -0.022 - i * 0.036)], Color8(48, 14, 13))
		B.wear(pt, F, Vector3(0.119, e * y, -0.01), Vector3(0.139, e * y, -0.195), n, 0.5)
		B.bolt(pt, F, Vector3(-0.080, e * y * 1.16, -0.216), n, 0.006)
		B.bolt(pt, F, Vector3(0.130, e * y * 1.16, -0.216), n, 0.006)

static func _body(S, F, o: Dictionary, rec: float, bare: bool) -> void:
	var pt := M.part(S, 6)
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	# ---- butt: thick pad on two short dampers
	B.bx(pt, F, 0.0, 0.030, -0.036, 0.036, -0.185, 0.062, B.CB, 0.010)
	for i in 7:
		for e: float in [-1.0, 1.0]:
			B.seam(pt, F, [Vector3(0.003, e * 0.036, -0.165 + i * 0.034), Vector3(0.028, e * 0.036, -0.165 + i * 0.034)], Vector3(0, e, 0), Color8(44, 45, 50))
	B.bx(pt, F, 0.030, 0.050, -0.040, 0.040, -0.190, 0.066, B.PH, 0.010)
	for z: float in [0.022, -0.120]:
		B.rod(pt, F, Vector3(0.050, 0, z), Vector3(0.115, 0, z), 0.0125, B.ST, 10)
		M.cyl(pt, F, Vector3(0.126, 0, z), X, 0.021, 0.014, 10, B.PH)
	# ---- rear frame: top beam, slanted lower beam, open between
	M.loft(pt, F, [[0.112, B2(0.034, -0.022, 0.056, 0.010)], [0.40, B2(0.041, -0.022, 0.062, 0.012)]], B.GN)
	M.prism(pt, F, [Vector3(0.112, -0.026, -0.150), Vector3(0.150, -0.026, -0.158), Vector3(0.420, -0.026, -0.078), Vector3(0.420, -0.026, -0.022), Vector3(0.345, -0.026, -0.040), Vector3(0.150, -0.026, -0.098), Vector3(0.112, -0.026, -0.090)], Vector3(0, 0.052, 0), B.GN)
	B.bx(pt, F, 0.112, 0.146, -0.028, 0.028, -0.150, -0.02, B.FR, 0.004)
	# cheek rest on two posts
	for x: float in [0.170, 0.270]:
		B.rod(pt, F, Vector3(x, 0, 0.055), Vector3(x, 0, 0.086), 0.008, B.ST, 8)
	B.bx(pt, F, 0.135, 0.305, -0.026, 0.026, 0.084, 0.100, B.CB, 0.008)
	# rear support foot, folded forward under the lower beam or down
	var ft := float(o.get("foot", 0.0))
	var a := lerpf(0.20, -PI / 2, ft)
	var P := Vector3(0.165, 0, -0.160)
	var d := Vector3(cos(a), 0, sin(a))
	B.joint(pt, F, P, 0.020, 0.024)
	B.rod(pt, F, P, P + d * 0.115, 0.013, B.GN, 8)
	B.rod(pt, F, P + d * 0.10, P + d * 0.150, 0.009, B.ST, 8)
	M.cyl(pt, F, P + d * 0.156, d, 0.024, 0.008, 10, B.PH)
	# ---- receiver tray
	var q := M.part(S, 6)
	M.loft(q, F, [[0.385, B2(0.041, -0.080, 0.062, 0.014)], [0.430, B2(0.050, -0.086, 0.066, 0.016)], [0.790, B2(0.050, -0.086, 0.066, 0.016)], [0.830, B2(0.044, -0.074, 0.050, 0.014)]], B.GN)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		# long window: the action inside slides with the barrel
		var w0 := 0.470
		var w1 := 0.775
		side(q, F, e, 0.050, [Vector2(w0, 0.002), Vector2(w1, 0.002), Vector2(w1 - 0.016, 0.044), Vector2(w0 + 0.016, 0.044)], Color8(8, 8, 10))
		var c := 0.640 - rec
		side(q, F, e, 0.0512, [Vector2(maxf(w0 + 0.004, c - 0.145), 0.009), Vector2(c + 0.105, 0.009), Vector2(c + 0.105, 0.037), Vector2(maxf(w0 + 0.012, c - 0.145), 0.037)], Color8(74, 78, 86))
		side(q, F, e, 0.0520, [Vector2(maxf(w0 + 0.004, c - 0.145), 0.028), Vector2(c + 0.105, 0.028), Vector2(c + 0.105, 0.034), Vector2(maxf(w0 + 0.012, c - 0.145), 0.034)], Color8(142, 148, 157))
		for i in 4:
			side(q, F, e, 0.0524, [Vector2(c + 0.030 + i * 0.016, 0.010), Vector2(c + 0.036 + i * 0.016, 0.010), Vector2(c + 0.036 + i * 0.016, 0.036), Vector2(c + 0.030 + i * 0.016, 0.036)], Color8(28, 30, 34))
		B.seam(q, F, [Vector3(w0, e * 0.052, 0.002), Vector3(w1, e * 0.052, 0.002), Vector3(w1 - 0.016, e * 0.052, 0.044), Vector3(w0 + 0.016, e * 0.052, 0.044), Vector3(w0, e * 0.052, 0.002)], n, Color8(112, 117, 126))
		# armour plates low on the tray
		var t := B.plate(q, F, [Vector3(0.440, e * 0.050, -0.072), Vector3(0.528, e * 0.050, -0.072), Vector3(0.512, e * 0.050, -0.010), Vector3(0.440, e * 0.050, -0.010)], n, 0.008, 0.007, B.PH)
		B.wearp(q, F, t, n, 0.4)
		t = B.plate(q, F, [Vector3(0.542, e * 0.050, -0.072), Vector3(0.776, e * 0.050, -0.072), Vector3(0.764, e * 0.050, -0.010), Vector3(0.526, e * 0.050, -0.010)], n, 0.008, 0.007, B.PH)
		B.wearp(q, F, t, n, 0.4)
		for x: float in [0.556, 0.754]:
			B.bolt(q, F, Vector3(x, e * 0.058, -0.060), n, 0.0065)
		B.bar(q, F, Vector3(0.476, e * 0.058, -0.030), Vector3(0.016, 0, 0), Vector3(0, 0, 0.004), n)
		B.disc(q, F, Vector3(0.476, e * 0.0595, -0.052), n, 0.009, B.SEAM, 10)
		B.wear(q, F, Vector3(0.43, e * 0.050, 0.052), Vector3(0.79, e * 0.050, 0.052), n, 0.45)
	# charging handle, right side, rides on the action
	B.rod(q, F, Vector3(0.530 - rec, 0.050, 0.023), Vector3(0.530 - rec, 0.084, 0.026), 0.007, B.ST, 8)
	M.cyl(q, F, Vector3(0.530 - rec, 0.090, 0.027), Vector3(0, 1, 0), 0.0125, 0.010, 10, B.PH)
	# ---- grip and trigger
	var g := M.part(S, 6)
	M.prism(g, F, [Vector3(0.392, -0.021, -0.075), Vector3(0.462, -0.021, -0.082), Vector3(0.420, -0.021, -0.245), Vector3(0.350, -0.021, -0.232)], Vector3(0, 0.042, 0), B.FR)
	for i in 5:
		for e: float in [-1.0, 1.0]:
			B.seam(g, F, [Vector3(0.378 - i * 0.006, e * 0.021, -0.115 - i * 0.022), Vector3(0.436 - i * 0.006, e * 0.021, -0.123 - i * 0.022)], Vector3(0, e, 0), Color8(50, 52, 57))
	for v in [[Vector3(0.455, 0, -0.140), Vector3(0.530, 0, -0.138)], [Vector3(0.530, 0, -0.138), Vector3(0.538, 0, -0.085)], [Vector3(0.478, 0, -0.085), Vector3(0.470, 0, -0.122)]]:
		B.rod(g, F, v[0], v[1], 0.0065, B.GN, 6)
	# ---- magazine
	B.bx(g, F, 0.528, 0.786, -0.038, 0.038, -0.112, -0.080, B.GN, 0.008)
	if o.get("mag", true):
		magazine(S, M.sub(F, Vector3(0.655, 0, -0.105)), int(o.get("rounds", 5)))
	# ---- open cradle: two side rails with slanted struts, front collar
	var k := M.part(S, 6)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var y0 := minf(e * 0.036, e * 0.050)
		var y1 := maxf(e * 0.036, e * 0.050)
		B.bx(k, F, 0.810, 1.135, y0, y1, 0.030, 0.050, B.GN, 0.003)
		B.bx(k, F, 0.810, 1.135, y0, y1, -0.074, -0.046, B.GN, 0.003)
		for i in 4:
			var x := 0.828 + i * 0.078
			M.prism(k, F, [Vector3(x, y0, -0.050), Vector3(x + 0.022, y0, -0.050), Vector3(x + 0.062, y0, 0.034), Vector3(x + 0.040, y0, 0.034)], Vector3(0, y1 - y0, 0), B.GN)
		B.wear(k, F, Vector3(0.82, e * 0.050, 0.047), Vector3(1.13, e * 0.050, 0.047), n, 0.5)
		B.wear(k, F, Vector3(0.82, e * 0.050, -0.049), Vector3(1.13, e * 0.050, -0.049), n, 0.4)
		# recoil damper: dark cylinder on the cradle, bright rod running to the barrel collar
		M.cyl(k, F, Vector3(0.985, e * 0.050, 0.070), X, 0.0190, 0.165, 12, B.PL)
		for x: float in [0.830, 1.010, 1.142]:
			M.cyl(k, F, Vector3(x, e * 0.050, 0.070), X, 0.0225, 0.008, 12, B.PH)
		if not bare:
			B.rod(k, F, Vector3(1.150, e * 0.050, 0.070), Vector3(1.322 - rec, e * 0.050, 0.070), 0.0115, B.ST, 10)
		else:
			B.rod(k, F, Vector3(1.150, e * 0.050, 0.070), Vector3(1.300, e * 0.050, 0.070), 0.0115, B.ST, 10)
	M.loft(k, F, [[1.120, oct(0.068)], [1.132, oct(0.074)], [1.196, oct(0.074)], [1.208, oct(0.066)]], B.PH)
	for e: float in [-1.0, 1.0]:
		B.bolt(k, F, Vector3(1.164, e * 0.0685, 0.0), Vector3(0, e, 0), 0.009)
		B.seam(k, F, [Vector3(1.146, e * 0.0685, -0.026), Vector3(1.146, e * 0.0685, 0.026)], Vector3(0, e, 0))
		B.seam(k, F, [Vector3(1.182, e * 0.0685, -0.026), Vector3(1.182, e * 0.0685, 0.026)], Vector3(0, e, 0))
	# fore handle
	B.bx(k, F, 0.800, 0.880, -0.026, 0.026, -0.094, -0.070, B.GN, 0.006)
	M.prism(k, F, [Vector3(0.812, -0.019, -0.090), Vector3(0.866, -0.019, -0.090), Vector3(0.852, -0.019, -0.232), Vector3(0.802, -0.019, -0.232)], Vector3(0, 0.038, 0), B.FR)
	for i in 5:
		for e: float in [-1.0, 1.0]:
			B.seam(k, F, [Vector3(0.812 - i * 0.002, e * 0.019, -0.115 - i * 0.022), Vector3(0.860 - i * 0.002, e * 0.019, -0.115 - i * 0.022)], Vector3(0, e, 0), Color8(50, 52, 57))
	# ---- bipod: folded forward under the barrel, or down and out on small spades
	var bp := float(o.get("bipod", 0.0))
	var hb := Vector3(1.075, 0, -0.088)
	B.bx(k, F, 1.040, 1.112, -0.034, 0.034, -0.100, -0.070, B.PH, 0.006)
	for e: float in [-1.0, 1.0]:
		var dn := Vector3(0.10, e * 0.42, -0.90).normalized()
		var fo := Vector3(1.0, e * 0.010, -0.012).normalized()
		var dd := fo.slerp(dn, bp)
		var h := hb + Vector3(0, e * 0.030, 0)
		B.joint(k, F, h, 0.018, 0.010)
		B.rod(k, F, h, h + dd * 0.23, 0.0125, B.GN, 8)
		B.rod(k, F, h + dd * 0.22, h + dd * 0.385, 0.0085, B.ST, 8)
		M.cyl(k, F, h + dd * 0.225, dd, 0.0155, 0.010, 8, B.PH)
		var tp := h + dd * 0.385
		var u := Vector3(0, 1, 0)
		var v := dd.cross(u).normalized()
		B.plate(k, F, [tp - u * 0.022, tp + u * 0.022, tp + u * 0.012 + dd * 0.050, tp - u * 0.012 + dd * 0.050], v, 0.007, 0.004, B.PH)
	# ---- rail and optic
	for i in 24:
		B.bx(k, F, 0.420 + i * 0.030, 0.438 + i * 0.030, -0.017, 0.017, 0.062, 0.078, B.FR)
	_optic(S, F)

static func B2(hy: float, z0: float, z1: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-hy, z0 + c), Vector2(-hy + c, z0), Vector2(hy - c, z0), Vector2(hy, z0 + c), Vector2(hy, z1 - c), Vector2(hy - c, z1), Vector2(-hy + c, z1), Vector2(-hy, z1 - c)])

static func _optic(S, F) -> void:
	var pt := M.part(S, 7)
	var X := Vector3(1, 0, 0)
	var z := EYE.z
	for x: float in [0.560, 0.735]:      # two clamped legs
		B.bx(pt, F, x - 0.020, x + 0.020, -0.024, 0.024, 0.076, 0.112, B.PH, 0.005)
		for e: float in [-1.0, 1.0]:
			B.bolt(pt, F, Vector3(x, e * 0.024, 0.092), Vector3(0, e, 0), 0.007)
	M.cyl(pt, F, Vector3(0.430, 0, z), X, 0.034, 0.022, 14, B.CB)          # eyepiece
	M.cyl(pt, F, Vector3(0.475, 0, z), X, 0.028, 0.030, 14, B.GN)
	M.loft(pt, F, [[0.500, B2(0.030, z - 0.034, z + 0.034, 0.012)], [0.520, B2(0.040, z - 0.044, z + 0.046, 0.014)], [0.770, B2(0.040, z - 0.044, z + 0.046, 0.014)], [0.800, B2(0.032, z - 0.036, z + 0.038, 0.012)]], B.GN)
	M.cyl(pt, F, Vector3(0.850, 0, z), X, 0.034, 0.055, 16, B.PL, {}, 0.0, 0.050)     # bell
	M.cyl(pt, F, Vector3(0.922, 0, z), X, 0.052, 0.022, 16, B.PH)
	B.disc(pt, F, Vector3(0.9455, 0, z), X, 0.044, Color8(18, 6, 7), 16)
	B.disc(pt, F, Vector3(0.9465, 0, z), X, 0.038, Color8(122, 20, 17), 16)
	B.disc(pt, F, Vector3(0.9475, -0.010, z + 0.010), X, 0.016, Color8(220, 74, 58), 12)
	B.disc(pt, F, Vector3(0.4070, 0, z), -X, 0.026, Color8(120, 22, 18), 14)
	var t := B.plate(pt, F, [Vector3(0.535, -0.026, z + 0.046), Vector3(0.755, -0.026, z + 0.046), Vector3(0.755, 0.026, z + 0.046), Vector3(0.535, 0.026, z + 0.046)], Vector3(0, 0, 1), 0.008, 0.008, B.PH)
	B.wearp(pt, F, t, Vector3(0, 0, 1), 0.45)
	for x: float in [0.600, 0.665]:      # adjustment drums
		M.cyl(pt, F, Vector3(x, 0, z + 0.064), Vector3(0, 0, 1), 0.017, 0.012, 12, B.FR)
		B.disc(pt, F, Vector3(x, 0, z + 0.0765), Vector3(0, 0, 1), 0.012, Color8(70, 73, 80), 12)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		B.seam(pt, F, [Vector3(0.53, e * 0.040, z - 0.012), Vector3(0.77, e * 0.040, z - 0.012)], n)
		B.bar(pt, F, Vector3(0.745, e * 0.040, z + 0.014), Vector3(0.014, 0, 0), Vector3(0, 0, 0.004), n)
	# range finder clipped to the right side, two lenses
	B.bx(pt, F, 0.640, 0.780, 0.040, 0.074, z - 0.030, z + 0.014, B.PL, 0.006)
	B.disc(pt, F, Vector3(0.7815, 0.057, z + 0.001), X, 0.009, Color8(120, 22, 18), 10)
	B.disc(pt, F, Vector3(0.7815, 0.057, z - 0.019), X, 0.007, B.SEAM, 10)

static func _barrel(S, G) -> void:       # everything that slides: G is already moved back by the recoil
	var pt := M.part(S, 6)
	var X := Vector3(1, 0, 0)
	B.rod(pt, G, Vector3(0.800, 0, 0), Vector3(1.300, 0, 0), 0.0380, DS, 16)
	for i in 7:      # heat rings, seen through the open cradle
		M.cyl(pt, G, Vector3(0.850 + i * 0.038, 0, 0), X, 0.0415, 0.006, 16, B.PL)
	# collar: takes the two damper rods
	M.loft(pt, G, [[1.300, oct(0.044)], [1.312, oct(0.052)], [1.352, oct(0.052)], [1.364, oct(0.042)]], B.PH)
	for e: float in [-1.0, 1.0]:
		B.bx(pt, G, 1.314, 1.350, minf(e * 0.026, e * 0.066), maxf(e * 0.026, e * 0.066), 0.048, 0.090, B.PH, 0.007)
		M.cyl(pt, G, Vector3(1.356, e * 0.050, 0.070), X, 0.011, 0.006, 8, B.ST)
	# fluted steel barrel
	B.rod(pt, G, Vector3(1.360, 0, 0), Vector3(1.745, 0, 0), 0.0350, DS, 16, 0.0310)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var n := Vector3(0, cos(a), sin(a))
		var v := Vector3(0, -sin(a), cos(a)) * 0.0066
		M.dpoly(pt, G, [Vector3(1.400, 0, 0) + n * 0.0352 - v, Vector3(1.690, 0, 0) + n * 0.0332 - v, Vector3(1.702, 0, 0) + n * 0.0332, Vector3(1.690, 0, 0) + n * 0.0332 + v, Vector3(1.400, 0, 0) + n * 0.0352 + v, Vector3(1.388, 0, 0) + n * 0.0352], Color8(17, 18, 21), n)
	# slim suppressor: sleeve, then an open brake at the mouth
	M.cyl(pt, G, Vector3(1.752, 0, 0), X, 0.0425, 0.013, 16, B.PH)
	M.cyl(pt, G, Vector3(1.905, 0, 0), X, 0.0450, 0.140, 18, B.GN)
	for x: float in [1.800, 1.905, 2.010]:
		M.cyl(pt, G, Vector3(x, 0, 0), X, 0.0472, 0.006, 18, B.PL)
	for i in 3:
		for e: float in [-1.0, 1.0]:
			B.bar(pt, G, Vector3(1.832 + i * 0.018, e * 0.0453, 0), Vector3(0.0055, 0, 0), Vector3(0, 0, 0.008), Vector3(0, e, 0))
	M.loft(pt, G, [[2.040, oct(0.043)], [2.056, oct(0.053)], [2.184, oct(0.053)], [2.200, oct(0.042)]], B.GN)
	for i in 3:
		for e: float in [-1.0, 1.0]:      # swept brake ports
			var x := 2.066 + i * 0.040
			side(pt, G, e, 0.0490, [Vector2(x + 0.012, -0.0200), Vector2(x + 0.030, -0.0200), Vector2(x + 0.018, 0.0200), Vector2(x, 0.0200)], Color8(7, 7, 9))
			B.seam(pt, G, [Vector3(x + 0.030, e * 0.0491, -0.0200), Vector3(x + 0.018, e * 0.0491, 0.0200)], Vector3(0, e, 0), Color8(150, 155, 164))
	for e: float in [-1.0, 1.0]:
		B.wear(pt, G, Vector3(2.06, e * 0.0490, 0.0203), Vector3(2.186, e * 0.0490, 0.0203), Vector3(0, e, 0), 0.6)
	B.disc(pt, G, Vector3(2.2012, 0, 0), X, 0.026, Color8(40, 42, 47), 14)
	B.disc(pt, G, Vector3(2.2022, 0, 0), X, 0.0135, Color8(3, 3, 4), 12)
