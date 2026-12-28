extends RefCounted
## G13 slice 7 VEH-02: refit jobs in the Workshops (CONTRACTS_S7 section 7.3). STUB of job 1: every function that a shared file calls stands here with its
## final name and arguments; orders are refused in words and nothing is written. Job 2 (s7-sim2) fills the bodies.
##   sys_state.retrofit13 {ver 1, jobs {uid {id, owner, bunker, floor, packs, name, did, cost, paid, ticks, left, phase "wait"|"work", why, group}}}: made with
##   the first job, so a match without a refit has no key.
## A finished job calls SimWorld.Design13.fit(w, unit, packs, name, did, price).

const KEY := "retrofit13"
const NOT_BUILT := "Refitting vehicles is not built yet."


## Network13.validate_command for retrofit13_order and retrofit13_cancel: side, own bunker and field types are checked.
static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> void:
	pass


## Network13.tick, after Design13.tick, only with design13 on.
static func tick(_w: SimWorld) -> void:
	pass


## Network13.busy: true while this vehicle is being worked on (Jam13 leaves it alone).
static func busy(_w: SimWorld, _unit_id: int) -> bool:
	return false


## First line of Command13.held_error, which every bunker order passes (Network13, Rail13 and Understrike11 ask it): "" or why a vehicle named in it may not
## leave ("The <name> is being refitted. Cancel the refit first."). Own orders that must stay possible (retrofit13_*) do not come here.
static func held_error(_w: SimWorld, _entrance: Dictionary, _cmd: Dictionary) -> String:
	return ""


## Network13.on_entrance_destroyed, before its floors and vehicles go.
static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary, _killer: int) -> void:
	pass


## Network13.tick, when a bunker has a new owner (checked every OWNER_SYNC_TICKS).
static func on_capture(_w: SimWorld, _entrance: Dictionary, _from: int, _to: int) -> void:
	pass


## "" or why this vehicle is not worked on now.
static func why(_w: SimWorld, _entrance: Dictionary, _floor: Dictionary, _unit: Dictionary) -> String:
	return NOT_BUILT


## A copy of the job of this vehicle, or {}.
static func job_of(_w: SimWorld, _uid: int) -> Dictionary:
	return {}


## The jobs of one Workshop for its card, {} for a side that may not see them.
static func page(_w: SimWorld, _bunker_id: int, _floor_id: int) -> Dictionary:
	return {}


## Network13.count_check: broken rules in plain words.
static func audit(_w: SimWorld) -> Array[String]:
	return []
