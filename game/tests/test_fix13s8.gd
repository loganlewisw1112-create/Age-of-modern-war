extends "res://tests/test_base.gd"
## G13 slice 8, the follow-ups of the second code review (2026-12-25): drones in the UGV Bay and the Juggernaut in its Hangar stay with their
## officer; orders to an Anvil that sets a load down or chains a vehicle up; words for a vehicle on a hook; the position after the Bay; the
## clock of the screen at 3x speed; what the first review's tests left open.

const ATest = preload("res://tests/test_anvil13.gd")
const BTest = preload("res://tests/test_ugv_bay13.gd")
const JTest = preload("res://tests/test_juggernaut13.gd")
const UTest = preload("res://tests/test_ugv_hud13.gd")
const HTest = preload("res://tests/test_strike_hud13.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const UHud = preload("res://presentation/hud/ugv13_hud.gd")
const Ops = preload("res://sim/systems/ops.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Anvil13 = preload("res://sim/systems/anvil13.gd")
const Jugg13 = preload("res://sim/systems/jugg13.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const Bay13 = preload("res://sim/systems/ugv_bay13.gd")
const HotState = preload("res://sim/hot_state.gd")

const L := "a_ugv_l_picket"
const M := "a_ugv_m_picket"
const GOAL := Vector2(49.5, 46.5)
const PLACE := Vector2(50.5, 44.5)
const LOAD := 700     # an order may wait this long for the ship to come and lift


func _take(t) -> void:
	failures.append_array(t.failures)
	t.failures.clear()


func _near(e: Dictionary, p: Vector2, d := 1.0) -> bool:
	return Vector2(e.pos).distance_to(p) < d


# ================================================================ officers: drones in the Bay
## [BTest, world, Works, Bay, Bay row, officer id, group, member ids]: n drones on the map under an officer.
func _platoon(n: int, def := M) -> Array:
	var bt := BTest.new()
	var g := bt._with_bay(2)
	var w: SimWorld = g[0]
	var ids := []
	for i in n:
		var e := bt._unit(w, def, 0, Vector2(48.5 + i, 40.5))
		e.ugv13 = {"home": int(g[1].id), "ln": true}
		ids.append(int(e.id))
	var off := int(w.spawn_unit("officer", 0, Vector2(49.5, 43.5)))
	w.run_ticks(12)
	check_eq(bt._do(w, "assign_officer", {"officer_id": off, "unit_ids": ids}), "", "under the officer")
	return [bt, w, g[1], g[2], g[3], off, Ops.group_led_by(w, off), ids]


func _mission(g: Array, m := "hold_zone", risk := "low", more := {}) -> String:
	return g[0]._do(g[1], "set_mission", {"officer_id": g[5], "mission": m, "target": GOAL, "radius": 5.0, "risk": risk}.merged(more))


## Runs until f is true: all that time the members are `ids` and nobody counts as lost.
func _keeps(g: Array, f: Callable, what: String, most := 2500) -> void:
	for i in most:
		if f.call():
			check(true, what)
			return
		g[1].step()
		if g[6].members != g[7] or int(g[6].losses) != 0 or String(g[6].phase) == "withdraw":
			check(false, "%s: members %s, losses %s, phase %s at tick %d" % [what, g[6].members, g[6].losses, g[6].phase, i])
			return
	check(false, what + ": not in %d ticks" % most)


func test_a_hurt_drone_goes_home_and_comes_back_to_its_officer() -> void:
	var g := _platoon(4)
	var bt = g[0]
	var w: SimWorld = g[1]
	var id: int = g[7][1]
	check_eq(_mission(g), "", "a mission with little risk: one loss in four is the most it bears")
	_keeps(g, func(): return g[6].phase == "hold", "they hold the zone")
	w.entities[id].hp = float(w.entities[id].max_hp) * 0.1
	_keeps(g, func(): return not w.entities.has(id), "it drives into the Bay by itself")
	bt._same_after_reload(w, 60, "one of the platoon in the Bay")
	# orders to the officer meanwhile
	var e: Dictionary = Bay13.inside(g[4])[0]
	check_eq(int(e.id), id, "there it is")
	for m in [["attack_area", {}], ["patrol_route", {"points": [Vector2(54.5, 46.5)]}], ["secure_point", {}], ["recon", {}], ["hold_zone", {}]]:
		check_eq(_mission(g, m[0], "low", m[1]), "", "%s while one is in the Bay" % m[0])
		_keeps(g, func(): return w.tick % 40 == 0, m[0], 41)
		check(not w.entities.has(id) and Vector2(e.pos) == Vector2(g[3].pos) and String(e.order.type) == "idle", "%s does not move what is not on the map" % m[0])
	check_eq(bt._do(w, "cancel_mission", {"officer_id": g[5]}), "", "called off")
	check_eq(_mission(g), "", "and given again")
	check_eq(int(g[6].start), 4, "all four count")
	check_eq(bt._do(w, "ugv_sortie", {"building_id": int(g[3].id)}), "", "out")
	_keeps(g, func(): return w.entities.has(id), "it comes out when it is whole")
	_keeps(g, func(): return _near(w.entities[id], GOAL, 5.0) and String(g[6].phase) == "hold", "and joins the others at the objective")
	bt._same_after_reload(w, 40, "back with the officer")
	w.destroy(id, "killed", 1)
	w.run_ticks(1)
	check_eq([g[6].members, int(g[6].losses)], [[g[7][0], g[7][2], g[7][3]], 1], "killed: only now it is gone")
	_take(bt)


func test_on_the_lift_on_the_deck_and_in_the_tunnel() -> void:
	var g := _platoon(6, L)
	var bt = g[0]
	var w: SimWorld = g[1]
	var x: Dictionary = w.entities[w.spawn_building("a_understrike_entrance", 0, Vector2i(66, 44), true)]
	bt._fill(w, g[3], g[4], "a_ugv_h_picket", 3)   # no room for an H hull left: L hulls ride up
	var two: Array = g[7].slice(0, 2)
	check_eq(bt._do(w, "ugv_store", {"unit_ids": two, "building_id": int(g[3].id)}), "", "two go in")
	_keeps(g, func(): return g[4].lift.e.any(func(e): return int(e.id) in two), "on the lift")
	bt._same_after_reload(w, 40, "a member on the lift")
	_keeps(g, func(): return g[4].d.size() == 2, "on the deck")
	check_eq(bt._do(w, "ugv_deploy", {"building_id": int(g[3].id), "exit_id": int(x.id), "role": "picket"}), "", "to the far entrance")
	_keeps(g, func(): return w.sys_state.ugv13.get("tun", []).any(func(t): return int(t.e.id) in two), "in the tunnel")
	bt._same_after_reload(w, 40, "a member in the tunnel")
	_keeps(g, func(): return two.all(func(i): return w.entities.has(i)), "up at the far end")
	check(two.all(func(i): return _near(w.entities[i], x.pos, 6.0)), "there")
	# the Bay is lost with one inside: it stands outside, hurt, and is still his
	check_eq(bt._do(w, "ugv_store", {"unit_ids": [g[7][5]], "building_id": int(g[3].id)}), "", "one more goes in")
	_keeps(g, func(): return not w.entities.has(g[7][5]), "inside")
	w.destroy(int(g[3].id), "killed", 1)
	_keeps(g, func(): return w.entities.has(g[7][5]), "outside again", 5)
	_take(bt)


func test_a_new_list_keeps_those_inside() -> void:
	var g := _platoon(3)
	var w: SimWorld = g[1]
	g[0]._do(w, "ugv_store", {"unit_ids": [g[7][0]], "building_id": int(g[3].id)})
	_keeps(g, func(): return not w.entities.has(g[7][0]), "inside")
	var tank := int(w.spawn_unit("mbt", 0, Vector2(47.5, 45.5)))
	g[0]._do(w, "assign_officer", {"officer_id": g[5], "unit_ids": [g[7][1], tank]})
	check_eq(g[6].members, [g[7][1], tank, g[7][0]], "the new list, and the one that could not be clicked")
	check(String(g[6].reason).contains("3 units"), g[6].reason)
	var two := int(w.spawn_unit("officer", 0, Vector2(46.5, 43.5)))
	g[0]._do(w, "assign_officer", {"officer_id": two, "unit_ids": [g[7][2]]})
	check_eq([g[6].members.size(), Ops.group_led_by(w, two).members], [3, [g[7][2]]], "another officer gets only what he was given")
	_take(g[0])


func test_all_inside_the_mission_waits() -> void:
	for m in ["hold_zone", "raid", "recon"]:
		var g := _platoon(2)
		var bt = g[0]
		var w: SimWorld = g[1]
		check_eq(_mission(g, m, "medium"), "", m)
		w.run_ticks(11)
		check_eq(bt._do(w, "ugv_store", {"unit_ids": g[7], "building_id": int(g[3].id)}), "", "both are called in")
		_keeps(g, func(): return not w.entities.has(g[7][0]) and not w.entities.has(g[7][1]), m + ": the officer does not call them back out")
		var was := [String(g[6].phase), String(g[6].result)]
		var age: int = w.tick - int(g[6].mission.get("t0", w.tick))
		_keeps(g, func(): return w.tick % 400 == 0, m + ": waits", 401)
		for i in 100:
			w.step()
		if m != "hold_zone":   # the plain missions have no time limit
			check(g[6].mission.has("t0"), m + ": has a time limit")
			check(absi(w.tick - int(g[6].mission.get("t0", w.tick)) - age) <= Ops.EVAL_EVERY, "%s: its time limit stands still too: %d, was %d" % [m, w.tick - int(g[6].mission.get("t0", 0)), age])
		check_eq([String(g[6].phase), String(g[6].result)], was, m + ": nothing is won or lost meanwhile")
		check(Ops.waits(w, g[6]), m + ": the card can say so")
		check_eq(_mission(g), "All units of this officer are in the UGV Bay or the Hangar: send them out first.", "a new mission needs somebody")
		bt._same_after_reload(w, 40, m + ": all inside")
		bt._do(w, "ugv_sortie", {"building_id": int(g[3].id)})
		_keeps(g, func(): return g[7].all(func(i): return w.entities.has(i)), m + ": out")
		check(not Ops.waits(w, g[6]), m + ": goes on")
		_keeps(g, func(): return g[7].any(func(i): return _near(w.entities[i], GOAL, 5.0)), m + ": at the objective")
		_take(bt)


## On its way in, by itself or by the player's order, a waypoint of its officer's patrol does not turn it round.
func test_a_patrol_does_not_call_a_hurt_drone_back() -> void:
	var g := _platoon(3)
	var w: SimWorld = g[1]
	check_eq(_mission(g, "patrol_route", "low", {"points": [Vector2(56.5, 46.5)]}), "", "patrol")
	_keeps(g, func(): return int(g[6].mission.get("laps", 0)) > 0, "one round")
	var e: Dictionary = w.entities[g[7][0]]
	e.hp = float(e.max_hp) * 0.1
	_keeps(g, func(): return e.ugv13.has("bay"), "it turns for home", 40)
	Ops.Missions.issue(w, g[6], Ops.Missions.controlled(w, g[6]), "attack_move", GOAL)   # what each waypoint does
	check(e.ugv13.has("bay") and e.order.has("ugv_home"), "and keeps going")
	_keeps(g, func(): return not w.entities.has(g[7][0]), "home", 900)
	_take(g[0])


func test_the_juggernaut_in_its_hangar() -> void:
	var jt := JTest.new()
	var h := jt._hangar()
	var w: SimWorld = h[0]
	var e: Dictionary = w.entities[w.spawn_unit("a_juggernaut", 0, Vector2(42.5, 34.5))]
	var tank := int(w.spawn_unit("mbt", 0, Vector2(44.5, 40.5)))
	var off := int(w.spawn_unit("officer", 0, Vector2(43.5, 42.5)))
	w.run_ticks(12)
	var ids := [int(e.id), tank]
	check_eq(jt._do(w, "assign_officer", {"officer_id": off, "unit_ids": ids}), "", "under the officer")
	var g := [jt, w, null, null, null, off, Ops.group_led_by(w, off), ids]
	check_eq(_mission(g), "", "holds a zone")
	w.run_ticks(5)
	e.hp = 2000.0
	check_eq(jt._do(w, "jugg_repair", {"unit_ids": [int(e.id)]}), "", "to the hangar")
	_keeps(g, func(): return h[2].has("in"), "walks in")
	jt._same(w, 40, "inside")
	check_eq(_mission(g, "attack_area"), "", "an order meanwhile")
	_keeps(g, func(): return w.entities.has(int(e.id)), "repaired")
	_keeps(g, func(): return _near(e, GOAL, 5.0), "and back with the officer")
	e.hp = 900.0
	jt._do(w, "jugg_repair", {"unit_ids": [int(e.id)]})
	_keeps(g, func(): return h[2].has("in"), "in again")
	w.destroy(int(h[1].id), "killed", 1)
	_keeps(g, func(): return w.entities.has(int(e.id)), "the Hangar is lost, it is not", 5)
	_take(jt)


## Without the rule a unit taken off the map leaves its officer as in G12.
func test_without_the_rule_as_before() -> void:
	var w := make_world({})
	var ids := []
	for i in 3:
		ids.append(int(w.spawn_unit("mbt", 0, Vector2(20.5 + 2 * i, 20.5))))
	var off := int(w.spawn_unit("officer", 0, Vector2(22.5, 23.5)))
	w.submit({"type": "assign_officer", "issuer": 0, "officer_id": off, "unit_ids": ids})
	w.run_ticks(2)
	w.entities.erase(ids[0])
	SimWorld.Transport._invalidate(w)
	w.run_ticks(1)
	check_eq(Ops.group_led_by(w, off).members, ids.slice(1), "gone")
	check_eq([Strike13.indoors(w), Ops.waits(w, Ops.group_led_by(w, off))], [{}, false], "nothing of slice 8")


func test_the_officers_card_says_where_they_are() -> void:
	var g := _platoon(3)
	var w: SimWorld = g[1]
	var u := UTest.new()
	var hud = u._hud(w)
	var insp = hud.g2_insp
	insp._update_group(w, [w.entities[g[5]]])
	check(String(insp.g_title.text).ends_with("3 members") and insp.g_phase.text == "Phase: IDLE", insp.g_phase.text)
	_mission(g)
	g[0]._do(w, "ugv_store", {"unit_ids": g[7], "building_id": int(g[3].id)})
	_keeps(g, func(): return not w.entities.has(g[7][0]), "one is inside")
	var n: int = g[7].filter(func(i): return not w.entities.has(i)).size()
	insp._update_group(w, [w.entities[g[5]]])
	check(String(insp.g_title.text).ends_with("3 members") and String(insp.g_phase.text).ends_with("   %d in UGV Bay" % n), insp.g_phase.text)
	_keeps(g, func(): return not g[7].any(func(i): return w.entities.has(i)), "all are inside")
	insp._update_group(w, [w.entities[g[5]]])
	check(String(insp.g_phase.text).ends_with("   3 in UGV Bay"), insp.g_phase.text)
	check(String(insp.g_reason.text).contains("the mission waits"), insp.g_reason.text)
	insp.g_phase.text = "Phase: WITHDRAW   12 in UGV Bay   1 in Hangar"
	var wide: float = insp.g_phase.get_parent().get_combined_minimum_size().x
	check(wide <= 408.0, "the longest line and the bar fit the panel: %s" % wide)
	_take(g[0])
	_take(u)
	u._done()


# ================================================================ the Anvil: orders while it sets a load down
## [ATest, world, facility, Anvil 1, the tank on its hook, a second tank]: the ship sets the first one down and is in phase ph.
func _setting(ph: String, args := {"target": PLACE}) -> Array:
	var a := ATest.new()
	var g := a._yard()
	var w: SimWorld = g[0]
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(30.5, 44.5))]
	var t2: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(38.5, 48.5))]
	w.run_ticks(2)
	if args.has("yard"):
		args = {"building_id": int(g[1].id)}
	check_eq(a._do(w, "anvil_carry", {"unit_ids": [int(g[2].id)], "target_id": int(t.id)}.merged(args)), "", "the first tank")
	check(a._until(w, func(): return g[2].anvil13.ph == ph, 4000), "phase " + ph)
	w.run_ticks(2)
	check_eq(g[2].anvil13.ph, ph, "still " + ph)
	return [a, w, g[1], g[2], t, t2]


