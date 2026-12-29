extends "res://tests/rail13_base.gd"
## G13 slice 7 VEH-03: the twelve borer branches. Each raises exactly one thing its borer already does; each is shown at work in the simulation three times:
## without the branch, with it, and with the part broken that it needs. Then takeovers of a half-bored tile, other sides, refits, saves and random play.
## The numbers are the contract's, written out here on purpose: a changed table must be seen.

const SaveSystem = preload("res://sim/save_system.gd")
const D := preload("res://sim/systems/design13.gd")
const CS7 := preload("res://sim/systems/content13_s7.gd")
const Parts := preload("res://sim/systems/borer_parts13.gd")
const Works := preload("res://sim/systems/understrike_works11.gd")
const Damage := preload("res://sim/systems/damage.gd")
const Command13 := preload("res://sim/systems/command13.gd")

const CARDS := [   # borer, branch, field, from, to, credits, ore
	["a_mb_wraith", "deep_echo", "survey_ticks", 200, 400], ["a_mb_needle", "long_ear", "raid_warning", 60, 100],
	["a_mb_viper", "quick_fang", "bore_ticks", 85, 70], ["a_mb_delver", "hard_bite", "hard_rock_work", 1, 2],
	["a_mb_badger", "full_squad", "seats", 8, 12], ["a_mb_striker", "hot_swap", "cooldown", 600, 400],
	["a_mb_watchdog", "crossfire", "raid_guns", 2, 3], ["a_mb_ironclad", "ram_prow", "full_strength", 100, 120],
	["a_mb_titan", "roof_master", "shoring_discount", 50, 75], ["a_mb_leviathan", "second_shift", "gallery_tile", 100, 80],
	["a_mb_phantom", "far_reach", "exit_range", 14, 20], ["a_mb_atlas", "continuous_liner", "lining_tile", 100, 75],
]
## The parts each branch needs: one of them broken takes it away. Written out here too, so that a changed table is seen.
const NEEDS := {"deep_echo": ["sensors", "power"], "long_ear": ["sensors", "power"], "quick_fang": ["cutter", "power"], "hard_bite": ["cutter", "power"],
	"full_squad": ["bay"], "hot_swap": ["cutter", "power"], "crossfire": ["weapon", "power"], "ram_prow": ["armour"], "roof_master": ["cutter", "power"],
	"second_shift": ["cutter", "power"], "far_reach": ["sensors", "cutter", "power"], "continuous_liner": ["cutter", "power"]}


# ================================================================ fixture
func _w(extra := {}) -> SimWorld:
	var w := _world({"design13": true}.merged(extra, true))
	w.factions[0].stock.salvage = 50000
	return w


## Side 1 is not Modern Human.
func _foreign() -> SimWorld:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = "human_b"
	sides[1].ai = false
	return _w({"sides": sides})


func _branch(w: SimWorld, unit: Dictionary, pid: String) -> void:
	D.fit(w, unit, {"branch": pid}, "", -1, {})


func _break(w: SimWorld, unit: Dictionary, part: String) -> void:
	Parts.wear(w, unit, part, 100000)


func _do(w: SimWorld, cmd: Dictionary) -> String:
	return rejected_reason(do_cmd(w, int(cmd.get("issuer", 0)), cmd))


func _us(type: String, e: Dictionary, floor: Dictionary, extra := {}) -> Dictionary:
	return _cmd(type, e, {"floor_id": int(floor.id)}.merged(extra))


func _raid(w: SimWorld, floor: Dictionary, strength := 8, opens := 1000000) -> void:
	floor.raid = {"owner": 1, "strength": strength, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick + opens}


## The states every branch is measured in: [name, prepare(unit)].
func _states(w: SimWorld, pid: String, part: String) -> Array:
	return [["plain", func(_u): pass], ["branch", func(u): _branch(w, u, pid)], ["broken", func(u): _break(w, u, part)], ["mended", func(u): u.erase("parts13")],
		["standard again", func(u): D.fit(w, u, {}, "", -1, {})]]


## A Leviathan at the face of a link from a to b, `tiles` long: {a, b, unit, link, pa, pb}.
func _link_bore(w: SimWorld, tiles: int, pid := "") -> Dictionary:
	var bs := _bunkers(w, 2)
	bs[0].understrike_floors[0].erase("room")
	var pa := _portal(w, bs[0])
	var pb := _portal(w, bs[1])
	var at := Floor11.floor_index(bs[0], int(w.sys_state.network13.portals[pa].floor_id))
	var lev := _park(w, bs[0], "a_mb_leviathan", at)
	if pid != "":
		_branch(w, lev, pid)
	_ok(w, _cmd("network13_connect", bs[0], {"portal_id": pa, "to_portal_id": pb, "vehicle_id": int(lev.id)}), "connect")
	var link: Dictionary = w.sys_state.network13.links.get(int(w.sys_state.network13.portals[pa].link), {})
	link.route = range(tiles + 1).map(func(i): return Vector2i(8 + i, 34))
	link.length = tiles
	return {"a": bs[0], "b": bs[1], "unit": lev, "link": link, "pa": pa, "pb": pb, "floor": bs[0].understrike_floors[at]}


func _booked(w: SimWorld, cause: String, key := "ore") -> int:
	var n := 0
	for entry in w.factions[0].journal:
		if String(entry.cause) == cause:
			n -= int(entry.get(key, 0))
	return n


## Ticks of work from the first tile to the last of a job, driving there not counted.
func _work_ticks(w: SimWorld, link: Dictionary, key: String, open: Callable) -> int:
	_run(w, 2000, func(): return not Links13.arriving(w, link))
	var start := w.tick
	var n := 0
	while not open.call() and n < 4000:
		_run(w, 1)
		n += 1
	check(open.call(), "%s: finished" % key)
	return w.tick - start


