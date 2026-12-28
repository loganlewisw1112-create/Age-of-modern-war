extends "res://tests/test_base.gd"
## G13 slice 8: the cards and buttons of the Anvil Drop Facility, the Anvils, the R&D Hangar and the Juggernaut
## (presentation/hud/strike13_hud.gd) on the real Hud over a stub match view: every order the simulation takes has a button, every greyed button
## says the sim's reason, the clicks and right clicks send the right order, no key is claimed twice.

const UTest = preload("res://tests/test_ugv_hud13.gd")
const JTest = preload("res://tests/test_juggernaut13.gd")
const SHud = preload("res://presentation/hud/strike13_hud.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Anvil13 = preload("res://sim/systems/anvil13.gd")
const Jugg13 = preload("res://sim/systems/jugg13.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const G4bInput = preload("res://presentation/view/g4b_input.gd")
const G5Cmds = preload("res://presentation/ui5/panels/g5_unit_cmds.gd")

const YARD := "a_anvil_drop_facility"


class ClickMV extends UTest.StubMV:
	var at_cursor = null
	var placing_def := ""
	var picked := []
	var seen := Vector2.ZERO
	var attack_move_armed := false
	func entity_at(_p: Vector2, _a := true):
		return at_cursor
	func cancel_placement() -> void:
		pass
	func _own_engineers_in_selection() -> Array:
		return selection.filter(func(i): return bool(Content.unit(world.entities[i].def).get("can_build", false)))
	func select_ids(ids: Array) -> void:
		picked = ids
	func center_camera_on(p: Vector2) -> void:
		seen = p


var h = null        # the card helpers of test_ugv_hud13.gd


## [world, facility, Anvil 1, Anvil 2, hangar, a Juggernaut on open ground, hud]
func _base(extra := {}) -> Array:
	h = UTest.new()
	var g: Array = JTest.new()._hangar(extra)
	var w: SimWorld = g[0]
	var b: Dictionary = w.entities[w.spawn_building(YARD, 0, Vector2i(24, 40), true)]
	w.run_ticks(2)
	var row: Dictionary = w.sys_state.anvil13.yards[int(b.id)]
	var j: Dictionary = w.entities[w.spawn_unit("a_juggernaut", 0, Vector2(46.5, 36.5))]
	w.run_ticks(12)
	var hud = h._hud(w)
	var mv := ClickMV.new()
	mv._world = w
	mv.world = w
	hud.mv = mv
	h.made.append(mv)
	mv.world_events.connect(hud._on_events)
	return [w, b, w.entities[int(row.ships[0])], w.entities[int(row.ships[1])], g[1], j, hud]


func _end() -> void:
	failures.append_array(h.failures)
	h._done()


func _press(hud, name: String, ents: Array) -> Dictionary:
	return h._press(hud, name, ents)


func _keys(hud) -> void:
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	for r in hud._card_buttons:
		if r.has("live") and String(r.get("hk", "")) != "":
			check(hud._hotkeys.get(String(r.hk)) == r.btn, "key %s fires %s" % [r.hk, r.btn.name])
			check_eq(String(r.btn.get_node("HotkeyBadge").text), String(r.hk), "its badge shows")


func test_facility_card() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var ship := int(g[2].id)
	h._show(hud, [g[1]])
	_keys(hud)
	check(hud._card_title.text.begins_with("ANVIL DROP FACILITY   Apron 0/5"), hud._card_title.text)
	var r: Dictionary = h._rec(hud, "AnvilShip_1")
	check(r.btn.text.contains("Select Anvil 1") and r.btn.text.contains("On its pad"), r.btn.text)
	r.btn.pressed.emit()
	check_eq([hud.mv.picked, hud.mv.seen], [[ship], Vector2(g[2].pos)], "it selects the ship on the pad")
	w.destroy(ship, "killed", 1)
	w.run_ticks(12)
	h._show(hud, [g[1]])
	check(r.btn.text.contains("Order Anvil 1") and r.btn.text.contains("2000"), "lost: order with its price: %s" % r.btn.text)
	check_eq(_press(hud, "AnvilShip_1", [g[1]]).get("type"), "anvil_order", "orders it")
	check(r.btn.text.contains("Cancel Anvil 1") and r.btn.text.contains("%"), "then the way back: %s" % r.btn.text)
	check_eq(_press(hud, "AnvilShip_1", [g[1]]).get("type"), "anvil_cancel", "cancels")
	w.factions[0].credits = 5
	w.factions[0].stock.credits = 5
	h._show(hud, [g[1]])
	check(r.btn.disabled and String(r.reason) == w.preview_command({"type": "anvil_order", "issuer": 0, "building_id": int(g[1].id), "ship": 1}) and String(r.reason) != "", "too poor: %s" % r.reason)
	_end()


func test_ship_card() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var a: Dictionary = g[2]
	h._show(hud, [a])
	_keys(hud)
	check(hud._card_title.text.contains("Anvil 1: On its pad"), hud._card_title.text)
	check(not hud._card_buttons.any(func(r): return String(r.get("g5", "")) in ["sortie", "rebase", "land_at"] or String(r.btn.text).begins_with("Sortie")), "not the aeroplane orders")
	check_eq(String(h._rec(hud, "AnvilDrop").reason), "There is nothing on the hook.", "nothing to set down")
	check_eq(String(h._rec(hud, "AnvilCarry").reason), "", "carry can be pressed")
	for m in [["AnvilCarry", "anvil_carry"], ["AnvilLand", "anvil_land"]]:
		h._rec(hud, m[0]).btn.pressed.emit()
		check_eq(hud.mv.g4b.armed.back(), [m[1], {"unit_ids": [int(a.id)]}], "%s asks for a click" % m[0])
	check_eq(_press(hud, "AnvilSmoke", [a]).type, "anvil_smoke", "smoke")
	check(h._rec(hud, "AnvilSmoke").btn.text.contains("2 left") and h._rec(hud, "AnvilSmoke").btn.disabled, "one less, and not two at once")
	check(h._rec(hud, "AnvilLights").btn.text.contains("automatic"), "lights by themselves")
	check_eq([_press(hud, "AnvilLights", [a]).on, _press(hud, "AnvilLights", [a]).on], [true, false], "on, off")
	check(h._rec(hud, "AnvilBay").btn.text.contains("free, 12"), h._rec(hud, "AnvilBay").btn.text)
	check_eq(_press(hud, "AnvilBay", [a]).on, false, "hold the roof bay")
	check(h._rec(hud, "AnvilBay").btn.text.contains("held") and _press(hud, "AnvilBay", [a]).on, "and free it")
	check_eq(_press(hud, "AnvilHome", [a]).type, "anvil_home", "return")
	var id := int(g[5].id)
	w.submit({"type": "anvil_carry", "issuer": 0, "unit_ids": [int(a.id)], "target_id": id})
	check(JTest.new()._until(w, func(): return Anvil13.load_of(a) != null and a.anvil13.ph == "air"), "lifted")
	h._show(hud, [a])
	check(hud._card_title.text.contains("Juggernaut"), "the title names the load: %s" % hud._card_title.text)
	check_eq([String(h._rec(hud, "AnvilDrop").reason), String(h._rec(hud, "AnvilCarry").reason), String(h._rec(hud, "AnvilLand").reason)], ["", "Set the load down first.", "Set the load down first."], "with a load")
	check_eq(String(h._rec(hud, "AnvilHome").reason), "Set the load down first.", "nor home")
	_end()


func test_hangar_card() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var b: Dictionary = g[4]
	h._show(hud, [b])
	_keys(hud)
	check(hud._card_title.text.contains("Tier 0") and hud._card_title.text.contains("Idle"), hud._card_title.text)
	check_eq([String(h._rec(hud, "JuggCancel").reason), String(h._rec(hud, "JuggOut").reason)], ["No Juggernaut is in assembly.", "No Juggernaut is inside."], "nothing to cancel, nobody inside")
	check(h._rec(hud, "JuggBuild").btn.text.contains("2200"), "the price")
	check_eq(_press(hud, "JuggBuild", [b]).type, "jugg_build", "builds")
	check(hud._card_title.text.contains("Assembly 0%"), hud._card_title.text)
	check_eq(String(h._rec(hud, "JuggBuild").reason), "A Juggernaut is already in assembly.", "one at a time")
	check_eq(_press(hud, "JuggCancel", [b]).type, "jugg_cancel", "cancel")
	check_eq(String(h._rec(hud, "JuggTechCancel").reason), "No tier is being researched.", "no research")
	for t in ["jugg_t2", "jugg_t3"]:
		check(h._rec(hud, "Research_" + t).btn.disabled and String(h._rec(hud, "Research_" + t).reason) != "", "%s waits for the one before: %s" % [t, h._rec(hud, "Research_" + t).reason])
	check_eq(_press(hud, "Research_jugg_t1", [b]).project, "jugg_t1", "research tier 1")
	check(hud._card_title.text.contains("Fire control"), hud._card_title.text)
	check(_press(hud, "JuggTechCancel", [b]).cancel, "cancel research")
	g[5].hp = 900.0
	w.submit({"type": "jugg_repair", "issuer": 0, "unit_ids": [int(g[5].id)]})
	check(JTest.new()._until(w, func(): return w.sys_state.jugg13.hangars[int(b.id)].has("in")), "goes in")
	h._show(hud, [b])
	check(h._rec(hud, "JuggOut").btn.text.contains("health"), h._rec(hud, "JuggOut").btn.text)
	check_eq(_press(hud, "JuggOut", [b]).type, "jugg_out", "send it out")
	_end()


func test_juggernaut_card() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var j: Dictionary = g[5]
	h._show(hud, [j])
	_keys(hud)
	check(hud._card_title.text.contains("Standing   Tiles 6/6   Launchers 8/8   Pods 12/12   Seats 0/2"), hud._card_title.text)
	for m in [["JuggBrace", "jugg_brace", "Siege brace"], ["JuggCrouch", "jugg_crouch", "Crouch"], ["JuggHatch", "jugg_hatch", "Open hatch"]]:
		check(h._rec(hud, m[0]).btn.text.begins_with(m[2]), "%s says %s" % [m[0], m[2]])
		var c := _press(hud, m[0], [j])
		check_eq([c.type, c.on], [m[1], true], "%s on" % m[0])
		check(not h._rec(hud, m[0]).btn.text.begins_with(m[2]), "the button turns over")
		check_eq(_press(hud, m[0], [j]).on, false, "%s off" % m[0])
		w.run_ticks(60)
		h._show(hud, [j])
	for m in [["JuggLaunchers", "jugg_launchers"], ["JuggPods", "jugg_pods"]]:
		check_eq([_press(hud, m[0], [j]).on, h._rec(hud, m[0]).btn.text.contains("held"), _press(hud, m[0], [j]).on], [false, true, true], "%s held and free" % m[1])
	check_eq(_press(hud, "JuggStomp", [j]).type, "jugg_stomp", "stomp")
	w.run_ticks(40)
	h._show(hud, [j])
	check(h._rec(hud, "JuggStomp").btn.disabled and String(h._rec(hud, "JuggStomp").reason).begins_with("The legs recover"), h._rec(hud, "JuggStomp").reason)
	check_eq(_press(hud, "JuggSmoke", [j]).type, "jugg_smoke", "smoke")
	check_eq(String(h._rec(hud, "JuggRepair").reason), "The Juggernaut is in good order.", "nothing to repair")
	j.hp = 900.0
	h._show(hud, [j])
	check_eq(_press(hud, "JuggRepair", [j]).type, "jugg_repair", "repair")
	_end()


## A key belongs to one button of the card, whatever is selected together; every order the sim takes is on a card or a click.
func test_mixed_selection_and_every_order() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var drone: Dictionary = w.entities[w.spawn_unit("a_ugv_m_breaker", 0, Vector2(50.5, 40.5))]
	h._show(hud, [g[2], g[5], drone])
	_keys(hud)
	check_eq([String(h._rec(hud, "AnvilSmoke").hk), String(h._rec(hud, "JuggSmoke").hk)], ["K", ""], "the first smoke button keeps the key")
	var src := FileAccess.get_file_as_string("res://presentation/hud/strike13_hud.gd")
	for t in w.COMMANDS:
		if String(t).begins_with("anvil_") or String(t).begins_with("jugg_"):
			check(src.contains('"%s"' % t), "%s can be given" % t)
	_end()


## [g4b input over the click view, view]
func _input(hud) -> Array:
	var g4 := G4bInput.new()
	g4.mv = hud.mv
	hud.mv.g2 = null
	return [g4, hud.mv]


func test_carry_by_clicks() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var q := _input(hud)
	var g4 = q[0]
	var mv = q[1]
	var a: Dictionary = g[2]
	var id := int(g[5].id)
	g4.arm("anvil_carry", {"unit_ids": [int(a.id)]})
	check(g4.status_text().begins_with("CARRY"), g4.status_text())
	mv.at_cursor = null
	g4.on_left(Vector2(10, 10), false)
	check(g4.mode == "anvil_carry" and g4.hint_text.contains("one of your own tanks") and mv.issued.is_empty(), "empty ground: says why, stays armed")
	mv.at_cursor = g[5]
	g4.on_left(Vector2(g[5].pos), false)
	check_eq([mv.issued.back().type, int(mv.issued.back().target_id), g4.mode], ["anvil_carry", id, "anvil_to"], "on its way; now the place")
	w.run_ticks(3)
	mv.at_cursor = g[4]
	g4.on_left(Vector2(g[4].pos), false)
	check_eq([mv.issued.back().type, int(mv.issued.back().get("building_id", -1)), g4.mode], ["anvil_carry", int(g[4].id), ""], "the whole trip, to the hangar's pad")
	check(JTest.new()._until(w, func(): return Anvil13.load_of(a) != null and a.anvil13.ph == "air"), "lifted")
	g4.arm("anvil_drop", {"unit_ids": [int(a.id)]})
	mv.at_cursor = null
	g4.on_left(Vector2(-5, -5), false)
	check(g4.mode == "anvil_drop" and g4.hint_text != "", "a bad place says why: %s" % g4.hint_text)
	g4.on_left(Vector2(52.5, 44.5), false)
	check_eq([mv.issued.back().type, mv.issued.back().target], ["anvil_drop", Vector2(52.5, 44.5)], "set down there")
	check(JTest.new()._until(w, func(): return w.entities.has(id)), "it stands again")
	check(Vector2(w.entities[id].pos).distance_to(Vector2(52.5, 44.5)) < 0.1, "where it was clicked")
	g4.arm("anvil_carry", {"unit_ids": [int(a.id)]})
	mv.at_cursor = w.entities[id]
	g4.on_left(Vector2(52.5, 44.5), false)
	check(JTest.new()._until(w, func(): return Anvil13.load_of(a) != null and a.anvil13.ph == "air"), "lifted before the second click")
	mv.at_cursor = null
	g4.on_left(Vector2(46.5, 36.5), false)
	check_eq(mv.issued.back().type, "anvil_drop", "then the second click sets it down")
	w.run_ticks(2)
	g4.arm("anvil_land", {"unit_ids": [int(g[3].id)]})
	g4.on_left(Vector2(56.5, 30.5), false)
	check_eq([mv.issued.back().type, g4.mode], ["anvil_land", ""], "land")
	_end()


func test_right_clicks() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	var mv = hud.mv
	var a := int(g[2].id)
	var j: Dictionary = g[5]
	var tank: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(50.5, 44.5))]
	var eng := w.spawn_unit("engineer", 0, Vector2(52.5, 44.5))
	w.run_ticks(2)
	var go := func(t, units: Array, v = mv, sim = w) -> Array:
		v.issued.clear()
		v.selection = units
		var used := SHud.smart(v, sim, 0, t, units)
		return [used] + v.issued.map(func(c): return String(c.type))
	check_eq(go.call(tank, [a]), [true, "anvil_carry"], "a ship on a tank lifts it")
	check_eq(go.call(tank, [a, int(j.id)]), [false], "with others it stays the ordinary click")
	check_eq(go.call(g[1], [a]), [true, "anvil_home"], "an empty ship goes home")
	check_eq(go.call(g[1], [int(tank.id), int(j.id)]), [true, "anvil_park"], "vehicles park on the apron")
	check_eq(go.call(g[1], [int(tank.id), eng]), [false], "engineers repair the building")
	check_eq(go.call(g[4], [int(j.id)]), [false], "a sound Juggernaut just walks")
	j.hp = 900.0
	check_eq(go.call(g[4], [int(j.id), int(tank.id)]), [true, "jugg_repair", "move"], "a damaged one goes in, the tank drives along")
	w.run_ticks(2)
	check_eq(go.call(w.entities[w.buildings_of(1)[0].id] if not w.buildings_of(1).is_empty() else null, [a]), [false], "not on an enemy")
	_end()
	g = _base()
	w = g[0]
	mv = g[6].mv
	j = g[5]
	a = int(g[2].id)
	w.submit({"type": "anvil_carry", "issuer": 0, "unit_ids": [a], "target_id": int(j.id)})
	check(JTest.new()._until(w, func(): return Anvil13.load_of(g[2]) != null and g[2].anvil13.ph == "air"), "lifted")
	check_eq(go.call(g[4], [a], mv, w), [true, "anvil_drop"], "a load goes to the hangar's pad")
	w.run_ticks(1)
	check_eq(go.call(g[1], [a], mv, w), [true, "anvil_drop"], "or to the apron")
	_end()


