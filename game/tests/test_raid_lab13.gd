extends "res://tests/test_base.gd"
## G13 slice 6 DEF-03: raids on the main lab, its add-on labs, a refinery and an opened find: what a raid stops, what holding the floor costs and when,
## what comes back, sealed doors, secrecy, saves. And the works of a side that cannot use them stand still (planted fault "other sides refine").

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const A = preload("res://tests/test_lab_addon13.gd")
const R = preload("res://tests/test_refine13.gd")
const E = preload("res://tests/test_extract13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Raids = preload("res://sim/systems/raids13_s6.gd")
const Cave13 = preload("res://sim/systems/cave13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const HOLD := C6.RAID_HOLD_TICKS
const WRECK := C6.RAID_WRECK_TICKS
const PData = preload("res://sim/systems/progression_data.gd")


# ---------------------------------------------------------------- helpers
static func raid(w: SimWorld, b: Dictionary, floor: Dictionary) -> void:
	floor.raid = {"owner": 1, "strength": 8, "pressure": 15, "approach": b.cell, "opens_at": w.tick}


## Raiders take the floor as in a match: by the pressure of a raid nobody fights.
func _taken(w: SimWorld, b: Dictionary, floor: Dictionary) -> int:
	raid(w, b, floor)
	for i in 200:
		if floor.has("occupied_by"):
			return w.tick
		w.step()
	check(false, "the raiders never took the floor")
	return w.tick


static func leave(floor: Dictionary) -> void:
	for key in ["raid", "occupied_by", "occupation_strength", "assault_approach"]:
		floor.erase(key)
	floor.repair_ticks = 0


## Runs until `age` ticks after `since`; the events.
static func to(w: SimWorld, since: int, age: int) -> Array:
	return S.run(w, maxi(0, since + age - w.tick))


## A lab with a running main project and a running examination in its geology lab.
func _busy_lab() -> Dictionary:
	var s := A.geo_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": A.exam(s.find, 1)}))
	s.L = T.lab(w, s.b)
	s.main = main_project(w, s.b)
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": Lab13.MAIN, "project": s.main}))
	return s


## A project the main lab may start now.
static func main_project(w: SimWorld, b: Dictionary) -> String:
	for id in PData.project_ids():
		if w.preview_command(S.cmd(b, "lab13_research", {"slot": Lab13.MAIN, "project": id})) == "":
			return id
	return ""


static func job(L: Dictionary, slot: String) -> String:
	return String(Lab13._slot(L, slot).get("project", ""))


# ---------------------------------------------------------------- the lab
func test_taking_the_floor_starts_the_clock_and_a_raid_alone_costs_nothing() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	raid(w, s.b, s.floor)
	s.floor.raid.opens_at = w.tick + 100000
	var project := job(s.L, s.slot)
	check(project != "", "an examination runs")
	S.run(w, HOLD + 40)
	check(not s.floor.has("lab_held13"), "a raid at the door holds nothing")
	check_eq([job(s.L, s.slot), int(s.A.held_by)], [project, -1], "work paused, not lost")
	leave(s.floor)
	raid(w, s.b, s.floor)
	for i in 40:   # the exchanges themselves, no tick between: nobody but Understrike11 can start the clock
		if not s.floor.has("occupied_by"):
			U._resolve_sector(w, s.b, s.floor)
	check_eq(s.floor.get("lab_held13", {}), {"by": 1, "since": w.tick, "main": false}, "held from the moment it fell")
	var page := Raids.page(w, 0, int(s.b.id))
	if check_eq(page.size(), 1, "the owner sees the clock"):
		check_eq([int(page[0].loss), int(page[0].wreck)], [30, 120], "half a minute, two minutes")
		check(String(page[0].text).begins_with("Raiders hold B2. Its unfinished work is lost in 30 seconds"), page[0].text)
	check_eq(Raids.page(w, 1, int(s.b.id)), [], "nobody else does")


func test_holding_the_floor_loses_the_work_then_the_labs_one_by_one() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	var L: Dictionary = s.L
	var second: Dictionary = (s.A as Dictionary).duplicate(true)
	second.id = w._new_id()
	second.bay = 1
	second.slot = {}
	L.addons.append(second)
	var stock: Dictionary = (L.get("stock", {}) as Dictionary).duplicate(true)
	_taken(w, s.b, s.floor)
	var since := int(s.floor.lab_held13.since)
	to(w, since, HOLD - 25)
	check_eq([int(s.A.held_by), bool(s.floor.lab_held13.main)], [-1, false], "safe behind the door for half a minute")
	check_eq([job(L, Lab13.MAIN), job(L, s.slot) != ""], [s.main, true], "the work only waits")
	var evs := to(w, since, HOLD + 25)
	check_eq([bool(s.floor.lab_held13.main), int(s.A.held_by), int(s.A.damage), int(second.held_by)], [true, 1, C6.RAID_ADDON_DAMAGE, -1], "the main work and the first lab, not the second")
	check_eq([job(s.L, Lab13.MAIN), job(s.L, s.slot)], ["", ""], "project and examination are lost")
	var held := S.of_type(evs, "Raid13LabHeld")
	check_eq(held.map(func(ev): return [ev.slot, ev.owners]), [["main", [0]], [s.slot, [0]]], "both told to the owner once")
	check(String(Raids.page(w, 0, int(s.b.id))[0].text).contains("The work there is lost"), "the page moves on")
	evs = to(w, since, HOLD * 2 - 25)
	check_eq([S.of_type(evs, "Raid13LabHeld").size(), int(second.held_by)], [0, -1], "nothing new meanwhile")
	to(w, since, HOLD * 2 + 25)
	check_eq(int(second.held_by), 1, "the second door after as long again")
	check_eq(L.get("stock", {}), stock, "stock and samples are still there")
	check(String(s.floor.room.type) == "lab", "and so is the lab")


func test_two_minutes_in_their_hands_and_the_lab_is_gone() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	_taken(w, s.b, s.floor)
	var since := int(s.floor.lab_held13.since)
	to(w, since, WRECK - 25)
	check_eq(String(s.floor.get("room", {}).get("type", "")), "lab", "not before")
	check_eq([(s.L.samples as Array).size(), s.find.sample[0]], [1, "stored"], "a sample lies in the cold store")
	var evs: Array = []
	while s.floor.has("room") and w.tick < since + WRECK + 25:
		evs += S.run(w, 1)
	check_eq([s.L.samples, s.find.sample[0]], [[], ""], "lost in the same moment as the lab: it can be taken again")
	evs += to(w, since, WRECK + 25)
	check(not s.floor.has("room"), "the lab floor is bare")
	check_eq([(s.L.addons as Array).size(), s.L.get("stock", {})], [0, {}], "the lab they held went with it, samples and packages too")
	var ev := S.of_type(evs, "Raid13LabWrecked")
	if check_eq(ev.size(), 1, "told once"):
		check_eq([ev[0].owners, ev[0].part, int(ev[0].floor_id), int(ev[0].by)], [[0], "lab", int(s.floor.id), 1], "what and where")
	check(not s.floor.has("lab_held13"), "the clock is off")
	check_eq(S.of_type(S.run(w, WRECK + 100), "Raid13LabWrecked").size(), 0, "and nothing is wrecked twice")
	leave(s.floor)
	S.run(w, 30)
	check_eq(w.preview_command(S.cmd(s.b, "lab13_build", {"floor_id": int(s.floor.id)})), "", "a new main lab can be built there")


func test_an_add_on_that_holds_out_waits_dark_for_a_new_lab() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	for i in 4:   # five labs: the last door gives way after the wreck
		var more: Dictionary = (s.A as Dictionary).duplicate(true)
		more.id = w._new_id()
		more.bay = i + 1
		more.slot = {}
		s.L.addons.append(more)
	var last := int(s.L.addons[4].id)
	_taken(w, s.b, s.floor)
	to(w, int(s.floor.lab_held13.since), WRECK + 25)
	check_eq((s.L.addons as Array).map(func(a): return int(a.id)), [last], "only the one they never held")
	check_eq(int(s.L.addons[0].held_by), -1, "free")


func test_the_floor_taken_back_the_main_lab_at_once_the_labs_after_the_repair() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	_taken(w, s.b, s.floor)
	to(w, int(s.floor.lab_held13.since), HOLD + 60)
	check_eq(int(s.A.held_by), 1, "one lab held")
	leave(s.floor)
	S.run(w, 21)
	check(not s.floor.has("lab_held13"), "the clock is off")
	check(U.sector_operational(s.floor) and int(s.A.held_by) == 1, "the floor works, the lab is still being cleared")
	S.run(w, C6.RAID_FREE_TICKS - 25)
	check_eq(int(s.A.held_by), 1, "not yet")
	var evs := S.run(w, 45)
	check_eq([int(s.A.held_by), int(s.A.held_since), int(s.A.damage)], [-1, -1, 0], "clear and mended")
	check_eq(S.of_type(evs, "Raid13LabFreed").map(func(ev): return ev.slot), [s.slot], "told")
	check_eq(w.preview_command(S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": A.exam(s.find, 1)})), "", "and it can work again")


func test_a_new_raid_stops_the_clearing() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	_taken(w, s.b, s.floor)
	to(w, int(s.floor.lab_held13.since), HOLD + 60)
	leave(s.floor)
	S.run(w, 60)
	raid(w, s.b, s.floor)
	s.floor.raid.opens_at = w.tick + 100000
	S.run(w, 100)
	check_eq(int(s.A.held_by), 1, "nobody clears it under fire")
	leave(s.floor)
	S.run(w, 60)
	check_eq(int(s.A.held_by), 1, "and then it takes the whole time again")
	S.run(w, 90)
	check_eq(int(s.A.held_by), -1, "clear")


func test_sealed_doors_and_other_raiders_start_the_clock_anew() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	_taken(w, s.b, s.floor)
	to(w, int(s.floor.lab_held13.since), HOLD - 40)
	s.floor.lockdown = true
	S.run(w, 200)
	check(not s.floor.has("lab_held13") and int(s.A.held_by) == -1, "sealed doors keep them out")
	s.floor.lockdown = false
	S.run(w, 25)
	var since := int(s.floor.lab_held13.since)
	check(w.tick - since < 25, "then it starts at zero")
	s.floor.occupied_by = 2
	S.run(w, 21)
	check_eq([int(s.floor.lab_held13.by), int(s.floor.lab_held13.since) > since], [2, true], "and for every new enemy")


# ---------------------------------------------------------------- refinery and find
func test_a_held_refinery_is_wrecked_and_its_stock_books_hold() -> void:
	var s := R.plant_scene()
	var w: SimWorld = s.w
	R.support(w, "quartz_vein")
	Refine13.add_raw(w, s.b, "quartz", 40)
	check(R.until(s, func(): return int(R.plant(s).batch) == 8, 40) >= 0, "a batch in work")
	raid(w, s.b, s.floor)
	s.floor.raid.opens_at = w.tick + 100000
	S.run(w, 200)
	check_eq(int(R.plant(s).batch), 8, "a raid only stops it")
	leave(s.floor)
	_taken(w, s.b, s.floor)
	var since := int(s.floor.lab_held13.since)
	to(w, since, WRECK - 25)
	check_eq((s.floor.works as Array).size(), 1, "still standing")
	var evs := to(w, since, WRECK + 25)
	check_eq([(s.floor.works as Array).size(), S.of_type(evs, "Raid13LabWrecked").map(func(ev): return ev.part)], [0, ["refinery"]], "gone")
	check_eq((w.sys_state.refine13[int(s.b.id)].plants as Dictionary).size(), 0, "with its plant")
	check_eq(R.Stock13.check(w) + R.Network13.count_check(w), R.NONE, "books")


func test_an_opened_find_is_ruined_and_whatever_lives_there_dies() -> void:
	for kind in ["cavern", "quartz_vein"]:
		var s := S.scene()
		var w: SimWorld = s.w
		s.floor = S.sound_floor(w, s.b)
		var find := E.opened(w, s.b, s.floor, kind)
		_taken(w, s.b, s.floor)
		if not check(s.floor.has("lab_held13"), "%s: a target" % kind):
			continue
		var since := int(s.floor.lab_held13.since)
		to(w, since, WRECK - 25)
		check_eq(String(find.state), "open", "%s: not before" % kind)
		var evs := to(w, since, WRECK + 25)
		check_eq([String(find.state), int(find.left)], ["lost", 0], "%s: lost" % kind)
		check_eq(S.of_type(evs, "Raid13LabWrecked").map(func(ev): return [ev.part, int(ev.find_id)]), [["find", int(find.id)]], "%s: told" % kind)
		if kind == "cavern":
			check_eq(int(Cave13.page(w, 0).habitats[0].look), 2, "nothing lives there any more")
			var life: Dictionary = w.sys_state.cave13.world.pop["c%d" % int(find.id)]
			check(life.values().all(func(n): return float(n) == 0.0), "not even the film on the rock: %s" % str(life))


func test_a_floor_with_nothing_of_this_slice_has_no_clock() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	_taken(w, s.b, s.b.understrike_floors[1])
	S.run(w, 100)
	check(not s.b.understrike_floors[1].has("lab_held13"), "nothing to hold")
	check_eq(Raids.page(w, 0, int(s.b.id)), [], "nothing to show")
	var off := make_world({"network13": true, "civil13": true})
	var b := S.bunker(off, 0, 2)
	var floor: Dictionary = b.understrike_floors[1]
	raid(off, b, floor)
	for i in 200:
		if not floor.has("occupied_by"):
			off.step()
	check(floor.has("occupied_by") and not floor.has("lab_held13"), "without the rule a floor falls as before")
	check_eq(Raids.page(off, 0, int(b.id)), [], "and there is no page")


# ---------------------------------------------------------------- saves
func test_a_save_in_the_middle_goes_on_exactly() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	_taken(w, s.b, s.floor)
	var since := int(s.floor.lab_held13.since)
	for age in [HOLD - 100, HOLD + 100, WRECK - 100]:
		to(w, since, age)
		var twin := S.reloaded(w)
		S.run(w, 220)
		S.run(twin, 220)
		check_eq(twin.state_hash(), w.state_hash(), "saved at %d of the hold" % age)
	check(not s.floor.has("room"), "to the end")
	var c := _busy_lab()   # and while a lab is being cleared
	_taken(c.w, c.b, c.floor)
	to(c.w, int(c.floor.lab_held13.since), HOLD + 60)
	leave(c.floor)
	S.run(c.w, 60)
	var two := S.reloaded(c.w)
	S.run(c.w, 100)
	S.run(two, 100)
	check_eq([two.state_hash() == c.w.state_hash(), int(c.A.held_by)], [true, -1], "saved while it was cleared")


func test_the_raid_check_costs_next_to_nothing() -> void:
	var s := _busy_lab()
	var w: SimWorld = s.w
	while (s.b.understrike_floors as Array).size() < 15:
		S.add_floor(w, s.b)
	s.floor.occupied_by = 1
	var best := 1 << 40
	for batch in 5:
		s.floor.erase("lab_held13")
		var t0 := Time.get_ticks_usec()
		for i in 400:
			w.tick += 1
			Raids.tick(w)
		best = mini(best, Time.get_ticks_usec() - t0)
	print("    raids13_s6, one bunker held: %.2f us a tick" % (best / 400.0))
	check(best / 400.0 < 20.0, "%.2f us" % (best / 400.0))


# ---------------------------------------------------------------- planted fault "other sides refine" (left from job 5)
func test_a_refinery_of_a_side_that_cannot_use_it_stands_still() -> void:
	for faction in ["human_a", "human_b", "machine"]:
		var s := R.plant_scene()
		var w: SimWorld = s.w
		R.support(w, "quartz_vein")
		Refine13.add_raw(w, s.b, "quartz", 40)
		w.factions[0].faction_def = faction   # the same bunker, crew, power and rock: only the faction decides
		var most := 0
		for i in 60:
			w.tick += 1
			Refine13.tick(w)
			most = maxi(most, int(R.plant(s).batch))
		check_eq(most, 8 if faction == "human_a" else 0, "%s: a batch in work" % faction)
		check_eq(w.sys_state.refine13[int(s.b.id)].plants.size(), 1 if faction == "human_a" else 0, "%s: the works are run at all" % faction)
