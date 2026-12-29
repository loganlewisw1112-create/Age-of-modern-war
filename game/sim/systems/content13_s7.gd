extends RefCounted
## G13 slice 7 content (alias CS7): hull classes, packages, borer branches, template tables and the shape of every order. Pure data, no class_name, no state,
## nothing filled later (B-328: the view and the sim read it at the same time). Rules: design13.gd. Contract: CONTRACTS_S7 sections 3 to 7.
## All numbers are PROVISIONAL; the anchor each one was set against stands beside it.

# ================================================================ hulls
## Places a class of hull has, in the order they are shown and stored.
const SLOT_ORDER := ["branch", "armour", "top", "front", "drive", "systems"]
const SLOT_NAMES := {"branch": "branch", "armour": "armour", "top": "roof", "front": "front", "drive": "drive", "systems": "systems"}
const CLASSES := {
	"armoured": {"name": "Armoured", "slots": ["armour", "top", "drive", "systems"]},
	"truck": {"name": "Trucks", "slots": ["armour", "drive", "systems"]},
	"inside": {"name": "Robots and carriers", "slots": ["drive", "systems"]},   # nothing visible
	"borer": {"name": "Borers", "slots": ["branch", "drive", "systems"]},
}
## Armoured hulls with a free bow: one place more.
const FRONT := ["mbt", "ifv", "a_old_tank", "a_laser_tank", "g71_hunter_tank", "a_apc", "g7_cn_strike_apc", "g7_op_tactical_apc"]
## Every base a design can start from. A definition that is not in this match's content is left out by Design13.bases (slice 6's three come with its merge).
const HULLS := {
	"mbt": "armoured", "ifv": "armoured", "a_old_tank": "armoured", "a_laser_tank": "armoured", "a_spaag": "armoured", "a_guided_arty": "armoured",
	"a_sp_howitzer": "armoured", "a_g71_breacher": "armoured", "a_g71_flame_tank": "armoured", "g71_hunter_tank": "armoured", "a_apc": "armoured",
	"a_cg_apc": "armoured", "g7_cn_strike_apc": "armoured", "g7_op_tactical_apc": "armoured",
	"a_aerostat": "truck", "a_ambulance": "truck", "a_bridge_layer": "truck", "a_cg_suit_cage_truck": "truck", "a_cg_ward_coach": "truck",
	"a_command_vehicle": "truck", "a_ew_truck": "truck", "a_g71_mlrs": "truck", "a_loiter_truck": "truck", "a_mine_clearer": "truck", "a_mlrs": "truck",
	"a_recon_car": "truck", "a_timber_harwarder": "truck", "logistics_truck": "truck",
	"a_ugv": "inside", "g71_ugv_mg": "inside", "g71_purge_bot": "inside", "g71_robot_mule": "inside", "a_packhorse": "inside", "a_rampart": "inside",
	"g8_cargo_carrier": "inside", "a_cg_exo_mule": "inside", "a_cg_ghost_runner": "inside", "a_cg_net_ugv": "inside", "a_cg_seismic_crawler": "inside",
	"a_g71_drone_ambulance": "inside", "a_g71_heavy_mech": "inside", "a_g71_light_mech": "inside", "a_g13_carrier": "inside",
	# slice 8: its robots keep their own weapon variants and levels, a package never changes a weapon
	"a_ugv_l_picket": "inside", "a_ugv_l_breaker": "inside", "a_ugv_l_skyward": "inside", "a_ugv_m_picket": "inside", "a_ugv_m_breaker": "inside",
	"a_ugv_m_skyward": "inside", "a_ugv_h_picket": "inside", "a_ugv_h_breaker": "inside", "a_ugv_h_skyward": "inside", "a_juggernaut": "inside",
	"a_anvil_fuel_robot": "inside", "a_anvil_repair_mite": "inside",
	"a_g13_splitter": "inside", "a_g13_cask": "inside", "a_g13_ejector": "inside",   # slice 6
	"a_mb_wraith": "borer", "a_mb_needle": "borer", "a_mb_viper": "borer", "a_mb_delver": "borer", "a_mb_badger": "borer", "a_mb_striker": "borer",
	"a_mb_watchdog": "borer", "a_mb_ironclad": "borer", "a_mb_titan": "borer", "a_mb_leviathan": "borer", "a_mb_phantom": "borer", "a_mb_atlas": "borer",
}

