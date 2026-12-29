extends RefCounted
## G13 slice 4 LOG-03: trains (plan/s4.md). A train is one record in sys_state.rail13.trains, never a unit on a floor or on the map:
##   {id, owner, name, kind, cars [{type, goods {key: n}, vehicle {unit}}], hp, max_hp, home (bunker or -1), at (bunker or -1), berth "home" | "visitor" | "hub" | "",
##    state idle | wait | boarding | loading | unloading | run | held, leg "" | source | dest | home, route [link ids], i, lk (link or -1), pos (milli-tiles from the
##    link's end a), dir, back, from_visit (bunker whose visitor berth it still keeps, or -1), book (bunker whose visitor berth waits for it, or -1),
##    book_to? (on its way to a load and while it takes it aboard: the bunker it brings it to, whose visitor berth waits for it too),
##    job {} | {kind "goods", ship, from, to} | {kind "vehicles", from, to, ids, limit}, ticks, hold, reason, reserve?}
## Safety, in this order: a train locks every link of its way in one go, keeps the berth it left until its first link is behind it, and has its next berth booked before
## it starts; one that sets off for a load books the berth where it brings it as well (_second). So no two trains meet, a train that must turn back always has
## somewhere to stand, and none waits for another in a ring; a ring out of an older save is ended by one of them (_gives_way).
## Goods jobs are slice 2 shipments (net.shipments, `train` set); the routes come from Trips13.find_route.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const Transport = preload("res://sim/systems/transport.gd")

const BOARD_KEY := "rail13_board"   # on a vehicle sent by train until it is aboard, whatever moves it meanwhile: the train's id (saved). Any order of the player's ends it (let_go). On its drive to the platform too


static func _rail() -> GDScript:
	return SimWorld.Network13.Rail13


static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state.rail13


static func total(goods: Dictionary) -> int:
	var n := 0
	for key in goods:
		n += int(goods[key])
	return n


static func goods_of(train: Dictionary) -> Dictionary:
	var out := {}
	for c in train.cars:
		for key in c.goods:
			out[key] = int(out.get(key, 0)) + int(c.goods[key])
	return out


static func vehicles_of(train: Dictionary) -> Array:
	if String(train.get("kind", "")) == "maglev":
		return SimWorld.Network13.Maglev13.MagTrains13.units_of(train)   # slice 9
	return train.cars.filter(func(c): return not (c.vehicle as Dictionary).is_empty()).map(func(c): return c.vehicle)


static func room_goods(train: Dictionary) -> int:
	var n := 0
	for c in train.cars:
		n += int(C4.car(String(c.type)).get("goods", 0))
	return n


static func _speed(train: Dictionary) -> int:
	return int(C4.kind(String(train.kind)).speed)


# ---------------------------------------------------------------- making up a train
static func _cost(cars: Array) -> Dictionary:
	var cost := {}
	for type in cars:
		var c: Dictionary = C4.car(String(type)).cost
		for key in c:
			cost[key] = int(cost.get(key, 0)) + int(c[key])
	return cost


## `cars`: car types, one engine first.
static func make_error(w: SimWorld, bunker: int, cars: Variant) -> String:
	if not (cars is Array) or (cars as Array).is_empty():
		return "Choose the cars of the train."
	for type in cars:
		if typeof(type) != TYPE_STRING or C4.car(String(type)).is_empty() or String(C4.car(String(type)).kind) == "maglev":   # those are maglev13_train's
			return "Choose the cars of the train."
	var kind := String(C4.car(String(cars[0])).kind)
	if String(cars[0]) != String(C4.kind(kind).engine) or (cars as Array).count(cars[0]) != 1:
		return "A train has one engine, at its head."
	if cars.size() < 2:
		return "Add at least one car behind the engine."
	if cars.size() - 1 > C4.CARS_MAX:
		return "A train takes %d cars at most." % C4.CARS_MAX
	if (cars as Array).any(func(t): return String(C4.car(String(t)).kind) != kind):
		return "These cars run on different tracks."
	var st: Dictionary = _st(w).stations.get(bunker, {})
	if st.is_empty():
		return "Build a rail station in this bunker first."
	var shut: String = _rail().station_shut(w, st)
	if shut != "":
		return shut
	var entrance: Dictionary = w.entities[bunker]
	if int(w.factions[int(entrance.owner)].get("stage", 0)) < int(C4.kind(kind).stage):
		return "Reach Stage %d first." % int(C4.kind(kind).stage)
	if st.has("build"):
		return "This station is already making up a train."
	if int(st.home) >= 0:
		return "This station already has a train: one station keeps one."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	return SimWorld.Network13.Stock13.can_spend_at(w, entrance, _cost(cars))


static func make(w: SimWorld, bunker: int, cars: Array) -> void:
	var entrance: Dictionary = w.entities[bunker]
	if not SimWorld.Network13.Stock13.spend_at(w, entrance, _cost(cars), "rail13_train"):
		return
	var ticks := 0
	for type in cars:
		ticks += int(C4.car(String(type)).ticks)
	if SimWorld.Construction.instant(w):
		ticks = 1
	_st(w).stations[bunker].build = {"cars": cars.duplicate(), "ticks": ticks, "total": ticks, "pause": ""}
	w.emit("Rail13TrainOrdered", {"owners": [int(entrance.owner)], "building_id": bunker, "cars": cars.duplicate()})


static func _tick_build(w: SimWorld, st: Dictionary) -> void:
	if not st.has("build"):
		return
	var why: String = _rail().station_shut(w, st)
	if why == "" and not U.bunker_has_power(w, w.entities[int(st.bunker)]):
		why = "No power in %s." % _rail().name_of(w, int(st.bunker))
	st.build.pause = why
	if why != "":
		return
	st.build.ticks = int(st.build.ticks) - 1
	if int(st.build.ticks) <= 0:
		var cars: Array = st.build.cars
		st.erase("build")
		add(w, st, cars)


## A finished train at its home station (the practice builder and tests call it too). Returns its id.
static func add(w: SimWorld, st: Dictionary, cars: Array) -> int:
	var rail := _st(w)
	rail.named = int(rail.named) + 1
	var hp := 0
	var made: Array = []
	for type in cars:
		hp += int(C4.car(String(type)).hp)
		made.append({"type": String(type), "goods": {}, "vehicle": {}})
	var id := w._new_id()
	rail.trains[id] = {"id": id, "owner": int(st.owner), "name": "Train %d" % int(rail.named), "kind": String(C4.car(String(cars[0])).kind), "cars": made, "hp": hp, "max_hp": hp,
		"home": int(st.bunker), "at": int(st.bunker), "berth": "home", "state": "idle", "leg": "", "route": [], "i": 0, "lk": -1, "pos": 0, "dir": 1, "back": false,
		"from_visit": -1, "book": -1, "job": {}, "ticks": 0, "hold": false, "reason": ""}
	st.home = id
	w.emit("Rail13TrainBuilt", {"owners": [int(st.owner)], "train_id": id, "building_id": int(st.bunker)})
	return id


# ---------------------------------------------------------------- the player's orders to a train
static func order_error(w: SimWorld, cmd: Dictionary) -> String:
	var train: Dictionary = _st(w).trains.get(int(cmd.get("train_id", -1)), {})
	if train.is_empty() or int(train.owner) != int(cmd.issuer):
		return "Choose a train of yours."
	if String(train.get("kind", "")) == "maglev":
		return SimWorld.Network13.Maglev13.MagTrains13.order_error(w, cmd)   # slice 9
	match String(cmd.get("order", "")) if typeof(cmd.get("order")) == TYPE_STRING else "":
		"hold":
			return "It is already on Hold." if bool(train.hold) else ""
		"go":
			return "" if bool(train.hold) else "It is not on Hold."
		"recall":
			if (train.job as Dictionary).is_empty():
				return "It has no job to call off."
			if String(train.leg) == "home":
				return "It is already on its way home."
			if String(train.state) == "unloading":
				return "It is already unloading."
			if int(train.lk) >= 0:
				return "It is in the tunnel: call it back when it stands at a station or a hub."
			return ""
		"home":
			var to := int(cmd.get("bunker_id", -1))
			var st: Dictionary = _st(w).stations.get(to, {})
			if st.is_empty() or _rail().holder(w, to) != int(train.owner):
				return "Choose a station of yours."
			if to == int(train.home):
				return "That is already its home."
			if not int(st.home) in [-1, int(train.id)] or st.has("build"):   # its own: it never left the track there (from_home)
				return "That station already has a train."
			if not _free_to_change(train):
				return "It is busy: wait until its job is done."
			return _no_way(w, train, to)
		"scrap":
			if not _free_to_change(train) or String(train.berth) == "hub":
				return "It must stand idle at a station."
			if not vehicles_of(train).is_empty() or not goods_of(train).is_empty():
				return "Unload it first."
			return ""
	return "This order is not valid."


