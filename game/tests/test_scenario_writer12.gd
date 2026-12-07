extends "res://tests/test_base.gd"
## G12 close-out: the scenario writer screen (presentation/menu/scenario_writer12.gd), the files it writes
## (Scenario12.save_file / load_file / list_files) and My scenarios on the Scenarios screen
## (presentation/menu/scenario_menu.gd). Every edit goes through the screen's own functions, the ones its controls call.

const W = preload("res://presentation/menu/scenario_writer12.gd")
const Menu = preload("res://presentation/menu/scenario_menu.gd")
const S = preload("res://sim/systems/scenario12.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const DIR := "user://test_scenario_writer12"
const REC := "user://test_scenario_writer12_records.json"
const MAPS := "user://test_scenario_writer12_maps"
const MapGen = preload("res://sim/map_gen.gd")


func _clean() -> void:
	for d in [DIR, MAPS]:
		var g := ProjectSettings.globalize_path(d)
		if DirAccess.dir_exists_absolute(g):
			for f in DirAccess.get_files_at(g):
				DirAccess.remove_absolute(g.path_join(f))
			DirAccess.remove_absolute(g)
	if FileAccess.file_exists(REC):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(REC))


func _writer():
	var w = W.new()
	w.dir = DIR
	w.build()
	w.new_scenario()
	return w


## "Bridgehead", written the way a player would on each page.
func _write(w) -> void:
	w.set_title("Bridgehead")
	w.set_brief("Take the enemy signal mast, then hold the middle of the map.")
	w.set_map("river_crossing_s")
	w.set_seed(7)
	w.set_difficulty("hard")
	w.set_side(1, "faction", "human_b")
	w.set_side(1, "name", "Defenders")
	w.set_side(0, "doctrine", "armour")
	w.set_option("supply", "high")
	w.set_option("season", "winter")
	w.set_option("clock", true)
	w.set_option("depth", true)
	w.set_option("ops", true)
	w.add_asset("building")
	w.set_asset(0, "def", "b_signal_mast")
	w.set_asset(0, "tag", "post")
	w.add_asset("unit")
	w.set_asset(1, "def", "b_militia")
	w.set_asset(1, "n", 4)
	w.add_asset("unit")
	w.set_asset(2, "side", 0)
	w.set_asset(2, "def", "rifleman")
	w.set_asset(2, "n", 5)
	w.set_asset(2, "tag", "team")
	w.set_asset(2, "a", "line")
	w.set_asset(2, "f", 0.25)
	w.add_objective("destroy")
	w.add_objective("hold")
	w.set_objective(1, "secs", 30)
	w.set_objective(1, "needs", ["1"])
	w.add_objective("mission")
	w.set_objective(2, "kind", "recon")
	w.set_objective(2, "optional", true)
	w.add_fail("strength")
	w.set_fail(0, "tag", "team")
	w.set_fail(0, "n", 2)
	w.set_time_limit(900)


func test_a_new_scenario_says_what_is_missing() -> void:
	_clean()
	var w = _writer()
	var p: Array = w.problems()
	check(not p.is_empty() and String(p[0]).contains("no objectives"), "a new scenario has no objectives yet: %s" % str(p))
	check(w._play.disabled, "and cannot be started")
	check(String(w._problems.text).contains("Objectives page"), "the screen says where to fix it: %s" % w._problems.text)
	w.free()


