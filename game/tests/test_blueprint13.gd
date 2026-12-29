extends "res://tests/rail13_base.gd"
## G13 slice 7 TPL-01 and the underground half of TPL-02: bunker blueprints. The match runs: bunkers are copied, the plan gives its orders, and what stands, what
## was paid and what the player is told is compared with the orders of the game itself.

const SaveSystem = preload("res://sim/save_system.gd")
const B := preload("res://sim/systems/blueprint13.gd")
const CS7 := preload("res://sim/systems/content13_s7.gd")
const Works := preload("res://sim/systems/understrike_works11.gd")
const FullFloor13 := preload("res://sim/systems/fullfloor13.gd")
const ORDERS := ["understrike_expand_floor", "understrike_survey_sector", "understrike_build_room", "network13_upgrade_floor", "understrike_plan", "understrike_build_stairway"]
## What the plan's orders may write into the books, and what digging gives back.
const CAUSES := ["understrike_excavation", "understrike_room", "network13_upgrade", "understrike_works", "understrike_stairway"]

var log: Array = []   # the events of slice 7's plans since the world was made
var paid := {}        # what the orders of CAUSES cost since then
var orders: Array = []   # the bunker orders that went through


func _new(extra := {}) -> SimWorld:
	log = []
	paid = {}
	orders = []
	var w := _world({"design13": true, "sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": false}]}.merged(extra, true))
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var n := 0
	for ring in range(3, 12):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if n < 3 and Construction.placement_error(w, 0, "generator", cell).is_empty():
				w.spawn_building("generator", 0, cell, true)
				n += 1
	w.step()
	return w


## A bunker with nothing but B1, as the crew leaves it.
func _fresh(w: SimWorld, owner := 0, skip := 0) -> Dictionary:
	var hq: Dictionary = w.buildings_of(owner, "hq")[0]
	for ring in range(5, 40, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if not Construction.placement_error(w, owner, Understrike.ENTRANCE, cell).is_empty():
				continue
			if w.buildings_of(owner, Understrike.ENTRANCE).any(func(o): return absi(cell.x - o.cell.x) + absi(cell.y - o.cell.y) < 9):
				continue
			if skip > 0:
				skip -= 1
				continue
			var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, owner, cell, true)]
			if not e.has("understrike_floors") or e.understrike_floors.is_empty():
				Understrike.open_first_floor(w, e)
			return e
	check(false, "a place for a bunker")
	return {}


## A finished work, as if the crew had dug it by order.
func _dig_now(w: SimWorld, e: Dictionary, floor: int, cmd: Dictionary) -> Dictionary:
	var f: Dictionary = e.understrike_floors[floor]
	var p := Works.plan(w, e, f, cmd)
	check_eq(p.error, "", "dig %s" % cmd)
	var id := Works._start(w, e, f, p)
	var work := Works.find_work(f, id)
	work.done = work.cells.size()
	work.state = "done"
	if work.has("link"):
		var foot := Works.find_work(e.understrike_floors[floor + 1], int(work.link))
		foot.merge({"done": foot.cells.size(), "state": "done", "linked": true}, true)
		work.linked = true
	return work


## Bunker A: B1 full Workshop; B2 Storage with a bent corridor and a wing behind it, a door to the hall at both ends; B3 Barracks, B4 empty, stairways B2 to B3
## (dug) and B3 to B4 (rear).
func _model(w: SimWorld) -> Dictionary:
	var e := _fresh(w)
	for depth in [2, 3, 4]:
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, "soft rock"))
	var types := ["workshop", "storage", "barracks"]
	for i in 3:
		e.understrike_floors[i].room = {"id": w._new_id(), "type": types[i], "remaining_ticks": 0}
	e.understrike_floors[0].room.full13 = "workshop"
	_dig_now(w, e, 1, {"kind": "corridor", "cells": [Vector2i(4, -1), Vector2i(4, -2), Vector2i(5, -2), Vector2i(6, -2), Vector2i(6, -1)], "from_hall": true, "to_hall": true})
	_dig_now(w, e, 1, {"kind": "wing", "template": "utility", "x": 4, "y": -5})
	_dig_now(w, e, 1, {"kind": "stair", "x": 9, "y": -3})
	_dig_now(w, e, 1, {"kind": "wing", "template": "workshop", "x": -5, "y": 6})
	e.understrike_floors[2].rear_stair = {"remaining_ticks": 0}
	return e


func _do(w: SimWorld, type: String, e: Dictionary, extra := {}) -> String:
	var cmd := {"type": type, "issuer": 0}
	if not e.is_empty():
		cmd.building_id = int(e.id)
	cmd.merge(extra, true)
	var why := rejected_reason(do_cmd(w, int(cmd.issuer), cmd))
	_note(w)
	return why


func _go(w: SimWorld, e: Dictionary, bid: Variant, skip := [], now := true) -> String:
	return _do(w, "blueprint13_go", e, {"blueprint_id": bid, "skip": skip, "now": now})


func _change(w: SimWorld, e: Dictionary, skip := [], now := true) -> String:
	return _do(w, "blueprint13_change", e, {"skip": skip, "now": now})


func _note(w: SimWorld) -> void:
	for ev in w.events:
		if String(ev.type).begins_with("Blueprint13"):
			log.append(ev)
		elif ev.type == "CommandApplied" and String(ev.cmd_type) in ORDERS:
			orders.append(String(ev.cmd_type))
		elif ev.type == "LedgerChanged" and int(ev.faction) == 0 and String(ev.cause) in CAUSES:
			for k in ev.delta:
				paid[k] = int(paid.get(k, 0)) - int(ev.delta[k])


## Runs until the plan of this bunker is over, stands still with a reason, or n ticks are gone. True when it is over.
func _until(w: SimWorld, e: Dictionary, n := 12000, stop_at_why := true) -> bool:
	for i in n:
		w.step()
		_note(w)
		if first_error == "":
			for err in Network13.count_check(w) + Stock13.check(w):
				first_error = "tick %d: %s" % [w.tick, err]
				check(false, first_error)
		var job := B.job_of(w, int(e.id))
		if job.is_empty():
			return true
		if stop_at_why and job.why != "":
			return false
	return false


func _why(w: SimWorld, e: Dictionary) -> String:
	return String(B.job_of(w, int(e.id)).get("why", "no plan"))


func _types(events: Array) -> Array:
	return events.map(func(ev): return String(ev.type).trim_prefix("Blueprint13"))


func _states(w: SimWorld, e: Dictionary, bp: Dictionary, skip := []) -> Array:
	return B.check(w, e, bp, skip).parts.map(func(p): return p.state)


func _part(n: int, kind: String, floor: int, needs := [], more := {}) -> Dictionary:
	return {"n": n, "kind": kind, "floor": floor, "needs": needs}.merged(more)


func _bp(parts: Array) -> Dictionary:
	check_eq(B.parts_error(parts), "", "the parts are valid")
	return {"parts": parts}


## Saves these parts under a number of side 0, as if they had been copied.
func _save_parts(w: SimWorld, parts: Array) -> int:
	check_eq(B.parts_error(parts), "", "the parts are valid")
	var st := B._state(w)
	var bid := int(st.next)
	st.next = bid + 1
	if not st.sides.has(0):
		st.sides[0] = {}
	st.sides[0][bid] = {"id": bid, "name": "Test %d" % bid, "v": 1, "parts": parts.duplicate(true)}
	return bid


## The rock of a depth under this bunker is what the test needs, and none of these parts meets a fault: the map seed is moved on until it is so.
func _rock(w: SimWorld, e: Dictionary, want: Dictionary, parts := []) -> void:
	for i in 20000:
		if want.keys().all(func(depth): return Understrike.rock_at(w, e.cell, depth) == want[depth]) and parts.all(func(p): return _calm(w, e, p)):
			return
		w.seed_value += 1
	check(false, "rock %s" % want)


