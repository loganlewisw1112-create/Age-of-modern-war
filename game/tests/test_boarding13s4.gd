extends "res://tests/rail13_base.gd"
## G13 slice 4 LOG-03: vehicles that wait for a train which comes from elsewhere, and trains that wait for a way home (review 1 of slice 4: B1, B2, F3 to F6, F10).

const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")
const Command13 = preload("res://sim/systems/command13.gd")
const Attacks13 = preload("res://sim/systems/attacks13.gd")


## Two linked stations, the train at the first; vehicles start from the second.
func _far(length: int, cars: Array = MOTORAIL) -> Dictionary:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], length)
	_station(w, bs[0])
	_station(w, bs[1])
	return {"w": w, "a": bs[0], "b": bs[1], "lid": lid, "train": _train(w, bs[0], cars)}


func _send(from: Dictionary, unit: Dictionary, to: Dictionary, by := "rail") -> Dictionary:
	return _cmd("network13_send_vehicle", from, {"vehicle_id": int(unit.id), "to_bunker": int(to.id), "by": by})


func _order(e: Dictionary, unit: Dictionary, order: String, floor := 0) -> Dictionary:
	return {"type": "understrike_order", "issuer": 0, "building_id": int(e.id), "bunker_unit_ids": [int(unit.id)], "order": order,
		"floor_id": int(e.understrike_floors[floor].id), "target_x": 9.0, "target_y": 6.0}


func _left(evs: Array) -> Array:
	return evs.filter(func(ev): return String(ev.type) == "Rail13VehiclesLeft")


func _home(train: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "rail13_order", "issuer": 0, "train_id": int(train.id), "order": "home", "bunker_id": int(to.id)}


func _train_order(train: Dictionary, order: String) -> Dictionary:
	return {"type": "rail13_order", "issuer": 0, "train_id": int(train.id), "order": order}


## A train of the same side that holds a line or a track (999) and does nothing.
func _ghost(w: SimWorld, e: Dictionary) -> void:
	w.sys_state.rail13.trains[999] = {"id": 999, "owner": 0, "name": "Train 9", "state": "stands", "leg": "", "lk": -1, "at": int(e.id), "home": -1, "cars": [], "berth": "", "job": {}, "hold": true}


# ---------------------------------------------------------------- B1: the wait
## However far away the train starts; the last one needs longer than a train waits for a vehicle.
func test_a_vehicle_waits_for_a_train_from_far_away() -> void:
	for length in [20, 60, 160, 320]:
		var s := _far(length)
		var w: SimWorld = s.w
		var car := _park(w, s.b, "ifv")
		_ok(w, _send(s.b, car, s.a), "send, %d tiles" % length)
		_run(w, 60)
		check_eq(Trains13.train_of(w, car), s.train, "%d tiles: it waits for its train" % length)
		check_eq(BunkerHud.activity(w, s.b, car), "Waiting for Train 1 to %s" % Rail13.name_of(w, int(s.a.id)), "and its card says so")
		var evs := _run(w, 6000, func(): return _on_floor(s.a, int(car.id)) == 0 and String(s.train.state) == "idle")
		check_eq(_on_floor(s.a, int(car.id)), 0, "%d tiles: it arrives" % length)
		check(not car.has(Trains13.BOARD_KEY), "its wait is over")
		check_eq(_left(evs), [], "nobody is left behind")
		_books_ok()


## Four at once, two of them from other floors by the lift; a train with room for all.
func test_four_vehicles_wait_for_one_train() -> void:
	var s := _far(90, ["engine", "vehicle", "vehicle", "vehicle", "vehicle"])
	var w: SimWorld = s.w
	var room := Floor11.vehicle_capacity(s.a.understrike_floors[0])
	var cars: Array = []
	for i in 4:
		cars.append(_park(w, s.b, "ifv", 0 if i < 2 else 2))
	var sent: Array = []
	for car in cars:
		if w.preview_command(_send(s.b, car, s.a)) == "":
			_ok(w, _send(s.b, car, s.a), "send")
			sent.append(car)
	check(sent.size() >= mini(room, 2), "%d sent, %d bays there" % [sent.size(), room])
	_run(w, 6000, func(): return sent.all(func(c): return _on_floor(s.a, int(c.id)) == 0) and String(s.train.state) == "idle")
	check(sent.all(func(c): return _on_floor(s.a, int(c.id)) == 0), "each one arrives")
	_books_ok()


