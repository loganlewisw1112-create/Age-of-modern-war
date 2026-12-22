extends "res://tests/test_base.gd"
## G13 POP-01. The first test is the contract test (written before the code): residents run on sim/xeno12.gd itself, as
## integer cohorts whose books balance through the same audit as the ecology's.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")

const FED := {"fed": true, "air": true, "room": 1000}


func _place(adults: int, children: int = 0, elders: int = 0) -> Dictionary:
	var p := Xeno.place_new(7)
	Xeno.place_arrive(p, "adult", "idle", adults)
	Xeno.place_arrive(p, "child", "none", children)
	Xeno.place_arrive(p, "elder", "none", elders)
	return p


func _books(before: Dictionary, p: Dictionary) -> Array:
	return Xeno.place_audit(before, p)


func test_contract_residents_run_on_xeno12() -> void:
	var p := _place(200, 40, 200)
	check_eq(Xeno.place_total(p), 440, "arrivals are counted")
	check_eq(int(p.moved_in), 440, "and booked as moved in")
	check_eq(int(p.cohorts["adult:idle"][0]), 7000001, "an id is (place of birth, serial)")
	for i in 240:
		var before := Xeno.place_counts(p)
		var t0 := Xeno.place_total(p)
		var t := [int(p.born), int(p.moved_in), int(p.died), int(p.moved_out)]
		Xeno.place_step(p, C3.POP_RULES, FED)
		var errs := _books(before, p)
		check(errs.is_empty(), "step %d books: %s" % [i, str(errs)])
		check_eq(Xeno.place_total(p) - t0, int(p.born) - t[0] + int(p.moved_in) - t[1] - (int(p.died) - t[2]) - (int(p.moved_out) - t[3]),
			"change = born + moved in - died - moved out")
		for k in p.cohorts:
			check(p.cohorts[k] is Array and p.cohorts[k].all(func(id): return id is int), "integer ids")
	check(int(p.born) > 0, "ten days give births")
	check(int(p.died) > 0, "and elders die")
	check(int(Xeno.place_counts(p)["elder:none"]) + int(p.died) > 200, "adults age into elders")


func test_audit_catches_a_lost_resident() -> void:
	var p := _place(50)
	var before := Xeno.place_counts(p)
	Xeno.place_step(p, C3.POP_RULES, FED)
	(p.cohorts["adult:idle"] as Array).pop_back()
	check(not _books(before, p).is_empty(), "a resident who vanishes shows in the audit")


func test_no_births_without_room_food_or_air() -> void:
	for cond in [{"fed": true, "air": true, "room": 0}, {"fed": false, "air": true, "room": 100}, {"fed": true, "air": false, "room": 100}]:
		var p := _place(500)
		for i in 48:
			Xeno.place_step(p, C3.POP_RULES, cond)
		check_eq(int(p.born), 0, "no births with %s" % str(cond))


func test_births_stop_at_the_free_bunks() -> void:
	var p := _place(12000)
	for i in 48:
		Xeno.place_step(p, C3.POP_RULES, {"fed": true, "air": true, "room": 1})
	check_eq(int(p.born), 48, "never more births in a step than there are free bunks")


func test_hunger_health_pressure_and_deaths() -> void:
	var p := _place(400)
	for i in 9:
		Xeno.place_step(p, C3.POP_RULES, {"fed": false, "air": true, "room": 100})
	check_eq(int(p.health), 82, "hunger costs 2 health a step")
	check_eq(int(p.pressure), 45, "pressure rises")
	check_eq(Xeno.place_refugees(p, C3.POP_RULES), 0, "below the line nobody wants to leave")
	Xeno.place_step(p, C3.POP_RULES, {"fed": false, "air": true, "room": 100})
	check(Xeno.place_refugees(p, C3.POP_RULES) > 0 or int(p.acc.get("refugee", 0)) > 0, "at the line they do")
	check_eq(int(p.died), 0, "no one starves while health is high")
	for i in 60:
		Xeno.place_step(p, C3.POP_RULES, {"fed": false, "air": true, "room": 100})
	check(int(p.died) > 0, "a long famine kills")
	var h := int(p.health)
	Xeno.place_step(p, C3.POP_RULES, FED)
	check_eq(int(p.health), mini(100, h + 2), "fed again, health returns")