## Idle, or its work is done and it only waits for a way home.
static func _free_to_change(train: Dictionary) -> bool:
	return String(train.state) == "idle" or (String(train.state) == "wait" and String(train.leg) == "home")


## Why no train of this kind gets from where it stands to station `to` now; "" when it does, or stands there.
static func _no_way(w: SimWorld, train: Dictionary, to: int) -> String:
	if to == int(train.at) or not SimWorld.Network13.Trips13.find_route(w, int(train.at), to, String(train.kind)).is_empty():
		return ""
	var shut: String = _rail().station_shut(w, _st(w).stations.get(to, {}))
	return shut if shut != "" else "No whole rail line leads there from %s." % _rail().name_of(w, int(train.at))


static func order(w: SimWorld, cmd: Dictionary) -> void:
	var train: Dictionary = _st(w).trains[int(cmd.train_id)]
	if String(train.get("kind", "")) == "maglev":
		SimWorld.Network13.Maglev13.MagTrains13.order(w, cmd)   # slice 9
		return
	match String(cmd.order):
		"hold":
			train.hold = true
		"go":
			train.hold = false
			if String(train.state) != "run":
				train.reason = ""
		"recall":
			_give_up(w, train, "The train was called back.")
		"home":
			_set_home(w, train, int(cmd.bunker_id))
			_go(w, train, "home")
		"scrap":
			_scrap(w, train)


## Half its credits and ore come back, the ore into this bunker's Storage as far as it fits.
static func _scrap(w: SimWorld, train: Dictionary) -> void:
	var back := _cost(train.cars.map(func(c): return c.type))
	for key in back:
		back[key] = int(back[key]) / 2
	var entrance: Dictionary = w.entities[int(train.at)]
	var ship := _ship(w, train)
	if not ship.is_empty():   # delivered: it was on its way home
		SimWorld.Network13.Freight13._close(w, ship)
	_forget(w, train)
	w.credit(int(train.owner), back, "rail13_scrap")
	for key in SimWorld.Network13.Stock13.KEYS:
		if back.has(key):
			SimWorld.Network13.Stock13.put(w, entrance, key, int(back[key]))


## Its new home counts at once. The track it stands on stays its own until its first link is behind it (_leave_link): as visitor when that is free, else `from_home`.
## The station it stands at as its new home: the visitors' track there is free again.
static func _set_home(w: SimWorld, train: Dictionary, bunker: int) -> void:
	var stations: Dictionary = _st(w).stations
	var old := int(train.home)
	if int(stations.get(old, {}).get("home", -1)) == int(train.id):
		stations[old].home = -1
		if int(train.at) == old and String(train.berth) == "home":
			if int(stations[old].visitor) < 0:
				stations[old].visitor = int(train.id)
				train.berth = "visitor"
			else:
				stations[old].home = int(train.id)
				train.from_home = old
	if int(train.get("from_home", -1)) == bunker:
		train.erase("from_home")
	if int(train.at) == bunker and String(train.berth) == "visitor":
		if int(stations[bunker].visitor) == int(train.id):
			stations[bunker].visitor = -1
		train.berth = "home"
	train.home = bunker
	stations[bunker].home = int(train.id)


# ---------------------------------------------------------------- choosing: rail or road
static func _road_ticks(cells: int, speed_milli: int) -> int:
	return cells * 1000 / maxi(1, speed_milli)


static func length_of(w: SimWorld, route: Array) -> int:
	var n := 0
	for lid in route:
		n += int(w.sys_state.network13.links[int(lid)].length)
	return n


## The idle train that would do a job from `from` to `to` soonest: {train, ticks (the way alone)} or {}. `fits(train)` says whether it can carry the load.
static func pick(w: SimWorld, fid: int, from: int, to: int, fits: Callable) -> Dictionary:
	var best := {}
	var trains: Dictionary = _st(w).trains
	for id in _rail().sorted(trains):
		var t: Dictionary = trains[id]
		if String(t.get("kind", "")) == "maglev" or int(t.owner) != fid or String(t.state) != "idle" or bool(t.hold) or not (t.job as Dictionary).is_empty() or int(t.home) < 0 or not fits.call(t):
			continue
		var there: Array = SimWorld.Network13.Trips13.find_route(w, from, to, String(t.kind))
		if there.is_empty():
			continue
		var cells := length_of(w, there)
		if int(t.at) != from:
			var out: Array = SimWorld.Network13.Trips13.find_route(w, int(t.at), from, String(t.kind))
			if out.is_empty():
				continue
			cells += length_of(w, out)
		var ticks := _road_ticks(cells, _speed(t))
		if best.is_empty() or ticks < int(best.ticks):
			best = {"train": t, "ticks": ticks}
	return best


static func load_ticks(train: Dictionary, n: int) -> int:
	var pairs: int = (train.cars.size() - 1 + C4.PLATFORM_CARS - 1) / C4.PLATFORM_CARS
	return C4.LOAD_BASE + (n + C4.PALLET - 1) / C4.PALLET * C4.PALLET_TICKS + maxi(0, pairs - 1) * C4.DRAW_TICKS


## Freight13 (standing orders and Ship): {train, n} when a train is the better way for up to n of a good, {} when the road carrier is.
## Better: no carrier is free, or less time for each unit moved.
static func offer_goods(w: SimWorld, fid: int, from: int, to: int, n: int) -> Dictionary:
	if not w.sys_state.has("rail13") or n <= 0:
		return {}
	var best := pick(w, fid, from, to, func(t): return room_goods(t) > 0 and goods_of(t).is_empty() and vehicles_of(t).is_empty())
	if best.is_empty():
		return {}
	var m := mini(n, room_goods(best.train))
	var freight := SimWorld.Network13.Freight13
	var carrier: Dictionary = freight.pick_carrier(w, fid, from)
	var road: int = freight.route_cost(w, from, to)
	if not carrier.is_empty() and road >= 0:
		var k := mini(n, freight.load_max())
		var by_rail := int(best.ticks) + 2 * load_ticks(best.train, m)
		var speed := roundi(float(Content.unit(freight.CARRIER).get("speed", 2.0)) * 1000.0) / SimWorld.TICK_RATE
		var by_road: int = _road_ticks(road + maxi(0, freight.route_cost(w, int(carrier.at), from)), speed) + C4.ROAD_GOODS + 2 * freight.load_ticks(w, w.entities[from], k)
		if by_rail * k >= by_road * m:
			return {}
	return {"train": best.train, "n": m}


## Starts a shipment on a train: the same record, events and accounts as a carrier's (Freight13), `train` set. True when it started.
static func ship_goods(w: SimWorld, fid: int, order_id: int, from: int, to: int, key: String, n: int) -> bool:
	var offer := offer_goods(w, fid, from, to, n)
	if offer.is_empty():
		return false
	var net: Dictionary = w.sys_state.network13
	var train: Dictionary = offer.train
	var sid := w._new_id()
	if not net.has("shipments"):
		net.shipments = {}
	net.shipments[sid] = {"id": sid, "owner": fid, "order": order_id, "from": from, "to": to, "carrier": int(train.id), "train": int(train.id), "trip": -1,
		"state": "assigned", "goods": {}, "want": {key: int(offer.n)}, "ticks": 0, "reason": ""}
	w.emit("Network13ShipmentStarted", {"owners": [fid], "ship_id": sid, "from": from, "to": to, "goods": {key: int(offer.n)}})
	train.job = {"kind": "goods", "ship": sid, "from": from, "to": to}
	_go(w, train, "source")
	return true


