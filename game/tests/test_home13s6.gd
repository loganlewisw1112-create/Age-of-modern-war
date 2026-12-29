extends "res://tests/test_base.gd"
## G13 slice 6, rule 11: the home floor of the splitter, the cask carrier and the ejector truck (network13_set_home; Finds13.home_error, go_home).

const S = preload("res://tests/test_finds13.gd")
const X = preload("res://tests/test_extract13.gd")
const Sp = preload("res://tests/test_spoil13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")


static func home(b: Dictionary, unit: Dictionary, fields := {}) -> Dictionary:
	return S.cmd(b, "network13_set_home", {"carrier_id": int(unit.id)}.merged(fields, true))


static func on_floor(b: Dictionary, unit: Dictionary) -> int:
	return int(Finds13._stands_on(b, int(unit.id)).get("id", -1))


## The machine rests: no order, no job, not in the lift.
static func rests(b: Dictionary, unit: Dictionary) -> bool:
	return not unit.has("uorder") and on_floor(b, unit) >= 0


## A vein with its splitter parked on another floor (s.home), which is its home, and at work at the vein.
func _away() -> Dictionary:
	var s := X.site("quartz")
	s.home = S.add_floor(s.w, s.b)
	(s.floor.vehicles as Array).erase(s.unit)
	s.unit = X.machine(s.w, s.b, s.home, String(C6.MACHINES.quartz))
	do_cmd(s.w, 0, home(s.b, s.unit))
	do_cmd(s.w, 0, X.work(s))
	check(X.until(s.w, func(): return X.at_work(s), 2000) >= 0, "at work: %s %s" % [str(s.find.job), str(s.unit.get("uorder", {}))])
	check(on_floor(s.b, s.unit) == int(s.floor.id), "on the floor of the find")
	return s


func test_the_refusals() -> void:
	var s := X.site("quartz")
	var w: SimWorld = s.w
	check_eq(w.preview_command(home(s.b, s.unit)), "", "the floor it stands on")
	do_cmd(w, 0, home(s.b, s.unit))
	check_eq([int(s.unit.home13), int(s.unit.home13_floor)], [int(s.b.id), int(s.floor.id)], "kept with the machine")
	check_eq(w.preview_command(home(s.b, s.unit)), "This is already its home.", "twice")
	check_eq(w.preview_command(home(s.b, {"id": 999999})), "Choose a carrier.", "no such unit")
	check(w.preview_command(home(s.b, s.unit, {"issuer": 1})) != "", "not for the other side")
	for def in ["a_g13_cask", "a_g13_ejector"]:
		var m: Dictionary = X.machine(w, s.b, S.add_floor(w, s.b), def)
		check_eq(w.preview_command(home(s.b, m)), "", def)
	(s.floor.vehicles as Array).erase(s.unit)
	check_eq(w.preview_command(home(s.b, s.unit)), "Choose a carrier.", "it left the bunker")


func test_the_order_does_not_end_the_work_and_a_stop_sends_it_home() -> void:
	var s := _away()
	var w: SimWorld = s.w
	do_cmd(w, 0, home(s.b, s.unit))   # the floor of the find is its home now
	check(X.at_work(s), "it works on: %s" % str(s.find.job))
	check_eq(int(s.unit.home13_floor), int(s.floor.id), "the new home")
	s.unit.home13_floor = int(s.home.id)
	do_cmd(w, 0, X.stop(s))
	check(X.until(w, func(): return rests(s.b, s.unit) and on_floor(s.b, s.unit) == int(s.home.id), 2000) >= 0, "home again: B%d %s" % [on_floor(s.b, s.unit), str(s.unit.get("uorder", {}))])
	var bays: Array = SimWorld.FullFloor13.bay_points(s.home)
	check(bays.any(func(p): return (p as Vector2).distance_to(s.unit.ufp) < 0.6), "in a bay: %s of %s" % [str(s.unit.ufp), str(bays)])


func test_it_goes_home_when_the_find_is_empty_also_after_loading_a_save() -> void:
	var s := _away()
	s.find.left = 8
	var w := S.reloaded(s.w)
	var b: Dictionary = w.entities[int(s.b.id)]
	var unit: Dictionary = Finds13.Floor11.find_unit(b, int(s.unit.id))
	check(X.until(w, func(): return rests(b, unit) and on_floor(b, unit) == int(s.home.id), 2600) >= 0, "home: B%d %s" % [on_floor(b, unit), str(unit.get("uorder", {}))])
	check_eq(String(w.sys_state.finds13.finds[int(s.find.id)].state), "worked_out", "after the last load")


func test_without_a_home_or_a_free_bay_it_stays() -> void:
	for how in ["none", "other bunker", "full", "raid", "refit"]:
		var s := _away()
		match how:
			"none": s.unit.erase("home13_floor")
			"other bunker": s.unit.home13 = 999999
			"full":
				for i in 2:
					X.machine(s.w, s.b, s.home, "a_g13_cask")
			"refit": s.home.room = {"id": s.w._new_id(), "type": "storage", "remaining_ticks": 0, "up13": {"type": "storage", "phase": "dig", "ticks": 5000, "total": 9000, "paid": {}, "owner": 0, "reason": ""}}
			"raid": s.home.raid = {"owner": 1, "strength": 1, "pressure": 0, "opens_at": s.w.tick + 100000}
		do_cmd(s.w, 0, X.stop(s))
		S.run(s.w, 60)
		check(X.near(s) and rests(s.b, s.unit), "%s: it stands where it stopped: %s" % [how, str(s.unit.ufp)])


