extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05c: maglev trains. Making them up, loads, running, stopping in the berth, passing, waiting, orders to a train that waits, losses, power, saves, random play.
## After every tick: count_check and Stock13.check, no unit or good lost or doubled, no train faster than allowed, none that jumps.

const SaveSystem = preload("res://sim/save_system.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const NOT_VALID := "This order is not valid."
const YOURS := "Choose a train of yours."
const SUPPLY := ["mag_supply"]
const CARRIER := ["mag_vehicle"]

var last := {}          # train id -> its pose one tick ago
var keep: Array = []    # ids of units that must be there exactly once on every tick


# ---------------------------------------------------------------- the fixture
func _mag(overrides := {}) -> SimWorld:
	last = {}
	keep = []
	return _world({"maglev13": true, "victory": "endless"}.merged(overrides, true))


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


## Terminals in a row, joined by whole track: [w, [bunkers], [links]].
func _row(lengths: Array, overrides := {}) -> Array:
	var w := _mag(overrides)
	var bs := _bunkers(w, lengths.size() + 1)
	for e in bs:
		_terminal(w, e)
	var lids: Array = []
	for i in lengths.size():
		lids.append(_maglev(w, bs[i], bs[i + 1], int(lengths[i])))
	return [w, bs, lids]


func _mtrain(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	var id := Mag.add(w, int(e.id), cars)
	check(id >= 0, "a track for the new train")
	return w.sys_state.rail13.trains.get(id, {})


func _order(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _send(from: Dictionary, to: Dictionary, load: Dictionary, extra := {}) -> Dictionary:
	return _order("maglev13_send", from, {"to": int(to.id), "load": load}.merged(extra, true))


func _act(t: Dictionary, act: String, extra := {}) -> Dictionary:
	return {"type": "maglev13_order", "issuer": 0, "train_id": int(t.id), "act": act}.merged(extra, true)


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	var was := w.state_hash()
	check_eq(w.preview_command(cmd), text, what)
	check_eq(w.state_hash(), was, what + ": a look changes nothing")
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


func _T(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.terminal(w, int(e.id))


func _stock(w: SimWorld, e: Dictionary, key := "ore") -> int:
	return Stock13.stock_of(w, e, key)


func _soldiers(e: Dictionary) -> Array:
	return Understrike.bunked_infantry(e).map(func(u): return int(u.id))


## Milli-tiles from one end of its line: the same scale in the tunnel and in the throat, so that a jump shows.
func _place(w: SimWorld, t: Dictionary) -> Array:
	var p: Dictionary = Trains13.pose(w, t)
	if p.has("link_id"):
		return ["link", int(p.link_id), roundi(float(p.pos) * 1000.0)]
	return ["berth", int(p.bunker), roundi(float(p.way) * 1000.0)]


func _check_books(w: SimWorld) -> void:
	super(w)
	if first_error != "":
		return
	var trains: Dictionary = w.sys_state.rail13.trains
	for id in trains:
		var t: Dictionary = trains[id]
		if String(t.get("kind", "")) != "maglev":
			continue
		var at := _place(w, t)
		var v := int(t.mag.v)
		if last.has(id) and int(last[id][4]) == w.tick - 1:         # do_cmd runs a tick of its own
			var was: Array = last[id]
			var step := 0
			if was[0] == at[0] and was[1] == at[1]:
				step = absi(int(at[2]) - int(was[2]))
			elif at[0] == "berth":                                 # it ran in: the rest of the link, then the throat's end
				step = _to_end(w, was, int(at[1])) + absi(Mag.THROAT - int(at[2]))
			elif was[0] == "berth":                                # it ran out: the throat's end, then the first of the link
				step = absi(Mag.THROAT - int(was[2])) + _to_end(w, at, int(was[1]))
			else:                                                  # through: both ends
				var node := _shared(w, int(was[1]), int(at[1]))
				step = _to_end(w, was, node) + _to_end(w, at, node)
			var end: bool = was[0] == "berth" and (at[0] == "link" or int(at[2]) == Mag.THROAT)   # the throat ends within the tick
			if step > int(C9.SPEED.top) or v != 0 and step != v and not end or absi(v - int(was[3])) > int(C9.SPEED.gain) and v != 0 and int(was[3]) != 0:
				first_error = "tick %d: %s jumps %d, speed %d to %d (%s to %s)" % [w.tick, t.name, step, was[3], v, str(was), str(at)]
		last[id] = at + [v, w.tick]
	for id in last.keys():
		if not trains.has(id):
			last.erase(id)
	if not keep.is_empty():
		var seen := {}
		for id in w.entities:
			seen[int(id)] = 1
			for u in w.entities[id].get("understrike_infantry", []):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
			for floor in w.entities[id].get("understrike_floors", []):
				for u in floor.get("vehicles", []):
					seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
		for id in trains:
			for u in Trains13.vehicles_of(trains[id]):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
		for id in w.sys_state.maglev13.terminals:                  # driving or walking through a hall
			for u in Maglev13.units_in(w.sys_state.maglev13.terminals[id]):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
		for id in keep:
			if int(seen.get(int(id), 0)) != 1:
				first_error = "tick %d: unit %d is there %d times" % [w.tick, int(id), int(seen.get(int(id), 0))]


func _to_end(w: SimWorld, place: Array, node: int) -> int:
	var track: Dictionary = w.sys_state.rail13.tracks.get(int(place[1]), {})
	return 0 if track.is_empty() else (int(place[2]) if int(track.a) == node else int(track.length) * 1000 - int(place[2]))


func _shared(w: SimWorld, one: int, two: int) -> int:
	var a: Dictionary = w.sys_state.rail13.tracks[one]
	var b: Dictionary = w.sys_state.rail13.tracks[two]
	return int(a.a) if int(a.a) in [int(b.a), int(b.b)] else int(a.b)


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	check(done.call(), "%s within %d ticks" % [what, n])
	return evs


func _idle_at(t: Dictionary, e: Dictionary) -> Callable:
	return func(): return String(t.state) == "idle" and int(t.at) == int(e.id) and Mag._docked(t)


## All of them are through the hall: the vehicles on a floor with bays and out of the lift, the soldiers at rest.
func _through(w: SimWorld, e: Dictionary, units: Array) -> Callable:
	return func(): return units.all(func(id):
		var unit := Floor11.find_unit(e, int(id))
		if unit.is_empty():
			return false
		if not Floor11.is_vehicle(e, unit):
			return true
		return not Floor11.in_cabin(e, int(id)) and int(Floor11.floor_of(e, unit).get("id", -1)) != int(_T(w, e).floor_id) and String(unit.get("uorder", {}).get("phase", "")) != "lift")


# ---------------------------------------------------------------- making one up
func test_a_train_is_made_up_for_its_price_and_time() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var was := [int(w.factions[0].credits), int(w.factions[0].stock.ore)]
	var cars := ["mag_supply", "mag_troop"]
	if not _ok(w, _order("maglev13_train", a, {"cars": cars}), "make one up"):
		return
	check_eq([was[0] - int(w.factions[0].credits), was[1] - int(w.factions[0].stock.ore)], [1200, 480], "800/320 for the nose, 200/80 a car")
	check_eq(_T(w, a).jobs.map(func(j): return [j.what, int(j.total), j.cars]), [["train", 720, cars]], "400 ticks and 160 a car")
	var evs := _until(w, "the train", 730, func(): return not Mag.ids(w).is_empty())
	check(w.tick >= 719, "not before its time (%d)" % w.tick)
	var made := evs.filter(func(e): return e.type == "Mag13TrainMade")
	check_eq(made.map(func(e): return [e.owners, int(e.building_id)]), [[[0], int(a.id)]], "Mag13TrainMade")
	var t: Dictionary = w.sys_state.rail13.trains[Mag.ids(w)[0]]
	check_eq([t.cars.map(func(c): return c.type), int(t.hp), int(t.home), int(t.at), t.berth, t.state], [["mag_nose", "mag_troop", "mag_supply"], 1900, int(a.id), int(a.id), t.mag.berth, "idle"], "its record")
	check_eq(int(_T(w, a).berths[t.berth]), int(t.id), "its track is taken")
	var ports: Dictionary = Maglev13.page(w, 0).trains[0]
	check_eq([ports.cars, ports.state, ports.at, ports.home], [["mag_troop", "mag_supply"], "idle", int(a.id), int(a.id)], "on the page")
	_books_ok()


func test_what_stands_in_the_terminal_is_not_bought_again() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	_T(w, a).pool = {"mag_supply": 2, "mag_troop": 1}
	var was := int(w.factions[0].credits)
	_ok(w, _order("maglev13_train", a, {"cars": ["mag_supply", "mag_bulk", "mag_supply"]}), "make one up")
	check_eq(was - int(w.factions[0].credits), 1000, "the nose and the bulk car")
	check_eq(_T(w, a).pool, {"mag_troop": 1}, "the two supply cars are taken")
	check_eq(int(_T(w, a).jobs[0].total), 400 + 160 + 2 * Mag.MAKE_TICKS, "and are only put on")


func test_who_may_not_make_one_up() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	for row in [[[], "A train needs one to six cars."], [["mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply"], "A train needs one to six cars."],
			[["mag_nose"], "Choose maglev cars for the train."], [["freight"], "Choose maglev cars for the train."], [["mag_wyvern", "mag_wyvern"], "A train takes one aircraft car: only one bay has the crane."],
			[["mag_wyvern"], "The air wing is not on in this match."]]:
		_refused(w, _order("maglev13_train", a, {"cars": row[0]}), row[1], str(row[0]))
	for bad in [5, "mag_supply", {}, [3], [null], ["mag_supply", 2.5]]:
		_refused(w, _order("maglev13_train", a, {"cars": bad}), NOT_VALID, "cars %s" % str(bad))
	_mtrain(w, a, SUPPLY)
	_ok(w, _order("maglev13_train", a, {"cars": SUPPLY}), "the second")
	_refused(w, _order("maglev13_train", a, {"cars": SUPPLY}), "This terminal already keeps two trains.", "the third: one is being made up")
	w.factions[0].credits = 0
	check(w.preview_command(_order("maglev13_train", f[1][1], {"cars": SUPPLY})) != "", "no money")
	check_eq(_T(w, f[1][1]).jobs, [], "nothing begun")
	var third: SimWorld = _row([12], {"airwing13": true})[0]
	var e: Dictionary = third.entities[int(_sorted(third.sys_state.maglev13.terminals)[0])]
	_mtrain(third, e, ["mag_wyvern"])
	_refused(third, _order("maglev13_train", e, {"cars": ["mag_wyvern", "mag_supply"]}), "This terminal already keeps a train with an aircraft car: only track A1 has the crane.", "a second crane train")


func _sorted(d: Dictionary) -> Array:
	return Rail13.sorted(d)


func test_layouts() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	for i in 6:
		_ok(w, _order("maglev13_layout", a, {"name": " Mix %d " % i, "cars": ["mag_supply", "mag_troop"]}), "layout %d" % i)
	_refused(w, _order("maglev13_layout", a, {"name": "Seven", "cars": SUPPLY}), "You can keep six train layouts.", "a seventh")
	_ok(w, _order("maglev13_layout", a, {"name": "Mix 2", "cars": CARRIER}), "a known name is written over")
	check_eq(Maglev13.page(w, 0).layouts.map(func(l): return l.name), ["Mix 0", "Mix 1", "Mix 2", "Mix 3", "Mix 4", "Mix 5"], "six, in order")
	check_eq(Maglev13.page(w, 0).layouts[2].cars, CARRIER, "the new cars")
	check_eq(Maglev13.page(w, 1).layouts, [], "the other side sees none")
	_ok(w, _order("maglev13_layout", a, {"name": "Mix 0", "drop": true}), "drop")
	_refused(w, _order("maglev13_layout", a, {"name": "Mix 0", "drop": true}), "You have no layout of that name.", "gone")
	_refused(w, _order("maglev13_layout", a, {"name": "  ", "cars": SUPPLY}), "Give the layout a name of up to 24 letters.", "no name")
	_refused(w, _order("maglev13_layout", a, {"name": "x".repeat(25), "cars": SUPPLY}), "Give the layout a name of up to 24 letters.", "a long one")
	_refused(w, _order("maglev13_layout", a, {"name": "New"}), NOT_VALID, "no cars")
	_refused(w, _order("maglev13_layout", a, {"name": "New", "cars": []}), "A train needs one to six cars.", "an empty train")


# ---------------------------------------------------------------- one trip
func test_goods_go_there_and_the_train_comes_home() -> void:
	var f := _row([20])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 400)
	var t := _mtrain(w, a, SUPPLY)
	if not _ok(w, _send(a, b, {"goods": {"ore": 300}}), "send 300 ore"):
		return
	var evs := _until(w, "home again", 2500, _idle_at(t, a))
	check_eq([_stock(w, a), _stock(w, b)], [100, 300], "the ore is there")
	for name in ["Network13ShipmentStarted", "Network13ShipmentLoaded", "Network13ShipmentDelivered"]:
		check_eq(_count(evs, name), 1 if name != "Network13ShipmentStarted" else 0, name)   # Started came with the order
	check_eq(evs.filter(func(e): return e.type in ["Mag13Left", "Mag13Arrived", "Mag13BayDone"]).map(func(e): return e.type), ["Mag13BayDone", "Mag13Left", "Mag13Arrived", "Mag13BayDone", "Mag13Left", "Mag13Arrived"], "in this order")
	check(evs.filter(func(e): return String(e.type).begins_with("Mag13")).all(func(e): return e.owners == [0]), "only its owner hears of it")
	check((w.sys_state.network13.get("shipments", {}) as Dictionary).values().filter(func(s): return int(s.owner) == 0).is_empty(), "the shipment is closed")
	_books_ok()


## One that changes tracks has given its old track back already and may still stand on it: nobody runs in before it is gone.
func test_a_track_given_back_is_not_clear_while_a_train_stands_on_it() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var one := _mtrain(w, f[1][0], SUPPLY)
	var two := _mtrain(w, f[1][0], SUPPLY)
	var bunker := int(f[1][0].id)
	_T(w, f[1][0]).berths[one.berth] = -1
	check_eq([Mag._clear_berth(w, two, bunker, one.berth), Mag._clear_berth(w, one, bunker, one.berth)], [false, true], "not for the other, for itself it is")
	one.berth = "BY"
	check(Mag._clear_berth(w, two, bunker, "A1") or Mag._clear_berth(w, two, bunker, "A2"), "gone: it is clear")


## Whatever a link measures: _check_books sees every jump at its ends, in the throat and where a train goes through.
func test_no_jump_at_the_ends_of_links_of_any_length() -> void:
	for lengths in [[7, 9, 10], [11, 13, 8], [17, 21, 6]]:
		var f := _row(lengths)
		var w: SimWorld = f[0]
		_fill(w, f[1][0], "ore", 100)
		var t := _mtrain(w, f[1][0], SUPPLY)
		_ok(w, _send(f[1][0], f[1][3], {"goods": {"ore": 100}}), "through all of %s" % str(lengths))
		_until(w, "home again", 3000, _idle_at(t, f[1][0]))
		check_eq(_stock(w, f[1][3]), 100, "it was there")
		_books_ok()


## It crept to the very end of the link and may run in now: it goes on in the same tick, at the speed it shows.
func test_one_that_stands_at_the_end_of_the_link_runs_in_at_once() -> void:
	var f := _row([14])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "send")
	var to := func(): return absi((14000 if int(t.dir) > 0 else 0) - int(t.pos))
	_until(w, "just before the end, its switches thrown", 1500, func(): return int(t.lk) >= 0 and String(t.leg) == "dest" and to.call() < 700)
	t.pos = 14000 if int(t.dir) > 0 else 0
	t.mag.v = 11
	Mag._in_link(w, t)
	check_eq([t.mag.phase, Mag.THROAT - int(t.mag.way)], ["in", int(t.mag.v)], "in the throat, as far as it is fast")
	check(int(t.mag.v) >= 11, "%d milli-tiles a tick" % int(t.mag.v))


## What is sent is what lies there; and the last ore of a side, all of it on the train, finds its place in Storage: it is not counted as still on its way.
func test_the_last_ore_of_a_side_arrives_in_storage() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	w.factions[0].stock.ore = 100
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 900}}), "send more than there is")
	check_eq(t.job.goods, {"ore": 100}, "only what lies there is on the list")
	_until(w, "home again", 2500, _idle_at(t, f[1][0]))
	check_eq([_stock(w, f[1][0]), _stock(w, f[1][1]), int(w.factions[0].stock.ore)], [0, 100, 100], "all of it is stored there")
	_books_ok()


