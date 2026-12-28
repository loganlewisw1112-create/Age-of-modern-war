extends "res://tests/rail13_base.gd"
## G13 slice 4 LOG-03: track, trains, goods and vehicles by rail, cuts, losses.


func test_off_without_the_rule() -> void:
	var w := _world({"rail13": false})
	var bs := _bunkers(w, 1)
	check(not w.sys_state.has("rail13"), "no state")
	check_eq(w.preview_command(_cmd("rail13_train", bs[0], {"train": FREIGHT})), Rail13.NOT_ON, "refused")
	check(w.preview_command(_cmd("understrike_plan", bs[0], {"floor_id": int(bs[0].understrike_floors[0].id), "kind": "wing", "template": "station", "x": -6, "y": 3})) != "", "no station without the rule")
	var c := SimWorld.default_config()
	c.rail13 = true
	check_eq(SimWorld.validate_config(c), "rail13 needs network13.", "the rule needs the network")


func test_lay_pays_tile_by_tile_and_relays_only_the_cut() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 10, false)
	var ore := int(w.factions[0].stock.ore)
	if not _ok(w, _cmd("rail13_lay", bs[0], {"link_id": lid}), "lay rail"):
		return
	check_eq(w.preview_command(_cmd("rail13_lay", bs[0], {"link_id": lid})), "Crews are already laying track in this link.", "once")
	var track: Dictionary = w.sys_state.rail13.tracks[lid]
	var evs := _run(w, 400, func(): return Rail13.whole(track))
	check_eq(_count(evs, "Rail13TrackLaid"), 1, "laid once")
	check_eq(ore - int(w.factions[0].stock.ore), 50, "10 tiles, 5 ore each")
	check_eq(w.preview_command(_cmd("rail13_lay", bs[0], {"link_id": lid})), "This link already has a whole track.", "whole")
	check(not Rail13.damage_track(w, lid, 4, 100), "100 of 150 hp: it holds")
	check(Rail13.damage_track(w, lid, 4, 100), "200: cut")
	check_eq(track.cut, [4], "that tile only")
	ore = int(w.factions[0].stock.ore)
	_ok(w, _cmd("rail13_lay", bs[1], {"link_id": lid}), "relay from the other end")
	_run(w, 60, func(): return Rail13.whole(track))
	check(Rail13.whole(track), "whole again")
	check_eq(ore - int(w.factions[0].stock.ore), 5, "one tile paid")
	Rail13.cut_track(w, lid, [2, 6, 7], "sabotage")
	_ok(w, _cmd("rail13_lay", bs[1], {"link_id": lid}), "relay three")
	_run(w, 120, func(): return Rail13.whole(track))
	check_eq(ore - int(w.factions[0].stock.ore), 20, "three more tiles paid")
	_books_ok()


## The end the first tiles were laid from stays on the record when the other end goes on; a save from before the field plays on without it.
func test_a_track_remembers_the_end_it_was_begun_from() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 10, false)
	_ok(w, _cmd("rail13_lay", bs[1], {"link_id": lid}), "lay from the far end")
	var track: Dictionary = w.sys_state.rail13.tracks[lid]
	_run(w, 2000, func(): return int(track.done) >= 2)
	track.laying = false
	_ok(w, _cmd("rail13_lay", bs[0], {"link_id": lid}), "the other end goes on")
	check_eq([int(track.start), int(track.from)], [int(bs[1].id), int(bs[0].id)], "begun from one end, laid from the other")
	var old := w.to_dict().duplicate(true)
	old.sys_state.rail13.tracks[lid].erase("start")
	var back := SimWorld.from_dict(old)
	var done := int(track.done)
	_run(back, 2000, func(): return int(back.sys_state.rail13.tracks[lid].done) > done)
	check(int(back.sys_state.rail13.tracks[lid].done) > done and not back.sys_state.rail13.tracks[lid].has("start"), "an older save lays on")


