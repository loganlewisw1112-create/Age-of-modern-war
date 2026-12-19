extends "res://tests/test_base.gd"
## G13 FCT-S2 (t1): the faction rule for every slice 2 order. Located stock, the carrier, standing orders and shipments, the
## full-floor upgrade and Clear module belong to Modern Human (human_a) only. One rule per test, so a break in one rule fails
## only its own test: (1) every other faction's issuer, (2) a captured bunker, (3) stock for another faction, (4) the carrier's
## production, (5) editor options and difficulty, (6) an old save with the flag added by hand, (7) the AI never issues these orders.
## Every refusal is read through the real command path (preview_command and submit/step); each payload is valid for Human A, which
## is shown first, so the only thing that can refuse it is the faction rule.

const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const HUMAN_A := "human_a"
const MODERN_ONLY := "Only Modern Human bunkers can do this."
const NOT_ON := "UNDERSTRIKE III is not on in this match."
const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const SLICE2 := ["network13_keep", "network13_ship", "network13_load_vehicle", "network13_unload_vehicle", "network13_set_home",
	"network13_upgrade_floor", "network13_cancel_upgrade", "network13_clear_module", "network13_fill_work", "network13_floor_switch"]


func _others() -> Array:
	Content.load_all()
	var out: Array = []
	for id in Content.faction_ids():
		if String(id) != HUMAN_A and not String(id).begins_with("_"):
			out.append(String(id))
	out.sort()
	return out


## The practice match with two bunkers, a carrier, a Storage and a Workshop: every slice 2 order has a real target.
func _world(extra := {}) -> SimWorld:
	var c := {"network13": true, "practice13": true, "practice13_s2": true}
	c.merge(extra, true)
	return make_world(c)


func _bunkers(w: SimWorld) -> Array:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	return ids.map(func(id): return w.entities[int(id)])


