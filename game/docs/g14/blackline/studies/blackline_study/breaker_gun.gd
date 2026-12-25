extends RefCounted
## BG-60 breaker gun of the Blackline heavy (Deadline). 60 mm. True size, metres: x along the bore (0 = butt, 2.75 = mouth), y right, z up.
## G.rifle(S, F, {recoil 0..0.20 m, mag, rounds 0..3, bipod 0..1, foot 0..1, only "" | "body" | "barrel",
##               handle 0 folded .. 1 up (carry), side 0 folded .. 1 out (left hand when firing)})
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const O = preload("heavy_rifle.gd")        # shared small helpers and the optic

const LEN := 2.75
const EYE := Vector3(0.430, 0.0, 0.180)
const REST := Vector3(1.535, 0.0, -0.100)
const GR := Vector3(0.385, 0.046, -0.173)
const GL := Vector3(0.690, -0.180, -0.012)
const GT := Vector3(1.185, -0.082, 0.248)      # left wrist over the raised carry handle
const MT := Vector3(0.630, -0.112, -0.064)     # lock plate on the left side: the waist rail holds the gun here
const CK := Vector3(1.270, -0.080, -0.010)     # cradle point the back jaws close on
const X := Vector3(1, 0, 0)
static var TIP := B.ramp([[70, 14, 12], [110, 20, 16], [150, 28, 22], [186, 36, 28], [214, 48, 38], [240, 80, 64]])       # red band of the breaker shell

static func rifle(S, F, o := {}) -> void:
	var only := String(o.get("only", ""))
	var rec := float(o.get("recoil", 0.0))
	if only != "barrel":
		_body(S, F, o, rec, only == "body")
	if only != "body":
		_barrel(S, M.sub(F, Vector3(-rec, 0, 0)))

## One 60 mm shell: x from the base (0) to the tip (0.42).
static func shell(pt, F, at := Vector3.ZERO) -> void:
	M.cyl(pt, F, at + X * 0.006, X, 0.0355, 0.006, 14, B.PH)
	M.cyl(pt, F, at + X * 0.140, X, 0.0335, 0.128, 14, O.DS)
	M.cyl(pt, F, at + X * 0.279, X, 0.0335, 0.011, 14, O.DS, {}, 0.0, 0.0300)
	M.cyl(pt, F, at + X * 0.302, X, 0.0300, 0.012, 14, B.PH)
	M.cyl(pt, F, at + X * 0.325, X, 0.0300, 0.011, 14, TIP)
	M.cyl(pt, F, at + X * 0.362, X, 0.0300, 0.026, 14, B.GN, {}, 0.0, 0.0190)
	M.cyl(pt, F, at + X * 0.404, X, 0.0190, 0.016, 12, B.PH, {}, 0.0, 0.0060)

## Three-round magazine, open sided: the shells can be seen and counted. Frame: x forward, z up, origin at the centre of its top.
static func magazine(S, F, rounds := 3) -> void:
	var pt := M.part(S, 6)
	B.bx(pt, F, -0.236, -0.196, -0.047, 0.047, -0.262, 0.010, B.GN, 0.008)
	B.bx(pt, F, 0.196, 0.232, -0.047, 0.047, -0.262, 0.010, B.GN, 0.008)
	B.bx(pt, F, -0.246, 0.242, -0.052, 0.052, -0.290, -0.258, B.PL, 0.010)
	B.bx(pt, F, -0.200, 0.200, -0.009, 0.009, -0.262, 0.004, B.FR)
	for i in 3:
		var z := -0.040 - i * 0.080
		if i < rounds:
			shell(pt, F, Vector3(-0.205, 0, z))
		else:
			B.rod(pt, F, Vector3(-0.200, 0, z), Vector3(0.200, 0, z), 0.010, B.ST, 6)      # empty: only the follower rail
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		# two slanted straps keep the shells in
		for x: float in [-0.120, 0.030]:
			var t := B.plate(pt, F, [Vector3(x, e * 0.038, -0.262), Vector3(x + 0.034, e * 0.038, -0.262), Vector3(x + 0.078, e * 0.038, 0.004), Vector3(x + 0.044, e * 0.038, 0.004)], n, 0.009, 0.006, B.PH)
			B.wearp(pt, F, t, n, 0.4)
		for x: float in [-0.216, 0.214]:
			for z: float in [-0.030, -0.235]:
				B.bolt(pt, F, Vector3(x, e * 0.047, z), n, 0.0075)
		for i in 3:      # one light for each round left
			var c := Vector3(0.214, e * 0.047, -0.075 - i * 0.052)
			if i < rounds:
				B.bar(pt, F, c, Vector3(0.0075, 0, 0), Vector3(0, 0, 0.017), n)
			else:
				O.side(pt, F, e, 0.047, [Vector2(c.x - 0.0075, c.z - 0.017), Vector2(c.x + 0.0075, c.z - 0.017), Vector2(c.x + 0.0075, c.z + 0.017), Vector2(c.x - 0.0075, c.z + 0.017)], Color8(48, 14, 13))
		B.wear(pt, F, Vector3(-0.236, e * 0.052, -0.262), Vector3(0.236, e * 0.052, -0.262), n, 0.5)

