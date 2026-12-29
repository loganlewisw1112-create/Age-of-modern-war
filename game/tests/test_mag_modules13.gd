extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05e, the modules of the maglev terminal: orders, building, power, damage; the vehicle stacker and the pallet racks; the service point; the weapons lift room;
## aircraft from hangar to car, turntable, re-wing bay, small tube and air. After every tick: count_check and Stock13.check, every vehicle and every aircraft exactly once.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const Mod = preload("res://sim/systems/mag_modules13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const P = preload("res://sim/systems/yard_plan13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const Stores13 = preload("res://sim/systems/air_stores13.gd")

const NOT_VALID := "This order is not valid."
const HANGAR := "This aircraft must stand in its hangar first."
const ALL := ["storage", "weapons", "air", "service"]

var keep: Array = []     # ids of vehicles that must be there exactly once on every tick
var fly: Array = []      # ids of aircraft: the same
var every := 5           # count_check of the whole match on every such tick (random play: 1); vehicles and aircraft are counted on each
var may_die := false     # random play: a terminal or a train is lost, and who was in it: told by exactly one event, and never seen again
var died := {}
var phases: Array = []   # what the watched aircraft (fly[0]) went through


# ---------------------------------------------------------------- the fixture
func _mw(overrides := {}) -> SimWorld:
	keep = []
	fly = []
	phases = []
	may_die = false
	died = {}
	every = 5
	var w := _world({"maglev13": true, "airwing13": true, "victory": "endless"}.merged(overrides, true))
	if w.sys_state.has("air_wing13"):
		w.factions[0].research.done.append_array(AirWing13.projects(w, 0))
	for key in ["ammo", "fuel"]:
		w.factions[0].stock[key] = int(w.factions[0].stock.get(key, 0)) + 20000
	return w


func _dig(w: SimWorld, e: Dictionary, n: int) -> void:
	while (e.understrike_floors as Array).size() < n:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
		e.understrike_floors[-1].vehicles = []


## B1 to B3 as in every slice 4 test, B4 workshop, then `air` floors, then the terminal with these modules.
func _term(w: SimWorld, e: Dictionary, mods: Array, air: Array = []) -> Dictionary:
	_dig(w, e, 5 + air.size())
	e.understrike_floors[3].room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0, "full13": "workshop"}
	if not air.is_empty():
		check(AirTube13.build_now(w, e, 3 + air.size(), true), "tube placed")
		for i in air.size():
			AirTube13.build_floor_now(w, e, e.understrike_floors[4 + i], air[i])
		AirWing13._sync(w)
	var T: Dictionary = Maglev13.build_now(w, e, e.understrike_floors[-1])
	for m in mods:
		Mod.finish(w, T, m)
	return T


func _maglev(w: SimWorld, a: Dictionary, b: Dictionary, length: int) -> int:
	var lid := _link(w, a, b, length, false)
	w.sys_state.network13.links[lid].lined = true
	Rail13._lay(w, lid, int(a.id), "maglev")
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = int(t.length)
	t.laying = false
	for i in int(t.length):
		Maglev13.on_tile(t, i)
	return lid


## One terminal with modules: [w, e, T].
func _one(mods: Array, air: Array = [], overrides := {}) -> Array:
	var w := _mw(overrides)
	var e: Dictionary = _bunkers(w, 1)[0]
	return [w, e, _term(w, e, mods, air)]


## Two terminals with a line between them and an air train at the first: [w, a, b, train, craft].
func _pair(type := "wyvern", crafts := 1, there := true) -> Array:
	var w := _mw()
	var bs := _bunkers(w, 2)
	_term(w, bs[0], ["air"], ["air_" + type])
	_term(w, bs[1], ["air"], ["air_" + type] if there else [])
	_maglev(w, bs[0], bs[1], 14)
	var id := Mag.add(w, int(bs[0].id), ["mag_" + type])
	check(id >= 0, "a train")
	var c := {}
	for i in crafts:
		var f: Dictionary = w.sys_state.air_wing13.floors[int(bs[0].understrike_floors[4].id)]
		var n := Craft13.add(w, f, type, AirWing13.free_place(w, f))
		fly.append(int(n.id))
		c = n if c.is_empty() else c
	w.run_ticks(2)
	return [w, bs[0], bs[1], w.sys_state.rail13.trains[id], c]


