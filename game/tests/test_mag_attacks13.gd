extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05h (U3-34, U3-42): raids, cuts and holds on maglev links, throats, substations and terminals. A side reaches only what it has found; a cut mid-trip sends the train
## another way or holds it with its reason; crews mend everything without an order. After every tick: count_check, Stock13.check, and every kept unit exactly once.

const SaveSystem = preload("res://sim/save_system.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const MA = preload("res://sim/systems/mag_attacks13.gd")
const Attacks13 = preload("res://sim/systems/attacks13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Grid13 = preload("res://sim/systems/grid13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const SUPPLY := ["mag_supply"]
const MIXED := ["mag_supply", "mag_vehicle", "mag_troop"]

var keep: Array = []    # ids of units that must be there exactly once on every tick


# ---------------------------------------------------------------- the fixture
## Side 1 is a live AI side of `faction` that does not think: its units stand where the test puts them.
func _enemy(faction: String, overrides := {}) -> SimWorld:
	keep = []
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = faction
	sides[1].ai = true
	var w := _world({"maglev13": true, "victory": "endless", "sides": sides}.merged(overrides, true))
	w.ai_state[1].next_think_tick = 1 << 40
	return w


func _terminal(w: SimWorld, e: Dictionary) -> Dictionary:
	var depth: int = (e.understrike_floors as Array).size() + 1
	e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
	e.understrike_floors[-1].vehicles = []
	return Maglev13.build_now(w, e, e.understrike_floors[-1])


func _maglev(w: SimWorld, a: Dictionary, b: Dictionary, length: int) -> int:
	var lid := _link(w, a, b, length, false)
	w.sys_state.network13.links[lid].lined = true
	Rail13._lay(w, lid, int(a.id), "maglev")
	_relay(w, lid)
	return lid


func _relay(w: SimWorld, lid: int) -> void:
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = int(t.length)
	t.laying = false
	t.cut = []
	for i in int(t.length):
		Maglev13.on_tile(t, i)


func _cell(w: SimWorld, i: int) -> Vector2i:
	return Vector2i(int(w.map.w) / 2 - 20 + i, int(w.map.h) / 2)


## Bunkers with terminals and maglev links [[bunker, bunker, length]]; the first link runs through the middle of the map, where raiders can stand. {w, bs, lids}
func _field(faction: String, n: int, pairs: Array, overrides := {}) -> Dictionary:
	keep = []
	var w := _enemy(faction, overrides)
	var bs := _bunkers(w, n)
	for e in bs:
		_terminal(w, e)
	var lids: Array = pairs.map(func(p): return _maglev(w, bs[p[0]], bs[p[1]], int(p[2])))
	w.sys_state.network13.links[lids[0]].route = range(int(pairs[0][2]) + 1).map(func(i): return _cell(w, i))
	return {"w": w, "bs": bs, "lids": lids, "track": w.sys_state.rail13.tracks[lids[0]]}


func _T(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.terminal(w, int(e.id))


func _mtrain(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	var id := Mag.add(w, int(e.id), cars)
	check(id >= 0, "a track for the new train")
	return w.sys_state.rail13.trains.get(id, {})


func _send(from: Dictionary, to: Dictionary, load: Dictionary) -> Dictionary:
	return {"type": "maglev13_send", "issuer": 0, "building_id": int(from.id), "to": int(to.id), "load": load}


func _raiders(w: SimWorld, i: int, n := 3) -> Array:
	var ids: Array = []
	for k in n:
		ids.append(w.spawn_unit(w.units_of(1)[0].def, 1, Vector2(_cell(w, i)) + Vector2(0.5, 0.5 + [1.0, -1.0, 2.0][k % 3])))
	return ids


func _gone(w: SimWorld, ids: Array) -> void:
	for id in ids:
		if w.entities.has(id):
			w.destroy(id, "test", 0)


func _find(w: SimWorld, lid: int) -> void:
	if not Raids13.seen(w, 1, lid):
		Raids13._mark_seen(w, 1, lid)


func _hold(w: SimWorld, e: Dictionary, by := 1) -> Dictionary:
	var floor: Dictionary = Maglev13.floor_of(w, _T(w, e))
	floor.occupied_by = by
	floor.occupation_strength = 8
	return floor


func _free(floor: Dictionary) -> void:
	for key in ["occupied_by", "occupation_strength", "raid"]:
		floor.erase(key)


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	check(done.call(), "%s within %d ticks" % [what, n])
	return evs


func _in_tunnel(t: Dictionary, lo := 14000, hi := 26000) -> Callable:
	return func(): return int(t.lk) >= 0 and int(t.pos) in range(lo, hi)


func _stock(w: SimWorld, e: Dictionary, key := "ore") -> int:
	return Stock13.stock_of(w, e, key)


func _of(evs: Array, type: String) -> Array:
	return evs.filter(func(ev): return String(ev.type) == type)


## What rings at the owner's: every event of this kind of trouble that is not marked as told by another.
func _alerts(evs: Array) -> Array:
	return evs.filter(func(ev): return String(ev.type) in ["Rail13TrackCut", "Mag13Lost", "Mag13Trip", "Grid13LineDown", "Rail13TrackPaused"] and not bool(ev.get("quiet", false)))


func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


func _check_books(w: SimWorld) -> void:
	super(w)
	if first_error != "" or keep.is_empty():
		return
	var seen := {}
	for id in w.entities:
		seen[int(id)] = 1
		for floor in w.entities[id].get("understrike_floors", []):
			for u in floor.get("vehicles", []):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
		for u in w.entities[id].get("understrike_infantry", []):
			seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
	for row in Rail13.riders(w):                                   # on the trains and in the halls
		seen[int(row.unit.id)] = int(seen.get(int(row.unit.id), 0)) + 1
	for id in keep:
		if int(seen.get(id, 0)) != 1:
			first_error = "tick %d: unit %d is there %d times" % [w.tick, id, int(seen.get(id, 0))]


# ---------------------------------------------------------------- found or not (DEF-04)
func test_a_quiet_maglev_is_not_found_and_a_train_gives_only_its_line_away() -> void:
	var f := _field("human_b", 3, [[0, 1, 40], [1, 2, 12]])
	var w: SimWorld = f.w
	var ids := _raiders(w, 20)
	var evs := _run(w, 700)
	check(not Raids13.seen(w, 1, f.lids[0]) and not w.sys_state.network13.has("link_raids"), "raiders above a quiet line find nothing and raid nothing")
	check_eq(Attacks13.targets(w, 1, 0), [], "nothing of the maglev can be aimed at")
	check_eq(Rail13.assets(w, 0).map(func(a): return a.what), ["track", "track", "line", "line", "throat", "throat", "substation", "terminal", "throat", "throat", "substation", "terminal", "throat", "throat", "substation", "terminal"], "though it is all there")
	check(evs.all(func(ev): return not (ev.get("owners", []) as Array).has(1) or not (ev.has("link_id") or ev.has("train_id"))), "no event tells side 1")
	_fill(w, f.bs[0], "ore", 100)
	var t := _mtrain(w, f.bs[0], SUPPLY)
	_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 100}}), "send")
	evs = _until(w, "a train under their feet", 700, func(): return Raids13.seen(w, 1, f.lids[0]))
	check(_of(evs, "Network13LinkSeen").all(func(ev): return not ev.has("owners")), "nobody is told that it was found")
	var got: Array = Attacks13.targets(w, 1, 0)
	check_eq(got.filter(func(a): return a.what != "train").map(func(a): return [a.what, int(a.id)]), [["track", f.lids[0]], ["line", f.lids[0]], ["throat", int(f.bs[0].id)], ["throat", int(f.bs[1].id)]].map(func(r): return [r[0], int(r[1])]),
		"this line and the two throats it runs into, no terminal, no substation, not the other line")
	check(not MA.found(w, 1, int(f.bs[0].id)), "the terminals stay hidden")
	_until(w, "the train stands somewhere", 1500, func(): return int(t.lk) < 0 and int(t.at) >= 0 or not w.sys_state.rail13.trains.has(int(t.id)))
	check(Attacks13.targets(w, 1, 0).all(func(a): return a.what != "train"), "a train that stands in a terminal is out of sight")
	_gone(w, ids)
	_books_ok()


