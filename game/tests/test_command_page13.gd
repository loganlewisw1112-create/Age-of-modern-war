extends "res://tests/hud13s4_base.gd"
## G13 slice 4 (FLR-04, DEF-02, DEF-04): the Command Post page, its buttons on other cards and its alerts (command_page13.gd), and the attack cards and the one
## alert line of each attack (attack_page13.gd). State in, right button and right words out.

const Page = preload("res://presentation/hud/command_page13.gd")
const Attack = preload("res://presentation/hud/attack_page13.gd")
const Rail = preload("res://presentation/hud/rail_page13.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const Command13 = preload("res://sim/systems/command13.gd")
const Attacks13 = preload("res://sim/systems/attacks13.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")


func _post(w: SimWorld, n := 3) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0]
	while e.understrike_floors.size() < n:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
	e.understrike_infantry = []
	Command13.build_now(w, e)
	return e


func _squad(w: SimWorld, e: Dictionary, n: int, squad: int) -> Array:
	var ids: Array = []
	for i in n:
		var id := w.spawn_unit("rifleman", 0, e.pos)
		w.entities[id].squad = squad
		ids.append(id)
	Understrike.quarter_squad(w, e, ids)
	for id in ids:
		Floor11.find_unit(e, id).understrike_floor_id = int(e.understrike_floors[0].id)
	return ids


func _raid(w: SimWorld, floor: Dictionary) -> void:
	floor.raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick}


# ---------------------------------------------------------------- the command post
func test_orders_are_pressed_on_and_off_and_say_why_not() -> void:
	var w := _world()
	var e := _post(w)
	var b := int(e.id)
	for order in ["auto", "lock"]:
		var c := Page.card(w, b)
		var btn := _btn(c, String(Page.NAMES[order]))
		check(String(btn.sub).contains("free"), "%s says its price" % order)
		_press(w, btn, order)
		check(bool(Command13.page(w, b).orders[order].on), "%s stands" % order)
	var open := _btn(Page.card(w, b), "Open Bunker")
	check_eq(String(open.get("sub", "")), "3 floors sealed · free", "the lock button turns into Open Bunker and counts the floors")
	_press(w, open, "open the bunker")
	check(not Floor11.locked(e.understrike_floors[1]), "the floors are open again")
	var send := _btn(Page.card(w, b), "Send Reaction Force")
	check_eq(w.preview_command((send.cmd as Dictionary).merged({"issuer": 0})), "Choose the reaction force first.", "no force yet: the button carries the simulation's reason")
	check_eq(String(_btn(Page.card(w, b), "Reaction Force").why), "Nobody is in it yet: select units and press Add Selected.", "nothing to show yet")
	check(String(_btn(Page.card(w, b), "Add Selected").why) != "", "nothing selected: Add Selected says so")


func test_the_force_is_picked_shown_and_taken_off() -> void:
	var w := _world()
	var e := _post(w)
	var b := int(e.id)
	var four := _squad(w, e, 4, 7)
	var two := _squad(w, e, 2, 8)
	_press(w, _btn(Page.card(w, b, "post", four + two), "Add Selected"), "add both squads")
	var c := Page.card(w, b, "force")
	check(String(Page.card(w, b).lines[-2]).contains("2 of 2 squads"), "the card counts the squads (%s)" % str(Page.card(w, b).lines))
	check_eq(c.buttons.size(), 3, "one button for each squad and Stand Down All")
	var off: Array = String(c.buttons[0].sub).split("\n")   # who on the first line under the order, where on the second
	check(String(off[0]).ends_with(" x4"), "a squad leaves as one (%s)" % str(off))
	check(off.size() == 2 and String(off[1]).begins_with("B1"), "it says where it is")
	_press(w, c.buttons[1], "take the second squad off")
	check_eq(int(Command13.page(w, b).squads), 1, "one squad left")
	check_eq(String(_btn(Page.card(w, b, "post", four), "Add Selected").why), "These units are already in the reaction force.", "no second time")
	_press(w, _btn(Page.card(w, b), "Send Reaction Force"), "send")
	_raid(w, e.understrike_floors[2])
	_run(w, 40)
	c = Page.card(w, b)
	check(c.lines.any(func(l): return String(l).contains("answers the raid on B3")), "the raid is named (%s)" % str(c.lines))
	check_eq(int(_btn(c, "Show B3").get("floor", -1)), int(e.understrike_floors[2].id), "and shown")
	check_eq(Page.state_words(Command13.page(w, b)), "force on B3", "the button on the other floors says it too")


