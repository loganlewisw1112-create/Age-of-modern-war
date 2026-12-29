extends "res://tests/rail13_base.gd"
## G13 slice 9 (job V2): what moves in the maglev terminal and on its lines (presentation/view/maglev_yard13.gd, maglev_link13.gd, grid_view13.gd). The picture is the state: trains, cars,
## machines, vehicles, soldiers, aircraft and the heavy strip stand where the simulation has them; nothing jumps, nothing runs without a cause, nothing is shown to the other side.

const Maglev13 = preload("res://sim/systems/maglev13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const M = preload("res://presentation/view/maglev_floor13.gd")
const Y = preload("res://presentation/view/maglev_yard13.gd")
const L = preload("res://presentation/view/maglev_link13.gd")
const G = preload("res://presentation/view/grid_view13.gd")
const MagArt13 = preload("res://presentation/art/mag_art13.gd")
const Mag = preload("res://sim/systems/mag_trains13.gd")
const Mod = preload("res://sim/systems/mag_modules13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const P = preload("res://sim/systems/yard_plan13.gd")
const VIEWS := ["maglev", "maglev_rooms", "maglev_throat", "maglev_heavy"]

var clock := 0.0
var keep: Array = []             # vehicles that must exist once


func _dig(w: SimWorld, e: Dictionary, n: int) -> void:
	while (e.understrike_floors as Array).size() < n:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
		e.understrike_floors[-1].vehicles = []


func _term(w: SimWorld, e: Dictionary, mods: Array, air: Array) -> Dictionary:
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


## Two terminals and a whole line of this length: [w, a, b, link id, terminal a, terminal b].
func _pair(mods: Array = [], air: Array = [], length := 14) -> Array:
	var w := _world({"maglev13": true, "airwing13": true, "strike13": true, "practice13_s8": true, "victory": "endless"})
	for key in ["ammo", "fuel"]:
		w.factions[0].stock[key] = int(w.factions[0].stock.get(key, 0)) + 20000
	var bs := _bunkers(w, 2)
	var Ta := _term(w, bs[0], mods, air)
	var Tb := _term(w, bs[1], mods, air)
	var lid := _link(w, bs[0], bs[1], length, false)
	w.sys_state.network13.links[lid].lined = true
	SimWorld.Network13.Rail13._lay(w, lid, int(bs[0].id), "maglev")
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = int(t.length)
	t.laying = false
	for i in int(t.length):
		Maglev13.on_tile(t, i)
	w.run_ticks(2)
	return [w, bs[0], bs[1], lid, Ta, Tb]


func _train(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	var id := Mag.add(w, int(e.id), cars)
	check(id >= 0, "a track for the new train")
	return w.sys_state.rail13.trains.get(id, {})


func _send(w: SimWorld, from: Dictionary, to: Dictionary, load: Dictionary) -> void:
	for key in load.get("goods", {}):
		_fill(w, from, key, int(load.goods[key]))
	var evs := do_cmd(w, 0, {"type": "maglev13_send", "issuer": 0, "building_id": int(from.id), "to": int(to.id), "load": load})
	check_eq(rejected_reason(evs), "", "sent")


func _open(w: SimWorld, e: Dictionary) -> void:
	MagArt13.shared()
	Y.seen = {}
	Y._where = -1
	Y._step_at = -1.0
	Y._view_t = -1.0
	clock += 100.0
	Y.clock_test = clock
	Y.read(w, e)
	Y.step(0.0)


## One tick of the world and the pictures of it.
func _tick(w: SimWorld, e: Dictionary, n := 1) -> void:
	for i in n:
		w.run_ticks(1)
		Y.read(w, e)
		for k in 3:
			clock += 1.0 / 60.0
			Y.clock_test = clock
			Y.step(0.0)


func _shut() -> void:
	Y.seen = {}
	Y._trains.clear()
	Y._units.clear()
	Y._off.clear()
	Y._where = -1
	Y.clock_test = -1.0


func _names(view: String) -> Array:
	return Y.movers(view, 0.0).map(func(q): return String(q[0]))


func _seen_train(id: int) -> Dictionary:
	for t in Y.seen.trains:
		if int(t.id) == id:
			return t
	return {}


# ---------------------------------------------------------------- trains
func test_a_train_never_jumps_between_the_line_and_its_berth() -> void:
	for end in [1, 2]:      # there and home again, seen from the terminal it leaves and from the one it comes to
		var a := _pair()
		var w: SimWorld = a[0]
		var t := _train(w, a[1], ["mag_supply"])
		_open(w, a[end])
		var side: String = Maglev13.throat(w.sys_state.rail13.tracks[a[3]], int(a[end].id))
		_send(w, a[1], a[2], {"goods": {"ore": 60}})
		var was := {}
		var most := 0.0
		var sides := {}
		var been := false      # the simulation has had it at the other end
		var stood := false
		var out := 0
		for i in 4000:
			_tick(w, a[end])
			if Y._trains.has(int(t.id)):
				var m: Dictionary = Y._trains[int(t.id)]
				if was.is_empty() and (end == 2 or out > 0):
					check(float(m.x) > (340.0 if m.side == "W" else 200.0), "it comes in sight far away (%.0f m)" % float(m.x))
				if not was.is_empty():
					most = maxf(most, absf(float(m.x) - float(was.x)))
					check(String(m.track) == String(was.track) or float(m.x) >= Y.split(String(was.side), 2) - 1.0, "it changes tracks only where they are one (%s)" % m)
				was = m.duplicate()
				if float(m.x) > 1.0:
					sides[String(m.side)] = true
			elif not was.is_empty():
				check(float(was.x) > (400.0 if was.side == "W" else 200.0), "it goes out of sight far away (%.0f m)" % float(was.x))
				was = {}
				out += 1
			var here: bool = int(t.lk) < 0 and String(t.mag.phase) == ""
			if here and int(t.at) == int(a[2].id):
				been = true
				if end == 2 and Y.there(int(t.id)):
					stood = true
					check(bool(_seen_train(int(t.id)).get("stand", false)) and float(Y._trains[int(t.id)].x) < 0.6, "it stands at the platform")
			if first_error != "" or (been and here and int(t.at) == int(a[1].id) and (Y.there(int(t.id)) if end == 1 else not Y._trains.has(int(t.id)))):
				break
		_tick(w, a[end], 60)
		check(been, "it was there")
		check_eq(int(t.at), int(a[1].id), "and came home")
		check(most > 1.0 and most <= 6.0, "no more than 6 m in a tick (%.2f)" % most)      # 3.84 m a tick is the fastest (contract), 5.5 when it catches up
		check_eq(sides.keys(), [side], "through the throat the line ends in")
		check_eq(out, 1, "out of sight once")
		if end == 2:
			check(stood, "seen standing")
		else:
			check(absf(Y.head(int(t.id)) - Y.HEAD) < 0.05, "it stands with its nose at the stand (%.2f)" % Y.head(int(t.id)))
		if first_error != "":
			break
	_shut()


func test_the_scale_is_the_same_in_the_link_and_in_the_throat() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var t := _train(w, a[1], ["mag_supply"])
	var T: Dictionary = a[4]
	var track: Dictionary = w.sys_state.rail13.tracks[a[3]]
	t.state = "run"
	t.berth = "A1"
	t.mag.block = [[int(a[1].id), Maglev13.throat(track, int(a[1].id))]]
	t.mag.phase = "out"
	t.mag.way = Mag.THROAT
	var last := float(Y.train_at(w, T, t).goal)
	check_eq(last, 10.08, "the end of the throat, metres from the stand")
	t.mag.phase = ""
	t.mag.reserve = {int(a[1].id): "A1"}
	t.lk = int(a[3])
	t.pos = 0 if int(track.a) == int(a[1].id) else int(track.length) * 1000
	t.dir = 1 if int(track.a) == int(a[1].id) else -1
	check_eq(float(Y.train_at(w, T, t).goal), last, "the same place as the beginning of the line")
	t.pos += int(t.dir) * 3000
	check_eq(float(Y.train_at(w, T, t).goal), last + 12.0, "three tiles on: twelve metres")
	check(not bool(Y.train_at(w, T, t).wait), "a train that leaves waits for nobody")


func test_a_train_that_may_not_run_in_stands_before_the_switch() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var t := _train(w, a[1], ["mag_supply"])
	var side: String = Maglev13.throat(w.sys_state.rail13.tracks[a[3]], int(a[2].id))
	_send(w, a[1], a[2], {"goods": {"ore": 60}})
	_open(w, a[2])
	for i in 2500:      # the wreck lies there before the view sees the train
		w.run_ticks(1)
		if int(t.lk) >= 0:
			break
	a[5]["hurt"] = {side: {"hp": 0, "wreck": true}}
	check(Y.refused(w, a[5], t, side, "A1"), "the wreck keeps it out")
	for i in 2500:
		_tick(w, a[2])
		if String(t.state) == "held":
			break
	check_eq(String(t.state), "held", "it is held")
	_tick(w, a[2], 60)
	check(Y._trains.has(int(t.id)), "in sight")
	if first_error != "":
		return
	if side == "W":
		check(float(Y._trains[int(t.id)].x) >= Y.STOP - 1.0, "before the first switch (%.0f m)" % float(Y._trains[int(t.id)].x))
	check(not Y.there(int(t.id)) or side == "E", "and it is not in its berth")
	check(Y.movers("maglev", 0.0).all(func(q): return not String(q[0]).begins_with("supply")) or side == "E", "no car of it is in the hall")
	a[5].erase("hurt")
	for i in 1200:
		_tick(w, a[2])
		if not _seen_train(int(t.id)).is_empty() and _seen_train(int(t.id)).stand and Y.there(int(t.id)):
			break
	check(Y.there(int(t.id)), "then it runs in and stands (%s)" % [Y._trains.get(int(t.id))])
	_shut()


func test_a_held_place_and_a_wait_give_the_track_no_second_train() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var one := _train(w, a[2], ["mag_supply"])
	var t := _train(w, a[1], ["mag_supply"])
	check(Y.refused(w, a[5], t, "W", String(one.berth)), "a train stands on that track")
	check(not Y.refused(w, a[5], t, "W", "A2" if one.berth == "A1" else "A1"), "the other one is free")
	a[5]["throats"] = {"W": {"train": int(one.id), "s1": "main", "s2": "A1", "t": 0}}
	check(Y.refused(w, a[5], t, "W", "A2" if one.berth == "A1" else "A1"), "another train runs through the throat")
	a[5].throats.W.train = int(t.id)
	check(not Y.refused(w, a[5], t, "W", String(one.berth)), "its own turn")


func test_a_train_changes_tracks_only_beyond_the_switches() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var t := _train(w, a[1], ["mag_supply"])
	_open(w, a[1])
	var old := String(t.berth)
	var row := _seen_train(int(t.id))
	check(not row.is_empty() and bool(row.stand), "it stands in its berth")
	row.track = "A2" if old == "A1" else "A1"
	var far := 0.0
	for i in 2400:
		clock += 1.0 / 60.0
		Y.clock_test = clock
		Y.step(0.0)
		var m: Dictionary = Y._trains[int(t.id)]
		if String(m.track) == old:
			far = float(m.x)
		elif absf(float(m.x)) < 0.01:
			break
	check(far >= Y.split("W", 2) - 5.0, "out to where the tracks are one (%.0f m)" % far)
	check_eq([Y._trains[int(t.id)].track, Y.there(int(t.id))], [row.track, true], "and in again on the other")
	_shut()


func test_the_aircraft_crane() -> void:
	Y.seen = {"tick": 10, "dark": false, "mods": {"air": {"crafts": []}}}
	Y.clock_test = 5.0
	Y._read_at = 5.0
	var job := func(dir: String, done: int, n: int) -> Dictionary: return {"dir": dir, "done": done, "n": n, "per": 60, "pause": ""}
	check_eq(Y.crane_at(job.call("in", 0, 1), 75.0), [25, -1.0], "no aircraft there: it waits at the crossing, empty")
	Y.seen.mods.air.crafts = [{"id": 1, "phase": "crane", "t": 60}]
	check_eq(Y.crane_at(job.call("in", 0, 1), 79.0), [25, -1.0], "the aircraft is there and still on its cart")
	Y.seen.mods.air.crafts[0].t = 30
	check_eq(Y.crane_at(job.call("in", 0, 1), 79.0), [39, 0.5], "half way")
	check_eq(Y.crane_at(job.call("out", 0, 1), 50.0), [39, 0.5], "half way back")
	check(float(Y.crane_at(job.call("out", 0, 1), 20.0)[1]) < 0.0, "nothing hangs while the clamps open")
	for dir in ["in", "out"]:
		for n in [1, 2]:
			Y.seen.mods.air.crafts = []
			var was := 13
			var gone := 0
			for done in n + 1:      # the crane never jumps, whoever waits for whom
				var from: int = 0 if done == 0 else C9.BAY_OPEN + done * 60
				for g in range(from, C9.BAY_OPEN + (done + 1) * 60 if done < n else from + C9.BAY_OPEN + 1):
					var now := int(Y.crane_at(job.call(dir, done, n), float(g))[0])
					check(mini(posmod(now - was, 48), posmod(was - now, 48)) <= 2, "%s %d of %d at %d: picture %d after %d" % [dir, done, n, g, now, was])
					was = now
					gone = g
				if dir == "in" and done < n:
					for left in range(59, -1, -1):
						Y.seen.mods.air.crafts = [{"id": 1, "phase": "crane", "t": left}]
						var now := int(Y.crane_at(job.call(dir, done, n), float(gone))[0])
						check(mini(posmod(now - was, 48), posmod(was - now, 48)) <= 2, "a lift, %d left: picture %d after %d" % [left, now, was])
						was = now
					Y.seen.mods.air.crafts = []
			check_eq(was, 13, "at rest again")
	_shut()


# ---------------------------------------------------------------- cars
func test_what_lies_on_a_car_is_what_is_on_board() -> void:
	var job := func(done: int, n: int, dir: String, gone := 100) -> Dictionary: return {"bay": "A1:2", "what": "goods", "dir": dir, "gone": gone, "total": 200, "done": done, "n": n, "per": 10, "pause": ""}
	var car := func(kind: String, more := {}) -> Dictionary: return {"kind": kind, "n": 0, "key": "", "units": [], "crafts": 0, "people": 0, "job": {}}.merged(more, true)
	var rows := [
		[car.call("supply"), "A1", true, "set", ["supply", "set", ""], "shut and at rest"],
		[car.call("supply"), "A1", true, "run", ["supply", "run", ""], "hovering"],
		[car.call("supply", {"n": 5, "job": job.call(0, 10, "in")}), "A1", true, "set", ["supply", "south", "empty"], "loading begins"],
		[car.call("supply", {"n": 5, "job": job.call(4, 10, "in")}), "A1", true, "set", ["supply", "south", "half"], "half loaded"],
		[car.call("supply", {"n": 10, "job": job.call(10, 10, "in")}), "A1", true, "set", ["supply", "south", "full"], "full"],
		[car.call("supply", {"n": 10, "job": job.call(0, 10, "out")}), "A2", true, "set", ["supply", "south", "full"], "unloading begins"],
		[car.call("supply", {"n": 10, "job": job.call(10, 10, "out")}), "A2", true, "set", ["supply", "south", "empty"], "unloaded"],
		[car.call("supply", {"n": 5, "job": job.call(4, 10, "in", 2)}), "A1", true, "set", ["supply", "set", ""], "its sides are still shut"],
		[car.call("supply", {"n": 5, "job": job.call(4, 10, "in")}), "A1", false, "run", ["supply", "run", ""], "the train is not there yet"],
		[car.call("bulk", {"n": 5, "key": "ore", "job": job.call(9, 10, "in")}), "A1", true, "set", ["bulk", "open", "ore"], "ore"],
		[car.call("bulk", {"n": 5, "key": "rare_metals", "job": job.call(9, 10, "in")}), "A1", true, "set", ["bulk", "open", "rare"], "rare metals"],
		[car.call("fuel", {"n": 5, "key": "water"}), "A1", true, "set", ["fuel", "set", "water"], "water"],
		[car.call("troop", {"job": job.call(0, 0, "in").merged({"what": "squad"}, true)}), "A2", true, "set", ["troop", "north", ""], "doors to the platform of track A2"],
		[car.call("troop", {"job": job.call(0, 0, "in").merged({"what": "squad"}, true)}), "A1", true, "set", ["troop", "south", ""], "and of A1"],
		[car.call("wyvern"), "A1", true, "run", ["wyvern", "run", "empty"], "no aircraft"],
		[car.call("wyvern", {"crafts": 1}), "A1", true, "run", ["wyvern", "run", ""], "an aircraft"],
		[car.call("vehicle", {"units": [{}]}), "A1", true, "run", ["vehicle", "run", "0"], "the vehicles are drawn as themselves"],
	]
	var art = MagArt13.shared()
	for q in rows:
		var got: Array = Y.car_look(q[0], q[1], q[2], q[3])
		check_eq(got, q[4], q[5])
		check(art.look("cars_hall", got[0], got[1], got[2]) != "", "the approved art has it: %s" % [got])


func test_every_car_type_has_a_picture() -> void:
	var art = MagArt13.shared()
	for type in C9.CARS:
		check(Y.KINDS.has(type), type + " is known")
		for st in ["run", "set"]:
			for n in [0, 1]:
				var l: Array = Y.car_look({"kind": Y.KINDS.get(type, ""), "n": n, "key": "", "units": [], "crafts": n, "people": 0, "job": {}}, "A1", true, st)
				check(art.look("cars_hall", l[0], l[1], l[2]) != "", "%s %s" % [type, l])


# ---------------------------------------------------------------- machines
func test_idle_machines_are_at_rest() -> void:
	var a := _pair(["storage", "air", "service"], ["air_wyvern"])
	_open(a[0], a[1])
	_tick(a[0], a[1], 5)
	check_eq(Y.movers("maglev", 0.0).filter(func(q): return not String(q[0]).begins_with("cart")), [], "the hall: nothing moves")
	check_eq(Y.movers("maglev_heavy", 0.0), [], "no strip, nothing on it")
	check_eq(_names("maglev_throat").filter(func(n): return not n.begins_with("switch") and not n.begins_with("route")), [], "the throat: only the state of its switches")
	check_eq(_names("maglev_rooms").filter(func(n): return n.begins_with("stk") or n.begins_with("stored") or n.begins_with("rewing") or n.begins_with("stall") or n.begins_with("cradle")), [], "nothing stored, no aircraft")
	check_eq(Y.placed(), [], "nobody there")
	_shut()


func test_bays_work_when_the_simulation_says_so() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var t := _train(w, a[1], ["mag_vehicle", "mag_supply", "mag_supply"])
	var id: int = int(_park(w, a[1], "ifv", 0).id)
	keep.append(id)
	_open(w, a[1])
	_send(w, a[1], a[2], {"vehicles": [id], "goods": {"ore": 60}})
	var saw := {}
	for i in 3000:
		_tick(w, a[1])
		var hall: Array = Y.movers("maglev", 0.0)
		var names := hall.map(func(q): return String(q[0]))
		var goods: Array = (a[4].bays as Dictionary).values().filter(func(b): return not (b.job as Dictionary).is_empty() and b.job.what == "goods")
		if names.any(func(n): return n.begins_with("hoist")):
			check(not goods.is_empty(), "no hoist without a job")
			saw["hoist"] = true
		for c in _seen_train(int(t.id)).get("cars", []):
			if c.kind == "vehicle" and not (c.units as Array).is_empty():
				saw["aboard"] = true
				check(Y.placed().any(func(p): return p.car and int(p.unit.id) == id), "the vehicle on the car is drawn")
				check_eq(Y.placed().filter(func(p): return int(p.unit.id) == id).size(), 1, "once")
		for u in Y.seen.units:
			var row: Array = Maglev13.Yard13.rows(w, a[4]).filter(func(q): return int(q.id) == int(u.id))
			check(not row.is_empty() and Vector3(row[0].at[0], row[0].at[1], row[0].at[2]).is_equal_approx(u.at * 1000.0), "where the simulation has it")
			saw["drives"] = true
		if first_error != "" or int(t.lk) >= 0:
			break
	for k in ["aboard", "drives"]:
		check(saw.has(k), "seen: " + k)
	check(saw.has("hoist") or not String(t.berth).begins_with("A"), "seen: the hoists")
	_shut()


func test_a_film_is_not_begun_anew_when_the_view_opens() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var t := _train(w, a[1], ["mag_vehicle", "mag_supply", "mag_supply"])
	_open(w, a[1])
	_send(w, a[1], a[2], {"goods": {"ore": 60}})
	for i in 1500:
		_tick(w, a[1])
		if _names("maglev").any(func(n): return n.begins_with("hoist_")):
			break
	_tick(w, a[1], 17)
	var was: Array = Y.movers("maglev", 0.0).filter(func(q): return String(q[0]).begins_with("hoist"))
	check(not was.is_empty(), "the hoists work (%s)" % t.state)
	_open(w, a[1])      # shut and opened again in the same tick
	var now: Array = Y.movers("maglev", 0.0).filter(func(q): return String(q[0]).begins_with("hoist_") and not String(q[0]).begins_with("hoist_load"))
	was = was.filter(func(q): return not String(q[0]).begins_with("hoist_load"))
	check_eq(now.size(), was.size(), "the same hoists")
	for i in mini(now.size(), was.size()):
		var off := posmod(int(was[i][1]) - int(now[i][1]), 48)
		check(int(now[i][1]) >= 0 and mini(off, 48 - off) <= 1, "the same picture of the same work, to one (%s, %s)" % [now[i], was[i]])
	_shut()


func test_no_power_stops_the_picture() -> void:
	var a := _pair()
	_open(a[0], a[1])
	check(not bool(Y.seen.dark), "power")
	Maglev13.floor_of(a[0], a[4]).room.cut13 = true
	check(Y.look(a[0], a[4]).dark, "none: nothing runs on between two copies")
	Maglev13.floor_of(a[0], a[4]).room.erase("cut13")
	Maglev13.floor_of(a[0], a[4]).occupied_by = 1
	check(Y.look(a[0], a[4]).dark, "raiders hold it")
	Maglev13.floor_of(a[0], a[4]).erase("occupied_by")
	_shut()


func test_tables_and_sidings() -> void:
	var a := _pair()
	_open(a[0], a[1])
	var car: Dictionary = (_train(a[0], a[1], ["mag_supply"]).cars[1] as Dictionary).duplicate(true)
	a[4].siding.H1 = [car]
	a[4].tables.T1.merge({"st": "to_siding", "t": C9.TABLE_TICKS - 24}, true)
	a[4].tables.T1.car = car.duplicate(true)
	Y.seen = Y.look(a[0], a[4])
	var art = MagArt13.shared()
	var got: Array = Y.movers("maglev", 0.0).filter(func(q): return String(q[0]) == "supply_set")
	var mid: Vector2 = art.hall_spot("maglev", Y.TABLE_F, lerpf(33.1, 22.5, 24.0 / C9.TABLE_TICKS))
	var side: Vector2 = art.hall_spot("maglev", Y.SIDING_F, 22.5)
	check(got.any(func(q): return Vector2(q[2]).distance_to(mid) < 6.0), "a car a quarter of the way on the table")
	check(got.any(func(q): return Vector2(q[2]).distance_to(side) < 6.0), "a car on the siding")
	check(_names("maglev").has("table_t1"), "the table is out of its place")
	check(not _names("maglev").has("table_t2"), "the other one is not")
	_shut()


# ---------------------------------------------------------------- vehicles and what stands before them
func test_ramps_underpass_and_cars_hide_what_they_hide() -> void:
	var box := Rect2(-5000, -5000, 10000, 10000)
	check_eq(Y.clip({"f": 60.0, "r": 60.0, "up": 0.0, "car": false}, box), PackedVector2Array(), "on the floor: all of it")
	check_eq(Y.clip({"f": 25.0, "r": 15.0, "up": -6.5, "car": false}, box), PackedVector2Array([Vector2.INF]), "in the underpass: nothing")
	for q in Y.RAMPS:
		var R: Array = P._d().ramps[q[0]]
		var f: float = (R[0] + R[2]) / 500.0
		var r: float = (R[1] + R[3]) / 500.0
		var shape: PackedVector2Array = Y.clip({"f": f, "r": r, "up": -3.0, "car": false}, box)
		check(shape.size() >= 4, q[0] + ": through the opening only")
		check(Geometry2D.is_point_in_polygon(M.px(Vector2(f, r), 0.0), shape), q[0] + ": the middle is open")
		check(not Geometry2D.is_point_in_polygon(M.px(Vector2(f, r + 12.0), 0.0), shape), q[0] + ": the floor south of it is not")
	check(Y.clip({"f": 60.0, "r": 33.1, "up": 1.5, "car": true}, Rect2(0, 0, 50, 50)).size() == 4, "on a car: above its side")


func test_units_behind_a_machine_stand_behind_it() -> void:
	var at := func(f: float, r: float) -> Array: return Y.fronts({"f": f, "r": r, "up": 0.0, "car": false})
	check(at.call(112.0, 20.0).has("crane"), "west of the crane's near legs and north of its near rail: behind it")
	check(not at.call(115.0, 20.0).has("crane"), "east of it: before it")
	check(not at.call(112.0, 45.0).has("crane"), "south of it: before it")
	check(at.call(60.0, 20.0).has("a1") and at.call(60.0, 20.0).has("a2"), "north of both platform tracks")
	check(at.call(60.0, 60.0).has("a2") and not at.call(60.0, 60.0).has("a1"), "between them")
	check(not at.call(60.0, 33.1).has("a1"), "on the car itself")
	check_eq(at.call(60.0, 112.0), [], "at the south wall nothing is before it")


func test_the_reader_tells_whose_a_piece_is() -> void:
	var art = MagArt13.new()
	art.threaded = false
	for dir in [MagArt13.DIR] + MagArt13.MORE:
		check_eq(art.add(dir), "", dir)
	var on: Array = art.train("maglev", "a1", [["nose", "set", ""], ["supply", "set", ""]], 143.02, true)
	for q in on:
		q.append("a1")
	on.append(["crane", 13])
	var got := {}
	for i in 400:
		art.tick()
		got = art.pieces("maglev", on)
		if got.ready:
			break
	check(bool(got.get("ready", false)), "loaded")
	var last: int = got.empty
	var whose := {}
	for s in got.spans:
		check(int(s[1]) >= last and int(s[2]) > int(s[1]) and int(s[2]) <= got.pieces.size(), "in order, none twice (%s)" % [s])
		last = s[2]
		whose[s[0]] = true
	check(whose.has("a1") and whose.has("crane"), "the train by its track, the crane by its name (%s)" % [whose.keys()])


# ---------------------------------------------------------------- modules and the heavy strip
func test_rooms_show_what_is_in_them() -> void:
	var a := _pair(["storage", "air"], ["air_wyvern"])
	var w: SimWorld = a[0]
	var f: Dictionary = w.sys_state.air_wing13.floors[int(a[1].understrike_floors[4].id)]
	var c: Dictionary = Craft13.add(w, f, "wyvern", AirWing13.free_place(w, f))
	_train(w, a[1], ["mag_wyvern"])
	w.run_ticks(2)
	_open(w, a[1])
	_send(w, a[1], a[2], {"crafts": [int(c.id)]})
	var phases := {}
	for i in 6000:
		_tick(w, a[1], 5)
		var rows: Array = Y.seen.mods.air.crafts
		var rooms := _names("maglev_rooms")
		var hall := _names("maglev")
		if not rows.is_empty():
			var p := String(rows[0].phase)
			phases[p] = true
			match p:
				"wings_off":
					check(rooms.has("rewing_craft"), "the aircraft stands in the wing bay")
				"cart":
					check(rooms.has("cart_load") or hall.has("cart_load") or int(Y.seen.mods.air.cart.load) < 0, "the aircraft is on the cart")
				"crane":
					check(not rooms.has("cart_load"), "the crane has it")
		if not rows.is_empty() and String(rows[0].phase) in ["wings_off", "cart", "crane"] or phases.has("crane"):      # one aircraft: in one place, hanging, lying, standing or aboard
			var on := (rooms + hall).filter(func(n): return n in ["rewing_craft", "cart_load", "crane_load", "wyvern_run", "wyvern_set"])
			check(on.size() == 1, "in one place only (%s, %s)" % [rows, on])
			if on.has("crane_load"):
				phases["hangs"] = true
		if first_error != "" or (rows.is_empty() and phases.size() > 2):
			break
	for p in ["wings_off", "cart", "crane", "hangs"]:
		check(phases.has(p), "went through: " + p)
	a[4].mods.storage.stored = []
	check_eq(_names("maglev_rooms").filter(func(n): return n.begins_with("stored")), [], "empty racks")
	var art = MagArt13.shared()
	for i in Mod.CELLS:      # every cell shows what stands in it, each at a place of its own
		Y.seen.mods.storage.stored = [{"cell": i, "place": Mod.cell_place(i)}]
		var got: Array = Y.movers("maglev_rooms", 0.0).filter(func(q): return String(q[0]).begins_with("stored"))
		check_eq(got.size(), 1, "a full cell %d %s" % [i, Mod.cell_place(i)])
		if got.size() == 1:
			var q: Array = got[0]
			var at: Vector2 = art.anchor("maglev_rooms", q[0], q[1]) + (Vector2(q[2]) - (art._views["maglev_rooms"].origin as Vector2) if q.size() > 2 else Vector2.ZERO)
			for other in phases.get("cells", []):
				check(at.distance_to(other) > 20.0, "cell %d has a place of its own" % i)
			phases["cells"] = phases.get("cells", []) + [at]
	_shut()


func test_the_anvil_is_in_one_place_in_every_step() -> void:
	var a := _pair(["heavy"])
	_open(a[0], a[1])
	check(Y.seen.mods.has("heavy"), "the strip is there")
	var ship := ["train_anvil", "crane_load", "spmt_anvil", "cradle_anvil"]
	var set := func(machine: String, row: Dictionary) -> void:
		Y.seen = Y.look(a[0], a[4])
		for q in Y.seen.mods.heavy.machines:
			if q.machine == machine:
				q.merge(row, true)
	var steps := [["trough", "in", 30, "train_anvil"], ["trough", "stand", 0, "train_anvil"], ["gantry", "lift", 30, "crane_load"], ["spmt", "idle", 0, "spmt_anvil"], ["spmt", "drive", 30, "spmt_anvil"],
		["spmt", "hand", 10, "spmt_anvil"], ["tube", "wait", 0, "cradle_anvil"], ["tube", "up", 30, "cradle_anvil"]]
	for s in steps:
		set.call(s[0], {"st": s[1], "t": s[2], "total": 60, "unit_id": 7, "def": "a_anvil", "why": ""}.merged({"at": "gantry", "to": "lift"} if s[0] == "spmt" else {}))
		var there: Array = Y.movers("maglev_heavy", 0.0).filter(func(q): return ship.has(String(q[0])) and int(q[1]) >= 0).map(func(q): return String(q[0]))
		check_eq(there, [s[3]], "%s %s" % [s[0], s[1]])
	var art = MagArt13.shared()
	var under := func(names: Array) -> Array:      # the middle of these pictures as they are drawn now
		var at := {}
		for q in Y.movers("maglev_heavy", 0.0):
			if names.has(String(q[0])) and int(q[1]) >= 0:
				var middle: Vector2 = art.anchor("maglev_heavy", q[0], q[1]) + (Vector2(q[2]) - (art._views["maglev_heavy"].origin as Vector2) if q.size() > 2 else Vector2.ZERO)
				check(not at.has(q[0]) or (at[q[0]] as Vector2).distance_to(middle) < 4.0, "all pictures of %s lie at one place" % q[0])
				at[q[0]] = middle
		return names.filter(func(n): return at.has(n)).map(func(n): return at[n])
	var was := Vector2.INF
	for t in range(355, -1, -1):      # the Anvil rides on the transporter, from the gantry to the tube, without a jump
		set.call("spmt", {"st": "drive", "t": t, "total": 355, "unit_id": 7, "def": "a_anvil", "why": "", "at": "gantry", "to": "tube"})
		var on: Array = under.call(["spmt", "spmt_anvil"])
		check_eq(on.size(), 2, "transporter and Anvil, %d ticks left" % t)
		if on.size() == 2:
			check((on[0] as Vector2).distance_to(on[1]) < 70.0, "one on the other")
			check(was == Vector2.INF or was.distance_to(on[0]) < 6.0, "no jump (%s after %s)" % [on[0], was])
			was = on[0]
	check(was.distance_to(art.anchor("maglev_heavy", "spmt", 36)) < 2.0, "it ends in the tube, as in the film (%s)" % was)
	set.call("spmt", {"st": "idle", "t": 0, "total": 0, "unit_id": -1, "def": "", "why": "", "at": "gantry", "to": ""})
	Y._spmt = NAN
	check_eq(under.call(["spmt"]), [], "empty under the gantry: as the approved floor has it")
	set.call("spmt", {"st": "idle", "t": 0, "total": 0, "unit_id": -1, "def": "", "why": "", "at": "lift", "to": ""})
	check_eq(under.call(["spmt"]).size(), 1, "it is drawn there")
	was = (under.call(["spmt"]) + [Vector2.ZERO])[0]
	check(absf(was.x - art.anchor("maglev_heavy", "spmt", 15).x + 57.0 * 8.0) < 8.0, "empty at the heavy lift (%s)" % was)
	set.call("lift", {"unit_id": 9, "def": "a_juggernaut", "at": 0, "t": 0, "total": 200, "st": "idle"})
	check(_names("maglev_heavy").has("jugg"), "the Juggernaut on its lift")
	set.call("lift", {"unit_id": 9, "def": "a_juggernaut", "at": 1, "t": 200, "total": 200, "st": "idle"})
	check(not _names("maglev_heavy").has("jugg"), "above it is not in the hall")
	set.call("spmt", {"unit_id": 9, "def": "a_juggernaut", "at": "lift", "to": "", "st": "idle"})
	check_eq(_names("maglev_heavy").filter(func(n): return n == "jugg" or ship.has(n)), ["jugg"], "and on the transporter")
	_shut()


## The approved film leaves out of a craft what stood before it at that moment. Moved to another place it must be whole again, less what stands before it there.
func test_what_rides_on_the_heavy_strip_is_whole() -> void:
	var art = MagArt13.new()
	art.threaded = false
	art.as_images = true
	check_eq(art.open() + art.add(MagArt13.MORE[0]), "", "the pictures")
	var v := "maglev_heavy"
	var compose := func(view: String, on: Array, floor: bool) -> Image:
		var got: Dictionary = art.pieces(view, on)
		var im := Image.create(art.size_of(view).x, art.size_of(view).y, false, Image.FORMAT_RGBA8)
		for i in range(0 if floor else int(got.empty), got.pieces.size()):
			im.blend_rect(got.pieces[i][0], got.pieces[i][2], got.pieces[i][1])
		return im
	var rest: Array = art.rest(v).filter(func(q): return not q[0] in ["spmt", "board_phase"])
	var ship: Image = compose.call(v, [["spmt", 25], ["spmt_anvil", 25]], false)      # it stands in the open there
	var walker: Image = compose.call(v, [["jugg", 0]], false)
	var plate: Image = compose.call(v, [["board_phase", 0]], false)
	var board: Array = Y._rows(Y._box(art, v, [103.0, 107.0, 148.18, 148.2, 7.35, 8.2]), 0.0)[1]
	var foot: Vector2 = art.hall_spot(v, 85.0, 138.0) - art.hall_spot(v, 16.0, 142.0) - Y.spmt_px(art, 85.0)
	for place in [[60.0, true], [77.0, true], [Y.LANE[0], true], [88.0, true], [93.0, true], [103.0, true], [118.0, true], [138.0, true], [147.0, true], [152.0, true], [165.0, true], [40.0, false], [62.0, false], [80.0, false], [90.0, false]]:
		var spot: Vector2 = Y.spmt_px(art, place[0])
		var on: Array = []
		Y._transport(art, on, spot, place[1], Vector2.INF if place[1] else spot + foot)
		check(on.any(func(q): return q[0] == MagArt13.FLOOR) or place[0] in [40.0, 60.0, 118.0], "something stands before it at %s" % place[0])
		var im: Image = compose.call(v, rest + on.filter(func(q): return int(q[1]) >= 0), true)
		var hidden: Array = []      # what stands before it there, and the board
		for q in on:
			if q[0] == MagArt13.FLOOR:
				hidden.append_array((q[5] as Array).map(func(r): return (r as Rect2i).grow(1)))
		hidden.append_array(board.map(func(r): return (r as Rect2i).grow(1)))
		var off := 0
		for r in board:
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					var a := plate.get_pixel(x, y)
					var b := im.get_pixel(x, y)
					off += int(a.a > 0.5 and absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.05)
		check_eq(off, 0, "the cabin's board stands before it at %s" % place[0])
		var cover := BitMap.new()
		cover.create(im.get_size())
		for r in hidden:
			cover.set_bit_rect((r as Rect2i).intersection(Rect2i(Vector2i.ZERO, im.get_size())), true)
		var want: Image = ship if place[1] else walker
		var from := Vector2i(art.anchor(v, "spmt", 25)) if place[1] else Vector2i(art.anchor(v, "jugg", 0))
		var to := Vector2i(spot.round()) if place[1] else Vector2i((spot + foot).round()) + from
		var all := 0
		var wrong := 0
		var deck := 0
		var specks := 0
		var yellow := func(c: Color) -> bool: return c.a > 0.5 and c.r > 0.6 and c.g > 0.45 and c.b < 0.4
		for y in range(-150, 56):
			for x in range(-122, 95):
				if place[1] and (y > -34 + int((x + 122) * 0.48) or y > 53 - (x - 57) / 2):      # below the deck's edge only its shadow
					continue
				var p := from + Vector2i(x, y)
				var c := want.get_pixelv(p)
				if c.a < 0.5 or cover.get_bitv(to + Vector2i(x, y)):
					continue
				all += 1
				if place[1] and [Vector2i.ZERO, Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)].all(func(by): return yellow.call(want.get_pixelv(p + by))):
					deck += 1      # inside the yellow deck: no shadow of the floor lies on it
					specks += int(not yellow.call(im.get_pixelv(to + Vector2i(x, y))))
				var found := false      # a pixel to and fro: the film's pictures are rounded each for itself, and the dark line round a craft is not the same in all (up to 2 of 100)
				for by in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(0, 2), Vector2i(0, -2)]:
					var d := im.get_pixelv(to + Vector2i(x, y) + by)
					if absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) < 0.3:
						found = true
						break
				if not found:
					wrong += 1
		check(all > (12000 if place[1] else 3500), "enough of it to be seen at %s (%d)" % [place[0], all])
		# 3 of 100: in the tube (152 m: 2.2, 165 m: 1.6) the film draws the rims of the rotors and the outline a shade lighter than in the open; only such thin lines, nowhere a patch
		check(wrong * 33 < all, "%s at %s m: %d of %d pixels are not its own" % ["the Anvil" if place[1] else "the Juggernaut", place[0], wrong, all])
		check(specks * 100 <= deck, "a clean deck at %s m: %d of %d pixels are not yellow" % [place[0], specks, deck])
	# while the gantry sets it down the crane, the transporter and the board are the film's of one frame
	var still := {"st": "idle", "t": 0, "total": 0, "why": "", "unit_id": -1}
	var was := [Y.seen, Y._spmt]
	Y._spmt = NAN
	for k in [15, 17, 19]:
		var gantry := still.merged({"machine": "gantry", "st": "lift", "t": 1500 - (k - 5) * 100 - 50, "total": 1500, "why": "held", "unit_id": 9}, true)
		Y.seen = {"tick": 0, "dark": false, "mods": {"heavy": {"machines": [gantry, still.merged({"machine": "trough"}), still.merged({"machine": "tube"}), still.merged({"machine": "lift"}),
			still.merged({"machine": "spmt", "at": "gantry", "to": "", "do": "", "def": ""})]}}}
		var on: Array = []
		Y._heavy_machines(art, on, 0.0)
		check(on.has(["crane", k]), "the crane's picture %d: %s" % [k, on.map(func(q): return q.slice(0, 2))])
		var im: Image = compose.call(v, on.filter(func(q): return int(q[1]) >= 0), true)
		var film: Image = compose.call(v, art.whole(v, k), true)
		var dark := 0
		var c := Vector2i(art.anchor(v, "spmt", k).round())
		for y in range(-30, 75):
			for x in range(-100, 100):
				var a := film.get_pixelv(c + Vector2i(x, y))
				dark += int(a.r > 0.6 and a.g > 0.45 and a.b < 0.4 and im.get_pixelv(c + Vector2i(x, y)).r < 0.45)
		check(dark <= 2, "picture %d as in the film: %d dark pixels on what is yellow there" % [k, dark])
	Y.seen = was[0]
	Y._spmt = was[1]
	# what stands before it is laid over it row by row, and no row is missing
	for view in Y.BEFORE:
		for b in Y.BEFORE[view]:
			var rows: Array = Y._rows(Y._box(art, view, b), 0.0)[1]
			var tall := 0
			for r in rows:
				tall += r.size.y
			check_eq(tall, rows.back().end.y - rows[0].position.y, "every row of %s" % [b])
	# the terminal lift: the post before it leaves no gap in its raised deck
	for up in [1.0, 3.0, 7.0]:
		var on: Array = []
		Y._raised(art, on, Vector2(0, -9.8 * up))
		var im: Image = compose.call("maglev", on.filter(func(q): return q[0] != MagArt13.FLOOR), false)
		var at := Vector2i(art.anchor("maglev", "lift", 14)) + Vector2i(-26, roundi(-9.8 * up))
		var gaps := 0
		for y in range(20, 108):
			for x in range(-9, 10):
				gaps += int(im.get_pixelv(at + Vector2i(x, y)).a < 0.5)
		check_eq(gaps, 0, "the lift's deck is whole %s m up" % up)
		var own: Image = compose.call("maglev", [Y.moved(art, "maglev", "lift", 14, Vector2(0, -9.8 * up), "lift")], false)
		var post := Rect2i(at + Vector2i(-9, 0), Vector2i(20, 140))
		var beside := 0      # the pieces that fill the gap stay in it
		for y in range(maxi(0, at.y - 150), mini(im.get_height(), at.y + 200)):
			for x in range(maxi(0, at.x - 250), mini(im.get_width(), at.x + 250)):
				beside += int(im.get_pixel(x, y).a > 0.5 and own.get_pixel(x, y).a < 0.5 and not post.has_point(Vector2i(x, y)))
		check_eq(beside, 0, "nothing of the lift beside it %s m up" % up)
	art.clear()


