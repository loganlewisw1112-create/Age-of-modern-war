extends "res://tests/test_base.gd"
## G13 slice 6 screens: the Finds page, the Lab page, the cards of the machines, the refinery and the add-on lab, the two goods and the alerts. The real
## Hud on stub views (test_orders13s2 helpers) over worlds of the slice's own sim tests; every order is pressed on its button and given to the sim.

const Orders = preload("res://tests/test_orders13s2.gd")
const S = preload("res://tests/test_finds13.gd")
const X = preload("res://tests/test_extract13.gd")
const Rf = preload("res://tests/test_refine13.gd")
const L = preload("res://tests/test_lab13.gd")
const A = preload("res://tests/test_lab_addon13.gd")
const Page = preload("res://presentation/hud/finds_page13.gd")
const LabPage = preload("res://presentation/hud/lab_page13.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const Stack = preload("res://presentation/hud/bunker_stack.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const World12View = preload("res://presentation/hud/world12_view.gd")


class View extends Orders.StubFloorView:   # the picks of under_floor_view.gd
	var picked_find := -1
	var picked_plant := -1
	var picked_addon := -1
	func queue_redraw() -> void:
		pass


class JumpSwitch extends Orders.StubSwitch:
	var jumps: Array = []
	func has_bunker() -> bool:
		return true
	func jump_to(id: int, floor_id: int) -> void:
		jumps.append([id, floor_id])


## What World12View needs of a match view.
class Map extends Node2D:
	var _world
	var player_fid := 0
	var bunker_active := false
	func world_readable() -> bool:
		return false


# ---------------------------------------------------------------- helpers
func _hud(s: Dictionary, page := "finds", floor: Dictionary = {}, picked: Array = [], pf := 0) -> Object:
	var i := maxi(0, (s.b.understrike_floors as Array).find(floor))
	var hud: Object = Orders.new()._hud(s.w, s.b, "floor", picked, i, pf)
	var v := View.new()
	var old = hud.mv.under_switch.floor_view
	v.e = old.e
	v.w = old.w
	v.floor_index = i
	v.picked = picked
	v.selection = old.selection
	var sw := JumpSwitch.new()
	sw.floor_view = v
	hud.mv.under_switch = sw
	hud.bunker.switch = sw
	hud.bunker.page = page
	Page.open_icons(s.w)
	_redo(hud, s)
	return hud


func _redo(hud: Object, s: Dictionary) -> void:
	Orders.new()._redo(hud, s.b)


func _free(hud: Object) -> void:
	Orders.new()._free(hud)


func _btn(hud: Object, title: String) -> Dictionary:
	return Orders.new()._starts(hud, title)


func _titles(hud: Object) -> Array:
	return Orders.new()._titles(hud)


## Press a button and give the order it issued to the sim; the order, {} when it gave none.
func _press(hud: Object, s: Dictionary, title: String) -> Dictionary:
	var rec := _btn(hud, title)
	if not check(not rec.is_empty(), "button '%s' is on the card: %s" % [title, str(_titles(hud))]):
		return {}
	check(not rec.btn.disabled, "'%s' is live: %s" % [title, String(rec.btn.tooltip_text).replace("\n", " ")])
	var mv = hud.get_meta("stub_mv")
	var n: int = mv.issued.size()
	rec.btn.pressed.emit()
	if mv.issued.size() == n:
		_redo(hud, s)
		return {}
	check_eq(mv.issued.size(), n + 1, "'%s' gives one order" % title)
	var cmd: Dictionary = mv.issued.back().duplicate(true)
	check_eq(rejected_reason(do_cmd(s.w, int(cmd.issuer), cmd)), "", "the sim accepts '%s'" % title)
	_redo(hud, s)
	return cmd


## Both presses of a confirm button, the second one after its waiting time.
func _confirm(hud: Object, s: Dictionary, title: String) -> Dictionary:
	check_eq(_press(hud, s, title), {}, "the first press of '%s' gives no order" % title)
	var rec := _btn(hud, "Confirm: " + title)
	if not check(not rec.is_empty(), "'%s' asks for a second press: %s" % [title, str(_titles(hud))]):
		return {}
	check(String(hud._card_title.text).ends_with("Press again to confirm."), "the card says so: " + hud._card_title.text)
	check_eq(_press(hud, s, "Confirm: " + title), {}, "a double click does not confirm '%s'" % title)
	hud.set_meta("s6_sure_at", Time.get_ticks_msec() - Page.CONFIRM_MS - 1)
	return _press(hud, s, "Confirm: " + title)


func _greyed(hud: Object, title: String, why: String) -> void:
	var rec := _btn(hud, title)
	if check(not rec.is_empty(), "button '%s': %s" % [title, str(_titles(hud))]):
		check(rec.btn.disabled and String(rec.btn.tooltip_text).contains("Unavailable: " + why), "'%s' greyed with '%s': %s" % [title, why, String(rec.btn.tooltip_text).replace("\n", " ")])


func _text(d: Dictionary) -> String:
	var out: Array = []
	for side in ["left", "right"]:
		for block in d.get(side, []):
			out.append(String(block.head))
			for row in block.rows:
				out.append(" | ".join((row as Array).map(func(c): return String(c))))
	return "\n".join(out)


func _page(hud: Object, s: Dictionary) -> String:
	if hud.bunker.page == LabPage.PAGE:
		return _text(LabPage.data(s.w, 0, s.b, LabPage.tab_of(hud), LabPage.picks(hud, s.w, s.b)))
	return _text(Page.data(s.w, 0, s.b, Page.tab_of(hud), Page.picks(hud, s.w, s.b)))


func _kind(material: String) -> String:
	return X.kind_of(material)


func _rare() -> String:
	for k in C6.KINDS:
		if C6.rare(k) and String(C6.KINDS[k].material) == "exotics":
			return k
	return ""


## {w, b, floor, find}: a find of this kind behind B1 that side 0 knows, at this step of research.
func _known(kind: String, identity := 0, extra := {}) -> Dictionary:
	var s := S.scene(extra)
	L.people(s.w, s.b, 30)
	s.floor = S.sound_floor(s.w, s.b)
	s.find = S.put(s.w, s.b, s.floor, kind)
	Finds13._know(s.w, 0, s.find)
	s.find.identity[0] = identity
	return s


# ---------------------------------------------------------------- the ways in, and the rule off
func test_the_floor_card_has_the_two_ways_in_and_their_keys_go_back() -> void:
	var s := S.scene()
	var hud := _hud(s, "floor")
	for way in [["Finds", KEY_D, "finds"], ["Lab", KEY_G, "lab"]]:
		check(not _btn(hud, way[0]).is_empty(), "%s: %s" % [way[0], str(_titles(hud))])
		hud._unhandled_input(Orders.new()._key(way[1], true))
		check_eq(hud.bunker.page, way[2], "Shift+key opens " + way[0])
		_redo(hud, s)
		check_eq(hud.hotkey_clashes, [], "no key claimed twice on " + way[0])
		hud._unhandled_input(Orders.new()._key(way[1], true))
		check_eq(hud.bunker.page, "floor", "the same key goes back")
		_redo(hud, s)
	check_eq(hud.hotkey_clashes, [], "no key claimed twice on the floor card")
	_free(hud)


func test_with_the_rule_off_nothing_of_it_shows() -> void:
	var o = Orders.new()._scene()
	var s := {"w": o.w, "b": o.bunkers[0]}
	var hud := _hud(s, "floor")
	check(_btn(hud, "Finds").is_empty() and _btn(hud, "Lab").is_empty(), "no buttons: %s" % str(_titles(hud)))
	check_eq(Page.floor_sig(hud, hud.bunker) + LabPage.floor_sig(hud.bunker), "", "the card's signature is unchanged")
	for page in ["finds", "lab"]:
		hud.bunker.page = page
		LabPage.sync(hud)
		check(LabPage.panel(hud) == null, "no panel")
		check_eq([Page.sig(hud, s.w, s.b), LabPage.sig(hud, s.w, s.b)], ["", ""], "no page")
	hud.bunker.page = "dig"
	_redo(hud, s)
	check(_btn(hud, "Refinery").is_empty(), "no refinery tool: %s" % str(_titles(hud)))
	hud.bunker.page = "borers"
	_redo(hud, s)
	check(_titles(hud).size() > 5, "the borers page is there")
	for rec in hud._card_buttons:
		check(not C6.units().has(String(rec.get("cmd", {}).get("item", ""))), "no slice 6 machine: %s" % str(_titles(hud)))
	hud.bunker.page = "stock"
	_redo(hud, s)
	check(_btn(hud, "Quartz").is_empty() and _btn(hud, "Unclassified").is_empty(), "no new goods: %s" % str(_titles(hud)))
	hud._alerts = []
	check_eq(Page.raid_text(s.w, {"building_id": int(s.b.id)}, "on %s"), "on %s", "the raid line is unchanged")
	_free(hud)


func test_the_enemy_and_what_nobody_found_never_show() -> void:
	var s := S.scene()
	var f: Dictionary = S.sound_floor(s.w, s.b)
	var find: Dictionary = S.put(s.w, s.b, f, _kind("quartz"))
	var hud := _hud(s)
	check(_page(hud, s).contains(Page.NO_FINDS), "an unknown find is not on the page: " + _page(hud, s))
	check(_btn(hud, "Next Find ").is_empty() and _btn(hud, "Open Find").is_empty(), "nor on the card: %s" % str(_titles(hud)))
	hud.bunker.floor_view().picked_find = int(find.id)
	check_eq(Page.picked(hud.bunker), {}, "nor can it be clicked")
	Finds13._know(s.w, 1, find)
	check(_page(hud, s).contains(Page.NO_FINDS), "what the enemy knows is not told")
	_free(hud)
	check_eq(Page.data(s.w, 1, s.b, "finds", {}), {}, "no page of ours for side 1")
	check_eq(LabPage.data(s.w, 1, s.b, "research", {}), {}, "no lab page for side 1")
	hud = _hud(s, "floor", {}, [], 1)
	check(_btn(hud, "Finds").is_empty() and _btn(hud, "Lab").is_empty(), "no buttons for side 1")
	for page in ["finds", "lab"]:
		hud.bunker.page = page
		_redo(hud, s)
		check_eq(hud.bunker.page, "floor", "side 1 cannot open " + page)
	_free(hud)


# ---------------------------------------------------------------- finds
func test_survey_goes_through_the_places_and_says_what_runs() -> void:
	var s := S.scene()
	var hud := _hud(s)
	check(_page(hud, s).contains("Not surveyed: B1, B2, B3"), _page(hud, s))
	check(_page(hud, s).contains("60 credits, 10 s a place"), "the price: " + _page(hud, s))
	check(not _btn(hud, "Survey floor: B1").is_empty(), "the viewed floor first: %s" % str(_titles(hud)))
	_press(hud, s, "Survey floor: B1")
	var before := int(s.w.factions[0].credits)
	var cmd := _press(hud, s, "Start Survey")
	check_eq([cmd.get("type"), int(cmd.get("floor_id", -1))], ["find13_survey", int(s.b.understrike_floors[1].id)], "B2 is surveyed")
	check_eq(before - int(s.w.factions[0].credits), 60, "paid")
	check(_page(hud, s).contains("B2: 10 s left") and _page(hud, s).contains("Not surveyed: B1, B3"), _page(hud, s))
	S.run(s.w, 100)
	check(_page(hud, s).contains("B2: 5 s left"), "the time runs: " + _page(hud, s))
	S.run(s.w, 110)
	check(_page(hud, s).contains("Surveyed: 1"), _page(hud, s))
	s.w.factions[0].credits = 0
	_redo(hud, s)
	_greyed(hud, "Start Survey", s.w.preview_command(_btn(hud, "Start Survey").cmd))
	check(s.w.preview_command(_btn(hud, "Start Survey").cmd) != "", "without credits the sim says no")
	_free(hud)


func test_a_find_is_told_step_by_step() -> void:
	var s := _known(_kind("quartz"))
	var hud := _hud(s)
	var kind: Dictionary = C6.KINDS[_kind("quartz")]
	var text := _page(hud, s)
	check(text.contains(Page.caps(kind.look)) and not text.contains(kind.name), "only what the eye sees: " + text)
	check(text.contains("What it is: Not known yet") and text.contains("Amount: not known until it is researched") and text.contains("Next: Take a sample."), text)
	check(text.contains("not opened"), text)
	var cmd := _press(hud, s, "Take Sample")
	check_eq([cmd.get("type"), int(cmd.get("find_id", -1))], ["find13_sample", int(s.find.id)], "the order")
	check(_page(hud, s).contains("A worker takes a sample: "), _page(hud, s))
	_greyed(hud, "Take Sample", s.w.preview_command(_btn(hud, "Take Sample").cmd))
	S.run(s.w, C6.SAMPLE_TICKS + 5 if "SAMPLE_TICKS" in C6 else 400)
	check_eq(String(s.find.sample[0]), "stored", "taken")
	check(_page(hud, s).contains("Next: Build a main lab, then add a Geology + materials lab to it."), _page(hud, s))
	s.find.identity[0] = 1
	text = _page(hud, s)
	check(text.contains("Next: Start its test on the Lab page") or text.contains("Next: Build a main lab"), "what comes next: " + text)
	check(not text.contains("Next: Open it."), "not yet: " + text)
	check(text.contains("First test done: not certain yet") and not text.contains(kind.name), "a first test proves nothing: " + text)
	s.find.identity[0] = 2
	text = _page(hud, s)
	check(text.contains(kind.name) and text.contains("about %d of %d quartz left" % [int(kind.amount), int(kind.amount)]), "proved: " + text)
	check(text.contains("Next: Open it."), text)
	_free(hud)


func test_opening_and_working_a_vein() -> void:
	var s := X.site("quartz")
	var hud := _hud(s, "finds", s.floor)
	check(not _btn(hud, "Machine: Splitter B").is_empty(), "the machine is picked: %s" % str(_titles(hud)))
	_greyed(hud, "Stop Work", s.w.preview_command(_btn(hud, "Stop Work").cmd))
	_greyed(hud, "Open Find", s.w.preview_command(_btn(hud, "Open Find").cmd))
	var cmd := _press(hud, s, "Start Work")
	check_eq([cmd.get("type"), int(cmd.get("find_id", -1)), int(cmd.get("vehicle_id", -1))], ["find13_work", int(s.find.id), int(s.unit.id)], "one press, nothing rare")
	check(X.until(s.w, func(): return X.at_work(s), 1500) >= 0, "it gets there")
	var text := _page(hud, s)
	check(text.contains("being worked") and text.contains("next load in ") and text.contains("empty in about "), text)
	# the page counts, the card stands still
	var sig := Page.sig(hud, s.w, s.b)
	S.run(s.w, 40)
	check(_page(hud, s) != text, "the time runs on the page")
	check_eq(Page.sig(hud, s.w, s.b), sig, "no button is rebuilt while it works")
	cmd = _press(hud, s, "Stop Work")
	check_eq(cmd.get("type"), "find13_stop", "stopped")
	check((s.find.job as Dictionary).is_empty(), "nobody works there")
	check(Page.sig(hud, s.w, s.b) != "", "still a card")
	_free(hud)


func test_a_closed_find_is_opened_by_one_press_and_a_rare_one_by_two() -> void:
	var s := _known(_kind("quartz"), 2)
	var hud := _hud(s)
	var cmd := _press(hud, s, "Open Find")
	check_eq([cmd.get("type"), String(s.find.state)], ["find13_open", "digging"], "a vein opens at once")
	check(_page(hud, s).contains("being opened"), _page(hud, s))
	_free(hud)
	s = _known(_rare(), 2)
	hud = _hud(s)
	check_eq(_press(hud, s, "Open Find"), {}, "the first press only asks")
	check(String(_btn(hud, "Confirm: Open Find").btn.tooltip_text).contains("cannot be undone"), "what is at stake")
	_press(hud, s, "Survey floor: B")   # any other choice puts it back
	check(_btn(hud, "Confirm: ").is_empty() and not _btn(hud, "Open Find").is_empty(), "disarmed: %s" % str(_titles(hud)))
	cmd = _confirm(hud, s, "Open Find")
	check_eq([cmd.get("type"), cmd.get("yes"), String(s.find.state)], ["find13_open", true, "digging"], "opened")
	check(_btn(hud, "Confirm: ").is_empty(), "the button is itself again")
	_free(hud)


func test_a_rare_find_is_worked_after_a_yes() -> void:
	var s := X.site("exotics")
	var hud := _hud(s, "finds", s.floor)
	var cmd := _confirm(hud, s, "Start Work")
	check_eq([cmd.get("type"), cmd.get("yes"), int(cmd.get("vehicle_id", -1))], ["find13_work", true, int(s.unit.id)], "the order carries the yes")
	check(not (s.find.job as Dictionary).is_empty(), "the carrier has its job")
	_free(hud)


func test_crews_that_ask_are_answered() -> void:
	for answer in [["Leave It", false], ["Dig Through", true]]:
		var s := _known(_kind("quartz"), 0)
		s.find.ask = {"owner": 0, "by": "work", "id": -1}
		var hud := _hud(s)
		check(_page(hud, s).contains("waits for you") and _page(hud, s).contains("Next: Your crews have hit it and wait."), _page(hud, s))
		var titles := _titles(hud)
		check_eq(titles.slice(-2).map(func(t): return String(t).split("\n")[0]), ["Dig Through", "Leave It"], "the answers stand last: %s" % str(titles))
		var rec := _btn(hud, answer[0])
		check_eq([rec.cmd.type, rec.cmd.dig, int(rec.cmd.find_id)], ["find13_decide", answer[1], int(s.find.id)], "the order behind " + answer[0])
		check_eq(rec.btn.disabled, s.w.preview_command(rec.cmd) != "", "greyed exactly when the sim refuses")
		check_eq(rec.has("confirm"), answer[1], "only digging through is asked twice")
		s.find.ask = {}
		_redo(hud, s)
		check(_btn(hud, answer[0]).is_empty(), "gone with the question")
		_free(hud)


func test_a_real_question_from_a_dig_is_answered_by_the_button() -> void:
	var s := S.scene()
	s.floor = S.sound_floor(s.w, s.b)
	s.find = S.put(s.w, s.b, s.floor, "cut_stone")
	do_cmd(s.w, 0, S.cmd(s.b, "understrike_plan", {"floor_id": int(s.floor.id), "kind": "corridor", "cells": range(1, 7).map(func(y): return Vector2i(5, -y)), "from_hall": true}))
	S.run(s.w, 150)
	var hud := _hud(s)
	if check(not _btn(hud, "Leave It").is_empty(), "the crews ask: %s" % str(_titles(hud))):
		var cmd := _press(hud, s, "Leave It")
		check_eq(cmd.get("type"), "find13_decide", "answered")
		check(not Finds13.page(s.w, 0, int(s.b.id))[0].asks, "the question is gone")
	_free(hud)


func test_seal_and_secure_and_the_danger_block() -> void:
	var s := X.site("quartz")
	var hud := _hud(s, "finds", s.floor)
	check(not _page(hud, s).contains("Danger"), "no danger yet")
	_greyed(hud, "Secure Floor", "This sector is secure.")
	s.floor.raid = {"owner": 1, "strength": 2, "pressure": 0, "opens_at": s.w.tick + 1000}
	_redo(hud, s)
	var d := Page.data(s.w, 0, s.b, "finds", Page.picks(hud, s.w, s.b))
	check_eq(d.left[0].head, "Danger", "danger comes first")
	check(String(d.left[0].rows[0][0]).contains("B%d" % Page.floor_number(s.b, int(s.floor.id))), "with its floor: %s" % str(d.left[0].rows))
	_greyed(hud, "Secure Floor", "Station infantry on this floor first.")
	s.floor.erase("raid")
	s.unit.ufp = Vector2(10, 10)
	_redo(hud, s)
	var cmd := _confirm(hud, s, "Fill In Find")
	check_eq([cmd.get("type"), int(cmd.get("floor_id", -1))], ["network13_fill_work", int(s.floor.id)], "filled in")
	S.run(s.w, 25)
	check_eq(String(Finds13.page(s.w, 0, int(s.b.id))[0].state) in ["filled", "lost"], true, "the find is gone: %s" % Finds13.page(s.w, 0, int(s.b.id))[0].state)
	_greyed(hud, "Fill In Find", Page.NOT_OPEN)
	_free(hud)


func test_go_there_and_next_find() -> void:
	var s := _known(_kind("quartz"))
	var f2: Dictionary = S.add_floor(s.w, s.b)
	var second: Dictionary = S.put(s.w, s.b, f2, _kind("ore"))
	Finds13._know(s.w, 0, second)
	var hud := _hud(s)
	check(not _btn(hud, "Next Find (1 of 2)").is_empty(), str(_titles(hud)))
	_press(hud, s, "Next Find (1 of 2)")
	check_eq(int(hud.get_meta("s6_find")), int(second.id), "the next find")
	check(not _btn(hud, "Next Find (2 of 2)").is_empty(), str(_titles(hud)))
	_press(hud, s, "Go There")
	check_eq(hud.mv.under_switch.jumps, [[int(s.b.id), int(f2.id)]], "its floor is shown")
	check_eq(hud.bunker.page, "floor", "on the floor card")
	_free(hud)


# ---------------------------------------------------------------- machines, refinery, spoil
func test_each_machine_has_its_own_orders() -> void:
	var s := X.site("quartz")
	var hud := _hud(s, "floor", s.floor, [s.unit])
	for t in ["Start Work", "Stop Work", "Show Find", "Make B"]:
		check(not _btn(hud, t).is_empty(), "splitter: %s in %s" % [t, str(_titles(hud))])
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	var cmd := _press(hud, s, "Start Work")
	check_eq([cmd.get("type"), int(cmd.get("vehicle_id", -1))], ["find13_work", int(s.unit.id)], "it goes to work")
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_info.text).contains("On its way to the find on B"), "the card says what it does: " + hud._insp_info.text)
	X.until(s.w, func(): return X.at_work(s), 1500)
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_info.text).contains("Loads quartz on B"), "and what it loads: " + hud._insp_info.text)
	cmd = _press(hud, s, "Make B")
	check_eq([cmd.get("type"), int(cmd.get("carrier_id", -1)), X.at_work(s)], ["network13_set_home", int(s.unit.id), true], "a home, and it works on")
	_greyed(hud, "Make B", "This is already its home.")
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_info.text).contains("Home: B%d" % Page.floor_number(s.b, int(s.floor.id))), "the card names its home: " + hud._insp_info.text)
	cmd = _press(hud, s, "Stop Work")
	check_eq(cmd.get("type"), "find13_stop", "it stops")
	_greyed(hud, "Stop Work", "It works nowhere now.")
	_press(hud, s, "Show Find")
	check_eq([hud.bunker.page, int(hud.get_meta("s6_find"))], ["finds", int(s.find.id)], "its find on the page")
	_free(hud)
	var truck: Dictionary = X.machine(s.w, s.b, s.floor, C6.SPOIL_TRUCK)
	Rf.storage(s.w, s.store, true)
	var book := Spoil13._rec(s.w, s.b)
	book.n = 60
	book.made = 60
	book.wait = {}
	hud = _hud(s, "floor", s.floor, [truck])
	check_eq(hud.hotkey_clashes, [], "no key claimed twice for the truck")
	for t in ["Haul Spoil", "Stop Hauling", "Haul This Floor", "Fill Chamber B", "Make B"]:
		var rec := _btn(hud, t)
		if check(not rec.is_empty(), "truck: %s in %s" % [t, str(_titles(hud))]):
			check_eq(rec.btn.disabled, s.w.preview_command(rec.cmd) != "", "%s greyed exactly when the sim refuses" % t)
	check_eq(int(_btn(hud, "Haul This Floor").cmd.get("floor_id", -1)), int(s.floor.id), "the floor it stands on")
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_info.text).contains(String(Spoil13.page(s.w, 0, int(s.b.id)).trucks[0].text)), "the sim's own words: " + hud._insp_info.text)
	cmd = _confirm(hud, s, "Fill Chamber B")
	check_eq([cmd.get("type"), int(cmd.get("find_id", -1)), int(cmd.get("vehicle_id", -1))], ["haul13_order", int(s.find.id), int(truck.id)], "it fills the chamber")
	_free(hud)


