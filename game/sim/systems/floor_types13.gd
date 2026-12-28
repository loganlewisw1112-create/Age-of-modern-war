extends RefCounted
## G13 FLR-01: the floor-type table and the floor / shaft placement check (docs/g13/FULL_FLOORS.md sections 3, 4, 9).
## Pure data and pure functions: nothing here reads or writes a match. No type is playable in slice 1 (every "slice" is 2+).
##
## Plan grid: tile (0, 0) is the hall's north-west corner, x east, y south, 4 m a tile (the grid of
## docs/g13/maglev/stack_fit.json, converted from metres). Back rooms sit behind the north wall (y < 0) or the west wall
## (x < 0); the lab also has one strip east of the hall. A rect is [x, y, w, h] in tiles. floor_index is 0-based (0 = B1).
##
## bunker_rec (the Network13 bunker record, C3):
##   "floor_types": {floor_index: type_id}     floors that exist or are ordered
##   "shafts": [{"name", "rect": [x, y, w, h], "top": int, "bottom": int, "own": [floor_index], "hall_ok": bool}]
##       a shaft passes through floors top..bottom except the floors in "own" (they hold it themselves)
## Every number below is PROVISIONAL (FULL_FLOORS.md: "balance pass before its slice closes"); room and shaft rects are the
## approved layouts' real positions (Verified by script 2026-12-15), the rest is first pass.
##
## Table fields: name, slice (the slice that builds it), hall (tiles), pans + pan_extent (tiles the view pans over),
## back_rooms [{name, zone, rect}], landing, bays, only_floor (-1 none), deepest_only, per_bunker (-1 none),
## cost {credits, ore, timber = credits / 4}, ticks (20 a second), power, art, unlock_stage; optional "hall_items" [{name, rect}]
## (the approved hall layout, slice 2 floors: what a rear stairway would stand in), "tube" (uses the central
## launch tube), "rises" (ids of SHAFTS this floor adds from its own level up to the surface), "depth_limit" (see below).

const DEPTH_MAX := 10   # tiles a back room may reach behind a wall (decision 4 keeps the PLAYER's dig zone at 6)
## The approved air wing floors and the maglev terminal reach deeper than DEPTH_MAX (Gryphon garage 14.6, Seraph build module
## 13.5, maglev throats 15): their entries carry "depth_limit" set to the real approved depth. The four full floors have none.

## Things that run through floors. "rect" is [x, y, w, h] in tiles; "hall_ok": passes through every hall by design.
const SHAFTS := {
	"main_lift": {"name": "main lift", "rect": [1.0, 1.0, 4.0, 4.0], "hall_ok": true},          # understrike_floor11.gd LIFT, every floor
	"main_stairs": {"name": "main stairs", "rect": [1.0, 9.0, 2.0, 3.0], "hall_ok": true},      # understrike_floor11.gd STAIRS
	"central_tube": {"name": "central launch tube", "rect": [-13.5, 0.75, 12.5, 12.5]},         # Wyvern, Gryphon, Furies floors
	"shared_weapons_lift": {"name": "shared weapons lift", "rect": [5.1, -2.35, 1.8, 2.2]},
	"wyvern_weapons_shaft": {"name": "Wyvern weapons shaft", "rect": [-2.5, -8.0, 2.6, 2.6]},
	"basilisk_ramp": {"name": "Basilisk ramp", "rect": [8.0, -10.0, 3.0, 9.0]},
	"seraph_tube": {"name": "Seraph tube", "rect": [20.5, -9.0, 7.5, 8.0]},
	"terminal_lift": {"name": "maglev terminal lift", "rect": [42.5, 11.25, 4.0, 6.0]},
	"small_launch_tube": {"name": "small launch tube", "rect": [24.0, -11.0, 4.5, 4.5]},
	"big_launch_tube": {"name": "big launch tube", "rect": [39.0, 33.5, 8.0, 4.5]},
	"heavy_lift": {"name": "maglev heavy lift", "rect": [1.0, 33.0, 6.0, 5.0]},
}
const C4 = preload("res://sim/systems/content13_s4.gd")   # slice 4: the hub
const BUILT_IN := ["main_lift", "main_stairs"]   # on every floor of every bunker

## B-352: where vehicles leave and wait for the main lift on a full Workshop or Storage (read by Floor11.lift_at): in the drive aisle, on the lift's open
## south side. G12's landing (Floor11.LIFT_LANDING, 5.6, 3.0) stands in the wash bay wall of the one and in the skip hopper of the other. Floor11._landing
## spreads arrivals over 0.8 tiles along the aisle only, so each drives off in a straight line and the longest hull that rides the lift (Atlas, 4.7
## tiles) clears the walls, the racks and the stairs.
const AISLE_LANDING := Vector2(2.4, 5.5)

