## Art upgrade batch 10 (2026-12-11): G14 air wing. Veil, Mantaray, Flail, Faraday, Glare, Spindle, Chimera.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const U6 = preload("upg_models6.gd")
const U10 = preload("upg_models10.gd")

const UP := Vector3(0, 0, 1)
const DOWN := Vector3(0, 0, -1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const LG := Color8(128, 134, 136)       # light airframe grey
const MG := Color8(100, 106, 110)
const DG := Color8(72, 78, 84)          # stealth grey
const ARC := Color8(110, 220, 250)
const AMBER := Color8(226, 170, 70)
const COPPER := Color8(196, 128, 70)
const TANB := Color8(150, 134, 96)


# ---------------------------------------------------------------- shared helpers
## Wing panel record for one side: [root-lead, root-trail, tip-lead, tip-trail, thickness].
static func wq(s: float, xl: float, c0: float, y0: float, xtl: float, c1: float, hs: float, z := 0.0, dz := 0.0, th := 0.16) -> Array:
	return [Vector3(xl, s * y0, z), Vector3(xl - c0, s * y0, z), Vector3(xtl, s * hs, z + dz), Vector3(xtl - c1, s * hs, z + dz), th]


static func wp(W: Array, u: float, c: float, lift := 0.02) -> Vector3:
	var h := 0.0
	if c < 0.14:
		h = lerpf(0.0, 0.5, c / 0.14)
	elif c < 0.6:
		h = lerpf(0.5, 0.42, (c - 0.14) / 0.46)
	else:
		h = lerpf(0.42, 0.05, (c - 0.6) / 0.4)
	var th := lerpf(float(W[4]), float(W[4]) * 0.5, u)
	return (W[0] as Vector3).lerp(W[2], u).lerp((W[1] as Vector3).lerp(W[3], u), c) + Vector3(0, 0, h * th + lift)


static func wing(pt: Dictionary, T: Dictionary, W: Array, col: Color) -> void:
	U6.foil(pt, T, W[0], W[1], W[2], W[3], UP, float(W[4]), float(W[4]) * 0.5, L.rp(col), L.rp(col.darkened(0.2)))


static func wteam(pt: Dictionary, T: Dictionary, W: Array, u0: float, u1: float, c0: float, c1: float) -> void:
	M.dpoly(pt, T, [wp(W, u0, c0), wp(W, u1, c0), wp(W, u1, c1), wp(W, u0, c1)], U.TEAMG, UP, true)


static func wl(pt: Dictionary, T: Dictionary, W: Array, u0: float, c0: float, u1: float, c1: float, col: Color) -> void:
	M.dline(pt, T, wp(W, u0, c0, 0.03), wp(W, u1, c1, 0.03), col, UP)


## Control surfaces, a spar seam, an access panel and the tip lamp.
static func wdetail(pt: Dictionary, T: Dictionary, W: Array, s: float, col: Color) -> void:
	var sm := col.darkened(0.38)
	wl(pt, T, W, 0.04, 0.3, 0.96, 0.3, sm)
	wl(pt, T, W, 0.1, 0.74, 0.95, 0.74, U.DARK)
	wl(pt, T, W, 0.52, 0.74, 0.52, 1.0, U.DARK)
	wl(pt, T, W, 0.1, 0.74, 0.1, 1.0, U.DARK)
	U._rect(pt, T, [wp(W, 0.2, 0.4, 0.03), wp(W, 0.34, 0.4, 0.03), wp(W, 0.34, 0.6, 0.03), wp(W, 0.2, 0.6, 0.03)], sm, UP)
	for i in 3:
		M.dpx(pt, T, wp(W, 0.6 + i * 0.08, 0.86, 0.03), U.STEEL_D, UP)
	M.dpx(pt, T, (W[2] as Vector3).lerp(W[3], 0.3) + Vector3(0, s * 0.03, 0.03), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))


static func fin(pt: Dictionary, T: Dictionary, q: Array, nrm: Vector3, th: float, col: Color, team := true) -> void:
	var qq: Array = []
	for v: Vector3 in q:
		qq.append(v + nrm * th * 0.5)
	M.prism(pt, T, qq, nrm * -th, L.rp(col))
	for sd: float in [1.0, -1.0]:
		var o := nrm * sd * (th * 0.5 + 0.015)
		var a0: Vector3 = (q[0] as Vector3).lerp(q[1], 0.55)
		var a1: Vector3 = (q[3] as Vector3).lerp(q[2], 0.55)
		if team:
			M.dpoly(pt, T, [a0.lerp(a1, 0.12) + o, (q[1] as Vector3).lerp(q[2], 0.12) + o, (q[1] as Vector3).lerp(q[2], 0.8) + o, a0.lerp(a1, 0.8) + o], U.TEAMG, nrm * sd, true)
		M.dline(pt, T, (q[0] as Vector3).lerp(q[3], 0.72) + o, (q[1] as Vector3).lerp(q[2], 0.72) + o, U.DARK, nrm * sd)       # rudder hinge


