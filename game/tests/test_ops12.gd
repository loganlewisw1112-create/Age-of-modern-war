extends "res://tests/test_base.gd"
## G12 slice 8: special operations missions in every mode (sim/systems/ops12.gd, match config key `ops`).

const O = preload("res://sim/systems/ops12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_ops12.sav"
const T := 20


func _match(on := true) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	if on:
		c.ops = true
	return SimWorld.new_match(c)


func _do(w: SimWorld, cmd: Dictionary) -> String:
	cmd["issuer"] = int(cmd.get("issuer", 0))
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
		w.step()
	return why


## An open spot some way out from side 0's base, towards the middle.
func _spot(w: SimWorld) -> Vector2i:
	var hq: Dictionary = w.buildings_of(0)[0]
	var mid := Vector2(w.map.w, w.map.h) * 0.5
	var d := (mid - (hq.pos as Vector2)).normalized()
	return Vector2i((hq.pos as Vector2) + d * 22.0)


func _party(w: SimWorld, at: Vector2, n := 3) -> Array:
	var ids := []
	for i in n:
		ids.append(w.spawn_unit("rifleman", 0, at + Vector2(float(i), 0.0)))
	return ids


func _run(w: SimWorld, mid: int, secs: int) -> Dictionary:
	for i in secs * T:
		w.step()
		for m in O.record(w, 0):
			if int(m.id) == mid:
				return m
	return {}


func test_off_keeps_nothing() -> void:
	var w := _match(false)
	var ids := _party(w, Vector2(_spot(w)))
	for i in 60:
		w.step()
	check(not w.sys_state.has("ops12"), "no state without ops: true")
	check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [40, 40]}).contains("off"), "orders are refused")
	check_eq(O.line(w, int(ids[0])), "", "nothing on the unit card")
	var c := SimWorld.default_config()
	c.ops = "yes"
	check(SimWorld.validate_config(c).contains("ops"), "an ops value that is not true or false is a config error")
	var plain := SimWorld.new_match(SimWorld.default_config())
	var again := SimWorld.new_match(SimWorld.default_config())
	for i in 100:
		plain.step()
		again.step()
	check_eq(again.state_hash(), plain.state_hash(), "a match without the key hashes as before")


func test_refusals() -> void:
	var w := _match()
	var s := _spot(w)
	var ids := _party(w, Vector2(s) + Vector2(-10, 0), 3)
	var one := [ids[0]]
	var tank := w.spawn_unit("a_mb_delver", 0, Vector2(s) + Vector2(-10, 3))
	var own: Dictionary = w.buildings_of(0)[0]
	check(_do(w, {"type": "ops12_start", "unit_ids": one, "kind": "recon", "target": [s.x, s.y]}).contains("at least"), "one soldier is not a party")
	check(_do(w, {"type": "ops12_start", "unit_ids": [ids[0], tank], "kind": "recon", "target": [s.x, s.y]}).contains("at least"), "a vehicle does not count")
	check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "ambush", "target": [s.x, s.y]}) != "", "unknown mission kind")
	check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "raid", "target_id": int(own.id)}).contains("enemy"), "own building is no raid target")
	check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [-3, 5]}).contains("off the map"), "point off the map")
	var wall := w.spawn_building("generator", 1, s, true)
	if wall >= 0:
		check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "sabotage", "target_id": wall}).contains("produces"), "sabotage needs a producing building")
	w.factions[0].credits = 0
	check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [s.x, s.y]}) != "", "a mission costs credits")


func test_raid_destroys_and_party_returns() -> void:
	var w := _match()
	var s := _spot(w)
	var bid := w.spawn_building("barracks", 1, s, true)
	var hp0 := float(w.entities[bid].hp)
	var home := Vector2(s) + Vector2(-12, 0)
	var ids := _party(w, home, 3)
	var before := int(w.factions[0].credits)
	check_eq(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "raid", "target_id": bid}), "", "raid accepted")
	check_eq(before - int(w.factions[0].credits), int(O.rules().raid.cost), "paid once")
	check_eq(O.missions(w, 0).size(), 1, "one mission running")
	check(O.line(w, int(ids[0])).begins_with("Raid"), "the unit card names the mission")
	check(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [s.x, s.y]}).contains("at least"), "soldiers on a mission cannot start another")
	var mid := int(O.missions(w, 0)[0].id)
	var m := _run(w, mid, 120)
	check(not m.is_empty(), "the mission ends inside two minutes")
	if m.is_empty():
		return
	check_eq(String(m.phase), "done", "it ends done")
	for i in 8 * T:
		w.step()   # the fuse may still be burning when a fast party is already home
	var b = w.entities.get(bid)
	check(b == null or float(b.hp) <= hp0 - float(O.rules().raid.damage) + 0.5, "the charges did their damage")
	check(String(m.result).begins_with("Target"), "the record says what happened to the target: %s" % String(m.result))
	check_eq(int(m.back), 3, "all three came back")
	var e: Dictionary = w.entities[int(ids[0])]
	check((e.pos as Vector2).distance_to(home) < 8.0, "the party is back where it started")
	check_eq(O.missions(w, 0).size(), 0, "nothing left running")


