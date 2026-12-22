extends "res://tests/test_base.gd"
## G13 slice 2 fix round 18 (B-250, B-253, B-256, B-259; B-257 is the floor view's sort, tested with the drawn items): the Network page's held trip
## row stays compact, the carrier card says the reason once, the floor line counts bays like the stack, and a standing order can always be cancelled.

const Orders = preload("res://tests/test_orders13s2.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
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
		var box: Vector2 = btn.get_theme_stylebox("normal").get_minimum_size()
		var inner := btn.custom_minimum_size - box
		var need_real := font.get_multiline_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, inner.x, fsz)
		check(need_real.y <= inner.y + 0.5, "B-266: the whole button text (%.0f px at the real %.0f px width; %.0f px at 96) fits the button the card fit gave it (%.0f px inside)" % [need_real.y, inner.x, need.y, inner.y])
		var card_h: float = HudScript.BOTTOM_H - 18.0 - hud._card_title.get_combined_minimum_size().y - 4.0
		check(hud._card_grid.get_combined_minimum_size().y <= card_h, "B-266: the grid of buttons (%.0f px) stays inside the card (%.0f px)" % [hud._card_grid.get_combined_minimum_size().y, card_h])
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
		var rec: Dictionary = _first_cancel(hud)
		check(not rec.is_empty(), "shipment %s: Cancel Order is on the card (have %s)" % [state, str(o._titles(hud))])
		o._free(hud)
	for sid in net.shipments:
		net.shipments[sid].state = "moving"
	var hud2: Object = o._hud(w, a, "network")
	var press: Dictionary = _first_cancel(hud2)
	if not press.is_empty():
		var mv: Node = hud2.get_meta("stub_mv")
		var inbound_before := Freight13.inbound(w, int(b.id), "fuel")
		check(inbound_before > 0, "B-266: there are goods on the way to leave alone (%d)" % inbound_before)
		press.btn.pressed.emit()
		check(not mv.issued.is_empty() and String(mv.issued.back().type) == "network13_keep" and int(mv.issued.back().amount) == 0, "pressing it issues Keep 0: %s" % str(mv.issued))
		if not mv.issued.is_empty():
			do_cmd(w, 0, mv.issued.back())
		check(Freight13.order_at(w, int(b.id), "fuel").is_empty(), "the standing order is gone")
		check_eq(Freight13.inbound(w, int(b.id), "fuel"), inbound_before, "B-266: goods already on the way are left alone (%d before, %d after)" % [inbound_before, Freight13.inbound(w, int(b.id), "fuel")])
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
	var post_x := [{"rect": Rect2(7.05, 2.25, 0.24, 0.3), "h": 8.5}]
	var tall_far := {"rect": Rect2(6.5, -4.0, 2.03, 7.4), "h": 8.7}   # B-266: centre (7.5, -0.3): past the post in x, short of it in y. Only the lateral axis x says 1
	check_eq(PortalView13.unit_vs_part(tall_far, post_x), 1, "along y the centre x decides, not the centre y: in front of the post")
	var tall_near := {"rect": Rect2(5.8, -1.0, 2.03, 7.4), "h": 8.7}   # centre (6.8, 2.7): short of the post in x, past it in y. Only the lateral axis x says -1
	check_eq(PortalView13.unit_vs_part(tall_near, post_x), -1, "along y a hull centred short of the post in x draws under it, whatever its y")


# ---------------------------------------------------------------- fx94: B-264, B-265, B-266, B-267
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const DANGLING := ["a", "an", "the", "of", "in", "at", "to", "on", "by", "for", "is", "are", "was", "and", "or", "no", "with", "from", "into", "than", "Waiting", "Stopped"]
const NAMES := ["MB-10 Leviathan", "Dray Freight Carrier", "vehicle"]
const SRC_FILES := ["res://sim/systems/trips13.gd", "res://sim/systems/links13.gd", "res://sim/systems/fullfloor13.gd"]


