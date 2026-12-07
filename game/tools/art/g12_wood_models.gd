extends RefCounted
## G12 timber: design models for the owner's review (docs/g12/WOOD_DESIGNS.md). One wood building and one timber
## gatherer vehicle each for Human A, Human B and the Shadow Coalition. Machine has no wood. Metre-scale models on the
## project kit (tools/art/g12_lib.gd: 4 m per 64x32 tile, 9.8 px per metre of height); f = forward, r = right, z = up.
## Buildings are centred on their footprint (+f = lower right of the screen, +r = lower left).
## Design proposals only: nothing here is wired into the game, nothing is written under assets/.
##
## Real bases (sources in docs/g12/WOOD_DESIGNS.md):
##   Human A Timber Harwarder: Ponsse Buffalo Dual (forwarder that also cuts: 8 wheels, 11.25 x 2.97 m, crane 9-10 m).
##   Human A Timber Yard: military engineer timber yard, Wood-Mizer LT40-type band sawmill (8 m bed) under a shelter.
##   Human B Feller-Skidder: Tigercat 822E tracked feller buncher (4.93 x 3.39 x 3.33 m carrier) with a Tigercat 5702-26
##     disc-saw felling head (1.84 x 2.91 m, 1.625 m disc), plus the rear grapple arch of a Cat 517 track skidder.
##   Human B Sawmill: WWI 20th Engineers style open sawmill shed, stationary knuckle-boom log loader on a pedestal.
##   Shadow Log Truck: Ural-4320 6x6 timber truck with a knuckle-boom loader behind the cab and a tree-care grapple saw.
##   Shadow Cutters Camp: bush chainsaw mill under a tarp, A-frame chain-hoist gantry, scrap shed.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

# Human A: grey-green military, as tools/art/g12_roster_models_veh.gd
const A_HULL := Color8(100, 108, 98)
const A_DARK := Color8(72, 78, 76)
# Human B: khaki-brown and rust industrial, as tools/art/g12_cnb_models.gd
const B_HULL := Color8(122, 108, 72)
const B_DARK := Color8(84, 76, 54)
const B_RUST := Color8(150, 84, 44)
# Shadow Coalition: worn civilian truck paint, as tools/art/g12_rb_xwheel_models.gd
const X_TAN := Color8(129, 121, 97)
const X_TAN_D := Color8(80, 77, 54)
const X_PRIMER := Color8(124, 120, 112)
const X_RUST := Color8(122, 76, 48)
const X_BLK := Color8(30, 32, 34)

const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(44, 46, 48)
const RUBBER := Color8(30, 30, 28)
const GLASS := Color8(70, 120, 140)
const OCHRE := Color8(168, 138, 70)
const HAZ := Color8(214, 168, 58)
const HAZ_K := Color8(36, 36, 34)
const AMBER := Color8(246, 178, 60)
const LAMP := Color8(234, 222, 160)
const LENS := Color8(120, 214, 176)
const RED := Color8(196, 52, 48)
const HIVIS := Color8(214, 208, 60)
const ORANGE := Color8(226, 120, 40)
const SKIN := Color8(146, 108, 80)
const TEAMG := Color8(152, 152, 152)
# wood
const BARK := Color8(98, 74, 52)
const BARK_D := Color8(76, 60, 44)
const SAP := Color8(214, 184, 130)
const RING := Color8(158, 120, 76)
const SAWN := Color8(196, 164, 112)
const DUST := Color8(208, 182, 130)
const NEEDLE := Color8(54, 86, 54)
const NEEDLE_D := Color8(40, 66, 46)
# ground
const CONC := Color8(150, 146, 136)
const CONC_D := Color8(118, 116, 108)
const GRAVEL := Color8(124, 120, 106)
const DIRT := Color8(116, 100, 74)
const DIRT_D := Color8(94, 82, 62)
const TARP := Color8(72, 98, 70)
const TARP_B := Color8(64, 90, 128)
const CORR := Color8(132, 98, 70)
const PALE := Color8(176, 176, 160)

## [key, label, footprint size in tiles or 0 for a vehicle, what it is]
const LIST := [
	["a_harwarder", "TIMBER HARWARDER", 0, "HUMAN A GATHERER"], ["a_yard", "TIMBER YARD", 4, "HUMAN A WOOD BUILDING"],
	["b_feller", "FELLER-SKIDDER", 0, "HUMAN B GATHERER"], ["b_mill", "SAWMILL", 4, "HUMAN B WOOD BUILDING"],
	["x_truck", "LOG TRUCK", 0, "SHADOW GATHERER"], ["x_camp", "CUTTERS CAMP", 3, "SHADOW WOOD BUILDING"]]


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	match id:
		"a_harwarder": harwarder(S, T, a)
		"a_yard": yard_a(S, T, a)
		"b_feller": feller_skidder(S, T, a)
		"b_mill": sawmill_b(S, T, a)
		"x_truck": log_truck(S, T, a)
		"x_camp": camp_x(S, T, a)


# ------------------------------------------------------------------ shared parts
## Scales built parts k times about the world point o (metres), as the game draws a unit at its UNITS "scale"
## (tools/art/g12_rb.gd _scale does the same about the unit's origin). Used for the Shadow log truck parked in its
## camp: Shadow trucks are drawn at 0.82 (owner, 2026-12-06: the log truck matches them).
static func scale_about(S: Array, o: Vector3, k: float) -> void:
	if k == 1.0:
		return
	for p in S:
		p.sum = p.sum * k + o * float(p.n) * (1.0 - k)
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = o + (w[i] - o) * k
			fc.w = w
			fc.c = o + (fc.c - o) * k
		for d in p.dec:
			if d.has("a"):
				d.a = o + (d.a - o) * k
			if d.has("b"):
				d.b = o + (d.b - o) * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = o + (dw[i] - o) * k
				d.w = dw


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


## Deterministic 0..1 noise.
static func _h(i: int) -> float:
	var x := sin(float(i) * 12.9898 + 4.1) * 43758.5453
	return x - floor(x)


static func _team(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, r0, z), Vector3(f1, r0, z), Vector3(f1, r1, z), Vector3(f0, r1, z)], TEAMG, Vector3(0, 0, 1), true)


## Team patch on a side wall facing +r or -r (s), f0..f1, z0..z1.
static func _team_side(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, s: float, z0: float, z1: float) -> void:
	M.dpoly(pt, T, [Vector3(f0, r, z0), Vector3(f1, r, z0), Vector3(f1, r, z1), Vector3(f0, r, z1)], TEAMG, Vector3(0, s, 0), true)


## A log from a (butt, radius r) to b (top, radius rt): bark round it, pale cut ends with a darker heart.
static func wood_log(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, rt := -1.0, n := 8) -> void:
	var ax := b - a
	if ax.length() < 0.05:
		return
	var d := ax.normalized()
	var top := r if rt < 0.0 else rt
	M.cyl(pt, T, (a + b) * 0.5, d, r, ax.length() * 0.5, n, L.rp(BARK), {"caps": false, "edge": false}, 0.4, top)
	M.cyl(pt, T, a - d * 0.006, d, r * 0.97, 0.006, n, L.rp(SAP), {"edge": false, "cap_t": 3}, 0.4)
	M.cyl(pt, T, b + d * 0.006, d, top * 0.97, 0.006, n, L.rp(SAP), {"edge": false, "cap_t": 3}, 0.4)
	M.dpx(pt, T, a - d * 0.02, RING, -d)
	M.dpx(pt, T, b + d * 0.02, RING, d)


## A pile of logs lying along `along` (horizontal unit vector), bottom centre c, rows of n0, n0 - 1, ... logs across
## width w; `count` logs in all (a part-filled top row when count is not a full triangle). Ends staggered a little.
static func log_pile(pt: Dictionary, T: Dictionary, c: Vector3, along: Vector3, length: float, w: float, n0: int,
		count: int, r := 0.2, seed := 1) -> void:
	var across := Vector3(-along.y, along.x, 0.0)
	var sp := w / float(n0)
	var k := 0
	var row := 0
	while k < count and row < n0:
		var nk := n0 - row
		for i in nk:
			if k >= count:
				break
			var x := (-(nk - 1) * 0.5 + i) * sp
			var rr := r * (0.86 + 0.26 * _h(seed * 31 + k))
			var st := (_h(seed * 17 + k) - 0.5) * 0.4
			var z := c.z + r + row * r * 1.72
			var m := c + across * x + Vector3(0, 0, z - c.z)
			wood_log(pt, T, m - along * (length * 0.5 + st), m + along * (length * 0.5 - st), rr, rr * 0.88)
			k += 1
		row += 1


## A standing conifer: tapering trunk from `base` to height h, crown of stacked cones from 30 % of h.
static func tree(S: Array, T: Dictionary, base: Vector3, h: float, r := 0.2) -> void:
	var pt := M.part(S, 1)
	L.cylz(pt, T, base.x, base.y, base.z, base.z + h * 0.9, r, L.rp(BARK), 7, {"edge": false}, r * 0.3)
	for i in 4:
		var z0 := base.z + h * (0.3 + 0.165 * i)
		var rr := h * (0.19 - 0.036 * i)
		L.cylz(pt, T, base.x, base.y, z0, z0 + h * 0.3, rr, L.rp(NEEDLE if i % 2 == 0 else NEEDLE_D), 9, {"edge": false}, 0.03)


## A stump with its pale cut top.
static func stump(pt: Dictionary, T: Dictionary, f: float, r: float, rad := 0.22) -> void:
	L.cylz(pt, T, f, r, 0.0, 0.35, rad, L.rp(BARK), 7, {"edge": false})
	L.cylz(pt, T, f, r, 0.35, 0.37, rad * 0.95, L.rp(SAP), 7, {"edge": false, "cap_t": 3})


## Off-road tyre on its rim, axle across the vehicle at (f, r), radius wr, width ww; lugs and nuts turn with spin (rad).
static func wheel(S: Array, T: Dictionary, f: float, r: float, wr: float, ww: float, rim: Color, spin := 0.0) -> void:
	var s := signf(r)
	var Tw := M.sub(T, Vector3(f, r, wr))
	var pt := M.part(S, 0)
	L.cylr(pt, Tw, 0.0, 0.0, -ww * 0.5, ww * 0.5, wr, L.rp(RUBBER), 16, {"edge": false})
	L.cylr(pt, Tw, 0.0, 0.0, s * ww * 0.5, s * (ww * 0.5 + 0.02), wr * 0.6, L.rp(rim), 12, {"edge": false})
	L.cylr(pt, Tw, 0.0, 0.0, s * (ww * 0.5 + 0.02), s * (ww * 0.5 + 0.08), wr * 0.2, L.rp(rim.lightened(0.15)), 8, {"edge": false})
	var nl := Vector3(0, s, 0)
	var yy := s * (ww * 0.5 + 0.025)
	for i in 6:
		var t := spin + TAU * i / 6.0
		M.dpx(pt, Tw, Vector3(cos(t) * wr * 0.42, yy, sin(t) * wr * 0.42), rim.darkened(0.5), nl)
	for i in 16:
		var t := spin + TAU * i / 16.0
		var n3 := Vector3(cos(t), 0, sin(t))
		var p := n3 * wr * 1.01
		var w0 := -ww * 0.48 if i % 2 == 0 else -ww * 0.05
		var w1 := ww * 0.05 if i % 2 == 0 else ww * 0.48
		M.dline(pt, Tw, p + Vector3(0, w0, 0), p + Vector3(0, w1, 0), Color8(64, 64, 60), n3)


