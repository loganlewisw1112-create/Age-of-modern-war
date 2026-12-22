extends "res://tests/test_base.gd"
## G13 slice 3 LIFE-01c: water and medicine as located goods (books, freight, a lost carrier), the grouped alerts, the
## isolation run and 1000 residents with nobody assigned (U3-05).

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const SaveSystem = preload("res://sim/save_system.gd")

const ON := {"network13": true, "civil13": true, "land": true}
const PRACTICE := {"practice13": true, "practice13_s3": true}


## [world, civil bunker, its linked neighbour]
func _practice(extra_cfg: Dictionary = {}) -> Array:
	var w := make_world(ON.merged(PRACTICE).merged(extra_cfg, true))
	w.step()   # the neighbour is founded on the first tick
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	w.sys_state.food12.sides[0].food = 100000
	return [w, w.entities[ids[1]], w.entities[ids[0]]]


## made = used + stored (bunkers, held, surface) + in transit + lost, per good; [] when it balances.
func _unbalanced(w: SimWorld) -> Array:
	var bad: Array = []
	var net: Dictionary = w.sys_state.network13
	for key in Life13.CIVIL:
		var stored := Stock13.surface_pool(w, 0, key)
		for id in net.bunkers:
			stored += int(net.bunkers[id].get("stock", {}).get(key, 0)) + int(net.bunkers[id].get("held", {}).get(key, 0))
		var transit := 0
		for sid in net.get("shipments", {}):
			transit += int(net.shipments[sid].get("goods", {}).get(key, 0))
		var made := Life13.booked(w, 0, "made", key)
		var out := Life13.booked(w, 0, "used", key) + Life13.booked(w, 0, "lost", key)
		if made != out + stored + transit or Stock13.surface_pool(w, 0, key) < 0:
			bad.append([key, made, out, stored, transit])
	bad.append_array(Stock13.check(w))
	return bad


func test_water_and_medicine_are_goods_only_in_a_civil_match() -> void:
	var w := make_world({"network13": true})
	check(not Stock13.keys_of(w, 0).has("water"), "off: no water key")
	check_eq(Stock13.KEYS.size(), 7, "the constant stays")
	var m := _practice()
	check(Stock13.keys_of(m[0], 0).has("water") and Stock13.keys_of(m[0], 0).has("medicine"), "civil: both")
	var b: Dictionary = m[1]
	check(not m[0].sys_state.life13[int(b.id)].has("water"), "one owner: no amount in life13")
	var cap := Stock13.capacity(m[0], b, "water")
	check_eq(cap, (b.understrike_floors as Array).size() * C3.WATER_PER_FLOOR + C3.WATER_TANK, "tanks")
	b.understrike_floors.back().erase("room")
	b.understrike_floors.back().room = {"id": 999999, "type": "storage", "remaining_ticks": 0}
	check(Stock13.capacity(m[0], b, "water") >= Stock13.CAP_SMALL + C3.WATER_PER_FLOOR, "a Storage adds room")


func test_automation_ships_a_surplus_to_a_shortage() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var civil: Dictionary = m[1]
	var other: Dictionary = m[2]
	Xeno.place_arrive(w.sys_state.people13[int(other.id)], "adult", "idle", 80)
	other.understrike_floors[0].erase("repair_ticks")
	w.factions[0].power_prod = 1000
	Life13.book(w, 0, "made", "water", 900)
	Life13._put_stock(w, civil, "water", 900)
	var shipped := _delivered(w, 6000, "water")
	check(shipped > 0, "the automation shipped water by itself: %d" % shipped)
	check(Freight13.order_at(w, int(other.id), "water").is_empty(), "no order was given")
	check(Stock13.stock_of(w, other, "water") > 0 and Life13.ledger(w, 0, "water") > 0, "water: %d" % Stock13.stock_of(w, other, "water"))
	check(bool(w.sys_state.life13[int(civil.id)].water_ok), "the source did not go short")
	check_eq(_unbalanced(w), [], "books")


func test_a_player_ships_water_and_keeps_it() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var civil: Dictionary = m[1]
	var other: Dictionary = m[2]
	w.run_ticks(1000)
	Life13._put_stock(w, civil, "water", 600)
	Life13.book(w, 0, "made", "water", 600)
	do_cmd(w, 0, {"type": "gov13_set", "scope": "network", "bunker_id": civil.id, "policy": "supply", "value": "hold"})
	Life13.book(w, 0, "used", "water", Stock13.take(w, other, "water", 100000))   # empty its tank
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "network13_ship", "building_id": civil.id, "to_bunker": other.id, "key": "water",
		"pallets": 1})), "", "ordered")
	check_eq(_delivered(w, 6000, "water"), 25, "one pallet arrived")
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "network13_keep", "building_id": other.id, "key": "water", "amount": 20,
		"source": civil.id})), "", "a keep order for water")
	check_eq(_unbalanced(w), [], "books")


