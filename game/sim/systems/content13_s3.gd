extends RefCounted
## G13 slice 3 numbers (docs/g13/CONTRACTS_S3 "content13_s3"). Every number is PROVISIONAL (first pass, balance before the
## slice closes); the comment after it is its anchor. Integers only. Power is in grid units; one grid step is one second.

const C6 = preload("res://sim/systems/content13_s6.gd")

# ---------------------------------------------------------------- PWR-01
const GRID_TICKS := 20            # PROVISIONAL: one grid step a second (the sim's 20 ticks), as understrike11 _tick_sectors
const SURFACE_FEED := 120         # PROVISIONAL: what the side's surface grid can send down; above a G12 bunker with every room (about 90)
const EMERGENCY_GEN := 60         # PROVISIONAL: one Power room's generator; carries base + air + workshop of a 6-floor bunker
const BASE_LIFE := 8              # PROVISIONAL: lifts, lights, pumps of the entrance ...
const LIFE_PER_FLOOR := 2         # PROVISIONAL: ... plus this per dug floor
const LOSS_BASE_PCT := 4          # PROVISIONAL: feed cable and switchgear loss
const LOSS_FLOORS_PER_PCT := 3    # PROVISIONAL: one percent more per 3 floors of riser (15 floors: 9 %)
const STORE_BASE := 1200          # PROVISIONAL: the entrance switchroom's battery: about 60 s of a small bunker
const STORE_PER_POWER_ROOM := 3600   # PROVISIONAL: the Power room's battery bank
const STORE_PER_UTILITY_WING := 600  # PROVISIONAL: the Utility Wing draws its batteries (pw_batt prop)
const CHARGE_MAX := 20            # PROVISIONAL: most the battery takes in one step (full from empty in 1 to 4 minutes)
const DEFENSE_RESERVE_PCT := 50   # PROVISIONAL: defense may draw the battery down to this share; the rest is life support's

## Draw of a finished room / wing: [class, units]. Life support is served first, then defense, then production (Specs/03:42).
## A Power room is a source, not a load. Rooms of LIFE-01a add their row here.
const ROOM_LOADS := {
	"air": ["life", 8],             # PROVISIONAL: fans of one G12 Air room
	"security": ["defense", 10],    # PROVISIONAL
	"workshop": ["production", 20], # PROVISIONAL: the heaviest G12 room (welders, hoist)
	"barracks": ["production", 10], # PROVISIONAL
	"storage": ["production", 8],   # PROVISIONAL
	"life_support": ["life", 20],   # PROVISIONAL: the civil loads let 1000 residents fit 15 floors with 2 Power rooms
	"water_plant": ["life", 16],    # PROVISIONAL (write-up: 24)
	"hydroponics": ["life", 20],    # PROVISIONAL (write-up: 30); life class: it feeds people (orch answer 11757)
	"residential": ["life", 6],    # PROVISIONAL
	"medicine_lab": ["production", 12],   # PROVISIONAL (write-up: 18)
	"commons": ["production", 10],        # PROVISIONAL
}
const WING_LOADS := {
	"utility": ["life", 6],         # PROVISIONAL: ventilation wing
	"security": ["defense", 6],     # PROVISIONAL: guard post, blast doors
	"workshop": ["production", 10], # PROVISIONAL: half the Workshop room
	"barracks": ["production", 6],  # PROVISIONAL
	"clinic": ["life", 6],          # PROVISIONAL
}
const CLASSES := ["life", "defense", "production"]   # shortage order, highest first
const NAMES := {"air": "Air", "security": "Security", "workshop": "Workshop", "barracks": "Barracks", "storage": "Storage",
	"utility": "Utility Wing", "life_support": "Life Support", "water_plant": "Water Plant", "hydroponics": "Hydroponics",
	"residential": "Residential Quarters", "medicine_lab": "Medicine Lab", "commons": "Commons", "clinic": "Clinic"}
const WHY := {   # plain reason per class; %s is the room
	"life": "No power for the %s: ventilation has stopped and residents' health falls.",
	"defense": "No power for %s: it is cut after production in a shortage, so this guard post is down.",
	"production": "No power for the %s: production is cut first in a shortage.",
}
const FIX := "Restore the side's surface power or build a Power room."

