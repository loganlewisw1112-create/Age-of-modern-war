extends VBoxContainer
## G3a skirmish slots (owner: UI3). Contract: docs/CONTRACTS_G3a.md section 6.
## 2-4 slots: slot 0 is the human player, slots 1-3 are AI or closed. Each open slot sets
## faction (blurb shown under the row), team, colour, starting credits and AI difficulty.
## Built in code; call build() once, then apply(cfg, stage) writes cfg.sides (+ cfg.economy is
## set by the economy picker here as well). Emits `changed` on every edit.

signal changed

const HT = preload("res://presentation/hud/hud_theme.gd")
const G3bData = preload("res://presentation/hud/g3b_data.gd")  # G3b (UI4): per-side stage
const EXTRA_COLORS := ["#8a63b5", "#3a9fa5", "#c7c7bd", "#d07a9a"]
const SLOT_COUNT := 4
const Browser = preload("res://presentation/editor/ed2_map_browser.gd")  # G4e (ED2): built-in + custom maps
const S = preload("res://presentation/editor/ed2_scenario.gd")
const MapIO = preload("res://sim/map_io.gd")

var slots: Array = []        # [{kind, faction, blurb, team, color, credits, diff, swatch}]
var economy: OptionButton
var start_stock: OptionButton  # owner 2026-10-26: start with up to 50k of every resource
var supply: OptionButton       # G12: supply cap mode (rules.g12_supply): standard, high, no cap
var director_adapt: CheckButton
var careers: CheckButton         # G12: named soldiers and careers (cfg.careers)
var depth: CheckButton           # G12: soldier depth (cfg.depth)
var ops: CheckButton             # G12: special operations missions (cfg.ops)
var land: CheckButton            # G12: land use (cfg.land)
var tactical: CheckButton        # G12: tactical AI (cfg.tactical_ai)
var languages: CheckButton       # G12 close-out: enemy languages (cfg.languages)
var ecology: CheckButton         # G12 close-out: ecology (cfg.ecology)
var doctrine: OptionButton       # G12: your doctrine (cfg.doctrine["0"])
var _doctrine_ids: Array = [""]
var season: OptionButton         # G12: season (cfg.env.season)
var clock: CheckButton           # G12: day and night (cfg.env.clock)
const START_STOCK := [-1, 1000, 5000, 10000, 25000, 50000]  # -1 = the standard start package (cfg.start_stock)
var faction_ids: Array = []
var colors: Array = []        # html strings
var diffs: Array = []
var econs: Array = []
var stage_ids: Array = []      # G3b: playable stage ids (stages.json playable_now)
var browser: HBoxContainer     # G4e (ED2): ed2_map_browser.gd
var menu: Node = null          # main_menu.gd (found in _ready): its MapOption stays in sync
var _syncing := false


