extends RefCounted
## G13 slice 3 numbers (docs/g13/CONTRACTS_S3 "content13_s3"). Every number is PROVISIONAL (first pass, balance before the
## slice closes); the comment after it is its anchor. Integers only. Power is in grid units; one grid step is one second.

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
}
const WING_LOADS := {
	"utility": ["life", 6],         # PROVISIONAL: ventilation wing
	"security": ["defense", 6],     # PROVISIONAL: guard post, blast doors
	"workshop": ["production", 10], # PROVISIONAL: half the Workshop room
	"barracks": ["production", 6],  # PROVISIONAL
}
const CLASSES := ["life", "defense", "production"]   # shortage order, highest first
const NAMES := {"air": "Air", "security": "Security", "workshop": "Workshop", "barracks": "Barracks", "storage": "Storage",
	"utility": "Utility Wing"}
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
const ROOM_JOBS := {"air": ["technician", 2], "power": ["technician", 2], "workshop": ["mechanic", 4], "storage": ["porter", 2]}
const WING_JOBS := {"utility": ["technician", 1], "workshop": ["mechanic", 2]}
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
	"pressure_up": 5, "pressure_down": 5, "pressure_at": 50,          # PROVISIONAL: refugee pressure 0..100
	"refugee_move": 200000, # PROVISIONAL: share of residents a day that moves to a better linked bunker
}
const FIRST_NAMES := ["Ada", "Bram", "Cleo", "Dov", "Elin", "Farid", "Greta", "Hugo", "Ines", "Jonas", "Kaja", "Luca", "Mira",
	"Nils", "Oksana", "Pavel", "Rhea", "Sami", "Tova", "Ulric", "Vera", "Wim", "Yara", "Zeno"]
const LAST_NAMES := ["Aalto", "Barros", "Cerny", "Dahl", "Eze", "Ferro", "Galvan", "Holm", "Ibarra", "Jansen", "Kovac",
	"Lund", "Marek", "Novak", "Okafor", "Petrov", "Quist", "Rossi", "Sato", "Toth", "Ueda", "Vidal", "Wolff"]