func _no_failure(g: Array, f: Callable, what: String, most := 4000) -> void:
	for i in most:
		if f.call():
			check(true, what)
			return
		g[1].step()
		for ev in g[1].events:
			if ev.type == "AnvilOrderFailed":
				check(false, "%s: %s" % [what, ev.reason])
				return
	check(false, what + ": not in %d ticks (%s)" % [most, g[3].anvil13])


func test_the_next_order_while_it_sets_down() -> void:
	for ph in ["lower", "open"]:
		for what in ["carry", "apron", "home", "land"]:
			var g := _setting(ph, {"yard": 1} if what == "apron" else {"target": PLACE})
			var a = g[0]
			var w: SimWorld = g[1]
			var u := {"unit_ids": [int(g[3].id)]}
			var say: String = "%s in phase %s" % [what, ph]
			var apron: Array = w.sys_state.anvil13.yards[int(g[2].id)].apron
			match what:
				"carry":
					check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(g[5].id)})), "", say)
					check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(g[5].id), "target": Vector2(44.5, 50.5)})), "", say + ": the place")
				"apron":
					check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(g[5].id), "building_id": int(g[2].id)})), "", say)
				"home":
					check_eq(a._do(w, "anvil_home", u), "", say)
				"land":
					check_eq(a._do(w, "anvil_land", u.merged({"target": Vector2(44.5, 52.5)})), "", say)
			check(g[3].anvil13.ph in ["lower", "open"], say + ": first it sets the load down")
			a._same(w, 40, say)
			_no_failure(g, func(): return w.entities.has(int(g[4].id)), say + ": the first tank is down")
			if what != "apron":
				check(_near(g[4], PLACE), say + ": where it was to go")
			match what:
				"carry":
					_no_failure(g, func(): return not w.entities.has(int(g[5].id)), say + ": the second is lifted")
					_no_failure(g, func(): return w.entities.has(int(g[5].id)) and _near(g[5], Vector2(44.5, 50.5)), say + ": and set down")
				"apron":
					for i in 30:
						w.step()
						if apron.count(int(g[4].id)) != 1 or apron.count(int(g[5].id)) != 1:
							check(false, "%s: a bay for each: %s" % [say, apron])
							break
					_no_failure(g, func(): return not w.entities.has(int(g[5].id)), say + ": the second is lifted")
					_no_failure(g, func(): return w.entities.has(int(g[5].id)), say + ": and set down")
					var row: Dictionary = w.sys_state.anvil13.yards[int(g[2].id)]
					for x in [g[4], g[5]]:
						check(_near(x, Anvil13.bay_pos(row, apron.find(int(x.id)), 1), 0.6), say + ": each on its own bay")
				"home":
					_no_failure(g, func(): return g[3].anvil13.ph == "pad", say + ": home")
				"land":
					_no_failure(g, func(): return g[3].anvil13.ph == "down" and _near(g[3], Vector2(44.5, 52.5)), say + ": landed")
			_take(a)


