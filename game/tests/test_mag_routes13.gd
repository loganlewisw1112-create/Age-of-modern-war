extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05g: what the network's own orders send by maglev (network13_ship, standing orders, evacuation) and who rides: soldiers and residents.
## After every tick: count_check and Stock13.check, every unit of `keep` exactly once, every resident exactly once (in a bunker's record or in a car's), and the people's books:
## now = before + born - died - lost with a train or a bunker. No good on its way twice.

const SaveSystem = preload("res://sim/save_system.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Xeno = preload("res://sim/xeno12.gd")
var Squads: GDScript = Maglev13.Squads13

const NOT_VALID := "This order is not valid."
const SUPPLY := ["mag_supply"]
const TROOP := ["mag_troop"]
const CIVIL := {"civil13": true, "land": true, "grid13": true}

var keep: Array = []    # ids of units that must be there exactly once on every tick
var was := {}           # bunker id -> [people, born, died, moved in, moved out] one tick ago
var riding := 0         # residents aboard one tick ago
var census := -1        # all residents one tick ago
var gone := 0           # residents lost with trains, bunkers, or dead on the way
var watch_goods := []   # [bunker id, key, keep level]: stock there and on its way never go beyond it


# ---------------------------------------------------------------- the fixture
func _mag(overrides := {}) -> SimWorld:
	keep = []
	was = {}
	riding = 0
	census = -1
	gone = 0
	watch_goods = []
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


## Terminals in a row, joined by whole track: [w, [bunkers], [links]]. With civil13 every bunker has `people` residents more than its founders, and there is food.
func _row(lengths: Array, overrides := {}, people := 0) -> Array:
	var w := _mag(overrides)
	var bs := _bunkers(w, lengths.size() + 1)
	for e in bs:
		_terminal(w, e)
	var lids: Array = []
	for i in lengths.size():
		lids.append(_maglev(w, bs[i], bs[i + 1], int(lengths[i])))
	if w.sys_state.has("people13"):
		_run(w, 1)
		if w.sys_state.has("food12") and w.sys_state.food12.sides.has(0):
			w.sys_state.food12.sides[0].food = 100000
		if people > 0:
			_people(w, bs[0], people)
	return [w, bs, lids]


func _people(w: SimWorld, e: Dictionary, n: int) -> void:
	var rec: Dictionary = People13.record(w, int(e.id))
	Xeno.place_arrive(rec, "child", "none", n / 4)
	Xeno.place_arrive(rec, "elder", "none", n / 8)
	Xeno.place_arrive(rec, "adult", "idle", n - n / 4 - n / 8)
	census = -1


func _lives(w: SimWorld, e: Dictionary) -> int:
	return Xeno.place_total(People13.record(w, int(e.id)))


func _mtrain(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	var id := Mag.add(w, int(e.id), cars)
	check(id >= 0, "a track for the new train")
	return w.sys_state.rail13.trains.get(id, {})


func _order(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _send(from: Dictionary, to: Dictionary, load: Dictionary, extra := {}) -> Dictionary:
	return _order("maglev13_send", from, {"to": int(to.id), "load": load}.merged(extra, true))


func _ship(from: Dictionary, to: Dictionary, key: String, pallets: int, extra := {}) -> Dictionary:
	return _order("network13_ship", from, {"to_bunker": int(to.id), "key": key, "pallets": pallets}.merged(extra, true))


func _keep_order(at: Dictionary, from: Dictionary, key: String, n: int, extra := {}) -> Dictionary:
	return _order("network13_keep", at, {"key": key, "amount": n, "source": int(from.id)}.merged(extra, true))


func _evac(from: Dictionary, to: Dictionary, count: Variant = "all", extra := {"by": "maglev"}) -> Dictionary:
	return {"type": "evac13_start", "issuer": 0, "from": int(from.id), "to": int(to.id), "count": count}.merged(extra, true)


## No light in this bunker, or light again: no surface feed, no generator, an empty battery, nothing from the neighbours' grids.
func _power(w: SimWorld, e: Dictionary, lit: bool) -> void:
	var id := int(e.id)
	for other in w.sys_state.network13.bunkers:
		SimWorld.Network13.Grid13._rec(w, int(other)).share = lit
	e.understrike_floors[1].room.enabled = lit
	People13.Supply13.cut(w, id, 0 if lit else 100000)
	w.sys_state.power13[id].store = 2000 if lit else 0
	_run(w, C3.GRID_TICKS + 1)
	check_eq(Understrike.bunker_has_power(w, e), lit, "power in %s" % Rail13.name_of(w, id))


func _act(t: Dictionary, act: String, extra := {}) -> Dictionary:
	return {"type": "maglev13_order", "issuer": 0, "train_id": int(t.id), "act": act}.merged(extra, true)


func _refused(w: SimWorld, cmd: Dictionary, text: String, what: String) -> void:
	var before := w.state_hash()
	check_eq(w.preview_command(cmd), text, what)
	check_eq(w.state_hash(), before, what + ": a look changes nothing")
	check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd.duplicate(true))), text, what + " (applied)")


func _T(w: SimWorld, e: Dictionary) -> Dictionary:
	return Maglev13.terminal(w, int(e.id))


func _stock(w: SimWorld, e: Dictionary, key := "ore") -> int:
	return Stock13.stock_of(w, e, key)


func _soldiers(e: Dictionary) -> Array:
	return Understrike.bunked_infantry(e).map(func(u): return int(u.id))


func _ships(w: SimWorld) -> Array:
	return (w.sys_state.network13.get("shipments", {}) as Dictionary).values()


func _until(w: SimWorld, what: String, n: int, done: Callable) -> Array:
	var evs := _run(w, n, done)
	check(done.call(), "%s within %d ticks" % [what, n])
	return evs


func _idle_at(t: Dictionary, e: Dictionary) -> Callable:
	return func(): return String(t.state) == "idle" and int(t.at) == int(e.id) and Mag._docked(t)


func _off(w: SimWorld) -> Callable:
	return func(): return not w.sys_state.has("evac13")


