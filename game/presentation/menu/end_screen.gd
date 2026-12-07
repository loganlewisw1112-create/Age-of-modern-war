extends Control
## Victory / defeat screen (owner: agent E).

signal continue_requested
signal menu_requested

const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")   # G5 (UI5a)


## stats: {won:bool, clock:String, trained:int, built:int, lost:int, killed:int, reason:String}
## G12: stats.report (sim/systems/aar12.gd report()) adds the after-action report under the totals: one titled block
## per section, in a scroll box so a long roll never pushes the buttons off the screen.
func setup(stats: Dictionary) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var won: bool = bool(stats.get("won", false))
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel("modal")
	panel.name = "EndPanel"
	panel.custom_minimum_size = Vector2(440, 0)
	panel.add_theme_stylebox_override("panel", HT.box(HT.PANEL, HT.GREEN if won else HT.RED, 2, 2, 16))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := HT.make_label("VICTORY" if won else "DEFEAT", HT.GREEN if won else HT.RED, 48)
	title.add_theme_font_override("font", UiKit.font(true))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := HT.make_label(String(stats.get("subtitle", "")), HT.DIM, 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(HSeparator.new())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	v.add_child(g)
	for row in [["Match time", stats.get("clock", "")], ["Units trained", stats.get("trained", 0)],
			["Structures built", stats.get("built", 0)], ["Units and structures lost", stats.get("lost", 0)],
			["Enemy kills", stats.get("killed", 0)]]:
		g.add_child(HT.make_label(String(row[0]), HT.DIM))
		g.add_child(HT.make_label(str(row[1]), HT.TEXT))
	# G3a: team results (winner first): [{text, color}]
	var teams: Array = stats.get("teams", [])
	if not teams.is_empty():
		v.add_child(HSeparator.new())
		v.add_child(HT.make_label("TEAM RESULTS", HT.AMBER, 14))
		for t in teams:
			v.add_child(HT.make_label(String(t.get("text", "")), t.get("color", HT.TEXT), 14))
	var rep: Dictionary = stats.get("report", {})
	var secs: Array = rep.get("sections", [])
	if secs.size() > 1:   # the first section repeats the totals above; show the report only when it adds something
		v.add_child(HSeparator.new())
		v.add_child(HT.make_label("AFTER-ACTION REPORT", HT.AMBER, 14))
		var sc := ScrollContainer.new()
		sc.name = "ReportScroll"
		sc.custom_minimum_size = Vector2(0, 190)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(sc)
		var rv := VBoxContainer.new()
		rv.name = "ReportBox"
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 2)
		sc.add_child(rv)
		for s in secs:
			rv.add_child(HT.make_label(String(s.get("title", "")), HT.DIM, 12))
			for l in s.get("lines", []):
				var ll := HT.make_label(String(l), HT.TEXT, 13)
				ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ll.custom_minimum_size = Vector2(400, 0)
				rv.add_child(ll)
	v.add_child(HSeparator.new())
	var hon: Dictionary = rep.get("honours", {})   # G12 close-out: roll of honour and the fallen (named soldiers on)
	if not hon.is_empty():
		var roll := Button.new()
		roll.name = "RollButton"
		roll.text = "Roll of honour"
		roll.custom_minimum_size = Vector2(0, 40)
		roll.pressed.connect(open_roll.bind(hon))
		v.add_child(roll)
		if OS.get_cmdline_user_args().has("--debug-roll12"):   # screenshot evidence: open it at once
			open_roll.call_deferred(hon)
	var cont := Button.new()
	cont.text = "Continue watching"
	cont.custom_minimum_size = Vector2(0, 40)
	cont.pressed.connect(func(): continue_requested.emit())
	v.add_child(cont)
	var menu := Button.new()
	menu.text = "Main menu"
	menu.custom_minimum_size = Vector2(0, 40)
	menu.pressed.connect(func(): menu_requested.emit())
	v.add_child(menu)


## G12 close-out: the roll of honour over the end screen; Back returns here.
func open_roll(hon: Dictionary) -> Control:
	var old := get_node_or_null("Roll12Screen")
	if old != null:
		return old
	var r = preload("res://presentation/menu/roll12_screen.gd").new()
	add_child(r)
	r.setup(hon)
	return r