## On a small screen the floor is drawn at half its size. The graphics card then takes one px of several, for each of the small pieces of a picture by itself, and not two of them are
## rounded alike: here one is a hair too far to the left, the next to the right. The deck must stay as yellow as it is in full size.
func test_the_deck_has_no_dots_on_a_small_screen() -> void:
	var art = MagArt13.new()
	art.threaded = false
	art.as_images = true
	check_eq(art.open() + art.add(MagArt13.MORE[0]), "", "the pictures")
	var v := "maglev_heavy"
	var rest: Array = art.rest(v).filter(func(q): return not q[0] in ["spmt", "board_phase"])
	var yellow := func(c: Color) -> bool: return c.r > 0.6 and c.g > 0.45 and c.b < 0.4
	var middle := Vector2(100, 75)
	for f in [60.0, Y.LANE[0], 118.0]:
		var spot: Vector2 = Y.spmt_px(art, f)
		var on: Array = []
		Y._transport(art, on, spot, true)
		var pieces: Array = art.pieces(v, rest + on.filter(func(q): return int(q[1]) >= 0)).pieces
		var full := Image.create(art.size_of(v).x, art.size_of(v).y, false, Image.FORMAT_RGBA8)
		for p in pieces:
			full.blend_rect(p[0], p[2], p[1])
		for s in [0.5, 0.75]:
			for beside in [true, false]:
				var lies: Vector2 = M.lies_at(middle, spot, s) - (Vector2.ZERO if beside else M.OFF_EDGE)
				var im := Image.create(int(middle.x) * 2, int(middle.y) * 2, false, Image.FORMAT_RGBA8)
				for i in pieces.size():
					var p: Array = pieces[i]
					var to := Rect2i(p[1], p[2].size)
					var by := 0.001 if i % 2 == 0 else -0.001
					var a := Vector2i((Vector2(to.position) * s + lies).floor()).clamp(Vector2i.ZERO, im.get_size())
					var b := Vector2i((Vector2(to.end) * s + lies).ceil()).clamp(Vector2i.ZERO, im.get_size())
					for y in range(a.y, b.y):
						for x in range(a.x, b.x):
							var q := Vector2i(((Vector2(x + 0.5, y + 0.5) - lies) / s + Vector2(by, by)).floor())
							if to.has_point(q):
								im.set_pixel(x, y, im.get_pixel(x, y).blend((p[0] as Image).get_pixelv(p[2].position + q - to.position)))
				var deck := 0
				var dots := 0
				for y in im.get_height():
					for x in im.get_width():
						var q := Vector2i(((Vector2(x + 0.5, y + 0.5) - lies) / s).floor())
						if range(9).all(func(n): return yellow.call(full.get_pixelv(q + Vector2i(n % 3 - 1, n / 3 - 1)))):
							deck += 1
							dots += int(not yellow.call(im.get_pixel(x, y)))
				check(deck > 1000, "the deck is in the picture (%d)" % deck)
				if beside:
					check_eq(dots, 0, "dark dots on the deck at %s m, scale %s" % [f, s])
				elif s == 0.5 and f != 118.0:
					check(dots > 20, "on a whole px there would be dots at %s m (%d): this test sees them" % [f, dots])
	art.clear()


