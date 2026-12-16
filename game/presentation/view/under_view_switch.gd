extends Node
## G11.1 UNDERSTRIKE view switcher: surface <-> bunker command screen.
##
## The bunker screen is a fixed full-screen floor view (under_floor_view.gd) on its own CanvasLayer under the HUD.
## While it is open the surface map is hidden and takes no input (MatchView.bunker_active), the match keeps running,
## and the HUD switches to bunker mode: floor stack in the minimap slot, floor / unit inspector, bunker command card.
## Entry from anywhere: B, the top-bar BUNKER button, the bunker entrance card or a bunker alert.

signal view_changed(view: String)   # "surface" | "bunker"

const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Network13 = preload("res://sim/systems/network13.gd")

var match_view = null
var player_fid := 0
var current_view := "surface"
var floor_view: Node2D
var _layer: CanvasLayer
var _last_floor: Dictionary = {}   # entrance id -> last viewed floor index
var _last_bunker := -1             # G13 (C13): the entrance id of the bunker screen used last; B opens it again


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "BunkerLayer"
	_layer.layer = 5   # above the map, below the HUD (10)
	add_child(_layer)
	floor_view = UnderFloorView.new()
	floor_view.name = "FloorView"
	_layer.add_child(floor_view)
	floor_view.floor_requested.connect(set_floor)
	floor_view.surface_requested.connect(leave)
	floor_view.selection_changed.connect(func(_ids): _hud_call("bunker_refresh"))
	floor_view.command_requested.connect(func(cmd): _hud_call("bunker_command", [cmd]))


func bind_match_view(mv, fid: int) -> void:
	match_view = mv
	player_fid = fid


func active() -> bool:
	return current_view == "bunker"


func entrance_id() -> int:
	return floor_view.entrance_id if active() else -1


func floor_index() -> int:
	return floor_view.floor_index


## The player's first bunker entrance with an excavated floor, or {}.
func find_entrance() -> Dictionary:
	var w: SimWorld = match_view.get("_world") if match_view != null else null
	if w == null:
		return {}
	for e in w.buildings_of(player_fid, Understrike11.ENTRANCE):
		if not e.get("understrike_floors", []).is_empty():
			return e
	return {}


## G13: the last bunker used, when it is still the player's and has floors; else {}. Always {} with G13 off.
func last_bunker_entrance() -> Dictionary:
	var w: SimWorld = match_view.get("_world") if match_view != null else null
	if w == null or not Network13.plays(w, player_fid) or _last_bunker < 0:
		return {}
	var e: Dictionary = w.entities.get(_last_bunker, {})
	if e.is_empty() or int(e.get("owner", -1)) != player_fid or e.get("understrike_floors", []).is_empty():
		return {}
	return e


## The bunker B opens: the last one used (G13), else the first (G12).
func target_entrance() -> Dictionary:
	var last := last_bunker_entrance()
	return last if not last.is_empty() else find_entrance()


func has_bunker() -> bool:
	return not find_entrance().is_empty()


## B / BUNKER button: open the bunker screen, or return to the surface when it is open.
func toggle() -> bool:
	if active():
		leave()
		return true
	var e := target_entrance()
	if e.is_empty():
		return false
	enter(int(e.id))
	return true


func enter(bunker_id: int, index: int = -1) -> void:
	var w: SimWorld = match_view.get("_world")
	var e: Dictionary = w.entities.get(bunker_id, {}) if w != null else {}
	if e.get("understrike_floors", []).is_empty():
		return
	if index < 0:
		index = int(_last_floor.get(bunker_id, 0))
	current_view = "bunker"
	_last_bunker = bunker_id
	match_view.set("bunker_active", true)
	match_view.visible = false
	if match_view.has_method("select_ids"):
		match_view.select_ids([])
	floor_view.open(match_view, player_fid, bunker_id, index)
	_sync_rect()
	_hud_call("set_bunker_mode", [true, self])
	view_changed.emit("bunker")


func leave() -> void:
	if not active():
		return
	_last_floor[floor_view.entrance_id] = floor_view.floor_index
	floor_view.close()
	current_view = "surface"
	match_view.set("bunker_active", false)
	match_view.visible = true
	_hud_call("set_bunker_mode", [false, self])
	view_changed.emit("surface")


func set_floor(index: int) -> void:
	if not active():
		return
	var n: int = floor_view.floors().size()
	floor_view.set_floor(clampi(index, 0, maxi(0, n - 1)))
	_last_floor[floor_view.entrance_id] = floor_view.floor_index
	_hud_call("bunker_refresh")


## Bunker alert / jump: open the bunker on the floor with this id.
func jump_to(bunker_id: int, floor_id: int) -> void:
	var w: SimWorld = match_view.get("_world")
	var floors: Array = w.entities.get(bunker_id, {}).get("understrike_floors", []) if w != null else []
	for i in floors.size():
		if int(floors[i].id) == floor_id:
			if active() and floor_view.entrance_id == bunker_id:
				set_floor(i)
			else:
				enter(bunker_id, i)
			return


func debug_enter(bunker_id: int) -> void:   # main.gd --debug-select=bunker_view
	enter(bunker_id, 0)


func _process(_delta: float) -> void:
	if active():
		_sync_rect()
		if floor_view.entrance().is_empty():   # the entrance was destroyed while we were underground
			leave()


func _sync_rect() -> void:
	var hud = _hud()
	if hud != null and hud.has_method("content_rect"):
		floor_view.set_content_rect(hud.content_rect())
	else:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		floor_view.set_content_rect(Rect2(0, 48, vp.x, vp.y - 48 - 270))


func _hud():
	var main := get_parent()
	return main.get("hud") if main != null else null


func _hud_call(method: String, args: Array = []) -> void:
	var hud = _hud()
	if hud != null and hud.has_method(method):
		hud.callv(method, args)
