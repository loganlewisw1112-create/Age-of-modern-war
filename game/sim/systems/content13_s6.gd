extends RefCounted
## G13 slice 6 numbers and tables (CONTRACTS_S6 "content13_s6"). Every number is PROVISIONAL (first pass, balance before the slice closes);
## the comment after it is its anchor. Integers only. Pure data: no world is read or written here, no class_name, preload by const (C6).
## Each table belongs to one job: KINDS, WINGS.find_*: finds13. FLOORS, POSTS, LOADS, ADDONS, PROJECTS: lab13. Units, recipes, WINGS.refinery: refine13.
##
## The TRUE ORIGIN of a find stands in KINDS and nowhere else. Only finds13.gd and script13.gd read it, and no page, event or refusal says it (or the
## kind id) before research supports the find for that side. Pictures are asked for by the opaque key KINDS[kind].art (art_file).

const DATA_DIR := "res://content13/finds/"

# ---------------------------------------------------------------- DISC-01 seeding
const SCAN_TICKS := 20            # PROVISIONAL: as Network13.OWNER_SYNC_TICKS
const FLOOR_PCT := 45             # PROVISIONAL (contract section 3): floors in 100 that hold a find
const LINK_PCT := 35              # PROVISIONAL (contract section 3): long links in 100 that hold one
const LINK_MIN := 20              # PROVISIONAL (contract section 3): tiles; a shorter link holds none
const RARE_MAX := 3               # PROVISIONAL (owner's text of 2026-12-25): rare finds in one match, all sides together

## Every kind: weight in 100 (FINDS.md), what the eye sees (look), origin, the material it gives, its chamber, how much lies there, and the plain finding
## research may name. link: may lie on a link (no floor view there, so nothing that needs a look inside). signs: script13 decides (scripts.json carries).
## work: where the machine stands in the chamber (tiles, facing north): the splitter's drill must reach the band at the back, the cask carrier
## keeps clear of the drawn slabs (assets/art/g13_finds/manifest.json work_point). None: nothing to mine.
## amounts are multiples of 35 where possible, one share a chamber tile. PROVISIONAL, anchors: ore 1400 = a G13 link of 175 tiles in BORE_ORE 8;
## rare metals 280 = 56 floors of FullFloor13.on_floor_dug at depth 15; quartz 560 = 70 hoppers of 8 t (MATERIALS.md); casks: a cask is one unit there.
const KINDS := {
	"ore_body": {"weight": 40, "origin": "natural", "look": "rust-brown ore bands", "art": "c1", "material": "ore", "amount": 1400, "work": Vector2(3.5, 1.45),
		"template": "find_chamber", "link": true, "name": "Ore body", "finding": "Natural rock: a body of metal ore."},
	"quartz_vein": {"weight": 16, "origin": "natural", "look": "white quartz vein", "art": "c2", "material": "quartz", "amount": 560, "work": Vector2(3.5, 1.45),
		"template": "find_chamber", "link": true, "name": "Quartz vein", "finding": "Natural rock: a vein of clean quartz."},
	"crystal_body": {"weight": 12, "origin": "natural", "look": "coarse pink and white crystal", "art": "c3", "material": "rare_metals", "amount": 280, "work": Vector2(3.5, 1.45),
		"template": "find_chamber", "link": true, "name": "Coarse-crystal body", "finding": "Natural rock: coarse crystal that carries rare metals."},
	"void": {"weight": 10, "origin": "natural", "look": "open split in the rock", "art": "c4", "material": "", "amount": 0,
		"template": "find_chamber", "link": true, "name": "Void", "finding": "Natural rock: an empty split, nothing to mine."},
	"cavern": {"weight": 8, "origin": "natural", "look": "wet cavern", "art": "c5", "material": "", "amount": 0,
		"template": "find_cavern", "link": false, "name": "Wet cavern", "finding": "Natural rock: a cavern made by water, with life of its own."},
	"hot_ground": {"weight": 7, "origin": "natural", "look": "hot ground", "art": "c6", "material": "", "amount": 0,
		"template": "find_chamber", "link": true, "name": "Hot ground", "finding": "Natural rock heated from below: a source of power."},
	"cut_stone": {"weight": 4, "origin": "ancient", "look": "cut and worn stone", "art": "c7", "material": "exotics", "amount": 6, "work": Vector2(3.5, 3.4),
		"template": "find_chamber", "link": false, "name": "Ancient stonework", "finding": "Made by people, long ago."},
	"ribs": {"weight": 2, "origin": "nonhuman", "look": "ribs without a joint", "art": "c8", "material": "exotics", "amount": 5, "work": Vector2(3.5, 3.4),
		"template": "find_chamber", "link": false, "name": "Ribbed hall", "finding": "Not made by people."},
	"plates": {"weight": 1, "origin": "unknown", "look": "black plates", "art": "c9", "material": "exotics", "amount": 4, "work": Vector2(3.5, 3.8),
		"template": "find_chamber", "link": false, "name": "Black plates", "finding": "Unexplained: the tests agree on nothing."},
}
const NATURAL := "natural"
const IDENTITY_WORDS := ["unknown", "tentative", "supported"]
const MATERIAL_WORDS := {"ore": "ore", "rare_metals": "rare metals", "quartz": "quartz", "exotics": "unclassified material"}

