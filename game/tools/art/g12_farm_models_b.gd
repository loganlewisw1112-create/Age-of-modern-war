extends RefCounted
## G12 farms, lane farm12db: design models for two new Human A farm buildings (docs: .plan/s12/tmp/farm12db/farm_b.md).
##   Container Grow Lab: three converted 40 ft high-cube containers side by side on one 4 x 4 tile plot (16 m), a
##     10 ft cold store, a water tank and a battery cabinet. Two Work Crews per container (owner, 2026-12-07).
##   Vertical Grow Tower: a 12.8 m glazed grow tower (13 shelves either side of a stacker lift) with a processing hall
##     in front, on a 4 x 4 tile plot. It needs 2 Work Crews to run (owner, 2026-12-07).
## Metre models on the project kit (tools/art/g12_lib.gd: 4 m per 64x32 tile, 9.8 px per metre of height);
## f = forward, r = right, z = up; buildings centred on their footprint (+f = lower right of the screen, +r = lower left).
## Design proposals only: nothing here is wired into the game, nothing is written under assets/.
##
## Real bases (sources in farm_b.md):
##   Freight Farms Greenery / Greenery S (40 ft x 8 ft x 9.5 ft, 8 t; inset rear bay with the climate unit; stainless
##     seedling bench with two ebb-and-flow troughs; 88 plant panels of 5 channels hanging on sliding racks; rigid LED
##     arrays between the rows; 90 gal cultivation tank).
##   Intelligent Growth Solutions Growth Towers (6, 9 or 12 m tall, stacked trays with their own LEDs, a central lift);
##     Jones Food Company Scunthorpe (17 tiers to 12 m); AeroFarms (12 levels, 9 m); Plenty Compton (robots move the
##     towers, seeding and transplanting on a conveyor line).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const W = preload("res://tools/art/g12_wood_models.gd")

const A_HULL := Color8(100, 108, 98)
const A_DARK := Color8(72, 78, 76)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const STAIN := Color8(176, 182, 182)
const DARK := Color8(44, 46, 48)
const PALE := Color8(196, 198, 190)
const WHITE := Color8(212, 214, 206)
const PANEL_W := Color8(214, 218, 208)
const CONC := Color8(150, 146, 136)
const CONC_D := Color8(118, 116, 108)
const HAZ := Color8(214, 168, 58)
const HAZ_K := Color8(36, 36, 34)
const LAMP := Color8(234, 222, 160)
const RED := Color8(196, 52, 48)
const AMBER := Color8(246, 178, 60)
const TEAMG := Color8(152, 152, 152)
const SOLAR := Color8(44, 56, 84)
const CRATE := Color8(62, 92, 112)
const TANK := Color8(70, 84, 86)
const SAWN := Color8(196, 164, 112)
const SACK := Color8(204, 190, 150)
# crops: young (pale) to ripe (deep)
const LEAF_Y := Color8(168, 200, 104)
const LEAF := Color8(98, 160, 70)
const LEAF_D := Color8(62, 112, 56)
const SOIL := Color8(92, 74, 56)
# grow light: lit LED face, its glow (translucent) and an unlit LED
const LED := Color8(250, 130, 230)
const GLOW := Color(0.96, 0.36, 0.86, 0.34)
const LED_OFF := Color8(70, 66, 74)
const GLASS_T := Color(0.52, 0.72, 0.82, 0.24)

## [key, label, footprint in tiles, what it is]
const LIST := [["a_grow_lab", "CONTAINER GROW LAB", 4, "HUMAN A FARM"], ["a_grow_tower", "VERTICAL GROW TOWER", 4, "HUMAN A FARM"]]

# Container Grow Lab layout (world metres on the 16 m plot)
const CF := -1.1                          # container centre f (door end at f 5.0, rear at -7.2)
const CR := [-5.4, -1.9, 1.6]             # container centres r (1.06 m gaps)
const HL := 6.095                         # half length of a 40 ft container
const HW := 1.22                          # half width
const Z0 := 0.25                          # floor on concrete sleepers
const CH := 2.9                           # high-cube height

# Vertical Grow Tower layout
const TF0 := -7.4
const TF1 := -0.6
const TW := 3.0
const TH := 12.8
const TIER0 := 0.55
const TIERP := 0.92
const NT := 13
const HF1 := 4.4                          # processing hall: f TF1..HF1, r HR0..HR1, 4.4 m high
const HR0 := -6.6
const HR1 := 3.0
const HH := 4.4


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	match id:
		"a_grow_lab": grow_lab(S, T, a)
		"a_grow_tower": grow_tower(S, T, a)


static func _h(i: int) -> float:
	var x := sin(float(i) * 12.9898 + 4.1) * 43758.5453
	return x - floor(x)


static func _leaf(st: float) -> Color:
	return LEAF_Y.lerp(LEAF, clampf(st, 0.0, 1.0))


# ------------------------------------------------------------------ shared parts
## A Work Crew (Human A engineer: olive coverall, hi-vis vest, orange helmet) at feet p, facing yaw (rad, in T), in a
## working pose. j: turn (extra yaw), bend (0..1 forward lean), crouch (0..1 knees bent), stride (-1..1 step),
## hl / hr (hand points in the worker's own frame: forward, left-right, up, from the feet), hold ("crate" with
## fill hold_fill, "knife", "plug", "sack", "tablet", "handle").
static func crew(S: Array, T: Dictionary, p: Vector3, yaw: float, j := {}) -> void:
	var pt := M.part(S, 2)
	var cloth := Color8(96, 104, 80)
	var y := yaw + float(j.get("turn", 0.0))
	var f := Vector3(cos(y), sin(y), 0)
	var sd := Vector3(-sin(y), cos(y), 0)
	var up := Vector3(0, 0, 1)
	var bend := float(j.get("bend", 0.0))
	var crouch := float(j.get("crouch", 0.0))
	var stride := float(j.get("stride", 0.0))
	var hip := p + up * (0.92 - 0.34 * crouch) - f * (0.08 * bend + 0.1 * crouch)
	var b := bend * 1.1
	var sp := up * cos(b) + f * sin(b)
	var chest := hip + sp * 0.5
	for s: float in [-1.0, 1.0]:
		var h := hip + sd * 0.1 * s
		var ft := p + sd * 0.12 * s + f * stride * 0.22 * s
		var kn := (h + ft) * 0.5 + f * (0.05 + 0.3 * crouch)
		L.rod(pt, T, h, kn, 0.08, L.rp(cloth.darkened(0.12)), 5)
		L.rod(pt, T, kn, ft, 0.07, L.rp(cloth.darkened(0.12)), 5)
		M.dpx(pt, T, ft + f * 0.06, Color8(34, 30, 26))
	L.rod(pt, T, hip, chest + sp * 0.03, 0.17, L.rp(cloth), 6)
	L.rod(pt, T, hip + sp * 0.16, chest - sp * 0.02, 0.19, L.rp(W.HIVIS), 6)
	var hc := chest + sp * 0.22
	L.cylz(pt, T, hc.x, hc.y, hc.z - 0.11, hc.z + 0.09, 0.095, L.rp(W.SKIN), 7)
	L.cylz(pt, T, hc.x, hc.y, hc.z + 0.01, hc.z + 0.15, 0.13, L.rp(W.ORANGE), 8, {}, 0.08)
	var hands: Array = [hip - sd * 0.26 + up * 0.05, hip + sd * 0.26 + up * 0.05]
	if j.has("hl"):
		var a0: Vector3 = j.hl
		var a1: Vector3 = j.get("hr", a0 + Vector3(0, 0.3, 0))
		hands = [p + f * a0.x + sd * a0.y + up * a0.z, p + f * a1.x + sd * a1.y + up * a1.z]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := chest - sp * 0.03 + sd * 0.2 * s
		var hd: Vector3 = hands[i]
		if sh.distance_to(hd) > 0.68:
			hd = sh + (hd - sh).normalized() * 0.68
			hands[i] = hd
		var el := (sh + hd) * 0.5 - up * 0.08 + sd * 0.07 * s
		L.rod(pt, T, sh, el, 0.055, L.rp(cloth), 4)
		L.rod(pt, T, el, hd, 0.05, L.rp(cloth), 4)
		M.dpx(pt, T, hd, W.SKIN)
	var mid: Vector3 = (hands[0] + hands[1]) * 0.5
	match String(j.get("hold", "")):
		"crate":
			crate(pt, T, mid - up * 0.12 + f * 0.12, y + PI * 0.5, float(j.get("hold_fill", 1.0)))
		"knife":
			var hr: Vector3 = hands[1]
			L.beam(pt, T, hr, hr + f * 0.16 - up * 0.04, 0.03, 0.01, L.rp(STAIN))
		"plug":
			var hl: Vector3 = hands[0]
			L.bx(pt, M.sub(T, hl, y), -0.04, 0.04, -0.04, 0.04, -0.04, 0.03, L.rp(SOIL))
			L.bx(pt, M.sub(T, hl, y), -0.05, 0.05, -0.05, 0.05, 0.03, 0.1, L.rp(LEAF_Y))
		"sack":
			L.bx(pt, M.sub(T, mid + f * 0.08, y), -0.18, 0.18, -0.25, 0.25, -0.12, 0.12, L.rp(SACK))
		"tablet":
			var hl2: Vector3 = hands[0]
			L.bx(pt, M.sub(T, hl2, y), -0.08, 0.08, -0.11, 0.11, 0.0, 0.02, L.rp(DARK))
			M.dpx(pt, T, hl2 + up * 0.03, Color8(120, 200, 220))