func test_the_machines_are_ordered_in_the_workshop() -> void:
	var s := S.scene()
	s.b.understrike_floors[1].room = {"id": s.w._new_id(), "type": "workshop", "remaining_ticks": 0}
	var hud := _hud(s, "borers", s.b.understrike_floors[1])
	var offered := {}
	for rec in hud._card_buttons:
		if C6.is_bay_recipe(String(rec.get("cmd", {}).get("item", ""))):
			offered[String(rec.cmd.item)] = rec
	check_eq(offered.size(), 3, "splitter, cask carrier and ejector truck: %s" % str(offered.keys()))
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	for id in offered:
		var order: Dictionary = hud._understrike_command(offered[id].cmd, s.b)
		check_eq(offered[id].btn.disabled, s.w.preview_command(order) != "", "%s: greyed exactly when the sim refuses" % id)
		check(offered[id].btn.visible, "%s: the button can be seen on the workshop's page (review R2-1)" % id)
		check(String(offered[id].btn.tooltip_text).contains("Built in a Vehicle Workshop bay."), "%s: its tip says what it does: %s" % [id, offered[id].btn.tooltip_text])
	_free(hud)
	hud = _hud(s)
	hud.set_meta("s6_tab", "works")
	_redo(hud, s)
	check(_page(hud, s).contains("None yet. Build them on a Vehicle Workshop floor (Borers)."), _page(hud, s))
	_press(hud, s, "Build Machine")
	check_eq([hud.bunker.page, hud.mv.under_switch.jumps], ["borers", [[int(s.b.id), int(s.b.understrike_floors[1].id)]]], "to the workshop's own page")
	_free(hud)


