extends "res://tests/test_base.gd"
## G13 slice 6: a match saved in every state of the slice resumes to the same hash, now and 300 ticks on, with every book balanced;
## and a save without the keys of slice 6 loads and runs.

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const A = preload("res://tests/test_lab_addon13.gd")
const R = preload("res://tests/test_refine13.gd")
const E = preload("res://tests/test_extract13.gd")
const Y = preload("res://tests/test_spoil13.gd")
const D = preload("res://tests/test_raid_lab13.gd")
const P = preload("res://tests/test_play13s6.gd")
const K = preload("res://tests/test_lab_pkg13.gd")
const V = preload("res://tests/test_cave13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const KEYS := ["finds13", "lab13", "refine13", "refine13_books", "spoil13", "cave13"]


func _roundtrip(w: SimWorld, label: String, on := 300) -> void:
	var path := "user://save13s6-%s.sav" % label.validate_filename().replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))   # the match that ran on
	loaded.run_ticks(on)
	twin.run_ticks(on)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash %d ticks on" % [label, on])
	for one in [loaded, twin]:
		check_eq(Network13.count_check(one) + Stock13.check(one) + Spoil13.check(one), [], "%s: the books balance" % label)


## Runs until `done`; saves at every new state that `key` names. Every state in `want` must have been met.
func _through(w: SimWorld, what: String, key: Callable, want: Array, done: Callable, limit: int) -> void:
	var seen := {}
	for i in limit:
		var k := String(key.call())
		if k != "" and not seen.has(k):
			seen[k] = true
			_roundtrip(w, "%s %s" % [what, k])
		if done.call():
			break
		w.step()
	check(done.call(), "%s: came to its end" % what)
	for k in want:
		check(seen.has(k), "%s: saved while %s (%s)" % [what, k, seen.keys()])


func _ok(w: SimWorld, cmd: Dictionary) -> void:
	do_cmd(w, 0, cmd)
	check_eq(rejected_reason(w.events), "", "%s is taken" % cmd.type)


# ---------------------------------------------------------------- finds
func test_saves_while_a_find_is_looked_for_and_opened() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	T.people(w, s.b, 40)
	var floor := S.sound_floor(w, s.b)
	var find := S.put(w, s.b, floor, "quartz_vein")
	_ok(w, S.cmd(s.b, "find13_survey", {"floor_id": int(floor.id)}))
	_roundtrip(w, "survey runs")
	S.run(w, C6.SURVEY_TICKS)
	_ok(w, S.cmd(s.b, "find13_sample", {"find_id": int(find.id)}))
	_roundtrip(w, "sample is taken")
	S.run(w, C6.SAMPLE_TICKS)
	_roundtrip(w, "sample waits")
	_ok(w, S.cmd(s.b, "find13_open", {"find_id": int(find.id)}))
	_through(w, "find", func(): return String(find.state), ["digging", "open"], func(): return find.state == "open", 2500)


func test_saves_while_the_crew_waits_for_an_answer() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var floor := S.sound_floor(w, s.b)
	var find := S.put(w, s.b, floor, "cut_stone")
	_ok(w, S.cmd(s.b, "understrike_plan", {"floor_id": int(floor.id), "kind": "corridor", "cells": range(1, 7).map(func(y): return Vector2i(5, -y)), "from_hall": true}))
	S.run(w, 150)
	check(bool(Finds13.page(w, 0, int(s.b.id))[0].asks), "the crew asks")
	_roundtrip(w, "asked")
	_ok(w, S.cmd(s.b, "find13_decide", {"find_id": int(find.id), "dig": true}))
	S.run(w, 200)
	check(int(find.cut) > 0, "the crew cuts through")
	_roundtrip(w, "cut through")


func test_saves_in_every_machine_state() -> void:
	for material in ["quartz", "exotics"]:
		var s := E.site(material)
		var w: SimWorld = s.w
		var key := func():
			if not s.find.job.is_empty():
				return "cabin" if Floor11.in_cabin(s.b, int(s.unit.id)) else String(s.find.job.phase) + String(s.find.job.pause)
			return "home" if s.unit.has("uorder") else "idle"
		var from: Dictionary = E.machine(w, s.b, s.b.understrike_floors.filter(func(f): return f != s.floor and f != s.store)[0], String(C6.MACHINES[material]))
		s.unit = from   # from another floor, so that it rides the lift
		_ok(w, E.work(s, {"yes": true}))
		_through(w, material, key, ["cabin", "drive", "work"], func(): return E.at_work(s), 2500)
		S.run(w, 90)
		_roundtrip(w, material + " half a load")
		_ok(w, E.stop(s))
		_through(w, material + " stopped", key, ["idle"], func(): return key.call() == "idle", 2500)


