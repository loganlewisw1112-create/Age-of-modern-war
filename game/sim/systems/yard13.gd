extends RefCounted
## G13 slice 9 LOG-05d, the terminal hall: bays, transfer tables, lanes, vehicles, squads and carts in it (job S3; layout and routes: yard_plan13). State: bays, tables, lanes,
## actors, lift of Maglev13's terminal record T. The shared files already call every function here. A unit in the hall is in T.actors[id].unit (or .units) and nowhere else:
## Maglev13.units_in counts it from there, and lose_terminal destroys it.

const NOT_BUILT := "Not built yet."


## maglev13_bay / maglev13_table on this terminal; everything common is checked already.
static func command_error(_w: SimWorld, _cmd: Dictionary, _T: Dictionary) -> String:
	return NOT_BUILT


static func command(_w: SimWorld, _cmd: Dictionary, _T: Dictionary) -> void:
	pass


## Maglev13.tick, each terminal in bunker order.
static func step(_w: SimWorld, _T: Dictionary) -> void:
	pass


## Maglev13.check: broken rules of the hall in plain words.
static func check(_w: SimWorld, _T: Dictionary) -> Array[String]:
	return []