func test_the_refinery_is_dug_switched_and_cleared() -> void:
	var s := Rf.plant_scene()
	Rf.support(s.w, _rare())
	var hud := _hud(s, "dig", s.floor)
	check_eq(hud.hotkey_clashes, [], "no key claimed twice on Dig Plans")
	_btn(hud, "Refinery").btn.pressed.emit()
	check_eq(hud.bunker.floor_view().plan_mode, {"kind": "wing", "template": "refinery"}, "the refinery is armed")
	hud.bunker.page = "finds"
	hud.set_meta("s6_tab", "works")
	Refine13.add_raw(s.w, s.b, "quartz", 20)
	_redo(hud, s)
	var text := _page(hud, s)
	check(text.contains("workers 3 of 3") and text.contains("raw 20"), text)
	check(text.contains(Freight.USE_WORDS.quartz) and text.contains(Freight.USE_WORDS.exotics), "what the goods are for: " + text)
	var cmd := _press(hud, s, "Switch To Sealed Cell")
	check_eq([cmd.get("type"), cmd.get("line"), int(cmd.get("work_id", -1))], ["refine13_set", "cell", int(s.work.id)], "the other line")
	check(not _btn(hud, "Switch To Quartz Line").is_empty(), "and back: %s" % str(_titles(hud)))
	_press(hud, s, "Turn Refinery Off")
	check_eq(bool(Refine13.page(s.w, 0, int(s.b.id)).plants[0].on), false, "off")
	_press(hud, s, "Turn Refinery On")
	_press(hud, s, "Turn Auto Haul Off")
	check_eq(bool(Spoil13.page(s.w, 0, int(s.b.id)).auto), false, "the trucks wait for orders")
	check(not _btn(hud, "Turn Auto Haul On").is_empty(), str(_titles(hud)))
	# the card of the clicked refinery
	hud.bunker.page = "floor"
	hud.bunker.floor_view().picked_plant = int(s.work.id)
	_redo(hud, s)
	check_eq(_titles(hud).size(), 4, "its own card: %s" % str(_titles(hud)))
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_name.text).contains("Refinery") and String(hud._insp_info.text).contains("Workers 3 of 3"), hud._insp_info.text)
	cmd = _confirm(hud, s, "Clear Refinery")
	check_eq([cmd.get("type"), int(cmd.get("work_id", -1))], ["network13_fill_work", int(s.work.id)], "cleared")
	S.run(s.w, 25)
	check_eq(Refine13.page(s.w, 0, int(s.b.id)).plants, [], "gone")
	_free(hud)