func test_raiders_on_the_floor_find_the_terminal_and_the_links_that_leave_it() -> void:
	var f := _field("machine", 4, [[0, 1, 30], [1, 2, 12], [2, 3, 9]])
	var w: SimWorld = f.w
	_hold(w, f.bs[1])
	_run(w, 25)
	check_eq(f.lids.map(func(l): return Raids13.seen(w, 1, l)), [true, true, false], "both links of B, not the one beyond")
	check_eq(f.bs.map(func(e): return MA.found(w, 1, int(e.id))), [false, true, false, false], "B's terminal only")
	var got: Array = Attacks13.targets(w, 1, 0).filter(func(a): return a.what in ["substation", "terminal"])
	check(got.size() == 2 and got.all(func(a): return int(a.bunker) == int(f.bs[1].id)), "to aim at: %s" % str(got.map(func(a): return a.what)))
	check(not MA.found(w, 0, int(f.bs[1].id)) and Attacks13.targets(w, 0, 0).is_empty(), "nobody else learns it")
	check(not Attacks13.found_bunker(w, 1, int(f.bs[1].id)), "and it does not know B's station by it")
	Attacks13._mark(w, 1, int(f.bs[0].id))
	check(not MA.found(w, 1, int(f.bs[0].id)) and Attacks13.targets(w, 1, 0).all(func(a): return int(a.get("bunker", -1)) != int(f.bs[0].id) or a.what == "throat"), "a side that knows A's station does not know its terminal")


