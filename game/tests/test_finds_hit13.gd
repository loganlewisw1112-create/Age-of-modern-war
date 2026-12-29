extends "res://tests/test_base.gd"
## G13 slice 6 DISC-01 / DISC-02: digging, boring and building into a find, the player's decision, opening its chamber, filling it, and saves
## in the middle of each. Helpers and the rest of the finds: test_finds13.gd.

const S = preload("res://tests/test_finds13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")


# ---------------------------------------------------------------- helpers
## {w, b, floor, find}: a floor without faults and a find of this kind behind it.
func _site(kind: String, extra := {}) -> Dictionary:
	var s := S.scene(extra)
	s.floor = S.sound_floor(s.w, s.b)
	s.find = S.put(s.w, s.b, s.floor, kind)
	return s


## A corridor straight north from the hall wall in column x, `n` tiles long.
func _corridor(s: Dictionary, x: int, n: int) -> Dictionary:
	var cells: Array = range(1, n + 1).map(func(y): return Vector2i(x, -y))
	return S.cmd(s.b, "understrike_plan", {"floor_id": int(s.floor.id), "kind": "corridor", "cells": cells, "from_hall": true})


func _of(s: Dictionary, type: String, fields := {}) -> Dictionary:
	return S.cmd(s.b, type, {"find_id": int(s.find.id)}.merged(fields, true))


func _withdraw(s: Dictionary, work_id: int) -> Dictionary:
	return S.cmd(s.b, "understrike_work_decision", {"floor_id": int(s.floor.id), "work_id": work_id, "choice": "withdraw"})


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


## Steps until `pred` holds, at most `limit` ticks; the events on the way.
func _until(w: SimWorld, pred: Callable, limit: int) -> Array:
	var evs: Array = []
	for i in limit:
		if pred.call():
			return evs
		w.step()
		evs.append_array(w.events)
	check(pred.call(), "it happened within %d ticks" % limit)
	return evs


# ---------------------------------------------------------------- digging through
func test_a_corridor_through_a_natural_find_reveals_it_and_goes_on() -> void:
	var s := _site("ore_body")
	var w: SimWorld = s.w
	do_cmd(w, 0, _corridor(s, 5, 6))
	var work: Dictionary = s.floor.works[-1]
	var evs := w.events.duplicate()
	evs.append_array(_until(w, func(): return String(work.state) == "done", 400))
	var told := S.of_type(evs, "Find13Struck")
	check_eq(told.size(), 1, "one report for five tiles")
	if told.size() == 1:
		check_eq([told[0].by, told[0].find_id, told[0].owners], ["work", int(s.find.id), [0]], "who, what, for whom")
	check(S.of_type(evs, "Find13Asks").is_empty() and s.find.ask.is_empty(), "nobody is asked")
	check_eq([int(s.find.cut), int(s.find.left), String(s.find.state)], [5, 1200, "closed"], "five of 35 shares are lost, the sixth tile lies behind it")
	check_eq(int(Finds13.page(w, 0, int(s.b.id))[0].percent_left), 85, "the page says so")


func test_a_corridor_beside_a_find_does_not_touch_it() -> void:
	var s := _site("plates")
	do_cmd(s.w, 0, _corridor(s, 9, 5))
	var work: Dictionary = s.floor.works[-1]
	var evs := _until(s.w, func(): return String(work.state) == "done", 400)
	check(S.of_type(evs, "Find13Struck").is_empty() and s.find.known.is_empty() and int(s.find.cut) == 0, "x 9 is outside the chamber")


