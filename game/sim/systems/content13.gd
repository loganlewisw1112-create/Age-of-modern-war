extends RefCounted
## G13 data accessor (CONTRACTS C10). G13 data lives here and in res://content13/, never under content/, so
## Content.rules(), Content.unit() and every production list stay byte-identical when G13 is off.
## No class_name: preload by const. Pure data; nothing here reads or writes the world except unlocks().

## PROVISIONAL first-pass numbers (CONTRACTS C12; each anchored there).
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
	return TEMPLATES.get(id, {})


static func is_g13_template(id: String) -> bool:
	return TEMPLATES.has(id)


## G13 unit definitions (slice 2+ reads res://content13/units13.json). Slice 1 adds none.
static func units() -> Dictionary:
	return {}


## G13 production recipes per building (slice 2+). Slice 1 adds none.
static func production() -> Dictionary:
	return {}


## G13 recipes a building adds; [] unless the match has G13 on.
static func unlocks(w: SimWorld, building_def: String) -> Array:
	if not w.sys_state.has("network13"):
		return []
	return (production().get(building_def, []) as Array).duplicate()


## The G13 part of the replay header's units_hash (C10): every G13 unit definition.
static func units_hash_part() -> Dictionary:
	return units()
