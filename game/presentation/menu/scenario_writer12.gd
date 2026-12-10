extends Control
## G12 close-out: the scenario writer (docs/g12/SCENARIOS_AND_REPLAY.md, "Writing a scenario by hand").
## Opened from Scenarios > My scenarios (presentation/menu/scenario_menu.gd). The player sets the map and the sides,
## the match options, the forces placed at the start, the objectives and the ways to lose, the briefing, the seed
## and the difficulty. Every change is checked by Scenario12.problems (sim/systems/scenario12.gd); the problems are
## listed in plain words under the pages. Save writes the definition to the player's scenarios folder
## (Scenario12.save_file, user://scenarios/<id>.json); the Scenarios screen lists it, starts it and opens it here
## again. Every edit goes through one of the set_* / add_* / remove_* functions below, so a test drives the screen
## the same way its controls do. Reuses the editor's map browser (ed2_map_browser.gd) and unit palette
## (ed2_model.gd).

signal saved(path: String)
signal start_requested(cfg: Dictionary)
signal closed

const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const S = preload("res://sim/systems/scenario12.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const Ops12 = preload("res://sim/systems/ops12.gd")
const Model = preload("res://presentation/editor/ed2_model.gd")
const MapBrowser = preload("res://presentation/editor/ed2_map_browser.gd")
const G3bData = preload("res://presentation/hud/g3b_data.gd")
const MapIO = preload("res://sim/map_io.gd")
const MapGen = preload("res://sim/map_gen.gd")
const EdS = preload("res://presentation/editor/ed2_scenario.gd")

const PAGES := ["Map and sides", "Match options", "Forces", "Objectives", "Briefing"]
const OBJ_TYPES := ["destroy", "survive", "reach", "hold", "kills", "mission", "stock"]
const OBJ_NAMES := {
	"destroy": "Destroy a tagged group", "survive": "Hold out for a time", "reach": "Bring units to a place",
	"hold": "Hold a place", "kills": "Destroy a number of enemies", "mission": "Finish special operations missions",
	"stock": "Have a stock of a resource"}
const FAIL_TYPES := ["strength", "lose"]
const FAIL_NAMES := {"strength": "Too few units left", "lose": "Any of a tagged group is destroyed"}
const SEASONS := [["summer", "Summer"], ["winter", "Winter: rivers freeze and can be crossed"],
	["mud", "Mud season: vehicles slow off road"], ["storm", "Storm season: aircraft grounded in storms"]]
const SWITCHES := [
	["depth", "Soldier depth", "Training courses, readiness and bunks, base threat states, close-quarters fighting and breaching, shooter and spotter teams, kits and upgrades."],
	["ops", "Special operations", "Small parties of foot soldiers can be sent on raids, sabotage jobs and reconnaissance. Mission objectives need this."],
	["careers", "Named soldiers", "Every human foot soldier has a name and a record: kills, rank, and a roll of the notable soldiers who fell."],
	["land", "Land use", "Timber yards and farms: each human side builds a wood building whose vehicle cuts woodland and whose work crews saw the logs into timber, which buildings then cost too; supply depots can be turned into farmsteads."],
	["tactical_ai", "Tactical AI", "Computer sides pull badly hurt units back, concentrate fire on a hurt enemy, and use special operations and farms when those are on."],
	["languages", "Enemy languages", "Shadow Coalition and Machine units speak their own languages, with English subtitles. Near their units you intercept their talk and learn more of it as the match goes on."],
	["ecology", "Ecology", "Plants and wildlife live in every region of the map. Shelling, fighting and wrecks strip them; with land use on, stripped ground farms and regrows timber worse. F8 shows the ecology map."],
]
const RES_NAMES := {"credits": "Credits", "salvage": "Salvage", "ore": "Ore", "fuel": "Fuel", "ammo": "Ammunition",
	"rare_metals": "Rare metals"}

var dir := S.USER_DIR      # where Save writes; tests point it elsewhere
var path := ""             # the file being edited; "" until the first save
var doc: Dictionary = {}   # the definition being written, in the Scenario12 format

var _pages: TabContainer
var _title: LineEdit
var _seed: SpinBox
var _diff: OptionButton
var _limit: SpinBox
var _browser = null        # ed2_map_browser.gd
var _sides_box: VBoxContainer
var _options_box: VBoxContainer
var _forces_box: VBoxContainer
var _obj_box: VBoxContainer
var _fail_box: VBoxContainer
var _new_obj: OptionButton
var _new_fail: OptionButton
var _brief: TextEdit
var _problems: Label
var _status: Label
var _save: Button
var _play: Button
var _obj_text := {}        # objective index -> its text box (kept in step while the text is the automatic one)
var _fail_text := {}
var _quiet := false        # true while controls are filled from doc
var maps_dir := ""         # the Map Editor's maps folder for the map list ("" = its own default); tests point it elsewhere
var _preview: TextureRect  # Forces page: the map, with every force marked; click it to place the force picked
var _pick_lbl: Label
var _pick := -1            # the force a click on the map places (-1 = none)
var _maps := {}            # map key -> the map dictionary (built-in maps generated with the scenario's seed)
var _rules_chk: CheckButton   # world12z: use a Map Editor map's own units, triggers and win rules
var _ends: OptionButton   # scen12b: who decides the end (the scenario alone, or the map's rules too)
var _ends_lbl: Label
var _rules_lbl: Label


func _ready() -> void:
	if _pages == null:
		build()
	if doc.is_empty():
		new_scenario()


# ================================================================ screen
func build() -> void:
	if _pages != null:
		return
	name = "ScenarioWriter"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := UiKit.panel("modal")
	panel.name = "ScenarioWriterPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 36
	panel.offset_top = 24
	panel.offset_right = -36
	panel.offset_bottom = -24
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(HT.make_label("WRITE A SCENARIO", HT.AMBER, 22))
	head.add_child(_lbl("Name"))
	_title = _edit("", set_title, 300)
	_title.name = "ScenarioName"
	_title.placeholder_text = "Name of the scenario"
	head.add_child(_title)
	head.add_child(_lbl("Seed"))
	_seed = _spin(1, 999999, 1, 1, func(x): set_seed(int(x)), 110)
	_seed.name = "WriterSeed"
	_seed.tooltip_text = "The same scenario, seed and difficulty always give the same match. The seed also shapes the ground on generated maps."
	head.add_child(_seed)
	head.add_child(_lbl("Difficulty"))
	var items: Array = []
	var D: Dictionary = Gen.rules().get("difficulty", {})
	for d in Gen.difficulties():
		var dd: Dictionary = D.get(d, {})
		items.append([d, "%s (opposition x%s, your credits x%s)" % [String(dd.get("name", d)), str(dd.get("military", 1.0)), str(dd.get("economic", 1.0))]])
	_diff = _opt(items, "normal", func(x): set_difficulty(String(x)), 380)
	_diff.name = "WriterDifficulty"
	_diff.tooltip_text = "Easy and Hard scale the computer's placed forces (not the ones an objective counts) and your starting credits. With the map's own units switched on, the map's untagged computer units and buildings are scaled the same way."
	head.add_child(_diff)
	_pages = TabContainer.new()
	_pages.name = "WriterPages"
	_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pages.custom_minimum_size = Vector2(0, 360)
	v.add_child(_pages)
	_build_map_page()
	_options_box = _page(PAGES[1])
	_build_forces_page()
	_build_objectives_page()
	var bp := _page(PAGES[4])
	bp.add_child(_lbl("BRIEFING: what the player reads on the Scenarios screen before the match starts.", HT.DIM, 12))
	_brief = TextEdit.new()
	_brief.name = "WriterBrief"
	_brief.custom_minimum_size = Vector2(0, 260)
	_brief.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_brief.placeholder_text = "Who is fighting, where, and what has to be done."
	_brief.text_changed.connect(func():
		if not _quiet:
			set_brief(_brief.text))
	bp.add_child(_brief)
	_problems = HT.make_label("", HT.RED, 13)
	_problems.name = "WriterProblems"
	_problems.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problems.custom_minimum_size = Vector2(600, 0)
	v.add_child(_problems)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_status = _lbl("", HT.DIM, 13)
	_status.name = "WriterStatus"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	row.add_child(_status)
	_save = _button("Save", func(): save(), 110)
	_save.name = "WriterSave"
	_save.tooltip_text = "Writes the scenario to your scenarios folder. A scenario with problems can be saved and finished later."
	row.add_child(_save)
	_play = _button("Save and start", func(): start(), 150)
	_play.name = "WriterStart"
	row.add_child(_play)
	var back := _button("Back", func(): closed.emit(), 100)
	back.name = "WriterBack"
	back.tooltip_text = "Back to the Scenarios screen. Changes since the last save are not kept."
	row.add_child(back)


func _build_map_page() -> void:
	var p := _page(PAGES[0])
	p.add_child(_lbl("MAP: a built-in map (the seed shapes the ground of the generated ones), or a map made in the Map Editor (its land, resources and player starts, and its own units, triggers and win rules if you switch them on below).", HT.DIM, 12))
	_browser = MapBrowser.new()
	_browser.name = "WriterMapBrowser"
	if maps_dir != "":
		_browser.maps_dir = maps_dir
	p.add_child(_browser)
	_browser.build()
	_browser.rules_opt.visible = false
	_browser.picked.connect(_on_map_picked)
	# world12z: use a Map Editor map's own units, buildings, triggers and win rules, or not
	_rules_chk = _check("Use the map's own units, buildings, triggers and win rules", false, func(on): set_map_rules(on))
	_rules_chk.name = "WriterMapRules"
	_rules_chk.tooltip_text = "Side 1 takes the map's first player start, side 2 the second, and so on, with that player's units and buildings. Your forces and objectives are added on top."
	p.add_child(_rules_chk)
	_rules_lbl = _lbl("", HT.DIM, 12)
	_rules_lbl.name = "WriterMapRulesText"
	_rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(_rules_lbl)
	# scen12b: who decides the end of the match
	var er := HBoxContainer.new()
	er.add_theme_constant_override("separation", 8)
	p.add_child(er)
	er.add_child(_lbl("Who decides the end"))
	_ends = _opt([["scenario", "The scenario alone (its objectives, ways to lose and time limit)"],
		["map", "The map's rules too (a map trigger or the headquarters rule can end it first)"]], "scenario",
		func(x): set_ends_by(String(x)), 520)
	_ends.name = "WriterEndsBy"
	_ends.tooltip_text = "The scenario alone: no map trigger and no headquarters rule ends the match, so it always ends with the scenario won or lost. The map's rules too: the match can end before the scenario decides, and then the scenario has no result."
	er.add_child(_ends)
	_ends_lbl = _lbl("", HT.DIM, 12)
	_ends_lbl.name = "WriterEndsText"
	_ends_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(_ends_lbl)
	p.add_child(HSeparator.new())
	p.add_child(_lbl("SIDES: the first side is you. The others are played by the computer, or stand still if nobody plays them.", HT.DIM, 12))
	_sides_box = VBoxContainer.new()
	_sides_box.name = "WriterSides"
	p.add_child(_sides_box)
	var r := HBoxContainer.new()
	p.add_child(r)
	var b := _button("Add a side", add_side, 140)
	b.name = "AddSide"
	r.add_child(b)


func _build_forces_page() -> void:
	var p0 := _page(PAGES[2])
	p0.add_child(_lbl("FORCES: units and buildings placed when the match starts, on top of each side's base. A tag names a group so an objective or a way to lose can count it.", HT.DIM, 12))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	p0.add_child(body)
	var p := VBoxContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(p)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	body.add_child(side)
	_pick_lbl = _lbl("", HT.DIM, 12)
	_pick_lbl.name = "ForcesMapHint"
	_pick_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pick_lbl.custom_minimum_size = Vector2(260, 0)
	side.add_child(_pick_lbl)
	_preview = TextureRect.new()
	_preview.name = "ForcesMap"
	_preview.custom_minimum_size = Vector2(260, 260)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview.tooltip_text = "Each force is a small square: green yours, red another side's, yellow the one a click places. The large round marks are the player starts."
	_preview.gui_input.connect(_on_preview_input)
	side.add_child(_preview)
	_forces_box = VBoxContainer.new()
	_forces_box.name = "WriterForces"
	p.add_child(_forces_box)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	var bu := _button("Add units", func(): add_asset("unit"), 140)
	bu.name = "AddUnits"
	r.add_child(bu)
	var bb := _button("Add a building", func(): add_asset("building"), 150)
	bb.name = "AddBuilding"
	r.add_child(bb)


func _build_objectives_page() -> void:
	var p := _page(PAGES[3])
	p.add_child(_lbl("OBJECTIVES: the scenario is won when every objective that is not optional is done. Optional ones only add points.", HT.DIM, 12))
	_obj_box = VBoxContainer.new()
	_obj_box.name = "WriterObjectives"
	p.add_child(_obj_box)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	var items: Array = []
	for t in OBJ_TYPES:
		items.append([t, OBJ_NAMES[t]])
	_new_obj = _opt(items, "destroy", func(_x): pass, 300)
	_new_obj.name = "NewObjectiveType"
	r.add_child(_new_obj)
	var ba := _button("Add objective", func(): add_objective(OBJ_TYPES[maxi(0, _new_obj.selected)]), 150)
	ba.name = "AddObjective"
	r.add_child(ba)
	p.add_child(HSeparator.new())
	p.add_child(_lbl("WAYS TO LOSE: the scenario is lost as soon as one of these happens, or when the time limit runs out with objectives still open.", HT.DIM, 12))
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 8)
	p.add_child(tl)
	tl.add_child(_lbl("Time limit in minutes (0 = none)"))
	_limit = _spin(0, 240, 1, 0, func(x): set_time_limit(int(x) * 60), 90)
	_limit.name = "WriterTimeLimit"
	tl.add_child(_limit)
	_fail_box = VBoxContainer.new()
	_fail_box.name = "WriterFails"
	p.add_child(_fail_box)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	p.add_child(r2)
	var fi: Array = []
	for t in FAIL_TYPES:
		fi.append([t, FAIL_NAMES[t]])
	_new_fail = _opt(fi, "strength", func(_x): pass, 300)
	_new_fail.name = "NewFailType"
	r2.add_child(_new_fail)
	var bf := _button("Add a way to lose", func(): add_fail(FAIL_TYPES[maxi(0, _new_fail.selected)]), 170)
	bf.name = "AddFail"
	r2.add_child(bf)


