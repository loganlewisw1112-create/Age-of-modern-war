extends "res://tests/rail13_base.gd"
## G13 slice 7, the surface half of TPL-02: base templates. The match runs: a template is looked at, turned, placed and built by crews, and what stands, what was
## paid and what the player is told is compared with the rules of the game itself (Construction, Fortify, the cancel order).

const SaveSystem = preload("res://sim/save_system.gd")
const T := preload("res://sim/systems/template13.gd")
const CS7 := preload("res://sim/systems/content13_s7.gd")
const Fortify := preload("res://sim/systems/fortify.gd")
const Foot13 := preload("res://sim/systems/foot13.gd")
const HUMANS := {"sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": false}]}
const YARD := "works_yard"
const FORT := "ring_fort"

var log: Array = []   # the Template13 events since the world was made


## Grass, everything explored, a Barracks, a Motor Pool when asked, a bunker entrance with room around it. The entrance is `door`.
func _new(extra := {}, pool := false) -> SimWorld:
	log = []
	var w := _world(({"design13": true} as Dictionary).merged(HUMANS).merged(extra, true))
	w.factions[0].stock.salvage = 50000
	for id in w.entities.keys():
		if w.entities[id].kind == "resource":
			w.entities.erase(id)   # each test lays its own
	w.fog[0].explored.fill(1)
	w.step()
	var hq: Vector2i = w.buildings_of(0, "hq")[0].cell
	_put(w, "barracks", hq + Vector2i(-5, 0))
	if pool:
		_put(w, "motor_pool", hq + Vector2i(-5, 5))
	w.step()
	return w


func _put(w: SimWorld, def: String, near: Vector2i, owner := 0, built := true) -> Dictionary:
	for ring in range(0, 12):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var c := near + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and Rect2i(Vector2i(2, 2), Vector2i(int(w.map.w) - 4, int(w.map.h) - 4)).encloses(Rect2i(c, Foot13.of_def(Content.building(def)))) \
						and not w.entities.values().any(func(b): return b.kind == "building" and Foot13.overlaps(b, c, Foot13.of_def(Content.building(def)))):
					return w.entities[w.spawn_building(def, owner, c, built)]
	check(false, "a place for %s" % def)
	return {}


## An entrance with `room` free tiles around it, near the headquarters.
func _door(w: SimWorld, room := 17) -> Dictionary:
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for ring in range(6, 60):
		for c in Construction.ring_cells(hq.cell, int(hq.size), ring):
			var area := Rect2i(c, Vector2i(3, 3)).grow(room)
			if not Rect2i(0, 0, int(w.map.w), int(w.map.h)).encloses(area):
				continue
			if w.entities.values().any(func(b): return b.kind == "building" and Foot13.rect(b).intersects(area)):
				continue
			var e: Dictionary = w.entities[w.spawn_building(T.ENTRANCE, 0, c, true)]
			w.step()
			return e
	check(false, "a place for the entrance")
	return {}


## Takes a building away without rubble or wreck.
func _remove(w: SimWorld, id: int) -> void:
	var first := int(w.next_id)
	w.destroy(id, "test", 1)
	for i in range(first, int(w.next_id)):
		w.entities.erase(i)
	w.step()


func _crew(w: SimWorld, n: int, at: Vector2) -> Array:
	var out: Array = []
	for i in n:
		out.append(w.spawn_unit("engineer", 0, at + Vector2(i, 0)))
	return out


func _mid(e: Dictionary) -> Vector2i:
	return Foot13.rect(e).get_center()


## The corner of a template whose middle lies on `mid`.
func _origin(template: String, rot: int, mid: Vector2i) -> Vector2i:
	return mid - T.plan(template, rot).middle


func _do(w: SimWorld, cmd: Dictionary, fid := 0) -> String:
	var why := rejected_reason(do_cmd(w, fid, cmd))
	_note(w)
	return why


func _place(w: SimWorld, template: String, origin: Vector2i, rot: int, crew: Array, skip := []) -> String:
	return _do(w, {"type": "template13_place", "template": template, "origin": origin, "rot": rot, "unit_ids": crew, "skip": skip})


func _cancel(w: SimWorld, id: int, undo: bool) -> String:
	return _do(w, {"type": "template13_cancel", "job_id": id, "undo": undo})


func _note(w: SimWorld) -> void:
	for ev in w.events:
		if String(ev.type).begins_with("Template13"):
			log.append(ev)


func _events(type: String) -> Array:
	return log.filter(func(ev): return ev.type == "Template13" + type)


