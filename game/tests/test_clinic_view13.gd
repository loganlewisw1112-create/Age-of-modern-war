extends "res://tests/test_base.gd"
## G13 slice 3 LIFE-03a: the clinic wing in the bunker view, behind the north and the west wall. Its look, medics, cabinet and build stage come from the
## simulation; the furniture blocks walking where it stands; pictures load ahead; the view never writes.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const Life = preload("res://presentation/view/life_view13.gd")
const View = preload("res://presentation/view/clinic_view13.gd")

const LOOKS := ["work", "quiet", "input", "nocrew", "power", "damaged", "off", "build1", "build2", "build3"]
const NORTH := Vector2i(3, -3)
const WEST := Vector2i(-4, 2)


## A bunker of one floor with a clinic behind each wall in `at`, power on, two medics a clinic, one sick, medicine in stock.
func _made(at: Array) -> Array:
	var w := make_world({"network13": true, "civil13": true, "land": true})
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var b := {}
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if b.is_empty() and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				b = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	if (b.understrike_floors as Array).is_empty():
		b.understrike_floors.append(U._new_floor(w, b, 1, "soft rock"))
	for o in at:
		_wing(w, b.understrike_floors[0], o)
	w.factions[0].power_prod = 1000
	w.factions[0].power_use = 0
	w.sys_state.food12.sides[0].food = 100000
	w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
	Power13.tick(w)
	People13.tick(w)
	_medics(w, b, 2 * at.size())
	Life13.record(w, int(b.id)).sick = 1
	_medicine(w, b, 6)
	Life.leave()
	return [w, b]


## A finished clinic as crews leave it: the simulation's own access rule says where its door is.
func _wing(w: SimWorld, floor: Dictionary, o: Vector2i) -> Dictionary:
	var rect := Rect2i(o, C3.WINGS.clinic.size)
	var cells: Array = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	var acc: Dictionary = Works._access(Works.cells_state(floor), rect, cells, false)
	if not floor.has("works"):
		floor.works = []
	var work := {"id": w._new_id(), "kind": "wing", "template": "clinic", "origin": o, "size": rect.size, "cells": cells + acc.corridor,
		"doors": acc.doors, "done": cells.size() + acc.corridor.size(), "state": "done", "shored": []}
	floor.works.append(work)
	return work


func _medics(w: SimWorld, b: Dictionary, n: int) -> void:
	var a: Array = []
	a.resize(n)
	a.fill(1)
	People13.record(w, int(b.id)).cohorts[Xeno.cohort("adult", "medic")] = a


func _medicine(w: SimWorld, b: Dictionary, n: int) -> void:
	Life13._put_stock(w, b, "medicine", n - Life13.level(w, b, "medicine"))


func _facts(w: SimWorld, b: Dictionary, i := 0) -> Dictionary:
	View.read(w, b)
	return View.facts(b, b.understrike_floors[0], b.understrike_floors[0].works[i])


func _view(w: SimWorld, b: Dictionary) -> Node2D:
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": w}
	v.entrance_id = int(b.id)
	v.floor_index = 0
	v.content_rect = Rect2(0, 60, 1500, 640)
	v._update_dig()
	return v


func _layers(look: String) -> Dictionary:
	Life.threaded = false
	Life._want("clinic/" + look)
	Life.threaded = true
	return Life._looks["clinic/" + look].get("layers", {})


## The clinic's items of the view's sorted pass: [[sort key, layer name]].
func _items(v: Node2D, floor: Dictionary) -> Array:
	Life.threaded = false
	v._t = 1.0      # at the first moment every moving part is at rest
	var all: Array = v._object_items(floor)
	Life.threaded = true
	return all.filter(func(it): return (it[1] as Callable).get_method() == "_part_at").map(func(it): return [it[0], (it[1] as Callable).get_bound_arguments()[3][1]])


