## Art upgrade batch 5 (2026-12-11): Logistics Truck, Ambulance, EW Truck, Loitering-Munition Truck, Breacher.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const G = preload("upg_models4.gd")
const U5 = preload("upg_models5.gd")
const U6 = preload("upg_models6.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const OLIVE := Color8(86, 92, 74)
const HW := 1.22


static func _wheel(wh: Dictionary, T: Dictionary, fx: float, s: float, r: float, y0 := 0.82, y1 := 1.24) -> void:
	L.cylr(wh, T, fx, r, s * y0, s * y1, r, L.rp(U.RUBBER), 14, {"edge": false})
	L.cylr(wh, T, fx, r, s * y1, s * (y1 + 0.03), r * 0.55, L.rp(U.HULL_D), 10, {"edge": false})
	L.cylr(wh, T, fx, r, s * (y1 + 0.03), s * (y1 + 0.08), r * 0.22, L.rp(U.STEEL), 6, {"edge": false})
	for k in 8:
		var an := TAU * k / 8.0 + P.wa(r)
		M.dpx(wh, T, Vector3(fx + cos(an) * r * 0.4, s * (y1 + 0.05), r + sin(an) * r * 0.4), U.HOLE, Vector3(0, s, 0))
		M.dpx(wh, T, Vector3(fx + cos(an + 0.2) * r * 0.86, s * (y1 + 0.01), r + sin(an + 0.2) * r * 0.86), Color8(62, 62, 58), Vector3(0, s, 0))
	M.dpx(wh, T, Vector3(fx - 0.2, s * (y1 + 0.02), 0.2), U.DIRT, Vector3(0, s, 0))


## Heavy 8x8 chassis after the Oshkosh HEMTT: cab ahead of the front axle, engine and spare wheel behind the cab,
## frame rails, mudguards, fuel tank, air tanks, exhaust stack. Body deck is at z = 1.32 from x = -4.6 to 1.55.
static func _truck(S: Array, T: Dictionary) -> Dictionary:
	var wh := M.part(S, 0.1)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	for s: float in [-1.0, 1.0]:
		for fx: float in [3.05, 1.6, -2.0, -3.45]:
			_wheel(wh, T, fx, s, 0.62)
		# frame rail, mudguards over each axle pair, fuel tank / air tanks between the axle groups, steps
		L.bx(pt, T, -4.55, 4.3, minf(s * 0.45, s * 0.75), maxf(s * 0.45, s * 0.75), 0.78, 1.12, dk)
		for e: Array in [[0.85, 3.8], [-4.2, -1.25]]:
			L.bx(pt, T, float(e[0]), float(e[1]), minf(s * 0.8, s * 1.26), maxf(s * 0.8, s * 1.26), 1.26, 1.34, dk)
			M.dpoly(pt, T, [Vector3(float(e[0]), s * 1.27, 1.26), Vector3(float(e[0]) - 0.02, s * 1.27, 0.95), Vector3(float(e[0]) + 0.12, s * 1.27, 0.95), Vector3(float(e[0]) + 0.12, s * 1.27, 1.26)], U.RUBBER, Vector3(0, s, 0))
		if s > 0.0:
			L.cylf(pt, T, -0.75, 0.55, 0.3, 0.82, L.rp(U.STEEL_D), 10, {"edge": false}, 0.3, s * 0.98)             # fuel tank
			for fx: float in [-0.45, 0.25]:
				L.cylf(pt, T, fx - 0.04, fx + 0.04, 0.32, 0.82, L.rp(U.DARK), 10, {"edge": false}, 0.32, s * 0.98)
			M.dpx(pt, T, Vector3(0.0, s * 1.0, 1.14), U.HAZ, UP)
		else:
			for z: float in [0.68, 0.98]:
				L.cylf(pt, T, -0.7, 0.5, 0.13, z, L.rp(U.STEEL), 8, {"edge": false}, 0.13, s * 1.05)              # air tanks
			U5._box(pt, T, -1.1, -0.78, s * 0.8, s * 1.22, 0.6, 1.1, U.HULL_D)                                      # battery box
	L.bx(pt, T, -4.6, 1.55, -0.78, 0.78, 1.12, 1.32, dk)                                                          # sub-frame
	# cab: flat face, two-pane windscreen, doors with windows, roof hatch ring, team roof panel
	var CZ := 2.78
	L.bx(pt, T, 2.45, 4.5, -HW, HW, 1.05, CZ, sk, Vector3(0.22, 0.05, 0.06))
	L.bx(pt, T, 4.35, 4.72, -HW, HW, 0.72, 1.12, dk)                                                               # bumper
	for s: float in [-1.0, 1.0]:
		var y0 := s * 0.08
		var y1 := s * 1.02
		U._pane(pt, T, [Vector3(4.33, minf(y0, y1), CZ - 0.16), Vector3(4.33, maxf(y0, y1), CZ - 0.16), Vector3(4.5, maxf(y0, y1), 1.95), Vector3(4.5, minf(y0, y1), 1.95)], Vector3(3.5, 0, 2.2), false)
		M.dline(pt, T, Vector3(4.52, s * 0.55, 1.97), Vector3(4.44, s * 0.3, 2.3), U.FRAME, FWD)                    # wiper
		var nl := Vector3(0, s, 0)
		var yy := s * (HW + 0.012)
		U._pane(pt, T, [Vector3(4.15, s * (HW - 0.05), CZ - 0.2), Vector3(3.3, s * (HW - 0.05), CZ - 0.2), Vector3(3.3, yy, 2.0), Vector3(4.25, yy, 2.0)], Vector3(3.5, 0, 2.2), false)
		U._rect(pt, T, [Vector3(4.3, yy, 1.94), Vector3(3.2, yy, 1.94), Vector3(3.2, yy, 1.12), Vector3(4.3, yy, 1.12)], U.DARK, nl)    # door
		M.dline(pt, T, Vector3(3.3, yy, 1.78), Vector3(3.5, yy, 1.78), U.STEEL, nl)
		for i in 3:
			M.dline(pt, T, Vector3(2.9 - i * 0.12, yy, 1.3), Vector3(2.9 - i * 0.12, yy, 1.52), U.STENCIL, nl)
		L.bx(pt, T, 3.3, 4.0, minf(s * 1.0, s * 1.3), maxf(s * 1.0, s * 1.3), 0.6, 0.68, dk)                         # step
		L.bx(pt, T, 3.3, 4.0, minf(s * 1.0, s * 1.3), maxf(s * 1.0, s * 1.3), 0.92, 0.98, dk)
		L.rod(pt, T, Vector3(4.4, s * 1.2, 2.3), Vector3(4.62, s * 1.55, 2.4), 0.025, L.rp(U.DARK), 3)               # mirror
		L.bx(pt, T, 4.59, 4.65, minf(s * 1.45, s * 1.65), maxf(s * 1.45, s * 1.65), 2.12, 2.62, L.rp(U.DARK))
		G._headlight(pt, T, Vector3(4.66, s * 0.85, 0.8))
		M.dpx(pt, T, Vector3(4.73, s * 0.55, 0.92), U.HAZ, FWD)
		L.bx(pt, T, 4.72, 4.86, s * 0.6 - 0.07, s * 0.6 + 0.07, 0.78, 0.98, L.rp(U.STEEL_D))                         # tow eye
		M.dpx(pt, T, Vector3(4.3, s * 0.9, CZ + 0.03), U.HAZ, UP)                                                    # marker lamp
	for i in 6:      # grille slats under the windscreen
		M.dline(pt, T, Vector3(4.52, -0.7, 1.2 + i * 0.1), Vector3(4.52, 0.7, 1.2 + i * 0.1), U.HOLE, FWD)
	var rz := CZ + 0.02
	M.dpoly(pt, T, [Vector3(4.05, -0.95, rz), Vector3(2.75, -0.95, rz), Vector3(2.75, 0.95, rz), Vector3(4.05, 0.95, rz)], U.TEAMG, UP, true)
	G._circ(pt, T, Vector3(3.35, 0.45, rz + 0.01), 0.3, U.DARK, 10)
	L.bx(pt, T, 3.0, 3.1, 0.35, 0.55, CZ, CZ + 0.08, L.rp(U.STEEL_D))
	L.cylz(pt, T, 3.9, -0.7, CZ, CZ + 0.16, 0.1, L.rp(U.HAZ), 6, {"edge": false})                                   # beacon
	G._whip(pt, T, Vector3(2.6, -1.0, CZ - 0.05), 1.3)
	# behind the cab: engine cover with grilles, air cleaner, exhaust stack with heat shield, spare wheel
	L.bx(pt, T, 1.6, 2.45, -1.05, 0.35, 1.32, 2.3, dk, Vector3(0.0, 0.1, 0.08))
	for i in 5:
		M.dline(pt, T, Vector3(1.75 + i * 0.13, -0.95, 2.32), Vector3(1.75 + i * 0.13, 0.25, 2.32), U.HOLE, UP)
	L.cylz(pt, T, 2.2, 0.75, 1.32, 2.5, 0.2, L.rp(U.STEEL_D), 8, {"edge": false})                                   # air cleaner
	L.cylz(pt, T, 2.2, 0.75, 2.5, 2.62, 0.26, L.rp(U.DARK), 8, {"edge": false})
	L.cylz(pt, T, 1.75, 1.0, 1.32, 3.05, 0.09, L.rp(U.DARK), 6, {"edge": false})                                    # exhaust
	L.cylz(pt, T, 1.75, 1.0, 1.7, 2.6, 0.14, L.rp(U.STEEL_D), 6, {"edge": false})
	M.dpx(pt, T, Vector3(1.75, 1.0, 3.07), U.STAIN, UP)
	L.rod(pt, T, Vector3(2.4, 0.4, 1.5), Vector3(2.4, 0.75, 1.9), 0.05, L.rp(U.DARK), 4)                            # intake hose
	_rear_lights(pt, T, -4.6)
	return pt


static func _rear_lights(pt: Dictionary, T: Dictionary, f: float) -> void:
	L.bx(pt, T, f - 0.1, f + 0.1, -HW, HW, 0.7, 0.9, L.rp(U.HULL_D))                                               # under-run bar
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(f - 0.11, s * 1.05, 0.8), U.RED, BACK)
		M.dpx(pt, T, Vector3(f - 0.11, s * 0.9, 0.8), U.HAZ, BACK)
		M.dpoly(pt, T, [Vector3(f - 0.02, s * 1.2 - 0.15, 0.95), Vector3(f - 0.02, s * 1.2 + 0.15, 0.95), Vector3(f - 0.02, s * 1.2 + 0.15, 0.5), Vector3(f - 0.02, s * 1.2 - 0.15, 0.5)], U.RUBBER, BACK)   # mud flap
	L.bx(pt, T, f - 0.22, f - 0.08, -0.1, 0.1, 0.74, 0.9, L.rp(U.STEEL_D))                                           # pintle hook


