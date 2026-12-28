extends "res://tests/test_base.gd"
## G13 slice 6 RES-01: the main lab floor: build, give up, clear, crew, power, projects beside the surface, loss, capture, saves, tick cost.
## Add-ons and samples: test_lab_addon13.gd; packages, tiers and sending: test_lab_pkg13.gd. Both use the static helpers here.

const S = preload("res://tests/test_finds13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Progression = preload("res://sim/systems/progression.gd")
const PData = preload("res://sim/systems/progression_data.gd")
const Xeno = preload("res://sim/xeno12.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const LAB_COST := {"credits": 1600, "ore": 300, "timber": 400}


# ---------------------------------------------------------------- helpers (static: the other lab tests use them too)
static func order(w: SimWorld, b: Dictionary, type: String, fields := {}) -> Dictionary:
	return w.submit(S.cmd(b, type, fields))


## {w, b, floor}: S.scene with a finished main lab on B2 and enough adults for every post.
static func lab_scene(extra := {}, floors := 3) -> Dictionary:
	var s := S.scene(extra, floors)
	s.floor = s.b.understrike_floors[1]
	people(s.w, s.b, 60)
	build_now(s.w, s.b, s.floor)
	return s


static func people(w: SimWorld, b: Dictionary, n: int) -> void:
	Xeno.place_arrive(w.sys_state.people13[int(b.id)], "adult", "idle", n)


## Every tick-by-tick wait is left out: "Instant build" while it is built.
static func build_now(w: SimWorld, b: Dictionary, floor: Dictionary) -> void:
	w.cfg.instant_build = true
	order(w, b, "lab13_build", {"floor_id": int(floor.id)})
	S.run(w, 13)
	w.cfg.erase("instant_build")


static func lab(w: SimWorld, b: Dictionary) -> Dictionary:
	return w.sys_state.lab13.labs.get(int(b.id), {})


static func crew(w: SimWorld, b: Dictionary, job: String) -> int:
	return (w.sys_state.people13[int(b.id)].cohorts.get("adult:" + job, []) as Array).size()


## Exactly n people at the posts of this job from now on (the next population step may change it).
static func crew_of(w: SimWorld, b: Dictionary, job: String, n: int) -> void:
	var cohorts: Dictionary = w.sys_state.people13[int(b.id)].cohorts
	var all: Array = cohorts.get("adult:" + job, []) + cohorts.get("adult:idle", [])
	cohorts["adult:" + job] = all.slice(0, n)
	cohorts["adult:idle"] = all.slice(n)


static func surface_lab(w: SimWorld) -> Dictionary:
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var plant := Content.role("human_a", "power")   # as large, and nothing has to stand first
	for ring in [6, 8, 10, 12, 14, 16]:
		for cell in S.Construction.ring_cells(hq.cell, int(hq.size), ring):
			if S.Construction.placement_error(w, 0, plant, cell).is_empty():
				return w.entities[w.spawn_building("research_station", 0, cell, true)]
	return {}


## The main lab in the tick-by-tick way as far as `ticks`.
static func digging(w: SimWorld, b: Dictionary, floor: Dictionary, ticks: int) -> Array:
	order(w, b, "lab13_build", {"floor_id": int(floor.id)})
	return S.run(w, ticks)


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


# ---------------------------------------------------------------- tables
func test_the_hall_blocks_are_the_ones_of_the_picture() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_floor_lab/manifest.json"))
	var art: Array = (m.blocked as Array).map(func(c): return Vector2i(int(c[0]), int(c[1])))
	art.sort_custom(func(p, q): return p.y < q.y or (p.y == q.y and p.x < q.x))
	check_eq(FloorTypes13.blocked_cells("lab"), art, "HALL_BLOCKS and the manifest agree")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/g13/lab/layout_lab_v1_1.json"))
	for item in FloorTypes13.TYPES.lab.hall_items:
		var found: Array = (layout["items"] as Array).filter(func(i): return is_equal_approx(float(i.x[0]) / 4.0, item.rect[0]) and is_equal_approx(float(i.y[0]) / 4.0, item.rect[1]) \
			and is_equal_approx(float(i.x[1] - i.x[0]) / 4.0, item.rect[2]) and is_equal_approx(float(i.y[1] - i.y[0]) / 4.0, item.rect[3]))
		check_eq(found.size(), 1, "%s stands in the approved layout" % item.name)
	check_eq(FloorTypes13.table_errors(FloorTypes13.TYPES), [], "no mistake in the table")


func test_every_table_row_is_whole() -> void:
	for type in C6.ADDONS:
		check(C6.POSTS.has(type) and C6.LOADS.has(type) and C6.LABELS.has(type), "%s has posts, a load and a name" % type)
		for part in ["first", "next"]:
			check_eq(int(C6.ADDONS[type][part].timber), int(C6.ADDONS[type][part].credits) / 4, "%s %s: a quarter of the credits in timber" % [type, part])
	check_eq(int(C6.LOADS.lab[1]), int(FloorTypes13.TYPES.lab.power), "one number for the lab's power")
	for id in C6.projects():
		var p: Dictionary = C6.projects()[id]
		check(C6.ADDONS.has(p.branch) and int(p.value) > 0 and PData.project(id).is_empty(), "%s: branch, effect, an id of its own" % id)
		check(p.effect in ["survey_faster", "heat_more", "refine_faster", "labs_faster"], "%s: an effect the sim reads" % id)
	check_eq(C6.packages().size(), 4, "four packages")
	check_eq([C6.packages().purge, C6.lab_tiers()[1]], [{"cost": {"credits": 300, "ore": 80}, "ticks": 600}, {"cost": {"credits": 2500, "ore": 700}, "ticks": 1800}],
		"the surface facility's own numbers")


# ---------------------------------------------------------------- building
func test_the_lab_is_dug_fitted_out_and_opened() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var floor: Dictionary = s.b.understrike_floors[1]
	people(w, s.b, 40)
	var before := S.money(w)
	var evs := digging(w, s.b, floor, 1)
	check_eq(S.of_type(evs, "Network13UpgradeStarted").size(), 1, "started")
	var after := S.money(w)
	check_eq([before.ore - after.ore, before.timber - after.timber], [300, 400], "paid once")
	check_eq([String(floor.room.type), floor.room.has("full13"), String(floor.room.up13.phase)], ["lab", false, "dig"], "the dig runs")
	for t in [1, 700]:
		S.run(w, t)
		check(not People13.jobs_for(s.b).has("researcher"), "nobody is asked for during the dig")
		check(Power13.consumers(s.b).filter(func(c): return c.type == "lab").is_empty(), "nor does it draw power")
		check_eq(Lab13.page(w, 0, int(s.b.id)).state, "dig", "and the page says so")
	S.run(w, 700)
	check_eq(String(floor.room.up13.phase), "fit", "two thirds dig, then the fit-out")
	check(not People13.jobs_for(s.b).has("researcher") and Power13.consumers(s.b).filter(func(c): return c.type == "lab").is_empty(), "still no crew, no load")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}), "Build the main lab first.", "nor any research")
	evs = S.run(w, 650)
	check_eq(S.of_type(evs, "Lab13Built").size(), 1, "finished, said once")
	check_eq([String(floor.room.full13), floor.room.has("up13")], ["lab", false], "a full floor")
	check_eq(int(People13.jobs_for(s.b).get("researcher", 0)), 12, "twelve posts, not thirty-six")
	check_eq(crew(w, s.b, "researcher"), 12, "filled at once, not at the next population step")
	check_eq(Power13.consumers(s.b).filter(func(c): return c.type == "lab").map(func(c): return int(c.load)), [60], "sixty units of power")
	check_eq(U.room_def("lab").name, "Main Lab", "it has a name")
	check_eq(Floor11.vehicle_capacity(floor), 0, "and no parking")


