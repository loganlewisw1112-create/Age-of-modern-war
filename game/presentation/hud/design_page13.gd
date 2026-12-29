extends RefCounted
## G13 slice 7 VEH-01: the Designs page. One panel over the picture (vehicles by class or the saved designs, one row of packages for each place of the hull, the
## vehicle itself, what the choice costs and does) and the bottom card with Save, Save as New, Rename, Delete. The same page opens on the bunker screen
## (Shift+Q) and from the card of a building that makes vehicles. Also here: the saved designs beneath each recipe of a build list. What stands on the page
## comes from Design13's pure functions; it changes the game only by the three design13 orders. Every call comes from s7_hud13.gd.

const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const PackageLook13 = preload("res://presentation/view/package_look13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const PAGE := "design"
const KEY := "SHIFT+Q"
const META := "s7_design"        # {tab, base, packs, did, name, typed}: the choice stays while the page is closed
const META_AT := "s7_design_at"  # the building on the surface whose card is the page now, -1 none
const META_LIST := "s7_design_list"   # page of the designs beneath the recipes
const PANEL := "S7Design"
const TABS := [["saved", "Saved", "Q"], ["armoured", "Armoured", "W"], ["truck", "Trucks", "E"], ["inside", "Robots", "R"], ["borer", "Borers", "T"]]
const SHOWN := 8                 # designs beneath the recipes of one card
const NOT_SAVED := "This design is not saved yet: press Save."
const SAME := "Nothing is changed since it was saved."
const SAME_NAME := "Type another name first."
const LEFT_W := 272.0
const RIGHT_W := 288.0
const FS := 14


# ---------------------------------------------------------------- the choice
static func _d(w: SimWorld, fid: int, did: int) -> Dictionary:
	return SimWorld.Design13.design(w, fid, did)


## The saved designs by id. Design13.page works out the packages of every vehicle: too slow for each refresh.
static func _mine(w: SimWorld, fid: int) -> Array:
	var all: Dictionary = SimWorld.Design13.designs(w, fid)
	var ids := all.keys()
	ids.sort()
	return ids.map(func(i): return all[i])


## The choice on the page, put right when its design is gone or nothing was chosen yet.
static func state(hud, w: SimWorld) -> Dictionary:
	var st: Dictionary = hud.get_meta(META, {})
	var bases: Array = SimWorld.Design13.bases()
	if st.is_empty() or not bases.has(st.base):
		st = {"tab": "armoured", "base": "mbt" if bases.has("mbt") else String(bases[0]), "packs": {}, "did": -1, "name": "", "typed": false}
		hud.set_meta(META, st)
	if int(st.did) >= 0 and _d(w, hud._pf(), int(st.did)).is_empty():
		st.did = -1
	if not bool(st.typed) and int(st.did) < 0:
		st.name = free_name(w, hud._pf(), String(st.base))
	return st


static func unit_name(base: String) -> String:
	return String(Content.unit(base).get("name", base))


## "Main Battle Tank 2": the first number no design has yet, short enough for a name.
static func free_name(w: SimWorld, fid: int, base: String) -> String:
	var stem := unit_name(base).get_slice(" (", 0).left(CS7.NAME_MAX - 3).strip_edges()
	for i in range(1, CS7.DESIGNS_MAX + 2):
		if SimWorld.Design13.name_error(w, fid, "%s %d" % [stem, i]) == "":
			return "%s %d" % [stem, i]
	return stem


## A press on the page: new values, a waiting Delete is forgotten, the card and the panel are built again.
static func _put(hud, values: Dictionary) -> void:
	var st: Dictionary = hud.get_meta(META, {})
	st.merge(values, true)
	hud.set_meta(META, st)
	hud.set_meta("s6_sure", "")
	FreightPage13._refresh(hud)


static func pick_base(hud, base: String) -> void:
	_put(hud, {"base": base, "packs": {}, "did": -1, "typed": false})


static func pick_design(hud, w: SimWorld, did: int) -> void:
	var d := _d(w, hud._pf(), did)
	if not d.is_empty():
		_put(hud, {"base": String(d.base), "packs": (d.packs as Dictionary).duplicate(), "did": did, "name": String(d.name), "typed": false})


static func pick_pack(hud, slot: String, pid: String) -> void:
	var packs: Dictionary = (hud.get_meta(META, {}).get("packs", {}) as Dictionary).duplicate()
	packs.erase(slot)
	if pid != "":
		packs[slot] = pid
	_put(hud, {"packs": packs})


## The page with a vehicle's own packages as the choice (Refit page, "Designs").
static func open_with(hud, base: String, packs: Dictionary) -> void:
	hud.set_meta(META, {"tab": String(CS7.HULLS.get(base, "armoured")), "base": base, "packs": packs.duplicate(), "did": -1, "name": "", "typed": false})
	open(hud)


static func open(hud) -> void:
	hud.set_meta("s6_sure", "")
	hud.bunker.set_page(hud, PAGE)


static func close(hud) -> void:
	hud.set_meta(META_AT, -1)
	hud.set_meta("s6_sure", "")
	if hud.bunker.active:
		hud.bunker.set_page(hud, "floor")
	else:
		FreightPage13._refresh(hud)


## The page is what the player sees now.
static func shown(hud) -> bool:
	if hud.bunker.active:
		return String(hud.bunker.page) == PAGE
	var at := int(hud.get_meta(META_AT, -1))
	if at < 0:
		return false
	var sel = hud.mv.get("selection")
	return sel is Array and sel.size() == 1 and int(sel[0]) == at


# ---------------------------------------------------------------- words (pure)
static func percent(p: float) -> String:
	return "%d %%" % roundi(p)


static func metres(v: Vector3) -> String:
	return "%.2f m wide, %.2f m long, %.2f m high" % [v.y, v.x, v.z]


## The rows of the preview: [[what, value, colour]]; colour "" | good | bad.
static func rows(w: SimWorld, fid: int, base: String, packs: Dictionary) -> Array:
	var D = SimWorld.Design13
	var p: Dictionary = D.preview(w, fid, base, packs)
	var out: Array = []
	if p.is_empty() or String(p.error) != "":
		return out
	out.append(["Packages", HT.cost_text(p.price), ""])
	if not (p.base_cost as Dictionary).is_empty():
		out.append(["New vehicle", HT.cost_text(SimWorld.Retrofit13.build_cost(p.base_cost, base, packs)), ""])
	else:
		out.append(["New vehicle", "refit only, no recipe", ""])
	if int(p.ticks) > 0:
		out.append(["Refit time", FindsPage13.time_words(ceili(int(p.ticks) / float(SimWorld.TICK_RATE))), ""])
		if not (p.base_cost as Dictionary).is_empty():
			out.append(["Build time", "+ " + FindsPage13.time_words(ceili(int(p.ticks) / float(SimWorld.TICK_RATE * SimWorld.Retrofit13.BUILD_SHARE))), ""])
	var speed: float = D.speed_percents(packs) / 100.0
	out.append(["Speed", percent(speed), "good" if speed > 100.0 else "bad" if speed < 100.0 else ""])
	var taken := 100
	var sight := int(Content.unit(base).get("sight", 0))
	var more := 0
	for slot in packs:
		var row: Dictionary = CS7.pack(String(packs[slot]))
		taken = int(row.get("taken", taken))
		more += int(row.get("sight", 0))
	out.append(["Sight", "%d tiles" % (sight + more), "good" if more > 0 else ""])
	out.append(["Damage taken", percent(taken), "good" if taken < 100 else ""])
	var plain: bool = D.base_fits_carrier(base, {})
	out.append(["Rides the carrier", "yes" if p.fits_carrier else "no longer" if plain else "no", "bad" if plain and not p.fits_carrier else ""])
	if float(p.reach) >= 0.0:
		out.append(["Heard within", "%s tiles" % String.num(float(p.reach), 1).trim_suffix(".0"), "good" if float(p.reach) < float(D.preview(w, fid, base, {}).reach) else ""])
	return out


## The effects that have no row of their own above.
static func effects(base: String, packs: Dictionary) -> Array:
	return SimWorld.Design13.effect_lines(base, packs).filter(func(l): return not ["Speed ", "Sight ", "Damage taken ", "Heard "].any(func(k): return String(l).begins_with(k)))


## What a package's button says when the mouse rests on it.
static func pack_tip(base: String, slot: String, pid: String) -> String:
	if pid == "":
		return "Nothing extra in this place."
	var D = SimWorld.Design13
	return "%s\n%s\n%s, %s in a Workshop" % [CS7.pack(pid).name, ". ".join(D.effect_lines(base, {slot: pid})), HT.cost_text_long(D.pack_price(base, pid)),
		FindsPage13.time_words(ceili(D.pack_ticks(base, pid) / float(SimWorld.TICK_RATE)))]


static func pack_list(packs: Dictionary) -> String:
	var words: Array = SimWorld.Design13.pack_words(packs)
	return ", ".join(words) if not words.is_empty() else "standard"


# ---------------------------------------------------------------- the card
static func sig(hud, w: SimWorld) -> String:
	var st := state(hud, w)
	return "|ds" + str([st.tab, st.base, st.packs, st.did, FindsPage13.sure(hud), hud.layer.canvas_size() if hud.layer != null else 0,
		_mine(w, hud._pf()).map(func(d): return [d.id, d.v])])


static func build(hud) -> void:
	var w: SimWorld = hud._world()
	var fid: int = hud._pf()
	var st := state(hud, w)
	var did := int(st.did)
	var saved := _d(w, fid, did)
	hud._card_title.text = "DESIGNS  ·  %s" % (String(saved.name) if did >= 0 else "a new design for the " + unit_name(String(st.base)))
	_build_panel(hud, w, st)
	var again := func(): FreightPage13._refresh(hud)
	var save := {"type": "design13_save", "name": st.name, "base": String(st.base), "packs": (st.packs as Dictionary).duplicate()}
	var fresh := save.duplicate(true)
	if did >= 0:
		save["design_id"] = did
	var btns: Array = []
	btns.append([_btn(hud, "Save", "S", "Keep this choice under its name. Vehicles that were built or refitted before keep the packages they have.", again, save), save])
	btns.append([_btn(hud, "Save as New", "A", "Keep it as one design more, under the name in the field.", again, fresh, NOT_SAVED if did < 0 else ""), fresh])
	var rename := {"type": "design13_rename", "design_id": did, "name": st.name}
	btns.append([_btn(hud, "Rename", "N", "Give the saved design the name in the field.", again, rename if did >= 0 else {}, NOT_SAVED if did < 0 else ""), rename])
	if did >= 0:
		FindsPage13.confirm_btn(hud, "design:%d" % did, "Delete", "X", "Take this design off the list.", {"type": "design13_delete", "design_id": did}, "Vehicles that have its packages keep them.")
	else:
		_btn(hud, "Delete", "X", "Take a saved design off the list.", again, {}, NOT_SAVED)
	_btn(hud, "Standard", "D", "Take all packages off this choice.", func(): _put(hud, {"packs": {}}), {}, "" if not (st.packs as Dictionary).is_empty() else "There is no package on it.")
	_btn(hud, "Back", "L", "Close this page.", func(): close(hud))
	hud.set_meta("s7_design_cmds", btns)
	_names(hud, w)


static func _btn(hud, title: String, key: String, tip: String, action: Callable, cmd := {}, why := "") -> Button:
	return FreightPage13._btn(hud, title, key.replace("SHIFT+", "Sh+"), key, tip, action, cmd, why)


## The typed name goes into the orders of the buttons as they stand: building the card again would take the cursor out of the field.
static func _names(hud, w: SimWorld) -> void:
	var st: Dictionary = hud.get_meta(META, {})
	for pair in hud.get_meta("s7_design_cmds", []):
		if is_instance_valid(pair[0]):
			pair[1]["name"] = String(st.name)
	var saved := _d(w, hud._pf(), int(st.did))
	if saved.is_empty():
		return
	var same := String(saved.name) == String(st.name).strip_edges()
	for rec in hud._card_buttons:
		var type := String(rec.get("cmd", {}).get("type", ""))
		if type == "design13_rename":
			rec["why"] = SAME_NAME if same else ""
		elif type == "design13_save" and rec.cmd.has("design_id"):
			rec["why"] = SAME if same and saved.packs == st.packs and String(saved.base) == String(st.base) else ""


# ---------------------------------------------------------------- the panel
static func panel(hud) -> Control:
	return hud.layer.root.get_node_or_null(PANEL) if hud.layer != null and hud.layer.root != null else null


static func _build_panel(hud, w: SimWorld, st: Dictionary) -> void:
	var old := panel(hud)
	var scroll_at := 0
	if old != null:
		scroll_at = (old.find_child("ListScroll", true, false) as ScrollContainer).scroll_vertical if String(old.get_meta("tab", "")) == String(st.tab) else 0
		hud.layer.root.remove_child(old)
		old.queue_free()
	var p := UiKit.panel("inset")
	p.name = PANEL
	p.set_meta("tab", String(st.tab))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.055, 0.065, 0.06)
	box.border_color = Color(0.45, 0.38, 0.2)
	box.set_border_width_all(1)
	box.set_content_margin_all(8.0)
	p.add_theme_stylebox_override("panel", box)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 4)
	p.add_child(all)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	all.add_child(cols)
	var note: Label = HT.make_label("", HT.YELLOW, FS)   # the latest alert: the feed lies behind this panel
	note.name = "Note"
	note.clip_text = true
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	all.add_child(note)
	_left(hud, w, st, cols)
	_middle(hud, w, st, cols)
	_right(hud, w, st, cols)
	hud.layer.root.add_child(p)
	_place(hud, p)
	(p.find_child("ListScroll", true, false) as ScrollContainer).set_deferred("scroll_vertical", scroll_at)


