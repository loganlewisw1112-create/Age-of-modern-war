extends "res://tests/test_base.gd"
## G13 slice 3 LIFE-01a art: the water plant, medicine lab and hydroponics floors in the bunker view. The state, the workers, the store and the build
## stage come from Life13; the pictures are the exported layers of the design sheets; a floor that does not run does not move; the view never writes.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const Life = preload("res://presentation/view/life_view13.gd")

const TYPES := ["water_plant", "medicine_lab", "hydroponics"]
const JOBS := {"water_plant": 5, "medicine_lab": 6, "hydroponics": 5}
const LOOKS := ["work", "idle", "input", "nocrew", "power", "damaged", "build1", "build2", "build3"]


func _made(on := true) -> Array:
	var w := make_world({"network13": true, "civil13": true, "land": true} if on else {"network13": true, "land": true})
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var b := {}
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if b.is_empty() and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				b = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	for i in 3:
		while (b.understrike_floors as Array).size() <= i:
			b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
		b.understrike_floors[i].room = {"id": w._new_id(), "type": TYPES[i] if on else "workshop", "remaining_ticks": 0}
	w.factions[0].power_prod = 1000
	w.factions[0].power_use = 0
	if on:
		w.sys_state.food12.sides[0].food = 100000
		w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
		Power13.tick(w)
		People13.tick(w)
	Life.leave()
	return [w, b]


func _view(w: SimWorld, b: Dictionary, index := 0) -> Node2D:
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": w}
	v.entrance_id = int(b.id)
	v.floor_index = index
	v.content_rect = Rect2(0, 60, 1500, 640)
	return v


## Puts n adults on every job of the three floors (0 = none).
func _staff(w: SimWorld, b: Dictionary, n: int, skip := []) -> void:
	var co: Dictionary = People13.record(w, int(b.id)).cohorts
	for type in TYPES:
		for p in C3.room_jobs(type):
			var key := Xeno.cohort("adult", String(p[0]))
			var a: Array = []
			if not skip.has(String(p[0])):
				for i in n:
					a.append(1)
			co[key] = a


func _facts(w: SimWorld, b: Dictionary, i: int) -> Dictionary:
	Life.read(w, b)
	return Life.facts(b, b.understrike_floors[i])


## The module of floor i as the sim has it.
func _module(w: SimWorld, b: Dictionary, i: int) -> Dictionary:
	return Life13.modules(w, b, People13.record(w, int(b.id)))[i]


func _layers(type: String, look: String) -> Dictionary:
	Life.threaded = false
	Life._want("%s/%s" % [type, look])
	Life.threaded = true
	return Life._looks["%s/%s" % [type, look]].get("layers", {})


func test_each_sim_state_has_its_picture() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_staff(w, b, 3)
	for i in 3:
		var floor: Dictionary = b.understrike_floors[i]
		var held: Dictionary = Life13.record(w, int(b.id)).held
		held.erase(int(floor.id))
		check_eq(_module(w, b, i).state, "run", "%s runs in the sim" % TYPES[i])
		check_eq(_facts(w, b, i).look, "work", "%s works" % TYPES[i])
		for h in [["no_input", "input"], ["store_full", "idle"]]:
			held[int(floor.id)] = h[0]
			check_eq(_facts(w, b, i).look, h[1], "%s %s" % [TYPES[i], h[0]])
		held.erase(int(floor.id))
		floor.room.cut13 = true
		check_eq(_facts(w, b, i).look, "power", "%s without power" % TYPES[i])
		floor.room.erase("cut13")
		floor.room.enabled = false
		check_eq(_module(w, b, i).state, "off", "%s switched off in the sim" % TYPES[i])
		check_eq(_facts(w, b, i).look, "power", "%s switched off: dark, nobody there" % TYPES[i])
		check(not _facts(w, b, i).posts.has(true), "%s switched off: no worker" % TYPES[i])
		floor.room.erase("enabled")
		floor.repair_ticks = 40
		check_eq(_facts(w, b, i).look, "damaged", "%s damaged" % TYPES[i])
		floor.erase("repair_ticks")
	_staff(w, b, 0)
	for i in 3:
		check_eq(_facts(w, b, i).look, "nocrew", "%s without its crew" % TYPES[i])
	# machines are drawn running exactly when the floor produces: every state the sim knows, against Life13's own rule
	for state in ["run", "fit", "damaged", "off", "no_power", "no_crew", "no_input", "store_full"]:
		var runs: bool = Life13._working({"state": state}) and not state in ["no_input", "store_full"]
		check_eq(String(Life.LOOK_OF.get(state, "build1")) == "work", runs, "machines run in state %s" % state)
	Life.leave()


