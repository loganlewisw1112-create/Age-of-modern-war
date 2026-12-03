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
## UNDERSTRIKE entrance: hardened tunnel portal, after the vehicle portals of Cheyenne Mountain class underground
## sites. A concrete headwall set into an earth berm, an arched mouth with the ramp going down inside, and a
## plug-type blast door as thick as a wall that rolls aside on floor rails (drawn open). Vent shafts
## on the berm, a guard pillbox and bollards on the approach.
static func entrance(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3)
	var mc := 0.9                                                                           # the mouth sits off-centre so the door has room to roll clear
	_top(gr, T, 1.6, 5.8, mc - 2.5, mc + 2.5, 0.12, ASPH)
	for s: float in [-1.0, 1.0]:
		M.dline(gr, T, Vector3(2.8, mc + s * 2.4, 0.15), Vector3(5.8, mc + s * 2.4, 0.15), HAZ, Vector3(0, 0, 1))
	for i in 3:
		M.dline(gr, T, Vector3(3.0 + i * 1.0, mc, 0.15), Vector3(3.5 + i * 1.0, mc, 0.15), WHITE, Vector3(0, 0, 1))
	for f: float in [1.95, 2.45]:
		M.dline(gr, T, Vector3(f, -5.75, 0.15), Vector3(f, 3.4, 0.15), STEEL, Vector3(0, 0, 1))   # door rails
	var pt := M.part(S, 1)
	L.bx(pt, T, -5.8, 0.8, -5.8, 5.8, 0.0, 4.9, L.rp(EARTH), Vector3(0.0, 2.6, 2.4))        # berm
	L.bx(pt, T, 0.5, 1.5, -4.6, 4.6, 0.0, 5.6, L.rp(CONC))                                  # headwall
	L.bx(pt, T, 0.3, 1.7, -4.9, 4.9, 5.6, 6.1, L.rp(CONC_D))                                # coping
	var hw := 2.3
	var mouth: Array = [Vector3(1.52, mc - hw, 0.12), Vector3(1.52, mc + hw, 0.12)]
	var trim: Array = []
	for i in 11:
		var a := PI * i / 10.0
		mouth.append(Vector3(1.52, mc + cos(a) * hw, 2.7 + sin(a) * 1.5))
		trim.append(Vector3(1.53, mc + cos(a) * (hw + 0.3), 2.7 + sin(a) * 1.75))
	M.dpoly(pt, T, mouth, HOLE, Vector3(1, 0, 0))
	for i in 10:
		M.dline(pt, T, trim[i], trim[i + 1], PALE, Vector3(1, 0, 0))                           # arch ring
	M.dpoly(pt, T, [Vector3(1.53, mc - hw, 0.12), Vector3(1.53, mc + hw, 0.12), Vector3(1.53, mc + 1.45, 1.75), Vector3(1.53, mc - 1.45, 1.75)], Color8(46, 48, 48), Vector3(1, 0, 0))   # ramp going down
	M.dline(pt, T, Vector3(1.54, mc, 0.3), Vector3(1.54, mc, 1.6), Color8(120, 120, 110), Vector3(1, 0, 0))
	for e: Array in [[1.95, 3.5], [1.6, 3.05], [1.3, 2.7]]:
		for s: float in [-1.0, 1.0]:
			var lr: float = e[0]
			var lz: float = e[1]
			M.dpx(pt, T, Vector3(1.54, mc + s * lr, lz), HOT, Vector3(1, 0, 0))                        # tunnel lights running down
	for i in 7:                                                                             # hazard post beside the mouth
		_wf(pt, T, 1.5, 3.55, 3.9, 0.12 + i * 0.4, 0.52 + i * 0.4, HAZ if i % 2 == 0 else DARK)
	_wf(pt, T, 1.5, mc - 1.8, mc + 1.8, 5.0, 5.5, TEAMG, true)
	for r: float in [3.7, -3.7]:
		M.dpx(pt, T, Vector3(1.53, r, 4.4), AMBER, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(1.53, r, 4.5), AMBER, Vector3(1, 0, 0))
	L.bx(pt, T, 1.5, 4.6, 4.1, 4.6, 0.12, 1.0, L.rp(CONC), Vector3(0.0, 0.0, 0.1))          # low barrier wall
	L.bx(pt, T, 3.8, 5.4, 3.6, 5.4, 0.12, 2.1, L.rp(CONC), Vector3(0.12, 0.12, 0.12))       # guard pillbox
	L.bx(pt, T, 3.6, 5.6, 3.4, 5.6, 2.1, 2.36, L.rp(CONC_D))
	M.dpoly(pt, T, [Vector3(5.33, 3.95, 1.45), Vector3(5.33, 5.05, 1.45), Vector3(5.31, 5.05, 1.72), Vector3(5.31, 3.95, 1.72)], HOLE, Vector3(1, 0, 0))
	M.dpoly(pt, T, [Vector3(4.1, 5.33, 1.45), Vector3(5.1, 5.33, 1.45), Vector3(5.1, 5.31, 1.72), Vector3(4.1, 5.31, 1.72)], HOLE, Vector3(0, 1, 0))
	for i in 3:
		L.cylz(pt, T, 3.2 + i * 1.1, -2.0, 0.12, 0.95, 0.16, L.rp(HAZ), 6)                     # bollards
	var dr := M.part(S, 2)
	L.bx(dr, T, 1.8, 2.6, -5.75, -0.85, 0.16, 4.6, L.rp(STEEL_D))                           # blast door, rolled aside
	for i in 4:
		_wf(dr, T, 2.6, -1.25, -0.85, 0.16 + i * 1.1, 0.7 + i * 1.1, HAZ)
	_wr(dr, T, 1.95, 2.45, -0.85, 0.4, 4.35, Color8(52, 54, 54))                            # stepped plug edge
	for z: float in [1.2, 2.5, 3.8]:
		M.dline(dr, T, Vector3(2.62, -5.6, z), Vector3(2.62, -1.3, z), Color8(52, 54, 54), Vector3(1, 0, 0))
		for i in 6:
			M.dpx(dr, T, Vector3(2.63, -5.4 + i * 0.8, z + 0.3), STEEL, Vector3(1, 0, 0))        # bolt heads
	M.dpoly(dr, T, [Vector3(2.62, -3.8, 2.0), Vector3(2.62, -2.8, 2.0), Vector3(2.62, -2.8, 3.0), Vector3(2.62, -3.8, 3.0)], Color8(52, 54, 54), Vector3(1, 0, 0))
	_wf(dr, T, 2.61, -3.6, -3.0, 2.2, 2.8, HAZ)                                              # lock wheel plate
	L.bx(dr, T, 1.75, 2.65, -5.8, 3.4, 4.6, 4.9, L.rp(DARK))                               # top guide beam
	for r: float in [-5.2, -1.6, 3.2]:
		L.bx(dr, T, 1.5, 1.8, r - 0.15, r + 0.15, 4.5, 5.0, L.rp(CONC_D))
	var vn := M.part(S, 2)
	for e: Array in [[-2.4, -1.9], [-2.0, 2.0]]:
		var vf: float = e[0]
		var vr: float = e[1]
		L.cylz(vn, T, vf, vr, 4.9, 6.1, 0.5, L.rp(CONC), 8)                                    # vent shafts
		L.cylz(vn, T, vf, vr, 6.1, 6.4, 0.85, L.rp(STEEL_D), 8)
		for i in 4:
			M.dline(vn, T, Vector3(vf + 0.5, vr - 0.3 + i * 0.2, 5.2), Vector3(vf + 0.5, vr - 0.3 + i * 0.2, 5.9), HOLE)
	L.rod(vn, T, Vector3(-0.4, -3.0, 4.9), Vector3(-0.4, -3.0, 8.4), 0.05, L.rp(STEEL), 3)
	M.dpx(vn, T, Vector3(-0.4, -3.0, 8.5), RED)


## Counter-Ghost Garage: motor pool after the Army's tactical equipment maintenance facilities. Three drive-through
## repair bays under one roof with tall bi-fold doors that fold up and out into a canopy (the type fitted where a
## roller door would foul the bay crane): one shut, one half open, one open with a Ghost-Runner nosing out. Yellow
## bollards at every door jamb, a roof light along the ridge, exhaust extract stacks, a parts office on the end and a
## fuel point on the apron.
static func garage(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3)
	_top(gr, T, -5.4, 3.3, -4.8, 2.0, 0.12, Color8(98, 100, 98))                            # shop floor
	_top(gr, T, -5.6, 5.8, 2.2, 5.8, 0.12, ASPH)                                            # apron
	var pt := M.part(S, 1)
	var wall: Array = L.rp(CGH)
	L.bx(pt, T, -5.6, 3.5, -5.0, -4.8, 0.12, 4.9, wall)                                     # back wall
	L.bx(pt, T, -5.6, -5.4, -4.8, 2.2, 0.12, 4.9, wall)                                     # far end wall
	_wr(pt, T, -5.4, 3.3, -4.8, 0.12, 4.9, Color8(60, 64, 64))                              # shaded inside faces
	_wf(pt, T, -5.4, -4.8, 2.0, 0.12, 4.9, Color8(52, 56, 56))
	for i in 3:
		_wr(pt, T, -5.0 + i * 2.95, -3.0 + i * 2.95, -4.79, 0.12, 3.6, Color8(40, 44, 44))    # rear drive-through doors, seen from inside
	for i in 4:                                                                             # door piers
		var pf := -5.6 + i * 2.95
		L.bx(pt, T, pf, pf + 0.35, 1.9, 2.2, 0.12, 4.0, wall)
		L.cylz(pt, T, pf + 0.17, 2.75, 0.12, 1.1, 0.14, L.rp(HAZ), 6)                          # bollard
	L.bx(pt, T, -5.6, 3.6, 1.9, 2.2, 4.0, 4.9, wall)                                        # lintel
	for i in 3:
		var d0 := -5.25 + i * 2.95
		_wr(pt, T, d0 + 0.95, d0 + 1.65, 2.2, 4.2, 4.65, HAZ)                                  # bay number plate
		M.dpx(pt, T, Vector3(d0 + 1.3, 2.23, 4.42), DARK, Vector3(0, 1, 0))
		M.dline(gr, T, Vector3(d0, 2.3, 0.15), Vector3(d0, 5.6, 0.15), HAZ, Vector3(0, 0, 1))  # lane lines
		M.dline(gr, T, Vector3(d0 + 2.6, 2.3, 0.15), Vector3(d0 + 2.6, 5.6, 0.15), HAZ, Vector3(0, 0, 1))
	_wr(pt, T, -1.6, 0.4, 2.2, 4.25, 4.65, TEAMG, true)
	var door := Color8(132, 138, 140)
	var dln := Color8(84, 88, 90)
	var dr := M.part(S, 1)
	L.bx(dr, T, -5.25, -2.65, 2.0, 2.1, 0.12, 4.0, L.rp(door))                              # bay 1: shut
	M.dline(dr, T, Vector3(-5.25, 2.12, 2.05), Vector3(-2.65, 2.12, 2.05), dln, Vector3(0, 1, 0))   # the fold
	_wr(dr, T, -5.05, -2.85, 2.1, 2.5, 3.2, GLASS)
	for k in 3:
		M.dline(dr, T, Vector3(-4.5 + k * 0.55, 2.13, 2.5), Vector3(-4.5 + k * 0.55, 2.13, 3.2), dln, Vector3(0, 1, 0))
	for f: float in [-4.6, -3.95, -3.3]:
		M.dline(dr, T, Vector3(f, 2.12, 0.2), Vector3(f, 2.12, 2.0), dln, Vector3(0, 1, 0))
	for e: Array in [[-2.3, 1.15, 0.5], [0.65, 0.25, 0.12]]:                                # bays 2 and 3: half open, fully open
		var f0: float = e[0]
		var out: float = e[1]
		var drop: float = e[2]
		var hinge := Vector3(f0 + 1.3, 2.15, 4.0)
		var knee := Vector3(f0 + 1.3, 3.5, 2.9)
		var foot := Vector3(f0 + 1.3, 2.15, 1.8) if drop > 0.3 else Vector3(f0 + 1.3, 2.15 + 2.0, 3.75)
		if drop > 0.3:
			L.beam(dr, T, hinge, knee, 2.6, 0.1, L.rp(door))
			L.beam(dr, T, knee, foot, 2.6, 0.1, L.rp(door))
		else:
			L.beam(dr, T, hinge, foot, 2.6, 0.22, L.rp(door))                                    # folded flat: a canopy over the door
			for s: float in [-1.2, 1.2]:
				L.rod(dr, T, Vector3(f0 + 1.3 + s, 2.2, 4.6), Vector3(f0 + 1.3 + s, 4.0, 3.9), 0.03, L.rp(STEEL_D), 3)   # lift straps
	V.runner(S, M.sub(T, Vector3(1.95, 1.0, 0.12), PI * 0.5))                               # a Ghost-Runner coming out of bay 3
	L.bx(pt, T, -4.9, -3.2, -4.7, -3.9, 0.12, 1.0, L.rp(CGD))                               # benches along the back wall
	L.bx(pt, T, -1.9, -0.4, -4.7, -3.9, 0.12, 1.0, L.rp(RED))
	var of := M.part(S, 1)
	L.bx(of, T, 3.5, 5.7, -5.0, 0.6, 0.12, 3.3, L.rp(CONC))                                 # parts office
	L.bx(of, T, 3.4, 5.8, -5.1, 0.7, 3.3, 3.5, L.rp(ROOF))
	_wf(of, T, 5.7, -1.2, -0.3, 0.12, 2.2, DARK)
	M.dpx(of, T, Vector3(5.73, -0.75, 1.7), GLASS, Vector3(1, 0, 0))
	_wf(of, T, 5.7, -4.4, -1.8, 1.3, 2.3, GLASS)
	_wr(of, T, 3.9, 5.3, 0.6, 1.3, 2.3, GLASS)
	L.bx(of, T, 4.0, 5.2, -4.2, -3.0, 3.5, 4.0, L.rp(CGD))                                  # cooler
	L.bx(of, T, 4.4, 5.2, 3.6, 4.6, 0.12, 0.3, L.rp(CONC))                                  # fuel point
	L.bx(of, T, 4.55, 5.05, 3.8, 4.4, 0.3, 1.7, L.rp(RED))
	_wf(of, T, 5.05, 3.9, 4.3, 1.1, 1.5, WHITE)
	M.dline(of, T, Vector3(5.07, 4.42, 1.3), Vector3(5.07, 4.42, 0.5), Color8(24, 24, 24))
	var rf := M.part(S, 2)
	L.bx(rf, T, -5.8, 3.7, -5.2, 2.4, 4.9, 5.2, L.rp(ROOF))                                 # roof
	L.bx(rf, T, -5.0, 2.9, -2.1, -0.7, 5.2, 5.9, L.rp(GLASS))                               # ridge roof light
	L.bx(rf, T, -5.1, 3.0, -2.2, -0.6, 5.9, 6.05, L.rp(ROOF))
	for i in 6:
		M.dline(rf, T, Vector3(-3.7 + i * 1.3, -0.68, 5.2), Vector3(-3.7 + i * 1.3, -0.68, 5.9), ROOF, Vector3(0, 1, 0))
	for i in 3:
		L.cylz(rf, T, -3.95 + i * 2.95, 1.1, 5.2, 6.6, 0.22, L.rp(STEEL_D), 8)                 # exhaust extract stack per bay
		L.cylz(rf, T, -3.95 + i * 2.95, 1.1, 6.6, 6.8, 0.36, L.rp(DARK), 8)
	_top(rf, T, -1.6, 0.4, -4.6, -3.2, 5.2, TEAMG, true)
	_lamp(rf, T, -5.5, 5.5, 3.2)