## Knuckle-boom crane in its slewed frame Tc (x = toward the tip, z up, origin on the pillar top): lift boom from the
## pillar to knee K, outer boom with its telescope from K to tip W, the lift and fold rams and the hose runs.
static func crane(S: Array, Tc: Dictionary, K: Vector3, W: Vector3, col: Color, cold: Color, wb := 0.3) -> void:
	var cr := M.part(S, 2)
	var hu: Array = L.rp(col)
	var hd: Array = L.rp(cold)
	L.cylz(cr, Tc, 0.0, 0.0, -0.12, 0.3, wb * 1.05, hd, 10)
	var B := Vector3(0.0, 0.0, 0.22)
	L.beam(cr, Tc, B, K, wb, wb * 1.2, hu)
	L.cylr(cr, Tc, K.x, K.z, -wb * 0.62, wb * 0.62, wb * 0.55, hd, 8)
	var tel := K + (W - K) * 0.58
	L.beam(cr, Tc, K, tel, wb * 0.85, wb, hu)
	L.beam(cr, Tc, K + (W - K) * 0.5, W, wb * 0.58, wb * 0.7, L.rp(STEEL))
	var u := (K - B).normalized()
	var nrm := Vector3(-u.z, 0.0, u.x)
	L.rod(cr, Tc, Vector3(wb * 0.9, 0.0, -0.3), B + (K - B) * 0.55 - nrm * wb * 0.6, wb * 0.24, L.rp(STEEL_D), 5)
	L.rod(cr, Tc, Vector3(wb * 0.9, 0.0, -0.3) + (B + (K - B) * 0.55 - nrm * wb * 0.6 - Vector3(wb * 0.9, 0.0, -0.3)) * 0.45,
		B + (K - B) * 0.55 - nrm * wb * 0.6, wb * 0.15, L.rp(STEEL), 5)
	var v := (W - K).normalized()
	var nv := Vector3(-v.z, 0.0, v.x)
	L.rod(cr, Tc, B + (K - B) * 0.62 + nrm * wb * 0.7, K + (W - K) * 0.22 + nv * wb * 0.7, wb * 0.2, L.rp(STEEL_D), 5)
	for s: float in [-1.0, 1.0]:
		M.dline(cr, Tc, B + Vector3(0, s * wb * 0.55, 0.1), K + Vector3(0, s * wb * 0.55, 0.15), DARK, Vector3(0, s, 0))
		M.dline(cr, Tc, K + Vector3(0, s * wb * 0.45, 0.15), W + Vector3(0, s * wb * 0.4, 0.1), DARK, Vector3(0, s, 0))


## A 1.8 m worker (the scale for the people-sized parts). side: "a" Human A Work Crew (olive coverall, orange forestry
## helmet with visor, hi-vis vest), "b" Human B Works Crew (rust overalls, steel helmet), "x" Shadow Cell Sapper
## (civilian clothes, head scarf). p = feet; yaw = facing (rad, in T). tool: "" or "saw" (chainsaw in both hands).
static func worker(S: Array, T: Dictionary, p: Vector3, yaw: float, side: String, tool := "") -> void:
	var pt := M.part(S, 2)
	var cloth := Color8(96, 104, 80)
	var vest := HIVIS
	var helm := ORANGE
	match side:
		"b":
			cloth = Color8(150, 104, 56)
			vest = Color8(112, 110, 102)
			helm = Color8(84, 86, 72)
		"x":
			cloth = Color8(78, 74, 60)
			vest = Color8(52, 54, 46)
			helm = Color8(118, 106, 84)
	var f := Vector3(cos(yaw), sin(yaw), 0)
	var sd := Vector3(-sin(yaw), cos(yaw), 0)
	var up := Vector3(0, 0, 1)
	var hip := p + up * 0.92
	var chest := hip + up * 0.5
	for s: float in [-1.0, 1.0]:
		var h := hip + sd * 0.1 * s
		var ft := p + sd * 0.12 * s + f * 0.05 * s
		var kn := (h + ft) * 0.5 + f * 0.05
		L.rod(pt, T, h, kn, 0.08, L.rp(cloth.darkened(0.12)), 5)
		L.rod(pt, T, kn, ft, 0.07, L.rp(cloth.darkened(0.12)), 5)
		M.dpx(pt, T, ft + f * 0.06, Color8(34, 30, 26))
	L.rod(pt, T, hip, chest + up * 0.03, 0.17, L.rp(cloth), 6)
	L.rod(pt, T, hip + up * 0.16, chest - up * 0.02, 0.19, L.rp(vest), 6)
	var hc := chest + up * 0.22
	L.cylz(pt, T, hc.x, hc.y, hc.z - 0.11, hc.z + 0.09, 0.095, L.rp(SKIN), 7)
	if side == "x":
		L.cylz(pt, T, hc.x, hc.y, hc.z - 0.03, hc.z + 0.13, 0.115, L.rp(helm), 8, {}, 0.09)
		L.rod(pt, T, hc - f * 0.08, hc - f * 0.2 - up * 0.14, 0.04, L.rp(helm), 4)
	else:
		L.cylz(pt, T, hc.x, hc.y, hc.z + 0.01, hc.z + 0.15, 0.13, L.rp(helm), 8, {}, 0.08)
		if side == "a":
			M.dline(pt, T, hc + f * 0.12 + up * 0.0 - sd * 0.08, hc + f * 0.12 + sd * 0.08, Color8(40, 40, 38))   # mesh visor
	var hands: Array = [chest + f * 0.3 - up * 0.2 - sd * 0.16, chest + f * 0.3 - up * 0.2 + sd * 0.16]
	if tool == "":
		hands = [hip - sd * 0.26 + up * 0.05, hip + sd * 0.26 + up * 0.05]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var sh := chest - up * 0.03 + sd * 0.2 * s
		var hd: Vector3 = hands[i]
		var el := (sh + hd) * 0.5 - up * 0.08 + sd * 0.06 * s
		L.rod(pt, T, sh, el, 0.055, L.rp(cloth), 4)
		L.rod(pt, T, el, hd, 0.05, L.rp(cloth), 4)
		M.dpx(pt, T, hd, SKIN)
	if tool == "saw":
		var c := chest + f * 0.36 - up * 0.22
		L.bx(pt, M.sub(T, c, yaw), -0.15, 0.15, -0.1, 0.1, -0.1, 0.1, L.rp(ORANGE))
		L.beam(pt, T, c + f * 0.15, c + f * 0.75 - up * 0.1, 0.06, 0.02, L.rp(STEEL))


# ================================================================== HUMAN A
## Timber Harwarder (Human A gatherer). A harwarder is a forwarder that also cuts: Ponsse's Buffalo Dual is a
## Buffalo forwarder (8 wheels on four bogies, 11.25 m long, 2.97 m wide, 14 t load) whose crane takes either a
## harvester head or a log grapple. Here the crane carries one combined head (the near-future part): feed rollers,
## delimbing knives and a chainsaw bar to fell and cut, and the same rollers grip logs to load them. Front frame: engine
## nose and a guarded cab with a scanner mast that maps the stand; rear frame: crane pillar, load gate and three pairs
## of bunk stakes. Grey-green with team blue on the cab roof and the load gate.
## a: pose "haul" (loaded, crane folded back), "cut" (crane out to the right, head felling a tree), "load" (head
## swinging a log over the bunk), "empty" (crane folded, no load); load (0..1); spin (wheel turn, rad); saw (0..1).
static func harwarder(S: Array, T: Dictionary, a := {}) -> void:
	var pose := String(a.get("pose", "haul"))
	var spin := _f(a, "spin")
	for fc: float in [2.72, 4.22, -2.95, -4.45]:
		for s: float in [-1.0, 1.0]:
			wheel(S, T, fc, s * 1.13, 0.72, 0.66, A_DARK, spin)
	var pt := M.part(S, 1)
	var hu: Array = L.rp(A_HULL)
	var hd: Array = L.rp(A_DARK)
	for fc: float in [3.47, -3.7]:                                                           # bogie beams
		for s: float in [-1.0, 1.0]:
			L.bx(pt, T, fc - 1.0, fc + 1.0, s * 0.64 - 0.13, s * 0.64 + 0.13, 0.48, 0.98, hd)
	L.bx(pt, T, 1.55, 5.45, -0.76, 0.76, 0.8, 1.42, hd)                                     # front frame
	L.bx(pt, T, 3.95, 5.62, -1.02, 1.02, 1.3, 2.5, hu, Vector3(0.5, 0.0, 0.14))             # engine nose
	var nn := Vector3(1, 0, 0.4).normalized()
	M.dpoly(pt, T, [Vector3(5.6, -0.62, 1.45), Vector3(5.6, 0.62, 1.45), Vector3(5.24, 0.55, 2.3), Vector3(5.24, -0.55, 2.3)], Color8(30, 32, 32), nn)
	for i in 5:
		var y := lerpf(-0.5, 0.5, i / 4.0)
		M.dline(pt, T, Vector3(5.58, y, 1.5), Vector3(5.26, y, 2.25), A_DARK, nn)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(5.63, s * 0.82, 1.5), LAMP, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(5.63, s * 0.82, 1.62), LAMP, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(5.63, s * 0.95, 1.4), AMBER, Vector3(1, 0, 0))
	L.cylz(pt, T, 4.3, -0.72, 2.4, 3.1, 0.08, L.rp(DARK), 6)                                # exhaust
	L.cylz(pt, T, 4.3, 0.72, 2.4, 2.85, 0.14, hd, 8)                                         # air intake
	# cab: guarded glass on three sides, roof with a light bar and the stand-scanner mast
	L.bx(pt, T, 1.95, 3.95, -1.08, 1.08, 1.42, 3.5, hu, Vector3(0.14, 0.04, 0.06))
	L.bx(pt, T, 1.85, 4.05, -1.16, 1.16, 3.5, 3.64, hd)
	L.glass(pt, T, Vector3(3.94, -0.92, 2.0), Vector3(3.94, 0.92, 2.0), Vector3(3.83, 0.9, 3.35), Vector3(3.83, -0.9, 3.35), Vector3(1, 0, 0.07))
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0.03)
		L.glass(pt, T, Vector3(2.2, s * 1.085, 2.0), Vector3(3.7, s * 1.085, 2.0), Vector3(3.66, s * 1.03, 3.35), Vector3(2.22, s * 1.03, 3.35), sn)
		M.dline(pt, T, Vector3(2.15, s * 1.09, 1.5), Vector3(2.15, s * 1.09, 3.4), A_DARK, sn)       # door seam
		for i in 4:
			L.rod(pt, T, Vector3(2.05, s * 1.14, 1.45 + i * 0.12), Vector3(2.45, s * 1.14, 1.45 + i * 0.12), 0.025, L.rp(STEEL_D), 3)   # steps
	for i in 3:
		var y := -0.5 + i * 0.5
		M.dline(pt, T, Vector3(3.96, y, 2.0), Vector3(3.85, y, 3.35), STEEL_D, Vector3(1, 0, 0.07))  # window guard bars
	_team(pt, T, 2.1, 3.7, -0.9, 0.9, 3.66)
	L.bx(pt, T, 3.78, 3.98, -0.85, 0.85, 3.64, 3.74, L.rp(DARK))                            # light bar
	for i in 5:
		M.dpx(pt, T, Vector3(3.99, -0.7 + i * 0.35, 3.69), LAMP, Vector3(1, 0, 0))
	L.rod(pt, T, Vector3(2.3, -0.8, 3.64), Vector3(2.3, -0.8, 4.3), 0.04, L.rp(STEEL_D), 4)  # scanner mast
	L.cylz(pt, T, 2.3, -0.8, 4.3, 4.5, 0.12, L.rp(DARK), 8)
	M.dpx(pt, T, Vector3(2.43, -0.8, 4.4), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(2.3, -0.67, 4.4), LENS, Vector3(0, 1, 0))
	# articulation joint and steering rams
	L.bx(pt, T, 0.85, 1.6, -0.45, 0.45, 0.74, 1.3, L.rp(DARK))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.7, s * 0.6, 1.05), Vector3(1.75, s * 0.55, 1.05), 0.06, L.rp(STEEL), 4)
	# rear frame: tanks, crane pillar, load gate, bunks
	L.bx(pt, T, -5.55, 0.9, -0.72, 0.72, 0.8, 1.42, hd)
	L.bx(pt, T, -0.25, 0.85, -1.18, -0.72, 0.95, 1.78, hu)                                  # hydraulic tank
	L.bx(pt, T, -0.25, 0.85, 0.72, 1.18, 0.95, 1.78, hu)                                    # hybrid battery pack
	M.dpoly(pt, T, [Vector3(-0.15, 1.19, 1.5), Vector3(0.75, 1.19, 1.5), Vector3(0.75, 1.19, 1.58), Vector3(-0.15, 1.19, 1.58)], LENS, Vector3(0, 1, 0))
	L.bx(pt, T, -0.1, 0.85, -0.7, 0.7, 1.42, 1.78, hd)                                      # crane base
	L.cylz(pt, T, 0.38, 0.0, 1.78, 2.55, 0.36, hd, 10)                                       # pillar
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -0.6, -0.42, s * 1.22 - 0.08, s * 1.22 + 0.08, 1.42, 3.3, hd)          # gate posts
	L.bx(pt, T, -0.6, -0.42, -1.3, 1.3, 3.1, 3.3, hu)
	L.bx(pt, T, -0.6, -0.42, -1.3, 1.3, 1.42, 1.6, hd)
	for i in 8:
		var y := -1.05 + i * 0.3
		M.dline(pt, T, Vector3(-0.51, y, 1.6), Vector3(-0.51, y, 3.1), STEEL_D)
	for z: float in [2.1, 2.6]:
		M.dline(pt, T, Vector3(-0.51, -1.15, z), Vector3(-0.51, 1.15, z), STEEL_D)
	M.dpoly(pt, T, [Vector3(-0.41, -0.7, 2.7), Vector3(-0.41, 0.7, 2.7), Vector3(-0.41, 0.7, 3.05), Vector3(-0.41, -0.7, 3.05)], TEAMG, Vector3(1, 0, 0), true)
	_team(pt, T, -0.6, -0.42, -1.3, 1.3, 3.32)
	for fb: float in [-1.75, -3.4, -5.05]:
		L.bx(pt, T, fb - 0.1, fb + 0.1, -1.3, 1.3, 1.42, 1.58, hd)                         # bunk
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(fb, s * 1.2, 1.5), Vector3(fb, s * 1.32, 3.05), 0.13, 0.13, hd)   # stakes
	L.bx(pt, T, -5.65, -5.5, -0.9, 0.9, 0.75, 1.05, L.rp(DARK))                            # rear bumper
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(-5.66, s * 0.75, 0.95), RED, Vector3(-1, 0, 0))
	var load := _f(a, "load", 1.0 if pose == "haul" else (0.4 if pose == "load" else 0.0))
	var lp := M.part(S, 1)
	log_pile(lp, T, Vector3(-3.15, 0.0, 1.58), Vector3(1, 0, 0), 4.6, 2.3, 6, int(round(load * 15.0)), 0.19, 3)
	# crane and head
	var P0 := Vector3(0.38, 0.0, 2.55)
	var sl := PI
	var K := Vector3(1.3, 0.0, 1.6)
	var W := Vector3(3.55, 0.0, 1.5)
	match pose:
		"cut":
			sl = PI * 0.5
			K = Vector3(2.2, 0.0, 1.7)
			W = Vector3(5.4, 0.0, -0.95)
		"load":
			sl = PI * 0.78
			K = Vector3(1.7, 0.0, 1.9)
			W = Vector3(3.6, 0.0, 1.05)
	var Tc := M.sub(T, P0, sl)
	crane(S, Tc, K, W, A_HULL, A_DARK, 0.3)
	var hp := M.part(S, 2)
	if pose == "load":
		var Th := M.sub(Tc, W, 0.35, -PI * 0.5)
		harv_head(hp, Th, A_HULL, A_DARK, 1.0, 0.0)
		wood_log(M.part(S, 2), Th, Vector3(0.28, 0.0, -0.8 - 2.4), Vector3(0.28, 0.0, -0.8 + 2.2), 0.2, 0.17)
	else:
		var Th := M.sub(Tc, W, 0.0)
		harv_head(hp, Th, A_HULL, A_DARK, 1.0 if pose == "cut" else 0.0, _f(a, "saw", 1.0 if pose == "cut" else 0.0))
		if pose == "cut":
			tree(S, Tc, Vector3(W.x + 0.28, 0.0, -P0.z), 7.5, 0.2)
			var dp := M.part(S, 2)
			for i in 9:   # sawdust thrown from the cut
				var t := float(i) / 8.0
				M.dpx(dp, Tc, Vector3(W.x + 0.6 + t * 0.9, -0.5 - t * 0.6, -P0.z + 0.35 + 0.25 * sin(t * 3.0)), DUST)


