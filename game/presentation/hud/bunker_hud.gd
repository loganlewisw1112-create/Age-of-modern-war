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

var active := false
var switch = null           # UnderViewSwitch
var stack: Control = null
var _hidden: Array = []     # root children hidden on entry (restored on exit)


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


## Card signature: rebuild the card when the floor, its module or the selection changes.
func sig() -> String:
	var room: Dictionary = current_floor().get("room", {})
	var ids: Array = []
	for u in selected_units():
		ids.append(str(int(u.id)))
	return "|B%d|%s|%s|%s" % [floor_index(), String(room.get("type", "")), ",".join(ids), str(int(current_floor().get("room", {}).get("remaining_ticks", 0)) > 0)]


func set_mode(hud, on: bool, sw) -> void:
	switch = sw
	if on == active:
		hud._card_sig = "?"
		hud._refresh()
		return
	active = on
	var root: Control = hud.layer.root
	var keep := ["TopBar", "BottomPanel"]
	if on:
		_hidden.clear()
		for c in root.get_children():
			if c is CanvasItem and c.visible and not keep.has(String(c.name)) and c != hud._hover_lbl and c != hud._paused_banner:
				c.visible = false
				_hidden.append(c)
		var frame: Control = hud._minimap.get_parent()
		if stack == null or not is_instance_valid(stack):
			stack = BunkerStack.new()
			stack.name = "BunkerStack"
			stack.custom_minimum_size = hud._minimap.custom_minimum_size
			stack.size = hud._minimap.size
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
		if stack != null and is_instance_valid(stack):
			stack.visible = false
		hud._minimap.visible = true
	hud._card_sig = "?"
	hud._refresh()


## Called from hud._refresh(): keep the surface panels hidden (their own updates may re-show them).
func enforce(hud) -> void:
	for c in _hidden:
		if is_instance_valid(c) and c.visible:
			c.visible = false
	var strip = hud.cardbar.get("strip")   # facility-card strip + FRONT / ATTACK HERE flow bar: surface only
	if strip is CanvasItem and strip.visible:
		strip.visible = false
		if not _hidden.has(strip):
			_hidden.append(strip)
	var w: SimWorld = hud._world()
	if stack != null and is_instance_valid(stack) and w != null:
		var e := entrance()
		stack.show_bunker(e, floor_index(), not e.is_empty() and Understrike11.bunker_has_power(w, e))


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
		hud._insp_icon.texture = ArtCatalog.icon(String(u.def))
		hud._insp_name.text = "%s  (B%d)" % [String(d.get("name", u.def)), index + 1]
		hud._insp_hp.visible = true
		hud._insp_hp.max_value = maxf(1.0, float(u.max_hp))
		hud._insp_hp.value = float(u.hp)
		var info := "HP %d / %d" % [int(u.hp), int(u.max_hp)]
		var home: Dictionary = Floor11.floor_of(e, u)
		var depth := Floor11.floor_index(e, int(home.get("id", -1))) + 1
		hud._insp_name.text = "%s  (B%d)" % [String(d.get("name", u.def)), depth]
		info += "
" + activity(w, e, u)
		var room: Dictionary = home.get("room", {})
		if (home.get("vehicles", []) as Array).has(u) and float(u.hp) < float(u.max_hp):
			if room.get("type", "") == "workshop" and int(room.get("remaining_ticks", 0)) == 0:
				info += "
Repairing" + ("  (priority)" if int(room.get("priority_vehicle", -1)) == int(u.id) else "")
			else:
				info += "
Damaged: park it on a Workshop floor for repairs"
		info += "
Right-click the floor to move · A attack-move · S stop · H hold"
		info += "
Right-click the lift%s to send it to the surface" % (" or stairs" if not (home.get("vehicles", []) as Array).has(u) else "")
		hud._insp_info.text = info
		return
	if sel.size() > 1:
		var counts := {}
		var hp := 0.0
		var mhp := 0.0
		for u in sel:
			counts[u.def] = int(counts.get(u.def, 0)) + 1
			hp += float(u.hp)
			mhp += float(u.max_hp)
		hud._insp_icon.texture = ArtCatalog.icon(String(sel[0].def))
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
	# the floor itself
	var room: Dictionary = floor.get("room", {})
	var name := "Unfitted floor" if room.is_empty() else String(Understrike11.ROOMS[room.type].name)
	hud._insp_icon.texture = ArtCatalog.icon("us_" + String(room.type) if not room.is_empty() else "us_dig")
	hud._insp_name.text = "B%d  ·  %s" % [index + 1, name]
	hud._insp_hp.visible = false
	var lines: Array = []
	lines.append(status_line(w, e, floor))
	if not room.is_empty():
		lines.append(String(Understrike11.ROOMS[room.type].function))
	var troops := Understrike11.infantry_on_floor(e, int(floor.id)).size()
	lines.append("Vehicle bays %d / 2  ·  troops %d" % [floor.get("vehicles", []).size(), troops])
	lines.append("Geology: %s" % String(floor.get("rock", "rock")).capitalize())
	if floor.has("next_stratum"):
		lines.append("Below: %s (surveyed)" % String(floor.next_stratum).capitalize())
	if floor.has("surface_exit"):
		lines.append("Surface exit open")
	elif floor.has("boring"):
		lines.append("Boring a surface exit")
	lines.append("Select units here, then right-click the lift or stairs")
	hud._insp_info.text = "\n".join(lines)


## What a bunker unit is doing, for the inspector.
static func activity(w: SimWorld, e: Dictionary, u: Dictionary) -> String:
	var o: Dictionary = u.get("uorder", {})
	var dest := Floor11.floor_index(e, int(o.get("floor_id", -1))) + 1
	if w != null and w.tick - int(u.get("ufire", -100)) < 30:
		return "Engaging raiders"
	if u.has("ustair"):
		return "On the %s stairs to B%d" % ["rear" if bool(u.ustair.rear) else "main", Floor11.floor_index(e, int(u.ustair.to)) + 1]
	if u.has("understrike_march"):
		return "On the main stairs to B%d" % (Floor11.floor_index(e, int(u.understrike_march.floor_id)) + 1)
	if String(o.get("phase", "")) == "blocked":
		var home: Dictionary = Floor11.floor_of(e, u)
		if Floor11.locked(home) and Floor11.in_room(u.get("ufp", Vector2.ZERO)):
			return "Sealed in by the lockdown: open the blast doors"
		return "Route to B%d blocked: retake the floor in between, build rear stairways or restore the lift" % dest
	if (e.get("understrike_transfer", {}).get("unit_ids", []) as Array).has(int(u.id)):
		return "Riding the lift to B%d" % dest
	match String(o.get("type", "")):
		"hold": return "Holding position"
		"move", "attack_move":
			var verb := "Attack-moving" if String(o.type) == "attack_move" else "Moving"
			if String(o.get("phase", "")) == "lift":
				return "Waiting for the lift to B%d  ·  Prioritize Lift puts it on the next trip" % dest
			return "%s to B%d" % [verb, dest]
	return "Ready"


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
		return ("Building  %d%%" % int(100.0 * (1.0 - float(room.remaining_ticks) / Understrike11.ROOM_BUILD_TICKS))) + ("" if powered else "  ·  paused, no power")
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


## A floor-view order (right-click): preview it, then issue it or explain why not.
func command(hud, cmd: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if w == null:
		return
	var reason := w.preview_command(cmd)
	if reason == "":
		hud._issue(cmd)
	else:
		hud._hint.text = reason
		hud._hint.show()
		hud._push_alert(reason, hud.HT.RED)
