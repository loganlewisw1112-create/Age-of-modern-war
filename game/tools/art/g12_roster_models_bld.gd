extends RefCounted
## G12 ART-02: design models for the 21 buildings of assets/art/shared_roster.json that borrow another building's
## sprite today. Metre-scale models (4 m per tile: a size-2 footprint is 8 x 8 m, size 3 is 12 x 12 m) centred on the
## footprint; +f is the front (lower right of the screen), +r the right side (lower left). One builder per definition,
## each with its own outline. Design proposals for the owner's review: nothing here is wired into the game.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const CONC := Color8(150, 146, 136)
const CONC_D := Color8(112, 110, 104)
const CGH := Color8(100, 108, 98)
const CGD := Color8(72, 78, 76)
const ROOF := Color8(70, 74, 78)
const SLATE := Color8(72, 80, 94)
const STONE := Color8(140, 134, 120)
const EARTH := Color8(88, 98, 64)
const ASPH := Color8(64, 66, 66)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(40, 42, 44)
const HOLE := Color8(24, 26, 26)
const OCHRE := Color8(168, 138, 70)
const WOOD := Color8(132, 104, 70)
const PALE := Color8(176, 176, 160)
const WHITE := Color8(226, 226, 216)
const RED := Color8(196, 52, 48)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const LENS := Color8(120, 214, 176)
const CYAN := Color8(120, 220, 255)
const GLASS := Color8(70, 120, 140)
const HAZ := Color8(214, 168, 58)
const TEAMG := Color8(152, 152, 152)

## [definition id, label, borrowed-from label, footprint size in tiles]
const LIST := [
	["a_understrike_entrance", "UNDERSTRIKE ENTRANCE", "WAS: MOTOR POOL", 3], ["a_cg_garage", "COUNTER-GHOST GARAGE", "WAS: MOTOR POOL", 3],
	["a_cg_command", "CG COMMAND", "WAS: RESEARCH STATION", 2], ["a_cg_workshop", "CG WORKSHOP", "WAS: EXO GARAGE", 2],
	["a_cg_suit_cage", "SUIT CAGE", "WAS: EXO GARAGE", 2], ["a_cg_cage_dock", "CAGE DOCK", "WAS: EXO GARAGE", 2],
	["a_cg_bulwark_apc_shed", "BULWARK APC SHED", "WAS: CN GARAGE PROP", 3], ["a_cg_ward_coach_house", "WARD COACH HOUSE", "WAS: REPAIR BAY", 3],
	["a_cg_ghost_runner_bay", "GHOST-RUNNER BAY", "WAS: LIGHT HANGAR", 2], ["a_cg_mule_stall", "MULE STALL", "WAS: HEAVY HANGAR", 2],
	["a_cg_ugv_nest", "UGV NEST", "WAS: DRONE CC", 2],
	["a_cg_drone_cage", "DRONE CAGE", "WAS: DRONE CC", 2], ["a_cg_kennel_annex", "KENNEL + SENSOR ANNEX", "WAS: DEPOT", 2],
	["a_cg_seismic_bay", "SEISMIC BAY", "WAS: ATGM BUNKER", 2], ["a_cg_cap_strip", "CAP STRIP", "WAS: FORWARD STRIP", 3],
	["a_cg_insert_vtol_pad", "INSERT VTOL PAD", "WAS: FORWARD STRIP", 3], ["a_cg_shade_dart_pad", "SHADE DART PAD", "WAS: AIRFIELD", 2],
	["a_cg_watch_helipad", "WATCH HELIPAD", "WAS: HELIPAD", 2], ["a_cg_medevac_helipad", "MEDEVAC HELIPAD", "WAS: FORWARD HELIPAD", 2],
	["a_g71_searchlight", "SEARCHLIGHT TOWER", "WAS: GUARD TOWER", 1], ["a_g71_shield_dome", "ENERGY SHIELD DOME", "WAS: FOB", 3]]


static func build(id: String, S: Array, T: Dictionary) -> void:
	match id:
		"a_understrike_entrance": entrance(S, T)
		"a_cg_garage": garage(S, T)
		"a_cg_command": command(S, T)
		"a_cg_workshop": workshop(S, T)
		"a_cg_suit_cage": suit_cage(S, T)
		"a_cg_cage_dock": cage_dock(S, T)
		"a_cg_bulwark_apc_shed": apc_shed(S, T)
		"a_cg_ward_coach_house": coach_house(S, T)
		"a_cg_ghost_runner_bay": runner_bay(S, T)
		"a_cg_mule_stall": mule_stall(S, T)
		"a_cg_ugv_nest": ugv_nest(S, T)
		"a_cg_drone_cage": drone_cage(S, T)
		"a_cg_kennel_annex": kennel(S, T)
		"a_cg_seismic_bay": seismic_bay(S, T)
		"a_cg_cap_strip": cap_strip(S, T)
		"a_cg_insert_vtol_pad": vtol_pad(S, T)
		"a_cg_shade_dart_pad": dart_pad(S, T)
		"a_cg_watch_helipad": watch_pad(S, T)
		"a_cg_medevac_helipad": medevac_pad(S, T)
		"a_g71_searchlight": searchlight(S, T)
		"a_g71_shield_dome": shield_dome(S, T)


# ------------------------------------------------------------------ helpers
## Ground slab over a size-n footprint.
static func _slab(S: Array, T: Dictionary, n: int, col: Color = CONC_D) -> Dictionary:
	var pt := M.part(S, 0)
	var h := n * 2.0 - 0.15
	L.bx(pt, T, -h, h, -h, h, 0.0, 0.12, L.rp(col), Vector3.ZERO, {"edge": false})
	return pt


## Rectangle on a wall facing +r (plane r) / facing +f (plane f).
static func _wr(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, z0: float, z1: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f0, r + 0.02, z0), Vector3(f1, r + 0.02, z0), Vector3(f1, r + 0.02, z1), Vector3(f0, r + 0.02, z1)], col, Vector3(0, 1, 0), team)


static func _wf(pt: Dictionary, T: Dictionary, f: float, r0: float, r1: float, z0: float, z1: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f + 0.02, r0, z0), Vector3(f + 0.02, r1, z0), Vector3(f + 0.02, r1, z1), Vector3(f + 0.02, r0, z1)], col, Vector3(1, 0, 0), team)


## Rectangle on a flat roof / the ground at height z.
static func _top(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f0, r0, z + 0.02), Vector3(f1, r0, z + 0.02), Vector3(f1, r1, z + 0.02), Vector3(f0, r1, z + 0.02)], col, Vector3(0, 0, 1), team)


static func _disc(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 14) -> void:
	var pts: Array = []
	for i in n:
		pts.append(c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r + Vector3(0, 0, 0.02))
	M.dpoly(pt, T, pts, col, Vector3(0, 0, 1))


## Roller door with slat lines on a +r wall / a +f wall.
static func _door_r(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, z1: float, col: Color = DARK) -> void:
	_wr(pt, T, f0, f1, r, 0.12, z1, col)
	for i in range(1, int(z1 / 0.6)):
		M.dline(pt, T, Vector3(f0, r + 0.04, i * 0.6), Vector3(f1, r + 0.04, i * 0.6), P.mul(col, 1.5), Vector3(0, 1, 0))


static func _door_f(pt: Dictionary, T: Dictionary, f: float, r0: float, r1: float, z1: float, col: Color = DARK) -> void:
	_wf(pt, T, f, r0, r1, 0.12, z1, col)
	for i in range(1, int(z1 / 0.6)):
		M.dline(pt, T, Vector3(f + 0.04, r0, i * 0.6), Vector3(f + 0.04, r1, i * 0.6), P.mul(col, 1.5), Vector3(1, 0, 0))