## Combined harvester head on its rotator, origin at the boom tip (the link); the stem it holds runs along local z
## through (0.28, 0). grip 0..1 closes the rollers and knives; saw 0..1 swings the chainsaw bar out across the stem.
static func harv_head(pt: Dictionary, T: Dictionary, col: Color, cold: Color, grip: float, saw: float) -> void:
	var hu: Array = L.rp(col)
	var hd: Array = L.rp(cold)
	L.rod(pt, T, Vector3.ZERO, Vector3(0, 0, -0.26), 0.06, L.rp(DARK), 5)                   # link
	L.cylz(pt, T, 0.0, 0.0, -0.42, -0.26, 0.13, L.rp(DARK), 8)                               # rotator
	L.bx(pt, T, -0.14, 0.14, -0.2, 0.2, -0.56, -0.42, hd)                                    # tilt bracket
	L.bx(pt, T, -0.22, 0.06, -0.34, 0.34, -1.45, -0.52, hu, Vector3(0.0, 0.0, 0.04))         # frame
	M.dpoly(pt, T, [Vector3(-0.23, -0.2, -0.7), Vector3(-0.23, 0.2, -0.7), Vector3(-0.23, 0.2, -0.95), Vector3(-0.23, -0.2, -0.95)], HAZ, Vector3(-1, 0, 0))
	var ry := lerpf(0.46, 0.36, grip)
	for s: float in [-1.0, 1.0]:
		L.cylz(pt, T, 0.26, s * ry, -1.18, -0.62, 0.17, L.rp(DARK), 8)                     # feed rollers
		L.rod(pt, T, Vector3(0.02, s * 0.3, -0.9), Vector3(0.26, s * ry, -0.9), 0.07, hd, 4)
		for z: float in [-0.75, -0.9, -1.05]:
			M.dline(pt, T, Vector3(0.26 + 0.17, s * ry, z), Vector3(0.26 + 0.12, s * (ry + 0.12), z), STEEL)
		for z: float in [-0.56, -1.3]:                                                       # delimbing knives
			var tip := Vector3(0.6, s * lerpf(0.42, 0.12, grip), z)
			L.rod(pt, T, Vector3(0.04, s * 0.32, z), Vector3(0.36, s * lerpf(0.56, 0.42, grip), z), 0.05, L.rp(OCHRE), 4)
			L.rod(pt, T, Vector3(0.36, s * lerpf(0.56, 0.42, grip), z), tip, 0.045, L.rp(OCHRE), 4)
	L.rod(pt, T, Vector3(0.06, 0.0, -0.55), Vector3(0.56, 0.0, -0.55), 0.05, L.rp(OCHRE), 4)  # top knife
	L.bx(pt, T, -0.22, 0.32, -0.36, 0.22, -1.64, -1.45, hd)                                  # saw box
	for i in 4:
		M.dpx(pt, T, Vector3(0.33, -0.3 + i * 0.15, -1.55), HAZ if i % 2 == 0 else HAZ_K, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(0.07, 0.0, -0.62), LENS, Vector3(1, 0, 0))                          # stem-measuring camera
	var ang := lerpf(-1.45, 0.35, saw)
	var b0 := Vector3(0.0, -0.28, -1.55)
	L.beam(pt, T, b0, b0 + Vector3(cos(ang), sin(ang), 0.0) * 0.82, 0.13, 0.03, L.rp(STEEL))   # chainsaw bar
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-0.2, s * 0.15, -0.3), Vector3(-0.2, s * 0.25, -0.9), DARK)      # hoses