## Framed fighter canopy: glass over a sill with two bow frames, a centre frame, glare streaks and the pilot's helmet.
static func canopy(S: Array, T: Dictionary, x0: float, x1: float, hw: float, z0: float, h: float, lay := 1.4) -> void:
	var cn := M.part(S, lay)
	var hx := func(w: float, hh: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-w, z0), Vector2(-w * 0.62, z0 + hh), Vector2(w * 0.62, z0 + hh), Vector2(w, z0)])
	var xm := lerpf(x0, x1, 0.55)
	var secs := [[x1, hx.call(hw * 0.25, h * 0.12)], [xm, hx.call(hw, h)], [lerpf(x0, x1, 0.2), hx.call(hw * 0.95, h * 0.95)], [x0, hx.call(hw * 0.6, h * 0.35)]]
	M.loft(cn, T, secs, L.rp(U.GL_MID), {"glass": true})
	for fx: float in [xm, lerpf(x0, x1, 0.2)]:
		var k := 1.0 if fx == xm else 0.95
		var pts := [Vector3(fx, -hw * k, z0), Vector3(fx, -hw * k * 0.62, z0 + h * k + 0.02), Vector3(fx, hw * k * 0.62, z0 + h * k + 0.02), Vector3(fx, hw * k, z0)]
		for i in 3:
			M.dline(cn, T, pts[i], pts[i + 1], U.FRAME, UP)
	M.dline(cn, T, Vector3(xm, 0, z0 + h + 0.03), Vector3(lerpf(x0, x1, 0.2), 0, z0 + h * 0.95 + 0.03), U.FRAME, UP)
	for s: float in [-1.0, 1.0]:
		M.dline(cn, T, Vector3(x1, s * hw * 0.25, z0 + 0.02), Vector3(xm, s * (hw + 0.02), z0 + 0.02), U.FRAME, Vector3(0, s, 0.3))
		M.dline(cn, T, Vector3(xm, s * (hw + 0.02), z0 + 0.02), Vector3(x0, s * hw * 0.6, z0 + 0.02), U.FRAME, Vector3(0, s, 0.3))
		M.dline(cn, T, Vector3(lerpf(xm, x1, 0.25), s * hw * 0.55, z0 + h * 0.62), Vector3(lerpf(xm, x1, 0.7), s * hw * 0.38, z0 + h * 0.3), U.GL_GLARE, Vector3(0.3, s, 0.6))
	var hc := Vector3(lerpf(x0, x1, 0.4), 0.0, z0 + h * 0.55)
	M.dpoly(cn, T, [hc + Vector3(0.16, -0.16, 0.2), hc + Vector3(0.16, 0.16, 0.2), hc + Vector3(-0.16, 0.16, 0.2), hc + Vector3(-0.16, -0.16, 0.2)], Color8(58, 66, 62), UP)
	M.dline(cn, T, hc + Vector3(0.17, -0.12, 0.21), hc + Vector3(0.17, 0.12, 0.21), AMBER.darkened(0.3), UP)


static func missile(pt: Dictionary, T: Dictionary, x: float, y: float, z: float, ln: float, r := 0.1, band := U.HAZ) -> void:
	U10._fus(pt, T, [[x + ln * 0.5, r * 0.2], [x + ln * 0.36, r], [x - ln * 0.5, r]], z, U.WHITE.darkened(0.12), 6, y)
	L.cylf(pt, T, x + ln * 0.36, x + ln * 0.5, r, z, L.rp(U.DARK), 6, {"edge": false}, r * 0.2, y)
	L.cylf(pt, T, x + ln * 0.1, x + ln * 0.18, r * 1.04, z, L.rp(band), 6, {"edge": false}, r * 1.04, y)
	for e: Vector3 in [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)]:
		M.dline(pt, T, Vector3(x - ln * 0.36, y, z) + e * r, Vector3(x - ln * 0.5, y, z) + e * r * 2.4, U.STEEL_D, e)


## Engine nacelle ending in a lit nozzle (white-hot core, blue tail), like the giants.
static func engine(S: Array, T: Dictionary, x0: float, x1: float, y: float, z: float, r: float, col: Color) -> void:
	var pt := M.part(S, 1.15)
	L.cylf(pt, T, x1, x0, r, z, L.rp(col), 12, {"edge": false}, r * 0.92, y)
	L.cylf(pt, T, x1 + 0.02, x1 + 0.12, r * 1.03, z, L.rp(U.STEEL_D), 12, {"edge": false}, r * 1.03, y)
	U6.nozzle(S, T, x1, y, z, r * 0.92, r * 0.8, 1.0)


static func pitot(pt: Dictionary, T: Dictionary, x: float, ln := 0.7) -> void:
	L.rod(pt, T, Vector3(x, 0, 0), Vector3(x + ln, 0, 0), 0.025, L.rp(U.STEEL), 3)


static func seams(pt: Dictionary, T: Dictionary, x0: float, x1: float, w0: float, w1: float, z: float, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(x0, s * w0, z), Vector3(x1, s * w1, z), col.darkened(0.38), Vector3(0, s, 0.3))