func _go(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()
		_note(w)


## Runs until `f` is true; false when n ticks were not enough.
func _until(w: SimWorld, f: Callable, n := 6000) -> bool:
	for i in n:
		if f.call():
			return true
		w.step()
		_note(w)
	return f.call()


func _job(w: SimWorld) -> Dictionary:
	var all := T.jobs(w, 0)
	return all[0] if not all.is_empty() else {}


func _part(c: Dictionary, n: int) -> Dictionary:
	return c.parts[n - 1]


func _purse(w: SimWorld) -> Dictionary:
	var out := {"credits": int(w.factions[0].credits)}
	for k in ["salvage", "ore", "timber"]:
		out[k] = int(w.factions[0].stock.get(k, 0))
	return out


func _less(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k in a:
		if int(a[k]) != int(b[k]):
			out[k] = int(a[k]) - int(b[k])
	return out


# ================================================================ the tables
func test_the_templates_themselves() -> void:
	Content.load_all()
	var want := {YARD: {"size": Vector2i(14, 12), "credits": 2350, "salvage": 1060, "ore": 260, "power": 85, "count": 8},
		FORT: {"size": Vector2i(15, 15), "credits": 2630, "salvage": 1080, "ore": 140, "power": 60, "count": 57}}
	check_eq(CS7.TEMPLATES.keys(), [YARD, FORT], "two templates")
	for id in want:
		for rot in 4:
			var name := "%s turned %d" % [id, rot]
			var pl := T.plan(id, rot)
			var size: Vector2i = want[id].size
			check_eq(pl.size, size if rot % 2 == 0 else Vector2i(size.y, size.x), "%s: size" % name)
			check_eq(pl.parts.size(), want[id].count, "%s: parts" % name)
			var sum := {"credits": 0, "salvage": 0, "ore": 0, "power": 0}
			var lane := {}
			var taken := {}
			for l in pl.lanes:
				check(Rect2i(Vector2i.ZERO, pl.size).encloses(l), "%s: lane inside" % name)
				check(mini(l.size.x, l.size.y) >= 2, "%s: two tiles wide" % name)
				for c in Foot13.tiles_at(l.position, l.size):
					lane[c] = true
			for p in pl.parts:
				var d := Content.building(p.def)
				check(not d.is_empty() and String(d.faction) == "human_a" and bool(d.buildable), "%s: %s can be built" % [name, p.def])
				check(Rect2i(Vector2i.ZERO, pl.size).encloses(p.at), "%s: part %d inside" % [name, p.n])
				for k in ["credits", "salvage", "ore"]:
					sum[k] += int(d.cost.get(k, 0))
				sum.power += int(d.get("power", 0))
				for c in Foot13.tiles_at(p.at.position, p.at.size):
					check(not taken.has(c), "%s: part %d stands alone" % [name, p.n])
					check(not lane.has(c) or Fortify.kind_of(p.def) == "gate", "%s: part %d is not on a road" % [name, p.n])
					taken[c] = true
				if not Fortify.kind_of(p.def) in ["wall", "tower"]:
					check(Foot13.tiles_at(p.at.position - Vector2i.ONE, p.at.size + Vector2i(2, 2)).any(func(c): return lane.has(c) \
						and (c.x >= p.at.position.x and c.x < p.at.end.x or c.y >= p.at.position.y and c.y < p.at.end.y)), "%s: part %d is on a road" % [name, p.n])
			for k in sum:
				check_eq(sum[k], want[id][k], "%s: %s" % [name, k])
		check_eq(T.plan(id, 4), {}, "four sides")
		check_eq(T.plan(id, -1), {}, "four sides")
	check_eq(T.plan("castle", 0), {}, "unknown")


func test_the_list() -> void:
	var w := _new()
	var rows := T.list(w, 0)
	check_eq(rows.map(func(r): return r.id), [YARD, FORT], "both")
	var cost := {}
	var seconds := 0
	for p in T.plan(YARD, 0).parts:
		seconds += ceili(float(Content.building(p.def).build_time) * w.econ("build_time_mult"))
		for k in w.cost_of(0, p.def):
			if int(w.cost_of(0, p.def)[k]) > 0:
				cost[k] = int(cost.get(k, 0)) + int(w.cost_of(0, p.def)[k])
	check_eq(rows[0].cost, cost, "whole price")
	check_eq(rows[0].seconds, seconds, "whole time")
	check_eq([rows[0].name, rows[0].parts, rows[0].power, rows[0].size, rows[0].entrance, rows[1].entrance], ["Works Yard", 8, 85, [14, 12], false, true], "row")
	check_eq(T.list(w, 1), [], "nothing for the Machine")


# ================================================================ building
func test_a_works_yard_is_built_as_normal_construction() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var crew := _crew(w, 3, Vector2(_mid(door)) + Vector2(-1, -4))
	var c := T.check(w, 0, YARD, origin, 0, [])
	check_eq([c.why, c.lanes_ok, c.ready, c.blocked, c.missing], ["", true, 8, 0, ""], "it fits")
	check_eq(c.parts.map(func(p): return p.state), ["ready", "ready", "ready", "ready", "later", "later", "ready", "ready"], "what comes at once")
	check_eq(_part(c, 5).why, "Requires a completed Motor Pool first.", "the Refinery waits for the Motor Pool")
	var before := _purse(w)
	check_eq(_place(w, YARD, origin, 0, crew), "", "placed")
	check_eq(_events("Placed").size(), 1, "one order")
	check_eq(_events("Placed")[0].cost, c.cost, "the price of the preview")
	var begun: Array = []
	var paid := {}
	var refinery_at := -1
	var pool_done := -1
	for i in 9000:
		for ev in w.events:   # from the tick of the order on
			if ev.type == "ConstructionStarted":
				begun.append(ev.def)
				if ev.def == "refinery":
					refinery_at = w.tick
				check(w.entities[ev.building_id].paid.credits == int(w.cost_of(0, ev.def).credits), "%s paid at its start" % ev.def)
			elif ev.type == "ConstructionCompleted" and ev.def == "motor_pool":
				pool_done = w.tick
			elif ev.type == "LedgerChanged" and ev.faction == 0 and String(ev.cause).begins_with("build:"):
				for k in ev.delta:
					paid[k] = int(paid.get(k, 0)) - int(ev.delta[k])
			check(ev.type != "LineSegmentSkipped" and ev.type != "LineFinished", "no words of a wall line")
		if not _events("Done").is_empty():
			break
		w.step()
		_note(w)
	begun.sort()
	check_eq(begun, ["a_repair_bay", "depot", "generator", "generator", "guard_tower", "guard_tower", "motor_pool", "refinery"], "everything begun once")
	check(pool_done > 0 and refinery_at >= pool_done, "the Refinery (%d) after the Motor Pool (%d)" % [refinery_at, pool_done])
	for p in c.parts:
		check(w.buildings_of(0, p.def).any(func(b): return b.cell == p.cell and b.built), "%s stands where the preview showed it" % p.words)
	if check_eq(_events("Done").size(), 1, "told once"):
		check_eq([_events("Done")[0].built, _events("Done")[0].lost, _events("Done")[0].skipped, _events("Done")[0].cancelled], [8, 0, [], false], "all of it")
	check_eq(paid, c.cost, "paid what the preview said")
	check(not crew.any(func(id): return w.entities[id].has("fort_line")), "the crews are free")
	check_eq(w.sys_state.fortify.lines, [], "nothing left over")
	check(_events("Waits").all(func(ev): return ev.kind == "need"), "it waited only for the Motor Pool: %s" % [_events("Waits")])
	check_eq(int(before.credits) - int(c.cost.credits) <= int(w.factions[0].credits), true, "nothing else was paid")


func test_a_ring_fort_closes_around_the_entrance() -> void:
	var w := _new({}, true)
	var door := _door(w)
	var crew := _crew(w, 4, Vector2(_mid(door)) + Vector2(-1, -4))
	for rot in 4:
		var c0 := T.check(w, 0, FORT, _origin(FORT, rot, _mid(door)), rot, [])
		check_eq([c0.why, c0.lanes_ok, c0.blocked], ["", true, 0], "turned %d" % rot)
	var origin := _origin(FORT, 1, _mid(door))
	check_eq(_place(w, FORT, origin, 1, crew), "", "placed")
	check(_until(w, func(): return not _events("Done").is_empty(), 12000), "built in time")
	check_eq(_events("Done")[0].built, 57, "all parts")
	var tank := w.spawn_unit("mbt", 0, Vector2(_mid(door)) + Vector2(0.5, -4.5))
	w.step()
	w.submit({"type": "move", "issuer": 0, "unit_ids": [tank], "target": Vector2(origin) + Vector2(-3.5, 7.5)})
	check(_until(w, func(): return Vector2(w.entities[tank].pos).distance_to(Vector2(origin) + Vector2(-3.5, 7.5)) < 2.0, 1200), "a tank drives out through the gate")
	check(not Understrike._infantry_exits(w, door).is_empty() and Understrike._lift_positions(w, door, true).size() >= 10, "the entrance is open")
	# the guns stand in the wall because a wall stops their fire
	var foe := {"kind": "unit", "id": -5, "owner": 1, "pos": Vector2.ZERO}
	for b in w.buildings_of(0):
		if not String(b.def).begins_with("a_t7_"):
			continue
		var outward := Vector2(-6, 0) if b.cell.x == origin.x else Vector2(6, 0)
		foe.pos = Vector2(b.pos) + outward
		check(not Fortify.fire_blocked(w, b, foe), "%s fires out" % b.def)
		var behind: Dictionary = b.duplicate()
		behind.pos = Vector2(origin.x + 1.5, origin.y + 3.5) if outward.x < 0.0 else Vector2(origin.x + 13.5, origin.y + 3.5)
		foe.pos = behind.pos + outward
		check(Fortify.fire_blocked(w, behind, foe), "behind a piece of wall it could not")


# ================================================================ the preview
func test_reading_changes_nothing() -> void:
	var w := _new()
	var door := _door(w)
	var h := w.state_hash()
	var had: bool = w.sys_state.has("fortify")
	T.list(w, 0)
	T.sites(w, 0, YARD, _mid(door))
	T.sites(w, 0, FORT, _mid(door))
	T.check(w, 0, YARD, _origin(YARD, 2, _mid(door)), 2, [3])
	T.jobs(w, 0)
	check_eq(w.preview_command({"type": "template13_place", "issuer": 0, "template": YARD, "origin": _origin(YARD, 0, _mid(door)), "rot": 0, "unit_ids": _crew(w, 1, Vector2(9, 9)), "skip": []}), "", "allowed")
	w.entities.erase(w.next_id - 1)
	w.next_id -= 1
	check_eq(w.state_hash(), h, "same state")
	check_eq(w.sys_state.has("fortify"), had, "no key")


func test_every_reason() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var at := origin + Vector2i(4, 8)   # part 1, a Generator
	var mw := int(w.map.w)
	for row in [[Terrain.ROAD, "Cannot build on a road, bridge or ford."], [Terrain.WATER, "Cannot build on water."], [Terrain.RIDGE, "Cannot build on a ridge."],
			[Terrain.FOREST, "Cannot build in dense forest."], [Terrain.CRATER, "Terrain is not buildable here."]]:
		w.map.terrain[at.y * mw + at.x + 1] = row[0]
		var c := T.check(w, 0, YARD, origin, 0, [])
		check_eq([_part(c, 1).state, _part(c, 1).why, c.blocked, c.why], ["no", row[1], 1, ""], "terrain %d" % row[0])
		check_eq(Construction.placement_error(w, 0, "generator", at), row[1], "the words of the game")
		check(not c.cost.is_empty() and c.cost.credits == 2350 - 250, "a blocked part costs nothing")
		w.map.terrain[at.y * mw + at.x + 1] = Terrain.GRASS
	var ore := w.spawn_resource("ore", 500, Vector2(at) + Vector2(0.5, 1.5))
	w.step()
	check_eq(_part(T.check(w, 0, YARD, origin, 0, []), 1).why, "Blocked by a resource deposit.", "deposit")
	w.entities.erase(ore)
	var hut := w.spawn_building("depot", 0, at + Vector2i(1, 1), true)
	w.step()
	check_eq(_part(T.check(w, 0, YARD, origin, 0, []), 1).why, "Blocked by another building.", "building")
	_remove(w, hut)
	w.fog[0].explored[at.y * mw + at.x] = 0
	check_eq(_part(T.check(w, 0, YARD, origin, 0, []), 1).why, "That area has not been explored yet.", "unexplored")
	w.fog[0].explored[at.y * mw + at.x] = 1
	w.factions[0].stage = 7
	var young := T.check(w, 0, FORT, _origin(FORT, 0, _mid(door)), 0, [])
	check_eq([_part(young, 4).state, _part(young, 4).why], ["no", Construction.placement_error(w, 0, "a_t7_autocannon", origin)], "stage")
	w.factions[0].stage = 10
	# nothing that needs a missing building
	var none := T.check(w, 0, YARD, origin, 0, [4])
	check_eq([_part(none, 4).state, _part(none, 5).state, _part(none, 5).why, none.blocked], ["skip", "no", "Requires a completed Motor Pool first.", 2], "without the Motor Pool")
	check_eq(none.power, 85 + 40 + 30 + 25, "their power is not counted")
	var pool := _put(w, "motor_pool", w.buildings_of(0, "hq")[0].cell + Vector2i(-5, 6), 0, false)
	w.step()
	check_eq(_part(T.check(w, 0, YARD, origin, 0, [4]), 5).state, "later", "one is being built elsewhere")
	_remove(w, int(pool.id))
	# units: said when the side sees them
	var truck := w.spawn_unit("mbt", 0, Vector2(at) + Vector2(0.5, 0.5))
	w.step()
	var c := T.check(w, 0, YARD, origin, 0, [])
	check(_part(c, 1).state == "later" and _part(c, 1).why.contains("stands in the way: move it."), "a tank in the way: %s" % _part(c, 1))
	w.entities.erase(truck)
	w.step()
	# far from the base, off the map, wrong numbers
	var far := Vector2i(int(w.map.w) - 20, int(w.map.h) - 20)
	c = T.check(w, 0, YARD, far, 0, [])
	check_eq([c.why, c.ready, c.blocked], ["Too far from your base (build within 20 tiles of a friendly building).", 0, 8], "too far")
	check_eq(T.check(w, 0, YARD, Vector2i(-3, -3), 0, []).parts[4].why, "Outside the map.", "off the map")
	check_eq(T.check(w, 0, YARD, origin, 7, []).why, "A template can be turned to four sides only.", "turning")
	check_eq(T.check(w, 0, YARD, origin, 0, [9]).why, "This template has no part 9.", "part")
	check_eq(T.check(w, 0, YARD, origin, 0, [1, 2, 3, 4, 5, 6, 7, 8]).why, "Leave at least one building in.", "nothing")
	check_eq(T.check(w, 0, "castle", origin, 0, []).why, "Unknown template.", "unknown")
	w.factions[0].credits = 100
	c = T.check(w, 0, YARD, origin, 0, [])
	check_eq([c.missing, c.why], ["Need 2250 more credits.", ""], "money is told and does not forbid it")


## Every part of the preview says what the game's own rule says, on ground of every kind, when nothing is hidden.
func test_the_preview_and_the_rule_agree() -> void:
	var w := _new({}, true)
	var door := _door(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mid := _mid(door)
	for i in 160:
		var c := mid + Vector2i(rng.randi_range(-22, 22), rng.randi_range(-22, 22))
		if w.in_bounds(c) and not Construction.building_at_cell(w, c):
			w.map.terrain[c.y * int(w.map.w) + c.x] = [Terrain.ROAD, Terrain.WATER, Terrain.FOREST, Terrain.RIDGE, Terrain.CLIFF][i % 5]
	for i in 12:
		w.spawn_resource("ore", 100, Vector2(mid + Vector2i(rng.randi_range(-20, 20), rng.randi_range(-20, 20))) + Vector2(0.5, 0.5))
	w.step()
	var said := {}
	for i in 60:
		var rot := i % 4
		var o := mid + Vector2i(rng.randi_range(-30, 24), rng.randi_range(-30, 24))
		for p in T.check(w, 0, YARD, o, rot, []).parts:
			var rule := Construction.placement_error(w, 0, p.def, p.cell)
			if p.why.contains("bunker entrance"):
				check_eq(rule, "", "only the landing is stricter")
				continue
			said[rule] = true
			check_eq(p.state != "no", rule == "", "%s at %s: '%s' and '%s'" % [p.def, p.cell, p.why, rule])
			if rule.begins_with("Too far") or rule.begins_with("Outside"):
				check_eq(p.why, rule, "%s at %s" % [p.def, p.cell])
	check(said.size() >= 7, "seen: %s" % [said.keys()])


func test_the_fog_gives_nothing_away() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var at := origin + Vector2i(1, 0)   # the Refinery, at the far side
	w.fog[0].visible.fill(0)
	var plain := T.check(w, 0, YARD, origin, 0, [])
	var places := T.sites(w, 0, YARD, _mid(door))
	var foe := w.spawn_building("generator", 1, at, true)
	var tank := w.spawn_unit("mbt", 1, Vector2(origin) + Vector2(6.5, 1.5))   # on the Motor Pool's ground
	w.cache.clear()
	check_eq(T.check(w, 0, YARD, origin, 0, []), plain, "an enemy building and a tank nobody has seen")
	check_eq(T.sites(w, 0, YARD, _mid(door)), places, "nor in the places")
	check(Construction.placement_error(w, 0, "refinery", at).begins_with("Requires"), "the rule itself knows more")
	check_eq(T._rule_why(w, 0, "generator", at), "", "and is not repeated")
	w.memory[0][foe] = {"def": "generator", "kind": "building", "owner": 1, "pos": w.entities[foe].pos, "tick": w.tick}
	check_eq(_part(T.check(w, 0, YARD, origin, 0, []), 5).why, "Blocked by another building.", "seen once: remembered")
	w.entities.erase(foe)
	check_eq(_part(T.check(w, 0, YARD, origin, 0, []), 5).why, "Blocked by another building.", "gone unseen: still remembered")
	w.memory[0].erase(foe)
	w.fog[0].visible.fill(1)
	w.cache.clear()
	check(_part(T.check(w, 0, YARD, origin, 0, []), 4).why.contains("stands in the way."), "the tank, once it is seen: %s" % _part(T.check(w, 0, YARD, origin, 0, []), 4))
	w.entities.erase(tank)
	# unexplored ground: one answer, whatever lies there
	w.fog[0].explored[at.y * int(w.map.w) + at.x] = 0
	var dark := T.check(w, 0, YARD, origin, 0, [])
	check_eq(_part(dark, 5).why, "That area has not been explored yet.", "dark")
	for t in [Terrain.WATER, Terrain.ROAD, Terrain.CLIFF]:
		w.map.terrain[at.y * int(w.map.w) + at.x] = t
		check_eq(T.check(w, 0, YARD, origin, 0, []), dark, "terrain %d in the dark" % t)
	w.map.terrain[at.y * int(w.map.w) + at.x] = Terrain.GRASS
	var lane := origin + Vector2i(0, 3)
	w.fog[0].explored[lane.y * int(w.map.w) + lane.x] = 0
	check(T.check(w, 0, YARD, origin, 0, []).why.contains("not been explored"), "a road in the dark")


func test_roads_and_the_entrance_stay_free() -> void:
	var w := _new({}, true)
	var door := _door(w)
	var mw := int(w.map.w)
	var origin := _origin(YARD, 0, _mid(door))
	var lane := origin + Vector2i(1, 3)
	var ore := w.spawn_resource("ore", 100, Vector2(lane) + Vector2(0.5, 0.5))
	w.step()
	var c := T.check(w, 0, YARD, origin, 0, [])
	check_eq([c.lanes_ok, c.why], [false, "A resource deposit lies on a road of this template."], "deposit")
	check_eq(_place(w, YARD, origin, 0, _crew(w, 1, Vector2(9, 9))), "A resource deposit lies on a road of this template.", "refused")
	w.entities.erase(ore)
	var hut := w.spawn_building("a_wall", 0, lane, true)
	w.step()
	check_eq(T.check(w, 0, YARD, origin, 0, []).why, "A building stands on a road of this template.", "building")
	_remove(w, hut)
	w.map.terrain[lane.y * mw + lane.x] = Terrain.WATER
	check_eq(T.check(w, 0, YARD, origin, 0, []).why, "No vehicle can cross the ground of a road of this template.", "water")
	w.map.terrain[lane.y * mw + lane.x] = Terrain.ROAD
	check_eq(T.check(w, 0, YARD, origin, 0, []).why, "", "a road of the map under a road of the template is fine")
	w.map.terrain[lane.y * mw + lane.x] = Terrain.GRASS
	# a ridge all around: no way out; one gap: a way out
	var ring := Construction.ring_cells(origin - Vector2i(2, 2), 18, 1)
	for r in ring:
		w.map.terrain[r.y * mw + r.x] = Terrain.RIDGE
	var rect := Rect2i(origin - Vector2i(2, 2), Vector2i(18, 18))
	check(rect.encloses(Rect2i(origin, Vector2i(14, 12))), "the ring is outside")
	check_eq(T.check(w, 0, YARD, origin, 0, []).why, "The roads of this template would not reach open ground.", "shut in")
	w.map.terrain[ring[4].y * mw + ring[4].x] = Terrain.GRASS
	check_eq(T.check(w, 0, YARD, origin, 0, []).why, "", "one gap")
	for r in ring:
		w.map.terrain[r.y * mw + r.x] = Terrain.GRASS
	# the landing of the entrance
	var close := origin + Vector2i(-1, 3)   # part 2 (8, 8) would lie beside the door
	c = T.check(w, 0, YARD, close, 0, [])
	check_eq([_part(c, 2).state, _part(c, 2).why], ["no", "This is the landing of a bunker entrance."], "landing")
	check_eq(Construction.placement_error(w, 0, "generator", _part(c, 2).cell), "", "the game itself would allow it")
	# the fort belongs around an entrance
	var off := _origin(FORT, 0, _mid(door) + Vector2i(1, 0))
	check_eq(T.check(w, 0, FORT, off, 0, []).why, "The Ring Fort stands around a bunker entrance: put its middle on one of yours.", "beside it")
	# both gates onto a ridge: the wall would shut the bunker in
	origin = _origin(FORT, 0, _mid(door))
	for x in range(-1, 16):
		for y in [-1, 15]:
			w.map.terrain[(origin.y + y) * mw + origin.x + x] = Terrain.RIDGE
	c = T.check(w, 0, FORT, origin, 0, [])
	check_eq(c.why, "The roads of this template would not reach open ground.", "gates that lead nowhere")
	check_eq(T.check(w, 0, FORT, origin, 1, []).why, "", "turned, it is open")
	var west: Array = c.parts.filter(func(p): return p.cell.x == origin.x and p.cell.y == origin.y + 7).map(func(p): return p.n)
	check_eq(T.check(w, 0, FORT, origin, 0, west).why, "", "or with a gap in the wall")
	w.entities[door.id].understrike_floors[0].surface_exit = _origin(YARD, 0, _mid(door)) + Vector2i(2, 1)
	check_eq(_part(T.check(w, 0, YARD, _origin(YARD, 0, _mid(door)), 0, []), 5).why, "This is the landing of a bunker entrance.", "a breakout of the bunker counts")


# ================================================================ the places
func test_the_same_places_in_the_same_order() -> void:
	var first: Array = []
	for i in 2:
		var w := _new({"seed": 5}, true)
		var door := _door(w)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for k in 60:
			var c := _mid(door) + Vector2i(rng.randi_range(-16, 16), rng.randi_range(-16, 16))
			if w.in_bounds(c) and not Construction.building_at_cell(w, c):
				w.map.terrain[c.y * int(w.map.w) + c.x] = Terrain.WATER if k % 2 == 0 and maxi(absi(c.x - _mid(door).x), absi(c.y - _mid(door).y)) > 9 else Terrain.ROAD
		var got := [T.sites(w, 0, YARD, _mid(door)), T.sites(w, 0, FORT, _mid(door) + Vector2i(3, -2))]
		if i == 0:
			first = got
			check_eq(got[0].size(), 3, "three places for the yard")
			check(got[1].size() >= 1, "a place for the fort")
			var last := -1
			for s in got[0]:
				check(s.score >= last, "best first")
				last = s.score
				var c := T.check(w, 0, YARD, s.origin, s.rot, [])
				check_eq([c.why, c.blocked], ["", s.blocked], "as the preview says: %s" % s)
				for p in c.parts:
					if p.state in ["ready", "later"]:
						for t in Foot13.tiles_at(p.cell, p.size):
							check(w.terrain_at(t) != Terrain.ROAD and not Foot13.rect(door).grow(1).has_point(t), "no road and no door is covered")
			for s in got[1]:
				check_eq(s.origin + T.plan(FORT, s.rot).middle, _mid(door), "the fort is around the entrance")
			var path := "user://test_template13_sites.sav"
			check_eq(SaveSystem.save(w, path), "", "save")
			var l: SimWorld = SaveSystem.load(path)
			check_eq([T.sites(l, 0, YARD, _mid(door)), T.sites(l, 0, FORT, _mid(door) + Vector2i(3, -2))], got, "after loading")
		else:
			check_eq(got, first, "the same again")


func test_places_are_ranked() -> void:
	var w := _new()
	var door := _door(w)
	var s := T.sites(w, 0, YARD, _mid(door))
	check_eq([s[0].origin, s[0].rot, s[0].blocked, s[0].score], [_origin(YARD, 0, _mid(door)), 0, 0, 0], "on open ground: straight above the bunker")
	check_eq([s[1].rot, s[2].rot], [1, 2], "then turned")
	var at: Vector2i = s[0].origin + Vector2i(1, 0)
	w.map.terrain[at.y * int(w.map.w) + at.x] = Terrain.ROAD
	s = T.sites(w, 0, YARD, _mid(door))
	check_eq(s[0].blocked, 0, "a free place first")
	check(s[0].origin != _origin(YARD, 0, _mid(door)) or s[0].rot != 0, "not the one with a road under it")
	check_eq(T.sites(w, 0, FORT, _mid(door) + Vector2i(11, 0)), [], "no entrance within ten tiles")
	check_eq(T.sites(w, 0, FORT, _mid(door) + Vector2i(10, 0)).size(), 3, "ten tiles")
	check_eq(T.sites(w, 0, "castle", _mid(door)), [], "unknown")
	check_eq(T.sites(w, 1, YARD, _mid(door)), [], "not for the Machine")
	check_eq(T._places(w, 0, YARD, Vector2i.ZERO).size(), 97, "388 places at most")


# ================================================================ waiting
func test_it_waits_for_money_and_nothing_overtakes() -> void:
	var w := _new()
	var door := _door(w)
	var crew := _crew(w, 3, Vector2(_mid(door)) + Vector2(-1, -4))
	w.factions[0].credits = 700   # Generator, Generator, Depot = 700
	var pays := func(): w.factions[0].credits = mini(int(w.factions[0].credits), 440)
	check_eq(_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, crew), "", "placed without the money for all of it")
	check(_until(w, func(): return _job(w).kind == "money"), "it waits for money")
	for i in 400:
		pays.call()
		w.step()
		_note(w)
		check_eq(w.buildings_of(0, "guard_tower").size(), 0, "no cheaper part overtakes")
	var job := _job(w)
	check_eq([job.at, job.kind], [4, "money"], "the Motor Pool")
	check(job.why.begins_with("Need ") and job.why.ends_with(" more credits."), "how much: %s" % job.why)
	check_eq(_part(job, 4).why, job.why, "at its part")
	check_eq(_events("Waits").size(), 1, "told once, not for every coin")
	check_eq(job.crews, 3, "the crews stand ready")
	w.factions[0].credits = 5000
	check(_until(w, func(): return not _events("Done").is_empty()), "then it goes on")
	check_eq(_events("Done")[0].built, 8, "to the end")


func test_it_waits_for_a_unit_and_others_go_first() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var crew := _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4))
	var tank := w.spawn_unit("mbt", 0, Vector2(origin) + Vector2(4.5, 8.5))   # on part 1
	w.step()
	check_eq(_place(w, YARD, origin, 0, crew, [4, 5, 6]), "", "placed")
	check(_until(w, func(): return not _job(w).is_empty() and _job(w).kind == "unit" and _job(w).built == 4), "the other four are built")
	check_eq([_job(w).at, _job(w).parts.size()], [1, 5], "the first waits")
	check(_job(w).why.contains("stands in the way: move it."), "and says why: %s" % _job(w).why)
	check_eq(w.cell_of(w.entities[tank].pos), origin + Vector2i(4, 8), "the tank was left alone")
	check_eq(_events("Waits").size(), 1, "told once")
	w.submit({"type": "move", "issuer": 0, "unit_ids": [tank], "target": Vector2(origin) + Vector2(-4, 14)})
	check(_until(w, func(): return not _events("Done").is_empty()), "moved: built")
	check_eq(_events("Done")[0].built, 5, "all five")