func test_each_sim_state_has_its_picture() -> void:
	for at in [NORTH, WEST]:
		var m := _made([at])
		var w: SimWorld = m[0]
		var b: Dictionary = m[1]
		var floor: Dictionary = b.understrike_floors[0]
		var work: Dictionary = floor.works[0]
		check_eq(_facts(w, b).look, "work", "%s: works while somebody is ill" % at)
		Life13.record(w, int(b.id)).sick = 0
		check_eq(_facts(w, b).look, "quiet", "nobody ill")
		Life13.record(w, int(b.id)).sick = 1
		_medicine(w, b, 0)
		check_eq(_facts(w, b).look, "input", "no medicine")
		check_eq(_facts(w, b).posts, [true, true], "the medics are still there")
		_medicine(w, b, 6)
		_medics(w, b, 0)
		check_eq(_facts(w, b).look, "nocrew", "no medics")
		_medics(w, b, 2)
		work.cut13 = true
		check_eq(_facts(w, b).look, "power", "no power")
		check_eq(_facts(w, b).posts, [false, false], "nobody at a post without power")
		work.erase("cut13")
		work.enabled = false
		check_eq(_facts(w, b).look, "off", "switched off")
		check_eq(_facts(w, b).posts, [false, false], "nobody at a post when switched off")
		work.erase("enabled")
		floor.repair_ticks = 40
		check_eq(_facts(w, b).look, "damaged", "damaged")
		floor.erase("repair_ticks")
		Life13.record(w, int(b.id)).held[int(floor.id)] = "store_full"
		check_eq(_facts(w, b).look, "work", "another room's full store does not stop the clinic")
		Life.leave()


func test_every_look_has_its_whole_picture() -> void:
	var man: Dictionary = Life.manifest("clinic")
	check_eq(int(man.posts), int(C3.WING_JOBS.clinic[1]), "a drawn medic for every post")
	var seen := {}
	for look in LOOKS:
		check(man.looks.has(look), "%s is exported" % look)
		var l := _layers(look)
		for name in ["still", "doorn", "doorw", "rockx", "rocky"]:
			check(l.has(name), "%s has %s" % [look, name])
		check_eq(l.has("motion"), look in ["work", "damaged"], "%s: moving parts" % look)
		check_eq(l.has("crew1"), look in ["work", "quiet", "input"], "%s: medics" % look)
		check(look.begins_with("build") or not (l.doorn.bands as Dictionary).is_empty() and not (l.doorw.bands as Dictionary).is_empty(), "%s: a doorway for both walls" % look)
		seen[hash(FileAccess.get_file_as_bytes("res://assets/art/g13_life/clinic/%s.png" % look))] = true
		Life.leave()
	check_eq(seen.size(), LOOKS.size(), "every look is a picture of its own")


func test_build_stages_follow_the_fitting_out() -> void:
	var m := _made([NORTH])
	var work: Dictionary = m[1].understrike_floors[0].works[0]
	var total := int(C3.WINGS.clinic.fit_ticks)
	work.state = "fitting"
	for c in [[total, "build1"], [total * 2 / 3 + 1, "build1"], [total * 2 / 3, "build2"], [total / 3 + 1, "build2"], [total / 3, "build3"], [1, "build3"]]:
		work.fit_ticks = c[0]
		var f := _facts(m[0], m[1])
		check_eq(f.look, c[1], "%d of %d ticks left" % [c[0], total])
		check_eq([f.posts, f.store], [[], 0], "no medics and an empty cabinet while it is built")
	work.erase("fit_ticks")
	work.state = "done"
	check_eq(_facts(m[0], m[1]).look, "work", "done")
	work.state = "digging"
	check(not View.uses(work), "bare rock while it is dug")
	Life.leave()


func test_the_cabinet_shows_the_stock() -> void:
	var m := _made([WEST])
	var cap := Stock13.capacity(m[0], m[1], "medicine")
	check(cap > 3, "the clinic has a cupboard")
	for part in [[0, 0], [1, 1], [cap / 2, 2], [cap - 1, 3], [cap, 4]]:
		_medicine(m[0], m[1], part[0])
		check_eq(_facts(m[0], m[1]).store, part[1], "%d of %d" % [part[0], cap])
	for look in ["work", "quiet", "nocrew", "damaged", "off", "power"]:
		var l: Dictionary = _layers(look).store
		var seen := {}
		for k in 5:
			seen[hash(l.bands.keys().map(func(b): return [b, l.bands[b][k]]))] = true
		check_eq(seen.size(), 5, "%s: five levels" % look)
	Life.leave()


func test_medics_stand_only_at_filled_posts() -> void:
	var m := _made([NORTH, WEST])
	for n in 5:
		_medics(m[0], m[1], n)
		var mods: Array = Life13.modules(m[0], m[1], People13.record(m[0], int(m[1].id)))
		for i in 2:
			var f := _facts(m[0], m[1], i)
			check_eq(f.posts.count(true), int(mods[i].filled), "clinic %d of 2, %d medics" % [i + 1, n])
			var names := {}
			for t in 240:
				for p in View.parts({"layers": _layers("work")}, f, t / 8.0, "", []):
					if String(p[1]).begins_with("crew"):
						names[p[1]] = true
			check_eq(names.size(), int(mods[i].filled), "drawn medics")
	Life.leave()


