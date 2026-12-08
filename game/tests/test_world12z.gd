extends "res://tests/test_base.gd"
## world12z (G12 last fixes): a scenario on a Map Editor map can use the map's own units, buildings, regions, triggers
## and win rules (the writer's "Use the map's own units, buildings, triggers and win rules" switch), with the scenario's
## own forces and objectives on top. Off, the map gives only its land, resources and player starts, as before.

const W = preload("res://presentation/menu/scenario_writer12.gd")
const S = preload("res://sim/systems/scenario12.gd")
const Gen = preload("res://sim/scenario_gen12.gd")
const MapGen = preload("res://sim/map_gen.gd")
const MapIO = preload("res://sim/map_io.gd")
const DIR := "user://test_world12z"
const MAPS := "user://test_world12z_maps"


func _clean() -> void:
	for d in [DIR, MAPS]:
		var g := ProjectSettings.globalize_path(d)
		if DirAccess.dir_exists_absolute(g):
			for f in DirAccess.get_files_at(g):
				DirAccess.remove_absolute(g.path_join(f))
			DirAccess.remove_absolute(g)


## A Map Editor map with its own things: a tagged enemy depot and two guards, three of your riflemen, a region round
## the middle, a trigger that says a line after 5 seconds, and its own win rule (survive 420 seconds).
func _map_with_rules(win := {"victory": "survive", "victory_params": {"seconds": 420}}, mines := false) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAPS))
	var mp := MAPS.path_join("held_ford.rtsmap")
	check_eq(MapGen.to_file(3, "river_crossing_s", mp), "", "a Map Editor map file is written")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mp))
	var players: Array = raw.players
	var s0 := MapIO._v2i(players[0].start)
	var s1 := MapIO._v2i(players[1].start)
	var mid := (s0 + s1) / 2
	var ents := []
	for i in 3:
		ents.append({"kind": "unit", "def": "rifleman", "owner_slot": int(players[0].get("slot", 0)), "cell": [s0.x + 3 + i, s0.y + 3], "tag": "scouts"})
	ents.append({"kind": "building", "def": "b_signal_mast", "owner_slot": int(players[1].get("slot", 1)), "cell": [mid.x + 6, mid.y - 6], "tag": "depot"})
	for i in 2:
		ents.append({"kind": "unit", "def": "b_militia", "owner_slot": int(players[1].get("slot", 1)), "cell": [mid.x + 4 + i, mid.y - 3]})
	if mines:   # worldfix12: a minefield is not a unit on the Map page
		ents.append({"kind": "minefield", "def": "minefield", "owner_slot": int(players[1].get("slot", 1)), "cell": [mid.x - 8, mid.y + 6], "size": [3, 3], "mine": "ap"})
	raw["entities"] = ents
	raw["regions"] = [{"id": "r1", "name": "Middle", "rect": [mid.x - 4, mid.y - 4, 8, 8]}]
	raw["triggers"] = [{"id": "t1", "name": "Hello", "when": {"type": "time_reached", "t": 5.0},
		"then": [{"type": "message", "text": "The ford is watched."}], "once": true}]
	raw["victory"] = win
	var f := FileAccess.open(mp, FileAccess.WRITE)
	f.store_string(JSON.stringify(raw, "", true))
	f.close()
	check(not MapIO.read(mp).has("error"), "the map with its own units, region, trigger and win rule reads back")
	return mp


func _writer(mp: String):
	var w = W.new()
	w.dir = DIR
	w.maps_dir = MAPS
	w.build()
	w.new_scenario()
	w.set_title("Held ford")
	w.set_side(1, "faction", "human_b")
	w.add_asset("unit")
	w.set_asset(0, "side", 0)
	w.set_asset(0, "def", "rifleman")
	w.set_asset(0, "n", 5)
	w.set_asset(0, "tag", "team")
	w.add_objective("survive")
	w.set_objective(0, "secs", 600)
	check(w._browser.select_key(mp), "the Map page lists the Map Editor map")
	return w


func _count_tag(w: SimWorld, tag: String) -> int:
	var n := 0
	for e in w.entities.values():
		if String(e.get("tag", "")) == tag:
			n += 1
	return n


func test_off_the_map_gives_only_its_land_as_before() -> void:
	_clean()
	var mp := _map_with_rules()
	var w = _writer(mp)
	check(not w.doc.has("map_rules"), "the switch starts off")
	check(not w._rules_chk.disabled and not w._rules_chk.button_pressed, "and shows off, ready to use, for a Map Editor map")
	check_eq(w.problems(), [], "no problems")
	var c := S.config(w.definition())
	check(not bool(c.get("scenario_rules", true)) and not c.has("victory_rules"), "the map's own rules are not used")
	var m := SimWorld.new_match(c)
	check(m != null, "the match starts")
	if m != null:
		check(_count_tag(m, "depot") == 0 and _count_tag(m, "scouts") == 0, "none of the map's own units or buildings are placed")
		check_eq((m.sys_state.scn12.tags.get("team", []) as Array).size(), 5, "the scenario's own forces are")
		check(not w.tags().has("depot"), "objectives cannot pick the map's tags")
	w.free()
	_clean()