# ================================================================ packages
## {name, slot, price, ticks, seen: drawn on the vehicle, size: cm added to (width, length, height)} and its effects, all in percent of the plain vehicle:
##   taken   damage of every hit      guided  hits of guided weapons and rockets      air  hits from aircraft and drones      front  hits from the front
##   speed   acc     and: sight (tiles more), springs (no speed loss from the other packages), kit (repairs itself), quiet (hundredths of a tile less noise)
## only: hull classes it is for (absent: every class with the slot).
const PACKS := {
	"plates": {"name": "Armour Plates", "slot": "armour", "taken": 88, "speed": 94, "seen": true, "size": [24, 0, 0], "ticks": 300,
		"price": {"credits": 140, "salvage": 60, "ore": 30}},   # depth12 applique 0.85 for a whole side at 250
	"slat": {"name": "Slat Cage", "slot": "armour", "guided": 70, "speed": 97, "seen": true, "size": [50, 30, 0], "ticks": 200,
		"price": {"credits": 80, "salvage": 50, "ore": 0}, "only": ["armoured"]},   # weld shop slat 60 / 40
	"mast": {"name": "Sensor Mast", "slot": "top", "sight": 2, "seen": true, "size": [0, 0, 10], "ticks": 240,
		"price": {"credits": 120, "salvage": 40, "ore": 20}},   # sight 9 of the mbt
	"cage": {"name": "Roof Cage", "slot": "top", "air": 70, "seen": true, "size": [0, 0, 40], "ticks": 200,
		"price": {"credits": 90, "salvage": 50, "ore": 0}},   # slat
	"nose": {"name": "Nose Armour", "slot": "front", "front": 85, "speed": 97, "seen": true, "size": [0, 45, 0], "ticks": 200,
		"price": {"credits": 110, "salvage": 50, "ore": 20}},   # plates
	"engine": {"name": "Uprated Engine", "slot": "drive", "speed": 112, "seen": false, "size": [0, 0, 0], "ticks": 360,
		"price": {"credits": 160, "salvage": 40, "ore": 40}},   # doctrine vehicle speed 1.10
	"springs": {"name": "Reinforced Springs", "slot": "drive", "springs": true, "seen": false, "size": [0, 0, 0], "ticks": 240,
		"price": {"credits": 90, "salvage": 30, "ore": 20}},
	"optics": {"name": "Better Optics", "slot": "systems", "acc": 108, "armed": true, "seen": false, "size": [0, 0, 0], "ticks": 240,
		"price": {"credits": 120, "salvage": 30, "ore": 30}},   # depth12 thermals 1.10 at 200 for a whole side
	"field_kit": {"name": "Field Repair Kit", "slot": "systems", "kit": true, "seen": false, "size": [0, 0, 0], "ticks": 200,
		"price": {"credits": 100, "salvage": 50, "ore": 10}},   # repair order: rules.repair
	"quiet": {"name": "Quiet Running", "slot": "drive", "quiet": 100, "seen": false, "size": [0, 0, 0], "ticks": 240,
		"price": {"credits": 120, "salvage": 30, "ore": 40}, "only": ["borer"], "rule": "rail13"},   # Signature13 REACH
}
## The Field Repair Kit: after `rest` ticks without moving or being hit, `percent` of the full strength every `every` ticks, up to `upto` percent.
const KIT := {"rest": 200, "every": 40, "percent": 1, "upto": 60}
const QUIET_LEAST := 300   # hundredths of a tile: Needle and Phantom (200) stay the quietest
## Rockets without guidance, which nothing in the weapon data marks (the class "at" holds cannon too, and since slice 8 a salvo can be twin machine guns).
const ROCKETS := ["at_rocket", "g5_at_rocket", "g5_team_at", "g71_at_tube", "heli_rockets", "uav_missile", "rocket_salvo", "g6_mlrs_rocket",
	"g6_mlrs_salvo_rocket", "g6_exo_missile", "g12_hornet_missile", "g12_harrier_rockets", "anvil_pods"]

