## Art upgrade batch 2 (2026-12-11): Medevac Helicopter, VTOL Dropship, Interceptor, EW Relay Drone.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const U = preload("upg_models.gd")
const K = preload("upg_models2.gd")

const UP := Vector3(0, 0, 1)
const CROSS := Color8(196, 44, 40)
const MEDW := Color8(232, 232, 224)
const EMIT := Color8(178, 132, 236)
const EMIT_D := Color8(112, 78, 170)
const GOLD := Color8(196, 170, 96)


static func _helmet(pt: Dictionary, T: Dictionary, q: Array, n: Vector3) -> void:
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var u: Vector3 = (q[1] - q[0]).normalized()
	var v: Vector3 = (q[3] - q[0]).normalized()
	var hp: Array = []
	for j in 8:
		hp.append(c + n * 0.05 + u * cos(TAU * j / 8.0) * 0.18 + v * sin(TAU * j / 8.0) * 0.16)
	M.dpoly(pt, T, hp, Color8(30, 36, 40), n)
	M.dpx(pt, T, c + n * 0.06 + u * 0.05 + v * 0.05, Color8(150, 120, 60), n)


static func _cross(pt: Dictionary, T: Dictionary, c: Vector3, u: Vector3, v: Vector3, r: float, nl: Vector3) -> void:
	M.dpoly(pt, T, [c - u * r - v * r, c + u * r - v * r, c + u * r + v * r, c - u * r + v * r], MEDW, nl)
	M.dpoly(pt, T, [c - u * r * 0.72 - v * r * 0.22, c + u * r * 0.72 - v * r * 0.22, c + u * r * 0.72 + v * r * 0.22, c - u * r * 0.72 + v * r * 0.22], CROSS, nl)
	M.dpoly(pt, T, [c - u * r * 0.22 - v * r * 0.72, c + u * r * 0.22 - v * r * 0.72, c + u * r * 0.22 + v * r * 0.72, c - u * r * 0.22 + v * r * 0.72], CROSS, nl)


# ====================================================================== MEDEVAC HELICOPTER
## Twin-engine utility helicopter in the medevac fit, after the HH-60M: wide cabin with sliding doors, two engines
## beside the rotor pylon, four-blade rotor, canted tail rotor, stabilator, fixed gear, red-cross panels.
const MH := [[7.7, 0.3, -0.3, 0.3], [6.9, 0.78, -0.12, 0.72], [5.7, 1.08, 0.15, 1.05], [4.3, 1.18, 0.3, 1.25], [-1.3, 1.18, 0.3, 1.25],
	[-2.9, 0.7, 0.78, 0.74], [-8.3, 0.22, 1.25, 0.26]]