func _calm(w: SimWorld, e: Dictionary, part: Dictionary) -> bool:
	var cells: Array = part.get("cells", []).duplicate()
	if part.has("x"):
		var size: Vector2i = Works.STAIR_SIZE if part.kind == "stair" else Works.template_def(part.type).size
		for y in range(part.y, 0 if part.y < 0 else part.y + size.y):   # with the way to the hall wall
			for x in range(part.x, 0 if part.x < 0 else part.x + size.x):
				cells.append(Vector2i(x, y))
	for depth in [part.floor, part.floor + 1] if part.kind == "stair" else [part.floor]:
		if cells.any(func(c): return Works.cell_rock(w, e, {"origin": Vector3i(0, -depth, 0)}, c) == "fault"):
			return false
	return true


# ================================================================ copying
func test_a_layout_is_copied_part_by_part() -> void:
	var w := _new()
	var a := _model(w)
	check_eq(_do(w, "blueprint13_copy", a, {"name": "  Alpha "}), "", "copied")
	var bp := B.blueprint(w, 0, 1)
	check_eq([bp.id, bp.name, bp.v], [1, "Alpha", 1], "saved under its name")
	var line := [Vector2i(4, -1), Vector2i(4, -2), Vector2i(5, -2), Vector2i(6, -2), Vector2i(6, -1)]
	var want := [_part(1, "room", 1, [], {"type": "workshop"}), _part(2, "full", 1, [1], {"type": "workshop"}), _part(3, "floor", 2), _part(4, "room", 2, [3], {"type": "storage"}),
		_part(5, "corridor", 2, [3], {"cells": line, "from_hall": true, "to_hall": true}), _part(6, "wing", 2, [3, 5], {"type": "utility", "x": 4, "y": -5}),
		_part(7, "floor", 3, [3]), _part(8, "room", 3, [7], {"type": "barracks"}), _part(9, "stair", 2, [3, 7], {"x": 9, "y": -3}),
		_part(10, "wing", 2, [3], {"type": "workshop", "x": -5, "y": 6}), _part(11, "floor", 4, [7]), _part(12, "rear", 3, [7, 11])]
	check_eq(bp.parts.size(), want.size(), "%d parts" % want.size())
	for i in mini(want.size(), bp.parts.size()):
		check_eq(bp.parts[i], want[i], "part %d" % (i + 1))
	check_eq(B.parts_error(bp.parts), "", "a copy is a valid blueprint")
	check_eq(log.map(func(ev): return [ev.type, ev.owners, ev.building_id, ev.blueprint_id, ev.name]), [["Blueprint13Copied", [0], int(a.id), 1, "Alpha"]], "told to its own side")
	check(B.check(w, a, bp, []).parts.all(func(p): return p.state == "there" and p.cost == {}), "at home everything is there")
	a.understrike_floors[1].works[0].cells.append(Vector2i(0, -1))
	check_eq(B.blueprint(w, 0, 1).parts[4].cells, line, "the blueprint has its own copy")
	check_eq(Network13.count_check(w), [], "the books balance")


func test_what_is_not_copied() -> void:
	var w := _new()
	var a := _model(w)
	var plain := B.copy_parts(a)
	var top: Dictionary = a.understrike_floors[3]
	check(Links13.build_portal_now(w, a, top, 3) >= 0, "a portal")
	check_eq(B.copy_parts(a), plain, "no portal")
	check(Rail13.build_station_now(w, a, top), "a station")
	check_eq(B.copy_parts(a), plain, "no station")
	_park(w, a, "ifv", 1)
	_fill(w, a, "ore", 50)
	a.understrike_floors[1].room.enabled = false
	top.room = {"id": w._new_id(), "type": "air", "remaining_ticks": 5}
	check_eq(B.copy_parts(a), plain, "no vehicle, stock, switch or unfinished room")
	var p := Works.plan(w, a, top, {"kind": "corridor", "cells": [Vector2i(11, -1)]})
	check_eq(p.error, "", "a corridor")
	Works._start(w, a, top, p)
	a.understrike_floors[1].room.up13 = {"type": "storage", "phase": "dig", "ticks": 5, "total": 1200, "paid": {}, "owner": 0, "reason": ""}
	check_eq(B.copy_parts(a), plain, "no work, no full floor before it is finished")
	top.room.remaining_ticks = 0
	check_eq(B.copy_parts(a).size(), plain.size() + 1, "the finished room is")


## A wing that was withdrawn leaves a patch, not a line: it comes out as short runs, each joined to one before it, and can be dug again.
func test_the_rest_of_a_withdrawn_wing_is_copied_as_passages() -> void:
	var w := _new()
	var a := _fresh(w)
	var f: Dictionary = a.understrike_floors[0]
	var id := Works._start(w, a, f, Works.plan(w, a, f, {"kind": "wing", "template": "barracks", "x": 4, "y": -5}))
	var work := Works.find_work(f, id)
	work.done = 11
	Works._cancel(w, a, f, work, 0)
	var parts := B.copy_parts(a)
	check(parts.size() > 1 and parts.all(func(p): return p.kind == "corridor"), "%d runs" % parts.size())
	check_eq(B.parts_error(parts), "", "valid runs")
	var b := _fresh(w)
	check_eq(_go(w, b, _save_parts(w, parts)), "", "dug elsewhere")
	check(_until(w, b, 4000, false), "to the end")
	check_eq(Works.cells_state(b.understrike_floors[0]).size(), 11, "the same tiles")
	check(f.works[0].cells.all(func(c): return Works.cells_state(b.understrike_floors[0]).get(c, 0) == 2), "all of them")


func test_names_limit_delete() -> void:
	var w := _new()
	var a := _fresh(w)
	check_eq(_do(w, "blueprint13_copy", a, {"name": "Alpha"}), "This bunker has nothing to copy yet.", "an empty bunker")
	check(not w.sys_state.has("blueprint13"), "no key before the first blueprint")
	check_eq(B.page(w, int(a.id)).can_copy, "This bunker has nothing to copy yet.", "the page knows it")
	a.understrike_floors[0].room = {"id": w._new_id(), "type": "air", "remaining_ticks": 0}
	for name in ["", "  ", "x".repeat(25), "a\nb", "a" + char(0x200B)]:
		check_eq(_do(w, "blueprint13_copy", a, {"name": name}), "Give the blueprint a name of 1 to 24 letters.", "name %s" % name.c_escape())
	check_eq(B.page(w, int(a.id)).can_copy, "", "now it can")
	for i in 12:
		check_eq(_do(w, "blueprint13_copy", a, {"name": "Plan %d" % i}), "", "blueprint %d" % i)
	check_eq(_do(w, "blueprint13_copy", a, {"name": "plan 3"}), "You already have a blueprint with that name.", "a name twice")
	check_eq(_do(w, "blueprint13_copy", a, {"name": "underground works"}), "You already have a blueprint with that name.", "the name of a built-in one")
	check_eq(_do(w, "blueprint13_copy", a, {"name": "One more"}), "You can keep 12 blueprints. Delete one first.", "the 13th")
	check_eq(_do(w, "blueprint13_delete", {}, {"blueprint_id": "works"}), "A built-in blueprint cannot be deleted.", "a built-in one")
	for bid in [99, 0, -1, "nothing", "1"]:
		check_eq(_do(w, "blueprint13_delete", {}, {"blueprint_id": bid}), "That blueprint is gone.", "no blueprint %s" % str(bid))
		check_eq(_go(w, a, bid), "That blueprint is gone.", "nothing to build from %s" % str(bid))
	check_eq(_do(w, "blueprint13_delete", {}, {"blueprint_id": 12}), "", "deleted")
	check_eq(_do(w, "blueprint13_copy", a, {"name": "Next"}), "", "room again")
	check(B.blueprint(w, 0, 12).is_empty() and B.blueprint(w, 0, 13).name == "Next", "a number is never used again")
	check_eq(B.list(w, 0).size(), 14, "twelve and the two built-in ones")
	for bid in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13]:
		_do(w, "blueprint13_delete", {}, {"blueprint_id": bid})
	check_eq(w.sys_state.blueprint13, {"ver": 1, "next": 14, "sides": {}, "jobs": {}}, "nothing left behind")


