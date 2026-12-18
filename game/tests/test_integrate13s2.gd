extends "res://tests/test_base.gd"
## G13 slice 2 INTEGRATE (s2-int): the committed slice 2 pieces reach play. Freight13 loads at Stock13's speed (D9), every bay
## validator asks FullFloor13.fits (D11 w2), a parked vehicle stands at its full-floor bay, a damaged vehicle sent to a bunker goes
## to its workshop or its repair queue (D11), a raid destroys a carrier through Trips13.destroy_in_link (A43), infantry walk off
## the stair landing of a full Storage, and a full floor has no G12 partition walls.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Transport = preload("res://sim/systems/transport.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FT = preload("res://sim/systems/floor_types13.gd")
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")

const LEVIATHAN := "a_mb_leviathan"
const CARRIER := "a_g13_carrier"
const LENGTH := 20


# ---------------------------------------------------------------- helpers
func _entrance(w: SimWorld, fid := 0) -> Dictionary:
	w.factions[fid].stage = 10
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10, 12, 14]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
				Understrike.setup_practice(w, e)
				return e
	return {}


func _park(w: SimWorld, entrance: Dictionary, floor: Dictionary, def := "ifv", hp_part := 2) -> Dictionary:
	var vid := w.spawn_unit(def, int(entrance.owner), entrance.pos)
	var unit: Dictionary = w.entities[vid]
	unit.hp = float(unit.max_hp) / hp_part
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	w.entities.erase(vid)
	Transport._invalidate(w)
	Understrike._track(w, entrance)
	return unit


## A full workshop on B1 whose IFVs stand only in the bays `keep` (0-based); B2 and B3 hold two IFVs each (no bay free).
func _split(keep: Array) -> Dictionary:
	var w := make_world({"network13": true})
	var e := _entrance(w)
	if e.is_empty():
		return {}
	var shop: Dictionary = e.understrike_floors[0]
	shop.vehicles = []
	shop.room.full13 = "workshop"
	var units: Array = []
	for i in 4:
		units.append(_park(w, e, shop))
	FullFloor13.sync_bays(shop)
	for i in 4:
		if not keep.has(i):
			shop.vehicles.erase(units[i])
	FullFloor13.sync_bays(shop)
	for k in [1, 2]:
		e.understrike_floors[k].vehicles = []
		for j in 2:
			_park(w, e, e.understrike_floors[k])
	return {"w": w, "e": e, "shop": shop}


