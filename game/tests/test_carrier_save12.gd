extends "res://tests/test_base.gd"
## G12 close-out: a save taken while men ride a carrier loads to the same match.
## Unloaded men come back into w.entities under their old ids. The squad index (w.cache.sq61, never saved) only adds
## new ids, so a loaded match, which rebuilds the index while the men are aboard, left them out for good unless
## sys_state.squad_ai existed to bump. Transport._reinsert now drops the index in that case so it rebuilds from state.

const Transport = preload("res://sim/systems/transport.gd")
const SquadAI = preload("res://sim/systems/squad_ai.gd")


func _unit(w: SimWorld) -> Dictionary:
	for e in w.entities.values():
		if e.kind == "unit":
			return e
	return {}


func test_unload_without_squad_state_drops_the_index() -> void:
	var w := make_world({})
	w.sys_state.erase("squad_ai")
	var u := _unit(w)
	check(not u.is_empty(), "the world has a unit")
	SquadAI._cache(w)
	check(w.cache.has("sq61"), "the index is built")
	w.entities.erase(int(u.id))
	Transport._reinsert(w, [u])
	check(not w.cache.has("sq61"), "the index is dropped, so it rebuilds as a loaded match would")
	check(not w.sys_state.has("squad_ai"), "no saved state is added")


func test_unload_with_squad_state_bumps_the_version() -> void:
	var w := make_world({})
	SquadAI.touch(w)
	var v := int(w.sys_state.squad_ai.ver)
	var u := _unit(w)
	w.entities.erase(int(u.id))
	Transport._reinsert(w, [u])
	check_eq(int(w.sys_state.squad_ai.ver), v + 1, "the saved version moves, as before")
