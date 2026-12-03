extends "res://tests/test_base.gd"
## G12: town houses can be entered (sim/systems/houses12.gd, command occupy12).

const H = preload("res://sim/systems/houses12.gd")
const Garrison = preload("res://sim/systems/garrison.gd")
const Movement = preload("res://sim/systems/movement.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_houses12.sav"


func _town() -> SimWorld:
	var c := SimWorld.default_config()
	c.map = "proc_city_m"
	c.sides[1].ai = false
	return SimWorld.new_match(c)


## Index and cell of the first house on the map.
func _house(w: SimWorld, skip := 0) -> Array:
	var list: Array = w.map.decor
	for i in list.size():
		if String(list[i].id) == "town_house":
			if skip == 0:
				return [i, Vector2i(list[i].cell)]
			skip -= 1
	return [-1, Vector2i.ZERO]


func _beside(w: SimWorld, cell: Vector2i) -> Vector2:
	for c in SimWorld.Construction.ring_cells(cell, 2, 1):
		if Movement.is_passable(w, c, "foot"):
			return Vector2(c) + Vector2(0.5, 0.5)
	return Vector2(cell)


func _run(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


func test_no_order_no_state() -> void:
	var w := _town()
	var again := _town()
	_run(w, 60)
	_run(again, 60)
	check(not w.sys_state.has("houses12"), "no state before the first order")
	check_eq(w.state_hash(), again.state_hash(), "the town map is deterministic")
	check(_house(w)[0] >= 0, "the town has houses")
	check(not Content.building(H.DEF).is_empty() and not bool(Content.building(H.DEF).buildable), "the held house is a building nobody can build")


func test_soldiers_walk_in_and_fight_from_inside() -> void:
	var w := _town()
	var hs := _house(w)
	var cell: Vector2i = hs[1]
	var at := _beside(w, cell) + Vector2(0, 0)
	var a := w.spawn_unit("rifleman", 0, at)
	var b := w.spawn_unit("rifleman", 0, at)
	var tank := w.spawn_unit("mbt", 0, at)
	w.submit({"type": "occupy12", "issuer": 0, "unit_ids": [tank], "cell": [cell.x, cell.y]})
	_run(w, 2)
	check(not w.sys_state.has("houses12"), "a tank cannot go into a house")
	w.submit({"type": "occupy12", "issuer": 0, "unit_ids": [a, b], "cell": [cell.x + 1, cell.y + 1]})
	_run(w, 60)
	var bld = H.building_of(w, int(hs[0]))
	check(bld != null, "the house is now a held building")
	if bld == null:
		return
	check_eq(int(bld.owner), 0, "held by the side that walked in")
	check_eq(Garrison.occupants(w, int(bld.id)).size(), 2, "both soldiers are inside")
	check_eq(int(w.entities[a].get("garrisoned_in", -1)), int(bld.id), "the soldier is garrisoned in it")
	check_eq(H.holder(w, int(hs[0])), 0, "holder is side 0")
	# the enemy cannot walk in while it is held
	var foe := w.spawn_unit("rifleman", 1, at + Vector2(1, 0))
	w.submit({"type": "occupy12", "issuer": 1, "unit_ids": [foe], "cell": [cell.x, cell.y]})
	_run(w, 2)
	check_eq(Garrison.occupants(w, int(bld.id)).size(), 2, "the enemy is refused while the house is held")
	# protected inside
	check(Garrison.protect_mult(w, w.entities[foe], {"weapon": "rifle"}, w.entities[a]) < 1.0, "a soldier inside takes less damage")
	# save and load keep it
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and w2.state_hash() == w.state_hash(), "save and load keep the held house")
	# leaving gives the house up
	w.destroy(foe, "test")
	w.submit({"type": "move", "issuer": 0, "unit_ids": [a, b], "target": at + Vector2(3, 0)})
	_run(w, 80)
	check(H.building_of(w, int(hs[0])) == null and H.holder(w, int(hs[0])) == -1, "the house is given up when the last soldier leaves")
	check(not Movement.is_passable(w, cell, "foot"), "and is still a solid house")
	# now the other side can take it
	var foe2 := w.spawn_unit("rifleman", 1, _beside(w, cell))
	w.submit({"type": "occupy12", "issuer": 1, "unit_ids": [foe2], "cell": [cell.x, cell.y]})
	_run(w, 60)
	check_eq(H.holder(w, int(hs[0])), 1, "the other side can take an empty house")


func test_destroyed_house_stays_rubble() -> void:
	var w := _town()
	var hs := _house(w, 1)
	var cell: Vector2i = hs[1]
	var a := w.spawn_unit("rifleman", 0, _beside(w, cell))
	w.submit({"type": "occupy12", "issuer": 0, "unit_ids": [a], "cell": [cell.x, cell.y]})
	_run(w, 60)
	var bld = H.building_of(w, int(hs[0]))
	check(bld != null, "held")
	if bld == null:
		return
	w.destroy(int(bld.id), "test", 1)
	_run(w, 3)
	check(H.ruined(w, int(hs[0])), "a house destroyed while held is rubble")
	check(w.entities.has(a) and not w.entities[a].has("garrisoned_in"), "the soldier inside is thrown out, alive")
	w.submit({"type": "occupy12", "issuer": 0, "unit_ids": [a], "cell": [cell.x, cell.y]})
	_run(w, 40)
	check(H.building_of(w, int(hs[0])) == null, "rubble cannot be entered again")
