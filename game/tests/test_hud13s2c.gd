extends "res://tests/test_base.gd"
## G13 slice 2 fix round 11 (B-234, B-232 reach): every greyed button of the Stock and Freight pages says why in its tooltip, and a full floor with
## the G12 flag `enabled = false` counts as switched off wherever the HUD and the room loop read it. Helpers of test_orders13s2 build the real Hud.

const Orders = preload("res://tests/test_orders13s2.gd")
const Freight = preload("res://presentation/hud/freight_page13.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")


## The slice 2 buttons (freight_page13: record s2) that are greyed and show no "Unavailable: <reason>" in their tooltip.
func _mute(hud: Object) -> Array:
	var out: Array = []
	for rec in hud._card_buttons:
		if is_instance_valid(rec.btn) and rec.btn.visible and bool(rec.get("s2", false)) and rec.btn.disabled \
				and not String(rec.btn.tooltip_text).contains("Unavailable: "):
			out.append(String(rec.btn.text).replace("\n", " | "))
	return out


func test_b234_a_greyed_ship_button_says_why_in_its_tooltip() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	o._fill(w, a, "fuel", 150)
	o._park(w, a, Freight13.CARRIER)
	var hud: Object = o._hud(w, a, "stock")
	hud.set_meta(Freight.META_KEY, "fuel")
	o._redo(hud, a)
	check(not o._find(hud, "Ship 1 Load").btn.disabled, "with room at the far end the button is live")
	var room := Stock13.capacity(w, b, "fuel") - Stock13.stock_of(w, b, "fuel")
	o._fill(w, b, "fuel", room)
	o._redo(hud, a)
	var rec: Dictionary = o._find(hud, "Ship 1 Load")
	var why := String(w.preview_command(rec.cmd))
	check_eq(why, "%s has no room for fuel." % SimWorld.Network13.bunker_name(w, int(b.id)), "the validator's (and the press's) words")
	check(rec.btn.disabled, "greyed while the far Storage is full")
	check(rec.btn.tooltip_text.contains("Unavailable: " + why), "the tooltip gives that reason: %s" % rec.btn.tooltip_text)
	check_eq(_mute(hud), [], "no other greyed Stock button is mute")
	o._free(hud)


func test_b234_no_greyed_button_on_the_stock_or_floor_pages_is_mute() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var seen := 0
	for round in 2:
		for page in ["stock", "floor"]:
			for picked_key in ["", "fuel"]:
				var hud: Object = o._hud(w, a, page, [], 2 if page == "floor" else 0)
				if picked_key != "":
					hud.set_meta(Freight.META_KEY, picked_key)
					o._redo(hud, a)
				check_eq(_mute(hud), [], "no mute greyed button: %s key '%s' round %d" % [page, picked_key, round])
				for rec in hud._card_buttons:
					if bool(rec.get("s2", false)) and rec.btn.disabled:
						seen += 1
				o._free(hud)
		var tank: Dictionary = o._park(w, a, Freight13.CARRIER)   # round 2 has a carrier to pick
		if tank.is_empty():
			break
		var hud2: Object = o._hud(w, a, "floor", [tank])
		check_eq(_mute(hud2), [], "no mute greyed button with a carrier picked")
		o._free(hud2)
	check(seen > 0, "the walk met greyed buttons (else it proves nothing): %d" % seen)


func _full_storage(o, s: Dictionary) -> Dictionary:
	var floor: Dictionary = s.bunkers[0].understrike_floors[2]
	floor.room.full13 = "storage"
	return floor


func test_b232_reach_shut13_status_and_switch_button_follow_floor_off() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var small: Dictionary = a.understrike_floors[1]   # the small workshop
	small.room.enabled = false
	check(not Understrike11._shut13(small.room), "G12: a small room with enabled=false is not shut by _shut13 (it never was)")
	check_eq(BunkerHud.status_line(w, a, small), "Disabled", "a small disabled room still says Disabled (G12 words)")
	small.room.erase("enabled")
	small.room.off13 = true
	check(Understrike11._shut13(small.room), "a small room with off13 is shut")
	small.room.erase("off13")
	var full := _full_storage(o, s)
	check(not Understrike11._shut13(full.room), "a running full floor is not shut")
	full.room.enabled = false
	check(Understrike11._shut13(full.room), "B-232: a full floor with enabled=false is shut (no repair, no build time, not the workshop)")
	check_eq(BunkerHud.status_line(w, a, full), "Switched off", "B-232: the status line says Switched off")
	var hud: Object = o._hud(w, a, "floor", [], 2)
	var on_rec: Dictionary = o._find(hud, "Switch On")
	check(not on_rec.is_empty() and on_rec.cmd.on == true, "B-232: the card offers Switch On: %s" % str(o._titles(hud).map(func(t): return t.left(20))))
	check(o._find(hud, "Switch Off").is_empty(), "and not Switch Off")
	o._free(hud)
	full.room.erase("enabled")
	hud = o._hud(w, a, "floor", [], 2)
	check(not o._find(hud, "Switch Off").is_empty() and o._find(hud, "Switch On").is_empty(), "running again: Switch Off only")
	o._free(hud)


