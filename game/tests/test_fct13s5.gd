extends "res://tests/air13d_base.gd"
## G13 slice 5: the faction rule for the whole air wing (Modern Human only): every order and every building, by every way of test_fct13s4.

const MapIO = preload("res://sim/map_io.gd")
const MODERN_ONLY := "Only Modern Human bunkers can do this."
const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const HUMAN_A := "human_a"
const SERAPH := 2
const HOSPITAL := 8
## Every air wing order (SimWorld.COMMANDS air_*): the arguments it takes here. [on what, arguments, valid as it stands for Modern Human]
##   on: "bunker" | a floor index | "craft" (the Gryphon) | "medic" (the Seraph)
const ORDERS := {
	"air_tube": ["bunker", {"floor_id": "5"}, false], "air_pad": ["bunker", {}, false], "air_floor": ["bunker", {"floor_id": "8", "floor_type": "air_hospital"}, false], "air_cancel": ["bunker", {}, false],
	"air_portal": ["bunker", {"mode": "shut"}, true], "air_guns": ["bunker", {"mode": "hold"}, true], "air_repair": ["bunker", {"part": "tube"}, false],
	"air_build": [4, {"count": 1}, true], "air_unbuild": [4, {}, false], "air_keep": [4, {"keep": 2}, true], "air_hangar": [2, {}, true], "air_auto": [4, {"on": false}, true],
	"air_mission": ["craft", {"kind": "move"}, true], "air_home": ["craft", {}, false], "air_ready": ["craft", {"level": "alert"}, true], "air_turn": ["craft", {"turn": "short"}, false],
	"air_rebase": ["craft", {"floor_id": "4"}, false], "air_setup": ["craft", {"setup": "troops"}, false], "air_load": ["craft", {"troop_ids": [1]}, false], "air_unload": ["craft", {}, false],
	"air_fire": ["craft", {"target_id": 1}, false], "air_pack": ["craft", {"pack": "cluster"}, false], "air_squad": ["craft", {"troop_ids": [1]}, false],
	"air_ramp": [3, {}, false], "air_scramble": [3, {}, true], "air_rule": [3, {"rule": "all"}, false],
	"air_lift": ["bunker", {"lift": "ammo", "on": false}, false], "air_first": ["bunker", {"floor_id": "4"}, false], "air_shelf": ["bunker", {"amount": 100}, true],
	"air_drone_build": [6, {"drone": "harpy", "count": 1}, true], "air_drone_keep": [6, {"drone": "harpy", "keep": 10}, true], "air_drone_launch": [6, {"drone": "harpy", "count": 1}, false],
	"air_drone_cancel": [6, {}, false], "air_drone_home": [6, {}, false], "air_drone_auto": [6, {"drone": "harpy", "on": false}, true], "air_drone_nose": [6, {"drone": "harpy", "nose": "x"}, false],
	"air_medlift": ["bunker", {"on": false}, true], "air_medstock": ["bunker", {"amount": 80}, true], "air_mass": ["bunker", {"on": true}, true],
	"air_drone_mix": [6, {"drone": "harpy", "count": 1}, true], "air_fuel": ["bunker", {"amount": 100}, true], "air_bank": ["bunker", {"on": true}, true],
	"air_blood": ["bunker", {"amount": 30}, true], "air_quarantine": ["bunker", {"on": false}, true],
}


func _others() -> Array:
	Content.load_all()
	var out: Array = Content.faction_ids().filter(func(id): return String(id) != HUMAN_A and not String(id).begins_with("_"))
	out.sort()
	return out


func _wing(overrides := {}) -> Dictionary:
	var w := _air_world(overrides)
	var e := _full(w, ["air_basilisk", "air_furies", "air_stores"])
	_dig(w, e, 9)
	AirTube13.build_floor_now(w, e, e.understrike_floors[SERAPH], "air_seraph")
	AirTube13.build_floor_now(w, e, e.understrike_floors[HOSPITAL], "air_hospital")
	AirWing13._sync(w)
	Basilisk13.ramp_now(w, _floor_id(e, SERAPH))
	Hospital13.fill_now(w, int(e.id))
	return {"w": w, "e": e, "craft": _craft(w, e, G), "medic": _craft(w, e, SERAPH), "hawk": _craft(w, e, B)}


func _orders(r: Dictionary, fid: int) -> Dictionary:
	var out := {}
	for t in ORDERS:
		var row: Array = ORDERS[t]
		var cmd := {"type": t, "issuer": fid}
		if row[0] is String and row[0] != "bunker":
			cmd.craft_ids = [int(r[row[0]].id)]
			cmd.target = _spot(r.w, r.e, 12)
		else:
			cmd.building_id = int(r.e.id)
			if row[0] is int:
				cmd.floor_id = _floor_id(r.e, row[0])
		for key in row[1]:
			cmd[key] = _floor_id(r.e, int(row[1][key])) if key == "floor_id" else row[1][key]
		out[t] = cmd
	return out


