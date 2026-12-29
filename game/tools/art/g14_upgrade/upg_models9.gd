## Art upgrade batch 7 (2026-12-11): Guided Artillery, Hunter Tank, Laser Tank, MLRS (tracked), Tactical Operator APC,
## Strike-Team APC. Full scale.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const G = preload("upg_models4.gd")
const U5 = preload("upg_models5.gd")
const U6 = preload("upg_models6.gd")
const U7 = preload("upg_models7.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const OLIVE := Color8(86, 92, 74)
const HW := 1.62
const Z := 1.5


## Shared tank chassis: running gear, hull, fender line, lights, tow eyes, driver's hatch, rear plate. Returns the hull part.
static func _base(S: Array, T: Dictionary, team := true, grilles := true) -> Dictionary:
	G._run(S, T, -3.3, 3.0, 1.3, 0.56, 0.95, 6, 0.36, false)
	var pt := M.part(S, 1)
	U5._hull(pt, T, -3.4, 2.2, 3.3, HW, 0.95, Z, 0.8, 1.05)
	U5._fenders(pt, T, -3.3, 2.1, HW, 1.05, false)
	for s: float in [-1.0, 1.0]:
		var yy := s * (HW + 0.012)
		var nl := Vector3(0, s, 0)
		if team:
			M.dpoly(pt, T, [Vector3(1.2, yy, 1.12), Vector3(-2.8, yy, 1.12), Vector3(-2.8, yy, 1.28), Vector3(1.2, yy, 1.28)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(pt, T, Vector3(1.9 - i * 0.12, yy, 1.16), Vector3(1.9 - i * 0.12, yy, 1.36), U.STENCIL, nl)
		G._headlight(pt, T, Vector3(2.6, s * 1.15, 1.22))
		L.bx(pt, T, 3.25, 3.4, s * 0.8 - 0.08, s * 0.8 + 0.08, 0.72, 0.92, L.rp(U.STEEL_D))
		G._periscope(pt, T, Vector3(2.2, s * 0.22, Z - 0.02), 0.0)
	U6.hatchc(pt, T, Vector3(1.8, 0.0, Z), 0.32, 0.3)
	if grilles:
		U5._grille(pt, T, -3.2, -2.4, -1.4, -0.2, Z + 0.02)
		U5._grille(pt, T, -3.2, -2.4, 0.2, 1.4, Z + 0.02)
	U5._rear(pt, T, -3.4, HW, 0.95, Z)
	return pt


static func _cupola(pt: Dictionary, T: Dictionary, c: Vector3, r := 0.32) -> void:
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.26, r, L.rp(U.HULL_D), 10, {"edge": false})
	L.cylz(pt, T, c.x, c.y, c.z + 0.26, c.z + 0.33, r * 0.85, L.rp(U.PLATE), 10, {"edge": false})
	for k in 4:
		G._periscope(pt, T, Vector3(c.x + cos(-0.9 + k * 0.6) * (r + 0.13), c.y + sin(-0.9 + k * 0.6) * (r + 0.13), c.z), -0.9 + k * 0.6)


static func _smoke(pt: Dictionary, T: Dictionary, x: float, y: float, z: float, s: float) -> void:
	for i in 3:
		L.rod(pt, T, Vector3(x, s * (y + i * 0.07), z), Vector3(x + 0.28, s * (y + 0.13 + i * 0.1), z + 0.15), 0.04, L.rp(U.DARK), 5)


# ====================================================================== GUIDED ARTILLERY
## After the PzH 2000 / K9: tall boxy turret set to the rear, 155 mm gun with a slotted muzzle brake and fume extractor,
## muzzle-velocity radar over the barrel, satcom dome and two aerials for guided rounds, ammunition door at the rear.
static func guided_arty(S: Array, T: Dictionary, a := {}) -> void:
	var pt := _base(S, T, true, false)
	var dk: Array = L.rp(U.HULL_D)
	U5._grille(pt, T, 1.0, 1.7, 0.35, 1.4, Z + 0.02)                 # engine is at the front right on these
	L.cylz(pt, T, 0.9, 1.45, Z, Z + 0.35, 0.08, L.rp(U.DARK), 6, {"edge": false})
	M.dpx(pt, T, Vector3(0.9, 1.45, Z + 0.37), U.STAIN, UP)
	# travel lock on the glacis (folded down)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(2.5, s * 0.3, 1.32), Vector3(2.95, s * 0.12, 1.2), 0.04, L.rp(U.STEEL_D), 4)
	var Tt := M.sub(T, Vector3(-1.1, 0.0, Z), float(a.get("turret", 0.0)))
	var tu := M.part(S, 2)
	var TZ := 1.25
	L.cylz(tu, Tt, 0.0, 0.0, 0.0, 0.1, 1.3, dk, 16, {"edge": false})
	L.bx(tu, Tt, -2.2, 1.6, -1.42, 1.42, 0.08, TZ, L.rp(U.HULL), Vector3(0.5, 0.12, 0.2))
	for s: float in [-1.0, 1.0]:
		var yy := s * 1.43
		var nl := Vector3(0, s, 0.16).normalized()
		var sp := func(x: float, t: float) -> Vector3: return Vector3(x, s * (1.43 - 0.2 * t), 0.08 + (TZ - 0.08) * t)
		M.dpoly(tu, Tt, [sp.call(0.7, 0.42), sp.call(-1.9, 0.42), sp.call(-1.9, 0.6), sp.call(0.7, 0.6)], U.TEAMG, nl, true)
		U._rect(tu, Tt, [sp.call(-0.5, 0.9), sp.call(-1.3, 0.9), sp.call(-1.3, 0.68), sp.call(-0.5, 0.68)], U.DARK, nl)       # crew door
		M.dpx(tu, Tt, sp.call(-0.6, 0.78) + nl * 0.02, U.STEEL, nl)
		U._rivets(tu, Tt, sp.call(1.0, 0.08), sp.call(-2.1, 0.08), 14, nl)
		for i in 3:
			M.dline(tu, Tt, sp.call(0.4 - i * 0.12, 0.72), sp.call(0.4 - i * 0.12, 0.9), U.STENCIL, nl)
		_smoke(tu, Tt, 1.0, 1.3, 0.75, s)
		U5._box(tu, Tt, -2.15, -1.5, s * 1.25, s * 1.45, 0.1, 0.45, U.HULL_D)
	# roof: team panel, cupola + MG, loader's hatch, satcom dome, two tall aerials, GPS puck, ventilator, sight head
	M.dpoly(tu, Tt, [Vector3(-0.2, -0.5, TZ + 0.02), Vector3(-1.3, -0.5, TZ + 0.02), Vector3(-1.3, 0.5, TZ + 0.02), Vector3(-0.2, 0.5, TZ + 0.02)], U.TEAMG, UP, true)
	_cupola(tu, Tt, Vector3(0.3, -0.8, TZ))
	U5._mg(tu, Tt, Vector3(0.75, -0.8, TZ + 0.05))
	U6.hatchc(tu, Tt, Vector3(0.3, 0.8, TZ), 0.3, 0.28)
	L.cylz(tu, Tt, -1.7, -0.75, TZ, TZ + 0.12, 0.3, dk, 10, {"edge": false})
	L.cylz(tu, Tt, -1.7, -0.75, TZ + 0.12, TZ + 0.5, 0.28, L.rp(U.WHITE), 10, {"edge": false}, 0.1)
	for y: float in [-1.15, 1.15]:
		L.bx(tu, Tt, -2.05, -1.8, y - 0.12, y + 0.12, TZ, TZ + 0.25, L.rp(U.DARK))
		L.cylz(tu, Tt, -1.92, y, TZ + 0.25, TZ + 0.5, 0.05, L.rp(U.STEEL), 6, {"edge": false})
		M.dline(tu, Tt, Vector3(-1.92, y, TZ + 0.5), Vector3(-2.1, y, TZ + 2.4), U.DARK)
	L.cylz(tu, Tt, -1.0, 0.95, TZ, TZ + 0.1, 0.13, L.rp(U.WHITE.darkened(0.15)), 8, {"edge": false})
	L.cylz(tu, Tt, -1.75, 0.3, TZ, TZ + 0.14, 0.2, dk, 8, {"edge": false})
	L.bx(tu, Tt, 0.8, 1.05, 0.2, 0.55, TZ, TZ + 0.32, dk)
	M.dpx(tu, Tt, Vector3(1.06, 0.38, TZ + 0.18), U.GL_SKY, FWD)
	U6.pipe(tu, Tt, [Vector3(-1.7, -0.45, TZ + 0.05), Vector3(-0.1, -0.45, TZ + 0.05), Vector3(0.8, 0.3, TZ + 0.05)], 0.035, U.DARK)
	# rear: ammunition resupply door, rack with spare track links
	U._rect(tu, Tt, [Vector3(-2.33, -0.6, 1.0), Vector3(-2.33, 0.6, 1.0), Vector3(-2.33, 0.6, 0.2), Vector3(-2.33, -0.6, 0.2)], U.DARK, BACK)
	M.dline(tu, Tt, Vector3(-2.34, 0.0, 0.95), Vector3(-2.34, 0.0, 0.25), U.SEAM, BACK)
	for i in 4:
		M.dpx(tu, Tt, Vector3(-2.34, -1.05 + i * 0.12, 0.7), U.STEEL_D, BACK)
	# gun: mantlet with canvas boot, cradle, 155 mm barrel with fume extractor and slotted muzzle brake, MV radar
	L.bx(tu, Tt, 1.25, 1.85, -0.55, 0.55, 0.3, 1.0, dk)
	L.rod(tu, Tt, Vector3(1.8, 0.0, 0.66), Vector3(2.5, 0.0, 0.68), 0.26, L.rp(U.CANVAS.darkened(0.25)), 8)
	L.rod(tu, P.rT(Tt, 0.45), Vector3(2.4, 0.0, 0.68), Vector3(6.6, 0.0, 0.76), 0.105, L.rp(U.STEEL_D), 8)
	L.rod(tu, P.rT(Tt, 0.45), Vector3(3.9, 0.0, 0.71), Vector3(4.6, 0.0, 0.72), 0.16, L.rp(U.HULL_D), 8)
	L.rod(tu, P.rT(Tt, 0.45), Vector3(6.5, 0.0, 0.76), Vector3(7.1, 0.0, 0.77), 0.16, L.rp(U.DARK), 8)
	for i in 3:
		for e: float in [-1.0, 1.0]:
			M.dpx(tu, P.rT(Tt, 0.45), Vector3(6.62 + i * 0.16, e * 0.165, 0.77), U.HOLE, Vector3(0, e, 0))
	L.bx(tu, Tt, 1.9, 2.3, -0.18, 0.18, 0.98, 1.2, L.rp(U.DARK))
	M.dpx(tu, Tt, Vector3(2.31, 0.0, 1.1), U.GLOW, FWD)


# ====================================================================== HUNTER TANK
## Low tank destroyer after the PL-01 / CV90120: faceted unmanned turret set back, long 120 mm gun with thermal sleeve
## and bore evacuator, panoramic sight, radar panels, ribbed engine deck behind the turret as on the current sprite.
static func hunter_tank(S: Array, T: Dictionary, a := {}) -> void:
	var pt := _base(S, T, true, false)
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:      # side skirts, faceted
		L.bx(pt, T, -3.2, 2.5, minf(s * HW, s * (HW + 0.07)), maxf(s * HW, s * (HW + 0.07)), 0.6, 1.05, L.rp(U.HULL))
		for x: float in [1.2, -0.2, -1.6]:
			M.dline(pt, T, Vector3(x, s * (HW + 0.082), 0.62), Vector3(x, s * (HW + 0.082), 1.03), U.SEAM, Vector3(0, s, 0))
	# ribbed engine deck at the rear with cooling slats, exhaust outlet on the right, tow cable
	L.bx(pt, T, -3.3, -1.9, -1.45, 1.45, Z, Z + 0.1, dk)
	for i in 7:
		L.bx(pt, T, -3.2 + i * 0.19, -3.12 + i * 0.19, -1.35, 1.35, Z + 0.1, Z + 0.17, L.rp(U.HULL))
	L.bx(pt, T, -2.6, -2.0, HW - 0.05, HW + 0.12, 1.2, 1.42, dk)
	M.dpx(pt, T, Vector3(-2.62, HW + 0.04, 1.3), U.STAIN, BACK)
	U6.cable(pt, T, Vector3(-3.0, -HW - 0.1, 1.2), Vector3(-0.8, -HW - 0.1, 1.2), 0.14, U.STEEL, 8)
	# front hull: glacis ERA blocks, camera cluster
	for i in 2:
		for j in 4:
			var y := -1.2 + j * 0.62
			M.dline(pt, T, Vector3(2.45 + i * 0.4, y, 1.36 - i * 0.14), Vector3(2.45 + i * 0.4, y + 0.5, 1.36 - i * 0.14), U.SEAM, Vector3(0.35, 0, 0.94))
	M.dpx(pt, T, Vector3(3.25, 0.0, 1.0), U.GL_SKY, FWD)
	# turret
	var Tt := M.sub(T, Vector3(-0.5, 0.0, Z), float(a.get("turret", 0.0)))
	var tu := M.part(S, 2)
	var TZ := 0.78
	L.cylz(tu, Tt, 0.0, 0.0, 0.0, 0.1, 1.2, dk, 16, {"edge": false})
	L.bx(tu, Tt, -1.4, 1.5, -1.2, 1.2, 0.08, TZ, L.rp(U.HULL), Vector3(0.95, 0.2, 0.38))
	L.bx(tu, Tt, -2.1, -1.35, -0.95, 0.95, 0.2, TZ - 0.08, dk, Vector3(0.0, 0.15, 0.1))       # bustle (autoloader)
	for s: float in [-1.0, 1.0]:
		var sp := func(x: float, t: float) -> Vector3: return Vector3(x, s * (1.21 - 0.38 * t), 0.08 + (TZ - 0.08) * t)
		var nl := Vector3(0, s * 0.88, 0.47)
		M.dpoly(tu, Tt, [sp.call(0.4, 0.3), sp.call(-1.2, 0.3), sp.call(-1.2, 0.75), sp.call(0.4, 0.75)], U.TEAMG, nl, true)
		U._rect(tu, Tt, [sp.call(0.95, 0.75), sp.call(0.55, 0.75), sp.call(0.55, 0.3), sp.call(0.95, 0.3)], U.DARK, nl)       # radar panel
		_smoke(tu, Tt, -1.3, 0.98, 0.5, s)
		for i in 3:      # blow-off panels on the bustle roof
			M.dline(tu, Tt, Vector3(-2.0 + i * 0.22, s * 0.2, TZ - 0.07), Vector3(-2.0 + i * 0.22, s * 0.8, TZ - 0.07), U.SEAM, UP)
	M.dpoly(tu, Tt, [Vector3(0.1, -0.45, TZ + 0.02), Vector3(-0.9, -0.45, TZ + 0.02), Vector3(-0.9, 0.45, TZ + 0.02), Vector3(0.1, 0.45, TZ + 0.02)], U.TEAMG, UP, true)
	# roof: panoramic sight on a column, gunner's sight box, remote MG, wind sensor, hatch, aerial
	L.cylz(tu, Tt, -0.5, 0.7, TZ, TZ + 0.3, 0.13, dk, 8, {"edge": false})
	L.bx(tu, Tt, -0.66, -0.34, 0.56, 0.84, TZ + 0.3, TZ + 0.6, L.rp(U.DARK))
	M.dpx(tu, Tt, Vector3(-0.33, 0.7, TZ + 0.46), U.GL_SKY, FWD)
	L.bx(tu, Tt, 0.25, 0.55, -0.75, -0.4, TZ - 0.1, TZ + 0.22, dk)
	M.dpx(tu, Tt, Vector3(0.56, -0.58, TZ + 0.1), U.GLOW, FWD)
	U5._mg(tu, Tt, Vector3(-0.9, -0.75, TZ))
	U6.hatchc(tu, Tt, Vector3(-1.1, 0.0, TZ), 0.26, 0.24)
	L.cylz(tu, Tt, -1.9, 0.6, TZ - 0.08, TZ + 0.5, 0.025, L.rp(U.STEEL), 4, {"edge": false})
	M.dpx(tu, Tt, Vector3(-1.9, 0.6, TZ + 0.52), U.DARK, UP)
	G._whip(tu, Tt, Vector3(-1.9, -0.7, TZ - 0.08), 1.5)
	# gun: wedge mantlet, thermal sleeve in three sections with clamps, bore evacuator, muzzle reference mirror
	L.bx(tu, Tt, 0.9, 1.6, -0.42, 0.42, 0.14, 0.62, dk, Vector3(0.25, 0.0, 0.1))
	L.rod(tu, P.rT(Tt, 0.35), Vector3(1.5, 0.0, 0.4), Vector3(6.3, 0.0, 0.44), 0.085, L.rp(U.STEEL_D), 8)
	L.rod(tu, P.rT(Tt, 0.35), Vector3(1.6, 0.0, 0.4), Vector3(3.2, 0.0, 0.415), 0.125, L.rp(U.HULL), 8)
	L.rod(tu, P.rT(Tt, 0.35), Vector3(3.2, 0.0, 0.415), Vector3(4.0, 0.0, 0.42), 0.17, L.rp(U.HULL_D), 8)
	L.rod(tu, P.rT(Tt, 0.35), Vector3(4.0, 0.0, 0.42), Vector3(6.0, 0.0, 0.438), 0.115, L.rp(U.HULL), 8)
	for x: float in [2.4, 4.8, 5.6]:
		L.rod(tu, P.rT(Tt, 0.35), Vector3(x, 0.0, 0.4 + (x - 1.5) * 0.0083), Vector3(x + 0.07, 0.0, 0.4 + (x - 1.5) * 0.0083), 0.135, L.rp(U.DARK), 8)
	L.bx(tu, P.rT(Tt, 0.35), 6.1, 6.25, -0.04, 0.04, 0.52, 0.6, L.rp(U.DARK))
	L.rod(tu, Tt, Vector3(1.55, 0.3, 0.4), Vector3(2.4, 0.3, 0.41), 0.03, L.rp(U.DARK), 4)      # coaxial MG


# ====================================================================== LASER TANK
## After laser air-defence vehicles (DE M-SHORAD, Peresvet): low casemate, beam director on a pedestal yoke with a large
## lens and tracking camera, light-grey radiator bank with fans at the rear, capacitor boxes, coolant pipes and power cable.
static func laser_tank(S: Array, T: Dictionary, a := {}) -> void:
	var pt := _base(S, T, false, false)
	var dk: Array = L.rp(U.HULL_D)
	var RAD := Color8(176, 182, 184)
	var CZ := 2.05
	L.bx(pt, T, -1.3, 1.3, -1.3, 1.3, Z, CZ, L.rp(U.HULL), Vector3(0.75, 0.1, 0.3))            # casemate
	for s: float in [-1.0, 1.0]:
		var sp := func(x: float, t: float) -> Vector3: return Vector3(x, s * (1.31 - 0.3 * t), Z + (CZ - Z) * t)
		var nl := Vector3(0, s * 0.88, 0.47)
		M.dpoly(pt, T, [sp.call(0.3, 0.25), sp.call(-1.1, 0.25), sp.call(-1.1, 0.75), sp.call(0.3, 0.75)], U.TEAMG, nl, true)
		M.dline(pt, T, Vector3(1.0, s * (HW + 0.012), 1.3), Vector3(-3.2, s * (HW + 0.012), 1.3), Color8(190, 150, 70), Vector3(0, s, 0))   # high-voltage warning line
		# capacitor boxes on the fenders with cooling fins and warning diamonds
		L.bx(pt, T, -1.2, 0.2, minf(s * 1.32, s * 1.6), maxf(s * 1.32, s * 1.6), Z, Z + 0.3, dk)
		for i in 6:
			M.dline(pt, T, Vector3(-1.1 + i * 0.22, s * 1.35, Z + 0.32), Vector3(-1.1 + i * 0.22, s * 1.57, Z + 0.32), U.HOLE, UP)
		M.dpoly(pt, T, [Vector3(-0.5, s * 1.612, Z + 0.26), Vector3(-0.4, s * 1.612, Z + 0.15), Vector3(-0.5, s * 1.612, Z + 0.04), Vector3(-0.6, s * 1.612, Z + 0.15)], U.HAZ, Vector3(0, s, 0))
		# coolant pipes from the radiator bank to the director pedestal
		U6.pipe(pt, T, [Vector3(-1.5, s * 0.5, Z + 0.5), Vector3(-1.3, s * 0.5, CZ + 0.08), Vector3(-0.3, s * 0.35, CZ + 0.08)], 0.05, U.STEEL if s > 0 else Color8(96, 130, 170))
	U6.hatchc(pt, T, Vector3(0.6, -0.6, CZ), 0.28, 0.26)
	_cupola(pt, T, Vector3(0.5, 0.6, CZ), 0.28)
	# radiator bank: raised light-grey block, fin grid on top, three fans, side louvres
	var rd := M.part(S, 1.5)
	L.bx(rd, T, -3.3, -1.5, -1.4, 1.4, Z, Z + 0.55, L.rp(RAD))
	var rz := Z + 0.57
	for i in 9:
		M.dline(rd, T, Vector3(-3.2 + i * 0.2, -1.3, rz), Vector3(-3.2 + i * 0.2, 1.3, rz), RAD.darkened(0.3), UP)
	for j in 3:
		var fc := Vector3(-2.4, -0.88 + j * 0.88, rz + 0.005)
		G._circ(rd, T, fc, 0.36, U.DARK, 12)
		for k in 4:
			var an := 0.4 + TAU * k / 4.0
			M.dline(rd, T, fc, fc + Vector3(cos(an) * 0.3, sin(an) * 0.3, 0.0), RAD, UP)
		M.dpx(rd, T, fc, U.STEEL, UP)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			M.dline(rd, T, Vector3(-3.2, s * 1.412, Z + 0.1 + i * 0.11), Vector3(-1.6, s * 1.412, Z + 0.1 + i * 0.11), RAD.darkened(0.35), Vector3(0, s, 0))
	for i in 4:
		M.dline(rd, T, Vector3(-3.312, -1.3, Z + 0.1 + i * 0.11), Vector3(-3.312, 1.3, Z + 0.1 + i * 0.11), RAD.darkened(0.35), BACK)
	# beam director: turntable, pedestal, yoke, director barrel with a big lens, tracking camera, rangefinder
	var Td := M.sub(T, Vector3(-0.2, 0.0, CZ), float(a.get("turret", 0.0)))
	var bd := M.part(S, 2)
	L.cylz(bd, Td, 0.0, 0.0, 0.0, 0.14, 0.55, dk, 14, {"edge": false})
	L.cylz(bd, Td, 0.0, 0.0, 0.14, 0.75, 0.24, L.rp(U.HULL), 10, {"edge": false}, 0.2)
	for s: float in [-1.0, 1.0]:
		L.bx(bd, Td, -0.22, 0.22, minf(s * 0.5, s * 0.62), maxf(s * 0.5, s * 0.62), 0.6, 1.45, dk)
		L.cylr(bd, Td, 0.0, 1.15, s * 0.62, s * 0.68, 0.14, L.rp(U.STEEL_D), 8, {"edge": false})
	L.bx(bd, Td, -0.22, 0.22, -0.56, 0.56, 0.6, 0.76, dk)
	L.cylf(bd, Td, -0.75, 0.85, 0.44, 1.15, L.rp(U.HULL), 14, {"edge": false}, 0.44, 0.0)
	L.cylf(bd, Td, 0.85, 1.0, 0.44, 1.15, L.rp(U.DARK), 14, {"edge": false}, 0.48, 0.0)
	L.cylf(bd, Td, -0.9, -0.75, 0.3, 1.15, L.rp(U.DARK), 12, {"edge": false}, 0.44, 0.0)
	var lens: Array = []
	for k in 14:
		lens.append(Vector3(1.005, cos(TAU * k / 14.0) * 0.4, 1.15 + sin(TAU * k / 14.0) * 0.4))
	M.dpoly(bd, Td, lens, Color8(70, 150, 190), FWD)
	var core: Array = []
	for k in 10:
		core.append(Vector3(1.01, cos(TAU * k / 10.0) * 0.2, 1.15 + sin(TAU * k / 10.0) * 0.2))
	M.dpoly(bd, Td, core, Color8(150, 226, 240), FWD)
	M.dline(bd, Td, Vector3(1.015, -0.25, 1.38), Vector3(1.015, -0.08, 1.3), U.GL_GLARE, FWD)
	L.bx(bd, Td, 0.2, 0.85, -0.2, 0.2, 1.6, 1.86, L.rp(U.DARK))                               # tracking camera on top
	M.dpx(bd, Td, Vector3(0.86, -0.08, 1.73), U.GL_SKY, FWD)
	M.dpx(bd, Td, Vector3(0.86, 0.08, 1.73), U.RED, FWD)
	for x: float in [-0.4, 0.3]:
		L.cylf(bd, Td, x, x + 0.06, 0.46, 1.15, L.rp(U.STEEL_D), 14, {"edge": false}, 0.46, 0.0)
	U6.cable(bd, Td, Vector3(-0.85, 0.0, 1.0), Vector3(-0.5, 0.0, 0.15), -0.12, U.DARK, 6)     # power cable
	G._whip(pt, T, Vector3(-1.2, -1.1, CZ - 0.2), 1.3)
	M.dpx(pt, T, Vector3(-1.2, 1.1, CZ + 0.02), U.HAZ, UP)


# ====================================================================== MLRS (tracked)
## After the M270: armoured cab with three shuttered windows at the front, box launcher on a turntable behind it holding
## two six-rocket pods, twin loading booms on the cage roof, four team panels a side as on the current sprite.
static func mlrs_tracked(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.3, 3.0, 1.3, 0.56, 0.9, 6, 0.36, true)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.5
	L.bx(pt, T, -3.3, 3.1, -0.95, 0.95, 0.38, 1.0, dk)
	L.bx(pt, T, -3.4, 3.3, -hw, hw, 0.95, 1.3, sk)                                              # chassis deck
	U5._fenders(pt, T, -3.3, 3.2, hw, 1.05, false)
	# cab: flat-fronted armoured box with a sloped windscreen, three windows with louvred shutters, doors, roof hatch
	var CZ := 2.55
	L.bx(pt, T, 1.3, 3.3, -hw, hw, 1.3, 1.85, sk)
	L.bx(pt, T, 1.3, 3.3, -hw, hw, 1.85, CZ, sk, Vector3(0.5, 0.0, 0.1))
	var wf := func(y: float, t: float) -> Vector3: return Vector3(3.31 - 0.5 * t, y * (1.0 - 0.066 * t), 1.85 + (CZ - 1.85) * t)
	var fn := Vector3(0.81, 0, 0.58)
	for i in 3:
		var y0 := -1.3 + i * 0.9
		U._pane(pt, T, [wf.call(y0, 0.85), wf.call(y0 + 0.78, 0.85), wf.call(y0 + 0.78, 0.2), wf.call(y0, 0.2)], Vector3(2.0, 0, 2.0), false)
		for k in 2:      # raised shutter louvres over the top of each window
			M.dline(pt, T, wf.call(y0, 0.86 - k * 0.1) + fn * 0.03, wf.call(y0 + 0.78, 0.86 - k * 0.1) + fn * 0.03, U.HULL_D, fn)
		M.dline(pt, T, wf.call(y0 + 0.15, 0.7) + fn * 0.04, wf.call(y0 + 0.3, 0.35) + fn * 0.04, U.GL_GLARE, fn)
	for s: float in [-1.0, 1.0]:
		var yy := s * (hw + 0.012)
		var nl := Vector3(0, s, 0)
		U._rect(pt, T, [Vector3(2.9, yy, 2.4), Vector3(1.6, yy, 2.4), Vector3(1.6, yy, 1.4), Vector3(2.9, yy, 1.4)], U.SEAM, nl)       # door
		U._pane(pt, T, [Vector3(2.75, s * (hw - 0.05), 2.38), Vector3(2.0, s * (hw - 0.05), 2.38), Vector3(2.0, yy, 1.98), Vector3(2.75, yy, 1.98)], Vector3(2.3, 0, 2.0), false)
		M.dline(pt, T, Vector3(1.75, yy, 1.8), Vector3(1.95, yy, 1.8), U.STEEL, nl)
		for i in 2:
			M.dline(pt, T, Vector3(2.3, s * (hw + 0.1), 1.05 + i * 0.2), Vector3(2.6, s * (hw + 0.1), 1.05 + i * 0.2), U.STEEL_D, nl)   # steps
		G._headlight(pt, T, Vector3(3.32, s * 1.15, 1.5))
		M.dpx(pt, T, Vector3(3.31, s * 1.35, 1.2), U.HAZ, FWD)
		L.bx(pt, T, 3.3, 3.45, s * 0.8 - 0.08, s * 0.8 + 0.08, 0.7, 0.9, L.rp(U.STEEL_D))
		for i in 3:
			M.dline(pt, T, Vector3(1.0 - i * 0.12, yy, 1.0), Vector3(1.0 - i * 0.12, yy, 1.2), U.STENCIL, nl)
	U5._grille(pt, T, 1.45, 2.0, -1.2, 1.2, CZ + 0.02)
	U6.hatchc(pt, T, Vector3(2.45, 0.6, CZ), 0.26, 0.24)
	L.cylz(pt, T, 2.4, -0.9, CZ, CZ + 0.14, 0.12, L.rp(U.HAZ), 6, {"edge": false})            # beacon
	G._whip(pt, T, Vector3(1.5, -1.3, CZ), 1.3)
	L.cylz(pt, T, 1.1, 1.35, 1.3, 2.3, 0.07, L.rp(U.DARK), 6, {"edge": false})                 # exhaust stack behind the cab
	M.dpx(pt, T, Vector3(1.1, 1.35, 2.32), U.STAIN, UP)
	U5._rear(pt, T, -3.4, hw, 0.95, 1.3)
	# launcher: turntable base, cage with two pods, elevation rams, booms
	var Tl := M.sub(T, Vector3(-1.25, 0.0, 1.3), float(a.get("turret", 0.0)))
	var la := M.part(S, 2)
	var LZ0 := 0.22
	var LZ1 := 1.42
	L.cylz(la, Tl, 0.0, 0.0, 0.0, 0.2, 1.25, dk, 16, {"edge": false})
	var Tb := Tl
	Tl = P.tilt(Tl, Vector3(-1.9, 0, LZ0), P.f("lel"))
	P.rams(la, Tb, Vector3(-1.9, 0, LZ0), P.f("lel"), Vector3(0.2, 1.2, 0.12), Vector3(1.3, 1.2, LZ0))
	L.bx(la, Tl, -2.05, 2.05, -1.46, 1.46, LZ0, LZ1, sk)
	for s: float in [-1.0, 1.0]:
		var yy := s * 1.472
		var nl := Vector3(0, s, 0)
		for i in 4:      # four team panels between cage ribs
			var x := 1.9 - i * 0.98
			M.dpoly(la, Tl, [Vector3(x - 0.06, yy, LZ1 - 0.15), Vector3(x - 0.86, yy, LZ1 - 0.15), Vector3(x - 0.86, yy, LZ0 + 0.2), Vector3(x - 0.06, yy, LZ0 + 0.2)], U.TEAMG, nl, true)
			L.bx(la, Tl, x - 0.96, x - 0.9, minf(s * 1.46, s * 1.52), maxf(s * 1.46, s * 1.52), LZ0, LZ1, dk)
		L.bx(la, Tl, 1.98, 2.05, minf(s * 1.46, s * 1.52), maxf(s * 1.46, s * 1.52), LZ0, LZ1, dk)
		U._rivets(la, Tl, Vector3(2.0, yy, LZ1 - 0.06), Vector3(-2.0, yy, LZ1 - 0.06), 16, nl)
		L.rod(la, Tb, Vector3(0.9, s * 1.2, 0.05), Vector3(1.6, s * 1.2, LZ0 + 0.1), 0.07, L.rp(U.STEEL), 5)     # elevation ram
		# loading boom on the cage roof with hoist hook and its rail
		L.bx(la, Tl, -1.9, 1.7, s * 0.72 - 0.09, s * 0.72 + 0.09, LZ1, LZ1 + 0.16, dk)
		L.bx(la, Tl, -2.3, -1.9, s * 0.72 - 0.06, s * 0.72 + 0.06, LZ1 + 0.02, LZ1 + 0.13, L.rp(U.STEEL_D))
		M.dline(la, Tl, Vector3(-2.25, s * 0.72, LZ1 + 0.02), Vector3(-2.25, s * 0.72, LZ1 - 0.2), U.STEEL, BACK)
		M.dpx(la, Tl, Vector3(-2.25, s * 0.72, LZ1 - 0.22), U.HAZ, BACK)
		# pod faces front and rear: six tube caps each (2 x 3), frangible covers at the front
		for fx: float in [2.055, -2.055]:
			var nrm := FWD if fx > 0 else BACK
			U._rect(la, Tl, [Vector3(fx, s * 0.08, LZ1 - 0.1), Vector3(fx, s * 1.38, LZ1 - 0.1), Vector3(fx, s * 1.38, LZ0 + 0.1), Vector3(fx, s * 0.08, LZ0 + 0.1)], U.DARK, nrm)
			for r in 2:
				for c in 3:
					var cc := Vector3(fx + signf(fx) * 0.005, s * (0.3 + c * 0.42), LZ0 + 0.42 + r * 0.5)
					G._circ(la, Tl, cc, 0.17, OLIVE.lightened(0.12) if fx > 0 and not P.fired(r * 6 + c + (3 if s > 0.0 else 0)) else U.HOLE, 8)
					M.dpx(la, Tl, cc + nrm * 0.005, U.STEEL_D if fx > 0 else U.RED.darkened(0.3), nrm)
	M.dline(la, Tl, Vector3(-1.9, 0.0, LZ1 + 0.02), Vector3(1.9, 0.0, LZ1 + 0.02), U.SEAM, UP)
	for x: float in [-1.0, 0.6]:
		U6.hatchc(la, Tl, Vector3(x, 0.0, LZ1), 0.2, 0.16)
	U6.cable(la, Tl if P.f("lel") == 0.0 else Tb, Vector3(2.05 if P.f("lel") == 0.0 else 0.9, 0.0, LZ0 + 0.3 if P.f("lel") == 0.0 else 0.2), Vector3(2.55, 0.0, 0.0), 0.1, U.DARK, 5)   # fire-control umbilical to the cab


# ====================================================================== 8x8 APCs
static func _apc8(S: Array, T: Dictionary, o: Dictionary) -> void:
	var col: Color = o.col
	var wh := M.part(S, 0.1)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(col)
	var dk: Array = L.rp(col.darkened(0.22))
	var x1: float = o.x1          # start of the bow wedge
	var x0: float = o.x0          # rear plate
	var hw := 1.4
	var RZ: float = o.rz
	for s: float in [-1.0, 1.0]:
		for fx: float in o.wheels:
			U7._wheel(wh, T, fx, s, 0.58, 0.98, 1.42)
	L.bx(pt, T, x0 + 0.1, x1 + 0.8, -0.98, 0.98, 0.5, 1.15, dk)
	L.bx(pt, T, x0, x1, -hw, hw, 1.1, 1.8, sk, Vector3(0.0, 0.0, 0.08))
	G._glacis(pt, T, x1, x1 + 1.25, hw, 1.1, 1.8, 0.78, 1.15, sk)
	L.bx(pt, T, x0, x1 - 0.2, -hw + 0.08, hw - 0.08, 1.8, RZ, sk, Vector3(0.9, 0.12, 0.2))
	for s: float in [-1.0, 1.0]:
		var yy := s * (hw + 0.012)
		var nl := Vector3(0, s, 0)
		# team chevron on the rear quarter as on the current sprite, stencil, rivet line, arch lip
		var cx := x0 + 1.0
		M.dpoly(pt, T, [Vector3(cx + 0.4, yy, 1.72), Vector3(cx + 0.1, yy, 1.72), Vector3(cx - 0.25, yy, 1.45), Vector3(cx + 0.1, yy, 1.18), Vector3(cx + 0.4, yy, 1.18), Vector3(cx + 0.05, yy, 1.45)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(pt, T, Vector3(x1 - 0.3 - i * 0.12, yy, 1.3), Vector3(x1 - 0.3 - i * 0.12, yy, 1.52), U.STENCIL, nl)
		U._rivets(pt, T, Vector3(x1, yy, 1.16), Vector3(x0 + 0.1, yy, 1.16), int((x1 - x0) * 3.0), nl)
		L.bx(pt, T, x0 + 0.5, x1 + 0.5, minf(s * hw, s * (hw + 0.1)), maxf(s * hw, s * (hw + 0.1)), 1.08, 1.14, dk)
		# firing ports / vision blocks along the shoulder, pioneer tools, side lockers
		var n := int((x1 - x0 - 1.6) / 1.0)
		for i in n:
			var x := x1 - 1.4 - i * 1.0
			M.dline(pt, T, Vector3(x, s * (hw - 0.17), RZ - 0.25), Vector3(x - 0.32, s * (hw - 0.17), RZ - 0.25), U.GL_SKY, Vector3(0, s, 0.4))
			M.dpx(pt, T, Vector3(x - 0.16, yy, 1.55), U.HOLE, nl)
		U5._box(pt, T, x0 + 1.7, x0 + 2.7, s * hw, s * (hw + 0.14), 1.25, 1.62, col.darkened(0.15))
		L.rod(pt, T, Vector3(x1 - 1.6, s * (hw + 0.05), 1.66), Vector3(x1 - 0.5, s * (hw + 0.05), 1.66), 0.03, L.rp(U.TAN.darkened(0.2)), 4)   # shovel handle
		M.dpx(pt, T, Vector3(x1 - 0.45, s * (hw + 0.06), 1.66), U.STEEL_D, nl)
		G._headlight(pt, T, Vector3(x1 + 0.75, s * 1.05, 1.28))
		M.dpx(pt, T, Vector3(x1 + 1.05, s * 1.22, 1.0), U.HAZ, FWD)
		L.rod(pt, T, Vector3(x1 - 0.1, s * 1.34, 1.85), Vector3(x1 + 0.15, s * 1.66, 2.0), 0.02, L.rp(U.DARK), 3)                # mirror arm
		L.bx(pt, T, x1 + 0.12, x1 + 0.18, minf(s * 1.56, s * 1.76), maxf(s * 1.56, s * 1.76), 1.8, 2.15, L.rp(U.DARK))
		L.bx(pt, T, x0 - 0.1, x0 + 0.02, s * 0.98 - 0.05, s * 0.98 + 0.05, 0.85, 1.05, L.rp(U.STEEL_D))
		M.dpx(pt, T, Vector3(x0 - 0.02, s * 1.18, 1.3), U.RED, BACK)
		M.dpx(pt, T, Vector3(x0 - 0.02, s * 1.18, 1.42), U.HAZ, BACK)
	# bow: driver's hatch + periscopes left, engine grille + exhaust right, trim vane line, winch fairlead
	U6.hatchc(pt, T, Vector3(x1 - 0.55, -0.62, 1.8), 0.3, 0.28)
	for k in 3:
		G._periscope(pt, T, Vector3(x1 - 0.15, -0.87 + k * 0.25, 1.78), 0.0)
	U5._grille(pt, T, x1 - 0.95, x1 - 0.15, 0.15, 1.18, 1.82)
	L.bx(pt, T, x1 - 1.4, x1 - 0.4, hw - 0.05, hw + 0.14, 1.48, 1.7, dk)
	M.dpx(pt, T, Vector3(x1 - 1.42, hw + 0.05, 1.58), U.STAIN, BACK)
	L.bx(pt, T, x1 + 1.15, x1 + 1.35, -0.3, 0.3, 0.82, 1.0, dk)
	# rear: ramp with inset door, vision block, handle, hinge line
	U._rect(pt, T, [Vector3(x0 - 0.012, -0.98, RZ - 0.2), Vector3(x0 - 0.012, 0.98, RZ - 0.2), Vector3(x0 - 0.012, 0.98, 0.9), Vector3(x0 - 0.012, -0.98, 0.9)], U.DARK, BACK)
	U._rect(pt, T, [Vector3(x0 - 0.015, -0.1, RZ - 0.35), Vector3(x0 - 0.015, 0.7, RZ - 0.35), Vector3(x0 - 0.015, 0.7, 1.0), Vector3(x0 - 0.015, -0.1, 1.0)], U.SEAM, BACK)
	M.dline(pt, T, Vector3(x0 - 0.02, 0.15, RZ - 0.6), Vector3(x0 - 0.02, 0.45, RZ - 0.6), U.GL_SKY, BACK)
	M.dpx(pt, T, Vector3(x0 - 0.02, 0.0, 1.55), U.STEEL, BACK)
	# roof common: team panel mid-roof, squad hatches, rolled tarp at the rear edge, two whip aerials with flags of tape
	var rz := RZ + 0.02
	var mx := (x0 + x1) * 0.5 - 0.2
	M.dpoly(pt, T, [Vector3(mx + 0.55, -0.55, rz), Vector3(mx - 0.55, -0.55, rz), Vector3(mx - 0.55, 0.55, rz), Vector3(mx + 0.55, 0.55, rz)], U.TEAMG, UP, true)
	var rf := M.part(S, 1.5)
	for e: Array in o.hatches:
		U6.hatchc(rf, T, Vector3(float(e[0]), float(e[1]), RZ), 0.3, 0.27)
	L.rod(rf, T, Vector3(x0 + 0.3, -1.0, RZ + 0.13), Vector3(x0 + 0.3, 1.0, RZ + 0.13), 0.13, L.rp(U.TAN), 6)
	for y: float in [-0.6, 0.0, 0.6]:
		M.dline(rf, T, Vector3(x0 + 0.3, y, RZ + 0.27), Vector3(x0 + 0.44, y, RZ + 0.12), U.DARK, UP)
	for e: Array in [[x0 + 0.9, -1.1, 1.9], [x0 + 0.5, 1.1, 1.5]]:
		var b := Vector3(float(e[0]), float(e[1]), RZ)
		L.cylz(rf, T, b.x, b.y, RZ, RZ + 0.2, 0.06, L.rp(U.DARK), 6, {"edge": false})
		M.dline(rf, T, b + Vector3(0, 0, 0.2), b + Vector3(-0.15, 0, float(e[2])), U.DARK)
		M.dline(rf, T, b + Vector3(-0.3, 0, float(e[2]) - 0.12), b + Vector3(0.0, 0, float(e[2]) - 0.12), U.DARK)
		M.dpx(rf, T, b + Vector3(-0.15, 0, float(e[2]) + 0.02), U.DARK)


## Tactical Operator APC: olive 8x8 section carrier with a remote machine-gun station, sensor mast and smoke launchers.
static func tactical_apc(S: Array, T: Dictionary, a := {}) -> void:
	if P.only():
		_tac_gun(S, T, 2.45)
		return
	var x0 := -3.6
	var x1 := 2.4
	var RZ := 2.45
	_apc8(S, T, {"col": U.HULL, "x0": x0, "x1": x1, "rz": RZ, "wheels": [2.5, 1.15, -0.85, -2.2],
		"hatches": [[-1.6, -0.6], [-1.6, 0.6], [-2.6, 0.0]]})
	var rf := M.part(S, 1.6)
	var dk: Array = L.rp(U.HULL_D)
	_cupola(rf, T, Vector3(0.9, -0.6, RZ), 0.3)
	if not P.bare():
		_tac_gun(S, T, RZ)
	for s: float in [-1.0, 1.0]:
		_smoke(rf, T, 1.2, 1.05, RZ - 0.1, s)
	# sensor mast (stowed short) with camera head, blue-force puck, cable to the roof box
	L.cylz(rf, T, -0.6, 0.95, RZ, RZ + 0.9, 0.06, L.rp(U.STEEL_D), 6, {"edge": false})
	L.bx(rf, T, -0.72, -0.46, 0.83, 1.07, RZ + 0.9, RZ + 1.12, L.rp(U.DARK))
	M.dpx(rf, T, Vector3(-0.45, 0.95, RZ + 1.0), U.GLOW, FWD)
	L.bx(rf, T, -0.9, -0.4, -1.1, -0.6, RZ, RZ + 0.22, dk)
	U6.cable(rf, T, Vector3(-0.6, 0.9, RZ + 0.1), Vector3(-0.65, -0.6, RZ + 0.1), 0.0, U.DARK, 4)
	L.cylz(rf, T, -0.1, -0.2, RZ, RZ + 0.08, 0.12, L.rp(U.WHITE.darkened(0.15)), 8, {"edge": false})


## Strike-Team APC: longer grey 8x8 assault carrier with a remote 30 mm turret, breaching ladders on the sides and four
## roof hatches for the team.
static func strike_apc(S: Array, T: Dictionary, a := {}) -> void:
	if P.only():
		_strike_gun(S, T, a)
		return
	var x0 := -4.2
	var x1 := 2.8
	var RZ := 2.55
	var GREY := Color8(112, 118, 116)
	_apc8(S, T, {"col": GREY, "x0": x0, "x1": x1, "rz": RZ, "wheels": [2.9, 1.45, -1.0, -2.55],
		"hatches": [[-1.5, -0.65], [-1.5, 0.65], [-2.6, -0.65], [-2.6, 0.65]]})
	var rf := M.part(S, 1.6)
	var dk: Array = L.rp(GREY.darkened(0.25))
	for s: float in [-1.0, 1.0]:      # breaching ladder lashed along each side above the wheels
		for e: float in [1.95, 2.25]:
			L.rod(rf, T, Vector3(1.6, s * 1.47, e), Vector3(-1.4, s * 1.47, e), 0.025, L.rp(U.STEEL), 4)
		for i in 8:
			M.dline(rf, T, Vector3(1.4 - i * 0.38, s * 1.5, 1.95), Vector3(1.4 - i * 0.38, s * 1.5, 2.25), U.STEEL, Vector3(0, s, 0))
		_smoke(rf, T, 1.6, 1.05, RZ - 0.1, s)
	if not P.bare():
		_strike_gun(S, T, a)
	# commander's cupola forward, jammer dome, roof box with cable
	_cupola(rf, T, Vector3(1.7, -0.65, RZ), 0.28)
	L.cylz(rf, T, -3.3, -0.6, RZ, RZ + 0.35, 0.2, L.rp(U.DARK), 8, {"edge": false}, 0.12)
	L.bx(rf, T, -0.9, -0.4, 0.7, 1.15, RZ, RZ + 0.2, dk)
	U6.cable(rf, T, Vector3(-0.65, 0.7, RZ + 0.1), Vector3(-0.1, 0.3, RZ + 0.1), 0.0, U.DARK, 3)


static func _tac_gun(S: Array, T: Dictionary, RZ: float) -> void:
	var rf := M.part(S, 1.6)
	var dk: Array = L.rp(U.HULL_D)
	# remote weapon station: pedestal, cradle with heavy MG, ammunition box, day/thermal sight
	L.cylz(rf, T, 0.3, 0.55, RZ, RZ + 0.22, 0.22, dk, 8, {"edge": false})
	L.bx(rf, T, 0.1, 0.55, 0.4, 0.7, RZ + 0.22, RZ + 0.58, dk)
	L.rod(rf, P.rT(T, 0.08), Vector3(0.5, 0.55, RZ + 0.42), Vector3(1.75, 0.55, RZ + 0.44), 0.035, L.rp(U.DARK), 4)
	L.rod(rf, T, Vector3(0.5, 0.55, RZ + 0.42), Vector3(1.0, 0.55, RZ + 0.43), 0.06, L.rp(U.STEEL_D), 5)
	L.bx(rf, T, 0.12, 0.45, 0.7, 0.92, RZ + 0.24, RZ + 0.5, L.rp(OLIVE))
	L.bx(rf, T, 0.2, 0.48, 0.2, 0.4, RZ + 0.3, RZ + 0.56, L.rp(U.DARK))
	M.dpx(rf, T, Vector3(0.49, 0.3, RZ + 0.44), U.GL_SKY, FWD)


static func _strike_gun(S: Array, T: Dictionary, a: Dictionary) -> void:
	var RZ := 2.55
	var GREY := Color8(112, 118, 116)
	var rf := M.part(S, 1.6)
	var dk: Array = L.rp(GREY.darkened(0.25))
	# remote turret: low faceted housing, 30 mm cannon with fluted barrel and muzzle brake, coax, sight, ammunition feed
	var Tt := M.sub(T, Vector3(0.5, 0.0, RZ), float(a.get("turret", 0.0)))
	L.cylz(rf, Tt, 0.0, 0.0, 0.0, 0.1, 0.75, dk, 14, {"edge": false})
	L.bx(rf, Tt, -0.8, 0.7, -0.62, 0.62, 0.08, 0.55, L.rp(GREY), Vector3(0.4, 0.12, 0.18))
	M.dpoly(rf, Tt, [Vector3(0.0, -0.3, 0.57), Vector3(-0.6, -0.3, 0.57), Vector3(-0.6, 0.3, 0.57), Vector3(0.0, 0.3, 0.57)], U.TEAMG, UP, true)
	L.bx(rf, Tt, 0.45, 0.95, -0.2, 0.2, 0.15, 0.48, dk)
	L.rod(rf, P.rT(Tt, 0.18), Vector3(0.9, 0.0, 0.32), Vector3(3.0, 0.0, 0.35), 0.045, L.rp(U.DARK), 6)
	L.rod(rf, Tt, Vector3(0.9, 0.0, 0.32), Vector3(1.7, 0.0, 0.33), 0.08, L.rp(U.STEEL_D), 6)
	L.rod(rf, P.rT(Tt, 0.18), Vector3(2.85, 0.0, 0.348), Vector3(3.1, 0.0, 0.352), 0.07, L.rp(U.DARK), 6)
	L.rod(rf, Tt, Vector3(0.9, 0.25, 0.3), Vector3(1.5, 0.25, 0.31), 0.025, L.rp(U.DARK), 4)
	L.bx(rf, Tt, -0.2, 0.15, -0.55, -0.25, 0.55, 0.85, L.rp(U.DARK))
	M.dpx(rf, Tt, Vector3(0.16, -0.4, 0.72), U.GL_SKY, FWD)
	L.bx(rf, Tt, -0.75, -0.3, 0.62, 0.8, 0.15, 0.45, L.rp(OLIVE))