## Shows one page by its title or its number ("objectives", "Forces", "2").
func show_page(what: String) -> void:
	if _pages == null:
		return
	var i := -1
	for k in PAGES.size():
		if String(PAGES[k]).to_lower().begins_with(what.to_lower().strip_edges()) and what.strip_edges() != "":
			i = k
			break
	if i < 0 and what.is_valid_int():
		i = clampi(int(what), 0, PAGES.size() - 1)
	if i >= 0:
		_pages.current_tab = i


# ================================================================ the document
## A fresh scenario: you against one computer side on the default map, no forces and no objectives yet.
func new_scenario() -> void:
	path = ""
	var cr := int(Content.rules().get("defaults", {}).get("starting_credits", 2500))
	doc = {"schema": S.SCHEMA, "id": "", "name": "New scenario", "family": "mine", "brief": "",
		"map": "river_crossing_s", "seed": 1, "sides": [_side_default(0, cr), _side_default(1, cr)],
		"services": {}, "assets": [], "objectives": [], "fail": [], "time_limit": 0, "difficulty": {"preset": "normal"},
		"ends_by": "scenario"}   # scen12b: a written scenario always reaches its own end
	_fill()
	_say("New scenario. Nothing is saved until you press Save.", HT.DIM)


## Opens a saved scenario for editing. "" or the reason it could not be read.
func open_file(p: String) -> String:
	var d: Dictionary = S.load_file(p)
	if d.has("error"):
		_say(String(d.error), HT.RED)
		return String(d.error)
	path = p
	doc = d
	for k in ["assets", "objectives", "fail", "sides"]:
		if not (doc.get(k) is Array):
			doc[k] = []
	if not (doc.get("services") is Dictionary):
		doc["services"] = {}
	if not (doc.get("difficulty") is Dictionary):
		doc["difficulty"] = {"preset": "normal"}
	_renumber()
	_fill()
	_say("Opened %s" % ProjectSettings.globalize_path(p), HT.DIM)
	return ""


## The definition as it is saved: the document with empty parts left out and whole numbers as integers.
func definition() -> Dictionary:
	var d: Dictionary = doc.duplicate(true)
	d["schema"] = S.SCHEMA
	d["family"] = "mine"
	if String(d.get("id", "")) == "":
		d["id"] = "my_" + S.slug(String(d.get("name", "")))   # the real id is fixed by the first save
	if d.has("doctrine") and (d.doctrine as Dictionary).is_empty():
		d.erase("doctrine")
	d["generator"] = "scenario_writer12/1"
	return S.normalize(d)


## Every problem, in plain words. Empty = the scenario can be started.
func problems() -> Array:
	var out: Array = []
	for p in S.problems(definition()):
		out.append(plain(String(p)))
	return out


## Writes the scenario to the scenarios folder. "" or the reason it failed.
func save() -> String:
	if String(doc.get("id", "")) == "":
		doc["id"] = S.free_id(String(doc.get("name", "")), dir)
	if path == "":
		path = S.path_for(String(doc.id), dir)
	var why := S.save_file(definition(), path)
	if why != "":
		_say(why, HT.RED)
		return why
	if problems().is_empty():
		_say("Saved to %s" % ProjectSettings.globalize_path(path), HT.GREEN)
	else:
		_say("Saved to %s. It can be started once the problems above are fixed." % ProjectSettings.globalize_path(path), HT.YELLOW)
	saved.emit(path)
	return ""


