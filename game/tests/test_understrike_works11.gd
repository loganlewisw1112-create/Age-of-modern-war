extends "res://tests/test_base.gd"
## G11.1 UNDERSTRIKE expansion works: corridors, wings, dug stairways, faults, the stair collapse and its
## reopen-or-bypass choice, the lift's emergency reserve, Auto Reinforce and loading a G11 save.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")


func _practice(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 8
	w.credit(0, {"credits": 4000, "ore": 1000}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			var bid := w.spawn_building(Understrike.ENTRANCE, 0, cell, true)
			Understrike.setup_practice(w, w.entities[bid])
			w.step()
			return w.entities[bid]
	return {}


func _squad_ids(bunker: Dictionary) -> Array:
	var ids: Array = []
	for u in Understrike.bunked_infantry(bunker):
		ids.append(int(u.id))
	return ids


func _plan(bunker: Dictionary, floor: Dictionary, args: Dictionary) -> Dictionary:
	return {"type": "understrike_plan", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id}.merged(args)


## Geology is seeded, so tests that are not about faults shore every tile of the works on a floor up front.
func _shore(floor: Dictionary) -> void:
	for work in floor.get("works", []):
		work.shored = (work.cells as Array).duplicate()


## Advance the bunker systems alone (the economy recomputes power every full step, which would undo an outage).
func _bunker_ticks(w: SimWorld, n: int) -> void:
	for i in n:
		w.tick += 1
		Understrike.tick(w)
		Floor11.tick(w)


func _credits(w: SimWorld) -> int:
	return int(w.factions[0].credits)


func test_corridor_opens_tile_by_tile() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floor: Dictionary = bunker.understrike_floors[1]   # B2: the rifle squad is stationed here
	var cells := [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3), Vector2i(7, -3)]
	var dig := _plan(bunker, floor, {"kind": "corridor", "cells": cells, "from_hall": true})
	check(w.preview_command(_plan(bunker, floor, {"kind": "corridor", "cells": [Vector2i(6, -3)]})).contains("Start the corridor"),
		"a corridor must start at the hall wall or a passage")
	check(w.preview_command(_plan(bunker, floor, {"kind": "corridor", "cells": [Vector2i(5, 5)]})).contains("behind the two back walls"),
		"corridors cannot be drawn across the hall")
	check(w.preview_command(_plan(bunker, floor, {"kind": "corridor", "cells": [Vector2i(16, -1)]})).contains("behind the two back walls"),
		"the surface-exit tunnel keeps its stretch of wall")
	check(w.preview_command(_plan(bunker, floor, {"kind": "corridor", "cells": [Vector2i(6, -1), Vector2i(7, -2)]})).contains("connected line"),
		"a corridor is one connected line")
	check_eq(w.preview_command(dig), "", "a corridor from the hall wall is a valid plan")
	var before := _credits(w)
	do_cmd(w, 0, dig)
	check_eq(before - _credits(w), 4 * int(Works.CELL_COST.credits), "the plan is paid for once, per tile")
	check(w.preview_command(dig).contains("already here"), "the same rock cannot be planned twice")
	_shore(floor)
	var work: Dictionary = floor.works[0]
	check_eq(work.doors, [Vector2i(6, -1)], "the corridor's first tile is its door in the hall wall")
	check(not Floor11.walkable(floor, Vector2i(6, -1)), "undug rock is not walkable")
	for i in 60:
		if int(work.done) >= 2:
			break
		w.step()
	check(int(work.done) >= 2 and String(work.state) == "digging", "tiles open one at a time while crews dig")
	check(Floor11.walkable(floor, Vector2i(6, -1)) and not Floor11.walkable(floor, Vector2i(7, -3)), "the dug part is walkable, the rest is not")
	w.run_ticks(120)
	check_eq(String(work.state), "done", "the corridor is finished")
	var path := Floor11.find_path(floor, Vector2(9.5, 3.5), Vector2(7.5, -2.5))
	check(not path.is_empty() and (path.back() as Vector2).is_equal_approx(Vector2(7.5, -2.5)), "infantry can path to the end of the corridor")
	check(path.has(Vector2(6.5, -0.5)), "through its door")
	var by_vehicle := Floor11.find_path(floor, Vector2(9.5, 3.5), Vector2(7.5, -2.5), true)
	check(not by_vehicle.is_empty() and (by_vehicle.back() as Vector2).y > 0.0, "vehicles stay out of a foot corridor")
	var squad := Understrike.bunked_infantry(bunker)
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker),
		"order": "move", "floor_id": floor.id, "target_x": 6.5, "target_y": -2.5})
	w.run_ticks(400)
	check(squad.all(func(u): return not u.has("uorder")), "the squad finished its move")
	check(squad.any(func(u): return (u.ufp as Vector2).y < 0.0), "and stands in the corridor")