# ================================================================ the tables
func test_each_branch_raises_one_thing_its_borer_has() -> void:
	check_eq(CS7.BRANCHES.size(), 12, "twelve")
	var fields := {}
	for row in CARDS:
		var b: Dictionary = CS7.BRANCHES[row[1]]
		check_eq([b.base, b.field, int(b.from), int(b.to)], [row[0], row[2], row[3], row[4]], "%s: the contract's numbers" % row[1])
		check(not fields.has(row[2]), "%s: nobody else touches %s" % [row[1], row[2]])
		fields[row[2]] = true
		var def := Content.unit(row[0])
		var has := {"support": int(def.get("understrike_support", {}).get(row[2], 0)), "hp": 100, "tile": 100}
		has.value = {"bore_ticks": int(def.get("understrike_bore_ticks", 0)), "seats": int(def.get("cargo_slots", 0)), "cooldown": int(def.get("understrike_bore_cooldown", 0)),
			"exit_range": Understrike.CHOSEN_EXIT_RANGE if bool(def.get("understrike_bore_site", false)) else 0}.get(row[2], 0)
		check_eq(int(has[b.how]), int(row[3]), "%s: the borer has %s %d without it" % [row[1], row[2], row[3]])
		if b.how == "tile":
			check(int(def.get("understrike_support", {}).get("vehicle_gallery", 0)) > 0 if row[2] == "gallery_tile" else int(def.get("understrike_lining_ore", 0)) > 0, "%s: it does this work" % row[1])
		var cost: Dictionary = Content.production(row[0]).cost
		check_eq(D.pack_price(row[0], row[1]), {"credits": roundi(int(cost.credits) * 0.04) * 10, "salvage": 0, "ore": roundi(int(cost.get("ore", 0)) * 0.04) * 10}, "%s: 40 %% of its price" % row[1])
		check_eq(D.pack_ticks(row[0], row[1]), int(Content.production(row[0]).train_time) * 10, "%s: half its time" % row[1])


func test_only_its_own_borer_takes_a_branch() -> void:
	var w := _foreign()
	for row in CARDS:
		for other in CARDS:
			var why := D.legal(w, 0, other[0], {"branch": row[1]})
			check_eq(why, "" if other == row else "The %s does not fit the %s." % [CS7.BRANCHES[row[1]].name, Content.unit(other[0]).name], "%s on %s" % [row[1], other[0]])
		check_eq(D.offered(w, 0, row[0]).branch, [row[1]], "one branch, one choice")
	check(D.legal(w, 0, "mbt", {"branch": "hard_bite"}) != "" and D.legal(w, 1, "a_mb_delver", {"branch": "hard_bite"}) != "", "no tank, no other side")
	var e: Dictionary = _bunkers(w, 1)[0]
	var unit := _park(w, e, "a_mb_delver")
	for packs in [{"branch": 3}, {"branch": ["hard_bite"]}, {"branch": ""}, {"branch": "nothing"}, {"drive": "hard_bite"}, {"branch": "engine"}]:
		check(_do(w, _cmd("retrofit13_order", e, {"building_id": int(e.id), "vehicle_id": int(unit.id), "packs": packs})) != "", "refused: %s" % str(packs))
	check(not unit.has("design13"), "nothing was fitted")


func test_the_card_says_what_it_does() -> void:
	var w := _w()
	var words := {"deep_echo": "Deep Echo: a contact report lasts 20 s longer instead of 10 s", "long_ear": "Long Ear: raids need 5 s more to open instead of 3 s",
		"quick_fang": "Quick Fang: bores an exit in 3.5 s instead of 4.25 s", "hard_bite": "Hard Bite: 2 extra steps of work on a floor in hard rock instead of 1",
		"full_squad": "Full Squad Hold: 12 seats instead of 8", "hot_swap": "Hot Swap: cools down for 20 s after a bore instead of 30 s",
		"crossfire": "Crossfire: fights a raid like 3 soldiers instead of 2", "ram_prow": "Ram Prow: 120 % of its full strength instead of 100 %",
		"roof_master": "Roof Master: shoring a fault costs 75 % less instead of 50 %",
		"second_shift": "Second Shift: a tile of a vehicle gallery or link takes 80 % of the time instead of 100 %",
		"far_reach": "Far Reach: opens its exit up to 20 tiles away instead of 14", "continuous_liner": "Continuous Liner: lining a tile of a link takes 75 % of the time instead of 100 %"}
	for row in CARDS:
		check_eq(D.effect_lines(row[0], {"branch": row[1]}), [words[row[1]]], "%s in words" % row[1])
		var unit: Dictionary = w.entities[w.spawn_unit(row[0], 0, Vector2(20.5, 20.5))]
		check_eq(D.branch_card(w, unit), {}, "no branch, no line")
		_branch(w, unit, row[1])
		var card := D.branch_card(w, unit)
		check_eq([card.id, card.words, card.now, card.why], [row[1], words[row[1]], row[4], ""], "%s: its card" % row[1])
		check(NEEDS[row[1]].all(func(p): return Parts.parts_of(row[0]).has(p)), "%s: it has the parts it needs" % row[1])
		for part in Parts.ORDER:
			if not Parts.parts_of(row[0]).has(part):
				continue
			unit.erase("parts13")
			_break(w, unit, part)
			var takes: bool = (NEEDS[row[1]] as Array).has(part)
			card = D.branch_card(w, unit)
			check_eq(int(card.now), int(row[3]) if takes else int(row[4]), "%s with a broken %s" % [row[1], part])
			check_eq(String(card.why).contains(Parts.NAMES[part]), takes, "%s: and why: %s" % [row[1], card.why])
			var line: Dictionary = Parts.card(w, unit).filter(func(r): return r.part == part)[0]
			check_eq(String(line.effect).contains("Its %s does not work until this is mended." % CS7.BRANCHES[row[1]].name), takes, "%s: the part says it too: %s" % [row[1], line.effect])
		w.entities.erase(int(unit.id))
		w.cache.erase("sim_index")


func test_a_part_that_breaks_tells_the_owner() -> void:
	var w := _w()
	var unit: Dictionary = w.entities[w.spawn_unit("a_mb_wraith", 0, Vector2(20.5, 20.5))]
	_branch(w, unit, "deep_echo")
	w.events.clear()
	_break(w, unit, "drive")
	_break(w, unit, "sensors")
	var said: Array = w.events.filter(func(ev): return ev.type == "Borer13PartBroken").map(func(ev): return ev.effect)
	check_eq(said, ["Crawls on the surface.", "Reads and hears nothing. Its Deep Echo does not work until this is mended."], "only the part it needs names the branch")


# ================================================================ the floor's helpers
func test_deep_echo() -> void:
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var unit := _park(w, e, "a_mb_wraith", 1)
	_raid(w, floor)
	var want := {"plain": 400, "branch": 600, "broken": 200, "mended": 600, "standard again": 400}
	for s in _states(w, "deep_echo", "sensors"):
		s[1].call(unit)
		floor.erase("survey_until")
		check_eq(_do(w, _us("understrike_survey_sector", e, floor)), "", "%s: surveyed" % s[0])
		check_eq(int(floor.survey_until) - w.tick, want[s[0]] , "%s: ticks of the report" % s[0])