## network13_send_vehicle: the train that takes this vehicle, {} when the road does. `road_error`: the road's own refusal, "" when it could go.
## A train already boarding for the same bunker is joined while it has a car free.
static func offer_vehicle(w: SimWorld, fid: int, from: int, to: int, unit: Dictionary, road_error: String) -> Dictionary:
	if vehicle_error(w, fid, from, to, unit) != "":
		return {}
	var best := _boarding_for(w, fid, from, to)
	if best.is_empty():
		best = pick(w, fid, from, to, func(t): return _free_cars(t) > 0 and vehicles_of(t).is_empty() and goods_of(t).is_empty())
	if best.is_empty():
		return {}
	if road_error == "":
		var speed := roundi(float(Content.unit(String(unit.def)).get("speed", 2.0)) * 1000.0) / SimWorld.TICK_RATE
		var road := length_of(w, SimWorld.Network13.Trips13.find_route(w, from, to))
		if int(best.ticks) + C4.RAIL_VEHICLE + 2 * C4.TIE_TICKS >= _road_ticks(road, speed) + C4.ROAD_VEHICLE:
			return {}
	return best


static func _boarding_for(w: SimWorld, fid: int, from: int, to: int) -> Dictionary:
	for id in _rail().sorted(_st(w).trains):
		var t: Dictionary = _st(w).trains[id]
		if String(t.get("kind", "")) != "maglev" and int(t.owner) == fid and String(t.job.get("kind", "")) == "vehicles" and int(t.job.from) == from and int(t.job.to) == to and not bool(t.hold) \
				and String(t.leg) == "source" and String(t.state) in ["wait", "run", "boarding"] and _free_cars(t) > (t.job.ids as Array).size() - vehicles_of(t).size():
			return {"train": t, "ticks": _road_ticks(length_of(w, SimWorld.Network13.Trips13.find_route(w, from, to, String(t.kind))), _speed(t))}
	return {}


static func _free_cars(train: Dictionary) -> int:
	return train.cars.filter(func(c): return int(C4.car(String(c.type)).get("vehicles", 0)) > 0 and (c.vehicle as Dictionary).is_empty()).size()


## Why this vehicle cannot go by train at all, whatever train is free ("" = it can): size first, then the way, then room at both ends.
static func vehicle_error(w: SimWorld, fid: int, from: int, to: int, unit: Dictionary) -> String:
	var sizes: Dictionary = Content13.CARRY_MEASURED
	if unit.has("design13") and sizes.has(String(unit.def)):   # slice 7: as it is now, with its packages
		sizes = {String(unit.def): SimWorld.Design13.size_with(String(unit.def), SimWorld.Design13.packs_of(unit))}
	var err := C4.gauge_error(String(unit.def), sizes, _rail().unit_name(unit))
	if err != "":
		return err
	if not SimWorld.Network13.Trips13.goods_of(unit).is_empty():
		return "Unload it first."
	if not _st(w).stations.has(from):
		return "%s has no rail station: a train takes vehicles aboard at a station." % _rail().name_of(w, from)
	var its := train_of(w, unit)
	if not its.is_empty() and int(its.job.to) == to:
		return "It already waits for %s." % its.name
	if not C4.KINDS.keys().any(func(k): return not SimWorld.Network13.Trips13.find_route(w, from, to, String(k)).is_empty()):
		return "There is no whole rail line with a station at each end to %s." % _rail().name_of(w, to)
	var floor: Dictionary = _rail().station_floor(w, _st(w).stations[from])
	var entrance: Dictionary = w.entities[from]
	if int(Floor11.floor_of(entrance, unit).get("id", -1)) != int(floor.id):
		if not SimWorld.Network13.Trips13._lift_ok(unit):
			return "This machine cannot use the lift: park it on %s, the station's floor." % _rail().floor_name(w, from, int(floor.id))
		if not SimWorld.FullFloor13.fits(floor, _rail().bays_of(unit)):
			return "%s, the station's floor, has no free bay to wait in." % _rail().floor_name(w, from, int(floor.id))
	var far: Dictionary = _rail().station_floor(w, _st(w).stations[to])
	if not SimWorld.FullFloor13.fits(far, _rail().bays_of(unit)):
		return "%s, the station's floor, has no free vehicle bay." % _rail().floor_name(w, to, int(far.id))
	if not _st(w).trains.values().any(func(t): return int(t.owner) == fid and String(t.get("kind", "")) != "maglev" and t.cars.any(func(c): return int(C4.car(String(c.type)).get("vehicles", 0)) > 0)):
		return "You have no train with a vehicle car."
	return ""


## The train this vehicle was sent with and waits for or drives to, or {}.
static func train_of(w: SimWorld, unit: Dictionary) -> Dictionary:
	if not unit.has(BOARD_KEY) or not w.sys_state.has("rail13"):
		return {}
	var train: Dictionary = _st(w).trains.get(int(unit[BOARD_KEY]), {})
	return train if (train.get("job", {}).get("ids", []) as Array).has(int(unit.id)) else {}


## Trips13.player_command and Lift13.start: the player orders this vehicle otherwise: its train no longer waits for it, its bay at the far end is free.
static func let_go(w: SimWorld, unit: Dictionary) -> void:
	var train := train_of(w, unit)
	unit.erase(BOARD_KEY)
	if not train.is_empty():
		_drop(w, train, int(unit.id), {})


## Sends the vehicle by train: books its bay at the far station and calls the train. The vehicle waits in a bay of the station's floor and drives to the
## platform when the train stands there (_bring), so nobody waits on the platform in the way of those who come off a train. True when it did.
static func send_vehicle(w: SimWorld, fid: int, from: int, to: int, unit: Dictionary, road_error: String) -> bool:
	var offer := offer_vehicle(w, fid, from, to, unit, road_error)
	if offer.is_empty():
		return false
	var train: Dictionary = offer.train
	var fresh := (train.job as Dictionary).is_empty()
	var far: Dictionary = _st(w).stations[to]
	var held := int(train.get("reserve", {}).get("bays", 0))
	if not SimWorld.FullFloor13.fits(_rail().station_floor(w, far), held + _rail().bays_of(unit), {}, int(train.id)):   # with the vehicles already on its list
		return false
	if fresh:
		train.job = {"kind": "vehicles", "from": from, "to": to, "ids": [], "limit": 0}
	train.job.ids.append(int(unit.id))
	_rail().hold_bays(w, train, int(train.id), to, int(far.floor_id), held + _rail().bays_of(unit))
	var entrance: Dictionary = w.entities[from]
	Floor11._dequeue(entrance, int(unit.id))
	var drove := not String(unit.get("uorder", {}).get("type", "hold")) == "hold"
	unit.erase("uorder")   # the newest order counts, a Hold too (B-332)
	unit[BOARD_KEY] = int(train.id)
	U._track(w, entrance)
	w.emit("Rail13VehicleSent", {"owners": [fid], "building_id": from, "train_id": int(train.id), "to": to, "unit_id": int(unit.id)})
	if fresh:
		_go(w, train, "source")
	if String(train.state) == "boarding":
		train.job.limit = w.tick + C4.BOARD_LIMIT
		_bring(w, train, unit)
	elif int(unit.get(BOARD_KEY, -1)) == int(train.id):
		_wait_near(w, train, unit)
		if drove and not unit.has("uorder"):
			_park(w, entrance, unit)
	return true


