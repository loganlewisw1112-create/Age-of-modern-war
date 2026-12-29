extends RefCounted
## G13 slice 9 numbers (LOG-05a to LOG-05i: maglev terminal, track, trains, modules, heavy strip, shared grid). Pure data, no class_name: preload by const.
## Every number is a first pass, PROVISIONAL; what it was set against stands behind it (RUN/CONTRACTS_S9.md section 3). Preloads nothing: content13_s4 (kind(), car())
## and floor_types13 (the terminal's row) read it. A car type is never an entity and never in a global unit table.

const STAGE := 10
const NEEDS_STAGE := "The maglev terminal needs Stage 10."

## Track. The fields of content13_s4 KINDS, read through C4.kind("maglev"). speed: the pace in and out of a terminal; between them MagPlan13 speeds a train up (SPEED).
const MAGLEV := "maglev"
const KINDS := {
	"maglev": {"name": "a maglev", "line": "maglev track", "stage": STAGE, "speed": 240,
		"ore": 10, "ticks": 36,        # a tile, with the power line on its side: rail 5 ore, 24 ticks
		"tile_hp": 150,                # rail 150
		"needs_lined": true, "engine": "mag_nose"},
}
const LINE_HP := 100            # the power line, a tile: no anchor
const TAKE_UP_PCT := 50         # percent of the ore of every standing tile that comes back when crews take a track up: no anchor
const SPEED := {"end": 240, "top": 960, "gain": 12}   # milli-tiles a tick, a tick: rail 240; four times rail between terminals (MagPlan13)
const SWITCH_TICKS := 20        # a switch in the throat: a second