# ---------------------------------------------------------------- DISC-01, DISC-02 survey, sample, open
const SURVEY_COST := {"credits": 60}   # PROVISIONAL: two tiles of a vehicle gallery; cheap beside a chamber
const SURVEY_TICKS := 200         # PROVISIONAL: 10 s, twice U.SECTOR_REPAIR_TICKS
const SAMPLE_TICKS := 200         # PROVISIONAL: 10 s, as the survey
const HEAT_OUTPUT := 20           # PROVISIONAL (contract section 8): grid units of an opened hot ground; a third of C3.EMERGENCY_GEN
const FIT_LEFT_PCT := 33          # PROVISIONAL: share of an upgrade's price given back when the player stops it for a find: its fit-out third (FullFloor13 Q13)

## Dig-zone wings of slice 6 (fields as understrike_works11 TEMPLATES). Works._cancel pays CELL_COST (10 credits, 2 ore) back for every undug tile,
## whatever a wing cost: a 7 x 5 chamber must cost at least 350 / 70 and a 10 x 6 cavern 600 / 120, or cancelling would make money.
const WINGS := {
	"find_chamber": {"name": "Rock Chamber", "size": Vector2i(7, 5), "door": 3, "cost": {"credits": 400, "ore": 80, "timber": 100}, "fit_ticks": 160,   # PROVISIONAL: a G13 portal (400 / 90 / 100)
		"vehicles": true, "icon": "us_portal", "bay": Vector2(3.5, 3.4), "function": "Chamber cut open round something found in the rock", "props": []},
	"find_cavern": {"name": "Cavern", "size": Vector2i(10, 6), "door": 3, "cost": {"credits": 700, "ore": 140, "timber": 175}, "fit_ticks": 200,   # PROVISIONAL: the chamber's price a tile, by 60 tiles
		"vehicles": true, "icon": "us_portal", "bay": Vector2(5.0, 4.4), "function": "Cavern opened to the hall", "props": []},
	# PROVISIONAL (docs/g13/materials/MATERIALS.md): between the first and a further add-on lab; 55 s with the 28 s its 35 tiles take. On foot only (contract X9).
	"refinery": {"name": "Refinery", "size": Vector2i(7, 5), "cost": {"credits": 700, "ore": 160, "timber": 175}, "fit_ticks": 540,
		"vehicles": false, "icon": "us_power", "bay": Vector2(3.5, 2.5), "function": "Turns raw quartz into refined quartz, and opens casks of unclassified material in a sealed cell",
		"props": REFINERY_BLOCKS},
}
## Machines the crew walks round, [sprite, x, y, w, h] in wing tiles: assets/art/g13_refinery/manifest.json "blocked" (test_refine13 compares).
const REFINERY_BLOCKS := [["", 0.0, 0.0, 3, 2], ["", 4.0, 0.0, 3, 2], ["", 0.0, 3.0, 3, 1], ["", 4.0, 3.0, 3, 1], ["", 0.0, 4.0, 2, 1]]
const FIND_WINGS := ["find_chamber", "find_cavern"]   # opened by find13_open only, never by a plain dig order
## Chamber origins tried in this order, against the hall wall in the slanted north zone (understrike_works11 diggable: x + y >= -3). At x 2 a portal
## still fits beside a chamber, at x 9 only; beside a cavern never.
const PLACES := {"find_chamber": [2, 3, 4, 5, 6, 7], "find_cavern": [4, 3]}