## Timber Yard (Human A wood building, 4 x 4 tiles = 16 m). A military engineer timber yard: a concrete hardstand with
## the harwarder's lane marked out (12.6 m long, the 11.25 m harwarder parks in it and unloads with its own crane onto
## the log decks behind it), two log decks on skids, an open steel shelter over a Wood-Mizer LT40-type band sawmill
## (8 m bed, sawhead gantry with its engine), stacks of sawn timber, a container office with an antenna, a fuel cube,
## a floodlight mast and the team flag. a: veh (true = the harwarder parked in its lane, as on the sheet); crew (true =
## the two assigned workers, owner 2026-12-06: the yard worker at the saw and the parked driver helping; every wood
## building takes the same two flags).
static func yard_a(S: Array, T: Dictionary, a := {}) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.1, L.rp(CONC_D), Vector3.ZERO, {"edge": false})
	for i in 4:                                                                              # slab joints
		var q := -7.85 + i * 4.0
		M.dline(gr, T, Vector3(q, -7.85, 0.11), Vector3(q, 7.85, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-7.85, q, 0.11), Vector3(7.85, q, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
	for r: float in [2.1, 6.0]:                                                              # harwarder lane
		M.dline(gr, T, Vector3(-4.7, r, 0.12), Vector3(7.8, r, 0.12), HAZ, Vector3(0, 0, 1))
	for i in 6:
		var f := 6.2 + i * 0.28
		M.dline(gr, T, Vector3(f, 2.1, 0.12), Vector3(f + 0.22, 2.4, 0.12), HAZ, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	# log decks along the back edge
	for e: Array in [[-1.3, 9], [3.6, 12]]:
		var rc: float = e[0]
		for f: float in [-7.4, -5.5]:
			L.bx(pt, T, f - 0.13, f + 0.13, rc - 2.4, rc + 2.4, 0.1, 0.32, L.rp(SAWN.darkened(0.25)))   # skids
		log_pile(M.part(S, 1), T, Vector3(-6.45, rc, 0.32), Vector3(0, 1, 0), 4.6, 2.5, 5, int(e[1]), 0.2, 11 + int(rc * 10.0))
	# sawmill shelter: open on the yard side
	var sh := M.part(S, 1)
	var hd: Array = L.rp(A_DARK)
	for f: float in [-7.0, -3.3, 0.4, 4.1]:
		for r: float in [-7.6, -3.4]:
			L.bx(sh, T, f - 0.1, f + 0.1, r - 0.1, r + 0.1, 0.1, 3.4, L.rp(STEEL_D))
	L.bx(sh, T, -7.1, 4.2, -7.7, -7.5, 0.1, 3.4, hd)                                       # back wall
	for i in 15:
		var f := -6.8 + i * 0.75
		M.dline(sh, T, Vector3(f, -7.49, 0.2), Vector3(f, -7.49, 3.3), Color8(60, 66, 64), Vector3(0, 1, 0))
	var rf := M.part(S, 2)
	var tri := PackedVector2Array([Vector2(-7.9, 3.4), Vector2(-3.1, 3.4), Vector2(-5.5, 4.5)])
	M.loft(rf, T, [[-7.3, tri], [4.4, tri]], L.rp(A_HULL))
	for i in 16:
		var f := -7.1 + i * 0.75
		M.dline(rf, T, Vector3(f, -3.12, 3.42), Vector3(f, -5.5, 4.5), Color8(82, 90, 82), Vector3(0, 0.45, 1))
	_team(rf, T, -1.0, 1.8, -4.6, -3.6, 3.9)
	# the band sawmill under it: rail bed, log on the bed, sawhead gantry with band wheel covers and engine
	var ml := M.part(S, 1)
	L.bx(ml, T, -6.4, 1.6, -6.0, -5.0, 0.4, 0.62, L.rp(A_DARK))
	for f: float in [-6.0, -3.5, -1.0, 1.3]:
		for r: float in [-5.9, -5.1]:
			L.rod(ml, T, Vector3(f, r, 0.1), Vector3(f, r, 0.42), 0.05, L.rp(STEEL_D), 4)
	wood_log(ml, T, Vector3(-5.9, -5.5, 0.95), Vector3(-1.6, -5.5, 0.95), 0.32, 0.29)
	var gx := -0.6
	for r: float in [-6.15, -4.85]:
		L.bx(ml, T, gx - 0.15, gx + 0.15, r - 0.1, r + 0.1, 0.62, 1.9, L.rp(STEEL_D))
	L.bx(ml, T, gx - 0.25, gx + 0.25, -6.5, -4.5, 1.6, 2.1, L.rp(OCHRE))
	for r: float in [-6.2, -4.8]:
		L.cylf(ml, T, gx + 0.25, gx + 0.32, 0.36, 1.85, L.rp(OCHRE), 10, {}, -1.0, r)       # band wheel covers
	L.bx(ml, T, gx - 0.3, gx + 0.2, -5.8, -5.2, 2.1, 2.55, L.rp(A_DARK))                    # engine
	for i in 4:
		M.dpx(ml, T, Vector3(gx + 0.55 + i * 0.12, -5.5, 1.0), DUST)
	# sawn timber stacks on stickers
	for e: Array in [[1.2, 3.6, -7.2, -5.6], [1.2, 3.6, -5.2, -3.8]]:
		var f0: float = e[0]
		var f1: float = e[1]
		var r0: float = e[2]
		var r1: float = e[3]
		L.bx(ml, T, f0, f1, r0, r1, 0.1, 1.3, L.rp(SAWN))
		for z: float in [0.42, 0.74, 1.06]:
			M.dline(ml, T, Vector3(f0, r1 + 0.02, z), Vector3(f1, r1 + 0.02, z), SAWN.darkened(0.4), Vector3(0, 1, 0))
			M.dline(ml, T, Vector3(f1 + 0.02, r0, z), Vector3(f1 + 0.02, r1, z), SAWN.darkened(0.4), Vector3(1, 0, 0))
		for k in 4:
			var r := lerpf(r0 + 0.2, r1 - 0.2, k / 3.0)
			M.dline(ml, T, Vector3(f1 + 0.02, r, 0.2), Vector3(f1 + 0.02, r, 1.25), SAWN.darkened(0.2), Vector3(1, 0, 0))
	# container office
	var co := M.part(S, 1)
	L.bx(co, T, 4.9, 7.6, -7.7, -1.65, 0.1, 2.69, L.rp(A_HULL))
	for i in 14:
		var r := -7.5 + i * 0.42
		M.dline(co, T, Vector3(7.62, r, 0.25), Vector3(7.62, r, 2.55), Color8(80, 88, 80), Vector3(1, 0, 0))
	M.dpoly(co, T, [Vector3(5.3, -1.63, 0.15), Vector3(6.2, -1.63, 0.15), Vector3(6.2, -1.63, 2.1), Vector3(5.3, -1.63, 2.1)], DARK, Vector3(0, 1, 0))
	L.glass(co, T, Vector3(6.6, -1.63, 1.2), Vector3(7.3, -1.63, 1.2), Vector3(7.3, -1.63, 1.9), Vector3(6.6, -1.63, 1.9), Vector3(0, 1, 0))
	_team_side(co, T, 5.3, 7.3, -1.62, 1.0, 2.25, 2.55)
	L.bx(co, T, 5.6, 6.4, -7.2, -6.4, 2.69, 3.1, L.rp(PALE))                               # air conditioner
	L.rod(co, T, Vector3(7.2, -7.2, 2.69), Vector3(7.2, -7.2, 6.2), 0.04, L.rp(STEEL_D), 4)  # antenna
	M.dpx(co, T, Vector3(7.2, -7.2, 6.3), RED)
	# fuel cube and the flag
	L.bx(co, T, 6.4, 7.6, 6.4, 7.6, 0.1, 1.3, L.rp(A_DARK))
	L.bx(co, T, 6.3, 7.7, 6.3, 7.7, 0.1, 0.25, L.rp(STEEL_D))
	_team(co, T, 6.5, 7.5, 6.5, 7.5, 1.31)
	L.rod(co, T, Vector3(7.5, 0.6, 0.1), Vector3(7.5, 0.6, 5.2), 0.04, L.rp(STEEL), 3)
	M.dpoly(co, T, [Vector3(7.5, 0.6, 5.2), Vector3(7.5, 1.9, 5.05), Vector3(7.5, 1.9, 4.35), Vector3(7.5, 0.6, 4.5)], TEAMG, Vector3.ZERO, true)
	# floodlight mast at the back corner
	var ms := M.part(S, 2)
	L.rod(ms, T, Vector3(-7.4, 7.3, 0.1), Vector3(-7.4, 7.3, 6.0), 0.07, L.rp(STEEL_D), 5)
	L.bx(ms, T, -7.55, -7.25, 6.6, 8.0, 6.0, 6.3, L.rp(DARK))
	for i in 3:
		M.dpx(ms, T, Vector3(-7.24, 6.9 + i * 0.4, 6.15), LAMP, Vector3(1, 0, 0))
	if bool(a.get("veh", false)):
		harwarder(S, M.sub(T, Vector3(1.6, 4.05, 0.1), 0.0), {"pose": "haul"})
	if bool(a.get("crew", false)):                                                          # the 2 assigned workers
		worker(S, T, Vector3(-1.4, -4.1, 0.1), PI * 1.65, "a")                              # yard worker at the sawhead
		worker(S, T, Vector3(-4.4, -0.6, 0.1), PI, "a")                                     # driver, parked, at the log deck



# ================================================================== HUMAN B
## Feller-Skidder (Human B gatherer). A tracked feller buncher (Tigercat 822E: carrier 4.93 m long without the boom,
## 3.39 m wide, 3.33 m tall, 8.43 m reach) carrying a disc-saw felling head (Tigercat 5702-26: 1.84 m wide, 2.91 m
## tall, a 1.625 m saw disc at 1,025 rpm, arms that hold 8-11 small stems). Human B adds what a Cat 517 track
## skidder has: a dozer blade in front and a grapple arch at the back. It fells and bunches stems with the head,
## swings round to lay the bunch in its own rear grapple, and drags the hitch home. Khaki-brown, rust blade and
## counterweight, guarded cab, upright exhaust stack, team colour on the cab roof.
## a: pose "haul" (head carried, hitch dragging), "cut" (head clamping a tree, saw running), "bunch" (house swung
## round, the head laying four stems into the open rear grapple), "drop" (grapple open, hitch left on the ground);
## saw (spin phase 0..1).
static func feller_skidder(S: Array, T: Dictionary, a := {}) -> void:
	var pose := String(a.get("pose", "haul"))
	var kh: Array = L.rp(B_HULL)
	var kd: Array = L.rp(B_DARK)
	var ru: Array = L.rp(B_RUST)
	L.tracks(S, T, -2.45, 2.45, 1.38, 0.62, 0.95)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.15, 2.15, -1.07, 1.07, 0.5, 1.22, kd)                                   # carbody
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -2.3, 2.3, s * 1.38 - 0.34, s * 1.38 + 0.34, 0.95, 1.02, L.rp(B_DARK.darkened(0.1)))   # track guards
		L.beam(pt, T, Vector3(1.5, s * 1.38, 0.65), Vector3(2.62, s * 1.3, 0.55), 0.18, 0.2, kd)     # blade push arms
	L.bx(pt, T, 2.55, 2.82, -1.74, 1.74, 0.1, 1.12, ru, Vector3(0.14, 0.0, 0.0))            # dozer blade
	L.bx(pt, T, 2.76, 2.88, -1.74, 1.74, 0.06, 0.2, L.rp(STEEL))
	for i in 7:
		var r := -1.55 + i * 0.5
		M.dpoly(pt, T, [Vector3(2.83, r, 0.85), Vector3(2.83, r + 0.22, 0.85), Vector3(2.71, r + 0.42, 1.08), Vector3(2.71, r + 0.2, 1.08)], HIVIS, Vector3(1, 0, 0.3))
	# grapple arch on the lower frame
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(-1.85, s * 0.95, 1.2), Vector3(-2.95, s * 0.62, 3.0), 0.22, 0.22, kd)
		L.beam(pt, T, Vector3(-2.3, s * 0.95, 0.95), Vector3(-2.95, s * 0.62, 3.0), 0.13, 0.13, kd)
	L.beam(pt, T, Vector3(-2.95, -0.8, 3.0), Vector3(-2.95, 0.8, 3.0), 0.26, 0.26, ru)
	var gp := M.part(S, 2)
	L.rod(gp, T, Vector3(-2.95, 0.0, 2.88), Vector3(-3.2, 0.0, 2.6), 0.08, L.rp(DARK), 5)
	L.bx(gp, T, -3.45, -3.0, -0.32, 0.32, 2.15, 2.62, kd)                                    # grapple head
	var shut := pose == "haul"
	for s: float in [-1.0, 1.0]:                                                             # tongs
		var q: Array = [Vector3(-3.22, s * 0.28, 2.2), Vector3(-3.3, s * 0.82, 1.78), Vector3(-3.3, s * 0.62, 1.22), Vector3(-3.25, s * 0.12, 1.08)]
		if not shut:
			q = [Vector3(-3.22, s * 0.28, 2.2), Vector3(-3.3, s * 1.0, 1.95), Vector3(-3.3, s * 1.32, 1.45), Vector3(-3.28, s * 1.25, 1.1)]
		for i in 3:
			L.rod(gp, T, q[i], q[i + 1], 0.07, L.rp(STEEL_D), 4)
	if pose == "haul" or pose == "drop":                                                     # the hitch of logs
		var lp := M.part(S, 1)
		var n := 7
		for i in n:
			var y := (i - (n - 1) * 0.5) * 0.17
			var butt := Vector3(-3.0 - 0.35 * _h(i + 5), y, 1.55 + 0.32 * float(i % 3) * 0.5)
			var tip := Vector3(-9.1 - 0.5 * _h(i + 9), y * 2.3, 0.16)
			if pose == "drop":
				butt = Vector3(-3.7 - 0.3 * _h(i + 5), y * 1.6, 0.22)
				tip = Vector3(-9.6 - 0.5 * _h(i + 9), y * 2.6, 0.14)
			wood_log(lp, T, butt, tip, 0.22 + 0.04 * _h(i), 0.1)
	# upper house on its swing bearing
	var sw := PI * 0.86 if pose == "bunch" else 0.0
	var Tu := M.sub(T, Vector3(0.0, 0.0, 1.22), sw)
	var up := M.part(S, 2)
	L.cylz(up, Tu, 0.0, 0.0, 0.0, 0.18, 1.15, L.rp(DARK), 14)
	L.bx(up, Tu, -2.0, -0.12, -1.45, 1.45, 0.18, 1.6, kh, Vector3(0.0, 0.2, 0.12))         # engine house
	L.bx(up, Tu, -2.32, -1.95, -1.42, 1.42, 0.18, 1.3, ru, Vector3(0.0, 0.12, 0.08))        # counterweight
	for i in 6:
		M.dline(up, Tu, Vector3(-1.75 + i * 0.25, -0.9, 1.61), Vector3(-1.75 + i * 0.25, 0.4, 1.61), B_DARK, Vector3(0, 0, 1))   # louvres
	for s: float in [-1.0, 1.0]:
		M.dline(up, Tu, Vector3(-1.9, s * 1.46, 0.5), Vector3(-0.2, s * 1.46, 0.5), B_DARK, Vector3(0, s, 0))
	L.cylz(up, Tu, -1.0, 0.95, 1.6, 2.75, 0.1, L.rp(DARK), 6)                                # exhaust stack
	L.cylz(up, Tu, -1.0, 0.95, 2.75, 2.82, 0.17, L.rp(STEEL), 6)
	for i in 2:                                                                              # drums on the house
		L.cylr(up, Tu, -1.55 + i * 0.6, 1.88, 0.35, 1.05, 0.26, ru if i == 0 else L.rp(STEEL_D), 8)
	L.bx(up, Tu, 0.05, 1.9, -1.45, -0.22, 0.18, 2.15, kh, Vector3(0.1, 0.0, 0.05))          # cab
	L.bx(up, Tu, -0.02, 1.98, -1.52, -0.15, 2.15, 2.27, kd)
	L.glass(up, Tu, Vector3(1.9, -1.3, 0.85), Vector3(1.9, -0.35, 0.85), Vector3(1.82, -0.38, 2.0), Vector3(1.82, -1.28, 2.0), Vector3(1, 0, 0.05))
	L.glass(up, Tu, Vector3(0.25, -0.21, 0.85), Vector3(1.7, -0.21, 0.85), Vector3(1.65, -0.24, 2.0), Vector3(0.3, -0.24, 2.0), Vector3(0, 1, 0))
	L.glass(up, Tu, Vector3(0.25, -1.46, 0.85), Vector3(1.7, -1.46, 0.85), Vector3(1.65, -1.42, 2.0), Vector3(0.3, -1.42, 2.0), Vector3(0, -1, 0))
	for i in 5:                                                                              # cab guard bars
		var y := -1.32 + i * 0.24
		L.rod(up, Tu, Vector3(1.95, y, 0.8), Vector3(1.87, y, 2.08), 0.025, L.rp(STEEL_D), 3)
		var f := 0.35 + i * 0.32
		L.rod(up, Tu, Vector3(f, -0.17, 0.8), Vector3(f, -0.19, 2.08), 0.025, L.rp(STEEL_D), 3)
	_team(up, Tu, 0.15, 1.8, -1.4, -0.3, 2.29)
	M.dpx(up, Tu, Vector3(1.99, -0.9, 2.2), AMBER, Vector3(1, 0, 0))
	L.bx(up, Tu, 0.15, 1.5, 0.05, 1.1, 0.18, 0.95, kd)                                       # boom foot
	# boom and felling head
	var B := Vector3(1.0, 0.55, 0.9)
	var K := Vector3(2.35, 0.5, 3.3)
	var Wr := Vector3(3.4, 0.42, 2.05)
	var pitch := 0.0
	match pose:
		"cut":
			Wr = Vector3(3.55, 0.42, 1.86)
		"bunch":
			K = Vector3(2.2, 0.5, 3.0)
			Wr = Vector3(3.3, 0.42, 1.6)
			pitch = -PI * 0.47
		"drop":
			Wr = Vector3(3.3, 0.42, 2.2)
	var bm := M.part(S, 2)
	L.beam(bm, Tu, B, K, 0.42, 0.5, kh)
	L.beam(bm, Tu, K, Wr + Vector3(-0.05, 0, 0.1), 0.36, 0.42, kh)
	L.cylr(bm, Tu, K.x, K.z, 0.2, 0.8, 0.3, kd, 8)
	L.rod(bm, Tu, Vector3(1.45, 0.55, 0.5), B + (K - B) * 0.6 + Vector3(0.15, 0, -0.2), 0.1, L.rp(STEEL_D), 5)   # boom rams
	L.rod(bm, Tu, B + (K - B) * 0.8 + Vector3(-0.2, 0, 0.25), K + (Wr - K) * 0.45 + Vector3(0.2, 0, 0.1), 0.08, L.rp(STEEL_D), 5)
	M.dline(bm, Tu, B + Vector3(0, 0.78, 0.2), K + Vector3(0, 0.76, 0.2), DARK, Vector3(0, 1, 0))
	var Th := M.sub(Tu, Wr, 0.0, pitch)
	var stems := 4 if pose == "bunch" else 0
	fell_head(M.part(S, 2), Th, 1.0 if pose != "drop" else 0.0, _f(a, "saw"), stems)
	if pose == "cut":
		tree(S, Th, Vector3(0.95, 0.0, -2.95), 8.0, 0.24)
		var dp := M.part(S, 2)
		for i in 10:   # chips thrown from the saw
			var t := float(i) / 9.0
			M.dpx(dp, Th, Vector3(1.5 + t * 1.3, 0.6 + t * 0.9, -2.6 + 0.3 * sin(t * 3.0)), DUST)
	if pose == "bunch":
		var lp := M.part(S, 1)
		for i in 3:   # stems already laid in the grapple
			wood_log(lp, T, Vector3(-3.2, -0.25 + i * 0.25, 0.35), Vector3(-8.6, -0.6 + i * 0.6, 0.15), 0.2, 0.1)


