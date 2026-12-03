extends "res://tests/test_base.gd"
## G12 slice 7b to 7g: soldier depth (sim/systems/depth12.gd, match config key `depth`).

const D = preload("res://sim/systems/depth12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_depth12.sav"
const T := 20   # ticks a second


func _match(on := true) -> SimWorld:
	var c := SimWorld.default_config()
	if on:
		c.depth = true
		c.sides[1].ai = false   # a quiet map: no enemy commander sending scouts into the base mid-test
	return SimWorld.new_match(c)


func _barracks(w: SimWorld, fid := 0) -> Dictionary:
	for b in w.buildings_of(fid):
		if D.is_facility(b):
			return b
	var hq: Dictionary = w.buildings_of(fid)[0]
	var id := w.spawn_building("barracks", fid, Vector2i(hq.cell) + Vector2i(0, int(hq.size) + 2), true)
	return w.entities[id]


func _beside(b: Dictionary, i: int) -> Vector2:
	return (b.pos as Vector2) + Vector2(float(b.size) * 0.5 + 1.0, float(i) - 1.0)


func _mid(w: SimWorld) -> Vector2:
	return Vector2(w.map.w, w.map.h) * 0.5


func _do(w: SimWorld, cmd: Dictionary) -> String:
	cmd["issuer"] = int(cmd.get("issuer", 0))
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
		w.step()
	return why


func test_off_keeps_nothing() -> void:
	var w := _match(false)
	var a := w.spawn_unit("rifleman", 0, _mid(w))
	for i in 60:
		w.step()
	check(not w.sys_state.has("depth12"), "no state without depth: true")
	check(not w.entities[a].has("s12"), "no new field on a soldier")
	check(D.info(w, w.entities[a]).is_empty(), "nothing in the inspector")
	check(_do(w, {"type": "train12", "unit_ids": [a], "course": "cqb"}).contains("off"), "orders are refused")
	var c := SimWorld.default_config()
	c.depth = "yes"
	check(SimWorld.validate_config(c).contains("depth"), "a depth value that is not true or false is a config error")
	var plain := SimWorld.new_match(SimWorld.default_config())
	var off := _match(false)
	for i in 100:
		plain.step()
		off.step()
	check_eq(off.state_hash(), plain.state_hash(), "a match without the key hashes as before")


func test_a_course_costs_takes_time_and_changes_shooting() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var far := w.spawn_unit("rifleman", 0, (b.pos as Vector2) + Vector2(20, 0))
	var before := int(w.factions[0].credits)
	check(_do(w, {"type": "train12", "unit_ids": [far], "course": "cqb"}) != "", "a soldier away from a barracks cannot start a course")
	check_eq(_do(w, {"type": "train12", "unit_ids": [a, far], "course": "cqb"}), "", "a soldier by the barracks can")
	check_eq(before - int(w.factions[0].credits), 40, "one trainee is paid for, not two")
	check_eq(String(D.busy(w, a)[0]), "cqb", "the soldier is on the course")
	check(not D.has_course(w, a, "cqb"), "and has not finished it yet")
	check(_do(w, {"type": "train12", "unit_ids": [a], "course": "marksmanship"}) != "", "no second course at the same time")
	for i in 31 * T:
		w.step()
	check(D.has_course(w, a, "cqb"), "after 30 seconds the course is done")
	check(D.busy(w, a).is_empty(), "and the soldier is free")
	var tgt := {"id": 9001, "kind": "unit", "pos": (w.entities[a].pos as Vector2) + Vector2(2, 0)}
	var tgt_far := {"id": 9002, "kind": "unit", "pos": (w.entities[a].pos as Vector2) + Vector2(9, 0)}
	var green := w.spawn_unit("rifleman", 0, w.entities[a].pos)
	D._st(w).rdy[green] = (D._st(w).rdy[a] as Array).duplicate()   # same readiness, so only the course differs
	var near_t := D.shot_mult(w, w.entities[a], {}, tgt)
	var near_g := D.shot_mult(w, w.entities[green], {}, tgt)
	check(near_t > near_g * 1.3, "trained soldier shoots better up close (%.2f against %.2f)" % [near_t, near_g])
	check(absf(D.shot_mult(w, w.entities[a], {}, tgt_far) - D.shot_mult(w, w.entities[green], {}, tgt_far)) < 0.001,
		"the close-quarters course does nothing at long range")
	check(D.info(w, w.entities[a]).has("Trained: Close quarters"), "the inspector lists the course")


func test_walking_away_cancels_a_course() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	_do(w, {"type": "train12", "unit_ids": [a], "course": "fieldcraft"})
	w.entities[a].pos = (b.pos as Vector2) + Vector2(25, 0)
	for i in 2 * T:
		w.step()
	check(D.busy(w, a).is_empty() and not D.has_course(w, a, "fieldcraft"), "the course is dropped, not finished")


func test_readiness_falls_in_a_fight_and_returns_at_a_bunk() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _mid(w))
	for i in 20 * T:
		w.entities[a].last_fired_tick = w.tick
		w.step()
	var tired := D.readiness(w, a)
	check(tired < 76.0, "twenty seconds of fighting costs readiness (%.1f)" % tired)
	var tgt := {"id": 9001, "kind": "unit", "pos": (w.entities[a].pos as Vector2) + Vector2(4.5, 0)}
	var m_tired := D.shot_mult(w, w.entities[a], {}, tgt)
	w.entities[a].pos = _beside(b, 0)
	w.entities[a].last_fired_tick = -100000
	var refreshed := false
	for i in 45 * T:
		w.step()
		for ev in w.events:
			refreshed = refreshed or (String(ev.type) == "Refreshed" and int(ev.id) == a)
	check(D.readiness(w, a) > 99.0, "forty-five seconds at a bunk restores it (%.1f)" % D.readiness(w, a))
	check(refreshed, "a full rest counts as a refresher")
	check(D.shot_mult(w, w.entities[a], {}, tgt) > m_tired, "a rested soldier shoots better than a tired one")


