extends "res://tests/test_base.gd"
## G13 PLAY-02 (p1-p3) and SAFE-S2 a5: the slice 2 practice match (practice13_s2, sim/systems/practice13.gd) built from the match
## config: two linked bunkers, a Dray carrier, a Machine opponent, a small Storage and Workshop ready to upgrade; the owner's five steps
## (plan/s2.md section 6) driven by real commands; and a recorded run that replays to the same hashes. Numbers are PROPOSED (Q21).

const R = preload("res://sim/replay12.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Practice13 = preload("res://sim/systems/practice13.gd")
const Movement = preload("res://sim/systems/movement.gd")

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
	# 3: the Machine party walked in from the map edge while the carrier loaded (A55): the raid is on when the carrier is in the link, the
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


# ---------------------------------------------------------------- A55: the raid, for every keep amount the player can set
## B-155 / B-156 / B-153: from the least keep to the Storage's limit, the party walks in from the map edge unseen, cuts the link ahead of
## the carrier while it is in the link, the carrier is held out of reach and turns back, and the party walks out and is removed unseen.
func test_a55_the_raid_for_every_keep_amount() -> void:
	var w0 := _world()
	var cap := Stock13.capacity(w0, _bunkers(w0)[1], "fuel")
	check_eq(cap, Stock13.CAP_SMALL, "Bunker 2 keeps at most its small Storage's %d" % Stock13.CAP_SMALL)
	# 1 is the least a keep order takes; the Stock page steps by Freight Page STEP (100) up to the Storage's cap (400)
	var cells := {}
	for amount in [1, 50, 100, 200, 300, 350, cap]:   # with the 5 from Bunker 2 and the 2 let through: the 14 runs (B-169)
		cells[_raid_for(amount)] = true
	var last: int = (w0.sys_state.network13.links.values()[0].route as Array).size() - 1
	check_eq(cells.keys(), [last * Practice13.RAID_CUT_AT / 100], "B-155: the link is cut at one cell, 60% along from Bunker 1, for every keep amount")


## The other way (Bunker 2's goods kept at Bunker 1): the carrier first drives through the link empty, so the Machine's own units hear it
## and know the link before the party comes; the cut is still timed from the carrier and lands ahead of it inside the link.
func test_a55_the_raid_from_bunker_2() -> void:
	var w0 := _world()
	var last: int = (w0.sys_state.network13.links.values()[0].route as Array).size() - 1
	for amount in [100, 200, 300, 350, Stock13.CAP_SMALL]:   # A55g: every Stock page amount
		check(_raid_for(amount, true) >= 0, "from Bunker 2, keep %d: the link was cut (index of the route from Bunker 1, %d cells long)" % [amount, last])


## A55d / A55g: keep 1 or 50 from Bunker 2 loads too soon before the link for a party to cut it out of the carrier's reach: the trip is let
## through unraided (the raid waits for a next trip; there is none), so the carrier is never lost and no floor raid starts.
func test_a55_keep_1_and_50_from_bunker_2_are_let_through() -> void:
	for amount in [1, 50]:
		_let_through(amount)


func _let_through(amount: int) -> void:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[1]
	var b: Dictionary = both[0]
	Stock13.put(w, a, "fuel", Stock13.take(w, b, "fuel", Stock13.CAP_SMALL))
	var net: Dictionary = w.sys_state.network13
	var link: Dictionary = net.links.values()[0]
	var s2: Dictionary = net.practice.s2
	var fuel_before := _total(w, "fuel")
	var why := "keep %d from Bunker 2" % amount
	if not _do(w, _cmd("network13_keep", b, {"key": "fuel", "amount": amount, "source": int(a.id)}), why):
		return
	var bad: Array = []
	var occupied := 0
	var raided := false   # A55g: the link was cut or a link raid started at any tick
	var party := 0        # A55g: party units sent at any tick
	var crews: Array = []   # B-169: unarmed Human A units lost
	for i in 2500:
		w.step()
		crews.append_array(_crews_lost(w))
		for ev in w.events:
			if String(ev.type) in ["Network13UnitsLost", "UnderstrikeRaidDetected", "UnderstrikeSectorOccupied", "Network13LinkRaided"]:
				bad.append("%s t=%d" % [ev.type, w.tick])
		occupied += _occupied_floors(w)
		raided = raided or String(link.state) != "open" or not (net.get("link_raids", {}) as Dictionary).is_empty()
		party = maxi(party, (s2.get("ids", []) as Array).size())
		if net.trips.is_empty() and i > 300:
			break
	check_eq(bad, [], "%s: no carrier lost, no link or floor raid" % why)
	check_eq(crews, [], "%s: B-169: no unarmed Human A unit is lost" % why)
	check_eq(occupied, 0, "%s: no bunker sector raided or occupied" % why)
	check(not raided, "%s: the link is never cut (A55g let-through)" % why)
	check_eq(String(link.get("cut", {}).get("cause", "")), "", "%s: the link was never cut" % why)
	check_eq(party, 0, "%s: no party was sent" % why)
	check_eq((s2.get("skip", []) as Array).size(), 1, "%s: the one trip was let through (%s)" % [why, str(s2.get("skip", []))])
	check(net.trips.is_empty(), "%s: the trip is over" % why)
	check_eq(_vehicles(b, [CARRIER]).size(), 1, "%s: the carrier is home at Bunker 1" % why)
	check_eq(_total(w, "fuel"), fuel_before, "%s: no fuel was lost" % why)
	check_eq(Stock13.stock_of(w, b, "fuel"), amount, "%s: Bunker 1 keeps the %d fuel" % [why, amount])


## Bunker floors with a G12 raid or occupation on them now.
func _occupied_floors(w: SimWorld) -> int:
	var n := 0
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	for id in ids:
		for floor in w.entities[int(id)].understrike_floors:
			if floor.has("raid") or floor.has("occupied_by"):
				n += 1
	return n


## The route index the link was cut at (-1 when it was not). from_b2: Bunker 1's fuel goes to Bunker 2 first and the keep is at Bunker 1.
func _raid_for(amount: int, from_b2 := false) -> int:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	if from_b2:
		Stock13.put(w, b, "fuel", Stock13.take(w, a, "fuel", Stock13.CAP_SMALL))
		a = both[1]
		b = both[0]
	var net: Dictionary = w.sys_state.network13
	var lid: int = net.links.keys()[0]
	var link: Dictionary = net.links[lid]
	var s2: Dictionary = net.practice.s2
	var fuel_before := _total(w, "fuel")
	var why := "keep %d%s" % [amount, " from Bunker 2" if from_b2 else ""]
	if not _do(w, _cmd("network13_keep", b, {"key": "fuel", "amount": amount, "source": int(a.id)}), why):
		return -1
	var base_shots := 0   # B-156: shots of the party at Human A's buildings (the HUD's "Base under attack!")
	var raid_cell := -1
	var first := {}   # scout id: seen by Human A on its first tick in the world
	var last := {}    # scout id: seen on its last tick so far
	var sight := -1.0   # tiles from the link where the party first came into sight
	var at_cut := {}
	var returned := false
	var floor_raids: Array = []   # A55e: G12 floor raids the party's walk in or out started
	var lost: Array = []          # A55d: ticks a carrier was lost
	var occupied := 0             # A55e: ticks some bunker sector was raided or occupied
	var crews: Array = []         # B-169: unarmed Human A units lost
	var crew_shots: Array = []    # B-169: party shots at unarmed Human A units
	for i in (4500 if from_b2 else 3000):
		w.step()
		crews.append_array(_crews_lost(w))
		for id in s2.ids:
			if not w.entities.has(int(id)):
				continue
			var pos := Vector2(w.entities[int(id)].pos)
			var seen := w.is_visible(0, pos)
			if not first.has(id):
				first[id] = seen
			last[id] = seen
			if seen and sight < 0.0:
				sight = 99.0
				for cell in link.route:
					sight = minf(sight, pos.distance_to(Vector2(cell) + Vector2(0.5, 0.5)))
		for ev in w.events:
			if String(ev.type) == "ShotFired" and (s2.ids as Array).has(int(ev.get("shooter", -1))) and String(w.entities.get(int(ev.get("target", -1)), {}).get("kind", "")) == "building":
				base_shots += 1
			if String(ev.type) == "ShotFired" and (s2.ids as Array).has(int(ev.get("shooter", -1))) and _crew(w.entities.get(int(ev.get("target", -1)), {})):
				crew_shots.append("t=%d at %s" % [w.tick, String(w.entities[int(ev.target)].def)])
			if String(ev.type) in ["UnderstrikeRaidDetected", "UnderstrikeSectorOccupied"]:
				floor_raids.append("%s t=%d" % [ev.type, w.tick])
			if String(ev.type) == "Network13UnitsLost":
				lost.append(w.tick)
		occupied += _occupied_floors(w)
		if net.has("link_raids") and raid_cell < 0:
			raid_cell = int(net.link_raids.values()[0].cell)
		var trips: Array = net.trips.values().filter(func(t): return String(t.get("kind", "")) == "carrier")
		if at_cut.is_empty() and String(link.state) != "open":
			at_cut = {"tick": w.tick, "phase": "-" if trips.is_empty() else String(trips[0].phase), "pos": -1 if trips.is_empty() else int(trips[0].pos)}
		if not at_cut.is_empty() and not trips.is_empty() and String(trips[0].phase) == "returning":
			returned = true
		if String(s2.raid) == "done" and net.trips.is_empty():
			break
	check_eq(first.size(), Practice13.RAID_UNITS, "%s: the four scouts were sent" % why)
	check_eq(first.values().filter(func(v): return v).size(), 0, "%s: no scout is in Human A's sight on its first tick (%s)" % [why, str(first)])
	check_eq(last.values().filter(func(v): return v).size(), 0, "%s: no scout is in Human A's sight on its last tick (%s)" % [why, str(last)])
	check(sight >= 0.0 and sight <= 10.0, "%s: the party comes into sight near the link (%.1f tiles from it)" % [why, sight])
	check_eq(String(link.get("cut", {}).get("cause", "")), "sabotage", "%s: the raiders cut the link" % why)
	check_eq(raid_cell, int(s2.get("index", -2)), "%s: the raid is on the cell the party was sent to cut (B-155)" % why)
	check_eq(base_shots, 0, "%s: no scout fires on a Human A building (B-156: no base alert)" % why)
	check_eq(crews, [], "%s: B-169: no unarmed Human A unit is lost" % why)
	check_eq(crew_shots, [], "%s: B-169: the scouts fire only on armed units" % why)
	check_eq(String(at_cut.get("phase", "")), "held", "%s: the carrier is held in the link when it is cut (%s)" % [why, str(at_cut)])
	var cut_at := int(link.get("cut", {}).get("at", -1))
	var held := int(at_cut.get("pos", -1))   # from Bunker 1's end of the link (link.a)
	var out_of_reach := held > 0 and held / 1000 < cut_at - SimWorld.Network13.Raids13.LOOT_CELLS
	if from_b2:
		out_of_reach = held > 0 and held < int(link.length) * 1000 and (held + 999) / 1000 > cut_at + SimWorld.Network13.Raids13.LOOT_CELLS
	check(out_of_reach, "%s: inside the link, short of the cut at %d and out of the raiders' reach (%s)" % [why, cut_at, str(at_cut)])
	check(returned, "%s: the carrier turns back" % why)
	check_eq(lost, [], "%s: no carrier is lost (A55d)" % why)
	check_eq(floor_raids, [], "%s: the party's walks start no floor raid (A55e)" % why)
	check_eq(occupied, 0, "%s: no bunker sector is raided or occupied (A55e)" % why)
	check_eq(String(s2.raid), "done", "%s: the raid is over" % why)
	check_eq(first.keys().filter(func(id): return w.entities.has(int(id))).size(), 0, "%s: every scout has left the map" % why)
	check_eq(int(s2.get("stuck", 0)), 0, "%s: none was removed where it stood" % why)
	check(net.trips.is_empty(), "%s: the carrier trip is over" % why)
	check_eq(_vehicles(a, [CARRIER]).size(), 1, "%s: the carrier is at the bunker the goods came from" % why)
	check_eq(_total(w, "fuel"), fuel_before, "%s: no fuel was lost" % why)
	check_eq(Stock13.stock_of(w, a, "fuel"), Stock13.CAP_SMALL, "%s: the goods are back in the Storage they came from" % why)
	return cut_at


## B-169 (A57b): a Human A unit not armed for a fight: no weapon, or a Work Crew (it builds or gathers), as Content gives it.
func _crew(e: Dictionary) -> bool:
	if e.is_empty() or String(e.get("kind", "unit")) != "unit" or int(e.get("owner", -1)) != 0:
		return false
	var d := Content.unit(String(e.get("def", "")))
	return String(d.get("weapon", "")) == "" or bool(d.get("can_build", false)) or bool(d.get("can_gather", false))


## Unarmed Human A units destroyed this tick, as "def id t=tick".
func _crews_lost(w: SimWorld) -> Array:
	var out: Array = []
	for ev in w.events:
		if String(ev.type) == "EntityDestroyed" and _crew(ev):
			out.append("%s %d t=%d (%s)" % [String(ev.get("def", "")), int(ev.get("id", -1)), w.tick, String(ev.get("cause", ""))])
	return out


# ---------------------------------------------------------------- B-205: the return-fire filter (A57b amendment)
const ANSWER_TICKS := 60   # A57b amendment: the party may fire back at a unit that attacked it in the last 60 ticks

## A practice world at keep 200 forward, stepped until the party is out and its first scout stands on hold fire. Returns [world, scout id,
## the lowest-id Work Crew of Human A] ([] on a failure).
func _scout_on_place() -> Array:
	var w := _world()
	var both := _bunkers(w)
	var s2: Dictionary = w.sys_state.network13.practice.s2
	if not _do(w, _cmd("network13_keep", both[1], {"key": "fuel", "amount": 200, "source": int(both[0].id)}), "keep 200 fuel at Bunker 2"):
		return []
	var on_place := func(): return String(s2.raid) == "sent" and not (s2.ids as Array).is_empty() \
			and String(w.entities[int(s2.ids[0])].order.get("type", "")) == Practice13.RAID_STANCE
	if not _until(w, on_place, 600, "a scout on hold fire at its place"):
		return []
	var keys: Array = w.entities.keys()
	keys.sort()
	for id in keys:
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "unit" and int(e.owner) == 0 and bool(Content.unit(String(e.def)).get("can_build", false)):
			return [w, int(s2.ids[0]), int(id)]
	check(false, "Human A has a Work Crew")
	return []


## The crew stands 3 tiles from the scout (inside the carbine's range).
func _beside(w: SimWorld, crew: int, scout: int) -> void:
	w.entities[crew].pos = Vector2(w.entities[scout].pos) + Vector2(3.0, 0.0)
	w.cache.erase("sim_index")


## A57b amendment: a Work Crew that only stands in gun range of a scout is never shot, for 600 ticks, whatever order the Machine's own
## thinking gives the scout each tick: none (idle), hold, attack_move onto the crew, or attack on the crew.
func test_b205_a_crew_near_an_idle_scout_is_never_shot() -> void:
	for type in ["idle", "hold", "attack_move", "attack"]:
		var got := _scout_on_place()
		if got.is_empty():
			return
		var w: SimWorld = got[0]
		var scout: int = got[1]
		var crew: int = got[2]
		var s2: Dictionary = w.sys_state.network13.practice.s2
		var party: Array = (s2.ids as Array).duplicate()
		var shots: Array = []
		var seen := 0
		for i in 600:
			if not check(w.entities.has(scout) and w.entities.has(crew), "%s: the scout and the crew are still there at tick %d" % [type, w.tick]):
				return
			_beside(w, crew, scout)
			w.entities[crew].order = {"type": "idle"}
			var order := {"type": type}
			if type == "attack_move":
				order = {"type": type, "target": Vector2(w.entities[crew].pos), "engaged": false}
			elif type == "attack":
				order = {"type": type, "target_id": crew}
			w.entities[scout].order = order   # as AiController.think gives it after the tick's systems
			w.step()
			seen += 1 if w.entities.has(crew) and w.is_visible(1, Vector2(w.entities[crew].pos)) else 0
			for ev in w.events:
				if String(ev.type) == "ShotFired" and party.has(int(ev.get("shooter", -1))) and int(ev.get("target", -1)) == crew:
					shots.append("t=%d shooter=%d" % [w.tick, int(ev.shooter)])
			if not w.entities.has(crew):
				break
		check_eq(shots, [], "%s: no scout fires at a Work Crew that never attacked" % type)
		check(w.entities.has(crew), "%s: the crew is alive after 600 ticks" % type)
		check(seen > 0, "%s: the Machine sees the crew (%d of 600 ticks)" % [type, seen])


## A Work Crew of Human A ordered to attack a scout is answered, and not only in the tick of its own hit: the party may fire back at it
## for 60 ticks after each hit.
func test_b205_a_crew_ordered_to_attack_a_scout_is_answered() -> void:
	var got := _scout_on_place()
	if got.is_empty():
		return
	var w: SimWorld = got[0]
	var scout: int = got[1]
	var crew: int = got[2]
	var party: Array = (w.sys_state.network13.practice.s2.ids as Array).duplicate()
	_beside(w, crew, scout)
	w.entities[crew].order = {"type": "attack", "target_id": scout}
	var hit_ticks := {}
	var answers: Array = []
	for i in 400:
		w.step()
		for ev in w.events:
			if String(ev.type) != "ShotFired":
				continue
			if int(ev.get("shooter", -1)) == crew and party.has(int(ev.get("target", -1))):
				hit_ticks[w.tick] = true   # a shot at the party (a miss can stray onto a scout)
			elif party.has(int(ev.get("shooter", -1))) and int(ev.get("target", -1)) == crew:
				answers.append(w.tick)
		if not w.entities.has(crew):
			break
	check(not hit_ticks.is_empty(), "the crew fires at a scout")
	check(not answers.is_empty(), "the party fires back at the crew")
	check(answers.any(func(t): return not hit_ticks.has(t)), "the party fires back in ticks the crew does not fire too (answers %s, crew shots %s)" % [str(answers), str(hit_ticks.keys())])


## The same filter for a crew with a lower id than the scout (it hits earlier in Combat's pass, so the scout can answer in that very
## tick) and one with a higher id (spawned now): neither is shot before its first hit, both are answered, s2.hit_by keeps the tick of the
## hit (saved state), and 60 ticks after the last hit it is gone.
func test_b205_a_lower_id_crew_that_hits_first_in_the_tick_is_filtered_the_same() -> void:
	for lower in [true, false]:
		var got := _scout_on_place()
		if got.is_empty():
			return
		var w: SimWorld = got[0]
		var scout: int = got[1]
		var crew: int = got[2]
		var s2: Dictionary = w.sys_state.network13.practice.s2
		if not lower:
			crew = w.spawn_unit(String(w.entities[crew].def), 0, Vector2(w.entities[scout].pos) + Vector2(3.0, 0.0))
		var tag := "lower id" if lower else "higher id"
		if not check(crew < scout if lower else crew > scout, "%s: crew %d, scout %d" % [tag, crew, scout]):
			return
		var party: Array = (s2.ids as Array).duplicate()
		_beside(w, crew, scout)
		w.entities[crew].order = {"type": "attack", "target_id": scout}
		var first := -1
		var last := -1
		var early: Array = []
		var answered := 0
		var kept := -2
		var answer := -1
		for i in 300:
			w.step()
			if answer >= 0 and kept == -2:
				kept = int(s2.get("hit_by", {}).get(crew, -1))   # taken before this tick's Combat from the scout's last hit
			var hit_now := false
			for ev in w.events:
				if String(ev.type) != "ShotFired":
					continue
				if int(ev.get("shooter", -1)) == crew and party.has(int(ev.get("target", -1))):
					hit_now = true   # a shot at the party (a miss can stray onto a scout)
					last = w.tick
					first = w.tick if first < 0 else first
				elif party.has(int(ev.get("shooter", -1))) and int(ev.get("target", -1)) == crew:
					answered += 1
					answer = w.tick if answer < 0 else answer
					if not hit_now and (last < 0 or w.tick - last > ANSWER_TICKS):
						early.append(w.tick)   # a shot with no hit of the crew before it in this tick or in the last 60 ticks
			if not w.entities.has(crew) or (answered >= 3 and kept != -2):
				break
		if not check(first >= 0, "%s: the crew fires at a scout" % tag):
			return
		check_eq(early, [], "%s: no scout fires at the crew unless it fired at the party in the last 60 ticks" % tag)
		check(answered > 0, "%s: the party fires back at the crew" % tag)
		check(kept >= first and kept <= answer, "%s: s2.hit_by keeps the tick of the hit answered at t=%d (%d, first shot t=%d)" % [tag, answer, kept, first])
		if not w.entities.has(crew):
			continue
		w.entities[crew].pos = Vector2(_bunkers(w)[0].pos)   # back at Bunker 1, far out of the fight
		w.entities[crew].order = {"type": "idle"}
		w.cache.erase("sim_index")
		for i in ANSWER_TICKS + 2:
			w.step()
		check(not s2.get("hit_by", {}).has(crew), "%s: the hit is dropped %d ticks after the last one" % [tag, ANSWER_TICKS])


# ---------------------------------------------------------------- B-213, B-214, B-215: the answer's end, no chase, no building
## A crew ordered to attack the scout, stepped until the party has answered it: [tick of the crew's last hit on the party, tick of the first
## answer] ([-1, -1] when the crew or the scout is gone first, or no answer comes in 300 ticks).
func _until_answered(w: SimWorld, scout: int, crew: int, party: Array) -> Array:
	_beside(w, crew, scout)
	w.entities[crew].order = {"type": "attack", "target_id": scout}
	var hit := -1
	for i in 300:
		w.step()
		if not (w.entities.has(crew) and w.entities.has(scout)):
			return [-1, -1]
		for ev in w.events:
			if String(ev.type) != "ShotFired":
				continue
			if int(ev.get("shooter", -1)) == crew and party.has(int(ev.get("target", -1))):
				hit = w.tick
			elif party.has(int(ev.get("shooter", -1))) and int(ev.get("target", -1)) == crew and hit >= 0:
				return [hit, w.tick]
	return [-1, -1]


## The crew stands 3 tiles from the scout, in range, on hold fire, with its own return-fire memory wiped so that it hits no more.
func _quiet(w: SimWorld, crew: int, scout: int) -> void:
	_beside(w, crew, scout)
	w.entities[crew].order = {"type": Practice13.RAID_STANCE}
	w.entities[crew].erase("last_attacker")
	w.entities[crew].last_hit_tick = -100000


## B-213: the party answers a crew for 60 ticks after its last hit and not one tick longer, while the crew stays in range. Once answered,
## the crew stands 3 tiles from the scout on hold fire, with its own return-fire memory wiped each tick so it hits no more; from the last
## hit on, no scout fires at it after 60 ticks, and none keeps it as its target (Combat's return fire leaves `target` on the crew: only
## the target filter in _hold_fire lets go of it).
func test_b213_the_answer_ends_60_ticks_after_the_last_hit_with_the_crew_in_range() -> void:
	var got := _scout_on_place()
	if got.is_empty():
		return
	var w: SimWorld = got[0]
	var scout: int = got[1]
	var crew: int = got[2]
	var party: Array = (w.sys_state.network13.practice.s2.ids as Array).duplicate()
	var seen := _until_answered(w, scout, crew, party)
	if not check(int(seen[0]) >= 0, "the crew hits a scout and is answered (last hit t=%d, answer t=%d)" % [int(seen[0]), int(seen[1])]):
		return
	var last := int(seen[0])
	var late: Array = []
	var stale: Array = []
	var after := 0   # ticks stepped more than 60 ticks after the last hit
	for i in 200:
		if not check(w.entities.has(scout) and w.entities.has(crew), "the scout and the crew are still there at tick %d" % w.tick):
			return
		_quiet(w, crew, scout)
		w.step()
		for ev in w.events:
			if String(ev.type) != "ShotFired":
				continue
			if int(ev.get("shooter", -1)) == crew and party.has(int(ev.get("target", -1))):
				last = w.tick   # a stray hit still moves the window
			elif party.has(int(ev.get("shooter", -1))) and int(ev.get("target", -1)) == crew and w.tick - last > ANSWER_TICKS:
				late.append("t=%d shooter=%d (last hit t=%d)" % [w.tick, int(ev.shooter), last])
		if w.tick - last > ANSWER_TICKS + 1:
			after += 1
			for id in party:
				if w.entities.has(int(id)) and int(w.entities[int(id)].get("target", -1)) == crew:
					stale.append("t=%d scout %d" % [w.tick, int(id)])
	check_eq(late, [], "no scout fires at the crew more than %d ticks after the crew's last hit" % ANSWER_TICKS)
	check_eq(stale, [], "no scout keeps the crew as its target once the %d ticks are over" % ANSWER_TICKS)
	check(after >= 60, "the quiet stretch after the window is long enough to count (%d ticks, last hit t=%d, now t=%d)" % [after, last, w.tick])
	# the scout is hit again by something else each tick, which reopens Combat's own return-fire window, and still has the crew as its
	# target: the party's window is over, so the target must go and the crew is not fired at. Combat reads only last_attacker for a scout
	# on hold fire or a move (never `target`), so the target going is what the filter does: it is asserted on the field itself.
	var again: Array = []
	var kept: Array = []
	for i in 30:
		_quiet(w, crew, scout)
		w.entities[scout].target = crew
		w.entities[scout].last_hit_tick = w.tick
		w.entities[scout].erase("last_attacker")
		w.step()
		if w.entities.has(scout) and int(w.entities[scout].get("target", -1)) == crew:
			kept.append("t=%d" % w.tick)
		for ev in w.events:
			if String(ev.type) == "ShotFired" and party.has(int(ev.get("shooter", -1))) and int(ev.get("target", -1)) == crew:
				again.append("t=%d shooter=%d" % [w.tick, int(ev.shooter)])
	check_eq(again, [], "a scout hit by something else with the crew still its target does not fire at the crew (its window is over)")
	check_eq(kept, [], "... and its target is dropped in the tick, whatever Combat's own window says")


## B-214: a scout whose attack order on a crew that never hit it is dropped does not walk after it. Each tick the Machine's own thinking
## sends the first scout after a crew 14 tiles away (outside the carbine's reach, so a kept order means a walk): a move path, then the
## attack order. The dropped order must take the path with it (Movement.stop_path): after the stretch the scout has no path and is not
## moving (mutant R3, `pass` there, leaves "path 1 cells, moving true"). The position bound, 0.3 tiles from its place over 100 ticks (about
## three ticks of a scout's walk), is a second guard: a stale path on a hold-fire scout is not walked (measured), so it alone cannot fail.
func test_b214_a_dropped_attack_on_a_crew_is_not_chased() -> void:
	var got := _scout_on_place()
	if got.is_empty():
		return
	var w: SimWorld = got[0]
	var scout: int = got[1]
	var crew: int = got[2]
	var home := Vector2(w.entities[scout].pos)
	var far := 0.0
	var moved := 0
	for i in 100:
		w.entities[crew].pos = home + Vector2(14.0, 0.0)
		w.cache.erase("sim_index")
		Movement.apply_command(w, {"type": "move", "issuer": int(w.entities[scout].owner), "unit_ids": [scout], "target": Vector2(w.entities[crew].pos)})
		w.entities[scout].order = {"type": "attack", "target_id": crew}
		w.step()
		if not w.entities.has(scout):
			break
		moved += 1
		far = maxf(far, Vector2(w.entities[scout].pos).distance_to(home))
	var kept: Array = w.entities[scout].get("path", [])
	check(kept.is_empty() and not bool(w.entities[scout].get("moving", false)), "the dropped order took its path with it (path %d cells, moving %s)" % [kept.size(), str(w.entities[scout].get("moving", false))])
	check(moved >= 90, "the scout is there for the whole stretch (%d ticks)" % moved)
	check(far <= 0.3, "the scout never leaves its place by more than 0.3 tiles (%.2f)" % far)


## B-215: the party never fires on a building (SLICE2_PLAY step 3). A Machine attack order on a Human A building that is not armed is
## dropped each tick for 600 ticks, with the scout standing 3 tiles from it.
func test_b215_an_attack_order_on_a_building_is_dropped() -> void:
	var got := _scout_on_place()
	if got.is_empty():
		return
	var w: SimWorld = got[0]
	var scout: int = got[1]
	var keys: Array = w.entities.keys()
	keys.sort()
	var target := -1
	for id in keys:
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "building" and int(e.owner) == 0 and String(Content.building(String(e.def)).get("weapon", "")) == "":
			target = int(id)
			break
	if not check(target >= 0, "Human A has a building without a weapon"):
		return
	var shots: Array = []
	var stepped := 0
	for i in 600:
		if not w.entities.has(scout) or not w.entities.has(target):
			break
		w.entities[scout].pos = Vector2(w.entities[target].pos) + Vector2(3.0, 0.0)
		w.cache.erase("sim_index")
		w.entities[scout].order = {"type": "attack", "target_id": target}   # as AiController.think gives it after the tick's systems
		w.step()
		stepped += 1
		for ev in w.events:
			if String(ev.type) == "ShotFired" and int(ev.get("shooter", -1)) == scout and int(ev.get("target", -1)) == target:
				shots.append("t=%d" % w.tick)
	check_eq(shots, [], "the scout never fires at a building without a weapon")
	check(stepped >= 300, "the stretch is long enough to count (%d ticks, the scout and the building both stand)" % stepped)


## B-215: only an armed building (a turret) that hit the party in the last 60 ticks may be fired back at; an unarmed one never.
func test_b215_only_an_armed_building_that_hit_the_party_may_be_answered() -> void:
	var w := _world()
	var turret := w.spawn_building("guard_tower", 0, Vector2i(30, 30), true)
	var depot := w.spawn_building("depot", 0, Vector2i(34, 30), true)
	if not check(turret > 0 and depot > 0 and w.entities.has(turret) and w.entities.has(depot), "a Guard Tower and a Depot of Human A exist"):
		return
	check(String(Content.building("guard_tower").get("weapon", "")) != "", "the Guard Tower has a weapon")
	check(String(Content.building("depot").get("weapon", "")) == "", "the Depot has none")
	check(not Practice13._may_shoot(w, {}, 0, turret), "a turret that has not hit the party is not shot")
	check(Practice13._may_shoot(w, {turret: w.tick}, 0, turret), "a turret that hit the party now is answered")
	check(Practice13._may_shoot(w, {turret: w.tick - ANSWER_TICKS}, 0, turret), "... 60 ticks after the hit still")
	check(not Practice13._may_shoot(w, {turret: w.tick - ANSWER_TICKS - 1}, 0, turret), "... and not 61 ticks after")
	check(not Practice13._may_shoot(w, {}, 0, depot), "a building without a weapon that has not hit the party is not shot")
	check(Practice13._may_shoot(w, {depot: w.tick}, 0, depot), "A57(c): a building recorded as having hit the party is answered, armed by Content or not")
	check(not Practice13._may_shoot(w, {depot: w.tick - ANSWER_TICKS - 1}, 0, depot), "... but only inside the window")
	check(Practice13._may_shoot(w, {}, 1, depot), "a building of the Machine's own side is not shielded")


## B-216 + B-226: every Human A building (and the shared ones) with a fire source counts as armed. Expected comes from Combat.stats, the turret
## defs' own t7 / t71 / ciws7 blocks and the `strike` block (Strikes hits with the battery as shooter), not the one `weapon` key, and the Human A
## set is also pinned by name (21 armed: the 19 a_* turret ones, a_cruise_battery and guard_tower), so the check cannot agree with a wrong rule.
## A57(c): the answer follows the record, not the class. Each def run through _may_shoot as a Human A building that hit the party now is
## answered, whatever it is; before any hit none is shot.
const HUMAN_A_ARMED := ["a_atgm_bunker", "a_coastal_battery", "a_cruise_battery", "a_g71_flak", "a_g71_hpm", "a_g71_laser_ciws", "a_g71_rotary_rail",
	"a_howitzer_pit", "a_laser_ciws", "a_popup_turret", "a_sam_site", "a_t7_autocannon", "a_t7_automortar", "a_t7_emp", "a_t7_hmg_nest", "a_t7_hulldown",
	"a_t7_microwave", "a_t7_railgun", "a_t7_thermite", "a_wall_tower", "guard_tower"]


func test_b216_every_armed_human_a_building_is_classed_armed_and_a_recorded_hit_is_answered() -> void:
	var w := _world()
	var ids: Array = Content.ids("buildings")
	ids.sort()
	var armed_a: Array = []
	var seen := 0
	var next := -7000
	for def in ids:
		var d: Dictionary = Content.building(String(def))
		var fac := String(d.get("faction", "shared"))
		if fac != "human_a" and fac != "shared":
			continue
		next -= 1
		var e := {"id": next, "kind": "building", "def": String(def), "owner": 0}
		w.entities[next] = e
		var fires: bool = String(SimWorld.Combat.stats(e).weapon) != "" or d.has("t7") or d.has("t71") or d.has("ciws7") or d.has("strike")
		var armed: bool = Practice13._armed_building(e)
		if armed != fires:
			check(false, "%s: the content says fires=%s, _armed_building=%s" % [def, str(fires), str(armed)])
		check(Practice13._may_shoot(w, {next: w.tick}, 0, next), "%s: a recorded hit on the party is answered" % def)
		check(not Practice13._may_shoot(w, {}, 0, next), "%s: not shot before it hits" % def)
		w.entities.erase(next)
		seen += 1
		if fac == "human_a" and armed:
			armed_a.append(String(def))
	check(seen > 60, "the table covers every Human A and shared building (%d)" % seen)
	check_eq(armed_a, HUMAN_A_ARMED, "the Human A buildings with a fire source")
	check(Content.building("a_cruise_battery").has("strike") and String(Content.building("a_cruise_battery").get("weapon", "")) == "", "a_cruise_battery fires only through a strike block")
	for def in ["guard_tower", "a_t7_hmg_nest", "a_g71_flak"]:
		check(Content.building(def).has("t7") or Content.building(def).has("t71") or String(Content.building(def).get("weapon", "")) != "", "%s is armed in Content" % def)
	for def in ["depot", "a_fob", "a_field_farm", "barracks"]:
		var id := w.spawn_building(def, 0, Vector2i(30, 30), true)
		if id > 0 and w.entities.has(id):
			check(not Practice13._armed_building(w.entities[id]), "%s has no fire source" % def)
			check(not Practice13._may_shoot(w, {}, 0, id), "%s is never started on" % def)
			w.entities.erase(id)


## B-226, live: a_cruise_battery of Human A (fire source: a `strike` block only) lands a cruise shot beside a scout through Strikes._shots_step ->
## _impact -> Damage.apply_hit with the battery as shooter. `_hits` records the battery in s2.hit_by; the scout keeps it as last_attacker through
## _hold_fire and fires back at it within the window (A57c). A Depot beside it gets no record and is never shot.
func test_b226_a_cruise_battery_strike_that_hits_a_scout_is_recorded_and_answered() -> void:
	var got := _scout_on_place()
	if got.is_empty():
		return
	var w: SimWorld = got[0]
	var scout: int = got[1]
	var s2: Dictionary = w.sys_state.network13.practice.s2
	var at := Vector2(w.entities[scout].pos)
	var bat := w.spawn_building("a_cruise_battery", 0, Vector2i(int(at.x) + 3, int(at.y)), true)
	var depot := w.spawn_building("depot", 0, Vector2i(int(at.x) - 3, int(at.y)), true)
	if not check(bat > 0 and depot > 0 and w.entities.has(bat) and w.entities.has(depot), "the battery and a Depot stand beside the scout"):
		return
	check(not Practice13._may_shoot(w, {}, 0, bat), "the battery is not shot before it hits")
	SimWorld.Strikes._launch_shot(w, w.entities[bat], at, "cruise", 5, "g6_cruise_warhead")
	var recorded := -1
	var kept := -1
	var answers: Array = []
	var depot_shots: Array = []
	var depot_hits := false
	for i in 300:
		if not w.entities.has(scout) or not w.entities.has(bat):
			break
		w.entities[scout].pos = at
		SimWorld.HotState.touch(w, scout)
		w.entities[scout].hp = float(Content.unit(String(w.entities[scout].def)).get("hp", 100)) * 100.0
		w.step()
		var hb: Dictionary = s2.get("hit_by", {})
		if recorded < 0 and hb.has(bat):
			recorded = w.tick
		if recorded >= 0 and kept < 0 and int(w.entities[scout].get("last_attacker", -1)) == bat:
			kept = w.tick
		depot_hits = depot_hits or hb.has(depot)
		for ev in w.events:
			if String(ev.type) != "ShotFired":
				continue
			if int(ev.get("shooter", -1)) == scout and int(ev.get("target", -1)) == bat:
				answers.append(w.tick)
			elif int(ev.get("shooter", -1)) == scout and int(ev.get("target", -1)) == depot:
				depot_shots.append(w.tick)
		if not answers.is_empty():
			break
	check(recorded >= 0, "the battery's strike hit on the scout is recorded in s2.hit_by")
	check(kept >= 0, "the scout still has the battery as last_attacker after _hold_fire")
	check(not answers.is_empty(), "the scout answers the battery within the window")
	check(not depot_hits, "the Depot has no hit record")
	check_eq(depot_shots, [], "the scout never fires at the Depot")


## B-216 + B-217, live: an a_t7 turret of Human A (its weapon is in the t7 block, Content's `weapon` is empty) stands 3 tiles from a scout. It
## hits the scout through Damage.apply_hit; `_hits` records the building in s2.hit_by (a real record, not a hand-made dict); the scout's
## last_attacker is not erased by `_hold_fire`; and the scout fires back at the turret within the 60 ticks. A Depot beside it never gets a
## record and is never shot.
func test_b216_an_a_t7_turret_that_hits_a_scout_is_answered_and_recorded() -> void:
	var got := _scout_on_place()
	if got.is_empty():
		return
	var w: SimWorld = got[0]
	var scout: int = got[1]
	var s2: Dictionary = w.sys_state.network13.practice.s2
	var at := Vector2(w.entities[scout].pos)
	check(String(Content.building("a_t7_hmg_nest").get("weapon", "")) == "", "the HMG nest has no `weapon` key (its gun is in t7)")
	var turret := w.spawn_building("a_t7_hmg_nest", 0, Vector2i(int(at.x) + 3, int(at.y)), true)
	var depot := w.spawn_building("depot", 0, Vector2i(int(at.x) - 3, int(at.y)), true)
	if not check(turret > 0 and depot > 0 and w.entities.has(turret) and w.entities.has(depot), "the nest and a Depot stand beside the scout"):
		return
	var recorded := -1
	var kept := -1
	var answers: Array = []
	var depot_shots: Array = []
	var depot_hits := false
	for i in 300:
		if not w.entities.has(scout) or not w.entities.has(turret):
			break
		w.entities[scout].pos = at   # the Machine's own thinking would move it; keep it where the nest can see it
		SimWorld.HotState.touch(w, scout)
		w.entities[scout].hp = float(Content.unit(String(w.entities[scout].def)).get("hp", 100)) * 100.0
		w.step()
		var hb: Dictionary = s2.get("hit_by", {})
		if recorded < 0 and hb.has(turret):
			recorded = w.tick
		if recorded >= 0 and kept < 0 and int(w.entities[scout].get("last_attacker", -1)) == turret:
			kept = w.tick
		depot_hits = depot_hits or hb.has(depot)
		for ev in w.events:
			if String(ev.type) != "ShotFired":
				continue
			if int(ev.get("shooter", -1)) == scout and int(ev.get("target", -1)) == turret:
				answers.append(w.tick)
			elif int(ev.get("shooter", -1)) == scout and int(ev.get("target", -1)) == depot:
				depot_shots.append(w.tick)
		if not answers.is_empty():
			break
	check(recorded >= 0, "the turret's hit on the scout is recorded in s2.hit_by (through _hits)")
	check(kept >= 0, "the scout still has the turret as last_attacker after _hold_fire")
	check(not answers.is_empty(), "the scout answers the turret within the window")
	check(not depot_hits, "the Depot has no hit record")
	check_eq(depot_shots, [], "the scout never fires at the Depot")


# ---------------------------------------------------------------- B-168: a save from before fix round 3
## A57a: a save from 828118944 holds only these keys in practice.s2 (revb5: RUN/evidence/s2/revb5-oldsave-timing.log).
const OLD_S2 := ["raid", "ids", "at", "home", "cell", "cut", "left"]


## Taken while the party walks in (sent) or out (leaving), an old save loads and plays on: the party walks home, every scout is removed
## out of Human A's sight, and the raid is over.
func test_b168_an_old_save_with_the_party_out_loads_and_plays_on() -> void:
	for state in ["sent", "leaving"]:
		_old_save(state)


func _old_save(state: String) -> void:
	var w := _world()
	var both := _bunkers(w)
	var why := "an old save taken while %s" % state
	if not _do(w, _cmd("network13_keep", both[1], {"key": "fuel", "amount": 200, "source": int(both[0].id)}), "keep 200 fuel at Bunker 2"):
		return
	var s2: Dictionary = w.sys_state.network13.practice.s2
	if not _until(w, func(): return String(s2.raid) == state and w.tick - int(s2.get("at", w.tick)) >= 30, 1500, "the raid to be %s" % state):
		return
	var party: Array = (s2.ids as Array).duplicate()
	check_eq(party.size(), Practice13.RAID_UNITS, "%s: the party is out" % why)
	for key in s2.keys():
		if not OLD_S2.has(key):
			s2.erase(key)
	var l := SimWorld.from_dict(w.to_dict().duplicate(true))
	var ls2: Dictionary = l.sys_state.network13.practice.s2
	check_eq(ls2.keys().filter(func(k): return not OLD_S2.has(k)), [], "%s: the loaded s2 has only the old keys" % why)
	var last := {}   # scout id: seen by Human A on its last tick in the world (not counted for a scout killed in a fight)
	for i in 1500:
		l.step()
		for ev in l.events:
			if String(ev.type) == "EntityDestroyed" and party.has(int(ev.get("id", -1))):
				last.erase(int(ev.id))
				party.erase(int(ev.id))
		for id in party:
			if l.entities.has(int(id)):
				last[id] = l.is_visible(0, Vector2(l.entities[int(id)].pos))
		if String(ls2.raid) == "done":
			break
	check_eq(String(ls2.raid), "done", "%s: the raid plays on to its end (%s)" % [why, str(ls2)])
	check_eq(party.filter(func(id): return l.entities.has(int(id))).size(), 0, "%s: every scout has left the map" % why)
	check_eq(last.values().filter(func(v): return v).size(), 0, "%s: no scout is removed in Human A's sight (%s)" % [why, str(last)])
	check_eq(int(ls2.get("stuck", 0)), 0, "%s: none was removed where it stood" % why)


# ---------------------------------------------------------------- B-170: a late party
## A57c: A55d after the party is sent. Held at its map edge (as a slow walk would keep it) until the carrier is in the link, the party is
## too late to cut ahead of it: it does not cut this trip, walks home and is removed unseen, and the goods arrive.
func test_b170_a_late_party_does_not_cut() -> void:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var net: Dictionary = w.sys_state.network13
	var link: Dictionary = net.links.values()[0]
	var s2: Dictionary = net.practice.s2
	var fuel_before := _total(w, "fuel")
	if not _do(w, _cmd("network13_keep", b, {"key": "fuel", "amount": 200, "source": int(a.id)}), "keep 200 fuel at Bunker 2"):
		return
	if not _until(w, func(): return String(s2.raid) == "sent", 300, "the party to be sent"):
		return
	var party: Array = (s2.ids as Array).duplicate()
	var hold := {}
	for id in party:
		hold[id] = Vector2(w.entities[int(id)].pos)
	var in_link := func(): return net.trips.values().any(func(t): return String(t.get("kind", "")) == "carrier" and String(t.phase) == "in_link")
	for i in 1500:   # held at the edge cell
		if in_link.call():
			break
		for id in party:
			if w.entities.has(int(id)):
				w.entities[int(id)].pos = hold[id]
		w.cache.erase("sim_index")
		w.step()
	if not check(in_link.call(), "the carrier drives into the link while the party is held back"):
		return
	var lost: Array = []
	var cut := false
	var last := {}
	var rearm: Array = []   # [s2.raid, the leave's keys still held] on the tick the last scout has gone
	for i in 2500:
		w.step()
		for ev in w.events:
			if String(ev.type) in ["Network13UnitsLost", "Network13LinkCut"]:
				lost.append("%s t=%d" % [ev.type, w.tick])
		cut = cut or String(link.state) != "open"
		for id in party:
			if w.entities.has(int(id)):
				last[id] = w.is_visible(0, Vector2(w.entities[int(id)].pos))
		if rearm.is_empty() and party.all(func(id): return not w.entities.has(int(id))):
			rearm = [String(s2.raid), ["again", "seen", "cut", "left", "via", "out", "bent", "all"].filter(func(k): return s2.has(k))]
		if net.trips.is_empty() and party.all(func(id): return not w.entities.has(int(id))):
			break
	check(not cut, "B-170: the late party does not cut the link (%s)" % str(link.get("cut", {})))
	check_eq(lost, [], "no link cut and no carrier lost")
	check_eq(party.filter(func(id): return w.entities.has(int(id))).size(), 0, "the party has left the map")
	check_eq(last.values().filter(func(v): return v).size(), 0, "no scout is removed in Human A's sight (%s)" % str(last))
	check_eq((s2.get("skip", []) as Array).size(), 1, "the trip was let through (%s)" % str(s2.get("skip", [])))
	check_eq(rearm, ["armed", []], "B-170: once the party is home the raid is armed again for the next trip with goods, the leave's keys cleared")
	check_eq(String(s2.raid), "armed", "the raid still waits for a next trip with goods (the late trip is skipped)")
	check(net.trips.is_empty(), "the trip is over")
	check_eq(Stock13.stock_of(w, b, "fuel"), 200, "the goods arrived at Bunker 2")
	check_eq(_total(w, "fuel"), fuel_before, "no fuel was lost")


## B-153: an empty carrier on its way through the link to load at the far end is not raided; the raid waits for a carrier with goods.
func test_b153_an_empty_carrier_is_not_raided() -> void:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var net: Dictionary = w.sys_state.network13
	w.credit(0, {"ammo": 100}, "network13_practice")
	Stock13.put(w, b, "ammo", 100)
	if not _do(w, _cmd("network13_keep", a, {"key": "ammo", "amount": Stock13.stock_of(w, a, "ammo") + 100, "source": int(b.id)}), "keep 100 more ammo at Bunker 1 from Bunker 2"):
		return
	var empty_in_link := func(): return net.trips.values().any(func(t): return String(t.get("kind", "")) == "carrier" and String(t.phase) == "in_link")
	if not _until(w, empty_in_link, 1500, "the empty carrier to drive into the link"):
		return
	var trip: Dictionary = net.trips.values().filter(func(t): return String(t.get("kind", "")) == "carrier")[0]
	check(SimWorld.Network13.Trips13.goods_of(SimWorld.Network13.Trips13.carrier_unit(w, trip)).is_empty(), "the carrier drives in empty")
	check_eq(String(net.practice.s2.raid), "armed", "no raid is planned for an empty carrier")
	check_eq((net.practice.s2.ids as Array).size(), 0, "and no party is sent")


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