## Disc-saw felling head, origin at the wrist (top back); it stands 2.91 m tall, the saw housing under it, the stem
## pocket at (0.95, 0). clamp 0..1 closes the arms; saw = disc spin phase; stems = felled stems held upright in it.
static func fell_head(pt: Dictionary, T: Dictionary, clamp: float, saw: float, stems: int) -> void:
	var kh: Array = L.rp(B_HULL)
	var kd: Array = L.rp(B_DARK)
	var ru: Array = L.rp(B_RUST)
	L.bx(pt, T, -0.18, 0.22, -0.32, 0.32, -0.38, 0.08, kd)                                   # wrist
	L.bx(pt, T, -0.15, 0.38, -0.5, 0.5, -2.62, -0.32, kh, Vector3(0.0, 0.0, 0.08))           # frame
	M.dpoly(pt, T, [Vector3(0.39, -0.3, -0.6), Vector3(0.39, 0.3, -0.6), Vector3(0.39, 0.3, -0.85), Vector3(0.39, -0.3, -0.85)], HIVIS, Vector3(1, 0, 0))
	L.cylz(pt, T, 0.85, 0.0, -2.91, -2.62, 0.92, ru, 16)                                     # saw housing
	L.bx(pt, T, -0.15, 0.7, -0.6, 0.6, -2.91, -2.62, ru)
	var ph := saw * TAU / 20.0
	for i in 20:                                                                             # disc teeth in the throat
		var t := ph + TAU * i / 20.0
		if cos(t) < -0.1:
			continue
		M.dpx(pt, T, Vector3(0.85 + cos(t) * 0.86, sin(t) * 0.86, -2.76), STEEL if i % 2 == 0 else Color8(196, 196, 188), Vector3(cos(t), sin(t), 0))
	M.dpoly(pt, T, [Vector3(1.45, -0.45, -2.6), Vector3(1.45, 0.45, -2.6), Vector3(1.7, 0.3, -2.6), Vector3(1.7, -0.3, -2.6)], Color8(24, 22, 20), Vector3(0, 0, 1))
	L.bx(pt, T, 0.1, 0.32, -0.12, 0.12, -2.62, -0.3, kd)                                     # butt plate
	for e: Array in [[-0.95, 0.0], [-1.85, 0.25]]:                                           # clamp arms, accumulating arms
		var z: float = e[0]
		for s: float in [-1.0, 1.0]:
			var tip_y := lerpf(1.05, 0.12, clamp) + float(e[1]) * 0.2
			var q: Array = [Vector3(0.3, s * 0.48, z), Vector3(0.85, s * 0.95, z), Vector3(1.45, s * lerpf(1.1, 0.62, clamp), z),
				Vector3(lerpf(1.55, 1.72, clamp), s * tip_y, z)]
			for i in 3:
				L.rod(pt, T, q[i], q[i + 1], 0.09, kh if i < 2 else ru, 5)
			L.rod(pt, T, Vector3(0.3, s * 0.3, z + 0.25), (q[1] as Vector3) + Vector3(0, 0, 0.1), 0.05, L.rp(STEEL_D), 4)
	for i in stems:
		var y := (float(i) - (stems - 1) * 0.5) * 0.2
		wood_log(pt, T, Vector3(0.95 + 0.12 * _h(i), y, -2.6), Vector3(0.95, y * 1.6, 4.6), 0.15, 0.06)
		for k in 3:
			var z := 2.4 + k * 0.8
			L.cylz(pt, T, 0.95, y * 1.6, z, z + 0.9, 0.7 - k * 0.15, L.rp(NEEDLE if k % 2 == 0 else NEEDLE_D), 7, {"edge": false}, 0.05)