func test_long_ear() -> void:
	var opens := {}
	for state in ["none", "plain", "branch", "broken", "below", "captured"]:
		var sides: Array = SimWorld.default_config().sides.duplicate(true)
		sides[1].faction = "machine"
		sides[1].ai = true
		var w := _w({"sides": sides})
		w.ai_state[1].next_think_tick = 1 << 40
		var e: Dictionary = _bunkers(w, 1)[0]
		var floor: Dictionary = e.understrike_floors[0]
		floor.erase("room")   # no Workshop that mends the broken one
		if state != "none":
			var unit := _park(w, e, "a_mb_needle", 0)
			if state != "plain":
				_branch(w, unit, "long_ear")
			if state == "broken":
				_break(w, unit, "sensors")
		if state == "below":
			check_eq([Understrike._raid_warning(e, e.understrike_floors[1]), Understrike._raid_warning(e, e.understrike_floors[2])], [100, 0], "the floor below too, not two down")
			continue
		if state == "captured":
			e.owner = 1
			check_eq(Understrike._raid_warning(e, floor, Understrike.plain_side(w, e)), 60, "for another side it hears like a plain Needle")
			continue
		w.tick = 599
		w.step()
		for i in 3:
			w.spawn_unit(String(w.units_of(1)[0].def), 1, Vector2(e.pos) + Vector2(2.0, float(i) - 1.0))
		for i in 60:
			w.step()
			if floor.has("raid"):
				break
		if check(floor.has("raid"), "%s: the raid is seen" % state):
			opens[state] = int(floor.raid.opens_at) - w.tick
	check_eq([opens.plain - opens.none, opens.branch - opens.none, opens.broken - opens.none], [60, 100, 0], "ticks of warning: plain, branch, broken")


func test_quick_fang() -> void:
	var want := {"plain": 85, "branch": 70, "broken": -1, "mended": 70, "standard again": 85}
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var unit := _park(w, e, "a_mb_viper", 1)
	for s in _states(w, "quick_fang", "cutter"):
		s[1].call(unit)
		var order := _us("understrike_bore_exit", e, floor, {"vehicle_id": int(unit.id)})
		if want[s[0]] < 0:
			check(w.preview_command(order).contains("cutter head is broken"), "%s: refused: %s" % [s[0], w.preview_command(order)])
			continue
		if not _ok(w, order, s[0]):
			return
		check_eq(int(floor.boring.total), want[s[0]], "%s: what the floor shows" % s[0])
		var from := w.tick - 1   # the order's own tick
		_run(w, 200, func(): return floor.has("surface_exit"))
		check(absi(w.tick - from - want[s[0]]) <= 1, "%s: open after %d ticks" % [s[0], w.tick - from])
		check_eq(int(floor.exit_clearance), 0, "%s: for infantry only, as ever" % s[0])
		for k in ["surface_exit", "exit_ready_at", "exit_clearance", "boring"]:
			floor.erase(k)
	_books_ok()


func test_the_fastest_borer_is_the_one_with_the_branch() -> void:
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var a := _park(w, e, "a_mb_viper", 1)
	var b := _park(w, e, "a_mb_viper", 1)
	check_eq(int(Understrike._exit_borer(w, floor).id), int(a.id), "equal: the first")
	_branch(w, b, "quick_fang")
	check_eq(int(Understrike._exit_borer(w, floor).id), int(b.id), "the faster one, unasked")
	_do(w, _us("understrike_bore_exit", e, floor))
	check_eq([int(floor.boring.borer), int(floor.boring.total)], [int(b.id), 70], "and it is the one that bores")
	floor.vehicles.erase(a)
	floor.erase("boring")
	var striker := _park(w, e, "a_mb_striker", 1)
	check_eq(int(Understrike._exit_borer(w, floor).id), int(striker.id), "a Striker stays the fastest")
	striker.bore_ready_at = w.tick + 100
	_break(w, b, "power")
	check(Understrike._exit_borer(w, floor).is_empty(), "a broken one is not asked")


func test_hard_bite() -> void:
	var want := {"hard rock": {"plain": 120, "branch": 80, "broken": 240, "mended": 80, "standard again": 120}, "soft rock": {"plain": 240, "branch": 240, "broken": 240}}
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var unit := _park(w, e, "a_mb_delver", 2)
	e.understrike_floors[2].erase("room")
	e.understrike_floors[2].next_stratum = Understrike.rock_at(w, e.cell, 4)
	for rock in want:
		for s in _states(w, "hard_bite", "cutter"):
			if not want[rock].has(s[0]):
				continue
			s[1].call(unit)
			if not _ok(w, _cmd("understrike_expand_floor", e), "%s, %s" % [rock, s[0]]):
				return
			var job: Dictionary = w.sys_state[Understrike.JOBS][int(e.id)]
			job.rock = rock
			job.remaining_ticks = 240
			var from := w.tick
			for i in 400:
				w.step()
				if e.understrike_floors.size() == 4:
					break
			check(absi(w.tick - from - want[rock][s[0]]) <= 1, "%s, %s: %d ticks for %d" % [rock, s[0], w.tick - from, want[rock][s[0]]])
			check_eq(Understrike._borer_support(e.understrike_floors[2], "dig_work"), 0 if s[0] == "broken" else 1, "its help with plans is the old one")
			e.understrike_floors.pop_back()
		D.fit(w, unit, {}, "", -1, {})
		unit.erase("parts13")