# ---------------------------------------------------------------- substation, lines, the other side
func test_the_substation_shows_its_state() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var T: Dictionary = a[4]
	var art_keys := {}
	var state := func(sub: Dictionary) -> String:
		T.sub = {"hp": C9.SUB_HP, "trip_until": 0, "on": true}.merged(sub, true)
		Y.seen = Y.look(w, T)
		var key := Y.sub_key(Y.seen.sub)
		art_keys[key] = true
		return key
	check(state.call({}) in ["", "in", "out"], "in order")
	check(state.call({"trip_until": w.tick + 100}).begins_with("trip"), "tripped")
	check_eq(state.call({"hp": 0, "wreck": true}), "wrecked", "wrecked")
	check_eq(state.call({"hp": C9.SUB_HP / 2, "wreck": true}), "repair_wreck", "a crew builds it up")
	check_eq(state.call({"on": false}), "off", "switched off")
	check(state.call({"hp": C9.SUB_HP * 8 / 10}).begins_with("repair_"), "damaged")
	Maglev13.floor_of(w, T).occupied_by = 1
	check_eq(state.call({"hp": C9.SUB_HP * 3 / 10}), "idle_hurt", "raiders there: damaged, and no crew mends it")
	Maglev13.floor_of(w, T).erase("occupied_by")
	check(art_keys.size() >= 6, "all told apart: %s" % [art_keys.keys()])
	var grid = Y.GridArt13.shared(MagArt13.shared().pool)
	for k in art_keys:
		check(k == "" or grid.keys("sub").has(k), "the approved art has " + k)
	_shut()


