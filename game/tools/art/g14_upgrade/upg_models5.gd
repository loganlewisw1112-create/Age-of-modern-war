## Art upgrade batch 4, ground (2026-12-11): Cold-War Tank, SP Howitzer, Mobile AA, MLRS, Armored Recon Car. Full scale.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const U = preload("upg_models.gd")
const G = preload("upg_models4.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const OLIVE := Color8(86, 92, 74)


## Common tracked hull: tub, deck box, sloped bow. Returns nothing; deck top is z1.
static func _hull(pt: Dictionary, T: Dictionary, f0: float, fg: float, f1: float, hw: float, z0: float, z1: float, bow0: float, bow1: float) -> void:
	L.bx(pt, T, f0 + 0.1, f1 - 0.3, -(hw - 0.55), hw - 0.55, 0.38, z0 + 0.05, L.rp(U.HULL_D))
	L.bx(pt, T, f0, fg, -hw, hw, z0, z1, L.rp(U.HULL))
	G._glacis(pt, T, fg, f1, hw, z0, z1, bow0, bow1, L.rp(U.HULL))


static func _fenders(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z: float, team := true) -> void:
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		M.dline(pt, T, Vector3(f0, s * (hw + 0.01), z - 0.1), Vector3(f1, s * (hw + 0.01), z - 0.1), U.HOLE, nl)
		U._rivets(pt, T, Vector3(f0 + 0.1, s * (hw + 0.01), z - 0.04), Vector3(f1 - 0.1, s * (hw + 0.01), z - 0.04), int((f1 - f0) * 3.5), nl)
		if team:
			M.dpoly(pt, T, [Vector3(f0 + 0.3, s * (hw + 0.012), z + 0.05), Vector3(f1 - 0.5, s * (hw + 0.012), z + 0.05), Vector3(f1 - 0.5, s * (hw + 0.012), z + 0.19),
				Vector3(f0 + 0.3, s * (hw + 0.012), z + 0.19)], U.TEAMG, nl, true)


static func _grille(pt: Dictionary, T: Dictionary, f0: float, f1: float, y0: float, y1: float, z: float) -> void:
	U._rect(pt, T, [Vector3(f1, y0, z), Vector3(f0, y0, z), Vector3(f0, y1, z), Vector3(f1, y1, z)], U.DARK, UP)
	var n := int((f1 - f0) / 0.1)
	for i in n:
		M.dline(pt, T, Vector3(f0 + 0.05 + i * 0.1, y0 + 0.05, z), Vector3(f0 + 0.05 + i * 0.1, y1 - 0.05, z), U.HOLE, UP)


static func _box(pt: Dictionary, T: Dictionary, f0: float, f1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> void:
	L.bx(pt, T, f0, f1, minf(y0, y1), maxf(y0, y1), z0, z1, L.rp(col))
	var y := y0 if absf(y0) > absf(y1) else y1
	var nl := Vector3(0, signf(y), 0)
	var yy := y + signf(y) * 0.012
	M.dline(pt, T, Vector3(f0 + 0.05, yy, z1 - 0.07), Vector3(f1 - 0.05, yy, z1 - 0.07), U.SEAM, nl)
	M.dpx(pt, T, Vector3((f0 + f1) * 0.5, yy, z1 - 0.13), U.STEEL, nl)


static func _mg(pt: Dictionary, T: Dictionary, c: Vector3, yaw := 0.0) -> void:
	var u := Vector3(cos(yaw), sin(yaw), 0)
	L.rod(pt, T, c, c + Vector3(0, 0, 0.3), 0.03, L.rp(U.STEEL_D), 4)
	L.rod(pt, T, c + Vector3(0, 0, 0.32) - u * 0.35, c + Vector3(0, 0, 0.32) + u * 0.95, 0.03, L.rp(U.DARK), 4)
	L.bx(pt, T, c.x - 0.2, c.x + 0.1, c.y - 0.28, c.y - 0.08, c.z + 0.2, c.z + 0.42, L.rp(OLIVE))


static func _rear(pt: Dictionary, T: Dictionary, f: float, hw: float, z0: float, z1: float) -> void:
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(f - 0.01, s * (hw - 0.2), z0 + 0.15), U.RED, BACK)
		M.dpx(pt, T, Vector3(f - 0.01, s * (hw - 0.36), z0 + 0.15), U.HAZ, BACK)
		M.dline(pt, T, Vector3(f - 0.01, s * 0.7, 0.55), Vector3(f - 0.01, s * 0.7, 0.72), U.STEEL, BACK)
	U._rivets(pt, T, Vector3(f - 0.01, -hw + 0.1, z1 - 0.06), Vector3(f - 0.01, hw - 0.1, z1 - 0.06), int(hw * 7), BACK)


# ====================================================================== COLD-WAR TANK
## After the T-55: low hull, five large road wheels with no return rollers, rear drive sprocket, cast dome turret,
## 100 mm gun with a bore evacuator at the muzzle, searchlight, loader's heavy MG, fender bins, two fuel drums at the rear.
static func old_tank(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.2, 3.1, 1.32, 0.56, 0.84, 5, 0.38, false)
	var pt := M.part(S, 1)
	var Z := 1.12
	_hull(pt, T, -3.2, 1.9, 3.2, 1.64, 0.82, Z, 0.5, 0.74)
	_fenders(pt, T, -3.1, 2.6, 1.64, 0.9)
	for s: float in [-1.0, 1.0]:
		_box(pt, T, -0.2, 1.3, s * 1.2, s * 1.62, Z, Z + 0.26, U.HULL_D)                 # fender stowage bins
		_box(pt, T, -2.2, -0.8, s * 1.2, s * 1.62, Z, Z + 0.22, U.HULL_D)                # flat fender fuel cells
		M.dpx(pt, T, Vector3(-1.5, s * 1.4, Z + 0.24), U.STEEL, UP)
		G._headlight(pt, T, Vector3(2.7, s * 1.1, 0.95))
	# two fuel drums across the rear, strapped
	for y0: float in [-1.35, 0.1]:
		L.cylr(pt, T, -3.5, Z + 0.1, y0, y0 + 1.25, 0.3, L.rp(OLIVE), 10)
		for k in 3:
			var yy := y0 + 0.2 + k * 0.42
			for i in 6:
				var a0 := TAU * i / 12.0
				var a1 := TAU * (i + 1) / 12.0
				M.dline(pt, T, Vector3(-3.5 + cos(a0) * 0.31, yy, Z + 0.1 + sin(a0) * 0.31), Vector3(-3.5 + cos(a1) * 0.31, yy, Z + 0.1 + sin(a1) * 0.31), U.DARK, Vector3(cos(a0), 0, sin(a0)))
	# glacis: splash board, driver's hatch with periscopes, tow hooks, spare track links
	var gl := func(fx: float, yv: float) -> Vector3: return Vector3(fx, yv, lerpf(Z, 0.74, (fx - 1.9) / 1.3) + 0.03)
	var gn := Vector3(0.3, 0, 0.95)
	L.bx(pt, T, 2.2, 2.28, -1.4, 1.4, 0.98, 1.2, L.rp(U.HULL_D))
	for i in 6:
		U._rect(pt, T, [gl.call(2.6, -0.9 + i * 0.3), gl.call(2.95, -0.9 + i * 0.3), gl.call(2.95, -0.66 + i * 0.3), gl.call(2.6, -0.66 + i * 0.3)], U.STEEL_D, gn)
	G._circ(pt, T, Vector3(1.45, -0.75, Z + 0.02), 0.32, U.DARK)
	for k in 2:
		G._periscope(pt, T, Vector3(1.78, -0.9 + k * 0.3, Z), 0.0)
	# engine deck: grilles, exhaust on the left fender with soot, tool box, unditching log
	_grille(pt, T, -2.9, -1.9, -1.0, 1.0, Z + 0.02)
	_grille(pt, T, -1.8, -1.3, -0.9, 0.9, Z + 0.02)
	L.bx(pt, T, -2.7, -2.3, -1.72, -1.62, 0.95, 1.15, L.rp(U.DARK))
	M.dline(pt, T, Vector3(-2.75, -1.66, 1.16), Vector3(-3.15, -1.6, 1.16), U.STAIN, UP)
	L.rod(pt, T, Vector3(-3.15, -1.3, 0.75), Vector3(-3.15, 1.3, 0.75), 0.14, L.rp(Color8(104, 82, 56)), 6)
	_rear(pt, T, -3.2, 1.64, 0.82, Z)
	# turret: cast dome
	var Tt := M.sub(T, Vector3(0.45, 0, 0), float(a.get("scan", 0.0)))
	var tu := M.part(S, 2)
	var sk: Array = L.rp(U.HULL)
	L.cylz(tu, Tt, 0.0, 0.0, Z, Z + 0.1, 1.2, L.rp(U.HULL_D), 16)
	for i in 16:   # team band around the turret ring, as on the current sprite
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		M.dpoly(tu, Tt, [Vector3(cos(a0) * 1.23, sin(a0) * 1.23, Z + 0.1), Vector3(cos(a1) * 1.23, sin(a1) * 1.23, Z + 0.1), Vector3(cos(a1) * 1.2, sin(a1) * 1.2, Z + 0.24),
			Vector3(cos(a0) * 1.2, sin(a0) * 1.2, Z + 0.24)], U.TEAMG, Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.2), true)
	L.cylz(tu, Tt, 0.0, 0.0, Z + 0.1, Z + 0.52, 1.22, sk, 16, {}, 1.0)
	L.cylz(tu, Tt, 0.0, 0.0, Z + 0.52, Z + 0.78, 1.0, sk, 16, {}, 0.55)
	L.bx(tu, Tt, 0.85, 1.35, -0.3, 0.3, Z + 0.2, Z + 0.58, L.rp(U.PLATE))                  # mantlet
	L.bx(tu, Tt, 1.3, 1.6, -0.2, 0.2, Z + 0.26, Z + 0.52, L.rp(U.CANVAS))                 # canvas mantlet cover
	L.rod(tu, P.rT(Tt, 0.3), Vector3(1.5, 0, Z + 0.39), Vector3(5.3, 0, Z + 0.39), 0.07, L.rp(U.HULL_D), 8)
	L.rod(tu, P.rT(Tt, 0.3), Vector3(4.55, 0, Z + 0.39), Vector3(5.15, 0, Z + 0.39), 0.12, L.rp(U.HULL_D), 8)   # bore evacuator
	M.dpx(tu, P.rT(Tt, 0.3), Vector3(5.31, 0, Z + 0.39), U.HOLE, FWD)
	L.rod(tu, Tt, Vector3(1.3, 0.25, Z + 0.4), Vector3(1.75, 0.25, Z + 0.4), 0.025, L.rp(U.DARK), 4)
	# searchlight beside the gun, cupola, loader's hatch with heavy MG, grab rails, stowage roll, antenna
	L.cylf(tu, Tt, 0.9, 1.2, 0.2, Z + 0.72, L.rp(U.DARK), 10, {}, 0.22, 0.6)
	M.dpx(tu, Tt, Vector3(1.21, 0.6, Z + 0.72), U.GL_GLARE, FWD)
	M.dpx(tu, Tt, Vector3(1.21, 0.52, Z + 0.78), U.GL_SKY, FWD)
	L.cylz(tu, Tt, -0.15, -0.48, Z + 0.72, Z + 0.9, 0.34, L.rp(U.HULL_D), 10)
	G._circ(tu, Tt, Vector3(-0.15, -0.48, Z + 0.92), 0.26, U.DARK, 10)
	for k in 4:
		var an := -0.9 + k * 0.6
		M.dpx(tu, Tt, Vector3(-0.15 + cos(an) * 0.35, -0.48 + sin(an) * 0.35, Z + 0.82), U.GL_SKY, Vector3(cos(an), sin(an), 0))
	G._circ(tu, Tt, Vector3(-0.1, 0.45, Z + 0.8), 0.28, U.DARK, 10)
	_mg(tu, Tt, Vector3(0.1, 0.45, Z + 0.78))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var a0 := s * (1.0 + i * 0.45)
			L.rod(tu, Tt, Vector3(cos(a0) * 1.2, sin(a0) * 1.2, Z + 0.42), Vector3(cos(a0 + s * 0.3) * 1.2, sin(a0 + s * 0.3) * 1.2, Z + 0.42), 0.02, L.rp(U.STEEL_D), 3)
	L.rod(tu, Tt, Vector3(-1.2, -0.6, Z + 0.45), Vector3(-1.2, 0.6, Z + 0.45), 0.15, L.rp(U.CANVAS), 6)
	G._whip(tu, Tt, Vector3(-0.7, -0.75, Z + 0.6), 1.1)
	for i in 4:
		M.dline(tu, Tt, Vector3(0.2 - i * 0.14, -1.24, Z + 0.24), Vector3(0.2 - i * 0.14, -1.2, Z + 0.46), U.STENCIL, Vector3(0, -1, 0.2))