# ====================================================================== VEIL
## Countermeasure aircraft: single-seat jet carrying two large flare-and-smoke dispenser pods at mid-wing.
static func veil(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, LG, [[6.6, 0.05, 0.04], [4.6, 0.55, 0.36], [1.5, 0.9, 0.56], [-3.0, 0.85, 0.52], [-5.2, 0.5, 0.34]])
	for s: float in [-1.0, 1.0]:
		var W := wq(s, 1.6, 3.2, 0.7, 0.6, 2.3, 5.3, 0.0, 0.0, 0.2)
		wing(pt, T, W, LG)
		wteam(pt, T, W, 0.06, 0.5, 0.1, 0.62)
		wdetail(pt, T, W, s, LG)
		# dispenser pod: nose cone, team band between amber rings, flare ports, smoke nozzle, pylon
		var py := s * 4.3
		var pd := M.part(S, 1.2)
		U10._fus(pd, T, [[3.9, 0.12], [3.2, 0.72], [-2.2, 0.76], [-2.9, 0.5]], -0.15, LG.darkened(0.12), 12, py)
		L.cylf(pd, T, 0.2, 1.9, 0.775, -0.15, L.rp(U.TEAMG), 12, {"edge": false, "team": true}, 0.76, py)
		for x: float in [0.1, 1.95, -1.6]:
			L.cylf(pd, T, x, x + 0.1, 0.785, -0.15, L.rp(AMBER), 12, {"edge": false}, 0.785, py)
		for i in 5:
			for j in 2:
				var an := 0.5 + j * 0.5
				M.dpx(pd, T, Vector3(-0.2 - i * 0.26, py + s * cos(an) * 0.79, -0.15 + sin(an) * 0.79), U.HOLE, Vector3(0, s * cos(an), sin(an)))
		L.cylf(pd, T, -3.2, -2.9, 0.3, -0.15, L.rp(U.DARK), 10, {"edge": false}, 0.46, py)
		M.dline(pd, T, Vector3(3.0, py, 0.6), Vector3(-2.0, py, 0.63), LG.darkened(0.45), UP)
		# tailplane and under-fuselage rail
		var H := wq(s, -3.4, 1.5, 0.6, -4.6, 0.9, 2.6, 0.1, 0.0, 0.1)
		wing(pt, T, H, LG)
		wteam(pt, T, H, 0.2, 0.9, 0.2, 0.8)
		L.rod(pt, T, Vector3(2.5, s * 1.3, -0.3), Vector3(0.5, s * 1.3, -0.3), 0.05, L.rp(U.DARK), 4)
	seams(pt, T, 4.0, -4.6, 0.6, 0.7, 0.3, LG)
	fin(pt, T, [Vector3(-2.2, 0, 0.5), Vector3(-4.2, 0, 3.3), Vector3(-5.3, 0, 3.3), Vector3(-5.0, 0, 0.5)], Vector3(0, 1, 0), 0.14, LG.darkened(0.1))
	L.rod(pt, T, Vector3(-4.3, 0, 3.3), Vector3(-4.2, 0, 3.9), 0.03, L.rp(U.DARK), 3)
	canopy(S, T, 2.3, 4.9, 0.5, 0.34, 0.62)
	# spine: intake louvres, dorsal dome, hatch
	for i in 5:
		M.dline(pt, T, Vector3(1.2 - i * 0.2, -0.3, 0.6), Vector3(1.2 - i * 0.2, 0.3, 0.6), U.HOLE, UP)
	L.cylz(pt, T, -0.6, 0.0, 0.55, 0.85, 0.3, L.rp(U.WHITE.darkened(0.1)), 10, {"edge": false}, 0.12)
	U6.hatchc(pt, T, Vector3(-2.0, 0.0, 0.54), 0.25, 0.2)
	pitot(pt, T, 6.6)
	engine(S, T, -4.4, -5.6, 0.0, 0.0, 0.5, MG)


