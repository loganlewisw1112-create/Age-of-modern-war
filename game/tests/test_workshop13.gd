extends "res://tests/test_base.gd"
## G13 slice 2 FLR-05 w1-w4, w6, w7 (U3-39): the full Workshop floor's four repair bays, its repair rate and its repair
## queue (s2-contracts D11; plan section 10 Q10, Q18), and the blocked-cell hook of every full floor (art2.blockers).
## Practice bunker: B1 small Workshop, B2 Barracks, B3 empty.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Transport = preload("res://sim/systems/transport.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const FT = preload("res://sim/systems/floor_types13.gd")

const LEVIATHAN := "a_mb_leviathan"


# ---------------------------------------------------------------- helpers
func _entrance(w: SimWorld, fid := 0) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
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


## World, entrance and its B1 workshop (full or small) with four damaged IFVs and nothing else parked.
func _shop(on: bool, full: bool) -> Array:
	var w := make_world({"network13": on})
	var e := _entrance(w)
	if e.is_empty():
		return []
	var floor: Dictionary = e.understrike_floors[0]
	floor.vehicles = []
	if full:
		floor.room.full13 = "workshop"
	var units: Array = []
	for i in 4:
		units.append(_park(w, e, floor))
	return [w, e, floor, units]


func _ledger(w: SimWorld) -> Dictionary:
	var f: Dictionary = w.factions[0]
	return {"credits": int(f.credits), "stock": (f.stock as Dictionary).duplicate()}


## A done Workshop Wing on this floor (G12 service bay).
func _wing(w: SimWorld, floor: Dictionary) -> void:
	var cells: Array = []
	for y in range(1, 5):
		for x in range(-6, -1):
			cells.append(Vector2i(x, y))
	if not floor.has("works"):
		floor.works = []
	floor.works.append({"id": w._new_id(), "kind": "wing", "template": "workshop", "origin": Vector2i(-6, 1), "size": Vector2i(5, 4),
		"cells": cells, "doors": [Vector2i(-1, 2)], "done": cells.size(), "state": "done", "shored": []})


func _run_until(w: SimWorld, pred: Callable, limit: int) -> int:
	for i in limit:
		if pred.call():
			return i
		w.step()
	return -1 if not pred.call() else limit


# ---------------------------------------------------------------- w1, w4: four bays repairing together at 150 %
func test_four_vehicles_repaired_together_at_150() -> void:
	var full := _shop(true, true)
	var small := _shop(true, false)
	if not check(not full.is_empty() and not small.is_empty(), "a bunker site"):
		return
	check_eq(FullFloor13.repair_mult(full[2]), 150, "full workshop 150 % (Q10)")
	check_eq(FullFloor13.repair_mult(small[2]), 100, "small workshop 100 %")
	check(full[3].all(func(u): return not u.has("ufp")), "fixture: put on the floor by hand, with no position until the first tick")
	full[0].step()   # B-294: a full workshop repairs only what stands in a bay, so the 30 ticks count from the first tick that gives it a position
	small[0].step()
	check(full[3].all(func(u): return FullFloor13.in_repair_bay(full[2], u)), "fixture: all four stand in repair bays")
	var full0: Array = full[3].map(func(u): return float(u.hp))
	var small0: Array = small[3].map(func(u): return float(u.hp))
	full[0].run_ticks(30)
	small[0].run_ticks(30)
	for i in 4:
		var a := float(full[3][i].hp) - float(full0[i])
		var b := float(small[3][i].hp) - float(small0[i])
		check(b > 0.0, "vehicle %d repaired on the small floor" % i)
		check(absf(a - 1.5 * b) < 0.01, "vehicle %d: %.2f = 150 %% of %.2f (all four at once, w1)" % [i, a, b])
	check_eq(_ledger(full[0]), _ledger(small[0]), "the faster repair costs nothing more (w4)")
	check_eq(Floor11.arrival_bays(full[2]), 4, "four arrival bays (w3)")
	check_eq(Floor11.vehicle_capacity(full[2]), 4, "four vehicle spaces")