## Review R3-2: no bay was free at home when the work ended. It tries again, also after a save, until it is home or gets another order.
func test_it_goes_home_as_soon_as_a_bay_is_free() -> void:
	for order in [false, true]:
		var s := _away()
		var w: SimWorld = s.w
		var others: Array = range(2).map(func(_i): return X.machine(w, s.b, s.home, "a_g13_cask"))
		do_cmd(w, 0, X.stop(s))
		S.run(w, 60)
		check(X.near(s) and rests(s.b, s.unit), "it waits where it stopped")
		if order:
			do_cmd(w, 0, S.cmd(s.b, "understrike_order", {"floor_id": int(s.floor.id), "order": "stop", "bunker_unit_ids": [int(s.unit.id)]}))
		w = S.reloaded(w)
		var b: Dictionary = w.entities[int(s.b.id)]
		var unit: Dictionary = Finds13.Floor11.find_unit(b, int(s.unit.id))
		for floor in b.understrike_floors:
			floor.vehicles = floor.get("vehicles", []).filter(func(v): return int(v.id) != int(others[0].id))
		if order:
			S.run(w, 600)
			check(rests(b, unit) and on_floor(b, unit) == int(s.floor.id), "the player told it to stop: it stays")
		else:
			check(X.until(w, func(): return rests(b, unit) and on_floor(b, unit) == int(s.home.id), 2000) >= 0, "home: B%d %s" % [on_floor(b, unit), str(unit.get("uorder", {}))])
			check(not unit.has("home_wait13"), "and it waits no more")


## A machine can stand on a floor without parking bays (a full Storage, a full lab): it leaves it for its work and for its home, but has no home there.
func test_from_a_floor_without_parking_bays() -> void:
	for type in ["storage", "lab"]:
		for goes_home in [true, false]:
			var s := X.site("quartz")
			var w: SimWorld = s.w
			var what := "%s, %s" % [type, "home" if goes_home else "no home"]
			var bare: Dictionary = s.store
			if type == "lab":
				bare = S.add_floor(w, s.b)
				bare.room = {"id": w._new_id(), "type": "utility", "remaining_ticks": 0, "full13": "lab"}
			else:
				bare.room.full13 = "storage"
			check_eq(SimWorld.FullFloor13.bay_points(bare), [], "%s: no bays" % what)
			s.home = S.add_floor(w, s.b)
			if goes_home:   # it gets its home where it is parked, as the player does it
				(s.floor.vehicles as Array).erase(s.unit)
				s.unit = X.machine(w, s.b, s.home, String(C6.MACHINES.quartz))
				do_cmd(w, 0, home(s.b, s.unit))
			for floor in s.b.understrike_floors:
				floor.get("vehicles", []).erase(s.unit)
			bare.vehicles = bare.get("vehicles", []) + [s.unit]
			s.unit.ufp = SimWorld.FullFloor13.FloorTypes13.TYPES[type].landing
			S.run(w, 5)
			check_eq(w.preview_command(home(s.b, s.unit)), "B%d has no parking bays: drive the machine to the floor that will be its home first." % (s.b.understrike_floors.find(bare) + 1), "%s: no home there" % what)
			do_cmd(w, 0, X.work(s))
			if not check(X.until(w, func(): return X.at_work(s), 3000) >= 0, "%s: at work: %s %s" % [what, str(s.find.job), str(s.unit.get("uorder", {}))]):
				continue
			S.run(w, 200)
			do_cmd(w, 0, X.stop(s))
			if goes_home:
				check(X.until(w, func(): return rests(s.b, s.unit) and on_floor(s.b, s.unit) == int(s.home.id), 2500) >= 0, "%s: B%d" % [what, on_floor(s.b, s.unit)])
			else:
				S.run(w, 60)
				check(X.near(s) and rests(s.b, s.unit), "%s: it stays where it stopped" % what)


func test_the_next_order_of_the_player_comes_first() -> void:
	var s := _away()
	do_cmd(s.w, 0, S.cmd(s.b, "understrike_order", {"floor_id": int(s.floor.id), "order": "move", "bunker_unit_ids": [int(s.unit.id)], "target_x": 6.0, "target_y": 5.0}))
	S.run(s.w, 600)
	check_eq([on_floor(s.b, s.unit), s.find.job], [int(s.floor.id), {}], "where the player sent it, not home")


func test_a_truck_that_stops_hauling_drives_to_its_home_floor() -> void:
	var s := Sp.yard_scene()
	var w: SimWorld = s.w
	do_cmd(w, 0, S.cmd(s.b, "spoil13_auto", {"on": false}))
	var unit := Sp.truck(s, 2)
	var far: Dictionary = s.b.understrike_floors[2]
	do_cmd(w, 0, home(s.b, unit))
	Sp.heap(s, 0)
	do_cmd(w, 0, Sp.haul(s, unit))
	check(Sp.until(s, func(): return on_floor(s.b, unit) != int(far.id) and Sp.phase(s, unit) == "load", 2000) >= 0, "it left to load: %s" % str(Sp.trip(s, unit)))
	do_cmd(w, 0, home(s.b, unit))
	check(not Sp.trip(s, unit).is_empty(), "a new home does not stop it")
	unit.home13_floor = int(far.id)
	do_cmd(w, 0, Sp.haul(s, unit, {"on": false}))
	check(Sp.until(s, func(): return rests(s.b, unit) and on_floor(s.b, unit) == int(far.id), 2000) >= 0, "home: B%d %s" % [on_floor(s.b, unit), str(unit.get("uorder", {}))])
