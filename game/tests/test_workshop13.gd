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
	var closed: Array = []   # B-352: the wash bay (its walls and the borer in it), column 12 between bays 1 and 2, and the crane legs' tiles beside the bay doors
	for y in range(1, 5):
		for x in ([6, 7, 8, 12] if y < 4 else [6, 7, 8, 9, 11, 12, 14, 16, 17, 19]):
			closed.append(Vector2i(x, y))
	check_eq(shut, closed, "the drive aisle, the four repair bays and their doors open; the wash bay closed")
	for p in FullFloor13.bay_points(floor):
		check(range(1, 5).all(func(y): return Floor11.walkable(floor, Vector2i(floori(p.x), y))), "bay %s open to the aisle" % str(p))
	for p in FullFloor13.bay_points(floor):
		var path := Floor11.find_path(floor, Floor11.lift_at(floor), p, true)
		check(not path.is_empty() and (path[-1] as Vector2).distance_to(p) < 0.01, "a vehicle drives from the lift to bay %s" % str(p))


# ---------------------------------------------------------------- B-352: no hull through the wash bay
const Trips13 = preload("res://sim/systems/trips13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const LAYOUT := "res://docs/g13/%s/layout_%s_v1.json"


## What stands on the hall floor of the approved layout, as boxes [x, y, w, h] in tiles by name (metres / 4): the items nothing can drive over, and on
## the Workshop the wash bay's two side walls, the borer painted in it and the crane's legs (tools/art/g13_floor_workshop.gd WB, VIPER, COLS).
func _solids(type: String) -> Dictionary:
	var out := {}
	for item in JSON.parse_string(FileAccess.get_file_as_string(LAYOUT % [type, type])).items:
		if String(item.level) != "hall" or String(item.kind) in ["bay", "dock"]:
			continue
		var r := [float(item.x[0]) / 4.0, float(item.y[0]) / 4.0, float(item.x[1] - item.x[0]) / 4.0, float(item.y[1] - item.y[0]) / 4.0]
		if String(item.kind) != "wash":
			out[String(item.id)] = r
			continue
		out["wash bay west wall"] = [r[0] - 0.03, r[1], 0.06, r[3]]
		out["wash bay east wall"] = [r[0] + r[2] - 0.03, r[1], 0.06, r[3]]
		out["painted borer"] = [r[0] + 0.6, r[1] + 0.9, 1.05, 2.3]
	if type == "workshop":
		for x in [9.0, 11.75, 14.5, 17.25, 19.85]:
			for y in [1.0, 5.0]:
				out["crane leg %s, %s" % [x, y]] = [x - 0.05, y - 0.05, 0.1, 0.1]
	return out


## The first solid the hull of `unit` stands in at `at` facing `face` (more than 0.06 tiles, 24 cm: a leg's half width), or "".
func _hits(solids: Dictionary, unit: Dictionary, at: Vector2, face: float) -> String:
	for name in solids:
		var r: Array = solids[name]
		var half := Vector2(r[2], r[3]) * 0.5
		if Trips13._box_gap(at, face, Trips13._hull_half(unit), Vector2(r[0], r[1]) + half, 0.0, half) < -0.06:
			return "%s in the %s at %s facing %d" % [unit.def, name, str(at.snappedf(0.01)), roundi(rad_to_deg(face))]
	return ""


## The first solid the hull of `unit` meets on the floor's own way from `from` to `to`, or ""; "no way" when it does not end there.
func _drive_hits(solids: Dictionary, floor: Dictionary, unit: Dictionary, from: Vector2, to: Vector2) -> String:
	var path := Floor11.find_path(floor, from, to, true)
	if path.is_empty() or (path[-1] as Vector2).distance_to(to) > 0.01:
		return "%s: no way from %s to %s" % [unit.def, str(from), str(to)]
	var at := from
	for p in path:
		for k in 21:
			var hit := _hits(solids, unit, at.lerp(p, k / 20.0), ((p as Vector2) - at).angle()) if at.distance_to(p) > 0.001 else ""
			if hit != "":
				return hit
		at = p
	return ""


## Every vehicle size that rides the lift, from every spot it is set down on to every bay and back: the bay is reached and no hull is in a wall.
func test_b352_no_way_between_the_lift_and_a_bay_meets_a_wall() -> void:
	var r := _shop(true, true)
	if not check(not r.is_empty(), "a bunker site"):
		return
	var floor: Dictionary = r[2]
	floor.vehicles = []
	var solids := _solids("workshop")
	check_eq(solids.size(), 18, "wash bay walls and borer, five shops, ten crane legs")
	var sizes := 0
	for def in Trips13.HALF_LEN:
		if not Trips13._lift_ok({"def": def}):
			continue
		sizes += 1
		for bay in FullFloor13.bay_points(floor):
			for k in 6:
				var spot := Floor11._landing({"id": k}, "lift", floor)
				check_eq(_drive_hits(solids, floor, {"def": def}, spot, bay), "", "%s: lift spot %d to bay %s" % [def, k, str(bay)])
			check_eq(_drive_hits(solids, floor, {"def": def}, bay, Floor11.lift_at(floor)), "", "%s: bay %s to the lift" % [def, str(bay)])
	check(sizes >= 15, "%d vehicle types" % sizes)
	var pts: Array = FullFloor13.bay_points(floor)
	for i in 3:   # the Leviathan (it cannot ride the lift) still reaches any two bays side by side from the aisle, and leaves them
		var two: Vector2 = (pts[i] + pts[i + 1]) / 2.0
		for way in [[Vector2(12.5, 7.5), two], [two, Vector2(12.5, 7.5)]]:
			var path := Floor11.find_path(floor, way[0], way[1], true)
			check(not path.is_empty() and (path[-1] as Vector2).distance_to(way[1]) < 0.01, "a Leviathan's way %s to %s" % [str(way[0]), str(way[1])])


## The full Storage: nobody is set down in the skip hopper. (No portal fits a full Workshop: its back rooms take the whole north wall.)
func test_b352_the_lift_landing_is_clear_on_both_full_floors() -> void:
	for type in ["workshop", "storage"]:
		var w := make_world({"network13": true})
		var e := _entrance(w)
		if not check(not e.is_empty(), "a bunker site"):
			return
		var floor: Dictionary = e.understrike_floors[0]
		floor.vehicles = []
		floor.room.type = type
		floor.room.full13 = type
		var solids := _solids(type)
		for def in Trips13.HALF_LEN:
			if not Trips13._lift_ok({"def": def}):
				continue
			for k in 6:
				for face in [0.0, PI * 0.5, PI, -PI * 0.5]:   # it steps off facing the way it rode
					check_eq(_hits(solids, {"def": def}, Floor11._landing({"id": k}, "lift", floor), face), "", "%s: %s set down" % [type, def])
		check(Floor11.walkable(floor, Vector2i(Floor11.lift_at(floor))), "%s: the landing is open floor" % type)
	check_eq(Floor11.lift_at({"room": {"type": "workshop", "remaining_ticks": 0}}), Floor11.LIFT_LANDING, "a small module: G12's landing")
	check_eq(Floor11._landing({"id": 5}, "lift"), Floor11.LIFT_LANDING + Vector2(0.8, 0.5), "and G12's spread")
	var fits := 0
	for x in 20:
		var w := make_world({"network13": true})
		var e := _entrance(w)
		var floor: Dictionary = e.understrike_floors[2]
		floor.vehicles = []
		if Links13.build_portal_now(w, e, floor, x) >= 0 and FullFloor13.blocking_works(floor, "workshop").is_empty():
			fits += 1
	check_eq(fits, 0, "no portal column stands clear of the full Workshop's back rooms")


func _order(w: SimWorld, e: Dictionary, v: Dictionary, floor: Dictionary, at: Vector2) -> void:
	w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(e.id), "bunker_unit_ids": [int(v.id)], "order": "move",
		"floor_id": int(floor.id), "target_x": at.x, "target_y": at.y})