func test_repair_mult_only_on_a_running_full_workshop() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var floor: Dictionary = r[2]
	floor.room.off13 = true
	check_eq(FullFloor13.repair_mult(floor), 100, "switched off: no bonus rate (the floor does no repair at all, see the next test)")
	floor.room.erase("off13")
	floor.room.full13 = "storage"
	check_eq(FullFloor13.repair_mult(floor), 100, "a full Storage repairs nothing faster")


## The floor id borer_workshop picks, asked with the floor empty so its bays are free (-1 for none).
func _borer_floor(e: Dictionary, floor: Dictionary) -> int:
	var parked: Array = floor.vehicles
	floor.vehicles = []
	var picked := int(Understrike.borer_workshop(e).get("id", -1))
	floor.vehicles = parked
	return picked


## B-132: a switched-off full Workshop repairs nothing, counts no build time and is not the borer's floor; Switch On resumes.
func test_switched_off_full_workshop_does_no_work_and_switch_on_resumes() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var floor: Dictionary = r[2]
	var units: Array = r[3]
	var hp0: Array = units.map(func(u): return float(u.hp))
	check_eq(_borer_floor(e, floor), int(floor.id), "running: the borer may use this workshop")
	do_cmd(w, 0, {"type": "network13_floor_switch", "building_id": int(e.id), "floor_id": int(floor.id), "on": false})
	check(bool(floor.room.get("off13", false)), "the Switch Off order shut the floor")
	check_eq(_borer_floor(e, floor), -1, "switched off: not picked as the borer's workshop")
	w.run_ticks(30)
	for i in 4:
		check_eq(float(units[i].hp), float(hp0[i]), "vehicle %d: no repair while switched off" % i)
	floor.room.remaining_ticks = 100
	w.run_ticks(30)
	check_eq(int(floor.room.remaining_ticks), 100, "switched off: no build time counted")
	floor.room.remaining_ticks = 0
	do_cmd(w, 0, {"type": "network13_floor_switch", "building_id": int(e.id), "floor_id": int(floor.id), "on": true})
	check(not floor.room.has("off13"), "Switch On cleared the flag")
	Understrike._track(w, e)
	w.run_ticks(30)
	for i in 4:
		check(float(units[i].hp) > float(hp0[i]), "vehicle %d: repair resumed after Switch On" % i)
	check_eq(_borer_floor(e, floor), int(floor.id), "switched on again: the borer may use it")


## B-141 (A54): a floor in fit-out (up13.phase == "fit", reached through the real upgrade command) repairs nothing, counts no build time and is
## not the borer's workshop, as a switched-off one (B-132); G13 off has no such key and repairs as before.
func test_workshop_in_fit_out_does_no_work_and_is_not_the_borers() -> void:
	var r := _shop(true, false)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var floor: Dictionary = r[2]
	var units: Array = r[3]
	for u in units:
		(floor.vehicles as Array).erase(u)   # the upgrade starts on an empty floor, the fit-out begins when nothing is parked
	w.factions[0].credits = 100000
	w.factions[0].stock["ore"] = 100000
	w.factions[0].stock["timber"] = 100000
	do_cmd(w, 0, {"type": "network13_upgrade_floor", "building_id": int(e.id), "floor_id": int(floor.id)})
	if not check(floor.room.has("up13"), "the upgrade command started the dig"):
		return
	floor.room.up13.ticks = 1   # skip the dig
	var used := _run_until(w, func(): return String(floor.room.get("up13", {}).get("phase", "")) == "fit", 200)
	if not check(used >= 0, "the fit-out starts"):
		return
	for u in units:   # a damaged vehicle drives in during the fit-out
		(floor.vehicles as Array).append(u)
		u.hp = float(u.max_hp) / 2.0
	Understrike._track(w, e)
	var hp0: Array = units.map(func(u): return float(u.hp))
	check_eq(_borer_floor(e, floor), -1, "fit-out: not picked as the borer's workshop")
	floor.room.remaining_ticks = 100
	w.run_ticks(30)
	for i in 4:
		check_eq(float(units[i].hp), float(hp0[i]), "vehicle %d: no repair during the fit-out" % i)
	check_eq(int(floor.room.remaining_ticks), 100, "fit-out: no build time counted")
	check(not Understrike.room_online(e, "workshop"), "and the room is offline")
	floor.room.remaining_ticks = 0
	floor.room.erase("up13")   # fit-out over
	Understrike._track(w, e)
	w.run_ticks(30)
	for i in 4:
		check(float(units[i].hp) > float(hp0[i]), "vehicle %d: repair resumes once the fit-out is over" % i)
	check_eq(_borer_floor(e, floor), int(floor.id), "and the borer may use it again")


