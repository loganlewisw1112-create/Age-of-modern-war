extends "res://tests/rail13_base.gd"
## G13 slice 4: the cards' buttons for the presentation tests: found by title, pressed as orders, or as the real HUD builds them (test_command_page13,
## test_borer_page13).

const Hud = preload("res://presentation/hud/hud.gd")


func _btn(c: Dictionary, title: String) -> Dictionary:
	for b in c.buttons:
		if String(b.title) == title:
			return b
	return {}


func _press(w: SimWorld, b: Dictionary, what: String) -> void:
	check(b.has("cmd"), "%s is an order" % what)
	if b.has("cmd"):
		_ok(w, (b.cmd as Dictionary).merged({"issuer": 0}), what)


class StubView extends RefCounted:
	var e: Dictionary = {}
	var floor_index := 0
	var plan_mode: Dictionary = {}
	var view_mode := "hall"
	var picked: Array = []:        # one selection, as in the real view: the units and their ids
		set(units):
			picked = units
			selection = units.map(func(u): return int(u.id))
	var selection: Array = []
	var w: SimWorld = null
	var asked: Array = []          # where a button wanted the view to go
	func world() -> SimWorld:
		return w
	func hover_text() -> String:
		return ""
	func entrance() -> Dictionary:
		return e
	func current_floor() -> Dictionary:
		return e.understrike_floors[floor_index]
	func selected_units() -> Array:
		return picked
	func begin_plan(kind: String, template := "") -> void:
		asked.append(["begin_plan", kind, template])
	func cancel_plan() -> void:
		plan_mode = {}


class StubSwitch extends RefCounted:
	var floor_view = null
	func leave() -> void:
		pass
	func has_bunker() -> bool:
		return false
	func jump_to(bunker: int, floor_id: int) -> void:
		floor_view.asked = [bunker, floor_id]


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	var selection: Array = []
	var issued: Array = []         # every order given through the card
	var centre := Vector2.INF
	func issue(cmd: Dictionary) -> void:
		issued.append(cmd.duplicate(true))
		_world.submit(cmd.merged({"issuer": player_fid}, true))
	func center_camera_on(p: Vector2) -> void:
		centre = p


## The real HUD (hud.gd) on bunker `e`, its orders going to the world as the match view's do.
func _hud(w: SimWorld, e: Dictionary, page: String) -> Object:
	var mv := StubMV.new()
	mv._world = w
	var fv := StubView.new()
	fv.e = e
	fv.w = w
	var sw := StubSwitch.new()
	sw.floor_view = fv
	mv.under_switch = sw
	var hud = Hud.new()
	hud.set_meta("stub_mv", mv)
	hud.mv = mv
	hud.layer = preload("res://presentation/hud/scaled_layer.gd").new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = preload("res://presentation/hud/hud_theme.gd").make_theme()
	hud._build_ui()
	hud.bunker.switch = sw
	hud.bunker.active = true
	hud.bunker.page = page
	hud.bunker.set_page(hud, page)
	_redo(hud, e)
	return hud


func _redo(hud, e: Dictionary) -> void:
	hud._clear_card()
	hud._build_bunker_card(e)
	hud._update_card_state("bunker", [e], hud._world())


func _free(hud) -> void:
	var mv: Node = hud.get_meta("stub_mv")
	hud.free()
	mv.free()


func _real(hud, title: String) -> Button:
	for rec in hud._card_buttons:
		if String(rec.btn.text).begins_with(title):
			return rec.btn
	return null
