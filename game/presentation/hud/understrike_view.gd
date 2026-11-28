extends Control

var floors: Array = []
var active := 0
var mode := 0
var lift: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(285, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func display(entrance: Dictionary, depth: int, view_mode: int) -> void:
	mode = view_mode
	if mode == 0 or entrance.is_empty():
		hide()
		return
	floors = entrance.get("understrike_floors", [])
	if floors.is_empty():
		hide()
		return
	active = posmod(depth, floors.size())
	lift = entrance.get("understrike_lift", {})
	show()
	queue_redraw()


func _draw() -> void:
	if floors.is_empty():
		return
	var font := ThemeDB.fallback_font
	var amber := Color("#dfb467")
	var steel := Color("#567583")
	draw_rect(Rect2(Vector2.ZERO, size), Color("#152129"))
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), steel, false)
	if mode == 1:
		draw_string(font, Vector2(12, 20), "Bunker cutaway", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, amber)
		var spacing := minf(17.0, (size.y - 38.0) / floors.size())
		draw_line(Vector2(29, 31), Vector2(29, 30 + spacing * floors.size()), steel, 5)
		for i in floors.size():
			var y := 33 + i * spacing
			draw_rect(Rect2(33, y, size.x - 47, maxf(3, spacing - 3)), amber if i == active else steel)
	else:
		var floor: Dictionary = floors[active]
		draw_string(font, Vector2(12, 20), "Floor B%d" % (active + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, amber)
		draw_rect(Rect2(14, 36, 50, 93), steel, false, 2)
		draw_string(font, Vector2(23, 56), "Lift", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, amber)
		draw_rect(Rect2(70, 36, size.x - 85, 93), steel, false, 2)
		var room: Dictionary = floor.get("room", {})
		var label := String(SimWorld.Understrike11.ROOMS.get(room.get("type", ""), {}).get("name", "Empty sector"))
		draw_string(font, Vector2(80, 56), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, amber)
		var i := 0
		for unit in floor.get("vehicles", []):
			draw_rect(Rect2(82 + i * 48, 79, 33, 19), steel)
			draw_rect(Rect2(89 + i * 48, 82, 18, 12), amber)
			draw_string(font, Vector2(82 + i * 48, 114), "#%d" % int(unit.id), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, amber)
			i += 1
		if not lift.is_empty():
			draw_rect(Rect2(22, 73, 34, 31), amber, String(lift.phase) == "travelling", 2)
