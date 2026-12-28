extends "res://tests/test_base.gd"
## G13 PWR-01: each bunker's own grid (sim/systems/power13.gd).

const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Garrison = preload("res://sim/systems/garrison.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")

const ON := {"network13": true, "civil13": true}


## A built entrance for side fid near its HQ, or {}.
func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(U.ENTRANCE, fid, cell, true)]
	return {}


## Floors below the first until there are n, then one finished room a floor in the order given ("" = none).
func _fit(w: SimWorld, b: Dictionary, rooms: Array) -> void:
	while (b.understrike_floors as Array).size() < rooms.size():
		b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
	for i in rooms.size():
		if String(rooms[i]) != "":
			b.understrike_floors[i].room = {"id": w._new_id(), "type": String(rooms[i]), "remaining_ticks": 0}


func _side_power(w: SimWorld, on: bool) -> void:
	w.factions[0].power_prod = 1000 if on else 0
	w.factions[0].power_use = 0


func _grid(w: SimWorld, b: Dictionary, steps: int = 1) -> Dictionary:
	if not (w.sys_state.power13 as Dictionary).has(int(b.id)):
		Power13.tick(w)
	for i in steps:
		Power13._step(w, b, w.sys_state.power13[int(b.id)])
	return w.sys_state.power13[int(b.id)]


func _room(b: Dictionary, i: int) -> Dictionary:
	return b.understrike_floors[i].room


func _sum(d: Dictionary) -> int:
	return int(d.life) + int(d.defense) + int(d.production)


func _world() -> Array:
	var w := make_world(ON)
	var b := _entrance(w, 0)
	_side_power(w, true)
	return [w, b]


func test_off_is_g12_and_needs_network13() -> void:
	check_eq(SimWorld.validate_config(SimWorld.default_config().merged({"civil13": true}, true)), "civil13 needs network13.", "refusal text")
	check_eq(SimWorld.validate_config(SimWorld.default_config().merged({"civil13": 1, "network13": true}, true)), "civil13 must be true or false.", "type")
	var w := make_world({"network13": true})
	var b := _entrance(w, 0)
	_fit(w, b, ["workshop", "security"])
	_side_power(w, false)
	Power13.tick(w)
	check(not w.sys_state.has("power13"), "no grid state with civil13 off")
	check(not U.bunker_has_power(w, b), "G12 rule: no side power, no Power room: dark")
	_side_power(w, true)
	check(U.bunker_has_power(w, b), "G12 rule: side power")
	check_eq(Power13.page(w, 0, int(b.id)), {}, "no page")


func test_loads_come_from_the_rooms() -> void:
	var a := _world()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	_fit(w, b, ["workshop", "security", "air", "storage", "barracks", "power"])
	var st := _grid(w, b)
	var base := C3.BASE_LIFE + 6 * C3.LIFE_PER_FLOOR
	check_eq(st.want, {"life": base + 8, "defense": 10, "production": 38}, "load by class")
	check_eq(int(st.load), base + 56, "a Power room is a source, not a load")
	check_eq(st.served, st.want, "a powered side serves all of it")
	check(int(st.loss) > 0 and int(st.gen) == C3.SURFACE_FEED, "surface feed, with loss")
	check_eq(int(st.backup), 0, "the emergency unit stays off")
	check_eq(int(st.store_max), C3.STORE_BASE + C3.STORE_PER_POWER_ROOM, "the Power room's battery")
	_room(b, 0).full13 = "workshop"
	check_eq(int(_grid(w, b).want.production), 68, "a full Workshop draws its floor-type power")
	_room(b, 0).off13 = true
	check_eq(int(_grid(w, b).want.production), 18, "a switched-off room draws nothing")