func test_workshop_wing_services_vehicles_and_adds_a_space() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var floor: Dictionary = floors[2]   # B3 is unfitted: nothing else repairs here
	var ifv: Dictionary = floors[0].vehicles[0]
	floors[0].vehicles.erase(ifv)
	floor.vehicles = [ifv]
	ifv.erase("ufp")
	w.step()
	check(w.preview_command(_plan(bunker, floor, {"kind": "wing", "template": "workshop", "x": 6, "y": -5})).contains("vehicle door"),
		"a Workshop Wing must stand against the hall wall")
	var wing := _plan(bunker, floor, {"kind": "wing", "template": "workshop", "x": 6, "y": -4})
	check_eq(w.preview_command(wing), "", "a Workshop Wing against the wall is a valid plan")
	do_cmd(w, 0, wing)
	_shore(floor)
	var work: Dictionary = floor.works[0]
	check_eq((work.doors as Array).size(), 2, "it gets a two-tile vehicle door")
	check_eq(Floor11.vehicle_capacity(floor), 2, "an unfinished wing adds no space")
	w.run_ticks(360)
	check_eq(String(work.state), "fitting", "the wing is fitted out after the dig")
	w.run_ticks(140)
	check_eq(String(work.state), "done", "the wing is finished")
	check(Understrike.wing_online(floor, "workshop"), "and online")
	check_eq(Floor11.vehicle_capacity(floor), 3, "its service bay is a third vehicle space")
	var hp := float(ifv.hp)
	w.run_ticks(40)
	check_eq(float(ifv.hp), hp, "a vehicle in the hall is not repaired by the wing")
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [int(ifv.id)],
		"order": "move", "floor_id": floor.id, "target_x": 9.7, "target_y": -1.8})
	w.run_ticks(300)
	check(Rect2(Works.rect_of(work)).has_point(ifv.ufp), "the IFV drove into the service bay")
	check(float(ifv.hp) > hp, "and is being repaired there")
	# other wings: a Barracks Wing rests infantry, a Security Junction seals the floor when a raid arrives
	var rest := {"id": 9001, "kind": "wing", "template": "barracks", "origin": Vector2i(-5, 6), "size": Vector2i(4, 4),
		"cells": [], "doors": [], "done": 0, "state": "done"}
	floors[1].works = [rest]
	var soldier: Dictionary = Understrike.bunked_infantry(bunker)[0]
	soldier.hp = float(soldier.max_hp) * 0.5
	soldier.ufp = Vector2(-3.5, 8.5)
	w.run_ticks(20)
	check(float(soldier.hp) > float(soldier.max_hp) * 0.5, "infantry standing in a Barracks Wing recover")
	floors[1].works.append({"id": 9002, "kind": "wing", "template": "security", "origin": Vector2i(3, -3), "size": Vector2i(3, 3),
		"cells": [], "doors": [], "done": 0, "state": "done"})
	floors[1].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	w.step()
	check(Floor11.locked(floors[1]) and bool(floors[1].get("lock_auto", false)), "a Security Junction seals its floor's blast doors on contact")