func test_write_save_list_open_and_edit_again() -> void:
	_clean()
	var w = _writer()
	_write(w)
	check_eq(w.problems(), [], "the written scenario has no problems")
	check(not w._play.disabled, "and can be started")
	var o: Dictionary = w.doc.objectives[0]
	check_eq(String(o.get("tag", "")), "post", "a destroy objective picks the enemy's tagged group by itself")
	check_eq(String(o.text), "Destroy the group 'post'", "and words itself")
	check_eq(String(w.doc.objectives[1].text), "Hold the centre of the map for 30 seconds", "the automatic text follows the numbers")
	check_eq(w.save(), "", "saved")
	check(String(w.path).begins_with(DIR) and FileAccess.file_exists(w.path), "into the scenarios folder: %s" % w.path)
	check_eq(String(w.doc.id), "my_bridgehead", "the id comes from the name")
	var listed := S.list_files(DIR)
	check_eq(listed.size(), 1, "the folder lists one scenario")
	if listed.size() == 1:
		check(String(listed[0].name) == "Bridgehead" and (listed[0].problems as Array).is_empty(), "by name, with no problems")
	var back := S.load_file(w.path)
	check(not back.has("error"), "the file loads")
	check_eq(S.hash_of(back), S.hash_of(w.definition()), "and is the same definition (same hash) after the round trip")
	check_eq(S.validate(back), [], "it passes Scenario12.validate")
	check(String(back.services.supply) == "high" and String(back.services.env.season) == "winter" and bool(back.services.env.clock),
		"supply, season and day and night are kept")
	check(bool(back.services.depth) and bool(back.services.ops) and String(back.doctrine["0"]) == "armour", "soldier depth, missions and the doctrine are kept")
	check_eq(back.objectives[1].needs, ["1"], "the hold waits for the destroy")
	var w2 = _writer()
	check_eq(w2.open_file(w.path), "", "the saved scenario opens in the writer again")
	check_eq(S.hash_of(w2.definition()), S.hash_of(back), "unchanged by opening it")
	check_eq(String(w2._title.text), "Bridgehead", "the controls show it")
	w2.set_title("Bridgehead at dawn")
	w2.set_option("clock", false)
	check_eq(w2.save(), "", "an edit saves")
	check_eq(S.list_files(DIR).size(), 1, "over the same file, not a new one")
	var again := S.load_file(w.path)
	check(String(again.name) == "Bridgehead at dawn" and String(again.id) == "my_bridgehead", "with the new name and the same id")
	check(not (again.services.env as Dictionary).has("clock"), "and day and night off")
	var w3 = _writer()
	w3.set_title("Bridgehead")
	w3.add_objective("survive")
	check_eq(w3.save(), "", "a second scenario with the same name saves")
	check(String(w3.doc.id) == "my_bridgehead_2" and S.list_files(DIR).size() == 2, "under a new id beside the first: %s" % w3.doc.id)
	w.free()
	w2.free()
	w3.free()
	_clean()


