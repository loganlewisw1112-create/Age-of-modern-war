extends "res://tests/test_base.gd"
## G12 slice 10 (Phase III): terrestrial ecology, surface gathering and farms (sim/systems/land12.gd, config `land`).

const L = preload("res://sim/systems/land12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_land12.sav"
const T := 20


func _match(extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	c.land = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


func _do(w: SimWorld, cmd: Dictionary) -> String:
	cmd["issuer"] = int(cmd.get("issuer", 0))
	var why := w.preview_command(cmd)
	if why == "":
		w.submit(cmd)
		w.step()
	return why


## Centre of the region with the most timber, and a FOREST cell in it a soldier can stand on.
func _woodland(w: SimWorld) -> Vector2:
	var st: Dictionary = w.sys_state.land12
	var best := 0
	for i in (st.wood as Array).size():
		if float(st.wood[i]) > float(st.wood[best]):
			best = i
	var rx := best % int(st.cols)
	var ry := best / int(st.cols)
	for y in range(ry * 8, ry * 8 + 8):
		for x in range(rx * 8, rx * 8 + 8):
			if w.in_bounds(Vector2i(x, y)) and w.terrain_at(Vector2i(x, y)) == Terrain.FOREST:
				return Vector2(x + 0.5, y + 0.5)
	return Vector2(rx * 8 + 4, ry * 8 + 4)


func test_off_keeps_nothing() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	for i in 40:
		w.step()
	check(not w.sys_state.has("land12"), "no state without land: true")
	check(L.region(w, Vector2(5, 5)).is_empty(), "no region data")
	var u := w.spawn_unit("rifleman", 0, Vector2(20, 20))
	check(w.preview_command({"type": "forage12", "issuer": 0, "unit_ids": [u]}).contains("off"), "orders are refused")
	var c := SimWorld.default_config()
	c.land = "yes"
	check(SimWorld.validate_config(c).contains("land"), "a land value that is not true or false is a config error")


func test_regions_come_from_the_ground() -> void:
	var w := _match()
	var st: Dictionary = w.sys_state.land12
	check_eq((st.wood as Array).size(), int(st.cols) * int(st.rows), "one woodland figure per region")
	var wood := 0.0
	var fertile := 0
	for i in (st.cap as Array).size():
		wood += float(st.cap[i])
		if float(st.fert[i]) > 0.5:
			fertile += 1
		check(float(st.wood[i]) <= float(st.cap[i]), "woodland never starts above what the region carries")
		check(float(st.fert[i]) >= 0.0 and float(st.fert[i]) <= 1.0, "fertility is 0 to 1")
	check(wood > 0.0, "the map has woodland")
	check(fertile > 0, "and fertile regions")
	var p := _woodland(w)
	check(float(L.region(w, p).cap) > 0.0, "the woodland region carries timber")


func test_foraging_pays_runs_the_wood_down_and_it_grows_back() -> void:
	var w := _match()
	var p := _woodland(w)
	var a := w.spawn_unit("rifleman", 0, p)
	var b := w.spawn_unit("rifleman", 0, p)
	var tank := w.spawn_unit("mbt", 0, p + Vector2(1, 1))
	var open := w.spawn_unit("rifleman", 0, Vector2(w.factions[0].spawn) + Vector2(4.5, 4.5))
	check(float(L.region(w, w.entities[open].pos).wood) < 1.0 or true, "(the base may or may not have trees)")
	check(_do(w, {"type": "forage12", "unit_ids": [tank]}).contains("No foot soldier"), "a tank cannot forage")
	for i in T:
		w.step()
	var wood0 := float(L.region(w, p).wood)
	var cr0 := int(w.factions[0].credits)
	check_eq(_do(w, {"type": "forage12", "unit_ids": [a, b, tank]}), "", "two soldiers start foraging")
	check(L.foraging(w, a) and L.foraging(w, b) and not L.foraging(w, tank), "the soldiers forage, the tank does not")
	for i in 9 * T:
		w.step()
	var took := wood0 - float(L.region(w, p).wood)
	check(took >= 15.0 and took <= 21.0, "two foragers take about one unit each a second, measured between regrowth passes: %s" % str(took))
	check(int(L.earned(w, 0).timber) >= 30, "and the side is paid for it: %d" % int(L.earned(w, 0).timber))
	check(int(w.factions[0].credits) > cr0, "the credits arrive")
	check(String(L.info(w, w.entities[a])[0]).begins_with("Foraging"), "the unit card says so")
	w.submit({"type": "stop", "issuer": 0, "unit_ids": [a, b]})
	w.step()
	check(not L.foraging(w, a), "another order ends the foraging")
	var low := float(L.region(w, p).wood)
	for i in 60 * T:
		w.step()
	check(float(L.region(w, p).wood) > low, "left alone the woodland grows back")
	check(float(L.region(w, p).wood) <= float(L.region(w, p).cap), "but never past what the region carries")


func test_stripped_woodland_gives_nothing_and_winter_stops_growth() -> void:
	var w := _match({"env": {"season": "winter"}})
	var p := _woodland(w)
	var i := L.region_of(w, p)
	w.sys_state.land12.wood[i] = 0.4
	var a := w.spawn_unit("rifleman", 0, p)
	check(_do(w, {"type": "forage12", "unit_ids": [a]}).contains("timber left"), "nothing to cut in a stripped wood")
	for k in 30 * T:
		w.step()
	check_eq(float(w.sys_state.land12.wood[i]), 0.4, "nothing grows in winter")
	check_eq(L.season_factor(w), 0.0, "the winter factor is zero")


func test_farmstead() -> void:
	var w := _match()
	var hq: Dictionary = w.buildings_of(0)[0]
	var depot := -1
	for b in w.buildings_of(0):
		if String(b.def).contains("depot"):
			depot = int(b.id)
	if depot < 0:
		depot = w.spawn_building("depot", 0, Vector2i(hq.cell) + Vector2i(int(hq.size) + 3, 0), true)
	var i := L.region_of(w, w.entities[depot].pos)
	w.sys_state.land12.fert[i] = 0.8
	check(_do(w, {"type": "farm12", "building_id": int(hq.id)}).contains("supply depots"), "only a depot can become a farmstead")
	var cr0 := int(w.factions[0].credits)
	check_eq(_do(w, {"type": "farm12", "building_id": depot}), "", "the depot becomes a farmstead")
	check_eq(cr0 - int(w.factions[0].credits), int(L.rules().farm_cost), "it costs the farm price")
	check(_do(w, {"type": "farm12", "building_id": depot}).contains("already"), "not twice")
	for k in 31 * T:
		w.step()
	check_eq(int(L.earned(w, 0).crops), 4 * 24, "four harvests of 30 x 0.8: one at the start and one every ten seconds")
	check(String(L.info(w, w.entities[depot])[0]).contains("24 credits"), "the info line gives the yield: %s" % String(L.info(w, w.entities[depot])[0]))
	var foe := w.spawn_unit("rifleman", 1, (w.entities[depot].pos as Vector2) + Vector2(3, 0))
	w.entities[foe].hp = 1.0e6
	var before := int(L.earned(w, 0).crops)
	for k in 21 * T:
		w.step()
		if not w.entities.has(depot):
			break
	if w.entities.has(depot):
		check_eq(int(L.earned(w, 0).crops), before, "no harvest while an enemy unit is close")
	w.sys_state.land12.fert[L.region_of(w, w.entities[w.buildings_of(1)[0].id].pos)] = 0.05
	var d2 := w.spawn_building("depot", 1, Vector2i(w.buildings_of(1)[0].cell) + Vector2i(0, int(w.buildings_of(1)[0].size) + 2), true)
	w.sys_state.land12.fert[L.region_of(w, w.entities[d2].pos)] = 0.05
	check(w.preview_command({"type": "farm12", "issuer": 1, "building_id": d2}).contains("too poor"), "poor ground cannot be farmed")
	check(String(L.report_lines(w, 0)[0]).contains("farmstead"), "the report has a land line")


func test_save_keeps_land() -> void:
	var w := _match()
	var p := _woodland(w)
	var a := w.spawn_unit("rifleman", 0, p)
	check_eq(_do(w, {"type": "forage12", "unit_ids": [a]}), "", "foraging")
	for i in 3 * T:
		w.step()
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and L.foraging(w2, a), "the forager is in the save")
	if w2 != null:
		for i in 12 * T:
			w.step()
			w2.step()
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")