func test_full_squad() -> void:
	var w := _foreign()
	var c: Dictionary = w.entities[w.spawn_unit("a_mb_badger", 0, Vector2(30.5, 30.5))]
	var men: Array = []
	for i in 14:
		men.append(w.spawn_unit("rifleman", 0, Vector2(29.5 + 0.2 * (i % 7), 29.5 + 2.0 * (i / 7))))
	var load_all := func() -> int:
		do_cmd(w, 0, {"type": "load", "issuer": 0, "carrier": int(c.id), "unit_ids": men.filter(func(id): return w.entities.has(id))})
		_run(w, 200)
		return (c.get("cargo", []) as Array).size()
	check_eq(load_all.call(), 8, "eight without the branch")
	var more := {"type": "load", "issuer": 0, "carrier": int(c.id), "unit_ids": men.filter(func(id): return w.entities.has(id))}
	check_eq(w.preview_command(more), "The transport is full.", "and full")
	_branch(w, c, "full_squad")
	check_eq([SimWorld.Transport.seats(c), SimWorld.Transport.free_slots(c)], [12, 4], "four seats more")
	_break(w, c, "bay")
	check(w.preview_command(more).contains("troop bay is broken"), "a broken bay takes nobody: %s" % w.preview_command(more))
	c.erase("parts13")
	check_eq(load_all.call(), 12, "twelve with it")
	check_eq(w.preview_command({"type": "load", "issuer": 0, "carrier": int(c.id), "unit_ids": men.filter(func(id): return w.entities.has(id))}), "The transport is full.", "not thirteen")
	_do(w, {"type": "unload_all", "issuer": 0, "carrier": int(c.id)})
	_run(w, 40)
	check_eq(men.filter(func(id): return w.entities.has(id)).size(), 14, "all of them get out again")
	c.owner = 1
	for id in men:
		w.entities[id].owner = 1
	check_eq([SimWorld.Transport.seats(c, w), SimWorld.Transport.free_slots(c, w)], [8, 8], "in other hands: eight")
	for id in men:
		SimWorld.Transport.load_now(w, c, w.entities[id])
	check_eq((c.get("cargo", []) as Array).size(), 8, "and no more get in")


func test_full_squad_from_a_floor() -> void:
	for pid in ["", "full_squad"]:
		var w := _w()
		var e: Dictionary = _bunkers(w, 1)[0]
		var floor: Dictionary = e.understrike_floors[1]
		var badger := _park(w, e, "a_mb_badger", 1)
		if pid != "":
			_branch(w, badger, pid)
		var squad: Array = []
		for i in 14:
			squad.append(w.spawn_unit("rifleman", 0, e.pos))
		Understrike.quarter_squad(w, e, squad)
		for unit in Understrike.bunked_infantry(e):
			unit.understrike_floor_id = int(floor.id)
		var lost := squad.size() - Understrike.bunked_infantry(e).size()
		floor.surface_exit = Understrike._breakthrough_site(w, e)
		floor.exit_clearance = 1
		_ok(w, _us("understrike_emerge_vehicle", e, floor, {"vehicle_id": int(badger.id)}), "up")
		check_eq((badger.get("cargo", []) as Array).size(), 12 if pid != "" else 8, "'%s': the floor's soldiers aboard" % pid)
		check_eq(Understrike.bunked_infantry(e).size() + (badger.get("cargo", []) as Array).size() + lost, 14, "nobody lost or doubled")


func test_hot_swap() -> void:
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var unit := _park(w, e, "a_mb_striker", 1)
	for s in _states(w, "hot_swap", "power"):
		s[1].call(unit)
		unit.erase("bore_ready_at")
		var order := _us("understrike_bore_exit", e, floor, {"vehicle_id": int(unit.id)})
		if s[0] == "broken":
			check(w.preview_command(order).contains("power pack is broken"), "broken: it does not bore")
			continue
		var cool := 400 if s[0] in ["branch", "mended"] else 600
		_ok(w, order, s[0])
		check_eq(int(floor.boring.total), 60, "%s: the bore itself takes 60 ticks as ever" % s[0])
		check_eq(int(unit.bore_ready_at) - w.tick, 60 + cool, "%s: ready again" % s[0])
		floor.erase("boring")
		var ready := int(unit.bore_ready_at)
		var now := w.tick
		w.tick = ready - 1
		check(w.preview_command(order) != "", "%s: not a tick sooner" % s[0])
		w.tick = ready
		check_eq(w.preview_command(order), "", "%s: then at once" % s[0])
		w.tick = now
		w.cfg.instant_build = true
		unit.erase("bore_ready_at")
		_do(w, order)
		check_eq(int(unit.bore_ready_at) - w.tick, 1 + cool, "%s: with instant building" % s[0])
		w.cfg.erase("instant_build")
		for k in ["surface_exit", "exit_ready_at", "exit_clearance", "boring"]:
			floor.erase(k)


func test_crossfire() -> void:
	var w := _foreign()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var unit := _park(w, e, "a_mb_watchdog", 1)
	e.understrike_infantry = []
	var gain := func() -> int:
		_raid(w, floor, 8, 0)
		Understrike._resolve_sector(w, e, floor)
		var n := int(floor.raid.pressure)
		floor.erase("raid")
		return n
	var want := {"plain": 5, "branch": 4, "broken": 7, "mended": 4, "standard again": 5}   # strength 8, less 1 for its ear, less its guns
	for s in _states(w, "crossfire", "weapon"):
		s[1].call(unit)
		check_eq(gain.call(), want[s[0]], "%s: what the raid gains in one exchange" % s[0])
	_branch(w, unit, "crossfire")
	e.owner = 1
	check_eq(gain.call(), 5, "for another side it fights like a plain Watchdog")


func test_ram_prow() -> void:
	var w := _foreign()
	var unit: Dictionary = w.entities[w.spawn_unit("a_mb_ironclad", 0, Vector2(30.5, 30.5))]
	var plain: Dictionary = w.entities[w.spawn_unit("a_mb_ironclad", 0, Vector2(40.5, 30.5))]
	var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(33.5, 30.5))]
	check_eq([float(unit.max_hp), float(unit.hp)], [950.0, 950.0], "950 without")
	unit.hp = 475.0
	_branch(w, unit, "ram_prow")
	check_eq([float(unit.max_hp), float(unit.hp)], [1140.0, 570.0], "120 % with it, half stays half")
	var blows := func(t: Dictionary, part: String) -> int:   # blows until it is gone
		t.hp = t.max_hp
		var n := 0
		while float(t.hp) > 0.0 and n < 5000:
			t.erase("parts13")
			if part != "":
				t.parts13 = {"n": 0, "lost": {part: 100000}}
			Damage.wound_hit(w, foe, t, 100.0)
			n += 1
		w.entities[int(t.id)] = t
		return n
	var bare: int = blows.call(plain, "")
	check(absi(blows.call(unit, "") * 10 - bare * 12) <= 12, "it stands a fifth more blows than %d" % bare)
	bare = blows.call(plain, "armour")
	var got: int = blows.call(unit, "armour")
	check(absi(got - bare) <= 1, "with broken armour no more than a plain one: %d and %d" % [got, bare])
	check(absi(blows.call(unit, "drive") * 10 - blows.call(plain, "drive") * 12) <= 12, "a broken drive does not matter")
	unit.parts13 = {"n": 0, "lost": {"armour": 60000}}
	check_eq(Parts.armour(unit), 1.25, "worn: as ever")
	unit.erase("parts13")
	unit.hp = unit.max_hp
	var s := {"damage": 10.0, "cls": "at", "weapon": ""}
	check_eq(D.damage_mult(w, foe, s, unit), 1.0, "own: only its strength")
	unit.owner = 1
	check_eq(D.damage_mult(w, foe, s, unit), 1.2, "in other hands it falls as soon as a plain one")
	unit.owner = 0
	D.fit(w, unit, {}, "", -1, {})
	check_eq([float(unit.max_hp), float(unit.hp)], [950.0, 950.0], "and back")
	check_eq([D.damage_mult(w, foe, s, unit), Parts.armour({"parts13": {"n": 0, "lost": {"armour": 100000}}, "def": "a_mb_ironclad"})], [1.0, 1.5], "a plain one as before")


