extends Control

signal floor_picked(index: int)
signal vehicle_picked(id: int)

const INK := Color("#0d151a")
const CONCRETE := Color("#53636a")
const STEEL := Color("#829397")
const AMBER := Color("#e0b76e")
const TEXT := Color("#c8d3d1")
const VEHICLE_TINT := Color("#81abba")

var floors: Array = []
var active := 0
var mode := 0
var lift: Dictionary = {}
var powered := false
var selected_vehicle := -1
var _floor_hits: Dictionary = {}
var _vehicle_hits: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func display(entrance: Dictionary, depth: int, view_mode: int, has_power: bool, vehicle_id: int) -> void:
	mode = view_mode
	floors = entrance.get("understrike_floors", [])
	if mode == 0 or floors.is_empty():
		hide()
		return
	active = floors.size() - 1 if depth < 0 else mini(depth, floors.size() - 1)
	lift = entrance.get("understrike_lift", {})
	powered = has_power
	selected_vehicle = vehicle_id
	show()
	queue_redraw()


func _draw() -> void:
	_floor_hits.clear()
	_vehicle_hits.clear()
	if floors.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), CONCRETE, false)
	draw_rect(Rect2(1, 1, size.x - 2, 30), Color("#1b292e"))
	_label(Vector2(14, 21), "UNDERSTRIKE / " + ("CUTAWAY" if mode == 1 else "FLOOR B%d" % (active + 1)), AMBER, 15)
	if mode == 1:
		_draw_cutaway()
	else:
		_draw_floor()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for id in _vehicle_hits:
		for hit in _vehicle_hits[id]:
			if hit.has_point(event.position):
				vehicle_picked.emit(id)
				accept_event()
				return
	for index in _floor_hits:
		if _floor_hits[index].has_point(event.position):
			floor_picked.emit(index)
			accept_event()
			return


func _draw_cutaway() -> void:
	var first := clampi(active - 1, 0, maxi(0, floors.size() - 3))
	var end := mini(first + 3, floors.size())
	draw_rect(Rect2(70, 43, 45, size.y - 62), Color("#26343b"))
	draw_line(Vector2(75, 44), Vector2(75, size.y - 20), STEEL, 2)
	draw_line(Vector2(109, 44), Vector2(109, size.y - 20), STEEL, 2)
	for depth in range(first, end):
		var y := 87.0 + (depth - first) * 77.0
		var floor: Dictionary = floors[depth]
		var selected := depth == active
		var row := Rect2(11, y - 42, size.x - 25, 69)
		_floor_hits[depth] = row
		if selected:
			draw_rect(row, Color("#1d2a2c"))
		_label(Vector2(19, y + 4), "B%d" % (depth + 1), AMBER if selected else TEXT, 16)
		_draw_module(floor, Vector2(116, y), 0.78, selected)
		_label(Vector2(354, y - 9), _room_status(floor), TEXT, 11)
		_label(Vector2(354, y + 8), "%d / 2 bays" % floor.get("vehicles", []).size(), TEXT, 11)
	_draw_cabin(first)
	_label(Vector2(17, size.y - 12), "Floors %d–%d of %d  •  Select a level to inspect it" % [first + 1, end, floors.size()], TEXT, 11)


func _draw_cabin(first: int) -> void:
	if lift.is_empty():
		return
	var target := -1
	for index in floors.size():
		if int(floors[index].id) == int(lift.floor_id):
			target = index
			break
	if target < 0:
		return
	var down := 0.0
	if lift.phase == "travelling":
		var progress := clampf(float(lift.ticks) / SimWorld.Understrike11.TRAVEL_TICKS, 0, 1)
		down = smoothstep(0.0, 1.0, progress if lift.up else 1.0 - progress)
	elif lift.up and lift.phase == "opening":
		down = 1.0
	var y := clampf(47.0 + down * (40.0 + 77.0 * target) - first * 77.0, 46.0, size.y - 40.0)
	draw_rect(Rect2(79, y - 3, 26, 15), Color("#4f6160"))
	draw_rect(Rect2(79, y - 3, 26, 15), AMBER, false, 2)
	var cargo: Array = lift.get("units", [])
	for index in cargo.size():
		_draw_vehicle(cargo[index], Vector2(86 + index * 11, y + 6), 12.0)