func test_a_rare_find_stops_the_crew_until_the_player_decides() -> void:
	var s := _site("cut_stone")
	var w: SimWorld = s.w
	var before := S.money(w)
	do_cmd(w, 0, _corridor(s, 5, 6))
	var first: Dictionary = s.floor.works[-1]
	var evs := w.events.duplicate()
	evs.append_array(S.run(w, 150))
	check_eq([S.of_type(evs, "Find13Struck").size(), S.of_type(evs, "Find13Asks").size()], [1, 1], "told once and asked once")
	check_eq([String(first.state), int(first.done), first.has("cell_ticks")], ["digging", 0, false], "the first tile was not started")
	check(bool(Finds13.page(w, 0, int(s.b.id))[0].asks), "the page asks")
	check_eq(Finds13.page(w, 0, int(s.b.id))[0].orders.find13_decide, "", "and takes an answer")
	do_cmd(w, 0, _corridor(s, 7, 3))
	var second: Dictionary = s.floor.works[-1]
	evs = S.run(w, 60)
	check(S.of_type(evs, "Find13Asks").is_empty() and int(second.done) == 0, "a second work waits for the same answer")
	_say(w, _of(s, "find13_decide"), "There is nothing to decide here.", "an answer needs a yes or no")
	do_cmd(w, 0, _of(s, "find13_decide", {"dig": false}))
	check(not s.floor.works.any(func(k): return int(k.id) == int(first.id)), "no: the first work is withdrawn")
	evs = w.events.duplicate()
	evs.append_array(S.run(w, 30))
	check_eq(S.of_type(evs, "Find13Asks").size(), 1, "the second work asks for itself")
	check_eq(int(s.find.cut), 0, "nothing is lost")
	do_cmd(w, 0, _of(s, "find13_decide", {"dig": false}))
	var after := S.money(w)
	check_eq([after.ore, after.timber], [before.ore, before.timber], "every undug tile was paid back, no more")
	_say(w, _of(s, "find13_decide", {"dig": true}), "There is nothing to decide here.", "nothing is left to decide")
	do_cmd(w, 0, _corridor(s, 5, 6))
	S.run(w, 5)
	do_cmd(w, 0, _of(s, "find13_decide", {"dig": true}))
	evs = _until(w, func(): return String(s.floor.works[-1].state) == "done", 400)
	check(S.of_type(evs, "Find13Asks").is_empty(), "one yes is enough for the whole find")
	check_eq([int(s.find.cut), int(s.find.left)], [5, 5], "and the share is lost")


func test_a_fault_inside_a_find_costs_its_share_once() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	var at := Vector2i(99, 99)
	for i in 15:
		s.floor = s.b.understrike_floors[i] if i < s.b.understrike_floors.size() else S.add_floor(w, s.b)
		for x in range(2, 9):
			for y in range(1, 6):
				if at.x == 99 and Works.cell_rock(w, s.b, s.floor, Vector2i(x, -y)) == "fault":
					at = Vector2i(x, -y)
		if at.x != 99:
			break
	if not check(at.x != 99, "a fault to dig through"):
		return
	s.find = S.put(w, s.b, s.floor, "ore_body")
	do_cmd(w, 0, _corridor(s, at.x, 5))
	var work: Dictionary = s.floor.works[-1]
	for i in 5:
		_until(w, func(): return String(work.state) in ["fault", "done"], 400)
		if String(work.state) == "done":
			break
		do_cmd(w, 0, S.cmd(s.b, "understrike_work_decision", {"floor_id": int(s.floor.id), "work_id": int(work.id), "choice": "approve"}))
	check_eq([String(work.state), int(s.find.cut), int(s.find.left)], ["done", 5, 1200], "five tiles, five shares")


func test_digging_everything_away_loses_the_find() -> void:
	var s := _site("quartz_vein")
	Finds13._cut(s.w, s.find, 34)
	check_eq([int(s.find.left), String(s.find.state)], [16, "closed"], "one share is left")
	Finds13._cut(s.w, s.find, 1)
	check_eq([int(s.find.left), String(s.find.state)], [0, "lost"], "then nothing")
	Finds13._know(s.w, 0, s.find)
	_say(s.w, _of(s, "find13_open"), "Nothing is left there.", "it cannot be opened")


func test_another_side_digs_on_without_a_word() -> void:
	var sides: Array = SimWorld.default_config().sides
	sides[1].faction = "human_b"
	var s := _site("cut_stone", {"sides": sides})
	var w: SimWorld = s.w
	do_cmd(w, 0, _corridor(s, 5, 6))
	S.run(w, 5)
	check(not s.find.ask.is_empty(), "the builder was asked")
	s.b.owner = 1
	Finds13._tidy(w)
	check(String(s.floor.works[-1].state) != "done" and s.find.ask.is_empty(), "the question was the old owner's: it is over at once, not when the work is done")
	w.events.clear()
	for i in 200:
		Works.tick_floor(w, s.b, s.floor, true)
	check_eq(int(s.floor.works[-1].done), 6, "the new owner's crews do not wait")
	check(w.events.filter(func(ev): return String(ev.type).begins_with("Find13")).is_empty() and not s.find.known.has(1), "it is told nothing")
	check_eq(int(s.find.left), 5, "what they dig away is gone")
	Finds13._tidy(w)
	check(s.find.ask.is_empty(), "the old question is over")


