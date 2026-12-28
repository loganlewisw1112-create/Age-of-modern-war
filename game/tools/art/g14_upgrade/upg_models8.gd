## Art upgrade batch 6 (2026-12-11): Mine-Clearing Vehicle, Bridge Layer, Tracked Cargo Carrier, Command Vehicle, Flame Tank.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const P = preload("upg_pose.gd")
const U = preload("upg_models.gd")
const G = preload("upg_models4.gd")
const U5 = preload("upg_models5.gd")
const U6 = preload("upg_models6.gd")
const U7 = preload("upg_models7.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const OLIVE := Color8(86, 92, 74)


static func _side(pt: Dictionary, T: Dictionary, f0: float, f1: float, hw: float, z0: float, z1: float, stencil_x: float) -> void:
	for s: float in [-1.0, 1.0]:
		var yy := s * (hw + 0.012)
		var nl := Vector3(0, s, 0)
		M.dpoly(pt, T, [Vector3(f1, yy, z0), Vector3(f0, yy, z0), Vector3(f0, yy, z1), Vector3(f1, yy, z1)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(pt, T, Vector3(stencil_x - i * 0.12, yy, z1 + 0.08), Vector3(stencil_x - i * 0.12, yy, z1 + 0.28), U.STENCIL, nl)


# ====================================================================== MINE-CLEARING VEHICLE
## After mine-roller tanks (M1 Panther II / roller kits): tank hull with a low casemate, two roller banks pushed ahead
## on arms with chains, a hazard-striped lane-marker boom on the roof, line-charge box at the rear.
static func mine_clearer(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.3, 3.0, 1.3, 0.56, 0.95, 6, 0.36, false)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.62
	var Z := 1.5
	U5._hull(pt, T, -3.4, 2.2, 3.3, hw, 0.95, Z, 0.8, 1.05)
	U5._fenders(pt, T, -3.3, 2.1, hw, 1.05, false)
	_side(pt, T, -2.8, 1.2, hw, 1.12, 1.28, 1.9)
	var CZ := 2.25
	L.bx(pt, T, -2.2, 1.3, -1.25, 1.25, Z, CZ, sk, Vector3(0.55, 0.25, 0.22))                  # casemate
	var rz := CZ + 0.02
	M.dpoly(pt, T, [Vector3(0.3, -0.2, rz), Vector3(-0.8, -0.2, rz), Vector3(-0.8, 0.85, rz), Vector3(0.3, 0.85, rz)], U.TEAMG, UP, true)
	L.cylz(pt, T, -0.2, -0.6, CZ, CZ + 0.3, 0.36, dk, 10, {"edge": false})                    # cupola
	L.cylz(pt, T, -0.2, -0.6, CZ + 0.3, CZ + 0.38, 0.3, L.rp(U.PLATE), 10, {"edge": false})
	for k in 4:
		G._periscope(pt, T, Vector3(-0.2 + cos(-0.9 + k * 0.6) * 0.5, -0.6 + sin(-0.9 + k * 0.6) * 0.5, CZ), -0.9 + k * 0.6)
	U5._mg(pt, T, Vector3(0.35, -0.6, CZ + 0.05))
	U6.hatchc(pt, T, Vector3(-1.5, -0.6, CZ), 0.3, 0.28)
	# lane-marker boom stowed across the roof: hazard-striped arm on a pivot with a dispenser box
	var bm := M.part(S, 1.5)
	L.cylz(bm, T, -1.55, 0.6, CZ, CZ + 0.3, 0.16, L.rp(U.STEEL_D), 8, {"edge": false})
	L.beam(bm, T, Vector3(-1.55, 0.6, CZ + 0.38), Vector3(1.6, -0.9, CZ + 0.55), 0.16, 0.16, L.rp(U.HAZ.darkened(0.1)))
	for i in 6:
		var p := Vector3(-1.55, 0.6, CZ + 0.47).lerp(Vector3(1.6, -0.9, CZ + 0.64), (i + 0.5) / 6.0)
		M.dline(bm, T, p + Vector3(-0.1, -0.08, 0), p + Vector3(0.1, 0.08, 0), U.DARK, UP)
	L.bx(bm, T, 1.45, 1.85, -1.1, -0.75, CZ + 0.3, CZ + 0.75, dk)
	M.dpx(bm, T, Vector3(1.86, -0.92, CZ + 0.55), U.RED, FWD)
	# glacis: driver's hatch with periscopes, headlights, tow shackles, lifting eyes
	U6.hatchc(pt, T, Vector3(1.75, 0.0, Z), 0.32, 0.3)
	for s: float in [-1.0, 1.0]:
		G._headlight(pt, T, Vector3(2.6, s * 1.1, 1.22))
		G._periscope(pt, T, Vector3(2.15, s * 0.22, Z - 0.02), 0.0)
		L.bx(pt, T, 3.25, 3.4, s * 0.8 - 0.08, s * 0.8 + 0.08, 0.72, 0.92, L.rp(U.STEEL_D))
		# roller arm from the bow to the roller bank, lift chain, hydraulic hose
		L.beam(pt, T, Vector3(3.1, s * 0.95, 0.85), Vector3(4.75, s * 0.95, 0.62), 0.2, 0.24, dk)
		L.rod(pt, T, Vector3(3.2, s * 0.95, 1.2), Vector3(4.6, s * 0.95, 0.75), 0.04, L.rp(U.STEEL), 4)
		U6.cable(pt, T, Vector3(3.05, s * 0.7, 1.25), Vector3(4.7, s * 0.9, 0.95), 0.25, U.DARK, 6)
		# roller bank: five discs on a common axle in a frame with a weight box
		var rb := M.part(S, 1.2)
		L.bx(rb, T, 4.6, 4.9, minf(s * 0.3, s * 1.75), maxf(s * 0.3, s * 1.75), 0.72, 0.95, L.rp(U.STEEL_D))
		L.bx(rb, T, 4.3, 4.75, minf(s * 0.7, s * 1.35), maxf(s * 0.7, s * 1.35), 0.95, 1.3, L.rp(OLIVE))
		M.dpoly(rb, T, [Vector3(4.3, minf(s * 0.7, s * 1.35), 1.32), Vector3(4.75, minf(s * 0.7, s * 1.35), 1.32), Vector3(4.75, maxf(s * 0.7, s * 1.35), 1.32), Vector3(4.3, maxf(s * 0.7, s * 1.35), 1.32)], U.HAZ, UP)
		for i in 5:
			var y := s * (0.42 + i * 0.3)
			L.cylr(rb, T, 5.05, 0.46, y - 0.11, y + 0.11, 0.46, L.rp(Color8(58, 58, 54)), 12, {"edge": false})
			L.cylr(rb, T, 5.05, 0.46, y + s * 0.11, y + s * 0.13, 0.2, L.rp(U.STEEL), 8, {"edge": false})
			for k in 6:
				M.dpx(rb, T, Vector3(5.05 + cos(TAU * k / 6.0) * 0.44, y, 0.46 + sin(TAU * k / 6.0) * 0.44), U.DIRT, Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)))
		L.rod(rb, T, Vector3(5.05, s * 0.28, 0.46), Vector3(5.05, s * 1.78, 0.46), 0.06, L.rp(U.STEEL), 5)
		L.bx(rb, T, 4.85, 5.1, s * 1.78 - 0.05, s * 1.78 + 0.05, 0.4, 0.9, L.rp(U.STEEL_D))
	# rear deck: engine grilles, line-charge box with rocket, exhaust, stowage, tow cable
	var gz := Z + 0.02
	U5._grille(pt, T, -3.2, -2.4, -1.4, -0.2, gz)
	U5._grille(pt, T, -3.2, -2.4, 0.2, 1.4, gz)
	L.bx(pt, T, -2.25, -1.3, 0.35, 1.2, CZ - 0.02, CZ + 0.4, L.rp(OLIVE))
	L.rod(pt, T, Vector3(-2.2, 0.3, CZ + 0.45), Vector3(-1.1, 0.3, CZ + 0.85), 0.03, L.rp(U.STEEL_D), 4)
	L.rod(pt, T, Vector3(-1.8, 0.3, CZ + 0.62), Vector3(-1.2, 0.3, CZ + 0.84), 0.065, L.rp(U.WHITE.darkened(0.2)), 5)
	U5._box(pt, T, -2.9, -1.9, -hw, -hw - 0.22, 1.12, 1.6, U.HULL_D)
	U6.cable(pt, T, Vector3(-3.0, hw + 0.05, 1.4), Vector3(-0.6, hw + 0.05, 1.4), 0.18, U.STEEL, 8)
	L.cylz(pt, T, -3.1, 1.1, Z, Z + 0.45, 0.08, L.rp(U.DARK), 6, {"edge": false})
	M.dpx(pt, T, Vector3(-3.1, 1.1, Z + 0.47), U.STAIN, UP)
	U5._rear(pt, T, -3.4, hw, 0.95, Z)
	G._whip(pt, T, Vector3(-2.0, -1.1, CZ - 0.05), 1.4)


# ====================================================================== BRIDGE LAYER
## After the M60 AVLB: tank hull carrying a folded scissor bridge (two treadway halves stacked, hinge at the rear),
## launch arm and hydraulic cylinder at the bow, driver's and commander's hatches under the bridge.
static func bridge_layer(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.3, 3.0, 1.3, 0.56, 0.95, 6, 0.36, false)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.62
	var Z := 1.5
	U5._hull(pt, T, -3.4, 2.2, 3.3, hw, 0.95, Z, 0.8, 1.05)
	U5._fenders(pt, T, -3.3, 2.1, hw, 1.05, false)
	_side(pt, T, -2.9, 1.4, hw, 1.12, 1.28, 2.0)
	L.bx(pt, T, -1.6, 1.2, -1.1, 1.1, Z, Z + 0.3, sk, Vector3(0.2, 0.2, 0.15))                # low superstructure
	U6.hatchc(pt, T, Vector3(0.6, -0.55, Z + 0.3), 0.3, 0.28)
	U6.hatchc(pt, T, Vector3(0.6, 0.55, Z + 0.3), 0.3, 0.28)
	for s: float in [-1.0, 1.0]:
		G._headlight(pt, T, Vector3(2.6, s * 1.15, 1.22))
		L.bx(pt, T, 3.25, 3.4, s * 0.8 - 0.08, s * 0.8 + 0.08, 0.72, 0.92, L.rp(U.STEEL_D))
		U5._box(pt, T, -2.8, -1.9, s * hw, s * (hw + 0.22), 1.12, 1.55, U.HULL_D)
	U5._grille(pt, T, -3.2, -2.3, -1.3, 1.3, Z + 0.02)
	U5._rear(pt, T, -3.4, hw, 0.95, Z)
	var bz := 2.15
	if P.f("laid") > 0.0:
		preload("upg_work14.gd").laid(S, T)
	else:
		# launch arm at the bow with its main cylinder and the foot plate (stowed up)
		var la := M.part(S, 1.3)
		for s: float in [-1.0, 1.0]:
			L.beam(la, T, Vector3(3.2, s * 0.75, 1.0), Vector3(3.9, s * 0.75, 2.25), 0.22, 0.3, dk)
			L.rod(la, T, Vector3(2.3, s * 0.75, 1.55), Vector3(3.7, s * 0.75, 2.0), 0.07, L.rp(U.STEEL), 5)
			L.rod(la, T, Vector3(2.3, s * 0.75, 1.55), Vector3(3.0, s * 0.75, 1.78), 0.12, L.rp(U.DARK), 6)
			U6.cable(la, T, Vector3(2.2, s * 0.6, 1.6), Vector3(3.3, s * 0.7, 1.4), 0.15, U.DARK, 5)
		L.bx(la, T, 3.75, 4.1, -1.3, 1.3, 0.75, 0.92, L.rp(U.STEEL_D))
		L.rod(la, T, Vector3(3.9, -0.9, 2.3), Vector3(3.9, 0.9, 2.3), 0.09, L.rp(U.STEEL), 6)
		# folded bridge: two treadway halves, each two tracks joined by cross braces; hinge at the rear, rollers at the front
		var X0 := -5.6
		var X1 := 4.6
		for lv in 2:
			var br := M.part(S, 1.5 + lv * 0.05)
			var z0 := bz + lv * 0.62
			for s: float in [-1.0, 1.0]:
				var y0 := s * 0.55
				var y1 := s * 1.85
				# treadway: deck with tapered ends
				M.prism(br, T, [Vector3(X1, minf(y0, y1), z0 + 0.5), Vector3(X1, maxf(y0, y1), z0 + 0.5), Vector3(X0, maxf(y0, y1), z0 + 0.5), Vector3(X0, minf(y0, y1), z0 + 0.5)],
					Vector3(0, 0, -0.5), sk)
				var yy := y1 + s * 0.012
				var nl := Vector3(0, s, 0)
				# side girder: lightening holes, curb rail, hazard end marks
				for i in 9:
					var x := X0 + 0.7 + i * 1.1
					M.dpoly(br, T, [Vector3(x, yy, z0 + 0.12), Vector3(x + 0.55, yy, z0 + 0.12), Vector3(x + 0.55, yy, z0 + 0.38), Vector3(x, yy, z0 + 0.38)], U.HOLE, nl)
				L.rod(br, T, Vector3(X0 + 0.2, y1, z0 + 0.56), Vector3(X1 - 0.2, y1, z0 + 0.56), 0.05, L.rp(U.STEEL_D), 4)
				for e: float in [X0 + 0.02, X1 - 0.3]:
					M.dpoly(br, T, [Vector3(e, yy, z0 + 0.05), Vector3(e + 0.28, yy, z0 + 0.05), Vector3(e + 0.28, yy, z0 + 0.45), Vector3(e, yy, z0 + 0.45)], U.HAZ, nl)
				if lv == 1:      # top deck: anti-slip ribs (few), team mark, lane edge line
					var tz := z0 + 0.52
					for i in 8:
						M.dline(br, T, Vector3(X0 + 0.8 + i * 1.25, minf(y0, y1) + 0.1, tz), Vector3(X0 + 0.8 + i * 1.25, maxf(y0, y1) - 0.1, tz), U.SEAM, UP)
					M.dline(br, T, Vector3(X0 + 0.2, y0 + s * 0.1, tz), Vector3(X1 - 0.2, y0 + s * 0.1, tz), U.STENCIL, UP)
					M.dpoly(br, T, [Vector3(0.6, minf(y0, y1) + 0.25, tz), Vector3(-0.6, minf(y0, y1) + 0.25, tz), Vector3(-0.6, maxf(y0, y1) - 0.25, tz), Vector3(0.6, maxf(y0, y1) - 0.25, tz)], U.TEAMG, UP, true)
			for x: float in [X0 + 1.0, -2.2, 1.0, X1 - 1.0]:      # cross braces between the treadways
				L.bx(br, T, x - 0.1, x + 0.1, -0.55, 0.55, z0 + 0.15, z0 + 0.35, dk)
			L.rod(br, T, Vector3(X0 + 1.0, -0.5, z0 + 0.25), Vector3(-2.2, 0.5, z0 + 0.25), 0.04, L.rp(U.STEEL_D), 4)
			L.rod(br, T, Vector3(1.0, -0.5, z0 + 0.25), Vector3(X1 - 1.0, 0.5, z0 + 0.25), 0.04, L.rp(U.STEEL_D), 4)
		var hg := M.part(S, 1.6)
		for s: float in [-1.0, 1.0]:      # scissor hinge at the rear, scissor cylinder, cable sheave, front rollers
			L.cylr(hg, T, X0 - 0.05, bz + 0.56, s * 0.5, s * 1.9, 0.2, L.rp(U.STEEL_D), 10, {"edge": false})
			L.bx(hg, T, X0 - 0.3, X0 + 0.3, s * 1.2 - 0.12, s * 1.2 + 0.12, bz + 0.2, bz + 0.95, dk)
			L.cylr(hg, T, X1 - 0.1, bz + 0.25, s * 0.7, s * 1.7, 0.14, L.rp(U.STEEL), 8, {"edge": false})
		L.rod(hg, T, Vector3(X0 + 0.4, 0.0, bz + 0.3), Vector3(X0 + 2.6, 0.0, bz + 0.85), 0.08, L.rp(U.STEEL), 5)
		L.rod(hg, T, Vector3(X0 + 0.4, 0.0, bz + 0.3), Vector3(X0 + 1.4, 0.0, bz + 0.55), 0.13, L.rp(U.DARK), 6)
		U6.cable(hg, T, Vector3(X0 + 0.2, 0.3, bz + 1.1), Vector3(3.9, 0.3, 2.3), 0.3, U.STEEL, 10)
	# bridge rests on a rear support frame
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.3, -3.1, s * 1.2 - 0.1, s * 1.2 + 0.1, Z, bz, dk)
	L.bx(pt, T, -3.32, -3.08, -1.3, 1.3, bz - 0.15, bz, dk)
	G._whip(pt, T, Vector3(-1.4, -1.0, Z + 0.3), 1.2)