## Plastic harvest crate 0.6 x 0.4 x 0.28 m, bottom centre c, long side along yaw; fill 0..1 of lettuce heads.
static func crate(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float, fill: float) -> void:
	var Tc := M.sub(T, c, yaw)
	L.bx(pt, Tc, -0.3, 0.3, -0.2, 0.2, 0.0, 0.28, L.rp(CRATE))
	M.dline(pt, Tc, Vector3(-0.1, -0.205, 0.21), Vector3(0.1, -0.205, 0.21), DARK, Vector3(0, -1, 0))
	M.dline(pt, Tc, Vector3(-0.1, 0.205, 0.21), Vector3(0.1, 0.205, 0.21), DARK, Vector3(0, 1, 0))
	M.dline(pt, Tc, Vector3(0.305, -0.1, 0.21), Vector3(0.305, 0.1, 0.21), DARK, Vector3(1, 0, 0))
	if fill <= 0.0:
		M.dpoly(pt, Tc, [Vector3(-0.26, -0.16, 0.285), Vector3(0.26, -0.16, 0.285), Vector3(0.26, 0.16, 0.285), Vector3(-0.26, 0.16, 0.285)], Color8(34, 50, 62), Vector3(0, 0, 1))
		return
	var top := 0.04 + 0.3 * fill
	L.bx(pt, Tc, -0.27, 0.27, -0.17, 0.17, 0.04, top, L.rp(LEAF), Vector3(0.04, 0.04, 0.04), {"edge": false})
	for i in 6:
		M.dpx(pt, Tc, Vector3(-0.18 + (i % 3) * 0.18, -0.08 + (i / 3) * 0.16, top + 0.01), LEAF_D if i % 2 == 0 else LEAF_Y, Vector3(0, 0, 1))


## Pallet 1.2 m (along yaw) x 0.8 m at c (ground), with n crates on it (2 x 2 a layer, up to 4 layers).
static func pallet(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float, n: int, fill := 1.0) -> void:
	var Tp := M.sub(T, c, yaw)
	for r: float in [-0.33, 0.0, 0.33]:
		L.bx(pt, Tp, -0.6, 0.6, r - 0.05, r + 0.05, 0.0, 0.1, L.rp(SAWN.darkened(0.2)))
	L.bx(pt, Tp, -0.6, 0.6, -0.4, 0.4, 0.1, 0.14, L.rp(SAWN))
	for i in mini(n, 16):
		var k := i / 4
		var q := i % 4
		crate(pt, Tp, Vector3(-0.3 if q % 2 == 0 else 0.3, -0.2 if q < 2 else 0.2, 0.14 + k * 0.29), 0.0, fill)


## Hand pallet jack under a pallet: forks along yaw, handle tilted back toward -x (where the worker pulls).
static func jack(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float) -> void:
	var Tj := M.sub(T, c, yaw)
	for r: float in [-0.25, 0.25]:
		L.bx(pt, Tj, -0.6, 0.55, r - 0.08, r + 0.08, 0.0, 0.08, L.rp(Color8(176, 60, 40)))
	L.bx(pt, Tj, -0.85, -0.6, -0.3, 0.3, 0.0, 0.35, L.rp(Color8(176, 60, 40)))
	L.cylr(pt, Tj, -0.75, 0.08, -0.12, 0.12, 0.08, L.rp(DARK), 8)
	L.rod(pt, Tj, Vector3(-0.75, 0.0, 0.35), Vector3(-1.25, 0.0, 1.05), 0.03, L.rp(DARK), 4)
	L.rod(pt, Tj, Vector3(-1.25, -0.14, 1.05), Vector3(-1.25, 0.14, 1.05), 0.03, L.rp(DARK), 4)


# ================================================================== CONTAINER GROW LAB
## A growing strip in one channel of a plant panel: f0..f1 at the panel face r, plants sticking out toward side s.
static func _strip(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, s: float, z: float, st: float) -> void:
	if st <= 0.0 or f1 - f0 < 0.1:
		return
	var d := 0.03 + 0.11 * st
	var h := 0.05 + 0.17 * st
	var r0 := r + s * 0.03
	var r1 := r0 + s * d
	L.bx(pt, T, f0, f1, minf(r0, r1), maxf(r0, r1), z - 0.03, z - 0.03 + h, L.rp(_leaf(st)), Vector3.ZERO, {"edge": false})
	var n := int((f1 - f0) / 0.22)
	for i in n:
		var f := f0 + 0.11 + i * 0.22
		M.dpx(pt, T, Vector3(f, r1 + s * 0.01, z - 0.03 + h * 0.6), LEAF_D if i % 2 == 0 else _leaf(st).lightened(0.2), Vector3(0, s, 0))


## One row of hanging plant panels (white, 5 channels) along f at r. sides: which faces carry plants (-1, 1 or 0 =
## both). st: crop stage 0..1; cut0..cut1: a stretch already harvested (empty channels).
static func _wall(S: Array, T: Dictionary, r: float, f0: float, f1: float, sides: int, st: float, cut0 := 0.0, cut1 := 0.0) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, f0, f1, r - 0.025, r + 0.025, Z0 + 0.3, Z0 + 2.3, L.rp(PANEL_W), Vector3.ZERO, {"edge": false})
	L.bx(pt, T, f0, f1, r - 0.06, r + 0.06, Z0 + 0.2, Z0 + 0.3, L.rp(PALE.darkened(0.2)))           # return gutter
	L.rod(pt, T, Vector3(f0, r, Z0 + 2.38), Vector3(f1, r, Z0 + 2.38), 0.025, L.rp(Color8(60, 70, 80)), 4)  # drip line
	var n := int((f1 - f0) / 0.6)
	for i in n + 1:
		var f := f0 + i * (f1 - f0) / float(n)
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(f, r + s * 0.027, Z0 + 0.32), Vector3(f, r + s * 0.027, Z0 + 2.28), PALE.darkened(0.25), Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		if sides != 0 and int(s) != sides:
			continue
		for k in 5:
			var z := Z0 + 0.6 + k * 0.4
			if cut1 > cut0:
				_strip(pt, T, f0 + 0.05, cut0, r, s, z, st)
				_strip(pt, T, cut1, f1 - 0.05, r, s, z, st)
				for i in int((cut1 - cut0) / 0.22):
					M.dpx(pt, T, Vector3(cut0 + 0.11 + i * 0.22, r + s * 0.03, z), DARK, Vector3(0, s, 0))
			else:
				_strip(pt, T, f0 + 0.05, f1 - 0.05, r, s, z, st)


## Rigid LED arrays hanging between two panel rows at r, every 1.1 m along f0..f1 (lit = on, with a soft glow).
static func _leds(S: Array, T: Dictionary, r: float, f0: float, f1: float, lit: bool) -> void:
	var pt := M.part(S, 1)
	L.rod(pt, T, Vector3(f0, r, Z0 + 2.5), Vector3(f1, r, Z0 + 2.5), 0.03, L.rp(STEEL_D), 4)
	var n := int((f1 - f0) / 1.1)
	for i in n:
		var f := f0 + 0.3 + i * 1.1
		L.bx(pt, T, f, f + 0.5, r - 0.015, r + 0.015, Z0 + 0.35, Z0 + 2.3, L.rp(LED if lit else LED_OFF), Vector3.ZERO, {"edge": false})
		if lit:
			for s: float in [-1.0, 1.0]:
				M.dpoly(pt, T, [Vector3(f - 0.15, r + s * 0.02, Z0 + 0.3), Vector3(f + 0.65, r + s * 0.02, Z0 + 0.3),
					Vector3(f + 0.65, r + s * 0.02, Z0 + 2.35), Vector3(f - 0.15, r + s * 0.02, Z0 + 2.35)], GLOW, Vector3(0, s, 0))


## Steel harvest cart 0.8 x 0.5 m, top 0.75 m, at c, with crates [fill, ...] or a seedling tray (tray >= 0).
static func cart(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float, crates: Array, tray := -1.0) -> void:
	var Tc := M.sub(T, c, yaw)
	for f: float in [-0.36, 0.36]:
		for r: float in [-0.21, 0.21]:
			L.rod(pt, Tc, Vector3(f, r, 0.08), Vector3(f, r, 0.72), 0.02, L.rp(STAIN), 4)
			L.cylr(pt, Tc, f, 0.05, r - 0.02, r + 0.02, 0.05, L.rp(DARK), 6)
	L.bx(pt, Tc, -0.4, 0.4, -0.25, 0.25, 0.18, 0.22, L.rp(STAIN))
	L.bx(pt, Tc, -0.4, 0.4, -0.25, 0.25, 0.68, 0.74, L.rp(STAIN))
	L.rod(pt, Tc, Vector3(-0.4, -0.22, 0.74), Vector3(-0.48, -0.22, 1.0), 0.02, L.rp(STAIN), 4)
	L.rod(pt, Tc, Vector3(-0.4, 0.22, 0.74), Vector3(-0.48, 0.22, 1.0), 0.02, L.rp(STAIN), 4)
	L.rod(pt, Tc, Vector3(-0.48, -0.22, 1.0), Vector3(-0.48, 0.22, 1.0), 0.02, L.rp(STAIN), 4)
	for i in mini(crates.size(), 2):
		crate(pt, Tc, Vector3(0.0, 0.0, 0.74 + i * 0.29), 0.0, float(crates[i]))
	if tray >= 0.0:
		_seed_tray(pt, Tc, -0.35, 0.35, -0.24, 0.24, 0.74, tray)