func test_shortage_cuts_production_then_defense_then_life() -> void:
	var a := _world()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	_fit(w, b, ["workshop", "security", "air", "barracks"])
	_grid(w, b)
	_side_power(w, false)
	var st := _grid(w, b)
	check(_room(b, 0).has("cut13") and _room(b, 3).has("cut13"), "production is cut at once: the battery does not run workshops")
	check(not _room(b, 1).has("cut13") and not _room(b, 2).has("cut13"), "defense and life run on the battery")
	check_eq(int(st.served.production), 0, "nothing served to production")
	var order: Array = []
	for i in 400:
		st = _grid(w, b)
		if _room(b, 1).has("cut13") and not order.has("defense"):
			order.append("defense")
			check(not _room(b, 2).has("cut13") and bool(st.on), "life support outlives defense")
			check(int(st.store) <= int(st.store_max) * C3.DEFENSE_RESERVE_PCT / 100, "defense leaves the reserve to life support")
		if _room(b, 2).has("cut13") and not order.has("air"):
			order.append("air")
		if not bool(st.on) and not order.has("base"):
			order.append("base")
	check_eq(order, ["defense", "air", "base"], "then defense, then life support")
	check(not U.bunker_has_power(w, b), "a flat battery: the bunker is dark")
	check(int(st.store) >= 0, "the battery never goes below empty")


func test_cuts_have_real_effects_and_plain_reasons() -> void:
	var a := _world()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	_fit(w, b, ["workshop", "security", "air", "barracks", "storage"])
	b.understrike_floors[0].works = [{"id": w._new_id(), "kind": "wing", "template": "security", "state": "done"}]
	_grid(w, b)
	check(U.room_online(b, "security") and U.wing_online(b.understrike_floors[0], "security"), "all on")
	check_eq(Garrison.cap_of(b), 4, "guard positions open")
	_side_power(w, false)
	_grid(w, b)
	check(not U.room_online(b, "workshop") and not U.room_online(b, "barracks") and not U.room_online(b, "storage"), "production rooms stop")
	check(U.room_online(b, "security"), "defense still up")
	var unit := {"id": 1}
	check_eq(U.repair_why(w, b, b.understrike_floors[0], unit), "No repairs: power is cut to the Workshop", "repair refusal")
	check_eq(Power13.why(b, "barracks"), "No power for the Barracks: production is cut first in a shortage.", "plain reason")
	var r: String = load("res://sim/systems/production.gd").validate_command(w, {"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": "rifle_squad"})
	check_eq(r, Power13.why(b, "barracks"), "production refusal says why")
	check_eq(load("res://sim/systems/production.gd")._step_head(w, {"def": b.def, "owner": 0, "id": b.id, "queue": [{"item": "rifle_squad"}], "understrike_floors": b.understrike_floors}, {}), "GRID_CUT", "a queued item says the grid cut it")
	_grid(w, b, 400)
	check_eq(Garrison.cap_of(b), 0, "no guard positions without power")
	check_eq(Garrison.validate_command(w, {"type": "garrison", "issuer": 0, "building_id": int(b.id), "unit_ids": []}), Power13.why(b, "security"), "garrison refusal says why")
	check(not U.wing_online(b.understrike_floors[0], "security"), "the guard wing is down")
	check_eq(Power13.why(b, "security"), "No power for Security: it is cut after production in a shortage, so this guard post is down.", "defense reason")
	check_eq(Power13.why(b, "security wing"), "No power for Security Wing: it is cut after production in a shortage, so this guard post is down.", "wing reason")
	check_eq(Power13.why(b, "air"), "No power for the Air: ventilation has stopped and residents' health falls.", "life reason")
	w.tick = 2
	check_eq(U._work_rate(w, b), 1, "cut ventilation no longer speeds digging")
	_side_power(w, true)
	_grid(w, b)
	check_eq(U._work_rate(w, b), 2, "power back: it does again")
	check(U.room_online(b, "workshop"), "and the Workshop runs")


func test_backup_and_recharge() -> void:
	var a := _world()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	_fit(w, b, ["workshop", "security", "air", "power"])
	_grid(w, b)
	_side_power(w, false)
	var st := _grid(w, b, 500)
	check(int(st.backup) > 0 and int(st.gen) == 0, "the emergency unit carries it")
	check(not _room(b, 0).has("cut13"), "one Power room covers this bunker")
	check_eq(st.served, st.want, "all served")
	st.store = 0
	_side_power(w, true)
	st = _grid(w, b)
	check_eq(int(st.store), C3.CHARGE_MAX, "the battery charges at most CHARGE_MAX a step")
	check_eq(int(st.backup), 0, "the unit stops")