## CG Command: hardened command post. A concrete ground floor with a blast-door entrance porch (canopy, steps, lamp,
## keypad, bollards), a glazed operations floor above, and on the roof the antenna farm: radome, satellite dish,
## lattice mast with panel and microwave antennas, whips and the corps flag. Generator and coolers in a walled pen
## at the side, cabled up the wall. After hardened operations centres and deployable command-post shelters.
static func command(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	_top(gr, T, -1.6, 1.4, 2.0, 3.8, 0.12, ASPH)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.6, 2.2, -3.6, 2.0, 0.0, 3.4, L.rp(CONC), Vector3(0.12, 0.12, 0.12))     # ground floor
	for f: float in [-2.9, 1.2]:
		_wr(pt, T, f, f + 0.9, 1.93, 1.9, 2.25, HOLE)                                          # slit windows
	_wf(pt, T, 2.13, -3.0, -1.6, 1.9, 2.25, HOLE)
	L.bx(pt, T, -1.3, 0.9, 2.0, 3.0, 0.0, 2.9, L.rp(CONC_D))                                # entrance porch
	L.bx(pt, T, -1.6, 1.2, 1.9, 3.5, 2.9, 3.1, L.rp(ROOF))                                  # canopy
	_wr(pt, T, -0.85, 0.45, 3.0, 0.3, 2.5, STEEL_D)                                         # blast door frame
	_wr(pt, T, -0.75, 0.35, 3.01, 0.3, 2.4, DARK)
	_wr(pt, T, -0.45, 0.05, 3.02, 1.7, 2.0, GLASS)
	for z: float in [0.8, 1.4]:
		M.dline(pt, T, Vector3(-0.75, 3.04, z), Vector3(0.35, 3.04, z), STEEL_D, Vector3(0, 1, 0))
	M.dpx(pt, T, Vector3(0.6, 3.03, 1.5), LENS, Vector3(0, 1, 0))                           # keypad
	M.dpx(pt, T, Vector3(-0.2, 3.03, 2.7), HOT, Vector3(0, 1, 0))                           # door lamp
	L.bx(pt, T, -1.0, 0.6, 3.0, 3.35, 0.0, 0.3, L.rp(CONC))                                 # steps
	L.bx(pt, T, -1.0, 0.6, 3.35, 3.65, 0.0, 0.2, L.rp(CONC))
	for f: float in [-1.45, 1.05]:
		L.cylz(pt, T, f, 3.6, 0.12, 1.0, 0.13, L.rp(HAZ), 6)
	L.bx(pt, T, -3.1, 1.7, -3.1, 1.5, 3.4, 6.0, L.rp(CGH))                                  # operations floor
	_wr(pt, T, -2.8, 1.4, 1.5, 4.4, 5.4, GLASS)
	_wf(pt, T, 1.7, -2.8, 1.2, 4.4, 5.4, GLASS)
	for i in 5:
		M.dline(pt, T, Vector3(-2.1 + i * 0.7, 1.53, 4.4), Vector3(-2.1 + i * 0.7, 1.53, 5.4), CGH, Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(1.73, -2.1 + i * 0.66, 4.4), Vector3(1.73, -2.1 + i * 0.66, 5.4), CGH, Vector3(1, 0, 0))
	_wr(pt, T, -2.8, 1.4, 1.5, 3.6, 4.0, TEAMG, true)
	L.bx(pt, T, -3.3, 1.9, -3.3, 1.7, 6.0, 6.3, L.rp(CONC_D))                               # roof slab
	var gn := M.part(S, 1)
	L.bx(gn, T, 2.2, 3.7, -3.6, -3.4, 0.12, 1.6, L.rp(CONC))                                # plant pen walls
	L.bx(gn, T, 3.5, 3.7, -3.4, 0.6, 0.12, 1.6, L.rp(CONC))
	L.bx(gn, T, 2.35, 3.4, -3.2, -1.4, 0.12, 1.5, L.rp(OCHRE))                              # generator
	L.rod(gn, T, Vector3(2.7, -3.0, 1.5), Vector3(2.7, -3.0, 2.5), 0.08, L.rp(DARK), 4)
	L.bx(gn, T, 2.35, 3.3, -1.0, 0.3, 0.12, 1.2, L.rp(CGD))                                 # cooler
	_disc(gn, T, Vector3(2.82, -0.35, 1.2), 0.38, DARK, 10)
	M.dline(gn, T, Vector3(2.18, -2.2, 1.2), Vector3(2.18, -2.2, 3.4), Color8(28, 28, 28), Vector3(1, 0, 0))   # cable run
	M.dline(gn, T, Vector3(1.73, -2.2, 3.4), Vector3(1.73, -2.2, 6.0), Color8(28, 28, 28), Vector3(1, 0, 0))
	var rf := M.part(S, 2)
	_lattice(rf, T, -2.4, 0.6, 6.3, 12.4, 0.5, 0.2)
	for z: float in [10.2, 11.4]:
		L.bx(rf, T, -2.25, -2.1, 0.35, 0.85, z, z + 0.9, L.rp(PALE))                           # panel antennas
	L.cylf(rf, T, -2.2, -1.95, 0.45, 9.2, L.rp(WHITE), 10, {}, -1.0, 0.6)                   # microwave drum
	M.dpx(rf, T, Vector3(-2.4, 0.6, 12.6), RED)
	L.cylz(rf, T, -1.7, -1.8, 6.3, 7.1, 1.1, L.rp(WHITE), 12)                               # radome
	L.cylz(rf, T, -1.7, -1.8, 7.1, 7.7, 1.1, L.rp(WHITE), 12, {}, 0.7)
	L.cylz(rf, T, -1.7, -1.8, 7.7, 8.0, 0.7, L.rp(WHITE), 12, {}, 0.2)
	L.cylz(rf, T, 0.7, 0.4, 6.3, 6.9, 0.14, L.rp(STEEL_D), 5)
	M.cyl(rf, T, Vector3(0.9, 0.6, 7.3), Vector3(0.6, 0.45, 0.66), 0.85, 0.1, 12, L.rp(PALE), {})   # satellite dish
	for e: Array in [[1.2, -2.6, 9.4], [0.4, -2.9, 8.8], [-3.0, -0.6, 9.0]]:
		L.rod(rf, T, Vector3(e[0], e[1], 6.3), Vector3(e[0], e[1], e[2]), 0.03, L.rp(DARK), 3)   # whips
	L.bx(rf, T, -0.6, 0.3, -2.6, -1.6, 6.3, 6.9, L.rp(CGD))
	_top(rf, T, 0.2, 1.4, -1.2, 0.0, 6.3, TEAMG, true)
	_flag(rf, T, 1.5, 1.3, 6.3, 9.0)


## CG Workshop: heavy repair shop, now filling its plot. A barrel-vault hall six metres to the crown with a tall
## sectional door half raised on the work inside, a side machine bay under a lean-to roof, two flues, a jib crane
## over the door, a gas tank and cylinder rack, and a powered suit on a work stand in the yard.
static func workshop(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.75, 3.1, -3.75, 1.3, 0.0, 3.6, L.rp(CGH))
	_arch(pt, T, -3.75, 3.1, -1.225, 2.525, 3.6, 2.5, ROOF, 10)
	for i in 5:
		M.dline(pt, T, Vector3(-2.6 + i * 1.15, 1.3, 3.6), Vector3(-2.6 + i * 1.15, 0.2, 5.3), Color8(52, 56, 60), Vector3(0, 0.6, 1))   # roof sheet laps
	_wf(pt, T, 3.1, -3.3, 0.85, 0.12, 4.1, HOLE)                                            # door opening
	_wf(pt, T, 3.1, -3.3, 0.85, 2.3, 4.1, Color8(132, 138, 140))                            # sectional door, half raised
	for z: float in [2.9, 3.5]:
		M.dline(pt, T, Vector3(3.14, -3.3, z), Vector3(3.14, 0.85, z), Color8(84, 88, 90), Vector3(1, 0, 0))
	_wf(pt, T, 3.12, -2.9, 0.45, 3.0, 3.4, GLASS)
	_wf(pt, T, 3.1, -3.5, 1.05, 4.1, 4.35, HAZ)
	for e: Array in [[-2.2, 0.7], [-1.9, 1.0], [-0.4, 1.5], [0.2, 0.6]]:
		M.dpx(pt, T, Vector3(3.13, e[0], e[1]), HOT, Vector3(1, 0, 0))                         # welding glow inside
	M.dpoly(pt, T, [Vector3(3.13, -1.6, 0.12), Vector3(3.13, -0.6, 0.12), Vector3(3.13, -0.7, 1.9), Vector3(3.13, -1.5, 1.9)], Color8(60, 64, 66), Vector3(1, 0, 0))   # a hull on stands inside
	_wf(pt, T, 3.1, -2.0, -0.4, 4.9, 5.5, GLASS)                                            # gable light
	_top(pt, T, -0.8, 0.8, -1.8, -0.65, 6.1, TEAMG, true)
	var ln := M.part(S, 1)
	L.bx(ln, T, -3.75, 0.4, 1.3, 3.0, 0.0, 2.6, L.rp(CGD))                                  # machine bay
	L.beam(ln, T, Vector3(-1.675, 1.3, 3.3), Vector3(-1.675, 3.15, 2.65), 4.3, 0.14, L.rp(ROOF))
	_wr(ln, T, -3.3, -2.0, 3.0, 1.2, 2.1, GLASS)
	_wr(ln, T, -1.5, -0.5, 3.0, 0.12, 2.1, DARK)
	_wf(ln, T, 0.4, 1.6, 2.7, 1.2, 2.1, GLASS)
	var ex := M.part(S, 2)
	for e: Array in [[-2.6, -3.0, 9.4], [-1.4, -3.0, 8.2]]:                                 # flues
		L.cylz(ex, T, e[0], e[1], 3.6, e[2], 0.36, L.rp(STEEL_D), 8)
		L.cylz(ex, T, e[0], e[1], e[2], e[2] + 0.3, 0.52, L.rp(DARK), 8)
		L.cylz(ex, T, e[0], e[1], e[2] - 2.0, e[2] - 1.7, 0.44, L.rp(HAZ), 8)
	L.bx(ex, T, 2.8, 3.1, 0.95, 1.25, 0.12, 5.6, L.rp(OCHRE))                               # jib crane post at the door jamb
	L.beam(ex, T, Vector3(2.95, 1.1, 5.5), Vector3(2.95, -2.6, 5.5), 0.22, 0.3, L.rp(OCHRE))
	L.beam(ex, T, Vector3(2.95, 1.1, 5.5), Vector3(3.7, 1.1, 5.5), 0.2, 0.26, L.rp(OCHRE))
	M.dline(ex, T, Vector3(3.6, 1.1, 5.4), Vector3(3.6, 1.1, 3.3), Color8(28, 28, 28))
	M.dpx(ex, T, Vector3(3.6, 1.1, 3.2), HAZ)
	var yd := M.part(S, 1)
	L.cylf(yd, T, 0.9, 3.3, 0.6, 0.9, L.rp(PALE), 10, {}, -1.0, 3.2)                        # gas tank
	for f: float in [1.3, 2.9]:
		L.bx(yd, T, f - 0.12, f + 0.12, 2.7, 3.7, 0.12, 0.4, L.rp(CONC_D))
	for i in 4:
		L.cylz(yd, T, 0.75, 1.6 + i * 0.28, 0.12, 1.5, 0.12, L.rp(RED if i % 2 == 0 else Color8(60, 84, 120)), 6)   # cylinder rack
	L.bx(yd, T, 1.5, 2.5, 1.5, 2.3, 0.12, 0.3, L.rp(STEEL_D))                               # work stand
	L.rod(yd, T, Vector3(1.6, 1.9, 0.3), Vector3(1.6, 1.9, 2.9), 0.06, L.rp(OCHRE), 4)
	_suit_fig(yd, T, 2.0, 1.9, 0.3)