## The same vehicle once more: another place while the jaws open, by Carry or by Set down.
func test_the_same_vehicle_again() -> void:
	for how in ["anvil_carry", "anvil_drop"]:
		var g := _setting("open", {"yard": 1})
		var a = g[0]
		var w: SimWorld = g[1]
		var u := {"unit_ids": [int(g[3].id)]}
		if how == "anvil_carry":
			u.target_id = int(g[4].id)
			check_eq(w.preview_command({"type": how, "issuer": 0}.merged(u)), "The Anvil is setting it down right now.", "without a place it says what happens")
		check_eq(a._do(w, how, u.merged({"building_id": int(g[2].id)})), "", how + ": the apron again")
		check_eq(a._do(w, how, u.merged({"target": PLACE})), "", how + ": no, over there")
		check_eq(w.sys_state.anvil13.yards[int(g[2].id)].apron.count(int(g[4].id)), 0, how + ": no bay is kept")
		a._same(w, 40, how)
		_no_failure(g, func(): return w.entities.has(int(g[4].id)) and _near(g[4], PLACE), how + ": there")
		_take(a)


## A new order while it sets down takes the place of the one before, with its apron bay.
func test_the_bay_of_the_order_before() -> void:
	for what in ["again", "carry", "home", "land"]:
		var g := _setting("open")
		var a = g[0]
		var w: SimWorld = g[1]
		var u := {"unit_ids": [int(g[3].id)]}
		var apron: Array = w.sys_state.anvil13.yards[int(g[2].id)].apron
		var second := {"target_id": int(g[5].id)}
		check_eq(a._do(w, "anvil_carry", u.merged(second).merged({"building_id": int(g[2].id)})), "", what + ": the second tank to the apron")
		check_eq(apron.count(int(g[5].id)), 1, what + ": a bay is kept")
		match what:
			"again":
				check_eq(a._do(w, "anvil_carry", u.merged(second).merged({"building_id": int(g[2].id)})), "", what)
			"carry":
				check_eq(a._do(w, "anvil_carry", u.merged(second)), "", what)
			"home":
				check_eq(a._do(w, "anvil_home", u), "", what)
			"land":
				check_eq(a._do(w, "anvil_land", u.merged({"target": Vector2(44.5, 52.5)})), "", what)
		check_eq(apron.count(int(g[5].id)), 1 if what == "again" else 0, what + ": the bay")
		a._same(w, 40, what)
		if what == "again":
			_no_failure(g, func(): return not w.entities.has(int(g[5].id)), what + ": the second is lifted")
			_no_failure(g, func(): return w.entities.has(int(g[5].id)), what + ": and set down")
			check(_near(g[5], Anvil13.bay_pos(w.sys_state.anvil13.yards[int(g[2].id)], apron.find(int(g[5].id)), 1), 0.6), what + ": on its bay")
		_take(a)


