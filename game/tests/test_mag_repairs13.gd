extends "res://tests/mag13_base.gd"
## G13 slice 9: the faults the two reviews found, each as a player meets it.

const SUPPLY := ["mag_supply"]


func _wyvern(w: SimWorld, e: Dictionary) -> Dictionary:
	var f: Dictionary = w.sys_state.air_wing13.floors[int(e.understrike_floors[4].id)]
	return Craft13.add(w, f, "wyvern", AirWing13.free_place(w, f))


## s9-rev1 1: only track A1 has the aircraft crane. The train on A2 with an aircraft car changes places with the idle one on A1, or moves over when A1 is free.
func test_an_aircraft_leaves_with_the_train_on_a2() -> void:
	for case in [["alone", {}, 2], ["with goods", {"ore": 100}, 2], ["A1 is free", {}, 1]]:
		var X := _row(2, ["air"], ["air_wyvern"], {"airwing13": true})
		var w: SimWorld = X[0]
		var a: Dictionary = X[1][0]
		var b: Dictionary = X[1][1]
		_fill(w, a, "ore", 300)
		var one := Mag.add(w, int(a.id), SUPPLY)
		var two := Mag.add(w, int(a.id), SUPPLY)
		_run(w, 5)
		check_eq([_t(w, one).berth, _t(w, two).berth], ["A1", "A2"], "one on each track")
		_t(w, one).hold = true
		var c := _wyvern(w, a)
		if int(case[2]) == 1:
			_t(w, one).hold = false
			_ok(w, _train_order(one, "scrap"), "A1 is empty")
		_T(w, a).pool = {"mag_wyvern": 1}                             # a spare aircraft car stands here
		var load := {"crafts": [int(c.id)]}
		if not case[1].is_empty():
			load.goods = case[1]
		_run(w, 5)
		_ok(w, _send(a, b, load), "%s: sent" % case[0])
		check(Mag.types(_t(w, two)).has("mag_wyvern"), "%s: the train on A2 has the aircraft car" % case[0])
		_until(w, "%s: the aircraft is there" % case[0], 6000, func(): return int(c.bunker) == int(b.id) and String(c.get("car", {}).get("ph", "")) != "car" and String(_t(w, two).state) == "idle")
		check_eq(Stock13.stock_of(w, b, "ore"), int(case[1].get("ore", 0)), "%s: and the goods" % case[0])
		_books_ok()


## Without a craft for the crane it stays on A2: vehicles and goods need no change of tracks.
func test_an_air_train_on_a2_works_there_without_an_aircraft() -> void:
	var X := _row(2, ["air"], [], {"airwing13": true})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	_fill(w, a, "ore", 300)
	var one := Mag.add(w, int(a.id), SUPPLY)
	var two := Mag.add(w, int(a.id), SUPPLY)
	_t(w, one).hold = true
	_t(w, two).cars.append(Maglev13.new_car("mag_wyvern"))            # as after a send with an aircraft
	_run(w, 5)
	check_eq(_t(w, two).berth, "A2", "on A2")
	_ok(w, _send(a, X[1][1], {"goods": {"ore": 100}}), "ore")
	_run(w, 10)
	check_eq([_t(w, two).state, _t(w, two).berth], ["loading", "A2"], "it loads where it stands")
	_books_ok()


## s9-rev1 3: the bunker ahead is destroyed and the line behind is cut: crews from the other end mend the way home. With both ends destroyed the train is lost, and said to be.
func test_a_train_between_a_lost_bunker_and_a_cut() -> void:
	for after in [false, true]:
		for power in [false, true]:                                   # the trough, or only the power line
			var X := _row(2, [], [], {}, 40)
			var w: SimWorld = X[0]
			var bs: Array = X[1]
			var u := _mine(w, bs[0], "ifv")
			var id := Mag.add(w, int(bs[0].id), ["mag_vehicle"])
			_fill(w, bs[0], "ore", 200)
			_ok(w, _send(bs[0], bs[1], {"vehicles": [int(u.id)]}), "sent")
			_until(w, "half way", 4000, func(): return int(_t(w, id).lk) >= 0 and int(_t(w, id).pos) > 20000)
			var cut := func() -> void:
				if power:
					MagAttacks13.cut_line(w, X[2][0], 6, 99999)
				else:
					Rail13.cut_track(w, X[2][0], [6], "test")
			if not after:
				cut.call()
			w.destroy(int(bs[1].id), "test")
			if after:
				cut.call()
			_until(w, "home again, cut %s, power line %s" % [after, power], 9000, func(): return _parked(bs[0], int(u.id)))
			_books_ok()