static func _body(S, F, o: Dictionary, rec: float, bare: bool) -> void:
	var pt := M.part(S, 6)
	# ---- butt: broad pad on two sprung dampers
	B.bx(pt, F, 0.0, 0.036, -0.050, 0.050, -0.225, 0.080, B.CB, 0.014)
	for i in 8:
		for e: float in [-1.0, 1.0]:
			B.seam(pt, F, [Vector3(0.004, e * 0.050, -0.200 + i * 0.036), Vector3(0.034, e * 0.050, -0.200 + i * 0.036)], Vector3(0, e, 0), Color8(44, 45, 50))
	B.bx(pt, F, 0.036, 0.062, -0.055, 0.055, -0.232, 0.086, B.PH, 0.014)
	for z: float in [0.030, -0.150]:
		B.rod(pt, F, Vector3(0.062, 0, z), Vector3(0.160, 0, z), 0.0165, B.ST, 12)
		for i in 5:      # recoil spring
			M.cyl(pt, F, Vector3(0.073 + i * 0.0165, 0, z), X, 0.0270, 0.0042, 14, B.PH)
		M.cyl(pt, F, Vector3(0.170, 0, z), X, 0.032, 0.018, 14, B.PL)
	# ---- rear frame: heavy top beam, slanted lower beam, open between
	M.loft(pt, F, [[0.155, O.B2(0.050, -0.030, 0.078, 0.014)], [0.440, O.B2(0.066, -0.030, 0.088, 0.018)]], B.GN)
	M.prism(pt, F, [Vector3(0.155, -0.036, -0.190), Vector3(0.205, -0.036, -0.200), Vector3(0.480, -0.036, -0.118), Vector3(0.480, -0.036, -0.030), Vector3(0.390, -0.036, -0.058), Vector3(0.205, -0.036, -0.122), Vector3(0.155, -0.036, -0.112)], Vector3(0, 0.072, 0), B.GN)
	B.bx(pt, F, 0.155, 0.200, -0.040, 0.040, -0.190, -0.025, B.FR, 0.006)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var t := B.plate(pt, F, [Vector3(0.215, e * 0.052, -0.016), Vector3(0.400, e * 0.062, -0.016), Vector3(0.400, e * 0.062, 0.052), Vector3(0.232, e * 0.052, 0.052)], n, 0.009, 0.008, B.PH)
		B.wearp(pt, F, t, n, 0.45)
		B.bolt(pt, F, Vector3(0.250, e * 0.062, 0.018), n, 0.007)
		B.seam(pt, F, [Vector3(0.225, e * 0.0365, -0.150), Vector3(0.450, e * 0.0365, -0.082)], n)
	# cheek rest
	for x: float in [0.230, 0.345]:
		B.rod(pt, F, Vector3(x, 0, 0.076), Vector3(x, 0, 0.112), 0.010, B.ST, 8)
	B.bx(pt, F, 0.190, 0.385, -0.032, 0.032, 0.110, 0.128, B.CB, 0.010)
	# rear support foot
	var ft := float(o.get("foot", 0.0))
	var a := lerpf(0.26, -PI / 2, ft)
	var P := Vector3(0.215, 0, -0.205)
	var d := Vector3(cos(a), 0, sin(a))
	B.joint(pt, F, P, 0.026, 0.034)
	B.rod(pt, F, P, P + d * 0.130, 0.018, B.GN, 10)
	B.rod(pt, F, P + d * 0.11, P + d * 0.180, 0.012, B.ST, 8)
	M.cyl(pt, F, P + d * 0.188, d, 0.032, 0.010, 12, B.PH)
	# ---- receiver
	var q := M.part(S, 6)
	M.loft(q, F, [[0.425, O.B2(0.066, -0.112, 0.088, 0.020)], [0.480, O.B2(0.080, -0.122, 0.092, 0.024)], [1.030, O.B2(0.080, -0.122, 0.092, 0.024)], [1.080, O.B2(0.070, -0.106, 0.074, 0.020)]], B.GN)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var y := 0.080
		# long window: the breech slides in it
		var w0 := 0.530
		var w1 := 1.010
		O.side(q, F, e, y, [Vector2(w0, -0.012), Vector2(w1, -0.012), Vector2(w1 - 0.024, 0.056), Vector2(w0 + 0.024, 0.056)], Color8(8, 8, 10))
		var c := 0.845 - rec
		var l := maxf(w0 + 0.008, c - 0.170)
		O.side(q, F, e, y + 0.0014, [Vector2(l, -0.004), Vector2(c + 0.130, -0.004), Vector2(c + 0.130, 0.048), Vector2(l + 0.010, 0.048)], Color8(74, 78, 86))
		O.side(q, F, e, y + 0.0022, [Vector2(l, 0.034), Vector2(c + 0.130, 0.034), Vector2(c + 0.130, 0.043), Vector2(l + 0.008, 0.043)], Color8(142, 148, 157))
		O.side(q, F, e, y + 0.0022, [Vector2(c - 0.055, -0.004), Vector2(c - 0.044, -0.004), Vector2(c - 0.044, 0.048), Vector2(c - 0.055, 0.048)], Color8(18, 19, 22))      # breech block line
		for i in 5:
			O.side(q, F, e, y + 0.0026, [Vector2(c + 0.012 + i * 0.022, -0.002), Vector2(c + 0.021 + i * 0.022, -0.002), Vector2(c + 0.021 + i * 0.022, 0.046), Vector2(c + 0.012 + i * 0.022, 0.046)], Color8(28, 30, 34))
		B.disc(q, F, Vector3(c - 0.090, e * (y + 0.0030), 0.016), n, 0.013, Color8(40, 42, 47), 12)
		B.disc(q, F, Vector3(c - 0.090, e * (y + 0.0036), 0.016), n, 0.006, Color8(150, 155, 164), 10)
		B.seam(q, F, [Vector3(w0, e * (y + 0.002), -0.012), Vector3(w1, e * (y + 0.002), -0.012), Vector3(w1 - 0.024, e * (y + 0.002), 0.056), Vector3(w0 + 0.024, e * (y + 0.002), 0.056), Vector3(w0, e * (y + 0.002), -0.012)], n, Color8(112, 117, 126))
		# armour: three stepped plates
		for v in [[0.488, 0.610, 0.594, 0.488], [0.628, 0.850, 0.834, 0.612], [0.868, 1.016, 1.000, 0.852]]:
			var t := B.plate(q, F, [Vector3(v[0], e * y, -0.104), Vector3(v[1], e * y, -0.104), Vector3(v[2], e * y, -0.026), Vector3(v[3], e * y, -0.026)], n, 0.012, 0.009, B.PH)
			B.wearp(q, F, t, n, 0.45)
			B.bolt(q, F, Vector3(v[1] - 0.028, e * (y + 0.012), -0.088), n, 0.0075)
		B.bar(q, F, Vector3(0.540, e * (y + 0.012), -0.046), Vector3(0.022, 0, 0), Vector3(0, 0, 0.005), n)
		B.disc(q, F, Vector3(0.520, e * (y + 0.0135), -0.080), n, 0.011, B.SEAM, 12)
		B.seam(q, F, [Vector3(0.650, e * (y + 0.0125), -0.066), Vector3(0.790, e * (y + 0.0125), -0.066)], n)
		for i in 4:
			B.seam(q, F, [Vector3(0.900 + i * 0.020, e * (y + 0.0125), -0.090), Vector3(0.910 + i * 0.020, e * (y + 0.0125), -0.044)], n, Color8(14, 15, 17))
		B.wear(q, F, Vector3(0.48, e * y, 0.070), Vector3(1.03, e * y, 0.070), n, 0.5)
	# shell door hinge and charging handle on the right
	B.rod(q, F, Vector3(0.560, 0.086, 0.066), Vector3(0.980, 0.086, 0.066), 0.0075, B.ST, 8)
	B.rod(q, F, Vector3(0.700 - rec, 0.080, 0.022), Vector3(0.700 - rec, 0.132, 0.028), 0.010, B.ST, 8)
	M.cyl(q, F, Vector3(0.700 - rec, 0.142, 0.029), Vector3(0, 1, 0), 0.0175, 0.015, 12, B.PH)
	# ---- grip, trigger
	var g := M.part(S, 6)
	M.prism(g, F, [Vector3(0.452, -0.022, -0.112), Vector3(0.524, -0.022, -0.120), Vector3(0.480, -0.022, -0.290), Vector3(0.410, -0.022, -0.277)], Vector3(0, 0.044, 0), B.FR)
	for i in 5:
		for e: float in [-1.0, 1.0]:
			B.seam(g, F, [Vector3(0.438 - i * 0.006, e * 0.022, -0.160 - i * 0.022), Vector3(0.496 - i * 0.006, e * 0.022, -0.168 - i * 0.022)], Vector3(0, e, 0), Color8(50, 52, 57))
	for v in [[Vector3(0.512, 0, -0.186), Vector3(0.584, 0, -0.184)], [Vector3(0.584, 0, -0.184), Vector3(0.590, 0, -0.118)], [Vector3(0.538, 0, -0.118), Vector3(0.530, 0, -0.164)]]:
		B.rod(g, F, v[0], v[1], 0.0075, B.GN, 6)
	# ---- side handle for the left hand
	var sy := lerpf(-0.108, -0.152, float(o.get("side", 1.0)))
	for z: float in [-0.092, 0.066]:
		B.bx(g, F, 0.750, 0.792, sy - 0.014, -0.070, z - 0.012, z + 0.012, B.PH, 0.005)
	B.rod(g, F, Vector3(0.771, sy, -0.090), Vector3(0.771, sy, 0.064), 0.0185, B.FR, 10)
	for i in 5:
		M.cyl(g, F, Vector3(0.771, sy, -0.062 + i * 0.024), Vector3(0, 0, 1), 0.0200, 0.004, 10, B.CB)
	# lock plate for the waist rail
	B.bx(g, F, 0.556, 0.704, -0.104, -0.078, -0.108, -0.020, B.PL, 0.008)
	for z: float in [-0.100, -0.028]:
		B.bx(g, F, 0.560, 0.700, -0.114, -0.100, z - 0.007, z + 0.007, B.KN, 0.003)
	B.bar(g, F, Vector3(0.690, -0.1045, -0.064), Vector3(0.004, 0, 0), Vector3(0, 0, 0.014), Vector3(0, -1, 0))
	# ---- magazine well and magazine
	B.bx(g, F, 0.604, 1.108, -0.056, 0.056, -0.158, -0.116, B.GN, 0.012)
	B.wear(g, F, Vector3(0.61, 0.056, -0.152), Vector3(1.10, 0.056, -0.152), Vector3(0, 1, 0), 0.4)
	if o.get("mag", true):
		magazine(S, M.sub(F, Vector3(0.858, 0, -0.158)), int(o.get("rounds", 3)))
	# ---- open cradle
	var k := M.part(S, 6)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var y0 := minf(e * 0.060, e * 0.080)
		var y1 := maxf(e * 0.060, e * 0.080)
		B.bx(k, F, 1.060, 1.500, y0, y1, 0.046, 0.074, B.GN, 0.004)
		B.bx(k, F, 1.060, 1.500, y0, y1, -0.106, -0.068, B.GN, 0.004)
		for i in 4:
			var x := 1.084 + i * 0.104
			M.prism(k, F, [Vector3(x, y0, -0.072), Vector3(x + 0.030, y0, -0.072), Vector3(x + 0.084, y0, 0.050), Vector3(x + 0.054, y0, 0.050)], Vector3(0, y1 - y0, 0), B.GN)
		B.wear(k, F, Vector3(1.07, e * 0.080, 0.070), Vector3(1.49, e * 0.080, 0.070), n, 0.5)
		B.wear(k, F, Vector3(1.07, e * 0.080, -0.072), Vector3(1.49, e * 0.080, -0.072), n, 0.4)
		for i in 5:
			B.bolt(k, F, Vector3(1.090 + i * 0.090, e * 0.080, -0.090), n, 0.006)
		# recoil damper with a spring round its bright rod
		M.cyl(k, F, Vector3(1.300, e * 0.074, 0.106), X, 0.0290, 0.225, 14, B.PL)
		for x: float in [1.085, 1.330, 1.518]:
			M.cyl(k, F, Vector3(x, e * 0.074, 0.106), X, 0.0340, 0.011, 14, B.PH)
		B.rod(k, F, Vector3(1.530, e * 0.074, 0.106), Vector3(1.810 if bare else 1.830 - rec, e * 0.074, 0.106), 0.0155, B.ST, 12)
		var gap := 0.255 - (0.0 if bare else rec)
		for i in 9:
			M.cyl(k, F, Vector3(1.540 + (i + 0.5) * gap / 9.0, e * 0.074, 0.106), X, 0.0240, 0.0042, 12, B.PH)
	# return cylinder under the barrel, with its pressure line
	M.cyl(k, F, Vector3(1.290, 0, -0.098), X, 0.0270, 0.165, 12, B.PL)
	for x: float in [1.140, 1.440]:
		M.cyl(k, F, Vector3(x, 0, -0.098), X, 0.0315, 0.010, 12, B.PH)
	M.loft(k, F, [[1.480, O.oct(0.098)], [1.496, O.oct(0.108)], [1.576, O.oct(0.108)], [1.592, O.oct(0.096)]], B.PH)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		B.bolt(k, F, Vector3(1.536, e * 0.0998, 0.020), n, 0.011)
		B.bolt(k, F, Vector3(1.536, e * 0.0998, -0.020), n, 0.011)
		for x: float in [1.512, 1.560]:
			B.seam(k, F, [Vector3(x, e * 0.0998, -0.038), Vector3(x, e * 0.0998, 0.038)], n)
	# fuse setter: a cable from the scope to a small box on the collar
	B.cable(k, F, [Vector3(0.900, 0.052, 0.170), Vector3(1.010, 0.062, 0.150), Vector3(1.060, 0.050, 0.104), Vector3(1.180, 0.030, 0.092), Vector3(1.480, 0.022, 0.102)], 0.0075)
	B.bx(k, F, 1.494, 1.578, -0.030, 0.030, 0.096, 0.128, B.PL, 0.008)
	B.bar(k, F, Vector3(1.536, 0, 0.1285), Vector3(0.020, 0, 0), Vector3(0, 0.005, 0), Vector3(0, 0, 1))
	# ---- carry handle over the balance point: rubber bar on two arms, folds down on the left so the scope stays clear
	var ha := lerpf(-1.75, 0.72, float(o.get("handle", 0.0)))
	var hh := Vector3(0, -0.112, 0.118)
	var hv := Vector3(0, cos(ha), sin(ha)) * 0.150
	for x: float in [1.105, 1.265]:
		B.bx(k, F, x - 0.014, x + 0.014, -0.122, -0.088, 0.100, 0.134, B.PH, 0.005)
		B.rod(k, F, Vector3(x, 0, 0) + hh, Vector3(x, 0, 0) + hh + hv, 0.0115, B.ST, 8)
	B.rod(k, F, Vector3(1.090, 0, 0) + hh + hv, Vector3(1.280, 0, 0) + hh + hv, 0.0130, B.GN, 10)
	M.cyl(k, F, Vector3(1.185, 0, 0) + hh + hv, X, 0.0195, 0.066, 12, B.CB)
	for i in 6:
		M.cyl(k, F, Vector3(1.130 + i * 0.022, 0, 0) + hh + hv, X, 0.0212, 0.004, 12, B.FR)
	# ---- bipod
	var bp := float(o.get("bipod", 0.0))
	var hb := Vector3(1.440, 0, -0.140)
	B.bx(k, F, 1.392, 1.488, -0.048, 0.048, -0.156, -0.104, B.PH, 0.010)
	for e: float in [-1.0, 1.0]:
		var dn := Vector3(0.10, e * 0.42, -0.90).normalized()
		var fo := Vector3(1.0, e * 0.012, -0.006).normalized()
		var dd := fo.slerp(dn, bp)
		var h := hb + Vector3(0, e * 0.042, 0)
		B.joint(k, F, h, 0.025, 0.014)
		B.rod(k, F, h, h + dd * 0.27, 0.0170, B.GN, 10)
		B.rod(k, F, h + dd * 0.25, h + dd * 0.440, 0.0115, B.ST, 8)
		M.cyl(k, F, h + dd * 0.262, dd, 0.0215, 0.014, 10, B.PH)
		var tp := h + dd * 0.440
		var u := Vector3(0, 1, 0)
		B.plate(k, F, [tp - u * 0.032, tp + u * 0.032, tp + u * 0.016 + dd * 0.066, tp - u * 0.016 + dd * 0.066], dd.cross(u).normalized(), 0.010, 0.006, B.PH)
	# ---- rail and optic
	for i in 21:
		B.bx(k, F, 0.500 + i * 0.030, 0.518 + i * 0.030, -0.020, 0.020, 0.090, 0.108, B.FR)
	O._optic(S, M.sub(F, Vector3(0.100, 0, 0.030)))

