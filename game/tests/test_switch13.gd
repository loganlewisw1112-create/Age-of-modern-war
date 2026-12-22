extends "res://tests/test_base.gd"
## G13 slice 3: a civil floor switched off and on, resident health (births, work, deaths) and the alert that names
## every good of its cause.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const ON := {"network13": true, "civil13": true, "land": true, "practice13": true, "practice13_s3": true}


## [world, civil bunker]
func _made() -> Array:
	var w := make_world(ON.duplicate())
	w.step()
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	w.sys_state.food12.sides[0].food = 100000
	w.factions[0].credits = 100000
	_pstep(w, 2)
	return [w, w.entities[ids[1]]]


func _pstep(w: SimWorld, n: int = 1) -> void:
	for i in n:
		w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
		Power13.tick(w)
		People13.tick(w)


func _floor(b: Dictionary, type: String) -> Dictionary:
	for floor in b.understrike_floors:
		if Life13.floor_type(floor) == type:
			return floor
	return {}


func _module(w: SimWorld, b: Dictionary, type: String) -> Dictionary:
	for m in Life13.modules(w, b, People13.record(w, int(b.id))):
		if m.type == type:
			return m
	return {}


func _toggle(w: SimWorld, b: Dictionary, type: String) -> String:
	return rejected_reason(do_cmd(w, 0, {"type": "understrike_toggle_utility", "building_id": b.id,
		"floor_id": int(_floor(b, type).id)}))


func _workers(w: SimWorld, b: Dictionary, job: String) -> int:
	return (People13.record(w, int(b.id)).cohorts.get("adult:" + job, []) as Array).size()


func test_a_switched_off_floor_has_no_crew_output_or_load_and_keeps_its_store() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	check_eq(_module(w, b, "water_plant").state, "run", "runs first")
	check_eq(_workers(w, b, "water_chemist"), 1, "crewed")
	var water := Stock13.stock_of(w, b, "water")
	var cap := Stock13.capacity(w, b, "water")
	_pstep(w)
	var load_on := int(Power13.record(w, id).want.life)
	check_eq(_toggle(w, b, "water_plant"), "", "switched off")
	var off := _module(w, b, "water_plant")
	check_eq(off.state, "off", "state off")
	check_eq(int(off.filled), 0, "no posts filled")
	check_eq(_workers(w, b, "water_chemist"), 0, "no crew at once")
	check_eq(Stock13.capacity(w, b, "water"), cap, "the tank stays")
	var made := int(w.sys_state.life13[id].made.water)
	water = Stock13.stock_of(w, b, "water")
	w.sys_state.supply13 = {"open": {}, "cut": {id: w.tick + 1000000}}   # no surface water either
	_pstep(w, 3)
	check_eq(int(w.sys_state.life13[id].made.water), made, "no output")
	check(Stock13.stock_of(w, b, "water") <= water, "the store only drains")
	w.sys_state.supply13.cut = {}
	_pstep(w)
	check_eq(int(Power13.record(w, id).want.life), load_on - int(C3.ROOM_LOADS.water_plant[1]), "no load")
	check_eq(_toggle(w, b, "water_plant"), "", "on again")
	check_eq(_workers(w, b, "water_chemist"), 1, "crew back at once")
	_pstep(w)
	check_eq(_module(w, b, "water_plant").state, "run", "runs again")
	check_eq(int(Power13.record(w, id).want.life), load_on, "load back")


func test_residential_and_commons_off_give_no_service() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var beds := Life13.beds(b)
	check_eq(_toggle(w, b, "residential"), "", "off")
	check_eq(Life13.beds(b), beds - C3.BEDS_RESIDENTIAL, "no bunks")
	check_eq(_toggle(w, b, "commons"), "", "off")
	check_eq(int(Life13.services(w, 0, int(b.id)).canteen_serves), 0, "no canteen")
	check_eq(_toggle(w, b, "residential"), "", "on")
	check_eq(Life13.beds(b), beds, "bunks back")


func test_a_players_job_choice_waits_for_the_floor() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	var idle: int = People13.record(w, id).cohorts["adult:idle"][0]
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "civil13_job", "bunker_id": id, "resident_id": idle, "job": "water_chemist"})), "", "chosen")
	check_eq(_toggle(w, b, "water_plant"), "", "off")
	_pstep(w)
	check_eq(int(People13.resident(w, 0, id, idle).job == "idle"), 1, "free while off: %s" % People13.resident(w, 0, id, idle).job)
	check(w.sys_state.life13[id].manual.has(idle), "choice kept")
	check_eq(_toggle(w, b, "water_plant"), "", "on")
	check_eq(People13.resident(w, 0, id, idle).job, "water_chemist", "back at the chosen post")