## Seedling tray (black, plugs in a grid): f0..f1, r0..r1 at height z; st 0 = just sown, 1 = ready to transplant.
static func _seed_tray(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float, st: float) -> void:
	L.bx(pt, T, f0, f1, r0, r1, z, z + 0.06, L.rp(DARK))
	var nf := int((f1 - f0) / 0.1)
	var nr := int((r1 - r0) / 0.1)
	for i in nf:
		for k in nr:
			var p := Vector3(f0 + 0.05 + i * 0.1, r0 + 0.05 + k * 0.1, z + 0.065)
			if st < 0.2:
				M.dpx(pt, T, p, SOIL.lightened(0.2), Vector3(0, 0, 1))
			elif (i + k) % 2 == 0:
				M.dpx(pt, T, p + Vector3(0, 0, 0.03 * st), _leaf(st * 0.4), Vector3(0, 0, 1))
	if st >= 0.2:
		L.bx(pt, T, f0 + 0.03, f1 - 0.03, r0 + 0.03, r1 - 0.03, z + 0.06, z + 0.06 + 0.06 * st, L.rp(_leaf(st * 0.3)), Vector3(0.02, 0.02, 0.02), {"edge": false})


## One converted 40 ft high-cube grow container (12.19 x 2.44 x 2.9 m, on sleepers), local origin at its centre on
## the ground, door end at +f. a: cut (roof and the near (+r) wall left off to show the inside), lit (grow lights
## on), st (crop stage per panel row, 4 values), harv (harvested stretch [f0, f1] on row 2), nurs (seedling stage on
## the bench, -1 = empty troughs), cart (cart contents: {"at": f, "crates": [...], "tray": st}).
static func container(S: Array, T: Dictionary, a := {}) -> void:
	var cut := bool(a.get("cut", false))
	var lit := bool(a.get("lit", true))
	var gr := M.part(S, 0)
	for f: float in [-5.6, -1.9, 1.9, 5.6]:                                                    # concrete sleepers
		L.bx(gr, T, f - 0.25, f + 0.25, -1.35, 1.35, 0.0, Z0, L.rp(CONC))
	var pt := M.part(S, 1)
	var hu: Array = L.rp(A_HULL)
	var hd: Array = L.rp(A_DARK)
	var top := Z0 + CH
	# rear bay (inset end, as the Greenery): the climate unit with its grille, under the roof overhang
	L.bx(pt, T, -HL, -5.35, -HW, HW, Z0, Z0 + 0.15, hd)
	L.bx(pt, T, -6.0, -5.4, -0.95, 0.95, Z0 + 0.15, Z0 + 2.3, L.rp(PALE))
	for i in 9:
		var z := Z0 + 0.35 + i * 0.2
		M.dline(pt, T, Vector3(-6.01, -0.85, z), Vector3(-6.01, 0.85, z), STEEL_D, Vector3(-1, 0, 0))
	M.dpx(pt, T, Vector3(-6.01, 0.0, Z0 + 1.3), DARK, Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		if cut and s > 0.0:
			continue                                                                          # near posts off with the near wall
		L.bx(pt, T, -HL, -HL + 0.16, s * HW - 0.08, s * HW + 0.08, Z0, top, hd)               # rear corner posts
		L.bx(pt, T, HL - 0.16, HL, s * HW - 0.08, s * HW + 0.08, Z0, top, hd)                 # door-end corner posts
	if not cut:
		L.bx(pt, T, -5.35, HL, -HW, HW, Z0, top, hu)
		L.bx(pt, T, -HL, -5.35, -HW, HW, top - 0.18, top, hu)                                  # roof over the bay
		for i in 38:
			var f := -5.2 + i * 0.29
			for s: float in [-1.0, 1.0]:
				M.dline(pt, T, Vector3(f, s * (HW + 0.005), Z0 + 0.12), Vector3(f, s * (HW + 0.005), top - 0.1), Color8(82, 90, 82), Vector3(0, s, 0))
		W._team_side(pt, T, -4.8, 4.8, HW + 0.01, 1.0, top - 0.42, top - 0.22)
		W._team_side(pt, T, -4.8, 4.8, -HW - 0.01, -1.0, top - 0.42, top - 0.22)
		# door end: insulated door, window, lamp, step
		var nf := Vector3(1, 0, 0)
		M.dpoly(pt, T, [Vector3(HL + 0.005, 0.1, Z0 + 0.1), Vector3(HL + 0.005, 0.95, Z0 + 0.1), Vector3(HL + 0.005, 0.95, Z0 + 2.15), Vector3(HL + 0.005, 0.1, Z0 + 2.15)], Color8(150, 156, 150), nf)
		M.dpx(pt, T, Vector3(HL + 0.01, 0.2, Z0 + 1.1), DARK, nf)
		L.glass(pt, T, Vector3(HL + 0.005, -0.95, Z0 + 1.4), Vector3(HL + 0.005, -0.35, Z0 + 1.4), Vector3(HL + 0.005, -0.35, Z0 + 2.0), Vector3(HL + 0.005, -0.95, Z0 + 2.0), nf)
		M.dpx(pt, T, Vector3(HL + 0.01, 0.52, Z0 + 2.4), LAMP, nf)
		M.dpoly(pt, T, [Vector3(HL + 0.005, -0.9, top - 0.45), Vector3(HL + 0.005, 0.9, top - 0.45), Vector3(HL + 0.005, 0.9, top - 0.25), Vector3(HL + 0.005, -0.9, top - 0.25)], TEAMG, nf, true)
		# roof: solar array on a low frame, an air intake hood, a sensor mast
		var rf := M.part(S, 2)
		for f: float in [-4.6, 0.0, 4.4]:
			for s: float in [-1.0, 1.0]:
				L.rod(rf, T, Vector3(f, s * 0.95, top), Vector3(f, s * 0.95, top + 0.18), 0.03, L.rp(STEEL_D), 4)
		L.bx(rf, T, -4.9, 4.7, -1.12, 1.12, top + 0.18, top + 0.24, L.rp(SOLAR), Vector3.ZERO, {"edge": false})
		for i in 9:
			M.dline(rf, T, Vector3(-4.9 + (i + 1) * 0.96, -1.12, top + 0.25), Vector3(-4.9 + (i + 1) * 0.96, 1.12, top + 0.25), Color8(90, 110, 150), Vector3(0, 0, 1))
		M.dline(rf, T, Vector3(-4.9, 0.0, top + 0.25), Vector3(4.7, 0.0, top + 0.25), Color8(90, 110, 150), Vector3(0, 0, 1))
		L.bx(rf, T, 5.0, 5.75, 0.2, 0.95, top, top + 0.4, L.rp(PALE), Vector3(0.0, 0.2, 0.05))
		return
	# cut-away: floor, far (-r) wall, rear bulkhead, door-end wall with the door open, low sills, top rails
	L.bx(pt, T, -5.35, HL, -HW, HW, Z0, Z0 + 0.1, L.rp(Color8(120, 124, 118)))
	L.bx(pt, T, -5.35, HL, -HW, -HW + 0.08, Z0, top, hu)
	for i in 38:
		var f := -5.2 + i * 0.29
		M.dline(pt, T, Vector3(f, -HW + 0.085, Z0 + 0.15), Vector3(f, -HW + 0.085, top - 0.1), Color8(206, 208, 200), Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(-5.3, -HW + 0.09, Z0 + 0.1), Vector3(HL - 0.1, -HW + 0.09, Z0 + 0.1), Vector3(HL - 0.1, -HW + 0.09, top - 0.05),
		Vector3(-5.3, -HW + 0.09, top - 0.05)], Color(0.86, 0.87, 0.84, 0.55), Vector3(0, 1, 0))   # white insulated lining
	L.bx(pt, T, -5.43, -5.35, -HW, HW, Z0, top, hu)
	L.bx(pt, T, HL - 0.08, HL, -HW, 0.05, Z0, Z0 + 0.35, hu)
	L.bx(pt, T, HL - 0.08, HL, 0.95, HW, Z0, Z0 + 0.35, hu)
	L.bx(pt, T, -5.35, HL, HW - 0.08, HW, Z0, Z0 + 0.35, hu)
	L.bx(pt, T, -HL, HL, -HW, -HW + 0.1, top - 0.12, top, hd)
	_inside(S, T, a, lit)