func test_books_over_thirty_days_with_a_carrier_destroyed() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var civil: Dictionary = m[1]
	var other: Dictionary = m[2]
	Xeno.place_arrive(w.sys_state.people13[int(other.id)], "adult", "idle", 80)
	w.factions[0].power_prod = 1000
	w.factions[0].credits = 100000
	Life13._put_stock(w, civil, "water", 900)
	Life13.book(w, 0, "made", "water", 900)
	var lost_before := -1
	var bad: Array = []
	for i in 30 * 24 * 4:
		w.run_ticks(C3.PEOPLE_TICKS / 4)
		var ships: Dictionary = w.sys_state.network13.get("shipments", {})
		for sid in ships.keys():
			var goods: Dictionary = ships[sid].get("goods", {})
			var load := int(goods.get("water", 0))
			if lost_before < 0 and load > 0:
				var trip: Dictionary = SimWorld.Network13.trip_of(w, int(ships[sid].carrier))
				if not trip.get("unit", {}).is_empty():   # in a link: the carrier dies there with its load
					lost_before = Life13.booked(w, 0, "lost", "water")
					SimWorld.Network13.Trips13.destroy_in_link(w, trip, 1, "test", SimWorld.Network13.Trips13.RAID_CAUSE)
					check(Life13.booked(w, 0, "lost", "water") == lost_before + load, "the load of %d is booked lost" % load)
		var errs := _unbalanced(w)
		if not errs.is_empty():
			bad.append([i, errs])
			break
	check(lost_before >= 0, "a loaded carrier was destroyed on the way")
	check_eq(bad, [], "books")


func test_a_destroyed_bunker_loses_its_water_in_the_books() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var civil: Dictionary = m[1]
	var had := Stock13.stock_of(w, civil, "water")
	check(had > 0, "has water")
	SimWorld.Network13.on_entrance_destroyed(w, civil, 1)
	w.entities.erase(int(civil.id))
	check_eq(Life13.booked(w, 0, "lost", "water"), had, "booked")
	check_eq(_unbalanced(w), [], "books")


## Units of `key` freight put into a Storage over `ticks`.
func _delivered(w: SimWorld, ticks: int, key: String) -> int:
	var n := 0
	for i in ticks:
		w.step()
		for e in w.events:
			if e.type == "Network13ShipmentDelivered":
				n += int(e.goods.get(key, 0))
	return n


## {cause: times raised} and the clears, for one bunker, over `ticks`.
func _watch(w: SimWorld, id: int, ticks: int) -> Dictionary:
	var raised := {}
	var cleared := {}
	var texts: Array = []
	for i in ticks:
		w.step()
		for e in w.events:
			if e.type != "supply13":
				continue
			var d: Dictionary = e.get("data", e)
			if int(d.bunker_id) != id or bool(d.get("update", false)):   # an update rewrites the open line: not a new alert
				continue
			var into: Dictionary = cleared if bool(d.cleared) else raised
			into[d.cause] = int(into.get(d.cause, 0)) + 1
			texts.append(d)
	return {"raised": raised, "cleared": cleared, "events": texts}


func test_one_alert_per_cause_raised_once_and_cleared_once() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	Xeno.place_arrive(w.sys_state.people13[int(b.id)], "adult", "idle", 2000)
	var seen := _watch(w, int(b.id), C3.PEOPLE_TICKS * 30)
	check(seen.raised.has("crowded") and seen.raised.size() >= 2, "causes: %s" % str(seen.raised))
	for c in seen.raised:
		check_eq(seen.raised[c], 1, "%s raised once" % c)
	for e in seen.events:
		check(e.what != "" and e.why != "" and e.next_step != "" and not (e.supplies as Array).is_empty(), "what, why, next: %s" % str(e))
	check_eq(Supply13.page(w, 0, int(b.id)).size(), seen.raised.size(), "the open alerts are on the page")
	var rec: Dictionary = w.sys_state.people13[int(b.id)]
	for k in rec.cohorts.keys():
		rec.cohorts[k] = (rec.cohorts[k] as Array).slice(0, 2)
	var after := _watch(w, int(b.id), C3.PEOPLE_TICKS * (C3.ALERT_CLEAR_STEPS + 40))
	check_eq(after.cleared.get("crowded", 0), 1, "crowding cleared once: %s" % str(after.cleared))
	check(not after.raised.has("crowded"), "and not raised again")


func test_isolation_run_thirty_days_without_a_command() -> void:
	var m := _practice({"practice13_s3_cut": true})
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	check(Supply13.cut_off(w, id) and not Stock13.entrance_open(w, b), "cut off")
	check(not SimWorld.Network13.Links13.usable(w, w.sys_state.network13.links.values()[0]), "link dead")
	var seen := _watch(w, id, 30 * C3.DAY_TICKS - 100)
	check(not w.sys_state.network13.has("shipments"), "nothing shipped")
	var life: Dictionary = w.sys_state.life13[id]
	var short: Array = life.why.keys()
	var people: Dictionary = w.sys_state.people13[id]
	print("    isolation: raised=%s why=%s residents=%d health=%d morale=%d water=%d medicine=%d" % [str(seen.raised), str(life.why),
		Xeno.place_total(people), int(people.health), int(life.morale), Stock13.stock_of(w, b, "water"), Stock13.stock_of(w, b, "medicine")])
	for c in seen.raised:
		check_eq(seen.raised[c], 1, "%s raised once" % c)
	for s in short:
		var cause := String(life.why[s])
		if s == "food" and cause == "no_floor":
			cause = "no_food"
		check(Supply13.page(w, 0, id).any(func(a): return a.cause == cause and a.supplies.has(s)), "%s (%s) is explained" % [s, cause])
	w.run_ticks(200)
	check(not Supply13.cut_off(w, id), "the cut ends after its length")