func test_build_refusals_in_order() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var floor: Dictionary = b.understrike_floors[1]
	var c := S.cmd(b, "lab13_build", {"floor_id": int(floor.id)})
	w.factions[0].credits = 0
	_say(w, c, "Need 1600 more credits.", "cost last")
	var stair := {"id": 9001, "kind": "corridor", "template": "", "state": "done", "cells": [Vector2i(9, -2)], "doors": []}
	floor.works = [stair]
	_say(w, c, "The corridor stands where the new rooms go: fill it in first (half its price back).", "the back rooms")
	stair.state = "digging"
	_say(w, c, "Let crews finish digging on this floor first.", "unfinished digging")
	floor.net13_reserved = {77: 1}
	if Floor11.reserved_bays(floor) > 0:
		_say(w, c, "Move the vehicles off this floor first: a lab floor has no parking.", "a held bay")
	floor.erase("net13_reserved")
	U.park_practice_vehicle(w, b, floor, "ifv")
	_say(w, c, "Move the vehicles off this floor first: a lab floor has no parking.", "a parked vehicle")
	w.sys_state.power13[int(b.id)].on = false
	_say(w, c, "Restore bunker power.", "power")
	for part in [["raid", {"owner": 1, "strength": 2, "pressure": 0}], ["occupied_by", 1], ["repair_ticks", 40]]:
		floor[part[0]] = part[1]
		_say(w, c, "Secure this sector first: it is raided, held or damaged.", part[0])
		floor.erase(part[0])
	b.understrike_floors[2].room = {"id": 9002, "type": "lab", "remaining_ticks": 0, "full13": "lab"}
	_say(w, c, "This bunker already has a main lab.", "one per bunker")
	b.understrike_floors[2].erase("room")
	floor.room = {"id": 9003, "type": "storage", "remaining_ticks": 0}
	_say(w, c, "The main lab needs a whole floor: this one already has a room.", "an empty floor")
	w.factions[0].stage = 7
	_say(w, c, "Reach Stage 8 first.", "the stage")
	_say(w, S.cmd(b, "lab13_build", {"floor_id": 424242}), "Select an excavated floor.", "no floor")
	_say(w, S.cmd(b, "lab13_build"), "Select an excavated floor.", "none named")