# ---------------------------------------------------------------- POP-01
const PEOPLE_TICKS := 200         # PROVISIONAL: one population step every 10 s (Food12.MEAL_SECS)
const DAY_TICKS := 4800           # PROVISIONAL: one in-game day is 240 s (tod71 day_s default, env12.gd)
const HOUSING_PER_FLOOR := 24     # PROVISIONAL: bunks per dug floor until POP-04 builds residential quarters
const FOUNDING := {"child": 4, "adult": 12, "elder": 2}   # PROVISIONAL: the crew that moves in with the first floor
const MEAL_PPM := 50000           # PROVISIONAL: food per resident per step, 1 per 20 (half a soldier's 0.1 per 10 s)
## Workers a finished room or wing asks for: [job, count]. Only worker residents (adults) fill them; soldiers never
## (rule 9). Security and Barracks are manned by soldiers. Module sheets set the final counts (decision 21).
const ROOM_JOBS := {"air": ["technician", 2], "power": ["technician", 2], "workshop": ["mechanic", 4], "storage": ["porter", 2],
	"life_support": ["engineer", 3], "commons": ["steward", 4]}   # LIFE-01a; water, medicine and hydroponics: ROOM_POSTS
## Orch ruling s3.life_crew: one worker per post the art draws, each post its own job (docs/g13/life/*/WRITEUP.md), so a
## missing worker can be named and the art can show who stands where. Output scales by posts filled.
const ROOM_POSTS := {
	"water_plant": ["filter_operator", "membrane_technician", "water_chemist", "pump_fitter", "control_operator"],
	"medicine_lab": ["compounder", "fermentation_tech", "granulator_operator", "press_operator", "medicine_packer", "qc_analyst"],
	"hydroponics": ["grower", "seeder", "harvester", "nutrient_technician", "crop_packer"],
}
const WING_JOBS := {"utility": ["technician", 1], "workshop": ["mechanic", 2], "clinic": ["medic", 2]}
const FULL_JOB_MULT := 3          # PROVISIONAL: a full-floor module asks for three times the crew of the small room
## Rates the population code (sim/xeno12.gd cohorts) runs on: parts per million per resident per in-game day.
const POP_RULES := {
	"steps_per_day": DAY_TICKS / PEOPLE_TICKS,
	"birth": 4000,          # PROVISIONAL: per adult, only fed, powered and with a free bunk
	"grow": 3000,           # PROVISIONAL: child becomes adult
	"age": 500,             # PROVISIONAL: adult becomes elder
	"old_age": 3000,        # PROVISIONAL: elder dies
	"starve": 20000,        # PROVISIONAL: any resident, while hungry and health is under STARVE_UNDER
	"suffocate": 40000,     # PROVISIONAL: any resident, without life support and health under STARVE_UNDER
	"starve_under": 40, "heal": 2, "hunger_harm": 2, "air_harm": 3,   # PROVISIONAL: health points per step
	"thirst_harm": 3, "cold_harm": 1, "thirst": 30000, "freeze": 10000,   # PROVISIONAL: LIFE-01a water and heat
	"morale_low": 30, "morale_high": 70, "morale_pressure": 2,   # PROVISIONAL: POP-04
	"pressure_up": 5, "pressure_down": 5, "pressure_at": 50,          # PROVISIONAL: refugee pressure 0..100
	"refugee_move": 200000, # PROVISIONAL: share of residents a day that moves to a better linked bunker
	"birth_by_health": true, # PROVISIONAL: births are scaled by health / 100
}
const WORK_HEALTH_FLOOR := 70   # PROVISIONAL: module output at health 0, percent of the output at health 100
const FIRST_NAMES := ["Ada", "Bram", "Cleo", "Dov", "Elin", "Farid", "Greta", "Hugo", "Ines", "Jonas", "Kaja", "Luca", "Mira",
	"Nils", "Oksana", "Pavel", "Rhea", "Sami", "Tova", "Ulric", "Vera", "Wim", "Yara", "Zeno"]
const LAST_NAMES := ["Aalto", "Barros", "Cerny", "Dahl", "Eze", "Ferro", "Galvan", "Holm", "Ibarra", "Jansen", "Kovac",
	"Lund", "Marek", "Novak", "Okafor", "Petrov", "Quist", "Rossi", "Sato", "Toth", "Ueda", "Vidal", "Wolff"]

