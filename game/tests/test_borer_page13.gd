extends "res://tests/hud13s4_base.gd"
## G13 slice 4 (DEF-05, DEF-06): the Borer page, its button on the floor card, the four ways to bore on the surface card, the words and the two alerts
## (borer_page13.gd). State in, right button and right words out; the orders go through the real HUD.

const BorerPage = preload("res://presentation/hud/borer_page13.gd")
const Parts = preload("res://sim/systems/borer_parts13.gd")
const Signature = preload("res://sim/systems/signature13.gd")


func _borer(w: SimWorld, e: Dictionary, def := "a_mb_badger") -> Dictionary:
	return Understrike.park_practice_vehicle(w, e, e.understrike_floors[0], def)


func _pick(hud, unit: Dictionary) -> void:
	hud.bunker.switch.floor_view.picked = [unit]
	hud.bunker.switch.floor_view.selection = [int(unit.id)]


func test_four_ways_to_bore_and_what_each_costs() -> void:
	var w := _world()
	var unit := _borer(w, _bunkers(w, 1)[0])
	var c := BorerPage.card(w, unit)
	for title in ["Bore Silent", "Bore Quiet", "Bore Normal", "Bore Full power"]:
		check(not _btn(c, title).is_empty(), "%s is on the card" % title)
	check_eq(String(_btn(c, "Bore Silent").get("why", "")), "Only the Wraith and the Phantom can bore silently.", "why a Badger cannot")
	check_eq(String(_btn(c, "Bore Normal").sub), "ON", "the way it bores now")
	check(String(_btn(c, "Bore Quiet").tip).contains("heard within 4 tiles"), "how far it is heard (%s)" % _btn(c, "Bore Quiet").tip)
	_press(w, _btn(c, "Bore Quiet"), "bore quietly")
	c = BorerPage.card(w, unit)
	check_eq(String(_btn(c, "Bore Quiet").sub), "ON", "the press took")
	check(String(c.lines[1]).begins_with("Set to bore: quiet, 50 % speed"), "and the lines say it (%s)" % c.lines[1])


func test_parts_read_right_and_the_workshop_takes_an_order() -> void:
	var w := _world()
	var unit := _borer(w, _bunkers(w, 1)[0])
	check(BorerPage.lines(w, unit).has("All parts work"), "nothing wrong")
	Parts.wear(w, unit, "drive", 20000)
	Parts.wear(w, unit, "cutter", Parts.WHOLE)
	var c := BorerPage.card(w, unit)
	check_eq(BorerPage.words(w, unit), "cutter head broken", "the button names the worst part")
	check(c.lines.any(func(l): return String(l) == "Cutter Head broken. Cannot bore or help with digging."), "what a broken part costs (%s)" % str(c.lines))
	check(not c.lines.has("All parts work"), "no all-clear beside it")
	var drive := _btn(c, "Drive 80 %")
	check_eq(String(drive.get("sub", "")), "scratched", "the part's state (%s)" % str(c.buttons.map(func(b): return b.title)))
	_press(w, drive, "repair the drive first")
	check(String(_btn(BorerPage.card(w, unit), "Drive 80 %").get("why", "")) != "", "a second press says it is already first")
	check(String(_btn(c, "Armour 100 %").get("why", "")).contains("whole"), "a whole part cannot be ordered")


func test_only_one_borer_has_the_page() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var tank := Understrike.park_practice_vehicle(w, e, e.understrike_floors[0], "a_old_tank")
	check(not BorerPage.has_card(w, tank), "a tank has none")
	check_eq(BorerPage.card(w, {}).buttons.size(), 0, "nothing selected: no orders")
	check_eq(BorerPage.insp_words(w, _borer(w, e), 1), "", "the other side reads nothing")
	var off := _world({"rail13": false})
	var f: Dictionary = _bunkers(off, 1)[0]
	check(not BorerPage.has_card(off, _borer(off, f)), "slice 4 off: no page")