func test_threat_states_and_standing_to() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	for i in T:
		w.step()
	check_eq(D.threat_name(w, 0), "green", "no enemy near: green")
	var foe := w.spawn_unit("rifleman", 1, (b.pos as Vector2) + Vector2(float(b.size) * 0.5 + 11.0, 0))
	w.entities[foe].order = {"type": "hold"}
	for i in T:
		w.step()
	if w.entities.has(foe):
		check_eq(D.threat_name(w, 0), "amber", "enemy inside the outer line: amber")
		check_eq(int(w.entities[a].get("s12", 0)), 1, "defenders stand to")
		w.entities[foe].pos = (b.pos as Vector2) + Vector2(float(b.size) * 0.5 + 4.0, 0)
		for i in T:
			w.step()
		check_eq(D.threat_name(w, 0), "red", "enemy inside the inner line: red")
	if w.entities.has(foe):
		w.destroy(foe, "test")
	for i in 17 * T:
		w.step()
	check_eq(D.threat_name(w, 0), "amber", "fifteen quiet seconds: one step down")
	for i in 16 * T:
		w.step()
	check_eq(D.threat_name(w, 0), "green", "and then green")
	check(not w.entities[a].has("s12"), "defenders stand down")


func test_hardening_a_building() -> void:
	var w := _match()
	var b := _barracks(w)
	var hp := float(b.max_hp)
	var before := int(w.factions[0].credits)
	check_eq(_do(w, {"type": "harden12", "building_id": int(b.id)}), "", "harden accepted")
	check(absf(float(b.max_hp) - hp * 1.25) < 0.1, "a quarter more hit points")
	check_eq(before - int(w.factions[0].credits), 60, "costs 60 credits")
	check(_do(w, {"type": "harden12", "building_id": int(b.id)}).contains("Already"), "only once")


func test_breach() -> void:
	var w := _match()
	var eb: Dictionary = w.buildings_of(1)[0]
	var hp := float(eb.hp)
	var a := w.spawn_unit("rifleman", 0, (eb.pos as Vector2) + Vector2(float(eb.size) * 0.5 + 1.0, 0))
	var foe := w.spawn_unit("rifleman", 1, (eb.pos as Vector2) + Vector2(0, float(eb.size) * 0.5 + 1.0))
	check(_do(w, {"type": "breach12", "unit_ids": [a], "target": int(eb.id)}) != "", "an untrained soldier cannot breach")
	check_eq(_do(w, {"type": "kit12", "unit_ids": [a], "kit": "breacher"}), "", "breacher kit issued")
	check_eq(_do(w, {"type": "breach12", "unit_ids": [a], "target": int(eb.id)}), "", "now the breach goes in")
	check(float(eb.hp) <= hp - 119.0, "the building takes the charge (%.0f to %.0f)" % [hp, float(eb.hp)])
	if w.entities.has(foe):
		check(bool(w.entities[foe].pinned), "defenders around it are pinned")
	check(_do(w, {"type": "breach12", "unit_ids": [a], "target": int(eb.id)}) != "", "no second charge straight away")


