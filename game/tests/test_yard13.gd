extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05d, the terminal hall: vehicles between the main lift and the bays, two trays a bay, transfer tables, the terminal lift, orders to bays and tables, losses, power, saves,
## random play. After every tick: count_check and Stock13.check, every vehicle exactly once, nobody on a track outside an underpass, no two in one place, nobody jumps.


const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const P = preload("res://sim/systems/yard_plan13.gd")
var Yard: GDScript = Maglev13.Yard13

const NOT_VALID := "This order is not valid."
const HALF := 460       # half the width of the widest vehicle a train takes

var keep: Array = []    # ids of units that must be there exactly once on every tick
var last := {}          # unit id -> [tick, its place in the hall]
var most := 0           # vehicles seen in the hall at once
var longest := 0        # ticks somebody waited in a lane
var still := {}         # actor id -> [how it stood a tick ago, ticks since, ticks of these without a word]
var stood := [0, ""]     # the longest anybody stood in a hall that works, and what he said he waits for


# ---------------------------------------------------------------- the fixture
func _mag(overrides := {}) -> SimWorld:
	keep = []
	last = {}
	most = 0
	longest = 0
	still = {}
	stood = [0, ""]
	return _world({"maglev13": true, "victory": "endless"}.merged(overrides, true))


func _dig(w: SimWorld, e: Dictionary) -> Dictionary:
	var depth: int = (e.understrike_floors as Array).size() + 1
	e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
	e.understrike_floors[-1].vehicles = []
	return e.understrike_floors[-1]


## `more`: empty floors above the terminal (two bays each).
func _terminal(w: SimWorld, e: Dictionary, more := 0) -> Dictionary:
	for i in more:
		_dig(w, e)
	_dig(w, e)                                                     # never short of bays by accident
	_dig(w, e).room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0, "full13": "workshop"}   # four bays on one floor: a load needs that
	var T: Dictionary = Maglev13.build_now(w, e, _dig(w, e))
	check(bool(T.get("hall", false)), "the hall is on in every terminal")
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


## Terminals in a row, joined by whole track: [w, [bunkers], [links]].
func _row(lengths: Array, more := 0, overrides := {}) -> Array:
	var w := _mag(overrides)
	var bs := _bunkers(w, lengths.size() + 1)
	for e in bs:
		_terminal(w, e, more)
	var lids: Array = []
	for i in lengths.size():
		lids.append(_maglev(w, bs[i], bs[i + 1], int(lengths[i])))
	return [w, bs, lids]


