extends "res://tests/test_base.gd"
## G13 slice 6 RES-02, RES-03, DISC-02: the add-on tunnel, the Geology + materials lab, samples, projects that help underground, secrecy.

const T = preload("res://tests/test_lab13.gd")
const S = preload("res://tests/test_finds13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Script13 = preload("res://sim/systems/script13.gd")


## T.lab_scene with a finished geology lab in bay 1, its id as a slot name, and the kind's find behind B1 with a stored sample.
static func geo_scene(kind := "ore_body", extra := {}) -> Dictionary:
	var s := T.lab_scene(extra)
	s.A = geology(s.w, s.b)
	s.slot = str(int(s.A.id))
	if kind != "":
		s.find = sampled(s.w, s.b, s.b.understrike_floors[0], kind)
	return s


static func geology(w: SimWorld, b: Dictionary) -> Dictionary:
	w.cfg.instant_build = true
	T.order(w, b, "lab13_addon", {"addon_type": "geology"})
	S.run(w, 22)
	w.cfg.erase("instant_build")
	return T.lab(w, b).addons[0]


static func sampled(w: SimWorld, b: Dictionary, floor: Dictionary, kind: String, fid := 0) -> Dictionary:
	var find := S.put(w, b, floor, kind)
	Finds13._know(w, fid, find)
	find.sample[fid] = "stored"
	Lab13.on_sample(w, b, fid, find)
	return find


static func exam(find: Dictionary, level: int) -> String:
	return "sample:%d:%d" % [int(find.id), level]


## Runs this project to its end with a full crew; the events.
static func finish(w: SimWorld, b: Dictionary, slot: String, project: String) -> Array:
	var r := T.order(w, b, "lab13_research", {"slot": slot, "project": project})
	if not r.ok:
		return [{"type": "refused", "reason": r.reason}]
	var evs := S.run(w, 1)
	Lab13._slot(T.lab(w, b), slot).left = 1
	return evs + S.run(w, C6.LAB_STEP)


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


# ---------------------------------------------------------------- the tunnel
func test_the_first_add_on_pays_for_the_tunnel() -> void:
	var s := T.lab_scene()
	var w: SimWorld = s.w
	var L := T.lab(w, s.b)
	var before := S.money(w)
	do_cmd(w, 0, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}))
	check_eq([before.ore - S.money(w).ore, before.timber - S.money(w).timber], [180, 200], "180 ore and 200 timber")
	check_eq(int(C6.ADDONS.geology.first.credits), 800, "800 credits")
	var A: Dictionary = L.addons[0]
	check_eq([String(A.phase), int(A.bay), int(A.total)], ["dig", 0, 1200], "it is dug in the first bay")
	check_eq(Lab13._addon_price(L, "geology"), {"credits": 600, "ore": 120, "timber": 150}, "the next one costs 600 / 120 / 150")
	check_eq(Lab13.page(w, 0, int(s.b.id)).addons[0].cost, {"credits": 600, "ore": 120, "timber": 150}, "and the page says that")
	_say(w, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}), "This lab is already here.", "one of each")
	S.run(w, 700)
	check_eq([String(A.phase), Lab13.strip(w, 0, int(s.floor.id)).bays[0].look], ["dig", "dug"], "still digging")
	check(not People13.jobs_for(s.b).has("geologist"), "nobody works there yet")
	S.run(w, 120)
	check_eq([String(A.phase), Lab13.strip(w, 0, int(s.floor.id)).bays[0].look], ["fit", "fit1"], "then the fit-out")
	S.run(w, 220)
	check_eq(Lab13.strip(w, 0, int(s.floor.id)).bays[0].look, "fit2", "in two steps")
	check(not People13.jobs_for(s.b).has("geologist") and Power13.consumers(s.b).filter(func(c): return c.type == "geology").is_empty(), "no crew, no load")
	var evs := S.run(w, 180)
	check_eq(S.of_type(evs, "Lab13AddonDone").size(), 1, "finished, said once")
	check_eq([int(People13.jobs_for(s.b).get("geologist", 0)), T.crew(w, s.b, "geologist")], [6, 6], "six geologists, at once")
	check_eq(Power13.consumers(s.b).filter(func(c): return c.type == "geology").map(func(c): return int(c.load)), [25], "one load of 25")
	var rec: Dictionary = w.sys_state.people13[int(s.b.id)]
	check_eq(Day13.work_floors(w, s.b, rec, Life13.modules(w, s.b, rec)).values().count(int(s.floor.id)), 18, "twelve and six go to work on this floor")


