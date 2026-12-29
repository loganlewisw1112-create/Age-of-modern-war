extends "res://tests/rail13_base.gd"
## G13 slice 9 NET-05, distant bunkers on cheaper simulation (sim/systems/far13.gd), and the speed work of NET-06 beside it. The same match is played twice, with far13 and without: after every
## tick that is looked at, everything but far13's own record is the same to the byte: people, goods, equipment, strength, every resident's name. Raids, orders and arrivals by the seed.

const Far13 = preload("res://sim/systems/far13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const Yard13 = preload("res://sim/systems/yard13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Signature13 = preload("res://sim/systems/signature13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Xeno = preload("res://sim/xeno12.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Works11 = preload("res://sim/systems/understrike_works11.gd")

const RULES := {"civil13": true, "land": true, "grid13": true, "maglev13": true, "victory": "endless"}


# ---------------------------------------------------------------- the fixture
## Four terminals in a row with people in them; side 1 is Human B, awake enough to raid, but it gives no orders.
func _match(far: bool, seed_value := 1) -> Dictionary:
	var c := SimWorld.default_config()
	c.sides[1].faction = "human_b"
	c.sides[1].ai = true
	var w := _world(RULES.merged({"far13": far, "sides": c.sides, "seed": seed_value}, true))
	w.ai_state[1].next_think_tick = 1 << 40
	SimWorld.Movement.rebuild_nav(w)      # _world laid grass everywhere and told nobody: a loaded match would know better than this one where units can walk
	var bs := _bunkers(w, 4)
	for e in bs:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
		e.understrike_floors[-1].vehicles = []
		Maglev13.build_now(w, e, e.understrike_floors[-1])
	for i in 3:
		var lid := _link(w, bs[i], bs[i + 1], 24, false)
		w.sys_state.network13.links[lid].lined = true
		Rail13._lay(w, lid, int(bs[i].id), "maglev")
		var t: Dictionary = w.sys_state.rail13.tracks[lid]
		t.done = int(t.length)
		t.laying = false
		t.cut = []
		for k in int(t.length):
			Maglev13.on_tile(t, k)
	w.step()
	w.sys_state.food12.sides[0].food = 100000
	for i in bs.size():
		var rec: Dictionary = People13.record(w, int(bs[i].id))
		Xeno.place_arrive(rec, "child", "none", 10 + 3 * i)
		Xeno.place_arrive(rec, "adult", "idle", 40 + 10 * i)
		Xeno.place_arrive(rec, "elder", "none", 5)
		_fill(w, bs[i], "ore", 60)
	Mag.add(w, int(bs[0].id), ["mag_supply"])
	return {"w": w, "bs": bs.map(func(e): return int(e.id)), "raiders": [], "foe": String(w.units_of(1)[0].def)}


## Everything of the match but what far13 itself keeps.
func _rest(w: SimWorld) -> Dictionary:
	var d := w.to_dict().duplicate()
	d.cfg = d.cfg.duplicate()
	d.cfg.erase("far13")
	d.sys_state = d.sys_state.duplicate()
	d.sys_state.erase("far13")
	return d


func _same(a: SimWorld, b: SimWorld, what: String) -> bool:
	var x := _rest(a)
	var y := _rest(b)
	if var_to_bytes(x) == var_to_bytes(y):
		return true
	var where: Array = []
	for k in x:
		if var_to_bytes(x[k]) != var_to_bytes(y[k]):
			where.append(k)
	for k in x.sys_state:
		if var_to_bytes(x.sys_state[k]) != var_to_bytes(y.sys_state.get(k)):
			where.append("sys_state." + String(k))
	return check(false, "%s, tick %d: not the same match in %s" % [what, a.tick, str(where)])


func _far(w: SimWorld, id: int) -> bool:
	return Far13.is_far(w, id)


## One thing that happens, the same in every copy of the match: [name, numbers].
func _happen(m: Dictionary, act: Array) -> void:
	var w: SimWorld = m.w
	var a := int(m.bs[act[1]])
	var b := int(m.bs[act[2]])
	var n := int(act[3])
	var e: Dictionary = w.entities[a]
	match String(act[0]):
		"ship":
			w.submit({"type": "network13_ship", "issuer": 0, "building_id": a, "to_bunker": b, "key": "ore", "pallets": 1 + n % 3})
		"keep":
			w.submit({"type": "network13_keep", "issuer": 0, "building_id": a, "key": "ore", "amount": 20 * (n % 5), "source": b})
		"evac":
			w.submit({"type": "evac13_start", "issuer": 0, "from": a, "to": b, "count": 5 + n % 20, "by": "maglev"})
		"train":
			w.submit({"type": "maglev13_send", "issuer": 0, "building_id": a, "to": b, "load": {"goods": {"ore": 10}}})
		"power":
			e.understrike_floors[1].room.enabled = n % 2 == 0
		"room":
			w.submit({"type": "understrike_build_room", "issuer": 0, "building_id": a, "floor_id": int(e.understrike_floors[0].id), "room": ["residential", "hydroponics", "water_plant"][n % 3]})
		"job":
			var rec: Dictionary = People13.record(w, a)
			var idle: Array = rec.cohorts.get(Xeno.IDLE, [])
			if not idle.is_empty() and not rec.jobs.is_empty():
				Life13.of(w, e).manual[idle[n % idle.size()]] = rec.jobs.keys()[n % rec.jobs.size()]
		"cut":
			People13.Supply13.cut(w, a, 50 * (n % 8))
		"hungry":
			w.sys_state.food12.sides[0].food = [0, 40, 100000][n % 3]
		"raid":
			for k in 2 + n % 3:
				m.raiders.append(w.spawn_unit(String(m.foe), 1, Vector2(e.pos) + Vector2(2.0 + k, 2.0)))
		"leave":
			for id in m.raiders:
				if w.entities.has(id):
					w.entities[id].hp = 0
			m.raiders = []


func _acts(rng: RandomNumberGenerator, eventful: bool) -> Array:
	if rng.randi() % (60 if eventful else 900) != 0:
		return []
	var a := rng.randi() % 4
	return [["ship", "keep", "evac", "train", "power", "room", "job", "cut", "hungry", "raid", "leave"][rng.randi() % 11], a, (a + 1 + rng.randi() % 3) % 4, rng.randi() % 1000]


## Plays the match of this seed with and without far13: lively stretches and quiet ones in turn. It is saved and loaded once in a far and once in a near state; each copy plays on beside
## the match that was never loaded and stays equal to it to the byte, far13's own record included.
func _play(seed_value: int, ticks := 3000) -> void:
	var a := _match(true, seed_value)
	var b := _match(false, seed_value)
	if not check(_far_off(b.w), "far13 off leaves no record"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var loaded: Array = []                  # copies of a that went through a save
	var saved := {true: false, false: false}
	var far_steps := 0
	var turned := {}
	var last := {}
	for i in ticks:
		var act := _acts(rng, (i / 1000) % 2 == 1)
		for m in [a, b] + loaded:
			if not act.is_empty():
				_happen(m, act)
			m.w.step()
		for id in a.bs:
			var now := _far(a.w, id)
			far_steps += 1 if now else 0
			if last.has(id) and last[id] != now:
				turned[now] = int(turned.get(now, 0)) + 1
			last[id] = now
		if rng.randi() % 25 == 0 or a.w.tick % 200 < 2:
			if not _same(a.w, b.w, "seed %d" % seed_value):
				return
			for m in loaded:
				if not _same(m.w, a.w, "seed %d, loaded" % seed_value) \
						or not check_eq(m.w.state_hash(), a.w.state_hash(), "seed %d, tick %d: a loaded match goes on as the one that was not loaded" % [seed_value, a.w.tick]):
					return
			var errs := Network13.count_check(a.w)
			if not check(errs.is_empty(), "seed %d, tick %d: %s" % [seed_value, a.w.tick, str(errs)]):
				return
		var any_far: bool = a.bs.any(func(id): return last[id])
		if not saved[any_far] and i > 300 and rng.randi() % 40 == 0:
			saved[any_far] = true
			loaded.append({"w": SimWorld.from_dict(bytes_to_var(var_to_bytes(a.w.to_dict()))), "bs": a.bs, "raiders": a.raiders.duplicate(), "foe": a.foe})
	_same(a.w, b.w, "seed %d, end" % seed_value)
	check(far_steps > ticks / 4, "seed %d: bunkers were far (%d bunker ticks)" % [seed_value, far_steps])
	check(turned.has(true) and turned.has(false), "seed %d: some went far and some came back (%s)" % [seed_value, str(turned)])
	check(saved[true] and saved[false], "seed %d: saved once with a far bunker and once without" % seed_value)


func _far_off(w: SimWorld) -> bool:
	return not w.sys_state.has("far13")


# ---------------------------------------------------------------- the same match
func test_same_match_seed_1() -> void:
	_play(1)


func test_same_match_seed_2() -> void:
	_play(2)


func test_same_match_seed_3() -> void:
	_play(3)


func test_same_match_seed_4() -> void:
	_play(4)


func test_same_match_seed_5() -> void:
	_play(5)


func test_same_match_seed_6() -> void:
	_play(6)


func test_same_match_seed_7() -> void:
	_play(7)


func test_same_match_seed_11() -> void:
	_play(11)


func test_same_match_seed_13() -> void:
	_play(13)


# ---------------------------------------------------------------- far and near
func _quiet(m: Dictionary) -> bool:
	m.w.run_ticks(Far13.FAR_AFTER + 3 * Far13.LOOK)
	return check(m.bs.all(func(id): return _far(m.w, id)), "all four bunkers are far after %d quiet ticks: %s" % [Far13.FAR_AFTER, str(m.w.sys_state.far13.bunkers)])


func test_far_only_after_600_quiet_ticks() -> void:
	var m := _match(true)
	m.w.run_ticks(Far13.LOOK)
	var since: int = m.w.sys_state.far13.bunkers[m.bs[0]].since
	for i in Far13.FAR_AFTER + 2 * Far13.LOOK:
		m.w.step()
		var rec: Dictionary = m.w.sys_state.far13.bunkers[m.bs[0]]
		since = maxi(since, int(rec.since))
		if bool(rec.far):
			break
	check(_far(m.w, m.bs[0]), "it is far in the end")
	check(m.w.tick - since >= 600, "not before 600 ticks (contract section 9), it was %d" % (m.w.tick - since))
	check(m.w.tick - since <= 600 + Far13.LOOK, "and no later than the next look")


func test_reports_are_no_happening() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	for type in ["supply13", "Power13Shortage", "Grid13LineUp"]:
		m.w.events = [{"type": type, "building_id": m.bs[0], "bunker_id": m.bs[0]}]
		Far13.tick(m.w)
		check(_far(m.w, m.bs[0]), "%s only tells how it is doing" % type)
	m.w.events = [{"type": "Network13ShipmentDelivered", "building_id": m.bs[0]}]
	Far13.tick(m.w)
	check(not _far(m.w, m.bs[0]), "a delivery is an arrival")


func test_an_order_brings_back_what_it_names() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	var w: SimWorld = m.w
	check(w.submit({"type": "network13_keep", "issuer": 0, "building_id": m.bs[0], "key": "ore", "amount": 20, "source": m.bs[1]}).ok, "a standing order")
	w.step()
	check_eq(m.bs.map(func(id): return _far(w, id)), [false, false, true, true], "its bunker and the source are near on that tick, the others stay far")
	check_eq(int(w.sys_state.far13.bunkers[m.bs[0]].since), w.tick, "from that tick on")


func test_an_arrival_brings_it_back() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	var w: SimWorld = m.w
	check(w.submit({"type": "network13_ship", "issuer": 0, "building_id": m.bs[1], "to_bunker": m.bs[2], "key": "ore", "pallets": 1}).ok, "a load")
	w.step()
	var seen := {"Mag13Arrived": 0, "Network13ShipmentDelivered": 0}
	for i in 1500:
		for id in m.bs:                              # as if everything before had been long ago
			w.sys_state.far13.bunkers[id].far = true
			w.sys_state.far13.bunkers[id].since = w.tick - 5000
		w.step()
		for e in w.events:
			if seen.has(e.type) and int(e.building_id) == m.bs[2]:
				seen[e.type] += 1
				check(not _far(w, m.bs[2]) and int(w.sys_state.far13.bunkers[m.bs[2]].since) == w.tick, "%s: near on that very tick" % e.type)
				check(_far(w, m.bs[3]), "the bunker behind it stays far")
	check(seen.values().min() > 0, "the train came and so did the load (%s)" % str(seen))


func test_a_raider_in_sight_brings_it_back() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	var w: SimWorld = m.w
	var e: Dictionary = w.entities[m.bs[3]]
	w.spawn_unit(String(w.units_of(1)[0].def), 1, Vector2(e.pos) + Vector2(3, 3))
	w.run_ticks(Far13.LOOK + 1)
	check(not _far(w, m.bs[3]), "an enemy it sees beside its entrance")


func test_a_dead_enemy_is_not_near() -> void:
	var m := _match(true)
	var w: SimWorld = m.w
	var e: Dictionary = w.entities[m.bs[0]]
	var id: int = w.spawn_unit(m.foe, 1, Vector2(e.pos) + Vector2(4, 4))
	w.step()
	check(Far13._enemy_near(w, e, {}), "a foe in sight beside the entrance")
	w.destroy(id, "test")
	check(SimWorld.SimIndex.units_by_owner(w)[1].any(func(u): return int(u.id) == id), "the list of units still has it")
	check(not Far13._enemy_near(w, e, {}), "but it is gone: a match loaded now would not know it")


func test_an_unseen_enemy_changes_nothing() -> void:
	var m := _match(true)
	var w: SimWorld = m.w
	var e: Dictionary = w.entities[m.bs[0]]
	var spot := Vector2(e.pos) + Vector2(4, 4)
	w.spawn_unit(m.foe, 1, spot)
	w.step()
	check(Far13._enemy_near(w, e, {}), "a foe in sight beside the entrance")
	var cell: Vector2i = w.cell_of(spot)
	for y in range(-3, 4):
		for x in range(-3, 4):
			w.fog[0].visible[(cell.y + y) * int(w.map.w) + cell.x + x] = 0
	check(not w.is_visible(0, spot), "now the fog lies on it")
	check(not Far13._enemy_near(w, e, {}), "nobody sees it, so nothing tells the side that it is there")


func test_a_raid_on_a_floor_brings_it_back() -> void:
	for key in ["occupied_by", "raid", "raiders"]:
		var m := _match(true)
		if not _quiet(m):
			return
		var e: Dictionary = m.w.entities[m.bs[1]]
		e.understrike_floors[0][key] = {"occupied_by": 1, "raid": {}, "raiders": [1]}[key]
		check(Far13._raided(e), "%s counts as a raid" % key)
		Far13._look(m.w)
		check(not _far(m.w, m.bs[1]), "%s: near at the look" % key)


func test_new_bunkers_start_near_and_lost_ones_go() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	var w: SimWorld = m.w
	var id: int = m.bs[0]
	w.sys_state.far13.bunkers.erase(id)
	Far13._look(w)
	check(not _far(w, id), "one that was not known starts near")
	w.sys_state.far13.bunkers[999999] = {"far": true, "since": 0, "below": 0}
	w.sys_state.far13.books[999999] = 3
	Far13._look(w)
	check(not w.sys_state.far13.bunkers.has(999999) and not w.sys_state.far13.books.has(999999), "one that is gone is forgotten")


func test_the_view_changes_nothing() -> void:
	var text := FileAccess.get_file_as_string("res://sim/systems/far13.gd").to_lower()
	for word in ["camera", "viewport", "res://presentation", "get_tree", "input.", "time.get", "randi", "randf"]:
		var code := "\n".join(Array(text.split("\n")).filter(func(l): return not l.strip_edges().begins_with("#")))
		check(not code.contains(word), "far13 never asks for '%s'" % word)


func test_books_count_the_far_steps() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	m.w.run_ticks(3 * C3.PEOPLE_TICKS)
	for id in m.bs:
		if _far(m.w, id):
			check(int(m.w.sys_state.far13.books.get(id, 0)) >= 2, "population steps taken while far are counted")
	check(Far13.check(m.w).is_empty(), "the check finds nothing")
	m.w.sys_state.far13.bunkers[m.bs[0]] = {"far": true, "since": m.w.tick, "below": 0}
	check_eq(Far13.check(m.w).size(), 1, "and finds a far bunker in which something just happened")


# ---------------------------------------------------------------- the kept lists
func test_kept_lists_follow_every_change() -> void:
	var m := _match(true)
	if not _quiet(m):
		return
	var w: SimWorld = m.w
	var id: int = m.bs[0]
	var e: Dictionary = w.entities[id]
	var rec: Dictionary = People13.record(w, id)
	var last := [""]
	var same := func(what: String, changes := true) -> void:      # changes: this really alters the list, or the step would show nothing
		for i in 2:       # once made, once taken from the kept ones
			check_eq(var_to_str(Far13.modules(w, e, rec)), var_to_str(Life13.modules(w, e, rec)), "modules: " + what)
			check_eq(Far13.jobs(w, e), People13.jobs_for(e), "jobs: " + what)
		var now := var_to_str(Life13.modules(w, e, rec))
		check((now != last[0]) == changes, "%s: the list %s" % [what, "is another one" if changes else "stays"])
		last[0] = now
	same.call("as they are")
	var farm: Dictionary = e.understrike_floors[0]
	farm.room = {"id": 5, "type": "hydroponics", "remaining_ticks": 0}
	same.call("a new room")
	Xeno.place_arrive(rec, "adult", "idle", 7)
	rec.jobs = People13.jobs_for(e)
	People13.assign(w, e, rec)
	same.call("hands for it")
	var grid: Dictionary = w.sys_state.power13[id]
	grid.on = not bool(grid.on)
	same.call("light changed")
	grid.on = not bool(grid.on)
	same.call("light as before")
	farm.room.enabled = false
	same.call("the room off")
	farm.room.enabled = true
	same.call("the room on")
	Life13.record(w, id).held = {int(farm.id): "store_full"}
	same.call("a held floor")
	Life13.record(w, id).erase("held")
	same.call("no longer held")
	var job := Xeno.cohort("adult", String(Life13.modules(w, e, rec)[0].posts[0].job))
	check(rec.cohorts[job].size() > 0, "somebody works there")
	rec.cohorts[job].pop_back()
	same.call("fewer hands")
	var mine: Dictionary = Far13.jobs(w, e)
	mine["nobody"] = 3
	same.call("the list that was handed out was changed", false)


func test_jobs_and_homes_twice_are_the_same() -> void:
	for s in [1, 4]:
		var m := _match(false, s)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		for i in 1600:
			var act := _acts(rng, true)
			if not act.is_empty():
				_happen(m, act)
			m.w.step()
			if m.w.tick % C3.PEOPLE_TICKS != 0:
				continue
			for id in m.bs:
				var rec: Dictionary = People13.record(m.w, id)
				var look := var_to_bytes([rec, Life13.of(m.w, m.w.entities[id]).manual])
				var copy: Dictionary = rec.duplicate(true)
				var manual: Dictionary = Life13.of(m.w, m.w.entities[id]).manual.duplicate(true)
				People13.assign(m.w, m.w.entities[id], rec)
				People13._house(m.w.entities[id], rec)
				check(var_to_bytes([rec, Life13.of(m.w, m.w.entities[id]).manual]) == look, "seed %d, tick %d: jobs and homes are as if just done" % [s, m.w.tick])
				check(copy.size() == rec.size() and manual.size() >= 0, "the record keeps its fields")


## Whatever changes about a bunker's people, their work, homes and floors, the short way ends where the long one does.
func test_settling_sees_every_change() -> void:
	var m := _match(false)
	var w: SimWorld = m.w
	var id: int = m.bs[0]
	var e: Dictionary = w.entities[id]
	var rec: Dictionary = People13.record(w, id)
	var steps := {
		"as it is": func() -> void: pass,
		"people without work": func() -> void: Xeno.place_arrive(rec, "adult", "idle", 9),
		"a farm": func() -> void:
			e.understrike_floors[0].room = {"id": 5, "type": "hydroponics", "remaining_ticks": 0}
			rec.jobs = People13.jobs_for(e),
		"other work": func() -> void: rec.jobs[rec.jobs.keys()[0]] = int(rec.jobs.values()[0]) + 2,
		"two changed places": func() -> void:
			var busy: Array = rec.cohorts.keys().filter(func(k): return String(k).begins_with("adult") and k != Xeno.IDLE and not rec.cohorts[k].is_empty())
			rec.cohorts[Xeno.IDLE] = rec.cohorts.get(Xeno.IDLE, []) + [rec.cohorts[busy[0]].pop_back()],
		"the player's choice": func() -> void: Life13.of(w, e).manual[rec.cohorts[Xeno.IDLE][0]] = rec.jobs.keys().back(),
		"nobody has a home": func() -> void: rec.home = {},
		"bunks off": func() -> void: e.understrike_floors[1].room = {"id": 6, "type": "residential", "remaining_ticks": 0}}
	var worked := 0
	for what in steps:
		steps[what].call()
		var b: Dictionary = e.duplicate(true)
		var other: Dictionary = rec.duplicate(true)
		var manual: Dictionary = Life13.of(w, e).manual.duplicate(true)
		var before := var_to_bytes(rec)
		People13._settle(w, e, rec)
		var mine := var_to_bytes([rec, Life13.of(w, e).manual])
		worked += int(var_to_bytes(rec) != before)
		Life13.of(w, e).manual = manual
		People13.assign(w, b, other)
		People13._house(b, other)
		check(var_to_bytes([other, Life13.of(w, e).manual]) == mine, what + ": settled as the long way does it")
	check(worked >= 5, "%d of the changes had something to settle" % worked)


# ---------------------------------------------------------------- the speed work: old and new say the same
func test_no_raider_beyond_earshot() -> void:
	var worst: float = sqrt(Raids13.RANGE_SQ)
	worst = maxf(worst, float(Signature13.REACH.values().max()) * 1.5)
	check(worst < Raids13.EARSHOT, "the loudest borer is heard %.1f tiles off, less than EARSHOT" % worst)


func test_near_finds_all_that_could_hear() -> void:
	var m := _match(false)
	var w: SimWorld = m.w
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		w.spawn_unit(String(w.units_of(1)[0].def), 1, Vector2(rng.randf_range(2, 90), rng.randf_range(2, 90)))
	w.step()
	var boxes: Array = [Raids13._reach_box([Vector2i(30, 30), Vector2i(50, 32)]), Raids13._reach_box([]), Raids13._reach_box([Vector2i(70, 60)])]
	var all: Dictionary = Raids13._candidates(w)
	var near: Dictionary = Raids13._near(w, boxes)
	var expected: Array = all.get(1, []).filter(func(u): return boxes.any(func(b): return b.has_point(u.pos))).map(func(u): return int(u.id))
	check(expected.size() > 3 and expected.size() < all.get(1, []).size(), "some near, some not")
	check_eq(near.get(1, []).map(func(u): return int(u.id)), expected, "the same units in the same order")


## _detect_raids as it was: every unit of the match against every approach.
func _old_detect(w: SimWorld, entrance: Dictionary, approaches: Array) -> void:
	for unit in SimWorld.SimIndex.of(w, "unit"):
		var fid := int(unit.owner)
		if not w.ai_state.has(fid) or w.is_ally(fid, int(entrance.owner)) or w.factions[fid].faction_def not in ["human_b", "machine"]:
			continue
		if Content.unit(unit.def).get("move_class") == "air" or unit.has("garrisoned_in"):
			continue
		var closest := {}
		var distance := 36.0
		for site in approaches:
			var d := Vector2(unit.pos).distance_squared_to(site.pos)
			if d <= distance and w.is_visible(fid, site.pos):
				closest = site
				distance = d
		if not closest.is_empty():
			closest.attackers[fid] = int(closest.attackers.get(fid, 0)) + 1


func test_raids_are_detected_as_before() -> void:
	var m := _match(false)
	var w: SimWorld = m.w
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 80:
		w.spawn_unit(String(w.units_of(1)[0].def), 1, Vector2(rng.randf_range(20, 60), rng.randf_range(20, 60)))
	w.run_ticks(40)
	var found := 0
	for round in 30:
		var sites: Array = []
		for k in 4:
			sites.append(Vector2(rng.randf_range(18, 62), rng.randf_range(18, 62)))
		sites.append(sites[0])         # two approaches in one place: the later one wins
		var a: Array = sites.map(func(p): return {"floor": {"id": -1, "raid_after": 1 << 40}, "pos": p, "attackers": {}})
		a.append({"floor": {"id": -2, "raid_after": 0}, "pos": Vector2(-500, -500), "attackers": {}})      # one floor that may be raided, or nobody is counted
		var b: Array = a.duplicate(true)
		Understrike._detect_raids(w, w.entities[m.bs[0]], a)
		_old_detect(w, w.entities[m.bs[0]], b)
		check_eq(a.map(func(s): return s.attackers), b.map(func(s): return s.attackers), "round %d" % round)
		for s in b:
			found += s.attackers.size()
	check(found > 10, "raiders were found (%d)" % found)


func test_a_still_hall_is_left_alone() -> void:
	var m := _match(false)
	var w: SimWorld = m.w
	var stills := 0
	var moves := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 1500:
		var act := _acts(rng, true)
		if not act.is_empty():
			_happen(m, act)
		w.step()
		for t in w.sys_state.maglev13.terminals.values():
			if not Yard13._still(w, t):
				moves += 1
				continue
			stills += 1
			var loads: bool = t.berths.values().any(func(id): return String(w.sys_state.rail13.trains.get(int(id), {}).get("state", "")) == "loading")
			if i % 20 != 0 and not loads:
				continue
			var copy: SimWorld = SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))
			var before := copy.state_hash()
			for other in copy.sys_state.maglev13.terminals.values():
				if var_to_bytes(other) == var_to_bytes(t):
					Yard13._move(copy, other)
			if not check_eq(copy.state_hash(), before, "tick %d: the steps of a still hall change nothing" % w.tick):
				return
	check(stills > 500 and moves > 20, "halls stood still %d times and moved %d times" % [stills, moves])