# ====================================================================== TRACKED CARGO CARRIER
## Small unmanned tracked load carrier after the THeMIS / Mission Master: two track pods, flat deck between them with
## a tie-down grid and a strapped load, sensor mast with a camera head, antenna.
static func cargo_carrier(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -1.55, 1.55, 0.85, 0.42, 0.7, 5, 0.22, true)
	var pt := M.part(S, 1)
	var gy: Array = L.rp(Color8(112, 118, 116))
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:      # track pod covers with battery doors and cooling slots
		L.bx(pt, T, -1.45, 1.45, minf(s * 0.62, s * 1.08), maxf(s * 0.62, s * 1.08), 0.62, 0.86, gy, Vector3(0.2, 0.2, 0.0))
		var yy := s * 1.092
		var nl := Vector3(0, s, 0)
		M.dpoly(pt, T, [Vector3(0.5, yy, 0.66), Vector3(-0.9, yy, 0.66), Vector3(-0.9, yy, 0.78), Vector3(0.5, yy, 0.78)], U.TEAMG, nl, true)
		for i in 4:
			M.dline(pt, T, Vector3(-0.4 + i * 0.14, s * 0.85, 0.87), Vector3(-0.4 + i * 0.14, s * 1.0, 0.87), U.HOLE, UP)
		U._rect(pt, T, [Vector3(0.9, s * 0.68, 0.87), Vector3(0.3, s * 0.68, 0.87), Vector3(0.3, s * 1.02, 0.87), Vector3(0.9, s * 1.02, 0.87)], U.DARK, UP)
		M.dpx(pt, T, Vector3(1.46, s * 0.85, 0.72), U.HOT, FWD)
		M.dpx(pt, T, Vector3(-1.46, s * 0.85, 0.72), U.RED, BACK)
	L.bx(pt, T, -1.3, 1.3, -0.62, 0.62, 0.4, 0.78, dk)                                           # centre body
	L.bx(pt, T, -1.35, 1.35, -0.64, 0.64, 0.78, 0.84, gy)                                        # deck
	var dz := 0.86
	for i in 6:
		for j in 3:
			M.dpx(pt, T, Vector3(-1.1 + i * 0.44, -0.4 + j * 0.4, dz), U.HOLE, UP)
	M.dpoly(pt, T, [Vector3(1.3, -0.3, dz), Vector3(1.05, -0.3, dz), Vector3(1.05, 0.3, dz), Vector3(1.3, 0.3, dz)], U.TEAMG, UP, true)
	# load: two crates and a jerry-can row under ratchet straps
	var ld := M.part(S, 1.4)
	L.bx(ld, T, -0.9, 0.1, -0.5, 0.5, 0.84, 1.4, L.rp(OLIVE))
	L.bx(ld, T, 0.15, 0.8, -0.45, 0.2, 0.84, 1.2, L.rp(U.TAN))
	for i in 2:
		L.bx(ld, T, 0.2 + i * 0.3, 0.42 + i * 0.3, 0.26, 0.5, 0.84, 1.28, L.rp(OLIVE.darkened(0.12)))
		M.dpx(ld, T, Vector3(0.31 + i * 0.3, 0.38, 1.3), U.DARK, UP)
	for x: float in [-0.6, -0.2]:
		U7._strap(ld, T, x, -0.51, 0.51, 0.86, 1.42)
	U7._strap(ld, T, 0.5, -0.46, 0.21, 0.86, 1.22)
	for i in 3:
		M.dline(ld, T, Vector3(-0.8 + i * 0.1, -0.512, 1.0), Vector3(-0.8 + i * 0.1, -0.512, 1.2), U.STENCIL, Vector3(0, -1, 0))
	# sensor mast: camera head with two lenses, lidar puck, antenna, e-stop, tow eyes, front bumper bar
	L.cylz(pt, T, 1.1, -0.45, 0.84, 1.75, 0.04, L.rp(U.STEEL_D), 6, {"edge": false})
	L.bx(pt, T, 1.0, 1.24, -0.57, -0.33, 1.75, 1.95, L.rp(U.DARK))
	M.dpx(pt, T, Vector3(1.25, -0.5, 1.86), U.GLOW, FWD)
	M.dpx(pt, T, Vector3(1.25, -0.4, 1.86), U.GL_SKY, FWD)
	L.cylz(pt, T, 1.1, 0.45, 0.84, 1.0, 0.1, L.rp(U.DARK), 8, {"edge": false})
	U6.cable(pt, T, Vector3(1.1, -0.42, 1.7), Vector3(1.0, -0.2, 0.86), -0.05, U.DARK, 4)
	G._whip(pt, T, Vector3(-1.2, -0.5, 0.84), 1.1)
	L.cylz(pt, T, -1.2, 0.5, 0.84, 0.98, 0.06, L.rp(U.RED), 6, {"edge": false})
	L.rod(pt, T, Vector3(1.5, -0.6, 0.5), Vector3(1.5, 0.6, 0.5), 0.035, L.rp(U.STEEL_D), 4)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(1.3, s * 0.5, 0.5), Vector3(1.5, s * 0.5, 0.5), 0.03, L.rp(U.STEEL_D), 4)