static func _inside(S: Array, T: Dictionary, a: Dictionary, lit: bool) -> void:
	var pt := M.part(S, 1)
	# cultivation tank and the power / control cabinet at the rear bulkhead
	L.bx(pt, T, -5.3, -4.62, -1.12, 0.2, Z0 + 0.1, Z0 + 0.9, L.rp(WHITE))
	M.dpx(pt, T, Vector3(-4.6, -0.5, Z0 + 0.6), Color8(60, 120, 170), Vector3(1, 0, 0))
	L.bx(pt, T, -5.3, -5.0, 0.45, 1.1, Z0 + 0.2, Z0 + 2.1, L.rp(STEEL_D))
	M.dpx(pt, T, Vector3(-4.99, 0.8, Z0 + 1.6), Color8(90, 220, 120), Vector3(1, 0, 0))
	# grow rows: 4 rows of hanging panels on sliding rails, LED arrays between them; the rows are slid together
	# toward the far wall, which opens the walkway on the near side (as the Greenery does)
	var st: Array = a.get("st", [0.9, 0.6, 0.35, 1.0])
	var hv: Array = a.get("harv", [0.0, 0.0])
	_wall(S, T, -1.02, -4.45, 3.15, 1, float(st[0]))
	_wall(S, T, -0.64, -4.45, 3.15, 0, float(st[1]))
	_wall(S, T, -0.26, -4.45, 3.15, 0, float(st[2]))
	_wall(S, T, 0.12, -4.45, 3.15, 0, float(st[3]), float(hv[0]), float(hv[1]))
	for r: float in [-0.83, -0.45, -0.07]:
		_leds(S, T, r, -4.45, 3.15, lit)
	for r: float in [-1.02, -0.64, -0.26, 0.12]:
		L.rod(pt, T, Vector3(-4.5, r, Z0 + 2.45), Vector3(3.2, r, Z0 + 2.45), 0.035, L.rp(STEEL), 4)   # sliding rails
	# seedling bench by the door: stainless table, two ebb-and-flow troughs, LED bar, dosing cabinet, seedling tank
	var bz := Z0 + 0.88
	L.bx(pt, T, 3.45, 5.75, -1.12, -0.45, bz - 0.06, bz, L.rp(STAIN))
	for f: float in [3.5, 5.7]:
		for r: float in [-1.08, -0.5]:
			L.rod(pt, T, Vector3(f, r, Z0 + 0.1), Vector3(f, r, bz - 0.06), 0.025, L.rp(STAIN), 4)
	L.bx(pt, T, 3.5, 5.7, -1.1, -0.47, Z0 + 0.28, Z0 + 0.32, L.rp(STAIN))
	var ns := float(a.get("nurs", 0.5))
	for e: Array in [[3.55, 4.55], [4.65, 5.65]]:
		var f0: float = e[0]
		var f1: float = e[1]
		L.bx(pt, T, f0, f1, -1.08, -0.5, bz, bz + 0.05, L.rp(Color8(150, 156, 156)))
		if ns >= 0.0:
			_seed_tray(pt, T, f0 + 0.05, f1 - 0.05, -1.03, -0.55, bz + 0.05, ns)
	L.bx(pt, T, 3.6, 5.6, -1.0, -0.6, Z0 + 1.62, Z0 + 1.68, L.rp(LED if lit else LED_OFF))
	for f: float in [3.7, 5.5]:
		L.rod(pt, T, Vector3(f, -0.8, Z0 + 1.68), Vector3(f, -0.8, top_of()), 0.015, L.rp(STEEL_D), 3)
	if lit:
		M.dpoly(pt, T, [Vector3(3.55, -1.06, bz + 0.12), Vector3(5.65, -1.06, bz + 0.12), Vector3(5.65, -0.52, bz + 0.12), Vector3(3.55, -0.52, bz + 0.12)], GLOW, Vector3(0, 0, 1))
	L.bx(pt, T, 3.7, 4.6, -1.14, -0.94, Z0 + 1.95, Z0 + 2.6, L.rp(WHITE))
	for i in 4:
		M.dpx(pt, T, Vector3(3.85 + i * 0.2, -0.93, Z0 + 2.2), [Color8(80, 140, 200), Color8(200, 160, 60), Color8(120, 180, 90), Color8(200, 90, 80)][i], Vector3(0, 1, 0))
	L.cylz(pt, T, 5.95, -0.8, Z0 + 0.1, Z0 + 1.2, 0.22, L.rp(WHITE), 10)
	# the cart in the walkway
	if a.has("cart"):
		var cd: Dictionary = a.cart
		cart(pt, T, Vector3(float(cd.get("at", 1.0)), 0.7, Z0 + 0.1), 0.0, cd.get("crates", []), float(cd.get("tray", -1.0)))


static func top_of() -> float:
	return Z0 + CH - 0.12


## 10 ft refrigerated container (2.99 x 2.44 x 2.59 m) as the lab's cold store: centre c, doors at +f, the
## refrigeration unit at -f. open: the doors swung open (a pallet going in).
static func cold_store(S: Array, T: Dictionary, c: Vector3, open := false, yaw := 0.0) -> void:
	var pt := M.part(S, 1)
	var Tc := M.sub(T, c, yaw)
	L.bx(pt, Tc, -1.5, 1.5, -1.22, 1.22, 0.0, 0.15, L.rp(CONC))
	L.bx(pt, Tc, -1.4, 1.5, -1.22, 1.22, 0.15, 2.74, L.rp(WHITE))
	for i in 9:
		var f := -1.25 + i * 0.3
		for s: float in [-1.0, 1.0]:
			M.dline(pt, Tc, Vector3(f, s * 1.225, 0.3), Vector3(f, s * 1.225, 2.6), Color8(170, 172, 166), Vector3(0, s, 0))
	L.bx(pt, Tc, -1.62, -1.4, -1.0, 1.0, 0.3, 2.5, L.rp(STEEL_D))                          # refrigeration unit
	for i in 6:
		M.dline(pt, Tc, Vector3(-1.625, -0.85, 0.5 + i * 0.3), Vector3(-1.625, 0.85, 0.5 + i * 0.3), DARK, Vector3(-1, 0, 0))
	var nf := Vector3(1, 0, 0)
	if open:
		M.dpoly(pt, Tc, [Vector3(1.505, -1.1, 0.25), Vector3(1.505, 1.1, 0.25), Vector3(1.505, 1.1, 2.55), Vector3(1.505, -1.1, 2.55)], Color8(30, 40, 46), nf)
		for s: float in [-1.0, 1.0]:
			M.dpoly(pt, Tc, [Vector3(1.5, s * 1.2, 0.25), Vector3(2.4, s * 1.55, 0.25), Vector3(2.4, s * 1.55, 2.55), Vector3(1.5, s * 1.2, 2.55)], WHITE.darkened(0.1), Vector3(0, s, 0))
			M.dpoly(pt, Tc, [Vector3(1.5, s * 1.2, 0.25), Vector3(2.4, s * 1.55, 0.25), Vector3(2.4, s * 1.55, 2.55), Vector3(1.5, s * 1.2, 2.55)], WHITE.darkened(0.25), Vector3(0, -s, 0))
	else:
		M.dline(pt, Tc, Vector3(1.505, 0.0, 0.25), Vector3(1.505, 0.0, 2.55), Color8(150, 150, 146), nf)
		for s: float in [-1.0, 1.0]:
			M.dline(pt, Tc, Vector3(1.505, s * 0.5, 0.4), Vector3(1.505, s * 0.5, 2.4), STEEL_D, nf)
	M.dpoly(pt, Tc, [Vector3(1.505, -1.1, 2.6), Vector3(1.505, 1.1, 2.6), Vector3(1.505, 1.1, 2.7), Vector3(1.505, -1.1, 2.7)], TEAMG, nf, true)
	M.dpx(pt, Tc, Vector3(1.51, 1.0, 2.2), Color8(80, 190, 230), nf)


## Worker slot k (0..5) of the lab: container k / 2; even = the grower inside, odd = the packer at the door.
## Returns [position, yaw, pose].
static func lab_slot(k: int) -> Array:
	var rc: float = CR[k / 2]
	if k % 2 == 0:
		return [Vector3(CF + 1.75, rc + 0.68, Z0 + 0.1), -PI * 0.5, job_pose("grow", 1)]
	return [Vector3(CF + HL + 0.95, rc + 0.75, 0.1), -PI * 0.5, job_pose("pack", 1)]