func test_a_floor_not_scanned_yet_is_rolled_before_the_first_tile() -> void:
	var s := S.scene()
	var floor := S.add_floor(s.w, s.b)
	var key := "f:%d" % int(floor.id)
	check(not s.w.sys_state.finds13.places.has(key), "the scan has not seen it")
	Finds13.hit(s.w, s.b, floor, {"id": 1}, Vector2i(5, -1))
	check(s.w.sys_state.finds13.places.has(key), "the first tile makes up for it")


# ---------------------------------------------------------------- opening
func test_opening_pays_digs_and_gives_a_chamber_a_vehicle_can_enter() -> void:
	for kind in ["quartz_vein", "ribs", "cavern"]:
		var s := _site(kind)
		var w: SimWorld = s.w
		_say(w, _of(s, "find13_open", {"yes": true}), "Nothing is known there.", "%s: unknown" % kind)
		Finds13._know(w, 0, s.find)
		_say(w, _of(s, "find13_open"), Finds13.CONFIRM if kind == "ribs" else "", "%s: a rare find is confirmed first" % kind)
		_say(w, _of(s, "find13_open", {"yes": false}), Finds13.CONFIRM if kind == "ribs" else "", "%s: a no is no yes" % kind)
		var price: Dictionary = C6.WINGS[C6.KINDS[kind].template].cost
		var before := S.money(w)
		do_cmd(w, 0, _of(s, "find13_open", {"yes": true}))
		var after := S.money(w)
		for k in ["credits", "ore", "timber"]:
			check(int(before[k]) - int(after[k]) == int(price[k]), "%s: %s paid (%d)" % [kind, k, int(before[k]) - int(after[k])])
		_say(w, _of(s, "find13_open", {"yes": true}), "Crews are already opening it.", "%s: twice" % kind)
		check_eq(String(Finds13.chamber(w, 0, int(s.floor.id)).art), "", "%s: no picture while they dig" % kind)
		var evs := _until(w, func(): return String(s.find.state) == "open", 1600)
		check_eq([S.of_type(evs, "Find13Opened").size(), S.of_type(evs, "Find13Struck").size(), S.of_type(evs, "Find13Asks").size()], [1, 0, 0],
			"%s: its own dig is no strike" % kind)
		check_eq([int(s.find.cut), int(s.find.left)], [0, int(s.find.amount)], "%s: and loses nothing" % kind)
		_say(w, _of(s, "find13_open", {"yes": true}), "It is already open.", "%s: open" % kind)
		check(Finds13.chamber(w, 0, int(s.floor.id)).art != "", "%s: now the picture" % kind)
		var goal := Vector2(s.find.at) + Vector2(C6.WINGS[C6.KINDS[kind].template].bay)
		var places := [[goal, true]]
		if kind != "cavern":
			goal = Vector2(s.find.at) + C6.work_point(kind)
			places = [[goal, true], [goal + Vector2(-1, 0), false], [goal + Vector2(1, 0), false]]   # the machine, and its men on both sides
		for row in places:
			var path: Array = Floor11.find_path(s.floor, Vector2(goal.x, 3.0), row[0], row[1])
			check(not path.is_empty() and (path.back() as Vector2).is_equal_approx(row[0]), "%s: %s gets to %s" % [kind, "a machine" if row[1] else "a man", str(row[0])])


func test_a_machine_fits_where_it_works() -> void:
	for kind in C6.KINDS:
		var at := C6.work_point(kind)
		check_eq(at == Vector2.INF, int(C6.KINDS[kind].amount) == 0, "%s: a place to work where there is something to mine" % kind)
		if at == Vector2.INF:
			continue
		var splitter: bool = C6.KINDS[kind].material != "exotics"
		var hull := Vector2(2.2, 8.0) / 4.0 if splitter else Vector2(2.6, 9.5) / 4.0   # metres in tiles of 4 m (contract section 7), facing north
		check(Rect2(Vector2.ZERO, Vector2(C6.size_of(kind))).encloses(Rect2(at - hull * 0.5, hull)), "%s: the hull stands inside the chamber" % kind)
		check(not splitter or at.y - hull.y * 0.5 <= 0.5, "%s: the drill reaches the band at the back" % kind)