## A vehicle in the hall drives to a bay of its floor.
static func _park(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> void:
	var floor := Floor11.floor_of(entrance, unit)
	if not floor.is_empty() and unit.has("ufp") and not Floor11.in_cabin(entrance, int(unit.id)):
		SimWorld.Network13.Trips13.clear_landing(w, entrance, floor, unit)


## True while this vehicle still waits for this train (a save from before the mark stood on the vehicle has it on its order).
static func _called(train: Dictionary, unit: Dictionary) -> bool:
	return int(unit.get(BOARD_KEY, unit.get("uorder", {}).get(BOARD_KEY, -1))) == int(train.id)


## The train is not there yet: a vehicle on another floor with nothing else to do rides to a bay of the station's floor.
static func _wait_near(w: SimWorld, train: Dictionary, unit: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(train.job.from)]
	var floor: Dictionary = _rail().station_floor(w, _st(w).stations[int(train.job.from)])
	if unit.has("uorder") or Floor11.in_cabin(entrance, int(unit.id)) or int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(floor.id) \
			or not SimWorld.FullFloor13.fits(floor, _rail().bays_of(unit)):
		return
	var trips := SimWorld.Network13.Trips13
	trips._park_order(int(floor.id), unit, trips._bay_there(w, floor, unit))
	U._track(w, entrance)


## The train stands at the platform: the vehicle drives there. One that rides the lift, or steps aside for another (Jam13), is called again after that.
static func _bring(w: SimWorld, train: Dictionary, unit: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(train.job.from)]
	var goal := int(_st(w).stations[int(train.job.from)].floor_id)
	var order: Dictionary = unit.get("uorder", {})
	if order.has(BOARD_KEY) or order.has("jam13") or Floor11.in_cabin(entrance, int(unit.id)):
		return
	if not order.is_empty() and int(Floor11.floor_of(entrance, unit).get("id", -1)) != goal:
		return
	Floor11._dequeue(entrance, int(unit.id))
	unit.uorder = {"type": "move", "floor_id": goal, "target": C4.TRAIN_POINT, "path": [], "phase": "plan", BOARD_KEY: int(train.id)}
	U._track(w, entrance)


## Once a second while the train is on its way to them: who no longer comes is off its list, the others wait near the platform. With nobody left it goes home.
static func _tick_waiting(w: SimWorld, train: Dictionary) -> void:
	if String(train.leg) != "source" or String(train.job.get("kind", "")) != "vehicles" or not _st(w).stations.has(int(train.job.from)):
		return   # a station that is lost: _depart says so
	var entrance: Dictionary = w.entities[int(train.job.from)]
	for id in (train.job.ids as Array).duplicate():
		var unit := Floor11.find_unit(entrance, int(id))
		if unit.is_empty() or not _called(train, unit):
			_drop(w, train, int(id), unit)
		else:
			unit[BOARD_KEY] = int(train.id)
			_wait_near(w, train, unit)
	if (train.job.ids as Array).is_empty() and String(train.state) == "wait":
		_give_up(w, train, "No vehicle waits for it any more.")


# ---------------------------------------------------------------- tick
static func tick(w: SimWorld) -> void:
	var st := _st(w)
	for id in _rail().sorted(st.stations):
		_tick_build(w, st.stations[id])
	for id in _rail().sorted(st.trains):
		if st.trains.has(id) and String(st.trains[id].get("kind", "")) == "maglev":
			SimWorld.Network13.Maglev13.MagTrains13.step(w, st.trains[id])   # slice 9
		elif st.trains.has(id):
			_tick_train(w, st.trains[id])


static func _tick_train(w: SimWorld, train: Dictionary) -> void:
	var look: bool = (w.tick + int(train.id)) % C4.RETRY_TICKS == 0
	if look and String(train.state) in ["run", "wait"]:
		_tick_waiting(w, train)
	match String(train.state):
		"run":
			_move(w, train)
		"idle":
			if look:
				_tick_idle(w, train)
		"wait":
			if look:
				_depart(w, train)
		"held":
			if look:
				_unhold(w, train)
		"boarding":
			_tick_boarding(w, train)
		"loading", "unloading":
			_tick_platform(w, train)


## A train without a job at its station: it puts down what an ended job left aboard, takes a free home berth, and is mended.
static func _tick_idle(w: SimWorld, train: Dictionary) -> void:
	if _shut_here(w, train) != "":
		return
	if String(train.berth) == "hub":
		if int(train.home) >= 0:
			_go(w, train, "home")
		else:
			_adopt(w, train)
		return
	if not goods_of(train).is_empty():
		_put_goods(w, train, int(train.at))
	if not vehicles_of(train).is_empty():
		_alight(w, train)
	if int(train.home) < 0:
		_adopt(w, train)
	elif int(train.home) != int(train.at) and vehicles_of(train).is_empty():
		_go(w, train, "home")
	if String(train.state) == "idle" and int(train.hp) < int(train.max_hp) and int(train.home) == int(train.at) and U.bunker_has_power(w, w.entities[int(train.at)]):
		train.hp = mini(int(train.max_hp), int(train.hp) + C4.REPAIR_STEP)


## A train whose home was destroyed: this station when it has no train, else the nearest free one it can reach.
static func _adopt(w: SimWorld, train: Dictionary) -> void:
	var best := -1
	var cells := -1
	for id in _rail().sorted(_st(w).stations):
		var st: Dictionary = _st(w).stations[id]
		if int(st.home) >= 0 or st.has("build") or int(st.owner) != int(train.owner) or _rail().station_shut(w, st) != "":
			continue
		var n := 0
		if int(id) != int(train.at) or String(train.berth) == "hub":
			var route: Array = SimWorld.Network13.Trips13.find_route(w, int(train.at), int(id), String(train.kind))
			if route.is_empty():
				continue
			n = length_of(w, route)
		if best < 0 or n < cells:
			best = int(id)
			cells = n
	if best < 0:
		_say(w, train, "It has no home station: no station of yours it can reach is without a train.")
		return
	_say(w, train, "")
	_st(w).stations[best].home = int(train.id)
	train.home = best
	if best == int(train.at) and String(train.berth) == "visitor":
		if int(_st(w).stations[best].visitor) == int(train.id):
			_st(w).stations[best].visitor = -1
		train.berth = "home"


static func _shut_here(w: SimWorld, train: Dictionary) -> String:
	if String(train.berth) == "hub":
		return "" if _rail().hub_open(w, int(train.at)) else "The hub of %s is not working." % _rail().name_of(w, int(train.at))
	return _rail().station_shut(w, _st(w).stations.get(int(train.at), {}))


## Says a new reason once (the page shows it for as long as it holds).
static func _say(w: SimWorld, train: Dictionary, reason: String) -> void:
	if String(train.reason) == reason:
		return
	train.reason = reason
	if reason != "":
		w.emit("Rail13TrainHeld", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": int(train.at), "link_id": int(train.lk), "reason": reason})


static func _target(train: Dictionary) -> int:
	match String(train.leg):
		"source":
			return int(train.job.from)
		"dest":
			return int(train.job.to)
	return int(train.home)


# ---------------------------------------------------------------- setting off
static func _go(w: SimWorld, train: Dictionary, leg: String) -> void:
	train.leg = leg
	train.state = "wait"
	train.ticks = 0
	_depart(w, train)


static func _depart(w: SimWorld, train: Dictionary) -> void:
	if _target(train) == int(train.at):   # it stands there already; from the hub it draws up to the platform when a track is free
		var berth := _berth_at(w, train, int(train.at)) if String(train.berth) == "hub" else String(train.berth)
		if berth == "":
			_say(w, train, "Waiting: the tracks of %s are taken." % _rail().name_of(w, int(train.at)))
			return
		train.berth = berth
		train.book = -1
		_arrived(w, train)
		return
	if String(train.leg) == "home" and SimWorld.Network13.Attacks13.gone(w, int(train.home), int(train.owner)):   # lost: _tick_idle finds it another home
		if int(_st(w).stations.get(int(train.home), {}).get("home", -1)) == int(train.id):
			_st(w).stations[int(train.home)].home = -1
		train.home = -1
		_finish(w, train)
		return
	if String(train.leg) != "home" and SimWorld.Network13.Attacks13.gone(w, _target(train), int(train.owner)):
		_give_up(w, train, ("%s is no longer yours." if _rail().holder(w, _target(train)) != int(train.owner) else "%s has no station any more.") % _rail().name_of(w, _target(train)))
		return
	var why := _try_leave(w, train)
	if why != "" and _gives_way(w, train):
		_give_up(w, train, "It and %s waited for each other's tracks: it goes home." % _st(w).trains[_waits_for(w, train)].name)
		return
	_say(w, train, why)
	var ship := _ship(w, train)
	if not ship.is_empty():
		ship.reason = why


## One try to set off: "" when it is under way, else what it waits for.
static func _try_leave(w: SimWorld, train: Dictionary) -> String:
	var id := int(train.id)
	var to := _target(train)
	if bool(train.hold):
		return "On Hold."
	var shut := _shut_here(w, train)
	if shut != "":
		return "Waiting: %s" % shut
	var route: Array = SimWorld.Network13.Trips13.find_route(w, int(train.at), to, String(train.kind))
	if route.is_empty():
		return "Waiting: no whole rail line to %s. %s" % [_rail().name_of(w, to), _missing_words(w, train, to)]
	var taken := _taken(w, train)
	if taken >= 0:
		return "Waiting: %s has the visitors' track of %s." % [_st(w).trains.get(int(_st(w).stations[taken].visitor), {}).get("name", "a train"), _rail().name_of(w, taken)]
	for lid in route:
		var busy := _busy_link(w, train, int(lid))
		if busy != "":
			return busy
	var second := _second(w, train)
	train.erase("book_to")
	if second >= 0:
		_st(w).stations[second].visitor = id
		train.book_to = second
	var st: Dictionary = _st(w).stations[to]
	if int(st.home) != id:
		st.visitor = id
		train.book = to
	for lid in route:
		_st(w).tracks[int(lid)].lock = id
	if String(train.berth) == "visitor" and int(train.at) != second:   # the track it comes back to stays booked
		train.from_visit = int(train.at)
	train.route = route.map(func(l): return int(l))
	train.i = 0
	train.state = "run"
	_enter(w, train, int(train.at))
	return ""


## On its way to a load: the station it brings it to, when it is a visitor there; else -1. Both berths are booked at once: two trains with loads the other way round
## would each hold the one the other needs. One whose load lies at its home station holds no visitors' track while it waits, so it books its goal when it leaves.
static func _second(w: SimWorld, train: Dictionary) -> int:
	if String(train.leg) != "source" or int(train.job.from) == int(train.home):
		return -1
	var to := int(train.job.to)
	return to if _st(w).stations.has(to) and int(_st(w).stations[to].home) != int(train.id) else -1


## The first station whose visitors' track it needs before it sets off and another train has, or -1.
static func _taken(w: SimWorld, train: Dictionary) -> int:
	for bunker in [_target(train), _second(w, train)]:
		var st: Dictionary = _st(w).stations.get(bunker, {})
		if not st.is_empty() and int(st.home) != int(train.id) and not int(st.visitor) in [-1, int(train.id)]:
			return bunker
	return -1


## The train whose track this one waits for while it stands on a visitors' track itself, or -1. On Hold, at a shut station or without a whole line it waits for that.
static func _waits_for(w: SimWorld, train: Dictionary) -> int:
	if String(train.state) != "wait" or String(train.leg) == "home" or String(train.berth) != "visitor" or bool(train.hold) or _shut_here(w, train) != "" \
			or _no_way(w, train, _target(train)) != "":
		return -1
	var bunker := _taken(w, train)
	return int(_st(w).stations[bunker].visitor) if bunker >= 0 else -1


## True when this train ends a ring of trains that stand on visitors' tracks and each wait for the next one's: none of them could ever leave. The first of them
## that has a way home does it, or the first of all when none has, so that its text names the line to mend. Its load goes home with it: nothing is lost.
static func _gives_way(w: SimWorld, train: Dictionary) -> bool:
	var trains: Dictionary = _st(w).trains
	var ring: Array = []
	var id := int(train.id)
	while trains.has(id) and not ring.has(id):
		ring.append(id)
		id = _waits_for(w, trains[id])
	if id != int(train.id):
		return false
	ring.sort()
	var free: Array = ring.filter(func(i): return int(trains[i].home) >= 0 and _no_way(w, trains[i], int(trains[i].home)) == "")
	return (ring if free.is_empty() else free)[0] == id


static func _missing_words(w: SimWorld, train: Dictionary, to: int) -> String:
	var shut: String = _rail().station_shut(w, _st(w).stations.get(to, {}))
	if shut != "":
		return shut
	var out := "Lay track, reopen the links, or build a hub where links must join."
	for lid in _rail().sorted(_st(w).tracks):
		var track: Dictionary = _st(w).tracks[lid]
		var link: Dictionary = w.sys_state.network13.links.get(int(lid), {})
		var usable: bool = SimWorld.Network13.Links13.usable(w, link)
		if int(track.owner) != int(train.owner) or String(track.kind) != String(train.get("kind", "rail")) or (usable and (track.cut as Array).is_empty()) or not String(link.get("state", "")) in ["open", "blocked", "collapsed"]:
			continue
		var line: String = _rail().line_name(w, track)
		match String(link.state):   # what the player can order there now
			"blocked":
				out = "The tunnel %s is blocked: reopen it." % line
			"collapsed":
				out = "The tunnel %s has collapsed: re-bore it with a Leviathan-class borer." % line
			_:
				out = "The track %s is cut: relay it." % line if usable else "Secure both ends of the tunnel %s." % line
		break
	return out + _way_out(w, train)


## What else helps a train that waits for a way home, or "".
static func _way_out(w: SimWorld, train: Dictionary) -> String:
	if String(train.leg) != "home":
		return ""
	var ask := {"train_id": int(train.id), "issuer": int(train.owner)}
	for id in _rail().sorted(_st(w).stations):
		if order_error(w, ask.merged({"order": "home", "bunker_id": int(id)})) == "":
			return " Or give it a new home: %s." % _rail().name_of(w, int(id))
	return " Or scrap it." if order_error(w, ask.merged({"order": "scrap"})) == "" else ""


## What keeps a train out of a link: another train's lock, or a machine that fills the gallery and has this link before it.
static func _busy_link(w: SimWorld, train: Dictionary, link_id: int) -> String:
	var track: Dictionary = _st(w).tracks[link_id]
	if not int(track.lock) in [-1, int(train.id)]:
		return "Waiting: %s is on the line %s." % [_st(w).trains.get(int(track.lock), {}).get("name", "a train"), _rail().line_name(w, track)]
	var wide := wide_in(w, link_id)
	return "" if wide == "" else "Waiting: the %s fills the tunnel %s." % [wide, _rail().line_name(w, track)]


## The name of a machine that fills this link and is in it or still has to pass it, or "".
static func wide_in(w: SimWorld, link_id: int) -> String:
	var trips: Dictionary = w.sys_state.network13.trips
	for tid in _rail().sorted(trips):
		var trip: Dictionary = trips[tid]
		if not (trip.get("route", []) as Array).slice(maxi(0, int(trip.get("leg", 0)))).any(func(l): return int(l) == link_id):
			continue
		var unit: Dictionary = trip.get("unit", {})
		if unit.is_empty():
			unit = Floor11.find_unit(w.entities.get(int(trip.get("from", -1)), {}), int(trip.get("unit_id", -1)))
		if not unit.is_empty() and _rail().bays_of(unit) >= C4.WIDE_BAYS:
			return _rail().unit_name(unit)
	return ""


static func _enter(w: SimWorld, train: Dictionary, bunker: int) -> void:
	var lid := int(train.route[int(train.i)])
	var track: Dictionary = _st(w).tracks[lid]
	train.lk = lid
	train.at = -1
	train.berth = ""
	train.back = false
	train.dir = 1 if int(track.a) == bunker else -1
	train.pos = 0 if int(train.dir) > 0 else int(track.length) * 1000


# ---------------------------------------------------------------- in the tunnel
## True when a cut tile lies ahead of the train in direction `dir`; the tile it stands on does not count.
static func _cut_ahead(track: Dictionary, pos: int, dir: int) -> bool:
	if (track.cut as Array).is_empty():
		return false
	var here := pos / 1000
	return (track.cut as Array).any(func(t): return int(t) > here if dir > 0 else int(t) < here)


static func _end_pos(track: Dictionary, dir: int) -> int:
	return int(track.length) * 1000 if dir > 0 else 0


static func _move(w: SimWorld, train: Dictionary) -> void:
	var track: Dictionary = _st(w).tracks[int(train.lk)]
	var dir := int(train.dir)
	if _cut_ahead(track, int(train.pos), dir):
		_turn(w, train, "the track is cut ahead")
		return
	train.pos = clampi(int(train.pos) + dir * _speed(train), 0, int(track.length) * 1000)
	if int(train.pos) == _end_pos(track, dir):
		_node(w, train, track)


## It cannot go on: it backs to the station or hub behind it, or stands where it is when that way is shut too.
static func _turn(w: SimWorld, train: Dictionary, why: String) -> void:
	var track: Dictionary = _st(w).tracks[int(train.lk)]
	if _cut_ahead(track, int(train.pos), -int(train.dir)):
		_hold(w, train, "Stopped in the tunnel %s: %s, and behind too. Relay it." % [_rail().line_name(w, track), why])
		return
	var behind := int(track.a) if int(train.dir) > 0 else int(track.b)
	if not _node_works(w, train, behind):   # it keeps its berth ahead: another train there would wait for this very tunnel
		_hold(w, train, "Stopped in the tunnel %s: %s, and no place is free behind." % [_rail().line_name(w, track), why])
		return
	_unlock_ahead(w, train, behind)
	train.dir = -int(train.dir)
	train.back = not bool(train.back)
	train.state = "run"
	_say(w, train, "Turning back: %s." % why)


static func _node_works(w: SimWorld, train: Dictionary, bunker: int) -> bool:
	return _rail().holder(w, bunker) == int(train.owner) and (_berth_at(w, train, bunker) != "" or _rail().hub_open(w, bunker))


## The berth this train has, or can have now, at an open station: "home", "visitor" (booked with this call), or "".
static func _berth_at(w: SimWorld, train: Dictionary, bunker: int) -> String:
	var st: Dictionary = _st(w).stations.get(bunker, {})
	if st.is_empty() or _rail().station_shut(w, st) != "":
		return ""
	if int(st.home) == int(train.id):
		return "home"
	if int(st.visitor) == -1 and _rail().serves(w, bunker, w.sys_state.network13.links.get(int(train.lk), {})):
		_unbook(w, train, "book")   # the one it does not get to now
		st.visitor = int(train.id)
		train.book = bunker
	return "visitor" if int(st.visitor) == int(train.id) else ""


## It stops at `bunker`, or turns back to it: the locks of the links after this one and the berths it had booked elsewhere are free again.
static func _unlock_ahead(w: SimWorld, train: Dictionary, bunker: int) -> void:
	for lid in train.route:
		var track: Dictionary = _st(w).tracks.get(int(lid), {})
		if int(lid) != int(train.lk) and int(track.get("lock", -1)) == int(train.id):
			track.lock = -1
	if int(train.book) != bunker:
		_unbook(w, train, "book")
	if int(train.get("book_to", -1)) == bunker:   # it stops at the goal of its load
		train.book = bunker
		train.erase("book_to")
	_unbook_second(w, train)


static func _unbook_second(w: SimWorld, train: Dictionary) -> void:
	if train.has("book_to"):
		_unbook(w, train, "book_to")
		train.erase("book_to")


static func _unbook(w: SimWorld, train: Dictionary, what: String) -> void:
	var st: Dictionary = _st(w).stations.get(int(train[what]), {})
	if int(st.get("visitor", -1)) == int(train.id):
		st.visitor = -1
	train[what] = -1


static func _hold(w: SimWorld, train: Dictionary, reason: String) -> void:
	train.state = "held"
	_say(w, train, reason)
	var ship := _ship(w, train)
	if ship.is_empty():
		return
	if String(ship.state) != "held":
		ship.held13 = String(ship.state)
		ship.state = "held"
	if String(ship.reason) != reason:
		ship.reason = reason
		w.emit("Network13ShipmentHeld", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "reason": reason})


## A held train tries again: on ahead when that is free, else back.
static func _unhold(w: SimWorld, train: Dictionary) -> void:
	var track: Dictionary = _st(w).tracks[int(train.lk)]
	train.state = "run"
	if _cut_ahead(track, int(train.pos), int(train.dir)):
		_turn(w, train, "the track is cut ahead")
	elif int(train.pos) == _end_pos(track, int(train.dir)):
		_node(w, train, track)
	else:
		_say(w, train, "")
	var ship := _ship(w, train)
	if String(train.state) != "held" and ship.has("held13"):
		ship.state = String(ship.held13)
		ship.erase("held13")
		ship.reason = ""


## The front of the train reaches the end of a link.
static func _node(w: SimWorld, train: Dictionary, track: Dictionary) -> void:
	var bunker := int(track.b) if int(train.dir) > 0 else int(track.a)
	var last := int(train.i) == (train.route as Array).size() - 1
	if not bool(train.back) and not last and _rail().hub_open(w, bunker) and _next_ok(w, train):   # straight through the hub
		_leave_link(w, train, track)
		train.i = int(train.i) + 1
		_enter(w, train, bunker)
		return
	if not _node_works(w, train, bunker):
		if SimWorld.Network13.Attacks13.gone(w, bunker, int(train.owner), last):   # lost for good: back with its load
			_turn(w, train, "%s is lost" % _rail().name_of(w, bunker))
		else:
			var shut: String = _rail().station_shut(w, _st(w).stations.get(bunker, {}))
			_hold(w, train, "Waiting outside %s: %s" % [_rail().name_of(w, bunker), shut if shut != "" else "its tracks are taken."])
		return
	var berth := _berth_at(w, train, bunker)
	if bool(train.back) or not last or berth == "":
		_unlock_ahead(w, train, bunker)
	_leave_link(w, train, track, bunker)
	train.lk = -1
	train.at = bunker
	train.berth = berth if berth != "" else "hub"
	train.book = -1
	train.state = "wait"
	_depart(w, train)   # its goal: it starts there; elsewhere (backed out, or the way on has gone): it looks for another way from here


## Rail13.hub_busy: this train is in the tunnel and has to stop in, or run through, the hub of `bunker`.
static func needs_hub(w: SimWorld, train: Dictionary, bunker: int) -> bool:
	if int(train.lk) < 0:
		return false
	var tracks: Dictionary = _st(w).tracks
	var ahead: Array = [int(train.lk)] + ([] if bool(train.back) else (train.route as Array).slice(int(train.i) + 1))
	var node := int(tracks[int(train.lk)].a) if int(train.dir) > 0 else int(tracks[int(train.lk)].b)   # behind it
	for k in ahead.size():
		var track: Dictionary = tracks.get(int(ahead[k]), {})
		if track.is_empty():
			return false
		node = int(track.b) if int(track.a) == node else int(track.a)
		if node == bunker:
			return k < ahead.size() - 1 or not _rail().on_station_floor(w, bunker, w.sys_state.network13.links.get(int(ahead[k]), {}))
	return false


static func _next_ok(w: SimWorld, train: Dictionary) -> bool:
	var lid := int(train.route[int(train.i) + 1])
	var track: Dictionary = _st(w).tracks.get(lid, {})
	return not track.is_empty() and _rail().whole(track) and int(track.lock) == int(train.id) \
		and SimWorld.Network13.Links13.usable(w, w.sys_state.network13.links.get(lid, {}))


## The link is behind it: its lock, and the berth the train came from (unless it is back there), are free again.
static func _leave_link(w: SimWorld, train: Dictionary, track: Dictionary, bunker := -1) -> void:
	track.lock = -1
	if int(train.from_visit) >= 0 and int(train.from_visit) != bunker:
		_unbook(w, train, "from_visit")
	train.from_visit = -1
	if train.has("from_home") and int(train.from_home) != bunker:
		var st: Dictionary = _st(w).stations.get(int(train.from_home), {})
		if int(st.get("home", -1)) == int(train.id) and int(train.home) != int(train.from_home):
			st.home = -1
		train.erase("from_home")


# ---------------------------------------------------------------- at the platform
static func _ship(w: SimWorld, train: Dictionary) -> Dictionary:
	return w.sys_state.network13.get("shipments", {}).get(int(train.job.get("ship", -1)), {})


static func _arrived(w: SimWorld, train: Dictionary) -> void:
	train.route = []
	_say(w, train, "")
	var goods := String(train.job.get("kind", "")) == "goods"
	match String(train.leg):
		"source":
			if goods:
				_load(w, train)
			else:
				train.state = "boarding"
				train.job.limit = w.tick + C4.BOARD_LIMIT   # from now on, however long they waited for it
				for id in train.job.ids:
					var unit := Floor11.find_unit(w.entities[int(train.at)], int(id))
					if _called(train, unit):
						_bring(w, train, unit)
		"dest":
			train.state = "unloading"
			if goods:
				_unload(w, train)
			else:
				train.ticks = C4.TIE_TICKS
		_:
			_finish(w, train)


## Home again (or without one): the job is closed; whatever could not be delivered comes off here or at its next station (_tick_idle).
static func _finish(w: SimWorld, train: Dictionary) -> void:
	var ship := _ship(w, train)
	if not ship.is_empty():
		SimWorld.Network13.Freight13._close(w, ship)
	if vehicles_of(train).is_empty():
		_rail().free_bays(w, train, int(train.id))
	train.job = {}
	train.leg = ""
	train.state = "idle"


static func _load(w: SimWorld, train: Dictionary) -> void:
	var ship := _ship(w, train)
	if ship.is_empty():
		_give_up(w, train, "Its job was called off.")
		return
	var room := room_goods(train)
	for key in _rail().sorted(ship.want):
		var got: int = SimWorld.Network13.Stock13.take(w, w.entities[int(train.at)], String(key), mini(int(ship.want[key]), room))
		room -= got
		for c in train.cars:
			var n := mini(got, int(C4.car(String(c.type)).get("goods", 0)) - total(c.goods))
			if n > 0:
				c.goods[key] = int(c.goods.get(key, 0)) + n
				got -= n
	ship.goods = goods_of(train)
	if (ship.goods as Dictionary).is_empty():
		_give_up(w, train, "%s has none left to load." % _rail().name_of(w, int(train.at)))
		return
	ship.state = "loading"
	ship.reason = ""
	train.state = "loading"
	train.ticks = load_ticks(train, total(ship.goods))
	ship.ticks = int(train.ticks)


static func _unload(w: SimWorld, train: Dictionary) -> void:
	var ship := _ship(w, train)
	train.ticks = load_ticks(train, total(goods_of(train)))
	if not ship.is_empty():
		ship.goods = {}   # first, as Freight13._unload: what is on its way is no surface stock, and Storage takes in no more than that
	var put := _put_goods(w, train, int(train.at))
	if ship.is_empty():
		return
	ship.state = "unloading"
	ship.reason = ""
	ship.delivered = true
	ship.ticks = int(train.ticks)
	w.emit("Network13ShipmentDelivered", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "building_id": int(ship.to), "goods": put})