## Container Grow Lab (4 x 4 tiles, 16 m). a: cut (roofs and near walls off), crew (0..6 Work Crews; they fill the
## containers in order, the grower first, then the packer; a container with nobody in it stands dark), veh-less.
static func grow_lab(S: Array, T: Dictionary, a := {}) -> void:
	var cut := bool(a.get("cut", false))
	var n := int(a.get("crew", 0))
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.1, L.rp(CONC_D), Vector3.ZERO, {"edge": false})
	for i in 4:
		var q := -7.85 + i * 4.0
		M.dline(gr, T, Vector3(q, -7.85, 0.11), Vector3(q, 7.85, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-7.85, q, 0.11), Vector3(7.85, q, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
	for i in 3:                                                                                # walk lines at the doors
		var rc: float = CR[i]
		M.dline(gr, T, Vector3(5.1, rc - 1.25, 0.12), Vector3(7.7, rc - 1.25, 0.12), HAZ, Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(5.1, rc + 1.25, 0.12), Vector3(7.7, rc + 1.25, 0.12), HAZ, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(7.0, -6.9, 0.12), Vector3(7.0, 6.9, 0.12), HAZ, Vector3(0, 0, 1))    # apron lane edge
	var stages := [[0.9, 0.6, 0.35, 1.0], [0.35, 1.0, 0.75, 0.5], [0.6, 0.85, 1.0, 0.3]]
	var crates := [0, 0, 0]
	for i in 3:
		var rc: float = CR[i]
		var on := n > i * 2
		crates[i] = 0 if not on else (5 if n > i * 2 + 1 else 2)
		var ca := {"cut": cut, "lit": on, "st": stages[i], "nurs": 0.6 if on else -1.0}
		if on and cut:
			ca["cart"] = {"at": 0.85, "crates": [1.0, 0.5]}
			ca["harv"] = [0.6, 1.8]
		container(S, M.sub(T, Vector3(CF, rc, 0.0)), ca)
		var pt := M.part(S, 1)
		L.bx(pt, T, CF + HL, CF + HL + 0.5, rc + 0.05, rc + 0.95, 0.0, Z0 - 0.02, L.rp(STEEL_D))      # step
		pallet(pt, T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, int(crates[i]))
	# services along the +r side: cold store, water tank, battery and control cabinet, light mast, flag
	cold_store(S, T, Vector3(3.2, 5.6, 0.1), false)
	var sv := M.part(S, 1)
	L.cylz(sv, T, -4.9, 5.4, 0.1, 2.3, 1.05, L.rp(TANK), 14)
	L.cylz(sv, T, -4.9, 5.4, 2.3, 2.45, 0.6, L.rp(TANK.darkened(0.2)), 10)
	for i in 3:
		M.dline(sv, T, Vector3(-4.9 + 1.06, 5.4, 0.5 + i * 0.6), Vector3(-4.9 + 0.75, 5.4 + 0.75, 0.5 + i * 0.6), TANK.lightened(0.2), Vector3(1, 0.7, 0))
	L.rod(sv, T, Vector3(-4.9, 4.35, 0.3), Vector3(-4.9, 2.82, 0.3), 0.06, L.rp(Color8(60, 70, 80)), 5)   # feed to the containers
	L.rod(sv, T, Vector3(-4.9, 2.82, 0.3), Vector3(-4.9, -6.62, 0.3), 0.05, L.rp(Color8(60, 70, 80)), 5)
	L.bx(sv, T, -2.2, 0.2, 4.8, 6.4, 0.1, 2.0, L.rp(A_DARK))
	for i in 6:
		M.dline(sv, T, Vector3(-2.0 + i * 0.38, 6.41, 0.4), Vector3(-2.0 + i * 0.38, 6.41, 1.7), DARK, Vector3(0, 1, 0))
	W._team(sv, T, -2.0, 0.0, 5.0, 6.2, 2.01)
	M.dpx(sv, T, Vector3(0.21, 5.6, 1.5), Color8(90, 220, 120), Vector3(1, 0, 0))
	L.rod(sv, T, Vector3(-1.0, 6.4, 0.3), Vector3(-1.0, 2.82, 0.3), 0.06, L.rp(DARK), 4)        # power to the containers
	L.rod(sv, T, Vector3(-6.9, 7.3, 0.1), Vector3(-6.9, 7.3, 6.0), 0.07, L.rp(STEEL_D), 5)        # light and sensor mast
	L.bx(sv, T, -7.05, -6.75, 6.7, 7.9, 6.0, 6.3, L.rp(DARK))
	for i in 3:
		M.dpx(sv, T, Vector3(-6.74, 6.9 + i * 0.4, 6.15), LAMP, Vector3(1, 0, 0))
	L.cylz(sv, T, -6.9, 7.3, 6.3, 6.5, 0.18, L.rp(PALE), 8)
	L.rod(sv, T, Vector3(7.5, 7.4, 0.1), Vector3(7.5, 7.4, 5.2), 0.04, L.rp(STEEL), 3)
	M.dpoly(sv, T, [Vector3(7.5, 7.4, 5.2), Vector3(7.5, 6.1, 5.05), Vector3(7.5, 6.1, 4.35), Vector3(7.5, 7.4, 4.5)], TEAMG, Vector3.ZERO, true)
	for k in mini(n, 6):
		var sl := lab_slot(k)
		if not cut and k % 2 == 0:
			continue                                                                          # the grower is inside, under the roof
		crew(S, T, sl[0], float(sl[1]), sl[2])


## One container with its door apron, for the step-by-step views (always cut away). step 0..5:
## sow, transplant, tend, harvest, crates stack up, pallet out to the cold store.
static func lab_step(S: Array, T: Dictionary, step: int) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.4, 8.4, -6.4 if step == 5 else -1.9, 3.0, 0.0, 0.1, L.rp(CONC_D), Vector3.ZERO, {"edge": false})
	var ca := {"cut": true, "lit": true}
	var g := Vector3(CF, 0.0, 0.0)
	var c0 := 2
	var c1 := 0.0
	match step:
		0:
			ca.merge({"nurs": 0.0, "st": [0.9, 0.6, 0.35, 1.0]})
		1:
			ca.merge({"nurs": 1.0, "st": [0.9, 0.6, 0.35, 0.08], "cart": {"at": 0.85, "tray": 1.0}})
		2:
			ca.merge({"nurs": 0.5, "st": [0.95, 0.45, 1.0, 0.6]})
		3:
			ca.merge({"nurs": 0.5, "st": [0.95, 0.35, 0.6, 1.0], "harv": [0.6, 2.2], "cart": {"at": 0.85, "crates": [1.0, 0.6]}})
			c0 = 2
		4:
			ca.merge({"nurs": 0.5, "st": [0.95, 0.35, 0.6, 0.12]})
			c0 = 7
		5:
			ca.merge({"nurs": 0.5, "st": [0.95, 0.35, 0.6, 0.12]})
	container(S, M.sub(T, g), ca)
	var pt := M.part(S, 1)
	L.bx(pt, T, CF + HL, CF + HL + 0.5, 0.05, 0.95, 0.0, Z0 - 0.02, L.rp(STEEL_D))
	var rc := 0.0
	match step:
		0:
			crew(S, T, Vector3(CF + 4.2, rc - 0.05, Z0 + 0.1), -PI * 0.5, {"bend": 0.25, "hl": Vector3(0.45, -0.12, 0.98), "hr": Vector3(0.45, 0.2, 1.0)})
			pallet(pt, T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, 0)
		1:
			crew(S, T, Vector3(CF + 2.0, rc + 0.68, Z0 + 0.1), -PI * 0.5, {"hl": Vector3(0.36, -0.1, 1.45), "hr": Vector3(0.32, 0.18, 1.3), "hold": "plug"})
			pallet(pt, T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, 0)
		2:
			crew(S, T, Vector3(CF + 2.0, rc + 0.68, Z0 + 0.1), -PI * 0.5, {"hl": Vector3(0.3, -0.15, 1.2), "hr": Vector3(0.38, 0.12, 1.55), "hold": "tablet"})
			pallet(pt, T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, 0)
		3:
			crew(S, T, Vector3(CF + 1.75, rc + 0.68, Z0 + 0.1), -PI * 0.5, job_pose("grow", 1))
			pallet(pt, T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, c0)
		4:
			crew(S, T, Vector3(CF + 1.75, rc + 0.68, Z0 + 0.1), -PI * 0.5, job_pose("grow", 2))
			pallet(pt, T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, c0)
			crew(S, T, Vector3(CF + HL + 0.95, rc + 0.75, 0.1), -PI * 0.5, job_pose("pack", 2))
		5:
			jack(pt, T, Vector3(6.2, -1.9, 0.1), -PI * 0.5)
			pallet(pt, T, Vector3(6.2, -1.9, 0.2), -PI * 0.5, 16)
			crew(S, T, Vector3(6.2, -0.3, 0.1), -PI * 0.5, {"bend": 0.25, "stride": 0.7, "hl": Vector3(0.45, -0.14, 1.0), "hr": Vector3(0.45, 0.14, 1.0)})
			cold_store(S, T, Vector3(6.0, -4.7, 0.0), true, PI * 0.5)


# ================================================================== VERTICAL GROW TOWER
## Crop stage of shelf (tier i, slot k, rack side s): trays at every stage, as in a farm planted every few days.
static func _stage(i: int, k: int, s: int) -> float:
	return fposmod(0.17 + i * 0.29 + k * 0.43 + s * 0.31, 1.0) * 0.9 + 0.1


## Grow tray 1.2 m (f) x 1.8 m (r) on its own: bottom centre c; st = crop stage (-1 = empty).
static func gtray(pt: Dictionary, T: Dictionary, c: Vector3, st: float) -> void:
	L.bx(pt, T, c.x - 0.6, c.x + 0.6, c.y - 0.9, c.y + 0.9, c.z, c.z + 0.07, L.rp(DARK))
	if st >= 0.0:
		var h := 0.04 + 0.26 * st
		L.bx(pt, T, c.x - 0.55, c.x + 0.55, c.y - 0.85, c.y + 0.85, c.z + 0.07, c.z + 0.07 + h, L.rp(SOIL if st < 0.04 else _leaf(st)), Vector3(0.03, 0.03, 0.03), {"edge": false})
		for q in 6:
			M.dpx(pt, T, Vector3(c.x - 0.4 + (q % 3) * 0.4, c.y - 0.45 + (q / 3) * 0.9, c.z + 0.08 + h), LEAF_D, Vector3(0, 0, 1))


## The stacker lift in the centre aisle: floor and ceiling rails, a mast that runs along f (at f = mf) and a carriage
## at height lz carrying a tray (st, -1 = none).
static func lift(S: Array, T: Dictionary, mf: float, lz: float, st: float) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, TF0 + 0.25, TF1 - 0.1, -0.12, 0.12, 0.0, 0.18, L.rp(STEEL_D))
	L.bx(pt, T, TF0 + 0.25, TF1 - 0.1, -0.12, 0.12, TH - 0.5, TH - 0.35, L.rp(STEEL_D))
	L.bx(pt, T, mf - 1.05, mf - 0.7, -0.22, 0.22, 0.18, TH - 0.5, L.rp(HAZ))
	for i in 12:
		var z := 0.6 + i * 1.0
		M.dline(pt, T, Vector3(mf - 0.69, -0.2, z), Vector3(mf - 0.69, 0.2, z + 0.4), HAZ_K, Vector3(1, 0, 0))
	L.bx(pt, T, mf - 1.3, mf - 0.45, -0.4, 0.4, 0.18, 0.75, L.rp(A_DARK))                    # drive
	L.bx(pt, T, mf - 0.7, mf + 0.65, -0.88, 0.88, lz - 0.22, lz, L.rp(HAZ))                  # carriage (yellow)
	L.bx(pt, T, mf - 0.7, mf - 0.55, -0.88, 0.88, lz, lz + 0.45, L.rp(HAZ))
	for q in 5:
		M.dline(pt, T, Vector3(mf + 0.66, -0.8 + q * 0.38, lz - 0.21), Vector3(mf + 0.66, -0.62 + q * 0.38, lz - 0.01), HAZ_K, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(mf + 0.66, s * 0.85, lz + 0.05), AMBER, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(mf - 0.54, s * 0.8, lz + 0.45), AMBER, Vector3(0, 0, 1))
	if st >= 0.0:
		gtray(pt, T, Vector3(mf, 0.0, lz), st)


