extends Control

signal floor_picked(index: int)
signal vehicle_picked(id: int)

const INK := Color("#0c1115")
const CONCRETE := Color("#454e54")
const STEEL := Color("#7a898b")
const AMBER := Color("#e6ba72")
const TEXT := Color("#d2dcda")
const VEHICLE_TINT := Color("#81abba")

var floors: Array = []
var active := 0
var mode := 0
var lift: Dictionary = {}
var infantry: Array = []
var quarters_floor_id := -1
var powered := false
var selected_vehicle := -1
var _floor_hits: Dictionary = {}
var _vehicle_hits: Dictionary = {}
var _background: GradientTexture2D
var _cabin_depth := 0.0
var _cabin_target := 0.0
var _cabin_floor_id := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_background = GradientTexture2D.new()
	_background.gradient = Gradient.new()
	_background.gradient.set_color(0, Color("#1c282e"))
	_background.gradient.set_color(1, INK)
	_background.gradient.add_point(0.55, Color("#0c1319"))
	_background.fill = GradientTexture2D.FILL_RADIAL
	_background.fill_from = Vector2(0.55, 0.40)
	_background.fill_to = Vector2(1.0, 1.0)
	mouse_exited.connect(queue_redraw)
	hide()


func display(entrance: Dictionary, depth: int, view_mode: int, has_power: bool, vehicle_id: int) -> void:
	mode = view_mode
	floors = entrance.get("understrike_floors", [])
	if mode == 0 or floors.is_empty():
		hide()
		return
	active = floors.size() - 1 if depth < 0 else mini(depth, floors.size() - 1)
	lift = entrance.get("understrike_lift", {})
	infantry = SimWorld.Understrike11.bunked_infantry(entrance)
	quarters_floor_id = SimWorld.Understrike11.infantry_floor(entrance, {})
	_update_cabin_depth()
	powered = has_power
	selected_vehicle = vehicle_id
	show()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or mode != 1 or lift.is_empty():
		return
	if absf(_cabin_depth - _cabin_target) > 0.001:
		_cabin_depth = lerpf(_cabin_depth, _cabin_target, 1.0 - exp(-24.0 * delta))
		queue_redraw()


func _update_cabin_depth() -> void:
	if lift.is_empty():
		_cabin_floor_id = -1
		return
	_cabin_target = 0.0
	if lift.phase == "travelling":
		var progress := clampf(float(lift.ticks) / SimWorld.Understrike11.TRAVEL_TICKS, 0.0, 1.0)
		_cabin_target = smoothstep(0.0, 1.0, progress if lift.up else 1.0 - progress)
	elif lift.up and lift.phase == "opening":
		_cabin_target = 1.0
	if _cabin_floor_id != int(lift.floor_id):
		_cabin_floor_id = int(lift.floor_id)
		_cabin_depth = _cabin_target


func _draw() -> void:
	_floor_hits.clear()
	_vehicle_hits.clear()
	if floors.is_empty():
		return
	draw_texture_rect(_background, Rect2(Vector2.ZERO, size), false)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("#53616a"), false)
	draw_rect(Rect2(1, 1, size.x - 2, 34), Color("#121a20"))
	draw_rect(Rect2(14, 12, 3, 14), AMBER)
	draw_line(Vector2(14, 35), Vector2(size.x - 14, 35), Color("#34434b"))
	_label(Vector2(24, 24), "Bunker cutaway" if mode == 1 else "Floor B%d" % (active + 1), TEXT, 16)
	if mode == 1:
		_draw_cutaway()
	else:
		_draw_floor()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		queue_redraw()
		return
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
	draw_rect(Rect2(69, 44, 47, size.y - 64), Color("#343b3d"))
	draw_rect(Rect2(74, 45, 37, size.y - 65), Color("#10171b"))
	for x in [79, 105]:
		draw_line(Vector2(x, 45), Vector2(x, size.y - 20), CONCRETE, 2)
	for y in range(49, int(size.y) - 21, 12):
		draw_line(Vector2(80, y), Vector2(104, y), Color("#242f34"), 1)
	for depth in range(first, end):
		var y := 87.0 + (depth - first) * 77.0
		var floor: Dictionary = floors[depth]
		var selected := depth == active
		var row := Rect2(11, y - 42, size.x - 25, 69)
		_floor_hits[depth] = row
		var hover := row.has_point(get_local_mouse_position())
		if selected or hover:
			draw_rect(Rect2(13, y - 11, 44, 25), Color("#3b362b") if selected else Color("#26363d"))
		_label(Vector2(23, y + 6), "B%d" % (depth + 1), AMBER if selected else TEXT, 16)
		_draw_module(floor, Vector2(116, y), 0.78, selected)
		_draw_landing(Vector2(107, y + 1), 0.67, selected)
		draw_circle(Vector2(349, y - 13), 2.0, _status_color(floor))
		_label(Vector2(357, y - 9), _room_status(floor), TEXT, 11)
		var occupancy := "%d / 2 bays" % floor.get("vehicles", []).size()
		var stationed := _stationed(floor).size()
		if stationed > 0:
			occupancy += " · %d troops" % stationed
		_label(Vector2(354, y + 8), occupancy, TEXT, 11)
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
	var y := clampf(47.0 + _cabin_depth * (40.0 + 77.0 * target) - first * 77.0, 46.0, size.y - 40.0)
	draw_rect(Rect2(79, y - 3, 26, 15), Color("#4f6160"))
	draw_rect(Rect2(79, y - 3, 26, 15), AMBER, false, 2)
	var cargo: Array = lift.get("units", [])
	for index in cargo.size():
		_draw_vehicle(cargo[index], Vector2(86 + index * 11, y + 6), 12.0)