func build() -> void:
	add_theme_constant_override("separation", 4)
	faction_ids = Content.faction_ids()
	colors = []
	for c in Content.rules().get("team_colors", []):
		colors.append(String(c))
	for c in EXTRA_COLORS:
		if not colors.has(c):
			colors.append(c)
	diffs = []
	for d in Content.rules().get("ai_difficulties", {}):
		diffs.append(String(d))
	stage_ids = G3bData.playable_stages()
	econs = []
	for e in Content.rules().get("economy_profiles", {}):
		econs.append(String(e))
	browser = Browser.new()
	browser.name = "ED2MapBrowser"
	add_child(browser)
	browser.build()
	browser.picked.connect(_on_map_picked)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	add_child(head)
	for h in [["", 22], ["Player", 92], ["Faction", 190], ["Stage", 150], ["Team", 86], ["Colour", 80], ["Credits", 104], ["AI level", 92]]:
		var l := HT.make_label(String(h[0]), HT.DIM, 13)
		l.custom_minimum_size = Vector2(float(h[1]), 0)
		head.add_child(l)
	var start_cr := int(Content.rules().get("defaults", {}).get("starting_credits", 2500))
	var def_diff := String(Content.rules().get("defaults", {}).get("ai_difficulty", "normal"))
	for i in SLOT_COUNT:
		slots.append(_make_slot(i, start_cr, def_diff))
	var er := HBoxContainer.new()
	er.add_theme_constant_override("separation", 8)
	add_child(er)
	er.add_child(HT.make_label("Economy", HT.DIM, 14))
	economy = OptionButton.new()
	economy.name = "EconomyOption"
	var profiles: Dictionary = Content.rules().get("economy_profiles", {})
	for e in econs:
		economy.add_item(String(profiles[e].get("name", String(e).capitalize())))
	economy.select(maxi(0, econs.find("standard")))
	economy.item_selected.connect(_emit)
	er.add_child(economy)
	er.add_child(HT.make_label("Starting resources", HT.DIM, 14))
	start_stock = OptionButton.new()
	start_stock.name = "StartStockOption"
	start_stock.tooltip_text = "Salvage, ore, fuel and ammo every side starts with (credits are set per side above)"
	for v in START_STOCK:
		start_stock.add_item("Standard" if int(v) < 0 else "%dk each" % (int(v) / 1000))
	start_stock.select(0)
	start_stock.item_selected.connect(_emit)
	er.add_child(start_stock)
	er.add_child(HT.make_label("Supply cap", HT.DIM, 14))
	supply = OptionButton.new()
	supply.name = "SupplyOption"
	supply.tooltip_text = "Standard: build depots to raise your supply cap. High: every side can field 400 supply without depots. No cap: you have no limit; AI sides stop at 400 so the match keeps running smoothly."
	var modes: Dictionary = Content.rules().get("g12_supply", {})
	for m in modes:
		supply.add_item(String(modes[m].get("name", String(m).capitalize())))
		supply.set_item_metadata(supply.item_count - 1, String(m))
	supply.select(0)
	supply.item_selected.connect(_emit)
	er.add_child(supply)
	careers = CheckButton.new()
	careers.name = "CareersToggle"
	careers.text = "Named soldiers"
	careers.button_pressed = true
	careers.tooltip_text = "Every human foot soldier has a name and a record: kills, rank, and a roll of the notable soldiers who fell."
	careers.toggled.connect(_emit)
	er.add_child(careers)
	# G12: the slice 7-10 options sit on their own wrapping row so the menu fits at 1280 wide.
	var er2 := HFlowContainer.new()
	er2.name = "G12Options"
	er2.add_theme_constant_override("h_separation", 10)
	er2.add_theme_constant_override("v_separation", 4)
	add_child(er2)
	season = OptionButton.new()
	season.name = "SeasonOption"
	for nm in ["Summer", "Winter: frozen rivers", "Mud season: slow off road", "Storm season: aircraft grounded"]:
		season.add_item(nm)
	season.tooltip_text = "Winter: rivers freeze and can be crossed anywhere. Mud season: vehicles are slow off roads. Storm season: storms come and go; in a storm aircraft take no new orders and everyone sees less."
	season.item_selected.connect(_emit)
	er2.add_child(season)
	clock = CheckButton.new()
	clock.name = "ClockToggle"
	clock.text = "Day and night"
	clock.button_pressed = false
	clock.tooltip_text = "The match runs through day, dusk, night and dawn. At night soldiers without night vision shoot worse unless lit."
	clock.toggled.connect(_emit)
	er2.add_child(clock)
	depth = CheckButton.new()
	depth.name = "DepthToggle"
	depth.text = "Soldier depth"
	depth.button_pressed = false
	depth.tooltip_text = "Training courses, readiness and bunks, base threat states, close-quarters and breaching, shooter and spotter teams, kits and upgrades. Orders are on the Soldiers page of the orders card."
	depth.toggled.connect(_emit)
	er2.add_child(depth)
	ops = CheckButton.new()
	ops.name = "OpsToggle"
	ops.text = "Special operations"
	ops.button_pressed = false
	ops.tooltip_text = "Small parties of foot soldiers can be sent on raids, sabotage jobs and reconnaissance. Orders are on the Missions page of the orders card."
	ops.toggled.connect(_emit)
	er2.add_child(ops)
	land = CheckButton.new()
	land.name = "LandToggle"
	land.text = "Land use"
	land.button_pressed = false
	land.tooltip_text = "Timber yards and farms. Each human side can build a wood building: its vehicle cuts woodland and two work crews saw the logs into timber, which every other building then costs too (Machine has none). Supply depots can be turned into farmsteads on the Land page of the orders card. Woodland grows back; farms depend on the ground and the season."
	land.toggled.connect(_emit)
	er2.add_child(land)
	tactical = CheckButton.new()
	tactical.name = "TacticalToggle"
	tactical.text = "Tactical AI"
	tactical.button_pressed = false
	tactical.tooltip_text = "Computer sides pull badly hurt units back, concentrate fire on a hurt enemy, and use special operations and farms when those are switched on."
	tactical.toggled.connect(_emit)
	er2.add_child(tactical)
	languages = CheckButton.new()   # G12 close-out
	languages.name = "LanguagesToggle"
	languages.text = "Enemy languages"
	languages.button_pressed = false
	languages.tooltip_text = "Shadow Coalition and Machine units speak their own languages, with English subtitles. Near their units you intercept their talk in the message log and learn more of it with every line heard and every unit of theirs destroyed."
	languages.toggled.connect(_emit)
	er2.add_child(languages)
	ecology = CheckButton.new()   # G12 close-out
	ecology.name = "EcologyToggle"
	ecology.text = "Ecology"
	ecology.button_pressed = false
	ecology.tooltip_text = "Plants and wildlife live in every region of the map. Shelling, fighting and wrecks strip them; with land use on, stripped ground farms and regrows timber worse. F8 in the match shows the ecology map."
	ecology.toggled.connect(_emit)
	er2.add_child(ecology)
	doctrine = OptionButton.new()
	doctrine.name = "DoctrineOption"
	doctrine.add_item("No doctrine")
	var dtip := "Your side's doctrine for the whole match. Each makes one arm better and another worse."
	for dd in SimWorld.Doctrine12.catalogue():
		doctrine.add_item("Doctrine: " + String(dd.name))
		_doctrine_ids.append(String(dd.id))
		dtip += "
