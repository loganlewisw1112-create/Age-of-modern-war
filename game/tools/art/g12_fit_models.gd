extends RefCounted
## G12 slice 5c: fittings for the definitions that drew the same outline as another definition. Each of these had
## its own colours but the body of a sibling. The fix here is not a recolour: every one gets working equipment of
## its own, modelled in the mesh kit and rendered onto its existing sheet at every facing (vehicles, aircraft,
## squads, buildings), or drawn per frame onto its figure (Shadow Coalition soldiers), so the outline is its own.
## tools/art/g12_fit.gd builds the sprite sets. Dimensions are metres; the unit stands on the origin facing +f.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const L = preload("res://tools/art/g12_lib.gd")

const OLIVE := Color8(96, 104, 86)
const OLIVE_D := Color8(66, 72, 60)
const STEEL := Color8(112, 116, 118)
const DARK := Color8(46, 48, 50)
const KHAKI := Color8(118, 102, 70)
const RUST := Color8(150, 84, 44)
const PRIMER := Color8(98, 100, 92)
const TARP := Color8(124, 112, 82)
const CRATE := Color8(104, 92, 60)
const SAND := Color8(150, 136, 100)
const SLICK := Color8(44, 58, 56)
const SLATE := Color8(60, 64, 74)
const BONE := Color8(206, 198, 182)
const GOLD := Color8(226, 182, 74)
const HIVE := Color8(52, 56, 66)
const HIVE_L := Color8(84, 90, 104)
const RED := Color8(196, 62, 48)
const AMBER := Color8(246, 178, 60)
const CYAN := Color8(110, 220, 236)
const WHITE := Color8(214, 212, 200)
const ORANGE := Color8(232, 120, 40)

## [definition id, what the fitting is]. Order = contact-sheet order.
const LIST := [
	# vehicles
	["a_laser_tank", "COOLING FIN STACK AND BEAM DIRECTOR ON THE REAR DECK"],
	["g71_hunter_tank", "PANORAMIC SIGHT MAST, MISSILE BOX ON THE TURRET SIDE"],
	["a_ugv", "SENSOR MAST WITH CAMERA HEAD"],
	["g71_ugv_mg", "GUN SHIELD AND AMMUNITION RACK"],
	["a_mlrs", "RELOAD CRANE FOLDED OVER THE REAR, CAB BEACON"],
	["g8_b_cargo_carrier", "EXHAUST STACK, TARPED LOAD, STAKE SIDES"],
	["m_colossus", "DORSAL SPINE ARRAY, SHOULDER PYLONS"],
	["g71_robot_mule", "CARGO FRAME WITH CRATES, WHIP AERIAL"],
	# aircraft
	["a_g71_conductor", "RADAR DISC ABOVE THE ROTOR, AERIAL FARM"],
	["a_transport_gunship", "STUB WINGS WITH ROCKET PODS, CHIN GUN"],
	["g7_a_strike_drone", "TWIN TAIL FINS, UNDERSLUNG MUNITION"],
	["cn_vanta_b", "HUMAN B PAINT, EXHAUST STACKS, VENTRAL SEARCHLIGHT"],
	# squads
	["a_g71_mg_crew", "NO FIELDWORK: GUN, TRIPOD AND TWO AMMUNITION CANS, ALL CARRIED BY THE CREW"],
	["a_hmg_team", "NO FIELDWORK: RECEIVER, TRIPOD, SPARE BARREL AND AMMUNITION CAN, ALL CARRIED BY THE CREW"],
	["b_grenadiers", "NO FIELDWORK: ONE 40 MM LAUNCHER PER MAN"],
	["b_at_rocket_team", "NO FIELDWORK: RECOILLESS TUBE AND TWO-ROUND CARRIER, CARRIED BY THE CREW"],
	["b_commander", "NO FIELDWORK: BINOCULARS AND MAP CASE ON THE MAN"],
	# Human B buildings
	["b_helipad", "FUEL DRUMS, WINDSOCK, FLOODLIGHT TOWER"],
	["b_forward_helipad", "WINDSOCK, CRATE STACK"],
	["b_airstrip", "CONTROL SHACK ON STILTS, BEACON"],
	["b_forward_strip", "FUEL BLADDER, WINDSOCK"],
	["b_hangar_light", "ROOF VENTILATORS, HOIST GANTRY"],
	["b_cn_facility", "TWIN CHIMNEYS, PRESSURE SPHERE"],
	["a_t7_railgun", "CAPACITOR BANK, COOLANT TOWER"],
	# Shadow Coalition buildings
	["x_forward_repair", "JIB CRANE, TYRE STACK"],
	["x_remote_cache", "CAMOUFLAGE NET ON POLES, AERIAL"],
	["x_underground_barracks", "VENT PIPES, STAIR HOOD"],
	["x_vault_core", "ROUND VAULT HATCH, TWO GUARD POSTS"],
	["x_broker_exchange", "SATELLITE DISH, AWNING"],
	["x_patron_office", "TWO FLAG POLES, ROOF BEACON"],
	["x_weld_shop", "GAS BOTTLE RACK, CHIMNEY WITH COWL"],
	["x_tunnel_entrance", "TIMBER HEADFRAME WITH PULLEY, SPOIL HEAP"]]