func test_my_scenarios_lists_it_and_starts_the_same_match_twice() -> void:
	_clean()
	var w = _writer()
	_write(w)
	w.save()
	var m = Menu.new()
	m.scen_dir = DIR
	m.records_path = REC
	m.replay_path = "user://test_scenario_writer12_none.rep"
	m.build()
	check_eq(m._list.item_count, 7, "the Scenarios screen still opens on the seven challenges")
	m.set_family("mine")
	check_eq(m._list.item_count, 1, "My scenarios lists the written one")
	check_eq(m.selected_path(), String(w.path), "selected")
	check(int(m._seed.value) == 7 and m.difficulty() == "hard", "with its own seed and difficulty")
	check(String(m._brief.text).contains("signal mast") and m._objs.get_child_count() >= 4, "briefing, objectives, the way to lose and the time limit are shown")
	check(not m._start.disabled, "Start is on")
	var got := []
	m.start_requested.connect(func(cfg): got.append(cfg))
	m._start.pressed.emit()
	check_eq(got.size(), 1, "Start asks for one match")
	if got.size() != 1:
		m.free()
		w.free()
		return
	var cfg: Dictionary = got[0]
	check_eq(SimWorld.validate_config(cfg), "", "with a valid config")
	check(String(cfg.scenario.id) == "my_bridgehead" and int(cfg.seed) == 7, "for the written scenario and its seed")
	check(String(cfg.supply) == "high" and String(cfg.env.season) == "winter" and bool(cfg.env.clock), "the match options reach the match")
	check(bool(cfg.depth) and bool(cfg.ops) and String(cfg.doctrine["0"]) == "armour", "and the switches and the doctrine")
	check_eq(int(cfg.scenario.assets[1].n), 6, "Hard: the untagged enemy group of 4 becomes 6")
	check_eq(int(cfg.scenario.assets[0].n), 1, "the post an objective counts on is not scaled")
	var cr := int(Content.rules().get("defaults", {}).get("starting_credits", 2500))
	check_eq(int(cfg.sides[0].credits), int(round(float(cr) * 0.7)), "and your credits are x0.7")
	var a := SimWorld.new_match(cfg)
	var b := SimWorld.new_match(cfg.duplicate(true))
	for i in 300:
		a.step()
		b.step()
	check_eq(a.state_hash(), b.state_hash(), "the same scenario, seed and difficulty give the same match (same hash twice)")
	check_eq(S.board(a).size(), 3, "the three objectives are on the board")
	check_eq((a.sys_state.scn12.tags.get("post", []) as Array).size(), 1, "the tagged post was placed")
	check_eq((a.sys_state.scn12.tags.get("team", []) as Array).size(), 5, "and the five-man team")
	var asked := []
	var wr = m.open_writer(m.selected_path())
	check(wr != null and String(wr.doc.name) == "Bridgehead", "Edit opens it in the writer")
	wr.start_requested.connect(func(c): asked.append(c))
	wr.set_title("Bridgehead two")
	check_eq(wr.start(), "", "Save and start works from the writer")
	check_eq(asked.size(), 1, "and asks for the match")
	check(String(m._list.get_item_text(0)).begins_with("Bridgehead two"), "the list shows the new name after saving: %s" % m._list.get_item_text(0))
	m.close_writer()
	check(m.writer == null, "Back closes the writer")
	m.free()
	w.free()
	_clean()


func test_problems_are_in_plain_words() -> void:
	_clean()
	var w = _writer()
	w.add_objective("destroy")
	w.add_objective("mission")
	w.set_title("")
	w.set_side(1, "team", 0)
	var p: Array = w.problems()
	var all := "\n".join(PackedStringArray(p))
	check(all.contains("Objective 1: pick a tagged group"), "a destroy with no tagged group: %s" % all)
	check(all.contains("Objective 2: switch Special operations on (Match options page)"), "a mission with special operations off")
	check(all.contains("no name"), "no name")
	check(all.contains("nobody to fight"), "both sides on one team")
	check(not all.contains("services") and not all.contains("Objective '"), "no field names or ids in quotes")
	w.set_option("ops", true)
	w.add_asset("unit")
	w.set_asset(0, "tag", "camp")
	w.set_objective(0, "tag", "camp")
	w.set_title("Fixed")
	w.set_side(1, "team", 1)
	check_eq(w.problems(), [], "each fix clears its problem")
	w.add_objective("survive")
	w.set_objective(2, "needs", ["2"])
	w.remove_objective(0)
	check_eq(w.doc.objectives.size(), 2, "an objective can be removed")
	check(String(w.doc.objectives[0].id) == "1" and String(w.doc.objectives[1].id) == "2", "the rest are numbered again")
	check_eq(w.doc.objectives[1].needs, ["1"], "and what they wait for follows the new numbers")
	w.free()