static func _strap(pt: Dictionary, T: Dictionary, x: float, y0: float, y1: float, z0: float, z1: float) -> void:
	M.dline(pt, T, Vector3(x, y0, z0), Vector3(x, y0, z1), U.TAN, Vector3(0, -1, 0))
	M.dline(pt, T, Vector3(x, y0, z1), Vector3(x, y1, z1), U.TAN, UP)
	M.dline(pt, T, Vector3(x, y1, z1), Vector3(x, y1, z0), U.TAN, Vector3(0, 1, 0))
	M.dpx(pt, T, Vector3(x, y0 - 0.01, z0 + 0.1), U.STEEL, Vector3(0, -1, 0))
	M.dpx(pt, T, Vector3(x, y1 + 0.01, z0 + 0.1), U.STEEL, Vector3(0, 1, 0))


# ====================================================================== LOGISTICS TRUCK
## Cargo truck after the M977 HEMTT: drop-side bed, tarped pallet load under straps, crates, fuel drums, folded
## material-handling crane at the rear.
static func logistics_truck(S: Array, T: Dictionary, a := {}) -> void:
	var pt := _truck(S, T)
	var dk: Array = L.rp(U.HULL_D)
	var bz := 1.32
	L.bx(pt, T, -4.6, 1.5, -HW, HW, bz, bz + 0.12, dk)
	for s: float in [-1.0, 1.0]:      # drop sides in three sections with latches, team stripe, stake pockets
		L.bx(pt, T, -3.7, 1.5, minf(s * (HW - 0.06), s * HW), maxf(s * (HW - 0.06), s * HW), bz + 0.12, bz + 0.62, L.rp(U.HULL))
		var yy := s * (HW + 0.012)
		var nl := Vector3(0, s, 0)
		for x: float in [-0.25, -2.0]:
			M.dline(pt, T, Vector3(x, yy, bz + 0.14), Vector3(x, yy, bz + 0.6), U.DARK, nl)
			L.bx(pt, T, x - 0.07, x + 0.07, minf(yy, yy + s * 0.05), maxf(yy, yy + s * 0.05), bz + 0.4, bz + 0.6, L.rp(U.STEEL_D))
		M.dpoly(pt, T, [Vector3(1.4, yy, bz + 0.3), Vector3(-3.6, yy, bz + 0.3), Vector3(-3.6, yy, bz + 0.46), Vector3(1.4, yy, bz + 0.46)], U.TEAMG, nl, true)
		for i in 6:
			M.dpx(pt, T, Vector3(1.2 - i * 0.95, yy, bz + 0.2), U.HOLE, nl)
	L.bx(pt, T, 1.42, 1.5, -HW, HW, bz + 0.12, bz + 1.1, L.rp(U.HULL))                                               # headboard
	# load: tarped pallets under straps, two crates, three fuel drums, jerry cans
	var ld := M.part(S, 1.5)
	L.bx(ld, T, -1.3, 1.35, -1.05, 1.05, bz + 0.12, bz + 1.35, L.rp(U.CANVAS), Vector3(0.18, 0.18, 0.14))
	for x: float in [0.9, 0.0, -0.9]:
		_strap(ld, T, x, -1.06, 1.06, bz + 0.2, bz + 1.37)
	for i in 4:
		M.dline(ld, T, Vector3(-1.1 + i * 0.55, -0.6, bz + 1.37), Vector3(-0.95 + i * 0.55, 0.5, bz + 1.37), U.CANVAS.darkened(0.2), UP)   # tarp folds
	L.bx(ld, T, -2.5, -1.45, -1.05, 0.0, bz + 0.12, bz + 0.95, L.rp(OLIVE))
	L.bx(ld, T, -2.4, -1.5, 0.1, 1.05, bz + 0.12, bz + 0.75, L.rp(U.TAN))
	M.dline(ld, T, Vector3(-1.98, -1.0, bz + 0.97), Vector3(-1.98, -0.05, bz + 0.97), U.DARK, UP)
	for i in 3:
		M.dline(ld, T, Vector3(-2.3 + i * 0.1, -0.8, bz + 0.97), Vector3(-2.3 + i * 0.1, -0.5, bz + 0.97), U.STENCIL, UP)
	M.dline(ld, T, Vector3(-2.4, 0.57, bz + 0.77), Vector3(-1.5, 0.57, bz + 0.77), U.DARK, UP)
	for e: Array in [[-2.95, -0.75], [-2.95, -0.2], [-3.35, -0.48]]:
		L.cylz(ld, T, float(e[0]), float(e[1]), bz + 0.12, bz + 1.0, 0.27, L.rp(Color8(70, 84, 96)), 10, {"edge": false})
		G._circ(ld, T, Vector3(float(e[0]), float(e[1]), bz + 1.02), 0.2, U.DARK, 8)
		M.dpx(ld, T, Vector3(float(e[0]) + 0.1, float(e[1]), bz + 1.03), U.STEEL, UP)
	for i in 3:
		L.bx(ld, T, -3.05 + i * 0.02, -2.7, 0.3 + i * 0.26, 0.5 + i * 0.26, bz + 0.12, bz + 0.6, L.rp(OLIVE.darkened(0.1)))
		M.dpx(ld, T, Vector3(-2.85, 0.4 + i * 0.26, bz + 0.64), U.DARK, UP)
	# folded material-handling crane on the tail: slewing base, two-section boom lying forward, ram, hook, outriggers
	var cr := M.part(S, 1.6)
	L.bx(cr, T, -4.55, -3.75, -0.55, 0.55, bz + 0.12, bz + 0.7, dk)
	L.cylz(cr, T, -4.15, 0.0, bz + 0.7, bz + 1.15, 0.32, L.rp(U.STEEL_D), 10, {"edge": false})
	L.beam(cr, T, Vector3(-4.15, 0.0, bz + 1.3), Vector3(-1.0, 0.7, bz + 1.65), 0.3, 0.34, L.rp(U.HULL))
	L.beam(cr, T, Vector3(-1.2, 0.7, bz + 1.64), Vector3(0.6, 0.95, bz + 1.6), 0.2, 0.24, L.rp(U.STEEL_D))
	L.rod(cr, T, Vector3(-4.0, 0.05, bz + 0.9), Vector3(-2.9, 0.3, bz + 1.34), 0.07, L.rp(U.STEEL), 5)
	L.rod(cr, T, Vector3(-4.0, 0.05, bz + 0.9), Vector3(-3.5, 0.17, bz + 1.1), 0.11, L.rp(U.DARK), 5)
	M.dline(cr, T, Vector3(0.6, 0.95, bz + 1.5), Vector3(0.6, 0.95, bz + 1.25), U.STEEL)
	L.bx(cr, T, 0.52, 0.68, 0.87, 1.03, bz + 1.1, bz + 1.25, L.rp(U.HAZ.darkened(0.1)))
	for s: float in [-1.0, 1.0]:
		L.bx(cr, T, -4.5, -4.3, minf(s * 0.55, s * 1.2), maxf(s * 0.55, s * 1.2), bz + 0.15, bz + 0.35, L.rp(U.STEEL_D))
		L.bx(cr, T, -4.52, -4.28, s * 1.12 - 0.1, s * 1.12 + 0.1, 0.95, bz + 0.2, L.rp(U.STEEL))
	U6.cable(cr, T, Vector3(-4.0, -0.3, bz + 1.1), Vector3(-1.4, 0.55, bz + 1.5), 0.15, U.DARK, 6)