func test_a_next_add_on_takes_the_next_bay_and_four_are_the_end() -> void:
	var s := T.lab_scene()
	var L := T.lab(s.w, s.b)
	for i in 4:
		L.addons.append({"id": 70 + i, "type": "other%d" % i, "bay": [0, 2, 3, 1][i], "phase": "dig", "left": 90000, "total": 90000, "paid": {}, "slot": {}, "door": "open",
			"held_by": -1, "held_since": -1, "damage": 0, "off": false})
	_say(s.w, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}), "All four bays are taken.", "four")
	L.addons.pop_back()
	do_cmd(s.w, 0, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}))
	check_eq([int(L.addons[3].bay), int(L.addons[3].total), L.addons[3].paid], [1, 900, {"credits": 600, "ore": 120, "timber": 150}], "the free bay, the second price")
	_say(s.w, S.cmd(s.b, "lab13_addon", {"addon_type": "robots"}), "Unknown lab.", "a lab nobody knows")


func test_the_dig_waits_while_the_floor_is_not_secure() -> void:
	var s := T.lab_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}))
	var A: Dictionary = T.lab(w, s.b).addons[0]
	for part in [["raid", {"owner": 1, "strength": 2, "pressure": 0, "opens_at": 1 << 40}], ["occupied_by", 1], ["repair_ticks", 5000]]:
		while w.tick % 20 != 2:
			w.step()
		s.floor[part[0]] = part[1]
		var left := int(A.left)
		_say(w, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}), "The main lab is not working: %s" % Lab13._down(w, s.b, s.floor), "nor is a new one begun")
		S.run(w, 10)
		check_eq([int(A.left), String(A.door)], [left, "shut"], "%s: no digging, the tunnel door is shut" % part[0])
		s.floor.erase(part[0])
		S.run(w, 10)
		check_eq([int(A.left), String(A.door)], [left - 10, "open"], "%s: it goes on" % part[0])
	w.sys_state.power13[int(s.b.id)].on = false
	var left := int(A.left)
	while w.tick % 20 != 19:
		w.step()
	check(left - int(A.left) <= 0, "no digging without bunker power")


func test_the_add_on_stands_still_with_the_main_lab() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	S.run(w, 10)
	var A: Dictionary = s.A
	var step := func() -> int:
		var before := int(A.slot.left)
		S.run(w, C6.LAB_STEP)
		return before - int(A.slot.left)
	check_eq(step.call(), 1000, "six geologists do all of it")
	do_cmd(w, 0, S.cmd(s.b, "lab13_switch", {"slot": "main", "on": false}))
	S.run(w, 10)
	check_eq([step.call(), String(A.slot.pause)], [0, "The main lab is off."], "off with the main lab")
	check(not People13.jobs_for(s.b).has("geologist") and Power13.consumers(s.b).filter(func(c): return c.type in ["lab", "geology"]).is_empty(), "both crews free, no load")
	do_cmd(w, 0, S.cmd(s.b, "lab13_switch", {"slot": "main", "on": true}))
	S.run(w, 10)
	s.floor.room.cut13 = true
	while (w.tick + int(s.b.id)) % 10 != 0:
		w.step()
	s.floor.room.cut13 = true
	check_eq(Lab13._addon_down(s.floor, A, Lab13._down(w, s.b, s.floor)), "No power for the main lab.", "without power for the main lab")
	s.floor.room.erase("cut13")
	s.floor.room.addons13.geology.cut13 = true
	check_eq([Lab13._down(w, s.b, s.floor), Lab13._addon_down(s.floor, A, "")], ["", "No power for this lab."], "its own cut stops it alone")
	s.floor.room.addons13.geology.erase("cut13")
	T.crew_of(w, s.b, "researcher", 0)
	check(int(step.call()) > 0, "an empty main lab does not stop the geologists")
	do_cmd(w, 0, S.cmd(s.b, "lab13_switch", {"slot": s.slot, "on": false}))
	S.run(w, 10)
	check_eq([step.call(), String(A.slot.pause), T.crew(w, s.b, "geologist")], [0, "This lab is off.", 0], "its own switch")
	_say(w, S.cmd(s.b, "lab13_switch", {"slot": s.slot, "on": false}), "This lab is already off.", "once")
	check_eq(int(People13.jobs_for(s.b).get("researcher", 0)), 12, "the main lab works on")