func test_switched_off_floor_is_named_as_the_cause() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	check_eq(_toggle(w, b, "water_plant"), "", "off")
	Life13.book(w, 0, "used", "water", Stock13.take(w, b, "water", 1000000))
	w.sys_state.supply13 = {"open": {}, "cut": {id: w.tick + 1000000}}
	_pstep(w, 2)
	check_eq(String(w.sys_state.life13[id].why.get("water", "")), "off", "cause: %s" % str(w.sys_state.life13[id].why))
	check(Supply13.page(w, 0, id).any(func(a): return a.cause == "off" and a.supplies.has("water")), "explained")


func test_health_lowers_births_and_work() -> void:
	check_eq(Life13.work_percent(100), 100, "full")
	check_eq(Life13.work_percent(0), C3.WORK_HEALTH_FLOOR, "floor")
	var born := {}
	for hp in [100, 40, 0]:
		var p := Xeno.place_new(1)
		Xeno.place_arrive(p, "adult", "idle", 1000)
		p.health = hp
		var rules: Dictionary = C3.POP_RULES.merged({"heal": 0, "age": 0, "old_age": 0}, true)
		for i in 240:
			Xeno.place_step(p, rules, {"fed": true, "air": true, "room": 100000})
		born[hp] = int(p.born)
	check(born[100] >= 30, "born at full health %d" % born[100])
	check(born[40] > 0 and born[40] * 2 < born[100], "fewer at 40: %s" % str(born))
	check_eq(born[0], 0, "none at health 0")
	var m := _made()
	var w: SimWorld = m[0]
	var id := int(m[1].id)
	var rec: Dictionary = w.sys_state.people13[id]
	var s := Life13.services(w, 0, id)
	check_eq(int(s.births_percent), 50 + int(s.morale), "healthy: the morale figure")
	rec.health = 0
	s = Life13.services(w, 0, id)
	check_eq(int(s.health), 0, "health shown")
	check_eq(int(s.births_percent), 0, "no births")
	check_eq(int(s.output_percent), (150 + int(s.morale)) * C3.WORK_HEALTH_FLOOR / 200, "slower work")
	rec.health = 100
	w.sys_state.life13[id].water_ok = false
	check_eq(int(Life13.services(w, 0, id).births_percent), 0, "no births while thirsty")


func test_long_shortage_kills_and_counts_the_dead() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var id := int(m[1].id)
	w.sys_state.supply13 = {"open": {}, "cut": {id: w.tick + 1000000}}
	var p: Dictionary = w.sys_state.people13[id]
	var before := Xeno.place_total(p)
	check_eq(_toggle(w, m[1], "water_plant"), "", "and nobody makes water")
	_pstep(w, 24 * 20)
	check(int(p.died) > 5 and int(p.health) < 40, "died %d health %d" % [p.died, p.health])
	check_eq(Xeno.place_total(p), before + int(p.born) - int(p.died) + 0, "every one counted (born %d, died %d)" % [p.born, p.died])


func test_a_good_that_joins_an_alert_rewrites_the_one_line() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var id := int(b.id)
	var life: Dictionary = w.sys_state.life13[id]
	var said: Array = []
	for why in [{"medicine": "no_power"}, {"medicine": "no_power", "water": "no_power"}, {"medicine": "no_power", "water": "no_power"}]:
		life.why = why
		w.events.clear()
		Supply13.step(w, [id])
		said.append_array(w.events.filter(func(e): return e.type == "supply13"))
	check_eq(said.size(), 2, "raised and rewritten once: %s" % str(said))
	var first: Dictionary = said[0].get("data", said[0])
	var second: Dictionary = said[1].get("data", said[1])
	check(not first.has("update") and bool(second.get("update", false)), "the second is an update")
	check_eq([second.cause, second.bunker_id], [first.cause, first.bunker_id], "same line")
	check(String(second.what).contains("water") and String(second.what).to_lower().contains("medicine"), "names both: %s" % second.what)


func test_a_worn_out_crew_makes_less() -> void:
	var made := {}
	for hp in [100, 0]:
		var m := _made()
		var w: SimWorld = m[0]
		var id := int(m[1].id)
		var before := int(w.sys_state.life13[id].made.food)
		for i in 24:
			w.sys_state.people13[id].health = hp
			_pstep(w)
		made[hp] = int(w.sys_state.life13[id].made.food) - before
	check(made[0] > 0 and made[0] * 100 < made[100] * 80, "a day of food at health 0 and 100: %s" % str(made))


func test_an_off_floor_takes_no_worker_from_its_twin() -> void:
	var m := _made()
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var plant := _floor(b, "water_plant")
	var twin := _floor(b, "commons")
	twin.room = {"id": w._new_id(), "type": "water_plant", "remaining_ticks": 0}
	_pstep(w)
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "understrike_toggle_utility", "building_id": b.id, "floor_id": int(plant.id)})), "", "upper off")
	_pstep(w)
	for mod in Life13.modules(w, b, People13.record(w, int(b.id))):
		if mod.floor_id == int(plant.id):
			check_eq([mod.state, int(mod.filled)], ["off", 0], "the off plant")
		elif mod.floor_id == int(twin.id):
			check_eq([mod.state, int(mod.filled)], ["run", 5], "the other keeps its full crew")
