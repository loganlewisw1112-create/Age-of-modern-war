extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05i: the shared grid in a match (sim/systems/grid13.gd, the two passes of power13.gd). U3-41: the six worked examples of docs/g13/POWER_GRID.md to the
## unit, then matches of 2 to 10 bunkers with loops; U3-42: a cut line, a wrecked substation, a lost bunker, and all of it back without a click.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Grid13 = preload("res://sim/systems/grid13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const COLD := 1200


# ---------------------------------------------------------------- fixture
func _grid(overrides := {}) -> SimWorld:
	return _world({"maglev13": true, "civil13": true, "grid13": true}.merged(overrides, true))


## A bunker with a workshop, no Power room, no Storage and a terminal: life support 16, production 70, and 114 from the surface.
func _fit(w: SimWorld, e: Dictionary) -> Dictionary:
	for i in [1, 2]:
		e.understrike_floors[i].erase("room")
	var floor := Understrike._new_floor(w, e, 4, Understrike.rock_at(w, e.cell, 4))
	floor.vehicles = []
	e.understrike_floors.append(floor)
	return Maglev13.build_now(w, e, floor)


func _room(w: SimWorld, e: Dictionary, i: int, type: String) -> Dictionary:
	e.understrike_floors[i].room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}
	return e.understrike_floors[i].room


func _mag_line(w: SimWorld, a: Dictionary, b: Dictionary, length := 8) -> int:
	var lid := _link(w, a, b, length, false)
	w.sys_state.network13.links[lid].lined = true
	Rail13._lay(w, lid, int(Rail13._ends(w, w.sys_state.network13.links[lid])[0]), "maglev")
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = length
	t.line.done = length
	t.laying = false
	return lid


## n bunkers, lines between the pairs of their numbers: [w, bunkers, link ids]. cold: every line is live.
func _net(n: int, pairs: Array, cold := true, overrides := {}) -> Array:
	var w := _grid(overrides)
	var bs := _bunkers(w, n) if n < 7 else _many(w, n)
	for e in bs:
		_fit(w, e)
	var lids: Array = pairs.map(func(p): return _mag_line(w, bs[p[0]], bs[p[1]]))
	if cold:
		_cold(w)
	return [w, bs, lids]


## More bunkers than the ground round the HQ takes: anywhere on the map, 9 tiles apart from everything.
func _many(w: SimWorld, n: int) -> Array:
	var out: Array = []
	for y in range(4, int(w.map.h) - 6, 3):
		for x in range(4, int(w.map.w) - 6, 3):
			var cell := Vector2i(x, y)
			if out.size() < n and w.entities.values().all(func(o): return not o.has("cell") or maxi(absi(cell.x - o.cell.x), absi(cell.y - o.cell.y)) >= 9):
				out.append(_bunker(w, cell))
	check_eq(out.size(), n, "%d bunkers placed" % n)
	return out


func _second(w: SimWorld, n := 1) -> Array:
	return _run(w, C3.GRID_TICKS * n)


func _cold(w: SimWorld) -> void:
	_second(w)
	for l in w.sys_state.grid13.lines.values():
		if int(l.cool_until) >= 0:
			l.cool_until = w.tick
	_second(w)


## No power comes down from the surface any more; its battery holds `store`.
func _dark(w: SimWorld, e: Dictionary, store := 0) -> void:
	SimWorld.Supply13._state(w).cut[int(e.id)] = 1 << 30
	w.sys_state.power13[int(e.id)].store = store


func _light(w: SimWorld, e: Dictionary) -> void:
	SimWorld.Supply13._state(w).cut.erase(int(e.id))


func _own(w: SimWorld, e: Dictionary) -> Dictionary:
	return w.sys_state.power13[int(e.id)]


func _rec(w: SimWorld, e: Dictionary) -> Dictionary:
	return w.sys_state.grid13.bunkers[int(e.id)]


func _power_line(w: SimWorld, lid: int) -> Dictionary:
	return w.sys_state.grid13.lines[lid]


func _row(w: SimWorld, e: Dictionary) -> Dictionary:
	return Grid13.page(w, int(e.owner)).bunkers.filter(func(b): return int(b.bunker) == int(e.id))[0]


func _of(evs: Array, type: String) -> Array:
	return evs.filter(func(ev): return String(ev.type) == type)


func _order(type: String, extra := {}, issuer := 0) -> Dictionary:
	return {"type": type, "issuer": issuer}.merged(extra, true)


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	check_eq(w.preview_command(cmd), text, what)
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


# ---------------------------------------------------------------- U3-41: the six worked examples
## The game's own code with the numbers of the examples: power13.gd and grid13.gd as they are, but the feed, the base load, the battery and a line's limit are read from the
## bunker or the line, and nothing is lost in the riser. Every replaced piece must be there.
func _with_numbers() -> Array:
	var out: Array = []
	for f in [["power13", [["C3.SURFACE_FEED if side else 0", "int(entrance.t_feed)"], ["C3.BASE_LIFE + C3.LIFE_PER_FLOOR * floors.size()", "int(entrance.t_life)"],
				["var pct: int = C3.LOSS_BASE_PCT + (entrance.understrike_floors as Array).size() / C3.LOSS_FLOORS_PER_PCT", "var pct: int = 0"],
				["C3.STORE_BASE +", "200 +"], ["SimWorld.Network13.Grid13", "Engine.get_meta(\"t_grid13\")"]]],
			["grid13", [["\"limit\": int(C9.GRID.limit)", "\"limit\": int(l.get(\"t_limit\", C9.GRID.limit))"]]]]:
		var text := FileAccess.get_file_as_string("res://sim/systems/%s.gd" % f[0])
		for r in f[1]:
			check(text.contains(r[0]), "%s has '%s'" % [f[0], r[0]])
			text = text.replace(r[0], r[1])
		var script := GDScript.new()
		script.source_code = text
		check_eq(script.reload(), OK, "%s with the examples' numbers" % f[0])
		out.append(script)
	return out


