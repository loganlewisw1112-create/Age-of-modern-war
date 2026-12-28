extends "res://tests/test_base.gd"
## G13 slice 6 DISC-01 / DISC-02, first half: the rule, seeding, places, survey, sample, identity, secrecy, refusals, read functions, tick cost.
## Digging into a find, opening it and saves: test_finds_hit13.gd, which uses the static helpers here.

const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Script13 = preload("res://sim/systems/script13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const ON := {"network13": true, "civil13": true, "finds13": true}
const RARE := ["cut_stone", "ribs", "plates"]
const ORDERS := ["find13_survey", "find13_sample", "find13_open", "find13_work", "find13_stop", "find13_decide", "lab13_build", "lab13_addon",
	"lab13_research", "lab13_cancel", "lab13_package", "lab13_tier", "lab13_send", "lab13_switch", "refine13_set", "spoil13_auto", "haul13_order"]


# ---------------------------------------------------------------- helpers (static: test_finds_hit13 uses them too)
static func bunker(w: SimWorld, fid: int, floors := 1) -> Dictionary:
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
				var b: Dictionary = w.entities[w.spawn_building(U.ENTRANCE, fid, cell, true)]
				while (b.understrike_floors as Array).size() < floors:
					add_floor(w, b)
				return b
	return {}


static func add_floor(w: SimWorld, b: Dictionary) -> Dictionary:
	b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
	return b.understrike_floors[-1]


## A floor whose north zone has no fault, so a dig runs through without shoring.
static func sound_floor(w: SimWorld, b: Dictionary) -> Dictionary:
	for i in 40:
		var floor: Dictionary = b.understrike_floors[i] if i < b.understrike_floors.size() else add_floor(w, b)
		var sound := true
		for y in range(-6, 0):
			for x in range(0, 14):
				sound = sound and (not Works.diggable(Vector2i(x, y)) or Works.cell_rock(w, b, floor, Vector2i(x, y)) != "fault")
		if sound:
			return floor
	return {}


## {w, b}: a grass map, side 0 rich, with power plants and one bunker; nothing rolled by chance is left.
static func scene(extra := {}, floors := 3) -> Dictionary:
	var c := SimWorld.default_config()
	c.merge(ON.merged(extra, true), true)
	c.sides[1].ai = false
	var w := SimWorld.new_match(c)
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	for fid in [0, 1]:
		w.factions[fid].stage = 10
		w.factions[fid].credits = 50000
		for k in ["ore", "timber", "salvage"]:
			w.factions[fid].stock[k] = 20000
	var b := bunker(w, 0, floors)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var plant := Content.role("human_a", "power")
	var n := 0
	for ring in [5, 7, 9, 11, 13]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if n < 6 and Construction.placement_error(w, 0, plant, cell).is_empty() and w.spawn_building(plant, 0, cell, true) >= 0:
				n += 1
	for i in 25:
		w.step()   # power, people, first scan
	clear(w)
	return {"w": w, "b": b}


## Every place counts as rolled and empty.
static func clear(w: SimWorld) -> void:
	Finds13.roll_all(w)
	w.sys_state.finds13.finds.clear()
	w.sys_state.finds13.rare = 0


## A find of this kind behind `floor`, where the roll would put it.
static func put(w: SimWorld, b: Dictionary, floor: Dictionary, kind: String) -> Dictionary:
	Finds13.roll_all(w)
	for id in w.sys_state.finds13.finds.keys():
		if int(w.sys_state.finds13.finds[id].floor_id) == int(floor.id):
			w.sys_state.finds13.finds.erase(id)
	return Finds13.make(w, {"where": "floor", "bunker": int(b.id), "floor_id": int(floor.id), "link_id": -1}, kind, Finds13._free_place(floor, kind))


static func cmd(b: Dictionary, type: String, fields := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(b.id)}.merged(fields, true)


static func run(w: SimWorld, n: int) -> Array:
	var evs: Array = []
	for i in n:
		w.step()
		evs.append_array(w.events)
	return evs


static func of_type(evs: Array, type: String) -> Array:
	return evs.filter(func(ev): return String(ev.type) == type)


static func money(w: SimWorld, fid := 0) -> Dictionary:
	return {"credits": int(w.factions[fid].credits), "ore": int(w.factions[fid].stock.ore), "timber": int(w.factions[fid].stock.timber)}


## The world as a save gives it back (save_system.gd: var_to_bytes and bytes_to_var of to_dict).
static func reloaded(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


# ---------------------------------------------------------------- the rule
func test_rule_off_leaves_no_trace_and_its_needs_are_told() -> void:
	var w := make_world({"network13": true, "civil13": true})
	for key in ["finds13", "lab13", "refine13", "refine13_books", "spoil13", "cave13"]:
		check(not w.sys_state.has(key), "%s has no state without the rule" % key)
	var b := bunker(w, 0)
	for type in ORDERS:
		_say(w, cmd(b, type, {"find_id": 1}), "Finds in the rock are not on in this match.", type)
	var c := SimWorld.default_config()
	check_eq(SimWorld.validate_config(c.merged({"finds13": true})), "finds13 needs network13 and civil13.", "finds alone")
	check_eq(SimWorld.validate_config(c.merged({"finds13": true, "network13": true})), "finds13 needs network13 and civil13.", "finds without civil13")
	check_eq(SimWorld.validate_config(c.merged({"finds13": 1})), "finds13 must be true or false.", "a number")
	check_eq(SimWorld.validate_config(c.merged(ON)), "", "all three")
	check_eq(SimWorld.validate_config(c.merged(ON).merged({"practice13_s6": true})), "practice13_s6 needs practice13 and finds13.", "practice")
	var on := make_world(ON)
	for key in ["finds13", "lab13", "refine13", "refine13_books", "spoil13", "cave13"]:
		check(on.sys_state.has(key), "%s has its state with the rule" % key)


# ---------------------------------------------------------------- seeding
## Side 0's bunkers as records only: `n` entrances of 15 floors, cells from `at`, in the order of `order`. No match runs on them.
func _paper(w: SimWorld, order: Array) -> void:
	for i in order:
		var id := w._new_id()
		var e := {"id": id, "def": U.ENTRANCE, "kind": "paper", "owner": 0, "cell": Vector2i(5 + int(i) * 7, 9 + int(i) * 3), "size": 3, "understrike_floors": []}
		for depth in range(1, 16):
			e.understrike_floors.append(U._new_floor(w, e, depth, "soft rock"))
		w.entities[id] = e
		w.sys_state.network13.bunkers[id] = {"id": id, "owner": 0}


func _fresh(w: SimWorld, seed_value: int, order: Array, extra_ids := 0) -> void:
	w.seed_value = seed_value
	w.entities.clear()
	w.sys_state.network13.bunkers.clear()
	w.sys_state.finds13.merge({"rare": 0, "places": {}, "finds": {}}, true)
	for i in extra_ids:
		w._new_id()
	_paper(w, order)


## {place: [kind, at, amount]}: what lies where, without any id.
func _found(w: SimWorld) -> Dictionary:
	var out := {}
	for f in w.sys_state.finds13.finds.values():
		out[Script13.place_key(w, f)] = [f.kind, f.at, f.amount]
	return out


func test_two_thousand_places_follow_the_weights() -> void:
	var w := make_world(ON)
	var count := {}
	var finds := 0
	var places := 0
	for s in 20:
		_fresh(w, 100 + s, range(7))
		var bunkers: Dictionary = w.sys_state.network13.bunkers.duplicate()
		w.sys_state.network13.bunkers.clear()
		for id in bunkers:   # one bunker at a time with the cap set back, so the cap does not bend the shares
			w.sys_state.network13.bunkers[id] = bunkers[id]
			w.sys_state.finds13.rare = 0
			Finds13.roll_all(w)
		places += w.sys_state.finds13.places.size()
		for f in w.sys_state.finds13.finds.values():
			count[f.kind] = int(count.get(f.kind, 0)) + 1
			finds += 1
	check_eq(places, 2100, "every floor was rolled once")
	check(absf(finds * 100.0 / places - C6.FLOOR_PCT) < 4.0, "%d of %d floors hold a find" % [finds, places])
	var natural := 0
	for kind in C6.KINDS:
		var share := int(count.get(kind, 0)) * 100.0 / finds
		check(absf(share - int(C6.KINDS[kind].weight)) < 4.0, "%s: %.1f in 100, weight %d" % [kind, share, int(C6.KINDS[kind].weight)])
		natural += 0 if RARE.has(kind) else int(count.get(kind, 0))
	check(absf(natural * 100.0 / finds - 93.0) < 2.5, "natural %.1f in 100" % (natural * 100.0 / finds))
	check(RARE.all(func(k): return int(count.get(k, 0)) > 0), "every rare kind turns up: %s" % str(count))


func test_never_more_than_three_rare_finds_a_match() -> void:
	var w := make_world(ON)
	var full := 0
	for s in 20:
		_fresh(w, 300 + s, range(12))
		Finds13.roll_all(w)
		var rare: int = w.sys_state.finds13.finds.values().filter(func(f): return RARE.has(f.kind)).size()
		check(rare <= 3, "seed %d: %d rare finds" % [s, rare])
		check_eq(int(w.sys_state.finds13.rare), rare, "the count is kept")
		full += 1 if rare == 3 else 0
	check(full >= 5, "the cap was reached in %d of 20 matches" % full)


func test_a_find_depends_on_seed_and_place_only() -> void:
	var w := make_world(ON)
	_fresh(w, 7, range(4))
	Finds13.roll_all(w)
	var first := _found(w)
	check(first.size() > 15, "finds to compare: %d" % first.size())
	_fresh(w, 7, range(4))
	Finds13.roll_all(w)
	check_eq(_found(w), first, "the same seed gives the same finds")
	_fresh(w, 7, range(4), 37)
	Finds13.roll_all(w)
	check_eq(_found(w), first, "other things built before move no find")
	check(int(w.sys_state.finds13.rare) < 3, "this seed stays under the cap, so the order cannot matter")
	_fresh(w, 7, [3, 1, 0, 2])
	Finds13.roll_all(w)
	check_eq(_found(w), first, "nor does the order the bunkers were dug in")
	_fresh(w, 8, range(4))
	Finds13.roll_all(w)
	check(_found(w) != first, "another seed gives others")
	var n: int = w.sys_state.finds13.finds.size()
	Finds13.roll_all(w)
	check_eq(w.sys_state.finds13.finds.size(), n, "a place is rolled once")


func test_seeding_leaves_the_match_random_source_alone() -> void:
	var w := make_world(ON)
	_fresh(w, 7, range(6))
	var before := int(w.rng.state)
	Finds13.roll_all(w)
	check_eq(int(w.rng.state), before, "the match's own random source was not read")


# ---------------------------------------------------------------- where a chamber fits
func test_places_fit_the_slanted_zone_and_what_is_built() -> void:
	var s := scene({}, 1)
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var floor: Dictionary = b.understrike_floors[0]
	for kind in C6.KINDS:
		var at := Finds13._free_place(floor, kind)
		check_eq(at, Vector2i(4, -6) if kind == "cavern" else Vector2i(2, -5), "%s on an empty floor" % kind)
		var find := {"where": "floor", "kind": kind, "at": at}
		var rect := Finds13.rect_of(find)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				check(Works.diggable(Vector2i(x, y)), "%s: %d, %d can be dug" % [kind, x, y])
		var p := Works.plan(w, b, floor, {"kind": "wing", "template": C6.KINDS[kind].template, "x": at.x, "y": at.y})
		check_eq(String(p.error), "", "%s can be dug where it lies" % kind)
		var doors: Array = p.doors.map(func(c): return c.x)
		doors.sort()
		check_eq(doors, [8, 9, 10] if kind == "cavern" else [4, 5, 6], "%s: a door of three tiles" % kind)
	Links13.build_portal_now(w, b, floor, 9)
	check_eq(Finds13._free_place(floor, "ore_body"), Vector2i(2, -5), "a portal at x 9 leaves room for a chamber")
	check_eq(Finds13._free_place(floor, "cavern"), Finds13.NOWHERE, "but not for a cavern")
	var second := add_floor(w, b)
	Links13.build_portal_now(w, b, second, 7)
	check_eq(Finds13._free_place(second, "ore_body"), Finds13.NOWHERE, "a portal at x 7 leaves none")
	var third := add_floor(w, b)
	for row in [["storage", 2], ["workshop", 99], ["lab", 99]]:
		third.room = {"id": 1, "type": row[0], "remaining_ticks": 0, "full13": row[0]}
		check_eq(Finds13._free_place(third, "ore_body").x, row[1], "full %s" % row[0])
		third.room = {"id": 1, "type": row[0], "remaining_ticks": 0, "up13": {"type": row[0], "phase": "dig"}}
		check_eq(Finds13._free_place(third, "ore_body").x, row[1], "%s being built" % row[0])


func test_link_finds_are_natural_and_lie_at_one_place_from_either_end() -> void:
	var w := make_world(ON)
	var kinds := {}
	var hits := 0
	var rolled := 0
	for i in 400:
		var a := Vector2i(2 + i % 20, 3 + i / 20)
		var far := Vector2i(a.x + 25, a.y + 4)
		var spot: Array = []
		for ends in [[a, far], [far, a]]:
			_fresh(w, 11, [])
			var cells: Array = Links13.route(w, ends[0], ends[1]).cells
			w.sys_state.network13.links = {5: {"id": 5, "a": 1, "b": 2, "route": cells, "length": cells.size() - 1, "state": "open"}}
			Finds13.roll_all(w)
			for f in w.sys_state.finds13.finds.values():
				check(int(f.at) >= cells.size() / 4 - 1 and int(f.at) <= cells.size() * 3 / 4 + 1, "in the middle half: %d of %d" % [int(f.at), cells.size()])
				spot.append([f.kind, cells[int(f.at)]])
				kinds[f.kind] = true
		rolled += 1
		hits += 1 if not spot.is_empty() else 0
		check(spot.is_empty() or (spot.size() == 2 and spot[0] == spot[1]), "the same find from either end: %s" % str(spot))
	check(absf(hits * 100.0 / rolled - C6.LINK_PCT) < 8.0, "%d of %d links hold a find" % [hits, rolled])
	check(not kinds.keys().any(func(k): return RARE.has(k) or k == "cavern"), "natural kinds without a floor view only: %s" % str(kinds.keys()))
	check_eq(kinds.size(), 5, "and all five of those")
	for i in 60:
		_fresh(w, 50 + i, [])
		var cells: Array = Links13.route(w, Vector2i(4, 4), Vector2i(23, 4)).cells
		w.sys_state.network13.links = {5: {"id": 5, "a": 1, "b": 2, "route": cells, "length": cells.size() - 1, "state": "open"}}
		Finds13.roll_all(w)
		check(w.sys_state.finds13.finds.is_empty(), "a link of 19 tiles holds none")


# ---------------------------------------------------------------- survey
func test_survey_pays_takes_its_time_and_tells_its_owner() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var find := put(w, b, b.understrike_floors[1], "quartz_vein")
	var order := cmd(b, "find13_survey", {"floor_id": int(b.understrike_floors[1].id)})
	check_eq(Finds13.page(w, 0, int(b.id)), [], "nothing is known before")
	var before := money(w)
	do_cmd(w, 0, order)
	check_eq(int(before.credits) - int(w.factions[0].credits), 60, "the price")
	_say(w, order, "A survey is already running here.", "twice")
	var evs := run(w, C6.SURVEY_TICKS - 2)
	check(of_type(evs, "Find13Surveyed").is_empty() and Finds13.page(w, 0, int(b.id)).is_empty(), "nothing comes early")
	evs = run(w, 2)
	var told := of_type(evs, "Find13Surveyed")
	check_eq(told.size(), 1, "one report")
	if told.size() == 1:
		check_eq([told[0].owners, told[0].find_id, told[0].floor_id, told[0].building_id], [[0], int(find.id), int(find.floor_id), int(b.id)], "to its owner")
	check_eq(Finds13.page(w, 0, int(b.id)).size(), 1, "the find is on the page")
	_say(w, order, "This place has already been surveyed.", "again")
	var empty := cmd(b, "find13_survey", {"floor_id": int(b.understrike_floors[2].id)})
	do_cmd(w, 0, empty)
	told = of_type(run(w, C6.SURVEY_TICKS), "Find13Surveyed")
	check(told.size() == 1 and int(told[0].find_id) == -1, "an empty place says so")
	_say(w, empty, "This place has already been surveyed.", "an empty place is surveyed once")


func test_survey_refusals_in_order() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var floor: Dictionary = b.understrike_floors[1]
	put(w, b, floor, "plates")
	var order := cmd(b, "find13_survey", {"floor_id": int(floor.id)})
	_say(w, cmd(b, "find13_survey"), "Select an excavated floor or an open link.", "no place")
	_say(w, cmd(b, "find13_survey", {"link_id": 99}), "Select an excavated floor or an open link.", "no such link")
	_say(w, order, "", "a rare find nobody knows of changes nothing in the answer")
	w.factions[0].credits = 10
	_say(w, order, "Need 50 more credits.", "cost")
	floor.raid = {"owner": 1, "strength": 3, "pressure": 0}
	_say(w, order, "Secure this sector first.", "raid before cost")
	w.sys_state.power13[int(b.id)].on = false
	_say(w, order, "Restore power to the sensors.", "power before raid")


func test_survey_waits_for_power_and_a_secure_floor_and_dies_with_a_capture() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var floor: Dictionary = b.understrike_floors[1]
	var key := "f:%d" % int(floor.id)
	do_cmd(w, 0, cmd(b, "find13_survey", {"floor_id": int(floor.id)}))
	var left := int(w.sys_state.finds13.surveys[key].left)
	floor.repair_ticks = 100000
	for i in 10:
		Finds13.tick(w)
	check_eq(int(w.sys_state.finds13.surveys[key].left), left, "a damaged floor holds it")
	check_eq(String(Finds13.survey_rows(w, 0, int(b.id))[1].why), "Paused: secure this sector.", "and the row says why")
	floor.erase("repair_ticks")
	w.sys_state.power13[int(b.id)].on = false
	Finds13.tick(w)
	check_eq(int(w.sys_state.finds13.surveys[key].left), left, "so does a power cut")
	w.sys_state.power13[int(b.id)].on = true
	Finds13.tick(w)
	check_eq(int(w.sys_state.finds13.surveys[key].left), left - 1, "then it goes on")
	b.owner = 1
	Finds13.tick(w)
	check(w.sys_state.finds13.surveys.is_empty(), "a captured bunker's survey is over")
	check(not w.sys_state.finds13.surveyed.has(key), "and counts for nobody")


# ---------------------------------------------------------------- sample
func test_sample_needs_a_worker_a_secure_floor_and_is_taken_once() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var floor: Dictionary = b.understrike_floors[0]
	var find := put(w, b, floor, "ribs")
	var order := cmd(b, "find13_sample", {"find_id": int(find.id)})
	_say(w, order, "Nothing is known there.", "a find nobody knows of")
	_say(w, cmd(b, "find13_sample", {"find_id": 987654}), "Nothing is known there.", "the same words for no find at all")
	Finds13._know(w, 0, find)
	check(Finds13.idle_workers(w, b) > 0, "the bunker has idle adults")
	_say(w, order, "", "known, secure, a worker")
	var idle: Array = w.sys_state.people13[int(b.id)].cohorts["adult:idle"]
	w.sys_state.people13[int(b.id)].cohorts["adult:idle"] = []
	_say(w, order, "No worker is free to take it.", "everybody works")
	floor.raid = {"owner": 1, "strength": 3, "pressure": 0}
	_say(w, order, "Secure this sector first.", "raid first")
	floor.erase("raid")
	w.sys_state.people13[int(b.id)].cohorts["adult:idle"] = idle
	do_cmd(w, 0, order)
	_say(w, order, "A sample has already been taken.", "while it is being taken")
	var left := int(find.sample_left)
	floor.repair_ticks = 100000
	Finds13.tick(w)
	check_eq(int(find.sample_left), left, "a damaged floor holds it")
	floor.erase("repair_ticks")
	var evs := run(w, C6.SAMPLE_TICKS)
	check_eq(of_type(evs, "Find13Sampled").size(), 1, "one report")
	check_eq([String(find.sample[0]), int(find.sample_left)], ["stored", 0], "stored")
	_say(w, order, "A sample has already been taken.", "afterwards")
	find.sample[0] = ""
	find.state = "filled"
	_say(w, order, "Nothing is left there.", "a filled chamber")


func test_a_captured_bunker_ends_the_sampling() -> void:
	var s := scene()
	var find := put(s.w, s.b, s.b.understrike_floors[0], "ore_body")
	Finds13._know(s.w, 0, find)
	do_cmd(s.w, 0, cmd(s.b, "find13_sample", {"find_id": int(find.id)}))
	s.b.owner = 1
	Finds13.tick(s.w)
	check_eq([String(find.sample[0]), int(find.sample_left)], ["", 0], "it can be taken again later")
	check(find.known.has(0) and not find.known.has(1), "the knowledge stays with the side that had it")


# ---------------------------------------------------------------- identity
func test_a_supported_natural_kind_makes_the_next_one_tentative() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	var one := put(w, b, b.understrike_floors[0], "quartz_vein")
	var two := put(w, b, b.understrike_floors[1], "quartz_vein")
	Finds13._know(w, 0, one)
	Finds13._know(w, 0, two)
	Finds13.set_identity(w, 0, int(one.id), 1)
	check_eq([int(one.identity[0]), int(two.identity[0])], [1, 0], "tentative helps no other find")
	w.events.clear()
	Finds13.set_identity(w, 0, int(one.id), 2)
	check_eq([int(one.identity[0]), int(two.identity[0])], [2, 1], "supported does")
	check_eq(of_type(w.events, "Find13Identity").size(), 2, "both are told")
	Finds13.set_identity(w, 0, int(one.id), 1)
	check_eq(int(one.identity[0]), 2, "it never goes back")
	var three := put(w, b, b.understrike_floors[2], "quartz_vein")
	Finds13._know(w, 0, three)
	check_eq(int(three.identity[0]), 1, "a later one starts at tentative")
	Finds13._know(w, 1, three)
	check_eq(int(three.identity[1]), 0, "but not for a side that never supported one")
	var ribs := put(w, b, add_floor(w, b), "ribs")
	Finds13._know(w, 0, ribs)
	Finds13.set_identity(w, 0, int(ribs.id), 2)
	var more := put(w, b, add_floor(w, b), "ribs")
	Finds13._know(w, 0, more)
	check_eq(int(more.identity[0]), 0, "every rare find is its own question")


# ---------------------------------------------------------------- secrecy
const ORIGIN_WORDS := ["natural", "ancient", "nonhuman", "people", "long ago", "unexplained"]

## What a player could read out of `value` that he may not know: kind ids, kind names and origin words. The look is allowed.
func _leaks(value: Variant, kind: String, name: String) -> Array:
	var text := str(value).to_lower().replace(String(C6.KINDS[kind].look), "")
	return (C6.KINDS.keys() + ORIGIN_WORDS + [String(C6.KINDS[kind].name).to_lower(), name.to_lower()]).filter(func(word): return text.contains(String(word)))


func test_nothing_tells_kind_origin_or_name_before_support() -> void:
	var s := scene({}, 1)
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	for kind in C6.KINDS:
		var floor := add_floor(w, b)
		var find := put(w, b, floor, kind)
		var name := Script13.site_name(w, find)
		check_eq([Finds13.page(w, 0, int(b.id)), Finds13.marks(w, 0, int(floor.id)), Finds13.chamber(w, 0, int(floor.id)), Finds13.signs(w, 0)],
			[[], [], {}, []], "%s: nothing before it is known" % kind)
		w.events.clear()
		Finds13._strike(w, 0, find, "work")
		Finds13._must_ask(w, 0, find, "work", 1)
		for state in ["closed", "digging", "open", "worked_out", "filled", "lost"]:
			for level in [0, 1]:
				find.state = state
				find.identity[0] = level
				var page := Finds13.page(w, 0, int(b.id))
				var all := [page, Finds13.marks(w, 0, int(floor.id)), Finds13.chamber(w, 0, int(floor.id)), Finds13.signs(w, 0), w.events,
					Finds13.survey_rows(w, 0, int(b.id))]
				check_eq(_leaks(all, kind, name), [], "%s, %s, identity %d" % [kind, state, level])
				check_eq([page[0].name, page[0].kind_name, page[0].material, page[0].finding], ["", "", "", ""], "%s: empty fields" % kind)
				check_eq(page[0].kind_look, String(C6.KINDS[kind].look), "%s: the look is shown" % kind)
				check_eq(page[0].art != "", level == 1 or state in ["open", "worked_out"], "%s, %s, %d: the picture" % [kind, state, level])
				check_eq(Finds13.marks(w, 0, int(floor.id))[0].art != "", level == 1, "%s: the mark has a colour from tentative on" % kind)
		check_eq([Finds13.page(w, 1, int(b.id)), Finds13.marks(w, 1, int(floor.id)), Finds13.chamber(w, 1, int(floor.id)), Finds13.signs(w, 1),
			Finds13.survey_rows(w, 1, int(b.id))], [[], [], {}, [], []], "%s: nothing for the other side" % kind)
		check(w.events.filter(func(ev): return String(ev.type).begins_with("Find13")).all(func(ev): return ev.owners == [0]), "%s: events name one owner" % kind)
		find.identity[0] = 2
		var row: Dictionary = Finds13.page(w, 0, int(b.id))[0]
		check_eq([row.name, row.kind_name, row.finding], [name, C6.KINDS[kind].name, C6.KINDS[kind].finding], "%s: told once supported" % kind)
		w.sys_state.finds13.finds.erase(int(find.id))
	check(String(C6.KINDS.plates.finding).begins_with("Unexplained"), "black plates stay unexplained")
	check_eq(String(C6.MATERIAL_WORDS.exotics), "unclassified material", "the goods never name an origin")


func test_every_art_key_names_one_picture() -> void:
	var seen := {}
	for kind in C6.KINDS:
		var art := String(C6.KINDS[kind].art)
		check(not seen.has(art), "%s is used once" % art)
		seen[art] = true
		check_eq(C6.art_file(art, "chamber", "open"), "chamber_%s_open" % kind, "chamber file")
		check_eq(C6.art_file(art, "sign"), "sign_%s" % kind, "sign file")
	check_eq(C6.art_file("", "sign"), "", "no key, no picture")


func test_reading_changes_nothing() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	for i in 3:
		Finds13._know(w, 0, put(w, b, b.understrike_floors[i], ["cavern", "plates", "hot_ground"][i]))
	var before := w.state_hash()
	for fid in [0, 1]:
		Finds13.page(w, fid, int(b.id))
		Finds13.survey_rows(w, fid, int(b.id))
		Finds13.signs(w, fid)
		Finds13.heat(w, b)
		for floor in b.understrike_floors:
			Finds13.marks(w, fid, int(floor.id))
			Finds13.chamber(w, fid, int(floor.id))
	check_eq(w.state_hash(), before, "the same world after every read function")


# ---------------------------------------------------------------- other sides, wrong orders
func test_every_order_is_refused_for_other_sides_and_wrong_fields() -> void:
	for other in ["human_b", "machine"]:
		var c := SimWorld.default_config()
		c.merge(ON, true)
		c.sides[1].merge({"faction": other, "ai": false}, true)
		var w := SimWorld.new_match(c)
		var b := bunker(w, 0)
		b.owner = 1   # captured
		for type in ORDERS:
			_say(w, cmd(b, type, {"issuer": 1, "find_id": 1, "floor_id": int(b.understrike_floors[0].id)}), "Only Modern Human bunkers can do this.", "%s by %s" % [type, other])
	var s := scene()
	for type in ORDERS:
		_say(s.w, cmd(s.b, type, {"issuer": 1}), "Not your building.", "%s by another Modern Human side" % type)
		for bad in [{"find_id": "3"}, {"find_id": null}, {"floor_id": [1]}, {"yes": 1}, {"yes": "true"}, {"dig": 1}, {"on": 0}, {"slot": 3}, {"kind": 1},
				{"count": "3"}, {"project": 4}, {"addon_type": 1}, {"line": 2}, {"vehicle_id": "1"}]:
			_say(s.w, cmd(s.b, type, bad), "This order is not valid.", "%s with %s" % [type, str(bad)])


# ---------------------------------------------------------------- heat, tick cost
func test_heat_comes_from_opened_hot_ground_only() -> void:
	var s := scene()
	var find := put(s.w, s.b, s.b.understrike_floors[0], "hot_ground")
	check_eq(Finds13.heat(s.w, s.b), 0, "closed rock gives none")
	find.state = "open"
	check_eq(Finds13.heat(s.w, s.b), C6.HEAT_OUTPUT, "an open chamber does")
	s.b.understrike_floors[0].occupied_by = 1
	check_eq(Finds13.heat(s.w, s.b), 0, "not while the floor is held")
	s.b.understrike_floors[0].erase("occupied_by")
	find.kind = "void"
	check_eq(Finds13.heat(s.w, s.b), 0, "nor does another kind")


func test_tick_cost_with_ten_bunkers_of_fifteen_floors() -> void:
	var w := make_world(ON)
	_fresh(w, 7, range(10))
	Finds13.roll_all(w)
	check(w.sys_state.finds13.finds.size() > 40, "%d finds" % w.sys_state.finds13.finds.size())
	var best := 1 << 40
	for batch in 8:   # the best batch: a busy machine is not the code's fault
		var t0 := Time.get_ticks_usec()
		for i in 100:
			w.tick += 1
			Finds13.tick(w)
		best = mini(best, Time.get_ticks_usec() - t0)
	print("    finds13 tick: %.1f us on average" % (best / 100.0))
	check(best / 100.0 < 100.0, "under 0.1 ms a tick: %.1f us" % (best / 100.0))


func test_orders_go_to_the_bunker_the_find_lies_under() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var other := bunker(w, 0, 2)
	if not check(not other.is_empty(), "a second bunker"):
		return
	var find := put(w, s.b, s.b.understrike_floors[0], "ore_body")
	Finds13._know(w, 0, find)
	for i in 25:
		w.step()   # the second bunker's people and power
	for type in ["find13_sample", "find13_open"]:
		_say(w, cmd(s.b, type, {"find_id": int(find.id)}), "", "%s from its own bunker" % type)
		_say(w, cmd(other, type, {"find_id": int(find.id)}), "Nothing is known there.", "%s from another" % type)
	check_eq([Finds13.page(w, 0, int(s.b.id)).size(), Finds13.page(w, 0, int(other.id)).size()], [1, 0], "and it stands on one page")


func test_survey_rows_say_what_each_place_is_at() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var b: Dictionary = s.b
	Finds13._know(w, 0, put(w, b, b.understrike_floors[2], "void"))
	do_cmd(w, 0, cmd(b, "find13_survey", {"floor_id": int(b.understrike_floors[1].id)}))
	var rows := Finds13.survey_rows(w, 0, int(b.id))
	check_eq(rows.map(func(r): return r.state), ["none", "running", "done"], "not surveyed, being surveyed, a find is known there")
	check_eq(rows.map(func(r): return r.order), ["", "A survey is already running here.", "This place has already been surveyed."], "with the answer to the order")
	check(int(rows[1].left) == C6.SURVEY_TICKS - 1 or int(rows[1].left) == C6.SURVEY_TICKS, "and the time left: %d" % int(rows[1].left))
	run(w, C6.SURVEY_TICKS)
	check_eq(String(Finds13.survey_rows(w, 0, int(b.id))[1].state), "done", "an empty place is done too")


## B-303 (test_carrier_route13): an order that names a bunker vehicle ends that vehicle's park wait. Network13.apply_command does it for every slice 6 order.
func test_every_order_ends_the_park_wait_of_a_vehicle_it_names() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var Trips13 = SimWorld.Network13.Trips13
	var unit := U.park_practice_vehicle(w, s.b, s.b.understrike_floors[0], "ifv")
	for type in ORDERS:
		check(SimWorld.Network13.s6_of(type) != null and SimWorld.COMMANDS[type] == SimWorld.Network13, "%s goes through Network13" % type)
		unit[Trips13.PARK_WHY] = "Waiting: test."
		SimWorld.Network13.apply_command(w, cmd(s.b, type, {"vehicle_id": int(unit.id)}))
		check(not unit.has(Trips13.PARK_WHY), "%s ends it" % type)


func test_the_sign_of_a_floor_find_stands_near_its_bunker_and_stays_there() -> void:
	var s := scene()
	var w: SimWorld = s.w
	var find := put(w, s.b, s.b.understrike_floors[1], "void")
	check_eq(signs_of(w), [], "no sign before it is known")
	Finds13._know(w, 0, find)
	var first := signs_of(w)
	if check(first.size() == 1, "one sign"):
		var off: Vector2i = first[0].cell - (Vector2i(s.b.cell) + Vector2i(1, 1))
		check(maxi(absi(off.x), absi(off.y)) in [4, 5, 6] and mini(absi(off.x), absi(off.y)) <= 2, "4 to 6 tiles from the entrance: %s" % str(off))
		check(w.in_bounds(first[0].cell), "on the map")
	run(w, 45)
	check_eq(signs_of(w), first, "the same place later")
	s.b.owner = 1
	check_eq([signs_of(w), Finds13.signs(w, 1)], [[], []], "a captured bunker's sign shows for neither side")


static func signs_of(w: SimWorld) -> Array:
	return Finds13.signs(w, 0)