## Gable roof with its ridge along f.
static func _gable(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, col: Color) -> void:
	var tri := PackedVector2Array([Vector2(r0, z0), Vector2(r1, z0), Vector2((r0 + r1) * 0.5, z1)])
	M.loft(pt, T, [[f0, tri], [f1, tri]], L.rp(col))


## Barrel roof / arched hall with its axis along f: flat bottom at z0, crown at z0 + rise.
static func _arch(pt: Dictionary, T: Dictionary, f0: float, f1: float, rc: float, hw: float, z0: float, rise: float, col: Color, n := 8) -> void:
	var sec := PackedVector2Array()
	for i in n + 1:
		var a := PI * i / n
		sec.append(Vector2(rc + cos(a) * hw, z0 + sin(a) * rise))
	M.loft(pt, T, [[f0, sec], [f1, sec]], L.rp(col))


## Four-legged lattice mast with cross bracing on its two visible sides.
static func _lattice(pt: Dictionary, T: Dictionary, cf: float, cr: float, z0: float, z1: float, hb: float, ht: float, col: Color = STEEL_D) -> void:
	var rp: Array = L.rp(col)
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(cf + sf * hb, cr + sr * hb, z0), Vector3(cf + sf * ht, cr + sr * ht, z1), 0.07, rp, 4)
	var n := maxi(2, int((z1 - z0) / 1.6))
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var h0 := lerpf(hb, ht, t0)
		var h1 := lerpf(hb, ht, t1)
		var za := lerpf(z0, z1, t0)
		var zb := lerpf(z0, z1, t1)
		M.dline(pt, T, Vector3(cf + h0, cr - h0, za), Vector3(cf + h1, cr + h1, zb), rp[2])
		M.dline(pt, T, Vector3(cf + h0, cr + h0, za), Vector3(cf + h1, cr - h1, zb), rp[2])
		M.dline(pt, T, Vector3(cf - h0, cr + h0, za), Vector3(cf + h1, cr + h1, zb), rp[1])
		M.dline(pt, T, Vector3(cf + h0, cr + h0, za), Vector3(cf - h1, cr + h1, zb), rp[1])


static func _lamp(pt: Dictionary, T: Dictionary, f: float, r: float, z: float, col: Color = AMBER) -> void:
	L.rod(pt, T, Vector3(f, r, 0.1), Vector3(f, r, z), 0.05, L.rp(STEEL_D), 3)
	M.dpx(pt, T, Vector3(f, r, z + 0.1), col)
	M.dpx(pt, T, Vector3(f, r, z + 0.2), col)


static func _flag(pt: Dictionary, T: Dictionary, f: float, r: float, z0: float, z1: float) -> void:
	L.rod(pt, T, Vector3(f, r, z0), Vector3(f, r, z1), 0.04, L.rp(STEEL), 3)
	M.dpoly(pt, T, [Vector3(f, r, z1), Vector3(f, r + 1.3, z1 - 0.15), Vector3(f, r + 1.3, z1 - 0.85), Vector3(f, r, z1 - 0.7)], TEAMG, Vector3.ZERO, true)


## H mark in a circle on a pad surface at height z.
static func _hmark(pt: Dictionary, T: Dictionary, cf: float, cr: float, z: float, r: float, col: Color = WHITE) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		M.dline(pt, T, Vector3(cf + cos(a) * r, cr + sin(a) * r, z + 0.03), Vector3(cf + cos(b) * r, cr + sin(b) * r, z + 0.03), col, Vector3(0, 0, 1))
	var k := r * 0.4
	M.dline(pt, T, Vector3(cf - k, cr - k, z + 0.03), Vector3(cf + k, cr - k, z + 0.03), col, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(cf - k, cr + k, z + 0.03), Vector3(cf + k, cr + k, z + 0.03), col, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(cf, cr - k, z + 0.03), Vector3(cf, cr + k, z + 0.03), col, Vector3(0, 0, 1))


# ------------------------------------------------------------------ core buildings
## UNDERSTRIKE entrance: concrete lift portal dug into the ground under a mine headframe with its sheave wheel.
static func entrance(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -5.6, 1.0, -4.6, 4.6, 0.0, 4.4, L.rp(CONC), Vector3(0.0, 2.6, 0.9))         # portal block, back sloped into the earth
	_wf(pt, T, 1.0, -2.6, 2.6, 0.12, 3.5, HOLE)                                             # lift gate
	for i in 7:
		_wf(pt, T, 1.0, -2.6 + i * 0.75, -2.25 + i * 0.75, 3.5, 3.85, HAZ if i % 2 == 0 else DARK)
	for i in 4:
		M.dline(pt, T, Vector3(1.05, -2.6, 0.6 + i * 0.75), Vector3(1.05, 2.6, 0.6 + i * 0.75), Color8(58, 60, 60), Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(1.05, 0.0, 0.12), Vector3(1.05, 0.0, 3.5), Color8(70, 72, 72), Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 1.0, 5.4, s * 3.6 - 0.4, s * 3.6 + 0.4, 0.0, 2.6, L.rp(CONC), Vector3(3.6, 0.0, 0.0))   # wing walls
	var gr := M.part(S, 0)
	_top(gr, T, 1.0, 5.6, -3.2, 3.2, 0.12, ASPH)
	for i in 3:
		M.dline(gr, T, Vector3(2.0 + i * 1.2, -1.0, 0.16), Vector3(2.5 + i * 1.2, 0.0, 0.16), HAZ, Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(2.0 + i * 1.2, 1.0, 0.16), Vector3(2.5 + i * 1.2, 0.0, 0.16), HAZ, Vector3(0, 0, 1))
	var hf := M.part(S, 2)
	var st: Array = L.rp(STEEL_D)
	var top := Vector3(-1.4, 0.0, 12.6)
	for s: float in [-1.0, 1.0]:
		L.beam(hf, T, Vector3(0.4, s * 2.4, 4.0), top + Vector3(0.3, s * 1.0, 0), 0.3, 0.3, st)   # front legs
		L.beam(hf, T, Vector3(-5.0, s * 2.4, 3.2), top + Vector3(-0.3, s * 1.0, 0), 0.3, 0.3, st)   # back stays
		for z: float in [6.4, 9.0]:
			var k := (z - 4.0) / 8.6
			M.dline(hf, T, Vector3(lerpf(0.4, top.x + 0.3, k), s * lerpf(2.4, 1.0, k), z), Vector3(lerpf(-5.0, top.x - 0.3, (z - 3.2) / 9.4),
				s * lerpf(2.4, 1.0, (z - 3.2) / 9.4), z), st[2])
	L.bx(hf, T, top.x - 0.9, top.x + 0.9, -1.2, 1.2, 12.4, 12.75, st)
	L.cylr(hf, T, top.x, 13.6, -0.2, 0.2, 1.5, L.rp(DARK), 14, {"cap_t": 1})                 # sheave wheel
	for i in 6:
		var a := PI * i / 6.0
		M.dline(hf, T, Vector3(top.x - cos(a) * 1.4, 0.22, 13.6 - sin(a) * 1.4), Vector3(top.x + cos(a) * 1.4, 0.22, 13.6 + sin(a) * 1.4),
			Color8(110, 110, 104), Vector3(0, 1, 0))
	M.dline(hf, T, Vector3(top.x + 1.45, 0.0, 13.6), Vector3(0.2, 0.0, 4.3), Color8(28, 28, 28))                 # hoist rope to the shaft
	M.dline(hf, T, Vector3(top.x - 1.45, 0.0, 13.6), Vector3(-4.2, 0.0, 6.0), Color8(28, 28, 28))                # rope to the winder
	var wh := M.part(S, 1)
	L.bx(wh, T, -5.2, -3.4, -1.6, 1.6, 2.6, 6.2, L.rp(CGH), Vector3(0.0, 0.2, 0.1))         # winder house
	_wr(wh, T, -4.9, -3.7, 1.5, 4.6, 5.5, GLASS)
	_top(wh, T, -4.9, -3.7, -1.0, 1.0, 6.2, TEAMG, true)
	for s: float in [-1.0, 1.0]:
		L.cylz(wh, T, -2.2, s * 3.6, 3.4, 5.6, 0.4, L.rp(STEEL), 8)                          # vent stacks
		L.cylz(wh, T, -2.2, s * 3.6, 5.6, 5.9, 0.55, L.rp(DARK), 8)