## make and battery of each bunker; each needs life support 40 (its cooling is part of it), defense 30 (three guard rooms), production 50 (the terminal).
func _example(rows: Array, pairs: Array, limits := {}) -> Array:
	var scripts := _with_numbers()
	Engine.set_meta("t_grid13", scripts[1])
	var w := _grid()
	var bs := _bunkers(w, rows.size())
	for i in rows.size():
		_fit(w, bs[i])
		for k in 3:
			_room(w, bs[i], k, "security")
		bs[i].t_feed = 1000
		bs[i].t_life = 40 - 3 * pairs.filter(func(p): return i in p).size()
	var lids: Array = pairs.map(func(p): return _mag_line(w, bs[p[0]], bs[p[1]]))
	w.tick = 100
	for i in 62:   # the 60 seconds of cooling
		w.tick += C3.GRID_TICKS
		scripts[0].tick(w)
	check(lids.all(func(l): return bool(_power_line(w, l).live)), "every line is cold")
	for i in rows.size():
		bs[i].t_feed = rows[i][0]
		_own(w, bs[i]).store = rows[i][1]
	for k in limits:
		_power_line(w, lids[k]).t_limit = limits[k]
	w.tick += C3.GRID_TICKS
	w.factions[0].power_prod = 1000
	scripts[0].tick(w)
	check_eq(Grid13.check(w), [], "the books")
	return [w, bs, lids, scripts[0]]


func _done(f: Array) -> void:
	Engine.remove_meta("t_grid13")
	f.clear()


func test_example_1_full_and_poor() -> void:
	var f := _example([[200, 100], [20, 0]], [[0, 1]])
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	check_eq(int(_rec(f[0], a).out), 80, "A sends 80")
	check_eq(_own(f[0], b).served, {"life": 40, "defense": 30, "production": 0}, "B has full life support and defense")
	check_eq(int(_rec(f[0], b).short.production), 20, "production is 20 short")
	check_eq(_row(f[0], b).classes.production, {"want": 50, "has": 30, "import": 30}, "its page: 30 of 50")
	check_eq(_row(f[0], b).words, "Importing 80 from Bunker 1, still 20 short.", "its card")
	check_eq(_row(f[0], a).words, "Sharing 80.", "A's card")
	check(b.understrike_floors[3].room.has("cut13") and not b.understrike_floors[0].room.has("cut13"), "the room that lacks 20 stays off, the guard rooms run")
	check_eq([_own(f[0], a).served, int(_own(f[0], a).store)], [{"life": 40, "defense": 30, "production": 50}, 100], "A lacks nothing, its battery stands")
	_done(f)


func test_example_2_small_spare() -> void:
	var f := _example([[150, 100], [20, 0]], [[0, 1]])
	check_eq(int(_rec(f[0], f[1][0]).out), 30, "A sends its 30 spare")
	check_eq(_rec(f[0], f[1][1]).by, {"life": 20, "defense": 10, "production": 0}, "full life support and 10 of 30 defense")
	check_eq(_own(f[0], f[1][1]).served, {"life": 40, "defense": 10, "production": 0}, "one guard room of three, production off")
	check_eq([int(_rec(f[0], f[1][0]).bat), int(_own(f[0], f[1][0]).store), bool(_own(f[0], f[1][0]).short)], [0, 100, false], "A loses nothing")
	_done(f)


func test_example_3_fair() -> void:
	var f := _example([[170, 100], [20, 0], [20, 0]], [[0, 1], [0, 2]])
	for i in [1, 2]:
		check_eq([int(_rec(f[0], f[1][i])["in"]), _rec(f[0], f[1][i]).by], [25, {"life": 20, "defense": 5, "production": 0}], "each gets 25: full life support and 5 defense")
	_done(f)


func test_example_4_cut() -> void:
	var f := _example([[200, 100], [20, 0]], [[0, 1]])
	Rail13.cut_track(f[0], f[2][0], [3], "test")
	_own(f[0], f[1][0]).store = 100
	f[0].tick += C3.GRID_TICKS
	f[3].tick(f[0])
	check_eq(int(_rec(f[0], f[1][0]).out), 0, "A sends nothing")
	check_eq(int(_rec(f[0], f[1][1]).short.life), 17, "B is 20 short on life support, less the 3 it does not pay for the cooling of a line that is cut")
	check_eq(_own(f[0], f[1][0]).served.production, 50, "A is untouched")
	_done(f)


func test_example_5_battery_down_to_the_reserve() -> void:
	var f := _example([[120, 140], [80, 0]], [[0, 1]])
	check_eq([int(_rec(f[0], f[1][0]).out), int(_rec(f[0], f[1][0]).bat)], [40, 40], "A sends 40 from its battery")
	check_eq(int(_own(f[0], f[1][0]).store), 100, "and stops at its reserve of 100")
	check_eq(_own(f[0], f[1][1]).served, {"life": 40, "defense": 30, "production": 50}, "B is fully fed")
	f[0].tick += C3.GRID_TICKS
	f[3].tick(f[0])
	check_eq([int(_rec(f[0], f[1][0]).out), int(_own(f[0], f[1][0]).store)], [0, 100], "nothing below the reserve in the next second")
	_done(f)


func test_example_6_through_a_third() -> void:
	var f := _example([[200, 100], [120, 0], [80, 0]], [[0, 1], [1, 2]], {1: 30})
	check_eq([int(_rec(f[0], f[1][2])["in"]), int(_rec(f[0], f[1][2]).short.production)], [30, 10], "C gets 30 through B and is 10 short on production")
	check_eq(_rec(f[0], f[1][2]).from, {int(f[1][0].id): 30}, "all of it A's")
	check_eq([_own(f[0], f[1][1]).served.production, int(_rec(f[0], f[1][1])["in"])], [50, 0], "B, exactly level, keeps what it has")
	check_eq([absi(int(_power_line(f[0], f[2][0]).flow)), absi(int(_power_line(f[0], f[2][1]).flow))], [30, 30], "both lines carry 30")
	_done(f)


