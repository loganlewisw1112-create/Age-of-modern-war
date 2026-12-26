extends "res://tests/test_base.gd"
## G13 LIFE-01a: the civil floors, the five supplies, their shortages and causes, refusals, books, saves and replays.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Replay12 = preload("res://sim/replay12.gd")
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


## Floors 1.. get these rooms ("" = dug and empty).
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


## [world, bunker] with these rooms, the side powered, food in store, founded and stepped once.
func _made(rooms: Array, extra: Dictionary = {}) -> Array:
	var w := make_world(ON.merged(extra, true))
	var b := _entrance(w, 0)
	_fit(w, b, rooms)
	_side_power(w, true)
	w.sys_state.food12.sides[0].food = 100000
	_pstep(w)
	return [w, b]


func _rec(w: SimWorld, b: Dictionary) -> Dictionary:
	return w.sys_state.life13[int(b.id)]


func _people(w: SimWorld, b: Dictionary) -> Dictionary:
	return w.sys_state.people13[int(b.id)]


func _crowd(w: SimWorld, b: Dictionary, adults: int) -> void:
	Xeno.place_arrive(_people(w, b), "adult", "idle", adults)


## Water and medicine are the bunker's stock13 goods: the store is set here as a test fixture, with its side books.
func _store(w: SimWorld, b: Dictionary, s: String, v: int) -> void:
	var d := v - Life13.level(w, b, s)
	Life13._put_stock(w, b, s, d)
	Life13.book(w, int(b.owner), "made" if d > 0 else "lost", s, absi(d))


## Balances every stored supply: reserve = start + made - used - lost, never below 0 or over the capacity.
func _unbalanced(w: SimWorld, b: Dictionary) -> Array:
	var rec := _rec(w, b)
	var mods := Life13.modules(w, b, _people(w, b))
	var bad: Array = []
	for s in Life13.STORED:
		var have := Life13.level(w, b, s)
		var cap := Stock13.capacity(w, b, s) if Life13.CIVIL.has(s) else Life13.capacity(b, s, mods)
		if have != int(rec.start[s]) + int(rec.made[s]) - int(rec.used[s]) - int(rec.lost[s]):
			bad.append([s, "books", have, rec.start[s], rec.made[s], rec.used[s], rec.lost[s]])
		if have < 0 or have > cap:
			bad.append([s, "range", have, cap])
		if Life13.CIVIL.has(s) and Life13.ledger(w, int(b.owner), s) != Stock13.located(w, int(b.owner), s):
			bad.append([s, "side ledger", Life13.ledger(w, int(b.owner), s), Stock13.located(w, int(b.owner), s)])
	return bad


func test_off_has_no_state_and_no_orders() -> void:
	var w := make_world({"network13": true})
	var b := _entrance(w, 0)
	w.run_ticks(2)
	check(not w.sys_state.has("life13"), "no supplies with civil13 off")
	var floor_id := int(b.understrike_floors[0].id)
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "understrike_build_room", "building_id": b.id, "floor_id": floor_id, "room": "residential"})),
		"Civilian floors are not part of this match.", "no civil floor")
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "civil13_set", "bunker_id": b.id, "on": true})), "Civilian rules are not part of this match.", "no orders")
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "understrike_plan", "building_id": b.id, "floor_id": floor_id, "kind": "wing",
		"template": "clinic", "x": -4, "y": 2})), "Choose a wing.", "no clinic")


func test_every_floor_costs_timber_and_loads_the_grid() -> void:
	for table in [C3.FLOORS, C3.WINGS]:
		for type in table:
			var cost: Dictionary = table[type].cost
			check_eq(int(cost.timber), int(cost.credits) / 4, "%s timber is a quarter of the credits" % type)
	for type in C3.FLOORS:
		check(C3.ROOM_LOADS.has(type), "%s has a load" % type)
		check(not U.room_def(type).is_empty() and C3.NAMES.has(type), "%s has a name" % type)
	var m := _made(["life_support", "water_plant", "medicine_lab", "hydroponics", "residential", "commons"])
	var cls := {}
	for c in Power13.consumers(m[1]):
		cls[c.type] = c.cls
	check_eq(cls, {"base": "life", "life_support": "life", "water_plant": "life", "medicine_lab": "production", "hydroponics": "life",
		"residential": "life", "commons": "production"}, "classes in the grid")