func test_build_stages_follow_the_work_done() -> void:
	var m := _made()
	var room: Dictionary = m[1].understrike_floors[0].room
	room.total13 = 900
	for c in [[900, "build1"], [601, "build1"], [600, "build2"], [301, "build2"], [300, "build3"], [1, "build3"]]:
		room.remaining_ticks = c[0]
		check_eq(_facts(m[0], m[1], 0).look, c[1], "%d of 900 ticks left" % c[0])
		check(not Life.facts(m[1], m[1].understrike_floors[0]).posts.has(true), "nobody at a post while it is built")
	room.remaining_ticks = 0
	check(not _facts(m[0], m[1], 0).look.begins_with("build"), "done")
	Life.leave()


func test_one_worker_a_filled_post_and_an_empty_post_stays_empty() -> void:
	var m := _made()
	for i in 3:
		var type: String = TYPES[i]
		var jobs: Array = C3.room_jobs(type)
		check_eq(jobs.size(), JOBS[type], "%s posts in the sim" % type)
		check_eq(int(Life.manifest(type).posts), jobs.size(), "%s: a drawn worker for every job" % type)
		check(jobs.all(func(p): return int(p[1]) == 1), "%s: one worker a job" % type)
		for gone in jobs.size():
			_staff(m[0], m[1], 3, [String(jobs[gone][0])])
			var f := _facts(m[0], m[1], i)
			check_eq(f.posts.count(true), int(_module(m[0], m[1], i).filled), "%s: as many as the sim has" % type)
			check(not f.posts[gone], "%s: %s is missing" % [type, jobs[gone][0]])
			f.look = "work"
			var names := {}
			for t in 144:
				for p in Life.parts(_layers(type, "work"), f, t / 8.0):
					if String(p[1]).begins_with("crew"):
						names[p[1]] = true
			check_eq(names.size(), jobs.size() - 1, "%s: workers drawn" % type)
			check(not names.has("crew%d" % gone), "%s: post %d stays empty" % [type, gone])
	Life.leave()


func test_store_steps() -> void:
	for c in [[0, 90, 0], [1, 90, 1], [29, 90, 1], [30, 90, 2], [59, 90, 2], [60, 90, 3], [89, 90, 3], [90, 90, 4], [95, 90, 4], [5, 0, 0]]:
		check_eq(Life.step(c[0], c[1]), c[2], "%d of %d" % [c[0], c[1]])
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	for c in [["water", 0, "store"], ["water", 2, "storew"], ["medicine", 1, "store"]]:
		var cap := Stock13.capacity(w, b, c[0])
		check(cap > 3, "%s has a store" % c[0])
		for part in [[0, 0], [cap / 2, 2], [cap, 4]]:
			Life13._put_stock(w, b, c[0], int(part[0]) - Life13.level(w, b, c[0]))
			check_eq(_facts(w, b, int(c[1]))[c[2]], part[1], "%s at %d of %d on %s" % [c[0], part[0], cap, TYPES[c[1]]])
	for part in [[0, 0], [360, 2], [720, 4]]:
		w.sys_state.food12.sides[0].food = part[0]
		check_eq(_facts(w, b, 2).store, part[1], "food crates at %d" % part[0])
	# the five steps are five different pictures
	for type in TYPES:
		var l := _layers(type, "work")
		for name in ["store", "storew"] if type == "hydroponics" else ["store"]:
			var seen := {}
			for k in 5:
				var h: Array = []
				for bd in l[name].bands:
					h.append([bd, l[name].bands[bd][k]])
				seen[hash(h)] = true
			check_eq(seen.size(), 5, "%s %s has five levels" % [type, name])
	Life.leave()


## What is drawn at time t, without the tile data.
func _drawn(type: String, look: String, f: Dictionary, t: float) -> int:
	var l := _layers(type, look)
	var out: Array = []
	for p in Life.parts(l, f, t):
		out.append([p[0], p[1], l[p[1]].bands[p[0]][p[2]]])
	return hash(out)


func test_nothing_moves_when_the_floor_stands() -> void:
	for type in TYPES:
		for look in LOOKS:
			var on: Array = []
			on.resize(JOBS[type])
			on.fill(not look in ["nocrew", "power", "damaged"] and not look.begins_with("build"))
			var f := {"type": type, "look": look, "posts": on, "store": 2, "storew": 2}
			var seen := {}
			for k in 144:
				seen[_drawn(type, look, f, k / 8.0)] = true
			if look == "work":
				check(seen.size() >= 48, "%s: machines and workers move (%d pictures)" % [type, seen.size()])
			elif look == "input":
				check(seen.size() <= 2, "%s: only the amber lamp blinks (%d)" % [type, seen.size()])
			elif look == "damaged":
				check(seen.size() > 1, "%s: smoke moves" % type)
				check(not _layers(type, look).has("crew0"), "%s: nobody at a damaged floor's posts" % type)
			else:
				check_eq(seen.size(), 1, "%s %s stands still" % [type, look])
			Life.leave()