static func medevac(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	K.body(pt, T, MH, sk, 8, 1)
	K.body(pt, T, MH, L.rp(U.DARK), 8, 0, 1)
	var ref := Vector3(5.0, 0, 0.2)
	# windscreens, centre pane, chin windows, overhead windows
	for d: Array in [[22.5, 67.5], [112.5, 157.5], [67.5, 112.5]]:
		var q := [K.sv(MH, 2, d[1]).lerp(K.sv(MH, 1, d[1]), 0.08), K.sv(MH, 2, d[0]).lerp(K.sv(MH, 1, d[0]), 0.08), K.sv(MH, 1, d[0]).lerp(K.sv(MH, 2, d[0]), 0.12),
			K.sv(MH, 1, d[1]).lerp(K.sv(MH, 2, d[1]), 0.12)]
		var n := U._pane(pt, T, q, ref, d[0] != 67.5)
		if d[0] != 67.5:
			_helmet(pt, T, q, n)
			var b: Vector3 = (q[3] as Vector3).lerp(q[2], 0.5) + n * 0.06
			M.dline(pt, T, b, b + ((q[0] as Vector3).lerp(q[1], 0.4) - b) * 0.6, U.FRAME, n)
	for d: Array in [[-22.5, 22.5], [157.5, 202.5]]:
		U._pane(pt, T, [K.sv(MH, 2, d[1]).lerp(K.sv(MH, 1, d[1]), 0.25), K.sv(MH, 2, d[0]).lerp(K.sv(MH, 1, d[0]), 0.25), K.sv(MH, 1, d[0]).lerp(K.sv(MH, 2, d[0]), 0.15),
			K.sv(MH, 1, d[1]).lerp(K.sv(MH, 2, d[1]), 0.15)], ref, false)
	for d: Array in [[22.5, 67.5], [112.5, 157.5]]:
		U._pane(pt, T, [K.sv(MH, 3, d[1]).lerp(K.sv(MH, 2, d[1]), 0.3), K.sv(MH, 3, d[0]).lerp(K.sv(MH, 2, d[0]), 0.3), K.sv(MH, 2, d[0]).lerp(K.sv(MH, 3, d[0]), 0.1),
			K.sv(MH, 2, d[1]).lerp(K.sv(MH, 3, d[1]), 0.1)], ref, false)
	K.skin(pt, T, MH, [4.3, 3.4, 1.0, -1.3, -2.9, -4.2, -5.5, -6.8], [-30.0], 4.2, -8.0, -55.0, 60.0)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var y := s * 1.12
		# cockpit door with its window, sliding cabin door with two windows and rail, aft window
		U._rect(pt, T, [Vector3(5.6, y, 1.15), Vector3(4.4, y, 1.25), Vector3(4.4, y, -0.7), Vector3(5.6, y, -0.6)], U.DARK, nl)
		U._pane(pt, T, [Vector3(5.5, y, 1.05), Vector3(4.55, y, 1.15), Vector3(4.55, y, 0.3), Vector3(5.5, y, 0.25)], Vector3(5.0, 0, 0.5), false)
		U._rect(pt, T, [Vector3(3.5, s * 1.13, 1.2), Vector3(1.0, s * 1.13, 1.2), Vector3(1.0, s * 1.13, -0.75), Vector3(3.5, s * 1.13, -0.75)], U.DARK, nl)
		for fx: float in [2.95, 1.75]:
			U._pane(pt, T, [Vector3(fx + 0.45, s * 1.13, 1.0), Vector3(fx - 0.45, s * 1.13, 1.0), Vector3(fx - 0.45, s * 1.13, 0.3), Vector3(fx + 0.45, s * 1.13, 0.3)],
				Vector3(fx, 0, 0.5), false)
		M.dline(pt, T, Vector3(3.6, s * 1.15, 1.3), Vector3(-1.0, s * 1.15, 1.3), U.STEEL_D, nl)
		L.rod(pt, T, Vector3(3.3, s * 1.17, 0.0), Vector3(3.3, s * 1.17, 0.5), 0.03, L.rp(U.HAZ), 3)
		U._pane(pt, T, [Vector3(0.5, s * 1.13, 1.0), Vector3(-0.3, s * 1.13, 1.0), Vector3(-0.3, s * 1.13, 0.4), Vector3(0.5, s * 1.13, 0.4)], Vector3(0, 0, 0.5), false)
		_cross(pt, T, Vector3(-0.85, s * 1.14, 0.2), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.42, nl)
		_cross(pt, T, K.sp(MH, 6.5, 0.0, s, 0.04), Vector3(1, s * -0.3, 0).normalized(), Vector3(0, 0, 1), 0.3, Vector3(0.3, s, 0))
		L.bx(pt, T, 1.2, 3.3, minf(s * 1.0, s * 1.4), maxf(s * 1.0, s * 1.4), -1.05, -0.92, L.rp(U.STEEL_D))   # boarding step
		# engines beside the pylon: intake with screen, cowl seams, exhaust with staining
		var en := M.part(S, 1.3)
		var ye := s * 0.82
		L.cylf(en, T, -1.7, 1.7, 0.45, 1.9, sk, 10, {}, -1.0, ye)
		L.cylf(en, T, 1.7, 2.1, 0.45, 1.9, dk, 10, {}, 0.32, ye)
		M.dpoly(en, T, [Vector3(2.12, ye - 0.24, 1.72), Vector3(2.12, ye + 0.24, 1.72), Vector3(2.12, ye + 0.24, 2.1), Vector3(2.12, ye - 0.24, 2.1)], U.HOLE, Vector3(1, 0, 0))
		M.dpx(en, T, Vector3(2.14, ye, 1.9), U.STEEL, Vector3(1, 0, 0))
		L.cylf(en, T, -2.4, -1.7, 0.3, 1.95, L.rp(U.DARK), 8, {}, 0.42, ye)
		M.dline(en, T, Vector3(-2.3, ye, 2.3), Vector3(-3.4, s * 0.4, 1.6), U.STAIN, UP)
		for fx: float in [-0.6, 0.6]:
			L.ring(en, T, fx, 1.9, 0.45, U.SEAM, 10, ye)
		U._rivets(en, T, Vector3(-1.5, ye, 2.36), Vector3(1.5, ye, 2.36), 10, UP)
		# main gear: drag strut, shock strut, wheel
		var gr := M.part(S, 0.9)
		L.rod(gr, T, Vector3(4.3, s * 1.0, -0.6), Vector3(3.7, s * 1.55, -1.45), 0.07, L.rp(U.STEEL_D), 5)
		L.rod(gr, T, Vector3(3.7, s * 1.1, 0.1), Vector3(3.7, s * 1.5, -1.3), 0.05, L.rp(U.STEEL), 4)
		L.cylr(gr, T, 3.7, -1.52, s * 1.5, s * 1.78, 0.36, L.rp(U.RUBBER), 10, {"edge": false})
		L.cylr(gr, T, 3.7, -1.52, s * 1.78, s * 1.81, 0.16, L.rp(U.STEEL), 6, {"edge": false})
		# boom: team band, number, formation strip, flare dispenser
		M.dpoly(pt, T, [K.sp(MH, -6.4, -30.0, s, 0.04), K.sp(MH, -6.9, -30.0, s, 0.04), K.sp(MH, -6.9, 45.0, s, 0.04), K.sp(MH, -6.4, 45.0, s, 0.04)], U.TEAMG, K.sn(5.0, s), true)
		for i in 3:
			M.dline(pt, T, K.sp(MH, -4.0 - i * 0.2, 0.0, s, 0.04) + Vector3(0, 0, -0.13), K.sp(MH, -4.0 - i * 0.2, 0.0, s, 0.04) + Vector3(0, 0, 0.13), U.STENCIL, K.sn(0.0, s))
		M.dline(pt, T, K.sp(MH, -4.9, 25.0, s, 0.04), K.sp(MH, -5.8, 25.0, s, 0.04), U.FORM, K.sn(25.0, s))
		L.bx(pt, T, -3.9, -3.3, minf(s * 0.5, s * 0.75), maxf(s * 0.5, s * 0.75), 0.4, 0.7, dk)
		for i in 3:
			M.dpx(pt, T, Vector3(-3.8 + i * 0.2, s * 0.77, 0.55), U.HOLE, nl)
	# rotor pylon, mast, hub with pitch links and dampers, four blades turning
	var rt := M.part(S, 1.6)
	L.bx(rt, T, -2.2, 2.9, -0.5, 0.5, 1.5, 2.25, sk, Vector3(0.8, 0.9, 0.12))
	_cross(rt, T, Vector3(-1.0, 0.0, 2.27), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.42, UP)
	L.cylz(rt, T, 0.9, 0.0, 2.25, 2.85, 0.16, L.rp(U.STEEL_D), 8)
	L.cylz(rt, T, 0.9, 0.0, 2.4, 2.5, 0.38, L.rp(U.DARK), 10)
	for k in 4:
		var an := 0.4 + TAU * k / 4.0
		L.rod(rt, T, Vector3(0.9 + cos(an) * 0.34, sin(an) * 0.34, 2.5), Vector3(0.9 + cos(an) * 0.28, sin(an) * 0.28, 2.82), 0.03, L.rp(U.STEEL), 3)
	L.cylz(rt, T, 0.9, 0.0, 2.82, 2.98, 0.52, L.rp(U.STEEL_D), 10)
	K.hdisc(rt, T, Vector3(0.9, 0, 2.92), 8.2, 4, float(a.get("rot", 0.3)))
	L.cylz(rt, T, 0.9, 0.0, 2.98, 3.1, 0.3, L.rp(U.DARK), 8, {}, 0.12)
	# tail: swept pylon (team colour), stabilator, tail rotor on the right, tail wheel
	var tl := M.part(S, 1.3)
	M.prism(tl, T, [Vector3(-7.3, 0.1, 1.4), Vector3(-9.0, 0.1, 4.3), Vector3(-9.8, 0.1, 4.3), Vector3(-8.8, 0.1, 1.05)], Vector3(0, -0.2, 0), sk)
	for s: float in [-1.0, 1.0]:
		M.dpoly(tl, T, [Vector3(-7.9, s * 0.12, 1.9), Vector3(-9.1, s * 0.12, 4.0), Vector3(-9.6, s * 0.12, 4.0), Vector3(-8.9, s * 0.12, 1.9)], U.TEAMG, Vector3(0, s, 0), true)
		M.dline(tl, T, Vector3(-8.85, s * 0.12, 1.2), Vector3(-9.7, s * 0.12, 4.2), U.DARK, Vector3(0, s, 0))
		K.slab(tl, T, [Vector3(-8.2, s * 0.1, 1.2), Vector3(-8.5, s * 2.2, 1.2), Vector3(-9.5, s * 2.2, 1.2), Vector3(-9.5, s * 0.1, 1.2)], 0.12, sk)
		M.dline(tl, T, Vector3(-8.9, s * 0.2, 1.22), Vector3(-9.0, s * 2.15, 1.22), U.SEAM, UP)
		U._rivets(tl, T, Vector3(-8.7, s * 0.2, 1.22), Vector3(-8.8, s * 2.15, 1.22), 7, UP)
	L.cylr(tl, T, -9.2, 3.5, 0.14, 0.45, 0.12, L.rp(U.STEEL_D), 6)
	var td: Array = []
	for i in 16:
		td.append(Vector3(-9.2 + cos(TAU * i / 16.0) * 1.65, 0.47, 3.5 + sin(TAU * i / 16.0) * 1.65))
	P.disc(tl, T, td, K.ROT)
	for k in 4:
		var an := 0.3 + P.ph(4) + TAU * k / 4.0
		P.bl(tl, T, Vector3(-9.2, 0.47, 3.5), Vector3(-9.2 + cos(an) * 1.6, 0.47, 3.5 + sin(an) * 1.6), K.BLUR)
	M.dpx(tl, T, Vector3(-9.8, 0.0, 4.35), U.RED, UP)
	L.rod(tl, T, Vector3(-5.6, 0.0, 0.6), Vector3(-5.9, 0.0, -0.9), 0.05, L.rp(U.STEEL_D), 4)
	L.cylr(tl, T, -5.95, -1.05, -0.1, 0.1, 0.22, L.rp(U.RUBBER), 8, {"edge": false})
	# nose and roof fittings: sensor ball, wire cutters, antennas, beacon, pitot probes
	var ns := M.part(S, 1.2)
	L.cylz(ns, T, 7.3, 0.0, -1.0, -0.55, 0.28, dk, 8)
	M.dpx(ns, T, Vector3(7.56, 0.05, -0.8), U.GL_SKY, Vector3(1, 0, 0))
	L.beam(ns, T, Vector3(5.9, 0.0, 1.2), Vector3(6.2, 0.0, 1.65), 0.04, 0.18, L.rp(U.DARK))
	L.beam(ns, T, Vector3(5.6, 0.0, -0.95), Vector3(5.9, 0.0, -1.4), 0.04, 0.18, L.rp(U.DARK))
	L.beam(ns, T, Vector3(-4.6, 0.0, 1.5), Vector3(-4.8, 0.0, 1.95), 0.04, 0.22, L.rp(U.DARK))
	L.beam(ns, T, Vector3(-0.4, 0.0, -0.95), Vector3(-0.6, 0.0, -1.4), 0.04, 0.22, L.rp(U.DARK))
	M.dpx(ns, T, Vector3(-2.6, 0.0, 1.6), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		L.rod(ns, T, Vector3(6.6, s * 0.5, 0.75), Vector3(7.1, s * 0.5, 0.78), 0.02, L.rp(U.STEEL), 3)


# ====================================================================== VTOL DROPSHIP
## Tiltrotor troop carrier after the MV-22: boxy cabin with rear ramp, sponsons, high wing with a centre saddle,
## tilting nacelles at the tips (drawn in the hover), three-blade proprotors, twin-fin tail.
const VT := [[8.7, 0.3, -0.4, 0.3], [7.7, 0.85, -0.15, 0.8], [6.3, 1.15, 0.1, 1.15], [4.7, 1.22, 0.2, 1.3], [-3.3, 1.22, 0.2, 1.3],
	[-6.6, 1.0, 0.95, 0.8], [-8.7, 0.5, 1.5, 0.4]]
const VW := 7.1     # nacelle centre line, metres out


static func _vt_wing(s: float) -> Array:
	return [Vector3(2.7, 0, 1.95), Vector3(2.3, s * (VW - 0.5), 2.1), Vector3(0.45, s * (VW - 0.5), 2.1), Vector3(-0.1, 0, 1.95)]


static func vtol(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	K.body(pt, T, VT, sk, 8, 1)
	K.body(pt, T, VT, L.rp(U.DARK), 8, 0, 1)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.4, 3.6, minf(s * 0.9, s * 1.85), maxf(s * 0.9, s * 1.85), -1.3, -0.25, sk, Vector3(1.0, 1.2, 0.3))   # sponson
	L.bx(pt, T, -0.9, 3.4, -1.35, 1.35, 1.35, 2.0, sk, Vector3(0.7, 0.7, 0.25))                                            # wing saddle
	var wg := M.part(S, 1.1)
	for s: float in [-1.0, 1.0]:
		K.slab(wg, T, _vt_wing(s), 0.4, sk)
		K.slab(wg, T, [Vector3(-6.9, 0, 2.0), Vector3(-7.0, s * 2.9, 2.0), Vector3(-8.7, s * 2.9, 2.0), Vector3(-8.8, 0, 2.0)], 0.2, sk)
		M.prism(wg, T, [Vector3(-6.7, s * 2.9, 1.2), Vector3(-7.6, s * 2.9, 4.4), Vector3(-9.0, s * 2.9, 4.4), Vector3(-9.2, s * 2.9, 1.2)], Vector3(0, s * -0.16, 0), sk)
	var ref := Vector3(5.6, 0, 0.2)
	for d: Array in [[22.5, 67.5], [112.5, 157.5], [67.5, 112.5]]:
		var q := [K.sv(VT, 2, d[1]).lerp(K.sv(VT, 1, d[1]), 0.08), K.sv(VT, 2, d[0]).lerp(K.sv(VT, 1, d[0]), 0.08), K.sv(VT, 1, d[0]).lerp(K.sv(VT, 2, d[0]), 0.12),
			K.sv(VT, 1, d[1]).lerp(K.sv(VT, 2, d[1]), 0.12)]
		var n := U._pane(pt, T, q, ref, d[0] != 67.5)
		if d[0] != 67.5:
			_helmet(pt, T, q, n)
	for d: Array in [[-22.5, 22.5], [157.5, 202.5]]:
		U._pane(pt, T, [K.sv(VT, 2, d[1]).lerp(K.sv(VT, 1, d[1]), 0.2), K.sv(VT, 2, d[0]).lerp(K.sv(VT, 1, d[0]), 0.2), K.sv(VT, 1, d[0]).lerp(K.sv(VT, 2, d[0]), 0.15),
			K.sv(VT, 1, d[1]).lerp(K.sv(VT, 2, d[1]), 0.15)], ref, false)
	for d: Array in [[22.5, 67.5], [112.5, 157.5], [-22.5, 22.5], [157.5, 202.5]]:
		var k0 := 0.35 if absf(float(d[0]) - 90.0) < 80.0 and d[0] != -22.5 else 0.45
		U._pane(pt, T, [K.sv(VT, 3, d[1]).lerp(K.sv(VT, 2, d[1]), k0), K.sv(VT, 3, d[0]).lerp(K.sv(VT, 2, d[0]), k0), K.sv(VT, 2, d[0]).lerp(K.sv(VT, 3, d[0]), 0.1),
			K.sv(VT, 2, d[1]).lerp(K.sv(VT, 3, d[1]), 0.1)], ref, false)
	K.skin(pt, T, VT, [4.7, 3.5, 2.3, 1.1, -0.1, -1.3, -2.5, -3.3, -4.6, -5.8, -7.0], [-32.0], 4.6, -8.2, -55.0, 62.0)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		for fx: float in [3.0, 0.4, -2.0]:
			K.porthole(pt, T, VT, fx, 18.0, s, 0.22)
		if s > 0.0:   # crew door on the right, upper half glazed
			U._rect(pt, T, [Vector3(4.5, 1.16, 1.15), Vector3(3.6, 1.16, 1.15), Vector3(3.6, 1.16, -0.8), Vector3(4.5, 1.16, -0.8)], U.DARK, nl)
			M.dline(pt, T, Vector3(4.5, 1.17, 0.2), Vector3(3.6, 1.17, 0.2), U.DARK, nl)
			M.dline(pt, T, Vector3(3.45, 1.18, -0.1), Vector3(3.45, 1.18, 0.4), U.HAZ, nl)
		# sponson: gear doors, fuel cap, landing light, formation strip
		for fx: float in [-1.6, 0.0, 1.6]:
			M.dline(pt, T, Vector3(fx, s * 1.8, -0.3), Vector3(fx, s * 1.87, -1.25), U.SEAM, Vector3(0, s, 0.2))
		U._rivets(pt, T, Vector3(-2.6, s * 1.82, -0.55), Vector3(2.8, s * 1.82, -0.55), 14, Vector3(0, s, 0.2))
		M.dpoly(pt, T, [Vector3(2.2, s * 1.87, -0.75), Vector3(2.5, s * 1.87, -0.75), Vector3(2.5, s * 1.87, -0.5), Vector3(2.2, s * 1.87, -0.5)], U.HAZ, Vector3(0, s, 0.2))
		M.dpx(pt, T, Vector3(3.3, s * 1.5, -0.8), U.HOT, Vector3(1, s * 0.3, 0))
		for i in 4:   # unit number, formation strip, ramp hinge
			M.dline(pt, T, K.sp(VT, -4.4 - i * 0.22, 5.0, s, 0.05), K.sp(VT, -4.4 - i * 0.22, 20.0, s, 0.05), U.STENCIL, K.sn(12.0, s))
		M.dline(pt, T, K.sp(VT, 2.4, 40.0, s, 0.05), K.sp(VT, 1.4, 40.0, s, 0.05), U.FORM, K.sn(40.0, s))
		M.dline(pt, T, K.sp(VT, -3.3, -50.0, s), K.sp(VT, -6.6, -55.0, s), U.DARK, K.sn(-52.0, s))
		M.dline(pt, T, K.sp(VT, -6.6, -55.0, s), K.sp(VT, -8.4, -40.0, s), U.DARK, K.sn(-52.0, s))
		# wing: flaperons, spars, de-ice boot, walk lines, conversion-spindle ring, team mark at the saddle
		var q := _vt_wing(s)
		K.wing_detail(pt, T, q, 5, 0.7, [0.2, 0.6, 0.97])
		M.dpoly(pt, T, [K.sq(q, 0.19, 0.12), K.sq(q, 0.3, 0.12), K.sq(q, 0.3, 0.66), K.sq(q, 0.19, 0.66)], U.TEAMG, UP, true)
		M.dline(pt, T, K.sq(q, 0.55, 0.45), K.sq(q, 0.7, 0.45), U.FORM, UP)
		# tail: fin team colour, rudder, tailplane elevator, tip light
		for sd: float in [-1.0, 1.0]:
			var yy := s * 2.9 + (0.02 if sd * s > 0.0 else -0.18) * s
			var nf := Vector3(0, sd * s, 0)
			M.dpoly(pt, T, [Vector3(-7.3, yy, 1.9), Vector3(-7.85, yy, 4.1), Vector3(-8.5, yy, 4.1), Vector3(-8.6, yy, 1.9)], U.TEAMG, nf, true)
			M.dline(pt, T, Vector3(-8.7, yy, 1.3), Vector3(-8.6, yy, 4.3), U.DARK, nf)
			M.dline(pt, T, Vector3(-6.85, yy, 1.3), Vector3(-7.7, yy, 4.35), U.BOOT, nf)
			U._rivets(pt, T, Vector3(-7.2, yy, 1.5), Vector3(-8.6, yy, 1.5), 6, nf)
		M.dline(pt, T, Vector3(-8.2, s * 0.2, 2.02), Vector3(-8.2, s * 2.8, 2.02), U.DARK, UP)
		U._rivets(pt, T, Vector3(-7.5, s * 0.2, 2.02), Vector3(-7.5, s * 2.8, 2.02), 9, UP)
		M.dpx(pt, T, Vector3(-9.0, s * 2.9, 4.42), U.RED if s < 0.0 else U.GREEN, UP)
		_vt_nacelle(S, T, a, s)
	# saddle top: seams, intake louvres, antennas, beacon; nose: refuel probe, sensor ball, chin gun
	var tz := 2.02
	U._rect(pt, T, [Vector3(2.6, -0.9, tz), Vector3(-0.4, -0.9, tz), Vector3(-0.4, 0.9, tz), Vector3(2.6, 0.9, tz)], U.SEAM, UP)
	for i in 6:
		M.dline(pt, T, Vector3(0.0 + i * 0.14, -0.6, tz), Vector3(0.0 + i * 0.14, 0.6, tz), U.HOLE, UP)
	M.dpx(pt, T, Vector3(1.8, 0.0, tz + 0.02), U.RED, UP)
	L.beam(pt, T, K.top(VT, 4.0), K.top(VT, 3.8) + Vector3(0, 0, 0.45), 0.05, 0.25, L.rp(U.DARK))
	L.beam(pt, T, K.top(VT, -2.4), K.top(VT, -2.6) + Vector3(0, 0, 0.45), 0.05, 0.25, L.rp(U.DARK))
	L.beam(pt, T, Vector3(1.0, 0.0, -1.1), Vector3(0.8, 0.0, -1.55), 0.05, 0.25, L.rp(U.DARK))
	var ns := M.part(S, 1.2)
	L.rod(ns, T, Vector3(7.6, 0.75, -0.5), Vector3(10.2, 0.8, -0.55), 0.045, L.rp(U.STEEL_D), 5)
	L.rod(ns, T, Vector3(10.2, 0.8, -0.55), Vector3(10.5, 0.8, -0.55), 0.07, L.rp(U.STEEL), 5)
	L.cylz(ns, T, 7.5, -0.2, -1.15, -0.7, 0.3, dk, 8)
	M.dpx(ns, T, Vector3(7.78, -0.15, -0.95), U.GL_SKY, Vector3(1, 0, 0))
	L.bx(ns, T, 5.0, 5.7, -0.22, 0.22, -1.3, -0.95, dk)
	L.rod(ns, T, Vector3(5.5, 0.0, -1.22), Vector3(7.0, 0.0, -1.3), 0.045, L.rp(U.DARK), 5)
	for s: float in [-1.0, 1.0]:
		L.rod(ns, T, Vector3(7.5, s * 0.55, 0.5), Vector3(8.0, s * 0.55, 0.52), 0.02, L.rp(U.STEEL), 3)
		L.bx(ns, T, -5.6, -4.9, minf(s * 1.05, s * 1.3), maxf(s * 1.05, s * 1.3), 0.3, 0.65, dk)
		for i in 3:
			M.dpx(ns, T, Vector3(-5.5 + i * 0.22, s * 1.32, 0.48), U.HOLE, Vector3(0, s, 0))


static func _vt_nacelle(S: Array, T: Dictionary, a: Dictionary, s: float) -> void:
	var pt := M.part(S, 1.4)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var y := s * VW
	var f0 := 1.35
	L.cylz(pt, T, f0, y, 0.3, 3.3, 0.66, sk, 12)                         # nacelle, upright for the hover
	L.cylz(pt, T, f0, y, -0.1, 0.3, 0.4, L.rp(U.DARK), 10, {}, 0.6)       # exhaust
	L.cylz(pt, T, f0, y, 3.3, 3.55, 0.66, dk, 12, {}, 0.5)
	L.cylz(pt, T, f0, y, 3.55, 4.3, 0.42, L.rp(U.DARK), 10, {}, 0.06)     # spinner
	L.cylr(pt, T, f0, 2.0, y - s * 0.75, y - s * 0.4, 0.5, L.rp(U.STEEL_D), 10)   # conversion spindle collar
	for z: float in [1.0, 1.9, 2.8]:
		for i in 12:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			M.dline(pt, T, Vector3(f0 + cos(a0) * 0.68, y + sin(a0) * 0.68, z), Vector3(f0 + cos(a1) * 0.68, y + sin(a1) * 0.68, z), U.SEAM,
				Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0))
	M.dpoly(pt, T, [Vector3(f0 + 0.68, y - 0.3, 2.2), Vector3(f0 + 0.68, y + 0.3, 2.2), Vector3(f0 + 0.68, y + 0.3, 2.9), Vector3(f0 + 0.68, y - 0.3, 2.9)], U.HOLE, Vector3(1, 0, 0))   # intake
	for i in 4:
		M.dline(pt, T, Vector3(f0 + 0.69, y - 0.28, 2.3 + i * 0.16), Vector3(f0 + 0.69, y + 0.28, 2.3 + i * 0.16), U.STEEL_D, Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(f0, y + s * 0.69, 0.5), Vector3(f0, y + s * 0.69, 1.4), U.STAIN, Vector3(0, s, 0))
	M.dpoly(pt, T, [Vector3(f0 - 0.2, y + s * 0.69, 3.0), Vector3(f0 + 0.2, y + s * 0.69, 3.0), Vector3(f0 + 0.2, y + s * 0.69, 3.2), Vector3(f0 - 0.2, y + s * 0.69, 3.2)], U.RED, Vector3(0, s, 0))
	M.dpx(pt, T, Vector3(f0, y + s * 0.7, 1.9), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
	var rt := M.part(S, 1.6)
	K.hdisc(rt, T, Vector3(f0, y, 3.75), 5.8, 3, float(a.get("rot", 0.3)) + (0.5 if s > 0.0 else 0.0))


# ====================================================================== INTERCEPTOR
## Single-seat air-superiority fighter after the F-22: chined nose, caret intakes, diamond wing, canted twin fins,
## flat thrust-vectoring nozzles, weapon-bay doors with saw-tooth edges, missiles on the wingtip rails.
const IN := [[9.5, 0.05, 0.0, 0.05], [8.2, 0.52, 0.0, 0.3], [6.6, 0.95, 0.05, 0.48], [4.4, 1.25, 0.05, 0.55]]
const ICAN := [[7.5, 0.08, 0.42, 0.08], [6.8, 0.4, 0.62, 0.36], [5.7, 0.5, 0.76, 0.46], [4.5, 0.3, 0.6, 0.22]]


static func _in_wing(s: float) -> Array:
	return [Vector3(2.8, s * 1.65, 0.35), Vector3(-3.0, s * 6.6, 0.3), Vector3(-4.2, s * 6.6, 0.3), Vector3(-5.7, s * 1.65, 0.35)]


static func _saw(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, d: Vector3, n: int, col: Color, nl: Vector3) -> void:
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, (i + 0.5) / n) + d
		var p2 := a.lerp(b, (i + 1.0) / n)
		M.dline(pt, T, p0, p1, col, nl)
		M.dline(pt, T, p1, p2, col, nl)


static func interceptor(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	K.body(pt, T, IN, sk, 8, 1)
	K.body(pt, T, IN, dk, 8, 0, 1)
	L.bx(pt, T, -6.6, 4.5, -1.65, 1.65, -0.65, 0.45, sk, Vector3(1.3, 0.4, 0.3))
	L.bx(pt, T, -4.6, 3.6, -0.7, 0.7, 0.4, 0.78, sk, Vector3(1.8, 2.6, 0.3))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 2.9, 4.9, minf(s * 1.0, s * 1.75), maxf(s * 1.0, s * 1.75), -0.65, 0.4, sk)   # caret intake
		M.dpoly(pt, T, [Vector3(4.92, s * 1.08, -0.58), Vector3(4.6, s * 1.7, -0.58), Vector3(4.6, s * 1.7, 0.32), Vector3(4.92, s * 1.08, 0.32)], U.HOLE, Vector3(1, s * 0.4, 0))
		M.dline(pt, T, Vector3(4.93, s * 1.08, 0.34), Vector3(4.6, s * 1.72, 0.34), U.STEEL, Vector3(1, s * 0.4, 0))
	var wg := M.part(S, 1.1)
	for s: float in [-1.0, 1.0]:
		K.slab(wg, T, _in_wing(s), 0.2, sk)
		K.slab(wg, T, [Vector3(-5.3, s * 1.7, 0.2), Vector3(-7.3, s * 4.4, 0.2), Vector3(-8.5, s * 4.4, 0.2), Vector3(-8.2, s * 1.7, 0.2)], 0.14, sk)
		M.prism(wg, T, [Vector3(-3.7, s * 1.35, 0.42), Vector3(-6.2, s * 2.5, 3.0), Vector3(-7.4, s * 2.5, 3.0), Vector3(-7.4, s * 1.35, 0.42)], Vector3(0, s * -0.14, 0.05), sk)   # canted fin
	var ab := float(a.get("burn", 1.0))
	for s: float in [-1.0, 1.0]:   # flat thrust-vectoring nozzles with saw-tooth lips
		var en := M.part(S, 1.2)
		L.bx(en, T, -8.1, -6.5, minf(s * 0.22, s * 1.38), maxf(s * 0.22, s * 1.38), -0.42, 0.36, L.rp(U.STEEL_D), Vector3(0.0, 0.0, 0.0))
		M.dpoly(en, T, [Vector3(-8.12, s * 0.3, -0.32), Vector3(-8.12, s * 1.3, -0.32), Vector3(-8.12, s * 1.3, 0.26), Vector3(-8.12, s * 0.3, 0.26)], U.HOLE, Vector3(-1, 0, 0))
		_saw(en, T, Vector3(-8.1, s * 0.25, 0.38), Vector3(-8.1, s * 1.35, 0.38), Vector3(0.3, 0, 0), 3, U.HOLE, UP)
		for fx: float in [-7.0, -7.5]:
			M.dline(en, T, Vector3(fx, s * 0.25, 0.38), Vector3(fx, s * 1.35, 0.38), U.DARK, UP)
		if ab > 0.0:
			var fl := M.part(S, 1.25)
			L.bx(fl, T, -9.5, -8.1, minf(s * 0.4, s * 1.2), maxf(s * 0.4, s * 1.2), -0.22, 0.16, [K.FLAME, K.FLAME, K.FLAME, K.FLAME, K.FLAME], Vector3(0.0, 1.2, 0.3), {"edge": false})
			L.bx(fl, T, -8.8, -8.1, minf(s * 0.55, s * 1.05), maxf(s * 0.55, s * 1.05), -0.12, 0.08, [K.FLAME_C, K.FLAME_C, K.FLAME_C, K.FLAME_C, K.FLAME_C], Vector3(0.0, 0.6, 0.2), {"edge": false})
	# canopy: frameless single-piece bubble with a gold tint, pilot inside
	var cn := M.part(S, 1.4)
	var secs: Array = []
	for e: Array in ICAN:
		secs.append([float(e[0]), V._ell(float(e[1]), float(e[2]), float(e[3]), 8)])
	M.loft(cn, T, secs, L.rp(U.GL_MID), {"glass": true})
	for s: float in [-1.0, 1.0]:
		var prev := K.sp(ICAN, 7.4, -10.0, s, 0.02)
		for i in 8:
			var nx := K.sp(ICAN, lerpf(7.4, 4.6, (i + 1) / 8.0), -10.0, s, 0.02)
			M.dline(cn, T, prev, nx, U.FRAME, K.sn(0.0, s))
			prev = nx
		M.dline(cn, T, K.sp(ICAN, 6.6, 55.0, s, 0.03), K.sp(ICAN, 5.6, 60.0, s, 0.03), GOLD, K.sn(55.0, s))
		M.dline(cn, T, K.sp(ICAN, 5.3, 40.0, s, 0.03), K.sp(ICAN, 4.9, 44.0, s, 0.03), U.GL_GLARE, K.sn(45.0, s))
	var h := K.top(ICAN, 5.7) + Vector3(0, 0, -0.02)
	var hp: Array = []
	for j in 8:
		hp.append(h + Vector3(cos(TAU * j / 8.0) * 0.2, sin(TAU * j / 8.0) * 0.18, 0))
	M.dpoly(cn, T, hp, Color8(30, 36, 40), UP)
	M.dpx(cn, T, h + Vector3(0.1, 0.03, 0.01), Color8(150, 120, 60), UP)
	# detail
	var dt := M.part(S, 1.05)
	var z := 0.47
	for s: float in [-1.0, 1.0]:
		# chine line, radome saw-tooth joint, nose panel seams
		var prev := K.sp(IN, 9.2, 0.0, s, 0.02)
		for i in 8:
			var nx := K.sp(IN, lerpf(9.2, 4.6, (i + 1) / 8.0), 0.0, s, 0.02)
			M.dline(dt, T, prev, nx, U.SEAM, K.sn(20.0, s))
			prev = nx
		_saw(dt, T, K.sp(IN, 8.2, 10.0, s, 0.03), K.sp(IN, 8.2, 85.0, s, 0.03), Vector3(-0.25, 0, 0), 3, U.SEAM, K.sn(45.0, s))
		M.dline(dt, T, K.sp(IN, 6.6, 10.0, s, 0.03), K.sp(IN, 6.6, 80.0, s, 0.03), U.SEAM, K.sn(45.0, s))
		U._rivets(dt, T, K.sp(IN, 6.5, 12.0, s, 0.03), K.sp(IN, 6.5, 78.0, s, 0.03), 5, K.sn(45.0, s))
		# top: saw-tooth access panels, gun door (right), vents, formation strips
		_saw(dt, T, Vector3(2.4, s * 0.8, z), Vector3(2.4, s * 1.6, z), Vector3(-0.2, 0, 0), 3, U.SEAM, UP)
		_saw(dt, T, Vector3(-0.2, s * 0.8, z), Vector3(-0.2, s * 1.6, z), Vector3(-0.2, 0, 0), 3, U.SEAM, UP)
		_saw(dt, T, Vector3(-3.0, s * 0.8, z), Vector3(-3.0, s * 1.6, z), Vector3(-0.2, 0, 0), 3, U.SEAM, UP)
		M.dline(dt, T, Vector3(4.4, s * 0.85, z), Vector3(-6.0, s * 0.85, z), U.SEAM, UP)
		U._rivets(dt, T, Vector3(4.2, s * 0.92, z), Vector3(-5.8, s * 0.92, z), 26, UP)
		for i in 4:
			M.dline(dt, T, Vector3(-4.6 - i * 0.14, s * 1.0, z), Vector3(-4.6 - i * 0.14, s * 1.5, z), U.HOLE, UP)
		M.dline(dt, T, Vector3(3.8, s * 1.3, z), Vector3(3.0, s * 1.3, z), U.FORM, UP)
		if s > 0.0:
			U._rect(dt, T, [Vector3(2.0, 1.05, z), Vector3(1.2, 1.05, z), Vector3(1.2, 1.4, z), Vector3(2.0, 1.4, z)], U.DARK, UP)
			M.dline(dt, T, Vector3(1.2, 1.2, z), Vector3(0.6, 1.2, z), U.STAIN, UP)
		# side weapon-bay door on the intake flank, intake danger mark, number
		var nf := Vector3(0, s, 0)
		U._rect(dt, T, [Vector3(2.6, s * 1.67, 0.25), Vector3(0.2, s * 1.67, 0.25), Vector3(0.2, s * 1.67, -0.45), Vector3(2.6, s * 1.67, -0.45)], U.SEAM, nf)
		_saw(dt, T, Vector3(2.6, s * 1.67, 0.25), Vector3(2.6, s * 1.67, -0.45), Vector3(0.18, 0, 0), 2, U.SEAM, nf)
		M.dpoly(dt, T, [Vector3(4.1, s * 1.77, -0.2), Vector3(4.45, s * 1.77, -0.2), Vector3(4.28, s * 1.77, 0.12)], U.RED, nf)
		for i in 3:
			M.dline(dt, T, Vector3(3.6 - i * 0.2, s * 1.77, -0.25), Vector3(3.6 - i * 0.2, s * 1.77, 0.05), U.STENCIL, nf)
		# wing: flaperon and aileron, leading-edge flap, rivets, team tip, wingtip rail and missile
		var q := _in_wing(s)
		K.wing_detail(dt, T, q, 4, 0.74, [0.06, 0.55, 0.96], false)
		M.dline(dt, T, K.sq(q, 0.04, 0.12), K.sq(q, 0.97, 0.12), U.SEAM, UP)
		M.dpoly(dt, T, [K.sq(q, 0.84, 0.14), K.sq(q, 0.985, 0.14), K.sq(q, 0.985, 0.9), K.sq(q, 0.84, 0.9)], U.TEAMG, UP, true)
		M.dline(dt, T, K.sq(q, 0.4, 0.42), K.sq(q, 0.58, 0.42), U.FORM, UP)
		L.cylf(dt, T, -4.6, -2.2, 0.07, 0.24, L.rp(K.MISSILE), 6, {}, -1.0, s * 6.72)
		L.cylf(dt, T, -2.2, -1.9, 0.07, 0.24, L.rp(U.DARK), 6, {}, 0.02, s * 6.72)
		M.dpx(dt, T, Vector3(-3.0, s * 6.8, 0.33), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		var tq := [Vector3(-5.3, s * 1.7, 0.2), Vector3(-7.3, s * 4.4, 0.2), Vector3(-8.5, s * 4.4, 0.2), Vector3(-8.2, s * 1.7, 0.2)]
		M.dline(dt, T, K.sq(tq, 0.05, 0.4), K.sq(tq, 0.95, 0.4), U.SEAM, UP)
		U._rivets(dt, T, K.sq(tq, 0.05, 0.47), K.sq(tq, 0.95, 0.47), 8, UP)
		# canted fins: team colour both faces, rudder, formation strip
		for sd: float in [-1.0, 1.0]:
			var off := Vector3(0, s * (0.03 if sd > 0.0 else -0.17), 0.0 if sd > 0.0 else 0.05)
			var nl := Vector3(0, sd * s, 0.35 * sd)
			var fp := func(fx: float, t: float) -> Vector3: return Vector3(fx, s * lerpf(1.35, 2.5, t), lerpf(0.42, 3.0, t)) + off
			M.dpoly(dt, T, [fp.call(-4.9, 0.3), fp.call(-6.2, 0.92), fp.call(-6.9, 0.92), fp.call(-6.9, 0.3)], U.TEAMG, nl, true)
			M.dline(dt, T, fp.call(-7.0, 0.05), fp.call(-7.0, 0.97), U.DARK, nl)
			M.dline(dt, T, fp.call(-4.6, 0.14), fp.call(-5.6, 0.14), U.FORM, nl)
	U._rect(dt, T, [Vector3(1.4, -0.45, 0.8), Vector3(-1.2, -0.4, 0.8), Vector3(-1.2, 0.4, 0.8), Vector3(1.4, 0.45, 0.8)], U.SEAM, UP)   # refuel door on the spine
	M.dline(dt, T, Vector3(1.3, 0.0, 0.8), Vector3(-1.1, 0.0, 0.8), U.SEAM, UP)
	M.dpx(dt, T, Vector3(-2.4, 0.0, 0.8), U.RED, UP)
	L.rod(dt, T, Vector3(9.5, 0.0, 0.0), Vector3(9.9, 0.0, 0.0), 0.02, L.rp(U.STEEL), 3)


# ====================================================================== EW RELAY DRONE
## Small electronic-warfare relay drone: tandem (box) wing joined by tip plates, pusher prop, sensor ball under the
## nose, and the emitter mast with its dome and dipoles on top (the purple light of the current sprite).
const EW := [[1.7, 0.05, 0.0, 0.05], [1.3, 0.22, 0.0, 0.2], [0.2, 0.3, 0.0, 0.27], [-1.0, 0.22, 0.02, 0.2], [-1.5, 0.1, 0.05, 0.1]]


static func ew_drone(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	K.body(pt, T, EW, sk, 8, 1)
	K.body(pt, T, EW, L.rp(U.DARK), 8, 0, 1)
	var fw := [Vector3(1.0, 0, 0.1), Vector3(0.85, 2.15, 0.16), Vector3(0.45, 2.15, 0.16), Vector3(0.4, 0, 0.1)]
	for s: float in [-1.0, 1.0]:
		var q := [Vector3(1.0, 0, 0.1), Vector3(0.85, s * 2.15, 0.16), Vector3(0.45, s * 2.15, 0.16), Vector3(0.4, 0, 0.1)]
		var r := [Vector3(-0.85, 0, 0.62), Vector3(-0.9, s * 2.15, 0.56), Vector3(-1.3, s * 2.15, 0.56), Vector3(-1.4, 0, 0.62)]
		K.slab(pt, T, q, 0.06, sk)
		K.slab(pt, T, r, 0.06, sk)
		# tip plate joining the two wings, in the team colour
		M.prism(pt, T, [Vector3(0.9, s * 2.15, 0.08), Vector3(0.4, s * 2.15, 0.08), Vector3(-1.35, s * 2.15, 0.6), Vector3(-0.85, s * 2.15, 0.6)], Vector3(0, s * -0.05, 0), sk)
		for sd: float in [-1.0, 1.0]:
			M.dpoly(pt, T, [Vector3(0.6, s * 2.15 + sd * 0.02 - (0.05 * s if sd * s < 0.0 else 0.0), 0.18), Vector3(0.3, s * 2.15 + sd * 0.02 - (0.05 * s if sd * s < 0.0 else 0.0), 0.2),
				Vector3(-1.1, s * 2.15 + sd * 0.02 - (0.05 * s if sd * s < 0.0 else 0.0), 0.56), Vector3(-0.8, s * 2.15 + sd * 0.02 - (0.05 * s if sd * s < 0.0 else 0.0), 0.54)],
				U.TEAMG, Vector3(0, sd, 0), true)
		for w: Array in [q, r]:   # spar line, rivets, aileron, antenna blades under each wing
			M.dline(pt, T, K.sq(w, 0.06, 0.35), K.sq(w, 0.96, 0.35), U.SEAM, UP)
			U._rivets(pt, T, K.sq(w, 0.06, 0.45), K.sq(w, 0.96, 0.45), 10, UP)
			M.dline(pt, T, K.sq(w, 0.5, 0.72), K.sq(w, 0.94, 0.72), U.DARK, UP)
			M.dline(pt, T, K.sq(w, 0.5, 0.72), K.sq(w, 0.5, 1.0), U.DARK, UP)
			for i in 3:
				var b := K.sq(w, 0.3 + i * 0.22, 0.5) + Vector3(0, 0, -0.08)
				L.beam(pt, T, b, b + Vector3(-0.05, 0, -0.2), 0.02, 0.1, L.rp(U.DARK))
		M.dpx(pt, T, Vector3(0.7, s * 2.2, 0.14), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		M.dline(pt, T, K.sp(EW, 1.0, 10.0, s, 0.02), K.sp(EW, -0.9, 10.0, s, 0.02), U.SEAM, K.sn(10.0, s))
		U._hatch(pt, T, [K.sp(EW, 0.6, 30.0, s, 0.02), K.sp(EW, 0.0, 30.0, s, 0.02), K.sp(EW, 0.0, -20.0, s, 0.02), K.sp(EW, 0.6, -20.0, s, 0.02)], K.sn(5.0, s))
		# landing skid
		L.rod(pt, T, Vector3(0.5, s * 0.2, -0.2), Vector3(0.55, s * 0.4, -0.5), 0.02, L.rp(U.STEEL_D), 3)
		L.rod(pt, T, Vector3(-0.5, s * 0.2, -0.15), Vector3(-0.55, s * 0.4, -0.5), 0.02, L.rp(U.STEEL_D), 3)
		L.rod(pt, T, Vector3(0.75, s * 0.4, -0.5), Vector3(-0.75, s * 0.4, -0.5), 0.025, L.rp(U.STEEL_D), 3)
	# rear fin carrying the aft wing, pusher prop
	M.prism(pt, T, [Vector3(-0.6, 0.03, 0.2), Vector3(-0.9, 0.03, 0.6), Vector3(-1.4, 0.03, 0.6), Vector3(-1.45, 0.03, 0.12)], Vector3(0, -0.06, 0), sk)
	L.cylf(pt, T, -1.62, -1.5, 0.07, 0.05, L.rp(U.DARK), 6)
	var pd: Array = []
	for i in 14:
		pd.append(Vector3(-1.64, cos(TAU * i / 14.0) * 0.5, 0.05 + sin(TAU * i / 14.0) * 0.5))
	P.disc(pt, T, pd, K.ROT)
	for k in 3:
		var an := 0.4 + P.ph(3) + TAU * k / 3.0
		P.bl(pt, T, Vector3(-1.64, 0, 0.05), Vector3(-1.64, cos(an) * 0.48, 0.05 + sin(an) * 0.48), K.BLUR)
	# sensor ball, air-data probe, satcom bump, the emitter mast with dome, dipoles and status lamp
	var ns := M.part(S, 1.2)
	L.cylz(ns, T, 1.0, 0.0, -0.42, -0.18, 0.16, dk, 8)
	M.dpx(ns, T, Vector3(1.15, 0.03, -0.32), U.GL_SKY, Vector3(1, 0, 0))
	L.rod(ns, T, Vector3(1.7, 0.0, 0.0), Vector3(2.05, 0.0, 0.0), 0.012, L.rp(U.STEEL), 3)
	L.cylz(ns, T, 0.75, 0.0, 0.2, 0.3, 0.14, L.rp(U.PLATE), 8, {}, 0.08)
	L.cylz(ns, T, -0.05, 0.0, 0.25, 0.8, 0.05, L.rp(U.STEEL_D), 6)
	L.cylz(ns, T, -0.05, 0.0, 0.8, 0.92, 0.17, L.rp(EMIT_D), 8, {}, 0.2)
	L.cylz(ns, T, -0.05, 0.0, 0.92, 1.04, 0.2, L.rp(EMIT), 8, {}, 0.08)
	M.dpx(ns, T, Vector3(-0.05, 0.0, 1.06), Color8(236, 214, 255), UP)
	for k in 4:
		var an := PI * 0.25 + TAU * k / 4.0
		L.rod(ns, T, Vector3(-0.05, 0.0, 0.62), Vector3(-0.05 + cos(an) * 0.42, sin(an) * 0.42, 0.7), 0.012, L.rp(U.DARK), 3)
		M.dpx(ns, T, Vector3(-0.05 + cos(an) * 0.44, sin(an) * 0.44, 0.71), EMIT)
	M.dline(ns, T, K.top(EW, 0.5, 0.0), K.top(EW, -0.6, 0.0), U.SEAM, UP)
	M.dpoly(ns, T, [K.top(EW, 0.45, -0.1), K.top(EW, 0.2, -0.1), K.top(EW, 0.2, 0.1), K.top(EW, 0.45, 0.1)], U.TEAMG, UP, true)
