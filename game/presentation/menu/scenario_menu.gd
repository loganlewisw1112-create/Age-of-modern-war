extends Control
## G12 slice 9: the scenario creator screen (docs/g12/SCENARIOS_AND_REPLAY.md).
## Pick a family (Commanders Crucible, Black Operations, Academy), a scenario, a difficulty and a seed; the screen
## shows the briefing, the objectives and the best local score, then starts the match. The Replay row reruns the
## last recorded match. Nothing here is online; records are a local file.
## G12 close-out: the fourth family, My scenarios, lists the scenarios the player wrote (user://scenarios, read with
## Scenario12.list_files). "Write a new scenario" and "Edit" open the scenario writer
## (presentation/menu/scenario_writer12.gd) over this screen.

signal start_requested(cfg: Dictionary)
signal replay_requested(path: String)
signal closed

const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const Scenario12 = preload("res://sim/systems/scenario12.gd")
const Replay12 = preload("res://sim/replay12.gd")
const Writer = preload("res://presentation/menu/scenario_writer12.gd")

const RECORDS_PATH := "user://scenario_records.json"
const REPLAY_PATH := "user://replays/last.rep"
const MINE := "mine"

var records_path := RECORDS_PATH
var replay_path := REPLAY_PATH
var scen_dir := Scenario12.USER_DIR   # the player's scenarios folder (My scenarios); tests point it elsewhere
var family := "crucible"
var writer = null                     # the scenario writer (scenario_writer12.gd) while it is open
var _list: ItemList
var _brief: Label
var _objs: VBoxContainer
var _diff: OptionButton
var _seed: SpinBox
var _record: Label
var _start: Button
var _fam_btns := {}
var _ids: Array = []
var _mine: Array = []                 # Scenario12.list_files entries, parallel to the list in My scenarios
var _mine_row: HBoxContainer
var _edit_btn: Button
var _del_btn: Button
var _confirm: ConfirmationDialog      # asks before Delete removes a file
var pending_delete := ""              # the file the open question is about
var _tmpl_row: HBoxContainer
var _problems: Label
var _watch: Button
var _replay_line: Label