func test_nothing_moves_when_the_clinic_stands() -> void:
	for look in LOOKS:
		var f := {"type": "clinic", "look": look, "posts": [look == "work" or look == "quiet" or look == "input"], "store": 2, "storew": 0}
		var l := _layers(look)
		var seen := {}
		for k in 240:
			var out: Array = []
			for p in View.parts({"layers": l}, f, k / 8.0, "n", ["x", "y"]):
				out.append([p[0], p[1], l[p[1]].bands[p[0]][p[2]]])
			seen[hash(out)] = true
		if look == "work":
			check(seen.size() > 100, "monitors, drips and a medic move (%d pictures)" % seen.size())
		elif look == "damaged":
			check(seen.size() > 5, "the fire moves (%d)" % seen.size())
		else:
			check_eq(seen.size(), 1, "%s stands still" % look)
		Life.leave()


func test_the_door_stands_where_the_simulation_opens_the_wall() -> void:
	var m := _made([NORTH, WEST])
	var floor: Dictionary = m[1].understrike_floors[0]
	var v := _view(m[0], m[1])
	View.read(m[0], m[1])
	for i in 2:
		var work: Dictionary = floor.works[i]
		var s: String = ["n", "w"][i]
		check_eq(View.side(work), s, "the wall")
		check_eq([work.origin + View.DOOR[s][0]], work.doors, "%s: the door's tile" % s)
		check(View.has_door(work, v._dig.open), "%s: open to the hall" % s)
	var names := {}
	for it in _items(v, floor):
		names[it[1]] = true
	check(names.has("doorn") and names.has("doorw"), "both doorways are drawn")
	v.free()
	# a wing dug deep in the rock: its passage ends at the same tile
	for o in [Vector2i(3, -4), Vector2i(-5, 3)]:
		var deep := _made([o])
		var work: Dictionary = deep[1].understrike_floors[0].works[0]
		var v2 := _view(deep[0], deep[1])
		if Works.diggable(o):
			check_eq(work.doors.size(), 1, "%s: the passage has the door" % o)
			check(View.has_door(work, v2._dig.open), "%s: a doorway to its passage" % o)
		check(not View.has_door(work, {}), "%s: none without a passage" % o)
		v2.free()
	Life.leave()


func test_the_view_draws_the_wing() -> void:
	for at in [NORTH, WEST]:
		var m := _made([at])
		var floor: Dictionary = m[1].understrike_floors[0]
		View.read(m[0], m[1])
		var v := _view(m[0], m[1])
		var mine := _items(v, floor)
		check(mine.size() > 12, "%s: bands in the sorted pass (%d)" % [at, mine.size()])
		for it in mine:
			check(float(it[0]) > at.x + at.y - 0.6 and float(it[0]) < at.x + at.y + 8.0, "sorted by the hall's x + y")
		var names := {}
		for it in mine:
			names[it[1]] = true
		for n in ["still", "store", "motion", "crew0", "crew1", "rockx", "rocky"]:
			check(names.has(n), "%s: %s is drawn" % [at, n])
		var old: Array = v._object_items(floor).filter(func(it):
			var a: Array = (it[1] as Callable).get_bound_arguments()
			return (it[1] as Callable).get_method() == "_sprite" and String(a[0]) in ["bk_bunk", "bk_lockers"] and (Vector2(a[1]).x < 0.0 or Vector2(a[1]).y < 0.0))
		check_eq(old.size(), 0, "%s: no stand-in furniture" % at)
		# the low hall wall beside the door: after everything of the wing that it hides, before whoever stands in the hall
		var low := {}
		for it in v._object_items(floor):
			var a: Array = (it[1] as Callable).get_bound_arguments()
			if (it[1] as Callable).get_method() == "_sprite" and String(a[0]).begins_with("part_") and Vector2i(a[1]) in View.front(floor.works[0]):
				low[Vector2i(a[1])] = maxf(float(it[0]), float(low.get(Vector2i(a[1]), -99.0)))
		check_eq(low.size(), View.front(floor.works[0]).size() - 1, "%s: a low wall on every tile but the door's" % at)
		for c in low:
			check(low[c] > c.x + c.y + 0.51 and low[c] < c.x + c.y + 1.0, "%s: the low wall at %s hides the furniture behind it" % [at, c])
		var order: Array = View.parts({"layers": _layers("work")}, View.facts(m[1], floor, floor.works[0]), 1.0, "", ["y", "x"]).map(func(p): return p[1]).filter(func(n): return String(n).begins_with("rock"))
		check_eq(order.slice(0, 2), ["rockx", "rocky"], "the side wall is drawn over the corner")
		check_eq(order.size(), 7, "a rock wall for each of the seven tiles")
		for it in mine:
			if String(it[1]).begins_with("rock"):
				var tile := roundf(float(it[0]) + 0.5)
				check(float(it[0]) > tile - 0.6 and float(it[0]) < tile - 0.5, "%s: over the view's plain rock, under the cladding" % at)
		v.plan_mode = {"kind": "wing", "template": "clinic"}   # a dig tool drops the rock to floor level
		v._update_dig()
		for it in _items(v, floor):
			check(not String(it[1]).begins_with("rock"), "%s: no rock wall over the plan" % at)
		v.free()
		Life.leave()