## Counter-Ghost Garage: sawtooth-roofed hall with three roller doors and a corner watch turret.
static func garage(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -5.5, 5.5, -4.6, 4.6, 0.0, 4.0, L.rp(CGH))
	for i in 3:
		_door_r(pt, T, -4.6 + i * 3.3, -2.0 + i * 3.3, 4.6, 3.1)
		_wr(pt, T, -4.6 + i * 3.3, -2.0 + i * 3.3, 4.6, 3.1, 3.35, HAZ)
	_wf(pt, T, 5.5, -3.8, -2.6, 0.12, 2.3, DARK)
	_wf(pt, T, 5.5, -1.5, 3.8, 2.2, 3.0, GLASS)
	for i in 4:
		var f0 := -5.5 + i * 2.75
		M.prism(pt, T, [Vector3(f0 + 2.75, 4.6, 4.0), Vector3(f0 + 2.75, 4.6, 5.7), Vector3(f0, 4.6, 4.0)], Vector3(0, -9.2, 0), L.rp(ROOF))
		_wf(pt, T, f0 + 2.75, -4.3, 4.3, 4.25, 5.5, GLASS)
	var tw := M.part(S, 2)
	L.bx(tw, T, -5.5, -3.3, -4.6, -2.4, 4.0, 8.4, L.rp(CGD))
	L.bx(tw, T, -5.8, -3.0, -4.9, -2.1, 8.4, 8.75, L.rp(ROOF))
	_wr(tw, T, -5.2, -3.6, -2.4, 7.2, 8.0, GLASS)
	_wf(tw, T, -3.3, -4.3, -2.7, 7.2, 8.0, GLASS)
	_lamp(tw, T, -4.4, -3.5, 10.2)
	_top(tw, T, -5.3, -3.5, -4.4, -2.6, 8.75, TEAMG, true)


## CG Command: two-storey bunker block with slit windows, a lattice comms mast, a radome and the corps flag.
static func command(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.4, 3.4, -3.4, 3.4, 0.0, 3.6, L.rp(CONC), Vector3(0.4, 0.4, 0.4))
	_wr(pt, T, -0.6, 0.6, 3.2, 0.12, 2.2, DARK)
	L.bx(pt, T, -2.3, 2.3, -2.3, 2.3, 3.6, 6.0, L.rp(CONC))
	_wr(pt, T, -1.9, 1.9, 2.3, 4.7, 5.2, GLASS)
	_wf(pt, T, 2.3, -1.9, 1.9, 4.7, 5.2, GLASS)
	L.bx(pt, T, -2.6, 2.6, -2.6, 2.6, 6.0, 6.3, L.rp(CONC_D))
	_top(pt, T, -0.6, 1.0, -2.2, -0.8, 6.3, TEAMG, true)
	var rf := M.part(S, 2)
	_lattice(rf, T, -1.6, -1.6, 6.3, 13.0, 0.6, 0.25)
	for z: float in [10.6, 11.8]:
		L.rod(rf, T, Vector3(-1.6, -1.6, z), Vector3(-0.6, -1.0, z + 0.3), 0.04, L.rp(STEEL), 3)
		L.cylz(rf, T, -0.6, -1.0, z + 0.1, z + 0.5, 0.2, L.rp(PALE), 6)
	M.dpx(rf, T, Vector3(-1.6, -1.6, 13.2), RED)
	L.cylz(rf, T, 1.3, 1.3, 6.3, 7.0, 0.95, L.rp(WHITE), 10)                                # radome
	L.cylz(rf, T, 1.3, 1.3, 7.0, 7.7, 0.95, L.rp(WHITE), 10, {}, 0.35)
	_flag(rf, T, 2.0, -2.0, 6.3, 9.4)


## CG Workshop: barrel-vault shop with a tall flue, a roof jib crane and a gas tank on saddles.
static func workshop(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.5, 3.5, -3.5, 1.4, 0.0, 3.0, L.rp(CGH))
	_arch(pt, T, -3.5, 3.5, -1.05, 2.45, 3.0, 1.9, ROOF)
	_door_f(pt, T, 3.5, -2.6, 0.4, 2.7)
	_wf(pt, T, 3.5, -1.6, -0.5, 3.4, 4.2, GLASS)
	_wr(pt, T, -2.8, -1.2, 1.4, 1.6, 2.4, GLASS)
	_wr(pt, T, 0.2, 1.8, 1.4, 1.6, 2.4, GLASS)
	_top(pt, T, -0.6, 0.6, -1.5, -0.6, 4.9, TEAMG, true)
	var ex := M.part(S, 2)
	L.cylz(ex, T, -2.4, -2.6, 3.0, 8.6, 0.42, L.rp(STEEL_D), 8)                             # flue
	L.cylz(ex, T, -2.4, -2.6, 8.6, 8.9, 0.6, L.rp(DARK), 8)
	L.cylz(ex, T, -2.4, -2.6, 6.2, 6.5, 0.5, L.rp(HAZ), 8)
	L.rod(ex, T, Vector3(2.6, 0.9, 3.0), Vector3(2.6, 0.9, 6.8), 0.1, L.rp(OCHRE), 4)       # jib crane
	L.beam(ex, T, Vector3(2.6, 0.9, 6.8), Vector3(2.6, 3.9, 6.8), 0.2, 0.25, L.rp(OCHRE))
	L.rod(ex, T, Vector3(2.6, 0.9, 6.0), Vector3(2.6, 2.6, 6.75), 0.04, L.rp(STEEL), 3)
	M.dline(ex, T, Vector3(2.6, 3.6, 6.7), Vector3(2.6, 3.6, 3.2), Color8(28, 28, 28))
	M.dpx(ex, T, Vector3(2.6, 3.6, 3.1), HAZ)
	var tk := M.part(S, 1)
	L.cylf(tk, T, -3.0, 0.6, 0.75, 1.0, L.rp(PALE), 10, {}, -1.0, 2.6)                      # gas tank
	for f: float in [-2.3, -0.1]:
		L.bx(tk, T, f - 0.15, f + 0.15, 2.0, 3.2, 0.12, 0.5, L.rp(CONC_D))