## Every full reason sentence the sim can put on a trip row, with the vehicle name it must keep ("" = none) and the words for what is blocked.
## The tails and sentences are spelled out here (HEAD's trips13.gd constants), and _source_reasons adds every constant and literal the source files hold now.
func _table() -> Array:
	var out: Array = []   # [sentence, must_keep, must_say]
	for name in NAMES:
		for t in [[" blocks the way to its bay.", "bay"], [" blocks the way to the portal.", "portal"], [" blocks the way to the lift.", "lift"], [" covers the lift landing.", "landing"],
				[" stands in the portal's lane.", "lane"], [" blocks its way.", "way"]]:
			out.append(["Waiting: a parked %s%s" % [name, t[0]], name, t[1]])
		out.append(["Waiting: %s is passing." % Trips13.with_article(name), name, "passing"])
	for rest in [["Waiting: another vehicle is driving across the hall.", "hall"], ["Waiting at the portal: another vehicle is driving across the hall.", "hall"],
			["Waiting: another vehicle goes first across the hall.", "hall"], ["Waiting at the portal: another vehicle goes first across the hall.", "hall"],
			["Waiting at the portal: a vehicle is turning in front of it.", "turn"], ["Waiting at the portal: a borer is working at the mouth.", "mouth"],
			["Waiting: a borer is working at the mouth.", "mouth"], ["Waiting at the portal: another vehicle is in the mouth.", "mouth"],
			["Waiting: a vehicle is coming out of the portal.", "portal"], ["Waiting: a vehicle is standing at the portal eye.", "eye"],
			["Waiting: a vehicle is driving clear of the portal eye.", "eye"], ["Waiting: a vehicle is driving by the portal eye.", "eye"],
			["Waiting: the way to the portal is blocked.", "portal"], ["Waiting: no power for the lift in Bunker 2.", "Bunker 2"],
			["Waiting: B3 is held by the enemy.", "B3"], ["Waiting: B3 of Bunker 2 is held by the enemy.", "B3"], ["Waiting at the portal: B3 of Bunker 2 is being restored.", "B3"],
			["Waiting: Bunker 2 is in enemy hands.", "Bunker 2"], ["Waiting at the portal: Bunker 2 is in enemy hands.", "Bunker 2"],
			["Waiting at the portal: no free bay on B3.", "B3"], ["Turned back: Bunker 2 is in enemy hands.", "Bunker 2"], ["Turned back: the link is blocked.", "link"],
			["Turned back again: the link is blocked.", "link"], ["Turned back: the way ahead is held by the enemy.", "enemy"], ["Turned back again: the way ahead is held by the enemy.", "enemy"],
			["Turned back: no open way to go on.", "way"], ["Stopped: the link is blocked ahead (cave-in). Waiting.", "cave-in"], ["Stopped: the link is blocked ahead (sabotage). Waiting.", "sabotage"],
			["Both ends of the tunnel are in enemy hands.", "enemy"], ["One end of the tunnel was destroyed and the other is in enemy hands.", "gone"],
			["The link is full: waiting at the portal.", "full"], ["Going on through the link.", "link"], ["There is no open link to Bunker 2.", "Bunker 2"],
			["The portal floor is busy: wait for the vehicle ahead.", "busy"], ["Bunker 2 was destroyed.", "Bunker 2"], ["The bunker was destroyed.", "destroyed"],
			["Waiting: moving 3 vehicle(s) off this floor.", "away"]]:
		out.append([rest[0], "", rest[1]])
	return out


## The reasons the source files hold right now: every `*_TAIL` constant behind a vehicle name, every other Waiting / Stopped / Turned back sentence constant or literal.
func _source_reasons() -> Array:
	var out: Array = []
	var re_const := RegEx.create_from_string("const (\\w+)\\s*:?=\\s*\"([^\"\\\\]*)\"")
	var re_lit := RegEx.create_from_string("\"((?:Waiting|Waiting at the portal|Stopped|Turned back|Turned back again): [^\"\\\\]*)\"")
	for path in SRC_FILES:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var text := f.get_as_text()
		for m in re_const.search_all(text):
			var nm := m.get_string(1)
			var val := m.get_string(2)
			if nm.ends_with("_TAIL") and val.begins_with(" "):
				for name in NAMES:
					out.append(["Waiting: a parked %s%s" % [name, val], name, ""])
			elif val.begins_with("Waiting for"):
				continue   # a card line of a queued vehicle, not a trip reason
			elif val.begins_with("Waiting") or val.begins_with("Stopped") or val.begins_with("Turned back"):
				out.append([val.replace("%s", "MB-10 Leviathan") if val.contains("%s") else val, "MB-10 Leviathan" if val.contains("%s") else "", ""])
		for m in re_lit.search_all(text):
			var lit := m.get_string(1)
			if lit.contains("%s%s"):
				continue   # a parked <name><tail>: covered by the tails above
			out.append([lit.replace("%s", "Bunker 2").replace("%d", "2"), "", ""])
	return out


func _lines(font: Font, text: String, width: float, fsz: int) -> float:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, fsz).y / font.get_height(fsz)


func _check_compact(font: Font, row: Array, seen: Array) -> void:
	var full := String(row[0])
	var got := NetworkPage13.clip_reason(full)
	seen.append(got)
	var lines := _lines(font, got, 96.0, 11)
	check(lines <= 2.01, "B-264/B-265: '%s' -> '%s' takes %.1f lines at 96 px (two at most)" % [full, got, lines])
	check(got != "" and not got.contains("\n"), "'%s' gives one non-empty line: '%s'" % [full, got])
	var last := got.trim_suffix("…").strip_edges().split(" ")
	check(not DANGLING.has(last[last.size() - 1]), "'%s' -> '%s' does not end on a dangling word" % [full, got])
	if String(row[1]) != "":
		check(got.to_lower().contains(String(row[1]).to_lower()), "'%s' keeps the blocker/place '%s': '%s'" % [full, row[1], got])
	if String(row[2]) != "":
		check(got.to_lower().contains(String(row[2]).to_lower()), "'%s' says what is blocked ('%s'): '%s'" % [full, row[2], got])
	check(not got.begins_with("Waiting") and not got.begins_with("Stopped"), "'%s' drops the lead word the phase already says: '%s'" % [full, got])


