extends Node2D

## UNDERSTRIKE G11.1 — Full-screen static bunker floor view.
## Renders one bunker floor using the same isometric projection and tile
## scale as the surface map, framed so the whole floor fits the screen.
## No pan, no zoom, no rotate. All art drawn in code with the game's
## military palette.

signal floor_entered(floor_id: int)
signal floor_left(floor_id: int)
signal unit_selected(ids: Array[int])
signal order_issued(cmd: Dictionary)
signal lift_called(vehicle_id: int, up: bool)
signal raid_alert(floor_id: int, attacker: int)
signal view_requested(view: String)
signal room_selected(def_id: String)

const FLOOR_CELLS := 14
const CELL_W := 48
const CELL_H := 24

const ViewUtil = preload("res://presentation/view/view_util.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Content = preload("res://sim/content.gd")

const BG := Color("0f1315")
const FLOOR := Color("2a3338")
const FLOOR_DARK := Color("1f262a")
const JOINT := Color("1a2226")
const WALL := Color("3a4248")
const WALL_EDGE := Color("4a565c")
const WALL_SHADOW := Color("0d1418")
const STEEL := Color("7a898b")
const AMBER := Color("e3a83a")
const OLIVE := Color("8fa24e")
const TEXT := Color("dcdfd2")
const DIM := Color("8e9893")
const RED := Color("e0605a")
const GREEN := Color("86c85e")

var match_view: Node2D = null
var entrance_id: int = -1
var floor_id: int = -1
var _selection: Array[int] = []
var _hover_id: int = -1
var _placing_def: String = ""
var _attack_move_armed: bool = false
var _placement_ghost_cell: Vector2i = Vector2i(-1, -1)
var _placement_valid: bool = false
var _placement_error: String = ""
var _floor_data: Dictionary = {}
var _entrance_data: Dictionary = {}
var _all_floors: Array = []
var _lift: Dictionary = {}
var _units_on_floor: Array = []
var _raid: Dictionary = {}
var _powered: bool = false
var _floor_origin: Vector2 = Vector2.ZERO
var _cell_size: float = 1.0

func _ready() -> void:
	hide()

func _process(delta: float) -> void:
	if not is_inside_tree() or not visible or match_view == null:
		return
	var w: SimWorld = match_view.get("world")
	if w == null:
		return
	_refresh_floor_state(w)
	queue_redraw()

func enter(entrance_id_arg: int, floor_id_arg: int, match_view_arg: Node2D) -> void:
	match_view = match_view_arg
	entrance_id = entrance_id_arg
	var w: SimWorld = match_view.get("world")
	_entrance_data = w.entities.get(entrance_id, {})
	_all_floors = _entrance_data.get("understrike_floors", [])
	_lift = _entrance_data.get("understrike_lift", {})
	var resolved_floor_id: int = floor_id_arg
	if _all_floors.size() > 0:
		var found: bool = false
		for f in _all_floors:
			if int(f.id) == floor_id_arg:
				found = true
				break
		if not found:
			resolved_floor_id = int(_all_floors[0].id)
	floor_id = resolved_floor_id
	_floor_data = Understrike11._floor(_entrance_data, floor_id)
	_selection = []
	_hover_id = -1
	_placing_def = ""
	_attack_move_armed = false
	_powered = Understrike11.bunker_has_power(w, _entrance_data)
	show()
	emit_signal("floor_entered", floor_id)
	queue_redraw()

func leave() -> void:
	emit_signal("floor_left", floor_id)
	hide()
	match_view = null
	entrance_id = -1
	floor_id = -1
	_selection = []
	_hover_id = -1
	_placing_def = ""

func switch_floor(new_floor_id: int) -> void:
	floor_id = new_floor_id
	var w: SimWorld = match_view.get("world")
	_entrance_data = w.entities.get(entrance_id, {})
	_floor_data = Understrike11._floor(_entrance_data, floor_id)
	_lift = _entrance_data.get("understrike_lift", {})
	_selection = []
	_hover_id = -1
	_placing_def = ""
	_attack_move_armed = false
	_powered = Understrike11.bunker_has_power(w, _entrance_data)
	emit_signal("floor_entered", floor_id)
	queue_redraw()

func return_to_surface() -> void:
	emit_signal("view_requested", "surface")

func _refresh_floor_state(w: SimWorld) -> void:
	_entrance_data = w.entities.get(entrance_id, {})
	if _entrance_data.is_empty():
		return
	_all_floors = _entrance_data.get("understrike_floors", [])
	_floor_data = Understrike11._floor(_entrance_data, floor_id)
	_lift = _entrance_data.get("understrike_lift", {})
	_raid = _floor_data.get("raid", {})
	_rebuild_unit_lists(w)
	_powered = Understrike11.bunker_has_power(w, _entrance_data)
	if _placing_def != "":
		_validate_placement(w)

func _rebuild_unit_lists(w: SimWorld) -> void:
	_units_on_floor = []
	var inf := Understrike11.bunked_infantry(_entrance_data)
	for unit in inf:
		if Understrike11.infantry_floor(_entrance_data, unit) == floor_id:
			_units_on_floor.append(unit)
	var floor_vehicles: Array = _floor_data.get("vehicles", [])
	for v in floor_vehicles:
		_units_on_floor.append(v)
	var lift_units: Array = _lift.get("units", [])
	for u in lift_units:
		if int(_lift.get("floor_id", -1)) == floor_id:
			_units_on_floor.append(u)

func _issue_cmd(cmd: Dictionary) -> void:
	if match_view != null and match_view.has_method("issue"):
		match_view.issue(cmd)

func _cell_to_screen(gx: int, gy: int) -> Vector2:
	var sx: float = float(gx - gy) * (CELL_W * 0.5) * _cell_size + _floor_origin.x
	var sy: float = float(gx + gy) * (CELL_H * 0.5) * _cell_size + _floor_origin.y
	return Vector2(sx, sy)

func _screen_to_cell(sx: float, sy: float) -> Vector2i:
	var rel_x: float = (sx - _floor_origin.x) / _cell_size
	var rel_y: float = (sy - _floor_origin.y) / _cell_size
	var gx: float = (rel_x / (CELL_W * 0.5) + rel_y / (CELL_H * 0.5)) * 0.5
	var gy: float = (rel_y / (CELL_H * 0.5) - rel_x / (CELL_W * 0.5)) * 0.5
	return Vector2i(floori(gx), floori(gy))

func _fit_floor_to_screen() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var floor_w_px: float = FLOOR_CELLS * CELL_W * 0.5
	var floor_h_px: float = FLOOR_CELLS * CELL_H * 0.5
	var scale_w: float = (vs.x - 340) / (floor_w_px * 2.0)
	var scale_h: float = (vs.y - 120) / (floor_h_px * 2.0)
	_cell_size = clampf(mini(scale_w, scale_h), 0.5, 1.5)
	var avail_w: float = vs.x - 340
	var avail_h: float = vs.y - 120
	var used_w: float = floor_w_px * 2.0 * _cell_size
	var used_h: float = floor_h_px * 2.0 * _cell_size
	_floor_origin = Vector2((avail_w - used_w) * 0.5 + 20, (avail_h - used_h) * 0.5 + 60)

func _validate_placement(w: SimWorld) -> void:
	_placement_valid = false
	_placement_error = ""
	if _placing_def == "":
		return
	var cost: Dictionary = Content.building(_placing_def).get("cost", {})
	var fid: int = int(match_view.get("player_fid"))
	if not w.can_afford(fid, cost):
		_placement_error = "Insufficient resources."
		return
	if _placement_ghost_cell.x < 0:
		_placement_error = "Move cursor onto the floor."
		return
	var sim_room: Dictionary = _floor_data.get("room", {})
	if not sim_room.is_empty():
		_placement_error = "This floor already has a room."
		return
	_placement_valid = true

func _unhandled_input(event: InputEvent) -> void:
	if not visible or match_view == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			match mb.button_index:
				MOUSE_BUTTON_LEFT: _on_left_press(mb)
				MOUSE_BUTTON_RIGHT: _on_right_press(mb)
				MOUSE_BUTTON_MIDDLE:
					pass
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.echo or not k.pressed:
			return
		match k.keycode:
			KEY_ESCAPE:
				if _placing_def != "":
					cancel_placement()
				elif _attack_move_armed:
					_attack_move_armed = false
				elif _selection.size() > 0:
					_selection = []
					emit_signal("unit_selected", _selection)
				else:
					return_to_surface()
			KEY_A:
				_attack_move_armed = true
				_placing_def = ""
			KEY_S:
				_issue_stop()
			KEY_H:
				_issue_hold()
			KEY_V:
				return_to_surface()
			KEY_1:
				if _selection.size() > 0:
					_call_lift(_selection[0], true)
			KEY_2:
				if _selection.size() > 0:
					_call_lift(_selection[0], false)
		get_viewport().set_input_as_handled()

func _on_left_press(mb: InputEventMouseButton) -> void:
	var vs: Vector2 = get_viewport_rect().size
	var panel_x: float = vs.x - 310
	var panel_start_y: float = 100
	var row_h: float = 32
	var room_defs: Array = [
		{"def": "a_understrike_workshop_wing", "name": "Workshop Wing", "cost": "180cr / 35or"},
		{"def": "a_understrike_security_junction", "name": "Security Junction", "cost": "130cr / 25or"},
		{"def": "a_understrike_barracks_wing", "name": "Barracks Wing", "cost": "140cr / 20or"},
		{"def": "a_understrike_storage_wing", "name": "Storage Wing", "cost": "100cr / 15or"},
		{"def": "a_understrike_power_wing", "name": "Power Wing", "cost": "150cr / 30or"},
		{"def": "a_understrike_air_wing", "name": "Air Wing", "cost": "100cr / 20or"},
		{"def": "a_understrike_stairway", "name": "Stairway", "cost": "60cr / 10or"},
		{"def": "a_understrike_corridor", "name": "Corridor", "cost": "40cr / 8or"},
		{"def": "a_understrike_blast_door", "name": "Blast Door", "cost": "200cr / 40or"},
	]
	for i in room_defs.size():
		var ry: float = panel_start_y + i * row_h
		if mb.position.x >= panel_x + 10 and mb.position.x <= panel_x + 290 and mb.position.y >= ry and mb.position.y < ry + 26:
			var def_id: String = String(room_defs[i].get("def", ""))
			_begin_placement(def_id)
			get_viewport().set_input_as_handled()
			return

	if _placing_def != "":
		_attempt_placement()
		return
	if _attack_move_armed:
		var cell: Vector2i = _screen_to_cell(mb.position.x, mb.position.y)
		_issue_attack_move_cell(cell)
		return
	var cell: Vector2i = _screen_to_cell(mb.position.x, mb.position.y)
	var picked := _pick_entity_at_cell(cell, mb.position)
	if picked != null and int(picked.owner) == int(match_view.get("player_fid")):
		_selection = [int(picked.id)]
		emit_signal("unit_selected", _selection)
		_hover_id = int(picked.id)
	else:
		_selection = []
		emit_signal("unit_selected", _selection)
		_hover_id = -1

func _on_right_press(mb: InputEventMouseButton) -> void:
	var cell: Vector2i = _screen_to_cell(mb.position.x, mb.position.y)
	if _placing_def != "":
		cancel_placement()
		return
	if _attack_move_armed:
		_issue_attack_move_cell(cell)
		return
	var picked := _pick_entity_at_cell(cell, mb.position)
	if picked != null and int(picked.owner) != int(match_view.get("player_fid")):
		_issue_attack_target(picked)
		return
	_issue_move_cell(cell)

func _pick_entity_at_cell(cell: Vector2i, screen_pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 1e9
	for u in _units_on_floor:
		var p: Variant = u.pos
		if typeof(p) != TYPE_VECTOR2:
			continue
		var up: Vector2 = p as Vector2
		var gpos: Vector2i = _world_to_cell(up)
		if gpos == cell:
			var d: float = up.distance_to(screen_pos)
			if d < best_d:
				best = u
				best_d = d
	return best

func _world_to_cell(wp: Vector2) -> Vector2i:
	return _screen_to_cell(wp.x, wp.y)

func _issue_move_cell(target: Vector2i) -> void:
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	for id in _selection:
		var u: Dictionary = w.entities.get(id, {})
		if u.is_empty() or int(u.owner) != fid:
			continue
		var wp: Vector2 = _cell_to_screen(target.x, target.y)
		var cmd: Dictionary = {
			"type": "understrike_move",
			"issuer": fid,
			"unit_id": id,
			"floor_id": floor_id,
			"target_x": wp.x,
			"target_y": wp.y,
		}
		_issue_cmd(cmd)

func _issue_attack_move_cell(target: Vector2i) -> void:
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	for id in _selection:
		var u: Dictionary = w.entities.get(id, {})
		if u.is_empty() or int(u.owner) != fid:
			continue
		var wp: Vector2 = _cell_to_screen(target.x, target.y)
		var cmd: Dictionary = {
			"type": "understrike_attack_move",
			"issuer": fid,
			"unit_id": id,
			"floor_id": floor_id,
			"target_x": wp.x,
			"target_y": wp.y,
		}
		_issue_cmd(cmd)
	_attack_move_armed = false

func _issue_stop() -> void:
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	for id in _selection:
		var cmd: Dictionary = {"type": "understrike_stop", "issuer": fid, "unit_id": id, "floor_id": floor_id}
		_issue_cmd(cmd)

func _issue_hold() -> void:
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	for id in _selection:
		var cmd: Dictionary = {"type": "understrike_hold", "issuer": fid, "unit_id": id, "floor_id": floor_id}
		_issue_cmd(cmd)

func _issue_attack_target(target: Dictionary) -> void:
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	for id in _selection:
		var u: Dictionary = w.entities.get(id, {})
		if u.is_empty() or int(u.owner) != fid:
			continue
		var cmd: Dictionary = {
			"type": "understrike_attack",
			"issuer": fid,
			"unit_id": id,
			"floor_id": floor_id,
			"target_id": int(target.id),
		}
		_issue_cmd(cmd)

func _call_lift(vehicle_id: int, up: bool) -> void:
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	var cmd: Dictionary = {
		"type": "understrike_lift",
		"issuer": fid,
		"building_id": entrance_id,
		"floor_id": floor_id,
		"vehicle_id": vehicle_id,
		"up": up,
	}
	_issue_cmd(cmd)

func cancel_placement() -> void:
	_placing_def = ""
	_placement_ghost_cell = Vector2i(-1, -1)
	_placement_valid = false
	_placement_error = ""
	queue_redraw()

func _begin_placement(def_id: String) -> void:
	_placing_def = def_id
	_attack_move_armed = false
	queue_redraw()

func _attempt_placement() -> void:
	if not _placement_valid:
		return
	var w: SimWorld = match_view.get("world")
	var fid: int = int(match_view.get("player_fid"))
	var cmd: Dictionary = {
		"type": "understrike_build_room",
		"issuer": fid,
		"building_id": entrance_id,
		"floor_id": floor_id,
		"room": _placing_def,
	}
	_issue_cmd(cmd)
	cancel_placement()

func _draw() -> void:
	if not visible:
		return
	_fit_floor_to_screen()
	var size: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	_draw_floor_grid()
	_draw_walls()
	_draw_room()
	_draw_lift_platform()
	_draw_units()
	_draw_placement_ghost()
	_draw_hover()
	_draw_raid_indicator()
	_draw_ui_overlay()

func _draw_floor_grid() -> void:
	var half: int = FLOOR_CELLS / 2
	for x in range(-half, half + 1):
		for y in range(-half, half + 1):
			var sp: Vector2 = _cell_to_screen(x, y)
			var hw: float = CELL_W * 0.5 * _cell_size
			var hh: float = CELL_H * 0.5 * _cell_size
			var c1: Vector2 = sp + Vector2(-hw, 0)
			var c2: Vector2 = sp + Vector2(0, hh)
			var c3: Vector2 = sp + Vector2(hw, 0)
			var c4: Vector2 = sp + Vector2(0, -hh)
			var color: Color = FLOOR if ((x + y) % 2 == 0) else FLOOR_DARK
			var cols := PackedColorArray()
			cols.append(color)
			cols.append(color)
			cols.append(color)
			cols.append(color)
			draw_polygon(PackedVector2Array([c1, c2, c3, c4]), cols)
			draw_line(c1, c2, JOINT, 1, true)
			draw_line(c2, c3, JOINT, 1, true)
			draw_line(c3, c4, JOINT, 1, true)
			draw_line(c4, c1, JOINT, 1, true)

func _draw_walls() -> void:
	var half: int = FLOOR_CELLS / 2
	var hw: float = CELL_W * 0.5 * _cell_size
	var hh: float = CELL_H * 0.5 * _cell_size
	for x in range(-half, half + 1):
		_draw_wall_cell(x, -half, hw, hh)
		_draw_wall_cell(x, half, hw, hh)
		_draw_wall_cell(-half, x, hw, hh)
		_draw_wall_cell(half, x, hw, hh)

func _draw_wall_cell(gx: int, gy: int, hw: float, hh: float) -> void:
	if abs(gx) <= 2 and abs(gy) <= 2:
		return
	var sp: Vector2 = _cell_to_screen(gx, gy)
	var c1: Vector2 = sp + Vector2(-hw, 0)
	var c2: Vector2 = sp + Vector2(0, hh)
	var c3: Vector2 = sp + Vector2(hw, 0)
	var c4: Vector2 = sp + Vector2(0, -hh)
	var cols := PackedColorArray()
	cols.append(WALL)
	cols.append(WALL)
	cols.append(WALL)
	cols.append(WALL)
	draw_polygon(PackedVector2Array([c1, c2, c3, c4]), cols)
	draw_line(c1, c2, WALL_EDGE, 2, true)
	draw_line(c2, c3, WALL_EDGE, 2, true)
	draw_line(c3, c4, WALL_EDGE, 2, true)
	draw_line(c4, c1, WALL_EDGE, 2, true)
	draw_line(c3, c4, WALL_SHADOW, 1, true)
	draw_line(c4, c1, WALL_SHADOW, 1, true)

func _draw_room() -> void:
	var sim_room: Dictionary = _floor_data.get("room", {})
	if sim_room.is_empty():
		return
	var rtype: String = String(sim_room.get("type", ""))
	var def_id: String = _room_def_for_type(rtype)
	var def: Dictionary = Content.building(def_id)
	if def.is_empty():
		return
	var remaining: int = int(sim_room.get("remaining_ticks", 0))
	var building: bool = remaining > 0

	var half: int = FLOOR_CELLS / 2
	var hw: float = CELL_W * 0.5 * _cell_size
	var hh: float = CELL_H * 0.5 * _cell_size

	var rcolor: Color = WALL
	match def_id:
		"a_understrike_power_wing": rcolor = Color("3a3a2a")
		"a_understrike_storage_wing": rcolor = Color("3a3a3a")
		"a_understrike_barracks_wing": rcolor = Color("3a322a")
		"a_understrike_workshop_wing": rcolor = Color("323a2a")
		"a_understrike_security_junction": rcolor = Color("3a3232")
		"a_understrike_air_wing": rcolor = Color("2a3a3a")
		"a_understrike_stairway": rcolor = Color("3a323a")
		"a_understrike_corridor": rcolor = Color("303030")
		"a_understrike_blast_door": rcolor = Color("2a2a32")

	var start: int = -half + 1
	var end: int = half - 1
	for x in range(start, end + 1):
		for y in range(start, end + 1):
			if abs(x) <= 2 and abs(y) <= 2:
				continue
			var sp: Vector2 = _cell_to_screen(x, y)
			var c1: Vector2 = sp + Vector2(-hw, 0)
			var c2: Vector2 = sp + Vector2(0, hh)
			var c3: Vector2 = sp + Vector2(hw, 0)
			var c4: Vector2 = sp + Vector2(0, -hh)
			var tile_color: Color = rcolor.lightened(0.3) if building else rcolor
			var rcols := PackedColorArray()
			rcols.append(tile_color)
			rcols.append(tile_color)
			rcols.append(tile_color)
			rcols.append(tile_color)
			draw_polygon(PackedVector2Array([c1, c2, c3, c4]), rcols)
			draw_line(c1, c2, WALL_EDGE, 1, true)
			draw_line(c2, c3, WALL_EDGE, 1, true)
			draw_line(c3, c4, WALL_EDGE, 1, true)
			draw_line(c4, c1, WALL_EDGE, 1, true)

func _room_def_for_type(rtype: String) -> String:
	match rtype:
		"workshop": return "a_understrike_workshop_wing"
		"security": return "a_understrike_security_junction"
		"barracks": return "a_understrike_barracks_wing"
		"storage": return "a_understrike_storage_wing"
		"power": return "a_understrike_power_wing"
		"air": return "a_understrike_air_wing"
		"stairway": return "a_understrike_stairway"
		"corridor": return "a_understrike_corridor"
		"blast_door": return "a_understrike_blast_door"
	return ""

func _draw_lift_platform() -> void:
	var sp: Vector2 = _cell_to_screen(0, 0)
	var r: float = 28.0 * _cell_size
	draw_circle(sp, r + 1, WALL_EDGE)
	draw_circle(sp, r, Color("263036"))
	draw_circle(sp, r - 2, AMBER)
	draw_circle(sp, r - 4, Color("2a3338"))
	draw_circle(sp, 6 * _cell_size, AMBER)
	draw_circle(sp, 5 * _cell_size, Color("1a2226"))

func _draw_units() -> void:
	var fid: int = int(match_view.get("player_fid"))
	var zm: float = _cell_size
	for u in _units_on_floor:
		var p: Variant = u.pos
		if typeof(p) != TYPE_VECTOR2:
			continue
		var screen_p: Vector2 = _world_to_screen(p as Vector2)
		var r: float = float(Content.unit(u.def).get("radius", 0.3)) * 90 * zm
		var is_selected: bool = _selection.has(int(u.id))
		var is_hover: bool = int(u.id) == _hover_id
		var tint: Color = Color("dcdfd2")
		if int(u.owner) != fid:
			tint = Color("e0605a")
		elif is_selected:
			tint = Color("86c85e")
		elif is_hover:
			tint = Color("e3a83a")
		draw_circle(screen_p, r, tint)
		draw_circle(screen_p, r, Color(0, 0, 0, 0.5))
		var hp: float = float(u.get("hp", 100))
		var max_hp: float = float(u.get("max_hp", 100))
		if hp < max_hp:
			var bar_w: float = r * 2
			draw_rect(Rect2(screen_p.x - bar_w * 0.5, screen_p.y - r - 7, bar_w, 4), Color("2a3338"))
			draw_rect(Rect2(screen_p.x - bar_w * 0.5, screen_p.y - r - 7, bar_w * clampf(hp / max_hp, 0, 1), 4), RED)
		if is_selected:
			draw_circle(screen_p, r + 5, GREEN)

func _world_to_screen(wp: Vector2) -> Vector2:
	var cell: Vector2i = _world_to_cell(wp)
	return _cell_to_screen(cell.x, cell.y)

func _draw_placement_ghost() -> void:
	if _placing_def == "":
		return
	var cell: Vector2i = _placement_ghost_cell
	if cell.x < 0:
		return
	var sp: Vector2 = _cell_to_screen(cell.x, cell.y)
	var def: Dictionary = Content.building(_placing_def)
	var size: int = int(def.get("size", 3))
	var hw: float = CELL_W * 0.5 * _cell_size
	var hh: float = CELL_H * 0.5 * _cell_size
	var color: Color = GREEN if _placement_valid else RED
	for dx in range(size):
		for dy in range(size):
			var csp: Vector2 = _cell_to_screen(cell.x + dx, cell.y + dy)
			var c1: Vector2 = csp + Vector2(-hw, 0)
			var c2: Vector2 = csp + Vector2(0, hh)
			var c3: Vector2 = csp + Vector2(hw, 0)
			var c4: Vector2 = csp + Vector2(0, -hh)
			draw_line(c1, c2, color, 2, true)
			draw_line(c2, c3, color, 2, true)
			draw_line(c3, c4, color, 2, true)
			draw_line(c4, c1, color, 2, true)

func _draw_hover() -> void:
	if _hover_id < 0:
		return
	var w: SimWorld = match_view.get("world")
	var u: Dictionary = w.entities.get(_hover_id, {})
	if u.is_empty():
		return
	var p: Variant = u.pos
	if typeof(p) != TYPE_VECTOR2:
		return
	var screen_p: Vector2 = _world_to_screen(p as Vector2)
	var r: float = float(Content.unit(u.def).get("radius", 0.3)) * 90 * _cell_size
	draw_circle(screen_p, r + 7, AMBER)

func _draw_raid_indicator() -> void:
	if _raid.is_empty():
		return
	var p: Vector2 = Vector2(120, 120)
	draw_rect(Rect2(p - Vector2(110, 22), Vector2(220, 44)), Color("2a1a1a"))
	draw_rect(Rect2(p - Vector2(106, 18), Vector2(212, 36)), RED, false, 2)

func _draw_ui_overlay() -> void:
	var floor_label: String = "B%d" % (floor_id + 1)
	var vs: Vector2 = get_viewport_rect().size
	var px: float = vs.x - 310
	var panel_h: float = vs.y - 160
	draw_rect(Rect2(px - 10, 60, 300, panel_h), Color("1b2226"))
	draw_rect(Rect2(px - 10, 60, 300, 2), WALL_EDGE)
	draw_rect(Rect2(px - 10, 60 + panel_h, 300, 2), WALL_EDGE)

	var room_defs: Array = [
		{"def": "a_understrike_workshop_wing", "name": "Workshop Wing", "cost": "180cr / 35or"},
		{"def": "a_understrike_security_junction", "name": "Security Junction", "cost": "130cr / 25or"},
		{"def": "a_understrike_barracks_wing", "name": "Barracks Wing", "cost": "140cr / 20or"},
		{"def": "a_understrike_storage_wing", "name": "Storage Wing", "cost": "100cr / 15or"},
		{"def": "a_understrike_power_wing", "name": "Power Wing", "cost": "150cr / 30or"},
		{"def": "a_understrike_air_wing", "name": "Air Wing", "cost": "100cr / 20or"},
		{"def": "a_understrike_stairway", "name": "Stairway", "cost": "60cr / 10or"},
		{"def": "a_understrike_corridor", "name": "Corridor", "cost": "40cr / 8or"},
		{"def": "a_understrike_blast_door", "name": "Blast Door", "cost": "200cr / 40or"},
	]

	var ry: float = 122
	for room_def in room_defs:
		var btn_color: Color = OLIVE if (_placing_def == String(room_def.get("def", ""))) else Color("263036")
		draw_rect(Rect2(px + 10, ry, 280, 24), btn_color)
		draw_rect(Rect2(px + 10, ry, 280, 1), WALL_EDGE)
		ry += 30

	ry += 10
	var power_color: Color = GREEN if _powered else RED
	draw_rect(Rect2(px + 10, ry, 280, 24), Color("263036"))
	draw_rect(Rect2(px + 10, ry, 280, 1), WALL_EDGE)

	if not _lift.is_empty():
		draw_rect(Rect2(px + 10, ry + 30, 280, 34), Color("263036"))
		draw_rect(Rect2(px + 10, ry + 30, 280, 1), WALL_EDGE)