# ---------------------------------------------------------------- a line
func test_a_laid_line_is_cold_after_a_minute_without_a_click() -> void:
	var f := _net(2, [[0, 1]], false)
	var w: SimWorld = f[0]
	f[1][1].understrike_floors[0].erase("room")   # it needs 69, the other has 85 to spare
	_second(w)
	check_eq(Grid13.line_row(w, f[2][0]).state, "cooling", "it cools down first")
	_dark(w, f[1][1])
	var evs := _run(w, COLD - 40)
	check_eq(int(_rec(w, f[1][1])["in"]), 0, "nothing flows before it is cold")
	check_eq(_count(evs, "Grid13LineUp"), 0, "not yet")
	evs = _run(w, 80)
	var up := _of(evs, "Grid13LineUp")
	check(up.size() == 1 and up[0].owners == [0] and up[0].links == [f[2][0]] and up[0].reason == "Grid link up: Bunker 1 - Bunker 2.", "one event, for its owner (%s)" % str(up))
	check(int(_rec(w, f[1][1])["in"]) > 0 and bool(_own(w, f[1][1]).on), "power flows and the bunker is lit")
	check_eq(int(_rec(w, f[1][0]).out), int(_rec(w, f[1][1])["in"]), "sent is received")
	var told := _of(_second(w, 4), "Grid13Import") + _of(evs, "Grid13Import")
	check(told.size() == 1 and String(told[0].reason).contains("Importing") and told[0].from == [int(f[1][0].id)], "told once who gives (%s)" % str(told))
	check_eq(_count(_second(w, 10), "Grid13Import"), 0, "and not again")
	var was := int(_power_line(w, f[2][0]).moved)
	_light(w, f[1][1])
	evs = _second(w)
	check_eq([int(_rec(w, f[1][1])["in"]), int(_power_line(w, f[2][0]).moved)], [0, was], "a second with power of its own")
	_dark(w, f[1][1])
	for i in 5:
		evs += _second(w)
		was += int(_rec(w, f[1][1])["in"])
	check_eq(_count(evs, "Grid13Import"), 0, "a short dip is told to nobody")
	check_eq(int(_power_line(w, f[2][0]).moved), was, "the line knows what it has carried")
	_books_ok()


func test_cooling_is_life_support_of_both_ends() -> void:
	var f := _net(3, [[0, 1], [1, 2]])
	check_eq(f[1].map(func(e): return int(_own(f[0], e).want.life)), [19, 22, 19], "3 a line and end, beside 16 of its own")
	f[0].step()
	check_eq(Power13.page(f[0], 0, int(f[1][1].id)).rows.filter(func(r): return r.type == "grid line").size(), 2, "both stand on the power page")
	_ok(f[0], _order("grid13_line", {"link_id": f[2][0], "on": false}), "line off")
	_second(f[0], 2)
	check_eq(f[1].map(func(e): return int(_own(f[0], e).want.life)), [16, 19, 19], "a line that is off is not cooled")


func test_a_dead_bunker_can_be_joined_and_a_line_nobody_cools_trips() -> void:
	var f := _net(2, [[0, 1]], false)
	var w: SimWorld = f[0]
	_second(w)
	_dark(w, f[1][1])
	_run(w, COLD + 40)
	check(bool(_power_line(w, f[2][0]).live), "the end that has power keeps it cold")
	_dark(w, f[1][0])   # now both
	var evs := _second(w, 4)
	check(bool(_power_line(w, f[2][0]).live) and _count(evs, "Grid13LineDown") == 0, "a short dip does not trip it")
	_light(w, f[1][0])
	_second(w, 2)
	check_eq(int(_power_line(w, f[2][0]).warm), 0, "it is cold again")
	_dark(w, f[1][0])
	evs = _second(w, 8)
	var down := _of(evs, "Grid13LineDown")
	check(not bool(_power_line(w, f[2][0]).live) and down.size() == 1 and down[0].cause == "cooling", "nobody pays for five seconds: it trips (%s)" % str(down))
	_second(w, 90)
	check(not bool(_power_line(w, f[2][0]).live) and Grid13.line_row(w, f[2][0]).left >= 59, "without power it does not get cold")
	_light(w, f[1][0])
	evs = _run(w, COLD + 60)
	check(bool(_power_line(w, f[2][0]).live) and _count(evs, "Grid13LineUp") == 1, "with power it comes back by itself")
	_books_ok()


# ---------------------------------------------------------------- what is spare
func test_the_donors_own_needs_and_reserve_come_first() -> void:
	var f := _net(2, [[0, 1]])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	_dark(w, f[1][1])
	_second(w)
	check_eq([int(_rec(w, a).out) - int(_rec(w, a).bat), int(_rec(w, a).bat)], [114 - 89, 60], "all it has left over, and 60 a second of its battery")
	_second(w, 20)
	check_eq([int(_own(w, a).store), int(_rec(w, a).bat), int(_rec(w, a).out)], [600, 0, 25], "half of its battery stays")
	check(not bool(_own(w, a).short) and _own(w, a).served == _own(w, a).want, "it lacks nothing")
	_ok(w, _order("grid13_set", {"building_id": int(a.id), "reserve": 40}), "a smaller reserve")
	_second(w, 5)
	check_eq(int(_own(w, a).store), 480, "40 percent")
	_ok(w, _order("grid13_set", {"building_id": int(a.id), "reserve": 100}), "all of it")
	_second(w)
	check_eq([int(_rec(w, a).out), int(_own(w, a).store)], [5, 500], "it fills its battery first, 20 a second, and shares the rest")
	_second(w, 40)
	check_eq([int(_rec(w, a).out), int(_own(w, a).store)], [25, 1200], "full: all of it again")
	_ok(w, _order("grid13_set", {"building_id": int(a.id), "share": false}), "sharing off")
	_second(w)
	check_eq([int(_rec(w, a).out), bool(_rec(w, a).share), int(_rec(w, a).reserve)], [0, false, 100], "it keeps its power, the reserve stays as set")
	_ok(w, _order("grid13_set", {"building_id": int(a.id), "share": true, "reserve": 0}), "no reserve at all")
	_second(w, 30)
	check_eq(int(_own(w, a).store), 100, "100 units always stay")
	_books_ok()


func test_a_bunker_that_shares_nothing_still_receives() -> void:
	var f := _net(2, [[0, 1]])
	_dark(f[0], f[1][1])
	_ok(f[0], _order("grid13_set", {"building_id": int(f[1][1].id), "share": false}), "sharing off")
	_second(f[0], 2)
	check(int(_rec(f[0], f[1][1])["in"]) > 0, "nobody goes dark by this switch")