func _draw_floor() -> void:
	var floor: Dictionary = floors[active]
	var origin := Vector2(71, 150)
	_draw_module(floor, origin, 1.16, true)
	_draw_landing(Vector2(27, 148), 1.08, true)
	_label(Vector2(17, 113), "Lift access", TEXT, 12)
	var occupants: Array = floor.get("vehicles", [])
	var room: Dictionary = floor.get("room", {})
	var module_note := "Module slot available"
	if not room.is_empty():
		module_note = String(SimWorld.Understrike11.ROOMS[room.type].get("function", "Module fitted • service controls pending"))
	_label(Vector2(19, 188), module_note, TEXT, 12)
	if int(lift.get("floor_id", -1)) == int(floor.id):
		var route := "Lift to surface" if bool(lift.up) else "Lift to B%d" % (active + 1)
		var count: int = lift.get("units", []).size()
		_label(Vector2(285, 188), "%s  •  %d aboard" % [route, count], AMBER, 12)
	draw_line(Vector2(16, 199), Vector2(size.x - 16, 199), CONCRETE)
	draw_circle(Vector2(19, 212), 2.5, _status_color(floor))
	_label(Vector2(28, 216), _room_status(floor), TEXT, 12)
	_label(Vector2(size.x - 125, 216), "Vehicle bays  %d / 2" % occupants.size(), TEXT, 12)
	for i in occupants.size():
		var unit: Dictionary = occupants[i]
		var hp := roundi(100.0 * float(unit.hp) / maxf(float(unit.max_hp), 1.0))
		var name := String(Content.unit(unit.def).get("name", unit.def))
		var line := "%s #%d   %d%% health" % [name, unit.id, hp]
		if int(room.get("priority_vehicle", -1)) == int(unit.id):
			line += "   PRIORITY REPAIR"
		var row := Rect2(15, 222 + i * 29, size.x - 30, 27)
		_vehicle_hits[unit.id].append(row)
		if selected_vehicle == int(unit.id) or row.has_point(get_local_mouse_position()):
			draw_rect(row, Color("#303c3a"))
		_label(Vector2(21, row.position.y + 15), line, AMBER if hp < 100 else TEXT, 13)
		_meter(Rect2(21, row.position.y + 20, size.x - 42, 3), hp / 100.0, AMBER if hp < 100 else Color("#83aa82"))
	if occupants.is_empty():
		var occupancy := "No vehicles parked"
		if not _stationed(floor).is_empty():
			occupancy = "%d infantry stationed here" % _stationed(floor).size()
		_label(Vector2(19, 240), occupancy, TEXT, 13)


func _room_status(floor: Dictionary) -> String:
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


func _status_color(floor: Dictionary) -> Color:
	match _room_status(floor):
		"Ready", "Installed":
			return Color("#8eb7a0")
		"Unfitted":
			return STEEL
	return AMBER


func _meter(rect: Rect2, value: float, tint: Color) -> void:
	draw_rect(rect, Color("#263235"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(value, 0.0, 1.0), rect.size.y)), tint)


