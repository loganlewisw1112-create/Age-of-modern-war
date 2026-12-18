extends "res://tests/test_base.gd"
## G13 slice 2 LOG-01c: located stock (s2-contracts D1-D5, D7 id check and routing, D11 hooks). Stock13 is a part of the
## side ledger, never a second ledger: invariant L (Stock13.check) holds every tick.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const Food12 = preload("res://sim/systems/food12.gd")

const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const NEW_TYPES := ["network13_keep", "network13_ship", "network13_load_vehicle", "network13_unload_vehicle", "network13_set_home",
	"network13_upgrade_floor", "network13_cancel_upgrade", "network13_clear_module", "network13_fill_work", "network13_floor_switch"]


## A built entrance for side fid near its HQ, three floors (practice layout), or {}.
func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
				Understrike.setup_practice(w, e)
				return e
	return {}


## A finished small Storage on the entrance's third floor (B3).
func _storage(w: SimWorld, entrance: Dictionary, index := 2) -> Dictionary:
	var floor: Dictionary = entrance.understrike_floors[index]
	floor.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	return floor


func _bunker(w: SimWorld, entrance: Dictionary) -> Dictionary:
	return w.sys_state.network13.bunkers[int(entrance.id)]


func _stock(w: SimWorld, entrance: Dictionary, key: String) -> int:
	return int(_bunker(w, entrance).get("stock", {}).get(key, 0))


func _ore(w: SimWorld, fid: int) -> int:
	return int(w.factions[fid].stock.get("ore", 0))


func _on_world(extra := {}) -> SimWorld:
	return make_world({"network13": true}.merged(extra, true))


