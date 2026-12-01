extends Control

## UNDERSTRIKE G11.1 — Bunker control HUD panel.

const Understrike11 = preload("res://sim/systems/understrike11.gd")
##
## Shown when the player is in floor view. Shows floor status, lift state,
## raid alerts, and quick commands (lift up/down, cross-section, return to
## surface). Selection state is shared with the floor view.

signal return_to_surface()
signal open_cross_section(variant: String)  # "angled" | "side"
signal call_lift(vehicle_id: int, up: bool)
signal place_room(def_id: String)
signal switch_floor(floor_id: int)

var entrance: Dictionary = {}
var floor_id: int = -1
var lift: Dictionary = {}
var raid: Dictionary = {}
var floors: Array = []
var powered: bool = false
var selected_vehicle: int = -1
var _btn_return: Button = null
var _btn_xsection_angled: Button = null
var _btn_xsection_side: Button = null
var _btn_lift_up: Button = null
var _btn_lift_down: Button = null
var _lbl_floor: Label = null
var _lbl_status: Label = null
var _lbl_raid: Label = null

const INK := Color("#0c1115")
const PANEL := Color("#1c282e")
const TEXT := Color("#d2dcda")
const AMBER := Color("#e6ba72")
const GREEN := Color("#8eb7a0")
const RED := Color("#e67a7a")

func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP

func display(entrance_arg: Dictionary, floor_id_arg: int, lift_arg: Dictionary, raid_arg: Dictionary,
		floors_arg: Array, powered_arg: bool, selected_vehicle_arg: int) -> void:
	entrance = entrance_arg
	floor_id = floor_id_arg
	lift = lift_arg
	raid = raid_arg
	floors = floors_arg
	powered = powered_arg
	selected_vehicle = selected_vehicle_arg
	_build_ui()
	show()

func _build_ui() -> void:
	# Clear existing children
	for c in get_children():
		if c is Button or c is Label:
			c.queue_free()

	var size := get_viewport_rect().size
	var px := size.x - 320
	var py := 40

	# Panel background
	var bg := ColorRect.new()
	bg.color = PANEL
	bg.size = Vector2(300, size.y - 80)
	bg.position = Vector2(px, 40)
	add_child(bg)

	# Floor label
	_lbl_floor = Label.new()
	_lbl_floor.position = Vector2(px + 16, 56)
	_lbl_floor.add_theme_font_size_override("font_size", 20)
	_lbl_floor.add_theme_color_override("font_color", AMBER)
	add_child(_lbl_floor)

	# Status
	_lbl_status = Label.new()
	_lbl_status.position = Vector2(px + 16, 82)
	_lbl_status.add_theme_font_size_override("font_size", 13)
	_lbl_status.add_theme_color_override("font_color", TEXT)
	add_child(_lbl_status)

	# Raid alert
	_lbl_raid = Label.new()
	_lbl_raid.position = Vector2(px + 16, 102)
	_lbl_raid.add_theme_font_size_override("font_size", 13)
	_lbl_raid.add_theme_color_override("font_color", RED)
	add_child(_lbl_raid)

	var y := 130

	# Return to surface
	_btn_return = _make_button(Vector2(px + 16, y), Vector2(268, 34), "V — Return to Surface", func():
		return_to_surface.emit())
	y += 44

	# Cross-section angled
	_btn_xsection_angled = _make_button(Vector2(px + 16, y), Vector2(132, 34), "G — Angled X-Section", func():
		open_cross_section.emit("angled"))
	var btn2 = _make_button(Vector2(px + 152, y), Vector2(132, 34), "C — Side X-Section", func():
		open_cross_section.emit("side"))
	add_child(btn2)
	y += 44

	# Lift up/down
	_btn_lift_up = _make_button(Vector2(px + 16, y), Vector2(132, 34), "1 — Lift Up", func():
		_call_lift_selected(true))
	_btn_lift_down = _make_button(Vector2(px + 152, y), Vector2(132, 34), "2 — Lift Down", func():
		_call_lift_selected(false))
	y += 44

	# Floor switcher (if multiple floors)
	if floors.size() > 1:
		var fl_label = Label.new()
		fl_label.position = Vector2(px + 16, y)
		fl_label.add_theme_font_size_override("font_size", 13)
		fl_label.add_theme_color_override("font_color", TEXT)
		fl_label.text = "Floor:"
		add_child(fl_label)
		y += 24
		for i in floors.size():
			var fid := int(floors[i].id)
			var b = _make_button(Vector2(px + 16, y), Vector2(268, 28), "B%d" % (i + 1), func(f=fid):
				switch_floor.emit(f))
			add_child(b)
			y += 32
		y += 12

	# Room build options (if floor has no room yet)
	var floors_arr: Array = entrance.get("understrike_floors", [])
	var room: Dictionary = {}
	for f in floors_arr:
		if int(f.id) == floor_id:
			room = f
			break
	if not room.is_empty() and (not room.has("room") or room.room.is_empty()):
		var bld_label = Label.new()
		bld_label.position = Vector2(px + 16, y)
		bld_label.add_theme_font_size_override("font_size", 13)
		bld_label.add_theme_color_override("font_color", TEXT)
		bld_label.text = "Build module:"
		add_child(bld_label)
		y += 24
		for def_id in ["a_understrike_workshop_wing", "a_understrike_security_junction",
				"a_understrike_barracks_wing", "a_understrike_storage_wing",
				"a_understrike_power_wing", "a_understrike_air_wing",
				"a_understrike_stairway", "a_understrike_corridor", "a_understrike_blast_door"]:
			var b = _make_button(Vector2(px + 16, y), Vector2(268, 28), def_id, func(d=def_id):
				place_room.emit(d))
			add_child(b)
			y += 30

	_update_labels()