func test_the_post_without_power_and_without_a_floor() -> void:
	var w := _world()
	var bs := _bunkers(w, 1)
	check_eq(Page.floor_sig(w, int(bs[0].id)), "", "no post: nothing on the other cards")
	check_eq(Page.card(w, int(bs[0].id)).buttons.size(), 0, "no post: no orders")
	check_eq(String(Page.card(w, int(bs[0].id)).lines[0]), Command13.NO_POST, "it says what is missing")
	var w2 := _world()
	var e := _post(w2)
	_press(w2, _btn(Page.card(w2, int(e.id)), "Auto-Defend Bunker"), "auto")
	e.understrike_floors[0].occupied_by = 1
	var c := Page.card(w2, int(e.id))
	check(String(c.lines[0]).begins_with("Raiders hold B1") and String(c.lines[0]).ends_with("The standing orders rest."), "lost: the card says the orders rest (%s)" % c.lines[0])
	check_eq(String(_btn(c, "Auto-Defend Bunker").sub), "ON · resting", "the order's button too")


func test_the_upgrade_button_offers_the_floor() -> void:
	var tip := Freight.upgrade_tip("security")
	check(tip.contains("1000 credits") and tip.contains("250 timber") and tip.contains("80 s") and tip.contains("Eight guards"), "price, time and what it brings (%s)" % tip)
	check(not Freight.upgrade_tip("workshop").contains("Eight guards"), "only for Security")


func test_command_alerts_one_line_each_bunker() -> void:
	var w := _world()
	var e := _post(w)
	var ev := {"owners": [0], "building_id": int(e.id), "floor_id": int(e.understrike_floors[2].id)}
	var sent := Page.alert(w, ev.merged({"type": "Command13Sent", "count": 4}), 0)
	var held := Page.alert(w, ev.merged({"type": "Command13Blocked", "reasons": ["The way from B1 to B2 is closed."]}), 0)
	check(String(sent.text).ends_with("goes to B3."), "where it goes (%s)" % sent.text)
	check(String(held.text).contains("The way from B1 to B2 is closed."), "why it is held up")
	check_eq(held.key, sent.key, "one line for the force, replaced in place")
	check(Page.alert(w, ev.merged({"type": "Command13Order", "order": "auto", "on": true}), 0).is_empty(), "the player's own press needs no line")
	check(Page.alert(w, ev.merged({"type": "Command13Sent", "count": 4}), 1).is_empty(), "the other side hears nothing")


# ---------------------------------------------------------------- attacks on the railway
func _enemy(faction := "machine") -> SimWorld:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = faction
	sides[1].ai = true
	var w := _world({"sides": sides})
	w.ai_state[1].next_think_tick = 1 << 40
	return w


func _line(w: SimWorld) -> Dictionary:
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	return {"a": bs[0], "b": bs[1], "lid": lid, "train": _train(w, bs[0], ["engine", "freight"])}


func _link_raid(w: SimWorld, r: Dictionary) -> void:
	w.sys_state.network13.link_raids = {int(r.lid): {"owner": 1, "cell": 8, "since": w.tick, "strength": 4}}


func test_no_attack_no_row_and_nothing_told_of_the_enemys_knowledge() -> void:
	var w := _enemy()
	var r := _line(w)
	check(Attack.rows(w, 0).is_empty(), "quiet: no rows")
	var station: Dictionary = Rail.card(w, 0, {"view": "station", "id": int(r.a.id)})
	check(station.lines.has(String(Attack.HIDDEN_NODE[false])), "a station says it is not found")
	Attacks13._mark(w, 1, int(r.a.id))
	check(Rail.card(w, 0, {"view": "station", "id": int(r.a.id)}).lines.has(String(Attack.HIDDEN_NODE[true])), "and that it is, once raiders were there")
	w.sys_state.network13.links[int(r.lid)].seen = {1: w.tick}
	check(Rail.card(w, 0, {"view": "track", "id": int(r.lid)}).lines.has(Attack.HIDDEN_LINK), "a link that is heard is not given away to its owner")