# ---------------------------------------------------------------- 1: freight loads at Stock13's speed
## Two bunkers of side 0 (B3 Storage, portal on B1, nothing parked) and an open link; a carrier on A's B1.
func _pair(full_storage: bool) -> Dictionary:
	var w := make_world({"network13": true, "seed": 1})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	w.factions[0].stage = 10
	var bs: Array = []
	for ring in [4, 6, 8, 10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if bs.size() >= 2 or not Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				continue
			var ok := true
			for o in bs:
				ok = ok and absi(cell.x - o.cell.x) + absi(cell.y - o.cell.y) >= 9
			if ok:
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
				Understrike.setup_practice(w, e)
				e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
				e.understrike_floors[0].vehicles = []
				e.portal = Links13.build_portal_now(w, e, e.understrike_floors[0], 3)
				bs.append(e)
	if bs.size() < 2 or int(bs[0].portal) < 0 or int(bs[1].portal) < 0:
		return {}
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in LENGTH + 1:
		cells.append(Vector2i(i, 0))
	var pa := int(bs[0].portal)
	var pb := int(bs[1].portal)
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": LENGTH, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	if full_storage:
		bs[0].understrike_floors[2].room.full13 = "storage"
	var carrier := Understrike.park_practice_vehicle(w, bs[0], bs[0].understrike_floors[0], CARRIER)
	return {"w": w, "a": bs[0], "b": bs[1], "carrier": carrier}


## The load wait of one real 400-fuel shipment A -> B: the first ship.ticks Freight13 sets at arrived_source.
func _load_wait(full_storage: bool) -> int:
	var s := _pair(full_storage)
	if not check(not s.is_empty() and not s.carrier.is_empty(), "two bunkers, a link and a carrier"):
		return -1
	var w: SimWorld = s.w
	w.factions[0].stock["fuel"] = int(w.factions[0].stock.get("fuel", 0)) + 400
	check_eq(Stock13.put(w, s.a, "fuel", 400), 400, "400 fuel stored at A")
	var cmd := {"type": "network13_ship", "issuer": 0, "building_id": int(s.a.id), "to_bunker": int(s.b.id), "key": "fuel", "pallets": 16}
	if not check_eq(rejected_reason(do_cmd(w, 0, cmd)), "", "Ship 1 Load accepted"):
		return -1
	for i in 3000:
		w.step()
		for sid in w.sys_state.network13.get("shipments", {}):
			var t := int(w.sys_state.network13.shipments[sid].get("ticks", 0))
			if t > 0:
				return t
	return -1


func test_freight_load_ticks_are_stock13s() -> void:
	var s := _pair(true)
	if not check(not s.is_empty(), "two bunkers"):
		return
	check_eq(Freight13.load_ticks(s.w, s.a, 400), Stock13.load_ticks(s.w, s.a, 400), "full Storage: Freight13 = Stock13 (staged)")
	check_eq(Freight13.load_ticks(s.w, s.b, 400), Stock13.load_ticks(s.w, s.b, 400), "small Storage: Freight13 = Stock13 (picking)")
	check_eq(Freight13.load_ticks(s.w, s.a, 0), 0, "nothing to move: 0")
	var full := _load_wait(true)
	var small := _load_wait(false)
	print("  load wait of 400 fuel in a real trip: full Storage %d ticks, small %d ticks" % [full, small])
	check_eq(full, 100, "a full Storage stages a load in load_ticks_staged = 100 ticks")
	check_eq(small, 16 * 20, "a small Storage picks 16 pallets at 20 ticks")
	var big := Stock13.load_ticks(s.w, s.b, Freight13.load_max())
	print("  a full carrier load (%d goods): picking %d ticks, staged 100: %.1fx" % [Freight13.load_max(), big, float(big) / 100.0])


# ---------------------------------------------------------------- 2: every bay validator asks FullFloor13.fits
func test_two_bay_vehicle_refused_on_a_split() -> void:
	var s := _split([0, 2])
	if not check(not s.is_empty(), "a bunker site"):
		return
	var w: SimWorld = s.w
	var e: Dictionary = s.e
	var shop: Dictionary = s.shop
	check_eq(Understrike.bays_used(shop) + 2 <= Floor11.arrival_bays(shop), true, "by count two bays are free (bays 2 and 4)")
	check(not FullFloor13.fits(shop, 2), "but not adjacent")
	check(Understrike.borer_workshop(e, 2).is_empty(), "borer_workshop: no 2-bay workshop (production holds NO_WORKSHOP_BAY)")
	check(not Understrike.borer_workshop(e, 1).is_empty(), "a 1-bay borer still fits")
	check(Understrike.park_practice_vehicle(w, e, shop, LEVIATHAN).is_empty(), "park_practice_vehicle refuses the Leviathan")
	var lev: Dictionary = w.entities[w.spawn_unit(LEVIATHAN, 0, e.pos)]
	check(Trips13._pick_bay(e, int(shop.id), 2, false).is_empty(), "Trips13._pick_bay: no floor for 2 bays")
	check(Network13.bay_refusal(w, int(e.id), int(shop.id), lev) != "", "Network13.bay_refusal refuses: %s" % Network13.bay_refusal(w, int(e.id), int(shop.id), lev))
	var t := _split([2, 3])
	check(not Understrike.borer_workshop(t.e, 2).is_empty(), "bays 1+2 free: the 2-bay borer has its workshop")
	var lev2: Dictionary = t.w.entities[t.w.spawn_unit(LEVIATHAN, 0, t.e.pos)]
	check_eq(Network13.bay_refusal(t.w, int(t.e.id), int(t.shop.id), lev2), "", "bay_refusal: it fits")
	check(not Understrike.park_practice_vehicle(t.w, t.e, t.shop, LEVIATHAN).is_empty(), "and the Leviathan parks")


func test_g12_floors_count_as_before() -> void:
	for on in [false, true]:
		var w := make_world({"network13": on})
		var e := _entrance(w)
		if not check(not e.is_empty(), "a bunker site"):
			return
		var shop: Dictionary = e.understrike_floors[0]
		for n in 3:
			shop.vehicles = []
			for j in n:
				_park(w, e, shop)
			for size in [1, 2]:
				var old: bool = Understrike.bays_used(shop) + Floor11.reserved_bays(shop) + size <= Floor11.arrival_bays(shop)
				check_eq(FullFloor13.fits(shop, size), old, "G13 %s, %d parked, size %d: fits = the G12 count" % [on, n, size])
				check_eq(not Understrike.borer_workshop(e, size).is_empty(), old, "borer_workshop as G12 (%s, %d, %d)" % [on, n, size])


# ---------------------------------------------------------------- 3: a parked vehicle stands at its bay
func test_home_on_a_full_floor_is_the_bay_spot() -> void:
	var s := _split([2, 3])
	if not check(not s.is_empty(), "a bunker site"):
		return
	var lev := _park(s.w, s.e, s.shop, LEVIATHAN)
	FullFloor13.sync_bays(s.shop)
	check_eq(FullFloor13.bay_of(s.shop, lev), 0, "the Leviathan takes bays 1+2")
	var pts: Array = FullFloor13.bay_points(s.shop)
	check_eq(Floor11._home(s.e, s.shop, lev, 0), (pts[0] + pts[1]) / 2.0, "_home: across its two bays")
	for unit in s.shop.vehicles:
		check_eq(Floor11._home(s.e, s.shop, unit, 0), FullFloor13.bay_spot(s.shop, unit), "_home = bay_spot for unit %d" % int(unit.id))
	var w := make_world({"network13": false})
	var e := _entrance(w)
	var g12: Dictionary = e.understrike_floors[0]
	for i in (g12.get("vehicles", []) as Array).size():
		check_eq(Floor11._home(e, g12, g12.vehicles[i], 0), Floor11.BAYS[i % 2] + Vector2(0, float(i / 2) * 1.2), "G12 bay %d" % i)


# ---------------------------------------------------------------- 4: a damaged vehicle sent to a bunker goes to its workshop
func _send_pair() -> Dictionary:
	var s := _pair(false)
	if s.is_empty():
		return {}
	var b: Dictionary = s.b
	b.understrike_floors[1].room = {"id": s.w._new_id(), "type": "workshop", "remaining_ticks": 0, "full13": "workshop"}
	b.understrike_floors[1].vehicles = []
	s.ifv = _park(s.w, s.a, s.a.understrike_floors[0])
	return s


func _send(s: Dictionary) -> Dictionary:
	var cmd := {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(s.a.id), "vehicle_id": int(s.ifv.id), "to_bunker": int(s.b.id)}
	var events := do_cmd(s.w, 0, cmd)   # the send is applied in this step; its events are gone after the next
	check_eq(rejected_reason(events), "", "send accepted")
	s.w.step()
	s.events = events + s.w.events
	var trips: Dictionary = s.w.sys_state.network13.trips
	for tid in trips:   # trip.unit is filled only in the link; unit_id names the vehicle from the send on
		if int(trips[tid].get("unit_id", -1)) == int(s.ifv.id):
			return trips[tid]
	return {}


func test_damaged_vehicle_sent_to_the_full_workshop() -> void:
	var s := _send_pair()
	if not check(not s.is_empty(), "two bunkers"):
		return
	var trip := _send(s)
	check_eq(int(trip.get("reserve", {}).get("floor_id", -1)), int(s.b.understrike_floors[1].id), "the bay is held on B's full workshop (B2), not the portal floor")


func test_damaged_vehicle_queues_and_is_lifted_in() -> void:
	var s := _send_pair()
	if not check(not s.is_empty(), "two bunkers"):
		return
	var w: SimWorld = s.w
	var shop: Dictionary = s.b.understrike_floors[1]
	var parked: Array = []
	for i in 4:
		parked.append(_park(w, s.b, shop))
	_park(w, s.b, s.b.understrike_floors[0])
	_park(w, s.b, s.b.understrike_floors[0])   # B1 small workshop: both bays taken
	var trip := _send(s)
	check_eq(int(trip.get("reserve", {}).get("floor_id", -1)), int(s.b.understrike_floors[2].id), "workshops full: a bay elsewhere (B3)")
	check_eq(shop.room.get("queue13", []), [int(s.ifv.id)], "and it joins the full workshop's queue")
	check_eq((s.events as Array).filter(func(x): return String(x.type) == "Network13RepairQueued").size(), 1, "Network13RepairQueued once")
	shop.vehicles.erase(parked[1])
	Understrike._track(w, s.b)
	var moved := -1
	for i in 4000:
		w.step()
		if shop.vehicles.has(s.ifv):
			moved = i
			break
	check(moved >= 0, "sent -> queued -> lifted into the freed bay (%d ticks)" % moved)
	check(not shop.room.has("queue13"), "the queue is empty")
	check_eq(Network13.count_check(w), [] as Array[String], "count_check")


# ---------------------------------------------------------------- 5: A43 destroy_in_link, LOOT_TICKS vs CUT_WAIT_TICKS
func _raid_world(faction: String) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = faction
	c.sides[1].ai = true
	c.network13 = true
	var w := SimWorld.new_match(c)
	w.ai_state[1].next_think_tick = 1 << 40
	w.factions[0].stock["fuel"] = 5000
	return w


func _raid_bunker(w: SimWorld) -> Dictionary:
	var e := _entrance(w, 0)
	if e.is_empty():
		return e
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	return e


func _raid_cell(w: SimWorld, i: int) -> Vector2i:
	var n := mini(60, int(w.map.w) - 8)
	return Vector2i(int(w.map.w) / 2 - n / 2 + i, int(w.map.h) / 2)


## A loaded carrier A -> B held in the link by a raid's own sabotage cut, in game order (A48a): three raiders of side 1 stand
## at cell x; Raids13's scan finds them and writes the raid record, its first hit SABOTAGE_TICKS later cuts the link at x,
## and the carrier, which drove on meanwhile, holds `ahead` cells short of x. x is chosen from the carrier's step so that
## the hold lands there; the setup checks that it did. Nothing in network13.link_raids is written by hand.
func _held_carrier(w: SimWorld, ahead: int) -> Dictionary:
	var a := _raid_bunker(w)
	var b := _raid_bunker(w)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	var net: Dictionary = w.sys_state.network13
	var n := mini(60, int(w.map.w) - 8)
	var lid := w._new_id()
	var cells: Array = []
	for i in n + 1:
		cells.append(_raid_cell(w, i))
	net.links[lid] = {"id": lid, "owner": 0, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": n, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], CARRIER)
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	if carrier.is_empty() or ifv.is_empty():
		return {}
	(a.understrike_floors[0].vehicles as Array).erase(ifv)
	carrier.cargo = {"goods": {"fuel": 200}, "vehicle": ifv}
	var cmd := {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(a.id), "vehicle_id": int(carrier.id), "to_bunker": int(b.id)}
	if not check_eq(rejected_reason(do_cmd(w, 0, cmd)), "", "carrier send accepted"):
		return {}
	var trip: Dictionary = {}
	for i in 1500:
		w.step()
		for tid in net.trips:
			trip = net.trips[tid]
		if not trip.is_empty() and String(trip.phase) == "in_link" and int(trip.pos) >= 1000:
			break
	if trip.is_empty() or String(trip.phase) != "in_link":
		return {}
	# Systems see the new tick inside step (world.gd step: tick += 1 first); Trips13 moves before Raids13 cuts.
	var scan := w.tick + 1
	while scan % Raids13.RAID_SCAN_TICKS != lid % Raids13.RAID_SCAN_TICKS:
		scan += 1
	var cut_tick := scan + Raids13.SABOTAGE_TICKS
	var held := (int(trip.pos) + (cut_tick - w.tick) * int(trip.step)) / 1000
	var x := held + ahead
	if not check(x <= n - 2, "the raid cell %d lies inside the link (%d cells)" % [x, n]):
		return {}
	net.seen = {1: {lid: w.tick}}   # side 1 has found the link (signature rules are test_raids13's)
	var def: String = w.units_of(1)[0].def
	for k in 3:
		w.spawn_unit(def, 1, Vector2(_raid_cell(w, x)) + Vector2(0.5, 0.5) + Vector2(0.0, [1.0, -1.0, 2.0][k]))
	while w.tick < cut_tick:
		w.step()
	var rec: Dictionary = net.get("link_raids", {}).get(lid, {})
	check_eq([int(rec.get("since", -1)), int(rec.get("cell", -1))], [scan, x], "Raids13 found the raid at its scan tick, at cell x")
	check_eq(int(net.links[lid].get("cut", {}).get("at", -1)), x, "its first hit cut the link at x")
	w.step()
	check(String(trip.phase) == "held" and int(trip.pos) / 1000 == held, "the carrier holds %d cells short of the cut (cell %d, got %d)" % [ahead, held, int(trip.pos) / 1000])
	return {"carrier": carrier, "ifv": ifv, "trip": trip, "x": x, "hold": w.tick, "cut": cut_tick, "lid": lid}


func test_machine_raid_names_its_cause() -> void:
	var w := _raid_world("machine")
	var s := _held_carrier(w, 1)
	if not check(not s.is_empty(), "a held carrier"):
		return
	var lost: Array = []
	for i in Raids13.LOOT_TICKS + 40:
		w.step()
		lost.append_array(w.events.filter(func(ev): return String(ev.type) == "Network13UnitsLost"))
	check_eq(lost.size(), 1, "one UnitsLost")
	check(not lost.is_empty() and String(lost[0].cause) == Trips13.RAID_CAUSE, "UnitsLost names the raid cause: %s" % [lost[0].get("cause", "") if not lost.is_empty() else ""])
	check(not lost.is_empty() and int(lost[0].count) == 2 and lost[0].get("goods_lost", {}) == {"fuel": 200}, "count 2 and the goods")
	check(not w.entities.has(int(s.carrier.id)) and not w.entities.has(int(s.ifv.id)), "carrier and passenger destroyed")
	check_eq(Network13.count_check(w), [] as Array[String], "count_check")
	var line: Dictionary = NetworkPage13.alert(w, lost[0], 0) if not lost.is_empty() else {}
	check(String(line.get("text", "")).ends_with("lost (destroyed by a raid in the link)."), "A48e: the Network page says it plainly: %s" % line.get("text", ""))
	check(not String(line.get("text", "")).contains("network13"), "never the raw cause id")
	var src := FileAccess.get_file_as_string("res://sim/systems/raids13.gd")
	for name in ["_strand", "_relink", "_in_lk", "_set_cargo", "_leg_link"]:
		check(not src.contains("Trips13.%s(" % name), "raids13.gd calls no private Trips13.%s" % name)


## D12 rule (stated, A48a): Raids13 counts LOOT_TICKS from the first Raids13 tick at which it has the raid record AND the carrier
## is within LOOT_CELLS of the raid cell, and forgets the carrier when it leaves reach; a cut holds a trip CUT_WAIT_TICKS
## (from the cut tick: Links13.cut holds the trips ahead) before it turns back. A raid cuts the link only with its own record in place, so a carrier
## held in reach of its raid's cut has been counted since the cut tick at the latest: with LOOT_TICKS <= CUT_WAIT_TICKS it is
## looted (Human B) or destroyed (Machine) no later than the tick it would turn back. One held out of reach (more than
## LOOT_CELLS short of the cut) is never counted while it waits and drives away when it turns back: it is looted only if it
## was in reach LOOT_TICKS ticks in a row, i.e. never. Both outcomes are the same on every run.
func test_loot_ticks_margin_against_cut_wait() -> void:
	check(Raids13.LOOT_TICKS <= Trips13._rule("CUT_WAIT_TICKS"), "LOOT_TICKS %d <= CUT_WAIT_TICKS %d" % [Raids13.LOOT_TICKS, Trips13._rule("CUT_WAIT_TICKS")])
	for ahead in [1, Raids13.LOOT_CELLS]:
		var w := _raid_world("human_b")
		var s := _held_carrier(w, ahead)
		if not check(not s.is_empty(), "a held carrier (%d short)" % ahead):
			return
		var wait_until := int(s.trip.wait_until)
		check_eq(wait_until, int(s.cut) + Trips13._rule("CUT_WAIT_TICKS"), "held from the cut tick (Links13.cut holds the trips ahead)")
		var at := -1
		for i in Raids13.LOOT_TICKS + 60:
			w.step()
			if w.events.any(func(ev): return String(ev.type) == "Network13CargoLooted"):
				at = w.tick
				break
		check(at >= 0 and at <= wait_until, "raid at the cut, %d short: looted at tick %d, no later than the turn back at %d" % [ahead, at, wait_until])
	var logs: Array = []
	for run in 2:
		var w2 := _raid_world("human_b")
		var t := _held_carrier(w2, Raids13.LOOT_CELLS + 1)
		if not check(not t.is_empty(), "a held carrier (out of reach)"):
			return
		var streak := 0
		var best := 0
		var looted := -1
		for i in Trips13._rule("CUT_WAIT_TICKS") + 400:
			w2.step()
			var trip: Dictionary = w2.sys_state.network13.trips.get(int(t.trip.id), {})
			var reach := not trip.is_empty() and String(trip.get("phase", "")) in Trips13.LINK_PHASES \
				and absi(int(trip.pos) / 1000 - int(t.x)) <= Raids13.LOOT_CELLS
			streak = streak + 1 if reach else 0
			best = maxi(best, streak)
			if looted < 0 and w2.events.any(func(ev): return String(ev.type) == "Network13CargoLooted"):
				looted = w2.tick
		check_eq(looted >= 0, best >= Raids13.LOOT_TICKS, "out of reach: looted (%s) iff in reach %d ticks in a row (best %d)" % [looted >= 0, Raids13.LOOT_TICKS, best])
		logs.append([looted, best])
	check_eq(logs[0], logs[1], "the same outcome on both runs: %s" % str(logs[0]))


# ---------------------------------------------------------------- 6: the stair landing of a full Storage
func test_full_storage_stair_landing_reaches_the_hall() -> void:
	var w := make_world({"network13": true})
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor: Dictionary = e.understrike_floors[2]
	floor.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0, "full13": "storage"}
	floor.vehicles = []
	var path := Floor11.find_path(floor, Floor11.STAIR_LANDING, Vector2(12.5, 5.5))
	check(not path.is_empty(), "from the stair landing to the hall: %d steps" % path.size())
	check(not Floor11.find_path(floor, Vector2(12.5, 5.5), Floor11.STAIR_LANDING).is_empty(), "and back")
	var blocked: Dictionary = Floor11._blocked_cells(floor)
	var aisle: Array = FT.stair_aisle("storage")
	for c in FT.blocked_cells("storage"):
		if blocked.has(c) == aisle.has(c):
			check(false, "A48c: manifest cell %s blocked unless in the stair aisle" % str(c))
			return
	for c in aisle:
		check(Floor11.walkable(floor, c) and not blocked.has(c), "stair aisle %s walkable on foot, not in _blocked_cells" % str(c))
		var drive := Floor11.find_path(floor, Vector2(12.5, 5.5), Vector2(c) + Vector2(0.5, 0.5), true)   # find_path stops a vehicle short
		check(not drive.is_empty() and not aisle.has(Vector2i(floori(drive.back().x), floori(drive.back().y))) \
			and drive.all(func(p): return not aisle.has(Vector2i(floori(p.x), floori(p.y)))), "no vehicle into the foot-only aisle %s" % str(c))


# ---------------------------------------------------------------- 7: no G12 partition walls on a full floor
func test_full_floor_has_no_g12_partitions() -> void:
	var w := make_world({"network13": true})
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor: Dictionary = e.understrike_floors[0]
	floor.vehicles = []
	var across := [[Vector2(14.5, 6.5), Vector2(14.5, 7.5)], [Vector2(6.5, 8.5), Vector2(7.5, 8.5)]]
	for pair in across:
		check(Floor11.find_path(floor, pair[0], pair[1]).size() > 1, "small workshop: the G12 wall between %s and %s" % [pair[0], pair[1]])
	floor.room.full13 = "workshop"
	for pair in across:
		check_eq(Floor11.find_path(floor, pair[0], pair[1]).size(), 1, "full workshop: one step across the hall %s -> %s" % [pair[0], pair[1]])
	check(not Floor11.find_path(floor, Vector2(2.5, 6.5), Vector2(18.5, 8.5)).is_empty(), "across the whole hall")


# ---------------------------------------------------------------- A48b: a lockdown on a full floor closes its back-room doors
func test_lockdown_on_a_full_floor_seals_the_back_rooms() -> void:
	var w := make_world({"network13": true})
	var e := _entrance(w)
	if not check(not e.is_empty(), "a bunker site"):
		return
	var floor: Dictionary = e.understrike_floors[2]
	floor.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0, "full13": "storage"}
	floor.vehicles = []
	var hall := Vector2i(10, 0)
	var back := Vector2i(10, -1)   # the dust plant corridor of the approved Storage layout
	check_eq(FT.back_room_at("storage", back), "dust plant corridor", "a back-room cell behind the north wall")
	var g: Dictionary = Floor11._grid(floor)
	g.open[back] = true
	g.doors[back] = true
	check(Floor11._cross(g, hall, back, false) and Floor11._cross(g, back, hall, false), "open blast doors: the hall reaches the back room")
	check(not Floor11._cross(g, hall, back, true) and not Floor11._cross(g, back, hall, true), "lockdown: the door to the back room is sealed")
	check(Floor11._cross(g, Vector2i(9, 8), Vector2i(9, 9), true), "the hall itself has no G12 partition to seal")
	floor.lockdown = true
	check(not Floor11.find_path(floor, Vector2(2.5, 6.5), Vector2(18.5, 5.5)).is_empty(), "locked full floor: the hall stays one open space")
	var sq := {"id": 990001, "ufp": Vector2(12.5, 9.5)}
	floor.vehicles = [sq]
	check(Floor11.sealed_units(e, floor).is_empty(), "a vehicle in the hall is not sealed in (the G12 module room is gone)")
	sq.ufp = Vector2(10.5, -1.5)
	check_eq(Floor11.sealed_units(e, floor).size(), 1, "one standing in a back room is")
	var g12: Dictionary = e.understrike_floors[1]
	g12.lockdown = true
	g12.vehicles = [{"id": 990002, "ufp": Vector2(12.5, 9.5)}]
	check_eq(Floor11.sealed_units(e, g12).size(), 1, "a G12 floor: the module room is sealed as before")
	floor.vehicles = []
	g12.vehicles = []


