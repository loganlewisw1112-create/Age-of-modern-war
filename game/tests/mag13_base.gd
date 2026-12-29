extends "res://tests/rail13_base.gd"
## Shared fixture of the slice 9 repair tests (test_mag_refit13, test_mag_repairs13): bunkers with a full Workshop on B4 and a maglev terminal below, whole lines between
## them. After every tick: count_check, Stock13.check, and every unit of `keep` there exactly once.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const Mod = preload("res://sim/systems/mag_modules13.gd")
const Yard13 = preload("res://sim/systems/yard13.gd")
const MagAttacks13 = preload("res://sim/systems/mag_attacks13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const Command13 = preload("res://sim/systems/command13.gd")

var keep: Array = []


func _mw(overrides := {}) -> SimWorld:
	keep = []
	var w := _world({"maglev13": true, "victory": "endless"}.merged(overrides, true))
	if w.sys_state.has("air_wing13"):
		w.factions[0].research.done.append_array(AirWing13.projects(w, 0))
	for key in ["ammo", "fuel", "salvage"]:
		w.factions[0].stock[key] = int(w.factions[0].stock.get(key, 0)) + 20000
	return w


## B1 to B3 as in every slice 4 test, B4 a full Workshop, then `air` floors, then the terminal with these modules. Returns its record.
func _term(w: SimWorld, e: Dictionary, mods: Array = [], air: Array = []) -> Dictionary:
	while (e.understrike_floors as Array).size() < 5 + air.size():
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
		e.understrike_floors[-1].vehicles = []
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


func _maglev(w: SimWorld, a: Dictionary, b: Dictionary, length := 14) -> int:
	var lid := _link(w, a, b, length, false)
	w.sys_state.network13.links[lid].lined = true
	Rail13._lay(w, lid, int(a.id), "maglev")
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = int(t.length)
	t.laying = false
	for i in int(t.length):
		Maglev13.on_tile(t, i)
	return lid


## `n` bunkers in a row, a terminal with `mods` in each, whole lines from one to the next: [w, bunkers, links].
func _row(n: int, mods: Array = [], air: Array = [], overrides := {}, length := 14) -> Array:
	var w := _mw(overrides)
	var bs := _bunkers(w, n)
	var links: Array = []
	for e in bs:
		_term(w, e, mods, air)
	for i in n - 1:
		links.append(_maglev(w, bs[i], bs[i + 1], length))
	return [w, bs, links]


func _T(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.terminal(w, int(e.id))


func _t(w: SimWorld, id: int) -> Dictionary:
	return w.sys_state.rail13.trains.get(id, {})


func _order(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _send(from: Dictionary, to: Dictionary, load: Dictionary, extra := {}) -> Dictionary:
	return _order("maglev13_send", from, {"to": int(to.id), "load": load}.merged(extra))


func _train_order(id: int, act: String, extra := {}) -> Dictionary:
	return {"type": "maglev13_order", "issuer": 0, "train_id": id, "act": act}.merged(extra)


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	var was := w.state_hash()
	check_eq(w.preview_command(cmd), text, what)
	check_eq(w.state_hash(), was, what + ": a look changes nothing")
	check_eq(rejected_reason(do_cmd(w, 0, cmd.duplicate(true))), text, what + " (applied)")


func _mine(w: SimWorld, e: Dictionary, def: String, floor := 0) -> Dictionary:
	var u := _park(w, e, def, floor)
	keep.append(int(u.id))
	return u


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	check(done.call(), "%s within %d ticks" % [what, n])
	return evs


## It stands on a floor above the terminal, at rest.
func _parked(e: Dictionary, id: int) -> bool:
	var at := _on_floor(e, id)
	return at >= 0 and at < (e.understrike_floors as Array).size() - 1 and not Floor11.in_cabin(e, id) and not Floor11.find_unit(e, id).has("uorder")


func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


func _check_books(w: SimWorld) -> void:
	if w.tick % 5 == 0:
		super(w)
	if first_error != "" or keep.is_empty():
		return
	var seen := {}
	for id in w.entities:
		seen[int(id)] = int(seen.get(int(id), 0)) + 1
		for floor in w.entities[id].get("understrike_floors", []):
			for u in floor.get("vehicles", []):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
	for r in Rail13.riders(w):
		seen[int(r.unit.id)] = int(seen.get(int(r.unit.id), 0)) + 1
	for id in keep:
		if int(seen.get(int(id), 0)) != 1:
			first_error = "tick %d: unit %d is there %d times" % [w.tick, int(id), int(seen.get(int(id), 0))]