func test_the_grid_can_cut_the_add_on_and_gives_it_back() -> void:
	var s := geo_scene("")
	var w: SimWorld = s.w
	var rows := Power13.consumers(s.b).filter(func(c): return c.type == "geology")
	check_eq(rows.size(), 1, "the grid sees it")
	s.floor.room.addons13.geology.cut13 = true
	Power13._clear_cuts(s.b)
	check(not s.floor.room.addons13.geology.has("cut13"), "and a cut ends with the shortage")


func test_a_held_add_on_takes_no_orders() -> void:
	var s := geo_scene()
	s.A.held_by = 1
	_say(s.w, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}), "Secure this lab first.", "raiders inside")
	S.run(s.w, 10)
	check(not s.floor.room.has("addons13") and not People13.jobs_for(s.b).has("geologist"), "its crew is out and it draws nothing")


# ---------------------------------------------------------------- samples: 0, 1, 2
func test_a_sample_goes_from_unknown_to_supported() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	var find: Dictionary = s.find
	check_eq(T.lab(w, s.b).samples, [int(find.id)], "the sample lies in the cold store")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(find, 2)}), "Run the first test on this sample first.", "no full study first")
	var evs := finish(w, s.b, s.slot, exam(find, 1))
	check_eq([int(find.identity[0]), String(find.sample[0])], [1, "stored"], "tentative, the sample is still there")
	check_eq(S.of_type(evs, "Find13Identity").size(), 1, "said once")
	check_eq(Finds13.page(w, 0, int(s.b.id))[0].kind_name, "", "the kind is not named yet")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(find, 1)}), "First test: rust-brown ore bands is already researched.", "not twice")
	finish(w, s.b, s.slot, exam(find, 2))
	check_eq([int(find.identity[0]), String(find.sample[0]), T.lab(w, s.b).samples], [2, "spent", []], "supported; the sample is used up")
	check_eq(Finds13.page(w, 0, int(s.b.id))[0].kind_name, "Ore body", "and now it has a name")
	check_eq(Lab13.sample_row(w, 0, int(find.id)).project, "", "nothing left to test")
	check(w.factions[0].research.done.all(func(p): return not String(p).begins_with("sample:")), "a sample is no research of the table")


func test_the_price_of_the_tests() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	var again := sampled(w, s.b, s.b.understrike_floors[2], "ore_body")
	var plates := S.put(w, s.b, s.floor, "plates")
	Finds13._know(w, 0, plates)
	for p in [[exam(s.find, 1), 150, 600], [exam(s.find, 2), 250, 900], [exam(again, 2), 250, 900], [exam(plates, 2), 250, 900]]:
		check_eq([Lab13._project(w, 0, p[0]).cost, Lab13._project(w, 0, p[0]).ticks], [{"credits": p[1]}, p[2]], p[0])
	Finds13.set_identity(w, 0, int(s.find.id), 2)
	Finds13.set_identity(w, 0, int(plates.id), 2)
	check_eq(Lab13._project(w, 0, exam(again, 2)).cost, {"credits": 100}, "a kind known before is quicker")
	check_eq(Lab13._project(w, 0, exam(plates, 2)).cost, {"credits": 250}, "a rare one never is")