func test_an_unreadable_file_is_listed_but_not_started() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var f := FileAccess.open(DIR.path_join("broken.json"), FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	var listed := S.list_files(DIR)
	check(listed.size() == 1 and listed[0].has("error"), "the broken file is listed with its error")
	var m = Menu.new()
	m.scen_dir = DIR
	m.records_path = REC
	m.replay_path = "user://test_scenario_writer12_none.rep"
	m.build()
	m.set_family("mine")
	check(String(m._list.get_item_text(0)).contains("cannot be read"), "the list says so")
	check(m._start.disabled and m._edit_btn.disabled, "and it cannot be started or edited")
	m.free()
	_clean()


func _menu():
	var m = Menu.new()
	m.scen_dir = DIR
	m.records_path = REC
	m.replay_path = "user://test_scenario_writer12_none.rep"
	m.build()
	return m


## Close-out: a map made in the Map Editor (a .rtsmap file in its maps folder) can be picked on the Map page; the match
## uses its land and player starts, not its own units or triggers.
func test_a_map_editor_map_can_be_used() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAPS))
	var mp := MAPS.path_join("ford.rtsmap")
	check_eq(MapGen.to_file(3, "river_crossing_s", mp), "", "a Map Editor map file is written")
	var w = W.new()
	w.dir = DIR
	w.maps_dir = MAPS
	w.build()
	w.new_scenario()
	_write(w)
	check(w._browser.select_key(mp), "the Map page lists the Map Editor map")
	check_eq(String(w.doc.get("map_file", "")), mp, "picking it sets the scenario's map file")
	check_eq(w.problems(), [], "with objectives and forces the scenario has no problems")
	var c := S.config(w.definition())
	check(String(c.get("map_file", "")) == mp and not bool(c.get("scenario_rules", true)), "the match reads the map file, without the map's own rules")
	check_eq(SimWorld.validate_config(c), "", "and the config is valid")
	check_eq(w.save(), "", "saved")
	var back := S.load_file(w.path)
	check_eq(S.hash_of(back), S.hash_of(w.definition()), "the map file survives the round trip (same hash)")
	var cfg := Gen.config_for(back, 7, "hard")
	var a := SimWorld.new_match(cfg)
	var b := SimWorld.new_match(cfg.duplicate(true))
	for i in 300:
		a.step()
		b.step()
	check_eq(a.state_hash(), b.state_hash(), "the same scenario on the Map Editor map gives the same match twice (same hash)")
	check_eq((a.sys_state.scn12.tags.get("team", []) as Array).size(), 5, "its forces are placed on that map")
	w.set_map("river_crossing_s")
	check(not w.doc.has("map_file"), "picking a built-in map again drops the map file")
	w.free()
	_clean()


## Close-out: Place on map, then a click on the map picture, puts a force at that cell of the map.
func test_a_click_on_the_map_places_a_force() -> void:
	_clean()
	var w = _writer()
	_write(w)
	var m: Dictionary = w.map_now()
	check(not m.is_empty() and w._preview.texture != null, "the Forces page shows the map")
	if m.is_empty() or w._preview.texture == null:
		w.free()
		return
	var mw := int(m.w)
	var mh := int(m.h)
	var own: Vector2i = MapGen.spawn_for(m, 0, 2)
	var foe: Vector2i = MapGen.spawn_for(m, 1, 2)
	var cell := Vector2i(Vector2(own).lerp(Vector2(foe), 0.35))
	w.pick_for(2)
	check(String(w._pick_lbl.text).contains("Click the map to place force 3"), "Place on map asks for a click: %s" % w._pick_lbl.text)
	# the picture is drawn scaled to fit its box, keeping its shape, centred (STRETCH_KEEP_ASPECT_CENTERED)
	var ts: Vector2 = w._preview.texture.get_size()
	w._preview.size = Vector2(300, 260)
	var cs: Vector2 = w._preview.size
	var s := minf(cs.x / ts.x, cs.y / ts.y)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = (cs - ts * s) * 0.5 + Vector2((float(cell.x) + 0.5) * ts.x / float(mw), (float(cell.y) + 0.5) * ts.y / float(mh)) * s
	w._preview.gui_input.emit(ev)
	var at: Dictionary = w.doc.assets[2].get("at", {})
	var dd: Array = at.get("d", [0, 0])
	check(String(at.get("a", "")) == "mid" and int(dd[0]) == cell.x - mw / 2 and int(dd[1]) == cell.y - mh / 2,
		"the click sets the force's place to that cell: %s for cell %s" % [str(at), str(cell)])
	check_eq(w.cell_of(m, at, 0), cell, "the writer works the place out as the match does")
	check_eq(w._pick, -1, "and the click is used up")
	check_eq(w.problems(), [], "the scenario still has no problems")
	var g := SimWorld.new_match(Gen.config_for(w.definition(), 7, "normal"))
	g.step()
	var ids: Array = g.sys_state.scn12.tags.get("team", [])
	check_eq(ids.size(), 5, "the five-man team is placed")
	var far := 0.0
	for id in ids:
		far = maxf(far, (g.entities[id].pos as Vector2).distance_to(Vector2(cell) + Vector2(0.5, 0.5)))
	check(far <= 4.0, "every man of it stands within 4 cells of the clicked cell in the match (furthest %.1f)" % far)
	w.free()
	_clean()