func _check_books(w: SimWorld) -> void:
	super(w)
	if first_error != "":
		return
	if not keep.is_empty():
		var seen := {}
		for id in w.entities:
			seen[int(id)] = 1
			for u in w.entities[id].get("understrike_infantry", []):
				seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
			for floor in w.entities[id].get("understrike_floors", []):
				for u in floor.get("vehicles", []):
					seen[int(u.id)] = int(seen.get(int(u.id), 0)) + 1
		for r in Rail13.riders(w):
			seen[int(r.unit.id)] = int(seen.get(int(r.unit.id), 0)) + 1
		for id in keep:
			if int(seen.get(int(id), 0)) != 1:
				first_error = "tick %d: unit %d is there %d times" % [w.tick, int(id), int(seen.get(int(id), 0))]
	for g in watch_goods:
		if not w.entities.has(int(g[0])):
			continue
		var there: int = _stock(w, w.entities[int(g[0])], g[1])
		for t in w.sys_state.rail13.trains.values():               # what really is on its way there, by train ...
			if String(t.leg) == "dest" and int(t.job.to) == int(g[0]):
				there += int(Trains13.goods_of(t).get(g[1], 0))
			elif String(t.leg) == "source" and int(t.job.to) == int(g[0]) and String(t.state) != "loading":
				there += int(t.job.goods.get(g[1], 0))
		for s in _ships(w):                                        # ... and by road
			if not s.has("train") and int(s.to) == int(g[0]) and not bool(s.get("delivered", false)):
				there += int(s.goods.get(g[1], 0)) if not (s.goods as Dictionary).is_empty() else int(s.want.get(g[1], 0))
		if there > int(g[2]):
			first_error = "tick %d: %d %s are there or on their way, %d were asked for" % [w.tick, there, g[1], int(g[2])]
	if w.sys_state.has("people13"):
		_check_people(w)


func _check_people(w: SimWorld) -> void:
	var people: Dictionary = w.sys_state.people13
	var seen := {}
	var all := 0
	var born := 0
	var died := 0
	var records: Array = people.values()
	for t in w.sys_state.rail13.trains.values():
		for car in t.cars:
			if not car.get("people", {}).is_empty():
				records.append(car.people)
	for rec in records:
		for key in rec.cohorts:
			for id in rec.cohorts[key]:
				if seen.has(id):
					first_error = "tick %d: resident %d is there twice" % [w.tick, int(id)]
				seen[id] = true
				all += 1
	for id in people:
		born += int(people[id].born) - int(was.get(id, [0, int(people[id].born), 0])[1])
		died += int(people[id].died) - int(was.get(id, [0, 0, int(people[id].died)])[2])
	var lost := 0
	for id in was:
		if not people.has(id):
			lost += int(was[id][0])
	for ev in w.events:
		if String(ev.type) in ["Mag13PeopleLost", "Mag13RidersDied"]:
			lost += int(ev.people)
	gone += lost
	if census >= 0 and was.size() >= people.size() and all != census + born - died - lost:
		first_error = "tick %d: %d residents, a tick ago %d, born %d, died %d, lost %d" % [w.tick, all, census, born, died, lost]
	census = all
	was = {}
	for id in people:
		was[id] = [Xeno.place_total(people[id]), int(people[id].born), int(people[id].died)]


# ---------------------------------------------------------------- goods: ship
func test_ship_by_maglev() -> void:
	var f := _row([30])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 400)
	_refused(w, _ship(a, b, "ore", 4), "No free carrier in %s: build one in the workshop." % Rail13.name_of(w, int(a.id)), "nothing to carry it: the road's words")
	_refused(w, _ship(a, b, "ore", 4, {"by": "maglev"}), "You have no maglev train: make one up first.", "asked for: the maglev's words")
	var t := _mtrain(w, a, SUPPLY)
	if not _ok(w, _ship(a, b, "ore", 4), "no carrier, but a train"):
		return
	check_eq([t.leg, t.job.goods, _ships(w).size(), int(_ships(w)[0].order)], ["source", {"ore": 100}, 1, -1], "it is on the train")
	_refused(w, _ship(a, b, "ore", 4, {"by": "maglev"}), w.preview_command(_ship(a, b, "ore", 4, {"by": "maglev"})), "no second train")
	check(w.preview_command(_ship(a, b, "ore", 4, {"by": "maglev"})).begins_with("No free train: the next one is back in"), "and when there is one")
	_until(w, "home again", 2500, _idle_at(t, a))
	check_eq([_stock(w, a), _stock(w, b), _ships(w)], [300, 100, []], "the ore is there, once")
	_ok(w, _ship(a, b, "ore", 2, {"by": "maglev"}), "asked for")
	_until(w, "home again", 2500, _idle_at(t, a))
	check_eq([_stock(w, a), _stock(w, b)], [250, 150], "and that too")
	_refused(w, _ship(a, b, "fuel", 2, {"by": "maglev"}), "Only 0 fuel is stored here.", "none stored")
	_books_ok()


## The same load by road alone, by maglev alone, and with both to choose from: the choice is the one that really was the quicker.
func test_the_quicker_way_is_taken() -> void:
	var chosen := {}
	for row in [[90, 4, 0], [30, 4, 0], [8, 1, 1], [4, 1, 1], [3, 8, 0]]:          # cells, pallets, the bunker where the train stands
		var took := {}
		for how in ["road", "maglev", "both"]:
			var f := _row([int(row[0]), 40])
			var w: SimWorld = f[0]
			var a: Dictionary = f[1][0]
			var b: Dictionary = f[1][1]
			_fill(w, a, "ore", 400)
			if how != "road":
				_mtrain(w, f[1][int(row[2]) * 2], SUPPLY)               # 0: here; else two lines away: it has to come first
			if how != "maglev":
				_park(w, a, Freight13.CARRIER, 0)
			_run(w, 2)
			_ok(w, _ship(a, b, "ore", int(row[1])), how)
			if how == "both":
				took.both = "maglev" if _ships(w).any(func(s): return s.has("train")) else "road"
				chosen[took.both] = true
			else:
				var from := w.tick
				_until(w, "there", 4000, func(): return _stock(w, b) == int(row[1]) * 25)
				took[how] = w.tick - from
			_books_ok()
		print("    %s: %s" % [str(row), str(took)])
		if absi(int(took.road) - int(took.maglev)) * 5 > mini(int(took.road), int(took.maglev)):   # a near tie may go either way
			check_eq(took.both, "road" if int(took.road) < int(took.maglev) else "maglev", "%s: %s" % [str(row), str(took)])
	check_eq(chosen.size(), 2, "both ways are taken once")