## The sheet of a state is read by a worker: whoever draws it must also take it in, or the substation looks whole for ever.
func test_the_picture_of_the_substation_comes_and_goes() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var i: int = a[1].understrike_floors.size() - 1
	var v = load("res://presentation/view/under_floor_view.gd").new()
	v.mv = {"_world": w}
	v.entrance_id = int(a[1].id)
	v.floor_index = i
	v.content_rect = Rect2(0, 48, 1280, 420)
	v.visible = true
	a[4].sub.trip_until = int(w.tick) + 1000
	M.pump(v)
	var key := Y.sub_key(Y.seen.get("sub", {"hp": 100, "st": ""}))
	check(key.begins_with("trip"), "tripped (%s)" % key)
	MagArt13.shared()
	var art = Y.grid_art()
	var there := false
	for n in 300:
		there = art.want("sub", key)
		if there:
			break
		OS.delay_msec(5)
		M.pump(v)
	check(there, "its sheets are there")
	v.visible = false
	art.clock_test = Time.get_ticks_msec() + 5000
	M.pump(v)
	check_eq(int(art.bytes()), 0, "and gone when the floor is left")
	art.clock_test = -1
	v.free()
	_shut()
	M.seen = {}


func test_lines_and_trains_on_the_map() -> void:
	var a := _pair()
	var w: SimWorld = a[0]
	var tk: Dictionary = w.sys_state.rail13.tracks[a[3]]
	var t := _train(w, a[1], ["mag_supply", "mag_supply"])
	var row: Dictionary = L.lines(w, 0)[0]
	check_eq([row.cut, row.head, row.laid.size()], [[], -1, (row.cells as Array).size()], "whole")
	tk.cut = [4]
	row = L.lines(w, 0)[0]
	check(row.cut == [4] and not row.laid.has(4), "cut at its tile")
	tk.laying = true
	check_eq(int(L.lines(w, 0)[0].head), 4, "the crew works there")
	check(bool(L.lines(w, 0)[0].mend), "it mends")
	tk.cut = []
	tk.laying = false
	check_eq(L.trains(w, 0), [], "in the terminal: not on the line")
	t.lk = int(a[3])
	t.pos = 5250
	t.dir = 1
	check_eq(float(L.trains(w, 0)[0].at), 5.25, "at its true place")
	check_eq(L.trains(w, 0)[0].loads, [false, false, false], "empty")
	t.cars[1].goods = {"ore": 3}
	check_eq(L.trains(w, 0)[0].loads, [false, true, false], "one car carries something")
	check_eq([L.lines(w, 1), L.trains(w, 1)], [[], []], "nothing for the other side")
	var p: Array = L.pieces(5.05, 1, 3, 15)
	check(absf(p[0][0] - 4.95) < 0.01 and absf(p[0][1] - 0.15) < 0.01, "20 m of nose are 5 tiles (%s)" % [p[0]])
	check_eq([p[1], p[2]], [[], []], "the cars are still in the throat")
	check((L.pieces(9.0, -1, 2, 25)[1] as Array).size() == 2, "the other way too")
	t.lk = -1