## Saves, then asks for the match (start_requested) when there are no problems. "" or the reason it did not start.
func start() -> String:
	var why := save()
	if why != "":
		return why
	var p := problems()
	if not p.is_empty():
		_say("Not started: " + String(p[0]), HT.RED)
		return String(p[0])
	var d := definition()
	start_requested.emit(Gen.config_for(d, int(d.get("seed", 1)), String((d.get("difficulty", {}) as Dictionary).get("preset", "normal"))))
	return ""


# ---------------------------------------------------------------- whole-scenario settings
func set_title(t: String) -> void:
	doc["name"] = t.strip_edges()
	_changed()


func set_brief(t: String) -> void:
	doc["brief"] = t.strip_edges()
	_changed()


func set_seed(n: int) -> void:
	doc["seed"] = clampi(n, 1, 999999)
	_changed()


func set_difficulty(preset: String) -> void:
	doc["difficulty"] = {"preset": preset if Gen.difficulties().has(preset) else "normal"}
	_changed()


## scen12b: who decides the end. "scenario": the scenario alone (no map trigger and no headquarters rule ends the
## match); "map": the map's rules too, as scenarios written before this choice ran.
func set_ends_by(v: String) -> void:
	doc["ends_by"] = v if S.ENDS.has(v) else "scenario"
	_changed()


func set_time_limit(secs: int) -> void:
	doc["time_limit"] = maxi(0, secs)
	_changed()


func set_map(id: String) -> void:
	doc["map"] = id
	doc.erase("map_file")
	doc.erase("map_rules")
	if _browser != null:
		_browser.select_key(id, false)
	_changed()


## world12z: with a Map Editor map, use its own units, buildings, triggers and win rules too (on), or only its land,
## resources and player starts (off, as before). The scenario's own forces and objectives come on top either way.
## "" or the reason it cannot be switched on.
func set_map_rules(on: bool) -> String:
	if on and String(doc.get("map_file", "")) == "":
		doc.erase("map_rules")
		_changed()
		return "Only a map made in the Map Editor has its own units and rules."
	if on:
		doc["map_rules"] = true
	else:
		doc.erase("map_rules")
	_changed()
	return ""


## What a Map Editor map brings when its rules are used, in plain words ("" for a built-in map).
func map_rules_text() -> String:
	var mf := String(doc.get("map_file", ""))
	if mf == "":
		return "Only a map made in the Map Editor has its own units and rules."
	var r: Dictionary = MapIO.read(mf)
	if r.has("error"):
		return ""
	var sc: Dictionary = r.scenario
	var players: Array = sc.get("players", [])
	var n := mini(players.size(), (doc.get("sides", []) as Array).size())
	var slots := {}
	for i in n:
		slots[int(players[i].slot)] = i
	var units := 0
	var builds := 0
	var other := 0
	var mines := 0
	for e in sc.get("entities", []):
		if not slots.has(int(e.get("owner_slot", 0))):
			other += 1
		elif String(e.get("kind", "unit")) == "building":
			builds += 1
		elif String(e.get("kind", "unit")) == "minefield":   # worldfix12: a minefield is not a unit
			mines += 1
		else:
			units += 1
	var vc := MapIO.victory_cfg(sc)
	var win := "the usual one (destroy the enemy headquarters)"
	if vc.has("victory") and (Content.rules().get("victory_types", []) as Array).has(String(vc.victory)):
		win = "your objectives decide; the map's own (%s) also ends the scenario if it is met first, won if you meet it, lost if the enemy does" % S.map_rule_text(vc)   # worldfix12
	var t := "This map has %s and %s for the sides in this scenario, %s, %s and %s. Win rule: %s." % [
		_count(units, "unit"), _count(builds, "building"), _count((sc.get("regions", []) as Array).size(), "region"),
		_count((sc.get("triggers", []) as Array).size(), "trigger"), _count((r.map.get("resources", []) as Array).size(), "resource field"), win]
	if mines > 0:
		t += " It also has %s." % _count(mines, "minefield")
	var mil := float(Gen.rules().get("difficulty", {}).get(String((doc.get("difficulty", {}) as Dictionary).get("preset", "normal")), {}).get("military", 1.0))
	t += " Easy and Hard scale the map's untagged units and buildings of the computer's sides like your own placed forces (x%s on this difficulty); tagged ones, headquarters, companies and garrisons stay as the map has them." % str(mil)   # scen12b
	if other > 0:
		t += " %d more units or buildings belong to player starts this scenario does not use." % other
	for i in n:
		var pf := String(players[i].get("faction", ""))
		var sf := String((doc.sides[i] as Dictionary).get("faction", ""))
		if pf != "" and sf != "" and pf != sf:
			t += " Side %d is %s here but %s on the map: its map units stay %s." % [i + 1,
				String(Content.faction(sf).get("name", sf)), String(Content.faction(pf).get("name", pf)),
				String(Content.faction(pf).get("name", pf))]
	return t


## scen12b: the picked Map Editor map has a win rule this build knows.
func _map_has_win_rule() -> bool:
	var mf := String(doc.get("map_file", ""))
	if mf == "":
		return false
	var r: Dictionary = MapIO.read(mf)
	if r.has("error"):
		return false
	var vc := MapIO.victory_cfg(r.scenario)
	return vc.has("victory") and (Content.rules().get("victory_types", []) as Array).has(String(vc.victory))


static func _count(n: int, word: String) -> String:
	return "%d %s" % [n, word if n == 1 else word + "s"]


## Shows the map-rules switch as the document has it (off and greyed out for a built-in map).
func _show_map_rules() -> void:
	if _rules_chk == null:
		return
	var was := _quiet
	_quiet = true
	_rules_chk.disabled = String(doc.get("map_file", "")) == ""
	_rules_chk.button_pressed = bool(doc.get("map_rules", false))
	_quiet = was
	_rules_lbl.text = map_rules_text() if bool(doc.get("map_rules", false)) or _rules_chk.disabled else \
		"Off: only the map's land, resources and player starts are used."
	if _ends != null:   # scen12b
		_quiet = true
		_ends.select(maxi(0, S.ENDS.find(S.ends_by(doc))))
		_quiet = was
		_ends_lbl.text = S.ends_text(doc, bool(doc.get("map_rules", false)) and _map_has_win_rule())


## A map made in the Map Editor (a .rtsmap file): its land, resources and player starts are used, and its own units,
## buildings, triggers and win rules too when set_map_rules is on. "" or the reason it cannot be used (the map stays
## as it was).
func set_map_file(p: String) -> String:
	var r: Dictionary = MapIO.read(p)
	if r.has("error"):
		_say("That map cannot be used: %s" % String(r.error), HT.RED)
		if _browser != null:
			_browser.select_key(String(doc.get("map_file", doc.get("map", ""))), false)
		return String(r.error)
	doc["map_file"] = p
	_maps.erase("f:" + p)   # read again: the file may have been changed in the Map Editor
	if _browser != null:
		_browser.select_key(p, false)
	_changed()
	return ""


func _on_map_picked(e: Dictionary) -> void:
	if _quiet:
		return
	if String(e.get("kind", "")) == "custom":
		set_map_file(String(e.get("path", "")))
		return
	doc["map"] = String(e.id)
	doc.erase("map_file")
	doc.erase("map_rules")
	_changed()


## Match options: supply ("standard", "high", "uncapped"), season ("summer", "winter", "mud", "storm"), clock (day
## and night), and the switches depth, ops, careers, land, tactical_ai, languages, ecology (true / false).
func set_option(key: String, v) -> void:
	var sv: Dictionary = doc.services
	var env: Dictionary = (sv.get("env", {}) as Dictionary).duplicate()
	match key:
		"supply":
			if String(v) == "standard":
				sv.erase("supply")
			else:
				sv["supply"] = String(v)
		"season":
			if String(v) == "summer":
				env.erase("season")
			else:
				env["season"] = String(v)
		"clock":
			if bool(v):
				env["clock"] = true
			else:
				env.erase("clock")
		_:
			if bool(v):
				sv[key] = true
			else:
				sv.erase(key)
	if key == "season" or key == "clock":
		if env.is_empty():
			sv.erase("env")
		else:
			sv["env"] = env
	_changed()


# ---------------------------------------------------------------- sides
func _side_default(i: int, credits: int) -> Dictionary:
	var nm := "You" if i == 0 else ("Opposition" if i == 1 else "Side %d" % (i + 1))
	return {"faction": "human_a", "stage": 8, "credits": credits, "ai": i != 0, "name": nm, "team": i}


func add_side() -> void:
	if (doc.sides as Array).size() >= 4:
		_say("Four sides at most.", HT.RED)
		return
	doc.sides.append(_side_default((doc.sides as Array).size(), int(Content.rules().get("defaults", {}).get("starting_credits", 2500))))
	_build_sides()
	_build_forces()
	_changed()