## A button of the panel. Without a focus of its own: a key the player presses next is the card's, not this button's.
static func _press(text: String, tip: String, on := false, action := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = on
	b.add_theme_font_size_override("font_size", FS)
	b.custom_minimum_size.y = 25.0
	b.pressed.connect(action)
	return b


static func _left(hud, w: SimWorld, st: Dictionary, cols: Control) -> void:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = LEFT_W
	v.add_theme_constant_override("separation", 4)
	cols.add_child(v)
	var mine := _mine(w, hud._pf())
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 3)
	tabs.add_theme_constant_override("v_separation", 3)
	v.add_child(tabs)
	for t in TABS:
		var id := String(t[0])
		var text := "%s  %s" % [t[2], t[1]] + (" %d/%d" % [mine.size(), CS7.DESIGNS_MAX] if id == "saved" else "")
		var b := _press(text, "Your saved designs." if id == "saved" else "The vehicles of this class.", id == String(st.tab), func(): _put(hud, {"tab": id}))
		b.name = "Tab_" + id
		tabs.add_child(b)
		hud._register_hotkey(String(t[2]), b)
	var scroll := ScrollContainer.new()
	scroll.name = "ListScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	if String(st.tab) == "saved":
		for d in mine:
			var did := int(d.id)
			var b := _row("%s\n%s" % [d.name, unit_name(String(d.base))], "%s\n%s" % [unit_name(String(d.base)), pack_list(d.packs)], did == int(st.did), PackageLook13.icon(String(d.base), d.packs),
				func(): pick_design(hud, hud._world(), did))
			b.name = "Design_%d" % did
			b.set_meta("icon13", [String(d.base), d.packs])
			b.custom_minimum_size.y = 38.0
			list.add_child(b)
		if mine.is_empty():
			var l: Label = HT.make_label("No design is saved yet. Choose a vehicle in one of the classes, then its packages, and press Save.", HT.TEXT, FS)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = LEFT_W - 12.0
			list.add_child(l)
		return
	for base in SimWorld.Design13.bases():
		if String(CS7.HULLS[base]) == String(st.tab):
			var b := _row(unit_name(base), unit_name(base) + ("" if SimWorld.Design13.recipe_of(base) != "" else "\nCannot be built, only refitted."), base == String(st.base), ArtCatalog.icon(base), func(): pick_base(hud, base))
			b.name = "Base_" + base
			list.add_child(b)