## The two racks of the tower, NT shelves each, 5 tray places along f, LED bars under every shelf.
static func _racks(S: Array, T: Dictionary, lit: bool, gap := Vector3(-99, 0, 0)) -> void:
	for s: int in [-1, 1]:
		var pt := M.part(S, 1)
		var r0 := 0.95 if s > 0 else -2.85
		var r1 := 2.85 if s > 0 else -0.95
		for k in 6:
			var f := TF0 + 0.3 + k * 1.26
			for r: float in [r0, r1]:
				L.bx(pt, T, f - 0.04, f + 0.04, r - 0.04, r + 0.04, 0.0, TH - 0.4, L.rp(STEEL_D))
		for i in NT:
			var z := TIER0 + i * TIERP
			L.bx(pt, T, TF0 + 0.26, TF1 - 0.16, r0, r1, z - 0.05, z, L.rp(STEEL_D))
			L.bx(pt, T, TF0 + 0.3, TF1 - 0.2, r0 + 0.1, r1 - 0.1, z - 0.1, z - 0.05, L.rp(LED if lit else LED_OFF), Vector3.ZERO, {"edge": false})
			for k in 5:
				var fc := TF0 + 0.3 + (k + 0.5) * 1.26
				if absf(gap.x - fc) < 0.1 and gap.z == float(i) and gap.y == float(s):
					continue
				var st := _stage(i, k, s)
				gtray(pt, T, Vector3(fc, (r0 + r1) * 0.5, z), st)
			if lit and i < NT - 1:
				var zt := z + TIERP - 0.1
				var ro := r1 + 0.02 if s > 0 else r0 - 0.02
				M.dpoly(pt, T, [Vector3(TF0 + 0.3, ro, z + 0.07), Vector3(TF1 - 0.2, ro, z + 0.07), Vector3(TF1 - 0.2, ro, zt),
					Vector3(TF0 + 0.3, ro, zt)], GLOW, Vector3(0, s, 0))
				M.dpoly(pt, T, [Vector3(TF1 - 0.18, r0, z + 0.07), Vector3(TF1 - 0.18, r1, z + 0.07), Vector3(TF1 - 0.18, r1, zt),
					Vector3(TF1 - 0.18, r0, zt)], GLOW, Vector3(1, 0, 0))