# ---------------------------------------------------------------- LIFE-01a, POP-04
## Full-floor civil modules (a whole 20 x 14 hall), built on a dug floor by understrike_build_room, civil13 and Human A
## only. Same fields as the G13 full floors (floor_types13): cost (timber = credits / 4), ticks (2/3 dig, 1/3 fit),
## unlock_stage. Loads and crews are the ROOM_LOADS / ROOM_JOBS rows below. Art: none yet (the stand-in drawing shows).
const FLOORS := {
	"life_support": {"name": "Life Support", "function": "Air and heat for 600 residents, with its own reserve",
		"cost": {"credits": 1000, "ore": 200, "timber": 250}, "ticks": 1600, "unlock_stage": 8},   # PROVISIONAL: a full Workshop's price
	"water_plant": {"name": "Water Plant", "function": "A borehole, filters and a clean tank: 600 water a day",
		"cost": {"credits": 900, "ore": 150, "timber": 225}, "ticks": 1600, "unlock_stage": 8},    # docs/g13/life/water
	"medicine_lab": {"name": "Medicine Lab", "function": "8 medicine a day from water and bought feedstock",
		"cost": {"credits": 1100, "ore": 180, "timber": 275}, "ticks": 1600, "unlock_stage": 8},   # docs/g13/life/medicine
	"hydroponics": {"name": "Hydroponics", "function": "Grows 144 food a day from water",
		"cost": {"credits": 1000, "ore": 120, "timber": 250}, "ticks": 1600, "unlock_stage": 8},   # docs/g13/life/hydro
	"residential": {"name": "Residential Quarters", "function": "Homes for 240 residents",
		"cost": {"credits": 800, "ore": 160, "timber": 200}, "ticks": 1400, "unlock_stage": 8},    # PROVISIONAL
	"commons": {"name": "Commons", "function": "Canteen, recreation hall and classroom for 600 residents",
		"cost": {"credits": 900, "ore": 150, "timber": 225}, "ticks": 1400, "unlock_stage": 8},    # PROVISIONAL
}
## The hall tiles under the machines of the civil floors that have their approved picture, as rects [x, y, w, h] (docs/g13/life/IMPORT.md;
## tests/test_life_blocks13.gd checks them against assets/art/g13_life/<type>/manifest.json "blocked"). Such a floor is one open hall: no G12
## partitions. The glass walls count too; kept open although a machine's edge reaches in:
## the tiles beside the lift (x 5, y 0-4) and the way to the stairs and the worker posts (DEFS in tools/art/g13_life_sprites.gd).
const HALL_BLOCKS := {
	"water_plant": [[6, 1, 3, 2], [10, 1, 4, 2], [16, 1, 4, 2], [9, 2, 1, 3], [14, 2, 2, 1], [6, 3, 1, 1], [8, 3, 1, 2], [16, 3, 1, 2],
		[7, 4, 1, 1], [9, 7, 3, 1], [13, 7, 3, 2], [1, 8, 2, 1], [10, 8, 1, 4], [12, 8, 1, 1], [18, 8, 2, 1], [4, 9, 4, 3], [19, 9, 1, 2],
		[9, 10, 1, 2], [11, 10, 5, 1], [18, 10, 1, 1], [11, 11, 1, 2], [13, 11, 3, 1], [5, 12, 2, 2], [16, 12, 4, 1], [4, 13, 1, 1],
		[7, 13, 1, 1], [9, 13, 1, 1], [13, 13, 2, 1], [18, 13, 2, 1]],
	"medicine_lab": [[7, 0, 1, 1], [9, 1, 2, 1], [12, 1, 4, 2], [18, 1, 2, 2], [11, 2, 1, 1], [16, 2, 1, 1], [6, 3, 2, 2], [12, 3, 2, 1],
		[11, 4, 2, 1], [15, 4, 1, 1], [18, 4, 2, 1], [6, 7, 1, 3], [8, 7, 12, 1], [9, 8, 11, 1], [4, 9, 2, 1], [7, 9, 1, 5], [13, 9, 7, 1],
		[9, 10, 1, 4], [14, 10, 6, 1], [4, 11, 3, 1], [8, 11, 1, 3], [10, 11, 3, 3], [16, 11, 4, 3], [1, 12, 2, 2], [4, 12, 2, 1],
		[14, 12, 2, 1], [0, 13, 1, 1], [3, 13, 2, 1]],
	"hydroponics": [[7, 1, 8, 2], [16, 1, 4, 3], [15, 2, 1, 1], [6, 4, 10, 1], [5, 7, 1, 1], [7, 7, 9, 1], [16, 8, 4, 1], [4, 9, 2, 1],
		[19, 9, 1, 4], [7, 10, 8, 1], [16, 10, 3, 1], [6, 11, 3, 1], [17, 11, 2, 1], [0, 12, 6, 1], [9, 12, 6, 1]],
	"life_support": [[7, 1, 5, 2], [13, 1, 7, 2], [7, 3, 1, 2], [9, 3, 2, 1], [8, 4, 1, 1], [18, 4, 2, 1], [12, 7, 1, 3], [5, 8, 1, 1],
		[7, 8, 2, 3], [10, 8, 1, 2], [13, 8, 2, 2], [17, 8, 3, 1], [6, 9, 1, 1], [9, 9, 1, 3], [15, 9, 1, 1], [17, 9, 2, 4], [5, 10, 1, 4],
		[6, 11, 1, 3], [8, 11, 1, 1], [10, 11, 1, 1], [12, 11, 5, 2], [3, 12, 2, 2], [19, 12, 1, 1], [1, 13, 2, 1], [7, 13, 3, 1],
		[13, 13, 1, 1], [15, 13, 1, 1]],
	"commons": [[6, 1, 3, 4], [10, 1, 1, 4], [15, 1, 1, 4], [17, 1, 2, 1], [12, 2, 2, 1], [12, 3, 1, 2], [14, 3, 1, 1], [17, 3, 1, 2],
		[19, 3, 1, 1], [13, 4, 1, 1], [16, 4, 1, 1], [6, 7, 5, 1], [6, 8, 1, 1], [8, 8, 1, 1], [10, 8, 1, 6], [12, 8, 1, 6], [14, 8, 3, 6],
		[18, 8, 1, 6], [4, 9, 1, 2], [5, 10, 3, 2], [8, 11, 1, 1], [2, 12, 1, 1], [4, 12, 2, 1], [5, 13, 5, 1]],
	"residential": [[7, 2, 12, 1], [7, 4, 12, 1], [7, 7, 6, 1], [14, 7, 6, 1], [7, 8, 2, 2], [4, 9, 2, 1], [9, 9, 4, 2], [14, 9, 6, 1],
		[4, 10, 1, 1], [6, 11, 2, 1], [9, 11, 1, 3], [11, 11, 2, 1], [14, 11, 6, 1], [0, 12, 6, 1], [7, 12, 1, 1], [19, 12, 1, 2],
		[0, 13, 4, 1], [10, 13, 3, 1], [14, 13, 5, 1]],
}
## Hall tiles of these floors that take people only, as rects: the medicine lab's glazed clean rooms, whose one open door is the air lock's; the
## commons' classroom and hall, kitchen, stores and canteen (its row y 0 stays open for loads from a portal in the north wall); the narrow way along
## life support's bottle bank to the control position; everything of the homes but the aisle, the row y 0 and the way in from the lift.
const HALL_FOOT := {"medicine_lab": [[7, 7, 13, 7]], "commons": [[6, 1, 14, 4], [6, 7, 14, 2], [4, 9, 16, 5]],
	"life_support": [[4, 9, 16, 5]], "residential": [[6, 1, 14, 4], [6, 7, 14, 2], [4, 9, 16, 5]]}