## A train that loads calls people out of an empty hall: from its first tick there the hall is no longer left alone.
func test_a_loading_train_wakes_a_still_hall() -> void:
	var w: SimWorld = _match(false).w
	var seen := 0
	for i in 1500:
		w.step()
		if w.sys_state.rail13.trains.is_empty():
			continue
		for t in w.sys_state.maglev13.terminals.values():
			if not Yard13._still(w, t):
				continue
			var copy: SimWorld = SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))
			var hall: Dictionary = copy.sys_state.maglev13.terminals.values().filter(func(o): return var_to_bytes(o) == var_to_bytes(t))[0]
			var train: Dictionary = copy.sys_state.rail13.trains.values()[0]
			for track in Yard13.BERTHS:
				hall.berths[track] = int(train.id)
				train.state = "riding"
				check(Yard13._still(copy, hall), "%s: a train that does not load leaves the hall still" % track)
				train.state = "loading"
				check(not Yard13._still(copy, hall), "%s: a train that loads wakes the hall" % track)
				hall.berths[track] = -1
			seen += 1
		if seen > 0:
			break
	check(seen > 0, "a still hall was seen while a train was about")


func test_located_goods_in_one_pass() -> void:
	var m := _match(false)
	var w: SimWorld = m.w
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 700:
		var act := _acts(rng, true)
		if not act.is_empty():
			_happen(m, act)
		w.step()
		if i % 10 != 0:
			continue
		var sums: Dictionary = Stock13._all_located(w.sys_state.network13)
		for fid in w.factions:
			for key in Stock13.KEYS:
				check_eq(int(sums.get(int(fid), {}).get(key, 0)), Stock13.located(w, int(fid), key), "tick %d, side %d, %s" % [w.tick, int(fid), key])