# ================================================================ building it elsewhere
func test_a_plan_builds_the_same_bunker_with_normal_orders() -> void:
	var w := _new()
	var a := _model(w)
	_do(w, "blueprint13_copy", a, {"name": "Alpha"})
	var b := _fresh(w)
	_rock(w, b, {2: "soft rock", 3: "soft rock", 4: "soft rock"}, B.copy_parts(a))
	var seen := B.check(w, b, B.blueprint(w, 0, 1), [])
	check_eq(_go(w, b, 1), "", "the plan")
	check(_until(w, b, 16000, false), "it comes to its end: %s" % _why(w, b))
	check_eq(B.copy_parts(b).map(func(p): return p.merged({"n": 0, "needs": []}, true)), B.blueprint(w, 0, 1).parts.map(func(p): return p.merged({"n": 0, "needs": []}, true)), "the same layout")
	check_eq(_types(log).count("PartDone"), 12, "every part reported")
	check_eq([log.back().type, log.back().get("built"), log.back().get("skipped"), log.back().owners], ["Blueprint13Done", 12, 0, [0]], "and the end")
	check_eq(orders.size(), 15, "twelve orders and three surveys")
	check_eq(orders.count("understrike_survey_sector"), 3, "a survey for each floor")
	check_eq(paid, seen.cost, "paid what the check said, by the orders")
	var home: Dictionary = B.check(w, b, B.blueprint(w, 0, 1), [])
	check_eq([home.cost, home.missing], [{}, {}], "nothing left to pay")
	check(w.sys_state.blueprint13.jobs.is_empty(), "the plan is gone")


## The price and time the check names are those of the order, part by part, whatever the order was given by.
func test_one_order_at_a_time() -> void:
	var w := _new()
	var b := _fresh(w)
	check_eq(_go(w, b, "works", [2, 5]), "", "the built-in works without the two full floors")
	var most := 0
	for i in 6000:
		w.step()
		_note(w)
		var at_work: Array = B.check(w, b, B.blueprint(w, 0, "works"), [2, 5]).parts.filter(func(p): return p.has("now"))
		most = maxi(most, at_work.size())
		if B.job_of(w, int(b.id)).is_empty():
			break
	check_eq(most, 1, "never two at once")
	check_eq([log.back().type, log.back().get("built"), log.back().get("skipped")], ["Blueprint13Done", 7, 2], "seven built, two left out")
	check_eq(b.understrike_floors.map(func(f): return [f.get("room", {}).get("type", ""), f.get("room", {}).has("full13"), f.get("works", []).size()]),
		[["workshop", false, 0], ["storage", false, 0], ["power", false, 2]], "what stands")


func test_built_in_blueprints_can_be_built() -> void:
	for bid in CS7.BUILT_IN:
		var w := _new()
		w.factions[0].credits = 100000
		var b := _fresh(w)
		_rock(w, b, {2: "soft rock", 3: "soft rock"}, CS7.BUILT_IN[bid].parts)
		var bp := B.blueprint(w, 0, bid)
		check_eq(B.parts_error(bp.parts), "", "%s: valid parts" % bid)
		check(_states(w, b, bp).all(func(s): return s in ["ready", "later"]), "%s: every part can be built on open ground" % bid)
		check_eq(_go(w, b, bid), "", "%s: the plan" % bid)
		check(_until(w, b, 9000, false), "%s: to its end: %s" % [bid, _why(w, b)])
		check_eq(log.back().get("built"), bp.parts.size(), "%s: every part" % bid)
		check(_states(w, b, bp).all(func(s): return s == "there"), "%s: stands" % bid)
		check_eq(_go(w, b, bid), "Nothing of this blueprint can be built here.", "%s: and not twice" % bid)
		check(not B.blueprint(w, 0, bid).parts.is_read_only(), "%s: a copy, not the table itself" % bid)
		bp.parts.clear()
		check(not CS7.BUILT_IN[bid].parts.is_empty() and not B.blueprint(w, 0, bid).parts.is_empty(), "%s: the table is not touched" % bid)


# ================================================================ other ground, other prices
func test_other_rock_other_price_and_the_question() -> void:
	var w := _new()
	var b := _fresh(w)
	_rock(w, b, {2: "fault", 3: "hard rock"})
	var bid := _save_parts(w, [_part(1, "floor", 2), _part(2, "floor", 3, [1]), _part(3, "room", 3, [2], {"type": "air"})])
	var seen := B.check(w, b, B.blueprint(w, 0, bid), [])
	check_eq(seen.parts.map(func(p): return p.state), ["later", "later", "later"], "nothing is ready before the survey")
	check_eq([seen.parts[0].cost, seen.parts[0].most], [{"credits": 150, "ore": 40}, {"credits": 450, "ore": 120}], "the lowest and the highest price of B2")
	check_eq([seen.cost, seen.most], [{"credits": 475, "ore": 120}, {"credits": 1225, "ore": 320}], "of all parts")
	check(seen.parts[0].has("survey") and seen.parts[0].why == B.SURVEY, "in words")
	check_eq(_go(w, b, bid), "", "the plan")
	check(not _until(w, b), "it stops")
	check_eq(_why(w, b), "Part 1 (B2: dig the floor) now costs 450 credits, 120 ore instead of 150 credits, 40 ore. Accept it with Build Now, or leave it out.", "and asks")
	check_eq([b.understrike_floors[0].get("next_stratum"), paid], ["fault", {}], "surveyed, nothing paid")
	for i in 100:
		w.step()
		_note(w)
	check_eq(_types(log).count("Waits"), 1, "asked once")
	var now := B.check(w, b, B.blueprint(w, 0, bid), []).parts[0] as Dictionary
	check_eq([now.state, now.cost, now.has("most")], ["ready", {"credits": 450, "ore": 120}, false], "the known price")
	check_eq(_change(w, b), "", "accepted")
	check(not _until(w, b), "it stops again")
	check_eq([b.understrike_floors.size(), paid], [2, {"credits": 450, "ore": 120}], "B2 is dug and paid")
	check(_why(w, b).begins_with("Part 2 (B3: dig the floor) now costs 450 credits, 120 ore instead of 225 credits, 60 ore."), "B3 is hard rock: %s" % _why(w, b))
	_change(w, b)
	check(_until(w, b), "to the end")
	check_eq([paid, log.back().get("built")], [{"credits": 1000, "ore": 260}, 3], "all paid once")


## A fault in the way of a wing: the shoring is the player's decision, the plan waits for it and goes on by itself afterwards.
func test_the_plan_stops_at_a_shoring_decision() -> void:
	var w := _new()
	var b := _fresh(w)
	var f: Dictionary = b.understrike_floors[0]
	var rect := Rect2i(4, -5, 4, 4)
	for i in 4000:
		var hits := 0
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				hits += int(Works.cell_rock(w, b, f, Vector2i(x, y)) == "fault")
		if hits == 1:
			break
		w.seed_value += 1
	var bid := _save_parts(w, [_part(1, "wing", 1, [], {"type": "barracks", "x": 4, "y": -5}), _part(2, "room", 1, [], {"type": "air"})])
	var before := B.check(w, b, B.blueprint(w, 0, bid), [])
	check_eq(before.parts[0].cost, {"credits": 160, "ore": 27}, "a fault nobody has found is not in the price")
	_go(w, b, bid)
	check(not _until(w, b), "it stops")
	check_eq(_why(w, b), "The crew has met a fault on B1: approve the shoring there, or withdraw the work.", "in words")
	for i in 200:
		w.step()
		_note(w)
	check(not f.has("room") and _types(log).count("Waits") == 1, "nothing else is ordered, told once")
	check_eq(_do(w, "understrike_work_decision", b, {"floor_id": int(f.id), "work_id": int(f.works[0].id), "choice": "approve"}), "", "the player approves")
	check(_until(w, b, 3000, false), "to the end")
	check_eq(log.back().get("built"), 2, "both parts")


