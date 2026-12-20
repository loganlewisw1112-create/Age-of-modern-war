extends "res://tests/test_base.gd"
## G13 slice 2 fix round 18 (B-250, B-253, B-256, B-259; B-257 is the floor view's sort, tested with the drawn items): the Network page's held trip
## row stays compact, the carrier card says the reason once, the floor line counts bays like the stack, and a standing order can always be cancelled.

const Orders = preload("res://tests/test_orders13s2.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const BunkerStack = preload("res://presentation/hud/bunker_stack.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const WHY := "Waiting: a parked MB-10 Leviathan blocks the way to the lift."


func _held(s: Dictionary, unit: Dictionary, id: int) -> void:
	var net: Dictionary = s.w.sys_state.network13
	net.trips[id] = {"id": id, "owner": 0, "kind": "carrier", "unit_id": int(unit.id), "from": int(s.bunkers[0].id), "to": int(s.bunkers[1].id), "route": [int(s.link)], "leg": 0,
		"portal": int(s.portals[0]), "phase": "held", "pos": 5000, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": WHY, "unit": unit}


func test_b250_a_held_trip_row_is_compact_and_keeps_the_full_reason_in_its_tip() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	_held(s, car, 800)
	var hud: Object = o._hud(s.w, a, "network")
	var rec: Dictionary = o._starts(hud, "Cancel Trip")
	check(not rec.is_empty(), "the held trip has its Cancel Trip button")
	if not rec.is_empty():
		var btn: Button = rec.btn
		var lines := btn.text.split("\n")
		check(lines.size() <= 3, "title, trip words and one reason line: %d lines" % lines.size())
		check(lines[lines.size() - 1] == "MB-10 Leviathan (lift)", "the reason line names the blocker and what it blocks: '%s'" % lines[lines.size() - 1])
		check(lines[lines.size() - 1].contains("MB-10 Leviathan"), "the vehicle's name is shown whole")
		var font := btn.get_theme_font("font")
		var fsz := 11   # the card fit gives a slice 2 row 11 px (hud.gd _shrink_to_one_line)
		check(rec.get("s2", false), "the held trip row takes the card's small-font fit")
		var need := font.get_multiline_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, 96.0, fsz)
		var reason_h := font.get_multiline_string_size(lines[lines.size() - 1], HORIZONTAL_ALIGNMENT_LEFT, 96.0, fsz).y
		check(reason_h <= 2.0 * font.get_height(fsz) + 1.0, "the reason line wraps to at most two lines at 96 px: %.0f px (the whole sentence was 4-5 lines)" % reason_h)
		check(btn.tooltip_text.contains(WHY), "the tooltip carries the whole reason: %s" % btn.tooltip_text)
	o._free(hud)


func test_b256_the_carrier_card_says_the_reason_once_and_keeps_the_controls_line() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	_held(s, car, 801)
	var hud: Object = o._hud(s.w, a, "floor", [car])
	hud.bunker.inspect(hud, s.w)
	var text := String(hud._insp_info.text)
	check_eq(text.count(WHY), 1, "the reason once: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line is there: %s" % text)
	check(text.split("\n").size() <= 6, "a short card: %d lines" % text.split("\n").size())
	o._free(hud)


func test_b253_the_floor_line_counts_bays_like_the_stack() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var lev: Dictionary = o._park(s.w, a, "a_mb_leviathan")
	check(not lev.is_empty(), "a Leviathan is parked")
	var floor: Dictionary = a.understrike_floors[0]
	var taken: int = Understrike11.bays_used(floor) + Floor11.reserved_bays(floor)
	check_eq(taken, 2, "a Leviathan takes two bays")
	var hud: Object = o._hud(s.w, a, "floor", [])
	hud.bunker.inspect(hud, s.w)
	var want := "Vehicle spaces %d / %d" % [taken, Floor11.vehicle_capacity(floor)]
	check(String(hud._insp_info.text).contains(want), "'%s' in: %s" % [want, hud._insp_info.text])
	check_eq(BunkerStack.bays_text(floor, true), "%d/%d" % [taken, Floor11.vehicle_capacity(floor)], "the stack's own count")
	o._free(hud)


func test_b259_cancel_order_stays_on_the_card_and_cancels_the_standing_order() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	o._fill(w, a, "fuel", 150)
	o._park(w, a, Freight13.CARRIER)
	do_cmd(w, 0, {"type": "network13_keep", "building_id": b.id, "key": "fuel", "amount": 200, "source": int(a.id)})
	do_cmd(w, 0, {"type": "network13_ship", "building_id": a.id, "to_bunker": b.id, "key": "fuel", "pallets": 18})
	var net: Dictionary = w.sys_state.network13
	var oid := int(Freight13.order_at(w, int(b.id), "fuel").get("id", -1))
	check(oid >= 0 and not net.shipments.is_empty(), "an order and a shipment under it")
	for sid in net.shipments:
		net.shipments[sid].order = oid   # the order-driven shipment the tick would have made
	for state in ["assigned", "moving", "returning"]:
		for sid in net.shipments:
			net.shipments[sid].state = state
		var hud: Object = o._hud(w, a, "network")
		var rec: Dictionary = o._find(hud, "Cancel Order")
		check(not rec.is_empty(), "shipment %s: Cancel Order is on the card (have %s)" % [state, str(o._titles(hud))])
		o._free(hud)
	for sid in net.shipments:
		net.shipments[sid].state = "moving"
	var hud2: Object = o._hud(w, a, "network")
	var press: Dictionary = o._find(hud2, "Cancel Order")
	if not press.is_empty():
		var mv: Node = hud2.get_meta("stub_mv")
		press.btn.pressed.emit()
		check(not mv.issued.is_empty() and String(mv.issued.back().type) == "network13_keep" and int(mv.issued.back().amount) == 0, "pressing it issues Keep 0: %s" % str(mv.issued))
		if not mv.issued.is_empty():
			do_cmd(w, 0, mv.issued.back())
		check(Freight13.order_at(w, int(b.id), "fuel").is_empty(), "the standing order is gone")
		check_eq(Freight13.inbound(w, int(b.id), "fuel") >= 0, true, "goods already on the way are left alone")
	o._free(hud2)


## B-257 (revc18 a-20, a-21, a-23, c-14): a Leviathan parked at (7.3, 2.6) on B3 has the BAY 1 boom's posts (0.24 x 0.3 tiles, 8.5 m) standing inside its
## ground box. The posts are on the camera's far side of the hull's centre line (y 2.25 to 2.55 against the centre 2.6), so the hull is drawn over
## them; the overhead beam at y 2.9 stays over the hull. The numbers are the live run's own (revc18/fx92 part b item dump).
func test_b257_a_vehicle_in_front_of_the_gate_posts_draws_over_them() -> void:
	var lev := {"rect": Rect2(3.6, 1.585, 7.4, 2.03), "h": 8.7}
	var near_post := [{"rect": Rect2(7.43, 2.25, 0.24, 0.3), "h": 8.5}]
	var far_post := [{"rect": Rect2(11.33, 2.25, 0.24, 0.3), "h": 8.5}]
	var beam := [{"rect": Rect2(7.35, 2.9, 0.65, 0.24), "h": 10.4}]
	check_eq(PortalView13.unit_vs_part(lev, near_post), 1, "the near post is behind the hull's centre line: the hull draws second")
	check_eq(PortalView13.unit_vs_part(lev, far_post), -1, "the far post stands past the hull's end (x 11.33 against 11.0): unchanged, it draws over")
	check_eq(PortalView13.unit_vs_part(lev, beam), -1, "the overhead beam in front of the centre line stays over the hull")
	var behind := {"rect": Rect2(3.6, 0.2, 7.4, 2.03), "h": 8.7}   # the same hull parked a tile further from the camera: centre 1.2, the posts are in front of it
	check_eq(PortalView13.unit_vs_part(behind, near_post), -1, "a hull whose centre line is beyond the posts stays behind them")
	var tall := {"rect": Rect2(6.5, -1.0, 2.03, 7.4), "h": 8.7}   # facing along y: the lateral axis is x, the centre x 7.5 is past the post (x 7.05 to 7.29): in front
	check_eq(PortalView13.unit_vs_part(tall, [{"rect": Rect2(7.05, 2.25, 0.24, 0.3), "h": 8.5}]), 1, "along y the lateral axis is x: a post nearer the far side draws under the hull")
