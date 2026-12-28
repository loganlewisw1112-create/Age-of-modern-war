extends "res://tests/hud13s4_base.gd"
## G13 slice 4: every order of the slice on the real card (hud.gd), one row of CARDS for each state of a card. For every button of the slice: it has a key
## nobody else has; the key does exactly what a click does (the same order, the same card after it); a greyed one says why in its tooltip.

const Rail = preload("res://presentation/hud/rail_page13.gd")
const Post = preload("res://presentation/hud/command_page13.gd")
const Borer = preload("res://presentation/hud/borer_page13.gd")
const Command13 = preload("res://sim/systems/command13.gd")
const Parts = preload("res://sim/systems/borer_parts13.gd")

## Every order the slice brings, as _order_name() writes it. Each must be given by click and by key on some card below.
const ORDERS := ["rail13_lay", "rail13_hub", "rail13_train", "rail13_order hold", "rail13_order go", "rail13_order recall", "rail13_order home", "rail13_order scrap",
	"rail13_lift up", "rail13_lift down", "command13_set auto on", "command13_set auto off", "command13_set send on", "command13_set send off", "command13_set lock on",
	"command13_set lock off", "command13_force on", "command13_force off", "borer13_mode silent", "borer13_mode quiet", "borer13_mode normal", "borer13_mode fast",
	"borer13_repair", "understrike_lockdown", "understrike_secure_sector", "network13_upgrade_floor"]
## The slice's own buttons among a floor's or a building's older ones; "" = the whole page is the slice's.
const FLOOR := ["Rail Station", "Transport Hub", "Build Hub", "Command", "Auto-Defend Bunker", "Send Reaction Force", "Lock Down Bunker", "Open Bunker", "Borer", "Way", "Upgrade"]


## name -> [page of the bunker card ("" = the surface), floor, meta {key: value}, the state made on _scene()'s world]
func _cards() -> Dictionary:
	var none := func(_s): pass
	var rail := func(view: String, who: String, extra := {}) -> Callable: return func(s): return {Rail.META: {"view": view, "id": int(s[who]), "page": 0}.merged(extra)}
	var post := func(view: String) -> Callable: return func(_s): return {Post.META: {"view": view}}
	var force := func(s): _pick_force(s); _ok(s.w, {"type": "command13_force", "issuer": 0, "bunker_id": int(s.c.id), "bunker_unit_ids": s.squad, "on": true}, "a force")
	var raid := func(s): s.w.sys_state.network13.link_raids = {int(s.l1): {"owner": 1, "cell": 8, "since": s.w.tick, "strength": 4}}
	return {
		"rail tab": ["rail", 0, rail.call("list", "a_id"), none],
		"rail tab, second page": ["rail", 0, rail.call("list", "a_id", {"page": 1}), none],
		"a whole track": ["rail", 0, rail.call("track", "l1"), none],
		"a cut track": ["rail", 0, rail.call("track", "l1"), func(s): Rail13.cut_track(s.w, s.l1, [7], "test")],
		"a train at its platform": ["rail", 0, rail.call("train", "t"), none],
		"a train on Hold": ["rail", 0, rail.call("train", "t"), func(s): _ok(s.w, {"type": "rail13_order", "issuer": 0, "train_id": int(s.t), "order": "hold"}, "hold")],
		"a train under way": ["rail", 0, rail.call("train", "t"), func(s): _under_way(s)],
		"a train that loads": ["rail", 0, rail.call("train", "t"), func(s): _loading(s)],
		"a new home": ["rail", 0, rail.call("home", "t"), none],
		"a station": ["rail", 0, rail.call("station", "a_id"), none],
		"making up a train": ["rail", 0, rail.call("make", "c_id", {"cars": ["engine", "freight"]}), none],
		"an engine alone": ["rail", 0, rail.call("make", "c_id", {"cars": ["engine"]}), none],
		"a full train": ["rail", 0, rail.call("make", "c_id", {"cars": ["engine", "freight", "freight", "freight", "freight", "freight"]}), none],
		"a hub": ["rail", 0, rail.call("hub", "b_id"), none],
		"a lift, nothing picked": ["rail", 0, rail.call("lift", "a_id"), none],
		"a lift with vehicles": ["rail", 0, rail.call("lift", "a_id"), func(s): _vehicles(s)],
		"a raided link": ["rail", 0, rail.call("raid_link", "l1"), func(s): _under_way(s); raid.call(s)],
		"a raided link, the train on Hold": ["rail", 0, rail.call("raid_link", "l1"), func(s): _under_way(s); raid.call(s); _ok(s.w, {"type": "rail13_order", "issuer": 0, "train_id": int(s.t), "order": "hold"}, "hold")],
		"a raided link, a train before it": ["rail", 0, rail.call("raid_link", "l1"), func(s): _loading(s); raid.call(s)],
		"a raided station": ["rail", 0, rail.call("raid_station", "c_id"), func(s): s.c.understrike_floors[0].occupied_by = 1; s.c.understrike_floors[0].occupation_strength = 4],
		"the command post": ["command", 0, post.call("post"), func(s): _pick_force(s)],
		"the command post, nobody picked": ["command", 0, post.call("post"), none],
		"the command post with a force": ["command", 0, post.call("post"), force],
		"the command post, all orders on": ["command", 0, post.call("post"), func(s): force.call(s); _stand(s)],
		"the reaction force": ["command", 0, post.call("force"), force],
		"a borer": ["borer", 0, none, func(s): _pick_borer(s)],
		"a worn borer": ["borer", 0, none, func(s): _pick_borer(s); Parts.wear(s.w, s.borer, "drive", 400); Parts.wear(s.w, s.borer, "cutter", Parts.WHOLE)],
		"a silent borer": ["borer", 0, none, func(s): _pick_borer(s, "a_mb_wraith")],
		"a borer at full power": ["borer", 0, none, func(s): _pick_borer(s); _ok(s.w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(s.borer.id), "mode": "fast"}, "full power")],
		"a raided station with soldiers": ["rail", 0, rail.call("raid_station", "c_id"), func(s): _pick_force(s); s.c.understrike_floors[0].occupied_by = 1; s.c.understrike_floors[0].occupation_strength = 4],
		"the Security floor": ["floor", 0, none, force],
		"the station's floor, a borer picked": ["floor", 0, none, func(s): _pick_borer(s)],
		"a free floor": ["floor", 1, none, func(s): s.c.understrike_floors[1].erase("room")],
		"the hub's floor": ["floor", 3, none, func(s): s.on = s.b],
		"a small Security floor": ["floor", 0, none, func(s): s.on = s.a; s.a.understrike_floors[0].room = {"id": 4242, "type": "security", "remaining_ticks": 0}],
		"the dig plans": ["dig", 1, none, func(s): s.on = s.b],
		"the entrance on the surface": ["", 0, none, force],
	}