func test_lift_weight_three_light_or_two_heavy() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var owner := int(bunker.owner)
	var light: Array = [floors[0].vehicles[0]]
	floors[0].vehicles.clear()
	for def in ["ifv", "ifv", "mbt", "mbt"]:
		var id := w.spawn_unit(def, owner, bunker.pos)
		light.append(w.entities[id])
		w.entities.erase(id)
	SimWorld.Transport._invalidate(w)
	var heavy: Array = light.slice(3)
	light = light.slice(0, 3)
	check_eq(Floor11._weight(light[0]), 2, "an IFV is a light load")
	check_eq(Floor11._weight(heavy[0]), 3, "a main battle tank is a heavy load")
	# a finished Workshop Wing on B1 and B3 gives each a third space
	for i in [0, 2]:
		floors[i].works = [{"id": 9100 + i, "kind": "wing", "template": "workshop", "origin": Vector2i(6, -4), "size": Vector2i(5, 4),
			"cells": [], "doors": [], "done": 0, "state": "done"}]
	floors[2].vehicles = light.duplicate()
	w.step()
	for u in light:
		Floor11._queue_transfer(bunker, u, int(floors[2].id), int(floors[0].id))
	w.step()
	check_eq((bunker.understrike_transfer.unit_ids as Array).size(), 3, "three light vehicles ride one trip to a floor with three spaces")
	w.run_ticks(200)
	check_eq((floors[0].vehicles as Array).size(), 3, "and park there")
	floors[2].vehicles = heavy.duplicate()
	floors[1].works = floors[0].works.duplicate(true)
	var third: Dictionary = light[0]
	floors[0].vehicles.erase(third)
	floors[2].vehicles.append(third)
	third.erase("ufp")
	w.step()
	for u in heavy + [third]:
		Floor11._queue_transfer(bunker, u, int(floors[2].id), int(floors[1].id))
	w.step()
	check_eq(bunker.understrike_transfer.unit_ids, [int(heavy[0].id), int(heavy[1].id)], "two heavy vehicles fill the deck")
	check_eq(int(bunker.understrike_transfer_queue[0].id), int(third.id), "the light vehicle behind them waits for the next trip")


func _first_fault(w: SimWorld, bunker: Dictionary) -> Dictionary:
	var floors: Array = bunker.understrike_floors
	for floor in floors:
		for x in range(0, Works.NORTH_MAX_X + 1):
			var column: Array = []
			for y in range(-1, -Works.REACH - 1, -1):
				var c := Vector2i(x, y)
				if not Works.diggable(c):
					break
				column.append(c)
				if Works.cell_rock(w, bunker, floor, c) == "fault":
					return {"floor": floor, "cells": column}
	return {}


func test_fault_pauses_only_its_branch() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var found := _first_fault(w, bunker)
	if not check(not found.is_empty(), "the practice bunker has a fault somewhere in its north zones"):
		return
	var floor: Dictionary = found.floor
	var cells: Array = found.cells
	var fault: Vector2i = cells.back()
	do_cmd(w, 0, _plan(bunker, floor, {"kind": "corridor", "cells": cells, "from_hall": true}))
	var branch: Dictionary = floor.works[0]
	# a second corridor in the west zone, well away from the first
	do_cmd(w, 0, _plan(bunker, floor, {"kind": "corridor", "cells": [Vector2i(-1, 6), Vector2i(-2, 6), Vector2i(-3, 6)], "from_hall": true}))
	var other: Dictionary = floor.works[1]
	other.shored = (other.cells as Array).duplicate()
	w.run_ticks(cells.size() * 24 + 10)
	check_eq(String(branch.state), "fault", "crews stop when they reach the fault")
	check_eq(int(branch.done), cells.size() - 1, "everything before it is dug")
	check_eq(branch.fault, fault, "the work records where")
	check((floor.get("faults", []) as Array).has(fault), "and the floor remembers the fault")
	check_eq(String(other.state), "done", "the other corridor carried on and finished")
	var approve := {"type": "understrike_work_decision", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id,
		"work_id": branch.id, "choice": "approve"}
	check_eq(w.preview_command(approve), "", "shoring can be approved")
	var before := _credits(w)
	do_cmd(w, 0, approve)
	check_eq(before - _credits(w), int(Works.SHORING_COST.credits), "shoring costs extra")
	w.run_ticks(int(Works.DIG_TICKS.fault) + 10)
	check_eq(String(branch.state), "done", "and the corridor finishes through the fault")
	# the other choice: withdraw the plan; a later plan through the known fault includes the shoring
	var w2 := make_world()
	var bunker2 := _practice(w2)
	var floor2: Dictionary = bunker2.understrike_floors[bunker.understrike_floors.find(floor)]
	var dig2 := _plan(bunker2, floor2, {"kind": "corridor", "cells": cells, "from_hall": true})
	do_cmd(w2, 0, dig2)
	w2.run_ticks(cells.size() * 24 + 10)
	var branch2: Dictionary = floor2.works[0] if not (floor2.get("works", []) as Array).is_empty() else {}
	if not check_eq(String(branch2.get("state", "")), "fault", "the same fault stops the same plan in a second match"):
		return
	before = _credits(w2)
	do_cmd(w2, 0, {"type": "understrike_work_decision", "issuer": 0, "building_id": bunker2.id, "floor_id": floor2.id,
		"work_id": branch2.id, "choice": "cancel"})
	check_eq(_credits(w2) - before, int(Works.CELL_COST.credits), "withdrawing refunds the undug tile")
	if cells.size() > 1:
		check_eq(String(branch2.state), "done", "what was dug stays as a passage")
		check_eq((branch2.cells as Array).size(), cells.size() - 1, "without the fault tile")
	var retry := Works.plan(w2, bunker2, floor2, {"kind": "corridor", "cells": [fault], "from_hall": true})
	check_eq(String(retry.error), "", "the fault tile can be planned again")
	check_eq(int(retry.cost.credits), int(Works.CELL_COST.credits) + int(Works.SHORING_COST.credits), "with the shoring in the price")