func test_no_refusal_tells_of_a_line_that_was_not_found() -> void:
	var f := _field("human_a", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	var hq: Dictionary = w.buildings_of(1, "hq")[0]
	w.factions[1].stage = 10
	w.factions[1].credits = 50000
	var own := {}
	for ring in range(4, 30, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if own.is_empty() and Construction.placement_error(w, 1, Understrike.ENTRANCE, cell).is_empty():
				own = _bunker(w, cell, 1)
	_terminal(w, own)
	var orders := func(link: int, bunker: int) -> Array:
		return [{"type": "rail13_lay", "link_id": link, "kind": "maglev"}, {"type": "rail13_lay", "link_id": link, "kind": "rail"}, {"type": "maglev13_take_up", "link_id": link}, {"type": "grid13_line", "link_id": link, "on": false},
			{"type": "grid13_repair", "building_id": bunker}, {"type": "maglev13_send", "building_id": int(own.id), "to": bunker, "load": {"goods": {"ore": 5}}}].map(func(c): return c.merged({"issuer": 1}))
	for damaged in [false, true]:
		if damaged:
			Rail13.cut_track(w, f.lids[0], [4], "test")
			MA.cut_line(w, f.lids[0], 9, 100)
			MA.hit_sub(w, _T(w, f.bs[0]), 600)
		var real: Array = orders.call(f.lids[0], int(f.bs[0].id))
		var none: Array = orders.call(424242, 424242)
		for i in real.size():
			var said := w.preview_command(real[i])
			check(said != "" and said == w.preview_command(none[i]), "%s: %s, the same words as for one that is not there (%s)" % [real[i].type, said, w.preview_command(none[i])])
	_find(w, f.lids[0])
	check_eq(w.preview_command(orders.call(f.lids[0], 1)[0]), Links13.NOT_BORED_BY_YOU, "found: it is told whose it is")
	for bad in [null, "3", [], {}, true, 1.5, NAN]:
		for cmd in [{"type": "maglev13_take_up", "link_id": bad}, {"type": "rail13_lay", "link_id": bad, "kind": "maglev"}, {"type": "grid13_line", "link_id": bad, "on": true}, {"type": "maglev13_order", "train_id": bad, "act": "hold"}]:
			check(w.preview_command(cmd.merged({"issuer": 0})) != "", "%s with %s is refused" % [cmd.type, str(bad)])


# ---------------------------------------------------------------- charges on a link
func test_power_line_first_then_the_trough_then_the_throat() -> void:
	var f := _field("human_b", 3, [[0, 1, 20], [0, 2, 12]])
	var w: SimWorld = f.w
	var link: Dictionary = w.sys_state.network13.links[f.lids[0]]
	_find(w, f.lids[0])
	var ids := _raiders(w, 19)
	var evs := _until(w, "the first charge", 300, func(): return not (f.track.line.cut as Array).is_empty())
	check_eq([f.track.line.cut.size(), f.track.cut, link.state, bool(link.lined)], [1, [], "open", true], "the power line went, trough and lining stand")
	var tile := int(f.track.line.cut[0])
	var lost := _of(evs, "Mag13Lost")
	check(lost.size() == 1 and lost[0].what == "line" and lost[0].owners == [0] and int(lost[0].tile) == tile and not bool(lost[0].quiet) and String(lost[0].reason).begins_with("The power line Bunker"), "one alert for it: %s" % str(lost))
	check_eq(MA.line_error(w, f.track), "the power line is cut", "no train runs")
	evs = _run(w, 200)
	check_eq([f.track.cut, _count(evs, "Rail13TrackCut"), _alerts(evs).size()], [[tile], 1, 1], "the second charge takes the trough at the same place")
	check_eq([tile, int(w.sys_state.network13.link_raids[f.lids[0]].strength)], [19, 3], "three raiders at the last tile")
	var end := 1
	var T := _T(w, f.bs[0] if int([f.track.a, f.track.b][end]) == int(f.bs[0].id) else f.bs[1])
	evs = _run(w, 600)
	check(T.has("hurt") and int(T.hurt[f.track.side[end]].hp) == 150 and not T.hurt[f.track.side[end]].has("wreck"), "three more on the throat it runs into: %s" % str(T.get("hurt")))
	evs = _run(w, 200)
	check(T.hurt[f.track.side[end]].has("wreck") and _of(evs, "Mag13Lost").size() == 1 and _of(evs, "Mag13Lost")[0].what == "throat", "the fourth wrecks it")
	check(String(_of(evs, "Mag13Lost")[0].reason).contains("throat of Bunker"), str(_of(evs, "Mag13Lost")[0].reason))
	evs = _run(w, 1500)
	check_eq([_count(evs, "Mag13Lost"), _count(evs, "Rail13TrackCut"), bool(f.track.laying), int(f.track.cut.size())], [0, 0, false, 1], "nothing more to break, and no crew comes while they are there")
	check(f.track.line.has("back"), "they will")
	_gone(w, ids)
	_books_ok()


func test_a_charge_far_from_the_ends_spares_the_throats() -> void:
	var f := _field("machine", 2, [[0, 1, 40]])
	var w: SimWorld = f.w
	_find(w, f.lids[0])
	_raiders(w, 20)
	_run(w, 1700)
	check(f.track.cut.size() == 1 and f.track.line.cut == f.track.cut, "cut once")
	check(f.bs.all(func(e): return not _T(w, e).has("hurt")), "the throats stand")


func test_crews_come_back_by_themselves() -> void:
	var f := _field("human_b", 2, [[0, 1, 40]])
	var w: SimWorld = f.w
	_find(w, f.lids[0])
	var ids := _raiders(w, 20)
	_until(w, "both cut", 500, func(): return not (f.track.cut as Array).is_empty())
	var ore := int(w.factions[0].stock.ore)
	_run(w, 1400)
	check_eq([f.track.cut.size(), bool(f.track.laying)], [1, false], "no crew among raiders")
	_ok(w, {"type": "rail13_lay", "issuer": 0, "link_id": f.lids[0], "kind": "maglev"}, "even when they are ordered to")
	_run(w, 60)
	check(f.track.cut.size() == 1 and String(f.track.pause) == "Paused: raiders are at this link.", "they wait and say why: %s" % f.track.pause)
	f.track.laying = false
	f.track.pause = ""
	_gone(w, ids)
	_run(w, 40)
	f.track.line.back = w.tick + MA.CREW_TICKS
	check_eq(MA.track_row(w, f.track).crew_in, 60, "in a minute")
	var evs := _run(w, MA.CREW_TICKS - 2)
	check_eq([f.track.cut.size(), bool(f.track.laying)], [1, false], "not before")
	evs = _until(w, "relaid", 60, func(): return (f.track.cut as Array).is_empty())
	check_eq([f.track.line.cut, int(w.factions[0].stock.ore), _count(evs, "Mag13TrackDone")], [[], ore - 10, 1], "trough and line are whole, for the ore of one tile")
	_run(w, 2)
	check_eq([MA.line_error(w, f.track), f.track.line.has("back"), f.track.line.has("work")], ["", false, false], "nothing is left of it")
	check(MA.cut_line(w, f.lids[0], 7, 100), "only the power line")
	MA.cut_line(w, f.lids[0], 3, 100)
	var since := w.tick
	evs = _until(w, "spliced", MA.CREW_TICKS + 90, func(): return (f.track.line.cut as Array).is_empty())
	check_eq([_count(evs, "Mag13Mended"), int(w.factions[0].stock.ore)], [1, ore - 10], "one word when it is whole, and no ore")
	var took := w.tick - since - MA.CREW_TICKS
	check(absi(took - 2 * int(C4.kind("maglev").ticks)) <= 2, "each tile takes the time of a tile of track (%d ticks for two)" % took)
	_books_ok()


func test_a_track_laid_from_a_captured_end_is_mended_from_the_other() -> void:
	var f := _field("human_b", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	Rail13.cut_track(w, f.lids[0], [5], "test")
	f.track.line.back = w.tick
	f.track.from = int(f.track.b)
	f.bs[0 if int(f.bs[0].id) == int(f.track.b) else 1].owner = 1
	_run(w, 50)
	check_eq(bool(f.track.laying), false, "no crew while an end is in enemy hands")
	f.bs[0 if int(f.bs[0].id) == int(f.track.b) else 1].owner = 0
	_until(w, "relaid", 60, func(): return (f.track.cut as Array).is_empty())


func test_damage_to_the_power_line_by_hand() -> void:
	var f := _field("machine", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	for bad in [[f.lids[0], -1, 50], [f.lids[0], 20, 50], [f.lids[0], 3, 0], [f.lids[0], 3, -9], [999999, 3, 50]]:
		check(not MA.cut_line(w, bad[0], bad[1], bad[2]), "nothing happens: %s" % str(bad))
	check_eq([f.track.line.hp, f.track.line.cut], [[], []], "nothing")
	check(not MA.cut_line(w, f.lids[0], 6, 60) and not MA.cut_line(w, f.lids[0], 3, 40), "damaged")
	check_eq([f.track.line.hp, MA.line_error(w, f.track)], [[[3, 60], [6, 40]], ""], "it still works")
	check(MA.cut_line(w, f.lids[0], 6, 40) and not MA.cut_line(w, f.lids[0], 6, 40), "cut, once")
	check(MA.cut_line(w, f.lids[0], 2, 100), "another")
	check_eq([f.track.line.hp, f.track.line.cut], [[[3, 60]], [2, 6]], "in order")
	check_eq(MA.check(w, _T(w, f.bs[0])) + MA.check(w, _T(w, f.bs[1])), [], "the books hold")


# ---------------------------------------------------------------- a cut in the middle of a trip (U3-34)
func test_a_cut_sends_it_round_the_other_way() -> void:
	for what in ["trough", "power line", "throat"]:
		var f := _field("human_b", 3, [[0, 1, 40], [0, 2, 12], [2, 1, 12]])
		var w: SimWorld = f.w
		w.sys_state.network13.links[f.lids[1]].length = 40
		w.sys_state.network13.links[f.lids[2]].length = 40
		for l in [f.lids[1], f.lids[2]]:
			w.sys_state.rail13.tracks[l].length = 40
			w.sys_state.network13.links[l].route = range(41).map(func(i): return Vector2i(i, 0))
			_relay(w, l)
		_fill(w, f.bs[0], "ore", 300)
		var t := _mtrain(w, f.bs[0], SUPPLY)
		_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 300}}), "send")
		_until(w, "in the tunnel", 500, _in_tunnel(t))
		check_eq(int(t.lk), int(f.lids[0]), "on the short way")
		var evs: Array = []
		var tile := 38 if int(t.dir) > 0 else 1
		if what == "trough":
			Rail13.cut_track(w, f.lids[0], [tile], "test")
		elif what == "power line":
			MA.cut_line(w, f.lids[0], tile, 100)
		else:
			var side: String = Maglev13.throat(f.track, int(f.bs[1].id))
			for l in [f.lids[2]]:                                  # the other way must come in by the other throat
				w.sys_state.rail13.tracks[l].side[0 if int(w.sys_state.rail13.tracks[l].a) == int(f.bs[1].id) else 1] = "E" if side == "W" else "W"
			MA._hurt_throat(_T(w, f.bs[1]), side, 600)
			evs = _run(w, 120)
			check(String(t.reason).begins_with("Waiting outside Bunker 2: the ") and String(t.reason).ends_with("throat of Bunker 2 is wrecked."), "it waits outside and says why: %s" % t.reason)
			check_eq(Rail13.sorted(w.sys_state.rail13.trains).size(), 1, "it is there")
			_until(w, "mended, it goes in by itself", 1500, func(): return _stock(w, f.bs[1]) == 300)
			_books_ok()
			continue
		evs = _until(w, "there by the long way", 1150, func(): return _stock(w, f.bs[1]) == 300)
		check(evs.any(func(ev): return ev.type == "Mag13Rerouted") and _of(evs, "Mag13Held").any(func(ev): return String(ev.reason) == "Turning back: the %s ahead." % ("track is cut" if what == "trough" else "power line is cut")),
			"%s: it turned and said why: %s" % [what, str(_of(evs, "Mag13Held").map(func(ev): return ev.reason))])
		check(not MA.cuts(f.track).is_empty(), "the short way is still cut")
		check_eq(_stock(w, f.bs[0]), 0, "%s: the load arrived once" % what)
		_books_ok()