func test_roof_master() -> void:
	var w := _foreign()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var unit := _park(w, e, "a_mb_titan", 1)
	var want := {"plain": [30, 20], "branch": [15, 10], "broken": [30, 20], "mended": [15, 10], "standard again": [30, 20]}
	var cells := [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3)]
	var dig := _us("understrike_plan", e, floor, {"kind": "corridor", "cells": cells, "from_hall": true})
	var clear := int(Works.plan(w, e, floor, dig).cost.credits)
	for s in _states(w, "roof_master", "cutter"):
		s[1].call(unit)
		var price := Works.shoring_cost(floor)
		check_eq([int(price.credits), int(price.ore)], want[s[0]], "%s: one fault" % s[0])
		floor.faults = [cells[1], cells[2]]
		var p := Works.plan(w, e, floor, dig)
		check_eq([int(p.cost.credits) - clear, p.error], [2 * want[s[0]][0], ""], "%s: two known faults in a new plan" % s[0])
		floor.erase("faults")
		floor.works = [{"id": 7777, "kind": "corridor", "template": "", "origin": Vector2i.ZERO, "size": Vector2i.ZERO, "cells": cells, "doors": [cells[0]], "done": 1, "state": "fault", "shored": [], "fault": cells[1]}]
		var before := [int(w.factions[0].credits), int(w.factions[0].stock.ore)]
		w.factions[0].credits = want[s[0]][0] - 1
		var yes := _us("understrike_work_decision", e, floor, {"work_id": 7777, "choice": "approve"})
		check(w.preview_command(yes) != "", "%s: one credit short" % s[0])
		w.factions[0].credits = before[0]
		check_eq(_do(w, yes), "", "%s: approved" % s[0])
		check_eq([before[0] - int(w.factions[0].credits), before[1] - int(w.factions[0].stock.ore)], want[s[0]], "%s: what was paid" % s[0])
		floor.works = []
	_branch(w, unit, "roof_master")
	check_eq(int(Works.shoring_cost(floor, Understrike.plain_side(w, e)).credits), 15, "ours")
	e.owner = 1
	check_eq(int(Works.shoring_cost(floor, Understrike.plain_side(w, e)).credits), 30, "for another side: a plain Titan's half")


func test_far_reach() -> void:
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[1]
	var cells := {}   # one free cell for each distance asked
	for r in [13, 17, 19, 21]:
		for c in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			var at: Vector2i = e.cell + c
			if not cells.has(r) and w.in_bounds(at) and not Construction.building_at_cell(w, at):
				cells[r] = at
				w.spawn_unit("rifleman", 0, Vector2(at) + Vector2(0.5, 1.5))
	if not check_eq(cells.size(), 4, "fixture: ground at all four distances"):
		return
	_run(w, 12)
	var unit := _park(w, e, "a_mb_phantom", 1)
	var why := func(r: int, id := -1) -> String:
		return w.preview_command(_us("understrike_bore_exit", e, floor, {"cell": cells[r]}.merged({"vehicle_id": id} if id >= 0 else {})))
	var near := "That is too far from the bunker (14 tiles at most)."
	var far := "That is too far from the bunker (20 tiles at most)."
	for s in _states(w, "far_reach", "sensors"):
		s[1].call(unit)
		var got := [why.call(13), why.call(17), why.call(19), why.call(21)]
		if s[0] == "broken":
			check(got.all(func(x): return x.contains("sensors are broken")), "broken: %s" % got[1])
		else:
			check_eq(got, ["", "", "", far] if s[0] in ["branch", "mended"] else ["", near, near, near], "%s: 13, 17, 19 and 21 tiles" % s[0])
	var other := _park(w, e, "a_mb_phantom", 1)
	_branch(w, other, "far_reach")
	check_eq([why.call(17), why.call(17, int(unit.id)), why.call(17, int(other.id))], ["", near, ""], "two of them: the one that reaches is asked")
	check_eq([int(Understrike._site_borer(w, floor, -1, 13.0).id), int(Understrike._site_borer(w, floor, -1, 1.0e9).id)], [int(unit.id), int(other.id)], "near: the first; nobody reaches: the farthest")
	_break(w, other, "sensors")
	check_eq(why.call(17), near, "and not when its sensors are gone")
	other.erase("parts13")
	_ok(w, _us("understrike_bore_exit", e, floor, {"cell": cells[17]}), "bored")
	check_eq([int(floor.boring.borer), int(floor.boring.total)], [int(other.id), 150], "by that one, in the old time")
	_run(w, 200, func(): return floor.has("surface_exit"))
	check_eq(floor.get("surface_exit"), cells[17], "it opens there")


# ================================================================ tiles
func test_second_shift_on_a_link() -> void:
	var took := {}
	for pid in ["", "second_shift"]:
		var w := _w()
		var r := _link_bore(w, 10, pid)
		took[pid] = _work_ticks(w, r.link, pid, func(): return String(r.link.state) == "open")
		check_eq(_booked(w, "network13_bore"), 80, "'%s': 8 ore for each of ten tiles" % pid)
		_books_ok()
	check(absi(took[""] - 400) <= 1, "plain: 40 ticks a tile (%d)" % took[""])
	check(absi(took.second_shift - 320) <= 1, "with it 32 (%d)" % took.second_shift)