func test_build_pays_digs_and_fits_out() -> void:
	var w := make_world(ON)
	var b := _entrance(w, 0)
	w.factions[0].credits = 5000
	w.factions[0].stock.ore = 1000
	w.factions[0].stock.timber = 1000
	_side_power(w, true)
	var floor: Dictionary = b.understrike_floors[0]
	var order := {"type": "understrike_build_room", "building_id": b.id, "floor_id": floor.id, "room": "water_plant"}
	var t: Dictionary = C3.FLOORS.water_plant
	var before := [int(w.factions[0].stock.timber), int(w.factions[0].stock.ore)]
	check_eq(rejected_reason(do_cmd(w, 0, order.duplicate())), "", "accepted")
	check_eq(before[0] - int(w.factions[0].stock.timber), int(t.cost.timber), "timber paid")
	check_eq(before[1] - int(w.factions[0].stock.ore), int(t.cost.ore), "ore paid")
	check_eq(Life13.stage(floor.room), "dig", "dug first")
	check_eq(Floor11.vehicle_capacity(floor), 0, "a whole floor parks nothing")
	var seen := {}
	for i in int(t.ticks) + 5:
		w.step()
		seen[Life13.stage(floor.room)] = true
	check_eq(seen.keys(), ["dig", "fit", "done"], "then fitted out, then done")
	check_eq(rejected_reason(do_cmd(w, 0, order.duplicate())), "This floor already has a room.", "once")
	check_eq(rejected_reason(do_cmd(w, 0, {"type": "network13_clear_module", "building_id": b.id, "floor_id": floor.id})), "", "it can be cleared")
	check(not floor.has("room"), "cleared")


func test_refusals() -> void:
	var w := make_world(ON)
	var b := _entrance(w, 0)
	_fit(w, b, ["", ""])
	var floor: Dictionary = b.understrike_floors[0]
	var why := func(type: String) -> String: return Life13.build_error(w, 0, b, floor, type)
	w.factions[0].credits = 5000
	w.factions[0].stock.ore = 1000
	w.factions[0].stock.timber = 0
	check_eq(why.call("residential"), "Need 200 more timber.", "timber")
	w.factions[0].stock.timber = 1000
	check_eq(why.call("residential"), "", "payable")
	w.factions[0].stage = 7
	check_eq(why.call("residential"), "Reach Stage 8 first.", "stage")
	w.factions[0].stage = 8
	floor.vehicles = [{"def": "ifv", "id": 999999}]
	check_eq(why.call("residential"), "Move the vehicles off this floor first: a full floor leaves no bays.", "vehicles")
	floor.erase("vehicles")
	floor.occupied_by = 1
	check_eq(why.call("residential"), "Secure this sector and let crews restore it before fitting a module.", "held floor")
	floor.erase("occupied_by")
	for faction in ["human_b", "machine", "shadow"]:
		w.factions[0].faction_def = faction
		check_eq(why.call("residential"), "Only Modern Human bunkers can do this.", faction + " cannot build")
		check_eq(Life13.validate_command(w, {"type": "civil13_set", "issuer": 0, "bunker_id": b.id, "on": true}),
			"Only Modern Human bunkers can do this.", faction + " cannot run")
		check_eq(Life13.floors_page(w, 0, int(b.id), int(floor.id)), [], faction + " sees no list")
		check_eq(Works.validate_command(w, {"type": "understrike_plan", "issuer": 0, "building_id": b.id, "floor_id": floor.id,
			"kind": "wing", "template": "clinic", "x": -4, "y": 2}), "Choose a wing.", faction + " cannot extend")
	w.factions[0].faction_def = "human_a"
	check_eq(Works.validate_command(w, {"type": "understrike_plan", "issuer": 0, "building_id": b.id, "floor_id": floor.id,
		"kind": "wing", "template": "clinic", "x": -4, "y": 2}), "", "Human A digs a clinic")
	_side_power(w, true)
	_pstep(w)
	for bad in [{}, {"bunker_id": "x", "on": true}, {"bunker_id": -5, "on": true}, {"bunker_id": b.id, "on": 1}]:
		check(Life13.validate_command(w, bad.merged({"type": "civil13_set", "issuer": 0})) != "", "refused: %s" % str(bad))
	b.owner = 1
	w.factions[1].faction_def = "human_b"
	check(Life13.build_error(w, 1, b, floor, "residential") == "Only Modern Human bunkers can do this.", "a captured bunker is not rebuilt")
	check(Life13.build_error(w, 0, b, floor, "residential") != "", "nor by the old owner")
	var frozen := var_to_bytes(w.sys_state.life13)
	_pstep(w, 30)
	check_eq(var_to_bytes(w.sys_state.life13), frozen, "and nothing in it runs")
	check_eq(Life13.page(w, 1, int(b.id)), {}, "no page")


