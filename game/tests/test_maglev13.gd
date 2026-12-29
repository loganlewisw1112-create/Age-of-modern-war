extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05a, LOG-05b: the maglev terminal as a floor of its own, its shafts, the stage gate, maglev track laid, cut, taken up and saved, wrong orders,
## the enemy's links, and the books after every tick. No train runs yet: those are job S2's tests.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")
const Grid13 = preload("res://sim/systems/grid13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const FT = preload("res://sim/systems/floor_types13.gd")
const Content13 = preload("res://sim/systems/content13.gd")

const NOT_VALID := "This order is not valid."
const OLD_KIND := "Choose a kind of track."


func _mag(overrides := {}) -> SimWorld:
	return _world({"maglev13": true}.merged(overrides, true))


func _order(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _lay(link: int, kind := "maglev") -> Dictionary:
	return {"type": "rail13_lay", "issuer": 0, "link_id": link, "kind": kind}


func _up(link: int) -> Dictionary:
	return {"type": "maglev13_take_up", "issuer": 0, "link_id": link}


## One more, empty floor under the bunker, as a finished dig leaves it.
func _deep(w: SimWorld, e: Dictionary) -> Dictionary:
	var depth: int = (e.understrike_floors as Array).size() + 1
	e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
	e.understrike_floors[-1].vehicles = []
	return e.understrike_floors[-1]


func _terminal(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.build_now(w, e, _deep(w, e))


## Two terminals and a lined link of `length` tiles without track: [w, a, b, link id].
func _line(length := 12, overrides := {}) -> Array:
	var w := _mag(overrides)
	var bs := _bunkers(w, 2)
	for e in bs:
		_terminal(w, e)
	var lid := _link(w, bs[0], bs[1], length, false)
	w.sys_state.network13.links[lid].lined = true
	return [w, bs[0], bs[1], lid]


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	check_eq(w.preview_command(cmd), text, what)
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


## A whole order of every kind, for the gates that come before its own checks.
func _every_order(e: Dictionary, link := 1) -> Array:
	return [_order("maglev13_build", e, {"floor_id": int(e.understrike_floors[-1].id)}), _up(link), _order("maglev13_module", e, {"module": "storage"}),
		_order("maglev13_train", e, {"cars": ["mag_supply", "mag_troop"]}), _order("maglev13_layout", e, {"name": "Mixed", "cars": ["mag_supply"]}),
		_order("maglev13_send", e, {"to": 2, "load": {"goods": {"ore": 50}}}), _order("maglev13_order", e, {"train_id": 1, "act": "hold"}),
		_order("maglev13_bay", e, {"bay": "A1:0", "open": false}), _order("maglev13_table", e, {"table": "T1", "car": 0, "to": "siding"}),
		_order("maglev13_heavy", e, {"act": "gantry"}), _order("maglev13_service", e, {"unit_id": 1}), _order("maglev13_on", e, {"part": "storage", "on": false})]


# ---------------------------------------------------------------- the rule
func test_the_rules_need_what_they_stand_on() -> void:
	for row in [[{"maglev13": true}, "maglev13 needs network13 and rail13."], [{"maglev13": true, "network13": true}, "maglev13 needs network13 and rail13."],
			[{"grid13": true, "network13": true}, "grid13 needs network13 and civil13."], [{"far13": true}, "far13 needs network13."],
			[{"practice13_s9": true, "network13": true, "rail13": true, "practice13": true, "maglev13": true}, "practice13_s9 needs practice13, maglev13 and grid13."],
			[{"maglev13": 1, "network13": true, "rail13": true}, "maglev13 must be true or false."],
			[{"network13": true, "rail13": true, "civil13": true, "practice13": true, "maglev13": true, "grid13": true, "far13": true, "practice13_s9": true}, ""]]:
		check_eq(SimWorld.validate_config(SimWorld.default_config().merged(row[0], true)), row[1], str(row[0]))


func test_with_the_rule_off_nothing_of_it_is_there() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 12, false)
	w.sys_state.network13.links[lid].lined = true
	for key in ["maglev13", "grid13", "far13"]:
		check(not w.sys_state.has(key), "no %s state" % key)
	_refused(w, _lay(lid), OLD_KIND, "no maglev track")
	_station(w, bs[0])
	_refused(w, _cmd("rail13_train", bs[0], {"train": ["mag_nose", "mag_supply"]}), "Choose the cars of the train.", "no maglev cars on rail")
	for cmd in _every_order(bs[0], lid):
		check_eq(w.preview_command(cmd), "The maglev is not on in this match.", cmd.type)
	check_eq(w.preview_command({"type": "grid13_set", "issuer": 0, "building_id": int(bs[0].id)}), "The shared grid is not on in this match.", "grid13_set")
	_ok(w, _lay(lid, "rail"), "rail as before")
	_run(w, 40)
	check(not w.sys_state.rail13.tracks[lid].has("line") and not w.sys_state.rail13.tracks[lid].has("side"), "a rail track has none of the maglev's fields")
	_books_ok()


func test_every_rule_of_slices_one_to_five_and_nine_together() -> void:   # G25
	var w := _mag({"airwing13": true, "civil13": true, "strike13": true, "grid13": true, "far13": true})
	var bs := _bunkers(w, 2)
	_terminal(w, bs[0])
	_run(w, 200)
	check_eq(Maglev13.shut(w, Maglev13.terminal(w, int(bs[0].id))), "", "the terminal works")
	_books_ok()


# ---------------------------------------------------------------- stage gate
func test_below_stage_ten_every_order_names_the_stage() -> void:
	var f := _line()
	var w: SimWorld = f[0]
	w.factions[0].stage = 9
	for cmd in _every_order(f[1], f[3]):
		_refused(w, cmd, "The maglev terminal needs Stage 10.", cmd.type)
	_refused(w, _lay(f[3]), "The maglev terminal needs Stage 10.", "rail13_lay")
	w.factions[0].stage = 10
	check_eq(w.preview_command(_lay(f[3])), "", "at Stage 10 the track may be laid")


# ---------------------------------------------------------------- the terminal floor
func test_built_as_the_deepest_floor_for_its_price_and_time() -> void:
	var w := _mag()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor := _deep(w, e)
	var was: Dictionary = {"credits": int(w.factions[0].credits), "ore": int(w.factions[0].stock.ore), "timber": int(w.factions[0].stock.timber)}
	var cmd := _order("maglev13_build", e, {"floor_id": int(floor.id)})
	if not _ok(w, cmd, "build"):
		return
	check_eq(was.credits - int(w.factions[0].credits) >= 2600, true, "2600 credits")
	check_eq(was.ore - int(w.factions[0].stock.ore), 600, "600 ore")
	check_eq(was.timber - int(w.factions[0].stock.timber), 650, "650 timber")
	check_eq(int(floor.room.remaining_ticks) in [2999, 3000], true, "3000 ticks to go (%d)" % int(floor.room.remaining_ticks))
	var names: Array = w.sys_state.network13.bunkers[int(e.id)].shafts.map(func(s): return s.name)
	for sid in C9.TERMINAL_FLOOR.rises:   # G17
		check_eq(names.count(FT.SHAFTS[sid].name), 1, "%s is kept free from the start" % sid)
	_refused(w, cmd, "A bunker has only 1 maglev terminal.", "one a bunker, being built")
	var evs := _run(w, 3100, func(): return not Maglev13.terminal(w, int(e.id)).is_empty())
	check(evs.any(func(ev): return ev.type == "Mag13Built" and int(ev.building_id) == int(e.id) and int(ev.floor_id) == int(floor.id) and ev.owners == [0]), "Mag13Built")
	check(evs.size() > 0 and w.tick >= 2990, "not before its time (tick %d)" % w.tick)
	var T := Maglev13.terminal(w, int(e.id))
	check_eq([int(T.owner), int(T.floor_id), T.berths, T.bays.size(), Maglev13.shut(w, T)], [0, int(floor.id), {"A1": -1, "A2": -1, "BY": -1, "H1": -1, "H2": -1}, 12, ""], "its record")
	check_eq(w.sys_state.network13.bunkers[int(e.id)].shafts.size(), names.size(), "the shafts are in the list once")
	_refused(w, _order("maglev13_build", e, {"floor_id": int(floor.id)}), "A bunker has only 1 maglev terminal.", "one a bunker")
	_books_ok()


func test_why_a_floor_is_refused() -> void:
	var w := _mag()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor := _deep(w, e)
	var cmd := _order("maglev13_build", e, {"floor_id": int(floor.id)})
	check_eq(w.preview_command(cmd), "", "it fits")
	check_eq(w.preview_command(_order("maglev13_build", e, {"floor_id": int(e.understrike_floors[0].id)})), "The maglev terminal must be the deepest floor.", "not under another floor")
	check_eq(w.preview_command(_order("maglev13_build", e, {"floor_id": 987654})), "Select an excavated floor.", "no such floor")
	w.sys_state[Understrike.JOBS] = {int(e.id): {}}
	check_eq(Maglev13.build_error(w, int(e.id), int(floor.id)), "The maglev terminal must be the deepest floor.", "a floor is being dug under it")
	w.sys_state.erase(Understrike.JOBS)
	floor.room = {"id": 1, "type": "storage", "remaining_ticks": 0}
	check_eq(w.preview_command(cmd), "The maglev terminal needs a whole floor: this one already has a room.", "a room")
	floor.erase("room")
	floor.repair_ticks = 50
	check_eq(w.preview_command(cmd), "Secure this sector first: it is raided, held or damaged.", "damaged")
	floor.repair_ticks = 0
	_park(w, e, "ifv", 3)
	check_eq(w.preview_command(cmd), "Move the vehicles off this floor first: the maglev terminal takes all of it.", "a vehicle")
	floor.vehicles = []
	floor.works = [{"id": 77, "kind": "wing", "template": "portal", "state": "digging", "cells": [Vector2i(-3, 6)]}]
	check_eq(w.preview_command(cmd), "Finish digging this floor first.", "crews are digging")
	floor.works[0].state = "done"
	check(w.preview_command(cmd).begins_with("The maglev terminal's west link throat would stand in the"), "a dug room in the throat (%s)" % w.preview_command(cmd))
	floor.works = []
	w.factions[0].credits = 2599
	check(w.preview_command(cmd) != "", "too dear by one credit")
	w.factions[0].credits = 2600
	check_eq(w.preview_command(cmd), "", "just enough")


func test_nothing_is_dug_or_surveyed_under_it() -> void:   # G24
	var w := _mag()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor := _deep(w, e)
	var dig := {"type": "understrike_expand_floor", "issuer": 0, "building_id": int(e.id)}
	var survey := {"type": "understrike_survey_sector", "issuer": 0, "building_id": int(e.id), "floor_id": int(floor.id)}
	var stay := "The maglev terminal must stay the deepest floor."
	check(w.preview_command(dig) != stay and w.preview_command(survey) != stay, "open before (%s / %s)" % [w.preview_command(dig), w.preview_command(survey)])
	_ok(w, _order("maglev13_build", e, {"floor_id": int(floor.id)}), "build")
	_refused(w, dig, stay, "dig while it is built")
	_refused(w, survey, stay, "survey while it is built")
	floor.room.remaining_ticks = 0
	_run(w, 21)
	_refused(w, dig, stay, "dig under the finished one")
	_refused(w, survey, stay, "survey under the finished one")


func test_shaft_against_shaft() -> void:
	var small: Array = FT.SHAFTS.small_launch_tube.rect
	check(not FT.overlaps(small, FT.SHAFTS.seraph_tube.rect), "the small tube is clear of the Seraph tube")
	check(FT.overlaps([24.0, -11.0, 4.5, 4.5], FT.SHAFTS.seraph_tube.rect), "its old place was not")
	for a in C9.TERMINAL_FLOOR.rises:
		for b in FT.SHAFTS:
			check(a == b or not FT.overlaps(FT.SHAFTS[a].rect, FT.SHAFTS[b].rect), "%s against %s" % [a, b])
	var other := {"name": "test shaft", "rect": [25.0, -12.0, 2.0, 2.0], "top": 0, "bottom": 1, "own": []}
	check_eq(FT.clash(FT.TYPES, {"floor_types": {}, "shafts": [other]}, 4, C9.TERMINAL), "The small launch tube would cut the test shaft.", "a shaft above, in its place")
	other.top = 5
	other.bottom = 6
	check_eq(FT.clash(FT.TYPES, {"floor_types": {}, "shafts": [other]}, 4, C9.TERMINAL), "", "one that ends elsewhere does not touch it")
	var same := FT.new_shaft("small_launch_tube", 0, 3, [3])
	check_eq(FT.clash(FT.TYPES, {"floor_types": {}, "shafts": [same]}, 4, C9.TERMINAL), "", "the same shaft is no clash")
	var w := _mag({"airwing13": true})   # the owner's stack: Seraph floor above, terminal below
	var e: Dictionary = _bunkers(w, 1)[0]
	Network13.AirTube13.build_floor_now(w, e, _deep(w, e), "air_seraph")
	check_eq(w.preview_command(_order("maglev13_build", e, {"floor_id": int(_deep(w, e).id)})), "", "under a Seraph floor")


func test_the_floor_draws_its_power() -> void:
	for shared in [false, true]:
		var w := _mag({"civil13": true, "grid13": shared})
		var e: Dictionary = _bunkers(w, 1)[0]
		var P: GDScript = SimWorld.Power13
		_terminal(w, e)
		_run(w, 40)
		var rows: Array = P.consumers(e).filter(func(c): return c.type == C9.TERMINAL)
		check_eq(rows.map(func(c): return [c.cls, int(c.load)]), [["production", 50]], "50 units, production")
		e.understrike_floors[-1].room.cut13 = true
		check(String(P.why(e, C9.TERMINAL)).contains("Maglev terminal"), "a cut says which floor (%s)" % P.why(e, C9.TERMINAL))
		check_eq(Maglev13.power_error(w, Maglev13.terminal(w, int(e.id))) != "", true, "the terminal knows")


func test_an_unjoined_grid_changes_nothing() -> void:
	var states: Array = []
	for shared in [false, true]:
		var w := _mag({"civil13": true, "grid13": shared})
		_terminal(w, _bunkers(w, 3)[1])
		_run(w, 130)
		states.append(var_to_str(w.sys_state.power13))
	check_eq(states[0], states[1], "power13 is the same with and without the shared grid")


# ---------------------------------------------------------------- track
func test_only_a_lined_link_between_two_terminals_takes_it() -> void:
	var f := _line()
	var w: SimWorld = f[0]
	var link: Dictionary = w.sys_state.network13.links[f[3]]
	link.lined = false
	_refused(w, _lay(f[3]), "Line this link first: a maglev needs a lined tunnel.", "not lined")
	link.lined = true
	var T: Dictionary = w.sys_state.maglev13.terminals[int(f[2].id)]
	w.sys_state.maglev13.terminals.erase(int(f[2].id))
	check_eq(w.preview_command(_lay(f[3])), "Both ends need a maglev terminal.", "one terminal")
	w.sys_state.maglev13.terminals[int(f[2].id)] = T
	T.owner = 1
	check_eq(w.preview_command(_lay(f[3])), "Both ends need a maglev terminal.", "the other one is not ours")
	T.owner = 0
	check_eq(w.preview_command(_lay(f[3])), "", "both")
	_track(w, f[3])
	_refused(w, _lay(f[3]), "This link already carries rail track: beside its road a link takes one kind of track. Take up the rail first.", "rail lies there")


func test_laid_tile_by_tile_beside_an_open_road() -> void:
	var f := _line(12)
	var w: SimWorld = f[0]
	var road := func(): return Trips13.find_route(w, int(f[1].id), int(f[2].id))
	check_eq(road.call(), [f[3]], "the road is open before")
	check_eq(Trips13.find_route(w, int(f[1].id), int(f[2].id), "maglev"), [], "no maglev yet")
	var ore := int(w.factions[0].stock.ore)
	_ok(w, _lay(f[3]), "lay")
	var from := w.tick
	var track: Dictionary = w.sys_state.rail13.tracks[f[3]]
	_run(w, 200)
	check(int(track.done) > 0 and int(track.done) < 12, "under way (%d)" % int(track.done))
	check_eq(int(track.line.done), int(track.done), "the power line keeps up")
	check_eq(road.call(), [f[3]], "the road is open while crews lay")
	check_eq(Trips13.find_route(w, int(f[1].id), int(f[2].id), "maglev"), [], "half a track is none")
	var evs := _run(w, 600, func(): return not bool(track.laying))
	check_eq(_count(evs, "Mag13TrackDone"), 1, "Mag13TrackDone")
	check_eq(_count(evs, "Rail13TrackLaid"), 0, "not rail's event too")
	check(absi(w.tick - from - 12 * 36) <= 2, "36 ticks a tile (%d)" % (w.tick - from))
	check_eq(ore - int(w.factions[0].stock.ore), 120, "10 ore a tile")
	check_eq(road.call(), [f[3]], "the road is open after")
	check_eq(Trips13.find_route(w, int(f[1].id), int(f[2].id), "maglev"), [f[3]], "a maglev line")
	check_eq(Trips13.find_route(w, int(f[1].id), int(f[2].id), "rail"), [], "and no railway")
	var west := int(f[1].cell.x) if int(track.a) == int(f[1].id) else int(f[2].cell.x)
	var east := int(f[2].cell.x) if int(track.a) == int(f[1].id) else int(f[1].cell.x)
	if west != east:
		check_eq(track.side, ["E", "W"] if west < east else ["W", "E"], "the throats look at each other")
	_books_ok()


func test_cut_and_relaid() -> void:
	var f := _line(12)
	var w: SimWorld = f[0]
	_ok(w, _lay(f[3]), "lay")
	var track: Dictionary = w.sys_state.rail13.tracks[f[3]]
	_run(w, 600, func(): return not bool(track.laying))
	check(not Rail13.damage_track(w, f[3], 5, 149), "149 of 150 does not cut it")
	check(Rail13.damage_track(w, f[3], 5, 1), "one more does")
	track.line.hp.append([5, 40])
	track.line.cut.append(5)
	check_eq([track.cut, Trips13.find_route(w, int(f[1].id), int(f[2].id), "maglev")], [[5], []], "cut: no line")
	_ok(w, _lay(f[3]), "relay")
	_run(w, 60, func(): return not bool(track.laying))
	check_eq([track.cut, track.line], [[], {"hp": [], "cut": [], "done": 12}], "one tile, and its power line, whole again")
	check_eq(Trips13.find_route(w, int(f[1].id), int(f[2].id), "maglev"), [f[3]], "a line again")
	_books_ok()


func test_taking_up_rail_and_maglev_gives_half_the_ore() -> void:   # G6
	var f := _line(12)
	var w: SimWorld = f[0]
	_refused(w, _up(f[3]), "This link carries no track.", "nothing there")
	_refused(w, _up(999999), "This link carries no track.", "no such link")
	var rail := _track(w, f[3])
	Rail13.cut_track(w, f[3], [2, 3], "test")
	rail.lock = 5
	check_eq(w.preview_command(_up(f[3])), "A train is on this link: wait until it has left.", "a train has the link")
	rail.lock = -1
	var ore := int(w.factions[0].stock.ore)
	var here := Stock13.stock_of(w, f[1], "ore") + Stock13.stock_of(w, f[2], "ore")
	_ok(w, _up(f[3]), "take up rail")
	check_eq(Stock13.stock_of(w, f[1], "ore") + Stock13.stock_of(w, f[2], "ore") - here, 25, "into the Storage at our end")
	check(w.events.any(func(ev): return ev.type == "Mag13TakenUp" and int(ev.ore) == 25 and ev.kind == "rail"), "Mag13TakenUp")
	check_eq(int(w.factions[0].stock.ore) - ore, 25, "10 standing tiles of 5, half of it")
	check(not w.sys_state.rail13.tracks.has(f[3]), "the link is empty")
	_ok(w, _lay(f[3]), "then the maglev")
	_run(w, 100)
	var done := int(w.sys_state.rail13.tracks[f[3]].done)
	ore = int(w.factions[0].stock.ore)
	_ok(w, _up(f[3]), "taken up while crews lay it")
	check_eq(int(w.factions[0].stock.ore) - ore, done * 5, "half of 10 ore a tile")
	_run(w, 50)
	_books_ok()


func test_the_railway_never_picks_a_maglev_train() -> void:
	var f := _line(12)
	var w: SimWorld = f[0]
	_ok(w, _lay(f[3]), "lay")
	_run(w, 600, func(): return not bool(w.sys_state.rail13.tracks[f[3]].laying))
	var t := _mag_train(w, f[1])
	check_eq(Trips13.find_route(w, int(t.at), int(f[2].id), "maglev"), [f[3]], "it stands there idle and has a way")
	check(Trains13.pick(w, 0, int(f[1].id), int(f[2].id), func(_t): return true).is_empty(), "and is still not the railway's to send")


func test_a_waiting_rail_train_is_not_sent_to_mend_a_maglev_track() -> void:
	var f := _line(12)
	var w: SimWorld = f[0]
	_ok(w, _lay(f[3]), "lay")
	_run(w, 600, func(): return not bool(w.sys_state.rail13.tracks[f[3]].laying))
	Rail13.cut_track(w, f[3], [4], "test")
	_station(w, f[1])
	_station(w, f[2])
	var t := _train(w, f[1], FREIGHT)
	check(not Trains13._missing_words(w, t, int(f[2].id)).contains("is cut"), "its words speak of rail only (%s)" % Trains13._missing_words(w, t, int(f[2].id)))


func test_the_throat_is_fixed_when_the_track_is_laid() -> void:
	var f := _line(12)
	var w: SimWorld = f[0]
	_ok(w, _lay(f[3]), "lay")
	var track: Dictionary = w.sys_state.rail13.tracks[f[3]]
	var side: Array = track.side.duplicate()
	f[1].cell = Vector2i(200 - int(f[1].cell.x), int(f[1].cell.y))
	_run(w, 40)
	Rail13.cut_track(w, f[3], [0], "test")
	Rail13._lay(w, f[3], int(f[1].id), "maglev")
	check_eq(track.side, side, "never worked out anew")
	check_eq([Maglev13.throat(track, int(track.a)), Maglev13.throat(track, int(track.b)), Maglev13.throat(track, -5)], [side[0], side[1], ""], "throat()")


func test_top_speed_and_share() -> void:
	var v := 240
	for i in 100:
		v = MagPlan13.next_speed(v, 300000, false, C9.SPEED)
	check_eq(v, 960, "four times rail")
	var rail := func(tiles): return tiles * 1000.0 / int(C4.kind("rail").speed)
	check(rail.call(300) >= 3.0 * MagPlan13.trip_ticks(300000, C9.SPEED), "300 tiles: at least three times as fast (%d against %.0f)" % [MagPlan13.trip_ticks(300000, C9.SPEED), rail.call(300)])
	check(rail.call(10) <= 1.5 * MagPlan13.trip_ticks(10000, C9.SPEED), "10 tiles: at most one and a half times (%d against %.0f)" % [MagPlan13.trip_ticks(10000, C9.SPEED), rail.call(10)])


# ---------------------------------------------------------------- losing it
func test_a_shut_terminal_carries_no_line() -> void:
	var f := _line(12)
	var w: SimWorld = f[0]
	_ok(w, _lay(f[3]), "lay")
	_run(w, 600, func(): return not bool(w.sys_state.rail13.tracks[f[3]].laying))
	var T := Maglev13.terminal(w, int(f[2].id))
	var floor := Maglev13.floor_of(w, T)
	var line := func(): return Trips13.find_route(w, int(f[1].id), int(f[2].id), "maglev").size()
	check_eq([line.call(), Maglev13.shut(w, T)], [1, ""], "open")
	T.held_by = 1
	check(line.call() == 0 and Maglev13.shut(w, T).begins_with("Raiders are on B4"), "raiders (%s)" % Maglev13.shut(w, T))
	T.held_by = -1
	floor.repair_ticks = 9
	check(line.call() == 0 and Maglev13.shut(w, T).begins_with("Crews are repairing B4"), "damaged")
	floor.repair_ticks = 0
	floor.room.off13 = true
	check(line.call() == 0 and Maglev13.shut(w, T).ends_with("is switched off."), "off (%s)" % Maglev13.shut(w, T))
	floor.room.erase("off13")
	f[2].owner = 1
	check(line.call() == 0 and Maglev13.shut(w, T).ends_with("is in enemy hands."), "captured: it does nothing")
	f[2].owner = 0
	check_eq(line.call(), 1, "open again")


func test_the_hall_is_counted_once_and_lost_once() -> void:
	for how in ["floor", "bunker"]:
		var w := _mag()
		var e: Dictionary = _bunkers(w, 2)[0]
		var T := _terminal(w, e)
		var tank := _park(w, e, "ifv", 0)
		e.understrike_floors[0].vehicles.erase(tank)
		tank.erase("ufp")
		tank.erase("ufloor")
		tank.erase("uorder")
		T.actors[7] = {"id": 7, "kind": "vehicle", "unit": tank, "at_bay": "A1:0", "way": [], "i": 0, "goal": "", "wait": "", "since": w.tick}   # as MagTrains13 lets one off
		var pop := {0: 0}
		Network13.add_transit_population(w, pop)
		check_eq(int(pop[0]), int(Content.unit("ifv").pop), "it counts for its side")
		_run(w, 5)
		_books_ok()
		check(Network13.Rail13.riders(w).any(func(r): return int(r.unit.id) == int(tank.id)), "a rider")
		var floor := Maglev13.floor_of(w, T)
		check(w.preview_command({"type": "network13_clear_module", "issuer": 0, "building_id": int(e.id), "floor_id": int(floor.id)}).begins_with("Empty the maglev terminal first"), "not cleared over its head")
		var evs: Array = []
		if how == "floor":
			floor.erase("room")
			evs = _run(w, 21)
			check(not w.sys_state.network13.bunkers[int(e.id)].shafts.any(func(s): return s.name == FT.SHAFTS.heavy_lift.name), "its shafts are free")
			check_eq(w.preview_command(_order("maglev13_build", e, {"floor_id": int(floor.id)})), "", "built anew in its place")
		else:
			w.destroy(int(e.id), "test", 1)
			evs = w.events.duplicate()   # the next tick clears them
			evs.append_array(_run(w, 21))
		check(Maglev13.terminal(w, int(e.id)).is_empty(), "%s: the terminal is gone" % how)
		check(not w.entities.has(int(tank.id)) and Maglev13.riders(w).is_empty(), "%s: the vehicle died with it" % how)
		check_eq(evs.filter(func(ev): return ev.type == "EntityDestroyed" and int(ev.id) == int(tank.id)).size(), 1, "%s: the vehicle's loss is told and counted once" % how)
		if how == "floor":
			check_eq(_count(evs, "Mag13Lost"), 1, "told once")
		_books_ok()


func test_lost_while_it_is_built() -> void:
	var w := _mag()
	var e: Dictionary = _bunkers(w, 1)[0]
	var floor := _deep(w, e)
	_ok(w, _order("maglev13_build", e, {"floor_id": int(floor.id)}), "build")
	floor.erase("room")
	_run(w, 21)
	check(not w.sys_state.network13.bunkers[int(e.id)].shafts.any(func(s): return s.name == FT.SHAFTS.terminal_lift.name), "its shafts are free again")
	check_eq(w.preview_command(_order("maglev13_build", e, {"floor_id": int(floor.id)})), "", "it may be built again")


## What S2 builds on: a record of kind "maglev" among rail's trains, with one vehicle aboard. Nothing of the railway takes it for its own.
func _mag_train(w: SimWorld, e: Dictionary, unit := {}) -> Dictionary:
	var id := w._new_id()
	var cars: Array = ["mag_nose", "mag_supply", "mag_vehicle"].map(func(t): return Maglev13.new_car(t))
	if not unit.is_empty():
		cars[2].units.append(unit)
	w.sys_state.rail13.trains[id] = {"id": id, "owner": 0, "name": "Maglev 1", "kind": "maglev", "cars": cars, "hp": 1900, "max_hp": 1900, "home": int(e.id), "at": int(e.id), "berth": "A1",
		"state": "idle", "leg": "", "route": [], "i": 0, "lk": -1, "pos": 0, "dir": 1, "back": false, "from_visit": -1, "book": -1, "job": {}, "ticks": 0, "hold": false, "reason": "",
		"mag": {"berth": "A1", "v": 0, "block": "", "reserve": {}, "prio": 0}}
	Maglev13.terminal(w, int(e.id)).berths.A1 = id
	return w.sys_state.rail13.trains[id]


func test_the_railway_leaves_a_maglev_train_alone() -> void:
	for how in ["hit", "terminal", "forgotten berth"]:
		var f := _line(12)
		var w: SimWorld = f[0]
		var tank := _park(w, f[1], "ifv", 0)
		f[1].understrike_floors[0].vehicles.erase(tank)
		for key in ["ufp", "ufloor", "uorder"]:
			tank.erase(key)
		var t := _mag_train(w, f[1], tank)
		_station(w, f[1])
		_station(w, f[2])
		_track(w, f[3])
		_fill(w, f[1], "ore", 200)
		_run(w, 45)
		check_eq([t.state, int(t.at), String(t.berth)], ["idle", int(f[1].id), "A1"], "it stands where it stood")
		check(Trains13.pick(w, 0, int(f[1].id), int(f[2].id), func(_t): return true).is_empty(), "no freight or vehicle of the railway's")
		check_eq([Trains13.vehicles_of(t).size(), Rail13.riders(w).size()], [1, 1], "its vehicle is counted once")
		check_eq(Rail13.page(w, 0).trains, [], "not on the Rail page")
		check_eq(SimWorld.Network13.Attacks13._trains_at(w, int(f[1].id), false), [], "raiders at the station do not find it there")
		check_eq(w.preview_command({"type": "rail13_order", "issuer": 0, "train_id": int(t.id), "order": "scrap"}),
			Maglev13.MagTrains13.order_error(w, {"type": "rail13_order", "issuer": 0, "train_id": int(t.id), "order": "scrap"}), "its orders are the maglev's")
		check_eq(w.preview_command({"type": "network13_clear_module", "issuer": 0, "building_id": int(f[1].id), "floor_id": int(Maglev13.terminal(w, int(f[1].id)).floor_id)}),
			"A train stands in the maglev terminal or is on its way to it.", "its terminal is not cleared")
		check_eq(int(Trains13.pose(w, t).v), 0, "pose() gives its speed")
		if how == "hit":
			check(Trains13.damage(w, int(t.id), 5000, 1), "destroyed")
			check_eq(int(Maglev13.terminal(w, int(f[1].id)).berths.A1), -1, "its berth is free")
		elif how == "terminal":
			Maglev13.lose_terminal(w, int(f[1].id), 1, "test")
			Maglev13.terminal_floor(f[1]).erase("room")
		else:
			w.sys_state.rail13.trains.erase(int(t.id))
			check(Maglev13.check(w).any(func(x): return x.contains("which is gone")), "check() names a berth kept for nobody")
			continue
		check(not w.sys_state.rail13.trains.has(int(t.id)) and not w.entities.has(int(tank.id)), "%s: train and vehicle are gone" % how)
		_run(w, 25)
		_books_ok()


# ---------------------------------------------------------------- wrong orders
func test_broken_shapes_are_refused_before_anything_reads_them() -> void:
	var f := _line()
	var w: SimWorld = f[0]
	var junk := [null, "x", true, 3, {}, [], [1], Vector2i(1, 1), {"a": 1}]
	for cmd in _every_order(f[1], f[3]):
		var shape: Dictionary = (Maglev13.SHAPES[cmd.type][0] as Dictionary).merged(Maglev13.SHAPES[cmd.type][1])
		for field in shape:
			for value in junk:
				var good: bool = Maglev13._shape_ok(value, shape[field])
				var bad: Dictionary = cmd.merged({field: value}, true)
				if field == "building_id":   # SimWorld's own check reads that one before any system is asked: here the system's
					check_eq(Maglev13.validate_command(w, bad) == NOT_VALID, not good, "%s.building_id = %s" % [cmd.type, str(value)])
				elif not good:
					check_eq(w.preview_command(bad), NOT_VALID, "%s.%s = %s" % [cmd.type, field, str(value)])
				else:
					w.preview_command(bad)
		for field in Maglev13.SHAPES[cmd.type][0]:
			var short: Dictionary = cmd.duplicate()
			short.erase(field)
			check_eq(w.preview_command(short), NOT_VALID, "%s without %s" % [cmd.type, field])
	check_eq(w.preview_command(_lay(f[3], "tram")), OLD_KIND, "no such kind of track")
	check_eq(w.preview_command({"type": "rail13_lay", "issuer": 0, "link_id": f[3], "kind": 4}), NOT_VALID, "a kind that is no word")


func test_orders_to_a_bunker_without_a_terminal() -> void:
	var f := _line()
	var bare: Dictionary = _bunkers(f[0], 3)[2]
	for cmd in _every_order(f[1], f[3]).slice(2):
		if not cmd.type in ["maglev13_layout", "maglev13_order"]:
			check_eq(f[0].preview_command(cmd.merged({"building_id": int(bare.id)}, true)), "Build the maglev terminal first.", cmd.type + " without a terminal")


func test_another_side_neither_lays_nor_takes_up() -> void:
	var f := _line()
	var w: SimWorld = f[0]
	_track(w, f[3])
	for cmd in _every_order(f[1], f[3]) + [_lay(f[3])]:
		var theirs: Dictionary = cmd.merged({"issuer": 1}, true)
		w.factions[1].faction_def = "human_b"
		check_eq(Maglev13.validate_command(w, theirs) if cmd.type != "rail13_lay" else w.preview_command(theirs), "Only Modern Human bunkers can do this.", cmd.type + " by Human B")
		check(w.preview_command(theirs) in ["Only Modern Human bunkers can do this.", "Not your building."], cmd.type + " by Human B, as an order")
	w.factions[1].faction_def = "human_a"
	w.factions[1].stage = 10
	for cmd in _every_order(f[1], f[3]):
		var theirs: Dictionary = cmd.merged({"issuer": 1}, true)
		check_eq(Maglev13.validate_command(w, theirs), "Select a bunker entrance you control.", cmd.type + " at our bunker")
		check(w.preview_command(theirs) != "", cmd.type + " at our bunker, as an order")
	var hq: Dictionary = w.buildings_of(1, "hq")[0]
	var own := {}
	for ring in range(4, 30, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if own.is_empty() and Construction.placement_error(w, 1, Understrike.ENTRANCE, cell).is_empty():
				own = _bunker(w, cell, 1)
	if not check(not own.is_empty(), "side 1 has a bunker"):
		return
	w.step()
	var secret := w.preview_command(_up(999999).merged({"issuer": 1}, true))
	check_eq(w.preview_command(_up(f[3]).merged({"issuer": 1}, true)), secret, "a maglev it has not found: the same words as for no link at all (DEF-04)")
	check_eq(w.preview_command(_lay(f[3]).merged({"issuer": 1}, true)), w.preview_command(_lay(999999).merged({"issuer": 1}, true)), "to lay in it too")
	SimWorld.Network13.Raids13._mark_seen(w, 1, f[3])
	var found := w.preview_command(_up(f[3]).merged({"issuer": 1}, true))
	check_eq(found, SimWorld.Network13.Links13.NOT_BORED_BY_YOU, "found: the same words as every other order at another side's link")
	check(secret != "" and found != "" and w.sys_state.rail13.tracks.has(f[3]), "refused: %s / %s" % [secret, found])
	check(not found.contains("train") and not found.contains("Bunker"), "it learns nothing of the line: %s" % found)
	w.sys_state.network13.links[f[3]].owner = 0
	check_eq(w.preview_command(_lay(f[3]).merged({"issuer": 1}, true)), SimWorld.Network13.Links13.NOT_BORED_BY_YOU, "nor does it lay in it")


func test_a_main_battle_tank_is_told_why() -> void:
	var name := String(Content.unit("mbt").name)
	check_eq(C9.car_error("mbt", Content13.CARRY_MEASURED, name), "That vehicle is too wide for a car: send it by road. The %s is 4.0 m wide, a car takes 3.7 m." % name, "4.0 m against 3.7 m")
	check_eq(C9.car_error("ifv", Content13.CARRY_MEASURED, "IFV"), "", "an IFV fits")
	check(C9.car_error("a_ew_truck", Content13.CARRY_MEASURED, "truck").begins_with(C9.TOO_HIGH), "6.94 m high")
	check(C9.car_error("nothing", Content13.CARRY_MEASURED, "thing").contains("by road"), "never measured")
	check(String(C9.TERMINAL_FLOOR["function"]).contains("main battle tank (4.0 m) goes by road"), "the floor's own words say it before the money is spent")
	for def in Content13.CARRY_MEASURED:   # the same rule as the pure plan
		var takes := MagPlan13.carrier_takes([C9.millimetres(Content13.CARRY_MEASURED[def])], C9.CARRIER)
		check_eq(takes > 0, C9.car_error(def, Content13.CARRY_MEASURED, def) == "", def)


# ---------------------------------------------------------------- saves and fuzz
func test_saved_in_every_state_it_goes_on_like_the_match_that_was_not_loaded() -> void:
	var w := _mag({"civil13": true, "grid13": true, "far13": true, "airwing13": true})
	var bs := _bunkers(w, 2)
	_terminal(w, bs[1])
	var floor := _deep(w, bs[0])
	var saves: Array = []
	var trace := {}
	var note := func(label): saves.append([label, w.tick, var_to_bytes(w.to_dict())])
	var go := func(n):
		for i in n:
			w.step()
			trace[w.tick] = w.state_hash()
	_ok(w, _order("maglev13_build", bs[0], {"floor_id": int(floor.id)}), "build")
	note.call("being built")
	go.call(60)
	floor.room.remaining_ticks = 5
	note.call("just before it opens")
	go.call(60)
	check(not Maglev13.terminal(w, int(bs[0].id)).is_empty(), "open")
	var lid := _link(w, bs[0], bs[1], 6, false)
	w.sys_state.network13.links[lid].lined = true
	_ok(w, _lay(lid), "lay")
	note.call("the first tile")
	go.call(60)
	note.call("half laid")
	go.call(60)
	go.call(150)
	check_eq(int(w.sys_state.rail13.tracks[lid].done), 6, "laid")
	Rail13.cut_track(w, lid, [2, 4], "test")
	note.call("cut")
	go.call(60)
	_ok(w, _lay(lid), "relay")
	note.call("relaid")
	go.call(60)
	_ok(w, _up(lid), "take up")
	note.call("taken up")
	go.call(60)
	Maglev13.floor_of(w, Maglev13.terminal(w, int(bs[0].id))).erase("room")
	note.call("floor lost")
	go.call(60)
	for s in saves:
		var twin := SimWorld.from_dict(bytes_to_var(s[2]))
		for i in 60:
			twin.step()
			if twin.state_hash() != trace[twin.tick]:
				check(false, "%s: another match %d ticks on" % [s[0], i + 1])
				break
		check_eq(twin.tick, int(s[1]) + 60, "%s: ran on" % s[0])
		check_eq(Network13.count_check(twin), [], "%s: counted once" % s[0])
		check_eq(Stock13.check(twin), [], "%s: the books balance" % s[0])


func test_fuzz_orders_and_losses_with_the_books_after_every_tick() -> void:
	for seed_no in [3, 11, 29]:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_no
		var w := _mag({"civil13": true, "grid13": true, "airwing13": true})
		var bs := _bunkers(w, 3)
		var lids := [_link(w, bs[0], bs[1], 5, false), _link(w, bs[1], bs[2], 7, false)]
		for lid in lids:
			w.sys_state.network13.links[lid].lined = true
		for e in bs:
			_deep(w, e)
		_station(w, bs[0])
		_station(w, bs[1])
		_fill(w, bs[0], "ore", 200)
		_train(w, bs[0], FREIGHT)
		var taken := {}
		for i in 260:
			var e: Dictionary = bs[rng.randi() % 3]
			var lid: int = lids[rng.randi() % 2]
			var cmds: Array = _every_order(e, lid) + [_lay(lid), _lay(lid), _lay(lid, "rail"), _up(lid), _order("maglev13_build", e, {"floor_id": int(e.understrike_floors[-1].id)}),
				_cmd("network13_ship", bs[0], {"key": "ore", "pallets": 2, "to_bunker": int(bs[1].id), "by": ["maglev", "", "rail"][rng.randi() % 3]}),
				_order("network13_clear_module", e, {"floor_id": int(e.understrike_floors[-1].id)})]
			var cmd: Dictionary = cmds[rng.randi() % cmds.size()]
			cmd.issuer = 0 if rng.randi() % 8 > 0 else 1
			var said := w.preview_command(cmd)
			var got := rejected_reason(do_cmd(w, int(cmd.issuer), cmd))
			if said == "" and got == "":
				taken[cmd.type] = int(taken.get(cmd.type, 0)) + 1
			_check_books(w)
			if rng.randi() % 6 == 0:
				for floor in e.understrike_floors:
					if floor.get("room", {}).get("type", "") == C9.TERMINAL and not floor.room.has("full13"):
						floor.room.remaining_ticks = 0
			if rng.randi() % 9 == 0:
				Rail13.cut_track(w, lid, [rng.randi() % 7], "fuzz")
			if rng.randi() % 40 == 0 and not Maglev13.terminal_floor(e).is_empty():
				Maglev13.terminal_floor(e).erase("room")
			_run(w, rng.randi() % 30)
			if first_error != "":
				break
		_books_ok()
		check(taken.has("maglev13_build") and taken.has("rail13_lay") and taken.has("maglev13_take_up"), "seed %d: orders were taken (%s)" % [seed_no, str(taken)])