## Real drives, tick by tick: off the lift into a bay and back down, the shortest and the longest hull.
func test_b352_real_drives_in_and_out() -> void:
	var solids := _solids("workshop")
	for def in ["ifv", "a_mb_atlas"]:
		var r := _shop(true, true)
		if not check(not r.is_empty(), "a bunker site"):
			return
		var w: SimWorld = r[0]
		var e: Dictionary = r[1]
		var shop: Dictionary = r[2]
		for f in e.understrike_floors:
			f.vehicles = []
		var low: Dictionary = e.understrike_floors[1]
		var v := _park(w, e, low, def)
		w.step()
		for bay in FullFloor13.bay_points(shop):
			for to in [[shop, bay], [low, Vector2(8.5, 2.6)]]:
				_order(w, e, v, to[0], to[1])
				var hit := ""
				var took := -1
				for i in 1200:
					w.step()
					if hit == "" and Floor11.floor_of(e, v) == shop and not Floor11.in_cabin(e, int(v.id)):
						hit = _hits(solids, v, v.ufp, float(v.get("ufacing", 0.0)))
					if Floor11.floor_of(e, v) == to[0] and (v.ufp as Vector2).distance_to(to[1]) < 0.05 and not v.has("uorder"):
						took = i
						break
				check(took >= 0, "%s arrives at %s" % [def, str(to[1])])
				check_eq(hit, "", "%s bay %s: no wall on its way" % [def, str(bay)])


