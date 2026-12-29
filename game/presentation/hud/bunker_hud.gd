extends RefCounted
## G11.1 UNDERSTRIKE: the HUD's bunker mode (owner: hud.gd delegates here while the bunker command screen is open).
## - surface-only panels (stage, objectives, victory, command bars, alerts) step aside; the top bar stays
## - the minimap slot shows the floor stack (bunker_stack.gd)
## - the inspector describes the viewed floor, or the bunker units selected on it
## - the command card is the bunker card for the viewed floor, built from the G11 bunker actions (hud.gd)
## No bunker state lives here: the floor and selection come from the floor view every refresh.

const BunkerStack = preload("res://presentation/hud/bunker_stack.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
## dbg39: the card hint of a vehicle riding the lift cabin: its right-click (lift, stairs or floor) is a move order; it rides on, then drives there.
const CABIN_HINT := "In the lift: right-click a spot to drive there after the ride"
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")
const FloorCard13 = preload("res://presentation/hud/floor_card13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const AirPage13 = preload("res://presentation/hud/air_page13.gd")
const MaglevPage13 = preload("res://presentation/hud/maglev_page13.gd")   # G13 slice 9
const GridPage13 = preload("res://presentation/hud/grid_page13.gd")   # G13 slice 9
const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const CommandPage13 = preload("res://presentation/hud/command_page13.gd")
const BorerPage13 = preload("res://presentation/hud/borer_page13.gd")
const CivilPage13 = preload("res://presentation/hud/civil_page13.gd")
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const LabPage13 = preload("res://presentation/hud/lab_page13.gd")
const S7Hud = preload("res://presentation/hud/s7_hud13.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")

const ALERT_TOP := 104.0   # under the floor title and its subtitle

var active := false
var switch = null           # UnderViewSwitch
var stack: Control = null
var page := "floor"         # command card page: "floor" (the floor's controls) or "dig" (corridors, wings, stairways)
var _hidden: Array = []     # root children hidden on entry (restored on exit)


var rail_hud: WeakRef = null   # slice 4: whose card state the Rail page's signature reads


func floor_view():
	return switch.floor_view if switch != null else null


func entrance() -> Dictionary:
	var fv = floor_view()
	return fv.entrance() if fv != null else {}


func floor_index() -> int:
	var fv = floor_view()
	return int(fv.floor_index) if fv != null else 0


func current_floor() -> Dictionary:
	var fv = floor_view()
	return fv.current_floor() if fv != null else {}


func selected_units() -> Array:
	var fv = floor_view()
	return fv.selected_units() if fv != null else []


## The selected parked vehicle (one), or -1.
func selected_vehicle() -> int:
	var parked: Array = current_floor().get("vehicles", [])
	var picked := selected_units().filter(func(u): return parked.has(u))
	return int(picked[0].id) if picked.size() == 1 else -1


## The ids of every selected unit, also those in another bunker (the floor view keeps the selection across bunkers).
func selected_ids() -> Array:
	var fv = floor_view()
	var sel = fv.get("selection") if fv != null else null
	if sel is Array:
		return (sel as Array).duplicate()
	return selected_units().map(func(u): return int(u.id))


## Card signature: rebuild the card when the floor, its module, the selection, the card page, the armed dig tool or
## the state of the floor's works and stairs changes.
func sig() -> String:
	var floor := current_floor()
	var room: Dictionary = floor.get("room", {})
	var ids: Array = []
	for id in selected_ids():
		ids.append(str(int(id)))
	var works: Array = []
	for work in floor.get("works", []):
		works.append(String(work.state))
	var fv = floor_view()
	var tool: Dictionary = fv.plan_mode if fv != null else {}
	var b: Dictionary = floor.get("blockage", {})
	var above: bool = floor_index() > 0 and (entrance().get("understrike_floors", [])[floor_index() - 1] as Dictionary).has("blockage")
	var vm := ""
	if fv != null:
		vm = FloorCard13.mode_of(fv) + str(floor.get("room", {}).has("full13")) + String(floor.get("room", {}).get("up13", {}).get("phase", ""))   # Back Rooms / Hall button
	var g13 := vm   # G13: the Network page rows, or the floor card's link and trip buttons (empty with G13 off)
	var gw: SimWorld = hud_world()
	if gw != null:
		g13 = vm + (NetworkPage13.sig(gw, int(entrance().get("owner", 0))) if page == "network" else rail_sig(gw) if page == "rail" else CommandPage13.sig(rail_hud.get_ref() if rail_hud != null else null, gw, int(entrance().get("id", -1)), selected_ids()) if page == "command" else BorerPage13.sig(gw, selected_units()) if page == BorerPage13.PAGE \
			else NetworkPage13.floor_sig(gw, entrance(), floor) + CommandPage13.floor_sig(gw, int(entrance().get("id", -1))) + BorerPage13.floor_sig(gw, selected_units()))
	g13 += CivilPage13.clinic_sig(self)   # G13 B-356
	return "|B%d|%s|%s|%s|%s|%s|%s|%s%s%s%s%s" % [floor_index(), String(room.get("type", "")), ",".join(ids),
		str(int(room.get("remaining_ticks", 0)) > 0), page, String(tool.get("kind", "")) + String(tool.get("template", "")),
		",".join(works), str(b.is_empty()), str(b.has("clearing")), str(b.has("bypass")), str(above), g13]


func rail_sig(w: SimWorld) -> String:   # G13 slice 4
	var h = rail_hud.get_ref() if rail_hud != null else null
	return RailPage13.sig(RailPage13.state_of(h), w, int(entrance().get("owner", 0)), selected_ids()) if h != null else ""


func hud_world() -> SimWorld:
	var fv = floor_view()
	return fv.world() if fv != null else null


## Switch the command card page. Leaving the dig page puts the armed tool away.
func set_page(hud, p: String) -> void:
	page = p
	rail_hud = weakref(hud)
	var fv = floor_view()
	if p != "dig" and fv != null:
		fv.cancel_plan()
	hud._card_sig = "?"
	hud._refresh()


## Arm a dig tool on the floor map (dig page buttons).
func begin_plan(hud, kind: String, template: String) -> void:
	var fv = floor_view()
	if fv == null:
		return
	if String(fv.plan_mode.get("kind", "")) == kind and String(fv.plan_mode.get("template", "")) == template:
		fv.cancel_plan()   # pressing the armed tool again puts it away
	else:
		fv.begin_plan(kind, template)
	hud._card_sig = "?"
	hud._refresh()


func set_mode(hud, on: bool, sw) -> void:
	switch = sw
	if stack != null and is_instance_valid(stack):
		stack.switch = sw   # B-017: the stack reads this match's switch, never one found by name (a stale one may linger)
	if on == active:
		hud._card_sig = "?"
		hud._refresh()
		return
	active = on
	page = "floor"
	var root: Control = hud.layer.root
	var keep := ["TopBar", "BottomPanel", "LeftScroll"]
	if on:
		_hidden.clear()
		for c in root.get_children():
			if c is CanvasItem and c.visible and not keep.has(String(c.name)) and c != hud._hover_lbl and c != hud._paused_banner:
				c.visible = false
				_hidden.append(c)
		_keep_alert_feed(hud)
		var frame: Control = hud._minimap.get_parent()
		if stack == null or not is_instance_valid(stack):
			stack = BunkerStack.new()
			stack.name = "BunkerStack"
			stack.custom_minimum_size = hud._minimap.custom_minimum_size
			stack.size = hud._minimap.size
			stack.switch = sw
			stack.floor_picked.connect(func(i): switch.set_floor(i))
			stack.surface_picked.connect(func(): switch.leave())
			frame.add_child(stack)
		hud._minimap.visible = false
		stack.visible = true
	else:
		for c in _hidden:
			if is_instance_valid(c):
				c.visible = true
		_hidden.clear()
		hud._left_scroll.position.y = hud.TOP_H + 8.0
		if stack != null and is_instance_valid(stack):
			stack.visible = false
		hud._minimap.visible = true
		CivilPage13.hide(hud)
		LabPage13.hide(hud)
	hud._card_sig = "?"
	hud._refresh()


## The alert feed stays on the bunker screen (a refusal or a cave-in is said there too), below the floor's title; the stage
## panel and the other things stacked beside it step aside with the rest of the surface panels.
func _keep_alert_feed(hud) -> void:
	var left: Control = hud._left_scroll.get_child(0)
	for c in left.get_children():
		if c != hud._alert_box and c is CanvasItem and c.visible:
			c.visible = false
			_hidden.append(c)
	hud._left_scroll.position.y = ALERT_TOP


## Called from hud._refresh(): keep the surface panels hidden (their own updates may re-show them).
func enforce(hud) -> void:
	for c in _hidden:
		if is_instance_valid(c) and c.visible:
			c.visible = false
	group_alerts(hud)
	place_alerts(hud)
	CivilPage13.sync(hud)   # G13 civil13: the residents page
	LabPage13.sync(hud)   # G13 slice 6: the Finds and Lab pages
	var strip = hud.cardbar.get("strip")   # facility-card strip + FRONT / ATTACK HERE flow bar: surface only
	if strip is CanvasItem and strip.visible:
		strip.visible = false
		if not _hidden.has(strip):
			_hidden.append(strip)
	var w: SimWorld = hud._world()
	if stack != null and is_instance_valid(stack) and w != null:
		var e := entrance()
		stack.sim = hud._world()
		stack.show_bunker(e, floor_index(), not e.is_empty() and Understrike11.bunker_has_power(w, e))


## B-147: the same plain line pressed again is one line with a count ("... (x3)"), not a stack. Keyed alerts already replace in place.
static func group_alerts(hud) -> void:
	var kept: Array = []
	var seen := {}   # base words -> the line that carries them
	for a in hud._alerts:
		if String(a.get("key", "")) != "":
			kept.append(a)
			continue
		var base := String(a.get("base", a.text))
		a["base"] = base
		if seen.has(base):
			var prev: Dictionary = seen[base]
			a["n"] = int(prev.get("n", 1)) + int(a.get("n", 1))
			kept.erase(prev)
		seen[base] = a
		kept.append(a)
		a.text = base if int(a.get("n", 1)) < 2 else "%s (x%d)" % [base, int(a.n)]
	hud._alerts = kept


## B-147: the alert lines sit in the HUD band just above the bottom panel, where the fixed floor view draws no art, and not over the
## Back Rooms in the north-west. Never above ALERT_TOP.
static func place_alerts(hud) -> void:
	var content := hud._left_scroll.get_child(0) as Control
	var need: float = maxf(alerts_high(hud), maxf(content.get_combined_minimum_size().y, content.size.y))   # the size is the wrapped height, the minimum may lag a frame, and both lag a new line until the next refresh
	var cs: Vector2 = hud.layer.canvas_size()
	var bottom: float = cs.y - hud.BOTTOM_H - 12.0
	if hud._hover_lbl != null:   # B-223: the floor's info line (hover text) takes the row above the bottom panel; the alert lines end above it
		bottom = cs.y + hud._hover_lbl.offset_top - 2.0
	hud._left_scroll.position.y = maxf(ALERT_TOP, bottom - need)
	hud._left_scroll.size.y = minf(maxf(hud._left_scroll.size.y, need), bottom - hud._left_scroll.position.y)   # never into the bottom card


## How high the shown alert lines are once they are wrapped, measured from their text: a new two-line alert lay half behind the bottom panel until the next refresh.
static func alerts_high(hud) -> float:
	var high := 0.0
	for l in hud._alert_box.get_children():
		if l.visible:
			var f: Font = l.get_theme_font("font")
			var fs: int = l.get_theme_font_size("font_size")
			var rows := roundf(f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.custom_minimum_size.x, fs, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y / f.get_height(fs))
			high += rows * (f.get_height(fs) + l.get_theme_constant("line_spacing")) + 2.0
	return high


func hover_text() -> String:
	var fv = floor_view()
	return fv.hover_text() if fv != null else ""


## Inspector: the selected bunker units, else the viewed floor.
func inspect(hud, w: SimWorld) -> void:
	var e := entrance()
	var floor := current_floor()
	hud.g2_insp.update(w, [])
	hud._insp_counts.visible = false
	for c in hud._insp_counts.get_children():
		hud._insp_counts.remove_child(c)
		c.queue_free()
	hud._insp_wound.set_unit({})
	if AirPage13.inspect(hud, w):   # G13 slice 5: the open air wing card's lines
		return
	if MaglevPage13.inspect(hud, w) or GridPage13.inspect(hud, w):   # G13 slice 9: the open maglev or grid card's lines
		return
	if RailPage13.inspect(hud, w) or CommandPage13.inspect(hud, w) or BorerPage13.inspect(hud, w):   # G13 slice 4: the open rail or command card's lines
		return
	if S7Hud.inspect(hud, w):   # G13 slice 7: Designs, Refits, Blueprints
		return
	if e.is_empty() or floor.is_empty():
		hud._insp_name.text = "Bunker"
		hud._insp_info.text = ""
		hud._insp_hp.visible = false
		return
	var index := floor_index()
	var sel := selected_units()
	if sel.size() == 1:
		var u: Dictionary = sel[0]
		var d := Content.unit(String(u.def))
		hud._insp_icon.texture = ArtCatalog.icon_of(u)
		hud._insp_name.text = "%s  (B%d)" % [String(d.get("name", u.def)), index + 1]
		hud._insp_hp.visible = true
		hud._insp_hp.max_value = maxf(1.0, float(u.max_hp))
		hud._insp_hp.value = float(u.hp)
		var info := "HP %d / %d" % [int(u.hp), int(u.max_hp)]
		var home: Dictionary = Floor11.floor_of(e, u)
		var depth := Floor11.floor_index(e, int(home.get("id", -1))) + 1
		hud._insp_name.text = "%s  (B%d)" % [String(d.get("name", u.def)), depth]
		var room: Dictionary = home.get("room", {})
		var repair_why := SimWorld.Understrike11.repair_why(w, e, home, u)   # B-305 (orch round22): the sim's own repair gate, "" when it repairs it this tick
		var repairing: bool = (home.get("vehicles", []) as Array).has(u) and SimWorld.Network13.BorerParts13.hurt(u) and repair_why == ""   # B-300: driving to its bay it says Moving
		var act := activity(w, e, u, repairing)
		if not (repairing and (act == "Ready" or act.begins_with("Moving"))):   # B-294: one state line: under repair the card says Repairing below, never Ready or Moving as well
			info += "
" + act
		var park_why := String(u.get(Trips13.PARK_WHY, ""))   # f5.card (B-295): no free bay on a full floor; the sim writes and clears it
		if park_why != "" and not act.contains(park_why):
			info += "
" + park_why
		var load_line := FloorCard13.carrier_line(w, u).replace(" exotics", " unclassified material")   # slice 6: never the raw name
		if NetworkPage13.trip_line(w, u) != "" and not FloorCard13.carries(u):
			load_line = ""   # B-339: an empty carrier's line would only say its name and where it goes, both already above
		for extra in [load_line, FloorCard13.queue_line(e.get("understrike_floors", []), int(u.id))]:   # G13: carrier load, repair queue
			if extra != "":
				info += "
" + extra
		if (home.get("vehicles", []) as Array).has(u) and SimWorld.Network13.BorerParts13.hurt(u):
			if repairing:
				info += "
Repairing" + ("  (priority)" if int(room.get("priority_vehicle", -1)) == int(u.id) else "")
			else:
				info += "
" + (repair_why if repair_why != "" else "Damaged: park it on a Workshop floor for repairs")   # B-305: why the sim does not repair it
		info += BorerPage13.insp_words(w, u, int(e.owner))   # G13 slice 4
		info += S7Hud.RefitPage13.insp_words(w, u, int(e.owner))   # G13 slice 7: packages by name, its refit
		var s6_line := FindsPage13.unit_line(w, e, u)   # G13 slice 6: what a splitter, cask carrier or ejector truck does and carries
		if s6_line != "":
			info += "\n" + s6_line
		info += "
Right-click the floor to move · A attack-move · S stop · H hold"
		if Floor11.in_cabin(e, int(u.id)) and Floor11.is_vehicle(e, u):   # dbg39: a cabin rider's right-click is a move order: it rides on, then drives there
			info += "\n" + CABIN_HINT
		elif Floor11.is_vehicle(e, u) and not Trips13._lift_ok(u):   # B-339: the lift is not offered to a machine the sim refuses there (the Leviathan)
			info += "\nToo big for the lift"
		else:
			info += "
Right-click the lift%s to send it to the surface" % (" or stairs" if not (home.get("vehicles", []) as Array).has(u) else "")
		hud._insp_info.text = info
		fit_info(hud)
		return
	if sel.size() > 1:
		var counts := {}
		var hp := 0.0
		var mhp := 0.0
		for u in sel:
			counts[u.def] = int(counts.get(u.def, 0)) + 1
			hp += float(u.hp)
			mhp += float(u.max_hp)
		hud._insp_icon.texture = ArtCatalog.icon_of(sel[0])
		var depths := {}
		for u in sel:
			depths[Floor11.floor_index(e, int(Floor11.floor_of(e, u).get("id", -1))) + 1] = true
		var where: Array = depths.keys()
		where.sort()
		hud._insp_name.text = "%d selected  (%s)" % [sel.size(), ", ".join(where.map(func(d): return "B%d" % d))]
		hud._insp_hp.visible = true
		hud._insp_hp.max_value = maxf(1.0, mhp)
		hud._insp_hp.value = hp
		hud._insp_info.text = "Total HP %d / %d
Right-click the floor to move here, including from other floors
A attack-move · S stop · H hold" % [int(hp), int(mhp)]
		hud._insp_counts.visible = true
		for def in counts:
			var tr := TextureRect.new()
			tr.texture = ArtCatalog.icon(String(def))
			tr.custom_minimum_size = Vector2(28, 28)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hud._insp_counts.add_child(tr)
			hud._insp_counts.add_child(hud.HT.make_label("%s x%d   " % [String(Content.unit(String(def)).get("name", def)), int(counts[def])], hud.HT.TEXT, 14))
		return
	if FindsPage13.inspect_picked(hud, w, e):   # G13 slice 6: a clicked find or refinery
		return
	if CivilPage13.inspect_clinic(hud, w, e, floor):   # G13 B-356: a picked clinic's own card
		return
	# the floor itself
	var room: Dictionary = floor.get("room", {})
	var name := "Unfitted floor" if room.is_empty() else String(Understrike11.room_def(room.type).name)
	hud._insp_icon.texture = ArtCatalog.icon("us_" + String(room.type) if not room.is_empty() else "us_dig")
	hud._insp_name.text = "B%d  ·  %s" % [index + 1, name]
	hud._insp_hp.visible = false
	if LabPage13.inspect(hud, w, e, floor):   # G13 slice 6: the lab floor, a clicked add-on lab
		return
	if CivilPage13.inspect_floor(hud, w, e, floor):   # G13 civil13: a civil floor's own card
		return
	var lines: Array = []
	lines.append(status_line(w, e, floor))
	if not room.is_empty():
		lines.append(CommandPage13.GUARD_WORDS if String(room.get("full13", "")) == "security" else String(Understrike11.room_def(room.type).function))
	var troops := Understrike11.infantry_on_floor(e, int(floor.id)).size()
	if Floor11.vehicle_capacity(floor) > 0:   # a floor with no vehicle bays (a full Storage) has no spaces line
		var passing := BunkerStack.bays_passing(floor, w)
		lines.append("Vehicle spaces %s%s  ·  troops %d" % [BunkerStack.bays_text(floor, true, w).replace("/", " / "), " + %d passing" % passing if passing > 0 else "", troops])
	else:
		lines.append("Troops %d" % troops)   # B-253: the stack's own bay count (a Leviathan takes two)
	var built: Array = []
	for work in floor.get("works", []):
		if String(work.state) != "done" or (String(work.kind) in ["stair", "foot"] and not bool(work.get("linked", false))):
			lines.append(work_line(index, work))   # anything still in hand gets its own line
		elif String(work.kind) == "wing":
			built.append(String(Works.template_def(work.template).name))
		elif String(work.kind) == "gallery":
			built.append("Vehicle Gallery")
		elif String(work.kind) != "corridor":
			built.append("Stairway to B%d" % (index + 2 if String(work.kind) == "stair" else index))
	if not built.is_empty():
		lines.append("Dug: " + ", ".join(built))
	if floor.has("blockage"):
		var bl: Dictionary = floor.blockage
		if bl.has("clearing"):
			lines.append("Clearing the main stairs to B%d  ·  %ds" % [index + 2, ceili(int(bl.clearing) * SimWorld.DT)])
		elif floor.has("occupied_by") and w.sys_state.has("network13"):   # slice 6 (review F-2)
			lines.append("Main stairs to B%d collapsed: infantry on B%d can reopen them from below" % [index + 2, index + 2])
		else:
			lines.append("Main stairs to B%d collapsed: reopen them or dig a bypass" % (index + 2))
	if index > 0 and w.sys_state.has("network13"):   # slice 6 (review F-2): the same stairs seen from below
		var up: Dictionary = e.understrike_floors[index - 1]
		if up.has("blockage") and up.has("occupied_by"):
			lines.append("Clearing the main stairs to B%d  ·  %ds" % [index, ceili(int(up.blockage.clearing) * SimWorld.DT)] if up.blockage.has("clearing") \
				else "Raiders hold B%d, main stairs up collapsed: Reopen Stairs clears them from here" % index)
	lines.append_array(FloorCard13.floor_lines(w, e, floor))   # G13: a full floor's state and bays, an upgrade's stage
	lines.append_array(CivilPage13.wing_lines(w, e, floor))   # G13 civil13: the clinic
	var portal_text := NetworkPage13.portal_line(w, e, floor)   # G13: the link portal's state and its link
	if portal_text != "":
		lines.append(portal_text)
	lines.append("Geology: %s" % String(floor.get("rock", "rock")).capitalize())
	if floor.has("next_stratum"):
		lines.append("Below: %s (surveyed)" % String(floor.next_stratum).capitalize())
	if floor.has("surface_exit"):
		lines.append("Surface exit open")
	elif floor.has("boring"):
		lines.append("Boring a surface exit")
	if lines.size() < 6:
		lines.append("Select units here, then right-click the lift or stairs")
	hud._insp_info.text = "\n".join(lines)
	fit_info(hud)


## B-339: the inspector's text at the largest size that fits the panel (14, at least 12), so its last line is never cut at 1280x720 or 1600x900.
const INFO_FS := 14
const INFO_FS_MIN := 12


static func fit_info(hud) -> void:
	var label: Label = hud._insp_info
	var room := info_room(hud)
	for fs in range(INFO_FS, INFO_FS_MIN - 1, -1):
		label.add_theme_font_size_override("font_size", fs)
		if info_height(label, room.x, fs) <= room.y:
			return


## The surface inspector keeps its own size.
func reset_info(hud) -> void:
	if hud._insp_info.get_theme_font_size("font_size") != INFO_FS:
		hud._insp_info.add_theme_font_size_override("font_size", INFO_FS)


## The width and height the inspector's text has: the bottom panel's, less its frame, the icon row and the hp bar.
static func info_room(hud) -> Vector2:
	var high: float = float(hud.BOTTOM_H) - UiKit.box("frame").get_minimum_size().y - 44.0 - (18.0 if hud._insp_hp.visible else 0.0) - (32.0 if hud._insp_counts.visible else 0.0) - MaglevPage13.map_room(hud)
	return Vector2(hud._insp_scroll.custom_minimum_size.x, high)


static func info_height(label: Label, width: float, fs: int) -> float:
	var f := label.get_theme_font("font")
	var gap := float(label.get_theme_constant("line_spacing"))
	var p := TextParagraph.new()
	p.width = width
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(label.text, f, fs)
	var n := p.get_line_count()
	return float(n) * f.get_height(fs) + float(n - 1) * gap


## What a bunker unit is doing, for the inspector.
## B-294 `repairing`: the vehicle stands in a bay of this workshop under repair: a trip that ends in this bunker no longer says "on its way" (the card says Repairing).
static func activity(w: SimWorld, e: Dictionary, u: Dictionary, repairing := false) -> String:
	var trip := NetworkPage13.trip_line(w, u)   # G13: a vehicle on a trip
	if repairing and trip != "" and int(SimWorld.Network13.trip_of(w, int(u.id)).get("to", -1)) == int(e.id):
		trip = ""
	if trip != "":
		return trip
	var job := NetworkPage13.job_line(w, u)   # G13: boring or lining a link
	if job != "":
		return job
	var o: Dictionary = u.get("uorder", {})
	var dest := Floor11.floor_index(e, int(o.get("floor_id", -1))) + 1
	if w != null and w.tick - int(u.get("ufire", -100)) < 30:
		return "Engaging raiders"
	if u.has("ustair"):
		var via := String(u.ustair.get("via", "rear" if bool(u.ustair.rear) else "main"))
		return "On the %s to B%d" % [{"rear": "rear stairs", "custom": "dug stairway"}.get(via, "main stairs"), Floor11.floor_index(e, int(u.ustair.to)) + 1]
	if u.has("understrike_march"):
		if w != null and w.tick > int(u.understrike_march.step_at) + 5:
			return "Waits at the closed stairs: goes to B%d when they open" % (Floor11.floor_index(e, int(u.understrike_march.floor_id)) + 1)
		return "On the main stairs to B%d" % (Floor11.floor_index(e, int(u.understrike_march.floor_id)) + 1)
	if String(o.get("phase", "")) == "blocked":
		var home: Dictionary = Floor11.floor_of(e, u)
		if Floor11.locked(home) and Floor11.sealed_in(home, u.get("ufp", Vector2.ZERO)):
			return "Sealed in by the lockdown: open the blast doors"
		var why := Floor11.way_error(w, e, u, SimWorld.Understrike11._floor(e, int(o.get("floor_id", -1)))) if w != null else ""   # slice 6 (review F-2)
		if why != "":
			return why
		return "Route to B%d blocked: retake the floor in between, reopen or bypass collapsed stairs, or restore the lift" % dest
	if (e.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(u.id)):
		var ride := dest if o.has("floor_id") else Floor11.floor_index(e, int(e.understrike_transfer.get("to", -1))) + 1   # B-277: no order: the cabin's own stop
		return "Riding the lift to B%d%s" % [ride, wait_tail(o, u)]
	# B-268: a carrier with no trip, standing for a hull under a plain order, says why once (the sim clears it)
	match String(o.get("type", "")):
		"hold": return "Holding position"
		"move", "attack_move":
			var verb := "Attack-moving" if String(o.type) == "attack_move" else "Moving"
			if String(o.get("phase", "")) == "lift":
				return "Waiting for the lift to B%d%s  ·  Prioritize Lift puts it on the next trip" % [dest, wait_tail(o)]
			if bool(o.get("reinforce", false)):
				return "Reinforcing B%d" % dest
			return "%s to B%d%s" % [verb, dest, wait_tail(o)]
	var train: Dictionary = SimWorld.Network13.Rail13.Trains13.train_of(w, u) if w != null else {}   # G13 slice 4
	if not train.is_empty():
		return "Waiting for %s to %s" % [train.name, SimWorld.Network13.Rail13.name_of(w, int(train.job.to))]
	return "Ready" if not u.has("force13") else "In the reaction force: ready"   # G13 slice 4


## " · <reason>" for an order that stands (uorder.wait13, B-263: the sim writes and clears it); "" when it does not.
static func wait_tail(o: Dictionary, u := {}) -> String:
	var why := String(o.get("wait13", u.get(Trips13.CABIN_WHY, "")))   # B-277: a carrier held in the cabin with no order keeps it on the unit
	return " · " + why if why != "" else ""


## One line for the inspector about a corridor, wing or stairway on the viewed floor.
static func work_line(index: int, work: Dictionary) -> String:
	var name := "Corridor"
	match String(work.kind):
		"wing": name = String(Works.template_def(work.template).name)
		"stair": name = "Stairway to B%d" % (index + 2)
		"foot": name = "Stairway to B%d" % index
	var cells: Array = work.cells
	match String(work.state):
		"digging": return "%s  ·  digging %d%%" % [name, int(100.0 * float(work.done) / maxi(1, cells.size()))]
		"fitting": return "%s  ·  fitting out" % name
		"fault": return "%s  ·  stopped at a fault: approve shoring or cancel the plan" % name
	if String(work.kind) == "wing":
		return "%s  ·  %s" % [name, String(Works.template_def(work.template).function)]
	if String(work.kind) in ["stair", "foot"] and not bool(work.get("linked", false)):
		return "%s  ·  the other end is still being dug" % name
	return "%s  ·  open" % name


static func status_line(w: SimWorld, e: Dictionary, floor: Dictionary) -> String:
	if floor.has("occupied_by"):
		return "OCCUPIED by raiders (strength %d)" % int(floor.get("occupation_strength", 2))
	if floor.has("raid"):
		return "RAID in progress at the lift landing"
	if int(floor.get("repair_ticks", 0)) > 0:
		return "Restoring the sector"
	var room: Dictionary = floor.get("room", {})
	var powered := w != null and Understrike11.bunker_has_power(w, e)
	if room.is_empty():
		return "Module slot free" + ("" if powered else "  ·  power offline")
	if int(room.get("remaining_ticks", 0)) > 0:
		return ("Building  %d%%" % int(100.0 * (1.0 - float(room.remaining_ticks) / maxf(1.0, float(Understrike11.room_def(room.type).get("ticks", Understrike11.ROOM_BUILD_TICKS)))))) + ("" if powered else "  ·  paused, no power")
	if Stock13.floor_off(room) or bool(room.get("off13", false)):   # B-232: a full floor with enabled=false is switched off too
		return "Switched off"   # B-230: the full floor's own switch; the line under it says the same
	if not bool(room.get("enabled", true)):
		return "Disabled"
	return "Online" if powered else "Power offline"


## Card buttons for the floor-view selection: stop / hold / attack-move.
func order(hud, kind: String) -> void:
	var fv = floor_view()
	if fv == null:
		return
	if kind == "attack_move":
		fv.attack_armed = true
		return
	fv._order(kind, Vector2.ZERO)


## Do all who cannot go stand in this bunker and only have no way there?
func _no_way(w: SimWorld, cmd: Dictionary, ids: Array, able: Array) -> bool:
	var Floor11 = SimWorld.UnderstrikeFloor11
	var e: Dictionary = w.entities.get(int(cmd.building_id), {})
	var dest: Dictionary = SimWorld.Understrike11._floor(e, int(cmd.floor_id))
	return ids.all(func(id):
		var unit: Dictionary = Floor11.find_unit(e, int(id))
		return able.has(id) or (not unit.is_empty() and Floor11.way_error(w, e, unit, dest) != ""))


## A floor-view order (right-click): preview it, then issue it or explain why not.
func command(hud, cmd: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if w == null:
		return
	var reason := w.preview_command(cmd)
	var ids: Array = cmd.get("bunker_unit_ids", [])
	if reason != "" and ids.size() > 1 and String(cmd.get("order", "")) in ["move", "attack_move"]:   # G13 review R2-7: who can go goes, the others say why
		var able: Array = ids.filter(func(id): return w.preview_command(cmd.merged({"bunker_unit_ids": [id]}, true)) == "")
		var part := cmd.merged({"bunker_unit_ids": able}, true)
		if not able.is_empty() and able.size() < ids.size() and _no_way(w, cmd, ids, able) and w.preview_command(part) == "":
			hud._issue(part)
			reason = "%d of %d stay%s: %s" % [ids.size() - able.size(), ids.size(), "s" if ids.size() - able.size() == 1 else "", reason]
	if reason == "":
		hud._issue(cmd)
	else:
		hud._hint.text = reason
		hud._hint.show()
		hud._push_alert(reason, hud.HT.RED)