## Whatever the borer of a job changes to, and whenever: each tile is paid once, and what is done of the tile stays done.
func test_a_tile_taken_over_is_paid_once() -> void:
	for at in [1, 7, 31, 32, 33, 39, 40, 41]:
		for first in ["", "second_shift"]:
			var w := _w()
			var r := _link_bore(w, 4, first)
			_run(w, 2000, func(): return _booked(w, "network13_bore") > 0)
			_run(w, at - 1)
			var bore: Dictionary = r.link.bore
			var part := float(bore.ticks) / (32.0 if first != "" else 40.0)
			var done := int(bore.done)
			var paid := _booked(w, "network13_bore")
			D.fit(w, r.unit, {} if first != "" else {"branch": "second_shift"}, "", -1, {})   # as if another borer stood there
			_run(w, 1)
			var now := float(int(bore.ticks) + 1) / (40.0 if first != "" else 32.0)
			if part < 1.0:
				check(int(bore.done) > done or absf(now - part) <= 0.06, "at %d, '%s' first: %.2f of the tile left, then %.2f" % [at, first, part, now])
				check(_booked(w, "network13_bore") == paid or int(bore.done) > done, "at %d, '%s' first: not paid again" % [at, first])
			check_eq(int(bore.get("pace", -1)), -1 if first != "" else 80, "the pace of the one at work, and no key at the plain one")
			_run(w, 400, func(): return String(r.link.state) == "open")
			check_eq([String(r.link.state), _booked(w, "network13_bore")], ["open", 32], "at %d, '%s' first: four tiles, 32 ore" % [at, first])
			_books_ok()


func test_a_broken_leviathan_stops_and_goes_on_faster() -> void:
	var w := _w()
	var r := _link_bore(w, 30, "second_shift")
	_run(w, 2000, func(): return int(r.link.bore.done) >= 2)
	_break(w, r.unit, "cutter")
	_run(w, 5)
	var at := [int(r.link.bore.done), int(r.link.bore.ticks)]
	_run(w, 60)
	check_eq([int(r.link.bore.done), int(r.link.bore.ticks)], at, "it stands still")
	check(String(r.link.bore.pause).contains("cutter head is broken"), "and says why: %s" % r.link.bore.pause)
	r.unit.parts13 = {"n": 0, "lost": {"cutter": 60000}}
	_run(w, 200, func(): return int(r.link.bore.done) > at[0])
	var from := w.tick
	var done := int(r.link.bore.done)
	_run(w, 200, func(): return int(r.link.bore.done) > done)
	check(absi(w.tick - from - 64) <= 1, "worn: half of the faster speed (%d)" % (w.tick - from))
	r.unit.erase("parts13")
	_run(w, 200, func(): return int(r.link.bore.done) > done + 1)
	from = w.tick
	_run(w, 200, func(): return int(r.link.bore.done) > done + 2)
	check_eq(w.tick - from, 32, "whole again")


func test_a_collapsed_link_is_bored_again_faster() -> void:
	for pid in ["", "second_shift"]:
		var w := _w()
		var r := _link_bore(w, 12, pid)
		_run(w, 2500, func(): return String(r.link.state) == "open")
		_run(w, 400, func(): return not Network13.busy(w, int(r.unit.id)) and r.unit.get("uorder", {}).is_empty())
		r.link.state = "collapsed"
		r.link.cut = {"at": 6, "cause": "test"}
		_ok(w, _cmd("network13_reopen_link", r.a, {"link_id": int(r.link.id), "vehicle_id": int(r.unit.id)}), "again")
		var before := _booked(w, "network13_bore")
		var n := _work_ticks(w, r.link, pid, func(): return String(r.link.state) == "open")
		check(absi(n - (96 if pid != "" else 120)) <= 1, "'%s': three tiles in %d ticks" % [pid, n])
		check_eq(_booked(w, "network13_bore") - before, 24, "'%s': and their ore" % pid)


func test_second_shift_on_a_gallery() -> void:
	var cells := [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3), Vector2i(7, -3), Vector2i(8, -3)]
	var took := {}
	for state in ["plain", "branch", "broken", "captured", "corridor"]:
		var w := _foreign()
		var e: Dictionary = _bunkers(w, 1)[0]
		var floor: Dictionary = e.understrike_floors[0]
		floor.erase("room")
		var unit := _park(w, e, "a_mb_leviathan", 0)
		if state != "plain":
			_branch(w, unit, "second_shift")
		var order := _us("understrike_plan", e, floor, {"kind": "corridor" if state == "corridor" else "gallery", "cells": cells, "from_hall": true})
		_ok(w, order, state)
		var work: Dictionary = floor.works[0]
		work.shored = cells.duplicate()
		if state == "broken":
			_break(w, unit, "cutter")
		if state == "captured":
			e.owner = 1
		var want := 0
		for i in cells.size():   # the tile that was begun before the part broke or the bunker fell keeps its time
			var fast: bool = state == "branch" or (state in ["broken", "captured"] and i == 0)
			want += D.share(int(Works.DIG_TICKS[Works.cell_rock(w, e, floor, cells[i])]), 80 if fast else 100, i)
		var from := w.tick - 1   # the order's own tick
		for i in 400:
			w.step()
			if String(work.state) == "done":
				break
		took[state] = w.tick - from
		check_eq([took[state], String(work.state)], [want, "done"], "%s: ticks" % state)
	check(took.branch < took.plain and took.corridor == took.plain, "faster with it, and only a gallery: %s" % str(took))


func test_the_seconds_of_a_gallery_plan() -> void:
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor: Dictionary = e.understrike_floors[0]
	floor.erase("room")
	var unit := _park(w, e, "a_mb_leviathan", 0)
	var cells := range(5, 14).map(func(x): return Vector2i(x, -3))
	cells = [Vector2i(5, -1), Vector2i(5, -2)] + cells   # 11 tiles: 176 ticks, 140 with the branch
	var order := _us("understrike_plan", e, floor, {"kind": "gallery", "cells": cells, "from_hall": true})
	var secs := func(kind: String) -> int: return int(Works.plan(w, e, floor, order.merged({"kind": kind}, true)).seconds)
	check_eq([secs.call("gallery"), secs.call("corridor")], [9, 9], "plain")
	_branch(w, unit, "second_shift")
	check_eq([secs.call("gallery"), secs.call("corridor")], [7, 9], "a gallery is dug faster, a corridor is not")
	_break(w, unit, "drive")
	check_eq(secs.call("gallery"), 7, "a broken drive does not matter")
	_break(w, unit, "power")
	check(Works.plan(w, e, floor, order).error.contains("power pack is broken"), "a broken power pack: no gallery at all")


