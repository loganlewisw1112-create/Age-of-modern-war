## Art upgrade batch 1 (2026-12-11): AWACS, Attack Helicopter, Strike Jet. Same standard as the approved pilots.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const U = preload("upg_models.gd")

const UP := Vector3(0, 0, 1)
const ROT := Color(0.80, 0.84, 0.80, 0.20)
const BLUR := Color(0.16, 0.17, 0.16, 0.40)
const FLAME := Color8(255, 170, 70)
const FLAME_C := Color8(255, 236, 170)
const MISSILE := Color8(196, 198, 190)


# ---------------------------------------------------------------- shared skin helpers (any section table)
## Section table rows: [f, half width, centre z, half height], f descending.
static func sec(SC: Array, fx: float) -> Array:
	for i in SC.size() - 1:
		var a: Array = SC[i]
		var b: Array = SC[i + 1]
		if fx <= float(a[0]) and fx >= float(b[0]):
			var t := (float(a[0]) - fx) / (float(a[0]) - float(b[0]))
			return [lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]
	var e: Array = SC[SC.size() - 1] if fx < float(SC[SC.size() - 1][0]) else SC[0]
	return [e[1], e[2], e[3]]


static func sp(SC: Array, fx: float, deg: float, s: float, out := 0.03) -> Vector3:
	var e := sec(SC, fx)
	var an := deg_to_rad(deg)
	return Vector3(fx, s * cos(an) * (float(e[0]) + out), float(e[1]) + sin(an) * (float(e[2]) + out))


static func sn(deg: float, s: float) -> Vector3:
	return Vector3(0, s * cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))


static func sv(SC: Array, i: int, deg: float) -> Vector3:
	var e: Array = SC[i]
	var an := deg_to_rad(deg)
	return Vector3(float(e[0]), cos(an) * float(e[1]), float(e[2]) + sin(an) * float(e[3]))


static func top(SC: Array, fx: float, yv := 0.0) -> Vector3:
	var e := sec(SC, fx)
	return Vector3(fx, yv, float(e[1]) + float(e[2]) * sqrt(maxf(0.0, 1.0 - pow(yv / float(e[0]), 2.0))) + 0.03)


static func body(pt: Dictionary, T: Dictionary, SC: Array, rp: Array, n: int, from := 0, to := -1) -> void:
	var secs: Array = []
	var last := SC.size() - 1 if to < 0 else to
	for i in range(from, last + 1):
		var e: Array = SC[i]
		secs.append([float(e[0]), V._ell(float(e[1]), float(e[2]), float(e[3]), n)])
	M.loft(pt, T, secs, rp)


## Frame seams with rivet rows and stringers along a lofted body.
static func skin(pt: Dictionary, T: Dictionary, SC: Array, frames: Array, strs: Array, f0: float, f1: float, d0 := -60.0, d1 := 72.0) -> void:
	for s: float in [-1.0, 1.0]:
		for fx: float in frames:
			for k in 6:
				var a0 := lerpf(d0, d1, k / 6.0)
				var a1 := lerpf(d0, d1, (k + 1) / 6.0)
				M.dline(pt, T, sp(SC, fx, a0, s), sp(SC, fx, a1, s), U.SEAM, sn((a0 + a1) * 0.5, s))
			U._rivets(pt, T, sp(SC, fx + 0.07, d0 + 8.0, s), sp(SC, fx + 0.07, 0.0, s), 6, sn(d0 * 0.5, s))
			U._rivets(pt, T, sp(SC, fx + 0.07, 0.0, s), sp(SC, fx + 0.07, d1 - 12.0, s), 7, sn(d1 * 0.5, s))
		for dg: float in strs:
			var n := int(absf(f0 - f1) / 0.9)
			var prev := sp(SC, f0, dg, s)
			for i in n:
				var nx := sp(SC, lerpf(f0, f1, (i + 1.0) / n), dg, s)
				M.dline(pt, T, prev, nx, U.SEAM, sn(dg, s))
				prev = nx


static func porthole(pt: Dictionary, T: Dictionary, SC: Array, fx: float, deg: float, s: float, r := 0.2) -> void:
	var c := sp(SC, fx, deg, s, 0.04)
	var pp: Array = []
	for i in 8:
		pp.append(c + Vector3(cos(TAU * i / 8.0) * r, 0, sin(TAU * i / 8.0) * r * 1.2))
	M.dpoly(pt, T, pp, U.FRAME, sn(deg, s))
	M.dpx(pt, T, c + Vector3(0.03, s * 0.01, 0.06), U.GL_SKY, sn(deg, s))
	M.dpx(pt, T, c + Vector3(-0.04, s * 0.01, -0.05), U.GL_DEEP, sn(deg, s))


static func door(pt: Dictionary, T: Dictionary, SC: Array, f0: float, f1: float, d0: float, d1: float, s: float) -> void:
	U._rect(pt, T, [sp(SC, f0, d1, s, 0.05), sp(SC, f1, d1, s, 0.05), sp(SC, f1, d0, s, 0.05), sp(SC, f0, d0, s, 0.05)], U.DARK, sn((d0 + d1) * 0.5, s))
	M.dline(pt, T, sp(SC, f1 + 0.15, -6.0, s, 0.07), sp(SC, f1 + 0.15, 4.0, s, 0.07), U.HAZ, sn(0.0, s))


## Flat wing / tail surface as a slab, with a point function for its top.
static func slab(pt: Dictionary, T: Dictionary, q: Array, th: float, rp: Array) -> void:
	M.prism(pt, T, q, Vector3(0, 0, -th), rp)


## Point on a slab's top: u along the span (q0-q1 / q3-q2), c along the chord (0 = leading edge q0-q1).
static func sq(q: Array, u: float, c: float) -> Vector3:
	return ((q[0] as Vector3).lerp(q[1], u)).lerp((q[3] as Vector3).lerp(q[2], u), c) + Vector3(0, 0, 0.02)


## Wing-top detail: spars with rivets, ribs, control-surface hinge line with breaks.
static func wing_detail(pt: Dictionary, T: Dictionary, q: Array, ribs: int, hinge: float, brk: Array, boot := true) -> void:
	for cf: float in [0.28, 0.58]:
		M.dline(pt, T, sq(q, 0.04, cf), sq(q, 0.97, cf), U.SEAM, UP)
		U._rivets(pt, T, sq(q, 0.04, cf + 0.03), sq(q, 0.97, cf + 0.03), ribs * 4, UP)
	for i in ribs:
		var u := (i + 1.0) / (ribs + 1.0)
		M.dline(pt, T, sq(q, u, 0.08), sq(q, u, hinge), U.SEAM, UP)
	M.dline(pt, T, sq(q, 0.04, hinge), sq(q, 0.97, hinge), U.DARK, UP)
	for u: float in brk:
		M.dline(pt, T, sq(q, u, hinge), sq(q, u, 1.0), U.DARK, UP)
	if boot:
		for i in 14:
			var u0 := lerpf(0.03, 0.98, i / 14.0)
			var u1 := lerpf(0.03, 0.98, (i + 1) / 14.0)
			M.dpoly(pt, T, [sq(q, u0, 0.0), sq(q, u1, 0.0), sq(q, u1, 0.07), sq(q, u0, 0.07)], U.BOOT, UP)


