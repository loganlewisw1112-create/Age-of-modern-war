## Art upgrade pilots (2026-12-11): Airlift Transport and Main Battle Tank redrawn to the Anvil / Juggernaut standard.
## Same model library as tools/art/g13_anvil_dropship_model.gd. Scratch only: nothing here is in the repo.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const HULL := Color8(104, 112, 102)
const HULL_D := Color8(74, 80, 78)
const PLATE := Color8(118, 124, 114)
const BELLY := Color8(126, 132, 126)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const HOLE := Color8(24, 26, 26)
const SEAM := Color8(62, 68, 66)
const RIVET := Color8(134, 142, 130)
const HAZ := Color8(214, 168, 58)
const HOT := Color8(255, 226, 120)
const RED := Color8(196, 52, 48)
const GREEN := Color8(90, 200, 110)
const WHITE := Color8(226, 226, 216)
const STENCIL := Color8(206, 206, 194)
const FORM := Color8(150, 236, 170)
const STAIN := Color8(66, 70, 66)
const GLOW := Color8(128, 222, 255)
const BOOT := Color8(38, 40, 42)
const RUBBER := Color8(40, 40, 38)
const TAN := Color8(150, 132, 96)
const CANVAS := Color8(92, 96, 74)
const DIRT := Color8(112, 94, 66)
const TEAMG := Color8(152, 152, 152)
const GL_SKY := Color8(132, 172, 186)
const GL_MID := Color8(78, 122, 140)
const GL_DEEP := Color8(44, 72, 88)
const GL_GLARE := Color8(208, 232, 236)
const FRAME := Color8(36, 38, 40)
const DISC := Color(0.80, 0.84, 0.80, 0.22)
const BLUR := Color(0.16, 0.17, 0.16, 0.42)
const UP := Vector3(0, 0, 1)