func test_dug_stairway_links_floors() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var stair := _plan(bunker, floors[1], {"kind": "stair", "x": -4, "y": 8})
	check(w.preview_command(_plan(bunker, floors[2], {"kind": "stair", "x": -4, "y": 8})).contains("floor below"),
		"a stairway needs a floor below it")
	check_eq(w.preview_command(stair), "", "a stairway from B2 to B3 is a valid plan")
	do_cmd(w, 0, stair)
	_shore(floors[1])
	_shore(floors[2])
	var top: Dictionary = floors[1].works[0]
	var foot: Dictionary = floors[2].works[0]
	check_eq(String(foot.kind), "foot", "the floor below gets the foot of the stairway")
	check_eq(top.doors, [Vector2i(-1, 9)], "an access corridor reaches the hall wall")
	check_eq(foot.doors, [Vector2i(-1, 9)], "on both floors")
	check(Floor11.links(bunker, 1).all(func(l): return String(l.kind) == "main"), "no link until both halves are finished")
	w.run_ticks(360)
	check(bool(top.get("linked", false)) and bool(foot.get("linked", false)), "both halves finished and linked")
	check(Floor11.links(bunker, 1).any(func(l): return String(l.kind) == "custom"), "the stairway links B2 and B3")
	check(not Floor11.walkable(floors[1], Vector2i(-4, 9)) and Floor11.walkable(floors[1], Vector2i(-2, 9)), "the stairwell is not walkable, its landing is")
	check_eq(Floor11.stair_route(w, bunker, 1, 2), "main", "squads still prefer the main stairs to a clear floor")
	floors[2].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	check_eq(Floor11.stair_route(w, bunker, 1, 2), "custom", "and take the dug stairway when the main landing is contested")
	var squad := Understrike.bunked_infantry(bunker)
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker),
		"order": "attack_move", "floor_id": floors[2].id, "target_x": 6.0, "target_y": 8.0})
	var used := false
	for i in 700:
		w.step()
		used = used or squad.any(func(u): return String(u.get("ustair", {}).get("via", "")) == "custom")
	check(used, "the squad went down the dug stairway")
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[2].id)), "and arrived on B3")