func test_lay_refusals_and_pause() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	var lid := _link(w, bs[0], bs[1], 10, false)
	check_eq(w.preview_command(_cmd("rail13_lay", bs[2], {"link_id": lid})), "This link does not end at this bunker.", "other bunker")
	check_eq(w.preview_command(_cmd("rail13_lay", bs[0], {"link_id": lid, "kind": "steam"})), "Choose a kind of track.", "unknown kind")
	w.factions[0].stage = 7
	check_eq(w.preview_command(_cmd("rail13_lay", bs[0], {"link_id": lid})), "Reach Stage 8 first.", "stage")
	w.factions[0].stage = 10
	_ok(w, _cmd("rail13_lay", bs[0], {"link_id": lid}), "lay")
	_run(w, 60)
	Links13.cut(w, lid, "cave_in", 1)
	_run(w, 40)
	var track: Dictionary = w.sys_state.rail13.tracks[lid]
	check(String(track.pause).begins_with("Paused: the link is blocked"), "says why it waits: %s" % track.pause)
	check((track.cut as Array).has(1), "the cave-in cut the laid tile under it")
	_books_ok()


## The whole goods trip; one routing code: a standing order moved by a train.
func test_standing_order_by_train() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1])
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 300)
	var ledger := int(w.factions[0].stock.ore)
	_ok(w, _cmd("network13_keep", bs[1], {"key": "ore", "amount": 200, "source": int(bs[0].id)}), "keep 200 ore")
	var evs := _run(w, 3000, func(): return Stock13.stock_of(w, bs[1], "ore") >= 200 and String(train.state) == "idle")
	for type in ["Network13ShipmentStarted", "Network13ShipmentLoaded", "Network13ShipmentDelivered"]:
		check_eq(_count(evs, type), 1, type + " once")
	check_eq(Stock13.stock_of(w, bs[1], "ore"), 200, "delivered")
	check_eq(Stock13.stock_of(w, bs[0], "ore"), 100, "taken from A")
	check_eq(int(w.factions[0].stock.ore), ledger, "the ledger does not change")
	check_eq(int(train.at), int(bs[0].id), "home again")
	check(not w.sys_state.network13.has("shipments"), "the shipment is closed")
	_books_ok()


func test_vehicle_by_rail_and_by_road() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1], 60)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], MOTORAIL)
	var tank := _park(w, bs[0], "mbt")
	var id := int(tank.id)
	_ok(w, _cmd("network13_send_vehicle", bs[0], {"vehicle_id": id, "to_bunker": int(bs[1].id), "by": "rail"}), "send the tank by rail")
	var seen := {}
	var evs := _run(w, 4000, func():
		seen[String(train.state)] = true
		return _on_floor(bs[1], id) >= 0 and String(train.state) == "idle")
	check(seen.has("boarding") and seen.has("run"), "it boarded and rode: %s" % [seen.keys()])
	check_eq(_on_floor(bs[1], id), 0, "on the far station's floor")
	check_eq(_count(evs, "Rail13VehiclesArrived"), 1, "arrival said once")
	check(w.sys_state.network13.trips.is_empty(), "no road trip")
	var back := _cmd("network13_send_vehicle", bs[1], {"vehicle_id": id, "to_bunker": int(bs[0].id), "by": "road"})
	_run(w, 200)
	_ok(w, back, "and back by road")
	check_eq(w.sys_state.network13.trips.size(), 1, "a road trip")
	_books_ok()