## The twelve borer branches (VEH-03): each raises ONE thing its borer already has. how: support (understrike_support field) | value (another number of the
## borer) | tile (percent of a tile's time, a lower number is faster) | hp (percent of the full strength).
const BRANCHES := {
	"deep_echo": {"base": "a_mb_wraith", "name": "Deep Echo", "how": "support", "field": "survey_ticks", "from": 200, "to": 400},
	"long_ear": {"base": "a_mb_needle", "name": "Long Ear", "how": "support", "field": "raid_warning", "from": 60, "to": 100},
	"quick_fang": {"base": "a_mb_viper", "name": "Quick Fang", "how": "value", "field": "bore_ticks", "from": 85, "to": 70},
	"hard_bite": {"base": "a_mb_delver", "name": "Hard Bite", "how": "support", "field": "hard_rock_work", "from": 1, "to": 2},
	"full_squad": {"base": "a_mb_badger", "name": "Full Squad Hold", "how": "value", "field": "seats", "from": 8, "to": 12},
	"hot_swap": {"base": "a_mb_striker", "name": "Hot Swap", "how": "value", "field": "cooldown", "from": 600, "to": 400},
	"crossfire": {"base": "a_mb_watchdog", "name": "Crossfire", "how": "support", "field": "raid_guns", "from": 2, "to": 3},
	"ram_prow": {"base": "a_mb_ironclad", "name": "Ram Prow", "how": "hp", "field": "full_strength", "from": 100, "to": 120},
	"roof_master": {"base": "a_mb_titan", "name": "Roof Master", "how": "support", "field": "shoring_discount", "from": 50, "to": 75},
	"second_shift": {"base": "a_mb_leviathan", "name": "Second Shift", "how": "tile", "field": "gallery_tile", "from": 100, "to": 80},
	"far_reach": {"base": "a_mb_phantom", "name": "Far Reach", "how": "value", "field": "exit_range", "from": 14, "to": 20},
	"continuous_liner": {"base": "a_mb_atlas", "name": "Continuous Liner", "how": "tile", "field": "lining_tile", "from": 100, "to": 75},
}
const BRANCH_PRICE := 40   # percent of the borer's credits and ore, rounded to 10
const BRANCH_TICKS := 50   # percent of its build time

# ================================================================ saved designs and blueprints
const NAME_MAX := 24
const DESIGNS_MAX := 24
const BLUEPRINTS_MAX := 12

# ================================================================ blueprints below ground (blueprint13.gd)
## The order that builds each kind of part, and the rooms, full floors and wings it is given for. A room without a place here (hub, hangars, labs) is refused in
## words: "This floor is built by hand."
const PART_ORDERS := {
	"floor": {"order": "understrike_expand_floor", "survey": "understrike_survey_sector"},
	"room": {"order": "understrike_build_room", "types": ["workshop", "storage", "security", "barracks", "power", "air", "life_support", "water_plant", "medicine_lab",
		"hydroponics", "residential", "commons"]},
	"full": {"order": "network13_upgrade_floor", "types": ["workshop", "storage", "security"]},
	"wing": {"order": "understrike_plan", "types": ["workshop", "barracks", "security", "utility", "clinic"]},
	"corridor": {"order": "understrike_plan"},
	"gallery": {"order": "understrike_plan"},   # needs a Leviathan-class borer on the floor
	"stair": {"order": "understrike_plan"},
	"rear": {"order": "understrike_build_stairway"},
}
## The blueprints every Modern Human side has. Parts as in blueprint13.gd. PROVISIONAL.
const BUILT_IN := {
	"works": {"name": "Underground Works", "parts": [
		{"n": 1, "kind": "room", "floor": 1, "type": "workshop", "needs": []},
		{"n": 2, "kind": "full", "floor": 1, "type": "workshop", "needs": [1]},
		{"n": 3, "kind": "floor", "floor": 2, "needs": []},
		{"n": 4, "kind": "room", "floor": 2, "type": "storage", "needs": [3]},
		{"n": 5, "kind": "full", "floor": 2, "type": "storage", "needs": [4]},
		{"n": 6, "kind": "floor", "floor": 3, "needs": [3]},
		{"n": 7, "kind": "room", "floor": 3, "type": "power", "needs": [6]},
		{"n": 8, "kind": "corridor", "floor": 3, "cells": [Vector2i(7, -1), Vector2i(7, -2), Vector2i(7, -3), Vector2i(7, -4)], "from_hall": true, "to_hall": false, "needs": [6]},
		{"n": 9, "kind": "wing", "floor": 3, "type": "utility", "x": 8, "y": -5, "needs": [6, 8]},
	]},
	"fortress": {"name": "Underground Fortress", "parts": [
		{"n": 1, "kind": "room", "floor": 1, "type": "security", "needs": []},
		{"n": 2, "kind": "full", "floor": 1, "type": "security", "needs": [1]},
		{"n": 3, "kind": "floor", "floor": 2, "needs": []},
		{"n": 4, "kind": "room", "floor": 2, "type": "barracks", "needs": [3]},
		{"n": 5, "kind": "stair", "floor": 1, "x": 7, "y": -3, "needs": [3]},
		{"n": 6, "kind": "floor", "floor": 3, "needs": [3]},
		{"n": 7, "kind": "room", "floor": 3, "type": "storage", "needs": [6]},
	]},
}

