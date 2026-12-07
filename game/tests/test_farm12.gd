extends "res://tests/test_base.gd"
## G12 farms (sim/systems/farm12.gd, brief .plan/s12/tmp/orch/farm12_build.md): the four Human A farm buildings, their
## Work Crews one by one, speed by crew, power, season, fertility, the enemy check, food in whole bins and crates, the
## art contract field f12, save and load, the computer player. With land use off nothing changes.

const F12 = preload("res://sim/systems/farm12.gd")
const L = preload("res://sim/systems/land12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const TMP := "user://test_farm12.sav"
const T := 20


func _match(extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[0].faction = "human_a"
	c.sides[0].credits = 20000
	c.sides[1].ai = false
	c.land = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


func _steps(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


func _do(w: SimWorld, cmd: Dictionary) -> String:
	cmd["issuer"] = int(cmd.get("issuer", 0))
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
		w.step()
	return why


## Top-left of free ground for an n x n building near side 0's headquarters (one free cell all round).
func _site(w: SimWorld, n: int, fertile := false) -> Vector2i:
	var hq: Dictionary = w.buildings_of(0)[0]
	var c0 := Vector2i(hq.cell) + Vector2i(int(hq.size) / 2, int(hq.size) / 2)
	for r in range(5, 24):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c0 + Vector2i(dx, dy)
				if fertile and F12.ground_share(w, o, n) < 1.0:
					continue
				if L.ground_free(w, o - Vector2i(1, 1), n + 2):
					return o
	return Vector2i(-1, -1)


func _farm(w: SimWorld, def: String, fertile := false) -> int:
	var o := _site(w, int(Content.building(def).size), fertile)
	var bid := w.spawn_building(def, 0, o, true)
	_steps(w, T + 2)
	return bid


func _power(w: SimWorld) -> void:
	for i in 3:
		var o := _site(w, int(Content.building("generator").size))
		w.spawn_building("generator", 0, o, true)
	_steps(w, 2)


## n new Work Crews beside building bid.
func _crews(w: SimWorld, bid: int, n: int) -> Array:
	var b: Dictionary = w.entities[bid]
	var out: Array = []
	for i in n:
		out.append(w.spawn_unit("engineer", 0, Vector2(b.cell) + Vector2(-1.5, 0.5 + float(i % 4))))
	out.sort()
	return out


func _assign(w: SimWorld, bid: int, ids: Array) -> String:
	var why := _do(w, {"type": "assign12", "unit_ids": ids, "building_id": bid})
	if why == "":
		_steps(w, T * 8)
	return why


func test_off_changes_nothing() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	_steps(w, 40)
	check(not w.sys_state.has("farm12"), "no farm state without land: true")
	var hq: Dictionary = w.buildings_of(0)[0]
	var eng: Array = []
	for u in w.units_of(0):
		if String(u.def) == "engineer":
			eng.append(int(u.id))
	check(not eng.is_empty(), "the side has work crews")
	var o := _site(w, 5)
	if String(w.factions[0].faction_def) == "human_a":
		check(w.preview_command({"type": "build", "issuer": 0, "unit_ids": eng, "def": "a_field_farm", "origin": o}).contains("Land use"),
			"a farm building is refused")
	check_eq(F12.gate_build(w, 0, "a_greenhouse"), "Greenhouse needs the Land use option.", "the gate says why")
	check(w.preview_command({"type": "assign12", "issuer": 0, "unit_ids": eng, "building_id": int(hq.id)}) != "", "worker orders are refused")


func test_defs_cost_and_contract() -> void:
	var w := _match()
	check_eq(int(w.cost_of(0, "a_field_farm").get("timber", 0)), 63, "quarter-timber rule: 250 credits add 63 timber")
	check_eq(int(w.cost_of(0, "a_grow_tower").get("timber", 0)), 300, "1200 credits add 300 timber")
	var want := {"a_field_farm": [5, 8, 1, 600], "a_greenhouse": [3, 4, 1, 400], "a_container_lab": [4, 6, 3, 700], "a_grow_tower": [4, 2, 1, 900]}
	for def in want:
		var d := Content.building(def)
		check_eq([int(d.size), int(F12.brule(def).slots), int(F12.brule(def).beds), int(d.hp)], want[def], def + " size, slots, beds, hp")
	check(absf(F12.food_rate("a_field_farm") - 30.0) < 0.01, "Field Farm full crew 30 food per 10 s")
	check(absf(F12.food_rate("a_greenhouse") - 20.0) < 0.01, "Greenhouse 20")
	check(absf(F12.food_rate("a_container_lab") - 18.0) < 0.01, "Lab 18")
	check(absf(F12.food_rate("a_grow_tower") - 16.0) < 0.01, "Tower 16")
	var bid := _farm(w, "a_container_lab")
	var f: Dictionary = w.entities[bid].f12
	for k in ["w", "ph", "job", "on", "sp", "why", "made", "bd"]:
		check(f.has(k), "f12 has " + k)
	check_eq((f.w as Array).size(), 6, "six slots")
	check_eq((f.bd as Array).size(), 3, "three containers")
	for k in ["on", "stage", "gp", "fill", "max", "mv", "store", "smax", "m"]:
		check((f.bd[0] as Dictionary).has(k), "bed has " + k)
	check_eq(String(f.why), "crew", "no workers yet")


func test_workers_one_by_one_and_soldiers_refused() -> void:
	var w := _match()
	var bid := _farm(w, "a_greenhouse")
	var ids := _crews(w, bid, 5)
	var b: Dictionary = w.entities[bid]
	var rifle := w.spawn_unit(String(Content.production("rifle_squad").spawns[0]), 0, Vector2(b.cell) + Vector2(-2, 0))
	check(_do(w, {"type": "assign12", "unit_ids": [rifle], "building_id": bid}).contains("Work Crews"), "soldiers never work there")
	check_eq(_assign(w, bid, ids), "", "crews assigned")
	var f: Dictionary = b.f12
	check_eq(f.w, [ids[0], ids[1], ids[2], ids[3]], "four slots filled in order, lowest ids first")
	check(not w.entities[ids[4]].has("garrisoned_in"), "the fifth stays out")
	check(_do(w, {"type": "assign12", "unit_ids": [ids[4]], "building_id": bid}).contains("taken"), "the greenhouse is full")
	check_eq(_do(w, {"type": "unassign12", "building_id": bid}), "", "unassign the last")
	_steps(w, T)
	check_eq(int(f.w[3]), -1, "slot 4 freed")
	check(not w.entities[ids[3]].has("garrisoned_in"), "the worker came out")
	# any other order to a worker inside frees its slot
	_do(w, {"type": "move", "unit_ids": [ids[0]], "target": Vector2(b.cell) + Vector2(-6, 0)})
	_steps(w, T * 2)
	check_eq(int(f.w[0]), -1, "an order brings the worker out and frees its slot")


func test_greenhouse_rate_power_and_jobs() -> void:
	var w := _match()
	_power(w)
	var bid := _farm(w, "a_greenhouse")
	_assign(w, bid, _crews(w, bid, 4))
	var f: Dictionary = w.entities[bid].f12
	check_eq(float(f.sp), 1.0, "full crew with power: full speed")
	check_eq(String(f.why), "", "working")
	check_eq(f.job, ["plant", "plant", "carry", "stack"], "planting jobs per slot")
	check(float(f.ph[0]) >= 0.0 and float(f.ph[0]) < 1.0, "work phase runs")
	var m0 := int(f.made)
	_steps(w, T * 240)
	var food := (int(f.made) - m0) * int(F12.brule("a_greenhouse").food)
	check(food >= 440 and food <= 520, "about 20 food per 10 s over 4 minutes (got %d in 240 s)" % food)
	check_eq(int(f.bd[0].fill) < int(f.bd[0].max), true, "fill below the crate size")
	# without power: half speed
	for g in w.buildings_of(0, "generator"):
		w.entities.erase(int(g.id))
	w.cache.erase("sim_index")
	w.cache.erase("unit_subsets")
	for def in ["a_grow_tower", "a_container_lab", "a_container_lab"]:   # the headquarters' 30 is not enough for these
		_farm(w, def)
	_steps(w, T * 3)
	check(int(w.factions[0].power_use) > int(w.factions[0].power_prod), "power short")
	check_eq(float(f.sp), 0.5, "no power: half speed")


func test_lab_containers_and_tower_needs_two() -> void:
	var w := _match()
	_power(w)
	var lab := _farm(w, "a_container_lab")
	_assign(w, lab, _crews(w, lab, 3))
	var f: Dictionary = w.entities[lab].f12
	check_eq([int(f.bd[0].on), int(f.bd[1].on), int(f.bd[2].on)], [1, 1, 0], "containers 1 and 2 work, 3 dark")
	check(absf(float(f.sp) - 0.5) < 0.002, "speed (1 + 0.5 + 0) / 3")
	check_eq(String(f.job[2]), "plant", "the one worker in container 2 does the grower's job")
	check_eq(String(f.job[1]), "pack", "container 1 packer packs")
	var tower := _farm(w, "a_grow_tower")
	var two := _crews(w, tower, 2)
	_assign(w, tower, [two[0]])
	var t: Dictionary = w.entities[tower].f12
	check_eq(String(t.why), "crew", "one worker: the tower stands idle")
	check_eq(float(t.sp), 0.0, "no speed")
	_assign(w, tower, [two[1]])
	check_eq(float(t.sp), 1.0, "two workers: full speed")
	check_eq(String(t.bd[0].m.st), "up", "the tray lift carries seeded trays up")


func test_field_farm_fertility_season_enemy() -> void:
	var w := _match()
	var bid := _farm(w, "a_field_farm", true)
	var b: Dictionary = w.entities[bid]
	_assign(w, bid, _crews(w, bid, 8))
	var f: Dictionary = b.f12
	check_eq(F12.fertility(w, Vector2i(b.cell), 5) > 0.49, true, "on grass or dirt")
	check(float(f.sp) > 0.49, "full crew works (speed %s)" % str(f.sp))
	check_eq(String(f.bd[0].m.st), "plant", "the tractor tows the planter")
	check_eq(String(f.job[0]), "drive", "slot 1 drives")
	# poor ground refused at placement
	var bad := Vector2i(-1, -1)
	for y in range(0, int(w.map.h) - 5, 3):
		for x in range(0, int(w.map.w) - 5, 3):
			if bad.x < 0 and F12.ground_share(w, Vector2i(x, y), 5) < 0.5:
				bad = Vector2i(x, y)
	if bad.x >= 0:
		check(F12.gate_place(w, 0, "a_field_farm", bad).contains("fertile"), "poor ground refused")
	check_eq(F12.gate_place(w, 0, "a_greenhouse", bad), "", "the greenhouse goes on any ground")
	# winter: the Field Farm stops, crew stays; the greenhouse runs at 0.8
	var env_had := w.sys_state.has("env12")
	var cfg_env = w.cfg.get("env", null)
	w.sys_state["env12"] = w.sys_state.get("env12", {})
	w.cfg["env"] = {"season": "winter"}
	check_eq(F12._season(w, F12.brule("a_field_farm")), 0.0, "winter: no field work")
	check_eq(F12._season(w, F12.brule("a_greenhouse")), 0.8, "winter: greenhouse 0.8")
	check_eq(F12._season(w, F12.brule("a_grow_tower")), 1.0, "the tower ignores the season")
	if not env_had:
		w.sys_state.erase("env12")
	if cfg_env == null:
		w.cfg.erase("env")
	else:
		w.cfg["env"] = cfg_env
	# an enemy close: nothing is made
	var foe := w.spawn_unit(String(w.units_of(1)[0].def), 1, b.pos + Vector2(3, 0))
	_steps(w, T + 1)
	check_eq(String(f.why), "enemy", "enemy close: stopped")
	check_eq(float(f.sp), 0.0, "no speed")
	check_eq(int(f.ph[0]), -1, "workers stop")
	w.entities.erase(foe)
	w.cache.erase("sim_index")
	w.cache.erase("unit_subsets")
	_steps(w, T + 1)
	check_eq(String(f.why), "", "works again")


func test_bins_whole_and_save_load() -> void:
	var w := _match()
	var bid := _farm(w, "a_field_farm", true)
	_assign(w, bid, _crews(w, bid, 8))
	var f: Dictionary = w.entities[bid].f12
	var food0 := int(Food12._side(w, 0).total_made)
	_steps(w, T * 100)
	check_eq(int(f.bd[0].stage), 3, "harvest after the three earlier stages")
	check_eq(int(Food12._side(w, 0).total_made) - food0, int(f.made) * 60, "food comes in whole bins of 60 (Food12.add)")
	check(not Food12.has_food(w, 1) or String(w.factions[1].faction_def) != "machine", "Machine has no food")
	check(int(f.made) >= 1 or int(f.bd[0].fill) > 0, "bins filling")
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null, "loaded")
	if w2 != null:
		check_eq(w2.state_hash(), w.state_hash(), "same state after load")
		_steps(w, T * 30)
		_steps(w2, T * 30)
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")
		check_eq(w2.entities[bid].f12.made, f.made, "same bins")


func test_ai_assigns_and_builds() -> void:
	var w := _match()
	var bid := _farm(w, "a_field_farm", true)
	for u in w.units_of(0):
		if String(u.def) == "engineer":
			w.entities.erase(int(u.id))
	w.cache.erase("sim_index")
	w.cache.erase("unit_subsets")
	var ids := _crews(w, bid, 4)
	F12.ai_step(w, 0)
	_steps(w, T * 8)
	check_eq(F12.farm(w, bid).workers, 3, "three crews go in, one stays out to build")
	check_eq(F12.worker_of(w, int(ids[0])).is_empty(), true, "the lowest id stays out")


func test_ai_builds_when_food_short() -> void:
	var w := _match()
	_steps(w, 2)
	Food12._side(w, 0).food = 0
	F12.ai_step(w, 0)
	_steps(w, T * 3)
	var farms := 0
	for b in w.buildings_of(0):
		if F12.is_farm_building(String(b.def)):
			farms += 1
	check_eq(farms, 1, "food short: the computer player orders one farm")
	F12.ai_step(w, 0)
	_steps(w, T * 6)
	F12.ai_step(w, 0)
	var n := 0
	for b in w.buildings_of(0):
		if F12.is_farm_building(String(b.def)):
			n += 1
	check_eq(n, 1, "no second farm while the first is going up")