## Suit Cage: a strongroom with a round vault door, and a barred upper floor where locked suits hang in view.
static func suit_cage(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.3, 3.3, -3.3, 3.3, 0.0, 3.4, L.rp(CONC_D), Vector3(0.15, 0.15, 0.15))
	var rim: Array = []
	var hub: Array = []
	for i in 14:
		var a := TAU * i / 14.0
		rim.append(Vector3(cos(a) * 1.35, 3.2, 1.6 + sin(a) * 1.35))
		hub.append(Vector3(cos(a) * 1.05, 3.24, 1.6 + sin(a) * 1.05))
	M.dpoly(pt, T, rim, DARK, Vector3(0, 1, 0))
	M.dpoly(pt, T, hub, STEEL, Vector3(0, 1, 0))
	for i in 3:
		var a := PI * i / 3.0
		M.dline(pt, T, Vector3(-cos(a) * 0.7, 3.28, 1.6 - sin(a) * 0.7), Vector3(cos(a) * 0.7, 3.28, 1.6 + sin(a) * 0.7), DARK, Vector3(0, 1, 0))
	_wf(pt, T, 3.2, -2.4, 2.4, 2.5, 2.8, HAZ)
	var su := M.part(S, 2)
	for i in 3:
		var f := -1.8 + i * 1.8
		L.bx(su, T, f - 0.3, f + 0.3, -0.4, 0.4, 4.3, 5.2, L.rp(PALE))                       # suits on their hooks
		L.bx(su, T, f - 0.15, f + 0.15, -0.18, 0.18, 5.2, 5.5, L.rp(PALE))
		L.bx(su, T, f - 0.2, f + 0.2, -0.3, 0.3, 3.5, 4.3, L.rp(Color8(150, 150, 136)))
		M.dpx(su, T, Vector3(f + 0.17, 0.0, 5.35), AMBER)
	var cg := M.part(S, 2)
	var br: Array = L.rp(STEEL_D)
	for i in 7:
		var k := -3.0 + i * 1.0
		for s: float in [-3.0, 3.0]:
			L.rod(cg, T, Vector3(k, s, 3.4), Vector3(k, s, 6.2), 0.1, br, 4)
			L.rod(cg, T, Vector3(s, k, 3.4), Vector3(s, k, 6.2), 0.1, br, 4)
	L.bx(cg, T, -3.2, 3.2, -3.2, 3.2, 6.2, 6.45, L.rp(CGD))
	_top(cg, T, -1.0, 1.0, -0.8, 0.8, 6.45, TEAMG, true)
	L.beam(cg, T, Vector3(-3.2, 0.0, 6.7), Vector3(4.6, 0.0, 6.7), 0.25, 0.3, L.rp(OCHRE))   # hoist rail
	M.dline(cg, T, Vector3(4.3, 0.0, 6.6), Vector3(4.3, 0.0, 4.2), Color8(28, 28, 28))


## Cage Dock: raised loading dock under a portal crane; a suit cage hangs from the hoist over the truck lane.
static func cage_dock(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	_top(gr, T, -3.6, 3.6, 0.8, 3.6, 0.12, ASPH)
	for f: float in [-2.8, 2.8]:
		M.dline(gr, T, Vector3(f, 1.0, 0.16), Vector3(f, 3.4, 0.16), HAZ, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.6, 3.6, -3.6, 0.6, 0.0, 1.3, L.rp(CONC))
	for i in 9:
		_wr(pt, T, -3.6 + i * 0.8, -3.2 + i * 0.8, 0.6, 0.95, 1.3, HAZ if i % 2 == 0 else DARK)
	L.bx(pt, T, -3.3, -1.2, -3.4, -1.6, 1.3, 3.6, L.rp(CGH))                                # dock office
	_wr(pt, T, -2.9, -1.6, -1.6, 2.3, 3.1, GLASS)
	_top(pt, T, -2.9, -1.6, -3.0, -2.0, 3.6, TEAMG, true)
	var cr := M.part(S, 2)
	var st: Array = L.rp(OCHRE)
	for f: float in [-3.0, 3.0]:
		L.beam(cr, T, Vector3(f, -2.6, 1.3), Vector3(f, -2.6, 7.0), 0.3, 0.3, st)
		L.beam(cr, T, Vector3(f, 3.3, 0.1), Vector3(f, 3.3, 7.0), 0.3, 0.3, st)
		L.beam(cr, T, Vector3(f, -2.9, 7.15), Vector3(f, 3.6, 7.15), 0.34, 0.34, st)
	L.beam(cr, T, Vector3(-3.2, 1.9, 7.5), Vector3(3.2, 1.9, 7.5), 0.4, 0.4, L.rp(STEEL_D))  # bridge girder
	L.bx(cr, T, -0.5, 0.5, 1.5, 2.3, 6.9, 7.3, L.rp(DARK))                                  # trolley
	M.dline(cr, T, Vector3(0.0, 1.9, 6.9), Vector3(0.0, 1.9, 4.9), Color8(28, 28, 28))
	var cg := M.part(S, 2)
	var br: Array = L.rp(STEEL_D)
	for sf: float in [-0.8, 0.8]:
		for sr: float in [1.1, 2.7]:
			L.rod(cg, T, Vector3(sf, sr, 2.5), Vector3(sf, sr, 4.9), 0.06, br, 4)
	for sr: float in [1.1, 2.7]:
		L.rod(cg, T, Vector3(0.0, sr, 2.5), Vector3(0.0, sr, 4.9), 0.05, br, 4)
	L.bx(cg, T, -0.9, 0.9, 1.0, 2.8, 4.9, 5.05, L.rp(CGD))
	L.bx(cg, T, -0.9, 0.9, 1.0, 2.8, 2.4, 2.55, L.rp(CGD))
	L.bx(cg, T, -0.25, 0.25, 1.6, 2.2, 2.55, 4.2, L.rp(PALE))


## Bulwark APC Shed: arched drive-in shelter between two thick sloped blast walls.
static func apc_shed(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	_arch(pt, T, -5.2, 4.6, 0.0, 3.6, 0.0, 4.8, CGH, 10)
	var mouth: Array = []
	for i in 9:
		var a := PI * i / 8.0
		mouth.append(Vector3(4.62, cos(a) * 2.8, 0.12 + sin(a) * 3.7))
	M.dpoly(pt, T, mouth, HOLE, Vector3(1, 0, 0))
	for i in 4:
		L.ring(pt, T, -4.0 + i * 2.4, 0.0, 0.0, CGD, 2)
		for k in 8:
			var a := PI * k / 8.0
			var b := PI * (k + 1) / 8.0
			M.dline(pt, T, Vector3(-4.0 + i * 2.4, cos(a) * 3.63, sin(a) * 4.84), Vector3(-4.0 + i * 2.4, cos(b) * 3.63, sin(b) * 4.84), CGD,
				Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)))
	_top(pt, T, -1.0, 1.0, -0.6, 0.6, 4.75, TEAMG, true)
	for s: float in [-1.0, 1.0]:
		var bw := M.part(S, 1)
		L.bx(bw, T, -5.6, 5.6, s * 4.9 - 0.8, s * 4.9 + 0.8, 0.0, 3.0, L.rp(CONC), Vector3(0.8, 0.8, 0.45))   # blast wall
		for i in 6:
			_top(bw, T, -4.6 + i * 1.6, -3.9 + i * 1.6, s * 4.9 - 0.3, s * 4.9 + 0.3, 3.0, HAZ if i % 2 == 0 else DARK)
	var vt := M.part(S, 2)
	L.cylz(vt, T, -3.0, 0.0, 4.6, 5.6, 0.45, L.rp(STEEL_D), 8)
	L.cylz(vt, T, -3.0, 0.0, 5.6, 5.85, 0.65, L.rp(DARK), 8)


## Ward Coach House: stone two-bay coach house with a hipped roof, a pillared porch for the car and a guard booth.
static func coach_house(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -5.4, 2.4, -4.6, 4.6, 0.0, 3.6, L.rp(STONE))
	L.bx(pt, T, -5.7, 2.7, -4.9, 4.9, 3.6, 6.3, L.rp(SLATE), Vector3(2.6, 2.6, 3.6))        # hipped roof
	for s: float in [-1.0, 1.0]:
		var c := s * 2.1
		_wf(pt, T, 2.4, c - 1.5, c + 1.5, 0.12, 2.8, DARK)
		for i in 3:
			M.dline(pt, T, Vector3(2.45, c - 1.5, 0.8 + i * 0.7), Vector3(2.45, c + 1.5, 0.8 + i * 0.7), Color8(64, 60, 56), Vector3(1, 0, 0))
	_wr(pt, T, -4.2, -3.0, 4.6, 1.5, 2.5, GLASS)
	_wr(pt, T, -1.2, 0.0, 4.6, 1.5, 2.5, GLASS)
	var pc := M.part(S, 2)
	L.bx(pc, T, 2.4, 5.7, -2.9, 2.9, 3.0, 3.4, L.rp(SLATE))                                 # porch roof
	for s: float in [-1.0, 1.0]:
		L.cylz(pc, T, 5.3, s * 2.5, 0.1, 3.0, 0.3, L.rp(STONE), 8)
	_top(pc, T, 3.2, 4.9, -1.2, 1.2, 3.4, TEAMG, true)
	M.dpx(pc, T, Vector3(5.72, 0.0, 3.1), HOT)
	var gb := M.part(S, 1)
	L.bx(gb, T, 4.3, 5.6, 3.5, 4.8, 0.0, 2.3, L.rp(CGH))                                    # guard booth
	L.bx(gb, T, 4.1, 5.8, 3.3, 5.0, 2.3, 2.55, L.rp(SLATE))
	_wr(gb, T, 4.5, 5.4, 4.8, 1.2, 2.0, GLASS)
	_wf(gb, T, 5.6, 3.7, 4.6, 1.2, 2.0, GLASS)
	L.beam(gb, T, Vector3(5.7, 3.3, 1.0), Vector3(5.7, -0.5, 1.6), 0.1, 0.1, L.rp(WHITE))   # barrier arm


