extends "res://tests/rail13_base.gd"
## G13 slice 4: the faction rule for rail, stations, hubs, trains and freight lifts (Modern Human only), by every way of test_fct13s2.

const SaveSystem = preload("res://sim/save_system.gd")
const HUMAN_A := "human_a"
const MODERN_ONLY := "Only Modern Human bunkers can do this."
const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const SLICE4 := ["rail13_lay", "rail13_hub", "rail13_train", "rail13_order", "rail13_lift", "command13_set", "command13_force", "borer13_repair", "borer13_mode"]


func _others() -> Array:
	Content.load_all()
	var out: Array = Content.faction_ids().filter(func(id): return String(id) != HUMAN_A and not String(id).begins_with("_"))
	out.sort()
	return out


func _railway(extra := {}) -> Dictionary:
	var w := _world(extra)
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 20, false)
	_station(w, bs[0])
	bs[0].understrike_floors.append(Understrike._new_floor(w, bs[0], 4, Understrike.rock_at(w, bs[0].cell, 4)))
	SimWorld.Network13.Command13.build_now(w, bs[0])
	var borer := _park(w, bs[0], "a_mb_delver", 0)
	borer.parts13 = {"n": 0, "lost": {"cutter": 60000}}
	return {"w": w, "a": bs[0], "b": bs[1], "link": lid, "train": _train(w, bs[0], FREIGHT), "tank": _park(w, bs[0], "mbt"), "borer": borer}


func _orders(r: Dictionary, fid: int) -> Dictionary:
	var a: Dictionary = r.a
	return {
		"rail13_lay": {"type": "rail13_lay", "issuer": fid, "bunker_id": int(a.id), "link_id": int(r.link)},
		"rail13_hub": {"type": "rail13_hub", "issuer": fid, "bunker_id": int(a.id), "floor_id": int(a.understrike_floors[3].id)},
		"rail13_train": {"type": "rail13_train", "issuer": fid, "bunker_id": int(a.id), "train": FREIGHT},
		"rail13_order": {"type": "rail13_order", "issuer": fid, "train_id": int(r.train.id), "order": "hold"},
		"rail13_lift": {"type": "rail13_lift", "issuer": fid, "bunker_id": int(a.id), "vehicle_ids": [int(r.tank.id)], "to": "surface"},
		"command13_set": {"type": "command13_set", "issuer": fid, "bunker_id": int(a.id), "order": "auto", "on": true},
		"command13_force": {"type": "command13_force", "issuer": fid, "bunker_id": int(a.id), "bunker_unit_ids": [int(r.tank.id)], "on": true},
		"borer13_repair": {"type": "borer13_repair", "issuer": fid, "vehicle_id": int(r.borer.id), "part": "cutter"},
		"borer13_mode": {"type": "borer13_mode", "issuer": fid, "vehicle_id": int(r.borer.id), "mode": "quiet"},
		"understrike_plan": {"type": "understrike_plan", "issuer": fid, "building_id": int(r.b.id), "floor_id": int(r.b.understrike_floors[0].id), "kind": "wing", "template": "station", "x": -6, "y": 3},
	}


func test_the_order_list_is_complete() -> void:
	var registered: Array = SimWorld.COMMANDS.keys().filter(func(t): return ["rail13_", "command13_", "borer13_"].any(func(p): return String(t).begins_with(p)))
	registered.sort()
	var listed := SLICE4.duplicate()
	listed.sort()
	check_eq(registered, listed, "every slice 4 order is judged here")