func test_a_train_with_both_ends_destroyed() -> void:
	var X := _row(2, [], [], {}, 40)
	var w: SimWorld = X[0]
	var bs: Array = X[1]
	var u := _mine(w, bs[0], "ifv")
	var id := Mag.add(w, int(bs[0].id), ["mag_vehicle"])
	_ok(w, _send(bs[0], bs[1], {"vehicles": [int(u.id)]}), "sent")
	_until(w, "half way", 4000, func(): return int(_t(w, id).lk) >= 0 and int(_t(w, id).pos) > 20000)
	keep = []
	w.events.clear()
	for e in bs:
		w.destroy(int(e.id), "test")
	var evs: Array = w.events.duplicate()
	evs.append_array(_until(w, "it is gone", 600, func(): return _t(w, id).is_empty()))
	check_eq(evs.filter(func(ev): return String(ev.type) == "Rail13TrainLost").map(func(ev): return int(ev.count)), [1], "said once, with the vehicle")
	check(not w.entities.has(int(u.id)), "the vehicle died with it")
	_books_ok()


## s9-rev1 5: loaded, on the by-pass, no home left, both platforms taken by idle trains: it changes places with one and unloads.
func test_a_homeless_train_on_the_by_pass_unloads() -> void:
	var X := _row(3)
	var w: SimWorld = X[0]
	var bs: Array = X[1]
	var idle := [Mag.add(w, int(bs[1].id), SUPPLY), Mag.add(w, int(bs[1].id), SUPPLY)]
	for t in idle:
		_t(w, t).hold = true
	var u := _mine(w, bs[0], "ifv")
	var id := Mag.add(w, int(bs[0].id), ["mag_vehicle"])
	_ok(w, _send(bs[0], bs[2], {"vehicles": [int(u.id)]}), "to the far one")
	_until(w, "under way", 4000, func(): return int(_t(w, id).lk) == X[2][0])
	Rail13.cut_track(w, X[2][1], [6], "test")
	_until(w, "on the by-pass", 3000, func(): return int(_t(w, id).at) == int(bs[1].id) and Mag._docked(_t(w, id)))
	check_eq(_t(w, id).berth, "BY", "on the by-pass")
	w.destroy(int(bs[2].id), "test")
	w.destroy(int(bs[0].id), "test")
	for t in idle:
		_t(w, t).hold = false
	_until(w, "the vehicle got off", 3000, func(): return _parked(bs[1], int(u.id)))
	_books_ok()


## s9-rev1 6: soldiers inside a vehicle die with the train, each with his event.
func test_riders_of_a_vehicle_are_counted_as_lost() -> void:
	var X := _row(2, [], [], {}, 40)
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var u := _park(w, a, "ifv", 0)
	var s: Dictionary = w.entities[w.spawn_unit("rifleman", 0, a.pos + Vector2(3, 3))]
	w.entities.erase(int(s.id))
	u.cargo = [s]
	var id := Mag.add(w, int(a.id), ["mag_vehicle"])
	_ok(w, _send(a, X[1][1], {"vehicles": [int(u.id)]}), "sent")
	_until(w, "in the tunnel", 4000, func(): return int(_t(w, id).lk) >= 0)
	w.events.clear()
	Trains13.damage(w, id, 99999, 1)
	var evs: Array = w.events.duplicate()
	evs.append_array(_run(w, 1))
	var dead: Array = evs.filter(func(ev): return String(ev.type) == "EntityDestroyed").map(func(ev): return int(ev.id))
	check_eq([dead.count(int(u.id)), dead.count(int(s.id))], [1, 1], "each once")
	check_eq(evs.filter(func(ev): return String(ev.type) == "Rail13TrainLost").map(func(ev): return int(ev.count)), [2], "the report counts both")


