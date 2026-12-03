extends Control
## G12 slice 9: the scenario creator screen (docs/g12/SCENARIOS_AND_REPLAY.md).
## Pick a family (Commanders Crucible, Black Operations, Academy), a scenario, a difficulty and a seed; the screen
## shows the briefing, the objectives and the best local score, then starts the match. The Replay row reruns the
## last recorded match. Nothing here is online; records are a local file.

signal start_requested(cfg: Dictionary)
signal replay_requested(path: String)
signal closed

const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const Scenario12 = preload("res://sim/systems/scenario12.gd")
const Replay12 = preload("res://sim/replay12.gd")

const RECORDS_PATH := "user://scenario_records.json"
const REPLAY_PATH := "user://replays/last.rep"

var records_path := RECORDS_PATH
var replay_path := REPLAY_PATH
var family := "crucible"
var _list: ItemList
var _brief: Label
var _objs: VBoxContainer
var _diff: OptionButton
var _seed: SpinBox
var _record: Label
var _start: Button
var _fam_btns := {}
var _ids: Array = []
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
	for f in Gen.families():
		var b := Button.new()
		b.name = "Family_" + String(f.id)
		b.text = String(f.name)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(set_family.bind(String(f.id)))
		fr.add_child(b)
		_fam_btns[String(f.id)] = b
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	v.add_child(body)
	_list = ItemList.new()
	_list.name = "ScenarioList"
	_list.custom_minimum_size = Vector2(240, 250)
	_list.item_selected.connect(func(_i): _refresh())
	body.add_child(_list)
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
	for t in Gen.list(f):
		_list.add_item(String(t.name))
		_ids.append(String(t.id))
	if not _ids.is_empty():
		_list.select(0)
	_refresh()


func selected_id() -> String:
	var sel := _list.get_selected_items()
	if sel.is_empty() or int(sel[0]) >= _ids.size():
		return ""
	return String(_ids[int(sel[0])])


func difficulty() -> String:
	return String(Gen.difficulties()[maxi(0, _diff.selected)])


func _refresh() -> void:
	for c in _objs.get_children():
		_objs.remove_child(c)
		c.queue_free()
	var id := selected_id()
	_start.disabled = id == ""
	if id == "":
		_brief.text = ""
		_record.text = ""
		return
	var d := Gen.make(id, int(_seed.value), difficulty())
	_brief.text = String(d.brief)
	for o in d.objectives:
		var l := HT.make_label("%s%s" % [String(o.text), "  (optional)" if bool(o.get("optional", false)) else ""], HT.TEXT, 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(470, 0)
		_objs.add_child(l)
	for f in d.get("fail", []):
		_objs.add_child(HT.make_label("Lost if: %s" % String(f.get("text", "")), HT.RED, 13))
	if int(d.get("time_limit", 0)) > 0:
		_objs.add_child(HT.make_label("Time limit: %d minutes" % int(int(d.time_limit) / 60), HT.RED, 13))
	var rec := best(records_path, id, difficulty())
	_record.text = "No record yet on this difficulty." if rec.is_empty() else "Best on this difficulty: %d points (%s, seed %d)." % [int(rec.score), "won" if bool(rec.won) else "lost", int(rec.seed)]


func _on_start() -> void:
	var id := selected_id()
	if id == "":
		return
	start_requested.emit(Gen.config(id, int(_seed.value), difficulty()))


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