func test_stock_for_four_of_nine_parts() -> void:
	var w := _new()
	var b := _fresh(w)
	var parts := [_part(1, "room", 1, [], {"type": "workshop"}), _part(2, "floor", 2), _part(3, "room", 2, [2], {"type": "storage"}), _part(4, "floor", 3, [2]), _part(5, "room", 3, [4], {"type": "power"}),
		_part(6, "corridor", 1, [], {"cells": [Vector2i(3, -1), Vector2i(3, -2)], "from_hall": true, "to_hall": false}), _part(7, "corridor", 2, [2], {"cells": [Vector2i(3, -1)], "from_hall": true, "to_hall": false}),
		_part(8, "wing", 3, [4], {"type": "security", "x": 6, "y": -3}), _part(9, "corridor", 1, [6], {"cells": [Vector2i(3, -3)], "from_hall": false, "to_hall": false})]
	_rock(w, b, {2: "soft rock", 3: "soft rock"}, parts)
	var bid := _save_parts(w, parts)
	w.factions[0].credits = 180 + 150 + 100 + 225 + 149
	w.factions[0].stock.ore = 1000
	w.cfg.passive_income = false
	var seen := B.check(w, b, B.blueprint(w, 0, bid), [])
	check_eq(seen.missing, {"credits": int(seen.cost.credits) - 804}, "what is missing for all of it")
	_go(w, b, bid)
	for i in 1500:
		w.factions[0].credits = mini(int(w.factions[0].credits), 804 - int(paid.get("credits", 0)))   # no income
		w.step()
		_note(w)
	var job := B.job_of(w, int(b.id))
	check_eq(job.state, ["done", "done", "done", "done", "open", "open", "open", "open", "open"], "four built, no cheaper part overtakes the fifth")
	check(job.at == 5 and String(job.why).begins_with("Need ") and String(job.why).ends_with(" more credits."), "it says what is missing: %s" % job.why)
	check_eq(_types(log).count("Waits"), 1, "once")
	check(B.check(w, b, B.blueprint(w, 0, bid), []).parts[4].has("money"), "marked as a matter of money")
	w.factions[0].credits = 5000
	check(_until(w, b, 6000, false), "with money it goes on")
	check_eq(log.back().get("built"), 9, "all nine")


# ================================================================ the state of a part
func _one(w: SimWorld, e: Dictionary, part: Dictionary) -> Array:
	var row: Dictionary = B.check(w, e, _bp([part]), []).parts[0]
	return [row.state, row.why]


func test_reasons_of_every_kind() -> void:
	var w := _new()
	var b := _fresh(w)
	var f: Dictionary = b.understrike_floors[0]
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "air"})), ["ready", ""], "a room")
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "hub"})), ["no", "This floor is built by hand."], "a hub")
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "commons"})), ["no", "Civilian floors are not part of this match."], "a civil floor")
	check_eq(_one(w, b, _part(1, "wing", 1, [], {"type": "clinic", "x": 4, "y": -3})), ["no", "The Clinic is not part of this match."], "a clinic")
	check_eq(_one(w, b, _part(1, "room", 2, [], {"type": "air"})), ["no", "B2 is not dug."], "a floor that is not in the blueprint")
	check_eq(_one(w, b, _part(1, "stair", 1, [], {"x": 4, "y": -3})), ["no", "B2 is not dug."], "a stairway into nothing")
	check_eq(_one(w, b, _part(1, "full", 1, [], {"type": "storage"})), ["no", "B1 has no Storage to enlarge."], "a full floor without its module")
	var line := {"cells": [Vector2i(3, -1), Vector2i(3, -2)], "from_hall": true, "to_hall": false}
	check_eq(_one(w, b, _part(1, "corridor", 1, [], line)), ["ready", ""], "a corridor")
	check_eq(_one(w, b, _part(1, "corridor", 1, [], {"cells": [Vector2i(3, -3)], "from_hall": false, "to_hall": false})), ["no", "Start the corridor at the hall wall or at a passage."], "a corridor from nowhere")
	var g := B.check(w, b, _bp([_part(1, "gallery", 1, [], line)]), []).parts[0] as Dictionary
	check_eq([g.state, g.why, g.cost], ["later", "A vehicle gallery needs a Leviathan-class borer on this floor.", {"credits": 60, "ore": 16}], "a gallery without its borer")
	check_eq(_one(w, b, _part(1, "gallery", 1, [], {"cells": [Vector2i(3, -3)], "from_hall": false, "to_hall": false}))[0], "no", "a gallery from nowhere")
	_park(w, b, "a_mb_leviathan")
	check_eq(_one(w, b, _part(1, "gallery", 1, [], line)), ["ready", ""], "with a Leviathan")
	f.vehicles = []
	f.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "air"})), ["no", "B1 already has a room: Storage."], "another room")
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "storage"})), ["there", "Already there."], "the same room")
	check_eq(_one(w, b, _part(1, "full", 1, [], {"type": "storage"})), ["ready", ""], "a full Storage")
	w.factions[0].stage = 7
	check(_one(w, b, _part(1, "corridor", 1, [], line))[0] == "ready" and _one(w, b, _part(1, "full", 1, [], {"type": "storage"})) == ["later", "Reach Stage 8 first."], "a stage too low")
	w.factions[0].stage = 10
	_dig_now(w, b, 0, {"kind": "corridor", "cells": [Vector2i(10, -1), Vector2i(10, -2)]})
	check_eq(_one(w, b, _part(1, "full", 1, [], {"type": "storage"})), ["no", "The corridor stands where the new rooms go: fill it in first (half its price back)."], "a corridor in its way")
	check_eq(_one(w, b, _part(1, "wing", 1, [], {"type": "security", "x": 9, "y": -3})), ["no", "Another passage or wing is already here."], "never over the player's own work")
	f.works = []
	f.room.full13 = "storage"
	check_eq(_one(w, b, _part(1, "corridor", 1, [], {"cells": [Vector2i(10, -1)], "from_hall": true, "to_hall": false})), ["no", "This floor's dust plant corridor stands there."], "nor through a back room")
	b.understrike_floors.append(Understrike._new_floor(w, b, 2, "soft rock"))
	check_eq(_one(w, b, _part(1, "stair", 1, [], {"x": 9, "y": -3})), ["no", "This floor's dust plant corridor stands there."], "nor a stairway")
	check_eq(_one(w, b, _part(1, "rear", 1)), ["ready", ""] if FloorTypes_rear("storage") == "" else ["no", "The %s stands where the rear stairway goes." % FloorTypes_rear("storage")], "the rear stairway")
	f.erase("room")
	check_eq(_one(w, b, _part(1, "rear", 1)), ["ready", ""], "on a plain floor")
	b.understrike_floors[1].room = {"id": w._new_id(), "type": "barracks", "remaining_ticks": 0}
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "barracks"})), ["no", "This bunker already has a Barracks."], "a second Barracks")
	f.repair_ticks = 50
	check_eq(_one(w, b, _part(1, "room", 1, [], {"type": "air"})), ["later", "Secure this sector and let crews restore it before fitting a module."], "a damaged floor")
	check_eq(_one(w, b, _part(1, "wing", 1, [], {"type": "utility", "x": 3, "y": -3})), ["later", "Secure this sector before digging."], "no digging there")
	f.erase("repair_ticks")
	w.factions[0].power_prod = 0
	check_eq(_one(w, b, _part(1, "wing", 1, [], {"type": "utility", "x": 3, "y": -3})), ["later", "Restore bunker power before digging."], "without power")
	check_eq(_one(w, b, _part(1, "floor", 3)), ["later", "Restore power to the sector sensors."], "nor a survey")