static func _row(text: String, tip: String, on: bool, icon: Texture2D, action: Callable) -> Button:
	var b := _press(text, tip, on, action)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = icon
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 22)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func _middle(hud, w: SimWorld, st: Dictionary, cols: Control) -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	cols.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var name: Label = HT.make_label(unit_name(String(st.base)), HT.AMBER, 16)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(name)
	top.add_child(HT.make_label("Name", HT.TEXT, FS))
	var edit := LineEdit.new()
	edit.name = "NameEdit"
	edit.text = String(st.name)
	edit.max_length = CS7.NAME_MAX
	edit.custom_minimum_size = Vector2(190, 26)
	edit.add_theme_font_size_override("font_size", FS)
	edit.tooltip_text = "The name of the design, 1 to %d letters. Enter ends the typing." % CS7.NAME_MAX
	edit.text_changed.connect(func(text: String):
		var now: Dictionary = hud.get_meta(META, {})
		now.name = text
		now.typed = true
		_names(hud, hud._world()))
	edit.text_submitted.connect(func(_t): edit.release_focus())
	top.add_child(edit)
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.custom_minimum_size = Vector2(0, 84)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	_picture(hud, pic, st)
	var offered: Dictionary = SimWorld.Design13.offered(w, hud._pf(), String(st.base))
	for slot in CS7.slots_of(String(st.base)):
		var line := HBoxContainer.new()
		line.name = "Slot_" + slot
		line.add_theme_constant_override("separation", 6)
		v.add_child(line)
		var head: Label = HT.make_label(String(CS7.SLOT_NAMES[slot]).capitalize(), HT.YELLOW, FS)
		head.custom_minimum_size.x = 62.0
		line.add_child(head)
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 3)
		line.add_child(flow)
		var now := String((st.packs as Dictionary).get(slot, ""))
		for pid in [""] + offered[slot]:
			var b := _press("Standard" if pid == "" else String(CS7.pack(pid).name), pack_tip(String(st.base), slot, pid), pid == now, func(): pick_pack(hud, slot, pid))
			b.name = "Pack_" + ("none" if pid == "" else pid)
			flow.add_child(b)
		if (offered[slot] as Array).is_empty():
			flow.add_child(HT.make_label("no package fits here", Color(0.6, 0.62, 0.58), FS))