func test_a_bunker_on_its_battery_or_generator_gives_none_of_it() -> void:
	var f := _net(3, [[0, 1], [1, 2]])
	var w: SimWorld = f[0]
	for e in f[1]:
		_room(w, e, 1, "security")
	_dark(w, f[1][0], 1200)     # on its battery: 1200 units for its own life support and guard room
	_dark(w, f[1][1], 0)
	_dark(w, f[1][2], 0)
	var alone := 0
	while not f[1][0].understrike_floors[1].room.has("cut13") and alone < 60:
		_second(w)
		alone += 1
		check_eq(int(_rec(w, f[1][0]).out), 0, "it gives nothing")
	check_eq(alone, 21, "its guard room runs as long as without the grid: 600 units at 29 a second")
	_room(w, f[1][0], 2, "power")
	_own(w, f[1][0]).store = 1000
	_second(w)
	check(int(_own(w, f[1][0]).backup) > 0 and _own(w, f[1][0]).served.life == 19, "its generator feeds it")
	check_eq(int(_rec(w, f[1][0]).out), 0, "and nobody else")
	_books_ok()


func test_what_one_bunker_can_spare() -> void:
	var rec := {"share": true, "reserve": 50}
	var own := {"avail": 40, "store": 1200, "store_max": 1200, "reserve": 600, "backup": 0, "want": {"life": 19, "defense": 10, "production": 0}}
	var spare := func(change): return Grid13.row_of(7, own.merged(change, true), rec)
	var row: Dictionary = spare.call({})
	check_eq([int(row.make), int(row.battery), Grid13._sum(row.need)], [11, 600, 0], "what is left over and the battery above the reserve")
	row = spare.call({"backup": 30})
	check_eq([int(row.make), int(row.battery)], [0, 600], "not what a generator makes too much, but the charge")
	row = spare.call({"avail": 25})
	check_eq([int(row.make), int(row.battery), Grid13._sum(row.need)], [0, 0, 0], "a bunker that lives on its battery gives nothing: its own guard rooms need it in the next minutes")
	row = spare.call({"avail": 25, "store": 602})
	check_eq(row.need, {"life": 0, "defense": 2, "production": 0}, "defense stops at the part of the battery that is life support's")
	check_eq([int(row.make), int(row.battery)], [0, 0], "short: nothing to give")
	row = spare.call({"avail": 0, "store": 5})
	check_eq(row.need, {"life": 14, "defense": 10, "production": 0}, "life support empties it")
	row = spare.call({"store": 595})
	check_eq([int(row.make), int(row.battery)], [6, 0], "5 of 11 go into its own battery first")


func test_what_comes_in_never_charges_a_battery_and_is_used_last() -> void:
	var f := _net(2, [[0, 1]])
	var w: SimWorld = f[0]
	var b: Dictionary = f[1][1]
	_own(w, f[1][0]).store = 1200
	_dark(w, b, 50)
	_second(w)
	check_eq([int(_own(w, b).store), _rec(w, b).by.life, _rec(w, b).by.production], [31, 0, 70], "its battery feeds life support first, the grid production, which gets nothing from a battery")
	check_eq(_own(w, b).served, {"life": 19, "defense": 0, "production": 70}, "everything runs")
	for i in 10:
		var was := int(_own(w, b).store)
		_second(w)
		check(int(_own(w, b).store) <= was, "the battery does not rise")
	check_eq(int(_own(w, b).store), 0, "empty in the end")
	_books_ok()
	_own(w, b).store = 5   # less comes in than life support lacks: its own 5 go first, what is too little for the cooling pump is not kept
	Power13._step(w, b, _own(w, b), {}, {"by": {"life": 12, "defense": 0, "production": 0}, "out": 0, "bat": 0})
	check_eq([int(_own(w, b).store), int(_own(w, b).served.life)], [0, 16], "nothing that came in is left in the battery")


func test_no_flicker() -> void:
	var f := _net(3, [[0, 1], [1, 2]])
	var w: SimWorld = f[0]
	_dark(w, f[1][1])
	_dark(w, f[1][2], 300)
	var last := {}
	var turns := {}
	var downs := 0
	for i in 200:
		var evs := _second(w)
		downs += _count(evs, "Grid13LineDown")
		for e in f[1]:
			for k in 4:
				var now: bool = e.understrike_floors[k].get("room", {}).has("cut13")
				var key := "%d:%d" % [int(e.id), k]
				if last.get(key, now) != now:
					turns[key] = int(turns.get(key, 0)) + 1
				last[key] = now
	check(turns.values().all(func(n): return n <= 2), "no room goes on and off again and again (%s)" % str(turns))
	check_eq(downs, 0, "no line either")
	check_eq(int(_own(w, f[1][0]).store), 600, "the donor stands at its reserve")
	_books_ok()


# ---------------------------------------------------------------- U3-42: cut, wrecked, lost, captured
func test_a_cut_line_stops_only_itself_and_comes_back() -> void:
	var f := _net(3, [[0, 1], [0, 2]])
	var w: SimWorld = f[0]
	for i in [1, 2]:
		_dark(w, f[1][i])
	_second(w, 2)
	for how in ["track", "line"]:
		if how == "track":
			Rail13.cut_track(w, f[2][0], [2, 3], "test")
		else:
			w.sys_state.rail13.tracks[f[2][0]].line.cut.append(4)
		var was: Dictionary = _own(w, f[1][0]).served.duplicate()
		var evs := _second(w, 5)
		var down := _of(evs, "Grid13LineDown")
		check(down.size() == 1 and down[0].cause == "cut" and down[0].links == [f[2][0]] and String(down[0].reason).contains("cools for 60 seconds"), "%s: one alert (%s)" % [how, str(down)])
		check_eq([int(_rec(w, f[1][1])["in"]), bool(_own(w, f[1][1]).on)], [0, false], "%s: the bunker behind it falls back to its own battery, which is empty" % how)
		check(int(_rec(w, f[1][2])["in"]) > 0, "%s: the other line carries on" % how)
		check_eq(_own(w, f[1][0]).served.production, was.production, "%s: the donor keeps its own" % how)
		check(Grid13.words(w, int(f[1][1].id)).begins_with("Grid link down: the line"), "%s: its card says so (%s)" % [how, Grid13.words(w, int(f[1][1].id))])
		w.sys_state.rail13.tracks[f[2][0]].cut.clear()   # crews have relaid it
		w.sys_state.rail13.tracks[f[2][0]].line.cut.clear()
		_run(w, COLD - 40)
		check_eq(int(_rec(w, f[1][1])["in"]), 0, "%s: still cooling" % how)
		evs = _run(w, 80)
		check(int(_rec(w, f[1][1])["in"]) > 0 and _count(evs, "Grid13LineUp") == 1, "%s: back without a click" % how)
	_books_ok()