static func _barrel(S, G) -> void:       # everything that slides
	var pt := M.part(S, 6)
	B.rod(pt, G, Vector3(1.040, 0, 0), Vector3(1.800, 0, 0), 0.0560, O.DS, 18)
	for i in 8:
		M.cyl(pt, G, Vector3(1.100 + i * 0.046, 0, 0), X, 0.0605, 0.008, 18, B.PL)
	# collar: takes the damper rods
	M.loft(pt, G, [[1.796, O.oct(0.068)], [1.812, O.oct(0.080)], [1.872, O.oct(0.080)], [1.888, O.oct(0.066)]], B.PH)
	for e: float in [-1.0, 1.0]:
		B.bx(pt, G, 1.814, 1.870, minf(e * 0.040, e * 0.100), maxf(e * 0.040, e * 0.100), 0.070, 0.136, B.PH, 0.010)
		M.cyl(pt, G, Vector3(1.880, e * 0.074, 0.106), X, 0.017, 0.010, 8, B.ST)
		B.bolt(pt, G, Vector3(1.842, e * 0.0739, 0.0), Vector3(0, e, 0), 0.010)
	# fluted tube
	B.rod(pt, G, Vector3(1.880, 0, 0), Vector3(2.215, 0, 0), 0.0530, O.DS, 18, 0.0490)
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var n := Vector3(0, cos(a), sin(a))
		var v := Vector3(0, -sin(a), cos(a)) * 0.0082
		M.dpoly(pt, G, [Vector3(1.930, 0, 0) + n * 0.0533 - v, Vector3(2.150, 0, 0) + n * 0.0508 - v, Vector3(2.166, 0, 0) + n * 0.0508, Vector3(2.150, 0, 0) + n * 0.0508 + v, Vector3(1.930, 0, 0) + n * 0.0533 + v, Vector3(1.914, 0, 0) + n * 0.0533], Color8(17, 18, 21), n)
	# suppressor
	M.cyl(pt, G, Vector3(2.220, 0, 0), X, 0.0640, 0.018, 18, B.PH)
	M.cyl(pt, G, Vector3(2.395, 0, 0), X, 0.0680, 0.160, 20, B.GN)
	for x: float in [2.280, 2.395, 2.510]:
		M.cyl(pt, G, Vector3(x, 0, 0), X, 0.0710, 0.008, 20, B.PL)
	for i in 3:
		for e: float in [-1.0, 1.0]:
			B.bar(pt, G, Vector3(2.312 + i * 0.026, e * 0.0684, 0), Vector3(0.0075, 0, 0), Vector3(0, 0, 0.012), Vector3(0, e, 0))
	# two-chamber muzzle brake: three rings held by top and bottom webs, open at the sides
	for v in [[2.548, 0.022], [2.634, 0.014], [2.728, 0.020]]:
		M.loft(pt, G, [[v[0] - v[1], O.oct(0.074)], [v[0] - v[1] + 0.008, O.oct(0.084)], [v[0] + v[1] - 0.008, O.oct(0.084)], [v[0] + v[1], O.oct(0.072)]], B.GN)
	for e: float in [-1.0, 1.0]:
		B.bx(pt, G, 2.555, 2.722, -0.036, 0.036, minf(e * 0.050, e * 0.076), maxf(e * 0.050, e * 0.076), B.GN, 0.006)
		for v in [2.548, 2.634, 2.728]:
			B.wear(pt, G, Vector3(v, e * 0.0777, -0.030), Vector3(v, e * 0.0777, 0.030), Vector3(0, e, 0), 0.8)
	M.cyl(pt, G, Vector3(2.640, 0, 0), X, 0.0400, 0.085, 16, B.FR)       # inner sleeve, seen through the open sides
	B.disc(pt, G, Vector3(2.7490, 0, 0), X, 0.052, Color8(40, 42, 47), 16)
	B.disc(pt, G, Vector3(2.7500, 0, 0), X, 0.0310, Color8(3, 3, 4), 16)
