extends RefCounted
## G13 slice 6 spoil: a counter in each bunker and the ejector truck's trips (IND-R1). CONTRACTS_S6 sections 2, 4, 8.
## STUB of s6-sim1 (job 1): names, routing and state key stand; s6-sim4 (job 7) owns this file and fills it.

const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "spoil13"
const COMMANDS := ["spoil13_auto", "haul13_order"]
const NOT_BUILT := "Not built yet."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return


## Network13.tick, after Refine13 (only with finds13 on).
static func tick(_w: SimWorld) -> void:
	pass


static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary) -> void:
	pass


static func page(_w: SimWorld, _fid: int, _bunker_id: int) -> Dictionary:
	return {}