static var _blocked_cache := _fill_blocked()   # whole at load, never written again (B-328: the view and the sim read it at the same time)


## The civil floor type whose picture is one open hall, "" for any other room.
static func open_hall(room: Dictionary) -> String:
	var type := String(room.get("type", ""))
	return type if HALL_BLOCKS.has(type) else ""


## The blocked hall tiles of an open-hall civil floor, sorted by y then x.
static func blocked_cells(type: String) -> Array:
	return _blocked_cache.get(type, [])


## The people-only hall tiles of an open-hall civil floor.
static func foot_cells(type: String) -> Array:
	var out: Array = []
	for r in HALL_FOOT.get(type, []):
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				out.append(Vector2i(x, y))
	return out


static func _fill_blocked() -> Dictionary:
	var out := {}
	for type in HALL_BLOCKS:
		var cells: Array = []
		for y in 14:
			for x in 20:
				if (HALL_BLOCKS[type] as Array).any(func(r): return x >= r[0] and x < r[0] + r[2] and y >= r[1] and y < r[1] + r[3]):
					cells.append(Vector2i(x, y))
		out[type] = cells
	return out


## Dig-zone wing templates of slice 3 (fields as understrike_works11 TEMPLATES). Props are G12 stand-ins.
const WINGS := {
	"clinic": {"name": "Clinic", "size": Vector2i(4, 3), "cost": {"credits": 200, "ore": 40, "timber": 50}, "fit_ticks": 100,
		"vehicles": false, "icon": "us_barracks", "bay": Vector2(2.2, 2.0),
		"function": "Two medics: the sick recover twice as fast and morale rises",
		"props": [["bk_lockers", 0.0, 0.0, 4, 1], ["bk_bunk", 0.0, 1.0, 1, 2], ["bk_lockers", 2.0, 1.0, 1, 1]]},
}