func test_each_module_makes_and_uses_its_supply() -> void:
	var m := _made(["life_support", "water_plant", "medicine_lab", "hydroponics", "power"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_crowd(w, b, 102)   # 120 residents
	var rec := _rec(w, b)
	rec.morale = 50
	_pstep(w)   # posts are filled at the end of a step
	var was: Dictionary = (rec.made as Dictionary).duplicate()
	var used: Dictionary = (rec.used as Dictionary).duplicate()
	var credits := int(w.factions[0].credits)
	for i in 24:
		rec.morale = 50
		rec.sick = 0
		_pstep(w)
	var day := func(s: String) -> int: return int(rec.made[s]) - int(was[s])
	check(absi(day.call("food") - C3.HYDRO_FOOD_PER_DAY) <= 2, "hydroponics: %d food a day" % day.call("food"))
	var mains: int = C3.WATER_SURFACE_REFILL * 24
	check(absi(day.call("water") - C3.WATER_PER_DAY - mains) <= 2, "water plant and the main: %d a day" % day.call("water"))
	check(day.call("medicine") >= 7 and day.call("medicine") <= 8, "medicine lab: %d a day" % day.call("medicine"))
	check(credits - int(w.factions[0].credits) == day.call("medicine") * C3.MED_CREDITS, "feedstock is paid")
	var drunk := int(rec.used.water) - int(used.water)
	check_eq(drunk, Xeno.place_total(_people(w, b)) + C3.HYDRO_WATER_PER_DAY + C3.MED_WATER * day.call("medicine"), "water drunk, grown and brewed with")
	check(bool(rec.air_ok) and bool(rec.water_ok) and bool(rec.heat_ok), "nothing short")
	check_eq(rec.why, {}, "no cause")
	check_eq(_unbalanced(w, b), [], "books")


func test_each_shortage_names_its_cause() -> void:
	# no floor: 2000 residents on the surface supply alone
	var m := _made(["", ""])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_crowd(w, b, 2000)
	_pstep(w, 3)
	var rec := _rec(w, b)
	check_eq(rec.why.get("air"), "no_floor", "no floor: air")
	check_eq(rec.why.get("water"), "no_floor", "no floor: water")
	check(not bool(_people(w, b).air), "and the residents go short")
	check(Life13.shortage_lines(rec.why).size() == 1, "one line for one cause: %s" % str(Life13.shortage_lines(rec.why)))
	# the other causes, from a water plant that cannot do its job
	for case in [["no_power", "cut"], ["damaged", "held"], ["no_crew", "crew"]]:
		var n := _made(["", "water_plant"])
		var w2: SimWorld = n[0]
		var b2: Dictionary = n[1]
		_crowd(w2, b2, 3000)
		var r := _rec(w2, b2)
		match case[1]:
			"cut":
				b2.understrike_floors[1].room.cut13 = true
				_side_power(w2, false)
				_pstep(w2, 130)
			"held":
				b2.understrike_floors[1].repair_ticks = 100000
				_pstep(w2, 3)
			"crew":
				for k in _people(w2, b2).cohorts:
					if String(k).begins_with("adult:"):
						for id in _people(w2, b2).cohorts[k]:
							r.manual[id] = "idle"
				_pstep(w2, 3)
		check_eq(r.why.get("water"), case[0], "water: " + case[0])
		check_eq(_unbalanced(w2, b2), [], "books " + case[0])


func test_no_input_and_store_full() -> void:
	var m := _made(["medicine_lab"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var rec := _rec(w, b)
	_pstep(w)
	rec.lost.water += Life13.level(w, b, "water")
	_store(w, b, "water", 0)
	_side_power(w, true)
	b.understrike_floors[0].room.id += 0
	w.factions[0].credits = 0
	rec.sick = 30
	_pstep(w, 2)
	check_eq(rec.why.get("medicine"), "no_input", "no water or money")
	var mods := Life13.modules(w, b, _people(w, b))
	check_eq(mods[0].state, "no_input", "and the module shows it")
	w.factions[0].credits = 10000
	rec.lost.medicine += Life13.level(w, b, "medicine") - 48
	_store(w, b, "medicine", 48)
	rec.sick = 0
	rec.treated = 0
	_pstep(w)
	check_eq(Life13.modules(w, b, _people(w, b))[0].state, "store_full", "a full rack stops the lab")
	check_eq(_unbalanced(w, b), [], "books")


func test_shortages_harm_residents() -> void:
	for supply in ["water", "warm", "air"]:
		var p := Xeno.place_new(1)
		Xeno.place_arrive(p, "adult", "idle", 400)
		var cond := {"fed": true, "air": true, "room": 100, supply: false}
		for i in 80:
			Xeno.place_step(p, C3.POP_RULES, cond)
		check(int(p.health) < 40 and int(p.died) > 0, "no %s: health %d, %d died" % [supply, p.health, p.died])
		check_eq(int(p.born), 0, "and nobody is born")


func test_medicine_triples_recovery_and_kills_nobody() -> void:
	var left := []
	for stock in [0, 48]:
		var m := _made(["", ""])
		var w: SimWorld = m[0]
		var b: Dictionary = m[1]
		_crowd(w, b, 22)
		var rec := _rec(w, b)
		_store(w, b, "medicine", stock)
		rec.start.medicine = stock
		_fit(w, b, ["", "", "medicine_lab"])
		# a damaged lab: its rack still holds, nothing is brewed
		b.understrike_floors[2].repair_ticks = 100000
		rec.sick = 36
		var died := int(_people(w, b).died)
		_pstep(w, 24)
		left.append(int(rec.sick))
		check(int(_people(w, b).died) - died <= 1, "nobody dies for want of medicine")
	# mean recovery 3 days against 1: of 36, about 36 * (71/72)^24 = 26 and 36 * (23/24)^24 = 13 are still sick
	check(left[0] >= 25 and left[0] <= 29 and left[1] >= 11 and left[1] <= 15, "a day: %d still sick without medicine, %d with" % left)


func test_machine_raiders_destroy_and_never_take() -> void:
	var m := _made(["", "water_plant"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var rec := _rec(w, b)
	_pstep(w, 40)
	var had := Life13.level(w, b, "water")
	w.factions[1].faction_def = "machine"
	var theirs := var_to_bytes(w.factions[1].stock)
	b.understrike_floors[1].occupied_by = 1
	_pstep(w)
	check(int(rec.lost.water) >= C3.RAID_DESTROYS and Life13.level(w, b, "water") < had, "destroyed")
	check_eq(var_to_bytes(w.factions[1].stock), theirs, "not looted")
	check_eq(_unbalanced(w, b), [], "books")


func test_books_over_thirty_days() -> void:
	var m := _made(["workshop", "life_support", "water_plant", "medicine_lab", "hydroponics", "residential", "commons", "power"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	w.factions[0].credits = 100000
	_crowd(w, b, 150)
	var rec := _rec(w, b)
	var food: Dictionary = w.sys_state.food12.sides[0]
	food.food = 3000
	var start := [3000, int(food.total_made), int(food.total_eaten), int(rec.made.food), int(rec.used.food)]
	var bad: Array = []
	var shorts := {}
	for step in 30 * 24:
		var day := step / 24
		_side_power(w, day < 8 or day >= 16)
		if day == 8:
			b.understrike_floors[7].repair_ticks = 100000   # no surface power and no Power room: life support stops
		if day == 16:
			b.understrike_floors[7].erase("repair_ticks")
		if day == 20:
			b.understrike_floors[2].repair_ticks = 100000
		if day == 26:
			b.understrike_floors[2].erase("repair_ticks")
		_pstep(w)
		for s in rec.why:
			shorts[s + ":" + rec.why[s]] = true
		var errs := _unbalanced(w, b)
		if int(food.food) != start[0] + (int(food.total_made) - start[1]) - (int(food.total_eaten) - start[2]):
			errs.append("food stock")
		if int(food.total_made) - start[1] != int(rec.made.food) - start[3] or int(food.total_eaten) - start[2] != int(rec.used.food) - start[4]:
			errs.append(["food", food.total_made, rec.made.food, food.total_eaten, rec.used.food])
		if not errs.is_empty():
			bad.append([step, errs])
	check(bad.is_empty(), "books: %s" % str(bad.slice(0, 3)))
	for s in Life13.SUPPLIES:
		check(int(rec.made[s]) > 0 and int(rec.used[s]) > 0, "%s was made and used (%d, %d)" % [s, rec.made[s], rec.used[s]])
	check(not shorts.is_empty(), "the month had shortages: %s" % str(shorts.keys()))


func test_pages_read_only() -> void:
	var m := _made(["life_support", "water_plant", "residential"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	var h := w.state_hash()
	var page := Life13.page(w, 0, int(b.id))
	var serv := Life13.services(w, 0, int(b.id))
	var list := Life13.floors_page(w, 0, int(b.id), int(b.understrike_floors[0].id))
	check_eq(w.state_hash(), h, "reading changes nothing")
	check_eq(page.supplies.size(), 5, "five supplies")
	check(page.supplies[2].capacity == 3 * C3.WATER_PER_FLOOR + C3.WATER_TANK and page.supplies[2].days_tenths > 0, "water: %s" % str(page.supplies[2]))
	check_eq(serv.residential_beds, 240, "beds")
	check_eq(list.size(), C3.FLOORS.size(), "build list")
	check_eq(Life13.page(w, 1, int(b.id)), {}, "not another side's")
	check_eq(Life13.services(w, 1, int(b.id)), {}, "nor its services")


func test_save_mid_shortage_runs_on_identically() -> void:
	var m := _made(["workshop", "water_plant", "medicine_lab"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	_crowd(w, b, 900)
	w.run_ticks(810)
	check(not _rec(w, b).why.is_empty(), "mid-shortage: %s" % str(_rec(w, b).why))
	var path := "user://life13-save.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "loads"):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal after load")
	w.run_ticks(1000)
	loaded.run_ticks(1000)
	check_eq(loaded.state_hash(), w.state_hash(), "equal 1000 ticks on")


func test_replay_of_a_civil_match() -> void:
	var w := make_world(ON.merged({"practice13": true, "practice13_s3": true}))
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var b: Dictionary = w.entities[ids[1]]
	var rec := Replay12.start(w, 100)
	w.run_ticks(250)
	var job := int((w.sys_state.people13[int(b.id)].cohorts.get("adult:engineer", []) as Array)[0])
	do_cmd(w, 0, {"type": "civil13_job", "bunker_id": b.id, "resident_id": job, "job": "idle"})
	do_cmd(w, 0, {"type": "civil13_set", "bunker_id": b.id, "on": false})
	do_cmd(w, 0, {"type": "understrike_build_room", "building_id": ids[0], "floor_id": w.entities[ids[0]].understrike_floors[1].id, "room": "residential"})
	w.run_ticks(650)
	Replay12.finish(w)
	var out := Replay12.play(rec)
	check(out.ok and int(out.checked) >= 8, "replay: %s, %d marks" % [out.why, out.checked])