func test_who_may_not_ship_by_maglev() -> void:
	var f := _row([12])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 100)
	_mtrain(w, a, SUPPLY)
	for bad in [5, null, [], {}, "train", "road", true, 2.5]:
		_refused(w, _ship(a, b, "ore", 2, {"by": bad}), NOT_VALID, "ship by %s" % str(bad))
		_refused(w, _keep_order(b, a, "ore", 50, {"by": bad}), NOT_VALID, "keep by %s" % str(bad))
	for bad in ["x", null, [], {}, 2.5, true]:
		_refused(w, _ship(a, b, "ore", 2, {"to_bunker": bad, "by": "maglev"}), NOT_VALID, "to %s" % str(bad))
		_refused(w, _ship(a, b, "ore", 2, {"pallets": bad, "by": "maglev"}), NOT_VALID, "pallets %s" % str(bad))
		if typeof(bad) != TYPE_STRING:
			_refused(w, _ship(a, b, "ore", 2, {"key": bad, "by": "maglev"}), NOT_VALID, "key %s" % str(bad))
	_refused(w, _ship(a, a, "ore", 2, {"by": "maglev"}), "Choose another bunker of yours as the destination.", "to itself")
	_refused(w, _order("network13_keep", b, {"key": "ore", "amount": 50, "source": "surface", "by": "maglev"}), "Choose another bunker of yours as the source.", "no train comes from the surface")
	w.factions[0].stage = 9
	for cmd in [_ship(a, b, "ore", 2, {"by": "maglev"}), _keep_order(b, a, "ore", 50, {"by": "maglev"})]:
		_refused(w, cmd, "The maglev terminal needs Stage 10.", "%s at Stage 9" % cmd.type)
	w.factions[0].stage = 10
	_ok(w, _keep_order(b, a, "ore", 0, {"by": "maglev"}), "taking an order back needs nothing")
	Maglev13.lose_terminal(w, int(a.id), -1, "test")
	for cmd in [_ship(a, b, "ore", 2, {"by": "maglev"}), _keep_order(b, a, "ore", 50, {"by": "maglev"})]:
		_refused(w, cmd, "Build the maglev terminal first.", "%s without a terminal" % cmd.type)
	check(rejected_reason(do_cmd(w, 1, _ship(a, b, "ore", 2, {"by": "maglev"}).merged({"issuer": 1}, true))) != "", "the other side does not order here")


# ---------------------------------------------------------------- goods: standing orders
## 1500 ore, three supply cars filled and emptied one after another: at no moment is more on its way than was asked for, by train or by road.
func test_a_standing_order_never_ships_the_same_goods_twice() -> void:
	for by in ["maglev", ""]:
		var f := _row([90])
		var w: SimWorld = f[0]
		var a: Dictionary = f[1][0]
		var b: Dictionary = f[1][1]
		for e in [a, b]:
			for i in 2:
				e.understrike_floors[i].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
		var cap := Stock13.capacity(w, b, "ore")
		var full := mini(1500, cap)                                # more than is asked for: a second load could always start
		var n := full * 2 / 3 / 25 * 25
		check(n > 500, "more than one car: %d" % n)
		_fill(w, a, "ore", full)
		_mtrain(w, a, ["mag_supply", "mag_supply", "mag_supply"])
		_mtrain(w, a, SUPPLY)
		_park(w, a, Freight13.CARRIER, 2)
		_ok(w, _keep_order(b, a, "ore", n, {} if by == "" else {"by": by}), "keep %d" % n)
		var oid := int(Freight13.order_at(w, int(b.id), "ore").id)
		watch_goods = [[int(b.id), "ore", n]]
		var evs := _until(w, "all of it there", 9000, func(): return _stock(w, b) == n)
		var started := evs.filter(func(e): return e.type == "Network13ShipmentStarted")
		check_eq(started.reduce(func(sum, e): return sum + int(e.goods.ore), 0), n, "by '%s': asked for once: %s" % [by, str(started.map(func(e): return e.goods))])
		check(w.sys_state.rail13.trains.values().any(func(t): return true) and int(Freight13.order_at(w, int(b.id), "ore").id) == oid, "the order stands")
		_run(w, 400)
		check_eq([_stock(w, a), _stock(w, b)], [full - n, n], "and nothing comes after it")
		_books_ok()


## A train smaller than the order: only what its cars take counts as on its way, so that the next train is sent for the rest while the first still loads.
func test_a_small_train_leaves_the_rest_to_the_next() -> void:
	var f := _row([90])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	for e in [a, b]:
		for i in 2:
			e.understrike_floors[i].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	_fill(w, a, "ore", 900)
	var t := _mtrain(w, a, SUPPLY)
	_ok(w, _keep_order(b, a, "ore", 800, {"by": "maglev"}), "keep 800")
	_until(w, "it loads", 200, func(): return String(t.state) == "loading")
	var takes := int(t.mag.plan.reduce(func(sum, c): return sum + int(c.goods.get("ore", 0)), 0))
	check(takes > 0 and takes < 800, "one car takes %d of 800" % takes)
	check_eq(Freight13.inbound(w, int(b.id), "ore"), takes, "on its way: what its cars take")
	_books_ok()


func test_a_standing_order_by_maglev_says_why_it_waits() -> void:
	var f := _row([20])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 200)
	_park(w, a, Freight13.CARRIER, 0)
	_ok(w, _keep_order(b, a, "ore", 100, {"by": "maglev"}), "keep 100 by maglev")
	var plan := func(): return String(Freight13.order_at(w, int(b.id), "ore").get("plan", ""))
	_until(w, "planned", 110, func(): return plan.call() != "")
	check_eq([plan.call(), _ships(w)], ["You have no maglev train: make one up first.", []], "no train: and the carrier is not asked")
	var t := _mtrain(w, a, SUPPLY)
	Rail13.cut_track(w, f[2][0], [5], "test")
	_until(w, "the next plan", 110, func(): return plan.call().ends_with("the line is cut."))
	_relay(w, f[2][0])
	_until(w, "there", 2500, func(): return _stock(w, b) == 100)
	check_eq([plan.call(), t.job.get("kind", "load")], ["", "load"], "met")
	_books_ok()


func test_life_goods_go_first() -> void:
	var f := _row([20], CIVIL)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 100)
	SimWorld.Life13.book(w, 0, "made", "medicine", 50)
	check_eq(Stock13.put(w, a, "medicine", 50), 50, "medicine stored")
	_ok(w, _keep_order(b, a, "ore", 50, {"by": "maglev"}), "ore")
	_ok(w, _keep_order(b, a, "medicine", 25, {"by": "maglev"}), "medicine")
	var ore := int(Freight13.order_at(w, int(b.id), "ore").id)
	var med := int(Freight13.order_at(w, int(b.id), "medicine").id)
	check_eq(Squads.order_ids(w, [ore, med]), [med, ore], "medicine is planned first")
	var t := _mtrain(w, a, SUPPLY)
	_until(w, "under way", 400, func(): return not (t.job as Dictionary).is_empty())
	check_eq(int(t.mag.prio), 1 if t.job.goods.has("medicine") else 3, "life goods rank as such: %s" % str(t.job.goods))
	check_eq([Squads._short(w, int(b.id), "ore", true), Squads._short(w, int(b.id), "medicine", false)], [false, _stock(w, b, "medicine") < SimWorld.Life13.People13.Supply13.reserve_level(w, b, "medicine")], "who is short")
	Stock13.put(w, b, "medicine", 25)