## Raiders who hold the floor wreck its modules as they do the substation: down after 30 seconds, one report each when it starts and when it is down; mended when they are gone.
func test_raiders_wreck_the_modules() -> void:
	var mods := Mod.ORDER.duplicate()
	var X := _row(2, [], [], {"airwing13": true, "strike13": true})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var T := _T(w, a)
	for m in mods:
		Mod.finish(w, T, m)
	_run(w, 5)
	var floor := Maglev13.floor_of(w, T)
	var evs: Array = []
	for i in 640:
		floor.occupied_by = 1
		evs.append_array(_run(w, 1))
	for m in mods:
		check_eq([int(T.mods[m].hp), bool(T.mods[m].down)], [0, true], "%s is down" % m)
		check_eq(evs.filter(func(ev): return String(ev.type) == "Mag13ModuleHit" and ev.module == m).map(func(ev): return bool(ev.down)), [false, true], "%s: told twice" % m)
	for key in ["occupied_by", "occupation_strength", "raid"]:
		floor.erase(key)
	_until(w, "mended", 6000, func(): return mods.all(func(m): return not bool(T.mods[m].down)))


## s9-rev2 2: the hangar is switched off while its cart is on the crossing of track A1: the cart rolls off it, and the train goes.
func test_a_cart_leaves_the_crossing() -> void:
	var X := _row(2, ["air"], [], {"airwing13": true})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	_fill(w, a, "ore", 300)
	var id := Mag.add(w, int(a.id), SUPPLY)
	_run(w, 5)
	var T := _T(w, a)
	T.mods.air.cross = true
	T.mods.air.cart.merge({"at": "TT", "to": "AC", "dist": 5, "len": 9000, "load": -1}, true)
	_ok(w, _order("maglev13_module", a, {"module": "air", "on": false}), "switched off")
	_ok(w, _send(a, X[1][1], {"goods": {"ore": 100}}), "ore")
	_until(w, "the ore is there", 6000, func(): return Stock13.stock_of(w, X[1][1], "ore") == 100)
	check_eq([bool(T.mods.air.cross), String(T.mods.air.cart.at), int(T.mods.air.cart.len)], [false, "AC", 0], "the cart stands at its place")
	check_eq(_t(w, id).id, id, "by this train")
	_books_ok()


## B7: a third train with an aircraft car, and one that cannot get other cars, say the right thing.
func test_the_right_reason() -> void:
	var X := _row(2, ["air"], [], {"airwing13": true})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	_fill(w, a, "ore", 300)
	var air_a := Mag.add(w, int(a.id), ["mag_wyvern"])
	Mag.add(w, int(b.id), ["mag_wyvern"])
	var two := Mag.add(w, int(a.id), ["mag_fuel"])
	for id in Mag.ids(w):
		_t(w, id).hold = id != two
	_run(w, 5)
	var air := "This terminal already keeps a train with an aircraft car: only track A1 has the crane."
	_refused(w, _send(a, b, {"goods": {"ore": 100}}, {"cars": ["mag_supply", "mag_wyvern"]}), air, "it may not get an aircraft car")
	_refused(w, _order("maglev13_train", b, {"cars": ["mag_wyvern"]}), air, "a second one there")
	_t(w, two).hold = true
	var elsewhere := Mag.add(w, int(b.id), ["mag_fuel"])
	_run(w, 5)
	_refused(w, _send(a, b, {"goods": {"ore": 100}}, {"cars": SUPPLY}), "No free train stands in %s, and only there can it get other cars." % Rail13.name_of(w, int(a.id)), "the free one is in the other bunker")
	_t(w, elsewhere).hold = true
	check(air_a >= 0, "each keeps one")
	var third: Dictionary = _t(w, two)
	third.cars.append(Maglev13.new_car("mag_wyvern"))
	third.home = -1
	Mag._adopt(w, third)
	check_eq(third.reason, "It has no home: no maglev terminal it can reach keeps less than two trains, or each keeps a train with an aircraft car already.", "a third one looks for a home")


## An Anvil and a Juggernaut on the heavy strip: an ordinary order says where they are.
func test_an_order_to_a_big_machine_below() -> void:
	var X := _row(2, ["heavy"], [], {"airwing13": true, "strike13": true})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var H: Dictionary = _T(w, a).heavy
	for def in [SimWorld.Jugg13.UNIT, "a_anvil_dropship"]:
		var u: Dictionary = w.entities[w.spawn_unit(def, 0, a.pos + Vector2(20, 0))]
		w.entities.erase(int(u.id))
		H.lift.load = u
		var text := "The %s is below, on the heavy strip of %s: bring it up first." % [Rail13.unit_name(u), Rail13.name_of(w, int(a.id))]
		for type in ["move", "attack_move", "stop"]:
			var cmd := {"type": type, "issuer": 0, "unit_ids": [int(u.id)], "pos": [30, 30], "target": [30, 30]}
			check_eq(w.preview_command(cmd), text, "%s: %s" % [def, type])
		check_eq(w.preview_command({"type": "stop", "issuer": 1, "unit_ids": [int(u.id)]}), "No valid units selected.", "the enemy learns nothing")
	check_eq(w.preview_command({"type": "stop", "issuer": 0, "unit_ids": [999999]}), "No valid units selected.", "nobody")


