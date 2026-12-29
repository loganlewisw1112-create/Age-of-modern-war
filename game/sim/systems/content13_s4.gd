extends RefCounted
## G13 slice 4 numbers (LOG-03 rail, LOG-04 hub, station, freight lift). Pure data, no class_name: preload by const.
## Every number is a first pass, PROVISIONAL; the existing Human A item it was set against stands behind it.
## Slice 9's maglev is a second kind: its rows are in content13_s9 and come through kind() and car(); KINDS and CARS below stay rail's own, so that nothing that
## goes through them (rail or road, a train to be made up) takes a maglev for a railway. Its trains and terminals have code of their own (maglev13, mag_trains13).

const C9 = preload("res://sim/systems/content13_s9.gd")

const STAGE := 8   # rail, hub and station open with the full floors (FloorTypes13 unlock_stage 8)

## Kinds of track. speed: milli-tiles a tick (the road carrier does 120: 2.4 tiles a second). ore / ticks: a tile of track, laid or relaid.
const KINDS := {
	"rail": {"name": "rail", "line": "rail track", "stage": STAGE, "speed": 240,   # twice the carrier: 4.8 tiles a second, about 69 km/h
		"ore": 5, "ticks": 24,         # a tile: lining costs 6 ore and 30 ticks (Content13 LINE_*)
		"tile_hp": 150,                # content/g6 rail tile_hp
		"needs_lined": false, "engine": "engine"},
}

## What a train is made of. No car costs timber (scope rule 5). goods: units a car holds (the carrier holds 18 pallets x 25 = 450).
const CARS := {
	"engine": {"name": "Engine", "kind": "rail", "cost": {"credits": 500, "ore": 200}, "ticks": 400, "hp": 900},         # carrier 600 / 150, 600 ticks, 700 hp
	"armour": {"name": "Armoured car", "kind": "rail", "cost": {"credits": 300, "ore": 160}, "ticks": 240, "hp": 1400},  # g6 armoured train, one car's share
	"freight": {"name": "Freight car", "kind": "rail", "cost": {"credits": 200, "ore": 80}, "ticks": 160, "hp": 500, "goods": 600},   # 24 pallets x 25
	"vehicle": {"name": "Vehicle car", "kind": "rail", "cost": {"credits": 220, "ore": 100}, "ticks": 160, "hp": 500, "vehicles": 1},
}
const CARS_MAX := 5             # behind the engine: 6 x 14 m = 84 m of train
const PLATFORM_CARS := 2        # cars at the 36 m platform at once; a longer train draws forward
const DRAW_TICKS := 60          # drawing forward by one pair of cars
const PALLET := 25              # units a pallet (carrier13 pallet)
const PALLET_TICKS := 6         # the platform crane; the carrier's crew needs 20 a pallet
const LOAD_BASE := 60           # doors, brakes
const TIE_TICKS := 100          # lashing the vehicles down, or freeing them (the carrier's one vehicle takes 800, on its own winch)
const ARMOUR_CUT := 20          # percent less damage to the whole train for each armoured car, at most 60

## The rail gauge, metres: x width, y length, z height of a load (the carrier's bed takes 3.7 x 10 x 3.3, Content13.CARRY_LIMITS).
const GAUGE := Vector3(4.0, 12.0, 3.6)
const WIDE_BAYS := 2            # a machine of this many bays fills the gallery: no train beside it (Leviathan, Atlas)

const RETRY_TICKS := 20         # a waiting train, lift or track looks again this often
const BOARD_LIMIT := 1200       # ticks a train or lift waits for a vehicle ordered aboard
const ALIGHT_GAP := 60          # ticks between two vehicles driving off
const AT_POINT := 0.75          # tiles: near enough to be taken aboard (Links13.AT_EYE)
## What a trip takes beside the way itself and the loading, for the rail-or-road choice only; measured over links of 10, 60 and 150 tiles (evidence/s4/sim1/meas.log).
const ROAD_VEHICLE := 70        # a tank on the portal's floor
const ROAD_GOODS := 150         # the carrier: portal, kneeling, turning
const RAIL_VEHICLE := 170       # a tank to the platform and off it

## Station: a dig-zone wing (Content13.TEMPLATES shape) at one fixed place, west of the main lift, so that its shaft lines up on every floor.
const STATION := "station"
const STATION_AT := Vector2i(-6, 3)
const TEMPLATES := {
	"station": {"name": "Rail Station", "size": Vector2i(6, 9), "door": 3, "cost": {"credits": 600, "ore": 140, "timber": 150},   # portal 400 / 90 / 100
		"fit_ticks": 360, "vehicles": true, "icon": "us_station", "bay": Vector2(4.5, 6.0),
		"function": "Rail station: trains load and unload here, and its freight lift carries three vehicles to the surface",
		"props": [["st_track", 0.0, 0.0, 3, 9]]},   # the track strip: nothing drives on it
}
const TRAIN_POINT := Vector2(-1.5, 10.5)   # floor tiles: where vehicles drive onto and off a train (the platform's south end)
const LIFT_POINT := Vector2(-1.5, 6.5)     # before the lift deck
const DECK := [Vector2(-1.5, 4.6), Vector2(-2.5, 4.6), Vector2(-0.5, 4.6)]   # three lanes of the 12 x 12 m deck, noses north
const SHAFT := {"name": "freight lift", "rect": [-3.0, 3.0, 3.0, 3.0]}   # clear of every full floor's back rooms (FloorTypes13)

