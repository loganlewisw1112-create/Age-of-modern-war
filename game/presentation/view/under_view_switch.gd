extends Node2D

## UNDERSTRIKE G11.1 — Bunker view switcher: surface <-> floor.
##
## floor_view draws on top of match_view with a full opaque background.
## match_view stays visible underneath but input goes to floor_view when active.
## No cross-sections, no panning, no zoom, no rotate — static full-screen bunker RTS.

signal bunker_entered(entrance_id: int, floor_id: int)
signal bunker_left()
signal floor_changed(floor_id: int)
signal view_changed(view: String)  # "surface" | "floor"

var match_view: Node2D = null
var player_fid: int = 0
var current_view: String = "surface"
var current_entrance_id: int = -1
var current_floor_id: int = -1

var floor_view: Node2D = null

func _ready() -> void:
	floor_view = UnderFloorView.new()
	add_child(floor_view)
	floor_view.hide()

	floor_view.floor_entered.connect(func(fid): current_floor_id = fid; emit_signal("floor_changed", fid))
	floor_view.floor_left.connect(func(fid): _on_floor_left(fid))
	floor_view.view_requested.connect(func(view): _request_view(view))
	floor_view.unit_selected.connect(func(ids): _sync_selection(ids))
	floor_view.order_issued.connect(func(cmd): _forward_order(cmd))
	floor_view.lift_called.connect(func(fid, up): _on_lift_called(fid, up))
	floor_view.raid_alert.connect(func(fid, atk): _on_raid_alert(fid, atk))
	floor_view.room_selected.connect(func(def_id): _on_room_selected(def_id))

func bind_match_view(mv: Node2D, fid: int) -> void:
	match_view = mv
	player_fid = fid
	current_view = "surface"

func _unhandled_input(event: InputEvent) -> void:
	if current_view != "surface" or match_view == null:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.echo or not k.pressed:
			return
		if k.keycode == KEY_B:
			var w: SimWorld = match_view.get("world")
			if w != null:
				for eid in w.entities.keys():
					var e: Dictionary = w.entities[eid]
					if e.get("def") == "a_understrike_entrance" and int(e.owner) == player_fid:
						_enter_bunker(int(eid), 0)
						break
		elif k.keycode == KEY_V and current_view != "surface":
			_return_to_surface()
		get_viewport().set_input_as_handled()

func _enter_bunker(entrance_id: int, floor_id: int) -> void:
	current_view = "floor"
	current_entrance_id = entrance_id
	var w: SimWorld = match_view.get("world")
	var ent: Dictionary = w.entities.get(entrance_id, {})
	var floors: Array = ent.get("understrike_floors", [])
	var real_floor_id: int = floor_id
	if floors.size() > 0 and floor_id == 0:
		real_floor_id = int(floors[0].id)
	current_floor_id = real_floor_id
	# floor_view draws on top with opaque background; hide match_view so its
	# CanvasLayers don't draw on top of floor_view
	match_view.visible = false
	floor_view.enter(entrance_id, real_floor_id, match_view)
	emit_signal("bunker_entered", entrance_id, real_floor_id)
	emit_signal("view_changed", "floor")

func _open_floor(floor_id: int) -> void:
	if current_entrance_id < 0:
		return
	current_floor_id = floor_id
	if current_view == "floor":
		floor_view.switch_floor(floor_id)
	emit_signal("floor_changed", floor_id)

func _return_to_surface() -> void:
	if current_view == "floor":
		floor_view.leave()
	current_view = "surface"
	current_entrance_id = -1
	current_floor_id = -1
	match_view.visible = true
	emit_signal("bunker_left")
	emit_signal("view_changed", "surface")

func _on_floor_left(fid: int) -> void:
	_return_to_surface()

func _request_view(view: String) -> void:
	match view:
		"surface": _return_to_surface()

func _sync_selection(ids: Array[int]) -> void:
	if current_view == "floor" and floor_view != null:
		floor_view.selection = ids.duplicate()

func _forward_order(cmd: Dictionary) -> void:
	if match_view != null and match_view.has_method("issue"):
		match_view.issue(cmd)

func _on_lift_called(fid: int, up: bool) -> void:
	pass

func _on_raid_alert(fid: int, attacker: int) -> void:
	pass

func _on_room_selected(def_id: String) -> void:
	pass

const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