func FloorTypes_rear(type: String) -> String:
	return FullFloor13.FloorTypes13.hall_item_at(type, [17.0, 2.0, 2.0, 3.0])


func test_no_part_without_the_part_below_it() -> void:
	var w := _new()
	var b := _fresh(w)
	b.understrike_floors[0].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	var bp := B.blueprint(w, 0, "works")
	var c := B.check(w, b, bp, [3])
	check_eq(c.parts.map(func(p): return [p.state, p.why]), [["no", "B1 already has a room: Storage."], ["no", "Needs part 1."], ["no", "Left out."], ["no", "Needs part 3."], ["no", "Needs part 4."],
		["no", "Needs part 3."], ["no", "Needs part 6."], ["no", "Needs part 6."], ["no", "Needs part 6."]], "down to the last")
	check_eq([c.cost, c.missing], [{}, {}], "and no price")
	check_eq(_go(w, b, "works", [3]), "Nothing of this blueprint can be built here.", "no plan")
	check_eq(_go(w, b, "works", [10]), "This blueprint has no part 10.", "a part there is not")
	check_eq(_go(w, b, "works", [0]), "This blueprint has no part 0.", "nor this one")
	c = B.check(w, b, bp, [8])
	check_eq(c.parts.slice(2, 9).map(func(p): return p.why), [B.SURVEY, "Part 3 comes first.", "Part 4 comes first.", "Part 3 comes first.", "Part 6 comes first.", "Left out.", "Needs part 8."], "the order of the rest")
	check_eq(_go(w, b, "works", [8]), "", "the rest can be built")
	check(_until(w, b, 9000, false), "to the end")
	check_eq([log.back().get("built"), log.back().get("skipped")], [5, 4], "five of nine")


# ================================================================ the plan and the player
func test_plan_only_stop_resume_cancel() -> void:
	var w := _new()
	var b := _fresh(w)
	check_eq(_change(w, b), "This bunker follows no plan.", "nothing to change")
	check_eq(_do(w, "blueprint13_cancel", b), "This bunker follows no plan.", "nothing to cancel")
	check_eq(_go(w, b, "works", [], false), "", "plan only")
	check_eq(_go(w, b, "fortress"), "This bunker already follows a plan. Cancel it first.", "one plan a bunker")
	for i in 200:
		w.step()
		_note(w)
	check_eq([orders, paid, B.job_of(w, int(b.id)).mode], [[], {}, "plan"], "nothing is ordered")
	var page := B.page(w, int(b.id))
	check_eq([page.job.name, page.job.mode, page.job.check.parts.size(), page.job.check.parts[0].state], ["Underground Works", "plan", 9, "ready"], "the page shows it")
	check_eq(_change(w, b, [2, 5]), "", "now")
	for i in 40:
		w.step()
		_note(w)
	check_eq([orders, b.understrike_floors[0].room.type], [["understrike_build_room"], "workshop"], "the first room is begun")
	check_eq(_change(w, b, [2, 5], false), "", "stopped")
	for i in 400:
		w.step()
		_note(w)
	check_eq([orders.size(), int(b.understrike_floors[0].room.remaining_ticks)], [1, 0], "what was begun is finished, nothing new")
	check_eq(_change(w, b, [2, 5]), "", "resumed")
	check_eq(B.job_of(w, int(b.id)).state[0], "done", "the room counts as built by the plan")
	for i in 60:
		w.step()
		_note(w)
	check(orders.size() >= 3, "it goes on: %s" % [orders])
	var before := int(w.factions[0].credits)
	check_eq(_do(w, "blueprint13_cancel", b), "", "cancelled")
	check(int(w.factions[0].credits) >= before and paid.credits == 180 + 150, "nothing comes back, nothing is lost")
	var n := orders.size()
	for i in 600:
		w.step()
		_note(w)
	check_eq([orders.size(), b.understrike_floors.size()], [n, 2], "the floor that was begun is dug, no more orders")
	check_eq([log.back().type, log.back().why], ["Blueprint13Stopped", "cancelled"], "told")


## Withdrawing what the plan has ordered is a decision: the plan does not order it again by itself.
func test_a_withdrawn_or_removed_part_is_not_ordered_again() -> void:
	var w := _new()
	var b := _fresh(w)
	var f: Dictionary = b.understrike_floors[0]
	var bid := _save_parts(w, [_part(1, "wing", 1, [], {"type": "utility", "x": 4, "y": -3}), _part(2, "room", 1, [], {"type": "storage"}), _part(3, "full", 1, [2], {"type": "storage"})])
	_go(w, b, bid)
	w.run_ticks(3)
	check_eq(f.works.size(), 1, "the wing is begun")
	check_eq(_do(w, "understrike_work_decision", b, {"floor_id": int(f.id), "work_id": int(f.works[0].id), "choice": "cancel"}), "", "withdrawn")
	check_eq(f.works.size(), 0, "nothing was dug")
	for i in 900:
		w.step()
		_note(w)
	var job := B.job_of(w, int(b.id))
	check_eq([job.state.slice(0, 2), f.works.size()], [["cut", "done"], 0], "the wing stays withdrawn, the room is built")
	check_eq(_do(w, "network13_cancel_upgrade", b, {"floor_id": int(f.id)}), "", "the upgrade too")
	for i in 100:
		w.step()
		_note(w)
	job = B.job_of(w, int(b.id))
	check_eq([job.state, job.at, job.why], [["cut", "done", "cut"], 1, "You withdrew part 1 (B1: Utility Wing). Order it again with Build Now, or leave it out."], "it waits and says so")
	check_eq(_do(w, "network13_clear_module", b, {"floor_id": int(f.id)}), "", "the room is taken out")
	for i in 100:
		w.step()
		_note(w)
	check(not f.has("room") and B.job_of(w, int(b.id)).state == ["cut", "gone", "cut"], "and not built again")
	check_eq(_change(w, b, [1]), "", "without the wing, the room again")
	check(_until(w, b, 4000, false), "to the end")
	check_eq([f.room.get("full13"), f.works.size(), log.back().get("built"), log.back().get("skipped")], ["storage", 0, 2, 1], "what stands")


func test_power_raid_and_stage_make_it_wait_and_go_on() -> void:
	var w := _new()
	var b := _fresh(w)
	b.understrike_floors.append(Understrike._new_floor(w, b, 2, "soft rock"))
	var f: Dictionary = b.understrike_floors[1]
	_rock(w, b, {}, [_part(1, "wing", 2, [], {"type": "utility", "x": 4, "y": -3})])
	var bid := _save_parts(w, [_part(1, "floor", 2), _part(2, "wing", 2, [1], {"type": "utility", "x": 4, "y": -3}), _part(3, "room", 2, [1], {"type": "storage"}), _part(4, "full", 2, [3], {"type": "storage"})])
	_go(w, b, bid)
	w.run_ticks(30)
	for case in [["raid", {"owner": 1, "strength": 1, "pressure": 0, "opens_at": 1 << 30}, "Paused: secure and repair B2."], ["repair_ticks", 1 << 20, "Paused: secure and repair B2."]]:
		f[case[0]] = case[1]
		check(not _until(w, b, 100), "%s: it stands still" % case[0])
		var done := int(f.works[0].done)
		w.run_ticks(200)
		check_eq([_why(w, b), int(f.works[0].done)], [case[2], done], "%s: in words" % case[0])
		f.erase(case[0])
		w.run_ticks(40)
		check(_why(w, b) == "" and int(f.works[0].done) > done, "%s: and goes on by itself" % case[0])
	for i in 60:
		w.factions[0].power_prod = 0
		w.step()
		_note(w)
	check_eq(_why(w, b), "Paused: restore bunker power.", "without power it stands still, in words")
	b.understrike_floors[0].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	for i in 4000:
		w.factions[0].power_prod = 0
		w.step()
		_note(w)
	check(B.job_of(w, int(b.id)).is_empty(), "with the bunker's own power it goes on to the end")
	check_eq([log.back().get("built"), f.room.get("full13")], [3, "storage"], "all of it")