## From the third floor: it rides the lift to the station's floor while the train is on its way.
func test_one_from_another_floor_waits_near_the_platform() -> void:
	var s := _far(160)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "mbt", 2)
	_ok(w, _send(s.b, car, s.a), "send")
	_run(w, 600, func(): return _on_floor(s.b, int(car.id)) == 0 and not car.has("uorder"))
	check_eq(_on_floor(s.b, int(car.id)), 0, "it waits on the station's floor")
	check(String(s.train.state) == "run", "the train is still on its way")
	check((car.ufp as Vector2).distance_to(C4.TRAIN_POINT) > 2.2, "in a bay, not in the way on the platform")
	_run(w, 4000, func(): return _on_floor(s.a, int(car.id)) == 0)
	check_eq(_on_floor(s.a, int(car.id)), 0, "and arrives")
	_books_ok()


## The bunker moves it aside on its own floor before it rides: it rides to the station's floor after that.
func test_moved_aside_on_another_floor_it_rides_later() -> void:
	var s := _far(200)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv", 2)
	_ok(w, _send(s.b, car, s.a), "send")
	Trips13._park_order(int(s.b.understrike_floors[2].id), car, Vector2(9.0, 6.0), {Trips13.WAY_KEY: true})
	_run(w, 700, func(): return _on_floor(s.b, int(car.id)) == 0)
	check(String(s.train.state) == "run", "the train is still on its way")
	check_eq(_on_floor(s.b, int(car.id)), 0, "it waits on the station's floor")
	_run(w, 4000, func(): return _on_floor(s.a, int(car.id)) == 0)
	check_eq(_on_floor(s.a, int(car.id)), 0, "and arrives")
	_books_ok()


## The minute a train waits begins when it stands there, and does not run while its station is shut.
func test_the_time_runs_only_while_it_can_board() -> void:
	var s := _far(20)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv", 2)
	_ok(w, _send(s.b, car, s.a), "send")
	_run(w, 2000, func(): return String(s.train.state) == "boarding")
	check_eq(int(s.train.job.limit), w.tick + C4.BOARD_LIMIT, "the whole time, from its arrival")
	s.b.understrike_floors[0].lockdown = true
	var evs := _run(w, C4.BOARD_LIMIT + 200)
	check_eq([String(s.train.state), _left(evs)], ["boarding", []], "shut for longer than that: it still waits")
	s.b.understrike_floors[0].erase("lockdown")
	_run(w, 3000, func(): return _on_floor(s.a, int(car.id)) == 0)
	check_eq(_on_floor(s.a, int(car.id)), 0, "open again: it comes aboard and arrives")
	_books_ok()


## On its way across another floor when it is sent: it drives on to the station's floor and waits there.
func test_a_vehicle_that_drove_is_parked_then_sent_down() -> void:
	var s := _far(200)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv", 0)
	_ok(w, _order(s.b, car, "move", 0), "it drives")
	_run(w, 15)
	check(car.has("uorder"), "fixture: under way")
	_ok(w, _send(s.b, car, s.a), "send")
	_run(w, 300, func(): return not car.has("uorder"))
	check(Floor11.bay_points(s.b.understrike_floors[0]).any(func(p): return (car.ufp as Vector2).distance_to(p) < 0.8), "it waits in a bay, not in the hall: %s" % car.ufp)
	_run(w, 4000, func(): return _on_floor(s.a, int(car.id)) == 0)
	check_eq(_on_floor(s.a, int(car.id)), 0, "and arrives")
	_books_ok()


## Called back while the vehicle drives to the platform: it does not stay there in everyone's way.
func test_called_off_on_the_platform_it_drives_back() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], MOTORAIL)
	var car := _park(w, bs[0], "ifv")
	_ok(w, _send(bs[0], car, bs[1]), "send")
	var bay: Vector2 = car.ufp
	_run(w, 200, func(): return (car.ufp as Vector2).distance_to(C4.TRAIN_POINT) < 1.5)
	check((car.ufp as Vector2).distance_to(C4.TRAIN_POINT) < 1.5, "fixture: at the platform: %s from %s, %s" % [car.ufp, bay, train.state])
	_ok(w, _train_order(train, "recall"), "recall")
	_run(w, 300)
	check((car.ufp as Vector2).distance_to(C4.TRAIN_POINT) > 2.2 and not car.has("uorder"), "back in a bay: %s" % car.ufp)
	check_eq(String(train.state), "idle", "the train is free")
	_books_ok()