## Every kind of order with a building_id that is no number is refused, and nothing changes.
func test_orders_without_a_building() -> void:
	var X := _row(2)
	var w: SimWorld = X[0]
	_run(w, 5)
	var was := w.state_hash()
	for type in SimWorld.COMMANDS:
		for id in [null, [], [1], {}, "x", true]:
			check(w.preview_command({"type": type, "issuer": 0, "building_id": id}) != "", "%s with %s" % [type, id])
	check_eq(w.state_hash(), was, "nothing changed")


# ---------------------------------------------------------------- the page
const Page = preload("res://presentation/hud/maglev_page13.gd")


func _card(w: SimWorld, view: String, id: int, extra := {}) -> Dictionary:
	return Page.card(w, 0, {"view": view, "id": id, "page": 0}.merged(extra), [])


func _btn(card: Dictionary, name: String) -> Dictionary:
	for b in card.get("buttons", []):
		if String(b.title).begins_with(name):
			return b
	return {}


## s9-rev1 4: no free train has the cars: a second button buys them and sends the train.
func test_the_page_buys_the_cars() -> void:
	var X := _row(2)
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	_fill(w, a, "ore", 300)
	var u := _mine(w, a, "ifv")
	var id := Mag.add(w, int(a.id), SUPPLY)
	_run(w, 5)
	var card := _card(w, "load", int(a.id), {"goods": {"ore": 100}})
	check(_btn(card, "Buy").is_empty() and not _btn(card, "Send").is_empty(), "the train has what ore needs: nothing to buy")
	check(not String(_btn(card, "Send").tip).contains("bought"), "Send promises no cars")
	card = _card(w, "load", int(a.id), {"goods": {"ore": 100}, "vehicles": [int(u.id)]})
	check_eq(w.preview_command(_btn(card, "Send").cmd.merged({"issuer": 0})), Mag.NO_CARS, "Send says what is missing")
	var buy := _btn(card, "Buy Cars and Send")
	check((card.lines as Array).any(func(l): return String(l).begins_with("New cars: ") and String(l).contains("200 credits")), "the price is on the card: %s %s" % [card.lines, buy])
	var had := int(w.factions[0].credits)
	_ok(w, buy.cmd.merged({"issuer": 0}), "bought and sent")
	check_eq(had - int(w.factions[0].credits), 200, "one vehicle car is paid")
	check(Mag.types(_t(w, id)).has("mag_vehicle"), "the train has it")
	_until(w, "all is there", 6000, func(): return _parked(X[1][1], int(u.id)) and Stock13.stock_of(w, X[1][1], "ore") == 100)
	w.factions[0].credits = 0
	u = _mine(w, a, "ifv")
	_t(w, id).hold = true
	Mag.add(w, int(a.id), SUPPLY)
	_run(w, 5)
	buy = _btn(_card(w, "load", int(a.id), {"vehicles": [int(u.id)]}), "Buy Cars and Send")
	check(not buy.is_empty() and String(buy.get("refused", "")) != "", "without money the button says why: %s" % buy.get("refused", ""))
	_books_ok()