func test_a_wrecked_substation_one_alert_for_all_its_links() -> void:
	var f := _net(5, [[0, 1], [0, 2], [0, 3], [3, 4]])
	var w: SimWorld = f[0]
	var T := Maglev13.terminal(w, int(f[1][0].id))
	_dark(w, f[1][4])
	_second(w)
	T.sub.hp = 0
	var evs := _second(w, 3)
	var down := _of(evs, "Grid13LineDown")
	check(down.size() == 1 and down[0].cause == "substation" and down[0].links == f[2].slice(0, 3) and int(down[0].building_id) == int(f[1][0].id), "one alert, three links (%s)" % str(down))
	check(String(down[0].reason).begins_with("Grid link down: Bunker 1 substation is wrecked."), "it names the cause")
	check(int(_rec(w, f[1][4])["in"]) > 0, "the others share without it")
	check(not bool(_own(w, f[1][0]).short), "it keeps its own power")
	check_eq(int(T.sub.hp), 30, "crews mend it by themselves")
	T.held_by = 1
	_second(w, 3)
	check_eq(int(T.sub.hp), 30, "not while raiders hold the floor")
	T.held_by = -1
	_ok(w, _order("grid13_repair", {"building_id": int(f[1][0].id)}), "every crew")
	_refused(w, _order("grid13_repair", {"building_id": int(f[1][0].id)}), "Crews are already on their way to it.", "twice")
	_second(w, 3)
	check_eq(int(T.sub.hp), 120, "three times as fast")
	check(Grid13.sub_error(w, T) != "", "half mended it still carries nothing")
	_second(w, 17)
	check_eq([int(T.sub.hp), T.sub.has("crew"), T.sub.has("wreck"), Grid13.sub_error(w, T)], [600, false, false, ""], "whole")
	_refused(w, _order("grid13_repair", {"building_id": int(f[1][0].id)}), "The substation is not damaged.", "nothing to mend")
	evs = _run(w, COLD + 60)
	check_eq(String(_of(evs, "Grid13LineUp")[0].reason) if _count(evs, "Grid13LineUp") == 1 else "", "3 grid links up.", "in plain words")
	check(_count(evs, "Grid13LineUp") == 1 and f[2].all(func(l): return bool(_power_line(w, l).live)), "all three back, one alert")
	T.sub.hp = 400
	_second(w, 2)
	check(bool(_power_line(w, f[2][0]).live) and int(T.sub.hp) == 420, "a damaged one goes on working")
	T.sub.trip_until = w.tick + 60
	evs = _second(w, 2)
	check(_count(evs, "Grid13LineDown") == 1 and String(Grid13.line_row(w, f[2][0]).reason).contains("tripped"), "tripped")
	_books_ok()


func test_a_lost_and_a_captured_bunker() -> void:
	for how in ["lost", "captured", "locked"]:
		var f := _net(4, [[0, 1], [1, 2], [2, 3]])
		var w: SimWorld = f[0]
		_dark(w, f[1][3])
		_dark(w, f[1][0])
		_second(w, 2)
		check(int(_rec(w, f[1][0])["in"]) > 0, "%s: 1 is fed" % how)
		_ok(w, _order("grid13_set", {"building_id": int(f[1][1].id), "reserve": 70}), "set")
		if how == "lost":
			w.destroy(int(f[1][1].id), "test")
		elif how == "captured":
			f[1][1].owner = 1
			w.factions[1].stage = 10
		else:
			f[1][1].understrike_floors[3].locked = true
			if not Floor11.locked(f[1][1].understrike_floors[3]):
				w.sys_state.maglev13.terminals[int(f[1][1].id)].held_by = 1
		first_error = "" if how != "captured" else "skip"   # a captured bunker's units are not this test's
		var evs: Array = []
		for i in 60:
			w.step()
			evs.append_array(w.events)
			check_eq(Grid13.check(w), [], "%s: the grid's books" % how)
		check_eq(_count(evs, "Grid13LineDown"), 1, "%s: one alert for its two links (%s)" % [how, str(_of(evs, "Grid13LineDown"))])
		check_eq(int(_rec(w, f[1][0])["in"]), 0, "%s: 1 is alone" % how)
		check(int(_rec(w, f[1][3])["in"]) > 0 and _rec(w, f[1][3]).from.keys() == [int(f[1][2].id)], "%s: 3 and 4 share without it" % how)
		check_eq(w.sys_state.grid13.bunkers.has(int(f[1][1].id)), how != "lost", "%s: its record" % how)
		if how == "captured":
			var p := Grid13.page(w, 1)
			check(p.lines.is_empty() and p.bunkers.size() == 1 and p.bunkers[0].words == "" and not p.bunkers[0].terminal and p.bunkers[0].from.is_empty(), "the captor learns nothing of the net (%s)" % str(p))
			check_eq(int(p.bunkers[0].reserve), 50, "nor what we had set")
			for cmd in _all(int(f[1][1].id), f[2][0], 1):
				check(w.preview_command(cmd) in ["Build the maglev terminal first.", "Only a maglev link carries a power line."], "and may not touch it (%s)" % w.preview_command(cmd))
			check_eq(Grid13.page(w, 0).bunkers.size(), 3, "and we see only ours")
	first_error = ""