## Another order ends the wait at once: its bay is free, the train does not wait for it, and nothing calls it to the platform later.
func test_any_other_order_ends_the_wait() -> void:
	for what in ["stop", "hold", "move", "road", "lift"]:
		var s := _far(160)
		var w: SimWorld = s.w
		var car := _park(w, s.b, "ifv")
		var other := _park(w, s.b, "ifv")
		for u in [car, other]:
			_ok(w, _send(s.b, u, s.a), "send")
		_run(w, 100)
		check_eq(int(s.train.reserve.bays), 2, "two bays held")
		var cmd: Dictionary = _send(s.b, car, s.a, "road") if what == "road" else _order(s.b, car, what, 2)
		if what == "lift":
			cmd = _cmd("rail13_lift", s.b, {"vehicle_ids": [int(car.id)], "to": "surface"})
		_ok(w, cmd, what)
		check(not car.has(Trains13.BOARD_KEY), "%s: it waits no longer" % what)
		check_eq([s.train.job.ids, int(s.train.reserve.bays)], [[int(other.id)], 1], "%s: off the list, one bay free" % what)
		var rode := {}
		var evs := _run(w, 5000, func():
			for u in Trains13.vehicles_of(s.train):
				rode[int(u.id)] = true
			return _on_floor(s.a, int(other.id)) == 0 and String(s.train.state) == "idle")
		check_eq(rode.keys(), [int(other.id)], "%s: the other one rides alone" % what)
		check_eq(_left(evs), [], "%s: the player's own order needs no message" % what)
		if what in ["stop", "hold", "move"]:
			check_eq(_on_floor(s.b, int(car.id)), 2 if what == "move" else 0, "%s: done" % what)
		_books_ok()


## The only one stopped: the train turns home at the next stop and says that nobody came.
func test_the_train_goes_home_when_nobody_waits() -> void:
	var s := _far(60)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv")
	_ok(w, _send(s.b, car, s.a), "send")
	_run(w, 60)
	_ok(w, _order(s.b, car, "stop"), "stop")
	check(not s.train.has("reserve"), "its bay is free")
	var evs := _run(w, 3000, func(): return String(s.train.state) == "idle")
	check_eq([int(s.train.at), s.train.job], [int(s.a.id), {}], "home, no job")
	check_eq(_left(evs).map(func(ev): return [int(ev.count), ev.reason]), [[0, "No vehicle came aboard."]], "said once")
	check_eq(RailPage13.alert(w, _left(evs)[0], 0).get("text"), "Train 1: No vehicle came aboard.", "in the alerts")
	_books_ok()


## The train cannot leave yet and the last vehicle is stopped: it is free for other work at once a second later.
func test_a_job_without_vehicles_ends_before_the_train_leaves() -> void:
	var s := _far(60)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv")
	s.w.sys_state.rail13.tracks[s.lid].lock = 999
	_ghost(w, s.a)
	_ok(w, _send(s.b, car, s.a), "send")
	check_eq(String(s.train.state), "wait", "the line is taken")
	_ok(w, _order(s.b, car, "stop"), "stop")
	for i in 25:
		w.step()
	check_eq([String(s.train.state), s.train.job], ["idle", {}], "free again")


## Two trains use one platform: the one that waits does not stand in the way of the one that comes off.
func test_one_that_waits_blocks_nobody_at_the_platform() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1], 200)
	_link(w, bs[1], bs[2], 20)
	_hub(w, bs[1])
	for b in bs:
		_station(w, b)
	var slow := _train(w, bs[0], MOTORAIL)
	var quick := _train(w, bs[2], MOTORAIL)
	var goes := _park(w, bs[1], "ifv")
	var comes := _park(w, bs[2], "ifv")
	_ok(w, _send(bs[2], comes, bs[1]), "one comes from C")
	_run(w, 900, func(): return String(quick.state) == "run")
	_ok(w, _send(bs[1], goes, bs[0]), "one goes to A with the train from A")
	check_eq(Trains13.train_of(w, goes), slow, "from far away")
	check(String(slow.reason).contains("has the visitors' track"), "which has to wait for the other to be gone: %s" % slow.reason)
	_run(w, 900, func(): return _on_floor(bs[1], int(comes.id)) == 0)
	check_eq(_on_floor(bs[1], int(comes.id)), 0, "it came off while the other waited")
	check(goes.has(Trains13.BOARD_KEY), "which still waits")
	_run(w, 5000, func(): return _on_floor(bs[0], int(goes.id)) == 0 and String(slow.state) == "idle" and String(quick.state) == "idle")
	check_eq(_on_floor(bs[0], int(goes.id)), 0, "and goes in its turn")
	_books_ok()


## Moved aside meanwhile by the bunker itself (the jam rule, a workshop queue): it still goes.
func test_moved_aside_it_still_waits() -> void:
	var s := _far(120)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv")
	_ok(w, _send(s.b, car, s.a), "send")
	_run(w, 40)
	Trips13._park_order(int(s.b.understrike_floors[0].id), car, Vector2(9.0, 6.0), {Trips13.WAY_KEY: true})
	_run(w, 200, func(): return not car.has("uorder"))
	check_eq(Trains13.train_of(w, car), s.train, "it made way and waits on")
	_run(w, 4000, func(): return _on_floor(s.a, int(car.id)) == 0)
	check_eq(_on_floor(s.a, int(car.id)), 0, "it arrives")
	_books_ok()


