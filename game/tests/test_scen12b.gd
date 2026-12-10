extends "res://tests/test_base.gd"
## scen12b (G12 "Still not done", scenario writer):
## 1. Easy and Hard scale the map's own computer forces too when the map's units are in use (same rule and numbers
##    as the scenario's own placed forces), and the writer and the report say so.
## 2. The writer has a choice of who decides the end. "The scenario alone" (the default for a new scenario): no map
##    trigger and no headquarters rule ends the match; a side with nothing left loses by the scenario. "The map's
##    rules too": as before.

const W = preload("res://presentation/menu/scenario_writer12.gd")
const S = preload("res://sim/systems/scenario12.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const MapGen = preload("res://sim/map_gen.gd")
const MapIO = preload("res://sim/map_io.gd")
const Victory = preload("res://sim/systems/victory.gd")
const Menu = preload("res://presentation/menu/scenario_menu.gd")
const DIR := "user://test_scen12b"
const MAPS := "user://test_scen12b_maps"


func _clean() -> void:
	for d in [DIR, MAPS]:
		var g := ProjectSettings.globalize_path(d)
		if DirAccess.dir_exists_absolute(g):
			for f in DirAccess.get_files_at(g):
				DirAccess.remove_absolute(g.path_join(f))
			DirAccess.remove_absolute(g)


## A Map Editor map: 3 tagged riflemen of player 1; for player 2 a tagged signal mast ("depot"), 4 untagged militia
## and 2 untagged signal masts. triggers: extra trigger definitions.
func _map(triggers := []) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAPS))
	var mp := MAPS.path_join("scaled_ford.rtsmap")
	check_eq(MapGen.to_file(3, "river_crossing_s", mp), "", "a Map Editor map file is written")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mp))
	var players: Array = raw.players
	var s0 := MapIO._v2i(players[0].start)
	var s1 := MapIO._v2i(players[1].start)
	var mid := (s0 + s1) / 2
	var p1 := int(players[1].get("slot", 1))
	var ents := []
	for i in 3:
		ents.append({"kind": "unit", "def": "rifleman", "owner_slot": int(players[0].get("slot", 0)), "cell": [s0.x + 3 + i, s0.y + 3], "tag": "scouts"})
	ents.append({"kind": "building", "def": "b_signal_mast", "owner_slot": p1, "cell": [mid.x + 6, mid.y - 6], "tag": "depot"})
	for i in 4:
		ents.append({"kind": "unit", "def": "b_militia", "owner_slot": p1, "cell": [mid.x + 4 + i, mid.y - 3]})
	for i in 2:
		ents.append({"kind": "building", "def": "b_signal_mast", "owner_slot": p1, "cell": [mid.x - 6 + i * 4, mid.y + 6]})
	raw["entities"] = ents
	raw["triggers"] = triggers
	var f := FileAccess.open(mp, FileAccess.WRITE)
	f.store_string(JSON.stringify(raw, "", true))
	f.close()
	check(not MapIO.read(mp).has("error"), "the map reads back")
	return mp


func _writer(mp := ""):
	var w = W.new()
	w.dir = DIR
	w.maps_dir = MAPS
	w.build()
	w.new_scenario()
	w.set_title("Scaled ford")
	w.set_side(1, "faction", "human_b")
	w.add_objective("survive")
	w.set_objective(0, "secs", 600)
	if mp != "":
		check(w._browser.select_key(mp), "the Map page lists the Map Editor map")
		check_eq(w.set_map_rules(true), "", "the map's own units are on")
	return w


func _count(m: SimWorld, kind: String, owner: int, def: String) -> int:
	var n := 0
	for id in m.entities:
		var e: Dictionary = m.entities[id]
		if String(e.kind) == kind and int(e.owner) == owner and String(e.def) == def and String(e.get("tag", "")) == "":
			n += 1
	return n


func _match(d: Dictionary, preset: String) -> SimWorld:
	var cfg := Gen.config_for(d, int(d.get("seed", 1)), preset)
	check_eq(SimWorld.validate_config(cfg), "", "the %s config is valid" % preset)
	return SimWorld.new_match(cfg)


