extends RefCounted
## G13 slice 9 LOG-05e, the terminal's modules: storage, weapons lift room, air transfer hangar, vehicle service point (job S4). State: mods and jobs of Maglev13's terminal
## record T. The shared files already call every function here. C9.MODULES: prices, times, power. Launch tubes: AirTube13.add_lane(w, bunker, SMALL or BIG, words).
## Beside this file S4 writes only the body of AirWing13.move_craft.

const NOT_BUILT := "Not built yet."
const SMALL := "maglev_small"
const BIG := "maglev_big"


## maglev13_module / _service / _on on this terminal; everything common is checked already.
static func command_error(_w: SimWorld, _cmd: Dictionary, _T: Dictionary) -> String:
	return NOT_BUILT


static func command(_w: SimWorld, _cmd: Dictionary, _T: Dictionary) -> void:
	pass


static func step(_w: SimWorld, _T: Dictionary) -> void:
	pass


## AirStores13._sync: true when the weapons lift room of this bunker works, so that the shared weapons lift stops at the terminal (content13/air/stores.json has its rack).
static func weapons_stop(_w: SimWorld, _bunker: int) -> bool:
	return false


static func power_rows(_w: SimWorld, _T: Dictionary) -> Array:
	return []


static func check(_w: SimWorld, _T: Dictionary) -> Array[String]:
	return []