func test_b264_b265_every_trip_reason_is_two_lines_with_the_blocker_and_what_it_blocks() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	_held(s, car, 810)
	var hud: Object = o._hud(s.w, a, "network")
	var rec: Dictionary = o._starts(hud, "Cancel Trip")
	check(not rec.is_empty(), "a held trip row to take the card font from")
	if not rec.is_empty():
		var font: Font = rec.btn.get_theme_font("font")
		var seen: Array = []
		var rows: Array = _table()
		var from_src := _source_reasons()
		check(from_src.size() >= 20, "the source scan found the reasons (%d)" % from_src.size())
		rows.append_array(from_src)
		for id in Content.table("units"):   # the real vehicle names a bunker floor parks: each with every tail
			var d: Dictionary = Content.unit(String(id))
			if d.has("understrike_lift_class") and String(d.get("name", "")) != "" and not NAMES.has(String(d.name)):
				for t in [" blocks the way to its bay.", " blocks the way to the portal.", " blocks the way to the lift.", " covers the lift landing.", " stands in the portal's lane.", " blocks its way."]:
					rows.append(["Waiting: a parked %s%s" % [d.name, t], String(d.name), ""])
				rows.append(["Waiting: %s is passing." % Trips13.with_article(String(d.name)), String(d.name), "passing"])
		for row in rows:
			_check_compact(font, row, seen)
		check_eq(NetworkPage13.clip_reason("Waiting: a parked MB-10 Leviathan stands in the portal's lane."), "MB-10 Leviathan (portal lane)", "B-264: the lane-hold reason keeps the name and what it blocks")
		check_eq(NetworkPage13.clip_reason("Waiting: a parked Dray Freight Carrier stands in the portal's lane."), "Dray Freight Carrier (lane)", "B-264: a long vehicle name takes the one-word form")
		check_eq(NetworkPage13.clip_reason("Turned back: Bunker 2 is in enemy hands."), "Bunker 2 in enemy hands", "B-265: the turn-back reason names the bunker")
		check_eq(NetworkPage13.clip_reason("Waiting: no power for the lift in Bunker 2."), "No lift power in Bunker 2", "B-265: the power reason names the bunker")
		# an unknown long reason: cut at a word boundary, never on a dangling word, still a phrase
		var odd := NetworkPage13.clip_reason("Waiting: the freight lift in Bunker 2 is out of oil and waits for a crew to come.")
		check(odd.ends_with("…") and odd.length() <= NetworkPage13.REASON_MAX + 1, "B-265: an unknown reason is cut short with an ellipsis: '%s'" % odd)
		check(odd.begins_with("The freight lift in Bunker 2"), "B-265: and keeps its first words, not 'Waiting:': '%s'" % odd)
		check(not DANGLING.has(odd.trim_suffix("…").split(" ")[odd.trim_suffix("…").split(" ").size() - 1]), "B-265: and does not end on a little word: '%s'" % odd)
		check_eq(NetworkPage13.clip_reason("Going on."), "Going on", "a short unknown reason is kept whole")
		# the same reasons on the real row: the button's text stays inside the card for every one of them
		var net: Dictionary = s.w.sys_state.network13
		var card_h: float = HudScript.BOTTOM_H - 18.0 - hud._card_title.get_combined_minimum_size().y - 4.0
		var worst := 0.0
		for row in rows:
			net.trips[810].reason = String(row[0])
			o._redo(hud, a)
			var r2: Dictionary = o._starts(hud, "Cancel Trip")
			if r2.is_empty():
				check(false, "the row is on the page for '%s'" % row[0])
				continue
			var grid_h: float = hud._card_grid.get_combined_minimum_size().y
			var btn_h: float = (r2.btn as Button).get_combined_minimum_size().y
			worst = maxf(worst, grid_h)
			check(grid_h <= card_h and btn_h <= card_h, "'%s': the button (%.0f px) and the grid (%.0f px) stay inside the card (%.0f px)" % [row[0], btn_h, grid_h, card_h])
			check(String(r2.btn.tooltip_text).contains(String(row[0])), "'%s' is whole in the tooltip" % row[0])
		check(worst > 0.0, "the grid was measured (%.0f px of %.0f)" % [worst, card_h])
	o._free(hud)


func _ordered(o) -> Dictionary:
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
	for sid in net.shipments:
		net.shipments[sid].order = oid
	s["oid"] = oid
	return s


func _cancel_recs(hud: Object) -> Array:
	return hud._card_buttons.filter(func(r): return is_instance_valid(r.btn) and String(r.btn.text).contains("Cancel Order"))


