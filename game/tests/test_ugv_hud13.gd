extends "res://tests/test_base.gd"
## G13 slice 8: the cards and buttons of the UGV Works, the UGV Bay and the drones (presentation/hud/ugv13_hud.gd) on the real Hud over a stub
## match view: every order of the contract has a button, every greyed button says the sim's reason, and an attack order that a drone without a
## link will not follow says so.

const Bay = preload("res://tests/test_ugv_bay13.gd")
const HudTheme = preload("res://presentation/hud/hud_theme.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const UHud = preload("res://presentation/hud/ugv13_hud.gd")
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const G4bInput = preload("res://presentation/view/g4b_input.gd")
const MatchView = preload("res://presentation/match_view.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const Bay13 = preload("res://sim/systems/ugv_bay13.gd")
const Tech13 = preload("res://sim/systems/ugv_tech13.gd")

const L := "a_ugv_l_picket"
const H := "a_ugv_h_picket"
const LB := "a_ugv_l_breaker"

var made := []     # huds and views to free


class StubG4b extends RefCounted:
	var armed := []
	func status_text() -> String:
		return ""
	func arm(m: String, p: Dictionary = {}) -> void:
		armed.append([m, p.duplicate(true)])


class StubG2 extends RefCounted:
	var said := []
	func status_text() -> String:
		return ""
	func flash(s: String, _secs := 2.5) -> void:
		said.append(s)


class StubFx extends RefCounted:
	func add_marker(_p, _c) -> void:
		pass


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	var selection: Array = []
	var issued: Array = []
	var g4b = StubG4b.new()
	var g2 = StubG2.new()
	var fx_layer = StubFx.new()
	func issue(cmd: Dictionary) -> Dictionary:
		issued.append(cmd)
		cmd.issuer = player_fid
		return _world.submit(cmd)


func _hud(w: SimWorld, pf := 0):
	var mv := StubMV.new()
	mv._world = w
	mv.world = w
	mv.player_fid = pf
	var hud = HudScript.new()
	hud.mv = mv
	hud.layer = ScaledLayer.new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = HudTheme.make_theme()
	hud._build_ui()
	mv.world_events.connect(hud._on_events)
	made.append_array([hud, mv])
	return hud


func _done() -> void:
	for n in made:
		n.free()
	made.clear()


## Shows the card of these entities, as a selection does.
func _show(hud, ents: Array) -> void:
	hud._set_card_for(ents[0], ents, hud._world())


func _rec(hud, name: String) -> Dictionary:
	for r in hud._card_buttons:
		if String(r.btn.name) == name:
			return r
	return {}


func _press(hud, name: String, ents: Array) -> Dictionary:
	var r := _rec(hud, name)
	if not check(not r.is_empty(), "there is a button %s" % name):
		return {}
	check(not r.btn.disabled, "%s can be pressed (%s)" % [name, r.get("reason", "")])
	var n: int = hud.mv.issued.size()
	r.btn.pressed.emit()
	hud._world().step()
	_show(hud, ents)
	return hud.mv.issued.back() if hud.mv.issued.size() > n else {}


func _bay_test():
	return Bay.new()


# ================================================================ build card
func test_build_card_offers_the_strike_buildings_to_modern_human_only() -> void:
	var h = _bay_test()
	var counts := {}
	for on in [true, false]:
		var w: SimWorld = h._field({"strike13": on})
		var e: Dictionary = w.entities[w.spawn_unit("engineer", 0, Vector2(40.5, 40.5))]
		var hud = _hud(w)
		var seen := []
		for cat in ["base", "military", "support"]:
			hud.g4b_cmd.pages.page = cat
			hud._card_sig = ""
			_show(hud, [e])
			for r in hud._card_buttons:
				if r.kind == "build":
					seen.append(String(r.def))
			counts[cat] = counts.get(cat, []) + [int(hud.g4b_cmd.pages.tabs[cat].text.get_slice(" ", 1))]
		for id in ["a_ugv_works", "a_ugv_bay"]:
			check_eq(seen.count(id), 1 if on else 0, "%s offered with the rule %s" % [id, on])
		w.factions[0].faction_def = "human_b"
		check_eq(UHud.extra_builds(w, 0), [], "nothing for another faction")
		_done()
	var extra := 0
	for cat in counts:
		extra += counts[cat][0] - counts[cat][1]
	check_eq(extra, UHud.extra_builds(h._field(), 0).size(), "the tabs count them: %s" % counts)
	check_eq(counts.military[0] - counts.military[1], 2, "Works and Bay under Military")


# ================================================================ Works
func test_production_page() -> void:
	var r: Array = _bay_test()._with_works(1)
	var w: SimWorld = r[0]
	var b: Dictionary = r[1]
	var hud = _hud(w)
	_show(hud, [b])
	for item in Ugv13.items():
		var rec := _rec(hud, "Ugv_" + String(item))
		check(not rec.is_empty(), "%s has a button" % item)
		check_eq(String(rec.get("reason", "")), w.preview_command({"type": "ugv_queue", "issuer": 0, "building_id": int(b.id), "item": item}), "%s: the sim's reason" % item)
	check(_rec(hud, "Ugv_" + H).btn.disabled and _rec(hud, "Ugv_" + H).reason.contains("level 3"), "the H hull says level 3")
	check_eq(String(_rec(hud, "UgvCancel").reason), "Nothing is being built.", "nothing to cancel")
	var cmd := _press(hud, "Ugv_" + L, [b])
	check_eq([cmd.type, cmd.item, int(cmd.building_id)], ["ugv_queue", L, int(b.id)], "queues one")
	w.run_ticks(5)
	_show(hud, [b])
	check(hud._card_title.text.contains("Line 1: Picket L"), "the title shows the line: %s" % hud._card_title.text)
	check_eq(_press(hud, "UgvCancel", [b]).get("line", -1), 0, "cancel takes it off the line")
	w.sys_state.ugv13.works[int(b.id)].lvl = 2
	w.sys_state.ugv13.works[int(b.id)].ln = [{"item": LB, "left": 500, "total": 500, "paid": {}, "auto": false}, {"item": L, "left": 500, "total": 500, "paid": {}, "auto": true}]
	w.sys_state.ugv13.works[int(b.id)].tgt[L] = 5
	_show(hud, [b])
	check(_rec(hud, "UgvCancel").btn.text.contains("Breaker L"), "it passes over the line that replaces a loss: %s" % _rec(hud, "UgvCancel").btn.text)
	w.sys_state.ugv13.works[int(b.id)].merge({"lvl": 1, "ln": [{}], "tgt": {}}, true)
	check_eq(_press(hud, "UgvPause", [b]).get("on"), true, "pause")
	check(hud._card_title.text.contains("Paused by order."), "the title says so")
	check(_rec(hud, "UgvPause").btn.text.begins_with("Resume"), "the button turns over")
	check_eq(_press(hud, "UgvPause", [b]).get("on"), false, "resume")
	check_eq(_press(hud, "UgvLevel", [b]).get("type"), "ugv_level", "level up")
	check(_rec(hud, "UgvLevel").btn.text.begins_with("Cancel level 2"), "then it offers the way back")
	check_eq(_press(hud, "UgvLevel", [b]).get("type"), "ugv_cancel_level", "cancel it")
	_done()


func test_fleet_targets_zero_to_twenty() -> void:
	var r: Array = _bay_test()._with_works(3)
	var w: SimWorld = r[0]
	var b: Dictionary = r[1]
	w.sys_state.ugv13.works[int(b.id)].off = 1
	var hud = _hud(w)
	hud.mv.selection = [int(b.id)]   # stays selected: the open page alone has to rebuild the card
	_show(hud, [b])
	_press(hud, "UgvFleet", [b])
	var name := "UgvTarget_" + L
	check_eq(int(_press(hud, name, [b]).count), 1, "one more")
	_press(hud, "UgvStep", [b])   # + 5
	for want in [6, 11, 16, 20, 20]:
		check_eq(int(_press(hud, name, [b]).count), want, "up to %d" % want)
	check(_rec(hud, name).btn.text.contains("target 20"), "the button shows it")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_rec(hud, name).btn.gui_input.emit(click)
	check_eq(int(hud.mv.issued.back().count), 15, "a right click goes the other way")
	w.step()
	_show(hud, [b])
	_press(hud, "UgvStep", [b])
	_press(hud, "UgvStep", [b])   # - 5
	for want in [10, 5, 0, 0]:
		check_eq(int(_press(hud, name, [b]).count), want, "down to %d" % want)
	_press(hud, "UgvBack", [b])
	check(not _rec(hud, "Ugv_" + L).is_empty(), "back on the production page")
	_done()


func test_upgrade_pages_hold_all_thirty() -> void:
	var r: Array = _bay_test()._with_works(1)
	var w: SimWorld = r[0]
	var b: Dictionary = r[1]
	var hud = _hud(w)
	_show(hud, [b])
	_press(hud, "UgvTech", [b])
	var seen := {}
	for i in 4:
		for rec in hud._card_buttons:
			var n := String(rec.btn.name)
			if n.begins_with("Research_"):
				var id := n.trim_prefix("Research_")
				seen[id] = true
				check_eq(String(rec.reason), w.preview_command({"type": "research", "issuer": 0, "project": id, "building_id": int(b.id)}), "%s: the sim's reason" % id)
				check(rec.btn.tooltip_text.contains(String(Strike13.def("research", id).desc)), "%s says what it does" % id)
		_press(hud, "UgvTab", [b])
	check_eq(seen.size(), 30, "27 tiers and 3 techs")
	check(_rec(hud, "Research_ugv_picket_armor_t2").reason.contains("Net kit"), "a later tier names the one before")
	check_eq(_press(hud, "Research_ugv_picket_armor_t1", [b]).get("project"), "ugv_picket_armor_t1", "starts it")
	w.run_ticks(300)
	_show(hud, [b])
	check(_rec(hud, "Research_ugv_picket_armor_t1").btn.text.contains("50%"), "half way: %s" % _rec(hud, "Research_ugv_picket_armor_t1").btn.text)
	check(hud._card_title.text.contains("50%"), "in the title too")
	check_eq(HudScript.G3bData.project_name("ugv_picket_armor_t1", "human_a"), "Picket armour 1: Net kit", "the stage panel knows its name")
	check_eq(_press(hud, "UgvTechCancel", [b]).get("cancel"), true, "cancel")
	w.factions[0].research.done.append("ugv_picket_armor_t1")
	_show(hud, [b])
	check(_rec(hud, "Research_ugv_picket_armor_t1").btn.text.contains("[done]"), "done")
	_done()


# ================================================================ Bay
func test_bay_card() -> void:
	var h = _bay_test()
	var r: Array = h._with_bay(2)
	var w: SimWorld = r[0]
	var b: Dictionary = r[2]
	h._fill(w, b, r[3], L, 3)
	h._fill(w, b, r[3], L, 2, true)
	var hud = _hud(w)
	_show(hud, [b])
	check(hud._card_title.text.contains("Ground floor 3/12") and hud._card_title.text.contains("Upper deck 2/32"), "title: %s" % hud._card_title.text)
	check(_rec(hud, "UgvSortie_").btn.text.contains("5 stored"), "five stored")
	check_eq(String(_rec(hud, "UgvSortie_breaker").reason), "No Breaker is stored here.", "no Breaker")
	check(_rec(hud, "UgvDeploy_none").reason.contains("60 tiles"), "no exit in reach")
	var x := w.spawn_building("a_understrike_entrance", 0, Vector2i(80, 40), true)
	_show(hud, [b])
	check(_rec(hud, "UgvDeploy_none").is_empty(), "a new exit appears on the open card")
	check_eq(_press(hud, "UgvAuto", [b]).get("on"), false, "auto return off")
	check_eq(_press(hud, "UgvIntake", [b]).get("on"), false, "new drones stay out")
	check_eq(int(_press(hud, "UgvDeploy_%d" % x, [b]).get("exit_id", -1)), x, "tunnel deploy")
	check(String(_rec(hud, "UgvDeploy_%d" % x).btn.text).begins_with("Tunnel: bunker\n") and String(_rec(hud, "UgvDeploy_%d" % x).btn.text).contains(" tiles, "), "the exit by its distance, not by a bare number: %s" % _rec(hud, "UgvDeploy_%d" % x).btn.text)
	check(_rec(hud, "UgvSortie_picket").btn.disabled, "they are on their way: greyed")
	check_eq(String(_rec(hud, "UgvLevel").reason), "The UGV Bay is at its highest level.", "no level 3")
	_done()


# ================================================================ drones
func test_drone_card() -> void:
	var h = _bay_test()
	var r: Array = h._with_bay(1)
	var w: SimWorld = r[0]
	var a: Dictionary = h._unit(w, L, 0, Vector2(48.5, 32.5))
	var c: Dictionary = h._unit(w, LB, 0, Vector2(49.5, 34.5))
	w.run_ticks(11)
	var hud = _hud(w)
	_show(hud, [a])
	if not check(not _rec(hud, "UgvSilent").is_empty() and not _rec(hud, "UgvHold").is_empty(), "a drone has its orders"):
		_done()
		return
	check(_rec(hud, "UgvBrace").is_empty() and _rec(hud, "UgvLoiter").is_empty(), "a Picket has no legs and no munitions")
	check(hud._card_title.text.contains("Link: good"), "link state: %s" % hud._card_title.text)
	for pair in [["UgvSilent", "Requires research: Silent Drive."], ["UgvFiber", "Requires research: Fiber-Optic Spool."]]:
		check_eq(String(_rec(hud, pair[0]).reason), pair[1], "%s greyed" % pair[0])
	check_eq(_press(hud, "UgvHold", [a]).get("on"), true, "stay put")
	check(_rec(hud, "UgvHold").btn.text.contains("stay put") and bool(a.ugv13.has("hold")), "shown and done")
	check_eq(_press(hud, "UgvHold", [a]).get("on"), false, "and back")
	_show(hud, [a, c])
	check_eq(String(_rec(hud, "UgvLoiter").reason), "Requires research: Loitering munitions.", "munitions greyed")
	check(hud._hotkeys.get("E") == _rec(hud, "UgvBrace").btn, "E braces, as it deploys a mortar")
	check(hud._card_buttons.all(func(x): return not String(x.btn.text).contains("Deploy")), "one button for it, not two")
	check_eq(_press(hud, "UgvBrace", [a, c]).get("on"), true, "brace")
	check(_rec(hud, "UgvBrace").btn.text.begins_with("Stow"), "then the button stows")
	h._give(w, ["ugv_breaker_weapon_t3", "ugv_picket_mobility_t2", "ugv_fiber_spool"])
	_show(hud, [a, c])
	_rec(hud, "UgvLoiter").btn.pressed.emit()
	check_eq(hud.mv.g4b.armed.map(func(x): return x[0]), ["ugv_loiter"], "the button arms the click")
	check_eq(_press(hud, "UgvSilent", [a, c]).get("type"), "ugv_silent", "Silent Drive")
	a.pos = Vector2(44.5, 32.5)
	w.run_ticks(1)
	_show(hud, [a, c])
	check_eq(_press(hud, "UgvFiber", [a, c]).get("on"), true, "cable")
	check_eq(_press(hud, "UgvHome", [a, c]).get("type"), "ugv_home", "home")
	check_eq(_press(hud, "UgvStore", [a, c]).get("type"), "ugv_store", "into the Bay")
	var tank: Dictionary = h._unit(w, "mbt", 0, Vector2(52.5, 42.5))
	_show(hud, [tank])
	check(hud._card_buttons.all(func(x): return not String(x.btn.name).begins_with("Ugv")), "a tank has none of these")
	_done()


func test_every_order_of_the_contract_has_a_button() -> void:
	var src := FileAccess.get_file_as_string("res://presentation/hud/ugv13_hud.gd") + FileAccess.get_file_as_string("res://presentation/view/g4b_input.gd")
	var n := 0
	for t in SimWorld.COMMANDS:
		if String(t).begins_with("ugv_"):
			n += 1
			check(src.contains('"%s"' % t), "%s can be given on the screen" % t)
	check_eq(n, 17, "orders of the drones, the Works and the Bay")


# ================================================================ orders on the map
func test_attack_without_a_link_says_why() -> void:
	var h = _bay_test()
	var r: Array = h._with_works(1)
	var w: SimWorld = r[0]
	var a: Dictionary = h._unit(w, L, 0, Vector2(48.5, 32.5))
	var far: Dictionary = h._unit(w, L, 0, Vector2(90.5, 32.5))
	w.run_ticks(30)
	check_eq(UHud.attack_text(w, 0, [int(a.id)]), "", "a linked one obeys")
	check_eq(UHud.attack_text(w, 0, [int(a.id), int(far.id)]), "This drone has no link (too far from a relay) and does not attack: it only returns fire.", "too far")
	far.jammed_until = w.tick + 100
	check(UHud.attack_text(w, 0, [int(far.id)]).contains("(jammed)"), "jammed")
	check(UHud.link_text(w, [a, far]) == "Drones: 1 linked, 1 without a link (jammed)", "card title: %s" % UHud.link_text(w, [a, far]))
	var mv := StubMV.new()
	UHud.attack_note(mv, w, 0, [int(a.id)])
	check_eq(mv.g2.said, [], "silent when all obey")
	UHud.attack_note(mv, w, 0, [int(far.id)])
	check_eq(mv.g2.said.size(), 1, "said on the screen")
	mv.free()
	var src := FileAccess.get_file_as_string("res://presentation/match_view.gd")
	check_eq(src.count('issue({"type": "attack", "unit_ids": units'), src.count("Ugv13Hud.attack_note(self"), "after both attack orders of the map")


func test_right_click_on_a_bay_drives_in() -> void:
	var h = _bay_test()
	var r: Array = h._with_bay(1)
	var w: SimWorld = r[0]
	var a: Dictionary = h._unit(w, L, 0, Vector2(48.5, 32.5))
	var tank: Dictionary = h._unit(w, "mbt", 0, Vector2(50.5, 32.5))
	w.run_ticks(11)
	var mv := StubMV.new()
	mv._world = w
	check(not UHud.smart(mv, w, 0, r[2], [int(tank.id)]), "a tank: not ours")
	check(not UHud.smart(mv, w, 0, r[1], [int(a.id)]), "the Works: an ordinary click")
	check(UHud.smart(mv, w, 0, r[2], [int(a.id), int(tank.id)]), "used")
	check_eq(mv.issued.map(func(c): return [c.type, c.unit_ids]), [["ugv_store", [int(a.id)]], ["move", [int(tank.id)]]], "the drone drives in, the tank moves there")
	h._fill(w, r[2], r[3], L, 12)
	check(UHud.smart(mv, w, 0, r[2], [int(a.id)]) and mv.g2.said == [Bay13.W_FULL], "a full Bay says so")
	mv.free()


func test_loiter_click() -> void:
	var h = _bay_test()
	var r: Array = h._with_works(3)
	var w: SimWorld = r[0]
	h._give(w, ["ugv_breaker_weapon_t3"])
	var b: Dictionary = h._unit(w, LB, 0, Vector2(48.5, 32.5))
	w.run_ticks(11)
	var mv := StubMV.new()
	mv._world = w
	mv.world = w
	var g = G4bInput.new()
	g.mv = mv
	g.mode = "ugv_loiter"
	g.unit_ids = [int(b.id)]
	check(g.status_text().begins_with("LOITERING"), "the hint line")
	check(g.on_left(Vector2(75.5, 32.5), false), "too far: the click is used")
	check_eq([g.mode, g.hint_text], ["ugv_loiter", "Out of range (20 tiles)."], "stays armed and says why")
	check(g.on_left(Vector2(60.5, 32.5), false), "in range")
	w.step()
	check_eq([g.mode, w.sys_state.ugv13.loiter.size()], ["", 2], "launched")
	mv.free()


func test_alerts() -> void:
	var r: Array = _bay_test()._with_bay(1)
	var w: SimWorld = r[0]
	var hud = _hud(w)
	hud._on_events([{"type": "UgvBayLost", "building_id": 5, "count": 7, "owner": 1}])
	check_eq(hud._alerts.size(), 0, "not the enemy's")
	hud._on_events([{"type": "UgvBayLost", "building_id": 5, "count": 7, "owner": 0}])
	check(hud._alerts.size() == 1 and hud._alerts[0].text.contains("7 drones"), "ours")
	hud._on_events([{"type": "UgvLinkLost", "id": 1, "owner": 0, "why": "jam"}, {"type": "UgvLinkLost", "id": 2, "owner": 0, "why": "jam"}])
	check_eq(hud._alerts.size(), 2, "a jammed swarm is one line")
	_done()