func test_a_needed_building_is_lost_and_replaced() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	check_eq(_place(w, YARD, origin, 0, _crew(w, 3, Vector2(_mid(door)) + Vector2(-1, -4))), "", "placed")
	check(_until(w, func(): return not w.buildings_of(0, "motor_pool").is_empty()), "the Motor Pool is begun")
	w.destroy(int(w.buildings_of(0, "motor_pool")[0].id), "test", 1)
	check(_until(w, func(): return _job(w).kind == "need" and _job(w).built == 5), "the rest goes on")
	var job := _job(w)
	check_eq([job.at, job.why, _part(job, 4).state], [5, "Requires a completed Motor Pool first.", "gone"], "it waits and says for what")
	_go(w, 300)
	check_eq([_job(w).at, _events("Done").size()], [5, 0], "nothing is dropped")
	_put(w, "motor_pool", w.buildings_of(0, "hq")[0].cell + Vector2i(-5, 6))
	check(_until(w, func(): return not _events("Done").is_empty()), "another one stands: on it goes")
	check_eq([_events("Done")[0].built, _events("Done")[0].lost], [7, 1], "the end counts what was lost")


func test_ground_that_is_taken_is_given_up_with_words() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	check_eq(_place(w, YARD, origin, 0, _crew(w, 1, Vector2(_mid(door)) + Vector2(-1, -4))), "", "placed")
	w.spawn_building("a_wall", 0, origin + Vector2i(11, 5), true)   # on the Depot's ground
	check(_until(w, func(): return not _events("Skipped").is_empty()), "it says so")
	check_eq([_events("Skipped")[0].n, _events("Skipped")[0].words, _events("Skipped")[0].why], [3, "Logistics Depot", "Blocked by another building."], "which and why")
	check_eq([_part(_job(w), 3).state, _part(_job(w), 3).why], ["no", "Blocked by another building."], "on the page")
	check(_until(w, func(): return not _events("Done").is_empty(), 12000), "the rest is built")
	check_eq([_events("Done")[0].built, _events("Done")[0].skipped], [7, [[3, "Blocked by another building."]]], "and the end names it again")