static func _rivets(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	for i in n:
		M.dpx(pt, T, a.lerp(b, (i + 0.5) / n), RIVET, nl)


static func _rect(pt: Dictionary, T: Dictionary, c: Array, col: Color, nl: Vector3) -> void:
	for i in c.size():
		M.dline(pt, T, c[i], c[(i + 1) % c.size()], col, nl)


static func _hatch(pt: Dictionary, T: Dictionary, c: Array, nl: Vector3) -> void:
	_rect(pt, T, c, SEAM, nl)
	M.dpx(pt, T, (c[1] as Vector3).lerp(c[2], 0.5), RIVET, nl)


static func _pane(pt: Dictionary, T: Dictionary, q: Array, ref: Vector3, split := true) -> Vector3:
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	if n.dot(c - ref) < 0.0:
		n = -n
	var o := n * 0.02
	var fr: Array = []
	var gl: Array = []
	for v: Vector3 in q:
		fr.append(v + o)
		gl.append(c + (v - c) * 0.8 + o * 2.0)
	M.dpoly(pt, T, fr, FRAME, n)
	var m0: Vector3 = (gl[0] as Vector3).lerp(gl[3], 0.42)
	var m1: Vector3 = (gl[1] as Vector3).lerp(gl[2], 0.42)
	M.dpoly(pt, T, [gl[0], gl[1], m1, m0], GL_SKY, n)
	M.dpoly(pt, T, [m0, m1, gl[2], gl[3]], GL_DEEP, n)
	M.dline(pt, T, (gl[0] as Vector3).lerp(gl[1], 0.25) + o, m0.lerp(m1, 0.55) + o, GL_GLARE, n)
	if split:
		M.dline(pt, T, m0 + o, m1 + o, GL_MID, n)
	return n


# ====================================================================== AIRLIFT TRANSPORT
## Four-engine high-wing tactical airlifter after the C-130J: six-blade props, sponson main gear, upswept tail with a
## rear ramp, black radome, wraparound flight-deck glazing with lower windows, external tanks between the engines.
## Fuselage sections: [f, half width, centre z, half height]
const SEC := [[13.5, 0.30, -0.55, 0.30], [12.7, 0.95, -0.40, 0.90], [11.5, 1.70, -0.05, 1.50], [9.9, 2.10, 0.30, 1.95],
	[7.5, 2.15, 0.35, 2.05], [-4.0, 2.15, 0.35, 2.05], [-8.0, 1.85, 0.95, 1.55], [-12.0, 1.15, 1.80, 0.95], [-15.6, 0.40, 2.50, 0.38]]
const HALF := 20.2
const ENG := [5.0, 10.2]
const NS := 12


static func _sec(fx: float) -> Array:
	for i in SEC.size() - 1:
		var a: Array = SEC[i]
		var b: Array = SEC[i + 1]
		if fx <= float(a[0]) and fx >= float(b[0]):
			var t := (float(a[0]) - fx) / (float(a[0]) - float(b[0]))
			return [lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]
	return [SEC[4][1], SEC[4][2], SEC[4][3]]


## Point on the fuselage skin at f, angle deg (0 = side, 90 = top) on side s.
static func _fp(fx: float, deg: float, s: float, out := 0.03) -> Vector3:
	var e := _sec(fx)
	var an := deg_to_rad(deg)
	return Vector3(fx, s * cos(an) * (float(e[0]) + out), float(e[1]) + sin(an) * (float(e[2]) + out))


static func _fn(deg: float, s: float) -> Vector3:
	var an := deg_to_rad(deg)
	return Vector3(0, s * cos(an), sin(an))


## Exact vertex of section i (0..) at polygon angle deg (a multiple of 30 plus 15).
static func _sv(i: int, deg: float) -> Vector3:
	var e: Array = SEC[i]
	var an := deg_to_rad(deg)
	return Vector3(float(e[0]), cos(an) * float(e[1]), float(e[2]) + sin(an) * float(e[3]))


static func _le(y: float) -> float:
	return 4.4 - 1.0 * absf(y) / HALF


static func _te(y: float) -> float:
	return -0.9 + 1.6 * absf(y) / HALF


static func _wz(y: float) -> float:
	return 2.85 + 0.3 * absf(y) / HALF


## Point on the wing top: y across, c = chord fraction (0 leading edge, 1 trailing edge).
static func _wp(y: float, c: float) -> Vector3:
	return Vector3(lerpf(_le(y), _te(y), c), y, _wz(y) + 0.02)


static func airlift(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(HULL)
	var dk: Array = L.rp(HULL_D)
	var secs: Array = []
	for i in range(1, SEC.size()):
		var e: Array = SEC[i]
		secs.append([float(e[0]), V._ell(float(e[1]), float(e[2]), float(e[3]), NS)])
	M.loft(pt, T, secs, sk)
	M.loft(pt, T, [[13.5, V._ell(0.30, -0.55, 0.30, NS)], [12.7, V._ell(0.95, -0.40, 0.90, NS)]], L.rp(DARK))   # radome
	# main-gear sponsons and the wing centre fairing
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.4, 4.8, minf(s * 1.6, s * 2.72), maxf(s * 1.6, s * 2.72), -1.78, -0.45, sk, Vector3(1.3, 1.5, 0.3))
	L.bx(pt, T, -1.7, 5.2, -1.7, 1.7, 2.15, 2.95, sk, Vector3(0.9, 0.9, 0.35))
	# wings
	var wg := M.part(S, 1.1)
	for s: float in [-1.0, 1.0]:
		M.prism(wg, T, [Vector3(_le(0), 0, _wz(0)), Vector3(_le(HALF), s * HALF, _wz(HALF)), Vector3(_te(HALF), s * HALF, _wz(HALF)),
			Vector3(_te(0), 0, _wz(0))], Vector3(0, 0, -0.5), sk)
	# tail: fin with dorsal fillet, tailplane
	var tl := M.part(S, 1.2)
	M.prism(tl, T, [Vector3(-10.2, 0.2, 2.6), Vector3(-14.0, 0.2, 9.4), Vector3(-16.3, 0.2, 9.4), Vector3(-16.9, 0.2, 2.9)], Vector3(0, -0.4, 0), sk)
	M.prism(tl, T, [Vector3(-5.4, 0.12, 2.38), Vector3(-10.2, 0.12, 2.6), Vector3(-11.5, 0.12, 4.9)], Vector3(0, -0.24, 0), sk)
	for s: float in [-1.0, 1.0]:
		M.prism(tl, T, [Vector3(-12.3, s * 0.3, 3.05), Vector3(-14.2, s * 8.0, 3.15), Vector3(-16.0, s * 8.0, 3.15), Vector3(-16.7, s * 0.3, 3.05)],
			Vector3(0, 0, -0.3), sk)
	_air_engines(S, T, a)
	_air_cockpit(pt, T)
	_air_detail(S, T, a)


static func _air_engines(S: Array, T: Dictionary, a: Dictionary) -> void:
	var sk: Array = L.rp(HULL)
	var dk: Array = L.rp(HULL_D)
	var ph := float(a.get("prop", 0.3))
	for s: float in [-1.0, 1.0]:
		for j in 2:
			var y := s * float(ENG[j])
			var zc := _wz(y) - 0.78
			var pt := M.part(S, 1.3)
			L.cylf(pt, T, 0.9, 6.5, 0.74, zc, sk, 12, {}, -1.0, y)                      # nacelle
			L.cylf(pt, T, -1.3, 0.9, 0.3, zc + 0.12, sk, 10, {}, 0.74, y)               # aft fairing under the wing
			L.cylf(pt, T, 6.5, 6.75, 0.74, zc, dk, 12, {}, 0.5, y)                      # prop hub ring
			L.cylf(pt, T, 6.75, 7.65, 0.44, zc, L.rp(DARK), 10, {}, 0.05, y)            # spinner
			L.bx(pt, T, 5.2, 6.55, y - 0.42, y + 0.42, zc - 1.12, zc - 0.55, sk, Vector3(0.0, 0.7, 0.1))   # chin intake
			M.dpoly(pt, T, [Vector3(6.57, y - 0.34, zc - 1.05), Vector3(6.57, y + 0.34, zc - 1.05), Vector3(6.57, y + 0.3, zc - 0.66),
				Vector3(6.57, y - 0.3, zc - 0.66)], HOLE, Vector3(1, 0, 0))
			for fx: float in [1.6, 3.0, 4.4, 5.6]:   # cowl ring seams, with fastener rows on the top cowl
				L.ring(pt, T, fx, zc, 0.74, SEAM, 14, y)
			_rivets(pt, T, Vector3(1.7, y, zc + 0.78), Vector3(5.5, y, zc + 0.78), 14, UP)
			for sd: float in [-1.0, 1.0]:   # cowl latches, exhaust stub and its soot trail
				for fx: float in [3.4, 3.9, 4.9]:
					M.dpx(pt, T, Vector3(fx, y + sd * 0.77, zc - 0.1), STENCIL, Vector3(0, sd, 0))
				L.cylf(pt, T, 0.2, 1.0, 0.16, zc - 0.45, L.rp(DARK), 6, {}, -1.0, y + sd * 0.62)
				M.dline(pt, T, Vector3(0.8, y + sd * 0.78, zc - 0.35), Vector3(-0.9, y + sd * 0.5, zc - 0.25), STAIN, Vector3(0, sd, 0))
			M.dpoly(pt, T, [Vector3(5.75, y - 0.18, zc + 0.76), Vector3(6.2, y - 0.18, zc + 0.76), Vector3(6.2, y + 0.18, zc + 0.76),
				Vector3(5.75, y + 0.18, zc + 0.76)], RED, UP)   # prop-plane warning band
			# six-blade propeller turning: faint disc, blurred blades, yellow tip ring
			var pp := M.part(S, 1.4)
			var c := Vector3(7.0, y, zc)
			var disc: Array = []
			for i in 20:
				var an := TAU * i / 20.0
				disc.append(c + Vector3(0, cos(an), sin(an)) * 2.05)
			M.dpoly(pp, T, disc, DISC)
			for i in 6:
				var an := ph + (j + (0 if s > 0.0 else 1)) * 0.3 + TAU * i / 6.0
				var d := Vector3(0, cos(an), sin(an))
				var e := Vector3(0, cos(an + 0.22), sin(an + 0.22))
				M.dpoly(pp, T, [c + d * 0.4, c + d * 2.0, c + e * 2.0, c + e * 0.4], BLUR)
				M.dpx(pp, T, c + d * 2.02, HAZ)
		# external tank between the engines, on its pylon
		var y2 := s * 7.6
		var zt := _wz(y2) - 1.3
		var tk := M.part(S, 1.3)
		L.cylf(tk, T, 0.3, 4.3, 0.5, zt, sk, 10, {}, -1.0, y2)
		L.cylf(tk, T, 4.3, 5.5, 0.5, zt, sk, 10, {}, 0.06, y2)
		L.cylf(tk, T, -1.3, 0.3, 0.1, zt, sk, 10, {}, 0.5, y2)
		L.bx(tk, T, 0.9, 3.4, y2 - 0.12, y2 + 0.12, zt + 0.4, _wz(y2) - 0.48, dk)
		for fx: float in [1.3, 3.3]:
			L.ring(tk, T, fx, zt, 0.5, SEAM, 12, y2)
		M.dpoly(tk, T, [Vector3(2.0, y2 - 0.1, zt + 0.52), Vector3(2.4, y2 - 0.1, zt + 0.52), Vector3(2.4, y2 + 0.1, zt + 0.52),
			Vector3(2.0, y2 + 0.1, zt + 0.52)], HAZ, UP)   # filler cap


static func _air_cockpit(pt: Dictionary, T: Dictionary) -> void:
	var ref := Vector3(10.5, 0, 0.1)
	# main windscreen row: five panes round the taper between sections 3 (f 9.9) and 2 (f 11.5)
	for d: Array in [[75.0, 105.0], [45.0, 75.0], [15.0, 45.0], [105.0, 135.0], [135.0, 165.0]]:
		var q := [_sv(3, d[1]).lerp(_sv(2, d[1]), 0.3), _sv(3, d[0]).lerp(_sv(2, d[0]), 0.3), _sv(2, d[0]), _sv(2, d[1])]
		var n := _pane(pt, T, q, ref)
		var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		if d[0] == 45.0 or d[0] == 105.0:   # pilots behind the two outer front panes
			var u: Vector3 = (q[1] - q[0]).normalized()
			var v: Vector3 = (q[3] - q[0]).normalized()
			var h := c - v * 0.08 + n * 0.05
			var hp: Array = []
			for i in 8:
				hp.append(h + u * cos(TAU * i / 8.0) * 0.2 + v * sin(TAU * i / 8.0) * 0.17)
			M.dpoly(pt, T, hp, Color8(30, 36, 40), n)
			M.dpx(pt, T, h + u * 0.07 + v * 0.04 + n * 0.01, Color8(150, 120, 60), n)
		if d[0] >= 45.0 and d[1] <= 135.0:   # wipers
			var b: Vector3 = (q[3] as Vector3).lerp(q[2], 0.5) + n * 0.06
			M.dline(pt, T, b, b + ((q[0] as Vector3).lerp(q[1], 0.35) - b) * 0.6, FRAME, n)
	# lower windows under the windscreen, between sections 2 and 1
	for d: Array in [[15.0, 45.0], [-15.0, 15.0], [135.0, 165.0], [165.0, 195.0]]:
		_pane(pt, T, [_sv(2, d[1]), _sv(2, d[0]), _sv(2, d[0]).lerp(_sv(1, d[0]), 0.7), _sv(2, d[1]).lerp(_sv(1, d[1]), 0.7)], ref, false)
	# aft side windows of the flight deck and the eyebrow windows above them
	for d: Array in [[15.0, 45.0], [135.0, 165.0], [45.0, 75.0], [105.0, 135.0]]:
		var k := 0.55 if d[0] == 15.0 or d[0] == 135.0 else 0.35
		_pane(pt, T, [_sv(4, d[1]).lerp(_sv(3, d[1]), 1.0 - k), _sv(4, d[0]).lerp(_sv(3, d[0]), 1.0 - k), _sv(3, d[0]).lerp(_sv(4, d[0]), 0.06),
			_sv(3, d[1]).lerp(_sv(4, d[1]), 0.06)], Vector3(9.0, 0, 0.3), false)


static func _air_detail(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1.02)
	for s: float in [-1.0, 1.0]:
		# -- fuselage: frame seams with rivet rows, stringers, doors, portholes, stencils
		for fx: float in [9.9, 8.6, 7.5, 6.2, 5.0, 3.6, 2.2, 0.8, -0.6, -2.0, -3.4, -4.8, -6.2, -7.6, -9.2, -11.0, -13.0]:
			for k in 6:
				var d0 := -62.0 + k * 22.0
				M.dline(pt, T, _fp(fx, d0, s), _fp(fx, d0 + 22.0, s), SEAM, _fn(d0 + 11.0, s))
			_rivets(pt, T, _fp(fx + 0.08, -50.0, s), _fp(fx + 0.08, 0.0, s), 7, _fn(-25.0, s))
			_rivets(pt, T, _fp(fx + 0.08, 0.0, s), _fp(fx + 0.08, 60.0, s), 8, _fn(30.0, s))
		for dg: float in [44.0, -18.0, -48.0]:   # stringer lines the length of the cabin
			var prev := _fp(9.6, dg, s)
			for i in 24:
				var nx := _fp(9.6 - (i + 1) * 0.95, dg, s)
				M.dline(pt, T, prev, nx, SEAM, _fn(dg, s))
				prev = nx
		for fx: float in [6.9, 5.6, 2.9, -1.3, -2.7, -6.9]:   # cabin portholes
			var c := _fp(fx, 14.0, s, 0.04)
			var pp: Array = []
			for i in 8:
				pp.append(c + Vector3(cos(TAU * i / 8.0) * 0.2, 0, sin(TAU * i / 8.0) * 0.24))
			M.dpoly(pt, T, pp, FRAME, _fn(14.0, s))
			M.dpx(pt, T, c + Vector3(0.03, s * 0.01, 0.06), GL_SKY, _fn(14.0, s))
			M.dpx(pt, T, c + Vector3(-0.04, s * 0.01, -0.05), GL_DEEP, _fn(14.0, s))
		# crew entry door (forward) and paratroop door (aft), each with frame, handle and step marks
		for dr: Array in [[8.9, 8.0, -44.0, 18.0], [-4.6, -5.7, -40.0, 24.0]]:
			var cs := [_fp(dr[0], dr[3], s, 0.05), _fp(dr[1], dr[3], s, 0.05), _fp(dr[1], dr[2], s, 0.05), _fp(dr[0], dr[2], s, 0.05)]
			_rect(pt, T, cs, DARK, _fn(-10.0, s))
			_rivets(pt, T, _fp(float(dr[0]) - 0.08, float(dr[3]) - 4.0, s, 0.05), _fp(float(dr[1]) + 0.08, float(dr[3]) - 4.0, s, 0.05), 5, _fn(10.0, s))
			M.dline(pt, T, _fp(float(dr[1]) + 0.18, -8.0, s, 0.07), _fp(float(dr[1]) + 0.18, 2.0, s, 0.07), HAZ, _fn(-3.0, s))
			M.dpx(pt, T, _fp((float(dr[0]) + float(dr[1])) * 0.5, 10.0, s, 0.06), GL_SKY, _fn(10.0, s))
		# propeller danger stripe on the fuselage in line with the inboard props
		M.dline(pt, T, _fp(7.0, -30.0, s, 0.05), _fp(7.0, 40.0, s, 0.05), RED, _fn(5.0, s))
		M.dline(pt, T, _fp(7.08, -30.0, s, 0.05), _fp(7.08, 40.0, s, 0.05), RED, _fn(5.0, s))
		# unit number, rescue arrow, formation-light strips, static ports
		for i in 4:
			M.dline(pt, T, _fp(-8.2 - i * 0.22, 6.0, s, 0.05), _fp(-8.2 - i * 0.22, 20.0, s, 0.05), STENCIL, _fn(13.0, s))
		M.dline(pt, T, _fp(9.4, 30.0, s, 0.05), _fp(9.0, 30.0, s, 0.05), HAZ, _fn(30.0, s))
		M.dline(pt, T, _fp(4.4, 36.0, s, 0.05), _fp(3.2, 36.0, s, 0.05), FORM, _fn(36.0, s))
		M.dline(pt, T, _fp(-6.4, 36.0, s, 0.05), _fp(-7.4, 36.0, s, 0.05), FORM, _fn(36.0, s))
		for i in 3:
			M.dpx(pt, T, _fp(10.6 - i * 0.14, -8.0, s, 0.05), DARK, _fn(-8.0, s))
		# missile-warning sensor and flare dispenser blocks
		L.bx(pt, T, 10.9, 11.2, minf(s * 1.72, s * 1.95), maxf(s * 1.72, s * 1.95), -0.55, -0.3, L.rp(DARK))
		L.bx(pt, T, -9.6, -8.6, minf(s * 1.45, s * 1.78), maxf(s * 1.45, s * 1.78), 0.55, 0.95, L.rp(HULL_D))
		for i in 4:
			M.dpx(pt, T, Vector3(-9.45 + i * 0.25, s * 1.8, 0.75), HOLE, Vector3(0, s, 0))
		# -- sponson: gear-door seams, jacking marks, landing light
		for fx: float in [-1.6, 0.2, 2.0]:
			M.dline(pt, T, Vector3(fx, s * 2.5, -0.5), Vector3(fx, s * 2.74, -1.7), SEAM, Vector3(0, s, 0.2))
		M.dline(pt, T, Vector3(-2.4, s * 2.66, -1.2), Vector3(3.6, s * 2.66, -1.2), SEAM, Vector3(0, s, 0.2))
		_rivets(pt, T, Vector3(-2.3, s * 2.62, -0.95), Vector3(3.5, s * 2.62, -0.95), 16, Vector3(0, s, 0.2))
		M.dpx(pt, T, Vector3(4.2, s * 2.3, -1.2), HOT, Vector3(1, s * 0.4, 0))
		M.dpx(pt, T, Vector3(-0.7, s * 2.72, -1.5), STENCIL, Vector3(0, s, 0.2))
		# -- wing top: de-ice boot, spar rivet rows, rib seams, flap and aileron lines, walkway, lights
		var nb := 20
		for i in nb:   # black de-icing boot along the leading edge
			var y0 := s * lerpf(1.8, HALF - 0.3, float(i) / nb)
			var y1 := s * lerpf(1.8, HALF - 0.3, float(i + 1) / nb)
			M.dpoly(pt, T, [_wp(y0, 0.0), _wp(y1, 0.0), _wp(y1, 0.09), _wp(y0, 0.09)], BOOT, UP)
			M.dline(pt, T, _wp(y0, 0.0) + Vector3(0.03, 0, -0.2), _wp(y1, 0.0) + Vector3(0.03, 0, -0.2), BOOT, Vector3(1, 0, 0))
		for cf: float in [0.3, 0.62]:   # spars
			M.dline(pt, T, _wp(s * 1.8, cf), _wp(s * (HALF - 0.3), cf), SEAM, UP)
			_rivets(pt, T, _wp(s * 1.8, cf + 0.03), _wp(s * (HALF - 0.3), cf + 0.03), 44, UP)
		for i in 9:   # ribs
			var y := s * (2.6 + i * 2.1)
			M.dline(pt, T, _wp(y, 0.1), _wp(y, 0.7), SEAM, UP)
		M.dline(pt, T, _wp(s * 1.9, 0.74), _wp(s * (HALF - 0.4), 0.74), DARK, UP)   # flap / aileron hinge line
		for y: float in [3.9, 6.3, 8.9, 11.6, 15.6, 19.7]:
			M.dline(pt, T, _wp(s * y, 0.74), _wp(s * y, 1.0), DARK, UP)
		for i in 4:   # flap-track fairings
			var y := s * (3.0 + i * 2.6)
			M.dline(pt, T, _wp(y, 0.8), _wp(y, 1.0) + Vector3(-0.35, 0, 0), STEEL_D, UP)
		_rect(pt, T, [_wp(s * 1.9, 0.14), _wp(s * 4.2, 0.14), _wp(s * 4.2, 0.68), _wp(s * 1.9, 0.68)], HOLE, UP)   # walkway outline
		for i in 4:   # scuffs and "NO STEP" marks
			M.dpx(pt, T, _wp(s * (2.3 + i * 0.5), 0.2 + 0.12 * (i % 3)), PLATE, UP)
			M.dline(pt, T, _wp(s * (5.2 + i * 3.4), 0.86), _wp(s * (5.6 + i * 3.4), 0.86), STENCIL, UP)
		for j in 2:   # nacelle top fairings over the wing, with exhaust soot aft
			var y := s * float(ENG[j])
			_rect(pt, T, [_wp(y - 0.6, 0.0), _wp(y + 0.6, 0.0), _wp(y + 0.45, 0.5), _wp(y - 0.45, 0.5)], SEAM, UP)
			M.dline(pt, T, _wp(y - 0.25, 0.78), _wp(y - 0.25, 1.0), STAIN, UP)
			M.dline(pt, T, _wp(y + 0.25, 0.8), _wp(y + 0.25, 1.0), STAIN, UP)
		M.dpoly(pt, T, [_wp(s * (HALF - 0.9), 0.1), _wp(s * (HALF - 0.05), 0.1), _wp(s * (HALF - 0.05), 0.9), _wp(s * (HALF - 0.9), 0.9)], TEAMG, UP, true)   # tip band
		M.dpx(pt, T, Vector3(_le(HALF) - 0.3, s * (HALF + 0.03), _wz(HALF) - 0.2), RED if s < 0.0 else GREEN, Vector3(0, s, 0))
		M.dpx(pt, T, Vector3(_le(HALF) - 0.45, s * (HALF + 0.03), _wz(HALF) - 0.2), RED if s < 0.0 else GREEN, Vector3(0, s, 0))
		M.dline(pt, T, _wp(s * 12.0, 0.45), _wp(s * 13.2, 0.45), FORM, UP)
		for i in 3:   # static wicks on the trailing edge
			M.dline(pt, T, _wp(s * (16.5 + i * 1.2), 1.0), _wp(s * (16.5 + i * 1.2), 1.0) + Vector3(-0.35, 0, 0), DARK, UP)
		# -- tailplane: boot, elevator hinge, rivets
		M.dline(pt, T, Vector3(-12.4, s * 0.6, 3.07), Vector3(-14.2, s * 7.9, 3.17), BOOT, UP)
		M.dline(pt, T, Vector3(-12.5, s * 0.6, 3.07), Vector3(-14.3, s * 7.9, 3.17), BOOT, UP)
		M.dline(pt, T, Vector3(-15.3, s * 0.6, 3.07), Vector3(-15.3, s * 7.9, 3.17), DARK, UP)
		_rivets(pt, T, Vector3(-14.0, s * 0.8, 3.07), Vector3(-14.8, s * 7.6, 3.17), 16, UP)
		for y: float in [2.6, 5.2]:
			M.dline(pt, T, Vector3(-13.2 - y * 0.12, s * y, 3.1), Vector3(-15.3, s * y, 3.1), SEAM, UP)
		# -- fin: team colour, rudder hinge and trim tab, boot, tip light
		var nl := Vector3(0, s, 0)
		var yy := s * 0.22
		M.dpoly(pt, T, [Vector3(-11.25, yy, 3.6), Vector3(-14.05, yy, 8.95), Vector3(-15.15, yy, 8.95), Vector3(-15.15, yy, 3.6)], TEAMG, nl, true)
		M.dline(pt, T, Vector3(-15.25, yy, 3.3), Vector3(-15.25, yy, 9.3), DARK, nl)
		M.dline(pt, T, Vector3(-15.3, yy, 5.2), Vector3(-16.6, yy, 5.2), SEAM, nl)
		M.dline(pt, T, Vector3(-15.3, yy, 7.4), Vector3(-16.4, yy, 7.4), SEAM, nl)
		_rect(pt, T, [Vector3(-15.9, yy, 3.6), Vector3(-16.7, yy, 3.6), Vector3(-16.6, yy, 4.8), Vector3(-15.9, yy, 4.8)], SEAM, nl)
		M.dline(pt, T, Vector3(-10.35, yy, 2.75), Vector3(-14.05, yy, 9.3), BOOT, nl)
		M.dline(pt, T, Vector3(-10.5, yy, 2.75), Vector3(-14.2, yy, 9.3), BOOT, nl)
		_rivets(pt, T, Vector3(-11.9, yy, 3.4), Vector3(-15.0, yy, 3.4), 9, nl)
		for i in 3:
			M.dline(pt, T, Vector3(-12.2 - i * 0.2, yy, 3.7), Vector3(-12.2 - i * 0.2, yy, 4.0), STENCIL, nl)
		M.dpoly(pt, T, [Vector3(-14.05, yy, 9.0), Vector3(-16.3, yy, 9.0), Vector3(-16.3, yy, 9.38), Vector3(-14.0, yy, 9.38)], DARK, nl)   # dielectric tip
	# -- top of the fuselage: seams, refuel slipway, antennas, HF wires, beacon, walk lane
	var top := func(fx: float, yv: float) -> Vector3:
		var e := _sec(fx)
		return Vector3(fx, yv, float(e[1]) + float(e[2]) * sqrt(maxf(0.0, 1.0 - pow(yv / float(e[0]), 2.0))) + 0.03)
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, top.call(9.4, s * 0.55), top.call(5.4, s * 0.55), Color8(84, 90, 84), UP)
		M.dline(pt, T, top.call(-1.9, s * 0.55), top.call(-5.2, s * 0.55), Color8(84, 90, 84), UP)
	_rect(pt, T, [top.call(8.6, -0.3), top.call(7.4, -0.3), top.call(7.4, 0.3), top.call(8.6, 0.3)], SEAM, UP)   # air-refuelling slipway
	M.dline(pt, T, top.call(8.5, 0.0), top.call(7.5, 0.0), WHITE, UP)
	M.dpx(pt, T, top.call(7.45, 0.0), HAZ, UP)
	_hatch(pt, T, [top.call(6.6, -0.35), top.call(5.9, -0.35), top.call(5.9, 0.35), top.call(6.6, 0.35)], UP)   # overhead escape hatch
	L.beam(pt, T, top.call(9.2, 0.0), top.call(9.0, 0.0) + Vector3(0, 0, 0.5), 0.05, 0.3, L.rp(DARK))        # blade antennas
	L.beam(pt, T, top.call(-3.0, 0.0), top.call(-3.2, 0.0) + Vector3(0, 0, 0.45), 0.05, 0.28, L.rp(DARK))
	L.beam(pt, T, Vector3(6.0, 0.0, -1.7), Vector3(5.8, 0.0, -2.1), 0.05, 0.28, L.rp(DARK))
	L.cylz(pt, T, -6.6, 0.0, 2.3, 2.55, 0.32, L.rp(PLATE), 10, {}, 0.18)   # satcom dome
	M.dpx(pt, T, Vector3(1.6, 0.0, 3.0), RED, UP)                             # anti-collision beacon
	L.cylz(pt, T, 1.6, 0.0, 2.9, 3.0, 0.08, L.rp(DARK), 6)
	for s: float in [-1.0, 1.0]:   # HF wire antennas from the fin to the fuselage
		M.dline(pt, T, Vector3(-13.6, s * 0.25, 8.4), top.call(2.6, s * 0.7) + Vector3(0, 0, 0.25), Color8(96, 100, 98))
		L.rod(pt, T, top.call(2.6, s * 0.7), top.call(2.6, s * 0.7) + Vector3(0, 0, 0.28), 0.025, L.rp(DARK), 3)
		L.rod(pt, T, Vector3(12.6, s * 0.75, -0.3), Vector3(13.2, s * 0.78, -0.33), 0.025, L.rp(STEEL), 3)   # pitot probes
	M.dpx(pt, T, Vector3(-14.9, 0.0, 9.45), RED, UP)
	M.dpx(pt, T, Vector3(-15.75, 0.0, 2.6), WHITE, Vector3(-1, 0, 0))   # tail light
	# -- nose: radome joint, lightning strips
	for i in NS:
		M.dline(pt, T, _sv(1, 15.0 + 30.0 * i) + Vector3(0.02, 0, 0), _sv(1, 45.0 + 30.0 * i) + Vector3(0.02, 0, 0), SEAM,
			Vector3(0.4, cos(deg_to_rad(30.0 + 30.0 * i)), sin(deg_to_rad(30.0 + 30.0 * i))))
	for dg: float in [45.0, 135.0, 90.0]:
		M.dline(pt, T, _sv(1, dg).lerp(_sv(0, dg), 0.15), _sv(1, dg).lerp(_sv(0, dg), 0.85), Color8(84, 86, 88), Vector3(0.5, cos(deg_to_rad(dg)), sin(deg_to_rad(dg))))
	# -- ramp and cargo door under the upswept tail
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, _fp(-4.2, -55.0, s), _fp(-8.0, -62.0, s), DARK, _fn(-60.0, s))
		M.dline(pt, T, _fp(-8.0, -62.0, s), _fp(-13.0, -58.0, s), DARK, _fn(-60.0, s))
		_rivets(pt, T, _fp(-4.6, -50.0, s), _fp(-12.6, -52.0, s), 14, _fn(-50.0, s))