func test_held_ways_never_outlive_their_pass() -> void:
	var m := _match(false)
	var w: SimWorld = m.w
	for i in 420:
		w.step()
		if not check(not w.cache.has("mag13_pass"), "tick %d: the list of lines is let go" % w.tick):
			return
	var before: Array = Mag.route(w, m.bs[0], m.bs[3])
	check(not before.is_empty(), "there is a way")
	var lid: int = w.sys_state.rail13.tracks.keys()[1]
	w.sys_state.rail13.tracks[lid].cut = [5]
	w.sys_state.network13.links[lid].state = "blocked"
	check(Mag.route(w, m.bs[0], m.bs[3]).is_empty(), "a cut line is seen at once")


## Food12._morale_ceiling as it was.
func _old_ceiling(w: SimWorld, fid: int, hs: int) -> void:
	var floor_m := float(Content.rules().get("morale", {}).get("rally_at", 60)) + Food12.FLOOR_OVER_RALLY
	for e in w.units_of(fid):
		if not e.has("morale"):
			continue
		var top := float(Content.unit(String(e.def)).get("morale", 100))
		var cap := maxf(minf(floor_m, top), top - Food12.DRAIN_PER_SEC * float(hs))
		if float(e.morale) > cap:
			e.morale = cap


func test_the_hungry_lose_heart_as_before() -> void:
	var w := _world(RULES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var defs: Array = Content.table("units").keys().filter(func(d): return String(Content.unit(d).get("faction", "human_a")) in ["human_a", ""])
	for i in 60:
		w.spawn_unit(defs[rng.randi() % defs.size()], rng.randi() % 2, Vector2(rng.randf_range(20, 60), rng.randf_range(20, 60)))
	var lowered := 0
	var tops := {}
	for hs in [0, 1, 20, 45, 79, 200]:
		for e in w.units_of(0) + w.units_of(1):
			e.morale = [100, 100.0, 64.5, 65.0, 30.0, 88.25][rng.randi() % 6]
			tops[Content.unit(String(e.def)).get("morale", 100)] = true
		var dead: Dictionary = w.units_of(0)[3]      # gone since the list of units was made
		w.entities.erase(int(dead.id))
		dead.morale = 100.0
		var was: Array = w.units_of(0).map(func(e): return e.morale)
		var copy: SimWorld = SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))
		_old_ceiling(copy, 0, hs)
		Food12._morale_ceiling(w, 0, hs)
		check_eq(w.state_hash(), copy.state_hash(), "hungry for %d s" % hs)
		check_eq(dead.morale, 100.0, "who is gone is left alone")
		var now: Array = w.units_of(0).map(func(e): return e.morale)
		for i in now.size():
			lowered += int(now[i] < was[i])
	check(lowered > 40 and tops.size() > 1, "%d times morale was held down, %d kinds of soldier" % [lowered, tops.size()])