func test_oversized_load_is_refused_with_its_measure() -> void:
	check_eq(C4.gauge_error("x", {"x": Vector3(11.0, 4.6, 3.0)}, "Leviathan"), "The Leviathan is 4.6 m wide: a train takes 4.0 m.", "width")
	check_eq(C4.gauge_error("x", {"x": Vector3(14.0, 3.6, 3.0)}, "Crane"), "The Crane is 14.0 m long: a train takes 12.0 m.", "length")
	check_eq(C4.gauge_error("x", {"x": Vector3(11.0, 3.6, 4.1)}, "Mast"), "The Mast is 4.1 m high: a train takes 3.6 m.", "height")
	check(C4.gauge_error("y", {}, "Borer").contains("not been cleared"), "never measured")
	check_eq(C4.gauge_error("mbt", Rail13.Content13.CARRY_MEASURED, "tank"), "", "the main battle tank fits")
	var w := _world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1])
	_station(w, bs[0])
	_station(w, bs[1])
	_train(w, bs[0], MOTORAIL)
	var borer := _park(w, bs[0], "a_mb_leviathan")
	var why := w.preview_command(_cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(borer.id), "to_bunker": int(bs[1].id), "by": "rail"}))
	check(why.contains("cleared for rail") or why.contains("a train takes"), "refused by rail: %s" % why)


func test_cut_ahead_turns_back_and_goes_on_when_relaid() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[1].id)}), "ship")
	_run(w, 1000, func(): return int(train.lk) == lid and int(train.pos) > 8000 and int(train.pos) < 32000)
	Rail13.cut_track(w, lid, [38 if int(train.dir) > 0 else 2], "sabotage")
	_run(w, 400, func(): return String(train.state) == "wait")
	check_eq(int(train.at), int(bs[0].id), "back at its station")
	check(String(train.reason).contains("is cut: relay it"), "and says why: %s" % train.reason)
	check_eq(Trains13.goods_of(train), {"ore": 100}, "its load still aboard")
	_ok(w, _cmd("rail13_lay", bs[0], {"link_id": lid}), "relay")
	_run(w, 1500, func(): return Stock13.stock_of(w, bs[1], "ore") >= 100)
	check_eq(Stock13.stock_of(w, bs[1], "ore"), 100, "delivered once")
	_books_ok()


func test_cut_on_both_sides_stands_still() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	var pool := Stock13.surface_pool(w, 0, "ore")
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[1].id)}), "ship")
	_run(w, 1000, func(): return int(train.lk) == lid and int(train.pos) > 10000 and int(train.pos) < 30000)
	Rail13.cut_track(w, lid, [2, 38], "sabotage")
	var evs := _run(w, 200)
	check_eq(String(train.state), "held", "it stands")
	check_eq(Stock13.surface_pool(w, 0, "ore"), pool, "its load is not on the surface as well")
	check_eq(Stock13._cargoes(w), [{"owner": 0, "goods": {"ore": 100}}], "the stock check sees the load aboard")
	check(String(train.reason).contains("and behind too"), "reason: %s" % train.reason)
	check_eq(_count(evs, "Rail13TrainHeld"), 1, "said once")
	_ok(w, _cmd("rail13_lay", bs[0], {"link_id": lid}), "relay")
	_run(w, 2000, func(): return Stock13.stock_of(w, bs[1], "ore") >= 100)
	check_eq(Stock13.stock_of(w, bs[1], "ore"), 100, "then it delivers")
	_books_ok()


func test_destination_destroyed_brings_the_load_home() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	var ledger := int(w.factions[0].stock.ore)
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[1].id)}), "ship")
	_run(w, 1000, func(): return int(train.lk) == lid and int(train.pos) > 10000 and int(train.pos) < 30000)
	w.destroy(int(bs[1].id), "test")
	_run(w, 1500, func(): return String(train.state) == "idle" and Trains13.goods_of(train).is_empty())
	check_eq(Stock13.stock_of(w, bs[0], "ore"), 100, "the load is back in A")
	check_eq(int(w.factions[0].stock.ore), ledger, "nothing lost")
	_run(w, 40)
	check(not w.sys_state.network13.links.has(lid), "the severed link goes once the train is out")
	check(not w.sys_state.rail13.tracks.has(lid), "and its track")
	_books_ok()