func _keys(v, path: String, names: Array, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			if names.has(str(k)):
				out.append("%s.%s" % [path, k])
			_keys(v[k], "%s.%s" % [path, k], names, out)
	elif v is Array:
		for x in v:
			_keys(x, path + "[]", names, out)


# ---------------------------------------------------------------- switch, keys (c1, c5, c7, c8)
func test_off_has_no_stock_key_anywhere() -> void:
	var w := make_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	w.run_ticks(600)
	check(not w.sys_state.has("network13"), "no network13 state with G13 off")
	var found: Array = []
	_keys(w.entities, "entities", ["stock13", "held", "held_by", "full13", "up13", "off13", "queue13", "cage13"], found)
	check_eq(found, [], "no slice 2 key on any entity, floor or room")
	check_eq(Stock13.capacity(w, e, "ore"), 0, "no located capacity with G13 off")


func test_keys_are_ledger_minus_credits() -> void:
	var want: Array = SimWorld.LEDGER_KEYS.duplicate()
	want.erase("credits")
	want.append("food")
	check_eq(Stock13.KEYS, want, "KEYS = LEDGER_KEYS minus credits, plus food")
	check_eq(SimWorld.LEDGER_KEYS, ["credits", "salvage", "ore", "fuel", "ammo", "rare_metals", "timber"], "no new ledger key")


func test_food_key_only_when_food_is_on() -> void:
	var w := _on_world()
	check(not Stock13.keys_of(w, 0).has("food"), "no food key with land use off")
	var land := _on_world({"land": true})
	check(Stock13.keys_of(land, 0).has("food"), "food with land use on")
	land.factions[1].faction_def = "machine"
	check(not Stock13.keys_of(land, 1).has("food"), "the Machine has no food")


func test_practice13_s2_config() -> void:
	var c := SimWorld.default_config()
	check_eq(SimWorld.validate_config(c.merged({"practice13_s2": 1}, true)), "practice13_s2 must be true or false.", "bool")
	check_eq(SimWorld.validate_config(c.merged({"network13": true, "practice13_s2": true}, true)), "practice13_s2 needs practice13.",
		"needs practice13")
	check_eq(SimWorld.validate_config(c.merged({"network13": true, "practice13": true, "practice13_s2": true}, true)), "", "valid")


# ---------------------------------------------------------------- capacity, put, take (c2)
func test_capacity_none_and_small() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	check_eq(Stock13.capacity(w, e, "ore"), 0, "no Storage: no capacity")
	var floor := _storage(w, e)
	check_eq(Stock13.capacity(w, e, "ore"), Stock13.CAP_SMALL, "one small Storage")
	floor.room.remaining_ticks = 10
	check_eq(Stock13.capacity(w, e, "ore"), 0, "an unfinished Storage holds nothing")
	floor.room.remaining_ticks = 0
	floor.room.up13 = {"type": "storage", "phase": "fit", "ticks": 10, "total": 20}
	check_eq(Stock13.capacity(w, e, "ore"), 0, "a Storage being fitted out takes nothing new")
	floor.room.erase("up13")
	_storage(w, e, 1)
	check_eq(Stock13.capacity(w, e, "salvage"), 2 * Stock13.CAP_SMALL, "two small Storages")


func test_put_over_capacity_returns_the_fit() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	w.factions[0].stock.ore = 1000
	check_eq(Stock13.put(w, e, "ore", 500), Stock13.CAP_SMALL, "put stops at capacity")
	check_eq(_stock(w, e, "ore"), Stock13.CAP_SMALL, "stock at capacity")
	check_eq(Stock13.put(w, e, "ore", 5), 0, "nothing more fits")
	check_eq(Stock13.take(w, e, "ore", 100), 100, "take returns what it took")
	w.factions[0].stock.ore = Stock13.CAP_SMALL - 100 + 30   # surface pool 30
	check_eq(Stock13.put(w, e, "ore", 100), 30, "put never takes more than the surface pool")
	check_eq(_ore(w, 0), Stock13.CAP_SMALL - 70, "put and take never touch the ledger")
	check_eq(Stock13.put(w, e, "ore", -5), 0, "a negative put does nothing")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


# ---------------------------------------------------------------- reconcile (c3, Q4)
func test_reconcile_takes_from_the_largest_then_lowest_id() -> void:
	var w := _on_world()
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if not check(not a.is_empty() and not b.is_empty(), "two bunker sites"):
		return
	var lo: Dictionary = a if int(a.id) < int(b.id) else b
	var hi: Dictionary = b if int(a.id) < int(b.id) else a
	_storage(w, lo)
	_storage(w, hi)
	w.factions[0].stock.ore = 600
	Stock13.put(w, lo, "ore", 300)
	Stock13.put(w, hi, "ore", 300)
	w.spend(0, {"ore": 100}, "test_surface")   # a surface spend with the surface pool empty: goods go up the lift
	w.step()
	check_eq([_stock(w, lo, "ore"), _stock(w, hi, "ore")], [200, 300], "a tie: the lowest entrance id gives")
	var drawn: Array = w.events.filter(func(ev): return ev.type == "Network13StockDrawn")
	check_eq(drawn.size(), 1, "one StockDrawn")
	if drawn.size() == 1:
		check_eq([int(drawn[0].amount), String(drawn[0].key), int(drawn[0].building_id)], [100, "ore", int(lo.id)], "its fields")
		check_eq(drawn[0].get("owners", []), [0], "owners for the alert filter")
	w.spend(0, {"ore": 150}, "test_surface")
	w.step()
	check_eq([_stock(w, lo, "ore"), _stock(w, hi, "ore")], [200, 150], "the largest holder gives first")
	w.step()
	check_eq(w.events.filter(func(ev): return ev.type == "Network13StockDrawn").size(), 0, "no event without a change")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


# ---------------------------------------------------------------- spend_at (c6, D5)
func test_spend_at_local_first_then_surface_and_shut_text() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	w.factions[0].stock.ore = 300
	Stock13.put(w, e, "ore", 100)
	var credits := int(w.factions[0].credits)
	check_eq(Stock13.can_spend_at(w, e, {"ore": 150, "credits": 20}), "", "local 100 + surface 200 covers 150")
	check(Stock13.spend_at(w, e, {"ore": 150, "credits": 20}, "test"), "spend_at pays")
	check_eq([_stock(w, e, "ore"), _ore(w, 0)], [0, 150], "local stock first, then the surface pool")
	check_eq(int(w.factions[0].credits), credits - 20, "credits from the side-wide ledger")
	Stock13.put(w, e, "ore", 50)
	var b1: Dictionary = e.understrike_floors[0]
	b1.occupied_by = 1   # B1 held: the entrance is shut
	check(not Stock13.entrance_open(w, e), "the entrance is shut")
	var name := Network13.bunker_name(w, int(e.id))
	check_eq(Stock13.can_spend_at(w, e, {"ore": 80}), "Not enough ore in %s (50 here; the entrance is shut)." % name, "shut text")
	var before := str(w.sys_state.network13) + str(w.factions[0].stock)
	check(not Stock13.spend_at(w, e, {"ore": 80}, "test"), "refused")
	check_eq(str(w.sys_state.network13) + str(w.factions[0].stock), before, "a refused spend changes nothing")
	check(Stock13.spend_at(w, e, {"ore": 40, "credits": 10}, "test"), "local stock still pays while shut")
	check_eq([_stock(w, e, "ore"), _ore(w, 0)], [10, 110], "local only")
	b1.erase("occupied_by")
	w.factions[0].credits = 5
	check_eq(Stock13.can_spend_at(w, e, {"credits": 10}), w.can_afford(0, {"credits": 10}), "G12 text for credits")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_spend_at_never_uses_another_bunkers_stock() -> void:
	var w := _on_world()
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if not check(not a.is_empty() and not b.is_empty(), "two bunker sites"):
		return
	_storage(w, b)
	w.factions[0].stock.ore = 100
	Stock13.put(w, b, "ore", 100)
	var err := Stock13.can_spend_at(w, a, {"ore": 10})
	check(err.begins_with("Not enough ore in %s" % Network13.bunker_name(w, int(a.id))), "stock in another bunker is not here: %s" % err)
	check(not Stock13.spend_at(w, a, {"ore": 10}, "test"), "refused")


# ---------------------------------------------------------------- intake (Q5)
func test_intake_moves_ten_per_twenty_ticks_only_with_an_order_and_open_entrance() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	w.factions[0].stock.ore = 1000
	w.run_ticks(100)
	check_eq(_stock(w, e, "ore"), 0, "no order: nothing moves")
	var net: Dictionary = w.sys_state.network13
	net.orders = {77: {"id": 77, "owner": 0, "bunker": int(e.id), "key": "ore", "amount": 50, "source": "surface", "plan": ""}}
	w.run_ticks(20)
	check_eq(_stock(w, e, "ore"), Stock13.INTAKE_STEP, "one step in 20 ticks")
	w.run_ticks(20)
	check_eq(_stock(w, e, "ore"), 2 * Stock13.INTAKE_STEP, "two steps in 40 ticks")
	e.understrike_floors[0].occupied_by = 1
	w.run_ticks(40)
	check_eq(_stock(w, e, "ore"), 2 * Stock13.INTAKE_STEP, "a shut entrance takes nothing in")
	e.understrike_floors[0].erase("occupied_by")
	e.understrike_floors[0].erase("repair_ticks")
	w.run_ticks(200)
	check_eq(_stock(w, e, "ore"), 50, "fills to the order's amount and stops")
	check_eq(_ore(w, 0), 1000, "intake never touches the ledger")


func test_intake_step_export() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	w.factions[0].stock.ore = 1000
	var due := 0
	while (w.tick + int(e.id)) % Stock13.INTAKE_TICKS != 0:
		check_eq(Stock13.intake_step(w, e, "ore", 50), 0, "not due at tick %d" % w.tick)
		w.step()
		due += 1
	check_eq(Stock13.intake_step(w, e, "ore", 4), 4, "limit caps the step")
	check_eq(Stock13.intake_step(w, e, "ore", 0), 0, "limit 0 moves nothing")


# ---------------------------------------------------------------- capture, retake, destroy (Q16)
func test_capture_holds_retake_returns_destroy_loses() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	w.factions[0].stock.ore = 500
	Stock13.put(w, e, "ore", 120)
	e.owner = 1
	w.run_ticks(Network13.OWNER_SYNC_TICKS)
	var rec := _bunker(w, e)
	check_eq(rec.get("stock", {}), {}, "a captured bunker keeps no spendable stock")
	check_eq([rec.get("held", {}), int(rec.get("held_by", -1))], [{"ore": 120}, 0], "frozen as held for the old owner")
	check_eq([_ore(w, 0), _ore(w, 1)], [500, int(w.factions[1].stock.get("ore", 0))], "nothing moved by the capture")
	check_eq(Stock13.surface_pool(w, 0, "ore"), 380, "held is not in the surface pool")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L while held")
	e.owner = 0
	w.run_ticks(Network13.OWNER_SYNC_TICKS)
	check_eq([_stock(w, e, "ore"), rec.has("held")], [120, false], "retaken: back in stock")
	e.owner = 1
	w.run_ticks(Network13.OWNER_SYNC_TICKS)
	Understrike.on_entrance_destroyed(w, e, 1)
	check_eq(_ore(w, 0), 380, "destroyed: the held stock leaves the ledger")
	var lost: Array = w.events.filter(func(ev): return ev.type == "Network13StockLost")
	check_eq(lost.size(), 1, "one StockLost")
	if lost.size() == 1:
		check_eq([String(lost[0].key), int(lost[0].amount), int(lost[0].owner)], ["ore", 120, 0], "its fields")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L after the loss")


# ---------------------------------------------------------------- loot (Q15, decision 16)
func _loot_world(raider: String, land := false) -> Array:
	var w := _on_world({"land": land})
	var e := _entrance(w, 0)
	if e.is_empty():
		return []
	var floor := _storage(w, e)
	w.factions[1].faction_def = raider
	w.factions[0].stock.salvage = 100
	w.factions[0].stock.ore = 100
	w.factions[1].stock.salvage = 0
	w.factions[1].stock.ore = 0
	Stock13.put(w, e, "salvage", 10)
	Stock13.put(w, e, "ore", 30)
	floor.occupied_by = 1
	return [w, e, floor]


func test_loot_human_b_gains() -> void:
	var r := _loot_world("human_b")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	Stock13.loot(w, r[1], r[2])
	check_eq([int(w.factions[1].stock.salvage), int(w.factions[1].stock.ore)], [Stock13.LOOT_CAP, 30], "salvage at the G12 cap, ore held here")
	check_eq([int(w.factions[0].stock.salvage), _ore(w, 0)], [100 - Stock13.LOOT_CAP, 70], "the owner loses the same")
	check_eq([_stock(w, r[1], "salvage"), _stock(w, r[1], "ore")], [0, 0], "the store is emptied")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_loot_machine_destroys() -> void:
	var r := _loot_world("machine")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	Stock13.loot(w, r[1], r[2])
	check_eq([int(w.factions[1].stock.salvage), int(w.factions[1].stock.ore)], [0, 0], "the Machine never loots")
	check_eq([int(w.factions[0].stock.salvage), _ore(w, 0)], [100 - Stock13.LOOT_CAP, 70], "it destroys")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


func test_loot_locked_floor_not_looted() -> void:
	var r := _loot_world("human_b")
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	r[2].lockdown = true
	Stock13.loot(w, r[1], r[2])
	check_eq([int(w.factions[1].stock.salvage), int(w.factions[0].stock.salvage), _stock(w, r[1], "ore")], [0, 100, 30], "sealed store")


func test_loot_food_to_the_machine_is_destroyed() -> void:
	var r := _loot_world("machine", true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var food := Food12.stock(w, 0)
	var theirs := Food12.stock(w, 1)
	check(food >= 50, "side 0 has food")
	Stock13.put(w, r[1], "food", 50)
	Stock13.loot(w, r[1], r[2])
	check_eq(Food12.stock(w, 0), food - Stock13.LOOT_CAP, "food destroyed at the cap")
	check_eq(_stock(w, r[1], "food"), 10, "the rest stays")
	check_eq(Food12.stock(w, 1), theirs, "the Machine gains no food")
	check_eq(Stock13.check(w), [] as Array[String], "invariant L")


# ---------------------------------------------------------------- floor dug salvage hook
func test_floor_dug_salvage_goes_to_ledger_and_store() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var salvage := int(w.factions[0].stock.get("salvage", 0))
	FullFloor13.on_floor_dug(w, e, 4)
	check_eq(int(w.factions[0].stock.get("salvage", 0)), salvage, "no Storage online: no recovery (G12 rule)")
	_storage(w, e)
	FullFloor13.on_floor_dug(w, e, 4)
	check_eq(int(w.factions[0].stock.salvage), salvage + Stock13.SALVAGE_PER_DEPTH * 4, "G12 amount to the ledger")
	check_eq(_stock(w, e, "salvage"), Stock13.SALVAGE_PER_DEPTH * 4, "and it is in this bunker's Storage")


# ---------------------------------------------------------------- invariant L, long run
func test_invariant_every_tick_of_2000() -> void:
	var w := _on_world()
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if not check(not a.is_empty() and not b.is_empty(), "two bunker sites"):
		return
	_storage(w, a)
	_storage(w, b)
	w.factions[0].stock.ore = 900
	w.factions[0].stock.salvage = 900
	w.sys_state.network13.orders = {
		90: {"id": 90, "owner": 0, "bunker": int(a.id), "key": "ore", "amount": 300, "source": "surface", "plan": ""},
		91: {"id": 91, "owner": 0, "bunker": int(b.id), "key": "salvage", "amount": 250, "source": "surface", "plan": ""}}
	var bad := 0
	for t in 2000:
		if t % 97 == 0:
			w.spend(0, {"ore": mini(60, _ore(w, 0))}, "test_surface")
		if t == 900:
			Stock13.spend_at(w, a, {"ore": 50}, "test")
		w.step()
		var errs := Stock13.check(w) + Network13.count_check(w)
		if not errs.is_empty() and bad < 3:
			bad += 1
			check(false, "tick %d: %s" % [w.tick, str(errs)])
	check_eq(bad, 0, "invariant L and count_check every tick")
	check(_stock(w, b, "salvage") == 250, "the salvage order filled")


# ---------------------------------------------------------------- commands (D7)
func test_malformed_id_field_is_refused_and_changes_nothing() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	for type in NEW_TYPES:
		for field in ["carrier_id", "floor_id", "work_id", "order_id", "to_bunker", "vehicle_id"]:
			var cmd := {"type": type, "issuer": 0, "building_id": int(e.id), field: "7"}
			check_eq(Network13.validate_command(w, cmd), "This order is not valid.", "%s %s" % [type, field])
			var before := str(w.sys_state.network13)
			var r := w.submit(cmd)
			w.step()
			check(not r.ok or rejected_reason(w.events) != "", "%s %s refused" % [type, field])
			check_eq(str(w.sys_state.network13), before, "%s %s: no state change" % [type, field])


func test_new_commands_are_routed() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	for type in NEW_TYPES:
		check(SimWorld.COMMANDS.get(type) == Network13, "%s handled by Network13" % type)
		var err := Network13.validate_command(w, {"type": type, "issuer": 0, "building_id": int(e.id)})
		# A40 (ORCH): the stubs were filled by WP8a/8b/9a; routed = an order-specific refusal (their own tests check the exact texts).
		check(err != "" and err != "Unknown network order.", "%s is routed to its system: %s" % [type, err])


# ---------------------------------------------------------------- adopt (D1, c9)
func test_adopt_registers_human_a_bunkers_in_id_order_only() -> void:
	if not check(FileAccess.file_exists(FIXTURE), "the G12 fixture"):
		return
	var w: SimWorld = SaveSystem.load(FIXTURE)
	check(not Network13.on(w), "a G12 save stays G12 without the option")
	var want: Array = []
	for id in w.entities:
		var ent: Dictionary = w.entities[id]
		if String(ent.get("def", "")) == Understrike.ENTRANCE and not (ent.get("understrike_floors", []) as Array).is_empty() \
				and String(w.factions[int(ent.owner)].faction_def) == "human_a":
			want.append(int(id))
	want.sort()
	var ledger := str(w.factions[0].stock) + str(w.factions[1].stock)
	Network13.adopt(w)
	check(Network13.on(w) and bool(w.cfg.network13), "adopted: G13 on")
	var net: Dictionary = w.sys_state.network13
	check_eq(net.bunkers.keys(), want, "every Human A bunker, in id order")
	check(not want.is_empty(), "the fixture has a bunker")
	if not want.is_empty():
		check_eq(String(net.bunkers[want[0]].name), "Bunker 1", "named in id order")
	var found: Array = []
	_keys(net, "net", ["stock", "held"], found)
	check_eq(found, [], "no located stock: every good is in the surface pool")
	check_eq(str(w.factions[0].stock) + str(w.factions[1].stock), ledger, "nothing lost")
	Network13.adopt(w)
	check_eq(net.bunkers.keys(), want, "adopt twice changes nothing")
	var bad := 0
	for t in 600:
		w.step()
		if not (Stock13.check(w) + Network13.count_check(w)).is_empty():
			bad += 1
	check_eq(bad, 0, "600 ticks adopted: invariants hold")


# ---------------------------------------------------------------- D11 hooks unchanged (U3-39 last clause)
func test_bays_unchanged_off_and_without_a_full_floor() -> void:
	for on in [false, true]:
		var w := make_world({"network13": on})
		var e := _entrance(w, 0)
		if not check(not e.is_empty(), "a bunker site"):
			return
		for floor in e.understrike_floors:
			check_eq(Floor11.bay_points(floor), Floor11.BAYS, "bay_points (on=%s)" % on)
			check_eq(Floor11.arrival_bays(floor), 2, "arrival_bays (on=%s)" % on)
			check_eq(Floor11.vehicle_capacity(floor), 2 + (1 if Understrike.wing_online(floor, "workshop") else 0), "vehicle_capacity")
		check_eq(FullFloor13.repair_mult(e.understrike_floors[0]), 100, "repair 100%% on a small floor")


func test_room_online_respects_fit_and_off() -> void:
	var w := _on_world()
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor := _storage(w, e)
	check(Understrike.room_online(e, "storage"), "online")
	floor.room.up13 = {"type": "storage", "phase": "fit", "ticks": 5, "total": 9}
	check(not Understrike.room_online(e, "storage"), "not online while fitting out")
	floor.room.up13.phase = "dig"
	check(Understrike.room_online(e, "storage"), "online while the new rooms are dug")
	floor.room.erase("up13")
	floor.room.off13 = true
	check(not Understrike.room_online(e, "storage"), "not online while switched off")


## Spends made by the systems after Network13.tick (production, AI orders) are reconciled at the tick's end too.
func test_invariant_holds_with_ai_spending() -> void:
	var c := SimWorld.default_config()
	c.network13 = true
	c.sides[0].ai = true
	c.sides[1].ai = true
	var w := SimWorld.new_match(c)
	var e := _entrance(w, 0)
	if not check(not e.is_empty(), "a bunker site"):
		return
	_storage(w, e)
	_storage(w, e, 1)
	w.sys_state.network13.orders = {
		95: {"id": 95, "owner": 0, "bunker": int(e.id), "key": "ore", "amount": 800, "source": "surface", "plan": ""},
		96: {"id": 96, "owner": 0, "bunker": int(e.id), "key": "salvage", "amount": 800, "source": "surface", "plan": ""}}
	var bad := 0
	var drawn := 0
	for t in 1500:
		w.step()
		drawn += w.events.filter(func(ev): return ev.type == "Network13StockDrawn").size()
		var errs := Stock13.check(w)
		if not errs.is_empty() and bad < 3:
			bad += 1
			check(false, "tick %d: %s" % [w.tick, str(errs)])
	check_eq(bad, 0, "invariant L at the end of every tick while the AI spends")
	print("  ai run: StockDrawn events %d, ore here %d of ledger %d" % [drawn, _stock(w, e, "ore"), _ore(w, 0)])