## UnderstrikeFloor11.tick as it was: everything called for every floor.
func _old_floors(w: SimWorld) -> void:
	var F = SimWorld.UnderstrikeFloor11
	var ids: Array = w.sys_state.get(Understrike.SECTORS, {}).keys()
	ids.sort()
	for id in ids:
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.get("def") != Understrike.ENTRANCE or entrance.get("understrike_floors", []).is_empty():
			continue
		for floor in entrance.understrike_floors:      # _ensure_positions
			for list in [floor.get("vehicles", []), Understrike.infantry_on_floor(entrance, int(floor.id))]:
				if not list.is_empty():
					F._ensure_positions(entrance, w.sys_state.has("network13"))
		var powered := Understrike.bunker_has_power(w, entrance)
		for floor in entrance.understrike_floors:
			if floor.has("rear_stair") and powered and int(floor.rear_stair.remaining_ticks) > 0:
				floor.rear_stair.remaining_ticks = int(floor.rear_stair.remaining_ticks) - 1
				if int(floor.rear_stair.remaining_ticks) == 0:
					w.emit("UnderstrikeStairwayOpened", {"building_id": entrance.id, "floor_id": floor.id})
			Works11.tick_floor(w, entrance, floor, powered)
			F._tick_wings(w, entrance, floor, powered)
			F._tick_lockdown(w, entrance, floor, powered)
			F._tick_raiders(w, floor)
		var levels: Array = entrance.understrike_floors
		for i in levels.size():
			if i > 0 and levels[i - 1].has("rear_stair"):
				levels[i].rear_up = int(levels[i - 1].rear_stair.get("remaining_ticks", 0))
			else:
				levels[i].erase("rear_up")
		if bool(entrance.get("auto_reinforce", false)) and w.tick % 20 == int(entrance.id) % 20:
			F._auto_reinforce(w, entrance)
		if w.sys_state.has("network13"):
			Trips13.prune_overlaps(w, entrance)
			Trips13.retry_parks(w, entrance)
		F._tick_transfer(w, entrance)
		for unit in F.bunker_units(entrance):
			F._tick_unit(w, entrance, unit)