## Sent twice to the same place: said on the button. Sent elsewhere by the road: the train lets it go.
func test_sent_again_while_it_waits() -> void:
	var s := _far(160)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv")
	_ok(w, _send(s.b, car, s.a), "send")
	_run(w, 30)
	check_eq(w.preview_command(_send(s.b, car, s.a)), "It already waits for Train 1.", "once is enough")
	var plain := _send(s.b, car, s.a)
	plain.erase("by")
	_ok(w, plain, "the plain Send takes the sooner way")
	check((s.train.job.get("ids", []) as Array).count(int(car.id)) <= 1, "never twice on the list")
	check_eq(int(s.train.get("reserve", {}).get("bays", 0)), (s.train.job.get("ids", []) as Array).size(), "nor twice in the bays")
	_run(w, 5000, func(): return _on_floor(s.a, int(car.id)) >= 0 and String(s.train.state) == "idle")
	check(_on_floor(s.a, int(car.id)) >= 0, "it arrives")
	_books_ok()


## A second job right after the first, with the same train.
func test_a_second_job_for_the_same_train() -> void:
	var s := _far(60)
	var w: SimWorld = s.w
	for k in 2:
		var car := _park(w, s.b, "ifv")
		_ok(w, _send(s.b, car, s.a), "send %d" % (k + 1))
		_run(w, 4000, func(): return _on_floor(s.a, int(car.id)) == 0 and String(s.train.state) == "idle")
		check_eq(_on_floor(s.a, int(car.id)), 0, "job %d done" % (k + 1))
	_books_ok()


## A carrier sent by train is no free carrier while it waits.
func test_a_waiting_carrier_takes_no_goods() -> void:
	var s := _far(160)
	var w: SimWorld = s.w
	var carrier := _park(w, s.b, Freight13.CARRIER)
	check_eq(int(Freight13.pick_carrier(w, 0, int(s.b.id)).get("unit", {}).get("id", -1)), int(carrier.id), "free")
	carrier[Trains13.BOARD_KEY] = int(s.train.id)
	check_eq(Freight13.pick_carrier(w, 0, int(s.b.id)), {}, "it waits for a train: no job")


## A vehicle of the reaction force that waits for its train is not sent to a raid: the player's order first.
func test_a_waiting_vehicle_of_the_force_is_not_sent() -> void:
	for waits in [true, false]:
		var s := _far(320)
		var w: SimWorld = s.w
		Command13.build_now(w, s.b)
		var car := _park(w, s.b, "ifv")
		if waits:
			_ok(w, _send(s.b, car, s.a), "sent by train")
		_ok(w, _cmd("command13_force", s.b, {"bunker_unit_ids": [int(car.id)], "on": true}), "then put into the force")
		_ok(w, _cmd("command13_set", s.b, {"order": "send", "on": true}), "send")
		s.b.understrike_floors[2].raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick + 100000}
		_run(w, 60)
		check_eq(int(car.get("uorder", {}).get("floor_id", -1)), -1 if waits else int(s.b.understrike_floors[2].id), "waits for a train: %s" % waits)
		check_eq(Command13.page(w, int(s.b.id)).force[0].state, "under orders" if waits else "on its way", "and the post's card says so")