func test_a_clicked_find_has_its_own_card() -> void:
	var s := X.site("quartz")
	var hud := _hud(s, "floor", s.floor)
	var before := Page.floor_sig(hud, hud.bunker)
	hud.bunker.floor_view().picked_find = int(s.find.id)
	check(Page.floor_sig(hud, hud.bunker) != before, "a click rebuilds the card")
	_redo(hud, s)
	check(not _btn(hud, "Start Work").is_empty() and not _btn(hud, "All Finds").is_empty() and _btn(hud, "Start Survey").is_empty(), str(_titles(hud)))
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_name.text).contains(String(C6.KINDS[s.find.kind].name)) and String(hud._insp_info.text).contains("Amount: about "), hud._insp_name.text + "\n" + hud._insp_info.text)
	_press(hud, s, "All Finds")
	check_eq([hud.bunker.page, int(hud.get_meta("s6_find"))], ["finds", int(s.find.id)], "to the page")
	_free(hud)


# ---------------------------------------------------------------- the lab
func test_the_lab_is_ordered_and_its_progress_shown() -> void:
	var s := S.scene()
	L.people(s.w, s.b, 60)
	var hud := _hud(s, "lab")
	var text := _page(hud, s)
	check(text.contains("No Main Lab here yet") and text.contains("Cost: ") and text.contains("B1: ready for it"), text)
	_press(hud, s, "Lab floor: B1")
	var cmd := _press(hud, s, "Build Main Lab")
	var floor: Dictionary = s.b.understrike_floors[1]
	check_eq([cmd.get("type"), int(cmd.get("floor_id", -1))], ["lab13_build", int(floor.id)], "on B2")
	S.run(s.w, 60)
	check(_page(hud, s).contains("Main Lab on B2") and _page(hud, s).contains("Digging the floor out, "), _page(hud, s))
	check(Stack.floor_line(floor, 0, s.w, hud._insp_info.get_theme_font("font"), 200.0).begins_with("being built, "), "the floor list says it too")
	hud.bunker.floor_view().floor_index = 1
	hud.bunker.inspect(hud, s.w)
	check(String(hud._insp_info.text).begins_with("Main Lab: digging out, "), hud._insp_info.text)
	_free(hud)


