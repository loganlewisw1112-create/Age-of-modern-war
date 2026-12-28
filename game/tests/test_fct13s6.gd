extends "res://tests/test_base.gd"
## G13 slice 6: only Modern Human does any of it, by every way of test_fct13s4; wrong types in every field of every order change nothing;
## and nothing tells the other side, or tells an origin before the lab has found it.

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const A = preload("res://tests/test_lab_addon13.gd")
const K = preload("res://tests/test_lab_pkg13.gd")
const R = preload("res://tests/test_refine13.gd")
const E = preload("res://tests/test_extract13.gd")
const Y = preload("res://tests/test_spoil13.gd")
const D = preload("res://tests/test_raid_lab13.gd")
const V = preload("res://tests/test_cave13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const Cave13 = preload("res://sim/systems/cave13.gd")
const Script13 = preload("res://sim/systems/script13.gd")
const Raids = preload("res://sim/systems/raids13_s6.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const HUMAN_A := "human_a"
const MODERN_ONLY := "Only Modern Human bunkers can do this."
const INVALID := "This order is not valid."
const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const EVENTS := ["Find13", "Lab13", "Refine13", "Spoil13", "Cave13", "Raid13"]
const STATE := ["finds13", "lab13", "refine13", "refine13_books", "spoil13", "cave13"]


func _others() -> Array:
	Content.load_all()
	var out: Array = Content.faction_ids().filter(func(id): return String(id) != HUMAN_A and not String(id).begins_with("_"))
	out.sort()
	return out


## Every order of the slice in a match that would carry it out: [{w, b, cmds}].
func _matches() -> Array:
	var out: Array = []
	# a bunker with nothing yet
	var s := S.scene()
	T.people(s.w, s.b, 40)
	var floor := S.sound_floor(s.w, s.b)
	var find := S.put(s.w, s.b, floor, "quartz_vein")
	Finds13._know(s.w, 0, find)
	var blank: Dictionary = s.b.understrike_floors.filter(func(f): return f != floor)[0]
	out.append({"w": s.w, "b": s.b, "cmds": [
		S.cmd(s.b, "find13_survey", {"floor_id": int(blank.id)}),
		S.cmd(s.b, "find13_sample", {"find_id": int(find.id)}),
		S.cmd(s.b, "find13_open", {"find_id": int(find.id), "yes": true}),
		S.cmd(s.b, "lab13_build", {"floor_id": int(blank.id)})]})
	# a rare find in the way of a corridor
	s = S.scene()
	floor = S.sound_floor(s.w, s.b)
	find = S.put(s.w, s.b, floor, "cut_stone")
	do_cmd(s.w, 0, S.cmd(s.b, "understrike_plan", {"floor_id": int(floor.id), "kind": "corridor", "cells": range(1, 7).map(func(y): return Vector2i(5, -y)), "from_hall": true}))
	S.run(s.w, 150)
	out.append({"w": s.w, "b": s.b, "cmds": [S.cmd(s.b, "find13_decide", {"find_id": int(find.id), "dig": true})]})
	# a main lab without an add-on lab
	s = T.lab_scene()
	out.append({"w": s.w, "b": s.b, "cmds": [S.cmd(s.b, "lab13_addon", {"addon_type": "geology"})]})
	# both labs at work, packages in store
	s = K.pkg_scene()
	K.facility(s.w)
	s.A = A.geology(s.w, s.b)
	s.slot = str(int(s.A.id))
	s.find = A.sampled(s.w, s.b, s.b.understrike_floors[0], "ore_body")
	T.lab(s.w, s.b).stock["purge"] = 2
	do_cmd(s.w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": A.exam(s.find, 1)}))
	out.append({"w": s.w, "b": s.b, "cmds": [
		S.cmd(s.b, "lab13_research", {"slot": Lab13.MAIN, "project": D.main_project(s.w, s.b)}),
		S.cmd(s.b, "lab13_cancel", {"slot": s.slot}),
		S.cmd(s.b, "lab13_package", {"kind": "purge"}),
		S.cmd(s.b, "lab13_tier"),
		S.cmd(s.b, "lab13_send", {"kind": "purge", "count": 1}),
		S.cmd(s.b, "lab13_switch", {"slot": s.slot, "on": false})]})
	# machines, a refinery, a truck
	s = E.site("quartz")
	out.append({"w": s.w, "b": s.b, "cmds": [E.work(s)]})
	s = E.site("quartz")
	do_cmd(s.w, 0, E.work(s))
	S.run(s.w, 30)
	out.append({"w": s.w, "b": s.b, "cmds": [E.stop(s)]})
	s = R.plant_scene()
	R.support(s.w, "cut_stone")
	out.append({"w": s.w, "b": s.b, "cmds": [S.cmd(s.b, "refine13_set", {"work_id": int(s.work.id), "line": "cell", "on": false})]})
	s = Y.yard_scene()
	var truck := Y.truck(s, 1)
	Y.heap(s, 0)
	out.append({"w": s.w, "b": s.b, "cmds": [S.cmd(s.b, "spoil13_auto", {"on": not bool(Spoil13.page(s.w, 0, int(s.b.id)).auto)}),
		Y.haul(s, truck, {"floor_id": int(s.b.understrike_floors[0].id)})]})
	return out


## The wing plans and the machines of the slice, which go by older orders.
func _older_ways(b: Dictionary) -> Array:
	var out: Array = C6.MACHINES.values().map(func(def): return S.cmd(b, "queue_unit", {"item": def}))
	out.append(S.cmd(b, "queue_unit", {"item": C6.SPOIL_TRUCK}))
	for template in C6.WINGS:
		out.append(S.cmd(b, "understrike_plan", {"floor_id": int(b.understrike_floors[0].id), "kind": "wing", "template": template, "x": 3, "y": -6}))
	return out


func _state(w: SimWorld) -> Array:
	return [STATE.map(func(k): return var_to_str(w.sys_state.get(k))), S.money(w, 0), S.money(w, 1)]


func _slice_events(w: SimWorld) -> Array:
	return w.events.filter(func(ev): return EVENTS.any(func(p): return String(ev.type).begins_with(p)))


# ---------------------------------------------------------------- the faction rule
func test_every_order_is_judged_here_and_valid_for_modern_human() -> void:
	var registered: Array = SimWorld.COMMANDS.keys().filter(func(t): return ["find13_", "lab13_", "refine13_", "spoil13_", "haul13_"].any(func(p): return String(t).begins_with(p)))
	var listed: Array = []
	for m in _matches():
		for cmd in m.cmds:
			listed.append(cmd.type)
			check_eq(m.w.preview_command(cmd), "", "%s: valid for Modern Human" % cmd.type)
	registered.sort()
	listed.sort()
	check_eq(registered, listed, "every slice 6 order is judged here")


func test_rule1_other_factions_are_refused() -> void:
	for m in _matches():
		var before: String = m.w.factions[0].faction_def
		for id in _others():
			m.w.factions[0].faction_def = id
			for cmd in m.cmds:
				check_eq(m.w.preview_command(cmd), MODERN_ONLY, "%s: %s" % [id, cmd.type])
			for cmd in _older_ways(m.b):
				check(m.w.preview_command(cmd) != "", "%s: %s %s is refused" % [id, cmd.type, cmd.get("item", cmd.get("template", ""))])
		var w := S.reloaded(m.w)
		var twin := S.reloaded(m.w)
		for cmd in m.cmds:
			w.submit(cmd)
		w.step()
		twin.step()
		check_eq(_state(w), _state(twin), "%s: nothing began" % m.cmds[0].type)
		check_eq(S.of_type(w.events, "CommandRejected").size(), m.cmds.size(), "%s: each was refused" % m.cmds[0].type)
		m.w.factions[0].faction_def = before


func test_rule2_a_captured_bunker_works_for_nobody_else() -> void:
	for m in _matches():
		for id in _others() + [HUMAN_A]:
			var w := S.reloaded(m.w)
			var b: Dictionary = w.entities[int(m.b.id)]
			w.factions[1].faction_def = id
			b.owner = 1
			for cmd in m.cmds:
				check(w.preview_command(cmd) != "", "%s: its former owner orders nothing there" % cmd.type)
				var theirs: Dictionary = cmd.merged({"issuer": 1}, true)
				if id != HUMAN_A:
					check_eq(w.preview_command(theirs), MODERN_ONLY, "%s holds the bunker: %s" % [id, cmd.type])
				elif String(cmd.type).begins_with("find13_") and cmd.has("find_id"):
					check_eq(w.preview_command(theirs), w.preview_command(theirs.merged({"find_id": 999999}, true)), "%s: it learns nothing of the finds" % cmd.type)
			var struck := S.of_type(S.run(w, 60), "Find13Struck").any(func(ev): return ev.owners == [1])
			check(not struck or id == HUMAN_A and m.cmds[0].type == "find13_decide", "%s: only the crew that digs on for a Modern Human captor meets a find" % id)
			if not struck:
				check_eq([Finds13.page(w, 1, int(b.id)), Finds13.signs(w, 1)], [[], []], "%s: no find is told" % id)
			check_eq(Network13.count_check(w) + Stock13.check(w) + Spoil13.check(w), [], "%s, %s: the books balance" % [id, m.cmds[0].type])


func test_rule3_no_other_side_has_a_page() -> void:
	for id in _others():
		var s := A.geo_scene()
		s.w.factions[0].faction_def = id
		var bid := int(s.b.id)
		check_eq([Finds13.page(s.w, 0, bid), Finds13.survey_rows(s.w, 0, bid), Lab13.page(s.w, 0, bid), Refine13.page(s.w, 0, bid), Spoil13.page(s.w, 0, bid), Raids.page(s.w, 0, bid)],
			[[], [], {}, {}, {}, []], "%s: no page" % id)


func test_rule5_editor_options_and_difficulty_change_nothing() -> void:
	Content.load_all()
	var ms := _matches()
	for difficulty in Content.rules().ai_difficulties.keys():
		for instant in [false, true]:
			for m in ms:
				m.w.cfg.instant_build = instant
				m.w.cfg.ai_difficulty = difficulty
				for id in _others():
					m.w.factions[0].faction_def = id
					for cmd in m.cmds:
						check_eq(m.w.preview_command(cmd), MODERN_ONLY, "%s, instant %s, %s: %s" % [id, instant, difficulty, cmd.type])


func test_rule6_an_old_save_with_the_flag_added_gains_no_state() -> void:
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if check(w != null, "the G12 fixture loads"):
		for flag in ["network13", "civil13", "finds13"]:
			w.cfg[flag] = true
		w.run_ticks(100)
		for key in STATE.slice(1):
			check(not w.sys_state.has(key), "%s does not appear" % key)


func test_rule7_the_ai_never_issues_them() -> void:
	var words := ["find13_", "lab13_", "refine13_", "spoil13_", "haul13_"]
	for dir in ["res://sim/ai", "res://sim/systems"]:
		for path in DirAccess.get_files_at(dir):
			if path.ends_with(".gd") and (dir.ends_with("ai") or (path.contains("ai") and not path.contains("raid") and not path.contains("rail") and not path.contains("train"))):
				var text := FileAccess.get_file_as_string(dir.path_join(path))
				check(words.all(func(p): return not text.contains(p)), "%s names no slice 6 order" % path)


# ---------------------------------------------------------------- wrong types
const NUMBER := [TYPE_INT, TYPE_FLOAT]
## Written out here, not read from the sim: every other field is an id, a number.
const TYPES := {"yes": [TYPE_BOOL], "dig": [TYPE_BOOL], "on": [TYPE_BOOL], "slot": [TYPE_STRING], "kind": [TYPE_STRING], "project": [TYPE_STRING],
	"addon_type": [TYPE_STRING], "line": [TYPE_STRING], "count": NUMBER}
const JUNK := ["x", "", [], [1], {}, {"a": 1}, null, true, 1, 1.5, Vector2i(1, 2), NAN, INF, -1, 1000000000000]

func test_wrong_types_in_every_field_change_nothing() -> void:
	for m in _matches():
		var twin := S.reloaded(m.w)
		twin.step()
		var clean := _state(twin)
		for cmd in m.cmds:
			for field in cmd.keys() + ["yes", "floor_id", "find_id", "link_id", "vehicle_id"]:
				if field in ["type", "issuer"]:
					continue
				var w := S.reloaded(m.w)
				var sent := 0
				for value in JUNK:
					var bad: Dictionary = cmd.duplicate(true)
					bad[field] = value
					var types: Array = TYPES.get(field, NUMBER)
					var why := w.preview_command(bad)
					if not types.has(typeof(value)):
						check_eq(why, INVALID, "%s, %s = %s" % [cmd.type, field, str(value)])
					elif cmd.has(field) and field.ends_with("_id") and [cmd.type, field] != ["haul13_order", "floor_id"]:   # there no floor (below 0) means every floor
						check(why != "", "%s, %s = %s is refused" % [cmd.type, field, str(value)])
					if why != "":
						w.submit(bad)
						sent += 1
				w.step()
				check_eq(_state(w), clean, "%s: refused orders with a wrong %s change nothing" % [cmd.type, field])
				check_eq(S.of_type(w.events, "CommandRejected").size(), sent, "%s, %s: each is answered" % [cmd.type, field])


func test_odd_numbers_and_missing_fields() -> void:
	for m in _matches():
		for cmd in m.cmds:
			for field in cmd.keys():
				if field in ["type", "issuer"]:
					continue
				var less: Dictionary = cmd.duplicate()
				less.erase(field)
				var why: String = m.w.preview_command(less)
				if not [cmd.type, field] in [["find13_open", "yes"], ["haul13_order", "floor_id"], ["lab13_send", "count"], ["refine13_set", "line"], ["refine13_set", "on"]]:
					check(why != "", "%s without %s is refused" % [cmd.type, field])
			if cmd.has("count"):
				for n in [0, -1, NAN, INF, -INF, 1000000000000]:
					check(m.w.preview_command(cmd.merged({"count": n}, true)) != "", "%s: a count of %s" % [cmd.type, str(n)])


# ---------------------------------------------------------------- hidden information
## Every word side `fid` can read about this bunker.
func _all_pages(w: SimWorld, fid: int, b: Dictionary) -> Array:
	var bid := int(b.id)
	var out: Array = [Finds13.page(w, fid, bid), Finds13.signs(w, fid), Finds13.survey_rows(w, fid, bid), Lab13.page(w, fid, bid), Lab13.sample_rows(w, fid, bid), Refine13.page(w, fid, bid),
		Spoil13.page(w, fid, bid), Raids.page(w, fid, bid), Cave13.page(w, fid), Cave13.map_rows(w, fid), Lab13.project_list(w, fid, Lab13.MAIN, bid)]
	for floor in b.understrike_floors:
		out.append_array([Finds13.marks(w, fid, int(floor.id)), Finds13.chamber(w, fid, int(floor.id)), Lab13.strip(w, fid, int(floor.id)), Lab13.build_row(w, fid, bid, int(floor.id))])
	for a in T.lab(w, b).get("addons", []):
		out.append(Lab13.project_list(w, fid, str(int(a.id)), bid))
	for id in w.sys_state.finds13.finds:
		out.append(Lab13.sample_row(w, fid, int(id)))
	return out


func test_the_other_side_reads_nothing() -> void:
	for own_def in [HUMAN_A, "machine"]:
		for m in _matches():
			m.w.factions[1].faction_def = own_def
			V.cavern(m.w, m.b, S.add_floor(m.w, m.b))
			for page in _all_pages(m.w, 1, m.b):
				check(page.is_empty() or page is Dictionary and page.values().all(func(v): return v is Array and v.is_empty()) or _idle_list(page), "side 1 reads: %s" % str(page).left(200))
			for cmd in m.cmds:
				var real: String = m.w.preview_command(cmd.merged({"issuer": 1}, true))
				var none: Dictionary = cmd.merged({"issuer": 1}, true)
				for field in ["find_id", "vehicle_id", "work_id", "floor_id"]:
					if none.has(field):
						none[field] = 999999
				check_eq(real, m.w.preview_command(none), "%s: the refusal tells side 1 nothing" % cmd.type)


## The list of projects any side of this faction could read: names no sample and is not in work.
func _idle_list(page: Variant) -> bool:
	return page is Array and page.all(func(p): return p.has("id") and not String(p.id).begins_with("sample") and not str(p).contains("running\": true"))


## A side with its own bunker names finds it does not know: the same refusal as for a number that is nobody's.
func test_a_find_not_known_is_a_find_that_is_not_there() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	w.factions[1].faction_def = HUMAN_A
	var other := S.bunker(w, 1, 3)
	var floor := S.sound_floor(w, s.b)
	var find := S.put(w, s.b, floor, "cut_stone")
	var mine := S.cmd(s.b, "x")
	for known in [false, true]:
		if known:
			Finds13._know(w, 0, find)
		for type in ["find13_sample", "find13_open", "find13_work", "find13_stop", "find13_decide", "haul13_order"]:
			var fields := {"type": type, "yes": true, "dig": true, "on": true, "vehicle_id": 5}
			for who in ([mine] if not known else []) + [{"issuer": 1, "building_id": int(other.id)}]:
				var real := w.preview_command(who.merged(fields, true).merged({"find_id": int(find.id)}, true))
				check(real != "", "%s is refused" % type)
				check_eq(real, w.preview_command(who.merged(fields, true).merged({"find_id": 999999}, true)), "%s by side %d, known %s" % [type, int(who.issuer), known])


## Whatever a player may read or hear of a find before the study is over: every page, refusal, event and alert text.
func test_nothing_tells_the_origin_before_the_lab_does() -> void:
	var t := S.new()
	for kind in C6.KINDS:
		var s := A.geo_scene("")
		var w: SimWorld = s.w
		var floor := S.sound_floor(w, s.b)
		if floor == s.floor:
			floor = S.add_floor(w, s.b)
		var find := S.put(w, s.b, floor, kind)
		var name: String = Script13.site_name(w, find)
		var always: Array = t._leaks(_all_pages(w, 0, s.b).filter(func(p): return p is Array), kind, name)   # words of the main lab's own project list
		check(always.size() <= 1, "%s: few such words: %s" % [kind, always])
		var secret := func(v): return t._leaks(v, kind, name).filter(func(word): return not always.has(word))
		var heard: Array = []
		for type in S.ORDERS:   # not known yet
			heard.append(w.preview_command(S.cmd(s.b, type, {"find_id": int(find.id)})))
		check_eq(secret.call([heard, _all_pages(w, 0, s.b)]), [], "%s: before the survey" % kind)
		do_cmd(w, 0, S.cmd(s.b, "find13_survey", {"floor_id": int(floor.id)}))
		heard = S.run(w, C6.SURVEY_TICKS + 5)
		do_cmd(w, 0, S.cmd(s.b, "find13_sample", {"find_id": int(find.id)}))
		heard.append_array(w.events + S.run(w, C6.SAMPLE_TICKS + 5))
		var unit := E.machine(w, s.b, floor, String(C6.MACHINES.values()[0]))
		for level in [0, 1]:
			if level == 1:
				heard.append_array(A.finish(w, s.b, s.slot, A.exam(find, 1)))
				check_eq(int(find.identity[0]), 1, "%s: the first test is done" % kind)
			for state in ["closed", "open", "worked_out"]:
				find.state = state
				for type in S.ORDERS:
					for yes in [false, true]:
						heard.append(w.preview_command(S.cmd(s.b, type, {"find_id": int(find.id), "vehicle_id": int(unit.id), "yes": yes, "on": true, "slot": s.slot, "project": A.exam(find, 2)})))
				heard.append(_all_pages(w, 0, s.b))
			find.state = "closed"
			var ours := heard.filter(func(h): return not (h is Dictionary and h.has("owners") and h.owners != [0]))
			check_eq(secret.call(ours), [], "%s at identity %d" % [kind, level])
		heard = A.finish(w, s.b, s.slot, A.exam(find, 2))
		check_eq(int(find.identity[0]), 2, "%s: the study is done" % kind)
		check(not secret.call(_all_pages(w, 0, s.b)).is_empty(), "%s: now it is told" % kind)


func test_every_event_of_the_slice_is_for_its_owner_alone() -> void:
	for m in _matches():
		for cmd in m.cmds:
			m.w.submit(cmd)
		for i in 700:
			m.w.step()
			for ev in _slice_events(m.w):
				check_eq(ev.get("owners", []), [0], "%s is told to its owner" % ev.type)