# ---------------------------------------------------------------- F6: nobody is left behind in silence
func test_left_behind_says_why() -> void:
	# no power: the lift does not bring it, the train leaves after its time
	var s := _far(20)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv", 2)
	_ok(w, _send(s.b, car, s.a), "send")
	s.b.understrike_floors[1].room.type = "barracks"
	w.factions[0].power_prod = 0
	check(not Understrike.bunker_has_power(w, s.b), "fixture: no power")
	var evs := _run(w, 4000, func():
		w.factions[0].power_prod = 0
		return String(s.train.state) == "idle")
	check_eq(_left(evs).map(func(ev): return [int(ev.count), ev.reason]), [[1, "The %s did not reach the platform in time." % Rail13.unit_name(car)]], "late: said once")
	check_eq(RailPage13.alert(w, _left(evs)[0], 0).get("text"), "Train 1: The %s did not reach the platform in time. 1 vehicle stays in %s." % [Rail13.unit_name(car), Rail13.name_of(w, int(s.b.id))], "in the alerts")
	check_eq(RailPage13.alert(w, _left(evs)[0], 1), {}, "not for the other side")
	check(not car.has(Trains13.BOARD_KEY) and not s.train.has("reserve"), "it waits no longer, no bay is held")
	_books_ok()
	# the train is called back, destroyed, or the station is lost while two wait
	for how in ["recall", "destroy", "wreck", "far"]:
		s = _far(160)
		w = s.w
		var cars := [_park(w, s.b, "ifv"), _park(w, s.b, "ifv")]
		if how == "recall":
			w.sys_state.rail13.tracks[s.lid].lock = 999
			_ghost(w, s.a)
		for u in cars:
			_ok(w, _send(s.b, u, s.a), "%s: send" % how)
		if how == "recall":
			var got := do_cmd(w, 0, _train_order(s.train, "recall"))
			check_eq(rejected_reason(got), "", "recall")
			evs = got if got is Array else w.events
		else:
			_run(w, 60)
			match how:
				"destroy":
					Trains13.destroy(w, int(s.train.id), 1, "It was destroyed.")
				"wreck":
					Attacks13.wreck(w, int(s.b.id), false, 1)
				"far":
					Attacks13.wreck(w, int(s.a.id), false, 1)
			evs = w.events.duplicate()
			evs.append_array(_run(w, 5000, func(): return not w.sys_state.rail13.trains.has(int(s.train.id)) or String(s.train.state) == "idle"))
		if how != "far":   # the goal is lost: the train still fetches them and says it when it cannot set off
			check_eq(_left(evs).map(func(ev): return int(ev.count)), [2], "%s: two stay, said once (%s)" % [how, _left(evs)])
		else:
			check_eq(_left(evs).size(), 1, "far: said once (%s)" % [_left(evs)])
		check(cars.all(func(u): return not u.has(Trains13.BOARD_KEY)), "%s: nobody waits any more" % how)


# ---------------------------------------------------------------- saves
## Saved while two wait, one of them in the lift's queue: the loaded match brings both there on the same tick.
func test_saved_while_they_wait() -> void:
	for at in [5, 45, 150, 400]:
		var s := _far(160)
		var w: SimWorld = s.w
		var cars := [_park(w, s.b, "ifv"), _park(w, s.b, "ifv", 2)]
		for u in cars:
			_ok(w, _send(s.b, u, s.a), "send")
		_run(w, at)
		var back := SimWorld.from_dict(bytes_to_var(var_to_bytes(w.to_dict())))
		check_eq(back.state_hash(), w.state_hash(), "tick %d: loaded" % at)
		var came: Array = []
		for world in [w, back]:
			var t0: int = world.tick
			var e: Dictionary = world.entities[int(s.a.id)]
			_run(world, 5000, func(): return cars.all(func(u): return _on_floor(e, int(u.id)) == 0))
			came.append([world.tick - t0, cars.map(func(u): return _on_floor(e, int(u.id)))])
			check_eq(Network13.count_check(world), [], "all counted once")
		check_eq(came[0][1], [0, 0], "tick %d: both arrive" % at)
		check_eq(came[1], came[0], "tick %d: and in the loaded match on the same tick" % at)


## A save from before the mark stood on the vehicle: it is on its order.
func test_a_save_with_the_mark_on_the_order() -> void:
	var s := _far(20)
	var w: SimWorld = s.w
	var car := _park(w, s.b, "ifv")
	_ok(w, _send(s.b, car, s.a), "send")
	car.erase(Trains13.BOARD_KEY)
	car.uorder = {"type": "move", "floor_id": int(s.b.understrike_floors[0].id), "target": C4.TRAIN_POINT, "path": [], "phase": "plan", Trains13.BOARD_KEY: int(s.train.id)}
	_run(w, 3000, func(): return _on_floor(s.a, int(car.id)) == 0)
	check_eq(_on_floor(s.a, int(car.id)), 0, "it arrives")
	_books_ok()


# ---------------------------------------------------------------- B2: a train that waits for a way home
## A freight train in B with its load delivered, the only line gone behind it.
func _stranded(state := "collapsed") -> Dictionary:
	var s := _far(40, FREIGHT)
	var w: SimWorld = s.w
	_fill(w, s.a, "ore", 200)
	_ok(w, _cmd("network13_ship", s.a, {"key": "ore", "pallets": 4, "to_bunker": int(s.b.id)}), "ship")
	_run(w, 2000, func(): return String(s.train.state) == "unloading")
	if state == "open":
		Rail13.cut_track(w, s.lid, [20], "test")
	else:
		Links13.cut(w, s.lid, "damage" if state == "collapsed" else "cave_in", 20)
	_run(w, 600)
	check_eq([String(s.train.state), String(s.train.leg), int(s.train.at)], ["wait", "home", int(s.b.id)], "fixture: it waits in B for a way home")
	return s