# ---------------------------------------------------------------- A48d: trips13's over-full checks ask FullFloor13.fits
func test_over_full_uses_fits_on_full_floors() -> void:
	var s := _split([0, 2])
	if not check(not s.is_empty(), "a bunker site"):
		return
	var shop: Dictionary = s.shop
	check(not Trips13._over_full(shop), "two IFVs in bays 1 and 3: not over full")
	shop.net13_reserved = {7: 2}
	check(Floor11.reserved_bays(shop) + Understrike.bays_used(shop) <= Floor11.arrival_bays(shop), "by count a 2-bay hold still fits")
	check(Trips13._over_full(shop), "but no two adjacent bays are free: over full (FullFloor13.fits)")
	shop.net13_reserved = {7: 1, 8: 1}
	check(not Trips13._over_full(shop), "two 1-bay holds fit")
	shop.erase("net13_reserved")
	var g12: Dictionary = s.e.understrike_floors[1]
	check_eq(Trips13._over_full(g12), Trips13._staying_bays(g12) + Floor11.reserved_bays(g12) > Floor11.arrival_bays(g12), "a G12 floor counts as before")


# ---------------------------------------------------------------- the lift-arrival bay check (understrike11 _lift_reserve)
## A cabin travelling down to B2 with two IFVs loses power at depth 1.2: the reserve takes it to the nearest landing that can
## unload both. B1 is a full workshop with one free bay (by FullFloor13.fits_units it cannot take two), so it is B2.
func test_lift_reserve_unloads_only_where_the_units_fit() -> void:
	for free in [1, 2]:
		var s := _split([0, 1, 2] if free == 1 else [0, 1])
		if not check(not s.is_empty(), "a bunker site"):
			return
		var w: SimWorld = s.w
		var e: Dictionary = s.e
		var floors: Array = e.understrike_floors
		floors[1].vehicles = []
		var units: Array = []
		for i in 2:
			units.append(w.entities[w.spawn_unit("ifv", 0, e.pos)])
		var travel := Understrike.TRAVEL_TICKS
		e.understrike_lift = {"phase": "travelling", "up": false, "floor_id": int(floors[1].id), "units": units, "ticks": travel * 2 / 5,
			"travel": travel, "outage": Understrike.RESERVE_DELAY}
		check(Understrike._lift_reserve(w, e), "the reserve drives the cabin (%d free on B1)" % free)
		var want: int = int(floors[1].id) if free == 1 else int(floors[0].id)
		check_eq(int(e.understrike_lift.floor_id), want, "%d free bays on the full B1: unloads at %s" % [free, "B2" if free == 1 else "B1"])
		check_eq(FullFloor13.fits_units(floors[0], units), free == 2, "fits_units(B1, both IFVs)")