%s: %s" % [String(dd.name), String(dd.text)]
	doctrine.tooltip_text = dtip
	doctrine.item_selected.connect(_emit)
	er2.add_child(doctrine)
	director_adapt = CheckButton.new()
	director_adapt.name = "DirectorAdaptToggle"
	director_adapt.text = "Adaptive Machine director"
	director_adapt.tooltip_text = "Machine siege composition reacts to observed weapon use; normal resource and unit caps still apply."
	director_adapt.toggled.connect(_emit)
	er2.add_child(director_adapt)
	_refresh_rows()


func _make_slot(i: int, start_cr: int, def_diff: String) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var sw := ColorRect.new()
	sw.custom_minimum_size = Vector2(22, 22)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sw)
	var kind := OptionButton.new()
	kind.name = "Slot%dKind" % i
	kind.custom_minimum_size = Vector2(92, 0)
	if i == 0:
		kind.add_item("You")
		kind.disabled = true
	else:
		kind.add_item("AI")
		kind.add_item("Closed")
		kind.select(0 if i == 1 else 1)
	kind.item_selected.connect(_emit)
	row.add_child(kind)
	var fac := OptionButton.new()
	fac.name = "Slot%dFaction" % i
	fac.custom_minimum_size = Vector2(190, 0)
	for fid in faction_ids:
		var fd: Dictionary = Content.faction(String(fid))
		fac.add_item("%s (%s)" % [String(fd.get("name", fid)), String(fd.get("archetype", ""))])
	fac.select(maxi(0, faction_ids.find("human_a")))
	fac.item_selected.connect(func(_idx: int) -> void: _on_faction_changed(i))
	row.add_child(fac)
	# G3b/G10: stage list is faction-specific (Coalition 1–13; others keep playable_now)
	var stg := OptionButton.new()
	stg.name = "Slot%dStage" % i
	stg.custom_minimum_size = Vector2(150, 0)
	stg.tooltip_text = "Starting stage for this side. Higher stages unlock newer units; lower stages advance through research and gates."
	stg.item_selected.connect(_emit)
	row.add_child(stg)
	var team := OptionButton.new()
	team.name = "Slot%dTeam" % i
	team.custom_minimum_size = Vector2(86, 0)
	for t in SLOT_COUNT:
		team.add_item("Team %d" % (t + 1))
	team.select(i)
	team.item_selected.connect(_emit)
	row.add_child(team)
	var col := OptionButton.new()
	col.name = "Slot%dColor" % i
	col.custom_minimum_size = Vector2(80, 0)
	for c in colors:
		col.add_icon_item(_swatch_tex(Color.html(String(c))), "")
	col.select(i % colors.size())
	col.item_selected.connect(_emit)
	row.add_child(col)
	var cr := SpinBox.new()
	cr.name = "Slot%dCredits" % i
	cr.custom_minimum_size = Vector2(104, 0)
	cr.min_value = 0
	cr.max_value = 50000
	cr.step = 500
	cr.value = start_cr
	cr.value_changed.connect(_emit)
	row.add_child(cr)
	var diff := OptionButton.new()
	diff.name = "Slot%dDiff" % i
	diff.custom_minimum_size = Vector2(92, 0)
	for d in diffs:
		diff.add_item(String(d).capitalize())
	diff.select(maxi(0, diffs.find(def_diff)))
	diff.disabled = i == 0
	diff.item_selected.connect(_emit)
	row.add_child(diff)
	var blurb := HT.make_label("", HT.DIM, 12)
	blurb.custom_minimum_size = Vector2(0, 16)
	box.add_child(blurb)
	# G5 (UI5a): dense form row at 13 px, so 8 columns fit a 1024-px canvas with any typeface
	for c in row.get_children():
		if c is Button or c is SpinBox or c is LineEdit:
			(c as Control).add_theme_font_size_override("font_size", 13)
		if c is SpinBox:
			(c as SpinBox).get_line_edit().add_theme_font_size_override("font_size", 13)
	var slot := {"kind": kind, "faction": fac, "stage": stg, "team": team, "color": col, "credits": cr, "diff": diff,
		"blurb": blurb, "swatch": sw, "row": row, "stage_ids": []}
	_fill_stage_options(slot, "human_a", 8)
	return slot