# ---------------------------------------------------------------- w2: a Leviathan takes two adjacent bays
func _bays_with(keep: Array) -> Array:
	var r := _shop(true, true)
	if r.is_empty():
		return []
	var floor: Dictionary = r[2]
	FullFloor13.sync_bays(floor)
	for i in 4:
		check_eq(FullFloor13.bay_of(floor, r[3][i]), i, "IFV %d in bay %d" % [i, i + 1])
	for i in 4:
		if not keep.has(i):
			floor.vehicles.erase(r[3][i])
	FullFloor13.sync_bays(floor)
	return r


func test_leviathan_takes_two_adjacent_bays_never_a_split() -> void:
	for case in [[[2, 3], 0], [[0, 3], 1], [[0, 1], 2], [[0, 2], -1], [[1, 3], -1]]:
		var r := _bays_with(case[0])
		if not check(not r.is_empty(), "a bunker site"):
			return
		var floor: Dictionary = r[2]
		var want: int = case[1]
		for i in case[0]:
			check_eq(FullFloor13.bay_of(floor, r[3][i]), i, "a parked IFV keeps its bay %d" % (i + 1))
		check_eq(FullFloor13.fits(floor, 2), want >= 0, "kept %s: a 2-bay vehicle fits = %s" % [str(case[0]), want >= 0])
		check_eq(Understrike.bays_used(floor) + 2 <= Floor11.arrival_bays(floor), true, "two bays are free by count")
		if want < 0:
			continue
		var lev := _park(r[0], r[1], floor, LEVIATHAN)
		FullFloor13.sync_bays(floor)
		check_eq(FullFloor13.bay_of(floor, lev), want, "Leviathan in bays %d+%d" % [want + 1, want + 2])
		var pts: Array = FullFloor13.bay_points(floor)
		check_eq(FullFloor13.bay_spot(floor, lev), (pts[want] + pts[want + 1]) / 2.0, "it stands across the two bays")