func _T(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.terminal(w, int(e.id))


func _mtrain(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	var id := Mag.add(w, int(e.id), cars)
	check(id >= 0, "a track for the new train")
	return w.sys_state.rail13.trains.get(id, {})


func _order(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _send(from: Dictionary, to: Dictionary, load: Dictionary) -> Dictionary:
	return _order("maglev13_send", from, {"to": int(to.id), "load": load})


func _act(t: Dictionary, act: String) -> Dictionary:
	return {"type": "maglev13_order", "issuer": 0, "train_id": int(t.id), "act": act}


func _table(e: Dictionary, table: String, car: Variant, to: String) -> Dictionary:
	return _order("maglev13_table", e, {"table": table, "car": car, "to": to})


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	var was := w.state_hash()
	check_eq(w.preview_command(cmd), text, what)
	check_eq(w.state_hash(), was, what + ": a look changes nothing")
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


func _parks(w: SimWorld, e: Dictionary, defs: Array) -> Array:
	var out: Array = []
	for i in defs.size():
		out.append(int(_park(w, e, defs[i], [0, 1, 2, 3, 4, 5, 6][i / 2]).id))
	keep.append_array(out)
	return out


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	check(done.call(), "%s within %d ticks" % [what, n])
	return evs


func _all_on_floors(e: Dictionary, ids: Array) -> Callable:
	return func(): return ids.all(func(id): return _on_floor(e, id) >= 0 and not Floor11.in_cabin(e, id) and _on_floor(e, id) < (e.understrike_floors as Array).size() - 1)


func _actor_of(T: Dictionary, unit_id: int) -> Dictionary:
	for id in T.actors:
		if int(T.actors[id].unit.get("id", -1)) == unit_id or int(T.actors[id].get("ride", {}).get("id", -1)) == unit_id:
			return T.actors[id]
	return {}


func _check_books(w: SimWorld) -> void:
	super(w)
	if first_error != "":
		return
	var tracks: Array = ["A1", "A2", "BY", "H1", "H2"].map(func(t): return P.track_rect(t))
	for bid in w.sys_state.maglev13.terminals:
		var T: Dictionary = w.sys_state.maglev13.terminals[bid]
		var here: Array = Yard.rows(w, T).filter(func(r): return r.kind == "vehicle")
		most = maxi(most, here.size())
		for i in here.size():
			var r: Dictionary = here[i]
			var p: Array = r.at
			var x: Dictionary = T.actors[r.id]
			if last.has(r.unit_id) and int(last[r.unit_id][0]) == w.tick - 1 and int(last[r.unit_id][2]) == int(bid):
				var q: Array = last[r.unit_id][1]
				if Vector2(p[0] - q[0], p[1] - q[1]).length() > float(Yard.SPEED[1]) + 2.0:
					first_error = "tick %d: %d jumps from %s to %s (%s)" % [w.tick, r.unit_id, q, p, r]
			last[r.unit_id] = [w.tick, p, int(bid)]
			if int(r.deck) == 0 and p[2] > -1625 and tracks.any(func(t): return p[0] > t[0] - HALF and p[0] < t[2] + HALF and p[1] > t[1] - HALF and p[1] < t[3] + HALF):
				first_error = "tick %d: %d stands on a track at %s" % [w.tick, r.unit_id, p]
			if String(r.goal) != "" and not bool(r.riding):
				longest = maxi(longest, w.tick - int(x.since))
			for j in range(i + 1, here.size()):
				var o: Array = here[j].at
				if absi(p[2] - o[2]) < 1150 and int(r.raised) == int(here[j].raised) and Vector2(p[0] - o[0], p[1] - o[1]).length() < 2.0 * HALF:
					first_error = "tick %d: %s and %s in one place" % [w.tick, r, here[j]]
		_check_standing(w, T)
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


## Whoever stands in the hall says what he waits for.
func _check_standing(w: SimWorld, T: Dictionary) -> void:
	for id in T.actors:
		var x: Dictionary = T.actors[id]
		var how: Array = [x.get("at", ""), x.get("len", 0), x.get("dist", 0), x.get("deck", 0), x.get("rest", 0), T.lift.t if int(T.lift.load) == int(id) else 0, x.get("ride", {}).is_empty()]
		if not still.has(id) or still[id][0] != how or not x.get("ride", {}).is_empty() or Maglev13.shut(w, T) != "" or Maglev13.power_error(w, T) != "":
			still[id] = [how, 0, 0]
			continue
		still[id][1] += 1
		still[id][2] = int(still[id][2]) + 1 if String(x.wait) == "" else 0
		if int(still[id][1]) > int(stood[0]):
			stood = [still[id][1], x.wait]
		if int(still[id][2]) > 2 * Yard.ASK:
			first_error = "tick %d: %s stands for %d ticks, the last %d without a word why" % [w.tick, x, still[id][1], still[id][2]]


func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


# ---------------------------------------------------------------- through the hall
func test_a_vehicle_goes_through_the_hall() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var id: int = _parks(w, a, ["ifv"])[0]
	var t := _mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": [id]}), "send")
	var began := w.tick
	_until(w, "in the hall", 900, func(): return not _actor_of(_T(w, a), id).is_empty() and _actor_of(_T(w, a), id).ride.is_empty())
	var x := _actor_of(_T(w, a), id)
	check_eq([x.kind, x.at, String(x.goal).contains(":in:"), int(x.train), x.unit.has("uorder"), x.unit.has("ufp")], ["vehicle", "LM", true, int(t.id), false, false], "it came by the main lift and has a tray")
	var under := false
	while _actor_of(_T(w, a), id) == x and w.tick < began + 3000:
		_run(w, 1)
		under = under or (not x.has("gone") and int(Yard.pose(_T(w, a), x)[2]) == -1625)
	check(under, "it passed the tracks in the underpass")
	check_eq(Trains13.vehicles_of(t).map(func(u): return int(u.id)), [id], "aboard")
	print("one vehicle aboard after %d ticks" % (w.tick - began))
	_until(w, "off the train", 3000, func(): return not _actor_of(_T(w, b), id).is_empty())
	check(not _actor_of(_T(w, b), id).unit.has(Trains13.BOARD_KEY), "off the train it is marked for no train")
	var evs := _until(w, "in the other bunker", 3000, _all_on_floors(b, [id]))
	var unit := Floor11.find_unit(b, id)
	check(not unit.has(Trains13.BOARD_KEY), "no mark is left on it")
	check_eq(_count(evs, "Mag13Raised"), 0, "a bay was free: it did not go up")
	_run(w, 400)
	check_eq([_T(w, a).actors, _T(w, a).lanes, _T(w, b).actors, _T(w, b).lanes], [{}, {}, {}, {}], "both halls are empty")
	check_eq([t.state, int(t.at)], ["idle", int(a.id)], "the train is home")
	print("there after %d ticks" % (w.tick - began - 400))
	_books_ok()


func test_a_full_train_at_six_bays_at_once() -> void:
	var f := _row([20], 3)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var ids := _parks(w, a, ["ifv", "a_apc", "logistics_truck", "logistics_truck"])
	_fill(w, a, "ore", 400)
	_fill(w, a, "timber", 300)                                     # with the ore more than the supply car takes: the bulk car gets the rest
	var men: Array = Understrike.bunked_infantry(a).map(func(u): return int(u.id)).slice(0, 4)
	var t := _mtrain(w, a, ["mag_vehicle", "mag_vehicle", "mag_vehicle", "mag_supply", "mag_bulk", "mag_troop"])
	check_eq(t.berth, "A2", "three vehicle cars: track A2")
	if not _ok(w, _send(a, b, {"vehicles": ids, "goods": {"ore": 400, "timber": 300}, "squads": men}), "send a full train"):
		return
	var began := w.tick
	var bays := {}
	_run(w, 9000, func():
		for k in _T(w, a).bays:
			if not _T(w, a).bays[k].job.is_empty():
				bays[k] = true
		return String(t.leg) == "dest")
	check_eq(bays.keys().size(), 6, "six bays in work: %s" % str(bays.keys()))
	check_eq(Trains13.vehicles_of(t).size(), ids.size() + men.size(), "all are aboard, nobody was left (%d ticks)" % (w.tick - began))
	_until(w, "all in the other bunker", 9000, _all_on_floors(b, ids))
	print("full train: %d ticks there, most in a hall %d, longest wait in a lane %d" % [w.tick - began, most, longest])
	_books_ok()


func test_three_cars_of_vehicles_need_no_common_floor() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	for i in 2:
		_park(w, b, "a_recon_car", b.understrike_floors.find(b.understrike_floors.filter(func(x): return String(x.get("room", {}).get("full13", "")) == "workshop")[0]))
	var ids := _parks(w, a, ["ifv", "a_apc", "ifv", "a_apc", "ifv"])
	var t := _mtrain(w, a, ["mag_vehicle", "mag_vehicle", "mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": ids}), "five vehicles, no floor with five free bays")
	_until(w, "all in bays", 12000, _all_on_floors(b, ids))
	check_eq(_T(w, b).actors, {}, "nobody is left in the hall")
	check(_until(w, "home", 4000, func(): return String(t.state) == "idle") != null, "the train is free again")
	_books_ok()


func test_soldiers_walk_to_the_platform_and_back() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var men: Array = Understrike.bunked_infantry(a).map(func(u): return int(u.id)).slice(0, 3)
	check_eq(men.size(), 3, "three soldiers")
	var t := _mtrain(w, a, ["mag_troop"])
	_ok(w, _send(a, b, {"squads": men}), "send")
	var walked := {}
	_run(w, 5000, func():
		for e in [a, b]:
			for r in Yard.rows(w, _T(w, e)):
				if r.kind == "squad" and r.at != Yard.P.place("stairs").at:
					walked[int(e.id)] = maxi(int(walked.get(int(e.id), 0)), int(r.count))
		for id in men:
			var n: int = [a, b].map(func(e): return Understrike.bunked_infantry(e).filter(func(u): return int(u.id) == id).size()).reduce(func(x, y): return x + y, 0)
			n += Rail13.riders(w).filter(func(r): return int(r.unit.id) == id).size()
			if n != 1:
				first_error = "tick %d: soldier %d is there %d times" % [w.tick, id, n]
		return men.all(func(id): return Understrike.bunked_infantry(b).any(func(u): return int(u.id) == id)))
	check_eq(walked, {int(a.id): 3, int(b.id): 3}, "they walked together in both halls")
	check(men.all(func(id): return Understrike.bunked_infantry(b).any(func(u): return int(u.id) == id)), "they rest in the other bunker")
	check(Trains13.vehicles_of(t).is_empty(), "the train is empty")
	_books_ok()


func test_what_is_too_big_goes_by_road() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var def := "mbt"
	for id in Maglev13.Yard13.Content13.CARRY_MEASURED:
		if absf((Maglev13.Yard13.Content13.CARRY_MEASURED[id] as Vector3).y - 4.0) < 0.05:
			def = String(id)
			break
	var tank := _park(w, a, def, 0)
	_mtrain(w, a, ["mag_vehicle"])
	var why := w.preview_command(_send(a, f[1][1], {"vehicles": [int(tank.id)]}))
	check(why.begins_with(C9.TOO_WIDE) and why.contains("4.0 m wide") and why.contains("3.7 m"), "%s: %s" % [def, why])
	check_eq(rejected_reason(do_cmd(w, 0, _send(a, f[1][1], {"vehicles": [int(tank.id)]}))), why, "refused")
	_run(w, 100)
	check_eq(_on_floor(a, int(tank.id)), 0, "it stays in its bay")
	_books_ok()


func test_two_short_ones_share_a_car_and_a_long_one_does_not() -> void:
	var f := _row([16], 1)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var ids := _parks(w, a, ["ifv", "a_apc", "logistics_truck"])
	var t := _mtrain(w, a, ["mag_vehicle", "mag_vehicle"])
	_ok(w, _send(a, f[1][1], {"vehicles": ids}), "send three")
	_until(w, "loaded", 6000, func(): return String(t.leg) == "dest")
	var sizes: Array = t.cars.slice(1).map(func(c): return c.units.map(func(u): return String(u.def)))
	sizes.sort_custom(func(p, q): return p.size() > q.size())
	check_eq([sizes[0].size(), sizes[1]], [2, ["logistics_truck"]], "two in one car, the 9.7 m truck alone")
	_until(w, "a car is being emptied", 6000, func(): return not _emptied(_T(w, f[1][1])).is_empty())
	var T: Dictionary = _T(w, f[1][1]).duplicate(true)            # with both trays of its bay taken nobody is let off
	var bay := _emptied(T)
	for n in Yard.P.trays(bay, "out"):
		T.lanes[Yard.P.place(n).block] = -7
	Yard._hold_bays(w, T)
	check_eq(T.bays[bay].hold, Yard.CLEAR, "no tray is free: the next one stays aboard")
	T.lanes = {}
	Yard._hold_bays(w, T)
	check_eq(T.bays[bay].hold, "", "a tray is free again")
	_until(w, "there", 6000, _all_on_floors(f[1][1], ids))
	_books_ok()


## The bay where a car's first vehicle is about to get off, "" = none.
func _emptied(T: Dictionary) -> String:
	for b in T.bays:
		var job: Dictionary = T.bays[b].job
		if String(job.get("what", "")) == "vehicle" and String(job.dir) == "out" and int(job.done) == 0 and String(T.bays[b].hold) == "":
			return b
	return ""


func test_a_long_one_comes_down_only_when_both_trays_of_its_bay_are_free() -> void:
	var f := _row([16], 1)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var ids := _parks(w, a, ["ifv", "a_apc", "logistics_truck"])
	_mtrain(w, a, ["mag_vehicle", "mag_vehicle"])
	_ok(w, _send(a, f[1][1], {"vehicles": ids}), "send three")
	_until(w, "the truck waits at the main lift", 4000, func(): return Floor11.waiting_for_lift(a, ids[2]) and Yard._calls(w, _T(w, a)).has(ids[2]))
	for taken in [-1, 0, 1]:
		var c := _saved(w)
		var e: Dictionary = c.entities[int(a.id)]
		var T := _T(c, e)
		var call: Array = Yard._calls(c, T)[ids[2]]
		T.main_after = 0
		T.lanes = {}
		T.actors = {}
		e.erase("understrike_transfer")
		if taken >= 0:
			T.lanes[Yard.P.place(Yard.P.trays(String(call[0]), "in")[taken]).block] = -7
		check_eq(Yard._come_down(c, T, e, Floor11.find_unit(e, ids[2]), call), taken < 0, "tray taken: %d" % taken)
	_books_ok()


func test_the_hall_and_the_main_lift_leave_room_for_others() -> void:
	var f := _row([16], 3)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var id: int = _parks(w, a, ["ifv"])[0]
	_mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": [id]}), "send")
	_until(w, "on the landing of the other hall", 6000, func(): return String(_actor_of(_T(w, b), id).get("at", "")) == "LM" and _actor_of(_T(w, b), id).ride.is_empty())
	for blocked in [false, true]:                                  # somebody stands where the cabin would set it down
		var c := _saved(w)
		var e: Dictionary = c.entities[int(b.id)]
		var x := _actor_of(_T(c, e), id)
		var to: Dictionary = Understrike._floor(e, int(x.reserve.floor_id))
		if blocked:
			_park(c, e, "a_recon_car", (e.understrike_floors as Array).find(to)).ufp = Floor11.lift_at(to)
		check_eq(Yard._go_up(c, _T(c, e), x), not blocked, "blocked: %s" % blocked)
		if blocked:
			continue
		check(not Yard._cabin_free(c, _T(c, e), e), "its own ride")
	var car := _park(w, a, "a_recon_car", 4)                       # one of the player's rides: its cabin is not taken from it
	_ok(w, {"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(car.id)], "order": "move", "floor_id": int(a.understrike_floors[5].id), "target_x": 9.0, "target_y": 4.0}, "a move of the player's")
	check(Yard._cabin_free(w, _T(w, a), a), "the cabin stands")
	_until(w, "it rides", 1500, func(): return Floor11.in_cabin(a, int(car.id)))
	check(not Yard._cabin_free(w, _T(w, a), a), "somebody else's ride")
	var d := _saved(w)
	var h: Dictionary = d.entities[int(a.id)]
	h.understrike_transfer_queue = [{"id": -7}, {"id": -8}]                        # two others stand in its queue: each gets its turn before the hall's next one
	Yard._start_ride(d, _T(d, h), h, {}, Floor11.find_unit(h, int(car.id)), int(h.understrike_floors[0].id), int(h.understrike_floors[1].id))
	d.tick += int(h.understrike_transfer.total)
	h.erase("understrike_transfer")
	h.erase("understrike_transfer_queue")
	check(not Yard._cabin_free(d, _T(d, h), h), "after the ride the others come first")
	d.tick += 4
	check(Yard._cabin_free(d, _T(d, h), h), "then it is the hall's turn again")
	_books_ok()


func test_doors_first_and_one_from_the_hall_first() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var id: int = _parks(w, a, ["ifv"])[0]
	_mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, f[1][1], {"vehicles": [id]}), "send")
	_until(w, "called", 900, func(): return Yard._calls(w, _T(w, a)).has(id) and not (Floor11.find_unit(a, id).get("uorder", {}) as Dictionary).is_empty())
	for first in [false, true]:                                    # one that has to go up waits in the hall: nobody is called down before it
		var c := _saved(w)
		var e: Dictionary = c.entities[int(a.id)]
		var T := _T(c, e)
		var unit := Floor11.find_unit(e, id)
		unit.erase("uorder")
		if first:
			T.actors[-7] = {"id": -7, "kind": "vehicle", "unit": {}, "units": [], "at": "uen", "goal": "LM", "train": -1, "since": 0}
		Yard._fetch(c, T, Yard._calls(c, T))
		check_eq(unit.has("uorder"), not first, "one from the hall first: %s" % first)
	_until(w, "on its tray", 3000, _moment(w, a, id, "tray"))
	var T := _T(w, a).duplicate(true)
	var x := _actor_of(T, id)
	var bay: Dictionary = T.bays[x.to_bay]
	bay.merge({"open": true, "hold": ""}, true)
	bay.job = {"train": int(x.train), "dir": "in", "total": 100, "left": 101 - C9.BAY_OPEN}
	check(not Yard._serving(T, x), "the doors are still opening: the tray stays")
	bay.job.left = 100 - C9.BAY_OPEN
	check(Yard._serving(T, x), "the doors are open")
	_books_ok()


func test_a_goal_is_booked_against_all_that_are_under_way() -> void:
	var w: SimWorld = _row([16])[0]
	var bays: Array = _T(w, w.entities[int(w.sys_state.maglev13.terminals.keys()[0])]).bays.keys()
	var goals: Array = bays.map(func(b): return Yard.P.trays(b, "in")).reduce(func(p, q): return p + q, [])
	check(goals.size() >= 7, "%d trays" % goals.size())
	for n in [6, 7]:
		var T := {"lanes": {}, "actors": {}}
		for i in n:
			T.actors[i] = {"id": i, "kind": "vehicle", "unit": {}, "at": "LM", "goal": goals[i]}
		T.actors[90] = {"id": 90, "kind": "vehicle", "unit": {}, "at": "LM", "goal": ""}
		check(not Yard._set_goal(T, T.actors[90], goals[0]), "%d are under way, one of them to this very tray" % n)
		check_eq(T.actors[90].wait, "Waiting for a free place ahead." if n == 6 else "Waiting: seven vehicles are under way in the hall.", "%d under way" % n)


# ---------------------------------------------------------------- stops
func test_called_off_they_go_back_to_a_bay() -> void:
	for moment in ["lift", "lane", "tray", "deck"]:
		var f := _row([16], 1)
		var w: SimWorld = f[0]
		var a: Dictionary = f[1][0]
		var ids := _parks(w, a, ["ifv", "a_apc"])
		var t := _mtrain(w, a, ["mag_vehicle"])
		_ok(w, _send(a, f[1][1], {"vehicles": ids}), "send")
		_until(w, moment, 3000, _moment(w, a, ids[0], moment))
		_ok(w, _act(t, "recall"), "recall (%s)" % moment)
		var trays: Array = []
		_until(w, "back in bays (%s)" % moment, 6000, func():
			if String(_actor_of(_T(w, a), ids[0]).get("at", "")).contains(":"):
				trays.append(w.tick)
			return _all_on_floors(a, ids).call() and Trains13.vehicles_of(t).is_empty() and String(t.state) == "idle")
		_run(w, 100)
		check_eq([_T(w, a).actors, _T(w, a).lanes], [{}, {}], "the hall is empty (%s)" % moment)
		if moment == "lift":
			check_eq(trays, [], "called off in the cabin, it goes up again from the landing and visits no tray")
		_books_ok()


## The first vehicle of a train is in the lift's cabin, in a lane, on its tray, on its car's deck.
func _moment(w: SimWorld, e: Dictionary, id: int, moment: String) -> Callable:
	return func():
		var T := _T(w, e)
		if T.is_empty():
			return false
		var x := _actor_of(T, id)
		match moment:
			"queue": return not (Floor11.find_unit(e, id).get("uorder", {}) as Dictionary).is_empty()   # called: on its way to the lift
			"lift": return not x.is_empty() and not x.ride.is_empty()
			"lane": return not x.is_empty() and int(x.len) > 0 and String(x.at) == "uen"
			"tray": return not x.is_empty() and String(x.at).contains(":in:")
			"deck": return not x.is_empty() and int(x.deck) > 5
		return false


func test_a_train_that_must_go_early_keeps_what_is_aboard() -> void:
	var f := _row([16], 1)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var ids := _parks(w, a, ["ifv", "a_apc"])
	var t := _mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": ids}), "send two")
	_until(w, "one aboard", 4000, func(): return Trains13.vehicles_of(t).size() == 1)
	var first := int(Trains13.vehicles_of(t)[0].id)
	var other: int = ids[1] if first == ids[0] else ids[0]
	if w.preview_command(_act(t, "go")) == "":
		_ok(w, _act(t, "go"), "go now")
	else:
		t.job.limit = w.tick                                       # its time is up
	_until(w, "the first there, the other back in a bay", 6000, func(): return _all_on_floors(b, [first]).call() and _all_on_floors(a, [other]).call())
	_books_ok()


func test_without_power_and_under_attack_it_stops_and_goes_on_by_itself() -> void:
	for moment in ["lift", "lane", "tray", "deck"]:
		for how in ["power", "raid"]:
			var f := _row([16])
			var w: SimWorld = f[0]
			var a: Dictionary = f[1][0]
			var id: int = _parks(w, a, ["ifv"])[0]
			var t := _mtrain(w, a, ["mag_vehicle"])
			_ok(w, _send(a, f[1][1], {"vehicles": [id]}), "send")
			_until(w, moment, 3000, _moment(w, a, id, moment))
			var floor: Dictionary = Maglev13.floor_of(w, _T(w, a))
			if how == "power":
				floor.room.cut13 = true
			else:
				floor.occupied_by = 1
			var was: Array = Yard.pose(_T(w, a), _actor_of(_T(w, a), id))
			if moment == "deck" or how == "raid" and moment != "lift":
				_run(w, 60)
				check_eq(Yard.pose(_T(w, a), _actor_of(_T(w, a), id)), was, "%s, %s: it stands from the first tick" % [moment, how])
			_run(w, 1400)                                          # without power it still drives to its tray by itself
			var x := _actor_of(_T(w, a), id)
			var name := "%s, %s" % [moment, how]
			if not check(not x.is_empty() and Trains13.vehicles_of(t).is_empty(), name + ": it is still in the hall"):
				continue
			check_eq(x.wait == "" , false, "%s: it says why (%s)" % [name, x.wait])
			var at: Array = Yard.pose(_T(w, a), x)
			_run(w, 50)
			check_eq(Yard.pose(_T(w, a), x), at, name + ": it stands")
			floor.room.erase("cut13")
			floor.erase("occupied_by")
			_until(w, name + ": there", 4000, _all_on_floors(f[1][1], [id]))
			_books_ok()


func test_no_bay_left_it_goes_up_by_the_terminal_lift() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var id: int = _parks(w, a, ["ifv"])[0]
	var t := _mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": [id]}), "send")
	_until(w, "aboard", 3000, func(): return Trains13.vehicles_of(t).size() == 1)
	_until(w, "off the train", 3000, func(): return not _actor_of(_T(w, b), id).is_empty())
	Rail13.free_bays(w, t, int(t.id))
	Rail13.free_bays(w, _actor_of(_T(w, b), id), int(_actor_of(_T(w, b), id).id))   # the bay it holds itself is lost to it as well
	for i in (b.understrike_floors as Array).size() - 1:
		for k in SimWorld.FullFloor13.bays(b.understrike_floors[i]):
			_park(w, b, "a_recon_car", i)
	_T(w, b).lift.on = false
	_run(w, 1500)
	check(String(_actor_of(_T(w, b), id).get("wait", "")).contains("no free vehicle bay"), "switched off: it waits (%s)" % str(_actor_of(_T(w, b), id)))
	_T(w, b).lift.on = true
	var stands: Array = Yard.pose(_T(w, b), _actor_of(_T(w, b), id))
	for i in 2 * Yard.ASK:
		_run(w, 1)
		if String(_actor_of(_T(w, b), id).goal) != "":
			check(w.tick - int(_actor_of(_T(w, b), id).since) <= 1, "its waiting in the lanes begins now, not 1500 ticks ago (%d)" % (w.tick - int(_actor_of(_T(w, b), id).since)))
	check(Yard.pose(_T(w, b), _actor_of(_T(w, b), id)) != stands, "the lift is on again: it sets off at once")
	check_eq(_actor_of(_T(w, b), id).goal, "LT", "it drives to the terminal lift")
	_T(w, b).lift.on = false                                       # switched off while it is on its way
	_until(w, "on the terminal lift", 2000, func(): return String(_actor_of(_T(w, b), id).get("at", "")) == "LT")
	_run(w, 100)
	check_eq([int(_T(w, b).lift.t), int(_T(w, b).lift.load), _actor_of(_T(w, b), id).wait], [0, -1, "The terminal lift is switched off."], "it does not rise")
	_T(w, b).lift.on = true
	var evs := _until(w, "on the surface", 3000, func(): return w.entities.has(id))
	var up := evs.filter(func(e): return e.type == "Mag13Raised")
	check_eq(up.map(func(e): return [e.owners, int(e.building_id), int(e.unit_id)]), [[[0], int(b.id), id]], "Mag13Raised")
	check(Vector2(w.entities[id].pos).distance_to(b.pos) < 12.0, "beside its bunker")
	for i in 600:
		var high := int(_T(w, b).lift.t)
		_run(w, 1)
		if high - int(_T(w, b).lift.t) != (1 if high > 0 else 0):
			check(false, "the empty lift goes down one step a tick, not from %d to %d" % [high, int(_T(w, b).lift.t)])
			break
	check_eq([int(_T(w, b).lift.t), int(_T(w, b).lift.load), _T(w, b).lanes], [0, -1, {}], "the lift is down again")
	_books_ok()


func test_the_main_lift_serves_others_too() -> void:
	var f := _row([16], 3)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var ids := _parks(w, a, ["ifv", "ifv", "a_apc", "a_apc"])
	var t := _mtrain(w, a, ["mag_vehicle", "mag_vehicle"])
	var own := _park(w, a, "a_recon_car", 4)
	_ok(w, _send(a, f[1][1], {"vehicles": ids}), "send four")
	_until(w, "the first rides", 2000, func(): return not _T(w, a).actors.is_empty())
	_ok(w, {"type": "understrike_order", "issuer": 0, "building_id": int(a.id), "bunker_unit_ids": [int(own.id)], "order": "move", "floor_id": int(a.understrike_floors[5].id), "target_x": 9.0, "target_y": 4.0}, "a move of the player's")
	_until(w, "it got its ride before the train was full", 4000, func(): return _on_floor(a, int(own.id)) == 5 and not Floor11.in_cabin(a, int(own.id)))
	check(String(t.leg) == "source", "the train is still loading")
	_until(w, "all four aboard", 6000, func(): return String(t.leg) == "dest")
	check_eq(Trains13.vehicles_of(t).size(), 4, "nobody was left")
	_books_ok()


# ---------------------------------------------------------------- bays
func test_a_bay_shuts_when_its_car_is_done() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	_fill(w, a, "ore", 400)
	var t := _mtrain(w, a, ["mag_supply"])
	_ok(w, _send(a, f[1][1], {"goods": {"ore": 300}}), "send")
	_until(w, "a bay in work", 200, func(): return String(t.state) == "loading")
	var bay := "%s:2" % t.berth
	var T := _T(w, a)
	check(not T.bays[bay].job.is_empty(), "bay 2 works")
	_ok(w, _order("maglev13_bay", a, {"bay": bay, "open": false}), "shut it")
	check_eq([bool(T.bays[bay].open), Yard.bay_note(T, bay)], [true, "A car is being served: the bay shuts when it is done."], "not yet")
	_until(w, "loaded all the same", 300, func(): return String(t.leg) == "dest")
	_run(w, 2)
	check_eq([bool(T.bays[bay].open), Yard.bay_note(T, bay), int(t.cars[1].goods.ore)], [false, "", 300], "now it is shut")
	_until(w, "home", 2500, func(): return String(t.state) == "idle")
	_ok(w, _send(a, f[1][1], {"goods": {"ore": 100}}), "again")
	_run(w, 200)
	check_eq([t.state, t.reason], ["loading", "Bay %s is shut." % bay], "it waits, with the reason")
	_ok(w, _order("maglev13_bay", a, {"bay": bay, "open": true}), "open it")
	_until(w, "loaded", 300, func(): return String(t.leg) == "dest")
	for bad in [["bay", "A3:1", "Choose a bay of this terminal."], ["bay", 7, NOT_VALID], ["bay", null, NOT_VALID], ["bay", ["A1:0"], NOT_VALID], ["open", 1, NOT_VALID], ["open", "yes", NOT_VALID], ["open", null, NOT_VALID]]:
		_refused(w, _order("maglev13_bay", a, {"bay": bay, "open": true}.merged({bad[0]: bad[1]}, true)), bad[2], "bay order with %s" % str(bad))
	_books_ok()


func test_arms_swing_out_and_back_without_a_jump() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	_fill(w, a, "ore", 300)
	var t := _mtrain(w, a, ["mag_supply"])
	_ok(w, _send(a, f[1][1], {"goods": {"ore": 300}}), "send")
	var was := 0
	var top := 0
	for i in 400:
		_run(w, 1)
		var row: Dictionary = Yard.machines(w, _T(w, a)).bays.filter(func(r): return r.id == "%s:2" % (t.berth if String(t.berth) != "" else "A1"))[0]
		check(absi(int(row.arm) - was) <= 1, "one step a tick")
		was = int(row.arm)
		top = maxi(top, was)
	check_eq([top, was], [C9.BAY_OPEN, 0], "all the way out, and back at rest")
	_books_ok()


func test_nobody_left_to_run_the_cranes() -> void:
	var times: Array = []
	for empty in [false, true]:
		var f := _row([12], 0, {"civil13": true})
		var w: SimWorld = f[0]
		var a: Dictionary = f[1][0]
		_fill(w, a, "ore", 400)
		_run(w, 5)
		var rec: Dictionary = SimWorld.People13.record(w, int(a.id))
		check(not rec.is_empty() and SimWorld.People13.Xeno.place_total(rec) > 0, "people live there")
		check_eq(Yard.crew_note(w, _T(w, a)), "", "no note")
		if empty:
			rec.cohorts = {}
			check_eq(Yard.crew_note(w, _T(w, a)), "Nobody is left in %s: its cranes work at half speed." % Rail13.name_of(w, int(a.id)), "the note")
		var t := _mtrain(w, a, ["mag_supply"])
		_ok(w, _send(a, f[1][1], {"goods": {"ore": 400}}), "send")
		_until(w, "at work", 100, func(): return String(t.state) == "loading")
		var n := 0
		while String(t.leg) == "source" and n < 1500:
			w.step()
			n += 1
		times.append(n)
	check(times[1] > times[0] * 17 / 10 and times[1] < times[0] * 23 / 10, "about twice as long: %s" % str(times))


# ---------------------------------------------------------------- tables
func test_a_car_to_the_siding_and_back() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var t := _mtrain(w, a, ["mag_supply", "mag_troop", "mag_bulk"])
	var T := _T(w, a)
	check_eq(t.berth, "A1", "on A1")
	var line: Array = t.cars.map(func(c): return c.type)
	var hp := int(t.max_hp)
	t.hp = hp - 150
	var at := line.find("mag_troop") - 1
	_ok(w, _table(a, "T1", at, "siding"), "cut the troop car off")
	check_eq([t.cars.size(), int(t.max_hp), int(t.hp), T.tables.T1.car.get("type", "")], [3, hp - 400, hp - 550, "mag_troop"], "it is on the table, the damage stays on the train")
	var other: SimWorld = null
	var way := -1
	var steps := {"siding": 0, "back": 0}
	for part in ["siding", "track"]:
		if part == "track":
			_ok(w, _table(a, "T1", 0, "track"), "and back")
		way = int(Yard.machines(w, T).tables[0].way)               # an order takes a tick itself
		for i in 2 * C9.TABLE_TICKS:
			if i % 48 == 20:
				other = _saved(w)
				for k in 60:
					other.step()
				var twin := _saved(w)
				for k in 60:
					twin.step()
				check_eq(twin.state_hash(), other.state_hash(), "saved at %d of %s" % [i, part])
			_run(w, 1)
			var now := int(Yard.machines(w, T).tables[0].way)
			check(way < 0 or absi(now - way) <= 1, "the table moves one step a tick (%d, %d)" % [way, now])
			way = now
			var there: int = t.cars.filter(func(c): return c.type == "mag_troop").size() + T.siding.H1.size() + (0 if T.tables.T1.car.is_empty() else 1) + int(T.pool.get("mag_troop", 0))
			check_eq(there, 1, "one troop car")
			check(Yard.track_shut(T, "A1") == (T.tables.T1.st != "idle") and not Yard.track_shut(T, "A2"), "track A1 is shut while it moves")
		check_eq([T.tables.T1.st, T.siding.H1.map(func(c): return c.type)], ["idle", ["mag_troop"] if part == "siding" else []], "after the " + part)
	check_eq([t.cars.map(func(c): return c.type), int(t.max_hp)], [line, hp], "the train is as it was")
	check(int(t.hp) >= hp - 150 and int(t.hp) <= hp, "no harder hit than before: %d of %d" % [int(t.hp), hp])
	_books_ok()


func test_without_a_train_the_car_stands_ready() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var T := _T(w, a)
	T.siding.H2 = [Maglev13.new_car("mag_bulk")]
	_ok(w, _table(a, "T2", 0, "track"), "no train there")
	var evs := _run(w, 2 * C9.TABLE_TICKS + 2)
	check_eq([T.pool, T.siding.H2], [{"mag_bulk": 1}, []], "in the terminal")
	check_eq(evs.filter(func(e): return e.type == "Mag13CarMoved").map(func(e): return [e.owners, e.table, e.car, e.to]), [[[0], "T2", "mag_bulk", "terminal"]], "Mag13CarMoved")
	_books_ok()


func test_what_a_table_refuses() -> void:
	var f := _row([30])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var T := _T(w, a)
	_refused(w, _table(a, "T1", 0, "siding"), "No train stands on track A1.", "no train")
	_refused(w, _table(a, "T1", 0, "track"), "Choose a car on siding H1.", "empty siding")
	_refused(w, _table(a, "T3", 0, "track"), "Choose table T1 or T2.", "no such table")
	for bad in [["car", -1], ["car", 1.5], ["car", "0"], ["car", null], ["car", 1.0e30], ["car", NAN], ["to", "north"], ["to", 3], ["table", 1], ["table", null], ["car", [0]]]:
		_refused(w, _table(a, "T1", 0, "siding").merged({bad[0]: bad[1]}, true), NOT_VALID, "table order with %s" % str(bad))
	_fill(w, a, "ore", 400)
	var t := _mtrain(w, a, ["mag_supply", "mag_supply"])
	_refused(w, _table(a, "T1", 5, "siding"), "Choose a car of the train on track A1.", "no such car")
	T.siding.H1 = [Maglev13.new_car("mag_bulk"), Maglev13.new_car("mag_bulk")]
	_refused(w, _table(a, "T1", 0, "siding"), "The siding is full.", "two stand there")
	T.siding.H1 = [Maglev13.new_car("mag_bulk")]
	t.cars[1].goods = {"ore": 5}
	check_eq(Yard.table_error(w, T, "T1", 0, "siding"), "Unload this car first.", "a loaded car")
	t.cars[1].goods = {}
	_ok(w, _table(a, "T1", 0, "siding"), "one goes")
	_refused(w, _table(a, "T1", 0, "track"), "Table T1 is moving: wait until it stands.", "busy")
	_run(w, 200)
	_refused(w, _table(a, "T1", 0, "siding"), "The siding is full.", "full again")
	T.siding.H1.pop_back()
	_refused(w, _table(a, "T1", 0, "siding"), "A train needs one to six cars.", "its last car")
	var phase: Variant = t.mag.get("phase", "")
	t.mag.phase = "out"
	check_eq(Yard.table_error(w, T, "T1", 0, "track"), "A train is coming in on this track.", "a train that moves does not stand there")
	t.mag.phase = phase
	var floor: Dictionary = Maglev13.floor_of(w, T)
	floor.room.cut13 = true
	_refused(w, _table(a, "T1", 0, "track"), "No power in %s." % Rail13.name_of(w, int(a.id)), "no power")
	floor.room.erase("cut13")
	var full := Mag.add(w, int(f[1][1].id), ["mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply"])
	var F := _T(w, f[1][1])
	F.siding.H1 = [Maglev13.new_car("mag_bulk")]
	check_eq(w.sys_state.rail13.trains[full].berth, "A1", "the full one is on A1")
	_refused(w, _table(f[1][1], "T1", 0, "track"), "This train already has six cars.", "a seventh")
	_ok(w, _send(a, f[1][1], {"goods": {"ore": 300}}), "send")
	_refused(w, _table(a, "T1", 0, "track"), "%s is at work: wait until it is done." % t.name, "at work")
	_until(w, "on its way", 900, func(): return int(t.lk) >= 0)
	_run(w, 5)
	var berth := String(t.mag.berth)
	_refused(w, _table(f[1][1], "T1" if berth == "A1" else "T2", 0, "siding"), "A train is coming in on this track.", "booked by one that comes (%s)" % berth)
	_books_ok()


func test_the_other_side_is_refused_and_hears_nothing() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	_mtrain(w, a, ["mag_supply", "mag_supply"])
	for cmd in [_order("maglev13_bay", a, {"bay": "A1:0", "open": false}), _table(a, "T1", 0, "siding")]:
		var theirs: Dictionary = cmd.duplicate(true)
		theirs.issuer = 1
		check(w.preview_command(theirs) != "", "%s by the other side" % cmd.type)
		check(rejected_reason(do_cmd(w, 1, theirs)) != "", "refused")
		w.factions[0].stage = 9
		_refused(w, cmd, C9.NEEDS_STAGE, "below Stage 10")
		w.factions[0].stage = 10
	var evs := do_cmd(w, 0, _table(a, "T1", 0, "siding"))
	evs.append_array(_run(w, 200))
	check(evs.filter(func(e): return String(e.type).begins_with("Mag13")).all(func(e): return e.owners == [0]), "only its owner hears of it")
	check_eq(_count(evs, "Mag13CarMoved"), 1, "once")


# ---------------------------------------------------------------- losses
func test_the_terminal_is_lost_in_every_phase() -> void:
	for how in ["floor", "bunker"]:
		for moment in ["queue", "lift", "lane", "tray", "deck"]:
			var f := _row([16])
			var w: SimWorld = f[0]
			var a: Dictionary = f[1][0]
			var ids := _parks(w, a, ["ifv"])
			var t := _mtrain(w, a, ["mag_vehicle"])
			_ok(w, _send(a, f[1][1], {"vehicles": ids}), "send")
			_until(w, moment, 3000, _moment(w, a, ids[0], moment))
			var in_hall: bool = not _actor_of(_T(w, a), ids[0]).get("unit", {}).is_empty()
			keep = []
			if how == "floor":
				var floor: Dictionary = Maglev13.floor_of(w, _T(w, a))
				Maglev13.lose_terminal(w, int(a.id), 1, "test")
				floor.erase("room")
			else:
				w.destroy(int(a.id), "test", 1)
			_run(w, 900)
			var there: bool = w.entities.has(ids[0]) or (w.entities.has(int(a.id)) and _on_floor(a, ids[0]) >= 0)
			check_eq(there, how == "floor" and not in_hall, "%s, %s: in the hall it dies, on its way it lives" % [moment, how])
			check(not w.sys_state.rail13.trains.has(int(t.id)), "the train went with it")
			check_eq(first_error, "", "%s, %s: the books are right" % [moment, how])


# ---------------------------------------------------------------- saves
func test_saved_in_every_phase_it_goes_on_like_the_match_that_was_not_loaded() -> void:
	var f := _row([16], 1)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var ids := _parks(w, a, ["ifv", "a_apc"])
	_mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": ids}), "send")
	var phases := {}
	for moment in ["queue", "lift", "lane", "tray", "deck"]:
		phases["a " + moment] = _moment(w, a, ids[0], moment)
	phases["off the car"] = func(): return not _actor_of(_T(w, b), ids[0]).is_empty() and int(_actor_of(_T(w, b), ids[0]).get("deck", 0)) in range(3, 17)
	phases["to the lift"] = func(): return String(_actor_of(_T(w, b), ids[0]).get("goal", "")) == "LM"
	phases["up"] = func(): return int(_actor_of(_T(w, b), ids[0]).get("ride", {}).get("id", -1)) == ids[0]
	var seen: Array = []
	var copies: Array = []                                         # [the loaded match, the phase, ticks still to go]
	for i in 9000:
		_run(w, 1)
		for c in copies:
			c[0].step()
			c[2] -= 1
			if int(c[2]) == 0:
				check_eq(c[0].state_hash(), w.state_hash(), "%s: and 80 ticks later" % c[1])
		copies = copies.filter(func(c): return int(c[2]) > 0)
		for p in phases.keys():
			if phases[p].call():
				seen.append(p)
				phases.erase(p)
				var copy := _saved(w)
				check_eq(copy.state_hash(), w.state_hash(), "%s: the same when loaded" % p)
				copies.append([copy, p, 80])
		if phases.is_empty() and copies.is_empty():
			break
	check_eq(phases.keys(), [], "every phase was seen: %s" % str(seen))
	_until(w, "there", 5000, _all_on_floors(b, ids))
	_books_ok()


# ---------------------------------------------------------------- books and random play
func test_check_finds_what_is_wrong() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var T := _T(w, f[1][0])
	check_eq(Yard.check(w, T), [], "all is well")
	var one: Dictionary = Yard._actor(w, T, "vehicle", "nb1")
	var two: Dictionary = Yard._actor(w, T, "vehicle", "nb2")
	check(str(Yard.check(w, T)).contains("carries nobody"), "an actor without a unit")
	for x in [one, two]:
		x.unit = {"id": 9000 + int(x.id), "def": "ifv"}
	check_eq(Yard.check(w, T), [], "two vehicles in two lanes")
	one.goal = "LM"
	one.way = ["nb1", "nb2"]
	two.goal = "LM"
	two.way = ["nb2", "nb3"]
	T.lanes.NB3 = int(one.id)
	check(str(Yard.check(w, T)).contains("wait for each other"), "a circle: %s" % str(Yard.check(w, T)))
	T.lanes.erase("NB3")
	T.lanes.NB2 = int(one.id)
	check(str(Yard.check(w, T)).contains("which is"), "a block that is another's")
	T.lanes.NB2 = int(two.id)
	two.goal = ""                                                  # it stands there for a lift: whoever comes behind waits for that, not for the lanes
	one.since = w.tick - 400
	Yard._drive(w, T, one)
	check_eq([int(one.since), one.wait], [w.tick - 399, "Waiting for the IFV to pass."], "its waiting does not count, and it says for whom")
	two.goal = "LM"
	two.way = ["nb2", "nb3"]
	two.len = 5000
	Yard._drive(w, T, one)
	check_eq(int(one.since), w.tick - 399, "behind one that drives it counts")
	check_eq(Yard.check(w, T), [], "for up to %d ticks" % Yard.STUCK)
	one.since = w.tick - Yard.STUCK - 1
	check(str(Yard.check(w, T)).contains("has waited %d ticks behind %d" % [Yard.STUCK + 1, int(two.id)]), "then it is a fault")
	one.since = w.tick
	two.len = 0
	one.at_bay = "A1:0"
	check(str(Yard.check(w, T)).contains("not on its deck"), "ready, but not on its deck")
	one.at_bay = ""
	T.lift.load = 77
	check(str(Yard.check(w, T)).contains("terminal lift"), "a lift that carries nobody")
	T.lift.load = -1
	T.tables.T1.st = "back"
	T.tables.T1.car = Maglev13.new_car("mag_bulk")
	check(str(Yard.check(w, T)).contains("wrong load"), "a table")


func test_random_play_1() -> void:
	_play(0)


func test_random_play_2() -> void:
	_play(1)


func test_random_play_3() -> void:
	_play(2)


func test_random_play_4() -> void:
	_play(3, true)


func test_random_play_5() -> void:
	_play(4, true)


## `busy`: more vehicles and floors, two trains at two of the bunkers, and the power comes back after 15 s.
func _play(seed_no: int, busy := false) -> void:
	var r := _soak(7300 + seed_no, 6000 if busy else 9000, busy)
	print("soak %d: sent %d, calm after %d, most in a hall %d, longest wait in a lane %d, raised %d, longest stand %s" % [seed_no, r.sent, r.calm, most, longest, r.raised, stood], " refused: ", r.why)
	check_eq(first_error, "", "seed %d: the books" % seed_no)
	check(r.sent >= (10 if busy else 6), "%d loads were sent" % r.sent)
	check(not busy or most >= 3, "%d vehicles at once in one hall" % most)
	check(r.calm >= 0, "seed %d: with no new orders the halls empty themselves: %s" % [seed_no, r.left])
	check(longest <= 900, "nobody waits longer than 45 s in a lane (%d)" % longest)


func _soak(seed_no: int, ticks: int, busy := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var f := _row([14, 22], 4 if busy else 2)
	var w: SimWorld = f[0]
	var bs: Array = f[1]
	var out := {"sent": 0, "calm": -1, "left": "", "raised": 0, "why": {}}
	for e in bs:
		_parks(w, e, ["ifv", "a_apc", "a_recon_car", "ifv"].slice(0, rng.randi_range(3, 4)) + (["logistics_truck", "a_apc", "ifv"] if busy else []))
		if busy and e != bs[1]:
			_mtrain(w, e, ["mag_vehicle", "mag_vehicle"])
		_fill(w, e, "ore", 300)
		_mtrain(w, e, [["mag_vehicle", "mag_vehicle"], ["mag_vehicle", "mag_supply"], ["mag_vehicle", "mag_vehicle", "mag_vehicle"]][rng.randi_range(0, 2)])
	var dark := {}                                                 # bunker id -> the tick its power is back
	for i in ticks:
		for e in bs:
			if int(dark.get(int(e.id), -1)) == i:
				Maglev13.floor_of(w, _T(w, e)).room.erase("cut13")
		if i % (8 if busy else 20) == 4:
			var here: int = rng.randi_range(0, 2)
			var e: Dictionary = bs[here]
			var T := _T(w, e)
			match rng.randi_range(0, 9):
				0, 1, 2, 3, 4:
					var to: Dictionary = bs[(here + rng.randi_range(1, 2)) % 3]
					var ids: Array = []
					for floor in e.understrike_floors:
						for u in floor.get("vehicles", []):
							if ids.size() < 1 + i / 20 % 3 and rng.randi_range(0, 2) > 0:
								ids.append(int(u.id))
					var cmd := _send(e, to, {"vehicles": ids} if rng.randi_range(0, 3) > 0 and not ids.is_empty() else {"goods": {"ore": rng.randi_range(1, 200)}})
					if w.preview_command(cmd) == "":
						do_cmd(w, 0, cmd)
						out.sent += 1
					else:
						out.why[w.preview_command(cmd)] = int(out.why.get(w.preview_command(cmd), 0)) + 1
				5:
					var trains: Array = Mag.ids(w)
					var t: Dictionary = w.sys_state.rail13.trains[trains[rng.randi_range(0, trains.size() - 1)]]
					do_cmd(w, 0, _act(t, ["recall", "hold", "go", "go", "go", "home"][rng.randi_range(0, 5)]))
				6:
					do_cmd(w, 0, _order("maglev13_bay", e, {"bay": P.bays()[rng.randi_range(0, 11)], "open": rng.randi_range(0, 2) > 0}))
				7:
					do_cmd(w, 0, _table(e, ["T1", "T2"][rng.randi_range(0, 1)], rng.randi_range(0, 2), ["siding", "track"][rng.randi_range(0, 1)]))
				8:
					var room: Dictionary = Maglev13.floor_of(w, T).room
					if room.has("cut13"):
						room.erase("cut13")
					else:
						room.cut13 = true
						dark[int(e.id)] = i + 300 if busy else -1
				9:
					T.lift.on = not bool(T.lift.on)
		out.raised += _count(_run(w, 1), "Mag13Raised")
		if first_error != "":
			out.left = _halls(w, bs)
			return out
	for e in bs:                                                   # all is well again: everybody gets home by himself
		Maglev13.floor_of(w, _T(w, e)).room.erase("cut13")
		_T(w, e).lift.on = true
		for b in _T(w, e).bays:
			_T(w, e).bays[b].open = true
			_T(w, e).bays[b].erase("shut")
	for id in Mag.ids(w):
		w.sys_state.rail13.trains[id].hold = false
	for i in 9000:
		_run(w, 1)
		if first_error != "":
			out.left = _halls(w, bs)
			return out
		if bs.all(func(e): return _T(w, e).actors.is_empty()) and Mag.ids(w).all(func(id): return String(w.sys_state.rail13.trains[id].state) == "idle"):
			out.calm = i
			return out
	out.left = _halls(w, bs)
	return out


## For a failure: who is where in the halls, and what the trains do.
func _halls(w: SimWorld, bs: Array) -> String:
	var out := ""
	for e in bs:
		var T := _T(w, e)
		out += "\nhall %d power %s lift %s lanes %s" % [int(e.id), Maglev13.power_error(w, T), T.lift, T.lanes]
		for id in T.actors:
			var x: Dictionary = T.actors[id].duplicate()
			x.unit = x.unit.get("id", -1)
			x.ride = x.get("ride", {}).get("id", -1)
			out += "\n   %s" % str(x)
		for b in T.bays:
			if not T.bays[b].job.is_empty() or T.bays[b].hold != "" or not T.bays[b].open:
				out += "\n   bay %s %s" % [b, T.bays[b]]
	for id in Mag.ids(w):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		out += "\n%s: %s %s at %s berth %s: %s job %s" % [t.name, t.state, t.leg, t.at, t.berth, t.reason, t.job]
	return out


func test_ten_busy_terminals_cost_little() -> void:
	var w := _mag()
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var bs: Array = []
	for ring in range(4, 60):                                      # closer together than _bunkers sets them: ten do not fit otherwise
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if bs.size() < 10 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() and bs.all(func(o): return maxi(absi(cell.x - o.cell.x), absi(cell.y - o.cell.y)) >= 5):
				bs.append(_bunker(w, cell))
	if not check_eq(bs.size(), 10, "ten bunkers"):
		return
	for e in bs:
		_terminal(w, e)
	for i in range(0, 10, 2):
		_maglev(w, bs[i], bs[i + 1], 12)
	for i in bs.size():
		var ids := _parks(w, bs[i], ["ifv"])
		_mtrain(w, bs[i], ["mag_vehicle", "mag_supply"])
		_fill(w, bs[i], "ore", 200)
		_ok(w, _send(bs[i], bs[i + 1 if i % 2 == 0 else i - 1], {"vehicles": ids, "goods": {"ore": 200}}), "send")
	var spent := 0
	var n := 0
	var worst := 0
	for i in 1500:
		w.step()
		if i % 25 != 0:
			continue
		var twin := _saved(w)
		for id in twin.sys_state.maglev13.terminals:
			var T: Dictionary = twin.sys_state.maglev13.terminals[id]
			if T.actors.is_empty():
				continue
			var t0 := Time.get_ticks_usec()
			Yard.step(twin, T)
			var us := Time.get_ticks_usec() - t0
			spent += us
			worst = maxi(worst, us)
			n += 1
	check(n >= 100, "%d busy halls were measured" % n)
	print("YARDCOST %d busy halls: mean %d us, worst %d us a terminal and tick" % [n, spent / maxi(1, n), worst])
	check(spent / maxi(1, n) < 1500, "mean %d us (aim 300, five times that on a full machine)" % (spent / maxi(1, n)))


func test_each_its_own_floor() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var b: Dictionary = f[1][1]
	var T := _T(w, b)
	for i in (b.understrike_floors as Array).size() - 1:            # one bay left on two floors, none on the others
		for k in SimWorld.FullFloor13.bays(b.understrike_floors[i]) - (1 if i in [0, 1] else 0):
			_park(w, b, "a_recon_car", i)
	var three := [9101, 9102, 9103].map(func(i): return {"id": i, "def": "ifv", "hp": 100, "max_hp": 100})
	check_eq([Yard.room_for(w, T, three.slice(0, 2), -1), Yard.room_for(w, T, three, -1)], [true, false], "room for two, not for three")
	var xs: Array = []
	for i in 3:
		var x: Dictionary = Yard._actor(w, T, "vehicle", ["A1:0:out:0", "A1:1:out:0", "A2:0:out:0"][i])
		x.unit = _park(w, f[1][0], "ifv", 0)
		f[1][0].understrike_floors[0].vehicles.erase(x.unit)
		xs.append(x)
	check_eq(xs.map(func(x): return Yard._book_bay(w, T, x)), [true, true, false], "two find a bay; the third goes up")
	check_eq(xs.map(func(x): return Floor11.floor_index(b, int(x.get("reserve", {}).get("floor_id", -1)))), [0, 1, -1], "each on another floor")
	check_eq([Floor11.reserved_bays(b.understrike_floors[0]), Floor11.reserved_bays(b.understrike_floors[1])], [1, 1], "held for them")
	check(not Yard.room_for(w, T, [{"id": 9100, "def": "ifv", "hp": 100, "max_hp": 100}], -1), "and nobody else is promised them")
	b.understrike_floors[0].raid = {}
	check_eq([Yard._book_bay(w, T, xs[0]), Yard._book_bay(w, T, xs[1])], [false, true], "raiders on its floor: the bay is lost, the other keeps his")
	check_eq([xs[0].has("reserve"), Floor11.reserved_bays(b.understrike_floors[0])], [false, 0], "nothing stays held on it")
	b.understrike_floors[0].erase("raid")
	Maglev13.lose_terminal(w, int(b.id), -1, "test")
	check_eq(b.understrike_floors.filter(func(floor): return floor.has("net13_reserved")), [], "the terminal is lost: no bay stays held for those who died")


## LOG-05d: from the car to its floor the bay stays its own; whoever comes meanwhile is told there is none.
func test_a_bay_stays_booked_while_its_vehicle_drives_through_the_hall() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var ids := _parks(w, a, ["ifv", "a_apc"])
	for i in (b.understrike_floors as Array).size() - 1:            # one bay is left in the whole bunker
		for k in SimWorld.FullFloor13.bays(b.understrike_floors[i]) - (1 if i == 1 else 0):
			_park(w, b, "a_recon_car", i)
	var t := _mtrain(w, a, ["mag_vehicle"])
	_mtrain(w, a, ["mag_vehicle"])
	_ok(w, _send(a, b, {"vehicles": [ids[0]]}), "send")
	_until(w, "off the train", 4000, func(): return not _actor_of(_T(w, b), ids[0]).is_empty())
	_until(w, "the train goes home", 600, func(): return String(t.leg) == "home")
	check(t.get("reserve", {}).is_empty(), "the train holds nothing any more")
	var n := 0
	while not _actor_of(_T(w, b), ids[0]).get("unit", {}).is_empty() and n < 3000:
		if Floor11.reserved_bays(b.understrike_floors[1]) != 1 or n % 40 == 0 and w.preview_command(_send(a, b, {"vehicles": [ids[1]]})) != "%s has no free bay for that." % Rail13.name_of(w, int(b.id)):
			check(false, "tick %d of its drive: the bay is not kept" % n)
			return
		_run(w, 1)
		n += 1
	check(n > 100, "it drove %d ticks" % n)
	var evs := _until(w, "in its bay", 2000, _all_on_floors(b, [ids[0]]))
	check_eq([_on_floor(b, ids[0]), _count(evs, "Mag13Raised"), Floor11.reserved_bays(b.understrike_floors[1])], [1, 0, 0], "on that floor, and nothing is held twice")
	_books_ok()