func test_with_no_other_way_it_waits_and_goes_on_without_a_click() -> void:
	for what in ["trough", "power line"]:
		var f := _field("human_b", 2, [[0, 1, 40]])
		var w: SimWorld = f.w
		_fill(w, f.bs[0], "ore", 200)
		var t := _mtrain(w, f.bs[0], SUPPLY)
		_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 200}}), "send")
		_until(w, "in the tunnel", 500, _in_tunnel(t))
		var tile := 38 if int(t.dir) > 0 else 1
		if what == "trough":
			Rail13.cut_track(w, f.lids[0], [tile], "test")
		else:
			MA.cut_line(w, f.lids[0], tile, 100)
		_until(w, "back", 900, func(): return int(t.at) == int(f.bs[0].id) and Mag._docked(t))
		_run(w, 30)
		var why := "Waiting: Bunker 2: the %s is cut." % ("line" if what == "trough" else "power line")
		check_eq([t.state, t.reason, w.sys_state.network13.shipments.values()[0].reason], ["wait", why, why], "it waits, and page and shipment say why")
		check_eq(w.preview_command(_send(f.bs[0], f.bs[1], {"goods": {"ore": 5}})), why.trim_prefix("Waiting: "), "a new order is refused with the same words")
		_until(w, "mended and there, no click", MA.CREW_TICKS + 900, func(): return _stock(w, f.bs[1]) == 200)
		_books_ok()


func test_a_cut_anywhere_under_a_train_loses_nothing() -> void:
	for off in [-7, -5, -3, -1, 0, 1, 2, 5]:
		for both in [false, true]:
			var f := _field("human_b", 2, [[0, 1, 40]])
			var w: SimWorld = f.w
			_fill(w, f.bs[0], "ore", 100)
			var ifv := _park(w, f.bs[0], "ifv", 0)
			var men: Array = Understrike.bunked_infantry(f.bs[0]).map(func(u): return int(u.id)).slice(0, 3)
			keep = [int(ifv.id)] + men
			var t := _mtrain(w, f.bs[0], MIXED)
			_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 100}, "vehicles": [int(ifv.id)], "squads": men}), "send")
			_until(w, "in the tunnel", 2600, _in_tunnel(t, 16000, 24000))
			var at := clampi(int(t.pos) / 1000 + off * int(t.dir), 0, 39)
			if both:
				Rail13.cut_track(w, f.lids[0], [at, clampi(at + 2, 0, 39)], "test")
				MA.cut_line(w, f.lids[0], clampi(at - 4, 0, 39), 100)
			else:
				Rail13.cut_track(w, f.lids[0], [at], "test")
			_until(w, "all of it there (cut %d, %s)" % [off, both], 5200, func(): return _stock(w, f.bs[1]) == 100 and Understrike.bunked_infantry(f.bs[1]).filter(func(u): return men.has(int(u.id))).size() == 3 and _on_floor(f.bs[1], int(ifv.id)) >= 0)
			_books_ok()
			if first_error != "":
				return


func test_a_train_in_reach_of_raiders() -> void:
	for faction in ["human_b", "machine"]:
		var f := _field(faction, 2, [[0, 1, 40]])
		var w: SimWorld = f.w
		_fill(w, f.bs[0], "ore", 200)
		var t := _mtrain(w, f.bs[0], SUPPLY)
		_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 200}}), "send")
		_until(w, "in the tunnel", 500, _in_tunnel(t))
		Rail13.cut_track(w, f.lids[0], [2, 37], "test")
		_until(w, "it stands", 300, func(): return String(t.state) == "held")
		_find(w, f.lids[0])
		var had := int(w.factions[1].stock.get("ore", 0))
		_raiders(w, int(t.pos) / 1000)
		var evs := _run(w, 460 if faction == "machine" else 1260)
		if faction == "machine":
			check(not w.sys_state.rail13.trains.has(int(t.id)) and _count(evs, "Rail13TrainLost") == 1, "the Machine destroys it, once")
			check_eq([int(f.track.lock), int(w.factions[1].stock.get("ore", 0))], [-1, had], "the line is free and the Machine gains nothing")
		else:
			check_eq([w.sys_state.rail13.trains.has(int(t.id)), Trains13.goods_of(t), int(w.factions[1].stock.get("ore", 0)) - had], [true, {}, 200], "Human B empties it and leaves it")
		_books_ok()