## Ghost-Runner Bay: open carport under a single-pitch canopy, with a fuel bowser tank and a tyre stack.
static func runner_bay(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	for f: float in [-1.2, 1.2]:
		M.dline(gr, T, Vector3(f, -2.6, 0.16), Vector3(f, 3.4, 0.16), WHITE, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.6, 3.6, -3.6, -3.3, 0.0, 3.0, L.rp(CGD))                                 # back wall
	for f: float in [-3.4, 0.0, 3.4]:
		L.rod(pt, T, Vector3(f, 3.2, 0.1), Vector3(f, 3.2, 4.3), 0.1, L.rp(STEEL_D), 4)
	L.beam(pt, T, Vector3(0.0, -3.7, 3.05), Vector3(0.0, 3.7, 4.5), 7.6, 0.2, L.rp(ROOF))   # canopy
	_top(pt, T, -1.0, 1.0, -0.8, 0.8, 3.95, TEAMG, true)
	var kit := M.part(S, 1)
	L.cylf(kit, T, -3.2, -0.9, 0.7, 1.05, L.rp(PALE), 10, {}, -1.0, -2.3)                   # fuel bowser
	for f: float in [-2.8, -1.3]:
		L.bx(kit, T, f - 0.12, f + 0.12, -2.9, -1.7, 0.1, 0.45, L.rp(CONC_D))
	L.ring(kit, T, -2.0, 1.05, 0.7, RED, 12, -2.3)
	L.cylz(kit, T, 2.6, -2.4, 0.1, 1.3, 0.5, L.rp(DARK), 10)                                # tyre stack
	L.bx(kit, T, 0.6, 1.5, -3.2, -2.6, 0.1, 1.5, L.rp(RED))                                 # tool chest
	_lamp(kit, T, 3.4, 3.2, 4.9)


## Mule Stall: steep gabled stable with three open stalls and a swing-out charging arm.
static func mule_stall(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.5, 3.5, -3.5, 1.8, 0.0, 2.8, L.rp(WOOD))
	_gable(pt, T, -3.8, 3.8, -4.0, 2.3, 2.8, 5.9, ROOF)
	for i in 3:
		var f0 := -3.2 + i * 2.2
		_wr(pt, T, f0, f0 + 1.9, 1.8, 0.12, 2.4, HOLE)
		_wr(pt, T, f0, f0 + 1.9, 1.8, 0.12, 1.1, Color8(104, 82, 56))                        # half door
		M.dline(pt, T, Vector3(f0, 1.84, 1.1), Vector3(f0 + 1.9, 1.84, 0.2), Color8(70, 56, 40), Vector3(0, 1, 0))
	_wf(pt, T, 3.8, -1.6, -0.1, 3.6, 4.5, HOLE)                                             # loft hatch
	L.rod(pt, T, Vector3(3.8, -0.85, 5.6), Vector3(4.9, -0.85, 5.6), 0.07, L.rp(STEEL_D), 4)   # hoist beam
	M.dline(pt, T, Vector3(4.8, -0.85, 5.5), Vector3(4.8, -0.85, 4.4), Color8(28, 28, 28))
	var ch := M.part(S, 2)
	L.rod(ch, T, Vector3(-3.2, 3.2, 0.1), Vector3(-3.2, 3.2, 3.6), 0.1, L.rp(OCHRE), 4)     # charging post and arm
	L.beam(ch, T, Vector3(-3.2, 3.2, 3.6), Vector3(-0.6, 3.2, 3.6), 0.16, 0.16, L.rp(OCHRE))
	M.dline(ch, T, Vector3(-0.8, 3.2, 3.5), Vector3(-0.8, 3.2, 1.6), Color8(28, 28, 28))
	M.dpx(ch, T, Vector3(-0.8, 3.2, 1.5), LENS)
	L.bx(ch, T, 1.6, 3.2, 2.2, 3.4, 0.1, 1.0, L.rp(DARK))                                   # battery crates
	L.bx(ch, T, 1.8, 3.0, 2.3, 3.3, 1.0, 1.7, L.rp(CGD))
	_top(ch, T, 2.0, 2.8, 2.5, 3.1, 1.7, TEAMG, true)


## UGV Nest: low six-sided bunker with a port and ramp on every face and an aerial cluster on the cap.
static func ugv_nest(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	M.cyl(pt, T, Vector3(0, 0, 1.1), Vector3(0, 0, 1), 3.5, 1.1, 6, L.rp(CONC), {}, 0.0)
	M.cyl(pt, T, Vector3(0, 0, 2.7), Vector3(0, 0, 1), 3.5, 0.5, 6, L.rp(CONC_D), {}, 0.0, 2.0)
	_disc(pt, T, Vector3(0, 0, 3.2), 1.2, TEAMG, 6)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var n := Vector3(cos(a), sin(a), 0)
		var t := Vector3(-sin(a), cos(a), 0)
		var c := n * (3.5 * cos(PI / 6.0) + 0.03)
		M.dpoly(pt, T, [c - t * 0.8 + Vector3(0, 0, 0.12), c + t * 0.8 + Vector3(0, 0, 0.12), c + t * 0.8 + Vector3(0, 0, 1.5),
			c - t * 0.8 + Vector3(0, 0, 1.5)], HOLE, n)
		M.dline(pt, T, c - t * 0.8 + Vector3(0, 0, 1.6), c + t * 0.8 + Vector3(0, 0, 1.6), HAZ, n)
		var rm := M.part(S, 0)
		M.prism(rm, T, [c - t * 0.8 + Vector3(0, 0, 0.3), c + t * 0.8 + Vector3(0, 0, 0.3), c + t * 0.8 + n * 0.9 + Vector3(0, 0, 0.13),
			c - t * 0.8 + n * 0.9 + Vector3(0, 0, 0.13)], Vector3(0, 0, -0.12), L.rp(STEEL_D))
	var an := M.part(S, 2)
	L.cylz(an, T, 0.0, 0.0, 3.2, 3.7, 0.5, L.rp(CGD), 6)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		L.rod(an, T, Vector3(cos(a) * 0.3, sin(a) * 0.3, 3.7), Vector3(cos(a) * 0.9, sin(a) * 0.9, 5.6 + i * 0.6), 0.04, L.rp(DARK), 3)
	M.dpx(an, T, Vector3(0, 0, 3.8), LENS)


## Drone Cage: open mesh cage of drone racks with a rooftop launch chute.
static func drone_cage(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var rk := M.part(S, 1)
	for r: float in [-2.0, 0.6]:
		for z: float in [1.0, 2.2, 3.4]:
			L.bx(rk, T, -2.6, 2.6, r, r + 1.1, z, z + 0.12, L.rp(STEEL_D))
			for i in 4:
				L.bx(rk, T, -2.2 + i * 1.3, -1.6 + i * 1.3, r + 0.25, r + 0.85, z + 0.12, z + 0.4, L.rp(DARK))
				M.dpx(rk, T, Vector3(-1.58 + i * 1.3, r + 0.55, z + 0.3), HOT)
	var cg := M.part(S, 2)
	var br: Array = L.rp(STEEL)
	for i in 5:
		var k := -3.2 + i * 1.6
		for s: float in [-3.2, 3.2]:
			L.rod(cg, T, Vector3(k, s, 0.1), Vector3(k, s, 4.6), 0.06, br, 4)
			L.rod(cg, T, Vector3(s, k, 0.1), Vector3(s, k, 4.6), 0.06, br, 4)
	for z: float in [2.4, 4.6]:
		for s: float in [-3.2, 3.2]:
			L.rod(cg, T, Vector3(-3.2, s, z), Vector3(3.2, s, z), 0.06, br, 4)
			L.rod(cg, T, Vector3(s, -3.2, z), Vector3(s, 3.2, z), 0.06, br, 4)
	for i in 4:   # mesh on the two near sides
		var k := -3.2 + i * 1.6
		M.dline(cg, T, Vector3(k, 3.2, 0.1), Vector3(k + 1.6, 3.2, 2.4), br[1])
		M.dline(cg, T, Vector3(k, 3.2, 2.4), Vector3(k + 1.6, 3.2, 4.6), br[1])
		M.dline(cg, T, Vector3(3.2, k, 0.1), Vector3(3.2, k + 1.6, 2.4), br[1])
		M.dline(cg, T, Vector3(3.2, k, 2.4), Vector3(3.2, k + 1.6, 4.6), br[1])
	L.bx(cg, T, -3.3, 3.3, -3.3, 3.3, 4.6, 4.75, L.rp(CGD))
	_top(cg, T, -2.4, -0.8, 0.8, 2.4, 4.75, TEAMG, true)
	M.cyl(cg, T, Vector3(1.2, -1.2, 5.8), Vector3(0.55, 0.0, 0.83), 0.75, 1.4, 8, L.rp(CGH), {"cap_t": 0})   # launch chute
	L.rod(cg, T, Vector3(-2.6, -2.6, 4.75), Vector3(-2.6, -2.6, 7.4), 0.04, L.rp(DARK), 3)
	M.dpx(cg, T, Vector3(-2.6, -2.6, 7.5), RED)


## Kennel and Sensor Annex: low kennel block with a row of arched dog doors, a fenced run and a roof dish.
static func kennel(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2, EARTH)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.6, 3.6, -3.6, -0.6, 0.0, 2.3, L.rp(CGH))
	L.beam(pt, T, Vector3(0.0, -3.9, 3.0), Vector3(0.0, -0.3, 2.35), 7.6, 0.18, L.rp(ROOF))   # lean-to roof
	for i in 5:
		var f0 := -3.2 + i * 1.35
		_wr(pt, T, f0, f0 + 0.9, -0.6, 0.12, 0.9, HOLE)
		M.dpoly(pt, T, [Vector3(f0, -0.58, 0.9), Vector3(f0 + 0.9, -0.58, 0.9), Vector3(f0 + 0.45, -0.58, 1.25)], HOLE, Vector3(0, 1, 0))
	_wf(pt, T, 3.6, -2.8, -1.8, 0.12, 2.0, DARK)
	var fn := M.part(S, 2)
	var wire := Color8(150, 150, 140)
	for i in 6:
		L.rod(fn, T, Vector3(-3.6 + i * 1.44, 3.5, 0.1), Vector3(-3.6 + i * 1.44, 3.5, 1.7), 0.05, L.rp(STEEL_D), 3)
	for r: float in [-0.6, 1.45]:
		L.rod(fn, T, Vector3(3.6, r, 0.1), Vector3(3.6, r, 1.7), 0.05, L.rp(STEEL_D), 3)
	for z: float in [0.6, 1.15, 1.7]:
		M.dline(fn, T, Vector3(-3.6, 3.5, z), Vector3(3.6, 3.5, z), wire)
		M.dline(fn, T, Vector3(3.6, -0.6, z), Vector3(3.6, 3.5, z), wire)
	L.bx(fn, T, 1.0, 1.9, 1.0, 1.6, 0.1, 0.6, L.rp(WOOD))                                   # training ramp
	var ds := M.part(S, 2)
	L.rod(ds, T, Vector3(-2.2, -2.4, 2.7), Vector3(-2.2, -2.4, 4.0), 0.09, L.rp(STEEL_D), 4)
	M.cyl(ds, T, Vector3(-2.0, -2.2, 4.4), Vector3(0.6, 0.5, 0.62), 1.15, 0.1, 10, L.rp(PALE), {"cap_t": 3})   # sensor dish
	M.dpx(ds, T, Vector3(-1.6, -1.9, 4.8), LENS)
	_top(ds, T, 1.0, 2.6, -3.0, -1.6, 2.9, TEAMG, true)


## Seismic Bay: earth-covered shelter with a concrete porch, beside a tripod derrick over a listening borehole.
static func seismic_bay(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2, EARTH)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.7, 0.6, -3.7, 3.7, 0.0, 2.9, L.rp(EARTH), Vector3(1.5, 1.5, 1.7))        # earth mound
	L.bx(pt, T, -0.3, 1.2, -1.5, 1.5, 0.0, 2.5, L.rp(CONC))                                 # porch
	_door_f(pt, T, 1.2, -1.0, 1.0, 2.1)
	_wf(pt, T, 1.2, -1.5, 1.5, 2.15, 2.5, HAZ)
	_top(pt, T, -2.4, -1.2, -0.7, 0.7, 2.9, TEAMG, true)
	var dk := M.part(S, 2)
	var apex := Vector3(2.5, 1.6, 7.6)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		L.rod(dk, T, Vector3(2.5 + cos(a) * 1.5, 1.6 + sin(a) * 1.5, 0.1), apex, 0.09, L.rp(STEEL_D), 4)
	L.cylz(dk, T, 2.5, 1.6, 0.1, 0.5, 0.45, L.rp(CONC), 8)                                  # borehole collar
	M.dline(dk, T, apex, Vector3(2.5, 1.6, 3.4), Color8(28, 28, 28))
	L.cylz(dk, T, 2.5, 1.6, 2.2, 3.4, 0.3, L.rp(OCHRE), 6)                                  # probe weight
	L.cylz(dk, T, 2.5, 1.6, 7.6, 7.9, 0.3, L.rp(DARK), 6)
	L.cylr(dk, T, 2.8, 0.6, -2.9, -2.1, 0.5, L.rp(DARK), 10)                                # cable drum
	for s: float in [-2.9, -2.1]:
		L.cylr(dk, T, 2.8, 0.6, s - 0.05, s + 0.05, 0.62, L.rp(OCHRE), 10)


# ------------------------------------------------------------------ air facilities
## CAP Strip: short launch strip with a ski-jump lip, a jet-blast deflector at the tail and a control cab on stilts.
static func cap_strip(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3, ASPH)
	for i in 5:
		_top(gr, T, -4.2 + i * 1.7, -3.3 + i * 1.7, 0.85, 1.15, 0.12, WHITE)
	for s: float in [-1.4, 3.4]:
		M.dline(gr, T, Vector3(-5.4, s, 0.16), Vector3(3.2, s, 0.16), HAZ, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	L.bx(pt, T, 3.2, 5.8, -1.4, 3.4, 0.0, 1.4, L.rp(CONC), Vector3(0.0, 2.4, 0.0))          # ski-jump lip
	L.beam(pt, T, Vector3(-4.5, 1.0, 0.1), Vector3(-5.7, 1.0, 3.0), 5.2, 0.16, L.rp(STEEL_D))   # blast deflector
	for r: float in [-1.2, 3.2]:
		L.rod(pt, T, Vector3(-4.4, r, 0.1), Vector3(-5.5, r, 2.2), 0.07, L.rp(STEEL), 3)
	var cb := M.part(S, 2)
	for sf: float in [-0.9, 0.9]:
		for sr: float in [-5.0, -3.4]:
			L.rod(cb, T, Vector3(sf, sr, 0.1), Vector3(sf, sr, 3.4), 0.08, L.rp(STEEL_D), 4)
	L.bx(cb, T, -1.2, 1.2, -5.3, -3.1, 3.4, 5.2, L.rp(CGH), Vector3(-0.2, -0.2, -0.2))      # control cab, flared
	_wr(cb, T, -1.0, 1.0, -3.0, 4.0, 4.8, GLASS)
	_wf(cb, T, 1.3, -5.1, -3.3, 4.0, 4.8, GLASS)
	_top(cb, T, -0.7, 0.7, -4.8, -3.6, 5.2, TEAMG, true)
	L.beam(cb, T, Vector3(1.2, -3.8, 0.1), Vector3(1.2, -2.0, 3.4), 0.6, 0.1, L.rp(STEEL))  # stair
	_lamp(cb, T, 5.4, -2.2, 2.6, CYAN)
	_lamp(cb, T, 5.4, 4.2, 2.6, CYAN)


## Insert VTOL Pad: raised eight-sided landing deck with corner lights, a loading ramp and a ready hut.
static func vtol_pad(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.4, -0.4, 0.0, 1.0, 5.2, L.rp(CONC), 8)
	_disc(pt, T, Vector3(0.4, -0.4, 1.0), 4.4, ASPH, 8)
	_hmark(pt, T, 0.4, -0.4, 1.02, 2.6, HAZ)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		M.dpx(pt, T, Vector3(0.4 + cos(a) * 4.8, -0.4 + sin(a) * 4.8, 1.08), CYAN)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 8.0
		_lamp(pt, T, 0.4 + cos(a) * 5.0, -0.4 + sin(a) * 5.0, 3.6)
	var rm := M.part(S, 1)
	L.bx(rm, T, -1.2, 2.0, 4.2, 5.8, 0.0, 1.0, L.rp(CONC_D), Vector3(0.0, 0.0, 0.0))
	M.prism(rm, T, [Vector3(2.0, 4.2, 1.0), Vector3(2.0, 5.8, 1.0), Vector3(5.2, 5.8, 0.12), Vector3(5.2, 4.2, 0.12)], Vector3(0, 0, -0.1), L.rp(STEEL_D))
	var ht := M.part(S, 2)
	L.bx(ht, T, -5.7, -3.6, 3.4, 5.7, 0.0, 2.6, L.rp(CGH))                                  # ready hut
	L.bx(ht, T, -5.9, -3.4, 3.2, 5.9, 2.6, 2.9, L.rp(ROOF), Vector3(0.3, 0.3, 0.3))
	_wr(ht, T, -5.3, -4.0, 5.7, 1.3, 2.1, GLASS)
	_wf(ht, T, -3.6, 3.9, 4.8, 0.12, 2.0, DARK)
	_top(ht, T, -5.2, -4.1, 3.9, 5.2, 2.9, TEAMG, true)
	L.rod(ht, T, Vector3(-5.4, -5.4, 0.1), Vector3(-5.4, -5.4, 5.2), 0.06, L.rp(STEEL), 3)  # windsock
	M.cyl(ht, T, Vector3(-5.4, -4.7, 5.0), Vector3(0, 1, 0), 0.3, 0.7, 6, L.rp(Color8(226, 120, 40)), {"edge": false}, 0.0, 0.12)


## Shade Dart Pad: lift-fan pad with two grated blast pits and tall louvred blast screens on the two far sides.
static func dart_pad(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2, ASPH)
	for c: Vector3 in [Vector3(-1.5, 1.2, 0.12), Vector3(1.9, 1.2, 0.12)]:
		_disc(gr, T, c, 1.45, HOLE, 14)
		for i in 5:
			M.dline(gr, T, c + Vector3(-1.3 + i * 0.65, -1.2, 0.05), c + Vector3(-1.3 + i * 0.65, 1.2, 0.05), STEEL_D, Vector3(0, 0, 1))
		for i in 14:
			var a := TAU * i / 14.0
			M.dpx(gr, T, c + Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.05), HAZ if i % 2 == 0 else STEEL, Vector3(0, 0, 1))
	_top(gr, T, -3.4, 3.6, -1.2, -0.9, 0.12, HAZ)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.85, -3.5, -3.8, 3.8, 0.0, 4.4, L.rp(CGD))                                # screen across the back
	L.bx(pt, T, -3.85, 3.8, -3.85, -3.5, 0.0, 4.4, L.rp(CGD))                               # screen along the left
	for i in 7:
		var z := 0.6 + i * 0.55
		M.dline(pt, T, Vector3(-3.47, -3.5, z), Vector3(-3.47, 3.8, z), Color8(110, 116, 112), Vector3(1, 0, 0))
		M.dline(pt, T, Vector3(-3.5, -3.47, z), Vector3(3.8, -3.47, z), Color8(110, 116, 112), Vector3(0, 1, 0))
	for k: float in [-2.0, 0.0, 2.0]:
		L.beam(pt, T, Vector3(-3.5, k, 0.1), Vector3(-2.0, k, 0.1), 0.2, 0.2, L.rp(STEEL_D))
		L.rod(pt, T, Vector3(-2.0, k, 0.2), Vector3(-3.5, k, 3.0), 0.07, L.rp(STEEL_D), 3)   # screen props
	_wf(pt, T, -3.5, -0.8, 0.8, 3.2, 4.0, TEAMG, true)
	_lamp(pt, T, 3.5, 3.5, 2.8, CYAN)
	_lamp(pt, T, 3.5, -3.2, 5.0, RED)


