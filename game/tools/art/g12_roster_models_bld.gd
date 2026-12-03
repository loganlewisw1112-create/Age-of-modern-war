extends RefCounted
## G12 ART-02: design models for the 21 buildings of assets/art/shared_roster.json that borrow another building's
## sprite today. Metre-scale models (4 m per tile: a size-2 footprint is 8 x 8 m, size 3 is 12 x 12 m) centred on the
## footprint; +f is the front (lower right of the screen), +r the right side (lower left). One builder per definition,
## each with its own outline. Design proposals for the owner's review: nothing here is wired into the game.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")   # the units some buildings show parked

const CONC := Color8(150, 146, 136)
const CONC_D := Color8(112, 110, 104)
const CGH := Color8(100, 108, 98)
const CGD := Color8(72, 78, 76)
const ROOF := Color8(70, 74, 78)
const SLATE := Color8(72, 80, 94)
const STONE := Color8(140, 134, 120)
const EARTH := Color8(88, 98, 64)
const SAND := Color8(156, 140, 104)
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


## Suit Cage: arms-vault row after the modular steel arms vaults armies bolt together for weapon storage. Three
## windowless vault modules side by side, each with its own heavy door and lock bars; the middle one stands open on
## its racked suits, and a monorail hoist carries a suit out on a hook. Alarm strobe, cooler unit, bollards and a
## security fence on the open side.
static func suit_cage(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	_top(gr, T, 0.5, 3.7, -3.6, 3.0, 0.12, ASPH)
	var pt := M.part(S, 1)
	var st := Color8(164, 168, 166)
	for i in 3:
		var r0 := -3.6 + i * 2.2
		if i == 1:                                                                            # open module: walls only
			L.bx(pt, T, -3.5, 0.4, r0, r0 + 0.14, 0.12, 3.0, L.rp(st))
			L.bx(pt, T, -3.5, 0.4, r0 + 1.86, r0 + 2.0, 0.12, 3.0, L.rp(st))
			L.bx(pt, T, -3.5, -3.36, r0, r0 + 2.0, 0.12, 3.0, L.rp(st))
			L.bx(pt, T, -3.5, 0.4, r0, r0 + 2.0, 2.86, 3.0, L.rp(st))
			L.bx(pt, T, -3.36, 0.4, r0 + 0.14, r0 + 1.86, 0.12, 0.2, L.rp(DARK))
			_wf(pt, T, -3.36, r0 + 0.14, r0 + 1.86, 0.2, 2.86, HOLE)
			_suit_fig(pt, T, -1.6, r0 + 1.0, 0.2)
			L.bx(pt, T, 0.4, 0.55, r0 - 0.1, r0 + 0.06, 0.2, 2.86, L.rp(STEEL_D))               # door leaf swung flat
			L.beam(pt, T, Vector3(0.4, r0 + 1.94, 1.5), Vector3(1.75, r0 + 2.5, 1.5), 0.14, 2.6, L.rp(STEEL_D))   # door leaf swung out
		else:
			L.bx(pt, T, -3.5, 0.4, r0, r0 + 2.0, 0.12, 3.0, L.rp(st))
			_wf(pt, T, 0.4, r0 + 0.25, r0 + 1.75, 0.3, 2.7, Color8(96, 100, 100))               # vault door
			_wf(pt, T, 0.42, r0 + 0.35, r0 + 1.65, 0.4, 2.6, STEEL_D)
			for z: float in [0.9, 1.5, 2.1]:
				M.dline(pt, T, Vector3(0.46, r0 + 0.3, z), Vector3(0.46, r0 + 1.7, z), Color8(40, 42, 44), Vector3(1, 0, 0))   # lock bars
			M.dpx(pt, T, Vector3(0.47, r0 + 1.0, 1.5), OCHRE, Vector3(1, 0, 0))
			M.dpx(pt, T, Vector3(0.47, r0 + 1.0, 1.6), OCHRE, Vector3(1, 0, 0))
			M.dpx(pt, T, Vector3(0.44, r0 + 1.88, 1.6), AMBER, Vector3(1, 0, 0))               # keypad
		_wf(pt, T, 0.4, r0 + 0.05, r0 + 1.95, 2.78, 2.98, TEAMG, true)
		for f: float in [-3.4, 0.3]:
			for q: float in [0.08, 1.92]:
				M.dpx(pt, T, Vector3(f, r0 + q, 3.04), DARK, Vector3(0, 0, 1))                   # lifting lugs
	for i in 9:                                                                             # ribbed side of the end vault
		M.dline(pt, T, Vector3(-3.3 + i * 0.44, 2.82, 0.3), Vector3(-3.3 + i * 0.44, 2.82, 2.85), Color8(128, 132, 130), Vector3(0, 1, 0))
	L.bx(pt, T, -2.9, -1.7, 2.8, 3.4, 1.3, 2.3, L.rp(CGD))                                  # cooler unit
	_disc(pt, T, Vector3(-2.3, 3.1, 2.3), 0.4, DARK, 10)
	var top := M.part(S, 2)
	L.rod(top, T, Vector3(-2.6, -2.6, 3.0), Vector3(-2.6, -2.6, 3.7), 0.05, L.rp(STEEL_D), 3)
	M.dpx(top, T, Vector3(-2.6, -2.6, 3.8), RED)
	M.dpx(top, T, Vector3(-2.6, -2.6, 3.9), RED)
	L.beam(top, T, Vector3(-3.2, -0.4, 3.35), Vector3(3.5, -0.4, 3.35), 0.26, 0.4, L.rp(OCHRE))   # monorail
	for s: float in [-1.5, 0.7]:
		L.rod(top, T, Vector3(3.3, s, 0.12), Vector3(3.3, s, 3.5), 0.1, L.rp(OCHRE), 5)
	L.beam(top, T, Vector3(3.3, -1.5, 3.55), Vector3(3.3, 0.7, 3.55), 0.2, 0.2, L.rp(OCHRE))
	L.bx(top, T, 1.75, 2.25, -0.6, -0.2, 2.95, 3.2, L.rp(DARK))                             # hoist trolley
	M.dline(top, T, Vector3(2.0, -0.4, 2.95), Vector3(2.0, -0.4, 2.75), Color8(30, 30, 30))
	_suit_fig(top, T, 2.0, -0.4, 0.3)
	var fn := M.part(S, 2)
	for i in 6:                                                                             # security fence, open side
		var f := 0.6 + i * 0.62
		L.rod(fn, T, Vector3(f, 3.7, 0.12), Vector3(f, 3.7, 2.3), 0.04, L.rp(STEEL_D), 3)
		L.rod(fn, T, Vector3(f, 3.7, 2.3), Vector3(f, 3.95, 2.6), 0.03, L.rp(STEEL_D), 3)
	M.dpoly(fn, T, [Vector3(0.6, 3.7, 0.2), Vector3(3.7, 3.7, 0.2), Vector3(3.7, 3.7, 2.3), Vector3(0.6, 3.7, 2.3)], Color(0.7, 0.74, 0.72, 0.22), Vector3(0, 1, 0))
	M.dline(fn, T, Vector3(0.6, 3.95, 2.6), Vector3(3.7, 3.95, 2.6), Color8(60, 62, 62))
	for r: float in [-2.6, 0.2, 1.4]:
		L.cylz(fn, T, 3.6, r, 0.12, 0.95, 0.12, L.rp(HAZ), 6)                                 # bollards


## Cage Dock: straddle dock. The Suit Cage Truck drives over a capsule and lifts it, so the dock is a container-yard
## lane: concrete saddles that hold containment capsules at lifting height, a service gantry with umbilicals, an
## entry-control booth with a drop arm, and earth-filled gabion blast walls on the two back sides.
static func cage_dock(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	for r: float in [-2.45, 0.55, 3.45]:
		M.dline(gr, T, Vector3(-2.4, r, 0.15), Vector3(3.7, r, 0.15), HAZ, Vector3(0, 0, 1))  # straddle wheel lanes
	var pt := M.part(S, 1)
	_hesco(pt, T, -3.85, -2.75, -3.85, 3.85, 0.12, 2.5)
	_hesco(pt, T, -2.75, 1.6, -3.85, -2.9, 0.12, 2.5)
	for rc: float in [-0.95, 2.0]:
		for f: float in [-1.5, 0.9]:
			L.bx(pt, T, f - 0.3, f + 0.3, rc - 0.95, rc + 0.95, 0.12, 0.75, L.rp(CONC), Vector3(0.05, 0.05, 0.25))   # saddles
			_wf(pt, T, f + 0.3, rc - 0.5, rc + 0.5, 0.5, 0.74, HOLE)
	var cap := M.part(S, 1)
	var rc2 := 2.0
	L.cylf(cap, T, -2.0, 1.4, 1.0, 1.55, L.rp(PALE), 14, {}, -1.0, rc2)                    # containment capsule in its saddle
	L.cylf(cap, T, 1.4, 1.85, 1.0, 1.55, L.rp(PALE), 14, {}, 0.55, rc2)
	L.cylf(cap, T, -2.45, -2.0, 0.55, 1.55, L.rp(PALE), 14, {}, 1.0, rc2)
	for f: float in [-1.4, 0.8]:
		L.ring(cap, T, f, 1.55, 1.0, DARK, 20, rc2)
		L.ring(cap, T, f + 0.08, 1.55, 1.0, DARK, 20, rc2)
	M.dpoly(cap, T, [Vector3(-0.9, rc2 + 1.02, 1.45), Vector3(0.3, rc2 + 1.02, 1.45), Vector3(0.3, rc2 + 0.9, 2.0), Vector3(-0.9, rc2 + 0.9, 2.0)], Color8(28, 30, 32),
		Vector3(0, 1, 0.3))
	for i in 5:
		M.dline(cap, T, Vector3(-0.8 + i * 0.25, rc2 + 1.03, 1.45), Vector3(-0.8 + i * 0.25, rc2 + 0.91, 2.0), STEEL, Vector3(0, 1, 0.3))
	M.dpx(cap, T, Vector3(1.86, rc2, 1.55), AMBER, Vector3(1, 0, 0))
	var gt := M.part(S, 2)
	var st: Array = L.rp(OCHRE)
	for r: float in [-2.7, 0.55, 3.6]:
		L.rod(gt, T, Vector3(-2.5, r, 0.12), Vector3(-2.5, r, 4.4), 0.12, st, 5)              # service gantry
	L.beam(gt, T, Vector3(-2.5, -2.8, 4.45), Vector3(-2.5, 3.7, 4.45), 0.3, 0.3, st)
	for rc: float in [-0.95, 2.0]:
		L.beam(gt, T, Vector3(-2.5, rc, 4.3), Vector3(-0.8, rc, 4.3), 0.2, 0.2, st)           # umbilical arm
		M.dpx(gt, T, Vector3(-0.75, rc - 0.3, 4.15), HOT)
		M.dpx(gt, T, Vector3(-0.75, rc + 0.3, 4.15), HOT)
	L.rod(gt, T, Vector3(-0.9, 2.0, 4.2), Vector3(-0.9, 2.0, 2.55), 0.07, L.rp(Color8(84, 110, 128)), 4)   # connected umbilical
	L.rod(gt, T, Vector3(-1.2, 2.0, 4.2), Vector3(-1.2, 2.0, 2.55), 0.07, L.rp(Color8(132, 84, 54)), 4)
	L.rod(gt, T, Vector3(-0.9, -0.95, 4.2), Vector3(-0.9, -0.95, 3.3), 0.07, L.rp(Color8(84, 110, 128)), 4)   # stowed umbilical
	var bo := M.part(S, 1)
	L.bx(bo, T, 2.1, 3.5, -3.75, -2.6, 0.12, 2.5, L.rp(CGH))                                # entry-control booth
	L.bx(bo, T, 1.95, 3.7, -3.85, -2.4, 2.5, 2.68, L.rp(ROOF))
	_wf(bo, T, 3.5, -3.6, -2.75, 1.2, 2.1, GLASS)
	_wr(bo, T, 2.3, 3.3, -2.6, 1.2, 2.1, GLASS)
	_top(bo, T, 2.3, 3.3, -3.6, -2.7, 2.68, TEAMG, true)
	L.cylz(bo, T, 3.3, -2.1, 0.12, 1.2, 0.14, L.rp(DARK), 6)                                # barrier post
	var a0 := Vector3(3.3, -2.1, 1.15)
	var a1 := Vector3(3.3, 1.2, 2.9)
	L.beam(bo, T, a0, a1, 0.12, 0.14, L.rp(WHITE))                                          # drop arm, half raised
	for i in 4:
		M.dline(bo, T, a0.lerp(a1, (i * 2 + 0.5) / 8.0) + Vector3(0.08, 0, 0), a0.lerp(a1, (i * 2 + 1.5) / 8.0) + Vector3(0.08, 0, 0), RED, Vector3(1, 0, 0))
	_lamp(bo, T, 3.6, 3.6, 3.0, HOT)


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


## Ghost-Runner Bay: alert revetment. A U of earth-filled gabions, two courses high at the back and one course on the
## near side, with one runner parked nose-out on the scramble line; fuel bladder and pump inside the wall, and an
## alert mast with siren and beacon at the back corner.
static func runner_bay(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	for i in 7:
		_top(gr, T, 3.2, 3.6, -2.6 + i * 0.75, -2.22 + i * 0.75, 0.12, HAZ if i % 2 == 0 else DARK)   # scramble line
	M.dline(gr, T, Vector3(-2.4, -1.75, 0.15), Vector3(3.2, -1.75, 0.15), WHITE, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(-2.4, 1.1, 0.15), Vector3(3.2, 1.1, 0.15), WHITE, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	_hesco(pt, T, -3.85, -2.75, -3.85, 3.85, 0.12, 1.4)                                     # back wall, lower course
	_hesco(pt, T, -3.85, -3.05, -3.85, 3.85, 1.4, 2.6)                                      # back wall, upper course
	_hesco(pt, T, -2.75, 2.6, -3.85, -2.75, 0.12, 1.4)                                      # far side
	_hesco(pt, T, -2.75, 1.0, -3.85, -3.05, 1.4, 2.6)
	_hesco(pt, T, -2.75, 2.6, 2.75, 3.85, 0.12, 1.4)                                        # near side, one course
	L.bx(pt, T, -2.4, -0.7, 1.35, 2.6, 0.12, 0.6, L.rp(Color8(88, 84, 66)), Vector3(0.3, 0.3, 0.3))   # fuel bladder
	L.bx(pt, T, -0.4, 0.2, 1.9, 2.5, 0.12, 1.1, L.rp(OCHRE))                                # pump
	M.dline(pt, T, Vector3(0.2, 2.2, 0.5), Vector3(0.9, 1.4, 0.16), Color8(28, 28, 28))
	M.dline(pt, T, Vector3(-0.7, 2.2, 0.4), Vector3(-0.4, 2.2, 0.6), Color8(28, 28, 28))
	V.runner(S, M.sub(T, Vector3(0.3, -0.35, 0.12)))                                        # a runner on alert
	var ms := M.part(S, 2)
	L.rod(ms, T, Vector3(-3.4, -3.4, 2.6), Vector3(-3.4, -3.4, 6.4), 0.09, L.rp(STEEL_D), 5)   # alert mast
	L.cylz(ms, T, -3.4, -3.4, 6.4, 6.75, 0.2, L.rp(AMBER), 6)
	M.dpx(ms, T, Vector3(-3.4, -3.4, 6.85), HOT)
	L.cylf(ms, T, -3.3, -2.7, 0.14, 5.6, L.rp(DARK), 6, {}, 0.36, -3.4)                     # siren horn
	_flag(ms, T, -3.4, -3.4, 4.2, 5.3)
	_lamp(ms, T, -2.9, 3.3, 3.2, HOT)


## Mule Stall: charging line under a camouflage net. Three floor charging pads with a post each (pack robots that
## dock themselves to recharge), two mules standing on charge, a generator container and a load rack behind, and a
## single-pitch camouflage net on poles and guy lines over the lot.
static func mule_stall(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2, Color8(104, 104, 92))
	var pt := M.part(S, 1)
	_iso(pt, T, -3.7, -1.6, -3.6, -0.6, 0.12, 2.5, CGD)                                     # generator container
	_top(pt, T, -3.3, -2.1, -3.2, -1.0, 2.5, TEAMG, true)
	L.rod(pt, T, Vector3(-3.3, -3.2, 2.5), Vector3(-3.3, -3.2, 3.5), 0.1, L.rp(DARK), 5)
	_wf(pt, T, -1.6, -2.8, -1.6, 0.5, 1.9, DARK)
	M.dpx(pt, T, Vector3(-1.56, -1.2, 1.3), LENS, Vector3(1, 0, 0))
	L.bx(pt, T, -3.6, -2.0, 0.6, 3.5, 0.12, 0.3, L.rp(WOOD))                                # load rack
	L.bx(pt, T, -3.5, -2.4, 0.8, 1.9, 0.3, 1.3, L.rp(WOOD))
	L.bx(pt, T, -3.4, -2.3, 2.1, 3.3, 0.3, 0.9, L.rp(CGH))
	L.bx(pt, T, -3.3, -2.5, 2.3, 3.1, 0.9, 1.5, L.rp(OCHRE))
	for r: float in [-2.4, 0.0, 2.4]:
		_disc(gr, T, Vector3(1.4, r, 0.12), 1.0, Color8(56, 60, 60), 14)                      # charging pad
		_disc(gr, T, Vector3(1.4, r, 0.13), 0.7, Color8(44, 48, 50), 12)
		for i in 8:
			M.dpx(gr, T, Vector3(1.4 + cos(TAU * i / 8.0) * 0.85, r + sin(TAU * i / 8.0) * 0.85, 0.16), CYAN, Vector3(0, 0, 1))
		L.bx(pt, T, -0.25, 0.05, r - 0.2, r + 0.2, 0.12, 1.3, L.rp(CGD))                      # charging post
		M.dpx(pt, T, Vector3(0.07, r, 1.1), CYAN, Vector3(1, 0, 0))
		M.dline(gr, T, Vector3(-0.25, r, 0.15), Vector3(-1.6, -1.2, 0.15), Color8(28, 28, 28), Vector3(0, 0, 1))
	_mule_fig(pt, T, 1.4, 0.0, 0.12)
	_mule_fig(pt, T, 1.4, 2.4, 0.12)
	var nt := M.part(S, 2)
	var net := Color8(88, 100, 70)
	for r: float in [-3.6, 0.0, 3.6]:
		L.rod(nt, T, Vector3(-1.2, r, 0.12), Vector3(-1.2, r, 4.5), 0.07, L.rp(WOOD), 4)
		L.rod(nt, T, Vector3(3.5, r, 0.12), Vector3(3.5, r, 3.3), 0.07, L.rp(WOOD), 4)
	for s: float in [-1.0, 1.0]:
		M.dline(nt, T, Vector3(3.5, s * 3.6, 3.3), Vector3(3.85, s * 3.85, 0.15), Color8(40, 40, 36))
	M.prism(nt, T, [Vector3(-1.5, -3.8, 4.6), Vector3(-1.5, 3.8, 4.6), Vector3(3.7, 3.8, 3.3), Vector3(3.7, -3.8, 3.3)], Vector3(0, 0, -0.07), L.rp(net))
	var nn := Vector3(0.24, 0, 1)
	for e: Array in [[-0.9, -2.9, 1.3, 1.0, 0], [0.6, -0.6, 1.5, 1.2, 1], [-0.6, 1.6, 1.2, 1.5, 0], [1.9, 2.3, 1.2, 1.0, 1], [1.8, -3.1, 1.3, 1.1, 1],
			[2.6, 0.2, 0.9, 1.3, 0], [-1.2, -0.4, 0.8, 1.4, 1]]:
		var z0: float = 4.6 - (e[0] + 1.5) * 0.25 + 0.03
		var z1: float = 4.6 - (e[0] + e[2] + 1.5) * 0.25 + 0.03
		M.dpoly(nt, T, [Vector3(e[0], e[1], z0), Vector3(e[0] + e[2], e[1] + 0.2, z1), Vector3(e[0] + e[2] - 0.2, e[1] + e[3], z1), Vector3(e[0] + 0.15, e[1] + e[3] - 0.2, z0)],
			Color8(62, 74, 54) if e[4] == 0 else Color8(128, 124, 92), nn)
	for i in 10:                                                                            # scalloped front edge
		var r0 := -3.8 + i * 0.76
		M.dpoly(nt, T, [Vector3(3.72, r0, 3.28), Vector3(3.72, r0 + 0.76, 3.28), Vector3(3.72, r0 + 0.38, 2.85)], P.mul(net, 0.8), Vector3(1, 0, 0))


## UGV Nest: robot garage in shipping containers, after the way tracked and wheeled ground robots are shipped and
## housed. Two garage containers with drop ramps, one robot rolling out and one on the charging pad, and a control
## cabin stacked crosswise on top with its stair, link mast and dish.
static func ugv_nest(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	var pt := M.part(S, 1)
	for r0: float in [-3.7, -1.0]:
		_iso(pt, T, -3.7, 1.9, r0, r0 + 2.45, 0.12, 2.75, CGH)                                # garage container
		_wf(pt, T, 1.9, r0 + 0.2, r0 + 2.25, 0.3, 2.5, HOLE)
		M.prism(pt, T, [Vector3(1.9, r0 + 0.2, 0.3), Vector3(3.5, r0 + 0.2, 0.12), Vector3(3.5, r0 + 0.2, 0.2), Vector3(1.9, r0 + 0.2, 0.4)], Vector3(0, 2.05, 0),
			L.rp(STEEL_D))                                                                   # drop ramp
		for i in 4:
			M.dline(pt, T, Vector3(2.2 + i * 0.35, r0 + 0.25, 0.4 - i * 0.045), Vector3(2.2 + i * 0.35, r0 + 2.2, 0.4 - i * 0.045), HAZ, Vector3(0.1, 0, 1))
		M.dpx(pt, T, Vector3(1.94, r0 + 1.22, 2.62), AMBER, Vector3(1, 0, 0))
	V.net_ugv(S, M.sub(T, Vector3(2.35, 0.2, 0.3)))                                         # rolling out
	_disc(gr, T, Vector3(1.0, 2.7, 0.12), 1.0, Color8(52, 56, 56), 12)
	for i in 8:
		M.dpx(gr, T, Vector3(1.0 + cos(TAU * i / 8.0) * 0.85, 2.7 + sin(TAU * i / 8.0) * 0.85, 0.16), CYAN, Vector3(0, 0, 1))
	V.net_ugv(S, M.sub(T, Vector3(1.0, 2.7, 0.12)))                                         # on charge
	L.bx(pt, T, -0.6, -0.3, 2.5, 2.9, 0.12, 1.2, L.rp(CGD))
	M.dpx(pt, T, Vector3(-0.28, 2.7, 1.0), CYAN, Vector3(1, 0, 0))
	var cb := M.part(S, 2)
	_iso(cb, T, -3.5, -1.0, -3.7, 2.4, 2.75, 5.2, SLATE)                                    # control cabin, crosswise
	_wf(cb, T, -1.0, -3.3, 1.2, 3.9, 4.7, GLASS)
	M.dline(cb, T, Vector3(-0.97, -1.05, 3.9), Vector3(-0.97, -1.05, 4.7), SLATE, Vector3(1, 0, 0))
	_wr(cb, T, -2.9, -2.0, 2.4, 2.9, 4.8, DARK)                                             # door
	_top(cb, T, -3.0, -1.5, -3.2, -1.6, 5.2, TEAMG, true)
	L.bx(cb, T, -3.1, -1.8, 2.45, 3.3, 2.65, 2.75, L.rp(STEEL_D))                           # landing
	L.beam(cb, T, Vector3(-1.8, 2.9, 2.7), Vector3(1.6, 3.3, 0.15), 0.8, 0.12, L.rp(STEEL_D))   # stair
	L.rod(cb, T, Vector3(-1.8, 3.3, 3.7), Vector3(1.6, 3.7, 1.15), 0.04, L.rp(STEEL), 3)
	L.rod(cb, T, Vector3(-3.1, 3.3, 2.75), Vector3(-3.1, 3.3, 3.7), 0.04, L.rp(STEEL), 3)
	L.rod(cb, T, Vector3(-3.1, 3.3, 3.7), Vector3(-1.8, 3.3, 3.7), 0.04, L.rp(STEEL), 3)
	_lattice(cb, T, -2.9, 1.5, 5.2, 8.6, 0.35, 0.15)
	for z: float in [7.4, 8.0, 8.6]:
		M.dline(cb, T, Vector3(-2.9, 0.9, z), Vector3(-2.9, 2.1, z), DARK)
	M.dpx(cb, T, Vector3(-2.9, 1.5, 8.8), RED)
	L.cylz(cb, T, -2.2, -0.4, 5.2, 5.6, 0.12, L.rp(STEEL_D), 5)
	M.cyl(cb, T, Vector3(-2.05, -0.4, 5.95), Vector3(0.7, 0.2, 0.7), 0.6, 0.08, 10, L.rp(PALE), {})   # dish


## Drone Cage: hive tower. A slim six-sided tower of launch cells with landing shelves, on a concrete base,
## crowned by a scanner bar.
static func drone_cage(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.7, 2.7, -2.7, 2.7, 0.0, 1.5, L.rp(CONC), Vector3(0.35, 0.35, 0.35))
	_wr(pt, T, -0.5, 0.5, 2.55, 0.12, 1.3, DARK)
	var R := 1.9
	L.cylz(pt, T, 0.0, 0.0, 1.5, 9.2, R, L.rp(CGH), 6)
	var ap := R * cos(PI / 6.0) + 0.03
	for q: int in [-1, 0, 1]:
		var a := PI / 6.0 + TAU * q / 6.0
		var n := Vector3(cos(a), sin(a), 0)
		var t := Vector3(-sin(a), cos(a), 0)
		for row in 7:
			for col in 2:
				var c := n * ap + t * (-0.42 + col * 0.84 + (0.0 if row % 2 == 0 else 0.0)) + Vector3(0, 0, 2.2 + row * 0.95)
				M.dpoly(pt, T, [c - t * 0.3 + Vector3(0, 0, -0.3), c + t * 0.3 + Vector3(0, 0, -0.3), c + t * 0.3 + Vector3(0, 0, 0.3),
					c - t * 0.3 + Vector3(0, 0, 0.3)], HOLE, n)
				if (row * 2 + col + q) % 3 == 0:
					M.dpx(pt, T, c + n * 0.02, HOT, n)
		if q == 0:
			M.dpoly(pt, T, [n * ap - t * 0.8 + Vector3(0, 0, 8.55), n * ap + t * 0.8 + Vector3(0, 0, 8.55), n * ap + t * 0.8 + Vector3(0, 0, 9.0),
				n * ap - t * 0.8 + Vector3(0, 0, 9.0)], TEAMG, n, true)
	var sh := M.part(S, 2)
	L.bx(sh, T, 1.2, 3.0, -1.4, -0.3, 4.5, 4.62, L.rp(STEEL_D))                             # landing shelves
	L.bx(sh, T, -0.6, 0.6, 1.5, 3.1, 6.6, 6.72, L.rp(STEEL_D))
	L.bx(sh, T, 2.3, 2.8, -1.1, -0.6, 4.62, 4.8, L.rp(DARK))                                # a drone at rest
	M.dpx(sh, T, Vector3(2.82, -0.85, 4.72), AMBER, Vector3(1, 0, 0))
	L.cylz(sh, T, 0.0, 0.0, 9.2, 9.6, 2.3, L.rp(CGD), 6)
	L.beam(sh, T, Vector3(-1.6, 1.6, 10.2), Vector3(1.6, -1.6, 10.2), 0.3, 0.5, L.rp(STEEL))   # scanner bar
	L.rod(sh, T, Vector3(0, 0, 9.6), Vector3(0, 0, 10.0), 0.12, L.rp(DARK), 5)
	L.rod(sh, T, Vector3(-1.2, -1.2, 9.6), Vector3(-1.2, -1.2, 11.6), 0.04, L.rp(DARK), 3)
	M.dpx(sh, T, Vector3(-1.2, -1.2, 11.7), RED)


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
## CAP Strip: nest site after the Anduril Roadrunner's Nest, the sealed, climate-controlled box each interceptor
## launches from and flies back to. Two tall nest boxes on a hardstand, one shut and one open with a CAP Knife standing
## on its tail inside; a painted recovery circle, and a control shelter with a flat-panel radar on a mast.
static func cap_strip(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3)
	_disc(gr, T, Vector3(2.2, 1.2, 0.12), 3.0, Color8(86, 88, 86), 18)
	_disc(gr, T, Vector3(2.2, 1.2, 0.13), 1.2, Color8(60, 60, 58), 12)                      # scorch
	_hmark(gr, T, 2.2, 1.2, 0.12, 2.8, HAZ)
	var pt := M.part(S, 1)
	var box := Color8(182, 186, 184)
	# closed nest
	L.bx(pt, T, -5.7, -2.2, -5.7, -0.9, 0.12, 0.6, L.rp(CGD))
	L.bx(pt, T, -5.6, -2.3, -5.6, -1.0, 0.6, 7.0, L.rp(box))
	_wf(pt, T, -2.3, -5.4, -1.2, 0.8, 6.6, Color8(160, 164, 162))
	M.dline(pt, T, Vector3(-2.26, -3.3, 0.8), Vector3(-2.26, -3.3, 6.6), Color8(96, 100, 100), Vector3(1, 0, 0))
	_wf(pt, T, -2.3, -5.4, -1.2, 6.65, 6.95, TEAMG, true)
	for i in 5:
		M.dline(pt, T, Vector3(-5.0, -0.98, 1.2 + i * 0.25), Vector3(-3.6, -0.98, 1.2 + i * 0.25), Color8(96, 100, 100), Vector3(0, 1, 0))   # cooling louvres
	M.dpx(pt, T, Vector3(-2.26, -1.35, 3.2), LENS, Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(-5.6, -3.3, 7.02), Vector3(-2.3, -3.3, 7.02), Color8(96, 100, 100), Vector3(0, 0, 1))
	# open nest: back and side walls only, doors folded back
	L.bx(pt, T, -5.7, -2.2, 0.9, 5.7, 0.12, 0.6, L.rp(CGD))
	L.bx(pt, T, -5.6, -5.45, 1.0, 5.6, 0.6, 7.0, L.rp(box))
	L.bx(pt, T, -5.45, -2.3, 1.0, 1.15, 0.6, 7.0, L.rp(box))
	L.bx(pt, T, -5.45, -2.3, 5.45, 5.6, 0.6, 7.0, L.rp(box))
	_wf(pt, T, -5.45, 1.15, 5.45, 0.6, 7.0, Color8(46, 50, 52))
	_wr(pt, T, -5.45, -2.3, 1.15, 0.6, 7.0, Color8(58, 62, 64))
	for z: float in [2.4, 4.6]:
		M.dline(pt, T, Vector3(-5.42, 1.2, z), Vector3(-5.42, 5.4, z), OCHRE, Vector3(1, 0, 0))   # launch rail clamps
	L.beam(pt, T, Vector3(-2.3, 1.07, 3.8), Vector3(-0.3, 0.3, 3.8), 0.12, 6.4, L.rp(box))  # front door leaves, open
	L.bx(pt, T, -5.3, -2.3, 5.6, 5.72, 0.7, 7.0, L.rp(box))                                 # near leaf folded flat on the wall
	L.beam(pt, T, Vector3(-3.9, 1.0, 7.0), Vector3(-3.9, 0.1, 8.3), 3.1, 0.12, L.rp(box))   # roof leaves, open
	L.beam(pt, T, Vector3(-3.9, 5.6, 7.0), Vector3(-3.9, 5.9, 8.5), 3.1, 0.12, L.rp(box))
	_wf(pt, T, -5.44, 1.2, 5.4, 6.65, 6.95, TEAMG, true)
	V.knife(S, M.sub(T, Vector3(-2.2, 2.9, 3.85), 0.0, PI * 0.5))                           # a Knife on its tail in the nest
	var sh := M.part(S, 1)
	L.bx(sh, T, 2.6, 5.6, -5.6, -3.4, 0.5, 2.7, L.rp(CGH), Vector3(0.0, 0.0, 0.0))          # control shelter
	for f: float in [2.8, 5.4]:
		for r: float in [-5.4, -3.6]:
			L.rod(sh, T, Vector3(f, r, 0.12), Vector3(f, r, 0.5), 0.1, L.rp(STEEL_D), 4)
	_wr(sh, T, 3.0, 3.8, -3.4, 0.7, 2.4, DARK)
	_wr(sh, T, 4.3, 5.2, -3.4, 1.5, 2.2, GLASS)
	_wf(sh, T, 5.6, -5.2, -3.8, 1.5, 2.2, GLASS)
	L.bx(sh, T, 0.9, 2.2, -5.5, -4.2, 0.12, 1.3, L.rp(OCHRE))                               # generator
	L.rod(sh, T, Vector3(1.2, -5.2, 1.3), Vector3(1.2, -5.2, 2.0), 0.07, L.rp(DARK), 4)
	var rd := M.part(S, 2)
	L.rod(rd, T, Vector3(3.3, -4.9, 2.7), Vector3(3.3, -4.9, 5.6), 0.12, L.rp(STEEL_D), 5)  # radar mast
	L.beam(rd, T, Vector3(3.3, -5.7, 6.3), Vector3(3.3, -4.1, 6.3), 0.16, 1.6, L.rp(CGD))
	M.dpoly(rd, T, [Vector3(3.4, -5.6, 5.6), Vector3(3.4, -4.2, 5.6), Vector3(3.4, -4.2, 7.0), Vector3(3.4, -5.6, 7.0)], Color8(150, 156, 150), Vector3(1, 0, 0))
	for i in 3:
		M.dline(rd, T, Vector3(3.42, -5.6, 5.95 + i * 0.35), Vector3(3.42, -4.2, 5.95 + i * 0.35), CGD, Vector3(1, 0, 0))
	M.dpx(rd, T, Vector3(3.3, -4.9, 7.15), RED)
	M.dline(gr, T, Vector3(2.6, -4.4, 0.15), Vector3(-2.2, -3.3, 0.15), Color8(28, 28, 28), Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(2.6, -4.2, 0.15), Vector3(-2.2, 3.3, 0.15), Color8(28, 28, 28), Vector3(0, 0, 1))
	_lamp(gr, T, 5.5, 5.5, 2.6)
	_lamp(gr, T, 5.5, -2.6, 2.6)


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


## Shade Dart Pad: expeditionary vertical-landing pad after the AM-2 aluminium matting of Marine expeditionary
## airfields. A square of interlocked mat panels laid brickwork-fashion, a steel grating over a downwash pit for
## the lift fans, louvred blast fences on the two back sides, and an optical landing-aid light bar at the corner.
static func dart_pad(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	var mat := Color8(126, 134, 120)
	L.bx(pt, T, -3.3, 3.5, -3.3, 3.5, 0.12, 0.32, L.rp(mat))
	var seam := Color8(98, 106, 94)
	for i in range(1, 11):
		var f := -3.3 + i * 0.62
		M.dline(pt, T, Vector3(f, -3.3, 0.34), Vector3(f, 3.5, 0.34), seam, Vector3(0, 0, 1))
		for j in 4:
			var r := -3.3 + j * 1.86 + (0.93 if i % 2 == 0 else 0.0)
			if r < 3.4:
				M.dline(pt, T, Vector3(f, r, 0.34), Vector3(f + 0.62, r, 0.34), seam, Vector3(0, 0, 1))
	_top(pt, T, -1.5, 1.7, -1.5, 1.7, 0.32, Color8(30, 32, 32))                             # downwash pit grating
	for i in range(1, 8):
		M.dline(pt, T, Vector3(-1.5 + i * 0.4, -1.5, 0.36), Vector3(-1.5 + i * 0.4, 1.7, 0.36), Color8(92, 96, 94), Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(-1.5, -1.5 + i * 0.4, 0.36), Vector3(1.7, -1.5 + i * 0.4, 0.36), Color8(92, 96, 94), Vector3(0, 0, 1))
	for i in 20:                                                                            # landing circle
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		M.dline(pt, T, Vector3(0.1 + cos(a) * 2.9, 0.1 + sin(a) * 2.9, 0.35), Vector3(0.1 + cos(b) * 2.9, 0.1 + sin(b) * 2.9, 0.35), HAZ, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(1.7, 0.1, 0.35), Vector3(3.4, 0.1, 0.35), HAZ, Vector3(0, 0, 1))
	_top(pt, T, 2.7, 3.4, -3.2, -2.3, 0.32, TEAMG, true)
	_top(pt, T, -3.2, -2.5, 2.5, 3.4, 0.32, TEAMG, true)
	for i in 5:                                                                             # edge lights
		M.dpx(pt, T, Vector3(3.45, -3.2 + i * 1.65, 0.36), LENS, Vector3(0, 0, 1))
		M.dpx(pt, T, Vector3(-3.2 + i * 1.65, 3.45, 0.36), LENS, Vector3(0, 0, 1))
	var fn := M.part(S, 2)
	var fc: Array = L.rp(STEEL_D)
	M.prism(fn, T, [Vector3(-3.45, -3.8, 0.12), Vector3(-3.3, -3.8, 0.12), Vector3(-3.75, -3.8, 2.9), Vector3(-3.9, -3.8, 2.9)], Vector3(0, 7.4, 0), fc)   # back blast fence
	M.prism(fn, T, [Vector3(-3.3, -3.45, 0.12), Vector3(-3.3, -3.3, 0.12), Vector3(-3.3, -3.75, 2.9), Vector3(-3.3, -3.9, 2.9)], Vector3(6.9, 0, 0), fc)   # side blast fence
	for i in 7:
		var z := 0.45 + i * 0.36
		var o := (z - 0.12) / 2.78 * 0.45
		M.dline(fn, T, Vector3(-3.28 - o, -3.7, z), Vector3(-3.28 - o, 3.5, z), Color8(40, 42, 44), Vector3(1, 0, 0.16))
		M.dline(fn, T, Vector3(-3.2, -3.28 - o, z), Vector3(3.5, -3.28 - o, z), Color8(40, 42, 44), Vector3(0, 1, 0.16))
	for i in 4:
		L.rod(fn, T, Vector3(-3.75, -3.0 + i * 2.1, 2.6), Vector3(-3.85, -3.0 + i * 2.1, 0.12), 0.05, L.rp(DARK), 3)
	L.rod(fn, T, Vector3(3.2, 3.2, 0.32), Vector3(3.2, 3.2, 2.3), 0.07, L.rp(STEEL_D), 4)   # optical landing aid
	L.beam(fn, T, Vector3(3.2, 2.0, 2.5), Vector3(3.2, 3.7, 2.5), 0.2, 0.4, L.rp(DARK))
	for i in 5:
		M.dpx(fn, T, Vector3(3.32, 2.15 + i * 0.35, 2.5), LENS if i != 2 else AMBER, Vector3(1, 0, 0))
		M.dpx(fn, T, Vector3(3.32, 2.15 + i * 0.35, 2.6), LENS if i != 2 else AMBER, Vector3(1, 0, 0))
	L.bx(fn, T, 2.4, 3.3, -3.2, -2.7, 0.32, 1.0, L.rp(RED))                                 # fire cart
	L.cylr(fn, T, 2.85, 1.1, -3.2, -2.7, 0.28, L.rp(DARK), 8)


## Watch Helipad: mushroom tower. A round pad wider than the concrete stem it stands on, a glazed watch ring just
## under the deck, and a lift shaft up the side.
static func watch_pad(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.0, 5.0, 1.9, L.rp(CONC), 10, {}, 1.4)                         # stem
	L.bx(pt, T, -0.7, 0.7, 1.3, 2.5, 0.0, 6.0, L.rp(CGD))                                   # lift shaft
	_wr(pt, T, -0.4, 0.4, 2.5, 0.12, 1.9, DARK)
	for z: float in [2.6, 3.6, 4.6]:
		M.dpx(pt, T, Vector3(0.0, 2.52, z), AMBER, Vector3(0, 1, 0))
	var dk := M.part(S, 2)
	L.cylz(dk, T, 0.0, 0.0, 5.0, 6.0, 1.4, L.rp(CGH), 12, {}, 2.6)                          # flare under the deck
	L.cylz(dk, T, 0.0, 0.0, 6.0, 6.8, 2.6, L.rp(GLASS), 12)                                 # watch ring
	for i in 12:
		var a := TAU * i / 12.0 + PI / 12.0
		M.dline(dk, T, Vector3(-sin(a) * 2.62, cos(a) * 2.62, 6.0), Vector3(-sin(a) * 2.62, cos(a) * 2.62, 6.8), CGD)
	L.cylz(dk, T, 0.0, 0.0, 6.8, 7.2, 3.8, L.rp(CONC), 12)
	_disc(dk, T, Vector3(0, 0, 7.2), 3.4, ASPH, 12)
	_hmark(dk, T, 0.0, 0.0, 7.22, 2.1)
	M.dpoly(dk, T, [Vector3(-2.9, -0.4, 7.24), Vector3(-2.3, -0.4, 7.24), Vector3(-2.3, 0.4, 7.24), Vector3(-2.9, 0.4, 7.24)], TEAMG, Vector3(0, 0, 1), true)
	for i in 12:
		var a := TAU * i / 12.0
		M.dpx(dk, T, Vector3(cos(a) * 3.6, sin(a) * 3.6, 7.26), HOT)
		L.rod(dk, T, Vector3(cos(a) * 3.8, sin(a) * 3.8, 7.1), Vector3(cos(a) * 4.5, sin(a) * 4.5, 7.3), 0.04, L.rp(STEEL_D), 3)   # net arms
	L.rod(dk, T, Vector3(-3.3, -1.6, 7.2), Vector3(-3.3, -1.6, 9.6), 0.05, L.rp(STEEL), 3)
	M.dpx(dk, T, Vector3(-3.3, -1.6, 9.7), RED)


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


## Energy Shield Dome: field ring. A heavy torus carried on six pylons around a glowing core sphere, fed from a
## finned generator house; the field it throws is drawn as a faint shell.
static func shield_dome(S: Array, T: Dictionary) -> void:
	_slab(S, T, 3)
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.0, 0.5, 2.6, L.rp(CONC_D), 12)
	L.cylz(pt, T, 0.0, 0.0, 0.5, 1.4, 0.9, L.rp(STEEL_D), 8, {}, 0.6)                       # core pedestal
	var glow := [Color8(70, 170, 220), Color8(96, 200, 240), CYAN, Color8(200, 244, 255), Color8(236, 252, 255)]
	var rr := 1.5
	for i in 5:   # core sphere as stacked bands
		var z0 := -rr + rr * 2.0 * i / 5.0
		var z1 := -rr + rr * 2.0 * (i + 1) / 5.0
		M.cyl(pt, T, Vector3(0, 0, 2.9 + (z0 + z1) * 0.5), Vector3(0, 0, 1), sqrt(maxf(0.04, rr * rr - z0 * z0)), (z1 - z0) * 0.5, 12, glow,
			{"edge": false}, 0.0, sqrt(maxf(0.04, rr * rr - z1 * z1)))
	var rg := M.part(S, 2)
	var RT := 4.7
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var d := Vector3(cos(a), sin(a), 0)
		L.beam(rg, T, d * (RT + 0.5), d * RT + Vector3(0, 0, 3.6), 0.6, 0.6, L.rp(CGD))      # pylon
		L.bx(rg, T, d.x * (RT + 0.5) - 0.55, d.x * (RT + 0.5) + 0.55, d.y * (RT + 0.5) - 0.55, d.y * (RT + 0.5) + 0.55, 0.0, 0.7, L.rp(CONC))
	for i in 18:
		var a := TAU * i / 18.0
		var b := TAU * (i + 1) / 18.0
		L.beam(rg, T, Vector3(cos(a) * RT, sin(a) * RT, 3.9), Vector3(cos(b) * RT, sin(b) * RT, 3.9), 0.95, 0.95, L.rp(CGH))   # torus
		M.dpx(rg, T, Vector3(cos(a) * (RT - 0.5), sin(a) * (RT - 0.5), 3.9), CYAN)
		if i % 3 == 0:
			M.dline(rg, T, Vector3(cos(a) * (RT - 0.5), sin(a) * (RT - 0.5), 3.9), Vector3(cos(a) * 1.5, sin(a) * 1.5, 3.0), Color(0.5, 0.9, 1.0, 0.35))
	for k in 3:
		var a := TAU * k / 3.0 + 1.2
		M.dpoly(rg, T, [Vector3(cos(a) * RT - 0.4, sin(a) * RT - 0.4, 4.4), Vector3(cos(a) * RT + 0.4, sin(a) * RT - 0.4, 4.4),
			Vector3(cos(a) * RT + 0.4, sin(a) * RT + 0.4, 4.4), Vector3(cos(a) * RT - 0.4, sin(a) * RT + 0.4, 4.4)], TEAMG, Vector3(0, 0, 1), true)
	var gn := M.part(S, 1)
	L.bx(gn, T, -5.7, -3.9, -5.7, -3.9, 0.0, 2.4, L.rp(CGH))                                # generator house
	for i in 5:
		L.bx(gn, T, -5.6 + i * 0.4, -5.45 + i * 0.4, -5.6, -4.0, 2.4, 3.1, L.rp(STEEL_D))    # cooling fins
	L.rod(gn, T, Vector3(-3.9, -4.4, 0.4), Vector3(-1.8, -1.8, 0.4), 0.16, L.rp(DARK), 5)   # feed conduit
	var dome: Array = []
	for i in 13:
		var a := PI * i / 12.0
		dome.append(Vector3(cos(a) * 4.6, -cos(a) * 4.6, 0.5 + sin(a) * 9.4))
	M.dpoly(rg, T, dome, Color(0.45, 0.85, 1.0, 0.12))


## Earth-filled gabion wall (Hesco type): tan fabric cells in wire mesh, soil on top.
static func _hesco(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float) -> void:
	L.bx(pt, T, f0, f1, r0, r1, z0, z1, L.rp(SAND))
	_top(pt, T, f0 + 0.12, f1 - 0.12, r0 + 0.12, r1 - 0.12, z1, Color8(112, 100, 72))
	var mesh := Color8(110, 100, 78)
	var nf := maxi(1, int(round((f1 - f0) / 1.1)))
	for i in range(1, nf):
		var f := lerpf(f0, f1, float(i) / nf)
		M.dline(pt, T, Vector3(f, r1 + 0.02, z0), Vector3(f, r1 + 0.02, z1), mesh, Vector3(0, 1, 0))
	var nr := maxi(1, int(round((r1 - r0) / 1.1)))
	for i in range(1, nr):
		var r := lerpf(r0, r1, float(i) / nr)
		M.dline(pt, T, Vector3(f1 + 0.02, r, z0), Vector3(f1 + 0.02, r, z1), mesh, Vector3(1, 0, 0))
	if z1 - z0 > 1.6:
		M.dline(pt, T, Vector3(f0, r1 + 0.02, (z0 + z1) * 0.5), Vector3(f1, r1 + 0.02, (z0 + z1) * 0.5), mesh, Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(f1 + 0.02, r0, (z0 + z1) * 0.5), Vector3(f1 + 0.02, r1, (z0 + z1) * 0.5), mesh, Vector3(1, 0, 0))


## Corrugated steel shipping-container body.
static func _iso(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, col: Color) -> void:
	L.bx(pt, T, f0, f1, r0, r1, z0, z1, L.rp(col))
	var ln := P.mul(col, 0.78)
	var nf := int((f1 - f0) / 0.4)
	for i in range(1, nf):
		M.dline(pt, T, Vector3(f0 + i * 0.4, r1 + 0.02, z0 + 0.15), Vector3(f0 + i * 0.4, r1 + 0.02, z1 - 0.15), ln, Vector3(0, 1, 0))
	var nr := int((r1 - r0) / 0.4)
	for i in range(1, nr):
		M.dline(pt, T, Vector3(f1 + 0.02, r0 + i * 0.4, z0 + 0.15), Vector3(f1 + 0.02, r0 + i * 0.4, z1 - 0.15), ln, Vector3(1, 0, 0))


## A powered suit standing (or hanging) with its feet at z0.
static func _suit_fig(pt: Dictionary, T: Dictionary, f: float, r: float, z0: float) -> void:
	var sh: Array = L.rp(PALE)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, f - 0.18, f + 0.18, r + s * 0.26 - 0.15, r + s * 0.26 + 0.15, z0, z0 + 1.05, sh)             # legs
		L.bx(pt, T, f - 0.16, f + 0.16, r + s * 0.66 - 0.13, r + s * 0.66 + 0.13, z0 + 0.95, z0 + 1.95, sh)      # arms
	L.bx(pt, T, f - 0.3, f + 0.3, r - 0.5, r + 0.5, z0 + 1.05, z0 + 2.05, sh, Vector3(0.05, 0.05, 0.05))         # torso
	L.bx(pt, T, f - 0.2, f + 0.22, r - 0.22, r + 0.22, z0 + 2.05, z0 + 2.45, L.rp(CGD))                          # helmet
	M.dpx(pt, T, Vector3(f + 0.24, r, z0 + 2.25), LENS, Vector3(1, 0, 0))
	M.dpx(pt, T, Vector3(f + 0.32, r, z0 + 1.65), AMBER, Vector3(1, 0, 0))


## A four-legged pack robot standing with its nose toward +f.
static func _mule_fig(pt: Dictionary, T: Dictionary, f: float, r: float, z0: float) -> void:
	for sf: float in [-0.7, 0.7]:
		for s: float in [-1.0, 1.0]:
			L.rod(pt, T, Vector3(f + sf, r + s * 0.38, z0 + 1.0), Vector3(f + sf - 0.2, r + s * 0.5, z0 + 0.5), 0.09, L.rp(CGD), 4)
			L.rod(pt, T, Vector3(f + sf - 0.2, r + s * 0.5, z0 + 0.5), Vector3(f + sf + 0.05, r + s * 0.5, z0), 0.06, L.rp(STEEL), 4)
	L.bx(pt, T, f - 1.05, f + 1.05, r - 0.42, r + 0.42, z0 + 0.92, z0 + 1.25, L.rp(CGH))
	L.bx(pt, T, f - 0.9, f + 0.0, r - 0.38, r + 0.38, z0 + 1.25, z0 + 1.7, L.rp(WOOD))
	L.bx(pt, T, f + 1.05, f + 1.25, r - 0.18, r + 0.18, z0 + 0.98, z0 + 1.2, L.rp(DARK))
	M.dpx(pt, T, Vector3(f + 1.27, r, z0 + 1.1), LENS, Vector3(1, 0, 0))