# ---------------------------------------------------------------- DISC-R1, DISC-03 extraction; IND-01 refinery
const MACHINES := {"ore": "a_g13_splitter", "quartz": "a_g13_splitter", "rare_metals": "a_g13_splitter", "exotics": "a_g13_cask"}   # {material: the machine that works it} (contract X3)
## {material: [units a cycle, ticks a cycle]}. A cycle is one hopper (MATERIALS.md: 8 t) or one cask. PROVISIONAL: every body of rock is 70 hoppers, 17.5
## minutes for one splitter, so that two refineries keep up with it; a cask takes as long to cut as the sealed cell takes to open it.
const CYCLES := {"ore": [20, 300], "quartz": [8, 300], "rare_metals": [4, 300], "exotics": [1, 1200]}
const WORK_STEP := 10             # a machine at work is looked at twice a second, each find on its own tick
const WORK_REACH := 0.75          # tiles: as Links13.AT_EYE, a borer at the face
const WORK_RETRY := 20            # ticks between two looks for a way, as Trips13.RECHECK_TICKS
const STAGE_Y := [2.2, 1.7, 2.7, 3.2, 1.2, 0.5]   # hall rows where a machine may stop and turn before it drives straight in through the door, the best first; 0.5: the lane along the wall, all that the bays and racks of a full Workshop or Storage leave free there
## What a refinery does: raw goods of `raw` go in, up to `in` at a time and in whole `step`s, each step gives one unit, in `ticks` with a full crew.
const LINES := {
	"quartz": {"raw": "quartz", "in": 8, "step": 2, "ticks": 600, "name": "Quartz line"},     # PROVISIONAL (MATERIALS.md): 8 t raw give 4 refined in 30 s
	"cell": {"raw": "exotics", "in": 1, "step": 1, "ticks": 1200, "name": "Sealed cell"},     # PROVISIONAL (MATERIALS.md): one cask in 60 s; exotics are opened nowhere else
}