func test_a_stranded_train_takes_a_new_home() -> void:
	var s := _stranded()
	var w: SimWorld = s.w
	check(String(s.train.reason).contains("has collapsed: re-bore it") and String(s.train.reason).ends_with("Or give it a new home: %s." % Rail13.name_of(w, int(s.b.id))), "it names what helps: %s" % s.train.reason)
	_ok(w, _home(s.train, s.b), "a new home where it stands")
	check_eq([String(s.train.state), String(s.train.berth), int(s.train.home), String(s.train.reason)], ["idle", "home", int(s.b.id), ""], "at home")
	var st: Dictionary = w.sys_state.rail13.stations
	check_eq([int(st[int(s.a.id)].home), int(st[int(s.b.id)].home), int(st[int(s.b.id)].visitor)], [-1, int(s.train.id), -1], "one berth, the visitors' track is free")
	check(not w.sys_state.network13.has("shipments"), "its shipment is closed")
	Links13._net(w).links[s.lid].state = "open"
	_track(w, s.lid)
	w.sys_state.rail13.tracks[s.lid].cut = []
	_ok(w, _cmd("network13_ship", s.b, {"key": "ore", "pallets": 2, "to_bunker": int(s.a.id)}), "and works again from there")
	_run(w, 3000, func(): return Stock13.stock_of(w, s.a, "ore") >= 150 and String(s.train.state) == "idle")
	check_eq([Stock13.stock_of(w, s.a, "ore"), int(s.train.at)], [150, int(s.b.id)], "delivered, home in B")
	_books_ok()


## B's home track is another train's: only Scrap is left, and the text says that.
func test_a_stranded_train_is_scrapped_when_no_station_is_free() -> void:
	var s := _far(40, FREIGHT)
	var w: SimWorld = s.w
	_train(w, s.b, FREIGHT)
	_fill(w, s.a, "ore", 100)
	_ok(w, _cmd("network13_ship", s.a, {"key": "ore", "pallets": 4, "to_bunker": int(s.b.id)}), "ship")
	_run(w, 2000, func(): return String(s.train.state) == "unloading")
	check_eq(w.preview_command(_train_order(s.train, "scrap")), "It must stand idle at a station.", "not while it unloads")
	Links13.cut(w, s.lid, "damage", 20)
	_run(w, 600)
	check_eq(w.preview_command(_home(s.train, s.b)), "That station already has a train.", "B is taken")
	check(String(s.train.reason).ends_with("Or scrap it."), "it names what helps: %s" % s.train.reason)
	s.train.cars[1].goods = {"ore": 1}
	check_eq(w.preview_command(_train_order(s.train, "scrap")), "Unload it first.", "never with a load aboard")
	s.train.cars[1].goods = {}
	_ok(w, _train_order(s.train, "scrap"), "scrap")
	check(not w.sys_state.rail13.trains.has(int(s.train.id)), "gone")
	check_eq(int(w.sys_state.rail13.stations[int(s.b.id)].visitor), -1, "its track is free")
	check(not w.sys_state.network13.has("shipments"), "its shipment is closed")
	_books_ok()


## What the waiting train tells the player to do is an order the match takes, or names what it needs.
func test_the_waiting_text_names_a_real_way_out() -> void:
	for state in ["open", "blocked", "collapsed"]:
		var s := _stranded(state)
		var w: SimWorld = s.w
		var why := String(s.train.reason)
		var relay := w.preview_command(_cmd("rail13_lay", s.a, {"link_id": s.lid, "kind": "rail"}))
		var reopen := w.preview_command(_cmd("network13_reopen_link", s.a, {"link_id": s.lid}))
		check_eq([why.contains("relay it"), why.contains("reopen it"), why.contains("re-bore it")], [state == "open", state == "blocked", state == "collapsed"], "%s: %s" % [state, why])
		check_eq(relay == "", state == "open", "%s: relay: %s" % [state, relay])
		check_eq(reopen == "", state == "blocked", "%s: reopen: %s" % [state, reopen])