func test_research_starts_stops_and_waits() -> void:
	var s := A.geo_scene("ore_body")
	L.crew_of(s.w, s.b, "researcher", 9)
	var hud := _hud(s, "lab", s.floor)
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	var text := _page(hud, s)
	check(text.contains("Main Lab  ·  staff 9 of 12") and text.contains("free: choose a project") and text.contains("Geology Lab"), text)
	check(text.contains("Counts towards Stage 8."), "what a stage project gives: " + text)
	_greyed(hud, "Stop Research", "Nothing is being researched here.")
	var before := int(s.w.factions[0].credits)
	var cmd := _press(hud, s, "Combined Arms")
	check_eq([cmd.get("type"), cmd.get("slot"), cmd.get("project")], ["lab13_research", "main", "combined_arms"], "the order")
	check(int(s.w.factions[0].credits) < before, "paid")
	check(_page(hud, s).contains("Combined Arms, 0 %") and _page(hud, s).contains("Combined Arms: at work"), _page(hud, s))
	var sig := LabPage.sig(hud, s.w, s.b)
	text = _page(hud, s)
	S.run(s.w, 60)
	L.crew_of(s.w, s.b, "researcher", 9)
	check(_page(hud, s) != text, "it goes on")
	check_eq(LabPage.sig(hud, s.w, s.b), sig, "and no button moves")
	cmd = _confirm(hud, s, "Stop Research")
	check_eq([cmd.get("type"), int(s.w.factions[0].credits) >= before], ["lab13_cancel", true], "paid back")
	cmd = _press(hud, s, "Turn Lab Off")
	check_eq([cmd.get("type"), cmd.get("on")], ["lab13_switch", false], "off")
	check(_page(hud, s).contains("switched off"), _page(hud, s))
	_press(hud, s, "Turn Lab On")
	# the geology lab and its sample
	_press(hud, s, "Lab: Main Lab")
	check_eq(String(hud.get_meta("lab13_slot")), String(s.slot), "the next lab")
	cmd = _press(hud, s, "First test: ")
	check_eq([cmd.get("slot"), cmd.get("project")], [s.slot, A.exam(s.find, 1)], "the sample is tested")
	check(_page(hud, s).contains("Quartz crucibles") and _page(hud, s).contains("Your refineries work a quarter faster."), "what a project gives: " + _page(hud, s))
	_greyed(hud, "Quartz crucibles", s.w.preview_command(_btn(hud, "Quartz crucibles").cmd))
	hud.bunker.page = "finds"
	_redo(hud, s)
	check(_page(hud, s).contains("Next: The lab is testing the sample."), _page(hud, s))
	_free(hud)


func test_projects_keep_their_places_when_one_is_done() -> void:
	var s := L.lab_scene()
	L.crew_of(s.w, s.b, "researcher", 12)
	var hud := _hud(s, "lab", s.floor)
	var list := LabPage.projects(s.w, 0, int(s.b.id), "main")
	var pages := LabPage.project_pages(list)
	check(pages.size() > 2, "more than one page: %s" % str(pages))
	var first: Array = _titles(hud).slice(-LabPage.SLOT_KEYS.size())
	A.finish(s.w, s.b, "main", String(list[0].id))
	_redo(hud, s)
	check_eq(_titles(hud).slice(-LabPage.SLOT_KEYS.size()), first, "the same buttons in the same places")
	_greyed(hud, String(list[0].name), "")
	check(_page(hud, s).contains("%s: done" % list[0].name), _page(hud, s))
	_press(hud, s, "More Projects 1/")
	check_eq(int(hud.get_meta("lab13_from")), int(pages[1]), "the next page")
	check(not _btn(hud, String(list[int(pages[1])].name)).is_empty(), str(_titles(hud)))
	var done: Array = [0, 1, 2, 3, 4, 5, 6].map(func(i): return {"done": i < 6})
	check_eq(LabPage.project_pages(done), [6], "a page with nothing left is passed over")
	_free(hud)


func test_samples_stand_last_among_the_projects_of_a_lab() -> void:
	var s := A.geo_scene("ore_body")
	L.crew_of(s.w, s.b, "researcher", 9)
	var ids: Array = LabPage.projects(s.w, 0, int(s.b.id), String(s.slot)).map(func(p): return String(p.id).begins_with("sample:"))
	check(ids.has(true) and ids.has(false) and ids.find(true) == ids.count(false), "the lab's own projects first: %s" % str(ids))


func test_time_words_keep_number_and_unit_on_one_line() -> void:
	check_eq([Page.time_words(60), Page.time_words(121)], ["60\u00a0s", "3\u00a0min"], "a no-break space, minutes rounded up")


func test_packages_are_made_in_order_upgraded_and_sent() -> void:
	var s := L.lab_scene()
	L.crew_of(s.w, s.b, "researcher", 12)
	var hud := _hud(s, "lab", s.floor)
	hud.set_meta("lab13_tab", "packages")
	_redo(hud, s)
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	check(_page(hud, s).contains("clears nanites") or _page(hud, s).contains("Clears nanites"), "plain words: " + _page(hud, s))
	for k in Lab13.page(s.w, 0, int(s.b.id)).packages.kinds:
		for verb in ["Make ", "Send "]:
			var rec := _btn(hud, verb + String(LabPage.PACKAGES[k.kind][0]))
			check(not rec.is_empty() and String(rec.cmd.kind) == String(k.kind), verb + String(k.kind))
			check_eq(rec.btn.disabled, s.w.preview_command(rec.cmd) != "", "%s%s greyed exactly when the sim refuses" % [verb, k.kind])
	_greyed(hud, "Make Purge", "Research Counter-Nanite first.")
	s.w.factions[0].research.done.append(C6.LAB_RESEARCH)
	_redo(hud, s)
	_press(hud, s, "Make Purge")
	_press(hud, s, "Make Barrier")
	var text := _page(hud, s)
	check(text.contains("1. Purge: ") and text.contains("2. Barrier") and text.contains("(2 of 5)"), "the order of work: " + text.get_slice("In work", 1).replace("\n", " / "))
	check(false if _btn(hud, "Upgrade Packages").is_empty() else true, "the upgrade is offered: %s" % str(_titles(hud)))
	check_eq(_btn(hud, "Upgrade Packages").btn.disabled, s.w.preview_command(_btn(hud, "Upgrade Packages").cmd) != "", "greyed exactly when the sim refuses")
	_free(hud)


func test_an_add_on_lab_is_built_and_has_its_card() -> void:
	var s := L.lab_scene()
	L.crew_of(s.w, s.b, "researcher", 12)
	var hud := _hud(s, "lab", s.floor)
	hud.set_meta("lab13_tab", "labs")
	_redo(hud, s)
	check(_page(hud, s).contains("Free bays: 4 of 4"), _page(hud, s))
	_greyed(hud, "Show Add-on Labs", "There is no add-on lab yet.")
	var cmd := _press(hud, s, "Add Geology Lab")
	check_eq([cmd.get("type"), cmd.get("addon_type")], ["lab13_addon", "geology"], "the order")
	check(_page(hud, s).contains("being built, ") and _page(hud, s).contains("Free bays: 3 of 4"), _page(hud, s))
	_press(hud, s, "Show Add-on Labs")
	check_eq([hud.bunker.floor_view().view_mode, hud.bunker.page], ["strip", "floor"], "the strip behind the hall")
	hud.bunker.floor_view().picked_addon = int(L.lab(s.w, s.b).addons[0].id)
	_redo(hud, s)
	check_eq(_titles(hud).size(), 3, "its own card: %s" % str(_titles(hud)))
	hud.bunker.inspect(hud, s.w)
	check_eq(String(hud._insp_name.text), "Geology Lab", "its name")
	check(String(hud._insp_info.text).contains("Being built, "), hud._insp_info.text)
	_press(hud, s, "Its Projects")
	check_eq([hud.bunker.page, LabPage.tab_of(hud)], ["lab", "research"], "to its projects")
	_free(hud)