func test_it_speeds_up_brakes_and_stops_in_its_berth() -> void:
	var f := _row([90])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "send")
	_until(w, "under way", 300, func(): return int(t.lk) >= 0)
	check_eq([int(t.mag.v) >= 200, int(t.mag.v) <= 240], [true, true], "it enters the tunnel at the throat's speed (%d)" % int(t.mag.v))
	var top := 0
	var from := w.tick
	while int(t.lk) >= 0 and w.tick < from + 600:
		_run(w, 1)
		top = maxi(top, int(t.mag.v))
	check_eq(top, int(C9.SPEED.top), "top speed")
	check(absi(w.tick - from - MagPlan13.trip_ticks(90000, C9.SPEED)) <= 4, "the trip takes what the plan says: %d, %d" % [w.tick - from, MagPlan13.trip_ticks(90000, C9.SPEED)])
	check_eq([t.mag.phase, int(t.at)], ["in", int(f[1][1].id)], "in the throat")
	var slowed := true
	while String(t.mag.phase) == "in":
		var v := int(t.mag.v)
		_run(w, 1)
		slowed = slowed and int(t.mag.v) <= v
	check(slowed, "it only slows down now")
	check_eq([int(t.mag.way), int(t.mag.v), t.berth], [0, 0, t.mag.berth], "exactly in its berth")
	check_eq(Mag.THROAT, MagPlan13.brake_way(int(C9.SPEED.end), 0, C9.SPEED) + int(C9.SPEED.end), "the throat is as long as it needs to stop")
	_books_ok()