# ====================================================================== MAIN BATTLE TANK
## After the M1A2 SEPv3: low wedge hull, seven road wheels under armoured skirts, wide angular turret with a bustle
## rack, 120 mm gun with bore evacuator and muzzle reference sensor, commander's independent viewer, low-profile
## remote weapon station, smoke dischargers, turbine exhaust grille at the rear.
const TC := 0.15     # turret ring centre (f)
const GZ := 1.14     # hull deck height


static func _gz(fx: float) -> float:   # top of the glacis at f
	return lerpf(GZ, 0.74, clampf((fx - 2.55) / 1.4, 0.0, 1.0))


static func mbt(S: Array, T: Dictionary, a := {}) -> void:
	if not P.only():
		_mbt_run(S, T, a)
		_mbt_hull(S, T, a)
	if not P.bare():
		_mbt_turret(S, M.sub(T, Vector3(TC, 0, 0), float(a.get("scan", 0.0))), a)


static func _mbt_run(S: Array, T: Dictionary, a: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		L.track(S, T, -3.9, 3.8, s * 1.5, 0.64, 0.98)
		var pt := M.part(S, 0.1)
		var yo := s * 1.83
		var st: Array = L.rp(STEEL_D)
		for i in 7:   # road wheels with rubber tyres, hub caps and lug rings
			var fx := -2.7 + i * 0.88
			L.cylr(pt, T, fx, 0.33, s * 1.74, s * 1.85, 0.32, L.rp(RUBBER), 12, {"edge": false})
			L.cylr(pt, T, fx, 0.33, s * 1.85, s * 1.88, 0.22, st, 10, {"edge": false})
			L.cylr(pt, T, fx, 0.33, s * 1.88, s * 1.92, 0.08, L.rp(STEEL), 6, {"edge": false})
			for k in 6:
				var an := TAU * k / 6.0 + P.wa(0.32)
				M.dpx(pt, T, Vector3(fx + cos(an) * 0.15, s * 1.9, 0.33 + sin(an) * 0.15), HOLE, Vector3(0, s, 0))
		L.cylr(pt, T, -3.45, 0.62, s * 1.74, s * 1.86, 0.36, st, 12, {"edge": false})   # drive sprocket
		for k in 10:
			var an := TAU * k / 10.0 + P.wa(0.36)
			M.dpx(pt, T, Vector3(-3.45 + cos(an) * 0.36, s * 1.87, 0.62 + sin(an) * 0.36), STEEL, Vector3(0, s, 0))
		L.cylr(pt, T, -3.45, 0.62, s * 1.86, s * 1.9, 0.14, L.rp(DARK), 8, {"edge": false})
		L.cylr(pt, T, 3.35, 0.6, s * 1.74, s * 1.86, 0.3, st, 12, {"edge": false})     # idler
		L.cylr(pt, T, 3.35, 0.6, s * 1.86, s * 1.9, 0.1, L.rp(STEEL), 6, {"edge": false})
		for i in 38:   # track links: guide ticks on the ground run, cross bars on the front and rear slopes
			var fx := -3.6 + i * 0.195 + P.lk(0.195)
			M.dline(pt, T, Vector3(fx, yo - s * 0.0, 0.0), Vector3(fx, yo, 0.09), Color8(88, 86, 78), Vector3(0, s, 0))
		for i in 5:
			var t := (i + 0.5) / 5.0
			M.dline(pt, T, Vector3(lerpf(3.15, 3.8, t), s * 1.2, lerpf(0.98, 0.3, t) + 0.02), Vector3(lerpf(3.15, 3.8, t), s * 1.8, lerpf(0.98, 0.3, t) + 0.02),
				Color8(92, 90, 82), Vector3(0.7, 0, 0.7))
			M.dline(pt, T, Vector3(lerpf(-3.25, -3.9, t), s * 1.2, lerpf(0.98, 0.3, t) + 0.02), Vector3(lerpf(-3.25, -3.9, t), s * 1.8, lerpf(0.98, 0.3, t) + 0.02),
				Color8(92, 90, 82), Vector3(-0.7, 0, 0.7))
		for i in 9:   # mud thrown up along the running gear
			M.dpx(pt, T, Vector3(-3.2 + i * 0.8, yo + s * 0.06, 0.12 + 0.1 * (i % 3)), DIRT, Vector3(0, s, 0))


static func _mbt_hull(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(HULL)
	var dk: Array = L.rp(HULL_D)
	var pl: Array = L.rp(PLATE)
	L.bx(pt, T, -3.9, 3.6, -1.18, 1.18, 0.4, 0.82, dk)                                       # lower tub
	L.bx(pt, T, 3.55, 3.97, -1.18, 1.18, 0.4, 0.72, dk, Vector3(0.0, 0.0, 0.0))              # lower bow plate
	L.bx(pt, T, -3.97, 2.55, -1.84, 1.84, 0.8, GZ, sk)                                       # deck over the tracks
	var g0 := PackedVector2Array([Vector2(-1.84, 0.8), Vector2(1.84, 0.8), Vector2(1.84, GZ), Vector2(-1.84, GZ)])
	var g1 := PackedVector2Array([Vector2(-1.84, 0.62), Vector2(1.84, 0.62), Vector2(1.84, 0.74), Vector2(-1.84, 0.74)])
	M.loft(pt, T, [[2.55, g0], [3.97, g1]], sk)                                              # glacis
	for s: float in [-1.0, 1.0]:
		# armoured side skirts: seven plates, the front one thicker, hinge bolts, lift handles
		L.bx(pt, T, -3.6, 3.3, minf(s * 1.84, s * 1.93), maxf(s * 1.84, s * 1.93), 0.5, 1.1, sk)
		L.bx(pt, T, 1.35, 3.3, minf(s * 1.93, s * 2.0), maxf(s * 1.93, s * 2.0), 0.46, 1.12, pl)
		var nl := Vector3(0, s, 0)
		for i in 6:
			var fx := -3.6 + (i + 1) * 0.83
			var yv := s * (1.95 if fx < 1.35 else 2.02)
			M.dline(pt, T, Vector3(fx, yv, 0.5), Vector3(fx, yv, 1.1), HOLE, nl)
			M.dline(pt, T, Vector3(fx - 0.25, yv, 0.86), Vector3(fx - 0.55, yv, 0.86), STEEL, nl)   # lift handle
		_rivets(pt, T, Vector3(-3.5, s * 1.95, 1.04), Vector3(1.3, s * 1.95, 1.04), 22, nl)
		_rivets(pt, T, Vector3(1.4, s * 2.02, 1.06), Vector3(3.25, s * 2.02, 1.06), 9, nl)
		M.dpoly(pt, T, [Vector3(-3.3, s * 1.95, 0.9), Vector3(1.25, s * 1.95, 0.9), Vector3(1.25, s * 1.95, 1.0), Vector3(-3.3, s * 1.95, 1.0)], TEAMG, nl, true)   # team stripe
		for i in 8:   # chipped paint and dirt along the skirt's lower edge
			M.dpx(pt, T, Vector3(-3.3 + i * 0.83, s * 1.95, 0.52 + 0.05 * (i % 2)), DIRT, nl)
		for i in 3:   # unit marking block on the front skirt
			M.dline(pt, T, Vector3(2.2 + i * 0.18, s * 2.02, 0.7), Vector3(2.2 + i * 0.18, s * 2.02, 0.92), STENCIL, nl)
		# fender stowage boxes and tow cable along the hull edge
		L.bx(pt, T, -1.0, 0.9, minf(s * 1.4, s * 1.8), maxf(s * 1.4, s * 1.8), GZ, GZ + 0.16, dk)
		_hatch(pt, T, [Vector3(-0.9, s * 1.45, GZ + 0.17), Vector3(0.8, s * 1.45, GZ + 0.17), Vector3(0.8, s * 1.75, GZ + 0.17), Vector3(-0.9, s * 1.75, GZ + 0.17)], UP)
		var prev := Vector3(2.4, s * 1.7, GZ + 0.03)
		for i in 10:   # tow cable, looped on its clips
			var t := (i + 1) / 10.0
			var nx := Vector3(lerpf(2.4, 1.0, t), s * (1.7 + 0.08 * sin(t * PI)), GZ + 0.03)
			M.dline(pt, T, prev, nx, Color8(52, 52, 48), UP)
			prev = nx
		M.dpx(pt, T, Vector3(2.45, s * 1.7, GZ + 0.03), STEEL, UP)
		# front mud flap, headlight cluster behind a brush guard, tow shackle
		L.bx(pt, T, 3.97, 4.03, minf(s * 1.2, s * 1.84), maxf(s * 1.2, s * 1.84), 0.38, 0.66, L.rp(RUBBER))
		L.bx(pt, T, 3.2, 3.5, s * 1.42 - 0.2, s * 1.42 + 0.2, _gz(3.35) - 0.02, _gz(3.35) + 0.2, dk)
		M.dpx(pt, T, Vector3(3.52, s * 1.5, _gz(3.35) + 0.1), HOT, Vector3(1, 0, 0.3))
		M.dpx(pt, T, Vector3(3.52, s * 1.34, _gz(3.35) + 0.1), Color8(246, 178, 60), Vector3(1, 0, 0.3))
		L.rod(pt, T, Vector3(3.56, s * 1.2, _gz(3.56)), Vector3(3.56, s * 1.2, _gz(3.56) + 0.26), 0.02, L.rp(STEEL_D), 3)
		L.rod(pt, T, Vector3(3.56, s * 1.64, _gz(3.56)), Vector3(3.56, s * 1.64, _gz(3.56) + 0.26), 0.02, L.rp(STEEL_D), 3)
		L.rod(pt, T, Vector3(3.56, s * 1.2, _gz(3.56) + 0.26), Vector3(3.56, s * 1.64, _gz(3.56) + 0.26), 0.02, L.rp(STEEL_D), 3)
		L.rod(pt, T, Vector3(3.98, s * 0.8, 0.5), Vector3(4.12, s * 0.8, 0.42), 0.05, L.rp(STEEL), 4)
		M.dpx(pt, T, Vector3(4.0, s * 0.8, 0.6), HAZ, Vector3(1, 0, 0))
		# rear: mud flap, tail-light cluster
		L.bx(pt, T, -4.03, -3.97, minf(s * 1.2, s * 1.84), maxf(s * 1.2, s * 1.84), 0.35, 0.8, L.rp(RUBBER))
		M.dpx(pt, T, Vector3(-3.99, s * 1.55, 0.98), RED, Vector3(-1, 0, 0))
		M.dpx(pt, T, Vector3(-3.99, s * 1.42, 0.98), Color8(246, 178, 60), Vector3(-1, 0, 0))
	# glacis: weld seams, driver's hatch with three periscopes, splash guard, bolt rows
	var gn := Vector3(0.28, 0, 1)
	var gp := func(fx: float, yv: float) -> Vector3: return Vector3(fx, yv, _gz(fx) + 0.02)
	M.dline(pt, T, gp.call(2.57, -1.8), gp.call(2.57, 1.8), SEAM, UP)
	_rivets(pt, T, gp.call(2.66, -1.75), gp.call(2.66, 1.75), 26, gn)
	_rivets(pt, T, gp.call(3.88, -1.75), gp.call(3.88, 1.75), 26, gn)
	for yv: float in [-1.2, 1.2]:
		M.dline(pt, T, gp.call(2.6, yv), gp.call(3.95, yv), SEAM, gn)
	M.dpoly(pt, T, [gp.call(2.7, -0.46), gp.call(3.4, -0.4), gp.call(3.4, 0.4), gp.call(2.7, 0.46)], PLATE, gn)
	_rect(pt, T, [gp.call(2.7, -0.46), gp.call(3.4, -0.4), gp.call(3.4, 0.4), gp.call(2.7, 0.46)], HOLE, gn)
	for yv: float in [-0.26, 0.0, 0.26]:
		L.bx(pt, T, 3.2, 3.36, yv - 0.1, yv + 0.1, _gz(3.3), _gz(3.3) + 0.1, dk)
		M.dpoly(pt, T, [Vector3(3.37, yv - 0.08, _gz(3.3) + 0.02), Vector3(3.37, yv + 0.08, _gz(3.3) + 0.02), Vector3(3.37, yv + 0.08, _gz(3.3) + 0.09),
			Vector3(3.37, yv - 0.08, _gz(3.3) + 0.09)], GL_SKY, Vector3(1, 0, 0.2))
	M.dpx(pt, T, gp.call(2.85, 0.3), RIVET, gn)
	M.dline(pt, T, gp.call(3.6, -1.1), gp.call(3.6, 1.1), HULL_D, gn)   # splash guard
	for i in 3:
		M.dline(pt, T, gp.call(3.0 + i * 0.14, -1.0), gp.call(3.0 + i * 0.14, -0.75), STENCIL, gn)
	# deck between glacis and turret: turret-ring guard, hull roof seams
	M.dline(pt, T, Vector3(-1.3, -1.8, GZ + 0.01), Vector3(-1.3, 1.8, GZ + 0.01), SEAM, UP)
	_rivets(pt, T, Vector3(-1.38, -1.75, GZ + 0.01), Vector3(-1.38, 1.75, GZ + 0.01), 26, UP)
	L.cylz(pt, T, TC, 0.0, GZ, GZ + 0.07, 1.48, L.rp(DARK), 20)
	# engine deck: two intake grilles with louvres, centre access hatch, filler caps, bolt rows, heat stain
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-3.7, s * 0.5, GZ + 0.01), Vector3(-1.6, s * 0.5, GZ + 0.01), Vector3(-1.6, s * 1.3, GZ + 0.01), Vector3(-3.7, s * 1.3, GZ + 0.01)], HULL_D, UP)
		_rect(pt, T, [Vector3(-3.7, s * 0.5, GZ + 0.02), Vector3(-1.6, s * 0.5, GZ + 0.02), Vector3(-1.6, s * 1.3, GZ + 0.02), Vector3(-3.7, s * 1.3, GZ + 0.02)], HOLE, UP)
		for i in 13:
			M.dline(pt, T, Vector3(-3.6 + i * 0.16, s * 0.56, GZ + 0.02), Vector3(-3.6 + i * 0.16, s * 1.24, GZ + 0.02), HOLE, UP)
		M.dline(pt, T, Vector3(-2.65, s * 0.5, GZ + 0.02), Vector3(-2.65, s * 1.3, GZ + 0.02), STEEL_D, UP)
		V._circle(pt, T, Vector3(-3.5, s * 1.58, GZ + 0.02), 0.11, DARK, 8)
		M.dpx(pt, T, Vector3(-3.5, s * 1.58, GZ + 0.03), HAZ, UP)
		_rivets(pt, T, Vector3(-3.85, s * 1.76, GZ + 0.01), Vector3(-1.4, s * 1.76, GZ + 0.01), 14, UP)
	_hatch(pt, T, [Vector3(-3.6, -0.38, GZ + 0.02), Vector3(-1.7, -0.38, GZ + 0.02), Vector3(-1.7, 0.38, GZ + 0.02), Vector3(-3.6, 0.38, GZ + 0.02)], UP)
	for i in 2:
		L.rod(pt, T, Vector3(-3.0 + i * 0.8, -0.2, GZ + 0.03), Vector3(-3.0 + i * 0.8, 0.2, GZ + 0.03), 0.025, L.rp(STEEL), 3)   # lift handles
	# pioneer tools strapped to the rear deck edge
	L.rod(pt, T, Vector3(-1.5, 1.55, GZ + 0.05), Vector3(-2.9, 1.55, GZ + 0.05), 0.03, L.rp(TAN), 3)
	M.dpoly(pt, T, [Vector3(-2.9, 1.45, GZ + 0.04), Vector3(-3.2, 1.45, GZ + 0.04), Vector3(-3.2, 1.65, GZ + 0.04), Vector3(-2.9, 1.65, GZ + 0.04)], STEEL_D, UP)
	L.rod(pt, T, Vector3(-1.5, -1.55, GZ + 0.05), Vector3(-3.0, -1.55, GZ + 0.05), 0.03, L.rp(TAN), 3)
	M.dline(pt, T, Vector3(-3.0, -1.66, GZ + 0.05), Vector3(-3.0, -1.44, GZ + 0.05), STEEL, UP)
	# rear plate: turbine exhaust grille with slats, tow pintle, infantry phone box
	var rn := Vector3(-1, 0, 0)
	M.dpoly(pt, T, [Vector3(-3.99, -0.95, 0.56), Vector3(-3.99, 0.95, 0.56), Vector3(-3.99, 0.95, 1.08), Vector3(-3.99, -0.95, 1.08)], HOLE, rn)
	for i in 6:
		M.dline(pt, T, Vector3(-4.0, -0.92, 0.6 + i * 0.085), Vector3(-4.0, 0.92, 0.6 + i * 0.085), STEEL_D, rn)
	for yv: float in [-0.32, 0.32]:
		M.dline(pt, T, Vector3(-4.0, yv, 0.56), Vector3(-4.0, yv, 1.08), STEEL, rn)
	L.rod(pt, T, Vector3(-3.97, 0.0, 0.48), Vector3(-4.15, 0.0, 0.46), 0.05, L.rp(STEEL), 4)
	L.bx(pt, T, -4.1, -3.97, -1.68, -1.38, 0.72, 1.0, dk)
	M.dpx(pt, T, Vector3(-4.11, -1.53, 0.9), HAZ, rn)
	M.dline(pt, T, Vector3(-3.9, -0.6, GZ + 0.02), Vector3(-3.4, -0.3, GZ + 0.02), STAIN, UP)
	M.dline(pt, T, Vector3(-3.9, 0.5, GZ + 0.02), Vector3(-3.5, 0.2, GZ + 0.02), STAIN, UP)