func test_a_raided_link_has_a_row_a_card_and_orders() -> void:
	var w := _enemy()
	var r := _line(w)
	_fill(w, r.a, "ore", 100)
	_ok(w, _cmd("network13_ship", r.a, {"key": "ore", "pallets": 4, "to_bunker": int(r.b.id)}), "ship")
	_run(w, 2000, func(): return int(r.train.lk) >= 0)
	check_eq(int(r.train.lk), int(r.lid), "the train is on the link")
	_link_raid(w, r)
	var row: Dictionary = Rail.rows(w, 0)[0]
	check(String(row.title).begins_with("Attack: Track"), "the attack comes first on the Rail tab")
	var c := Rail.card(w, 0, row.go)
	check(String(c.lines[0]).contains("4 of them, at tile 8 of 40"), "who and where (%s)" % c.lines[0])
	check(c.lines.any(func(l): return String(l).contains("not lined")), "an unlined link can come down")
	check(c.lines.any(func(l): return String(l).contains("destroyed")), "the Machine destroys a train that stands")
	check(_btn(c, "Show on Map").map is Vector2, "the place on the map")
	check(w.preview_command({"type": "rail13_order", "issuer": 0, "train_id": int(r.train.id), "order": "recall"}).begins_with("It is in the tunnel"), "in the tunnel it cannot turn back")
	check(_btn(c, "Recall %s" % r.train.name).is_empty() and String(_btn(c, "Hold %s" % r.train.name).tip).contains("cannot be called back"), "so the card has no Recall that is always grey, and Hold says why")
	_press(w, _btn(c, "Hold %s" % r.train.name), "hold the train")
	c = Rail.card(w, 0, row.go)
	check(_btn(c, "Hold %s" % r.train.name).is_empty(), "held: the button is Go now")
	_press(w, _btn(c, "Go %s" % r.train.name), "and on again")
	check_eq(String(_btn(Rail.card(w, 0, {"view": "track", "id": int(r.lid)}), "Under Attack").go.view), "raid_link", "the track card leads there")
	w.sys_state.network13.erase("link_raids")
	check_eq(String(Rail.card(w, 0, row.go).lines[0]), "The raiders have left.", "over: the open card says so")


func test_a_train_before_a_raided_link_can_be_called_back_there() -> void:
	var w := _enemy()
	var r := _line(w)
	_fill(w, r.a, "ore", 100)
	_link_raid(w, r)
	var go := {"view": "raid_link", "id": int(r.lid), "page": 0}
	check(_btn(Rail.card(w, 0, go), "Recall %s" % r.train.name).is_empty(), "a train without a job has nothing to call off")
	_ok(w, _cmd("network13_ship", r.a, {"key": "ore", "pallets": 4, "to_bunker": int(r.b.id)}), "ship")
	_run(w, 2000, func(): return String(r.train.state) == "loading")
	_press(w, _btn(Rail.card(w, 0, go), "Recall %s" % r.train.name), "call it back before it goes in")
	_run(w, 5)
	check(int(r.train.lk) < 0 and _btn(Rail.card(w, 0, go), "Recall %s" % r.train.name).is_empty(), "it stays out")