const BEDS_RESIDENTIAL := 240     # PROVISIONAL: bunks of one residential floor; other civil floors house nobody
const CANTEEN_SERVES := 600       # PROVISIONAL: one staffed commons (canteen, recreation, classroom)
const CLINIC_SERVES := 150        # PROVISIONAL: one staffed clinic wing
## Who gets the adults first when there are too few (life before comfort).
const JOB_ORDER := ["engineer", "control_operator", "filter_operator", "membrane_technician", "pump_fitter", "water_chemist",
	"grower", "harvester", "seeder", "nutrient_technician", "crop_packer", "technician", "compounder", "fermentation_tech",
	"granulator_operator", "press_operator", "medicine_packer", "qc_analyst", "medic", "steward", "mechanic", "porter"]

## The jobs a finished room of this type asks for: [[job, workers]]; [] for a room with no crew.
static func room_jobs(type: String) -> Array:
	if ROOM_POSTS.has(type):
		return (ROOM_POSTS[type] as Array).map(func(p): return [p, 1])
	return [ROOM_JOBS[type]] if ROOM_JOBS.has(type) else C6.POSTS.get(type, [])   # slice 6: the main lab

## Surface supply: the entrance's fans, heat exchanger and main carry SURFACE_SERVED residents while the grid serves life
## support and B1 is open and not raided. Air and heat are counted in resident-steps (one resident for one population step),
## water in resident-days (drinking and washing: 1 per resident per day, docs/g13/life/water).
const SURFACE_SERVED := 48        # PROVISIONAL: two G12 floors of bunks
const AIR_ROOM_SERVES := 60       # PROVISIONAL: one G12 Air room, air only
const LIFE_SUPPORT_SERVES := 600  # PROVISIONAL: air and heat of one life support floor at full crew
const AIR_PER_FLOOR := 96         # PROVISIONAL: air held by one dug floor (4 days for one resident)
const HEAT_PER_FLOOR := 144       # PROVISIONAL: heat held by the rock and air of one dug floor
const AIR_TANKS := 4800           # PROVISIONAL: a life support floor's stored air
const HEAT_TANKS := 7200          # PROVISIONAL: and its heat store
const WATER_PER_FLOOR := 24       # PROVISIONAL: header tank of one dug floor
const WATER_TANK := 1800          # PROVISIONAL: 3 days of the plant (write-up: 600)
const WATER_SURFACE_REFILL := 2   # PROVISIONAL: resident-days a step the main can add to the tanks (48 a day)
const WATER_PER_DAY := 600        # PROVISIONAL: one plant at full crew (write-up: 200; 1000 residents must fit 15 floors)
const HYDRO_FOOD_PER_DAY := 144   # docs/g13/life/hydro
const HYDRO_WATER_PER_DAY := 24   # docs/g13/life/hydro
const MED_PER_DAY := 8            # docs/g13/life/medicine
const MED_WATER := 2              # water per medicine
const MED_CREDITS := 4            # credits of feedstock per medicine
const MED_STORE_LAB := 48         # PROVISIONAL: cold rack
const MED_STORE_CLINIC := 12      # PROVISIONAL: clinic cupboard
const SICK_PPM := 8000            # PROVISIONAL: share of residents that falls sick or is hurt a day; three times when health < 60
const SICK_STEPS := 72            # PROVISIONAL: population steps to recover without medicine; with it a third (orch answer 11757)
const RAID_DESTROYS := 40         # water / medicine a Machine raider destroys each step on the floor that stores it (decision 16)
const MORALE_STEP := 2            # PROVISIONAL: morale moves this far a step toward what the parts add up to (0..100)