## Sawmill (Human B wood building, 4 x 4 tiles = 16 m). After the open sawmills army engineers ran in France in
## 1918, rebuilt as Human B industry: a long open shed with a rust corrugated roof over a log carriage and a big
## circular headsaw, the log deck that rolls logs onto the carriage, a diesel engine house with a tall stack, the
## sawdust blower pipe and its heap, a stationary knuckle-boom log loader on a four-leg pedestal with a raised cab, the
## drop lane where the feller-skidder leaves its hitch (15 x 4.4 m), and sawn lumber on stickers.
static func sawmill_b(S: Array, T: Dictionary, a := {}) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.08, L.rp(DIRT), Vector3.ZERO, {"edge": false})
	for e: Array in [[2.5, -1.5, 1.6], [-3.0, 4.5, 2.0], [5.8, -3.0, 1.2]]:
		var c := Vector3(float(e[0]), float(e[1]), 0.09)
		var rr: float = e[2]
		var pts: Array = []
		for i in 10:
			pts.append(c + Vector3(cos(TAU * i / 10.0), sin(TAU * i / 10.0), 0) * rr * (0.8 + 0.3 * _h(i + int(rr * 7.0))))
		M.dpoly(gr, T, pts, Color8(150, 128, 92), Vector3(0, 0, 1))                          # sawdust spread
	for r: float in [3.0, 7.4]:
		M.dline(gr, T, Vector3(-7.4, r, 0.1), Vector3(7.6, r, 0.1), DIRT_D, Vector3(0, 0, 1))   # drop yard ruts
	var kh: Array = L.rp(B_HULL)
	var kd: Array = L.rp(B_DARK)
	var ru: Array = L.rp(B_RUST)
	# mill shed
	var sh := M.part(S, 1)
	for f: float in [-7.6, -3.9, -0.2, 3.5]:
		for r: float in [-7.7, -2.6]:
			L.bx(sh, T, f - 0.13, f + 0.13, r - 0.13, r + 0.13, 0.08, 3.8, L.rp(BARK_D))
	L.bx(sh, T, -7.7, 3.6, -7.85, -7.6, 0.08, 3.8, kd)
	for i in 15:
		var f := -7.4 + i * 0.75
		M.dline(sh, T, Vector3(f, -7.59, 0.2), Vector3(f, -7.59, 3.7), B_DARK.darkened(0.25), Vector3(0, 1, 0))
	var rf := M.part(S, 2)
	var tri := PackedVector2Array([Vector2(-8.0, 3.8), Vector2(-2.3, 3.8), Vector2(-5.15, 5.2)])
	M.loft(rf, T, [[-7.95, tri], [3.85, tri]], ru)
	for i in 16:
		var f := -7.7 + i * 0.75
		M.dline(rf, T, Vector3(f, -2.32, 3.82), Vector3(f, -5.15, 5.2), Color8(118, 62, 34), Vector3(0, 0.45, 1))
	_team(rf, T, -2.0, 1.2, -4.2, -3.0, 4.4)
	var ml := M.part(S, 1)
	for r: float in [-4.6, -3.7]:                                                            # carriage rails
		L.bx(ml, T, -7.2, 2.0, r - 0.06, r + 0.06, 0.08, 0.3, L.rp(STEEL_D))
	L.bx(ml, T, -4.2, -1.8, -4.8, -3.5, 0.3, 0.75, kd)                                       # carriage
	for f: float in [-4.0, -2.0]:
		L.bx(ml, T, f - 0.12, f + 0.12, -4.85, -4.6, 0.75, 1.5, L.rp(STEEL_D))               # knees
	wood_log(ml, T, Vector3(-5.8, -4.15, 1.12), Vector3(-0.4, -4.15, 1.12), 0.36, 0.32)
	L.bx(ml, T, 0.35, 1.1, -6.6, -5.4, 0.08, 2.0, kd)                                        # saw frame
	var saw := M.part(S, 1)
	L.cylr(saw, T, 0.6, 1.25, -5.38, -5.32, 0.78, L.rp(STEEL), 18, {"edge": false})          # headsaw blade
	for i in 18:
		var t := TAU * i / 18.0
		M.dpx(saw, T, Vector3(0.6 + cos(t) * 0.8, -5.31, 1.25 + sin(t) * 0.8), Color8(214, 214, 206), Vector3(0, 1, 0))
	L.cylr(saw, T, 0.6, 1.25, -5.31, -5.27, 0.14, L.rp(DARK), 8)
	L.bx(ml, T, 1.3, 3.3, -6.0, -4.9, 0.08, 0.85, L.rp(STEEL_D))                             # board out-feed rolls
	for f: float in [1.5, 1.9, 2.3, 2.7, 3.1]:
		L.cylr(ml, T, f, 0.9, -5.95, -4.95, 0.07, L.rp(STEEL), 6)
	for e: Array in [[1.4, 3.2, 0.95, 1.08], [1.6, 3.0, 1.08, 1.2]]:
		L.bx(ml, T, float(e[0]), float(e[1]), -5.7, -5.15, float(e[2]), float(e[3]), L.rp(SAWN))
	# sawdust blower pipe out through the roof to the heap
	var pp := M.part(S, 2)
	L.rod(pp, T, Vector3(0.9, -6.3, 2.0), Vector3(0.9, -6.3, 5.8), 0.16, L.rp(STEEL_D), 6)
	L.rod(pp, T, Vector3(0.9, -6.3, 5.8), Vector3(5.6, -2.6, 4.2), 0.16, L.rp(STEEL_D), 6)
	L.rod(pp, T, Vector3(5.6, -2.6, 4.2), Vector3(5.6, -2.6, 3.4), 0.16, L.rp(STEEL_D), 6)
	L.cylz(gr, T, 5.6, -2.6, 0.08, 1.6, 1.7, L.rp(DUST), 12, {"edge": false}, 0.12)          # sawdust heap
	# engine house with its stack
	var eh := M.part(S, 1)
	L.bx(eh, T, 4.0, 7.6, -7.7, -5.0, 0.08, 2.6, kh, Vector3(0.0, 0.0, 0.0))
	M.loft(eh, T, [[3.9, PackedVector2Array([Vector2(-7.8, 2.6), Vector2(-4.9, 2.6), Vector2(-6.35, 3.3)])],
		[7.7, PackedVector2Array([Vector2(-7.8, 2.6), Vector2(-4.9, 2.6), Vector2(-6.35, 3.3)])]], ru)
	M.dpoly(eh, T, [Vector3(4.6, -4.98, 0.1), Vector3(5.8, -4.98, 0.1), Vector3(5.8, -4.98, 2.1), Vector3(4.6, -4.98, 2.1)], Color8(30, 28, 26), Vector3(0, 1, 0))
	for i in 5:
		M.dline(eh, T, Vector3(7.62, -7.4 + i * 0.5, 1.2), Vector3(7.62, -7.4 + i * 0.5, 2.2), B_DARK, Vector3(1, 0, 0))
	L.cylz(eh, T, 6.6, -6.4, 3.0, 8.2, 0.17, L.rp(DARK), 8)                                  # stack
	L.cylz(eh, T, 6.6, -6.4, 8.2, 8.3, 0.28, L.rp(STEEL), 8)
	for i in 3:
		M.dpx(eh, T, Vector3(6.6, -6.4, 8.5 + i * 0.25), Color8(70, 66, 62))
	# log deck: skids sloping down to the carriage, logs along f
	var dk := M.part(S, 1)
	for f: float in [-6.4, -3.6, -0.9]:
		L.beam(dk, T, Vector3(f, 0.6, 0.15), Vector3(f, -3.3, 0.85), 0.2, 0.2, L.rp(BARK_D))
		L.rod(dk, T, Vector3(f, 0.6, 0.08), Vector3(f, 0.6, 0.2), 0.12, L.rp(BARK_D), 5)
	for i in 4:
		var r := -2.65 + i * 0.8
		var z := 0.85 - (r + 3.3) / 3.9 * 0.7 + 0.32
		wood_log(M.part(S, 1), T, Vector3(-7.0 + 0.2 * _h(i), r, z), Vector3(-0.3 - 0.2 * _h(i + 3), r, z), 0.3, 0.27)
	# stationary knuckle-boom loader on its pedestal
	var ld := M.part(S, 2)
	var c := Vector3(1.6, 1.4, 0.0)
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			L.beam(ld, T, c + Vector3(sf * 1.3, sr * 1.3, 0.08), c + Vector3(sf * 0.45, sr * 0.45, 2.7), 0.22, 0.22, kd)
			L.bx(ld, T, c.x + sf * 1.3 - 0.3, c.x + sf * 1.3 + 0.3, c.y + sr * 1.3 - 0.3, c.y + sr * 1.3 + 0.3, 0.08, 0.2, L.rp(CONC))
	L.bx(ld, T, c.x - 0.6, c.x + 0.6, c.y - 0.6, c.y + 0.6, 2.6, 2.9, kd)
	L.cylz(ld, T, c.x, c.y, 2.9, 3.15, 0.75, L.rp(DARK), 12)
	var Tl := M.sub(T, c + Vector3(0, 0, 3.15), -PI * 0.62)
	L.bx(ld, Tl, -1.4, 0.4, -0.75, 0.75, 0.0, 1.0, kh)                                        # loader house
	L.bx(ld, Tl, -1.6, -1.2, -0.75, 0.75, 0.0, 0.85, ru)
	L.bx(ld, Tl, -0.2, 1.0, -1.45, -0.6, 0.25, 2.1, kh, Vector3(0.08, 0.0, 0.05))            # raised cab
	L.glass(ld, Tl, Vector3(1.0, -1.35, 1.0), Vector3(1.0, -0.7, 1.0), Vector3(0.93, -0.7, 2.0), Vector3(0.93, -1.35, 2.0), Vector3(1, 0, 0.05))
	L.glass(ld, Tl, Vector3(-0.1, -0.59, 1.0), Vector3(0.85, -0.59, 1.0), Vector3(0.8, -0.62, 2.0), Vector3(-0.05, -0.62, 2.0), Vector3(0, 1, 0))
	_team(ld, Tl, -0.15, 0.95, -1.4, -0.65, 2.12)
	var Kl := Vector3(2.2, 0.0, 3.2)
	var Wl := Vector3(5.0, 0.0, 1.6)
	crane(S, M.sub(Tl, Vector3(0.3, 0.2, 0.9)), Kl, Wl, B_RUST, B_DARK, 0.36)
	var Tg := M.sub(Tl, Vector3(0.3, 0.2, 0.9) + Wl, 0.0)
	var gq := M.part(S, 2)
	L.rod(gq, Tg, Vector3.ZERO, Vector3(0, 0, -0.35), 0.06, L.rp(DARK), 4)
	L.bx(gq, Tg, -0.3, 0.3, -0.2, 0.2, -0.65, -0.35, kd)
	for s: float in [-1.0, 1.0]:
		L.rod(gq, Tg, Vector3(0, s * 0.18, -0.6), Vector3(0, s * 0.65, -1.0), 0.06, L.rp(STEEL_D), 4)
		L.rod(gq, Tg, Vector3(0, s * 0.65, -1.0), Vector3(0, s * 0.3, -1.5), 0.06, L.rp(STEEL_D), 4)
	wood_log(M.part(S, 2), Tg, Vector3(-2.6, 0.0, -1.2), Vector3(2.4, 0.0, -1.2), 0.28, 0.24)
	# an earlier hitch, dragged out of the lane beside the log deck for the loader, and lumber stacks
	for i in 4:
		wood_log(M.part(S, 1), T, Vector3(-6.8 + 0.4 * _h(i), 1.3 + i * 0.4, 0.28), Vector3(-0.7, 1.2 + i * 0.45, 0.18), 0.24, 0.12)
	var ls := M.part(S, 1)
	for e: Array in [[4.4, 7.4, -0.2, 1.2], [4.4, 7.4, 1.5, 2.7]]:
		var f0: float = e[0]
		var f1: float = e[1]
		var r0: float = e[2]
		var r1: float = e[3]
		L.bx(ls, T, f0, f1, r0, r1, 0.08, 1.4, L.rp(SAWN))
		for z: float in [0.42, 0.76, 1.1]:
			M.dline(ls, T, Vector3(f0, r1 + 0.02, z), Vector3(f1, r1 + 0.02, z), SAWN.darkened(0.4), Vector3(0, 1, 0))
			M.dline(ls, T, Vector3(f1 + 0.02, r0, z), Vector3(f1 + 0.02, r1, z), SAWN.darkened(0.4), Vector3(1, 0, 0))
		L.bx(ls, T, f0 + 0.3, f0 + 0.45, r0 - 0.05, r1 + 0.05, 1.4, 1.48, L.rp(STEEL_D))
	for i in 3:                                                                              # oil drums
		L.cylz(ls, T, 7.2, -4.4 + i * 0.62, 0.08, 0.95, 0.29, ru if i != 1 else L.rp(HIVIS), 8)
	if bool(a.get("veh", false)):
		feller_skidder(S, M.sub(T, Vector3(2.6, 5.2, 0.08), 0.0), {"pose": "haul"})
	if bool(a.get("crew", false)):                                                          # the 2 assigned workers
		worker(S, T, Vector3(1.4, -3.3, 0.08), PI * 1.25, "b")                              # yard worker at the headsaw
		worker(S, T, Vector3(0.5, -1.4, 0.08), PI, "b")                                     # driver, parked, at the log deck


