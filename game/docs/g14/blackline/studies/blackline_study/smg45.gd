extends RefCounted
## MC-45: the heavy's folding .45 micro carbine, sized for its hands. AR layout: grip, magazine ahead of it, straight bore line.
## Drawn in units of 1/K metre (x along the bore, y right, z up) and enlarged by K at the end. The constants below are true metres.
## D.smg(S, F, {brace 0 folded along the left side .. 1 out, grip 0 folded forward .. 1 down, mag})
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const O = preload("heavy_rifle.gd")
const K := 1.42
const EYE := Vector3(-0.026, 0.0, 0.092) * K
const PAD := Vector3(-0.110, -0.003, -0.046) * K      # middle of the rubber pad, brace open
const GR := Vector3(-0.028, 0.034, -0.074) * K
const GL := Vector3(0.196, -0.036, -0.050) * K
const X := Vector3(1, 0, 0)
const BZ := 0.022       # bore height
const DK := Color8(7, 7, 9)
const RIM := Color8(112, 117, 126)

static func poly(pt, F, y0: float, y1: float, ps: Array, rp) -> void:      # flat part cut from a side outline, from y0 to y1
	M.prism(pt, F, ps.map(func(q: Vector2): return Vector3(q.x, y0, q.y)), Vector3(0, y1 - y0, 0), rp)

static func armour(pt, F, e: float, y: float, ps: Array, th: float, rp, den := 0.5) -> Array:      # raised plate with bevels and worn edges
	var n := Vector3(0, e, 0)
	var t := B.plate(pt, F, ps.map(func(q: Vector2): return Vector3(q.x, e * y, q.y)), n, th, 0.003, rp)
	B.wearp(pt, F, t, n, den)
	return t

## Magazine with open windows, so the rounds left can be counted. at = its top centre.
static func mag(pt, F, at := Vector3.ZERO) -> void:
	var L := 0.150
	var k := 0.13      # leans forward
	var q := func(x: float, z: float) -> Vector2: return Vector2(at.x + x - z * k, at.z + z)
	poly(pt, F, -0.0115, 0.0115, [q.call(-0.019, 0.0), q.call(0.019, 0.0), q.call(0.019, -L), q.call(-0.019, -L)], B.PL)
	for e: float in [-1.0, 1.0]:
		O.side(pt, F, e, 0.0115, [q.call(-0.0135, -0.026), q.call(0.0135, -0.026), q.call(0.0135, -L + 0.012), q.call(-0.0135, -L + 0.012)], DK)
		for i in 8:      # rounds, steel case and red tip
			var z := -0.033 - i * 0.0136
			O.side(pt, F, e, 0.0119, [q.call(-0.0115, z), q.call(0.0045, z + 0.0022), q.call(0.0045, z - 0.0066), q.call(-0.0115, z - 0.0088)], Color8(122, 128, 138))
			O.side(pt, F, e, 0.0121, [q.call(0.0050, z + 0.0020), q.call(0.0118, z - 0.0005), q.call(0.0118, z - 0.0042), q.call(0.0050, z - 0.0064)], B.RED)
		for x: float in [-0.0175, 0.0175]:      # corner rails
			B.seam(pt, F, [Vector3(q.call(x, -0.02).x, e * 0.0120, at.z - 0.02), Vector3(q.call(x, -L).x, e * 0.0120, at.z - L)], Vector3(0, e, 0), Color8(78, 82, 90))
	poly(pt, F, -0.0150, 0.0150, [q.call(-0.024, -L + 0.004), q.call(0.026, -L + 0.004), q.call(0.022, -L - 0.014), q.call(-0.020, -L - 0.014)], B.PH)

static func smg(S, F, o := {}) -> void:
	var first: int = S.size()
	_draw(S, F, float(o.get("brace", 0.0)), float(o.get("grip", 0.0)), o.get("mag", true))
	var c := B.bp(F, Vector3.ZERO)
	var g := func(v: Vector3) -> Vector3: return c + (v - c) * K
	for i in range(first, S.size()):
		var pt: Dictionary = S[i]
		if pt.n > 0:
			pt.sum = g.call(pt.sum / float(pt.n)) * float(pt.n)
		for fc in pt.f:
			var w: PackedVector3Array = fc.w
			for j in w.size():
				w[j] = g.call(w[j])
			fc.w = w
			fc.c = g.call(fc.c)
		for d in pt.dec:
			for k in ["a", "b"]:
				if d.has(k):
					d[k] = g.call(d[k])
			if d.has("w"):
				var w: PackedVector3Array = d.w
				for j in w.size():
					w[j] = g.call(w[j])
				d.w = w
			if d.has("r"):
				d.r *= K