func test_vehicles_and_soldiers_ride_and_get_off() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var ifv := _park(w, a, "ifv", 0)
	var men := _soldiers(a).slice(0, 4)
	keep = [int(ifv.id)] + men
	check(men.size() > 0, "soldiers rest there")
	var t := _mtrain(w, a, ["mag_vehicle", "mag_troop"])
	if not _ok(w, _send(a, b, {"vehicles": [int(ifv.id)], "squads": men}), "send"):
		return
	check_eq(int(ifv.get(Trains13.BOARD_KEY, -1)), int(t.id), "it waits for its train")
	var evs := _until(w, "home again", 2500, _idle_at(t, a))
	_until(w, "the IFV and the soldiers are through the other hall", 1500, _through(w, b, [int(ifv.id)] + men))
	check_eq(_on_floor(b, int(ifv.id)) >= 0, true, "the IFV stands in the other bunker")
	check(men.all(func(id): return _soldiers(b).has(id)), "so do the soldiers")
	check_eq([_T(w, a).actors, _T(w, b).actors], [{}, {}], "nobody is left in the halls")
	check(not Floor11.find_unit(b, int(ifv.id)).has(Trains13.BOARD_KEY), "no mark is left on it")
	check_eq(evs.filter(func(e): return e.type == "Mag13BayDone").size(), 4, "two bays at each end")
	check_eq(int(t.mag.prio), MagPlan13.RANKS.size() - 1, "its rank is gone")
	_ok(w, {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(b.id), "vehicle_id": int(ifv.id), "to_bunker": int(a.id), "by": "maglev"}, "and back by the vehicle's own order")
	_until(w, "back", 3000, _through(w, a, [int(ifv.id)]))
	_books_ok()


# B1 of slice 4: a load that is sent while no train stands there is fetched, not forgotten when the train arrives.
func test_a_train_from_elsewhere_fetches_the_load() -> void:
	var f := _row([14, 14])
	var w: SimWorld = f[0]
	var ifv := _park(w, f[1][2], "ifv", 0)
	keep = [int(ifv.id)]
	_fill(w, f[1][2], "ore", 100)
	var t := _mtrain(w, f[1][0], ["mag_vehicle", "mag_supply"])
	if not _ok(w, _send(f[1][2], f[1][1], {"vehicles": [int(ifv.id)], "goods": {"ore": 100}}), "send from the far end"):
		return
	_until(w, "home again", 4000, _idle_at(t, f[1][0]))
	_until(w, "it is through the hall", 1500, _through(w, f[1][1], [int(ifv.id)]))
	check_eq([_on_floor(f[1][1], int(ifv.id)) >= 0, _stock(w, f[1][1])], [true, 100], "both were fetched and brought")
	_books_ok()


func test_one_vehicle_by_the_quickest_way() -> void:
	var f := _row([40])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var one := _park(w, a, "ifv", 0)
	var two := _park(w, a, "ifv", 0)
	keep = [int(one.id), int(two.id)]
	var t := _mtrain(w, a, ["mag_vehicle", "mag_vehicle"])
	var cmd := func(unit, by): return _order("network13_send_vehicle", a, {"vehicle_id": int(unit.id), "to_bunker": int(b.id)}.merged({"by": by} if by != "" else {}))
	t.hold = true
	_refused(w, cmd.call(one, "maglev"), "You have no maglev train: make one up first.", "none is free")
	t.hold = false
	_ok(w, cmd.call(one, "maglev"), "asked for by name")
	check_eq([t.leg, t.job.ids], ["source", [int(one.id)]], "the train takes it")
	_ok(w, cmd.call(two, "maglev"), "a second one joins the same train")
	check_eq([t.job.ids, int(two.get(Trains13.BOARD_KEY, -1))], [[int(one.id), int(two.id)], int(t.id)], "one trip for both")
	_until(w, "both there, the train home", 2500, _idle_at(t, a))
	_until(w, "both are through the hall", 1500, _through(w, b, keep))
	check_eq([_on_floor(b, int(one.id)) >= 0, _on_floor(b, int(two.id)) >= 0], [true, true], "both are there")
	# without a way named the train is taken only when it is sooner than the road
	var short := _row([6])
	w = short[0]
	keep = []
	_mtrain(w, short[1][0], CARRIER)
	var unit := _park(w, short[1][0], "ifv", 0)
	_ok(w, _order("network13_send_vehicle", short[1][0], {"vehicle_id": int(unit.id), "to_bunker": int(short[1][1].id)}), "six tiles")
	check(not unit.has(Trains13.BOARD_KEY), "it drives: the road is sooner")
	_books_ok()


