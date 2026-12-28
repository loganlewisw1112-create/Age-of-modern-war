## Art upgrade batch 8 (2026-12-11): small drones. Drone Frag, Drone Strike, Drone Recon, Drone Emp, Recon-Strike UAV,
## Loyal Wingman Drone, Heavy Strike UCAV.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const K = preload("upg_models2.gd")
const U6 = preload("upg_models6.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const LGREY := Color8(168, 172, 170)
const MGREY := Color8(122, 128, 128)
const DGREY := Color8(78, 84, 86)
const COPPER := Color8(196, 128, 70)


## Fuselage of revolution along x. st = [[x, radius], ...] from nose to tail.
static func _fus(pt: Dictionary, T: Dictionary, st: Array, zc: float, col: Color, n := 10, y := 0.0) -> void:
	for i in st.size() - 1:
		L.cylf(pt, T, float(st[i + 1][0]), float(st[i][0]), float(st[i + 1][1]), zc, L.rp(col), n, {"edge": false}, float(st[i][1]), y)


## Symmetric pair of aerofoil wings. xl = leading edge at the root, c0/c1 chords, hs half span, sw sweep of the tip leading
## edge (back is positive), z root height, dz tip rise. Returns the top-surface point function inputs as an Array per side.
static func _wings(pt: Dictionary, T: Dictionary, xl: float, c0: float, c1: float, y0: float, hs: float, sw: float, z: float, dz: float, th: float, col: Color,
		team := 0.0, ail := true) -> void:
	for s: float in [-1.0, 1.0]:
		var rl := Vector3(xl, s * y0, z)
		var rt := Vector3(xl - c0, s * y0, z)
		var tl := Vector3(xl - sw, s * hs, z + dz)
		var tt := Vector3(xl - sw - c1, s * hs, z + dz)
		U6.foil(pt, T, rl, rt, tl, tt, UP, th, th * 0.5, L.rp(col), L.rp(col.darkened(0.18)))
		var tp := func(u: float, c: float) -> Vector3: return rl.lerp(tl, u).lerp(rt.lerp(tt, u), c) + Vector3(0, 0, th * 0.55 + 0.012)
		if team > 0.0:
			M.dpoly(pt, T, [tp.call(0.06, 0.15), tp.call(team, 0.15), tp.call(team, 0.8), tp.call(0.06, 0.8)], U.TEAMG, UP, true)
		if ail:
			M.dline(pt, T, tp.call(0.5, 0.72), tp.call(0.95, 0.72), col.darkened(0.4), UP)
			M.dline(pt, T, tp.call(0.5, 0.72), tp.call(0.5, 1.0), col.darkened(0.4), UP)
		M.dpx(pt, T, tl + Vector3(-c1 * 0.3, s * 0.02, th * 0.3), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))


static func _prop(pt: Dictionary, T: Dictionary, c: Vector3, r: float, ph := 0.4) -> void:
	var pd: Array = []
	for i in 12:
		pd.append(c + Vector3(0, cos(TAU * i / 12.0) * r, sin(TAU * i / 12.0) * r))
	P.disc(pt, T, pd, K.ROT)
	for k in 2:
		var an := ph + P.ph(2) + PI * k
		P.bl(pt, T, c, c + Vector3(0, cos(an) * r * 0.95, sin(an) * r * 0.95), K.BLUR)
	M.dpx(pt, T, c, U.STEEL)


static func _fin(pt: Dictionary, T: Dictionary, x0: float, x1: float, z0: float, z1: float, rake: float, y: float, col: Color, th := 0.03) -> void:
	M.prism(pt, T, [Vector3(x0, y + th * 0.5, z0), Vector3(x0 - rake, y + th * 0.5, z1), Vector3(x1 - rake * 0.4, y + th * 0.5, z1), Vector3(x1, y + th * 0.5, z0)], Vector3(0, -th, 0), L.rp(col))