# ---------------------------------------------------------------- tables of the later jobs of slice 6 (their own rows, each PROVISIONAL)
const FLOORS := {                 # floor types beside C3.FLOORS (understrike11 room_def): name and function; price, time and power stand in FloorTypes13.TYPES
	"lab": {"name": "Main Lab", "function": "Research in every branch, counter-nanite packages, and add-on labs"},
}
const POSTS := {                  # {room type, add-on type or wing template: [[job, workers]]}; one job of its own each, so a page can say who is missing
	"lab": [["researcher", 4]],       # PROVISIONAL: a full floor counts C3.FULL_JOB_MULT times: 12, twice a small Workshop's crew and one residential floor in twenty
	"geology": [["geologist", 6]],    # docs/g13/lab/GEOLAB.md: one per drawn post
	"refinery": [["refiner", 3]],     # docs/g13/materials/MATERIALS.md: three staff posts
}
const LOADS := {                  # {room type, add-on type or wing template: [class, units]}
	"lab": ["production", 60],        # PROVISIONAL (FULL_FLOORS section 9): as FloorTypes13.TYPES.lab.power, which wins
	"geology": ["production", 25],    # PROVISIONAL (FULL_FLOORS section 9)
	"refinery": ["production", 30],   # PROVISIONAL (MATERIALS.md)
}
const LABELS := {"lab": "Main Lab", "geology": "Geology + materials lab", "refinery": "Refinery"}   # power page names beside C3.NAMES
## Add-on labs: one row each, its projects carry its key as their branch. first: with the tunnel and the corridor; next: a further one.
const ADDONS := {
	"geology": {"name": "Geology + materials lab", "function": "Finds out what a sample is, and runs the projects that need quartz or unclassified material",
		"first": {"credits": 800, "ore": 180, "timber": 200}, "first_ticks": 1200,   # PROVISIONAL (FULL_FLOORS section 9: 60 s)
		"next": {"credits": 600, "ore": 120, "timber": 150}, "next_ticks": 900},     # PROVISIONAL (section 9: 45 s)
}
const ADDON_BAYS := [[21.0, 2.0, 10.0, 5.0], [32.0, 2.0, 10.0, 5.0], [21.0, 9.0, 10.0, 5.0], [32.0, 9.0, 10.0, 5.0]]   # contract section 12, layout_geolab_v1.json
const LAB_STAGE := 8              # PROVISIONAL (FULL_FLOORS section 9): with the bunker
const LAB_QUEUE := 5              # PROVISIONAL: packages one lab takes at a time; one of each kind and one more
const LAB_SEND_TICKS := 200       # contract section 8: 10 s, as a survey
const LAB_STEP := 10               # a lab works, checks its power and its people twice a second, each lab on its own tick
const LAB_SYNC_TICKS := 20        # as Network13.OWNER_SYNC_TICKS
const LAB_POINTS := 100           # work points a full crew does in a tick: the crew's share is counted without fractions
const LAB_RESEARCH := "g7_counter_nanite"   # the surface facility's own requires_research (defs_g7_facility.json)
## What a sample goes through: the first test (unknown to tentative) and the full study (to supported). known: the full study of a kind this side has
## supported before. PROVISIONAL, set against combined_arms (800 credits, 45 s): two tests cost half of it.
const SAMPLE_TESTS := {
	"first": {"cost": {"credits": 150}, "ticks": 600},
	"full": {"cost": {"credits": 250}, "ticks": 900},
	"known": {"cost": {"credits": 100}, "ticks": 300},
}

# ---------------------------------------------------------------- XG-03 cave life, DEF-03 raids, IND-R1 spoil (job 7)
const CAVE_STEP_TICKS := 600      # contract section 8: 30 s, as a season of the surface ecology (eco_match12 step_s)
const CAVE_FARM_TICKS := 200      # PROVISIONAL: how often a new or removed hydroponics floor is noticed: 10 s, as a survey
const CAVE_MOUTH_PCT := 50        # PROVISIONAL: caverns in 100 whose roof is open to the surface: with bats
const CAVE_HARM := {"dig": 2, "raid": 4}   # PROVISIONAL (contract section 8): a tile dug on the floor; each SCAN_TICKS raiders are on it
const CAVE_HARMED_PCT := 60       # PROVISIONAL: a species under this share of its start: the cavern looks harmed
const RAID_HOLD_TICKS := 600      # contract section 9: as Stock13.CAGE_HOLD_TICKS
const RAID_WRECK_TICKS := 2400    # contract section 9: as Attacks13.WRECK_TICKS
const RAID_FREE_TICKS := 100      # contract section 9: as U.SECTOR_REPAIR_TICKS
const RAID_ADDON_DAMAGE := 50     # PROVISIONAL: what a held add-on lab shows, in 100; crews mend it while they clear it
const SPOIL_FLOOR := 40           # PROVISIONAL (docs/g13/spoil/SPOIL.md): spoil of a dug floor
const SPOIL_LINK := [2, 5]        # PROVISIONAL (SPOIL.md: 10 a 100 m): 2 for every 5 bored tiles of 4 m
const SPOIL_HEAP := 120           # PROVISIONAL: what may lie on a floor and wait: four truckloads, three dug floors
const SPOIL_CAP := 1600           # contract section 8: what a full Storage floor takes: 40 dug floors, as Stock13.CAP_FULL of every good
const SPOIL_TRUCK := "a_g13_ejector"
const SPOIL_LOAD := 30            # SPOIL.md: 30 t a trip
const SPOIL_TICKS := {"load": 200, "dump": 100}   # PROVISIONAL: 10 s under the loader, as a carrier's pallets (Stock13.load_ticks); 5 s for the ram
const SPOIL_STEP := 5             # a hauling truck is looked at four times a second, each on its own tick
const SPOIL_ORE := 2              # SPOIL.md: 2 spoil save 1 ore of lining or reopening, at most half the ore
const SPOIL_YARD := Vector2(12.4, 8.5)   # contract section 8: the open "shipment staging" of the Storage floor, clear of the stores round it
## Hall points where a truck may stand while it is loaded, the first free one it can reach (tiles): along the drive aisle, never on the lift landing.
const SPOIL_SPOTS := [Vector2(14.0, 5.6), Vector2(11.0, 5.6), Vector2(17.0, 5.6), Vector2(12.4, 8.5), Vector2(8.6, 6.5), Vector2(12.0, 0.6), Vector2(17.0, 12.5)]