func test_b267_a_shipment_row_keeps_its_name_and_offers_cancel_order_and_two_are_told_apart() -> void:
	var o = Orders.new()
	var s: Dictionary = _ordered(o)
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var first_id: int = net.shipments.keys()[0]
	for state in ["assigned", "to_source", "loading", "moving", "held", "unloading", "returning"]:
		net.shipments[first_id].state = state
		var hud: Object = o._hud(w, a, "network")
		var recs := _cancel_recs(hud)
		check_eq(recs.size(), 1, "B-267: shipment %s has one Cancel Order button (have %s)" % [state, str(o._titles(hud))])
		if recs.size() == 1:
			var t := String(recs[0].btn.text)
			check(t.begins_with("Fuel B1>B2"), "the face keeps the label 'Fuel B1>B2' (%s): %s" % [state, t.replace("\n", " | ")])
			check(t.contains("x6"), "and the amount in pallets (%s): %s" % [state, t.replace("\n", " | ")])
		o._free(hud)
	net.shipments[first_id].state = "moving"
	var twin: Dictionary = (net.shipments[first_id] as Dictionary).duplicate(true)
	twin.id = first_id + 50
	twin.state = "assigned"
	var gk := "goods" if not (twin.get("goods", {}) as Dictionary).is_empty() else "want"
	twin[gk] = {"fuel": Freight13.pallet_size() * 2}
	net.shipments[int(twin.id)] = twin
	var hud2: Object = o._hud(w, a, "network")
	var two := _cancel_recs(hud2)
	check_eq(two.size(), 2, "two shipments under one order: two rows (have %s)" % str(o._titles(hud2)))
	if two.size() == 2:
		check(String(two[0].btn.text) != String(two[1].btn.text), "B-267: the two rows are told apart: '%s' / '%s'" % [String(two[0].btn.text).replace("\n", " | "), String(two[1].btn.text).replace("\n", " | ")])
		check(String(two[0].btn.text).contains("moving") != String(two[1].btn.text).contains("moving"), "by state: one says moving")
		check(String(two[0].btn.text).contains("x6") != String(two[1].btn.text).contains("x6"), "and by size: one is 6 pallets")
		for r in two:
			check(not r.get("cmd", {}).is_empty() and String(r.cmd.type) == "network13_keep" and int(r.cmd.amount) == 0, "each still cancels the order: %s" % str(r.get("cmd", {})))
	o._free(hud2)


func _first_cancel(hud: Object) -> Dictionary:
	var all := _cancel_recs(hud)
	return all[0] if not all.is_empty() else {}


const PLAIN_WHY := "Waiting: a parked MB-10 Leviathan blocks its way."


## B-268 (B-263.hud): a carrier with no trip, standing for a hull under a plain order, says why on its card: once, the whole sentence, the controls line kept.
func test_b268_a_carrier_without_a_trip_shows_the_reason_its_order_carries_and_loses_it_when_cleared() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	var floor: Dictionary = a.understrike_floors[0]
	car.uorder = {"type": "move", "floor_id": int(floor.id), "path": [Vector2(3.0, 3.0)], "wait13": PLAIN_WHY}
	check(Network13.trip_of(s.w, int(car.id)).is_empty(), "the carrier has no trip")
	var hud: Object = o._hud(s.w, a, "floor", [car])
	hud.bunker.inspect(hud, s.w)
	var text := String(hud._insp_info.text)
	check_eq(text.count(PLAIN_WHY), 1, "the whole reason once: %s" % text)
	check(text.contains("MB-10 Leviathan"), "the blocker's name is on the card: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line is there: %s" % text)
	check(text.split("\n").size() <= 6, "a short card: %d lines" % text.split("\n").size())
	car.uorder.erase("wait13")   # the sim cleared it (Trips13.step_blocked erases it at every step)
	hud.bunker.inspect(hud, s.w)
	text = String(hud._insp_info.text)
	check(not text.contains("Waiting") and not text.contains("Leviathan"), "the reason is gone once cleared: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line stays: %s" % text)
	o._free(hud)


## Every state the sim can give a shipment: read from the job's own source, so a new state cannot be added without a phrase on the row.
func _ship_states() -> Array:
	var src := FileAccess.get_file_as_string("res://sim/systems/freight13.gd")
	var out: Array = []
	for pat in ['ship\\.state = "(\\w+)"', '"state": "(\\w+)"', 'BEFORE_DELIVERY := \\[([^\\]]*)\\]']:
		for m in RegEx.create_from_string(pat).search_all(src):
			for st in String(m.get_string(1)).replace('"', "").replace(" ", "").split(",", false):
				if not out.has(st):
					out.append(st)
	return out


## B-274 (revc20 S2-play-review-8 f2): a shipment in state assigned already has its carrier and trip (Freight13._start refuses otherwise), but its row said
## "Cancel Order · no carrier yet". Every state gets a short phrase that is true of it, on the row, in the tooltip text and in the one table.
func test_b274_every_shipment_state_has_a_true_short_phrase() -> void:
	var states := _ship_states()
	for st in ["assigned", "to_source", "loading", "moving", "held", "unloading", "returning"]:
		check(states.has(st), "the sim source names state %s (have %s)" % [st, str(states)])
	check(states.size() >= 7, "found the states in the source: %s" % str(states))
	for st in states:
		check(NetworkPage13.SHIP_SHORT.has(st) and NetworkPage13.SHIP_WORDS.has(st), "state %s has a short phrase and a long one" % st)
	var truth := {"assigned": "carrier", "to_source": "carrier", "loading": "loading", "moving": "moving", "held": "held", "unloading": "unloading", "returning": "delivered"}
	var o = Orders.new()
	var s: Dictionary = _ordered(o)
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var first_id: int = net.shipments.keys()[0]
	var ship: Dictionary = net.shipments[first_id]
	check(int(ship.carrier) >= 0 and int(ship.trip) >= 0, "the sim gave the shipment a carrier (%d) and a trip (%d) at assignment" % [int(ship.carrier), int(ship.trip)])
	for st in states:
		ship.state = st
		var hud: Object = o._hud(w, a, "network")
		var recs := _cancel_recs(hud)
		check_eq(recs.size(), 1, "state %s: one Cancel Order button" % st)
		if recs.size() == 1:
			var t := String(recs[0].btn.text).replace("\n", " | ")
			var want := String(truth.get(st, ""))
			check(want != "" and t.to_lower().contains(want), "state %s says '%s': %s" % [st, want, t])
			check(not t.contains("no carrier") and not t.contains("waiting for a carrier"), "state %s does not say there is no carrier: %s" % [st, t])
			for line in String(recs[0].btn.text).split("\n"):
				check(not String(line).is_empty(), "state %s has no empty line" % st)
		o._free(hud)