func test_what_may_not_be_sent() -> void:
	var f := _row([12, 12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var ore := {"goods": {"ore": 50}}
	_fill(w, a, "ore", 100)
	_refused(w, _send(a, b, ore), "You have no maglev train: make one up first.", "no train")
	var t := _mtrain(w, a, SUPPLY)
	_refused(w, _send(a, b, {}), "Choose something to send.", "nothing")
	for bad in [{"gold": 1}, {"goods": 4}, {"goods": {"ore": 0}}, {"goods": {"ore": -5}}, {"goods": {"ore": 1.5}}, {"goods": {"ore": "9"}}, {"goods": {"ore": NAN}}, {"goods": {"ore": INF}}, {"goods": {4: 4}}, {4: 4},
			{"vehicles": 3}, {"vehicles": ["x"]}, {"vehicles": [1, 1]}, {"vehicles": [1.5]}, {"squads": [null]}, {"squads": {}}, {"crafts": [[]]}]:
		_refused(w, _send(a, b, bad), NOT_VALID, "load %s" % str(bad))
	for to in [int(a.id), 99999, -1, int(w.buildings_of(0, "hq")[0].id), int(w.buildings_of(1, "hq")[0].id)]:
		_refused(w, _order("maglev13_send", a, {"to": to, "load": ore}), "Choose another bunker of yours as the destination.", "to %d" % to)
	_refused(w, _order("maglev13_send", a, {"to": 1.5, "load": ore}), NOT_VALID, "half a bunker")
	_refused(w, _send(a, b, {"goods": {"gold": 5}}), "Choose a stored good.", "an unknown good")
	_refused(w, _send(a, b, {"goods": {"timber": 5}}), "Only 0 timber is stored here.", "none here")
	_refused(w, _send(a, b, {"vehicles": [int(t.id)]}), "Choose vehicles that stand in this bunker.", "a train is no vehicle")
	_refused(w, _send(a, b, {"squads": [int(t.id)]}), "Choose soldiers who rest in this bunker.", "nor a soldier")
	_refused(w, _send(a, b, {"crafts": [4]}), "The air wing is not on in this match.", "no air wing")
	var mbt := _park(w, a, "mbt", 0)
	check(w.preview_command(_send(a, b, {"vehicles": [int(mbt.id)]})).begins_with("That vehicle is too wide for a car: send it by road."), "a main battle tank")
	var ifv := _park(w, a, "ifv", 0)
	_refused(w, _send(a, b, {"vehicles": [int(ifv.id)]}), "No free train has the cars for that: choose the cars with the order.", "no carrier car")
	_refused(w, _send(a, b, {"vehicles": [int(ifv.id)]}, {"cars": SUPPLY}), "These cars do not take that load.", "the wrong cars chosen")
	Rail13.cut_track(w, f[2][0], [5], "test")
	_refused(w, _send(a, b, ore), "%s: the line is cut." % Rail13.name_of(w, int(b.id)), "cut")
	_relay(w, f[2][0])
	w.sys_state.rail13.tracks.erase(f[2][1])
	_refused(w, _send(a, f[1][2], ore), "No maglev link leads to %s." % Rail13.name_of(w, int(f[1][2].id)), "no track")
	_ok(w, _send(a, b, ore), "and a good one")
	_run(w, 5)
	var said := w.preview_command(_send(a, b, ore))
	check(said.begins_with("No free train: the next one is back in ") and said.ends_with(" s."), said)
	_books_ok()


func test_the_other_side_is_refused_and_sees_nothing() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var t := _mtrain(w, f[1][0], SUPPLY)
	w.factions[1].stage = 10
	var none: String = w.preview_command(_act(t, "hold", {"issuer": 1}))
	check(none != "" and none == w.preview_command(_act({"id": 424242}, "hold", {"issuer": 1})), "a side without a bunker: %s" % none)
	var hq: Dictionary = w.buildings_of(1, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 6):
		if w.buildings_of(1, Understrike.ENTRANCE).is_empty() and Construction.placement_error(w, 1, Understrike.ENTRANCE, cell).is_empty():
			_bunker(w, cell, 1)
	_fill(w, f[1][0], "ore", 50)
	var theirs: Dictionary = w.buildings_of(1, Understrike.ENTRANCE)[0]
	_terminal(w, theirs)
	_refused(w, _send(f[1][0], theirs, {"goods": {"ore": 5}}), "Choose another bunker of yours as the destination.", "to a terminal of the other side")
	for act in ["hold", "go", "recall", "home", "scrap"]:
		_refused(w, _act(t, act, {"issuer": 1, "to": int(f[1][1].id)}), YOURS, act)
		_refused(w, _act({"id": 424242}, act, {"issuer": 1, "to": int(f[1][1].id)}), YOURS, act + " to a train that is not")
	for cmd in [_order("maglev13_train", f[1][0], {"cars": SUPPLY}), _send(f[1][0], f[1][1], {"goods": {"ore": 5}})]:
		var real := w.preview_command(cmd.merged({"issuer": 1}, true))
		check_eq(real, w.preview_command(cmd.merged({"issuer": 1, "building_id": 424242}, true)), "%s: the same words as for no bunker at all" % cmd.type)
		check(real != "" and not real.contains(Rail13.name_of(w, int(f[1][0].id))), real)
	check_eq(Maglev13.page(w, 1).trains, [], "no trains on its page")
	for bad in [null, "3", 1.5, [], {}]:
		check(w.preview_command({"type": "maglev13_order", "issuer": 0, "train_id": bad, "act": "hold"}) in [NOT_VALID, YOURS], "train %s" % str(bad))
	_refused(w, _act(t, "dance"), NOT_VALID, "an unknown act")
	check_eq(w.preview_command({"type": "rail13_order", "issuer": 0, "train_id": int(t.id), "order": "scrap"}), "", "rail's own order words reach it")


func test_cars_are_changed_for_the_load() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var ifv := _park(w, a, "ifv", 0)
	keep = [int(ifv.id)]
	var t := _mtrain(w, a, ["mag_supply", "mag_troop"])
	_T(w, a).pool = {"mag_vehicle": 1}
	_ok(w, _send(a, f[1][1], {"vehicles": [int(ifv.id)]}), "the terminal has a carrier car")
	check_eq([t.cars.map(func(c): return c.type), _T(w, a).pool, int(t.hp)], [["mag_nose", "mag_vehicle"], {"mag_supply": 1, "mag_troop": 1}, 1500], "changed, the others stay here")
	_until(w, "home again", 3000, _idle_at(t, a))
	_until(w, "brought", 1500, _through(w, f[1][1], keep))
	_fill(w, a, "fuel", 100)
	var was := int(w.factions[0].credits)
	_ok(w, _send(a, f[1][1], {"goods": {"fuel": 100}}, {"cars": ["mag_fuel", "mag_supply"]}), "own choice of cars")
	check_eq(was - int(w.factions[0].credits), 200, "the tank car is bought")
	check_eq(_T(w, a).pool, {"mag_troop": 1, "mag_vehicle": 1}, "the supply car came out of the terminal")
	_until(w, "home again", 3000, _idle_at(t, a))
	check_eq(_stock(w, f[1][1], "fuel"), 100, "the fuel is there")
	_books_ok()


# ---------------------------------------------------------------- passing and waiting
func test_a_through_train_takes_the_by_pass_and_does_not_stop() -> void:
	var f := _row([30, 30])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var one := _mtrain(w, f[1][1], SUPPLY)
	var two := _mtrain(w, f[1][1], SUPPLY)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][2], {"goods": {"ore": 100}}), "through the middle, where both platforms are taken")
	_until(w, "in the first link", 300, func(): return int(t.lk) == int(f[2][0]))
	check_eq([int(_T(w, f[1][1]).berths.BY), t.mag.reserve.get(int(f[1][1].id))], [int(t.id), "BY"], "the by-pass is booked")
	var slow := 9999
	var evs: Array = []
	while int(t.lk) >= 0:
		evs.append_array(_run(w, 1))
		if int(t.lk) >= 0 and (int(t.lk) == int(f[2][1]) or int(t.pos) > 15000 or int(t.dir) < 0 and int(t.pos) < 15000):
			slow = mini(slow, int(t.mag.v))
	check(slow >= int(C9.SPEED.end) - int(C9.SPEED.gain), "it never went slower than the throat allows: %d" % slow)
	check_eq([_count(evs, "Mag13Arrived"), int(_T(w, f[1][1]).berths.BY)], [0, -1], "it did not stop, and the by-pass is free again")
	check_eq([one.state, two.state, one.berth, two.berth], ["idle", "idle", "A1", "A2"], "the two never moved")
	_until(w, "home again", 3000, _idle_at(t, f[1][0]))
	_books_ok()