func test_on_the_map_brings_its_units_triggers_and_win_rule() -> void:
	_clean()
	var mp := _map_with_rules()
	var w = _writer(mp)
	w._rules_chk.toggled.emit(true)   # the player clicks the switch
	check(bool(w.doc.get("map_rules", false)), "the switch turns the map's rules on")
	check(String(w._rules_lbl.text).contains("5 units and 1 building ") and String(w._rules_lbl.text).contains("1 region, 1 trigger and"),
		"the page says what the map brings: %s" % w._rules_lbl.text)
	check(String(w._rules_lbl.text).contains("map's own (combined)") or String(w._rules_lbl.text).contains("map's own"),
		"and that its own win rule is used: %s" % w._rules_lbl.text)
	check(w.tags().has("depot") and w.tags().has("team"), "objectives can pick the map's tags and the scenario's own: %s" % str(w.tags()))
	w.add_objective("destroy")
	w.set_objective(1, "tag", "depot")
	check_eq(w.problems(), [], "a destroy objective on the map's tagged depot has no problems")
	check_eq(w.save(), "", "saved")
	var back := S.load_file(w.path)
	check(bool(back.get("map_rules", false)) and S.hash_of(back) == S.hash_of(w.definition()), "the switch survives the round trip (same hash)")
	var cfg := Gen.config_for(back, 3, "normal")
	check(bool(cfg.get("scenario_rules", false)), "the match uses the map's own rules")
	check(int(cfg.sides[0].slot) == 0 and int(cfg.sides[1].slot) == 1, "side 1 and side 2 take the map's first and second player starts")
	# worldfix12: the map's win rule is kept for the scenario to check (cfg.map_win12); the match keeps the scenario's own
	check(str(cfg.get("map_win12", {})).contains("420") and String(cfg.victory) == String(SimWorld.default_config().victory),
		"the map's win rule (survive 420 s) is kept for the scenario, the match keeps its usual one: %s" % str(cfg.get("map_win12", {})))
	check_eq(SimWorld.validate_config(cfg), "", "the config is valid")
	var a := SimWorld.new_match(cfg)
	var b := SimWorld.new_match(cfg.duplicate(true))
	check(a != null and b != null, "the match starts")
	if a == null or b == null:
		w.free()
		return
	check_eq(_count_tag(a, "depot"), 1, "the map's tagged depot is placed")
	check_eq(_count_tag(a, "scouts"), 3, "and its three riflemen")
	var militia := 0
	for e in a.entities.values():
		if String(e.kind) == "unit" and String(e.def) == "b_militia" and int(e.owner) == 1:
			militia += 1
	check(militia >= 2, "and the enemy's two guards (%d militia on side 2)" % militia)
	check_eq((a.sys_state.scn12.tags.get("team", []) as Array).size(), 5, "the scenario's own five-man team is placed on top")
	check_eq((a.sys_state.scn12.tags.get("depot", []) as Array).size(), 1, "the scenario's objective sees the map's depot")
	check_eq(String(a.map.regions[0].name), "Middle", "the map's region is there")
	for i in 300:
		a.step()
		b.step()
	check_eq(int(a.sys_state.triggers.fired[0]), 1, "the map's own trigger fired after 5 seconds")
	check_eq(a.state_hash(), b.state_hash(), "the same scenario gives the same match twice (same hash)")
	var depot := -1
	for id in a.entities:
		if String(a.entities[id].get("tag", "")) == "depot":
			depot = int(id)
	a.entities.erase(depot)   # the depot is gone (as if destroyed)
	for i in 40:
		a.step()
	var board: Array = S.board(a)
	var done := false
	for o in board:
		if String(o.get("id", "")) == "2":
			done = String(o.get("s", o.get("state", ""))) == "done"
	check(done, "with the map's depot gone the destroy objective is done: %s" % str(board))
	w.free()
	_clean()


func test_the_switch_needs_a_map_editor_map() -> void:
	_clean()
	var mp := _map_with_rules()
	var w = _writer(mp)
	w.set_map_rules(true)
	w.set_map("river_crossing_s")
	check(not w.doc.has("map_rules") and not w.doc.has("map_file"), "picking a built-in map drops the map file and the switch")
	check(w._rules_chk.disabled and not w._rules_chk.button_pressed, "the switch is off and greyed out for a built-in map")
	check(w.set_map_rules(true) != "" and not w.doc.has("map_rules"), "and cannot be turned on")
	var c := S.config(w.definition())
	check(not c.has("map_file") and not c.has("scenario_rules"), "a built-in map scenario sets up as before")
	w.free()
	_clean()