func test_continuous_liner() -> void:
	for tiles in [10, 7]:
		var took := {}
		for pid in ["", "continuous_liner"]:
			var w := _w()
			var bs := _bunkers(w, 2)
			bs[0].understrike_floors[0].erase("room")
			var lid := _link(w, bs[0], bs[1], tiles, false)
			var link: Dictionary = w.sys_state.network13.links[lid]
			var pid_a := int(link.a) if int(w.sys_state.network13.portals[int(link.a)].bunker) == int(bs[0].id) else int(link.b)
			var atlas := _park(w, bs[0], "a_mb_atlas", Floor11.floor_index(bs[0], int(w.sys_state.network13.portals[pid_a].floor_id)))
			if pid != "":
				_branch(w, atlas, pid)
			_ok(w, _cmd("network13_line_link", bs[0], {"link_id": lid, "vehicle_id": int(atlas.id)}), "line")
			took[pid] = _work_ticks(w, link, pid, func(): return bool(link.lined))
			check_eq(_booked(w, "network13_line"), 6 * tiles, "'%s': 6 ore a tile" % pid)
			_books_ok()
		check(absi(took[""] - 30 * tiles) <= 1, "plain: %d" % took[""])
		check(absi(took.continuous_liner - 30 * tiles * 75 / 100) <= 1, "with it %d of %d: no half tick lost a tile" % [took.continuous_liner, 30 * tiles])


func test_shares_add_up() -> void:
	for base in [12, 20, 30, 40, 48]:
		for percent in [75, 80, 100]:
			var sum := 0
			for n in 40:
				sum += D.share(base, percent, n)
			check_eq(sum, base * percent * 40 / 100, "%d at %d %%" % [base, percent])
			check(range(40).all(func(n): return absi(D.share(base, percent, n) * 100 - base * percent) < 100), "no tile is off by a whole tick")


# ================================================================ from the order to the work
func test_a_refit_in_the_workshop_brings_it() -> void:
	var w := _w()
	var e: Dictionary = _bunkers(w, 1)[0]
	var unit := _park(w, e, "a_mb_wraith", 0)
	_run(w, 3)
	var price := D.pack_price("a_mb_wraith", "deep_echo")
	var before := {"credits": int(w.factions[0].credits), "ore": int(w.factions[0].stock.ore)}
	var floor: Dictionary = e.understrike_floors[0]
	_ok(w, _cmd("retrofit13_order", e, {"building_id": int(e.id), "vehicle_id": int(unit.id), "packs": {"branch": "deep_echo"}}), "refit")
	_run(w, 40, func(): return String(w.sys_state.get("retrofit13", {}).get("jobs", {}).get(int(unit.id), {}).get("phase", "")) == "work")
	check_eq([before.credits - int(w.factions[0].credits), before.ore - int(w.factions[0].stock.ore)], [int(price.credits), int(price.ore)], "paid as the work begins")
	check_eq(Understrike._borer_support(floor, "survey_ticks"), 200, "at work: still the old equipment")
	_run(w, 3000, func(): return unit.has("design13"))
	check_eq([Understrike._borer_support(floor, "survey_ticks"), D.branch_card(w, unit).now], [400, 400], "done: the new one")
	_books_ok()


func test_a_plain_borer_and_design13_off_know_nothing() -> void:
	for on in [true, false]:
		var w := _w() if on else _world()
		var r := _link_bore(w, 6)
		_run(w, 2000, func(): return int(r.link.bore.done) >= 2)
		check(not r.link.bore.has("pace") and not r.unit.has("design13"), "no key on a plain bore (design13 %s)" % on)
		check_eq(Understrike.plain_side(w, r.a), not on, "nobody has branches with the rule off")
	var w2 := _world()
	var unit: Dictionary = w2.entities[w2.spawn_unit("a_mb_badger", 0, Vector2(20.5, 20.5))]
	check_eq([SimWorld.Transport.seats(unit, w2), D.branch_card(w2, unit), D.branch_broken(unit), D.broken_words(unit, "bay")], [8, {}, "", ""], "off: a plain Badger")


func test_what_the_enemy_sees() -> void:
	var w := _w()
	var unit: Dictionary = w.entities[w.spawn_unit("a_mb_needle", 0, Vector2(20.5, 20.5))]
	D.fit(w, unit, {"branch": "long_ear", "drive": "quiet"}, "Ear", 3, {})
	check_eq(D.seen(w, 1, unit), {"branch": "long_ear"}, "the longer probe rack stands on its hull; the quiet drive does not show")
	check_eq(D.seen(w, 0, unit), {"branch": "long_ear", "drive": "quiet"}, "its own side knows all")


# ================================================================ saves
func _roundtrip(w: SimWorld, label: String, ticks := 2000) -> void:
	var path := "user://branch13-%s.sav" % label.replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(ticks)
	twin.run_ticks(ticks)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash %d ticks on" % [label, ticks])
	check_eq(Network13.count_check(loaded), [], "%s: the books balance" % label)


func test_saves_in_every_state() -> void:
	var w := _w()
	var r := _link_bore(w, 60, "second_shift")
	_run(w, 2000, func(): return int(r.link.bore.done) >= 3)
	_run(w, 7)
	check(r.link.bore.has("pace") and int(r.link.bore.ticks) < 32, "in the middle of a tile")
	_roundtrip(w, "boring")
	_break(w, r.unit, "cutter")
	_run(w, 10)
	_roundtrip(w, "broken at the face")
	r.unit.erase("parts13")
	var wraith := _park(w, r.a, "a_mb_wraith", 1)
	var needle := _park(w, r.b, "a_mb_needle", 0)
	_branch(w, wraith, "deep_echo")
	_ok(w, _cmd("retrofit13_order", r.b, {"building_id": int(r.b.id), "vehicle_id": int(needle.id), "packs": {"branch": "long_ear"}}), "refit")
	_run(w, 45)
	check(w.sys_state.has("retrofit13"), "a refit under way")
	_roundtrip(w, "parked and refit")
	var badger: Dictionary = w.entities[w.spawn_unit("a_mb_badger", 0, Vector2(r.a.pos) + Vector2(3, 3))]
	_branch(w, badger, "full_squad")
	for i in 11:
		SimWorld.Transport.load_now(w, badger, w.entities[w.spawn_unit("rifleman", 0, badger.pos)])
	check_eq(badger.cargo.size(), 11, "eleven aboard")
	_roundtrip(w, "aboard", 300)