# ====================================================================== COMMAND VEHICLE
## 8x8 command post after the Stryker CV / Boxer C2: wedge bow, raised rear compartment, mast aerials, satcom dome,
## roof cable trunk, remote weapon station, rear ramp, side stowage racks.
static func command_vehicle(S: Array, T: Dictionary, a := {}) -> void:
	var wh := M.part(S, 0.1)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.35
	for s: float in [-1.0, 1.0]:
		for fx: float in [2.5, 1.2, -0.7, -2.0]:
			U7._wheel(wh, T, fx, s, 0.56, 0.95, 1.38)
	L.bx(pt, T, -3.3, 3.1, -0.95, 0.95, 0.5, 1.15, dk)                                         # lower hull
	L.bx(pt, T, -3.4, 2.3, -hw, hw, 1.1, 1.75, sk, Vector3(0.0, 0.0, 0.1))                    # sponson line
	G._glacis(pt, T, 2.3, 3.5, hw, 1.1, 1.75, 0.8, 1.15, sk)
	var RZ := 2.55
	L.bx(pt, T, -3.4, 1.2, -hw + 0.08, hw - 0.08, 1.75, RZ, sk, Vector3(0.7, 0.1, 0.16))      # raised command compartment
	for s: float in [-1.0, 1.0]:
		var yy := s * (hw + 0.012)
		var nl := Vector3(0, s, 0)
		M.dpoly(pt, T, [Vector3(1.8, yy, 1.36), Vector3(-3.2, yy, 1.36), Vector3(-3.2, yy, 1.52), Vector3(1.8, yy, 1.52)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(pt, T, Vector3(2.1 - i * 0.12, yy, 1.28), Vector3(2.1 - i * 0.12, yy, 1.5), U.STENCIL, nl)
		U._rivets(pt, T, Vector3(2.2, yy, 1.16), Vector3(-3.3, yy, 1.16), 18, nl)
		# wheel-arch lip, stowage rack with rolled tarp and jerry cans, pioneer tools, side marker lamps
		L.bx(pt, T, -2.7, 3.0, minf(s * hw, s * (hw + 0.1)), maxf(s * hw, s * (hw + 0.1)), 1.08, 1.14, dk)
		L.rod(pt, T, Vector3(-3.0, s * (hw + 0.02), 2.0), Vector3(-0.8, s * (hw + 0.02), 2.0), 0.11, L.rp(U.CANVAS), 6)
		for x: float in [-2.6, -1.9, -1.2]:
			M.dline(pt, T, Vector3(x, s * (hw + 0.13), 1.88), Vector3(x, s * (hw + 0.13), 2.12), U.TAN, nl)
		for i in 2:
			L.bx(pt, T, 0.1 + i * 0.28, 0.32 + i * 0.28, minf(s * (hw - 0.05), s * (hw + 0.12)), maxf(s * (hw - 0.05), s * (hw + 0.12)), 1.78, 2.2, L.rp(OLIVE.darkened(0.1)))
		G._headlight(pt, T, Vector3(3.0, s * 1.0, 1.25))
		M.dpx(pt, T, Vector3(3.3, s * 1.2, 1.0), U.HAZ, FWD)
		L.rod(pt, T, Vector3(2.1, s * 1.3, 1.8), Vector3(2.35, s * 1.62, 1.95), 0.02, L.rp(U.DARK), 3)
		L.bx(pt, T, 2.32, 2.38, minf(s * 1.52, s * 1.72), maxf(s * 1.52, s * 1.72), 1.75, 2.1, L.rp(U.DARK))
		# vision blocks along the compartment shoulder
		for i in 3:
			var x := 0.2 - i * 1.1
			M.dline(pt, T, Vector3(x, s * (hw - 0.2), RZ - 0.22), Vector3(x - 0.3, s * (hw - 0.2), RZ - 0.22), U.GL_SKY, Vector3(0, s, 0.4))
	# bow: driver's hatch with periscopes, engine grille and exhaust on the right, trim vane, winch, tow eyes
	U6.hatchc(pt, T, Vector3(1.75, -0.6, 1.75), 0.3, 0.28)
	for k in 3:
		G._periscope(pt, T, Vector3(2.15, -0.85 + k * 0.25, 1.73), 0.0)
	U5._grille(pt, T, 1.35, 2.15, 0.15, 1.15, 1.77)
	L.bx(pt, T, 0.9, 1.9, hw - 0.05, hw + 0.14, 1.45, 1.68, dk)
	M.dpx(pt, T, Vector3(0.88, hw + 0.05, 1.56), U.STAIN, BACK)
	L.bx(pt, T, 3.4, 3.6, -0.3, 0.3, 0.82, 1.0, dk)
	M.dline(pt, T, Vector3(2.6, -1.2, 1.5), Vector3(3.2, -1.2, 1.22), U.SEAM, FWD)
	# roof: team panel, commander's cupola, remote weapon station, satcom dome, three mast aerials on tuning units,
	# cable trunk linking them, air conditioner, roof hatch
	var rz := RZ + 0.02
	M.dpoly(pt, T, [Vector3(-1.2, -0.3, rz), Vector3(-2.3, -0.3, rz), Vector3(-2.3, 0.9, rz), Vector3(-1.2, 0.9, rz)], U.TEAMG, UP, true)
	L.cylz(pt, T, 0.0, -0.6, RZ, RZ + 0.26, 0.34, dk, 10, {"edge": false})
	L.cylz(pt, T, 0.0, -0.6, RZ + 0.26, RZ + 0.33, 0.28, L.rp(U.PLATE), 10, {"edge": false})
	var rw := M.part(S, 1.5)
	L.cylz(rw, T, 0.1, 0.55, RZ, RZ + 0.2, 0.2, dk, 8, {"edge": false})
	L.bx(rw, T, -0.1, 0.3, 0.38, 0.72, RZ + 0.2, RZ + 0.55, L.rp(U.HULL_D))
	L.rod(rw, T, Vector3(0.3, 0.5, RZ + 0.4), Vector3(1.3, 0.5, RZ + 0.42), 0.035, L.rp(U.DARK), 4)
	L.bx(rw, T, -0.05, 0.2, 0.72, 0.9, RZ + 0.22, RZ + 0.45, L.rp(OLIVE))
	M.dpx(rw, T, Vector3(0.31, 0.64, RZ + 0.45), U.GL_SKY, FWD)
	L.cylz(rw, T, -2.9, -0.7, RZ, RZ + 0.15, 0.36, dk, 10, {"edge": false})
	L.cylz(rw, T, -2.9, -0.7, RZ + 0.15, RZ + 0.6, 0.34, L.rp(U.WHITE), 10, {"edge": false}, 0.14)
	var bases := [Vector3(-3.1, 0.95, RZ), Vector3(-0.6, 1.0, RZ), Vector3(-1.0, -1.0, RZ)]
	for b: Vector3 in bases:
		L.bx(rw, T, b.x - 0.13, b.x + 0.13, b.y - 0.13, b.y + 0.13, RZ, RZ + 0.28, L.rp(U.DARK))
		L.cylz(rw, T, b.x, b.y, RZ + 0.28, RZ + 0.5, 0.05, L.rp(U.STEEL), 6, {"edge": false})
		M.dline(rw, T, b + Vector3(0, 0, 0.5), b + Vector3(-0.2, 0, 2.3), U.DARK)
		M.dpx(rw, T, b + Vector3(-0.2, 0, 2.32), U.HAZ)
	U6.pipe(rw, T, [Vector3(-3.1, 0.75, RZ + 0.08), Vector3(-0.6, 0.75, RZ + 0.08), Vector3(-0.6, -0.2, RZ + 0.08)], 0.045, U.DARK)
	U6.cable(rw, T, Vector3(-1.0, -0.85, RZ + 0.1), Vector3(-0.6, -0.2, RZ + 0.1), 0.0, U.DARK, 3)
	L.bx(rw, T, -2.3, -1.6, -1.05, -0.45, RZ, RZ + 0.25, dk)
	for i in 3:
		M.dline(rw, T, Vector3(-2.15 + i * 0.2, -0.98, RZ + 0.27), Vector3(-2.15 + i * 0.2, -0.52, RZ + 0.27), U.HOLE, UP)
	U6.hatchc(rw, T, Vector3(-3.0, 0.2, RZ), 0.25, 0.22)
	# rear: ramp with door and vision block, tow hook, lights, folded antenna mast lashed to the left side
	U._rect(pt, T, [Vector3(-3.412, -0.95, 2.35), Vector3(-3.412, 0.95, 2.35), Vector3(-3.412, 0.95, 0.9), Vector3(-3.412, -0.95, 0.9)], U.DARK, BACK)
	U._rect(pt, T, [Vector3(-3.415, -0.1, 2.2), Vector3(-3.415, 0.7, 2.2), Vector3(-3.415, 0.7, 1.0), Vector3(-3.415, -0.1, 1.0)], U.SEAM, BACK)
	M.dline(pt, T, Vector3(-3.42, 0.15, 1.95), Vector3(-3.42, 0.45, 1.95), U.GL_SKY, BACK)
	M.dpx(pt, T, Vector3(-3.42, 0.0, 1.55), U.STEEL, BACK)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(-3.42, s * 1.15, 1.3), U.RED, BACK)
		M.dpx(pt, T, Vector3(-3.42, s * 1.15, 1.42), U.HAZ, BACK)
		L.bx(pt, T, -3.5, -3.38, s * 0.95 - 0.05, s * 0.95 + 0.05, 0.85, 1.05, L.rp(U.STEEL_D))


# ====================================================================== FLAME TANK
## Thermite flame tank after the TOS-1 chassis / flame-thrower tanks: tank hull, low turret with a short wide
## projector in a heat shroud, armoured fuel cells on the turret rear with feed pipes, orange hazard band on the skirts.
static func flame_tank(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.3, 3.0, 1.3, 0.56, 0.95, 6, 0.36, false)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.62
	var Z := 1.5
	var ORANGE := Color8(226, 120, 40)
	U5._hull(pt, T, -3.4, 2.2, 3.3, hw, 0.95, Z, 0.8, 1.05)
	for s: float in [-1.0, 1.0]:      # side skirts with the orange/black hazard band of the current sprite
		L.bx(pt, T, -3.2, 2.4, minf(s * hw, s * (hw + 0.07)), maxf(s * hw, s * (hw + 0.07)), 0.62, 1.2, sk)
		var yy := s * (hw + 0.082)
		var nl := Vector3(0, s, 0)
		for i in 14:
			var x := 2.3 - i * 0.4
			M.dpoly(pt, T, [Vector3(x, yy, 0.66), Vector3(x - 0.2, yy, 0.66), Vector3(x - 0.3, yy, 0.82), Vector3(x - 0.1, yy, 0.82)], ORANGE, nl)
			M.dpoly(pt, T, [Vector3(x - 0.2, yy, 0.66), Vector3(x - 0.4, yy, 0.66), Vector3(x - 0.5, yy, 0.82), Vector3(x - 0.3, yy, 0.82)], U.DARK, nl)
		for x: float in [1.0, -0.4, -1.8]:
			M.dline(pt, T, Vector3(x, yy, 0.84), Vector3(x, yy, 1.18), U.SEAM, nl)
		M.dpoly(pt, T, [Vector3(0.9, yy, 0.96), Vector3(-2.9, yy, 0.96), Vector3(-2.9, yy, 1.1), Vector3(0.9, yy, 1.1)], U.TEAMG, nl, true)
		for i in 3:
			M.dline(pt, T, Vector3(1.9 - i * 0.12, yy, 0.92), Vector3(1.9 - i * 0.12, yy, 1.12), U.STENCIL, nl)
		G._headlight(pt, T, Vector3(2.6, s * 1.15, 1.22))
		L.bx(pt, T, 3.25, 3.4, s * 0.8 - 0.08, s * 0.8 + 0.08, 0.72, 0.92, L.rp(U.STEEL_D))
	U6.hatchc(pt, T, Vector3(1.8, 0.0, Z), 0.32, 0.3)
	for s: float in [-1.0, 1.0]:
		G._periscope(pt, T, Vector3(2.2, s * 0.22, Z - 0.02), 0.0)
	U5._grille(pt, T, -3.2, -2.4, -1.4, -0.2, Z + 0.02)
	U5._grille(pt, T, -3.2, -2.4, 0.2, 1.4, Z + 0.02)
	L.cylz(pt, T, -3.1, 1.2, Z, Z + 0.4, 0.08, L.rp(U.DARK), 6, {"edge": false})
	M.dpx(pt, T, Vector3(-3.1, 1.2, Z + 0.42), U.STAIN, UP)
	U5._rear(pt, T, -3.4, hw, 0.95, Z)
	# fire-extinguisher bottles and a foam line on the left fender (it carries thermite)
	for i in 2:
		L.cylf(pt, T, -1.6 - i * 0.7, -1.1 - i * 0.7, 0.1, Z + 0.12, L.rp(U.RED), 8, {"edge": false}, 0.1, -1.45)
	U6.pipe(pt, T, [Vector3(-0.9, -1.45, Z + 0.08), Vector3(0.9, -1.45, Z + 0.08)], 0.04, U.RED.darkened(0.2))
	# turret
	var Tt := M.sub(T, Vector3(-0.1, 0.0, Z), float(a.get("turret", 0.0)))
	var tu := M.part(S, 2)
	var TZ := 0.72
	L.cylz(tu, Tt, 0.0, 0.0, 0.0, 0.12, 1.2, dk, 16, {"edge": false})
	L.bx(tu, Tt, -1.25, 1.2, -1.1, 1.1, 0.1, TZ, sk, Vector3(0.6, 0.15, 0.3))
	M.dpoly(tu, Tt, [Vector3(-0.1, -0.1, TZ + 0.02), Vector3(-0.95, -0.1, TZ + 0.02), Vector3(-0.95, 0.7, TZ + 0.02), Vector3(-0.1, 0.7, TZ + 0.02)], U.TEAMG, UP, true)
	L.cylz(tu, Tt, -0.3, -0.45, TZ, TZ + 0.26, 0.32, dk, 10, {"edge": false})
	L.cylz(tu, Tt, -0.3, -0.45, TZ + 0.26, TZ + 0.33, 0.27, L.rp(U.PLATE), 10, {"edge": false})
	for k in 4:
		G._periscope(tu, Tt, Vector3(-0.3 + cos(-0.9 + k * 0.6) * 0.45, -0.45 + sin(-0.9 + k * 0.6) * 0.45, TZ), -0.9 + k * 0.6)
	L.bx(tu, Tt, 0.2, 0.5, 0.35, 0.7, TZ, TZ + 0.3, dk)                                         # sight housing
	M.dpx(tu, Tt, Vector3(0.51, 0.52, TZ + 0.17), U.GL_SKY, FWD)
	# projector: mantlet, thick barrel in a perforated heat shroud, flared nozzle with pilot burner and igniter line
	L.bx(tu, Tt, 0.85, 1.35, -0.4, 0.4, 0.18, 0.66, dk)
	L.rod(tu, Tt, Vector3(1.3, 0.0, 0.42), Vector3(3.3, 0.0, 0.46), 0.13, L.rp(U.DARK), 8)
	L.rod(tu, Tt, Vector3(1.5, 0.0, 0.42), Vector3(2.8, 0.0, 0.45), 0.19, L.rp(U.STEEL_D), 8)
	for i in 6:
		for e: float in [-1.0, 1.0]:
			M.dpx(tu, Tt, Vector3(1.65 + i * 0.2, e * 0.14, 0.58), U.HOLE, Vector3(0, e * 0.6, 0.8))
			M.dpx(tu, Tt, Vector3(1.65 + i * 0.2, e * 0.2, 0.44), U.HOLE, Vector3(0, e, 0))
	L.cylf(tu, Tt, 3.3, 3.6, 0.14, 0.46, L.rp(Color8(70, 62, 58)), 8, {"edge": false}, 0.24, 0.0)
	L.rod(tu, Tt, Vector3(1.4, 0.0, 0.2), Vector3(3.5, 0.0, 0.24), 0.035, L.rp(U.STEEL), 4)
	M.dpx(tu, Tt, Vector3(3.62, 0.0, 0.3), ORANGE, FWD)
	M.dpx(tu, Tt, Vector3(3.62, 0.0, 0.46), U.HOT, FWD)
	# two armoured thermite cells on the turret rear with filler caps, hazard diamonds, feed pipes to the projector
	for s: float in [-1.0, 1.0]:
		L.cylf(tu, Tt, -2.05, -1.0, 0.38, 0.55, L.rp(U.HULL_D), 12, {"edge": false}, 0.38, s * 0.55)
		for fx: float in [-1.85, -1.2]:
			L.cylf(tu, Tt, fx - 0.04, fx + 0.04, 0.4, 0.55, L.rp(U.STEEL_D), 12, {"edge": false}, 0.4, s * 0.55)
		L.cylz(tu, Tt, -1.5, s * 0.55, 0.9, 1.0, 0.09, L.rp(U.STEEL), 6, {"edge": false})
		M.dpoly(tu, Tt, [Vector3(-1.52, s * 0.95, 0.72), Vector3(-1.38, s * 0.95, 0.56), Vector3(-1.52, s * 0.95, 0.4), Vector3(-1.66, s * 0.95, 0.56)], ORANGE, Vector3(0, s, 0))
		U6.pipe(tu, Tt, [Vector3(-1.0, s * 0.55, 0.8), Vector3(-0.2, s * 0.95, 0.8), Vector3(0.9, s * 0.5, 0.72)], 0.05, U.STEEL)
		for i in 3:      # smoke dischargers
			L.rod(tu, Tt, Vector3(0.5, s * (0.95 + i * 0.07), 0.45), Vector3(0.78, s * (1.08 + i * 0.1), 0.6), 0.04, L.rp(U.DARK), 5)
	L.bx(tu, Tt, -2.1, -1.0, -1.0, 1.0, 0.1, 0.2, dk)
	G._whip(tu, Tt, Vector3(-0.9, -0.9, TZ - 0.05), 1.4)
