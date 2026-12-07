extends "res://tests/test_base.gd"
## G12 close-out: Forge languages in matches (sim/systems/forge_match12.gd, config `languages`).
## Off: nothing is created. On: who speaks what, barks and their limits, intercepts and learning, names, the same
## hash twice, and the parts the player sees (presentation/hud/world12_view.gd, the after-action lines).

const FM = preload("res://sim/systems/forge_match12.gd")
const MW = preload("res://sim/systems/match_world12.gd")
const View = preload("res://presentation/hud/world12_view.gd")
const T := 20


func _cfg(fa: String, fb: String, on := true) -> Dictionary:
	var c := SimWorld.default_config()
	c.sides[0].faction = fa
	c.sides[1].faction = fb
	c.sides[1].ai = false
	if on:
		c.languages = true
	return c


func _events(w: SimWorld, kind: String) -> Array:
	var out: Array = []
	for ev in w.event_log:
		if String(ev.get("type", "")) == kind:
			out.append(ev)
	return out


func _step_to_second(w: SimWorld) -> void:
	w.step()
	while w.tick % T != 11:
		w.step()


func test_off_creates_nothing() -> void:
	var w := SimWorld.new_match(_cfg("shadow_coalition", "machine", false))
	for i in 200:
		w.step()
	check(not w.sys_state.has(FM.KEY), "no language state without languages: true")
	check(_events(w, "ForgeBark").is_empty() and _events(w, "ForgeIntercept").is_empty(), "no barks or intercepts")
	check(FM.lang_of(w, 0) == "" and FM.unit_name(w, 0, 5) == "" and FM.op_name(w, 0, 1) == "", "no language, no names")
	check(FM.report_lines(w, 0).is_empty(), "no report lines")
	check(View.attach(null, null) == null, "the view attaches to nothing without a match")
	var c := _cfg("human_a", "human_b")
	c.languages = "yes"
	check(SimWorld.validate_config(c).contains("languages"), "a languages value that is not true or false is a config error")


func test_who_speaks_what() -> void:
	var w := SimWorld.new_match(_cfg("shadow_coalition", "machine"))
	check(w.sys_state.has(FM.KEY), "languages: true creates the state when the match is made")
	check_eq(FM.lang_of(w, 0), "scav_cant", "Shadow Coalition speaks the Scavenger cant")
	check_eq(FM.lang_of(w, 1), "machine_proto", "Machine speaks the Machine protocol")
	var h := SimWorld.new_match(_cfg("human_a", "shadow_coalition"))
	check_eq(FM.lang_of(h, 0), "", "a human side speaks English (no package)")
	check(FM.unit_name(h, 0, 7) == "" and FM.unit_name(h, 1, 7) != "", "names only for the side with a language")
	check(FM.unit_name(h, 1, 7) == FM.unit_name(h, 1, 7) and FM.unit_name(h, 1, 7) != FM.unit_name(h, 1, 8), "a unit keeps its name; another unit gets another")
	check(FM.op_name(h, 1, 3) == FM.op_name(h, 1, 3).to_upper() and FM.op_name(h, 1, 3) != "", "operation names in capitals")
	check(FM.person_name(h, 1, 3) != "", "person names for the soldier-name files")


func test_order_barks_and_their_limit() -> void:
	var w := SimWorld.new_match(_cfg("human_a", "shadow_coalition"))
	var a := w.spawn_unit("rifleman", 1, Vector2(30.5, 30.5))
	var b := w.spawn_unit("rifleman", 1, Vector2(31.5, 30.5))
	for i in 3:
		w.step()
	var n0 := _events(w, "ForgeBark").size()
	do_cmd(w, 1, {"type": "move", "unit_ids": [a], "target": Vector2(34.5, 30.5)})
	var barks := _events(w, "ForgeBark")
	check_eq(barks.size(), n0 + 1, "an order to a Shadow unit gets one spoken acknowledgement")
	if barks.size() > n0:
		var k: Dictionary = barks[-1]
		check(int(k.id) == a and String(k.subtitle) == "Moving." and String(k.native) != "" and String(k.name) != "", "native line, English subtitle and the unit's name")
		check(String(k.native).split(" ").size() == 3, "a three-word line")
	do_cmd(w, 1, {"type": "move", "unit_ids": [b], "target": Vector2(34.5, 31.5)})
	check_eq(_events(w, "ForgeBark").size(), n0 + 1, "a second order right after is not spoken (the side's gap)")
	for i in int(FM.rules().get("order_gap_s", 10)) * T:
		w.step()
	var n1 := _events(w, "ForgeBark").size()
	do_cmd(w, 1, {"type": "attack_move", "unit_ids": [b], "target": Vector2(40.5, 31.5)})
	check_eq(_events(w, "ForgeBark").size(), n1 + 1, "after the gap the side speaks again")
	check(String(_events(w, "ForgeBark")[-1].subtitle) == "Attacking the target.", "an attack order gets the attack line")
	do_cmd(w, 0, {"type": "move", "unit_ids": [w.units_of(0)[0].id], "target": Vector2(10.5, 10.5)})
	for ev in w.events:
		check(String(ev.get("type", "")) != "ForgeBark", "a human side's orders are not spoken in a Forge language")