func test_raid_collapses_the_stairs_and_the_player_reopens_or_bypasses() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	floors[0].raid = {"owner": 1, "strength": 3, "pressure": 15, "approach": bunker.cell, "opens_at": 0}
	w.run_ticks(21)
	if not check(floors[0].has("occupied_by"), "undefended B1 falls to the raid"):
		return
	check(floors[0].has("blockage"), "the raiders collapse the main stairs below it")
	floors[1].raid = {"owner": 1, "strength": 3, "pressure": 15, "approach": bunker.cell, "opens_at": 0}
	for u in Understrike.bunked_infantry(bunker):
		u.understrike_floor_id = int(floors[2].id)   # nobody defends B2 either
	w.run_ticks(21)
	check(floors[1].has("occupied_by") and not floors[1].has("blockage"), "only one flight is collapsed at a time")
	for i in 2:
		for k in ["occupied_by", "occupation_strength", "repair_ticks", "raiders", "lock_seen"]:
			floors[i].erase(k)
	check(not Floor11.links(bunker, 0).any(func(l): return String(l.kind) == "main"), "the main flight from B1 is closed")
	check_eq(Floor11.stair_route(w, bunker, 1, 0), "lift", "squads ride the lift past the collapse")
	check(not Understrike.flight_passable(bunker, 0), "there is no way between B1 and B2 on foot")
	for u in Understrike.bunked_infantry(bunker):
		u.understrike_floor_id = int(floors[1].id)
	check(w.preview_command({"type": "understrike_move_infantry", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id}).contains("collapsed"),
		"the card march reports the collapse")
	var choice := {"type": "understrike_blockage", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id, "choice": "reopen"}
	check(w.preview_command(choice.merged({"floor_id": floors[1].id}, true)).contains("are open"), "there is nothing to clear on B2")
	check_eq(w.preview_command(choice), "", "the stairs can be reopened")
	do_cmd(w, 0, choice)
	check_eq(int(floors[0].blockage.get("clearing", 0)), Works.REOPEN_TICKS - 1, "crews start clearing")
	check(w.preview_command(choice).contains("already clearing"), "once")
	w.run_ticks(Works.REOPEN_TICKS + 2)
	check(not floors[0].has("blockage"), "the stairs are open again")
	check_eq(Floor11.stair_route(w, bunker, 1, 0), "main", "and squads use them")
	# the other choice: dig a bypass
	floors[0].blockage = {"since": w.tick}
	var bypass := choice.merged({"choice": "bypass"}, true)
	check_eq(w.preview_command(bypass), "", "a bypass can be dug")
	do_cmd(w, 0, bypass)
	check(floors[0].blockage.has("bypass"), "the collapse records its bypass")
	check((floors[0].works as Array).all(func(work): return (work.shored as Array).size() == (work.cells as Array).size()),
		"an emergency bypass is shored as it goes: no fault can stop it")
	check(w.preview_command(bypass).contains("already digging"), "once")
	w.run_ticks(360)
	check(Floor11.links(bunker, 0).any(func(l): return String(l.kind) == "custom"), "the bypass stairway links B1 and B2")
	check(floors[0].has("blockage"), "the main flight stays collapsed")
	check(Understrike.flight_passable(bunker, 0), "but the floors are connected on foot again")
	check_eq(Floor11.stair_route(w, bunker, 1, 0), "custom", "and squads use the bypass")
	check_eq(w.preview_command(choice), "", "the main flight can still be reopened later")


