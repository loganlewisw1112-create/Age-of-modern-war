extends RefCounted
## G13 slice 6 main lab floor, add-on labs, projects, sample research, packages and sending (RES-01 to 03, DISC-02). CONTRACTS_S6 sections 2, 4, 8.
## STUB of s6-sim1 (job 1): names, routing and state key stand; s6-sim2 (job 4) owns this file and fills it.

const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "lab13"
const COMMANDS := ["lab13_build", "lab13_addon", "lab13_research", "lab13_cancel", "lab13_package", "lab13_tier", "lab13_send", "lab13_switch"]
const NOT_BUILT := "Not built yet."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {"ver": 1, "labs": {}, "tiers": {}, "tier_job": {}, "sends": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Network13.validate_command has made the common checks (side, bunker) and the type checks of every field.
static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return


## Network13.tick, after Finds13 (only with finds13 on).
static func tick(_w: SimWorld) -> void:
	pass


## Finds13: side fid's sample of this find is ready (find.sample[fid] = "stored"); it lies in bunker `entrance`.
static func on_sample(_w: SimWorld, _entrance: Dictionary, _fid: int, _find: Dictionary) -> void:
	pass


static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary) -> void:
	pass


## True while this side researches `project` in any lab floor or add-on.
static func running(_w: SimWorld, _fid: int, _project: String) -> bool:
	return false


static func page(_w: SimWorld, _fid: int, _bunker_id: int) -> Dictionary:
	return {}


static func project_list(_w: SimWorld, _fid: int, _slot: String) -> Array:
	return []


static func strip(_w: SimWorld, _fid: int, _floor_id: int) -> Dictionary:
	return {}
