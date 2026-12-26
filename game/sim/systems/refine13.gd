extends RefCounted
## G13 slice 6 found materials: books of quartz and exotics, raw piles, the refinery wing (DISC-R1, DISC-03, IND-01). CONTRACTS_S6 sections 2, 4, 7, 8.
## STUB of s6-sim1 (job 1): names, routing and state keys stand; s6-sim3 (job 5) owns this file and fills it.

const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "refine13"
const BOOKS := "refine13_books"
const KEYS := ["quartz", "exotics"]
const COMMANDS := ["refine13_set"]
const NOT_BUILT := "Not built yet."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {}
		w.sys_state[BOOKS] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return


## Network13.tick, after Lab13 (only with finds13 on).
static func tick(_w: SimWorld) -> void:
	pass


## world.gd spend, after Life13.spent: lost quartz and exotics leave their books.
static func spent(_w: SimWorld, _fid: int, _cost: Dictionary) -> void:
	pass


static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary) -> void:
	pass


static func page(_w: SimWorld, _fid: int, _bunker_id: int) -> Dictionary:
	return {}