## Removes a side (not yours, and at least two stay). Its forces go with it; later sides move up one.
func remove_side(i: int) -> void:
	if i <= 0 or i >= (doc.sides as Array).size() or (doc.sides as Array).size() <= 2:
		return
	doc.sides.remove_at(i)
	var keep: Array = []
	for a in doc.assets:
		var s := int(a.get("side", 0))
		if s == i:
			continue
		if s > i:
			a["side"] = s - 1
		keep.append(a)
	doc["assets"] = keep
	var dn := {}
	var old: Dictionary = doc.get("doctrine", {})
	for k in old:
		var s := int(k)
		if s != i:
			dn[str(s - 1 if s > i else s)] = old[k]
	doc["doctrine"] = dn
	_build_sides()
	_build_forces()
	_changed()


## Side fields: name, faction, stage, team (0-3), credits, ai (true = the computer plays it), doctrine ("" = none).
func set_side(i: int, key: String, v) -> void:
	if i < 0 or i >= (doc.sides as Array).size():
		return
	var s: Dictionary = doc.sides[i]
	match key:
		"name":
			s["name"] = String(v).strip_edges()
		"faction":
			s["faction"] = String(v)
			var ok: Array = G3bData.playable_stages_for(String(v))
			if not ok.has(int(s.get("stage", 8))) and not ok.is_empty():
				s["stage"] = int(ok[0])
		"stage", "team", "credits":
			s[key] = int(v)
		"ai":
			s["ai"] = bool(v) and i != 0
		"doctrine":
			if not doc.has("doctrine"):
				doc["doctrine"] = {}
			if String(v) == "":
				doc.doctrine.erase(str(i))
			else:
				doc.doctrine[str(i)] = String(v)
	if key == "faction" or key == "stage":
		_build_sides()
		_build_forces()
	elif key == "name":
		_build_forces()
		_build_objectives()
	_changed()


# ---------------------------------------------------------------- forces
func _palette(side: int) -> Dictionary:
	var s: Dictionary = doc.sides[clampi(side, 0, (doc.sides as Array).size() - 1)] if not (doc.sides as Array).is_empty() else {}
	return Model.palette(String(s.get("faction", "human_a")), int(s.get("stage", 8)))


## Adds a group of units ("unit") or one building ("building") for the first computer side, at its own base.
func add_asset(kind := "unit") -> void:
	var side := 1 if (doc.sides as Array).size() > 1 else 0
	var pal := _palette(side)
	var list: Array = pal.units if kind == "unit" else pal.buildings
	var a := {"side": side, "n": 4 if kind == "unit" else 1, "at": {"a": "own", "d": [0, 0]}}
	a[kind] = String(list[0]) if not list.is_empty() else ""
	doc.assets.append(a)
	_build_forces()
	_changed()


func remove_asset(i: int) -> void:
	if i < 0 or i >= (doc.assets as Array).size():
		return
	doc.assets.remove_at(i)
	_build_forces()
	_build_objectives()
	_build_fails()
	_changed()


## Force fields: side, kind ("unit" / "building"), def (unit or building id), n (1-60), tag ("" = none), and the
## place: a ("own", "foe", "mid", "line"), f (0-1, how far along the line), dx, dy (cells).
func set_asset(i: int, key: String, v) -> void:
	if i < 0 or i >= (doc.assets as Array).size():
		return
	var a: Dictionary = doc.assets[i]
	var kind := "building" if a.has("building") else "unit"
	match key:
		"side":
			a["side"] = int(v)
		"kind":
			if String(v) != kind:
				a.erase(kind)
				var pal := _palette(int(a.get("side", 0)))
				var list: Array = pal.units if String(v) == "unit" else pal.buildings
				a[String(v)] = String(list[0]) if not list.is_empty() else ""
				a["n"] = 1 if String(v) == "building" else maxi(1, int(a.get("n", 1)))
		"def":
			a[kind] = String(v)
		"n":
			a["n"] = clampi(int(v), 1, 60)
		"tag":
			if String(v).strip_edges() == "":
				a.erase("tag")
			else:
				a["tag"] = String(v).strip_edges()
		"a", "f", "dx", "dy":
			_set_at(a, key, v)
	if key in ["side", "kind", "a"]:
		_build_forces()
	if key == "tag":
		_build_objectives()
		_build_fails()
	_changed()


func _set_at(holder: Dictionary, key: String, v) -> void:
	var at: Dictionary = holder.get("at", {})
	holder["at"] = at
	var d: Array = at.get("d", [0, 0])
	match key:
		"a":
			at["a"] = String(v)
			if String(v) == "line":
				if not at.has("f"):
					at["f"] = 0.5
			else:
				at.erase("f")
		"f":
			at["f"] = clampf(float(v), 0.0, 1.0)
		"dx":
			at["d"] = [int(v), int(d[1]) if d.size() > 1 else 0]
		"dy":
			at["d"] = [int(d[0]) if d.size() > 0 else 0, int(v)]


## Tags carried by the forces, in order of first use.
func tags() -> Array:
	var out: Array = []
	for a in doc.get("assets", []):
		var t := String(a.get("tag", ""))
		if t != "" and not out.has(t):
			out.append(t)
	for t in S.map_tags(doc):   # world12z: tagged units and buildings of a Map Editor map whose rules are used
		if not out.has(String(t)):
			out.append(String(t))
	return out


# ---------------------------------------------------------------- objectives
## Adds an objective of a type (Scenario12.OBJ_TYPES) with starting values and an automatic text.
func add_objective(type := "destroy") -> void:
	var o := {"id": str((doc.objectives as Array).size() + 1), "type": type}
	_obj_defaults(o)
	o["text"] = auto_text(o)
	doc.objectives.append(o)
	_build_objectives()
	_changed()


## Removes an objective; the others are numbered again and their "opens after" lists follow.
func remove_objective(i: int) -> void:
	if i < 0 or i >= (doc.objectives as Array).size():
		return
	var gone := String(doc.objectives[i].id)
	doc.objectives.remove_at(i)
	for o in doc.objectives:
		if o.has("needs"):
			(o.needs as Array).erase(gone)
	_renumber()
	_build_objectives()
	_changed()


## Objective fields: type, text, optional, hint, needs (ids it waits for), tag, secs, n, r, kind, res, and the
## place a, f, dx, dy. While the text is still the automatic one it follows the other fields.
func set_objective(i: int, key: String, v) -> void:
	if i < 0 or i >= (doc.objectives as Array).size():
		return
	var o: Dictionary = doc.objectives[i]
	var auto := String(o.get("text", "")) == auto_text(o)
	match key:
		"type":
			for k in o.keys():
				if not (k in ["id", "text", "optional", "hint", "needs"]):
					o.erase(k)
			o["type"] = String(v)
			_obj_defaults(o)
		"text":
			o["text"] = String(v).strip_edges()
		"optional":
			if bool(v):
				o["optional"] = true
			else:
				o.erase("optional")
		"hint":
			if String(v).strip_edges() == "":
				o.erase("hint")
			else:
				o["hint"] = String(v).strip_edges()
		"needs":
			var n: Array = []
			for x in v:
				if String(x) != String(o.id) and not n.has(String(x)):
					n.append(String(x))
			if n.is_empty():
				o.erase("needs")
			else:
				o["needs"] = n
		"tag":
			if String(v) == "" and String(o.type) != "destroy":
				o.erase("tag")
			else:
				o["tag"] = String(v)
		"secs", "n":
			o[key] = maxi(0, int(v))   # 0 is shown as a problem in plain words, not changed behind the player's back
		"r":
			o["r"] = maxf(1.0, float(v))
		"kind", "res":
			o[key] = String(v)
		"a", "f", "dx", "dy":
			_set_at(o, key, v)
	if auto and key != "text":
		o["text"] = auto_text(o)
		if _obj_text.has(i) and is_instance_valid(_obj_text[i]):
			(_obj_text[i] as LineEdit).text = String(o.text)
	if key in ["type", "a", "needs"]:
		_build_objectives()
	_changed()


func _obj_defaults(o: Dictionary) -> void:
	match String(o.type):
		"destroy":
			o["tag"] = _first_tag(true)
		"survive":
			o["secs"] = 300
		"reach":
			o["at"] = {"a": "mid", "d": [0, 0]}
			o["r"] = 6
			o["n"] = 2
		"hold":
			o["at"] = {"a": "mid", "d": [0, 0]}
			o["r"] = 8
			o["secs"] = 60
		"kills":
			o["n"] = 10
		"mission":
			o["kind"] = "raid"
			o["n"] = 1
		"stock":
			o["res"] = "credits"
			o["n"] = 1500


## A tag of the enemy's forces (enemy = true) or of yours; "" when there is none.
func _first_tag(enemy: bool) -> String:
	for a in doc.get("assets", []):
		if String(a.get("tag", "")) != "" and (int(a.get("side", 0)) != 0) == enemy:
			return String(a.tag)
	return ""