# ================================================================ surface templates (job 7 fills this one)
## The surface templates (template13.gd), as they stand with rot 0; tiles from the top-left corner. parts, in building order: [building, x, y] or a straight run
## [building, x, y, x2, y2]. lanes: ground that stays free, [x, y, w, h]. middle: the tile that comes to lie on the chosen place; with `entrance` the
## bunker entrance whose middle that tile must be. PROVISIONAL.
## The Motor Pool stands before the Refinery and the Repair Bay, which need it. The guns of the Ring Fort stand in its wall: behind a wall they could not fire out.
const TEMPLATES := {
	"works_yard": {"name": "Works Yard", "size": [14, 12], "middle": [7, 14], "entrance": false,
		"desc": "Power, storage, a Motor Pool, a Refinery and a Repair Bay on one road that leads to the bunker.",
		"lanes": [[0, 3, 14, 2], [6, 5, 2, 7]],
		"parts": [["generator", 4, 8], ["generator", 8, 8], ["depot", 10, 5], ["motor_pool", 5, 0], ["refinery", 1, 0], ["a_repair_bay", 10, 0],
			["guard_tower", 0, 5], ["guard_tower", 13, 2]]},
	"ring_fort": {"name": "Ring Fort", "size": [15, 15], "middle": [7, 7], "entrance": true,
		"desc": "A wall with four towers, four guns and two gates around a bunker entrance.",
		"lanes": [[6, 0, 2, 4], [6, 11, 2, 4], [4, 4, 7, 2], [4, 9, 7, 2], [4, 6, 2, 3], [9, 6, 2, 3]],
		"parts": [["generator", 2, 6], ["a_t7_hmg_nest", 5, 0], ["a_t7_hmg_nest", 8, 14], ["a_t7_autocannon", 8, 0], ["a_t7_autocannon", 5, 14],
			["a_wall_tower", 0, 0], ["a_wall_tower", 14, 0], ["a_wall_tower", 0, 14], ["a_wall_tower", 14, 14],
			["a_gate", 6, 0, 7, 0], ["a_gate", 6, 14, 7, 14],
			["a_wall", 1, 0, 4, 0], ["a_wall", 9, 0, 13, 0], ["a_wall", 1, 14, 4, 14], ["a_wall", 9, 14, 13, 14], ["a_wall", 0, 1, 0, 13], ["a_wall", 14, 1, 14, 13]]},
}

# ================================================================ reorganization (job 8 fills this one)
const REORG := {"line": 12}   # entries kept in company.line13