## Stop and Move take back what should come next, with its apron bay.
func test_stop_and_move_while_it_sets_down() -> void:
	for ph in ["lower", "open"]:
		for order in ["stop", "move"]:
			var g := _setting(ph)
			var a = g[0]
			var w: SimWorld = g[1]
			var u := {"unit_ids": [int(g[3].id)]}
			var say: String = "%s in phase %s" % [order, ph]
			check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(g[5].id), "building_id": int(g[2].id)})), "", say)
			var apron: Array = w.sys_state.anvil13.yards[int(g[2].id)].apron
			check_eq(apron.count(int(g[5].id)), 1, say + ": a bay is kept")
			a._do(w, order, u.merged({"target": Vector2(40.5, 40.5)}) if order == "move" else u)
			check_eq(apron.count(int(g[5].id)), 0, say + ": free again")
			w.run_ticks(LOAD)
			check(w.entities.has(int(g[5].id)) and _near(g[5], Vector2(38.5, 48.5)), say + ": the second tank stays")
			check_eq(g[3].anvil13.ph, "air", say + ": the ship hovers")
			if order == "move":
				check(_near(g[3], Vector2(40.5, 40.5)), say + ": where it was sent")
			check_eq(Anvil13.load_of(g[3]) != null, ph == "lower", say + ": what hung on the hook hangs there, what was let go stands")
			_take(a)


