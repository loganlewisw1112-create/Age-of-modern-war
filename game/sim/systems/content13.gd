extends RefCounted
## G13 data accessor (CONTRACTS C10). G13 data lives here and in res://content13/, never under content/, so
## Content.rules(), Content.unit() and every production list stay byte-identical when G13 is off.
## No class_name: preload by const. Pure data; nothing here reads or writes the world except unlocks().

const C6 = preload("res://sim/systems/content13_s6.gd")   # slice 6 tables

## PROVISIONAL first-pass numbers (CONTRACTS C12; each anchored there).
const C4 = preload("res://sim/systems/content13_s4.gd")   # slice 4: the station wing
const C5 = preload("res://sim/systems/content13_s5.gd")   # slice 5: the air wing
const RULES := {
	"BORE_ORE": 8, "BORE_TICKS": 40,               # per tile of a bored link (GALLERY_COST ore 8)
	"LINE_ORE": 6, "LINE_TICKS": 30,               # per tile lined by an Atlas-class borer
	"LINK_HP": 400, "LINK_HP_PER_TILE": 20,
	"LINK_CLEARANCE": 2, "LINK_CAPACITY": 4, "LANE_LIMIT": 2,
	"MIN_LINK": 8, "MAX_LINK": 120,                # tiles
	"MIN_STEP": 20,                                # milli-tiles a tick
	"CUT_WAIT_TICKS": 200,
	"REOPEN_COST": {"ore": 70}, "REOPEN_TICKS": 400,
	"COLLAPSE_SPAN": 3,
}

## Dig-zone wing templates G13 adds (same shape as UnderstrikeWorks11.TEMPLATES). PROVISIONAL cost and fit time.
const TEMPLATES := {
	"portal": {"name": "Link Portal", "size": Vector2i(5, 6), "door": 3, "cost": {"credits": 400, "ore": 90, "timber": 100},
		"fit_ticks": 240, "vehicles": true, "icon": "us_portal", "bay": Vector2(2.5, 0.8),
		"function": "Link portal: where a bored link meets this floor", "props": []},
}


static func rule(k: String) -> Variant:
	return RULES[k]


## A G13 wing template, or {} when `id` is not one.
static func template(id: String) -> Dictionary:
	return TEMPLATES.get(id, C4.TEMPLATES.get(id, C6.WINGS.get(id, {})))


static func is_g13_template(id: String) -> bool:
	return TEMPLATES.has(id) or C4.TEMPLATES.has(id) or C6.WINGS.has(id)


## ---- What rides the carrier (plan s2 Q9, CONTRACTS D6). PROVISIONAL.
## Carry limits: width x length x height in metres. Vector3(x = width, y = length, z = height).
const CARRY_LIMITS := Vector3(3.7, 10.0, 3.3)

## Measured sizes in metres, Vector3(length, width, height), of every Human A ground vehicle def (move_class vehicle, not a borer)
## that has a model in the art upgrade (art_upgrade_preview/source/upg/probe.json "sz", measured from the model's own points,
## read only). The APC's height is its solid top (remote weapon station 2.94 m); its whip aerial reaches 3.38 m (carrier RESEARCH.md
## section 2) and the owner-set rule is that the APC fits.
const CARRY_MEASURED := {
	"a_apc": Vector3(7.05, 3.68, 2.94),
	"a_command_vehicle": Vector3(7.10, 3.44, 3.15),
	"a_g71_breacher": Vector3(6.36, 3.56, 2.93),
	"a_g71_drone_ambulance": Vector3(2.62, 1.56, 1.75),
	"a_g71_flame_tank": Vector3(6.90, 3.38, 2.55),
	"a_g71_mlrs": Vector3(6.89, 3.56, 2.65),
	"a_guided_arty": Vector3(9.40, 3.33, 3.25),
	"a_mine_clearer": Vector3(8.89, 3.67, 3.15),
	"a_mlrs": Vector3(7.00, 3.32, 3.14),
	"a_old_tank": Vector3(9.54, 3.40, 2.32),
	"a_recon_car": Vector3(6.20, 3.24, 3.24),
	"g71_hunter_tank": Vector3(9.20, 3.43, 2.88),
	"g71_purge_bot": Vector3(2.55, 2.55, 1.03),
	"g8_cargo_carrier": Vector3(3.10, 2.28, 1.95),
	"ifv": Vector3(6.92, 3.38, 3.06),
	"logistics_truck": Vector3(9.68, 3.30, 3.14),
	"a_aerostat": Vector3(6.20, 4.07, 9.70),
	"a_ambulance": Vector3(7.42, 3.08, 3.90),
	"a_bridge_layer": Vector3(10.53, 3.80, 3.38),
	"a_ew_truck": Vector3(9.68, 3.30, 6.94),
	"a_g71_light_mech": Vector3(4.42, 3.45, 5.75),
	"a_laser_tank": Vector3(6.80, 3.32, 3.91),
	"a_loiter_truck": Vector3(9.68, 3.30, 4.27),
	"a_sp_howitzer": Vector3(10.67, 3.36, 3.32),
	"a_spaag": Vector3(7.52, 3.34, 3.50),
	"g7_cn_strike_apc": Vector3(8.45, 3.52, 3.40),
	"g7_op_tactical_apc": Vector3(7.45, 3.52, 3.57),
	"mbt": Vector3(11.91, 4.00, 2.66),
}