## Close-out: Delete in My scenarios asks first and removes the file only on Delete.
func test_delete_asks_first() -> void:
	_clean()
	var w = _writer()
	_write(w)
	w.save()
	var p := String(w.path)
	var m = _menu()
	m.set_family("mine")
	check_eq(m.selected_path(), p, "the written scenario is selected")
	var del: Button = m.find_child("DeleteScenario", true, false)
	var dlg: ConfirmationDialog = m.find_child("ConfirmDelete", true, false)
	check(del != null and dlg != null and not del.disabled, "My scenarios has a Delete button and a question")
	if del == null or dlg == null:
		m.free()
		w.free()
		return
	del.pressed.emit()
	check(FileAccess.file_exists(p) and m.pending_delete == p, "Delete only asks: the file is still there")
	check(dlg.dialog_text.contains("Bridgehead") and dlg.dialog_text.contains(p.get_file()), "the question names the scenario and its file: %s" % dlg.dialog_text)
	dlg.canceled.emit()
	check(FileAccess.file_exists(p) and m.pending_delete == "", "Keep it keeps the file")
	check_eq(m._list.item_count, 1, "and it stays listed")
	del.pressed.emit()
	dlg.confirmed.emit()
	check(not FileAccess.file_exists(p), "Delete in the question removes the file")
	check_eq(m._list.item_count, 0, "and the list is empty")
	check_eq(m.confirm_delete(), "Nothing was asked about.", "a second answer removes nothing")
	m.free()
	w.free()
	_clean()


## Close-out: a template can be copied into My scenarios, opened in the writer, changed and saved.
func test_copy_a_template_into_my_scenarios() -> void:
	_clean()
	var m = _menu()
	check(m.family != "mine" and m.selected_id() != "", "the Scenarios screen opens on a template")
	var tname := String(m._list.get_item_text(0))
	var cp: Button = m.find_child("CopyTemplate", true, false)
	check(cp != null, "templates have Copy to My scenarios")
	if cp == null:
		m.free()
		return
	cp.pressed.emit()
	var files := S.list_files(DIR)
	check_eq(files.size(), 1, "the copy is a file in the scenarios folder")
	if files.size() != 1:
		m.free()
		return
	var p := String(files[0].path)
	var d := S.load_file(p)
	check(String(d.name) == "%s (copy)" % tname and String(d.family) == "mine", "named as a copy, in My scenarios: %s" % str([d.name, d.family]))
	check(String(d.id).begins_with("my_") and String(d.id).ends_with("_copy"), "with its own id: %s" % d.id)
	check(not d.has("generator"), "a plain definition, not a template")
	check(m.family == "mine" and m.selected_path() == p, "My scenarios shows it, selected")
	check(m.writer != null and String(m.writer.path) == p, "and it is open in the writer")
	if m.writer == null:
		m.free()
		return
	check_eq(m.writer.problems(), [], "the copy has no problems")
	m.writer.set_title("My own crucible")
	check_eq(m.writer.save(), "", "an edit saves")
	check_eq(S.list_files(DIR).size(), 1, "over the same file")
	var again := S.load_file(p)
	check_eq(String(again.name), "My own crucible", "with the new name")
	check_eq(SimWorld.validate_config(Gen.config_for(again, int(m._seed.value), m.difficulty())), "", "and it starts with a valid config")
	m.free()
	_clean()