func test_the_view_draws_the_life_floor() -> void:
	var m := _made()
	_staff(m[0], m[1], 3)
	for i in 3:
		var v := _view(m[0], m[1], i)
		var floor: Dictionary = m[1].understrike_floors[i]
		check(FFV.uses(floor, "hall"), "the picture is used")
		check(not v.has_lips(floor), "the picture has its own front edge")
		Life.threaded = false
		Life.read(m[0], m[1])
		var items: Array = v._object_items(floor)
		Life.threaded = true
		var mine: Array = items.filter(func(it): return (it[1] as Callable).get_method() == "_draw_part")
		check(mine.size() > 20, "%s: bands in the sorted pass (%d)" % [TYPES[i], mine.size()])
		var keys := {}
		for it in mine:
			keys[int(floor(it[0]))] = true
			check(float(it[0]) >= 0.5 and float(it[0]) < 36.0, "sorted by x + y")
		check(keys.size() > 15, "machines stand behind and in front of vehicles (%d bands)" % keys.size())
		check(items.any(func(it): return (it[1] as Callable).get_bound_arguments().has("lift_rim")), "the lift is still drawn")
		check(items.any(func(it): return (it[1] as Callable).get_bound_arguments().has("stairs_rail")), "the stairs are still drawn")
		v.free()
	Life.leave()


func test_pictures_load_ahead_off_the_main_thread() -> void:
	var m := _made()
	_staff(m[0], m[1], 3)
	Life.pulse(m[0], m[1], false)
	check(Life._facts.is_empty(), "the sim is not asked while a step runs")
	Life.pulse(m[0], m[1], true)
	check_eq(Life._looks.size(), 3, "all three floors of the bunker start loading at once")
	check(Life._looks.values().all(func(l): return l.state != "ready"), "nothing is decoded in the frame that asks")
	var worst := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not Life._looks.values().all(func(l): return l.state == "ready"):
		var before := 0
		for l in Life._looks.values():
			before += l.get("pages", []).size()
		Life.pulse(m[0], m[1], true)
		var after := 0
		for l in Life._looks.values():
			after += l.get("pages", []).size()
		worst = maxi(worst, after - before)
		OS.delay_msec(2)
	check(Life._looks.values().all(func(l): return l.state == "ready"), "they arrive")
	check(worst <= 1, "at most one texture a frame (%d)" % worst)
	# a new state keeps the old picture until its own is whole
	var floor: Dictionary = m[1].understrike_floors[0]
	Life._picture(m[1], floor)
	floor.room.cut13 = true
	Life.read(m[0], m[1])
	check(Life._picture(m[1], floor) == Life._looks["water_plant/work"], "the last picture stays")
	Life.leave()
	check(Life._looks.is_empty() and Life._facts.is_empty(), "closing the bunker frees them")


func test_the_view_writes_nothing() -> void:
	var m := _made()
	_staff(m[0], m[1], 1)
	var before: String = m[0].state_hash()
	var state := var_to_str(m[0].sys_state) + var_to_str(m[1])
	Life.threaded = false
	for i in 3:
		var v := _view(m[0], m[1], i)
		Life.pulse(m[0], m[1], true)
		v._object_items(m[1].understrike_floors[i])
		v.free()
	Life.threaded = true
	check_eq(m[0].state_hash(), before, "state hash")
	check(var_to_str(m[0].sys_state) + var_to_str(m[1]) == state, "every field")
	Life.leave()


func test_off_loads_none_of_it() -> void:
	var m := _made(false)
	Life._man.clear()
	for i in 3:
		var floor: Dictionary = m[1].understrike_floors[i]
		Life.pulse(m[0], m[1], true)
		var v := _view(m[0], m[1], i)
		check(not FFV.uses(floor, "hall"), "a G12 module is drawn as before")
		check(v.has_lips(floor), "with the hall's front lips")
		v._object_items(floor)
		v.free()
	check(Life._man.is_empty() and Life._looks.is_empty() and Life._facts.is_empty(), "no manifest, no picture, no question")


func test_every_look_is_shipped() -> void:
	for type in TYPES:
		var man := Life.manifest(type)
		check_eq(man.get("origin"), [880.0, 300.0], "%s: tile (0, 0) in the crop" % type)
		for look in LOOKS:
			var l: Dictionary = man.get("looks", {}).get(look, {})
			for k in ["ground", "atlas", "quads"]:
				check(l.has(k) and FileAccess.file_exists(Life.DIR % type + String(l.get(k, ""))), "%s %s %s" % [type, look, k])