## Suit Cage: suit garage row. One long, shallow block of six single-suit bays side by side, each with its own roller
## door, status lamp and bay number, and each suit on a rack that slides out on floor rails to the apron. Two racks
## are out with their suits, one bay stands open and empty, three are shut. A monorail runs the length of the row to
## carry a suit to the pick-up point at the end. Cable tray and coolers on the roof. After rows of roll-up-door unit
## storage and the modular arms vaults armies bolt side by side.
static func suit_cage(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	_top(gr, T, -3.75, 3.75, -0.6, 3.75, 0.12, ASPH)
	var pt := M.part(S, 1)
	var st := Color8(164, 168, 166)
	var r0 := -3.5
	var r1 := -0.6
	var top := 3.3
	L.bx(pt, T, -3.75, 3.75, r0, r0 + 0.14, 0.12, top, L.rp(st))                            # back wall
	L.bx(pt, T, -3.75, 3.75, r0, r1, top, top + 0.14, L.rp(st))                             # roof
	_wr(pt, T, -3.75, 3.75, r0 + 0.14, 0.12, top, Color8(48, 52, 54))
	_top(pt, T, -3.75, 3.75, r0 + 0.14, r1, 0.12, Color8(60, 64, 66))
	for i in 7:
		var pf := -3.75 + i * 1.235
		L.bx(pt, T, pf, pf + 0.09, r0 + 0.14, r1, 0.12, top, L.rp(st))                         # partitions
	_wr(pt, T, -3.75, 3.75, r1, 2.95, top + 0.12, st)                                       # door head
	_wr(pt, T, -3.75, 3.75, r1 + 0.01, 3.02, 3.26, TEAMG, true)
	var open: Array = [false, true, false, true, false, true]
	var suit: Array = [false, true, false, true, false, false]
	for i in 6:
		var f0 := -3.66 + i * 1.235
		var fc := f0 + 0.573
		M.dpx(pt, T, Vector3(fc, r1 + 0.03, 3.14), LENS if open[i] else RED, Vector3(0, 1, 0))  # status lamp
		for s: float in [-0.3, 0.3]:
			M.dline(gr, T, Vector3(fc + s, r1, 0.15), Vector3(fc + s, 0.75, 0.15), STEEL, Vector3(0, 0, 1))   # rack rails
		if not open[i]:
			L.bx(pt, T, f0, f0 + 1.146, r1 - 0.1, r1 - 0.02, 0.12, 2.95, L.rp(Color8(84, 90, 98)))
			_wr(pt, T, f0, f0 + 1.146, r1 - 0.02, 0.12, 2.95, Color8(84, 90, 98))
			for k in 8:
				M.dline(pt, T, Vector3(f0, r1, 0.4 + k * 0.32), Vector3(f0 + 1.146, r1, 0.4 + k * 0.32), Color8(124, 130, 138), Vector3(0, 1, 0))
			M.dline(pt, T, Vector3(f0, r1, 0.16), Vector3(f0 + 1.146, r1, 0.16), HAZ, Vector3(0, 1, 0))
		elif suit[i]:
			L.bx(pt, T, fc - 0.45, fc + 0.45, r1 - 0.3, 0.7, 0.12, 0.26, L.rp(STEEL_D))          # rack slid out
			L.rod(pt, T, Vector3(fc, -0.35, 0.26), Vector3(fc, -0.35, 2.85), 0.06, L.rp(OCHRE), 4)
			L.rod(pt, T, Vector3(fc, -0.35, 2.8), Vector3(fc, 0.1, 2.8), 0.05, L.rp(OCHRE), 4)
			_suit_fig(pt, M.sub(T, Vector3(fc, 0.15, 0.26), PI * 0.5), 0.0, 0.0, 0.0)
	for i in 3:
		L.bx(pt, T, -3.2 + i * 2.5, -2.2 + i * 2.5, -3.2, -2.3, top + 0.14, top + 0.75, L.rp(CGD))   # coolers
		_disc(pt, T, Vector3(-2.7 + i * 2.5, -2.75, top + 0.75), 0.34, DARK, 10)
	L.bx(pt, T, -3.7, 3.7, -1.5, -1.2, top + 0.14, top + 0.3, L.rp(STEEL_D))                # cable tray
	L.rod(pt, T, Vector3(-3.5, -3.3, top), Vector3(-3.5, -3.3, top + 1.0), 0.05, L.rp(STEEL_D), 3)
	M.dpx(pt, T, Vector3(-3.5, -3.3, top + 1.1), RED)
	var mr := M.part(S, 2)
	var oc: Array = L.rp(OCHRE)
	for f: float in [-3.6, 3.6]:
		L.rod(mr, T, Vector3(f, 0.2, 0.12), Vector3(f, 0.2, 3.9), 0.1, oc, 5)                 # monorail posts
		L.beam(mr, T, Vector3(f, 0.2, 3.75), Vector3(f, -0.6, 3.75), 0.16, 0.2, oc)
	L.beam(mr, T, Vector3(-3.7, 0.2, 3.95), Vector3(3.7, 0.2, 3.95), 0.24, 0.34, oc)        # monorail along the row
	L.bx(mr, T, 2.75, 3.25, 0.0, 0.4, 3.5, 3.78, L.rp(DARK))                                # trolley
	M.dline(mr, T, Vector3(3.0, 0.2, 3.5), Vector3(3.0, 0.2, 2.85), Color8(30, 30, 30))
	_suit_fig(mr, M.sub(T, Vector3(3.0, 0.2, 0.4), PI * 0.5), 0.0, 0.0, 0.0)                # a suit on its way to the pick-up point
	_top(gr, T, 2.2, 3.7, 1.0, 2.6, 0.12, Color8(58, 60, 60))                               # pick-up point
	for e: Array in [[2.2, 1.0, 3.7, 1.0], [3.7, 1.0, 3.7, 2.6], [3.7, 2.6, 2.2, 2.6], [2.2, 2.6, 2.2, 1.0]]:
		M.dline(gr, T, Vector3(e[0], e[1], 0.15), Vector3(e[2], e[3], 0.15), HAZ, Vector3(0, 0, 1))
	for f: float in [-3.4, -1.0]:
		L.cylz(mr, T, f, 3.5, 0.12, 0.95, 0.12, L.rp(HAZ), 6)


## Cage Dock: drive-through set-down lanes for the Suit Cage Truck, laid out like the ground slots of a straddle
## carrier yard. The truck drives straight in over a low cradle, lowers its pod onto it and drives out the far end:
## nothing stands across a lane and nothing is taller than the truck's belly. Steel wheel guides funnel it in, a low
## service post between the lanes plugs into each pod, a signal lamp at each entry. One pod is drawn set down; the
## truck is in the other lane arriving with the next.
static func cage_dock(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	var pt := M.part(S, 1)
	for rc: float in [-1.9, 1.9]:
		_top(gr, T, -3.75, 3.75, rc - 1.0, rc + 1.0, 0.12, Color8(60, 64, 64))                 # pod strip
		for s: float in [-1.0, 1.0]:
			_top(gr, T, -3.75, 3.75, rc + s * 1.55 - 0.3, rc + s * 1.55 + 0.3, 0.12, ASPH)       # wheel paths
			L.bx(pt, T, -3.3, 2.6, rc + s * 1.12 - 0.06, rc + s * 1.12 + 0.06, 0.12, 0.34, L.rp(HAZ))   # wheel guides
			L.beam(pt, T, Vector3(2.6, rc + s * 1.12, 0.23), Vector3(3.6, rc + s * 0.8, 0.23), 0.1, 0.22, L.rp(HAZ))   # entry funnel
		for f: float in [-1.3, 1.3]:
			L.bx(pt, T, f - 0.3, f + 0.3, rc - 0.8, rc + 0.8, 0.12, 0.5, L.rp(CONC), Vector3(0.05, 0.05, 0.2))   # cradle
			_top(pt, T, f - 0.2, f + 0.2, rc - 0.45, rc + 0.45, 0.5, DARK)
			for s: float in [-1.0, 1.0]:
				L.cylz(pt, T, f, rc + s * 0.72, 0.5, 0.75, 0.07, L.rp(STEEL), 5, {}, 0.02)         # locating pins
		for i in 3:                                                                           # way-in arrows
			var af := 3.4 - i * 0.5
			M.dline(gr, T, Vector3(af, rc - 0.3, 0.15), Vector3(af - 0.3, rc, 0.15), WHITE, Vector3(0, 0, 1))
			M.dline(gr, T, Vector3(af, rc + 0.3, 0.15), Vector3(af - 0.3, rc, 0.15), WHITE, Vector3(0, 0, 1))
	L.bx(pt, T, -0.5, 0.5, -0.16, 0.16, 0.12, 1.05, L.rp(CGD))                              # service post between the lanes
	_top(pt, T, -0.4, 0.4, -0.12, 0.12, 1.05, TEAMG, true)
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.0, s * 0.16, 0.9), Vector3(0.0, s * 0.95, 0.9), 0.05, L.rp(Color8(84, 110, 128)), 4)   # umbilical arms
		M.dpx(pt, T, Vector3(0.0, s * 0.97, 0.9), HOT)
	L.rod(pt, T, Vector3(3.6, 0.0, 0.12), Vector3(3.6, 0.0, 1.5), 0.05, L.rp(STEEL_D), 3)   # entry signal
	M.dpx(pt, T, Vector3(3.62, 0.0, 1.6), LENS)
	M.dpx(pt, T, Vector3(3.62, 0.0, 1.45), RED)
	var cap := M.part(S, 1)
	var rc2 := 1.9
	var zc := 1.5
	L.cylf(cap, T, -1.9, 1.9, 1.0, zc, L.rp(PALE), 14, {}, -1.0, rc2)                       # a pod set down on its cradle
	L.cylf(cap, T, 1.9, 2.35, 1.0, zc, L.rp(PALE), 14, {}, 0.55, rc2)
	L.cylf(cap, T, -2.35, -1.9, 0.55, zc, L.rp(PALE), 14, {}, 1.0, rc2)
	for f: float in [-1.3, 1.3]:
		L.ring(cap, T, f, zc, 1.0, DARK, 20, rc2)
		L.ring(cap, T, f + 0.08, zc, 1.0, DARK, 20, rc2)
	M.dpoly(cap, T, [Vector3(-0.6, rc2 + 1.02, zc - 0.1), Vector3(0.6, rc2 + 1.02, zc - 0.1), Vector3(0.6, rc2 + 0.9, zc + 0.45), Vector3(-0.6, rc2 + 0.9, zc + 0.45)],
		Color8(28, 30, 32), Vector3(0, 1, 0.3))
	for i in 5:
		M.dline(cap, T, Vector3(-0.5 + i * 0.25, rc2 + 1.03, zc - 0.1), Vector3(-0.5 + i * 0.25, rc2 + 0.91, zc + 0.45), STEEL, Vector3(0, 1, 0.3))
	M.dpx(cap, T, Vector3(2.36, rc2, zc), AMBER, Vector3(1, 0, 0))
	V.cage_truck(S, M.sub(T, Vector3(0.6, -1.9, 0.12)))                                     # the truck driving in with the next pod