# ---------------------------------------------------------------- a real production queue of a Leviathan
func test_leviathan_production_waits_for_two_adjacent_bays() -> void:
	var s := _split([0, 2])
	if not check(not s.is_empty(), "a bunker site"):
		return
	var w: SimWorld = s.w
	var e: Dictionary = s.e
	var shop: Dictionary = s.shop
	w.factions[0].unlimited = true   # the cost and the supply cap are not under test
	w.factions[0].pop_cap_floor = 999
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "queue_unit", "issuer": 0, "building_id": int(e.id), "item": LEVIATHAN})), "", "Leviathan queued at the bunker")
	if not check_eq((e.queue as Array).size(), 1, "one in the queue"):
		return
	w.run_ticks(40)
	check_eq(String(e.status), "NO_WORKSHOP_BAY", "bays 2 and 4 free but not adjacent: production waits")
	check_eq(float(e.queue[0].progress), 0.0, "and does not advance")
	shop.vehicles.erase(shop.vehicles[1])   # bay 3 frees: bays 2-4 are free, 2+3 adjacent
	Understrike._track(w, e)
	var lev: Dictionary = {}
	for i in 1600:
		w.step()
		for v in shop.get("vehicles", []):
			if String(v.def) == LEVIATHAN:
				lev = v
		if not lev.is_empty():
			break
	if not check(not lev.is_empty(), "the Leviathan is built and parks in the full workshop (status %s)" % String(e.status)):
		return
	FullFloor13.sync_bays(shop)
	check_eq(FullFloor13.bay_of(shop, lev), 1, "in bays 2+3")