## Vertical Grow Tower (4 x 4 tiles, 16 m). a: cut (hall roof and near walls off), crew (0..2: it runs only with
## both), mf / lz / lst (lift position and the tray on it), line (tray stages on the hall line: {"seed": st,
## "cut": st}), pal (crates on the packing pallet), out (crates on the pallet going out, -1 = none), poses
## ({"seed": pose, "harv": pose} for the two workers).
static func grow_tower(S: Array, T: Dictionary, a := {}) -> void:
	var cut := bool(a.get("cut", false))
	var n := int(a.get("crew", 2))
	var run := n >= 2
	var lit := run or bool(a.get("lit", false))
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.1, L.rp(CONC_D), Vector3.ZERO, {"edge": false})
	for i in 4:
		var q := -7.85 + i * 4.0
		M.dline(gr, T, Vector3(q, -7.85, 0.11), Vector3(q, 7.85, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-7.85, q, 0.11), Vector3(7.85, q, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
	for i in 6:
		var r := 0.5 + i * 0.42
		M.dline(gr, T, Vector3(HF1 + 0.2, r, 0.12), Vector3(HF1 + 0.6, r + 0.3, 0.12), HAZ, Vector3(0, 0, 1))
	# --- the tower: corner columns, back and far walls, glazed near side and front, roof slab and roof plant
	var tw := M.part(S, 1)
	var hu: Array = L.rp(A_HULL)
	var hd: Array = L.rp(A_DARK)
	for f: float in [TF0, TF1]:
		for r: float in [-TW, TW]:
			L.bx(tw, T, f - 0.18, f + 0.18, r - 0.18, r + 0.18, 0.0, TH, hd)
	L.bx(tw, T, TF0 - 0.12, TF0 + 0.05, -TW, TW, 0.0, TH, hu)
	L.bx(tw, T, TF0, TF1, -TW - 0.12, -TW + 0.05, 0.0, TH, hu)
	L.bx(tw, T, TF0 - 0.15, TF1 + 0.15, -TW - 0.15, TW + 0.15, TH - 0.4, TH, hu)
	L.bx(tw, T, TF0, TF1, TW - 0.05, TW + 0.1, 0.0, 0.5, hu)
	L.bx(tw, T, TF1 - 0.05, TF1 + 0.1, -TW, TW, 0.0, HH + 0.3, hu)
	W._team_side(tw, T, TF0 + 0.4, TF1 - 0.4, TW + 0.16, 1.0, TH - 0.35, TH - 0.08)
	for i in 12:                                                                               # cladding seams on the solid walls
		var z := 1.0 + i * 1.0
		M.dline(tw, T, Vector3(TF0 - 0.13, -TW + 0.2, z), Vector3(TF0 - 0.13, TW - 0.2, z), Color8(84, 92, 86), Vector3(-1, 0, 0))
		M.dline(tw, T, Vector3(TF0 + 0.2, -TW - 0.13, z), Vector3(TF1 - 0.2, -TW - 0.13, z), Color8(84, 92, 86), Vector3(0, -1, 0))
	for i in 4:
		var f := TF0 + 1.2 + i * 1.4
		M.dpoly(tw, T, [Vector3(f, -TW - 0.13, TH - 2.2), Vector3(f + 0.8, -TW - 0.13, TH - 2.2), Vector3(f + 0.8, -TW - 0.13, TH - 1.2),
			Vector3(f, -TW - 0.13, TH - 1.2)], Color8(58, 62, 62), Vector3(0, -1, 0))                  # exhaust louvres
	M.dpoly(tw, T, [Vector3(TF0 - 0.13, -1.0, 0.1), Vector3(TF0 - 0.13, 0.0, 0.1), Vector3(TF0 - 0.13, 0.0, 2.2), Vector3(TF0 - 0.13, -1.0, 2.2)],
		Color8(150, 156, 150), Vector3(-1, 0, 0))                                                     # back service door
	M.dpoly(tw, T, [Vector3(TF1 + 0.16, -TW + 0.3, TH - 0.35), Vector3(TF1 + 0.16, TW - 0.3, TH - 0.35), Vector3(TF1 + 0.16, TW - 0.3, TH - 0.08),
		Vector3(TF1 + 0.16, -TW + 0.3, TH - 0.08)], TEAMG, Vector3(1, 0, 0), true)
	_racks(S, T, lit, a.get("gap", Vector3(-99, 0, 0)))
	lift(S, T, float(a.get("mf", TF1 - 0.95)), float(a.get("lz", 0.95)), float(a.get("lst", -1.0)))
	# glazing: mullions every 1.36 m and a transom every 3 shelves, the glass over them (translucent)
	var gl := M.part(S, 2)
	for i in 6:
		var f := TF0 + i * (TF1 - TF0) / 5.0
		L.bx(gl, T, f - 0.05, f + 0.05, TW - 0.02, TW + 0.1, 0.5, TH - 0.4, hd)
	for i in 5:
		var r := -TW + i * TW * 0.5
		L.bx(gl, T, TF1 - 0.02, TF1 + 0.1, r - 0.05, r + 0.05, HH + 0.3, TH - 0.4, hd)
	for z: float in [3.3, 6.06, 8.82, 11.58]:
		L.bx(gl, T, TF0, TF1, TW - 0.02, TW + 0.1, z - 0.04, z + 0.04, hd)
		if z > HH + 0.3:
			L.bx(gl, T, TF1 - 0.02, TF1 + 0.1, -TW, TW, z - 0.04, z + 0.04, hd)
	M.dpoly(gl, T, [Vector3(TF0, TW + 0.11, 0.5), Vector3(TF1, TW + 0.11, 0.5), Vector3(TF1, TW + 0.11, TH - 0.4), Vector3(TF0, TW + 0.11, TH - 0.4)], GLASS_T, Vector3(0, 1, 0))
	M.dpoly(gl, T, [Vector3(TF1 + 0.11, -TW, HH + 0.3), Vector3(TF1 + 0.11, TW, HH + 0.3), Vector3(TF1 + 0.11, TW, TH - 0.4), Vector3(TF1 + 0.11, -TW, TH - 0.4)], GLASS_T, Vector3(1, 0, 0))
	M.dline(gl, T, Vector3(TF0 + 0.2, TW + 0.12, TH - 0.6), Vector3(TF1 - 0.4, TW + 0.12, 1.0), Color(0.8, 0.9, 0.95, 0.5), Vector3(0, 1, 0))
	# roof plant: two air-handling units with fans, a rail, the sensor mast
	var rp := M.part(S, 2)
	for e: Array in [[-7.0, -4.6], [-3.9, -1.5]]:
		var f0: float = e[0]
		var f1: float = e[1]
		L.bx(rp, T, f0, f1, -2.4, 1.6, TH, TH + 1.25, L.rp(PALE))
		for q in 2:
			var fc := f0 + (f1 - f0) * (0.28 + q * 0.44)
			L.cylz(rp, T, fc, -0.4, TH + 1.25, TH + 1.32, 0.48, L.rp(STEEL_D), 12)
			M.dpx(rp, T, Vector3(fc, -0.4, TH + 1.33), DARK, Vector3(0, 0, 1))
		for i in 6:
			M.dline(rp, T, Vector3(f0 + 0.15, 1.61, TH + 0.2 + i * 0.17), Vector3(f1 - 0.15, 1.61, TH + 0.2 + i * 0.17), STEEL_D, Vector3(0, 1, 0))
	for e: Array in [[Vector3(TF0, TW, TH), Vector3(TF1, TW, TH)], [Vector3(TF1, -TW, TH), Vector3(TF1, TW, TH)]]:
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		L.rod(rp, T, p0 + Vector3(0, 0, 1.0), p1 + Vector3(0, 0, 1.0), 0.03, L.rp(HAZ), 4)
		for q in 5:
			var pp := p0.lerp(p1, q / 4.0)
			L.rod(rp, T, pp, pp + Vector3(0, 0, 1.0), 0.025, L.rp(HAZ), 3)
	L.rod(rp, T, Vector3(-1.1, 2.5, TH), Vector3(-1.1, 2.5, TH + 3.2), 0.05, L.rp(STEEL_D), 4)
	L.cylz(rp, T, -1.1, 2.5, TH + 3.2, TH + 3.4, 0.2, L.rp(PALE), 8)
	M.dpx(rp, T, Vector3(-1.1, 2.5, TH + 3.5), RED)
	# --- services behind the far side: water tanks, CO2 tank, dry coolers
	var sv := M.part(S, 1)
	for e: Array in [[-6.4, -5.2], [-3.9, -5.2]]:
		L.cylz(sv, T, float(e[0]), float(e[1]), 0.1, 3.0, 1.05, L.rp(TANK), 14)
		L.cylz(sv, T, float(e[0]), float(e[1]), 3.0, 3.15, 0.6, L.rp(TANK.darkened(0.2)), 10)
	L.cylz(sv, T, -1.9, -4.4, 0.1, 3.2, 0.42, L.rp(WHITE), 10, {}, 0.3)
	M.dpoly(sv, T, [Vector3(-1.47, -4.4, 1.8), Vector3(-1.47, -4.0, 1.8), Vector3(-1.47, -4.0, 2.1), Vector3(-1.47, -4.4, 2.1)], Color8(60, 110, 170), Vector3(1, 0, 0))
	for f: float in [-6.6, -4.6, -2.6]:
		L.bx(sv, T, f, f + 1.7, 4.3, 5.5, 0.1, 1.4, L.rp(STEEL))
		L.cylz(sv, T, f + 0.85, 4.9, 1.4, 1.46, 0.45, L.rp(DARK), 10)
	L.rod(sv, T, Vector3(-1.5, 4.3, 0.9), Vector3(-1.5, TW + 0.1, 0.9), 0.08, L.rp(STEEL_D), 5)
	# --- the processing hall
	var hl := M.part(S, 1)
	var hz := HH
	if not cut:
		L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR1, 0.0, hz, hu)
		L.bx(hl, T, TF1 + 0.1, HF1 + 0.1, HR0 - 0.1, HR1 + 0.1, hz, hz + 0.25, hd)
		for i in 3:
			L.bx(hl, T, TF1 + 0.8 + i * 1.2, TF1 + 1.3 + i * 1.2, HR0 + 0.6, -1.2, hz + 0.25, hz + 0.32, L.rp(Color8(150, 186, 204)))   # roof lights
		var nf := Vector3(1, 0, 0)
		M.dpoly(hl, T, [Vector3(HF1 + 0.005, 0.4, 0.1), Vector3(HF1 + 0.005, 2.7, 0.1), Vector3(HF1 + 0.005, 2.7, 3.3), Vector3(HF1 + 0.005, 0.4, 3.3)], Color8(122, 128, 122), nf)
		for i in 12:
			M.dline(hl, T, Vector3(HF1 + 0.01, 0.4, 0.3 + i * 0.25), Vector3(HF1 + 0.01, 2.7, 0.3 + i * 0.25), Color8(96, 102, 98), nf)
		M.dpoly(hl, T, [Vector3(HF1 + 0.005, -2.2, 0.1), Vector3(HF1 + 0.005, -1.3, 0.1), Vector3(HF1 + 0.005, -1.3, 2.2), Vector3(HF1 + 0.005, -2.2, 2.2)], Color8(150, 156, 150), nf)
		L.glass(hl, T, Vector3(HF1 + 0.005, -5.8, 1.6), Vector3(HF1 + 0.005, -3.0, 1.6), Vector3(HF1 + 0.005, -3.0, 2.6), Vector3(HF1 + 0.005, -5.8, 2.6), nf)
		M.dpoly(hl, T, [Vector3(HF1 + 0.005, HR0 + 0.3, 3.6), Vector3(HF1 + 0.005, HR1 - 0.3, 3.6), Vector3(HF1 + 0.005, HR1 - 0.3, 4.0), Vector3(HF1 + 0.005, HR0 + 0.3, 4.0)], TEAMG, nf, true)
		for i in 4:
			M.dpx(hl, T, Vector3(HF1 + 0.01, 0.6 + i * 0.6, 3.45), LAMP, nf)
		L.glass(hl, T, Vector3(0.6, HR1 + 0.005, 1.6), Vector3(3.6, HR1 + 0.005, 1.6), Vector3(3.6, HR1 + 0.005, 2.6), Vector3(0.6, HR1 + 0.005, 2.6), Vector3(0, 1, 0))
	else:
		L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR1, 0.0, 0.14, L.rp(Color8(176, 178, 170)))
		L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR0 + 0.15, 0.0, hz, hu)
		L.bx(hl, T, TF1 + 0.1, TF1 + 0.25, HR0, -TW, 0.0, hz, hu)
		L.bx(hl, T, TF1 + 0.1, HF1, HR1 - 0.15, HR1, 0.0, 0.5, hu)
		L.bx(hl, T, HF1 - 0.15, HF1, HR0, 0.4, 0.0, 0.5, hu)
		L.bx(hl, T, HF1 - 0.15, HF1, HR0, HR0 + 0.2, 0.0, hz, hd)
		L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR0 + 0.15, hz - 0.2, hz, hd)
		for e: Array in [[HF1 - 0.15, HR1 - 0.15]]:
			L.bx(hl, T, float(e[0]), float(e[0]) + 0.15, float(e[1]), float(e[1]) + 0.15, 0.0, hz, hd)
	_hall(S, T, a, cut, run)
	# --- the apron: the pallet going out
	var ap := M.part(S, 1)
	var outn := int(a.get("out", -1))
	if outn >= 0:
		jack(ap, T, Vector3(5.6, 1.7, 0.1), PI * 0.5)
		pallet(ap, T, Vector3(5.6, 1.7, 0.2), PI * 0.5, outn)
	L.rod(ap, T, Vector3(7.5, -7.4, 0.1), Vector3(7.5, -7.4, 5.2), 0.04, L.rp(STEEL), 3)
	M.dpoly(ap, T, [Vector3(7.5, -7.4, 5.2), Vector3(7.5, -6.1, 5.05), Vector3(7.5, -6.1, 4.35), Vector3(7.5, -7.4, 4.5)], TEAMG, Vector3.ZERO, true)
	# --- the two Work Crews
	var po: Dictionary = a.get("poses", {})
	if n >= 1:
		var p1: Dictionary = po.get("seed", job_pose("seed", 1) if run else {})
		crew(S, T, tower_slot(0), PI, p1)
	if n >= 2 and not bool(a.get("harv_away", false)):
		crew(S, T, tower_slot(1), PI, po.get("harv", job_pose("harv", 1)))
	if bool(a.get("walker", false)):
		crew(S, T, Vector3(5.6, 0.0, 0.1), PI * 0.5, {"bend": 0.25, "stride": 0.7, "hl": Vector3(0.45, -0.14, 1.0), "hr": Vector3(0.45, 0.14, 1.0)})


static func tower_slot(k: int) -> Vector3:
	return Vector3(1.3, -3.4, 0.14) if k == 0 else Vector3(1.3, 1.9, 0.14)


