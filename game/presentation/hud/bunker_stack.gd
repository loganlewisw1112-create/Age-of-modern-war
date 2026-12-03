extends Control
## G11.1 UNDERSTRIKE floor stack: replaces the minimap while the bunker command screen is open. A live cross-section
## of the bunker (surface, B1..Bn, the next dig) beside the lift shaft: module icon, name, status lamp, parked
## vehicles and troops per floor, the cabin's position, raids flashing red. Click a floor to view it, click the
## surface row to return; the wheel scrolls long bunkers. Same palette and type as the G11 bunker card.

signal floor_picked(index: int)
signal surface_picked

const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const INK := Color("0c1115")
const CONCRETE := Color("454e54")
const STEEL := Color("7a898b")
const AMBER := Color("e3a83a")
const TEXT := Color("dcdfd2")
const DIM := Color("8e9893")
const RED := Color("e0605a")
const GREEN := Color("86c85e")
const ROW_H := 25.0
const HEAD_H := 22.0
const SHAFT_X := 10.0

var entrance: Dictionary = {}
var current := 0
var powered := true
var t := 0.0
var _first := 0
var _hits: Array = []   # [{rect, index}] (-1 = surface)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func show_bunker(e: Dictionary, index: int, has_power: bool) -> void:
	entrance = e
	current = index
	powered = has_power
	var rows := _rows_visible()
	var n: int = entrance.get("understrike_floors", []).size()
	if current < _first:
		_first = current
	elif current >= _first + rows:
		_first = current - rows + 1
	_first = clampi(_first, 0, maxi(0, n + 1 - rows))
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		t += delta
		queue_redraw()


func _rows_visible() -> int:
	return maxi(3, int((size.y - HEAD_H - ROW_H - 4.0) / ROW_H))


func _font(bold := false) -> Font:
	return UiKit.font(bold)


func _text(p: Vector2, s: String, col: Color, sz: int, bold := false) -> void:
	draw_string(_font(bold), p, s, HORIZONTAL_ALIGNMENT_LEFT, size.x - p.x - 4.0, sz, col)