## A station no track reaches is no home: refused, greyed on the card after those that can be taken.
func test_a_home_without_a_line_is_refused() -> void:
	var w := _world()
	var bs := _bunkers(w, 4)
	_link(w, bs[0], bs[3], 30)
	for b in bs:
		_station(w, b)
	var train := _train(w, bs[0], FREIGHT)
	var why := "No whole rail line leads there from %s." % Rail13.name_of(w, int(bs[0].id))
	check_eq(w.preview_command(_home(train, bs[1])), why, "refused")
	bs[3].understrike_floors[0].lockdown = true
	check(w.preview_command(_home(train, bs[3])).ends_with("is locked down."), "a shut one says why: %s" % w.preview_command(_home(train, bs[3])))
	bs[3].understrike_floors[0].erase("lockdown")
	var c := RailPage13.card(w, 0, {"view": "home", "id": int(train.id)})
	check_eq(c.buttons.map(func(b): return [int(b.cmd.bunker_id), String(b.get("why", ""))]), [[int(bs[3].id), ""], [int(bs[1].id), why], [int(bs[2].id), why]], "the card: first the one it can take, the others greyed")
	check(c.buttons.slice(1).all(func(b): return String(b.sub) != "free · at once"), "the reason stands on the button: %s" % c.buttons[1].sub)
	_ok(w, _home(train, bs[3]), "the one with a line")
	_run(w, 1500, func(): return String(train.state) == "idle")
	check_eq([int(train.at), int(train.home)], [int(bs[3].id), int(bs[3].id)], "it moved")
	_books_ok()


## Its mind changed before it leaves, with the visitors' track free or taken: back to the station it never left.
func test_a_new_home_taken_back() -> void:
	for taken in [false, true]:
		var s := _far(40, FREIGHT)
		var w: SimWorld = s.w
		var st: Dictionary = w.sys_state.rail13.stations
		if taken:
			st[int(s.a.id)].visitor = 999
			_ghost(w, s.a)
		s.train.hold = true
		_ok(w, _home(s.train, s.b), "to B, on Hold")
		check_eq(String(s.train.state), "wait", "it waits")
		_ok(w, _home(s.train, s.a), "back to A")
		check_eq([String(s.train.state), String(s.train.berth), int(s.train.home), s.train.has("from_home")], ["idle", "home", int(s.a.id), false], "at home in A")
		check_eq([int(st[int(s.a.id)].home), int(st[int(s.a.id)].visitor), int(st[int(s.b.id)].home)], [int(s.train.id), 999 if taken else -1, -1], "every track right")


# ---------------------------------------------------------------- the small ones
## F3: a hub and no station here: rail is refused with the true reason, the road works.
func test_no_station_here_is_said() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	_link(w, bs[0], bs[1], 40)
	_link(w, bs[1], bs[2], 40)
	_station(w, bs[0])
	_station(w, bs[2])
	_hub(w, bs[1])
	_train(w, bs[0], MOTORAIL)
	var car := _park(w, bs[1], "ifv")
	check_eq(w.preview_command(_send(bs[1], car, bs[2])), "%s has no rail station: a train takes vehicles aboard at a station." % Rail13.name_of(w, int(bs[1].id)), "by rail")
	_ok(w, _send(bs[1], car, bs[2], "road"), "by road")


## F4: the hub ahead stays until the train is through; one that only leaves its own station does not hold it.
func test_a_hub_is_not_cleared_under_a_train() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	var first := _link(w, bs[0], bs[1], 40)
	var second := _link(w, bs[1], bs[2], 40)
	_station(w, bs[0])
	_station(w, bs[2])
	_hub(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 200)
	var clear := _cmd("network13_clear_module", bs[1], {"floor_id": int(bs[1].understrike_floors[-1].id)})
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 8, "to_bunker": int(bs[2].id)}), "ship")
	_run(w, 2000, func(): return int(train.lk) == first)
	check_eq(w.preview_command(clear), "Train 1 is on its way to this hub: wait until it is through.", "refused")
	_run(w, 2000, func(): return int(train.lk) == second)
	check_eq(w.preview_command(clear), "", "through: it may go")
	_run(w, 2000, func(): return int(train.lk) == second and int(train.dir) != 0 and String(train.leg) == "home")
	check(w.preview_command(clear).begins_with("Train 1 is on its way"), "and on the way back again")
	_run(w, 3000, func(): return String(train.state) == "idle")
	_ok(w, clear, "clear it")
	_books_ok()
	var s := _far(40, FREIGHT)   # its line comes in on the station's own floor: the hub there is not needed
	_hub(s.w, s.b)
	_fill(s.w, s.a, "ore", 100)
	_ok(s.w, _cmd("network13_ship", s.a, {"key": "ore", "pallets": 4, "to_bunker": int(s.b.id)}), "ship")
	_run(s.w, 2000, func(): return int(s.train.lk) == int(s.lid))
	_ok(s.w, _cmd("network13_clear_module", s.b, {"floor_id": int(s.b.understrike_floors[-1].id)}), "clear a hub the train does not need")
	var had := Stock13.stock_of(s.w, s.b, "ore")   # half the hub's ore came back
	_run(s.w, 3000, func(): return String(s.train.state) == "idle")
	check_eq([had, Stock13.stock_of(s.w, s.b, "ore")], [had, had + 100], "it arrives all the same")


