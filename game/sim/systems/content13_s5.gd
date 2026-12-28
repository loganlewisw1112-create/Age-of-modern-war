extends RefCounted
## G13 slice 5 content: the air wing's floors, tubes and timings (AIR-01, AIR-02). Pure data, no class_name: preload by const.
## The floors' rooms are the approved layouts (docs/g13/AIR_WING_DESIGNS.md "Bunker stack", stack_fit.json); floor cost, time and power are a first
## pass, PROVISIONAL, set against the full Workshop (1100 / 260 / 275, 1600 ticks, power 50). No vehicles park on them (`bays`), as in the hub.
## Tubes, portals and timings: content13/air/*.json, read once when this script loads (B-328: the view and the sim read them at the same time).

const STAGE := 10            # owner: the air wing's chains start at Stage 10
## An air floor on its bunker's own grid (power13.gd): the air wing counts as Defense (owner's answer 7). It draws this share of its `power`: 15 for a factory, between
## Security (10) and the Workshop room (20). So a bunker with all seven runs with one Power room, with every
## other room too with two; at full value it took five. PROVISIONAL
const GRID_CLASS := "defense"
const GRID_PERCENT := 30
const GRID_WHY := "Not enough power for the %s floor: it works at half speed."
const PITCH := 6             # tiles from floor to floor: 24 m (owner, 2026-12-10)
const PORTAL := "a_g13_air_portal"
const PAD := "a_g13_air_pad"
const RAMP := "a_g13_air_ramp"   # AIR-05: the Basilisk's own portal
const CRADLE := "a_g13_air_cradle"   # AIR-06: the Seraph's own portal

const AIR_BASILISK := {
	"name": "Basilisk", "function": "Basilisk floor: air-defence interceptors, built here and shot up their own ramp tube",
	"slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [
	{"name": "hangar for 24", "zone": "north", "rect": [2.9, -13.0, 17.1, 13.0]},
	{"name": "weapons lift room", "zone": "north", "rect": [2.9, -3.0, 5.0, 3.0]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 1800, "ore": 420, "timber": 450}, "ticks": 2400, "power": 50, "art": {}, "unlock_stage": STAGE, "depth_limit": 13, "rises": ["basilisk_ramp"],
}