# ---------------------------------------------------------------- spoil
func test_saves_in_every_truck_state() -> void:
	var s := Y.yard_scene()
	var w: SimWorld = s.w
	var unit := Y.truck(s, 1)
	Y.heap(s, 0)
	_ok(w, Y.haul(s, unit))
	var key := func(): return "cabin" if Floor11.in_cabin(s.b, int(unit.id)) else Y.phase(s, unit)
	_through(w, "truck", key, ["cabin", "drive", "load", "back", "dump"], func(): return int(s.rec.n) > 0 and Y.phase(s, unit) == "", 6000)
	_roundtrip(w, "truck idle")


func test_saves_while_a_chamber_is_filled() -> void:
	var s := Y.yard_scene()
	var w: SimWorld = s.w
	var floor := S.sound_floor(w, s.b)
	if not check(floor != s.yard, "a floor for the find"):
		return
	var find := E.opened(w, s.b, floor, "quartz_vein")
	var unit := Y.truck(s, 1)
	Y.heap(s, 0, 60)
	Y.heap(s, 2, 60)
	check(Y.until(s, func(): return int(s.rec.n) >= Spoil13._tiles(find) and Y.phase(s, unit) == "", 12000) >= 0, "enough lies in the Storage")
	_ok(w, Y.haul(s, unit, {"find_id": int(find.id)}))
	var seen := {}
	for i in 12000:
		var n := int(s.rec.fills.get(int(find.id), 0))
		if n > 0 and not seen.has(n):
			seen[n] = true
			_roundtrip(w, "fill %d" % n)
		if find.state == "filled":
			break
		w.step()
	check_eq([seen.size(), String(find.state)], [1, "filled"], "saved with one load of two in it, then filled")
	_roundtrip(w, "filled")


# ---------------------------------------------------------------- the lab
func test_saves_while_the_lab_and_its_addon_are_built() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	T.people(w, s.b, 60)
	var floor: Dictionary = s.b.understrike_floors[1]
	_ok(w, S.cmd(s.b, "lab13_build", {"floor_id": int(floor.id)}))
	S.run(w, 500)
	_roundtrip(w, "lab half built")
	S.run(w, 2200)
	if not check_eq(w.preview_command(S.cmd(s.b, "lab13_addon", {"addon_type": "geology"})), "", "the lab stands"):
		return
	_roundtrip(w, "lab built")
	_ok(w, S.cmd(s.b, "lab13_addon", {"addon_type": "geology"}))
	var L := T.lab(w, s.b)
	_through(w, "addon", func(): return String(L.addons[0].phase), ["done"], func(): return L.addons[0].phase == "done", 2500)


