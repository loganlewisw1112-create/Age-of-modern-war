extends "res://tests/test_base.gd"
## G13 PLAY-02 (p1-p3) and SAFE-S2 a5: the slice 2 practice match (practice13_s2, sim/systems/practice13.gd) built from the match
## config: two linked bunkers, a Dray carrier, a Machine opponent, a small Storage and Workshop ready to upgrade; the owner's five steps
## (plan/s2.md section 6) driven by real commands; and a recorded run that replays to the same hashes. Numbers are PROPOSED (Q21).

const R = preload("res://sim/replay12.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Practice13 = preload("res://sim/systems/practice13.gd")

const CARRIER := "a_g13_carrier"


## Human A (side 0) against a live Machine side, as PLAY_G13_S2.bat starts it.
func _world(s2 := true) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	if s2:
		c.practice13_s2 = true
	return SimWorld.new_match(c)


func _bunkers(w: SimWorld) -> Array:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	return ids.map(func(id): return w.entities[int(id)])


func _vehicles(e: Dictionary, defs := []) -> Array:
	var out: Array = []
	for floor in e.understrike_floors:
		for u in floor.get("vehicles", []):
			if defs.is_empty() or defs.has(String(u.def)):
				out.append(u)
	return out


func _floor_of(e: Dictionary, room_type: String) -> Dictionary:
	for floor in e.understrike_floors:
		if String(floor.get("room", {}).get("type", "")) == room_type:
			return floor
	return {}


func _cmd(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _do(w: SimWorld, cmd: Dictionary, why: String) -> bool:
	var reason := w.preview_command(cmd)
	if not check(reason == "", "%s is allowed: %s" % [why, reason]):
		return false
	if not check(bool(w.submit(cmd).ok), "%s is queued" % why):
		return false
	w.step()
	return check_eq(rejected_reason(w.events), "", "%s is applied" % why)


## Steps until done() (count-once checked every tick). Records a failure after `limit` ticks.
func _until(w: SimWorld, done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			return true
		w.step()
		var bad: Array = Network13.count_check(w)
		if not bad.is_empty():
			check(false, "count-once broke at tick %d waiting for %s: %s" % [w.tick, why, str(bad)])
			return false
	return check(done.call(), "timed out after %d ticks waiting for %s" % [limit, why])


func _count_events(evs: Array, type: String) -> int:
	return evs.filter(func(ev): return String(ev.type) == type).size()


func _total(w: SimWorld, key: String) -> int:
	return Stock13.ledger(w, 0, key)


# ---------------------------------------------------------------- p1: the setup
func test_p1_two_linked_bunkers_a_carrier_and_a_machine() -> void:
	var w := _world()
	var both := _bunkers(w)
	if not check_eq(both.size(), 2, "two registered bunkers"):
		return
	var net: Dictionary = w.sys_state.network13
	check_eq(String(w.factions[0].faction_def), "human_a", "side 0 is Human A")
	check_eq(String(w.factions[1].faction_def), "machine", "the opponent is the Machine")
	check_eq(int(w.factions[0].stage), 10, "Stage 10")
	check_eq(net.links.size(), 1, "one link")
	var link: Dictionary = net.links.values()[0]
	check_eq(String(link.state), "open", "the link is open")
	check(not bool(link.lined), "and not lined")
	check(not link.has("bore"), "no bore is running")
	check(SimWorld.Network13.Links13.usable(w, link), "and both ends can use it")
	var ends := [int(net.portals[int(link.a)].bunker), int(net.portals[int(link.b)].bunker)]
	ends.sort()
	check_eq(ends, [int(both[0].id), int(both[1].id)], "it joins Bunker 1 and Bunker 2")
	var carriers := _vehicles(both[0], [CARRIER])
	check_eq(carriers.size(), 1, "one Dray carrier at Bunker 1")
	check_eq(_vehicles(both[1], [CARRIER]).size(), 0, "none at Bunker 2")
	check_eq(String(net.practice.s2.raid), "armed", "the Machine raid waits for the first carrier trip")
	check_eq(String(net.practice.cave_in), "done", "the slice 1 cave-in is off")
	check_eq(Network13.count_check(w), [], "count-once holds at the start")
	check_eq(Stock13.check(w), [], "and the located stock is part of the ledger")
	var plain := _world(false)
	check(not (plain.sys_state.network13.practice as Dictionary).has("s2"), "without practice13_s2 there is no slice 2 state")
	check_eq(plain.sys_state.network13.links.size(), 0, "and no link (slice 1 practice unchanged)")


# ---------------------------------------------------------------- p2: ready to upgrade
func test_p2_small_storage_and_workshop_ready_to_upgrade() -> void:
	var w := _world()
	var both := _bunkers(w)
	if not check_eq(both.size(), 2, "two bunkers"):
		return
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	check_eq(a.understrike_floors.size(), 4, "Bunker 1 has B4 dug")
	check_eq(String(a.understrike_floors[3].room.type), "storage", "B4 holds a small Storage")
	check_eq(String(a.understrike_floors[0].room.type), "workshop", "B1 holds the small Workshop")
	check_eq(String(b.understrike_floors[1].room.type), "storage", "Bunker 2's B2 holds a small Storage")
	check(not (a.understrike_floors[3].room as Dictionary).has("full13"), "B4 is not yet a full floor")
	var stock: Dictionary = w.sys_state.network13.bunkers[int(a.id)].get("stock", {})
	check_eq(stock.get("ore", 0), 400, "400 ore at Bunker 1")
	check_eq(stock.get("ammo", 0), 200, "200 ammo at Bunker 1")
	check_eq(stock.get("fuel", 0), Stock13.CAP_SMALL, "fuel 600 asked, a small Storage holds %d" % Stock13.CAP_SMALL)
	check_eq(w.sys_state.network13.bunkers[int(b.id)].get("stock", {}), {}, "Bunker 2 starts empty")
	var damaged := _vehicles(b)
	check_eq(damaged.size(), 4, "four vehicles at Bunker 2")
	check_eq(b.understrike_floors[1].vehicles.size(), 2, "two on B2")
	check_eq(b.understrike_floors[2].vehicles.size(), 2, "two on B3")
	for u in damaged:
		check_eq(int(round(float(u.hp) * 100.0 / float(u.max_hp))), 40, "%s is at 40 %% hp" % String(u.def))
	check_eq(w.preview_command(_cmd("network13_upgrade_floor", a, {"floor_id": int(a.understrike_floors[3].id)})), "", "B4 Storage may be upgraded")
	check_eq(w.preview_command(_cmd("network13_upgrade_floor", a, {"floor_id": int(a.understrike_floors[0].id)})), "", "B1 Workshop may be upgraded")


# ---------------------------------------------------------------- p3: the owner's five steps
func test_p3_the_owner_steps_play_through() -> void:
	var w := _world()
	check(_play_owner(w), "the owner's steps 1 to 5 play through")


func _play_owner(w: SimWorld) -> bool:
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var net: Dictionary = w.sys_state.network13
	var lid: int = net.links.keys()[0]
	var evs: Array = []
	# 1: Stock page on Bunker 2: keep 200 fuel, source Bunker 1
	var fuel_before := _total(w, "fuel")
	if not _do(w, _cmd("network13_keep", b, {"key": "fuel", "amount": 200, "source": int(a.id)}), "keep 200 fuel from Bunker 1"):
		return false
	var order: Dictionary = SimWorld.Freight13.order_at(w, int(b.id), "fuel")
	check_eq([int(order.get("amount", -1)), int(order.get("source", -1))], [200, int(a.id)], "the row keeps 200 fuel from Bunker 1")
	check(not Stock13.stock_of(w, b, "fuel") > 0, "Bunker 2 holds no fuel yet")
	# 2: the carrier loads, enters the link; Network page shows the shipment moving
	var trip := {}
	for i in 1500:
		evs.append_array(w.events)
		for t in net.trips.values():
			if String(t.get("kind", "")) == "carrier" and String(t.phase) == "in_link":
				trip = t
		if not trip.is_empty():
			break
		w.step()
	if not check(not trip.is_empty(), "the carrier trip entered the link"):
		return false
	check_eq(_carried(w), 200, "200 fuel ride the carrier")
	check_eq(Stock13.stock_of(w, a, "fuel"), Stock13.CAP_SMALL - 200, "and left Bunker 1's Storage")
	check_eq(_total(w, "fuel"), fuel_before, "the ledger's fuel is unchanged on the way")
	# 3: the Machine party is already round the link's middle (A51a): the raid alert comes while the carrier is in the link, the
	# sabotage cuts the link ahead of it and the carrier stops there and waits (held); then it turns back with its goods.
	if not _until(w, func(): return net.has("link_raids") or String(net.practice.s2.raid) == "done", 800, "the raid on the link"):
		return false
	check(net.has("link_raids") and (net.link_raids as Dictionary).has(lid), "the link is under raid")
	var carrier_trip := func(): return net.trips.values().filter(func(t): return String(t.get("kind", "")) == "carrier")
	check_eq((carrier_trip.call() as Array).size(), 1, "the carrier trip is still running when the raid starts")
	if not _until(w, func(): return String(net.links[lid].state) == "blocked", 800, "the sabotage to cut the link"):
		return false
	check_eq(String(net.links[lid].get("cut", {}).get("cause", "")), "sabotage", "the cut says sabotage")
	var cut_trips: Array = carrier_trip.call()
	if not check_eq(cut_trips.size(), 1, "the carrier is still in the link when it is cut"):
		return false
	check_eq(String(cut_trips[0].phase), "held", "the carrier stops and waits")
	check(String(cut_trips[0].reason).contains("blocked ahead"), "and says why: %s" % String(cut_trips[0].reason))
	check_eq(_carried(w), 200, "its 200 fuel are still aboard")
	check(absi(int(cut_trips[0].pos) / 1000 - int(net.links[lid].cut.at)) > SimWorld.Network13.Raids13.LOOT_CELLS, "it waits out of the raiders' reach")
	if not _until(w, func(): return String(net.practice.s2.raid) == "done", 3000, "the raiders to leave"):
		return false
	if not _until(w, func(): return net.trips.is_empty(), 3000, "the carrier to turn back and park"):
		return false
	check_eq(Network13.count_check(w), [], "count-once holds")
	check_eq(Stock13.check(w), [], "stock holds")
	check_eq(_total(w, "fuel"), fuel_before, "fuel is unchanged in total after the raid")
	check_eq(Stock13.stock_of(w, a, "fuel"), Stock13.CAP_SMALL, "the goods are back in Bunker 1's Storage: nothing was lost")
	check_eq(_vehicles(a, [CARRIER]).size(), 1, "and the carrier is parked at Bunker 1")
	# Reopen Link (slice 1 button)
	if not _do(w, _cmd("network13_reopen_link", a, {"link_id": lid}), "Reopen Link"):
		return false
	if not _until(w, func(): return String(net.links[lid].state) == "open", 4000, "the link to reopen"):
		return false
	# 4: Bunker 1 B4 Storage and B1 Workshop go full
	var b4: Dictionary = a.understrike_floors[3]
	if not _do(w, _cmd("network13_upgrade_floor", a, {"floor_id": int(b4.id)}), "upgrade B4 (SHIFT+F) at tick %d, B1 keys %s, raid %s" % [w.tick, str(a.understrike_floors[0].keys()), str(a.understrike_floors[0].get("raid", a.understrike_floors[0].get("occupied_by", "-")))]):
		return false
	check_eq(String(b4.room.up13.phase), "dig", "B4 digs first")
	check(Stock13.capacity(w, a, "fuel") >= Stock13.CAP_SMALL, "the module still holds its goods while digging")
	if not _until(w, func(): return String(b4.room.get("full13", "")) == "storage" and not b4.room.has("up13"), 9000, "B4 to be a full Storage"):
		return false
	check_eq(Stock13.capacity(w, a, "fuel"), Stock13.CAP_FULL, "the full Storage holds %d a key" % Stock13.CAP_FULL)
	var b1: Dictionary = a.understrike_floors[0]
	if not _do(w, _cmd("network13_upgrade_floor", a, {"floor_id": int(b1.id)}), "upgrade B1 (SHIFT+F)"):
		return false
	if not _until(w, func(): return String(b1.room.get("full13", "")) == "workshop" and not b1.room.has("up13"), 9000, "B1 to be a full Workshop"):
		return false
	check_eq(_vehicles(a, ["ifv"]).filter(func(u): return u in b1.get("vehicles", [])).size(), 0, "the IFV is no longer parked on B1")
	# 5: send the four damaged vehicles to Bunker 1 and have them repaired
	var damaged_ids: Array = _vehicles(b).map(func(u): return int(u.id))
	for u in _vehicles(b):   # the portal floor takes one vehicle at a time ("wait for the vehicle ahead"): the owner sends the next when it is free
		var send := _cmd("network13_send_vehicle", b, {"vehicle_id": int(u.id), "to_bunker": int(a.id)})
		if not _until(w, func(): return w.preview_command(send) == "" or not w.preview_command(send).contains("busy"), 1500, "the portal floor to be free for %s" % String(u.def)):
			return false
		if not _do(w, send, "send %s to Bunker 1 (U)" % String(u.def)):
			return false
	if not _until(w, func(): return net.trips.is_empty(), 6000, "the four sends to arrive"):
		return false
	check_eq(_vehicles(b).size(), 0, "Bunker 2 holds none of them")
	var sent := _vehicles(a, ["a_apc", "a_recon_car", "a_old_tank"])
	check_eq(sent.size(), 3, "three of them are at Bunker 1 (the fourth is the IFV: %d vehicles in all)" % _vehicles(a).size())
	# A51b: the carrier parks on its own floor, so all four bays of the workshop are free for the four damaged vehicles at once.
	var shop: Dictionary = _floor_of(a, "workshop")
	var damaged := _vehicles(a).filter(func(u): return damaged_ids.has(int(u.id)))
	check_eq(damaged.size(), 4, "all four damaged vehicles are at Bunker 1")
	if not _until(w, func(): return damaged.all(func(u): return (shop.vehicles as Array).has(u)), 1500, "all four to hold a repair bay"):
		return false
	check_eq((shop.room.get("queue13", []) as Array).size(), 0, "nobody waits in the repair queue")
	check(not (shop.vehicles as Array).any(func(u): return String(u.def) == CARRIER), "the carrier is not parked in a repair bay")
	if not _until(w, func(): return damaged.all(func(u): return float(u.hp) >= float(u.max_hp) - 1.0), 9000, "all four vehicles to be repaired at once"):
		return false
	check_eq(Network13.count_check(w), [], "count-once holds at the end")
	return true


func _carried(w: SimWorld) -> int:
	var n := 0
	for ship in (w.sys_state.network13.get("shipments", {}) as Dictionary).values():
		n += int(ship.get("goods", {}).get("fuel", 0))
	return n


# ---------------------------------------------------------------- SAFE-S2 a5: replay
func test_a5_recorded_practice_replays_identically() -> void:
	var w := _world()
	var rec := R.start(w, 100)
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var accepted := 0
	for i in 2200:
		var cmd := {}
		if i == 5:
			cmd = _cmd("network13_keep", b, {"key": "fuel", "amount": 200, "source": int(a.id)})
		elif i == 1500:
			cmd = _cmd("network13_upgrade_floor", a, {"floor_id": int(a.understrike_floors[3].id)})
		if not cmd.is_empty() and bool(w.submit(cmd).ok):
			accepted += 1
		w.step()
	R.finish(w)
	check_eq(accepted, 2, "the keep order and the upgrade were accepted")
	check_eq((rec.cmds as Array).size(), 2, "two player orders recorded")
	check_eq(String(w.sys_state.network13.practice.s2.raid), "done", "the Machine raid ran in the recorded match")
	var out := R.play(rec)
	check(bool(out.ok), "the rerun matches: %s" % String(out.why))
	check(int(out.checked) >= 20, "%d hash marks compared" % int(out.checked))
	check_eq((out.world as SimWorld).state_hash(), w.state_hash(), "the replay ends in the same state")
	check_eq((out.world as SimWorld).sys_state.network13.practice, w.sys_state.network13.practice, "and the same practice state")