func test_words_for_a_vehicle_on_a_hook() -> void:
	var g := _setting("lower")
	var w: SimWorld = g[1]
	var ask := func(ship: int, t: int, more := {}) -> String:
		return w.preview_command({"type": "anvil_carry", "issuer": 0, "unit_ids": [ship], "target_id": t}.merged(more))
	var one := int(g[3].id)
	var other: int = w.sys_state.anvil13.yards[int(g[2].id)].ships[1]
	check_eq(ask.call(one, int(g[4].id)), "The Anvil is setting it down right now.", "being set down")
	check_eq(ask.call(other, int(g[4].id)), "Another Anvil already has it on the hook.", "on the other ship's hook")
	check_eq(ask.call(one, -1), "Select one of your own tanks or mechs to lift.", "nothing there")
	g[0]._do(w, "stop", {"unit_ids": [one]})
	check(g[0]._until(w, func(): return g[3].anvil13.ph == "air"), "it hangs")
	check_eq(ask.call(one, int(g[4].id)), "It already hangs on the hook: say where to set it down.", "on its own hook")
	check_eq(ask.call(one, int(g[4].id), {"target": PLACE}), "", "with a place that is an order")
	check_eq(ask.call(one, int(g[5].id)), "This Anvil already has a load: set it down first.", "another one")
	# the other ship is to fetch the second tank after what it does now: the first ship hears of it
	check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [other], "target_id": int(g[5].id)}), "", "the other ship is asked")
	check_eq(ask.call(one, int(g[4].id), {"target": PLACE}), "", "still")
	_take(g[0])


func test_two_ships_do_not_plan_the_same_tank() -> void:
	var g := _setting("open")
	var w: SimWorld = g[1]
	check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [int(g[3].id)], "target_id": int(g[5].id)}), "", "next the second tank")
	var other: int = w.sys_state.anvil13.yards[int(g[2].id)].ships[1]
	check_eq(w.preview_command({"type": "anvil_carry", "issuer": 0, "unit_ids": [other], "target_id": int(g[5].id)}), "Another Anvil is already on its way to it.", "the other ship hears it")
	check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [other, int(g[3].id)], "target_id": int(g[5].id), "target": Vector2(44.5, 50.5)}), "", "the place, with both selected")
	check(not w.entities[other].anvil13.has("job"), "the ship that was asked keeps it")
	_no_failure(g, func(): return w.entities.has(int(g[5].id)) and _near(g[5], Vector2(44.5, 50.5)), "done")
	_take(g[0])