func test_sample_orders_that_are_refused() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	var ask := func(project: String, slot := "") -> String:
		return w.preview_command(S.cmd(s.b, "lab13_research", {"slot": s.slot if slot == "" else slot, "project": project}))
	var id := int(s.find.id)
	for bad in ["sample:%d" % id, "sample:%d:3" % id, "sample:%d:0" % id, "sample:%d:1:1" % id, "sample:0%d:1" % id, "sample: %d:1" % id, "sample:+%d:1" % id, "sample:99999:1", "sample::1", "sample:"]:
		check_eq(ask.call(bad), "Nothing is known there.", "'%s'" % bad)
	check_eq(ask.call(exam(s.find, 1), "main"), "First test: rust-brown ore bands is not in this lab's branch.", "not in the main lab")
	check_eq(ask.call("combined_arms"), "Combined Arms is not in this lab's branch.", "nor the other way round")
	s.find.sample[0] = "taking"
	check_eq(ask.call(exam(s.find, 1)), "Take a sample first.", "not before it is there")
	s.find.sample[0] = "stored"
	var hidden := S.put(w, s.b, s.b.understrike_floors[2], "plates")
	check_eq(ask.call(exam(hidden, 1)), "Nothing is known there.", "a find this side has not seen: no hint that there is one")
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	check_eq(ask.call(exam(s.find, 1)), "First test: rust-brown ore bands is already being researched.", "not twice at once")
	check_eq(ask.call("s6_heat_wells"), "This lab is busy with First test: rust-brown ore bands.", "one at a time")
	check_eq(w.preview_command(S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"})), "", "the main lab beside it is free")


func test_cancelling_one_leaves_the_others() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	S.run(w, 25)
	var left := int(T.lab(w, s.b).slot.left)
	do_cmd(w, 0, S.cmd(s.b, "lab13_cancel", {"slot": s.slot}))
	check_eq([s.A.slot, String(T.lab(w, s.b).slot.project)], [{}, "combined_arms"], "only that one stops")
	check(int(T.lab(w, s.b).slot.left) <= left, "the other keeps what it has done")
	check_eq(String(s.find.sample[0]), "stored", "the sample is still good")


## The price of a test falls when the kind is known by then: what comes back is what was paid.
func test_a_price_that_fell_meanwhile_does_not_change_the_refund() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	var again := sampled(w, s.b, s.b.understrike_floors[2], "ore_body")
	Finds13.set_identity(w, 0, int(again.id), 1)
	while w.tick % 20 > 10:
		w.step()   # no income in the next ticks
	var had := int(w.factions[0].credits)
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(again, 2)}))
	check_eq(had - int(w.factions[0].credits), 250, "paid")
	Finds13.set_identity(w, 0, int(s.find.id), 2)
	check_eq(int(Lab13._project(w, 0, exam(again, 2)).cost.credits), 100, "cheaper now")
	do_cmd(w, 0, S.cmd(s.b, "lab13_cancel", {"slot": s.slot}))
	check_eq(int(w.factions[0].credits), had, "250 back")


func test_a_sample_in_another_bunker_needs_a_link() -> void:
	var s := geo_scene("")
	var w: SimWorld = s.w
	var other := S.bunker(w, 0, 2)
	S.run(w, 25)
	var find := sampled(w, other, other.understrike_floors[0], "ore_body")
	check_eq(T.lab(w, s.b).samples, [], "it lies where it was taken")
	check(w.preview_command(S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(find, 1)})).ends_with("no open link leads here."), "no way between them")
	var row := Lab13.sample_row(w, 0, int(find.id))
	check_eq([int(row.bunker), String(row.missing).contains("no open link")], [int(other.id), true], "and the row says so")


func test_the_row_names_what_is_missing() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	T.people(w, s.b, 60)
	var find := S.put(w, s.b, s.b.understrike_floors[0], "ore_body")
	check_eq(Lab13.sample_row(w, 0, int(find.id)), {}, "nothing of a find nobody has seen")
	Finds13._know(w, 0, find)
	check_eq(Lab13.sample_row(w, 0, int(find.id)).missing, "Take a sample first.", "the sample")
	find.sample[0] = "stored"
	check_eq(Lab13.sample_row(w, 0, int(find.id)).missing, "Build a main lab, then add a Geology + materials lab to it.", "both labs")
	T.build_now(w, s.b, s.b.understrike_floors[1])
	check_eq(Lab13.sample_row(w, 0, int(find.id)).missing, "Add a Geology + materials lab to the main lab.", "the add-on")
	var A := geology(w, s.b)
	var row := Lab13.sample_row(w, 0, int(find.id))
	check_eq([row.missing, row.lab, row.slot, row.project], ["", int(s.b.id), str(int(A.id)), exam(find, 1)], "ready to order")
	check_eq(Lab13.sample_row(w, 1, int(find.id)), {}, "nothing for another side")