static func hdisc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, nb: int, ph: float, tip := true) -> void:
	if P.off():
		return
	if P.f("landed") > 0.5 and not P.a.has("spin"):      # on the ground: still blades
		for i in nb:
			var an0 := ph + TAU * i / nb
			var d0 := Vector3(cos(an0), sin(an0), 0)
			var w0 := Vector3(-sin(an0), cos(an0), 0) * maxf(0.03, r * 0.028)
			M.dpoly(pt, T, [c + d0 * (r * 0.06) + w0, c + d0 * r + w0, c + d0 * r - w0, c + d0 * (r * 0.06) - w0], Color8(46, 48, 50), Vector3(0, 0, 1))
		return
	pt = P.rpt(pt)
	ph += P.ph(nb)
	var d: Array = []
	for i in 24:
		d.append(c + Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * r)
	P.disc(pt, T, d, ROT)
	for i in nb:
		var an := ph + TAU * i / nb
		var a := Vector3(cos(an), sin(an), 0)
		var b := Vector3(cos(an + 0.1), sin(an + 0.1), 0)
		M.dpoly(pt, T, [c + a * (r * 0.08), c + a * r, c + b * r, c + b * (r * 0.08)], BLUR)
		if tip:
			M.dpx(pt, T, c + a * (r * 0.985), U.HAZ)


# ====================================================================== AWACS
## Twin-jet airborne early warning aircraft (the layout of the current sprite: swept low wing, two underwing turbofans,
## rotodome on a twin-strut pylon over the rear fuselage). Detail after the E-3 / E-7 family: black-and-white rotodome,
## blade-antenna farm, ESM fairings, air-refuelling receptacle.
const AW := [[17.2, 0.25, -0.6, 0.25], [16.2, 0.95, -0.35, 0.9], [14.6, 1.6, 0.0, 1.5], [12.6, 1.95, 0.2, 1.9], [10.0, 2.0, 0.25, 2.0],
	[-6.0, 2.0, 0.25, 2.0], [-10.5, 1.6, 0.7, 1.5], [-14.5, 0.9, 1.3, 0.8], [-17.2, 0.3, 1.7, 0.3]]
const DOME := Vector3(-3.4, 0.0, 6.2)


static func _aw_wing(s: float) -> Array:
	return [Vector3(5.2, s * 1.9, -0.75), Vector3(-5.6, s * 16.4, 0.15), Vector3(-7.9, s * 16.4, 0.15), Vector3(-3.4, s * 1.9, -0.75)]


static func awacs(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	body(pt, T, AW, sk, 12, 1)
	body(pt, T, AW, L.rp(U.DARK), 12, 0, 1)
	L.bx(pt, T, -4.6, 6.4, -2.3, 2.3, -1.75, -0.6, sk, Vector3(1.6, 1.6, 0.5))   # wing-to-body fairing
	var wg := M.part(S, 1.1)
	for s: float in [-1.0, 1.0]:
		slab(wg, T, _aw_wing(s), 0.42, sk)
		# winglet and wingtip ESM pod
		M.prism(wg, T, [Vector3(-5.9, s * 16.4, 0.15), Vector3(-7.9, s * 16.4, 0.15), Vector3(-8.5, s * 16.9, 1.9), Vector3(-7.6, s * 16.9, 1.9)], Vector3(0, s * -0.12, 0), sk)
		L.cylf(wg, T, -8.6, -5.2, 0.24, 0.0, dk, 8, {}, -1.0, s * 16.45)
		# tailplane
		slab(wg, T, [Vector3(-13.0, s * 0.5, 1.7), Vector3(-16.2, s * 6.6, 2.1), Vector3(-17.6, s * 6.6, 2.1), Vector3(-17.0, s * 0.5, 1.7)], 0.25, sk)
	# fin
	M.prism(wg, T, [Vector3(-10.6, 0.2, 2.1), Vector3(-16.0, 0.2, 8.6), Vector3(-18.0, 0.2, 8.6), Vector3(-17.2, 0.2, 2.0)], Vector3(0, -0.4, 0), sk)
	M.prism(wg, T, [Vector3(-6.5, 0.1, 2.2), Vector3(-10.6, 0.1, 2.1), Vector3(-11.9, 0.1, 3.7)], Vector3(0, -0.2, 0), sk)
	_aw_engines(S, T)
	_aw_dome(S, T, a)
	_aw_detail(S, T)


static func _aw_engines(S: Array, T: Dictionary) -> void:
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:
		var pt := M.part(S, 1.3)
		var y := s * 5.9
		var zc := -2.05
		L.cylf(pt, T, 0.4, 4.4, 1.08, zc, sk, 14, {}, -1.0, y)                 # fan cowl
		L.cylf(pt, T, 4.4, 4.75, 1.08, zc, L.rp(U.STEEL), 14, {}, 0.98, y)     # polished intake lip
		L.cylf(pt, T, -1.6, 0.4, 0.62, zc, dk, 12, {}, 1.0, y)                 # core cowl
		L.cylf(pt, T, -2.5, -1.6, 0.3, zc, L.rp(U.DARK), 10, {}, 0.6, y)       # exhaust plug
		var fan: Array = []
		for i in 14:
			fan.append(Vector3(4.77, y + cos(TAU * i / 14.0) * 0.9, zc + sin(TAU * i / 14.0) * 0.9))
		M.dpoly(pt, T, fan, U.HOLE, Vector3(1, 0, 0))
		for i in 9:   # fan blades and the spinner with its spiral mark
			var an := TAU * i / 9.0
			M.dline(pt, T, Vector3(4.78, y + cos(an) * 0.2, zc + sin(an) * 0.2), Vector3(4.78, y + cos(an + 0.3) * 0.85, zc + sin(an + 0.3) * 0.85), U.STEEL_D, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(4.8, y, zc), U.STEEL, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(4.8, y + 0.08, zc + 0.05), U.WHITE, Vector3(1, 0, 0))
		for fx: float in [1.4, 2.6, 3.6]:
			L.ring(pt, T, fx, zc, 1.08, U.SEAM, 16, y)
		U._rivets(pt, T, Vector3(0.6, y, zc + 1.1), Vector3(4.2, y, zc + 1.1), 12, UP)
		for sd: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(2.0, y + sd * 1.1, zc - 0.2), Vector3(3.4, y + sd * 1.1, zc - 0.2), U.STENCIL, Vector3(0, sd, 0))   # cowl latch line
			M.dpoly(pt, T, [Vector3(3.9, y + sd * 1.1, zc + 0.1), Vector3(4.2, y + sd * 1.1, zc + 0.1), Vector3(4.05, y + sd * 1.1, zc + 0.4)], U.RED, Vector3(0, sd, 0))   # intake danger mark
		L.bx(pt, T, -0.6, 3.2, y - 0.14, y + 0.14, zc + 0.9, -0.6, dk, Vector3(0.9, 0.2, 0.0))   # pylon
		M.dline(pt, T, Vector3(-1.5, y, zc + 0.64), Vector3(-2.4, y, zc + 0.5), U.STAIN, UP)