## Watch Helipad: a pad on a braced steel tower, reached by an outside stair, with a searchlight on the deck edge.
static func watch_pad(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	var st: Array = L.rp(STEEL_D)
	for sf: float in [-2.6, 2.6]:
		for sr: float in [-2.6, 2.6]:
			L.beam(pt, T, Vector3(sf, sr, 0.1), Vector3(sf, sr, 5.2), 0.3, 0.3, st)
	for z: float in [0.1, 2.65]:
		M.dline(pt, T, Vector3(-2.6, 2.6, z), Vector3(2.6, 2.6, z + 2.55), st[2])
		M.dline(pt, T, Vector3(2.6, 2.6, z), Vector3(-2.6, 2.6, z + 2.55), st[2])
		M.dline(pt, T, Vector3(2.6, -2.6, z), Vector3(2.6, 2.6, z + 2.55), st[1])
		M.dline(pt, T, Vector3(2.6, 2.6, z), Vector3(2.6, -2.6, z + 2.55), st[1])
	L.bx(pt, T, -1.2, 1.2, -1.2, 1.2, 0.1, 2.2, L.rp(CGH))                                  # ready room under the deck
	_wr(pt, T, -0.5, 0.5, 1.2, 0.12, 1.9, DARK)
	var dk := M.part(S, 2)
	L.cylz(dk, T, 0.0, 0.0, 5.2, 5.6, 3.9, L.rp(CONC), 8)
	_disc(dk, T, Vector3(0, 0, 5.6), 3.3, ASPH, 8)
	_hmark(dk, T, 0.0, 0.0, 5.62, 2.0)
	_disc(dk, T, Vector3(-2.2, 0.0, 5.62), 0.5, TEAMG, 6)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		M.dpx(dk, T, Vector3(cos(a) * 3.6, sin(a) * 3.6, 5.68), HOT)
	L.beam(dk, T, Vector3(3.6, 3.4, 0.1), Vector3(3.6, -1.0, 5.3), 0.9, 0.12, L.rp(STEEL))  # stair
	L.rod(dk, T, Vector3(-3.0, 2.2, 5.6), Vector3(-3.0, 2.2, 6.9), 0.08, L.rp(STEEL_D), 4)  # searchlight
	M.cyl(dk, T, Vector3(-2.9, 2.3, 7.2), Vector3(0.7, 0.6, -0.2), 0.45, 0.35, 8, L.rp(DARK), {"cap_t": 4})
	L.rod(dk, T, Vector3(2.6, -2.9, 5.6), Vector3(2.6, -2.9, 8.4), 0.05, L.rp(STEEL), 3)
	M.dpx(dk, T, Vector3(2.6, -2.9, 8.5), RED)


## Medevac Helipad: ground pad with a red cross, a white triage tent, a stretcher rack and a windsock.
static func medevac_pad(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2, EARTH)
	L.cylz(gr, T, 0.9, 0.9, 0.0, 0.22, 2.9, L.rp(CONC), 12)
	_disc(gr, T, Vector3(0.9, 0.9, 0.22), 2.5, WHITE, 12)
	_top(gr, T, 0.4, 1.4, -0.7, 2.5, 0.24, RED)
	_top(gr, T, -0.7, 2.5, 0.4, 1.4, 0.24, RED)
	for i in 12:
		var a := TAU * i / 12.0
		M.dpx(gr, T, Vector3(0.9 + cos(a) * 2.75, 0.9 + sin(a) * 2.75, 0.3), HOT)
	var pt := M.part(S, 1)
	_gable(pt, T, -3.8, 0.4, -3.8, -1.6, 0.1, 2.5, WHITE)                                   # triage tent
	_wf(pt, T, 0.4, -3.0, -2.4, 0.12, 1.7, HOLE)
	M.dpoly(pt, T, [Vector3(-2.0, -2.38, 1.5), Vector3(-1.4, -2.38, 1.5), Vector3(-1.4, -2.15, 1.95), Vector3(-2.0, -2.15, 1.95)], RED,
		Vector3(0, 0.9, 0.45))
	for f: float in [-3.8, 0.4]:
		for s: float in [-4.0, -1.4]:
			M.dline(pt, T, Vector3(f, -2.7, 2.4), Vector3(f + signf(f + 1.0) * 0.5, s, 0.14), Color8(60, 60, 56))   # guy lines
	var kit := M.part(S, 2)
	L.bx(kit, T, -3.4, -1.6, 2.4, 3.2, 0.1, 0.55, L.rp(CGD))                                # stretcher rack
	L.bx(kit, T, -3.3, -1.7, 2.5, 3.1, 0.55, 0.65, L.rp(Color8(196, 120, 50)))
	L.rod(kit, T, Vector3(3.4, -3.4, 0.1), Vector3(3.4, -3.4, 5.0), 0.06, L.rp(STEEL), 3)
	M.cyl(kit, T, Vector3(3.4, -2.7, 4.8), Vector3(0, 1, 0), 0.32, 0.7, 6, L.rp(Color8(226, 120, 40)), {"edge": false}, 0.0, 0.12)
	_flag(kit, T, -3.4, -0.9, 0.1, 3.6)


# ------------------------------------------------------------------ G7.1 defences
## Searchlight Tower: slim lattice mast on a generator plinth, carrying a big tilting searchlight drum.
static func searchlight(S: Array, T: Dictionary) -> void:
	_slab(S, T, 1)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.0, 1.0, -1.0, 1.0, 0.0, 1.3, L.rp(CGD))                                  # generator plinth
	for i in 4:
		M.dline(pt, T, Vector3(-0.7 + i * 0.45, 1.02, 0.4), Vector3(-0.7 + i * 0.45, 1.02, 1.0), HOLE, Vector3(0, 1, 0))
	_lattice(pt, T, 0.0, 0.0, 1.3, 8.6, 0.8, 0.4)
	L.bx(pt, T, -0.9, 0.9, -0.9, 0.9, 8.6, 8.8, L.rp(STEEL_D))
	_top(pt, T, -0.6, 0.0, -0.6, 0.6, 8.8, TEAMG, true)
	var lt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		L.rod(lt, T, Vector3(0.0, s * 0.85, 8.8), Vector3(0.0, s * 0.85, 10.2), 0.08, L.rp(STEEL_D), 4)   # yoke
	var ax := Vector3(0.82, 0.0, -0.3).normalized()
	M.cyl(lt, T, Vector3(0.1, 0.0, 10.1), ax, 0.8, 0.6, 10, L.rp(DARK), {"cap_t": 4})       # lamp drum
	M.cyl(lt, T, Vector3(0.1, 0.0, 10.1) + ax * 0.62, ax, 0.62, 0.02, 10, [HOT, HOT, HOT, HOT, HOT], {"edge": false})
	M.dpoly(lt, T, [Vector3(0.1, 0.0, 10.1) + ax * 0.7, Vector3(4.4, -1.6, 7.6), Vector3(4.4, 1.6, 7.6)], Color(1.0, 0.95, 0.7, 0.16))


