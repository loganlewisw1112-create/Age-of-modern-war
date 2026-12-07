extends "res://tests/test_base.gd"
## G12 close-out (lane depth12): courses hold soldiers, vehicle upgrades, vehicle crews, the roll of honour screen,
## and the marks and badges overlay (built directly; MatchView hooks it in).

const D = preload("res://sim/systems/depth12.gd")
const S = preload("res://sim/systems/soldiers12.gd")
const A = preload("res://sim/systems/aar12.gd")
const RealismInfo = preload("res://presentation/ui6/realism_info.gd")
const EndScreen = preload("res://presentation/menu/end_screen.gd")
const Overlay = preload("res://presentation/view/depth12_overlay.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_depth12_close.sav"
const T := 20


func _match(depth := true, careers := false, seed := -1) -> SimWorld:
	var c := SimWorld.default_config()
	if seed >= 0:
		c.seed = seed
	if depth:
		c.depth = true
	if careers:
		c.careers = true
	c.sides[1].ai = false
	return SimWorld.new_match(c)


func _barracks(w: SimWorld, fid := 0) -> Dictionary:
	for b in w.buildings_of(fid):
		if D.is_facility(b):
			return b
	var hq: Dictionary = w.buildings_of(fid)[0]
	var id := w.spawn_building("barracks", fid, Vector2i(hq.cell) + Vector2i(0, int(hq.size) + 2), true)
	return w.entities[id]


func _factory(w: SimWorld, fid := 0) -> Dictionary:
	var hq: Dictionary = w.buildings_of(fid)[0]
	var id := w.spawn_building("motor_pool", fid, Vector2i(hq.cell) + Vector2i(int(hq.size) + 3, 0), true)
	return w.entities[id]


## The start base may already hold a vehicle factory; tests of the refusal take it away first.
func _no_factory(w: SimWorld, fid := 0) -> void:
	for b in w.buildings_of(fid).duplicate():
		if D.makes_vehicles(b):
			w.destroy(int(b.id), "test")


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


# ---------------------------------------------------------------- courses hold soldiers
func test_a_soldier_on_a_course_is_held_and_does_not_open_fire() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var ctl := w.spawn_unit("rifleman", 0, _beside(b, 2))
	check_eq(_do(w, {"type": "train12", "unit_ids": [a], "course": "marksmanship"}), "", "course started")
	check_eq(String(w.entities[a].order.type), "course12", "the soldier is held on the course")
	var start := int(D.busy(w, a)[3])
	var at: Vector2 = w.entities[a].pos
	w.spawn_unit("logistics_truck", 1, at + Vector2(5, 0))   # an enemy truck in plain sight: it does not shoot back
	for i in 6 * T:
		w.step()
	check(int(w.entities[a].get("last_fired_tick", -100000)) < start, "he does not open fire on his own")
	check(not D.busy(w, a).is_empty(), "and stays on the course")
	check((w.entities[a].pos as Vector2).distance_to(at) < 0.2, "and in his place")
	check(int(w.entities[ctl].get("last_fired_tick", -100000)) >= start, "a soldier beside him who is not on a course does open fire (control)")


func test_firing_drops_the_course_with_the_reason() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	_do(w, {"type": "train12", "unit_ids": [a], "course": "cqb"})
	w.entities[a]["last_fired_tick"] = w.tick   # he fires (return fire, or an order to attack)
	for i in T + 2:
		w.step()
	check(D.busy(w, a).is_empty() and not D.has_course(w, a, "cqb"), "the course is dropped, not finished")
	check_eq(str(D.dropped(w, a).slice(0, 2)), str(["cqb", "fired his weapon"]), "with the reason kept")
	check_eq(String(w.entities[a].order.type), "idle", "and he is free again")
	var shown := false
	for l in D.info(w, w.entities[a]):
		shown = shown or String(l).contains("Course dropped: Close quarters (fired his weapon)")
	check(shown, "the inspector shows the reason")
	var ev := false
	for e in w.event_log:
		ev = ev or (String(e.type) == "TrainingCancelled" and String(e.get("reason", "")) == "fired his weapon")
	check(ev, "and the event carries it")


func test_group_orders_leave_him_out_and_an_order_to_him_alone_ends_the_course() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var o := w.spawn_unit("rifleman", 0, _beside(b, 2))
	_do(w, {"type": "train12", "unit_ids": [a], "course": "fieldcraft"})
	var grp := {"type": "move", "issuer": 0, "unit_ids": [a, o], "target": _mid(w)}
	D.on_command(w, grp)
	check_eq(str(grp.unit_ids), str([o]), "a group order goes to the others only")
	check(not D.busy(w, a).is_empty(), "the soldier on the course stays on it")
	var own := {"type": "move", "issuer": 0, "unit_ids": [a], "target": _mid(w)}
	D.on_command(w, own)
	check_eq(str(own.unit_ids), str([a]), "an order to him alone goes through")
	check(D.busy(w, a).is_empty(), "and ends the course")
	check_eq(String(D.dropped(w, a)[1]), "ordered away", "with the reason")
	var plain := {"type": "move", "issuer": 0, "unit_ids": [o], "target": _mid(w)}
	D.on_command(w, plain)
	check_eq(str(plain.unit_ids), str([o]), "orders without trainees are left alone")


## The same through the match's own order queue (SimWorld._apply_due_commands calls D.on_command).
func test_live_group_order_leaves_him_out_and_an_order_to_him_alone_ends_the_course() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var o := w.spawn_unit("rifleman", 0, _beside(b, 2))
	check_eq(_do(w, {"type": "train12", "unit_ids": [a], "course": "fieldcraft"}), "", "course started")
	var at: Vector2 = w.entities[a].pos
	var o_at: Vector2 = w.entities[o].pos
	var far := _mid(w)
	check_eq(_do(w, {"type": "move", "unit_ids": [a, o], "target": far}), "", "a group move is accepted")
	for i in 2 * T:
		w.step()
	check(not D.busy(w, a).is_empty(), "the soldier on the course stays on it")
	check_eq(String(w.entities[a].order.type), "course12", "and keeps his hold")
	check((w.entities[a].pos as Vector2).distance_to(at) < 0.2, "and his place")
	check((w.entities[o].pos as Vector2).distance_to(far) < o_at.distance_to(far) - 0.5, "the other soldier walks off")
	var held := false
	for e in w.event_log:
		held = held or (String(e.type) == "CourseHeld" and (e.get("ids", []) as Array).has(a))
	check(held, "the match says who was held back")
	check_eq(_do(w, {"type": "move", "unit_ids": [a], "target": far}), "", "an order to him alone is accepted")
	check(D.busy(w, a).is_empty() and not D.has_course(w, a, "fieldcraft"), "and ends the course")
	check_eq(str(D.dropped(w, a).slice(0, 2)), str(["fieldcraft", "ordered away"]), "with the reason")
	for i in 2 * T:
		w.step()
	check((w.entities[a].pos as Vector2).distance_to(at) > 0.5, "and he goes")


func test_a_finished_course_frees_the_soldier() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	_do(w, {"type": "train12", "unit_ids": [a], "course": "fieldcraft"})
	for i in 26 * T:
		w.step()
	check(D.has_course(w, a, "fieldcraft"), "course finished")
	check_eq(String(w.entities[a].order.type), "idle", "and the hold is lifted")


# ---------------------------------------------------------------- vehicle upgrades
func test_vehicle_upgrades() -> void:
	var w := _match()
	_barracks(w)
	var tank := w.spawn_unit("mbt", 0, _mid(w))
	var foe := w.spawn_unit("mbt", 1, _mid(w) + Vector2(8, 0))
	var man := w.spawn_unit("rifleman", 0, _mid(w) + Vector2(0, 3))
	w.factions[0].credits = 5000
	_no_factory(w)
	check(_do(w, {"type": "upgrade12", "upgrade": "applique"}).contains("vehicle factory"), "a vehicle upgrade needs a vehicle factory")
	_factory(w)
	var shot := D.shot_mult(w, w.entities[tank], {}, w.entities[foe])
	check_eq(_do(w, {"type": "upgrade12", "upgrade": "applique"}), "", "add-on armour bought")
	check(absf(D.dmg_mult(w, w.entities[tank]) - 0.85) < 0.001, "vehicles take 15% less damage")
	check_eq(D.dmg_mult(w, w.entities[man]), 1.0, "soldiers do not")
	check_eq(D.dmg_mult(w, w.entities[foe]), 1.0, "nor the other side's vehicles")
	check(_do(w, {"type": "upgrade12", "upgrade": "applique"}).contains("Already"), "bought once")
	check_eq(_do(w, {"type": "upgrade12", "upgrade": "thermals"}), "", "thermal sights bought")
	check(absf(D.shot_mult(w, w.entities[tank], {}, w.entities[foe]) / shot - 1.1) < 0.001, "vehicles shoot 10% better")
	var man_shot := D.shot_mult(w, w.entities[man], {}, w.entities[foe])
	check_eq(_do(w, {"type": "upgrade12", "upgrade": "smoke"}), "", "smoke dischargers bought")
	var before := D.shot_mult(w, w.entities[foe], {}, w.entities[tank])
	w.emit("Damage", {"shooter": foe, "target": tank, "amount": 1.0})
	D.on_tick(w)
	check(absf(D.shot_mult(w, w.entities[foe], {}, w.entities[tank]) / before - 0.6) < 0.001, "a hit vehicle screens itself: shots at it 40% worse")
	check(String(", ".join(D.info(w, w.entities[tank]))).contains("Smoke screen up"), "the inspector shows the screen")
	check(String(", ".join(D.info(w, w.entities[tank]))).contains("Add-on armour"), "and what the vehicle carries")
	w.tick += 9 * T
	check(absf(D.shot_mult(w, w.entities[foe], {}, w.entities[tank]) - before) < 0.001, "the screen lasts 8 seconds")
	w.emit("Damage", {"shooter": foe, "target": tank, "amount": 1.0})
	D.on_tick(w)
	check(absf(D.shot_mult(w, w.entities[foe], {}, w.entities[tank]) - before) < 0.001, "and does not fire again before it reloads")
	check(absf(D.shot_mult(w, w.entities[man], {}, w.entities[foe]) - man_shot) < 0.001, "soldiers' shooting is unchanged by vehicle upgrades")


# ---------------------------------------------------------------- vehicle crews
func test_crews_are_named_stable_and_only_on_crewed_human_vehicles() -> void:
	var w := _match(false, true, 101)
	var tank := w.spawn_unit("mbt", 0, _mid(w))
	var heli := w.spawn_unit("a_attack_heli", 0, _mid(w) + Vector2(3, 0))
	var c1 := S.crew(w, w.entities[tank])
	if not check(not c1.is_empty(), "a tank has a crew"):
		return
	check_eq(str(S.crew_roles("mbt")), str(["commander", "gunner", "driver"]), "commander, gunner and driver")
	check_eq(str(S.crew(w, w.entities[tank])), str(c1), "the same crew every time")
	check(String(c1.crew[0][1]).begins_with("Sgt "), "the commander is a sergeant on a new tank (%s)" % String(c1.crew[0][1]))
	var hc := S.crew(w, w.entities[heli])
	check(not hc.is_empty() and String(hc.crew[0][0]) == "pilot" and String(hc.crew[0][1]).begins_with("Capt "), "a gunship has a pilot with an officer's title")
	var w2 := _match(false, true, 202)
	var t2 := w2.spawn_unit("mbt", 0, _mid(w2))
	check(str(S.crew(w2, w2.entities[t2]).crew) != str(c1.crew) or t2 != tank, "another seed gives another crew")
	for d in ["a_drone_recon", "g71_ugv_mg", "rifleman", "a_aerostat"]:
		if not Content.unit(d).is_empty():
			check(S.crew_roles(d).is_empty(), "%s has no crew" % d)
	for id in Content.table("units"):
		if String(Content.unit(String(id)).get("faction", "")) == "machine" and not S.crew_roles(String(id)).is_empty():
			check(false, "machine %s has a crew" % id)
	var off := _match(false, false)
	var t3 := off.spawn_unit("mbt", 0, _mid(off))
	check(S.crew(off, off.entities[t3]).is_empty(), "no crew names with named soldiers off")
	var lines := RealismInfo.lines(w, w.entities[tank])
	check(not lines.is_empty() and String(lines[0]).contains(String(c1.crew[0][1])) and String(lines[0]).contains("commander"),
		"the inspector leads with the commander (%s)" % (String(lines[0]) if not lines.is_empty() else "-"))
	check(lines.size() > 1 and String(lines[1]).begins_with("Crew: ") and String(lines[1]).contains("driver"), "then the rest of the crew")


func test_vehicle_kills_and_a_notable_crew_on_the_fallen_roll() -> void:
	var w := _match(false, true)
	var tank := w.spawn_unit("mbt", 0, _mid(w))
	var plain := w.spawn_unit("mbt", 0, _mid(w) + Vector2(0, 4))
	var foe := w.spawn_unit("rifleman", 1, _mid(w) + Vector2(6, 0))
	w.step()
	w.emit("Damage", {"shooter": tank, "target": foe, "amount": 50.0})
	w.destroy(foe, "test")
	S.on_tick(w)
	check_eq(S.veh_kills(w, tank), 1, "the kill counts to the tank")
	check_eq(S.kills(w, tank), 0, "not as a soldier")
	var cr := S.crews(w, 0)
	check(cr.size() == 1 and int(cr[0].id) == tank, "the crew is on the side's crew roll")
	w.sys_state.soldiers12.veh[tank] = [4, 1, 1]
	var lead := String(S.crew_of(w, tank, "mbt", 1)[0][1])
	w.events = []
	w.destroy(tank, "test")
	w.destroy(plain, "test")
	S.on_tick(w)
	var f := S.fallen(w, 0)
	if not check_eq(f.size(), 1, "the notable crew is on the fallen roll, the plain one is not"):
		return
	check(String(f[0].name).begins_with(lead) and String(f[0].name).contains("and crew"), "under the commander's name (%s)" % String(f[0].name))
	check_eq((f[0].crew as Array).size(), 3, "with all three of the crew")
	check_eq(int(f[0].kills), 4, "and their kills")
	check(not w.sys_state.soldiers12.veh.has(tank), "and off the living record")


func test_save_and_load_keep_crews_upgrades_and_holds() -> void:
	var w := _match(true, true)
	var b := _barracks(w)
	_factory(w)
	w.factions[0].credits = 5000
	var tank := w.spawn_unit("mbt", 0, _mid(w))
	var foe := w.spawn_unit("rifleman", 1, _mid(w) + Vector2(6, 0))
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	_do(w, {"type": "upgrade12", "upgrade": "smoke"})
	_do(w, {"type": "train12", "unit_ids": [a], "course": "breaching"})
	w.emit("Damage", {"shooter": tank, "target": foe, "amount": 50.0})
	w.destroy(foe, "test")
	S.on_tick(w)
	w.emit("Damage", {"shooter": foe, "target": tank, "amount": 1.0})
	D.on_tick(w)
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	if not check(w2 != null, "loaded"):
		return
	check_eq(w2.state_hash(), w.state_hash(), "the loaded match is the same")
	check_eq(S.veh_kills(w2, tank), 1, "crew kills kept")
	check_eq(str(D.upgrades_of(w2, 0)), str(["smoke"]), "vehicle upgrade kept")
	check_eq(str(w2.sys_state.depth12.smoke.get(tank)), str(w.sys_state.depth12.smoke.get(tank)), "smoke screen kept")
	check_eq(str(D.busy(w2, a)), str(D.busy(w, a)), "course with its start tick kept")
	check_eq(String(w2.entities[a].order.type), "course12", "the hold kept")
	for i in 40 * T:
		w.step()
		w2.step()
	check_eq(w2.state_hash(), w.state_hash(), "and both run on the same")


# ---------------------------------------------------------------- the Soldiers page, the roll screen, the overlay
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


func test_soldiers_page_sells_vehicle_upgrades() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	_no_factory(w)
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
	for k in ["d12_up_applique", "d12_up_smoke", "d12_up_thermals", "d12_up_optics"]:
		check(by.has(k), "button %s is on the page" % k)
	if not by.has("d12_up_smoke"):
		return
	check((by.d12_up_smoke.btn as Button).disabled and String(by.d12_up_smoke.btn.tooltip_text).contains("vehicle factory"),
		"greyed out without a vehicle factory, and says why")
	(by.d12_up_thermals.btn as Button).disabled = false
	(by.d12_up_thermals.btn as Button).pressed.emit()
	check(hud.issued.size() == 1 and String(hud.issued[0].upgrade) == "thermals", "the button issues the upgrade order")


func test_roll_of_honour_screen() -> void:
	var w := _match(true, true)
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var c := w.spawn_unit("rifleman", 0, _beside(b, 2))
	var tank := w.spawn_unit("mbt", 0, _mid(w))
	w.step()
	w.sys_state["soldiers12"] = {"car": {a: [4, 1, 1]}, "fallen": [], "veh": {tank: [2, 1, 0]}}
	w.sys_state.depth12.tr[c] = {"c": ["cqb"], "k": 0}
	w.sys_state.depth12.kit[c] = "signaller"
	var dead := w.spawn_unit("rifleman", 0, _mid(w) + Vector2(3, 3))
	w.sys_state.soldiers12.car[dead] = [6, 1, 2]
	w.events = []
	w.destroy(dead, "test")
	S.on_tick(w)
	var rep := A.report(w, 0)
	var h: Dictionary = rep.get("honours", {})
	if not check(not h.is_empty(), "the report carries the roll of honour when named soldiers are on"):
		return
	check_eq((h.living as Array).size(), 2, "the soldier with kills and the trained one are listed")
	var an := String(S.career(w, w.entities[a]).name)
	check(String(h.living[0].name) == an and int(h.living[0].kills) == 4, "most kills first")
	check(String(", ".join(h.living[1].courses)).contains("Close quarters") and String(h.living[1].kit) == "Signaller kit", "courses and kit shown")
	check_eq((h.crews as Array).size(), 1, "the crew with kills is listed")
	check_eq((h.fallen as Array).size(), 1, "the fallen are listed")
	check(A.report(_match(false, false), 0).get("honours") == null, "no roll without named soldiers")
	var e = EndScreen.new()
	e.setup({"won": true, "clock": rep.clock, "report": rep})
	var btn = e.find_child("RollButton", true, false)
	if not check(btn != null, "the end screen has a Roll of honour button"):
		e.free()
		return
	var r = e.open_roll(h)
	check(r != null and r.find_child("RollBox", true, false) != null, "it opens the roll screen")
	var text := ""
	for n in r.find_children("*", "Label", true, false):
		text += String(n.text) + "\n"
	for want in ["ROLL OF HONOUR", "SOLDIERS", "CREWS", "THE FALLEN", an, "signaller kit"]:
		check(text.contains(want), "the screen shows %s" % want)
	check(text.contains(String(h.crews[0].name)), "the crew's commander is named")
	check(text.contains(String(h.fallen[0].name)), "the fallen soldier is named")
	e.free()


class StubRunner:
	extends RefCounted
	var task_id := -1


class StubLayer:
	extends RefCounted
	var lod := 0
	var vis_units: Array = []
	var vis_sp := PackedVector2Array()


class StubView:
	extends RefCounted
	var _world
	var entity_layer
	var player_fid := 0
	var _runner = StubRunner.new()


func test_overlay_marks_and_badges() -> void:
	var w := _match()
	var b := _barracks(w)
	var a := w.spawn_unit("rifleman", 0, _beside(b, 0))
	var t := w.spawn_unit("rifleman", 0, _beside(b, 2))
	var foe := w.spawn_unit("rifleman", 1, _mid(w))
	var other := w.spawn_unit("rifleman", 1, _mid(w) + Vector2(2, 0))
	w.sys_state.depth12.tr[a] = {"c": ["cqb", "marksmanship"], "k": 0}
	w.sys_state.depth12.kit[a] = "signaller"
	_do(w, {"type": "train12", "unit_ids": [t], "course": "breaching"})
	var team := int(w.factions[0].get("team", 0))
	w.sys_state.depth12.marks[foe] = [team, w.tick + 100]
	var mv := StubView.new()
	mv._world = w
	var el := StubLayer.new()
	el.vis_units = [w.entities[a], w.entities[t], w.entities[foe], w.entities[other]]
	el.vis_sp = PackedVector2Array([Vector2(100, 100), Vector2(140, 100), Vector2(300, 200), Vector2(340, 200)])
	mv.entity_layer = el
	var ov = Overlay.new()
	ov.setup(mv)
	var it: Array = ov.items()
	var marks: Array = []
	var tags: Array = []
	var bars := 0
	for x in it:
		if String(x.kind) == "mark":
			marks.append(int(x.id))
		elif String(x.kind) == "badge" and int(x.id) == a:
			tags.append(String(x.text))
		elif String(x.kind) == "course" and int(x.id) == t:
			bars += 1
	check_eq(str(marks), str([foe]), "one marker, over the marked enemy only")
	check_eq(str(tags), str(["MK", "CQ", "RD"]) if (D.courses_of(w, a)[0] == "marksmanship") else str(["CQ", "MK", "RD"]), "course badges, then the kit badge")
	check_eq(bars, 1, "a progress bar over the soldier on a course")
	for x in it:
		if String(x.kind) == "mark":
			check((x.at as Vector2).y < 200.0, "the marker sits above the enemy")
	el.lod = 2
	check(ov.items().is_empty(), "nothing at far zoom")
	el.lod = 0
	mv._world = _match(false)
	check(ov.items().is_empty(), "nothing with soldier depth off")
	ov.free()