## Item 1: Normal keeps the map's 4 militia and 2 masts; Hard makes them 6 and 3, Easy 2 and 1 (max(1, round(n x
## military)), the numbers of the scenario's own forces). Tagged ones and the player's own map units are not scaled.
func test_difficulty_scales_the_maps_own_forces() -> void:
	_clean()
	var w = _writer(_map())
	var d: Dictionary = w.definition()
	check(String(w.map_rules_text()).contains("Easy and Hard scale the map's untagged units and buildings"), "the Map page says the difficulty scales the map's forces")
	w.set_map_rules(false)
	var base := _count(_match(w.definition(), "hard"), "unit", 1, "b_militia")   # the side's own start package
	var base_m := _count(_match(w.definition(), "hard"), "building", 1, "b_signal_mast")
	w.set_map_rules(true)
	d = w.definition()
	var want := {"normal": [base + 4, base_m + 2, 1.0], "hard": [base + 6, base_m + 3, 1.5], "easy": [base + 2, base_m + 1, 0.6]}
	for preset in ["normal", "hard", "easy"]:
		var m := _match(d, preset)
		if m == null:
			check(false, "the %s match starts" % preset)
			continue
		check_eq(_count(m, "unit", 1, "b_militia"), int(want[preset][0]), "%s: the map's militia" % preset)
		check_eq(_count(m, "building", 1, "b_signal_mast"), int(want[preset][1]), "%s: the map's untagged masts" % preset)
		check_eq((m.sys_state.scn12.tags.get("depot", []) as Array).size(), 1, "%s: the tagged depot is not scaled" % preset)
		check_eq((m.sys_state.scn12.tags.get("scouts", []) as Array).size(), 3, "%s: your own map riflemen are not scaled" % preset)
		var lines := "\n".join(S.report_lines(m, 0))
		if preset == "normal":
			check(not lines.contains("map's own computer forces"), "normal: no difficulty line in the report")
		else:
			check(lines.contains("map's own computer forces x%s" % str(want[preset][2])) and lines.contains("6 before"),
				"%s: the report says so: %s" % [preset, lines])
		for i in 40:
			m.step()
		check(_count(m, "unit", 1, "b_militia") == int(want[preset][0]), "%s: they are still there after 2 s" % preset)
	var m1 := _match(d, "hard")
	var m2 := _match(d, "hard")
	for i in 200:
		m1.step()
		m2.step()
	check_eq(m1.state_hash(), m2.state_hash(), "two hard matches give the same state hash")
	check(base <= 1 and base_m == 0, "with the map's units off, only the start package: %d militia, %d masts" % [base, base_m])
	w.free()
	_clean()


## Item 2: a new written scenario defaults to "the scenario alone"; the choice is on the Map page and survives saving.
func test_the_writer_has_the_choice() -> void:
	_clean()
	var w = _writer()
	check_eq(String(w.definition().get("ends_by", "")), "scenario", "a new scenario: the scenario alone decides")
	var o: OptionButton = w.find_child("WriterEndsBy", true, false)
	check(o != null and o.item_count == 2 and o.selected == 0, "the Map page shows the choice, the scenario alone picked")
	var l: Label = w.find_child("WriterEndsText", true, false)
	check(l != null and l.text.contains("No map trigger and no headquarters rule ends the match"), "and says what it means")
	w.set_ends_by("map")
	check(o.selected == 1 and l.text.contains("can end the match before the scenario decides"), "the map's rules too: %s" % l.text)
	check_eq(w.save(), "", "saved")
	var back := S.load_file(w.path)
	check(String(back.get("ends_by", "")) == "map" and S.hash_of(back) == S.hash_of(w.definition()), "the choice survives the round trip")
	var bad: Dictionary = w.definition()
	bad["ends_by"] = "nobody"
	check(S.validate(bad).has("Who decides the end must be 'scenario' or 'map'."), "an unknown choice is a problem")
	var c := S.copy_of(Gen.make(String(Gen.list()[0].id), 1), "copy", DIR)
	check_eq(String(c.get("ends_by", "")), "scenario", "a template copied to My scenarios decides its own end")
	check(not Gen.make(String(Gen.list()[0].id), 1).has("ends_by"), "the templates themselves are unchanged")
	w.free()
	_clean()


