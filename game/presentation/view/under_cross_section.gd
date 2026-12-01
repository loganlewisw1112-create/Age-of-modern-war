extends Node2D

const Understrike11 = preload("res://sim/systems/understrike11.gd")

## UNDERSTRIKE G11.1 — Two live full-bunker cross-sections.
##
## Variant "angled": isometric cutaway showing all floors at an angle,
## with rock strata, rooms, lift shaft, and units per floor.
## Variant "side": pure side-on section showing depth (Y) vs horizontal (X),
## useful for judging vertical alignment of stairways and blast doors.
##
## Selection and unit IDs are shared with the floor view — selecting a unit
## here keeps it selected when opening a floor map.

signal section_closed(variant: String)
signal unit_selected(ids: Array[int])
signal floor_picked(floor_id: int)
signal order_issued(cmd: Dictionary)

const FLOOR_H := 60       # pixels per floor in cross-section
const X_SCALE := 30.0     # pixels per tile horizontally

var match_view: Node2D = null
var entrance_id: int = -1
var variant: String = "angled"   # "angled" | "side"
var selection: Array[int] = []
var hover_id: int = -1
var _entrance_data: Dictionary = {}
var _all_floors: Array = []
var _lift: Dictionary = {}
var _units_by_floor: Dictionary = {}  # floor_id -> Array[unit dicts]
var _raid_floors: Array = []          # floor ids with active raids

const AMBER := Color("#e6ba72")

func _ready() -> void:
	hide()

func _process(delta: float) -> void:
	if not visible or match_view == null:
		return
	var w: SimWorld = match_view.get("world")
	if w == null:
		return
	_refresh_state(w)
	queue_redraw()

## Enter cross-section view for a bunker.
func enter(entrance_id_arg: int, match_view_arg: Node2D, variant_arg: String) -> void:
	entrance_id = entrance_id_arg
	match_view = match_view_arg
	variant = variant_arg
	selection = []
	hover_id = -1
	show()
	queue_redraw()

func leave() -> void:
	emit_signal("section_closed", variant)
	hide()
	match_view = null
	entrance_id = -1
	selection = []
	hover_id = -1

func _refresh_state(w: SimWorld) -> void:
	_entrance_data = w.entities.get(entrance_id, {})
	if _entrance_data.is_empty():
		return
	_all_floors = _entrance_data.get("understrike_floors", [])
	_lift = _entrance_data.get("understrike_lift", {})
	_units_by_floor = {}
	_raid_floors = []
	for f in _all_floors:
		var fid: int = int(f.id)
		var inf: Array = Understrike11.bunked_infantry(_entrance_data)
		var floor_units: Array = []
		for unit in inf:
			if Understrike11.infantry_floor(_entrance_data, unit) == fid:
				floor_units.append(unit)
		var floor_vehicles: Array = f.get("vehicles", [])
		for v in floor_vehicles:
			floor_units.append(v)
		_units_by_floor[fid] = floor_units
		if f.has("raid"):
			_raid_floors.append(fid)

# ------------------------------------------------------------ rendering

func _draw() -> void:
	if not visible:
		return
	var size: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101418"))
	if variant == "angled":
		_draw_angled(size)
	else:
		_draw_side(size)
	_draw_hud_overlay(size)

func _draw_angled(size: Vector2) -> void:
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.3
	var floor_gap: float = FLOOR_H * 1.4
	# Draw rock strata bands behind floors
	for i in range(_all_floors.size()):
		var y: float = cy + i * floor_gap
		draw_rect(Rect2(cx - 300, y - FLOOR_H * 0.5, 600, FLOOR_H), Color("#1c2428"))
		draw_rect(Rect2(cx - 290, y - FLOOR_H * 0.5 + 4, 580, FLOOR_H - 8), Color("#12181c"))
	# Draw lift shaft (vertical line through all floors)
	var shaft_x: float = cx
	for i in range(_all_floors.size() - 1):
		var y1: float = cy + i * floor_gap
		var y2: float = cy + (i + 1) * floor_gap
		draw_line(Vector2(shaft_x, y1), Vector2(shaft_x, y2), Color("#4a5455"), 2, true)
	# Draw each floor
	for i in range(_all_floors.size()):
		var f: Dictionary = _all_floors[i]
		var fid: int = int(f.id)
		var y: float = cy + i * floor_gap
		_draw_floor_row(f, fid, Vector2(cx, y), floor_gap)
	# Draw lift cabin if active
	if not _lift.is_empty():
		var lift_floor_id: int = int(_lift.get("floor_id", -1))
		var lift_idx: int = _floor_index_by_id(lift_floor_id)
		if lift_idx >= 0:
			var ly: float = cy + lift_idx * floor_gap
			var up: bool = bool(_lift.get("up", false))
			var progress: float = 1.0 - clampf(float(_lift.get("ticks", 0)) / SimWorld.Understrike11.TRAVEL_TICKS, 0.0, 1.0)
			if not up:
				progress = 1.0 - progress
			var cabin_y: float = lerpf(cy + (lift_idx - (1 if up else 0)) * floor_gap, cy + lift_idx * floor_gap, progress)
			draw_rect(Rect2(shaft_x - 14, cabin_y - 10, 28, 20), Color("#4f6160"))
			draw_rect(Rect2(shaft_x - 14, cabin_y - 10, 28, 20), AMBER, false, 2)