## With both ships selected the place goes to the one that was asked, also when the other one is nearer to the tank.
func test_the_asked_ship_though_the_other_is_nearer() -> void:
	var g := _setting("lower")
	var w: SimWorld = g[1]
	var other: Dictionary = w.entities[w.sys_state.anvil13.yards[int(g[2].id)].ships[1]]
	var ids := []
	for d in [Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0), Vector2(0, -7)]:
		ids.append(int(w.spawn_unit("mbt", 0, (Vector2(other.pos) + d).snapped(Vector2(1, 1)) + Vector2(0.5, 0.5))))
	w.run_ticks(2)
	check(g[3].anvil13.ph in ["lower", "open"], "still sets down")
	ids = ids.filter(func(i): return w.entities.has(i) and Vector2(w.entities[i].pos).distance_to(other.pos) < Vector2(w.entities[i].pos).distance_to(g[3].pos))
	ids = ids.filter(func(i): return w.preview_command({"type": "anvil_carry", "issuer": 0, "unit_ids": [int(g[3].id)], "target_id": i}) == "")
	check(not ids.is_empty(), "a tank nearer to the other ship")
	if not ids.is_empty():
		check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [int(g[3].id)], "target_id": ids[0]}), "", "one ship is asked")
		check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [int(other.id), int(g[3].id)], "target_id": ids[0], "target": Vector2(44.5, 50.5)}), "", "the place, with both selected")
		check(not other.anvil13.has("job"), "the other one stays")
		check(Anvil13._picks(g[3], ids[0]), "the one that was asked keeps it")
	_take(g[0])


## The card: Carry, Land and Return are lit while the load is set down, grey while it hangs.
func test_the_buttons_while_it_sets_down() -> void:
	var h := HTest.new()
	var b := h._base()
	var w: SimWorld = b[0]
	var e: Dictionary = b[2]
	var hud = b[6]
	var a := ATest.new()
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(46.5, 44.5))]
	w.run_ticks(2)
	check_eq(a._do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": int(t.id), "target": Vector2(52.5, 44.5)}), "", "carry")
	var grey := func() -> Array:
		h.h._show(hud, [e])
		return ["AnvilCarry", "AnvilLand", "AnvilHome"].map(func(n): return h.h._rec(hud, n).btn.disabled)
	check(a._until(w, func(): return e.anvil13.ph == "air" and Anvil13.load_of(e) != null, 3000), "it hangs")
	check_eq(grey.call(), [true, true, true], "with a load: grey")
	for ph in ["lower", "open"]:
		check(a._until(w, func(): return e.anvil13.ph == ph, 3000), ph)
		check_eq(grey.call(), [false, false, false], ph + ": lit")
	hud.mv.issued.clear()
	SHudSmart.call(hud.mv, w, b[1], [int(e.id)])
	check_eq(hud.mv.issued.map(func(c): return c.type), ["anvil_home"], "a right click on the facility sends it home")
	_take(a)
	h._end()
	_take(h)


static var SHudSmart := func(mv, w, b, ids) -> void:
	preload("res://presentation/hud/strike13_hud.gd").smart(mv, w, 0, b, ids)


# ================================================================ Stop, Move and an attack while it chains a vehicle up
func test_stop_lets_go_and_move_flies_off_empty() -> void:
	for kind in ["tank", "dead", "jugg"]:
		for order in ["stop", "move", "attack_move"]:
			for ph in ["over", "clamp"]:
				var a := ATest.new()
				var g := a._yard()
				var w: SimWorld = g[0]
				var e: Dictionary = g[2]
				var at := Vector2(30.5, 44.5)
				var t: Dictionary = w.entities[w.spawn_unit("a_juggernaut" if kind == "jugg" else "mbt", 0, at)]
				if kind == "dead":
					t.comp.mobility = 0
				w.run_ticks(12)
				var say := "%s, %s while %s" % [kind, order, ph]
				var u := {"unit_ids": [int(e.id)]}
				check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(t.id), "building_id": int(g[1].id)})), "", say)
				check(a._until(w, func(): return e.anvil13.ph == ph, 3000), say + ": there")
				w.run_ticks(3)
				check_eq(a._do(w, order, u.merged({"target": PLACE}) if order != "stop" else u), "", say)
				check_eq(w.sys_state.anvil13.yards[int(g[1].id)].apron.count(int(t.id)), 0, say + ": its bay is free")
				a._same(w, 40, say)
				check(a._until(w, func(): return e.anvil13.ph == "air", 400), say + ": climbs")
				w.run_ticks(300)
				check(w.entities.has(int(t.id)) and Anvil13.load_of(e) == null and _near(t, at), say + ": the vehicle stands where it stood")
				check(_near(e, at if order == "stop" else PLACE), say + ": the ship hovers at %s" % e.pos)
				if kind == "jugg":
					check_eq([String(t.jugg13.po), String(t.jugg13.w)], ["", ""], say + ": it stands up again")
				_take(a)