func test_a_newer_entrance_keeps_its_landing() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	check_eq(_place(w, YARD, origin, 0, _crew(w, 1, Vector2(_mid(door)) + Vector2(-1, -4)), [2, 4, 5, 6, 7, 8]), "", "a Generator and the Depot")
	w.entities[door.id].understrike_floors[0].surface_exit = origin + Vector2i(12, 6)   # a borer comes up beside the Depot
	check_eq(Construction.placement_error(w, 0, "depot", origin + Vector2i(10, 5)), "", "the game itself would build there")
	check(_until(w, func(): return not _events("Done").is_empty()), "over")
	check_eq([_events("Done")[0].built, _events("Done")[0].skipped], [1, [[3, "This is the landing of a bunker entrance."]]], "the landing stays free, with words")


func test_no_crew_and_a_new_one() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var crew := _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4))
	_place(w, YARD, origin, 0, crew, [8, 2])
	_go(w, 40)
	w.submit({"type": "move", "issuer": 0, "unit_ids": [crew[0]], "target": Vector2(_mid(door)) + Vector2(0, 6)})
	w.destroy(crew[1], "test", 1)
	_go(w, 400)
	check_eq([_job(w).kind, _job(w).why, _job(w).crews], ["crew", T.NO_CREW, 0], "it stays and says so")
	check_eq(_events("Waits").size(), 1, "once")
	var other := _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4))
	w.step()
	check_eq(_place(w, YARD, origin, 0, other, [2]), "This template is being built here with other parts left out. Cancel it first to change it.", "not with other parts")
	check_eq(_place(w, YARD, origin, 0, other, [2, 8]), "", "a new crew takes over")
	check_eq([T.jobs(w, 0).size(), _job(w).crews, _job(w).why], [1, 2, ""], "the same order")
	check(_until(w, func(): return not _events("Done").is_empty()), "built")
	check_eq([_events("Done")[0].built, _events("Placed").size()], [6, 1], "all six")
	# a side that is out of the match leaves nothing behind
	var third := _crew(w, 1, Vector2(_mid(door)) + Vector2(-1, -4))
	w.step()
	_place(w, FORT, _origin(FORT, 0, _mid(door)), 0, third)
	w.factions[0].alive = false
	w.destroy(third[0], "test", 1)
	_go(w, 3)
	check_eq(w.sys_state.fortify.lines, [], "gone with its side")