## Everything in the freight cars goes into this bunker's Storage; what does not fit goes up the lift (it stays in the side's ledger, as a carrier's does).
static func _put_goods(w: SimWorld, train: Dictionary, bunker: int) -> Dictionary:
	var goods := goods_of(train)
	for c in train.cars:
		c.goods = {}
	var put := {}
	for key in _rail().sorted(goods):
		var n: int = SimWorld.Network13.Stock13.put(w, w.entities[bunker], String(key), int(goods[key]))
		if n > 0:
			put[key] = n
	return put


static func _tick_platform(w: SimWorld, train: Dictionary) -> void:
	var why := _shut_here(w, train)
	if why == "" and not U.bunker_has_power(w, w.entities[int(train.at)]):
		why = "No power in %s." % _rail().name_of(w, int(train.at))
	var ship := _ship(w, train)
	if why != "":
		_say(w, train, why)
		if not ship.is_empty():
			ship.reason = why
		return
	if int(train.ticks) > 0:
		train.ticks = int(train.ticks) - 1
		if not ship.is_empty():
			ship.ticks = int(train.ticks)
			ship.reason = ""
		if int(train.ticks) > 0:
			_say(w, train, "")
			return
	if String(train.state) == "loading":
		if not ship.is_empty():
			ship.state = "moving"
			w.emit("Network13ShipmentLoaded", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "building_id": int(ship.from)})
		_go(w, train, "dest")
		return
	if not vehicles_of(train).is_empty():
		_alight(w, train)
		if vehicles_of(train).is_empty():
			w.emit("Rail13VehiclesArrived", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": int(train.at), "count": (train.job.get("ids", []) as Array).size()})
		return
	if not ship.is_empty():
		ship.state = "returning"
	_go(w, train, "home")


## One vehicle drives off, when the point before the car is clear and the floor has a bay for it. Its hold becomes its bay.
static func _alight(w: SimWorld, train: Dictionary) -> void:
	var bunker := int(train.at)
	var floor: Dictionary = _rail().station_floor(w, _st(w).stations.get(bunker, {}))
	if floor.is_empty():
		return
	for c in train.cars:
		var unit: Dictionary = c.vehicle
		if unit.is_empty():
			continue
		var held := int(train.get("reserve", {}).get("floor_id", -1)) == int(floor.id)
		if not held and not SimWorld.FullFloor13.fits(floor, _rail().bays_of(unit)):
			_say(w, train, "The %s waits aboard: %s has no free vehicle bay." % [_rail().unit_name(unit), _rail().floor_name(w, bunker, int(floor.id))])
			return
		if not _rail().point_clear(floor, C4.TRAIN_POINT):
			_say(w, train, "Waiting for the platform to clear.")
			return
		c.vehicle = {}
		_rail().set_down(w, train, int(train.id), bunker, floor, unit, C4.TRAIN_POINT)
		_say(w, train, "")
		train.ticks = C4.ALIGHT_GAP
		return


static func _tick_boarding(w: SimWorld, train: Dictionary) -> void:
	var why := _shut_here(w, train)
	_say(w, train, why)
	if why != "":
		train.job.limit = int(train.job.limit) + 1   # nobody can come aboard: their time does not run
		return
	var entrance: Dictionary = w.entities[int(train.at)]
	var floor: Dictionary = _rail().station_floor(w, _st(w).stations[int(train.at)])
	var coming := false
	var late := 0
	for id in (train.job.ids as Array).duplicate():
		if vehicles_of(train).any(func(u): return int(u.id) == int(id)):
			continue
		var unit := Floor11.find_unit(entrance, int(id))
		if unit.is_empty() or not _called(train, unit):
			_drop(w, train, int(id), unit)
		elif w.tick >= int(train.job.limit):
			late += 1
			_drop(w, train, int(id), unit)
			_left(w, train, 1, "The %s did not reach the platform in time." % _rail().unit_name(unit))
		elif (floor.get("vehicles", []) as Array).any(func(u): return is_same(u, unit)) and unit.has("ufp") and (unit.ufp as Vector2).distance_to(C4.TRAIN_POINT) <= C4.AT_POINT:
			_take_aboard(w, train, floor, unit)
		else:
			coming = true
			if (w.tick + int(train.id)) % C4.RETRY_TICKS == 0:
				_bring(w, train, unit)
	if coming:
		return
	if vehicles_of(train).is_empty():
		_give_up(w, train, "No vehicle came aboard.", late == 0)
		return
	train.ticks = C4.TIE_TICKS
	train.state = "loading"


static func _take_aboard(w: SimWorld, train: Dictionary, floor: Dictionary, unit: Dictionary) -> void:
	for c in train.cars:
		if int(C4.car(String(c.type)).get("vehicles", 0)) > 0 and (c.vehicle as Dictionary).is_empty():
			_rail().lift_off(floor, unit)
			c.vehicle = unit
			U._track(w, w.entities[int(train.at)])
			return


## A vehicle that does not come: off the list, and its bay at the far end is free again.
static func _drop(w: SimWorld, train: Dictionary, id: int, unit: Dictionary) -> void:
	train.job.ids.erase(id)
	if not unit.is_empty() and _called(train, unit):
		_release(w, w.entities.get(int(train.job.from), {}), unit)
	var hold: Dictionary = train.get("reserve", {})
	if hold.is_empty():
		return
	var need := 0
	for v in vehicles_of(train):
		need += _rail().bays_of(v)
	for other in train.job.ids:
		var o := Floor11.find_unit(w.entities.get(int(train.job.from), {}), int(other))   # {} for one aboard: counted above
		need += _rail().bays_of(o) if not o.is_empty() else 0
	_rail().hold_bays(w, train, int(train.id), int(hold.entrance), int(hold.floor_id), need)


## How many vehicles waited for it.
static func _call_off_boarding(w: SimWorld, train: Dictionary) -> int:
	var n := 0
	for id in train.job.get("ids", []):
		var entrance: Dictionary = w.entities.get(int(train.job.from), {})
		var unit := Floor11.find_unit(entrance, int(id))
		if not unit.is_empty() and _called(train, unit):
			_release(w, entrance, unit)
			n += 1
	return n


## No train takes this vehicle now: its drive to the platform ends in a bay, so that it blocks nobody there.
static func _release(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> void:
	unit.erase(BOARD_KEY)
	if not (unit.get("uorder", {}) as Dictionary).has(BOARD_KEY):
		return
	unit.erase("uorder")
	if not entrance.is_empty():
		Floor11._dequeue(entrance, int(unit.id))
		_park(w, entrance, unit)


## Tells the player that `count` vehicles do not go by this train, or that it goes home empty (0), and why.
static func _left(w: SimWorld, train: Dictionary, count: int, reason: String) -> void:
	w.emit("Rail13VehiclesLeft", {"owners": [int(train.owner)], "train_id": int(train.id), "name": String(train.name), "building_id": int(train.job.from),
		"to": int(train.job.to), "count": count, "reason": reason})


## The job ends early: goods and vehicles stay aboard and come off at home. Nothing is lost.
static func _give_up(w: SimWorld, train: Dictionary, reason: String, tell := true) -> void:
	var ship := _ship(w, train)
	if not ship.is_empty():
		w.emit("Network13ShipmentFailed", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "reason": reason, "goods_lost": {}})
		SimWorld.Network13.Freight13._close(w, ship)
	var waited := _call_off_boarding(w, train)
	if tell and String(train.job.get("kind", "")) == "vehicles":
		_left(w, train, waited, reason)
	_rail().free_bays(w, train, int(train.id))
	_unbook_second(w, train)
	train.job = {}
	_go(w, train, "home")


# ---------------------------------------------------------------- attacks and losses (entry points for DEF-02)
## `amount` of damage; each armoured car keeps a part of it off. True when the train was destroyed.
static func damage(w: SimWorld, train_id: int, amount: int, by := -1) -> bool:
	var train: Dictionary = _st(w).trains.get(train_id, {}) if w.sys_state.has("rail13") else {}
	if train.is_empty() or amount <= 0:
		return false
	var armour: int = mini(60, C4.ARMOUR_CUT * train.cars.filter(func(c): return String(c.type) == "armour").size())
	if String(train.get("kind", "")) == "maglev":
		armour = SimWorld.Network13.Maglev13.MagTrains13.armour(train)   # slice 9
	train.hp = int(train.hp) - maxi(1, amount * (100 - armour) / 100)
	if int(train.hp) > 0:
		return false
	destroy(w, train_id, by, "It was destroyed.")
	return true


## Raiders of side `raider` empty the freight cars of a train that stands still, up to LOOT_CAP a good. Human B gains it, the Machine destroys it (decision 16).
static func loot(w: SimWorld, train_id: int, raider: int) -> Dictionary:
	var train: Dictionary = _st(w).trains.get(train_id, {}) if w.sys_state.has("rail13") else {}
	var out := {}
	if train.is_empty() or String(train.state) == "run" or not w.factions.has(raider):
		return out
	for c in train.cars:
		for key in _rail().sorted(c.goods):
			var n := mini(int(c.goods[key]), C4.LOOT_CAP - int(out.get(key, 0)))
			if n <= 0:
				continue
			c.goods[key] = int(c.goods[key]) - n
			if int(c.goods[key]) == 0:
				c.goods.erase(key)
			out[key] = int(out.get(key, 0)) + n
	if out.is_empty():
		return out
	for key in out:
		SimWorld.Network13.Stock13._lose(w, int(train.owner), String(key), int(out[key]), int(train.at), "looted")
	if String(w.factions[raider].faction_def) == "human_b":
		w.credit(raider, out, "rail13_loot")
	var ship := _ship(w, train)
	if not ship.is_empty():
		ship.goods = goods_of(train)
	w.emit("Rail13TrainLooted", {"owners": [int(train.owner)], "train_id": train_id, "goods": out, "by": raider}.merged(place_of(train)))
	return out


## Where a train is, for the reports: the link it is in, else the bunker it stands at (the other one is -1).
static func place_of(train: Dictionary) -> Dictionary:
	return {"link_id": int(train.lk), "building_id": int(train.at) if int(train.lk) < 0 else -1}


## The train and all in it are gone, once: goods leave the ledger, vehicles die as units, locks, berths and bays are free.
static func destroy(w: SimWorld, train_id: int, by: int, reason: String, entrance := {}) -> void:
	var train: Dictionary = _st(w).trains[train_id]
	var pos: Vector2 = entrance.pos if entrance.has("pos") else Vector2(cell_of(w, train)) + Vector2(0.5, 0.5)
	var goods := goods_of(train)
	var units := vehicles_of(train)
	var place := place_of(train)
	var ship := _ship(w, train)
	var waited := _call_off_boarding(w, train)
	if waited > 0:
		_left(w, train, waited, reason)
	_forget(w, train)
	var lost := {}
	for key in _rail().sorted(goods):
		lost[key] = SimWorld.Network13.Stock13._lose(w, int(train.owner), String(key), int(goods[key]), int(train.at), "destroyed")
	if not ship.is_empty():
		w.emit("Network13ShipmentFailed", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "reason": reason, "goods_lost": lost})
		SimWorld.Network13.Freight13._close(w, ship)
	units = SimWorld.Network13.Maglev13.MagHeavy13.with_riders(units)   # soldiers inside a vehicle are counted as lost too
	lose_units(w, units, pos, by, "rail13_train_lost")
	w.emit("Rail13TrainLost", {"owners": [int(train.owner)], "train_id": train_id, "name": String(train.name), "count": units.size(), "goods_lost": lost, "reason": reason, "by": by}.merged(place))