const AIR_SERAPH := {
	"name": "Seraph", "function": "Seraph floor: heavy medevac aircraft with their own cradle tube",
	"slice": 5, "hall": Vector2i(20, 14), "pans": true, "pan_extent": Vector2i(24, 20),
	"back_rooms": [
	{"name": "roll-door room", "zone": "north", "rect": [7.0, -3.0, 3.0, 3.0]},
	{"name": "service lift room", "zone": "north", "rect": [4.0, -2.5, 2.0, 2.5]},
	{"name": "build module 54x34", "zone": "north", "rect": [-3.5, -13.5, 13.5, 8.5]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 1800, "ore": 420, "timber": 450}, "ticks": 2400, "power": 50, "art": {}, "unlock_stage": STAGE, "depth_limit": 14, "rises": ["seraph_tube"],
}

const AIR_HOSPITAL := {
	"name": "Hospital", "function": "Hospital floor: the wounded the Seraphs bring in are treated here",
	"slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [
	{"name": "services landing + gas plant", "zone": "north", "rect": [1.0, -12.0, 14.0, 11.0]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 1200, "ore": 280, "timber": 300}, "ticks": 1800, "power": 40, "art": {}, "unlock_stage": STAGE, "depth_limit": 12,
}

const AIR_GRYPHON := {
	"name": "Gryphon", "function": "Gryphon floor: assault transports, built here and launched up the central tube",
	"slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [
	{"name": "6-bay garage", "zone": "north", "rect": [-0.2, -14.6, 13.2, 9.85]},
	{"name": "taxi tunnel", "zone": "north", "rect": [9.8, -4.75, 3.2, 4.75]},
	{"name": "weapons lift room", "zone": "north", "rect": [2.8, -4.5, 6.6, 4.5]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 2000, "ore": 460, "timber": 500}, "ticks": 2400, "power": 50, "art": {}, "unlock_stage": STAGE, "depth_limit": 15, "tube": true,
}

const AIR_WYVERN := {
	"name": "Wyvern", "function": "Wyvern floor: strike fighters, built here and launched up the central tube",
	"slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [
	{"name": "hangar 39x38", "zone": "north", "rect": [8.0, -9.4, 9.8, 9.4]},
	{"name": "weapons lift room", "zone": "north", "rect": [-3.0, -13.0, 14.5, 13.8]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 1800, "ore": 420, "timber": 450}, "ticks": 2400, "power": 50, "art": {}, "unlock_stage": STAGE, "depth_limit": 13, "tube": true,
}

const AIR_FURIES := {
	"name": "Furies", "function": "Furies floor: drones, built here and fired up the central tube in salvos",
	"slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [
	{"name": "weapons lift room", "zone": "north", "rect": [2.0, -4.8, 5.8, 4.8]},
	{"name": "canister store", "zone": "north", "rect": [9.5, -7.5, 10.0, 6.5]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 1600, "ore": 380, "timber": 400}, "ticks": 2200, "power": 50, "art": {}, "unlock_stage": STAGE, "tube": true,
}

const AIR_STORES := {
	"name": "Deep stores", "function": "Deep stores: missiles, fuel and the launch energy bank",
	"slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [
	{"name": "weapons lift loading station", "zone": "north", "rect": [4.5, -2.5, 2.5, 2.5]},
	{"name": "vent shaft", "zone": "north", "rect": [1.0, -4.0, 3.0, 3.0]},
	{"name": "Wyvern shaft landing", "zone": "north", "rect": [-2.5, -8.0, 2.6, 2.6]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 1200, "ore": 320, "timber": 300}, "ticks": 1800, "power": 30, "art": {}, "unlock_stage": STAGE,
}

## The owner's order, shallow to deep (2026-12-10): the only one in which no room, tube or shaft cuts another. Ordinary floors may stand between.
const ORDER := ["air_basilisk", "air_seraph", "air_hospital", "air_gryphon", "air_wyvern", "air_furies", "air_stores"]
const FLOORS := {"air_basilisk": AIR_BASILISK, "air_seraph": AIR_SERAPH, "air_hospital": AIR_HOSPITAL, "air_gryphon": AIR_GRYPHON, "air_wyvern": AIR_WYVERN, "air_furies": AIR_FURIES, "air_stores": AIR_STORES}

## What a room of this type draws on its bunker's own grid: [class, units], [] when it is no air floor.
static func grid_row(type: String) -> Array:
	return [GRID_CLASS, int(FLOORS[type].power) * GRID_PERCENT / 100] if FLOORS.has(type) else []


const DIR := "res://content13/air/"
static var _portals := _read("portals")
static var _timings := _read("timings")
static var _aircraft := _read("aircraft")   # AIR-03, 04, 08, 10: aircraft, their factories, weapons and research
static var _types: Dictionary = _aircraft.get("types", {})
static var _factories: Dictionary = _aircraft.get("factories", {})
static var _drones := _read("drones")   # AIR-07: the Furies, their store, magazine and flight
static var _weapons: Dictionary = _aircraft.get("weapons", {}).merged(_drones.get("weapons", {}))
static var _stores := _read("stores")   # AIR-11: weapons lifts and the deep stores
static var _hospital := _read("hospital")   # AIR-12: wards, the medical services lift, medical stores; DEF-07: raids


## One file, whole numbers as int, its notes (keys starting "_") left out.
static func _read(file: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DIR + file + ".json")) if FileAccess.file_exists(DIR + file + ".json") else null
	return _clean(parsed) if parsed is Dictionary else {}


static func _clean(v: Variant) -> Variant:
	if v is float:
		return int(v) if v == floorf(v) else v
	if v is Array:
		return v.map(_clean)
	if not v is Dictionary:
		return v
	var out := {}
	for k in v:
		if not String(k).begins_with("_"):
			out[k] = _clean(v[k])
	return out


## portal | section | pad | repair.
static func part(id: String) -> Dictionary:
	return _portals[id] if _portals.has(id) else {}


## A launch-control time in ticks.
static func ticks(id: String) -> int:
	return int(_timings[id])


## Building definitions Content.building falls back to.
static func buildings() -> Dictionary:
	return _portals.get("buildings", {})


## An aircraft type of the wing ("wyvern", "gryphon" ...), or {}.
static func craft(type: String) -> Dictionary:
	return _types[type] if _types.has(type) else {}


## The factory and hangar of an air floor type, or {} for a floor that builds no aircraft.
static func factory(floor_type: String) -> Dictionary:
	return _factories[floor_type] if _factories.has(floor_type) else {}


static func wing_rule(id: String) -> int:
	return int(_aircraft.rules[id])


## AIR-07: types | magazine | store | lines | swarm (content13/air/drones.json).
static func furies(part: String) -> Dictionary:
	return _drones[part]


## AIR-11: lifts | store | rules (content13/air/stores.json).
static func stores(part: String) -> Dictionary:
	return _stores[part]


## AIR-12: wards | rules | lift | stores; DEF-07: raids (content13/air/hospital.json).
static func hospital(part: String) -> Dictionary:
	return _hospital[part]


## Unit, weapon and research definitions Content falls back to.
static func units() -> Dictionary:
	return _aircraft.get("units", {}).merged(_drones.get("units", {}))


static func weapons() -> Dictionary:
	return _weapons


static func research() -> Dictionary:
	return _aircraft.get("research", {})


## Place in the owner's order, or -1 for a floor that is not an air floor.
static func rank(type_id: String) -> int:
	return ORDER.find(type_id)