# ---------------------------------------------------------------- goods
func test_the_two_goods_are_on_the_stock_page_with_their_use() -> void:
	var s := Rf.plant_scene()
	Rf.give(s.w, s.b, "exotics", 4)
	var hud := _hud(s, "stock", s.store)
	check_eq(hud.hotkey_clashes, [], "no key claimed twice")
	for good in [["Quartz 0/", "quartz"], ["Unclassified 4/", "exotics"]]:
		var rec := _btn(hud, good[0])
		if check(not rec.is_empty(), "%s: %s" % [good[0], str(_titles(hud))]):
			check(String(rec.btn.tooltip_text).contains(String(Freight.USE_WORDS[good[1]])), "says what it is for: " + rec.btn.tooltip_text)
		hud._unhandled_input(Orders.new()._key(OS.find_keycode_from_string(String(rec.hk))))
		check_eq(String(hud.get_meta("stock13_key", "")), good[1], "its key")
		_redo(hud, s)
	check_eq(Freight.key_words("exotics"), "unclassified material", "never the raw name")
	check_eq(Freight.key_words("rare_metals"), "rare metals", "the others as before")
	_free(hud)


# ---------------------------------------------------------------- alerts
func _lines(hud: Object) -> Array:
	return hud._alerts.map(func(a): return String(a.text))


func test_alerts_are_said_once_and_only_to_their_side() -> void:
	var s := _known(_kind("quartz"))
	var hud := _hud(s, "floor")
	var base := {"owners": [0], "building_id": int(s.b.id), "floor_id": int(s.floor.id), "find_id": int(s.find.id)}
	hud._alerts = []
	for ev in [["Find13Struck", {}, "hit something"], ["Find13Asks", {}, "waits for your decision"], ["Find13Paused", {"reason": "Raiders are on this floor."}, "Raiders are on this floor."],
			["Find13WorkedOut", {}, "worked out"]]:
		for twice in 2:
			hud._on_events([base.merged({"type": ev[0]}).merged(ev[1])])
		check_eq(hud._alerts.size(), 1, "one line a find: %s" % str(_lines(hud)))
		check(String(hud._alerts[0].text).contains(ev[2]) and String(hud._alerts[0].text).contains("B%d" % Page.floor_number(s.b, int(s.floor.id))), String(hud._alerts[0].text))
	hud._alerts = []
	for ev in [["Lab13ProjectDone", {"slot": "4", "project": "s6_crucibles", "name": "Quartz crucibles"}, "Project finished: Quartz crucibles"],
			["Raid13LabHeld", {"slot": "main", "by": 1}, "Raiders hold the Main Lab"], ["Spoil13HeapFull", {}, "Spoil heap full"],
			["Lab13PackageReady", {"kind": "seed_hunter"}, "Package ready: Seed Hunter"], ["Cave13Harmed", {"look": 1}, "The cavern's life suffers"],
			["Cave13Harmed", {"look": 2, "find_id": -1}, "The life on the hydroponics floor is dead"], ["Raid13LabFreed", {"slot": "4"}, "Add-on lab free again"],
			["Raid13LabWrecked", {"part": "refinery", "name": "Refinery"}, "Raiders destroyed the Refinery"], ["Spoil13Paused", {"unit_id": 7, "reason": "No way."}, "No way."],
			["Spoil13Done", {"unit_id": 8}, "Chamber filled in"]]:
		var n: int = hud._alerts.size()
		hud._on_events([base.merged({"type": ev[0]}).merged(ev[1], true)])
		check_eq(hud._alerts.size(), n + 1, "%s has its line: %s" % [ev[0], str(_lines(hud))])
		check(String(hud._alerts.back().text).contains(ev[2]), String(hud._alerts.back().text))
	hud._alerts = []
	hud._on_events([base.merged({"type": "Lab13ProjectDone", "slot": "main", "project": "combined_arms", "name": "Combined Arms"})])
	check_eq(hud._alerts, [], "the game's own line says it: not twice")
	for type in ["Find13Struck", "Lab13Built", "Raid13LabHeld"]:
		hud._on_events([base.merged({"type": type, "owners": [1], "slot": "main", "by": 0}, true)])
	check_eq(hud._alerts, [], "nothing of the other side: %s" % str(_lines(hud)))
	hud._on_events([{"type": "UnderstrikeRaidDetected", "owner": 0, "building_id": int(s.b.id), "floor_id": int(s.floor.id)}])
	check(not str(_lines(hud)).contains("Main Lab"), "a raid elsewhere: %s" % str(_lines(hud)))
	s.floor.room = {"id": 1, "type": "lab"}
	check_eq(Page.raid_text(s.w, {"building_id": int(s.b.id), "floor_id": int(s.floor.id)}, "Raid detected on %s"), "Raid detected on the Main Lab, %s", "a raid on the lab is called that")
	_free(hud)


func test_real_events_reach_the_feed() -> void:
	var s := _known(_kind("quartz"), 2)
	var hud := _hud(s, "floor")
	hud._alerts = []
	s.w.cfg.instant_build = true
	s.w.submit(S.cmd(s.b, "find13_open", {"find_id": int(s.find.id), "yes": true}))
	for i in 60:
		hud._on_events(S.run(s.w, 1))
	check_eq(_lines(hud).filter(func(t): return String(t).contains("Chamber open")).size(), 1, "said once: %s" % str(_lines(hud)))
	_free(hud)