# ================================================================ orders
## Every order of the slice and the exact type of its fields; `?` = may be left out. Nothing is converted: a 1.0 or "1" for an id, a list for `packs` or a 1 for
## `now` is refused. to: the file that answers it. A new field: one word here.
const BAD_SHAPE := "This order is not valid."
const ORDERS := {
	"design13_save": {"to": "design", "name": "text", "base": "text", "packs": "packs", "design_id": "int?"},
	"design13_rename": {"to": "design", "design_id": "int", "name": "text"},
	"design13_delete": {"to": "design", "design_id": "int"},
	"retrofit13_order": {"to": "retrofit", "building_id": "int", "vehicle_id": "int", "design_id": "int?", "packs": "packs?"},
	"retrofit13_cancel": {"to": "retrofit", "building_id": "int", "vehicle_id": "int"},
	"blueprint13_copy": {"to": "blueprint", "building_id": "int", "name": "text"},
	"blueprint13_delete": {"to": "blueprint", "blueprint_id": "blueprint"},
	"blueprint13_go": {"to": "blueprint", "building_id": "int", "blueprint_id": "blueprint", "skip": "ints", "now": "bool"},
	"blueprint13_change": {"to": "blueprint", "building_id": "int", "skip": "ints", "now": "bool"},
	"blueprint13_cancel": {"to": "blueprint", "building_id": "int"},
	"template13_place": {"to": "template", "template": "text", "origin": "cell", "rot": "int", "unit_ids": "ints", "skip": "ints"},
	"template13_cancel": {"to": "template", "job_id": "int", "undo": "bool"},
	"reorg13_split": {"to": "reorg", "company_id": "int", "platoons": "ints", "name": "text"},
	"reorg13_merge": {"to": "reorg", "company_id": "int", "to_company": "int"},
	"reorg13_transfer": {"to": "reorg", "platoon_id": "int", "to_company": "int"},
	"reorg13_refit": {"to": "reorg", "company_id": "int", "building_id": "int", "design_id": "int", "back": "bool"},
	"reorg13_cancel": {"to": "reorg", "job_id": "int"},
}


## "" when every field of this order has its exact type. Orders of other slices pass, but for a queue_unit that names a design.
static func shape_error(cmd: Dictionary) -> String:
	var type = cmd.get("type", "")
	if type is String and type == "queue_unit" and cmd.has("design_id"):
		return "" if typeof(cmd.design_id) == TYPE_INT else BAD_SHAPE
	var fields: Dictionary = ORDERS.get(type, {})
	for field in fields:
		if field == "to":
			continue
		var kind := String(fields[field])
		if not cmd.has(field):
			if kind.ends_with("?"):
				continue
			return BAD_SHAPE
		if not _is_kind(cmd[field], kind.trim_suffix("?")):
			return BAD_SHAPE
	return ""


static func _is_kind(v: Variant, kind: String) -> bool:
	match kind:
		"int":
			return typeof(v) == TYPE_INT
		"text":
			return typeof(v) == TYPE_STRING
		"bool":
			return typeof(v) == TYPE_BOOL
		"cell":
			return typeof(v) == TYPE_VECTOR2I
		"ints":
			return typeof(v) == TYPE_ARRAY and (v as Array).all(func(x): return typeof(x) == TYPE_INT)
		"packs":
			return typeof(v) == TYPE_DICTIONARY and (v as Dictionary).keys().all(func(k): return typeof(k) == TYPE_STRING and typeof(v[k]) == TYPE_STRING)
		"blueprint":   # a saved one has a number, a built-in one a word (BUILT_IN)
			return typeof(v) in [TYPE_INT, TYPE_STRING]
	return false


# ================================================================ reads
## The places of a base, in order; [] when it cannot take packages.
static func slots_of(base: String) -> Array:
	if not HULLS.has(base):
		return []
	var out: Array = (CLASSES[HULLS[base]].slots as Array).duplicate()
	if FRONT.has(base):
		out.append("front")
		out.sort_custom(func(a, b): return SLOT_ORDER.find(a) < SLOT_ORDER.find(b))
	return out


## The row of a package or a branch, {} when there is none.
static func pack(pid: String) -> Dictionary:
	return PACKS.get(pid, BRANCHES.get(pid, {}))


static func slot_of(pid: String) -> String:
	return "branch" if BRANCHES.has(pid) else String(PACKS.get(pid, {}).get("slot", ""))


## True for a package one sees on the vehicle (a branch always).
static func is_seen(pid: String) -> bool:
	return BRANCHES.has(pid) or bool(PACKS.get(pid, {}).get("seen", false))