## The text an objective gets from its type and numbers.
func auto_text(o: Dictionary) -> String:
	match String(o.get("type", "")):
		"destroy":
			return "Destroy the group '%s'" % String(o.get("tag", "")) if String(o.get("tag", "")) != "" else "Destroy a tagged group"
		"survive":
			return "Hold out for %s" % _dur(int(o.get("secs", 0)))
		"reach":
			return "Bring %d units to %s%s" % [int(o.get("n", 1)), _place_text(o.get("at", {})), _only(o)]
		"hold":
			return "Hold %s for %s%s" % [_place_text(o.get("at", {})), _dur(int(o.get("secs", 0))), _only(o)]
		"kills":
			return "Destroy %d enemy units or structures" % int(o.get("n", 0))
		"mission":
			var kn := String(Ops12.KIND_NAME.get(String(o.get("kind", "")), String(o.get("kind", "")))).to_lower()
			return "Finish a %s mission" % kn if int(o.get("n", 1)) == 1 else "Finish %d %s missions" % [int(o.get("n", 1)), kn]
		"stock":
			return "Have %d %s in hand" % [int(o.get("n", 0)), String(RES_NAMES.get(String(o.get("res", "")), String(o.get("res", "")))).to_lower()]
	return ""


func _only(o: Dictionary) -> String:
	return " (units of '%s' only)" % String(o.tag) if String(o.get("tag", "")) != "" else ""


func _dur(secs: int) -> String:
	if secs >= 60 and secs % 60 == 0:
		return "%d minute%s" % [secs / 60, "" if secs == 60 else "s"]
	return "%d seconds" % secs


func _place_text(at: Dictionary) -> String:
	match String(at.get("a", "own")):
		"own":
			return "your base"
		"foe":
			return "the enemy base"
		"mid":
			return "the centre of the map"
		"line":
			return "the point %d%% of the way to the enemy base" % int(round(float(at.get("f", 0.5)) * 100.0))
	return "?"


# ---------------------------------------------------------------- ways to lose
## Adds a way to lose: "strength" (fewer than n units, or of a tagged group, left) or "lose" (any of a tagged group
## destroyed).
func add_fail(type := "strength") -> void:
	var f := {"id": str((doc.fail as Array).size() + 1), "type": type}
	if type == "lose":
		f["tag"] = _first_tag(false)
	else:
		f["n"] = 1
	f["text"] = fail_text(f)
	doc.fail.append(f)
	_build_fails()
	_changed()


func remove_fail(i: int) -> void:
	if i < 0 or i >= (doc.fail as Array).size():
		return
	doc.fail.remove_at(i)
	_renumber()
	_build_fails()
	_changed()


## Way-to-lose fields: type, text, tag, n.
func set_fail(i: int, key: String, v) -> void:
	if i < 0 or i >= (doc.fail as Array).size():
		return
	var f: Dictionary = doc.fail[i]
	var auto := String(f.get("text", "")) == fail_text(f)
	match key:
		"type":
			for k in f.keys():
				if not (k in ["id", "text"]):
					f.erase(k)
			f["type"] = String(v)
			if String(v) == "lose":
				f["tag"] = _first_tag(false)
			else:
				f["n"] = 1
		"text":
			f["text"] = String(v).strip_edges()
		"tag":
			if String(v) == "" and String(f.type) == "strength":
				f.erase("tag")
			else:
				f["tag"] = String(v)
		"n":
			f["n"] = maxi(1, int(v))
	if auto and key != "text":
		f["text"] = fail_text(f)
		if _fail_text.has(i) and is_instance_valid(_fail_text[i]):
			(_fail_text[i] as LineEdit).text = String(f.text)
	if key == "type":
		_build_fails()
	_changed()


func fail_text(f: Dictionary) -> String:
	if String(f.get("type", "")) == "lose":
		return "Any of the group '%s' is destroyed" % String(f.get("tag", ""))
	if String(f.get("tag", "")) != "":
		return "Fewer than %d of the group '%s' are left" % [int(f.get("n", 1)), String(f.tag)]
	return "Fewer than %d of your units are left" % int(f.get("n", 1))


## Objectives and ways to lose are numbered 1, 2, 3 in list order; "opens after" lists follow the new numbers.
func _renumber() -> void:
	var map := {}
	var k := 1
	for o in doc.objectives:
		map[String(o.get("id", ""))] = str(k)
		k += 1
	for o in doc.objectives:
		o["id"] = map[String(o.get("id", ""))]
		if o.has("needs"):
			var n: Array = []
			for x in o.needs:
				if map.has(String(x)):
					n.append(map[String(x)])
			if n.is_empty():
				o.erase("needs")
			else:
				o["needs"] = n
	k = 1
	for f in doc.fail:
		f["id"] = str(k)
		k += 1


## A worked example (the screenshot run opens it): knock out a command post, then hold the centre.
func load_sample() -> void:
	new_scenario()
	doc["name"] = "Hold the Ford"
	doc["brief"] = "The enemy has put a command post on its side of the river. Knock it out, then hold the middle of the map for a minute. It is winter: the river is frozen and can be crossed anywhere. Keep at least three of your rifle team alive."
	doc["services"] = {"ops": true, "env": {"season": "winter"}}
	doc.sides[0]["credits"] = 1500
	doc["assets"] = [
		{"side": 0, "unit": "rifleman", "n": 6, "at": {"a": "own", "d": [5, 5]}, "tag": "team"},
		{"side": 0, "unit": "at_gunner", "n": 2, "at": {"a": "own", "d": [6, 3]}},
		{"side": 1, "building": "comms_tower", "n": 1, "at": {"a": "own", "d": [-6, -6]}, "tag": "post"},
		{"side": 1, "unit": "mbt", "n": 2, "at": {"a": "line", "f": 0.3, "d": [0, 0]}},
		{"side": 1, "unit": "rifleman", "n": 8, "at": {"a": "own", "d": [-8, -4]}},
	]
	doc["objectives"] = [
		{"id": "1", "type": "destroy", "tag": "post"},
		{"id": "2", "type": "hold", "at": {"a": "mid", "d": [0, 0]}, "r": 8, "secs": 60, "needs": ["1"]},
		{"id": "3", "type": "mission", "kind": "recon", "n": 1, "optional": true,
			"hint": "Select two or more foot soldiers, then open the Missions page of the orders card."},
	]
	for o in doc.objectives:
		o["text"] = auto_text(o)
	doc["fail"] = [{"id": "1", "type": "strength", "n": 3, "tag": "team"}]
	doc.fail[0]["text"] = fail_text(doc.fail[0])
	doc["time_limit"] = 900
	_fill()
	_say("Worked example. Nothing is saved until you press Save.", HT.DIM)


# ================================================================ plain words
## Validation sentences reworded for this screen: objective and way-to-lose numbers instead of ids, page names
## instead of field names.
static func plain(msg: String) -> String:
	var re := RegEx.create_from_string("^Objective '([0-9]+)'")
	msg = re.sub(msg, "Objective $1")
	re = RegEx.create_from_string("^Fail condition '([0-9]+)'")
	msg = re.sub(msg, "Way to lose $1")
	re = RegEx.create_from_string("^Asset '([^']*)'")
	var m := re.search(msg)
	if m != null:
		var id := m.get_string(1)
		var nm := String(Content.unit(id).get("name", Content.building(id).get("name", id)))
		msg = re.sub(msg, "Forces, %s" % nm)
	msg = msg.replace("no asset carries the tag ''.", "pick a tagged group (give a group a tag on the Forces page first).")
	msg = msg.replace("no asset carries the tag", "no group on the Forces page has the tag")
	msg = msg.replace("the scenario must switch special operations on (services.ops).", "switch Special operations on (Match options page).")
	msg = msg.replace("A fail condition", "A way to lose")
	msg = msg.replace("The scenario has no objectives.", "The scenario has no objectives yet (Objectives page).")
	msg = msg.replace("secs and r must be above 0.", "the seconds and the distance must be above 0.")
	msg = msg.replace("secs must be above 0.", "the seconds must be above 0.")
	msg = msg.replace("n must be at least 1 and r above 0.", "the number of units must be at least 1 and the distance above 0.")
	msg = msg.replace("n must be above 0.", "the number must be above 0.")
	msg = msg.replace("res and n are needed.", "pick a resource and an amount above 0.")
	msg = msg.replace("The scenario has no name.", "The scenario has no name (top line).")
	return msg


# ================================================================ filling the controls
func _fill() -> void:
	if _pages == null:
		return
	_quiet = true
	_title.text = String(doc.get("name", ""))
	_seed.value = int(doc.get("seed", 1))
	_diff.select(maxi(0, Gen.difficulties().find(String((doc.get("difficulty", {}) as Dictionary).get("preset", "normal")))))
	_limit.value = int(doc.get("time_limit", 0)) / 60
	_brief.text = String(doc.get("brief", ""))
	_browser.select_key(String(doc.get("map_file", doc.get("map", ""))), false)
	_quiet = false
	_build_sides()
	_build_options()
	_build_forces()
	_build_objectives()
	_build_fails()
	_changed()