func test_furniture_blocks_walking() -> void:
	var blocked := {}
	for c in Life.manifest("clinic").blocked:
		blocked[Vector2i(int(c[0]), int(c[1]))] = true
	check(blocked.size() >= 6, "beds, cabinet and couch stand on %d tiles" % blocked.size())
	for at in [NORTH, WEST]:
		var m := _made([at])
		var floor: Dictionary = m[1].understrike_floors[0]
		var g: Dictionary = Floor11._grid(floor)
		var free := {}
		for y in 3:
			for x in 4:
				var c := Vector2i(x, y)
				check_eq(g.blocked.has(at + c), blocked.has(c), "%s: tile %s" % [at, c])
				if not blocked.has(c):
					free[c] = true
		var reach := [View.DOOR[View.side(floor.works[0])][0]]   # from the door every free tile can be walked to
		check(free.has(reach[0]), "the door's tile is free")
		for c in reach:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if free.has(c + d) and not reach.has(c + d):
					reach.append(c + d)
		check_eq(reach.size(), free.size(), "%s: every free tile is reached from the door" % at)
	Life.leave()


func test_pictures_load_ahead_off_the_main_thread() -> void:
	var m := _made([NORTH, WEST])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	View.pulse(w, b, false)
	check(Life._facts.is_empty(), "the sim is not asked while a step runs")
	View.pulse(w, b, true)
	check_eq(Life._looks.keys(), ["clinic/work"], "two wings alike share one picture")
	check(Life._looks["clinic/work"].state == "load", "nothing is decoded in the frame that asks")
	var worst := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and Life._looks["clinic/work"].state != "ready":
		var before: int = Life._looks["clinic/work"].get("pages", []).size()
		View.pulse(w, b, true)
		Life.pulse(w, b, true)
		worst = maxi(worst, Life._looks["clinic/work"].get("pages", []).size() - before)
		OS.delay_msec(2)
	check_eq(Life._looks["clinic/work"].state, "ready", "it arrives and the life floors' pulse keeps it")
	check(worst <= 1, "at most one texture a frame (%d)" % worst)
	var floor: Dictionary = b.understrike_floors[0]
	var shown: Dictionary = View.picture(b, floor, floor.works[0])
	check(not shown.is_empty(), "drawn")
	_medicine(w, b, 0)
	View.read(w, b)
	check(View.picture(b, floor, floor.works[0]) == shown, "the last picture stays until the next one is whole")
	floor.works.remove_at(1)
	View.read(w, b)
	check_eq(Life._facts.size(), 1, "a wing that is gone is forgotten")
	Life.leave()
	check(Life._looks.is_empty() and Life._facts.is_empty(), "closing the bunker frees them")
	View.pulse(w, b, true)
	check_eq(Life._facts.size(), 1, "opened again in the same tick (a paused game): asked again")
	Life.leave()


func test_the_view_never_writes() -> void:
	var m := _made([NORTH, WEST])
	var before := hash(var_to_str([m[1], m[0].sys_state]))
	var v := _view(m[0], m[1])
	View.pulse(m[0], m[1], true)
	_items(v, m[1].understrike_floors[0])
	check_eq(hash(var_to_str([m[1], m[0].sys_state])), before, "the simulation is as it was")
	v.free()
	Life.leave()