func test_track_taken_up_is_no_alarm() -> void:
	var f := _net(2, [[0, 1]])
	_ok(f[0], _order("maglev13_take_up", {"link_id": f[2][0]}), "take up")
	check_eq(_count(_second(f[0], 3), "Grid13LineDown"), 0, "the player did it")
	check_eq(f[0].sys_state.grid13.lines, {}, "the line is gone")
	_books_ok()


func test_two_groups_do_not_touch() -> void:
	var f := _net(4, [[0, 1], [2, 3]])
	var w: SimWorld = f[0]
	_dark(w, f[1][1])
	_second(w, 2)
	check_eq(_rec(w, f[1][1]).from.keys(), [int(f[1][0].id)], "fed by its own group")
	check_eq([int(_rec(w, f[1][2]).out), int(_rec(w, f[1][3]).out), int(_own(w, f[1][2]).store)], [0, 0, 1200], "the other group gives nothing")
	_dark(w, f[1][0])
	_second(w, 2)
	check_eq(int(_rec(w, f[1][1])["in"]), 0, "even when the first has nothing left")
	_books_ok()


func test_the_order_of_building_makes_no_difference() -> void:
	var out: Array = []
	for rich in [0, 2]:   # the donor has the lowest id, then the highest
		var f := _net(3, [[0, 1], [1, 2]])
		_dark(f[0], f[1][1])
		_dark(f[0], f[1][2 - rich])
		_second(f[0], 3)
		out.append([_rec(f[0], f[1][rich]).out, int(_own(f[0], f[1][rich]).store), int(_rec(f[0], f[1][1])["in"]) + int(_rec(f[0], f[1][2 - rich])["in"])])
	check_eq(out[0], out[1], "a donor may be older or younger than those it feeds")


# ---------------------------------------------------------------- orders and what others see
func test_switching_a_line_off_and_on() -> void:
	var f := _net(2, [[0, 1]])
	var w: SimWorld = f[0]
	_dark(w, f[1][1])
	_second(w)
	_ok(w, _order("grid13_line", {"link_id": f[2][0], "on": false}), "off")
	var evs := _second(w, 2)
	check_eq([int(_rec(w, f[1][1])["in"]), _count(evs, "Grid13LineDown"), Grid13.line_row(w, f[2][0]).state], [0, 0, "off"], "nothing flows, no alarm")
	check(Maglev13.passes(w, int(f[1][0].id), int(f[1][1].id)), "trains still run")
	_ok(w, _order("grid13_line", {"link_id": f[2][0], "on": true}), "on")
	_second(w, 2)
	check_eq(Grid13.line_row(w, f[2][0]).state, "cooling", "it was warm: it cools first")
	_run(w, COLD + 40)
	check(int(_rec(w, f[1][1])["in"]) > 0, "back")
	_books_ok()


func test_refusals() -> void:
	var f := _net(2, [[0, 1]])
	var w: SimWorld = f[0]
	var a := int(f[1][0].id)
	var rail := _link(w, f[1][0], f[1][1], 6, false)
	_refused(w, _order("grid13_line", {"link_id": rail, "on": false}), "Only a maglev link carries a power line.", "a link without a maglev")
	_refused(w, _order("grid13_line", {"link_id": 987654, "on": false}), "Only a maglev link carries a power line.", "no such link")
	w.sys_state.rail13.tracks[f[2][0]].owner = 1
	_refused(w, _order("grid13_line", {"link_id": f[2][0], "on": false}), "Only a maglev link carries a power line.", "another side's line: the same words, so nothing is given away")
	w.sys_state.rail13.tracks[f[2][0]].owner = 0
	for r in [-1, 101, 1000, -0.5, NAN, INF]:
		_refused(w, _order("grid13_set", {"building_id": a, "reserve": r}), "The reserve is 0 to 100 percent of the battery.", "reserve %s" % str(r))
	_refused(w, _order("grid13_set", {"building_id": a}), "This order is not valid.", "nothing to set")
	_refused(w, _order("grid13_repair", {"building_id": a}), "The substation is not damaged.", "whole")
	var plain := _bunkers(w, 1)
	var c: Dictionary = plain[0]
	for cmd in [_order("grid13_set", {"building_id": int(c.id), "share": true}), _order("grid13_repair", {"building_id": int(c.id)})]:
		_refused(w, cmd, "Build the maglev terminal first.", "%s without a terminal" % cmd.type)
	w.factions[0].stage = 9
	for cmd in _all(a, f[2][0]):
		_refused(w, cmd, "The maglev terminal needs Stage 10.", cmd.type)
	w.factions[0].stage = 10
	for cmd in _all(a, f[2][0]):
		check(w.preview_command(cmd) in ["", "The substation is not damaged."], "%s at Stage 10" % cmd.type)
	for cmd in _all(a, f[2][0], 1):
		check(w.preview_command(cmd) != "", "%s: not for another side" % cmd.type)
	w.factions[1].faction_def = "human_a"
	for cmd in _all(a, f[2][0], 1):
		check(w.preview_command(cmd) != "", "%s: nor for another Modern Human side" % cmd.type)


func _all(bunker: int, link: int, issuer := 0) -> Array:
	return [_order("grid13_set", {"building_id": bunker, "share": true, "reserve": 50}, issuer), _order("grid13_line", {"link_id": link, "on": true}, issuer),
		_order("grid13_repair", {"building_id": bunker}, issuer)]


func test_wrong_types_in_every_field() -> void:
	var f := _net(2, [[0, 1]])
	var bad := {"building_id": ["x", null, [], {}, true, Vector2i(1, 1)], "reserve": ["50", null, [], {}, true], "share": [1, 0, "yes", null, [], {}], "link_id": ["x", null, [], {}, false],
		"on": [1, 0.0, "on", null, []], "issuer": ["0", null, [], {}]}
	var was := var_to_bytes(f[0].sys_state.grid13)
	for cmd in _all(int(f[1][0].id), f[2][0]):
		for field in bad:
			if not cmd.has(field):
				continue
			for v in bad[field]:
				var c: Dictionary = cmd.duplicate()
				c[field] = v
				check_eq(Grid13.validate_command(f[0], c), "This order is not valid.", "%s with %s %s" % [cmd.type, field, str(v)])
		for field in cmd:
			if field in ["building_id", "link_id", "on"]:
				var c: Dictionary = cmd.duplicate()
				c.erase(field)
				check_eq(Grid13.validate_command(f[0], c), "This order is not valid.", "%s without %s" % [cmd.type, field])
	check(var_to_bytes(f[0].sys_state.grid13) == was, "asking changes nothing")