func _ready() -> void:
	if _list == null:
		build()


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel("modal")
	panel.name = "ScenarioPanel"
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(HT.make_label("SCENARIOS", HT.AMBER, 22))
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 6)
	v.add_child(fr)
	for f in Gen.families() + [{"id": MINE, "name": "My scenarios"}]:
		var b := Button.new()
		b.name = "Family_" + String(f.id)
		b.text = String(f.name)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(set_family.bind(String(f.id)))
		fr.add_child(b)
		_fam_btns[String(f.id)] = b
	(_fam_btns[MINE] as Button).tooltip_text = "Scenarios you wrote yourself, kept in %s" % ProjectSettings.globalize_path(scen_dir)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	v.add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	_list = ItemList.new()
	_list.name = "ScenarioList"
	_list.custom_minimum_size = Vector2(240, 250)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_pick)
	left.add_child(_list)
	_mine_row = HBoxContainer.new()
	_mine_row.name = "MineButtons"
	_mine_row.add_theme_constant_override("separation", 6)
	left.add_child(_mine_row)
	var nb := Button.new()
	nb.name = "WriteScenario"
	nb.text = "Write a new scenario"
	nb.custom_minimum_size = Vector2(0, 32)
	nb.pressed.connect(func(): open_writer(""))
	_mine_row.add_child(nb)
	_edit_btn = Button.new()
	_edit_btn.name = "EditScenario"
	_edit_btn.text = "Edit"
	_edit_btn.custom_minimum_size = Vector2(70, 32)
	_edit_btn.pressed.connect(func(): open_writer(selected_path()))
	_mine_row.add_child(_edit_btn)
	_del_btn = Button.new()
	_del_btn.name = "DeleteScenario"
	_del_btn.text = "Delete"
	_del_btn.custom_minimum_size = Vector2(80, 32)
	_del_btn.tooltip_text = "Removes the selected scenario's file. You are asked first."
	_del_btn.pressed.connect(func(): ask_delete())
	_mine_row.add_child(_del_btn)
	_confirm = ConfirmationDialog.new()
	_confirm.name = "ConfirmDelete"
	_confirm.title = "Delete scenario"
	_confirm.ok_button_text = "Delete"
	_confirm.cancel_button_text = "Keep it"
	_confirm.confirmed.connect(func(): confirm_delete())
	_confirm.canceled.connect(func(): pending_delete = "")
	add_child(_confirm)
	_tmpl_row = HBoxContainer.new()
	_tmpl_row.name = "TemplateButtons"
	left.add_child(_tmpl_row)
	var cb := Button.new()
	cb.name = "CopyTemplate"
	cb.text = "Copy to My scenarios"
	cb.custom_minimum_size = Vector2(0, 32)
	cb.tooltip_text = "Makes your own copy of this scenario, with the seed and difficulty chosen below, and opens it in the writer to change."
	cb.pressed.connect(func(): copy_selected())
	_tmpl_row.add_child(cb)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	body.add_child(right)
	_brief = HT.make_label("", HT.TEXT, 14)
	_brief.name = "Brief"
	_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief.custom_minimum_size = Vector2(470, 0)
	right.add_child(_brief)
	right.add_child(HT.make_label("OBJECTIVES", HT.DIM, 12))
	_objs = VBoxContainer.new()
	_objs.name = "Objectives"
	_objs.add_theme_constant_override("separation", 1)
	right.add_child(_objs)
	_record = HT.make_label("", HT.DIM, 13)
	_record.name = "Record"
	right.add_child(_record)
	_problems = HT.make_label("", HT.RED, 13)
	_problems.name = "ScenarioProblems"
	_problems.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problems.custom_minimum_size = Vector2(470, 0)
	right.add_child(_problems)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	row.add_child(HT.make_label("Difficulty", HT.DIM))
	_diff = OptionButton.new()
	_diff.name = "Difficulty"
	var D: Dictionary = Gen.rules().get("difficulty", {})
	for d in Gen.difficulties():
		var dd: Dictionary = D.get(d, {})
		_diff.add_item("%s (opposition x%s, your credits x%s)" % [String(dd.get("name", d)), str(dd.get("military", 1.0)), str(dd.get("economic", 1.0))])
	_diff.select(1)
	_diff.item_selected.connect(func(_i): _refresh())
	row.add_child(_diff)
	row.add_child(HT.make_label("Seed", HT.DIM))
	_seed = SpinBox.new()
	_seed.name = "Seed"
	_seed.min_value = 1
	_seed.max_value = 999999
	_seed.value = 1
	_seed.tooltip_text = "The same scenario, difficulty and seed always give the same match. Another seed moves the ground on generated maps."
	row.add_child(_seed)
	_start = Button.new()
	_start.name = "StartScenario"
	_start.text = "Start"
	_start.custom_minimum_size = Vector2(120, 38)
	_start.pressed.connect(_on_start)
	row.add_child(_start)
	v.add_child(HSeparator.new())
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 8)
	v.add_child(rr)
	_replay_line = HT.make_label("", HT.DIM, 13)
	_replay_line.name = "ReplayLine"
	_replay_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rr.add_child(_replay_line)
	_watch = Button.new()
	_watch.name = "WatchReplay"
	_watch.text = "Watch last replay"
	_watch.custom_minimum_size = Vector2(160, 34)
	_watch.pressed.connect(func(): replay_requested.emit(replay_path))
	rr.add_child(_watch)
	var close := Button.new()
	close.name = "CloseScenarios"
	close.text = "Back"
	close.custom_minimum_size = Vector2(100, 34)
	close.pressed.connect(func(): closed.emit())
	rr.add_child(close)
	set_family(family)
	refresh_replay()


func set_family(f: String) -> void:
	family = f
	for k in _fam_btns:
		(_fam_btns[k] as Button).button_pressed = (k == f)
	_list.clear()
	_ids = []
	_mine = []
	_mine_row.visible = f == MINE
	_tmpl_row.visible = f != MINE
	if f == MINE:
		_mine = Scenario12.list_files(scen_dir)
		for e in _mine:
			var t := String(e.name)
			if e.has("error"):
				t += "  (cannot be read)"
			elif not (e.get("problems", []) as Array).is_empty():
				t += "  (unfinished)"
			_list.add_item(t)
			_ids.append(String(e.get("id", "")))
	else:
		for t in Gen.list(f):
			_list.add_item(String(t.name))
			_ids.append(String(t.id))
	if not _ids.is_empty():
		_list.select(0)
		_on_pick(0)
	else:
		_refresh()


func selected_id() -> String:
	var sel := _list.get_selected_items()
	if sel.is_empty() or int(sel[0]) >= _ids.size():
		return ""
	return String(_ids[int(sel[0])])


## The file of the selected scenario in My scenarios ("" elsewhere or when nothing is selected).
func selected_path() -> String:
	var sel := _list.get_selected_items()
	if family != MINE or sel.is_empty() or int(sel[0]) >= _mine.size():
		return ""
	return String(_mine[int(sel[0])].path)


