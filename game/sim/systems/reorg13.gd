extends RefCounted
## G13 slice 7 TPL-03: split, merge, transfer and refit of companies (CONTRACTS_S7 section 7.7). STUB of job 1: every function that a shared file calls stands here
## with its final name and arguments; orders are refused in words and nothing is written. Job 8 (s7-sim6) fills the bodies.
##   sys_state.reorg13 {ver 1, next, jobs {jid {id, owner, company, bunker, did, back, members {uid phase}, done, lost, why}}}: made with the first company refit.

const KEY := "reorg13"
const NOT_BUILT := "Reorganizing companies is not built yet."


## Network13.validate_command for the reorg13_* orders: side and field types are checked, and for reorg13_refit that building_id is an own bunker.
static func validate(_w: SimWorld, _cmd: Dictionary) -> String:
	return NOT_BUILT


static func apply(_w: SimWorld, _cmd: Dictionary) -> void:
	pass


## Network13.tick, last of the slice, only with design13 on.
static func tick(_w: SimWorld) -> void:
	pass


## True while this unit is in a bunker, on a lift or in a link of its side: alive, though not on the map (Companies._alive, Ops.prune; only with design13 on).
static func in_bunker(_w: SimWorld, _uid: int) -> bool:
	return false


## The reorganization page of one company, {} for a side that may not see it.
static func page(_w: SimWorld, _company_id: int) -> Dictionary:
	return {}


## Network13.count_check: broken rules in plain words.
static func audit(_w: SimWorld) -> Array[String]:
	return []