## The parts of a train (UM-1 to UM-8). Fields of content13_s4 CARS, read through C4.car(type). goods: units it holds; vehicles, soldiers, residents, crafts: how many ride.
const CARS := {
	"mag_nose": {"name": "Maglev nose", "kind": "maglev", "cost": {"credits": 800, "ore": 320}, "ticks": 400, "hp": 1100},           # rail engine 500 / 200, 400 ticks, 900 hp
	"mag_supply": {"name": "Supply car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "goods": 650},   # 26 pallets x 25
	"mag_fuel": {"name": "Tank car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "goods": 600},   # rail freight car 600
	"mag_vehicle": {"name": "Vehicle car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "vehicles": 2},
	"mag_troop": {"name": "Troop car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "soldiers": 48, "residents": 72},
	"mag_bulk": {"name": "Bulk car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "goods": 600},
	"mag_wyvern": {"name": "Wyvern car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "crafts": 1, "air": "wyvern"},
	"mag_basilisk": {"name": "Basilisk car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "crafts": 2, "air": "basilisk"},
	"mag_furies": {"name": "Furies car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "canisters": 48, "air": "furies"},
	"mag_air_ammo": {"name": "Air ammunition car", "kind": "maglev", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 400, "goods": 650, "air": "ammo"},
}
const CARS_MAX := 6             # behind the nose (LOG-05c)
const TRAINS_HOME := 2          # a terminal keeps two trains (A1, A2) ...
const HEAVY_HOME := 1           # ... and one heavy
const SIDING_MAX := 2           # cars on each siding, H1 and H2
const LAYOUTS_MAX := 6          # saved train layouts a side
const PALLET := 25              # units a pallet (rail)
const BAY_OPEN := 20            # ticks: a car's sides open or shut
const PALLET_TICKS := 6         # rail's platform crane
const VEHICLE_TICKS := 60       # rail ALIGHT_GAP
const SQUAD_TICKS := 4          # a soldier
const FUEL_TICKS := 6           # 25 goods
const TABLE_TICKS := 97         # transfer table: 58 frames at 12 a second
const TRAIN_POWER := 15         # units a second a running train draws, half in each end's bunker (MagPlan13.power_halves)

## What a vehicle car takes, millimetres: two vehicles, each no longer than a tray, or one as long as the deck.
const CARRIER := {"width": 3700, "height": 3600, "tray": 8500, "deck": 12000}
const TOO_WIDE := "That vehicle is too wide for a car: send it by road."
const TOO_HIGH := "That vehicle is too high for a car: send it by road."
const TOO_LONG := "That vehicle is too long for a car: send it by road."

## The terminal: a floor of its own (FloorTypes13 row and Understrike11.room_def). Above the dearest air floor (Wyvern 2000 / 460 / 500, 2400 ticks, 50). No Floor11 bays:
## its hall is 48 x 29 tiles, a Floor11 grid 20 x 14; the vehicles in it are Yard13's.
const TERMINAL := "maglev_terminal"
const TERMINAL_FLOOR := {
	"name": "Maglev terminal", "slice": 9, "hall": Vector2i(48, 29), "pans": true, "pan_extent": Vector2i(48, 29),   # decision 37

	"back_rooms": [
	{"name": "west link throat", "zone": "west", "rect": [-15.0, 5.0, 15.0, 24.0]},
	{"name": "east link throat", "zone": "east", "rect": [48.0, 5.0, 15.0, 24.0]},
	{"name": "storage module", "zone": "north", "rect": [11.0, -9.0, 10.5, 9.0]},
	{"name": "weapons lift room", "zone": "north", "rect": [4.0, -4.5, 5.5, 4.5]},
	{"name": "air transfer hangar", "zone": "north", "rect": [22.5, -16.0, 15.5, 16.0]},
	],
	"landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": true, "per_bunker": 1,
	"cost": {"credits": 2600, "ore": 600, "timber": 650}, "ticks": 3000, "power": 50, "art": {}, "unlock_stage": STAGE, "depth_limit": 16,
	"rises": ["terminal_lift", "small_launch_tube", "big_launch_tube", "heavy_lift"],
	"function": "Maglev terminal: joins this bunker to lined links with maglev track. Its cars take vehicles up to 3.7 m wide and 3.6 m high; a main battle tank (4.0 m) goes by road",
}
const FLOORS := {"maglev_terminal": TERMINAL_FLOOR}   # rooms Understrike11.room_def names beside G12's
const TERMINAL_HP := 2400       # no anchor: about two and a half times the pad lift (900)
const SUB_HP := 600             # the substation: the weapons lift 600

## Modules of the terminal (LOG-05e) and the heavy strip (LOG-05f).
const MODULES := {
	"storage": {"name": "Storage module", "cost": {"credits": 1200, "ore": 300, "timber": 300}, "ticks": 1800, "power": 15},      # air stores 1200 / 320 / 300, 1800
	"weapons": {"name": "Weapons lift room", "cost": {"credits": 900, "ore": 220, "timber": 225}, "ticks": 1400, "power": 10},    # rail hub 900 / 220 / 225, 1400
	"air": {"name": "Air transfer hangar", "cost": {"credits": 1800, "ore": 420, "timber": 450}, "ticks": 2400, "power": 25},     # Seraph floor 1800 / 420 / 450, 2400
	"service": {"name": "Vehicle service point", "cost": {"credits": 600, "ore": 140, "timber": 150}, "ticks": 900, "power": 8},   # rail station 600 / 140 / 150
	"heavy": {"name": "Heavy strip", "cost": {"credits": 3200, "ore": 800, "timber": 800}, "ticks": 3600, "power": 40},           # the terminal and a quarter
}

## The machines of the heavy strip (LOG-05f), ticks, milli-tiles and tiles. Every number a first pass.
const HEAVY := {
	"train_in": 240, "train_out": 160,                         # the heavy train from the portal to the gantry, and empty out again: no anchor
	"gantry": 180,                                             # three lifts of the aircraft crane (60)
	"spmt": 50, "hand": 60,                                    # the transporter, milli-tiles a tick (14 km/h), and one craft on or off it (VEHICLE_TICKS)
	"stops": {"lift": 7000, "gantry": 21250, "tube": 39000},   # along its lane, milli-tiles (content13/maglev/yard.json, heavy)
	"pad_far": 24, "near": 2.6,                                # tiles: how far from the entrance a pad may lie, and how near its middle counts as on it
}

## The shared grid (LOG-05i, docs/g13/POWER_GRID.md): units a second unless said otherwise.
const GRID := {"turn": 5, "limit": 200, "reserve": 100, "cooling": [3, 3], "cool_down": 1200, "battery": 60}


## [class, units a second] of the terminal floor for power13.
static func grid_row(type: String) -> Array:
	return ["production", int(FLOORS[type].power)]


## [length, width, height] in whole millimetres from a CARRY_MEASURED row (metres), as MagPlan13.carrier_takes reads it.
static func millimetres(size: Vector3) -> Array:
	return [roundi(size.x * 1000.0), roundi(size.y * 1000.0), roundi(size.z * 1000.0)]


## "" when a vehicle of this definition fits a vehicle car, else why not, with the measure and what to do instead. `sizes`: Content13.CARRY_MEASURED.
static func car_error(def_id: String, sizes: Dictionary, vehicle_name: String) -> String:
	if not sizes.has(def_id):
		return "The %s has not been cleared for the maglev: send it by road." % vehicle_name
	var s := millimetres(sizes[def_id])
	for row in [[1, "width", TOO_WIDE, "wide"], [2, "height", TOO_HIGH, "high"], [0, "deck", TOO_LONG, "long"]]:
		if int(s[row[0]]) > int(CARRIER[row[1]]):
			return "%s The %s is %.1f m %s, a car takes %.1f m." % [row[2], vehicle_name, int(s[row[0]]) / 1000.0, row[3], int(CARRIER[row[1]]) / 1000.0]
	return ""