func test_both_ends_destroyed_loses_train_once() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 60)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], MOTORAIL)
	var tank := _park(w, bs[0], "mbt")
	_ok(w, _cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(tank.id), "to_bunker": int(bs[1].id), "by": "rail"}), "send")
	_run(w, 3000, func(): return int(train.lk) == lid and int(train.pos) > 10000 and int(train.pos) < 50000)
	check_eq(Trains13.vehicles_of(train).size(), 1, "the tank is aboard")
	w.destroy(int(bs[0].id), "test")
	w.destroy(int(bs[1].id), "test")
	var evs: Array = w.events.duplicate()
	evs.append_array(_run(w, 60))
	check(w.sys_state.rail13.trains.is_empty(), "the train is gone")
	check_eq(evs.filter(func(ev): return String(ev.type) == "EntityDestroyed" and int(ev.id) == int(tank.id)).size(), 1, "the tank is destroyed with it, once")
	check_eq(_count(evs, "Rail13TrainLost"), 1, "said once")
	_books_ok()


func test_train_orders_and_costs() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1])
	check_eq(w.preview_command(_cmd("rail13_train", bs[0], {"train": FREIGHT})), "Build a rail station in this bunker first.", "no station")
	_station(w, bs[0])
	_station(w, bs[1])
	check_eq(w.preview_command(_cmd("rail13_train", bs[0], {"train": ["freight"]})), "A train has one engine, at its head.", "engine")
	check_eq(w.preview_command(_cmd("rail13_train", bs[0], {"train": ["engine"]})), "Add at least one car behind the engine.", "cars")
	for junk in [null, 3, [4], ["engine", {}], "engine"]:
		check(w.preview_command(_cmd("rail13_train", bs[0], {"train": junk})) != "", "junk refused: %s" % [junk])
	var timber := int(w.factions[0].stock.timber)
	var credits := int(w.factions[0].credits)
	_ok(w, _cmd("rail13_train", bs[0], {"train": FREIGHT}), "make up a train")
	check_eq(timber, int(w.factions[0].stock.timber), "no timber for a train")
	check(credits - int(w.factions[0].credits) >= 700 - 60, "credits paid: %d to %d" % [credits, int(w.factions[0].credits)])
	_run(w, 700, func(): return not w.sys_state.rail13.trains.is_empty())
	check_eq(w.sys_state.rail13.trains.size(), 1, "one train")
	var train: Dictionary = w.sys_state.rail13.trains.values()[0]
	var order := {"type": "rail13_order", "issuer": 0, "train_id": int(train.id)}
	_ok(w, order.merged({"order": "hold"}), "hold")
	check_eq(w.preview_command(order.merged({"order": "hold"})), "It is already on Hold.", "twice")
	_ok(w, order.merged({"order": "go"}), "go")
	_ok(w, order.merged({"order": "home", "bunker_id": int(bs[1].id)}), "a new home")
	_run(w, 600, func(): return int(train.at) == int(bs[1].id) and String(train.state) == "idle")
	check_eq(int(train.at), int(bs[1].id), "it moved there")
	check_eq(int(w.sys_state.rail13.stations[int(bs[0].id)].visitor) + int(w.sys_state.rail13.stations[int(bs[0].id)].home), -2, "its old station is free")
	_ok(w, order.merged({"order": "scrap"}), "scrap")
	check(w.sys_state.rail13.trains.is_empty(), "gone")
	_books_ok()


## Four trains on one line, all sent at once both ways: every load arrives, none waits for ever.
func test_trains_both_ways_never_lock_up() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1])
	_link(w, bs[1], bs[2])
	_hub(w, bs[1])
	for b in bs:
		_station(w, b)
		_train(w, b, FREIGHT)
		_fill(w, b, "ore", 200)
	for pair in [[0, 2], [2, 0], [1, 0]]:
		_ok(w, _cmd("network13_ship", bs[pair[0]], {"key": "ore", "pallets": 4, "to_bunker": int(bs[pair[1]].id)}), "ship %s" % [pair])
	var evs := _run(w, 6000, func(): return not w.sys_state.network13.has("shipments"))
	check_eq(_count(evs, "Network13ShipmentDelivered"), 3, "three deliveries")
	check(not w.sys_state.network13.has("shipments"), "all closed")
	_books_ok()