func _swatch_tex(c: Color) -> Texture2D:
	var img := Image.create(28, 14, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


func _emit(_v: Variant = null) -> void:
	_refresh_rows()
	changed.emit()


## G10: rebuild this slot's stage OptionButton from the faction's playable stage list.
func _on_faction_changed(i: int) -> void:
	if i < 0 or i >= slots.size():
		return
	var s: Dictionary = slots[i]
	var fid: String = faction_ids[maxi(0, s.faction.selected)]
	var cur := slot_stage(i, 8)
	_fill_stage_options(s, fid, cur)
	_emit()


func _fill_stage_options(s: Dictionary, faction_id: String, prefer_stage: int) -> void:
	var stg: OptionButton = s.stage
	var ids: Array = G3bData.playable_stages_for(faction_id)
	s.stage_ids = ids
	var keep := prefer_stage if ids.has(prefer_stage) else (8 if ids.has(8) else (int(ids[0]) if not ids.is_empty() else 8))
	stg.clear()
	for sid in ids:
		stg.add_item("Stage %d  %s" % [int(sid), G3bData.stage_name(int(sid)).get_slice(" ", 0)])
	stg.select(maxi(0, ids.find(keep)))


func is_open(i: int) -> bool:
	return i == 0 or int(slots[i].kind.selected) == 0


func _refresh_rows() -> void:
	for i in slots.size():
		var s: Dictionary = slots[i]
		var open := is_open(i)
		for k in ["faction", "stage", "team", "color", "credits"]:
			var c = s[k]
			if c is OptionButton:
				c.disabled = not open
			elif c is SpinBox:
				c.editable = open
		(s.diff as OptionButton).disabled = i == 0 or not open
		var fid: String = faction_ids[maxi(0, s.faction.selected)]
		(s.swatch as ColorRect).color = Color.html(String(colors[maxi(0, s.color.selected)])) if open else Color(0.2, 0.2, 0.2)
		(s.blurb as Label).text = ("      " + String(Content.faction(fid).get("blurb", ""))) if open else "      (closed)"
		(s.row as Control).modulate = Color.WHITE if open else Color(1, 1, 1, 0.55)


## Programmatic setup (used by the UI playtest only after real clicks, and by tests).
func set_slot(i: int, open: bool, faction_id: String = "", team: int = -1) -> void:
	var s: Dictionary = slots[i]
	if i > 0:
		s.kind.select(0 if open else 1)
	if faction_id != "" and faction_ids.has(faction_id):
		s.faction.select(faction_ids.find(faction_id))
		_fill_stage_options(s, faction_id, slot_stage(i, 8))
	if team >= 0:
		s.team.select(team)
	_refresh_rows()


## G3b: programmatic stage pick (tests); the playtest clicks the Slot<i>Stage OptionButton.
func set_stage(i: int, stage: int) -> void:
	var ids: Array = slots[i].get("stage_ids", stage_ids)
	if ids.has(stage):
		(slots[i].stage as OptionButton).select(ids.find(stage))
	_refresh_rows()


func slot_stage(i: int, fallback: int = 8) -> int:
	var o: OptionButton = slots[i].stage
	var ids: Array = slots[i].get("stage_ids", stage_ids)
	return int(ids[o.selected]) if o.selected >= 0 and o.selected < ids.size() else fallback


func set_director_adapt(on: bool) -> void:
	if director_adapt != null:
		director_adapt.button_pressed = on


## Writes cfg.sides, cfg.economy and cfg.ai_difficulty (the first AI's level; per-side levels
## also go into sides[i].ai_difficulty). Returns a UI-only reason ("" if fine) for things the sim
## does not validate (duplicate colours).
func apply(cfg: Dictionary, stage: int) -> String:
	var sides: Array = []
	var used := {}
	var reason := ""
	var first_ai_diff := ""
	for i in slots.size():
		if not is_open(i):
			continue
		var s: Dictionary = slots[i]
		var fid: String = faction_ids[maxi(0, s.faction.selected)]
		var col: String = colors[maxi(0, s.color.selected)]
		if used.has(col) and reason == "":
			reason = "Two sides use the same colour."
		used[col] = true
		var diff: String = diffs[maxi(0, s.diff.selected)] if not diffs.is_empty() else "normal"
		var fname := String(Content.faction(fid).get("name", fid))
		var side := {"faction": fid, "stage": slot_stage(i, stage), "credits": int(s.credits.value), "ai": i != 0,
			"name": "You" if i == 0 else "%s AI (%d)" % [fname.get_slice(" ", 0), i + 1],
			"team": int(s.team.selected), "color": col, "slot": i}
		if i != 0:
			side["ai_difficulty"] = diff
			if first_ai_diff == "":
				first_ai_diff = diff
		sides.append(side)
	if is_custom():
		reason = _apply_custom(cfg, sides, reason)  # G4e (ED2)
	cfg.sides = sides
	if economy != null and economy.selected >= 0 and economy.selected < econs.size():
		cfg.economy = econs[economy.selected]
	if supply != null and supply.selected > 0:   # G12: the first entry is standard, which leaves the config as it was
		cfg.supply = String(supply.get_item_metadata(supply.selected))
	elif cfg.has("supply"):
		cfg.erase("supply")
	if start_stock != null and start_stock.selected > 0 and start_stock.selected < START_STOCK.size():
		cfg.start_stock = int(START_STOCK[start_stock.selected])
	elif cfg.has("start_stock"):
		cfg.erase("start_stock")
	if first_ai_diff != "":
		cfg.ai_difficulty = first_ai_diff
	if careers != null and careers.button_pressed:   # G12: off leaves the config as it was
		cfg.careers = true
	elif cfg.has("careers"):
		cfg.erase("careers")
	var env := {}   # G12: weather, seasons, day and night; nothing chosen leaves the config as it was
	if season != null and season.selected > 0:
		env["season"] = ["summer", "winter", "mud", "storm"][season.selected]
	if clock != null and clock.button_pressed:
		env["clock"] = true
	if not env.is_empty():
		cfg.env = env
	elif cfg.has("env"):
		cfg.erase("env")
	if depth != null and depth.button_pressed:   # G12: off leaves the config as it was
		cfg.depth = true
	elif cfg.has("depth"):
		cfg.erase("depth")
	if doctrine != null and doctrine.selected > 0:   # G12: no doctrine leaves the config as it was
		cfg.doctrine = {"0": String(_doctrine_ids[doctrine.selected])}
	elif cfg.has("doctrine"):
		cfg.erase("doctrine")
	for pair in [["land", land], ["tactical_ai", tactical], ["languages", languages], ["ecology", ecology]]:   # G12: off leaves the config as it was
		if pair[1] != null and pair[1].button_pressed:
			cfg[pair[0]] = true
		elif cfg.has(pair[0]):
			cfg.erase(pair[0])
	if ops != null and ops.button_pressed:   # G12: off leaves the config as it was
		cfg.ops = true
	elif cfg.has("ops"):
		cfg.erase("ops")
	cfg.skirm9 = {"director_adapt": director_adapt != null and director_adapt.button_pressed}
	return reason


## "3 sides, 3 teams: You (Modern, T1) vs Industrial AI (T2) vs ..." for the summary line.
func describe(cfg: Dictionary) -> String:
	var teams := {}
	var parts: Array = []
	for s in cfg.get("sides", []):
		teams[int(s.get("team", 0))] = true
		var short := String(Content.faction(String(s.faction)).get("archetype", s.faction))
		parts.append("%s [%s, T%d, Stage %d]" % [String(s.get("name", "?")), short, int(s.get("team", 0)) + 1, int(s.get("stage", 8))])
	return "%d sides, %d teams: %s" % [cfg.get("sides", []).size(), teams.size(), ", ".join(parts)]


# ------------------------------------------------------------------ G4e (ED2): custom maps
func _ready() -> void:
	var n := get_parent()
	while n != null and not n.has_signal("start_requested"):
		n = n.get_parent()
	menu = n
	if menu == null:
		return
	if not menu.start_requested.is_connected(finalize):
		menu.start_requested.connect(finalize)   # connected before main.gd's handler, so it runs first
	var mo = menu.get("map_opt")
	if mo is OptionButton:
		(mo as OptionButton).item_selected.connect(_on_menu_map)


func is_custom() -> bool:
	return browser != null and String(browser.current.get("kind", "")) == "custom"


func custom_path() -> String:
	return String(browser.current.get("path", "")) if is_custom() else ""


func file_players() -> Array:
	return browser.current.get("scenario", {}).get("players", []) if is_custom() else []


## Browser pick: built-in -> select it in the menu's MapOption; custom -> prefill the slots
## from the file's players.
func _on_map_picked(e: Dictionary) -> void:
	if _syncing:
		return
	_syncing = true
	var mo = menu.get("map_opt") if menu != null else null
	var rows = menu.get("_map_rows") if menu != null else null
	if mo is OptionButton and rows is Array:
		var want := String(e.get("id", ""))
		if String(e.get("kind", "")) == "custom":
			var best := -1
			for i in (rows as Array).size():   # the roomiest built-in keeps the menu's side-count check quiet
				if bool(rows[i].get("present", true)) and (best < 0 or int(rows[i].get("max_sides", 4)) > int(rows[best].get("max_sides", 4))):
					best = i
			want = String(rows[best].id) if best >= 0 else want
		for i in (rows as Array).size():
			if String(rows[i].id) == want and (mo as OptionButton).selected != i:
				(mo as OptionButton).select(i)
	if String(e.get("kind", "")) == "custom":
		prefill(file_players())
	_syncing = false
	_emit()


func _on_menu_map(i: int) -> void:
	if _syncing or browser == null:
		return
	var rows = menu.get("_map_rows")
	if rows is Array and i >= 0 and i < (rows as Array).size():
		_syncing = true
		browser.select_key(String(rows[i].id), false)
		_syncing = false


## Slots from a map file's players: slot 0 is always "You"; the rest are AI (or closed past the
## file's player count).
func prefill(players: Array) -> void:
	for i in slots.size():
		var s: Dictionary = slots[i]
		if i >= players.size():
			if i > 0:
				s.kind.select(1)
			continue
		var p: Dictionary = players[i]
		if i > 0:
			s.kind.select(0)
		var fid := String(p.get("faction", "human_a"))
		if faction_ids.has(fid):
			s.faction.select(faction_ids.find(fid))
		_fill_stage_options(s, fid if faction_ids.has(fid) else "human_a", int(p.get("stage", 8)))
		s.team.select(clampi(int(p.get("team", i)), 0, SLOT_COUNT - 1))
		var col := String(p.get("color", ""))
		if col != "" and not colors.has(col):
			colors.append(col)
			s.color.add_icon_item(_swatch_tex(Color.html(col)), "")
		if col != "":
			s.color.select(colors.find(col))
		s.credits.value = int(p.get("credits", s.credits.value))
		if diffs.has(String(p.get("difficulty", ""))):
			s.diff.select(diffs.find(String(p.difficulty)))
	_refresh_rows()


## cfg for a custom map: map_file, file slots on the sides, stock (scenario rules), scenario_rules.
func _apply_custom(cfg: Dictionary, sides: Array, reason: String) -> String:
	var ps := file_players()
	cfg.map_file = custom_path()
	var rules: bool = browser.scenario_rules()
	cfg.scenario_rules = rules
	for sd in sides:
		var i := int(sd.slot)
		if i >= ps.size():
			if reason == "":
				reason = "%s has %d player starts." % [String(browser.current.get("name", "This map")), ps.size()]
			continue
		sd.slot = int(ps[i].slot)
		if rules and typeof(ps[i].get("stock")) == TYPE_DICTIONARY and not (ps[i].stock as Dictionary).is_empty():
			sd.stock = (ps[i].stock as Dictionary).duplicate()
	return reason


## Runs on main_menu.start_requested before main.gd starts the match: scenario rules take the
## victory block from the file (the victory builder only knows the skirmish presets).
func finalize(cfg: Dictionary) -> void:
	# ORCH (G7 owner bug): Last Protocol has its own map and rules; a custom map picked in the skirmish lobby must never
	# be swapped into it (it put the LP base on a 128x128 custom map: hills, rivers, broken rings).
	if String(cfg.get("mode", "")) == "last_protocol":
		return
	if not is_custom():
		return
	cfg.map_file = custom_path()
	if not browser.scenario_rules():
		return
	var sc: Dictionary = browser.current.get("scenario", {}).duplicate(true)
	S.normalize_victory(sc)
	for k in ["victory", "victory_params", "victory_rules"]:
		cfg.erase(k)
	cfg.merge(MapIO.victory_cfg(sc), true)
	if not cfg.has("victory"):
		cfg.victory = "hq_elimination"