func test_reading_changes_nothing_and_gives_nothing_away() -> void:
	var f := _net(3, [[0, 1], [1, 2]])
	var w: SimWorld = f[0]
	_dark(w, f[1][1])
	var evs := _second(w, 6)
	w.factions[1].faction_def = "human_a"
	check_eq(Grid13.page(w, 1).get("bunkers", []) + Grid13.page(w, 1).get("lines", []), [], "another Modern Human side sees none of it")
	for ev in evs:
		if String(ev.type).begins_with("Grid13"):
			check_eq(ev.owners, [0], "%s is for its owner" % ev.type)
	var was := w.state_hash()
	var p := Grid13.page(w, 0)
	for b in p.bunkers:
		b.from[1] = 5
		b.classes.life.want = -1
	for l in p.lines:
		l.flow = -7
	Power13.page(w, 0, int(f[1][1].id)).grid["in"] = 99
	check_eq(w.state_hash(), was, "fresh rows")
	check(p.lines.size() == 2 and p.bunkers.size() == 3 and int(p.lines[0].to) == int(f[1][1].id), "who gives to whom")
	check_eq(Power13.page(w, 0, int(f[1][1].id)).grid["in"], int(_rec(w, f[1][1])["in"]), "the power page knows it too")


# ---------------------------------------------------------------- rule off, saves, random matches, cost
func test_with_lines_but_nobody_short_only_the_cooling_differs() -> void:
	var stores: Array = []
	for shared in [false, true]:
		var w := _grid({"grid13": shared})
		var bs := _bunkers(w, 2)
		for e in bs:
			_fit(w, e)
		_mag_line(w, bs[0], bs[1])
		_run(w, COLD + 80)
		check_eq(w.sys_state.has("grid13"), shared, "state only with the rule")
		check_eq(Power13.page(w, 0, int(bs[0].id)).has("grid"), shared, "the page too")
		stores.append(bs.map(func(e): return [int(_own(w, e).load) - (3 if shared else 0), int(_own(w, e).store), _own(w, e).served.production, bool(_own(w, e).short)]))
	check_eq(stores[0], stores[1], "nothing else changes")


func test_saved_in_every_state_it_goes_on_like_the_match_that_was_not_loaded() -> void:
	var f := _net(4, [[0, 1], [1, 2], [2, 3], [3, 0]], false)
	var w: SimWorld = f[0]
	var saves: Array = []
	var trace := {}
	var note := func(label): saves.append([label, w.tick, var_to_bytes(w.to_dict())])
	var go := func(n):
		for i in n:
			w.step()
			trace[w.tick] = w.state_hash()
	go.call(20)
	note.call("cooling down")
	go.call(70)
	for l in w.sys_state.grid13.lines.values():
		l.cool_until = w.tick + 30
	note.call("nearly cold")
	go.call(70)
	_dark(w, f[1][1], 40)
	_dark(w, f[1][2])
	note.call("before the first shared second")
	go.call(27)
	note.call("in the middle of a shared second")
	go.call(70)
	Rail13.cut_track(w, f[2][0], [1], "test")
	note.call("cut, not yet seen")
	go.call(70)
	Maglev13.terminal(w, int(f[1][2].id)).sub.hp = 0
	_ok(w, _order("grid13_repair", {"building_id": int(f[1][2].id)}), "repair")
	trace[w.tick] = w.state_hash()
	note.call("wrecked, crews on their way")
	go.call(70)
	_ok(w, _order("grid13_line", {"link_id": f[2][3], "on": false}), "off")
	_ok(w, _order("grid13_set", {"building_id": int(f[1][0].id), "share": false, "reserve": 80}), "set")
	note.call("switched off")
	go.call(70)
	for e in f[1]:
		_dark(w, e)
	for l in w.sys_state.grid13.lines.values():
		l.merge({"on": true, "live": true, "cool_until": w.tick}, true)
	Maglev13.terminal(w, int(f[1][2].id)).sub.hp = 600
	go.call(45)
	note.call("getting warm")
	go.call(70)
	var ran := {}
	for s in saves:
		var twin := SimWorld.from_dict(bytes_to_var(s[2]))
		for i in 65:
			twin.step()
			if not trace.has(twin.tick):
				break
			if twin.state_hash() != trace[twin.tick]:
				check(false, "%s: another match %d ticks on" % [s[0], i + 1])
				break
			ran[s[0]] = i + 1
		check(int(ran.get(s[0], 0)) >= 60, "%s: three shared seconds and more were compared (%s)" % [s[0], str(ran)])
		check_eq(Network13.count_check(twin), [], "%s: the books" % s[0])


