extends "res://tests/test_base.gd"
## G13 slice 2 fix round 9 (B-227, B-228, B-230, B-231): J from the Stock page, the Stock header and the U key, one state on a full floor,
## and the tooltips of the G12 floor-card buttons. The helpers of test_orders13s2 build the world and the real Hud.

const Orders = preload("res://tests/test_orders13s2.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const FloorCard = preload("res://presentation/hud/floor_card13.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")


func test_b227_j_opens_the_network_page_from_the_stock_page() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var hud: Object = o._hud(s.w, a, "stock")
	var rec: Dictionary = o._find(hud, "Network")
	check(not rec.is_empty(), "the Stock page has a Network button: %s" % str(o._titles(hud)))
	check(hud._hotkeys.has("J"), "J is registered on the Stock page")
	check(hud.hotkey_clashes.is_empty(), "no key clash: %s" % str(hud.hotkey_clashes))
	o._press(hud, a, KEY_J)
	check_eq(String(hud.bunker.page), "network", "J from the Stock page shows the Network page")
	o._free(hud)


func test_b228_the_header_names_the_rows_shown_and_u_says_why() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var hud: Object = o._hud(s.w, a, "stock")
	var rows := Freight.rows(s.w, a).size()
	var last: String = Freight.ROW_KEYS[rows - 1]
	var title := String(hud._card_title.text)
	check(title.contains("(Q to %s)" % last), "the header ends at the last row shown (%d rows, %s): %s" % [rows, last, title])
	if rows < 7:
		check(not title.contains("Q to U"), "no U in the header without a Food row: %s" % title)
		hud._alerts.clear()
		hud._hint.hide()
		hud._hint.text = ""
		hud._unhandled_input(o._key(KEY_U))   # before the redo: a rebuild clears the hint
		var said: Array = hud._alerts.map(func(x): return String(x.text)).filter(func(t): return t.contains("no Food row"))
		check(said.size() >= 1 or String(hud._hint.text).contains("no Food row"), "U with no Food row says why: %s | %s" % [str(hud._alerts.size()), hud._hint.text])
	o._free(hud)


func _full(o, s: Dictionary, index: int, type: String) -> Dictionary:
	var a: Dictionary = s.bunkers[0]
	var floor: Dictionary = a.understrike_floors[index]
	floor.room.full13 = type
	return floor


func test_b230_a_full_floor_never_contradicts_itself() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var shop := _full(o, s, 1, "workshop")
	shop.room.off13 = true   # Switch Off
	var status := BunkerHud.status_line(w, a, shop)
	var lines := " | ".join(FloorCard.floor_lines(w, a, shop))
	check(not status.contains("Online"), "a switched-off workshop is not Online: %s" % status)
	check(status.to_lower().contains("off") and lines.contains("shut down"), "both lines say it is off: %s / %s" % [status, lines])
	var store := _full(o, s, 2, "storage")
	store.room.enabled = false   # the G12 module flag alone: on a full floor it counts as off (B-232 ruling)
	status = BunkerHud.status_line(w, a, store)
	lines = " | ".join(FloorCard.floor_lines(w, a, store))
	check(status == "Switched off" and lines.contains("shut down") and not lines.contains("running"), "B-232 ruling: a full storage with enabled=false is switched off in both lines: %s / %s" % [status, lines])
	var hud: Object = o._hud(w, a, "floor", [], 2)
	var found := false
	for rec in hud._card_buttons:
		if is_instance_valid(rec.btn) and (String(rec.btn.text).begins_with("Disable ") or String(rec.btn.text).begins_with("Enable ")):
			found = true
			check(not rec.btn.visible, "the G12 Disable button is hidden on a full floor: Switch Off is its one control")
	check(found, "the Disable record exists (test would otherwise pass for nothing): %s" % str(o._titles(hud).map(func(t): return t.left(22)).filter(func(t): return not t.begins_with("Storage Ready"))))
	o._free(hud)


func _tips(o, hud: Object, titles: Array) -> void:
	for title in titles:
		var rec: Dictionary = o._starts(hud, title)
		if check(not rec.is_empty(), "%s is on the card: %s" % [title, str(o._titles(hud))]):
			check(String(rec.btn.tooltip_text).strip_edges() != "", "%s has a tooltip" % title)


func test_b231_the_g12_floor_buttons_have_tooltips() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var tank: Dictionary = o._park(w, a, Freight13.CARRIER)
	var hud: Object = o._hud(w, a, "floor", [tank])
	check(o._starts(hud, "Attack Move").is_empty(), "a carrier has no weapon: no Attack Move on its card")
	_tips(o, hud, ["Dig Plans", "Surface", "Stop", "Hold"])
	o._free(hud)
	var armed: Dictionary = o._park(w, a, "a_old_tank")
	check(SimWorld.UnderstrikeFloor11.armed(armed), "the second vehicle has a gun")
	hud = o._hud(w, a, "floor", [armed])
	_tips(o, hud, ["Dig Plans", "Surface", "Attack Move", "Stop", "Hold"])
	o._free(hud)