func test_open_refusals_in_order() -> void:
	var s := _site("plates")
	var w: SimWorld = s.w
	Finds13._know(w, 0, s.find)
	var yes := _of(s, "find13_open", {"yes": true})
	var have := S.money(w)
	w.factions[0].stock.timber = 0
	_say(w, yes, "Need 100 more timber.", "cost")
	w.sys_state.power13[int(s.b.id)].on = false
	_say(w, yes, "Restore bunker power before digging.", "power before cost")
	s.floor.raid = {"owner": 1, "strength": 3, "pressure": 0}
	_say(w, yes, "Secure this sector first.", "raid before power")
	w.cfg.live_mode = true
	_say(w, yes, "Excavation is unavailable in Live mode.", "Live mode before raid")
	_say(w, _of(s, "find13_open"), Finds13.CONFIRM, "the confirm before that")
	w.cfg.erase("live_mode")
	s.floor.erase("raid")
	w.sys_state.power13[int(s.b.id)].on = true
	w.factions[0].stock.timber = have.timber
	do_cmd(w, 0, _corridor(s, 9, 1))
	_say(w, yes, "", "a tile beside it is no hindrance")
	s.floor.works.append({"id": 77, "kind": "corridor", "template": "", "origin": Vector2i.ZERO, "size": Vector2i.ZERO, "cells": [Vector2i(5, -1)],
		"doors": [Vector2i(5, -1)], "done": 1, "state": "done", "shored": []})
	_say(w, _of(s, "find13_open"), "Something stands where the chamber goes: fill it in first.", "a tile inside it is, before the confirm")
	s.floor.works.pop_back()
	s.floor.room = {"id": 1, "type": "workshop", "remaining_ticks": 0, "up13": {"type": "workshop", "phase": "dig"}}
	_say(w, yes, "The back rooms of this floor stand where the chamber goes.", "a full floor being built")