# ---------------------------------------------------------------- POP-03, POP-05, LIFE-01c (all PROVISIONAL)
## Policies (decision 20). The first value of each is the default. meals: percent of the plain ration; output: percent of
## the plain module output; morale: added to the morale target.
const POLICIES := {
	"rations": {"name": "Rations", "values": [
		{"value": "normal", "name": "Normal", "meals": 100, "morale": 0, "gives": "The plain ration.", "costs": "Nothing extra."},
		{"value": "short", "name": "Short", "meals": 75, "morale": -12, "gives": "A quarter less food eaten.", "costs": "Morale falls by 12: fewer births, slower work."},
		{"value": "generous", "name": "Generous", "meals": 125, "morale": 8, "gives": "Morale rises by 8.", "costs": "A quarter more food eaten."}]},
	"shifts": {"name": "Work shifts", "values": [
		{"value": "normal", "name": "Normal", "output": 100, "morale": 0, "gives": "The plain output.", "costs": "Nothing extra."},
		{"value": "long", "name": "Long", "output": 125, "morale": -15, "gives": "Life support, water, food and medicine floors make a quarter more.", "costs": "Morale falls by 15, which soon takes back part of the gain."}]},
	"supply": {"name": "Sharing stores", "values": [
		{"value": "share", "name": "Share", "gives": "Spare water and medicine go by themselves to linked bunkers that run short.", "costs": "This bunker's carriers are busy and its spare stock is gone."},
		{"value": "hold", "name": "Hold", "gives": "This bunker keeps its water and medicine and its carriers free.", "costs": "Linked bunkers get nothing from here unless you ship it."}]},
	"refuge": {"name": "Refugees", "values": [
		{"value": "open", "name": "Open", "gives": "Hungry or airless residents of linked bunkers move here by themselves.", "costs": "More mouths on this bunker's stores."},
		{"value": "closed", "name": "Closed", "gives": "Nobody moves here unless you order an evacuation.", "costs": "Residents of a failing bunker stay there."}]},
}
const CIVILIAN_GIVES := "Homes, jobs and meals run by themselves; this is the residents' bunker."
const CIVILIAN_COSTS := "No soldiers are trained here."
const CIVILIAN_REFUSAL := "This is a civilian bunker: it trains no soldiers."
const EVAC_TICKS := 100           # one group every 5 s at least ...
const EVAC_TICKS_PER_CELL := 8    # ... and longer over a long link (as a carrier's cell, freight13 ETA)
const EVAC_GROUP := 20            # residents in a group (two lift loads)
const CROWD_MORALE := -15         # morale target while residents outnumber the bunks
const CROWD_TEXT := "%s will be over its bunks by %d: morale falls and no child is born there until there are homes."
const ALERT_CLEAR_STEPS := 48     # two in-game days without a cause before it is called over (so it cannot flicker)
const MED_KEEP_MIN := 4           # the automation's medicine floor per bunker, or ...
const MED_KEEP_PER := 50          # ... one per 50 residents
const ALERT_WHAT := {"food": "Residents are hungry", "housing": "More residents than bunks", "evacuation": "The evacuation has stopped"}
## cause -> [why, next step]
const ALERTS := {
	"damaged": ["The floor or entrance that supplies it is damaged or raided.", "Secure the floor and let crews repair it."],
	"no_power": ["Its floor has no power.", "Restore the side's surface power or build a Power room."],
	"no_crew": ["Its floor has too few workers.", "Build housing, or evacuate adults here."],
	"no_input": ["Its floor lacks water, or the money and open entrance to buy feedstock.", "Open the entrance, earn credits, or add a Water Plant."],
	"off": ["Its floor is switched off.", "Switch the floor on."],
	"store_full": ["Its store is full.", "Build a Storage."],
	"no_floor": ["The bunker has too little of the floor that makes it.", "Build one on a dug floor."],
	"no_food": ["The side's food stock is empty and this bunker grows too little.", "Work farms, or build Hydroponics here."],
	"crowded": ["Residents outnumber the bunks: morale falls and no child is born.", "Build Residential Quarters, or move people back."],
	"evac_cut": ["No open link to the bunker they are going to.", "Reopen the link, or stop the evacuation."],
}

# ---------------------------------------------------------------- POP-02 (what the view shows; nothing in the sim reads it)
## One day of the bunker: [from tick of the day, activity]. 200 ticks are an hour. All PROVISIONAL.
const DAY_PLAN := [[0, "sleep"], [1200, "meal"], [1400, "way"], [1600, "work"], [3600, "meal"], [3800, "free"],
	[4600, "sleep"]]
const DAY_OPEN := 60              # residents of one floor listed one by one; the rest are counts