func _changed() -> void:
	if _problems == null:
		return
	var p := problems()
	if p.is_empty():
		_problems.text = "No problems: this scenario can be saved and started."
		_problems.add_theme_color_override("font_color", HT.GREEN)
	else:
		var lines: Array = p.slice(0, 5)
		var t := "Problems to fix before it can start:\n- " + "\n- ".join(PackedStringArray(lines))
		if p.size() > 5:
			t += "\n(and %d more)" % (p.size() - 5)
		_problems.text = t
		_problems.add_theme_color_override("font_color", HT.RED)
	_play.disabled = not p.is_empty()
	_show_map_rules()
	_update_preview()


func _build_sides() -> void:
	if _sides_box == null:
		return
	_quiet = true
	_clear(_sides_box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	_sides_box.add_child(head)
	for h in [["", 26], ["Name", 150], ["Faction", 210], ["Stage", 100], ["Team", 90], ["Credits", 110], ["Played by", 200], ["Doctrine", 210]]:
		var l := _lbl(String(h[0]), HT.DIM, 12)
		l.custom_minimum_size = Vector2(float(h[1]), 0)
		head.add_child(l)
	var facs: Array = []
	for f in Content.faction_ids():
		facs.append([String(f), String(Content.faction(String(f)).get("name", f))])
	var docs: Array = [["", "No doctrine"]]
	for dd in SimWorld.Doctrine12.catalogue():
		docs.append([String(dd.id), String(dd.name)])
	var dmap: Dictionary = doc.get("doctrine", {})
	for i in (doc.sides as Array).size():
		var s: Dictionary = doc.sides[i]
		var row := HBoxContainer.new()
		row.name = "Side%d" % i
		row.add_theme_constant_override("separation", 6)
		_sides_box.add_child(row)
		var num := _lbl("%d." % (i + 1), HT.AMBER)
		num.custom_minimum_size = Vector2(26, 0)
		row.add_child(num)
		row.add_child(_edit(String(s.get("name", "")), func(t): set_side(i, "name", t), 150))
		row.add_child(_opt(facs, String(s.get("faction", "")), func(x): set_side(i, "faction", x), 210))
		var stages: Array = []
		for st in G3bData.playable_stages_for(String(s.get("faction", ""))):
			stages.append([int(st), "Stage %d" % int(st)])
		row.add_child(_opt(stages, int(s.get("stage", 8)), func(x): set_side(i, "stage", x), 100))
		var teams: Array = []
		for k in 4:
			teams.append([k, "Team %d" % (k + 1)])
		row.add_child(_opt(teams, int(s.get("team", i)), func(x): set_side(i, "team", x), 90))
		var cr := _spin(0, 100000, 100, int(s.get("credits", 0)), func(x): set_side(i, "credits", int(x)), 110)
		cr.tooltip_text = "Starting credits. Easy and Hard scale yours."
		row.add_child(cr)
		if i == 0:
			var you := _lbl("You", HT.TEXT)
			you.custom_minimum_size = Vector2(200, 0)
			row.add_child(you)
		else:
			row.add_child(_opt([[true, "The computer"], [false, "Nobody (stands still)"]], bool(s.get("ai", true)), func(x): set_side(i, "ai", x), 200))
		var dop := _opt(docs, String(dmap.get(str(i), "")), func(x): set_side(i, "doctrine", x), 210)
		dop.tooltip_text = "A doctrine makes one arm of this side better and another worse for the whole match."
		row.add_child(dop)
		if i >= 2:
			row.add_child(_button("Remove", func(): remove_side(i), 90))
	_quiet = false


func _build_options() -> void:
	if _options_box == null:
		return
	_quiet = true
	_clear(_options_box)
	_options_box.add_child(_lbl("MATCH OPTIONS: the rules this scenario is played with. Doctrines are set per side on the Map and sides page.", HT.DIM, 12))
	var sv: Dictionary = doc.get("services", {})
	var env: Dictionary = sv.get("env", {})
	var modes: Dictionary = Content.rules().get("g12_supply", {})
	var sup: Array = []
	for m in modes:
		sup.append([String(m), String(modes[m].get("name", String(m).capitalize()))])
	_option_row("Supply cap", _opt(sup, String(sv.get("supply", "standard")), func(x): set_option("supply", x), 220),
		"Standard: build depots to raise the supply cap. High: every side can field 400 supply without depots. No cap: no limit for you; computer sides stop at 400.", "OptSupply")
	_option_row("Season", _opt(SEASONS, String(env.get("season", "summer")), func(x): set_option("season", x), 220),
		"Winter: rivers freeze and can be crossed anywhere. Mud season: vehicles are slow off roads. Storm season: in a storm aircraft take no new orders and everyone sees less.", "OptSeason")
	var clock := _check("", bool(env.get("clock", false)), func(x): set_option("clock", x))
	_option_row("Day and night", clock, "The match runs through day, dusk, night and dawn. At night soldiers without night vision shoot worse unless lit.", "OptClock")
	for sw in SWITCHES:
		var c := _check("", bool(sv.get(String(sw[0]), false)), func(x): set_option(String(sw[0]), x))
		_option_row(String(sw[1]), c, String(sw[2]), "Opt_" + String(sw[0]))
	_quiet = false


func _option_row(label: String, w: Control, text: String, nm: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_options_box.add_child(row)
	var l := _lbl(label, HT.TEXT, 14)
	l.custom_minimum_size = Vector2(170, 0)
	row.add_child(l)
	w.name = nm
	w.custom_minimum_size.x = maxf(w.custom_minimum_size.x, 220)
	row.add_child(w)
	var t := _lbl(text, HT.DIM, 12)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(620, 0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)


func _side_items() -> Array:
	var out: Array = []
	for k in (doc.sides as Array).size():
		out.append([k, "%d. %s" % [k + 1, String(doc.sides[k].get("name", ""))]])
	return out


## "your base" for side 0, "Opposition's base" for another side.
func _base_of(k: int) -> String:
	if k == 0:
		return "Your base"
	var nm := String(doc.sides[k].get("name", "")) if k < (doc.sides as Array).size() else ""
	return "%s's base" % (nm if nm != "" else "Side %d" % (k + 1))


## Place names as the sim reads them for a side: "own" is that side's base, "foe" the base it faces.
func _anchor_items(side: int) -> Array:
	var other := 1 if side == 0 else 0
	return [["own", _base_of(side)], ["foe", _base_of(other)], ["mid", "Centre of the map"],
		["line", "From %s towards %s" % [_base_of(side).to_lower() if side == 0 else _base_of(side), "yours" if other == 0 else _base_of(other).trim_suffix(" base")]]]


func _build_forces() -> void:
	if _forces_box == null:
		return
	_quiet = true
	_clear(_forces_box)
	if (doc.assets as Array).is_empty():
		_forces_box.add_child(_lbl("No forces placed yet: each side starts with its base only.", HT.DIM, 13))
	for i in (doc.assets as Array).size():
		var a: Dictionary = doc.assets[i]
		var side := clampi(int(a.get("side", 0)), 0, maxi(0, (doc.sides as Array).size() - 1))
		var kind := "building" if a.has("building") else "unit"
		var box := VBoxContainer.new()
		box.name = "Force%d" % i
		box.add_theme_constant_override("separation", 2)
		_forces_box.add_child(box)
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 6)
		box.add_child(r1)
		var num := _lbl("%d." % (i + 1), HT.AMBER)
		num.custom_minimum_size = Vector2(26, 0)
		r1.add_child(num)
		r1.add_child(_opt(_side_items(), side, func(x): set_asset(i, "side", x), 170))
		r1.add_child(_opt([["unit", "Units"], ["building", "Building"]], kind, func(x): set_asset(i, "kind", x), 110))
		var pal := _palette(side)
		var defs: Array = []
		for id in (pal.units if kind == "unit" else pal.buildings):
			defs.append([String(id), String((Content.unit(String(id)) if kind == "unit" else Content.building(String(id))).get("name", id))])
		var cur := String(a.get(kind, ""))
		var found := false
		for d in defs:
			if String(d[0]) == cur:
				found = true
		if not found and cur != "":
			var cd: Dictionary = Content.unit(cur) if kind == "unit" else Content.building(cur)
			defs.append([cur, "%s (another faction or stage)" % String(cd.get("name", cur))])
		r1.add_child(_opt(defs, cur, func(x): set_asset(i, "def", x), 240))
		r1.add_child(_lbl("Number"))
		r1.add_child(_spin(1, 60, 1, int(a.get("n", 1)), func(x): set_asset(i, "n", int(x)), 80))
		r1.add_child(_lbl("Tag"))
		var tg := _edit(String(a.get("tag", "")), func(t): set_asset(i, "tag", t), 140)
		tg.placeholder_text = "no tag"
		tg.tooltip_text = "A short name for this group, so an objective can ask for it to be destroyed, kept alive or brought somewhere."
		r1.add_child(tg)
		var pk := _button("Place on map", func(): pick_for(i), 120)
		pk.name = "PlaceOnMap%d" % i
		pk.tooltip_text = "Then click the map on the right: the force is placed at that cell (the centre of the map, moved as many cells as it takes)."
		r1.add_child(pk)
		r1.add_child(_button("Remove", func(): remove_asset(i), 90))
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 6)
		box.add_child(r2)
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(26, 0)
		r2.add_child(pad)
		_place_widgets(r2, a.get("at", {}), side, func(k, x): set_asset(i, k, x))
		box.add_child(HSeparator.new())
	_quiet = false