func test_a_find_that_is_gone_gives_the_price_back() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	while w.tick % 20 > 5:
		w.step()   # no income in the next ticks
	var had := int(w.factions[0].credits)
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	check_eq(had - int(w.factions[0].credits), 150, "paid")
	w.sys_state.finds13.finds.erase(int(s.find.id))
	S.run(w, 10)
	check_eq([s.A.slot, int(w.factions[0].credits)], [{}, had], "the test ends without a result, and all of its price is back")


# ---------------------------------------------------------------- secrecy
func test_nothing_tells_what_a_find_is_before_it_is_supported() -> void:
	for kind in ["cut_stone", "ribs", "plates", "ore_body"]:
		var s := geo_scene(kind)
		var w: SimWorld = s.w
		var evs: Array = []
		var texts: Array = []
		var look := func() -> void:
			texts.append(str([Lab13.page(w, 0, int(s.b.id)), Lab13.project_list(w, 0, s.slot), Lab13.sample_row(w, 0, int(s.find.id)), Lab13.strip(w, 0, int(s.floor.id)),
				Finds13.page(w, 0, int(s.b.id))]))
			texts.append(str([Lab13.page(w, 1, int(s.b.id)), Lab13.project_list(w, 1, s.slot), Lab13.sample_row(w, 1, int(s.find.id))]))
		look.call()
		T.order(w, s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)})
		evs += S.run(w, 1)
		look.call()
		s.A.slot.left = 1
		evs += S.run(w, 10)
		look.call()
		T.order(w, s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 2)})
		evs += S.run(w, 5)
		look.call()
		texts.append(str(evs))
		var def: Dictionary = C6.KINDS[kind]
		for word in [kind, String(def.origin) if String(def.origin) != "unknown" else "nonhuman", String(def.name), String(def.finding), "ancient"]:
			for text in texts:
				check(not String(text).replace(String(def.look), "(what the eye sees)").to_lower().contains(word.to_lower()), "%s: '%s' is said nowhere" % [kind, word])
		check(evs.filter(func(e): return String(e.type).begins_with("Lab13") or String(e.type).begins_with("Find13")).all(func(e): return e.owners == [0]), "%s: alerts for the owner alone" % kind)
		check_eq([texts[1], texts[3]], [str([{}, [], {}]), str([{}, [], {}])], "%s: the other side reads nothing" % kind)


# ---------------------------------------------------------------- projects that help underground
func test_the_projects_help_underground_only() -> void:
	var s := geo_scene("hot_ground")
	var w: SimWorld = s.w
	s.find.state = "open"
	check_eq([Lab13.heat(w, s.b), Lab13.survey_ticks(w, 0)], [C6.HEAT_OUTPUT, C6.SURVEY_TICKS], "before")
	var rows := Lab13.project_list(w, 0, s.slot).filter(func(r): return String(r.id).begins_with("s6_"))
	check_eq(rows.size(), 4, "four projects")
	for r in rows:
		check(String(r.order).begins_with("Not enough quartz in ") or String(r.order).begins_with("Not enough unclassified material in "), "%s asks for the new material: %s" % [r.id, r.order])
	w.sys_state.lab13.done[0] = ["s6_heat_wells", "s6_ground_sensors", "s6_long_tests"]
	check_eq([Lab13.heat(w, s.b), Lab13.survey_ticks(w, 0)], [C6.HEAT_OUTPUT * 3 / 2, C6.SURVEY_TICKS / 2], "half as much heat again, surveys in half the time")
	check_eq([Lab13.effect(w, 1, "heat_more"), Lab13.survey_ticks(w, 1)], [0, C6.SURVEY_TICKS], "for this side alone")
	check_eq(Power13.sources(w, s.b).filter(func(r): return r.id == "heat").map(func(r): return int(r.output)), [C6.HEAT_OUTPUT * 3 / 2], "the grid gets it")
	check_eq(Lab13._points(w, 0, {"filled": 6, "crew": 6}), 1250, "and labs a quarter faster")
	do_cmd(w, 0, S.cmd(s.b, "find13_survey", {"floor_id": int(s.b.understrike_floors[2].id)}))
	var survey: Dictionary = w.sys_state.finds13.surveys.values()[0]
	check(int(survey.left) <= C6.SURVEY_TICKS / 2, "a survey starts with the shorter time")