const TYPES := {
	"security": {
		"name": "Security + command", "slice": 4, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # FULL_FLOORS 4, 9: floor 1 only

		"back_rooms": [
		{"name": "CBRN filter plant", "zone": "north", "rect": [11.5, -6.0, 3.5, 3.0]},
		{"name": "CBRN corridor", "zone": "north", "rect": [12.5, -3.0, 1.0, 3.0]},
		{"name": "escape shaft + cable vault", "zone": "north", "rect": [16.0, -6.0, 3.5, 3.0]},
		{"name": "escape corridor", "zone": "north", "rect": [16.5, -3.0, 1.0, 3.0]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(12.5, 1.75), Vector2(14.5, 1.75)],   # slice 4: the QRF vehicle bays, behind the sally port
		"hall_items": [   # docs/g13/security/layout_security_v2.json, metres / 4
		{"name": "gatehouse", "rect": [7.0, 4.0, 3.0, 2.0]}, {"name": "sally port", "rect": [7.5, 0.0, 4.0, 4.0]},
		{"name": "QRF vehicle bays", "rect": [11.5, 0.0, 4.0, 3.5]}, {"name": "ready room", "rect": [15.5, 0.0, 2.25, 3.5]},
		{"name": "armory", "rect": [18.0, 0.0, 2.0, 4.0]}, {"name": "guard mount room", "rect": [18.0, 5.0, 2.0, 3.0]},
		{"name": "headquarters", "rect": [11.0, 5.0, 9.0, 9.0]},
		],
		"only_floor": 0, "deepest_only": false, "per_bunker": 1,
		"cost": {"credits": 1000, "ore": 240, "timber": 250}, "ticks": 1600, "power": 40, "art": {}, "unlock_stage": 8,
	},
	"storage": {
		"name": "Storage", "slice": 2, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
		"back_rooms": [
		{"name": "dust filter plant", "zone": "north", "rect": [9.0, -6.0, 3.5, 3.0]},
		{"name": "dust plant corridor", "zone": "north", "rect": [10.0, -3.0, 1.0, 3.0]},
		{"name": "assay lab", "zone": "north", "rect": [14.0, -6.0, 2.5, 3.0]},
		{"name": "assay corridor", "zone": "north", "rect": [14.0, -3.0, 1.0, 3.0]},
		{"name": "belt + spares store", "zone": "west", "rect": [-7.0, 1.0, 4.0, 3.0]},
		{"name": "spares corridor", "zone": "west", "rect": [-3.0, 2.0, 3.0, 1.0]},
		{"name": "line control + welfare", "zone": "west", "rect": [-7.0, 7.5, 4.0, 3.0]},
		{"name": "control corridor", "zone": "west", "rect": [-3.0, 8.0, 3.0, 1.0]},
		],
		"landing": AISLE_LANDING, "bays": [],   # ORCH ruling Q2 (s2 plan section 10): a full Storage parks no vehicles
		"hall_items": [   # docs/g13/storage/layout_storage_v1.json "hall" items, metres / 4
		{"name": "skip tipping hopper", "rect": [5.75, 1.0, 2.5, 2.5]},
		{"name": "crushing + screening line", "rect": [9.0, 1.0, 4.25, 2.5]},
		{"name": "metal recovery + picking line", "rect": [14.0, 1.0, 6.0, 2.5]},
		{"name": "high-bay store", "rect": [3.75, 7.0, 6.25, 6.5]},
		{"name": "shipment staging", "rect": [10.75, 7.0, 3.25, 3.0]},
		{"name": "weigh + pack room", "rect": [10.75, 10.75, 3.25, 2.75]},
		{"name": "baler + salvage bins", "rect": [14.75, 7.0, 2.25, 3.0]},
		{"name": "secure salvage cage", "rect": [14.75, 10.75, 2.25, 2.75]},
		{"name": "aggregate bunkers", "rect": [17.75, 7.0, 2.25, 6.5]},
		],
		"only_floor": -1, "deepest_only": false, "per_bunker": -1,
		"cost": {"credits": 700, "ore": 150, "timber": 175}, "ticks": 1200, "power": 30, "art": {}, "unlock_stage": 8,
	},
	"workshop": {
		"name": "Vehicle workshop", "slice": 2, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
		"back_rooms": [
		{"name": "wash water plant", "zone": "north", "rect": [6.0, -6.0, 2.5, 3.0]},
		{"name": "wash plant corridor", "zone": "north", "rect": [7.0, -3.0, 1.0, 3.0]},
		{"name": "POL store", "zone": "north", "rect": [9.0, -7.0, 2.5, 4.0]},
		{"name": "POL corridor", "zone": "north", "rect": [10.0, -3.0, 1.0, 3.0]},
		{"name": "weld + fabrication shop", "zone": "north", "rect": [12.0, -7.0, 3.5, 4.0]},
		{"name": "weld corridor", "zone": "north", "rect": [13.0, -3.0, 1.0, 3.0]},
		{"name": "battery shop", "zone": "north", "rect": [16.0, -6.0, 3.0, 3.0]},
		{"name": "battery corridor", "zone": "north", "rect": [17.0, -3.0, 1.0, 3.0]},
		{"name": "compressor room", "zone": "west", "rect": [-7.0, 0.5, 4.0, 3.0]},
		{"name": "compressor corridor", "zone": "west", "rect": [-3.0, 1.0, 3.0, 2.0]},
		{"name": "paint + blast booth", "zone": "west", "rect": [-8.5, 4.5, 5.5, 4.0]},
		{"name": "paint tunnel", "zone": "west", "rect": [-3.0, 6.0, 3.0, 2.0]},
		{"name": "electronics + calibration shop", "zone": "west", "rect": [-7.0, 9.5, 4.0, 3.0]},
		{"name": "electronics corridor", "zone": "west", "rect": [-3.0, 10.0, 3.0, 2.0]},
		],
		"landing": AISLE_LANDING,
		"bays": [Vector2(10.4, 3.0), Vector2(13.1, 3.0), Vector2(15.9, 3.0), Vector2(18.6, 3.0)],   # D11: centres of repair bays 1-4 (layout_workshop_v1.json)
		"hall_items": [   # docs/g13/workshop/layout_workshop_v1.json "hall" items, metres / 4
		{"name": "wash bay", "rect": [6.0, 1.0, 2.25, 4.0]},
		{"name": "repair bay 1", "rect": [9.0, 1.0, 2.75, 4.0]},
		{"name": "repair bay 2", "rect": [11.75, 1.0, 2.75, 4.0]},
		{"name": "repair bay 3", "rect": [14.5, 1.0, 2.75, 4.0]},
		{"name": "repair bay 4", "rect": [17.25, 1.0, 2.75, 4.0]},
		{"name": "powerpack shop", "rect": [4.0, 10.0, 3.5, 3.5]},
		{"name": "engine test cell", "rect": [8.25, 10.0, 2.25, 3.5]},
		{"name": "parts store + tool crib", "rect": [11.25, 10.0, 3.75, 3.5]},
		{"name": "track + wheel shop", "rect": [15.75, 9.5, 3.75, 2.5]},
		{"name": "workshop office", "rect": [15.75, 12.75, 3.75, 1.0]},
		],
		"only_floor": -1, "deepest_only": false, "per_bunker": -1,
		"cost": {"credits": 1100, "ore": 260, "timber": 275}, "ticks": 1600, "power": 50, "art": {}, "unlock_stage": 8,
	},
	"lab": {
		"name": "Main lab floor", "slice": 6, "hall": Vector2i(20, 14), "pans": true, "pan_extent": Vector2i(42, 14),   # pans east to the add-on labs (FULL_FLOORS 8.2)

		"back_rooms": [
		{"name": "outer change", "zone": "north", "rect": [8.0, -5.0, 1.5, 2.0]},
		{"name": "personal shower", "zone": "north", "rect": [9.5, -5.0, 1.0, 2.0]},
		{"name": "inner change", "zone": "north", "rect": [10.5, -5.0, 1.5, 2.0]},
		{"name": "chemical shower", "zone": "north", "rect": [12.0, -5.0, 1.0, 2.0]},
		{"name": "hot lab", "zone": "north", "rect": [8.0, -10.0, 8.0, 5.0]},
		{"name": "double-door autoclave", "zone": "north", "rect": [13.0, -5.0, 1.5, 2.0]},
		{"name": "autoclave clean corridor", "zone": "north", "rect": [13.0, -3.0, 3.0, 3.0]},
		{"name": "breathing-air plant", "zone": "north", "rect": [14.5, -5.0, 1.5, 2.0]},
		{"name": "change corridor", "zone": "north", "rect": [8.0, -3.0, 1.5, 3.0]},
		{"name": "effluent decon plant", "zone": "north", "rect": [16.0, -7.0, 3.0, 4.0]},
		{"name": "HEPA exhaust plant", "zone": "north", "rect": [16.0, -10.0, 3.0, 3.0]},
		{"name": "exposure test cell", "zone": "west", "rect": [-8.0, 6.0, 5.0, 5.0]},
		{"name": "cell corridor", "zone": "west", "rect": [-3.0, 7.4, 3.0, 2.2]},
		{"name": "test control room", "zone": "west", "rect": [-5.0, 11.0, 2.0, 2.0]},
		{"name": "east add-on lab strip", "zone": "east", "rect": [21.0, 0.0, 21.0, 14.0]},
		],
		"landing": AISLE_LANDING, "bays": [],   # slice 6: no vehicle on this floor; G12's landing point stands in the entry lobby
		"hall_items": [   # docs/g13/lab/layout_lab_v1_1.json "hall" items, metres / 4
		{"name": "entry lobby", "rect": [5.0, 1.0, 2.0, 4.0]},
		{"name": "gowning room", "rect": [7.0, 1.0, 1.5, 2.5]},
		{"name": "air shower", "rect": [7.0, 3.5, 1.5, 1.5]},
		{"name": "reagent + utility bay", "rect": [1.0, 6.2, 2.0, 2.0]},
		{"name": "sample cold store", "rect": [5.0, 9.0, 4.0, 4.0]},
		{"name": "clean room gowning", "rect": [8.5, 5.75, 1.5, 1.75]},
		{"name": "material pass box", "rect": [9.5, 2.5, 0.5, 1.0]},
		{"name": "package clean room", "rect": [10.0, 2.0, 9.0, 5.5]},
		{"name": "compute room", "rect": [10.0, 9.0, 4.0, 4.0]},
		{"name": "package dispatch", "rect": [15.0, 8.5, 4.0, 2.0]},
		{"name": "research office", "rect": [15.0, 11.5, 4.0, 1.5]},
		],
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {"credits": 1600, "ore": 300, "timber": 400}, "ticks": 2000, "power": 60, "art": {}, "unlock_stage": 8,
	},
	"wyvern": {
		"name": "Wyvern", "slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "hangar 39x38", "zone": "north", "rect": [8.0, -9.4, 9.8, 9.4]},
		{"name": "weapons lift room", "zone": "north", "rect": [-3.0, -13.0, 14.5, 13.8]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "depth_limit": 13, "tube": true,
	},
	"gryphon": {
		"name": "Gryphon", "slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "6-bay garage", "zone": "north", "rect": [-0.2, -14.6, 13.2, 9.85]},
		{"name": "taxi tunnel", "zone": "north", "rect": [9.8, -4.75, 3.2, 4.75]},
		{"name": "weapons lift room", "zone": "north", "rect": [2.8, -4.5, 6.6, 4.5]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "depth_limit": 15, "tube": true,
	},
	"furies": {
		"name": "Furies", "slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "weapons lift room", "zone": "north", "rect": [2.0, -4.8, 5.8, 4.8]},
		{"name": "canister store", "zone": "north", "rect": [9.5, -7.5, 10.0, 6.5]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "tube": true,
	},
	"basilisk": {
		"name": "Basilisk", "slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "hangar for 24", "zone": "north", "rect": [2.9, -13.0, 17.1, 13.0]},
		{"name": "weapons lift room", "zone": "north", "rect": [2.9, -3.0, 5.0, 3.0]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "depth_limit": 13, "rises": ["basilisk_ramp"],
	},
	"seraph": {
		"name": "Seraph", "slice": 5, "hall": Vector2i(20, 14), "pans": true, "pan_extent": Vector2i(24, 20),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "roll-door room", "zone": "north", "rect": [7.0, -3.0, 3.0, 3.0]},
		{"name": "service lift room", "zone": "north", "rect": [4.0, -2.5, 2.0, 2.5]},
		{"name": "build module 54x34", "zone": "north", "rect": [-3.5, -13.5, 13.5, 8.5]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "depth_limit": 14, "rises": ["seraph_tube"],
	},
	"hospital": {
		"name": "Hospital", "slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "services landing + gas plant", "zone": "north", "rect": [1.0, -12.0, 14.0, 11.0]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "depth_limit": 12,
	},
	"deep_stores": {
		"name": "Deep stores", "slice": 5, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),   # air wing: cost and time are set in slice 5

		"back_rooms": [
		{"name": "weapons lift loading station", "zone": "north", "rect": [4.5, -2.5, 2.5, 2.5]},
		{"name": "vent shaft", "zone": "north", "rect": [1.0, -4.0, 3.0, 3.0]},
		{"name": "Wyvern shaft landing", "zone": "north", "rect": [-2.5, -8.0, 2.6, 2.6]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": false, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8,
	},
	"maglev_terminal": {
		"name": "Maglev terminal", "slice": 9, "hall": Vector2i(48, 29), "pans": true, "pan_extent": Vector2i(48, 29),   # decision 37: 48 x 29 hall; slice 9 sets cost and time

		"back_rooms": [
		{"name": "west link throat", "zone": "west", "rect": [-15.0, 5.0, 15.0, 24.0]},
		{"name": "east link throat", "zone": "east", "rect": [48.0, 5.0, 15.0, 24.0]},
		{"name": "storage module", "zone": "north", "rect": [11.0, -9.0, 10.5, 9.0]},
		{"name": "weapons lift room", "zone": "north", "rect": [4.0, -4.5, 5.5, 4.5]},
		{"name": "air transfer hangar", "zone": "north", "rect": [22.5, -16.0, 15.5, 16.0]},
		],
		"landing": Vector2(5.6, 3.0), "bays": [Vector2(8.5, 2.6), Vector2(12.5, 2.6)],   # PROVISIONAL: G12 points until the slice fills them
		"only_floor": -1, "deepest_only": true, "per_bunker": 1,
		"cost": {}, "ticks": 0, "power": 0, "art": {}, "unlock_stage": 8, "depth_limit": 16, "rises": ["terminal_lift", "small_launch_tube", "big_launch_tube", "heavy_lift"],
	},
	"hub": C4.HUB_FLOOR,   # slice 4 (LOG-04)
}


## A shaft record for a bunker_rec. own = the floors that hold the shaft themselves.
static func new_shaft(shaft_id: String, top: int, bottom: int, own := []) -> Dictionary:
	var s: Dictionary = (SHAFTS[shaft_id] as Dictionary).duplicate(true)
	s.top = top
	s.bottom = bottom
	s.own = own.duplicate()
	return s


static func crosses(shaft: Dictionary, floor_index: int) -> bool:
	return floor_index >= int(shaft.top) and floor_index <= int(shaft.bottom) and not (shaft.get("own", []) as Array).has(floor_index)


static func overlaps(a: Array, b: Array) -> bool:
	return float(a[0]) + float(a[2]) > float(b[0]) and float(b[0]) + float(b[2]) > float(a[0]) \
		and float(a[1]) + float(a[3]) > float(b[1]) and float(b[1]) + float(b[3]) > float(a[1])


## Names of everything on a floor of this type that a shaft rect would cut: "hall" first (unless the shaft belongs in
## halls), then the back rooms in table order.
static func rooms_cut(types: Dictionary, type_id: String, rect: Array, hall_ok := false) -> Array:
	var out := []
	if not types.has(type_id):
		return out
	var t: Dictionary = types[type_id]
	var hall: Vector2i = t.hall
	if not hall_ok and overlaps(rect, [0.0, 0.0, float(hall.x), float(hall.y)]):
		out.append("hall")
	for r in t.back_rooms:
		if overlaps(rect, r.rect):
			out.append(String(r.name))
	return out


static func _floor_keys(bunker_rec: Dictionary) -> Array:
	var keys := []
	for k in (bunker_rec.get("floor_types", {}) as Dictionary):
		keys.append(int(k))
	keys.sort()
	return keys


static func _type_at(bunker_rec: Dictionary, idx: int) -> String:
	var ft: Dictionary = bunker_rec.get("floor_types", {})
	return String(ft.get(idx, ft.get(str(idx), "")))


## "" = this floor type fits on floor_index; else why not. Checks the type's own placement rules, every shaft that passes
## through this floor (the built-in lift and stairs too), and the shafts this type would raise through the floors above.
static func clash(types: Dictionary, bunker_rec: Dictionary, floor_index: int, type_id: String) -> String:
	if not types.has(type_id):
		return "That floor type does not exist."
	var t: Dictionary = types[type_id]
	var why := _placement(types, bunker_rec, floor_index, type_id)
	if why != "":
		return why
	var shafts: Array = []
	for id in BUILT_IN:
		shafts.append(SHAFTS[id])
	shafts.append_array(bunker_rec.get("shafts", []))
	for s in shafts:
		if s.has("top") and not crosses(s, floor_index):
			continue
		var hit := rooms_cut(types, type_id, s.rect, bool(s.get("hall_ok", false)))
		if not hit.is_empty():
			return "This floor's %s would cut the %s." % [hit[0], s.name]
	for sid in t.get("rises", []):
		var up := new_shaft(sid, 0, floor_index, [floor_index])
		var why_up := shaft_clash(types, bunker_rec, up)
		if why_up != "":
			return why_up
	return ""


## "" = this shaft fits through the floors of this bunker; else why not.
static func shaft_clash(types: Dictionary, bunker_rec: Dictionary, shaft: Dictionary) -> String:
	for idx in _floor_keys(bunker_rec):
		if not crosses(shaft, idx):
			continue
		var type_id := _type_at(bunker_rec, idx)
		var hit := rooms_cut(types, type_id, shaft.rect, bool(shaft.get("hall_ok", false)))
		if not hit.is_empty():
			return "The %s would cut %s's %s." % [shaft.name, String((types[type_id] as Dictionary).name), hit[0]]
	return ""


static func _placement(types: Dictionary, bunker_rec: Dictionary, floor_index: int, type_id: String) -> String:
	var t: Dictionary = types[type_id]
	if int(t.only_floor) >= 0 and floor_index != int(t.only_floor):
		return "%s only fits on floor %d." % [t.name, int(t.only_floor) + 1]
	if bool(t.deepest_only):
		for k in _floor_keys(bunker_rec):
			if k > floor_index:
				return "%s must be the deepest floor." % t.name
	else:
		for k in _floor_keys(bunker_rec):
			var other := _type_at(bunker_rec, k)
			if k < floor_index and types.has(other) and bool((types[other] as Dictionary).deepest_only):
				return "%s must stay the deepest floor." % (types[other] as Dictionary).name
	if int(t.per_bunker) >= 0:
		var n := 0
		for k in _floor_keys(bunker_rec):
			if k != floor_index and _type_at(bunker_rec, k) == type_id:
				n += 1
		if n >= int(t.per_bunker):
			return "A bunker has only %d %s." % [int(t.per_bunker), String(t.name).to_lower()]
	return ""


## Mistakes in a table, as plain lines ([] = fine): a back room deeper than its limit, a room on the wrong side, a cost whose
## timber is not a quarter of its credits, a rising shaft that does not exist.
static func table_errors(types: Dictionary) -> Array:
	var out := []
	for id in types:
		var t: Dictionary = types[id]
		var limit := float(t.get("depth_limit", DEPTH_MAX))
		for r in t.back_rooms:
			var depth := 0.0
			match String(r.zone):
				"north":
					depth = -float(r.rect[1])
				"west":
					depth = -float(r.rect[0])
			if depth > limit:
				out.append("%s: back room '%s' is %s tiles deep (limit %s)." % [id, r.name, str(depth), str(limit)])
			if t.has("depth_limit"):
				continue   # the approved air wing / maglev rooms straddle the wall line by design
			if String(r.zone) == "north" and float(r.rect[1]) + float(r.rect[3]) > 0.0:
				out.append("%s: north room '%s' is not behind the north wall." % [id, r.name])
			if String(r.zone) == "west" and float(r.rect[0]) + float(r.rect[2]) > 0.0:
				out.append("%s: west room '%s' is not behind the west wall." % [id, r.name])
		var cost: Dictionary = t.cost
		if not cost.is_empty() and int(cost.timber) != int(cost.credits) / 4:
			out.append("%s: timber must be a quarter of the credits." % id)
		for sid in t.get("rises", []):
			if not SHAFTS.has(sid):
				out.append("%s: unknown shaft %s." % [id, sid])
	return out


## G13 slice 2 (D8): the bunker_rec that clash / shaft_clash read, built on demand from the match (the one function here
## that reads one; it writes nothing). floor_types from room.full13, else room.up13.type; shafts from the Network13 record.
static func bunker_view(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var types := {}
	var floors: Array = entrance.get("understrike_floors", [])
	for i in floors.size():
		var room: Dictionary = floors[i].get("room", {})
		var t := String(room.get("full13", room.get("up13", {}).get("type", "")))
		if t != "":
			types[i] = t
	var rec: Dictionary = w.sys_state.get("network13", {}).get("bunkers", {}).get(int(entrance.get("id", -1)), {})
	return {"floor_types": types, "shafts": (rec.get("shafts", []) as Array).duplicate(true)}


## G13 slice 2 (D8): the first back room of this type that a tile (x, y) of a dug work would stand in, or "".
static func back_room_at(type_id: String, cell: Vector2i) -> String:
	if not TYPES.has(type_id):
		return ""
	for r in TYPES[type_id].back_rooms:
		if overlaps([float(cell.x), float(cell.y), 1.0, 1.0], r.rect):
			return String(r.name)
	return ""


## G13 slice 2 (D8): the first hall item of this type that a hall rect [x, y, w, h] (the rear stairway) would stand in, or "".
static func hall_item_at(type_id: String, rect: Array) -> String:
	if not TYPES.has(type_id):
		return ""
	for item in TYPES[type_id].get("hall_items", []):
		if overlaps(rect, item.rect):
			return String(item.name)
	return ""


## G13 slice 2 (art2.blockers): hall rects [x, y, w, h] nothing can stand on, per full floor: the approved layout's hall items of
## kind line, store, shop, cell, plant or room (docs/g13/<type>/layout_<type>_v1.json, metres / 4; the ART2 manifest's
## blocked_rule). Repair bays, shipment staging (dock), drives, lift and stairs stay open;
## the wash bay is closed by HALL_SHUT. test_storage13 and
## test_workshop13 check the cells equal assets/art/g13_floor_<type>/manifest.json "blocked" and the layout JSON.
const HALL_BLOCKS := {
	"storage": [[5.75, 1.0, 2.5, 2.5], [9.0, 1.0, 4.25, 2.5], [14.0, 1.0, 6.0, 2.5], [3.75, 7.0, 6.25, 6.5],
		[10.75, 10.75, 3.25, 2.75], [14.75, 7.0, 2.25, 3.0], [14.75, 10.75, 2.25, 2.75], [17.75, 7.0, 2.25, 6.5]],
	"workshop": [[4.0, 10.0, 3.5, 3.5], [8.25, 10.0, 2.25, 3.5], [11.25, 10.0, 3.75, 3.5], [15.75, 9.5, 3.75, 2.5],
		[15.75, 12.75, 3.75, 1.0]],
	"lab": [[5.0, 1.0, 2.0, 4.0], [7.0, 1.0, 1.5, 2.5], [7.0, 3.5, 1.5, 1.5], [1.0, 6.2, 2.0, 2.0], [5.0, 9.0, 4.0, 4.0], [8.5, 5.75, 1.5, 1.75],
		[9.5, 2.5, 0.5, 1.0], [10.0, 2.0, 9.0, 5.5], [10.0, 9.0, 4.0, 4.0], [15.0, 8.5, 4.0, 2.0], [15.0, 11.5, 4.0, 1.5]],   # slice 6: every room of the hall
	"hub": C4.HUB_BLOCKS,   # slice 4: the four through tracks and the signal cabin
	"security": C4.SECURITY_BLOCKS,
}
## B-352: hall rects closed beside the manifest's: the full Workshop's wash bay (layout: x 6 to 8.25, y 1 to 5; two solid side walls, a borer painted
## in it) with the one-tile gap between it and the lift, and the front tiles beside each repair bay's door, where the crane's legs stand (x 9, 11.75, 14.5,
## 17.25, 19.85 at y 5), so a vehicle drives round the wash bay by the aisle and into its bay straight from the front (tiles x 10, 13, 15, 18). Column 12, between
## bays 1 and 2, is closed whole: a long hull leaving by way of bay 1 swept the wash bay's east wall.
const HALL_SHUT := {
	"workshop": [[5.0, 1.0, 3.25, 4.0], [9.0, 4.0, 1.0, 1.0], [11.0, 4.0, 1.0, 1.0], [12.0, 1.0, 1.0, 4.0], [14.0, 4.0, 1.0, 1.0], [16.0, 4.0, 2.0, 1.0], [19.0, 4.0, 1.0, 1.0]],
}
## B-353: what stands on the hall floor as drawn, [x, y, w, h]: no way round parked vehicles (Trips13) leads a hull through it. The full Workshop: the wash bay's
## side walls and the borer in it, the crane's ten legs, the shops, the stairs, the hall's walls. The closed cells above keep only a vehicle's middle out.
const HALL_SOLIDS := {
	"workshop": [[5.97, 1.0, 0.06, 4.0], [8.22, 1.0, 0.06, 4.0], [6.6, 1.9, 1.05, 2.3],
		[8.95, 0.95, 0.1, 0.1], [11.7, 0.95, 0.1, 0.1], [14.45, 0.95, 0.1, 0.1], [17.2, 0.95, 0.1, 0.1], [19.8, 0.95, 0.1, 0.1],
		[8.95, 4.95, 0.1, 0.1], [11.7, 4.95, 0.1, 0.1], [14.45, 4.95, 0.1, 0.1], [17.2, 4.95, 0.1, 0.1], [19.8, 4.95, 0.1, 0.1],
		[4.0, 10.0, 3.5, 3.5], [8.25, 10.0, 2.25, 3.5], [11.25, 10.0, 3.75, 3.5], [15.75, 9.5, 3.75, 2.5], [15.75, 12.75, 3.75, 1.0], [1.0, 9.0, 2.0, 3.0],
		[-1.0, 0.0, 1.0, 14.0], [20.0, 0.0, 1.0, 14.0], [0.0, -1.0, 20.0, 1.0], [0.0, 14.0, 20.0, 1.0]],
}
const AISLE_ROWS := {"workshop": [5.6, 6.2, 7.8, 8.6]}   # B-353: y of the lanes along the drive aisle a way may turn at, in front of each bay and the lift
const AISLE_SWING := [Vector2(0.58, 7.05), Vector2(0.9, 7.4)]   # B-353: x beside a bay's middle and y: where a hull (up to 2.35 tiles each way) too long to turn beside the hall wall there swings in or out
const BAY_EDGES := {"workshop": [13, 15, 17]}   # B-353: x of the lines between the bays, level with them (y under 5), no vehicle's way crosses: in and out by the bay's front
static var _blocked_cache := _fill_blocked()   # B-328 (orch round26b): whole at load, never written again: the view and the sim read it at the same time
## s2-int (wp9b.storage_stair_landing): hall tiles under a HALL_BLOCKS rect that stay walkable ON FOOT because the approved art
## shows open floor there. The full Storage's high-bay store starts at x 3.75: column 3 beside the main stairs is a 3 m walkway
## (docs/g13/contact/floors/floor_storage_sheet.png), and the stair landing (3, 10) stands in it. blocked_cells keeps the manifest.
## The lab (slice 6): the drawn 4 m lane to the add-on tunnel (y 7.5 to 8.5) between the clean room and the dispatch, whose cells round it shut.
const STAIR_AISLE := {"storage": [[3, 7], [3, 8], [3, 9], [3, 10], [3, 11], [3, 12], [3, 13]], "lab": [[15, 8], [16, 8], [17, 8], [18, 8]]}


## The foot-only tiles of a full floor type kept open beside the main stairs (STAIR_AISLE), [] for a type without them.
static func stair_aisle(type_id: String) -> Array:
	var out: Array = []
	for c in STAIR_AISLE.get(type_id, []):
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


## The blocked hall tiles of a full floor type (a tile any part of which lies under a HALL_BLOCKS rect), sorted by y then x;
## [] for a type without them. Pure (cached per type).
static func blocked_cells(type_id: String) -> Array:
	return _blocked_cache.get(type_id, [])


## blocked_cells and the HALL_SHUT tiles: every hall tile nothing can drive or stand on (FullFloor13.hall_blocked), sorted the same way.
static func closed_cells(type_id: String) -> Array:
	return _blocked_cache.get("closed " + type_id, [])


## B-353: true when the step from hall tile `a` to `b` leads from one bay into the next (BAY_EDGES).
static func bay_edge(type_id: String, a: Vector2i, b: Vector2i) -> bool:
	return a.x != b.x and mini(a.y, b.y) < 5 and mini(a.y, b.y) >= 0 and maxi(a.x, b.x) in BAY_EDGES.get(type_id, [])


## B-352: the aisle point a vehicle at `p` drives straight out to when it stands in the closed wash bay or right beside it, where an older save can have
## left it: between the side walls out of the bay's own door, or down the gap it stands in; Vector2.INF anywhere else.
static func way_out(type_id: String, p: Vector2) -> Vector2:
	if type_id != "workshop" or p.x < 5.0 or p.x >= 9.0 or p.y < 1.0 or p.y >= 5.0:
		return Vector2.INF
	return Vector2(5.45 if p.x < 6.0 else (clampf(p.x, 6.55, 7.7) if p.x < 8.25 else 8.8), 5.5)


static func _fill_blocked() -> Dictionary:
	var out := {}
	for type_id in HALL_BLOCKS:
		out[type_id] = _cells_of(HALL_BLOCKS[type_id])
	for type_id in HALL_BLOCKS:
		out["closed " + type_id] = _cells_of(HALL_BLOCKS[type_id] + HALL_SHUT.get(type_id, []))
	return out


static func _cells_of(rects: Array) -> Array:
	var cells := {}
	for r in rects:
		for y in range(int(floorf(float(r[1]))), int(ceilf(float(r[1]) + float(r[3])))):
			for x in range(int(floorf(float(r[0]))), int(ceilf(float(r[0]) + float(r[2])))):
				cells[Vector2i(x, y)] = true
	var out: Array = cells.keys()
	out.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out