func test_the_real_card_carries_the_button_and_the_orders() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var unit := _borer(w, e)
	var hud := _hud(w, e, "floor")
	check(_real(hud, "Borer\n") == null, "nothing selected: no Borer button")
	_pick(hud, unit)
	_redo(hud, e)
	var open := _real(hud, "Borer\n")
	check(open != null, "one borer selected: the button (%s)" % str(hud._card_buttons.map(func(r): return r.btn.text)))
	if open != null:
		open.pressed.emit()
	check_eq(String(hud.bunker.page), BorerPage.PAGE, "it opens the page")
	_redo(hud, e)
	check_eq(hud.hotkey_clashes, [], "no key twice on the page")
	var fast := _real(hud, "Bore Full power")
	check(fast != null, "the page has the four ways")
	if fast != null:
		fast.pressed.emit()
	_run(w, 3)
	check_eq(Signature.mode_of(unit), "fast", "the real button's order arrives")
	hud.bunker.inspect(hud, w)
	check(String(hud._insp_info.text).contains("full power, 150 % speed"), "the inspector says it (%s)" % hud._insp_info.text)
	_free(hud)


## Every order of the borer has a key on both cards, and a borer that cannot bore is not told a speed.
func test_the_surface_card_has_keys_and_a_broken_cutter_no_speed() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var id: int = w.spawn_unit("a_mb_badger", 0, e.pos + Vector2(6, 6))
	var hud := _hud(w, e, "floor")
	hud.bunker.active = false
	hud._hotkeys.clear()
	hud.hotkey_clashes.clear()
	hud._card_buttons.clear()
	hud._add_unit_buttons([id])
	for q in [["SHIFT+Z", "Bore Silent"], ["SHIFT+X", "Bore Quiet"], ["SHIFT+C", "Bore Normal"], ["SHIFT+V", "Bore Full power"]]:
		check(hud._hotkeys.has(q[0]) and String(hud._hotkeys[q[0]].text).begins_with(q[1]), "%s is %s" % [q[0], q[1]])
	check_eq(hud.hotkey_clashes, [], "no key twice on the unit card")
	var k := InputEventKey.new()
	k.keycode = KEY_X
	k.shift_pressed = true
	k.pressed = true
	hud._unhandled_input(k)
	_run(w, 3)
	check_eq(Signature.mode_of(w.entities[id]), "quiet", "the key gives the order")
	check(String(BorerPage.lines(w, w.entities[id])[0]).contains("quiet, 50 % speed"), "a whole borer says its speed (%s)" % str(BorerPage.lines(w, w.entities[id])))
	Parts.wear(w, w.entities[id], "cutter", Parts.WHOLE - 400)
	var worn := BorerPage.surface_sig(w, [w.entities[id]])
	check(BorerPage.mode_buttons(w, w.entities[id]).any(func(b): return String(b.sub).contains("speed")), "nearly worn through: it still bores")
	Parts.wear(w, w.entities[id], "cutter", Parts.WHOLE)
	check(BorerPage.surface_sig(w, [w.entities[id]]) != worn, "the open card is made anew when the cutter breaks (seen: 25 % speed beside Cannot bore)")
	var said: Array = BorerPage.lines(w, w.entities[id])
	check(not "\n".join(said).contains("speed") and "\n".join(said).contains("Cannot bore"), "a broken cutter: no speed, but why (%s)" % str(said))
	check(BorerPage.mode_buttons(w, w.entities[id]).all(func(b): return not String(b.sub).contains("speed")), "nor on the buttons")
	_free(hud)


func test_alerts_one_line_for_each_borer() -> void:
	var gone := {"type": "Borer13PartBroken", "owners": [0], "unit_id": 7, "name": "MB-05 Badger", "part": "cutter", "part_name": "cutter head", "effect": "Cannot bore or help with digging."}
	var eased := {"type": "Borer13Eased", "owners": [0], "building_id": 3, "unit_id": 7, "name": "MB-05 Badger", "reason": "Its cutter head is worn: back to normal power."}
	var a := BorerPage.alert(gone, 0)
	check_eq(String(a.text), "MB-05 Badger: its cutter head is broken. Cannot bore or help with digging.", "what broke and what it costs")
	check_eq(String(BorerPage.alert(eased, 0).text), "MB-05 Badger: its cutter head is worn: back to normal power.", "full power ended by itself")
	check_eq(BorerPage.alert(eased, 0).key, a.key, "one line for each borer")
	check(BorerPage.alert(gone, 1).is_empty(), "the other side hears nothing")
	check(BorerPage.alert({"type": "Borer13Mode", "owners": [0], "unit_id": 7, "mode": "fast"}, 0).is_empty(), "the player's own press needs no line")