func _draw_floor_row(f: Dictionary, fid: int, pos: Vector2, floor_gap: float) -> void:
	var cx: float = pos.x
	var cy: float = pos.y
	var half_w: float = 260.0
	var half_h: float = FLOOR_H * 0.45
	# Floor slab
	draw_rect(Rect2(cx - half_w, cy - half_h, half_w * 2, half_h * 2), Color("#2a3338"))
	# Floor label
	var label: String = "B%d" % (fid + 1)
	var selected: bool = selection.size() > 0 and _selection_contains_floor(fid)
	var label_color: Color = Color("#8eb7a0") if selected else Color("#d2dcda")
	draw_string(ThemeDB.fallback_font, Vector2(cx - half_w + 10, cy - half_h + 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, label_color)
	# Room
	var room: Dictionary = f.get("room", {})
	if not room.is_empty():
		var rtype: String = String(room.get("type", ""))
		var rname: String = Understrike11.ROOMS.get(rtype, {}).get("name", rtype)
		draw_rect(Rect2(cx - 60, cy - 10, 120, 20), Color("#4a5455"))
		draw_string(ThemeDB.fallback_font, Vector2(cx - 55, cy - 7), rname, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d2dcda"))
	# Vehicles
	var vehicles: Array = f.get("vehicles", [])
	var vx: float = cx - half_w + 20
	for v in vehicles:
		draw_circle(Vector2(vx, cy), 8, Color("#81abba"))
		vx += 18
	# Infantry stationed
	var stationed: Array = _units_on_floor(fid).filter(func(u): return String(u.get("move_class", "")) == "foot")
	var ix: float = cx + 60
	for u in stationed.slice(0, 6):
		var tint: Color = Color("#d2dcda")
		if selection.has(int(u.id)):
			tint = Color("#8eb7a0")
		draw_circle(Vector2(ix, cy), 6, tint)
		ix += 14
	# Raid marker
	if f.has("raid"):
		draw_circle(Vector2(cx + half_w - 20, cy - half_h + 12), 10, Color("#e67a7a"))
		draw_string(ThemeDB.fallback_font, Vector2(cx + half_w - 30, cy - half_h + 26), "RAID", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffe0e0"))
	# Floor hit rect for picking
	var hit: Rect2 = Rect2(cx - half_w, cy - half_h, half_w * 2, half_h * 2)
	if hit.has_point(get_local_mouse_position()):
		draw_rect(hit, Color("#ffffff"), false, 1)

func _draw_side(size: Vector2) -> void:
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5
	var floor_gap: float = FLOOR_H
	var x_scale: float = X_SCALE
	# Draw depth axis (down = deeper)
	for i in range(_all_floors.size()):
		var f: Dictionary = _all_floors[i]
		var fid: int = int(f.id)
		var depth: int = -int(f.origin.y)
		var y: float = cy + (depth - 1) * floor_gap
		# Floor line
		draw_line(Vector2(cx - 300, y), Vector2(cx + 300, y), Color("#2a3338"), 1)
		# Floor marker
		var label: String = "B%d (depth %d)" % [fid + 1, depth]
		draw_string(ThemeDB.fallback_font, Vector2(cx - 290, y - 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#7a898b"))
		# Room block
		var room: Dictionary = f.get("room", {})
		if not room.is_empty():
			var rtype: String = String(room.get("type", ""))
			draw_rect(Rect2(cx - 40, y - 10, 80, 20), Color("#4a5455"))
			draw_string(ThemeDB.fallback_font, Vector2(cx - 35, y - 7), rtype, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#d2dcda"))
		# Units on this floor
		var units: Array = _units_on_floor(fid)
		var ux: float = cx - 200
		for u in units.slice(0, 8):
			var tint: Color = Color("#d2dcda")
			if selection.has(int(u.id)):
				tint = Color("#8eb7a0")
			draw_circle(Vector2(ux, y), 6, tint)
			ux += 16
		# Raid
		if f.has("raid"):
			draw_circle(Vector2(cx + 200, y), 10, Color("#e67a7a"))
			draw_string(ThemeDB.fallback_font, Vector2(cx + 185, y - 10), "RAID", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffe0e0"))
	# Vertical connector lines between floors
	for i in range(1, _all_floors.size()):
		var y1: float = cy + (i - 1) * floor_gap
		var y2: float = cy + i * floor_gap
		draw_line(Vector2(cx, y1), Vector2(cx, y2), Color("#4a5455"), 1, true)

func _draw_hud_overlay(size: Vector2) -> void:
	var title: String = "Bunker cross-section — angled" if variant == "angled" else "Bunker cross-section — side"
	draw_string(ThemeDB.fallback_font, Vector2(20, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#d2dcda"))
	draw_string(ThemeDB.fallback_font, Vector2(20, 54), "Click a floor to open it  •  Click a unit to select it  •  Esc to close", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#7a898b"))
	if selection.size() > 0:
		draw_string(ThemeDB.fallback_font, Vector2(20, 72), "Selected: %d unit(s)" % selection.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#8eb7a0"))
	# Lift status
	if not _lift.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(20, 90), "Lift: %s" % String(_lift.get("phase", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e6ba72"))

# ------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if not visible or match_view == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = event.position
		var picked: Dictionary = _pick_floor(mp)
		if picked != {}:
			floor_picked.emit(int(picked.get("id", -1)))
			leave()
			return
		var unit: Dictionary = _pick_unit(mp)
		if unit != {}:
			selection = [int(unit.get("id", -1))]
			emit_signal("unit_selected", selection)
			hover_id = int(unit.get("id", -1))
			return
		selection = []
		emit_signal("unit_selected", selection)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.echo or not k.pressed:
			return
		if k.keycode == KEY_ESCAPE:
			leave()
		get_viewport().set_input_as_handled()

func _pick_floor(mp: Vector2) -> Dictionary:
	if variant == "angled":
		var cy: float = get_viewport_rect().size.y * 0.3
		var floor_gap: float = FLOOR_H * 1.4
		for i in range(_all_floors.size()):
			var y: float = cy + i * floor_gap
			var hit: Rect2 = Rect2(get_viewport_rect().size.x * 0.5 - 260, y - FLOOR_H * 0.45, 520, FLOOR_H * 0.9)
			if hit.has_point(mp):
				return _all_floors[i]
	else:
		var cy: float = get_viewport_rect().size.y * 0.5
		var floor_gap: float = FLOOR_H
		for i in range(_all_floors.size()):
			var f: Dictionary = _all_floors[i]
			var depth: int = -int(f.origin.y)
			var y: float = cy + (depth - 1) * floor_gap
			var hit: Rect2 = Rect2(get_viewport_rect().size.x * 0.5 - 300, y - 12, 600, 24)
			if hit.has_point(mp):
				return f
	return {}

func _pick_unit(mp: Vector2) -> Dictionary:
	for fid in _units_by_floor.keys():
		for u in _units_by_floor[fid]:
			var p: Variant = u.pos
			if typeof(p) != TYPE_VECTOR2:
				continue
			# Approximate screen position (cross-section is schematic, not exact)
			var screen_p: Vector2 = _unit_screen_pos(u)
			if screen_p.distance_to(mp) < 14:
				return u
	return {}

func _unit_screen_pos(u: Dictionary) -> Vector2:
	# Schematic position in cross-section space
	var size: Vector2 = get_viewport_rect().size
	var cx: float = size.x * 0.5
	var cy: float
	if variant == "angled":
		cy = size.y * 0.3
	else:
		cy = size.y * 0.5
	var floor_id: int = -1
	if u.has("understrike_floor_id"):
		floor_id = int(u.understrike_floor_id)
	else:
		# Find which floor this unit is on
		for f in _all_floors:
			var fid: int = int(f.id)
			var inf: Array = Understrike11.bunked_infantry(_entrance_data)
			if inf.has(u):
				floor_id = fid
				break
			var veh: Array = f.get("vehicles", [])
			if veh.has(u):
				floor_id = fid
				break
	if floor_id < 0:
		return Vector2(cx, cy)
	var idx: int = _floor_index_by_id(floor_id)
	if variant == "angled":
		var floor_gap: float = FLOOR_H * 1.4
		return Vector2(cx - 100, cy + idx * floor_gap)
	else:
		var floor_gap: float = FLOOR_H
		var f: Dictionary = _all_floors[idx]
		var depth: int = -int(f.origin.y)
		return Vector2(cx - 150, cy + (depth - 1) * floor_gap)

func _floor_index_by_id(fid: int) -> int:
	for i in range(_all_floors.size()):
		if int(_all_floors[i].id) == fid:
			return i
	return -1

func _units_on_floor(fid: int) -> Array:
	if _units_by_floor.has(fid):
		return _units_by_floor[fid]
	return []

func _selection_contains_floor(fid: int) -> bool:
	for id in selection:
		var w: SimWorld = match_view.get("world")
		var u: Dictionary = w.entities.get(id, {})
		if not u.is_empty():
			var uf: int = -1
			if u.has("understrike_floor_id"):
				uf = int(u.understrike_floor_id)
			if uf == fid:
				return true
	return false