func test_two_trains_one_line() -> void:
	var f := _row([30])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	_fill(w, f[1][1], "ore", 100)
	var one := _mtrain(w, f[1][0], SUPPLY)
	var two := _mtrain(w, f[1][1], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 50}}), "there")
	_ok(w, _send(f[1][1], f[1][0], {"goods": {"ore": 70}}), "and back")
	var together := 0
	var waited := ""
	for i in 3000:
		_run(w, 1)
		together += 1 if int(one.lk) >= 0 and int(two.lk) >= 0 else 0
		if String(two.state) == "wait" and String(two.reason) != "":
			waited = String(two.reason)
		if _idle_at(one, f[1][0]).call() and _idle_at(two, f[1][1]).call():
			break
	check_eq(together, 0, "never two in one link")
	check_eq(waited, "Waiting: %s is in the tunnel." % one.name if waited.contains("tunnel") else waited, "it says why it waits: %s" % waited)
	check(waited != "", "the second waited")
	check_eq([_stock(w, f[1][0]), _stock(w, f[1][1])], [120, 80], "both loads are there")
	_books_ok()


func test_a_full_terminal_makes_room() -> void:
	var f := _row([16])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var one := _mtrain(w, f[1][1], SUPPLY)
	var two := _mtrain(w, f[1][1], SUPPLY)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "to a terminal whose two trains are at home")
	_until(w, "there", 1500, func(): return String(t.state) == "unloading")
	check_eq([one.berth, two.berth, t.berth], ["BY", "A2", "A1"], "the idle one stepped aside")
	_until(w, "home again", 2000, _idle_at(t, f[1][0]))
	_until(w, "and it goes back to a platform", 300, func(): return String(one.berth) == "A1" and Mag._docked(one))
	check_eq([_stock(w, f[1][1]), one.state, one.mag.reserve], [100, "idle", {}], "delivered")
	_books_ok()


## Three trains in a terminal with three tracks: two that live there and one that is a guest.
func _crowd(w: SimWorld, e: Dictionary, home: Dictionary) -> Dictionary:
	var guest := _mtrain(w, e, SUPPLY)
	var one := _mtrain(w, e, SUPPLY)
	guest.home = int(home.id)
	_T(w, e).berths[one.berth] = -1
	_T(w, e).berths.BY = int(one.id)
	one.berth = "BY"
	one.mag.berth = "BY"
	_mtrain(w, e, SUPPLY)
	return guest


func test_two_full_terminals_let_each_other_through() -> void:
	var f := _row([12, 12, 12])
	var w: SimWorld = f[0]
	var bs: Array = f[1]
	var x := _crowd(w, bs[1], bs[3])
	var y := _crowd(w, bs[2], bs[0])
	_run(w, 100)
	check_eq([x.reason, y.reason], ["Waiting for the by-pass of %s." % Rail13.name_of(w, int(bs[2].id)), "Waiting for the by-pass of %s." % Rail13.name_of(w, int(bs[1].id))], "each waits for the other")
	_until(w, "both at home", 4000, func(): return _idle_at(x, bs[3]).call() and _idle_at(y, bs[0]).call())
	_until(w, "and all the others", 3000, func(): return Mag.ids(w).all(func(id):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		return String(t.state) == "idle" and int(t.at) == int(t.home) and String(t.berth) != "BY"))
	check(Mag.ids(w).all(func(id): return not w.sys_state.rail13.trains[id].mag.has("aside")), "nobody is on an errand any more")
	_books_ok()


func test_a_goal_that_stays_full_sends_the_load_home() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_crowd(w, f[1][1], f[1][1])
	for id in Mag.ids(w):
		w.sys_state.rail13.trains[id].hold = int(id) != int(t.id)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "send")
	_until(w, "it waits", 300, func(): return String(t.reason) == "Waiting for a free track in %s." % Rail13.name_of(w, int(f[1][1].id)))
	_run(w, 400)
	check_eq([t.state, t.leg], ["wait", "dest"], "still")
	_until(w, "it gives up", 900, _idle_at(t, f[1][0]))
	check_eq([_stock(w, f[1][0]), t.job], [100, {}], "and the ore is back in Storage")


func test_ranks_go_before_numbers() -> void:
	var f := _row([40], {"civil13": true})
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 50)
	SimWorld.Life13.book(w, 0, "made", "medicine", 50)
	check_eq(Stock13.put(w, f[1][0], "medicine", 50), 50, "medicine stored")
	var freight := _mtrain(w, f[1][0], SUPPLY)
	var food := _mtrain(w, f[1][0], SUPPLY)
	w.sys_state.rail13.tracks[f[2][0]].lock = 77777                 # somebody works in the link
	w.sys_state.rail13.trains[77777] = {}
	w.sys_state.rail13.trains.erase(77777)
	freight.hold = true
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"medicine": 50}}), "medicine")
	freight.hold = false
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 50}}), "ore")
	check_eq([int(food.mag.prio) < int(freight.mag.prio), int(food.id) > int(freight.id)], [true, true], "food ranks higher")
	for i in 400:
		w.sys_state.rail13.tracks[f[2][0]].lock = 77777
		w.step()
	check_eq([food.state, freight.state, food.leg, freight.leg], ["wait", "wait", "dest", "dest"], "both wait: %s / %s" % [food.reason, freight.reason])
	w.sys_state.rail13.tracks[f[2][0]].lock = -1
	_until(w, "one sets off", 60, func(): return String(food.state) == "run" or String(freight.state) == "run")
	check_eq([food.state, freight.state], ["run", "wait"], "the food first")


# B2 of slice 4: a train that waits still takes orders, and each does something.
func test_a_waiting_train_takes_orders() -> void:
	var f := _row([12, 12])
	var w: SimWorld = f[0]
	var bs: Array = f[1]
	_fill(w, bs[0], "ore", 300)
	var t := _mtrain(w, bs[0], SUPPLY)
	_ok(w, _send(bs[0], bs[1], {"goods": {"ore": 100}}), "send")
	_until(w, "unloading there", 1500, func(): return String(t.state) == "unloading")
	Rail13.cut_track(w, f[2][0], [6], "test")
	_until(w, "it waits for a way home", 600, func(): return String(t.state) == "wait")
	_run(w, 30)
	check_eq([t.leg, String(t.reason).contains("the line is cut")], ["home", true], t.reason)
	_ok(w, _act(t, "hold"), "hold")
	_refused(w, _act(t, "hold"), "It is already on Hold.", "twice")
	_ok(w, _act(t, "go"), "go")
	_refused(w, _act(t, "go"), "It is not on Hold.", "twice")
	_refused(w, _act(t, "recall"), "It is already on its way home.", "recall")
	_fill(w, bs[1], "ore", 60)
	_ok(w, _send(bs[1], bs[2], {"goods": {"ore": 60}}), "a new job where it stands")
	_until(w, "it works again", 1500, func(): return _stock(w, bs[2]) == 60)
	_until(w, "it waits again", 900, func(): return String(t.state) == "wait" and String(t.leg) == "home")
	_refused(w, _act(t, "home"), "Choose a maglev terminal of yours.", "no terminal named")
	_ok(w, _act(t, "home", {"to": int(bs[2].id)}), "a new home")
	_until(w, "at home", 900, _idle_at(t, bs[2]))
	_refused(w, _act(t, "home", {"to": int(bs[2].id)}), "That is already its home.", "the same")
	var was := int(w.factions[0].credits)
	_ok(w, _act(t, "scrap"), "scrap")
	check_eq([w.sys_state.rail13.trains.has(int(t.id)), int(w.factions[0].credits) - was, _T(w, bs[2]).berths.values().has(int(t.id))], [false, 500, false], "gone, half of the price back, its track free")
	_run(w, 40)
	_books_ok()