func test_team_marks_a_target_for_everyone() -> void:
	var w := _match()
	var p := _mid(w)
	var sh := w.spawn_unit("rifleman", 0, p)
	var sp := w.spawn_unit("rifleman", 0, p + Vector2(1, 0))
	var other := w.spawn_unit("rifleman", 0, p + Vector2(0, 2))
	check_eq(_do(w, {"type": "team12", "unit_ids": [sh, sp]}), "", "team formed")
	check_eq(D.partner(w, sh), sp, "shooter knows the spotter")
	check_eq(D.partner(w, sp), sh, "spotter knows the shooter")
	check(_do(w, {"type": "team12", "unit_ids": [sh, other]}) != "", "a soldier is in one team at a time")
	var foe := w.spawn_unit("rifleman", 1, p + Vector2(9, 0))
	var free := w.spawn_unit("rifleman", 1, p + Vector2(40, 30))
	var solo := D.shot_mult(w, w.entities[other], {}, w.entities[foe])
	for i in T + 2:
		w.step()
		if D.marked(w, foe, 0):
			break
	if not w.entities.has(foe) or not w.entities.has(other):
		return
	check(D.marked(w, foe, 0), "the spotter marks the nearest enemy in sight")
	check(not D.marked(w, free, 0), "an enemy out of sight is not marked")
	var now := D.shot_mult(w, w.entities[other], {}, w.entities[foe])
	check(now > solo * 1.05, "every friendly shot at the marked enemy is better (%.3f against %.3f)" % [now, solo])
	var with_spotter := D.shot_mult(w, w.entities[sh], {}, w.entities[foe])
	w.entities[sp].pos = p + Vector2(0, 12)
	var alone := D.shot_mult(w, w.entities[sh], {}, w.entities[foe])
	check(with_spotter > alone * 1.15, "the shooter is better at long range with the spotter beside them")
	w.events.clear()
	w.destroy(sp, "test")
	D._events(w, D._st(w))
	check_eq(D.partner(w, sh), -1, "the team ends when one of them dies")


func test_kits_and_upgrades() -> void:
	var w := _match()
	_barracks(w)
	var a := w.spawn_unit("rifleman", 0, _mid(w))
	var tank := w.spawn_unit("a_mb_delver", 0, _mid(w) + Vector2(3, 3)) if not Content.unit("a_mb_delver").is_empty() else -1
	var far := {"id": 9001, "kind": "unit", "pos": _mid(w) + Vector2(9, 0)}
	var base := D.shot_mult(w, w.entities[a], {}, far)
	check_eq(_do(w, {"type": "kit12", "unit_ids": [a], "kit": "marksman"}), "", "marksman kit issued")
	check_eq(D.kit_of(w, a), "marksman", "kit recorded")
	check(D.shot_mult(w, w.entities[a], {}, far) > base * 1.09, "the kit helps at long range")
	check(_do(w, {"type": "kit12", "unit_ids": [a], "kit": "marksman"}) != "", "not issued twice")
	if tank >= 0:
		check(_do(w, {"type": "kit12", "unit_ids": [tank], "kit": "marksman"}) != "", "a vehicle takes no kit")
	var with_kit := D.shot_mult(w, w.entities[a], {}, far)
	check_eq(_do(w, {"type": "upgrade12", "upgrade": "optics"}), "", "optics bought")
	check(D.shot_mult(w, w.entities[a], {}, far) > with_kit * 1.04, "optics help every soldier")
	check(_do(w, {"type": "upgrade12", "upgrade": "optics"}).contains("Already"), "an upgrade is bought once")
	check_eq(D.dmg_mult(w, w.entities[a]), 1.0, "no armour yet")
	w.factions[0].credits = 1000
	check_eq(_do(w, {"type": "upgrade12", "upgrade": "armour"}), "", "body armour bought")
	check(absf(D.dmg_mult(w, w.entities[a]) - 0.9) < 0.001, "soldiers take a tenth less damage")
	if tank >= 0:
		check_eq(D.dmg_mult(w, w.entities[tank]), 1.0, "vehicles do not")