func test_alerts() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	for m in [["AnvilLowFuel", "Anvil 1 is low on fuel", {}], ["AnvilOrderFailed", "Anvil 1: The ground there is blocked.", {"reason": Anvil13.R_BLOCKED}], ["JuggRepaired", "Juggernaut repaired", {}]]:
		var ev := {"type": m[0], "id": int(g[2].id), "owner": 0}
		ev.merge(m[2])
		check(SHud.on_event(hud, w, 0, ev), "%s is ours" % m[0])
		check(not hud._alerts.is_empty() and String(hud._alerts.back().text).contains(m[1]), "%s says so" % m[0])
	check(SHud.on_event(hud, w, 1, {"type": "AnvilLowFuel", "id": int(g[2].id), "owner": 0}), "the enemy's screen swallows it")
	check(not SHud.on_event(hud, w, 0, {"type": "UnitTrained", "owner": 0}), "others pass")
	_end()


## What the test pictures showed: a wreck pile of the map under the hangar. A player cannot place one there.
func test_no_strike_building_over_a_deposit() -> void:
	var w: SimWorld = JTest.new()._field()
	w.spawn_building("motor_pool", 0, Vector2i(24, 30), true)
	w.factions[0].research.done.append("plasma_cannon")
	var origin := Vector2i(30, 30)
	for def in ["a_juggernaut_hangar", YARD, "a_ugv_works"]:
		w.spawn_building("a_airfield", 0, Vector2i(6, 44), true) if w.buildings_of(0, "a_airfield").is_empty() else -1
		w.fog[0].explored.fill(1)
		var fp: Array = Content.building(def).footprint
		check_eq(SimWorld.Construction.placement_error(w, 0, def, origin), "", "%s: free ground" % def)
		for c in [Vector2i(0, 0), Vector2i(fp[0] - 1, fp[1] - 1), Vector2i(fp[0] - 1, 0)]:
			var id := w.spawn_resource("salvage", 500, Vector2(origin + c) + Vector2(0.5, 0.5))
			check_eq(SimWorld.Construction.placement_error(w, 0, def, origin), "Blocked by a resource deposit.", "%s over a pile on tile %s" % [def, c])
			w.destroy(id, "test")