## Three bunkers on two lines, the middle one a hub, a train at A; C has the command post. The same world every time.
func _scene() -> Dictionary:
	var w := _world()
	var es := _bunkers(w, 3)
	var s := {"w": w, "a": es[0], "b": es[1], "c": es[2], "a_id": int(es[0].id), "b_id": int(es[1].id), "c_id": int(es[2].id), "on": es[2], "picked": [], "squad": [], "borer": {}}
	s["l1"] = _link(w, es[0], es[1])
	s["l2"] = _link(w, es[1], es[2])
	_station(w, es[0])
	_station(w, es[2])
	_hub(w, es[1])
	s["t"] = int(_train(w, es[0], ["engine", "freight", "vehicle"]).id)
	es[2].understrike_infantry = []
	Command13.build_now(w, es[2])
	return s


func _pick_force(s: Dictionary) -> void:
	var ids: Array = []
	for i in 4:
		var id: int = s.w.spawn_unit("rifleman", 0, s.c.pos)
		s.w.entities[id].squad = 7
		ids.append(id)
	Understrike.quarter_squad(s.w, s.c, ids)
	for id in ids:
		Floor11.find_unit(s.c, id).understrike_floor_id = int(s.c.understrike_floors[0].id)
	s.squad = ids
	s.picked = ids.map(func(id): return Floor11.find_unit(s.c, id))


func _pick_borer(s: Dictionary, def := "a_mb_badger") -> void:
	s.borer = _park(s.w, s.c, def)
	s.picked = [s.borer]


func _vehicles(s: Dictionary) -> void:
	s.on = s.a
	s.picked = [_park(s.w, s.a, "ifv")]
	s.w.spawn_unit("ifv", 0, s.a.pos + Vector2(3, 3))


func _stand(s: Dictionary) -> void:
	for order in ["auto", "send", "lock"]:
		_ok(s.w, {"type": "command13_set", "issuer": 0, "bunker_id": int(s.c.id), "order": order, "on": true}, order)


## Freight for C: the train stands at its platform and loads.
func _loading(s: Dictionary) -> void:
	_fill(s.w, s.a, "ore", 100)
	_ok(s.w, _cmd("network13_ship", s.a, {"to_bunker": int(s.c.id), "key": "ore", "pallets": 4}), "freight")
	_run(s.w, 1200, func(): return String(s.w.sys_state.rail13.trains[int(s.t)].state) == "loading")
	check_eq(String(s.w.sys_state.rail13.trains[int(s.t)].state), "loading", "the train loads")


## It sends the train off.
func _under_way(s: Dictionary) -> void:
	_loading(s)
	_run(s.w, 1200, func(): return int(s.w.sys_state.rail13.trains[int(s.t)].lk) >= 0)
	check(int(s.w.sys_state.rail13.trains[int(s.t)].lk) >= 0, "the train is under way")