func test_a_held_station_counts_down_and_can_be_sealed() -> void:
	var w := _enemy("human_b")
	var r := _line(w)
	var floor: Dictionary = Rail.Rail13.station_floor(w, w.sys_state.rail13.stations[int(r.a.id)])
	floor.occupied_by = 1
	floor.occupation_strength = 8
	_run(w, 40, func(): return floor.has("held13"))
	var c := Rail.card(w, 0, {"view": "raid_station", "id": int(r.a.id)})
	var left := Attacks13.WRECK_TICKS - (w.tick - int(floor.held13.since))
	check(String(c.lines[1]).contains(Rail.secs(left)), "the time until it is wrecked (%s)" % c.lines[1])
	check(c.lines.any(func(l): return String(l).contains("looted")), "Human B loots")
	check(c.lines.has("The freight lift is jammed"), "the lift is jammed")
	_press(w, _btn(c, "Shut Blast Doors"), "shut the doors")
	_run(w, 40, func(): return not floor.has("held13"))
	c = Rail.card(w, 0, {"view": "raid_station", "id": int(r.a.id)})
	check(String(c.lines[0]).contains("keep them out"), "sealed: they are kept out (%s)" % c.lines[0])
	check(not _btn(c, "Open Blast Doors").is_empty(), "and can be opened again")


func test_one_alert_line_for_each_attack() -> void:
	var w := _enemy()
	var r := _line(w)
	_link_raid(w, r)
	var lid := int(r.lid)
	var raid := Attack.alert(w, {"type": "Network13LinkRaided", "owners": [0], "link_id": lid, "attacker": 1, "cell": 8}, 0)
	var cut := Attack.alert(w, {"type": "Rail13TrackCut", "owners": [0], "link_id": lid, "tile": 8, "cause": "raid", "by": 1}, 0)
	var lost := Attack.alert(w, {"type": "Rail13TrainLost", "owners": [0], "link_id": lid, "train_id": 999, "name": "Train 4", "by": 1, "reason": "The Machine destroyed it.", "goods_lost": {"ore": 5}}, 0)
	check_eq([cut.key, lost.key], [raid.key, raid.key], "one line for the raid, the cut and the lost train")
	check(String(lost.text).contains("track cut") and String(lost.text).contains("Train 4 destroyed"), "it names all the harm (%s)" % lost.text)
	r.train.lk = lid
	check(Attack.alert(w, {"type": "Rail13TrainHeld", "owners": [0], "link_id": lid, "train_id": int(r.train.id), "building_id": -1, "reason": "The track is cut."}, 0).has("drop_event"), "a train held by it adds no line")
	r.train.lk = -1
	var failed := {"type": "Network13ShipmentFailed", "owners": [0], "ship_id": 1, "reason": "The Machine destroyed it.", "goods_lost": {"ore": 5}}
	check(Attack.told_elsewhere(failed, [failed, {"type": "Rail13TrainLost", "reason": "The Machine destroyed it.", "goods_lost": {"ore": 5}}]), "the shipment on the lost train adds no line")
	check(not Attack.told_elsewhere(failed, [failed]), "another failed shipment keeps its own")
	w.sys_state.network13.erase("link_raids")
	check(Attack.alert(w, {"type": "Rail13TrackCut", "owners": [0], "link_id": lid, "tile": 3, "cause": "collapse", "by": -1}, 0).is_empty(), "without a raid the track's own line stands")
	var st: Dictionary = w.sys_state.rail13.stations[int(r.a.id)]
	var ev := {"building_id": int(r.a.id), "floor_id": int(st.floor_id)}
	check_eq(Attack.floor_key(w, ev), Attack.node_key(int(r.a.id), int(st.floor_id)), "the floor's own raid line and the station's are one")
	check_eq(Attack.floor_key(w, {"building_id": int(r.a.id), "floor_id": 987654}), "", "another floor's raid keeps its own")
	var floor: Dictionary = Rail.Rail13.station_floor(w, st)
	floor.occupied_by = 1
	floor.occupation_strength = 8
	_run(w, 40, func(): return floor.has("held13"))
	var held := Attack.alert(w, {"type": "Rail13NodeHeld", "owners": [0], "hub": false, "by": 1}.merged(ev), 0)
	var gone := Attack.alert(w, {"type": "Rail13NodeWrecked", "owners": [0], "hub": false, "by": 1, "name": "Bunker 1"}.merged(ev), 0)
	check_eq(gone.key, held.key, "held and wrecked are one line")
	check(String(gone.text).contains("built again"), "and say what is next")