# ---------------------------------------------------------------- w6: the fifth vehicle queues
func test_fifth_vehicle_queues_and_moves_in_when_a_bay_frees() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var shop: Dictionary = r[2]
	w.run_ticks(2)
	var b3: Dictionary = e.understrike_floors[2]
	var fifth := _park(w, e, b3)
	var sixth := _park(w, e, b3)
	check(not FullFloor13.fits(shop, 1, e), "four bays taken")
	check_eq(FullFloor13.queue_repair(w, e, shop, fifth), 0, "the fifth: nobody ahead")
	check_eq(FullFloor13.queue_repair(w, e, shop, sixth), 1, "the sixth: one ahead")
	check_eq(FullFloor13.queue_repair(w, e, shop, sixth), -1, "queued once")
	check_eq(FullFloor13.queue_text(shop, int(sixth.id)), "Waiting for a repair bay: 1 ahead of it.", "card text")
	var ev := w.events.filter(func(x): return String(x.type) == "Network13RepairQueued")
	check_eq(ev.map(func(x): return [int(x.unit_id), int(x.ahead), int(x.building_id), x.owners]),
		[[int(fifth.id), 0, int(e.id), [0]], [int(sixth.id), 1, int(e.id), [0]]], "Network13RepairQueued once each (D13)")
	w.run_ticks(60)
	check_eq(shop.room.queue13, [int(fifth.id), int(sixth.id)], "no bay free: both wait")
	shop.vehicles.erase(r[3][1])
	Understrike._track(w, e)
	var used := _run_until(w, func(): return shop.vehicles.has(fifth), 3000)
	check(used >= 0, "the fifth moved in when bay 2 freed (%d ticks)" % used)
	check_eq(FullFloor13.bay_of(shop, fifth), 1, "into the freed bay 2")
	check_eq(shop.room.get("queue13", []), [int(sixth.id)], "the sixth is next")
	check_eq(FullFloor13.queue_text(shop, int(sixth.id)), "Waiting for a repair bay: 0 ahead of it.", "its place moved up")
	check(b3.vehicles.has(sixth), "the sixth still waits on B3")
	check_eq(Network13.count_check(w), [] as Array[String], "count_check")


func test_repair_floor_prefers_a_full_workshop_with_a_free_bay() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var b3: Dictionary = e.understrike_floors[2]
	b3.room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0}
	var unit := _park(w, e, e.understrike_floors[1])
	check_eq(int(FullFloor13.repair_floor(e, unit).get("id", -1)), int(b3.id), "full workshop full: the small workshop")
	r[2].vehicles.erase(r[3][0])
	check_eq(int(FullFloor13.repair_floor(e, unit).get("id", -1)), int(r[2].id), "a free bay on the full workshop wins")


# ---------------------------------------------------------------- w7, Q18: today's numbers off and on small floors
func test_bay_numbers_off_small_and_full() -> void:
	for on in [false, true]:
		var w := make_world({"network13": on})
		var e := _entrance(w)
		if not check(not e.is_empty(), "a bunker site"):
			return
		var floor: Dictionary = e.understrike_floors[0]
		check_eq(Floor11.arrival_bays(floor), 2, "small workshop arrival_bays 2 (on=%s)" % on)
		check_eq(Floor11.vehicle_capacity(floor), 2, "vehicle_capacity 2 (on=%s)" % on)
		check_eq(FullFloor13.fits(floor, 2), Understrike.bays_used(floor) + 2 <= 2, "fits = the G12 count rule (on=%s)" % on)
		_wing(w, floor)
		check_eq(Floor11.vehicle_capacity(floor), 3, "with a Workshop Wing 3 (on=%s)" % on)
		if on:
			floor.room.full13 = "workshop"
			check_eq(Floor11.vehicle_capacity(floor), 5, "full workshop with a wing 5 (Q18)")
			floor.room.full13 = "storage"
			check_eq([Floor11.arrival_bays(floor), Floor11.vehicle_capacity(floor)], [0, 1], "full Storage: no bays, the wing's only (D11)")
		else:
			check(not floor.room.has("bays13") and not floor.room.has("queue13"), "no slice 2 key with G13 off")


# ---------------------------------------------------------------- save mid-repair
func test_save_mid_repair_with_a_queue() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	w.run_ticks(10)
	FullFloor13.queue_repair(w, e, r[2], _park(w, e, e.understrike_floors[2]))
	w.run_ticks(5)
	var path := "user://workshop13-mid-repair.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "the save loads"):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal hash after load")
	var lf: Dictionary = loaded.entities[int(e.id)].understrike_floors[0]
	check_eq(lf.room.get("queue13"), r[2].room.get("queue13"), "queue kept")
	check_eq(lf.room.get("bays13"), r[2].room.get("bays13"), "bays kept")
	for step in [1, 40, 400]:
		w.run_ticks(step)
		loaded.run_ticks(step)
		check_eq(loaded.state_hash(), w.state_hash(), "equal hash %d ticks on" % step)