func _draw_floor() -> void:
	var floor: Dictionary = floors[active]
	var origin := Vector2(71, 150)
	_draw_module(floor, origin, 1.16, true)
	_quad(PackedVector2Array([Vector2(15, 121), Vector2(54, 121), Vector2(75, 145),
		Vector2(36, 145)]), Color("#39454a"), STEEL)
	_label(Vector2(15, 108), "Lift access", TEXT, 12)
	for i in range(4):
		draw_line(Vector2(22 + i * 8, 125), Vector2(32 + i * 8, 138), AMBER, 2, true)
	var occupants: Array = floor.get("vehicles", [])
	var room: Dictionary = floor.get("room", {})
	var module_note := "Module slot available"
	if not room.is_empty():
		module_note = "Powered vehicle service" if room.type == "workshop" else "Module fitted • service controls pending"
	_label(Vector2(19, 188), module_note, TEXT, 12)
	if int(lift.get("floor_id", -1)) == int(floor.id):
		var route := "Lift to surface" if bool(lift.up) else "Lift to B%d" % (active + 1)
		var count: int = lift.get("units", []).size()
		_label(Vector2(285, 188), "%s  •  %d aboard" % [route, count], AMBER, 12)
	_label(Vector2(19, 210), "MODULE  %s   |   VEHICLE BAYS  %d / 2" % [_room_status(floor), occupants.size()], TEXT, 12)
	for i in occupants.size():
		var unit: Dictionary = occupants[i]
		var hp := roundi(100.0 * float(unit.hp) / maxf(float(unit.max_hp), 1.0))
		var name := String(Content.unit(unit.def).get("name", unit.def))
		var line := "%s #%d   %d%% health" % [name, unit.id, hp]
		if int(room.get("priority_vehicle", -1)) == int(unit.id):
			line += "   PRIORITY REPAIR"
		var row := Rect2(15, 222 + i * 29, size.x - 30, 27)
		_vehicle_hits[unit.id].append(row)
		if selected_vehicle == int(unit.id):
			draw_rect(row, Color("#394944"))
		_label(Vector2(21, row.position.y + 15), line, AMBER if hp < 100 else TEXT, 13)
		_meter(Rect2(21, row.position.y + 20, size.x - 42, 3), hp / 100.0, AMBER if hp < 100 else Color("#83aa82"))
	if occupants.is_empty():
		_label(Vector2(19, 240), "No vehicles parked", TEXT, 13)


func _room_status(floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	if room.is_empty():
		return "Unfitted"
	if int(room.get("remaining_ticks", 0)) > 0:
		return "Building" if powered else "Build paused"
	if room.type == "workshop":
		if not powered:
			return "Power offline"
		if floor.get("vehicles", []).any(func(unit): return float(unit.hp) < float(unit.max_hp)):
			return "Repairing"
		return "Ready"
	return "Installed"


func _meter(rect: Rect2, value: float, tint: Color) -> void:
	draw_rect(rect, Color("#263235"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(value, 0.0, 1.0), rect.size.y)), tint)


func _draw_module(floor: Dictionary, origin: Vector2, scale: float, selected: bool) -> void:
	var room: Dictionary = floor.get("room", {})
	var type := String(room.get("type", ""))
	var tint := AMBER if selected else CONCRETE
	var back := origin + Vector2(27, -20) * scale
	var rear := back + Vector2(255, 0) * scale
	var front := origin + Vector2(255, 28) * scale
	_quad(PackedVector2Array([back, rear, rear - Vector2(0, 28) * scale,
		back - Vector2(0, 28) * scale]), Color("#35464b"), CONCRETE)
	_quad(PackedVector2Array([origin, back, rear, front]), Color("#485759"), tint)
	_quad(PackedVector2Array([origin, front, front + Vector2(0, 9) * scale,
		origin + Vector2(0, 9) * scale]), Color("#26363d"), CONCRETE)
	for i in range(1, 9):
		var x := i * 26.0
		var point := back + Vector2(x, 0) * scale
		draw_line(point, point + Vector2(-18, 14) * scale, Color("#59696c"), 1.1)
	for i in range(5):
		var x := 10.0 + i * 52.0
		draw_rect(Rect2(back + Vector2(x, -25) * scale, Vector2(5, 25) * scale), CONCRETE)
		draw_rect(Rect2(back + Vector2(x + 9, -21) * scale, Vector2(14, 2) * scale), Color("#accabb"))
	var ticks := int(room.get("remaining_ticks", 0))
	if ticks > 0:
		var worksite := back + Vector2(15, -15) * scale
		draw_rect(Rect2(worksite, Vector2(42, 16) * scale), Color("#313c3d"), false, 2)
		_meter(Rect2(worksite + Vector2(0, 19) * scale, Vector2(42, 3) * scale), 1.0 - ticks / 100.0, AMBER)
	else:
		_draw_equipment(type, back + Vector2(18, -4) * scale, scale)
	var label := String(SimWorld.Understrike11.ROOMS.get(type, {}).get("name", "Excavated sector"))
	_label(back + Vector2(9, -32) * scale, label, AMBER if selected else TEXT, maxi(11, roundi(13 * scale)))
	var vehicles: Array = floor.get("vehicles", [])
	for i in 2:
		var point := origin + Vector2(105 + i * 75, 7 + i * 8) * scale
		var bay := Rect2(point - Vector2(26, 16) * scale, Vector2(53, 29) * scale)
		var occupied := i < vehicles.size()
		var highlighted := occupied and mode == 2 and selected_vehicle == int(vehicles[i].id)
		draw_rect(bay, AMBER if highlighted else Color("#718276"), false, 1.5)
		if occupied:
			_draw_vehicle(vehicles[i], point, 45.0 * scale)
			if mode == 2:
				_vehicle_hits[vehicles[i].id] = [bay]
		elif mode == 2:
			_label(point + Vector2(-14, 3) * scale, "Bay %d" % (i + 1), TEXT, 11)