func test_rail_off_leaves_the_old_lines() -> void:
	var w := _world({"rail13": false})
	check(Attack.alert(w, {"type": "Network13LinkRaided", "owners": [0], "link_id": 1}, 0).is_empty(), "slice 2's own raid line stands")
	check_eq(Attack.floor_key(w, {"building_id": 1, "floor_id": 1}), "", "no key")
	check(not Page.on(w, 1), "no command post")


# ---------------------------------------------------------------- the buttons themselves
## Lock Down Bunker pressed on the real card, with Auto-Defend standing: the doors shut and Auto-Defend stays on, on floor 1's own card and on the page.
func test_the_real_lock_down_button_locks_and_leaves_auto_defend_on() -> void:
	for page in ["floor", Page.PAGE]:
		var w := _world()
		var e := _post(w)
		var b := int(e.id)
		var hud := _hud(w, e, page)
		for step in [["Auto-Defend Bunker", "auto", true], ["Lock Down Bunker", "lock", true], ["Open Bunker", "lock", false]]:
			var btn := _real(hud, String(step[0]))
			check(btn != null and not btn.disabled, "%s: %s is there to press" % [page, step[0]])
			if btn == null:
				continue
			btn.pressed.emit()
			_run(w, 25)
			var orders: Dictionary = Command13.page(w, b).orders
			check_eq(bool(orders[step[1]].on), bool(step[2]), "%s: %s does its own order" % [page, step[0]])
			check(bool(orders.auto.on), "%s: Auto-Defend stands after %s" % [page, step[0]])
			check(e.understrike_floors.all(func(f): return Floor11.locked(f) == bool(orders.lock.on)), "%s: every floor's doors follow (%s)" % [page, step[0]])
			_redo(hud, e)
		_free(hud)


## The first line of every button on the cards stays clear of its key, on the buttons as _fit_card really makes them (their own width, height and font size: on a
## tall button the name stands a pixel or more below the key: seen clear on the 40 high buttons at 1280x720, touching on the 36 high ones),
## at the card widths where a column more just fits (576, 692, 808, 924: the narrowest buttons), at the least width and at that of a 1280x720 window.
const CAP := 0.75   # a capital's height as a share of the font size
const CARD_WIDTHS := [500.0, 576.0, 692.0, 808.0, 924.0, 1006.0]


func test_the_key_in_the_corner_does_not_cover_the_name() -> void:
	var w := _world()
	var e := _post(w)
	var seen := {}
	var narrow := 999.0
	var low := 999.0
	for page in ["floor", "post", "force", "dig"]:
		var hud := _hud(w, e, "floor")
		if page == "post" or page == "force":
			if page == "force":
				var ids := _squad(w, e, 3, 77) + [int(Understrike.park_practice_vehicle(w, e, e.understrike_floors[0], "a_old_tank").id)]
				_ok(w, {"type": "command13_force", "issuer": 0, "bunker_id": int(e.id), "bunker_unit_ids": ids, "on": true}, "a force to take off")
			Page.open(hud, page)
			_redo(hud, e)
		elif page == "dig":
			e.understrike_floors[0].room = {"id": w._new_id(), "type": "security", "remaining_ticks": 0, "up13": {"type": "security", "phase": "dig"}}
			_redo(hud, e)
		hud.layer.root.size = Vector2(1600.0, 900.0)
		for card_w in CARD_WIDTHS:
			hud._card_cv.size = Vector2(card_w, 200.0)
			hud._fit_card()
			for rec in hud._card_buttons:
				if rec.btn.get_node_or_null("HotkeyBadge") != null:
					seen[String(rec.btn.text).split("\n")[0]] = true
					_key_clear(hud, rec.btn, "%s card at %d" % [page, int(card_w)])
					narrow = minf(narrow, rec.btn.custom_minimum_size.x)
			if card_w == 1006.0:
				_redo(hud, e)
				check(hud._card_buttons.any(func(r): return not r.btn.visible) or page == "post" or page == "force", "%s: orders that do not apply are hidden" % page)
				low = minf(low, hud._card_buttons[0].btn.custom_minimum_size.y)
		_free(hud)
	for name in ["Command", "Take Off", "Cancel Dig"]:
		check(seen.has(name), "%s was measured (%s)" % [name, str(seen.keys())])
	check_eq(narrow, Hud.BTN_MIN_W, "the narrowest button the card makes was among them")
	check(low > 45.0, "on a 1280x720 or 1920x1080 window the hidden orders take no room: the lowest button is %.0f high (34 with them)" % low)