## Carry right after such an order: the last order counts.
func test_carry_after_move() -> void:
	var a := ATest.new()
	var g := a._yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(30.5, 44.5))]
	var u := {"unit_ids": [int(e.id)]}
	a._do(w, "anvil_carry", u.merged({"target_id": int(t.id)}))
	check(a._until(w, func(): return e.anvil13.ph == "clamp", 3000), "chains up")
	a._do(w, "move", u.merged({"target": Vector2(60.5, 20.5)}))
	w.run_ticks(5)
	check(e.anvil13.has("nx"), "the move waits until it is up")
	check_eq(a._do(w, "anvil_carry", u.merged({"target_id": int(t.id), "target": PLACE})), "", "no, carry it")
	check(a._until(w, func(): return w.entities.has(int(t.id)) and _near(t, PLACE), 3000), "carried")
	_take(a)


# ================================================================ the position after the Bay
func test_the_position_is_right_at_once() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	var e := bt._unit(w, M, 0, Vector2(50.5, 50.5))
	e.ugv13 = {"home": int(g[1].id), "ln": true}
	w.run_ticks(5)
	check_eq(HotState.get_pos(w, int(e.id)), Vector2(e.pos), "on the map")
	Bay13.store(w, g[2], g[3], e)
	g[3].g.erase(e)
	Bay13.put_out(w, e, Bay13.door(g[2], 0))
	check_eq(HotState.get_pos(w, int(e.id)), Vector2(e.pos), "the fast copy of the position goes with it")
	check(HotState.of(w).mflags[int(e.id)] & 2, "and the next gather reads the unit anew")
	_take(bt)


# ================================================================ the screen at 3x speed
class BusyMV extends UTest.StubMV:
	var busy := true
	func sim_busy() -> bool:
		return busy


class CountHud extends HudScript:
	var n := 0
	func _refresh() -> void:
		n += 1


## At 3x speed a step is in flight in nearly every frame: the 0.2 s between two refreshes are real time, not the time of the free frames.
func test_the_cards_keep_up_at_three_times_speed() -> void:
	var u := UTest.new()
	var w := make_world({})
	var hud := CountHud.new()
	var mv := BusyMV.new()
	mv._world = w
	mv.world = w
	hud.mv = mv
	hud.layer = UTest.ScaledLayer.new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = UTest.HudTheme.make_theme()
	hud._build_ui()
	hud.n = 0
	for i in 120:   # two seconds; one frame in six is free, a refresh comes 0.2 to 0.3 s after the last one
		mv.busy = i % 6 != 0
		hud._process(1.0 / 60.0)
		if mv.busy:
			check(hud._acc > 0.0, "a busy frame never refreshes")
	check(hud.n >= 6 and hud.n <= 10, "refreshed %d times in two seconds" % hud.n)
	hud.free()
	mv.free()


## The Bay's title counts what the buttons count: two on the lift are not on a floor.
func test_the_title_of_the_bay_counts_the_lift() -> void:
	var bt := BTest.new()
	var g := bt._with_bay(2)
	var w: SimWorld = g[0]
	var u := UTest.new()
	var hud = u._hud(w)
	bt._fill(w, g[2], g[3], L, 2, true)
	check(not UHud.title(hud, w, g[2]).contains("lift"), "all on the deck")
	bt._do(w, "ugv_sortie", {"building_id": int(g[2].id)})
	check(bt._until(w, 300, func(): return g[3].lift.e.size() == 2) >= 0, "riding down")
	u._show(hud, [g[2]])
	check(UHud.title(hud, w, g[2]).ends_with("Upper deck 0/32   On the lift 2"), UHud.title(hud, w, g[2]))
	check(String(u._rec(hud, "UgvSortie_").btn.text).contains("2 stored"), "and the button says two")
	check(bt._until(w, 900, func(): return Bay13.inside(g[3]).is_empty()) >= 0, "all outside")
	u._show(hud, [g[2]])
	check(not UHud.title(hud, w, g[2]).contains("lift") and String(u._rec(hud, "UgvSortie_").btn.text).contains("0 stored"), "both say none")
	_take(bt)
	_take(u)
	u._done()