func test_books_over_thirty_days() -> void:
	var a := _world()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	_fit(w, b, ["workshop", "security", "air", "barracks", "storage", "workshop", "workshop", "workshop", "workshop", "workshop"])
	b.understrike_floors[0].room.full13 = "workshop"
	var st := _grid(w, b)
	var per_day := C3.DAY_TICKS / C3.GRID_TICKS
	var bad: Array = []
	var shortages := 0
	for step in 30 * per_day:
		var day := step / per_day
		_side_power(w, day % 3 != 2)
		if step == 10 * per_day:
			b.understrike_floors[9].room.type = "power"
		var old := int(st.store)
		st = _grid(w, b)
		var raw := int(st.gen) + int(st.backup)
		var got := raw - int(st.loss)
		var from_store := old - int(st.store)
		var used := _sum(st.served)
		if int(st.store) < 0 or int(st.store) > int(st.store_max) or used > got + maxi(0, from_store) \
				or -from_store > maxi(0, got - used) or _sum(st.want) != int(st.load):
			bad.append([step, st.duplicate(true)])
		for cls in C3.CLASSES:
			if int(st.served[cls]) > int(st.want[cls]):
				bad.append([step, cls])
		if st.served.production > 0 and st.served.defense < st.want.defense:
			bad.append([step, "production ran while defense was cut"])
		shortages += 1 if bool(st.short) else 0
	check(bad.is_empty(), "books: %s" % str(bad.slice(0, 3)))
	check(shortages > 0, "the run had shortages")


func test_events_reading_and_sides() -> void:
	var a := _world()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	_fit(w, b, ["workshop"])
	_grid(w, b)
	_side_power(w, false)
	w.events = []
	_grid(w, b, 3)
	var names := w.events.map(func(e): return e.type)
	check_eq(names.count("Power13Shortage"), 1, "one alert when the shortage starts, not one a step")
	var h := w.state_hash()
	var page := Power13.page(w, 0, int(b.id))
	check_eq(w.state_hash(), h, "reading changes nothing")
	check_eq(page.rows.size(), 2, "base and Workshop rows")
	check(String(page.rows[1].why).begins_with("No power for the Workshop") and not page.rows[1].on, "the row says why")
	check_eq(Power13.page(w, 1, int(b.id)), {}, "another side sees nothing")
	_side_power(w, true)
	w.events = []
	_grid(w, b, 3)
	check_eq(w.events.map(func(e): return e.type).count("Power13Restored"), 1, "one restored")
	_side_power(w, false)
	_grid(w, b)
	check(b.understrike_floors[0].room.has("cut13"), "cut again")
	w.factions[1].faction_def = "human_b"
	b.owner = 1
	Power13.tick(w)
	check(not (w.sys_state.power13 as Dictionary).has(int(b.id)), "a captured bunker runs no grid")
	check(not b.understrike_floors[0].room.has("cut13"), "and carries no cut")
	check_eq(Power13.page(w, 1, int(b.id)), {}, "no page for a side that is not Human A")


func test_save_mid_shortage_runs_on_identically() -> void:
	var w := make_world(ON.merged({"land": true}))
	var b := _entrance(w, 0)
	_fit(w, b, ["workshop", "workshop", "workshop", "workshop", "workshop", "workshop", "security", "air"])
	w.run_ticks(65)
	var st: Dictionary = w.sys_state.power13[int(b.id)]
	check(bool(st.short), "mid-shortage (load %d)" % int(st.load))
	var path := "user://power13-save.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "loads"):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal after load")
	w.run_ticks(600)
	loaded.run_ticks(600)
	check_eq(loaded.state_hash(), w.state_hash(), "equal 600 ticks on")