const LIFT_FLOOR_TICKS := 60    # a floor (main lift TRANSFER_TICKS 60)
const LIFT_BRAKE_TICKS := 60    # without power it stands this long, then creeps on at a quarter of its speed
const LIFT_REACH := 9.0         # tiles from the entrance a vehicle may be called from (main lift: 9)
const LIFT_JAM := 200           # ticks a hit jams it

## Hub: a whole floor (FloorTypes13 row). Between the full Storage (700 / 150 / 175) and the full Workshop (1100 / 260 / 275).
const HUB := "hub"
const HUB_FLOOR := {
	"name": "Transport hub", "slice": 4, "hall": Vector2i(20, 14), "pans": false, "pan_extent": Vector2i(20, 14),
	"back_rooms": [], "landing": Vector2(5.6, 3.0), "bays": [],
	"only_floor": -1, "deepest_only": false, "per_bunker": 1,
	"cost": {"credits": 900, "ore": 220, "timber": 225}, "ticks": 1400, "power": 30, "art": {}, "unlock_stage": STAGE,
	"function": "Transport hub: joins every link of this bunker, so trains run through it to the next one",
}
## The full Security + command floor (layout_security_v2.json on whole tiles): what nothing stands on. The west corner tower (P3, x 0 to 2, y 6 to 8) is
## left out: a station's or portal's door opens there. Open: lift apron, court, sally port, screening hall, blast tunnel and lock, both spines,
## vehicle bays and ready room.
const SECURITY_BLOCKS := [[7.0, 4.0, 3.0, 2.0], [10.0, 4.0, 2.0, 1.0], [3.0, 13.0, 2.0, 1.0], [11.0, 6.0, 2.0, 2.0], [11.0, 8.0, 3.0, 2.0], [14.0, 5.0, 3.0, 3.0],
	[14.0, 8.0, 3.0, 2.0], [18.0, 5.0, 2.0, 3.0], [18.0, 8.0, 2.0, 2.0], [9.0, 10.0, 1.0, 4.0], [11.0, 11.0, 9.0, 3.0], [18.0, 0.0, 2.0, 4.0]]
const FLOORS := {"hub": HUB_FLOOR}   # rooms Understrike11.room_def names beside G12's
## four through tracks; the signal cabin; then what the art shows (board fact s4.hub_blocks): the transfer deck and crane, the stores by the cabin (with the gap behind them, x 16 to 19, y 3),
## the south-west plant and the bench beside the stairs. Open: the lift's east side x 5 to 7, the lane y 5 to 6, the stairs and their landing.
const HUB_BLOCKS := [[6.0, 6.0, 14.0, 8.0], [16.0, 0.0, 4.0, 3.0], [7.0, 0.0, 9.0, 5.0], [16.0, 3.0, 4.0, 2.0], [0.0, 12.0, 6.0, 2.0], [4.0, 11.0, 2.0, 1.0]]

const REPAIR_STEP := 10         # hp every RETRY_TICKS to a train standing idle at its powered home station
const LOOT_CAP := 40            # G12 raid loot per key


static func kind(id: String) -> Dictionary:
	return KINDS.get(id, C9.KINDS.get(id, {}))


static func car(id: String) -> Dictionary:
	return CARS.get(id, C9.CARS.get(id, {}))


## "" when a vehicle of this definition fits the rail gauge, else why not, naming the measure. `sizes`: Content13.CARRY_MEASURED (length, width, height).
static func gauge_error(def_id: String, sizes: Dictionary, vehicle_name: String) -> String:
	if not sizes.has(def_id):
		return "The %s has not been cleared for rail." % vehicle_name
	var s: Vector3 = sizes[def_id]
	if s.y > GAUGE.x:
		return "The %s is %s m wide: a train takes %.1f m." % [vehicle_name, _over(s.y, GAUGE.x), GAUGE.x]
	if s.x > GAUGE.y:
		return "The %s is %s m long: a train takes %.1f m." % [vehicle_name, _over(s.x, GAUGE.y), GAUGE.y]
	if s.z > GAUGE.z:
		return "The %s is %s m high: a train takes %.1f m." % [vehicle_name, _over(s.z, GAUGE.z), GAUGE.z]
	return ""


## A measure over its limit: one decimal, two when one would read like the limit itself (4.04 m of 4.0 m).
static func _over(size: float, limit: float) -> String:
	return "%.1f" % size if snappedf(size, 0.1) > limit + 0.001 else "%.2f" % size