func test_b232_reach_a_disabled_full_workshop_does_not_repair() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var shop: Dictionary = a.understrike_floors[1]
	shop.room.full13 = "workshop"
	var tank: Dictionary = o._park(w, a, Freight13.CARRIER, 1)
	tank.hp = float(tank.max_hp) * 0.5
	shop.room.enabled = false
	var before := float(tank.hp)
	for i in 120:
		w.step()
	check(float(tank.hp) <= before + 0.001, "B-232: a full workshop with enabled=false repairs nothing (%.2f -> %.2f)" % [before, float(tank.hp)])
	shop.room.erase("enabled")
	for i in 120:
		w.step()
	check(float(tank.hp) > before, "and repairs once enabled again (%.2f)" % float(tank.hp))


# ---------------------------------------------------------------- B-244 / B-245 (fix round 17)
const Stack = preload("res://presentation/hud/bunker_stack.gd")


func test_b244_a_held_trip_shows_its_reason_on_the_network_row() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var net: Dictionary = w.sys_state.network13
	var why := "Waiting: a parked MB-10 Leviathan covers the lift landing."
	net.trips[800] = {"id": 800, "owner": 0, "kind": "carrier", "unit_id": 900, "from": int(a.id), "to": int(b.id), "route": [int(s.link)], "leg": 0,
		"portal": int(s.portals[0]), "phase": "held", "pos": 5000, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": why, "unit": {"id": 900, "def": Freight13.CARRIER}}
	var hud: Object = o._hud(w, a, "network")
	var rec: Dictionary = o._find(hud, "Cancel Trip")
	check(not rec.is_empty(), "the trip row is on the Network page")
	# B-250 (orch ruling): the row keeps the blocker's name and what it blocks in two short lines; the whole sentence is in the tooltip
	check(String(rec.btn.text).contains("MB-10 Leviathan") and String(rec.btn.text).contains("lift landing"), "B-244: the held trip's blocker and what it blocks are on the row: %s" % String(rec.btn.text).replace("\n", " | "))
	check(String(rec.btn.tooltip_text).contains(why), "B-244: the whole reason is in the row's tooltip: %s" % String(rec.btn.tooltip_text))
	net.trips[800].reason = ""
	o._redo(hud, a)
	rec = o._find(hud, "Cancel Trip")
	# B-266: since B-250 the row never prints "Waiting" for a blocker reason, so check what would be left behind: an extra line, the blocker's name, what it blocked
	var txt := String(rec.btn.text)
	check_eq(txt.split("\n").size(), 2, "no reason, no extra line: title and trip words only: %s" % txt.replace("\n", " | "))
	check(not txt.contains("MB-10 Leviathan") and not txt.contains("lift landing") and not txt.contains("Waiting"), "and no stale blocker words: %s" % txt.replace("\n", " | "))
	check(String(rec.btn.tooltip_text).contains(why) == false, "and the old reason is gone from the tooltip too: %s" % String(rec.btn.tooltip_text))
	o._free(hud)


func test_b245_the_stack_bay_count_and_the_move_refusal_agree() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var hall: Dictionary = a.understrike_floors[0]
	check_eq(Stack.bays_text(hall), "0/2 bays", "an empty hall: 0 of 2")
	var levi: Dictionary = o._park(w, a, "a_mb_leviathan", 0)
	var ifv: Dictionary = o._park(w, a, "ifv", 1)
	check_eq(Stack.bays_text(hall), "2/2 bays", "B-245: one Leviathan takes two bays, the stack says 2/2 (not 1/2): %s" % Stack.bays_text(hall))
	var cmd := {"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(ifv.id)], "order": "move",
		"floor_id": int(hall.id), "target_x": 9.5, "target_y": 0.3}
	check_eq(w.preview_command(cmd), "B1 has 0 free vehicle bays.", "a full hall refuses the move, and the stack shows it full")
	(hall.vehicles as Array).erase(levi)
	check_eq(Stack.bays_text(hall), "0/2 bays", "Leviathan gone: 0/2")
	check_eq(w.preview_command(cmd), "", "and the move is accepted")
	hall.net13_reserved = {5: 1}
	check_eq(Stack.bays_text(hall), "1/2 bays", "a bay held for an arriving vehicle counts as taken")