## The rows of the floor cards fit the card: a button with more text than its row holds makes the row higher, and then the last row is cut off by a scroll bar.
func test_the_rows_of_the_floor_cards_fit_the_card() -> void:
	var w := _world()
	var e := _post(w)
	var seen := {}
	for name in ["command floor", "small module", "empty floor"]:
		if name != "command floor":
			e.understrike_floors[0].room = {} if name == "empty floor" else {"id": w._new_id(), "type": "security", "remaining_ticks": 0}
		var hud := _hud(w, e, "floor")
		hud.layer.root.size = Vector2(1600.0, 900.0)
		var th: Theme = hud.layer.root.theme
		var box: StyleBox = th.get_stylebox("normal", "Button")
		for card_w in [924.0, 1006.0]:
			hud._card_cv.size = Vector2(card_w, 200.0)
			_redo(hud, e)
			hud._fit_card()
			var rows: Array = []
			var why := ""
			var n := 0
			for btn in hud._card_grid.get_children():
				if not btn.visible:
					continue
				seen[String(btn.text).split("\n")[0]] = true
				var para := TextParagraph.new()
				para.width = btn.custom_minimum_size.x - box.get_minimum_size().x - (0.0 if btn.icon == null else btn.get_theme_constant("icon_max_width") + 4.0)
				para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
				para.add_string(btn.text, th.get_font("font", "Button"), btn.get_theme_font_size("font_size"))
				var need := para.get_size().y + box.get_minimum_size().y
				if n % int(hud._card_grid.columns) == 0:
					rows.append(btn.custom_minimum_size.y)
				if need > float(rows[-1]):
					rows[-1] = need
					why += " '%s' needs %.0f of %.0f" % [btn.text.replace("\n", "|"), need, btn.custom_minimum_size.y]
				n += 1
			var high: float = rows.reduce(func(a, b): return a + b + 4.0)
			var has: float = Hud.BOTTOM_H - 18.0 - hud._card_title.get_combined_minimum_size().y - 4.0
			check(high <= has, "%s at %d: %d rows need %.0f, the card has %.0f:%s" % [name, int(card_w), rows.size(), high, has, why])
		_free(hud)
	for name in ["Build Hub", "Lock Down Bunker", "Upgrade"]:
		check(seen.has(name), "%s was measured (%s)" % [name, str(seen.keys())])