# ================================================================ cancelling
func test_undo_gives_back_what_the_cancel_rule_gives() -> void:
	for late in [false, true]:
		var w := _new()
		var door := _door(w)
		var crew := _crew(w, 3, Vector2(_mid(door)) + Vector2(-1, -4))
		check_eq(_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, crew), "", "placed")
		check(_until(w, func(): return w.sys_state.fortify.lines[0].started.size() == 3), "three foundations")
		var sites: Array = w.sys_state.fortify.lines[0].started.map(func(id): return w.entities[id])
		if late:
			check(_until(w, func(): return sites.any(func(b): return b.progress > 0.3)), "one is well on")
			w.factions[0].credits = 440
		var want := {}
		for b in sites:
			if b.built:
				continue
			for k in b.paid:
				want[k] = int(want.get(k, 0)) + (int(b.paid[k]) if float(b.progress) < Construction.REFUND_FULL_BELOW else int(b.paid[k]) / 2)
		for k in want.keys():
			if want[k] == 0:
				want.erase(k)
		var id: int = w.sys_state.fortify.lines[0].id
		var stood := sites.filter(func(b): return b.built).size()
		var got := {}
		check_eq(_cancel(w, id, true), "", "undo")
		for ev in w.events:
			if ev.type == "LedgerChanged" and ev.faction == 0 and ev.cause == "cancel_building":
				for k in ev.delta:
					got[k] = int(got.get(k, 0)) + int(ev.delta[k])
		check_eq(got, want, "the refund, late %s" % late)
		check(not sites.any(func(b): return w.entities.has(b.id) and not b.built), "no foundation stays")
		check_eq(w.sys_state.fortify.lines, [], "no order stays")
		check_eq([_events("Done").size(), _events("Done")[0].cancelled, _events("Done")[0].built, _events("Done")[0].lost], [1, true, stood, 3 - stood], "told")
		check(crew.all(func(u): return not w.entities[u].has("fort_line") and w.entities[u].order.type == "idle"), "the crews are free")
		check(not w.entities.values().any(func(e): return e.kind == "wreck"), "no wrecks")
		check_eq(_cancel(w, id, true), "That template is finished or gone.", "once")