## 2 to 10 bunkers on a random net with loops; surface feeds, tracks, substations, generators and whole bunkers fail and come back; the books after every tick.
func test_random_matches_with_the_books_after_every_tick() -> void:
	var moved := 0
	var seen := {}
	for seed_no in [2, 5, 13, 21, 34]:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_no
		var n: int = [2, 4, 6, 8, 10][[2, 5, 13, 21, 34].find(seed_no)]
		var pairs: Array = []
		for i in range(1, n):
			pairs.append([rng.randi_range(maxi(0, i - 2), i - 1), i])
		if n > 3:
			pairs.append([0, n - 1])
			pairs.append([1, n - 2])
		var f := _net(n, pairs)
		var w: SimWorld = f[0]
		for e in f[1]:
			for k in [1, 2]:
				var type: String = ["", "security", "power", "storage", "barracks", "air"][rng.randi() % 6]
				if type != "":
					_room(w, e, k, type)
			_own(w, e).store = rng.randi() % 1200
		for i in 60:
			var e: Dictionary = f[1][rng.randi() % n]
			if w.entities.has(int(e.id)):
				match rng.randi() % 8:
					0, 1, 2: _dark(w, e, int(_own(w, e).store) if rng.randi() % 2 == 0 else 0)
					3: _light(w, e)
					4: e.understrike_floors[1].erase("room")
					5: Maglev13.terminal(w, int(e.id)).sub.hp = rng.randi() % 3 * 200
					6: Rail13.cut_track(w, f[2][rng.randi() % f[2].size()], [rng.randi() % 8], "test")
					7:
						if i > 40 and n > 4:
							w.destroy(int(e.id), "test")
			for t in w.sys_state.rail13.tracks.values():
				if rng.randi() % 4 == 0:
					t.cut.clear()
			for l in w.sys_state.grid13.lines.values():   # no minute to wait here
				if int(l.cool_until) > w.tick:
					l.cool_until = w.tick
			if i % 6 == 0:
				_against_alone(w, "seed %d turn %d" % [seed_no, i])
			var left := 1 + rng.randi() % 45
			while left > 0:
				left -= 1
				_run(w, 1)
				if w.tick % C3.GRID_TICKS == 0:
					moved += _donors_ok(w, seed_no)
			for l in w.sys_state.grid13.lines.keys():
				seen[Grid13.line_row(w, l).state + ":" + Grid13.line_row(w, l).cause] = true
			if first_error != "" or failures.size() > 6:
				break
		_books_ok()
	check(moved > 5000, "power really moved (%d)" % moved)
	check(seen.has("down:cut") and seen.has("down:substation") and seen.has("live:"), "lines were in every state (%s)" % str(seen.keys()))


func _donors_ok(w: SimWorld, seed_no: int) -> int:
	var sum := 0
	for id in w.sys_state.grid13.bunkers:
		var rec: Dictionary = w.sys_state.grid13.bunkers[id]
		var own: Dictionary = w.sys_state.power13[id]
		sum += int(rec.out)
		check(int(own.store) >= 0 and int(own.store) <= int(own.store_max), "seed %d: battery of %d" % [seed_no, id])
		if int(rec.out) > 0:
			check(not bool(own.short) and own.served == own.want, "seed %d tick %d: donor %d is short" % [seed_no, w.tick, id])
			check(int(rec.bat) == 0 or int(own.store) >= Grid13.keep(int(own.store_max), int(rec.reserve)), "seed %d tick %d: donor %d is below its reserve" % [seed_no, w.tick, id])
			check(int(rec.bat) == 0 or int(own.backup) == 0 or own.served == own.want, "seed %d: generator" % seed_no)
		# every unit of the second: feed, generator, battery and grid on one side, rooms, loss, grid and waste on the other
		if int(rec["in"]) > 0:
			check(own.want.life - rec.short.life <= own.want.life, "seed %d: more than it wants" % seed_no)
	return sum


## The same second three times: every bunker alone, shared, and shared with every dictionary in another order.
func _against_alone(w: SimWorld, name: String) -> void:
	var worlds: Array = []
	for k in 3:
		var t := SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))
		t.tick = (t.tick / C3.GRID_TICKS + 1) * C3.GRID_TICKS
		worlds.append(t)
	for row in [["network13", "bunkers"], ["rail13", "tracks"], ["maglev13", "terminals"], ["grid13", "bunkers"], ["grid13", "lines"], ["power13", ""]]:
		var d: Dictionary = worlds[2].sys_state[row[0]] if row[1] == "" else worlds[2].sys_state[row[0]][row[1]]
		var keys := d.keys()
		keys.reverse()
		for key in keys:
			var v = d[key]
			d.erase(key)
			d[key] = v
	Grid13.look(worlds[0])
	for id in worlds[0].sys_state.power13:
		Power13._step(worlds[0], worlds[0].entities[id], worlds[0].sys_state.power13[id])
	Power13.tick(worlds[1])
	Power13.tick(worlds[2])
	for id in worlds[1].sys_state.power13:
		var alone: Dictionary = worlds[0].sys_state.power13[id]
		var shared: Dictionary = worlds[1].sys_state.power13[id]
		for c in C3.CLASSES:
			check(int(shared.served[c]) >= int(alone.served[c]), "%s: bunker %d has less %s than alone" % [name, id, c])
		check(shared == worlds[2].sys_state.power13[id] and worlds[1].sys_state.grid13.bunkers[id] == worlds[2].sys_state.grid13.bunkers[id], "%s: bunker %d: the order in the tables counts" % [name, id])
		check(bool(alone.short) == (Grid13._sum(worlds[1].sys_state.grid13.bunkers[id].short) + int(worlds[1].sys_state.grid13.bunkers[id]["in"]) > 0), "%s: bunker %d: what it lacks" % [name, id])


func test_cost_with_twelve_bunkers() -> void:
	var pairs: Array = range(1, 12).map(func(i): return [i - 1, i])
	pairs.append_array([[0, 11], [2, 8], [4, 10]])
	var f := _net(12, pairs)
	var w: SimWorld = f[0]
	for i in range(1, 12, 2):
		_dark(w, f[1][i])
	_second(w, 2)
	var sum := 0
	var worst := 0
	var without := 0
	var parts := [0, 0]
	for i in 200:
		w.tick += C3.GRID_TICKS
		var t := Time.get_ticks_usec()
		Power13.tick(w)
		t = Time.get_ticks_usec() - t
		sum += t
		worst = maxi(worst, t)
		t = Time.get_ticks_usec()
		for e in f[1]:
			Power13.read(w, e, _own(w, e))
		without += Time.get_ticks_usec() - t
		var reads := {}
		for e in f[1]:
			reads[int(e.id)] = Power13.read(w, e, _own(w, e))
		t = Time.get_ticks_usec()
		Grid13.look(w)
		parts[0] += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		Grid13.step(w, reads)
		parts[1] += Time.get_ticks_usec() - t
	print("  COST 12 bunkers, 14 lines, 6 short: one shared second %d us mean, %d us worst; reading alone %d us; lines %d us, sharing %d us; all that is %d us a tick" % [sum / 200, worst, without / 200, parts[0] / 200, parts[1] / 200, sum / 200 / C3.GRID_TICKS])
	check(int(_rec(w, f[1][1])["in"]) > 0, "it did share")
	check(sum / 200 < 20000, "no single tick may stand out")