func test_the_power_line_and_the_marks() -> void:
	check_eq(G.line_look({"state": "live", "flow": 4}), "carry", "carries")
	check_eq(G.line_look({"state": "live", "flow": 0}), "whole", "whole")
	check_eq(G.line_look({"state": "cooling", "flow": 0}), "cooling", "cools")
	check_eq(G.line_look({"state": "down", "flow": 0}), "dead", "down")
	check_eq(G.line_look({"state": "off", "flow": 0}), "dead", "off")
	var b := {"short": 0, "out": 0, "in": 0}
	check_eq(G.sub_mark(b, {"hp": 5}, 10), "", "idle: no mark")
	check_eq(G.sub_mark(b.merged({"out": 3}, true), {"hp": 5}, 10), "mark_shares", "gives")
	check_eq(G.sub_mark(b.merged({"in": 3}, true), {"hp": 5}, 10), "mark_takes", "takes")
	check_eq(G.sub_mark(b.merged({"in": 3, "short": 2}, true), {"hp": 5}, 10), "mark_short", "short")
	check_eq(G.sub_mark(b.merged({"out": 3}, true), {"hp": 5, "trip_until": 20}, 10), "mark_tripped", "tripped comes first")
	check_eq(G.sub_mark(b, {"hp": 0}, 10), "mark_cut", "wrecked")
	var s: Array = G.strips(PackedVector2Array([Vector2.ZERO, Vector2(64, 0), Vector2(64, 32)]), 16.0)
	check_eq(s.size(), 6, "96 pixels: six pieces")
	check_eq([s[0][0], s[4][0]], [Vector2(8, 0), Vector2(64, 8)], "end to end, round the corner")
	var w := _world({"maglev13": true, "civil13": true, "grid13": true})
	var bs := _bunkers(w, 2)
	for e in bs:
		_dig(w, e, 4)
		Maglev13.build_now(w, e, e.understrike_floors[3])
	var lid := _link(w, bs[0], bs[1], 8, false)
	w.sys_state.network13.links[lid].lined = true
	SimWorld.Network13.Rail13._lay(w, lid, int(bs[0].id), "maglev")
	var tk: Dictionary = w.sys_state.rail13.tracks[lid]
	tk.done = 8
	tk.line.done = 8
	tk.laying = false
	w.run_ticks(41)
	var was: String = w.state_hash()
	var own: Dictionary = Y.sub_look(w, Maglev13.terminal(w, int(bs[0].id)))
	check_eq(Y.sub_key(own), "cooling", "a line that is not live yet: the substation cools")
	check_eq(Y.sub_key(own.merged({"st": ""}, true)), "idle", "with the grid on the substation has the grid's own look at rest")
	check_eq(Y.sub_key(own.merged({"st": "", "grid": false}, true)), "", "without the grid the approved floor shows it")
	var got: Dictionary = G.read(w, 0)
	check_eq(got.lines.size(), 1, "one line")
	check_eq(got.lines[0].cuts, [], "whole")
	tk.line.cut = [3]
	tk.line.work = 4
	got = G.read(w, 0)
	check_eq([got.lines[0].look, got.lines[0].cuts, got.lines[0].crew], ["dead", [3], 3], "cut, with the crew at it")
	tk.line.cut = []
	tk.line.erase("work")
	check_eq(w.state_hash(), was, "a look changes nothing")
	check_eq(G.read(w, 1), {"lines": [], "subs": []}, "nothing for the other side")


