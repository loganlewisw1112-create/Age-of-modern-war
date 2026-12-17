extends "res://tests/test_base.gd"
## B-117: the surface "Lower Nearby Vehicles" button must target a floor the sim accepts. It used to pick the first floor with a free bay
## (G13: arrival_free), but the sim refuses any floor that holds a vehicle, so at the practice start (a vehicle on B1, B2 empty) lowering was
## refused although B2 was free. The pick now asks the sim's own check (understrike11 _lift_error). Sim untouched; G13 on and off both tested.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const HudDefault = preload("res://presentation/hud/hud.gd")
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const HudTheme = preload("res://presentation/hud/hud_theme.gd")
const TANK := "a_mb_delver"   # a one-bay vehicle


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	func issue(_cmd: Dictionary) -> void:
		pass


## A bunker with two floors, an idle friendly vehicle next to its door, and `parked` vehicles on B1.
func _scene(g13: bool, parked: int) -> Dictionary:
	var w := make_world({"network13": true} if g13 else {})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e: Dictionary = {}
	for ring in [4, 6, 8, 10, 12]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if e.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				e = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	while e.understrike_floors.size() < 2:
		e.understrike_floors.append(Understrike._new_floor(w, e, e.understrike_floors.size() + 1, Understrike.rock_at(w, e.cell, 2)))
	for i in parked:
		Understrike.park_practice_vehicle(w, e, e.understrike_floors[0], TANK)
	var near := w.spawn_unit(TANK, 0, Vector2(e.pos) + Vector2(2.0, 3.0))
	w.entities[near]["order"] = {"type": "idle"}
	return {"w": w, "e": e}


## LOWER_PICK_HUD names another hud.gd (the fail-first run on HEAD 47124e6c).
func _hud(w: SimWorld) -> Object:
	var src := OS.get_environment("LOWER_PICK_HUD")
	var HudScript = load(src) if src != "" else HudDefault
	var mv := StubMV.new()
	mv._world = w
	var hud = HudScript.new()
	hud.set_meta("stub_mv", mv)
	hud.mv = mv
	return hud


func _free(hud: Object) -> void:
	var mv: Node = hud.get_meta("stub_mv")
	hud.free()
	mv.free()


func _lower(s: Dictionary) -> Dictionary:
	return {"type": "understrike_lift", "issuer": 0, "building_id": int(s.e.id), "up": false}


## The command the button issues from the surface must pass the sim's own preview.
func _check_pick(g13: bool, parked: int, want_index: int, tag: String) -> void:
	var s := _scene(g13, parked)
	var w: SimWorld = s.w
	var hud := _hud(w)
	var floors: Array = s.e.understrike_floors
	var order: Dictionary = hud._understrike_command(_lower(s), s.e)
	check_eq(int(order.floor_id), int(floors[want_index].id), "%s: the command targets that floor" % tag)
	if want_index >= 0 and parked < 2:
		check_eq(w.preview_command(order), "", "%s: the sim accepts the lowering" % tag)
	_free(hud)


func test_practice_start_lowers_to_the_empty_floor_g13() -> void:
	_check_pick(true, 1, 1, "G13 on, vehicle on B1")


func test_practice_start_lowers_to_the_empty_floor_g12() -> void:
	_check_pick(false, 1, 1, "G13 off, vehicle on B1")


func test_empty_bunker_lowers_to_the_first_floor() -> void:
	_check_pick(true, 0, 0, "G13 on, empty")
	_check_pick(false, 0, 0, "G13 off, empty")


func test_no_free_floor_says_why() -> void:
	for g13 in [true, false]:
		var s := _scene(g13, 1)
		var w: SimWorld = s.w
		var floors: Array = s.e.understrike_floors
		Understrike.park_practice_vehicle(w, s.e, floors[1], TANK)
		var hud := _hud(w)
		if not check(hud.has_method("lower_refusal"), "g13=%s: the HUD can say why no floor takes them" % g13):
			_free(hud)
			continue
		check_eq(hud.lower_refusal(s.e).begins_with("No floor can take them."), true, "g13=%s: every floor holds a vehicle: %s" % [g13, hud.lower_refusal(s.e)])
		check(hud.lower_refusal(s.e).contains("B1") and hud.lower_refusal(s.e).contains("B2"), "g13=%s: each floor named" % g13)
		var order: Dictionary = hud._understrike_command(_lower(s), s.e)
		check(w.preview_command(order) != "", "g13=%s: the sim refuses, as the hint says" % g13)
		s.e.understrike_floors[1].vehicles.clear()
		check_eq(hud.lower_refusal(s.e), "", "g13=%s: a free floor again: no refusal" % g13)
		_free(hud)