func _key_clear(hud, btn: Button, page: String) -> void:
	var th: Theme = hud.layer.root.theme
	var box: StyleBox = th.get_stylebox("normal", "Button")
	var badge := btn.get_node("HotkeyBadge") as Label
	var wide := btn.custom_minimum_size.x
	var para := TextParagraph.new()
	para.width = wide - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	para.add_string(btn.text, th.get_font("font", "Button"), btn.get_theme_font_size("font_size"))
	var ends := box.get_margin(SIDE_LEFT) + para.get_line_width(0)
	var fs := btn.get_theme_font_size("font_size")
	var top := (btn.custom_minimum_size.y - para.get_size().y) / 2.0 + th.get_font("font", "Button").get_ascent(fs) - CAP * fs   # where the letters begin, not the line
	var kf := UiKit.font(true)
	var ks := th.get_font_size("font_size", "SmallLabel")
	var key_at := wide + badge.offset_right - kf.get_string_size(badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x
	var key_end := badge.offset_top + kf.get_ascent(ks)
	check(ends <= key_at or top >= key_end + 1.0, "%s, '%s' (%s, font %d): the name ends at %.0f, its letters begin %.1f down, the key %s begins at %.0f and ends %.1f down" % [page,
		btn.text.replace("\n", "|"), str(btn.custom_minimum_size), fs, ends, top, badge.text, key_at, key_end])


func test_the_full_floor_says_eight_guards() -> void:
	var w := _world()
	var e := _post(w)
	var hud := _hud(w, e, "floor")
	hud.bunker.inspect(hud, w)
	check(String(hud._insp_info.text).contains("Eight guard positions") and not String(hud._insp_info.text).contains("four"), "eight, not the small module's four (%s)" % hud._insp_info.text)
	_free(hud)


## "View NE [Q/E]" belongs to the surface: the bunker screen does not turn, and its red banner stands in the same place.
func test_the_view_hint_goes_with_the_surface() -> void:
	var mv = preload("res://presentation/match_view.gd").new()
	mv._ensure_facing_hint()
	check(mv._facing_hint.visible, "shown on the surface")
	mv.visible = false
	check(not mv._facing_hint.visible, "gone in the bunker")
	mv.visible = true
	check(mv._facing_hint.visible, "and back")
	mv.free()

## A Transport Hub has no order of its own kind: no empty button, and an icon of its own instead of the magenta stand-in.
func test_the_hub_floor_has_an_icon_and_no_empty_button() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_hub(w, e)
	e.understrike_floors.push_front(e.understrike_floors.pop_back())   # the stand-in view shows the first floor
	check_eq(String(e.understrike_floors[0].room.type), "hub", "the hub is the floor shown")
	var hud := _hud(w, e, "floor")
	check(_real(hud, "Transport Hub") != null, "its card")
	for rec in hud._card_buttons:
		check(not rec.btn.visible or String(rec.btn.text) != "", "no button without a name (%s)" % str(rec.get("cmd", {})))
	check(not preload("res://presentation/view/view_util.gd").is_placeholder(preload("res://presentation/art/art_catalog.gd").icon("us_hub")), "the hub has an icon")
	_free(hud)


## Shift+P is the Command button's key: it paused the game, because P is looked at before the card's keys. P alone still pauses.
func test_shift_p_opens_the_post_and_does_not_pause() -> void:
	var w := _world()
	var e := _post(w)
	var hud := _hud(w, e, "floor")
	check(hud._hotkeys.has("SHIFT+P"), "the floor card has the key")
	for shift in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_P
		k.shift_pressed = shift
		k.pressed = true
		hud._unhandled_input(k)
		check_eq(String(hud.bunker.page), Page.PAGE, "the post is open (%s)" % ("Shift+P" if shift else "then P"))
		check_eq(hud.mv.paused, not shift, "P alone pauses, Shift+P does not")
	check(hud._paused_banner.visible, "the word PAUSED shows")
	check(hud._paused_banner.anchor_top > 0.6, "below the floor's words, not on the lift's label (%s)" % hud._paused_banner.anchor_top)
	_free(hud)


## Rail Station, Transport Hub and Build Hub had no key at all: each has one, it is on the button, and it opens the same card as the click.
func test_the_rail_buttons_of_a_floor_have_keys() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_station(w, e, 0)
	_hub(w, e)
	e.understrike_floors.append(Understrike._new_floor(w, e, e.understrike_floors.size(), Understrike.rock_at(w, e.cell, e.understrike_floors.size())))
	var hud := _hud(w, e, "floor")
	var seen := {}
	for i in e.understrike_floors.size():
		hud.mv.under_switch.floor_view.floor_index = i
		for q in [["Rail Station", "SHIFT+S", KEY_S], ["Transport Hub", "SHIFT+H", KEY_H], ["Build Hub", "SHIFT+H", KEY_H]]:
			hud.bunker.set_page(hud, "floor")
			_redo(hud, e)
			var btn := _real(hud, q[0])
			if btn == null:
				continue
			seen[q[0]] = true
			check(hud._hotkeys.get(q[1], null) == btn, "%s is on %s" % [q[0], q[1]])
			check_eq(hud.hotkey_clashes.size(), 0, "no key twice (%s)" % str(hud.hotkey_clashes))
			if String(q[0]) == "Build Hub":
				continue
			var k := InputEventKey.new()
			k.keycode = q[2]
			k.shift_pressed = true
			k.pressed = true
			hud._unhandled_input(k)
			check(String(hud.bunker.page) != "floor", "%s opens its card by key" % q[0])
	check_eq(seen.size(), 3, "all three were on a floor's card (%s)" % str(seen.keys()))
	_free(hud)