func test_save_while_lining() -> void:
	var w := _w()
	var bs := _bunkers(w, 2)
	bs[0].understrike_floors[0].erase("room")
	var link: Dictionary = w.sys_state.network13.links[_link(w, bs[0], bs[1], 60, false)]
	var pid := int(link.a) if int(w.sys_state.network13.portals[int(link.a)].bunker) == int(bs[0].id) else int(link.b)
	var atlas := _park(w, bs[0], "a_mb_atlas", Floor11.floor_index(bs[0], int(w.sys_state.network13.portals[pid].floor_id)))
	_branch(w, atlas, "continuous_liner")
	_ok(w, _cmd("network13_line_link", bs[0], {"link_id": int(link.id), "vehicle_id": int(atlas.id)}), "line")
	_run(w, 2000, func(): return int(link.lining.done) >= 2)
	_run(w, 5)
	_roundtrip(w, "lining")


# ================================================================ random play
## Borers of all kinds at work in two bunkers while their branches come and go, parts break and are mended, borers are swapped in the middle of a tile and
## orders are given at random: every tile of a link is paid exactly once, every plan's money is in the journal, no soldier and no spoil is lost.
func _random(seed: int) -> void:
	var w := _w({"seed": seed, "civil13": true, "finds13": true})
	var r := _link_bore(w, 90, "second_shift" if seed % 2 == 0 else "")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7907
	var units: Array = [r.unit]
	for p in [["a_mb_wraith", 1], ["a_mb_viper", 1], ["a_mb_striker", 2], ["a_mb_titan", 2]]:
		var u := Understrike.park_practice_vehicle(w, r.a, r.a.understrike_floors[p[1]], p[0])
		if not u.is_empty():
			units.append(u)
	for p in [["a_mb_delver", 0], ["a_mb_phantom", 0], ["a_mb_watchdog", 1], ["a_mb_needle", 1]]:
		var u := Understrike.park_practice_vehicle(w, r.b, r.b.understrike_floors[p[1]], p[0])
		if not u.is_empty():
			units.append(u)
	check(units.size() >= 7, "fixture: %d borers" % units.size())
	var branch := {}
	for row in CARDS:
		branch[row[0]] = row[1]
	var badger: Dictionary = w.entities[w.spawn_unit("a_mb_badger", 0, Vector2(r.b.pos) + Vector2(4, 4))]
	var men: Array = []
	for i in 14:
		men.append(w.spawn_unit("rifleman", 0, Vector2(badger.pos) + Vector2(1.2, 0)))
	var tiles := 0
	var worked := 0
	for step in 160:
		var unit: Dictionary = units[rng.randi() % units.size()]
		var e: Dictionary = r.a if not Floor11.find_unit(r.a, int(unit.id)).is_empty() else r.b
		var floor: Dictionary = Floor11.floor_of(e, unit)
		var cmd := {}
		match rng.randi() % 10:
			0, 1: D.fit(w, unit, {} if unit.has("design13") else {"branch": branch[String(unit.def)]}, "", -1, {})
			2: Parts.wear(w, unit, ["cutter", "power", "sensors", "armour"][rng.randi() % 4], 100000 if rng.randf() < 0.4 else 60000)
			3, 4:
				unit.erase("parts13")
				unit.erase("b13mv")
			5: cmd = _us("understrike_bore_exit", e, floor)
			6: cmd = _us("understrike_plan", e, floor, {"kind": ["gallery", "corridor"][rng.randi() % 2], "cells": [Vector2i(rng.randi() % 13, -1), Vector2i(0, 0)].slice(0, 1), "from_hall": true})
			7:
				var fault := Works.faulted(floor)
				if not fault.is_empty():
					cmd = _us("understrike_work_decision", e, floor, {"work_id": int(fault.id), "choice": "approve"})
			8:
				if badger.has("design13") and badger.get("cargo", []).size() <= 8:
					D.fit(w, badger, {}, "", -1, {})
				else:
					_branch(w, badger, "full_squad")
				cmd = {"type": "load", "issuer": 0, "carrier": int(badger.id), "unit_ids": men.filter(func(id): return w.entities.has(id))}
			9: cmd = {"type": "unload_all", "issuer": 0, "carrier": int(badger.id)}
		if not cmd.is_empty() and w.preview_command(cmd) == "":
			do_cmd(w, 0, cmd)
			worked += 1
		for i in 1 + rng.randi() % 25:
			_run(w, 1)
			var bore: Dictionary = r.link.get("bore", {})
			if bore.is_empty():
				continue
			var tile := D.share(40, int(bore.get("pace", 100)), int(bore.done))
			tiles = int(bore.done) + int(int(bore.ticks) < tile)
			if _booked(w, "network13_bore") != 8 * tiles:
				check(false, "seed %d, tick %d: %d ore for %d tiles (pace %s, ticks %d)" % [seed, w.tick, _booked(w, "network13_bore"), tiles, bore.get("pace", 100), bore.ticks])
				return
			if String(bore.pause) == "" and int(bore.ticks) < tile and int(bore.ticks) > 0 and not r.unit.has("parts13"):
				check_eq(int(bore.get("pace", 100)), 80 if r.unit.has("design13") else 100, "seed %d: its pace is its borer's" % seed)
		var aboard: int = badger.get("cargo", []).size()
		if aboard + men.filter(func(id): return w.entities.has(id)).size() != 14 or aboard > SimWorld.Transport.seats(badger, w):
			check(false, "seed %d: %d aboard, %d outside" % [seed, aboard, men.filter(func(id): return w.entities.has(id)).size()])
			return
	check(tiles >= 8 and worked >= 15, "seed %d: %d tiles, %d orders" % [seed, tiles, worked])
	check_eq(D.audit(w), [], "seed %d: designs" % seed)
	check_eq(first_error, "", "seed %d: units, bays, stock and spoil on every tick" % seed)


func test_random_play_1() -> void:
	_random(1)


func test_random_play_2() -> void:
	_random(2)


func test_random_play_3() -> void:
	_random(3)


func test_random_play_4() -> void:
	_random(4)