## Item 2: the headquarters rule. The enemy headquarters is destroyed at 1 s. The scenario alone: the match goes on and
## the scenario is not decided. The map's rules too: the match ends (hq_elimination) with no scenario result.
func test_the_headquarters_rule() -> void:
	_clean()
	for mode in ["scenario", "map"]:
		var w = _writer()
		w.set_ends_by(mode)
		var m := _match(w.definition(), "normal")
		w.free()
		for i in 20:
			m.step()
		for id in m.entities.keys():
			var e: Dictionary = m.entities[id]
			if int(e.owner) == 1 and String(e.kind) == "building" and bool(Content.building(String(e.def)).get("is_hq", false)):
				m.destroy(int(id), "test")
		for i in 200:
			m.step()
		var st: Dictionary = m.sys_state.scn12
		if mode == "scenario":
			check(not bool(m.match_state.ended) and String(st.result) == "", "the scenario alone: the match goes on (ended %s)" % str(m.match_state.ended))
			check_eq(String(m.cfg.victory), "endless", "the match has no win rule of its own")
			check(S.report_lines(m, 0).has(S.ends_text({"ends_by": "scenario"})), "the report says who decides")
		else:
			check(bool(m.match_state.ended) and String(st.result) == "", "the map's rules too: the HQ rule ended it, no scenario result")
			check("\n".join(S.report_lines(m, 0)).contains("before the scenario's objectives decided it"), "and the report says so")
	_clean()


## Item 2: with the scenario alone, a side with no units and no buildings left loses by the scenario (recorded).
func test_wiped_out_loses_by_the_scenario() -> void:
	_clean()
	var w = _writer()
	var m := _match(w.definition(), "normal")
	w.free()
	for i in 20:
		m.step()
	for id in m.entities.keys():
		if m.entities.has(id) and int(m.entities[id].owner) == 0 and ["unit", "building"].has(String(m.entities[id].kind)):
			m.destroy(int(id), "test")
	for i in 60:
		m.step()
	var st: Dictionary = m.sys_state.scn12
	check(String(st.result) == "lost" and String(st.fail) == "wiped_out", "lost, reason wiped_out: '%s' '%s'" % [String(st.result), String(st.fail)])
	check(bool(m.match_state.ended) and int(m.match_state.winner) == 1, "the match ended, side 2 the winner")
	check("\n".join(S.report_lines(m, 0)).contains("no units and no buildings left"), "the report says why")
	_clean()


## Item 2: a map trigger that makes the enemy win at 3 s. The scenario alone: the trigger's win is taken out, its
## message still runs, the match goes on. The map's rules too: the match ends at 3 s by the trigger.
func test_a_map_trigger_cannot_end_it() -> void:
	_clean()
	var trig := [{"id": "t1", "name": "Enemy wins", "when": {"type": "time_reached", "t": 3.0},
		"then": [{"type": "message", "text": "Too late."}, {"type": "win", "slot": 1}], "once": true}]
	var mp := _map(trig)
	for mode in ["scenario", "map"]:
		var w = _writer(mp)
		w.set_ends_by(mode)
		var m := _match(w.definition(), "normal")
		w.free()
		var said := false
		for i in 200:
			m.step()
			for ev in m.events:
				if String(ev.get("type", "")) == "TriggerMessage":
					said = true
		var st: Dictionary = m.sys_state.scn12
		if mode == "scenario":
			check_eq(int(st.get("cut", -1)), 1, "the scenario alone: one win action taken out")
			check(said, "the trigger's message still runs")
			check(not bool(m.match_state.ended), "the match goes on past 3 s")
		else:
			check(bool(m.match_state.ended) and String(m.match_state.reason) == "trigger" and int(m.match_state.winner) == 1,
				"the map's rules too: the trigger ended it (%s)" % String(m.match_state.get("reason", "")))
			check_eq(String(st.result), "", "with no scenario result")
	_clean()