# ====================================================================== EW TRUCK
## Electronic-warfare truck: HEMTT chassis with a shelter, generator, telescopic mast with a dish, jammer aerials,
## cable reels and a cable run along the shelter.
static func ew_truck(S: Array, T: Dictionary, a := {}) -> void:
	var pt := _truck(S, T)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var bz := 1.32
	var sz := 3.05
	var sh := M.part(S, 1.5)
	L.bx(sh, T, -4.5, 0.2, -HW, HW, bz, sz, sk, Vector3(0.0, 0.0, 0.06))
	L.bx(sh, T, 0.3, 1.5, -1.1, 1.1, bz, bz + 1.1, dk)                                                             # generator set
	for i in 6:
		M.dline(sh, T, Vector3(0.45 + i * 0.17, -1.0, bz + 1.12), Vector3(0.45 + i * 0.17, 0.2, bz + 1.12), U.HOLE, UP)
	L.cylz(sh, T, 1.2, 0.75, bz + 1.1, bz + 1.55, 0.08, L.rp(U.DARK), 6, {"edge": false})
	M.dpx(sh, T, Vector3(1.2, 0.75, bz + 1.57), U.STAIN, UP)
	U6.pipe(sh, T, [Vector3(0.3, 0.6, bz + 0.9), Vector3(0.22, 0.6, bz + 0.9)], 0.07, U.DARK)
	for s: float in [-1.0, 1.0]:
		var yy := s * (HW + 0.012)
		var nl := Vector3(0, s, 0)
		M.dpoly(sh, T, [Vector3(0.1, yy, bz + 0.5), Vector3(-4.4, yy, bz + 0.5), Vector3(-4.4, yy, bz + 0.7), Vector3(0.1, yy, bz + 0.7)], U.TEAMG, nl, true)
		# cable run along the lower edge with junction boxes, lifting eyes, tie-down rings
		U6.pipe(sh, T, [Vector3(0.1, s * (HW + 0.08), bz + 0.2), Vector3(-4.4, s * (HW + 0.08), bz + 0.2)], 0.05, U.DARK)
		for x: float in [-0.6, -2.6]:
			L.bx(sh, T, x - 0.18, x + 0.18, minf(yy, yy + s * 0.1), maxf(yy, yy + s * 0.1), bz + 0.9, bz + 1.25, L.rp(U.STEEL_D))
			M.dline(sh, T, Vector3(x, s * (HW + 0.11), bz + 0.9), Vector3(x, s * (HW + 0.11), bz + 0.25), U.DARK, nl)
			M.dpx(sh, T, Vector3(x + 0.08, s * (HW + 0.12), bz + 1.12), U.GREEN, nl)
		for x: float in [0.05, -4.35]:
			L.bx(sh, T, x - 0.08, x + 0.08, minf(s * 1.1, s * 1.2), maxf(s * 1.1, s * 1.2), sz - 0.04, sz + 0.1, L.rp(U.STEEL_D))
		if s < 0.0:      # air conditioner and filter unit on the left wall
			L.bx(sh, T, -1.9, -1.0, s * (HW + 0.28), s * HW, bz + 0.85, bz + 1.6, dk)
			for i in 4:
				M.dline(sh, T, Vector3(-1.8 + i * 0.22, s * (HW + 0.29), bz + 0.95), Vector3(-1.8 + i * 0.22, s * (HW + 0.29), bz + 1.5), U.HOLE, nl)
		else:            # closed side door with handle, small window, folding step
			U._rect(sh, T, [Vector3(-1.2, yy, sz - 0.2), Vector3(-2.0, yy, sz - 0.2), Vector3(-2.0, yy, bz + 0.05), Vector3(-1.2, yy, bz + 0.05)], U.DARK, nl)
			U._pane(sh, T, [Vector3(-1.4, yy, sz - 0.35), Vector3(-1.8, yy, sz - 0.35), Vector3(-1.8, yy, sz - 0.7), Vector3(-1.4, yy, sz - 0.7)], Vector3(-1.6, 0, 2.4), false)
			M.dline(sh, T, Vector3(-1.3, yy, bz + 0.9), Vector3(-1.3, yy, bz + 1.05), U.STEEL, nl)
			L.bx(sh, T, -2.0, -1.2, HW, HW + 0.3, bz - 0.35, bz - 0.29, dk)
	# rear wall: closed door, ladder to the roof, cable reels on the tail
	U._rect(sh, T, [Vector3(-4.512, -0.45, sz - 0.2), Vector3(-4.512, 0.45, sz - 0.2), Vector3(-4.512, 0.45, bz + 0.05), Vector3(-4.512, -0.45, bz + 0.05)], U.DARK, BACK)
	M.dpx(sh, T, Vector3(-4.52, 0.3, bz + 0.9), U.STEEL, BACK)
	U6.ladder(sh, T, Vector3(-4.52, -0.85, bz), Vector3(-4.52, -0.85, sz), Vector3(0, 0.16, 0), BACK)
	# roof: team panel, hatch, vent, mast base with telescopic mast and dish, two jammer aerials, flat panel array
	var rz := sz + 0.02
	M.dpoly(sh, T, [Vector3(-0.2, -0.9, rz), Vector3(-1.5, -0.9, rz), Vector3(-1.5, 0.9, rz), Vector3(-0.2, 0.9, rz)], U.TEAMG, UP, true)
	U6.hatchc(sh, T, Vector3(-2.2, 0.55, sz), 0.3, 0.28)
	U6.vent(sh, T, Vector3(-2.2, -0.7, sz), 0.16)
	var mz := sz + 2.9
	L.bx(sh, T, -3.75, -3.15, -0.3, 0.3, sz, sz + 0.3, dk)
	L.cylz(sh, T, -3.45, 0.0, sz + 0.3, sz + 1.4, 0.13, L.rp(U.STEEL_D), 8, {"edge": false})
	L.cylz(sh, T, -3.45, 0.0, sz + 1.4, sz + 2.2, 0.1, L.rp(U.STEEL), 8, {"edge": false})
	L.cylz(sh, T, -3.45, 0.0, sz + 2.2, mz, 0.07, L.rp(U.STEEL_D), 8, {"edge": false})
	for z: float in [sz + 1.4, sz + 2.2]:
		L.cylz(sh, T, -3.45, 0.0, z - 0.05, z + 0.05, 0.16, L.rp(U.DARK), 8, {"edge": false})
	var Td := M.sub(T, Vector3(-3.45, 0.0, mz), float(a.get("dish", 0.5)))
	L.cylf(sh, Td, 0.05, 0.3, 0.12, 0.35, L.rp(U.STEEL_D), 14, {"edge": false}, 0.64, 0.0)
	var dd: Array = []
	for k in 14:
		dd.append(Vector3(0.31, cos(TAU * k / 14.0) * 0.6, 0.35 + sin(TAU * k / 14.0) * 0.6))
	M.dpoly(sh, Td, dd, U.WHITE, FWD)
	L.rod(sh, Td, Vector3(0.3, 0.0, 0.35), Vector3(0.75, 0.0, 0.35), 0.03, L.rp(U.DARK), 4)
	M.dpx(sh, Td, Vector3(0.78, 0.0, 0.35), U.DARK, FWD)
	L.bx(sh, Td, -0.12, 0.08, -0.12, 0.12, 0.0, 0.5, dk)
	U6.cable(sh, T, Vector3(-3.45, 0.14, sz + 0.4), Vector3(-3.4, 0.1, mz), -0.12, U.DARK, 8)                        # feeder up the mast
	for e: Array in [[-0.5, -1.0], [-4.2, 1.0]]:
		L.cylz(sh, T, float(e[0]), float(e[1]), sz, sz + 0.3, 0.09, L.rp(U.DARK), 6, {"edge": false})
		L.cylz(sh, T, float(e[0]), float(e[1]), sz + 0.3, sz + 2.0, 0.045, L.rp(U.DARK), 5, {"edge": false})
		M.dpx(sh, T, Vector3(float(e[0]), float(e[1]), sz + 2.03), U.RED, UP)
	L.bx(sh, T, -2.95, -2.85, -1.05, -0.25, sz + 0.1, sz + 0.9, dk)                                                   # panel array
	M.dpoly(sh, T, [Vector3(-2.84, -1.0, sz + 0.85), Vector3(-2.84, -0.3, sz + 0.85), Vector3(-2.84, -0.3, sz + 0.15), Vector3(-2.84, -1.0, sz + 0.15)], U.STEEL_D, FWD)
	for i in 3:
		M.dline(sh, T, Vector3(-2.83, -0.95, sz + 0.3 + i * 0.2), Vector3(-2.83, -0.35, sz + 0.3 + i * 0.2), U.DARK, FWD)
	U6.cable(sh, T, Vector3(-0.5, -1.0, sz + 0.15), Vector3(-2.9, -0.65, sz + 0.12), 0.0, U.DARK, 4)
	U6.cable(sh, T, Vector3(-4.2, 1.0, sz + 0.15), Vector3(-3.6, 0.3, sz + 0.12), 0.0, U.DARK, 4)