## B-275 (revc20 S2-play-review-8 item 6): on a full Storage floor the last line of the card ("them") sat on the bottom edge of the window. The card is
## 345 px wide and shows 7 rows of 14 pt text (1600 x 900 window, revc20 x-03); the Storage lines wrapped into 9 rows. Every line is one row and the lot fits.
const UiKitS = preload("res://presentation/ui5/kit/ui_kit.gd")
const CARD_W := 335.0
const CARD_ROWS := 7
func test_b275_a_full_storage_card_fits_in_its_rows_without_wrapping() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	for pair in [[2, "storage"], [1, "workshop"]]:
		a.understrike_floors[int(pair[0])].room.full13 = pair[1]
		var hud: Object = o._hud(s.w, a, "floor", [], int(pair[0]))
		hud.bunker.inspect(hud, s.w)
		var font: Font = UiKitS.font(false)
		var rows := 0.0
		for line in String(hud._insp_info.text).split("\n"):
			var n := font.get_multiline_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, CARD_W, 14).y / font.get_height(14)
			check(n <= 1.01, "%s card: '%s' is one row at %d px (%.1f)" % [pair[1], line, int(CARD_W), n])
			rows += maxf(n, 1.0)
		check(rows <= CARD_ROWS + 0.01, "%s card: %.0f rows, at most %d fit" % [pair[1], rows, CARD_ROWS])
		o._free(hud)


# ---------------------------------------------------------------- s2-fx97: B-276 lift reasons on the unit card, B-277 the reason a no-order carrier keeps on the unit, B-273 words
const LIFT_WHY := "Waiting: a parked IFV covers the lift landing."
const QUEUE_WHY := "Waiting: the Dray Freight Carrier waits in the lift: a parked IFV covers B2's lift landing."


func _card(o, s: Dictionary, a: Dictionary, car: Dictionary) -> String:
	var hud: Object = o._hud(s.w, a, "floor", [car])
	hud.bunker.inspect(hud, s.w)
	var text := String(hud._insp_info.text)
	o._free(hud)
	return text


func _ride(a: Dictionary, car: Dictionary) -> Dictionary:
	var dest: Dictionary = a.understrike_floors[1]
	a.understrike_transfer = {"unit_ids": [int(car.id)], "from": int(a.understrike_floors[0].id), "to": int(dest.id), "ticks": 0, "total": 2}
	return dest


func test_b276_riding_the_lift_shows_the_reason_once_and_loses_it_when_cleared() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	var dest := _ride(a, car)
	car.uorder = {"type": "move", "floor_id": int(dest.id), "path": [], "wait13": LIFT_WHY}
	var text := _card(o, s, a, car)
	check(text.contains("Riding the lift to B2"), "it rides to B2: %s" % text)
	check_eq(text.count(LIFT_WHY), 1, "B-276: the whole reason once: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line is there: %s" % text)
	check(text.split("\n").size() <= 6, "a short card: %d lines" % text.split("\n").size())
	car.uorder.erase("wait13")
	text = _card(o, s, a, car)
	check(text.contains("Riding the lift to B2") and not text.contains("Waiting") and not text.contains("IFV"), "gone once the sim clears it: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line stays: %s" % text)


func test_b276_waiting_for_the_lift_shows_the_reason_once_and_loses_it_when_cleared() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	var dest: Dictionary = a.understrike_floors[1]
	car.uorder = {"type": "move", "floor_id": int(dest.id), "path": [], "phase": "lift", "wait13": QUEUE_WHY}
	var text := _card(o, s, a, car)
	check(text.contains("Waiting for the lift to B2"), "it waits for the lift: %s" % text)
	check_eq(text.count(QUEUE_WHY), 1, "B-276: the whole reason once: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line is there: %s" % text)
	car.uorder.erase("wait13")
	text = _card(o, s, a, car)
	check(text.contains("Waiting for the lift to B2") and not text.contains("IFV"), "gone once cleared: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line stays: %s" % text)


func test_b277_a_carrier_riding_with_no_order_shows_the_reason_kept_on_the_unit() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	var dest := _ride(a, car)
	car.erase("uorder")
	car[Trips13.CABIN_WHY] = LIFT_WHY
	var text := _card(o, s, a, car)
	check(text.contains("Riding the lift to B%d" % (Floor11.floor_index(a, int(dest.id)) + 1)), "it rides to the cabin's stop, not B0: %s" % text)
	check_eq(text.count(LIFT_WHY), 1, "B-277: the whole reason once: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line is there: %s" % text)
	car.erase(Trips13.CABIN_WHY)
	text = _card(o, s, a, car)
	check(text.contains("Riding the lift") and not text.contains("Waiting") and not text.contains("IFV"), "gone with the key: %s" % text)


