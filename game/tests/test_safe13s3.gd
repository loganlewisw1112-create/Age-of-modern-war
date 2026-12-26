extends "res://tests/test_base.gd"
## G13 slice 3 SAFE-S3: a save in the middle of anything runs on as the match itself does; old saves load.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const SaveSystem = preload("res://sim/save_system.gd")

const ON := {"network13": true, "civil13": true, "land": true, "practice13": true, "practice13_s3": true}


## [world, civil bunker, neighbour]
func _made(extra: Dictionary = {}) -> Array:
	var w := make_world(ON.merged(extra, true))
	w.step()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	w.sys_state.food12.sides[0].food = 100000
	w.factions[0].credits = 100000
	return [w, w.entities[ids[1]], w.entities[ids[0]]]


func _same_after_load(w: SimWorld, id: int, name: String) -> void:
	var rec: Dictionary = w.sys_state.people13[id]
	var who: int = rec.cohorts[rec.cohorts.keys()[0]][0]
	var before := People13.resident(w, 0, id, who)
	var path := "user://safe13s3-%s.sav" % name
	check_eq(SaveSystem.save(w, path), "", name + ": save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check_eq(loaded.state_hash(), w.state_hash(), name + ": equal after load")
	check_eq(People13.resident(loaded, 0, id, who), before, name + ": the same person")
	w.run_ticks(3000)
	loaded.run_ticks(3000)
	check_eq(loaded.state_hash(), w.state_hash(), name + ": equal 3000 ticks on")


func test_mid_shortage_with_a_policy_and_a_floor_switched_off() -> void:
	var m := _made({"practice13_s3_cut": true})
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "gov13_set", "scope": "bunker", "bunker_id": id, "policy": "shifts", "value": "long"})), "", "policy")
	var floor_id := -1
	for floor in b.understrike_floors:
		if Life13.floor_type(floor) == "water_plant":
			floor_id = int(floor.id)
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "understrike_toggle_utility", "building_id": id, "floor_id": floor_id})), "", "off")
	Life13.book(w, 0, "used", "water", Stock13.take(w, b, "water", 1000000))
	w.run_ticks(1000)
	check(w.sys_state.has("supply13") and not w.sys_state.supply13.open.is_empty(), "mid-shortage")
	check(int(w.sys_state.people13[id].health) < 100, "health is falling")
	_same_after_load(w, id, "shortage")


func test_mid_evacuation() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var id := int(m[1].id)
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "evac13_start", "from": id, "to": m[2].id, "count": "all"})), "", "ordered")
	w.run_ticks(C3.EVAC_TICKS + 30)
	var job: Dictionary = w.sys_state.get("evac13", {}).get(id, {})
	check(int(job.get("moved", 0)) > 0 and int(job.get("left", 0)) > 0, "half way: %s" % str(job))
	_same_after_load(w, id, "evac")


func test_mid_carrier_trip_with_water() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var other: Dictionary = m[2]
	Life13.book(w, 0, "made", "water", 600)
	Stock13._add(Stock13._rec(w, b), "stock", "water", 600)
	Life13.book(w, 0, "used", "water", Stock13.take(w, other, "water", 100000))
	do_cmd(w, 0, {"type": "network13_ship", "building_id": b.id, "to_bunker": other.id, "key": "water", "pallets": 1})
	var on_the_way := false
	for i in 6000:
		w.step()
		for s in w.sys_state.network13.get("shipments", {}).values():
			on_the_way = on_the_way or (int(s.get("goods", {}).get("water", 0)) > 0 and String(s.get("state", "")) != "loading")
		if on_the_way:
			break
	check(on_the_way, "a carrier is on the way with water")
	_same_after_load(w, int(b.id), "carrier")


func test_saves_from_before_slice_3_load() -> void:
	for file in ["g12_save13.sav", "s1_save13.sav", "s2_save13.sav"]:
		var w: SimWorld = SaveSystem.load("res://tests/fixtures/" + file)
		check(w != null, file + " loads")
		if w == null:
			continue
		check(not w.sys_state.has("people13") and not w.sys_state.has("life13"), file + ": no slice 3 state")
		w.run_ticks(600)
		check(not w.sys_state.has("people13"), file + ": none appears")