## Selects a scenario of My scenarios by its file. Returns true if it is listed.
func select_path(p: String) -> bool:
	for i in _mine.size():
		if String(_mine[i].path) == p:
			_list.select(i)
			_on_pick(i)
			return true
	return false


func difficulty() -> String:
	return String(Gen.difficulties()[maxi(0, _diff.selected)])


## A written scenario brings its own seed and difficulty; both can still be changed here before Start.
func _on_pick(i: int) -> void:
	if family == MINE and i >= 0 and i < _mine.size() and not _mine[i].has("error"):
		var d := Scenario12.load_file(String(_mine[i].path))
		if not d.has("error"):
			_seed.value = clampi(int(d.get("seed", 1)), 1, 999999)
			_diff.select(maxi(0, Gen.difficulties().find(String((d.get("difficulty", {}) as Dictionary).get("preset", "normal")))))
	_refresh()


func _refresh() -> void:
	for c in _objs.get_children():
		_objs.remove_child(c)
		c.queue_free()
	_problems.text = ""
	_diff.tooltip_text = ""
	_start.tooltip_text = ""
	var id := selected_id()
	_start.disabled = id == ""
	if family == MINE:
		_refresh_mine()
		return
	if id == "":
		_brief.text = ""
		_record.text = ""
		return
	_show(Gen.make(id, int(_seed.value), difficulty()), id)


func _refresh_mine() -> void:
	var p := selected_path()
	_edit_btn.disabled = p == ""
	_del_btn.disabled = p == ""   # an unreadable file can still be deleted
	if p == "":
		_brief.text = "No scenarios written yet. Press Write a new scenario." if _mine.is_empty() else ""
		_record.text = ""
		_start.disabled = true
		return
	var d := Scenario12.load_file(p)
	if d.has("error"):
		_brief.text = ""
		_record.text = ""
		_problems.text = String(d.error)
		_start.disabled = true
		_edit_btn.disabled = true
		return
	_show(d, String(d.get("id", "")))
	_show_rules(d)   # scen12br: what Easy/Hard scale and who decides the end, beside Difficulty and Start
	var probs: Array = []
	for x in Scenario12.problems(d):
		probs.append(Writer.plain(String(x)))
	if not probs.is_empty():
		_problems.text = "Unfinished, Edit to fix:\n- " + "\n- ".join(PackedStringArray(probs.slice(0, 3)))
		_start.disabled = true