## Shadow Coalition soldiers: gear drawn per frame on the figure (see g12_fit.gd _stamp_figure).
const FIGURES := [
	["x_cell_at", "ROCKET TUBE SLUNG ON THE BACK"], ["x_cell_sapper", "SHOVEL AND SATCHEL"],
	["x_ambush_cell", "LEAF CAPE"], ["x_sleeper_cell", "FLAT CAP, LONG COAT"],
	["x_broker", "BRIMMED HAT, CASE"], ["x_pmc_rifle", "RUCKSACK WITH BEDROLL"],
	["x_pmc_assault", "SHOULDER PLATES, RAM ON THE BACK"], ["x_pmc_sniper", "RIFLE CASE, HOOD FRINGE"],
	["x_ghost_infiltrator", "ROPE COIL, GRAPNEL"], ["x_death_assault", "SLUNG SHIELD, SHOULDER PLATES"],
	["x_shadow_pathfinder", "BEACON POLE, MARKER FLAGS"], ["x_shadow_signal", "DISH ON A MAST"],
	["x_shadow_decoy", "DECOY BALLOON PACKS"], ["x_anchor_tech", "FRAME PACK, TRIPOD LEGS"]]


static func _windsock(pt: Dictionary, T: Dictionary, at: Vector3, h := 4.2) -> void:
	L.rod(pt, T, at, at + Vector3(0, 0, h), 0.09, L.rp(WHITE), 4)
	L.beam(pt, T, at + Vector3(0.05, 0, h - 0.15), at + Vector3(1.3, 0.25, h - 0.45), 0.34, 0.34, L.rp(ORANGE))
	L.beam(pt, T, at + Vector3(0.55, 0.1, h - 0.27), at + Vector3(0.85, 0.16, h - 0.34), 0.36, 0.36, L.rp(WHITE))


static func _crates(pt: Dictionary, T: Dictionary, at: Vector3, col: Color, n := 3) -> void:
	for i in n:
		var o := at + Vector3((i % 2) * 0.62, 0.0, 0.0) if i < 2 else at + Vector3(0.3, 0.0, 0.42)
		L.bx(pt, T, o.x, o.x + 0.56, o.y - 0.3, o.y + 0.3, o.z, o.z + 0.4, L.rp(col if i != 1 else col.darkened(0.15)))


static func _drum(pt: Dictionary, T: Dictionary, f: float, r: float, z: float, col: Color) -> void:
	L.cylz(pt, T, f, r, z, z + 0.9, 0.3, L.rp(col), 7)
	L.cylz(pt, T, f, r, z + 0.9, z + 0.93, 0.25, L.rp(col.darkened(0.3)), 7)


static func _mast(pt: Dictionary, T: Dictionary, at: Vector3, h: float, col := DARK) -> void:
	L.rod(pt, T, at, at + Vector3(0, 0, h), 0.045, L.rp(col), 3)


## The older sheets are drawn smaller than the 9.8 px per metre the kit works in; the fitting is scaled to match.
const SCALE := {"a_laser_tank": 0.62, "g71_hunter_tank": 0.62, "a_ugv": 0.8, "g71_ugv_mg": 0.85, "a_mlrs": 0.62,
	"g8_b_cargo_carrier": 0.62, "m_colossus": 0.74, "g71_robot_mule": 0.9, "a_g71_conductor": 0.5, "a_transport_gunship": 0.55,
	"g7_a_strike_drone": 0.7, "cn_vanta_b": 1.0}


static func fit(id: String, S: Array, T: Dictionary) -> void:
	CM._place(func(S2, T2): _fit(id, S2, T2), S, T, float(SCALE.get(id, 1.0)), Vector3.ZERO)