# ====================================================================== MANTARAY
## Arc-weapon stealth delta: blended body, glowing conduit lines across the wings, two under-wing emitter nacelles
## with lit intakes, missiles on the wing-tip rails.
static func mantaray(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[6.4, 0.05, 0.04], [4.0, 0.7, 0.34], [0.5, 1.3, 0.5], [-3.2, 1.2, 0.42], [-4.6, 0.8, 0.26]])
	for s: float in [-1.0, 1.0]:
		var W := wq(s, 3.6, 7.6, 0.9, -2.6, 1.4, 6.0, 0.0, 0.0, 0.24)
		wing(pt, T, W, DG)
		M.dpoly(pt, T, [wp(W, 0.12, 0.3), wp(W, 0.5, 0.3), wp(W, 0.5, 0.72), wp(W, 0.12, 0.6)], U.TEAMG, UP, true)
		M.dpoly(pt, T, [wp(W, 0.66, 0.12), wp(W, 0.94, 0.12), wp(W, 0.94, 0.8), wp(W, 0.66, 0.66)], U.TEAMG, UP, true)
		# arc conduits: bright lines from the spine out to the emitter and the tip
		wl(pt, T, W, 0.02, 0.2, 0.58, 0.14, ARC)
		wl(pt, T, W, 0.58, 0.14, 0.58, 0.8, ARC)
		wl(pt, T, W, 0.02, 0.78, 0.96, 0.9, ARC.darkened(0.25))
		wl(pt, T, W, 0.1, 0.86, 0.9, 0.96, U.DARK)
		for i in 4:
			M.dpx(pt, T, wp(W, 0.2 + i * 0.07, 0.1, 0.03), AMBER, UP)
		M.dpx(pt, T, (W[2] as Vector3) + Vector3(-0.4, s * 0.03, 0.03), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		# emitter nacelle under the wing: lit intake face, coil rings
		var ny := s * 2.9
		var nc := M.part(S, 0.9)
		U10._fus(nc, T, [[2.2, 0.55], [1.9, 0.62], [-0.8, 0.6], [-1.4, 0.4]], -0.55, DG.lightened(0.12), 12, ny)
		var d: Array = []
		for k in 12:
			d.append(Vector3(2.21, ny + cos(TAU * k / 12.0) * 0.48, -0.55 + sin(TAU * k / 12.0) * 0.48))
		M.dpoly(nc, T, d, ARC, FWD)
		for k in 4:
			M.dline(nc, T, Vector3(2.22, ny, -0.55), Vector3(2.22, ny + cos(TAU * k / 4.0 + 0.4) * 0.45, -0.55 + sin(TAU * k / 4.0 + 0.4) * 0.45), Color8(230, 250, 255), FWD)
		for x: float in [1.4, 0.8, 0.2]:
			L.cylf(nc, T, x, x + 0.1, 0.64, -0.55, L.rp(COPPER), 12, {"edge": false}, 0.64, ny)
		# tip rail and missile
		L.rod(pt, T, Vector3(-2.3, s * 6.05, 0.0), Vector3(-4.2, s * 6.05, 0.0), 0.06, L.rp(U.DARK), 4)
		missile(pt, T, -3.0, s * 6.25, 0.0, 2.6, 0.13)
		# canted fin
		fin(pt, T, [Vector3(-2.2, s * 1.0, 0.36), Vector3(-3.7, s * 1.8, 1.9), Vector3(-4.6, s * 1.8, 1.9), Vector3(-4.4, s * 1.0, 0.36)], Vector3(0, s * 0.89, -0.46), 0.1, DG.darkened(0.08))
	seams(pt, T, 3.6, -4.2, 0.6, 1.0, 0.3, DG)
	canopy(S, T, 1.8, 4.2, 0.48, 0.3, 0.5)
	U6.hatchc(pt, T, Vector3(0.4, 0.0, 0.5), 0.3, 0.24)
	for i in 4:
		M.dline(pt, T, Vector3(-1.2 - i * 0.22, -0.4, 0.44), Vector3(-1.2 - i * 0.22, 0.4, 0.44), U.HOLE, UP)
	L.bx(pt, T, -0.2, 0.3, -0.06, 0.06, 0.5, 0.9, L.rp(U.DARK))                               # blade aerial
	pitot(pt, T, 6.4)
	for s: float in [-1.0, 1.0]:
		engine(S, T, -4.0, -5.0, s * 0.5, 0.05, 0.34, MG)


# ====================================================================== FLAIL
## Flak gunship: stubby armoured body built round a six-barrel rotary cannon, two dorsal drum magazines with team-colour
## caps feeding it through amber belt chutes, short wings, twin fins, twin engines.
static func flail(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, LG, [[3.6, 0.7, 0.5], [2.0, 1.1, 0.85], [-1.0, 1.25, 0.9], [-3.6, 1.0, 0.7], [-5.0, 0.6, 0.4]])
	# gun: housing, six barrels with clamp rings, muzzle shroud
	var gn := M.part(S, 1.3)
	L.bx(gn, T, 3.0, 4.6, -0.75, 0.75, -0.75, 0.35, L.rp(LG.lightened(0.1)), Vector3(0.0, 0.0, 0.0))
	U._rivets(gn, T, Vector3(3.1, -0.762, 0.25), Vector3(4.5, -0.762, 0.25), 6, Vector3(0, -1, 0))
	U._rivets(gn, T, Vector3(3.1, 0.762, 0.25), Vector3(4.5, 0.762, 0.25), 6, Vector3(0, 1, 0))
	M.dpx(gn, T, Vector3(3.8, -0.77, -0.2), U.HOLE, Vector3(0, -1, 0))
	for k in 6:
		var an := TAU * k / 6.0
		L.cylf(gn, T, 4.6, 7.4, 0.13, -0.2 + sin(an) * 0.36, L.rp(U.DARK), 6, {"edge": false}, 0.13, cos(an) * 0.36)
	for x: float in [5.2, 6.2, 7.0]:
		L.cylf(gn, T, x, x + 0.16, 0.56, -0.2, L.rp(U.STEEL_D), 12, {"edge": false}, 0.56)
	L.cylf(gn, T, 7.4, 7.9, 0.6, -0.2, L.rp(Color8(52, 54, 56)), 12, {"edge": false}, 0.6)
	var mz: Array = []
	for k in 12:
		mz.append(Vector3(7.91, cos(TAU * k / 12.0) * 0.5, -0.2 + sin(TAU * k / 12.0) * 0.5))
	M.dpoly(gn, T, mz, U.HOLE, FWD)
	# drum magazines with team caps, amber belt chutes curving down to the gun
	for s: float in [-1.0, 1.0]:
		var dc := Vector3(-0.4 + s * 0.9, s * 0.75, 0.8)
		L.cylz(gn, T, dc.x, dc.y, dc.z, dc.z + 0.7, 0.72, L.rp(LG.darkened(0.1)), 14, {"edge": false})
		L.cylz(gn, T, dc.x, dc.y, dc.z + 0.7, dc.z + 0.85, 0.6, L.rp(U.TEAMG), 14, {"edge": false, "team": true})
		L.cylz(gn, T, dc.x, dc.y, dc.z + 0.3, dc.z + 0.38, 0.74, L.rp(AMBER), 14, {"edge": false})
		var p0 := dc + Vector3(0.6, s * 0.2, 0.5)
		var p1 := Vector3(2.2, s * 1.05, 0.6)
		var p2 := Vector3(3.4, s * 0.78, -0.1)
		L.beam(gn, T, p0, p1, 0.22, 0.12, L.rp(AMBER))
		L.beam(gn, T, p1, p2, 0.22, 0.12, L.rp(AMBER))
		for i in 6:
			var q := p0.lerp(p1, (i + 0.5) / 6.0)
			M.dline(gn, T, q + Vector3(0, -0.1, 0.07), q + Vector3(0, 0.1, 0.07), AMBER.darkened(0.4), UP)
		# wings, fins, tailplanes
		var W := wq(s, 0.4, 2.6, 1.1, -0.8, 1.6, 5.2, -0.1, 0.0, 0.2)
		wing(pt, T, W, LG)
		wteam(pt, T, W, 0.15, 0.85, 0.12, 0.66)
		wdetail(pt, T, W, s, LG)
		L.bx(pt, T, -0.9, 0.0, s * 5.2 - 0.05, s * 5.2 + 0.05, -0.3, 0.25, L.rp(LG.darkened(0.15)))      # tip plate
		fin(pt, T, [Vector3(-2.6, s * 0.9, 0.6), Vector3(-4.2, s * 1.5, 2.9), Vector3(-5.2, s * 1.5, 2.9), Vector3(-4.9, s * 0.9, 0.6)], Vector3(0, s * 0.97, -0.25), 0.12, LG.darkened(0.08))
		var H := wq(s, -3.4, 1.4, 0.8, -4.3, 0.9, 2.8, 0.0, 0.0, 0.1)
		wing(pt, T, H, LG)
		# cheek armour, landing skid
		L.bx(pt, T, 0.6, 2.6, minf(s * 1.1, s * 1.3), maxf(s * 1.1, s * 1.3), -0.5, 0.3, L.rp(LG.darkened(0.12)), Vector3(0.3, 0.2, 0.0))
		L.rod(pt, T, Vector3(1.5, s * 0.9, -0.8), Vector3(-1.5, s * 0.9, -0.8), 0.05, L.rp(U.DARK), 4)
	canopy(S, T, 1.0, 2.9, 0.5, 0.78, 0.6)
	seams(pt, T, 2.0, -4.4, 1.0, 0.9, 0.5, LG)
	L.rod(pt, T, Vector3(-2.0, 0.0, 0.8), Vector3(-2.2, 0.0, 1.9), 0.025, L.rp(U.DARK), 3)
	for s: float in [-1.0, 1.0]:
		engine(S, T, -4.2, -5.4, s * 0.55, 0.0, 0.42, MG)


# ====================================================================== FARADAY
## Arc-cage aircraft: slim jet inside an open tube-frame cage that carries copper conductors out to two ring coils.
static func faraday(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[6.6, 0.05, 0.04], [4.2, 0.6, 0.36], [1.0, 0.95, 0.55], [-3.0, 0.9, 0.5], [-4.8, 0.55, 0.32]])
	var tb: Array = L.rp(MG.lightened(0.1))
	var cg := M.part(S, 1.3)
	for s: float in [-1.0, 1.0]:
		var W := wq(s, 2.0, 4.4, 0.8, -0.6, 2.2, 4.4, 0.0, 0.0, 0.18)
		wing(pt, T, W, DG)
		wteam(pt, T, W, 0.1, 0.9, 0.2, 0.7)
		for i in 5:
			wl(pt, T, W, 0.18 + i * 0.16, 0.2, 0.18 + i * 0.16, 0.7, DG)
		wdetail(pt, T, W, s, DG)
		fin(pt, T, [Vector3(-2.4, s * 0.8, 0.4), Vector3(-4.4, s * 1.9, 2.6), Vector3(-5.6, s * 1.9, 2.6), Vector3(-5.0, s * 0.8, 0.4)], Vector3(0, s * 0.9, -0.44), 0.12, DG.darkened(0.1))
		# cage: upper and lower longerons from the tail frame forward to the coil outrigger, with diagonals
		var yo := s * 5.0
		var top0 := Vector3(-4.2, s * 2.4, 1.6)
		var top1 := Vector3(3.6, yo, 1.0)
		var bot0 := Vector3(-4.2, s * 2.4, -1.4)
		var bot1 := Vector3(3.6, yo, -0.6)
		L.rod(cg, T, top0, top1, 0.09, tb, 5)
		L.rod(cg, T, bot0, bot1, 0.09, tb, 5)
		for i in 6:
			var t0 := i / 5.0
			L.rod(cg, T, top0.lerp(top1, t0), bot0.lerp(bot1, t0), 0.06, tb, 4)
			if i < 5:
				L.rod(cg, T, top0.lerp(top1, t0), bot0.lerp(bot1, t0 + 0.2), 0.045, tb, 4)
		for t: float in [0.2, 0.6]:      # ties to the fuselage
			L.rod(cg, T, top0.lerp(top1, t), Vector3(lerpf(-4.2, 3.6, t), s * 0.6, 0.5), 0.05, tb, 4)
		# copper conductor along the upper longeron on insulators
		L.rod(cg, T, top0 + Vector3(0, 0, 0.22), top1 + Vector3(0, 0, 0.22), 0.04, L.rp(COPPER), 4)
		for i in 5:
			var p := top0.lerp(top1, 0.1 + i * 0.2)
			L.rod(cg, T, p, p + Vector3(0, 0, 0.22), 0.05, L.rp(U.WHITE), 4)
		# ring coil at the front of the outrigger: two concentric rings with spokes, glowing windings
		var rc := Vector3(4.1, yo, 0.2)
		for e: Array in [[1.0, tb], [0.78, L.rp(ARC.darkened(0.2))]]:
			var rr := float(e[0])
			for k in 14:
				var a0 := TAU * k / 14.0
				var a1 := TAU * (k + 1) / 14.0
				L.rod(cg, T, rc + Vector3(0, cos(a0) * rr * s, sin(a0) * rr), rc + Vector3(0, cos(a1) * rr * s, sin(a1) * rr), 0.08 if rr > 0.9 else 0.05, e[1], 4)
		for k in 4:
			var an := PI * 0.25 + PI * 0.5 * k
			L.rod(cg, T, rc, rc + Vector3(0, cos(an), sin(an)), 0.035, tb, 3)
		L.cylf(cg, T, 3.9, 4.3, 0.2, rc.z, L.rp(U.DARK), 8, {"edge": false}, 0.2, yo)
		M.dpx(cg, T, rc + Vector3(0.21, 0, 0), ARC, FWD)
		L.rod(cg, T, top1, rc + Vector3(0, 0, 1.0), 0.06, tb, 4)
		L.rod(cg, T, bot1, rc + Vector3(0, 0, -1.0), 0.06, tb, 4)
	# cross frames joining the two sides at the tail and over the spine
	for z: float in [1.6, -1.4]:
		L.rod(cg, T, Vector3(-4.2, -2.4, z), Vector3(-4.2, 2.4, z), 0.09, tb, 5)
	L.rod(cg, T, Vector3(0.48, -3.8, 1.25), Vector3(0.48, 3.8, 1.25), 0.07, tb, 5)
	L.rod(cg, T, Vector3(-4.2, -2.4, 1.6), Vector3(-4.2, 2.4, -1.4), 0.05, tb, 4)
	# capacitor bank on the spine with cells, bus bar
	L.bx(pt, T, -2.4, -0.4, -0.5, 0.5, 0.5, 0.9, L.rp(DG.darkened(0.15)))
	for i in 6:
		L.cylz(pt, T, -2.2 + i * 0.32, 0.0, 0.9, 1.1, 0.12, L.rp(U.WHITE.darkened(0.1)), 6, {"edge": false})
	L.rod(pt, T, Vector3(-2.3, 0.3, 1.0), Vector3(-0.5, 0.3, 1.0), 0.03, L.rp(COPPER), 3)
	for i in 8:      # sensor strip on the cheek, as on the current sprite
		M.dpx(pt, T, Vector3(3.6 - i * 0.14, -0.72, 0.1), U.HOLE, Vector3(0, -1, 0.3))
		M.dpx(pt, T, Vector3(3.6 - i * 0.14, 0.72, 0.1), U.HOLE, Vector3(0, 1, 0.3))
	canopy(S, T, 2.2, 4.6, 0.46, 0.32, 0.5)
	seams(pt, T, 4.0, -4.2, 0.5, 0.8, 0.3, DG)
	pitot(pt, T, 6.6)
	engine(S, T, -4.2, -5.3, 0.0, 0.0, 0.5, MG)


