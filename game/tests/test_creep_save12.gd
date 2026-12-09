extends "res://tests/test_base.gd"
## G12 close-out: a save taken at any tick loads to the same creep and fissure future.
## Creep keeps using one table of its sources (Machine buildings, seeds) for a whole 20-tick stripe cycle, so a Machine
## building that rises or dies mid-cycle only counts from the next cycle. That table used to live in the runtime cache
## only: a match loaded mid-cycle built a newer table and its creep (and the fissure ages fed by it) drifted from the
## uninterrupted match. The table is now part of the saved creep state.

const Creep = preload("res://sim/systems/creep.gd")
const Movement = preload("res://sim/systems/movement.gd")
const HotState = preload("res://sim/hot_state.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const H := 0   # human side
const M := 1   # machine side


## Human A (fid 0) vs Machine (fid 1), both inert; whole map GRASS, no entities, creep on (as tests/test_creep7.gd).
func _setup() -> SimWorld:
	var w := make_world({"victory": "endless", "sides": [
		{"faction": "human_a", "stage": 8, "credits": 5000, "ai": false, "name": "H", "team": 0},
		{"faction": "machine", "stage": 8, "credits": 5000, "ai": false, "name": "M", "team": 1}]})
	w.ai_state = {}
	var t: PackedByteArray = w.map.terrain
	t.fill(Terrain.GRASS)
	w.map.terrain = t
	w.map.erase("burnt")
	for id in w.entities.keys():
		w.entities.erase(id)
	w.cache.clear()
	if w.hot != null:
		HotState.sync(w)
	Movement.rebuild_nav(w)
	Creep.enable(w)
	return w


## Through a real save file body and back, as the game does it.
func _save_load(w: SimWorld) -> SimWorld:
	var dec: Dictionary = SaveSystem.decode_bytes(SaveSystem.encode_dict(w.to_dict()))
	return SimWorld.from_dict(dec.dict)


## Steps until the creep stripe phase (tick % stripe_ticks) is ph.
func _to_phase(w: SimWorld, ph: int) -> void:
	var S := int(Creep.RC().get("stripe_ticks", 20))
	w.step()
	while w.tick % S != ph:
		w.step()


## A tile in column x whose creep row is visited at stripe phase ph (the test map is 96 x 96 tiles: 24 creep rows).
func _tile_for_phase(w: SimWorld, ph: int, x: int) -> Vector2i:
	return Vector2i(x, ph * int(Creep.st(w).cs))


func _both(a: SimWorld, b: SimWorld, n: int) -> void:
	for i in n:
		a.step()
		b.step()


func test_save_after_a_machine_building_rises_mid_cycle() -> void:
	var a := _setup()
	a.spawn_building("m_hive_node", M, _tile_for_phase(a, 4, 20), true)
	for i in 100:
		a.step()
	_to_phase(a, 3)
	# a second source, far from the first creep, on a row the stripe reaches later in this same cycle
	var c2 := _tile_for_phase(a, 10, 76)
	a.spawn_building("m_hive_node", M, c2, true)
	var b := _save_load(a)
	check_eq(b.state_hash(), a.state_hash(), "the loaded match starts from the same hash")
	_both(a, b, 10)
	check_eq(Creep.at(b, c2), Creep.at(a, c2), "creep under the new building is the same 10 ticks after the load")
	check_eq(b.state_hash(), a.state_hash(), "same hash 10 ticks after a mid-cycle save")
	_both(a, b, 400)
	check(Creep.on_creep(a, c2), "the new building did become a creep source")
	check_eq(b.state_hash(), a.state_hash(), "same hash 410 ticks after a mid-cycle save")


func test_save_after_a_machine_building_dies_mid_cycle() -> void:
	var a := _setup()
	var c1 := _tile_for_phase(a, 10, 20)
	var id := a.spawn_building("m_hive_node", M, c1, true)
	a.spawn_building("m_hive_node", M, _tile_for_phase(a, 4, 76), true)
	for i in 300:
		a.step()
	_to_phase(a, 3)
	a.destroy(id, "test", H)
	var b := _save_load(a)
	_both(a, b, 10)
	check_eq(Creep.at(b, c1), Creep.at(a, c1), "creep where the building stood is the same 10 ticks after the load")
	check_eq(b.state_hash(), a.state_hash(), "same hash 10 ticks after a mid-cycle save")
	_both(a, b, 400)
	check_eq(b.state_hash(), a.state_hash(), "same hash 410 ticks after a mid-cycle save")


func test_save_at_every_tick_of_a_cycle() -> void:
	var a := _setup()
	a.spawn_building("m_hive_node", M, _tile_for_phase(a, 4, 20), true)
	for i in 100:
		a.step()
	_to_phase(a, 2)
	# a second source rises mid-cycle; then one save after every tick until the cycle has come round again
	a.spawn_building("m_hive_node", M, _tile_for_phase(a, 12, 76), true)
	var S := int(Creep.RC().get("stripe_ticks", 20))
	var saves := []
	for i in S:
		saves.append(_save_load(a))
		a.step()
	for i in 200:
		a.step()
	var bad := []
	for i in saves.size():
		var b: SimWorld = saves[i]
		while b.tick < a.tick:
			b.step()
		if b.state_hash() != a.state_hash():
			bad.append(i)
	check_eq(bad, [], "a save at each tick of one stripe cycle loads to the same final hash")


func test_older_save_without_the_table_still_loads() -> void:
	var a := _setup()
	a.spawn_building("m_hive_node", M, _tile_for_phase(a, 4, 20), true)
	for i in 105:
		a.step()
	var d: Dictionary = a.to_dict().duplicate(true)
	d.sys_state.creep.erase("src")   # a save written before the table was kept
	var b := SimWorld.from_dict(d)
	for i in 100:
		b.step()
	check(b.sys_state.creep.has("src") and Creep.coverage(b) > 0.0, "an older save loads and creep carries on")