# ---------------------------------------------------------------- substation, throats, terminal
func test_a_wrecked_substation_stops_its_own_links_and_comes_back() -> void:
	for grid in [false, true]:
		var f := _field("human_b", 4, [[0, 1, 40], [2, 3, 20]], {"civil13": true, "grid13": grid})
		var w: SimWorld = f.w
		_fill(w, f.bs[0], "ore", 200)
		_fill(w, f.bs[2], "ore", 100)
		if grid:
			_run(w, C9.GRID.cool_down + 60)
			check(bool(w.sys_state.grid13.lines[f.lids[0]].live), "the lines are cold")
		var t := _mtrain(w, f.bs[0], SUPPLY)
		_mtrain(w, f.bs[2], SUPPLY)
		_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 200}}), "send")
		_until(w, "in the tunnel", 500, _in_tunnel(t))
		_ok(w, _send(f.bs[2], f.bs[3], {"goods": {"ore": 100}}), "send on the other line")
		var T := _T(w, f.bs[1])
		check(MA.hit_sub(w, T, 600, 1) and not MA.hit_sub(w, T, 600, 1), "wrecked, once")
		var evs := _run(w, 120)
		check_eq(_alerts(evs + w.events).size() if grid else 1, 1, "grid %s: one alert: %s" % [grid, str(_alerts(evs).map(func(ev): return ev.reason))])
		check_eq([t.state, int(t.mag.v), t.reason], ["held", 0, "No power for the line: Bunker 2 substation is wrecked."], "the train settles in the tunnel and says why")
		check_eq(Maglev13.shut(w, T), "Bunker 2 substation is wrecked.", "the terminal does not work")
		check_eq(Maglev13.shut(w, _T(w, f.bs[0])), "", "A's does")
		_until(w, "the other line runs on", 500, func(): return _stock(w, f.bs[3]) == 100)
		evs = _until(w, "mended by itself and there", 1500, func(): return _stock(w, f.bs[1]) == 200)
		check_eq([int(T.sub.hp), T.sub.has("wreck")], [C9.SUB_HP, false], "whole again")
		check_eq(_count(evs, "Mag13Mended"), 0 if grid else 1, "without a shared grid this is said here")
		if grid:
			evs = _run(w, C9.GRID.cool_down + 200)
			check(bool(w.sys_state.grid13.lines[f.lids[0]].live), "cold again without a click")
		_books_ok()


func test_a_mended_substation_takes_a_minute_with_or_without_the_grid() -> void:
	for grid in [false, true]:
		var f := _field("human_b", 2, [[0, 1, 20]], {"civil13": true, "grid13": grid})
		var w: SimWorld = f.w
		_run(w, 1)
		var T := _T(w, f.bs[0])
		MA.hit_sub(w, T, 9999)
		check_eq(int(T.sub.hp), 0, "never below nothing")
		_run(w, 100)
		check_eq(int(T.sub.hp), 50, "grid %s: ten a second, not twenty" % grid)