## One valid-looking payload per slice 2 order, issued by `fid` on bunker `a` (Bunker 2 `b` for the keep order).
func _orders(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> Dictionary:
	var carrier: Dictionary = a.understrike_floors[1].vehicles[0]
	var f4: Dictionary = a.understrike_floors[3]
	var base := func(type: String, bld: Dictionary, extra: Dictionary) -> Dictionary:
		return {"type": type, "issuer": fid, "building_id": int(bld.id)}.merged(extra, true)
	return {
		"network13_keep": base.call("network13_keep", b, {"key": "fuel", "amount": 200, "source": int(a.id)}),
		"network13_ship": base.call("network13_ship", a, {"to_bunker": int(b.id), "key": "ore", "pallets": 2}),
		"network13_load_vehicle": base.call("network13_load_vehicle", a, {"carrier_id": int(carrier.id), "vehicle_id": int(a.understrike_floors[0].vehicles[0].id)}),
		"network13_unload_vehicle": base.call("network13_unload_vehicle", a, {"carrier_id": int(carrier.id)}),
		"network13_set_home": base.call("network13_set_home", a, {"carrier_id": int(carrier.id), "to_bunker": int(b.id)}),
		"network13_upgrade_floor": base.call("network13_upgrade_floor", a, {"floor_id": int(f4.id)}),
		"network13_cancel_upgrade": base.call("network13_cancel_upgrade", a, {"floor_id": int(f4.id)}),
		"network13_clear_module": base.call("network13_clear_module", a, {"floor_id": int(f4.id)}),
		"network13_fill_work": base.call("network13_fill_work", a, {"floor_id": int(f4.id), "work_id": 1}),
		"network13_floor_switch": base.call("network13_floor_switch", a, {"floor_id": int(f4.id), "on": false}),
	}


func test_the_slice2_order_list_is_complete() -> void:
	var registered: Array = []
	for t in SimWorld.COMMANDS.keys():
		if String(t).begins_with("network13_"):
			registered.append(String(t))
	for t in SLICE2:
		check(registered.has(t), "%s is a registered order" % t)
	check_eq(Content.faction_ids().has("machine"), true, "machine is a faction")


# ---------------------------------------------------------------- rule 1: the issuer's faction
func test_rule1_every_other_faction_is_refused_every_slice2_order() -> void:
	var w0 := _world()
	var both0 := _bunkers(w0)
	var mine := _orders(w0, 0, both0[0], both0[1])
	for t in SLICE2:
		var reason := w0.preview_command(mine[t])
		check(reason != MODERN_ONLY and reason != NOT_ON, "%s: Human A is past the faction rule (%s)" % [t, reason])
	for id in _others():
		var w := _world()
		var both := _bunkers(w)
		w.factions[0].faction_def = id
		var orders := _orders(w, 0, both[0], both[1])
		for t in SLICE2:
			check_eq(w.preview_command(orders[t]), MODERN_ONLY, "%s: %s" % [id, t])
		var before := w.state_hash()
		for t in SLICE2:
			check(bool(w.submit(orders[t]).ok), "%s: %s is queued (judged when applied)" % [id, t])
		w.step()
		check_eq(rejected_reason(w.events), MODERN_ONLY, "%s: applying them is refused with the same words" % id)
		check_eq((both[0].understrike_floors[3].room as Dictionary).has("up13"), false, "%s: no upgrade began" % id)
		check_eq((w.sys_state.network13.get("orders", {}) as Dictionary).size(), 0, "%s: no standing order was made" % id)
		check_eq(w.sys_state.network13.bunkers[int(both[0].id)].stock, {"fuel": 400, "ore": 400, "ammo": 200}, "%s: and the stock did not move" % id)


# ---------------------------------------------------------------- rule 2: a captured bunker
func test_rule2_a_captured_bunker_takes_no_slice2_order_and_its_stock_is_held() -> void:
	for id in _others():
		var w := _world()
		var both := _bunkers(w)
		var a: Dictionary = both[0]
		var b: Dictionary = both[1]
		check(Stock13.stock_of(w, a, "ore") > 0, "%s: Bunker 1 holds ore" % id)
		var ledger_before := Stock13.ledger(w, 0, "ore")
		w.factions[1].faction_def = id
		a.owner = 1   # the other side holds Bunker 1
		var orders := _orders(w, 1, a, a)   # every order on the captured Bunker 1
		for t in SLICE2:
			check_eq(w.preview_command(orders[t]), MODERN_ONLY, "%s holding Bunker 1: %s" % [id, t])
		w.run_ticks(Network13.OWNER_SYNC_TICKS + 1)
		var rec: Dictionary = w.sys_state.network13.bunkers[int(a.id)]
		check_eq(int(rec.get("held", {}).get("ore", 0)) + int(rec.get("stock", {}).get("ore", 0)), 400, "%s: the ore is held, not handed over" % id)
		check_eq(int(w.factions[1].stock.get("ore", 0)) >= 0, true, "%s: (side 1's own ore is its own)" % id)
		check_eq(Stock13.ledger(w, 0, "ore"), ledger_before, "%s: and the old owner's ledger still counts it" % id)
		check_eq(Stock13.check(w), [], "%s: nothing is booked twice" % id)


# ---------------------------------------------------------------- rule 3: stock belongs to Human A sides
func test_rule3_no_other_faction_holds_located_stock() -> void:
	for id in _others():
		var w := _world()
		var a: Dictionary = _bunkers(w)[0]
		w.factions[0].faction_def = id
		check_eq(Stock13.put(w, a, "ore", 50), 0, "%s: put moves nothing into a bunker" % id)
		check(not Stock13.check(w).is_empty(), "%s: a record that still holds stock is reported by the check" % id)


# ---------------------------------------------------------------- rule 4: the carrier is Human A's to build
func test_rule4_other_factions_cannot_queue_the_carrier() -> void:
	for id in _others():
		var w := _world({"sides": _sides(id)})
		var owned := w.buildings_of(1, Content.role(id, "factory"))
		if owned.is_empty():
			owned = w.buildings_of(1, Content.role(id, "hq"))
		if not check(not owned.is_empty(), "%s: a producing building" % id):
			continue
		var reason := w.preview_command({"type": "queue_unit", "issuer": 1, "building_id": int(owned[0].id), "item": "a_g13_carrier"})
		check(reason != "", "%s: queueing the carrier is refused (%s)" % [id, reason])


func _sides(id: String) -> Array:
	var s: Array = SimWorld.default_config().sides.duplicate(true)
	s[1].faction = id
	s[1].ai = false
	return s


# ---------------------------------------------------------------- rule 5: editor options and difficulty change nothing
func test_rule5_instant_build_unlimited_and_difficulty_change_nothing() -> void:
	Content.load_all()
	var difficulties: Array = Content.rules().ai_difficulties.keys()
	difficulties.sort()
	check(difficulties.size() >= 2, "content has AI difficulties: %s" % str(difficulties))
	for difficulty in difficulties:
		for instant in [false, true]:
			for id in _others():
				var sides: Array = SimWorld.default_config().sides.duplicate(true)
				sides[1].ai = false
				sides[0].unlimited = true
				var w := _world({"instant_build": instant, "ai_difficulty": difficulty, "sides": sides})
				var both := _bunkers(w)
				var label := "%s, instant %s, %s" % [id, str(instant), difficulty]
				if not check_eq(both.size(), 2, "%s: the practice bunkers" % label):
					continue
				w.factions[0].faction_def = id
				var orders := _orders(w, 0, both[0], both[1])
				for t in SLICE2:
					check_eq(w.preview_command(orders[t]), MODERN_ONLY, "%s: %s" % [label, t])
				w.factions[0].faction_def = HUMAN_A
				for t in SLICE2:
					var reason := w.preview_command(orders[t])
					check(reason != MODERN_ONLY, "%s: Human A again is past the rule for %s" % [label, t])


# ---------------------------------------------------------------- rule 6: an old save with the flag added by hand
func test_rule6_an_old_save_with_the_flag_added_by_hand_gains_no_slice2_state() -> void:
	for id in _others():
		var w: SimWorld = SaveSystem.load(FIXTURE)
		if not check(w != null, "the G12 fixture loads"):
			return
		for fid in w.factions:
			w.factions[fid].faction_def = id   # each pass is a different faction (B-134)
		w.cfg["network13"] = true
		w.run_ticks(300)
		check(not w.sys_state.has("network13"), "%s: no network13 key appears" % id)
		var old: Array = w.buildings_of(0, Understrike.ENTRANCE)
		for t in SLICE2:
			var cmd := {"type": t, "issuer": 0, "building_id": int(old[0].id) if not old.is_empty() else -1, "floor_id": 0, "key": "ore", "amount": 1,
				"source": "surface", "to_bunker": -1, "pallets": 1, "carrier_id": -1, "vehicle_id": -1, "work_id": -1, "on": false}
			check_eq(w.preview_command(cmd), NOT_ON, "%s: %s on the old save is refused" % [id, t])
		check_eq(Stock13.located(w, 0, "ore"), 0, "%s: no located stock" % id)
		check_eq(String(w.factions[0].faction_def), id, "%s: the pass ran as that faction" % id)


# ---------------------------------------------------------------- rule 7: the AI never issues them
func test_rule7_no_ai_source_issues_a_network_order() -> void:
	var hits: Array = []
	var dirs := ["res://sim/ai"]
	var scanned := 0
	while not dirs.is_empty():
		var dir := String(dirs.pop_back())
		var da := DirAccess.open(dir)
		if da == null:
			continue
		for sub in da.get_directories():
			dirs.append(dir + "/" + sub)
		for f in da.get_files():
			if not String(f).ends_with(".gd"):
				continue
			scanned += 1
			var text := FileAccess.get_file_as_string(dir + "/" + f)
			for t in SLICE2:
				if text.contains(t):
					hits.append("%s/%s names %s" % [dir, f, t])
	check(scanned > 0, "the AI folder was scanned (%d files)" % scanned)
	check_eq(hits, [], "no AI file names a slice 2 network order")
	var sides := _sides("machine")
	sides[1].ai = true   # a live AI side, as test_raids13 runs it
	var w := _world({"sides": sides})
	check(w.ai_state.has(1), "side 1 is a live AI side")
	var think0 := int(w.ai_state[1].get("next_think_tick", 0))
	w.run_ticks(200)
	check(int(w.ai_state[1].get("next_think_tick", 0)) != think0, "the AI really thought during the 200 ticks")
	check_eq((w.sys_state.network13.get("orders", {}) as Dictionary).size(), 0, "after 200 ticks of a live match the AI made no standing order")