# ---------------------------------------------------------------- U3-32
## Goods, a vehicle, 48 soldiers and an evacuation there and back, books checked on every tick.
func test_everything_there_and_back() -> void:
	var f := _row([40], CIVIL, 100)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 300)
	var ifv := _park(w, a, "ifv", 0)
	var men := _soldiers(a)
	while men.size() < 48:
		var id := w.spawn_unit("rifleman", 0, Vector2(a.pos))
		Understrike.quarter_squad(w, a, [id])
		men.append(id)
	keep = men.duplicate() + [int(ifv.id)]
	keep.append_array(_soldiers(b))
	var t := _mtrain(w, a, ["mag_supply", "mag_vehicle", "mag_troop"])
	var folk := _mtrain(w, a, TROOP)
	var total := _lives(w, a)
	var there := _lives(w, b)
	for lap in [[a, b], [b, a]]:
		_ok(w, _send(lap[0], lap[1], {"goods": {"ore": 300}, "vehicles": [int(ifv.id)], "squads": men.slice(0, 48)}), "the load")
		_ok(w, _evac(lap[0], lap[1], total), "the people")
		_until(w, "the people are there", 9000, _off(w))
		_until(w, "the train stands still", 9000, func(): return String(t.state) == "idle" and String(folk.state) == "idle")
		_until(w, "the hall is empty", 3000, func(): return (_T(w, lap[1]).actors as Dictionary).is_empty())
		check_eq([_stock(w, lap[1]), _on_floor(lap[1], int(ifv.id)) >= 0, men.slice(0, 48).all(func(id): return _soldiers(lap[1]).has(id))], [300, true, true], "all of it is there")
	check(absi(_lives(w, a) - total) <= 6 and absi(_lives(w, b) - there) <= 6, "home again, but for births and deaths: %d of %d, %d of %d" % [_lives(w, a), total, _lives(w, b), there])
	_books_ok()


# ---------------------------------------------------------------- evacuation
func test_an_evacuation_by_train() -> void:
	var f := _row([60], CIVIL, 200)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var all := _lives(w, a)
	var children := Xeno.band_total(People13.record(w, int(a.id)), "child")
	var t := _mtrain(w, a, TROOP)
	if not _ok(w, _evac(a, b), "all by maglev"):
		return
	_until(w, "a train is called", 110, func(): return String(t.leg) == "source")
	check_eq([int(t.job.people), int(t.mag.prio), Squads.promised(w, Evac13.running(w, int(a.id)))], [72, 0, 72], "as many as it has seats, before all others")
	_until(w, "the first group aboard", 100, func(): return Squads.residents(t) > 0)
	check_eq([Squads.residents(t), t.cars[1].people.moved_in], [Squads.GROUP, Squads.GROUP], "one group")
	check(Xeno.band_total(t.cars[1].people, "child") > 0, "families stay together: children go with the first")
	_until(w, "in the tunnel", 900, func(): return int(t.lk) >= 0)
	var page: Dictionary = Evac13.page(w, 0, int(a.id))
	check_eq([Squads.residents(t), Squads.coming(w, int(b.id)), Squads.coming(w, int(a.id)), page.aboard, page.trains, page.by], [72, 72, 0, 72, [int(t.id)], "maglev"], "a full car on its way")
	check_eq(page.over, maxi(0, 72 + _lives(w, b) + int(page.left) - People13.capacity(b)), "who rides counts for the beds there")
	var row: Dictionary = Maglev13.page(w, 0).trains[0]
	check_eq([row.residents, row.load[0].residents], [72, 72], "on the maglev page too")
	check_eq(page.reason, "No free train: they walk.", "the others walk meanwhile, and it says so")
	check(w.sys_state.get("supply13", {}).get("open", {}).get(int(a.id), {}).get("evac_cut", {}).is_empty(), "that is no alert of a cut way")
	check_eq(Maglev13.power_rows(w, a).map(func(r): return r.cls), ["life"], "its power is life support")
	var evs := _until(w, "all there", 9000, _off(w))
	var done: Array = evs.filter(func(e): return e.type == "Evac13" and String(e.state) == "done")
	check_eq(done.size(), 1, "one report")
	check(done.size() == 1 and absi(int(done[0].moved) - all) <= 5, "of all of them: %s of %d" % [str(done.map(func(e): return e.moved)), all])
	check(Xeno.band_total(People13.record(w, int(b.id)), "child") >= children, "the children too")
	check_eq(_lives(w, a), 0, "nobody is left")
	_until(w, "the train is home", 1500, _idle_at(t, a))
	_books_ok()


## Without `by` the train is taken only when it is quicker; alone in the bunker the walkers' pace is as ever.
func test_an_evacuation_takes_the_quicker_way() -> void:
	for row in [[90, 72, true], [90, 20, false], [6, 60, false]]:
		var f := _row([int(row[0])], CIVIL, 100)
		var w: SimWorld = f[0]
		var t := _mtrain(w, f[1][0], TROOP)
		_ok(w, _evac(f[1][0], f[1][1], int(row[1]), {}), "%d over %d cells" % [row[1], row[0]])
		_run(w, C3.EVAC_TICKS + 1)
		check_eq(String(t.leg) == "source", row[2], "%d over %d cells: a train, or on foot" % [row[1], row[0]])
		_until(w, "there", 9000, _off(w))
		_books_ok()


## Walkers go at their own pace beside a train, and never take the places of those a train comes for.
func test_who_waits_for_a_train_does_not_walk() -> void:
	var f := _row([50], CIVIL, 200)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var t := _mtrain(w, f[1][1], TROOP)                             # it comes from the other end first
	_ok(w, _evac(a, f[1][1], 100), "100 people")
	var here := _lives(w, a)
	var moved: Array = []
	for i in 1300:
		var before := int(Evac13.running(w, int(a.id)).get("left", 0))
		_run(w, 1)
		var job := Evac13.running(w, int(a.id))
		if not job.is_empty() and before - int(job.left) == C3.EVAC_GROUP:
			moved.append(w.tick)
		if Squads.residents(t) > 0:
			break
	check_eq(moved.size(), 1, "100 less 72: one group of 20 at a time, 8 more: %s" % str(moved))
	_until(w, "all there", 9000, _off(w))
	check(absi(here - _lives(w, a) - 100) <= 4, "100 left and no more: %d of %d are here" % [_lives(w, a), here])
	check_eq(int(t.job.get("people", 0)), 0, "and the train is free")
	_books_ok()