# ====================================================================== LOITERING-MUNITION TRUCK
## HEMTT chassis carrying an eighteen-cell launch container that tilts up on two rams, a control cabinet behind
## the cab and a datalink mast.
static func loiter_truck(S: Array, T: Dictionary, a := {}) -> void:
	var pt := _truck(S, T)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var bz := 1.32
	L.bx(pt, T, -4.6, 1.5, -1.1, 1.1, bz, bz + 0.16, dk)
	# control cabinet with doors, cable trunk to the launcher, datalink mast
	L.bx(pt, T, 0.55, 1.5, -1.1, 1.1, bz + 0.16, bz + 1.25, sk)
	for s: float in [-1.0, 1.0]:
		var yy := s * 1.112
		U._rect(pt, T, [Vector3(1.4, yy, bz + 1.15), Vector3(0.65, yy, bz + 1.15), Vector3(0.65, yy, bz + 0.26), Vector3(1.4, yy, bz + 0.26)], U.DARK, Vector3(0, s, 0))
		M.dpx(pt, T, Vector3(0.75, yy, bz + 0.7), U.STEEL, Vector3(0, s, 0))
		M.dpx(pt, T, Vector3(1.25, yy, bz + 1.0), U.GREEN, Vector3(0, s, 0))
	U6.vent(pt, T, Vector3(1.0, -0.6, bz + 1.25), 0.16)
	L.cylz(pt, T, 1.1, 0.7, bz + 1.25, bz + 2.5, 0.05, L.rp(U.STEEL_D), 6, {"edge": false})
	L.bx(pt, T, 1.0, 1.2, 0.55, 0.85, bz + 2.5, bz + 2.75, L.rp(U.DARK))
	M.dpx(pt, T, Vector3(1.21, 0.7, bz + 2.62), U.GLOW, FWD)
	# launch container on a tilting cradle, pivot at the tail
	var el := float(a.get("elev", 0.3))
	var Tl := M.sub(T, Vector3(-4.3, 0.0, bz + 0.3), 0.0, el)
	var lc := M.part(S, 1.6)
	var LX := 4.6
	L.bx(lc, Tl, 0.0, LX, -1.15, 1.15, 0.0, 1.35, sk)
	L.bx(lc, Tl, -0.1, LX + 0.05, -1.05, 1.05, -0.2, 0.0, dk)                                                       # cradle
	for s: float in [-1.0, 1.0]:
		var yy := s * 1.162
		var nl := Vector3(0, s, 0)
		M.dpoly(lc, Tl, [Vector3(LX - 0.2, yy, 0.5), Vector3(0.2, yy, 0.5), Vector3(0.2, yy, 0.72), Vector3(LX - 0.2, yy, 0.72)], U.TEAMG, nl, true)
		for x: float in [1.2, 2.3, 3.4]:      # container ribs
			L.bx(lc, Tl, x - 0.06, x + 0.06, minf(s * 1.15, s * 1.21), maxf(s * 1.15, s * 1.21), 0.0, 1.35, L.rp(U.HULL_D))
		for i in 3:
			M.dline(lc, Tl, Vector3(0.45 + i * 0.12, yy, 0.95), Vector3(0.45 + i * 0.12, yy, 1.2), U.STENCIL, nl)
		M.dpoly(lc, Tl, [Vector3(4.2, yy, 1.2), Vector3(3.8, yy, 1.2), Vector3(3.8, yy, 0.9), Vector3(4.2, yy, 0.9)], U.HAZ, nl)
		# hydraulic rams from the frame to the container
		L.rod(pt, T, Vector3(-0.4, s * 1.0, bz + 0.2), Vector3(-0.4, s * 1.0, bz + 0.2).lerp(Vector3(-4.3 + 2.6 * cos(el), s * 1.0, bz + 0.3 + 2.6 * sin(el)), 0.55), 0.1, L.rp(U.DARK), 6)
		L.rod(pt, T, Vector3(-0.4, s * 1.0, bz + 0.2), Vector3(-4.3 + 2.6 * cos(el), s * 1.0, bz + 0.3 + 2.6 * sin(el)), 0.06, L.rp(U.STEEL), 6)
		L.bx(pt, T, -4.45, -4.15, s * 1.0 - 0.12, s * 1.0 + 0.12, bz + 0.16, bz + 0.42, L.rp(U.STEEL_D))               # pivot block
	# roof: six lid rows as closed hatches with hinges; front face: eighteen cell covers, three fired open
	for i in 3:
		for j in 6:
			var cy := -0.96 + j * 0.384
			var cx := 0.75 + i * 1.45
			M.dpoly(lc, Tl, [Vector3(cx + 0.55, cy - 0.15, 1.37), Vector3(cx - 0.55, cy - 0.15, 1.37), Vector3(cx - 0.55, cy + 0.15, 1.37), Vector3(cx + 0.55, cy + 0.15, 1.37)], U.PLATE, UP)
			M.dpx(lc, Tl, Vector3(cx - 0.6, cy, 1.38), U.DARK, UP)
	for i in 3:
		for j in 6:
			var cy := -0.96 + j * 0.384
			var cz := 0.25 + i * 0.42
			var open := (i == 2 and j == 1) or (i == 1 and j == 4) or (i == 0 and j == 2) or (i == 2 and P.fired(j))
			M.dpoly(lc, Tl, [Vector3(LX + 0.012, cy - 0.15, cz - 0.16), Vector3(LX + 0.012, cy + 0.15, cz - 0.16), Vector3(LX + 0.012, cy + 0.15, cz + 0.16), Vector3(LX + 0.012, cy - 0.15, cz + 0.16)],
				U.HOLE if open else U.WHITE.darkened(0.25), FWD)
			if not open:
				M.dpx(lc, Tl, Vector3(LX + 0.02, cy, cz), U.RED.darkened(0.2), FWD)
	U6.cable(lc, T, Vector3(0.55, -0.5, bz + 0.9), Vector3(-0.6, -0.5, bz + 0.5), 0.2, U.DARK, 5)                     # umbilical
	U6.pipe(lc, T, [Vector3(0.5, 0.5, bz + 0.3), Vector3(-0.3, 0.5, bz + 0.3)], 0.06, U.STEEL_D)
	# jacks down at the tail when the launcher is raised
	for s: float in [-1.0, 1.0]:
		L.cylz(pt, T, -4.3, s * 1.0, 0.12, 1.1, 0.07, L.rp(U.STEEL), 6, {"edge": false})
		L.bx(pt, T, -4.5, -4.1, s * 1.0 - 0.2, s * 1.0 + 0.2, 0.0, 0.1, L.rp(U.STEEL_D))