func test_nothing_for_the_other_side_and_nothing_of_the_world_is_held() -> void:
	var a := _pair(["storage", "air", "service", "heavy"], ["air_wyvern"])
	var w: SimWorld = a[0]
	_train(w, a[1], ["mag_vehicle", "mag_supply"])
	var id: int = int(_park(w, a[1], "ifv", 0).id)
	keep.append(id)
	_send(w, a[1], a[2], {"vehicles": [id], "goods": {"ore": 60}})
	for n in 900:
		w.run_ticks(1)
		if not Maglev13.Yard13.rows(w, a[4]).is_empty() and not bool(Maglev13.Yard13.rows(w, a[4])[0].riding):
			break
	_open(w, a[1])
	check(not Y.seen.units.is_empty(), "a vehicle is in the hall")
	var was: String = w.state_hash()
	var i: int = a[1].understrike_floors.size() - 1
	M.read(w, a[1], i, 0)
	check(not Y.seen.is_empty(), "the owner sees the yard")
	M.read(w, a[1], i, 1)
	check_eq(Y.seen, {}, "the enemy does not")
	check_eq(Y.movers("maglev", 0.0), [], "and no machine moves for it")
	Y.seen = Y.look(w, a[4])
	_scribble(Y.seen)
	check_eq(w.state_hash(), was, "copies: the picture's list can be changed without a trace in the world")
	_shut()
	M.seen = {}