func test_b273_the_passing_reason_of_an_article_name_is_clipped() -> void:
	check_eq(NetworkPage13.clip_reason("Waiting: an IFV is passing."), "IFV passing", "B-273: 'an IFV' clips like 'a Dray'")
	check_eq(NetworkPage13.clip_reason("Waiting: an MB-10 Leviathan is passing."), "MB-10 Leviathan passing", "and an MB")
	check_eq(NetworkPage13.clip_reason("Waiting: a Dray Freight Carrier is passing."), "Dray Freight Carrier passing", "and the 'a' form")


const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")


## B-281 (reva35 f5): the Stock page's plan line said "Goods on the way: waiting for a carrier." for an assigned shipment, which already has its
## carrier and trip. It now reads the one table the Network page reads (FreightPage13.SHIP_WORDS), so every live state says what is true.
func test_b281_the_stock_page_says_the_same_true_words_as_the_network_page() -> void:
	check(NetworkPage13.SHIP_WORDS == FreightPage13.SHIP_WORDS and NetworkPage13.SHIP_SHORT == FreightPage13.SHIP_SHORT, "one table for both pages")
	var o = Orders.new()
	var s: Dictionary = _ordered(o)
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var ship: Dictionary = net.shipments[net.shipments.keys()[0]]
	for st in FreightPage13.SHIP_LIVE:
		ship.state = st
		var lines: Array = []
		for e in s.bunkers:
			for key in Stock13.keys_of(w, int(e.owner)):
				var line := FreightPage13.plan_line(w, e, String(key))
				if line.begins_with("Goods on the way: "):
					lines.append(line)
		check_eq(lines.size(), 1, "state %s: one plan line names the shipment (%s)" % [st, str(lines)])
		for line in lines:
			check_eq(String(line), "Goods on the way: %s." % String(NetworkPage13.SHIP_WORDS[st]), "state %s: the Network page's words" % st)
			check(not String(line).contains("waiting for a carrier"), "state %s never says it waits for a carrier: %s" % [st, line])


## B-282 (reva35 f6): the hint that a carrier loads goods on the portal floor (cut from the Storage card by B-275) is on every Stock row's tooltip.
func test_b282_the_stock_rows_say_a_carrier_loads_on_the_portal_floor() -> void:
	var o = Orders.new()
	var s: Dictionary = _ordered(o)
	var w: SimWorld = s.w
	var rows: Array = FreightPage13.rows(w, s.bunkers[0])
	check(not rows.is_empty(), "fixture: Stock rows")
	for r in rows:
		check(String(r.tip).ends_with(FreightPage13.LOAD_HINT) and FreightPage13.LOAD_HINT.contains("portal floor"), "row %s's tooltip ends with the hint: %s" % [String(r.key), String(r.tip)])


## B-287 (orch ruling; reva36 f4): the Stock page said "Goods on the way: held." (and bare "loading", "moving"): the shared table had taken the
## Network page's row words. Every live phrase is full and plain and says who is held, loading or moving; the row keeps its short form.
func test_b287_the_stock_page_says_who_is_held_loading_or_moving() -> void:
	var o = Orders.new()
	var s: Dictionary = _ordered(o)
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var ship: Dictionary = net.shipments[net.shipments.keys()[0]]
	var want := {"loading": "carrier loading", "moving": "carrier moving", "held": "carrier held in the link"}
	for st in FreightPage13.SHIP_LIVE:
		var words := String(FreightPage13.SHIP_WORDS[st])
		check(words.begins_with("carrier ") and words.split(" ").size() >= 2, "state %s: a full phrase that names the carrier (%s)" % [st, words])
		if want.has(st):
			check_eq(words, String(want[st]), "state %s says who" % st)
		ship.state = st
		for e in s.bunkers:
			for key in Stock13.keys_of(w, int(e.owner)):
				var line := FreightPage13.plan_line(w, e, String(key))
				if line.begins_with("Goods on the way: "):
					check(line != "Goods on the way: %s." % st, "state %s: never the bare word (%s)" % [st, line])
	for st in ["loading", "moving", "held"]:
		check(String(FreightPage13.SHIP_SHORT[st]).length() <= 9, "the row's short form of %s stays short (%s)" % [st, String(FreightPage13.SHIP_SHORT[st])])