static func _draw(S, F, br: float, gr: float, with_mag: bool) -> void:
	var pt := M.part(S, 7)
	# one-piece upper shell, swelling into an armoured shroud and cut to a wedge at the front
	M.loft(pt, F, [[-0.012, O.B2(0.0130, 0.006, 0.038, 0.007)], [0.010, O.B2(0.0205, -0.002, 0.050, 0.010)], [0.178, O.B2(0.0215, -0.002, 0.050, 0.010)],
		[0.192, O.B2(0.0250, -0.010, 0.053, 0.012)], [0.318, O.B2(0.0250, -0.008, 0.053, 0.012)], [0.362, O.B2(0.0170, 0.004, 0.044, 0.010)]], B.GN)
	# lower: sloped heel, big angled magazine well
	poly(pt, F, -0.0180, 0.0180, [Vector2(-0.004, 0.002), Vector2(0.196, 0.002), Vector2(0.184, -0.044), Vector2(0.118, -0.044), Vector2(0.104, -0.024), Vector2(0.024, -0.026)], B.PL)
	poly(pt, F, -0.0225, 0.0225, [Vector2(0.114, -0.036), Vector2(0.189, -0.036), Vector2(0.194, -0.060), Vector2(0.110, -0.054)], B.PH)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		# long stepped cheek plate with a slanted port in it; bright bolt inside
		armour(pt, F, e, 0.0200, [Vector2(0.006, 0.004), Vector2(0.084, 0.004), Vector2(0.100, 0.018), Vector2(0.092, 0.040), Vector2(0.014, 0.040)], 0.0050, B.PH)
		O.side(pt, F, e, 0.0212, [Vector2(0.108, 0.010), Vector2(0.178, 0.010), Vector2(0.170, 0.036), Vector2(0.100, 0.036)], DK)
		O.side(pt, F, e, 0.0218, [Vector2(0.114, 0.014), Vector2(0.170, 0.014), Vector2(0.165, 0.031), Vector2(0.109, 0.031)], Color8(100, 106, 114))
		O.side(pt, F, e, 0.0222, [Vector2(0.112, 0.024), Vector2(0.167, 0.024), Vector2(0.166, 0.029), Vector2(0.110, 0.029)], Color8(178, 184, 192))
		for i in 3:
			O.side(pt, F, e, 0.0224, [Vector2(0.140 + i * 0.008, 0.015), Vector2(0.143 + i * 0.008, 0.015), Vector2(0.140 + i * 0.008, 0.023), Vector2(0.137 + i * 0.008, 0.023)], Color8(30, 31, 35))
		# status bars: slanted, same family as the PR-20 and BG-60
		for i in 4:
			O.side(pt, F, e, 0.0256, [Vector2(0.022 + i * 0.013, 0.014), Vector2(0.029 + i * 0.013, 0.014), Vector2(0.025 + i * 0.013, 0.031), Vector2(0.018 + i * 0.013, 0.031)], B.RED)
		# magazine well plate, selector, pins
		armour(pt, F, e, 0.0180, [Vector2(0.122, -0.030), Vector2(0.180, -0.030), Vector2(0.188, -0.006), Vector2(0.116, -0.006)], 0.0045, B.PH)
		B.seam(pt, F, [Vector3(0.134, e * 0.0228, -0.026), Vector3(0.150, e * 0.0228, -0.010), Vector3(0.180, e * 0.0228, -0.010)], n)
		B.disc(pt, F, Vector3(0.050, e * 0.0185, -0.012), n, 0.0060, Color8(74, 78, 86), 10)
		B.bar(pt, F, Vector3(0.058, e * 0.0187, -0.0105), Vector3(0.008, 0, 0.002), Vector3(0, 0, 0.0016), n)
		for v in [Vector2(0.014, -0.006), Vector2(0.098, -0.010)]:
			B.bolt(pt, F, Vector3(v.x, e * 0.0180, v.y), n, 0.0040)
		# shroud: deep slanted vents with the barrel showing, an armour lip under them
		for i in 5:
			var x := 0.206 + i * 0.022
			O.side(pt, F, e, 0.0250, [Vector2(x, 0.006), Vector2(x + 0.012, 0.006), Vector2(x + 0.004, 0.040), Vector2(x - 0.008, 0.040)], DK)
			O.side(pt, F, e, 0.0254, [Vector2(x - 0.002, 0.016), Vector2(x + 0.0095, 0.016), Vector2(x + 0.007, 0.028), Vector2(x - 0.005, 0.028)], Color8(82, 87, 95))
			B.seam(pt, F, [Vector3(x + 0.013, e * 0.0256, 0.006), Vector3(x + 0.005, e * 0.0256, 0.040)], n, RIM)
		B.wear(pt, F, Vector3(0.196, e * 0.0250, 0.0425), Vector3(0.316, e * 0.0250, 0.0425), n, 0.6)
		B.seam(pt, F, [Vector3(0.320, e * 0.0246, -0.002), Vector3(0.312, e * 0.0250, 0.042)], n)
	# low notched rail along the shroud
	for i in 9:
		B.bx(pt, F, 0.142 + i * 0.0195, 0.153 + i * 0.0195, -0.0095, 0.0095, 0.048, 0.0575, B.FR)
	# sight built into the top: wedge housing, big red lens in a ring
	poly(pt, F, -0.0125, 0.0125, [Vector2(0.024, 0.046), Vector2(0.132, 0.046), Vector2(0.116, 0.072), Vector2(0.040, 0.072)], B.PL)
	poly(pt, F, -0.0185, 0.0185, [Vector2(0.042, 0.070), Vector2(0.120, 0.070), Vector2(0.126, 0.090), Vector2(0.116, 0.114), Vector2(0.062, 0.118), Vector2(0.040, 0.102)], B.GN)
	for e: float in [-1.0, 1.0]:
		armour(pt, F, e, 0.0185, [Vector2(0.056, 0.078), Vector2(0.106, 0.078), Vector2(0.112, 0.092), Vector2(0.104, 0.106), Vector2(0.066, 0.109), Vector2(0.054, 0.098)], 0.0035, B.PH)
		O.side(pt, F, e, 0.0222, [Vector2(0.070, 0.084), Vector2(0.088, 0.084), Vector2(0.086, 0.089), Vector2(0.068, 0.089)], B.RED)
	M.cyl(pt, F, Vector3(0.122, 0, 0.092), X, 0.0170, 0.010, 14, B.PH)
	B.disc(pt, F, Vector3(0.1325, 0, 0.092), X, 0.0135, Color8(140, 22, 18), 14)
	B.disc(pt, F, Vector3(0.1332, -0.002, 0.094), X, 0.0055, Color8(232, 84, 66), 10)
	M.cyl(pt, F, Vector3(0.040, 0, 0.092), X, 0.0150, 0.006, 14, B.PH)
	B.disc(pt, F, Vector3(0.0335, 0, 0.092), -X, 0.0115, Color8(120, 22, 18), 12)
	# laser faired into the front right of the shroud
	B.bx(pt, F, 0.292, 0.336, 0.022, 0.0345, 0.028, 0.044, B.PL, 0.003)
	B.disc(pt, F, Vector3(0.3365, 0.0285, 0.036), X, 0.0050, B.RED, 10)
	# shrouded silencer: eight-sided, stepped, open slanted ports, red bars
	B.rod(pt, F, Vector3(0.350, 0, BZ), Vector3(0.380, 0, BZ), 0.0135, B.ST, 10)
	M.loft(pt, F, [[0.368, O.oct(0.0190, BZ)], [0.378, O.oct(0.0245, BZ)], [0.452, O.oct(0.0245, BZ)], [0.458, O.oct(0.0205, BZ)], [0.466, O.oct(0.0205, BZ)], [0.472, O.oct(0.0245, BZ)], [0.556, O.oct(0.0245, BZ)], [0.570, O.oct(0.0185, BZ)]], B.GN)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0 + PI / 8.0
		var n := Vector3(0, cos(a), sin(a))
		var v := Vector3(0, -sin(a), cos(a)) * 0.0050
		var c := n * 0.0231 + Vector3(0, 0, BZ)
		for j in 3:
			var x := 0.484 + j * 0.022
			M.dpoly(pt, F, [Vector3(x, 0, 0) + c - v, Vector3(x + 0.010, 0, 0) + c - v, Vector3(x + 0.016, 0, 0) + c + v, Vector3(x + 0.006, 0, 0) + c + v], DK, n)
	for e: float in [-1.0, 1.0]:
		for i in 3:
			O.side(pt, F, e, 0.0226, [Vector2(0.398 + i * 0.012, 0.016), Vector2(0.404 + i * 0.012, 0.016), Vector2(0.401 + i * 0.012, 0.028), Vector2(0.395 + i * 0.012, 0.028)], B.RED)
	B.disc(pt, F, Vector3(0.5706, 0, BZ), X, 0.0110, Color8(60, 63, 70), 12)
	B.disc(pt, F, Vector3(0.5712, 0, BZ), X, 0.0075, Color8(3, 3, 4), 12)
	# pistol grip with a cut-out heel, angular guard, trigger
	var g := M.part(S, 7)
	poly(g, F, -0.0160, 0.0160, [Vector2(0.024, -0.020), Vector2(0.076, -0.022), Vector2(0.066, -0.052), Vector2(0.050, -0.112), Vector2(0.040, -0.120), Vector2(0.002, -0.112), Vector2(0.014, -0.060)], B.CB)
	for e: float in [-1.0, 1.0]:
		armour(g, F, e, 0.0160, [Vector2(0.014, -0.100), Vector2(0.044, -0.104), Vector2(0.058, -0.052), Vector2(0.030, -0.048)], 0.0030, B.CB, 0.0)
		for i in 5:
			B.seam(g, F, [Vector3(0.029 - i * 0.0026, e * 0.0192, -0.058 - i * 0.009), Vector3(0.053 - i * 0.0024, e * 0.0192, -0.062 - i * 0.009)], Vector3(0, e, 0), Color8(66, 69, 76))
	poly(g, F, -0.0055, 0.0055, [Vector2(0.062, -0.052), Vector2(0.108, -0.058), Vector2(0.116, -0.050), Vector2(0.110, -0.050), Vector2(0.106, -0.051), Vector2(0.063, -0.045)], B.PH)
	B.rod(g, F, Vector3(0.090, 0, -0.022), Vector3(0.085, 0, -0.044), 0.0036, B.ST, 6)
	if with_mag:
		mag(g, F, Vector3(0.150, 0, -0.050))
	# rail under the shroud, and the angled rubber hand grip hinged on it
	for i in 5:
		B.bx(g, F, 0.200 + i * 0.022, 0.212 + i * 0.022, -0.011, 0.011, -0.017, -0.006, B.PH)
	var h := Vector3(0.276, 0, -0.023)
	B.joint(g, F, h, 0.0095, 0.019)
	var q := func(x: float, z: float) -> Vector2:      # grip outline in its own frame, turned about the hinge
		var a := lerpf(1.45, 0.0, gr)
		return Vector2(h.x + x * cos(a) - z * sin(a), h.z + x * sin(a) + z * cos(a))
	poly(g, F, -0.0165, 0.0165, [q.call(0.010, 0.002), q.call(-0.054, 0.004), q.call(-0.046, -0.026), q.call(-0.026, -0.082), q.call(-0.002, -0.088), q.call(0.004, -0.036)], B.CB)
	for e: float in [-1.0, 1.0]:
		for i in 5:
			var z := -0.026 - i * 0.012
			var a: Vector2 = q.call(-0.040 + 0.020 * (-0.026 - z) / 0.056, z)
			var b: Vector2 = q.call(-0.002, z - 0.005)
			B.seam(g, F, [Vector3(a.x, e * 0.0165, a.y), Vector3(b.x, e * 0.0165, b.y)], Vector3(0, e, 0), Color8(66, 69, 76))
	# shoulder brace: flat open frame with a rubber pad, hinged at the back, folds along the left side
	var a := lerpf(0.0, PI, br)
	var hb := Vector3(-0.010, -0.027, 0.0)
	var u := Vector3(cos(a), -sin(a), 0)
	var w := Vector3(-u.y, u.x, 0)
	var off := Vector3(0, 0.024 * br - 0.004 * (1.0 - br), 0)
	var bar := func(s0: float, z0: float, s1: float, z1: float, hh: float) -> void:
		M.prism(g, F, [hb + off + u * s0 + Vector3(0, 0, z0) - w * 0.005, hb + off + u * s1 + Vector3(0, 0, z1) - w * 0.005, hb + off + u * s1 + Vector3(0, 0, z1 - hh) - w * 0.005, hb + off + u * s0 + Vector3(0, 0, z0 - hh) - w * 0.005], w * 0.010, B.PH)
	M.cyl(g, F, hb + Vector3(0, 0, 0.022), Vector3(0, 0, 1), 0.0090, 0.019, 10, B.PL)
	bar.call(0.0, 0.040, 0.088, 0.008, 0.011)
	bar.call(0.0, 0.012, 0.088, -0.074, 0.011)
	bar.call(0.040, 0.020, 0.052, -0.040, 0.010)
	var e0 := hb + off + u * 0.092
	M.prism(g, F, [e0 - u * 0.008 - w * 0.0125 + Vector3(0, 0, 0.012), e0 + u * 0.008 - w * 0.0125 + Vector3(0, 0, 0.018), e0 + u * 0.008 - w * 0.0125 + Vector3(0, 0, -0.106), e0 - u * 0.008 - w * 0.0125 + Vector3(0, 0, -0.092)], w * 0.025, B.CB)