## scen12br (review finding 1 and 2): with the scenario alone, losing a headquarters puts no side out. The player's
## headquarters is destroyed at 1 s: the player is still in the match and a move order is taken. The enemy
## headquarters is destroyed too: the computer side stays in and keeps thinking.
func test_losing_a_headquarters_puts_no_side_out() -> void:
	_clean()
	var w = _writer()
	var m := _match(w.definition(), "normal")
	w.free()
	for i in 20:
		m.step()
	for id in m.entities.keys():
		var e: Dictionary = m.entities[id]
		if String(e.kind) == "building" and bool(Content.building(String(e.def)).get("is_hq", false)):
			m.destroy(int(id), "test")
	var out := false
	for i in 40:
		m.step()
		for ev in m.events:
			if String(ev.get("type", "")) == "SideEliminated":
				out = true
	check(bool(m.factions[0].alive) and bool(m.factions[1].alive) and not out, "both sides are still in (player %s, enemy %s, eliminated event %s)" % [str(m.factions[0].alive), str(m.factions[1].alive), str(out)])
	var unit := -1
	for id in m.entities.keys():
		if int(m.entities[id].owner) == 0 and String(m.entities[id].kind) == "unit":
			unit = int(id)
			break
	check(unit >= 0, "the player still has a unit")
	if unit >= 0:
		var r := m.submit({"type": "move", "issuer": 0, "unit_ids": [unit], "target": m.entities[unit].pos + Vector2(3, 0)})
		m.step()
		var rej := false
		for ev in m.events:
			if String(ev.get("type", "")).contains("Reject"):
				rej = true
		check(bool(r.get("ok", false)) and not rej, "the player's move order is taken (%s)" % str(r))
	check(not bool(m.match_state.ended) and String(m.sys_state.scn12.result) == "", "the match goes on, the scenario decides")
	_clean()


## scen12br: if the player's side is put out some other way, the scenario records the loss and ends the match.
func test_a_side_put_out_loses_by_the_scenario() -> void:
	_clean()
	var w = _writer()
	var m := _match(w.definition(), "normal")
	w.free()
	for i in 20:
		m.step()
	Victory.eliminate_side(m, 0)
	for i in 40:
		m.step()
	var st: Dictionary = m.sys_state.scn12
	check(String(st.result) == "lost" and String(st.fail) == "side_out", "lost, reason side_out: '%s' '%s'" % [String(st.result), String(st.fail)])
	check(bool(m.match_state.ended), "the match ended")
	check("\n".join(S.report_lines(m, 0)).contains("your side was put out of the match"), "the report says why")
	_clean()


## scen12br (review nit): a map unit that could not be placed where the map puts it is not scaled, and the report says
## so instead of skipping it without a word. One more untagged militia, off the map: MapIO cannot place it.
func test_an_unplaced_map_entry_is_reported() -> void:
	_clean()
	var mp := _map()
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mp))
	var p1 := int((raw.players as Array)[1].get("slot", 1))
	(raw.entities as Array).append({"kind": "unit", "def": "b_militia", "owner_slot": p1, "cell": [-3, -3]})
	var f := FileAccess.open(mp, FileAccess.WRITE)
	f.store_string(JSON.stringify(raw, "", true))
	f.close()
	check(not MapIO.read(mp).has("error"), "the map with a militia off the map reads back")
	var w = _writer(mp)
	var m := _match(w.definition(), "hard")
	w.free()
	var lines := "\n".join(S.report_lines(m, 0))
	check_eq(int((m.sys_state.scn12.get("map_scaled", {}) as Dictionary).get("unmatched", -1)), 1, "one map entry was not on the map")
	check(lines.contains("1 of the map's computer units or buildings could not be placed"), "the report says so: %s" % lines)
	_clean()


## scen12br (review nit): My scenarios, where Easy or Hard is picked before Start, says what the difficulty scales and
## who decides the end.
func test_my_scenarios_says_the_rules() -> void:
	_clean()
	var w = _writer(_map())
	check_eq(w.save(), "", "saved")
	var m = Menu.new()
	m.scen_dir = DIR
	m.records_path = "user://test_scen12b_records.json"
	m.replay_path = "user://test_scen12b_none.rep"
	m.build()
	m.set_family("mine")
	check_eq(m.selected_path(), String(w.path), "the written scenario is selected")
	var said := []
	for c in m._objs.get_children():
		if c is Label:
			said.append(String((c as Label).text))
	var all := "\n".join(PackedStringArray(said))
	check(all.contains("Easy and Hard scale the map's own computer units and buildings too"), "the screen says the map's forces are scaled: %s" % all)
	check(all.contains(S.ends_text(w.definition())), "and who decides the end")
	check(String(m._diff.tooltip_text).contains("map's own computer units") and String(m._start.tooltip_text).contains("Who decides the end"), "the Difficulty and Start tooltips say it too")
	m.free()
	w.free()
	_clean()