func test_cancel_lets_the_crews_finish() -> void:
	var w := _new()
	var door := _door(w)
	_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4)))
	check(_until(w, func(): return w.sys_state.fortify.lines[0].started.size() == 2), "two foundations")
	var id: int = w.sys_state.fortify.lines[0].id
	var purse := _purse(w)
	check_eq(_cancel(w, id, false), "", "cancelled")
	check_eq([_job(w).stopped, _job(w).parts.size()], [true, 2], "two parts left")
	check_eq(_cancel(w, id, false), "This template is cancelled already: the crews finish what they began.", "not twice")
	check(_until(w, func(): return not _events("Done").is_empty()), "they finish")
	check_eq([_events("Done")[0].built, _events("Done")[0].cancelled, w.buildings_of(0, "generator").size(), w.buildings_of(0, "depot").size()], [2, true, 2, 0], "two Generators")
	check(int(w.factions[0].stock.salvage) == int(purse.salvage), "nothing paid, nothing back")
	# nobody at work: over at once; undo after a plain cancel; an order of another side
	w = _new()
	door = _door(w)
	var crew := _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4))
	_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, crew)
	_go(w, 5)
	id = w.sys_state.fortify.lines[0].id
	_cancel(w, id, false)
	check_eq(_cancel(w, id, true), "", "undo after all")
	check_eq([w.buildings_of(0, "generator").size(), w.sys_state.fortify.lines.size()], [0, 0], "gone")
	_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, crew)
	_go(w, 5)
	id = w.sys_state.fortify.lines[0].id
	for u in crew:
		w.destroy(u, "test", 1)
	_go(w, 2)
	_cancel(w, id, false)
	check_eq([w.sys_state.fortify.lines.size(), w.buildings_of(0, "generator").size()], [0, 2], "no crew: the order ends, the foundations stay")
	w.factions[1].faction_def = "human_a"
	_place(w, YARD, _origin(YARD, 2, _mid(door)), 2, _crew(w, 1, Vector2(_mid(door)) + Vector2(-1, 4)))
	check_eq(_do(w, {"type": "template13_cancel", "job_id": _job(w).job_id, "undo": true}, 1), "That template is finished or gone.", "not another side's")
	check_eq(T.jobs(w, 0).size(), 1, "it goes on")


# ================================================================ beside the wall lines
func test_the_whole_footprint_is_reserved() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var crew := _crew(w, 1, Vector2(_mid(door)) + Vector2(-1, -4))
	var mason := _crew(w, 1, Vector2(_mid(door)) + Vector2(3, -4))
	_place(w, YARD, origin, 0, crew)
	var bay := Rect2i(origin + Vector2i(10, 0), Vector2i(3, 3))
	var left := Fortify._reserved(w, 0)
	for c in Foot13.tiles_at(bay.position, bay.size):
		check(left.has(c), "%s is kept" % c)
	check(not left.has(origin + Vector2i(0, 3)), "a road is not")
	var pv := Fortify.preview_line(w, 0, "a_wall", bay.position + Vector2i(-1, 2), bay.position + Vector2i(3, 2))
	check_eq(pv.legal, [bay.position + Vector2i(-1, 2)], "a wall line goes round it (the last cell is the tower's)")
	check_eq(T.check(w, 0, YARD, _origin(YARD, 2, _mid(door)), 2, []).why, "", "another template beside it")
	var on := T.check(w, 0, YARD, origin + Vector2i(1, 0), 0, [])
	check(on.why != "" and on.parts.any(func(p): return p.why == "This ground is kept for a building that is ordered already."), "not on top of it: %s" % on.why)
	# an ordinary wall line stays what it was
	do_cmd(w, 0, {"type": "build_line", "def": "a_wall", "from": _mid(door) + Vector2i(0, 6), "to": _mid(door) + Vector2i(4, 6), "unit_ids": mason})
	var ln: Dictionary = w.sys_state.fortify.lines[1]
	check_eq([ln.keys().filter(func(k): return k != &"waiting"), ln.segs[0]], [["id", "owner", "segs", "next", "builders", "started"], [_mid(door).x, _mid(door).y + 6, "a_wall"]], "its state")
	# walls added to the crew of a template join its order
	do_cmd(w, 0, {"type": "build_line", "def": "a_wall", "from": _mid(door) + Vector2i(0, 9), "to": _mid(door) + Vector2i(1, 9), "unit_ids": crew, "append": true})
	check_eq(w.sys_state.fortify.lines[0].segs.size(), 10, "two more pieces")
	check_eq(_job(w).parts.size(), 10, "the page still reads")
	w.spawn_building("a_wall", 0, _mid(door) + Vector2i(1, 9), true)
	check(_until(w, func(): return not _events("Done").is_empty(), 12000), "all built")
	check_eq([_events("Done")[0].built, _events("Done")[0].skipped], [9, [[0, "Blocked by another building."]]], "eight parts and a wall")