## The order line of the inspector: words, never the name of an order type.
func test_order_line() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	check_eq(hud._order_text(g[2]), "On its pad", "a parked ship")
	check_eq(do_cmd(w, 0, {"type": "anvil_land", "unit_ids": [int(g[2].id)], "target": Vector2(60.5, 30.5)}).filter(func(ev): return ev.type == "CommandRejected"), [], "sent off")
	for i in 40:
		w.run_ticks(10)
		var s: String = hud._order_text(g[2])
		check(s != "" and s != "anvil" and s.substr(0, 1) == s.substr(0, 1).to_upper(), "ship: '%s'" % s)
	check_eq(hud._order_text({"order": {"type": Ugv13.AUTO}}), "On its own: no control link", "a drone without a link")
	_end()


## A click we wait for belongs to the units it was asked for: another selection (a control group) ends it, a bigger one does not.
func test_selection_ends_our_click() -> void:
	var g := _base()
	var hud = g[6]
	var mv = hud.mv
	mv.g4b = _input(hud)[0]
	var ship := int(g[2].id)
	for m in SHud.MODES.keys() + ["ugv_loiter"]:
		mv.g4b.mode = m
		mv.g4b.unit_ids = [ship]
		mv.selection.assign([ship, int(g[5].id)])
		hud._on_selection_changed()
		check_eq(mv.g4b.mode, m, "%s stays while the ship is selected" % m)
		mv.selection.assign([int(g[1].id)])
		hud._on_selection_changed()
		check_eq(mv.g4b.mode, "", "%s ends with the selection" % m)
	mv.g4b.mode = "lay_mine"
	hud._on_selection_changed()
	check_eq(mv.g4b.mode, "lay_mine", "the older modes are left alone")
	_end()