static func _aw_dome(S: Array, T: Dictionary, a: Dictionary) -> void:
	var pt := M.part(S, 1.5)
	var dk: Array = L.rp(U.DARK)
	var c := DOME
	for s: float in [-1.0, 1.0]:   # twin struts, braced
		M.prism(pt, T, [Vector3(c.x + 1.4, s * 1.2, 2.1), Vector3(c.x - 1.3, s * 1.2, 2.1), Vector3(c.x - 0.6, s * 0.75, c.z - 0.6), Vector3(c.x + 0.8, s * 0.75, c.z - 0.6)],
			Vector3(0, s * -0.16, 0), L.rp(U.HULL))
		M.dline(pt, T, Vector3(c.x + 0.9, s * 1.12, 2.6), Vector3(c.x + 0.6, s * 0.86, c.z - 1.0), U.SEAM, Vector3(0, s, 0))
		U._rivets(pt, T, Vector3(c.x - 0.9, s * 1.14, 2.5), Vector3(c.x - 0.4, s * 0.84, c.z - 0.9), 8, Vector3(0, s, 0))
	L.cylz(pt, T, c.x, 0.0, c.z - 0.75, c.z - 0.15, 1.3, L.rp(U.HULL_D), 12)   # turntable
	L.cylz(pt, T, c.x, 0.0, c.z - 0.5, c.z, 3.3, dk, 24, {}, 4.6)
	L.cylz(pt, T, c.x, 0.0, c.z, c.z + 0.5, 4.6, dk, 24, {}, 3.3)
	var ang := float(a.get("dome", 0.5))
	var u := Vector3(cos(ang), sin(ang), 0)
	var v := Vector3(-sin(ang), cos(ang), 0)
	var tz := Vector3(0, 0, c.z + 0.52)
	var o := Vector3(c.x, 0, 0) + tz
	M.dpoly(pt, T, [o + u * 3.25 - v * 0.75, o + u * 3.25 + v * 0.75, o - u * 3.25 + v * 0.75, o - u * 3.25 - v * 0.75], U.WHITE, UP)   # white radar band
	M.dline(pt, T, o + u * 3.2, o - u * 3.2, U.STENCIL.darkened(0.25), UP)
	for i in 24:   # team-colour rim, rim rivets
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		var n := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.4)
		M.dpoly(pt, T, [Vector3(c.x + cos(a0) * 4.5, sin(a0) * 4.5, c.z + 0.12), Vector3(c.x + cos(a1) * 4.5, sin(a1) * 4.5, c.z + 0.12),
			Vector3(c.x + cos(a1) * 4.62, sin(a1) * 4.62, c.z - 0.02), Vector3(c.x + cos(a0) * 4.62, sin(a0) * 4.62, c.z - 0.02)], U.TEAMG, n, true)
		M.dpx(pt, T, Vector3(c.x + cos(a0) * 3.6, sin(a0) * 3.6, c.z + 0.42), U.RIVET, UP)
	M.dpx(pt, T, o + Vector3(0, 0, 0.02), U.RED, UP)