## Vehicles that die inside a train or lift: put on the map where it was and destroyed there, as Understrike11 does with a bunker's.
static func lose_units(w: SimWorld, units: Array, pos: Vector2, by: int, cause: String) -> void:
	for unit in units:
		unit.pos = pos
		w.entities[int(unit.id)] = unit
		w.destroy(int(unit.id), cause, by)
	if not units.is_empty():
		Transport._invalidate(w)


## The record goes, with every lock, berth, booking and bay it holds.
static func _forget(w: SimWorld, train: Dictionary) -> void:
	var st := _st(w)
	for id in st.tracks:
		if int(st.tracks[id].lock) == int(train.id):
			st.tracks[id].lock = -1
	for id in st.stations:
		for part in ["home", "visitor"]:
			if int(st.stations[id][part]) == int(train.id):
				st.stations[id][part] = -1
	_rail().free_bays(w, train, int(train.id))
	st.trains.erase(int(train.id))
	if String(train.get("kind", "")) == "maglev":
		SimWorld.Network13.Maglev13.forget_train(w, train)   # slice 9: its berths


## A bunker is destroyed: trains standing in it go with it; those that call it home look for another.
static func on_bunker_lost(w: SimWorld, entrance: Dictionary, killer: int) -> void:   # the entrance is off the map already
	var bunker := int(entrance.id)
	var st := _st(w)
	for id in _rail().sorted(st.trains):
		var train: Dictionary = st.trains[id]
		if int(train.at) == bunker:
			destroy(w, int(id), killer, "It was destroyed with %s." % _rail().name_of(w, bunker), entrance)
			continue
		if int(train.home) == bunker:
			train.home = -1
		if int(train.get("reserve", {}).get("entrance", -1)) == bunker:
			train.erase("reserve")   # the floor goes too
		for part in ["book", "from_visit"]:
			if int(train[part]) == bunker:
				train[part] = -1
		if int(train.get("book_to", -1)) == bunker:
			train.erase("book_to")