## A part that nothing can build any more is never dropped without a word.
func test_a_part_that_becomes_impossible_is_named() -> void:
	var w := _new()
	var b := _fresh(w)
	var f: Dictionary = b.understrike_floors[0]
	var parts := [_part(1, "corridor", 1, [], {"cells": [Vector2i(3, -1), Vector2i(3, -2), Vector2i(3, -3)], "from_hall": true, "to_hall": false}), _part(2, "wing", 1, [], {"type": "security", "x": 6, "y": -3})]
	var bid := _save_parts(w, parts)
	_rock(w, b, {}, parts)
	_go(w, b, bid)
	w.run_ticks(3)
	var mine := _dig_now(w, b, 0, {"kind": "corridor", "cells": [Vector2i(7, -1)]})   # the player digs there meanwhile
	check(not _until(w, b, 2000), "it does not end")
	check_eq(_why(w, b), "Part 2 (B1: Security Junction) cannot be built now: Another passage or wing is already here. Leave it out or cancel the plan.", "it names the part")
	f.works.erase(mine)
	check(_until(w, b, 3000, false), "the place is free again: it is built after all")
	check_eq([log.back().get("built"), log.back().get("skipped")], [2, 0], "both")
	# one that was impossible from the start is built too when that changes
	var c := _fresh(w)
	_rock(w, c, {}, parts)
	mine = _dig_now(w, c, 0, {"kind": "corridor", "cells": [Vector2i(7, -1)]})
	_go(w, c, bid)
	check_eq(B.job_of(w, int(c.id)).state[1], "no", "impossible at the start")
	c.understrike_floors[0].works.erase(mine)
	check(_until(w, c, 3000, false), "to the end")
	check_eq([log.back().get("built"), log.back().get("skipped")], [2, 0], "both again")


# ================================================================ lost bunkers
func test_lost_captured_and_destroyed() -> void:
	for how in ["captured", "destroyed", "defeated"]:
		var w := _new({"sides": [{"faction": "human_a", "ai": false, "team": 0}, {"faction": "human_a", "ai": false, "team": 1}]})
		w.factions[1].stage = 10
		var b := _fresh(w)
		_go(w, b, "works")
		w.run_ticks(5)
		log = []
		match how:
			"captured":
				b.owner = 1
			"destroyed":
				w.destroy(int(b.id), "test", 1)
				check_eq(B.job_of(w, int(b.id)), {}, "destroyed: the plan goes with the bunker, not a tick later")
				check(w.events.any(func(ev): return ev.type == "Blueprint13Stopped" and ev.why == "destroyed" and ev.owners == [0]), "destroyed: its side is told")
			"defeated":
				w.factions[0].alive = false
		w.step()
		_note(w)
		check_eq(w.sys_state.blueprint13.jobs, {}, "%s: the plan is gone at once" % how)
		if how != "destroyed":
			check_eq(log.map(func(ev): return [ev.type, ev.owners, ev.why]), [["Blueprint13Stopped", [0], "lost"]], "%s: its old side is told" % how)
		w.run_ticks(60)
		check_eq(B.audit(w), [], "%s: in order" % how)
		if how == "captured":
			check_eq([B.page(w, int(b.id)).job, B.page(w, int(b.id), 0)], [{}, {}], "the new side finds no plan, the old one sees nothing")
			check_eq(_do(w, "blueprint13_cancel", b), "Not your building.", "nor can it touch it")
			check_eq(_do(w, "blueprint13_go", b, {"issuer": 1, "blueprint_id": "fortress", "skip": [], "now": true}), "", "the new side makes its own")


# ================================================================ what nobody may know
## Before a survey every rock gives the same answer, and a hidden fault in the way of a passage gives no sign.
func test_unknown_rock_does_not_show() -> void:
	var w := _new()
	var b := _fresh(w)
	var answers := {}
	var rocks := {}
	var faults := {}
	var home := w.seed_value
	for i in 60:
		w.seed_value = home + i
		var bid := "works" if i % 2 == 0 else "fortress"
		var page := B.page(w, int(b.id))
		answers[var_to_str([bid, B.check(w, b, B.blueprint(w, 0, bid), []), page])] = true
		rocks[Understrike.rock_at(w, b.cell, 2)] = true
		faults[Works.cell_rock(w, b, b.understrike_floors[0], Vector2i(7, -2))] = true
	check_eq([rocks.size(), faults.size() > 1], [3, true], "soft, hard and fault were among them")
	check_eq(answers.size(), 2, "one answer a blueprint")
	w.seed_value = home
	_rock(w, b, {2: "fault"})
	_go(w, b, "works", [1, 2])
	_until(w, b)
	check_eq(b.understrike_floors[0].next_stratum, "fault", "surveyed")
	check(_why(w, b).contains("450 credits"), "now it is known: %s" % _why(w, b))
	check_eq(B.check(w, b, B.blueprint(w, 0, "works"), []).parts[5].most, Understrike.excavation_cost(3, "fault"), "the next one is not")


func test_other_sides_get_nothing() -> void:
	for fac in Content.faction_ids().filter(func(f): return f != "human_a" and not String(f).begins_with("_")):
		var w := _new({"sides": [{"faction": "human_a", "ai": false}, {"faction": fac, "ai": false}]})
		var b := _fresh(w)
		var before := w.state_hash()
		for cmd in [{"type": "blueprint13_copy", "name": "X"}, {"type": "blueprint13_go", "blueprint_id": "works", "skip": [], "now": true}, {"type": "blueprint13_change", "skip": [], "now": true}, {"type": "blueprint13_cancel"}]:
			check(w.preview_command(cmd.merged({"issuer": 1, "building_id": int(b.id)})) != "", "%s: %s at another side's bunker" % [fac, cmd.type])
		check_eq(w.state_hash(), before, "%s: nothing changed" % fac)
		b.owner = 1   # captured, or given by the editor or an old save
		for cmd in [{"type": "blueprint13_copy", "name": "X"}, {"type": "blueprint13_go", "blueprint_id": "works", "skip": [], "now": true}, {"type": "blueprint13_change", "skip": [], "now": true}, {"type": "blueprint13_cancel"}]:
			check_eq(w.preview_command(cmd.merged({"issuer": 1, "building_id": int(b.id)})), "Only Modern Human sides can do this.", "%s: %s in its own bunker" % [fac, cmd.type])
		check_eq(w.preview_command({"type": "blueprint13_delete", "issuer": 1, "blueprint_id": 1}), "Only Modern Human sides can do this.", "%s: delete" % fac)
		check_eq([B.check(w, b, B.blueprint(w, 0, "works"), []).parts, B.page(w, int(b.id)), B.list(w, 1), B.blueprint(w, 1, 1)], [[], {}, [], {}], "%s: nothing to read" % fac)


