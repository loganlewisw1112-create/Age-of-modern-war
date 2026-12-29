## Art upgrade (2026-12-11): Rifleman. Same soldier as the current sprite (olive camouflage, team helmet band and
## shoulder patches, rifle at the low ready), with real kit: plate carrier and pouches, pack, radio, knee pads, optic.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const OD := Color8(122, 128, 86)
const OD_D := Color8(74, 80, 54)
const OD_L := Color8(142, 146, 100)
const VEST := Color8(60, 62, 48)
const SKIN := Color8(198, 152, 118)
const BOOT := Color8(48, 42, 36)
const GUN := Color8(36, 38, 40)


static func rifleman(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	# legs in a slight stride, boots, knee pads
	for s: float in [-1.0, 1.0]:
		var fx := 0.07 * s
		L.bx(pt, T, fx - 0.1, fx + 0.16, minf(s * 0.04, s * 0.2), maxf(s * 0.04, s * 0.2), 0.0, 0.14, L.rp(BOOT))
		L.bx(pt, T, fx - 0.09, fx + 0.09, minf(s * 0.07, s * 0.2), maxf(s * 0.07, s * 0.2), 0.14, 0.5, L.rp(OD))
		L.bx(pt, T, fx * 0.6 - 0.1, fx * 0.6 + 0.1, minf(s * 0.06, s * 0.21), maxf(s * 0.06, s * 0.21), 0.5, 0.92, L.rp(OD))
		L.bx(pt, T, fx + 0.06, fx + 0.12, minf(s * 0.06, s * 0.18), maxf(s * 0.06, s * 0.18), 0.44, 0.58, L.rp(VEST.darkened(0.25)))
		M.dpx(pt, T, Vector3(fx * 0.6, s * 0.215, 0.72), OD_D, Vector3(0, s, 0))
		L.bx(pt, T, -0.08, 0.1, minf(s * 0.2, s * 0.27), maxf(s * 0.2, s * 0.27), 0.62, 0.82, L.rp(OD_D))      # thigh pocket
	# belt, torso, plate carrier with pouches, pack, radio with aerial
	L.bx(pt, T, -0.13, 0.13, -0.22, 0.22, 0.9, 1.0, L.rp(VEST.darkened(0.2)))
	L.bx(pt, T, -0.12, 0.12, -0.21, 0.21, 1.0, 1.48, L.rp(OD))
	L.bx(pt, T, -0.16, 0.17, -0.2, 0.2, 1.02, 1.42, L.rp(VEST), Vector3(0.02, 0.02, 0.02))
	for i in 3:
		L.bx(pt, T, 0.17, 0.23, -0.17 + i * 0.12, -0.07 + i * 0.12, 1.02, 1.2, L.rp(VEST.darkened(0.12)))
		M.dpx(pt, T, Vector3(0.235, -0.12 + i * 0.12, 1.17), VEST.darkened(0.45), FWD)
	L.bx(pt, T, -0.32, -0.16, -0.17, 0.17, 1.0, 1.44, L.rp(OD_D), Vector3(0.03, 0.0, 0.03))
	L.bx(pt, T, -0.3, -0.18, -0.15, 0.15, 1.44, 1.52, L.rp(OD_L))                                    # bedroll
	L.bx(pt, T, -0.2, -0.12, -0.24, -0.17, 1.2, 1.44, L.rp(GUN))
	L.rod(pt, T, Vector3(-0.16, -0.2, 1.44), Vector3(-0.2, -0.2, 1.95), 0.008, L.rp(GUN), 3)
	for e: Vector3 in [Vector3(0.0, 0.1, 1.49), Vector3(-0.05, -0.12, 1.49), Vector3(-0.24, 0.05, 1.45)]:
		M.dpx(pt, T, e, OD_D, UP)
	# arms: upper arms with team patches, forearms down to the rifle, gloves
	var hr := Vector3(0.3, 0.22, 1.16)       # right hand on the grip
	var hl := Vector3(0.58, 0.12, 1.22)      # left hand on the fore-end
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(0.0, s * 0.28, 1.4)
		var el := Vector3(0.06, s * 0.31, 1.12) if s > 0.0 else Vector3(0.2, s * 0.26, 1.14)
		L.beam(pt, T, sh, el, 0.09, 0.09, L.rp(OD))
		L.beam(pt, T, el, hr if s > 0.0 else hl, 0.075, 0.075, L.rp(OD_L))
		M.dpoly(pt, T, [Vector3(-0.07, s * 0.335, 1.44), Vector3(0.07, s * 0.335, 1.44), Vector3(0.08, s * 0.35, 1.24), Vector3(-0.06, s * 0.35, 1.24)], U.TEAMG, Vector3(0, s, 0), true)
		M.dpoly(pt, T, [Vector3(-0.07, s * 0.24, 1.455), Vector3(0.07, s * 0.24, 1.455), Vector3(0.07, s * 0.33, 1.445), Vector3(-0.07, s * 0.33, 1.445)], U.TEAMG, UP, true)
	for h: Vector3 in [hr, hl]:
		L.bx(pt, T, h.x - 0.04, h.x + 0.05, h.y - 0.05, h.y + 0.05, h.z - 0.05, h.z + 0.05, L.rp(BOOT.lightened(0.1)))
	# rifle at the low ready: stock, receiver, magazine, optic, hand guard, barrel with muzzle device, sling
	var gn := M.part(S, 1.3)
	var g0 := Vector3(0.08, 0.24, 1.22)
	var g1 := Vector3(0.72, 0.12, 1.27)
	L.beam(gn, T, Vector3(-0.1, 0.27, 1.24), g0, 0.04, 0.09, L.rp(GUN.lightened(0.12)))
	L.beam(gn, T, g0, Vector3(0.4, 0.18, 1.245), 0.045, 0.1, L.rp(GUN))
	L.beam(gn, T, Vector3(0.4, 0.18, 1.245), g1, 0.05, 0.07, L.rp(Color8(86, 80, 60)))
	L.rod(gn, T, g1, Vector3(1.05, 0.06, 1.3), 0.016, L.rp(GUN), 4)
	L.rod(gn, T, Vector3(1.0, 0.065, 1.295), Vector3(1.1, 0.055, 1.305), 0.026, L.rp(U.STEEL_D), 4)
	L.beam(gn, T, Vector3(0.26, 0.21, 1.2), Vector3(0.33, 0.2, 1.02), 0.035, 0.07, L.rp(GUN.lightened(0.18)))     # magazine
	L.bx(gn, T, 0.18, 0.36, 0.18, 0.24, 1.3, 1.36, L.rp(GUN.lightened(0.08)))                               # optic
	M.dpx(gn, T, Vector3(0.365, 0.21, 1.33), Color8(200, 80, 60), FWD)
	M.dline(gn, T, Vector3(-0.04, 0.24, 1.22), Vector3(0.0, 0.2, 1.42), Color8(120, 112, 84), Vector3(0, 1, 0))
	# head: face, chin strap, helmet with rim, team band, cover patches, goggles, night-vision mount
	var hd := M.part(S, 1.5)
	L.bx(hd, T, -0.07, 0.07, -0.07, 0.07, 1.48, 1.54, L.rp(SKIN.darkened(0.15)))
	L.bx(hd, T, -0.1, 0.11, -0.1, 0.1, 1.54, 1.74, L.rp(SKIN))
	M.dline(hd, T, Vector3(0.112, -0.06, 1.63), Vector3(0.112, 0.06, 1.63), SKIN.darkened(0.4), FWD)
	M.dpx(hd, T, Vector3(0.112, -0.05, 1.67), Color8(40, 36, 32), FWD)
	M.dpx(hd, T, Vector3(0.112, 0.05, 1.67), Color8(40, 36, 32), FWD)
	for s: float in [-1.0, 1.0]:
		M.dline(hd, T, Vector3(0.02, s * 0.102, 1.72), Vector3(0.06, s * 0.102, 1.55), VEST.darkened(0.3), Vector3(0, s, 0))
	L.cylz(hd, T, 0.0, 0.0, 1.7, 1.84, 0.16, L.rp(OD), 12, {"edge": false})
	L.cylz(hd, T, 0.0, 0.0, 1.84, 1.92, 0.16, L.rp(OD_L), 12, {"edge": false}, 0.09)
	L.cylz(hd, T, 0.0, 0.0, 1.7, 1.79, 0.172, L.rp(U.TEAMG), 12, {"edge": false, "team": true})
	for k in 5:
		var an := 0.4 + TAU * k / 5.0
		M.dpx(hd, T, Vector3(cos(an) * 0.13, sin(an) * 0.13, 1.86), OD_D, UP)
		M.dpx(hd, T, Vector3(cos(an + 0.6) * 0.163, sin(an + 0.6) * 0.163, 1.81), OD_D, Vector3(cos(an + 0.6), sin(an + 0.6), 0))
	L.bx(hd, T, 0.13, 0.18, -0.03, 0.03, 1.86, 1.91, L.rp(GUN))
	L.bx(hd, T, 0.12, 0.17, -0.09, 0.09, 1.8, 1.85, L.rp(Color8(50, 54, 58)))
	M.dline(hd, T, Vector3(0.172, -0.07, 1.83), Vector3(0.172, 0.07, 1.83), U.GL_SKY, FWD)