# ====================================================================== GLARE
## Dazzler aircraft: swept-wing jet carrying a large dazzler head on a four-leg mount, a cooling-panel array behind it,
## white emitter pods on both wing tips and a sensor ball under the nose.
static func glare(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[7.0, 0.05, 0.04], [4.4, 0.65, 0.36], [1.0, 1.05, 0.55], [-3.0, 0.95, 0.5], [-4.6, 0.6, 0.32]])
	for s: float in [-1.0, 1.0]:
		var W := wq(s, 2.6, 4.6, 0.8, -2.4, 1.5, 6.2, 0.0, 0.0, 0.2)
		wing(pt, T, W, DG)
		M.dpoly(pt, T, [wp(W, 0.08, 0.2), wp(W, 0.42, 0.2), wp(W, 0.42, 0.66), wp(W, 0.08, 0.5)], U.TEAMG, UP, true)
		wdetail(pt, T, W, s, DG)
		wl(pt, T, W, 0.45, 0.5, 0.95, 0.5, ARC.darkened(0.2))
		for i in 4:
			M.dline(pt, T, wp(W, 0.12 + i * 0.05, 0.72, 0.03), wp(W, 0.12 + i * 0.05, 0.9, 0.03), U.HOLE, UP)
		# white tip pod with team band, lens and amber rings
		var py := s * 6.35
		var pd := M.part(S, 1.2)
		U10._fus(pd, T, [[-1.4, 0.2], [-1.75, 0.42], [-4.2, 0.42], [-4.5, 0.25]], 0.0, U.WHITE.darkened(0.06), 10, py)
		L.cylf(pd, T, -3.4, -2.6, 0.43, 0.0, L.rp(U.TEAMG), 10, {"edge": false, "team": true}, 0.43, py)
		for x: float in [-2.55, -3.5]:
			L.cylf(pd, T, x, x + 0.08, 0.44, 0.0, L.rp(AMBER), 10, {"edge": false}, 0.44, py)
		L.cylf(pd, T, -1.42, -1.3, 0.2, 0.0, L.rp(U.DARK), 8, {"edge": false}, 0.14, py)
		M.dpx(pd, T, Vector3(-1.29, py, 0.0), ARC, FWD)
		# tall canted fin
		fin(pt, T, [Vector3(-2.2, s * 0.8, 0.4), Vector3(-4.6, s * 2.0, 3.0), Vector3(-5.8, s * 2.0, 3.0), Vector3(-4.8, s * 0.8, 0.4)], Vector3(0, s * 0.9, -0.44), 0.12, DG.darkened(0.1))
	# dazzler head: four legs, bearing ring, drum with glass face and crossed emitter bars
	var dz := M.part(S, 1.6)
	var hc := Vector3(0.4, 0.0, 2.3)
	for e: Array in [[1.0, 0.6], [1.0, -0.6], [-0.3, 0.6], [-0.3, -0.6]]:
		L.rod(dz, T, Vector3(float(e[0]), float(e[1]), 0.5), hc + Vector3((float(e[0]) - 0.35) * 0.5, float(e[1]) * 0.6, -0.4), 0.08, L.rp(MG), 5)
	L.cylz(dz, T, hc.x, 0.0, hc.z - 0.45, hc.z - 0.3, 0.9, L.rp(U.STEEL_D), 16, {"edge": false})
	L.cylz(dz, T, hc.x, 0.0, hc.z - 0.3, hc.z + 0.25, 1.35, L.rp(MG.lightened(0.15)), 20, {"edge": false})
	L.cylz(dz, T, hc.x, 0.0, hc.z + 0.25, hc.z + 0.33, 1.38, L.rp(U.DARK), 20, {"edge": false})
	var gl: Array = []
	for k in 20:
		gl.append(hc + Vector3(cos(TAU * k / 20.0) * 1.22, sin(TAU * k / 20.0) * 1.22, 0.34))
	M.dpoly(dz, T, gl, Color8(40, 92, 120), UP)
	for k in 2:      # two opposite bright quadrants, as on the current sprite
		var a0 := 0.3 + PI * k
		M.dpoly(dz, T, [hc + Vector3(0, 0, 0.35), hc + Vector3(cos(a0) * 1.15, sin(a0) * 1.15, 0.35), hc + Vector3(cos(a0 + 0.6) * 1.15, sin(a0 + 0.6) * 1.15, 0.35), hc + Vector3(cos(a0 + 1.2) * 1.15, sin(a0 + 1.2) * 1.15, 0.35)], ARC, UP)
	for k in 2:
		var an := 0.3 + PI * 0.5 * k
		M.dline(dz, T, hc + Vector3(cos(an) * 1.2, sin(an) * 1.2, 0.36), hc - Vector3(cos(an) * 1.2, sin(an) * 1.2, -0.36), U.FRAME, UP)
	M.dline(dz, T, hc + Vector3(-0.5, -0.7, 0.37), hc + Vector3(0.2, -0.9, 0.37), U.GL_GLARE, UP)
	for k in 10:
		M.dpx(dz, T, hc + Vector3(cos(TAU * k / 10.0) * 1.36, sin(TAU * k / 10.0) * 1.36, 0.0), U.DARK, Vector3(cos(TAU * k / 10.0), sin(TAU * k / 10.0), 0))
	# cooling-panel array behind the head: tilted frame of five dark panels on a team-colour mount
	var ar := M.part(S, 1.5)
	L.bx(ar, T, -2.6, -1.3, -0.7, 0.7, 0.5, 0.75, L.rp(U.TEAMG), Vector3(0.1, 0.1, 0.05), {"team": true})
	var a0 := Vector3(-2.3, -1.1, 0.8)
	var ax := Vector3(0.0, 2.2, 0.0)
	var az := Vector3(-0.45, 0.0, 1.6)
	M.prism(ar, T, [a0, a0 + ax, a0 + ax + az, a0 + az], Vector3(-0.12, 0, -0.03), L.rp(MG))
	for i in 5:
		var p := a0 + ax * (0.04 + i * 0.192) + Vector3(0.02, 0, 0.0)
		M.dpoly(ar, T, [p + az * 0.08, p + ax * 0.16 + az * 0.08, p + ax * 0.16 + az * 0.92, p + az * 0.92], Color8(34, 52, 70), FWD)
		M.dline(ar, T, p + az * 0.5, p + ax * 0.16 + az * 0.5, U.FRAME, FWD)
	U6.cable(ar, T, Vector3(-1.3, 0.3, 0.75), hc + Vector3(-0.6, 0.2, -0.4), 0.2, U.DARK, 6)
	canopy(S, T, 2.6, 4.9, 0.46, 0.32, 0.5)
	seams(pt, T, 4.2, -4.2, 0.55, 0.8, 0.3, DG)
	pitot(pt, T, 7.0)
	L.cylz(pt, T, 4.0, 0.6, -0.75, -0.3, 0.3, L.rp(U.WHITE.darkened(0.1)), 10, {"edge": false}, 0.22)       # sensor ball
	M.dpx(pt, T, Vector3(4.3, 0.6, -0.55), U.GL_SKY, FWD)
	for s: float in [-1.0, 1.0]:
		engine(S, T, -4.0, -5.0, s * 0.5, 0.05, 0.36, MG)