func test_floors_tick_as_before() -> void:
	var w := _world(RULES.merged({"civil13": false, "maglev13": false, "grid13": false, "rail13": false}, true))
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 6):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
			Understrike.setup_practice(w, e)
			for depth in [4, 5]:
				e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
			break
	w.step()
	var start := var_to_bytes(w.to_dict())
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var F11 = SimWorld.UnderstrikeFloor11
	var changed := 0
	var events := {}
	for round in 120:
		var a: SimWorld = SimWorld.from_dict(bytes_to_var(start))
		a.tick += rng.randi() % 20
		var e: Dictionary = a.entities.values().filter(func(x): return x.get("def", "") == Understrike.ENTRANCE)[0]
		if rng.randi() % 3 == 0:
			e.understrike_infantry = []
		if rng.randi() % 3 == 0:
			e.understrike_floors[0].vehicles = []
		e.auto_reinforce = rng.randi() % 2 == 0
		for floor in e.understrike_floors:
			for unit in floor.get("vehicles", []) + e.get("understrike_infantry", []):
				if rng.randi() % 3 == 0:
					unit.erase("ufp")
				if rng.randi() % 3 == 0 and F11.is_vehicle(e, unit):
					unit[Trips13.OVERLAP_START] = {999: -0.5}      # a hull that is gone: Trips13.prune_overlaps takes it away
			var some := {"raid": {"strength": 1 + rng.randi() % 5, "pressure": rng.randi() % 20, "fid": 1}, "occupied_by": 1, "raiders": [], "lock_seen": true, "lock_auto": true, "lockdown": true,
				"rear_up": 7, "rear_stair": {"remaining_ticks": rng.randi() % 3}, "blockage": {"clearing": 1 + rng.randi() % 3},
				"works": [{"id": 900 + round, "kind": "wing", "template": "workshop", "state": "fitting", "fit_ticks": 1 + rng.randi() % 3, "cells": [], "done": 0, "doors": [], "origin": Vector2i(20, 3), "dir": Vector2i(1, 0)}]}
			for key in some:
				if rng.randi() % 5 == 0 and not (key == "works" and round % 2 == 0):
					floor[key] = some[key]
		var before := a.state_hash()
		var b: SimWorld = SimWorld.from_dict(bytes_to_var(var_to_bytes(a.to_dict())))
		for i in 3:
			a.events = []
			b.events = []
			SimWorld.UnderstrikeFloor11.tick(a)
			_old_floors(b)
			if not check_eq(a.state_hash(), b.state_hash(), "round %d, pass %d: the same floors" % [round, i]) or not check_eq(str(a.events), str(b.events), "round %d: the same events" % round):
				return
			for ev in a.events:
				events[ev.type] = true
			a.tick += 1
			b.tick += 1
		changed += int(a.state_hash() != before)
	check(changed > 100 and events.size() >= 3, "%d of 120 rounds did something, events %s" % [changed, str(events.keys())])