func test_instant_build() -> void:
	var w := _new({"instant_build": true})
	var door := _door(w)
	check_eq(_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, _crew(w, 1, Vector2(_mid(door)))), "", "placed")
	_go(w, 3)
	check_eq([_events("Done").size(), w.buildings_of(0, "refinery").size()], [1, 1], "at once, the Refinery too")
	check_eq(_events("Done")[0].built, 8, "all of it")


# ================================================================ who may, and with what
func test_other_sides_and_wrong_types_are_refused() -> void:
	var w := _new()
	var door := _door(w)
	var origin := _origin(YARD, 0, _mid(door))
	var crew := _crew(w, 1, Vector2(_mid(door)) + Vector2(0, -4))
	var tank := w.spawn_unit("mbt", 0, Vector2(_mid(door)) + Vector2(5, 5))
	w.step()
	var good := {"type": "template13_place", "template": YARD, "origin": origin, "rot": 0, "unit_ids": crew, "skip": []}
	var h: Array = w.sys_state.get("fortify", {}).get("lines", [])
	for bad in [{"origin": Vector2(origin)}, {"origin": [origin.x, origin.y]}, {"rot": 1.0}, {"rot": "1"}, {"template": 1}, {"skip": 3}, {"skip": [1.0]}, {"skip": ["1"]}, {"unit_ids": [float(crew[0])]}]:
		var cmd: Dictionary = good.duplicate(true)
		cmd.merge(bad, true)
		check_eq(w.preview_command(cmd.merged({"issuer": 0})), CS7.BAD_SHAPE, "%s" % bad)
	for bad in [{"job_id": 1.0, "undo": true}, {"job_id": 1, "undo": 1}, {"undo": true}]:
		check_eq(w.preview_command(({"type": "template13_cancel", "issuer": 0} as Dictionary).merged(bad)), CS7.BAD_SHAPE, "%s" % bad)
	check_eq(w.preview_command(good.merged({"issuer": 0, "unit_ids": [tank]}, true)), "Only work crews can build a template.", "a tank")
	check_eq(w.preview_command(good.merged({"issuer": 0, "template": "castle"}, true)), "Unknown template.", "unknown")
	check_eq(w.preview_command(good.merged({"issuer": 0, "rot": 4}, true)), "A template can be turned to four sides only.", "rot")
	check_eq(w.preview_command(good.merged({"issuer": 0, "rot": -1}, true)), "A template can be turned to four sides only.", "rot")
	check_eq(w.preview_command(good.merged({"issuer": 0, "skip": [0]}, true)), "This template has no part 0.", "part 0")
	check_eq(w.preview_command({"type": "template13_cancel", "issuer": 0, "job_id": 1, "undo": true}), "That template is finished or gone.", "no such order")
	for f in ["machine", "human_b", "shadow_coalition"]:
		w.factions[1].faction_def = f
		var foe := w.spawn_unit("engineer", 1, Vector2(9.5, 9.5))
		check_eq(w.preview_command(good.merged({"issuer": 1, "unit_ids": [foe]}, true)), "Only Modern Human sides can do this.", f)
		check_eq([T.list(w, 1), T.sites(w, 1, YARD, _mid(door)), T.jobs(w, 1), T.check(w, 1, YARD, origin, 0, []).why], [[], [], [], T.NOT_HERE], "%s reads nothing" % f)
	check_eq(w.sys_state.get("fortify", {}).get("lines", []), h, "nothing was written")
	_place(w, YARD, origin, 0, crew)
	check_eq([T.jobs(w, 0).size(), T.jobs(w, 1).size()], [1, 0], "another side does not see the order")


func test_off_there_is_nothing() -> void:
	var w := _new({"design13": false})
	var door := _door(w)
	var cmd := {"type": "template13_place", "issuer": 0, "template": YARD, "origin": _origin(YARD, 0, _mid(door)), "rot": 0, "unit_ids": _crew(w, 1, Vector2(9, 9)), "skip": []}
	check(w.preview_command(cmd).contains("not on in this match"), "refused: %s" % w.preview_command(cmd))
	check_eq([T.list(w, 0), T.sites(w, 0, YARD, _mid(door)), T.jobs(w, 0), T.check(w, 0, YARD, cmd.origin, 0, []).why], [[], [], [], T.NOT_HERE], "nothing to read")
	check(not JSON.stringify(w.sys_state.get("fortify", {})).contains("tpl13"), "no key")


# ================================================================ saves
func _roundtrip(w: SimWorld, label: String, ticks: int) -> void:
	var path := "user://test_template13.sav"
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var a: SimWorld = SaveSystem.load(path)
	var b: SimWorld = SaveSystem.load(path)
	if not check(a != null and b != null, "%s: load" % label):
		return
	check_eq(a.state_hash(), w.state_hash(), "%s: same state" % label)
	# the loaded match and the one that was never saved go on alike
	a.run_ticks(ticks)
	b.run_ticks(ticks / 2)
	check_eq(SaveSystem.save(b, path), "", "%s: again" % label)
	b = SaveSystem.load(path)
	b.run_ticks(ticks - ticks / 2)
	check_eq(b.state_hash(), a.state_hash(), "%s: equal after %d ticks" % [label, ticks])


func test_saves_go_on_alike() -> void:
	var w := _new({"sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": true}]})
	var door := _door(w)
	var crew := _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4))
	w.step()
	w.submit({"type": "template13_place", "issuer": 0, "template": YARD, "origin": _origin(YARD, 0, _mid(door)), "rot": 0, "unit_ids": crew, "skip": [2, 7, 8]})
	_roundtrip(w, "an order on its way", 2000)
	w.run_ticks(60)
	_roundtrip(w, "two foundations", 2000)
	w.factions[0].credits = 300
	check(_until(w, func(): return _job(w).get("kind", "") == "money"), "waits for money")
	_roundtrip(w, "waiting for money", 2000)


## Cut in two, so that each part is short.
func test_saves_go_on_alike_later() -> void:
	var w := _new({"sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": true}]})
	var door := _door(w)
	check_eq(_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, _crew(w, 2, Vector2(_mid(door)) + Vector2(-1, -4)), [2, 7, 8]), "", "placed")
	check(_until(w, func(): return _job(w).get("kind", "") == "need"), "waits for the Motor Pool")
	_roundtrip(w, "waiting for the Motor Pool", 2000)
	w.submit({"type": "template13_cancel", "issuer": 0, "job_id": _job(w).job_id, "undo": false})
	w.run_ticks(2)
	check(_job(w).stopped, "stopped")
	_roundtrip(w, "cancelled", 2000)


## The match that goes on and its copy from the disk. The fixture lays grass under a match that already runs, which its movement does not notice until it is
## loaded (it differs without a template too): so the match starts from a save.
func test_a_live_match_and_its_save_go_on_alike() -> void:
	var path := "user://test_template13_live.sav"
	var made := _new({"sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": true}]})
	var mid := _mid(_door(made))
	var crew := _crew(made, 2, Vector2(mid) + Vector2(-1, -4))
	SaveSystem.save(made, path)
	var w: SimWorld = SaveSystem.load(path)
	check_eq(_place(w, YARD, _origin(YARD, 0, mid), 0, crew, [2, 7, 8]), "", "placed")
	for i in 3:
		check(_until(w, func(): return i != 1 or _job(w).get("kind", "") == "need"), "waits for the Motor Pool")
		check(not _job(w).is_empty(), "%d: at work" % i)
		SaveSystem.save(w, path)
		var l: SimWorld = SaveSystem.load(path)
		w.run_ticks([100, 200, 2000][i])
		l.run_ticks([100, 200, 2000][i])
		check_eq(l.state_hash(), w.state_hash(), "%d: the live match" % i)
	check(w.buildings_of(0, "refinery").any(func(b): return b.built), "and it was built")