func test_a_shared_reason_is_stated_once() -> void:
	var s := _scene(true, 0)
	var w: SimWorld = s.w
	for u in w.units_of(0):
		if String(u.def) == TANK:
			u.pos = Vector2(s.e.pos) + Vector2(80.0, 80.0)
	var hud := _hud(w)
	if not check(hud.has_method("lower_refusal"), "the HUD can say why no floor takes them"):
		_free(hud)
		return
	check_eq(hud.lower_refusal(s.e), "Move an idle friendly ground vehicle near the entrance.", "no vehicle near: one plain reason")
	_free(hud)


## B-121: the real surface card (entrance selected, bunker screen closed), built and refreshed as the game does. Returns the lift button's record.
func _surface_lift(hud: Object, e: Dictionary, w: SimWorld) -> Dictionary:
	hud.layer = ScaledLayer.new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = HudTheme.make_theme()
	hud._build_ui()
	hud._clear_card()
	hud._rebuild_card("building", [e])
	hud._update_card_state("building", [e], w)
	for rec in hud._card_buttons:
		if rec.get("kind", "") == "understrike_action" and String(rec.cmd.get("type", "")) == "understrike_lift":
			return rec
	return {}


func _far_vehicles(w: SimWorld, e: Dictionary) -> void:
	for u in w.units_of(0):
		if String(u.def) == TANK:
			u.pos = Vector2(e.pos) + Vector2(80.0, 80.0)


func test_surface_card_names_every_floor_when_none_is_free() -> void:
	var s := _scene(true, 1)
	var w: SimWorld = s.w
	Understrike.park_practice_vehicle(w, s.e, s.e.understrike_floors[1], TANK)
	var hud := _hud(w)
	var rec := _surface_lift(hud, s.e, w)
	if check(not rec.is_empty(), "the surface card has the lift button"):
		var tip := String(rec.btn.tooltip_text)
		check(rec.btn.disabled, "no free floor: the button is greyed")
		check(tip.contains("No floor can take them.") and tip.contains("B1:") and tip.contains("B2:"), "the tooltip names every floor: %s" % tip)
		check(not tip.contains("Floor B2 ·"), "no lone 'Floor Bn' line: %s" % tip)
		check_eq(String(rec.reason), hud.lower_refusal(s.e), "the card's reason is lower_refusal's")
		check_eq(hud._hint.text.contains("B2:") or hud._hint.text == "", true, "the hint line is never a one-floor reason")
	_free(hud)


func test_surface_card_gives_one_shared_reason() -> void:
	var s := _scene(true, 0)
	var w: SimWorld = s.w
	_far_vehicles(w, s.e)
	var hud := _hud(w)
	var rec := _surface_lift(hud, s.e, w)
	if check(not rec.is_empty(), "the surface card has the lift button"):
		check(rec.btn.disabled, "no vehicle near: greyed")
		check(String(rec.btn.tooltip_text).ends_with("Unavailable: Move an idle friendly ground vehicle near the entrance."), "one shared reason: %s" % rec.btn.tooltip_text)
		check(not String(rec.btn.tooltip_text).contains("B1:"), "no floor list for a floor-less reason")
	_free(hud)


func test_surface_card_with_a_free_floor_keeps_its_line() -> void:
	var s := _scene(true, 1)
	var w: SimWorld = s.w
	var hud := _hud(w)
	var rec := _surface_lift(hud, s.e, w)
	if check(not rec.is_empty(), "the surface card has the lift button"):
		check(not rec.btn.disabled, "a free floor: enabled")
		check(String(rec.btn.tooltip_text).begins_with("Floor B2 · 0 vehicles parked"), "the tooltip is unchanged: %s" % rec.btn.tooltip_text)
	_free(hud)


## F7/B-124: a floor holds vehicles AND none is near the entrance: only the act-on-it reason, in the sim's own words (B2 is free, so no "no floor").
func test_no_vehicle_near_leads_when_a_floor_is_also_full() -> void:
	var s := _scene(true, 1)
	var w: SimWorld = s.w
	_far_vehicles(w, s.e)
	var hud := _hud(w)
	var text: String = hud.lower_refusal(s.e)
	check(text.begins_with("Move an idle friendly ground vehicle near the entrance."), "the vehicle reason leads: %s" % text)
	check_eq(text, "Move an idle friendly ground vehicle near the entrance.", "B-124: only the lead, since B2 would take them once a vehicle is near: %s" % text)
	check(not text.contains("No floor can take them"), "B-124: 'No floor can take them' is false while B2 is free: %s" % text)
	check(not text.contains("B1:") and not text.contains("B2:"), "no floor list: %s" % text)
	var rec := _surface_lift(hud, s.e, w)
	check(String(rec.get("btn").tooltip_text).contains("Unavailable: Move an idle friendly ground vehicle near the entrance."), "the card leads with it too")
	_free(hud)
