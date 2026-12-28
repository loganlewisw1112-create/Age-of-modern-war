extends "res://tests/test_base.gd"
## G13 slice 6 DISC-R1, DISC-03: the three machines (built, driven, parked) and the extraction of a find, cycle by cycle: ways, floors, links, stops,
## orders of the player, raids, capture, refusals, saves, tick cost. Books and refinery: test_refine13.gd.

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const R = preload("res://tests/test_refine13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Production = preload("res://sim/systems/production.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const NONE: Array[String] = []


# ---------------------------------------------------------------- helpers
## The first kind in C6 that gives this material.
static func kind_of(material: String) -> String:
	for kind in C6.KINDS:
		if String(C6.KINDS[kind].material) == material:
			return kind
	return ""


## The find behind this floor, its chamber opened by the player's order and its material proved.
static func opened(w: SimWorld, b: Dictionary, floor: Dictionary, kind: String) -> Dictionary:
	var find := S.put(w, b, floor, kind)
	Finds13._know(w, 0, find)
	w.cfg.instant_build = true
	var r := w.submit(S.cmd(b, "find13_open", {"find_id": int(find.id), "yes": true}))
	for i in 60:
		if String(find.state) == "open":
			break
		w.step()
	w.cfg.erase("instant_build")
	if String(find.state) != "open":
		push_error("not opened: %s" % str(r))
	find.identity[0] = 2
	return find


static func machine(w: SimWorld, b: Dictionary, floor: Dictionary, def: String) -> Dictionary:
	var unit := U.park_practice_vehicle(w, b, floor, def)
	w.step()   # it gets its place on the floor
	return unit


## {w, b, floor, find, unit}: an opened find of this material and its machine on the same floor.
static func site(material := "quartz", extra := {}) -> Dictionary:
	var s := S.scene(extra)
	s.floor = S.sound_floor(s.w, s.b)
	s.store = s.b.understrike_floors.filter(func(f): return f != s.floor)[-1]
	R.storage(s.w, s.store)
	s.find = opened(s.w, s.b, s.floor, kind_of(material))
	s.unit = machine(s.w, s.b, s.floor, String(C6.MACHINES[material]))
	return s


static func work(s: Dictionary, fields := {}) -> Dictionary:
	return S.cmd(s.b, "find13_work", {"find_id": int(s.find.id), "vehicle_id": int(s.unit.id)}.merged(fields, true))


static func stop(s: Dictionary) -> Dictionary:
	return S.cmd(s.b, "find13_stop", {"find_id": int(s.find.id)})


static func until(w: SimWorld, pred: Callable, limit: int) -> int:
	for i in limit:
		if pred.call():
			return i
		w.step()
	return limit if pred.call() else -1


static func at_work(s: Dictionary) -> bool:
	return String(s.find.job.get("phase", "")) == "work"


static func goal(s: Dictionary) -> Vector2:
	return Vector2(s.find.at) + C6.work_point(String(s.find.kind))


static func near(s: Dictionary) -> bool:
	return (s.unit.ufp as Vector2).distance_to(goal(s)) <= C6.WORK_REACH


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


func _books(w: SimWorld, what: String) -> void:
	check_eq(Stock13.check(w) + Network13.count_check(w), NONE, what)


## At work, or the test says why not.
func _starts(s: Dictionary, what: String, limit := 1500) -> bool:
	do_cmd(s.w, 0, work(s, {"yes": true}))
	return check(until(s.w, func(): return at_work(s), limit) >= 0, "%s: the machine gets to work: %s at %s, %s" % [what, str(s.find.job), str(s.unit.get("ufp")), str(s.unit.get("uorder", {}))])


# ---------------------------------------------------------------- the machines
func test_the_three_machines_are_built_in_a_workshop_bay() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	s.b.understrike_floors[1].room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0}
	var offered := SimWorld.Network13.Content13.unlocks(w, U.ENTRANCE)
	for id in ["a_g13_splitter", "a_g13_cask", "a_g13_ejector"]:
		check(offered.has(id), "%s is on offer" % id)
		var row: Dictionary = Content.production(id)
		var had := S.money(w)
		do_cmd(w, 0, S.cmd(s.b, "queue_unit", {"item": id}))
		var paid := int(had.credits) - int(w.factions[0].credits)
		check(paid <= int(row.cost.credits) and paid > int(row.cost.credits) - 20, "%s: its credits, less one tick's income: %d" % [id, paid])
		check_eq([int(had.ore) - int(w.factions[0].stock.ore), int(had.timber) - int(w.factions[0].stock.timber)], [int(row.cost.ore), 0], "%s: its price" % id)
		var found := {}
		for i in 1200:
			w.step()
			for m in Finds13.machines(w, s.b):
				if String(m.def) == id:
					found = m
			if not found.is_empty():
				break
		if not check(not found.is_empty(), "%s stands in the bunker" % id):
			continue
		var unit := Floor11.find_unit(s.b, int(found.id))
		var to := S.add_floor(w, s.b)   # an empty one for each: no other vehicle in its bay
		do_cmd(w, 0, S.cmd(s.b, "understrike_order", {"bunker_unit_ids": [int(unit.id)], "order": "move", "floor_id": int(to.id), "target_x": 8.5, "target_y": 6.5}))
		var there := until(w, func(): return (to.get("vehicles", []) as Array).has(unit) and not unit.has("uorder"), 2500)
		check(there >= 0, "%s drives to another floor and parks: %s" % [id, str(unit.get("uorder", {}))])
	_books(w, "books")
	w.factions[1].faction_def = "human_b"
	check(w.preview_command({"type": "queue_unit", "issuer": 1, "building_id": int(s.b.id), "item": "a_g13_splitter"}) != "", "no other side builds one")
	var off := SimWorld.new_match(SimWorld.default_config().merged({"network13": true}, true))
	check(not SimWorld.Network13.Content13.unlocks(off, U.ENTRANCE).has("a_g13_splitter"), "none with the rule off")