# ====================================================================== AMBULANCE
## Armoured 4x4 box ambulance: bonneted cab, raised treatment box with red crosses on white, roof vent and air
## conditioner, light bar, rear doors with a folding step, stretcher rack.
static func ambulance(S: Array, T: Dictionary, a := {}) -> void:
	var wh := M.part(S, 0.1)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.15
	for s: float in [-1.0, 1.0]:
		for fx: float in [2.05, -1.75]:
			_wheel(wh, T, fx, s, 0.52, 0.78, 1.16)
			L.bx(pt, T, fx - 0.75, fx + 0.75, minf(s * 0.8, s * 1.19), maxf(s * 0.8, s * 1.19), 1.1, 1.17, dk)     # arch
	L.bx(pt, T, -3.2, 3.3, -0.7, 0.7, 0.55, 1.0, dk)
	L.bx(pt, T, 2.0, 3.3, -hw + 0.05, hw - 0.05, 0.95, 1.6, sk, Vector3(0.3, 0.0, 0.1))                                # bonnet
	L.bx(pt, T, 3.2, 3.5, -hw, hw, 0.6, 0.9, dk)                                                                      # bumper
	var CZ := 2.3
	L.bx(pt, T, 0.55, 2.05, -hw, hw, 0.95, CZ, sk, Vector3(0.45, 0.0, 0.08))                                           # cab
	for s: float in [-1.0, 1.0]:
		var y0 := s * 0.06
		var y1 := s * 0.98
		U._pane(pt, T, [Vector3(1.64, minf(y0, y1), CZ - 0.1), Vector3(1.64, maxf(y0, y1), CZ - 0.1), Vector3(2.02, maxf(y0, y1), 1.66), Vector3(2.02, minf(y0, y1), 1.66)], Vector3(1.0, 0, 1.9), false)
		var yy := s * (hw + 0.012)
		var nl := Vector3(0, s, 0)
		U._pane(pt, T, [Vector3(1.5, s * (hw - 0.07), CZ - 0.14), Vector3(0.8, s * (hw - 0.07), CZ - 0.14), Vector3(0.8, yy, 1.68), Vector3(1.85, yy, 1.68)], Vector3(1.0, 0, 1.9), false)
		U._rect(pt, T, [Vector3(1.9, yy, 1.62), Vector3(0.65, yy, 1.62), Vector3(0.65, yy, 1.0), Vector3(1.9, yy, 1.0)], U.DARK, nl)
		M.dline(pt, T, Vector3(0.75, yy, 1.5), Vector3(0.95, yy, 1.5), U.STEEL, nl)
		G._headlight(pt, T, Vector3(3.26, s * 0.8, 1.0))
		M.dpx(pt, T, Vector3(3.51, s * 0.95, 0.75), U.HAZ, FWD)
		L.rod(pt, T, Vector3(1.95, s * 1.12, 1.8), Vector3(2.15, s * 1.45, 1.9), 0.02, L.rp(U.DARK), 3)
		L.bx(pt, T, 2.12, 2.18, minf(s * 1.36, s * 1.54), maxf(s * 1.36, s * 1.54), 1.7, 2.08, L.rp(U.DARK))
		L.bx(pt, T, 0.9, 1.6, minf(s * 0.95, s * 1.25), maxf(s * 0.95, s * 1.25), 0.56, 0.62, dk)                      # step
		M.dline(pt, T, Vector3(2.15, s * (hw - 0.04), 1.52), Vector3(3.1, s * (hw - 0.04), 1.3), U.SEAM, nl)
		for i in 4:      # bonnet side louvres
			M.dline(pt, T, Vector3(2.4 + i * 0.14, s * (hw - 0.035), 1.12), Vector3(2.4 + i * 0.14, s * (hw - 0.035), 1.3), U.HOLE, nl)
	for i in 5:
		M.dline(pt, T, Vector3(3.31, -0.55, 1.0 + i * 0.1), Vector3(3.31, 0.55, 1.0 + i * 0.1), U.HOLE, FWD)
	L.bx(pt, T, 3.5, 3.72, -0.3, 0.3, 0.62, 0.84, dk)                                                                 # winch
	M.dline(pt, T, Vector3(3.73, -0.15, 0.73), Vector3(3.73, 0.15, 0.73), U.STEEL, FWD)
	# light bar and siren on the cab roof
	L.bx(pt, T, 1.0, 1.25, -0.75, 0.75, CZ, CZ + 0.14, L.rp(U.DARK))
	for y: float in [-0.55, 0.55]:
		L.bx(pt, T, 0.98, 1.27, y - 0.18, y + 0.18, CZ + 0.02, CZ + 0.18, L.rp(Color8(60, 110, 200)))
	L.cylf(pt, T, 1.3, 1.6, 0.09, CZ + 0.12, L.rp(U.STEEL_D), 6, {"edge": false}, 0.14, 0.0)
	G._whip(pt, T, Vector3(0.7, -0.95, CZ - 0.05), 1.2)
	# treatment box
	var bx := M.part(S, 1.5)
	var BZ := 2.95
	L.bx(bx, T, -3.35, 0.55, -hw - 0.05, hw + 0.05, 1.0, BZ, sk, Vector3(0.0, 0.0, 0.1))
	var W := U.WHITE
	for s: float in [-1.0, 1.0]:
		var yy := s * (hw + 0.062)
		var nl := Vector3(0, s, 0)
		# white square with red cross, team stripe low on the side, closed stretcher-locker door, window, grab rail
		M.dpoly(bx, T, [Vector3(-0.5, yy, 2.7), Vector3(-1.7, yy, 2.7), Vector3(-1.7, yy, 1.55), Vector3(-0.5, yy, 1.55)], W, nl)
		M.dpoly(bx, T, [Vector3(-0.95, yy + s * 0.004, 2.6), Vector3(-1.25, yy + s * 0.004, 2.6), Vector3(-1.25, yy + s * 0.004, 1.65), Vector3(-0.95, yy + s * 0.004, 1.65)], U.RED, nl)
		M.dpoly(bx, T, [Vector3(-0.62, yy + s * 0.004, 2.28), Vector3(-1.58, yy + s * 0.004, 2.28), Vector3(-1.58, yy + s * 0.004, 1.98), Vector3(-0.62, yy + s * 0.004, 1.98)], U.RED, nl)
		M.dpoly(bx, T, [Vector3(0.45, yy, 1.15), Vector3(-3.25, yy, 1.15), Vector3(-3.25, yy, 1.32), Vector3(0.45, yy, 1.32)], U.TEAMG, nl, true)
		U._rect(bx, T, [Vector3(-2.0, yy, 2.2), Vector3(-3.1, yy, 2.2), Vector3(-3.1, yy, 1.4), Vector3(-2.0, yy, 1.4)], U.DARK, nl)
		M.dpx(bx, T, Vector3(-2.15, yy, 1.8), U.STEEL, nl)
		U._pane(bx, T, [Vector3(0.3, yy, 2.6), Vector3(-0.2, yy, 2.6), Vector3(-0.2, yy, 2.2), Vector3(0.3, yy, 2.2)], Vector3(0, 0, 2.4), false)
		L.rod(bx, T, Vector3(-2.0, s * (hw + 0.1), 2.5), Vector3(-3.1, s * (hw + 0.1), 2.5), 0.025, L.rp(U.STEEL), 4)
		M.dpx(bx, T, Vector3(-3.3, yy, 2.75), U.HAZ, nl)
		M.dpx(bx, T, Vector3(0.5, yy, 2.75), U.HAZ, nl)
		# rear door leaf with window and hinges
		var y0 := s * 0.04
		var y1 := s * 1.0
		U._rect(bx, T, [Vector3(-3.362, y0, 2.75), Vector3(-3.362, y1, 2.75), Vector3(-3.362, y1, 1.1), Vector3(-3.362, y0, 1.1)], U.DARK, BACK)
		U._pane(bx, T, [Vector3(-3.362, minf(s * 0.25, s * 0.8), 2.55), Vector3(-3.362, maxf(s * 0.25, s * 0.8), 2.55), Vector3(-3.362, maxf(s * 0.25, s * 0.8), 2.15), Vector3(-3.362, minf(s * 0.25, s * 0.8), 2.15)], Vector3(-3.0, 0, 2.3), false)
		for z: float in [1.35, 2.5]:
			L.bx(bx, T, -3.42, -3.35, y1 - 0.05, y1 + 0.05, z - 0.08, z + 0.08, L.rp(U.STEEL_D))
		M.dpx(bx, T, Vector3(-3.37, s * 0.12, 1.85), U.STEEL, BACK)
		M.dpx(bx, T, Vector3(-3.37, s * 1.1, 1.2), U.RED, BACK)
	M.dpoly(bx, T, [Vector3(-3.37, -0.3, 2.05), Vector3(-3.37, 0.3, 2.05), Vector3(-3.37, 0.3, 1.45), Vector3(-3.37, -0.3, 1.45)], W, BACK)
	M.dpoly(bx, T, [Vector3(-3.375, -0.08, 2.0), Vector3(-3.375, 0.08, 2.0), Vector3(-3.375, 0.08, 1.5), Vector3(-3.375, -0.08, 1.5)], U.RED, BACK)
	M.dpoly(bx, T, [Vector3(-3.375, -0.25, 1.83), Vector3(-3.375, 0.25, 1.83), Vector3(-3.375, 0.25, 1.67), Vector3(-3.375, -0.25, 1.67)], U.RED, BACK)
	L.bx(bx, T, -3.7, -3.35, -0.9, 0.9, 0.62, 0.7, dk)                                                                 # folding step
	L.bx(bx, T, -3.45, -3.35, -hw, hw, 0.72, 0.9, dk)
	# roof: big white square with red cross, vent, air conditioner, rear flood lamps, folded stretcher on the rack
	var rz := BZ + 0.02
	M.dpoly(bx, T, [Vector3(-0.6, -0.8, rz), Vector3(-2.2, -0.8, rz), Vector3(-2.2, 0.8, rz), Vector3(-0.6, 0.8, rz)], W, UP)
	M.dpoly(bx, T, [Vector3(-1.2, -0.68, rz + 0.004), Vector3(-1.6, -0.68, rz + 0.004), Vector3(-1.6, 0.68, rz + 0.004), Vector3(-1.2, 0.68, rz + 0.004)], U.RED, UP)
	M.dpoly(bx, T, [Vector3(-0.72, -0.2, rz + 0.004), Vector3(-2.08, -0.2, rz + 0.004), Vector3(-2.08, 0.2, rz + 0.004), Vector3(-0.72, 0.2, rz + 0.004)], U.RED, UP)
	L.bx(bx, T, -0.35, 0.35, -0.5, 0.5, BZ, BZ + 0.26, dk, Vector3(0.05, 0.05, 0.05))                                   # air conditioner
	for i in 4:
		M.dline(bx, T, Vector3(-0.22 + i * 0.15, -0.4, BZ + 0.28), Vector3(-0.22 + i * 0.15, 0.4, BZ + 0.28), U.HOLE, UP)
	U6.vent(bx, T, Vector3(-2.6, 0.6, BZ), 0.16)
	L.rod(bx, T, Vector3(-2.45, -0.95, BZ + 0.1), Vector3(-3.2, -0.95, BZ + 0.1), 0.03, L.rp(U.STEEL), 4)
	L.rod(bx, T, Vector3(-2.45, -0.6, BZ + 0.1), Vector3(-3.2, -0.6, BZ + 0.1), 0.03, L.rp(U.STEEL), 4)
	L.bx(bx, T, -3.15, -2.5, -0.93, -0.62, BZ + 0.1, BZ + 0.16, L.rp(U.CANVAS))
	for y: float in [-0.7, 0.7]:
		L.bx(bx, T, -3.33, -3.2, y - 0.1, y + 0.1, BZ, BZ + 0.14, L.rp(U.DARK))
		M.dpx(bx, T, Vector3(-3.34, y, BZ + 0.08), U.HOT, BACK)
	# spare wheel and jerry can on the box front-left, exhaust under the right side
	L.rod(pt, T, Vector3(-0.2, 0.95, 0.7), Vector3(-1.1, 1.0, 0.7), 0.06, L.rp(U.DARK), 5)
	M.dpx(pt, T, Vector3(-1.12, 1.0, 0.72), U.STAIN, BACK)