# ---------------------------------------------------------------- worldfix12 (review findings)
## A match from the writer with the map's rules on: map win rule `win`, the scenario's one required objective
## survive `secs`.
func _rules_match(win: Dictionary, secs: int) -> SimWorld:
	_clean()
	var mp := _map_with_rules(win)
	var wr = _writer(mp)
	wr.set_objective(0, "secs", secs)
	check_eq(wr.set_map_rules(true), "", "the map's rules are on")
	var cfg := S.config(wr.definition())
	wr.free()
	check_eq(SimWorld.validate_config(cfg), "", "the config is valid")
	var m := SimWorld.new_match(cfg)
	check(m != null, "the match starts")
	return m


func _run_to_end(m: SimWorld, max_secs: int) -> void:
	for i in max_secs * SimWorld.TICK_RATE:
		m.step()
		if bool(m.match_state.get("ended", false)):
			return


## Objectives first: the scenario's survive 20 s is done before the map's survive 40 s. The scenario is won by its
## own objective (no reason), at 20 s.
func test_scenario_objectives_first_decide_it() -> void:
	var m := _rules_match({"victory": "survive", "victory_params": {"seconds": 40}}, 20)
	if m == null:
		return
	_run_to_end(m, 60)
	var st: Dictionary = m.sys_state.scn12
	check(bool(m.match_state.ended) and String(st.result) == "won" and String(st.fail) == "",
		"the scenario's own objective won it: result %s, reason '%s'" % [String(st.result), String(st.fail)])
	check(int(st.end_tick) < 40 * SimWorld.TICK_RATE, "at %d s, before the map's rule (40 s)" % int(int(st.end_tick) / SimWorld.TICK_RATE))
	_clean()


## The map's rule first: the map's survive 20 s is met before the scenario's survive 40 s. The match ends there and
## the scenario records it: won, reason map_rule, and the board and the report say so.
func test_the_map_rule_first_is_recorded_won() -> void:
	var m := _rules_match({"victory": "survive", "victory_params": {"seconds": 20}}, 40)
	if m == null:
		return
	check(String(m.cfg.victory) != "combined", "the match does not run the map's rule itself")
	_run_to_end(m, 60)
	var st: Dictionary = m.sys_state.scn12
	check(bool(m.match_state.ended) and int(m.match_state.winner) == 0, "the match ended with side 1 the winner")
	check(String(st.result) == "won" and String(st.fail) == "map_rule",
		"the scenario records it: result '%s', reason '%s' (the review saw result '' here)" % [String(st.result), String(st.fail)])
	check(int(st.end_tick) >= 20 * SimWorld.TICK_RATE and int(st.end_tick) < 40 * SimWorld.TICK_RATE, "at %d s" % int(int(st.end_tick) / SimWorld.TICK_RATE))
	var row := {}
	for b in S.board(m):
		if String(b.id) == "map_rule":
			row = b
	check(String(row.get("state", "")) == "done" and String(row.get("text", "")).contains("survive 20 s"), "the board shows the map's rule as met: %s" % str(row))
	var lines := "\n".join(S.report_lines(m, 0))
	check(lines.contains("Ended by the map's win rule") and lines.contains("you met it first"), "the report says the map's rule ended it: %s" % lines)
	_clean()


## The map's rule first, met by the enemy (a survive rule for the second player start only): the scenario is lost,
## reason map_rule, and the enemy wins the match.
func test_the_map_rule_met_by_the_enemy_is_lost() -> void:
	var m := _rules_match({"victory": "survive", "victory_params": {"seconds": 20, "slot": 1}}, 40)
	if m == null:
		return
	_run_to_end(m, 60)
	var st: Dictionary = m.sys_state.scn12
	check(String(st.result) == "lost" and String(st.fail) == "map_rule", "the scenario is lost by the map's rule: '%s' '%s'" % [String(st.result), String(st.fail)])
	check(bool(m.match_state.ended) and int(m.match_state.winner) == 1, "and side 2 wins the match")
	check("\n".join(S.report_lines(m, 0)).contains("the enemy met it first"), "the report says the enemy met it")
	_clean()


## One tag on the map's own units and on the scenario's forces is a problem (the two groups would merge silently).
func test_a_tag_on_both_is_a_problem() -> void:
	_clean()
	var mp := _map_with_rules()
	var w = _writer(mp)
	w.set_map_rules(true)
	check_eq(w.problems(), [], "different tags: no problems")
	w.set_asset(0, "tag", "scouts")   # the map's riflemen carry "scouts" too
	var shared := false
	for p in w.problems():
		if String(p).contains("'scouts'") and String(p).contains("map's own"):
			shared = true
	check(shared, "the same tag on both is listed: %s" % str(w.problems()))
	w.set_map_rules(false)
	check_eq(w.problems(), [], "with the map's rules off its tags do not count, so no problem")
	w.free()
	_clean()


## A minefield on the map is not counted as a unit on the Map page.
func test_minefields_are_not_units() -> void:
	_clean()
	var mp := _map_with_rules({"victory": "survive", "victory_params": {"seconds": 420}}, true)
	var w = _writer(mp)
	w.set_map_rules(true)
	var t := String(w.map_rules_text())
	check(t.contains("5 units and 1 building ") and t.contains("1 minefield"), "5 units, 1 building and the minefield on its own: %s" % t)
	w.free()
	_clean()