func test_recall_before_and_after_loading() -> void:
	for when in ["wait", "loading", "loaded"]:
		var f := _row([12])
		var w: SimWorld = f[0]
		var a: Dictionary = f[1][0]
		var ifv := _park(w, a, "ifv", 0)
		keep = [int(ifv.id)]
		_fill(w, a, "ore", 200)
		var t := _mtrain(w, a, ["mag_supply", "mag_vehicle"])
		_ok(w, _send(a, f[1][1], {"goods": {"ore": 200}, "vehicles": [int(ifv.id)]}), when)
		if when == "loading":
			_until(w, "loading", 60, func(): return String(t.state) == "loading")
			_run(w, 30)
		elif when == "loaded":
			Rail13.cut_track(w, f[2][0], [3], "test")
			_until(w, "loaded", 1500, func(): return String(t.leg) == "dest")
			check(not Mag._empty(t), "with the vehicle aboard")
			_relay(w, f[2][0])
		_ok(w, _act(t, "recall"), "recall while %s" % when)
		_until(w, "idle", 900, _idle_at(t, a))
		_until(w, "the vehicle is out of the hall", 1500, _through(w, a, keep))
		check_eq([_stock(w, a), _on_floor(a, int(ifv.id)) >= 0, ifv.has(Trains13.BOARD_KEY), t.job, Mag._empty(t)], [200, true, false, {}, true], "%s: all is back in its place" % when)
		check_eq(_T(w, a).bays.values().all(func(bay): return bay.job.is_empty()), true, "no bay works on")
		check(t.get("reserve", {}).is_empty(), "nothing is kept for it")
		_ok(w, _send(a, f[1][1], {"goods": {"ore": 200}, "vehicles": [int(ifv.id)]}), "it can be sent again")
		_run(w, 60)
		_books_ok()


func test_recall_where_it_is_only_a_guest() -> void:
	var f := _row([12, 12])
	var w: SimWorld = f[0]
	_fill(w, f[1][1], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][1], f[1][2], {"goods": {"ore": 100}}), "fetch it there")
	_until(w, "loading", 900, func(): return String(t.state) == "loading" and not Mag._empty(t))
	_ok(w, _act(t, "recall"), "recall")
	_until(w, "at home", 1500, _idle_at(t, f[1][0]))
	check_eq([_stock(w, f[1][1]), _stock(w, f[1][0])], [100, 0], "the ore stayed where it came from")
	var ifv := _park(w, f[1][1], "ifv", 0)
	_T(w, f[1][0]).pool = {"mag_vehicle": 1}
	t.cars[1] = Maglev13.new_car("mag_vehicle")
	_ok(w, _send(f[1][1], f[1][2], {"vehicles": [int(ifv.id)]}), "fetch a vehicle")
	t.hold = true
	Trains13.let_go(w, ifv)
	_run(w, 2)
	check_eq([t.state, t.job, t.reason], ["idle", {}, "No vehicle waits for it any more."], "it does not run there for nothing")
	_books_ok()


func test_the_player_takes_a_waiting_vehicle_away() -> void:
	var f := _row([12, 12])
	var w: SimWorld = f[0]
	var ifv := _park(w, f[1][1], "ifv", 0)
	var other := _park(w, f[1][1], "ifv", 0)
	keep = [int(ifv.id), int(other.id)]
	var t := _mtrain(w, f[1][0], ["mag_vehicle", "mag_vehicle"])
	_ok(w, _send(f[1][1], f[1][2], {"vehicles": [int(ifv.id), int(other.id)]}), "two")
	var both := int(t.reserve.bays)
	_run(w, 50)
	Trains13.let_go(w, ifv)
	_run(w, 30)
	check_eq(int(t.reserve.bays) < both, true, "one bay less is kept for them (%d)" % both)
	_until(w, "home again", 3000, _idle_at(t, f[1][0]))
	_until(w, "the other is through the hall", 1500, _through(w, f[1][2], [int(other.id)]))
	check_eq([_on_floor(f[1][1], int(ifv.id)) >= 0, _on_floor(f[1][2], int(other.id)) >= 0], [true, true], "one stayed, one went")
	_ok(w, _send(f[1][1], f[1][2], {"vehicles": [int(ifv.id)]}), "again")
	_run(w, 40)
	Trains13.let_go(w, ifv)
	_until(w, "with nobody left it goes home", 2000, _idle_at(t, f[1][0]))
	_books_ok()


# ---------------------------------------------------------------- faults on the way
func test_a_cut_line_turns_it_back() -> void:
	var f := _row([40])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	_fill(w, a, "ore", 200)
	var t := _mtrain(w, a, SUPPLY)
	_ok(w, _send(a, f[1][1], {"goods": {"ore": 200}}), "send")
	_until(w, "in the tunnel", 400, func(): return int(t.lk) >= 0 and int(t.mag.v) > 600)
	var track: Dictionary = w.sys_state.rail13.tracks[f[2][0]]
	Rail13.cut_track(w, f[2][0], [30 if int(t.dir) > 0 else 10], "test")
	var evs := _until(w, "back where it came from", 900, func(): return int(t.at) == int(a.id))
	check_eq(_count(evs, "Mag13Rerouted"), 1, "it turned once")
	check(evs.any(func(e): return e.type == "Mag13Held" and String(e.reason) == "Turning back: the track is cut ahead."), "and said so")
	_run(w, 100)
	check_eq([t.state, t.leg, int(track.lock), Trains13.goods_of(t)], ["wait", "dest", -1, {"ore": 200}], "it waits with its load: %s" % t.reason)
	_relay(w, f[2][0])
	_until(w, "the line whole again, it goes on by itself", 2000, func(): return _stock(w, f[1][1]) == 200)
	_until(w, "home again", 1500, _idle_at(t, a))
	_books_ok()


func test_cut_ahead_and_behind_it_waits_and_then_goes_on() -> void:
	var f := _row([40])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "send")
	_until(w, "in the tunnel", 500, func(): return int(t.lk) >= 0 and int(t.pos) in range(12000, 20000) or int(t.dir) < 0 and int(t.pos) in range(20000, 28000))
	Rail13.cut_track(w, f[2][0], [2, 38], "test")
	_run(w, 300)
	check_eq([t.state, int(t.mag.v), String(t.reason).contains("and behind too")], ["held", 0, true], t.reason)
	var ship: Dictionary = w.sys_state.network13.shipments.values()[0]
	check_eq([ship.state, ship.reason], ["held", t.reason], "its shipment says so")
	_relay(w, f[2][0])
	_until(w, "there", 900, func(): return _stock(w, f[1][1]) == 100)
	_until(w, "home again", 1500, _idle_at(t, f[1][0]))
	_books_ok()


func test_no_power_stops_it_and_power_lets_it_go_on() -> void:
	var f := _row([40])
	var w: SimWorld = f[0]
	var b: Dictionary = f[1][1]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], b, {"goods": {"ore": 100}}), "send")
	_until(w, "in the tunnel", 400, func(): return int(t.lk) >= 0 and int(t.mag.v) > 600)
	var room: Dictionary = Maglev13.floor_of(w, _T(w, b)).room
	room.cut13 = true
	_run(w, 200)
	check_eq([t.state, int(t.mag.v), t.reason], ["held", 0, "No power for the line in %s." % Rail13.name_of(w, int(b.id))], "it stands in the tunnel")
	room.erase("cut13")
	_until(w, "there", 900, func(): return _stock(w, b) == 100)
	_books_ok()


func test_a_running_train_draws_power_at_both_ends() -> void:
	var f := _row([60], {"civil13": true})
	var w: SimWorld = f[0]
	var ids := [int(f[1][0].id), int(f[1][1].id)]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "send")
	check_eq([Mag.power_rows(w, ids[0]), Mag.power_rows(w, ids[1])], [[], []], "none while it stands")
	_until(w, "in the tunnel", 500, func(): return int(t.lk) >= 0 and int(t.mag.v) > 300)
	var loads: Array = ids.map(func(b): return int(Mag.power_rows(w, b)[0].load))
	loads.sort()
	check_eq(loads, [7, 8], "15 units, in halves")
	check_eq(Mag.power_rows(w, ids[0])[0].cls, "production", "freight can wait")
	Mag.power_rows(w, ids[0])[0].ref.cut13 = true
	_run(w, 1)
	check_eq([t.mag.pw, String(t.reason).begins_with("No power for the line in")], [[{}, {}], true], "cut: it brakes, and the mark is gone (%s)" % t.reason)
	var v := int(t.mag.v)
	_run(w, 5)
	check(int(t.mag.v) < v, "slower")
	_until(w, "it goes on", 1500, func(): return _stock(w, f[1][1]) == 100)
	_books_ok()