# ================================================================== SHADOW COALITION
## Log Truck (Shadow Coalition gatherer). A worn Ural-4320 6x6 (7.37 x 2.5 m, as the Shadow recovery truck) set up
## as a Russian-style self-loading timber truck: a cab guard, a knuckle-boom loader on a pillar behind the cab with
## the operator's seat on top, four pairs of bunk stakes. The crane carries a tree-care grapple saw (as on GMT /
## Palfinger grapple-saw trucks): it grips a trunk, cuts it with its chainsaw bar and lifts the piece onto the bunks.
## Worn paint, a primer door, rust, a fuel drum and jerry cans, a chainsaw and a tarp roll on the cab guard, the
## team's red patch on the doors.
## a: pose "haul" (loaded, crane folded back), "cut" (grapple saw cutting a trunk on the right), "load" (piece
## swinging onto the bunks), "empty"; load (0..1); spin (wheel turn, rad); saw (0..1 bar out).
static func log_truck(S: Array, T: Dictionary, a := {}) -> void:
	var pose := String(a.get("pose", "haul"))
	var spin := _f(a, "spin")
	for x: float in [2.3, -1.225, -2.625]:
		for s: float in [-1.0, 1.0]:
			wheel(S, T, x, s * 1.05, 0.6, 0.4, X_TAN_D.darkened(0.1), spin)
			L.rod(M.part(S, 0), T, Vector3(x, s * 0.85, 0.6), Vector3(x, s * 0.35, 1.0), 0.05, L.rp(STEEL_D), 4)
	var pt := M.part(S, 1)
	var rc: Array = L.rp(X_TAN)
	var rd: Array = L.rp(X_TAN_D)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.75, 3.4, s * 0.48 - 0.07, s * 0.48 + 0.07, 0.95, 1.2, L.rp(X_BLK))     # frame rails
	L.bx(pt, T, 3.4, 3.62, -1.18, 0.9, 0.75, 1.05, L.rp(STEEL_D))                           # bumper (one end torn off)
	L.bx(pt, T, 1.6, 3.4, -0.72, 0.72, 1.2, 2.08, rc, Vector3(0.22, 0.0, 0.1))              # bonnet
	var gn := Vector3(1, 0, 0)
	M.dpoly(pt, T, [Vector3(3.405, -0.6, 1.25), Vector3(3.405, 0.6, 1.25), Vector3(3.405, 0.55, 1.95), Vector3(3.405, -0.55, 1.95)], Color8(24, 26, 26), gn)
	for i in 6:
		var y := lerpf(-0.5, 0.5, i / 5.0)
		M.dline(pt, T, Vector3(3.41, y, 1.3), Vector3(3.41, y, 1.9), X_TAN_D, gn)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 1.65, 3.25, s * 0.72, s * 1.22, 1.3, 1.46, rc, Vector3(0.25, 0.05, 0.0))   # wings
		M.dpoly(pt, T, [Vector3(3.26, s * 0.88, 1.33), Vector3(3.26, s * 1.08, 1.33), Vector3(3.26, s * 1.08, 1.52), Vector3(3.26, s * 0.88, 1.52)], LAMP if s < 0.0 else Color8(40, 40, 38), gn)
		L.cylf(pt, T, -0.65, 0.2, 0.28, 1.05, L.rp(X_TAN_D.darkened(0.2)), 10, {}, -1.0, s * 0.95)   # fuel tanks
	M.dpoly(pt, T, [Vector3(2.2, 1.23, 1.33), Vector3(2.9, 1.23, 1.33), Vector3(2.75, 1.23, 1.44), Vector3(2.3, 1.23, 1.44)], X_RUST, Vector3(0, 1, 0))
	M.dpoly(pt, T, [Vector3(2.0, 0.6, 2.09), Vector3(2.6, 0.62, 2.09), Vector3(2.5, 0.35, 2.09), Vector3(2.1, 0.3, 2.09)], X_RUST, Vector3(0, 0, 1))
	L.bx(pt, T, 0.3, 1.6, -1.15, 1.15, 1.2, 2.87, rc, Vector3(0.1, 0.02, 0.08))            # cab
	for s: float in [-1.0, 1.0]:
		var sn := Vector3(0, s, 0.05)
		L.glass(pt, T, Vector3(1.595, s * 0.08, 2.15), Vector3(1.595, s * 1.0, 2.15), Vector3(1.53, s * 0.98, 2.72), Vector3(1.53, s * 0.08, 2.72), Vector3(1, 0, 0.12))
		L.glass(pt, T, Vector3(0.75, s * 1.152, 2.15), Vector3(1.45, s * 1.152, 2.15), Vector3(1.4, s * 1.1, 2.72), Vector3(0.75, s * 1.1, 2.72), sn)
		M.dline(pt, T, Vector3(0.62, s * 1.155, 1.25), Vector3(0.62, s * 1.155, 2.8), X_TAN_D, sn)
		L.bx(pt, T, 1.56, 1.66, s * 1.38 - 0.05, s * 1.38 + 0.05, 2.3, 2.58, L.rp(X_BLK))    # mirrors
		L.rod(pt, T, Vector3(1.5, s * 1.12, 2.4), Vector3(1.62, s * 1.38, 2.45), 0.025, L.rp(X_BLK), 3)
	M.dpoly(pt, T, [Vector3(0.64, 1.156, 1.25), Vector3(1.5, 1.156, 1.25), Vector3(1.5, 1.156, 2.12), Vector3(0.64, 1.156, 2.12)], X_PRIMER, Vector3(0, 1, 0))   # primer door
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(0.8, s * 1.158, 1.45), Vector3(1.4, s * 1.158, 1.45), Vector3(1.4, s * 1.158, 1.88), Vector3(0.8, s * 1.158, 1.88)], TEAMG, Vector3(0, s, 0), true)
	M.dline(pt, T, Vector3(1.59, 0.3, 2.2), Vector3(1.54, 0.75, 2.65), Color8(170, 200, 210), Vector3(1, 0, 0.12))   # cracked screen
	L.rod(pt, T, Vector3(0.22, 0.95, 1.4), Vector3(0.22, 0.95, 2.95), 0.06, L.rp(X_BLK), 5)   # stack
	# cab guard with the chainsaw and the tarp roll
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 0.02, 0.16, s * 1.12 - 0.07, s * 1.12 + 0.07, 1.2, 3.15, L.rp(STEEL_D))
	L.bx(pt, T, 0.02, 0.16, -1.2, 1.2, 3.0, 3.15, L.rp(STEEL_D))
	for i in 7:
		M.dline(pt, T, Vector3(0.17, -0.9 + i * 0.3, 2.87), Vector3(0.17, -0.9 + i * 0.3, 3.0), STEEL_D)
	L.cylr(pt, T, 0.1, 3.3, -0.95, 0.15, 0.15, L.rp(TARP), 8)
	L.bx(pt, T, -0.05, 0.25, 0.4, 0.75, 3.15, 3.35, L.rp(ORANGE))
	L.beam(pt, T, Vector3(0.1, 0.75, 3.25), Vector3(0.1, 1.3, 3.25), 0.07, 0.02, L.rp(STEEL))
	# crane base, outriggers, pillar and the operator's seat on top
	L.bx(pt, T, -0.78, -0.05, -1.2, 1.2, 1.2, 1.5, rd)
	var legs := pose == "cut" or pose == "load"
	for s: float in [-1.0, 1.0]:
		var ln := 0.55 if legs else 0.0
		L.bx(pt, T, -0.55, -0.28, s * (1.2 + ln) - 0.12, s * (1.2 + ln) + 0.12, 1.25, 1.45, L.rp(HAZ.darkened(0.2)))
		L.bx(pt, T, -0.5, -0.33, s * (1.2 + ln) - 0.08, s * (1.2 + ln) + 0.08, 0.05 if legs else 0.9, 1.3, L.rp(STEEL_D))
	L.cylz(pt, T, -0.4, 0.0, 1.5, 2.95, 0.22, rd, 8)
	var sl := PI
	var K := Vector3(1.0, 0.0, 1.0)
	var W := Vector3(3.2, 0.0, 0.85)
	match pose:
		"cut":
			sl = PI * 0.5
			K = Vector3(1.8, 0.0, 1.6)
			W = Vector3(4.8, 0.0, 0.2)
		"load":
			sl = PI * 0.8
			K = Vector3(1.5, 0.0, 1.5)
			W = Vector3(2.9, 0.0, 1.0)
	var Tc := M.sub(T, Vector3(-0.4, 0.0, 2.95), sl)
	var st := M.part(S, 2)
	L.bx(st, Tc, -0.35, 0.05, 0.25, 0.7, 0.0, 0.35, L.rp(X_BLK))                             # seat
	L.bx(st, Tc, -0.4, -0.3, 0.25, 0.7, 0.35, 0.8, L.rp(X_BLK))
	L.bx(st, Tc, 0.0, 0.28, 0.3, 0.72, 0.1, 0.55, L.rp(OCHRE.darkened(0.15)))                # control box
	for i in 3:
		M.dline(st, Tc, Vector3(0.12 + i * 0.06, 0.5, 0.55), Vector3(0.14 + i * 0.06, 0.5, 0.8), DARK)
	crane(S, Tc, K, W, X_TAN, X_TAN_D, 0.26)
	var Tg := M.sub(Tc, W, 0.0)
	grapple_saw(M.part(S, 2), Tg, pose != "haul" and pose != "empty", _f(a, "saw", 1.0 if pose == "cut" else 0.0))
	if pose == "cut":
		var tb := Vector3(W.x + 0.0, 0.0, -2.95)
		var lp := M.part(S, 1)
		wood_log(lp, Tc, tb, tb + Vector3(0, 0, 2.55), 0.24, 0.22)
		L.cylz(lp, Tc, tb.x, tb.y, tb.z + 2.55, tb.z + 2.57, 0.21, L.rp(SAP), 8, {"edge": false, "cap_t": 3})
		var cut := M.part(S, 2)
		wood_log(cut, Tg, Vector3(0, 0, -0.55), Vector3(0, 0, 3.2), 0.22, 0.12)
		for k in 3:
			L.cylz(cut, Tg, 0.0, 0.0, 1.4 + k * 0.6, 2.2 + k * 0.6, 1.0 - k * 0.22, L.rp(NEEDLE if k % 2 == 0 else NEEDLE_D), 8, {"edge": false}, 0.05)
		for i in 7:
			var t := float(i) / 6.0
			M.dpx(cut, Tc, Vector3(W.x + 0.4 + t * 0.7, 0.5 + t * 0.5, -0.6 + 0.2 * sin(t * 3.0)), DUST)
	elif pose == "load":
		wood_log(M.part(S, 2), M.sub(Tg, Vector3.ZERO, 0.4, -PI * 0.5), Vector3(0, 0, -0.7 - 2.2), Vector3(0, 0, -0.7 + 2.2), 0.21, 0.18)
	# bunks, stakes, load
	for fb: float in [-0.9, -1.9, -2.9, -3.62]:
		L.bx(pt, T, fb - 0.08, fb + 0.08, -1.25, 1.25, 1.2, 1.42, L.rp(X_BLK))
		for s: float in [-1.0, 1.0]:
			L.beam(pt, T, Vector3(fb, s * 1.16, 1.35), Vector3(fb, s * 1.26, 3.0), 0.11, 0.11, L.rp(STEEL_D))
	L.cylz(pt, T, -0.15, -0.88, 0.55, 1.18, 0.28, L.rp(Color8(60, 84, 70)), 8)               # fuel drum
	for i in 2:
		L.bx(pt, T, -1.6 + i * 0.35, -1.32 + i * 0.35, 1.0, 1.18, 0.55, 1.0, L.rp(Color8(84, 96, 60)))   # jerry cans
	L.cylr(pt, T, -2.1, 0.75, 1.0, 1.25, 0.5, L.rp(RUBBER), 12)                              # spare wheel
	L.bx(pt, T, -3.8, -3.65, -1.0, 1.0, 0.85, 1.1, L.rp(STEEL_D))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(-3.81, s * 0.85, 1.0), RED, Vector3(-1, 0, 0))
	var load := _f(a, "load", 1.0 if pose == "haul" else (0.4 if pose == "load" else (0.25 if pose == "cut" else 0.0)))
	log_pile(M.part(S, 1), T, Vector3(-2.55, 0.0, 1.42), Vector3(1, 0, 0), 4.3, 2.2, 6, int(round(load * 15.0)), 0.18, 7)