## Filled whole when this script loads, before any match has a sim thread, and never written again (content13.gd, B-328).
static var _units := _rows("units13_s6.json")
static var _recipes := _rows("production13_s6.json")
static var _projects := _rows("projects.json")
static var _caves := _rows("caves.json")
static var _packages: Dictionary = _facility("packages", {})   # {kind: {cost, ticks}} of the surface facility, never copied into a table here
static var _tiers: Array = _facility("lab_tiers", [])     # [{cost, ticks}], tier 0 to 1 first


## The rows of a data file: keys starting "_" are notes.
static func _rows(file: String) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(DATA_DIR + file):
		return out
	var raw = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR + file))
	if raw is Dictionary:
		for k in raw:
			if not String(k).begins_with("_"):
				out[k] = raw[k]
	return out


## Prices and times of the surface Counter-Nanite facility's own lab (content/g7), as whole numbers.
static func _facility(part: String, none: Variant) -> Variant:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://content/g7/defs_g7_facility.json"))
	var rows = raw._g7_facility.get(part, none) if raw is Dictionary and raw.has("_g7_facility") else none
	var out = none.duplicate()
	for k in rows:
		var row: Dictionary = k if rows is Array else rows[k]
		var clean := {"cost": whole(row.cost), "ticks": roundi(float(row.time) * 20.0)}
		if rows is Array:
			out.append(clean)
		else:
			out[k] = clean
	return out


## A price as whole numbers, empty parts left out.
static func whole(cost: Dictionary) -> Dictionary:
	var out := {}
	for k in cost:
		if int(cost[k]) > 0:
			out[k] = int(cost[k])
	return out


static func packages() -> Dictionary:
	return _packages


static func lab_tiers() -> Array:
	return _tiers


static func units() -> Dictionary:
	return _units


static func recipes() -> Dictionary:
	return _recipes


static func projects() -> Dictionary:
	return _projects


static func caves() -> Dictionary:
	return _caves


## True for a slice 6 recipe: every one is built in a workshop bay and parked there, like a borer (production.gd _workshop_recipe).
static func is_bay_recipe(item: String) -> bool:
	return item != "" and _recipes.has(item)


static func rare(kind: String) -> bool:
	return String(KINDS[kind].origin) != NATURAL


## The machine (unit def) that works a find of this kind, "" when there is nothing to mine.
static func machine_of(kind: String) -> String:
	return String(MACHINES.get(String(KINDS[kind].material), ""))


## Where a machine works a find of this kind, in chamber tiles, or Vector2.INF: nothing to mine.
static func work_point(kind: String) -> Vector2:
	return KINDS[kind].get("work", Vector2.INF)


static func size_of(kind: String) -> Vector2i:
	return WINGS[KINDS[kind].template].size


## The picture file stem of an opaque art key: art_file("c2", "chamber", "open") -> "chamber_quartz_vein_open", art_file("c2", "sign") -> "sign_quartz_vein".
## For the views only (assets/art/g13_finds); never print it.
static func art_file(art: String, part: String, state := "") -> String:
	for kind in KINDS:
		if String(KINDS[kind].art) == art:
			return "%s_%s%s" % [part, kind, "" if state == "" else "_" + state]
	return ""
