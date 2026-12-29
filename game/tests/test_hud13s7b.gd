extends "res://tests/hud13s4_base.gd"
## G13 slice 7, screens and controls, second half: the blueprint page, the templates on the map, the Reorganize page of a company. The card is the real Hud over
## stub views; clicks and keys are the real InputEvents, and every order a button gives goes into the simulation, whose answer the page then shows.

const TT = preload("res://tests/test_template13.gd")
const BT = preload("res://tests/test_blueprint13.gd")
const GT = preload("res://tests/test_reorg13.gd")
const Orders = preload("res://tests/test_orders13s2.gd")
const Glue = preload("res://presentation/hud/s7_hud13.gd")
const Plan = preload("res://presentation/hud/blueprint_page13.gd")
const Tpl = preload("res://presentation/hud/template_page13.gd")
const Reorg = preload("res://presentation/hud/reorg_page13.gd")
const View = preload("res://presentation/view/template_view13.gd")
const CompanyCard = preload("res://presentation/ui6/a/company_card.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const B := preload("res://sim/systems/blueprint13.gd")
const T := preload("res://sim/systems/template13.gd")
const G := preload("res://sim/systems/reorg13.gd")
const SURE := "Confirm: "   # the second press (finds_page13.confirm_btn)
const TICKS := {"Checks": "s7_plan_checks", "Ghost": "s7_tpl_checks", "Offer": "s7_offer_asks"}

var tt := TT.new()
var bt := BT.new()
var gt := GT.new()


class MapMV extends StubMV:
	var mouse := Vector2.ZERO
	func mouse_world() -> Vector2:
		return mouse
	func select_ids(ids: Array) -> void:
		selection = ids.duplicate()


# ---------------------------------------------------------------- helpers
## The real Hud on the map with `ids` selected, or in the bunker `e` on `page`.
func _open(w: SimWorld, ids: Array, e := {}, page := "floor") -> Object:
	var hud := _hud(w, e, page) if not e.is_empty() else _map(w)
	if not e.is_empty():
		var old: Node = hud.mv
		var mv := MapMV.new()
		mv._world = w
		mv.under_switch = old.under_switch
		hud.mv = mv
		hud.set_meta("stub_mv", mv)
		old.free()
	hud.mv.selection = ids.duplicate()
	hud.layer.root.size = Vector2(1600, 900)
	_again(hud, w)
	return hud


func _map(w: SimWorld) -> Object:
	var mv := MapMV.new()
	mv._world = w
	var hud = Hud.new()
	hud.set_meta("stub_mv", mv)
	hud.mv = mv
	hud.layer = preload("res://presentation/hud/scaled_layer.gd").new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = preload("res://presentation/hud/hud_theme.gd").make_theme()
	hud._build_ui()
	return hud


## What hud._refresh does for the card and the pages.
func _again(hud, w: SimWorld) -> void:
	if hud.bunker.active:
		hud._set_card("bunker", [hud.bunker.entrance()], w)
	else:
		var ents: Array = hud.mv.selection.filter(func(i): return w.entities.has(i)).map(func(i): return w.entities[i])
		if ents.is_empty():
			hud._set_card("none", [], w)
		else:
			hud._set_card_for(ents[0], ents, w)
	Glue.sync(hud)


func _find(hud, title: String) -> Button:
	return Orders.new()._starts(hud, title).get("btn")


func _titles(hud) -> Array:
	return hud._card_buttons.map(func(r): return String(r.btn.text).replace("\n", " | "))


## Presses the card's button; the order it gave goes through the sim. Returns the order or {}.
func _hit(hud, w: SimWorld, title: String) -> Dictionary:
	var b := _find(hud, title)
	if not check(b != null, "'%s' is on the card: %s" % [title, str(_titles(hud))]):
		return {}
	if title == SURE:
		hud.set_meta("s6_sure_at", -10000)   # not a double click
	check(not b.disabled, "'%s' is live: %s" % [title, String(b.tooltip_text).replace("\n", " ")])
	return _given(hud, w, title, func(): b.pressed.emit())


func _given(hud, w: SimWorld, what: String, act: Callable) -> Dictionary:
	var n: int = hud.mv.issued.size()
	act.call()
	if hud.mv.issued.size() == n:
		_again(hud, w)
		return {}
	check_eq(hud.mv.issued.size(), n + 1, "'%s' gives one order" % what)
	w.step()
	check_eq(rejected_reason(w.events), "", "the sim accepts '%s'" % what)
	_tell(hud, w)
	_again(hud, w)
	return hud.mv.issued.back()


func _tell(hud, w: SimWorld) -> void:
	for ev in w.events:
		Glue.on_event(hud, w, ev)


func _steps(hud, w: SimWorld, n: int) -> void:
	for i in n:
		w.step()
		_tell(hud, w)
	_again(hud, w)


func _press_key(hud, w: SimWorld, code: int, shift := false) -> Dictionary:
	return _given(hud, w, "key %d" % code, func(): hud._unhandled_input(Orders.new()._key(code, shift)))


func _esc(hud, w: SimWorld) -> bool:
	var used := Glue.input(hud, Orders.new()._key(KEY_ESCAPE))
	_again(hud, w)
	return used


func _mouse(hud, w: SimWorld, at: Vector2, button := MOUSE_BUTTON_LEFT) -> bool:
	hud.mv.mouse = at
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	var used := Glue.input(hud, ev)
	_again(hud, w)
	return used


## The ghosts one look later: LOOK_MS is over.
func _frame(hud) -> void:
	hud.get_meta(Tpl.META)["ms"] = int(hud.get_meta(Tpl.META).get("ms", 0)) - Tpl.LOOK_MS
	Glue.frame(hud)


func _node(hud, panel: String, name: String) -> Control:
	var p: Control = hud.layer.root.get_node_or_null(panel)
	return p.find_child(name, true, false) if p != null else null


func _row(hud, w: SimWorld, panel: String, name: String) -> void:
	var b = _node(hud, panel, name)
	if check(b is Button, "%s is on %s" % [name, panel]):
		b.pressed.emit()
		_again(hud, w)


func _texts(hud, panel: String) -> String:
	var p: Control = hud.layer.root.get_node_or_null(panel)
	if p == null or not p.visible:
		return ""
	return "\n".join(p.find_children("*", "", true, false).filter(func(l): return l is Label or l is Button).map(func(l): return String(l.text)))


func _grey(hud, title: String, why: String) -> void:
	var b := _find(hud, title)
	if check(b != null, "button '%s': %s" % [title, str(_titles(hud))]):
		check(b.disabled and String(b.tooltip_text).contains("Unavailable: " + why), "'%s' greyed with '%s': %s" % [title, why, String(b.tooltip_text).replace("\n", " ")])


func _asked(hud, what: String) -> int:
	return int(hud.get_meta(TICKS[what], 0))


func _clean(hud, where: String) -> void:
	check_eq(hud.hotkey_clashes, [], "%s: no key twice: %s" % [where, str(hud.hotkey_clashes)])
	for rec in hud._card_buttons:
		if rec.btn.disabled:
			check(String(rec.btn.tooltip_text).contains("Unavailable: ") and not String(rec.btn.tooltip_text).ends_with("Unavailable: "), "%s: '%s' says why" % [where, rec.btn.text])


func _end(hud) -> void:
	for h in [tt, bt, gt]:
		failures.append_array(h.failures)
		h.failures.clear()
	_free(hud)


## A match with a bunker of one floor.
func _plan_scene(extra := {}) -> Dictionary:
	var w: SimWorld = bt._new(extra)
	return {"w": w, "e": bt._fresh(w)}


## The same with a bunker of four floors, worth a copy.
func _full_scene() -> Dictionary:
	var w: SimWorld = bt._new()
	return {"w": w, "e": bt._model(w)}


## A match with an entrance on wide ground and two selected crews beside it.
func _tpl_scene(door := true) -> Dictionary:
	var w: SimWorld = tt._new()
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e: Dictionary = tt._door(w) if door else {}
	return {"w": w, "e": e, "crew": tt._crew(w, 2, (e.pos if door else hq.pos) + Vector2(5, 5))}


## A match with a bunker with a Workshop and two companies: one of two platoons, one small.
func _co_scene() -> Dictionary:
	var w: SimWorld = gt._reorg_world()
	var e: Dictionary = gt._shop(w, true)
	var big: Dictionary = gt._company(w, [["mbt", 3], ["rifle_squad", 15]], gt._near(e))
	var small: Dictionary = gt._company(w, [["rifle_squad", 3]], gt._near(e, Vector2i(-12, 6)))
	w.step()
	return {"w": w, "e": e, "big": big, "small": small}


func _ids(w: SimWorld, c: Dictionary) -> Array:
	return SimWorld.Companies.units_of(w, c)


# ---------------------------------------------------------------- off, enemy
func test_without_the_rule_nothing_of_it_shows() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var crew := w.spawn_unit("engineer", 0, e.pos + Vector2(5, 5))
	w.step()
	for hud in [_open(w, [crew]), _open(w, [int(e.id)]), _open(w, [], e)]:
		for title in ["Templates", "Use Blueprint", "Copy Blueprint", "Reorganize"]:
			check(_find(hud, title) == null, "no '%s': %s" % [title, str(_titles(hud))])
		hud.set_meta(Tpl.META, {"view": "list", "from": 0})
		_again(hud, w)
		Glue.frame(hud)
		check(not _esc(hud, w), "Escape is not ours")
		for p in [Plan.PANEL, Tpl.PANEL, Reorg.PANEL]:
			check(hud.layer.root.get_node_or_null(p) == null, "no panel %s" % p)
		_free(hud)


func test_an_enemy_shows_nothing_of_it() -> void:
	var s := _plan_scene({"sides": [{"faction": "human_a", "ai": false, "name": "A", "team": 0}, {"faction": "human_a", "ai": false, "name": "B", "team": 1}]})
	var w: SimWorld = s.w
	var theirs: Dictionary = bt._fresh(w, 1)
	var crew := w.spawn_unit("engineer", 1, theirs.pos + Vector2(4, 4))
	var co: Dictionary = gt._company(w, [["mbt", 2]], theirs.cell + Vector2i(9, 0), 1)
	w.step()
	for ids in [[int(theirs.id)], [crew], _ids(w, co)]:
		var hud := _open(w, ids)
		for title in ["Templates", "Use Blueprint", "Copy Blueprint", "Reorganize"]:
			check(_find(hud, title) == null, "no '%s' on an enemy's card" % title)
		check_eq(Plan.surface_sig(hud, w, theirs), "", "and nothing of it is read")
		hud._clear_card()
		Plan.add_surface_buttons(hud, theirs)
		Tpl.add_unit_buttons(hud, [crew])
		Reorg.add_unit_buttons(hud, _ids(w, co))
		check_eq(hud._card_buttons.size(), 0, "the pages refuse it themselves: %s" % str(_titles(hud)))
		_free(hud)


# ---------------------------------------------------------------- blueprints
func test_the_plan_page_opens_and_escape_closes_only_it() -> void:
	var s := _plan_scene()
	var hud := _open(s.w, [], s.e)
	_press_key(hud, s.w, KEY_B, true)
	check_eq(hud.bunker.page, Plan.PAGE, "Shift+B opens it")
	check(Plan.panel(hud) != null and Plan.panel(hud).visible, "its panel shows")
	check(_esc(hud, s.w), "Escape is used up")
	check(hud.bunker.active and hud.bunker.page == "floor" and not Plan.panel(hud).visible, "the bunker stays, the page is gone")
	check(not _esc(hud, s.w), "the next Escape is not ours")
	_end(hud)


func test_each_part_shows_state_mark_reason_and_price_of_the_sim() -> void:
	var s := _full_scene()
	var w: SimWorld = s.w
	w.factions[0].stage = 4
	var hud := _open(w, [], s.e, Plan.PAGE)
	var marks := {}
	bt._do(w, "blueprint13_copy", s.e, {"name": "Itself"})
	for bid in [B.list(w, 0)[0].id] + CS7.BUILT_IN.keys():
		Plan.pick(hud, bid)
		_again(hud, w)
		var seen: Dictionary = B.check(w, s.e, B.blueprint(w, 0, bid), [])
		for from in range(0, seen.parts.size(), Plan.SHOWN):
			Plan._put(hud, {"from": from})
			_again(hud, w)
			for row in seen.parts.slice(from, from + Plan.SHOWN):
				var b := _node(hud, Plan.PANEL, "Part_%d" % int(row.n))
				if not check(b != null, "part %d has a row" % int(row.n)):
					continue
				marks[row.state] = true
				check_eq((b.find_child("Words", true, false) as Label).text, "%d   %s" % [int(row.n), row.words], "its words")
				var right: String = (b.find_child("Right", true, false) as Label).text
				check(right.ends_with(Plan.STATE_WORDS[row.state]), "part %d says %s: %s" % [int(row.n), row.state, right])
				if not (row.cost as Dictionary).is_empty():
					check(right.contains(Plan.HT.cost_text(row.cost)), "and its price: %s" % right)
				if String(row.why) != "" and row.state != "there":
					check_eq((b.find_child("Why", true, false) as Label).text, String(row.why), "and why")
				check(b.find_children("*", "", true, false).any(func(c): return c is View.Mark and String(c.state) == String(row.state)), "and the mark of its state")
	check(marks.size() >= 3, "the plans show different states: %s" % str(marks.keys()))
	var words: Array = Plan.STATE_WORDS.values()
	check_eq(words.size(), Plan.STATE_WORDS.keys().size(), "every state has a word")
	for x in words:
		check_eq(words.count(x), 1, "'%s' stands for one state" % x)
	_clean(hud, "plan page")
	_end(hud)


func test_a_click_leaves_a_part_out_and_the_order_says_so() -> void:
	var s := _plan_scene()
	var w: SimWorld = s.w
	var hud := _open(w, [], s.e, Plan.PAGE)
	var bid: String = CS7.BUILT_IN.keys()[0]
	var full: Dictionary = B.check(w, s.e, B.blueprint(w, 0, bid), [])
	var last: Dictionary = full.parts.filter(func(r): return r.state in ["ready", "later"]).back()
	_grey(hud, "All Parts", "No part is left out.")
	Plan._put(hud, {"from": int(last.n) - 1})
	_again(hud, w)
	_row(hud, w, Plan.PANEL, "Part_%d" % int(last.n))
	var less: Dictionary = B.check(w, s.e, B.blueprint(w, 0, bid), [int(last.n)])
	check(less.cost != full.cost, "it is cheaper")
	check(String(_find(hud, "Build Now").text).contains(Plan.price(less.cost, less.most)), "the button shows it: %s" % _find(hud, "Build Now").text)
	check(_texts(hud, Plan.PANEL).contains("left out"), "the row says so")
	var cmd := _hit(hud, w, "Build Now")
	check_eq([cmd.type, cmd.building_id, cmd.blueprint_id, cmd.skip, cmd.now], ["blueprint13_go", int(s.e.id), bid, [int(last.n)], true], "the order")
	var job := B.job_of(w, int(s.e.id))
	check_eq(job.state[int(last.n) - 1], "skip", "the plan leaves it out")
	check(hud.get_meta(Plan.META).bid == null and hud.get_meta(Plan.META).skip == [int(last.n)], "the page shows the running plan")
	check(_texts(hud, Plan.PANEL).contains("Running plan: "), "and says so")
	_row(hud, w, Plan.PANEL, "Part_%d" % int(last.n))
	cmd = _hit(hud, w, "Change")
	check_eq([cmd.type, cmd.skip, cmd.now], ["blueprint13_change", [], true], "put back again")
	check(not B.job_of(w, int(s.e.id)).state.has("skip"), "the plan has it again")
	_end(hud)


func test_a_part_that_stands_cannot_be_left_out() -> void:
	var s := _full_scene()
	var w: SimWorld = s.w
	bt._do(w, "blueprint13_copy", s.e, {"name": "Itself"})
	var hud := _open(w, [], s.e, Plan.PAGE)
	Plan.pick(hud, B.list(w, 0)[0].id)
	_again(hud, w)
	_grey(hud, "Build Now", B.NOTHING)
	var there: Array = B.check(w, s.e, B.blueprint(w, 0, hud.get_meta(Plan.META).bid), []).parts.filter(func(r): return r.state == "there")
	if check(not there.is_empty(), "B1 stands"):
		_row(hud, w, Plan.PANEL, "Part_%d" % int(there[0].n))
		check_eq(hud.get_meta(Plan.META).skip, [], "it stays in")
		check(_node(hud, Plan.PANEL, "Note").text.contains("cannot be left out"), "and the page says why: %s" % _node(hud, Plan.PANEL, "Note").text)
	_end(hud)


func test_plan_only_change_and_cancel() -> void:
	var s := _plan_scene()
	var w: SimWorld = s.w
	var hud := _open(w, [], s.e, Plan.PAGE)
	_grey(hud, "Cancel Plan", Plan.NO_PLAN)
	_grey(hud, "Change", Plan.NO_PLAN)
	check_eq(_hit(hud, w, "Plan Only").now, false, "only kept")
	check(_texts(hud, Plan.PANEL).contains("nothing is ordered until you press Build Now"), "the page says so")
	_grey(hud, "Plan Only", Plan.NOT_AT_WORK)
	_grey(hud, "Change", Plan.NO_CHANGE)
	var cmd := _hit(hud, w, "Build Now")
	check_eq([cmd.type, cmd.now], ["blueprint13_change", true], "now it is built")
	_grey(hud, "Build Now", Plan.AT_WORK)
	Plan.pick(hud, CS7.BUILT_IN.keys()[1])
	_again(hud, w)
	_grey(hud, "Build Now", Plan.OTHER)
	Plan.pick(hud, null)
	_again(hud, w)
	var money := int(w.factions[0].credits)
	check_eq(_hit(hud, w, "Cancel Plan"), {}, "the first press only asks")
	check(_all_tips(hud).contains("no money comes back"), "what comes back: " + _all_tips(hud))
	check_eq(_hit(hud, w, SURE).get("type", ""), "blueprint13_cancel", "the second gives the order")
	check(B.job_of(w, int(s.e.id)).is_empty(), "the plan is gone")
	check(int(w.factions[0].credits) <= money, "no money came back")
	_end(hud)


func _all_tips(hud) -> String:
	return "\n".join(hud._card_buttons.map(func(r): return String(r.btn.text) + ": " + String(r.btn.tooltip_text)))


func test_a_waiting_plan_says_what_it_waits_for() -> void:
	var s := _plan_scene()
	var w: SimWorld = s.w
	var hud := _open(w, [], s.e, Plan.PAGE)
	w.factions[0].credits = 10
	_again(hud, w)
	check(_texts(hud, Plan.PANEL).contains("You are short of"), "what is missing stands there before the click")
	_hit(hud, w, "Build Now")
	_steps(hud, w, 60)
	var job := B.job_of(w, int(s.e.id))
	check(String(job.why) != "" and _texts(hud, Plan.PANEL).contains("It waits at part %d: %s" % [int(job.at), job.why]), "the reason on the page: %s" % job.why)
	hud.bunker.set_page(hud, "floor")
	_again(hud, w)
	check(String(_find(hud, "Use Blueprint").text).contains("waits"), "and on the floor's card: %s" % _find(hud, "Use Blueprint").text)
	_end(hud)


func test_a_copy_gets_the_typed_name_and_can_be_deleted() -> void:
	var s := _full_scene()
	var w: SimWorld = s.w
	var hud := _open(w, [], s.e, Plan.PAGE)
	_grey(hud, "Delete", "A built-in blueprint cannot be deleted.")
	var sig: String = hud._card_sig
	var edit: LineEdit = _node(hud, Plan.PANEL, "NameEdit")
	edit.text = "Deep Works"
	edit.text_changed.emit("Deep Works")
	_again(hud, w)
	check_eq(hud._card_sig, sig, "typing does not build the page anew")
	check_eq(_hit(hud, w, "Copy Bunker").name, "Deep Works", "the copy has the name")
	var mine: Array = B.list(w, 0).filter(func(b): return not b.built_in)
	check(mine.size() == 1 and hud.get_meta(Plan.META).bid == mine[0].id, "it is saved and chosen")
	check(_texts(hud, Plan.PANEL).contains("Deep Works"), "and in the list")
	hud.bunker.set_page(hud, "floor")
	_again(hud, w)
	var auto := _press_key(hud, w, KEY_V, true)
	check(auto.get("type", "") == "blueprint13_copy" and String(auto.name) != "", "Shift+V copies from the floor's card")
	_again(hud, w)
	check(not _find(hud, "Copy Blueprint").disabled, "a second copy gets a name of its own: %s" % _find(hud, "Copy Blueprint").tooltip_text)
	hud.bunker.set_page(hud, Plan.PAGE)
	_again(hud, w)
	Plan.pick(hud, int(mine[0].id))
	_again(hud, w)
	check_eq(_hit(hud, w, "Delete"), {}, "deleting asks first")
	check_eq(_hit(hud, w, SURE).get("type", ""), "blueprint13_delete", "and then does it")
	check(B.blueprint(w, 0, int(mine[0].id)).is_empty(), "then it is gone")
	_end(hud)


func test_twelve_copies_page_and_the_thirteenth_is_refused_in_words() -> void:
	var s := _full_scene()
	var w: SimWorld = s.w
	for i in CS7.BLUEPRINTS_MAX:
		check_eq(bt._do(w, "blueprint13_copy", s.e, {"name": "Copy %d" % i}), "", "copy %d" % i)
	var hud := _open(w, [], s.e, Plan.PAGE)
	var shown := func() -> int: return _node(hud, Plan.PANEL, "Left").get_children().filter(func(c): return c is Button).size()
	check_eq(shown.call(), Plan.SHOWN, "eight rows")
	_row(hud, w, Plan.PANEL, "MoreList")
	check_eq(shown.call(), CS7.BLUEPRINTS_MAX + CS7.BUILT_IN.size() - Plan.SHOWN, "and the rest after More")
	hud._update_card_state("bunker", [s.e], w)
	check(_find(hud, "Copy Bunker").disabled and String(_find(hud, "Copy Bunker").tooltip_text).contains("Unavailable: "), "no thirteenth: %s" % _find(hud, "Copy Bunker").tooltip_text)
	_end(hud)


func test_the_plan_is_checked_only_when_something_changed() -> void:
	var s := _plan_scene()
	var w: SimWorld = s.w
	var hud := _open(w, [], s.e, Plan.PAGE)
	var n := _asked(hud, "Checks")
	for i in 25:
		_again(hud, w)
	check_eq(_asked(hud, "Checks"), n, "25 refreshes ask nothing")
	w.step()
	_again(hud, w)
	check(_asked(hud, "Checks") <= n + 1, "nor does a tick")
	n = _asked(hud, "Checks")
	Plan.toggle(hud, B.blueprint(w, 0, CS7.BUILT_IN.keys()[0]).parts.size())
	_again(hud, w)
	check_eq(_asked(hud, "Checks"), n + 1, "a part left out asks once")
	w.factions[0].credits = 0
	_again(hud, w)
	check_eq(_asked(hud, "Checks"), n + 2, "an empty purse too")
	_steps(hud, w, Plan.CHECK_AGAIN)
	check(_asked(hud, "Checks") <= n + 6, "a hundred ticks later it was asked now and then: %d" % (_asked(hud, "Checks") - n))
	check(_asked(hud, "Checks") > n + 2, "and not never")
	_end(hud)


func test_the_surface_entrance_opens_the_plan() -> void:
	var s := _full_scene()
	var hud := _open(s.w, [int(s.e.id)])
	check(_find(hud, "Use Blueprint") != null and _find(hud, "Copy Blueprint") != null, "both buttons on the entrance: %s" % str(_titles(hud)))
	_clean(hud, "entrance")
	check_eq(_hit(hud, s.w, "Copy Blueprint").get("type", ""), "blueprint13_copy", "copied from outside")
	_end(hud)


# ---------------------------------------------------------------- templates
func test_the_preview_starts_at_the_best_place_and_follows_the_mouse() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	_press_key(hud, w, KEY_Q, true)
	check_eq(Tpl.view_of(hud), "list", "Shift+Q opens the templates")
	check(_texts(hud, Tpl.PANEL).contains("Works Yard") or _texts(hud, Tpl.PANEL).contains(String(CS7.TEMPLATES.works_yard.name)), "the list tells them")
	var hash := w.state_hash()
	_hit(hud, w, String(CS7.TEMPLATES.works_yard.name))
	var st: Dictionary = hud.get_meta(Tpl.META)
	var sites: Array = T.sites(w, 0, "works_yard", Tpl._around(hud, w))
	check(st.view == "place" and st.sites == sites and Tpl.origin_of(st) == sites[0].origin, "at the first suggested place")
	check_eq(w.state_hash(), hash, "nothing is in the match")
	var ghost := View.of(hud.mv)
	hud.mv.mouse = Vector2(Tpl.origin_of(st)) + Vector2(12.4, 9.7)
	_frame(hud)
	st = hud.get_meta(Tpl.META)
	check_eq(st.mid, Vector2i(hud.mv.mouse.floor()), "it follows the mouse")
	check(Rect2i(Tpl.origin_of(st), T.plan("works_yard", int(st.rot)).size).grow(-4).has_point(st.mid), "which holds it by its centre")
	ghost = View.of(hud.mv)
	check(ghost != null and ghost.visible and ghost.area.position == Tpl.origin_of(st), "and is drawn there")
	check_eq(ghost.parts.size(), T.plan("works_yard", int(st.rot)).parts.size(), "with every building")
	var n := _asked(hud, "Ghost")
	for i in 30:
		Glue.frame(hud)
		_again(hud, w)
	check(_asked(hud, "Ghost") <= n + 1, "a still mouse asks nothing: %d" % (_asked(hud, "Ghost") - n))
	n = _asked(hud, "Ghost")
	for i in 20:
		hud.mv.mouse += Vector2(1, 0)
		Glue.frame(hud)
	check(_asked(hud, "Ghost") <= n + 6, "a moving one not every frame: %d" % (_asked(hud, "Ghost") - n))
	_end(hud)


func test_turn_put_down_leave_out_move_and_pick_up() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	Tpl.choose(hud, "works_yard")
	_again(hud, w)
	var mid: Vector2i = hud.get_meta(Tpl.META).mid
	var rot := int(hud.get_meta(Tpl.META).rot)
	_press_key(hud, w, KEY_R)
	check_eq(int(hud.get_meta(Tpl.META).rot), (rot + 1) % 4, "R turns it")
	check_eq(hud.get_meta(Tpl.META).mid, mid, "around its middle")
	check(_mouse(hud, w, Vector2(mid) + Vector2(0.5, 0.5)), "the click is used up")
	check(not hud.get_meta(Tpl.META).held, "it is put down")
	hud.mv.mouse = Vector2(mid) + Vector2(20, 20)
	_frame(hud)
	check_eq(hud.get_meta(Tpl.META).mid, mid, "and stays there")
	var part: Dictionary = Tpl.look(hud).parts[0]
	_mouse(hud, w, Vector2(part.cell) + Vector2(0.5, 0.5))
	check_eq(hud.get_meta(Tpl.META).skip, [int(part.n)], "a click on a building leaves it out")
	check_eq(Tpl.look(hud).parts[0].state, "skip", "the ghost shows it")
	_mouse(hud, w, Vector2(part.cell) + Vector2(0.5, 0.5))
	check_eq(hud.get_meta(Tpl.META).skip, [], "the next puts it back")
	var size: Vector2i = T.plan("works_yard", int(hud.get_meta(Tpl.META).rot)).size
	_mouse(hud, w, Vector2(Tpl.origin_of(hud.get_meta(Tpl.META)) + size) + Vector2(2.5, 2.5))
	check_eq(hud.get_meta(Tpl.META).mid, Vector2i(hud.mv.mouse.floor()), "a click beside it moves it")
	_mouse(hud, w, hud.mv.mouse, MOUSE_BUTTON_RIGHT)
	check(hud.get_meta(Tpl.META).held, "the right button picks it up")
	_mouse(hud, w, hud.mv.mouse, MOUSE_BUTTON_RIGHT)
	check_eq(Tpl.view_of(hud), "list", "and once more puts it away")
	check_eq(hud.mv.issued.size(), 0, "no order was given by any of it")
	_end(hud)


func test_escape_and_stray_keys_never_reach_the_map() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	Tpl.choose(hud, "works_yard")
	_again(hud, w)
	Glue.frame(hud)
	for code in [KEY_S, KEY_A, KEY_H]:
		check(Glue.input(hud, Orders.new()._key(code)), "%s does not reach the crews" % OS.get_keycode_string(code))
	for code in [KEY_P, KEY_C, KEY_R, KEY_Q]:
		check(not Glue.input(hud, Orders.new()._key(code)), "%s goes on to the card or the map" % OS.get_keycode_string(code))
	check(_esc(hud, w) and Tpl.view_of(hud) == "list", "Escape: back to the list")
	check(View.of(hud.mv).visible, "the ghosts were there")
	Glue.frame(hud)
	check(not View.of(hud.mv).visible, "the ghosts are gone")
	check(_esc(hud, w) and Tpl.view_of(hud) == "", "Escape: closed")
	check_eq(hud.mv.selection, s.crew, "the crews stay selected")
	check(not _esc(hud, w), "the next Escape is not ours")
	_end(hud)


func test_confirm_places_what_the_ghost_shows_and_the_job_page_undoes_it() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	Tpl.choose(hud, "works_yard")
	Tpl._put(hud, {"held": false})
	_again(hud, w)
	var last: int = Tpl.look(hud).parts.back().n
	_row(hud, w, Tpl.PANEL, "Parts_%d" % int(Tpl.groups(Tpl.look(hud).parts)[0].ns[0]))
	var skip: Array = hud.get_meta(Tpl.META).skip.duplicate()
	check(not skip.is_empty() and last > 0, "a click on a row leaves its buildings out: %s" % str(skip))
	var st: Dictionary = hud.get_meta(Tpl.META)
	var seen: Dictionary = T.check(w, 0, "works_yard", Tpl.origin_of(st), int(st.rot), skip)
	check(String(_find(hud, "Confirm").text).contains(Plan.HT.cost_text(seen.cost)), "the price stands on the button")
	check(_texts(hud, Tpl.PANEL).contains(Plan.HT.cost_text_long(seen.cost)), "and on the panel")
	var cmd := _hit(hud, w, "Confirm")
	check_eq([cmd.type, cmd.template, cmd.origin, cmd.rot, cmd.unit_ids, cmd.skip], ["template13_place", "works_yard", Tpl.origin_of(st), int(st.rot), s.crew, skip], "the order")
	check_eq(Tpl.view_of(hud), "job", "its own page opens")
	var id := int(hud.get_meta(Tpl.META).job)
	_grey(hud, "Send Crew", "The selected crews work on it already.")
	for i in 3000:
		w.step()
		if T.jobs(w, 0)[0].parts.any(func(p): return p.state == "work") and i > 200:
			break
	_again(hud, w)
	var j := Tpl.job(hud, w, id)
	var want := Tpl.undo_money(w, 0, j)
	check(not want.is_empty(), "a foundation is paid for")
	check(_texts(hud, Tpl.PANEL).contains(Plan.HT.cost_text_long(want)), "what comes back stands there")
	check_eq(_hit(hud, w, "Cancel and Undo"), {}, "it asks first")
	check(_all_tips(hud).contains(Plan.HT.cost_text_long(want)), "with the money: " + _all_tips(hud))
	cmd = _hit(hud, w, SURE)
	check_eq([cmd.get("type", ""), cmd.get("job_id", -1), cmd.get("undo", false)], ["template13_cancel", id, true], "the second press")
	var got := {}
	for ev in w.events:
		if ev.type == "LedgerChanged" and int(ev.faction) == 0 and String(ev.cause).contains("cancel"):
			for k in ev.delta:
				got[k] = int(got.get(k, 0)) + int(ev.delta[k])
	for k in want:
		check_eq(got.get(k, 0), want[k], "%s comes back as shown (%s)" % [k, str(got)])
	_end(hud)


func test_a_refused_place_says_why_before_the_click() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	Tpl.choose(hud, "works_yard")
	Tpl._put(hud, {"held": false, "mid": Vector2i(1, 1)})
	_again(hud, w)
	Glue.frame(hud)
	var seen: Dictionary = Tpl.look(hud)
	check(String(seen.why) != "", "the corner of the map is no place")
	_grey(hud, "Confirm", String(seen.why))
	check(_texts(hud, Tpl.PANEL).contains(String(seen.why)), "the panel says it")
	check(View.of(hud.mv).bad and View.of(hud.mv).title == String(seen.why), "and the ghost")
	for p in seen.parts:
		if p.state == "no":
			check(_texts(hud, Tpl.PANEL).contains(String(p.why)), "each blocked building has its reason")
			break
	w.fog[0].explored.fill(0)
	Tpl._put(hud, {"key": ""})
	_again(hud, w)
	check(Tpl.look(hud).parts.all(func(p): return p.state != "ready"), "unexplored ground is not told to be free")
	_end(hud)


func test_a_template_around_an_entrance_sticks_to_it() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	Tpl.choose(hud, "ring_fort")
	_again(hud, w)
	hud.mv.mouse = s.e.pos + Vector2(4, -3)
	_frame(hud)
	check_eq(hud.get_meta(Tpl.META).mid, tt._mid(s.e), "near the entrance it lies around it")
	hud.mv.mouse = s.e.pos + Vector2(Tpl.SNAP + 4.0, 0)
	_frame(hud)
	check(hud.get_meta(Tpl.META).mid != tt._mid(s.e), "far from it it follows the mouse")
	check(_node(hud, Tpl.PANEL, "Body").find_children("Parts_*", "Button", true, false).size() <= Plan.SHOWN, "at most eight rows")
	_end(hud)
	var bare := _tpl_scene(false)
	hud = _open(bare.w, bare.crew)
	_press_key(hud, bare.w, KEY_Q, true)
	_grey(hud, String(CS7.TEMPLATES.ring_fort.name), Tpl.NO_DOOR)
	_end(hud)


func test_the_templates_close_with_the_crew_and_in_the_bunker() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	var hud := _open(w, s.crew)
	Tpl.choose(hud, "works_yard")
	_again(hud, w)
	Glue.frame(hud)
	check(View.of(hud.mv).visible, "the ghosts are drawn")
	hud.mv.selection = []
	_again(hud, w)
	check(Tpl.view_of(hud) == "" and not hud.layer.root.get_node(Tpl.PANEL).visible, "no crew, no page")
	Glue.frame(hud)
	check(not View.of(hud.mv).visible, "and no ghost")
	_end(hud)


func test_a_running_template_takes_another_crew() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	check_eq(tt._place(w, "works_yard", T.sites(w, 0, "works_yard", tt._mid(s.e))[0].origin, int(T.sites(w, 0, "works_yard", tt._mid(s.e))[0].rot), [s.crew[0]]), "", "placed with one crew")
	var hud := _open(w, [s.crew[1]])
	check(String(_find(hud, "Templates").text).contains("1 running"), "the crew's card counts it: %s" % _find(hud, "Templates").text)
	_press_key(hud, w, KEY_Q, true)
	_hit(hud, w, "Running: ")
	check_eq(_hit(hud, w, "Send Crew").get("unit_ids", []), [s.crew[1]], "the other crew is sent")
	check_eq(int(w.entities[s.crew[1]].get("fort_line", -1)), int(T.jobs(w, 0)[0].job_id), "and works on it")
	_clean(hud, "running template")
	_end(hud)


# ---------------------------------------------------------------- companies
func test_ticked_platoons_are_split_off_and_the_record_says_so() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	var cid := int(s.big.id)
	var hud := _open(w, _ids(w, s.big))
	_press_key(hud, w, KEY_Q, true)
	check_eq(int(hud.get_meta(Reorg.META).cid), cid, "Shift+Q opens the company's page: %s" % str(_titles(hud)))
	var pl: Array = G.page(w, cid, 0).platoons
	check(pl.size() >= 2, "it has two platoons")
	hud._update_card_state("units", [], w)
	check(_find(hud, "Split").disabled and String(_find(hud, "Split").tooltip_text).contains("Unavailable: "), "nothing ticked: %s" % _find(hud, "Split").tooltip_text)
	_grey(hud, "Move Platoon", Reorg.ONE_TICK)
	_row(hud, w, Reorg.PANEL, "Platoon_%d" % int(pl[1].id))
	var edit: LineEdit = _node(hud, Reorg.PANEL, "NameEdit")
	edit.text_changed.emit("Hammer")
	_again(hud, w)
	var cmd := _hit(hud, w, "Split")
	check_eq([cmd.type, cmd.company_id, cmd.platoons, cmd.name], ["reorg13_split", cid, [int(pl[1].id)], "Hammer"], "the order")
	check_eq(G.page(w, cid, 0).platoons.size(), pl.size() - 1, "one platoon fewer")
	check_eq(int(hud.get_meta(Reorg.META).cid), cid, "the page stays")
	var words := _texts(hud, Reorg.PANEL)
	check(words.contains("split off to") and words.contains("Hammer"), "the record: %s" % words)
	_end(hud)


func test_a_company_is_merged_and_a_platoon_moved() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	var hud := _open(w, _ids(w, s.big))
	Reorg.open(hud, int(s.big.id))
	var pl: Array = G.page(w, int(s.big.id), 0).platoons
	var small_pl: int = G.page(w, int(s.small.id), 0).platoons.size()
	Reorg.tick(hud, int(pl[1].id))
	_again(hud, w)
	_hit(hud, w, "Move Platoon")
	_clean(hud, "move")
	var why: String = pl[1].transfer.get(int(s.small.id), "")
	check_eq(why, "", "it fits")
	var before := _ids(w, s.big).size() + _ids(w, s.small).size()
	hud.get_meta(Reorg.META)
	_given(hud, w, "row", func(): (_node(hud, Reorg.PANEL, "Company_%d" % int(s.small.id)) as Button).pressed.emit())
	check_eq(hud.mv.issued.back().type, "reorg13_transfer", "a click on the row gives the order")
	check_eq(G.page(w, int(s.small.id), 0).platoons.size(), small_pl + 1, "the platoon came")
	_hit(hud, w, "Merge With")
	var cmd := _press_key(hud, w, KEY_Q)
	check_eq([cmd.get("type", ""), cmd.get("company_id", -1), cmd.get("to_company", -1)], ["reorg13_merge", int(s.big.id), int(s.small.id)], "merged by key")
	check_eq(int(hud.get_meta(Reorg.META).cid), int(s.small.id), "the page goes on with the company that took it in")
	check_eq(_ids(w, s.small).size(), before, "nobody is lost")
	check(_texts(hud, Reorg.PANEL).contains("came with"), "the record says it: %s" % _texts(hud, Reorg.PANEL))
	_grey(hud, "Merge With", Reorg.ONLY_ONE)
	check(_esc(hud, w) and int(hud.get_meta(Reorg.META).cid) < 0, "Escape closes the page")
	check(not hud.mv.selection.is_empty() and not _esc(hud, w), "and only the page")
	_end(hud)


func test_the_page_follows_a_merged_company_before_its_event_comes() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	var hud := _open(w, _ids(w, s.big))
	Reorg.open(hud, int(s.big.id))
	Reorg._put(hud, {"view": "merge"})
	check_eq(gt._do(w, gt._merge_cmd(s.big, s.small)), "", "merged")
	_again(hud, w)   # the card is refreshed first
	check_eq(int(hud.get_meta(Reorg.META).cid), int(s.small.id), "the page stays, with the other company")
	_tell(hud, w)
	_again(hud, w)
	check(hud.get_meta(Reorg.META).view == "main" and hud.mv.selection.size() == _ids(w, s.small).size(), "then all its people are selected")
	_end(hud)


func test_a_merge_that_does_not_fit_names_its_reason() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	var full: Dictionary = gt._company(w, [["rifle_squad", 60]], gt._near(s.e, Vector2i(0, 20)))
	w.step()
	var hud := _open(w, _ids(w, s.big))
	Reorg.open(hud, int(s.big.id))
	Reorg._put(hud, {"view": "merge"})
	_again(hud, w)
	hud._update_card_state("units", [], w)
	var why := ""
	for o in G.page(w, int(s.big.id), 0).others:
		if int(o.id) == int(full.id):
			why = String(o.merge)
	if check(why != "", "the full company has no room"):
		check(_all_tips(hud).contains("Unavailable: " + why), "on its button: %s" % why)
		check(_texts(hud, Reorg.PANEL).contains(why), "and in the list")
	_end(hud)


func test_a_company_is_refitted_from_its_page() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	var hud := _open(w, _ids(w, s.big))
	Reorg.open(hud, int(s.big.id))
	_hit(hud, w, "Refit Company")
	_grey(hud, "Refit", Reorg.NO_DESIGN)
	var did: int = gt._design(w, "Bastion", "mbt", {"armour": "plates"})
	_again(hud, w)
	var o: Dictionary = G.offer(w, 0, int(s.big.id), int(s.e.id), did)
	check_eq(o.error, "", "the sim would do it")
	check(_texts(hud, Reorg.PANEL).contains(Plan.HT.cost_text_long(o.cost)), "the price before the click: %s" % _texts(hud, Reorg.PANEL))
	var n := _asked(hud, "Offer")
	for i in 20:
		_again(hud, w)
	check_eq(_asked(hud, "Offer"), n, "twenty refreshes ask nothing")
	_hit(hud, w, "Come Back")
	check(_find(hud, "Stay Below") != null, "the switch")
	_hit(hud, w, "Stay Below")
	_clean(hud, "refit")
	var cmd := _hit(hud, w, "Refit 3 Vehicles")
	check_eq([cmd.get("type", ""), cmd.get("company_id", -1), cmd.get("building_id", -1), cmd.get("design_id", -1), cmd.get("back", false)],
		["reorg13_refit", int(s.big.id), int(s.e.id), did, true], "the order")
	var r: Dictionary = G.refit_of(w, int(s.big.id))
	_steps(hud, w, Reorg.PAGE_AGAIN)
	r = G.refit_of(w, int(s.big.id))
	check(not r.is_empty() and _texts(hud, Reorg.PANEL).contains(String(r.text)), "one line of progress: %s" % r.get("text", ""))
	check(String(CompanyCard.model(w, s.big).status).contains(String(r.text)), "and in the Forces panel: %s" % CompanyCard.model(w, s.big).status)
	_hit(hud, w, "Cancel Refit")
	check_eq(_hit(hud, w, SURE).get("type", ""), "reorg13_cancel", "the second press")
	check(G.refit_of(w, int(s.big.id)).is_empty(), "cancelled")
	_end(hud)


func test_the_forces_panel_opens_the_page() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	var hud := _open(w, [])
	var cm := CompanyCard.model(w, s.big)
	var card := CompanyCard.card(cm, true)
	Glue.add_company_card(hud, card, cm)
	var b: Button = card.box.find_child("Reorganize", true, false)
	if check(b != null, "Reorganize stands on the company's card"):
		b.pressed.emit()
		_again(hud, w)
		check(int(hud.get_meta(Reorg.META).cid) == int(s.big.id) and hud.layer.root.get_node(Reorg.PANEL).visible, "it selects the company and opens the page")
	card.box.free()
	_end(hud)


# ---------------------------------------------------------------- all pages
func test_every_panel_fits_between_the_bar_and_the_card() -> void:
	var s := _tpl_scene()
	var w: SimWorld = s.w
	for i in 9:
		bt._do(w, "blueprint13_copy", s.e, {"name": "A Long Blueprint Name %d" % i})
	var hud := _open(w, [], s.e, Plan.PAGE)
	for size in [Vector2(1600, 900), Vector2(1280, 720), Vector2(1066, 600)]:
		hud.layer.root.size = size
		for bid in CS7.BUILT_IN:
			Plan.pick(hud, bid)
			_again(hud, w)
			_inside(hud, Plan.PANEL, size)
			check(Plan.panel(hud).get_combined_minimum_size().y <= Plan.panel(hud).size.y, "%s at %s: %s in %s" % [bid, size, Plan.panel(hud).get_combined_minimum_size(), Plan.panel(hud).size])
	_end(hud)
	hud = _open(w, s.crew)
	for size in [Vector2(1600, 900), Vector2(1280, 720), Vector2(1066, 600)]:
		hud.layer.root.size = size
		for tpl in CS7.TEMPLATES:
			Tpl.choose(hud, tpl)
			_again(hud, w)
			_inside(hud, Tpl.PANEL, size)
			_clean(hud, tpl)
	_end(hud)


func _inside(hud, panel: String, size: Vector2) -> void:
	var p: Control = hud.layer.root.get_node(panel)
	check(p.visible and p.position.x >= 0.0 and p.position.y >= hud.TOP_H and p.position.x + p.size.x <= size.x and p.position.y + p.size.y <= size.y - hud.BOTTOM_H,
		"%s at %s: %s %s" % [panel, size, p.position, p.size])


func test_the_pages_never_write_sim_state() -> void:
	var s := _co_scene()
	var w: SimWorld = s.w
	gt._design(w, "Bastion", "mbt", {"armour": "plates"})
	var crew := w.spawn_unit("engineer", 0, s.e.pos + Vector2(5, 5))
	w.step()
	var before := var_to_str([w.sys_state, w.entities, w.factions])
	var hud := _open(w, [], s.e, Plan.PAGE)
	Glue.inspect(hud, w)
	Plan.toggle(hud, 2)
	_again(hud, w)
	_end(hud)
	hud = _open(w, [crew])
	for tpl in CS7.TEMPLATES:
		Tpl.choose(hud, tpl)
		_again(hud, w)
		Glue.frame(hud)
	_end(hud)
	hud = _open(w, _ids(w, s.big))
	Reorg.open(hud, int(s.big.id))
	for view in ["main", "merge", "refit"]:
		Reorg._put(hud, {"view": view})
		_again(hud, w)
	_end(hud)
	check(var_to_str([w.sys_state, w.entities, w.factions]) == before, "nothing in the match changed")


## A press in the moment the page closed itself (its crew or company is gone, the card not built again yet) does nothing and is no error.
func test_a_press_on_a_page_that_just_closed() -> void:
	var hud := Node.new()
	preload("res://presentation/hud/template_page13.gd").next_site(hud)
	preload("res://presentation/hud/template_page13.gd").toggle(hud, [0])
	preload("res://presentation/hud/reorg_page13.gd").tick(hud, 5)
	preload("res://presentation/hud/reorg_page13.gd")._back(hud)
	check_eq([preload("res://presentation/hud/template_page13.gd").view_of(hud), int(preload("res://presentation/hud/reorg_page13.gd").st_of(hud).cid)], ["", -1], "both stay closed")
	hud.free()
