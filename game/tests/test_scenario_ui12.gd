extends "res://tests/test_base.gd"
## G12 slice 9: the scenario creator screen, local records, scenario objectives on the HUD tracker, the report
## sections, and replay viewing through the world's own feed (presentation/menu/scenario_menu.gd and friends).

const Menu = preload("res://presentation/menu/scenario_menu.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const S = preload("res://sim/systems/scenario12.gd")
const R = preload("res://sim/replay12.gd")
const A = preload("res://sim/systems/aar12.gd")
const Objectives = preload("res://presentation/hud/objectives.gd")
const REC := "user://test_scenario_records.json"
const REP := "user://test_scenario_ui12.rep"


func _clean() -> void:
	for p in [REC, REP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_screen_lists_families_and_starts_a_valid_match() -> void:
	_clean()
	var m = Menu.new()
	m.records_path = REC
	m.replay_path = REP
	m.build()
	check_eq(m._list.item_count, 7, "Crucible opens first with seven challenges")
	m.set_family("academy")
	check_eq(m._list.item_count, 5, "the Academy has five lessons")
	check_eq(m.selected_id(), "ac01", "the first lesson is selected")
	check(String(m._brief.text) != "", "the briefing is shown")
	check(m._objs.get_child_count() >= 2, "and the objectives")
	check(String(m._record.text).begins_with("No record"), "no record yet")
	check(m._watch.disabled and String(m._replay_line.text).contains("no match recorded"), "no replay yet, the button is off")
	var got := []
	m.start_requested.connect(func(cfg): got.append(cfg))
	m._seed.value = 5
	m._diff.select(2)
	m._start.pressed.emit()
	check_eq(got.size(), 1, "Start asks for one match")
	if got.size() == 1:
		check_eq(SimWorld.validate_config(got[0]), "", "with a valid config")
		check_eq(String(got[0].scenario.id), "ac01", "for the chosen lesson")
		check_eq(int(got[0].scenario.seed), 5, "with the chosen seed")
		check_eq(String(got[0].scenario.difficulty.preset), "hard", "and the chosen difficulty")
	m.free()


func test_local_records_keep_the_best() -> void:
	_clean()
	check(Menu.best(REC, "cc01", "normal").is_empty(), "nothing stored at first")
	check(Menu.record_result(REC, "cc01", "normal", 120, false, 3, 200), "a first result is the record")
	check(not Menu.record_result(REC, "cc01", "normal", 90, false, 4, 100), "a lower score does not replace it")
	check(Menu.record_result(REC, "cc01", "normal", 50, true, 5, 300), "a win replaces a loss even with fewer points")
	check(not Menu.record_result(REC, "cc01", "normal", 999, false, 6, 300), "a loss never replaces a win")
	check(Menu.record_result(REC, "cc01", "normal", 80, true, 7, 250), "a better win replaces a win")
	var b := Menu.best(REC, "cc01", "normal")
	check(int(b.score) == 80 and bool(b.won) and int(b.seed) == 7, "the stored record is the best win")
	check(Menu.best(REC, "cc01", "hard").is_empty(), "difficulties are kept apart")
	_clean()


func test_hud_tracker_shows_scenario_objectives_and_hints() -> void:
	var w := SimWorld.new_match(Gen.config("ac01", 1))
	var o = Objectives.new()
	o.update(w, 0)
	check_eq(o.items.size(), 2, "the tracker lists the lesson's two objectives")
	check(String(o.items[0].text).contains("left mouse button"), "the open objective carries its hint")
	check(String(o.items[1].text).contains("(later)"), "the locked one says it comes later")
	check(not o.is_done("move"), "nothing done yet")
	w.sys_state.scn12.obj.move.s = "done"
	o.update(w, 0)
	check(o.is_done("move") and o.count_done() == 1, "a finished objective is ticked")
	var plain := SimWorld.new_match(SimWorld.default_config())
	var p = Objectives.new()
	p.update(plain, 0)
	check(p.items.size() >= 4 and String(p.items[0].id) == "generator", "a skirmish keeps its own checklist")


func test_report_has_scenario_and_formation_sections() -> void:
	var c := Gen.config("ac01", 1)
	c.doctrine = {"0": "armour"}
	var w := SimWorld.new_match(c)
	for i in 30:
		w.step()
	var titles := []
	for s in A.report(w, 0).sections:
		titles.append(String(s.title))
	check(titles.has("SCENARIO") and titles.has("FORMATION"), "the report has both sections: %s" % str(titles))
	check(A.text(w, 0).contains("Armoured Brigade"), "and names the formation")
	check(A.text(w, 0).contains("Score:"), "and the score")


func test_watching_a_replay_feeds_the_orders_by_itself() -> void:
	_clean()
	var w := SimWorld.new_match(SimWorld.default_config())
	var rec := R.start(w, 100)
	var mine := []
	for e in w.units_of(0):
		mine.append(int(e.id))
	for i in 220:
		if i == 10:
			w.submit({"type": "move", "issuer": 0, "unit_ids": mine, "target": Vector2(w.map.w, w.map.h) * 0.5})
		w.step()
	R.finish(w)
	check_eq(R.save(rec, REP), "", "saved")
	var back := R.load_file(REP)
	var v := SimWorld.new_match((back.header.cfg as Dictionary).duplicate(true))
	v.play12 = R.player(back)
	for i in 220:
		v.step()   # the viewer only steps; the world feeds the recorded orders itself
	check_eq(v.state_hash(), w.state_hash(), "a viewed replay ends in the same state as the match")
	check_eq(int(v.play12.i), 1, "the one recorded order was fed")
	var m = Menu.new()
	m.records_path = REC
	m.replay_path = REP
	m.build()
	check(not m._watch.disabled and String(m._replay_line.text).contains("0:11"), "the screen offers the replay: %s" % String(m._replay_line.text))
	var asked := []
	m.replay_requested.connect(func(p): asked.append(p))
	m._watch.pressed.emit()
	check_eq(asked, [REP], "Watch asks for that file")
	m.free()
	_clean()