func _draw_equipment(type: String, point: Vector2, scale: float) -> void:
	match type:
		"workshop":
			draw_rect(Rect2(point - Vector2(0, 22) * scale, Vector2(8, 25) * scale), STEEL)
			draw_rect(Rect2(point + Vector2(29, -22) * scale, Vector2(8, 25) * scale), STEEL)
			draw_rect(Rect2(point + Vector2(0, -22) * scale, Vector2(37, 4) * scale), AMBER)
			draw_rect(Rect2(point + Vector2(11, -5) * scale, Vector2(14, 9) * scale), Color("#744f42"))
		"storage":
			for i in range(3):
				var origin := point + Vector2(i * 14, -11) * scale
				draw_rect(Rect2(origin, Vector2(12, 12) * scale), Color("#79866b"))
				draw_line(origin + Vector2(0, 4) * scale, origin + Vector2(12, 4) * scale, INK, 1)
		"barracks":
			for i in range(2):
				var origin := point + Vector2(i * 20, -7) * scale
				draw_rect(Rect2(origin, Vector2(17, 9) * scale), Color("#79866b"))
				draw_rect(Rect2(origin, Vector2(5, 9) * scale), TEXT)
		"power":
			for i in range(2):
				var origin := point + Vector2(i * 17, -14) * scale
				draw_rect(Rect2(origin, Vector2(14, 17) * scale), STEEL)
				draw_circle(origin + Vector2(7, 5) * scale, 2.0 * scale, AMBER)
				draw_line(origin + Vector2(3, 12) * scale, origin + Vector2(11, 12) * scale, INK, 2)
		"air":
			draw_line(point - Vector2(0, 17) * scale, point + Vector2(34, -17) * scale, STEEL, 4 * scale)
			for i in range(2):
				var center := point + Vector2(8 + i * 19, -6) * scale
				draw_circle(center, 7 * scale, STEEL)
				draw_arc(center, 4 * scale, 0, TAU, 12, INK, 2)
		"security":
			draw_rect(Rect2(point - Vector2(0, 6) * scale, Vector2(34, 9) * scale), STEEL)
			for i in range(3):
				draw_rect(Rect2(point + Vector2(2 + i * 11, -15) * scale, Vector2(9, 7) * scale), Color("#80a99a"))


func _draw_vehicle(unit: Dictionary, point: Vector2, limit: float) -> void:
	var sprite := ArtCatalog.entity_sprite({"id": unit.id, "def": unit.def, "kind": "unit",
		"facing": 0.0}, VEHICLE_TINT, 0.0)
	var texture: Texture2D = sprite.texture
	var raw := texture.get_size()
	var bounds := raw * (limit / maxf(raw.x, raw.y))
	draw_texture_rect(texture, Rect2(point - bounds * Vector2(0.5, 0.70), bounds), false)


func _quad(points: PackedVector2Array, fill: Color, edge: Color) -> void:
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, edge, 1.4, true)


func _label(point: Vector2, text: String, color: Color, font_size: int) -> void:
	draw_string(ThemeDB.fallback_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
