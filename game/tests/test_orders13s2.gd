extends "res://tests/test_base.gd"
## G13 slice 2 WP11a: every D14 button, key, tooltip and alert of the Stock page, the carrier card, the upgrade card and the Network
## page's order and shipment rows. The card is the real Hud over stub match and floor views (as test_orders13); key and mouse events are
## real InputEvents sent to the real handler / viewport.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Page13 = preload("res://presentation/hud/network_page13.gd")
const Switcher = preload("res://presentation/hud/bunker_switcher13.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const HudTheme = preload("res://presentation/hud/hud_theme.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const VIEW_SRC := "res://presentation/view/under_floor_view.gd"
const FIT := "a_apc"   # on Content13.CARRY_FITS


class StubFloorView extends RefCounted:
	var e: Dictionary = {}
	var floor_index := 0
	var plan_mode: Dictionary = {}
	var view_mode := "hall"   # WP11b: the Back Rooms button reads it
	var picked: Array = []
	var selection: Array = []
	var w: SimWorld = null
	func world() -> SimWorld:
		return w
	func hover_text() -> String:
		return ""
	func entrance() -> Dictionary:
		return e
	func current_floor() -> Dictionary:
		return e.understrike_floors[floor_index]
	func selected_units() -> Array:
		return picked
	func cancel_plan() -> void:
		plan_mode = {}
	func begin_plan(kind: String, template: String) -> void:
		plan_mode = {"kind": kind, "template": template}


class StubSwitch extends RefCounted:
	var floor_view = null
	var entered: Array = []
	func enter(id: int, _f := 0) -> void:
		entered.append(id)
	func leave() -> void:
		pass


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	var selection: Array = []   # flow_bar reads it once the tree runs frames
	var issued: Array = []
	func issue(cmd: Dictionary) -> void:
		issued.append(cmd)


## Two linked bunkers of side 0, each a practice bunker (B3 small Storage, B2 small Workshop on the first), a portal on B1.
func _scene() -> Dictionary:
	var w := make_world({"network13": true})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	for k in ["credits", "ore", "timber", "fuel", "salvage"]:
		w.factions[0].stock[k] = 99999
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var bunkers: Array = []
	for ring in [4, 6, 8, 10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if bunkers.size() < 2 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() \
					and bunkers.all(func(b): return absi(cell.x - b.cell.x) + absi(cell.y - b.cell.y) >= 9):
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
				Understrike.setup_practice(w, e)
				e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
				e.understrike_floors[1].room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0}
				e.understrike_floors[0].vehicles = []
				bunkers.append(e)
	var out := {"w": w, "bunkers": bunkers, "portals": []}
	for b in bunkers:
		out.portals.append(Links13.build_portal_now(w, b, b.understrike_floors[0], 3))
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in 31:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": int(out.portals[0]), "b": int(out.portals[1]), "route": cells, "length": 30, "state": "open", "hp": 800, "max_hp": 800, "lined": false}
	net.portals[int(out.portals[0])].link = lid
	net.portals[int(out.portals[1])].link = lid
	out.link = lid
	return out


func _hud(w: SimWorld, e: Dictionary, page := "floor", picked: Array = [], floor_index := 0, pf := 0) -> Object:
	var mv := StubMV.new()
	mv._world = w
	mv.player_fid = pf
	var fv := StubFloorView.new()
	fv.e = e
	fv.w = w
	fv.picked = picked
	fv.floor_index = floor_index
	for u in picked:
		fv.selection.append(int(u.id))
	var sw := StubSwitch.new()
	sw.floor_view = fv
	mv.under_switch = sw
	var hud = HudScript.new()
	hud.set_meta("stub_mv", mv)
	hud.mv = mv
	hud.layer = ScaledLayer.new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = HudTheme.make_theme()
	hud._build_ui()
	mv.world_events.connect(hud._on_events)
	hud.bunker.switch = sw
	hud.bunker.active = true
	hud.bunker.page = page
	var root := _root()
	if root != null:
		root.add_child(hud)   # real mouse input needs a viewport
	_redo(hud, e)
	return hud


## The scene tree's root window, or null: the suite runs these tests from run_tests.gd's _init, before Engine.get_main_loop() exists.
## The real mouse test needs it, so tools/ is not used: RUN/tmp/s2-wp11a/mouse_driver.gd runs it from _initialize (evidence wp11a-mouse.log).
func _root() -> Window:
	var loop = Engine.get_main_loop()
	return (loop as SceneTree).root if loop is SceneTree else null


func _redo(hud: Object, e: Dictionary) -> void:
	hud._clear_card()
	hud._build_bunker_card(e)
	hud._update_card_state("bunker", [e], hud._world())


func _free(hud: Object) -> void:
	var mv: Node = hud.get_meta("stub_mv")
	hud.free()
	mv.free()


func _find(hud: Object, title: String) -> Dictionary:
	for rec in hud._card_buttons:
		if is_instance_valid(rec.btn) and String(rec.btn.text).split("\n")[0].replace(" ", " ") == title:
			return rec
	return {}


func _starts(hud: Object, prefix: String) -> Dictionary:
	for rec in hud._card_buttons:
		if is_instance_valid(rec.btn) and String(rec.btn.text).begins_with(prefix):
			return rec
	return {}


func _titles(hud: Object) -> Array:
	return hud._card_buttons.map(func(r): return String(r.btn.text).replace("\n", " | "))


func _key(code: int, shift := false) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = true
	k.shift_pressed = shift
	return k


## A real key event through the Hud's own handler.
func _press(hud: Object, e: Dictionary, code: int, shift := false) -> void:
	hud._unhandled_input(_key(code, shift))
	_redo(hud, e)


func _fill(w: SimWorld, e: Dictionary, key: String, n: int) -> void:
	w.factions[0].stock[key] = int(w.factions[0].stock.get(key, 0)) + n
	check_eq(Stock13.put(w, e, key, n), n, "%d %s stored" % [n, key])


func _park(w: SimWorld, e: Dictionary, def: String, floor := 0) -> Dictionary:
	return Understrike.park_practice_vehicle(w, e, e.understrike_floors[floor], def)


## A button of the card proved: its text, key registration, tooltip, and disabled == the validator's own reason.
func _prove(hud: Object, w: SimWorld, title: String, key: String, tip_part: String) -> Dictionary:
	var rec := _find(hud, title)
	if not check(not rec.is_empty(), "button '%s' shown (have %s)" % [title, str(_titles(hud))]):
		return {}
	var btn: Button = rec.btn
	if key != "":
		check_eq(hud._hotkeys.get(key, null), btn, "'%s' answers key %s" % [title, key])
	check(tip_part == "" or btn.tooltip_text.contains(tip_part), "'%s' tooltip has '%s': %s" % [title, tip_part, btn.tooltip_text])
	if String(rec.get("why", "")) != "":   # a button with its own plain reason: greyed with that text, whatever the validator says
		check(btn.disabled, "'%s' is greyed by its own reason" % title)
		check(String(rec.why).length() > 8, "'%s' has a plain reason: %s" % [title, rec.why])
	elif rec.has("cmd"):
		var why := w.preview_command(rec.cmd)
		check_eq(btn.disabled, why != "", "'%s' disabled iff the validator refuses" % title)
		if why != "":
			check(btn.tooltip_text.contains(why), "'%s' tooltip carries the validator text '%s'" % [title, why])
	return rec


# ---------------------------------------------------------------- Stock page
func test_stock_page_rows_keys_and_the_owner_play_steps() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	_fill(w, a, "fuel", 300)
	var hud := _hud(w, b, "floor")
	_prove(hud, w, "Stock", "D", "Goods in this bunker, and what to keep here.")
	_press(hud, b, KEY_D)   # step 1: press D (Stock)
	check_eq(hud.bunker.page, "stock", "D opens the Stock page")
	var t := _titles(hud)
	check(t.has("Fuel 0/400") and t.has("Ore 0/400"), "rows read good, stock and capacity: %s" % str(t))
	check_eq(hud._hotkeys["E"], _starts(hud, "Fuel ").btn, "E is the Fuel row (Q salvage W ore E fuel R ammo T rare metals Y timber)")
	check(not hud._hotkeys.has("U"), "U (food) only with food on: none here")
	check(_find(hud, "Keep +100").is_empty(), "no keep button before a row is picked")
	_press(hud, b, KEY_E)
	_prove(hud, w, "Keep +100", "PERIOD", "Keep 100 fuel here.")
	_prove(hud, w, "Keep -100", "COMMA", "Keep 0 fuel here.")
	check(_find(hud, "Keep -100").btn.disabled, "Keep -100 is greyed with no keep level")
	check_eq(String(_find(hud, "Keep -100").get("why", "")), "There is no keep level to lower.", "its own plain reason")
	var mv: Node = hud.get_meta("stub_mv")
	_press(hud, b, KEY_PERIOD)
	check_eq(String(mv.issued.back().type), "network13_keep", "period issues network13_keep")
	do_cmd(w, 0, mv.issued.back().duplicate())
	_redo(hud, b)
	_press(hud, b, KEY_PERIOD)
	do_cmd(w, 0, mv.issued.back().duplicate())
	_redo(hud, b)
	check(_titles(hud).has("Fuel 0/400") and String(_starts(hud, "Fuel ").btn.tooltip_text).contains("Fuel 0 / 400 · keep 200 · from Surface"),
		"keep 200 from the Surface (the source is in the tooltip): %s" % str(_titles(hud)))
	_prove(hud, w, "From Surface", "F", "Where the goods come from: Surface.")
	_press(hud, b, KEY_F)   # step 1: press F until the Source button reads "Bunker 1"
	check_eq(int(mv.issued.back().source), int(a.id), "F issues the keep order again from Bunker 1")
	do_cmd(w, 0, mv.issued.back().duplicate())
	_redo(hud, b)
	check(_titles(hud).has("Fuel 0/400") and String(_starts(hud, "Fuel ").btn.tooltip_text).contains("Fuel 0 / 400 · keep 200 · from Bunker 1"),
		"row reads as the owner play list says (long form in the tooltip): %s" % str(_titles(hud)))
	check(_starts(hud, "From Bunker 1").size() > 0 and not _starts(hud, "From Bunker 1").btn.text.contains("\n"), "the source button reads the bunker name on one line (B-143)")
	check(String(_find(hud, "Back").btn.tooltip_text).contains("Floor controls."), "Back tooltip")
	_press(hud, b, KEY_D)
	check_eq(hud.bunker.page, "floor", "D on the Stock page goes back")
	_free(hud)


func test_ship_buttons_and_the_validator_reason() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	_fill(w, a, "fuel", 150)
	var hud := _hud(w, a, "stock")
	hud.set_meta(Freight.META_KEY, "fuel")
	_redo(hud, a)
	var to := Network13.bunker_name(w, int(s.bunkers[1].id))
	_prove(hud, w, "To " + to, "G", "Where the next load goes: %s." % to)
	var pal := int(Freight13.carrier_data().pallets)
	var rec := _prove(hud, w, "Ship 1 Load", "Z", "A carrier takes up to %d pallets (%d each) to %s. Always a whole load: a smaller amount cannot be chosen." % [pal, Freight13.pallet_size(), to])
	check_eq(String(w.preview_command(rec.cmd)), "No free carrier in %s: build one in the workshop." % Network13.bunker_name(w, int(a.id)), "no carrier: the validator's words")
	check(rec.btn.disabled and rec.btn.tooltip_text.contains("build one in the workshop"), "greyed with that reason in the tooltip")
	_park(w, a, Freight13.CARRIER)
	_redo(hud, a)
	check(not _find(hud, "Ship 1 Load").btn.disabled, "with a carrier parked the button is live")
	_free(hud)
	var h2 := _hud(w, a, "stock")   # nothing picked: no good-bound button
	for t in ["Keep +100", "From ", "Ship 1 Load"]:
		check(_starts(h2, t).is_empty(), "'%s' hidden until a row is picked" % t)
	_free(h2)


func test_g13_off_and_another_faction_see_nothing() -> void:
	var w := make_world()
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	w.factions[0].stage = 8
	var e := {}
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if e.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			e = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	var hud := _hud(w, e, "stock")
	check(_find(hud, "Stock").is_empty() and _find(hud, "Keep +100").is_empty() and _starts(hud, "To B").is_empty(), "G13 off: the stock page is the plain floor card: %s" % str(_titles(hud)))
	_redo(hud, e)
	check(_find(hud, "Stock").is_empty() and _find(hud, "Upgrade").is_empty(), "G13 off: no Stock, no upgrade")
	_free(hud)
	var s := _scene()
	s.w.factions[1].faction_def = "machine"
	var other := _hud(s.w, s.bunkers[0], "floor", [], 0, 1)   # the Machine looks at a Human A bunker
	for t in ["Stock", "Upgrade", "Network"]:
		check(_find(other, t).is_empty(), "another faction sees no '%s'" % t)
	check(other.hotkey_clashes.is_empty(), "no clash")
	_free(other)


# ---------------------------------------------------------------- floor card: carrier and upgrade
func test_carrier_card_buttons_keys_and_real_events() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var car := _park(w, a, Freight13.CARRIER)
	var veh := _park(w, a, FIT)
	if not check(not car.is_empty() and not veh.is_empty(), "a carrier and a vehicle parked on B1"):
		return
	var hud := _hud(w, a, "floor", [car])
	var vname := String(Content.unit(FIT).name)
	_prove(hud, w, Freight.load_text(FIT), "SHIFT+L", "Drive %s onto the carrier." % vname)   # B-126: "Load <short name>", one line
	check(_starts(hud, "Load ").btn.text == "Load " + Freight.load_name(FIT), "the Load button names the vehicle on its one line: %s" % _starts(hud, "Load ").btn.text)
	check(_find(hud, "Unload").is_empty() and _find(hud, "Home: here").is_empty(), "no Unload, no Home with an empty carrier at home")
	_press(hud, a, KEY_L, true)
	var mv: Node = hud.get_meta("stub_mv")
	check(not mv.issued.is_empty() and String(mv.issued.back().type) == "network13_load_vehicle" and int(mv.issued.back().vehicle_id) == int(veh.id), "SHIFT+L issues the load order: %s" % str(mv.issued))
	check(hud._hotkeys.has("L") and hud._hotkeys["L"] != hud._hotkeys["SHIFT+L"], "plain L is still the Lift, SHIFT+L is the Load")
	_free(hud)
	car.cargo = {"goods": {}, "vehicle": veh}
	car.home13 = int(s.bunkers[1].id)
	a.understrike_floors[0].vehicles.erase(veh)
	var h2 := _hud(w, a, "floor", [car])
	_prove(h2, w, "Unload", "SHIFT+L", "Drive it off into a free bay.")
	_prove(h2, w, "Home: here", "SHIFT+E", "Come back here after each job.")
	var send := _starts(h2, "Send to")
	check(not send.is_empty() and String(send.tip).contains("with its load") or String(send.tip).contains("takes its load"), "Send tooltip says it takes its load")
	_free(h2)


func test_upgrade_card_says_before_the_upgrade_that_storage_parks_nothing() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var hud := _hud(w, a, "floor", [], 2)   # B3: the small Storage
	var t: Dictionary = FloorTypes13.TYPES.storage
	var tip := "%s: %d credits, %d ore, %d timber, about %d s. The module works until the fit-out." % [t.name, int(t.cost.credits), int(t.cost.ore), int(t.cost.timber), ceili(int(t.ticks) * SimWorld.DT)]
	var rec := _prove(hud, w, "Upgrade", "SHIFT+F", tip)
	check(rec.btn.tooltip_text.contains("no longer parks vehicles"), "Storage upgrade tooltip: %s" % rec.btn.tooltip_text)
	check(String(rec.get("note", "")).contains("no longer parks vehicles"), "and the hover line carries it")
	check(not _find(hud, "Clear Module").is_empty() and _find(hud, "Cancel Dig").is_empty() and _find(hud, "Switch Off").is_empty(), "Clear Module yes, Cancel and Switch not yet")
	_press(hud, a, KEY_F, true)
	var mv: Node = hud.get_meta("stub_mv")
	check_eq(String(mv.issued.back().type), "network13_upgrade_floor", "SHIFT+F issues the upgrade")
	do_cmd(w, 0, mv.issued.back().duplicate())
	_redo(hud, a)
	_prove(hud, w, "Cancel Dig", "SHIFT+C", "Stop and get back what is not dug yet.")
	check(_find(hud, "Upgrade").is_empty(), "no second upgrade button while it digs")
	_free(hud)
	var wk := _hud(w, a, "floor", [], 1)   # B2: the Workshop says nothing about parking
	var wr := _prove(wk, w, "Upgrade", "SHIFT+F", "")
	check(not String(wr.btn.tooltip_text).contains("no longer parks"), "the Workshop upgrade makes no parking claim")
	_free(wk)
	# a finished full floor offers the switch and Clear Module
	var full := _scene()
	var fa: Dictionary = full.bunkers[0]
	fa.understrike_floors[2].room = {"id": 1, "type": "storage", "remaining_ticks": 0, "full13": "storage"}
	var fh := _hud(full.w, fa, "floor", [], 2)
	_prove(fh, full.w, "Switch Off", "SHIFT+O", "Shut this floor down.")
	_prove(fh, full.w, "Clear Module", "SHIFT+X", "Remove the module for half its price back.")
	check(_find(fh, "Upgrade").is_empty(), "a full floor has no upgrade button")
	fa.understrike_floors[2].room.off13 = true
	_redo(fh, fa)
	_prove(fh, full.w, "Switch On", "SHIFT+O", "Start it again.")
	_free(fh)


func test_carrier_is_built_where_the_borers_are() -> void:
	var s := _scene()
	var hud := _hud(s.w, s.bunkers[0], "borers", [], 1)
	var rec := _find(hud, "Dray Freight Carrier")
	check(not rec.is_empty(), "the carrier recipe is on the Borers page: %s" % str(_titles(hud)))
	if not rec.is_empty():
		check_eq(String(rec.cmd.item), "a_g13_carrier", "it queues a_g13_carrier")
	_free(hud)


# ---------------------------------------------------------------- Network page rows
func test_network_page_shows_orders_and_shipments() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	_fill(w, a, "fuel", 150)
	_park(w, a, Freight13.CARRIER)
	do_cmd(w, 0, {"type": "network13_keep", "building_id": b.id, "key": "fuel", "amount": 200, "source": int(a.id)})
	do_cmd(w, 0, {"type": "network13_ship", "building_id": a.id, "to_bunker": b.id, "key": "fuel", "pallets": 18})
	var rows := Page13.rows(w, 0)
	var kinds := rows.map(func(r): return String(r.kind))
	check(kinds.has("order") and kinds.has("shipment"), "rows carry an order and a shipment: %s" % str(kinds))
	var texts := rows.map(func(r): return String(r.text))
	var an := Network13.bunker_name(w, int(a.id))
	var bn := Network13.bunker_name(w, int(b.id))
	check(texts.any(func(t): return t.begins_with("Keep 200 fuel at %s · from %s" % [bn, an])), "order row: %s" % str(texts))
	check(texts.any(func(t): return t.begins_with("%s -> %s · 6 pallets fuel · " % [an, bn])), "shipment row: %s" % str(texts))
	var hud := _hud(w, a, "network")
	var order := _starts(hud, "Keep 200 Fuel")
	check(not order.is_empty(), "the order row is a button")
	order.btn.pressed.emit()
	check_eq(hud.bunker.page, "stock", "the order row opens that bunker's Stock page")
	check_eq(hud.get_meta(Freight.META_KEY), "fuel", "with its good picked")
	_free(hud)


func test_every_card_has_unique_keys_clear_of_the_view_keys_and_one_line_buttons() -> void:
	var src := FileAccess.get_file_as_string(VIEW_SRC)
	var from := src.find("elif event is InputEventKey and event.pressed and not event.echo:")
	check(from > 0, "the floor view's raw key block found")
	var raw := {}
	for m in RegEx.create_from_string("KEY_([A-Z])\\b").search_all(src.substr(from, 900)):
		raw[m.get_string(1)] = true
	check(raw.has("A") and raw.has("S") and raw.has("H") and raw.has("V") and raw.has("B"), "raw view keys read from the file: %s" % str(raw.keys()))
	raw["P"] = true   # the pause key
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	_fill(w, a, "fuel", 150)
	var car := _park(w, a, Freight13.CARRIER)
	var veh := _park(w, a, FIT)
	_park(w, a, "a_old_tank")
	do_cmd(w, 0, {"type": "network13_keep", "building_id": s.bunkers[1].id, "key": "fuel", "amount": 200, "source": int(a.id)})
	var cards: Array = []
	var stock := _hud(w, a, "stock")
	stock.set_meta(Freight.META_KEY, "fuel")
	_redo(stock, a)
	cards.append(["stock", stock])
	cards.append(["network", _hud(w, a, "network")])
	cards.append(["carrier", _hud(w, a, "floor", [car])])
	cards.append(["storage", _hud(w, a, "floor", [], 2)])
	cards.append(["workshop", _hud(w, a, "floor", [], 1)])
	var mine := ["Stock", "Keep ", "From", "Ship ", "Load", "Unload", "Home:", "Upgrade", "Cancel Dig", "Fill In", "Clear Module", "Switch ", "More", "Back"]
	for pair in cards:
		var hud: Object = pair[1]
		check(hud.hotkey_clashes.is_empty(), "%s card: no key claimed twice: %s" % [pair[0], str(hud.hotkey_clashes)])
		for key in hud._hotkeys:
			var btn: Button = hud._hotkeys[key]
			var first := String(btn.text).split("\n")[0]
			if mine.any(func(p): return first.begins_with(p)):
				check(not raw.has(key), "%s card: '%s' uses %s, a raw view key" % [pair[0], first, key])
		for rec in hud._card_buttons:
			var btn: Button = rec.btn
			var first := String(btn.text).split("\n")[0]
			if rec.get("hk", "") != "" and (mine.any(func(p): return first.begins_with(p)) or first.begins_with("Keep ") or first.begins_with("Fuel ") or first.begins_with("Ore ")):
				check(not btn.text.contains("\n"), "%s card: '%s' is one line" % [pair[0], first])
		_free(hud)


## B-126: the real card grid. Every button of the slice 2 views is laid out as the game lays it out (`_fit_card` at the card
## width, the theme's own font and button margins) and each line of its text, the name and the cost line, must fit the button
## on one line (the font's width of the line <= the button's text width): a wrapped line would make the button taller than the
## card's one-line buttons and push the card into its scroll. Run at the card widths where the buttons come out narrowest.
func _wide_lines(hud: Object, card_w: float, canvas_w: float) -> Array:
	var th: Theme = hud.layer.root.theme
	var font: Font = th.get_font("font", "Button")
	if font == null:
		font = th.default_font if th.default_font != null else HudScript.UiKit.font(false)
	var margin: float = th.get_stylebox("normal", "Button").get_minimum_size().x
	hud.layer.root.size = Vector2(canvas_w, 900.0)   # _fit_card plans for the canvas it has
	hud._card_cv.size = Vector2(card_w, 200.0)
	hud._fit_card()
	var bad: Array = []
	var mine: Array = []   # the buttons the Network and Stock pages build (kind ui6a): rows, orders, shipments, carrier and upgrade buttons
	var one_line: Array = []   # the slice 2 ones ("s2"): ONE text line, and the height of one (the slice 1 rows keep their title + sub-line and test_orders13's own height check)
	for rec in hud._card_buttons:
		if String(rec.kind) == "ui6a" and not String(rec.btn.text).begins_with("Cancel Trip"):
			mine.append(rec.btn)
		if rec.get("s2", false):
			one_line.append(rec.btn)
	for c in hud._card_grid.get_children():
		if not (c is Button) or not mine.has(c):
			continue
		var btn: Button = c
		var fs := int(btn.get_theme_font_size("font_size")) if btn.has_theme_font_size_override("font_size") else 14
		var room := btn.custom_minimum_size.x - margin
		if btn.icon != null:
			room -= minf(float(btn.get_theme_constant("icon_max_width")), float(btn.icon.get_width())) + 4.0
		for line in String(btn.text).split("\n"):
			var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if wide > room:
				bad.append("'%s' is %.0f px at size %d, the button holds %.0f" % [line, wide, fs, room])
		if one_line.has(c):   # B-126: one text line, and the laid-out text is one line high
			if String(btn.text).contains("\n"):
				bad.append("'%s' has a line break" % String(btn.text).replace("\n", " | "))
			var high := font.get_multiline_string_size(String(btn.text), HORIZONTAL_ALIGNMENT_LEFT, room, fs, -1, TextServer.BREAK_WORD_BOUND).y
			if high > font.get_height(fs) + 1.0:
				bad.append("'%s' wraps: %.0f px high at size %d, one line is %.0f" % [btn.text, high, fs, font.get_height(fs)])
			if btn.get_combined_minimum_size().y > 74.0:
				bad.append("'%s' is %.0f px high, the card's one-line height is 74" % [btn.text, btn.get_combined_minimum_size().y])
	return bad


func test_every_slice_2_button_text_fits_one_line_in_the_card_grid() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	_fill(w, a, "fuel", 300)
	_fill(w, a, "salvage", 200)
	var car := _park(w, a, Freight13.CARRIER)
	var veh := _park(w, a, FIT)
	do_cmd(w, 0, {"type": "network13_keep", "building_id": b.id, "key": "fuel", "amount": 200, "source": int(a.id)})
	do_cmd(w, 0, {"type": "network13_ship", "building_id": a.id, "to_bunker": b.id, "key": "fuel", "pallets": 18})
	var views := {
		"stock": [a, "stock", [], 0], "stock (Bunker 2)": [b, "stock", [], 0], "network": [a, "network", [], 0],
		"empty carrier": [a, "floor", [car], 0], "loaded carrier": [a, "floor", [car], 0],
		"storage floor": [a, "floor", [], 2], "workshop floor": [a, "floor", [], 1]}
	var checked := 0
	var ones := 0
	for name in views:
		var v: Array = views[name]
		if name == "loaded carrier":
			car.cargo = {"goods": {}, "vehicle": veh}
			car.home13 = int(b.id)
			a.understrike_floors[0].vehicles.erase(veh)
		var hud := _hud(w, v[0], v[1], v[2], v[3])
		if name == "stock (Bunker 2)":
			hud.set_meta(Freight.META_KEY, "fuel")
			_redo(hud, v[0])
		for card_w in [575.0, 691.0, 807.0, 923.0, 1006.0]:   # _fit_card gives the narrowest buttons (112 px) just under each column count's width; 1006 is the 1600 px canvas of the screenshots
			var bad := _wide_lines(hud, card_w, 1600.0)
			checked += hud._card_buttons.filter(func(r): return String(r.kind) == "ui6a").size()
			ones += hud._card_buttons.filter(func(r): return r.get("s2", false)).size()
			check(bad.is_empty(), "%s card at %d px: every line fits one line: %s" % [name, int(card_w), str(bad)])
		_free(hud)
	check(checked > 40, "buttons were measured (%d)" % checked)
	check(ones > 20, "slice 2 buttons were measured one by one (%d)" % ones)


## B-126: the Load button names the vehicle: the longest name a carrier takes must still fit the 121 px button of a CARD_MIN_W card at the smallest card font.
func test_load_button_text_fits_for_every_vehicle_a_carrier_takes() -> void:
	var th: Theme = HudTheme.make_theme()
	var font: Font = th.get_font("font", "Button")
	var room := 121.0 - th.get_stylebox("normal", "Button").get_minimum_size().x
	for def in Content13.CARRY_FITS:
		var text := Freight.load_text(String(def))
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		check(wide <= room, "'%s' is %.0f px at size 11, the button holds %.0f" % [text, wide, room])


# ---------------------------------------------------------------- alerts
func test_alerts_owners_filter_and_one_line_per_key() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	w.factions[1].faction_def = "human_a"   # Human A against Human A: the other side must not hear side 0's events
	var plan := {"type": "Network13OrderPlan", "owner": 0, "owners": [0], "order_id": 77, "building_id": int(a.id), "text": "The surface has no fuel left."}
	check_eq(Page13.alert(w, plan, 1).size(), 0, "the other Human A side hears no plan")
	var line := Page13.alert(w, plan, 0)
	check(String(line.text).contains("The surface has no fuel left.") and String(line.text).contains("Next:") and String(line.key) == "plan:77", "plan line with Next: %s" % str(line))
	for ev in [{"type": "Network13ShipmentHeld", "owners": [0], "ship_id": 5, "reason": "Stopped: the link is blocked ahead (cave-in). Waiting."},
			{"type": "Network13ShipmentFailed", "owners": [0], "ship_id": 5, "reason": "Trip lost.", "goods_lost": {"fuel": 50}},
			{"type": "Network13CargoLooted", "owners": [0], "trip_id": 9, "looter": 1, "goods": {"fuel": 150}},
			{"type": "Network13UpgradeStarted", "owners": [0], "building_id": int(a.id), "floor_id": int(a.understrike_floors[2].id), "type_": "storage"},
			{"type": "Network13ModuleCleared", "owners": [0], "building_id": int(a.id), "floor_id": int(a.understrike_floors[2].id), "refund": {"credits": 10}},
			{"type": "Network13LinkRaided", "owners": [0], "link_id": int(s.link), "attacker": 1, "cell": 14}]:
		check_eq(Page13.alert(w, ev, 1).size(), 0, "%s: not heard by the other side" % ev.type)
		check(not Page13.alert(w, ev, 0).is_empty(), "%s: heard by its owner" % ev.type)
	var loot := Page13.alert(w, {"type": "Network13CargoLooted", "owners": [0], "trip_id": 9, "looter": 1, "goods": {"fuel": 150}}, 0)
	check(String(loot.text).contains("looted 6 pallets of fuel from a carrier"), "loot line: %s" % loot.text)
	var hud := _hud(w, a, "floor")
	hud._on_events([plan])
	hud._on_events([plan])
	check_eq(hud._alerts.size(), 1, "the same plan twice is one line")
	hud._on_events([{"type": "Network13OrderPlan", "owner": 0, "owners": [0], "order_id": 77, "building_id": int(a.id), "text": ""}])
	check_eq(hud._alerts.size(), 0, "a met order drops its plan line")
	_free(hud)


func test_a_raid_on_a_link_with_two_held_carriers_is_one_line_naming_them() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	w.factions[1].faction_def = "machine"
	var net: Dictionary = w.sys_state.network13
	for i in 2:
		net.trips[800 + i] = {"id": 800 + i, "owner": 0, "kind": "carrier", "unit_id": 900 + i, "from": int(a.id), "to": int(b.id), "route": [int(s.link)], "leg": 0,
			"portal": int(s.portals[0]), "phase": "held", "pos": 5000, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": "", "unit": {"id": 900 + i, "def": Freight13.CARRIER}}
	var hud := _hud(w, a, "floor")
	var ev := {"type": "Network13LinkRaided", "owners": [0], "link_id": int(s.link), "attacker": 1, "cell": 14}
	hud._on_events([ev])
	hud._on_events([ev])
	check_eq(hud._alerts.size(), 1, "one line for the raid, twice sent")
	var text := String(hud._alerts[0].text)
	check(text.contains("Machine forces are sabotaging %s - %s at tile 14." % [Network13.bunker_name(w, int(a.id)), Network13.bunker_name(w, int(b.id))]) \
			and text.contains("2 carriers in the link.") and text.contains("Next: send troops there, or line the link."), "raid line: %s" % text)
	check_eq(String(hud._alerts[0].key), "raid:%d" % int(s.link), "key raid:<link>")
	_free(hud)


func test_raid_alerts_from_a_real_sim_run_are_one_grouped_line_per_link() -> void:
	# B-127: the events are the ones raids13.gd emits in a small run (Human B sabotages a link with a held carrier, then loots it).
	var R = load("res://tests/test_raids13.gd").new()
	var w: SimWorld = R._world("human_b")
	var events: Array = []
	var errors: Array = []
	var held: Dictionary = R._pair(w, "storage")
	var carrier := Understrike.park_practice_vehicle(w, held.a, held.a.understrike_floors[0], "a_g13_carrier")
	var ifv := Understrike.park_practice_vehicle(w, held.a, held.a.understrike_floors[0], "ifv")
	(held.a.understrike_floors[0].vehicles as Array).erase(ifv)
	carrier.cargo = {"goods": {"fuel": 200}, "vehicle": ifv}
	check(w.submit(R._send(held.a, carrier, held.b)).ok, "the carrier is sent with fuel and a vehicle")
	R._step(w, events, errors)
	held.trip = R._run_to(w, int(R._only_trip(w).id), 100, events, errors)
	if not check(not held.trip.is_empty(), "the carrier is in the link"):
		return
	var pos0 := int(held.trip.pos)
	R._run(w, 10, events, errors)
	var speed := maxi(1, (int(R._only_trip(w).pos) - pos0) / 10)   # permille of the link a tick
	held.x = (int(R._only_trip(w).pos) + speed * (Raids13.SABOTAGE_TICKS + 20)) / 1000 + 1   # the carrier reaches the raid cell just after the first hit cuts it
	held.x = mini(held.x, R._length(w) - 2)
	w.sys_state.network13.seen = {1: {int(held.lid): w.tick}}   # the link is seen; three raiders stand beside it: the sim raids it by itself
	R._raiders(w, held.x)
	var hud: Object = _hud(w, held.a, "floor")
	var other: Object = _hud(w, held.a, "floor", [], 0, 1)   # side 1, the raider, must hear nothing
	for i in 700:   # each tick's real events reach the Hud as they are emitted, so the lines read the world of that tick
		R._step(w, events, errors)
		var now: Array = w.events.filter(func(e): return String(e.type).begins_with("Network13"))
		hud._on_events(now)
		other._on_events(now)
	var raided: Array = R._events(events, "Network13LinkRaided")
	var looted: Array = R._events(events, "Network13CargoLooted")
	check(raided.size() >= 1 and looted.size() == 1, "the run emitted a LinkRaided and one CargoLooted (%d, %d)" % [raided.size(), looted.size()])
	check_eq(int(looted[0].link_id), int(held.lid), "the real CargoLooted names the link")
	var raid_line: Array = hud._alerts.filter(func(l): return String(l.key) == "raid:%d" % int(held.lid))
	var loot_line: Array = hud._alerts.filter(func(l): return String(l.key) == "loot:%d" % int(held.lid))
	check_eq(raid_line.size(), 1, "one raid line for the link: %s" % str(hud._alerts.map(func(l): return l.text)))
	check_eq(loot_line.size(), 1, "one loot line for the link")
	var an: String = Network13.bunker_name(w, int(held.a.id))
	var bn: String = Network13.bunker_name(w, int(held.b.id))
	check(String(raid_line[0].text).contains("are sabotaging %s - %s at tile %d." % [an, bn, int(held.x)]) and String(raid_line[0].text).contains("1 carrier in the link."), "raid line names the link and the held carrier: %s" % raid_line[0].text)
	check(String(loot_line[0].text).contains("Human B looted") and String(loot_line[0].text).contains("from a carrier in %s - %s." % [an, bn]) and String(loot_line[0].text).contains("1 carrier in the link."), "loot line: %s" % loot_line[0].text)
	check_eq(other._alerts.size(), 0, "the other side hears no raid or loot line")
	# a second held carrier in the same link: the same real events now read "2 carriers"
	var net: Dictionary = w.sys_state.network13
	var second: Dictionary = (net.trips[int(held.trip.id)] as Dictionary).duplicate(true)
	second.id = 9001
	second.phase = "held"   # the first carrier has turned back by now: put a second one into the link
	second.route = [int(held.lid)]
	second.leg = 0
	second.owner = 0
	second.kind = "carrier"
	(net.trips[int(held.trip.id)] as Dictionary).phase = "held"
	net.trips[9001] = second
	var again: Dictionary = Page13.alert(w, raided[0], 0)
	check(String(again.text).contains("2 carriers in the link."), "two held carriers: %s" % again.text)
	check(String(Page13.alert(w, looted[0], 0).text).contains("2 carriers in the link."), "the loot line names two as well")
	_free(hud)
	_free(other)


# ---------------------------------------------------------------- real mouse
func test_a_real_mouse_press_on_the_stock_page_and_a_carrier_card():   # a coroutine: the driver awaits it; in the suite it returns before any await
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	# B-135: the suite's runner does not await, so everything before the first await below is what the suite really checks. A real
	# mouse needs frames, which the suite does not give: here the buttons' own pressed signal and a real key event stand in for it
	# (the real mouse press is only the driver's, RUN/evidence/s2/wp11c-mouse.log).
	var quick := _hud(w, a, "stock")
	var row: Button = _starts(quick, "Fuel ").btn
	check(row != null and not row.disabled, "the Fuel row is an enabled button")
	row.pressed.emit()
	check_eq(String(quick.get_meta(Freight.META_KEY, "")), "fuel", "the Fuel row's pressed signal picks fuel")
	_free(quick)
	var car0 := _park(w, a, Freight13.CARRIER)
	_park(w, a, FIT)
	var h0 := _hud(w, a, "floor", [car0])
	var load0 := _starts(h0, "Load ")
	check(not load0.is_empty() and String(load0.get("hk", "")) != "", "the Load button carries a hotkey: %s" % str(load0.get("hk", "")))
	check(h0._hotkeys.has("SHIFT+L") and h0._hotkeys["SHIFT+L"] == load0.btn, "the SHIFT+L binding is the Load button")
	var mv0: Node = h0.get_meta("stub_mv")
	load0.btn.pressed.emit()
	check(not mv0.issued.is_empty() and String(mv0.issued.back().type) == "network13_load_vehicle", "the Load button's pressed signal issues the load order: %s" % str(mv0.issued))
	mv0.issued.clear()
	_press(h0, a, KEY_L, true)
	check(not mv0.issued.is_empty() and String(mv0.issued.back().type) == "network13_load_vehicle", "a real SHIFT+L key event issues the same order: %s" % str(mv0.issued))
	_free(h0)
	if _root() == null:
		return   # no scene tree (the suite's runner): the real mouse is the driver's, RUN/tmp/s2-wp11a, which has frames
	var s2 := _scene()   # a fresh world: the bays of the first one are full of the vehicles parked above
	w = s2.w
	a = s2.bunkers[0]
	var hud := _hud(w, a, "stock")
	await _settle(hud, "Fuel ")
	var fuel: Button = _starts(hud, "Fuel ").btn
	var mouse = await _click(hud, fuel)
	check(mouse, "a real mouse press on the Fuel row picked it (meta %s)" % str(hud.get_meta(Freight.META_KEY, "")))
	check_eq(String(hud.get_meta(Freight.META_KEY, "")), "fuel", "the pick is fuel")
	_free(hud)
	var car := _park(w, a, Freight13.CARRIER)
	_park(w, a, FIT)
	var h2 := _hud(w, a, "floor", [car])
	await _settle(h2, "Load ")
	var load: Button = _starts(h2, "Load ").btn
	await _click(h2, load)
	var mv: Node = h2.get_meta("stub_mv")
	check(not mv.issued.is_empty() and String(mv.issued.back().type) == "network13_load_vehicle", "a real mouse press on Load issues the load order: %s" % str(mv.issued))
	_free(h2)


## Waits until the button starting `prefix` has stayed the same for 10 frames. The hud's own _process rebuilds the card on the first frame whose
## signature differs, a frame count that varies, and the rebuild frees the buttons: the one looked up next is the one a mouse will meet (B-140).
func _settle(hud: Object, prefix: String) -> void:
	var last: Object = null
	var same := 0
	for i in 120:
		await _root().get_tree().process_frame
		var b: Object = _starts(hud, prefix).get("btn", null)
		same = same + 1 if b != null and b == last else 0
		last = b
		if same >= 10:
			return


## Press and release the left button on `btn` through the root viewport; true when the button's pressed signal ran.
func _click(hud: Object, btn: Button) -> bool:   # a coroutine: it lets a frame pass after each event
	var fired := [false]
	btn.pressed.connect(func(): fired[0] = true)
	var root: Window = _root()
	await root.get_tree().process_frame   # the card grid sorts its buttons on this frame
	var at: Vector2 = btn.get_global_transform_with_canvas() * (btn.size / 2.0)   # viewport pixels: the layer scales the HUD
	var hover := InputEventMouseMotion.new()   # the viewport only presses what the mouse was first moved over
	hover.position = at
	hover.global_position = at
	root.push_input(hover, true)
	await root.get_tree().process_frame
	for pressed in [true, false]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = pressed
		m.position = at
		m.global_position = at
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(m, true)
		await root.get_tree().process_frame
	return fired[0]
