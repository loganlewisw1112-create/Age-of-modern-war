extends "res://tests/test_base.gd"
## G12 slice 8: weather, seasons and day and night in every mode (sim/systems/env12.gd, match config key `env`).

const E = preload("res://sim/systems/env12.gd")
const Tod71 = preload("res://sim/systems/tod71.gd")
const Night71 = preload("res://sim/systems/night71.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_env12.sav"
const T := 20


func _match(env = null) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	if env != null:
		c.env = env
	return SimWorld.new_match(c)


func _count(w: SimWorld, code: int) -> int:
	var n := 0
	for b in (w.map.terrain as PackedByteArray):
		if b == code:
			n += 1
	return n


func test_off_keeps_nothing() -> void:
	var w := _match()
	for i in 60:
		w.step()
	check(not w.sys_state.has("env12") and not w.sys_state.has("tod71"), "no state without env")
	check_eq(E.line(w), "", "nothing on the HUD")
	check(not Tod71.active(w) and not Night71.is_night(w), "no clock, no night")
	var plain := SimWorld.new_match(SimWorld.default_config())
	var again := SimWorld.new_match(SimWorld.default_config())
	for i in 100:
		plain.step()
		again.step()
	check_eq(again.state_hash(), plain.state_hash(), "a match without the key hashes as before")
	var c := SimWorld.default_config()
	c.env = {"season": "monsoon"}
	check(SimWorld.validate_config(c).contains("season"), "an unknown season is a config error")
	c.env = {"clock": "yes"}
	check(SimWorld.validate_config(c).contains("clock"), "a clock value that is not true or false is a config error")


func test_winter_freezes_the_river() -> void:
	var summer := _match({"season": "summer"})
	var winter := _match({"season": "winter"})
	var water := _count(summer, Terrain.WATER)
	check(water > 0, "the summer map has a river (%d cells)" % water)
	check_eq(_count(winter, Terrain.WATER), 0, "no open river cell in winter")
	check_eq(_count(winter, Terrain.FORD), _count(summer, Terrain.FORD) + water, "every river cell became a crossing")
	check_eq(int(E.board(winter).ice), water, "the board counts the frozen cells")
	# a soldier can now be ordered straight across where the summer river blocks
	var cell := Vector2i(-1, -1)
	var t: PackedByteArray = summer.map.terrain
	for i in t.size():
		if t[i] == Terrain.WATER:
			cell = Vector2i(i % int(summer.map.w), i / int(summer.map.w))
			break
	check(not Terrain.passable(summer.terrain_at(cell), "vehicle"), "a vehicle cannot enter that cell in summer")
	check(Terrain.passable(winter.terrain_at(cell), "vehicle"), "and can in winter")
	check(E.line(winter).contains("rivers frozen"), "the HUD line says so")


func test_mud_slows_vehicles_off_road() -> void:
	var w := _match({"season": "mud"})
	var veh := ""
	for id in ["apc", "tank", "ifv", "mbt", "a_apc", "light_tank"]:
		if String(Content.unit(id).get("move_class", "")) == "vehicle":
			veh = id
			break
	if veh == "":
		for id in Content.ids("units"):
			if String(Content.unit(id).get("move_class", "")) == "vehicle":
				veh = id
				break
	var grass := Vector2(-1, -1)
	var road := Vector2(-1, -1)
	var t: PackedByteArray = w.map.terrain
	var mw := int(w.map.w)
	for i in t.size():
		var p := Vector2(i % mw + 0.5, i / mw + 0.5)
		if t[i] == Terrain.GRASS and grass.x < 0 and p.distance_to(Vector2(mw, mw) * 0.5) < 12:
			grass = p
		if (t[i] == Terrain.ROAD or t[i] == Terrain.BRIDGE) and road.x < 0:
			road = p
	var a := w.spawn_unit(veh, 0, grass)
	var s := w.spawn_unit("rifleman", 0, grass + Vector2(1, 0))
	for i in 2 * T:
		w.step()
	check(absf(float(w.entities[a].get("mud12", 1.0)) - 0.65) < 0.001, "a vehicle on grass is in the mud (%s)" % veh)
	check(not w.entities[s].has("mud12"), "a soldier is not")
	check(float(w.entities[a].get("mvm", 1.0)) <= 0.66, "and its speed factor drops (%.2f)" % float(w.entities[a].get("mvm", 1.0)))
	if road.x >= 0:
		w.entities[a].pos = road
		for i in 2 * T:
			w.step()
		check(not w.entities[a].has("mud12"), "on a road it is clear of the mud")


func test_storms_ground_aircraft() -> void:
	var w := _match({"season": "storm"})
	var air := ""
	for id in Content.ids("units"):
		var d: Dictionary = Content.unit(id)
		if bool(d.get("is_air", false)) and String(d.get("faction", "human_a")) != "machine" and not d.has("drone_of"):
			air = id
			break
	var mid := Vector2(w.map.w, w.map.h) * 0.5
	var h := w.spawn_unit(air, 0, mid)
	var s := w.spawn_unit("rifleman", 0, mid + Vector2(2, 0))
	check(not E.storm(w), "the match starts clear")
	check_eq(w.preview_command({"type": "move", "issuer": 0, "unit_ids": [h], "target": mid + Vector2(5, 0)}), "", "aircraft fly before the storm")
	var began := false
	for i in 62 * T:
		w.step()
		for ev in w.events:
			began = began or (String(ev.type) == "Storm" and bool(ev.on))
	check(began and E.storm(w), "a storm arrives after a minute")
	check(w.preview_command({"type": "move", "issuer": 0, "unit_ids": [h], "target": mid + Vector2(5, 0)}).contains("Grounded"), "aircraft take no orders in the storm (%s)" % air)
	check_eq(w.preview_command({"type": "move", "issuer": 0, "unit_ids": [s], "target": mid + Vector2(5, 0)}), "", "soldiers still do")
	check(E.sight_mult(w) < 1.0, "everyone sees less")
	check(E.line(w).contains("STORM"), "the HUD line says so")
	for i in 62 * T:
		w.step()
	check(not E.storm(w), "it passes after a minute")
	check_eq(w.preview_command({"type": "move", "issuer": 0, "unit_ids": [h], "target": mid + Vector2(5, 0)}), "", "and aircraft fly again")


func test_day_and_night_in_a_skirmish() -> void:
	var w := _match({"clock": true})
	check(Tod71.active(w), "the clock runs outside Last Protocol")
	check_eq(Tod71.phase(w), "day", "it starts at day")
	var a := w.spawn_unit("rifleman", 0, Vector2(w.map.w, w.map.h) * 0.5)
	check_eq(Night71.dark_mult(w, w.entities[a]), 1.0, "no penalty by day")
	var seen := {}
	for i in 300 * T:
		w.step()
		seen[Tod71.phase(w)] = true
		if Tod71.phase(w) == "night":
			break
	check(seen.has("dusk") and seen.has("night"), "day turns to dusk and then night (%s)" % str(seen.keys()))
	check(Night71.is_night(w), "it is night")
	if w.entities.has(a):
		check(Night71.dark_mult(w, w.entities[a]) < 1.0, "a soldier without night vision shoots worse in the dark")
	check(E.line(w).contains("Night"), "the HUD line shows the phase")
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	if check(w2 != null, "loaded"):
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match is the same")
		for i in 5 * T:
			w.step()
			w2.step()
		check_eq(w2.state_hash(), w.state_hash(), "and both run on the same")