## The hall line: transfer table under the lift hatch, seeding line to -r (tray magazine, seeder, conveyor), harvest
## line to +r (conveyor, cutter), packing pallet by the roller door. Drawn only when cut away.
static func _hall(S: Array, T: Dictionary, a: Dictionary, cut: bool, run: bool) -> void:
	if not cut:
		return
	var pt := M.part(S, 1)
	var line: Dictionary = a.get("line", {})
	var cz := 0.9
	# hatch in the tower wall and the transfer table
	M.dpoly(pt, T, [Vector3(TF1 + 0.11, -0.95, 0.3), Vector3(TF1 + 0.11, 0.95, 0.3), Vector3(TF1 + 0.11, 0.95, 1.4), Vector3(TF1 + 0.11, -0.95, 1.4)], Color8(30, 34, 36), Vector3(1, 0, 0))
	L.bx(pt, T, TF1 + 0.12, 0.75, -0.95, 0.95, cz - 0.15, cz, L.rp(STEEL))
	for i in 6:
		M.dline(pt, T, Vector3(TF1 + 0.2 + i * 0.2, -0.9, cz + 0.01), Vector3(TF1 + 0.2 + i * 0.2, 0.9, cz + 0.01), STEEL_D, Vector3(0, 0, 1))
	for e: Array in [[-6.3, -0.95], [0.95, 2.75]]:
		var r0: float = e[0]
		var r1: float = e[1]
		L.bx(pt, T, -0.45, 0.65, r0, r1, cz - 0.12, cz, L.rp(STEEL))
		for q in int((r1 - r0) / 0.25):
			M.dline(pt, T, Vector3(-0.42, r0 + 0.12 + q * 0.25, cz + 0.01), Vector3(0.62, r0 + 0.12 + q * 0.25, cz + 0.01), STEEL_D, Vector3(0, 0, 1))
		for r: float in [r0 + 0.2, (r0 + r1) * 0.5, r1 - 0.2]:
			for f: float in [-0.4, 0.6]:
				L.rod(pt, T, Vector3(f, r, 0.14), Vector3(f, r, cz - 0.12), 0.03, L.rp(STEEL_D), 4)
	L.bx(pt, T, -0.45, 0.65, -6.4, -6.3, 0.14, cz, L.rp(STEEL_D))
	# tray magazine (empty trays) at the start of the seeding line
	for i in 5:
		L.bx(pt, T, -0.4, 0.6, -6.25, -4.6, cz + i * 0.08, cz + i * 0.08 + 0.06, L.rp(DARK))
	for f: float in [-0.5, 0.7]:
		for r: float in [-6.3, -4.55]:
			L.rod(pt, T, Vector3(f, r, cz), Vector3(f, r, cz + 0.6), 0.025, L.rp(STEEL_D), 3)
	# the seeder: legs, hopper, drop tubes, the tray under it
	for f: float in [-0.55, 0.75]:
		for r: float in [-4.25, -3.05]:
			L.rod(pt, T, Vector3(f, r, 0.14), Vector3(f, r, 2.0), 0.04, L.rp(A_DARK), 4)
	L.bx(pt, T, -0.6, 0.8, -4.3, -3.0, 1.95, 2.05, L.rp(A_DARK))
	L.bx(pt, T, -0.35, 0.55, -4.1, -3.2, 1.45, 2.5, L.rp(PALE), Vector3(0.0, 0.0, -0.12))
	for q in 4:
		L.rod(pt, T, Vector3(0.1, -3.95 + q * 0.2, 1.45), Vector3(0.1, -3.95 + q * 0.2, 1.08), 0.015, L.rp(STEEL), 3)
	var ss := float(line.get("seed", 0.0 if run else -2.0))
	if ss > -2.0:
		gtray(pt, T, Vector3(0.1, -3.65, cz), maxf(ss, -1.0))
	# harvest line: cutter hood with its knife slot, then the tray past it
	L.bx(pt, T, -0.66, 0.86, 1.25, 2.05, cz + 0.42, cz + 0.95, L.rp(STAIN))
	for f: float in [-0.62, 0.82]:
		L.bx(pt, T, f - 0.04, f + 0.04, 1.3, 2.0, 0.14, cz + 0.42, L.rp(STAIN))
	M.dpoly(pt, T, [Vector3(0.87, 1.3, cz + 0.42), Vector3(0.87, 2.0, cz + 0.42), Vector3(0.87, 2.0, cz + 0.5), Vector3(0.87, 1.3, cz + 0.5)], HAZ, Vector3(1, 0, 0))
	var cs := float(line.get("cut", -2.0))
	if cs > -2.0:
		gtray(pt, T, Vector3(0.1, 2.0, cz), cs)
	# packing: crates on the pallet by the roller door, an empty crate stack
	pallet(pt, T, Vector3(2.9, 2.0, 0.14), 0.5 * PI, int(a.get("pal", 3 if run else 0)))
	for i in 4:
		crate(pt, T, Vector3(2.6, -0.6, 0.14 + i * 0.29), 0.0, 0.0)
	# control panel and a sack of seed for the seeder
	L.bx(pt, T, 1.6, 2.2, HR0 + 0.16, HR0 + 0.5, 0.14, 1.9, L.rp(STEEL_D))
	M.dpx(pt, T, Vector3(1.9, HR0 + 0.51, 1.5), Color8(90, 220, 120) if run else RED, Vector3(0, 1, 0))
	for i in 3:
		L.bx(pt, M.sub(T, Vector3(2.9, -5.6, 0.14 + i * 0.25)), -0.4, 0.4, -0.28, 0.28, 0.0, 0.24, L.rp(SACK))


# ================================================================== worker jobs
## Pose of each worker job, 3 frames (one working loop): grow (lab, inside), pack (lab, at the door), seed (tower,
## seeding line), harv (tower, harvest line). Hands are in the worker's frame (forward, left-right, up).
static func job_pose(job: String, fr: int) -> Dictionary:
	match job:
		"grow":
			return [{"hl": Vector3(0.36, -0.12, 1.45), "hr": Vector3(0.32, 0.16, 1.32), "hold": "plug"},
				{"bend": 0.22, "hl": Vector3(0.33, -0.12, 1.05), "hr": Vector3(0.35, 0.12, 1.0), "hold": "knife"},
				{"turn": -PI * 0.5, "bend": 0.5, "hl": Vector3(0.42, -0.14, 0.95), "hr": Vector3(0.42, 0.14, 0.95)}][fr]
		"pack":
			return [{"crouch": 0.8, "bend": 0.7, "hl": Vector3(0.45, -0.24, 0.32), "hr": Vector3(0.45, 0.24, 0.32), "hold": "crate", "hold_fill": 1.0},
				{"stride": 0.6, "hl": Vector3(0.28, -0.24, 1.02), "hr": Vector3(0.28, 0.24, 1.02), "hold": "crate", "hold_fill": 1.0},
				{"bend": 0.15, "hl": Vector3(0.48, -0.24, 1.15), "hr": Vector3(0.48, 0.24, 1.15), "hold": "crate", "hold_fill": 1.0}][fr]
		"seed":
			return [{"turn": PI * 0.5, "crouch": 0.3, "bend": 0.35, "hl": Vector3(0.42, -0.22, 0.75), "hr": Vector3(0.42, 0.22, 0.75), "hold": "sack"},
				{"bend": 0.2, "hl": Vector3(0.5, -0.25, 1.05), "hr": Vector3(0.5, 0.2, 1.0)},
				{"bend": 0.35, "stride": 0.5, "hl": Vector3(0.62, -0.3, 0.98), "hr": Vector3(0.62, 0.25, 0.98)}][fr]
		"harv":
			return [{"bend": 0.3, "hl": Vector3(0.55, -0.35, 0.98), "hr": Vector3(0.55, 0.3, 0.98)},
				{"bend": 0.25, "hl": Vector3(0.5, -0.15, 1.05), "hr": Vector3(0.48, 0.18, 1.02), "hold": "knife"},
				{"turn": -PI * 0.5, "bend": 0.5, "hl": Vector3(0.45, -0.15, 0.62), "hr": Vector3(0.45, 0.15, 0.62)}][fr]
	return {}


## One frame of a worker job with the things it works on, for the close-up strip (worker feet at the origin,
## facing +f). fr 0..2.
static func job(S: Array, T: Dictionary, jb: String, fr: int) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -1.2, 1.4, -1.4, 1.2, 0.0, 0.04, L.rp(Color8(150, 152, 146)), Vector3.ZERO, {"edge": false})
	var pt := M.part(S, 1)
	match jb:
		"grow":
			var Tw := M.sub(T, Vector3(0.0, 0.0, -Z0 + 0.04))
			_wall(S, M.sub(Tw, Vector3(0, 0, 0), PI * 0.5), -0.58, -1.0, 1.0, 1, 1.0 if fr > 0 else 0.1, -0.15 if fr > 0 else 0.0, 0.35 if fr > 0 else 0.0)
			_leds(S, M.sub(Tw, Vector3(0, 0, 0), PI * 0.5), -0.8, -1.0, 1.0, true)
			var c: float = [0.2, 0.5, 0.8][fr]
			cart(pt, T, Vector3(0.0, -0.95, 0.04), PI * 0.5, [c])
		"pack":
			pallet(pt, T, Vector3(1.05, 0.0, 0.04), 0.5 * PI, [3, 3, 4][fr])
			crew(S, T, Vector3.ZERO, 0.0, job_pose(jb, fr))
			return
		"seed":
			var Tl := M.sub(T, Vector3(0.0, 0.0, 0.04))
			L.bx(pt, Tl, 0.42, 1.2, -1.2, 1.2, 0.78, 0.9, L.rp(STEEL))
			for r: float in [-1.1, 0.0, 1.1]:
				L.rod(pt, Tl, Vector3(0.5, r, 0.0), Vector3(0.5, r, 0.78), 0.03, L.rp(STEEL_D), 4)
			if fr == 0:
				for i in 3:
					L.bx(pt, M.sub(Tl, Vector3(0.1, 0.95, i * 0.25)), -0.4, 0.4, -0.28, 0.28, 0.0, 0.24, L.rp(SACK))
				gtray(pt, Tl, Vector3(0.82, -0.3, 0.9), 0.0)
			elif fr == 1:
				gtray(pt, Tl, Vector3(0.82, 0.0, 0.9), 0.0)
				L.bx(pt, Tl, 0.5, 1.15, -0.4, 0.4, 1.45, 2.1, L.rp(PALE), Vector3(0.0, 0.0, -0.1))
			else:
				gtray(pt, Tl, Vector3(0.82, -0.6, 0.9), 0.0)
		"harv":
			var Tl := M.sub(T, Vector3(0.0, 0.0, 0.04))
			L.bx(pt, Tl, 0.42, 1.2, -1.2, 1.2, 0.78, 0.9, L.rp(STEEL))
			for r: float in [-1.1, 0.0, 1.1]:
				L.rod(pt, Tl, Vector3(0.5, r, 0.0), Vector3(0.5, r, 0.78), 0.03, L.rp(STEEL_D), 4)
			gtray(pt, Tl, Vector3(0.82, [-0.4, 0.1, 0.1][fr], 0.9), [1.0, 0.5, 0.0][fr])
			pallet(pt, T, Vector3(0.0, -1.15, 0.04), 0.0, [2, 2, 3][fr], 1.0)
			if fr == 2:
				crate(pt, T, Vector3(0.0, -0.55, 0.04), 0.0, 0.7)
	crew(S, T, Vector3.ZERO, 0.0, job_pose(jb, fr))