# ---------------------------------------------------------------- placing forces on the map
## The map the scenario is played on, as the match makes it: a Map Editor file as read, a built-in map generated
## with the scenario's seed. {} when it cannot be made.
func map_now() -> Dictionary:
	var mf := String(doc.get("map_file", ""))
	var key := ("f:" + mf) if mf != "" else "b:%s|%d" % [String(doc.get("map", "")), int(doc.get("seed", 1))]
	if not _maps.has(key):
		var m: Dictionary = {}
		if mf != "":
			var r: Dictionary = MapIO.read(mf)
			m = r.get("map", {})
		elif MapGen.has_map(String(doc.get("map", ""))):
			m = MapGen.generate(int(doc.get("seed", 1)), String(doc.map))
		_maps[key] = m
	return _maps[key]


## The cell an `at` names for a side on map m, as Scenario12.point works it out in the match.
func cell_of(m: Dictionary, at: Dictionary, side: int) -> Vector2i:
	var w := int(m.get("w", 0))
	var h := int(m.get("h", 0))
	var n := maxi(1, (doc.sides as Array).size())
	var own := Vector2(w / 2, h / 2)
	var foe := own
	if not (m.get("spawns", []) as Array).is_empty():
		own = Vector2(MapGen.spawn_for(m, side, n))
		foe = Vector2(MapGen.spawn_for(m, 1 if side == 0 else 0, n))
	var p := own
	match String(at.get("a", "own")):
		"foe": p = foe
		"mid": p = Vector2(w / 2, h / 2)
		"line": p = own.lerp(foe, float(at.get("f", 0.5)))
	var dd: Array = at.get("d", [0, 0])
	p += Vector2(float(dd[0]), float(dd[1]))
	return Vector2i(int(clampf(p.x, 2.0, float(w) - 3.0)), int(clampf(p.y, 2.0, float(h) - 3.0)))


## Picks the force a click on the map places (-1: none).
func pick_for(i: int) -> void:
	_pick = i if i >= 0 and i < (doc.assets as Array).size() else -1
	_update_preview()


## Places force i at a cell of the map: the centre of the map, moved as many cells right and down as it takes, so
## the match puts it exactly there on this map.
func place_at_cell(i: int, cell: Vector2i) -> void:
	var m := map_now()
	if i < 0 or i >= (doc.assets as Array).size() or m.is_empty():
		return
	var w := int(m.w)
	var h := int(m.h)
	cell = Vector2i(clampi(cell.x, 2, w - 3), clampi(cell.y, 2, h - 3))
	doc.assets[i]["at"] = {"a": "mid", "d": [cell.x - w / 2, cell.y - h / 2]}
	_pick = -1
	_build_forces()
	_changed()
	_say("Force %d placed at cell %d, %d." % [i + 1, cell.x, cell.y], HT.DIM)


## The map cell under a point of the map picture (its own coordinates), or (-1, -1) off the map.
func preview_cell(pos: Vector2) -> Vector2i:
	var m := map_now()
	if _preview == null or _preview.texture == null or m.is_empty():
		return Vector2i(-1, -1)
	var ts := Vector2(_preview.texture.get_size())
	var cs := _preview.size if _preview.size.x > 0.0 else _preview.custom_minimum_size
	var s := minf(cs.x / ts.x, cs.y / ts.y)
	var q := (pos - (cs - ts * s) * 0.5) / s
	if q.x < 0.0 or q.y < 0.0 or q.x >= ts.x or q.y >= ts.y:
		return Vector2i(-1, -1)
	return Vector2i(int(q.x * float(m.w) / ts.x), int(q.y * float(m.h) / ts.y))


func _on_preview_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _pick >= 0:
		var c := preview_cell(ev.position)
		if c.x >= 0:
			place_at_cell(_pick, c)


## Redraws the map picture: the map with its player starts, every force as a small square where the match puts it.
func _update_preview() -> void:
	if _preview == null:
		return
	var m := map_now()
	if m.is_empty():
		_preview.texture = null
		_pick_lbl.text = "The map cannot be shown."
		return
	var starts: Array = []
	for i in (doc.sides as Array).size():
		starts.append(MapGen.spawn_for(m, i, (doc.sides as Array).size()))
	var img: Image = EdS.thumbnail(m, starts, 256).get_image()
	var k := float(img.get_width()) / float(m.w)
	for i in (doc.assets as Array).size():
		var a: Dictionary = doc.assets[i]
		var c := cell_of(m, a.get("at", {}), int(a.get("side", 0)))
		var col := HT.AMBER if i == _pick else (HT.GREEN if int(a.get("side", 0)) == 0 else HT.RED)
		var q := Vector2i(int((c.x + 0.5) * k), int((c.y + 0.5) * k))
		img.fill_rect(Rect2i(q - Vector2i(3, 3), Vector2i(7, 7)), Color.BLACK)
		img.fill_rect(Rect2i(q - Vector2i(2, 2), Vector2i(5, 5)), col)
	_preview.texture = ImageTexture.create_from_image(img)
	if _pick >= 0:
		var a: Dictionary = doc.assets[_pick]
		var what := String(a.get("unit", a.get("building", "")))
		var nm := String((Content.unit(what) if a.has("unit") else Content.building(what)).get("name", what))
		_pick_lbl.text = "Click the map to place force %d (%d x %s)." % [_pick + 1, int(a.get("n", 1)), nm]
		_pick_lbl.add_theme_color_override("font_color", HT.AMBER)
	else:
		_pick_lbl.text = "MAP: %d x %d cells. Press Place on map beside a force, then click where it should start." % [int(m.w), int(m.h)]
		_pick_lbl.add_theme_color_override("font_color", HT.DIM)


func _place_widgets(parent: Control, at: Dictionary, side: int, cb: Callable, label := "Placed at") -> void:
	parent.add_child(_lbl(label))
	var anchor := String(at.get("a", "own"))
	parent.add_child(_opt(_anchor_items(side), anchor, func(x): cb.call("a", x), 330))
	if anchor == "line":
		parent.add_child(_lbl("How far (%)"))
		var f := _spin(0, 100, 5, int(round(float(at.get("f", 0.5)) * 100.0)), func(x): cb.call("f", float(x) / 100.0), 80)
		f.tooltip_text = "0 % is the first base, 100 % the second."
		parent.add_child(f)
	var d: Array = at.get("d", [0, 0])
	parent.add_child(_lbl("moved"))
	parent.add_child(_spin(-250, 250, 1, int(d[0]) if d.size() > 0 else 0, func(x): cb.call("dx", int(x)), 80))
	parent.add_child(_lbl("right,"))
	parent.add_child(_spin(-250, 250, 1, int(d[1]) if d.size() > 1 else 0, func(x): cb.call("dy", int(x)), 80))
	parent.add_child(_lbl("down (cells)"))


func _tag_opt(cur: String, any_text: String, cb: Callable) -> OptionButton:
	var items: Array = []
	var t := tags()
	if any_text != "":
		items.append(["", any_text])
	elif cur == "" or t.is_empty():
		items.append(["", "(pick a group)" if not t.is_empty() else "(no tagged group yet: tag one on the Forces page)"])
	for x in t:
		items.append([String(x), "'%s'" % String(x)])
	if cur != "" and not t.has(cur):
		items.append([cur, "'%s' (no group has this tag)" % cur])
	return _opt(items, cur, cb, 230)