# ====================================================================== DRONE FRAG
## Small fixed-wing loitering drone with a fragmentation warhead (after the Switchblade 600 / Warmate): tube body,
## pre-fragmented warhead band behind the seeker nose, straight wing, T-tail on a boom, pusher propeller.
static func drone_frag(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_fus(pt, T, [[0.78, 0.03], [0.7, 0.08], [0.2, 0.1], [-0.35, 0.09], [-0.5, 0.05]], 0.0, LGREY)
	L.cylf(pt, T, 0.42, 0.62, 0.103, 0.0, L.rp(DGREY), 10, {"edge": false}, 0.095)            # warhead band
	for k in 6:
		M.dpx(pt, T, Vector3(0.52, cos(TAU * k / 6.0) * 0.105, sin(TAU * k / 6.0) * 0.105), U.HAZ, Vector3(0, cos(TAU * k / 6.0), sin(TAU * k / 6.0)))
	M.dpx(pt, T, Vector3(0.79, 0.0, 0.0), U.GL_SKY, FWD)
	_wings(pt, T, 0.25, 0.28, 0.2, 0.0, 1.0, 0.04, 0.11, 0.04, 0.035, LGREY, 0.22)
	L.rod(pt, T, Vector3(-0.45, 0.0, 0.03), Vector3(-0.95, 0.0, 0.05), 0.025, L.rp(DGREY), 5)   # tail boom
	_fin(pt, T, -0.72, -0.98, 0.05, 0.32, 0.08, 0.0, LGREY)
	_wings(pt, T, -0.76, 0.17, 0.13, 0.0, 0.36, 0.02, 0.32, 0.0, 0.02, LGREY, 0.0, false)
	_prop(pt, T, Vector3(-0.53, 0.0, 0.0), 0.17)
	L.rod(pt, T, Vector3(0.1, 0.0, 0.1), Vector3(0.05, 0.0, 0.24), 0.008, L.rp(U.DARK), 3)       # aerial


# ====================================================================== DRONE STRIKE
## X-wing loitering munition after the Lancet-3: slim body, two sets of X wings, optical seeker in the nose, shaped-charge
## section marked with a band, pusher propeller.
static func drone_strike(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_fus(pt, T, [[0.74, 0.035], [0.66, 0.07], [0.0, 0.08], [-0.55, 0.07], [-0.68, 0.04]], 0.0, MGREY)
	L.cylf(pt, T, 0.66, 0.74, 0.07, 0.0, L.rp(U.DARK), 8, {"edge": false}, 0.05)
	M.dpx(pt, T, Vector3(0.75, 0.0, 0.0), U.GL_SKY, FWD)
	L.cylf(pt, T, 0.4, 0.52, 0.083, 0.0, L.rp(U.HAZ.darkened(0.15)), 8, {"edge": false}, 0.083)
	for e: Array in [[0.25, 0.8, 0.22], [-0.42, 0.42, 0.15]]:      # front and rear X sets
		for k in 4:
			var an := PI * 0.25 + PI * 0.5 * k
			var d := Vector3(0, cos(an), sin(an))
			var x := float(e[0])
			var q := [Vector3(x, 0, 0) + d * 0.06, Vector3(x - 0.06, 0, 0) + d * float(e[1]), Vector3(x - 0.06 - float(e[2]) * 0.7, 0, 0) + d * float(e[1]), Vector3(x - float(e[2]), 0, 0) + d * 0.06]
			var nrm := Vector3(0, -sin(an), cos(an))
			var qq: Array = []
			for p: Vector3 in q:
				qq.append(p + nrm * 0.012)
			M.prism(pt, T, qq, nrm * -0.024, L.rp(MGREY.lightened(0.08)))
			if k < 2 and x > 0.0:   # team panel on both sides of the two upper wings: one of the four faces the viewer in every heading
				for sd: float in [0.004, -0.028]:
					M.dpoly(pt, T, [qq[0].lerp(qq[1], 0.25) + nrm * sd, qq[0].lerp(qq[1], 0.85) + nrm * sd, qq[3].lerp(qq[2], 0.85) + nrm * sd, qq[3].lerp(qq[2], 0.25) + nrm * sd], U.TEAMG, nrm * signf(sd), true)
	_prop(pt, T, Vector3(-0.7, 0.0, 0.0), 0.15)


# ====================================================================== DRONE RECON
## Hand-launched recon drone after the RQ-20 Puma: pod body with a gimbal camera ball under the nose, high wing with
## raised tips, slim boom to a T-tail, tractor propeller, belly skid.
static func drone_recon(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_fus(pt, T, [[0.62, 0.04], [0.5, 0.1], [0.0, 0.12], [-0.3, 0.08], [-0.45, 0.035]], 0.0, LGREY)
	L.rod(pt, T, Vector3(-0.4, 0.0, 0.0), Vector3(-1.05, 0.0, 0.04), 0.022, L.rp(DGREY), 5)
	L.bx(pt, T, -0.1, 0.3, -0.06, 0.06, 0.1, 0.2, L.rp(LGREY))                                  # wing pylon
	_wings(pt, T, 0.34, 0.3, 0.16, 0.0, 1.1, 0.06, 0.2, 0.12, 0.035, LGREY, 0.2)
	_fin(pt, T, -0.8, -1.08, 0.04, 0.36, 0.08, 0.0, LGREY)
	_wings(pt, T, -0.84, 0.18, 0.13, 0.0, 0.38, 0.02, 0.36, 0.0, 0.02, LGREY, 0.0, false)
	_prop(pt, T, Vector3(0.64, 0.0, 0.0), 0.16)
	# gimbal: fork and ball with a lens
	L.cylz(pt, T, 0.3, 0.0, -0.2, -0.1, 0.05, L.rp(DGREY), 6, {"edge": false})
	L.cylz(pt, T, 0.3, 0.0, -0.32, -0.18, 0.085, L.rp(U.DARK), 8, {"edge": false}, 0.06)
	M.dpx(pt, T, Vector3(0.39, 0.0, -0.26), U.GL_SKY, FWD)
	L.rod(pt, T, Vector3(0.1, 0.0, -0.12), Vector3(-0.2, 0.0, -0.16), 0.012, L.rp(DGREY), 3)   # skid
	L.rod(pt, T, Vector3(-0.05, 0.0, 0.2), Vector3(-0.1, 0.0, 0.36), 0.008, L.rp(U.DARK), 3)
	M.dpx(pt, T, Vector3(0.2, 0.125, 0.02), U.STENCIL, Vector3(0, 1, 0))


# ====================================================================== DRONE EMP
## EMP drone: canard airframe carrying a white ceramic pulse emitter in the nose wound with copper coils, capacitor
## pack on the back, twin fins at the wing tips, pusher propeller.
static func drone_emp(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_fus(pt, T, [[0.45, 0.09], [0.0, 0.11], [-0.6, 0.1], [-0.75, 0.05]], 0.0, MGREY)
	# emitter: white ceramic body, three copper coil bands, dark tip
	_fus(pt, T, [[0.95, 0.06], [0.88, 0.12], [0.45, 0.13]], 0.0, U.WHITE)
	for x: float in [0.52, 0.66, 0.8]:
		L.cylf(pt, T, x, x + 0.05, 0.138, 0.0, L.rp(COPPER), 10, {"edge": false}, 0.135)
	L.cylf(pt, T, 0.95, 1.0, 0.06, 0.0, L.rp(U.DARK), 8, {"edge": false}, 0.03)
	M.dpx(pt, T, Vector3(1.01, 0.0, 0.0), Color8(150, 210, 255), FWD)
	_wings(pt, T, 0.4, 0.14, 0.1, 0.0, 0.5, 0.03, 0.02, 0.0, 0.02, MGREY.lightened(0.1), 0.0, false)   # canard
	_wings(pt, T, -0.2, 0.42, 0.24, 0.0, 1.1, 0.22, 0.03, 0.03, 0.035, MGREY.lightened(0.1), 0.22)
	for s: float in [-1.0, 1.0]:
		_fin(pt, T, -0.44, -0.68, 0.06, 0.3, 0.08, s * 1.1, MGREY)
	# capacitor pack with cable to the emitter
	L.bx(pt, T, -0.45, -0.05, -0.07, 0.07, 0.09, 0.19, L.rp(DGREY))
	M.dpx(pt, T, Vector3(-0.25, 0.0, 0.2), U.HAZ, UP)
	U6.cable(pt, T, Vector3(-0.05, 0.0, 0.17), Vector3(0.5, 0.0, 0.14), -0.02, COPPER, 4)
	_prop(pt, T, Vector3(-0.77, 0.0, 0.0), 0.17)


# ====================================================================== RECON-STRIKE UAV
## After the Bayraktar TB2: slender body with a bulged satcom nose, long straight wing, twin booms to an inverted-V
## tail, pusher propeller between the booms, sensor ball under the nose, two small missiles under the wings.
static func uav(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_fus(pt, T, [[1.2, 0.05], [1.05, 0.15], [0.7, 0.19], [0.2, 0.16], [-0.5, 0.15], [-0.72, 0.08]], 0.0, LGREY)
	M.dpoly(pt, T, [Vector3(0.95, -0.08, 0.175), Vector3(0.6, -0.08, 0.195), Vector3(0.6, 0.08, 0.195), Vector3(0.95, 0.08, 0.175)], Color8(206, 208, 204), UP)   # satcom radome panel
	_wings(pt, T, 0.25, 0.36, 0.2, 0.0, 1.7, 0.1, 0.12, 0.05, 0.04, LGREY, 0.16)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.0, s * 0.42, 0.1), Vector3(-1.2, s * 0.42, 0.12), 0.025, L.rp(MGREY), 5)       # boom
		# inverted-V tail: each surface runs from the boom end up to the centre
		var q := [Vector3(-0.95, s * 0.42, 0.12), Vector3(-1.0, 0.0, 0.5), Vector3(-1.22, 0.0, 0.5), Vector3(-1.22, s * 0.42, 0.12)]
		var nrm := Vector3(0, s * 0.67, 0.74)
		var qq: Array = []
		for p: Vector3 in q:
			qq.append(p + nrm * 0.012)
		M.prism(pt, T, qq, nrm * -0.024, L.rp(LGREY))
		# pylon and missile
		L.bx(pt, T, 0.0, 0.14, s * 0.85 - 0.015, s * 0.85 + 0.015, 0.0, 0.1, L.rp(DGREY))
		_fus(pt, T, [[0.32, 0.01], [0.26, 0.035], [-0.12, 0.035]], -0.03, U.WHITE.darkened(0.1), 6, s * 0.85)
		M.dpx(pt, T, Vector3(0.33, s * 0.85, -0.03), U.DARK, FWD)
		# main gear leg and wheel
		L.rod(pt, T, Vector3(-0.1, s * 0.12, -0.1), Vector3(-0.15, s * 0.36, -0.36), 0.015, L.rp(DGREY), 3)
		L.cylr(pt, T, -0.15, -0.38, s * 0.34, s * 0.4, 0.06, L.rp(U.RUBBER), 6, {"edge": false})
	L.rod(pt, T, Vector3(0.8, 0.0, -0.15), Vector3(0.85, 0.0, -0.36), 0.015, L.rp(DGREY), 3)
	L.cylr(pt, T, 0.85, -0.38, -0.03, 0.03, 0.05, L.rp(U.RUBBER), 6, {"edge": false})
	_prop(pt, T, Vector3(-0.75, 0.0, 0.0), 0.3)
	L.cylz(pt, T, 0.55, 0.0, -0.36, -0.16, 0.1, L.rp(U.DARK), 8, {"edge": false}, 0.07)
	M.dpx(pt, T, Vector3(0.66, 0.0, -0.28), U.GL_SKY, FWD)
	L.rod(pt, T, Vector3(0.1, 0.0, 0.16), Vector3(0.05, 0.0, 0.36), 0.008, L.rp(U.DARK), 3)
	L.rod(pt, T, Vector3(1.2, 0.0, 0.0), Vector3(1.42, 0.0, 0.0), 0.008, L.rp(U.STEEL), 3)     # pitot


# ====================================================================== LOYAL WINGMAN / UCAV
static func _jet_body(pt: Dictionary, T: Dictionary, col: Color, st: Array) -> void:
	# chined stealth body: loft of flattened hexagons
	var secs: Array = []
	for e: Array in st:
		var w := float(e[1])
		var h := float(e[2])
		secs.append([float(e[0]), PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.45, h), Vector2(w * 0.45, h), Vector2(w, 0), Vector2(w * 0.45, -h * 0.6), Vector2(-w * 0.45, -h * 0.6)])])
	M.loft(pt, T, secs, L.rp(col), {"edge": false})