## Energy Shield Dome: ring of capacitor banks around an emitter pylon; three rib arms carry the field overhead.
static func shield_dome(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.0, 0.7, 5.3, L.rp(CONC_D), 12)
	_disc(pt, T, Vector3(0, 0, 0.7), 4.5, CGD, 12)
	for i in 6:
		var a := TAU * i / 6.0 + 0.2
		var c := Vector3(cos(a) * 3.6, sin(a) * 3.6, 0.0)
		L.bx(pt, T, c.x - 0.6, c.x + 0.6, c.y - 0.6, c.y + 0.6, 0.7, 2.1, L.rp(CGH))         # capacitor banks
		M.dpx(pt, T, Vector3(c.x + 0.62, c.y, 1.6), CYAN, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(c.x, c.y + 0.62, 1.6), CYAN, Vector3(0, 1, 0))
	_disc(pt, T, Vector3(0, 0, 0.72), 1.6, TEAMG, 8)
	var py := M.part(S, 2)
	L.cylz(py, T, 0.0, 0.0, 0.7, 6.4, 0.7, L.rp(STEEL_D), 8, {}, 0.45)                      # emitter pylon
	L.cylz(py, T, 0.0, 0.0, 6.4, 7.1, 0.5, [CYAN, CYAN, CYAN, Color8(200, 244, 255), Color8(236, 252, 255)], 8, {"edge": false}, 0.95)
	L.cylz(py, T, 0.0, 0.0, 7.1, 7.8, 0.95, [CYAN, CYAN, CYAN, Color8(200, 244, 255), Color8(236, 252, 255)], 8, {"edge": false}, 0.3)
	for i in 3:
		var a := TAU * i / 3.0 + 0.9
		var d := Vector3(cos(a), sin(a), 0)
		var p0 := d * 5.0 + Vector3(0, 0, 0.7)
		var p1 := d * 5.4 + Vector3(0, 0, 4.2)
		var p2 := d * 4.0 + Vector3(0, 0, 7.6)
		var p3 := d * 1.9 + Vector3(0, 0, 9.4)
		L.beam(py, T, p0, p1, 0.4, 0.4, L.rp(CGH))                                           # rib arms
		L.beam(py, T, p1, p2, 0.34, 0.34, L.rp(CGH))
		L.beam(py, T, p2, p3, 0.28, 0.28, L.rp(CGH))
		M.dpx(py, T, p3 + Vector3(0, 0, 0.2), CYAN)
		M.dline(py, T, p3, Vector3(0, 0, 7.8), Color(0.5, 0.9, 1.0, 0.5))
	var dome: Array = []   # the field: a faint shell facing the camera
	for i in 13:
		var a := PI * i / 12.0
		dome.append(Vector3(cos(a) * 4.3, -cos(a) * 4.3, 0.7 + sin(a) * 9.6))
	M.dpoly(py, T, dome, Color(0.45, 0.85, 1.0, 0.13))