func test_a_launch_tube_and_the_lab_refuse_each_other() -> void:
	var s := S.scene()
	var tube := FloorTypes13.new_shaft("basilisk_ramp", 0, 2, [2])
	s.w.sys_state.network13.bunkers[int(s.b.id)].shafts = [tube]
	check(s.w.preview_command(S.cmd(s.b, "lab13_build", {"floor_id": int(s.b.understrike_floors[1].id)})).contains("would cut the"), "the ramp runs through the hot lab")


func test_giving_up_leaves_an_empty_floor_and_never_makes_money() -> void:
	for ticks in [1, 600, 1300]:
		var s := S.scene()
		var w: SimWorld = s.w
		var floor: Dictionary = s.b.understrike_floors[1]
		order(w, s.b, "lab13_build", {"floor_id": int(floor.id)})
		w.step()
		var paid := S.money(w)
		S.run(w, ticks - 1)
		var left := int(floor.room.up13.ticks)
		var evs: Array = []
		order(w, s.b, "network13_cancel_upgrade", {"floor_id": int(floor.id)})
		evs = S.run(w, 1)
		check(not floor.has("room"), "after %d ticks: no small lab is left" % ticks)
		_say(w, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}), "Build the main lab first.", "and no lab to order from")
		var gone := S.of_type(evs, "Network13UpgradeCancelled")
		check_eq(gone.size(), 1, "said once")
		var back: Dictionary = gone[0].refund
		check(int(back.ore) <= 300 * left / 1333 and int(back.ore) >= 300 * (left - 2) / 1333, "the undug share: %s" % str(back))
		check_eq(S.money(w).ore - paid.ore, int(back.ore), "is what comes back")
		_say(w, S.cmd(s.b, "lab13_build", {"floor_id": int(floor.id)}), "", "and it can be ordered again")
		S.run(w, C6.LAB_STEP)
		check(lab(w, s.b).is_empty(), "nor is a record left")


func test_no_cancel_in_the_fit_out() -> void:
	var s := S.scene()
	digging(s.w, s.b, s.b.understrike_floors[1], 1340)
	_say(s.w, S.cmd(s.b, "network13_cancel_upgrade", {"floor_id": int(s.b.understrike_floors[1].id)}), "The fit-out has started: it cannot be cancelled now.", "as every full floor")