func _build_objectives() -> void:
	if _obj_box == null:
		return
	_quiet = true
	_clear(_obj_box)
	_obj_text.clear()
	if (doc.objectives as Array).is_empty():
		_obj_box.add_child(_lbl("No objectives yet. Pick a kind below and press Add objective.", HT.DIM, 13))
	var types: Array = []
	for t in OBJ_TYPES:
		types.append([t, OBJ_NAMES[t]])
	for i in (doc.objectives as Array).size():
		var o: Dictionary = doc.objectives[i]
		var box := VBoxContainer.new()
		box.name = "Objective%d" % i
		box.add_theme_constant_override("separation", 2)
		_obj_box.add_child(box)
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 6)
		box.add_child(r1)
		var num := _lbl("%s." % String(o.get("id", "")), HT.AMBER)
		num.custom_minimum_size = Vector2(26, 0)
		r1.add_child(num)
		r1.add_child(_opt(types, String(o.get("type", "")), func(x): set_objective(i, "type", x), 280))
		var te := _edit(String(o.get("text", "")), func(t): set_objective(i, "text", t), 300)
		te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		te.tooltip_text = "What the player reads on the Scenarios screen and on the objective list in the match."
		_obj_text[i] = te
		r1.add_child(te)
		r1.add_child(_check("Optional", bool(o.get("optional", false)), func(x): set_objective(i, "optional", x)))
		r1.add_child(_needs_button(i, o))
		r1.add_child(_button("Remove", func(): remove_objective(i), 90))
		var r2 := HFlowContainer.new()
		r2.add_theme_constant_override("h_separation", 6)
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(26, 0)
		r2.add_child(pad)
		box.add_child(r2)
		match String(o.get("type", "")):
			"destroy":
				r2.add_child(_lbl("Group to destroy"))
				r2.add_child(_tag_opt(String(o.get("tag", "")), "", func(x): set_objective(i, "tag", x)))
			"survive":
				r2.add_child(_lbl("Seconds"))
				r2.add_child(_spin(0, 36000, 10, int(o.get("secs", 300)), func(x): set_objective(i, "secs", int(x)), 100))
			"reach", "hold":
				_place_widgets(r2, o.get("at", {}), 0, func(k, x): set_objective(i, k, x), "Where")
				r2.add_child(_gap())
				r2.add_child(_lbl("Radius (cells)"))
				r2.add_child(_spin(1, 60, 1, float(o.get("r", 6)), func(x): set_objective(i, "r", x), 80))
				r2.add_child(_gap())
				if String(o.type) == "reach":
					r2.add_child(_lbl("Units needed"))
					r2.add_child(_spin(1, 200, 1, int(o.get("n", 1)), func(x): set_objective(i, "n", int(x)), 80))
				else:
					r2.add_child(_lbl("Seconds to hold"))
					r2.add_child(_spin(0, 36000, 10, int(o.get("secs", 60)), func(x): set_objective(i, "secs", int(x)), 100))
				r2.add_child(_gap())
				r2.add_child(_lbl("Units that count"))
				r2.add_child(_tag_opt(String(o.get("tag", "")), "Any of your units", func(x): set_objective(i, "tag", x)))
			"kills":
				r2.add_child(_lbl("Enemy units or structures to destroy"))
				r2.add_child(_spin(1, 1000, 1, int(o.get("n", 10)), func(x): set_objective(i, "n", int(x)), 90))
			"mission":
				var kinds: Array = []
				for k in Ops12.KINDS:
					kinds.append([String(k), String(Ops12.KIND_NAME.get(k, k))])
				r2.add_child(_lbl("Mission"))
				r2.add_child(_opt(kinds, String(o.get("kind", "raid")), func(x): set_objective(i, "kind", x), 180))
				r2.add_child(_lbl("How many"))
				r2.add_child(_spin(1, 20, 1, int(o.get("n", 1)), func(x): set_objective(i, "n", int(x)), 80))
			"stock":
				var res: Array = []
				for k in SimWorld.LEDGER_KEYS:
					res.append([String(k), String(RES_NAMES.get(k, String(k).capitalize()))])
				r2.add_child(_lbl("Resource"))
				r2.add_child(_opt(res, String(o.get("res", "credits")), func(x): set_objective(i, "res", x), 160))
				r2.add_child(_lbl("Amount"))
				r2.add_child(_spin(0, 100000, 50, int(o.get("n", 1500)), func(x): set_objective(i, "n", int(x)), 110))
		var r3 := HBoxContainer.new()
		r3.add_theme_constant_override("separation", 6)
		box.add_child(r3)
		var pad3 := Control.new()
		pad3.custom_minimum_size = Vector2(26, 0)
		r3.add_child(pad3)
		r3.add_child(_lbl("Hint"))
		var he := _edit(String(o.get("hint", "")), func(t): set_objective(i, "hint", t), 300)
		he.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		he.placeholder_text = "optional: a tip shown under the objective during the match"
		r3.add_child(he)
		box.add_child(HSeparator.new())
	_quiet = false


func _needs_button(i: int, o: Dictionary) -> MenuButton:
	var mb := MenuButton.new()
	mb.name = "Needs%d" % i
	mb.flat = false
	mb.custom_minimum_size = Vector2(230, 0)
	var needs: Array = o.get("needs", [])
	mb.text = "Opens at the start" if needs.is_empty() else "Opens after objective %s" % ", ".join(PackedStringArray(needs))
	mb.tooltip_text = "An objective can wait until others are done. Pick the ones it waits for."
	var pop := mb.get_popup()
	for other in doc.objectives:
		var oid := String(other.get("id", ""))
		if oid == String(o.get("id", "")):
			continue
		pop.add_check_item("After %s. %s" % [oid, String(other.get("text", ""))])
		pop.set_item_checked(pop.item_count - 1, needs.has(oid))
		pop.set_item_metadata(pop.item_count - 1, oid)
	mb.disabled = pop.item_count == 0
	pop.index_pressed.connect(func(idx: int):
		var oid := String(pop.get_item_metadata(idx))
		var cur: Array = (doc.objectives[i].get("needs", []) as Array).duplicate()
		if cur.has(oid):
			cur.erase(oid)
		else:
			cur.append(oid)
		set_objective(i, "needs", cur))
	return mb


func _build_fails() -> void:
	if _fail_box == null:
		return
	_quiet = true
	_clear(_fail_box)
	_fail_text.clear()
	var types: Array = []
	for t in FAIL_TYPES:
		types.append([t, FAIL_NAMES[t]])
	for i in (doc.fail as Array).size():
		var f: Dictionary = doc.fail[i]
		var row := HBoxContainer.new()
		row.name = "Fail%d" % i
		row.add_theme_constant_override("separation", 6)
		_fail_box.add_child(row)
		var num := _lbl("%s." % String(f.get("id", "")), HT.RED)
		num.custom_minimum_size = Vector2(26, 0)
		row.add_child(num)
		row.add_child(_opt(types, String(f.get("type", "")), func(x): set_fail(i, "type", x), 260))
		var te := _edit(String(f.get("text", "")), func(t): set_fail(i, "text", t), 280)
		te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_fail_text[i] = te
		row.add_child(te)
		if String(f.get("type", "")) == "lose":
			row.add_child(_lbl("Group"))
			row.add_child(_tag_opt(String(f.get("tag", "")), "", func(x): set_fail(i, "tag", x)))
		else:
			row.add_child(_lbl("Fewer than"))
			row.add_child(_spin(1, 500, 1, int(f.get("n", 1)), func(x): set_fail(i, "n", int(x)), 80))
			row.add_child(_lbl("of"))
			row.add_child(_tag_opt(String(f.get("tag", "")), "All your units", func(x): set_fail(i, "tag", x)))
		row.add_child(_button("Remove", func(): remove_fail(i), 90))
	_quiet = false


# ================================================================ small widgets
func _page(title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pages.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 8)
	sc.add_child(m)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	m.add_child(box)
	return box


func _gap() -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(14, 0)
	return g


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _say(t: String, c: Color) -> void:
	if _status != null:
		_status.text = t
		_status.add_theme_color_override("font_color", c)


func _fire(v, cb: Callable) -> void:
	if not _quiet:
		cb.call(v)


func _lbl(t: String, c: Color = HT.DIM, size: int = 13) -> Label:
	return HT.make_label(t, c, size)


func _edit(text: String, cb: Callable, w: float) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.custom_minimum_size = Vector2(w, 0)
	e.text_changed.connect(_fire.bind(cb))
	return e


func _spin(lo: float, hi: float, step: float, val: float, cb: Callable, w: float) -> SpinBox:
	var sb := SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.step = step
	sb.value = val
	sb.custom_minimum_size = Vector2(w, 0)
	sb.value_changed.connect(_fire.bind(cb))
	return sb


## items: [[value, text], ...]. A value not in the list is shown as its own entry rather than lost.
func _opt(items: Array, cur, cb: Callable, w: float = 0.0) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.fit_to_longest_item = false
	o.clip_text = true
	if w > 0.0:
		o.custom_minimum_size = Vector2(w, 0)
	var vals: Array = []
	var sel := -1
	for it in items:
		o.add_item(String(it[1]))
		vals.append(it[0])
		if str(it[0]) == str(cur):
			sel = vals.size() - 1
	if sel < 0 and cur != null and str(cur) != "":
		o.add_item(str(cur))
		vals.append(cur)
		sel = vals.size() - 1
	o.select(maxi(0, sel))
	o.item_selected.connect(func(k: int): _fire(vals[k], cb))
	return o


func _check(text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(_fire.bind(cb))
	return c


func _button(text: String, cb: Callable, w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 34)
	b.pressed.connect(cb)
	return b