# ====================================================================== SPINDLE
## Chin-turret gunship: compact jet with broad team-colour wings and tip pods; a large powered turret under the nose
## carries a cannon, sight and tan ammunition bin.
static func spindle(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[5.4, 0.3, 0.2], [3.6, 0.95, 0.6], [0.5, 1.3, 0.8], [-3.0, 1.1, 0.66], [-4.6, 0.7, 0.4]])
	for s: float in [-1.0, 1.0]:
		var W := wq(s, 1.4, 3.6, 1.0, -0.2, 2.2, 5.6, 0.1, 0.0, 0.2)
		wing(pt, T, W, DG)
		wteam(pt, T, W, 0.08, 0.92, 0.1, 0.68)
		for i in 4:
			wl(pt, T, W, 0.2 + i * 0.2, 0.1, 0.2 + i * 0.2, 0.68, DG)
		wdetail(pt, T, W, s, DG)
		# tip pod (dark tube) on a short pylon
		U10._fus(pt, T, [[0.6, 0.12], [0.3, 0.32], [-2.6, 0.32], [-2.9, 0.2]], 0.1, U.DARK.lightened(0.08), 10, s * 5.75)
		M.dpx(pt, T, Vector3(0.62, s * 5.75, 0.1), U.GL_SKY, FWD)
		fin(pt, T, [Vector3(-2.0, s * 0.95, 0.5), Vector3(-4.0, s * 2.2, 2.7), Vector3(-5.2, s * 2.2, 2.7), Vector3(-4.6, s * 0.95, 0.5)], Vector3(0, s * 0.87, -0.5), 0.12, DG.darkened(0.1))
		# cheek team flash and ammunition access door
		M.dpoly(pt, T, [Vector3(3.0, s * 1.1, -0.05), Vector3(2.2, s * 1.22, -0.05), Vector3(2.0, s * 1.1, -0.42), Vector3(2.8, s * 1.0, -0.42)], U.TEAMG, Vector3(0, s, -0.3), true)
		U._rect(pt, T, [Vector3(1.4, s * 1.33, 0.0), Vector3(0.4, s * 1.35, 0.0), Vector3(0.4, s * 1.2, -0.4), Vector3(1.4, s * 1.18, -0.4)], DG.darkened(0.4), Vector3(0, s, -0.3))
	canopy(S, T, 2.0, 4.6, 0.6, 0.56, 0.62)
	seams(pt, T, 3.6, -4.2, 0.8, 0.9, 0.5, DG)
	L.cylz(pt, T, -0.6, 0.0, 0.8, 1.0, 0.16, L.rp(U.DARK), 8, {"edge": false})
	U6.hatchc(pt, T, Vector3(-1.8, 0.0, 0.72), 0.28, 0.22)
	# chin turret: bearing ring, drum, cannon with barrel shroud and muzzle brake, sight with lens, tan ammunition bin, feed chute
	var Tt := M.sub(T, Vector3(4.2, 0.0, -0.5), float(a.get("turret", 0.0)))
	var tu := M.part(S, 0.8)
	L.cylz(tu, Tt, 0.0, 0.0, -0.25, 0.0, 0.85, L.rp(U.STEEL_D), 14, {"edge": false})
	L.cylz(tu, Tt, 0.0, 0.0, -1.0, -0.25, 0.75, L.rp(U.DARK.lightened(0.06)), 14, {"edge": false}, 0.8)
	L.cylz(tu, Tt, 0.0, 0.0, -0.2, -0.12, 0.87, L.rp(AMBER), 14, {"edge": false})
	L.bx(tu, Tt, -1.0, -0.2, -0.95, -0.2, -1.05, -0.3, L.rp(TANB))
	L.bx(tu, Tt, -1.0, -0.2, 0.2, 0.95, -1.05, -0.3, L.rp(TANB.darkened(0.12)))
	M.dline(tu, Tt, Vector3(-0.95, -0.962, -0.5), Vector3(-0.25, -0.962, -0.5), TANB.darkened(0.4), Vector3(0, -1, 0))
	L.bx(tu, Tt, 0.5, 1.3, -0.25, 0.25, -0.95, -0.45, L.rp(U.WHITE.darkened(0.15)))                   # cradle
	L.rod(tu, Tt, Vector3(1.2, 0.0, -0.7), Vector3(3.2, 0.0, -0.7), 0.07, L.rp(U.DARK), 6)
	L.rod(tu, Tt, Vector3(1.2, 0.0, -0.7), Vector3(2.1, 0.0, -0.7), 0.12, L.rp(U.STEEL_D), 6)
	L.bx(tu, Tt, 3.1, 3.5, -0.16, 0.16, -0.86, -0.54, L.rp(MG.lightened(0.2)))
	L.cylz(tu, Tt, 0.6, -0.55, -1.05, -0.5, 0.26, L.rp(U.DARK), 10, {"edge": false})
	M.dpoly(tu, Tt, [Vector3(0.87, -0.68, -0.95), Vector3(0.87, -0.42, -0.95), Vector3(0.87, -0.42, -0.6), Vector3(0.87, -0.68, -0.6)], Color8(120, 220, 200), FWD)
	U6.cable(tu, Tt, Vector3(-0.3, -0.5, -0.4), Vector3(0.6, -0.1, -0.5), -0.1, AMBER.darkened(0.3), 4)
	for s: float in [-1.0, 1.0]:
		engine(S, T, -4.0, -5.0, s * 0.6, 0.05, 0.4, MG)