func test_isolation_length_is_configurable() -> void:
	var m := _practice({"practice13_s3_cut": true, "practice13_s3_days": 2})
	check(Supply13.cut_off(m[0], int(m[1].id)), "cut")
	check(not Stock13.entrance_open(m[0], m[1]), "the entrance is shut")
	check(not SimWorld.Network13.Links13.usable(m[0], m[0].sys_state.network13.links.values()[0]), "the link is dead")
	m[0].run_ticks(2 * C3.DAY_TICKS + 1)
	check(not Supply13.cut_off(m[0], int(m[1].id)), "open after 2 days")


func test_thousand_residents_no_assignment_no_repeats() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var rooms := ["residential", "residential", "residential", "residential", "residential", "life_support", "life_support",
		"water_plant", "water_plant", "hydroponics", "commons", "commons", "medicine_lab", "power", "power"]
	var U := preload("res://sim/systems/understrike11.gd")
	while (b.understrike_floors as Array).size() < rooms.size() + 1:
		b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
	for i in rooms.size():
		b.understrike_floors[i + 1].room = {"id": w._new_id(), "type": rooms[i], "remaining_ticks": 0}
	Xeno.place_arrive(w.sys_state.people13[int(b.id)], "adult", "idle", 934)
	w.factions[0].power_prod = 100000
	w.factions[0].credits = 100000
	var seen := _watch(w, int(b.id), 10 * C3.DAY_TICKS)
	var people: Dictionary = w.sys_state.people13[int(b.id)]
	print("    u3-05: raised=%s residents=%d health=%d" % [str(seen.raised), Xeno.place_total(people), int(people.health)])
	check(Xeno.place_total(people) >= 1000 and int(people.health) >= 90, "%d residents, health %d, died %d, moved out %d, why %s, raised %s, parts %s" % [Xeno.place_total(people),
		people.health, people.died, people.moved_out, str(w.sys_state.life13[int(b.id)].why), str(seen.raised), str(w.sys_state.life13[int(b.id)].parts)])
	check(w.sys_state.life13[int(b.id)].manual.is_empty(), "nobody assigned")
	for c in seen.raised:
		check_eq(seen.raised[c], 1, "%s raised once" % c)
	for job in people.jobs:
		check((people.cohorts.get("adult:" + job, []) as Array).size() > 0, "%s manned by itself" % job)


func test_save_mid_shortage_with_alerts_runs_on_identically() -> void:
	var m := _practice({"practice13_s3_cut": true})
	var w: SimWorld = m[0]
	Xeno.place_arrive(w.sys_state.people13[int(m[1].id)], "adult", "idle", 900)
	w.run_ticks(1810)
	check(w.sys_state.has("supply13") and not w.sys_state.supply13.open.is_empty(), "mid-shortage")
	var path := "user://supply13.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check_eq(loaded.state_hash(), w.state_hash(), "equal after load")
	w.run_ticks(1500)
	loaded.run_ticks(1500)
	check_eq(loaded.state_hash(), w.state_hash(), "equal 1500 ticks on")


func test_a_bunker_set_to_hold_gives_nothing_by_itself() -> void:
	var m := _practice()
	var w: SimWorld = m[0]
	var civil: Dictionary = m[1]
	var other: Dictionary = m[2]
	Life13.book(w, 0, "made", "water", 900)
	Life13._put_stock(w, civil, "water", 900)
	Life13.book(w, 0, "used", "water", Stock13.take(w, other, "water", 100000))
	do_cmd(w, 0, {"type": "gov13_set", "scope": "bunker", "bunker_id": civil.id, "policy": "supply", "value": "hold"})
	check_eq(_delivered(w, 4000, "water"), 0, "held")
	# the other bunker's own trickle has met its small need by now: empty it again, so it is short when sharing comes back
	Life13.book(w, 0, "used", "water", Stock13.take(w, other, "water", 100000))
	var low: int = Supply13.reserve_level(w, other, "water")
	check(Stock13.stock_of(w, other, "water") < low, "the other bunker is short (%d of %d)" % [Stock13.stock_of(w, other, "water"), low])
	do_cmd(w, 0, {"type": "gov13_set", "scope": "bunker", "bunker_id": civil.id, "policy": "supply", "value": ""})
	check(_delivered(w, 4000, "water") > 0, "shared again")