## A save from before the wash bay was closed: a vehicle standing in it (with no order, sent to a bay, or on its way to the lift by the old way)
## comes out by itself and carries on; one on Hold stays where the player holds it.
func test_b352_an_older_save_with_a_vehicle_in_the_wash_bay() -> void:
	for at in [Vector2(7.1, 3.0), Vector2(5.6, 3.0), Vector2(6.4, 3.5), Vector2(8.9, 1.5)]:
		for kind in ["none", "bay", "leave", "hold"]:
			var r := _shop(true, true)
			if not check(not r.is_empty(), "a bunker site"):
				return
			var shop: Dictionary = r[2]
			for f in r[1].understrike_floors:
				f.vehicles = []
			var others: Array = [_park(r[0], r[1], shop), _park(r[0], r[1], shop)]
			var v := _park(r[0], r[1], shop)
			for i in 2:
				others[i].ufp = FullFloor13.bay_points(shop)[i]
				others[i].ufloor = int(shop.id)
			v.ufp = at
			v.ufloor = int(shop.id)
			var low: Dictionary = r[1].understrike_floors[1]
			match kind:
				"bay":
					v.uorder = {"type": "move", "floor_id": int(shop.id), "target": Vector2(18.6, 3.0), "path": [], "phase": "plan"}
				"leave":   # as the old way was written: across the wash bay to the old landing
					v.uorder = {"type": "move", "floor_id": int(low.id), "target": Vector2(8.5, 2.6), "path": [Vector2(6.5, 3.5), Floor11.LIFT_LANDING],
						"phase": "exit", "route": "lift", "exit_pos": Floor11.LIFT_LANDING}
				"hold":
					v.uorder = {"type": "hold", "phase": "final"}
			var path := "user://test_b352.sav"
			check_eq(SaveSystem.save(r[0], path), "", "save")
			var w: SimWorld = SaveSystem.load(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			if not check(w != null, "load"):
				return
			var e: Dictionary = w.entities[int(r[1].id)]
			var u := Floor11.find_unit(e, int(v.id))
			for i in 900 if kind != "hold" else 100:
				w.step()
				if i > 5 and not u.has("uorder"):
					break
			var label := "%s from %s" % [kind, str(at)]
			var on: Dictionary = Floor11.floor_of(e, u)
			if kind == "hold":
				check(at.distance_to(u.ufp) < 0.01, "%s: it stays" % label)
				continue
			check(not u.has("uorder"), "%s: its order is done (%s)" % [label, str(u.get("uorder"))])
			if kind == "leave":
				check_eq(int(on.id), int(low.id), "%s: it is on B2" % label)
				continue
			check_eq(int(on.id), int(shop.id), "%s: still on B1" % label)
			check(FullFloor13.in_repair_bay(on, u), "%s: it stands in a repair bay (%s)" % [label, str(u.ufp)])
			check_eq(_hits(_solids("workshop"), u, u.ufp, float(u.get("ufacing", 0.0))), "", "%s: clear of the walls" % label)