func test_lift_emergency_reserve() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var ifv: Dictionary = floors[0].vehicles[0]
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [int(ifv.id)],
		"order": "move", "floor_id": floors[2].id, "target_x": 9.0, "target_y": 3.0})
	for i in 200:
		if bunker.has("understrike_transfer"):
			break
		w.step()
	if not check(bunker.has("understrike_transfer"), "the IFV is riding the lift from B1 to B3"):
		return
	w.run_ticks(70)   # a little past B2
	var supply := int(w.factions[0].power_prod)
	w.factions[0].power_prod = 0
	var t: Dictionary = bunker.understrike_transfer
	var ticks := int(t.ticks)
	_bunker_ticks(w, Understrike.RESERVE_DELAY - 1)
	check_eq(int(t.ticks), ticks, "an outage stops the cabin at first")
	check(not bool(t.get("reserve", false)), "the reserve has not engaged yet")
	_bunker_ticks(w, 80)
	check(not bunker.has("understrike_transfer"), "the emergency reserve finished the trip")
	check((floors[1].get("vehicles", []) as Array).has(ifv), "at the nearest landing: B2")
	check_eq(int(ifv.get("uorder", {}).get("floor_id", -1)), int(floors[2].id), "the IFV keeps its order to B3")
	_bunker_ticks(w, 120)
	check(Floor11.waiting_for_lift(bunker, int(ifv.id)) and not bunker.has("understrike_transfer"), "and waits at the lift: new trips need power")
	w.factions[0].power_prod = supply
	w.run_ticks(300)
	check((floors[2].get("vehicles", []) as Array).has(ifv) and not ifv.has("uorder"), "with power back it completes the move to B3")
	# backup power: a Power module completes the trip as planned
	floors[1].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [int(ifv.id)],
		"order": "move", "floor_id": floors[0].id, "target_x": 9.0, "target_y": 3.0})
	for i in 200:
		if bunker.has("understrike_transfer"):
			break
		w.step()
	w.factions[0].power_prod = 0
	_bunker_ticks(w, 200)
	check((floors[0].get("vehicles", []) as Array).has(ifv), "backup power completes the trip to B1")
	w.factions[0].power_prod = supply
	floors[1].erase("room")
	# the surface lift: the reserve returns a rising cabin to the landing it just left
	w.run_ticks(200)
	do_cmd(w, 0, {"type": "understrike_lift", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id, "up": true, "vehicle_id": int(ifv.id)})
	for i in 60:
		if String(bunker.get("understrike_lift", {}).get("phase", "")) == "travelling":
			break
		w.step()
	if not check_eq(String(bunker.get("understrike_lift", {}).get("phase", "")), "travelling", "the cabin is rising with the IFV"):
		return
	w.run_ticks(8)
	w.factions[0].power_prod = 0
	_bunker_ticks(w, Understrike.RESERVE_DELAY + 120)
	check((floors[0].get("vehicles", []) as Array).has(ifv), "the reserve set the IFV back down on B1")
	check(not bunker.has("understrike_lift"), "and the trip is over")
	w.factions[0].power_prod = supply


func test_auto_reinforce_and_emergency_priority() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var squad := Understrike.bunked_infantry(bunker)
	var toggle := {"type": "understrike_auto_reinforce", "issuer": 0, "building_id": bunker.id}
	do_cmd(w, 0, toggle)
	check(bool(bunker.get("auto_reinforce", false)), "Auto Reinforce is on")
	var guard: Dictionary = squad[0]
	guard.uorder = {"type": "hold"}
	w.run_ticks(25)
	check(squad.all(func(u): return u == guard or not u.has("uorder")), "idle reserves stay put while the bunker is quiet")
	floors[0].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	w.run_ticks(25)
	var sent := squad.filter(func(u): return bool(u.get("uorder", {}).get("reinforce", false)))
	check_eq(sent.size(), squad.size() - 1, "idle reserves on B2 answer the raid on B1")
	check_eq(String(guard.uorder.type), "hold", "a squad holding a post stays on task")
	w.run_ticks(400)
	check(sent.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[0].id)), "the reinforcements reach B1")
	check_eq(Understrike.infantry_floor(bunker, guard), int(floors[1].id), "the guard is still on B2")
	# reinforcements board the lift ahead of routine traffic
	var ifv: Dictionary = floors[0].vehicles[0]
	Floor11._queue_transfer(bunker, ifv, int(floors[0].id), int(floors[2].id))
	guard.uorder = {"type": "attack_move", "floor_id": int(floors[0].id), "target": Vector2(8, 5), "path": [], "phase": "lift", "reinforce": true}
	Floor11._queue_transfer(bunker, guard, int(floors[1].id), int(floors[0].id))
	check_eq(int(bunker.understrike_transfer_queue[0].id), int(guard.id), "an emergency reinforcement goes to the front of the lift queue")
	do_cmd(w, 0, toggle)
	check(not bunker.has("auto_reinforce"), "Auto Reinforce is off again")