func test_a_click_on_an_alert_goes_to_the_place() -> void:
	var s := _known(_kind("quartz"))
	var other: Dictionary = S.put(s.w, s.b, S.add_floor(s.w, s.b), _kind("ore"))
	Finds13._know(s.w, 0, other)
	var hud := _hud(s, "floor")
	hud.set_meta("s6_find", int(other.id))
	hud._alerts = []
	hud._on_events([{"type": "Find13Asks", "owners": [0], "building_id": int(s.b.id), "floor_id": int(s.floor.id), "find_id": int(s.find.id)}])
	check_eq([int(hud._bunker_jump.building_id), int(hud._bunker_jump.floor_id)], [int(s.b.id), int(s.floor.id)], "Space goes there")
	hud._update_alerts()
	var label: Label = null
	for l in hud._alert_box.get_children():
		if l is Label and String(l.get_meta("s6_key", "")) != "":
			label = l
	if check(label != null and label.mouse_filter == Control.MOUSE_FILTER_STOP, "the line takes the mouse"):
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		label.gui_input.emit(click)
		check_eq([hud.mv.under_switch.jumps, hud.bunker.page, int(hud.get_meta("s6_find"))], [[[int(s.b.id), int(s.floor.id)]], "finds", int(s.find.id)], "to the find")
		hud._alerts = [{"text": "plain line", "color": hud.HT.RED, "born": Time.get_ticks_msec() / 1000.0, "key": ""}]
		hud._update_alerts()
		check_eq(label.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a plain line lets the mouse through")
	s.w.entities.erase(int(s.b.id))
	Page.follow(hud, "s6:find:%d" % int(s.find.id))   # the bunker is gone: nothing happens
	check_eq(hud.mv.under_switch.jumps.size(), 1, "no jump to a lost bunker")
	s.w.entities[int(s.b.id)] = s.b
	_free(hud)


# ---------------------------------------------------------------- two bunkers and a link
## {w, b, far, link, find}: a quartz vein, proved and open, in the open link between two bunkers of side 0.
func _linked() -> Dictionary:
	var s := S.scene({}, 1)
	var w: SimWorld = s.w
	s.far = {}
	for ring in [10, 12, 14, 16, 18]:
		for cell in S.Construction.ring_cells(s.b.cell, 3, ring):
			if s.far.is_empty() and absi(cell.x - s.b.cell.x) + absi(cell.y - s.b.cell.y) >= 10 and S.Construction.placement_error(w, 0, S.U.ENTRANCE, cell).is_empty():
				s.far = w.entities[w.spawn_building(S.U.ENTRANCE, 0, cell, true)]
	var ends: Array = [s.b, s.far].map(func(b): return X.Links13.build_portal_now(w, b, b.understrike_floors[0], 7))
	s.link = X.Links13._new_link(w, s.b, ends[0], ends[1])
	s.link.state = "open"
	s.link.erase("bore")
	S.clear(w)
	s.find = Finds13.make(w, {"where": "link", "bunker": int(s.b.id), "floor_id": -1, "link_id": int(s.link.id)}, _kind("quartz"), 3)
	return s


func test_a_find_on_a_link_is_told_from_both_ends() -> void:
	var s := _linked()
	var hud := _hud(s)
	check(_page(hud, s).contains(Page.NO_FINDS) and _page(hud, s).contains("Not surveyed: B1, link to Bunker 2"), _page(hud, s))
	_press(hud, s, "Survey floor: B1")
	check(not _btn(hud, "Survey link: Bunker 2").is_empty(), "the link is a place to survey: %s" % str(_titles(hud)))
	var cmd := _press(hud, s, "Start Survey")
	check_eq([cmd.get("type"), int(cmd.get("link_id", -1)), cmd.has("floor_id")], ["find13_survey", int(s.link.id), false], "the link is surveyed")
	check(_page(hud, s).contains("Link to Bunker 2: 10 s left"), _page(hud, s))
	S.run(s.w, 210)
	check(_page(hud, s).contains("Link to Bunker 2 | "), "the find is listed with its place: " + _page(hud, s))
	s.find.identity[0] = 2
	s.find.state = "open"
	_redo(hud, s)
	_greyed(hud, "Go There", "It lies on a link: there is no floor to show.")
	_greyed(hud, "Fill In Find", Page.NO_LINK_FILL)
	_greyed(hud, "Secure Floor", "It lies on a link.")
	hud._alerts = []
	hud._on_events([{"type": "Find13WorkedOut", "owners": [0], "building_id": int(s.b.id), "floor_id": -1, "link_id": int(s.link.id), "find_id": int(s.find.id)}])
	check(hud._alerts.size() == 1 and String(hud._alerts[0].text).contains("link to Bunker 2"), "the alert names the link: %s" % str(_lines(hud)))
	Page.follow(hud, "s6:find:%d" % int(s.find.id))
	check_eq(hud.mv.under_switch.entered, [int(s.b.id)], "to its bunker")
	check_eq([hud.bunker.page, int(hud.get_meta("s6_find", -1))], ["finds", int(s.find.id)], "a click on it opens the page")
	_free(hud)
	var o := {"w": s.w, "b": s.far}   # the other end
	var unit: Dictionary = X.machine(s.w, s.far, s.far.understrike_floors[0], String(C6.MACHINES.quartz))
	hud = _hud(o)
	check(_page(hud, o).contains("Link to Bunker 1 | "), "the other bunker shows the same find: " + _page(hud, o))
	cmd = _press(hud, o, "Start Work")
	check_eq([int(cmd.get("building_id", -1)), int(cmd.get("vehicle_id", -1)), int(cmd.get("find_id", -1))], [int(s.far.id), int(unit.id), int(s.find.id)], "and sends its own machine")
	check(X.until(s.w, func(): return String(s.find.job.get("phase", "")) == "work", 1500) >= 0, "it gets there")
	check(_page(hud, o).contains("next load in "), _page(hud, o))
	hud.set_meta("s6_tab", "works")
	_redo(hud, o)
	check(_page(hud, o).contains("Loads quartz in the link to Bunker 1: "), _page(hud, o))
	_free(hud)


func test_next_bunker_keeps_the_page() -> void:
	var s := _linked()
	for page in ["finds", "lab"]:
		var hud := _hud(s, page)
		check_eq(_press(hud, s, "Next Bunker"), {}, "no order of the sim")
		check_eq([hud.mv.under_switch.entered, hud.bunker.page], [[int(s.far.id)], page], "the other bunker, the same page")
		_free(hud)
		hud = _hud({"w": s.w, "b": s.far}, page)
		check(String(hud._card_title.text).begins_with("Bunker 2"), "its name on the card: " + hud._card_title.text)
		_press(hud, {"w": s.w, "b": s.far}, "Next Bunker")
		check_eq(hud.mv.under_switch.entered, [int(s.b.id)], "and round again")
		_free(hud)
	var one := S.scene()
	var alone := _hud(one)
	_greyed(alone, "Next Bunker", "You have no other bunker.")
	_free(alone)


## In a bunker the banner stands low, and its second line ("3 queued") must end clear above the panel.
func test_the_pause_banner_ends_above_the_panel() -> void:
	var s := S.scene()
	var hud := _hud(s, "floor")
	hud.layer.root.size = Vector2(1600, 900)
	hud.mv.paused = true
	hud._refresh()
	hud._paused_banner.text = "PAUSED\n3 queued"
	var top: float = hud._paused_banner.anchor_top * 900.0 + hud._paused_banner.offset_top
	var font: Font = hud._paused_banner.get_theme_font("font")   # not its minimum size: outside a window the label keeps the default font's
	var high := font.get_multiline_string_size(hud._paused_banner.text, HORIZONTAL_ALIGNMENT_CENTER, -1, hud._paused_banner.get_theme_font_size("font_size")).y
	check(high > 60.0, "two lines: %.0f" % high)
	check(hud._paused_banner.visible and top + high <= 900.0 - hud.BOTTOM_H, "%.0f + %.0f" % [top, high])
	hud.mv.paused = false
	_free(hud)


func test_the_life_of_a_farm_stands_on_the_page_of_finds() -> void:
	var s := S.scene()
	var hud := _hud(s, "finds")
	check(not _page(hud, s).contains("Life on your farms"), "no farm, no block")
	var farm: Dictionary = S.add_floor(s.w, s.b)
	farm.room = {"id": s.w._new_id(), "type": "hydroponics", "remaining_ticks": 0}
	S.run(s.w, C6.CAVE_FARM_TICKS + 1)
	var row: Array = SimWorld.Cave13.map_rows(s.w, 0).filter(func(h): return int(h.floor_id) == int(farm.id))
	if check_eq(row.size(), 1, "the farm has its life"):
		var text := _page(hud, s)
		check(text.contains("Life on your farms") and text.contains("B%d: %s" % [Page.floor_number(s.b, int(farm.id)), row[0].text]), text)
	_free(hud)


# ---------------------------------------------------------------- the ecology map's button (world12_view.gd)
func test_the_ecology_button_belongs_to_the_surface() -> void:
	var s := S.scene()
	var hud := _hud(s, "floor")
	hud.bunker.set_mode(hud, false, hud.mv.under_switch)
	var map := Map.new()
	map._world = s.w
	var view = World12View.attach(map, hud)
	view._ready()
	check(view._btn.get_parent() == hud.extras.bar and view._btn.get_index() == 0, "in the group bar, which keeps clear of the panel, the cargo strip and the group panel")
	check(String(view._btn.text).contains("Ecology map") and String(view._btn.text).contains("F8"), view._btn.text)
	check(view._btn.custom_minimum_size.y <= 28.0, "no higher than the bar")
	view._btn.button_pressed = true
	check(view.eco_shown and view._box.visible, "a press shows the map and its key")
	hud.layer.root.size = Vector2(1600, 900)
	view._process(0.1)
	check_eq(view._box.offset_bottom, -260.0, "above the hover line")
	var list := Panel.new()
	list.name = "Roster71Panel"
	hud.layer.root.add_child(list)
	list.position = Vector2(8, 560)
	view._process(0.1)
	check_eq(view._box.offset_bottom, -348.0, "and above the list of the selected units")
	list.free()
	map.bunker_active = true
	hud.bunker.set_mode(hud, true, hud.mv.under_switch)
	view._process(0.1)
	check(not hud.extras.bar.visible and not view._box.visible, "a bunker screen shows neither")
	view._unhandled_input(Orders.new()._key(KEY_F8))
	check(view.eco_shown, "and F8 changes nothing there")
	map.bunker_active = false
	hud.bunker.set_mode(hud, false, hud.mv.under_switch)
	view._process(0.1)
	check(hud.extras.bar.visible and view._box.visible, "both are back on the surface")
	map.free()
	_free(hud)


# ---------------------------------------------------------------- all pages: reasons, sizes, save, no writes
## One world with everything on the pages.
func _full() -> Dictionary:
	var s := A.geo_scene("ore_body")
	var w: SimWorld = s.w
	s.qf = S.sound_floor(w, s.b)
	s.store = S.add_floor(w, s.b)
	Rf.storage(w, s.store)
	s.vein = X.opened(w, s.b, s.qf, _kind("quartz"))
	s.unit = X.machine(w, s.b, s.qf, String(C6.MACHINES.quartz))
	s.truck = X.machine(w, s.b, s.store, C6.SPOIL_TRUCK)
	var f: Dictionary = S.add_floor(w, s.b)
	s.rare = S.put(w, s.b, f, _rare())
	Finds13._know(w, 0, s.rare)
	s.plantf = Rf.free_floor(w, s.b)
	s.work = Rf.refinery(w, s.b, s.plantf)
	L.crew_of(w, s.b, "researcher", 9)
	return s


const PAGES := [["finds", "finds"], ["finds", "works"], ["lab", "research"], ["lab", "packages"], ["lab", "labs"]]


func _open(hud: Object, s: Dictionary, p: Array) -> void:
	hud.bunker.page = p[0]
	hud.set_meta("s6_tab" if p[0] == "finds" else "lab13_tab", p[1])
	_redo(hud, s)


func test_every_page_fits_has_no_clash_and_says_why_a_button_is_grey() -> void:
	var s := _full()
	var hud := _hud(s, "finds", s.qf)
	hud.layer.root.size = Vector2(1600, 900)   # the canvas at 1280x720 and at 1920x1080
	var greyed := 0
	for p in PAGES:
		for id in ([int(s.vein.id), int(s.rare.id), int(s.find.id)] if p[1] == "finds" else [-1]):
			hud.set_meta("s6_find", id)
			_open(hud, s, p)
			check_eq(hud.hotkey_clashes, [], "no key claimed twice on %s" % str(p))
			check(hud._card_buttons.size() <= 24, "%s: %d buttons" % [str(p), hud._card_buttons.size()])
			for rec in hud._card_buttons:
				if rec.btn.disabled:
					greyed += 1
					check(String(rec.btn.tooltip_text).contains("Unavailable: ") and not String(rec.btn.tooltip_text).ends_with("Unavailable: "), "'%s' says why: %s" % [rec.btn.text, rec.btn.tooltip_text])
				var font: Font = rec.btn.get_theme_font("font")
				for word in String(rec.btn.text).split(" "):
					check(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= 118.0, "'%s' of '%s' fits a button" % [word, rec.btn.text])
				check(font.get_string_size(rec.btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= 3 * 105.0, "'%s' fits three lines" % rec.btn.text)
			LabPage.sync(hud)
			var panel := LabPage.panel(hud)
			if check(panel != null and panel.visible, "the panel of %s" % str(p)):
				var need: Vector2 = (panel.get_node("Scroll/Body") as Control).get_combined_minimum_size()
				check(need.x <= 520.0, "%s is a narrow column: %s" % [str(p), str(need)])
				check(panel.position.x + panel.size.x <= 1600.0 and panel.position.y >= hud.TOP_H and panel.position.y + panel.size.y <= 900.0 - hud.BOTTOM_H, "%s stays between the bar and the card" % str(p))
	check(greyed > 5, "the walk met greyed buttons: %d" % greyed)
	hud.bunker.page = "floor"
	LabPage.sync(hud)
	check(not LabPage.panel(hud).visible, "hidden off the pages")
	_free(hud)


func test_no_raw_names_reach_the_player() -> void:
	var s := _full()
	Refine13.add_raw(s.w, s.b, "exotics", 2)
	var hud := _hud(s, "finds", s.qf)
	for p in PAGES:
		_open(hud, s, p)
		var all := _page(hud, s) + str(_titles(hud))
		for rec in hud._card_buttons:
			all += String(rec.btn.tooltip_text)
		for raw in ["exotics", "rare_metals", "seed_hunter", "a_g13_", "<null>", "%d", "%s", "sample:"]:
			check(not all.contains(raw), "'%s' on %s" % [raw, str(p)])
	_free(hud)


func test_a_loaded_match_shows_the_same_pages() -> void:
	var s := _full()
	s.w.submit(X.work({"w": s.w, "b": s.b, "find": s.vein, "unit": s.unit}))
	S.run(s.w, 30)
	var hud := _hud(s, "finds", s.qf)
	var s2 := s.duplicate()
	s2.w = S.reloaded(s.w)
	s2.b = s2.w.entities[int(s.b.id)]
	var hud2 := _hud(s2, "finds", s2.b.understrike_floors[(s.b.understrike_floors as Array).find(s.qf)])
	for p in PAGES:
		_open(hud, s, p)
		_open(hud2, s2, p)
		check_eq(_page(hud2, s2), _page(hud, s), "the same %s after loading" % str(p))
		check_eq(_titles(hud2), _titles(hud), "the same buttons")
	_free(hud)
	_free(hud2)


func test_the_screens_never_write_sim_state() -> void:
	var s := _full()
	var before := var_to_str([s.w.sys_state, s.w.entities, s.w.factions])
	var hud := _hud(s, "finds", s.qf)
	for p in PAGES:
		_open(hud, s, p)
		LabPage.sync(hud)
		Page.sig(hud, s.w, s.b)
		LabPage.sig(hud, s.w, s.b)
	hud.bunker.page = "floor"
	for i in (s.b.understrike_floors as Array).size():
		hud.bunker.floor_view().floor_index = i
		hud.bunker.inspect(hud, s.w)
	check(var_to_str([s.w.sys_state, s.w.entities, s.w.factions]) == before, "drawing every screen changed nothing in the sim")
	_free(hud)


func test_the_icons_are_there() -> void:
	var s := S.scene()
	Page.open_icons(s.w)
	var ph: Image = Page.icon("there_is_no_such_icon").get_image()
	for id in ["us_lab", "us_geolab", "us_refinery", "us_find", "s6_quartz", "s6_exotics"]:
		var im: Image = Page.icon(id).get_image()
		check(im.get_size() == Vector2i(32, 32) and im.get_data() != ph.get_data(), "%s is a picture of its own" % id)
