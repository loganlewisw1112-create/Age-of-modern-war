extends "res://tests/rail13_base.gd"
## G13 slice 4 LOG-04: the hub joins links; the station is a dig-zone wing at one place whose shaft must be clear.


func _plan(e: Dictionary, floor: int, extra := {}) -> Dictionary:
	return _cmd("understrike_plan", e, {"floor_id": int(e.understrike_floors[floor].id), "kind": "wing", "template": "station", "x": -6, "y": 3}.merged(extra, true))


func test_station_is_dug_paid_and_opened() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	check_eq(w.preview_command(_plan(e, 0, {"y": 4})), "Place the station against the west wall, right beside the main lift.", "one place only")
	var timber := int(w.factions[0].stock.timber)
	if not _ok(w, _plan(e, 0), "dig a station"):
		return
	check(timber - int(w.factions[0].stock.timber) >= 150, "a quarter of its credits in timber")
	check_eq(w.preview_command(_plan(e, 1)), "This bunker already has a station.", "one a bunker, also while it is dug")
	var evs := _run(w, 6000, func(): return w.sys_state.rail13.stations.has(int(e.id)))
	check_eq(_count(evs, "Rail13StationBuilt"), 1, "opened once")
	check(w.sys_state.rail13.lifts.has(int(e.id)), "with its freight lift")
	check_eq(w.sys_state.network13.bunkers[int(e.id)].shafts.size(), 1, "and its shaft")
	_books_ok()


func test_shaft_and_wings_keep_clear_of_each_other() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_station(w, e, 1)
	check_eq(w.preview_command(_cmd("understrike_plan", e, {"floor_id": int(e.understrike_floors[0].id), "kind": "corridor", "cells": [Vector2i(-1, 4), Vector2i(-2, 4)]})),
		"The freight lift's shaft runs here.", "nothing is dug in the shaft on B1")
	var w2 := _world()
	var e2: Dictionary = _bunkers(w2, 1)[0]
	_ok(w2, _cmd("understrike_plan", e2, {"floor_id": int(e2.understrike_floors[0].id), "kind": "corridor", "cells": [Vector2i(-1, 4), Vector2i(-2, 4)]}), "a corridor on B1")
	check(w2.preview_command(_plan(e2, 1)).begins_with("The freight lift's shaft would cut the corridor on B1"), "then no station below it: %s" % w2.preview_command(_plan(e2, 1)))


func test_hub_order_refusals_cost_and_opening() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var hub := func(i): return _cmd("rail13_hub", e, {"floor_id": int(e.understrike_floors[i].id)})
	check_eq(w.preview_command(hub.call(0)), "A hub needs a whole floor: this one already has a room.", "a room stands there")
	e.understrike_floors.append(Understrike._new_floor(w, e, 4, Understrike.rock_at(w, e.cell, 4)))
	var tank := _park(w, e, "mbt", 3)
	check_eq(w.preview_command(hub.call(3)), "Move the vehicles off this floor first: a hub has no parking.", "vehicles")
	e.understrike_floors[3].vehicles.erase(tank)
	check_eq(int(C4.HUB_FLOOR.cost.timber) * 4, int(C4.HUB_FLOOR.cost.credits), "a quarter of its credits in timber")
	_ok(w, hub.call(3), "build a hub")
	var evs := _run(w, 1600, func(): return Rail13.hub_open(w, int(e.id)))
	check_eq(_count(evs, "Rail13HubBuilt"), 1, "opened once")
	check_eq(Understrike.room_def("hub").name, "Transport hub", "the screens find its name")
	check_eq(SimWorld.FullFloor13.FloorTypes13.table_errors(SimWorld.FullFloor13.FloorTypes13.TYPES), [], "the floor table is sound")
	_books_ok()


## A - B - C: without a hub in B no train passes; with one it runs through, also when B has no station.
func test_trains_pass_only_through_a_hub() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1])
	_link(w, bs[1], bs[2])
	_station(w, bs[0])
	_station(w, bs[2])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	check_eq(Trips13.find_route(w, int(bs[0].id), int(bs[2].id), "rail"), [], "no rail way")
	check_eq(Trips13.find_route(w, int(bs[0].id), int(bs[2].id)).size(), 2, "the road goes through")
	_hub(w, bs[1])
	check_eq(Trips13.find_route(w, int(bs[0].id), int(bs[2].id), "rail").size(), 2, "with a hub it does")
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[2].id)}), "ship to C")
	var evs := _run(w, 3000, func(): return String(train.state) == "idle" and Stock13.stock_of(w, bs[2], "ore") == 100)
	check_eq(_count(evs, "Network13ShipmentDelivered"), 1, "delivered at C")
	check_eq(int(train.at), int(bs[0].id), "home")
	_books_ok()


## A station takes the links on its own floor only; a hub brings it all of them.
func test_station_on_another_floor_needs_a_hub() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1])
	_station(w, bs[0])
	_station(w, bs[1], 1)
	check_eq(Trips13.find_route(w, int(bs[0].id), int(bs[1].id), "rail"), [], "the link comes in on B1, the station is on B2")
	_hub(w, bs[1])
	check_eq(Trips13.find_route(w, int(bs[0].id), int(bs[1].id), "rail").size(), 1, "the hub joins them")


## The hub stops working while the train is on its way: it stands or backs out, and goes on when the hub is back.
func test_hub_shut_ahead() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	var first := _link(w, bs[0], bs[1], 40)
	_link(w, bs[1], bs[2])
	_station(w, bs[0])
	_station(w, bs[2])
	_hub(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[2].id)}), "ship to C")
	_run(w, 1000, func(): return int(train.lk) == first)
	var floor: Dictionary = bs[1].understrike_floors[3]
	var type: String = floor.room.type
	floor.room.type = "closed"
	_run(w, 400)
	check(String(train.reason).begins_with("Waiting outside"), "it says so: %s" % train.reason)
	floor.room.type = type
	Rail13._finish_hub(w, bs[1], floor)
	_run(w, 2000, func(): return Stock13.stock_of(w, bs[2], "ore") == 100)
	check_eq(Stock13.stock_of(w, bs[2], "ore"), 100, "delivered in the end")
	_books_ok()


func test_station_fill_in_and_hub_clear_wait_for_the_train() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var st := _station(w, e)
	_train(w, e, FREIGHT)
	var fill := _cmd("network13_fill_work", e, {"floor_id": int(st.floor_id), "work_id": int(st.work)})
	check(w.preview_command(fill).begins_with("A train belongs here"), "refused: %s" % w.preview_command(fill))
	_ok(w, {"type": "rail13_order", "issuer": 0, "train_id": int(st.home), "order": "scrap"}, "scrap the train")
	_ok(w, fill, "fill the station in")
	check(w.sys_state.rail13.stations.is_empty() and w.sys_state.rail13.lifts.is_empty(), "station and lift gone")
	check_eq(w.sys_state.network13.bunkers[int(e.id)].shafts, [], "and the shaft")
	_hub(w, e)
	_ok(w, _cmd("network13_clear_module", e, {"floor_id": int(e.understrike_floors[3].id)}), "clear the empty hub")
	_run(w, 21)
	check(w.sys_state.rail13.hubs.is_empty(), "the hub is forgotten")
	_books_ok()