static func _right(hud, w: SimWorld, st: Dictionary, cols: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Preview"
	scroll.custom_minimum_size.x = RIGHT_W
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	scroll.add_child(v)
	var base := String(st.base)
	v.add_child(HT.make_label("What it costs and does", HT.YELLOW, FS))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 1)
	v.add_child(grid)
	var colors := {"good": HT.GREEN, "bad": HT.RED}
	for row in rows(w, hud._pf(), base, st.packs):
		grid.add_child(HT.make_label(String(row[0]), Color(0.68, 0.7, 0.66), FS))
		grid.add_child(HT.make_label(String(row[1]), colors.get(String(row[2]), HT.TEXT), FS))
	var error := String(SimWorld.Design13.preview(w, hud._pf(), base, st.packs).get("error", ""))
	var more := effects(base, st.packs)
	if error != "":
		more = [error]
	elif (st.packs as Dictionary).is_empty():
		more = ["This is the standard vehicle: choose a package."]
	for text in more:
		var l: Label = HT.make_label(String(text), HT.RED if error != "" else HT.TEXT, FS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = RIGHT_W - 14.0
		v.add_child(l)


## The big picture; its sheets may still be read: _sync asks again.
static func _picture(hud, pic: TextureRect, st: Dictionary) -> void:
	var t: Texture2D = PackageLook13.card(String(st.base), st.packs, hud.mv.team_color(hud._pf()) if hud.mv.has_method("team_color") else Color("4a7fd0"))
	if t != null and pic.texture != t:
		pic.texture = t


## The whole picture between the top bar and the bottom panel: overview map, inspector and card stay free.
static func _place(hud, p: Control) -> void:
	var cs: Vector2 = hud.layer.canvas_size()
	p.position = Vector2(6.0, hud.TOP_H + 5.0)
	p.size = Vector2(cs.x - 12.0, cs.y - hud.BOTTOM_H - 6.0 - p.position.y)


static func sync(hud) -> void:
	var p := panel(hud)
	var on := shown(hud)
	if not hud.bunker.active and not on:
		hud.set_meta(META_AT, -1)
	_icons(hud)
	if p == null:
		return
	var turn = hud.mv.get("_facing_hint")   # "View NE" stands on a layer above this one
	if turn is Label:
		turn.visible = hud.mv.visible and not on   # match_view hides it itself in the bunker
	p.visible = on and not (hud.get("ui6a") != null and hud.ui6a.is_open())
	if not on:
		return
	_place(hud, p)
	_picture(hud, p.find_child("Picture", true, false), hud.get_meta(META, {}))
	var note: Label = p.find_child("Note", true, false)
	note.text = String(hud._alerts.back().text) if not hud._alerts.is_empty() else ""
	for b in p.find_child("List", true, false).get_children():
		if b.has_meta("icon13"):
			var icon := PackageLook13.icon(String(b.get_meta("icon13")[0]), b.get_meta("icon13")[1])
			if b.icon != icon:
				b.icon = icon


static func inspect(hud, w: SimWorld) -> bool:
	var st := state(hud, w)
	hud._insp_icon.texture = PackageLook13.icon(String(st.base), st.packs)
	hud._insp_name.text = unit_name(String(st.base))
	hud._insp_hp.visible = false
	var out: Array = ["Packages: " + pack_list(st.packs)]
	var size: Vector3 = SimWorld.Design13.size_with(String(st.base), st.packs)
	if size != Vector3.ZERO:
		out.append("Size: " + metres(size))
	out.append("A design is a plan: build it from the list of a Motor Pool or a Workshop, or refit a vehicle in a Workshop.")
	hud._insp_info.text = "\n".join(out)
	hud.bunker.fit_info(hud)
	return true


## Escape closes the page and nothing else.
static func input(hud, event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE) or not shown(hud):
		return false
	if panel(hud) != null and not panel(hud).visible:
		return false   # another window lies over it: Escape is for that one
	close(hud)
	return true


## The design that was just saved is the one on the page.
static func event(hud, _w: SimWorld, ev: Dictionary) -> void:
	var st: Dictionary = hud.get_meta(META, {})
	if String(ev.type) == "Design13Saved" and shown(hud) and not st.is_empty():
		st.did = int(ev.design_id)
		st.name = String(ev.name)
		st.typed = false
		hud._card_sig = "?"


# ---------------------------------------------------------------- the way in
static func add_floor_button(hud) -> void:
	_btn(hud, "Designs", KEY, "Vehicle designs: choose packages for a vehicle and save them under a name.", func(): open(hud))


## The recipes of a building's build list, in the order of its card.
static func recipes_of(w: SimWorld, b: Dictionary) -> Array:
	var out: Array = (Content.building(String(b.def)).get("produces", []) as Array).duplicate()
	if String(b.def) == SimWorld.Understrike11.ENTRANCE:
		out += load("res://sim/systems/content13.gd").unlocks(w, String(b.def))
	return out


static func makes_vehicles(w: SimWorld, b: Dictionary) -> bool:
	return recipes_of(w, b).any(func(i): return CS7.HULLS.has(String(i)) and SimWorld.Design13.recipe_of(String(i)) != "")


static func add_building_button(hud, b: Dictionary) -> void:
	if bool(b.built) and String(b.def) != SimWorld.Understrike11.ENTRANCE and makes_vehicles(hud._world(), b):
		_btn(hud, "Designs", KEY, "Vehicle designs: choose packages for a vehicle and save them under a name.", func():
			hud.set_meta("s6_sure", "")
			hud.set_meta(META_AT, int(b.id))
			FreightPage13._refresh(hud))


static func build_building(hud, b: Dictionary) -> bool:
	if int(hud.get_meta(META_AT, -1)) != int(b.id):
		return false
	build(hud)
	return true


static func building_sig(hud, w: SimWorld, b: Dictionary) -> String:
	if not makes_vehicles(w, b):
		return ""
	return sig(hud, w) if int(hud.get_meta(META_AT, -1)) == int(b.id) else list_sig(hud, w)


# ---------------------------------------------------------------- saved designs in a build list
static func list_sig(hud, w: SimWorld) -> String:
	var mine: Dictionary = SimWorld.Design13.designs(w, hud._pf())
	return "" if mine.is_empty() else "|dl%d" % int(hud.get_meta(META_LIST, 0)) + str(mine.values().map(func(d): return [d.id, d.v]))


## All designs that this building can build, in the order of its recipes: [[recipe, design id]].
static func buildable(w: SimWorld, fid: int, b: Dictionary) -> Array:
	var out: Array = []
	var mine: Dictionary = SimWorld.Design13.designs(w, fid)
	var dids := mine.keys()
	dids.sort()
	for item in recipes_of(w, b):
		for did in dids:
			if SimWorld.Design13.recipe_of(String(mine[did].base)) == String(item):
				out.append([String(item), int(did)])
	return out


static func list_page(hud, all: Array) -> int:
	return clampi(int(hud.get_meta(META_LIST, 0)), 0, maxi(0, ceili(all.size() / float(SHOWN)) - 1))


static func add_designs(hud, bid: int, item: String) -> void:
	var w: SimWorld = hud._world()
	var b: Dictionary = w.entities.get(bid, {})
	if b.is_empty() or not CS7.HULLS.has(item) or SimWorld.Design13.recipe_of(item) == "":
		return
	var all := buildable(w, hud._pf(), b)
	var page := list_page(hud, all)
	for pair in all.slice(page * SHOWN, (page + 1) * SHOWN):
		if String(pair[0]) == item:
			_list_button(hud, w, b, item, _d(w, hud._pf(), int(pair[1])))


static func _list_button(hud, w: SimWorld, b: Dictionary, item: String, d: Dictionary) -> void:
	var recipe: Dictionary = Content.production(item)
	var cost: Dictionary = SimWorld.Retrofit13.build_cost(recipe.cost, String(d.base), d.packs)
	var secs: float = float(recipe.train_time) + SimWorld.Retrofit13.build_seconds(d)
	var btn := _btn(hud, String(d.name), "", "%s with %s\nCost: %s\nBuild time: %ds" % [unit_name(String(d.base)), pack_list(d.packs), HT.cost_text_long(cost), ceili(secs)], func(): pass)
	var cmd := {"type": "queue_unit", "building_id": int(b.id), "item": item, "design_id": int(d.id), "issuer": hud._pf()}
	if String(b.def) == SimWorld.Understrike11.ENTRANCE:
		cmd = hud._understrike_command(cmd, b)
	btn.text = "%s\n%s" % [d.name, HT.cost_text(cost)]
	btn.icon = PackageLook13.icon(String(d.base), d.packs)
	btn.expand_icon = true
	var rec: Dictionary = hud._card_buttons.back()
	rec["kind"] = "ugv13"   # a button that goes to the next page of a full card, unlike the orders
	rec["cmd"] = cmd
	rec["design13"] = [String(d.base), (d.packs as Dictionary).duplicate()]
	rec.erase("s2")
	btn.pressed.connect(func():
		var why: String = hud._world().preview_command(cmd)
		if why == "":
			hud._issue(cmd)
		else:
			hud._hint.text = why
			hud._hint.show())


static func add_more(hud, bid: int, _items: Array) -> void:
	var w: SimWorld = hud._world()
	var b: Dictionary = w.entities.get(bid, {})
	var all := buildable(w, hud._pf(), b) if not b.is_empty() else []
	if all.size() <= SHOWN:
		return
	var page := list_page(hud, all)
	var pages := ceili(all.size() / float(SHOWN))
	_btn(hud, "More Designs %d/%d" % [page + 1, pages], "", "The next of your saved designs.", func():
		hud.set_meta(META_LIST, (page + 1) % pages)
		FreightPage13._refresh(hud))


## The kits on a list button's icon come a moment later than the button (their sheets are read beside the game).
static func _icons(hud) -> void:
	for rec in hud._card_buttons:
		if rec.has("design13") and is_instance_valid(rec.btn):
			var t := PackageLook13.icon(String(rec.design13[0]), rec.design13[1])
			if rec.btn.icon != null:
				rec.btn.icon = t
			else:
				rec.btn.set_meta("ui5_icon", t)   # hud._fit_card put it away: the button is too low for it
