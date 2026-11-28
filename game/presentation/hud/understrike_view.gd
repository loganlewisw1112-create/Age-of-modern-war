extends Control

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func display(entrance: Dictionary, depth: int, view_mode: int) -> void:
	mode = view_mode
	floors = entrance.get("understrike_floors", [])
	if mode == 0 or floors.is_empty():
		hide()
		return
	active = floors.size() - 1 if depth < 0 else mini(depth, floors.size() - 1)
	lift = entrance.get("understrike_lift", {})
	show()
	queue_redraw()


func _draw() -> void:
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
		_label(Vector2(19, y + 4), "B%d" % (depth + 1), AMBER if selected else TEXT, 16)
		_draw_module(floor, Vector2(116, y), 0.78, selected)
	_draw_cabin(first)
	_label(Vector2(17, size.y - 12), "Floors %d–%d of %d" % [first + 1, end, floors.size()], TEXT, 11)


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
	for i in occupants.size():
		var unit: Dictionary = occupants[i]
		var hp := roundi(100.0 * float(unit.hp) / maxf(float(unit.max_hp), 1.0))
		var name := String(Content.unit(unit.def).get("name", unit.def))
		var line := "%s #%d   %d%% health" % [name, unit.id, hp]
		var room: Dictionary = floor.get("room", {})
		if int(room.get("priority_vehicle", -1)) == int(unit.id):
			line += "   PRIORITY REPAIR"
		_label(Vector2(19, 240 + i * 21), line, AMBER if hp < 100 else TEXT, 13)
	if occupants.is_empty():
		_label(Vector2(19, 240), "No vehicles parked", TEXT, 13)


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
	_draw_equipment(type, back + Vector2(18, -4) * scale, scale)
	var label := String(SimWorld.Understrike11.ROOMS.get(type, {}).get("name", "Excavated sector"))
	if int(room.get("remaining_ticks", 0)) > 0:
		label += " · building"
	_label(back + Vector2(9, -32) * scale, label, AMBER if selected else TEXT, maxi(11, roundi(13 * scale)))
	var vehicles: Array = floor.get("vehicles", [])
	for i in vehicles.size():
		var point := origin + Vector2(105 + i * 75, 7 + i * 8) * scale
		draw_rect(Rect2(point - Vector2(26, 13) * scale, Vector2(53, 24) * scale), Color("#718276"), false, 1)
		_draw_vehicle(vehicles[i], point, 45.0 * scale)
	if int(lift.get("floor_id", -1)) == int(floor.id) and not lift.get("units", []).is_empty():
		var moving: Array = lift.units
		_draw_vehicle(moving[0], origin - Vector2(19, 9), 27.0 * scale)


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
		"power", "air", "security":
			for i in range(2):
				var origin := point + Vector2(i * 17, -14) * scale
				draw_rect(Rect2(origin, Vector2(14, 17) * scale), STEEL)
				draw_circle(origin + Vector2(7, 5) * scale, 2.0 * scale, AMBER)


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