func test_a_finished_project_is_kept_apart_from_the_research_table() -> void:
	var s := geo_scene("")
	var w: SimWorld = s.w
	var p: Dictionary = C6.projects().s6_heat_wells
	Lab13._set_slot(T.lab(w, s.b), s.slot, {"project": "s6_heat_wells", "branch": "geology", "left": 1, "total": 100, "paid": C6.whole(p.cost), "pause": "", "find_id": -1})
	var evs := S.run(w, 10)
	check_eq(w.sys_state.lab13.done, {0: ["s6_heat_wells"]}, "done, once")
	check(not (w.factions[0].research.done as Array).has("s6_heat_wells") and S.of_type(evs, "ResearchCompleted").is_empty(), "not in the table's list")
	check_eq(S.of_type(evs, "Lab13ProjectDone").map(func(e): return e.name), ["Quartz-lined heat wells"], "and said")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": "s6_heat_wells"}), "Quartz-lined heat wells is already researched.", "not again")


# ---------------------------------------------------------------- losing the lab, saves
func test_add_ons_wait_dark_for_a_new_main_lab() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	s.floor.erase("room")
	var evs := S.run(w, 10)
	check_eq(S.of_type(evs, "Lab13Lost").map(func(e): return [e.slot, e.owners]), [[s.slot, [0]]], "the work is lost")
	var L := T.lab(w, s.b)
	check_eq([bool(L.ready), L.addons.size(), String(s.find.sample[0]), Lab13.page(w, 0, int(s.b.id)).state], [false, 1, "", "dark"], "the add-on stands dark, the sample is gone")
	check_eq(Lab13.strip(w, 0, int(s.floor.id)).bays[0].look, "shutdown", "and is drawn so")
	check(not People13.jobs_for(s.b).has("geologist"), "nobody works there")
	_say(w, S.cmd(s.b, "lab13_build", {"floor_id": int(s.b.understrike_floors[2].id)}), "The add-on labs stand on B2: build the main lab there.", "not on another floor")
	T.build_now(w, s.b, s.floor)
	check_eq([bool(L.ready), T.lab(w, s.b).addons.size(), T.crew(w, s.b, "geologist")], [true, 1, 6], "a new main lab wakes it")


func test_a_captured_add_on_works_for_the_new_owner_alone() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	s.b.owner = 1
	w.step()
	check_eq([s.A.slot, String(s.find.sample[0]), int(s.find.identity[0])], [{}, "", 0], "the old side's test and sample are lost, it learned nothing")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1), "issuer": 1}), "Nothing is known there.", "the new side has not seen the find")
	check_eq(Lab13.sample_rows(w, 1, int(s.b.id)), [], "and is told of none")


func test_a_save_in_the_middle_of_two_projects_runs_on_the_same() -> void:
	var s := geo_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": exam(s.find, 1)}))
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "integrated_manufacturing"}))
	S.run(w, 333)
	var copy := S.reloaded(w)
	check_eq(copy.state_hash(), w.state_hash(), "the save holds the same world")
	for one in [w, copy]:
		S.run(one, 2000)
	check_eq(copy.state_hash(), w.state_hash(), "and 2000 ticks later the worlds are the same")
	check_eq([int(s.find.identity[0]), (w.factions[0].research.done as Array).count("integrated_manufacturing")], [1, 1], "both are done, once")
	check_eq(Stock13.check(w), [] as Array[String], "the books hold")


func test_a_save_in_the_add_on_dig_runs_on_the_same() -> void:
	var s := T.lab_scene()
	do_cmd(s.w, 0, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}))
	S.run(s.w, 137)
	var copy := S.reloaded(s.w)
	for one in [s.w, copy]:
		S.run(one, 2000)
	check_eq(copy.state_hash(), s.w.state_hash(), "equal")
	check_eq(String(T.lab(s.w, s.b).addons[0].phase), "done", "and it is built")
