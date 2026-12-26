extends "res://tests/test_base.gd"
## G13 POP-04: beds, morale and its effects, automation at 1000 residents, the player's job override, civilian bunkers,
## the practice13_s3 rule, soldiers inside a dark guard post, and who may never run any of it.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Garrison = preload("res://sim/systems/garrison.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")

const ON := {"network13": true, "civil13": true, "land": true}


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(U.ENTRANCE, fid, cell, true)]
	return {}


func _fit(w: SimWorld, b: Dictionary, rooms: Array) -> void:
	for i in rooms.size():
		while (b.understrike_floors as Array).size() <= i:
			b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
		if String(rooms[i]) != "":
			b.understrike_floors[i].room = {"id": w._new_id(), "type": String(rooms[i]), "remaining_ticks": 0}


func _side_power(w: SimWorld, on: bool) -> void:
	w.factions[0].power_prod = 1000 if on else 0
	w.factions[0].power_use = 0


func _pstep(w: SimWorld, n: int = 1) -> void:
	for i in n:
		w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
		Power13.tick(w)
		People13.tick(w)


func _made(rooms: Array) -> Array:
	var w := make_world(ON)
	var b := _entrance(w, 0)
	_fit(w, b, rooms)
	_side_power(w, true)
	w.sys_state.food12.sides[0].food = 1000000
	_pstep(w)
	return [w, b]


func _people(w: SimWorld, b: Dictionary) -> Dictionary:
	return w.sys_state.people13[int(b.id)]


func _clinic(w: SimWorld, b: Dictionary) -> void:
	Life13._clinic_now(w, b.understrike_floors[0])


func test_beds_come_from_residential_floors() -> void:
	var m := _made(["", "residential", "commons"])
	check_eq(People13.capacity(m[1]), C3.HOUSING_PER_FLOOR + C3.BEDS_RESIDENTIAL, "a plain floor's bunks and the quarters; none in the commons")
	m[1].understrike_floors[1].room.remaining_ticks = 100
	check_eq(People13.capacity(m[1]), C3.HOUSING_PER_FLOOR, "no beds while it is built")