# ---------------------------------------------------------------- working a find
func test_each_material_is_worked_and_the_books_hold() -> void:
	for material in ["ore", "quartz", "rare_metals", "exotics"]:
		var s := site(material)
		var w: SimWorld = s.w
		var full := int(s.find.left)
		var had := int(w.factions[0].stock.get(material, 0)) if not Refine13.KEYS.has(material) else 0
		var got := func() -> int: return Refine13.raw_of(w, s.b, material) if Refine13.KEYS.has(material) else int(w.factions[0].stock.get(material, 0)) - had
		if not _starts(s, material):
			continue
		check(near(s), "%s: on its place" % material)
		var per := int(C6.CYCLES[material][0])
		var bad := 0
		var first := -1
		for i in int(C6.CYCLES[material][1]) * 2 + 30:
			w.step()
			bad += int(int(s.find.left) + got.call() != full)
			if first < 0 and got.call() > 0:
				first = i + 1
				check_eq(got.call(), per, "%s: one load" % material)
		check_eq(bad, 0, "%s: before = after + left at every tick" % material)
		check(absi(first - int(C6.CYCLES[material][1])) <= 2 * C6.WORK_STEP, "%s: a cycle takes its time: %d" % [material, first])
		check_eq(got.call(), 2 * per, "%s: two cycles, two loads" % material)
		if material in ["ore", "rare_metals"]:
			check_eq(Stock13.stock_of(w, s.b, material), 2 * per, "%s: into this bunker's Storage" % material)
		_books(w, "%s: books" % material)
		s.find.left = per + 1 if per > 1 else 1
		var evs := S.run(w, int(C6.CYCLES[material][1]) * 2 + 30)
		check_eq([int(s.find.left), String(s.find.state), S.of_type(evs, "Find13WorkedOut").size(), s.find.job], [0, "worked_out", 1, {}], "%s: empty, said once, the machine is free" % material)
		check_eq(got.call(), 2 * per + (per + 1 if per > 1 else 1), "%s: the last load is what was left" % material)
		_say(w, work(s, {"yes": true}), "It is worked out.", "%s: no more" % material)
		check(not Finds13.works(w, int(s.unit.id)), "%s: free" % material)
		_books(w, "%s: books at the end" % material)