func test_rule1_other_factions_are_refused() -> void:
	var mine := _railway()
	var valid := _orders(mine, 0)
	for t in valid:
		if t != "rail13_train":   # this station has its train
			check_eq(mine.w.preview_command(valid[t]), "", "%s: valid for Modern Human" % t)
	for id in _others():
		var r := _railway()
		r.w.factions[0].faction_def = id
		var orders := _orders(r, 0)
		for t in orders:
			check_eq(r.w.preview_command(orders[t]), MODERN_ONLY, "%s: %s" % [id, t])
			r.w.submit(orders[t])
		r.w.step()
		check(r.w.events.filter(func(ev): return ["Rail13", "Command13", "Borer13"].any(func(p): return String(ev.type).begins_with(p))).is_empty(), "%s: nothing began" % id)


func test_rule2_a_captured_bunker_works_for_nobody_else() -> void:
	for id in _others() + [HUMAN_A]:
		var r := _railway()
		r.w.factions[1].faction_def = id
		r.w.factions[1].stage = 10
		r.a.owner = 1
		var orders := _orders(r, 1)
		for t in SLICE4:
			var why: String = r.w.preview_command(orders[t])
			check(why != "" and (why == MODERN_ONLY or id == HUMAN_A), "%s holding the bunker: %s (%s)" % [id, t, why])
		_run(r.w, 60)
		check_eq(int(r.train.owner), 0, "%s: the train stays its owner's" % id)
		check_eq(String(r.train.state), "idle", "%s: and stands still" % id)
	_books_ok()


func test_rule3_no_other_side_builds_or_registers() -> void:
	for id in _others():
		var w := _world()
		var e: Dictionary = _bunkers(w, 1)[0]
		w.factions[0].faction_def = id
		Rail13.on_station_built(w, e, e.understrike_floors[0], {"id": 1, "template": "station"})
		check(w.sys_state.rail13.stations.is_empty(), "%s: no station record" % id)
		e.understrike_floors[2].room = {"id": 5, "type": "hub", "remaining_ticks": 0}
		w.run_ticks(41)
		check(w.sys_state.rail13.hubs.is_empty(), "%s: no hub record" % id)
		check_eq(Rail13.page(w, 0), {}, "%s: no Rail page" % id)
		SimWorld.Network13.Command13.build_now(w, e)
		check(not w.sys_state.has("command13") and SimWorld.Garrison.cap_of(e) == 4, "%s: no command post" % id)


func test_rule5_editor_options_and_difficulty_change_nothing() -> void:
	Content.load_all()
	for difficulty in Content.rules().ai_difficulties.keys():
		for instant in [false, true]:
			var r := _railway({"instant_build": instant, "ai_difficulty": difficulty})
			for id in _others():
				r.w.factions[0].faction_def = id
				var orders := _orders(r, 0)
				for t in orders:
					check_eq(r.w.preview_command(orders[t]), MODERN_ONLY, "%s, instant %s, %s: %s" % [id, instant, difficulty, t])


func test_rule6_an_old_save_with_the_flag_added_gains_no_state() -> void:
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if check(w != null, "the G12 fixture loads"):
		w.cfg["network13"] = true
		w.cfg["rail13"] = true
		w.run_ticks(100)
		check(not w.sys_state.has("rail13") and not w.sys_state.has("command13"), "no rail state and no command post appears")


func test_rule7_the_ai_never_issues_them() -> void:
	for path in DirAccess.get_files_at("res://sim/ai"):
		check(not FileAccess.get_file_as_string("res://sim/ai/" + path).contains("rail13") and not FileAccess.get_file_as_string("res://sim/ai/" + path).contains("command13") \
			and not FileAccess.get_file_as_string("res://sim/ai/" + path).contains("borer13"), "%s names no slice 4 order" % path)
	for path in DirAccess.get_files_at("res://sim/systems"):
		if path.contains("ai") and path.ends_with(".gd") and not path.contains("rail") and not path.contains("train"):
			check(not FileAccess.get_file_as_string("res://sim/systems/" + path).contains("rail13") and not FileAccess.get_file_as_string("res://sim/systems/" + path).contains("command13") \
				and not FileAccess.get_file_as_string("res://sim/systems/" + path).contains("borer13"), "%s names no slice 4 order" % path)