# ---------------------------------------------------------------- choice, capacity, room
func _pair(w: SimWorld, length := 20) -> Array:
	var bs := _bunkers(w, 2)
	bs.append(_link(w, bs[0], bs[1], length))
	_station(w, bs[0])
	_station(w, bs[1])
	return bs


## Goods: the road when the carrier stands ready and the train would have to come from far; the train for a big load or when no carrier is free.
func test_goods_choose_rail_or_road() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1])
	_link(w, bs[1], bs[2], 60)
	_hub(w, bs[1])
	for b in bs:
		_station(w, b)
	_train(w, bs[2], ["engine", "freight", "freight"])
	_park(w, bs[0], Freight13.CARRIER)
	var from := int(bs[0].id)
	var to := int(bs[1].id)
	check_eq(Trains13.offer_goods(w, 0, from, to, 25), {}, "one pallet, the carrier beside it: by road")
	check_eq(int(Trains13.offer_goods(w, 0, from, to, 1200).get("n", 0)), 1200, "1200 units: by train, all in one go")
	check_eq(int(Trains13.offer_goods(w, 0, from, to, 5000).get("n", 0)), 1200, "never more than its cars hold")
	bs[0].understrike_floors[0].vehicles = []
	check_eq(int(Trains13.offer_goods(w, 0, from, to, 25).get("n", 0)), 25, "no carrier: the train takes even one pallet")


## Vehicles: a short link goes by road, a long one by train, and by train when the road refuses.
func test_vehicles_choose_rail_or_road() -> void:
	for length in [10, 200]:
		var w := _world()
		var bs := _pair(w, length)
		var train := _train(w, bs[0], MOTORAIL)
		var tank := _park(w, bs[0], "mbt")
		_ok(w, _cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(tank.id), "to_bunker": int(bs[1].id)}), "send, %d tiles" % length)
		var by_rail := not (train.job as Dictionary).is_empty()
		check_eq(by_rail, length == 200, "%d tiles by %s" % [length, "rail" if by_rail else "road"])
	var w2 := _world()
	var cs := _pair(w2, 10)
	var train2 := _train(w2, cs[0], MOTORAIL)
	var car := _park(w2, cs[0], "ifv", 2)
	check_eq(Rail13.send_error(w2, _cmd("network13_send_vehicle", cs[0], {"vehicle_id": int(car.id), "to_bunker": int(cs[1].id)}), cs[0], "The portal floor is busy: wait for the vehicle ahead."), "",
		"the road has no room: the train takes it")
	train2.hold = true
	check_eq(Rail13.send_error(w2, _cmd("network13_send_vehicle", cs[0], {"vehicle_id": int(car.id), "to_bunker": int(cs[1].id)}), cs[0], "The road's words."), "The road's words.", "no train: the road's reason stands")


## Two vehicles ordered one after the other share the train; the third is told to wait. The far bays are held for both.
func test_two_vehicles_share_a_train_and_its_bays() -> void:
	var w := _world()
	var bs := _pair(w, 60)
	var train := _train(w, bs[0], MOTORAIL)
	var cars := [_park(w, bs[0], "mbt"), _park(w, bs[0], "ifv"), _park(w, bs[0], "ifv", 2)]
	var send := func(u): return _cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(u.id), "to_bunker": int(bs[1].id), "by": "rail"})
	_ok(w, send.call(cars[0]), "first")
	_ok(w, send.call(cars[1]), "second")
	check_eq(int(train.reserve.bays), 2, "two bays held")
	check(w.preview_command(send.call(cars[2])) != "", "the third waits: %s" % w.preview_command(send.call(cars[2])))
	_run(w, 4000, func(): return _on_floor(bs[1], int(cars[0].id)) == 0 and _on_floor(bs[1], int(cars[1].id)) == 0 and String(train.state) == "idle")
	check_eq(_on_floor(bs[1], int(cars[1].id)), 0, "both arrived")
	check(not train.has("reserve"), "nothing held any more")
	_books_ok()