static func _tsec(hw: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-hw, z0), Vector2(hw, z0), Vector2(hw * 0.93, z1), Vector2(-hw * 0.93, z1)])


static func _mbt_turret(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 2)
	var sk: Array = L.rp(HULL)
	var dk: Array = L.rp(HULL_D)
	var pl: Array = L.rp(PLATE)
	var tz := 1.95
	M.loft(pt, T, [[1.85, _tsec(0.95, 1.2, 1.52)], [1.15, _tsec(1.52, 1.18, 1.93)], [-1.35, _tsec(1.62, 1.18, tz)], [-2.55, _tsec(1.5, 1.34, 1.9)]], sk)
	# mantlet with its dust cover, coaxial port, gun
	L.bx(pt, T, 1.75, 2.3, -0.52, 0.52, 1.27, 1.8, dk, Vector3(0.18, 0.0, 0.06))
	M.dpoly(pt, T, [Vector3(2.31, -0.3, 1.36), Vector3(2.31, 0.3, 1.36), Vector3(2.31, 0.3, 1.72), Vector3(2.31, -0.3, 1.72)], CANVAS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(2.32, 0.4, 1.56), HOLE, Vector3(1, 0, 0))
	var gz := 1.54
	var rec := 0.35 * float(a.get("rec", 0.0))
	var gn := M.part(S, 2.1)
	L.cylf(gn, T, 2.3 - rec, 4.5 - rec, 0.125, gz, L.rp(STEEL_D), 10)      # thermal sleeve
	L.cylf(gn, T, 4.5 - rec, 5.3 - rec, 0.17, gz, L.rp(HULL_D), 10)        # bore evacuator
	L.cylf(gn, T, 5.3 - rec, 7.45 - rec, 0.105, gz, L.rp(STEEL_D), 10)
	L.cylf(gn, T, 7.45 - rec, 7.6 - rec, 0.12, gz, L.rp(DARK), 10)
	for fx: float in [2.9, 3.5, 4.1, 5.9, 6.6]:
		L.ring(gn, T, fx - rec, gz, 0.12, HOLE, 10)
	L.bx(gn, T, 7.3 - rec, 7.5 - rec, -0.05, 0.05, gz + 0.11, gz + 0.2, dk)   # muzzle reference sensor
	M.dpx(gn, T, Vector3(7.62 - rec, 0.0, gz), HOLE, Vector3(1, 0, 0))
	# roof: seams, bolts, lifting eyes, team identification panel
	for fx: float in [1.1, -1.35]:
		M.dline(pt, T, Vector3(fx, -1.42, tz + 0.01), Vector3(fx, 1.42, tz + 0.01), SEAM, UP)
	_rivets(pt, T, Vector3(1.0, -1.38, tz), Vector3(1.0, 1.38, tz), 18, UP)
	for s: float in [-1.0, 1.0]:
		_rivets(pt, T, Vector3(1.0, s * 1.42, tz), Vector3(-1.3, s * 1.46, tz), 14, UP)
		M.dpx(pt, T, Vector3(0.9, s * 1.2, tz + 0.02), STEEL, UP)
		M.dpx(pt, T, Vector3(-2.2, s * 1.2, 1.93), STEEL, UP)
		# cheek armour: weld seam, near-future sensor strip, active-protection radar panel
		var nf := Vector3(0.6, s * 0.75, 0.3)
		M.dline(pt, T, Vector3(1.82, s * 0.95, 1.36), Vector3(1.14, s * 1.5, 1.56), SEAM, nf)
		M.dline(pt, T, Vector3(1.6, s * 1.14, 1.62), Vector3(1.3, s * 1.38, 1.76), GLOW, nf)
		M.dpoly(pt, T, [Vector3(1.05, s * 1.56, 1.35), Vector3(0.55, s * 1.6, 1.35), Vector3(0.55, s * 1.57, 1.75), Vector3(1.05, s * 1.53, 1.75)], DARK, Vector3(0, s, 0.1))
		M.dline(pt, T, Vector3(1.05, s * 1.57, 1.35), Vector3(0.55, s * 1.61, 1.35), GLOW, Vector3(0, s, 0.1))
		# smoke grenade dischargers: two rows of three tubes
		L.bx(pt, T, -0.2, 0.3, minf(s * 1.6, s * 1.78), maxf(s * 1.6, s * 1.78), 1.5, 1.8, dk)
		for i in 3:
			for j in 2:
				L.rod(pt, T, Vector3(-0.1 + i * 0.16, s * 1.7, 1.58 + j * 0.13), Vector3(0.0 + i * 0.16, s * 1.92, 1.7 + j * 0.13), 0.045, L.rp(DARK), 5)
		# side stowage box with latches, unit number
		L.bx(pt, T, -1.3, -0.4, minf(s * 1.6, s * 1.84), maxf(s * 1.6, s * 1.84), 1.3, 1.78, sk)
		M.dline(pt, T, Vector3(-1.3, s * 1.85, 1.62), Vector3(-0.4, s * 1.85, 1.62), HOLE, Vector3(0, s, 0))
		for fx: float in [-1.1, -0.6]:
			M.dpx(pt, T, Vector3(fx, s * 1.85, 1.58), STEEL, Vector3(0, s, 0))
		for i in 3:
			M.dline(pt, T, Vector3(-1.75 - i * 0.16, s * 1.6, 1.5), Vector3(-1.75 - i * 0.16, s * 1.58, 1.75), STENCIL, Vector3(0, s, 0.05))
		# whip antennas on the bustle corners
		L.cylz(pt, T, -2.3, s * 1.25, 1.9, 2.1, 0.06, L.rp(DARK), 6)
		M.dline(pt, T, Vector3(-2.3, s * 1.25, 2.1), Vector3(-2.45, s * 1.25, 4.3), DARK)
		M.dpx(pt, T, Vector3(-2.45, s * 1.25, 4.32), HAZ)
	M.dpoly(pt, T, [Vector3(-1.5, -0.55, tz + 0.01), Vector3(-2.4, -0.55, 1.92), Vector3(-2.4, 0.55, 1.92), Vector3(-1.5, 0.55, tz + 0.01)], TEAMG, UP, true)
	_rect(pt, T, [Vector3(-1.5, -0.55, tz + 0.02), Vector3(-2.4, -0.55, 1.93), Vector3(-2.4, 0.55, 1.93), Vector3(-1.5, 0.55, tz + 0.02)], HOLE, UP)
	# gunner's primary sight housing (right front) with armoured doors
	L.bx(pt, T, 0.45, 1.05, 0.5, 1.0, tz - 0.02, tz + 0.3, dk, Vector3(0.0, 0.12, 0.04))
	M.dpoly(pt, T, [Vector3(1.06, 0.56, tz + 0.04), Vector3(1.06, 0.94, tz + 0.04), Vector3(1.06, 0.94, tz + 0.26), Vector3(1.06, 0.56, tz + 0.26)], GL_DEEP, Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(1.07, 0.6, tz + 0.22), Vector3(1.07, 0.8, tz + 0.22), GL_GLARE, Vector3(1, 0, 0))
	# commander's independent thermal viewer (left front): drum with a window
	L.cylz(pt, T, 0.7, -0.82, tz, tz + 0.42, 0.22, dk, 10)
	L.cylz(pt, T, 0.7, -0.82, tz + 0.42, tz + 0.48, 0.24, L.rp(DARK), 10)
	M.dpoly(pt, T, [Vector3(0.93, -0.92, tz + 0.12), Vector3(0.93, -0.72, tz + 0.12), Vector3(0.93, -0.72, tz + 0.36), Vector3(0.93, -0.92, tz + 0.36)], GL_MID, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(0.94, -0.78, tz + 0.3), GL_GLARE, Vector3(1, 0, 0))
	# commander's cupola (right): vision blocks all round, hatch lid, handle
	L.cylz(pt, T, -0.4, 0.72, tz, tz + 0.2, 0.44, sk, 12)
	for k in 8:
		var an := TAU * (k + 0.5) / 8.0
		M.dpx(pt, T, Vector3(-0.4 + cos(an) * 0.46, 0.72 + sin(an) * 0.46, tz + 0.13), GL_SKY, Vector3(cos(an), sin(an), 0))
		M.dpx(pt, T, Vector3(-0.4 + cos(an + 0.12) * 0.46, 0.72 + sin(an + 0.12) * 0.46, tz + 0.13), GL_DEEP, Vector3(cos(an), sin(an), 0))
	V._circle(pt, T, Vector3(-0.4, 0.72, tz + 0.21), 0.34, PLATE, 12)
	M.dline(pt, T, Vector3(-0.52, 0.6, tz + 0.22), Vector3(-0.28, 0.6, tz + 0.22), HOLE, UP)
	M.dpx(pt, T, Vector3(-0.68, 0.72, tz + 0.22), STEEL, UP)
	# loader's hatch (left) with its machine-gun skate rail
	V._circle(pt, T, Vector3(-0.45, -0.75, tz + 0.02), 0.4, HULL_D, 12)
	V._circle(pt, T, Vector3(-0.45, -0.75, tz + 0.03), 0.32, PLATE, 12)
	M.dline(pt, T, Vector3(-0.6, -0.75, tz + 0.04), Vector3(-0.3, -0.75, tz + 0.04), HOLE, UP)
	L.rod(pt, T, Vector3(-0.1, -0.98, tz + 0.05), Vector3(-0.1, -0.98, tz + 0.3), 0.03, L.rp(STEEL_D), 4)
	L.rod(pt, T, Vector3(-0.3, -0.98, tz + 0.32), Vector3(0.75, -1.02, tz + 0.36), 0.03, L.rp(DARK), 4)
	L.bx(pt, T, -0.3, -0.05, -1.2, -1.05, tz + 0.2, tz + 0.36, L.rp(CANVAS))
	# low-profile remote weapon station ahead of the cupola: pedestal, cradle, heavy MG, ammo box, sight
	var rw := M.part(S, 2.2)
	L.cylz(rw, T, 0.2, 0.3, tz, tz + 0.16, 0.2, dk, 8)
	L.bx(rw, T, 0.0, 0.5, 0.2, 0.4, tz + 0.16, tz + 0.4, dk)
	L.rod(rw, T, Vector3(0.5, 0.3, tz + 0.3), Vector3(1.7, 0.3, tz + 0.32), 0.03, L.rp(DARK), 4)
	L.rod(rw, T, Vector3(0.5, 0.3, tz + 0.3), Vector3(0.95, 0.3, tz + 0.3), 0.05, L.rp(STEEL_D), 5)
	L.bx(rw, T, 0.02, 0.4, 0.42, 0.62, tz + 0.14, tz + 0.38, L.rp(CANVAS))
	L.bx(rw, T, 0.1, 0.4, 0.02, 0.18, tz + 0.22, tz + 0.46, L.rp(DARK))
	M.dpx(rw, T, Vector3(0.41, 0.1, tz + 0.38), GLOW, Vector3(1, 0, 0))
	# crosswind sensor mast, roof vent, active-protection launcher boxes
	L.rod(pt, T, Vector3(-2.1, 0.0, 1.92), Vector3(-2.1, 0.0, 2.55), 0.025, L.rp(STEEL_D), 4)
	L.cylz(pt, T, -2.1, 0.0, 2.55, 2.66, 0.07, L.rp(DARK), 6)
	V._circle(pt, T, Vector3(-1.05, 0.0, tz + 0.02), 0.16, DARK, 8)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -1.3, -0.85, minf(s * 1.15, s * 1.42), maxf(s * 1.15, s * 1.42), tz, tz + 0.2, dk)
		for i in 2:
			M.dpx(pt, T, Vector3(-1.2 + i * 0.22, s * 1.28, tz + 0.21), HOLE, UP)
	# bustle rack: tube frame with mesh, stowed crates, jerry cans and a rolled tarp
	var bk := M.part(S, 2.05)
	var st: Array = L.rp(STEEL_D)
	for s: float in [-1.0, 1.0]:
		L.rod(bk, T, Vector3(-2.55, s * 1.45, 1.42), Vector3(-3.3, s * 1.45, 1.42), 0.03, st, 4)
		L.rod(bk, T, Vector3(-2.55, s * 1.45, 1.88), Vector3(-3.3, s * 1.45, 1.88), 0.03, st, 4)
		L.rod(bk, T, Vector3(-3.3, s * 1.45, 1.42), Vector3(-3.3, s * 1.45, 1.88), 0.03, st, 4)
		for i in 3:
			M.dline(bk, T, Vector3(-2.7 - i * 0.2, s * 1.46, 1.42), Vector3(-2.7 - i * 0.2, s * 1.46, 1.88), STEEL_D, Vector3(0, s, 0))
	for z: float in [1.42, 1.88]:
		L.rod(bk, T, Vector3(-3.3, -1.45, z), Vector3(-3.3, 1.45, z), 0.03, st, 4)
	for i in 9:
		M.dline(bk, T, Vector3(-3.31, -1.3 + i * 0.325, 1.42), Vector3(-3.31, -1.3 + i * 0.325, 1.88), STEEL_D, Vector3(-1, 0, 0))
	L.bx(bk, T, -3.22, -2.6, -1.35, -0.55, 1.4, 1.78, L.rp(CANVAS))
	M.dline(bk, T, Vector3(-3.2, -0.95, 1.79), Vector3(-2.62, -0.95, 1.79), TAN, UP)
	L.bx(bk, T, -3.2, -2.62, -0.45, 0.0, 1.4, 1.84, L.rp(Color8(84, 92, 70)))
	L.bx(bk, T, -3.2, -2.62, 0.05, 0.5, 1.4, 1.84, L.rp(Color8(84, 92, 70)))
	for yv: float in [-0.22, 0.28]:
		M.dpx(bk, T, Vector3(-2.9, yv, 1.85), HAZ, UP)
		M.dline(bk, T, Vector3(-3.1, yv, 1.85), Vector3(-2.7, yv, 1.85), HOLE, UP)
	L.cylr(bk, T, -2.92, 1.64, 0.6, 1.38, 0.2, L.rp(TAN), 8)
	for yv: float in [0.8, 1.15]:
		M.dline(bk, T, Vector3(-3.1, yv, 1.8), Vector3(-2.74, yv, 1.8), HOLE, UP)
	if float(a.get("fire", 0.0)) > 0.5:
		V._flash(gn, T, Vector3(7.6, 0.0, gz), Vector3(1, 0, 0), 1.2)