## Bulwark APC Shed: hardened vehicle pen. Thick concrete walls and a slab roof under a layer of earth, open at the
## front, one side wall cut short so the crew can get at the hull; the APC backs in and stands nose-out with its
## shield clear of the roof, ready to drive straight off. After hardened vehicle shelters and tank pens.
static func apc_shed(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3)
	_top(gr, T, -5.0, 5.8, -3.9, 3.9, 0.12, Color8(92, 94, 92))
	for s: float in [-1.0, 1.0]:
		M.dline(gr, T, Vector3(1.8, s * 3.6, 0.15), Vector3(5.8, s * 3.6, 0.15), HAZ, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	L.bx(pt, T, -5.8, -5.0, -4.9, 4.9, 0.0, 4.4, L.rp(CONC))                                # back wall
	L.bx(pt, T, -5.0, 1.4, -4.9, -3.9, 0.0, 4.4, L.rp(CONC))                                # far side wall
	L.bx(pt, T, -5.0, -1.4, 3.9, 4.9, 0.0, 4.4, L.rp(CONC), Vector3(0.0, 0.0, 0.0))         # near side wall, cut short
	L.bx(pt, T, 0.6, 1.4, 3.9, 4.9, 0.0, 4.4, L.rp(CONC))                                   # front pier
	_wf(pt, T, -5.0, -3.9, 3.9, 0.12, 4.4, Color8(56, 60, 60))                              # shaded inside faces
	_wr(pt, T, -5.0, 1.4, -3.9, 0.12, 4.4, Color8(66, 70, 70))
	for z: float in [1.5, 3.0]:
		M.dline(pt, T, Vector3(-4.98, -3.9, z), Vector3(-4.98, 3.9, z), Color8(44, 48, 48), Vector3(1, 0, 0))   # shutter-board lines
	for r: float in [-2.5, 0.0, 2.5]:
		M.dpx(pt, T, Vector3(-4.97, r, 4.1), HOT, Vector3(1, 0, 0))
	L.bx(pt, T, -5.8, 1.9, -5.2, 5.2, 4.4, 5.3, L.rp(CONC_D))                               # roof slab
	L.bx(pt, T, -5.7, 1.2, -5.0, 5.0, 5.3, 5.8, L.rp(EARTH), Vector3(0.5, 0.4, 0.5))        # earth cover
	for i in 13:
		_wf(pt, T, 1.9, -5.2 + i * 0.8, -4.4 + i * 0.8, 4.4, 4.62, HAZ if i % 2 == 0 else DARK)
	_wf(pt, T, 1.9, -1.5, 1.5, 4.72, 5.22, TEAMG, true)
	for r: float in [-4.4, 4.4]:
		_wf(pt, T, 1.4, r - 0.3, r + 0.3, 0.12, 0.9, HAZ)
	L.cylz(pt, T, -3.0, 2.6, 5.8, 6.5, 0.4, L.rp(STEEL_D), 8)                               # exhaust extract cowl
	L.cylz(pt, T, -3.0, 2.6, 6.5, 6.7, 0.6, L.rp(DARK), 8)
	V.apc(S, M.sub(T, Vector3(-0.7, 0.0, 0.12)))
	var kit := M.part(S, 1)
	for i in 3:
		L.cylz(kit, T, 3.4, 4.9, 0.12 + i * 0.3, 0.4 + i * 0.3, 0.45, L.rp(DARK), 10)          # spare road wheels
	_disc(kit, T, Vector3(3.4, 4.9, 1.0), 0.2, STEEL, 8)
	L.bx(kit, T, 4.4, 5.5, 4.3, 5.5, 0.12, 0.75, L.rp(CGD))                                 # track-link crate
	for i in 3:
		L.cylz(kit, T, 3.0 + i * 0.7, -4.9, 0.12, 1.0, 0.3, L.rp(Color8(132, 60, 50) if i == 1 else CGD), 8)   # drums
	_lamp(kit, T, 5.5, -5.5, 3.0)


## Ward Coach House: field maintenance bay. An open steel portal-frame shed with a mono-pitch roof and cladding on the
## two back sides only, an overhead travelling crane, and a Ward Coach up on four column lifts with a power pack
## hanging from the hook over its bonnet. Lean-to workshop, tyre rack, oil tank and drums alongside. After military
## vehicle maintenance facilities and the mobile column lifts used on MRAP-class trucks.
static func coach_house(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3)
	_top(gr, T, -5.5, 3.6, -5.2, 1.3, 0.12, Color8(98, 100, 98))
	for e: Array in [[-5.5, 3.6, 1.3, 1.3], [3.6, 3.6, -5.2, 1.3]]:
		M.dline(gr, T, Vector3(e[0], e[2], 0.15), Vector3(e[1], e[3], 0.15), HAZ, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	_iso(pt, T, -5.75, -5.5, -5.45, 1.5, 0.12, 6.0, CGH)                                    # back cladding
	_iso(pt, T, -5.5, 3.6, -5.45, -5.25, 0.12, 6.7, CGH)                                    # far side cladding
	var st: Array = L.rp(OCHRE)
	for f: float in [-5.35, -0.9, 3.5]:
		L.bx(pt, T, f - 0.14, f + 0.14, 1.26, 1.54, 0.12, 5.85, st)                           # portal columns
		L.bx(pt, T, f - 0.14, f + 0.14, -5.2, -4.92, 0.12, 6.6, st)
	L.beam(pt, T, Vector3(-5.5, 1.25, 4.9), Vector3(3.6, 1.25, 4.9), 0.2, 0.3, st)          # crane rails
	L.beam(pt, T, Vector3(-5.5, -4.95, 4.9), Vector3(3.6, -4.95, 4.9), 0.2, 0.3, st)
	L.bx(pt, T, -5.4, -4.6, -4.6, -0.2, 0.12, 1.0, L.rp(CGD))                               # workbench
	L.bx(pt, T, -5.4, -4.8, -4.4, -3.2, 1.0, 2.1, L.rp(RED))                                # tool cabinet
	var ln := M.part(S, 1)
	L.bx(ln, T, -5.75, -1.6, 1.55, 5.6, 0.12, 3.1, L.rp(CONC))                              # lean-to workshop
	L.bx(ln, T, -5.8, -1.45, 1.5, 5.75, 3.1, 3.3, L.rp(ROOF))
	_wf(ln, T, -1.6, 2.0, 2.9, 0.12, 2.2, DARK)
	_wf(ln, T, -1.6, 3.5, 5.2, 1.3, 2.3, GLASS)
	_wr(ln, T, -5.0, -3.4, 5.6, 1.3, 2.3, GLASS)
	_wr(ln, T, -2.9, -2.0, 5.6, 0.12, 2.2, DARK)
	L.bx(ln, T, -4.6, -3.4, 2.6, 3.8, 3.3, 3.85, L.rp(CGD))
	var yd := M.part(S, 1)
	for i in 3:                                                                             # tyre rack
		L.cylr(yd, T, 0.2 + i * 1.5, 0.8, 4.7, 5.2, 0.68, L.rp(DARK), 12)
		var hub: Array = []
		for k in 8:
			hub.append(Vector3(0.2 + i * 1.5 + cos(TAU * k / 8.0) * 0.3, 5.22, 0.8 + sin(TAU * k / 8.0) * 0.3))
		M.dpoly(yd, T, hub, STEEL, Vector3(0, 1, 0))
	L.rod(yd, T, Vector3(-0.6, 5.3, 0.12), Vector3(-0.6, 5.3, 1.7), 0.05, L.rp(STEEL_D), 3)
	L.rod(yd, T, Vector3(4.0, 5.3, 0.12), Vector3(4.0, 5.3, 1.7), 0.05, L.rp(STEEL_D), 3)
	L.rod(yd, T, Vector3(-0.6, 5.3, 1.7), Vector3(4.0, 5.3, 1.7), 0.05, L.rp(STEEL_D), 3)
	L.cylf(yd, T, -1.0, 1.2, 0.6, 0.95, L.rp(PALE), 10, {}, -1.0, 2.6)                      # oil tank on a cradle
	L.bx(yd, T, -0.8, 1.0, 2.2, 3.0, 0.12, 0.4, L.rp(STEEL_D))
	for i in 3:
		L.cylz(yd, T, 2.2 + i * 0.7, 2.4, 0.12, 1.0, 0.3, L.rp(Color8(60, 84, 120) if i != 1 else Color8(132, 60, 50)), 8)
	var cx := -0.4
	var cr := -1.95
	for f: float in [1.55, -2.55]:                                                          # column lifts under the wheels
		for s: float in [-1.0, 1.0]:
			L.bx(yd, T, cx + f - 0.2, cx + f + 0.2, cr + s * 1.85 - 0.2, cr + s * 1.85 + 0.2, 0.12, 2.3, L.rp(HAZ))
			L.bx(yd, T, cx + f - 0.3, cx + f + 0.3, cr + s * 1.85 - 0.3, cr + s * 1.85 + 0.3, 0.12, 0.3, L.rp(DARK))
	V.coach(S, M.sub(T, Vector3(cx, cr, 0.75)))
	var rf := M.part(S, 2)
	L.beam(rf, T, Vector3(2.2, -5.0, 5.3), Vector3(2.2, 1.3, 5.3), 0.4, 0.45, L.rp(HAZ))    # crane bridge
	L.bx(rf, T, 1.9, 2.5, cr - 0.3, cr + 0.3, 4.75, 5.1, L.rp(DARK))                        # hoist
	M.dline(rf, T, Vector3(2.2, cr, 4.75), Vector3(2.2, cr, 4.3), Color8(30, 30, 30))
	L.bx(rf, T, 1.6, 2.8, cr - 0.5, cr + 0.5, 3.5, 4.3, L.rp(STEEL_D))                      # power pack on the hook
	L.cylf(rf, T, 1.5, 1.6, 0.3, 3.9, L.rp(DARK), 8, {}, -1.0, cr)
	M.dline(rf, T, Vector3(2.82, cr - 0.4, 3.9), Vector3(2.82, cr + 0.4, 3.9), OCHRE, Vector3(1, 0, 0))
	L.beam(rf, T, Vector3(-1.0, -5.6, 6.95), Vector3(-1.0, 1.75, 5.98), 9.6, 0.18, L.rp(ROOF))   # mono-pitch roof
	M.dpoly(rf, T, [Vector3(-4.6, -3.2, 6.75), Vector3(-3.0, -3.2, 6.75), Vector3(-3.0, -1.2, 6.49), Vector3(-4.6, -1.2, 6.49)], TEAMG, Vector3(0, 0.13, 1), true)
	for f: float in [-3.0, 0.0, 3.0]:
		M.dline(rf, T, Vector3(f, -5.5, 7.05), Vector3(f, 1.7, 6.1), Color8(52, 56, 60), Vector3(0, 0.13, 1))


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


## Mule Stall: loading dock built round the Exo Mule. A concrete dock exactly as high as a mule's cargo deck (1.4 m),
## so a load rolls off the dock's roller conveyors straight onto its back; three stalls with painted hoof marks, rails
## and a charging post each; an overhead rail hoist for the heavy cases; a canopy over the stores. After the charging
## stations of real robot dogs (Vision 60) and ordinary truck loading docks.
static func mule_stall(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.75, -1.6, -3.75, 3.75, 0.12, 1.4, L.rp(CONC))                            # dock at mule-back height
	M.dline(pt, T, Vector3(-1.58, -3.75, 1.38), Vector3(-1.58, 3.75, 1.38), HAZ, Vector3(1, 0, 0))
	for rc: float in [-2.5, 0.0, 2.5]:
		_wf(pt, T, -1.6, rc - 0.55, rc + 0.55, 0.7, 1.2, DARK)                                 # rubber bumper
		_top(pt, T, -3.0, -1.6, rc - 0.42, rc + 0.42, 1.4, STEEL_D)                            # roller conveyor
		for i in 6:
			M.dline(pt, T, Vector3(-2.9 + i * 0.24, rc - 0.4, 1.43), Vector3(-2.9 + i * 0.24, rc + 0.4, 1.43), PALE, Vector3(0, 0, 1))
		_top(gr, T, -1.55, 1.6, rc - 0.8, rc + 0.8, 0.12, Color8(60, 64, 64))                  # stall pad
		M.dline(gr, T, Vector3(1.6, rc - 0.8, 0.15), Vector3(1.6, rc + 0.8, 0.15), HAZ, Vector3(0, 0, 1))
		for sf: float in [-0.8, 0.9]:
			for sr: float in [-0.6, 0.6]:
				_top(gr, T, -0.25 + sf - 0.14, -0.25 + sf + 0.14, rc + sr - 0.14, rc + sr + 0.14, 0.13, HAZ)   # hoof marks
	for r: float in [-3.7, -1.25, 1.25, 3.7]:                                               # stall rails and charging posts
		L.rod(pt, T, Vector3(-1.5, r, 0.12), Vector3(-1.5, r, 1.0), 0.05, L.rp(STEEL_D), 4)
		L.rod(pt, T, Vector3(1.4, r, 0.12), Vector3(1.4, r, 1.0), 0.05, L.rp(STEEL_D), 4)
		L.rod(pt, T, Vector3(-1.5, r, 1.0), Vector3(1.4, r, 1.0), 0.05, L.rp(STEEL), 4)
		L.rod(pt, T, Vector3(-1.5, r, 0.55), Vector3(1.4, r, 0.55), 0.04, L.rp(STEEL), 3)
	for r: float in [-1.25, 1.25, 3.7]:
		L.bx(pt, T, 1.25, 1.55, r - 0.16, r + 0.16, 1.0, 1.5, L.rp(CGD))
		M.dpx(pt, T, Vector3(1.57, r, 1.3), CYAN, Vector3(1, 0, 0))
	L.bx(pt, T, -3.7, -3.1, -3.6, -1.2, 1.4, 2.5, L.rp(DARK))                               # battery swap rack
	for i in 4:
		for j in 2:
			M.dpx(pt, T, Vector3(-3.08, -3.4 + i * 0.55, 1.75 + j * 0.45), CYAN, Vector3(1, 0, 0))
	L.bx(pt, T, -3.7, -3.1, -0.6, 0.6, 1.4, 2.2, L.rp(WOOD))                                # stores
	L.bx(pt, T, -3.7, -3.2, 0.9, 1.9, 1.4, 1.95, L.rp(CGH))
	L.bx(pt, T, -3.6, -3.1, 2.3, 3.5, 1.4, 2.3, L.rp(WOOD))
	L.bx(pt, T, -2.6, -1.75, 2.1, 2.9, 1.4, 1.95, L.rp(CGH))                                # a case on the conveyor, ready to roll on
	var hs := M.part(S, 2)
	var st: Array = L.rp(OCHRE)
	for r: float in [-3.7, 3.7]:
		L.rod(hs, T, Vector3(-0.7, r, 0.12), Vector3(-0.7, r, 4.0), 0.1, st, 5)               # hoist posts
	L.beam(hs, T, Vector3(-0.7, -3.8, 4.05), Vector3(-0.7, 3.8, 4.05), 0.22, 0.3, st)       # hoist rail
	L.bx(hs, T, -0.9, -0.5, 2.3, 2.7, 3.65, 3.95, L.rp(DARK))                               # trolley
	for s: float in [-0.3, 0.3]:
		M.dline(hs, T, Vector3(-0.7, 2.5, 3.65), Vector3(-0.7 + s, 2.5, 2.75), Color8(30, 30, 30))
	L.bx(hs, T, -1.2, -0.2, 2.08, 2.92, 2.1, 2.75, L.rp(WOOD))                              # crate coming down into the empty stall
	M.dline(hs, T, Vector3(-0.18, 2.08, 2.42), Vector3(-0.18, 2.92, 2.42), DARK, Vector3(1, 0, 0))
	var cn := M.part(S, 2)
	for f: float in [-3.65, -1.7]:
		for r: float in [-3.6, 3.6]:
			L.rod(cn, T, Vector3(f, r, 1.4), Vector3(f, r, 4.2 if f > -2.0 else 4.6), 0.06, L.rp(STEEL_D), 4)
	L.beam(cn, T, Vector3(-3.95, 0.0, 4.72), Vector3(-1.3, 0.0, 4.22), 7.7, 0.14, L.rp(ROOF))   # canopy over the stores
	M.dpoly(cn, T, [Vector3(-3.4, -0.8, 4.72), Vector3(-2.2, -0.8, 4.49), Vector3(-2.2, 0.8, 4.49), Vector3(-3.4, 0.8, 4.72)], TEAMG, Vector3(0.18, 0, 1), true)
	V.mule(S, M.sub(T, Vector3(-0.25, 0.0, 0.12)))
	V.mule(S, M.sub(T, Vector3(-0.25, -2.5, 0.12)))


## UGV Nest: robot garage in two standard 20 ft shipping containers (6.06 x 2.44 x 2.59 m, end opening 2.34 x 2.28 m)
## with drop ramps, after the way ground robots of the THeMIS class are shipped and housed. A third container sits
## crosswise on top as the control cabin, its overhang carried on posts, reached by a proper steel stair with
## handrails to a landing at its door; link mast and dish on the roof. One robot is rolling out.
static func ugv_nest(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	for r0: float in [-3.75, -1.2]:
		_iso(pt, T, -3.8, 2.26, r0, r0 + 2.44, 0.12, 2.71, CGH)                               # garage container
		_wf(pt, T, 2.26, r0 + 0.05, r0 + 2.39, 0.28, 2.56, HOLE)
		_wf(pt, T, 2.26, r0 + 0.05, r0 + 2.39, 2.36, 2.56, STEEL_D)                           # rolled-up shutter
		M.prism(pt, T, [Vector3(2.26, r0 + 0.1, 0.28), Vector3(3.7, r0 + 0.1, 0.12), Vector3(3.7, r0 + 0.1, 0.2), Vector3(2.26, r0 + 0.1, 0.38)], Vector3(0, 2.24, 0),
			L.rp(STEEL_D))                                                                   # drop ramp
		for i in 4:
			M.dline(pt, T, Vector3(2.5 + i * 0.32, r0 + 0.15, 0.37 - i * 0.045), Vector3(2.5 + i * 0.32, r0 + 2.3, 0.37 - i * 0.045), HAZ, Vector3(0.1, 0, 1))
		M.dpx(pt, T, Vector3(2.29, r0 + 0.3, 1.4), CYAN, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(2.29, r0 + 2.14, 1.4), CYAN, Vector3(1, 0, 0))
	V.net_ugv(S, M.sub(T, Vector3(2.75, 0.02, 0.3)))                                        # rolling out
	L.bx(pt, T, 0.2, 1.6, -3.3, -2.2, 2.71, 3.3, L.rp(CGD))                                 # air-conditioning unit on the roof
	for i in 3:
		M.dline(pt, T, Vector3(1.62, -3.2, 2.85 + i * 0.14), Vector3(1.62, -2.3, 2.85 + i * 0.14), HOLE, Vector3(1, 0, 0))
	var cb := M.part(S, 2)
	_iso(cb, T, -3.7, -1.26, -3.75, 2.31, 2.71, 5.3, SLATE)                                 # control cabin, crosswise
	for r: float in [2.25]:
		for f: float in [-3.62, -1.34]:
			L.rod(cb, T, Vector3(f, r, 0.12), Vector3(f, r, 2.71), 0.07, L.rp(STEEL_D), 4)       # posts under the overhang
	_wf(cb, T, -1.26, -3.35, 0.85, 3.75, 4.75, GLASS)
	for r: float in [-2.3, -1.25, -0.2]:
		M.dline(cb, T, Vector3(-1.23, r, 3.75), Vector3(-1.23, r, 4.75), SLATE, Vector3(1, 0, 0))
	_wf(cb, T, -1.26, 1.38, 2.2, 2.71, 4.75, DARK)                                          # door, 2 m high
	M.dpx(cb, T, Vector3(-1.23, 1.8, 4.2), GLASS, Vector3(1, 0, 0))
	_wr(cb, T, -3.1, -1.9, 2.31, 3.75, 4.75, GLASS)
	_top(cb, T, -3.3, -1.7, -1.0, 0.6, 5.3, TEAMG, true)
	var sr: Array = L.rp(STEEL_D)
	L.bx(cb, T, -1.26, -0.3, 1.3, 2.3, 2.6, 2.71, sr)                                       # landing
	for r: float in [1.36, 2.24]:
		L.beam(cb, T, Vector3(-0.3, r, 2.6), Vector3(2.9, r, 0.2), 0.07, 0.2, sr)             # stair stringers, 37 degrees
		L.rod(cb, T, Vector3(-0.3, r, 3.7), Vector3(2.9, r, 1.3), 0.035, L.rp(STEEL), 3)      # handrails
		for t: float in [0.0, 0.5, 1.0]:
			L.rod(cb, T, Vector3(-0.3 + 3.2 * t, r, 2.66 - 2.4 * t), Vector3(-0.3 + 3.2 * t, r, 3.7 - 2.4 * t), 0.035, L.rp(STEEL), 3)
	for i in 13:
		var t := (i + 0.5) / 13.0
		M.dline(cb, T, Vector3(-0.3 + 3.2 * t, 1.4, 2.68 - 2.4 * t), Vector3(-0.3 + 3.2 * t, 2.2, 2.68 - 2.4 * t), PALE, Vector3(0, 0, 1))   # treads
	L.rod(cb, T, Vector3(-1.26, 2.28, 3.75), Vector3(-0.3, 2.28, 3.75), 0.035, L.rp(STEEL), 3)
	L.rod(cb, T, Vector3(-1.2, 2.28, 2.71), Vector3(-1.2, 2.28, 3.75), 0.035, L.rp(STEEL), 3)
	_lattice(cb, T, -2.5, -2.9, 5.3, 8.7, 0.35, 0.15)
	for z: float in [7.5, 8.1, 8.7]:
		M.dline(cb, T, Vector3(-2.5, -3.5, z), Vector3(-2.5, -2.3, z), DARK)
	M.dpx(cb, T, Vector3(-2.5, -2.9, 8.9), RED)
	L.cylz(cb, T, -2.4, 1.3, 5.3, 5.7, 0.1, L.rp(STEEL_D), 5)
	M.cyl(cb, T, Vector3(-2.25, 1.3, 6.05), Vector3(0.7, 0.2, 0.7), 0.6, 0.08, 10, L.rp(PALE), {})   # dish


## Drone Cage: launch-and-recovery tower, a stack of drone-in-a-box docks. Forty-two drawer cells on the two working
## faces, each a tray that slides out with its quadcopter and launches it; drones come home to the roof deck, ride
## the core lift down, get a fresh battery from the swap room in the base and are put back in a cell. Launching from
## the sides and landing on top means it can do both at once. Roof deck with landing marks, lift hatch and safety
## net; link mast and flat radar; battery store and door in the plinth.
static func drone_cage(S: Array, T: Dictionary) -> void:
	_slab(S, T, 2)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.7, 2.7, -2.7, 2.7, 0.0, 1.5, L.rp(CONC), Vector3(0.2, 0.2, 0.2))         # plinth: battery swap room
	_wr(pt, T, -0.5, 0.5, 2.52, 0.12, 1.35, DARK)
	_wf(pt, T, 2.52, -1.9, -0.3, 0.3, 1.2, CGD)
	for i in 4:
		M.dpx(pt, T, Vector3(2.55, -1.7 + i * 0.42, 0.9), CYAN, Vector3(1, 0, 0))              # battery chargers
	var R := 1.75
	var top := 9.4
	L.bx(pt, T, -R, R, -R, R, 1.5, top, L.rp(CGH))                                          # tower
	var tray := M.part(S, 2)
	var outs: Array = [[0, 1], [0, 5], [1, 3], [2, 0], [2, 6], [3, 4], [4, 2], [5, 5], [5, 0]]
	for face in 2:
		for col in 3:
			for row in 7:
				var u := -1.1 + col * 1.1
				var z := 2.05 + row * 1.05
				var k := face * 3 + col
				var is_out := false
				for e: Array in outs:
					if e[0] == k and e[1] == row:
						is_out = true
				if face == 0:
					_wf(pt, T, R, u - 0.45, u + 0.45, z - 0.35, z + 0.4, HOLE if is_out else Color8(52, 56, 58))
					if is_out:
						L.bx(tray, T, R, R + 1.0, u - 0.42, u + 0.42, z - 0.35, z - 0.27, L.rp(STEEL_D))
						if (k + row) % 3 != 0:
							_quad(tray, T, Vector3(R + 0.55, u, z - 0.27))
					else:
						M.dpx(pt, T, Vector3(R + 0.03, u + 0.34, z + 0.28), LENS, Vector3(1, 0, 0))
				else:
					_wr(pt, T, u - 0.45, u + 0.45, R, z - 0.35, z + 0.4, HOLE if is_out else Color8(52, 56, 58))
					if is_out:
						L.bx(tray, T, u - 0.42, u + 0.42, R, R + 1.0, z - 0.35, z - 0.27, L.rp(STEEL_D))
						if (k + row) % 3 != 0:
							_quad(tray, T, Vector3(u, R + 0.55, z - 0.27))
					else:
						M.dpx(pt, T, Vector3(u + 0.34, R + 0.03, z + 0.28), LENS, Vector3(0, 1, 0))
	_wf(pt, T, R, -R, R, 1.5, 1.62, HAZ)
	_wr(pt, T, -R, R, R, 1.5, 1.62, HAZ)
	var dk := M.part(S, 2)
	L.bx(dk, T, -2.5, 2.5, -2.5, 2.5, top, top + 0.25, L.rp(CGD))                           # roof deck
	var dz := top + 0.25
	_top(dk, T, -2.3, 2.3, -2.3, 2.3, dz, Color8(58, 78, 66))
	_wf(dk, T, 2.5, -1.2, 1.2, top + 0.02, top + 0.23, TEAMG, true)
	_top(dk, T, -0.7, 0.7, -0.7, 0.7, dz + 0.01, HOLE)                                      # lift hatch
	for e: Array in [[-0.7, -0.7, 0.7, -0.7], [0.7, -0.7, 0.7, 0.7], [0.7, 0.7, -0.7, 0.7], [-0.7, 0.7, -0.7, -0.7]]:
		M.dline(dk, T, Vector3(e[0], e[1], dz + 0.03), Vector3(e[2], e[3], dz + 0.03), HAZ, Vector3(0, 0, 1))
	for e: Array in [[1.5, 1.5], [1.5, -1.5], [-1.5, 1.5]]:                                 # landing marks
		for q: Array in [[-0.4, -0.4, 0.4, -0.4], [0.4, -0.4, 0.4, 0.4], [0.4, 0.4, -0.4, 0.4], [-0.4, 0.4, -0.4, -0.4]]:
			M.dline(dk, T, Vector3(e[0] + q[0], e[1] + q[1], dz + 0.03), Vector3(e[0] + q[2], e[1] + q[3], dz + 0.03), WHITE, Vector3(0, 0, 1))
	_quad(dk, T, Vector3(1.5, 1.5, dz))
	_quad(dk, T, Vector3(1.5, -1.5, dz + 1.6))                                              # one coming in to land
	_quad(dk, T, Vector3(3.6, 0.2, 6.4))                                                    # one just launched
	_quad(dk, T, Vector3(-0.4, 3.9, 8.3))
	var net := Color(0.75, 0.75, 0.7, 0.4)
	M.dpoly(dk, T, [Vector3(2.5, -2.5, top + 0.1), Vector3(2.5, 2.5, top + 0.1), Vector3(3.0, 3.0, top + 0.4), Vector3(3.0, -2.5, top + 0.4)], net, Vector3(0, 0, 1))
	M.dpoly(dk, T, [Vector3(-2.5, 2.5, top + 0.1), Vector3(2.5, 2.5, top + 0.1), Vector3(3.0, 3.0, top + 0.4), Vector3(-2.5, 3.0, top + 0.4)], net, Vector3(0, 0, 1))
	M.dline(dk, T, Vector3(3.0, -2.5, top + 0.4), Vector3(3.0, 3.0, top + 0.4), STEEL)
	M.dline(dk, T, Vector3(-2.5, 3.0, top + 0.4), Vector3(3.0, 3.0, top + 0.4), STEEL)
	for e: Array in [[2.4, 2.4], [2.4, -2.4], [-2.4, 2.4]]:
		M.dpx(dk, T, Vector3(e[0], e[1], dz + 0.06), LENS)
	_lattice(dk, T, -1.9, -1.9, dz, 12.6, 0.3, 0.12)
	L.bx(dk, T, -1.82, -1.72, -2.4, -1.4, 11.0, 12.0, L.rp(PALE))                           # flat radar
	M.dline(dk, T, Vector3(-1.9, -2.3, 12.4), Vector3(-1.9, -1.5, 12.4), DARK)
	M.dpx(dk, T, Vector3(-1.9, -1.9, 12.8), RED)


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


## Seismic Bay: listening station. A low earth-topped concrete instrument bay (the recorder room and the crawler's
## service door) with solar panels and a telemetry mast, wired to a line of white borehole sensor vaults sunk in the
## ground, plus a steel calibration plate. After seismic vault and borehole stations and the buried sensor lines used
## for tunnel detection.
static func seismic_bay(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2, EARTH)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.75, 0.2, -3.75, -0.5, 0.0, 2.9, L.rp(CONC))                              # instrument bay
	L.bx(pt, T, -3.85, 0.4, -3.85, -0.3, 2.9, 3.15, L.rp(CONC_D))
	L.bx(pt, T, -3.6, -0.1, -3.6, -0.7, 3.15, 3.5, L.rp(EARTH), Vector3(0.35, 0.35, 0.35))  # earth insulation on the roof
	_door_f(pt, T, 0.2, -3.3, -1.0, 2.4)
	_wf(pt, T, 0.2, -3.3, -1.0, 2.45, 2.7, HAZ)
	_wr(pt, T, -3.0, -2.2, -0.5, 0.12, 2.1, DARK)
	_wr(pt, T, -1.6, -0.3, -0.5, 1.3, 2.0, TEAMG, true)
	M.dpx(pt, T, Vector3(-1.9, -0.47, 2.3), AMBER, Vector3(0, 1, 0))
	var sol := Color8(40, 56, 92)
	for r0: float in [-3.3, -1.9]:                                                          # solar panels
		M.dpoly(pt, T, [Vector3(-0.6, r0, 3.55), Vector3(-0.6, r0 + 1.2, 3.55), Vector3(-2.0, r0 + 1.2, 4.2), Vector3(-2.0, r0, 4.2)], sol, Vector3(0.45, 0, 1))
		M.dline(pt, T, Vector3(-1.3, r0, 3.87), Vector3(-1.3, r0 + 1.2, 3.87), Color8(96, 116, 150), Vector3(0.45, 0, 1))
		M.dline(pt, T, Vector3(-0.6, r0 + 0.6, 3.55), Vector3(-2.0, r0 + 0.6, 4.2), Color8(96, 116, 150), Vector3(0.45, 0, 1))
		L.rod(pt, T, Vector3(-2.0, r0 + 0.6, 3.4), Vector3(-2.0, r0 + 0.6, 4.2), 0.04, L.rp(STEEL_D), 3)
	var ms := M.part(S, 2)
	_lattice(ms, T, -3.1, -3.1, 3.15, 7.6, 0.3, 0.12)
	for z: float in [6.4, 7.0]:
		M.dline(ms, T, Vector3(-3.1, -3.1, z), Vector3(-2.0, -3.1, z), DARK)
		for i in 3:
			M.dline(ms, T, Vector3(-2.9 + i * 0.4, -3.3, z), Vector3(-2.9 + i * 0.4, -2.9, z), DARK)   # yagi
	M.dpx(ms, T, Vector3(-3.1, -3.1, 7.75), RED)
	var vt := M.part(S, 1)
	var cab := Color8(34, 34, 32)
	for e: Array in [[-2.3, 1.6], [0.2, 2.5], [2.6, 1.9]]:                                  # borehole vaults
		var vf: float = e[0]
		var vr: float = e[1]
		L.cylz(vt, T, vf, vr, 0.0, 0.2, 1.0, L.rp(CONC), 12)
		L.cylz(vt, T, vf, vr, 0.2, 0.75, 0.72, L.rp(WHITE), 12)
		L.cylz(vt, T, vf, vr, 0.75, 1.1, 0.72, L.rp(WHITE), 12, {}, 0.45)
		L.cylz(vt, T, vf, vr, 1.1, 1.22, 0.45, L.rp(WHITE), 12, {}, 0.15)
		M.dpx(vt, T, Vector3(vf + 0.73, vr, 0.5), LENS, Vector3(1, 0, 0))
		M.dline(gr, T, Vector3(vf - 0.6, vr - 0.9, 0.14), Vector3(-1.2, -0.45, 0.14), cab, Vector3(0, 0, 1))   # signal cables
	L.cylz(vt, T, 2.5, -1.9, 0.0, 0.22, 0.95, L.rp(STEEL_D), 12)                            # calibration plate
	for i in 3:
		var rr := 1.25 + i * 0.4
		for k in 16:
			if k % 2 == 0:
				var a := TAU * k / 16.0
				var b := TAU * (k + 1) / 16.0
				M.dline(gr, T, Vector3(2.5 + cos(a) * rr, -1.9 + sin(a) * rr, 0.14), Vector3(2.5 + cos(b) * rr, -1.9 + sin(b) * rr, 0.14), HAZ, Vector3(0, 0, 1))
	for i in 6:                                                                             # geophone stakes with flags
		var f := -3.2 + i * 1.3
		L.rod(vt, T, Vector3(f, 3.55, 0.0), Vector3(f, 3.55, 0.55), 0.03, L.rp(STEEL), 3)
		M.dpx(vt, T, Vector3(f, 3.55, 0.6), Color8(226, 120, 40))
	M.dline(gr, T, Vector3(-3.2, 3.55, 0.14), Vector3(3.3, 3.55, 0.14), cab, Vector3(0, 0, 1))
	L.cylr(vt, T, 0.9, 0.55, -1.6, -1.0, 0.42, L.rp(DARK), 10)                              # cable drum by the door
	for s: float in [-1.6, -1.0]:
		L.cylr(vt, T, 0.9, 0.55, s - 0.04, s + 0.04, 0.52, L.rp(OCHRE), 10)


# ------------------------------------------------------------------ air facilities
## CAP Strip: two launch nests fed from a magazine. Each nest works like a container missile launcher: the Knife lies
## flat inside, the roof leaves fold open, a strongback and ram stand it on its tail over a blast-grate launch table,
## and it launches from and lands back on that table. Reload: the magazine hall across the back holds the spare
## Knives on rail carts; a roller door in the back of each nest opens and the next Knife rolls in along the cradle
## rails. Fresh ones are delivered through the magazine's garage door on the end. One nest is drawn shut; the other is
## open with its Knife erected and the next one coming through the reload door. Control room and radar on the
## magazine roof.
static func cap_strip(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3)
	var box := Color8(182, 186, 184)
	var seam := Color8(96, 100, 100)
	var Tn := M.sub(T, Vector3(2.55, 0.0, 0.0))
	var hw := 2.7
	var mg := M.part(S, 1)
	L.bx(mg, T, -5.8, -3.2, -5.75, 5.75, 0.12, 3.7, L.rp(CGH))                              # magazine hall
	L.bx(mg, T, -5.85, -3.1, -5.8, 5.8, 3.7, 3.9, L.rp(ROOF))
	_wr(mg, T, -5.5, -3.5, 5.75, 0.12, 3.1, Color8(110, 114, 116))                          # delivery garage door
	for k in 9:
		M.dline(mg, T, Vector3(-5.5, 5.78, 0.4 + k * 0.3), Vector3(-3.5, 5.78, 0.4 + k * 0.3), Color8(78, 82, 84), Vector3(0, 1, 0))
	_wr(mg, T, -5.6, -3.4, 5.75, 3.15, 3.4, HAZ)
	for i in 14:
		_wf(mg, T, -3.2, -5.6 + i * 0.8, -4.8 + i * 0.8, 3.3, 3.55, HAZ if i % 2 == 0 else DARK)
	var pt := M.part(S, 1)
	for r0: float in [-5.7, 0.9]:
		var r1 := r0 + 4.8
		var open := r0 > 0.0
		L.bx(pt, Tn, -5.75, 2.5, r0 - 0.05, r1 + 0.05, 0.12, 0.45, L.rp(CGD))                  # skid base
		L.bx(pt, Tn, 0.7, 2.5, r0 + 0.5, r1 - 0.5, 0.45, 1.0, L.rp(DARK))                      # flame bucket under the table
		_top(pt, Tn, 0.75, 2.45, r0 + 0.55, r1 - 0.55, 1.0, Color8(60, 62, 62))                # blast grate
		for i in 6:
			M.dline(pt, Tn, Vector3(0.9 + i * 0.28, r0 + 0.55, 1.03), Vector3(0.9 + i * 0.28, r1 - 0.55, 1.03), Color8(20, 20, 20), Vector3(0, 0, 1))
		_wr(pt, Tn, 0.9, 2.3, r1 - 0.5, 0.55, 0.9, HOLE)                                       # side exhaust
		if not open:
			L.bx(pt, Tn, -5.7, 0.7, r0, r1, 0.45, hw, L.rp(box))
			M.dline(pt, Tn, Vector3(-5.7, r0 + 2.4, hw + 0.02), Vector3(0.7, r0 + 2.4, hw + 0.02), seam, Vector3(0, 0, 1))   # roof leaves, shut
			M.dline(pt, Tn, Vector3(-2.5, r0, hw + 0.02), Vector3(-2.5, r1, hw + 0.02), seam, Vector3(0, 0, 1))
			_wf(pt, Tn, 0.7, r0 + 0.3, r1 - 0.3, 0.7, hw - 0.2, Color8(160, 164, 162))           # end door
			M.dline(pt, Tn, Vector3(0.74, r0 + 2.4, 0.7), Vector3(0.74, r0 + 2.4, hw - 0.2), seam, Vector3(1, 0, 0))
			for i in 5:
				M.dline(pt, Tn, Vector3(-5.0, r1 + 0.02, 1.0 + i * 0.25), Vector3(-3.4, r1 + 0.02, 1.0 + i * 0.25), seam, Vector3(0, 1, 0))   # cooling louvres
			_wr(pt, Tn, -2.4, 0.2, r1, hw - 0.5, hw - 0.1, TEAMG, true)
			M.dpx(pt, Tn, Vector3(0.73, r1 - 0.2, hw - 0.4), LENS, Vector3(1, 0, 0))
		else:
			L.bx(pt, Tn, -5.55, 0.7, r0, r0 + 0.15, 0.45, hw, L.rp(box))                         # far wall
			L.bx(pt, Tn, -5.55, 0.7, r1 - 0.15, r1, 0.45, hw, L.rp(box))                         # near wall
			_wr(pt, Tn, -5.55, 0.7, r0 + 0.15, 0.45, hw, Color8(58, 62, 64))
			_top(pt, Tn, -5.55, 0.7, r0 + 0.15, r1 - 0.15, 0.45, Color8(40, 44, 46))
			_wf(mg, T, -3.2, r0 + 0.5, r1 - 0.5, 0.45, 2.75, HOLE)                               # reload door, open
			_wf(mg, T, -3.2, r0 + 0.5, r1 - 0.5, 2.75, 3.15, Color8(110, 114, 116))              # its shutter rolled up
			for s: float in [-0.6, 0.6]:
				M.dline(pt, Tn, Vector3(-5.7, r0 + 2.4 + s, 0.5), Vector3(0.7, r0 + 2.4 + s, 0.5), OCHRE, Vector3(0, 0, 1))   # cradle rails
			L.bx(pt, T, -3.1, -1.0, r0 + 1.8, r0 + 3.0, 0.5, 0.75, L.rp(OCHRE))                  # reload cart
			V.knife(S, M.sub(T, Vector3(-4.2, r0 + 2.4, 0.25)))                                  # the next Knife rolling in
			L.bx(pt, Tn, -5.6, 0.6, r0 - 0.12, r0, hw, hw + 1.2, L.rp(box))                      # far roof leaf, folded and standing
			L.bx(pt, Tn, -5.6, 0.6, r0 - 0.26, r0 - 0.14, hw, hw + 1.2, L.rp(box))
			L.bx(pt, Tn, -5.6, 0.6, r1, r1 + 0.12, hw - 1.3, hw - 0.05, L.rp(box))               # near roof leaf, folded down the wall
			_wr(pt, Tn, -2.4, 0.2, r1 + 0.12, hw - 0.75, hw - 0.35, TEAMG, true)
			var sb: Array = L.rp(OCHRE)
			L.bx(pt, Tn, 0.55, 0.85, r0 + 2.0, r0 + 2.8, 1.0, 5.9, sb)                           # strongback, raised
			for z: float in [2.4, 4.6]:
				L.bx(pt, Tn, 0.85, 1.25, r0 + 1.9, r0 + 2.9, z, z + 0.25, L.rp(DARK))              # clamps
			L.rod(pt, Tn, Vector3(-0.9, r0 + 3.6, 0.6), Vector3(-0.1, r0 + 3.0, 2.2), 0.14, L.rp(DARK), 6)   # ram, beside the cradle
			L.rod(pt, Tn, Vector3(-0.1, r0 + 3.0, 2.2), Vector3(0.6, r0 + 2.7, 3.4), 0.08, L.rp(PALE), 5)
			L.cylr(pt, Tn, 0.7, 1.0, r0 + 1.7, r0 + 3.1, 0.2, L.rp(DARK), 8)                     # trunnion
			V.knife(S, M.sub(Tn, Vector3(2.7, r0 + 2.4, 3.85), 0.0, PI * 0.5))                   # a Knife stood up on the table
	var cr := M.part(S, 2)
	L.bx(cr, T, -5.7, -3.3, -5.6, -2.4, 3.9, 5.8, L.rp(CGH))                                # control room on the magazine roof
	L.bx(cr, T, -5.8, -3.2, -5.7, -2.3, 5.8, 5.98, L.rp(ROOF))
	_wf(cr, T, -3.3, -5.4, -2.6, 4.7, 5.5, GLASS)
	_wr(cr, T, -5.4, -3.6, -2.4, 4.7, 5.5, GLASS)
	L.rod(cr, T, Vector3(-4.5, -4.8, 5.98), Vector3(-4.5, -4.8, 7.6), 0.12, L.rp(STEEL_D), 5)   # radar mast
	L.beam(cr, T, Vector3(-4.5, -5.5, 8.3), Vector3(-4.5, -4.1, 8.3), 0.16, 1.5, L.rp(CGD))
	M.dpoly(cr, T, [Vector3(-4.4, -5.4, 7.65), Vector3(-4.4, -4.2, 7.65), Vector3(-4.4, -4.2, 8.95), Vector3(-4.4, -5.4, 8.95)], Color8(150, 156, 150), Vector3(1, 0, 0))
	for i in 3:
		M.dline(cr, T, Vector3(-4.38, -5.4, 7.95 + i * 0.35), Vector3(-4.38, -4.2, 7.95 + i * 0.35), CGD, Vector3(1, 0, 0))
	M.dpx(cr, T, Vector3(-4.5, -4.8, 9.15), RED)
	_top(cr, T, -5.0, -3.8, 2.0, 4.0, 3.9, TEAMG, true)
	_lamp(gr, T, 5.6, 5.75, 2.6)
	_lamp(gr, T, 5.6, 0.2, 2.6)


## Insert VTOL Pad: a plain hard landing pad for the tiltrotor and nothing standing round it. One square of concrete
## the size of the plot, a white edge line, a yellow touchdown circle with a V and a nose line, flush green edge
## lights and tie-down points; a flush fuel pit with a low hose cabinet in one corner, a fire cart and a windsock.
## Everything is kept below knee height because the tiltrotor's downwash throws anything loose.
static func vtol_pad(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 3, EARTH)
	var pc := Color8(128, 130, 124)
	L.bx(gr, T, -5.4, 5.4, -5.4, 5.4, 0.0, 0.22, L.rp(pc))                                  # concrete pad
	var z := 0.25
	for i in 3:
		var o := -2.7 + i * 2.7
		M.dline(gr, T, Vector3(o, -5.4, z), Vector3(o, 5.4, z), Color8(108, 110, 106), Vector3(0, 0, 1))   # slab joints
		M.dline(gr, T, Vector3(-5.4, o, z), Vector3(5.4, o, z), Color8(108, 110, 106), Vector3(0, 0, 1))
	for e: Array in [[-5.0, -5.0, 5.0, -5.0], [5.0, -5.0, 5.0, 5.0], [5.0, 5.0, -5.0, 5.0], [-5.0, 5.0, -5.0, -5.0]]:
		M.dline(gr, T, Vector3(e[0], e[1], z), Vector3(e[2], e[3], z), WHITE, Vector3(0, 0, 1))
	for k in 32:
		var a := TAU * k / 32.0
		var b := TAU * (k + 1) / 32.0
		for rr: float in [3.5, 3.62]:
			M.dline(gr, T, Vector3(cos(a) * rr, sin(a) * rr, z), Vector3(cos(b) * rr, sin(b) * rr, z), HAZ, Vector3(0, 0, 1))   # touchdown circle
	for s: float in [-1.0, 1.0]:                                                            # the V
		var vv: Array = [Vector3(-1.5, 0.0, z), Vector3(-1.5, s * 0.5, z), Vector3(1.6, s * 1.8, z), Vector3(1.6, s * 1.3, z)]
		if s < 0.0:
			vv.reverse()
		M.dpoly(gr, T, vv, WHITE, Vector3(0, 0, 1))
	M.dpoly(gr, T, [Vector3(3.9, -0.5, z), Vector3(4.7, 0.0, z), Vector3(3.9, 0.5, z)], HAZ, Vector3(0, 0, 1))   # nose arrow
	M.dline(gr, T, Vector3(2.2, 0.0, z), Vector3(3.9, 0.0, z), HAZ, Vector3(0, 0, 1))
	for i in 7:
		var o := -5.2 + i * 1.733
		for e: Array in [[o, -5.2], [o, 5.2], [-5.2, o], [5.2, o]]:
			M.dpx(gr, T, Vector3(e[0], e[1], z + 0.03), LENS, Vector3(0, 0, 1))                  # flush edge lights
	for e: Array in [[2.2, 2.2], [2.2, -2.2], [-2.2, 2.2], [-2.2, -2.2]]:
		M.dpx(gr, T, Vector3(e[0], e[1], z + 0.01), DARK, Vector3(0, 0, 1))                    # tie-down points
	_top(gr, T, -4.6, -3.8, 3.6, 4.6, 0.23, HAZ)                                            # fuel pit cover
	_top(gr, T, -4.5, -3.9, 3.7, 4.5, 0.24, DARK)
	var kit := M.part(S, 1)
	L.bx(kit, T, -5.3, -4.8, 3.5, 4.7, 0.22, 0.85, L.rp(CGD))                               # hose cabinet
	M.dline(gr, T, Vector3(-4.8, 4.1, z), Vector3(-4.2, 4.1, z), Color8(28, 28, 28), Vector3(0, 0, 1))
	L.bx(kit, T, -5.3, -4.8, -4.6, -4.0, 0.22, 0.9, L.rp(RED))                              # fire cart
	_top(kit, T, -5.25, -4.85, -3.6, -2.6, 0.22, TEAMG, true)
	L.rod(kit, T, Vector3(-5.6, -5.6, 0.0), Vector3(-5.6, -5.6, 4.4), 0.06, L.rp(STEEL), 3)   # windsock, off the pad
	M.cyl(kit, T, Vector3(-5.6, -4.9, 4.2), Vector3(0, 1, 0), 0.32, 0.7, 6, L.rp(Color8(226, 120, 40)), {"edge": false}, 0.0, 0.12)
	M.dpx(kit, T, Vector3(-5.6, -5.6, 4.5), RED)


## Shade Dart Pad: raised open-grate launch deck. The Dart's four lift fans blow straight down, so it stands on an
## open steel grating two metres up: the downwash and anything it kicks up go through the deck and out under it, not
## back into the intakes. Nothing stands above deck level; safety nets hang outboard. The Dart is drawn parked
## corner to corner, which is how its 8.8 m wing fits an 8 m pad. Stair, ground power cart and fuel hose.
static func dart_pad(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	_top(gr, T, -3.0, 3.0, -3.0, 3.0, 0.12, Color8(70, 72, 70))                             # blast apron under the deck
	var dz := 2.3
	var pt := M.part(S, 1)
	var st: Array = L.rp(STEEL_D)
	for f: float in [-3.0, 0.0, 3.0]:
		for r: float in [-3.0, 0.0, 3.0]:
			L.rod(pt, T, Vector3(f, r, 0.12), Vector3(f, r, dz - 0.3), 0.09, st, 5)              # trestle legs
	for f: float in [-3.0, 3.0]:
		M.dline(pt, T, Vector3(f, 3.0, 0.2), Vector3(f + (3.0 if f < 0.0 else -3.0), 3.0, dz - 0.3), STEEL_D)   # bracing
		M.dline(pt, T, Vector3(3.0, f, 0.2), Vector3(3.0, f + (3.0 if f < 0.0 else -3.0), dz - 0.3), STEEL_D)
	L.bx(pt, T, -3.35, 3.35, -3.35, 3.35, dz - 0.3, dz, L.rp(Color8(92, 96, 94)))           # deck frame
	_top(pt, T, -3.2, 3.2, -3.2, 3.2, dz, Color8(50, 54, 54))                               # open grating
	for i in 15:
		var o := -3.2 + (i + 1) * 0.4
		M.dline(pt, T, Vector3(o, -3.2, dz + 0.03), Vector3(o, 3.2, dz + 0.03), Color8(30, 32, 32), Vector3(0, 0, 1))
		M.dline(pt, T, Vector3(-3.2, o, dz + 0.03), Vector3(3.2, o, dz + 0.03), Color8(30, 32, 32), Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(-2.9, -2.9, dz + 0.04), Vector3(2.9, 2.9, dz + 0.04), HAZ, Vector3(0, 0, 1))     # parking line, corner to corner
	for e: Array in [[-3.2, -3.2, 3.2, -3.2], [3.2, -3.2, 3.2, 3.2], [3.2, 3.2, -3.2, 3.2], [-3.2, 3.2, -3.2, -3.2]]:
		M.dline(pt, T, Vector3(e[0], e[1], dz + 0.04), Vector3(e[2], e[3], dz + 0.04), WHITE, Vector3(0, 0, 1))
	for i in 5:
		for e: Array in [[-3.3 + i * 1.65, 3.3], [3.3, -3.3 + i * 1.65]]:
			M.dpx(pt, T, Vector3(e[0], e[1], dz + 0.06), LENS, Vector3(0, 0, 1))                 # flush edge lights
	_wf(pt, T, 3.35, -1.0, 1.0, dz - 0.27, dz - 0.03, TEAMG, true)
	var net := Color(0.75, 0.75, 0.7, 0.45)
	M.dpoly(pt, T, [Vector3(3.35, -3.35, dz - 0.1), Vector3(3.35, 3.35, dz - 0.1), Vector3(3.82, 3.82, dz - 0.35), Vector3(3.82, -3.35, dz - 0.35)], net, Vector3(0, 0, 1))   # safety nets
	M.dpoly(pt, T, [Vector3(-3.35, 3.35, dz - 0.1), Vector3(3.35, 3.35, dz - 0.1), Vector3(3.82, 3.82, dz - 0.35), Vector3(-3.35, 3.82, dz - 0.35)], net, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(3.82, -3.35, dz - 0.35), Vector3(3.82, 3.82, dz - 0.35), STEEL)
	M.dline(pt, T, Vector3(-3.35, 3.82, dz - 0.35), Vector3(3.82, 3.82, dz - 0.35), STEEL)
	var sv := M.part(S, 1)
	L.beam(sv, T, Vector3(1.2, 3.55, dz - 0.05), Vector3(-2.0, 3.55, 0.15), 0.45, 0.12, st)  # stair down the near side
	L.rod(sv, T, Vector3(1.2, 3.78, dz + 0.9), Vector3(-2.0, 3.78, 1.1), 0.03, L.rp(STEEL), 3)
	L.bx(sv, T, 0.2, 1.7, -1.0, 0.0, 0.12, 1.0, L.rp(OCHRE))                                # ground power cart under the deck
	M.dline(sv, T, Vector3(1.7, -0.5, 0.6), Vector3(3.3, -0.5, dz - 0.3), Color8(28, 28, 28))
	L.cylf(sv, T, -2.4, -0.6, 0.5, 0.75, L.rp(PALE), 10, {}, -1.0, 1.4)                     # fuel tank
	L.rod(sv, T, Vector3(-3.3, -3.3, dz), Vector3(-3.3, -3.3, dz + 0.3), 0.04, L.rp(STEEL), 3)
	var dT := M.sub(T, Vector3(0.1, 0.1, dz - 0.35), PI * 0.25)
	for e: Array in [[1.5, 0.0], [-1.6, 1.0], [-1.6, -1.0]]:                                # its three short legs
		var p: Vector3 = Vector3(e[0], e[1], 0.36)
		L.rod(M.part(S, 2), dT, p, p + Vector3(0, 0, 0.5), 0.07, L.rp(DARK), 4)
	V.dart(S, dT)


## Watch Helipad: mushroom tower, kept and worked up to offshore-helideck practice. An eight-sided concrete stem with
## raking struts under a deck wider than the stem; a glazed operations ring under the deck; on top a marked deck with
## a yellow touchdown circle, white H, green perimeter lights and an outboard safety net all round; lift shaft with a
## gangway, a fire monitor, floodlights, a lit windsock and an anemometer mast.
static func watch_pad(S: Array, T: Dictionary) -> void:
	var gr := _slab(S, T, 2)
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.0, 0.9, 2.5, L.rp(CONC_D), 8, {}, 2.0)                        # plinth
	L.cylz(pt, T, 0.0, 0.0, 0.9, 5.4, 1.9, L.rp(CONC), 8, {}, 1.6)                          # stem
	for z: float in [2.0, 3.2, 4.4]:
		M.dline(pt, T, Vector3(1.78, -0.25, z), Vector3(1.78, 0.25, z), HOLE, Vector3(1, 0, 0))   # slit windows
	L.bx(pt, T, -0.75, 0.75, 1.5, 2.9, 0.0, 7.3, L.rp(CGD))                                 # lift shaft
	_wr(pt, T, -0.45, 0.45, 2.9, 0.12, 2.1, DARK)
	for z: float in [2.8, 3.8, 4.8]:
		M.dpx(pt, T, Vector3(0.0, 2.92, z), AMBER, Vector3(0, 1, 0))
	L.cylf(pt, T, 1.6, 3.4, 0.55, 0.8, L.rp(PALE), 10, {}, -1.0, -2.0)                      # fuel tank at the foot
	L.bx(pt, T, 2.2, 3.0, -0.9, -0.2, 0.12, 0.9, L.rp(OCHRE))                               # pump
	var dk := M.part(S, 2)
	for i in 8:                                                                             # raking struts
		var a := TAU * i / 8.0 + PI / 8.0
		L.rod(dk, T, Vector3(cos(a) * 1.7, sin(a) * 1.7, 3.6), Vector3(cos(a) * 3.4, sin(a) * 3.4, 6.75), 0.11, L.rp(CONC_D), 5)
	L.cylz(dk, T, 0.0, 0.0, 5.4, 5.7, 1.6, L.rp(CGH), 16, {}, 2.9)                          # flare
	L.cylz(dk, T, 0.0, 0.0, 5.7, 6.75, 2.9, L.rp(GLASS), 16)                                # operations ring
	for i in 16:
		var a := TAU * i / 16.0 + PI / 16.0
		M.dline(dk, T, Vector3(cos(a) * 2.93, sin(a) * 2.93, 5.7), Vector3(cos(a) * 2.93, sin(a) * 2.93, 6.75), CGD)
		if i % 3 == 0:
			M.dpx(dk, T, Vector3(cos(a + 0.2) * 2.94, sin(a + 0.2) * 2.94, 6.1), HOT)
	L.cylz(dk, T, 0.0, 0.0, 6.75, 7.3, 3.75, L.rp(CONC), 16)                                # deck
	_disc(dk, T, Vector3(0, 0, 7.3), 3.6, Color8(58, 78, 66), 16)                           # dark green deck surface
	for k in 24:
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		M.dline(dk, T, Vector3(cos(a) * 3.5, sin(a) * 3.5, 7.33), Vector3(cos(b) * 3.5, sin(b) * 3.5, 7.33), WHITE, Vector3(0, 0, 1))   # perimeter line
		M.dline(dk, T, Vector3(cos(a) * 2.2, sin(a) * 2.2, 7.33), Vector3(cos(b) * 2.2, sin(b) * 2.2, 7.33), HAZ, Vector3(0, 0, 1))     # touchdown circle
		M.dline(dk, T, Vector3(cos(a) * 2.3, sin(a) * 2.3, 7.33), Vector3(cos(b) * 2.3, sin(b) * 2.3, 7.33), HAZ, Vector3(0, 0, 1))
	for s: float in [-0.7, 0.7]:
		_top(dk, T, -1.1, 1.1, s - 0.16, s + 0.16, 7.31, WHITE)                                # H
	_top(dk, T, -0.16, 0.16, -0.7, 0.7, 7.31, WHITE)
	M.dpoly(dk, T, [Vector3(-3.3, -0.5, 7.34), Vector3(-2.6, -0.5, 7.34), Vector3(-2.6, 0.5, 7.34), Vector3(-3.3, 0.5, 7.34)], TEAMG, Vector3(0, 0, 1), true)
	var net := Color(0.75, 0.75, 0.7, 0.4)
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		var ia := Vector3(cos(a) * 3.75, sin(a) * 3.75, 7.15)
		var ib := Vector3(cos(b) * 3.75, sin(b) * 3.75, 7.15)
		var oa := Vector3(cos(a) * 4.6, sin(a) * 4.6, 7.45)
		var ob := Vector3(cos(b) * 4.6, sin(b) * 4.6, 7.45)
		M.dpoly(dk, T, [ia, ib, ob, oa], net, Vector3(0, 0, 1))                                # safety net
		M.dline(dk, T, oa, ob, STEEL)
		M.dline(dk, T, ia, oa, STEEL_D)
		M.dpx(dk, T, Vector3(cos(a) * 3.66, sin(a) * 3.66, 7.36), LENS)                        # green perimeter lights
	L.bx(dk, T, -0.6, 0.6, 2.9, 3.7, 7.2, 7.3, L.rp(STEEL_D))                               # gangway from the lift
	L.bx(dk, T, -0.85, 0.85, 1.4, 3.0, 7.3, 7.5, L.rp(ROOF))                                # lift head
	L.bx(dk, T, 2.7, 3.2, -2.3, -1.8, 7.3, 7.7, L.rp(RED))                                  # fire monitor
	L.rod(dk, T, Vector3(2.95, -2.05, 7.7), Vector3(2.5, -1.7, 8.2), 0.06, L.rp(RED), 4)
	L.rod(dk, T, Vector3(-3.3, -1.6, 7.3), Vector3(-3.3, -1.6, 9.8), 0.05, L.rp(STEEL), 3)  # windsock
	M.cyl(dk, T, Vector3(-3.3, -0.95, 9.6), Vector3(0, 1, 0), 0.3, 0.65, 6, L.rp(Color8(226, 120, 40)), {"edge": false}, 0.0, 0.12)
	M.dpx(dk, T, Vector3(-3.3, -1.6, 9.9), RED)
	L.rod(dk, T, Vector3(-2.2, 2.9, 7.3), Vector3(-2.2, 2.9, 9.0), 0.04, L.rp(STEEL), 3)    # floodlight and anemometer mast
	L.bx(dk, T, -2.35, -2.05, 2.75, 3.05, 8.6, 8.8, L.rp(DARK))
	M.dpx(dk, T, Vector3(-2.03, 2.9, 8.7), HOT, Vector3(1, 0, 0))
	M.dline(dk, T, Vector3(-2.5, 2.9, 9.0), Vector3(-1.9, 2.9, 9.0), DARK)
	for i in 4:
		L.cylz(gr, T, 3.5 * cos(TAU * i / 4.0 + 0.4), 3.5 * sin(TAU * i / 4.0 + 0.4), 0.12, 0.8, 0.14, L.rp(HAZ), 6)   # bollards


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


## A small quadcopter sitting (or hovering) with its skids at c.
static func _quad(pt: Dictionary, T: Dictionary, c: Vector3) -> void:
	L.bx(pt, T, c.x - 0.16, c.x + 0.16, c.y - 0.16, c.y + 0.16, c.z + 0.08, c.z + 0.24, L.rp(DARK))
	for sf: float in [-1.0, 1.0]:
		for sr: float in [-1.0, 1.0]:
			var m := c + Vector3(sf * 0.3, sr * 0.3, 0.24)
			M.dline(pt, T, c + Vector3(0, 0, 0.2), m, Color8(30, 32, 34))
			_disc(pt, T, m, 0.17, Color8(150, 156, 150), 6)
	M.dpx(pt, T, c + Vector3(0.17, 0.0, 0.16), LENS, Vector3(1, 0, 0))
