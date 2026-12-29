extends "res://tests/test_base.gd"
## G13 slice 6: random matches in which both materials are really won and refined, while raids take floors, soldiers win them back, the power fails and
## the player's orders change. At every tick the books (located goods, counters, spoil, raw goods against what left the rock); saves go on like the match.

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const R = preload("res://tests/test_refine13.gd")
const E = preload("res://tests/test_extract13.gd")
const D = preload("res://tests/test_raid_lab13.gd")
const St = preload("res://tests/test_stairs13.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const NONE: Array[String] = []
const TICKS := 9000


## `n` floors with nothing on them and rock without a fault, new ones dug where the bunker has too few.
static func _sound(w: SimWorld, b: Dictionary, n: int) -> Array:
	var out: Array = []
	for i in 60:
		var floor: Dictionary = b.understrike_floors[i] if i < b.understrike_floors.size() else S.add_floor(w, b)
		var good: bool = floor.get("works", []).is_empty() and not floor.has("room")
		for y in range(-6, 0):
			for x in range(0, 14):
				good = good and (not Works.diggable(Vector2i(x, y)) or Works.cell_rock(w, b, floor, Vector2i(x, y)) != "fault")
		if good:
			out.append(floor)
		if out.size() == n:
			break
	return out


## {w, b, fl, finds {material: find}, units, plants [work], ids}: two opened finds, their machines and two trucks, a refinery for each material, a full
## Storage, a Barracks and two squads of riflemen.
func _scene() -> Dictionary:
	var s := S.scene({}, 3)
	var w: SimWorld = s.w
	var free := _sound(w, s.b, 4)
	check_eq(free.size(), 4, "floors to work on")
	s.finds = {}
	s.units = []
	for i in 2:
		var material: String = ["quartz", "exotics"][i]
		s.finds[material] = E.opened(w, s.b, free[i], E.kind_of(material))
		s.units.append(E.machine(w, s.b, free[i], String(C6.MACHINES[material])))
		s.units.append(E.machine(w, s.b, free[i], C6.SPOIL_TRUCK))
	s.plants = [R.refinery(w, s.b, free[2]), R.refinery(w, s.b, free[3])]
	var store := S.add_floor(w, s.b)
	R.storage(w, store, true)
	var home := S.add_floor(w, s.b)
	home.room = {"id": w._new_id(), "type": "barracks", "remaining_ticks": 0}
	T.people(w, s.b, 60)
	s.ids = St.soldiers(w, s.b, home, 8) + St.soldiers(w, s.b, store, 8)
	S.run(w, 25)
	do_cmd(w, 0, S.cmd(s.b, "refine13_set", {"work_id": int(s.plants[1].id), "line": "cell"}))
	s.fl = s.b.understrike_floors
	return s


## One order of the player, sensible or not: what is refused changes nothing.
func _order(s: Dictionary, rng: RandomNumberGenerator) -> void:
	var w: SimWorld = s.w
	var fl: Array = s.fl
	var i := rng.randi_range(0, fl.size() - 1)
	var floor := int(fl[i].id)
	var material: String = ["quartz", "exotics"][rng.randi_range(0, 1)]
	var find: Dictionary = s.finds[material]
	var unit: Dictionary = s.units[rng.randi_range(0, s.units.size() - 1)]
	var c := {}
	match rng.randi_range(0, 15):
		0, 1, 2, 3, 4:
			c = S.cmd(s.b, "find13_work", {"find_id": int(find.id), "vehicle_id": int(s.units[0 if material == "quartz" else 2].id), "yes": true})
		5:
			if rng.randi_range(0, 2) == 0:
				c = S.cmd(s.b, "find13_stop", {"find_id": int(find.id)})
		6:
			c = S.cmd(s.b, "refine13_set", {"work_id": int(s.plants[rng.randi_range(0, 1)].id), "on": rng.randi_range(0, 3) > 0})
		7:
			var k := rng.randi_range(0, 1)
			c = S.cmd(s.b, "refine13_set", {"work_id": int(s.plants[k].id), "line": ["quartz", "cell"][k if rng.randi_range(0, 3) > 0 else 1 - k]})
		8:
			c = S.cmd(s.b, "haul13_order", {"vehicle_id": int(s.units[1 + 2 * rng.randi_range(0, 1)].id), "on": rng.randi_range(0, 3) > 0})
		9:
			if rng.randi_range(0, 3) == 0:
				c = S.cmd(s.b, "understrike_order", {"floor_id": floor, "order": ["move", "stop", "hold"][rng.randi_range(0, 2)], "bunker_unit_ids": [int(unit.id)],
					"target_x": rng.randf_range(2, 18), "target_y": rng.randf_range(1, 13)})
		10:
			c = S.cmd(s.b, "network13_set_home", {"carrier_id": int(unit.id)})
		11:
			c = S.cmd(s.b, "understrike_blockage", {"floor_id": floor, "choice": "reopen"})
		12, 13:
			var held := fl.filter(func(f): return f.has("raid") or f.has("occupied_by"))
			var to: Dictionary = held[0] if not held.is_empty() else fl[i]
			c = S.cmd(s.b, "understrike_order", {"floor_id": int(to.id), "order": "attack_move", "bunker_unit_ids": s.ids.slice(0, 8) if rng.randi_range(0, 1) == 0 else s.ids.slice(8),
				"target_x": 9.0, "target_y": 6.0})
		14:
			c = S.cmd(s.b, "understrike_secure_sector", {"floor_id": floor})
		15:
			c = S.cmd(s.b, "spoil13_auto", {"on": rng.randi_range(0, 2) > 0})
	if not c.is_empty():
		w.submit(c)


## Raw goods of a material in the pile and in the refineries, and what the finished ones took.
static func _raw(s: Dictionary, material: String) -> int:
	var rec: Dictionary = s.w.sys_state.refine13.get(int(s.b.id), {})
	var n := int(rec.get("raw", {}).get(material, 0))
	for P in rec.get("plants", {}).values():
		if String(C6.LINES[P.line].raw) == material:
			n += int(P.batch)
	return n + int(C6.LINES["quartz" if material == "quartz" else "cell"].step) * Refine13.booked(s.w, 0, "made", material)


func _match(seed_value: int) -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bad: Array = []
	var won := {"quartz": 0, "exotics": 0}
	var gone := {"quartz": 0, "exotics": 0}   # taken or wrecked by raiders
	var seen := {"raids": 0, "lost": 0, "freed": 0, "cuts": 0, "dark": 0}
	var dark := 0
	var twin: SimWorld
	for i in TICKS:
		if i % 25 == 0:
			_order(s, rng)
		if i % 700 == 350:
			var floor: Dictionary = s.fl[rng.randi_range(0, s.fl.size() - 1)]
			if not floor.has("raid") and not floor.has("occupied_by"):
				floor.raid = {"owner": 1, "strength": rng.randi_range(2, 8), "pressure": rng.randi_range(0, 15), "approach": s.b.cell, "opens_at": w.tick + rng.randi_range(0, 60)}
				seen.raids += 1
		if i % 1400 == 1399:   # the raiders are gone: help came from above
			for floor in s.fl:
				if floor.has("occupied_by") or floor.has("raid"):
					D.leave(floor)
		if i % 2100 == 900:
			dark = 200
			seen.cuts += 1
		if dark > 0:
			dark -= 1
			w.sys_state.power13[int(s.b.id)].on = false
		var held: int = s.fl.filter(func(f): return f.has("occupied_by")).size()
		var left := {}
		for m in won:
			left[m] = int(s.finds[m].left)
		var worked := {"quartz": not s.finds.quartz.job.is_empty(), "exotics": not s.finds.exotics.job.is_empty()}
		w.step()
		var now: int = s.fl.filter(func(f): return f.has("occupied_by")).size()
		seen.lost += maxi(0, now - held)
		seen.freed += maxi(0, held - now)
		for P in w.sys_state.refine13.get(int(s.b.id), {}).get("plants", {}).values():
			seen.dark += int(String(P.pause) == "No power for the refinery.")
		bad = Stock13.check(w) + Network13.count_check(w) + Spoil13.check(w)
		for m in won:
			if worked[m] and String(s.finds[m].state) != "lost":
				won[m] += left[m] - int(s.finds[m].left)
			var out: int = won[m] - _raw(s, m)
			if out < gone[m] or (out > gone[m] and held + now == 0):
				bad.append("%s: %d won, %d there or used up, %d taken before" % [m, won[m], _raw(s, m), gone[m]])
			gone[m] = out
		if not bad.is_empty():
			bad.append("tick %d of seed %d" % [i, seed_value])
			break
		if i % 1500 == 1000:
			twin = S.reloaded(w)
			check_eq(twin.state_hash(), w.state_hash(), "loaded as saved")
			dark = 0
			for m in won:
				left[m] = int(s.finds[m].left)
			for k in 24:   # up to the next order
				for one in [w, twin]:
					one.step()
				if twin.state_hash() != w.state_hash():
					break
			check_eq(twin.state_hash(), w.state_hash(), "seed %d: the save goes on like the match, tick %d" % [seed_value, i])
			for m in won:   # what these ticks brought: the next look at the books counts with it
				if String(s.finds[m].state) != "lost":
					won[m] += left[m] - int(s.finds[m].left)
	check_eq(bad, [], "books, seed %d" % seed_value)
	var made := [Refine13.booked(w, 0, "made", "quartz"), Refine13.booked(w, 0, "made", "exotics")]
	print("    seed %d: won %s, refined %s, taken by raiders %s, %s" % [seed_value, str(won), str(made), str(gone), str(seen)])
	check(won.quartz > 0 and won.exotics > 0, "both materials were won: %s" % str(won))
	check(made[0] > 0 and made[1] > 0, "both were refined: %s" % str(made))
	check(seen.lost > 0 and seen.freed > 0 and seen.dark > 0, "floors were lost and won back, the refineries stood in the dark: %s" % str(seen))


func test_a_random_match_of_digging_out_and_refining_one() -> void:
	_match(701)


func test_a_random_match_of_digging_out_and_refining_two() -> void:
	_match(702)


func test_a_random_match_of_digging_out_and_refining_three() -> void:
	_match(703)
