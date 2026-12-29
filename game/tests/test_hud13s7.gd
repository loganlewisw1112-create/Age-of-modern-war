extends "res://tests/rail13_base.gd"
## G13 slice 7, screens and controls, first half: the Designs page, the Refit page on the map and in the bunker, the Workshop's job list, saved designs beneath
## each recipe, the branch on a borer's card, packages in the inspector and over an enemy, and the alert lines. The card is the real Hud over stub views;
## keys are real InputEvents sent to its handler, and every order a button gives goes into the simulation.

const T = preload("res://tests/test_retrofit13.gd")
const Orders = preload("res://tests/test_orders13s2.gd")
const BT = preload("res://tests/test_branch13.gd")
const H6 = preload("res://tests/test_hud13s6.gd")
const Glue = preload("res://presentation/hud/s7_hud13.gd")
const Design = preload("res://presentation/hud/design_page13.gd")
const Refit = preload("res://presentation/hud/refit_page13.gd")
const Finds = preload("res://presentation/hud/finds_page13.gd")
const Borer = preload("res://presentation/hud/borer_page13.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const Floor = preload("res://presentation/hud/floor_card13.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const PLATES := {"armour": "plates"}
const TANK := {"armour": "plates", "top": "mast"}

var t := T.new()


class HoverMV extends Orders.StubMV:
	var under: Variant = null
	func get_hover_info() -> Dictionary:
		return {"entity": under}


# ---------------------------------------------------------------- helpers
func _scene(full := false) -> Dictionary:
	var w: SimWorld = t._shop_world()
	return {"w": w, "e": t._shop(w, full)}


func _hud(s: Dictionary, page := "floor", picked: Array = [], floor := 0) -> Object:
	var hud: Object = Orders.new()._hud(s.w, s.e, page, picked, floor)
	var old = hud.mv.under_switch.floor_view
	var sw := H6.JumpSwitch.new()
	sw.floor_view = old
	hud.mv.under_switch = sw
	hud.bunker.switch = sw
	hud.layer.root.size = Vector2(1600, 900)
	_redo(hud, s)
	return hud


func _redo(hud: Object, s: Dictionary) -> void:
	if hud.bunker.active:
		Orders.new()._redo(hud, s.e)
	else:
		hud._rebuild_card(s.mode, [s.on])
		hud._update_card_state(s.mode, [s.on], s.w)


func _free(hud: Object) -> void:
	Orders.new()._free(hud)


func _btn(hud: Object, title: String) -> Dictionary:
	return Orders.new()._starts(hud, title)


func _titles(hud: Object) -> Array:
	return Orders.new()._titles(hud)


## The hud on the map with one thing selected: a unit's or a building's card.
func _map(s: Dictionary, on: Dictionary) -> Object:
	s.on = on
	s.mode = "building" if on.kind == "building" else "units"
	var hud := _hud(s)
	hud.bunker.active = false
	hud.mv.selection = [int(on.id)]
	_redo(hud, s)
	return hud


## Press a button of the card; the order it gave, applied to the sim, or {}.
func _press(hud: Object, s: Dictionary, title: String) -> Dictionary:
	var rec := _btn(hud, title)
	if not check(not rec.is_empty(), "button '%s' is on the card: %s" % [title, str(_titles(hud))]):
		return {}
	check(not rec.btn.disabled, "'%s' is live: %s" % [title, String(rec.btn.tooltip_text).replace("\n", " ")])
	return _given(hud, s, title, func(): rec.btn.pressed.emit())


func _given(hud: Object, s: Dictionary, title: String, act: Callable) -> Dictionary:
	var n: int = hud.mv.issued.size()
	act.call()
	if hud.mv.issued.size() == n:
		_redo(hud, s)
		return {}
	check_eq(hud.mv.issued.size(), n + 1, "'%s' gives one order" % title)
	var cmd: Dictionary = hud.mv.issued.back().duplicate(true)
	var evs: Array = do_cmd(s.w, int(cmd.issuer), cmd)
	check_eq(rejected_reason(evs), "", "the sim accepts '%s'" % title)
	for ev in evs:
		Glue.on_event(hud, s.w, ev)
	_redo(hud, s)
	return cmd


func _key(hud: Object, s: Dictionary, code: int, shift := false) -> Dictionary:
	return _given(hud, s, "key %d" % code, func(): hud._unhandled_input(Orders.new()._key(code, shift)))


## A button of the panel, by its node name.
func _part(hud: Object, s: Dictionary, name: String) -> void:
	var b: Button = Design.panel(hud).find_child(name, true, false)
	if check(b != null, "%s is on the panel" % name):
		b.pressed.emit()
		_redo(hud, s)


func _greyed(hud: Object, title: String, why: String) -> void:
	var rec := _btn(hud, title)
	if check(not rec.is_empty(), "button '%s': %s" % [title, str(_titles(hud))]):
		check(rec.btn.disabled and String(rec.btn.tooltip_text).contains("Unavailable: " + why), "'%s' greyed with '%s': %s" % [title, why, String(rec.btn.tooltip_text).replace("\n", " ")])


func _texts(node: Node) -> String:
	var out: Array = []
	for l in node.find_children("*", "", true, false):
		if l is Label or l is Button:
			out.append(String(l.text))
	return "\n".join(out)


func _type(hud: Object, s: Dictionary, text: String) -> void:
	var edit: LineEdit = Design.panel(hud).find_child("NameEdit", true, false)
	edit.text = text
	edit.text_changed.emit(text)
	hud._update_card_state("bunker" if hud.bunker.active else String(s.mode), [s.e if hud.bunker.active else s.on], s.w)


func _sigs(hud: Object, s: Dictionary) -> String:
	return Glue.sig(hud, "bunker" if hud.bunker.active else String(s.mode), [s.e if hud.bunker.active else s.on], s.w)


func _alerts(hud: Object) -> Array:
	return hud._alerts.map(func(a): return String(a.text))


# ================================================================ off
func test_without_the_rule_nothing_of_it_shows() -> void:
	var w: SimWorld = t._shop_world({"design13": false})
	var s := {"w": w, "e": t._shop(w)}
	var tank := _park(w, s.e, "mbt")
	var hud := _hud(s, "floor", [tank])
	for picked in [[tank], []]:
		hud.mv.under_switch.floor_view.picked = picked
		_redo(hud, s)
		for title in ["Designs", "Refit", "Refits", "Use Blueprint"]:
			check(_btn(hud, title).is_empty(), "no '%s' button" % title)
	check_eq(_sigs(hud, s), "", "nothing in the card's signature")
	check_eq(_key(hud, s, KEY_Q, true), {}, "Shift+Q does nothing")
	check_eq(hud.bunker.page, "floor", "and opens nothing")
	check_eq(Refit.insp_words(w, tank, 0) + Refit.floor_line(w, s.e, s.e.understrike_floors[0]), "", "no inspector line")
	check(not Glue.inspect(hud, w), "no page writes the inspector")
	Glue.sync(hud)
	check(Design.panel(hud) == null, "no panel")
	_free(hud)
	var pool: Dictionary = t._factory(w)
	hud = _map(s, pool)
	check(_btn(hud, "Designs").is_empty(), "nor on the card of the War Factory")
	_free(hud)


# ================================================================ the Designs page
func test_a_design_is_chosen_named_saved_changed_and_deleted() -> void:
	var s := _scene()
	var hud := _hud(s)
	_press(hud, s, "Designs")
	check_eq(hud.bunker.page, Design.PAGE, "the page is open")
	check(Design.panel(hud) != null, "with its panel")
	_part(hud, s, "Base_ifv")
	_part(hud, s, "Base_mbt")
	_part(hud, s, "Pack_plates")
	_part(hud, s, "Pack_mast")
	check_eq(Design.state(hud, s.w).packs, TANK, "two packages chosen")
	(Design.panel(hud).find_child("Slot_top", true, false).find_child("Pack_none", true, false) as Button).pressed.emit()
	_redo(hud, s)
	check_eq(Design.state(hud, s.w).packs, PLATES, "Standard takes one off")
	check_eq((Design.panel(hud).find_child("NameEdit", true, false) as LineEdit).text, "Main Battle Tank 1", "a name stands there already")
	_greyed(hud, "Rename", Design.NOT_SAVED)
	_greyed(hud, "Delete", Design.NOT_SAVED)
	_greyed(hud, "Save as New", Design.NOT_SAVED)
	var cmd := _press(hud, s, "Save")
	check_eq([cmd.name, cmd.base, cmd.packs, cmd.has("design_id")], ["Main Battle Tank 1", "mbt", PLATES, false], "the order")
	check_eq(int(Design.state(hud, s.w).did), 1, "the saved design is the one on the page")
	_greyed(hud, "Save", Design.SAME)
	_greyed(hud, "Rename", Design.SAME_NAME)
	_type(hud, s, "Bastion")
	check(not _btn(hud, "Rename").btn.disabled, "another name can be given")
	_type(hud, s, "  ")
	check(_btn(hud, "Rename").btn.disabled and String(_btn(hud, "Rename").btn.tooltip_text).contains("Unavailable: "), "an empty name has its reason")
	_type(hud, s, "Bastion")
	check_eq(_press(hud, s, "Rename").name, "Bastion", "renamed")
	_part(hud, s, "Pack_mast")
	check_eq(_press(hud, s, "Save").design_id, 1, "a changed design keeps its number")
	check_eq(D.page(s.w, 0).designs.map(func(d): return [d.name, d.packs]), [["Bastion", TANK]], "one design with both packages")
	_greyed(hud, "Save as New", "")
	_type(hud, s, "Bastion Two")
	check(not _press(hud, s, "Save as New").has("design_id"), "a second one")
	check_eq(int(Design.state(hud, s.w).did), 2, "which is now on the page")
	check_eq(_press(hud, s, "Delete"), {}, "the first press only asks")
	check(String(hud._card_title.text).contains("Press again to confirm"), "the card says so: " + hud._card_title.text)
	hud.set_meta("s6_sure_at", Time.get_ticks_msec() - Finds.CONFIRM_MS - 1)
	check_eq(_press(hud, s, "Confirm: Delete").design_id, 2, "the second deletes")
	check_eq(D.page(s.w, 0).designs.size(), 1, "one is left")
	check_eq(int(Design.state(hud, s.w).did), -1, "the page shows an unsaved choice now")
	_free(hud)


func test_saving_a_saved_name_again_names_the_reason() -> void:
	var s := _scene()
	t._design(s.w, "Bastion", "mbt", PLATES)
	var hud := _hud(s, Design.PAGE)
	_type(hud, s, "bastion")
	_part(hud, s, "Pack_plates")
	var rec := _btn(hud, "Save")
	var why: String = s.w.preview_command(rec.cmd)
	check(why != "", "the sim refuses the name")
	_greyed(hud, "Save", why)
	_free(hud)


func test_the_preview_shows_the_numbers_of_the_sim() -> void:
	var s := _scene()
	var packs := {"armour": "plates", "drive": "engine", "top": "mast"}
	var rows := {}
	for row in Design.rows(s.w, 0, "mbt", packs):
		rows[row[0]] = row[1]
	var p: Dictionary = D.preview(s.w, 0, "mbt", packs)
	check_eq(rows["Packages"], HT.cost_text(p.price), "price")
	check_eq(rows["New vehicle"], HT.cost_text(R.build_cost(p.base_cost, "mbt", packs)), "with the vehicle")
	check_eq(rows["Refit time"], Finds.time_words(ceili(int(p.ticks) / 20.0)), "time")
	check_eq(rows["Speed"], "%d %%" % roundi(D.speed_percents(packs) / 100.0), "speed")
	check_eq(rows["Damage taken"], "%d %%" % int(CS7.PACKS.plates.taken), "damage taken")
	check_eq(rows["Sight"], "%d tiles" % (int(Content.unit("mbt").sight) + int(CS7.PACKS.mast.sight)), "sight")
	check(not rows.has("Heard within"), "a tank is not heard below ground")
	check_eq(rows["Rides the carrier"], "yes" if p.fits_carrier else "no", "carrier")
	var noise := Design.rows(s.w, 0, "a_mb_atlas", {}).filter(func(r): return r[0] == "Heard within")
	check_eq(noise.size(), 1, "a borer is heard")
	var quiet := Design.rows(s.w, 0, "a_mb_atlas", {"drive": "quiet"}).filter(func(r): return r[0] == "Heard within")
	check(noise[0][1] != quiet[0][1] and quiet[0][2] == "good", "and less with the quiet drive: %s, %s" % [noise[0][1], quiet[0][1]])
	var was: Array = SimWorld.Design13.bases().filter(func(b): return D.base_fits_carrier(b, {}))
	var lost := 0
	for base in was:
		for pid in D.offered(s.w, 0, base).get("top", []):
			if not D.base_fits_carrier(base, {"top": pid}):
				lost += 1
				check_eq(Design.rows(s.w, 0, base, {"top": pid}).filter(func(r): return r[0] == "Rides the carrier")[0].slice(1), ["no longer", "bad"], "%s with %s leaves the carrier" % [base, pid])
	check(lost > 0, "some package takes a vehicle off the carrier")


func test_every_vehicle_shows_its_page_without_raw_names_or_clashes() -> void:
	var s := _scene()
	var hud := _hud(s, Design.PAGE)
	var seen := 0
	for base in D.bases():
		var packs := {}
		var offered := D.offered(s.w, 0, base)
		for slot in CS7.slots_of(base):
			if not offered[slot].is_empty():
				packs[slot] = offered[slot].back()
		hud.set_meta(Design.META, {"tab": CS7.HULLS[base], "base": base, "packs": packs, "did": -1, "name": "", "typed": false})
		_redo(hud, s)
		check_eq(hud.hotkey_clashes, [], "no key twice for " + base)
		var p := Design.panel(hud)
		var text := _texts(p) + _texts(hud._card_grid if hud.get("_card_grid") != null else p)
		for raw in ["<null>", "%d", "%s", "a_mb_", "_", "Nil"]:
			check(not text.contains(raw), "'%s' on the page of %s" % [raw, base])
		check(D.name_error(s.w, 0, String(Design.state(hud, s.w).name)) == "", "%s has a name that can be saved: '%s'" % [base, Design.state(hud, s.w).name])
		check(p.get_combined_minimum_size().x <= 1012.0, "%s: the panel is not wider than the smallest canvas: %s" % [base, p.get_combined_minimum_size()])
		seen += 1
	check_eq(seen, CS7.HULLS.size(), "every vehicle was shown")
	_free(hud)


func test_the_page_lies_between_the_bar_and_the_card() -> void:
	var s := _scene()
	var hud := _hud(s, Design.PAGE)
	for size in [Vector2(1600, 900), Vector2(1280, 720), Vector2(1066, 600)]:
		hud.layer.root.size = size
		Glue.sync(hud)
		var p := Design.panel(hud)
		check(p.visible and p.position.y >= hud.TOP_H and p.position.x >= 0.0 and p.position.x + p.size.x <= size.x and p.position.y + p.size.y <= size.y - hud.BOTTOM_H, "at %s: %s %s" % [size, p.position, p.size])
	hud.bunker.page = "floor"
	Glue.sync(hud)
	check(not Design.panel(hud).visible, "gone on the floor's card")
	_free(hud)


func test_typing_a_name_does_not_build_the_card_again() -> void:
	var s := _scene()
	var hud := _hud(s, Design.PAGE)
	var before := _sigs(hud, s)
	_part(hud, s, "Pack_plates")
	before = _sigs(hud, s)
	_type(hud, s, "Hammer")
	check_eq(_sigs(hud, s), before, "the cursor stays in the field")
	check_eq(_press(hud, s, "Save").name, "Hammer", "and the order has the name")
	check(_sigs(hud, s) != before, "a saved design is new on the card")
	_free(hud)


func test_escape_closes_the_page_only() -> void:
	var s := _scene()
	var hud := _hud(s)
	_key(hud, s, KEY_Q, true)
	check_eq(hud.bunker.page, Design.PAGE, "Shift+Q opens it")
	Glue.sync(hud)
	check(Glue.input(hud, Orders.new()._key(KEY_ESCAPE)), "Escape is used up")
	check(hud.bunker.active and hud.bunker.page == "floor", "the bunker stays open")
	check(not Glue.input(hud, Orders.new()._key(KEY_ESCAPE)), "the next Escape is not ours")
	_key(hud, s, KEY_I, true)
	check_eq(hud.bunker.page, Refit.PAGE, "Shift+I opens the refits")
	check(Glue.input(hud, Orders.new()._key(KEY_ESCAPE)) and hud.bunker.page == "floor", "Escape closes them")
	_free(hud)


func test_the_factory_card_opens_the_page_and_lists_the_designs() -> void:
	var s := _scene()
	var pool: Dictionary = t._factory(s.w)
	var hud := _map(s, pool)
	var plain: int = hud._card_buttons.size()
	_press(hud, s, "Designs")
	check(Design.shown(hud) and not _btn(hud, "Save").is_empty(), "the page has the card: %s" % str(_titles(hud)))
	Glue.sync(hud)
	check(Design.panel(hud).visible, "and its panel")
	check(Glue.input(hud, Orders.new()._key(KEY_ESCAPE)) and not Design.shown(hud), "Escape closes it")
	_redo(hud, s)
	check_eq(hud._card_buttons.size(), plain, "the build list is back")
	t._design(s.w, "Bastion", "mbt", TANK)
	t._design(s.w, "Runner", "ifv", {"drive": "engine"})
	_redo(hud, s)
	var titles := _titles(hud)
	var tank_at := titles.find_custom(func(x): return String(x).begins_with(String(Content.unit("mbt").name).get_slice(" (", 0)))
	check(tank_at >= 0 and String(titles[tank_at + 1]).begins_with("Bastion | " + HT.cost_text(R.build_cost(Content.production("mbt").cost, "mbt", TANK))), "Bastion right after the tank, with its price: %s" % str(titles))
	var cmd := _press(hud, s, "Bastion")
	check_eq([cmd.type, cmd.item, cmd.design_id, cmd.building_id], ["queue_unit", "mbt", 1, int(pool.id)], "the order")
	check_eq(String(pool.queue[0].design.name), "Bastion", "in the queue")
	hud._rebuild_queue(pool)
	check(_texts(hud._queue_box).contains("Bastion"), "under its own name: " + _texts(hud._queue_box))
	hud.mv.selection = []
	Glue.sync(hud)
	_free(hud)


func test_a_build_list_shows_eight_designs_and_then_more() -> void:
	var s := _scene()
	var pool: Dictionary = t._factory(s.w)
	for i in 11:
		t._design(s.w, "Line %02d" % i, "mbt", PLATES if i % 2 == 0 else TANK)
	var hud := _map(s, pool)
	var shown := func(): return _titles(hud).filter(func(x): return String(x).begins_with("Line ")).size()
	check_eq(shown.call(), Design.SHOWN, "eight")
	_press(hud, s, "More Designs 1/2")
	check_eq(shown.call(), 3, "the other three")
	check(not _btn(hud, "Line 10").is_empty(), "with the last one")
	_press(hud, s, "More Designs 2/2")
	check(not _btn(hud, "Line 00").is_empty(), "and round again")
	s.w.factions[0].credits = 10
	_redo(hud, s)
	check(_btn(hud, "Line 00").btn.disabled and String(_btn(hud, "Line 00").btn.tooltip_text).contains("Unavailable: "), "no money: greyed with the reason")
	_free(hud)


# ================================================================ refits
func test_a_vehicle_is_refitted_from_its_card() -> void:
	var s := _scene()
	t._design(s.w, "Bastion", "mbt", TANK)
	t._design(s.w, "Runner", "ifv", {"drive": "engine"})
	var tank := _park(s.w, s.e, "mbt")
	var hud := _hud(s, "floor", [tank])
	check(String(_btn(hud, "Refit").btn.text).contains("standard"), "the button says what it is now")
	_press(hud, s, "Refit")
	check(_btn(hud, "Runner").is_empty(), "a design of another vehicle is not offered")
	_greyed(hud, "Back to Standard", "")
	_greyed(hud, "Cancel Refit", "")
	check(String(_btn(hud, "Bastion").btn.text).contains(HT.cost_text(R.cost_of(tank, TANK))), "with its price: " + _btn(hud, "Bastion").btn.text)
	var cmd := _press(hud, s, "Bastion")
	check_eq([cmd.type, cmd.vehicle_id, cmd.design_id, cmd.has("packs")], ["retrofit13_order", int(tank.id), 1, false], "the order")
	_greyed(hud, "Bastion", "")
	_run(s.w, 60, func(): return t._at_work(s.w, tank))
	_run(s.w, 50)
	check(Refit.unit_lines(s.w, tank, 0)[1].begins_with("Refit to Bastion: "), "the card counts: %s" % str(Refit.unit_lines(s.w, tank, 0)))
	_redo(hud, s)
	check_eq(_press(hud, s, "Cancel Refit").type, "retrofit13_cancel", "cancelled")
	check(R.job_of(s.w, int(tank.id)).is_empty(), "no job any more")
	_press(hud, s, "Bastion")
	_run(s.w, 900, func(): return not D.packs_of(tank).is_empty())
	check_eq(Refit.unit_lines(s.w, tank, 0), ["Packages: %s (Bastion)" % Design.pack_list(TANK)], "done, by name")
	_redo(hud, s)
	check_eq(_press(hud, s, "Back to Standard").packs, {}, "and back")
	_run(s.w, 900, func(): return D.packs_of(tank).is_empty())
	check_eq(Refit.unit_lines(s.w, tank, 0), ["Packages: standard"], "standard again")
	_free(hud)


func test_the_workshop_list_shows_places_bays_and_cancels_each() -> void:
	for full in [false, true]:
		var s := _scene(full)
		var units: Array = []
		for i in 3:
			units.append(_park(s.w, s.e, "a_recon_car", 0 if full or i < 2 else 1))
			t._order(s.w, s.e, units[i], PLATES)
		_run(s.w, 60, func(): return t._working(s.w, units) >= (3 if full else 1))
		var p := R.page(s.w, int(s.e.id), int(s.e.understrike_floors[0].id), 0)
		check_eq(Refit.shop_words(p), "3 of %d bays" % int(p.places) if full else "1 of 1 at work, 2 waiting", "the line")
		check_eq(Refit.floor_line(s.w, s.e, s.e.understrike_floors[0]), "Refits: " + Refit.shop_words(p), "also on the floor's card")
		var hud := _hud(s)
		_press(hud, s, "Refits")
		check(String(hud._card_title.text).contains(Refit.shop_words(p)), "and as the title: " + hud._card_title.text)
		var cancels: Array = hud._card_buttons.filter(func(r): return String(r.btn.text).begins_with("Cancel "))
		check_eq(cancels.size(), 3, "one Cancel for each")
		if not full:
			check(String(cancels[1].btn.text).contains("next in line") and String(cancels[2].btn.text).contains("1 before it"), "with the places: %s" % str(_titles(hud)))
		var id: int = cancels[2].cmd.vehicle_id
		_given(hud, s, "Cancel", func(): cancels[2].btn.pressed.emit())
		check(R.job_of(s.w, id).is_empty() and R.page(s.w, int(s.e.id), int(s.e.understrike_floors[0].id), 0).jobs.size() == 2, "that one is gone")
		_free(hud)


func test_a_pause_shows_its_reason_and_the_signature_holds_still() -> void:
	var s := _scene()
	var tank := _park(s.w, s.e, "mbt")
	t._start(s.w, s.e, tank, TANK)
	var hud := _hud(s, Refit.PAGE, [tank])
	var sig := _sigs(hud, s)
	_run(s.w, 40)
	check_eq(_sigs(hud, s), sig, "work going on builds no new card")
	var job := R.job_of(s.w, int(tank.id))
	check(Refit.job_line(job).contains("%d %%" % (int(job.percent) / 5 * 5)), "progress in steps of five: " + Refit.job_line(job))
	t._raid(s.w, s.e.understrike_floors[0])
	_run(s.w, 5)
	job = R.job_of(s.w, int(tank.id))
	check(String(job.why) != "" and Refit.unit_lines(s.w, tank, 0)[1].contains("stands still") and Refit.unit_lines(s.w, tank, 0)[1].contains(String(job.why)), "the reason: %s" % str(Refit.unit_lines(s.w, tank, 0)))
	_free(hud)


func test_on_the_map_the_designs_show_why_they_wait() -> void:
	var s := _scene()
	t._design(s.w, "Bastion", "mbt", TANK)
	var tank: Dictionary = s.w.entities[s.w.spawn_unit("mbt", 0, s.e.pos + Vector2(5, 5))]
	var hud := _map(s, tank)
	_press(hud, s, "Refit")
	_greyed(hud, "Bastion", Refit.ON_MAP)
	_greyed(hud, "Back to Standard", Refit.ON_MAP)
	check(String(_btn(hud, "Bastion").btn.text).contains(HT.cost_text(R.cost_of(tank, TANK))), "with the price")
	_press(hud, s, "Show Bunker")
	check_eq(hud.bunker.switch.entered, [int(s.e.id)], "the bunker opens")
	check(Glue.input(hud, Orders.new()._key(KEY_ESCAPE)), "Escape closes the page")
	_redo(hud, s)
	check(not _btn(hud, "Refit").is_empty() and _btn(hud, "Bastion").is_empty(), "the vehicle's orders are back")
	s.e.understrike_floors[0].room = {}
	_press(hud, s, "Refit")
	_greyed(hud, "Bastion", Refit.NO_SHOP)
	_greyed(hud, "Show Bunker", Refit.NO_SHOP)
	_free(hud)
	var man: Dictionary = s.w.entities[s.w.spawn_unit("rifleman", 0, s.e.pos + Vector2(5, 7))]
	hud = _map(s, man)
	check(_btn(hud, "Refit").is_empty(), "a rifleman has no refit")
	_free(hud)


# ================================================================ the other cards
func test_the_inspector_names_packages_and_the_enemy_only_what_is_seen() -> void:
	var s := _scene()
	var packs := {"armour": "plates", "drive": "engine"}
	var tank: Dictionary = s.w.entities[s.w.spawn_unit("mbt", 0, s.e.pos + Vector2(5, 5))]
	tank.design13 = {"packs": packs, "name": "Hammer"}
	check(Refit.insp_words(s.w, tank, 0).contains("Hammer") and Refit.insp_words(s.w, tank, 0).contains(CS7.PACKS.engine.name), "own: all, and the design's name")
	check_eq(Refit.hover_words(s.w, tank, 0), "", "no line over an own vehicle")
	tank.owner = 1
	var seen := D.seen(s.w, 0, tank)
	check(not seen.is_empty() and seen.size() < packs.size(), "something is hidden: %s" % str(seen))
	var words := Refit.hover_words(s.w, tank, 0)
	check(words.contains(CS7.PACKS.plates.name) and not words.contains(CS7.PACKS.engine.name) and not words.contains("Hammer"), "over an enemy: " + words)
	check_eq(Refit.insp_words(s.w, tank, 0), "\nFitted: " + Design.pack_list(seen), "the same in the inspector")
	check_eq(Refit.hover_words(s.w, null, 0) + Refit.hover_words(s.w, s.e, 1), "", "nothing over the ground or a building")
	tank.owner = 0
	var hud := _map(s, tank)
	var sig := _sigs(hud, s)
	tank.design13 = {"packs": PLATES, "name": "Hammer"}
	check(_sigs(hud, s) != sig, "other packages build the card anew")
	_free(hud)


func test_the_line_under_the_mouse_is_written_for_an_enemy() -> void:
	var s := _scene()
	var tank: Dictionary = s.w.entities[s.w.spawn_unit("mbt", 1, s.e.pos + Vector2(5, 5))]
	tank.design13 = {"packs": PLATES, "name": "Hammer"}
	var hud := _map(s, s.w.entities[s.w.spawn_unit("mbt", 0, s.e.pos + Vector2(8, 5))])
	var old = hud.mv
	var mv := HoverMV.new()
	mv._world = s.w
	mv.under = tank
	hud.mv = mv
	hud._refresh_hover()
	check(hud._hover_lbl.text.contains(CS7.PACKS.plates.name), "the plates one sees: '%s'" % hud._hover_lbl.text)
	mv.under = null
	hud._refresh_hover()
	check_eq(hud._hover_lbl.text, "", "nothing over the ground")
	hud.mv = old
	mv.free()
	_free(hud)


func test_the_borer_card_names_its_branch_and_why_it_is_lost() -> void:
	var s := _scene()
	var unit := _park(s.w, s.e, "a_mb_wraith")
	check_eq(Borer.branch_lines(s.w, unit), [], "none yet")
	unit.design13 = {"packs": {"branch": "deep_echo"}, "name": ""}
	check_eq(Borer.branch_lines(s.w, unit), ["Branch  ·  " + D.branch_words("deep_echo")], "name, new and old value")
	check(Borer.card(s.w, unit).lines.has("Branch  ·  " + D.branch_words("deep_echo")), "on its card")
	BT.new()._break(s.w, unit, "sensors")
	var why := String(D.branch_card(s.w, unit).why)
	check(why != "", "broken sensors take the Deep Echo away")
	check_eq(Borer.branch_lines(s.w, unit).slice(1), ["Branch lost for now, the old value counts. " + why], "and the card says why")
	var hud := _hud(s, Borer.PAGE, [unit])
	hud._insp_icon.texture = null
	Borer.inspect(hud, s.w)
	check(hud._insp_icon.texture != null, "with its own picture")
	check(String(hud._insp_info.text).contains("Deep Echo"), "and the branch in the inspector")
	_free(hud)
	check(Borer.lines(s.w, unit).has("Branch lost for now, the old value counts. " + why), "in its lines")


func test_a_mast_takes_a_vehicle_off_the_carriers_list() -> void:
	var s := _scene()
	var carrier := _park(s.w, s.e, "a_g13_carrier")
	var small := ""
	var top := ""
	for base in D.bases():
		for pid in D.offered(s.w, 0, base).get("top", []):
			if small == "" and D.base_fits_carrier(base, {}) and not D.base_fits_carrier(base, {"top": pid}):
				small = base
				top = pid
	var unit := _park(s.w, s.e, small)
	check(Freight.loadable(s.e, s.e.understrike_floors[0], carrier).has(unit), "%s rides" % small)
	unit.design13 = {"packs": {"top": top}, "name": ""}
	check(not Freight.loadable(s.e, s.e.understrike_floors[0], carrier).has(unit), "but not with %s" % top)


func test_the_borers_list_builds_a_design_on_the_floor_on_view() -> void:
	var s := _scene()
	t._design(s.w, "Whisper", "a_mb_wraith", {"drive": "quiet"})
	var hud := _hud(s, "borers")
	var rec := _btn(hud, "Whisper")
	if check(not rec.is_empty(), "the design stands in the list: %s" % str(_titles(hud))):
		check_eq([rec.cmd.item, rec.cmd.design_id, rec.cmd.get("floor_id", -1)], ["a_mb_wraith", 1, int(s.e.understrike_floors[0].id)], "with the floor")
		check_eq(rec.btn.disabled, s.w.preview_command(rec.cmd) != "", "live or greyed as the sim says")
	_free(hud)


# ================================================================ alerts
func test_every_event_has_one_line_and_a_jump() -> void:
	var s := _scene()
	var tank := _park(s.w, s.e, "mbt")
	var at := {"owners": [0], "building_id": int(s.e.id)}
	var job := at.merged({"vehicle_id": int(tank.id), "name": "Bastion"})
	var tpl := {"owners": [0], "job_id": 4, "name": "Fire base"}
	var plan := at.merged({"name": "Deep Fort"})
	var list := [
		{"type": "Design13Saved", "owners": [0], "design_id": 1, "name": "Bastion", "changed": false}, {"type": "Design13Deleted", "owners": [0], "design_id": 1, "name": "Bastion"},
		{"type": "Retrofit13Queued"}.merged(job), {"type": "Retrofit13Started", "paid": {"credits": 5}, "ticks": 9}.merged(job), {"type": "Retrofit13Paused", "why": "No power."}.merged(job),
		{"type": "Retrofit13Done"}.merged(job), {"type": "Retrofit13Cancelled", "refund": {"credits": 5}, "why": ""}.merged(job), {"type": "Retrofit13Lost", "paid": {"credits": 5}}.merged(job),
		{"type": "Blueprint13Copied"}.merged(plan), {"type": "Blueprint13Deleted", "owners": [0], "name": "Deep Fort"}, {"type": "Blueprint13Started", "mode": "now", "changed": 0}.merged(plan),
		{"type": "Blueprint13PartDone", "n": 1, "words": "B2: Storage"}.merged(plan), {"type": "Blueprint13Waits", "n": 1, "why": "No money."}.merged(plan),
		{"type": "Blueprint13Done", "built": 3, "skipped": 1}.merged(plan), {"type": "Blueprint13Stopped", "why": "cancelled"}.merged(plan),
		{"type": "Template13Placed", "template": SimWorld.Template13.list(s.w, 0)[0].id, "origin": Vector2i(20, 20), "rot": 0, "parts": 4, "cost": {}}.merged(tpl),
		{"type": "Template13Waits", "n": 1, "kind": "crew", "why": "No crew."}.merged(tpl), {"type": "Template13Skipped", "n": 1, "words": "Bunker", "why": "The ground is taken."}.merged(tpl),
		{"type": "Template13Done", "built": 3, "lost": 0, "skipped": [], "cancelled": false}.merged(tpl),
		{"type": "Reorg13Done", "owners": [0], "what": "split", "from": 1, "to": 2, "n": 3, "name": "Second"}, {"type": "Reorg13Done", "owners": [0], "what": "merge", "from": 1, "to": 2, "n": 3, "name": ""},
		{"type": "Reorg13Done", "owners": [0], "what": "transfer", "from": 1, "to": 2, "n": 3, "name": "Second"},
		{"type": "Reorg13RefitDone", "job_id": 1, "company_id": 2, "refitted": 4, "lost": 0, "skipped": 1}.merged(at)]
	var hud := _hud(s)
	for ev in list:
		var a := Refit.alert(s.w, ev)
		if not check(not a.is_empty(), "%s has a line" % ev.type):
			continue
		check(String(a.text).ends_with(".") and not String(a.text).contains("%") and not String(a.text).contains("null") and not String(a.text).contains(".."), "%s: %s" % [ev.type, a.text])
		hud._bunker_jump = {}
		hud.has_alert_pos = false
		Glue.on_event(hud, s.w, ev)
		check_eq(_alerts(hud).filter(func(x): return x.begins_with(String(a.text))).size(), 1, "one line: %s" % a.text)
		if ev.has("building_id"):
			check_eq(int(hud._bunker_jump.get("building_id", -1)), int(s.e.id), "%s jumps into the bunker" % ev.type)
			check(int(hud._bunker_jump.get("floor_id", -1)) >= 0, "to a floor")
		if String(ev.type).begins_with("Template13"):
			check(hud.has_alert_pos, "%s jumps to its place" % ev.type)
	check_eq(Refit._floor_of(s.w, list[11]), int(s.e.understrike_floors[1].id), "a part of B2 jumps to B2")
	var n: int = hud._alerts.size()
	Glue.on_event(hud, s.w, {"type": "Retrofit13Done", "owners": [1], "building_id": 1, "vehicle_id": 1, "name": ""})
	check_eq(hud._alerts.size(), n, "nothing about the other side's work")
	_free(hud)


func test_a_real_refit_says_queued_started_and_done_in_one_line() -> void:
	var s := _scene()
	t._design(s.w, "Bastion", "mbt", PLATES)
	var tank := _park(s.w, s.e, "mbt")
	var hud := _hud(s, Refit.PAGE, [tank])
	hud._alerts.clear()
	_press(hud, s, "Bastion")
	for ev in _run(s.w, 900, func(): return not D.packs_of(tank).is_empty()):
		Glue.on_event(hud, s.w, ev)
	var lines := _alerts(hud).filter(func(x): return x.contains(String(Content.unit("mbt").name)))
	check(lines.size() == 1 and lines[0].contains("is refitted: Bastion."), "the last line stands: %s" % str(_alerts(hud)))
	_free(hud)


# ================================================================ keys, pages, state
func test_the_floor_card_keeps_four_rows_at_125_percent() -> void:
	var s := _scene(true)
	var tank := _park(s.w, s.e, "mbt")
	for picked in [[], [tank]]:
		var hud := _hud(s, "floor", picked)
		var n: int = hud._card_buttons.filter(func(r): return r.btn.visible).size()
		check(n <= 24, "%d buttons with %d selected: %s" % [n, picked.size(), str(_titles(hud))])
		check_eq(_btn(hud, "Designs").is_empty(), not picked.is_empty(), "the floor's own pages only without a selection")
		check(not _btn(hud, "Refit").is_empty(), "the refit always")
		_free(hud)


func test_a_card_of_long_names_fits_its_height() -> void:
	var s := _scene()
	var pool: Dictionary = t._factory(s.w)
	for i in 9:
		t._design(s.w, "Wide Wagon Mark Nine 10%d" % i, "mbt", TANK)
	var hud := _map(s, pool)
	hud.layer.root.size = Vector2(1280, 720)
	hud._fit_card()
	var f: Font = UiKit.font(false)
	for rec in hud._card_buttons:
		if rec.btn.visible and String(rec.btn.text).begins_with("Wide"):
			var fs: int = rec.btn.get_theme_font_size("font_size")
			var room: float = rec.btn.custom_minimum_size.x - 12.0 - (28.0 if rec.btn.icon != null else 0.0)
			check(f.get_multiline_string_size(rec.btn.text, HORIZONTAL_ALIGNMENT_LEFT, room, fs).y <= rec.btn.custom_minimum_size.y, "'%s' at size %d" % [rec.btn.text, fs])
	_free(hud)


func test_a_page_on_the_unit_card_leaves_no_dead_buttons_behind() -> void:
	var s := _scene()
	var tank: Dictionary = s.w.entities[s.w.spawn_unit("mbt", 0, s.e.pos + Vector2(5, 5))]
	var hud := _map(s, tank)
	check(not hud.g2_cmd._recs.is_empty(), "the orders stand on the card")
	_press(hud, s, "Refit")
	check(hud.g2_cmd._recs.is_empty(), "and are forgotten with it")
	_free(hud)


func test_no_key_is_claimed_twice_on_any_page() -> void:
	var s := _scene(true)
	t._design(s.w, "Bastion", "mbt", TANK)
	t._design(s.w, "Whisper", "a_mb_wraith", {"drive": "quiet"})
	var tank := _park(s.w, s.e, "mbt")
	var mule := _park(s.w, s.e, "a_g13_carrier")
	var borer := _park(s.w, s.e, "a_mb_wraith")
	t._order(s.w, s.e, tank, PLATES)
	for picked in [[], [tank], [mule], [borer], [tank, borer]]:
		var hud := _hud(s, "floor", picked)
		for page in ["floor", "borers", Design.PAGE, Refit.PAGE, "borer", "stock"]:
			hud.bunker.page = page
			_redo(hud, s)
			check_eq(hud.hotkey_clashes, [], "%s with %d picked: %s" % [page, picked.size(), str(hud.hotkey_clashes)])
			for rec in hud._card_buttons:
				if rec.btn.disabled:
					check(not String(rec.btn.tooltip_text).ends_with("Unavailable: ") and String(rec.btn.tooltip_text).contains("Unavailable: "), "'%s' says why" % rec.btn.text)
		_free(hud)
	var on_map: Dictionary = s.w.entities[s.w.spawn_unit("a_mb_wraith", 0, s.e.pos + Vector2(5, 5))]
	for on in [on_map, t._factory(s.w), s.w.entities[s.w.spawn_unit("mbt", 0, s.e.pos + Vector2(8, 5))]]:
		var hud := _map(s, on)
		check_eq(hud.hotkey_clashes, [], "on the map: %s" % on.def)
		_press(hud, s, "Designs" if on.kind == "building" else "Refit")
		check_eq(hud.hotkey_clashes, [], "its page: %s" % on.def)
		_free(hud)


func test_the_pages_never_write_sim_state() -> void:
	var s := _scene()
	t._design(s.w, "Bastion", "mbt", TANK)
	var tank := _park(s.w, s.e, "mbt")
	t._start(s.w, s.e, tank)
	var before := var_to_str([s.w.sys_state, s.w.entities, s.w.factions])
	var hud := _hud(s, "floor", [tank])
	for page in ["floor", Design.PAGE, Refit.PAGE]:
		hud.bunker.page = page
		_redo(hud, s)
		Glue.sync(hud)
		Glue.inspect(hud, s.w)
		_sigs(hud, s)
	_part(hud, s, "Pack_plates")
	_type(hud, s, "Hammer")
	hud.bunker.page = Refit.PAGE
	hud.mv.under_switch.floor_view.picked = []
	_redo(hud, s)
	Glue.inspect(hud, s.w)
	check_eq(var_to_str([s.w.sys_state, s.w.entities, s.w.factions]), before, "nothing changed")
	_free(hud)