func test_morale_parts_and_clinic() -> void:
	var m := _made(["", "residential", "commons"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_clinic(w, b)
	_pstep(w, 30)
	var s := Life13.services(w, 0, int(b.id))
	check_eq(s.parts, {"food": 20, "housing": 20, "recreation": 20, "clinic": 20, "power": 20}, "everything served")
	check_eq(s.morale, 100, "morale reached the sum")
	check(s.births_percent == 150 and s.output_percent == 125, "effects: %d %d" % [s.births_percent, s.output_percent])
	b.understrike_floors[2].erase("room")
	b.understrike_floors[1].erase("room")
	_pstep(w, 40)
	s = Life13.services(w, 0, int(b.id))
	check_eq([s.parts.food, s.parts.recreation, s.parts.clinic], [14, 0, 20], "no canteen: food plain, no recreation")
	w.sys_state.food12.sides[0].food = 0
	_pstep(w, 2)
	check_eq(Life13.services(w, 0, int(b.id)).parts.food, 0, "hungry")


func test_morale_moves_births_work_and_pressure() -> void:
	var born := []
	var pressure := []
	for morale in [0, 50, 100]:
		var p := Xeno.place_new(1)
		Xeno.place_arrive(p, "adult", "idle", 4000)
		for i in 48:
			Xeno.place_step(p, C3.POP_RULES, {"fed": true, "air": true, "room": 10000, "morale": morale})
		born.append(int(p.born))
		p.pressure = 20
		Xeno.place_step(p, C3.POP_RULES, {"fed": true, "air": true, "room": 0, "morale": morale})
		pressure.append(int(p.pressure))
	check(born[0] < born[1] and born[1] < born[2] and born[2] <= born[1] * 2, "births by morale, modestly: %s" % str(born))
	check_eq(pressure, [17, 15, 13], "low morale keeps the pressure up")
	var out := []
	for morale in [0, 100]:
		var m := _made(["", "water_plant"])
		var w: SimWorld = m[0]
		var rec: Dictionary = w.sys_state.life13[int(m[1].id)]
		_pstep(w)
		var before := int(rec.made.water)
		Xeno.place_arrive(_people(w, m[1]), "adult", "idle", 400)
		for i in 24:
			rec.morale = morale
			rec.sick = 0
			_pstep(w)
		out.append(int(rec.made.water) - before)
	check(out[1] > out[0] and out[1] <= out[0] * 2, "work output by morale: %s" % str(out))


func test_a_thousand_residents_without_one_order() -> void:
	var rooms := ["power", "power", "residential", "residential", "residential", "residential", "residential", "life_support",
		"life_support", "water_plant", "water_plant", "medicine_lab", "hydroponics", "commons", "commons"]
	check_eq(rooms.size(), U.MAX_FLOORS, "it fits one bunker")
	var m := _made(rooms)
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_clinic(w, b)
	Xeno.place_arrive(_people(w, b), "adult", "idle", 800)
	Xeno.place_arrive(_people(w, b), "child", "none", 182)
	_pstep(w, 30 * 24)
	var page := People13.page(w, 0, int(b.id))
	check(page.total >= 900, "alive: %d" % page.total)
	for job in page.jobs:
		check_eq(job.filled, job.wanted, "every %s post filled" % job.job)
	var life := Life13.page(w, 0, int(b.id))
	check_eq(life.lines, [], "nothing short")
	check(Life13.services(w, 0, int(b.id)).morale >= 60, "morale %d" % Life13.services(w, 0, int(b.id)).morale)


func test_the_player_may_override_a_job() -> void:
	var m := _made(["", "water_plant"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_pstep(w)
	var rec := _people(w, b)
	var op := int((rec.cohorts["adult:pump_fitter"] as Array)[0])
	var free := int((rec.cohorts["adult:idle"] as Array).back())
	var order := func(id: int, job: String) -> Dictionary: return {"type": "civil13_job", "bunker_id": b.id, "resident_id": id, "job": job}
	check_eq(rejected_reason(do_cmd(w, 0, order.call(op, "idle"))), "", "stood down")
	check_eq(rejected_reason(do_cmd(w, 0, order.call(free, "pump_fitter"))), "", "placed")
	_pstep(w, 5)
	check_eq(People13.resident(w, 0, int(b.id), op).job, "idle", "the automation leaves them off")
	check_eq(People13.resident(w, 0, int(b.id), free).job, "pump_fitter", "and keeps the player's choice")
	check_eq((rec.cohorts["adult:pump_fitter"] as Array), [free], "the automation adds nobody beside them")
	check_eq(Life13.modules(w, b, rec)[0].filled, 5, "every post manned")
	check_eq(rejected_reason(do_cmd(w, 0, order.call(free, ""))), "", "given back")
	check_eq(rejected_reason(do_cmd(w, 0, order.call(op, ""))), "", "given back")
	check_eq(w.sys_state.life13[int(b.id)].manual, {}, "nothing kept")
	check_eq(rejected_reason(do_cmd(w, 0, order.call(12345, "idle"))), "That resident does not live in this bunker.", "unknown resident")
	var child := int((rec.cohorts["child:none"] as Array)[0])
	check_eq(rejected_reason(do_cmd(w, 0, order.call(child, "pump_fitter"))), "Only adults can work.", "children do not work")
	check_eq(rejected_reason(do_cmd(w, 0, order.call(op, "grower"))), "No finished module in this bunker needs that job.", "no such post")
	do_cmd(w, 0, order.call(free, "water_chemist"))
	b.understrike_floors[1].erase("room")
	_pstep(w)
	check_eq(w.sys_state.life13[int(b.id)].manual, {}, "the module gone, the choice goes")


func test_one_job_per_drawn_post() -> void:
	check_eq([C3.ROOM_POSTS.water_plant.size(), C3.ROOM_POSTS.medicine_lab.size(), C3.ROOM_POSTS.hydroponics.size()], [5, 6, 5], "posts drawn")
	var m := _made(["", "water_plant", "medicine_lab", "hydroponics"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	Xeno.place_arrive(_people(w, b), "adult", "idle", 20)
	_pstep(w)
	var jobs := People13.jobs_for(b)
	check_eq(jobs.size(), 16, "sixteen posts, each its own job")
	check(jobs.values().all(func(n): return n == 1), "one worker each, no full-floor multiple")
	var idle := int((_people(w, b).cohorts["adult:water_chemist"] as Array)[0])
	for id in (_people(w, b).cohorts[Xeno.IDLE] as Array):
		w.sys_state.life13[int(b.id)].manual[id] = "idle"   # every spare adult stood down
	do_cmd(w, 0, {"type": "civil13_job", "bunker_id": b.id, "resident_id": idle, "job": "idle"})
	_pstep(w)
	check_eq(Life13.page(w, 0, int(b.id)).supplies[2].missing, ["water_chemist"], "the missing worker is named")
	check_eq(Life13.modules(w, b, _people(w, b))[0].filled, 4, "four of five posts")


func test_set_civilian() -> void:
	var m := _made([""])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "civil13_set", "bunker_id": b.id, "on": true})), "", "set")
	check(Life13.page(w, 0, int(b.id)).civilian, "civilian")
	do_cmd(w, 0, {"type": "civil13_set", "bunker_id": b.id, "on": false})
	check(not Life13.services(w, 0, int(b.id)).civilian, "and back")


func test_practice13_s3() -> void:
	check(SimWorld.validate_config(SimWorld.default_config().merged({"network13": true, "practice13": true, "practice13_s3": true}, true)) != "", "needs civil13")
	var w := make_world(ON.merged({"practice13": true, "practice13_s3": true}))
	w.run_ticks(2)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	check_eq(ids.size(), 2, "two bunkers")
	var b: Dictionary = w.entities[ids[1]]
	check(Life13.page(w, 0, ids[1]).civilian, "one is civilian")
	check_eq(People13.neighbours(w, ids[0]), [ids[1]], "linked")
	var types: Array = b.understrike_floors.map(func(f): return Life13.floor_type(f))
	for type in C3.FLOORS:
		check(types.has(type), "one %s" % type)
	check(Life13.modules(w, b, _people(w, b)).any(func(x): return x.type == "clinic"), "and a clinic")
	w.sys_state.food12.sides[0].food = 100000
	w.run_ticks(1000)
	var page := Life13.page(w, 0, ids[1])
	check_eq(page.lines, [], "it holds: %s" % str(page.modules.map(func(x): return [x.type, x.state, x.filled])))


func test_soldiers_stay_in_a_dark_guard_post_and_can_leave() -> void:
	var w := make_world(ON)
	var b := _entrance(w, 0)
	_fit(w, b, ["security"])
	_side_power(w, true)
	w.run_ticks(2)
	var uid := w.spawn_unit("rifleman", 0, b.pos)
	Garrison.apply_command(w, {"type": "garrison", "issuer": 0, "building_id": b.id, "unit_ids": [uid]})
	check_eq(Garrison.place_inside(w, int(b.id), uid), "", "placed inside")
	check_eq(Garrison.occupants(w, int(b.id)).size(), 1, "inside")
	b.understrike_floors[0].room.cut13 = true
	Garrison.tick(w)
	check(not U.room_online(b, "security"), "the post is dark")
	check(w.entities.has(uid) and Garrison.occupants(w, int(b.id)).size() == 1, "they stay inside, unharmed")
	check_eq(Garrison.validate_command(w, {"type": "ungarrison", "issuer": 0, "building_id": b.id}), "", "and can leave")
	Garrison.apply_command(w, {"type": "ungarrison", "issuer": 0, "building_id": b.id})
	check(Garrison.occupants(w, int(b.id)).is_empty() and w.entities.has(uid), "they are out")


func test_no_other_side_ever_runs_it() -> void:
	for difficulty in ["easy", "normal", "hard"]:
		var w := make_world(ON.merged({"ai_difficulty": difficulty, "sides": [{"faction": "human_b", "stage": 8, "credits": 9000, "ai": true, "name": "B", "team": 0},
			{"faction": "machine", "stage": 8, "credits": 9000, "ai": true, "name": "M", "team": 1}]}))
		w.run_ticks(2)
		check(not Life13.may_build(w, 0) and not Life13.may_build(w, 1), difficulty + ": never")
		check(w.sys_state.get("life13", {}).is_empty(), difficulty + ": no supplies kept")
	# an old save (made with civil13 off) stays off
	var old := make_world({"network13": true})
	var b := _entrance(old, 0)
	old.run_ticks(5)
	var path := "user://housing13-old.sav"
	check_eq(SaveSystem.save(old, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check(loaded != null and not loaded.sys_state.has("life13") and not Life13.may_build(loaded, 0), "no civil rules in an old save")
	check_eq(Life13.floors_page(loaded, 0, int(b.id), int(b.understrike_floors[0].id)), [], "no build list")