func test_the_order_list_is_complete() -> void:
	var registered: Array = SimWorld.COMMANDS.keys().filter(func(t): return String(t).begins_with("air_") and SimWorld.COMMANDS[t] in [AirTube13, AirWing13, Basilisk13, Furies13, Stores13, Hospital13])
	registered.sort()
	var listed: Array = ORDERS.keys()
	listed.sort()
	check_eq(registered, listed, "every slice 5 order is judged here")


func test_rule1_other_factions_are_refused() -> void:
	var mine := _wing()
	var valid := _orders(mine, 0)
	for t in valid:
		var why: String = mine.w.preview_command(valid[t])
		check(why != MODERN_ONLY, "%s: not refused for its faction (%s)" % [t, why])
		if ORDERS[t][2]:
			check_eq(why, "", "%s: valid for Modern Human" % t)
	for id in _others():
		var r := _wing()
		r.w.factions[0].faction_def = id
		var before: String = str(r.w.sys_state[AirWing13.KEY].floors.values().map(func(f): return [f.line, f.keep, f.halls, f.auto]))
		var orders := _orders(r, 0)
		for t in orders:
			check_eq(r.w.preview_command(orders[t]), MODERN_ONLY, "%s: %s" % [id, t])
			r.w.submit(orders[t])
		r.w.step()
		check_eq(r.w.events.filter(func(ev): return ev.type == "CommandRejected").size(), orders.size(), "%s: each one refused when sent" % id)
		check_eq(str(r.w.sys_state[AirWing13.KEY].floors.values().map(func(f): return [f.line, f.keep, f.halls, f.auto])), before, "%s: nothing began" % id)


func test_rule2_a_captured_bunker_works_for_nobody_else() -> void:
	for id in _others() + [HUMAN_A]:
		var r := _wing()
		r.w.factions[1].faction_def = id
		r.w.factions[1].stage = 10
		r.w.factions[1].research.done.append_array(AirWing13.projects(r.w, 0))
		r.e.owner = 1
		var orders := _orders(r, 1)
		for t in orders:
			var why: String = r.w.preview_command(orders[t])
			check(why != "" and (why == MODERN_ONLY or id == HUMAN_A), "%s holding the bunker: %s (%s)" % [id, t, why])
		orders = _orders(r, 0)
		for t in orders:
			if ORDERS[t][2] and ORDERS[t][0] is not String or t.begins_with("air_med"):
				check(r.w.preview_command(orders[t]) != "", "%s holding it: nothing for the old owner either: %s" % [id, t])
		_go(r.w, 60)
		check(int(r.craft.owner) == 0 and r.craft.state == "stowed", "%s: the aircraft stay their owner's and stand still" % id)


func test_rule3_no_other_side_builds_or_registers() -> void:
	for id in _others():
		var w := _air_world()
		var e: Dictionary = _bunkers(w, 1)[0]
		w.factions[0].faction_def = id
		_dig(w, e, 6)
		for type in C5.FLOORS:
			check_eq(w.preview_command(_air(e, "air_floor", {"floor_id": _floor_id(e, 4), "floor_type": type})), MODERN_ONLY, "%s: %s" % [id, type])
		for def in [C5.CRADLE, C5.RAMP] + C5.buildings().keys():
			check(w.preview_command({"type": "build", "issuer": 0, "def": def, "building": def, "cell": w.cell_of(_spot(w, e, 12)), "unit_ids": []}) != "", "%s: %s is no building of theirs" % [id, def])
		for unit in C5.units():
			check(w.preview_command({"type": "train", "issuer": 0, "building_id": int(e.id), "def": unit, "unit": unit}) != "", "%s: %s is not trained" % [id, unit])


func test_rule5_editor_options_and_difficulty_change_nothing() -> void:
	Content.load_all()
	for difficulty in Content.rules().ai_difficulties.keys():
		for instant in [false, true]:
			var r := _wing({"instant_build": instant, "ai_difficulty": difficulty})
			for id in _others():
				r.w.factions[0].faction_def = id
				var orders := _orders(r, 0)
				for t in orders:
					check_eq(r.w.preview_command(orders[t]), MODERN_ONLY, "%s, instant %s, %s: %s" % [id, instant, difficulty, t])