func _draw_module(floor: Dictionary, origin: Vector2, scale: float, selected: bool) -> void:
	var room: Dictionary = floor.get("room", {})
	var type := String(room.get("type", ""))
	var tint := Color("#857356") if selected else CONCRETE
	var back := origin + Vector2(27, -20) * scale
	var rear := back + Vector2(255, 0) * scale
	var front := origin + Vector2(255, 28) * scale
	var wall_height := Vector2(0, 31) * scale
	var slab := Vector2(0, 10) * scale
	_shaded_face(PackedVector2Array([origin + slab, front + slab, rear + slab,
		rear + slab + Vector2(10, 7), front + slab + Vector2(10, 7), origin + slab + Vector2(10, 7)]),
		Color("#080c10"), Color("#0d1318"))
	_shaded_face(PackedVector2Array([back - wall_height, rear - wall_height, rear, back]),
		Color("#4a5455"), Color("#202c32"))
	_shaded_face(PackedVector2Array([rear - wall_height, rear, front, front - wall_height]),
		Color("#29353a"), Color("#141e24"))
	_shaded_face(PackedVector2Array([back, rear, front, origin]), Color("#253439"), Color("#62706e"))
	_shaded_face(PackedVector2Array([origin, front, front + slab, origin + slab]),
		Color("#3f4e52"), Color("#19242a"))
	draw_line(origin, front, tint, 1.4, true)
	draw_line(back - wall_height, rear - wall_height, STEEL.darkened(0.35), 1.4, true)
	draw_line(rear - wall_height, front - wall_height, CONCRETE, 1.4, true)
	for i in range(1, 7):
		var x := float(i) / 7.0
		draw_line(back.lerp(rear, x), origin.lerp(front, x), Color(Color("#74807c"), 0.24), 1, true)
	draw_line(back.lerp(origin, 0.56), rear.lerp(front, 0.56), Color(Color("#74807c"), 0.24), 1, true)
	for i in range(4):
		var p := back + Vector2(12.0 + i * 66.0, -25.0) * scale
		draw_rect(Rect2(p, Vector2(4, 25) * scale), Color("#202a2e"))
		draw_rect(Rect2(p + Vector2(4, 0) * scale, Vector2(3, 22) * scale), Color("#697373"))
		var lamp := p + Vector2(13, 5) * scale
		var light := Color("#abd4ba") if powered else Color("#87664e")
		draw_rect(Rect2(lamp - Vector2(2, 2) * scale, Vector2(20, 6) * scale), Color("#192226"))
		draw_rect(Rect2(lamp, Vector2(16, 1.6) * scale), light)
		draw_colored_polygon(PackedVector2Array([lamp, lamp + Vector2(16, 0) * scale,
			lamp + Vector2(30, 31) * scale, lamp + Vector2(-16, 31) * scale]), Color(light, 0.08))
	var ticks := int(room.get("remaining_ticks", 0))
	if ticks > 0:
		var worksite := back + Vector2(15, -15) * scale
		draw_rect(Rect2(worksite, Vector2(42, 16) * scale), Color("#313c3d"), false, 2)
		_meter(Rect2(worksite + Vector2(0, 19) * scale, Vector2(42, 3) * scale),
			1.0 - float(ticks) / SimWorld.Understrike11.ROOM_BUILD_TICKS, AMBER)
	else:
		_draw_equipment(type, back + Vector2(18, -4) * scale, scale)
		var stationed := _stationed(floor)
		for i in stationed.size():
			_draw_vehicle(stationed[i], back + Vector2(85 + i * 17, 4) * scale, 18.0 * scale)
	var label := String(SimWorld.Understrike11.ROOMS.get(type, {}).get("name", "Excavated sector"))
	_label(back + Vector2(9, -32) * scale, label, AMBER if selected else TEXT, maxi(11, roundi(13 * scale)))
	var vehicles: Array = floor.get("vehicles", [])
	for i in 2:
		var point := origin + Vector2(105 + i * 75, 7 + i * 8) * scale
		var bay := Rect2(point - Vector2(26, 16) * scale, Vector2(53, 29) * scale)
		var occupied := i < vehicles.size()
		var highlighted := occupied and mode == 2 and selected_vehicle == int(vehicles[i].id)
		_bay_outline(point, scale, AMBER if highlighted else Color(Color("#99a69a"), 0.65))
		if occupied:
			_draw_vehicle(vehicles[i], point, 45.0 * scale)
			if mode == 2:
				_vehicle_hits[vehicles[i].id] = [bay]
		elif mode == 2:
			_label(point + Vector2(-14, 3) * scale, "Bay %d" % (i + 1), TEXT, 11)