func test_a_refused_payment_leaves_the_floor_alone() -> void:
	var s := S.scene()
	var floor: Dictionary = s.b.understrike_floors[1]
	order(s.w, s.b, "lab13_build", {"floor_id": int(floor.id)})
	s.w.factions[0].credits = 0   # spent by something else in the same tick
	s.w.step()
	check(not floor.has("room") and lab(s.w, s.b).is_empty(), "no unpaid lab")


func test_clearing_pays_half_and_waits_for_the_work_to_end() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	var c := S.cmd(s.b, "network13_clear_module", {"floor_id": int(s.floor.id)})
	_say(w, c, "", "an idle lab can go")
	var L := lab(w, s.b)
	L.addons = [{"id": 5, "type": "geology"}]
	_say(w, c, "An add-on lab hangs on this floor: the main lab stays.", "an add-on")
	L.addons = []
	L.slot = {"project": "combined_arms"}
	_say(w, c, "Stop the research here first.", "a project")
	L.slot = {}
	L.pkg = [{"kind": "purge"}]
	_say(w, c, "Send the counter-nanite packages up first.", "a package being made")
	L.pkg = []
	L.stock = {"purge": 1}
	_say(w, c, "Send the counter-nanite packages up first.", "a package in store")
	L.stock = {}
	w.sys_state.lab13.sends[7] = {"from": int(s.b.id)}
	_say(w, c, "Send the counter-nanite packages up first.", "a package on its way, it may come back")
	w.sys_state.lab13.sends.clear()
	w.sys_state.lab13.tier_job[0] = {"bunker": int(s.b.id)}
	_say(w, c, "A lab upgrade is running here.", "a tier")
	w.sys_state.lab13.tier_job.clear()
	var find := S.put(w, s.b, s.b.understrike_floors[0], "ore_body")
	Finds13._know(w, 0, find)
	find.sample[0] = "stored"
	L.samples = [int(find.id)]
	var before := S.money(w)
	do_cmd(w, 0, c)
	w.step()
	check_eq([S.money(w).ore - before.ore, S.money(w).timber - before.timber], [150, 200], "half the price")
	check(not s.floor.has("room") and lab(w, s.b).is_empty(), "the floor is empty")
	check_eq(String(find.sample[0]), "stored", "the sample stays in the bunker")
	build_now(w, s.b, s.floor)
	check_eq(lab(w, s.b).samples, [int(find.id)], "and a new lab takes it in")


# ---------------------------------------------------------------- the way to the tunnel
func test_the_tunnel_mouth_can_be_reached_on_foot() -> void:
	var s := lab_scene()
	for to in [Vector2(19.5, 8.5), Vector2(14.5, 8.5), Vector2(9.5, 8.5)]:
		check(not Floor11.find_path(s.floor, Floor11.STAIR_LANDING if "STAIR_LANDING" in Floor11 else Vector2(3.5, 10.5), to, false).is_empty(), "a way to %s" % str(to))


# ---------------------------------------------------------------- research
func test_three_projects_run_at_once_and_none_in_two_places() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	if not check(not surface_lab(w).is_empty(), "a surface research building"):
		return
	do_cmd(w, 0, {"type": "research", "project": "combined_arms"})
	w.step()
	_say(w, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}), "Combined Arms is already being researched.", "what the surface does")
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "integrated_manufacturing"}))
	w.step()
	check_eq(String(w.factions[0].research.active), "combined_arms", "the surface project goes on")
	do_cmd(w, 0, {"type": "research", "cancel": true})
	w.step()
	_say(w, {"type": "research", "issuer": 0, "project": "integrated_manufacturing"}, "Integrated Manufacturing is already being researched in a bunker lab.", "and the other way round")
	check_eq(String(lab(w, s.b).slot.project), "integrated_manufacturing", "the surface cancel leaves the bunker project alone")
	var evs := S.run(w, 900)
	check_eq((w.factions[0].research.done as Array).count("integrated_manufacturing"), 1, "done once")
	check_eq(S.of_type(evs, "ResearchCompleted").filter(func(e): return e.project == "integrated_manufacturing").size(), 1, "with today's event")
	check_eq(S.of_type(evs, "Lab13ProjectDone").size(), 1, "and the lab's own")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "integrated_manufacturing"}), "Integrated Manufacturing is already researched.", "not a second time")
	check_eq(Lab13.running(w, 0, "integrated_manufacturing"), false, "the slot is free")


