extends RefCounted
## G13 slice 6 cave life: habitat records on sim/xeno12.gd for opened caverns and hydroponics floors (XG-03). CONTRACTS_S6 sections 2, 8.
## STUB of s6-sim1 (job 1): Finds13 already calls on_open and harm; s6-sim4 (job 7) owns this file and fills it.

const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "cave13"


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {"world": {}, "habitats": {}, "next": 0, "audit_bad": 0}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Network13.tick, last of slice 6 (only with finds13 on).
static func tick(_w: SimWorld) -> void:
	pass


## A cavern's chamber stands open to the hall (kind cavern only).
static func on_open(_w: SimWorld, _find: Dictionary) -> void:
	pass


## Something hurt the cavern of this find: cause "dig" (n tiles cut away) or "fill" (filled in: everything there dies).
static func harm(_w: SimWorld, _find: Dictionary, _cause: String, _n: int) -> void:
	pass


static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary) -> void:
	pass


static func page(_w: SimWorld, _fid: int) -> Dictionary:
	return {}


static func map_rows(_w: SimWorld, _fid: int) -> Array:
	return []