func test_intercepts_teach_words() -> void:
	var w := SimWorld.new_match(_cfg("human_a", "shadow_coalition"))
	var me := w.spawn_unit("rifleman", 0, Vector2(60.5, 60.5))
	var them := w.spawn_unit("rifleman", 1, Vector2(66.5, 60.5))
	_step_to_second(w)
	var ic := _events(w, "ForgeIntercept")
	check(not ic.is_empty(), "the player's unit near a Shadow unit hears an intercept")
	if ic.is_empty():
		return
	var first: Dictionary = ic[0]
	check(int(first.listener) == 0 and int(first.speaker) == 1 and String(first.lang) == "scav_cant", "heard by side 0, spoken by side 1")
	check(int(first.known) == 0 and String(first.subtitle) == "", "at first nothing is understood and there is no subtitle")
	check(String(first.learned) != "" and FM.known_words(w, 0, 1) == 1, "each intercept teaches one word")
	var txt := View.intercept_text(first)
	check(txt.begins_with("Intercepted, Scavenger cant") and txt.contains("New word"), "the message-log line: %s" % txt)
	var k0 := FM.known_words(w, 0, 1)
	w.destroy(them, "killed", 0)
	MW.tick(w)   # the end-of-step hook, on the EntityDestroyed event just emitted
	check_eq(FM.known_words(w, 0, 1), k0 + 1, "destroying one of their units teaches one more word")
	w.spawn_unit("rifleman", 1, Vector2(70.5, 60.5))
	for i in int(FM.rules().get("intercept_gap_s", 25)) * T - 2 * T:
		w.step()
	check_eq(_events(w, "ForgeIntercept").size(), ic.size(), "no second intercept inside the gap")
	for i in 3 * T:
		w.step()
	check_eq(_events(w, "ForgeIntercept").size(), ic.size() + 1, "the next one after the gap")
	var lines := FM.report_lines(w, 0)
	check(not lines.is_empty() and String(lines[0]).contains("words understood"), "after-action line: %s" % (lines[0] if not lines.is_empty() else ""))
	check(me > 0, "listener unit exists")


func test_full_knowledge_gives_the_subtitle() -> void:
	var w := SimWorld.new_match(_cfg("human_a", "shadow_coalition"))
	w.sys_state[FM.KEY].known[0] = {1: FM.teach_order().duplicate()}
	w.spawn_unit("rifleman", 0, Vector2(60.5, 60.5))
	w.spawn_unit("rifleman", 1, Vector2(66.5, 60.5))
	_step_to_second(w)
	var ic := _events(w, "ForgeIntercept")
	check(not ic.is_empty() and String(ic[0].subtitle) != "" and int(ic[0].known) == int(ic[0].total), "a side that knows every word reads the whole line")


func _ai_match() -> SimWorld:
	var c := SimWorld.default_config()
	c.seed = 3
	c.map = "river_crossing_s"
	c.sides[0].ai = true
	c.sides[0].faction = "shadow_coalition"
	c.sides[1].faction = "machine"
	c.languages = true
	var w := SimWorld.new_match(c)
	w.run_ticks(3000)
	return w


func test_computer_match_twice_same_hash() -> void:
	var a := _ai_match()
	var b := _ai_match()
	check_eq(a.state_hash(), b.state_hash(), "two runs of the same match with languages on give the same hash")
	var st: Dictionary = a.sys_state[FM.KEY]
	check(int(st.barks) > 0, "units barked (%d)" % int(st.barks))
	check(int(st.icpts) > 0, "lines were intercepted (%d)" % int(st.icpts))
	check(int(st.barks) <= a.tick / (int(FM.rules().get("bark_gap_s", 5)) * T) * 2 + 2, "barks stay inside the side gaps")