# ---------------------------------------------------------------- read side (pure)
## The surface cell above the train.
static func cell_of(w: SimWorld, train: Dictionary) -> Vector2i:
	if int(train.lk) >= 0:
		var route: Array = w.sys_state.network13.links.get(int(train.lk), {}).get("route", [])
		if not route.is_empty():
			return Vector2i(route[clampi(int(train.pos) / 1000, 0, route.size() - 1)])
	return Vector2i(w.entities.get(int(train.at), {}).get("cell", Vector2i.ZERO))


## For the drawing: {link_id, pos (tiles from the link's end a), dir (the way it moves), back (true: it backs, the engine's nose points the other way)} or {bunker, berth}.
static func pose(_w: SimWorld, train: Dictionary) -> Dictionary:
	var more: Dictionary = SimWorld.Network13.Maglev13.MagTrains13.pose(train) if String(train.get("kind", "")) == "maglev" else {}   # slice 9
	if int(train.lk) >= 0:
		return {"link_id": int(train.lk), "pos": float(train.pos) / 1000.0, "dir": int(train.dir), "back": bool(train.back)}.merged(more)
	return {"bunker": int(train.at), "berth": String(train.berth)}.merged(more)


static func row(w: SimWorld, train: Dictionary) -> Dictionary:
	var orders := {}
	for o in ["hold", "go", "recall", "scrap"]:
		orders[o] = order_error(w, {"train_id": int(train.id), "issuer": int(train.owner), "order": o})
	var to := _target(train) if String(train.leg) != "" else -1
	return {"id": int(train.id), "name": String(train.name), "cars": train.cars.map(func(c): return String(c.type)), "state": String(train.state), "leg": String(train.leg),
		"at_name": _rail().name_of(w, int(train.at)) if int(train.at) >= 0 else "", "home_name": _rail().name_of(w, int(train.home)) if int(train.home) >= 0 else "",
		"to_name": _rail().name_of(w, to) if to >= 0 else "", "goods": goods_of(train), "vehicles": vehicles_of(train).map(func(u): return _rail().unit_name(u)),
		"hp": int(train.hp), "max_hp": int(train.max_hp), "hold": bool(train.hold), "reason": String(train.reason), "pose": pose(w, train), "ticks": int(train.ticks), "order_errors": orders}