func test_a_side_sees_only_its_own() -> void:
	var w := _new({"sides": [{"faction": "human_a", "ai": false, "team": 0}, {"faction": "human_a", "ai": false, "team": 1}]})
	var a := _model(w)
	_do(w, "blueprint13_copy", a, {"name": "Secret"})
	check_eq(B.list(w, 1).map(func(b): return b.name), ["Underground Works", "Underground Fortress"], "only the built-in ones")
	check_eq([B.blueprint(w, 1, 1), B.page(w, int(a.id), 1)], [{}, {}], "nothing by its number or its bunker")
	check_eq(_do(w, "blueprint13_delete", {}, {"issuer": 1, "blueprint_id": 1}), "That blueprint is gone.", "nor to delete")
	check_eq(_do(w, "blueprint13_copy", a, {"issuer": 1, "name": "Mine"}), "Not your building.", "an enemy bunker is not copied")
	check_eq(B.page(w, int(a.id), 0).blueprints.map(func(b): return [b.id, b.name, b.built_in, b.parts, b.floors]), [[1, "Secret", false, 12, 4], ["works", "Underground Works", true, 9, 3], ["fortress", "Underground Fortress", true, 7, 3]], "its own page")


# ================================================================ pure, exact types, files
func test_reading_changes_nothing() -> void:
	var w := _new()
	var a := _model(w)
	_do(w, "blueprint13_copy", a, {"name": "Alpha"})
	var b := _fresh(w)
	_go(w, b, 1)
	w.run_ticks(50)
	var before := w.state_hash()
	var all := var_to_str(w.to_dict())
	for e in [a, b]:
		var c := B.check(w, e, B.blueprint(w, 0, 1), [3])
		for p in c.parts:
			p.cost.clear()
		var page := B.page(w, int(e.id))
		page.blueprints.clear()
		if not page.job.is_empty():
			page.job.state.clear()
			page.job.check.parts.clear()
	B.blueprint(w, 0, 1).parts[4].cells.clear()
	B.job_of(w, int(b.id)).parts[4].cells.clear()
	check_eq(w.state_hash(), before, "the same hash")
	check(var_to_str(w.to_dict()) == all, "the same match")
	check_eq(B.blueprint(w, 0, 1).parts[4].cells.size(), 5, "the same blueprint")
	var t := Time.get_ticks_usec()
	for i in 50:
		B.check(w, b, B.blueprint(w, 0, 1), [])
	var each := (Time.get_ticks_usec() - t) / 50
	print("check of 12 parts: %d us" % each)
	check(each < 20000, "a check is cheap: %d us" % each)


func test_wrong_types_are_refused() -> void:
	var w := _new()
	var b := _fresh(w)
	var before := w.state_hash()
	var good := {"blueprint13_copy": {"name": "A"}, "blueprint13_delete": {"blueprint_id": 1}, "blueprint13_go": {"blueprint_id": "works", "skip": [2], "now": true}, "blueprint13_change": {"skip": [], "now": true},
		"blueprint13_cancel": {}}
	var kinds := {"building_id": [TYPE_INT], "name": [TYPE_STRING], "blueprint_id": [TYPE_INT, TYPE_STRING], "skip": [], "now": [TYPE_BOOL]}
	for type in good:
		var cmd: Dictionary = {"type": type, "issuer": 0}.merged(good[type])
		if type != "blueprint13_delete":
			cmd.building_id = int(b.id)
		for field in cmd.keys():
			if field in ["type", "issuer"]:
				continue
			for v in [null, 1, 1.0, "1", true, [1.0], ["1"], [null], [true], {}, {1: 1}, Vector2i(1, 1), &"works"]:
				if typeof(v) in kinds[field]:
					continue
				check_eq(w.preview_command(cmd.merged({field: v}, true)), "This order is not valid.", "%s.%s = %s" % [type, field, var_to_str(v)])
			var less := cmd.duplicate()
			less.erase(field)
			check_eq(w.preview_command(less), "This order is not valid.", "%s without %s" % [type, field])
	check_eq(w.state_hash(), before, "nothing changed")


func test_import_error() -> void:
	var w := _new()
	var parts := B.copy_parts(_model(w))
	var good := {"ver": 1, "faction": "human_a", "blueprints": [{"name": "Alpha", "parts": parts}, {"name": "Beta", "parts": CS7.BUILT_IN.works.parts}]}
	check_eq(B.import_error(good), "", "a good file")
	var words := {}
	for bad in [null, 5, [], {}, good.merged({"ver": 2}, true), good.merged({"ver": 1.0}, true), good.merged({"faction": "machine"}, true), good.merged({"faction": 1}, true), good.merged({"credits": 500}),
			good.merged({"blueprints": {}}, true), good.merged({"blueprints": [5]}, true), good.merged({"blueprints": [{"name": "A"}]}, true), good.merged({"blueprints": [{"name": "", "parts": parts}]}, true),
			good.merged({"blueprints": [{"name": 5, "parts": parts}]}, true), good.merged({"blueprints": [{"name": "A", "parts": parts, "paid": {}}]}, true), good.merged({"blueprints": [good.blueprints[0], good.blueprints[0]]}, true),
			good.merged({"blueprints": range(13).map(func(i): return {"name": "N%d" % i, "parts": parts})}, true), good.merged({"blueprints": [{"name": "A", "parts": []}]}, true)]:
		var why := B.import_error(bad)
		words[why] = true
		check(why.ends_with(".") and why.length() > 12, "refused: %s" % why)
	check(words.size() >= 7, "each in its own words: %s" % [words.keys()])
	var room := _part(1, "room", 1, [], {"type": "air"})
	var hall := _part(1, "corridor", 1, [], {"cells": [Vector2i(3, -1), Vector2i(3, -2)], "from_hall": true, "to_hall": false})
	var wing := _part(1, "wing", 1, [], {"type": "utility", "x": 4, "y": -3})
	for p in [room, hall, wing]:
		check_eq(B.parts_error([p]), "", "%s is valid" % p.kind)
	for list in [[room, room], [room, _part(2, "room", 1, [], {"type": "power"})], [room.merged({"n": 2}, true)], [room.merged({"n": 1.0}, true)], [room.merged({"floor": 0}, true)], [room.merged({"floor": 16}, true)], [room.merged({"floor": "1"}, true)],
			[room.merged({"type": "palace"}, true)], [room.merged({"type": 5}, true)], [room.merged({"cost": {}})], [room.merged({"kind": "link"}, true)], [room.merged({"kind": 5}, true)], [room.merged({"needs": [1]}, true)],
			[room.merged({"needs": {}}, true)], [room.merged({"needs": [0]}, true)], [_part(1, "room", 1)], [_part(1, "floor", 1)], [_part(1, "rear", 15)], [_part(1, "stair", 15, [], {"x": 4, "y": -3})], [_part(1, "full", 1, [], {"type": "hub"})], [7],
			[wing.merged({"type": "portal"}, true)], [wing.merged({"x": 14}, true)], [wing.merged({"x": 4.0}, true)], [wing.merged({"y": 3}, true)], [wing.merged({"x": 1 << 40}, true)],
			[hall.merged({"cells": []}, true)], [hall.merged({"cells": [Vector2(3, -1)]}, true)], [hall.merged({"cells": [Vector2i(3, 1)]}, true)], [hall.merged({"cells": [Vector2i(3, -1), Vector2i(5, -1)]}, true)],
			[hall.merged({"cells": [Vector2i(3, -1), Vector2i(3, -2), Vector2i(3, -1)]}, true)], [hall.merged({"from_hall": 1}, true)], [hall.merged({"cells": "x"}, true)]]:
		check(B.parts_error(list) != "", "refused: %s" % [list])


func test_off_writes_nothing() -> void:
	for on in [false, true]:
		var w := _world({"design13": true} if on else {})
		var b: Dictionary = _bunkers(w, 1)[0]
		var why := "" if on else "Designs, blueprints and templates are not on in this match."
		check_eq(w.preview_command({"type": "blueprint13_go", "issuer": 0, "building_id": int(b.id), "blueprint_id": "works", "skip": [], "now": true}), why, "design13 %s" % on)
		w.run_ticks(300)
		check(not w.sys_state.has("blueprint13"), "no key without a blueprint")
		check_eq(B.page(w, int(b.id)).is_empty(), not on, "the page")
		B.check(w, b, B.blueprint(w, 0, "works"), [])
		check(not w.sys_state.has("blueprint13"), "nor by reading")