func test_a_stop_loses_and_makes_nothing() -> void:
	var s := site()
	var w: SimWorld = s.w
	var full := int(s.find.left)
	_say(w, stop(s), "No machine works here.", "nobody there")
	if not _starts(s, "quartz"):
		return
	S.run(w, 290)
	do_cmd(w, 0, stop(s))
	S.run(w, 40)
	check_eq([int(s.find.left), Refine13.raw_of(w, s.b, "quartz"), s.find.job, s.unit.has("uorder")], [full, 0, {}, false], "a broken-off cycle leaves the rock as it was")
	check(near(s), "it stands where it stopped")
	do_cmd(w, 0, work(s))
	S.run(w, 340)
	check_eq([int(s.find.left), Refine13.raw_of(w, s.b, "quartz")], [full - 8, 8], "and the next one is a whole one")
	do_cmd(w, 0, work(s, {"vehicle_id": int(s.unit.id)})) if w.preview_command(work(s)) == "" else null
	_say(w, work(s), "This machine already works here.", "twice")
	var second := machine(w, s.b, s.floor, "a_g13_splitter")
	_say(w, work(s, {"vehicle_id": int(second.id)}), "Another machine works it.", "a second one")


func test_an_order_of_the_player_ends_the_work_and_nothing_else_moves_it() -> void:
	var s := site()
	var w: SimWorld = s.w
	if not _starts(s, "quartz"):
		return
	S.run(w, 40)   # it rolls the last bit up to its place
	var spot: Vector2 = s.unit.ufp
	S.run(w, 1000)
	check(spot.distance_to(s.unit.ufp) < 0.01, "nothing drives a working machine off: %s" % str(s.unit.ufp))
	check(Network13.busy(w, int(s.unit.id)), "it is busy")
	do_cmd(w, 0, S.cmd(s.b, "understrike_order", {"bunker_unit_ids": [int(s.unit.id)], "order": "move", "floor_id": int(s.floor.id), "target_x": 8.5, "target_y": 6.5}))
	var raw := Refine13.raw_of(w, s.b, "quartz")
	check_eq([s.find.job, S.of_type(w.events, "Find13Paused").size()], [{}, 0], "ordered away: the work is over, and no message tells the player what they did")
	S.run(w, 700)
	check_eq(Refine13.raw_of(w, s.b, "quartz"), raw, "and nothing comes any more")
	check(not near(s), "it drove off")
	do_cmd(w, 0, work(s))
	S.run(w, 15)
	check_eq(String(s.find.job.get("phase", "")), "drive", "on its way back")
	do_cmd(w, 0, S.cmd(s.b, "understrike_order", {"bunker_unit_ids": [int(s.unit.id)], "order": "move", "floor_id": int(s.store.id), "target_x": 8.5, "target_y": 6.5}))
	check_eq(s.find.job, {}, "also on the way")
	check(until(w, func(): return (s.store.get("vehicles", []) as Array).has(s.unit) and not s.unit.has("uorder"), 2500) >= 0, "it goes where the player sent it")
	check(not s.unit.has("uorder") and Refine13.raw_of(w, s.b, "quartz") == raw, "and stays there")