# ====================================================================== BREACHER
## Armoured dozer after the M9 ACE: tracked hull with four road wheels a side, front bowl closed by a hazard-striped
## apron/dozer blade on two rams, driver's cupola and engine at the rear, mine-clearing line charge on the roof.
static func breacher(S: Array, T: Dictionary, a := {}) -> void:
	G._run(S, T, -3.0, 2.2, 1.12, 0.5, 0.88, 4, 0.36, false)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var hw := 1.42
	L.bx(pt, T, -2.9, 2.1, -0.85, 0.85, 0.4, 0.95, dk)
	# bowl: open-topped box at the front with thick side walls; spoil inside
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.2, 2.5, minf(s * 1.1, s * hw), maxf(s * 1.1, s * hw), 0.9, 1.9, sk, Vector3(0.5, 0.0, 0.0))
		var yy := s * (hw + 0.012)
		var nl := Vector3(0, s, 0)
		M.dpoly(pt, T, [Vector3(1.6, yy, 1.35), Vector3(-2.8, yy, 1.35), Vector3(-2.8, yy, 1.52), Vector3(1.6, yy, 1.52)], U.TEAMG, nl, true)
		U._rivets(pt, T, Vector3(1.9, yy, 1.0), Vector3(-2.9, yy, 1.0), 16, nl)
		for i in 3:
			M.dline(pt, T, Vector3(0.6 - i * 0.12, yy, 1.6), Vector3(0.6 - i * 0.12, yy, 1.8), U.STENCIL, nl)
		# blade arm, lift ram, hose to the ram
		L.beam(pt, T, Vector3(0.6, s * (hw + 0.14), 1.05), Vector3(2.85, s * (hw + 0.14), 0.75 - P.f("dig")), 0.14, 0.26, dk)
		L.rod(pt, T, Vector3(0.9, s * (hw + 0.14), 1.75), Vector3(2.75, s * (hw + 0.14), 1.0 - P.f("dig")), 0.05, L.rp(U.STEEL), 5)
		L.rod(pt, T, Vector3(0.9, s * (hw + 0.14), 1.75), Vector3(1.9, s * (hw + 0.14), 1.35), 0.09, L.rp(U.DARK), 5)
		U6.cable(pt, T, Vector3(0.2, s * (hw + 0.06), 1.8), Vector3(0.9, s * (hw + 0.14), 1.78), 0.12, U.DARK, 4)
		G._headlight(pt, T, Vector3(2.2, s * 1.25, 1.9))
	L.bx(pt, T, -0.2, 2.4, -1.1, 1.1, 0.9, 1.05, dk)                                                                   # bowl floor
	L.bx(pt, T, -0.2, 0.0, -1.1, 1.1, 1.05, 1.9, L.rp(U.PLATE))                                                        # ejector blade
	M.prism(pt, T, [Vector3(2.2, -1.05, 1.5), Vector3(2.2, 1.05, 1.5), Vector3(0.1, 1.05, 1.62), Vector3(0.1, -1.05, 1.62)], Vector3(0, 0, -0.5), L.rp(Color8(96, 82, 60)))   # spoil
	for e: Array in [[1.6, -0.5], [1.0, 0.4], [0.5, -0.2], [1.9, 0.6], [1.3, -0.8]]:
		M.dpx(pt, T, Vector3(float(e[0]), float(e[1]), 1.6), Color8(70, 60, 44), UP)
		M.dpx(pt, T, Vector3(float(e[0]) + 0.1, float(e[1]) + 0.1, 1.6), Color8(120, 104, 78), UP)
	L.rod(pt, T, Vector3(-0.2, 0.0, 1.5), Vector3(-0.9, 0.0, 1.5), 0.08, L.rp(U.STEEL), 5)                              # ejector ram
	# apron / dozer blade: curved face, hazard stripes, cutting edge, wear plates
	var bl := M.part(S, 1.2)
	var Th := T
	T = M.sub(T, Vector3(0.04, 0, -P.f("dig"))) if P.f("dig") > 0.0 else T
	M.loft(bl, T, [[2.75, PackedVector2Array([Vector2(-1.7, 0.2), Vector2(1.7, 0.2), Vector2(1.7, 1.85), Vector2(-1.7, 1.85)])],
		[3.05, PackedVector2Array([Vector2(-1.7, 0.12), Vector2(1.7, 0.12), Vector2(1.7, 1.15), Vector2(-1.7, 1.15)])]], sk)
	L.bx(bl, T, 3.0, 3.16, -1.72, 1.72, 0.06, 0.26, L.rp(U.STEEL))
	for i in 9:
		var y := -1.6 + i * 0.4
		M.dpoly(bl, T, [Vector3(3.062, y, 0.3), Vector3(3.062, y + 0.2, 0.3), Vector3(3.03, y + 0.4, 0.62), Vector3(3.03, y + 0.2, 0.62)], U.HAZ, FWD)
		M.dpoly(bl, T, [Vector3(3.062, y + 0.2, 0.3), Vector3(3.062, y + 0.4, 0.3), Vector3(3.03, y + 0.6, 0.62), Vector3(3.03, y + 0.4, 0.62)], U.DARK, FWD)
		M.dpx(bl, T, Vector3(3.17, y + 0.1, 0.16), U.RIVET, FWD)
	for s: float in [-1.0, 1.0]:
		L.bx(bl, T, 2.7, 3.1, minf(s * 1.7, s * 1.78), maxf(s * 1.7, s * 1.78), 0.12, 1.5, dk)
	M.dline(bl, T, Vector3(2.76, -1.6, 1.87), Vector3(2.76, 1.6, 1.87), U.STEEL, UP)
	T = Th
	# rear: engine deck with grilles, exhaust, driver's cupola with vision blocks, hatch, stowage, tow gear
	var RZ := 1.95
	L.bx(pt, T, -3.0, -0.2, -hw, hw, 0.9, RZ, sk, Vector3(0.0, 0.25, 0.0))
	var rz := RZ + 0.02
	M.dpoly(pt, T, [Vector3(-0.4, 0.2, rz), Vector3(-1.4, 0.2, rz), Vector3(-1.4, 1.25, rz), Vector3(-0.4, 1.25, rz)], U.TEAMG, UP, true)
	U5._grille(pt, T, -2.7, -1.75, -1.2, 0.0, rz)
	U5._grille(pt, T, -2.7, -1.75, 0.2, 1.2, rz)
	L.cylz(pt, T, -1.0, -0.65, RZ, RZ + 0.42, 0.42, dk, 10, {"edge": false})                                           # cupola
	L.cylz(pt, T, -1.0, -0.65, RZ + 0.42, RZ + 0.5, 0.36, L.rp(U.PLATE), 10, {"edge": false})
	for k in 5:
		var an := -1.2 + k * 0.6
		M.dline(pt, T, Vector3(-1.0 + cos(an) * 0.43, -0.65 + sin(an - 0.2) * 0.43, RZ + 0.3), Vector3(-1.0 + cos(an) * 0.43, -0.65 + sin(an + 0.2) * 0.43, RZ + 0.3), U.GL_SKY, Vector3(cos(an), sin(an), 0))
	L.bx(pt, T, -1.42, -1.3, -0.75, -0.55, RZ + 0.38, RZ + 0.52, L.rp(U.DARK))
	L.cylz(pt, T, -2.85, 1.15, RZ, RZ + 0.55, 0.08, L.rp(U.DARK), 6, {"edge": false})                                   # exhaust
	M.dpx(pt, T, Vector3(-2.85, 1.15, RZ + 0.57), U.STAIN, UP)
	U6.hatchc(pt, T, Vector3(-0.75, -1.2, RZ - 0.02), 0.3, 0.26)
	# line-charge box with rocket rail, closed lid, hose coil seen through the mesh end
	L.bx(pt, T, -1.6, -0.3, 0.3, 1.2, RZ, RZ + 0.45, L.rp(OLIVE))
	M.dpoly(pt, T, [Vector3(-0.4, 0.4, RZ + 0.47), Vector3(-1.5, 0.4, RZ + 0.47), Vector3(-1.5, 1.1, RZ + 0.47), Vector3(-0.4, 1.1, RZ + 0.47)], U.TEAMG, UP, true)
	L.rod(pt, T, Vector3(-1.5, 0.3, RZ + 0.5), Vector3(-0.2, 0.3, RZ + 0.95), 0.035, L.rp(U.STEEL_D), 4)
	L.rod(pt, T, Vector3(-0.9, 0.3, RZ + 0.72), Vector3(-0.3, 0.3, RZ + 0.92), 0.07, L.rp(U.WHITE.darkened(0.2)), 5)
	M.dpx(pt, T, Vector3(-0.28, 0.3, RZ + 0.94), U.RED, FWD)
	U5._box(pt, T, -2.6, -1.8, -hw, -hw - 0.22, 1.2, 1.7, U.HULL_D)
	L.rod(pt, T, Vector3(-2.6, hw + 0.1, 1.75), Vector3(-0.5, hw + 0.1, 1.75), 0.035, L.rp(U.TAN), 4)                    # pioneer tools
	L.bx(pt, T, -0.6, -0.35, hw + 0.04, hw + 0.16, 1.62, 1.88, L.rp(U.STEEL_D))
	L.rod(pt, T, Vector3(-2.6, hw + 0.1, 1.55), Vector3(-1.0, hw + 0.1, 1.55), 0.03, L.rp(U.STEEL), 4)
	U5._rear(pt, T, -3.0, hw, 0.9, RZ)
	L.bx(pt, T, -3.2, -3.0, -0.12, 0.12, 0.6, 0.8, L.rp(U.STEEL_D))
	G._whip(pt, T, Vector3(-2.8, -1.25, RZ), 1.3)
	L.cylz(pt, T, -2.2, -0.6, RZ, RZ + 0.14, 0.1, L.rp(U.HAZ), 6, {"edge": false})