func test_learning_by_doing() -> void:
	var w := _match()
	var a := w.spawn_unit("rifleman", 0, _mid(w))
	var got := ""
	for n in 5:
		var foe := w.spawn_unit("rifleman", 1, _mid(w) + Vector2(8, 0))
		w.step()
		w.events.clear()
		w.emit("Damage", {"shooter": a, "target": foe, "amount": 999.0})
		w.destroy(foe, "test", 0)
		D._events(w, D._st(w))   # as Morale.tick does with the events of a tick
		for ev in w.events:
			if String(ev.type) == "CourseLearned" and int(ev.id) == a:
				got = String(ev.course) + "/" + String(ev.how)
	check(D.has_course(w, a, "marksmanship") or D.has_course(w, a, "cqb"), "five kills earn a course without paying (%s)" % got)


func test_save_and_load_keep_it() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	_do(w, {"type": "kit12", "unit_ids": [a], "kit": "signaller"})
	_do(w, {"type": "train12", "unit_ids": [a], "course": "breaching"})
	for i in 3 * T:
		w.step()
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	if not check(w2 != null, "loaded"):
		return
	check_eq(w2.state_hash(), w.state_hash(), "the loaded match is the same")
	check_eq(D.kit_of(w2, a), "signaller", "kit kept")
	check_eq(str(D.busy(w2, a)), str(D.busy(w, a)), "course in progress kept")
	for i in 40 * T:
		w.step()
		w2.step()
	check_eq(w2.state_hash(), w.state_hash(), "and both run on the same")
	check(D.has_course(w2, a, "breaching"), "the course finishes after loading")


## The orders card: a Soldiers page with a button per order; a button that cannot be used says why.
class StubHud:
	extends RefCounted
	var w: SimWorld
	var issued: Array = []
	var _card_buttons: Array = []
	var _card_title := Label.new()
	var _card_sig := ""
	var mv = null
	func _world():
		return w
	func _pf() -> int:
		return 0
	func _card_button(title: String, sub: String, _k: String, _x: String) -> Button:
		var b := Button.new()
		b.text = title + " / " + sub
		return b
	func _register_hotkey(_k, _b) -> void:
		pass
	func _issue(c: Dictionary) -> void:
		issued.append(c)
	func _refresh() -> void:
		pass


func test_soldiers_page_on_the_orders_card() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var hud := StubHud.new()
	hud.w = w
	var cmds = load("res://presentation/hud/g2_commands.gd").new()
	cmds.hud = hud
	cmds._ids = [a]
	cmds._combat = [a]
	cmds.page = "depth12"
	cmds._page_ids = [a]
	check(cmds.add_page([a]), "the Soldiers page builds")
	cmds.update_state(w)
	var by := {}
	for rec in cmds._recs:
		by[String(rec.g2)] = rec
	for k in ["d12_course_cqb", "d12_course_marksmanship", "d12_course_fieldcraft", "d12_course_breaching", "d12_kit_marksman",
			"d12_kit_breacher", "d12_kit_signaller", "d12_team", "d12_breach", "d12_harden", "d12_up_optics", "d12_up_armour", "d12_up_radios", "back"]:
		check(by.has(k), "button %s is on the page" % k)
	if not by.has("d12_team"):
		return
	check(not (by.d12_course_cqb.btn as Button).disabled, "a course can be started by the barracks")
	check((by.d12_team.btn as Button).disabled and String(by.d12_team.btn.tooltip_text).contains("two soldiers"), "Team is greyed out for one soldier and says why")
	check((by.d12_breach.btn as Button).disabled, "Breach is greyed out away from an enemy building")
	(by.d12_course_cqb.btn as Button).pressed.emit()
	check_eq(hud.issued.size(), 1, "pressing a button issues one order")
	check_eq(String(hud.issued[0].type), "train12", "the right order")
	var plain := _match(false)
	hud.w = plain
	cmds.page = "depth12"
	check(not cmds.add_page([a]), "no page in a match without soldier depth")
	for rec in by.values():
		(rec.btn as Button).free()
	hud._card_title.free()