## The editor's list offers nothing of the wing. A map written by hand can still name every aircraft, drone and building of it: put down by the editor's own tab
## under that name for every side and set into a match as the editor does it, they are nobody's ambulance, transport, gunship or way out of the ground.
func test_rule5_placed_with_the_editor_they_serve_nobody() -> void:
	var ed = load("res://presentation/editor/editor_scene.gd").new()
	ed._ready()
	ed.select_tab("units")
	var ut = ed.tab_panel("units")
	ut.set_player(0)
	ut.fac_filter = Content.faction_ids().size() + 1   # all factions
	ut.free_place = true
	ut.fill_palette()
	ut.set_mode("place")
	check(ut.pick("rifleman"), "the list is filled")
	var defs: Array = C5.units().keys() + C5.buildings().keys()
	for i in defs.size():
		check(not ut.pick(defs[i]), "%s is not offered by the editor" % defs[i])
		ut.pick_kind = "building" if C5.buildings().has(defs[i]) else "unit"
		ut.pick_def = defs[i]
		ed.view.scripted_stroke([Vector2i(4 + 6 * (i % 6), 4 + 6 * (i / 6))])
	var placed: Array = ut.ents().duplicate(true)
	ed.free()
	check_eq(placed.map(func(p): return String(p.def)), defs, "all placed")
	for id in [HUMAN_A] + _others():
		var w := _air_world()
		w.factions[0].faction_def = id
		var mine := {}
		for ent in placed:
			ent.owner_slot = 0
			var n := MapIO.place_one(w, ent, 0)
			if check(n >= 0, "%s: %s stands in the match" % [id, ent.def]):
				mine[n] = String(ent.def)
		check(not Medical.has_medical(w, 0), "%s: a Seraph without a hangar is no medical unit" % id)
		w.spawn_building("a_hospital", 0, Vector2i(40, 40), true)
		var hurt := _hurt(w, Vector2(12, 20), 3)
		var man := w.spawn_unit("rifleman", 0, Vector2(14, 20))
		for n in mine:
			if w.entities[n].kind == "unit":
				var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(w.entities[n].pos) + Vector2(2, 2))]
				foe.hp = 1000000.0
				foe.max_hp = 1000000.0
				w.entities[n].hp = 1000000.0
				w.entities[n].max_hp = 1000000.0
				check(w.preview_command({"type": "set_auto_evac", "issuer": 0, "unit_id": n, "on": true}) != "", "%s: %s is sent for no wounded" % [id, mine[n]])
				check(w.preview_command({"type": "load", "issuer": 0, "carrier": n, "unit_ids": [man]}) != "", "%s: %s takes nobody aboard" % [id, mine[n]])
				check(w.preview_command({"type": "evacuate_casualty", "issuer": 0, "unit_id": n, "target": hurt[0]}) != "", "%s: %s evacuates nobody" % [id, mine[n]])
				if bool(Content.unit(mine[n]).get("wing13", false)):
					check(w.preview_command({"type": "air_mission", "issuer": 0, "craft_ids": [n], "kind": "move", "target": Vector2(20, 20)}) != "", "%s: %s flies no mission" % [id, mine[n]])
		for i in 300:
			w.run_ticks(1)
			for ev in w.events:
				check(not (ev.type == "ShotFired" and mine.has(int(ev.shooter))), "%s: %s fires" % [id, mine.get(int(ev.get("shooter", -1)), "")])
				check(ev.type != "WoundedPickedUp", "%s: somebody was picked up" % id)
		for key in [AirTube13.KEY, AirWing13.KEY, Basilisk13.KEY]:
			var S: Dictionary = w.sys_state.get(key, {})
			for part in ["tubes", "crafts", "floors", "ramps", "cradles"]:
				check_eq((S.get(part, {}) as Dictionary).size(), 0, "%s: no %s come of it" % [id, part])


func test_rule6_an_old_save_with_the_flag_added_gains_no_state() -> void:
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if check(w != null, "the G12 fixture loads"):
		w.cfg["network13"] = true
		w.cfg["airwing13"] = true
		w.run_ticks(100)
		for key in [AirTube13.KEY, AirWing13.KEY, Basilisk13.KEY, Stores13.KEY, Furies13.KEY, Hospital13.KEY]:
			check(not w.sys_state.has(key), "no %s appears" % key)
		for t in ORDERS:
			check(w.preview_command({"type": t, "issuer": 0, "building_id": 1, "floor_id": 1, "craft_ids": [1]}) != "", "%s is refused there" % t)


func test_rule7_the_ai_never_issues_them() -> void:
	var paths: Array = []
	for path in DirAccess.get_files_at("res://sim/ai"):
		paths.append("res://sim/ai/" + path)
	for path in DirAccess.get_files_at("res://sim/systems"):
		if path.contains("ai") and path.ends_with(".gd") and not path.begins_with("air") and not path.contains("raid"):
			paths.append("res://sim/systems/" + path)
	for path in paths:
		var text := FileAccess.get_file_as_string(path)
		for t in ORDERS:
			check(not text.contains("\"type\": \"%s\"" % t), "%s sends no %s" % [path, t])