func test_saves_with_projects_and_packages_half_done() -> void:
	var s := A.geo_scene("quartz_vein")
	var w: SimWorld = s.w
	w.factions[0].research.done.append(C6.LAB_RESEARCH)
	K.facility(w)
	_ok(w, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": A.exam(s.find, 1)}))
	_ok(w, S.cmd(s.b, "lab13_research", {"slot": Lab13.MAIN, "project": D.main_project(w, s.b)}))
	S.run(w, 200)
	_roundtrip(w, "both labs at work")
	var kind: String = C6.packages().keys()[0]
	_ok(w, S.cmd(s.b, "lab13_package", {"kind": kind}))
	_ok(w, S.cmd(s.b, "lab13_package", {"kind": kind}))
	S.run(w, 100)
	_roundtrip(w, "package half made")
	var page := func(): return Lab13.page(w, 0, int(s.b.id)).packages.kinds.filter(func(k): return k.kind == kind)[0]
	check(E.until(w, func(): return int(page.call().stock) > 0, 3000) >= 0, "a package is made")
	_ok(w, S.cmd(s.b, "lab13_send", {"kind": kind, "count": 1}))
	S.run(w, 50)
	_roundtrip(w, "package on its way up")
	check(E.until(w, func(): return int(s.find.identity[0]) == 1, 3000) >= 0, "the first test ends")
	_roundtrip(w, "tentative")
	_ok(w, S.cmd(s.b, "lab13_switch", {"slot": s.slot, "on": false}))
	_roundtrip(w, "lab switched off")


func test_saves_while_raiders_hold_the_lab() -> void:
	var t := D.new()
	var s := t._busy_lab()
	failures.append_array(t.failures)
	var w: SimWorld = s.w
	D.raid(w, s.b, s.floor)
	_roundtrip(w, "raid at the door")
	var since: int = t._taken(w, s.b, s.floor)
	check(s.floor.has("lab_held13"), "held")
	_roundtrip(w, "held")
	D.to(w, since, D.HOLD + 20)
	check_eq(D.job(s.L, Lab13.MAIN), "", "the work of the main lab is lost")
	_roundtrip(w, "work lost")
	D.to(w, since, D.WRECK + 20)
	_roundtrip(w, "wrecked", 150)
	D.leave(s.floor)
	S.run(w, 2)
	_roundtrip(w, "freed")
	S.run(w, C6.RAID_FREE_TICKS + 5)
	check(not s.floor.has("lab_held13"), "the clock is gone")
	_roundtrip(w, "back")


# ---------------------------------------------------------------- refinery, caves, practice
func test_saves_in_every_refinery_state() -> void:
	var s := R.plant_scene()
	var w: SimWorld = s.w
	var plant := func(): return R.plant(s)
	R.support(w, "quartz_vein")
	R.support(w, "cut_stone")
	_roundtrip(w, "refinery without goods")
	R.Refine13.add_raw(w, s.b, "quartz", 16)
	check(R.until(s, func(): return int(plant.call().batch) > 0, 900) >= 0, "a batch runs")
	S.run(w, 40)
	_roundtrip(w, "quartz batch")
	_ok(w, R.new()._flip(s, {"on": false}))
	_roundtrip(w, "refinery off")
	_ok(w, R.new()._flip(s, {"on": true}))
	R.Refine13.add_raw(w, s.b, "exotics", 2)
	_ok(w, R.new()._flip(s, {"line": "cell"}))
	check(R.until(s, func(): return String(plant.call().line) == "cell" and int(plant.call().batch) > 0, 2500) >= 0, "a cask is opened")
	_roundtrip(w, "cask batch")


func test_saves_through_the_cave_seasons() -> void:
	var s := S.scene({}, 6)
	var w: SimWorld = s.w
	var find := V.cavern(w, s.b, s.b.understrike_floors[0])
	_roundtrip(w, "cave new")
	var next := int(w.sys_state.cave13.next)
	for season in 4:
		S.run(w, maxi(1, next - w.tick - 1))
		_roundtrip(w, "season %d, a tick before" % season)
		S.run(w, 2)
		check(int(w.sys_state.cave13.next) > next, "season %d has turned" % season)
		next = int(w.sys_state.cave13.next)
		_roundtrip(w, "season %d, a tick after" % season)
	check(V.pop(w, find) > 0.0, "the salamanders live")


func test_saves_through_the_practice() -> void:
	var w := P.match_of()
	var b: Dictionary = P.base(w)
	w.run_ticks(21)
	_roundtrip(w, "practice armed")
	var s6: Dictionary = w.sys_state.network13.practice.s6
	var find: Dictionary = P.find_of(w, b, "quartz_vein")
	Finds13._know(w, 0, find)
	Finds13.set_identity(w, 0, int(find.id), 2)
	var b1: Dictionary = b.understrike_floors[0]
	var lab := S.cmd(b, "lab13_build", {"floor_id": int(b1.id)})
	w.cfg.instant_build = true
	_ok(w, lab)
	w.run_ticks(13)
	w.cfg.erase("instant_build")
	_through(w, "practice", func(): return String(s6.raid), ["armed", "storm", "inside"], func(): return b1.has("occupied_by"), 4000)
	_roundtrip(w, "practice held")


# ---------------------------------------------------------------- older saves
func test_a_save_without_the_keys_of_the_slice_loads_and_runs() -> void:
	var w := make_world({"network13": true, "civil13": true})
	S.bunker(w, 0, 3)
	S.run(w, 25)
	for key in KEYS:
		check(not w.sys_state.has(key), "no %s without the rule" % key)
	_roundtrip(w, "before the slice")
	var dict: Dictionary = bytes_to_var(var_to_bytes(w.to_dict()))
	dict.cfg.finds13 = true
	var later := SimWorld.from_dict(dict)
	later.run_ticks(200)
	check_eq(Network13.count_check(later) + Stock13.check(later) + Spoil13.check(later), [], "the rule switched on later: the books balance")
	check_eq(SimWorld.from_dict(later.to_dict()).state_hash(), later.state_hash(), "and it saves")


func test_a_save_of_the_slice_that_lost_optional_keys_runs() -> void:
	var s := A.geo_scene("quartz_vein")
	var w: SimWorld = s.w
	for key in KEYS.slice(1):   # each part came with its own job
		var dict: Dictionary = bytes_to_var(var_to_bytes(w.to_dict()))
		dict.sys_state.erase(key)
		var old := SimWorld.from_dict(dict)
		old.run_ticks(200)
		check_eq(Network13.count_check(old) + Stock13.check(old), [], "without %s: the books balance" % key)
		check(old.sys_state.has(key), "%s starts empty" % key)
		check_eq(Spoil13.check(old), [], "without %s: the spoil adds up" % key)
	check_eq(S.reloaded(w).state_hash(), w.state_hash(), "a whole save is left as it is")


func test_the_g12_save_with_the_rule_added_gains_no_state() -> void:
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if check(w != null, "the G12 fixture loads"):
		for flag in ["network13", "civil13", "finds13"]:
			w.cfg[flag] = true
		w.run_ticks(100)
		for key in KEYS.filter(func(k): return k != "finds13"):
			check(not w.sys_state.has(key), "%s does not appear" % key)