## ANV-04: the facility's robots are selected from its card, and show refuel and the way back.
func test_pad_robot_cards() -> void:
	var g := _base()
	var w: SimWorld = g[0]
	var hud = g[6]
	h._show(hud, [g[1]])
	_keys(hud)
	var r: Dictionary = h._rec(hud, "AnvilCrew")
	check(r.btn.text.contains("6 of 6"), r.btn.text)
	r.btn.pressed.emit()
	var crew: Array = w.sys_state.anvil13.yards[int(g[1].id)].crew
	check_eq(hud.mv.picked, crew, "all six are selected")
	var bot: Dictionary = w.entities[crew[0]]
	var mite: Dictionary = w.entities[crew[2]]
	h._show(hud, [bot])
	_keys(hud)
	r = h._rec(hud, "AnvilRefuel")
	check(not r.btn.disabled, "refuel is on offer: %s" % r.get("reason", ""))
	check_eq(hud._order_text(bot), "Ready", "its order line")
	check_eq(_press(hud, "AnvilCrewHome", [bot]).get("type"), "anvil_crew_home", "back to the facility")
	h._show(hud, [mite])
	check(h._rec(hud, "AnvilRefuel").is_empty(), "a Mite has no fuel button")
	check_eq(_press(hud, "AnvilCrewHome", [mite]).get("type"), "anvil_crew_home", "back to the facility")
	g[2].hp = 1000.0
	w.run_ticks(3)
	h._show(hud, [g[1]])
	check(h._rec(hud, "AnvilShip_1").btn.text.contains("Service Gantry"), "the gantry stands on the ship's button: %s" % h._rec(hud, "AnvilShip_1").btn.text)
	_end()


## A ship that has just set a vehicle down hangs right over it: the click takes the vehicle, and the ship again once it is alone or on its way.
func test_click_under_the_ship() -> void:
	var g := _base()
	var mv = preload("res://presentation/match_view.gd").new()
	mv.world = g[0]
	mv.camera = preload("res://presentation/view/camera_rig.gd").new()
	var ship: Dictionary = g[2]
	var car: Dictionary = g[5]
	var at := Vector2(car.pos)
	var id_at := func() -> int:
		var e = mv.entity_at(at, false)
		return int(e.id) if e != null else -1
	ship.pos = at
	for ph in ["open", "up"]:
		ship.anvil13.ph = ph
		check_eq(id_at.call(), int(car.id), "%s: the vehicle under it" % ph)
	ship.anvil13.ph = "air"
	check_eq(id_at.call(), int(ship.id), "in flight: the ship")
	ship.anvil13.ph = "up"
	car.pos = at + Vector2(12, 0)
	check_eq(id_at.call(), int(ship.id), "climbing alone: the ship")
	mv.camera.free()
	mv.free()
	_end()