## B-305 (orch round22; reva38's R38v rebuilt): the unit card says Repairing only when the sim repairs the vehicle this tick (one sim gate:
## bay, power, switched on, fit-out done, sector working), else one line that says why not. Each case is checked against 30 real ticks.
func test_b305_the_card_says_repairing_only_when_the_sim_repairs_and_else_why_not() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var u: Dictionary = o._park(w, a, "a_old_tank", 0)
	var home: Dictionary = Floor11.floor_of(a, u)
	var longest := "Damaged: park it on a Workshop floor for repairs".length()
	for c in [["on", {}], ["off", {"off13": true}], ["building", {"remaining_ticks": 900}], ["sector", {}], ["fit", {"up13": {"phase": "fit"}}]]:
		home.room = {"id": 6161, "type": "workshop", "full13": "workshop", "remaining_ticks": 0}
		(home.room as Dictionary).merge(c[1], true)
		home.erase("repair_ticks")
		if c[0] == "sector":
			home.repair_ticks = 900
		var pts: Array = SimWorld.FullFloor13.bay_points(home)
		if not check(not pts.is_empty(), "fixture: the full Workshop has repair bays"):
			return
		u.ufp = SimWorld.FullFloor13._run_spot(pts, 0, SimWorld.FullFloor13._size(u))
		u.erase("uorder")
		u.hp = 10
		var hud: Object = o._hud(w, a, "floor", [u], Floor11.floor_index(a, int(home.id)))
		hud.bunker.inspect(hud, w)
		var lines: PackedStringArray = String(hud._insp_info.text).split("\n")
		o._free(hud)
		var why := Array(lines).filter(func(l): return String(l).begins_with("No repairs:"))
		if c[0] == "fit":   # fit-out moves vehicles off the floor: the card alone
			check(not lines.has("Repairing") and why.size() == 1, "fit: no Repairing, one line says why: %s" % str(lines))
			continue
		for i in 30:
			w.step()
		var healed := float(u.hp) > 10.0
		check_eq(healed, c[0] == "on", "%s: the sim repairs it only when switched on, built, powered and secure" % c[0])
		check_eq(lines.has("Repairing"), healed, "%s: Repairing exactly when the sim repairs it (hp %d): %s" % [c[0], int(u.hp), str(lines)])
		if not healed:
			check(why.size() == 1, "%s: one line says why not: %s" % [c[0], str(lines)])
			check(why.size() == 1 and String(why[0]).length() <= longest, "%s: and it fits the card's line" % c[0])
	home.room = {"id": 6161, "type": "workshop", "full13": "workshop", "remaining_ticks": 0}
	var u11 = load("res://sim/systems/understrike11.gd")   # untyped: the RED run on old code fails here, not at parse
	check_eq(u11.call("repair_why", w, a, home, u, false), "No repairs: the bunker has no power", "no power: the sim gate says why")


## dbg39 (B-305 card): a damaged vehicle parked in a repair bay of a switched-off full Workshop: its card never says Repairing and says why
## in the sim's own words (Understrike11.repair_why), once, on one line that fits the card.
func test_dbg39_a_switched_off_full_workshop_card_says_why_it_is_not_repairing() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var u: Dictionary = o._park(w, a, "a_old_tank", 0)
	var home: Dictionary = Floor11.floor_of(a, u)
	home.room = {"id": 6162, "type": "workshop", "full13": "workshop", "remaining_ticks": 0, "off13": true}
	home.erase("repair_ticks")
	var pts: Array = SimWorld.FullFloor13.bay_points(home)
	if not check(not pts.is_empty(), "fixture: the full Workshop has repair bays"):
		return
	u.ufp = SimWorld.FullFloor13._run_spot(pts, 0, SimWorld.FullFloor13._size(u))
	u.erase("uorder")
	u.hp = 10
	check_eq(Understrike11.repair_why(w, a, home, u), "No repairs: the Workshop is switched off", "fixture: the sim gate says it is switched off")
	var hud: Object = o._hud(w, a, "floor", [u], Floor11.floor_index(a, int(home.id)))
	hud.bunker.inspect(hud, w)
	var lines: PackedStringArray = String(hud._insp_info.text).split("\n")
	o._free(hud)
	check(not lines.has("Repairing"), "never Repairing: %s" % str(lines))
	check_eq(Array(lines).count("No repairs: the Workshop is switched off"), 1, "the line says it is switched off, once: %s" % str(lines))
	check(Array(lines).all(func(l): return not String(l).begins_with("Damaged:")), "no other repair line: %s" % str(lines))
	check("No repairs: the Workshop is switched off".length() <= "Damaged: park it on a Workshop floor for repairs".length(), "it fits the card's line")


## dbg39: a vehicle riding the lift cabin: right-click on the lift, stairs or floor gives it a move order (UnderFloorView._right_click), which it
## keeps through the ride and drives after. Its card says that, on one line, and never that the lift sends it to the surface.
func test_dbg39_a_cabin_riders_card_hint_says_what_its_right_click_does() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(s.w, a, Freight13.CARRIER)
	_ride(a, car)
	var hint: String = load("res://presentation/hud/bunker_hud.gd").CABIN_HINT
	var text := _card(o, s, a, car)
	check(text.contains(hint), "the cabin hint is on the card: %s" % text)
	check(not text.contains("send it to the surface"), "never says the lift sends it to the surface: %s" % text)
	check(hint.length() <= "Right-click the floor to move · A attack-move · S stop · H hold".length(), "one line that fits (%d)" % hint.length())
	var floor: Dictionary = a.understrike_floors[2]
	s.w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(car.id)], "order": "move",
		"floor_id": int(floor.id), "target_x": 8.0, "target_y": 6.0})
	s.w.step()
	var order: Dictionary = car.get("uorder", {})
	check(String(order.get("type", "")) == "move" and int(order.get("floor_id", -1)) == int(floor.id), "the right-click's order is a move it keeps: %s" % str(order))
	check(Floor11.in_cabin(a, int(car.id)) and String(order.get("phase", "")) == "lift", "it rides on first, still in the cabin: %s" % str(order))
	var plain: Dictionary = o._park(s.w, a, "a_old_tank", 0)
	var t2 := _card(o, s, a, plain)
	check(t2.contains("to send it to the surface") and not t2.contains(hint), "a parked vehicle keeps the surface hint: %s" % t2)