func test_sabotage_stops_production() -> void:
	var w := _match()
	var s := _spot(w)
	var bid := w.spawn_building("barracks", 1, s, true)
	w.factions[1].credits = 5000
	var ids := _party(w, Vector2(s) + Vector2(-8, 0), 2)
	check_eq(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "sabotage", "target_id": bid}), "", "sabotage accepted")
	var m := _run(w, int(O.missions(w, 0)[0].id), 120)
	check(not m.is_empty() and String(m.phase) == "done", "the mission ends done")
	var b: Dictionary = w.entities[bid]
	check(b.has("sab12") and int(b.sab12) > w.tick, "the building is marked as down")
	check(O.sabotaged(w, b), "and reads as sabotaged")
	var units0 := w.units_of(1).size()
	check_eq(w.preview_command({"type": "queue_unit", "issuer": 1, "building_id": bid, "item": "rifle_squad"}), "", "the enemy can queue a soldier")
	w.submit({"type": "queue_unit", "issuer": 1, "building_id": bid, "item": "rifle_squad"})
	for i in 20 * T:
		w.step()
	check_eq(w.units_of(1).size(), units0, "nothing is built while it is down")
	check(String(b.status).begins_with("Sabotaged"), "the building says why: %s" % String(b.status))
	for i in 150 * T:
		w.step()
	check(not b.has("sab12"), "the damage is repaired after the down time")
	check(w.units_of(1).size() > units0, "and production carries on")


func test_recon_marks_and_other_orders_take_over() -> void:
	var w := _match()
	var s := _spot(w)
	var foe := w.spawn_building("generator", 1, s + Vector2i(2, 2), true)   # something of the enemy's that does not shoot
	var ids := _party(w, Vector2(s) + Vector2(-9, 0), 2)
	check_eq(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [s.x, s.y]}), "", "recon accepted")
	var mid := int(O.missions(w, 0)[0].id)
	var m := _run(w, mid, 120)
	check(not m.is_empty() and String(m.phase) == "done", "the mission ends done")
	var f: Dictionary = w.entities[foe]
	check(int(f.get("marked_until", 0)) > 0 and int(f.get("marked_team", -1)) == int(w.factions[0].get("team", 0)), "the enemy near the point was marked for our team")
	check(String(m.result).contains("marked"), "the record counts the marks")
	# another order takes the party off a new mission
	check_eq(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [s.x, s.y]}), "", "a second mission")
	w.submit({"type": "stop", "issuer": 0, "unit_ids": ids})
	w.step()
	check_eq(O.missions(w, 0).size(), 0, "a stop order calls it off")
	check_eq(String(O.record(w, 0)[-1].phase), "cancelled", "and the record says so")


func test_lost_party_fails_and_save_keeps_missions() -> void:
	var w := _match()
	var s := _spot(w)
	var ids := _party(w, Vector2(s) + Vector2(-9, 0), 2)
	check_eq(_do(w, {"type": "ops12_start", "unit_ids": ids, "kind": "recon", "target": [s.x + 30, s.y + 30]}), "", "recon accepted")
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and O.missions(w2, 0).size() == 1, "the running mission is in the save")
	if w2 != null:
		for i in 40:
			w.step()
			w2.step()
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")
	for id in ids:
		w.destroy(int(id), "test")
	for i in 2 * T:
		w.step()
	check_eq(O.missions(w, 0).size(), 0, "no mission left")
	check_eq(String(O.record(w, 0)[-1].phase), "failed", "a lost party is a failed mission")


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


func test_missions_page_on_the_orders_card() -> void:
	var w := _match()
	var s := _spot(w)
	var bid := w.spawn_building("barracks", 1, s, true)
	var ids := _party(w, Vector2(s) + Vector2(-9, 0), 2)
	var hud := StubHud.new()
	hud.w = w
	var cmds = load("res://presentation/hud/g2_commands.gd").new()
	cmds.hud = hud
	cmds._ids = ids
	cmds._combat = ids
	cmds.page = "ops12"
	cmds._page_ids = ids
	check(cmds.add_page(ids), "the Missions page builds")
	cmds.update_state(w)
	var by := {}
	for rec in cmds._recs:
		by[String(rec.g2)] = rec
	for k in ["d12_raid", "d12_sabotage", "d12_recon_foe", "d12_recon_mid", "back"]:
		check(by.has(k), "button %s is on the page" % k)
	if by.has("d12_raid"):
		check(not (by.d12_raid.btn as Button).disabled, "a party of two can raid")
		(by.d12_raid.btn as Button).pressed.emit()
		check_eq(hud.issued.size(), 1, "pressing Raid issues one order")
		check_eq(int(hud.issued[0].target_id), bid, "at the nearest enemy building")
	cmds._ids = [ids[0]]
	cmds._combat = [ids[0]]
	cmds._page_ids = [ids[0]]
	for rec in by.values():
		(rec.btn as Button).free()
	cmds._recs.clear()
	check(cmds.add_page([ids[0]]), "the page builds for one soldier")
	cmds.update_state(w)
	for rec in cmds._recs:
		if String(rec.g2) == "d12_raid":
			check((rec.btn as Button).disabled and String(rec.btn.tooltip_text).contains("at least"), "Raid is greyed out for one soldier and says why")
		(rec.btn as Button).free()
	hud._card_title.free()