func _scribble(x: Variant) -> void:
	if x is Dictionary:
		for k in x.keys():
			_scribble(x[k])
		x["scribble"] = 1
	elif x is Array and not (x as Array).is_typed():
		for q in x:
			_scribble(q)
		x.append(1)


# ---------------------------------------------------------------- one budget
class Other:
	var budget := 0
	var work := true

	func busy() -> bool:
		return work


func test_both_readers_share_one_budget_after_a_change_of_floor() -> void:
	var art = MagArt13.new()
	art._bytes = 60 * 1024 * 1024
	art._live = {"seen": {"bytes": 20 * 1024 * 1024, "used": 0, "seen": 10}, "left": {"bytes": 40 * 1024 * 1024, "used": 0, "seen": 2}}
	art._ticks = 10
	var air := Other.new()
	art.make_room(air)
	check_eq(art._live.keys(), ["seen"], "what nobody draws goes at once")
	check_eq(air.budget + art._bytes, art.pool.limit, "the rest is taken off the other's budget")
	air.work = false
	art._ticks = 20
	art.make_room(air)
	check_eq(art._live.keys(), ["seen"], "nobody needs the room: it stays its time")


func test_attached_only_with_the_maglev() -> void:
	var node := Node2D.new()
	check(L.attach(null, null) == null and G.attach(null, null) == null, "no match, nothing")
	node.free()
