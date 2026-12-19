extends "res://tests/test_base.gd"
## G13 slice 2 fix round (B-142, B-143, B-147): player text. The helpers of test_orders13s2 build the world and the real Hud.

const Orders = preload("res://tests/test_orders13s2.gd")
const Page13 = preload("res://presentation/hud/network_page13.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")


func _step_until(w: SimWorld, type: String, hud_owner := 0) -> Array:
	var seen: Array = []
	for i in 400:
		w.step()
		for ev in w.events:
			if String(ev.type) == type:
				seen.append(ev)
		if not seen.is_empty():
			break
	return seen


func test_b142_upgrade_alerts_name_the_floor_type_from_the_data() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var storage: Dictionary = a.understrike_floors[2]
	var workshop: Dictionary = a.understrike_floors[1]
	for pair in [[storage, String(FloorTypes13.TYPES.storage.name)], [workshop, String(FloorTypes13.TYPES.workshop.name)]]:
		w.events.clear()
		do_cmd(w, 0, {"type": "network13_upgrade_floor", "issuer": 0, "building_id": int(a.id), "floor_id": int(pair[0].id)})
		var started: Array = w.events.filter(func(ev): return String(ev.type) == "Network13UpgradeStarted")
		if not check(started.size() == 1, "%s: one start event" % pair[1]):
			continue
		var line := Page13.alert(w, started[0], 0)
		check(String(line.text).contains("a full %s floor" % pair[1]) and not String(line.text).contains("Network13"), "%s start line: %s" % [pair[1], line.text])
		pair[0].room.up13.ticks = 1
		var done: Array = _step_until(w, "Network13FloorUpgraded")
		for i in 40:
			if not done.is_empty():
				break
			if pair[0].room.has("up13"):
				pair[0].room.up13.ticks = mini(int(pair[0].room.up13.ticks), 1)
			done = _step_until(w, "Network13FloorUpgraded")
		if check(not done.is_empty(), "%s: the upgrade finishes" % pair[1]):
			var end := Page13.alert(w, done[0], 0)
			check(String(end.text).contains("the full %s floor is ready" % pair[1]) and not String(end.text).contains("Network13"), "%s ready line: %s" % [pair[1], end.text])


func test_b143_the_stock_row_and_plan_say_what_was_set() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	o._fill(w, a, "fuel", 150)
	o._park(w, a, Freight13.CARRIER)
	do_cmd(w, 0, {"type": "network13_keep", "building_id": b.id, "key": "fuel", "amount": 200, "source": int(a.id)})
	var an := Network13.bunker_name(w, int(a.id))
	check_eq(Freight.row_text(w, b, "fuel"), "Fuel 0 / 400 · keep 200 · from %s" % an, "row text")
	var plan := Freight.plan_line(w, b, "fuel")
	check(plan != "Planning." and plan != "", "a plan line that says what happens next: %s" % plan)
	var hud: Object = o._hud(w, b, "stock")
	hud.set_meta(Freight.META_KEY, "fuel")
	o._redo(hud, b)
	var title := String(hud._card_title.text)
	check(title.contains("Fuel 0 / 400 · keep 200 · from %s" % an) and title.contains(plan), "the Stock line shows the row and the plan: %s" % title)
	check(not o._starts(hud, "From " + an).is_empty(), "the source button reads the bunker name: %s" % str(o._titles(hud)))
	o._free(hud)


func test_b147_trip_rows_keep_the_full_unit_name() -> void:
	check_eq(Page13.short_unit("Armored Personnel Carrier"), "Armored Personnel Carrier".left(21) + "…", "an over-long name is ellipsized, not cut to one word")
	check_eq(Page13.short_unit("Cold-War Tank"), "Cold-War Tank", "a name that fits stays whole")
	check_eq(Page13.short_unit("MB-10 Leviathan"), "Leviathan", "the MB prefix goes")


func test_b147_alert_lines_do_not_repeat_words() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var failed := {"type": "Network13ShipmentFailed", "owners": [0], "ship_id": 99, "reason": "Turned back: the link is shut.", "goods_lost": {}}
	var text := String(Page13.alert(w, failed, 0).text)
	check(not text.to_lower().contains("shipment · shipment") and text.begins_with("Shipment failed: "), "no repeated 'shipment': %s" % text)
	var plan_text := "No open link from Bunker 1 to Bunker 2: reopen Bunker 1 - Bunker 2."
	var next := Page13._plan_next(plan_text)
	check((plan_text + next).to_lower().count("reopen") == 1, "reopen is said once: %s" % (plan_text + next))


func test_b147_a_refusal_pressed_again_is_one_counted_line_clear_of_the_art() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var hud: Object = o._hud(w, s.bunkers[0], "floor")
	for i in 3:
		hud._push_alert("Hold is already on.", hud.HT.RED)
	hud._push_alert("Another plain refusal.", hud.HT.RED)
	BunkerHud.group_alerts(hud)
	var lines: Array = hud._alerts.map(func(a): return String(a.text))
	check_eq(lines, ["Hold is already on. (x3)", "Another plain refusal."], "three presses are one line with a count")
	BunkerHud.group_alerts(hud)
	check_eq(hud._alerts.map(func(a): return String(a.text)), lines, "grouping again changes nothing")
	hud.layer.root.size = Vector2(1600, 900)   # a real-sized canvas
	BunkerHud.place_alerts(hud)
	var cs: Vector2 = hud.layer.canvas_size()
	check(hud._left_scroll.position.y >= cs.y - hud.BOTTOM_H - 12.0 - (hud._left_scroll.get_child(0) as Control).get_combined_minimum_size().y - 0.5
			and hud._left_scroll.position.y > 300.0, "the alert lines sit low, above the bottom panel (y %s)" % str(hud._left_scroll.position.y))
	o._free(hud)