static func _aw_detail(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1.02)
	skin(pt, T, AW, [12.6, 11.0, 9.4, 7.8, 6.2, 4.6, 3.0, 1.4, -0.2, -1.8, -3.4, -5.0, -6.6, -8.4, -10.5, -12.6], [40.0, -20.0], 12.4, -12.0)
	var ref := Vector3(13.5, 0, 0.1)
	for d: Array in [[75.0, 105.0], [45.0, 75.0], [15.0, 45.0], [105.0, 135.0], [135.0, 165.0]]:   # flight-deck glazing
		var q := [sv(AW, 3, d[1]).lerp(sv(AW, 2, d[1]), 0.35), sv(AW, 3, d[0]).lerp(sv(AW, 2, d[0]), 0.35), sv(AW, 2, d[0]), sv(AW, 2, d[1])]
		var n := U._pane(pt, T, q, ref)
		if d[0] >= 45.0 and d[1] <= 135.0:
			var b: Vector3 = (q[3] as Vector3).lerp(q[2], 0.5) + n * 0.06
			M.dline(pt, T, b, b + ((q[0] as Vector3).lerp(q[1], 0.35) - b) * 0.6, U.FRAME, n)
	for d: Array in [[15.0, 45.0], [135.0, 165.0]]:
		U._pane(pt, T, [sv(AW, 4, d[1]).lerp(sv(AW, 3, d[1]), 0.6), sv(AW, 4, d[0]).lerp(sv(AW, 3, d[0]), 0.6), sv(AW, 3, d[0]).lerp(sv(AW, 4, d[0]), 0.06),
			sv(AW, 3, d[1]).lerp(sv(AW, 4, d[1]), 0.06)], Vector3(11.5, 0, 0.2), false)
	for i in 12:   # radome joint
		M.dline(pt, T, sv(AW, 1, 15.0 + 30.0 * i) + Vector3(0.02, 0, 0), sv(AW, 1, 45.0 + 30.0 * i) + Vector3(0.02, 0, 0), U.SEAM,
			Vector3(0.4, cos(deg_to_rad(30.0 + 30.0 * i)), sin(deg_to_rad(30.0 + 30.0 * i))))
	for s: float in [-1.0, 1.0]:
		for fx: float in [8.6, 2.2, -7.4]:   # few cabin windows: a mission aircraft
			porthole(pt, T, AW, fx, 16.0, s)
		door(pt, T, AW, 11.6, 10.6, -42.0, 20.0, s)
		door(pt, T, AW, -8.0, -9.0, -36.0, 22.0, s)
		for i in 4:   # unit number, formation strips
			M.dline(pt, T, sp(AW, -10.2 - i * 0.24, 6.0, s, 0.05), sp(AW, -10.2 - i * 0.24, 22.0, s, 0.05), U.STENCIL, sn(14.0, s))
		M.dline(pt, T, sp(AW, 6.4, 38.0, s, 0.05), sp(AW, 5.0, 38.0, s, 0.05), U.FORM, sn(38.0, s))
		M.dline(pt, T, sp(AW, -6.8, 38.0, s, 0.05), sp(AW, -8.0, 38.0, s, 0.05), U.FORM, sn(38.0, s))
		# cheek ESM fairings on the forward fuselage, with dielectric panels
		L.bx(pt, T, 12.9, 14.3, minf(s * 1.7, s * 2.15), maxf(s * 1.7, s * 2.15), -0.5, 0.25, L.rp(U.HULL_D), Vector3(0.4, 0.4, 0.1))
		M.dpoly(pt, T, [Vector3(13.15, s * 2.17, -0.35), Vector3(14.0, s * 2.17, -0.35), Vector3(14.0, s * 2.17, 0.1), Vector3(13.15, s * 2.17, 0.1)], U.DARK, Vector3(0, s, 0))
		# wing: detail, flap tracks, spoilers, team tip, lights
		var q := _aw_wing(s)
		wing_detail(pt, T, q, 8, 0.72, [0.12, 0.34, 0.56, 0.78, 0.96])
		for i in 3:
			U._rect(pt, T, [sq(q, 0.2 + i * 0.16, 0.6), sq(q, 0.33 + i * 0.16, 0.6), sq(q, 0.33 + i * 0.16, 0.7), sq(q, 0.2 + i * 0.16, 0.7)], U.SEAM, UP)   # spoiler panels
			M.dline(pt, T, sq(q, 0.18 + i * 0.2, 0.8), sq(q, 0.18 + i * 0.2, 1.0) + Vector3(-0.5, 0, 0), U.STEEL_D, UP)                                       # flap-track fairings
		U._rect(pt, T, [sq(q, 0.02, 0.14), sq(q, 0.14, 0.14), sq(q, 0.14, 0.66), sq(q, 0.02, 0.66)], U.HOLE, UP)   # overwing exit walkway
		M.dpoly(pt, T, [sq(q, 0.94, 0.1), sq(q, 0.995, 0.1), sq(q, 0.995, 0.9), sq(q, 0.94, 0.9)], U.TEAMG, UP, true)
		M.dpx(pt, T, Vector3(-5.5, s * 16.7, 0.05), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		M.dline(pt, T, sq(q, 0.5, 0.45), sq(q, 0.58, 0.45), U.FORM, UP)
		# winglet team mark, tailplane lines
		M.dpoly(pt, T, [Vector3(-7.2, s * 16.75, 0.9), Vector3(-7.9, s * 16.75, 0.9), Vector3(-8.3, s * 16.92, 1.8), Vector3(-7.7, s * 16.92, 1.8)], U.TEAMG, Vector3(0, s, 0.2), true)
		var tq := [Vector3(-13.0, s * 0.5, 1.7), Vector3(-16.2, s * 6.6, 2.1), Vector3(-17.6, s * 6.6, 2.1), Vector3(-17.0, s * 0.5, 1.7)]
		wing_detail(pt, T, tq, 3, 0.68, [0.5])
		# fin: team colour, rudder, boot, tip
		var nl := Vector3(0, s, 0)
		var yy := s * 0.22
		M.dpoly(pt, T, [Vector3(-11.9, yy, 3.2), Vector3(-16.0, yy, 8.1), Vector3(-16.85, yy, 8.1), Vector3(-16.4, yy, 3.2)], U.TEAMG, nl, true)
		M.dline(pt, T, Vector3(-16.5, yy, 2.4), Vector3(-17.0, yy, 8.5), U.DARK, nl)
		M.dline(pt, T, Vector3(-16.6, yy, 5.0), Vector3(-17.75, yy, 5.0), U.SEAM, nl)
		M.dline(pt, T, Vector3(-10.8, yy, 2.2), Vector3(-16.1, yy, 8.55), U.BOOT, nl)
		M.dline(pt, T, Vector3(-10.95, yy, 2.2), Vector3(-16.25, yy, 8.55), U.BOOT, nl)
		M.dpoly(pt, T, [Vector3(-16.05, yy, 8.25), Vector3(-18.0, yy, 8.25), Vector3(-18.0, yy, 8.58), Vector3(-16.0, yy, 8.58)], U.DARK, nl)
		U._rivets(pt, T, Vector3(-12.6, yy, 2.8), Vector3(-16.3, yy, 2.8), 10, nl)
		L.rod(pt, T, Vector3(16.1, s * 0.8, -0.25), Vector3(16.7, s * 0.83, -0.28), 0.025, L.rp(U.STEEL), 3)   # pitot probes
	# antenna farm along the spine and belly, refuelling receptacle, satcom fairing, beacons
	for fx: float in [9.2, 7.0, 4.6, 2.0, 0.2, -7.6]:
		L.beam(pt, T, top(AW, fx), top(AW, fx - 0.2) + Vector3(0, 0, 0.5), 0.05, 0.3, L.rp(U.DARK))
	for fx: float in [8.0, 3.4, -1.0, -5.6, -8.4]:
		L.beam(pt, T, Vector3(fx, 0.0, -1.75), Vector3(fx - 0.2, 0.0, -2.2), 0.05, 0.3, L.rp(U.DARK))
	U._rect(pt, T, [top(AW, 11.6, -0.3), top(AW, 10.4, -0.3), top(AW, 10.4, 0.3), top(AW, 11.6, 0.3)], U.SEAM, UP)
	M.dline(pt, T, top(AW, 11.5), top(AW, 10.5), U.WHITE, UP)
	L.bx(pt, T, 5.2, 7.6, -0.5, 0.5, 2.2, 2.62, L.rp(U.PLATE), Vector3(0.8, 0.8, 0.2))   # satcom fairing
	M.dpx(pt, T, top(AW, 1.0) + Vector3(0, 0, 0.05), U.RED, UP)
	M.dpx(pt, T, Vector3(-17.0, 0.0, 8.65), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, top(AW, 9.6, s * 0.6), top(AW, -1.0, s * 0.6), Color8(84, 90, 84), UP)   # walk lane


# ====================================================================== ATTACK HELICOPTER
## Tandem-seat gunship after the AH-64E: stepped flat-plate canopy, nose sensor turret, chin 30 mm chain gun, stub wings
## with rocket pods and missile racks, twin engines with upturned exhaust suppressors, mast-mounted radar, tail rotor.
const AH := [[7.9, 0.28, -0.25, 0.28], [7.0, 0.52, -0.05, 0.55], [5.6, 0.62, 0.2, 0.85], [3.9, 0.7, 0.5, 1.15], [1.9, 0.78, 0.55, 1.2],
	[-0.8, 0.72, 0.5, 0.95], [-2.4, 0.42, 0.75, 0.5], [-7.4, 0.2, 1.05, 0.24]]


static func attack_heli(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	body(pt, T, AH, sk, 8)
	L.bx(pt, T, 1.2, 6.4, -0.95, 0.95, -0.6, 0.05, dk, Vector3(0.6, 0.4, 0.22))   # avionics cheek fairings
	# stepped canopy: flat panes on the upper facets
	var ref := Vector3(4.0, 0, 0.3)
	for i: int in [1, 2, 3]:
		for d: Array in [[67.5, 112.5], [22.5, 67.5], [112.5, 157.5]]:
			var k0 := 0.12 if i != 1 else 0.35
			var q := [sv(AH, i + 1, d[1]).lerp(sv(AH, i, d[1]), k0), sv(AH, i + 1, d[0]).lerp(sv(AH, i, d[0]), k0), sv(AH, i, d[0]).lerp(sv(AH, i + 1, d[0]), 0.1),
				sv(AH, i, d[1]).lerp(sv(AH, i + 1, d[1]), 0.1)]
			var n := U._pane(pt, T, q, ref, d[0] != 67.5)
			if d[0] != 67.5 and i >= 2:   # gunner (front) and pilot (rear) helmets
				var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
				var hp: Array = []
				var u: Vector3 = (q[1] - q[0]).normalized()
				var v: Vector3 = (q[3] - q[0]).normalized()
				for j in 8:
					hp.append(c + n * 0.05 + u * cos(TAU * j / 8.0) * 0.17 + v * sin(TAU * j / 8.0) * 0.16)
				M.dpoly(pt, T, hp, Color8(30, 36, 40), n)
				M.dpx(pt, T, c + n * 0.06 + u * 0.05 + v * 0.05, Color8(150, 120, 60), n)
	# nose sensor turret: day / night drums with glass
	var ns := M.part(S, 1.2)
	L.cylz(ns, T, 7.75, 0.0, -0.75, -0.25, 0.3, dk, 8)
	L.cylr(ns, T, 7.95, -0.45, -0.34, 0.34, 0.24, L.rp(U.DARK), 8)
	M.dpx(ns, T, Vector3(8.2, -0.14, -0.42), U.GL_SKY, Vector3(1, 0, 0))
	M.dpx(ns, T, Vector3(8.2, 0.16, -0.46), U.GLOW, Vector3(1, 0, 0))
	L.cylz(ns, T, 7.55, 0.0, 0.3, 0.6, 0.18, L.rp(U.DARK), 8)   # pilot's night sensor above the nose
	M.dpx(ns, T, Vector3(7.74, 0.0, 0.46), U.GL_GLARE, Vector3(1, 0, 0))
	# chin gun: cradle, 30 mm barrel with flash hider, ammo chute
	L.bx(ns, T, 4.1, 4.9, -0.2, 0.2, -1.05, -0.6, dk)
	L.rod(ns, T, Vector3(4.6, 0.0, -1.0), Vector3(6.5, 0.0, -1.08), 0.05, L.rp(U.DARK), 5)
	L.rod(ns, T, Vector3(6.3, 0.0, -1.07), Vector3(6.6, 0.0, -1.08), 0.075, L.rp(U.STEEL_D), 5)
	M.dline(ns, T, Vector3(4.2, 0.22, -0.7), Vector3(3.6, 0.5, -0.4), U.STEEL, Vector3(0, 1, 0))
	# engines: nacelles with particle separators, upturned exhaust suppressors
	for s: float in [-1.0, 1.0]:
		var en := M.part(S, 1.2)
		var y := s * 1.22
		L.cylf(en, T, -1.3, 1.9, 0.48, 1.0, sk, 10, {}, -1.0, y)
		L.cylf(en, T, 1.9, 2.25, 0.48, 1.0, dk, 10, {}, 0.36, y)
		M.dpoly(en, T, [Vector3(2.27, y - 0.26, 0.8), Vector3(2.27, y + 0.26, 0.8), Vector3(2.27, y + 0.26, 1.24), Vector3(2.27, y - 0.26, 1.24)], U.HOLE, Vector3(1, 0, 0))
		M.dpx(en, T, Vector3(2.29, y, 1.02), U.STEEL, Vector3(1, 0, 0))
		L.bx(en, T, -2.3, -1.2, minf(s * 0.9, s * 1.65), maxf(s * 0.9, s * 1.65), 0.75, 1.5, dk, Vector3(0.1, 0.3, 0.1))
		for i in 3:   # three exhaust outlets with heat staining
			M.dpoly(en, T, [Vector3(-2.2 + i * 0.34, s * 1.0, 1.52), Vector3(-1.95 + i * 0.34, s * 1.0, 1.52), Vector3(-1.95 + i * 0.34, s * 1.55, 1.52),
				Vector3(-2.2 + i * 0.34, s * 1.55, 1.52)], U.HOLE, UP)
		M.dline(en, T, Vector3(-2.3, s * 1.3, 1.5), Vector3(-3.0, s * 0.6, 1.25), U.STAIN, UP)
		for fx: float in [-0.4, 0.8]:
			L.ring(en, T, fx, 1.0, 0.48, U.SEAM, 10, y)
		U._hatch(en, T, [Vector3(-0.2, y + s * 0.5, 0.75), Vector3(0.6, y + s * 0.5, 0.75), Vector3(0.6, y + s * 0.5, 1.2), Vector3(-0.2, y + s * 0.5, 1.2)], Vector3(0, s, 0))
		# stub wing with pylons: rocket pod inboard, four-rail missile rack outboard, tip launcher
		var wq := [Vector3(1.9, s * 0.7, 0.25), Vector3(1.6, s * 2.9, 0.15), Vector3(0.5, s * 2.9, 0.15), Vector3(0.3, s * 0.7, 0.25)]
		slab(en, T, wq, 0.2, sk)
		M.dline(en, T, sq(wq, 0.05, 0.5), sq(wq, 0.95, 0.5), U.SEAM, UP)
		U._rivets(en, T, sq(wq, 0.05, 0.3), sq(wq, 0.95, 0.3), 8, UP)
		var wp := M.part(S, 1.25)
		L.bx(wp, T, 0.7, 1.5, s * 1.45 - 0.06, s * 1.45 + 0.06, -0.25, 0.0, dk)
		L.cylf(wp, T, 0.1, 2.1, 0.3, -0.52, L.rp(U.HULL_D), 10, {}, -1.0, s * 1.45)   # 19-tube rocket pod
		for k in 7:
			var an := TAU * k / 6.0
			var rr := 0.0 if k == 6 else 0.17
			M.dpx(wp, T, Vector3(2.12, s * 1.45 + cos(an) * rr, -0.52 + sin(an) * rr), U.HOLE, Vector3(1, 0, 0))
		L.ring(wp, T, 1.6, -0.52, 0.3, U.HAZ, 10, s * 1.45)
		L.bx(wp, T, 0.7, 1.5, s * 2.35 - 0.06, s * 2.35 + 0.06, -0.2, 0.0, dk)
		L.bx(wp, T, 0.5, 1.7, s * 2.35 - 0.3, s * 2.35 + 0.3, -0.3, -0.2, dk)
		for j in 2:
			for k in 2:
				var my := s * 2.35 + (j - 0.5) * 0.36
				var mz := -0.42 - k * 0.24
				L.cylf(wp, T, 0.35, 1.85, 0.085, mz, L.rp(MISSILE), 6, {}, -1.0, my)
				L.cylf(wp, T, 1.85, 2.05, 0.085, mz, L.rp(U.DARK), 6, {}, 0.02, my)
				M.dpx(wp, T, Vector3(1.6, my, mz + 0.09), U.HAZ, UP)
		L.cylf(wp, T, 0.4, 1.9, 0.07, 0.12, L.rp(MISSILE), 6, {}, -1.0, s * 2.98)   # wingtip air-to-air missile
		M.dpx(wp, T, Vector3(1.0, s * 3.0, 0.3), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		# main gear: trailing arm, shock strut, wheel
		var gr := M.part(S, 0.9)
		L.rod(gr, T, Vector3(3.6, s * 0.75, -0.45), Vector3(2.9, s * 1.15, -1.45), 0.07, L.rp(U.STEEL_D), 5)
		L.rod(gr, T, Vector3(3.0, s * 0.8, -0.1), Vector3(2.95, s * 1.1, -1.3), 0.045, L.rp(U.STEEL), 4)
		L.cylr(gr, T, 2.9, -1.5, s * 1.12, s * 1.36, 0.33, L.rp(U.RUBBER), 10, {"edge": false})
		L.cylr(gr, T, 2.9, -1.5, s * 1.36, s * 1.39, 0.15, L.rp(U.STEEL), 6, {"edge": false})
		# fuselage side: avionics bay doors, steps, hand holds, stencils, formation strip
		var nl := Vector3(0, s, 0.1)
		for fx: float in [1.6, 2.8, 4.0, 5.2]:
			M.dline(pt, T, Vector3(fx, s * 0.97, -0.55), Vector3(fx, s * 0.97, 0.0), U.SEAM, nl)
			M.dpx(pt, T, Vector3(fx + 0.5, s * 0.97, -0.1), U.STENCIL, nl)
		U._rivets(pt, T, Vector3(1.3, s * 0.97, -0.02), Vector3(6.2, s * 0.97, -0.02), 18, nl)
		M.dline(pt, T, Vector3(4.6, s * 0.76, 0.3), Vector3(5.0, s * 0.72, 0.3), U.HAZ, nl)
		M.dline(pt, T, Vector3(2.6, s * 0.84, 0.3), Vector3(3.0, s * 0.82, 0.3), U.HAZ, nl)
		for i in 3:
			M.dline(pt, T, sp(AH, -3.6 - i * 0.2, 0.0, s, 0.04) + Vector3(0, 0, -0.12), sp(AH, -3.6 - i * 0.2, 0.0, s, 0.04) + Vector3(0, 0, 0.12), U.STENCIL, sn(0.0, s))
		M.dline(pt, T, sp(AH, -4.6, 20.0, s, 0.04), sp(AH, -5.4, 20.0, s, 0.04), U.FORM, sn(20.0, s))
		M.dpoly(pt, T, [sp(AH, -5.9, -30.0, s, 0.04), sp(AH, -6.3, -30.0, s, 0.04), sp(AH, -6.3, 40.0, s, 0.04), sp(AH, -5.9, 40.0, s, 0.04)], U.TEAMG, sn(5.0, s), true)   # tail-boom team band
	skin(pt, T, AH, [1.9, 0.6, -0.8, -2.4, -3.6, -4.8, -6.0], [10.0], 1.6, -7.2, -50.0, 70.0)
	# rotor mast, swashplate, hub, four blades turning, mast-mounted radar dome
	var rt := M.part(S, 1.6)
	L.bx(rt, T, -0.6, 1.9, -0.5, 0.5, 1.6, 2.05, dk, Vector3(0.5, 0.5, 0.12))   # gearbox fairing
	L.cylz(rt, T, 0.7, 0.0, 2.05, 2.75, 0.17, L.rp(U.STEEL_D), 8)
	L.cylz(rt, T, 0.7, 0.0, 2.3, 2.4, 0.4, L.rp(U.DARK), 10)
	for k in 4:
		var an := 0.4 + TAU * k / 4.0
		L.rod(rt, T, Vector3(0.7 + cos(an) * 0.36, sin(an) * 0.36, 2.4), Vector3(0.7 + cos(an) * 0.3, sin(an) * 0.3, 2.72), 0.03, L.rp(U.STEEL), 3)
	L.cylz(rt, T, 0.7, 0.0, 2.72, 2.86, 0.5, L.rp(U.STEEL_D), 10)
	hdisc(rt, T, Vector3(0.7, 0, 2.8), 7.3, 4, float(a.get("rot", 0.35)))
	L.cylz(rt, T, 0.7, 0.0, 2.86, 3.15, 0.2, L.rp(U.STEEL_D), 8)
	L.cylz(rt, T, 0.7, 0.0, 3.15, 3.4, 0.5, L.rp(U.HULL_D), 12, {}, 0.72)
	L.cylz(rt, T, 0.7, 0.0, 3.4, 3.72, 0.72, L.rp(U.HULL_D), 12, {}, 0.4)
	# tail: swept fin (team colour), stabilator, tail rotor on the left, tail wheel
	var tl := M.part(S, 1.3)
	M.prism(tl, T, [Vector3(-6.3, 0.1, 1.2), Vector3(-7.7, 0.1, 3.9), Vector3(-8.5, 0.1, 3.9), Vector3(-7.9, 0.1, 0.9)], Vector3(0, -0.2, 0), sk)
	# fin team colour round its leading edge and tip: seen from the front, where the main rotor covers everything lower
	M.dpoly(tl, T, [Vector3(-6.83, -0.1, 2.3), Vector3(-6.83, 0.1, 2.3), Vector3(-7.68, 0.1, 3.93), Vector3(-7.68, -0.1, 3.93)], U.TEAMG, Vector3(0.89, 0, 0.46), true)
	M.dpoly(tl, T, [Vector3(-7.7, -0.1, 3.92), Vector3(-7.7, 0.1, 3.92), Vector3(-8.4, 0.1, 3.92), Vector3(-8.4, -0.1, 3.92)], U.TEAMG, UP, true)
	for s: float in [-1.0, 1.0]:
		M.dpoly(tl, T, [Vector3(-6.9, s * 0.12, 1.7), Vector3(-7.8, s * 0.12, 3.6), Vector3(-8.3, s * 0.12, 3.6), Vector3(-7.9, s * 0.12, 1.7)], U.TEAMG, Vector3(0, s, 0), true)
		M.dline(tl, T, Vector3(-7.95, s * 0.12, 1.0), Vector3(-8.4, s * 0.12, 3.8), U.DARK, Vector3(0, s, 0))
		slab(tl, T, [Vector3(-7.0, s * 0.1, 0.75), Vector3(-7.3, s * 1.7, 0.75), Vector3(-8.2, s * 1.7, 0.75), Vector3(-8.2, s * 0.1, 0.75)], 0.1, sk)
		M.dline(tl, T, Vector3(-7.7, s * 0.2, 0.77), Vector3(-7.8, s * 1.65, 0.77), U.SEAM, UP)
	L.cylr(tl, T, -7.9, 3.1, -0.14, -0.42, 0.12, L.rp(U.STEEL_D), 6)
	var td: Array = []
	for i in 16:
		td.append(Vector3(-7.9 + cos(TAU * i / 16.0) * 1.4, -0.44, 3.1 + sin(TAU * i / 16.0) * 1.4))
	P.disc(tl, T, td, ROT)
	for k in 4:
		var an := 0.5 + P.ph(4) + TAU * k / 4.0 + (0.5 if k % 2 == 1 else 0.0)
		P.bl(tl, T, Vector3(-7.9, -0.44, 3.1), Vector3(-7.9 + cos(an) * 1.35, -0.44, 3.1 + sin(an) * 1.35), BLUR)
	M.dpx(tl, T, Vector3(-8.5, 0.0, 3.95), U.RED, UP)
	L.rod(tl, T, Vector3(-7.2, 0.0, 0.85), Vector3(-7.5, 0.0, 0.2), 0.04, L.rp(U.STEEL_D), 4)
	L.cylr(tl, T, -7.55, 0.1, -0.09, 0.09, 0.17, L.rp(U.RUBBER), 8, {"edge": false})
	# wire cutters, antennas, flare dispensers on the boom
	L.beam(pt, T, Vector3(6.2, 0.0, 1.05), Vector3(6.5, 0.0, 1.45), 0.04, 0.16, L.rp(U.DARK))
	L.beam(pt, T, Vector3(5.2, 0.0, -0.6), Vector3(5.5, 0.0, -1.0), 0.04, 0.16, L.rp(U.DARK))
	L.beam(pt, T, Vector3(-3.4, 0.0, 1.3), Vector3(-3.6, 0.0, 1.7), 0.04, 0.2, L.rp(U.DARK))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -5.0, -4.4, minf(s * 0.3, s * 0.52), maxf(s * 0.3, s * 0.52), 0.75, 1.05, dk)
		for i in 3:
			M.dpx(pt, T, Vector3(-4.9 + i * 0.2, s * 0.54, 0.9), U.HOLE, Vector3(0, s, 0))


# ====================================================================== STRIKE JET
## Twin-engine, twin-tail strike fighter after the F-15E: two-seat bubble canopy, side intakes, cropped delta wing,
## conformal tanks, bombs and missiles on wing pylons, afterburners lit.
const SJ := [[9.9, 0.06, 0.0, 0.06], [8.6, 0.42, 0.02, 0.4], [7.2, 0.72, 0.05, 0.72], [5.6, 0.95, 0.1, 0.95], [3.2, 1.0, 0.1, 0.95]]
const CAN := [[7.6, 0.08, 0.75, 0.08], [7.0, 0.42, 0.95, 0.38], [5.8, 0.55, 1.12, 0.5], [4.4, 0.52, 1.1, 0.46], [3.3, 0.3, 0.95, 0.22]]


static func _sj_wing(s: float) -> Array:
	return [Vector3(2.4, s * 1.9, 0.35), Vector3(-3.2, s * 6.6, 0.3), Vector3(-4.7, s * 6.6, 0.3), Vector3(-5.2, s * 1.9, 0.35)]


static func strike_jet(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	body(pt, T, SJ, sk, 10, 1)
	body(pt, T, SJ, L.rp(U.DARK), 10, 0, 1)                                                # radome
	L.bx(pt, T, -6.6, 3.6, -1.95, 1.95, -0.75, 0.45, sk, Vector3(1.4, 0.5, 0.25))         # centre body
	L.bx(pt, T, -4.2, 3.2, -0.8, 0.8, 0.4, 0.82, sk, Vector3(1.6, 2.2, 0.3))              # spine
	for s: float in [-1.0, 1.0]:
		# raked intake with splitter gap, conformal tank along the flank
		L.bx(pt, T, 2.6, 5.3, minf(s * 0.98, s * 1.95), maxf(s * 0.98, s * 1.95), -0.75, 0.42, sk, Vector3(0.0, 0.0, 0.0))
		M.dpoly(pt, T, [Vector3(5.32, s * 1.08, -0.68), Vector3(5.32, s * 1.88, -0.68), Vector3(5.32, s * 1.88, 0.34), Vector3(5.32, s * 1.08, 0.34)], U.HOLE, Vector3(1, 0, 0))
		M.dline(pt, T, Vector3(5.33, s * 1.08, 0.36), Vector3(5.33, s * 1.9, 0.36), U.STEEL, Vector3(1, 0, 0))
		M.dpoly(pt, T, [Vector3(4.7, s * 1.97, -0.2), Vector3(5.1, s * 1.97, -0.2), Vector3(4.9, s * 1.97, 0.15)], U.RED, Vector3(0, s, 0))
		L.bx(pt, T, -4.6, 2.4, minf(s * 1.95, s * 2.3), maxf(s * 1.95, s * 2.3), -0.8, 0.1, dk, Vector3(1.6, 1.2, 0.18))
	var wg := M.part(S, 1.1)
	for s: float in [-1.0, 1.0]:
		slab(wg, T, _sj_wing(s), 0.22, sk)
		slab(wg, T, [Vector3(-5.6, s * 1.95, 0.2), Vector3(-7.6, s * 4.4, 0.2), Vector3(-8.6, s * 4.4, 0.2), Vector3(-8.2, s * 1.95, 0.2)], 0.16, sk)   # stabilator
		M.prism(wg, T, [Vector3(-4.4, s * 1.55, 0.4), Vector3(-6.7, s * 1.55, 3.5), Vector3(-7.9, s * 1.55, 3.5), Vector3(-7.7, s * 1.55, 0.4)], Vector3(0, s * -0.16, 0), sk)   # fin
	# engines: nozzles with petals, afterburner flame
	var ab := float(a.get("burn", 1.0))
	for s: float in [-1.0, 1.0]:
		var en := M.part(S, 1.2)
		var y := s * 0.82
		L.cylf(en, T, -7.3, -6.4, 0.6, -0.1, L.rp(U.STEEL_D), 12, {}, 0.72, y)
		L.cylf(en, T, -8.0, -7.3, 0.5, -0.1, L.rp(U.DARK), 12, {}, 0.6, y)
		for k in 12:
			var an := TAU * k / 12.0
			M.dline(en, T, Vector3(-7.3, y + cos(an) * 0.62, -0.1 + sin(an) * 0.62), Vector3(-8.0, y + cos(an) * 0.52, -0.1 + sin(an) * 0.52), U.HOLE, Vector3(0, cos(an), sin(an)))
		if ab > 0.0:
			var fl := M.part(S, 1.25)
			L.cylf(fl, T, -9.6, -8.0, 0.1, -0.1, [FLAME, FLAME, FLAME, FLAME, FLAME], 8, {"edge": false}, 0.42, y)
			L.cylf(fl, T, -8.9, -8.0, 0.06, -0.1, [FLAME_C, FLAME_C, FLAME_C, FLAME_C, FLAME_C], 6, {"edge": false}, 0.26, y)
	# canopy: two-seat bubble with bow frame, glare, both helmets
	var cn := M.part(S, 1.4)
	var secs: Array = []
	for e: Array in CAN:
		secs.append([float(e[0]), V._ell(float(e[1]), float(e[2]), float(e[3]), 8)])
	M.loft(cn, T, secs, L.rp(U.GL_MID), {"glass": true})
	for fx: float in [7.0, 5.15]:
		for k in 5:
			var a0 := lerpf(0.0, 180.0, k / 5.0)
			var a1 := lerpf(0.0, 180.0, (k + 1) / 5.0)
			M.dline(cn, T, sp(CAN, fx, a0, 1.0, 0.02), sp(CAN, fx, a1, 1.0, 0.02), U.FRAME, sn((a0 + a1) * 0.5, 1.0))
	for s: float in [-1.0, 1.0]:
		var prev := sp(CAN, 7.5, -10.0, s, 0.02)
		for i in 8:
			var nx := sp(CAN, lerpf(7.5, 3.4, (i + 1) / 8.0), -10.0, s, 0.02)
			M.dline(cn, T, prev, nx, U.FRAME, sn(0.0, s))
			prev = nx
		M.dline(cn, T, sp(CAN, 6.6, 55.0, s, 0.03), sp(CAN, 5.5, 60.0, s, 0.03), U.GL_GLARE, sn(55.0, s))
		M.dline(cn, T, sp(CAN, 4.9, 55.0, s, 0.03), sp(CAN, 4.3, 58.0, s, 0.03), U.GL_SKY, sn(55.0, s))
	for fx: float in [6.2, 4.6]:
		var h := top(CAN, fx) + Vector3(0, 0, -0.02)
		var hp: Array = []
		for j in 8:
			hp.append(h + Vector3(cos(TAU * j / 8.0) * 0.2, sin(TAU * j / 8.0) * 0.18, 0))
		M.dpoly(cn, T, hp, Color8(30, 36, 40), UP)
		M.dpx(cn, T, h + Vector3(0.1, 0.03, 0.01), Color8(150, 120, 60), UP)
	_sj_detail(S, T)
	_sj_stores(S, T)


static func _sj_detail(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 1.05)
	skin(pt, T, SJ, [8.6, 7.2, 5.6, 4.2], [-15.0], 8.4, 3.4, -60.0, 40.0)
	for i in 10:
		M.dline(pt, T, sv(SJ, 1, 18.0 + 36.0 * i) + Vector3(0.02, 0, 0), sv(SJ, 1, 54.0 + 36.0 * i) + Vector3(0.02, 0, 0), U.SEAM,
			Vector3(0.4, cos(deg_to_rad(36.0 + 36.0 * i)), sin(deg_to_rad(36.0 + 36.0 * i))))
	L.rod(pt, T, Vector3(9.9, 0.0, 0.0), Vector3(10.5, 0.0, 0.0), 0.02, L.rp(U.STEEL), 3)   # pitot boom
	M.dpoly(pt, T, [Vector3(6.6, 1.0, 0.25), Vector3(7.3, 0.72, 0.2), Vector3(7.3, 0.72, 0.4), Vector3(6.6, 1.0, 0.45)], U.HOLE, Vector3(0.2, 1, 0.2))   # gun port, right wing root
	M.dline(pt, T, Vector3(6.4, 1.02, 0.35), Vector3(5.7, 1.0, 0.35), U.STAIN, Vector3(0, 1, 0.2))
	var z := 0.47
	# top of the body: panel grid, airbrake, refuel receptacle, vents, walk marks
	for fx: float in [2.6, 1.2, -0.4, -2.0, -3.6, -5.2]:
		M.dline(pt, T, Vector3(fx, -1.9, z), Vector3(fx, -0.85, z), U.SEAM, UP)
		M.dline(pt, T, Vector3(fx, 0.85, z), Vector3(fx, 1.9, z), U.SEAM, UP)
		U._rivets(pt, T, Vector3(fx + 0.07, 0.9, z), Vector3(fx + 0.07, 1.85, z), 5, UP)
		U._rivets(pt, T, Vector3(fx + 0.07, -1.85, z), Vector3(fx + 0.07, -0.9, z), 5, UP)
	U._rect(pt, T, [Vector3(1.6, -0.5, 0.84), Vector3(-1.4, -0.45, 0.84), Vector3(-1.4, 0.45, 0.84), Vector3(1.6, 0.5, 0.84)], U.DARK, UP)   # dorsal airbrake
	M.dline(pt, T, Vector3(0.1, -0.47, 0.84), Vector3(0.1, 0.47, 0.84), U.SEAM, UP)
	U._rect(pt, T, [Vector3(1.9, -1.5, z), Vector3(1.2, -1.5, z), Vector3(1.2, -1.1, z), Vector3(1.9, -1.1, z)], U.HAZ, UP)                    # refuel receptacle door
	for i in 5:
		M.dline(pt, T, Vector3(-4.6 - i * 0.14, 1.0, z), Vector3(-4.6 - i * 0.14, 1.6, z), U.HOLE, UP)
		M.dline(pt, T, Vector3(-4.6 - i * 0.14, -1.6, z), Vector3(-4.6 - i * 0.14, -1.0, z), U.HOLE, UP)
	L.beam(pt, T, Vector3(2.4, 0.0, 0.82), Vector3(2.2, 0.0, 1.2), 0.04, 0.22, L.rp(U.DARK))
	L.beam(pt, T, Vector3(-3.6, 0.0, 0.55), Vector3(-3.8, 0.0, 0.9), 0.04, 0.2, L.rp(U.DARK))
	M.dpx(pt, T, Vector3(-2.0, 0.0, 0.86), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		var q := _sj_wing(s)
		wing_detail(pt, T, q, 4, 0.74, [0.08, 0.52, 0.96], false)
		U._rect(pt, T, [sq(q, 0.06, 0.12), sq(q, 0.3, 0.12), sq(q, 0.3, 0.5), sq(q, 0.06, 0.5)], U.SEAM, UP)
		M.dpoly(pt, T, [sq(q, 0.86, 0.1), sq(q, 0.99, 0.1), sq(q, 0.99, 0.9), sq(q, 0.86, 0.9)], U.TEAMG, UP, true)
		M.dpx(pt, T, Vector3(-3.5, s * 6.63, 0.22), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		M.dline(pt, T, sq(q, 0.45, 0.4), sq(q, 0.62, 0.4), U.FORM, UP)
		for i in 3:
			M.dline(pt, T, sq(q, 0.36 + i * 0.03, 0.2), sq(q, 0.36 + i * 0.03, 0.3), U.STENCIL, UP)
		var tq := [Vector3(-5.6, s * 1.95, 0.2), Vector3(-7.6, s * 4.4, 0.2), Vector3(-8.6, s * 4.4, 0.2), Vector3(-8.2, s * 1.95, 0.2)]
		M.dline(pt, T, sq(tq, 0.05, 0.4), sq(tq, 0.95, 0.4), U.SEAM, UP)
		U._rivets(pt, T, sq(tq, 0.05, 0.46), sq(tq, 0.95, 0.46), 8, UP)
		M.dline(pt, T, sq(tq, 0.0, 0.2), sq(tq, 0.0, 0.9), U.DARK, UP)
		# fins: team colour, rudder, tip pod, formation strip, number
		for sd: float in [-1.0, 1.0]:
			var yy := s * 1.55 + (0.02 if sd * s > 0.0 else -0.18) * s
			var nl := Vector3(0, sd * s, 0)
			M.dpoly(pt, T, [Vector3(-5.2, yy, 1.3), Vector3(-6.75, yy, 3.3), Vector3(-7.35, yy, 3.3), Vector3(-7.2, yy, 1.3)], U.TEAMG, nl, true)
			M.dline(pt, T, Vector3(-7.3, yy, 0.6), Vector3(-7.45, yy, 3.4), U.DARK, nl)
			M.dline(pt, T, Vector3(-5.0, yy, 0.9), Vector3(-5.9, yy, 0.9), U.FORM, nl)
			for i in 3:
				M.dline(pt, T, Vector3(-6.2 - i * 0.18, yy, 0.65), Vector3(-6.2 - i * 0.18, yy, 0.95), U.STENCIL, nl)
		L.cylf(pt, T, -8.0, -6.6, 0.09, 3.52, L.rp(U.DARK), 6, {}, -1.0, s * 1.47)
		M.dpx(pt, T, Vector3(-8.02, s * 1.47, 3.52), U.WHITE, Vector3(-1, 0, 0))
		# conformal tank seams, intake ramp seams, stencils on the flank
		var nf := Vector3(0, s, 0.1)
		for fx: float in [1.2, -0.6, -2.4]:
			M.dline(pt, T, Vector3(fx, s * 2.32, -0.75), Vector3(fx, s * 2.3, 0.05), U.SEAM, nf)
		U._rivets(pt, T, Vector3(-3.6, s * 2.31, -0.05), Vector3(2.0, s * 2.31, -0.05), 16, nf)
		M.dline(pt, T, Vector3(4.6, s * 1.97, -0.7), Vector3(4.6, s * 1.97, 0.4), U.SEAM, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(3.4, s * 1.97, -0.7), Vector3(3.4, s * 1.97, 0.4), U.SEAM, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(5.25, s * 1.0, z), Vector3(2.7, s * 1.9, z), U.SEAM, UP)
		for i in 4:
			M.dline(pt, T, Vector3(3.7 - i * 0.2, s * 1.97, -0.25), Vector3(3.7 - i * 0.2, s * 1.97, 0.05), U.STENCIL, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-6.4, s * 1.4, z), Vector3(-5.2, s * 1.2, z), U.STAIN, UP)


static func _sj_stores(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 0.9)
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:
		# wing pylon: two guided bombs and a rail missile
		var y := s * 3.9
		L.bx(pt, T, -2.6, -0.4, y - 0.08, y + 0.08, -0.25, 0.12, dk, Vector3(0.5, 0.2, 0.0))
		for j: float in [-1.0, 1.0]:
			var by := y + j * 0.3
			L.cylf(pt, T, -2.9, -0.6, 0.19, -0.5, L.rp(Color8(92, 100, 84)), 8, {}, -1.0, by)
			L.cylf(pt, T, -0.6, 0.1, 0.19, -0.5, L.rp(U.STEEL), 8, {}, 0.05, by)
			L.ring(pt, T, -1.2, -0.5, 0.19, U.HAZ, 8, by)
			for fz: float in [-1.0, 1.0]:
				M.dline(pt, T, Vector3(-2.9, by, -0.5), Vector3(-3.25, by, -0.5 + fz * 0.32), U.STEEL_D)
				M.dline(pt, T, Vector3(-2.9, by, -0.5), Vector3(-3.25, by + fz * 0.3, -0.5), U.STEEL_D)
		L.cylf(pt, T, -3.3, -0.4, 0.075, -0.05, L.rp(MISSILE), 6, {}, -1.0, s * 5.4)
		L.cylf(pt, T, -0.4, -0.1, 0.075, -0.05, L.rp(U.DARK), 6, {}, 0.02, s * 5.4)
		L.bx(pt, T, -2.6, -1.0, s * 5.4 - 0.04, s * 5.4 + 0.04, 0.0, 0.12, dk)
		# targeting pod under the intake, landing light
		L.cylf(pt, T, 2.2, 4.6, 0.2, -0.98, L.rp(U.HULL_D), 8, {}, -1.0, s * 1.45)
		M.dpx(pt, T, Vector3(4.62, s * 1.45, -0.98), U.GLOW if s > 0.0 else U.GL_SKY, Vector3(1, 0, 0))
	L.cylf(pt, T, -3.4, 1.6, 0.36, -1.15, L.rp(U.HULL), 10)       # centreline tank
	L.cylf(pt, T, 1.6, 2.8, 0.36, -1.15, L.rp(U.HULL), 10, {}, 0.05)
	L.cylf(pt, T, -4.4, -3.4, 0.08, -1.15, L.rp(U.HULL), 10, {}, 0.36)
	L.ring(pt, T, -0.6, -1.15, 0.36, U.SEAM, 10)