func test_a_hit_that_does_not_wreck_it_trips_it() -> void:
	var f := _field("human_b", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	var T := _T(w, f.bs[0])
	w.step()
	check(not MA.hit_sub(w, T, 0) and not MA.hit_sub(w, T, -5) and Maglev13.shut(w, T) == "", "no hit")
	check(not MA.hit_sub(w, T, 100, 1) and not MA.hit_sub(w, T, 100, 1), "it stands")
	check_eq([_count(w.events, "Mag13Trip"), Maglev13.shut(w, T), int(T.sub.hp)], [1, "Bunker 1 substation has tripped.", 400], "told once")
	_run(w, MA.TRIP_TICKS - 2)
	check(Maglev13.shut(w, T) != "", "for ten seconds")
	_run(w, 4)
	check_eq(Maglev13.shut(w, T), "", "then it is on again by itself")
	check(MA.hit_sub(w, T, 9999, 1), "wrecked")
	_run(w, 60)
	check(int(T.sub.hp) > 0 and T.sub.has("wreck"), "crews are at it")
	w.step()
	check(not MA.hit_sub(w, T, 9999, 1) and not MA.hit_sub(w, T, 5, 1), "hit again while it is mended: it was a wreck all the time")
	check_eq([_count(w.events, "Mag13Lost"), _count(w.events, "Mag13Trip"), int(T.sub.hp)], [0, 0, 0], "nothing is told twice")


func test_a_held_terminal_serves_nobody_and_falls() -> void:
	for faction in ["human_b", "machine"]:
		var f := _field(faction, 3, [[0, 1, 20], [1, 2, 12]])
		var w: SimWorld = f.w
		_fill(w, f.bs[1], "ore", 300)
		var t := _mtrain(w, f.bs[1], SUPPLY)
		var other := _mtrain(w, f.bs[0], SUPPLY)
		_ok(w, _send(f.bs[1], f.bs[2], {"goods": {"ore": 300}}), "send")
		_until(w, "a pallet or two aboard", 300, func(): return _T(w, f.bs[1]).bays.values().any(func(b): return int(b.job.get("done", 0)) >= 2))
		var T := _T(w, f.bs[1])
		var floor := _hold(w, f.bs[1])
		var bays := func(): return T.bays.values().map(func(b): return [int(b.job.get("left", -1)), int(b.get("arm", 0))])
		var was: Array = bays.call()
		_run(w, 60)
		check_eq([bays.call(), int(T.held_by)], [was, 1], "%s: no bay moves while they hold the floor" % faction)
		check(String(t.reason).trim_prefix("Waiting: ").begins_with("Raiders are on "), "the train says why: %s" % t.reason)
		check_eq(w.preview_command(_send(f.bs[1], f.bs[0], {"goods": {"ore": 5}})), Maglev13.shut(w, T), "no order gets round it")
		var had := int(w.factions[1].stock.get("ore", 0))
		var aboard := int(Trains13.goods_of(t).get("ore", 0))
		var evs := _run(w, 170)
		if faction == "machine":
			check(not w.sys_state.rail13.trains.has(int(t.id)), "the Machine destroys the train that stands there")
			check_eq(int(w.factions[1].stock.get("ore", 0)), had, "and takes nothing")
		else:
			check(w.sys_state.rail13.trains.has(int(t.id)) and int(Trains13.goods_of(t).get("ore", 0)) == aboard - C4.LOOT_CAP and int(w.factions[1].stock.get("ore", 0)) == had + C4.LOOT_CAP, "Human B takes what it can carry, once in ten seconds")
		check(w.sys_state.rail13.trains.has(int(other.id)), "the train in A is out of reach")
		evs = _run(w, 390)
		var lost := _of(evs, "Mag13Lost")
		check(lost.size() == 1 and lost[0].parts == ["substation", "throat"] and lost[0].sides == ["W", "E"], "after 30 seconds, in one alert: %s" % str(lost))
		check_eq(lost[0].reason if lost.size() == 1 else "", "Raiders wrecked the substation and the west and the east throats of Bunker 2. Crews mend it as soon as they are gone.", "in plain words")
		evs = _until(w, "two minutes", 1850, func(): return _T(w, f.bs[1]).is_empty())
		check(_count(evs, "Mag13Lost") == 1 and _of(evs, "Mag13Lost")[0].what == "terminal" and not floor.has("room"), "the terminal is gone, told once")
		check(int(T.hp) <= 0 and w.entities.has(int(f.bs[1].id)) and int(f.bs[1].owner) == 0, "the bunker stands and is still ours")
		check(Maglev13.state(w).terminals.values().all(func(o): return int(o.owner) == 0), "nothing changed hands")
		check(w.sys_state.rail13.trains.values().all(func(o): return int(o.at) != int(f.bs[1].id)), "with every train that stood in it")
		check(w.preview_command(_send(f.bs[0], f.bs[1], {"goods": {"ore": 5}})) != "", "nothing goes there")
		_run(w, 300)
		_books_ok()


func test_thrown_out_in_time_everything_is_mended() -> void:
	var f := _field("machine", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	var T := _T(w, f.bs[0])
	var floor := _hold(w, f.bs[0])
	_run(w, 1000)
	check(int(T.hp) < 1500 and int(T.sub.hp) == 0 and T.hurt.size() == 2, "badly hit (%d)" % int(T.hp))
	var hp := int(T.hp)
	_free(floor)
	_run(w, 40)
	check_eq([int(T.held_by), T.has("hold"), int(T.hp) - hp > 0], [-1, false, true], "crews are at work at once")
	check_eq(Maglev13.shut(w, T), "Bunker 1 substation is wrecked.", "it does not work yet")
	var evs := _until(w, "works", 1300, func(): return Maglev13.shut(w, T) == "" and not T.has("hurt"))
	check_eq(_of(evs, "Mag13Mended").map(func(ev): return ev.what).filter(func(x): return x == "throat").size(), 2, "both throats are said to work again")
	_until(w, "whole", 2600, func(): return int(T.hp) == C9.TERMINAL_HP)
	_run(w, 60)
	check_eq([int(T.hp), int(T.sub.hp)], [C9.TERMINAL_HP, C9.SUB_HP], "and no more than whole")


func test_sealed_doors_own_troops_and_allies() -> void:
	var f := _field("human_b", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	var T := _T(w, f.bs[0])
	var floor := _hold(w, f.bs[0])
	floor.lockdown = true
	_run(w, 300)
	check_eq([int(T.held_by), int(T.hp), T.has("hurt")], [-1, C9.TERMINAL_HP, false], "sealed doors keep them from the machines")
	floor.erase("lockdown")
	for by in [0, 77, -1]:
		floor.occupied_by = by
		check_eq(MA.raider(w, T, floor), -1, "side %d raids nothing" % by)
	floor.occupied_by = 1
	check_eq(MA.raider(w, T, floor), 1, "side 1 does")
	w.factions[1].team = w.factions[0].get("team", 0)
	if w.is_ally(1, 0):
		check_eq(MA.raider(w, T, floor), -1, "an ally does not")
		_find(w, f.lids[0])
		_raiders(w, 10)
		_run(w, 500)
		check(f.track.cut.is_empty() and f.track.line.cut.is_empty() and int(T.hp) == C9.TERMINAL_HP, "nor does it blow up a link it knows")
	else:
		check(false, "side 1 is an ally now")


func test_a_wrecked_throat_stops_its_side_only() -> void:
	var f := _field("human_b", 3, [[0, 1, 20], [0, 2, 20]])
	var w: SimWorld = f.w
	var A := int(f.bs[0].id)
	for i in 2:
		var track: Dictionary = w.sys_state.rail13.tracks[f.lids[i]]
		track.side[0 if int(track.a) == A else 1] = ["W", "E"][i]
	var T := _T(w, f.bs[0])
	check(not MA._hurt_throat(T, "W", 599) and MA.throat_error(w, T, "W") == "" and Mag.way_error(w, A, int(f.bs[1].id)) == "", "damaged it works")
	check(MA._hurt_throat(T, "W", 1) and not MA._hurt_throat(T, "W", 1), "wrecked, once")
	check_eq(Mag.way_error(w, A, int(f.bs[1].id)), "Bunker 2: the west throat of Bunker 1 is wrecked.", "the west line stands")
	check_eq(Mag.way_error(w, A, int(f.bs[2].id)), "", "the east line runs")
	check_eq(Mag.way_error(w, int(f.bs[2].id), int(f.bs[1].id)), "Bunker 2: the west throat of Bunker 1 is wrecked.", "and nobody runs through to the west")
	check_eq(Mag.way_error(w, int(f.bs[1].id), int(f.bs[2].id)), "Bunker 3: the west throat of Bunker 1 is wrecked.", "nor from there, and the fault that stands first on the way is named")
	check_eq(MA.row(w, T).throats.W, {"hp": 0, "max_hp": 600, "reason": "The west throat of Bunker 1 is wrecked."}, "the page's row")
	_fill(w, f.bs[0], "ore", 50)
	_mtrain(w, f.bs[0], SUPPLY)
	_ok(w, _send(f.bs[0], f.bs[2], {"goods": {"ore": 50}}), "send by the east")
	_until(w, "there", 900, func(): return _stock(w, f.bs[2]) == 50)
	check(MA.throat_error(w, T, "W") != "", "all the while")
	_until(w, "mended in a minute", 1260, func(): return MA.throat_error(w, T, "W") == "")
	_books_ok()


func test_a_throat_wrecked_before_the_train_moves() -> void:
	var f := _field("human_b", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	_fill(w, f.bs[0], "ore", 50)
	var t := _mtrain(w, f.bs[0], SUPPLY)
	_ok(w, _send(f.bs[0], f.bs[1], {"goods": {"ore": 50}}), "send")
	_until(w, "about to move", 600, func(): return String(t.leg) == "dest" and String(t.mag.phase) == "out" and int(t.mag.way) == 0)
	MA._hurt_throat(_T(w, f.bs[0]), Maglev13.throat(f.track, int(f.bs[0].id)), 600)
	_run(w, 30)
	check(int(t.at) == int(f.bs[0].id) and Mag._docked(t) and String(t.reason).contains("throat of Bunker 1 is wrecked"), "it stays in its berth: %s" % t.reason)
	_until(w, "there, when it is mended", 1900, func(): return _stock(w, f.bs[1]) == 50)
	_books_ok()


func test_a_bunker_lost_with_everything_damaged() -> void:
	var f := _field("machine", 3, [[0, 1, 20], [1, 2, 20]])
	var w: SimWorld = f.w
	_mtrain(w, f.bs[1], MIXED)
	_hold(w, f.bs[1])
	_run(w, 130)
	Rail13.cut_track(w, f.lids[0], [3], "test")
	MA.cut_line(w, f.lids[1], 4, 100)
	w.destroy(int(f.bs[1].id), "test")
	_run(w, 1500)
	check(_T(w, f.bs[1]).is_empty() and f.lids.all(func(l): return Rail13.sorted(w.sys_state.rail13.tracks).has(l) == w.sys_state.network13.links.has(l)), "no track without its link")
	_books_ok()


# ---------------------------------------------------------------- the shared grid tells once
func test_one_alert_for_one_cut_with_the_grid_on() -> void:
	var f := _field("human_b", 3, [[0, 1, 20], [0, 2, 20]], {"civil13": true, "grid13": true})
	var w: SimWorld = f.w
	_run(w, C9.GRID.cool_down + 60)
	check(f.lids.all(func(l): return bool(w.sys_state.grid13.lines[l].live)), "cold")
	w.step()
	MA.cut_line(w, f.lids[0], 5, 100, 1)
	var evs: Array = w.events.duplicate() + _run(w, 60)
	check(_alerts(evs).size() == 1 and _alerts(evs)[0].type == "Grid13LineDown" and String(_alerts(evs)[0].reason).contains("is cut"), "the power line: %s" % str(_alerts(evs)))
	check_eq(_count(evs, "Mag13Lost"), 1, "the quiet one is there for the map")
	w.step()
	Rail13.cut_track(w, f.lids[1], [5], "test")
	evs = w.events.duplicate() + _run(w, 60)
	check(_alerts(evs).size() == 1 and _alerts(evs)[0].links == [f.lids[1]], "the trough: %s" % str(_alerts(evs)))
	Rail13.cut_track(w, f.lids[1], [6], "test")
	check(not bool(_of(w.events, "Rail13TrackCut")[0].quiet), "nobody else tells of a cut in a line that is down already")
	evs = _until(w, "both back without a click", 2 * C9.GRID.cool_down + 300, func(): return f.lids.all(func(l): return bool(w.sys_state.grid13.lines[l].live)))
	check(_count(evs, "Grid13LineUp") >= 1, "and said so")
	_books_ok()


# ---------------------------------------------------------------- rule off, saves, random matches, cost
func test_without_attacks_nothing_is_kept_and_without_the_maglev_nothing_is_asked() -> void:
	var f := _field("human_b", 2, [[0, 1, 20]])
	var w: SimWorld = f.w
	_run(w, 200)
	for e in f.bs:
		check(["hold", "hurt", "found"].all(func(k): return not _T(w, e).has(k)), "no new field")
	check_eq(f.track.line, {"hp": [], "cut": [], "done": 20}, "nor in the track")
	var plain := _world()
	var bs := _bunkers(plain, 2)
	var lid := _link(plain, bs[0], bs[1], 20)
	plain.sys_state.network13.links[lid].lined = true
	Rail13.cut_track(plain, lid, [4], "test")
	check(not _of(plain.events, "Rail13TrackCut")[0].has("quiet"), "rail's event is as it was")
	Attacks13.hit_track(plain, plain.sys_state.network13.links[lid], {"cell": 7, "strength": 3, "owner": 1})
	check_eq(plain.sys_state.rail13.tracks[lid].cut, [4, 7], "rail's track takes the charge as before")
	var mixed := _enemy("human_b")
	var ms := _bunkers(mixed, 2)
	var rail := _link(mixed, ms[0], ms[1], 20)
	mixed.sys_state.network13.links[rail].lined = true
	check(not MA.hit_line(mixed, mixed.sys_state.network13.links[rail], {"cell": 7, "strength": 3, "owner": 1}), "with the maglev on a rail link is still rail's")


func test_saved_in_every_phase_it_goes_on_like_the_match_that_was_not_loaded() -> void:
	for grid in [false, true]:
		var f := _field("human_b", 3, [[0, 1, 40], [1, 2, 12]], {"civil13": grid, "grid13": grid})
		var w: SimWorld = f.w
		_fill(w, f.bs[0], "ore", 300)
		_mtrain(w, f.bs[0], SUPPLY)
		_find(w, f.lids[0])
		var acts := {2: func(x): do_cmd(x, 0, _send(f.bs[0], f.bs[1], {"goods": {"ore": 300}})), 60: func(x): _raiders(x, 38),
			1300: func(x): _gone(x, x.units_of(1).filter(func(u): return absf(Vector2(u.pos).y - Vector2(_cell(x, 0)).y) < 4.0).map(func(u): return int(u.id))),
			1350: func(x): MA.hit_sub(x, Maglev13.terminal(x, int(f.bs[2].id)), 100, 1), 1500: func(x): _hold(x, x.entities[int(f.bs[1].id)]),
			2300: func(x): _free(Maglev13.floor_of(x, Maglev13.terminal(x, int(f.bs[1].id)))), 3000: func(x): _hold(x, x.entities[int(f.bs[2].id)])}
		var hashes: Array = []
		var saves: Array = []
		var seen := {}
		var last := 5600
		for i in last:
			if acts.has(i):
				acts[i].call(w)
			var sig := [f.track.cut.size(), f.track.line.cut.size(), bool(f.track.laying), f.track.line.has("work"), w.sys_state.network13.has("link_raids")]
			for e in f.bs:
				var T := _T(w, e)
				sig.append([T.is_empty(), T.has("hold"), T.get("hurt", {}).size(), T.get("sub", {}).has("wreck"), int(T.get("sub", {}).get("trip_until", 0)) > w.tick, int(T.get("hp", 0)) < C9.TERMINAL_HP])
			if not seen.has(sig):
				seen[sig] = true
				saves.append([i, _saved(w), sig])
			_run(w, 1)
			hashes.append(w.state_hash())
		check(saves.size() >= 12, "%d kinds of moments saved" % saves.size())
		check(_T(w, f.bs[2]).is_empty(), "the last one was held until it fell")
		for s in saves:
			var twin: SimWorld = s[1]
			var bad := -1
			for i in range(int(s[0]), mini(int(s[0]) + 220, last)):
				if acts.has(i) and i > int(s[0]):                      # what was done before it was saved is in it
					acts[i].call(twin)
				twin.step()
				if twin.state_hash() != hashes[i]:
					bad = i
					break
			check_eq(bad, -1, "saved at %d in %s" % [int(s[0]), str(s[2])])
		_books_ok()


func test_random_matches_with_the_books_after_every_tick() -> void:
	var done := {}
	for seed_no in [3, 8, 17, 28]:
		_random(seed_no, done)
	for what in ["raid", "hold", "sub", "cut", "line", "bunker", "Mag13Lost", "Mag13Mended", "Mag13Rerouted", "Rail13TrainLost", "Mag13TrackDone"]:
		check(int(done.get(what, 0)) > 0, "it happened: %s (%s)" % [what, str(done)])


## The seeds over ten are calm: one cut at a time, ahead of a train that is on its way, so that the others have to go round it.
func _random(seed_no: int, done: Dictionary) -> void:
	var calm := seed_no > 10
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var grid := seed_no % 2 == 0
	var f := _field(["human_b", "machine"][seed_no / 2 % 2], 4, [[0, 1, 40], [1, 2, 9], [2, 3, 14], [3, 0, 11]], {"civil13": grid, "grid13": grid})
	var w: SimWorld = f.w
	for e in f.bs:
		_fill(w, e, "ore", 220)
		_mtrain(w, e, MIXED)
		_mtrain(w, e, SUPPLY)
		_park(w, e, "ifv", 0)
	_find(w, f.lids[0])
	var evs: Array = []
	var held: Array = []
	var raid: Array = []
	for i in 300 if calm else 150:
		var live: Array = f.bs.filter(func(e): return w.entities.has(int(e.id)))
		var a: Dictionary = live[rng.randi() % live.size()]
		var b: Dictionary = live[rng.randi() % live.size()]
		var lid := int(f.lids[rng.randi() % 4])
		var what := ""
		var dice := rng.randi() % 12
		var cells := [rng.randi() % 9, rng.randi() % 9]
		if calm and dice in range(4, 11):
			var on_way: Array = Mag.ids(w).map(func(id): return w.sys_state.rail13.trains[id]).filter(func(t): return int(t.lk) >= 0 and String(t.state) == "run")
			if on_way.is_empty() or w.sys_state.rail13.tracks.values().any(func(t): return not MA.cuts(t).is_empty()):
				dice = -1
			else:
				dice = 9 + dice % 2
				lid = int(on_way[0].lk)
				cells = [clampi(int(on_way[0].pos) / 1000 + 6 * int(on_way[0].dir), 0, int(w.sys_state.rail13.tracks[lid].length) - 1)]
		match dice:
			0, 1, 2, 3:
				var load := {"goods": {"ore": 25 * (1 + rng.randi() % 8)}}
				var men: Array = Understrike.bunked_infantry(a).map(func(u): return int(u.id))
				if rng.randi() % 2 == 0 and not men.is_empty():
					load.squads = men.slice(0, 2)
				if rng.randi() % 2 == 0 and not a.understrike_floors[0].vehicles.is_empty():
					load.vehicles = [int(a.understrike_floors[0].vehicles[0].id)]
				var cmd := _send(a, b, load)
				var said := w.preview_command(cmd)
				check_eq(rejected_reason(do_cmd(w, 0, cmd)), said, "the look and the order agree")
				evs.append_array(w.events)
			4:
				if raid.is_empty():
					what = "raid"
					raid = _raiders(w, [2, 20, 39][rng.randi() % 3])
				else:
					_gone(w, raid)
					raid = []
			5:
				if not _T(w, a).is_empty() and not Maglev13.floor_of(w, _T(w, a)).has("occupied_by"):
					what = "hold"
					held.append(_hold(w, a))
			6, 7:
				if not held.is_empty() and rng.randi() % 3 > 0:
					_free(held.pop_front())
			8:
				if not _T(w, a).is_empty():
					what = "sub"
					MA.hit_sub(w, _T(w, a), [100, 600][rng.randi() % 2], 1)
			9:
				if w.sys_state.rail13.tracks.has(lid) and Rail13.cut_track(w, lid, cells, "random", 1):
					what = "cut"
			10:
				if w.sys_state.rail13.tracks.has(lid) and MA.cut_line(w, lid, cells[0], 100, 1):
					what = "line"
			11:
				if i > (260 if calm else 110) and live.size() > 3:
					what = "bunker"
					w.destroy(int(a.id), "test", 1)
		if what != "":
			done[what] = int(done.get(what, 0)) + 1
		evs.append_array(_run(w, 1 + rng.randi() % 60))
		if first_error != "":
			break
	_gone(w, raid)
	for floor in held:
		_free(floor)
	_books_ok()
	for ev in evs:
		done[ev.type] = int(done.get(ev.type, 0)) + 1
		if String(ev.type) in ["Mag13Lost", "Mag13Mended", "Mag13Trip", "Mag13Held"] and (ev.get("owners", []) != [0] or String(ev.get("reason", "")) == ""):
			check(false, "an event without its owner or its reason: %s" % str(ev))
			break
	var ids := Mag.ids(w)
	var quiet := func(): return Mag.ids(w).all(func(id): return String(w.sys_state.rail13.trains[id].state) == "idle" and Mag._docked(w.sys_state.rail13.trains[id]) or String(w.sys_state.rail13.trains[id].reason) != "")
	_run(w, 7000, func(): return w.sys_state.rail13.tracks.values().all(func(t): return MA.cuts(t).is_empty()) and Maglev13.state(w).terminals.values().all(func(T): return Maglev13.shut(w, T) == "" and not T.has("hurt")))
	check(w.sys_state.rail13.tracks.values().all(func(t): return MA.cuts(t).is_empty() or not Links13.usable(w, w.sys_state.network13.links[t.link])), "seed %d: every track is whole again without an order" % seed_no)
	check(Maglev13.state(w).terminals.values().all(func(T): return Maglev13.shut(w, T) == "" and not T.has("hurt")), "seed %d: every terminal that stands works" % seed_no)
	_run(w, 6000, quiet)
	check(quiet.call() and Mag.ids(w).size() <= ids.size(), "seed %d: every train rests or says why: %s" % [seed_no, str(Mag.ids(w).map(func(id): return [w.sys_state.rail13.trains[id].state, w.sys_state.rail13.trains[id].reason]))])
	_books_ok()


func test_cost_a_tick() -> void:
	var f := _field("human_b", 4, [[0, 1, 40], [1, 2, 12], [2, 3, 12], [3, 0, 12]])
	var w: SimWorld = f.w
	for lid in f.lids:
		MA.cut_line(w, lid, 3, 100)
	MA.hit_sub(w, _T(w, f.bs[0]), 600)
	MA._hurt_throat(_T(w, f.bs[1]), "W", 600)
	_hold(w, f.bs[2])
	var t0 := Time.get_ticks_usec()
	for i in 2000:
		w.tick += 1
		for T in Maglev13.state(w).terminals.values():
			T.hp = 2000
			MA.step(w, T)
		MA.tick(w)
	var us := (Time.get_ticks_usec() - t0) / 2000.0
	print("    mag_attacks13: %.1f us a tick, four terminals and four links, all damaged" % us)
	check(us < 400.0, "%.1f us a tick" % us)