func test_jobs_are_adults_only_and_stable() -> void:
	var p := _place(5, 6, 3)
	Xeno.place_assign(p, {"mechanic": 4, "technician": 4})
	var c := Xeno.place_counts(p)
	check_eq(int(c.get("adult:mechanic", 0)), 4, "slots filled from idle adults")
	check_eq(int(c.get("adult:technician", 0)), 1, "only as many as there are adults")
	check_eq(int(c.get("child:none", 0)), 6, "children never work")
	var mech: Array = (p.cohorts["adult:mechanic"] as Array).duplicate()
	Xeno.place_assign(p, {"mechanic": 2, "technician": 0})
	check_eq(p.cohorts["adult:mechanic"], mech.slice(0, 2), "the longest-serving keep the job")
	check_eq(int(Xeno.place_counts(p).get("adult:idle", 0)), 3, "the others are idle again")


func test_move_keeps_identity() -> void:
	var a := _place(10)
	var b := Xeno.place_new(8)
	var ba := Xeno.place_counts(a)
	var bb := Xeno.place_counts(b)
	Xeno.place_ledger_clear(a)
	Xeno.place_ledger_clear(b)
	var moved := Xeno.place_move(a, b, 4)
	check_eq(moved.size(), 4, "four move")
	check_eq(int(a.moved_out), 4, "booked out")
	check_eq(int(b.moved_in), 4, "booked in")
	check(_books(ba, a).is_empty() and _books(bb, b).is_empty(), "both books balance")
	for id in moved:
		check(b.cohorts["adult:idle"].has(id), "resident %d keeps its id" % id)


# ================================================================ in a match: bunkers, floors, jobs, food, power, links
const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Links13 = preload("res://sim/systems/links13.gd")

const ON := {"network13": true, "civil13": true}


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(U.ENTRANCE, fid, cell, true)]
	return {}


func _room(w: SimWorld, b: Dictionary, i: int, type: String) -> void:
	while (b.understrike_floors as Array).size() <= i:
		b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
	b.understrike_floors[i].room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}


func _side_power(w: SimWorld, on: bool) -> void:
	w.factions[0].power_prod = 1000 if on else 0
	w.factions[0].power_use = 0


## Grid and residents alone, one population step forward.
func _pstep(w: SimWorld) -> void:
	w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
	Power13.tick(w)
	People13.tick(w)


func test_founding_jobs_and_page() -> void:
	var off := make_world({"network13": true})
	_entrance(off, 0)
	off.run_ticks(5)
	check(not off.sys_state.has("people13"), "no residents with civil13 off")
	var w := make_world(ON)
	var b := _entrance(w, 0)
	_room(w, b, 0, "workshop")
	_room(w, b, 1, "air")
	w.run_ticks(2)
	var rec: Dictionary = w.sys_state.people13[int(b.id)]
	check_eq(int(rec.moved_in), 18, "the founding crew")
	var h := w.state_hash()
	var page := People13.page(w, 0, int(b.id))
	var one := People13.resident(w, 0, int(b.id), int(page.floors[0].ids[0]))
	check_eq(w.state_hash(), h, "reading changes nothing")
	check_eq(page.total, 18, "total")
	check_eq(page.capacity, 2 * C3.HOUSING_PER_FLOOR, "bunks from dug floors")
	check_eq(page.bands, {"child": 4, "adult": 12, "elder": 2}, "age bands")
	check_eq(page.jobs, [{"job": "mechanic", "wanted": 4, "filled": 4}, {"job": "technician", "wanted": 2, "filled": 2}], "jobs from rooms")
	check_eq(page.floors[0].residents + page.floors[1].residents, 18, "everyone has a home")
	check(one.name.contains(" ") and one.floor >= 1 and one.health == 100, "a resident: %s" % str(one))
	check_eq(People13.page(w, 1, int(b.id)), {}, "no page for another side")
	check_eq(People13.resident(w, 1, int(b.id), one.id), {}, "nor a resident")
	b.owner = 1
	w.factions[1].faction_def = "human_b"
	var before := var_to_bytes(w.sys_state.people13[int(b.id)])
	for i in 30:
		_pstep(w)
	check_eq(var_to_bytes(w.sys_state.people13[int(b.id)]), before, "a side that is not Human A never runs them")
	check_eq(People13.page(w, 1, int(b.id)), {}, "and sees none")