func test_a_lost_goal_sends_the_load_home() -> void:
	var f := _row([40])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 100)
	var ifv := _park(w, a, "ifv", 0)
	keep = [int(ifv.id)]
	var t := _mtrain(w, a, ["mag_supply", "mag_vehicle"])
	_ok(w, _send(a, b, {"goods": {"ore": 100}, "vehicles": [int(ifv.id)]}), "send")
	_until(w, "in the tunnel", 2000, func(): return int(t.lk) >= 0 and int(t.mag.v) > 500)
	check_eq(Trains13.vehicles_of(t).size(), 1, "with the vehicle")
	Maglev13.floor_of(w, _T(w, b)).erase("room")
	_until(w, "back and unloaded", 2000, _idle_at(t, a))
	_until(w, "the vehicle is through the hall", 1500, _through(w, a, keep))
	check_eq([_stock(w, a), _on_floor(a, int(ifv.id)) >= 0], [100, true], "everything is back")
	check((w.sys_state.network13.get("shipments", {}) as Dictionary).is_empty(), "the shipment is closed")
	_books_ok()


func test_the_bunker_is_lost_with_trains_in_it() -> void:
	var f := _row([40, 20])
	var w: SimWorld = f[0]
	var here := _mtrain(w, f[1][1], SUPPLY)
	var on_way := _mtrain(w, f[1][1], SUPPLY)
	var off := _mtrain(w, f[1][0], SUPPLY)
	_fill(w, f[1][1], "ore", 100)
	_ok(w, _send(f[1][1], f[1][0], {"goods": {"ore": 50}}), "one leaves")
	var gone: Dictionary = here if String(on_way.state) != "idle" else on_way
	var rider: Dictionary = on_way if gone == here else here
	_until(w, "on its way", 500, func(): return int(rider.lk) >= 0 and int(rider.mag.v) > 300)
	var from := int(f[1][1].id)
	w.destroy(from, "test")
	_run(w, 5)
	if not check(not w.entities.has(from), "the entrance is destroyed"):
		return
	check_eq([w.sys_state.rail13.trains.has(int(gone.id)), off.state, w.sys_state.maglev13.terminals.has(from)], [false, "idle", false], "the train in it is lost, the terminal too")
	_run(w, 1500)
	if w.sys_state.rail13.trains.has(int(rider.id)):
		check_eq([rider.state, int(rider.at), int(rider.home)], ["idle", int(f[1][0].id), int(f[1][0].id)], "the other found a new home (%s)" % rider.reason)
	_books_ok()


func test_a_train_is_shot_to_pieces() -> void:
	for state in ["run", "loading", "idle"]:
		var f := _row([40])
		var w: SimWorld = f[0]
		var ifv := _park(w, f[1][0], "ifv", 0)
		_fill(w, f[1][0], "ore", 100)
		var t := _mtrain(w, f[1][0], ["mag_vehicle", "mag_supply"])
		if state != "idle":
			_ok(w, _send(f[1][0], f[1][1], {"vehicles": [int(ifv.id)], "goods": {"ore": 100}}), state)
			_until(w, state, 2500, func(): return String(t.state) == state and (state != "run" or int(t.lk) >= 0 and int(t.mag.v) > 300))
		Trains13.damage(w, int(t.id), 200, -1)
		check_eq(int(t.hp), 1700, "no armour")
		_run(w, 3)
		Trains13.damage(w, int(t.id), 99999, -1)
		check(not w.sys_state.rail13.trains.has(int(t.id)), "%s: destroyed" % state)
		_run(w, 200)
		var id := int(t.id)
		check(w.sys_state.maglev13.terminals.values().all(func(T): return not T.berths.values().has(id) and T.bays.values().all(func(b): return b.job.is_empty()) and T.get("throats", {}).values().all(func(x): return int(x.train) != id)),
			"%s: no track, bay or throat is kept for it" % state)
		check_eq(int(w.sys_state.rail13.tracks[f[2][0]].lock), -1, "%s: the line is free" % state)
		if state == "loading":
			check(not ifv.has(Trains13.BOARD_KEY), "nothing waits for it")
		_books_ok()


func test_a_shut_bay_makes_it_wait() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	_fill(w, f[1][0], "ore", 100)
	var t := _mtrain(w, f[1][0], SUPPLY)
	for key in _T(w, f[1][1]).bays:
		_T(w, f[1][1]).bays[key].open = false
	_ok(w, _send(f[1][0], f[1][1], {"goods": {"ore": 100}}), "send")
	_until(w, "there", 900, func(): return String(t.state) == "unloading")
	_run(w, 300)
	check_eq([t.state, t.reason.begins_with("Bay A"), _stock(w, f[1][1])], ["unloading", true, 0], t.reason)
	for key in _T(w, f[1][1]).bays:
		_T(w, f[1][1]).bays[key].open = true
	_until(w, "it unloads", 300, func(): return _stock(w, f[1][1]) == 100)
	_books_ok()


## A terminal whose hall does not move units itself: straight between floor and car.
func test_vehicles_wait_aboard_for_a_free_bay() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	for e in f[1]:
		_T(w, e).hall = false
	var b: Dictionary = f[1][1]
	var ifv := _park(w, f[1][0], "ifv", 0)
	keep = [int(ifv.id)]
	var t := _mtrain(w, f[1][0], CARRIER)
	_ok(w, _send(f[1][0], b, {"vehicles": [int(ifv.id)]}), "send")
	_until(w, "there", 1200, func(): return String(t.state) == "unloading")
	b.understrike_floors[0].raid = {}
	var kept: Dictionary = {}
	for floor in b.understrike_floors.slice(1):
		if int(floor.id) != int(_T(w, b).floor_id):
			kept[int(floor.id)] = floor.get("blockage")
			floor.raid = {}
	_run(w, 300)
	check(String(t.reason).contains("waits aboard"), t.reason)
	for floor in b.understrike_floors:
		floor.erase("raid")
	_until(w, "it gets off", 400, func(): return _on_floor(b, int(ifv.id)) >= 0)


## With the hall it gets off, waits there and says for what; the train is free meanwhile.
func test_vehicles_wait_in_the_hall_for_a_free_bay() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var b: Dictionary = f[1][1]
	var ifv := _park(w, f[1][0], "ifv", 0)
	keep = [int(ifv.id)]
	var t := _mtrain(w, f[1][0], CARRIER)
	for i in Floor11.arrival_free(b.understrike_floors[0]):    # the floor of the portals stays in order: the line hangs on it
		_park(w, b, "a_recon_car", 0)
	_T(w, b).lift.on = false
	_ok(w, _send(f[1][0], b, {"vehicles": [int(ifv.id)]}), "send")
	_until(w, "there", 2000, func(): return String(t.state) == "unloading")
	var floors: Array = b.understrike_floors.slice(1).filter(func(floor): return int(floor.id) != int(_T(w, b).floor_id))
	for floor in floors:
		floor.repair_ticks = 100000
	_until(w, "it is off the train", 400, func(): return Mag._empty(t) and String(t.leg) == "home")
	_run(w, 400)
	check_eq(_T(w, b).actors.values().map(func(x): return [int(x.unit.id), x.wait]), [[int(ifv.id), "%s has no free vehicle bay: it waits for the terminal lift." % Rail13.name_of(w, int(b.id))]], "it waits in the hall and says why")
	_until(w, "the train is home without it", 2500, _idle_at(t, f[1][0]))
	for floor in floors:
		floor.repair_ticks = 0
	_until(w, "a bay is free: it goes there", 1500, _through(w, b, keep))
	check_eq([_T(w, b).actors, _on_floor(b, int(ifv.id)) >= 0], [{}, true], "it stands in its bay")
	_books_ok()


# ---------------------------------------------------------------- saves
func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