# ====================================================================== CHIMERA
## Anti-tank stealth striker: broad dark body with stepped wings, guided missiles on the tip rails and on two under-wing
## racks, weapon-bay doors, dorsal sensor mast, single fin.
static func chimera(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[6.2, 0.05, 0.04], [4.0, 0.8, 0.36], [0.5, 1.5, 0.56], [-3.2, 1.4, 0.5], [-5.0, 0.9, 0.3]])
	for s: float in [-1.0, 1.0]:
		var W := wq(s, 3.0, 6.4, 1.1, -1.0, 2.4, 3.8, 0.0, 0.0, 0.24)            # inner wing
		var O := wq(s, -0.4, 2.6, 3.8, -2.0, 1.6, 6.0, 0.0, 0.0, 0.16)           # outer panel
		wing(pt, T, W, DG)
		wing(pt, T, O, DG)
		M.dpoly(pt, T, [wp(W, 0.3, 0.22), wp(W, 0.8, 0.3), wp(W, 0.8, 0.56), wp(W, 0.3, 0.5)], U.TEAMG, UP, true)
		wteam(pt, T, O, 0.25, 0.8, 0.2, 0.7)
		wdetail(pt, T, O, s, DG)
		wl(pt, T, W, 0.05, 0.78, 0.95, 0.78, U.DARK)
		for e: Array in [[0.2, 0.62], [0.55, 0.62], [0.2, 0.12]]:      # access panels
			U._rect(pt, T, [wp(W, float(e[0]), float(e[1]), 0.03), wp(W, float(e[0]) + 0.16, float(e[1]), 0.03), wp(W, float(e[0]) + 0.16, float(e[1]) + 0.1, 0.03), wp(W, float(e[0]), float(e[1]) + 0.1, 0.03)], DG.darkened(0.4), UP)
		for i in 4:
			M.dpx(pt, T, wp(W, 0.1 + i * 0.05, 0.2, 0.03), AMBER, UP)
		# tip rail missile, two rack missiles under the inner wing
		L.rod(pt, T, Vector3(-1.9, s * 6.05, 0.0), Vector3(-3.6, s * 6.05, 0.0), 0.06, L.rp(U.DARK), 4)
		missile(pt, T, -2.2, s * 6.25, 0.0, 3.0, 0.13)
		var rk := M.part(S, 0.9)
		for y: float in [2.2, 3.1]:
			L.bx(rk, T, -1.6, 0.4, s * y - 0.06, s * y + 0.06, -0.4, -0.1, L.rp(U.DARK))
			missile(rk, T, -0.4, s * y, -0.58, 3.4, 0.15, U.TEAMG)
		# weapon-bay door seams on the upper body, shoulder intake
		M.dline(pt, T, Vector3(2.0, s * 0.35, 0.52), Vector3(-2.4, s * 0.35, 0.5), DG.darkened(0.4), UP)
		L.bx(pt, T, 1.2, 2.6, minf(s * 0.9, s * 1.5), maxf(s * 0.9, s * 1.5), 0.25, 0.62, L.rp(DG.lightened(0.06)), Vector3(0.0, 0.6, 0.1))
		M.dpoly(pt, T, [Vector3(2.61, s * 0.95, 0.28), Vector3(2.61, s * 1.45, 0.28), Vector3(2.61, s * 1.38, 0.58), Vector3(2.61, s * 1.0, 0.58)], U.HOLE, FWD)
		var H := wq(s, -3.6, 1.6, 0.9, -4.8, 0.9, 3.0, 0.05, 0.0, 0.1)
		wing(pt, T, H, DG)
	fin(pt, T, [Vector3(-2.0, 0, 0.5), Vector3(-4.0, 0, 3.0), Vector3(-5.2, 0, 3.0), Vector3(-4.8, 0, 0.5)], Vector3(0, 1, 0), 0.14, DG.darkened(0.08), false)
	canopy(S, T, 2.0, 4.4, 0.5, 0.3, 0.5)
	M.dpoly(pt, T, [Vector3(0.6, -0.3, 0.58), Vector3(-0.3, -0.3, 0.58), Vector3(-0.3, 0.3, 0.58), Vector3(0.6, 0.3, 0.58)], U.TEAMG, UP, true)
	L.bx(pt, T, -1.0, -0.6, -0.1, 0.1, 0.52, 1.1, L.rp(MG))                                   # sensor mast
	M.dpx(pt, T, Vector3(-0.59, 0.0, 0.95), U.GL_SKY, FWD)
	for x: float in [-1.6, -2.4]:
		U6.hatchc(pt, T, Vector3(x, 0.0, 0.52), 0.22, 0.18)
	M.dpoly(pt, T, [Vector3(5.0, -0.25, 0.2), Vector3(4.5, -0.42, 0.28), Vector3(4.5, 0.42, 0.28), Vector3(5.0, 0.25, 0.2)], U.GL_DEEP, UP)      # nose sight window
	pitot(pt, T, 6.2)
	for s: float in [-1.0, 1.0]:
		engine(S, T, -4.4, -5.4, s * 0.6, 0.02, 0.36, MG)