## The real card in the state of one row: {hud, s, mine: the records of the slice's buttons}.
func _open(row: Array) -> Dictionary:
	var s := _scene()
	row[3].call(s)
	var hud := _hud(s.w, s.on, String(row[0]) if row[0] != "" else "floor")
	var metas = row[2].call(s)
	if metas != null:
		for key in metas:
			hud.set_meta(key, metas[key])
	hud.mv.under_switch.floor_view.floor_index = int(row[1])
	hud.mv.under_switch.floor_view.picked = s.picked
	if row[0] == "":
		hud.bunker.active = false
		hud._clear_card()
		hud._hotkeys.clear()
		hud.hotkey_clashes.clear()
		hud._rebuild_card("building", [s.on])
		hud._update_card_state("building", [s.on], s.w)
	else:
		_redo(hud, s.on)
	var mine: Array = hud._card_buttons.filter(func(rec): return row[0] not in ["", "floor", "dig"] or FLOOR.has(String(rec.btn.text).get_slice("\n", 0)))
	return {"hud": hud, "s": s, "mine": mine}


## What stands after a press: the orders given, the card open, where the view was sent, the hint.
func _after(hud) -> String:
	var fv = hud.mv.under_switch.floor_view
	return str([hud.mv.issued, String(hud.bunker.page), hud.get_meta(Rail.META, {}), hud.get_meta(Post.META, {}), hud.get_meta(Rail.BY_META, ""), fv.plan_mode, fv.asked, hud.mv.centre, hud._hint.text if hud._hint.visible else ""])


func _press_key(hud, key: String) -> void:
	var k := InputEventKey.new()
	k.shift_pressed = key.begins_with("SHIFT+")
	k.keycode = OS.find_keycode_from_string(key.trim_prefix("SHIFT+").to_pascal_case())
	k.pressed = true
	hud._unhandled_input(k)


func _order_name(cmd: Dictionary) -> String:
	var t := String(cmd.type)
	match t:
		"rail13_order": return t + " " + String(cmd.order)
		"rail13_lift": return t + (" up" if str(cmd.to) == "surface" else " down")
		"command13_set": return "%s %s %s" % [t, cmd.order, "on" if cmd.on else "off"]
		"command13_force": return t + (" on" if cmd.on else " off")
		"borer13_mode": return t + " " + String(cmd.mode)
	return t


func test_every_order_by_click_and_by_key_with_a_reason_when_greyed() -> void:
	var given := {}      # order -> card it was given on
	var greyed := 0
	var whys := {}       # order -> why it was grey, for the message of an order nobody could give
	var cards := _cards()
	for name in cards:
		var row: Array = cards[name]
		var first := _open(row)
		check(not (first.mine as Array).is_empty(), "%s: the card has buttons" % name)
		check_eq(first.hud.hotkey_clashes, [], "%s: no key twice" % name)
		var titles: Array = first.mine.map(func(rec): return String(rec.btn.text).replace("\n", " / "))
		for i in titles.size():
			var o: Dictionary = first if i == 0 else _open(row)
			var hud = o.hud
			var rec: Dictionary = o.mine[i]
			var btn: Button = rec.btn
			var tell := "%s: %s" % [name, titles[i]]
			var keys: Array = hud._hotkeys.keys().filter(func(k): return hud._hotkeys[k] == btn and String(k).length() > 0 and k not in [",", "."])
			check_eq(keys.size(), 1, tell + " has one key")
			var w: SimWorld = o.s.w
			var why := w.preview_command(rec.cmd) if rec.has("cmd") else ""
			if why == "":
				why = String(rec.get("why", ""))
			check_eq(btn.disabled, why != "", tell + " is grey exactly when it is refused (%s)" % why)
			if why != "":
				greyed += 1
				if rec.has("cmd"):
					whys[_order_name(rec.cmd)] = whys.get(_order_name(rec.cmd), []) + ["%s: %s" % [name, why]]
				check(why.length() > 8 and btn.tooltip_text.contains(why), "%s says why: %s" % [tell, btn.tooltip_text])
				if keys.size() == 1:
					_press_key(hud, keys[0])
					check(hud.mv.issued.is_empty(), tell + ": its key gives no order either")
				_free(hud)
				continue
			btn.pressed.emit()
			var click := _after(hud)
			_free(hud)
			var again := _open(row)
			var before := _after(again.hud)
			if keys.size() == 1:
				_press_key(again.hud, keys[0])
			check_eq(_after(again.hud), click, tell + ": the key does what the click does")
			if rec.has("cmd"):
				check_eq(again.hud.mv.issued.size(), 1, tell + ": one order")
				given[_order_name(rec.cmd)] = name
				_run(again.s.w, 1)
			else:
				check(_after(again.hud) != before or String(btn_title(titles[i])) in ["<", ">"], tell + " does something")
			_free(again.hud)
	for order in ORDERS:
		check(given.has(order), "%s was given by click and by key (grey: %s)" % [order, str(whys.get(order, "never seen"))])
	for order in given:
		check(ORDERS.has(order), "%s is in the list" % order)
	for type in SimWorld.COMMANDS:
		if String(type).get_slice("_", 0) in ["rail13", "command13", "borer13"]:
			check(given.keys().any(func(g): return String(g).get_slice(" ", 0) == type), "%s has a button" % type)
	check(greyed >= 8, "greyed buttons were seen too (%d)" % greyed)
	print("ORDERS13S4 cards=%d orders=%d greyed=%d" % [cards.size(), given.size(), greyed])


func btn_title(line: String) -> String:
	return line.get_slice(" / ", 0)
