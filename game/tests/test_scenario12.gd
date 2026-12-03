extends "res://tests/test_base.gd"
## G12 slice 9: scenario definitions and the objective engine (sim/systems/scenario12.gd, config key `scenario`).

const S = preload("res://sim/systems/scenario12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_scenario12.sav"
const T := 20


func _def() -> Dictionary:
	return {
		"schema": 1, "id": "t_raid", "name": "Test raid", "family": "test", "brief": "Destroy the depot.",
		"sides": [
			{"faction": "human_a", "stage": 8, "credits": 500, "ai": false, "name": "You", "team": 0},
			{"faction": "human_a", "stage": 8, "credits": 500, "ai": false, "name": "Them", "team": 1},
		],
		"assets": [
			{"side": 0, "unit": "rifleman", "n": 4, "at": {"a": "line", "f": 0.3}, "tag": "party"},
			{"side": 1, "building": "generator", "n": 1, "at": {"a": "line", "f": 0.4}, "tag": "depot"},
		],
		"objectives": [
			{"id": "go", "text": "Move to the depot", "type": "reach", "at": {"a": "line", "f": 0.4}, "r": 6.0, "n": 2},
			{"id": "kill", "text": "Destroy the depot", "type": "destroy", "tag": "depot", "needs": ["go"]},
			{"id": "extra", "text": "Hold the ground for 5 seconds", "type": "hold", "at": {"a": "line", "f": 0.4}, "r": 12.0, "secs": 5, "optional": true},
		],
		"fail": [{"id": "wiped", "text": "The party is lost", "type": "lose", "tag": "party"}],
		"time_limit": 0,
	}


func _tagged(w: SimWorld, tag: String) -> Array:
	return w.sys_state.scn12.tags.get(tag, [])


func test_validate_names_every_problem() -> void:
	check_eq(S.validate(_def()), [], "the test scenario is valid")
	var d := _def()
	d.schema = 7
	check(String(S.validate(d)[0]).contains("schema"), "wrong schema")
	d = _def()
	d.objectives[1].type = "conquer"
	check(String(S.validate(d)[0]).contains("unknown type"), "unknown objective type")
	d = _def()
	d.objectives[1].tag = "bridge"
	check(String(S.validate(d)[0]).contains("no asset carries"), "a tag nothing carries")
	d = _def()
	d.objectives[0]["needs"] = ["kill"]
	check(String(S.validate(d)[0]).contains("circle"), "a dependency circle")
	d = _def()
	d.objectives[1].needs = ["nope"]
	check(String(S.validate(d)[0]).contains("unknown objective"), "needs an unknown objective")
	d = _def()
	d.objectives.append({"id": "go", "text": "again", "type": "survive", "secs": 5})
	check(String(S.validate(d)[0]).contains("twice"), "a repeated id")
	d = _def()
	d.assets[0].unit = "space_marine"
	check(String(S.validate(d)[0]).contains("Unknown unit"), "an unknown unit")
	d = _def()
	for o in d.objectives:
		o["optional"] = true
	check(String(S.validate(d)[0]).contains("required"), "nothing required")
	d = _def()
	d.objectives.append({"id": "m", "text": "raid", "type": "mission", "kind": "raid"})
	check(String(S.validate(d)[0]).contains("services.ops"), "a mission objective needs special operations on")
	var c := S.config(_def())
	c.scenario.objectives = []
	check(SimWorld.validate_config(c).begins_with("scenario:"), "a bad scenario is a config error")
	var a := _def()
	var b := _def()
	b["zzz"] = 1
	b.erase("zzz")
	check_eq(S.hash_of(a), S.hash_of(b), "the same definition hashes the same")
	b.name = "Other"
	check(S.hash_of(a) != S.hash_of(b), "a changed definition hashes differently")


func test_off_keeps_nothing() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	for i in 40:
		w.step()
	check(not w.sys_state.has("scn12"), "no state without a scenario")
	check(S.board(w).is_empty(), "no objective board")


func test_assets_objectives_and_win() -> void:
	var w := SimWorld.new_match(S.config(_def()))
	check(w != null, "the scenario match starts")
	if w == null:
		return
	check_eq(_tagged(w, "party").size(), 4, "four tagged soldiers placed")
	check_eq(_tagged(w, "depot").size(), 1, "the depot placed")
	var depot: Dictionary = w.entities[int(_tagged(w, "depot")[0])]
	check_eq(int(depot.owner), 1, "the depot is the enemy's")
	var b := S.board(w)
	check_eq(String(b[0].state), "active", "the first objective is open")
	check_eq(String(b[1].state), "locked", "the second waits for the first")
	# walk the party to the depot
	var ids := _tagged(w, "party").duplicate()
	for id in ids:
		w.entities[int(id)].hp = 100000.0
	w.submit({"type": "move", "issuer": 0, "unit_ids": ids, "target": (depot.pos as Vector2) + Vector2(-2.0, 0.0)})
	for i in 60 * T:
		w.step()
		if String(S.board(w)[0].state) == "done":
			break
	check_eq(String(S.board(w)[0].state), "done", "reaching the depot completes the first objective")
	check_eq(String(S.board(w)[1].state), "active", "and opens the second")
	check(not bool(w.match_state.ended), "the match is still on")
	for i in 8 * T:
		w.step()
	check_eq(String(S.board(w)[2].state), "done", "holding the ground completes the optional objective")
	w.destroy(int(depot.id), "test", 0)
	for i in 2 * T:
		w.step()
	check_eq(String(w.sys_state.scn12.result), "won", "destroying the depot wins the scenario")
	check(bool(w.match_state.ended) and int(w.match_state.winner_team) == 0, "the match ends with our team as winner")
	var sc := S.score(w, 0)
	check(int(sc.total) >= 250, "two objectives, one optional and survivors score at least 250: %d" % int(sc.total))
	check_eq((sc.parts as Array).size(), 4, "the score names its four parts")
	check(String(S.report_lines(w, 0)[0]).contains("won"), "the report says it was won")


func test_fail_condition_and_time_limit() -> void:
	var w := SimWorld.new_match(S.config(_def()))
	w.destroy(int(_tagged(w, "party")[0]), "test")
	for i in 2 * T:
		w.step()
	check_eq(String(w.sys_state.scn12.result), "lost", "losing a tagged soldier loses the scenario")
	check_eq(String(w.sys_state.scn12.fail), "wiped", "and names the condition")
	check(bool(w.match_state.ended) and int(w.match_state.winner_team) == 1, "the other team wins")
	var d := _def()
	d.time_limit = 3
	var w2 := SimWorld.new_match(S.config(d))
	for i in 5 * T:
		w2.step()
	check_eq(String(w2.sys_state.scn12.fail), "time", "running out of time loses it")


func test_save_keeps_objectives() -> void:
	var w := SimWorld.new_match(S.config(_def()))
	for i in 30:
		w.step()
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and S.board(w2).size() == 3, "the objective board is in the save")
	if w2 != null:
		for i in 60:
			w.step()
			w2.step()
		check_eq(w2.state_hash(), w.state_hash(), "the loaded scenario runs the same")