static func _fit(id: String, S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 5)
	match id:
		"a_laser_tank":
			for i in 5:   # cooling fins
				L.bx(pt, T, -2.9 + i * 0.32, -2.8 + i * 0.32, -1.1, 1.1, 1.6, 2.75, L.rp(STEEL if i % 2 == 0 else OLIVE_D))
			L.cylz(pt, T, -0.6, 0.0, 2.3, 3.2, 0.14, L.rp(DARK), 6)
			L.cylr(pt, T, -0.6, 3.35, -0.5, 0.5, 0.36, L.rp(OLIVE), 8)   # beam director drum
			M.dpx(pt, T, Vector3(-0.24, 0.0, 3.35), CYAN, Vector3(1, 0, 0))
		"g71_hunter_tank":
			L.cylz(pt, T, -0.9, 0.5, 2.2, 3.7, 0.07, L.rp(DARK), 5)
			L.bx(pt, T, -1.12, -0.68, 0.28, 0.72, 3.7, 4.05, L.rp(OLIVE))
			M.dpx(pt, T, Vector3(-0.66, 0.5, 3.88), RED, Vector3(1, 0, 0))
			L.bx(pt, T, -1.3, 0.5, -1.95, -1.45, 1.9, 2.5, L.rp(OLIVE_D), Vector3(0.0, 0.0, 0.05))   # missile box
			for i in 2:
				M.dpx(pt, T, Vector3(0.52, -1.82 + i * 0.26, 2.2), DARK, Vector3(1, 0, 0))
		"a_ugv":
			L.cylz(pt, T, -0.3, 0.0, 0.8, 2.3, 0.05, L.rp(DARK), 5)
			L.bx(pt, T, -0.5, -0.1, -0.22, 0.22, 2.3, 2.62, L.rp(OLIVE))
			M.dpx(pt, T, Vector3(-0.08, 0.0, 2.46), CYAN, Vector3(1, 0, 0))
			_mast(pt, T, Vector3(-0.9, 0.4, 0.8), 1.9)
		"g71_ugv_mg":
			M.prism(pt, T, [Vector3(0.5, -0.62, 0.9), Vector3(0.5, 0.62, 0.9), Vector3(0.36, 0.62, 1.75), Vector3(0.36, -0.62, 1.75)], Vector3(0.06, 0, 0), L.rp(OLIVE_D))
			for i in 3:
				L.bx(pt, T, -1.1, -0.72, -0.5 + i * 0.36, -0.2 + i * 0.36, 0.8, 1.22, L.rp(CRATE if i != 1 else OLIVE))
		"a_mlrs":
			L.cylz(pt, T, -3.6, 1.2, 2.2, 4.0, 0.12, L.rp(OLIVE_D), 6)
			L.beam(pt, T, Vector3(-3.6, 1.2, 4.0), Vector3(-1.6, 1.2, 4.5), 0.18, 0.22, L.rp(OLIVE))
			L.rod(pt, T, Vector3(-1.6, 1.2, 4.5), Vector3(-1.6, 1.2, 3.8), 0.04, L.rp(DARK), 3)
			L.bx(pt, T, -1.74, -1.46, 1.06, 1.34, 3.6, 3.8, L.rp(STEEL))
			L.bx(pt, T, 3.6, 3.9, -0.25, 0.25, 3.0, 3.25, L.rp(AMBER))   # cab beacon
		"g8_b_cargo_carrier":
			L.cylz(pt, T, 1.9, -1.2, 1.9, 3.5, 0.12, L.rp(DARK), 6)
			L.cylz(pt, T, 1.9, -1.2, 3.5, 3.6, 0.2, L.rp(RUST), 6)
			M.loft(pt, T, [[-3.0, _hump(0.0, 1.3, 0.3, 1.5)], [-1.4, _hump(0.0, 1.4, 1.0, 1.5)], [0.2, _hump(0.0, 1.3, 0.35, 1.5)]], L.rp(TARP))
			for s: float in [-1.0, 1.0]:
				for i in 4:
					L.rod(pt, T, Vector3(-3.0 + i * 1.05, s * 1.5, 1.5), Vector3(-3.0 + i * 1.05, s * 1.5, 2.5), 0.06, L.rp(RUST), 3)
				L.rod(pt, T, Vector3(-3.0, s * 1.5, 2.5), Vector3(0.2, s * 1.5, 2.5), 0.05, L.rp(RUST), 3)
		"m_colossus":
			for i in 4:
				var f := -1.6 + i * 0.95
				M.prism(pt, T, [Vector3(f - 0.3, -0.09, 5.4), Vector3(f + 0.3, -0.09, 5.4), Vector3(f - 0.35, -0.09, 6.9 + (0.9 if i == 1 else 0.3))], Vector3(0, 0.18, 0), L.rp(HIVE_L))
			for s: float in [-1.0, 1.0]:
				L.cylz(pt, T, 0.4, s * 2.4, 5.0, 6.3, 0.16, L.rp(HIVE), 6)
				M.dpx(pt, T, Vector3(0.4, s * 2.4, 6.35), RED, Vector3(0, 0, 1))
		"g71_robot_mule":
			for s: float in [-1.0, 1.0]:
				for f: float in [-0.8, 0.5]:
					L.rod(pt, T, Vector3(f, s * 0.55, 1.0), Vector3(f, s * 0.55, 2.2), 0.035, L.rp(DARK), 3)
				L.rod(pt, T, Vector3(-0.8, s * 0.55, 2.2), Vector3(0.5, s * 0.55, 2.2), 0.035, L.rp(DARK), 3)
			L.bx(pt, T, -0.7, 0.4, -0.45, 0.45, 1.05, 1.55, L.rp(CRATE))
			L.bx(pt, T, -0.6, 0.2, -0.4, 0.4, 1.55, 2.0, L.rp(OLIVE))
			_mast(pt, T, Vector3(-0.85, -0.5, 2.2), 1.6)
		"a_g71_conductor":
			L.cylz(pt, T, -0.6, 0.0, 4.4, 5.2, 0.14, L.rp(DARK), 6)
			L.cylz(pt, T, -0.6, 0.0, 5.2, 5.6, 1.5, L.rp(OLIVE), 12)
			L.cylz(pt, T, -0.6, 0.0, 5.6, 5.66, 1.2, L.rp(OLIVE_D), 12)
			for i in 3:
				L.rod(pt, T, Vector3(-4.0 - i * 1.2, 0.0, 2.8), Vector3(-4.0 - i * 1.2, 0.0, 4.2 - i * 0.3), 0.07, L.rp(DARK), 3)
		"a_transport_gunship":
			for s: float in [-1.0, 1.0]:
				L.bx(pt, T, -1.6, -0.4, minf(s * 1.3, s * 3.3), maxf(s * 1.3, s * 3.3), 2.2, 2.4, L.rp(Color8(150, 156, 160)), Vector3(0.2, 0.0, 0.0))
				L.cylf(pt, T, -1.9, 0.0, 0.34, 1.9, L.rp(Color8(110, 116, 120)), 7, {}, -1.0, s * 2.7)
				M.dpx(pt, T, Vector3(0.02, s * 2.7, 1.9), DARK, Vector3(1, 0, 0))
			L.cylz(pt, T, 2.6, 0.0, 0.9, 1.3, 0.34, L.rp(DARK), 7)
			L.rod(pt, T, Vector3(2.7, 0.0, 1.0), Vector3(3.9, 0.0, 0.9), 0.07, L.rp(DARK), 4)
		"g7_a_strike_drone":
			for s: float in [-1.0, 1.0]:
				M.prism(pt, T, [Vector3(-1.5, s * 0.45, 0.9), Vector3(-0.9, s * 0.45, 0.9), Vector3(-1.6, s * 0.7, 1.6)], Vector3(0, s * 0.06, 0), L.rp(Color8(170, 174, 176)))
			L.cylf(pt, T, -0.5, 0.7, 0.16, 0.55, L.rp(Color8(96, 104, 86)), 6)
			M.dpx(pt, T, Vector3(0.72, 0.0, 0.55), RED, Vector3(1, 0, 0))
		"cn_vanta_b":
			for s: float in [-1.0, 1.0]:
				L.cylz(pt, T, -2.6, s * 2.2, 2.6, 3.9, 0.2, L.rp(DARK), 7)
				L.cylz(pt, T, -2.6, s * 2.2, 3.9, 3.98, 0.3, L.rp(RUST), 7)
			L.cylz(pt, T, 3.4, 0.0, 0.5, 0.95, 0.34, L.rp(PRIMER), 7)
			M.dpx(pt, T, Vector3(3.76, 0.0, 0.7), Color8(255, 236, 170), Vector3(1, 0, 0))
		"a_g71_mg_crew":
			_crates(pt, T, Vector3(-0.9, 1.9, 0.0), OLIVE, 2)
			L.beam(pt, T, Vector3(-1.0, -1.9, 0.1), Vector3(0.1, -2.0, 0.1), 0.18, 0.18, L.rp(OLIVE_D))
		"a_hmg_team":
			for i in 5:
				var a := -1.0 + i * 0.5
				var c := Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.0)
				L.bx(pt, T, c.x - 0.28, c.x + 0.28, c.y - 0.28, c.y + 0.28, 0.0, 0.3, L.rp(SAND if i % 2 == 0 else SAND.darkened(0.12)))
			for i in 4:
				var a := -0.75 + i * 0.5
				var c := Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.3)
				L.bx(pt, T, c.x - 0.26, c.x + 0.26, c.y - 0.26, c.y + 0.26, 0.3, 0.56, L.rp(SAND.darkened(0.06)))
			_mast(pt, T, Vector3(-0.6, -1.9, 0.0), 1.3)
			L.ring(pt, T, -0.6, 1.5, 0.2, DARK, 8, -1.9)
		"b_grenadiers":
			L.bx(pt, T, -1.0, -0.2, 1.8, 2.4, 0.0, 0.42, L.rp(CRATE))
			M.prism(pt, T, [Vector3(-1.0, 2.4, 0.42), Vector3(-0.2, 2.4, 0.42), Vector3(-0.2, 2.65, 0.95), Vector3(-1.0, 2.65, 0.95)], Vector3(0, 0.05, 0), L.rp(CRATE.darkened(0.15)))
			for i in 3:
				M.dpx(pt, T, Vector3(-0.8 + i * 0.25, 2.1, 0.45), OLIVE_D, Vector3(0, 0, 1))
			_mast(pt, T, Vector3(0.6, -2.0, 0.0), 1.5, RUST)
			L.bx(pt, T, 0.56, 0.64, -2.0, -1.68, 1.2, 1.5, L.rp(RED))
		"b_at_rocket_team":
			L.bx(pt, T, -1.0, 0.1, -2.5, -2.0, 0.0, 0.4, L.rp(KHAKI))
			for i in 2:
				L.rod(pt, T, Vector3(-0.7 + i * 0.4, -2.5, 0.0), Vector3(-0.8 + i * 0.4, -2.7, 1.1), 0.06, L.rp(OLIVE_D), 5)
				L.rod(pt, T, Vector3(-0.8 + i * 0.4, -2.7, 1.1), Vector3(-0.82 + i * 0.4, -2.74, 1.3), 0.09, L.rp(RUST), 5)
		"b_commander":
			L.rod(pt, T, Vector3(-0.9, 0.9, 0.0), Vector3(-0.9, 0.9, 3.0), 0.05, L.rp(CRATE), 4)
			M.prism(pt, T, [Vector3(-0.9, 0.9, 2.95), Vector3(-0.9, 0.9, 2.15), Vector3(-0.9, 1.75, 2.3), Vector3(-0.9, 1.75, 2.85)], Vector3(0.05, 0, 0), L.rp(RUST))
			M.dline(pt, T, Vector3(-0.87, 1.0, 2.55), Vector3(-0.87, 1.6, 2.55), BONE, Vector3(1, 0, 0))
			L.bx(pt, T, 0.5, 1.4, -1.5, -0.8, 0.62, 0.7, L.rp(CRATE))
			for f: float in [0.55, 1.35]:
				for r: float in [-1.45, -0.85]:
					L.rod(pt, T, Vector3(f, r, 0.0), Vector3(f, r, 0.62), 0.03, L.rp(DARK), 3)
			L.bx(pt, T, 0.6, 1.3, -1.4, -0.9, 0.7, 0.72, L.rp(BONE))
		"b_helipad":
			for i in 3:
				_drum(pt, T, -3.2 + i * 0.68, 3.2, 0.0, RUST if i != 1 else PRIMER)
			_drum(pt, T, -2.86, 3.2, 0.93, KHAKI)
			_crates(pt, T, Vector3(2.4, 3.3, 0.0), KHAKI)
			for dx: float in [-0.3, 0.3]:
				for dy: float in [-0.3, 0.3]:
					L.rod(pt, T, Vector3(-3.3 + dx, -3.3 + dy, 0.0), Vector3(-3.3 + dx * 0.4, -3.3 + dy * 0.4, 5.0), 0.07, L.rp(RUST), 4)
			L.bx(pt, T, -3.6, -3.0, -3.6, -3.0, 5.0, 5.3, L.rp(PRIMER))
			M.dpx(pt, T, Vector3(-3.0, -3.0, 5.15), Color8(255, 236, 170), Vector3(1, 0, 0))
		"b_forward_helipad":
			_windsock(pt, T, Vector3(-3.3, 3.2, 0.0), 3.6)
			_crates(pt, T, Vector3(2.6, -3.4, 0.0), KHAKI)
			_drum(pt, T, 3.3, 3.2, 0.0, RUST)
		"b_airstrip":
			for dx: float in [-0.7, 0.7]:
				for dy: float in [-0.7, 0.7]:
					L.rod(pt, T, Vector3(-5.6 + dx, 6.2 + dy, 0.0), Vector3(-5.6 + dx, 6.2 + dy, 3.2), 0.07, L.rp(RUST), 4)
			L.bx(pt, T, -6.6, -4.6, 5.2, 7.2, 3.2, 5.0, L.rp(KHAKI), Vector3(0.1, 0.1, 0.0))
			L.bx(pt, T, -6.75, -4.45, 5.05, 7.35, 5.0, 5.14, L.rp(RUST))
			for i in 3:
				M.dline(pt, T, Vector3(-4.58, 5.5 + i * 0.6, 4.2), Vector3(-4.58, 5.9 + i * 0.6, 4.2), CYAN, Vector3(1, 0, 0))
			_mast(pt, T, Vector3(-5.6, 6.2, 5.14), 1.6)
			M.dpx(pt, T, Vector3(-5.6, 6.2, 6.76), RED, Vector3(0, 0, 1))
		"b_forward_strip":
			M.loft(pt, T, [[-5.2, _hump(4.4, 0.9, 0.2)], [-4.2, _hump(4.4, 1.0, 0.75)], [-3.2, _hump(4.4, 0.9, 0.2)]], L.rp(Color8(70, 66, 58)))
			_drum(pt, T, -2.6, 4.4, 0.0, RUST)
			_drum(pt, T, -2.0, 4.6, 0.0, PRIMER)
			L.rod(pt, T, Vector3(-5.4, -4.8, 0.0), Vector3(-5.4, -4.8, 4.6), 0.09, L.rp(RUST), 4)
			L.bx(pt, T, -5.7, -5.1, -5.0, -4.2, 4.6, 4.8, L.rp(PRIMER))
			M.dpx(pt, T, Vector3(-5.1, -4.6, 4.7), Color8(255, 236, 170), Vector3(1, 0, 0))
		"b_hangar_light":
			for i in 3:
				L.cylz(pt, T, -2.0 + i * 2.0, 0.0, 3.9, 4.7, 0.3, L.rp(PRIMER), 7)
				L.cylz(pt, T, -2.0 + i * 2.0, 0.0, 4.7, 4.82, 0.44, L.rp(RUST), 7)
			for s: float in [-1.0, 1.0]:
				L.rod(pt, T, Vector3(3.9, s * 2.6, 0.0), Vector3(3.9, s * 2.6, 4.6), 0.07, L.rp(RUST), 4)
			L.beam(pt, T, Vector3(3.9, -2.6, 4.6), Vector3(3.9, 2.6, 4.6), 0.2, 0.26, L.rp(RUST))
			L.rod(pt, T, Vector3(3.9, 0.6, 4.5), Vector3(3.9, 0.6, 3.2), 0.03, L.rp(DARK), 3)
			L.bx(pt, T, 3.8, 4.0, 0.5, 0.7, 3.0, 3.2, L.rp(AMBER))
		"b_cn_facility":
			for s: float in [-1.0, 1.0]:
				L.cylz(pt, T, -6.0, s * 1.2 + 5.0, 0.0, 9.5, 0.5, L.rp(Color8(130, 92, 70)), 8)
				L.cylz(pt, T, -6.0, s * 1.2 + 5.0, 9.5, 9.8, 0.62, L.rp(DARK), 8)
				L.cylz(pt, T, -6.0, s * 1.2 + 5.0, 6.0, 6.3, 0.56, L.rp(WHITE), 8)
			M.loft(pt, T, [[5.0, _ball(1.9, -5.6, 0.5)], [5.5, _ball(1.9, -5.6, 1.25)], [6.2, _ball(1.9, -5.6, 1.5)], [6.9, _ball(1.9, -5.6, 1.25)], [7.4, _ball(1.9, -5.6, 0.5)]], L.rp(PRIMER))
			for s: float in [-1.0, 1.0]:
				L.rod(pt, T, Vector3(6.2 + s * 0.9, -5.6 + s * 0.4, 0.0), Vector3(6.2 + s * 0.5, -5.6 + s * 0.2, 1.0), 0.07, L.rp(RUST), 4)
		"a_t7_railgun":
			for i in 3:
				L.bx(pt, T, -3.3, -2.5, -3.2 + i * 0.95, -2.4 + i * 0.95, 0.0, 1.5, L.rp(OLIVE if i % 2 == 0 else OLIVE_D))
				M.dline(pt, T, Vector3(-2.48, -3.1 + i * 0.95, 1.1), Vector3(-2.48, -2.5 + i * 0.95, 1.1), CYAN, Vector3(1, 0, 0))
			L.cylz(pt, T, -2.9, 2.9, 0.0, 3.0, 0.5, L.rp(STEEL), 8)
			for i in 3:
				L.cylz(pt, T, -2.9, 2.9, 0.7 + i * 0.8, 0.82 + i * 0.8, 0.62, L.rp(OLIVE_D), 8)
			L.cylz(pt, T, -2.9, 2.9, 3.0, 3.25, 0.7, L.rp(DARK), 8)
		"x_forward_repair":
			L.cylz(pt, T, -2.9, 2.9, 0.0, 4.0, 0.12, L.rp(SLATE), 6)
			L.beam(pt, T, Vector3(-2.9, 2.9, 3.9), Vector3(-0.3, 1.2, 4.3), 0.16, 0.22, L.rp(GOLD.darkened(0.25)))
			L.rod(pt, T, Vector3(-2.9, 2.9, 4.0), Vector3(-1.9, 2.25, 4.9), 0.03, L.rp(DARK), 3)
			L.rod(pt, T, Vector3(-1.9, 2.25, 4.9), Vector3(-0.3, 1.2, 4.3), 0.03, L.rp(DARK), 3)
			L.rod(pt, T, Vector3(-0.3, 1.2, 4.3), Vector3(-0.3, 1.2, 2.6), 0.025, L.rp(DARK), 3)
			L.bx(pt, T, -0.42, -0.18, 1.08, 1.32, 2.36, 2.6, L.rp(GOLD))
			for i in 4:
				L.cylz(pt, T, 3.0, -3.0, i * 0.26, i * 0.26 + 0.24, 0.46, L.rp(Color8(36, 36, 36) if i % 2 == 0 else Color8(48, 48, 48)), 9)
		"x_remote_cache":
			var hp := [Vector3(-2.6, -2.6, 2.6), Vector3(2.6, -2.6, 2.1), Vector3(2.6, 2.6, 2.6), Vector3(-2.6, 2.6, 2.1)]
			for v in hp:
				L.rod(pt, T, Vector3(v.x, v.y, 0.0), v, 0.05, L.rp(DARK), 3)
			for i in 4:
				var a: Vector3 = hp[i]
				var b: Vector3 = hp[(i + 1) % 4]
				L.rod(pt, T, a, b, 0.035, L.rp(SLICK), 3)
				for j in 4:
					var m := a.lerp(b, 0.15 + j * 0.23)
					L.bx(pt, T, m.x - 0.3, m.x + 0.3, m.y - 0.3, m.y + 0.3, m.z - 0.22, m.z - 0.16, L.rp(SLICK if j % 2 == 0 else Color8(70, 80, 56)))
			_mast(pt, T, Vector3(-2.6, 2.6, 2.1), 3.4)
			M.dpx(pt, T, Vector3(-2.6, 2.6, 5.52), RED, Vector3(0, 0, 1))
		"x_underground_barracks":
			for i in 4:
				L.cylz(pt, T, -4.4, -3.6 + i * 1.1, 0.0, 2.2 + (i % 2) * 0.5, 0.2, L.rp(SLATE), 6)
				L.cylz(pt, T, -4.4, -3.6 + i * 1.1, 2.2 + (i % 2) * 0.5, 2.36 + (i % 2) * 0.5, 0.32, L.rp(DARK), 6)
			M.prism(pt, T, [Vector3(3.2, 2.2, 0.0), Vector3(5.2, 2.2, 0.0), Vector3(5.2, 2.2, 0.6), Vector3(3.2, 2.2, 2.2)], Vector3(0, 1.6, 0), L.rp(SLICK))
			M.dline(pt, T, Vector3(3.3, 2.18, 2.0), Vector3(5.1, 2.18, 0.6), GOLD, Vector3(0, -1, 0))
		"x_vault_core":
			L.cylz(pt, T, 0.0, 0.0, 3.4, 3.9, 1.7, L.rp(SLATE), 12)
			L.cylz(pt, T, 0.0, 0.0, 3.9, 4.05, 1.3, L.rp(Color8(86, 92, 104)), 12)
			for i in 6:
				var a := TAU * i / 6.0
				M.dpx(pt, T, Vector3(cos(a) * 1.5, sin(a) * 1.5, 3.92), GOLD, Vector3(0, 0, 1))
			L.rod(pt, T, Vector3(-0.9, 0.0, 4.1), Vector3(0.9, 0.0, 4.1), 0.06, L.rp(BONE), 4)
			for s: float in [-1.0, 1.0]:
				L.bx(pt, T, 4.6, 5.4, s * 4.2 - 0.4, s * 4.2 + 0.4, 0.0, 2.3, L.rp(SLICK))
				L.bx(pt, T, 4.5, 5.5, s * 4.2 - 0.5, s * 4.2 + 0.5, 2.3, 2.45, L.rp(DARK))
				M.dline(pt, T, Vector3(5.42, s * 4.2 - 0.3, 1.6), Vector3(5.42, s * 4.2 + 0.3, 1.6), CYAN, Vector3(1, 0, 0))
		"x_broker_exchange":
			L.cylz(pt, T, -2.4, -2.4, 2.6, 3.6, 0.08, L.rp(DARK), 5)
			M.loft(pt, T, [[-2.75, _ball(3.9, -2.4, 0.3)], [-2.5, _ball(3.9, -2.4, 0.95)], [-2.35, _ball(3.9, -2.4, 1.05)]], L.rp(BONE))
			L.rod(pt, T, Vector3(-2.35, -2.4, 3.9), Vector3(-1.5, -2.4, 4.1), 0.03, L.rp(DARK), 3)
			M.prism(pt, T, [Vector3(4.0, -2.0, 2.2), Vector3(4.0, 2.0, 2.2), Vector3(5.2, 2.0, 1.75), Vector3(5.2, -2.0, 1.75)], Vector3(0, 0, 0.07), L.rp(GOLD.darkened(0.1)))
			for s: float in [-1.0, 1.0]:
				L.rod(pt, T, Vector3(5.15, s * 1.9, 0.0), Vector3(5.15, s * 1.9, 1.75), 0.04, L.rp(DARK), 3)
		"x_patron_office":
			for s: float in [-1.0, 1.0]:
				L.rod(pt, T, Vector3(4.4, s * 2.6, 0.0), Vector3(4.4, s * 2.6, 5.4), 0.09, L.rp(BONE), 4)
				M.prism(pt, T, [Vector3(4.4, s * 2.6, 5.35), Vector3(4.4, s * 2.6, 4.45), Vector3(3.2, s * 2.6, 4.6), Vector3(3.2, s * 2.6, 5.2)], Vector3(0, 0.05, 0), L.rp(GOLD if s > 0 else BONE))
			L.cylz(pt, T, -1.0, 0.0, 3.0, 3.8, 0.1, L.rp(DARK), 5)
			L.cylz(pt, T, -1.0, 0.0, 3.8, 4.1, 0.26, L.rp(RED), 7)
		"x_weld_shop":
			for i in 4:
				L.cylz(pt, T, 4.6, -3.4 + i * 0.5, 0.0, 1.5, 0.2, L.rp([RUST, PRIMER, RED, Color8(70, 110, 150)][i]), 6)
			L.bx(pt, T, 4.3, 4.9, -3.75, -1.55, 0.9, 0.98, L.rp(DARK))
			L.cylz(pt, T, -3.6, 3.0, 2.6, 5.6, 0.3, L.rp(SLATE), 7)
			M.prism(pt, T, [Vector3(-4.2, 2.4, 5.9), Vector3(-3.0, 2.4, 5.9), Vector3(-3.6, 2.4, 6.5)], Vector3(0, 1.2, 0), L.rp(DARK))
			for s: float in [-1.0, 1.0]:
				L.rod(pt, T, Vector3(-3.6 + s * 0.28, 3.0, 5.6), Vector3(-3.6 + s * 0.5, 3.0, 5.95), 0.03, L.rp(DARK), 3)
		"x_tunnel_entrance":
			for s: float in [-1.0, 1.0]:
				L.beam(pt, T, Vector3(-1.2, s * 1.3, 0.0), Vector3(-0.3, s * 0.7, 3.4), 0.18, 0.18, L.rp(CRATE))
				L.beam(pt, T, Vector3(0.9, s * 1.3, 0.0), Vector3(-0.1, s * 0.7, 3.4), 0.18, 0.18, L.rp(CRATE.darkened(0.12)))
			L.beam(pt, T, Vector3(-0.2, -0.8, 3.4), Vector3(-0.2, 0.8, 3.4), 0.2, 0.2, L.rp(CRATE))
			L.cylr(pt, T, -0.2, 3.1, -0.12, 0.12, 0.34, L.rp(STEEL), 8)
			L.rod(pt, T, Vector3(-0.2, 0.0, 2.8), Vector3(-0.2, 0.0, 0.6), 0.025, L.rp(DARK), 3)
			M.loft(pt, T, [[1.1, _hump(-1.4, 0.5, 0.1)], [1.5, _hump(-1.4, 0.6, 0.55)], [1.9, _hump(-1.4, 0.5, 0.1)]], L.rp(Color8(96, 82, 60)))


## Cross-section of a low mound centred at r = rc: half-width w, height h (z from 0).
static func _hump(rc: float, w: float, h: float, z0 := 0.0, n := 7) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := PI * i / float(n - 1)
		out.append(Vector2(rc + cos(a) * w, z0 + sin(a) * h))
	out.append(Vector2(rc - w, z0))
	return out


## Circular cross-section centred at (zc, rc) with radius rad (for spheres and dishes built as lofts).
static func _ball(zc: float, rc: float, rad: float, n := 9) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / float(n)
		out.append(Vector2(rc + cos(a) * rad, zc + sin(a) * rad))
	return out