func test_what_an_evacuation_says_and_refuses() -> void:
	var f := _row([20], CIVIL, 60)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	for bad in [5, null, [], {}, "road", true]:
		_refused(w, _evac(a, b, "all", {"by": bad}), NOT_VALID, "by %s" % str(bad))
	for bad in ["x", null, [], {}, 0, true]:
		check(w.preview_command(_evac(a, b, bad)) != "", "count %s" % str(bad))
		check(w.preview_command(_evac(a, b).merged({"to": bad}, true)) != "", "to %s" % str(bad))
		check(w.preview_command(_evac(a, b).merged({"from": bad}, true)) != "", "from %s" % str(bad))
	w.factions[0].stage = 9
	_refused(w, _evac(a, b), "The maglev terminal needs Stage 10.", "Stage 9")
	check_eq(w.preview_command(_evac(a, b, "all", {})), "", "on foot at any stage")
	w.factions[0].stage = 10
	_ok(w, _evac(a, b), "no train at all is no refusal")
	_run(w, C3.EVAC_TICKS + 1)
	check_eq([Evac13.page(w, 0, int(a.id)).reason, int(Evac13.page(w, 0, int(a.id)).moved)], ["No free train: they walk.", C3.EVAC_GROUP], "they walk")
	Maglev13.lose_terminal(w, int(a.id), -1, "test")
	_run(w, C3.EVAC_TICKS * 2)
	check_eq(Evac13.page(w, 0, int(a.id)).get("reason", ""), "%s has no maglev terminal: they walk." % Rail13.name_of(w, int(a.id)), "and without a terminal")
	_until(w, "there", 3000, _off(w))
	_refused(w, _evac(a, b), "Nobody lives in this bunker.", "nobody")
	check_eq(Evac13.page(w, 1, int(a.id)), {}, "the other side sees nothing")
	check(rejected_reason(do_cmd(w, 1, _evac(b, a).merged({"issuer": 1}, true))) != "", "and orders nothing")
	_books_ok()


func test_freight_leaves_an_evacuation_the_next_train() -> void:
	var f := _row([40], CIVIL, 200)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	_fill(w, a, "ore", 400)
	var t := _mtrain(w, a, ["mag_supply", "mag_troop"])
	_ok(w, _ship(a, b, "ore", 4, {"by": "maglev"}), "freight has the train")
	_ok(w, _keep_order(b, a, "ore", 300, {"by": "maglev"}), "and wants it again")
	_ok(w, _evac(a, b), "evacuate")
	_run(w, C3.EVAC_TICKS + 1)
	check(Squads.evac_waits(w, 0) and not Squads.evac_waits(w, 1), "it waits for a train")
	_until(w, "the plan says so", 210, func(): return String(Freight13.order_at(w, int(b.id), "ore").get("plan", "")) == Squads.EVAC_FIRST)
	_until(w, "the train takes people", 3000, func(): return t.job.has("people"))
	check(not Squads.evac_waits(w, 0), "it has one")
	check_eq(_stock(w, b), 100, "not ore")
	_until(w, "all there", 9000, _off(w))
	_until(w, "and the ore after them", 4000, func(): return _stock(w, b) == 300)
	_books_ok()


func test_stopped_while_they_board() -> void:
	for moment in ["called", "doors", "aboard", "running"]:
		var f := _row([40], CIVIL, 100)
		var w: SimWorld = f[0]
		var a: Dictionary = f[1][0]
		var b: Dictionary = f[1][1]
		var t := _mtrain(w, b if moment == "called" else a, TROOP)
		var here := _lives(w, a)
		var there := _lives(w, b)
		_ok(w, _evac(a, b, 72), "evacuate")
		_until(w, moment, 1500, func(): return String(t.leg) == "source" if moment == "called" else String(t.state) == "loading" if moment == "doors" else Squads.residents(t) >= 24 if moment == "aboard" else int(t.lk) >= 0)
		var on: int = Squads.residents(t)
		_ok(w, {"type": "evac13_stop", "issuer": 0, "from": int(a.id)}, "stop it")
		if moment == "doors":
			check_eq([on, t.job], [0, {}], "nobody aboard yet: it is free at once, and does not go there empty")
		_until(w, "the train is idle", 3000, func(): return String(t.state) == "idle")
		check(absi(_lives(w, b) - there - on) <= 2 and absi(_lives(w, a) - here + on) <= 2, "%s: %d were aboard and arrived, the others stayed: %d, %d" % [moment, on, _lives(w, a), _lives(w, b)])
		check_eq(Squads.residents(t), 0, "nobody is left in the train")
		check_eq(Mag.check(w), [] as Array[String], "%s: and no line is locked for nothing" % moment)
		_books_ok()


func test_called_back_or_put_on_hold() -> void:
	var f := _row([40], CIVIL, 60)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var t := _mtrain(w, a, TROOP)
	_ok(w, _evac(a, b, 72), "evacuate")
	_until(w, "some aboard", 400, func(): return Squads.residents(t) >= 24)
	_ok(w, _act(t, "recall"), "call it back")
	_until(w, "it is empty", 600, func(): return Squads.residents(t) == 0)
	check_eq(int(t.at), int(a.id), "where they came from")
	_run(w, C3.EVAC_TICKS + 1)
	check_eq(Evac13.page(w, 0, int(a.id)).reason, "The train was called back: they walk.", "and why")
	_until(w, "all there on foot", 3000, _off(w))
	check(String(t.state) == "idle", "no train takes them any more")
	_ok(w, _evac(b, a, 72), "and back")
	_until(w, "it is called", 110, func(): return t.job.has("people"))
	_ok(w, _act(t, "hold"), "hold")
	_until(w, "they do not wait for it", 700, func(): return int(Evac13.running(w, int(b.id)).get("moved", 0)) > 0)
	_until(w, "all there", 4000, _off(w))
	_ok(w, _act(t, "go"), "go on")
	_until(w, "it goes home empty", 2000, func(): return String(t.state) == "idle")
	_refused(w, _act(t, "recall"), "It has no job to call off.", "nothing to call off")
	_books_ok()


func test_a_cut_line_brings_them_home_and_they_walk() -> void:
	var f := _row([40], CIVIL, 60)
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var t := _mtrain(w, a, TROOP)
	_ok(w, _evac(a, b, 72), "evacuate")
	_until(w, "in the tunnel", 900, func(): return int(t.lk) >= 0 and int(t.mag.v) > 500)
	var on: int = Squads.residents(t)
	Rail13.cut_track(w, f[2][0], [30 if int(t.dir) > 0 else 9], "test")
	_until(w, "back", 1500, func(): return int(t.at) == int(a.id) and Mag._docked(t))
	check_eq(Squads.residents(t), on, "all still aboard")
	_until(w, "off again", 900, func(): return Squads.residents(t) == 0)
	_run(w, C3.EVAC_TICKS + 1)
	check_eq(Evac13.page(w, 0, int(a.id)).get("reason", "it is over"), "A train brought them back: they walk.", "the road is open: they walk")
	var evs := _until(w, "all there", 4000, _off(w))
	check_eq(evs.filter(func(e): return e.type == "Evac13").map(func(e): return [e.state, absi(int(e.moved) - 72) <= 2]), [["done", true]], "each counted once")
	_books_ok()