func test_books_over_thirty_days() -> void:
	var w := make_world(ON.merged({"land": true}))
	var b := _entrance(w, 0)
	_room(w, b, 0, "workshop")
	_room(w, b, 1, "air")
	_room(w, b, 2, "storage")
	_side_power(w, true)
	_pstep(w)
	var rec: Dictionary = w.sys_state.people13[int(b.id)]
	var bad: Array = []
	var per_day := C3.DAY_TICKS / C3.PEOPLE_TICKS
	# 36 days: births follow health now, so the bad days put the one birth due in 30 days a little later
	for step in 36 * per_day:
		var day := step / per_day
		_side_power(w, day < 12 or day >= 16)
		w.sys_state.food12.sides[0].food = 0 if day >= 20 and day < 26 else 500
		var before := Xeno.place_counts(rec)
		var was := [Xeno.place_total(rec), int(rec.born), int(rec.moved_in), int(rec.died), int(rec.moved_out)]
		_pstep(w)
		var errs := Xeno.place_audit(before, rec)
		if not errs.is_empty():
			bad.append([step, errs])
		if Xeno.place_total(rec) - was[0] != int(rec.born) - was[1] + int(rec.moved_in) - was[2] - (int(rec.died) - was[3]) - (int(rec.moved_out) - was[4]):
			bad.append([step, "totals"])
		if (rec.home as Dictionary).size() != Xeno.place_total(rec) or Xeno.place_total(rec) > People13.capacity(b):
			bad.append([step, "homes"])
	check(bad.is_empty(), "books: %s" % str(bad.slice(0, 3)))
	check(int(rec.born) > 0, "births over the run")
	check(int(rec.died) > 0, "deaths in the famine")


func test_hunger_and_dark_raise_refugee_pressure() -> void:
	var w := make_world(ON.merged({"land": true}))
	var b := _entrance(w, 0)
	_side_power(w, true)
	_pstep(w)
	var food: Dictionary = w.sys_state.food12.sides[0]
	food.food = 500
	for i in 20:
		_pstep(w)
	var rec: Dictionary = w.sys_state.people13[int(b.id)]
	check(bool(rec.fed) and int(rec.pressure) == 0, "fed")
	check(int(food.food) < 500, "residents eat the G12 food stock")
	food.food = 0
	var alerts: Array = []
	for i in 15:
		w.events = []
		_pstep(w)
		alerts.append_array(w.events.filter(func(e): return e.type == "People13Refugees"))
	check(not bool(rec.fed) and int(rec.pressure) >= 50, "hungry")
	check_eq(alerts.size(), 1, "one alert")
	check_eq(String(alerts[0].reason), "Residents are hungry: build or work farms.", "plain reason")
	food.food = 500
	_side_power(w, false)
	for i in 160:   # one grid step per pstep: the battery needs 120 to run flat
		_pstep(w)
	check(not bool(rec.air), "a flat battery leaves no life support")
	check_eq(People13.page(w, 0, int(b.id)).why, "Life support is short of power: " + C3.FIX, "plain reason")


func test_refugees_move_over_a_link() -> void:
	var w := make_world(ON)
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 8)
	var link := {"id": w._new_id(), "a": pa, "b": pb, "state": "open"}
	w.sys_state.network13.links[link.id] = link
	_side_power(w, true)
	_pstep(w)
	check_eq(People13.neighbours(w, int(a.id)), [int(b.id)], "linked")
	var from: Dictionary = w.sys_state.people13[int(a.id)]
	var to: Dictionary = w.sys_state.people13[int(b.id)]
	for i in 60:
		from.health = 100
		from.pressure = 100
		var t := Xeno.place_total(from) + Xeno.place_total(to) + int(from.died) + int(to.died) - int(from.born) - int(to.born)
		var kept := {"child": Xeno.cohort("child", "none")}
		var ids: Array = People13.page(w, 0, int(a.id)).floors[0].ids
		_side_power(w, true)
		_pstep(w)
		check_eq(Xeno.place_total(from) + Xeno.place_total(to) + int(from.died) + int(to.died) - int(from.born) - int(to.born), t, "nobody lost or made by moving")
		if int(from.moved_out) > 0:
			check(ids.any(func(id): return People13.resident(w, 0, int(b.id), id).get("name", "") == People13.resident_name(id)),
				"a moved resident is the same person in the other bunker")
			break
	check(int(from.moved_out) > 0 and int(to.moved_in) > 18, "they moved (%d)" % int(from.moved_out))


func test_residents_survive_save_and_load_mid_shortage() -> void:
	var w := make_world(ON.merged({"land": true}))
	var b := _entrance(w, 0)
	for i in 8:
		_room(w, b, i, "workshop")
	w.sys_state.food12.sides[0].food = 0
	w.run_ticks(405)
	check(bool(w.sys_state.power13[int(b.id)].short), "mid-shortage")
	var page := People13.page(w, 0, int(b.id))
	var id := int(page.floors[0].ids[0])
	var one := People13.resident(w, 0, int(b.id), id)
	var path := "user://people13-save.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "loads"):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal after load")
	check_eq(People13.resident(loaded, 0, int(b.id), id), one, "same name, home and job")
	w.run_ticks(600)
	loaded.run_ticks(600)
	check_eq(loaded.state_hash(), w.state_hash(), "equal 600 ticks on")