# ================================================================ the apron, found on the way
## Two tanks brought one after the other, each when the ship is free: the bays are one tile apart, a tank next door is not in the way.
func test_the_ship_fills_the_apron() -> void:
	var g := _setting("open", {"yard": 1})
	var w: SimWorld = g[1]
	var row: Dictionary = w.sys_state.anvil13.yards[int(g[2].id)]
	_no_failure(g, func(): return g[3].anvil13.ph == "air" and not g[3].anvil13.has("job"), "the first stands there, the ship is free")
	check_eq(g[0]._do(w, "anvil_carry", {"unit_ids": [int(g[3].id)], "target_id": int(g[5].id), "building_id": int(g[2].id)}), "", "the second")
	_no_failure(g, func(): return not w.entities.has(int(g[5].id)), "is lifted")
	_no_failure(g, func(): return w.entities.has(int(g[5].id)), "and set down beside it")
	w.run_ticks(40)
	check_eq(row.apron.slice(0, 2), [int(g[4].id), int(g[5].id)], "a bay each")
	# something in the bay itself is in the way
	var third: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(33.5, 50.5))]
	w.run_ticks(2)
	w.spawn_unit("rifleman", 0, Anvil13.bay_pos(row, 2, 1))
	check_eq(Anvil13.drop_reason(w, g[3], third, Anvil13.bay_pos(row, 2, 1), true, true), Anvil13.R_UNITS, "a soldier on the bay")
	check_eq(Anvil13.drop_reason(w, g[3], third, Anvil13.bay_pos(row, 1, 1), true, true), Anvil13.R_UNITS, "a tank on the bay")
	var man := Vector2.INF
	for e in w.entities.values():
		if e.def == "rifleman" and Vector2(e.pos).distance_to(Anvil13.bay_pos(row, 2, 1)) < 0.5:
			man = e.pos
	check(man != Vector2.INF, "the soldier stands there")
	var away: Vector2 = (Anvil13.bay_pos(row, 2, 1) - Anvil13.bay_pos(row, 1, 1)).normalized()
	check(Anvil13._crowded(w, man + away * 0.7, 0.5, [], true), "0.7 tiles from it is in the way")
	check(not Anvil13._crowded(w, man + away * 0.8, 0.5, [], true), "0.8 tiles is not")
	_take(g[0])


# ================================================================ what the first review's tests left open
## Down with its last fuel, sent a few tiles on: it goes there. Without the mark it would come down again where it started.
func test_a_short_hop_with_the_last_fuel() -> void:
	var a := ATest.new()
	var g := a._yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	a._do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(50.5, 40.5)})
	check(a._until(w, func(): return _near(e, Vector2(50.5, 40.5), 0.6)), "out there")
	e.anvil13.low = "again"
	e.fuel = 24.0
	check(a._until(w, func(): return e.anvil13.ph == "down", 600), "lands at the last reserve")
	check_eq(e.anvil13.low, "out", "marked")
	var goal := Vector2(e.pos) + Vector2(9.0, 0.0)
	a._do(w, "move", {"unit_ids": [int(e.id)], "target": goal})
	check(a._until(w, func(): return e.anvil13.ph == "air", 400), "takes off")
	check(a._until(w, func(): return e.anvil13.ph == "down", 1200), "and lands")
	check(_near(e, goal, 1.5), "where it was sent: %s, not %s" % [e.pos, goal])
	_take(a)


## The bay of the old place is free in the same tick, before anybody looks: the next vehicle can have it.
func test_the_old_place_is_free_in_the_same_tick() -> void:
	var a := ATest.new()
	var g := a._yard()
	var w: SimWorld = g[0]
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(30.5, 44.5))]
	var c := {"type": "anvil_carry", "issuer": 0, "unit_ids": [int(g[2].id)], "target_id": int(t.id)}
	var apron: Array = w.sys_state.anvil13.yards[int(g[1].id)].apron
	Anvil13.apply_command(w, c.merged({"building_id": int(g[1].id)}))
	check_eq(apron.count(int(t.id)), 1, "a bay is kept")
	Anvil13.apply_command(w, c.merged({"target": PLACE}))
	check_eq(apron.count(int(t.id)), 0, "and given back")
	_take(a)


## held() is one side's: two Modern Human sides, each with a drone in its Bay and one on a trip through a link.
func test_drones_away_are_counted_side_by_side() -> void:
	var c := SimWorld.default_config()
	c.map = "proc_plains_m"
	c.strike13 = true
	c.network13 = true
	c.sides[0].faction = "human_a"
	c.sides[1].faction = "human_a"
	var w := SimWorld.new_match(c)
	w.run_ticks(2)
	var st: Dictionary = w.sys_state.ugv13
	st.bays = {}
	for fid in 2:
		st.bays[900 + fid] = {"fid": fid, "lvl": 1, "at": Vector2i.ZERO, "g": [{"id": 9000 + fid, "def": M, "owner": fid}], "d": [], "o": [], "lift": {"top": 0, "left": 0, "e": []}, "next": 0, "dn": 0}
		w.sys_state.network13.trips[950 + fid] = {"unit": {"id": 9100 + fid, "def": M, "owner": fid}}
	for fid in 2:
		check_eq(Ugv13.held(w, fid).map(func(e): return int(e.id)), [9000 + fid, 9100 + fid], "side %d" % fid)


## A drone in the Bay keeps its Works while that stands, however near another one is.
func test_a_stored_drone_keeps_its_works() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	var far := int(w.spawn_building("a_ugv_works", 0, Vector2i(30, 56), true))
	w.run_ticks(12)
	bt._fill(w, g[2], g[3], M, 1)
	g[3].g[0].ugv13.home = far
	w.run_ticks(40)
	check_eq(int(g[3].g[0].ugv13.home), far, "its own")
	_take(bt)


## The number on the Works' buttons after another match was loaded: same tick, same building, other drones.
func test_the_number_after_loading_another_match() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	bt._fill(w, g[2], g[3], M, 2)
	w.run_ticks(12)
	var z: SimWorld = ATest.new()._again(w)
	z.sys_state.ugv13.bays[int(g[2].id)].g.clear()
	check_eq([w.tick, UHud._count(w, int(g[1].id), M), UHud._count(z, int(g[1].id), M)], [z.tick, 2, 0], "two there, none here")
	_take(bt)