## F5: the station is wrecked while its lift goes down: the bays it held are free.
func test_a_wrecked_station_holds_no_bays() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_station(w, e, 2)
	var ids: Array = []
	for i in 2:
		ids.append(w.spawn_unit("ifv", 0, Vector2(e.pos) + Vector2(3.0 + i, 3.0)))
	var floor: Dictionary = e.understrike_floors[2]
	_ok(w, _cmd("rail13_lift", e, {"vehicle_ids": ids, "to": int(floor.id)}), "down")
	var lift: Dictionary = w.sys_state.rail13.lifts[int(e.id)]
	_run(w, 1500, func(): return String(lift.state) == "moving" and int(lift.pos) > 100)
	check(floor.has("net13_reserved"), "fixture: bays held")
	Attacks13.wreck(w, int(e.id), false, 1)
	check(not floor.has("net13_reserved"), "no bay stays held")
	_run(w, 5)
	_books_ok()


## G1: Raise All names no vehicle: the one that waited for a train is off its list and carries no mark, on its way to the platform too.
func test_raise_all_ends_the_wait() -> void:
	for near in [false, true]:
		var s := _far(60 if near else 160)
		var w: SimWorld = s.w
		w.factions[0].power_prod = 5000
		var car := _park(w, s.b, "ifv")
		_ok(w, _send(s.b, car, s.a), "send")
		_run(w, 2000 if near else 40, func(): return near and car.get("uorder", {}).has(Trains13.BOARD_KEY))
		var f := int(s.b.understrike_floors[0].id)
		_ok(w, _cmd("understrike_lift", s.b, {"floor_id": f, "up": true}), "raise all")
		check(not car.has(Trains13.BOARD_KEY), "no mark")
		check_eq([s.train.job.get("ids", []), s.train.has("reserve")], [[], false], "off the list, its bay is free")
		_run(w, 3000, func(): return w.entities.has(int(car.id)) and String(s.train.state) == "idle")
		_run(w, 40)
		_ok(w, _cmd("understrike_lift", s.b, {"floor_id": f, "up": false}), "down again")
		_run(w, 1500, func(): return _on_floor(s.b, int(car.id)) == 0)
		_run(w, 200)
		car = Floor11.find_unit(s.b, int(car.id))
		check(not car.is_empty() and not car.has(Trains13.BOARD_KEY) and not car.has("uorder"), "parked and free: %s" % [car.get("uorder")])
		_books_ok()


## G4: a civil floor takes every bay, so none is begun while a vehicle is on its way there: by train, from another floor, with the main lift.
func test_no_civil_floor_under_a_vehicle_that_comes() -> void:
	const COMES := "A vehicle is on its way to this floor: a full floor leaves no bays."
	var w := _world({"civil13": true, "land": true})
	w.factions[0].power_prod = 5000
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1], 60)
	_station(w, bs[0])
	_station(w, bs[1])
	var train := _train(w, bs[0], MOTORAIL)
	var goal: Dictionary = bs[1].understrike_floors[0]
	goal.erase("room")
	var build := _cmd("understrike_build_room", bs[1], {"floor_id": int(goal.id), "room": "commons"})
	check_eq(w.preview_command(build), "", "fixture: it may be built")
	var car := _park(w, bs[0], "ifv")
	_ok(w, _send(bs[0], car, bs[1]), "send")
	check_eq(w.preview_command(build), COMES, "the train brings one")
	_run(w, 4000, func(): return _on_floor(bs[1], int(car.id)) == 0 and String(train.state) == "idle")
	check(w.preview_command(build).begins_with("Move the vehicles off this floor first"), "it is there")
	_ok(w, _order(bs[1], car, "move", 1), "to B2")
	_run(w, 1500, func(): return _on_floor(bs[1], int(car.id)) == 1 and not car.has("uorder"))
	check_eq(w.preview_command(build), "", "gone again: it may be built")
	_ok(w, _order(bs[1], car, "move", 0), "back to B1")
	check_eq(w.preview_command(build), COMES, "one comes from B2")
	_ok(w, _order(bs[1], car, "stop"), "stop")
	_run(w, 400, func(): return not car.has("uorder") and w.preview_command(build) != COMES)
	check_eq([_on_floor(bs[1], int(car.id)), w.preview_command(build)], [1, ""], "called off")
	w.spawn_unit("ifv", 0, Vector2(bs[1].pos) + Vector2(3, 3))
	_ok(w, _cmd("understrike_lift", bs[1], {"floor_id": int(goal.id), "up": false}), "one from the surface")
	check_eq(w.preview_command(build), COMES, "the main lift brings one")
	_books_ok()