## The way on is cut while the train stands in a third bunker: after a while they get off there.
func test_cut_off_half_way_they_find_a_bed() -> void:
	var f := _row([20, 30], CIVIL, 60)
	var w: SimWorld = f[0]
	var t := _mtrain(w, f[1][0], TROOP)
	_ok(w, _evac(f[1][0], f[1][2], 72), "evacuate over a bunker between")
	_until(w, "in the first tunnel", 900, func(): return int(t.lk) == int(f[2][0]))
	Rail13.cut_track(w, f[2][1], [12], "test")
	_until(w, "it stands between", 900, func(): return int(t.at) == int(f[1][1].id) and Mag._docked(t))
	var there := _lives(w, f[1][1])
	_run(w, 200)
	check(Squads.residents(t) > 0 and String(t.reason).contains("the line is cut"), "it waits and says why: %s" % t.reason)
	_until(w, "they get off", 1500, func(): return Squads.residents(t) == 0)
	check(_lives(w, f[1][1]) >= there + 60, "in the bunker between")
	_until(w, "it is over", 5000, _off(w))
	_books_ok()


func test_a_bunker_falls() -> void:
	for how in ["goal", "goal_waiting", "source", "source_boarding"]:
		var f := _row([40, 25], CIVIL, 60)
		var w: SimWorld = f[0]
		var a: Dictionary = f[1][1]
		var b: Dictionary = f[1][2]
		_people(w, a, 80)
		var t := _mtrain(w, a, TROOP)
		_ok(w, _evac(a, b, 72), "evacuate")
		_until(w, how, 1500, func(): return Squads.residents(t) >= 24 if how in ["source_boarding", "goal_waiting"] else int(t.lk) >= 0 and int(t.mag.v) > 300)
		var on: int = Squads.residents(t)
		var falls: Dictionary = b if how.begins_with("goal") else a
		w.destroy(int(falls.id), "test")
		_check_books(w)                                            # the events of the fall itself are read with the next tick's: count here
		_run(w, C3.EVAC_TICKS + 1)                                 # Evac13 looks at each evacuation once in 100 ticks, as before the slice
		check(not w.entities.has(int(falls.id)) and not w.sys_state.has("evac13"), "%s: lost, and the evacuation over" % how)
		if how == "source_boarding":
			check(not w.sys_state.rail13.trains.has(int(t.id)), "the train in it is lost")
		else:
			_until(w, "%s: the train is empty" % how, 4000, func(): return Squads.residents(t) == 0)
			check(on > 0 and not int(t.at) == -1, "%d riders came through" % on)
		census = -1
		_run(w, 200)
		
		if how != "source_boarding":
			_books_ok()


func test_a_train_is_shot_with_people_in_it() -> void:
	var f := _row([40], CIVIL, 100)
	var w: SimWorld = f[0]
	var t := _mtrain(w, f[1][0], TROOP)
	_ok(w, _evac(f[1][0], f[1][1], 72), "evacuate")
	_until(w, "in the tunnel", 900, func(): return int(t.lk) >= 0 and int(t.mag.v) > 300)
	var on: int = Squads.residents(t)
	var here := _lives(w, f[1][0]) + _lives(w, f[1][1])
	w.events.clear()
	Trains13.damage(w, int(t.id), 99999, -1)
	var lost: Array = w.events.filter(func(e): return e.type == "Mag13PeopleLost")
	check_eq(lost.map(func(e): return [e.owners, int(e.people), int(e.link_id)]), [[[0], on, int(f[2][0])]], "%d riders are lost, once" % on)
	check_eq(_lives(w, f[1][0]) + _lives(w, f[1][1]), here, "nobody else")
	census -= on
	_until(w, "the evacuation ends", 3000, _off(w))
	_books_ok()


## Raiders in the terminal, no power, a bay shut: boarding and getting off stop where they are and go on afterwards.
func test_boarding_stops_and_goes_on() -> void:
	for how in ["raid", "power", "bay"]:
		for leg in ["source", "dest"]:
			var f := _row([20], CIVIL, 60)
			var w: SimWorld = f[0]
			var t := _mtrain(w, f[1][0], TROOP)
			_ok(w, _evac(f[1][0], f[1][1], 72), "evacuate")
			_until(w, "%s, %s" % [how, leg], 2500, func(): return String(t.leg) == leg and String(t.state) == ("loading" if leg == "source" else "unloading") and Squads.residents(t) in range(20, 60))
			var at: Dictionary = f[1][0] if leg == "source" else f[1][1]
			var T := _T(w, at)
			var bay := ""
			for b in T.bays:
				if String(T.bays[b].job.get("what", "")) == "people":
					bay = b
			check(bay != "", "a bay works for people")
			match how:
				"raid":
					T.held_by = 1
				"power":
					_power(w, at, false)
				"bay":
					T.bays[bay].open = false
			var on: int = Squads.residents(t)
			_run(w, 150)
			check(Squads.residents(t) == on and String(t.reason) != "", "%s, %s: it stands and says why: %s" % [how, leg, t.reason])
			T.held_by = -1
			if how == "power":
				_power(w, at, true)
			T.bays[bay].open = true
			_until(w, "all there", 4000, _off(w))
			_books_ok()


func test_riders_eat_and_breathe() -> void:
	var f := _row([60], CIVIL, 60)
	var w: SimWorld = f[0]
	var t := _mtrain(w, f[1][0], TROOP)
	_ok(w, _evac(f[1][0], f[1][1], 72), "evacuate")
	_until(w, "in the tunnel", 900, func(): return int(t.lk) >= 0 and int(t.mag.v) > 300)
	_power(w, f[1][1], false)
	var side: Dictionary = w.sys_state.food12.sides[0]
	var ate := int(side.total_eaten)
	var food := int(side.food)
	var car: Dictionary = t.cars[1]
	var acc := int(car.people.acc.get("meal", 0))
	for i in [1, 2]:                                               # 72 people: 3.6 a step, nothing is rounded away
		Squads.people_step(w)
		var due: int = (acc + i * 72 * C3.MEAL_PPM) / Xeno.PPM
		check_eq([int(side.total_eaten) - ate, food - int(side.food)], [due, due], "meals after %d steps, from the side's stock" % i)
	check_eq([int(car.people.health), int(car.people.dark) > 0], [100, true], "in the dark the car's own air lasts")
	for i in Squads.AIR_STEPS:
		Squads.people_step(w)
	check(int(car.people.health) < 100, "but not for ever")
	_power(w, f[1][1], true)
	var low := int(car.people.health)
	_run(w, 30)
	Squads.people_step(w)
	check(int(car.people.dark) == 0 and int(car.people.health) >= low, "with power they breathe again")
	side.food = 0
	Squads.people_step(w)
	check(int(car.people.health) < low + 2 or low >= 99, "hungry riders fall ill")
	side.food = 100000
	_until(w, "all there", 4000, _off(w))
	_books_ok()


