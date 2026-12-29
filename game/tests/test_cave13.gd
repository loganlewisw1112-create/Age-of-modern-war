extends "res://tests/test_base.gd"
## G13 slice 6 XG-03: cave life. The habitats of opened caverns and hydroponics floors, their balance and books, what harms them and what lets them recover,
## the pages (Cave13.page, map_rows, the F8 map), secrecy, capture, saves, tick cost.

const S = preload("res://tests/test_finds13.gd")
const E = preload("res://tests/test_extract13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Xeno = preload("res://sim/xeno12.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Cave13 = preload("res://sim/systems/cave13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const View = preload("res://presentation/hud/world12_view.gd")


## What World12View needs of a match view.
class Stage extends Node2D:
	signal world_events(evs: Array)
	var _world
	var player_fid := 0
	func world_readable() -> bool:
		return true
	func world_to_screen(p: Vector2) -> Vector2:
		return p * 32.0


# ---------------------------------------------------------------- helpers
static func st(w: SimWorld) -> Dictionary:
	return w.sys_state.cave13


## A cavern behind this floor as the crews leave it: known and open, without the digging.
static func cavern(w: SimWorld, b: Dictionary, floor: Dictionary) -> Dictionary:
	var find := S.put(w, b, floor, "cavern")
	Finds13._know(w, 0, find)
	find.state = "open"
	Cave13.on_open(w, find)
	return find


static func rid(find: Dictionary) -> String:
	return "c%d" % int(find.id)


static func habitat(w: SimWorld, find: Dictionary) -> Dictionary:
	return st(w).habitats.get(rid(find), {})


static func pop(w: SimWorld, find: Dictionary, species := "cave_salamander") -> float:
	return float(st(w).world.pop[rid(find)][species])


## {w, b, finds}: caverns behind the first floors, at least one with an open mouth and one without.
func _both(extra := {}) -> Dictionary:
	var s := S.scene(extra, 6)
	s.finds = {}
	for floor in s.b.understrike_floors:
		var find := cavern(s.w, s.b, floor)
		s.finds[String(habitat(s.w, find).kind)] = find
	check_eq(s.finds.size(), 2, "one cavern with an open mouth, one without")
	return s


func _steps(w: SimWorld, n: int) -> void:
	for i in n:
		Cave13.step(w)


static func farm(w: SimWorld, floor: Dictionary, left := 0) -> void:
	floor.room = {"id": w._new_id(), "type": "hydroponics", "remaining_ticks": left}


# ---------------------------------------------------------------- the species and their balance
func test_the_species_file_is_a_sound_little_world() -> void:
	var data := C6.caves()
	check_eq(Xeno.validate_species(data.species), [], "the species")
	for kind in data.habitats:
		var def: Dictionary = data.habitats[kind]
		var region: Dictionary = (def.region as Dictionary).merged({"id": "x", "name": "x", "neighbours": []})
		check_eq(Xeno.validate({"species": data.species, "regions": {"x": region}, "start": {"x": def.start}}), [], "habitat %s" % kind)
		check((def.shown as Array).all(func(sid): return float(def.start.get(sid, 0)) > 0.0), "%s starts with what it shows" % kind)
	check_eq([data.habitats.sealed.shown, data.habitats.mouth.shown], [["cave_salamander"], ["cave_salamander", "horseshoe_bat"]], "bats need an open mouth")
	check_eq(int(data.habitats.sealed.start.cave_salamander), 9, "nine salamanders, as in the picture")


func test_an_undisturbed_cavern_stands_in_balance_for_two_hundred_steps() -> void:
	var s := _both()
	var w: SimWorld = s.w
	var mouth: Dictionary = s.finds.mouth
	var sealed: Dictionary = s.finds.sealed
	var low := {"cave_salamander": 1.0, "horseshoe_bat": 1.0}
	var high := {"cave_salamander": 1.0, "horseshoe_bat": 1.0}
	var start: Dictionary = C6.caves().habitats.mouth.start
	for i in 200:
		Cave13.step(w)
		for sid in low:
			low[sid] = minf(low[sid], pop(w, mouth, sid) / float(start[sid]))
			high[sid] = maxf(high[sid], pop(w, mouth, sid) / float(start[sid]))
		low.cave_salamander = minf(low.cave_salamander, pop(w, sealed) / 9.0)
	for sid in low:
		check(low[sid] >= 0.5 and high[sid] <= 1.5, "%s stays between half and one and a half of its start: %.2f to %.2f" % [sid, low[sid], high[sid]])
	check_eq(pop(w, sealed, "horseshoe_bat"), 0.0, "no bats without a mouth")
	check_eq([int(st(w).audit_bad), int(habitat(w, mouth).look), int(habitat(w, sealed).look)], [0, 0, 0], "books clean, both whole")
	check_eq([st(w).world.ledger, st(w).world.has("fed"), st(w).world.events], [{}, false, []], "a save stays small")


func test_it_lives_on_its_own_clock_with_ecology_on_or_off() -> void:
	var worlds: Array = []
	for eco in [false, true]:
		var s := S.scene({"ecology": true} if eco else {}, 1)
		var w: SimWorld = s.w
		check_eq(w.sys_state.has("eco12m"), eco, "the option ecology")
		cavern(w, s.b, s.b.understrike_floors[0])
		var next := int(st(w).next)
		check_eq(next, w.tick + C6.CAVE_STEP_TICKS, "the first season")
		S.run(w, next - w.tick - 1)
		check_eq(int(st(w).world.tick), 0, "not yet")
		S.run(w, 1)
		check_eq([int(st(w).world.tick), int(st(w).next)], [1, next + C6.CAVE_STEP_TICKS], "one season on")
		worlds.append((st(w).world.pop as Dictionary).values()[0])
	check_eq(worlds[0], worlds[1], "the same life, ecology on or off")


# ---------------------------------------------------------------- opened by the player
func test_the_players_order_opens_it_and_the_page_shows_it() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	s.floor = S.sound_floor(w, s.b)
	check_eq(Cave13.page(w, 0), {"habitats": []}, "nothing yet")
	var find := E.opened(w, s.b, s.floor, "cavern")
	check_eq(String(find.state), "open", "opened")
	var rows: Array = Cave13.page(w, 0).habitats
	if not check_eq(rows.size(), 1, "one habitat"):
		return
	check_eq([int(rows[0].find_id), int(rows[0].floor_id), int(rows[0].look), rows[0].look_word], [int(find.id), int(s.floor.id), 0, "whole"], "whole, behind this floor")
	check_eq(rows[0].animals.keys().size(), 2, "both species are named, a missing one with 0")
	check_eq([int(rows[0].animals.cave_salamander), int(rows[0].animals.horseshoe_bat) > 0], [9, bool(rows[0].mouth)], "nine salamanders, bats only with a mouth")
	check(String(rows[0].text).begins_with("Undisturbed: 9 pale cave salamanders"), rows[0].text)
	check_eq(Cave13.page(w, 1), {"habitats": []}, "the enemy sees none of it")
	check_eq(Cave13.map_rows(w, 1), [], "nor on the map")
	Finds13._know(w, 1, find)
	check_eq([Cave13.page(w, 1), Cave13.map_rows(w, 1)], [{"habitats": []}, []], "not even once it knows of the find: the bunker is not its own")
	var before := w.state_hash()
	Cave13.page(w, 0)
	Cave13.map_rows(w, 0)
	check_eq(w.state_hash(), before, "reading changes nothing")


func test_tiles_cut_before_the_opening_have_harmed_it() -> void:
	var s := S.scene({}, 2)
	var w: SimWorld = s.w
	var quiet := cavern(w, s.b, s.b.understrike_floors[0])
	var find := S.put(w, s.b, s.b.understrike_floors[1], "cavern")
	Finds13._know(w, 0, find)
	Finds13._cut(w, find, 7)
	check(not st(w).habitats.has(rid(find)), "nobody has opened it")
	find.state = "open"
	Cave13.on_open(w, find)
	check_eq([int(habitat(w, quiet).harm), int(habitat(w, find).harm)], [0, 14], "7 tiles at 2")
	Cave13.on_open(w, find)
	check_eq(int(habitat(w, find).harm), 14, "opened once")
	_steps(w, 1)
	check(pop(w, find) < pop(w, quiet), "fewer live there: %.2f < %.2f" % [pop(w, find), pop(w, quiet)])
	var left := pop(w, find)
	Cave13.on_open(w, find)
	check_eq([pop(w, find), int(habitat(w, find).harm)], [left, 0], "opening it again brings nothing back")
	Finds13._cut(w, find, 7)
	check_eq(int(habitat(w, find).harm), 14, "7 tiles cut out of the open cavern: 2 each too")


# ---------------------------------------------------------------- harm and rest
func test_digging_on_the_floor_harms_it_and_rest_heals_it() -> void:
	var s := _both()
	var w: SimWorld = s.w
	var find: Dictionary = s.finds.sealed
	var other: Dictionary = s.finds.mouth
	var floor := U._floor(s.b, int(find.floor_id))
	floor.works = floor.get("works", []) + [{"id": w._new_id(), "kind": "tunnel", "template": "", "cells": [], "state": "digging", "done": 0, "total": 40}]
	S.run(w, 40)
	check_eq(int(habitat(w, find).harm), 0, "nothing dug yet")
	floor.works[-1].done = 24
	Cave13._disturb(w, habitat(w, find))
	Cave13._disturb(w, habitat(w, find))
	check_eq(int(habitat(w, find).harm), 48, "24 tiles at 2, counted once")
	w.events.clear()
	Cave13.step(w)
	var evs := S.of_type(w.events, "Cave13Harmed")
	check_eq([int(habitat(w, find).look), int(habitat(w, find).harm), int(habitat(w, other).look)], [1, 0, 0], "harmed, only this one")
	if check_eq(evs.size(), 1, "said once"):
		check_eq([evs[0].owners, int(evs[0].building_id), evs[0].region, int(evs[0].look)], [[0], int(s.b.id), rid(find), 1], "to its owner")
	var row: Dictionary = Cave13.page(w, 0).habitats.filter(func(r): return int(r.find_id) == int(find.id))[0]
	check(String(row.text).contains("Stop digging") and int(row.animals.cave_salamander) < 9, "the page says what helps: %s" % row.text)
	w.events.clear()
	_steps(w, 120)
	check_eq(int(habitat(w, find).look), 0, "left in peace they come back: %.1f" % pop(w, find))
	check_eq(S.of_type(w.events, "Cave13Harmed").size(), 0, "no alarm for getting better")
	check_eq(int(st(w).audit_bad), 0, "books clean")


func test_raiders_on_the_floor_harm_it() -> void:
	var s := _both()
	var w: SimWorld = s.w
	var find: Dictionary = s.finds.mouth
	var floor := U._floor(s.b, int(find.floor_id))
	floor.raid = {"owner": 1, "strength": 1, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
	S.run(w, C6.SCAN_TICKS * 3)
	check_eq([int(habitat(w, find).harm), int(habitat(w, s.finds.sealed).harm)], [12, 0], "4 a scan, on their floor only")
	floor.erase("raid")
	floor.occupied_by = 1
	Cave13._disturb(w, habitat(w, find))
	check_eq(int(habitat(w, find).harm), 16, "as much while they hold it")
	habitat(w, find).harm = 600
	_steps(w, 1)
	check(pop(w, find, "horseshoe_bat") < 24.0 * 0.6 and int(habitat(w, find).look) == 1, "the roost thins: %.1f bats" % pop(w, find, "horseshoe_bat"))
	check(pop(w, find) > 0.0, "some hide in the cracks")
	habitat(w, find).harm = 600
	_steps(w, 1)
	habitat(w, find).harm = 600
	_steps(w, 1)
	check_eq(pop(w, find), 0.0, "a long fight kills the last of them")
	check_eq(int(st(w).audit_bad), 0, "and the books hold")


func test_a_filled_cavern_is_dead_for_good() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	s.floor = S.sound_floor(w, s.b)
	var find := E.opened(w, s.b, s.floor, "cavern")
	var evs: Array = do_cmd(w, 0, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": int(find.work_id)}))
	check_eq([String(find.state), int(habitat(w, find).look)], ["filled", 2], "filled in, dead")
	check_eq(S.of_type(evs, "Cave13Harmed").size(), 1, "the player is told")
	check(st(w).world.pop[rid(find)].values().all(func(n): return float(n) == 0.0), "nothing lives there")
	_steps(w, 50)
	check(st(w).world.pop[rid(find)].values().all(func(n): return float(n) == 0.0), "and nothing comes back")
	check_eq([int(habitat(w, find).look), int(st(w).audit_bad)], [2, 0], "dead, books clean")
	var row: Dictionary = Cave13.page(w, 0).habitats[0]
	check_eq([int(row.look), int(row.animals.cave_salamander), row.text], [2, 0, "Nothing lives here any more."], "the page")
	S.run(w, 40)
	check_eq(int(habitat(w, find).harm), 0, "nothing left to harm")


# ---------------------------------------------------------------- hydroponics
func test_a_hydroponics_floor_is_a_closed_region_while_it_stands() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var floor: Dictionary = s.b.understrike_floors[1]
	farm(w, floor, 5000)
	S.run(w, C6.CAVE_FARM_TICKS + 1)
	check_eq(st(w).habitats, {}, "not while it is fitted out")
	floor.room.remaining_ticks = 0
	S.run(w, C6.CAVE_FARM_TICKS + 1)
	var key := "h%d" % int(floor.id)
	if not check(st(w).habitats.has(key), "a region of its own"):
		return
	check_eq([st(w).world.regions[key].neighbours, int(st(w).habitats[key].find_id)], [[], -1], "closed, no find")
	check_eq(Cave13.page(w, 0), {"habitats": []}, "not in the caves' page")
	var rows := Cave13.map_rows(w, 0)
	if check_eq(rows.size(), 1, "but on the map"):
		check_eq([rows[0].kind, rows[0].cell, rows[0].text], ["hydroponics", Vector2i(s.b.cell), "A closed garden: 160 racks of crops."], "at its bunker")
		check(String(rows[0].name).begins_with("Hydroponics on B2 of "), rows[0].name)
	var food: Dictionary = (w.sys_state.get("food12", {}) as Dictionary).duplicate(true)
	_steps(w, 20)
	check_eq(w.sys_state.get("food12", {}), food, "a record only: it makes no food")
	var find := cavern(w, s.b, s.b.understrike_floors[0])
	check_eq(st(w).world.regions.size(), 2, "side by side with a cavern")
	floor.erase("room")
	S.run(w, C6.CAVE_FARM_TICKS + 1)
	check_eq([st(w).habitats.keys(), st(w).world.regions.keys(), st(w).world.pop.keys()], [[rid(find)], [rid(find)], [rid(find)]], "gone with its floor, the cavern stays")
	_steps(w, 3)
	check_eq(int(st(w).audit_bad), 0, "books clean")


func test_raiders_trample_a_garden_but_drills_do_not() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var floor: Dictionary = s.b.understrike_floors[1]
	farm(w, floor)
	S.run(w, C6.CAVE_FARM_TICKS + 1)
	var H: Dictionary = st(w).habitats["h%d" % int(floor.id)]
	floor.works = [{"id": w._new_id(), "kind": "tunnel", "template": "", "cells": [], "state": "digging", "done": 30, "total": 40}]
	Cave13._disturb(w, H)
	check_eq(int(H.harm), 0, "drills behind closed doors")
	floor.works = []
	floor.occupied_by = 1
	for i in 30:
		Cave13._disturb(w, H)
	check_eq(int(H.harm), 120, "raiders")
	_steps(w, 1)
	check_eq(int(H.look), 1, "trampled")
	check(String(Cave13.map_rows(w, 0)[0].text).begins_with("Raiders trampled the racks: "), "and the map says so")


# ---------------------------------------------------------------- owners, ends, saves
func test_a_capture_shows_nothing_and_a_dead_bunker_takes_it_along() -> void:
	var s := _both()
	var w: SimWorld = s.w
	var n := (Cave13.page(w, 0).habitats as Array).size()
	check(n >= 2, "all of them on the page")
	s.b.owner = 1
	S.run(w, 25)
	check_eq([Cave13.page(w, 0), Cave13.map_rows(w, 0)], [{"habitats": []}, []], "the old side is out")
	check_eq(Cave13.page(w, 1), {"habitats": []}, "the new one has found nothing yet")
	Finds13._know(w, 1, s.finds.mouth)
	check_eq((Cave13.page(w, 1).habitats as Array).size(), 1, "until it knows a find")
	w.factions[1].faction_def = "human_b"
	check_eq([Cave13.page(w, 1), Cave13.map_rows(w, 1)], [{}, []], "another faction never")
	Cave13.on_entrance_destroyed(w, s.b)
	check_eq([st(w).habitats, st(w).world], [{}, {}], "no bunker, no habitat, no world")
	S.run(w, C6.CAVE_STEP_TICKS + 5)
	check_eq(int(st(w).audit_bad), 0, "and it runs on")


func test_a_save_goes_on_exactly() -> void:
	var s := _both()
	var w: SimWorld = s.w
	farm(w, S.add_floor(w, s.b))
	S.run(w, 450)
	var floor := U._floor(s.b, int(s.finds.mouth.floor_id))
	floor.occupied_by = 1
	S.run(w, 90)
	var twin := S.reloaded(w)
	check_eq(twin.state_hash(), w.state_hash(), "loaded")
	for part in 4:
		S.run(w, 200)
		S.run(twin, 200)
		check_eq(twin.state_hash(), w.state_hash(), "the same %d ticks on" % [(part + 1) * 200])
	check(int(st(w).world.tick) >= 1 and st(w).habitats.size() == 7, "it lived meanwhile")
	var old: Dictionary = bytes_to_var(var_to_bytes(w.to_dict()))
	old.sys_state.erase("cave13")   # a save of slice 6 without the caves
	var before := SimWorld.from_dict(old)
	check_eq(st(before), {"world": {}, "habitats": {}, "next": 0, "audit_bad": 0}, "it is completed with a cave world in which nothing lives yet")
	check_eq([Cave13.page(before, 0), Cave13.map_rows(before, 0)], [{"habitats": []}, []], "an empty page, an empty map")
	S.run(before, 400)
	var farms: Array = st(w).habitats.values().filter(func(H): return String(H.kind) == "hydroponics").map(func(H): return int(H.floor_id))
	check(farms.size() > 0, "the match has a hydroponics floor")
	check_eq([st(before).habitats.values().map(func(H): return int(H.floor_id)), int(st(before).audit_bad)], [farms, 0], "it goes on: the gardens are found again, the books balance")


# ---------------------------------------------------------------- the F8 map
func test_the_map_shows_caves_without_the_option_ecology() -> void:
	var stage := Stage.new()
	stage._world = make_world({"network13": true, "civil13": true})
	check(View.attach(stage, null) == null, "nothing to show, no view")
	var s := _both()
	stage._world = s.w
	var view = View.attach(stage, null)
	if check(view != null, "with the rule it is there"):
		check(view._caves and not view._eco, "caves without ecology")
		view._eco_layer = Node2D.new()
		view._panel = Label.new()
		view._refresh_eco(s.w)
		check_eq(view.cave_rows.size(), s.w.sys_state.cave13.habitats.size(), "every opened cavern")
		check(String(view._panel.text).contains("Undisturbed: ") and not String(view._panel.text).contains("Plant health"), view._panel.text)
		view._eco_layer.free()
		view._panel.free()
	stage.free()
	check(View.cave_text([]).contains("no wet cavern"), "none yet")
	var rows: Array = []
	for i in 9:
		rows.append({"name": "N%d" % i, "text": "t"})
	check(View.cave_text(rows).ends_with("and 3 more") and View.cave_text(rows).contains("N5: t"), "six by name")
	check_eq([View.look_colour(0), View.look_colour(1), View.look_colour(2)], [View.C_FULL, View.C_HALF, View.C_BARE], "green, yellow, brown")


# ---------------------------------------------------------------- cost
func test_thirty_habitats_cost_next_to_nothing() -> void:
	var s := S.scene({}, 15)
	var w: SimWorld = s.w
	for floor in s.b.understrike_floors:
		cavern(w, s.b, floor)
	while w.sys_state.cave13.habitats.size() < 30:
		farm(w, S.add_floor(w, s.b))
		Cave13._sync_farms(w)
	var best := 1 << 40
	for batch in 6:
		var t0 := Time.get_ticks_usec()
		for i in C6.CAVE_STEP_TICKS:
			w.tick += 1
			Cave13.tick(w)
		best = mini(best, Time.get_ticks_usec() - t0)
	var season := 1 << 40
	for i in 20:
		var t1 := Time.get_ticks_usec()
		Cave13._season(w, st(w).habitats.keys()[0])
		season = mini(season, Time.get_ticks_usec() - t1)
	print("    cave13, 30 habitats: %.1f us a tick on average, one habitat's season %d us" % [best / float(C6.CAVE_STEP_TICKS), season])
	check(season < 500, "a season's tick stays under half a millisecond: %d us" % season)
	var ticks := {}
	for one in st(w).habitats.values():
		ticks[int(one.next) % C6.CAVE_STEP_TICKS] = true
	check_eq(ticks.size(), 30, "no two on the same tick")
	check(best / float(C6.CAVE_STEP_TICKS) < 50.0, "under 0.05 ms a tick: %.1f us" % (best / float(C6.CAVE_STEP_TICKS)))