## s9-rev2 4, 5, 6: the Terminal Lift card names who uses it and says when the lift stands still; a vehicle on the main lift has its name.
func test_the_lift_card_and_the_names() -> void:
	var X := _row(2)
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var b: Dictionary = X[1][1]
	var u := _mine(w, a, "ifv", 1)
	Mag.add(w, int(a.id), ["mag_vehicle"])
	_run(w, 5)
	var name: String = Content.unit("ifv").name
	check_eq(_btn(_card(w, "terminal", int(a.id)), "Terminal Lift").sub, "free", "at rest")
	_ok(w, _send(a, b, {"vehicles": [int(u.id)]}), "sent")
	_until(w, "it rides the main lift", 1500, func(): return _T(w, a).actors.values().any(func(x): return not (x.get("ride", {}) as Dictionary).is_empty()))
	var who := _card(w, "who", int(a.id))
	check(not _btn(who, name).is_empty() and _btn(who, "Cart").is_empty(), "In the Hall names it: %s" % [who.buttons.map(func(x): return x.title)])
	_until(w, "it is there", 6000, func(): return _parked(b, int(u.id)))
	for floor in b.understrike_floors:                                # no bay is free: a second one takes the terminal lift
		while SimWorld.FullFloor13.fits(floor, 1) and floor != b.understrike_floors[-1]:
			_park(w, b, "ifv", b.understrike_floors.find(floor))
	u = _mine(w, a, "ifv", 1)
	var T := _T(w, a)
	T.lift.load = 77                                                  # any vehicle on its deck
	T.actors[77] = {"id": 77, "deck": 0, "kind": "vehicle", "unit": {"id": 7777, "def": "ifv", "owner": 0}, "at": Yard13.LIFT, "goal": Yard13.LIFT, "wait": "", "way": [], "i": 0, "dist": 0, "len": 0}
	check((_card(w, "lift", int(a.id)).lines as Array).has("%s: going up" % name), "the lift card names it: %s" % [_card(w, "lift", int(a.id)).lines])
	T.actors[78] = T.actors[77].duplicate(true).merged({"id": 78}, true)
	check((_card(w, "lift", int(a.id)).lines as Array).has("%s: on its way to it" % name), "and the next one: %s" % [_card(w, "lift", int(a.id)).lines])
	T.actors.erase(78)
	T.actors.erase(77)
	T.lift.load = -1
	_T(w, a).sub.hp = 0
	_T(w, a).sub.wreck = true
	check_eq(_btn(_card(w, "terminal", int(a.id)), "Terminal Lift").sub, "stands still", "no substation, no lift")
	check((_card(w, "lift", int(a.id)).lines as Array).has(Yard13._stop(w, T)) and Yard13._stop(w, T) != "", "and the card says why: %s" % [_card(w, "lift", int(a.id)).lines])


## s9-rev2 7: with one other terminal there is nothing to change.
func test_the_only_other_terminal() -> void:
	for n in [2, 3]:
		var X := _row(n, [], [], {"civil13": true})
		var w: SimWorld = X[0]
		_run(w, 5)
		if SimWorld.People13.record(w, int(X[1][0].id)).is_empty():
			w.sys_state.people13.bunkers[int(X[1][0].id)] = {}
		var to := _btn(_card(w, "evac", int(X[1][0].id)), "To: ")
		check_eq([String(to.get("refused", "")), to.has("go")], ["It is the only other terminal.", false] if n == 2 else ["", true], "%d terminals: %s" % [n, to])


class StubHud extends RefCounted:
	var w: SimWorld
	var _card_buttons: Array = []
	var _hotkeys := {}
	func _card_button(_title: String, _sub: String, _badge: String, _icon: String) -> Button:
		return Button.new()
	func _pf() -> int:
		return 0
	func _register_hotkey(_key: String, _btn: Button) -> void:
		pass
	func _world() -> SimWorld:
		return w


## s9-rev2 3: the button that clears the terminal names what goes with it.
func test_what_is_lost_with_the_terminal() -> void:
	var X := _row(1, ["storage", "service"], [], {"airwing13": true})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1][0]
	var floor := Maglev13.floor_of(w, _T(w, a))
	_ok(w, _order("maglev13_module", a, {"module": "weapons"}), "weapons lift room ordered")
	_T(w, a).pool = {"mag_supply": 2}
	var all := "\nLost with it, nothing paid back: Storage module; Vehicle service point; Weapons lift room, still being built; 2 spare cars."
	check_eq(Maglev13.clear_loss(w, a, floor), all, "all of it")
	var hud := StubHud.new()
	hud.w = w
	preload("res://presentation/hud/freight_page13.gd")._upgrade_buttons(hud, w, a, floor)
	var tips: Array = hud._card_buttons.filter(func(b): return String(b.get("cmd", {}).get("type", "")) == "network13_clear_module").map(func(b): return b.tip)
	check_eq(tips, ["Remove the module for half its price back." + all], "on the button")
	for b in hud._card_buttons:
		b.btn.free()
	check_eq(Maglev13.clear_loss(w, a, a.understrike_floors[0]), "", "another floor")
	var Y := _row(1)
	check_eq(Maglev13.clear_loss(Y[0], Y[1][0], Maglev13.floor_of(Y[0], _T(Y[0], Y[1][0]))), "", "an empty terminal")