func _draw() -> void:
	_hits.clear()
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var floors: Array = entrance.get("understrike_floors", [])
	if floors.is_empty():
		return
	draw_rect(Rect2(0, 0, size.x, HEAD_H - 2.0), Color("121a20"))
	draw_rect(Rect2(6, 6, 3, 10), AMBER)
	_text(Vector2(14, 15), "BUNKER  ·  %d/%d" % [floors.size(), Understrike11.MAX_FLOORS], TEXT, 12, true)
	# surface row
	var y := HEAD_H
	var surf := Rect2(0, y, size.x, ROW_H - 2.0)
	_hits.append({"rect": surf, "index": -1})
	var hover_surf := surf.has_point(get_local_mouse_position())
	draw_rect(surf, Color("1d2a24") if hover_surf else Color("141d1a"))
	draw_line(Vector2(0, surf.end.y), Vector2(size.x, surf.end.y), Color("3c4a40"), 1.0)
	_text(Vector2(SHAFT_X + 16, y + 16), "SURFACE  ·  V", GREEN if hover_surf else Color(GREEN, 0.75), 12, true)
	y += ROW_H
	# shaft
	var rows := _rows_visible()
	var shaft_top := y
	var shaft_bot := y + rows * ROW_H
	draw_rect(Rect2(SHAFT_X - 4, shaft_top - ROW_H, 9, shaft_bot - shaft_top + ROW_H), Color("10171b"))
	draw_line(Vector2(SHAFT_X - 4, shaft_top - ROW_H), Vector2(SHAFT_X - 4, shaft_bot), CONCRETE, 1.0)
	draw_line(Vector2(SHAFT_X + 4, shaft_top - ROW_H), Vector2(SHAFT_X + 4, shaft_bot), CONCRETE, 1.0)
	var mouse := get_local_mouse_position()
	for r in rows:
		var index := _first + r
		var ry := y + r * ROW_H
		var row := Rect2(SHAFT_X + 8, ry, size.x - SHAFT_X - 10, ROW_H - 2.0)
		if index == floors.size():   # the next dig
			if floors.size() < Understrike11.MAX_FLOORS:
				_text(Vector2(row.position.x + 4, ry + 16), "B%d  ·  unexcavated" % (index + 1), Color(DIM, 0.6), 11)
				for k in 3:
					draw_line(Vector2(row.position.x + k * 50, ry + 20), Vector2(row.position.x + k * 50 + 30, ry + 20), Color(CONCRETE, 0.6), 1.0)
			break
		if index > floors.size():
			break
		var floor: Dictionary = floors[index]
		_hits.append({"rect": row, "index": index})
		var sel := index == current
		var hostile := floor.has("raid") or floor.has("occupied_by")
		var bg := Color("3b362b") if sel else (Color("26363d") if row.has_point(mouse) else Color("151d22"))
		if hostile:
			bg = bg.lerp(Color("5a1e1a"), 0.45 + 0.35 * absf(sin(t * 4.0)))
		draw_rect(row, bg)
		if sel:
			draw_rect(Rect2(row.position, Vector2(2, row.size.y)), AMBER)
		var room: Dictionary = floor.get("room", {})
		var icon_id := "us_" + String(room.type) if not room.is_empty() else "us_dig"
		var icon := ArtCatalog.icon(icon_id)
		if icon != null:
			draw_texture_rect(icon, Rect2(row.position + Vector2(30, 2), Vector2(20, 20)), false)
		_text(Vector2(row.position.x + 4, ry + 16), "B%d" % (index + 1), AMBER if sel else TEXT, 12, true)
		var name := "Unfitted" if room.is_empty() else String(Understrike11.ROOMS[room.type].name)
		if not room.is_empty() and int(room.get("remaining_ticks", 0)) > 0:
			name = "Building " + name
		_text(Vector2(row.position.x + 54, ry + 11), name, TEXT if not hostile else Color("f0b0a8"), 10, true)
		var vehicles: int = floor.get("vehicles", []).size()
		var troops := Understrike11.infantry_on_floor(entrance, int(floor.id)).size()
		var line := "%d/%d bays" % [vehicles, 3 if Understrike11.wing_online(floor, "workshop") else 2]
		if troops > 0:
			line += " · %d troops" % troops
		if hostile:
			line = "RAID" if floor.has("raid") else "OCCUPIED"
		_text(Vector2(row.position.x + 54, ry + 21), line, RED if hostile else DIM, 9)
		draw_circle(Vector2(row.end.x - 7, ry + 8), 3.0, _status_color(floor))
		# G11.1 works and stairs: an amber mark while crews dig, red for a fault; a red bar under the row when the main
		# stairs below this floor have collapsed
		var works: Array = floor.get("works", [])
		if works.any(func(work): return String(work.state) == "fault"):
			draw_rect(Rect2(row.end.x - 20, ry + 5, 6, 6), Color(RED, 0.6 + 0.4 * absf(sin(t * 4.0))))
		elif works.any(func(work): return String(work.state) in ["digging", "fitting"]):
			draw_rect(Rect2(row.end.x - 20, ry + 5, 6, 6), Color(AMBER, 0.6 + 0.4 * absf(sin(t * 2.0))))
		if floor.has("blockage"):
			draw_rect(Rect2(row.position.x, row.end.y - 2.0, row.size.x, 2.0), RED)
			_text(Vector2(row.end.x - 74, ry + 21), "stairs down cut", RED, 9)
	# lift cabin in the shaft
	var lift: Dictionary = entrance.get("understrike_lift", {})
	var depth := 0.0   # 0 = surface row, k = floor k (1-based)
	if not lift.is_empty():
		var target := 0
		for i in floors.size():
			if int(floors[i].id) == int(lift.get("floor_id", -1)):
				target = i + 1
		var p := clampf(float(lift.get("ticks", 0)) / float(lift.get("travel", Understrike11.TRAVEL_TICKS)), 0.0, 1.0)
		var f := 0.0
		if bool(lift.get("up", false)):
			f = 1.0 if lift.phase == "opening" else (p if lift.phase == "travelling" else 0.0)
		else:
			f = (1.0 - p) if lift.phase == "travelling" else (1.0 if lift.phase == "closing" else 0.0)
		depth = f * target
	var k0 := int(floorf(depth))
	var cy := lerpf(_row_y(k0), _row_y(k0 + 1), depth - k0) + ROW_H * 0.5 - 6.0
	cy = clampf(cy, HEAD_H + 2.0, size.y - 14.0)
	draw_rect(Rect2(SHAFT_X - 4, cy, 9, 12), Color("4f6160"))
	draw_rect(Rect2(SHAFT_X - 4, cy, 9, 12), AMBER if not lift.is_empty() else STEEL, false, 1.0)
	if _first > 0:
		_text(Vector2(size.x - 40, HEAD_H + ROW_H + 10), "▲ %d" % _first, DIM, 9)


## Top of the row for depth k (0 = surface row, k = floor Bk).
func _row_y(k: int) -> float:
	if k <= 0:
		return HEAD_H
	return HEAD_H + ROW_H * (k - _first)


func _status_color(floor: Dictionary) -> Color:
	if floor.has("raid") or floor.has("occupied_by"):
		return RED
	if int(floor.get("repair_ticks", 0)) > 0:
		return AMBER
	var room: Dictionary = floor.get("room", {})
	if room.is_empty():
		return STEEL
	if int(room.get("remaining_ticks", 0)) > 0 or not powered or not bool(room.get("enabled", true)):
		return AMBER
	return Color("8eb7a0")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				for h in _hits:
					if (h.rect as Rect2).has_point(mb.position):
						if int(h.index) < 0:
							surface_picked.emit()
						else:
							floor_picked.emit(int(h.index))
						accept_event()
						return
			MOUSE_BUTTON_WHEEL_UP:
				_first = maxi(0, _first - 1)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				var n: int = entrance.get("understrike_floors", []).size()
				_first = clampi(_first + 1, 0, maxi(0, n + 1 - _rows_visible()))
				accept_event()