func _bay_outline(point: Vector2, scale: float, color: Color) -> void:
	var corners := PackedVector2Array([point + Vector2(-24, -12) * scale,
		point + Vector2(28, -6) * scale, point + Vector2(20, 13) * scale,
		point + Vector2(-32, 7) * scale])
	for i in 4:
		var start := corners[i]
		var before := corners[posmod(i - 1, 4)]
		var after := corners[(i + 1) % 4]
		draw_line(start, start.lerp(before, 0.22), color, 1.6, true)
		draw_line(start, start.lerp(after, 0.22), color, 1.6, true)


func _draw_landing(p: Vector2, scale: float, selected: bool) -> void:
	var left := p - Vector2(12, 0) * scale
	var rear := p + Vector2(7, -11) * scale
	var right := p + Vector2(39, -6) * scale
	var front := p + Vector2(22, 7) * scale
	_shaded_face(PackedVector2Array([rear, right, front, left]), Color("#27343a"), Color("#58615e"))
	var slab := Vector2(0, 5) * scale
	_shaded_face(PackedVector2Array([left, front, front + slab, left + slab]), CONCRETE, INK)
	draw_line(left, front, STEEL.darkened(0.3), 1.0, true)
	for divider in [0.25, 0.46, 0.67]:
		var x: float = divider
		draw_line(left.lerp(front, x), rear.lerp(right, x), AMBER.darkened(0.25) if selected else STEEL, 1.4, true)


func _shaded_face(points: PackedVector2Array, top: Color, bottom: Color) -> void:
	var colors := PackedColorArray()
	for i in points.size():
		colors.append(top if i < points.size() / 2.0 else bottom)
	draw_polygon(points, colors)


func _draw_equipment(type: String, point: Vector2, scale: float) -> void:
	match type:
		"workshop":
			for x in [0.0, 34.0]:
				var post := point + Vector2(x, -24) * scale
				_equipment_box(post, Vector2(5, 27) * scale, scale, Color("#927549"))
			_equipment_box(point - Vector2(0, 25) * scale, Vector2(39, 4) * scale, scale, AMBER)
			_equipment_box(point + Vector2(9, -4) * scale, Vector2(18, 10) * scale, scale, Color("#7a5143"))
			var hoist := point + Vector2(20, -20) * scale
			draw_line(hoist, hoist + Vector2(0, 11) * scale, STEEL, 1.5, true)
			draw_arc(hoist + Vector2(2, 12) * scale, 2.3 * scale, 0, PI * 1.5, 8, AMBER, 1.2, true)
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


func _equipment_box(p: Vector2, dimensions: Vector2, scale: float, color: Color) -> void:
	var right := p + Vector2(dimensions.x, 0)
	var back := Vector2(4, -3) * scale
	var bottom := Vector2(0, dimensions.y)
	draw_colored_polygon(PackedVector2Array([p, p + back, right + back, right]), color.lightened(0.24))
	draw_colored_polygon(PackedVector2Array([right, right + back, right + back + bottom, right + bottom]),
		color.darkened(0.4))
	draw_rect(Rect2(p, dimensions), color)


func _draw_vehicle(unit: Dictionary, point: Vector2, limit: float) -> void:
	var sprite := ArtCatalog.entity_sprite({"id": unit.id, "def": unit.def, "kind": "unit",
		"facing": 0.0}, VEHICLE_TINT, 0.0)
	var texture: Texture2D = sprite.texture
	var raw := texture.get_size()
	var bounds := raw * (limit / maxf(raw.x, raw.y))
	draw_texture_rect(texture, Rect2(point - bounds * Vector2(0.5, 0.70), bounds), false)


func _stationed(floor: Dictionary) -> Array:
	return infantry.filter(func(unit):
		return int(unit.get("understrike_floor_id", quarters_floor_id)) == int(floor.id))


func _label(point: Vector2, text: String, color: Color, font_size: int) -> void:
	draw_string(ThemeDB.fallback_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