## Fits (<= 10 long, 3.7 wide, 3.3 tall): the measured list above that is inside CARRY_LIMITS.
const CARRY_FITS := ["a_apc", "a_command_vehicle", "a_g71_breacher", "a_g71_drone_ambulance", "a_g71_flame_tank", "a_g71_mlrs", "a_guided_arty", "a_mine_clearer", "a_mlrs", "a_old_tank", "a_recon_car", "g71_hunter_tank", "g71_purge_bot", "g8_cargo_carrier", "ifv", "logistics_truck"]

## NOT VERIFIED (no model measurement exists; left OUT of CARRY_FITS): a_cg_apc, a_cg_exo_mule, a_cg_ghost_runner, a_cg_net_ugv, a_cg_seismic_crawler, a_cg_suit_cage_truck, a_cg_ward_coach, a_g71_heavy_mech, a_packhorse, a_paladin, a_rampart, a_timber_harwarder, a_ugv, g71_robot_mule, g71_ugv_mg, g7_cn_barrier, g7_cn_sentry, g7_cns_aegis, g7_cns_bastion, g7_cns_breaker, g7_cns_purifier.
## Borers, aircraft, hover craft and the carrier itself never ride (D6).

const UNITS_PATH := "res://content13/units13.json"
const PRODUCTION_PATH := "res://content13/production13.json"
const CARRIER := "a_g13_carrier"
const ENTRANCE := "a_understrike_entrance"   # = Understrike11.ENTRANCE

## B-328 (orch round26b): filled whole when this script loads, before any match has a sim thread, and never written again: the view and the sim read them
## at the same time.
static var _units_cache := _read_units()
static var _prod_cache := (_read(PRODUCTION_PATH).get("recipes", {}) as Dictionary).duplicate(true)
static var _unlocks_cache := (_read(PRODUCTION_PATH).get("unlocks", {}) as Dictionary).duplicate(true)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## G13 unit definitions (res://content13/units13.json, keys starting "_" are notes).
static func units() -> Dictionary:
	return _units_cache


static func _read_units() -> Dictionary:
	var out := {}
	var raw := _read(UNITS_PATH)
	for k in raw:
		if not String(k).begins_with("_"):
			out[k] = raw[k]
	return out.merged(C5.units())   # slice 5: the aircraft of the wing


## A G13 unit of any slice by id: slice 6 keeps its own file, outside units_hash_part. {} when there is none.
static func unit_row(id: String) -> Dictionary:
	return units().get(id, C6.units().get(id, {}))


## A G13 recipe of any slice by id, or {}.
static func recipe_row(id: String) -> Dictionary:
	return recipes().get(id, C6.recipes().get(id, {}))


## G13 production rows by recipe id (the shape of content/production.json rows).
static func recipes() -> Dictionary:
	return _prod_cache


## G13 production recipes per building def: {building def: [recipe ids]}.
static func production() -> Dictionary:
	return _unlocks_cache


## G13 recipes a building adds; [] unless the match has G13 on.
static func unlocks(w: SimWorld, building_def: String) -> Array:
	if not w.sys_state.has("network13"):
		return []
	var out: Array = (production().get(building_def, []) as Array).duplicate()
	if building_def == ENTRANCE and w.sys_state.has("finds13"):
		out.append_array(C6.recipes().keys())   # slice 6: the machines of the finds
	return out


## True for a G13 recipe whose unit is built in a workshop bay (like a borer), never in the barracks.
static func is_carrier_recipe(item: String) -> bool:
	return item != "" and recipes().has(item) and (recipes()[item].get("spawns", []) as Array).has(CARRIER)


## True for every G13 recipe built in a workshop bay: the carrier and the slice 6 machines.
static func is_bay_recipe(item: String) -> bool:
	return is_carrier_recipe(item) or C6.is_bay_recipe(item)


## True when a vehicle def fits on the carrier (CARRY_FITS).
static func fits_carrier(def_id: String) -> bool:
	return CARRY_FITS.has(def_id)


## G13 building definitions (slice 5: the launch portal and the aircraft pad).
static func buildings() -> Dictionary:
	return C5.buildings()


## G13 weapons and research projects (slice 5: the air wing's).
static func weapons() -> Dictionary:
	return C5.weapons()


static func research() -> Dictionary:
	return C5.research()


## The G13 part of the replay header's units_hash (C10): every G13 unit definition.
static func units_hash_part() -> Dictionary:
	return units()