## Grapple saw on its rotator, origin at the boom tip: two curved jaws that close round a trunk (held along local z
## through the origin's foot) and a chainsaw bar in a housing under them that swings out to cut (saw 0..1).
static func grapple_saw(pt: Dictionary, T: Dictionary, shut: bool, saw: float) -> void:
	L.rod(pt, T, Vector3.ZERO, Vector3(0, 0, -0.22), 0.05, L.rp(DARK), 4)
	L.cylz(pt, T, 0.0, 0.0, -0.36, -0.22, 0.11, L.rp(DARK), 8)
	L.bx(pt, T, -0.22, 0.22, -0.2, 0.2, -0.62, -0.36, L.rp(RED.darkened(0.35)))
	for s: float in [-1.0, 1.0]:
		var q: Array = [Vector3(0.1, s * 0.18, -0.55), Vector3(0.3, s * 0.5, -0.7), Vector3(0.38, s * 0.42, -1.05), Vector3(0.3, s * 0.12, -1.2)]
		if not shut:
			q = [Vector3(0.1, s * 0.18, -0.55), Vector3(0.25, s * 0.62, -0.65), Vector3(0.3, s * 0.82, -0.98), Vector3(0.25, s * 0.72, -1.2)]
		for i in 3:
			L.rod(pt, T, q[i], q[i + 1], 0.055, L.rp(STEEL_D), 4)
	L.bx(pt, T, -0.25, 0.05, -0.25, 0.25, -1.42, -1.25, L.rp(X_BLK))
	var ang := lerpf(-1.5, 0.45, saw)
	var b0 := Vector3(-0.1, -0.22, -1.34)
	L.beam(pt, T, b0, b0 + Vector3(cos(ang), sin(ang), 0) * 0.72, 0.11, 0.03, L.rp(STEEL))


## Cutters Camp (Shadow Coalition wood building, 3 x 3 tiles = 12 m). A bush sawmill: a chainsaw mill (a chainsaw on
## a rail frame, as Alaskan-type mills) on a log on trestles, under a patched tarp on rough poles with a camouflage net
## over it; an A-frame gantry with a chain block lifting logs from the pile onto the mill; the log pile on skid logs
## (the log truck unloads onto it with its own crane from its 8.5 m lane); a scrap-sheet shed for fuel and saws; a
## stack of squared props for shoring the Coalition's tunnels; drums and a fire barrel. a: veh, crew (as yard_a);
## veh_k (the parked truck's draw scale, 0.82 on the sheets as in game).
static func camp_x(S: Array, T: Dictionary, a := {}) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -5.85, 5.85, -5.85, 5.85, 0.0, 0.07, L.rp(DIRT), Vector3.ZERO, {"edge": false})
	for r: float in [2.2, 4.4]:                                                              # truck ruts
		M.dline(gr, T, Vector3(-4.6, r, 0.08), Vector3(5.8, r + 0.15, 0.08), DIRT_D, Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-4.6, r + 0.15, 0.08), Vector3(5.8, r + 0.3, 0.08), DIRT_D, Vector3(0, 0, 1))
	for i in 14:                                                                              # bark and chips
		M.dpx(gr, T, Vector3(-5.0 + 7.0 * _h(i), -4.5 + 4.0 * _h(i + 40), 0.08), DUST if i % 2 == 0 else BARK, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	var pole: Array = L.rp(BARK_D)
	# tarp shelter on rough poles over the mill, a lean-to (high at the back)
	for e: Array in [[-5.5, -5.6, 3.1], [-0.9, -5.6, 3.1], [-5.5, -2.5, 2.4], [-0.9, -2.5, 2.4]]:
		L.rod(pt, T, Vector3(float(e[0]), float(e[1]), 0.0), Vector3(float(e[0]), float(e[1]), float(e[2])), 0.08, pole, 5)
	var tp := M.part(S, 2)
	var tarp := [Vector3(-5.8, -5.8, 3.12), Vector3(-0.6, -5.8, 3.12), Vector3(-0.6, -2.2, 2.38), Vector3(-5.8, -2.2, 2.38)]
	M.prism(tp, T, tarp, Vector3(0, 0, -0.04), L.rp(TARP))
	M.dpoly(tp, T, [Vector3(-4.2, -4.6, 2.9), Vector3(-2.8, -4.6, 2.9), Vector3(-2.8, -3.4, 2.65), Vector3(-4.2, -3.4, 2.65)], TARP_B, Vector3(0, 0.2, 1))
	M.dpoly(tp, T, [Vector3(-1.7, -3.2, 2.62), Vector3(-0.8, -3.2, 2.62), Vector3(-0.8, -2.4, 2.45), Vector3(-1.7, -2.4, 2.45)], Color8(120, 96, 62), Vector3(0, 0.2, 1))
	for i in 9:                                                                              # camouflage net over it
		var f := -5.7 + i * 0.62
		M.dline(tp, T, Vector3(f, -5.8, 3.2), Vector3(f + 0.3, -2.2, 2.46), Color8(50, 58, 40), Vector3(0, 0.2, 1))
	for i in 7:
		var r := -5.6 + i * 0.55
		var z := lerpf(3.2, 2.46, (r + 5.8) / 3.6)
		M.dline(tp, T, Vector3(-5.8, r, z), Vector3(-0.6, r, z), Color8(50, 58, 40), Vector3(0, 0.2, 1))
	for i in 18:
		M.dpx(tp, T, Vector3(-5.6 + 4.8 * _h(i + 70), -5.6 + 3.2 * _h(i + 90), 3.25 - 0.2 * _h(i + 70) * 3.0), Color8(84, 96, 58) if i % 2 == 0 else Color8(110, 98, 66))
	# the chainsaw mill: log on two trestles, rail frame and saw across it, planks beside
	for f: float in [-4.6, -1.8]:
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(f + s * 0.25, -3.9 - 0.35, 0.0), Vector3(f, -3.9, 0.8), 0.05, pole, 4)
			L.rod(pt, T, Vector3(f + s * 0.25, -3.9 + 0.35, 0.0), Vector3(f, -3.9, 0.8), 0.05, pole, 4)
		L.bx(pt, T, f - 0.06, f + 0.06, -4.3, -3.5, 0.75, 0.85, pole)
	wood_log(pt, T, Vector3(-5.2, -3.9, 1.2), Vector3(-1.2, -3.9, 1.2), 0.36, 0.33)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -5.0, -1.4, -3.9 + s * 0.42 - 0.03, -3.9 + s * 0.42 + 0.03, 1.55, 1.6, L.rp(STEEL))   # mill rails
	L.bx(pt, T, -3.2, -3.0, -4.55, -3.25, 1.45, 1.58, L.rp(STEEL_D))                          # saw bar carriage
	L.bx(pt, T, -3.3, -2.95, -3.25, -2.95, 1.45, 1.75, L.rp(ORANGE))                          # chainsaw
	for i in 5:
		M.dpx(pt, T, Vector3(-3.1 + 0.15 * i, -4.6 - 0.1 * i, 1.3 - 0.15 * i), DUST)
	for k in 4:
		L.bx(pt, T, -5.0, -1.6, -2.4 + 0.0, -1.8, 0.07 + k * 0.07, 0.13 + k * 0.07, L.rp(SAWN))   # planks
	# A-frame gantry with the chain block over the loading spot
	var gt := M.part(S, 2)
	for f: float in [-5.2, -1.4]:
		for s: float in [-1.0, 1.0]:
			L.rod(gt, T, Vector3(f, -1.6 + s * 1.25, 0.0), Vector3(f, -1.6, 3.5), 0.07, L.rp(X_RUST), 5)
		L.rod(gt, T, Vector3(f, -2.4, 1.2), Vector3(f, -0.8, 1.2), 0.04, L.rp(X_RUST), 4)
	L.bx(gt, T, -5.4, -1.2, -1.7, -1.5, 3.4, 3.62, L.rp(X_RUST))                             # beam
	L.bx(gt, T, -3.45, -3.05, -1.75, -1.45, 3.05, 3.4, L.rp(HAZ.darkened(0.2)))              # chain block trolley
	M.dline(gt, T, Vector3(-3.25, -1.6, 3.05), Vector3(-3.25, -1.6, 1.62), Color8(60, 58, 52))
	M.dline(gt, T, Vector3(-3.2, -1.6, 3.05), Vector3(-3.2, -1.6, 1.62), Color8(60, 58, 52))
	wood_log(gt, T, Vector3(-5.0, -1.6, 1.35), Vector3(-1.5, -1.6, 1.35), 0.26, 0.24)
	# log pile on two skid logs
	for f: float in [-4.4, -2.2]:
		wood_log(pt, T, Vector3(f, -0.6, 0.18), Vector3(f, 1.9, 0.18), 0.17)
	log_pile(M.part(S, 1), T, Vector3(-3.3, 0.65, 0.35), Vector3(1, 0, 0), 4.2, 2.5, 5, 11, 0.21, 21)
	# scrap-sheet shed
	var sd := M.part(S, 1)
	var cp: Array = L.rp(CORR)
	L.bx(sd, T, 1.0, 5.6, -5.7, -5.5, 0.07, 2.4, cp)
	L.bx(sd, T, 5.4, 5.6, -5.7, -3.0, 0.07, 2.0, L.rp(X_RUST))
	L.bx(sd, T, 1.0, 1.2, -5.7, -3.0, 0.07, 2.0, L.rp(Color8(100, 104, 96)))
	M.prism(sd, T, [Vector3(0.8, -5.8, 2.45), Vector3(5.8, -5.8, 2.45), Vector3(5.8, -2.8, 2.0), Vector3(0.8, -2.8, 2.0)], Vector3(0, 0, -0.05), L.rp(Color8(112, 110, 100)))
	for i in 8:
		var f := 1.0 + i * 0.62
		M.dline(sd, T, Vector3(f, -5.8, 2.5), Vector3(f, -2.8, 2.05), Color8(90, 84, 76), Vector3(0, 0.15, 1))
	M.dpoly(sd, T, [Vector3(3.0, -2.82, 2.02), Vector3(4.6, -2.82, 2.02), Vector3(4.6, -2.82, 2.05), Vector3(3.0, -2.82, 2.05)], X_RUST, Vector3(0, 1, 0))
	for i in 3:
		L.cylz(sd, T, 2.0 + i * 0.65, -4.9, 0.07, 0.95, 0.29, L.rp(Color8(60, 84, 70) if i != 1 else X_RUST), 8)
	L.bx(sd, T, 4.2, 5.2, -5.2, -4.2, 0.07, 0.4, L.rp(ORANGE))                               # saw crate
	# tunnel props (squared timbers) and drums, fire barrel
	for k in 4:
		for i in 4:
			L.bx(pt, T, 2.6, 5.2, -2.3 + i * 0.36, -2.0 + i * 0.36, 0.07 + k * 0.3, 0.35 + k * 0.3, L.rp(SAWN.darkened(0.08 * float(k % 2))))
	L.cylz(pt, T, 0.4, -1.4, 0.07, 0.95, 0.3, L.rp(X_RUST), 8)
	for i in 4:
		M.dpx(pt, T, Vector3(0.4, -1.4, 1.1 + i * 0.3), Color8(255, 170, 70) if i == 0 else Color8(96, 92, 86))
	L.rod(pt, T, Vector3(5.5, 0.4, 0.0), Vector3(5.5, 0.4, 3.6), 0.04, pole, 3)            # rag flag
	M.dpoly(pt, T, [Vector3(5.5, 0.4, 3.6), Vector3(5.5, 1.4, 3.4), Vector3(5.5, 1.3, 2.9), Vector3(5.5, 0.4, 3.0)], TEAMG, Vector3.ZERO, true)
	if bool(a.get("veh", false)):
		var S2: Array = []
		log_truck(S2, M.sub(T, Vector3(0.6, 3.35, 0.07), 0.0), {"pose": "haul"})
		scale_about(S2, M.wm(T, Vector3(0.6, 3.35, 0.07)), _f(a, "veh_k", 1.0))
		S.append_array(S2)
	if bool(a.get("crew", false)):                                                          # the 2 assigned workers
		worker(S, T, Vector3(-0.2, -3.2, 0.07), PI * 0.9, "x", "saw")                       # yard worker at the mill
		worker(S, T, Vector3(-0.8, -2.1, 0.07), PI, "x")                                    # driver, parked, on the chain block