# ====================================================================== SP HOWITZER
## After the M109A6 Paladin: seven road wheels, front sprocket, big slab-sided turret at the rear, long 155 mm barrel with
## a double-baffle muzzle brake and a travel lock on the bow, bustle rack, rear spades, commander's cupola with MG.
static func sp_howitzer(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.4, 3.4, 1.3, 0.48, 0.8, 7, 0.27, true)
	var pt := M.part(S, 1)
	var Z := 1.5
	_hull(pt, T, -3.45, 1.6, 3.5, 1.58, 0.78, Z, 0.5, 0.8)
	_fenders(pt, T, -3.4, 3.0, 1.58, 0.92)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		for fx: float in [-2.2, -1.0, 0.2, 1.4]:
			M.dline(pt, T, Vector3(fx, s * 1.59, 0.8), Vector3(fx, s * 1.59, Z), U.SEAM, nl)
		U._rivets(pt, T, Vector3(-3.3, s * 1.59, Z - 0.07), Vector3(1.5, s * 1.59, Z - 0.07), 20, nl)
		G._headlight(pt, T, Vector3(3.0, s * 1.15, 0.98))
		# rear spades, folded up
		M.prism(pt, T, [Vector3(-3.5, s * 0.5, 1.3), Vector3(-3.5, s * 1.4, 1.3), Vector3(-3.95, s * 1.4, 0.75), Vector3(-3.95, s * 0.5, 0.75)], Vector3(0.06, 0, 0.05), L.rp(U.STEEL_D))
	# bow: driver's hatch (left) with periscopes, engine grille and exhaust (right), travel lock, trim seams
	var gl := func(fx: float, yv: float) -> Vector3: return Vector3(fx, yv, lerpf(Z, 0.8, (fx - 1.6) / 1.9) + 0.03)
	var gn := Vector3(0.35, 0, 0.94)
	U._rect(pt, T, [gl.call(1.7, 0.1), gl.call(2.7, 0.1), gl.call(2.7, 1.4), gl.call(1.7, 1.4)], U.DARK, gn)
	for i in 9:
		M.dline(pt, T, gl.call(1.78 + i * 0.1, 0.2), gl.call(1.78 + i * 0.1, 1.3), U.HOLE, gn)
	U._rect(pt, T, [gl.call(1.75, -1.2), gl.call(2.35, -1.2), gl.call(2.35, -0.4), gl.call(1.75, -0.4)], U.DARK, gn)
	for k in 3:
		G._periscope(pt, T, gl.call(2.45, -0.8 + (k - 1) * 0.26) + Vector3(0, 0, -0.03), 0.0)
	M.dline(pt, T, gl.call(2.9, -1.5), gl.call(2.9, 1.5), U.SEAM, gn)
	U._rivets(pt, T, gl.call(2.97, -1.45), gl.call(2.97, 1.45), 14, gn)
	L.rod(pt, T, gl.call(3.1, -0.3), Vector3(3.3, -0.1, Z + 0.6), 0.035, L.rp(U.STEEL_D), 4)
	L.rod(pt, T, gl.call(3.1, 0.3), Vector3(3.3, 0.1, Z + 0.6), 0.035, L.rp(U.STEEL_D), 4)
	L.bx(pt, T, 1.2, 1.45, 1.6, 1.74, 1.0, 1.3, L.rp(U.DARK))
	M.dline(pt, T, Vector3(1.1, 1.66, 1.32), Vector3(0.6, 1.62, 1.5), U.STAIN, UP)
	_rear(pt, T, -3.45, 1.58, 0.78, Z)
	# turret
	var Tt := M.sub(T, Vector3(-1.2, 0, 0), float(a.get("scan", 0.0)))
	var tu := M.part(S, 2)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var Z1 := Z + 1.22
	L.bx(tu, Tt, -2.2, 1.7, -1.5, 1.5, Z + 0.04, Z1, sk, Vector3(0.5, 0.1, 0.22))
	L.bx(tu, Tt, 1.5, 2.1, -0.42, 0.42, Z + 0.3, Z + 0.95, L.rp(U.PLATE))                 # mantlet
	L.bx(tu, Tt, 2.05, 2.45, -0.28, 0.28, Z + 0.4, Z + 0.86, L.rp(U.CANVAS))
	var gz := Z + 0.66
	L.rod(tu, P.rT(Tt, 0.45), Vector3(2.3, 0, gz), Vector3(7.4, 0, gz + 0.5), 0.085, dk, 8)
	L.rod(tu, P.rT(Tt, 0.45), Vector3(2.3, 0, gz), Vector3(3.6, 0, gz + 0.13), 0.13, dk, 8)
	L.rod(tu, P.rT(Tt, 0.45), Vector3(4.9, 0, gz + 0.255), Vector3(5.5, 0, gz + 0.315), 0.13, dk, 8)     # fume extractor
	L.bx(tu, P.rT(Tt, 0.45), 7.2, 7.9, -0.16, 0.16, gz + 0.4, gz + 0.66, L.rp(U.DARK))                  # muzzle brake
	for fx: float in [7.38, 7.62]:
		M.dline(tu, P.rT(Tt, 0.45), Vector3(fx, -0.17, gz + 0.45), Vector3(fx, -0.17, gz + 0.6), U.HOLE, Vector3(0, -1, 0))
		M.dline(tu, Tt, Vector3(fx, 0.17, gz + 0.45), Vector3(fx, 0.17, gz + 0.6), U.HOLE, Vector3(0, 1, 0))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.15)
		var y := s * 1.42
		# side door / hatch, seams and rivets, team patch as on the current sprite, stencil
		U._hatch(tu, Tt, [Vector3(-0.4, y, Z + 1.0), Vector3(0.5, y, Z + 1.0), Vector3(0.5, y, Z + 0.3), Vector3(-0.4, y, Z + 0.3)], nl)
		M.dline(tu, Tt, Vector3(-1.2, y, Z + 0.1), Vector3(-1.2, y, Z + 1.15), U.SEAM, nl)
		U._rivets(tu, Tt, Vector3(-2.1, y, Z + 1.08), Vector3(1.3, y, Z + 1.08), 16, nl)
		M.dpoly(tu, Tt, [Vector3(-2.0, y, Z + 0.5), Vector3(-1.35, y, Z + 0.5), Vector3(-1.35, y, Z + 0.95), Vector3(-2.0, y, Z + 0.95)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(tu, Tt, Vector3(1.1 - i * 0.14, y, Z + 0.5), Vector3(1.1 - i * 0.14, y, Z + 0.74), U.STENCIL, nl)
		# bustle rack with kit
		L.rod(tu, Tt, Vector3(-2.2, s * 1.3, Z + 0.3), Vector3(-2.75, s * 1.3, Z + 0.3), 0.025, L.rp(U.STEEL_D), 3)
		L.rod(tu, Tt, Vector3(-2.2, s * 1.3, Z + 0.9), Vector3(-2.75, s * 1.3, Z + 0.9), 0.025, L.rp(U.STEEL_D), 3)
		L.rod(tu, Tt, Vector3(-2.75, s * 1.3, Z + 0.3), Vector3(-2.75, s * 1.3, Z + 0.9), 0.025, L.rp(U.STEEL_D), 3)
	L.rod(tu, Tt, Vector3(-2.75, -1.3, Z + 0.9), Vector3(-2.75, 1.3, Z + 0.9), 0.025, L.rp(U.STEEL_D), 3)
	L.bx(tu, Tt, -2.7, -2.25, -1.2, -0.3, Z + 0.3, Z + 0.75, L.rp(U.CANVAS))
	L.bx(tu, Tt, -2.7, -2.25, 0.0, 0.5, Z + 0.3, Z + 0.8, L.rp(OLIVE))
	L.bx(tu, Tt, -2.7, -2.25, 0.6, 1.2, Z + 0.3, Z + 0.7, L.rp(U.TAN))
	# roof: cupola with MG, gunner's hatch, sight hood, vent, panel seams, team panel, antennas
	var rz := Z1 + 0.02
	L.cylz(tu, Tt, 0.2, 0.75, Z1, Z1 + 0.2, 0.4, dk, 10)
	G._circ(tu, Tt, Vector3(0.2, 0.75, Z1 + 0.22), 0.3, U.DARK, 10)
	_mg(tu, Tt, Vector3(0.55, 0.75, Z1 + 0.18))
	G._circ(tu, Tt, Vector3(-0.3, -0.7, rz), 0.34, U.DARK)
	L.bx(tu, Tt, 0.7, 1.0, -0.95, -0.6, Z1, Z1 + 0.25, dk)
	M.dpx(tu, Tt, Vector3(1.01, -0.78, Z1 + 0.15), U.GL_SKY, FWD)
	M.dline(tu, Tt, Vector3(-1.0, -1.2, rz), Vector3(-1.0, 1.2, rz), U.SEAM, UP)
	U._rivets(tu, Tt, Vector3(-1.07, -1.2, rz), Vector3(-1.07, 1.2, rz), 12, UP)
	M.dpoly(tu, Tt, [Vector3(-1.2, -0.5, rz), Vector3(-1.9, -0.5, rz), Vector3(-1.9, 0.5, rz), Vector3(-1.2, 0.5, rz)], U.TEAMG, UP, true)
	G._whip(tu, Tt, Vector3(-2.0, 1.1, Z1), 1.2)
	G._whip(tu, Tt, Vector3(-2.0, -1.1, Z1), 0.9)


# ====================================================================== MOBILE AA (SPAAG)
## After the Flakpanzer Gepard: Leopard hull with seven road wheels and a rear sprocket, tall turret with a 35 mm
## autocannon on each side, search radar dish at the turret rear, tracking radar on the turret front.
static func spaag(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.4, 3.4, 1.3, 0.52, 0.84, 7, 0.3, false)
	var pt := M.part(S, 1)
	var Z := 1.2
	_hull(pt, T, -3.45, 2.0, 3.5, 1.6, 0.82, Z, 0.5, 0.76)
	_fenders(pt, T, -3.4, 2.8, 1.6, 0.9)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		L.bx(pt, T, -3.2, 2.6, minf(s * 1.6, s * 1.67), maxf(s * 1.6, s * 1.67), 0.6, 0.98, L.rp(U.PLATE))     # rubber-edged skirts
		for i in 5:
			M.dline(pt, T, Vector3(-2.2 + i * 1.0, s * 1.69, 0.6), Vector3(-2.2 + i * 1.0, s * 1.69, 0.98), U.HOLE, nl)
		G._headlight(pt, T, Vector3(2.9, s * 1.15, 0.98))
		_box(pt, T, -1.6, -0.4, s * 1.25, s * 1.58, Z, Z + 0.2, U.HULL_D)
		for i in 4:   # louvred side grilles of the engine bay
			M.dline(pt, T, Vector3(-3.1 + i * 0.16, s * 1.61, 1.0), Vector3(-3.1 + i * 0.16, s * 1.61, 1.16), U.HOLE, nl)
	var gl := func(fx: float, yv: float) -> Vector3: return Vector3(fx, yv, lerpf(Z, 0.76, (fx - 2.0) / 1.5) + 0.03)
	var gn := Vector3(0.3, 0, 0.95)
	G._circ(pt, T, Vector3(1.6, 0.8, Z + 0.02), 0.32, U.DARK)
	for k in 3:
		G._periscope(pt, T, Vector3(1.9, 0.8 + (k - 1) * 0.26, Z), 0.0)
	M.dline(pt, T, gl.call(2.6, -1.5), gl.call(2.6, 1.5), U.SEAM, gn)
	U._rivets(pt, T, gl.call(2.67, -1.45), gl.call(2.67, 1.45), 14, gn)
	_grille(pt, T, -3.2, -2.2, -1.1, 1.1, Z + 0.02)
	G._circ(pt, T, Vector3(-1.7, 0.0, Z + 0.02), 0.45, U.DARK, 14)
	G._circ(pt, T, Vector3(-1.7, 0.0, Z + 0.02), 0.2, U.HOLE, 8)
	_grille(pt, T, 1.1, 1.5, -1.3, -0.5, Z + 0.02)     # auxiliary power unit, front left
	M.dline(pt, T, Vector3(1.0, -1.0, Z + 0.02), Vector3(0.6, -1.2, Z + 0.02), U.STAIN, UP)
	_rear(pt, T, -3.45, 1.6, 0.82, Z)
	# turret
	var Tt := M.sub(T, Vector3(0.1, 0, 0), float(a.get("scan", 0.0)))
	var tu := M.part(S, 2)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var Z1 := Z + 1.15
	L.cylz(tu, Tt, 0.0, 0.0, Z, Z + 0.1, 1.15, dk, 16)
	L.bx(tu, Tt, -1.5, 1.3, -1.05, 1.05, Z + 0.08, Z1, sk, Vector3(0.45, 0.15, 0.12))
	var el := float(a.get("elev", 0.3))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		# gun cradle on the turret flank, 35 mm barrel with muzzle velocity gauge, ammunition chute, link ejection port
		L.bx(tu, Tt, -0.9, 0.9, minf(s * 1.05, s * 1.5), maxf(s * 1.05, s * 1.5), Z + 0.3, Z + 0.95, dk, Vector3(0.2, 0.1, 0.0))
		var b0 := Vector3(0.8, s * 1.28, Z + 0.65)
		var b1 := b0 + Vector3(3.3 * cos(el), 0, 3.3 * sin(el))
		L.rod(tu, P.rT(Tt, 0.12), b0, b1, 0.05, L.rp(U.DARK), 6)
		L.rod(tu, P.rT(Tt, 0.12), b0, b0.lerp(b1, 0.3), 0.09, dk, 6)
		L.rod(tu, P.rT(Tt, 0.12), b0.lerp(b1, 0.9), b1, 0.085, L.rp(U.STEEL_D), 6)
		U._rect(tu, Tt, [Vector3(-0.7, s * 1.51, Z + 0.85), Vector3(0.3, s * 1.51, Z + 0.85), Vector3(0.3, s * 1.51, Z + 0.4), Vector3(-0.7, s * 1.51, Z + 0.4)], U.SEAM, nl)
		M.dpoly(tu, Tt, [Vector3(0.45, s * 1.51, Z + 0.4), Vector3(0.7, s * 1.51, Z + 0.4), Vector3(0.7, s * 1.51, Z + 0.55), Vector3(0.45, s * 1.51, Z + 0.55)], U.HOLE, nl)
		M.dline(tu, Tt, Vector3(0.5, s * 1.52, Z + 0.36), Vector3(0.3, s * 1.52, Z + 0.2), U.STAIN, nl)
		U._rivets(tu, Tt, Vector3(-0.8, s * 1.51, Z + 0.9), Vector3(0.8, s * 1.51, Z + 0.9), 9, nl)
		M.dpoly(tu, Tt, [Vector3(-1.35, s * 1.0, Z + 0.45), Vector3(-0.95, s * 1.03, Z + 0.45), Vector3(-0.95, s * 0.98, Z + 0.95), Vector3(-1.35, s * 0.95, Z + 0.95)], U.TEAMG, nl, true)
		for i in 4:   # smoke dischargers
			L.rod(tu, Tt, Vector3(-1.45, s * (0.3 + i * 0.16), Z + 0.3), Vector3(-1.7, s * (0.35 + i * 0.2), Z + 0.48), 0.04, L.rp(U.DARK), 5)
	# tracking radar on the front: dish on a yoke
	L.bx(tu, Tt, 1.05, 1.5, -0.3, 0.3, Z + 0.5, Z + 0.9, dk)
	L.cylf(tu, Tt, 1.5, 1.75, 0.42, Z + 0.8, L.rp(U.PLATE), 12, {}, 0.5)
	M.dpx(tu, Tt, Vector3(1.76, 0, Z + 0.8), U.DARK, FWD)
	# search radar at the rear: mast and a curved dish, turning
	var ra := float(a.get("radar", 0.7))
	var Tr := M.sub(Tt, Vector3(-1.2, 0, 0), ra)
	L.cylz(tu, Tt, -1.2, 0.0, Z1, Z1 + 0.5, 0.1, L.rp(U.STEEL_D), 6)
	M.prism(tu, Tr, [Vector3(0.12, -0.9, Z1 + 1.15), Vector3(0.12, 0.9, Z1 + 1.15), Vector3(-0.05, 0.9, Z1 + 0.45), Vector3(-0.05, -0.9, Z1 + 0.45)], Vector3(-0.06, 0, 0), L.rp(U.PLATE))
	for i in 5:
		M.dline(tu, Tr, Vector3(0.13, -0.8 + i * 0.4, Z1 + 1.12), Vector3(-0.04, -0.8 + i * 0.4, Z1 + 0.48), U.SEAM, FWD)
	M.dline(tu, Tr, Vector3(0.05, -0.88, Z1 + 0.8), Vector3(0.05, 0.88, Z1 + 0.8), U.SEAM, FWD)
	L.rod(tu, Tr, Vector3(0.0, 0, Z1 + 0.8), Vector3(0.55, 0, Z1 + 0.75), 0.03, L.rp(U.DARK), 4)
	# roof: hatches, periscopes, sight head, seams
	var rz := Z1 + 0.02
	G._circ(tu, Tt, Vector3(0.1, -0.5, rz), 0.28, U.DARK, 10)
	G._circ(tu, Tt, Vector3(0.1, 0.5, rz), 0.28, U.DARK, 10)
	for s: float in [-1.0, 1.0]:
		L.bx(tu, Tt, 0.55, 0.8, s * 0.5 - 0.12, s * 0.5 + 0.12, Z1, Z1 + 0.22, dk)
		M.dpx(tu, Tt, Vector3(0.81, s * 0.5, Z1 + 0.14), U.GL_SKY, FWD)
		U._rivets(tu, Tt, Vector3(-1.0, s * 0.88, rz), Vector3(0.8, s * 0.88, rz), 10, UP)
	M.dline(tu, Tt, Vector3(-0.5, -0.9, rz), Vector3(-0.5, 0.9, rz), U.SEAM, UP)
	G._whip(tu, Tt, Vector3(-0.7, 0.8, Z1), 1.0)


# ====================================================================== MLRS
## After the M270: tracked carrier with six road wheels and front sprocket, three-man armoured cab with louvred
## windscreens, launcher box on a turntable behind it carrying two six-tube rocket pods, hazard stripe on the launcher.
static func mlrs(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.4, 3.3, 1.3, 0.5, 0.8, 6, 0.3, true)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var Z := 1.15
	L.bx(pt, T, -3.3, 3.0, -1.05, 1.05, 0.38, 0.85, dk)
	L.bx(pt, T, -3.45, 3.3, -1.6, 1.6, 0.8, Z, sk)
	_fenders(pt, T, -3.4, 3.2, 1.6, 0.9, false)
	# cab
	var CZ := 2.5
	L.bx(pt, T, 1.3, 3.35, -1.55, 1.55, Z, CZ, sk, Vector3(0.7, 0.0, 0.12))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.1)
		var y := s * 1.5
		# cab door with a louvred window, handle, step
		U._rect(pt, T, [Vector3(1.6, y, CZ - 0.15), Vector3(2.6, y, CZ - 0.15), Vector3(2.6, y, Z + 0.1), Vector3(1.6, y, Z + 0.1)], U.DARK, nl)
		U._pane(pt, T, [Vector3(2.5, y - s * 0.03, CZ - 0.25), Vector3(1.75, y - s * 0.03, CZ - 0.25), Vector3(1.75, y, CZ - 0.75), Vector3(2.5, y, CZ - 0.75)], Vector3(2.1, 0, CZ - 0.5), false)
		for i in 3:
			M.dline(pt, T, Vector3(1.75, y, CZ - 0.37 - i * 0.12), Vector3(2.5, y, CZ - 0.37 - i * 0.12), U.FRAME, nl)
		M.dline(pt, T, Vector3(1.7, y, Z + 0.6), Vector3(1.85, y, Z + 0.6), U.STEEL, nl)
		L.bx(pt, T, 1.7, 2.5, minf(s * 1.6, s * 1.78), maxf(s * 1.6, s * 1.78), 0.72, 0.8, L.rp(U.STEEL_D))
		G._headlight(pt, T, Vector3(3.36, s * 1.2, Z + 0.1))
		U._rivets(pt, T, Vector3(1.4, y, Z + 0.06), Vector3(3.2, y, Z + 0.06), 9, nl)
		# hull side behind the cab: stowage lockers, stencils
		for i in 3:
			U._hatch(pt, T, [Vector3(-3.0 + i * 1.35, s * 1.61, Z - 0.03), Vector3(-1.85 + i * 1.35, s * 1.61, Z - 0.03), Vector3(-1.85 + i * 1.35, s * 1.61, 0.84),
				Vector3(-3.0 + i * 1.35, s * 1.61, 0.84)], Vector3(0, s, 0))
	# windscreen: three panes with armoured louvres (the pale blue bars of the current sprite)
	for k in 3:
		var y0 := -1.35 + k * 0.92
		var q := [Vector3(3.0, y0 + 0.82, CZ - 0.18), Vector3(3.0, y0, CZ - 0.18), Vector3(3.3, y0, Z + 0.7), Vector3(3.3, y0 + 0.82, Z + 0.7)]
		var n := U._pane(pt, T, q, Vector3(2.0, 0, 1.8), false)
		for i in 4:
			var t := (i + 0.6) / 4.6
			M.dline(pt, T, (q[0] as Vector3).lerp(q[3], t) + n * 0.05, (q[1] as Vector3).lerp(q[2], t) + n * 0.05, U.FRAME, n)
	M.dline(pt, T, Vector3(3.37, -1.4, Z + 0.45), Vector3(3.37, 1.4, Z + 0.45), U.SEAM, FWD)
	# cab roof: team panel (as on the current sprite), hatch, vent, antennas, beacon
	var rz := CZ + 0.02
	M.dpoly(pt, T, [Vector3(1.5, -0.2, rz), Vector3(2.5, -0.2, rz), Vector3(2.5, 1.2, rz), Vector3(1.5, 1.2, rz)], U.TEAMG, UP, true)
	G._circ(pt, T, Vector3(2.0, -0.8, rz), 0.3, U.DARK, 10)
	U._rivets(pt, T, Vector3(1.4, -1.35, rz), Vector3(2.6, -1.35, rz), 8, UP)
	U._rivets(pt, T, Vector3(1.4, 1.35, rz), Vector3(2.6, 1.35, rz), 8, UP)
	G._whip(pt, T, Vector3(1.45, -1.3, CZ), 1.0)
	M.dpx(pt, T, Vector3(1.5, 1.3, CZ + 0.08), U.HAZ, UP)
	_rear(pt, T, -3.45, 1.6, 0.8, Z)
	# launcher: turntable, base frame, box with two six-tube pods
	var Tt := M.sub(T, Vector3(-1.1, 0, 0), float(a.get("scan", 0.0)))
	var tu := M.part(S, 2)
	L.cylz(tu, Tt, 0.0, 0.0, Z, Z + 0.14, 1.3, dk, 16)
	var z0 := Z + 0.14
	var z1 := Z + 1.5
	P.rams(tu, Tt, Vector3(-2.1, 0, z0), P.f("lel"), Vector3(0.1, 1.15, z0 - 0.02), Vector3(1.4, 1.15, z0))
	Tt = P.tilt(Tt, Vector3(-2.1, 0, z0), P.f("lel"))
	L.bx(tu, Tt, -2.25, 2.2, -1.5, 1.5, z0, z1, sk)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var y := s * 1.51
		for fx: float in [-1.2, 0.0, 1.2]:
			M.dline(tu, Tt, Vector3(fx, y, z0), Vector3(fx, y, z1), U.SEAM, nl)
		U._rivets(tu, Tt, Vector3(-2.15, y, z0 + 0.08), Vector3(2.1, y, z0 + 0.08), 18, nl)
		# hazard stripe along the top edge, team stripe under it, stencil
		for i in 14:
			var f0 := -2.2 + i * 0.314
			M.dpoly(tu, Tt, [Vector3(f0, y, z1 - 0.16), Vector3(f0 + 0.157, y, z1 - 0.16), Vector3(f0 + 0.26, y, z1 - 0.02), Vector3(f0 + 0.1, y, z1 - 0.02)], U.HAZ, nl)
		M.dline(tu, Tt, Vector3(-2.2, y, z1 - 0.17), Vector3(2.2, y, z1 - 0.17), U.DARK, nl)
		M.dpoly(tu, Tt, [Vector3(-1.9, y, z1 - 0.62), Vector3(0.9, y, z1 - 0.62), Vector3(0.9, y, z1 - 0.38), Vector3(-1.9, y, z1 - 0.38)], U.TEAMG, nl, true)
		for i in 4:
			M.dline(tu, Tt, Vector3(1.9 - i * 0.14, y, z0 + 0.3), Vector3(1.9 - i * 0.14, y, z0 + 0.54), U.STENCIL, nl)
		# the two pods: six tubes each (3 x 2), end covers at the front, blast doors at the rear
		for r in 2:
			for c in 3:
				var cy := s * (0.28 + c * 0.42)
				var cz := z0 + 0.4 + r * 0.56
				for fe: Array in [[2.21, FWD, U.PLATE], [-2.26, BACK, U.HOLE]]:
					var rp: Array = []
					for i in 10:
						rp.append(Vector3(fe[0], cy + cos(TAU * i / 10.0) * 0.18, cz + sin(TAU * i / 10.0) * 0.18))
					M.dpoly(tu, Tt, rp, U.HOLE if P.fired(r * 6 + c + (3 if s > 0.0 else 0)) else fe[2], fe[1])
					M.dpx(tu, Tt, Vector3(fe[0] + (0.01 if fe[0] > 0 else -0.01), cy, cz), U.DARK if fe[0] > 0 else U.STAIN, fe[1])
	U._rect(tu, Tt, [Vector3(2.21, -1.42, z1 - 0.1), Vector3(2.21, -0.1, z1 - 0.1), Vector3(2.21, -0.1, z0 + 0.12), Vector3(2.21, -1.42, z0 + 0.12)], U.SEAM, FWD)
	U._rect(tu, Tt, [Vector3(2.21, 0.1, z1 - 0.1), Vector3(2.21, 1.42, z1 - 0.1), Vector3(2.21, 1.42, z0 + 0.12), Vector3(2.21, 0.1, z0 + 0.12)], U.SEAM, FWD)
	# launcher roof: pod lift-boom covers, seams, rivets, lifting eyes
	var tz := z1 + 0.02
	M.dline(tu, Tt, Vector3(-2.2, 0, tz), Vector3(2.15, 0, tz), U.DARK, UP)
	for s: float in [-1.0, 1.0]:
		U._rect(tu, Tt, [Vector3(1.9, s * 0.15, tz), Vector3(-1.9, s * 0.15, tz), Vector3(-1.9, s * 1.35, tz), Vector3(1.9, s * 1.35, tz)], U.SEAM, UP)
		U._rivets(tu, Tt, Vector3(-1.8, s * 1.28, tz), Vector3(1.8, s * 1.28, tz), 16, UP)
		M.dline(tu, Tt, Vector3(0.0, s * 0.15, tz), Vector3(0.0, s * 1.35, tz), U.SEAM, UP)
		for fx: float in [-1.6, 1.6]:
			M.dpx(tu, Tt, Vector3(fx, s * 0.75, tz), U.STEEL, UP)
			M.dpx(tu, Tt, Vector3(fx + 0.06, s * 0.75, tz), U.HOLE, UP)


# ====================================================================== ARMORED RECON CAR
## After the Fennek: low four-wheeled scout car, big faceted windscreen, sensor head on a mast, remote MG.
static func recon_car(S: Array, T: Dictionary, a := {}) -> void:
	var wh := M.part(S, 0.1)
	for s: float in [-1.0, 1.0]:
		for fx: float in [1.65, -1.65]:
			L.cylr(wh, T, fx, 0.56, s * 0.95, s * 1.3, 0.56, L.rp(U.RUBBER), 14, {"edge": false})
			L.cylr(wh, T, fx, 0.56, s * 1.3, s * 1.33, 0.3, L.rp(U.HULL_D), 10, {"edge": false})
			L.cylr(wh, T, fx, 0.56, s * 1.33, s * 1.37, 0.12, L.rp(U.STEEL), 6, {"edge": false})
			for k in 8:
				var an := TAU * k / 8.0 + P.wa(0.56)
				M.dpx(wh, T, Vector3(fx + cos(an) * 0.22, s * 1.35, 0.56 + sin(an) * 0.22), U.HOLE, Vector3(0, s, 0))
				M.dpx(wh, T, Vector3(fx + cos(an + 0.2) * 0.48, s * 1.31, 0.56 + sin(an + 0.2) * 0.48), Color8(62, 62, 58), Vector3(0, s, 0))
			M.dpx(wh, T, Vector3(fx - 0.2, s * 1.32, 0.2), U.DIRT, Vector3(0, s, 0))
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var Z := 1.25
	var CZ := 1.82
	L.bx(pt, T, -2.7, 2.6, -0.9, 0.9, 0.42, 0.9, dk)
	L.bx(pt, T, -2.85, 2.1, -1.25, 1.25, 0.85, Z, sk)
	G._glacis(pt, T, 2.1, 2.9, 1.25, 0.85, Z, 0.7, 0.95, sk)
	L.bx(pt, T, -2.3, 1.0, -1.15, 1.15, Z, CZ, sk, Vector3(0.75, 0.3, 0.18))                  # crew cell
	# windscreen: three panes on the raked front, side windows, all glazed
	for k in 3:
		var y0 := -0.9 + k * 0.62
		var q := [Vector3(0.3, y0 + 0.56, CZ - 0.06), Vector3(0.3, y0, CZ - 0.06), Vector3(0.95, y0 - (0.06 if k == 0 else 0.0), Z + 0.1),
			Vector3(0.95, y0 + 0.56 + (0.06 if k == 2 else 0.0), Z + 0.1)]
		var n := U._pane(pt, T, q, Vector3(-0.5, 0, 1.4), k != 1)
		if k != 1:
			var b: Vector3 = (q[3] as Vector3).lerp(q[2], 0.5) + n * 0.06
			M.dline(pt, T, b, b + ((q[0] as Vector3).lerp(q[1], 0.4) - b) * 0.55, U.FRAME, n)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.3)
		U._pane(pt, T, [Vector3(0.1, s * 1.0, CZ - 0.1), Vector3(-0.8, s * 1.0, CZ - 0.1), Vector3(-0.8, s * 1.13, Z + 0.12), Vector3(0.2, s * 1.13, Z + 0.12)], Vector3(-0.4, 0, 1.5), false)
		U._rect(pt, T, [Vector3(0.3, s * 1.26, Z - 0.03), Vector3(-0.95, s * 1.26, Z - 0.03), Vector3(-0.95, s * 1.26, 0.9), Vector3(0.3, s * 1.26, 0.9)], U.DARK, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-0.8, s * 1.27, 1.08), Vector3(-0.62, s * 1.27, 1.08), U.STEEL, Vector3(0, s, 0))
		# team stripe along the side as on the current sprite, stencil, rivets, stowage
		M.dpoly(pt, T, [Vector3(-2.7, s * 1.26, 1.0), Vector3(-1.1, s * 1.26, 1.0), Vector3(-1.1, s * 1.26, 1.16), Vector3(-2.7, s * 1.26, 1.16)], U.TEAMG, Vector3(0, s, 0), true)
		U._rivets(pt, T, Vector3(-2.75, s * 1.26, 0.9), Vector3(2.0, s * 1.26, 0.9), 18, Vector3(0, s, 0))
		for i in 3:
			M.dline(pt, T, Vector3(1.6 - i * 0.13, s * 1.26, 0.98), Vector3(1.6 - i * 0.13, s * 1.26, 1.18), U.STENCIL, Vector3(0, s, 0))
		L.rod(pt, T, Vector3(-2.2, s * 1.2, Z + 0.3), Vector3(-1.2, s * 1.2, Z + 0.3), 0.1, L.rp(U.CANVAS), 6)
		G._headlight(pt, T, Vector3(2.55, s * 0.9, 0.98))
		L.rod(pt, T, Vector3(1.0, s * 1.2, Z + 0.25), Vector3(1.25, s * 1.5, Z + 0.45), 0.018, L.rp(U.DARK), 3)
		L.bx(pt, T, 1.22, 1.28, minf(s * 1.42, s * 1.62), maxf(s * 1.42, s * 1.62), Z + 0.36, Z + 0.62, L.rp(U.DARK))
		M.dpx(pt, T, Vector3(-2.86, s * 1.05, 1.1), U.RED, BACK)
		for i in 3:   # smoke dischargers
			L.rod(pt, T, Vector3(-2.2, s * (0.7 + i * 0.12), CZ - 0.1), Vector3(-2.42, s * (0.78 + i * 0.16), CZ + 0.08), 0.035, L.rp(U.DARK), 5)
	# bonnet: seams, vents, winch; rear: engine grille, jerry can, spare wheel
	var gz := Z + 0.02
	M.dline(pt, T, Vector3(1.1, -1.2, gz), Vector3(2.05, -1.2, gz), U.SEAM, UP)
	M.dline(pt, T, Vector3(1.1, 1.2, gz), Vector3(2.05, 1.2, gz), U.SEAM, UP)
	M.dline(pt, T, Vector3(1.5, -1.2, gz), Vector3(1.5, 1.2, gz), U.SEAM, UP)
	U._rivets(pt, T, Vector3(1.56, -1.15, gz), Vector3(1.56, 1.15, gz), 10, UP)
	L.bx(pt, T, 2.85, 3.05, -0.5, 0.5, 0.6, 0.82, dk)
	M.dline(pt, T, Vector3(3.06, -0.2, 0.7), Vector3(3.06, 0.2, 0.7), U.STEEL, FWD)
	_grille(pt, T, -2.75, -2.35, -0.9, 0.9, gz)
	L.cylf(pt, T, -3.15, -2.85, 0.5, 1.05, L.rp(U.RUBBER), 12, {"edge": false}, 0.5, 0.0)
	M.dpx(pt, T, Vector3(-3.16, 0, 1.05), U.STEEL, BACK)
	# roof: two hatches, team panel, remote MG, sensor mast with optics head, antenna
	var rz := CZ + 0.02
	G._circ(pt, T, Vector3(-0.3, -0.5, rz), 0.27, U.DARK, 10)
	G._circ(pt, T, Vector3(-0.3, 0.5, rz), 0.27, U.DARK, 10)
	M.dpoly(pt, T, [Vector3(-1.0, -0.45, rz), Vector3(-1.5, -0.45, rz), Vector3(-1.5, 0.45, rz), Vector3(-1.0, 0.45, rz)], U.TEAMG, UP, true)
	_mg(pt, T, Vector3(0.0, 0.0, CZ - 0.05))
	L.cylz(pt, T, -1.8, 0.5, CZ - 0.1, CZ + 1.1, 0.06, L.rp(U.STEEL_D), 6)
	L.bx(pt, T, -1.98, -1.62, 0.3, 0.7, CZ + 1.1, CZ + 1.42, L.rp(U.DARK))
	M.dpx(pt, T, Vector3(-1.61, 0.4, CZ + 1.3), U.GLOW, FWD)
	M.dpx(pt, T, Vector3(-1.61, 0.58, CZ + 1.24), U.GL_SKY, FWD)
	G._whip(pt, T, Vector3(-2.0, -0.8, CZ - 0.1), 1.2)