## A vehicle the player orders elsewhere is not waited for; the train goes home.
func test_a_vehicle_that_does_not_come() -> void:
	var w := _world()
	var bs := _pair(w)
	var train := _train(w, bs[1], MOTORAIL)
	var tank := _park(w, bs[0], "mbt")
	_ok(w, _cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(tank.id), "to_bunker": int(bs[1].id), "by": "rail"}), "send")
	_ok(w, _cmd("understrike_order", bs[0], {"bunker_unit_ids": [int(tank.id)], "order": "stop"}), "stop")
	_run(w, 2500, func(): return (train.job as Dictionary).is_empty() and String(train.state) == "idle")
	check_eq(int(train.at), int(bs[1].id), "home empty")
	check_eq(_on_floor(bs[0], int(tank.id)), 0, "the tank stayed")
	check(not train.has("reserve"), "its bay is free again")
	_books_ok()


## Leviathan and train never share a link.
func test_a_wide_machine_and_a_train_take_turns() -> void:
	var w := _world()
	var bs := _pair(w)
	var lid: int = bs[2]
	var train := _train(w, bs[0], FREIGHT)
	var wide := {"def": "a_mb_leviathan", "id": 1}
	check_eq(Rail13.bays_of(wide), 2, "it takes two bays")
	check(not Rail13.fills(w, lid, wide), "an empty line: it may go in")
	_fill(w, bs[0], "ore", 100)
	w.sys_state.network13.trips[999] = {"id": 999, "unit": wide, "route": [lid], "leg": 0, "phase": "in_link"}
	Trains13.ship_goods(w, 0, -1, int(bs[0].id), int(bs[1].id), "ore", 100)
	train.state = "wait"
	train.leg = "dest"
	Trains13._depart(w, train)
	check(String(train.reason).contains("fills the tunnel"), "the train waits: %s" % train.reason)
	w.sys_state.network13.trips.erase(999)
	Trains13._depart(w, train)
	check_eq(int(train.lk), lid, "then it goes")
	check(Rail13.fills(w, lid, wide), "and the machine waits for the train")
	check(not Rail13.fills(w, lid, {"def": "mbt", "id": 2}), "a tank passes it")


func test_recall_and_hold() -> void:
	var w := _world()
	var bs := _pair(w)
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	var order := {"type": "rail13_order", "issuer": 0, "train_id": int(train.id)}
	check_eq(w.preview_command(order.merged({"order": "recall"})), "It has no job to call off.", "nothing to recall")
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[1].id)}), "ship")
	_ok(w, order.merged({"order": "hold"}), "hold")
	_run(w, 400)
	check_eq(String(train.reason), "On Hold.", "it stands loaded")
	check_eq(int(train.at), int(bs[0].id), "at its platform")
	_ok(w, order.merged({"order": "recall"}), "recall")
	_run(w, 60, func(): return Trains13.goods_of(train).is_empty())
	check_eq(Stock13.stock_of(w, bs[0], "ore"), 100, "its load is back in Storage")
	check(not w.sys_state.network13.has("shipments"), "the shipment is closed")
	for bad in [null, 5, "dance", {}]:
		check_eq(w.preview_command(order.merged({"order": bad})), "This order is not valid.", "junk order %s" % [bad])
	_books_ok()


