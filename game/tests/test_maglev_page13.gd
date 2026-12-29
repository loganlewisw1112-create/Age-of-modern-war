extends "res://tests/hud13s4_base.gd"
## G13 slice 9 (job V3): the cards of the maglev and of the shared grid. Every card is reached by its own buttons, every order of the simulation stands on one, a button that cannot
## be used says why, keys never clash, the picture of a card does not change with a mere count of seconds, an enemy sees only what was found, and an attack rings once.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mod = preload("res://sim/systems/mag_modules13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const Grid13 = preload("res://sim/systems/grid13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const Page = preload("res://presentation/hud/maglev_page13.gd")
const GridPage = preload("res://presentation/hud/grid_page13.gd")
const Heavy = preload("res://sim/systems/mag_heavy13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const Floor13 = preload("res://presentation/view/maglev_floor13.gd")
const Attacks = preload("res://sim/systems/mag_attacks13.gd")

const ON := {"maglev13": true, "grid13": true, "civil13": true, "airwing13": true, "strike13": true, "practice13_s8": true, "victory": "endless"}
const ROOM := 12        # buttons a card may have, with Back: what fits at 1280 x 720 and a UI scale of 125 percent


# ---------------------------------------------------------------- fixture
func _deep(w: SimWorld, e: Dictionary, n: int) -> void:
	while (e.understrike_floors as Array).size() < n:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
		e.understrike_floors[-1].vehicles = []


func _term(w: SimWorld, e: Dictionary, mods: Array = []) -> Dictionary:
	_deep(w, e, 5)
	var T: Dictionary = Maglev13.build_now(w, e, e.understrike_floors[-1])
	for m in mods:
		Mod.finish(w, T, m)
	return T


func _mag_line(w: SimWorld, a: Dictionary, b: Dictionary, length := 12) -> int:
	var lid := _link(w, a, b, length, false)
	w.sys_state.network13.links[lid].lined = true
	Rail13._lay(w, lid, int(a.id), "maglev")
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = length
	t.laying = false
	for i in length:
		Maglev13.on_tile(t, i)
	return lid


## Two terminals with a whole line, the first with every module: [w, a, b, link, T of a].
func _pair(mods := ["storage", "weapons", "air", "service", "heavy"], overrides := {}) -> Array:
	var w := _world(ON.merged(overrides, true))
	w.credit(0, {"credits": 100000, "salvage": 50000, "ore": 50000, "fuel": 20000, "ammo": 20000}, "test")
	var bs := _bunkers(w, 2)
	var T := _term(w, bs[0], mods)
	_term(w, bs[1])
	var lid := _mag_line(w, bs[0], bs[1])
	w.run_ticks(25)
	return [w, bs[0], bs[1], lid, T]


func _made(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	var id: int = Mag.add(w, int(e.id), cars)
	return w.sys_state.rail13.trains[id]


func _card(w: SimWorld, view: String, id: int, extra := {}, fid := 0, sel: Array = []) -> Dictionary:
	return Page.card(w, fid, {"view": view, "id": id, "page": 0}.merged(extra), sel)


func _grid(w: SimWorld, view: String, id: int, fid := 0) -> Dictionary:
	return GridPage.card(w, fid, {"view": view, "id": id, "page": 0})


## What an order does, in a word: its type with its act, or the field it sets.
func _kind(cmd: Dictionary) -> String:
	for k in ["act", "drop", "cancel", "on", "share", "reserve"]:
		if cmd.has(k):
			return "%s:%s" % [cmd.type, cmd[k] if k == "act" else k]
	return "%s:%s" % [cmd.type, cmd.to] if String(cmd.type) == "maglev13_table" else String(cmd.type)


func _sound(c: Dictionary, st: Dictionary) -> void:
	var at := "%s %s" % [st.view, st.get("sub", "")]
	check(String(c.title) != "" and not (c.lines as Array).is_empty(), at + ": a title and lines")
	check(c.buttons.size() + (0 if bool(c.get("own", false)) else 1) <= ROOM, "%s: %d buttons fit" % [at, c.buttons.size()])
	var keys := Page.keys_of(c)
	check(not keys.has("") and not keys.has("L"), at + ": each button has a key, L is Back")
	for i in keys.size():
		check(keys.count(keys[i]) == 1, "%s: key %s once" % [at, keys[i]])
	for b in c.buttons:
		check(String(b.title) != "" and String(b.title).length() <= 40, "%s: %s has a short title" % [at, b.title])
		check(["cmd", "go", "show", "rail", "grid", "mag", "map", "why"].any(func(k): return b.has(k)), "%s: %s does something" % [at, b.title])
		check(not b.has("why") or String(b.why) != "", "%s: %s says why" % [at, b.title])
	for l in c.lines:
		check(not String(l).contains("<null>") and not String(l).contains("_") and String(l) != "", "%s: plain words: %s" % [at, l])


## Every card that the buttons lead to, from the terminal: {kind of order: button}. Each card is checked.
func _walk(w: SimWorld, first: Array, most := 900) -> Dictionary:
	var out := {}
	var seen := {}
	var todo := first.duplicate(true)
	while not todo.is_empty() and seen.size() < most:
		var st: Dictionary = todo.pop_front()
		var slim := st.duplicate()
		slim.erase("sure")
		if seen.has(str(slim)):
			continue
		seen[str(slim)] = true
		var c: Dictionary = GridPage.card(w, 0, st) if st.has("on_grid") else Page.card(w, 0, st)
		_sound(c, st)
		for b in c.buttons:
			if b.has("cmd"):
				var kind := _kind(b.cmd)
				if not out.has(kind) or String(out[kind].refused) != "" and String(b.refused) == "":
					out[kind] = b
			for key in ["go", "grid", "mag", "then"]:
				if b.has(key) and not b.has("sure") and (b[key].get("cars", []) as Array).size() < 3:
					var next: Dictionary = {"page": 0}.merged(b[key], true)
					if key == "grid" or st.has("on_grid") and key in ["go", "then"]:
						next.on_grid = true
					todo.append(next)
	out.seen = seen.size()
	return out


# ---------------------------------------------------------------- every order, every card
func test_every_card_and_order() -> void:
	var X := _pair()
	var w: SimWorld = X[0]
	var a: Dictionary = X[1]
	var t := _made(w, a, ["mag_supply", "mag_vehicle"])
	_park(w, a, "mbt")
	w.run_ticks(2)
	w.sys_state.rail13.tracks[int(X[3])].cut.append(4)
	var got := _walk(w, [{"view": "terminal", "id": int(a.id)}, {"view": "list", "id": -1}, {"view": "layouts", "id": int(a.id), "cars": ["mag_supply"]}])
	for kind in ["maglev13_take_up", "maglev13_train", "maglev13_layout", "maglev13_send", "maglev13_order:hold", "maglev13_order:go", "maglev13_order:recall",
			"maglev13_order:home", "maglev13_order:scrap", "maglev13_bay", "maglev13_table:siding", "maglev13_on:on", "maglev13_service", "maglev13_module:in", "grid13_set:share", "grid13_set:reserve",
			"grid13_line:on", "grid13_repair", "network13_keep", "rail13_lay"]:
		check(got.has(kind), "an order on a card: " + kind)
	print("    cards seen: %d, orders: %s" % [got.seen, got.keys()])
	check_eq(String(t.name) != "", true, "a train")


func test_off_shows_nothing() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_deep(w, e, 5)
	check_eq(Page.card(w, 0, {"view": "terminal", "id": int(e.id)}).buttons, [], "no card without the rule")
	var hud := _hud(w, e, "network")
	for title in ["Maglev", "Power Grid", "Terminal", "By Maglev"]:
		check(_real(hud, title) == null, "off: no button " + title)
	hud.bunker.set_page(hud, "floor")
	_redo(hud, e)
	check(_real(hud, "Terminal") == null, "off: no terminal to build")
	check_eq(Page.sig(hud, w) + GridPage.sig(hud, w), "", "off: no signature")
	_free(hud)


## The floor card offers the terminal, by mouse and by SHIFT+V, and says the price; without the money it says so.
func test_build_a_terminal_from_the_floor_card() -> void:
	var w := _world(ON.merged({"civil13": false, "grid13": false}, true))
	var e: Dictionary = _bunkers(w, 1)[0]
	_deep(w, e, 5)
	w.run_ticks(12)
	var hud := _hud(w, e, "floor")
	hud.mv.under_switch.floor_view.floor_index = 4
	var cmd := {"type": "maglev13_build", "building_id": int(e.id), "floor_id": int(e.understrike_floors[4].id)}
	w.factions[0].credits = 0
	_redo(hud, e)
	var why: String = w.preview_command(cmd.merged({"issuer": 0}))
	var btn: Button = _real(hud, "Terminal")
	check(btn != null and hud._hotkeys.get("SHIFT+V") == btn, "Terminal stands on the free deepest floor, on SHIFT+V")
	if btn == null:
		_free(hud)
		return
	check(why != "" and btn.disabled and btn.tooltip_text.contains(why), "without money it is greyed and says why: %s | %s" % [why, btn.tooltip_text])
	w.credit(0, {"credits": 100000, "salvage": 50000, "ore": 50000, "fuel": 20000, "ammo": 20000, "timber": 20000}, "test")
	check_eq(w.preview_command(cmd.merged({"issuer": 0})), "", "with the money it is allowed")
	_redo(hud, e)
	btn = _real(hud, "Terminal")
	check(not btn.disabled, "and can be pressed")
	btn.pressed.emit()
	check_eq(hud.mv.issued.map(func(c): return [c.type, int(c.get("floor_id", -1))]), [["maglev13_build", int(e.understrike_floors[4].id)]], "one press, one order")
	w.run_ticks(3)
	_redo(hud, e)
	check(String(hud._card_title.text).contains("TERMINAL"), "then the floor shows the building site: %s" % hud._card_title.text)
	check(_real(hud, "Terminal") == null, "and no second Terminal button")
	_free(hud)


## The orders that need a special guest: aircraft in the hangar and in a stall, a Juggernaut above, a vehicle in a cell, a car on the siding.
func test_orders_with_guests() -> void:
	var X := _pair(["storage", "heavy"], {"civil13": false, "grid13": false})
	var w: SimWorld = X[0]
	var a: Dictionary = X[1]
	var T: Dictionary = X[4]
	var id := int(a.id)
	var j: Dictionary = w.entities[w.spawn_unit("a_juggernaut", 0, Heavy.pad_pos(T.heavy, "lift") + Vector2(0, 7))]
	w.run_ticks(12)
	var c := _card(w, "module", id, {"sub": "heavy"})
	var b := _btn(c, String(Page.unit_name(j)))
	check(b.has("go"), "the Juggernaut above ground stands on the strip's card: %s" % [c.buttons.map(func(x): return x.title)])
	c = Page.card(w, 0, b.go) if b.has("go") else {"buttons": [], "lines": []}
	check(String(_btn(c, "Onto Transporter").get("refused", "")) != "", "it is not on the lift: the transporter button says why")
	_press(w, _btn(c, "Go Below"), "the Juggernaut goes below")
	w.run_ticks(40)
	var below := _card(w, "ship", id, {"unit": int(j.id)})
	check(not below.lines.has("Above ground"), "its card follows it: %s" % [below.lines])
	for kind in ["auto", "spmt", "stay"]:
		check(below.buttons.any(func(x): return x.get("cmd", {}).get("act", "") == kind), "heavy order " + kind)
	var v := _park(w, a, "a_recon_car")
	c = _card(w, "pick", id, {"sub": "storage"}, 0, [int(v.id)])
	check_eq(int(c.buttons[0].cmd.unit_id), int(v.id), "the selected vehicle stands first")
	_press(w, c.buttons[0], "it is stored")
	for i in 60:
		w.run_ticks(20)
		if (T.mods.storage.cells as Array).any(func(u): return int(u.get("id", -1)) == int(v.id)):
			break
	c = _card(w, "module", id, {"sub": "storage"})
	var out := _btn(c, "Bring Out %s" % Page.unit_name(v))
	check(not out.is_empty(), "a stored vehicle has a button: %s" % [c.buttons.map(func(x): return x.title)])
	if not out.is_empty():
		_press(w, out, "it comes out again")
		check_eq(_btn(_card(w, "module", id, {"sub": "storage"}), "Bring Out %s" % Page.unit_name(v)).get("refused", ""), "It is on its way already.", "twice: the button says why")
	T.siding.H1.append({"type": "mag_troop"})
	_press(w, _btn(_card(w, "table", id, {"sub": "T1"}), "Siding 1 to Track"), "a car from the siding")
	check_eq(String(T.tables.T1.st), "fetch", "the table moves")


func test_aircraft_by_train() -> void:
	var w := _world(ON.merged({"civil13": false, "grid13": false}, true))
	w.credit(0, {"credits": 100000, "salvage": 50000, "ore": 50000, "fuel": 20000, "ammo": 20000}, "test")
	w.factions[0].research.done.append_array(AirWing13.projects(w, 0))
	var bs := _bunkers(w, 2)
	var crafts: Array = []
	for e in bs:
		_deep(w, e, 5)
		e.understrike_floors[3].room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0, "full13": "workshop"}
		check(AirTube13.build_now(w, e, 4, true), "tube placed")
		AirTube13.build_floor_now(w, e, e.understrike_floors[4], "air_wyvern")
		AirWing13._sync(w)
		_deep(w, e, 6)
		var T: Dictionary = Maglev13.build_now(w, e, e.understrike_floors[-1])
		Mod.finish(w, T, "air")
		var f: Dictionary = w.sys_state.air_wing13.floors[int(e.understrike_floors[4].id)]
		crafts.append(preload("res://sim/systems/air_craft13.gd").add(w, f, "wyvern", AirWing13.free_place(w, f)))
	_mag_line(w, bs[0], bs[1])
	w.run_ticks(3)
	_made(w, bs[0], ["mag_wyvern"])
	var st := {"view": "crafts", "id": int(bs[0].id), "to": int(bs[1].id), "page": 0}
	var c := Page.card(w, 0, st)
	_sound(c, st)
	check(c.buttons.size() == 1 and c.buttons[0].has("go"), "the Wyvern can go on the list: %s" % [c.buttons])
	if c.buttons.is_empty() or not c.buttons[0].has("go"):
		return
	c = Page.card(w, 0, (c.buttons[0].go as Dictionary).merged({"view": "load"}, true))
	check(String(c.lines[1]).contains("Wyvern"), "it is named: %s" % c.lines[1])
	var send := _btn(c, "Send")
	check_eq(send.cmd.load, {"crafts": [int(crafts[0].id)]}, "the order carries it")
	check_eq(String(send.refused), "", "and is taken")
	var T: Dictionary = Maglev13.terminal(w, int(bs[0].id))
	crafts[0].car = {"ph": "stall", "dir": "down", "t": 0}
	crafts[0].why = ""
	T.mods.air.stalls[0] = int(crafts[0].id)
	c = _card(w, "module", int(bs[0].id), {"sub": "air"})
	check(c.buttons.any(func(b): return b.get("cmd", {}).get("act", "") == "launch" and String(b.refused) == ""), "an aircraft in a stall can be launched: %s" % [c.buttons.map(func(b): return [b.title, b.refused])])


## The buttons' orders go through: a train is made from the card, loaded, sent, held, goes on; a bay is shut; an order for goods stands; residents ride.
func test_the_day_of_a_train() -> void:
	var X := _pair([])
	var w: SimWorld = X[0]
	var a := int(X[1].id)
	var b := int(X[2].id)
	var c := _card(w, "make", a, {"cars": ["mag_supply"]})
	c = Page.card(w, 0, _btn(c, "Add Vehicle car").get("go", _btn(c, c.buttons[3].title).go))
	check(String(c.lines[0]).contains("supply"), "both cars stand on the card: %s" % c.lines[0])
	_press(w, _btn(c, "Build Train"), "the train is ordered")
	w.run_ticks(1500)
	var trains: Array = Maglev13.page(w, 0).trains
	check_eq(trains.size(), 1, "it is built")
	if trains.is_empty():
		return
	var id := int(trains[0].id)
	check(Stock13.put(w, X[1], "ore", 500) > 100 or Stock13.stock_of(w, X[1], "ore") > 100, "ore in store")
	c = _card(w, "load", a, {"goods": {"ore": 100}})
	check(String(c.buttons[0].title).ends_with(Rail13.name_of(w, b)), "with one other terminal the goal is set: %s" % c.buttons[0].title)
	check_eq(_btn(_card(w, "load", a), "Send").refused, "Choose something to send.", "an empty list is refused on the button")
	_press(w, _btn(c, "Send"), "it is sent")
	_press(w, _btn(_card(w, "train", id), "Hold"), "Hold")
	check(String(_card(w, "train", id).lines[0]).begins_with("On Hold"), "the card says so: %s" % _card(w, "train", id).lines[0])
	check(String(_btn(_card(w, "train", id), "Hold").refused) != "", "Hold twice: the button says why")
	_press(w, _btn(_card(w, "train", id), "Go"), "Go")
	_press(w, _btn(_card(w, "bay", a, {"sub": "A1:0"}), "Shut the Bay"), "a bay is shut")
	check(String(_card(w, "bay", a, {"sub": "A1:0"}).lines[0]).contains("shut"), "its card says so")
	c = _card(w, "keep1", b, {"key": "ore", "n": 50})
	_press(w, _btn(c, "Set the Order"), "a standing order")
	check_eq(String(Freight13.order_at(w, b, "ore").get("by", "")), "maglev", "by maglev")
	check(String(_btn(_card(w, "keep", b), "Ore").sub).contains("keep 50"), "the list shows the target: %s" % _btn(_card(w, "keep", b), "Ore").sub)
	_press(w, _btn(_card(w, "keep1", b, {"key": "ore", "n": 50}), "End the Order"), "it ends")
	c = _card(w, "evac", a)
	_press(w, _btn(c, "Start"), "residents go")
	check_eq(String(SimWorld.Evac13.page(w, 0, a).by), "maglev", "by train")
	_press(w, _btn(_card(w, "evac", a), "Stop"), "and stop")
	_press(w, _btn(_card(w, "module", a, {"sub": "storage"}), "Build %s" % C9.MODULES.storage.name), "a module is ordered")
	c = _card(w, "module", a, {"sub": "storage", "sure": "cancel"})
	_press(w, _btn(c, "Sure? Stop Building"), "and stopped")


# ---------------------------------------------------------------- states and reasons
func test_states_and_reasons() -> void:
	var X := _pair()
	var w: SimWorld = X[0]
	var a := int(X[1].id)
	var T: Dictionary = X[4]
	var lid := int(X[3])
	check(not String(_card(w, "terminal", a).title).contains("NO POWER"), "with power")
	T.sub.trip_until = w.tick + 150
	w.run_ticks(2)
	var c := _grid(w, "bunker", a)
	check(String(c.lines[1]).contains("tripped") and String(c.lines[1]).contains("Back in 8 s"), "tripped, with the time: %s" % c.lines[1])
	Attacks.hit_sub(w, T, 600)
	c = _grid(w, "bunker", a)
	check(String(c.lines[1]).contains("wrecked") and String(c.lines[1]).contains("Whole in 60 s"), "wrecked, with the time: %s" % c.lines[1])
	_press(w, _btn(c, "Repair Substation"), "crews are sent")
	check(String(_grid(w, "bunker", a).lines[1]).contains("Whole in 20 s") or String(_grid(w, "bunker", a).lines[1]).contains("Whole in 19 s"), "three times as fast: %s" % _grid(w, "bunker", a).lines[1])
	w.run_ticks(25)
	c = _grid(w, "line", lid)
	check(String(c.lines[0]).contains("substation"), "the line says why it is down: %s" % c.lines[0])
	Attacks.cut_line(w, lid, 4, 100000)
	c = _card(w, "track", lid)
	check(c.lines.any(func(l): return String(l).to_lower().contains("cut")), "a cut line on the track's card: %s" % [c.lines])
	var row: Dictionary = Page._track_row(Page._find(Maglev13.page(w, 0).tracks, "link_id", lid))
	check(row.icon == "grid:line_cut", "and in the list: %s" % row.icon)
	var other := _world(ON)
	var e: Dictionary = _bunkers(other, 1)[0]
	_deep(other, e, 5)
	other.factions[0].stage = 9
	check_eq(other.preview_command({"type": "maglev13_build", "issuer": 0, "building_id": int(e.id), "floor_id": int(e.understrike_floors[-1].id)}), C9.NEEDS_STAGE, "the reason for no terminal")
	check(String(_card(other, "list", -1).lines[0]).contains("No terminal yet"), "the empty list says what to do")


func test_no_power_is_said() -> void:
	var X := _pair([])
	var w: SimWorld = X[0]
	X[1].understrike_floors[-1].room.cut13 = true
	var c := _card(w, "terminal", int(X[1].id))
	check(String(c.title).contains("NO POWER") and String(c.lines[0]).begins_with("NO POWER"), "NO POWER: %s, %s" % [c.title, c.lines[0]])
	check_eq(Page.waits(w, 0).size(), 1, "and it is told")
	check_eq(Page.waits(w, 1), {}, "not to others")


## A widened track that cannot be paid is a refused order with its reason.
func test_a_track_without_money_is_refused_on_the_button() -> void:
	var w := _world(ON)
	var bs := _bunkers(w, 2)
	for e in bs:
		_term(w, e)
	var lid := _link(w, bs[0], bs[1], 12, false)
	w.sys_state.network13.links[lid].lined = true
	w.run_ticks(2)
	var lay := func() -> Dictionary: return _card(w, "track", lid).buttons[0]
	check(String(lay.call().title).begins_with("Lay Maglev"), "track can be laid: %s" % lay.call().title)
	check_eq(lay.call().refused, "", "with ore")
	w.sys_state.network13.links[lid].lined = false
	check(String(lay.call().refused) != "" and String(lay.call().sub) != "10 ore a tile", "an unlined link: %s" % lay.call().sub)
	w.sys_state.network13.links[lid].lined = true
	w.factions[0].stock.ore = 0
	for e in bs:
		for key in w.sys_state.get("stock13", {}).get("bunkers", {}).get(int(e.id), {}).get("stock", {}):
			w.sys_state.stock13.bunkers[int(e.id)].stock[key] = 0
	var b: Dictionary = lay.call()
	check(String(b.refused) != "", "without ore the button is refused: %s" % b.refused)


# ---------------------------------------------------------------- an enemy
func test_an_enemy_sees_what_was_found() -> void:
	var X := _pair([])
	var w: SimWorld = X[0]
	var a := int(X[1].id)
	_made(w, X[1], ["mag_supply"])
	var name: String = Rail13.name_of(w, a)
	for view in ["terminal", "track", "trains", "hall", "enemy", "list", "bay", "module"]:
		for id in [a, int(X[3])]:
			var c := _card(w, view, id, {"sub": "A1:0"}, 1)
			check(not str(c).contains(name) and not str(c).contains("Maglev 1"), "%s tells side 1 nothing" % view)
	for view in ["bunker", "line", "list"]:
		check(not str(_grid(w, view, a, 1)).contains(name) and not str(_grid(w, view, int(X[3]), 1)).contains(name), "grid %s tells side 1 nothing" % view)
	check_eq(Page.alert(w, {"type": "Mag13Built", "owners": [0], "building_id": a, "floor_id": 1}, 1), {}, "no alert for side 1")
	X[4].found = {1: true} if typeof(X[4].get("found", {})) == TYPE_DICTIONARY else X[4].found
	var c := _card(w, "list", -1, {}, 1)
	check(c.buttons.any(func(b): return b.title == "Enemy Terminal"), "found: it stands in the list")
	c = _card(w, "enemy", a, {}, 1)
	check(String(c.lines[0]).contains("substation") and not str(c).contains("HP") and not c.buttons.any(func(b): return b.has("cmd")), "what was found, no state and no orders: %s" % c.lines[0])


# ---------------------------------------------------------------- alerts
func test_alerts_ring_once_per_cause() -> void:
	var X := _pair([])
	var w: SimWorld = X[0]
	var a := int(X[1].id)
	var lid := int(X[3])
	var hud := _hud(w, X[1], "floor")
	var lines := func() -> Array: return hud._alerts.duplicate()
	var tell := func(evs: Array) -> void: hud._on_events(evs)
	hud._alerts.clear()
	tell.call([{"type": "Mag13Lost", "owners": [0], "what": "line", "parts": ["line"], "link_id": lid, "building_id": a, "quiet": true, "reason": "x"},
		{"type": "Mag13Trip", "owners": [0], "building_id": a, "quiet": true, "reason": "x"}, {"type": "Rail13TrackCut", "owners": [0], "link_id": lid, "tile": 3, "kind": "maglev", "quiet": true}])
	check_eq(lines.call().size(), 0, "quiet events never ring: %s" % [lines.call()])
	tell.call([{"type": "Rail13TrackCut", "owners": [0], "link_id": lid, "tile": 3, "kind": "maglev", "quiet": false}, {"type": "Mag13Lost", "owners": [0], "what": "line", "parts": ["line"], "link_id": lid, "building_id": a, "quiet": false, "reason": "The power line is cut."}])
	check_eq(lines.call().size(), 1, "trough and line of one charge: one alert: %s" % [lines.call().map(func(l): return l.text)])
	hud._bunker_jump = {}
	tell.call([{"type": "Grid13LineDown", "owners": [0], "building_id": a, "cause": "substation", "links": [lid], "reason": "Grid link down."}])
	check_eq(lines.call().size(), 2, "the grid's own")
	check_eq(int(hud._bunker_jump.get("floor_id", -1)), int(X[4].floor_id), "with a jump to the terminal")
	var born: float = lines.call()[-1].born
	OS.delay_msec(30)
	tell.call([{"type": "Grid13LineDown", "owners": [0], "building_id": a, "cause": "substation", "links": [lid], "reason": "Grid link down."}])
	check_eq(lines.call()[-1].born, born, "the same cause within ten seconds does not ring again")
	tell.call([{"type": "Mag13Held", "owners": [0], "train_id": 1, "building_id": a, "link_id": -1, "reason": "Waiting for the Armored Recon Car."}, {"type": "Mag13Held", "owners": [0], "train_id": 1, "building_id": a, "link_id": -1, "reason": "The track is cut."}, {"type": "Mag13Left", "owners": [0], "train_id": 1, "building_id": a, "to": 2},
		{"type": "Grid13Import", "owners": [0], "building_id": a, "n": 3, "short": 0, "from": [], "reason": "y"}, {"type": "Mag13Built", "owners": [1], "building_id": a}])
	check_eq(lines.call().size(), 2, "daily work, told causes and other sides ring nothing")
	tell.call([{"type": "Mag13Held", "owners": [0], "train_id": 1, "building_id": a, "link_id": -1, "reason": "No fuel."}])
	check_eq(lines.call().size(), 3, "a train that waits for something else does")
	X[1].understrike_floors[-1].room.cut13 = true
	var rang: Array = []
	for i in 30:
		w.tick += 20
		Page.watch(hud, w)
		var at: Variant = Page._said(hud).rang.get("mag13:power:%d" % a)
		if at != null and not rang.has(at):
			rang.append(at)
	check_eq(rang.size(), 1, "one ring in 30 seconds without power: at %s" % [rang])
	check_eq(lines.call().filter(func(l): return String(l.text).contains("NO POWER")).size(), 1, "NO POWER rings once")
	_free(hud)


# ---------------------------------------------------------------- the real screen
func test_on_the_screen() -> void:
	var X := _pair()
	var w: SimWorld = X[0]
	var e: Dictionary = X[1]
	_park(w, e, "mbt")
	_made(w, e, ["mag_supply"])
	var hud := _hud(w, e, "floor")
	var fv: Object = hud.mv.under_switch.floor_view
	fv.floor_index = 4
	_redo(hud, e)
	check(String(hud._card_title.text).begins_with("MAGLEV TERMINAL"), "the terminal's floor shows its own card: %s" % hud._card_title.text)
	check(Page.inspect(hud, w), "and its lines")
	check(hud._insp_info.text.contains("A1:"), "with the tracks: %s" % hud._insp_info.text)
	for path in [["Q"], ["W"], ["E"], ["R"], ["T"], ["Y"], ["U"], ["I"], ["O"], ["J"]]:
		_redo(hud, e)
		hud.hotkey_clashes.clear()
		for key in path:
			var btn: Button = hud._hotkeys.get(key)
			check(btn != null, "key %s is there" % key)
			if btn != null:
				btn.pressed.emit()
		_redo(hud, e)
		check_eq(hud.hotkey_clashes, [], "after %s no key stands twice" % [path])
		check(not String(hud._card_title.text).begins_with("MAGLEV TERMINAL"), "key %s opens a card: %s" % [path, hud._card_title.text])
		var back: Button = hud._hotkeys.get("L")
		check(back != null, "Back on L")
		Page.open(hud, {"view": "terminal", "id": int(e.id)})
	hud.bunker.set_page(hud, "floor")
	_redo(hud, e)
	hud._hotkeys.get("L").pressed.emit()
	hud.hotkey_clashes.clear()
	_redo(hud, e)
	check(not String(hud._card_title.text).begins_with("MAGLEV TERMINAL"), "L: the floor's general controls")
	check(_real(hud, "Maglev") != null, "with the way back")
	check_eq(hud.hotkey_clashes, [], "and no key twice on the floor card")
	Page.picked(hud, {"kind": "place", "id": "A1:2", "building_id": int(e.id), "floor_id": int(X[4].floor_id)})
	_redo(hud, e)
	check(String(hud._card_title.text).begins_with("BAY 3"), "a click on a bay opens it: %s" % hud._card_title.text)
	Page.picked(hud, {"kind": "place", "id": "substation", "building_id": int(e.id), "floor_id": int(X[4].floor_id)})
	_redo(hud, e)
	check(String(hud._card_title.text).begins_with("POWER"), "the substation opens the grid: %s" % hud._card_title.text)
	check_eq([Page.heading("IN THE HALL"), Page.heading("TRACK A2"), Page.heading("Maglev 1")], ["In the Hall", "Track A2", "Maglev 1"], "names beside the picture")
	for p in Floor13.PLACES:
		if not p[0] in ["lift", "stairs"]:
			var st := Page.place_state(w, 0, int(e.id), p[0])
			var c: Dictionary = GridPage.card(w, 0, st.grid) if st.has("grid") else Page.card(w, 0, st)
			_sound(c, {"view": "place", "sub": p[0]})
			check(not bool(c.get("top", false)), "%s has a card of its own" % p[0])
	Page.picked(hud, {})
	_redo(hud, e)
	check(String(hud._card_title.text).begins_with("MAGLEV TERMINAL"), "given up: the terminal's card again")
	hud.bunker.set_page(hud, "network")
	hud.hotkey_clashes.clear()
	_redo(hud, e)
	check(_real(hud, "Maglev") != null and _real(hud, "Power Grid") != null, "both tabs on the Network page")
	check_eq(hud.hotkey_clashes, [], "no key twice there")
	fv.floor_index = 0
	hud.bunker.set_page(hud, "floor")
	_redo(hud, e)
	check(_real(hud, "Maglev") != null, "other floors lead to it")
	Page.open(hud, {"view": "trains", "id": int(e.id)})
	fv.floor_index = 1
	_redo(hud, e)
	check_eq(hud.bunker.page, "floor", "another floor: its own controls")
	_free(hud)


## A count of seconds is no reason to build the card anew; a change of state is.
func test_the_signature_leaves_out_what_only_ticks() -> void:
	var X := _pair(["storage", "weapons", "air", "service"])
	var w: SimWorld = X[0]
	var e: Dictionary = X[1]
	# two cars alike: the selected one comes first, and the card is drawn anew though it reads the same, or the button would send the other car
	var one := _park(w, e, "a_recon_car")
	var two := _park(w, e, "a_recon_car")
	var pick := {"view": "pick", "id": int(e.id), "sub": "storage"}
	for car in [one, two]:
		check_eq(int(Page.card(w, 0, pick, [int(car.id)]).buttons[0].cmd.unit_id), int(car.id), "the selected car comes first")
	var hud0 := _hud(w, e, "floor")
	hud0.mv.under_switch.floor_view.floor_index = 4
	Page.open(hud0, pick)
	var sigs: Array = []
	for car in [one, two]:
		hud0.mv.under_switch.floor_view.picked = [car]
		sigs.append(Page.sig(hud0, w))
	check(sigs[0] != sigs[1], "another car behind the same words is another card")
	_free(hud0)
	_ok(w, {"type": "maglev13_module", "issuer": 0, "building_id": int(e.id), "module": "heavy"}, "a module is being built")
	_ok(w, {"type": "maglev13_train", "issuer": 0, "building_id": int(e.id), "cars": ["mag_supply"]}, "a train is being built")
	X[4].sub.hp = 300
	var hud := _hud(w, e, "floor")
	hud.mv.under_switch.floor_view.floor_index = 4
	for st in [{"view": "terminal"}, {"view": "modules"}, {"view": "module", "sub": "heavy"}, {"view": "trains"}, {"view": "hall", "sub": "A1"}]:
		Page.open(hud, {"id": int(e.id)}.merged(st))
		_redo(hud, e)
		var was := Page.sig(hud, w)
		var lines := str(Page.now(hud, w, Page.state_of(hud)).lines)
		w.run_ticks(60)
		check_eq(Page.sig(hud, w), was, "%s: three seconds change nothing on the buttons" % st.view)
		check(st.view in ["hall", "modules"] or str(Page.now(hud, w, Page.state_of(hud)).lines) != lines, "%s: but the lines go on" % st.view)
		check(was != "", "%s: it has a signature" % st.view)
	Page.open(hud, {"view": "hall", "id": int(e.id), "sub": "A1"})
	_redo(hud, e)
	var was := Page.sig(hud, w)
	_ok(w, {"type": "maglev13_bay", "issuer": 0, "building_id": int(e.id), "bay": "A1:0", "open": false}, "a bay is shut")
	check(Page.sig(hud, w) != was, "a shut bay does change it")
	Page.open(hud, {"view": "bunker", "id": int(e.id)}, GridPage.PAGE)
	_redo(hud, e)
	was = GridPage.sig(hud, w)
	w.run_ticks(60)
	check_eq(GridPage.sig(hud, w), was, "the grid's card too")
	_free(hud)


## Send of the Network page: one key switches it to the maglev, and the tip says how long it takes or why not.
func test_send_by_maglev() -> void:
	var X := _pair([])
	var w: SimWorld = X[0]
	var e: Dictionary = X[1]
	var small := _park(w, e, "a_recon_car")
	var big := _park(w, e, "mbt")
	_made(w, e, ["mag_vehicle"])
	var hud := _hud(w, e, "floor")
	check_eq(Page.by(hud), {}, "not unless asked")
	hud.set_meta(Page.META_BY, true)
	check_eq(Page.by(hud), {"by": "maglev"}, "asked for")
	check(Page.send_words(w, 0, int(e.id), int(X[2].id), small).contains("about"), "how long: %s" % Page.send_words(w, 0, int(e.id), int(X[2].id), small))
	check(Page.send_words(w, 0, int(e.id), int(X[2].id), big).contains("wide"), "why not a tank: %s" % Page.send_words(w, 0, int(e.id), int(X[2].id), big))
	hud.mv.under_switch.floor_view.picked = [small]
	_redo(hud, e)
	check(hud._hotkeys.has("SHIFT+Z") and hud.hotkey_clashes.is_empty(), "By Maglev has a key of its own")
	var send: Button = _real(hud, "Send to ")
	check(send != null, "a Send button")
	if send != null:
		send.pressed.emit()
		check_eq(String(hud.mv.issued[-1].get("by", "")), "maglev", "it goes by maglev")
	_free(hud)


func test_the_icon_is_there() -> void:
	const Art := preload("res://presentation/art/art_catalog.gd")
	var pink: Texture2D = Art.icon("no_such_icon_13")
	var img: Image = Art.icon("us_maglev_terminal").get_image()
	check(img.get_width() == 32 and (pink == null or img.get_data() != pink.get_image().get_data()), "the terminal's icon is no pink square")
	for name in ["bunker_shares", "line_whole", "line_carry", "line_cut"]:
		check(Page.icon_of("grid:" + name) != null, "grid icon " + name)