## Loyal wingman after the XQ-58 Valkyrie / MQ-28: chined stealth body, dorsal air intake, swept wing, V-tail.
## Kept light grey with the team band across the wings, as on the current sprite.
static func wingman(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_jet_body(pt, T, LGREY, [[1.35, 0.02, 0.02], [0.9, 0.16, 0.1], [0.2, 0.24, 0.15], [-0.7, 0.22, 0.13], [-1.15, 0.12, 0.08]])
	_wings(pt, T, 0.3, 0.6, 0.2, 0.2, 1.2, 0.6, 0.0, 0.0, 0.035, LGREY, 0.3)
	# dorsal intake with a dark mouth, sensor window in the nose, exhaust
	M.loft(pt, T, [[0.35, PackedVector2Array([Vector2(-0.1, 0.13), Vector2(-0.07, 0.24), Vector2(0.07, 0.24), Vector2(0.1, 0.13)])], [-0.5, PackedVector2Array([Vector2(-0.12, 0.12), Vector2(-0.08, 0.22), Vector2(0.08, 0.22), Vector2(0.12, 0.12)])]], L.rp(LGREY), {"edge": false})
	M.dpoly(pt, T, [Vector3(0.36, -0.08, 0.15), Vector3(0.36, -0.06, 0.23), Vector3(0.36, 0.06, 0.23), Vector3(0.36, 0.08, 0.15)], U.HOLE, FWD)
	M.dpoly(pt, T, [Vector3(1.0, -0.05, 0.085), Vector3(0.8, -0.07, 0.105), Vector3(0.8, 0.07, 0.105), Vector3(1.0, 0.05, 0.085)], U.GL_DEEP, UP)
	L.cylf(pt, T, -1.24, -1.13, 0.07, 0.02, L.rp(U.DARK), 8, {"edge": false}, 0.09)
	for s: float in [-1.0, 1.0]:      # V-tail
		var q := [Vector3(-0.72, s * 0.14, 0.1), Vector3(-1.0, s * 0.46, 0.42), Vector3(-1.16, s * 0.46, 0.42), Vector3(-1.12, s * 0.14, 0.1)]
		var nrm := Vector3(0, s * -0.7, 0.7)
		var qq: Array = []
		for p: Vector3 in q:
			qq.append(p + nrm * 0.012)
		M.prism(pt, T, qq, nrm * -0.024, L.rp(LGREY))
		M.dline(pt, T, Vector3(0.6, s * 0.2, 0.06), Vector3(-0.6, s * 0.23, 0.08), LGREY.darkened(0.35), Vector3(0, s, 0.3))      # bay door seam
	M.dpx(pt, T, Vector3(-0.2, 0.0, 0.245), U.RED, UP)


## Heavy strike UCAV after the X-47B: tailless cranked-kite flying wing, dorsal intake, weapons-bay doors, dark grey.
static func ucav(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	_jet_body(pt, T, MGREY, [[1.1, 0.03, 0.02], [0.6, 0.26, 0.13], [-0.1, 0.4, 0.17], [-0.75, 0.34, 0.1], [-0.95, 0.2, 0.05]])
	# inner wing (kite) then outer panel
	_wings(pt, T, 0.55, 1.15, 0.5, 0.25, 0.7, 0.55, 0.0, 0.0, 0.05, MGREY, 0.0, false)
	_wings(pt, T, 0.0, 0.5, 0.16, 0.7, 1.2, 0.42, 0.0, 0.0, 0.03, MGREY, 0.0)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-0.1, s * 0.75, 0.035), Vector3(-0.28, s * 1.0, 0.03), Vector3(-0.52, s * 1.0, 0.03), Vector3(-0.42, s * 0.75, 0.035)], U.TEAMG, UP, true)
		M.dline(pt, T, Vector3(0.3, s * 0.12, -0.085), Vector3(-0.5, s * 0.12, -0.085), U.HOLE, Vector3(0, 0, -1))
		M.dline(pt, T, Vector3(0.35, s * 0.3, 0.1), Vector3(-0.6, s * 0.32, 0.08), MGREY.darkened(0.35), UP)           # panel seam
	M.loft(pt, T, [[0.5, PackedVector2Array([Vector2(-0.14, 0.12), Vector2(-0.1, 0.25), Vector2(0.1, 0.25), Vector2(0.14, 0.12)])], [-0.45, PackedVector2Array([Vector2(-0.16, 0.1), Vector2(-0.1, 0.2), Vector2(0.1, 0.2), Vector2(0.16, 0.1)])]], L.rp(MGREY), {"edge": false})
	M.dpoly(pt, T, [Vector3(0.51, -0.12, 0.14), Vector3(0.51, -0.09, 0.24), Vector3(0.51, 0.09, 0.24), Vector3(0.51, 0.12, 0.14)], U.HOLE, FWD)
	M.dpoly(pt, T, [Vector3(-0.96, -0.16, 0.0), Vector3(-0.96, -0.12, 0.06), Vector3(-0.96, 0.12, 0.06), Vector3(-0.96, 0.16, 0.0)], Color8(60, 52, 50), Vector3(-1, 0, 0))
	M.dpx(pt, T, Vector3(-0.97, 0.0, 0.03), U.HOT, Vector3(-1, 0, 0))
	M.dpoly(pt, T, [Vector3(0.85, -0.05, 0.075), Vector3(0.68, -0.08, 0.1), Vector3(0.68, 0.08, 0.1), Vector3(0.85, 0.05, 0.075)], U.GL_DEEP, UP)
	M.dpx(pt, T, Vector3(0.0, 0.0, 0.255), U.RED, UP)