# ---------------------------------------------------------------- losses and the entry points
func test_damage_armour_and_loot() -> void:
	var w := _world()
	var bs := _pair(w)
	var plain := _train(w, bs[0], FREIGHT)
	var armoured := _train(w, bs[1], ["engine", "armour", "freight"])
	Trains13.damage(w, int(plain.id), 100)
	Trains13.damage(w, int(armoured.id), 100)
	check_eq(int(plain.max_hp) - int(plain.hp), 100, "no armour: all of it")
	check_eq(int(armoured.max_hp) - int(armoured.hp), 80, "one armoured car keeps a fifth off")
	_fill(w, bs[0], "ore", 100)
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[1].id)}), "ship")
	_run(w, 100, func(): return String(plain.state) == "loading")
	var ledger := int(w.factions[0].stock.ore)
	check_eq(Trains13.loot(w, int(plain.id), 1), {"ore": 40}, "forty a good")
	check_eq(ledger - int(w.factions[0].stock.ore), 40, "out of the ledger once")
	_check_books(w)
	ledger = int(w.factions[0].stock.ore)
	check(Trains13.damage(w, int(plain.id), 100000), "destroyed")
	check_eq(ledger - int(w.factions[0].stock.ore), 60, "the rest of its load goes with it")
	check(not w.sys_state.network13.has("shipments"), "its shipment is closed")
	check_eq(int(w.sys_state.rail13.stations[int(bs[0].id)].home), -1, "its berth is free")
	_run(w, 5)
	_books_ok()


## A bunker is destroyed with the train in it: train, load and vehicle go once; a train out on the line finds a new home.
func test_home_destroyed_finds_another() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1])
	var far := _link(w, bs[1], bs[2], 40)
	_hub(w, bs[1])
	for b in bs:
		_station(w, b)
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[2].id)}), "ship to C")
	_run(w, 2000, func(): return int(train.lk) == far)
	w.destroy(int(bs[0].id), "test")
	_run(w, 2500, func(): return String(train.state) == "idle" and int(train.home) >= 0)
	check_eq(Stock13.stock_of(w, bs[2], "ore"), 100, "it still delivered")
	check([int(bs[1].id), int(bs[2].id)].has(int(train.home)), "and has a new home")
	w.destroy(int(train.at), "test")
	_run(w, 3)
	check(w.sys_state.rail13.trains.is_empty(), "that one takes it along")
	_books_ok()


## Units in trains count in the population, and every read is there for the screens and DEF-04.
func test_reads() -> void:
	var w := _world()
	var bs := _pair(w, 60)
	var train := _train(w, bs[0], MOTORAIL)
	var tank := _park(w, bs[0], "mbt")
	_ok(w, _cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(tank.id), "to_bunker": int(bs[1].id), "by": "rail"}), "send")
	_run(w, 3000, func(): return int(train.lk) >= 0 and not Trains13.vehicles_of(train).is_empty())
	var pop := {0: 0, 1: 0}
	Network13.add_transit_population(w, pop)
	check(int(pop[0]) > 0, "the tank aboard counts in the population")
	var before := w.state_hash()
	var page := Rail13.page(w, 0)
	check_eq([page.tracks.size(), page.stations.size(), page.trains.size(), page.lifts.size()], [1, 2, 1, 2], "the page lists them")
	check_eq(page.trains[0].vehicles, ["%s" % Rail13.unit_name(tank)], "and what is aboard")
	var what := Rail13.assets(w, 0).map(func(a): return a.what)
	check_eq(what, ["track", "station", "station", "train"], "assets for DEF-04")
	check(Trains13.pose(w, train).has("pos"), "its place on the line")
	check_eq(w.state_hash(), before, "reading changes nothing")
	check_eq(Rail13.assets(w, 1), [], "the other side has none")


## The hub draws as the plain hall until its picture is there; the floor card names it.
func test_screens_take_a_hub_without_a_picture() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_hub(w, e)
	var floor: Dictionary = e.understrike_floors[3]
	var FFV = load("res://presentation/view/full_floor_view13.gd")
	if FFV.manifest("hub").is_empty():
		check(not FFV.uses(floor, "hall"), "no picture: the plain hall")
	check(str(load("res://presentation/hud/floor_card13.gd").floor_lines(w, e, floor)).contains("Transport hub"), "the card names it")
