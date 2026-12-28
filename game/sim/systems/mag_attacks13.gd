extends RefCounted
## G13 slice 9 LOG-05h, raids and damage on throats, power line, substation and terminal (job S7). State: hp, held_by and sub of Maglev13's terminal record T, line of the track.
## The shared files already call every function here. Maglev13.lose_terminal ends a terminal.

const KINDS := ["throat", "line", "substation", "terminal"]


## Maglev13.shut, last: "" or why a damaged terminal does not work.
static func shut(_w: SimWorld, _T: Dictionary) -> String:
	return ""


## Maglev13.tick: a raid on the terminal's floor (floor.raid, as Attacks13._node reads it), repairs, the substation's trip.
static func step(_w: SimWorld, _T: Dictionary) -> void:
	pass


## Rail13.assets: what a raider may aim at beside tracks and trains, rows {what (KINDS), id, link_id or bunker, cells}. Attacks13.targets cuts them down to what the raider found.
static func assets(_w: SimWorld, _fid: int) -> Array:
	return []


## Rail13.cut_track on a maglev track: these tiles are gone. The power line beside them stands until something here cuts it.
static func on_cut(_w: SimWorld, _track: Dictionary, _tiles: Array, _by: int) -> void:
	pass


## Attacks13.hit_track, a charge at this tile of a lined link: true when it took the power line instead of the track.
static func hit_line(_w: SimWorld, _link: Dictionary, _rec: Dictionary) -> bool:
	return false


static func check(_w: SimWorld, _T: Dictionary) -> Array[String]:
	return []