func _show(d: Dictionary, id: String) -> void:
	_brief.text = String(d.get("brief", ""))
	for o in d.get("objectives", []):
		var l := HT.make_label("%s%s" % [String(o.get("text", "")), "  (optional)" if bool(o.get("optional", false)) else ""], HT.TEXT, 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(470, 0)
		_objs.add_child(l)
	for f in d.get("fail", []):
		_objs.add_child(HT.make_label("Lost if: %s" % String(f.get("text", "")), HT.RED, 13))
	if int(d.get("time_limit", 0)) > 0:
		_objs.add_child(HT.make_label("Time limit: %d minutes" % int(int(d.time_limit) / 60), HT.RED, 13))
	var rec := best(records_path, id, difficulty())
	_record.text = "No record yet on this difficulty." if rec.is_empty() else "Best on this difficulty: %d points (%s, seed %d)." % [int(rec.score), "won" if bool(rec.won) else "lost", int(rec.seed)]


## scen12br: the lines My scenarios shows for a written scenario: what the difficulty scales (the map's own computer
## forces too when the map's units are used) and who decides the end (Scenario12.ends_text).
static func rules_lines(d: Dictionary) -> Array:
	var out: Array = []
	if String(d.get("map_file", "")) != "" and bool(d.get("map_rules", false)):
		out.append("Easy and Hard scale the map's own computer units and buildings too (untagged ones), by the same number as the scenario's forces.")
	else:
		out.append("Easy and Hard scale the scenario's own computer forces.")
	out.append(Scenario12.ends_text(d))
	return out


func _show_rules(d: Dictionary) -> void:
	var lines := rules_lines(d)
	for t in lines:
		var l := HT.make_label(String(t), HT.DIM, 13)
		l.name = "ScenarioRules"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(470, 0)
		_objs.add_child(l)
	_diff.tooltip_text = String(lines[0])
	_start.tooltip_text = "
".join(PackedStringArray(lines))


func _on_start() -> void:
	var id := selected_id()
	if id == "":
		return
	if family == MINE:
		var d := Scenario12.load_file(selected_path())
		if d.has("error") or not Scenario12.problems(d).is_empty():
			return
		start_requested.emit(Gen.config_for(d, int(_seed.value), difficulty()))
		return
	start_requested.emit(Gen.config(id, int(_seed.value), difficulty()))


# ---------------------------------------------------------------- the scenario writer
## Opens the writer over this screen: a saved scenario (path) or a new one ("").
func open_writer(p := "") -> Control:
	if writer != null:
		writer.queue_free()
	writer = Writer.new()
	writer.dir = scen_dir
	writer.build()
	if p == "" or writer.open_file(p) != "":
		writer.new_scenario()
	add_child(writer)
	writer.saved.connect(_on_writer_saved)
	writer.start_requested.connect(func(cfg): start_requested.emit(cfg))
	writer.closed.connect(close_writer)
	return writer


func close_writer() -> void:
	if writer != null:
		remove_child(writer)
		writer.queue_free()
		writer = null


func _on_writer_saved(p: String) -> void:
	set_family(MINE)
	select_path(p)


## Delete in My scenarios: asks first. The question names the scenario and its file; nothing is removed until the
## player presses Delete in it (confirm_delete). Returns the file asked about ("" when nothing is selected).
func ask_delete() -> String:
	var p := selected_path()
	if p == "":
		return ""
	pending_delete = p
	var nm := p.get_file()
	for e in _mine:
		if String(e.path) == p:
			nm = String(e.name)
	_confirm.dialog_text = "Delete \"%s\"?\nIts file %s is removed and cannot be brought back." % [nm, ProjectSettings.globalize_path(p)]
	if is_inside_tree():
		_confirm.popup_centered()
	return p


## The answer Delete: removes the file asked about and lists the folder again. "" or the reason it was not removed.
func confirm_delete() -> String:
	var p := pending_delete
	pending_delete = ""
	if p == "":
		return "Nothing was asked about."
	var why := Scenario12.delete_file(p, scen_dir)
	set_family(MINE)
	if why != "":
		_problems.text = why
	return why


## Copy to My scenarios: the selected template with the seed and difficulty chosen here becomes the player's own
## scenario (its own file and id, "<name> (copy)"), and opens in the writer. Returns the new file, or "".
func copy_selected() -> String:
	var id := selected_id()
	if family == MINE or id == "":
		return ""
	var d := Gen.make(id, int(_seed.value), "normal")   # unscaled: the difficulty is applied when it starts
	if d.is_empty():
		return ""
	var c := Scenario12.copy_of(d, "%s (copy)" % String(d.get("name", id)), scen_dir)
	c["difficulty"] = {"preset": difficulty()}
	var p := Scenario12.path_for(String(c.id), scen_dir)
	if Scenario12.save_file(c, p) != "":
		return ""
	set_family(MINE)
	select_path(p)
	open_writer(p)
	return p


## Debug and screenshot hook (main.gd --debug-scenario-writer[=page]): My scenarios, then the writer with the worked
## example on a page ("objectives" when none is named).
func debug_open_writer(page := "") -> void:
	set_family(MINE)
	var w = open_writer("")
	w.load_sample()
	w.show_page("objectives" if page == "" or page == "1" else page)
	if page.begins_with("forces"):   # the map picture waiting for a click to place the enemy tanks
		w.pick_for(3)


func refresh_replay() -> void:
	var rec := Replay12.load_file(replay_path)
	if rec.is_empty():
		_replay_line.text = "Replay: no match recorded yet."
		_watch.disabled = true
		return
	var why := Replay12.check(rec)
	_replay_line.text = "Replay: %s%s" % [Replay12.summary(rec), "" if why == "" else "  (" + why + ")"]
	_watch.disabled = why != ""


# ---------------------------------------------------------------- local records
static func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## The best stored result for a scenario and difficulty ({} when none): {score, won, seed, secs}.
static func best(path: String, id: String, diff: String) -> Dictionary:
	return _load(path).get("%s|%s" % [id, diff], {})


## Stores a finished scenario if it beats the stored one (a win beats any loss; then the higher score).
## Returns true when it became the record.
static func record_result(path: String, id: String, diff: String, score: int, won: bool, seed_value: int, secs: int) -> bool:
	var all := _load(path)
	var key := "%s|%s" % [id, diff]
	var old: Dictionary = all.get(key, {})
	if not old.is_empty():
		if bool(old.won) and not won:
			return false
		if bool(old.won) == won and int(old.score) >= score:
			return false
	all[key] = {"score": score, "won": won, "seed": seed_value, "secs": secs}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(all, "  "))
	f.close()
	return true
