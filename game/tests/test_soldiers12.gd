extends "res://tests/test_base.gd"
## G12 slice 7a: named soldiers and careers (sim/systems/soldiers12.gd, match config key `careers`).

const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const RealismInfo = preload("res://presentation/ui6/realism_info.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_soldiers12.sav"


func _match(on: bool) -> SimWorld:
	var c := SimWorld.default_config()
	if on:
		c.careers = true
	return SimWorld.new_match(c)


## Six of ours against two of theirs, away from both bases. Returns our ids.
func _fight(w: SimWorld) -> Array:
	var mid := Vector2(w.map.w, w.map.h) * 0.5
	var ours: Array = []
	for i in 6:
		ours.append(w.spawn_unit("rifleman", 0, mid + Vector2(-3, i - 2.5)))
	for i in 2:
		w.spawn_unit("rifleman", 1, mid + Vector2(3, i * 2 - 1))
	return ours


func _run_until_kill(w: SimWorld) -> void:
	for i in 2400:
		w.step()
		if not (w.sys_state.get("soldiers12", {}) as Dictionary).get("car", {}).is_empty():
			var any := false
			for c in w.sys_state.soldiers12.car.values():
				any = any or int(c[0]) > 0
			if any:
				return


func test_a_match_without_the_key_keeps_no_record() -> void:
	var w := _match(false)
	_fight(w)
	for i in 600:
		w.step()
	check(not w.sys_state.has("soldiers12"), "no career record without careers: true")
	for e in w.entities.values():
		if Soldiers12.is_soldier(e):
			check(Soldiers12.career(w, e).is_empty(), "and no name is shown")
			break
	var c := SimWorld.default_config()
	c.careers = "yes"
	check(SimWorld.validate_config(c).contains("careers"), "a careers value that is not true or false is a config error")


func test_names_are_stable_and_varied() -> void:
	var w := _match(true)
	var ids := _fight(w)
	var names := {}
	for id in ids:
		var car := Soldiers12.career(w, w.entities[id])
		check(String(car.name).begins_with("Pvt "), "a new soldier is a private (%s)" % String(car.name))
		check_eq(Soldiers12.career(w, w.entities[id]).name, car.name, "the name does not change between reads")
		names[String(car.full_name)] = true
	check(names.size() >= 5, "six soldiers have at least five different names (%d)" % names.size())
	var c2 := SimWorld.default_config()
	c2.careers = true
	c2.seed = int(c2.get("seed", 1)) + 1
	var w2 := SimWorld.new_match(c2)
	check(Soldiers12.full_name(w2, int(ids[0])) != Soldiers12.full_name(w, int(ids[0])) or Soldiers12.full_name(w2, int(ids[1])) != Soldiers12.full_name(w, int(ids[1])),
		"another seed gives other names")


func test_only_human_foot_soldiers_are_named() -> void:
	var w := _match(true)
	check(Soldiers12.is_soldier_def("rifleman"), "a rifleman is a soldier")
	var machine := "m_tracked"
	var vehicle := "a_mb_delver"
	for id in [machine, vehicle]:
		if not Content.unit(id).is_empty():
			check(not Soldiers12.is_soldier_def(id), "%s is not a named soldier" % id)


func test_kills_are_counted_and_shown() -> void:
	var w := _match(true)
	_fight(w)
	_run_until_kill(w)
	var roll := Soldiers12.roll(w, 0)
	if not check(not roll.is_empty(), "a soldier is on the roll after a kill"):
		return
	var top: Dictionary = roll[0]
	check(int(top.kills) >= 1, "with at least one kill (%d)" % int(top.kills))
	var lines := RealismInfo.lines(w, w.entities[int(top.id)])
	check(not lines.is_empty() and String(lines[0]).contains(String(top.name)) and String(lines[0]).contains("kill"),
		"the inspector leads with the name and kills (%s)" % (String(lines[0]) if not lines.is_empty() else "-"))


func test_a_notable_soldier_who_dies_goes_on_the_fallen_roll() -> void:
	var w := _match(true)
	var ids := _fight(w)
	w.step()
	var uid := int(ids[0])
	w.sys_state["soldiers12"] = {"car": {uid: [5, 1, 2]}, "fallen": []}
	var nm := Soldiers12.name_for(w, uid, 2)
	var plain := int(ids[1])
	w.emit("Damage", {"shooter": -1, "target": uid, "amount": 1.0})
	w.destroy(uid, "test")
	w.destroy(plain, "test")
	Soldiers12.on_tick(w)
	var f := Soldiers12.fallen(w, 0)
	if not check_eq(f.size(), 1, "one notable soldier on the fallen roll, the plain private is not listed"):
		return
	check_eq(String(f[0].name), nm, "under the name and rank they held")
	check_eq(int(f[0].kills), 5, "with their kills")
	check(not w.sys_state.soldiers12.car.has(uid), "and off the living record")


func test_save_and_load_keep_careers() -> void:
	var w := _match(true)
	_fight(w)
	_run_until_kill(w)
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	if not check(w2 != null, "loaded"):
		return
	check_eq(w2.state_hash(), w.state_hash(), "the loaded match is the same")
	var a := Soldiers12.roll(w, 0)
	var b := Soldiers12.roll(w2, 0)
	check_eq(str(b), str(a), "the roll reads the same after loading")
