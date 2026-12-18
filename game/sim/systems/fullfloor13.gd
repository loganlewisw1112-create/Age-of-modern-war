extends RefCounted
## G13 slice 2 FLR-02 / FLR-03 / FLR-05 full floors: upgrade, cancel, clear, fill-in, switch, look state, bays, repair (D8-D11).
## STUB by WP6 with the frozen signatures; WP9a / WP9b write the bodies. Every function answers as G12 for a floor
## without room.full13 (U3-39 last clause), and G12 files reach it only through SimWorld.FullFloor13.

const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const NOT_BUILT := "Not built yet."


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> void:
	pass


## Network13.tick, after Freight13 (only when the network is on).
static func tick(_w: SimWorld) -> void:
	pass


## Arrival bays of a floor (D11). WP9b: full workshop 4, full storage 0.
static func bays(_floor: Dictionary) -> int:
	return bay_points(_floor).size()


## Bay centres in floor tiles (D11). WP9b: the four repair bays of a full workshop, none on a full storage.
static func bay_points(_floor: Dictionary) -> Array:
	return Floor11.BAYS


## Repair rate in percent (D11): WP9b 150 on a full workshop; 100 otherwise.
static func repair_mult(_floor: Dictionary) -> int:
	return 100


## The floor's look (D10): "small" until WP9a.
static func look_state(_floor: Dictionary) -> String:
	return "small"


## Upgrade stage index for the drawing (D8/D10): -1 when not upgrading.
static func stage(_floor: Dictionary) -> int:
	return -1


## Upgrade progress in percent: 0 when not upgrading.
static func progress(_floor: Dictionary) -> int:
	return 0


## Understrike11 excavation hook (G13 on): a new floor was dug at `depth`. Body in Stock13 until WP9b adds the full Storage share.
static func on_floor_dug(w: SimWorld, entrance: Dictionary, depth: int) -> void:
	Stock13.floor_dug(w, entrance, depth)