func test_giving_up_a_chamber_never_makes_money() -> void:
	for template in C6.FIND_WINGS:
		var def: Dictionary = C6.WINGS[template]
		var tiles: int = def.size.x * def.size.y
		for k in Works.CELL_COST:
			check(int(def.cost[k]) >= tiles * int(Works.CELL_COST[k]), "%s: %d %s covers the refund of %d tiles" % [template, int(def.cost[k]), k, tiles])
	for kind in ["ore_body", "cavern"]:
		var s := _site(kind)
		var w: SimWorld = s.w
		Finds13._know(w, 0, s.find)
		var before := S.money(w)
		do_cmd(w, 0, _of(s, "find13_open"))
		do_cmd(w, 0, _withdraw(s, int(s.find.work_id)))
		var after := S.money(w)
		check(before.keys().all(func(k): return int(after[k]) < int(before[k])), "%s: %s, then %s" % [kind, str(before), str(after)])
		check_eq([String(s.find.state), int(s.find.work_id)], ["closed", -1], "%s: closed rock again" % kind)
		do_cmd(w, 0, _of(s, "find13_open"))
		var work_id := int(s.find.work_id)
		_until(w, func(): return int(Works.find_work(s.floor, work_id).done) >= 4, 300)
		do_cmd(w, 0, _withdraw(s, work_id))
		check_eq([String(s.find.state), int(s.find.work_id), int(s.find.left)], ["closed", -1, int(s.find.amount)], "%s: given up half dug" % kind)
		_say(w, _of(s, "find13_open"), "Something stands where the chamber goes: fill it in first.", "%s: the stump blocks it" % kind)
		do_cmd(w, 0, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": work_id}))
		check_eq(String(s.find.state), "closed", "%s: filling the stump does not fill the find" % kind)
		_say(w, _of(s, "find13_open"), "", "%s: then it can be tried again" % kind)


func test_a_confirmed_opening_counts_as_the_answer() -> void:
	var s := _site("cut_stone")
	var w: SimWorld = s.w
	Finds13._know(w, 0, s.find)
	do_cmd(w, 0, _of(s, "find13_open", {"yes": true}))
	do_cmd(w, 0, _withdraw(s, int(s.find.work_id)))
	do_cmd(w, 0, _corridor(s, 5, 6))
	var evs := _until(w, func(): return String(s.floor.works[-1].state) == "done", 400)
	check(S.of_type(evs, "Find13Asks").is_empty() and int(s.find.cut) == 5, "the player has said yes to cutting into it")


## The sim's own ledger checks (Stock13.check: nothing located that the ledger does not hold; Network13.count_check) after every step that
## moves goods, with the timber of the price lying in this bunker and nowhere else.
func test_the_books_hold_through_opening_giving_up_filling_and_an_upgrade() -> void:
	var s := _site("plates")
	var w: SimWorld = s.w
	var store: Dictionary = s.b.understrike_floors.filter(func(f): return f != s.floor)[0]
	store.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	w.factions[0].stock.timber = 100
	check_eq([Stock13.put(w, s.b, "timber", 100), Stock13.put(w, s.b, "ore", 50)], [100, 50], "stored in the bunker")
	var books := func(what: String) -> void:
		check_eq(Stock13.check(w) + Network13.count_check(w), [] as Array[String], what)
	books.call("before")
	Finds13._know(w, 0, s.find)
	do_cmd(w, 0, S.cmd(s.b, "find13_survey", {"floor_id": int(store.id)}))
	books.call("survey")
	var had := S.money(w)
	Network13.apply_command(w, _of(s, "find13_open", {"yes": true}))   # paid in this very call: no tick has put the books right yet
	check_eq([Stock13.stock_of(w, s.b, "timber"), Stock13.stock_of(w, s.b, "ore")], [0, 0], "the bunker's own goods pay first")
	check_eq([int(had.credits) - int(w.factions[0].credits), int(had.ore) - int(w.factions[0].stock.ore), int(w.factions[0].stock.timber)], [400, 80, 0], "and are paid once")
	books.call("open")
	_say(w, _of(s, "find13_open", {"yes": true}), "Crews are already opening it.", "the same order again")
	do_cmd(w, 0, _withdraw(s, int(s.find.work_id)))
	books.call("given up")
	w.factions[0].stock.timber = 500
	do_cmd(w, 0, _of(s, "find13_open", {"yes": true}))
	_until(w, func(): return String(s.find.state) == "open", 1600)
	books.call("opened")
	do_cmd(w, 0, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": int(s.find.work_id)}))
	books.call("filled")
	var next := S.sound_floor(w, s.b) if s.floor != S.sound_floor(w, s.b) else S.add_floor(w, s.b)
	s.floor = next
	s.find = S.put(w, s.b, next, "plates")
	do_cmd(w, 0, _upgrade(s, "workshop"))
	next.room.up13.ticks = 2
	S.run(w, 5)
	do_cmd(w, 0, _of(s, "find13_decide", {"dig": false}))
	check(not next.room.has("up13"), "the upgrade was withdrawn")
	books.call("upgrade withdrawn")


func test_a_plain_dig_order_opens_no_chamber() -> void:
	var s := _site("ore_body")
	for row in [["find_chamber", 2, -5], ["find_cavern", 4, -6]]:
		_say(s.w, S.cmd(s.b, "understrike_plan", {"floor_id": int(s.floor.id), "kind": "wing", "template": row[0], "x": row[1], "y": row[2]}), "Choose a wing.", row[0])
	var w := make_world({"network13": true, "civil13": true})
	var b := S.bunker(w, 0)
	_say(w, S.cmd(b, "understrike_plan", {"floor_id": int(b.understrike_floors[0].id), "kind": "wing", "template": "find_chamber", "x": 2, "y": -5}),
		"Choose a wing.", "nor in a match without finds")


func test_a_filled_chamber_is_gone_with_what_was_left() -> void:
	var s := _site("quartz_vein")
	var w: SimWorld = s.w
	Finds13._know(w, 0, s.find)
	do_cmd(w, 0, _of(s, "find13_open"))
	_until(w, func(): return String(s.find.state) == "open", 1600)
	var before := S.money(w)
	do_cmd(w, 0, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": int(s.find.work_id)}))
	check_eq(int(S.money(w).ore) - int(before.ore), 40, "half its ore comes back")
	check_eq([String(s.find.state), int(s.find.left), s.find.job], ["filled", 0, {}], "and the find is gone")
	_say(w, _of(s, "find13_open"), "Nothing is left there.", "for good")


# ---------------------------------------------------------------- full floors
func _upgrade(s: Dictionary, type: String) -> Dictionary:
	s.floor.room = {"id": s.w._new_id(), "type": type, "remaining_ticks": 0}
	return S.cmd(s.b, "network13_upgrade_floor", {"floor_id": int(s.floor.id)})


func test_a_full_floor_over_a_rare_find_waits_for_the_player() -> void:
	for dig in [true, false]:
		var s := _site("plates")
		var w: SimWorld = s.w
		var order := _upgrade(s, "workshop")
		_say(w, order, "", "the order says nothing about a find nobody knows of")
		U.park_practice_vehicle(w, s.b, s.floor, "ifv")
		var before := S.money(w)
		do_cmd(w, 0, order)
		var paid := {"credits": int(before.credits) - int(w.factions[0].credits), "ore": int(before.ore) - int(w.factions[0].stock.ore)}
		s.floor.room.up13.ticks = 2
		var evs := S.run(w, 60)
		check_eq([S.of_type(evs, "Find13Asks").size(), S.of_type(evs, "Find13Struck").size()], [1, 1], "asked once")
		check_eq([String(s.floor.room.up13.phase), String(s.floor.room.up13.reason)], ["dig", Finds13.HOLD], "the work holds and says why")
		check(s.floor.vehicles.size() == 1 and (s.floor.vehicles[0].get("uorder", {}) as Dictionary).is_empty(), "no vehicle is sent away before the answer")
		before = S.money(w)
		do_cmd(w, 0, _of(s, "find13_decide", {"dig": dig}))
		if dig:
			S.run(w, 2)
			check_eq([String(s.find.state), int(s.find.left)], ["lost", 0], "yes: the find is lost")
			check(s.floor.room.has("up13") and String(s.floor.room.up13.reason) != Finds13.HOLD, "and the upgrade goes on")
		else:
			check(not s.floor.room.has("up13") and String(s.floor.room.type) == "workshop" and String(s.find.state) == "closed", "no: the small room and the find stay")
			check_eq(int(S.money(w).ore) - int(before.ore), int(paid.ore) * 33 / 100, "the fit-out share comes back")
			check(int(w.factions[0].credits) - int(before.credits) < int(paid.credits), "and less than was paid")


func test_a_full_floor_takes_a_natural_find_and_spares_one_outside_its_rooms() -> void:
	for row in [["workshop", "lost", true], ["storage", "closed", false]]:
		var s := _site("ore_body")
		do_cmd(s.w, 0, _upgrade(s, row[0]))
		s.floor.room.up13.ticks = 2
		var evs := S.run(s.w, 10)
		check_eq(String(s.find.state), row[1], "%s: the find" % row[0])
		check_eq(S.of_type(evs, "Find13Struck").size(), 1 if row[2] else 0, "%s: told" % row[0])
		check_eq(String(s.floor.room.up13.phase), "fit", "%s: the work never stops" % row[0])


# ---------------------------------------------------------------- boring
func test_a_bore_finds_what_lies_on_its_way_from_either_end() -> void:
	for from_a in [true, false]:
		var s := S.scene({}, 1)
		var w: SimWorld = s.w
		var far := {}
		for ring in [10, 12, 14, 16, 18]:
			for cell in Construction.ring_cells(s.b.cell, 3, ring):
				if far.is_empty() and absi(cell.x - s.b.cell.x) + absi(cell.y - s.b.cell.y) >= 10 and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
					far = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
		if not check(not far.is_empty(), "a second bunker"):
			return
		var pa := Links13.build_portal_now(w, s.b, s.b.understrike_floors[0], 7)
		var pb := Links13.build_portal_now(w, far, far.understrike_floors[0], 7)
		var link := Links13._new_link(w, s.b if from_a else far, pa if from_a else pb, pb if from_a else pa)
		S.clear(w)
		var at := 3
		var find := Finds13.make(w, {"where": "link", "bunker": int(s.b.id), "floor_id": -1, "link_id": int(link.id)}, "quartz_vein", at)
		var near: Dictionary = s.b if from_a else far
		var unit := U.park_practice_vehicle(w, near, near.understrike_floors[0], "a_mb_leviathan")
		unit.ufp = Links13.eye(w, int(link.bore.from))
		link.bore.borer = int(unit.id)
		link.bore.owner = 0
		w.events.clear()
		for i in int(link.length):
			link.bore.ticks = 1
			Links13.tick(w)
			var tiles := i + 1
			var due := tiles >= (at if from_a else int(link.length) - at)
			check_eq(find.known.has(0), due, "from %s, tile %d of %d" % ["a" if from_a else "b", tiles, int(link.length)])
		var told := S.of_type(w.events, "Find13Struck")
		check(told.size() == 1 and String(told[0].by) == "bore" and int(told[0].link_id) == int(link.id), "told once: %s" % str(told))
		check_eq([String(link.state), String(find.state), int(find.left)], ["open", "open", 544], "the bore went through, one share is gone, the find lies open")
		check(find.ask.is_empty(), "a bore never waits")
		_say(w, S.cmd(near, "find13_open", {"find_id": int(find.id)}), "It is already open.", "there is no chamber to cut")
		check_eq(Finds13.page(w, 0, int(s.b.id)).size() + Finds13.page(w, 0, int(far.id)).size(), 2, "both bunkers show it")
		check_eq(Finds13.signs(w, 0)[0].cell, link.route[at], "its sign stands over it")
		w.sys_state.network13.links.erase(int(link.id))
		Finds13._tidy(w)
		check(w.sys_state.finds13.finds.is_empty(), "it goes with the link")


func test_a_sample_from_a_link_is_free_again_when_its_bunker_falls() -> void:
	var s := S.scene({}, 1)
	var w: SimWorld = s.w
	var far := {}
	for ring in [10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(s.b.cell, 3, ring):
			if far.is_empty() and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				far = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	var pa := Links13.build_portal_now(w, s.b, s.b.understrike_floors[0], 7)
	var pb := Links13.build_portal_now(w, far, far.understrike_floors[0], 7)
	var link := Links13._new_link(w, s.b, pa, pb)
	link.erase("bore")
	link.state = "open"
	S.clear(w)
	var find := Finds13.make(w, {"where": "link", "bunker": int(s.b.id), "floor_id": -1, "link_id": int(link.id)}, "quartz_vein", 4)
	Finds13._know(w, 0, find)
	do_cmd(w, 0, S.cmd(s.b, "find13_sample", {"find_id": int(find.id)}))
	check_eq(String(find.sample[0]), "taking", "a worker is on the way")
	w.destroy(int(s.b.id), "test", 1)
	check(w.sys_state.finds13.finds.has(int(find.id)), "the find stays with the link")
	check_eq([String(find.sample[0]), int(find.sample_left), int(find.bunker)], ["", 0, int(far.id)], "the other end works it from now on")
	_say(w, S.cmd(far, "find13_sample", {"find_id": int(find.id)}), "Secure this sector first.", "it can be ordered again once the link is safe: no sample counts as taken")


func test_an_open_link_can_be_surveyed() -> void:
	var s := S.scene({}, 1)
	var w: SimWorld = s.w
	var far := {}
	for ring in [10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(s.b.cell, 3, ring):
			if far.is_empty() and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				far = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	var pa := Links13.build_portal_now(w, s.b, s.b.understrike_floors[0], 7)
	var pb := Links13.build_portal_now(w, far, far.understrike_floors[0], 7)
	var link := Links13._new_link(w, s.b, pa, pb)
	S.clear(w)
	var order := S.cmd(s.b, "find13_survey", {"link_id": int(link.id)})
	_say(w, order, "Select an excavated floor or an open link.", "while it is bored")
	link.erase("bore")
	link.state = "open"
	var find := Finds13.make(w, {"where": "link", "bunker": int(s.b.id), "floor_id": -1, "link_id": int(link.id)}, "void", 4)
	_say(w, order, "", "open")
	var third := S.bunker(w, 0)
	if check(not third.is_empty(), "a third bunker"):
		Finds13.roll_all(w)
		_say(w, S.cmd(third, "find13_survey", {"link_id": int(link.id)}), "Select an excavated floor or an open link.", "from a bunker it does not reach")
	w.sys_state.network13.link_raids = {int(link.id): {"owner": 1, "cell": 4, "since": 0, "strength": 3}}
	_say(w, order, "Secure this sector first.", "raided")
	w.sys_state.network13.erase("link_raids")
	do_cmd(w, 0, order)
	var told := S.of_type(S.run(w, C6.SURVEY_TICKS), "Find13Surveyed")
	check(told.size() == 1 and int(told[0].find_id) == int(find.id) and int(told[0].link_id) == int(link.id), "found: %s" % str(told))
	check_eq(String(find.state), "open", "a tunnel already runs past it")


# ---------------------------------------------------------------- the end of a bunker
func test_a_destroyed_bunker_takes_its_finds_with_it() -> void:
	var s := _site("ore_body")
	var w: SimWorld = s.w
	Finds13._know(w, 0, s.find)
	do_cmd(w, 0, S.cmd(s.b, "find13_survey", {"floor_id": int(s.b.understrike_floors[-1].id)})) if s.b.understrike_floors[-1] != s.floor \
		else do_cmd(w, 0, S.cmd(s.b, "find13_survey", {"floor_id": int(s.b.understrike_floors[0].id)}))
	check_eq(w.sys_state.finds13.surveys.size(), 1, "a survey runs")
	w.destroy(int(s.b.id), "test", 1)
	var st: Dictionary = w.sys_state.finds13
	check([st.finds, st.places, st.surveys, st.surveyed].all(func(d): return d.is_empty()), "nothing of it is left: %s" % str(st))
	S.run(w, 25)
	check_eq(Finds13.signs(w, 0), [], "no sign either")


# ---------------------------------------------------------------- saves
func test_a_save_in_the_middle_of_anything_runs_on_the_same() -> void:
	var s := _site("ribs")
	var w: SimWorld = s.w
	while s.b.understrike_floors.size() < 6:
		S.add_floor(w, s.b)
	S.clear(w)
	var free: Array = s.b.understrike_floors.filter(func(f): return f != s.floor)
	s.find = S.put(w, s.b, s.floor, "ribs")
	do_cmd(w, 0, _corridor(s, 5, 6))
	S.put(w, s.b, free[0], "void")
	var sampled := S.put(w, s.b, free[1], "quartz_vein")
	var opened := S.put(w, s.b, free[2], "crystal_body")
	Finds13._know(w, 0, sampled)
	Finds13._know(w, 0, opened)
	free[2].faults = []
	for y in range(-5, 0):
		for x in range(2, 9):
			if Works.cell_rock(w, s.b, free[2], Vector2i(x, y)) == "fault":
				free[2].faults.append(Vector2i(x, y))
	do_cmd(w, 0, S.cmd(s.b, "find13_open", {"find_id": int(opened.id)}))
	S.run(w, 60)
	do_cmd(w, 0, S.cmd(s.b, "find13_survey", {"floor_id": int(free[0].id)}))
	do_cmd(w, 0, S.cmd(s.b, "find13_sample", {"find_id": int(sampled.id)}))
	S.run(w, 40)
	var st: Dictionary = w.sys_state.finds13
	check_eq([st.surveys.size(), String(sampled.sample[0]), String(opened.state), int(s.find.ask.get("owner", -1))], [1, "taking", "digging", 0], "all four are under way")
	var copy := S.reloaded(w)
	check_eq(copy.state_hash(), w.state_hash(), "the save holds the same world")
	var evs := [S.run(w, 300), S.run(copy, 300)]
	check_eq(S.of_type(evs[0], "Find13Asks").size() + S.of_type(evs[1], "Find13Asks").size(), 0, "neither asks a second time")
	check_eq(S.of_type(evs[1], "Find13Surveyed").size() + S.of_type(evs[1], "Find13Sampled").size(), 2, "survey and sample end after the load")
	for one in [w, copy]:
		do_cmd(one, 0, _of(s, "find13_decide", {"dig": true}))
		S.run(one, 1700)
	check_eq(copy.state_hash(), w.state_hash(), "and 2000 ticks later the worlds are the same")
	check_eq([String(opened.state), int(s.find.cut)], ["open", 5], "the chamber is open, the corridor went through")
