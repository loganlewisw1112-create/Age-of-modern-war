extends Control
## G12 close-out: roll of honour and the fallen, opened from the end screen (presentation/menu/end_screen.gd).
## setup(honours) takes sim/systems/aar12.gd honours(): {living, crews, fallen}. Plain lists in the menu style:
## one block per list, each row a name with its numbers under it. Back closes the screen.

signal closed

const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")


func setup(h: Dictionary) -> void:
	name = "Roll12Screen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel("modal")
	panel.name = "RollPanel"
	panel.custom_minimum_size = Vector2(620, 0)
	panel.add_theme_stylebox_override("panel", HT.box(HT.PANEL, HT.AMBER, 2, 2, 16))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := HT.make_label("ROLL OF HONOUR", HT.AMBER, 32)
	title.add_theme_font_override("font", UiKit.font(true))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var living: Array = h.get("living", [])
	var crews: Array = h.get("crews", [])
	var fallen: Array = h.get("fallen", [])
	var sub := HT.make_label("%d soldier%s and %d crew%s still serving, %d fallen" % [living.size(), "" if living.size() == 1 else "s",
		crews.size(), "" if crews.size() == 1 else "s", fallen.size()], HT.DIM, 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(HSeparator.new())
	var sc := ScrollContainer.new()
	sc.name = "RollScroll"
	sc.custom_minimum_size = Vector2(0, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var box := VBoxContainer.new()
	box.name = "RollBox"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	sc.add_child(box)
	_block(box, "SOLDIERS", living, "No soldier made a name this match.", func(r):
		var bits: Array = ["%s, %d kill%s" % [String(r.rank_name), int(r.kills), "" if int(r.kills) == 1 else "s"]]
		if not (r.courses as Array).is_empty():
			bits.append("trained: " + ", ".join(r.courses))
		if String(r.kit) != "":
			bits.append(String(r.kit).to_lower())
		return [String(r.name), "; ".join(bits)])
	_block(box, "CREWS", crews, "No crew scored a kill this match.", func(r):
		return ["%s, %s" % [String(r.vehicle), String(r.rank_name)], "%d kill%s; %s" % [int(r.kills), "" if int(r.kills) == 1 else "s", ", ".join(r.crew)]])
	_block(box, "THE FALLEN", fallen, "No one of note fell.", func(r):
		var t := "%s, %d kill%s, fell at %s" % [String(r.rank_name), int(r.kills), "" if int(r.kills) == 1 else "s", String(r.clock)]
		if not (r.get("crew", []) as Array).is_empty():
			t += "; " + ", ".join(r.crew)
		return [String(r.name), t])
	v.add_child(HSeparator.new())
	var back := Button.new()
	back.name = "RollBack"
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(close)
	v.add_child(back)


## One titled list: a name line in the text colour, its numbers under it in the dim colour.
func _block(box: VBoxContainer, head: String, rows: Array, empty: String, row: Callable) -> void:
	var hl := HT.make_label(head, HT.AMBER, 14)
	hl.name = "Head_" + head.replace(" ", "_")
	box.add_child(hl)
	if rows.is_empty():
		box.add_child(HT.make_label(empty, HT.DIM, 13))
	for r in rows:
		var two: Array = row.call(r)
		var nl := HT.make_label(String(two[0]), HT.TEXT, 14)
		box.add_child(nl)
		var dl := HT.make_label("    " + String(two[1]), HT.DIM, 12)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(580, 0)
		box.add_child(dl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	box.add_child(gap)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev.keycode == KEY_ESCAPE or ev.keycode == KEY_BACKSPACE):
		get_viewport().set_input_as_handled()
		close()