func test_research_takes_its_time_by_the_posts_filled() -> void:
	for n in [12, 6, 1]:
		var s := lab_scene()
		var w: SimWorld = s.w
		do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
		crew_of(w, s.b, "researcher", n)
		w.step()
		var a := int(lab(w, s.b).slot.left)
		S.run(w, C6.LAB_STEP)
		check_eq(a - int(lab(w, s.b).slot.left), 1000 * n / 12, "%d of 12 posts" % n)
		check_eq(int(lab(w, s.b).slot.total), 45 * 20 * 100, "45 s at full crew")
	var s := lab_scene()
	do_cmd(s.w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	crew_of(s.w, s.b, "researcher", 0)
	var left := int(lab(s.w, s.b).slot.left)
	var evs := S.run(s.w, 30)
	check_eq(int(lab(s.w, s.b).slot.left), left, "nobody there: nothing happens")
	check_eq([S.of_type(evs, "Lab13Paused").size(), String(lab(s.w, s.b).slot.pause)], [1, Lab13.NO_CREW], "and it is said once")


func test_the_main_lab_pauses_and_goes_on() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	do_cmd(w, 0, S.cmd(b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	S.run(w, 13)
	var cases := [["raid", func(): s.floor.raid = {"owner": 1, "strength": 2, "pressure": 0, "opens_at": w.tick + 1000}, func(): s.floor.erase("raid"), "Raiders are on this floor."],
		["held", func(): s.floor.occupied_by = 1, func(): s.floor.erase("occupied_by"), "Raiders are on this floor."],
		["damaged", func(): s.floor.repair_ticks = 4000, func(): s.floor.erase("repair_ticks"), "Crews are repairing this floor."],
		["off", func(): s.floor.room.off13 = true, func(): s.floor.room.erase("off13"), "The main lab is off."],
		["cut", func(): s.floor.room.cut13 = true, func(): s.floor.room.erase("cut13"), "No power for the main lab."],
		["dark", func(): w.sys_state.power13[int(b.id)].on = false, func(): w.sys_state.power13[int(b.id)].on = true, "No power for the main lab."]]
	for case in cases:
		while w.tick % 20 != 2:
			w.step()   # the grid steps on tick 20
		var left := int(lab(w, b).slot.left)
		case[1].call()
		var evs := S.run(w, C6.LAB_STEP)
		check_eq([int(lab(w, b).slot.left), String(lab(w, b).slot.pause)], [left, case[3]], "%s: it stands still" % case[0])
		check_eq(S.of_type(evs, "Lab13Paused").size(), 1, "%s: said once" % case[0])
		check_eq(Lab13.page(w, 0, int(b.id)).reason, case[3], "%s: the page gives the reason" % case[0])
		case[2].call()
		S.run(w, C6.LAB_STEP)
		check(int(lab(w, b).slot.left) < left and String(lab(w, b).slot.pause) == "", "%s: it goes on with what was done" % case[0])


func test_research_refusals_in_order() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var ask := func(slot: String, project: String) -> String:
		return w.preview_command(S.cmd(b, "lab13_research", {"slot": slot, "project": project}))
	w.factions[0].credits = 100
	check_eq(ask.call("main", "combined_arms"), "Need 700 more credits.", "cost last")
	w.factions[0].credits = 50000
	check_eq(ask.call("nowhere", "combined_arms"), "Select a lab.", "no such slot")
	check_eq(ask.call("", "combined_arms"), "Select a lab.", "no slot")
	check_eq(ask.call("main", "warp_drive"), "Unknown research project 'warp_drive'.", "no such project")
	check_eq(ask.call("main", "_meta"), "Unknown research project '_meta'.", "nor a note of the file")
	check_eq(ask.call("main", "s6_heat_wells"), "Quartz-lined heat wells is not in this lab's branch.", "another lab's")
	var other: Array = PData.project_ids().filter(func(p): return not (PData.project(p).get("factions", []) as Array).is_empty() and not (PData.project(p).factions as Array).has("human_a"))
	if not other.is_empty():
		check(String(ask.call("main", other[0])).ends_with("is not available to your faction."), "another side's")
	check(String(ask.call("main", "g7_counter_nanite")).begins_with("Requires research:"), "the chain of the table")
	w.factions[0].stage = 7
	check_eq(ask.call("main", "digital_networks"), "Requires Stage 8", "the stage of the table")
	w.factions[0].stage = 10
	do_cmd(w, 0, S.cmd(b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	w.step()
	check_eq(ask.call("main", "integrated_manufacturing"), "This lab is busy with Combined Arms.", "one at a time")
	s.floor.occupied_by = 1
	check_eq(ask.call("main", "integrated_manufacturing"), "Secure this sector first.", "not in a held lab")
	s.floor.erase("occupied_by")
	var rows := Lab13.project_list(w, 0, "main")
	check(rows.size() > 10 and rows.all(func(r): return r.order == w.preview_command(S.cmd(b, "lab13_research", {"slot": "main", "project": r.id}))), "the list says the same")


func test_giving_a_project_up_pays_everything_back() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	_say(w, S.cmd(s.b, "lab13_cancel", {"slot": "main"}), "Nothing is being researched here.", "nothing to stop")
	w.factions[0].research.done.append_array(["combined_arms", "integrated_manufacturing"])
	var ore := int(w.factions[0].stock.ore)
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "digital_networks"}))
	S.run(w, 40)
	check_eq(ore - int(w.factions[0].stock.ore), 200, "paid")
	do_cmd(w, 0, S.cmd(s.b, "lab13_cancel", {"slot": "main"}))
	w.step()
	check_eq(int(w.factions[0].stock.ore), ore, "all of it back")
	check_eq(lab(w, s.b).slot, {}, "the slot is free")
	check_eq(Stock13.check(w), [] as Array[String], "the books hold")


# ---------------------------------------------------------------- the switch, the day
func test_the_switch_frees_the_crew_and_the_power() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	_say(w, S.cmd(s.b, "lab13_switch", {"slot": "main", "on": true}), "This lab is already on.", "on")
	_say(w, S.cmd(s.b, "lab13_switch", {"slot": "main"}), "This order is not valid.", "neither on nor off")
	_say(w, S.cmd(s.b, "lab13_switch", {"slot": "x", "on": false}), "Select a lab.", "which one")
	do_cmd(w, 0, S.cmd(s.b, "lab13_switch", {"slot": "main", "on": false}))
	S.run(w, C6.LAB_STEP)
	check_eq([bool(s.floor.room.off13), crew(w, s.b, "researcher")], [true, 0], "off: nobody works there")
	check(Power13.consumers(s.b).filter(func(c): return c.type == "lab").is_empty(), "and nothing is drawn")
	_say(w, S.cmd(s.b, "lab13_switch", {"slot": "main", "on": false}), "This lab is already off.", "off")
	do_cmd(w, 0, S.cmd(s.b, "lab13_switch", {"slot": "main", "on": true}))
	S.run(w, C6.LAB_STEP)
	check_eq(crew(w, s.b, "researcher"), 12, "on: they are back at once, not at the next population step")


func test_the_day_shows_the_crew_on_the_lab_floor() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	var rec: Dictionary = w.sys_state.people13[int(s.b.id)]
	var at := Day13.work_floors(w, s.b, rec, Life13.modules(w, s.b, rec))
	check_eq(at.values().count(int(s.floor.id)), 12, "twelve go to work there")
	s.floor.room.off13 = true
	check_eq(Day13.work_floors(w, s.b, rec, Life13.modules(w, s.b, rec)).values().count(int(s.floor.id)), 0, "nobody to a lab that is off")


# ---------------------------------------------------------------- losing it
func test_a_captured_lab_stops_and_the_old_side_loses_the_work() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	w.step()
	var find := S.put(w, s.b, s.b.understrike_floors[0], "ore_body")
	Finds13._know(w, 0, find)
	find.sample[0] = "stored"
	lab(w, s.b).samples = [int(find.id)]
	s.b.owner = 1
	_say(w, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "integrated_manufacturing", "issuer": 1}), "Build the main lab first.", "not before the change is noticed")
	w.step()
	var lost := S.of_type(w.events, "Lab13Lost")
	check_eq([lost.size(), lost[0].owners if not lost.is_empty() else [], lab(w, s.b).slot, int(lab(w, s.b).owner)], [1, [0], {}, 1], "the work is lost, the old side is told")
	check_eq(String(find.sample[0]), "", "its sample is gone and can be taken again")
	check_eq(Lab13.page(w, 0, int(s.b.id)), {}, "nothing to see for the old side")
	check(not (w.factions[0].research.done as Array).has("combined_arms"), "and nothing done")
	_say(w, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms", "issuer": 1}), "", "another Modern Human side may use it")


## FCT-05: a finished lab in the hands of another side, with every cheat of the editor on, takes no order, does nothing and shows nothing.
func test_other_sides_get_nothing_from_a_lab_not_even_in_the_editor() -> void:
	for other in ["human_b", "machine"]:
		var s := lab_scene()
		var w: SimWorld = s.w
		w.factions[1].faction_def = other
		w.factions[1].unlimited = true
		w.factions[1].stage = 10
		w.factions[1].research.done.append(C6.LAB_RESEARCH)
		do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
		s.b.owner = 1
		w.cfg.instant_build = true
		S.run(w, 25)
		for type in Lab13.COMMANDS:
			_say(w, S.cmd(s.b, type, {"issuer": 1, "floor_id": int(s.b.understrike_floors[2].id), "addon_type": "geology", "slot": "main", "project": "combined_arms", "kind": "purge",
				"count": 1, "on": false}), "Only Modern Human bunkers can do this.", "%s by %s" % [type, other])
		check_eq([lab(w, s.b).slot, Lab13.page(w, 1, int(s.b.id)), Lab13.project_list(w, 1, "main"), Lab13.strip(w, 1, int(s.floor.id))], [{}, {}, [], {}], "%s: nothing runs, nothing is shown" % other)
		check(not (w.factions[1].research.done as Array).has("combined_arms"), "%s learned nothing" % other)
		lab(w, s.b).slot = {"project": "combined_arms", "branch": "main", "left": 1, "total": 1, "paid": {}, "pause": "", "find_id": -1}
		S.run(w, 25)
		check_eq(int(lab(w, s.b).slot.get("left", 0)), 1, "%s: not even work put there by hand goes on" % other)


func test_a_lab_that_is_wrecked_or_destroyed_leaves_nothing() -> void:
	for how in ["room", "entrance"]:
		var s := lab_scene()
		var w: SimWorld = s.w
		do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
		w.step()
		if how == "room":
			s.floor.erase("room")   # what DEF-03 does
		else:
			while (w.tick + 1 + int(s.b.id)) % C6.LAB_STEP == 0:
				w.step()
			w.destroy(int(s.b.id), "test", 1)
			w.step()
			check(w.sys_state.lab13.labs.is_empty(), "entrance: at once, not at the lab's next step")
		var evs := S.run(w, C6.LAB_STEP)
		check(w.sys_state.lab13.labs.is_empty(), "%s: the record is gone" % how)
		check_eq(Lab13.running(w, 0, "combined_arms"), false, "%s: nothing runs" % how)
		if how == "room":
			check_eq(S.of_type(evs, "Lab13Lost").size(), 1, "and it is said")


# ---------------------------------------------------------------- rule off, reading, saves, cost
func test_off_there_is_no_key_and_no_lab() -> void:
	var c := SimWorld.default_config()
	c.merge({"network13": true, "civil13": true}, true)
	var w := SimWorld.new_match(c)
	var b := S.bunker(w, 0, 2)
	S.run(w, 25)
	check(not w.sys_state.has("lab13"), "no state")
	check_eq(w.preview_command(S.cmd(b, "lab13_build", {"floor_id": int(b.understrike_floors[0].id)})), "Finds in the rock are not on in this match.", "no order")
	check_eq([Lab13.page(w, 0, int(b.id)), Lab13.strip(w, 0, 1), Lab13.project_list(w, 0, "main"), Lab13.running(w, 0, "x"), Lab13.heat(w, b)], [{}, {}, [], false, 0], "empty answers")


func test_reading_changes_nothing_and_other_sides_read_nothing() -> void:
	var s := lab_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
	w.step()
	var h := w.state_hash()
	for fid in [0, 1]:
		var got := [Lab13.page(w, fid, int(s.b.id)), Lab13.project_list(w, fid, "main"), Lab13.strip(w, fid, int(s.floor.id)), Lab13.build_row(w, fid, int(s.b.id), int(s.floor.id)),
			Lab13.sample_rows(w, fid, int(s.b.id))]
		if fid == 1:
			check_eq(got, [{}, [], {}, {}, []], "another side gets nothing")
		else:
			check_eq([got[0].state, got[0].slots[0].project.name, got[0].posts, got[0].filled], ["run", "Combined Arms", 12, 12], "the page")
			check_eq(got[2].bays.map(func(r): return r.look), ["rock", "rock", "rock", "rock"], "a strip nobody has dug")
	check_eq(w.state_hash(), h, "equal hash")


func test_saves_in_the_dig_and_the_fit_out_run_on_the_same() -> void:
	for ticks in [500, 1500]:
		var s := S.scene()
		people(s.w, s.b, 30)
		digging(s.w, s.b, s.b.understrike_floors[1], ticks)
		var copy := S.reloaded(s.w)
		check_eq(copy.state_hash(), s.w.state_hash(), "the save holds the same world")
		for one in [s.w, copy]:
			S.run(one, 2000)
		check_eq(copy.state_hash(), s.w.state_hash(), "%d ticks in: equal 2000 ticks later" % ticks)
		check_eq(String(s.b.understrike_floors[1].room.get("full13", "")), "lab", "and the lab stands")


func test_tick_cost_with_ten_labs() -> void:
	var s := S.scene({}, 2)
	var w: SimWorld = s.w
	for i in 9:
		S.bunker(w, 0, 2)
	S.run(w, 25)
	S.clear(w)
	w.factions[0].credits = 200000
	var n := 0
	for id in Lab13._sorted(w.sys_state.network13.bunkers):
		var b: Dictionary = w.entities[id]
		people(w, b, 40)
		build_now(w, b, b.understrike_floors[1])
		if not lab(w, b).is_empty():
			var L := lab(w, b)
			L.addons.append({"id": 900000 + n, "type": "geology", "bay": 0, "phase": "done", "left": 0, "total": 1, "paid": {}, "slot": {}, "door": "open", "held_by": -1, "held_since": -1, "damage": 0, "off": false})
			L.slot = {"project": "combined_arms", "branch": "main", "left": 1 << 40, "total": 1 << 40, "paid": {}, "pause": "", "find_id": -1}
			L.addons[0].slot = {"project": "s6_heat_wells", "branch": "geology", "left": 1 << 40, "total": 1 << 40, "paid": {}, "pause": "", "find_id": -1}
			L.pkg = [{"kind": "purge", "left": 1 << 40, "total": 1 << 40, "paid": {}}]
			n += 1
	check(n >= 6, "%d labs at work" % n)
	S.run(w, 13)
	var best := 1 << 40
	for batch in 8:
		var t0 := Time.get_ticks_usec()
		for i in 100:
			w.tick += 1
			Lab13.tick(w)
		best = mini(best, Time.get_ticks_usec() - t0)
	print("    lab13 tick, %d labs: %.1f us on average" % [n, best / 100.0])
	check(best / 100.0 < 100.0, "under 0.1 ms a tick: %.1f us" % (best / 100.0))