func test_g11_save_loads_and_dig_lift_raid_resume() -> void:
	var w := make_world()
	var bunker := _practice(w)
	# a G11 save has none of the G11.1 floor-map state: strip it, save, load
	for unit in Floor11.bunker_units(bunker):
		for k in ["ufp", "ufloor", "ufacing", "ufire", "uorder", "ustair"]:
			unit.erase(k)
	for floor in bunker.understrike_floors:
		for k in ["raiders", "lock_seen", "lock_auto", "lockdown", "rear_stair", "works", "faults", "blockage"]:
			floor.erase(k)
	var path := "user://understrike11-g11-shape.sav"
	check_eq(SaveSystem.save(w, path), "", "save a G11-shaped bunker")
	var old: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(old != null, "a G11-shaped save loads"):
		return
	w.run_ticks(40)
	old.run_ticks(40)
	var old_bunker: Dictionary = old.entities[int(bunker.id)]
	check(Floor11.bunker_units(old_bunker).all(func(u): return u.has("ufp")), "its units get floor positions on the first tick")
	check_eq(w.state_hash(), old.state_hash(), "and it plays on deterministically")
	# a save with an active dig, a lift trip between floors and a raid resumes identically
	var floors: Array = bunker.understrike_floors
	do_cmd(w, 0, _plan(bunker, floors[1], {"kind": "wing", "template": "utility", "x": 5, "y": -3}))
	do_cmd(w, 0, _plan(bunker, floors[1], {"kind": "stair", "x": -4, "y": 8}))
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [int(floors[0].vehicles[0].id)],
		"order": "move", "floor_id": floors[2].id, "target_x": 9.0, "target_y": 3.0})
	floors[0].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 60}
	w.run_ticks(90)
	check(bunker.has("understrike_transfer") or bunker.has("understrike_transfer_queue"), "a lift trip is under way")
	check((floors[1].works as Array).any(func(work): return String(work.state) == "digging"), "crews are digging")
	check_eq(SaveSystem.save(w, path), "", "save mid-dig, mid-trip, mid-raid")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "load it"):
		return
	w.run_ticks(600)
	loaded.run_ticks(600)
	check_eq(w.state_hash(), loaded.state_hash(), "the resumed match is identical")


func test_rear_stairway_comes_up_on_the_floor_below() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var well := Vector2i(17, 3)
	check(Floor11.walkable(floors[1], well), "before the stairway the tiles on B2 are open floor")
	do_cmd(w, 0, {"type": "understrike_build_stairway", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id})
	w.run_ticks(5)
	check(int(floors[1].get("rear_up", 0)) > 0, "B2 shows the stairwell being built from B1")
	check(not floors[2].has("rear_up") and not floors[0].has("rear_up"), "only the floor directly below")
	check(not Floor11.walkable(floors[1], well), "and its tiles are closed off on B2 too")
	w.run_ticks(Floor11.STAIR_TICKS + 5)
	check_eq(int(floors[1].get("rear_up", -1)), 0, "when it opens, B2 has its up stairs")
	var squad := Understrike.bunked_infantry(bunker)
	floors[0].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker),
		"order": "attack_move", "floor_id": floors[0].id, "target_x": 9.0, "target_y": 5.0})
	w.run_ticks(500)
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[0].id)), "the B2 squad climbs them to B1")
	floors[0].erase("raid")
	floors[0].erase("raiders")
	floors[1].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	do_cmd(w, 0, {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker),
		"order": "attack_move", "floor_id": floors[1].id, "target_x": 9.0, "target_y": 5.0})
	var stepped_off := false
	for i in 500:
		w.step()
		for u in squad:
			if not stepped_off and Understrike.infantry_floor(bunker, u) == int(floors[1].id) and (u.ufp as Vector2).distance_to(Floor11.REAR_FOOT) < 0.8:
				stepped_off = true
	check(stepped_off, "coming down, a squad steps off at the foot of the flight on B2")
	floors[1].erase("raid")
	floors[0].erase("rear_stair")
	w.step()
	check(not floors[1].has("rear_up"), "without the stairway above, B2 has no up stairs")