# ================================================================ saves
func test_saves_go_on_alike() -> void:
	var w := _new({"sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": true}]})
	var a := _model(w)
	_do(w, "blueprint13_copy", a, {"name": "Alpha"})
	_roundtrip(w, "copied", 100)
	var b := _fresh(w)
	_rock(w, b, {2: "hard rock"}, B.copy_parts(a))
	_go(w, b, 1, [8], false)
	_roundtrip(w, "plan only", 200)
	w.submit({"type": "blueprint13_change", "issuer": 0, "building_id": int(b.id), "skip": [8], "now": true})
	_roundtrip(w, "an order on its way", 2000)
	w.run_ticks(2)
	_roundtrip(w, "the first room", 2000)
	w.run_ticks(400)
	check(_present_now(w, b) == "full", "the full floor is at work: %s" % _present_now(w, b))
	_roundtrip(w, "the full floor", 2000)
	for i in 4000:
		w.step()
		if _why(w, b) != "":
			break
	check(_why(w, b).contains("now costs"), "it asks: %s" % _why(w, b))
	_roundtrip(w, "asking", 2000)
	_change(w, b, [8])
	w.run_ticks(20)
	check_eq(_present_now(w, b), "floor", "digging")
	_roundtrip(w, "digging", 2000)
	for i in 4000:
		w.step()
		if _present_now(w, b) in ["corridor", "wing"]:
			break
	_roundtrip(w, "a passage", 2000)
	w.factions[0].credits = 0
	w.run_ticks(300)
	_roundtrip(w, "waiting for money", 2000)


func _present_now(w: SimWorld, e: Dictionary) -> String:
	var job := B.job_of(w, int(e.id))
	for row in B.page(w, int(e.id)).job.get("check", {}).get("parts", []):
		if row.has("now") and int(job.at) == int(row.n):
			return row.kind
	return ""


func _roundtrip(w: SimWorld, label: String, ticks: int) -> void:
	var path := "user://blueprint13-%s.sav" % label.replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(ticks)
	twin.run_ticks(ticks)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash %d ticks on" % [label, ticks])
	check_eq(Network13.count_check(loaded), [], "%s: the books balance" % label)


# ================================================================ random play
func test_random_play_seed_1() -> void:
	_random(1)


func test_random_play_seed_2() -> void:
	_random(2)


func test_random_play_seed_3() -> void:
	_random(3)


func test_random_play_seed_4() -> void:
	_random(4)


func test_random_play_seed_5() -> void:
	_random(5)


## Three bunkers, plans, the player's own orders, raids, power cuts and money going up and down. After every tick the books balance; a plan never moves money, stock or a
## bunker itself, never gives two orders at once, never stands still without a word, and every order it pays is one the player could have given.
func _random(seed_no: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no * 7919
	var w := _new({"seed": seed_no})
	var a := _model(w)
	_do(w, "blueprint13_copy", a, {"name": "Alpha"})
	var es := [a, _fresh(w), _fresh(w)]
	var quiet := {}   # bunker -> ticks its plan stood without a word and without work
	for t in 5000:
		if rng.randi() % 25 == 0:
			var e: Dictionary = es[rng.randi() % 3]
			var f: Dictionary = e.understrike_floors[rng.randi() % e.understrike_floors.size()]
			var skip := range(1, 8).filter(func(_n): return rng.randi() % 6 == 0)
			match rng.randi() % 14:
				0, 1, 2:
					w.submit({"type": "blueprint13_go", "issuer": 0, "building_id": int(e.id), "blueprint_id": [1, "works", "fortress"][rng.randi() % 3], "skip": skip, "now": rng.randi() % 5 > 0})
				3, 4, 5:
					w.submit({"type": "blueprint13_change", "issuer": 0, "building_id": int(e.id), "skip": skip, "now": rng.randi() % 5 > 0})
				6:
					if rng.randi() % 3 == 0:
						w.submit({"type": "blueprint13_cancel", "issuer": 0, "building_id": int(e.id)})
				7:
					w.submit({"type": "understrike_plan", "issuer": 0, "building_id": int(e.id), "floor_id": int(f.id), "kind": "wing", "template": "security", "x": rng.randi_range(-6, 11), "y": rng.randi_range(-5, 9)})
				8:
					for work in f.get("works", []):
						if work.state != "done":
							w.submit({"type": "understrike_work_decision", "issuer": 0, "building_id": int(e.id), "floor_id": int(f.id), "work_id": int(work.id), "choice": ["approve", "cancel"][rng.randi() % 2]})
				9:
					w.submit({"type": ["network13_clear_module", "network13_cancel_upgrade"][rng.randi() % 2], "issuer": 0, "building_id": int(e.id), "floor_id": int(f.id)})
				10:
					f.repair_ticks = rng.randi_range(20, 200)
					Understrike._track(w, e)
				11:
					w.submit({"type": "understrike_build_room", "issuer": 0, "building_id": int(e.id), "floor_id": int(f.id), "room": ["air", "power", "storage"][rng.randi() % 3]})
				12:
					w.factions[0].credits = [0, 300, 2000, 20000][rng.randi() % 4]
				13:
					w.submit({"type": "blueprint13_copy", "issuer": 0, "building_id": int(e.id), "name": "R%d" % t})
		if t % 97 == 0 and not B._saved(w, 0).is_empty():
			_plan_touches_nothing(w)
		w.step()
		_note(w)
		var errs := Network13.count_check(w) + Stock13.check(w)
		if not errs.is_empty():
			check(false, "seed %d tick %d: %s" % [seed_no, w.tick, errs[0]])
			return
		for e in es:
			var job := B.job_of(w, int(e.id))
			var idle: bool = not job.is_empty() and job.mode == "now" and job.why == "" and (int(job.at) == 0 or job.state[int(job.at) - 1] != "work")
			quiet[e.id] = int(quiet.get(e.id, 0)) + 1 if idle else 0
			if quiet[e.id] > 25:
				check(false, "seed %d tick %d: a plan stands without a word: %s" % [seed_no, w.tick, job])
				return
	check(log.any(func(ev): return ev.type == "Blueprint13PartDone") and log.any(func(ev): return ev.type == "Blueprint13Waits"), "seed %d: something happened: %s" % [seed_no, _types(log).size()])
	print("seed %d: %d orders, %s" % [seed_no, orders.size(), ["Started", "PartDone", "Waits", "Done", "Stopped"].map(func(k): return "%s %d" % [k, _types(log).count(k)])])


## The plan's own tick on a copy of this match: only its own state and the list of orders may change, by one order a bunker at most.
func _plan_touches_nothing(w: SimWorld) -> void:
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	for id in twin.sys_state.blueprint13.jobs:
		twin.sys_state.blueprint13.jobs[id].due = 0
	var before := twin.to_dict().duplicate(true)
	B.tick(twin)
	var after := twin.to_dict().duplicate(true)
	check(after.pending.size() - before.pending.size() <= before.sys_state.blueprint13.jobs.size(), "one order a bunker")
	for c in after.pending.slice(before.pending.size()):
		check(String(c.type) in ORDERS, "a normal order: %s" % c.type)
		check_eq(twin.preview_command(c), "", "one the player could give")
	for d in [before, after]:
		d.sys_state.erase("blueprint13")
		d.erase("pending")
		d.erase("next_cmd_id")
		d.erase("events")
		d.erase("event_log")
	check_eq(var_to_bytes(after).hex_encode().sha256_text(), var_to_bytes(before).hex_encode().sha256_text(), "the plan changes nothing itself")