## Contract X8: a full floor with bays, a full Storage and civil floors with none, each reached from its own floor and through the lift.
func test_on_every_floor_type_on_the_floor_and_through_the_lift() -> void:
	for type in ["", "workshop", "security", "storage", "residential", "life_support", "commons", "hydroponics"]:
		for material in ["quartz", "exotics"]:
			var s := site(material)
			var w: SimWorld = s.w
			var other: Dictionary = s.b.understrike_floors.filter(func(f): return f != s.floor and f != s.store)[0]
			if type != "":
				var small: String = type if type in ["workshop", "security", "storage"] else "utility"
				s.floor.room = {"id": w._new_id(), "type": small, "remaining_ticks": 0, "full13": type}
			(s.floor.get("vehicles", []) as Array).erase(s.unit)
			if not other.has("vehicles"):
				other.vehicles = []
			other.vehicles.append(s.unit)
			s.unit.ufp = Vector2(8, 6)
			var what := "%s, %s" % [type if type != "" else "empty hall", material]
			if Finds13.place_error(s.floor, Rect2i(s.find.at, C6.size_of(String(s.find.kind)))) != "" and not type in ["", "workshop"]:
				pass   # its works stand already: the back rooms never took this place in the game
			if not _starts(s, what, 3000):
				continue
			check((s.floor.vehicles as Array).has(s.unit) and near(s), "%s: it came through the lift" % what)
			S.run(w, int(C6.CYCLES[material][1]) + 30)
			check(at_work(s) and Refine13.raw_of(w, s.b, material) == int(C6.CYCLES[material][0]), "%s: it works there and is not sent off" % what)
			do_cmd(w, 0, stop(s))
			S.run(w, 5)
			do_cmd(w, 0, work(s, {"yes": true}))
			check(until(w, func(): return at_work(s), 100) >= 0, "%s: and again from where it stands" % what)
			_books(w, what)


func test_the_way_in_is_straight_through_the_door() -> void:
	for x in C6.PLACES.find_chamber:
		var s := S.scene()
		var w: SimWorld = s.w
		s.floor = S.sound_floor(w, s.b)
		var find := S.put(w, s.b, s.floor, "quartz_vein")
		find.at = Vector2i(int(x), int(find.at.y))
		Finds13._know(w, 0, find)
		w.cfg.instant_build = true
		do_cmd(w, 0, S.cmd(s.b, "find13_open", {"find_id": int(find.id)}))
		until(w, func(): return String(find.state) == "open", 60)
		w.cfg.erase("instant_build")
		find.identity[0] = 2
		s.find = find
		s.unit = machine(w, s.b, s.floor, "a_g13_splitter")
		do_cmd(w, 0, work(s))
		var slant := 0.0
		for i in 900:
			if at_work(s):
				break
			w.step()
			if (s.unit.ufp as Vector2).y < 0.2:
				slant = maxf(slant, absf((s.unit.ufp as Vector2).x - goal(s).x))
		check(at_work(s) and slant < 0.05, "place %d: %.2f tiles off the door's axis, %s" % [x, slant, str(s.find.job)])


func test_the_way_in_is_straight_after_the_lift_too() -> void:
	for x in [2, 7]:
		var s := S.scene()
		var w: SimWorld = s.w
		s.floor = S.sound_floor(w, s.b)
		s.find = S.put(w, s.b, s.floor, "quartz_vein")
		s.find.at = Vector2i(x, int(s.find.at.y))
		Finds13._know(w, 0, s.find)
		w.cfg.instant_build = true
		do_cmd(w, 0, S.cmd(s.b, "find13_open", {"find_id": int(s.find.id)}))
		until(w, func(): return String(s.find.state) == "open", 60)
		w.cfg.erase("instant_build")
		s.find.identity[0] = 2
		s.unit = machine(w, s.b, s.b.understrike_floors.filter(func(f): return f != s.floor)[0], "a_g13_splitter")
		do_cmd(w, 0, work(s))
		var slant := 0.0
		for i in 3000:
			if at_work(s):
				break
			w.step()
			if (s.floor.get("vehicles", []) as Array).has(s.unit) and (s.unit.ufp as Vector2).y < 0.2:
				slant = maxf(slant, absf((s.unit.ufp as Vector2).x - goal(s).x))
		check(at_work(s) and slant < 0.05, "place %d: %.2f tiles off the door's axis, %s" % [x, slant, str(s.find.job)])