func test_saved_in_every_state_it_goes_on_like_the_match_that_was_not_loaded() -> void:
	var f := _row([14, 24], {"civil13": true})
	var w: SimWorld = f[0]
	var bs: Array = f[1]
	_fill(w, bs[0], "ore", 400)
	_fill(w, bs[2], "ore", 300)
	var ifv := _park(w, bs[2], "ifv", 0)
	_mtrain(w, bs[1], SUPPLY)
	_mtrain(w, bs[1], SUPPLY)
	_mtrain(w, bs[0], ["mag_supply", "mag_troop"])
	_mtrain(w, bs[0], CARRIER)
	var orders := {3: _send(bs[0], bs[2], {"goods": {"ore": 300}, "squads": _soldiers(bs[0]).slice(0, 3)}), 4: _send(bs[2], bs[1], {"vehicles": [int(ifv.id)]}), 40: _order("maglev13_layout", bs[0], {"name": "x", "cars": SUPPLY}),
		45: _order("maglev13_train", bs[2], {"cars": SUPPLY}), 700: _send(bs[0], bs[1], {"goods": {"ore": 60}})}
	var hashes: Array = []
	var saves: Array = []
	var seen := {}
	for i in 1900:
		if orders.has(i):
			_ok(w, orders[i], "order at %d" % i)
		if i == 420:
			Rail13.cut_track(w, f[2][1], [12], "test")
		if i == 700:
			_relay(w, f[2][1])
		var sig: Array = Mag.ids(w).map(func(id):
			var t: Dictionary = w.sys_state.rail13.trains[id]
			return [t.state, t.leg, t.mag.phase, int(t.lk) >= 0, t.mag.has("to"), (t.mag.block as Array).size()])
		for s in sig:
			if not seen.has(s):
				seen[s] = true
				saves.append([i, _saved(w), s])
		_run(w, 1)
		hashes.append(w.state_hash())
	check(saves.size() >= 12, "%d kinds of moments saved" % saves.size())
	for s in saves:
		var twin: SimWorld = s[1]
		var bad := -1
		for i in range(int(s[0]), mini(int(s[0]) + 260, 1900)):
			if i > int(s[0]):
				if orders.has(i):
					do_cmd(twin, 0, orders[i])
				if i == 420:
					Rail13.cut_track(twin, f[2][1], [12], "test")
				if i == 700:
					_relay(twin, f[2][1])
			twin.step()
			if twin.state_hash() != hashes[i]:
				bad = i
				break
		check_eq(bad, -1, "saved at %d in %s" % [int(s[0]), str(s[2])])
	_books_ok()


# ---------------------------------------------------------------- random play
func _net(w: SimWorld) -> Array:
	var bs := _bunkers(w, 4)
	for e in bs:
		_terminal(w, e)
		_fill(w, e, "ore", 220)
		_fill(w, e, "salvage", 120)
	var lids := [_maglev(w, bs[0], bs[1], 14), _maglev(w, bs[1], bs[2], 9), _maglev(w, bs[2], bs[3], 18), _maglev(w, bs[3], bs[0], 11)]
	return [bs, lids]


func test_random_orders_without_a_jam_that_lasts() -> void:
	var laps := 0
	for seed_no in [2, 7, 19, 41, 58, 83]:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_no
		var w := _mag({"civil13": seed_no % 2 == 0})
		var net := _net(w)
		var bs: Array = net[0]
		for e in bs:
			keep.append(int(_park(w, e, "ifv", 0).id))
			keep.append_array(_soldiers(e))
			_mtrain(w, e, ["mag_supply", "mag_vehicle"])
			_mtrain(w, e, ["mag_supply", "mag_troop"])
		var taken := {}
		var why := {}
		for i in 260:                                              # with the hall a load takes longer
			var a: Dictionary = bs[rng.randi() % 4]
			var b: Dictionary = bs[rng.randi() % 4]
			var trains := Mag.ids(w)
			var t: Dictionary = w.sys_state.rail13.trains[trains[rng.randi() % trains.size()]]
			var cars: Array = a.understrike_floors[0].vehicles.map(func(u): return int(u.id))
			var men := _soldiers(a)
			var load := {}
			if rng.randi() % 2 == 0:
				load.goods = {["ore", "salvage"][rng.randi() % 2]: 25 * (1 + rng.randi() % 20)}
			if rng.randi() % 3 == 0 and not cars.is_empty():
				load.vehicles = [cars[rng.randi() % cars.size()]]
			if rng.randi() % 4 == 0 and not men.is_empty():
				load.squads = men.slice(0, 1 + rng.randi() % 3)
			var cmds: Array = [_send(a, b, load), _send(a, b, load), _send(a, b, load), _send(a, b, load), _act(t, ["hold", "go", "go", "recall"][rng.randi() % 4]), _act(t, "home", {"to": int(b.id)}),
				_order("network13_send_vehicle", a, {"vehicle_id": cars[0] if not cars.is_empty() else 1, "to_bunker": int(b.id), "by": "maglev"})]
			var cmd: Dictionary = cmds[rng.randi() % cmds.size()]
			var said := w.preview_command(cmd)
			check_eq(rejected_reason(do_cmd(w, 0, cmd)), said, "the look and the order agree: %s" % cmd.type)
			if said == "":
				taken[cmd.type] = int(taken.get(cmd.type, 0)) + 1
			else:
				why[said] = int(why.get(said, 0)) + 1
			if rng.randi() % 25 == 0:
				Rail13.cut_track(w, net[1][rng.randi() % 4], [rng.randi() % 9], "random")
			if rng.randi() % 12 == 0:
				for lid in net[1]:
					_relay(w, lid)
			_run(w, rng.randi() % 45)
			if first_error != "":
				break
		for lid in net[1]:
			_relay(w, lid)
		for id in Mag.ids(w):
			w.sys_state.rail13.trains[id].hold = false
		var quiet := func(): return Mag.ids(w).all(func(id): return String(w.sys_state.rail13.trains[id].state) == "idle" and Mag._docked(w.sys_state.rail13.trains[id]))
		check(not w.match_state.ended, "seed %d: the match goes on: %s" % [seed_no, str(w.match_state)])
		_run(w, 9000, quiet)
		if not check(quiet.call(), "seed %d: with no new orders every train comes to rest: %s" % [seed_no, str([w.tick, w.match_state]) + str(Mag.ids(w).map(func(id):
				var t: Dictionary = w.sys_state.rail13.trains[id]
				return [t.name, t.state, t.leg, int(t.at), int(t.home), t.berth, t.route, t.reason, t.mag]))] + str(w.sys_state.maglev13.terminals.values().map(func(T): return [T.bunker, T.berths, T.get("throats")])) + str([w.tick, w.match_state, first_error])):
			break
		check(Mag.ids(w).all(func(id): return int(w.sys_state.rail13.trains[id].at) == int(w.sys_state.rail13.trains[id].home)), "seed %d: at home" % seed_no)
		check(taken.has("maglev13_send") and taken.has("maglev13_order") and taken.has("network13_send_vehicle"), "seed %d: %s, refused: %s" % [seed_no, str(taken), str(why)])
		laps += int(taken.get("maglev13_send", 0))
		_books_ok()
	check(laps >= 150, "%d loads were sent" % laps)


func test_ten_trains_cost_little() -> void:
	var w := _mag()
	var net := _net(w)
	var bs: Array = net[0]
	for i in 8:
		_mtrain(w, bs[i % 4], SUPPLY)
	var spent := 0
	var worst := 0
	for i in 1500:
		if i % 40 == 0:
			do_cmd(w, 0, _send(bs[(i / 40) % 4], bs[(i / 40 + 1 + (i / 160) % 3) % 4], {"goods": {"ore": 50}}))
		w.step()
		if i % 5 == 0:                                             # the tick once more on a copy, with the clock on
			var twin := _saved(w) if i % 100 == 0 else null
			if twin != null:
				twin.step()
				var t0 := Time.get_ticks_usec()
				for id in Mag.ids(twin):
					Mag.step(twin, twin.sys_state.rail13.trains[id])
				Mag.tick(twin)
				var us := Time.get_ticks_usec() - t0
				spent += us
				worst = maxi(worst, us)
	print("MAGCOST 8 trains: mean %d us, worst %d us of 15 ticks" % [spent / 15, worst])
	check(spent / 15 < 5000, "mean %d us a tick" % (spent / 15))