func test_refugees_leave_a_place_for_riders() -> void:
	var f := _row([60], CIVIL, 60)
	var w: SimWorld = f[0]
	var t := _mtrain(w, f[1][0], TROOP)
	_ok(w, _evac(f[1][0], f[1][1], 72), "evacuate")
	_until(w, "in the tunnel", 900, func(): return int(t.lk) >= 0)
	var a: Dictionary = People13.record(w, int(f[1][0].id))
	Xeno.place_arrive(a, "adult", "idle", 200)
	a.pressure = 100
	var room := People13.capacity(f[1][1]) - _lives(w, f[1][1])
	check(room > 0, "%d beds" % room)
	for i in 200:
		People13._refugees(w, int(f[1][0].id), [int(f[1][0].id), int(f[1][1].id)])
	check_eq(People13.capacity(f[1][1]) - _lives(w, f[1][1]), mini(room, 72), "the beds of the riders stay free")


# ---------------------------------------------------------------- soldiers
func test_soldiers_and_their_floors() -> void:
	var f := _row([20])
	var w: SimWorld = f[0]
	var a: Dictionary = f[1][0]
	var b: Dictionary = f[1][1]
	var men := _soldiers(a).slice(0, 4)
	keep = men.duplicate()
	for unit in Understrike.bunked_infantry(a):
		if int(unit.id) == men[0]:
			unit.hp = 7
			unit.wounded = true
	var t := _mtrain(w, a, TROOP)
	var other := _mtrain(w, a, TROOP)
	a.understrike_floors[1].blockage = {"left": 100}
	_refused(w, _send(a, b, {"squads": men}), "The soldiers do not get to the terminal: The way through B2 is blocked.", "a collapsed stairway")
	a.understrike_floors[1].erase("blockage")
	_ok(w, _send(a, b, {"squads": men}), "four soldiers")
	_refused(w, _send(a, b, {"squads": [men[0]]}), "These soldiers already wait for %s." % (t.name if t.job.has("squad") else other.name), "not twice")
	var used: Dictionary = t if t.job.has("squad") else other
	a.understrike_floors[1].blockage = {"left": 100}
	_run(w, 300)
	check_eq(used.cars[1].squad.size(), 0, "nobody climbs through the rubble")
	check(not _T(w, a).actors.values().any(func(x): return String(x.kind) == "squad"), "and nobody is on the way down")
	a.understrike_floors[1].erase("blockage")
	_until(w, "under way", 1500, func(): return int(used.lk) >= 0)
	check_eq(used.cars[1].squad.size(), 4, "all four")
	_refused(w, _send(a, b, {"squads": [men[0]]}), "Choose soldiers who rest in this bunker.", "who rides takes no order")
	b.understrike_floors[1].blockage = {"left": 100}
	_until(w, "they rest there", 2500, func(): return men.all(func(id): return _soldiers(b).has(id)))
	for unit in Understrike.bunked_infantry(b):
		if men.has(int(unit.id)):
			check_eq(Understrike.infantry_floor(b, unit), int(_T(w, b).floor_id), "no way up: they stay on the terminal's floor")
		if int(unit.id) == men[0]:
			check_eq([int(unit.hp), unit.wounded], [7, true], "a wounded one is as before")
	_books_ok()


# ---------------------------------------------------------------- saves
func _saved(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))


func test_saved_in_every_phase_it_goes_on_like_the_match_that_was_not_loaded() -> void:
	var f := _row([24, 16], CIVIL, 120)
	var w: SimWorld = f[0]
	var bs: Array = f[1]
	_fill(w, bs[0], "ore", 400)
	_mtrain(w, bs[0], TROOP)
	_mtrain(w, bs[1], ["mag_supply", "mag_troop"])
	var orders := {3: _evac(bs[0], bs[2]), 5: _keep_order(bs[1], bs[0], "ore", 200, {"by": "maglev"}), 1500: _keep_order(bs[1], bs[0], "ore", 300)}
	var hashes: Array = []
	var saves: Array = []
	var seen := {}
	for i in 2600:
		if orders.has(i):
			_ok(w, orders[i], "order at %d" % i)
		if i == 900:
			Rail13.cut_track(w, f[2][1], [7], "test")
		if i == 1300:
			_relay(w, f[2][1])
		var job := Evac13.running(w, int(bs[0].id))
		for id in Mag.ids(w):
			var t: Dictionary = w.sys_state.rail13.trains[id]
			var s := [t.state, t.leg, t.job.has("people"), Squads.residents(t) > 0, int(t.lk) >= 0, job.has("wants"), job.has("walk")]
			if not seen.has(s):
				seen[s] = true
				saves.append([i, _saved(w), s])
		_run(w, 1)
		hashes.append(w.state_hash())
	check(saves.size() >= 12, "%d kinds of moments saved" % saves.size())
	check(seen.keys().any(func(s): return s[0] == "loading" and s[3]) and seen.keys().any(func(s): return s[0] == "unloading" and s[3]), "in the middle of boarding and of getting off")
	for s in saves:
		var twin: SimWorld = s[1]
		var bad := -1
		for i in range(int(s[0]), mini(int(s[0]) + 330, 2600)):
			if i > int(s[0]):
				if orders.has(i):
					do_cmd(twin, 0, orders[i])
				if i == 900:
					Rail13.cut_track(twin, f[2][1], [7], "test")
				if i == 1300:
					_relay(twin, f[2][1])
			twin.step()
			if twin.state_hash() != hashes[i]:
				bad = i
				break
		check_eq(bad, -1, "saved at %d in %s" % [int(s[0]), str(s[2])])
	_books_ok()


# ---------------------------------------------------------------- random play
func test_random_play_a() -> void:
	_random(3)


func test_random_play_b() -> void:
	_random(11)


func test_random_play_c() -> void:
	_random(24)