## s2-dbg46 (dbg44 warn network_page.cancel_via): Cancel Trip of an arrival that waits in the link at its destination portal. The sim takes it only
## from the bunker it waits at, so every page issues it from there: the Network page of either bunker, and the floor page of the destination
## (nothing selected). The sim takes the order the button gives, and the vehicle stands on the floor it waited at.
func test_dbg46_cancel_trip_of_an_arrival_waiting_at_its_destination_works_from_every_page() -> void:
	for page in [[0, "network"], [1, "network"], [1, "floor"]]:
		var tag := "bunker %d, %s page" % [int(page[0]) + 1, String(page[1])]
		var o = Orders.new()
		var s: Dictionary = o._scene()
		var w: SimWorld = s.w
		var b: Dictionary = s.bunkers[1]
		var unit: Dictionary = o._park(w, s.bunkers[0], "ifv")
		Floor11.floor_of(s.bunkers[0], unit).vehicles.erase(unit)
		_held(s, unit, 802)
		var trip: Dictionary = w.sys_state.network13.trips[802]
		trip.merge({"kind": "", "phase": "at_portal", "portal": int(s.portals[1])}, true)
		var hud: Object = o._hud(w, s.bunkers[int(page[0])], String(page[1]))
		var rec: Dictionary = o._starts(hud, "Cancel Trip")
		if check(not rec.is_empty(), "%s: Cancel Trip is there" % tag):
			check(not rec.btn.disabled, "%s: it is live (%s)" % [tag, rec.btn.tooltip_text])
			rec.btn.pressed.emit()
			var sent: Array = hud.get_meta("stub_mv").issued
			if check_eq(sent.size(), 1, "%s: one order" % tag):
				var cmd: Dictionary = sent[0]
				check_eq(int(cmd.building_id), int(b.id), "%s: issued from the bunker it waits at" % tag)
				check_eq(w.preview_command(cmd), "", "%s: the sim takes it" % tag)
				w.submit(cmd)
				w.step()
				check(not w.sys_state.network13.trips.has(802) and int(Floor11.floor_of(b, unit).get("id", -1)) == int(b.understrike_floors[0].id), "%s: the trip is over and the IFV stands on the portal floor" % tag)
		o._free(hud)


## s2-dbg46: the same for several selected vehicles that drive through a bunker on the way (neither the first nor the last of their trips).
func test_dbg46_cancel_trips_of_a_selection_is_issued_from_the_bunker_they_are_in() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.bunkers[1]
	var units: Array = [o._park(w, b, "ifv"), o._park(w, b, "a_old_tank", 1)]
	for i in 2:
		_held(s, units[i], 803 + i)
		w.sys_state.network13.trips[803 + i].merge({"kind": "", "phase": "to_portal", "portal": int(s.portals[1]), "unit": {}}, true)
	var hud: Object = o._hud(w, b, "floor", units)
	var rec: Dictionary = o._starts(hud, "Cancel 2 Trips")
	if check(not rec.is_empty(), "Cancel 2 Trips is there (%s)" % str(o._titles(hud))):
		rec.btn.pressed.emit()
		var sent: Array = hud.get_meta("stub_mv").issued
		check_eq(sent.size(), 2, "the sim takes both orders")
		check(sent.all(func(c): return int(c.building_id) == int(b.id)), "issued from the bunker they are in: %s" % str(sent))
	o._free(hud)


## B-325 / B-326: the reasons that name a vehicle keep the name and say what it is about at button width.
func test_b325_the_named_hall_reasons_are_clipped() -> void:
	for name in NAMES.slice(0, 2):
		for t in [["Waiting: the %s goes first across the hall.", "hall"], ["Waiting at the portal: the %s goes first across the hall.", "hall"],
				["Waiting: the %s is driving across the hall.", "hall"], ["Making way: the %s needs to pass.", "pass"], [Trips13.RING_STUCK, "room"],
				["Waiting: the %s is on Hold on this floor. Take it off Hold or move it.", "Hold"],
				["Waiting: the %s finds no clear bay on another floor. Move a vehicle there out of the way.", "bay"],
				[Trips13.LANE_WAIT, "turn"], [Trips13.LANE_WAIT_STAND, "portal"], [Trips13.BORER_WAIT, "mouth"], [Trips13.BORER_WAIT_OUT, "mouth"], [Trips13.MOUTH_WAIT, "mouth"], [Trips13.MOUTH_WAIT_OUT, "portal"],
				[Trips13.MOUTH_WAIT_EYE, "eye"], [Trips13.MOUTH_WAIT_MOVE, "eye"], [Trips13.MOUTH_WAIT_DRIVE, "eye"]]:
			var short := NetworkPage13.clip_reason(String(t[0]) % name)
			check(name in short and String(t[1]) in short and not short.ends_with("…"), "'%s' -> '%s'" % [String(t[0]) % name, short])