func test_a_shut_way_a_raid_and_a_dark_bunker_only_pause() -> void:
	var s := site()
	var w: SimWorld = s.w
	if not _starts(s, "quartz"):
		return
	S.run(w, 100)
	var full := int(s.find.left) + Refine13.raw_of(w, s.b, "quartz")
	s.floor.raid = {"owner": 1, "strength": 1, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
	var evs := S.run(w, 15)
	check_eq(String(s.find.job.get("pause", "")), "Paused: secure this sector.", "a raid")
	check_eq(S.of_type(evs, "Find13Paused").size(), 1, "said once")
	var left := int(s.find.job.left)
	S.run(w, 100)
	check_eq(int(s.find.job.left), left, "the cycle waits")
	s.floor.erase("raid")
	S.run(w, 15)
	check_eq(String(s.find.job.pause), "", "it goes on")
	w.sys_state.power13[int(s.b.id)].on = false
	left = int(s.find.job.left)
	for i in 20:
		w.tick += 1
		Finds13.tick(w)
	check(String(s.find.job.pause).begins_with("Paused: no power in ") and int(s.find.job.left) == left, "a dark bunker: %s" % s.find.job.pause)
	w.sys_state.power13[int(s.b.id)].on = true
	check_eq(int(s.find.left) + Refine13.raw_of(w, s.b, "quartz"), full, "nothing lost, nothing made")
	s.unit.ufp = Vector2(6, 5)   # something drew it off its place
	S.run(w, 2)
	check_eq(String(s.find.job.phase), "drive", "off its place it does not work")
	check(until(w, func(): return near(s), 900) >= 0, "and it drives back by itself")


func test_a_lost_machine_a_capture_and_a_dead_bunker_end_the_job() -> void:
	for how in ["unit", "capture", "entrance", "fill"]:
		var s := site()
		var w: SimWorld = s.w
		if not _starts(s, how):
			continue
		S.run(w, 350)
		var before := int(s.find.left)
		match how:
			"unit":
				(s.floor.vehicles as Array).erase(s.unit)
			"capture":
				w.factions[1].faction_def = "human_b"
				s.b.owner = 1
			"entrance":
				w.destroy(int(s.b.id), "test", 1)
			"fill":
				_say(w, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": int(s.find.work_id)}), "Move everyone out of it first.", "not over its head")
				continue
		S.run(w, 25)
		if how == "entrance":
			check(not w.sys_state.finds13.finds.has(int(s.find.id)), "the find goes with its floor")
		else:
			check_eq([s.find.job, int(s.find.left)], [{}, before], "%s: over, the rest stays in the rock" % how)
		check(not Finds13.works(w, int(s.unit.id)), "%s: nobody is busy" % how)
		if how != "unit":
			_say(w, stop(s).merged({"issuer": 1}, true), "Only Modern Human bunkers can do this." if how == "capture" else "Not your building.", "%s: no order there" % how)


## Loss of its floor or of the bunker, on the way and in a cycle: nothing vanishes from the books or is there twice, and a save goes on the same.
func test_a_lost_floor_and_a_lost_bunker_during_the_work() -> void:
	for how in ["floor", "capture", "entrance"]:
		for when in ["way", "work"]:
			var s := site()
			var w: SimWorld = s.w
			var what := "%s, %s" % [how, when]
			if when == "work":
				if not _starts(s, what):
					continue
				S.run(w, 700)
			else:
				do_cmd(w, 0, work(s))
				S.run(w, 5)
			var left := int(s.find.left)
			var raw := Refine13.raw_of(w, s.b, "quartz")
			match how:
				"floor": s.floor.raid = {"owner": 1, "strength": 8, "pressure": 15, "approach": s.b.cell, "opens_at": w.tick}
				"capture": s.b.owner = 1
				"entrance": w.destroy(int(s.b.id), "test", 1)
			var twin := S.reloaded(w)
			for part in [30, 600]:
				for one in [w, twin]:
					S.run(one, part)
				check_eq(twin.state_hash(), w.state_hash(), "%s: the save goes on the same" % what)
				_books(w, what)
			if how != "entrance":
				var pile: Dictionary = w.sys_state.refine13.get(int(s.b.id), {})
				if how == "capture":   # frozen for the side that lost it, nothing for the new one
					check_eq(Refine13.raw_of(w, s.b, "quartz"), 0, "%s: not the new owner's" % what)
					pile = {"raw": pile.get("held", {})}
				check_eq([int(s.find.left), int(pile.get("raw", {}).get("quartz", 0))], [left, raw], "%s: not one tonne more or less" % what)
			if how == "floor":
				check(s.floor.has("occupied_by"), "%s: the floor is lost" % what)


func test_a_find_in_a_link_is_worked_from_the_portal() -> void:
	var s := S.scene({}, 1)
	var w: SimWorld = s.w
	var far := {}
	for ring in [10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(s.b.cell, 3, ring):
			if far.is_empty() and absi(cell.x - s.b.cell.x) + absi(cell.y - s.b.cell.y) >= 10 and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				far = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	var pa := Links13.build_portal_now(w, s.b, s.b.understrike_floors[0], 7)
	var pb := Links13.build_portal_now(w, far, far.understrike_floors[0], 7)
	var link := Links13._new_link(w, s.b, pa, pb)
	link.state = "open"
	link.erase("bore")
	S.clear(w)
	s.find = Finds13.make(w, {"where": "link", "bunker": int(s.b.id), "floor_id": -1, "link_id": int(link.id)}, "quartz_vein", 3)
	Finds13._know(w, 0, s.find)
	s.find.identity[0] = 2
	s.find.state = "open"
	for end in [s.b, far]:
		var hall: Dictionary = end.understrike_floors[0]
		var one := {"w": w, "b": end, "find": s.find, "unit": machine(w, end, hall, "a_g13_splitter")}
		var pid := pa if end == s.b else pb
		do_cmd(w, 0, work(one))
		if not check(until(w, func(): return at_work(one), 1500) >= 0, "at the eye: %s %s" % [str(s.find.job), str(one.unit.get("uorder", {}))]):
			return
		check((one.unit.ufp as Vector2).distance_to(Links13.eye(w, pid)) <= C6.WORK_REACH, "it stands at the eye")
		check_eq(int(s.find.bunker), int(end.id), "worked from this end")
		var before := int(s.find.left)
		S.run(w, 330)
		check_eq([before - int(s.find.left), Refine13.raw_of(w, end, "quartz")], [8, 8], "its rock comes to this bunker")
		do_cmd(w, 0, stop(one))
		S.run(w, 600)
		check((one.unit.ufp as Vector2).distance_to(Links13.eye(w, pid)) > 2.0, "it clears the mouth: %s" % str(one.unit.ufp))
		_books(w, "books")
	s.unit = far.understrike_floors[0].vehicles[-1]
	s.b = far
	if _starts(s, "again"):
		link.state = "broken"
		var evs := S.run(w, 30)
		check_eq([s.find.job, S.of_type(evs, "Find13Paused").map(func(e): return e.reason)], [{}, ["Stopped: the link is cut, the machine drives back."]], "a cut link ends it")


# ---------------------------------------------------------------- refusals
func test_the_refusals_in_order() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	s.floor = S.sound_floor(w, s.b)
	s.find = S.put(w, s.b, s.floor, "quartz_vein")
	s.unit = machine(w, s.b, s.b.understrike_floors.filter(func(f): return f != s.floor)[0], "a_g13_splitter")
	_say(w, work(s), "Nothing is known there.", "unknown")
	Finds13._know(w, 0, s.find)
	_say(w, work(s), "Open the find first.", "closed")
	s.find.state = "filled"
	_say(w, work(s), Finds13.GONE, "filled")
	s.find = opened(w, s.b, s.floor, "quartz_vein")
	s.find.identity[0] = 1
	_say(w, work(s), Finds13.NEEDS_LAB, "not proved")
	s.find.identity[0] = 2
	var cask := machine(w, s.b, s.b.understrike_floors[-1], "a_g13_cask")
	for bad in [int(cask.id), 999999, -1]:
		_say(w, work(s, {"vehicle_id": bad}), "This machine cannot work it: use a Quartz Splitter-Loader.", "wrong machine %d" % bad)
	var none := work(s)
	none.erase("vehicle_id")
	_say(w, none, "This machine cannot work it: use a Quartz Splitter-Loader.", "none named")
	_say(w, work(s, {"vehicle_id": str(s.unit.id)}), "This order is not valid.", "a text for a number")
	_say(w, work(s, {"yes": 1}), "This order is not valid.", "a number for a yes")
	_say(w, work(s), "", "a good order")
	var before := w.state_hash()
	w.preview_command(work(s))
	Finds13.page(w, 0, int(s.b.id))
	check_eq(w.state_hash(), before, "asking changes nothing")
	for other in ["human_b", "machine", "human_a"]:
		w.factions[1].faction_def = other
		for owner in [0, 1]:
			s.b.owner = owner
			for c in [work(s, {"issuer": 1}), stop(s).merged({"issuer": 1}, true)]:
				_say(w, c, "Not your building." if owner == 0 else "Nothing is known there." if other == "human_a" else "Only Modern Human bunkers can do this.", "%s by %s, bunker of side %d" % [c.type, other, owner])
	s.b.owner = 0
	for kind in C6.KINDS:
		if C6.machine_of(kind) == "" and not kind in ["cavern"]:
			s.find.kind = kind
			_say(w, work(s), "There is nothing to mine here.", kind)


func test_a_rare_find_needs_a_real_yes_every_time() -> void:
	var s := site("exotics")
	var w: SimWorld = s.w
	_say(w, work(s, {"vehicle_id": int(machine(w, s.b, s.store, "a_g13_splitter").id)}), "This machine cannot work it: use a Cask Carrier.", "its own machine")
	_say(w, work(s), Finds13.CONFIRM, "no yes")
	_say(w, work(s, {"yes": false}), Finds13.CONFIRM, "a no")
	for bad in [1, "true", null]:
		check(w.preview_command(work(s, {"yes": bad})) != "", "yes: %s" % str(bad))
	w.submit(work(s))
	S.run(w, 3)
	check_eq(s.find.job, {}, "nothing begins without it")
	_say(w, work(s, {"yes": true}), "", "yes")
	var page: Dictionary = Finds13.page(w, 0, int(s.b.id))[0]
	check_eq([String(page.confirm), String(page.machine), page.machines.filter(func(m): return int(m.id) == int(s.unit.id)).size()], [Finds13.CONFIRM, "Cask Carrier", 1], "the page asks for it")
	if _starts(s, "exotics"):
		do_cmd(w, 0, stop(s))
		_say(w, work(s), Finds13.CONFIRM, "and asks again the next time")


func test_the_page_and_the_chamber() -> void:
	var s := site()
	var w: SimWorld = s.w
	var row: Dictionary = Finds13.page(w, 0, int(s.b.id))[0]
	check_eq([row.job, row.machine, row.orders.find13_work, row.orders.find13_stop], [{}, "Quartz Splitter-Loader", "", "No machine works here."], "waiting for a machine")
	check_eq(Finds13.chamber(w, 0, int(s.floor.id)).work_at, goal(s), "where it will stand")
	do_cmd(w, 0, work(s))
	row = Finds13.page(w, 0, int(s.b.id))[0]
	check_eq([row.job.phase, row.job.unit, row.job.seconds, row.orders.find13_work, row.orders.find13_stop], ["drive", int(s.unit.id), -1, "This machine already works here.", ""], "on its way")
	until(w, func(): return at_work(s), 1500)
	S.run(w, 160)
	row = Finds13.page(w, 0, int(s.b.id))[0]
	check(row.job.phase == "work" and int(row.job.percent) in range(45, 60) and int(row.job.seconds) in range(6, 10), "half a cycle: %s" % str(row.job))
	check_eq(Finds13.machines(w, s.b)[0].find_id, int(s.find.id), "the machine list knows its find")


# ---------------------------------------------------------------- saves, cost
func test_saves_on_the_way_and_in_a_cycle_run_on_the_same() -> void:
	for ticks in [20, 200, 700]:
		var s := site()
		var w: SimWorld = s.w
		(s.floor.vehicles as Array).erase(s.unit)
		var other: Dictionary = s.b.understrike_floors.filter(func(f): return f != s.floor and f != s.store)[0]
		if not other.has("vehicles"):
			other.vehicles = []
		other.vehicles.append(s.unit)
		s.unit.ufp = Vector2(8, 6)
		do_cmd(w, 0, work(s))
		S.run(w, ticks)
		var copy := S.reloaded(w)
		check_eq(copy.state_hash(), w.state_hash(), "%d ticks in: the save holds the same world" % ticks)
		for one in [w, copy]:
			S.run(one, 2000)
		check_eq(copy.state_hash(), w.state_hash(), "%d ticks in: equal 2000 ticks later" % ticks)
		check(Refine13.raw_of(w, s.b, "quartz") > 0, "and it worked meanwhile")


func test_tick_cost_with_ten_bunkers_at_work() -> void:
	var s := S.scene({}, 3)
	var w: SimWorld = s.w
	for i in 9:
		S.bunker(w, 0, 3)
	S.run(w, 25)
	S.clear(w)
	w.factions[0].credits = 400000
	var sites: Array = []
	for id in Finds13._sorted(w.sys_state.network13.bunkers):
		var b: Dictionary = w.entities[id]
		var floor := S.sound_floor(w, b)
		var next := S.add_floor(w, b)
		R.storage(w, next, true)
		T.people(w, b, 30)
		var one := {"w": w, "b": b, "floor": floor}
		one.find = opened(w, b, floor, "quartz_vein")
		one.unit = machine(w, b, floor, "a_g13_splitter")
		one.store = next
		one.work = R.refinery(w, b, R.free_floor(w, b))
		Refine13.add_raw(w, b, "quartz", 4000)
		do_cmd(w, 0, work(one))
		sites.append(one)
	for i in 900:
		w.sys_state.power13[int(sites[i % 10].b.id)].on = true
		w.step()
	var busy := sites.filter(func(one): return at_work(one)).size()
	var plants := sites.filter(func(one): return int(w.sys_state.refine13[int(one.b.id)].plants.get(int(one.work.get("id", -1)), {}).get("batch", 0)) > 0).size()
	check(busy >= 8 and plants >= 8, "%d finds and %d refineries at work" % [busy, plants])
	var best := 1 << 40
	for batch in 8:
		var t0 := Time.get_ticks_usec()
		for i in 100:
			w.tick += 1
			Finds13.tick(w)
			Refine13.tick(w)
		best = mini(best, Time.get_ticks_usec() - t0)
	print("    finds13 + refine13 tick, %d finds, %d refineries: %.1f us on average" % [busy, plants, best / 100.0])
	check(best / 100.0 < 200.0, "under 0.2 ms a tick: %.1f us" % (best / 100.0))