func _T(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.terminal(w, int(e.id))


func _order(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _mod(e: Dictionary, module: String, extra := {}) -> Dictionary:
	return _order("maglev13_module", e, {"module": module}.merged(extra))


func _send(from: Dictionary, to: Dictionary, ids: Array) -> Dictionary:
	return _order("maglev13_send", from, {"to": int(to.id), "load": {"crafts": ids}})


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	var was := w.state_hash()
	check_eq(w.preview_command(cmd), text, what)
	check_eq(w.state_hash(), was, what + ": a look changes nothing")
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


func _parks(w: SimWorld, e: Dictionary, defs: Array) -> Array:
	var out: Array = []
	for i in defs.size():
		out.append(int(_park(w, e, defs[i], [0, 1, 2, 3, 4][i / 2]).id))
	keep.append_array(out)
	return out


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	check(done.call(), "%s within %d ticks" % [what, n])
	return evs


func _home(e: Dictionary, ids: Array) -> Callable:
	return func(): return ids.all(func(id): return _on_floor(e, id) >= 0 and not Floor11.in_cabin(e, id) and _on_floor(e, id) < (e.understrike_floors as Array).size() - 1)


func _check_books(w: SimWorld) -> void:
	if w.tick % every == 0:
		super(w)
	if first_error != "":
		return
	var seen := {}
	for id in w.entities:
		seen[int(id)] = int(seen.get(int(id), 0)) + 1
		for floor in w.entities[id].get("understrike_floors", []):
			for u in floor.get("vehicles", []):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
	for r in Rail13.riders(w):
		seen[int(r.unit.id)] = int(seen.get(int(r.unit.id), 0)) + 1
	if may_die:
		_deaths(w)
		for id in died:
			if int(seen.get(id, 0)) != 0 or not Craft13.craft(w, id).is_empty():
				first_error = "tick %d: %d was lost and is there again" % [w.tick, id]
	for id in keep:
		if int(seen.get(int(id), 0)) != 1:
			first_error = "tick %d: unit %d is there %d times" % [w.tick, int(id), int(seen.get(int(id), 0))]
	for id in fly:
		var c := Craft13.craft(w, int(id))
		if c.is_empty() or int(seen.get(int(id), 0)) != (0 if Craft13.below(c) else 1):
			first_error = "tick %d: aircraft %d is gone or there twice" % [w.tick, int(id)]
	if not fly.is_empty():
		var c := Craft13.craft(w, int(fly[0]))
		var now := String(c.car.ph) if c.get("state", "") == "car" else String(c.get("state", "lost"))
		if phases.is_empty() or phases[-1] != now:
			phases.append(now)
			if OS.has_environment("MOD13_TRACE"):
				printerr("TRACE ", w.tick, " ", now, " ", c.why)
		if OS.has_environment("MOD13_TRACE") and w.tick % 100 == 0:
			printerr("TRACE ", w.tick, " ", [c.get("state"), c.get("act"), c.get("leg"), c.get("why"), c.get("alt"), c.get("floor"), Time.get_ticks_msec()])


func _deaths(w: SimWorld) -> void:
	for ev in w.events:
		if String(ev.type) == "EntityDestroyed" and (keep.has(int(ev.id)) or fly.has(int(ev.id)) or died.has(int(ev.id))):
			if died.has(int(ev.id)):
				first_error = "tick %d: %d is lost twice" % [w.tick, int(ev.id)]
			died[int(ev.id)] = w.tick
			keep.erase(int(ev.id))
			fly.erase(int(ev.id))


func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


# ---------------------------------------------------------------- orders and building
func test_every_refusal_in_plain_words() -> void:
	var f := _one([])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var other: Dictionary = w.buildings_of(0, "hq")[0]
	var ids := _parks(w, e, ["ifv"])
	for bad in [{"module": 5}, {"module": "roof"}, {"module": "storage", "on": 1}, {"module": "storage", "cancel": "yes"}, {"module": "storage", "act": 3, "unit_id": 1}, {"module": "storage", "act": "in"},
			{"module": "storage", "act": "in", "unit_id": "x"}, {"module": "storage", "act": "in", "unit_id": NAN}, {"module": "storage", "act": "in", "unit_id": 1.5}, {"module": "storage", "act": "launch", "unit_id": 1},
			{"module": "storage", "on": true, "cancel": true}, {"module": "storage", "unit_id": 4}, {}]:
		_refused(w, _order("maglev13_module", e, bad), NOT_VALID, "module %s" % str(bad))
	for bad in [{"unit_id": "x"}, {"unit_id": INF}, {}]:
		_refused(w, _order("maglev13_service", e, bad), NOT_VALID, "service %s" % str(bad))
	for bad in [{"part": "roof", "on": true}, {"part": 1, "on": true}, {"part": "lift", "on": 1}, {"part": "lift"}]:
		_refused(w, _order("maglev13_on", e, bad), NOT_VALID, "on %s" % str(bad))
	_refused(w, _order("maglev13_service", e, {"unit_id": ids[0]}), "Build the vehicle service point first.", "service")
	_refused(w, _mod(e, "storage", {"act": "in", "unit_id": ids[0]}), "Build the storage module first.", "store")
	_refused(w, _mod(e, "air", {"act": "launch", "unit_id": 1}), "Build the air transfer hangar first.", "launch")
	_refused(w, _mod(e, "weapons", {"on": false}), "Build the weapons lift room first.", "switch")
	_refused(w, _order("maglev13_on", e, {"part": "air", "on": false}), "Build the air transfer hangar first.", "switch by part")
	_refused(w, _mod(e, "storage", {"cancel": true}), "This module is not being built.", "cancel")
	_refused(w, _mod(e, "storage").merged({"issuer": 1}, true), w.preview_command(_order("maglev13_bay", e, {"bay": "A1:0", "open": true}).merged({"issuer": 1}, true)), "the other side, as for every order")
	check(w.preview_command(_mod(e, "storage").merged({"issuer": 1}, true)) != "", "refused at all")
	check(w.preview_command(_mod(other, "storage")) != "", "no bunker")
	_ok(w, _mod(e, "storage"), "storage ordered")
	_refused(w, _mod(e, "service"), "Another module is being built here.", "one at a time")
	_refused(w, _mod(e, "storage"), "Another module is being built here.", "the same one")
	w.step()
	for m in ALL:
		if not Mod.has(T, m):
			Mod.finish(w, T, m)
	T.jobs = []
	_refused(w, _mod(e, "storage"), "This module is already built.", "again")
	w.factions[0].credits = 10
	Mod.finish(w, T, "service")
	T.mods.erase("service")
	check(w.preview_command(_mod(e, "service")).contains("credits"), "no money: %s" % w.preview_command(_mod(e, "service")))
	w.factions[0].credits = 50000
	Mod.finish(w, T, "service")
	_refused(w, _mod(e, "storage", {"act": "out", "unit_id": ids[0]}), "Choose a vehicle that stands in the storage module.", "not there")
	_refused(w, _mod(e, "storage", {"act": "in", "unit_id": 99999}), "Choose vehicles that stand in this bunker.", "nobody")
	_refused(w, _mod(e, "air", {"act": "launch", "unit_id": -1}), "Choose an aircraft that stands ready in the air transfer hangar.", "an empty stall")
	_refused(w, _order("maglev13_service", e, {"unit_id": ids[0]}), "The %s needs no service." % Rail13.unit_name(Floor11.find_unit(e, ids[0])), "whole")
	var T_floor: Dictionary = Maglev13.floor_of(w, T)
	T_floor.works = [{"id": 1, "kind": "alcove", "type": "store", "state": "done", "cells": [Vector2i(12, -4)]}]
	T.mods.erase("storage")
	_refused(w, _mod(e, "storage"), "Fill in the dug rooms behind the north wall first.", "a dug room")
	T_floor.erase("works")
	_books_ok()


func test_no_wing_no_air_modules() -> void:
	var f := _one([], [], {"airwing13": false})
	for m in ["weapons", "air"]:
		_refused(f[0], _mod(f[1], m), "The air wing is not on in this match.", m)
	_ok(f[0], _mod(f[1], "service"), "service")
	_run(f[0], 910)
	check(Mod.has(f[2], "service"), "built")
	check_eq(Mod.rows(f[0], f[2]).size(), 5, "five rows")
	_books_ok()


func test_paid_built_paused_cancelled() -> void:
	var f := _one([])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	for m in ALL:
		var had := [int(w.factions[0].credits), int(w.factions[0].stock.ore), int(w.factions[0].stock.timber)]
		_ok(w, _mod(e, m), m)
		check_eq([had[0] - int(w.factions[0].credits), had[1] - int(w.factions[0].stock.ore), had[2] - int(w.factions[0].stock.timber)], C9.MODULES[m].cost.values(), "%s is paid once" % m)
		var room: Dictionary = Maglev13.floor_of(w, T).room
		_run(w, 99)                                            # the order itself was the first tick
		room.cut13 = true
		_run(w, 50)
		check_eq(int(T.jobs[0].left), int(C9.MODULES[m].ticks) - 100, "%s: nothing is built in the dark" % m)
		check(String(T.jobs[0].pause).begins_with("No power"), "and it says so")
		room.erase("cut13")
		var evs := _run(w, int(C9.MODULES[m].ticks) - 101)
		check(not Mod.has(T, m), "%s: a tick to go" % m)
		evs = _run(w, 1)
		check(Mod.has(T, m) and T.jobs.is_empty(), "%s stands" % m)
		check_eq(evs.filter(func(ev): return ev.type == "Mag13ModuleBuilt").map(func(ev): return [ev.owners, ev.module]), [[[0], m]], "one event, its owner's")
	T.mods.erase("storage")
	_ok(w, _mod(e, "storage"), "again")
	_run(w, 450)
	var left := int(T.jobs[0].left)
	var had := [int(w.factions[0].credits), int(w.factions[0].stock.ore)]
	var evs := do_cmd(w, 0, _mod(e, "storage", {"cancel": true})).filter(func(ev): return ev.type == "Mag13ModuleCancelled")
	var cost: Dictionary = C9.MODULES.storage.cost
	var back := {}
	for key in cost:
		back[key] = int(cost[key]) * left / 1800
	check_eq(left, 1349, "three quarters are not built")
	check_eq(evs.map(func(ev): return ev.refund), [back], "what is not built comes back")
	check(int(w.factions[0].credits) - had[0] >= int(back.credits) and int(w.factions[0].stock.ore) - had[1] >= int(back.get("ore", 0)), "into the account")
	check(T.jobs.is_empty() and not Mod.has(T, "storage"), "nothing stands")
	_books_ok()


func test_switch_power_and_damage() -> void:
	var f := _one(ALL)
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	_run(w, 2)
	var load := func(): return Mod.power_rows(w, T).reduce(func(n, r): return n + int(r.load), 0)
	check_eq(load.call(), 15 + 10 + 25 + 8, "all four draw")
	for m in ALL:
		check_eq(Mod.module_error(w, T, m), "", "%s works" % m)
		_ok(w, _mod(e, m, {"on": false}), "off")
		check_eq(Mod.module_error(w, T, m), "The %s is switched off." % Mod._word(m), "off")
	check_eq(load.call(), 0, "nothing draws")
	for m in ALL:
		_ok(w, _order("maglev13_on", e, {"part": m, "on": true}), "on")
	for part in ["lift", "sub"]:
		_ok(w, _order("maglev13_on", e, {"part": part, "on": false}), part)
		check_eq(bool(T[part].on), false, part + " is off")
		_ok(w, _order("maglev13_on", e, {"part": part, "on": true}), part)
	check(not Mod.damage(w, T, "heavy", 50), "no such module here")
	check(Mod.damage(w, T, "storage", 100), "hit")
	check_eq(Mod.module_error(w, T, "storage"), "", "scratched, but it works")
	Mod.damage(w, T, "storage", 9999)
	check_eq(Mod.module_error(w, T, "storage"), "The storage module is damaged: crews are repairing it.", "wrecked")
	_run(w, 299)
	check(bool(T.mods.storage.down), "not yet")
	_run(w, 1)
	check_eq(Mod.module_error(w, T, "storage"), "", "half mended: it works")
	_run(w, 400)
	check_eq(int(T.mods.storage.hp), Mod.HP, "whole")
	T.mods.air.cut13 = true
	_run(w, 1)
	check(Mod.module_error(w, T, "air").begins_with("The grid is short"), "dark: %s" % Mod.module_error(w, T, "air"))
	check(not T.mods.air.has("cut13"), "the mark is off again")
	_run(w, 25)
	check_eq(Mod.module_error(w, T, "air"), "", "and light")
	var ids := _parks(w, e, ["ifv"])
	Floor11.find_unit(e, ids[0]).hp = 60.0
	Maglev13.floor_of(w, T).room.cut13 = true                      # the whole terminal, from this moment on
	for m in ALL:
		check(Mod.module_error(w, T, m).begins_with("No power in "), "%s without power: %s" % [m, Mod.module_error(w, T, m)])
	_refused(w, _order("maglev13_service", e, {"unit_id": ids[0]}), Mod.module_error(w, T, "service"), "service in the dark")
	Maglev13.floor_of(w, T).room.erase("cut13")
	_ok(w, _order("maglev13_service", e, {"unit_id": ids[0]}), "and with power")
	_books_ok()


# ---------------------------------------------------------------- storage
func test_ten_loops_of_the_stacker() -> void:
	var f := _one(["storage"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var ids := _parks(w, e, ["ifv", "a_apc", "a_recon_car"])
	var ticks: Array = []
	for loop in 10:
		var was := w.tick
		for id in ids:
			_ok(w, _mod(e, "storage", {"act": "in", "unit_id": id}), "loop %d in" % loop)
		_refused(w, _mod(e, "storage", {"act": "in", "unit_id": ids[0]}), "It is on its way already.", "twice")
		_until(w, "all in cells", 6000, func(): return Mod.stored(T).size() == 3)
		check_eq(Mod.free_cells(T), 32, "three cells are taken")
		for id in ids:
			_ok(w, _mod(e, "storage", {"act": "out", "unit_id": id}), "loop %d out" % loop)
		_refused(w, _mod(e, "storage", {"act": "out", "unit_id": ids[0]}), "It is on its way already.", "twice")
		_until(w, "all in bays", 6000, _home(e, ids))
		ticks.append(w.tick - was)
		if first_error != "":
			break
	print("stacker loops: ", ticks)
	check_eq(Mod.free_cells(T), Mod.CELLS, "every cell is free")
	check(ticks.size() == 10 and int(ticks[-1]) <= int(ticks[0]) * 3 / 2, "it does not slow down")
	check(T.lanes.is_empty() and T.actors.is_empty() and not T.has("errands"), "nothing stays behind")
	_books_ok()


func test_cells_and_racks() -> void:
	var f := _one(["storage"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var places := {}
	for i in Mod.CELLS:
		places[str(Mod.cell_place(i))] = true
	check_eq(places.size(), 35, "35 different cells")
	check(not places.has(str(["north", 0, 0])) and not places.has(str(["south", 2, 0])), "the returns lift and the way out are none")
	check_eq(Mod.cell_place(35), [], "no more")
	var ids := _parks(w, e, ["ifv", "a_apc"])
	for i in Mod.CELLS - 1:
		T.mods.storage.cells[i] = Floor11.find_unit(e, ids[0]).duplicate(true).merged({"id": 900000 + i}, true)
	check_eq(Mod.free_cells(T), 1, "one cell is free")
	T.errands = {ids[0]: "RET"}                                    # the one who is called has it
	_refused(w, _mod(e, "storage", {"act": "in", "unit_id": ids[1]}), "The storage module is full.", "no second one for the last cell")
	T.erase("errands")
	for i in Mod.CELLS:
		T.mods.storage.cells[i] = {}
	var has := Stock13.capacity(w, e, "ore")
	_ok(w, _mod(e, "storage", {"on": false}), "off")
	check_eq(has - Stock13.capacity(w, e, "ore"), Mod.HIGH_BAY, "the racks hold this much more")
	_ok(w, _mod(e, "storage", {"on": true}), "on")
	_fill(w, e, "ore", has)
	check_eq(Stock13.put(w, e, "ore", 1), 0, "full")
	Mod.damage(w, T, "storage", 9999)
	_run(w, 5)
	check_eq(Stock13.stock_of(w, e, "ore"), has, "a wreck loses no goods: they stay in the one account")
	check_eq(Stock13.put(w, e, "ore", 1), 0, "and nothing goes in")
	_books_ok()


func test_no_bay_a_cell_instead() -> void:
	var f := _one(["storage"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var ids := _parks(w, e, ["ifv"])
	_ok(w, _mod(e, "storage", {"act": "in", "unit_id": ids[0]}), "in")
	_until(w, "stored", 3000, func(): return Mod.stored(T).size() == 1)
	for floor in e.understrike_floors:
		floor.lockdown = false
		if floor.has("room") and String(floor.room.type) != C9.TERMINAL:
			floor.repair_ticks = 100000
	_ok(w, _mod(e, "storage", {"act": "out", "unit_id": ids[0]}), "out")
	_until(w, "it goes up: no floor has a bay, and it was asked for", 6000, func(): return w.entities.has(ids[0]))
	_books_ok()


## Random play found it: one vehicle is called down while it still drives off the landing, another comes up from the hall to that very floor. Each waited for the other for ever.
func test_called_while_it_stands_on_the_landing() -> void:
	for how in ["storage", "train"]:
		var w := _mw()
		var bs := _bunkers(w, 2)
		var T := _term(w, bs[0], ["storage"])
		_term(w, bs[1], [])
		_maglev(w, bs[0], bs[1], 14)
		Mag.add(w, int(bs[0].id), ["mag_vehicle"])
		var e: Dictionary = bs[0]
		var ids := _parks(w, e, ["ifv", "a_apc"])
		_ok(w, _mod(e, "storage", {"act": "in", "unit_id": ids[0]}), "in")
		_until(w, "stored", 3000, func(): return Mod.stored(T).size() == 1)
		_ok(w, _mod(e, "storage", {"act": "out", "unit_id": ids[0]}), "out")
		_until(w, "on its way to the lift", 3000, func(): return T.actors.values().any(func(x): return String(x.goal) == "LM"))
		var floor: Dictionary = e.understrike_floors[0]
		var apc := Floor11.find_unit(e, ids[1])
		apc.ufp = Floor11.lift_at(floor)                           # the cabin has just set it down
		apc.ufloor = int(floor.id)
		Trips13.clear_landing(w, e, floor, apc)
		if how == "storage":
			_ok(w, _mod(e, "storage", {"act": "in", "unit_id": ids[1]}), "called into the hall")
			_until(w, "the one is up, the other down", 4000, func(): return Mod.stored(T).any(func(r): return int(r.unit_id) == ids[1]) and _home(e, [ids[0]]).call())
		else:
			_ok(w, _order("maglev13_send", e, {"to": int(bs[1].id), "load": {"vehicles": [ids[1]]}}), "called for a train")
			_until(w, "the one is up, the other over there", 9000, func(): return _home(e, [ids[0]]).call() and _home(bs[1], [ids[1]]).call())
		_books_ok()


func test_power_cut_and_wreck_in_the_stacker() -> void:
	var f := _one(["storage"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var ids := _parks(w, e, ["ifv", "a_apc"])
	for id in ids:
		_ok(w, _mod(e, "storage", {"act": "in", "unit_id": id}), "in")
	_until(w, "on the crane", 3000, func(): return String(T.mods.storage.crane.st) == "store")
	var t := int(T.mods.storage.crane.t)
	Maglev13.floor_of(w, T).room.cut13 = true
	_run(w, 200)
	check(int(T.mods.storage.crane.t) >= t - 1 and not T.mods.storage.crane.unit.is_empty(), "it hangs where it is")
	check(String(T.mods.storage.why).begins_with("No power"), "and says why: %s" % T.mods.storage.why)
	Maglev13.floor_of(w, T).room.erase("cut13")
	Mod.damage(w, T, "storage", 9999)
	_until(w, "mended, and both are in", 6000, func(): return Mod.stored(T).size() == 2)
	check_eq(Maglev13.units_in(T).size(), 2, "both count as the terminal's")
	check(Maglev13.clear_error(w, e, Maglev13.floor_of(w, T)) != "", "the floor may not be cleared")
	keep = []
	Maglev13.lose_terminal(w, int(e.id), 1, "test")
	e.understrike_floors[-1].erase("room")
	_run(w, 2)
	check(ids.all(func(id): return not w.entities.has(id) and Floor11.find_unit(e, id).is_empty()), "with the terminal they are lost, once")
	_books_ok()


# ---------------------------------------------------------------- service point
func test_service_repairs_and_fuels() -> void:
	var f := _one(["service"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var id: int = _parks(w, e, ["ifv"])[0]
	var u := Floor11.find_unit(e, id)
	u.hp = float(u.max_hp) * 0.5
	u.fuel = 100.0
	var stock := int(w.factions[0].stock.fuel)
	_ok(w, _order("maglev13_service", e, {"unit_id": id}), "service")
	_refused(w, _order("maglev13_service", e, {"unit_id": id}), "It is on its way already.", "twice")
	var evs := _until(w, "served and in a bay", 9000, func(): return Rail13.riders(w).is_empty() and not T.has("errands") and _on_floor(e, id) >= 0 and not Floor11.in_cabin(e, id) and not u.has("uorder"))
	check_eq(float(u.hp), float(u.max_hp), "whole")
	check_eq(float(u.fuel), 300.0, "full")
	check_eq(stock - int(w.factions[0].stock.fuel), 200, "paid with this much fuel")
	check_eq(_count(evs, "Mag13Serviced"), 1, "one event")
	u.fuel = 0.0
	w.factions[0].stock.fuel = 0
	_ok(w, _order("maglev13_service", e, {"unit_id": id}), "no fuel there")
	_until(w, "it comes back empty", 9000, func(): return Rail13.riders(w).is_empty() and not T.has("errands") and _on_floor(e, id) >= 0 and not Floor11.in_cabin(e, id) and not u.has("uorder"))
	check_eq(float(u.fuel), 0.0, "nothing for nothing")
	_books_ok()


func test_service_refusals_and_a_wreck() -> void:
	var f := _one(["service"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	var ids := _parks(w, e, ["ifv", "logistics_truck", "mbt"])
	var said := {}
	for id in ids:
		var u := Floor11.find_unit(e, id)
		u.hp = 10.0
		said[String(u.def)] = w.preview_command(_order("maglev13_service", e, {"unit_id": id}))
	print("service: ", said)
	_ok(w, _order("maglev13_service", e, {"unit_id": ids[0]}), "the ifv fits")
	_until(w, "in its bay", 4000, func(): return T.lanes.has("SV0") and String(T.actors[T.lanes.SV0].at) == "SV0")
	_run(w, 20)
	Mod.damage(w, T, "service", 9999)
	_run(w, 2)
	check(T.actors.values().all(func(x): return not x.has("errand")), "it does not wait in a wreck")
	_until(w, "it drives back to a bay", 4000, _home(e, [ids[0]]))
	check(float(Floor11.find_unit(e, ids[0]).hp) < float(Floor11.find_unit(e, ids[0]).max_hp), "as damaged as it was: nobody mended it in a wreck")
	_books_ok()


# ---------------------------------------------------------------- weapons
func test_the_shared_lift_brings_real_rounds() -> void:
	var f := _one(["weapons"], ["air_gryphon", "air_stores"])      # the Gryphon hangar has no lift of its own, as the terminal
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	_run(w, 40)
	var B := Stores13.of(w, int(e.id))
	check(B.racks.has(int(T.floor_id)), "the terminal has a rack")
	_until(w, "rounds in the terminal", 12000, func(): return int(B.racks[int(T.floor_id)].ammo) >= 40)
	Stores13.draw(w, int(e.id), int(T.floor_id), 20)
	_until(w, "a load is on its way up", 12000, func(): return B.lifts.values().any(func(l): return int(l.to) == int(T.floor_id) and l.state == "up"))
	var n := int(B.racks[int(T.floor_id)].ammo)
	_ok(w, _mod(e, "weapons", {"on": false}), "off")
	_run(w, 2)
	check(B.lifts.values().all(func(l): return int(l.to) != int(T.floor_id) or l.state == "back"), "the load turns round")
	_run(w, 1200)
	check_eq(int(B.racks[int(T.floor_id)].ammo), n, "nothing more comes, and what is there stays")
	check_eq(Stores13._floor_error(w, B, int(T.floor_id)), "The weapons lift room is switched off.", "the lift knows why")
	check_eq(Stores13.draw(w, int(e.id), int(T.floor_id), 10), "", "aircraft are armed from it")
	check_eq(int(B.racks[int(T.floor_id)].ammo), n - 10, "and it goes off the rack")
	var hangar := int(e.understrike_floors[4].id)                  # the lift does not stand and wait for the room that is off: it goes on serving the others
	_until(w, "the hangar's rack is full", 12000, func(): return int(B.racks[hangar].ammo) + Stores13.rule("frame") > int(Stores13.C5.stores("racks")[B.racks[hangar].type]))
	check_eq(Stores13.draw(w, int(e.id), int(T.floor_id), int(B.racks[int(T.floor_id)].ammo)), "", "the terminal's rack is empty")
	var some := int(B.racks[hangar].ammo)
	check_eq(Stores13.draw(w, int(e.id), hangar, 40), "", "the hangar draws 40")
	_until(w, "and gets them back", 4000, func(): return int(B.racks[hangar].ammo) >= some)
	n = int(B.racks[int(T.floor_id)].ammo)
	check_eq(n, 0, "the terminal gets none")
	_ok(w, _mod(e, "weapons", {"on": true}), "on")
	_until(w, "it fills up", 12000, func(): return int(B.racks[int(T.floor_id)].ammo) > n)
	_books_ok()


# ---------------------------------------------------------------- aircraft
func test_an_aircraft_goes_the_whole_way() -> void:
	var f := _pair()
	var w: SimWorld = f[0]
	var c: Dictionary = f[4]
	c.am.missiles = 0
	c.fuel = 100000
	c.again_at = 999999
	_ok(w, _send(f[1], f[2], [int(c.id)]), "sent")
	check_eq(w.preview_command({"type": "air_ready", "issuer": 0, "craft_ids": [int(c.id)], "level": "ready"}), "It is travelling by maglev.", "the wing cannot call it")
	_refused(w, _send(f[1], f[2], [int(c.id)]), HANGAR, "twice")
	var evs := _until(w, "in its new hangar", 14000, func(): return c.state == "stowed" and int(c.bunker) == int(f[2].id))
	print("aircraft: ", phases, " after ", w.tick)
	check_eq(phases.slice(0, phases.find("out") + 1), ["hangar", "down", "wings_off", "cart", "crane", "car", "cart", "wings_on", "up", "out"], "one order, one way")
	check_eq(int(c.am.missiles), 4, "armed in the re-wing bay")
	check_eq([_count(evs, "Mag13CraftAboard"), _count(evs, "Mag13CraftOff"), _count(evs, "Mag13CraftReady"), _count(evs, "AirLaunched")], [1, 1, 1, 1], "each once")
	check(not c.has("car"), "nothing of the ride is left")
	for e in [f[1], f[2]]:
		var M: Dictionary = _T(w, e).mods.air
		check_eq([M.path, M.stalls, M.cradle, M.cross, M.cart.load], [-1, [-1, -1], -1, false, -1], "the hangar is empty")
	_books_ok()


func test_two_basilisks_in_one_car() -> void:
	var f := _pair("basilisk", 2)
	var w: SimWorld = f[0]
	_ok(w, _send(f[1], f[2], fly), "sent")
	var M: Dictionary = _T(w, f[2]).mods.air
	_until(w, "the first is off", 20000, func(): return int(M.path) >= 0)
	var first := int(M.path)
	check_eq(String(M.cart.at), "AC", "it stands on the cart under the crane")
	var rolling := int(M.cart.len)
	M.cart.len = 0                                                 # as while a train in the throat keeps the crossing shut
	for car in f[3].cars:
		if car.has("crafts"):
			check_eq(Mod.unboard(w, f[3], car), "Waiting for the airframe cart.", "the second one waits aboard, however long the cart stands there")
	check_eq([int(M.path), int(M.cart.load)], [first, first], "the first keeps its way")
	M.cart.len = rolling
	_until(w, "both are over there", 20000, func(): return fly.all(func(id): return int(Craft13.craft(w, id).bunker) == int(f[2].id) and Craft13.craft(w, id).state != "car"))
	_books_ok()


func test_no_hangar_there_it_waits_for_the_order() -> void:
	var f := _pair("wyvern", 1, false)
	var w: SimWorld = f[0]
	var c: Dictionary = f[4]
	_ok(w, _send(f[1], f[2], [int(c.id)]), "sent")
	_until(w, "ready", 12000, func(): return c.state == "car" and c.car.ph == "stall")
	_run(w, 300)
	check_eq([String(c.car.ph), String(c.why)], ["stall", "It stands ready: order its launch."], "it waits and says so")
	var row: Dictionary = Mod.rows(w, _T(w, f[2])).filter(func(r): return r.module == "air")[0]
	check_eq(row.crafts.map(func(r): return [r.id, r.phase]), [[int(c.id), "stall"]], "the page shows it")
	_ok(w, _mod(f[2], "air", {"act": "launch", "unit_id": int(c.id)}), "launch")
	_until(w, "in the air", 3000, func(): return c.state == "out")
	_until(w, "back in its old hangar", 8000, func(): return c.state == "stowed" and int(c.bunker) == int(f[1].id))
	_books_ok()


func test_what_does_not_go() -> void:
	var f := _pair("wyvern", 2)
	var w: SimWorld = f[0]
	var c: Dictionary = f[4]
	_refused(w, _send(f[1], f[2], [77777]), "Choose aircraft of your air wing.", "nobody")
	_refused(w, _send(f[1], f[2], fly), "A train takes one aircraft car: only one bay has the crane.", "two")
	_refused(w, _send(f[2], f[1], [int(c.id)]), HANGAR, "it stands elsewhere")
	c.go = true
	_refused(w, _send(f[1], f[2], [int(c.id)]), HANGAR, "it is called up")
	c.go = false
	c.repair = true
	_refused(w, _send(f[1], f[2], [int(c.id)]), HANGAR, "in repair")
	c.erase("repair")
	_ok(w, _mod(f[2], "air", {"on": false}), "off there")
	check(w.preview_command(_send(f[1], f[2], [int(c.id)])).ends_with("cannot take aircraft: The air transfer hangar is switched off."), "there: %s" % w.preview_command(_send(f[1], f[2], [int(c.id)])))
	_ok(w, _mod(f[2], "air", {"on": true}), "on there")
	_T(w, f[1]).mods.erase("air")
	_refused(w, _send(f[1], f[2], [int(c.id)]), "Build the air transfer hangar first.", "none here")
	_books_ok()


## In every phase: a power cut, then a wreck; it stands on a real floor and says why, goes on after that, and arrives.
func test_held_up_in_every_phase() -> void:
	for ph in ["down", "wings_off", "cart", "crane", "car", "wings_on", "up"]:
		var f := _pair()
		var w: SimWorld = f[0]
		var c: Dictionary = f[4]
		_ok(w, _send(f[1], f[2], [int(c.id)]), "sent")
		_until(w, ph, 12000, func(): return c.state == "car" and c.car.ph == ph)
		var e: Dictionary = f[1] if ph in ["down", "wings_off", "cart", "crane"] else f[2]
		var T := _T(w, e)
		Maglev13.floor_of(w, T).room.cut13 = true
		_run(w, 120)
		if ph != "car":
			check(String(c.why).begins_with("No power"), "%s: %s" % [ph, c.why])
			check(e.understrike_floors.any(func(fl): return int(fl.id) == int(c.floor)), "%s: on a real floor" % ph)
			check_eq([int(c.book), c.car.has("end")], [-1, false], "%s: it hangs in no tube in the dark" % ph)
			if ph == "up":
				check_eq([String(c.car.ph), int(T.mods.air.cradle)], ["stall", -1], "back in its stall, the cradle is free")
		check_eq(String(c.state), "car", ph + ": still there")
		Maglev13.floor_of(w, T).room.erase("cut13")
		Mod.damage(w, T, "air", 9999)
		_run(w, 60)
		if ph != "car":
			check(String(c.why).ends_with("crews are repairing it."), "%s: %s" % [ph, c.why])
		_until(w, ph + ": it arrives all the same", 16000, func(): return c.state == "stowed" and int(c.bunker) == int(f[2].id))
		check_eq(first_error, "", ph)


## In every phase the terminal it stands in is lost, or its train: it is lost once, and nothing of it stays.
func test_lost_in_every_phase() -> void:
	for ph in ["hangar", "down", "wings_off", "cart", "crane", "car", "wings_on", "up"]:
		var f := _pair()
		var w: SimWorld = f[0]
		var c: Dictionary = f[4]
		var id := int(c.id)
		_ok(w, _send(f[1], f[2], [id]), "sent")
		_until(w, ph, 12000, func(): return c.state == "car" and c.car.ph == ph)
		var e: Dictionary = f[1] if ph in ["hangar", "down", "wings_off", "cart", "crane"] else f[2]
		fly = []
		if ph == "car":
			Trains13.destroy(w, int(f[3].id), 1, "test")
		else:
			Maglev13.lose_terminal(w, int(e.id), 1, "test")
			e.understrike_floors[-1].erase("room")
		var evs := _run(w, 5)
		if ph == "hangar":
			check_eq(String(c.state), "stowed", "it only waited: it stays in its hangar")
		else:
			check(Craft13.craft(w, id).is_empty() and not w.entities.has(id), ph + ": lost")
		check(_count(evs, "AirCraftLost") <= 1, "once")
		_run(w, 200)
		check_eq(first_error, "", ph)


func test_called_back() -> void:
	for ph in ["hangar", "wings_off", "cart", "crane"]:
		var f := _pair()
		var w: SimWorld = f[0]
		var c: Dictionary = f[4]
		_ok(w, _send(f[1], f[2], [int(c.id)]), "sent")
		_until(w, ph, 12000, func(): return c.state == "car" and c.car.ph == ph)
		_ok(w, {"type": "maglev13_order", "issuer": 0, "train_id": int(f[3].id), "act": "recall"}, "recall")
		_until(w, ph + ": it is back in its hangar", 9000, func(): return c.state == "stowed" and int(c.bunker) == int(f[1].id))
		_until(w, ph + ": the train is idle", 3000, func(): return String(f[3].state) == "idle")
		check_eq(first_error, "", ph)


# ---------------------------------------------------------------- the other side, wrong orders, the rule switched off
## What the other side learns: nothing. No page, no event, and the words of a refusal are those for no bunker, no vehicle, no aircraft at all.
func test_the_other_side_learns_nothing() -> void:
	var f := _one(ALL, ["air_wyvern"])
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var T: Dictionary = f[2]
	w.factions[1].stage = 10
	w.factions[1].credits = 50000
	var id: int = _parks(w, e, ["ifv"])[0]
	Floor11.find_unit(e, id).hp = 60.0
	var fl: Dictionary = w.sys_state.air_wing13.floors[int(e.understrike_floors[4].id)]
	var c := Craft13.add(w, fl, "wyvern", AirWing13.free_place(w, fl))
	var hq: Dictionary = w.buildings_of(1, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 6):
		if w.buildings_of(1, Understrike.ENTRANCE).is_empty() and Construction.placement_error(w, 1, Understrike.ENTRANCE, cell).is_empty():
			_bunker(w, cell, 1)
	var theirs: Dictionary = w.buildings_of(1, Understrike.ENTRANCE)[0]
	_term(w, theirs, ALL)
	var orders: Array = [_order("maglev13_service", e, {"unit_id": id}), _order("maglev13_on", e, {"part": "air", "on": false}), _order("maglev13_on", e, {"part": "roof", "on": false})]
	for m in ALL + ["heavy"]:
		orders.append_array([_mod(e, m), _mod(e, m, {"on": false}), _mod(e, m, {"cancel": true})])
	for act in ["in", "out"]:
		orders.append(_mod(e, "storage", {"act": act, "unit_id": id}))
	orders.append(_mod(e, "air", {"act": "launch", "unit_id": int(c.id)}))
	for cmd in orders:
		_refused(w, cmd.merged({"issuer": 1}, true), w.preview_command(cmd.merged({"issuer": 1, "building_id": 424242}, true)), "theirs: %s" % str(cmd))
	for pair in [[_order("maglev13_service", theirs, {"unit_id": id}), "unit_id"], [_mod(theirs, "storage", {"act": "in", "unit_id": id}), "unit_id"], [_mod(theirs, "storage", {"act": "out", "unit_id": id}), "unit_id"],
			[_mod(theirs, "air", {"act": "launch", "unit_id": int(c.id)}), "unit_id"]]:
		_refused(w, pair[0].merged({"issuer": 1}, true), w.preview_command(pair[0].merged({"issuer": 1, pair[1]: 424242}, true)), "in their own terminal, my unit: %s" % str(pair[0]))
	var air := []
	check_eq(Mod.load_error(w, 1, int(theirs.id), int(theirs.id), [int(c.id)], air), Mod.load_error(w, 1, int(theirs.id), int(theirs.id), [424242], air), "my aircraft is none to them")
	check_eq(Mod.load_error(w, 1, int(theirs.id), int(theirs.id), [int(c.id)], air), "Choose aircraft of your air wing.", "the words")
	check_eq(Maglev13.page(w, 1).terminals.map(func(t): return int(t.bunker)), [int(theirs.id)], "their page has only their own terminal")
	check(not var_to_str(Maglev13.page(w, 1)).contains("wyvern"), "and no aircraft")
	_ok(w, _order("maglev13_service", e, {"unit_id": id}), "served")
	_ok(w, _mod(e, "weapons", {"on": false}), "off")
	var evs := _run(w, 2500)
	T.mods.erase("service")
	_ok(w, _mod(e, "service"), "built again")
	evs.append_array(_run(w, 400))
	evs.append_array(do_cmd(w, 0, _mod(e, "service", {"cancel": true})))
	Mod.damage(w, T, "air", 10)
	_ok(w, _mod(e, "storage", {"act": "in", "unit_id": id}), "in")
	evs.append_array(_run(w, 2500))
	_ok(w, _mod(e, "storage", {"act": "out", "unit_id": id}), "out")
	evs.append_array(_run(w, 2500))
	var types := {}
	for ev in evs:
		if String(ev.type).begins_with("Mag13"):
			types[ev.type] = true
			check(ev.owners == [0], "%s goes to its owner only: %s" % [ev.type, ev.get("owners")])
	for t in ["Mag13Serviced", "Mag13ModuleCancelled", "Mag13Stored", "Mag13Fetched"]:
		check(types.has(t), "seen: %s" % t)
	_books_ok()


## A captured terminal does nothing for its captor: no orders, no refund, no list of what stands in it. Taken back, everything goes on.
func test_captured_with_a_full_hangar() -> void:
	var f := _pair("wyvern", 1, false)
	var w: SimWorld = f[0]
	var e: Dictionary = f[2]
	var c: Dictionary = f[4]
	var T := _T(w, e)
	Mod.finish(w, T, "storage")
	w.factions[1].stage = 10
	var id: int = _parks(w, e, ["ifv"])[0]
	_ok(w, _mod(e, "storage", {"act": "in", "unit_id": id}), "in")
	_ok(w, _send(f[1], e, [int(c.id)]), "sent")
	_until(w, "both are in", 14000, func(): return c.state == "car" and c.car.ph == "stall" and Mod.stored(T).size() == 1)
	_ok(w, _mod(e, "service"), "a module is being built")
	_run(w, 50)
	e.owner = 1
	var had := int(w.factions[1].credits)
	for cmd in [_mod(e, "service", {"cancel": true}), _mod(e, "storage", {"on": false}), _mod(e, "storage", {"act": "out", "unit_id": id}), _mod(e, "air", {"act": "launch", "unit_id": int(c.id)}), _mod(e, "weapons"),
			_order("maglev13_on", e, {"part": "sub", "on": false}), _order("maglev13_service", e, {"unit_id": id})]:
		_refused(w, cmd.merged({"issuer": 1}, true), "Another side built this terminal: it obeys no orders of yours.", "the captor: %s" % str(cmd))
	check(int(w.factions[1].credits) <= had + 200, "no refund for him")
	check(not var_to_str(Maglev13.page(w, 1)).contains("Wyvern") and not var_to_str(Maglev13.page(w, 1)).contains(str(id)), "his page does not list what stands in it")
	var left := int(T.jobs[0].left)
	every = 1000000                                                # the match's own books are not made for a bunker that changes hands by hand
	_run(w, 100)
	check_eq([int(T.jobs[0].left), String(c.car.ph), Mod.stored(T).size()], [left, "stall", 1], "nothing moves")
	check(String(c.why).ends_with("is in enemy hands."), "and it says why: %s" % c.why)
	e.owner = 0
	every = 5
	_ok(w, _mod(e, "air", {"act": "launch", "unit_id": int(c.id)}), "ours again: launch")
	_ok(w, _mod(e, "storage", {"act": "out", "unit_id": id}), "out")
	_until(w, "both are out", 9000, func(): return c.state != "car" and Mod.stored(T).is_empty())
	_books_ok()


## A value of the wrong kind in every field of every order here: refused in plain words, nothing changes, nothing breaks.
func test_wrong_types_in_every_field() -> void:
	var f := _pair()
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	for m in ["storage", "weapons", "service"]:
		Mod.finish(w, _T(w, e), m)
	var id: int = _parks(w, e, ["ifv"])[0]
	Floor11.find_unit(e, id).hp = 60.0
	var good: Array = [_mod(e, "storage", {"on": true}), _mod(e, "storage", {"act": "in", "unit_id": id}), _order("maglev13_service", e, {"unit_id": id}), _order("maglev13_on", e, {"part": "air", "on": true})]
	var kinds := [null, true, 3, 1.5, NAN, INF, -1, "x", "", [], [1], {}, {"a": 1}, Vector2i(1, 2)]
	var was := w.state_hash()
	var tried := 0
	for cmd in good:
		check_eq(w.preview_command(cmd), "", "the good one: %s" % str(cmd))
		for field in cmd:
			if field in ["type", "issuer", "building_id"]:         # read by every order of the game, before this file
				continue
			for v in kinds:
				if typeof(v) == typeof(cmd[field]) and v in [true, id]:
					continue
				tried += 1
				var no := w.preview_command(cmd.merged({field: v}, true))
				check(no != "" and not no.contains("<"), "%s = %s in %s: '%s'" % [field, str(v), str(cmd), no])
	for v in [null, true, 5, "x", {}, [null], ["x"], [1.5], [NAN], [[]], [{}], [-1], [int(f[4].id), int(f[4].id)], [f[4].id, "x"]]:
		var no := w.preview_command(_send(e, f[2], []).merged({"load": {"crafts": v}}, true))
		check(no in [NOT_VALID, "Choose aircraft of your air wing."], "crafts = %s: '%s'" % [str(v), no])
	check(tried > 90, "%d wrong orders" % tried)
	check_eq(w.state_hash(), was, "a look changes nothing")
	_books_ok()


func test_no_car_for_gryphon_and_seraph() -> void:
	var f := _pair()
	var w: SimWorld = f[0]
	var e: Dictionary = f[1]
	var fl: Dictionary = w.sys_state.air_wing13.floors[int(e.understrike_floors[4].id)]
	for type in ["gryphon", "seraph"]:
		var c := Craft13.add(w, fl, type, -1)
		var name := String(Craft13.kind(c).name)
		check(name.to_lower().contains(type), "its name: %s" % name)
		_refused(w, _send(e, f[2], [int(c.id)]), "The %s fits no maglev car: it flies there itself." % name, type)
		w.sys_state.air_wing13.crafts.erase(int(c.id))
	_ok(w, _send(e, f[2], [int(f[4].id)]), "the Wyvern goes")
	_books_ok()


## Without the rule: every order says so, nothing of a terminal exists, and the hooks in stores, stock, air wing and rail say nothing.
func test_switched_off_nothing_is_there() -> void:
	var w := _world({"airwing13": true, "victory": "endless"})
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 5)
	check(AirTube13.build_now(w, e, 4, true), "tube placed")
	AirTube13.build_floor_now(w, e, e.understrike_floors[3], "air_wyvern")
	AirTube13.build_floor_now(w, e, e.understrike_floors[4], "air_stores")
	AirWing13._sync(w)
	var fl: Dictionary = w.sys_state.air_wing13.floors[int(e.understrike_floors[3].id)]
	fly = [int(Craft13.add(w, fl, "wyvern", AirWing13.free_place(w, fl)).id)]
	keep = []
	var id: int = _parks(w, e, ["ifv"])[0]
	for cmd in [_mod(e, "storage"), _mod(e, "air", {"act": "launch", "unit_id": fly[0]}), _order("maglev13_service", e, {"unit_id": id}), _order("maglev13_on", e, {"part": "lift", "on": true}), _send(e, e, fly)]:
		_refused(w, cmd, Maglev13.NOT_ON, str(cmd.type))
	check(Maglev13.NOT_ON != "", "in words")
	check_eq(Maglev13.page(w, 0), {}, "no page")
	var cap := Stock13.capacity(w, e, "ore")
	_run(w, 1500)
	check_eq(Stock13.capacity(w, e, "ore"), cap, "Storage holds what it held")
	check(not w.sys_state.has("maglev13"), "no state")
	var B := Stores13.of(w, int(e.id))
	check(B.racks.values().all(func(r): return String(r.type) != "maglev_terminal") and Stores13._floor_error(w, B, int(fl.id)) == "", "the weapons lift knows no terminal")
	var c := Craft13.craft(w, fly[0])
	check(not c.has("car") and String(c.state) == "stowed", "the aircraft stands in its hangar")
	_ok(w, {"type": "air_ready", "issuer": 0, "craft_ids": fly, "level": "ready"}, "and obeys")
	_books_ok()


# ---------------------------------------------------------------- saves
func test_saved_in_every_phase() -> void:
	var f := _pair()
	var w: SimWorld = f[0]
	Mod.finish(w, _T(w, f[1]), "storage")
	Mod.finish(w, _T(w, f[1]), "service")
	var ids := _parks(w, f[1], ["ifv", "a_apc"])
	Floor11.find_unit(f[1], ids[1]).hp = 60.0
	_ok(w, _send(f[1], f[2], [int(f[4].id)]), "sent")
	_ok(w, _mod(f[1], "storage", {"act": "in", "unit_id": ids[0]}), "stored")
	_ok(w, _order("maglev13_service", f[1], {"unit_id": ids[1]}), "served")
	var seen := {}
	var back := false
	for i in 9000:
		_run(w, 1)
		var c: Dictionary = f[4]
		var now := "%s %s %s" % [c.car.ph if c.state == "car" else c.state, _T(w, f[1]).mods.storage.crane.st, "SV0" if _T(w, f[1]).lanes.has("SV0") else ""]
		if not back and Mod.stored(_T(w, f[1])).size() == 1:
			back = true
			_ok(w, _mod(f[1], "storage", {"act": "out", "unit_id": ids[0]}), "out again")
		if not seen.has(now):
			seen[now] = true
			var o := _saved(w)
			check_eq(o.state_hash(), w.state_hash(), "the save is the match (%s)" % now)
			o.run_ticks(60)
			var p := _saved(w)
			p.run_ticks(60)
			check_eq(o.state_hash(), p.state_hash(), "and goes on alike (%s)" % now)
			if seen.size() % 4 == 0:
				var q := _saved(w)
				for k in 60:
					_run(w, 1)
				q.run_ticks(60)
				check_eq(q.state_hash(), w.state_hash(), "as the match itself (%s)" % now)
		if f[4].state == "stowed":
			break
	print("saved in: ", seen.keys())
	check(seen.size() >= 14, "%d states" % seen.size())
	_books_ok()


# ---------------------------------------------------------------- random play
func test_random_play_1() -> void:
	_play(1)


func test_random_play_2() -> void:
	_play(2)


func test_random_play_3() -> void:
	_play(3)


func test_random_play_4() -> void:
	_play(4)


## The next bunker of side 0 with free ground for a launch portal and its pad (west and south of it), nearest to the headquarters.
func _apart(w: SimWorld) -> Dictionary:
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for ring in range(4, 90, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			var ground := Rect2i(cell + Vector2i(-17, -3), Vector2i(23, 27))
			if not Rect2i(0, 0, int(w.map.w), int(w.map.h)).encloses(ground):
				continue
			if w.entities.values().all(func(o): return not ground.intersects(Rect2i(o.cell, Vector2i(int(o.size), int(o.size)))) if o.kind == "building" else o.kind != "resource" or not Rect2i(cell, Vector2i(5, 5)).has_point(w.cell_of(o.pos))):
				return _bunker(w, cell)
	check(false, "ground for a bunker with a launch tube")
	return {}


func _play(seed_no: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + seed_no
	var w := _mw()
	every = 1
	var bs: Array = []
	for i in 3:
		bs.append(_apart(w))
		_term(w, bs[i], ALL, ["air_wyvern", "air_stores"] if i < 2 else ["air_basilisk"])
	_maglev(w, bs[0], bs[1], 14)
	_maglev(w, bs[1], bs[2], 18)
	for i in 3:
		Mag.add(w, int(bs[i].id), [["mag_wyvern", "mag_vehicle"], ["mag_wyvern"], ["mag_basilisk", "mag_supply"]][i])
		var f: Dictionary = w.sys_state.air_wing13.floors[int(bs[i].understrike_floors[4].id)]
		for k in 2:
			fly.append(int(Craft13.add(w, f, "wyvern" if i < 2 else "basilisk", AirWing13.free_place(w, f)).id))
		_parks(w, bs[i], ["ifv", "a_apc", "a_recon_car"])
		_fill(w, bs[i], "ore", 200)
	var sent := {}
	var why := {}
	var been := {}                                                 # what really happened, not only what was ordered
	var tell := func(evs: Array):
		for ev in evs:
			if String(ev.type).begins_with("Mag13"):
				been[ev.type] = int(been.get(ev.type, 0)) + 1
				check(ev.owners == [0], "%s is told to its owner only" % ev.type)
	may_die = true
	var dark := {}
	var held := {}
	var lose: Dictionary = {2: bs[2], 4: bs[0]}.get(seed_no, {})
	for i in 9000:
		for e in bs:
			var floor: Dictionary = Maglev13.floor_of(w, _T(w, e)) if not _T(w, e).is_empty() else {}
			if int(dark.get(int(e.id), -1)) == i and floor.has("room"):
				floor.room.erase("cut13")
			if int(held.get(int(e.id), -1)) == i:
				floor.erase("occupied_by")
				floor.erase("occupation_strength")
		if i == 6000 and not lose.is_empty():
			var floor: Dictionary = Maglev13.floor_of(w, _T(w, lose))
			w.events = []
			Maglev13.lose_terminal(w, int(lose.id), 1, "test")
			floor.erase("room")
			tell.call(w.events)
			_deaths(w)                                             # the next step begins a new list
			w.events = []
		if i % 15 == 3 and not keep.is_empty() and not fly.is_empty():
			var e: Dictionary = bs[rng.randi_range(0, 2)]
			var to: Dictionary = bs[rng.randi_range(0, 2)]
			var veh: int = keep[rng.randi_range(0, keep.size() - 1)]
			var air: int = fly[rng.randi_range(0, fly.size() - 1)]
			var cmd := {}
			var what := rng.randi_range(0, 14)
			if rng.randi_range(0, 3) > 0:                          # mostly an order for something that is there
				for b in bs:
					if what <= 6 and (_on_floor(b, veh) >= 0 or not _T(w, b).is_empty() and Mod.stored(_T(w, b)).any(func(row): return int(row.unit_id) == veh)):
						e = b
						what = what if what == 6 else 3 if _on_floor(b, veh) < 0 else 0
					elif what in [7, 8, 9] and int(Craft13.craft(w, air).bunker) == int(b.id):
						e = b
				if what in [7, 8] and to == e:
					to = bs[(bs.find(e) + 1) % 3]
			var T := _T(w, e)
			if T.is_empty() and what in [10, 11, 12, 14]:
				what = 7
			match what:
				0, 1, 2:
					cmd = _mod(e, "storage", {"act": "in", "unit_id": veh})
				3, 4, 5:
					cmd = _mod(e, "storage", {"act": "out", "unit_id": veh})
				6:
					var u := Floor11.find_unit(e, veh)
					if not u.is_empty():
						u.hp = maxf(20.0, float(u.hp) * 0.6)
					cmd = _order("maglev13_service", e, {"unit_id": veh})
				7, 8:
					cmd = _send(e, to, [air])
				9:
					cmd = _mod(e, "air", {"act": "launch", "unit_id": air})
				10:
					var m: String = ALL[rng.randi_range(0, 3)]
					if not bool(T.mods[m].on) or rng.randi_range(0, 2) == 0:   # off now and then, on again soon: else nothing flies
						cmd = _mod(e, m, {"on": not bool(T.mods[m].on)})
					for k in ALL:
						if k != m and not bool(T.mods[k].on):
							cmd = _mod(e, k, {"on": true})
				11:
					if rng.randi_range(0, 3) == 0:
						Mod.damage(w, T, ALL[rng.randi_range(0, 3)], rng.randi_range(100, 700))
				12:
					if int(dark.get(int(e.id), -1)) < i:
						dark[int(e.id)] = i + rng.randi_range(20, 300)
						Maglev13.floor_of(w, T).room.cut13 = true
				13:
					cmd = _order("maglev13_send", e, {"to": int(to.id), "load": {"vehicles": [veh]}}) if rng.randi_range(0, 2) > 0 or Mag.ids(w).is_empty() else \
						{"type": "maglev13_order", "issuer": 0, "train_id": Mag.ids(w)[rng.randi_range(0, Mag.ids(w).size() - 1)], "act": "recall"}
				14:
					if int(held.get(int(e.id), -1)) < i and rng.randi_range(0, 1) == 0:
						held[int(e.id)] = i + rng.randi_range(20, 250)
						Maglev13.floor_of(w, T).occupied_by = 1
						Maglev13.floor_of(w, T).occupation_strength = 8
						been["raiders"] = int(been.get("raiders", 0)) + 1
			if not cmd.is_empty():
				var no := w.preview_command(cmd)
				var key: String = String(cmd.type) + " " + String(cmd.get("act", cmd.get("module", "crafts" if cmd.get("load", {}).has("crafts") else "")))
				if no == "":
					tell.call(do_cmd(w, 0, cmd))
					_check_books(w)                                    # the tick of the order itself
					sent[key] = int(sent.get(key, 0)) + 1
				else:
					why[no] = int(why.get(no, 0)) + 1
		tell.call(_run(w, 1))
		if first_error != "":
			break
	check_eq(first_error, "", "seed %d: the books" % seed_no)
	var open: Array = bs.filter(func(e): return not _T(w, e).is_empty())
	check_eq(open.size(), 3 if lose.is_empty() else 2, "terminals that stand")
	for e in open:
		var T := _T(w, e)
		Maglev13.floor_of(w, T).room.erase("cut13")
		Maglev13.floor_of(w, T).erase("occupied_by")
		Maglev13.floor_of(w, T).erase("occupation_strength")
		for m in ALL:
			T.mods[m].on = true
	var busy := func(e: Dictionary) -> bool:
		var T := _T(w, e)
		return not T.actors.is_empty() or not Mod.here(T).is_empty() or T.has("errands") or String(T.mods.storage.crane.st) != "idle"
	var calm := func(id: int) -> bool:                             # three aircraft trains, and a terminal keeps one: with a terminal gone the third one waits and says so
		var t: Dictionary = w.sys_state.rail13.trains[id]
		return String(t.state) == "idle" or not lose.is_empty() and int(t.home) < 0 and String(t.reason).begins_with("It has no home")
	if first_error == "":
		for i in 9000:
			tell.call(_run(w, 1))
			for e in open:
				for id in Mod.here(_T(w, e)):
					if i % 100 == 0 and w.preview_command(_mod(e, "air", {"act": "launch", "unit_id": id})) == "":
						tell.call(do_cmd(w, 0, _mod(e, "air", {"act": "launch", "unit_id": id})))
						_check_books(w)
			if first_error != "" or not open.any(busy) and Mag.ids(w).all(calm):
				break
	var left := ""
	for e in open:
		var T := _T(w, e)
		if busy.call(e):
			left += "\n%s errands %s here %s crane %s" % [T.actors, T.get("errands"), Mod.here(T).map(func(id): return Mod.craft_row(w, id)), T.mods.storage.crane]
	for id in Mag.ids(w):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		left += "" if calm.call(id) else "\n%s %s %s at %s: %s" % [t.name, t.state, t.leg, t.at, t.reason]
	print("play %d: %s\nhappened %s lost %s\nrefused %s" % [seed_no, sent, been, died, why])
	check_eq(left, "", "seed %d: calm in the end" % seed_no)
	check(int(sent.get("maglev13_send crafts", 0)) >= 5, "seed %d: aircraft were sent" % seed_no)
	for type in ["Mag13Stored", "Mag13Fetched", "Mag13CraftAboard", "Mag13CraftOff", "Mag13CraftReady", "raiders"]:
		check(int(been.get(type, 0)) >= 2, "seed %d: %s at least twice" % [seed_no, type])
	check(lose.is_empty() == died.is_empty(), "seed %d: lost with the terminal, and only then: %s" % [seed_no, died])
	_books_ok()


## What the modules cost a tick, empty and at work.
func test_cost_of_a_tick() -> void:
	var f := _one(ALL, ["air_wyvern", "air_stores"])
	var w: SimWorld = f[0]
	var ids := _parks(w, f[1], ["ifv", "a_apc", "a_recon_car"])
	w.run_ticks(5)
	var spent := {}
	for part in ["idle", "busy"]:
		if part == "busy":
			for id in ids:
				do_cmd(w, 0, _mod(f[1], "storage", {"act": "in", "unit_id": id}))
		var n := 0
		for i in 1000:
			w.step()
			var t := Time.get_ticks_usec()
			Mod.step(w, f[2]) if part == "idle" else Mod.rows(w, f[2])
			n += Time.get_ticks_usec() - t
		spent[part] = n / 1000.0
	print("COST13 modules: step %.1f us, page rows %.1f us" % [spent.idle, spent.busy])
	check(spent.idle < 400.0, "a tick of four modules at rest: %.1f us" % spent.idle)