# ---------------------------------------------------------------- blocked cells (art2.blockers)
func _manifest_cells(type: String) -> Array:
	var js = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_floor_%s/manifest.json" % type))
	var out: Array = []
	for c in js.blocked:
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


## What _blocked_cells gave before slice 2: lift, stairs, rear stairway and the module's BLOCKERS.
func _g12_cells(floor: Dictionary) -> Dictionary:
	var out := {}
	var rects: Array = [Floor11.LIFT, Floor11.STAIRS]
	if floor.has("rear_stair") or floor.has("rear_up"):
		rects.append(Floor11.REAR)
	for r in rects:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				out[Vector2i(x, y)] = true
	var room: Dictionary = floor.get("room", {})
	if not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0:
		for b in Floor11.BLOCKERS.get(String(room.type), []):
			for y in range(int(floorf(float(b[1]))), int(ceilf(float(b[1]) + int(b[3])))):
				for x in range(int(floorf(float(b[0]))), int(ceilf(float(b[0]) + int(b[2])))):
					out[Vector2i(x, y)] = true
	return out


func test_workshop_blocked_cells_equal_the_manifest() -> void:
	check_eq(FT.blocked_cells("workshop"), _manifest_cells("workshop"), "FloorTypes13 workshop cells = ART2 manifest blocked")
	check_eq(FT.blocked_cells("workshop").size(), 69, "69 cells")


func test_g12_floors_keep_blockers_exactly() -> void:
	for on in [false, true]:
		var w := make_world({"network13": on})
		var e := _entrance(w)
		if not check(not e.is_empty(), "a bunker site"):
			return
		var floor: Dictionary = e.understrike_floors[2]
		for type in Floor11.BLOCKERS:
			floor.room = {"id": 1, "type": type, "remaining_ticks": 0}
			check_eq(Floor11._blocked_cells(floor), _g12_cells(floor), "%s floor: BLOCKERS as today (on=%s)" % [type, on])
		floor.rear_stair = {"remaining_ticks": 0}
		check_eq(Floor11._blocked_cells(floor), _g12_cells(floor), "with a rear stairway (on=%s)" % on)
		floor.erase("rear_stair")
		floor.erase("room")
		check_eq(Floor11._blocked_cells(floor), _g12_cells(floor), "no module (on=%s)" % on)
		if on:
			floor.room = {"id": 1, "type": "workshop", "remaining_ticks": 0, "up13": {"type": "workshop", "phase": "dig"}}
			check_eq(Floor11._blocked_cells(floor), _g12_cells(floor), "digging: the small module's props")
			floor.room.up13.phase = "fit"
			var fit: Dictionary = Floor11._blocked_cells(floor)
			check(fit.has(Vector2i(5, 11)) and not fit.has(Vector2i(8, 7)), "fitting out: the full floor's props")


func test_full_workshop_keeps_its_bays_and_drive_aisle_open() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var floor: Dictionary = r[2]
	floor.vehicles = []
	var blocked: Dictionary = Floor11._blocked_cells(floor)
	for c in FT.blocked_cells("workshop"):
		if not blocked.has(c):
			check(false, "full workshop cell %s blocked" % str(c))
			return
	var shut: Array = []
	for y in range(1, 9):   # repair bays y 1-4, drive aisle y 5-8 (layout_workshop_v1.json)
		for x in range(6, 20):
			if not Floor11.walkable(floor, Vector2i(x, y)):
				shut.append(Vector2i(x, y))
	check_eq(shut, [], "wash bay, four repair bays and the drive aisle all open")
	for p in FullFloor13.bay_points(floor):
		var path := Floor11.find_path(floor, Floor11.LIFT_LANDING, p, true)
		check(not path.is_empty() and (path[-1] as Vector2).distance_to(p) < 0.01, "a vehicle drives from the lift to bay %s" % str(p))