func _random(seed_no: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var w := _mag(CIVIL)
	var bs := _bunkers(w, 5)
	for e in bs:
		_terminal(w, e)
		_fill(w, e, "ore", 300)
	var lids := [_maglev(w, bs[0], bs[1], 14), _maglev(w, bs[1], bs[2], 30), _maglev(w, bs[2], bs[3], 18), _maglev(w, bs[3], bs[0], 25), _maglev(w, bs[3], bs[4], 12)]
	_run(w, 1)
	w.sys_state.food12.sides[0].food = 100000
	for e in bs:
		_people(w, e, 40)
		_mtrain(w, e, ["mag_supply", "mag_troop"])
	_mtrain(w, bs[0], ["mag_troop", "mag_troop"])
	_park(w, bs[1], Freight13.CARRIER, 0)
	var taken := {}
	var why := {}
	for i in 220:
		var live: Array = bs.filter(func(e): return w.entities.has(int(e.id)))
		var a: Dictionary = live[rng.randi() % live.size()]
		var b: Dictionary = live[rng.randi() % live.size()]
		var by: Dictionary = [{}, {"by": "maglev"}][rng.randi() % 2]
		var trains := Mag.ids(w)
		var t: Dictionary = w.sys_state.rail13.trains[trains[rng.randi() % trains.size()]]
		var men := _soldiers(a)
		var cmds: Array = [_evac(a, b, [20, 60, "all"][rng.randi() % 3], by), _evac(a, b, "all", by), {"type": "evac13_stop", "issuer": 0, "from": int(a.id)}, _ship(a, b, "ore", 1 + rng.randi() % 8, by),
			_keep_order(a, b, "ore", 50 * (rng.randi() % 6), by), _act(t, ["hold", "go", "go", "recall"][rng.randi() % 4]), _send(a, b, {"squads": men.slice(0, 1 + rng.randi() % 6)})]
		var cmd: Dictionary = cmds[rng.randi() % cmds.size()]
		var said := w.preview_command(cmd)
		check_eq(rejected_reason(do_cmd(w, 0, cmd)), said, "the look and the order agree: %s" % cmd.type)
		_check_books(w)
		var into: Dictionary = taken if said == "" else why
		into[cmd.type if said == "" else said] = int(into.get(cmd.type if said == "" else said, 0)) + 1
		match rng.randi() % 30:
			0, 1:
				Rail13.cut_track(w, lids[rng.randi() % 5], [rng.randi() % 9], "random")
			2, 3, 4:
				for lid in lids:
					if w.sys_state.rail13.tracks.has(lid):
						_relay(w, lid)
			5:
				if not _T(w, a).is_empty():
					_T(w, a).held_by = 1                            # raiders in the terminal
			6, 7:
				for T in w.sys_state.maglev13.terminals.values():
					T.held_by = -1
			8:
				if live.size() > 3 and i > 100:
					w.destroy(int(a.id), "random")
					_check_people_after_a_fall(w)
		_run(w, rng.randi() % 60)
		if first_error != "":
			break
	for T in w.sys_state.maglev13.terminals.values():
		T.held_by = -1
	for lid in lids:
		if w.sys_state.rail13.tracks.has(lid):
			_relay(w, lid)
	for id in Mag.ids(w):
		w.sys_state.rail13.trains[id].hold = false
	w.sys_state.network13.erase("orders")
	var quiet := func(): return not w.sys_state.has("evac13") and Mag.ids(w).all(func(id): return Mag._free(w.sys_state.rail13.trains[id]))   # empty, and idle or without a way to its home (the bunker between them fell)
	_run(w, 9000, quiet)
	check(quiet.call(), "seed %d: with no new orders everybody arrives: %s %s" % [seed_no, str(w.sys_state.get("evac13", {})), str(Mag.ids(w).map(func(id):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		return [t.name, t.state, t.leg, int(t.at), int(t.home), t.berth, t.reason, Squads.residents(t)]))])
	check(taken.has("evac13_start") and taken.has("network13_ship") and taken.has("network13_keep") and taken.has("maglev13_order") and taken.has("maglev13_send"), "seed %d: %s, refused: %s" % [seed_no, str(taken), str(why)])
	check(not w.match_state.ended, "seed %d: the match goes on" % seed_no)
	check_eq(first_error, "", "seed %d: every unit, good and resident counted once on every tick" % seed_no)


## A bunker fell between two ticks: its people and those in its trains are gone; the count begins anew from what is left.
func _check_people_after_a_fall(w: SimWorld) -> void:
	w.events.clear()
	census = -1
	_check_books(w)


# ---------------------------------------------------------------- cost
func test_twelve_bunkers_cost_little() -> void:
	var w := _mag(CIVIL)
	var bs: Array = []
	for y in range(6, int(w.map.h) - 6, 7):                        # a side's own land has room for seven: these stand anywhere
		for x in range(6, int(w.map.w) - 6, 7):
			var free: bool = w.entities.values().all(func(e): return Vector2(e.get("pos", Vector2.ZERO)).distance_to(Vector2(x, y)) > 5.0)
			if bs.size() < 12 and free:
				bs.append(_bunker(w, Vector2i(x, y)))
	check_eq(bs.size(), 12, "twelve bunkers")
	for e in bs:
		_terminal(w, e)
		_fill(w, e, "ore", 300)
	for i in 12:
		_maglev(w, bs[i], bs[(i + 1) % 12], 20)
	w.step()
	w.sys_state.food12.sides[0].food = 100000
	for i in 12:
		_people(w, bs[i], 80)
		_mtrain(w, bs[i], ["mag_supply", "mag_troop"])
		if i % 2 == 0:
			_ok(w, _evac(bs[i], bs[i + 1]), "evacuate %d" % i)
		_ok(w, _keep_order(bs[i], bs[(i + 5) % 12], "ore", 400, {"by": "maglev"} if i % 3 > 0 else {}), "keep %d" % i)
	var spent := {"evac": 0, "people": 0}
	var plans: Array = []
	for i in 1200:
		w.step()
		var t0 := Time.get_ticks_usec()                            # a second round on a copy-free state: none of these changes anything off its own tick
		for e in bs:
			Squads.coming(w, int(e.id))
		var t1 := Time.get_ticks_usec()
		for job in w.sys_state.get("evac13", {}).values():
			Squads.promised(w, job)
			Squads.aboard(w, job)
		var t2 := Time.get_ticks_usec()
		if i % 100 == 50:                                          # the sim plans each order once in 100 ticks, one after the other
			for order in w.sys_state.network13.orders.values():
				var t3 := Time.get_ticks_usec()
				Mag.plan(w, 0, int(order.source), int(order.bunker), {"goods": {"ore": 100}}, {})
				plans.append(Time.get_ticks_usec() - t3)
		spent.people += t1 - t0
		spent.evac += t2 - t1
	plans.sort()
	print("    twelve bunkers, 13 trains, microseconds: coming for one bunker %d (asked once in 200 ticks), promised and aboard of all evacuations %d, one plan: median %d, longest %d" % [
		spent.people / 1200 / 12, spent.evac / 1200, plans[plans.size() / 2], plans[-1]])
	check(spent.people / 1200 / 12 < 500 and spent.evac / 1200 < 2500 and int(plans[plans.size() / 2]) < 15000, "little: %s" % str(spent))