func _make_button(pos: Vector2, size: Vector2, text: String, on_pressed: Callable) -> Button:
	var b = Button.new()
	b.position = pos
	b.size = size
	b.text = text
	b.pressed.connect(on_pressed)
	add_child(b)
	return b

func _update_labels() -> void:
	if _lbl_floor == null:
		return
	_lbl_floor.text = "B%d — %s" % [floor_id + 1, _floor_name()]
	var status := _room_status()
	_lbl_status.text = "Status: %s" % status
	_lbl_status.add_theme_color_override("font_color", _status_color(status))
	if raid.is_empty():
		_lbl_raid.text = "No raid"
		_lbl_raid.add_theme_color_override("font_color", GREEN)
	else:
		var atk: int = int(raid.get("attacker", -1))
		var atk_name := "Hostile"
		_lbl_raid.text = "RAID — contested by %s" % atk_name
		_lbl_raid.add_theme_color_override("font_color", RED)

func _floor_name() -> String:
	for f in floors:
		if int(f.id) == floor_id:
			var room: Dictionary = f.get("room", {})
			if not room.is_empty():
				return String(Understrike11.ROOMS.get(String(room.type), {}).get("name", "Sector"))
			return "Excavated sector"
	return "Floor"

func _room_status() -> String:
	for f in floors:
		if int(f.id) == floor_id:
			return _floor_room_status(f, powered)
	return "Unknown"

func _floor_room_status(floor: Dictionary, powered: bool) -> String:
	if floor.has("occupied_by"):
		return "Occupied"
	if floor.has("raid"):
		return "Contested"
	if int(floor.get("repair_ticks", 0)) > 0:
		return "Restoring structure"
	var room: Dictionary = floor.get("room", {})
	if room.is_empty():
		return "Unfitted"
	if int(room.get("remaining_ticks", 0)) > 0:
		return "Building" if powered else "Build paused"
	if not bool(room.get("enabled", true)):
		return "Disabled"
	if room.type == "workshop":
		if not powered:
			return "Power offline"
		if floor.get("vehicles", []).any(func(unit): return float(unit.hp) < float(unit.max_hp)):
			return "Repairing"
		return "Ready"
	return "Installed"

func _status_color(s: String) -> Color:
	match s:
		"Ready", "Installed": return GREEN
		"Unfitted": return Color("#7a898b")
		"Contested", "Occupied": return RED
		"Building": return AMBER
		"Build paused": return AMBER
		"Disabled": return Color("#7a898b")
		"Power offline": return RED
		"Repairing": return AMBER
		"Restoring structure": return AMBER
	return TEXT

func _call_lift_selected(up: bool) -> void:
	if selected_vehicle >= 0:
		call_lift.emit(selected_vehicle, up)
	else:
		# Find first vehicle on this floor
		for f in floors:
			if int(f.id) == floor_id:
				var vehicles: Array = f.get("vehicles", [])
				if vehicles.size() > 0:
					call_lift.emit(int(vehicles[0].id), up)
					return

func _process(delta: float) -> void:
	if visible:
		_update_labels()