func test_a_template_without_crew_is_saved() -> void:
	var w := _new()
	var door := _door(w)
	var crew := _crew(w, 1, Vector2(_mid(door)) + Vector2(-1, -4))
	_place(w, YARD, _origin(YARD, 0, _mid(door)), 0, crew)
	_go(w, 30)
	w.destroy(crew[0], "test", 1)
	_go(w, 3)
	check_eq(_job(w).kind, "crew", "no crew")
	_roundtrip(w, "no crew", 2000)


# ================================================================ random play
func test_random_play_seed_1() -> void:
	_random(1)


func test_random_play_seed_2() -> void:
	_random(2)


func test_random_play_seed_3() -> void:
	_random(3)


func test_random_play_seed_4() -> void:
	_random(4)


func test_random_play_seed_5() -> void:
	_random(5)


## Orders, losses and movements at random; after every tick the books are counted: what left the purse is in what was begun, what came back is what the cancel
## rule gives, no part is forgotten and no road or landing is covered.
func _random(seed_no: int) -> void:
	var w := _new({"seed": seed_no})
	var door := _door(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no * 101
	w.factions[0].credits = 3000
	w.factions[0].stock.salvage = 3000
	var crew := _crew(w, 4, Vector2(_mid(door)) + Vector2(-1, -4))
	var mid := _mid(door)
	for i in 30:
		var c := mid + Vector2i(rng.randi_range(-14, 14), rng.randi_range(-14, 14))
		if not Foot13.rect(door).grow(2).has_point(c) and not Construction.building_at_cell(w, c):
			w.map.terrain[c.y * int(w.map.w) + c.x] = Terrain.ROAD
	var purse := _purse(w)
	var given := {}
	var count := {"placed": 0, "cancel": 0, "undo": 0, "done": 0, "refused": 0}
	var want_parts := {}   # job -> parts at placing
	var quiet := {}   # job -> ticks it stood without work and without a word
	for i in 5000:
		if i % 25 == 0:
			var live := crew.filter(func(u): return w.entities.has(u))
			match rng.randi_range(0, 11):
				0, 1, 2:
					var t: String = [YARD, FORT][rng.randi_range(0, 1)]
					var spots := T.sites(w, 0, t, mid + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-4, 4)))
					if not spots.is_empty() and not live.is_empty():
						var s: Dictionary = spots[rng.randi_range(0, spots.size() - 1)]
						w.submit({"type": "template13_place", "issuer": 0, "template": t, "origin": s.origin, "rot": s.rot, "unit_ids": live.slice(0, rng.randi_range(1, live.size())), "skip": [rng.randi_range(1, 8)]})
				3:
					var jobs := T.jobs(w, 0)
					if not jobs.is_empty():
						w.submit({"type": "template13_cancel", "issuer": 0, "job_id": jobs[rng.randi_range(0, jobs.size() - 1)].job_id, "undo": rng.randi_range(0, 1) == 1})
				4:
					if not live.is_empty():
						w.submit({"type": "move", "issuer": 0, "unit_ids": [live[rng.randi_range(0, live.size() - 1)]], "target": Vector2(mid) + Vector2(rng.randi_range(-9, 9), rng.randi_range(-9, 9))})
				5:
					var own := w.buildings_of(0).filter(func(b): return not b.def in ["hq", "barracks", T.ENTRANCE])
					if not own.is_empty() and rng.randi_range(0, 1) == 0:
						w.destroy(int(own[rng.randi_range(0, own.size() - 1)].id), "test", 1)
				6:
					crew.append(w.spawn_unit("engineer", 0, Vector2(mid) + Vector2(0.5, 3.5)))
				7:
					if live.size() > 1:
						w.destroy(int(live[0]), "test", 1)
				8, 9, 10:
					var gift := rng.randi_range(100, 1500)
					w.credit(0, {"credits": gift, "salvage": gift}, "gift")
					purse.credits += gift
					purse.salvage += gift
		var foundations := {}
		for b in w.buildings_of(0):
			if not b.built and b.has("paid"):
				foundations[int(b.id)] = [b.paid.duplicate(), float(b.progress)]
		w.step()
		_note(w)
		for ev in w.events:
			match ev.type:
				"Template13Placed":
					count.placed += 1
					want_parts[ev.job_id] = ev.parts
				"Template13Done":
					count.done += 1
					if not ev.cancelled:
						var cut: int = (ev.skipped as Array).size()
						check(ev.built + ev.lost <= want_parts[ev.job_id] and ev.built + ev.lost + cut >= want_parts[ev.job_id], "job %d: every part has an end: %s of %d" % [ev.job_id, ev, want_parts[ev.job_id]])
				"CommandRejected":
					count.refused += 1
				"CommandApplied":
					if ev.cmd_type == "template13_cancel":
						count.cancel += 1
				"ConstructionStarted":
					var b: Dictionary = w.entities[ev.building_id]
					for k in b.paid:
						purse[k] = int(purse.get(k, 0)) - int(b.paid[k])
					check(not Foot13.tiles(b).any(func(c): return w.terrain_at(c) == Terrain.ROAD), "tick %d: %s covers a road" % [w.tick, b.def])
					check(not Foot13.rect(b).intersects(Foot13.rect(door).grow(1)), "tick %d: %s covers the landing" % [w.tick, b.def])
				"LedgerChanged":
					if ev.faction == 0 and ev.cause == "cancel_building":
						count.undo += 1
						for k in ev.delta:
							given[k] = int(given.get(k, 0)) + int(ev.delta[k])
							purse[k] = int(purse.get(k, 0)) + int(ev.delta[k])
					elif ev.faction == 0 and not String(ev.cause).begins_with("build:") and ev.cause != "gift":
						for k in ev.delta:
							if purse.has(k):
								purse[k] += int(ev.delta[k])   # income and upkeep of the match itself
		if not check_eq(_less(_purse(w), purse), {}, "tick %d: the books" % w.tick):
			return
		var on_line := {}
		for ln in w.sys_state.get("fortify", {}).get("lines", []):
			for u in ln.builders:
				if not check(not on_line.has(u), "tick %d: crew %d on two orders" % [w.tick, u]):
					return
				on_line[u] = true
			if not ln.has("tpl13"):
				continue
			var t: Dictionary = ln.tpl13
			if not check(t.undo_ids.size() == int(ln.next) and (t.has("stop") or ln.segs.size() + t.cut.size() >= want_parts[ln.id]), "tick %d: no part is forgotten" % w.tick):
				return
			quiet[ln.id] = int(quiet.get(ln.id, 0)) + 1 if t.why == "" and (ln.started.is_empty() or ln.builders.is_empty()) else 0
			if not check(quiet[ln.id] < 5, "tick %d: it stands still without a word: %s" % [w.tick, t]):
				return
	check(count.placed >= 3 and count.done >= 2, "seed %d: %s" % [seed_no, count])
	print("random %d: %s, refunds %s" % [seed_no, count, given])
