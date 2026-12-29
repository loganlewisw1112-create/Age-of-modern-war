extends RefCounted
## G13 slice 9 LOG-05c, trains of kind "maglev" (job S2). The records live in rail13.trains with trains13's fields; kind "maglev", cars from Maglev13.new_car (the nose first), and
##   mag {berth (the track it stands on or runs to), v (milli-tiles a tick), block [[bunker, throat]] it holds now, reserve {bunker: berth} booked and not under it,
##        prio (index into MagPlan13.RANKS), phase "" | "out" | "in" (rolling between its berth and the throat's end), way (milli-tiles between it and the berth), since, dark [tick, tick], pw [{}, {}],
##        to?, was? (it changes tracks inside the terminal, and what it did before), aside? (it runs to this terminal only to make room: _clear_out), make? (ticks: cars being changed), dir?, plan?, stops?, stop? (what is loaded or unloaded, and where it must stand)}
##   job {} | {kind "load", from, to, goods {key: n}, ids [vehicles], squad [soldiers], limit, ship?, known, people?, until? (residents of an evacuation: squads13)}
## Safety: a docked train sets off only when every link of its way, the by-pass of every terminal it runs through and its berth at the end are free, and takes them in one go. So a train
## under way never waits for one that stands. One that stands and has nothing to do here makes room: to the other track or the by-pass (_make_room). Trains at home are at most two a
## terminal and there are three tracks, so the way home is never shut for good; one whose goal stays full takes its load home (_full_for_good).
## A terminal has two throats (T.throats {W, E: {train, s1, s2, t}}); one train at a time uses each, and its switches are thrown for it first.
## Who brings units to the bays: this file, straight from the floors, until the hall says T.hall = true. Then a unit boards from an actor with `at_bay` = the bay ("A1:0") and one that gets off
## becomes such an actor. A bay with `open` false or a `hold` text is not served.
## C9: every number but the few below. Events: Mag13TrainMade, Mag13Left, Mag13Arrived, Mag13Held {reason}, Mag13Rerouted, Mag13BayDone.

const NO_CARS := "No free train has the cars for that: buy them, or make up a train that has them."
const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const ALL_CARS := {"mag_supply": C9.CARS_MAX, "mag_fuel": C9.CARS_MAX, "mag_vehicle": C9.CARS_MAX, "mag_troop": C9.CARS_MAX, "mag_bulk": C9.CARS_MAX, "mag_wyvern": 1, "mag_basilisk": 1, "mag_furies": C9.CARS_MAX, "mag_air_ammo": C9.CARS_MAX}   # what a player may buy for one train
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")

const NOT_BUILT := "Not built yet."
const NOT_VALID := "This order is not valid."
const NOSE := "mag_nose"
const LOOK := 10                # ticks between two looks at the queue (PROVISIONAL, half of rail's RETRY_TICKS)
const THROAT := 2520            # milli-tiles between the throat's end and a berth: what a train needs from standing to C9.SPEED.end, and back (test_mag_trains13)
const SLOW := {"end": 240, "top": 240, "gain": 12}   # C9.SPEED in a throat
const MAKE_TICKS := 40          # a car taken off or put on at the platform (PROVISIONAL: twice BAY_OPEN)
const SHIFT_TICKS := 20         # a train draws up to its next stop at the platform (PROVISIONAL: BAY_OPEN)
const FULL_TICKS := 600         # it waited this long for a terminal where nothing moves: it goes home (PROVISIONAL: half of BOARD_LIMIT)
const NAME_MAX := 24
const LOAD_PARTS := ["crafts", "goods", "squads", "vehicles"]
const GOODS_CARS := {"fuel": ["mag_fuel"], "water": ["mag_fuel"], "ore": ["mag_bulk", "mag_supply"], "salvage": ["mag_bulk", "mag_supply"], "rare_metals": ["mag_bulk", "mag_supply"],
	"ammo": ["mag_supply", "mag_air_ammo"]}   # any other good: pallets in a supply car
const LIFE_GOODS := ["food", "medicine", "water"]


static func _mag() -> GDScript:
	return SimWorld.Network13.Maglev13


static func _rail() -> GDScript:
	return SimWorld.Network13.Rail13


static func _tr() -> GDScript:
	return SimWorld.Network13.Rail13.Trains13


static func _sq() -> GDScript:
	return SimWorld.Network13.Maglev13.Squads13


static func _mod() -> GDScript:                                    # LOG-05e: aircraft
	return SimWorld.Network13.Maglev13.MagModules13


static func _name(w: SimWorld, bunker: int) -> String:
	return _rail().name_of(w, bunker)


## Ids of the maglev trains, in order.
static func ids(w: SimWorld) -> Array:
	var trains: Dictionary = w.sys_state.rail13.trains
	return _rail().sorted(trains).filter(func(id): return _mag().is_maglev(trains[id]))


static func types(train: Dictionary) -> Array:   # its cars without the nose
	return train.cars.slice(1).map(func(c): return String(c.type))


static func _is_air(cars: Array) -> bool:
	return MagPlan13.has_use(cars, "air")


static func _empty(train: Dictionary) -> bool:
	return units_of(train).is_empty() and _tr().goods_of(train).is_empty() and _sq().residents(train) == 0 and _mod().aboard(train).is_empty()


## It stands in a berth: nothing of it moves.
static func _docked(train: Dictionary) -> bool:
	return int(train.lk) < 0 and String(train.mag.get("phase", "")) == ""


## Free for a new job: idle, or its work is done and it waits for a way home; empty, not on Hold.
static func _free(train: Dictionary) -> bool:
	return _to_change(train) and not bool(train.hold) and int(train.home) >= 0 and (train.job as Dictionary).is_empty() and _empty(train)


static func _to_change(train: Dictionary) -> bool:
	return _docked(train) and _tr()._free_to_change(train)


## The terminal is lost to this side: another holds the bunker, or it is gone.
static func _gone(w: SimWorld, bunker: int, owner: int) -> bool:
	return _rail().holder(w, bunker) != owner or _mag().terminal(w, bunker).is_empty()


static func _whole(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_finite(v) and absf(v) < 1e9 and float(int(v)) == v)


static func _text(v: Variant) -> bool:                             # load.goods = {} makes a StringName of the key
	return typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]


# ---------------------------------------------------------------- the ways
## Trips13.find_route for this kind of track, kept until a link, a track or a terminal changes (a waiting train asks again and again).
static func route(w: SimWorld, from: int, to: int, ways: Array = []) -> Array:   # ways: _ways_now of this very moment, for who asks often
	var memo: Dictionary = w.cache.get("mag13_routes", {})
	var sig := _ways_of_pass(w) if ways.is_empty() else ways
	if memo.get("sig", []) != sig:
		memo = {"sig": sig, "ways": {}}
		w.cache["mag13_routes"] = memo
	var key := Vector2i(from, to)
	if not memo.ways.has(key):
		memo.ways[key] = SimWorld.Network13.Trips13.find_route(w, from, to, "maglev").map(func(l): return int(l))
	return memo.ways[key].duplicate()


## Between these two the lines that run are read once and not for every question: for a pass that lays, cuts and shuts nothing (slice 9 NET-06). The queue of tick(), Supply13's loads.
static func hold_ways(w: SimWorld) -> void:
	w.cache["mag13_pass"] = []


static func let_ways(w: SimWorld) -> void:
	w.cache.erase("mag13_pass")


static func _ways_of_pass(w: SimWorld) -> Array:
	if not w.cache.has("mag13_pass"):
		return _ways_now(w)
	if (w.cache.mag13_pass as Array).is_empty():
		w.cache.mag13_pass = _ways_now(w)
	return w.cache.mag13_pass


static func _ways_now(w: SimWorld) -> Array:
	var out: Array = []
	var tracks: Dictionary = w.sys_state.rail13.tracks
	for lid in _rail().sorted(tracks):
		if _mag().is_maglev(tracks[lid]) and _rail().whole(tracks[lid]) and _mag().MagAttacks13.line_error(w, tracks[lid]) == "" and SimWorld.Network13.Links13.usable(w, w.sys_state.network13.links.get(lid, {})):
			out.append(int(lid))
	out.append(-1)
	for id in _rail().sorted(_mag().state(w).terminals):
		if _mag().open(w, int(id)):
			out.append(int(id))
	return out


## The bunkers a way touches after its start, in order: the last one is its goal.
static func _nodes(w: SimWorld, from: int, way: Array) -> Array:
	var out: Array = []
	for lid in way:
		var track: Dictionary = w.sys_state.rail13.tracks[int(lid)]
		from = int(track.b) if int(track.a) == from else int(track.a)
		out.append(from)
	return out


## Ticks for the way alone, throat to throat.
static func way_ticks(w: SimWorld, way: Array) -> int:
	if not w.cache.has("mag13_ticks"):
		w.cache["mag13_ticks"] = {}
	var known: Dictionary = w.cache["mag13_ticks"]   # a sum that never changes
	var n := 0
	for lid in way:
		var length := int(w.sys_state.network13.links[int(lid)].length)
		if not known.has(length):
			known[length] = MagPlan13.trip_ticks(length * 1000, C9.SPEED)
		n += int(known[length]) + 2
	return n


## Why no train gets from one terminal to another now; "" when one does.
static func way_error(w: SimWorld, from: int, to: int) -> String:
	if from == to or not route(w, from, to).is_empty():
		return ""
	var why: String = _mag().MagAttacks13.fault_between(w, from, to)   # what is wrong on the way the laid tracks would give
	return "No maglev link leads to %s." % _name(w, to) if why == "" else "%s: %s." % [_name(w, to), why]


# ---------------------------------------------------------------- what fits into which car
static func _car_for(key: String) -> Array:
	return GOODS_CARS.get(key, ["mag_supply"])


## Shares a load out over these cars. load {goods {key: n}, sizes [[id, [length, width, height]]], squad [ids], people? n}. {cars [{goods, ids, squad, people?}] beside `cars`, goods, ids, squad, people: what found no room}.
static func assign(cars: Array, load: Dictionary) -> Dictionary:
	var out := {"cars": cars.map(func(_c): return {"goods": {}, "ids": [], "squad": []}), "goods": {}, "ids": [], "squad": []}
	var keys: Array = load.goods.keys()
	keys.sort()
	for key in keys:
		var left := int(load.goods[key])
		for type in _car_for(String(key)):
			for i in cars.size():
				var has: Dictionary = out.cars[i].goods
				if String(cars[i]) != type or (type == "mag_fuel" and not has.is_empty()):   # one liquid a tank
					continue
				var n := mini(left, int(C9.CARS[type].goods) - _tr().total(has))
				if n > 0:
					has[key] = n
					left -= n
		if left > 0:
			out.goods[key] = left
	var sizes: Array = load.sizes
	var squad: Array = load.squad
	var people := int(load.get("people", 0))
	var air: Array = load.get("air", [])                              # [[aircraft id, car type]]
	for i in cars.size():
		if not air.is_empty() and C9.CARS.get(String(cars[i]), {}).has("crafts"):
			var fit := air.filter(func(a): return String(a[1]) == String(cars[i])).slice(0, int(C9.CARS[cars[i]].crafts))
			out.cars[i].crafts = fit.map(func(a): return int(a[0]))
			air = air.filter(func(a): return not fit.has(a))
		elif String(cars[i]) == "mag_vehicle":
			var n := MagPlan13.carrier_takes(sizes.map(func(s): return s[1]), C9.CARRIER)
			out.cars[i].ids = sizes.slice(0, n).map(func(s): return int(s[0]))
			sizes = sizes.slice(n)
		elif String(cars[i]) == "mag_troop":
			out.cars[i].squad = squad.slice(0, int(C9.CARS.mag_troop.soldiers))
			squad = squad.slice(int(C9.CARS.mag_troop.soldiers))
			if people > 0 and out.cars[i].squad.is_empty():           # soldiers or residents, not both in one car
				out.cars[i].people = mini(people, int(C9.CARS.mag_troop.residents))
				people -= int(out.cars[i].people)
	if not air.is_empty():
		out.crafts = air.map(func(a): return int(a[0]))
	out.people = people
	out.ids = sizes.map(func(s): return int(s[0]))
	out.squad = squad.duplicate()
	return out


## Everybody finds a place, and some of every good does. "all": every unit of the goods too.
static func _fits(cars: Array, load: Dictionary) -> Dictionary:
	var got := assign(cars, load)
	var some: bool = int(got.people) == 0 or int(got.people) < int(load.get("people", 0))
	return {"ok": some and not got.has("crafts") and got.ids.is_empty() and got.squad.is_empty() and got.goods.keys().all(func(k): return int(got.goods[k]) < int(load.goods[k])), "all": got.goods.is_empty() and int(got.people) == 0}


static func _count(cars: Array) -> Dictionary:
	var out := {}
	for t in cars:
		out[t] = int(out.get(t, 0)) + 1
	return out


## The cars for this load out of those there are {type: n}, [] when they do not do.
static func _cars_from(load: Dictionary, have: Dictionary) -> Array:
	var want := {}
	var room := {}
	for key in _rail().sorted(load.goods):
		var fit := _car_for(String(key)).filter(func(t): return int(have.get(t, 0)) > 0)
		if fit.is_empty():
			return []
		want[fit[0]] = int(want.get(fit[0], 0)) + int(load.goods[key])
		room[fit[0]] = int(C9.CARS[fit[0]].goods)
	if not load.sizes.is_empty():
		want.mag_vehicle = load.sizes.size()
		room.mag_vehicle = 1 if load.sizes.any(func(s): return int(s[1][0]) > int(C9.CARRIER.tray)) else 2
	if not load.squad.is_empty():
		want.mag_troop = load.squad.size()
		room.mag_troop = int(C9.CARS.mag_troop.soldiers)
	elif int(load.get("people", 0)) > 0:
		want.mag_troop = int(load.people)
		room.mag_troop = int(C9.CARS.mag_troop.residents)
	for a in load.get("air", []):
		want[a[1]] = int(want.get(a[1], 0)) + 1
		room[a[1]] = int(C9.CARS[a[1]].crafts)
	var cars: Array = []
	for t in MagPlan13.cars_for(want, room, C9.CARS_MAX).cars:
		if cars.count(t) < int(have.get(t, 0)):
			cars.append(t)
	return cars if not cars.is_empty() and bool(_fits(cars, load).ok) else []


# ---------------------------------------------------------------- orders
## maglev13_train / _layout / _send / _order: shape, rule, side, stage and (train, send) the terminal are checked already. `bunker`: the one the order speaks for.
static func command_error(w: SimWorld, cmd: Dictionary, bunker: int) -> String:
	match String(cmd.type):
		"maglev13_train":
			return make_error(w, bunker, cmd.cars)
		"maglev13_layout":
			return _layout_error(w, cmd)
		"maglev13_send":
			return String(_sent(w, cmd, bunker).error)
	return order_error(w, _as_rail(cmd))


static func command(w: SimWorld, cmd: Dictionary, bunker: int) -> void:
	match String(cmd.type):
		"maglev13_train":
			_make(w, bunker, cmd.cars)
		"maglev13_layout":
			_set_layout(w, cmd)
		"maglev13_send":
			_begin(w, _sent(w, cmd, bunker))
		"maglev13_order":
			order(w, _as_rail(cmd))


static func _as_rail(cmd: Dictionary) -> Dictionary:   # maglev13_order in the words of rail13_order
	return {"issuer": int(cmd.issuer), "train_id": cmd.train_id, "order": cmd.act, "bunker_id": cmd.get("to", -1)}


static func _cars_error(cars: Array) -> String:
	match MagPlan13.make_error(cars, C9.CARS_MAX):
		"count":
			return "A train needs one to six cars."
		"type":
			return "Choose maglev cars for the train."
		"air":
			return "A train takes one aircraft car: only one bay has the crane."
	return ""


## Trains that call this terminal home, those being made up too: [their cars].
static func _homes(w: SimWorld, bunker: int) -> Array:
	var trains: Dictionary = w.sys_state.rail13.trains
	var out: Array = []
	for id in ids(w):
		if int(trains[id].home) == bunker:
			out.append(types(trains[id]))
	for job in _mag().terminal(w, bunker).get("jobs", []):
		if String(job.what) == "train":
			out.append(job.cars)
	return out


## Why a train with these cars finds no home at this terminal, "" = it does. `but`: one that lives there already and is changed.
static func _home_error(w: SimWorld, bunker: int, cars: Array, more := 1) -> String:
	var homes := _homes(w, bunker)
	if homes.size() + more > C9.TRAINS_HOME:
		return "This terminal already keeps two trains."
	if _is_air(cars) and homes.filter(func(h): return _is_air(h)).size() > 0:
		return "This terminal already keeps a train with an aircraft car: only track A1 has the crane."
	return ""


static func make_error(w: SimWorld, bunker: int, cars: Array) -> String:
	var err := _cars_error(cars)
	if err != "":
		return err
	if _is_air(cars) and not w.sys_state.has("air_wing13"):
		return "The air wing is not on in this match."
	var T: Dictionary = _mag().terminal(w, bunker)
	for why in [_mag().shut(w, T), _home_error(w, bunker, cars), _mag().power_error(w, T)]:
		if why != "":
			return why
	return SimWorld.Network13.Stock13.can_spend_at(w, w.entities[bunker], _price([NOSE] + _missing(T.pool, cars)))


static func _price(cars: Array) -> Dictionary:
	return _tr()._cost(cars)


## Which of these cars are not among those that stand in the terminal {type: n}.
static func _missing(pool: Dictionary, cars: Array) -> Array:
	var left := pool.duplicate()
	var out: Array = []
	for t in cars:
		if int(left.get(t, 0)) > 0:
			left[t] = int(left[t]) - 1
		else:
			out.append(String(t))
	return out


static func _pool(T: Dictionary, type: String, n: int) -> void:
	T.pool[type] = int(T.pool.get(type, 0)) + n
	if int(T.pool[type]) == 0:
		T.pool.erase(type)


static func _make(w: SimWorld, bunker: int, cars: Array) -> void:
	var T: Dictionary = _mag().terminal(w, bunker)
	var buy := _missing(T.pool, cars)
	if not SimWorld.Network13.Stock13.spend_at(w, w.entities[bunker], _price([NOSE] + buy), "maglev13_train"):
		return
	var ticks := (cars.size() - buy.size()) * MAKE_TICKS
	for t in [NOSE] + buy:
		ticks += int(C9.CARS[t].ticks)
	for t in cars:
		if buy.has(t):
			buy.erase(t)
		else:
			_pool(T, String(t), -1)
	if SimWorld.Construction.instant(w):
		ticks = 1
	T.jobs.append({"what": "train", "cars": cars.map(func(t): return String(t)), "left": ticks, "total": ticks, "pause": ""})


static func _tick_makes(w: SimWorld) -> void:
	for id in _rail().sorted(_mag().state(w).terminals):
		var T: Dictionary = _mag().state(w).terminals[id]
		for job in T.jobs:
			if String(job.what) != "train":
				continue
			var why: String = _mag().shut(w, T)
			if why == "":
				why = _mag().power_error(w, T)
			if why == "" and int(job.left) > 1:
				job.left = int(job.left) - 1
			elif why == "" and (MagPlan13.berth(job.cars, false, T.berths) != "" or w.tick % LOOK == 0 and _make_room(w, int(id), job.cars)):
				T.jobs.erase(job)
				add(w, int(id), job.cars)
				break
			elif why == "":
				why = "Waiting for a free track in %s." % _name(w, int(id))
			job.pause = why
			break                                                  # one at a time


## A finished train at its home (tests and the practice builder call it too). Its id, -1 when no track is free.
static func add(w: SimWorld, bunker: int, cars: Array) -> int:
	var T: Dictionary = _mag().terminal(w, bunker)
	var berth := MagPlan13.berth(cars, false, T.berths)
	if berth == "":
		return -1
	var rail: Dictionary = w.sys_state.rail13
	rail.named = int(rail.named) + 1
	var id := w._new_id()
	var made: Array = [NOSE] + MagPlan13.make_up(cars, berth)
	var hp := _hull(made)
	rail.trains[id] = {"id": id, "owner": int(T.owner), "name": "Maglev %d" % int(rail.named), "kind": "maglev", "cars": made.map(func(t): return _mag().new_car(String(t))), "hp": hp, "max_hp": hp,
		"home": bunker, "at": bunker, "berth": berth, "state": "idle", "leg": "", "route": [], "i": 0, "lk": -1, "pos": 0, "dir": 1, "back": false, "from_visit": -1, "book": -1, "job": {},
		"ticks": 0, "hold": false, "reason": "", "mag": {"berth": berth, "v": 0, "block": [], "reserve": {}, "prio": MagPlan13.RANKS.size() - 1, "phase": "", "way": 0, "since": w.tick,
			"dark": [0, 0], "pw": [{}, {}]}}
	T.berths[berth] = id
	w.emit("Mag13TrainMade", {"owners": [int(T.owner)], "train_id": id, "building_id": bunker})
	return id


static func _hull(cars: Array) -> int:
	var hp := 0
	for t in cars:
		hp += int(C9.CARS[t].hp)
	return hp


# ---------------------------------------------------------------- saved layouts
static func _layouts(w: SimWorld, fid: int) -> Array:
	return _mag().state(w).layouts.get(fid, [])


static func _layout_error(w: SimWorld, cmd: Dictionary) -> String:
	var name := String(cmd.name).strip_edges()
	var known := _layouts(w, int(cmd.issuer)).any(func(l): return String(l.name) == name)
	if bool(cmd.get("drop", false)):
		return "" if known else "You have no layout of that name."
	if name == "" or name.length() > NAME_MAX:
		return "Give the layout a name of up to %d letters." % NAME_MAX
	if not cmd.has("cars"):
		return NOT_VALID
	var err := _cars_error(cmd.cars)
	if err != "":
		return err
	return "You can keep six train layouts." if not known and _layouts(w, int(cmd.issuer)).size() >= C9.LAYOUTS_MAX else ""


static func _set_layout(w: SimWorld, cmd: Dictionary) -> void:
	var name := String(cmd.name).strip_edges()
	var fid := int(cmd.issuer)
	var list := _layouts(w, fid)
	var at := -1
	for i in list.size():
		if String(list[i].name) == name:
			at = i
	if bool(cmd.get("drop", false)):
		list.remove_at(at)
		if list.is_empty():
			_mag().state(w).layouts.erase(fid)
		return
	var row := {"name": name, "cars": cmd.cars.map(func(t): return String(t))}
	if at >= 0:
		list[at] = row
	else:
		_mag().state(w).layouts[fid] = list + [row]


# ---------------------------------------------------------------- sending a load
## maglev13_send in the words of plan(): {error} or what _begin needs.
static func _sent(w: SimWorld, cmd: Dictionary, bunker: int) -> Dictionary:
	if not _whole(cmd.to):
		return {"error": NOT_VALID}
	return plan(w, int(cmd.issuer), bunker, int(cmd.to), cmd.load, {"cars": cmd.cars} if cmd.has("cars") else {})


## Entry point (LOG-05g): "" when a train took this load {goods {key: n}, vehicles [ids], squads [soldier ids]}, else why none does.
## opts: cars [types] (the player's choice: missing ones are bought), order (id of a standing order), prio (index into MagPlan13.RANKS), people (residents of an evacuation, as many as find a seat).
static func start(w: SimWorld, fid: int, from: int, to: int, load: Dictionary, opts := {}) -> String:
	var p := plan(w, fid, from, to, load, opts)
	if String(p.error) == "":
		_begin(w, p)
	return String(p.error)


## {error NO_CARS, want [types]}: the cars that would take it, for an order that names them (the page's Buy Cars and Send).
## What would happen: {error} or {error "", train (id), cars (types it is changed to, [] = as it is), buy [types], load, from, to, ticks (the way alone), opts}. Changes nothing.
static func plan(w: SimWorld, fid: int, from: int, to: int, load: Dictionary, opts := {}) -> Dictionary:
	var L := _read(load)
	if L.is_empty():
		return {"error": NOT_VALID}
	L.people = int(opts.get("people", 0))
	if L.goods.is_empty() and L.vehicles.is_empty() and L.squads.is_empty() and L.crafts.is_empty() and L.people == 0:
		return {"error": "Choose something to send."}
	if to == from or not w.sys_state.network13.bunkers.has(to) or _rail().holder(w, to) != fid:
		return {"error": "Choose another bunker of yours as the destination."}
	for why in [_mag().shut(w, _mag().terminal(w, from)), "" if not _mag().terminal(w, to).is_empty() else "No maglev link leads to %s." % _name(w, to)]:
		if why != "":
			return {"error": why}
	for why in [_mag().shut(w, _mag().terminal(w, to)), way_error(w, from, to), _load_error(w, fid, from, to, L)]:
		if why != "":
			return {"error": why}
	var out := {"error": "", "train": -1, "cars": [], "buy": [], "load": L, "from": from, "to": to, "ticks": 0, "opts": opts}
	out.merge(_with_cars(w, fid, from, L, opts.cars) if opts.has("cars") else _pick(w, fid, from, L), true)
	if String(out.error) == "":
		out.ticks = way_ticks(w, route(w, from, to)) + (way_ticks(w, route(w, int(_train(w, out.train).at), from)) if int(_train(w, out.train).at) != from else 0)
	return out


static func _train(w: SimWorld, id: int) -> Dictionary:
	return w.sys_state.rail13.trains.get(id, {})


## The load field, every part checked and in one fixed order; {} for a broken shape.
static func _read(load: Dictionary) -> Dictionary:
	if load.keys().any(func(k): return not _text(k) or not LOAD_PARTS.has(String(k))):
		return {}
	var out := {"goods": {}, "vehicles": [], "squads": [], "crafts": []}
	if load.has("goods"):
		if typeof(load.goods) != TYPE_DICTIONARY or load.goods.keys().any(func(k): return not _text(k) or not _whole(load.goods[k]) or int(load.goods[k]) < 1):
			return {}
		for key in _rail().sorted(load.goods):
			out.goods[String(key)] = int(load.goods[key])
	for part in ["vehicles", "squads", "crafts"]:
		if not load.has(part):
			continue
		if typeof(load[part]) != TYPE_ARRAY or (load[part] as Array).any(func(v): return not _whole(v)):
			return {}
		for v in load[part]:
			if out[part].has(int(v)):
				return {}
			out[part].append(int(v))
	return out


## Why this load cannot go at all, whatever train is free. Caps the goods at what lies here and what finds room there, and adds `sizes` and `squad` for assign().
static func _load_error(w: SimWorld, fid: int, from: int, to: int, L: Dictionary) -> String:
	var stock := SimWorld.Network13.Stock13
	var entrance: Dictionary = w.entities[from]
	for key in L.goods:
		if not stock.keys_of(w, fid).has(key):
			return "Choose a stored good."
		var words: String = SimWorld.Network13.Freight13._words(key)
		var have: int = stock.stock_of(w, entrance, key)
		if have <= 0:
			return "Only 0 %s is stored here." % words
		var room: int = SimWorld.Network13.Freight13._room(w, w.entities[to], key)
		if room <= 0:
			return "%s has no room for %s." % [_name(w, to), words]
		L.goods[key] = mini(int(L.goods[key]), mini(have, room))
	L.sizes = []
	var bays := 0
	for id in L.vehicles:
		var unit := Floor11.find_unit(entrance, int(id))
		var why := vehicle_error(w, entrance, unit)
		if why != "":
			return why
		L.sizes.append([int(id), size_of(unit)])
		bays += _rail().bays_of(unit)
	if bays > 0 and not _bays_free(w, to, L.vehicles.map(func(id): return Floor11.find_unit(entrance, int(id))), bays, -1):
		return "%s has no free bay for that." % _name(w, to)
	for id in L.squads:
		var why: String = _sq().soldier_error(w, entrance, int(id))
		if why != "":
			return why
	L.squad = L.squads
	if not L.crafts.is_empty():
		L.air = []
		return _mod().load_error(w, fid, from, to, L.crafts, L.air)      # LOG-05e
	return ""


## "" or who has this vehicle, so that neither a train nor the terminal takes it: the reaction force (slice 4), a refit of its own or of its company (slice 7).
static func claim_error(w: SimWorld, unit: Dictionary) -> String:
	if unit.has(SimWorld.Network13.Command13.FLAG):
		return SimWorld.Network13.Command13.IN_FORCE % _rail().unit_name(unit)
	return SimWorld.Retrofit13.claim_error(w, unit)


## [length, width, height] in millimetres, with its packages (slice 7).
static func size_of(unit: Dictionary) -> Array:
	return C9.millimetres(SimWorld.Design13.size_with(String(unit.def), SimWorld.Design13.packs_of(unit)))


## Why this vehicle does not go by maglev, whatever train is free.
static func vehicle_error(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> String:
	var trips := SimWorld.Network13.Trips13
	if unit.is_empty() or not Floor11.is_vehicle(entrance, unit) or Floor11.floor_of(entrance, unit).is_empty():
		return "Choose vehicles that stand in this bunker."
	if claim_error(w, unit) != "":
		return claim_error(w, unit)
	if trips._in_lift(entrance, int(unit.id)) or trips.carrier_busy(w, int(unit.id)):
		return "The %s is busy: wait until it stands in a bay." % _rail().unit_name(unit)
	var sizes: Dictionary = {String(unit.def): SimWorld.Design13.size_with(String(unit.def), SimWorld.Design13.packs_of(unit))} if Content13.CARRY_MEASURED.has(String(unit.def)) else {}
	var err := C9.car_error(String(unit.def), sizes, _rail().unit_name(unit))
	if err != "":
		return err
	if not trips.goods_of(unit).is_empty():
		return "Unload it first."
	if not trips._lift_ok(unit):
		return "This machine cannot use the lift."
	var its: Dictionary = _tr().train_of(w, unit)
	return "" if its.is_empty() else "It already waits for %s." % its.name


## These vehicles find bays in `bunker`: through the hall each on a floor of its own, else all on one floor.
static func _bays_free(w: SimWorld, bunker: int, units: Array, bays: int, train: int) -> bool:
	var T: Dictionary = _mag().terminal(w, bunker)
	return _mag().Yard13.room_for(w, T, units, train) if bool(T.get("hall", false)) else not _bay_floor(w, bunker, bays, train).is_empty()


## The floor whose bays wait for the vehicles of one train: all on one, so that one booking (train.reserve) holds them. {} = none has room: with the hall on nothing is booked then.
static func _bay_floor(w: SimWorld, bunker: int, bays: int, train: int, unit := {}) -> Dictionary:
	return SimWorld.Network13.Trips13._pick_bay(w.entities[bunker], -1, bays, true, train, unit)


## The free train that is there soonest and has the cars (one that takes all of the goods first), else one in this terminal whose cars can be changed for others that stand here.
static func _pick(w: SimWorld, fid: int, from: int, L: Dictionary) -> Dictionary:
	var best: Array = []
	var here: Array = []
	var free := 0
	var ways := _ways_now(w)
	for id in ids(w):
		var t := _train(w, id)
		if int(t.owner) != fid or not _free(t):
			continue
		var out := route(w, int(t.at), from, ways)
		if int(t.at) != from and out.is_empty():
			continue
		free += 1
		if int(t.at) == from:
			here.append(t)
		var fit := _fits(types(t), L)
		if bool(fit.ok):
			best.append([0 if bool(fit.all) else 1, way_ticks(w, out), int(id)])
	best.sort()
	if not best.is_empty() and int(best[0][0]) == 0:
		return {"train": best[0][2]}
	for t in here:
		var have := _count(types(t))
		for type in _mag().terminal(w, from).pool:
			have[type] = int(have.get(type, 0)) + int(_mag().terminal(w, from).pool[type])
		var cars := _cars_from(L, have)
		if not cars.is_empty() and (best.is_empty() or bool(_fits(cars, L).all)):
			return {"train": int(t.id), "cars": cars}
	if not best.is_empty():
		return {"train": best[0][2]}
	return {"error": _none_free(w, fid, from)} if free == 0 else {"error": NO_CARS, "want": _cars_to_buy(w, from, L, here)}


## NO_CARS: the cars for this load that cost the least beside those of the first free train here and the spare ones ([] = no six cars take it).
static func _cars_to_buy(w: SimWorld, from: int, L: Dictionary, here: Array) -> Array:
	var have := (types(here[0]) if not here.is_empty() else []).duplicate()
	var pool: Dictionary = _mag().terminal(w, from).pool
	var best: Array = []
	for skip in ["", "mag_bulk"]:                                  # a bulk car, or a supply car that carries it too
		var some := ALL_CARS.duplicate()
		some.erase(skip)
		var cars: Array = _cars_from(L, some).map(func(t): return String(t))
		if not cars.is_empty() and (best.is_empty() or _missing(_sum(_count(have), pool), cars).size() < _missing(_sum(_count(have), pool), best).size()):
			best = cars
	return best


static func _sum(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for key in b:
		out[key] = int(out.get(key, 0)) + int(b[key])
	return out


## The player's own choice of cars: a free train that stands here is made up anew; what is missing is bought.
static func _with_cars(w: SimWorld, fid: int, from: int, L: Dictionary, cars: Array) -> Dictionary:
	var err := _cars_error(cars)
	if err != "":
		return {"error": err}
	if _is_air(cars) and not w.sys_state.has("air_wing13"):
		return {"error": "The air wing is not on in this match."}
	if not bool(_fits(cars, L).ok):
		return {"error": "These cars do not take that load."}
	var T: Dictionary = _mag().terminal(w, from)
	var best := {}
	var why := ""
	for id in ids(w):
		var t := _train(w, id)
		if int(t.owner) != fid or not _free(t):
			continue
		if int(t.at) != from:
			why = "No free train stands in %s, and only there can it get other cars." % _name(w, from) if why == "" else why
			continue
		if _is_air(cars) and not _is_air(types(t)) and _home_error(w, int(t.home), cars, 0) != "":
			why = _home_error(w, int(t.home), cars, 0)
			continue
		var have := _count(types(t))
		for type in T.pool:
			have[type] = int(have.get(type, 0)) + int(T.pool[type])
		var buy := _missing(have, cars)
		if best.is_empty() or buy.size() < best.buy.size():
			best = {"train": int(id), "cars": cars.map(func(c): return String(c)), "buy": buy}
	if best.is_empty():
		return {"error": why if why != "" else _none_free(w, fid, from)}
	err = SimWorld.Network13.Stock13.can_spend_at(w, w.entities[from], _price(best.buy)) if not best.buy.is_empty() else ""
	return best if err == "" else {"error": err}


## No free train: in how many seconds, about, one is back.
static func _none_free(w: SimWorld, fid: int, _from: int) -> String:
	var best := -1
	for id in ids(w):
		var t := _train(w, id)
		if int(t.owner) != fid or bool(t.hold) or int(t.home) < 0:
			continue
		var ticks := int(t.ticks) + 2 * C9.BAY_OPEN
		var at := int(t.at) if int(t.lk) < 0 else int(w.sys_state.rail13.tracks[int(t.lk)].b if int(t.dir) > 0 else w.sys_state.rail13.tracks[int(t.lk)].a)
		if int(t.lk) >= 0:
			ticks += way_ticks(w, [int(t.lk)])
		for goal in ([int(t.job.from), int(t.job.to)] if String(t.leg) == "source" else [int(t.job.to)] if String(t.leg) == "dest" else []) + [int(t.home)]:
			ticks += way_ticks(w, route(w, at, goal)) + 200
			at = goal
		if best < 0 or ticks < best:
			best = ticks
	return "You have no maglev train: make one up first." if best < 0 else "No free train: the next one is back in %d s." % maxi(1, ceili(float(best) / SimWorld.TICK_RATE))


static func _begin(w: SimWorld, p: Dictionary) -> void:
	var train := _train(w, int(p.train))
	var from := int(p.from)
	var to := int(p.to)
	var L: Dictionary = p.load
	var entrance: Dictionary = w.entities[from]
	if not p.buy.is_empty() and not SimWorld.Network13.Stock13.spend_at(w, entrance, _price(p.buy), "maglev13_cars"):
		return
	if not p.cars.is_empty():
		_change_cars(w, train, p.cars, p.buy)
	train.job = {"kind": "load", "from": from, "to": to, "goods": L.goods.duplicate(), "ids": [], "squad": L.squad.duplicate(), "limit": 0, "known": 0}
	if int(L.people) > 0:
		train.job.people = int(L.people) - int(assign(types(train), L).people)
		train.job.until = w.tick + 2 * int(p.ticks) + C4.BOARD_LIMIT
	if not L.goods.is_empty():
		_open_shipment(w, train, int(p.opts.get("order", -1)))
	if not L.crafts.is_empty():
		train.job.crafts = L.crafts.duplicate()
		_mod().ship(w, train, L.crafts, to)
	var vehicles: Array = L.vehicles.map(func(id): return Floor11.find_unit(entrance, int(id)))
	var bays := 0
	for unit in vehicles:
		bays += _rail().bays_of(unit)
	if bays > 0:
		_rail().hold_bays(w, train, int(train.id), to, int(_bay_floor(w, to, bays, int(train.id)).get("id", -1)), bays)
	for unit in vehicles:
		_call(w, train, entrance, unit)
	train.mag.prio = int(p.opts.get("prio", _rank(L)))
	train.leg = "source"
	_wait(w, train)


static func _rank(L: Dictionary) -> int:
	if not L.vehicles.is_empty() or not L.squad.is_empty():
		return MagPlan13.RANKS.find("people")
	return MagPlan13.RANKS.find("life" if L.goods.keys().any(func(k): return LIFE_GOODS.has(k)) else "freight")


## The vehicle is on the train's list. It keeps its bay until the train takes it aboard; any order of the player's ends that (Trains13.let_go).
static func _call(w: SimWorld, train: Dictionary, entrance: Dictionary, unit: Dictionary) -> void:
	train.job.ids.append(int(unit.id))
	train.job.known = train.job.ids.size()
	Floor11._dequeue(entrance, int(unit.id))
	var drove := String(unit.get("uorder", {}).get("type", "hold")) != "hold"
	unit.erase("uorder")
	unit[_tr().BOARD_KEY] = int(train.id)
	if drove:
		_tr()._park(w, entrance, unit)
	U._track(w, entrance)


## The same record, events and accounts as a carrier's (Freight13) or a rail train's.
static func _open_shipment(w: SimWorld, train: Dictionary, order_id: int) -> void:
	var net: Dictionary = w.sys_state.network13
	var sid := w._new_id()
	var owner := int(train.owner)
	if not net.has("shipments"):
		net.shipments = {}
	net.shipments[sid] = {"id": sid, "owner": owner, "order": order_id, "from": int(train.job.from), "to": int(train.job.to), "carrier": int(train.id), "train": int(train.id), "trip": -1,
		"state": "assigned", "goods": {}, "want": train.job.goods.duplicate(), "ticks": 0, "reason": ""}
	train.job.ship = sid
	w.emit("Network13ShipmentStarted", {"owners": [owner], "ship_id": sid, "from": int(train.job.from), "to": int(train.job.to), "goods": train.job.goods.duplicate()})


## An empty train at the platform gets other cars: from the terminal and the bought ones; those it leaves stay here.
static func _change_cars(w: SimWorld, train: Dictionary, cars: Array, buy: Array) -> void:
	var T: Dictionary = _mag().terminal(w, int(train.at))
	var old := types(train)
	var made := MagPlan13.make_up(cars, "A1" if String(train.berth) == "BY" else String(train.berth))
	for t in buy + old:
		_pool(T, String(t), 1)
	for t in made:
		_pool(T, String(t), -1)
	var changed := _missing(_count(old), made).size() + _missing(_count(made), old).size()
	if changed == 0:
		return
	var hurt := int(train.max_hp) - int(train.hp)
	train.cars = ([NOSE] + made).map(func(t): return _mag().new_car(String(t)))
	train.max_hp = _hull([NOSE] + made)
	train.hp = maxi(1, int(train.max_hp) - hurt)
	train.mag.make = changed * MAKE_TICKS + buy.size() * int(C9.CARS.mag_supply.ticks)


# ---------------------------------------------------------------- one vehicle (network13_send_vehicle)
## A train that waits for or loads vehicles for the same goal and has room for one more, or {}.
static func _to_join(w: SimWorld, from: int, to: int, unit: Dictionary) -> Dictionary:
	for id in ids(w):
		var t := _train(w, id)
		if int(t.owner) != int(unit.owner) or String(t.leg) != "source" or int(t.job.from) != from or int(t.job.to) != to or bool(t.hold) or String(t.state) == "loading" or (t.job.ids as Array).is_empty():
			continue
		var sizes: Array = []
		var bays: int = _rail().bays_of(unit)
		var units: Array = []
		for other in (t.job.ids as Array).map(func(i): return Floor11.find_unit(w.entities[from], int(i))) + [unit]:
			if not other.is_empty():
				sizes.append([int(other.id), size_of(other)])
				units.append(other)
		bays += int(t.get("reserve", {}).get("bays", 0))
		if assign(types(t), {"goods": {}, "sizes": sizes, "squad": []}).ids.is_empty() and _bays_free(w, to, units, bays, int(id)):
			return t
	return {}


## network13_send_vehicle: "" when a maglev train takes this vehicle. Asked for by "maglev" and for no `by` at all (the quickest way).
static func send_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if not _whole(cmd.get("vehicle_id")) or not _whole(cmd.get("to_bunker")):
		return NOT_VALID
	var from := int(entrance.id)
	if int(w.factions[int(entrance.owner)].get("stage", 0)) < C9.STAGE:
		return C9.NEEDS_STAGE
	if _mag().terminal(w, from).is_empty():
		return _mag().BUILD_FIRST
	var err := String(plan(w, int(entrance.owner), from, int(cmd.to_bunker), {"vehicles": [int(cmd.vehicle_id)]}).error)
	if err == "":
		return ""
	var unit := Floor11.find_unit(entrance, int(cmd.vehicle_id))
	return "" if vehicle_error(w, entrance, unit) == "" and not _to_join(w, from, int(cmd.to_bunker), unit).is_empty() else err


## True when a maglev train took it. `forced`: the order said by "maglev"; else only when it is sooner than rail and road.
static func send(w: SimWorld, cmd: Dictionary, entrance: Dictionary, forced: bool) -> bool:
	if send_error(w, cmd, entrance) != "":
		return false
	var fid := int(entrance.owner)
	var from := int(entrance.id)
	var to := int(cmd.to_bunker)
	var unit := Floor11.find_unit(entrance, int(cmd.vehicle_id))
	var join := _to_join(w, from, to, unit)
	var p := plan(w, fid, from, to, {"vehicles": [int(unit.id)]}) if join.is_empty() else {}
	if not forced:
		var road := String(SimWorld.Network13.Trips13.validate(w, cmd, entrance))
		var ticks := (int(p.ticks) if join.is_empty() else way_ticks(w, route(w, from, to))) + 2 * (2 * C9.BAY_OPEN + C9.VEHICLE_TICKS)
		if road == "":
			var speed := roundi(float(Content.unit(String(unit.def)).get("speed", 2.0)) * 1000.0) / SimWorld.TICK_RATE
			if ticks >= _tr()._road_ticks(_tr().length_of(w, SimWorld.Network13.Trips13.find_route(w, from, to)), speed) + C4.ROAD_VEHICLE:
				return false
		var rail: Dictionary = _tr().offer_vehicle(w, fid, from, to, unit, road)
		if not rail.is_empty() and ticks >= int(rail.ticks) + C4.RAIL_VEHICLE + 2 * C4.TIE_TICKS:
			return false
	SimWorld.Network13.Trips13.player_command(w, cmd)
	if join.is_empty():
		_begin(w, p)
	else:
		var bays: int = int(join.get("reserve", {}).get("bays", 0)) + _rail().bays_of(unit)
		_rail().hold_bays(w, join, int(join.id), to, int(_bay_floor(w, to, bays, int(join.id)).get("id", -1)), bays)
		_call(w, join, entrance, unit)
	return true


# ---------------------------------------------------------------- orders to a train (rail13_order's words; maglev13_order comes here too)
static func order_error(w: SimWorld, cmd: Dictionary) -> String:
	var train: Dictionary = _train(w, int(cmd.train_id)) if _whole(cmd.get("train_id")) else {}
	if train.is_empty() or int(train.owner) != int(cmd.issuer) or not _mag().is_maglev(train):
		return "Choose a train of yours."
	match String(cmd.get("order", "")) if typeof(cmd.get("order")) == TYPE_STRING else "":
		"hold":
			return "It is already on Hold." if bool(train.hold) else ""
		"go":
			return "" if bool(train.hold) else "It is not on Hold."
		"recall":
			if (train.job as Dictionary).is_empty():
				return "It is already on its way home." if String(train.leg) == "home" else "It has no job to call off."
			if String(train.state) == "unloading":
				return "It is already unloading."
			return "" if _docked(train) else "It is on its way: call it back when it stands in a terminal."
		"home":
			var to := int(cmd.bunker_id) if _whole(cmd.get("bunker_id")) else -1
			if _gone(w, to, int(train.owner)):
				return "Choose a maglev terminal of yours."
			if to == int(train.home):
				return "That is already its home."
			var err := _home_error(w, to, types(train))
			if err != "":
				return err
			return way_error(w, int(train.at), to) if _to_change(train) else "It is busy: wait until its job is done."
		"scrap":
			if not _to_change(train):
				return "It must stand idle in a terminal."
			return "" if _empty(train) else "Unload it first."
	return NOT_VALID


static func order(w: SimWorld, cmd: Dictionary) -> void:
	var train := _train(w, int(cmd.train_id))
	match String(cmd.order):
		"hold":
			train.hold = true
		"go":
			train.hold = false
			if String(train.state) in ["idle", "wait"]:
				train.reason = ""
		"recall":
			_sq().recalled(w, train)
			_give_up(w, train, "The train was called back.")
		"home":
			train.home = int(cmd.bunker_id)
			_go_home(w, train)
		"scrap":
			_tr()._scrap(w, train)


# ---------------------------------------------------------------- tick
## Trains13.tick, for each maglev train in id order.
static func step(w: SimWorld, train: Dictionary) -> void:
	_keep_list(w, train)
	match String(train.state):
		"run", "held":
			_feel_power(w, train)
			if int(train.lk) >= 0:
				if String(train.state) == "run" or (train.mag.block as Array).size() > 0 or (w.tick + int(train.id)) % LOOK == 0:   # one that is held looks again
					_in_link(w, train)
			elif String(train.mag.phase) == "out":
				_roll_out(w, train)
			else:
				_roll_in(w, train)
		"loading", "unloading":
			_serve(w, train)
		"idle":
			if (w.tick + int(train.id)) % C4.RETRY_TICKS == 0:
				_rest(w, train)


## Maglev13.tick, once a tick after the terminals: trains being made up, the queue for berths and links.
static func tick(w: SimWorld) -> void:
	_tick_makes(w)
	if w.tick % LOOK != 0:
		return
	var rows: Array = []
	for id in ids(w):
		if String(_train(w, id).state) == "wait":
			rows.append({"id": int(id), "rank": MagPlan13.RANKS[int(_train(w, id).mag.prio)]})
	var claims := {"links": {}, "berths": {}, "wanted": {}}
	hold_ways(w)
	for id in MagPlan13.queue(rows):
		var train := _train(w, int(id))
		if not train.is_empty() and String(train.state) == "wait":
			var why := _leave(w, train, claims)
			if String(train.state) == "wait":
				_say(w, train, why)
				var ship: Dictionary = _tr()._ship(w, train)
				if not ship.is_empty():
					ship.reason = why
	let_ways(w)
	for id in ids(w):                                              # who stepped aside for another goes back to a platform when nobody needs it
		var train := _train(w, int(id))
		if String(train.state) == "idle" and String(train.berth) == "BY" and _docked(train) and not claims.wanted.has(int(train.at)) and _mag().open(w, int(train.at)):
			var b := MagPlan13.berth(types(train), false, _mag().terminal(w, int(train.at)).berths)
			if b != "":
				_change_track(w, train, b)


## A train without a job: it looks after its home and is mended there.
static func _rest(w: SimWorld, train: Dictionary) -> void:
	if int(train.home) >= 0 and _gone(w, int(train.home), int(train.owner)):
		train.home = -1
	if int(train.home) < 0:
		_adopt(w, train)
	if int(train.home) >= 0 and int(train.home) != int(train.at):
		_go_home(w, train)
	elif int(train.hp) < int(train.max_hp) and int(train.home) == int(train.at) and _here_error(w, train) == "":
		train.hp = mini(int(train.max_hp), int(train.hp) + C4.REPAIR_STEP)


## A train without a home: this terminal when it has room, else the nearest one it can reach.
static func _adopt(w: SimWorld, train: Dictionary) -> void:
	var best := -1
	var near := 0
	for id in _rail().sorted(_mag().state(w).terminals):
		if _gone(w, int(id), int(train.owner)) or _home_error(w, int(id), types(train)) != "" or way_error(w, int(train.at), int(id)) != "":
			continue
		var n: int = _tr().length_of(w, route(w, int(train.at), int(id)))
		if best < 0 or n < near:
			best = int(id)
			near = n
	train.home = best
	_say(w, train, "" if best >= 0 else "It has no home: no maglev terminal it can reach keeps less than two trains%s." % (", or each keeps a train with an aircraft car already" if _is_air(types(train)) else ""))


## Why nothing moves where it stands, "" = it does.
static func _here_error(w: SimWorld, train: Dictionary) -> String:
	var T: Dictionary = _mag().terminal(w, int(train.at))
	var why: String = _mag().shut(w, T)
	return why if why != "" else _mag().power_error(w, T)


## Says a new reason once (the page shows it for as long as it holds).
static func _say(w: SimWorld, train: Dictionary, reason: String) -> void:
	if String(train.reason) == reason:
		return
	train.reason = reason
	if reason != "":
		w.emit("Mag13Held", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": int(train.at), "link_id": int(train.lk), "reason": reason})


# ---------------------------------------------------------------- setting off
static func _wait(w: SimWorld, train: Dictionary) -> void:
	train.state = "wait"
	train.ticks = 0
	train.mag.since = w.tick


static func _go_home(w: SimWorld, train: Dictionary) -> void:
	for id in train.job.get("crafts", []):                         # who is not aboard by now stays here
		if _mod().coming(w, train, int(id)):
			_mod().unship(w, int(id))
	train.job = {}
	train.leg = "home"
	train.mag.prio = MagPlan13.RANKS.size() - 1
	_rail().free_bays(w, train, int(train.id))
	if int(train.home) == int(train.at) and _docked(train) and _empty(train):
		_idle(train)
	else:
		_wait(w, train)


static func _idle(train: Dictionary) -> void:
	train.state = "idle"
	train.leg = ""
	train.route = []
	train.reason = ""


## One try to set off: "" when it is under way, else what it waits for. claims {links, berths {bunker: [berth]}: kept for trains before it in the queue that wait only for one that
## moves; wanted {bunker: true}: somebody waits for a track there}.
static func _leave(w: SimWorld, train: Dictionary, claims: Dictionary) -> String:
	var owner := int(train.owner)
	if bool(train.hold):
		return "On Hold."
	if String(train.leg) == "home":
		if int(train.home) < 0 or _gone(w, int(train.home), owner):
			train.home = -1
			_adopt(w, train)
		if int(train.home) < 0:
			return _put_down_here(w, train, String(train.reason), claims)
	elif _gone(w, _goal(train), owner):
		_give_up(w, train, ("%s is no longer yours." if _rail().holder(w, _goal(train)) != owner else "%s has no maglev terminal any more.") % _name(w, _goal(train)))
		return String(train.reason)
	var here := int(train.at)
	var to := _goal(train)
	var T: Dictionary = _mag().terminal(w, here)
	var shut: String = _mag().shut(w, T)
	if shut != "":
		return "Waiting: %s" % shut
	if _mag().power_error(w, T) != "":
		return "No power for the line in %s." % _name(w, here)
	if to == here:
		return _draw_up(w, train, claims)
	if _mag().Yard13.track_shut(T, String(train.berth)):
		return "Waiting for the transfer table in %s." % _name(w, here)
	var way := route(w, here, to)
	if way.is_empty():
		var why: String = _mag().shut(w, _mag().terminal(w, to))
		why = "Waiting: %s" % (why if why != "" else way_error(w, here, to))
		if String(train.leg) == "dest" and _sq().residents(train) > 0 and (here == int(train.job.from) or w.tick - int(train.mag.since) >= FULL_TICKS) and String(train.berth) != "BY":
			return _put_down_here(w, train, why, claims)                   # residents do not wait for a line: at home they walk, elsewhere they find a bed
		return _put_down_here(w, train, why, claims) if String(train.leg) == "home" else why
	var target: Dictionary = _mag().terminal(w, to)
	var berths: Dictionary = target.berths.duplicate()
	for b in claims.berths.get(to, []):
		berths[b] = 0                                              # another train's: ids start at 1
	var berth := MagPlan13.berth(types(train), false, berths)
	if berth == "":
		claims.wanted[to] = true
	var through := _nodes(w, here, way)
	through.pop_back()
	for node in through:
		if int(_mag().terminal(w, int(node)).berths.BY) >= 0:
			_clear_out(w, train, int(node))
			return "Waiting for the by-pass of %s." % _name(w, int(node))
	var busy := ""
	var moves := true                                              # only trains that move are in its way
	for lid in way:
		if claims.links.has(lid):
			busy = "Waiting: the line to %s is taken." % _name(w, to)
			moves = false
			break
		var why: String = _tr()._busy_link(w, train, int(lid))
		if why != "":
			busy = why if busy == "" else busy
			moves = moves and String(_train(w, int(w.sys_state.rail13.tracks[lid].lock)).get("state", "")) == "run"
	if busy != "":
		if moves:
			for lid in way:
				claims.links[lid] = true
			if berth != "":
				claims.berths[to] = claims.berths.get(to, []) + [berth]
		return busy
	if berth == "":                                                # last: only for a train that sets off at once does another make room
		if claims.berths.has(to) or not _make_room(w, to, types(train)):
			if _full_for_good(w, train, to):
				_give_up(w, train, "Every track of %s stayed taken: it takes its load home." % _name(w, to))
				return String(train.reason)
			_clear_out(w, train, to)
			return "Waiting for a free track in %s." % _name(w, to)
		berth = MagPlan13.berth(types(train), false, target.berths)
	_set_off(w, train, way, through, berth)
	return ""


## The bunker this leg ends at.
static func _goal(train: Dictionary) -> int:
	if train.mag.has("aside"):
		return int(train.mag.aside)
	return int(train.job.from) if String(train.leg) == "source" else int(train.job.to) if String(train.leg) == "dest" else int(train.home)


static func _set_off(w: SimWorld, train: Dictionary, way: Array, through: Array, berth: String) -> void:
	var id := int(train.id)
	var to := _goal(train)
	for lid in way:
		w.sys_state.rail13.tracks[lid].lock = id
	for node in through:
		_book(w, train, int(node), "BY")
	_book(w, train, to, berth)
	train.route = way
	train.i = 0
	train.state = "run"
	train.back = false
	train.mag.phase = "out"
	train.mag.way = 0
	train.mag.berth = berth
	_say(w, train, "")
	w.emit("Mag13Left", {"owners": [int(train.owner)], "train_id": id, "building_id": int(train.at), "to": to})


static func _book(w: SimWorld, train: Dictionary, bunker: int, berth: String) -> void:
	_mag().terminal(w, bunker).berths[berth] = int(train.id)
	train.mag.reserve[bunker] = berth


## A track it has booked in another terminal is free again.
static func _unbook(w: SimWorld, train: Dictionary, bunker: int) -> void:
	var T: Dictionary = _mag().terminal(w, bunker)
	var berth := String(train.mag.reserve.get(bunker, ""))
	if not T.is_empty() and berth != "" and int(T.berths[berth]) == int(train.id):
		T.berths[berth] = -1
	train.mag.reserve.erase(bunker)


static func _has_berth(w: SimWorld, train: Dictionary, bunker: int) -> bool:
	var T: Dictionary = _mag().terminal(w, bunker)
	return train.mag.reserve.has(bunker) and not T.is_empty() and int(T.berths[train.mag.reserve[bunker]]) == int(train.id)


## It ends in `keep`: every other booking and lock but the link it is in are given back.
static func _drop_ahead(w: SimWorld, train: Dictionary, keep: Array) -> void:
	for bunker in train.mag.reserve.keys():
		if not keep.has(int(bunker)):
			_unbook(w, train, int(bunker))
	for lid in train.route:
		var track: Dictionary = w.sys_state.rail13.tracks.get(int(lid), {})
		if int(lid) != int(train.lk) and int(track.get("lock", -1)) == int(train.id):
			track.lock = -1


# ---------------------------------------------------------------- room in a terminal
## Trains that stand in this terminal, in id order.
static func standing(w: SimWorld, bunker: int) -> Array:
	return ids(w).map(func(id): return _train(w, id)).filter(func(t): return int(t.at) == bunker)


## A train with these cars wants a platform here and none is free: one that has nothing to do here moves to the other platform (an aircraft car needs A1) or to the by-pass.
## True when a platform is booked free now; whoever takes it still waits outside until the other is out of it (_clear_berth).
static func _make_room(w: SimWorld, bunker: int, cars: Array) -> bool:
	var T: Dictionary = _mag().terminal(w, bunker)
	if not _mag().open(w, bunker) or _mag().power_error(w, T) != "":
		return false
	var who := _idler(w, bunker, ["A1"] if _is_air(cars) else ["A1", "A2"])
	if who.is_empty():
		return false
	var place := "BY"
	if _is_air(cars) and int(T.berths.A2) < 0 and not _is_air(types(who)):
		place = "A2"
	if int(T.berths[place]) >= 0:
		return false
	_change_track(w, who, place)
	return true


## The train on one of these tracks that can make room: an idle one first, then one that waits to leave; the lower id. {} = none.
static func _idler(w: SimWorld, bunker: int, tracks: Array) -> Dictionary:
	for state in ["idle", "wait"]:
		for t in standing(w, bunker):
			if String(t.state) == state and _docked(t) and not _mag().Yard13.track_shut(_mag().terminal(w, bunker), String(t.berth)) and tracks.has(String(t.berth)) and not (state == "wait" and _goal(t) == bunker):
				return t
	return {}


## Inside the terminal, by way of a throat. The new track is booked and the old one given up at once.
static func _change_track(w: SimWorld, train: Dictionary, berth: String) -> void:
	var berths: Dictionary = _mag().terminal(w, int(train.at)).berths
	if int(berths[train.berth]) == int(train.id):
		berths[train.berth] = -1
	berths[berth] = int(train.id)
	train.mag.was = String(train.state)
	train.mag.to = berth
	train.mag.phase = "out"
	train.mag.way = 0
	train.state = "run"


## Aircraft get on or off here.
static func _needs_crane(train: Dictionary) -> bool:
	return _is_air(types(train)) and (not _mod().aboard(train).is_empty() or String(train.leg) == "source" and train.job.has("crafts"))


## It stands in its goal: the work begins when it is at a platform. From the by-pass it changes to one, or changes places with a train that has nothing to do here.
## So does a train with an aircraft car from A2: only A1 has the crane.
static func _draw_up(w: SimWorld, train: Dictionary, claims: Dictionary) -> String:
	var from := String(train.berth)
	if from != "BY" and not (from == "A2" and _needs_crane(train)):
		_at_goal(w, train)
		return String(train.reason)
	var T: Dictionary = _mag().terminal(w, int(train.at))
	var b := MagPlan13.berth(types(train), false, T.berths)
	if b != "":
		_change_track(w, train, b)
		return ""
	claims.wanted[int(train.at)] = true
	var who := _idler(w, int(train.at), ["A1"] if _is_air(types(train)) else ["A1", "A2"])
	if who.is_empty():
		return "Waiting for a free track in %s." % _name(w, int(train.at))
	b = String(who.berth)
	T.berths[from] = -1
	_change_track(w, who, from)
	T.berths[b] = -1
	train.mag.was = "wait"
	train.mag.to = b
	train.mag.phase = "out"
	train.mag.way = 0
	train.state = "run"
	T.berths[b] = int(train.id)
	return ""


## Its goal is full of trains that only stand there, and has been for FULL_TICKS: each may wait for the others. It takes its load home, where a third track is always left.
static func _full_for_good(w: SimWorld, train: Dictionary, bunker: int) -> bool:
	if not String(train.leg) in ["source", "dest"] or w.tick - int(train.mag.since) < FULL_TICKS:
		return false
	var berths: Dictionary = _mag().terminal(w, bunker).berths
	return ["A1", "A2", "BY"].all(func(b): return int(berths[b]) < 0 or int(_train(w, int(berths[b])).get("at", -1)) == bunker and String(_train(w, int(berths[b])).state) in ["idle", "wait"])


## A train has waited FULL_TICKS for a track or the by-pass of this terminal, and only trains that stand there are in its way: two such terminals would wait for each other. One of
## them runs to the next terminal that has a track free; from there it goes back or on by itself.
static func _clear_out(w: SimWorld, train: Dictionary, bunker: int) -> void:
	if w.tick - int(train.mag.since) < FULL_TICKS or _here_shut(w, bunker) or ["A1", "A2", "BY"].any(func(b):
			var t := _train(w, int(_mag().terminal(w, bunker).berths[b]))
			return not t.is_empty() and (int(t.at) != bunker or not String(t.state) in ["idle", "wait"])):
		return
	var who := _idler(w, bunker, ["BY", "A1", "A2"])
	if who.is_empty() or bool(who.hold):
		return
	var tracks: Dictionary = w.sys_state.rail13.tracks
	for lid in _rail().sorted(tracks):
		var track: Dictionary = tracks[lid]
		if not _mag().is_maglev(track) or not bunker in [int(track.a), int(track.b)] or _tr()._busy_link(w, who, int(lid)) != "":
			continue
		var next := int(track.a) if int(track.b) == bunker else int(track.b)
		if route(w, bunker, next) != [int(lid)] or _here_shut(w, next) or _rail().holder(w, next) != int(who.owner):
			continue
		var berths: Dictionary = _mag().terminal(w, next).berths
		var b := MagPlan13.berth(types(who), false, berths)
		if b == "" and int(berths.BY) < 0:
			b = "BY"
		if b != "":
			who.mag.aside = next
			_set_off(w, who, [int(lid)], [], b)
			return


static func _here_shut(w: SimWorld, bunker: int) -> bool:
	return not _mag().open(w, bunker) or _mag().power_error(w, _mag().terminal(w, bunker)) != ""


# ---------------------------------------------------------------- throats
static func _throat(T: Dictionary, side: String) -> Dictionary:
	if not T.has("throats"):
		T.throats = {}
		for s in ["W", "E"]:
			T.throats[s] = {"train": -1, "s1": "main", "s2": "A1", "t": 0}
	return T.throats[side]


## Takes these throats of one terminal together, throws their switches for `berth`, and says whether the way is set. Once a tick.
static func _set_way(w: SimWorld, train: Dictionary, bunker: int, sides: Array, berth: String) -> bool:
	var T: Dictionary = _mag().terminal(w, bunker)
	if sides.any(func(s): return not int(_throat(T, s).train) in [-1, int(train.id)]):
		return false
	var ready := true
	for side in sides:
		var throat := _throat(T, side)
		if int(throat.train) < 0:
			throat.train = int(train.id)
			train.mag.block.append([bunker, side])
		var wait := MagPlan13.switch_wait(throat, berth, C9.SWITCH_TICKS)
		if wait > 0:
			throat.t = wait
			throat.merge(MagPlan13.switch_set(throat, berth), true)
		elif int(throat.t) > 0:
			throat.t = int(throat.t) - 1
		ready = ready and int(throat.t) == 0
	return ready


static func _free_throats(w: SimWorld, train: Dictionary) -> void:
	for row in train.mag.block:
		var T: Dictionary = _mag().terminal(w, int(row[0]))
		if not T.is_empty() and int(_throat(T, row[1]).train) == int(train.id):
			_throat(T, row[1]).train = -1
	train.mag.block = []


## No other train is still in the track this one will use, and its transfer table (a piece of A1 or A2) lies in it.
static func _clear_berth(w: SimWorld, train: Dictionary, bunker: int, berth: String) -> bool:
	if _mag().Yard13.track_shut(_mag().terminal(w, bunker), berth):
		return false
	return not standing(w, bunker).any(func(t): return int(t.id) != int(train.id) and String(t.berth) == berth)


# ---------------------------------------------------------------- rolling in the terminal
static func _roll_out(w: SimWorld, train: Dictionary) -> void:
	var m: Dictionary = train.mag
	var here := int(train.at)
	var why: String = _mag().power_error(w, _mag().terminal(w, here))
	if why != "":
		m.v = MagPlan13.next_speed(int(m.v), THROAT, true, SLOW, 0)
		m.way = mini(THROAT, int(m.way) + int(m.v))
		_say(w, train, "No power for the line in %s." % _name(w, here))
		return
	if int(m.way) == 0:
		var T: Dictionary = _mag().terminal(w, here)
		var side := ""
		if m.has("to"):
			side = "E" if not int(_throat(T, "W").train) in [-1, int(train.id)] or _mag().MagAttacks13.throat_error(w, T, "W") != "" else "W"
			if (m.block as Array).is_empty() and _mag().MagAttacks13.throat_error(w, T, side) != "":
				_say(w, train, "Waiting: %s." % _mag().MagAttacks13.throat_error(w, T, side))
				return
		elif not _next_ok(w, train, 0):                            # cut or wrecked before it moved
			_back_in(w, train)
			return
		else:
			side = _mag().throat(w.sys_state.rail13.tracks[int(train.route[0])], here)
		if (m.block as Array).size() > 0:
			side = String(m.block[0][1])
		if not _set_way(w, train, here, [side], String(train.berth)):
			_say(w, train, "Waiting for the switches of %s." % _name(w, here))
			return
	_say(w, train, "")
	m.v = mini(int(m.v) + int(SLOW.gain), int(SLOW.end))
	m.way = mini(THROAT, int(m.way) + int(m.v))
	if int(m.way) < THROAT:
		return
	if m.has("to"):
		train.berth = String(m.to)
		m.berth = String(m.to)
		m.phase = "in"
	elif _next_ok(w, train, 0) and _still_ours(w, train):
		_enter(w, train, here)
		m.reserve[here] = String(m.stood)
		m.erase("stood")
		_free_throats(w, train)
	else:                                                          # the way was cut or shut meanwhile
		_back_in(w, train)


## Back into the berth it was leaving.
static func _back_in(w: SimWorld, train: Dictionary) -> void:
	_drop_ahead(w, train, [])
	train.route = []
	train.mag.berth = String(train.berth)
	train.mag.phase = "in"


## The way it set off for is still worth it: its goal is this side's (what is only shut for now is waited for outside).
static func _still_ours(w: SimWorld, train: Dictionary) -> bool:
	return not _gone(w, _goal(train), int(train.owner))


static func _roll_in(w: SimWorld, train: Dictionary) -> void:
	var m: Dictionary = train.mag
	var here := int(train.at)
	var dark: bool = _mag().power_error(w, _mag().terminal(w, here)) != ""
	if m.has("to") and int(m.way) == THROAT and not (_clear_berth(w, train, here, String(train.berth)) and _set_way(w, train, here, [String(m.block[0][1])], String(train.berth))):
		m.v = 0                                                    # it changes tracks: the switches lie the other way
		return
	m.v = MagPlan13.next_speed(int(m.v), int(m.way), dark, SLOW, 0)
	m.way = int(m.way) - int(m.v)
	_say(w, train, "No power for the line in %s." % _name(w, here) if dark else "")
	if int(m.way) > 0:
		return
	m.v = 0
	m.phase = ""
	_free_throats(w, train)
	if m.has("to"):
		train.state = String(m.was)
		m.erase("to")
		m.erase("was")
		return
	w.emit("Mag13Arrived", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": here, "berth": String(train.berth)})
	if m.has("aside"):                                             # it only made room
		m.erase("aside")
		if String(train.leg) == "":
			_idle(train)
			return
		m.since = w.tick
		train.state = "wait"
		return
	_wait(w, train)
	if String(train.leg) == "" or _goal(train) != here or String(train.berth) == "BY" or _here_error(w, train) != "" or bool(train.hold):
		return                                                     # the queue sees to it
	_at_goal(w, train)


# ---------------------------------------------------------------- in the tunnel
static func _enter(w: SimWorld, train: Dictionary, bunker: int) -> void:
	var lid := int(train.route[int(train.i)])
	var track: Dictionary = w.sys_state.rail13.tracks[lid]
	train.mag.stood = String(train.berth)
	train.lk = lid
	train.at = -1
	train.berth = ""
	train.back = false
	train.dir = 1 if int(track.a) == bunker else -1
	train.pos = 0 if int(train.dir) > 0 else int(track.length) * 1000
	train.mag.phase = ""
	train.mag.way = 0


static func _next_ok(w: SimWorld, train: Dictionary, i: int) -> bool:
	var lid := int(train.route[i])
	var track: Dictionary = w.sys_state.rail13.tracks.get(lid, {})
	return not track.is_empty() and _rail().whole(track) and _mag().MagAttacks13.line_error(w, track) == "" and int(track.lock) == int(train.id) and SimWorld.Network13.Links13.usable(w, w.sys_state.network13.links.get(lid, {}))


## Milli-tiles to the nearest cut tile ahead in this direction, -1 = none. The tile it stands on does not count.
static func _to_cut(track: Dictionary, pos: int, dir: int) -> int:
	var best := -1
	for t in _mag().MagAttacks13.cuts(track):                      # trough or power line
		var n := int(t) * 1000 - pos if dir > 0 else pos - (int(t) + 1) * 1000
		if n >= 0 and (best < 0 or n < best):
			best = n
	return best


static func _end_ahead(track: Dictionary, dir: int) -> int:
	return int(track.b) if dir > 0 else int(track.a)


## power13 cut this train's row at one end of the link: dark until the grid has counted again. The mark is taken off here.
static func _feel_power(w: SimWorld, train: Dictionary) -> void:
	for i in 2:
		if train.mag.pw[i].has("cut13"):
			train.mag.pw[i].erase("cut13")
			train.mag.dark[i] = w.tick + SimWorld.Life13.C3.GRID_TICKS + 1


static func _dark_end(w: SimWorld, train: Dictionary, track: Dictionary) -> String:
	for i in 2:
		var bunker := int(track.a) if i == 0 else int(track.b)
		var T: Dictionary = _mag().terminal(w, bunker)
		if int(train.mag.dark[i]) > w.tick or (not T.is_empty() and _mag().power_error(w, T) != ""):
			return "No power for the line in %s." % _name(w, bunker)
		var sub: String = "" if T.is_empty() else _mag().MagAttacks13.shut(w, T)
		if sub != "":                                              # it feeds the line from there
			return "No power for the line: %s" % sub
	return ""


static func _in_link(w: SimWorld, train: Dictionary) -> void:
	var m: Dictionary = train.mag
	var track: Dictionary = w.sys_state.rail13.tracks[int(train.lk)]
	var dir := int(train.dir)
	var node := _end_ahead(track, dir)
	var left := int(track.length) * 1000 - int(train.pos) if dir > 0 else int(train.pos)
	var cut := _to_cut(track, int(train.pos), dir)
	var dark := _dark_end(w, train, track)
	var why := dark
	var lost := false
	if cut >= 0:
		why = "the track is cut ahead" if (track.line.cut as Array).is_empty() or _to_cut({"cut": track.cut, "line": {"cut": []}}, int(train.pos), dir) == cut else "the power line is cut ahead"
	elif _gone(w, node, int(train.owner)):
		lost = true
		why = "%s is lost" % _name(w, node)
	elif dark == "" and left <= MagPlan13.brake_way(int(m.v), 0, C9.SPEED) + int(m.v) * (C9.SWITCH_TICKS + 2) + THROAT:
		why = _run_in(w, train, node, left)
	var end := mini(int(m.v) + int(C9.SPEED.gain), int(C9.SPEED.end))
	if why == "" and left <= end:                                  # over the end of the link within this tick, as fast as before; one that stood right at the end too
		m.v = end
		_node(w, train, track, node, end - left)
		return
	m.v = MagPlan13.next_speed(int(m.v), left if cut < 0 else cut, cut >= 0 or dark != "" or lost, C9.SPEED, -1 if why == "" else 0)
	train.pos = int(train.pos) + dir * int(m.v)
	if int(m.v) > 0:
		_under_way(w, train, dark)
	elif cut >= 0 or lost:
		_turn(w, train, why)
	else:
		_hold(w, train, why)


## Rolling again after a stop: the shipment and the page say so.
static func _under_way(w: SimWorld, train: Dictionary, reason: String) -> void:
	train.state = "run"
	if not String(train.reason).begins_with("Turning back") or reason != "":
		_say(w, train, reason)
	var ship: Dictionary = _tr()._ship(w, train)
	if ship.has("held13"):
		ship.state = String(ship.held13)
		ship.erase("held13")
		ship.reason = ""


## It stands in the tunnel, down on its skids, until what it waits for is over.
static func _hold(w: SimWorld, train: Dictionary, reason: String) -> void:
	train.state = "held"
	_say(w, train, reason)
	var ship: Dictionary = _tr()._ship(w, train)
	if ship.is_empty():
		return
	if String(ship.state) != "held":
		ship.held13 = String(ship.state)
		ship.state = "held"
	if String(ship.reason) != reason:
		ship.reason = reason
		w.emit("Network13ShipmentHeld", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "reason": reason})


## Near the end of the link: "" when it may run in (or through) at C9.SPEED.end, its track free and the switches thrown; else why it stops before them.
static func _run_in(w: SimWorld, train: Dictionary, node: int, _left: int) -> String:
	var shut: String = _mag().shut(w, _mag().terminal(w, node))
	if shut != "":
		return "Waiting outside %s: %s" % [_name(w, node), shut]
	var i := int(train.i)
	var side: String = _mag().throat(w.sys_state.rail13.tracks[int(train.lk)], node)
	var wreck: String = _mag().MagAttacks13.throat_error(w, _mag().terminal(w, node), side)
	if wreck != "":
		return "Waiting outside %s: %s." % [_name(w, node), wreck]
	if i < (train.route as Array).size() - 1:
		if _next_ok(w, train, i + 1) and _has_berth(w, train, node) and _still_ours(w, train):
			var out: String = _mag().throat(w.sys_state.rail13.tracks[int(train.route[i + 1])], node)
			var free := _clear_berth(w, train, node, "BY") and _set_way(w, train, node, [side] if side == out else [side, out], "BY")
			return "" if free else "Waiting for the switches of %s." % _name(w, node)
		_stop_at(w, train, node)
	if not _has_berth(w, train, node) and not _rebook(w, train, node):
		return "Waiting for a free track in %s." % _name(w, node)
	var berth := String(train.mag.reserve[node])
	if not _clear_berth(w, train, node, berth):
		return "Waiting for a free track in %s." % _name(w, node)
	return "" if _set_way(w, train, node, [side], berth) else "Waiting for the switches of %s." % _name(w, node)


static func _rebook(w: SimWorld, train: Dictionary, node: int) -> bool:   # its booking went with a terminal that was lost and built anew
	var T: Dictionary = _mag().terminal(w, node)
	train.mag.reserve.erase(node)
	var b := MagPlan13.berth(types(train), false, T.berths, int(train.id))
	if b == "" and _make_room(w, node, types(train)):
		b = MagPlan13.berth(types(train), false, T.berths, int(train.id))
	if b == "":
		return false
	_book(w, train, node, b)
	train.mag.berth = b
	return true


## The way on is cut or lost: it ends its run here, at a platform or, when none is free, on the by-pass it has booked, and looks for another way.
static func _stop_at(w: SimWorld, train: Dictionary, node: int) -> void:
	var first: Array = [node] if int(train.i) > 0 else [node, _end_ahead(w.sys_state.rail13.tracks[int(train.lk)], -int(train.dir))]
	_free_throats(w, train)
	_drop_ahead(w, train, first)
	train.route = (train.route as Array).slice(0, int(train.i) + 1)
	var b := MagPlan13.berth(types(train), false, _mag().terminal(w, node).berths)
	if b != "":
		_unbook(w, train, node)
		_book(w, train, node, b)
	train.mag.berth = String(train.mag.reserve.get(node, ""))
	w.emit("Mag13Rerouted", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": node, "link_id": int(train.lk)})


## The nose reaches the end of the link: through on the by-pass, or into the throat of its berth.
## `over`: milli-tiles it is beyond that end already.
static func _node(w: SimWorld, train: Dictionary, track: Dictionary, node: int, over: int) -> void:
	_under_way(w, train, "")
	track.lock = -1
	var behind := _end_ahead(track, -int(train.dir))
	_unbook(w, train, behind)
	if int(train.i) < (train.route as Array).size() - 1:
		train.i = int(train.i) + 1
		_unbook(w, train, node)
		_enter(w, train, node)
		train.pos = int(train.pos) + int(train.dir) * over
		train.mag.erase("stood")
		_free_throats(w, train)
		return
	train.lk = -1
	train.at = node
	train.berth = String(train.mag.reserve[node])
	train.mag.reserve.erase(node)
	train.mag.berth = String(train.berth)
	train.mag.phase = "in"
	train.mag.way = THROAT - over
	train.route = []
	train.back = false
	_say(w, train, "")


## It stands and cannot go on: back to the terminal behind it when that has a track for it, else it stays where it is.
static func _turn(w: SimWorld, train: Dictionary, why: String) -> void:
	var track: Dictionary = w.sys_state.rail13.tracks[int(train.lk)]
	var line: String = _rail().line_name(w, track)
	_free_throats(w, train)
	if _to_cut(track, int(train.pos), -int(train.dir)) >= 0:
		_hold(w, train, "Stopped in the tunnel %s: %s, and behind too. Crews relay it as soon as it is safe." % [line, why])
		return
	var behind := _end_ahead(track, -int(train.dir))
	if _gone(w, behind, int(train.owner)) or not _has_berth(w, train, behind) and not _rebook(w, train, behind):
		_hold(w, train, "Stopped in the tunnel %s: %s, and no track is free behind." % [line, why])
		return
	_drop_ahead(w, train, [behind])
	train.route = [int(train.lk)]
	train.i = 0
	train.dir = -int(train.dir)
	train.back = not bool(train.back)
	train.mag.berth = String(train.mag.reserve[behind])
	_under_way(w, train, "")
	_say(w, train, "Turning back: %s." % why)
	w.emit("Mag13Rerouted", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": behind, "link_id": int(train.lk)})


# ---------------------------------------------------------------- at the platform
static func _at_goal(w: SimWorld, train: Dictionary) -> void:
	_say(w, train, "")
	match String(train.leg):
		"source":
			_begin_load(w, train)
		"dest":
			_begin_unload(w, train)
		_:
			if _empty(train):
				_idle(train)
			else:
				_begin_unload(w, train)


## A load that has no way home comes off where the train stands, when this is a platform of its side; else it waits.
## From the by-pass it draws up to one first.
static func _put_down_here(w: SimWorld, train: Dictionary, why: String, claims: Dictionary) -> String:
	if _empty(train) or _here_error(w, train) != "":
		return why
	if String(train.berth) == "BY" or String(train.berth) == "A2" and _needs_crane(train):
		return _draw_up(w, train, claims)
	_begin_unload(w, train)
	return ""


static func _begin_load(w: SimWorld, train: Dictionary) -> void:
	var people: int = _sq().still_here(w, train)
	if train.job.has("people") and people == 0:
		_give_up(w, train, "The evacuation is over.")
		return
	var entrance: Dictionary = w.entities[int(train.at)]
	var sizes: Array = []
	for id in (train.job.ids as Array).duplicate():
		var unit := _coming(w, train, entrance, int(id))
		if unit.is_empty():
			_tr()._drop(w, train, int(id), {})
		else:
			sizes.append([int(id), size_of(unit)])
	var here := U.bunked_infantry(entrance).map(func(u): return int(u.id))
	train.job.squad = train.job.squad.filter(func(id): return here.has(int(id)))
	var load := {"goods": train.job.goods, "sizes": sizes, "squad": train.job.squad, "people": people}
	if train.job.has("crafts"):
		load.air = _mod().waiting(w, train)
	var got := assign(types(train), load)
	for id in got.get("crafts", []):                               # no room: it stays
		_mod().unship(w, int(id))
	for id in got.ids:                                             # joined, and the cars are others now
		_tr()._drop(w, train, int(id), Floor11.find_unit(entrance, int(id)))
	var ship: Dictionary = _tr()._ship(w, train)
	if not ship.is_empty():
		ship.state = "loading"
		ship.reason = ""
		for key in ship.want:                                      # what its cars take: Freight13.inbound counts on it until the last one is full
			ship.want[key] = int(ship.want[key]) - int(got.goods.get(key, 0))
	train.job.limit = w.tick + C4.BOARD_LIMIT
	train.mag.plan = got.cars
	train.state = "loading"
	_open_bays(w, train, "in", range(got.cars.size()).filter(func(i): return not (got.cars[i].goods.is_empty() and got.cars[i].ids.is_empty() and got.cars[i].squad.is_empty()) or got.cars[i].has("people") or not got.cars[i].get("crafts", []).is_empty()))


static func _begin_unload(w: SimWorld, train: Dictionary) -> void:
	var ship: Dictionary = _tr()._ship(w, train)
	if not ship.is_empty():
		ship.state = "unloading"
		ship.reason = ""
	train.state = "unloading"
	train.mag.put = {}
	_open_bays(w, train, "out", range(train.cars.size() - 1).filter(func(i): return not (train.cars[i + 1].goods.is_empty() and _mag().car_units(train.cars[i + 1]).is_empty()) or _sq().seats_taken(train.cars[i + 1]) > 0 or train.cars[i + 1].has("crafts")))


## `work`: indexes of the cars (the nose not counted) that have something to do. A train that stands right for all of them stops once.
static func _open_bays(w: SimWorld, train: Dictionary, dir: String, work: Array) -> void:
	var m: Dictionary = train.mag
	m.dir = dir
	m.stops = []
	m.stop = 0
	for s in MagPlan13.stops(types(train), String(train.berth)):
		var serve: Array = s.serve.filter(func(q): return work.has(int(q[0])))
		if not serve.is_empty():
			m.stops.append({"first": int(s.first), "serve": serve})
	train.ticks = int(m.get("make", 0))
	m.erase("make")
	if int(train.ticks) == 0:
		_open_stop(w, train)


static func _bay(train: Dictionary, slot: int) -> String:
	return "%s:%d" % [train.berth, slot]


static func _open_stop(w: SimWorld, train: Dictionary) -> void:
	var m: Dictionary = train.mag
	if int(m.stop) >= (m.stops as Array).size():
		_done(w, train)
		return
	var T: Dictionary = _mag().terminal(w, int(train.at))
	for q in m.stops[int(m.stop)].serve:
		var car: Dictionary = train.cars[int(q[0]) + 1]
		var out := String(m.dir) == "out"
		if not out:
			_take_goods(w, train, car, m.plan[int(q[0])].goods)
		var what := "goods"
		var n: int = (_tr().total(car.goods) + C9.PALLET - 1) / C9.PALLET
		var per: int = C9.FUEL_TICKS if String(car.type) == "mag_fuel" else C9.PALLET_TICKS
		if String(car.type) == "mag_vehicle":
			what = "vehicle"
			n = (car.units if out else m.plan[int(q[0])].ids).size()
			per = C9.VEHICLE_TICKS
		elif C9.CARS[car.type].has("crafts"):
			what = "craft"
			n = (_mod().car_crafts(car) if out else m.plan[int(q[0])].get("crafts", [])).size()
			per = _mod().CRANE_TICKS
		elif String(car.type) == "mag_troop":
			what = "squad"
			n = (car.squad if out else m.plan[int(q[0])].squad).size()
			per = C9.SQUAD_TICKS
			var folk: int = _sq().seats_taken(car) if out else int(m.plan[int(q[0])].get("people", 0))
			if folk > 0:
				what = "people"
				n = (folk + _sq().GROUP - 1) / _sq().GROUP
				per = _sq().GROUP * _sq().RESIDENT_TICKS
		var total: int = 2 * C9.BAY_OPEN + n * per
		T.bays[_bay(train, int(q[1]))].job = {"train": int(train.id), "car": int(q[0]), "dir": String(m.dir), "what": what, "left": total, "total": total, "n": n, "done": 0, "per": per, "pause": ""}


## Goods leave Storage for the car when its bay opens.
static func _take_goods(w: SimWorld, train: Dictionary, car: Dictionary, goods: Dictionary) -> void:
	for key in _rail().sorted(goods):
		var got: int = SimWorld.Network13.Stock13.take(w, w.entities[int(train.at)], String(key), int(goods[key]))
		if got > 0:
			car.goods[key] = got
	var ship: Dictionary = _tr()._ship(w, train)
	if not ship.is_empty():
		ship.goods = _tr().goods_of(train)


## One tick at the platform: the cars are changed or the train draws up to its next stop (train.ticks), or every open bay works on.
static func _serve(w: SimWorld, train: Dictionary) -> void:
	var m: Dictionary = train.mag
	var why := _here_error(w, train)
	if why != "":
		if train.job.has("limit"):
			train.job.limit = int(train.job.limit) + 1             # nobody can come aboard: their time does not run
	elif int(train.ticks) > 0:
		train.ticks = int(train.ticks) - 1
		if int(train.ticks) == 0:
			_open_stop(w, train)
	else:
		var T: Dictionary = _mag().terminal(w, int(train.at))
		var busy := false
		for q in m.stops[int(m.stop)].serve:
			var bay: Dictionary = T.bays[_bay(train, int(q[1]))]
			if bay.job.is_empty() or int(bay.job.train) != int(train.id):
				continue
			bay.job.pause = "Bay %s is shut." % _bay(train, int(q[1])) if not bool(bay.open) else String(bay.hold) if String(bay.hold) != "" \
				else _work(w, train, train.cars[int(q[0]) + 1], bay.job, _bay(train, int(q[1])))
			why = String(bay.job.pause) if why == "" else why
			if int(bay.job.left) <= 0:
				w.emit("Mag13BayDone", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": int(train.at), "bay": _bay(train, int(q[1])), "dir": String(m.dir)})
				bay.job = {}
			else:
				busy = true
		if not busy:
			m.stop = int(m.stop) + 1
			if int(m.stop) < (m.stops as Array).size():
				train.ticks = SHIFT_TICKS
			else:
				_done(w, train)
				return
	_say(w, train, why)
	var ship: Dictionary = _tr()._ship(w, train)
	if not ship.is_empty():
		ship.reason = why


## One tick of one bay: its sides open, then a pallet, a vehicle or a soldier every `per` ticks, then they shut. "" or what it waits for.
static func _work(w: SimWorld, train: Dictionary, car: Dictionary, job: Dictionary, bay: String) -> String:
	var gone_by := int(job.total) - int(job.left)
	if String(job.what) != "goods" and int(job.done) < int(job.n) and gone_by + 1 >= C9.BAY_OPEN + (int(job.done) + 1) * int(job.per):
		var why := ""
		if String(job.dir) == "in":
			why = _board(w, train, car, job, bay)
		else:
			why = _get_off(w, train, car, String(job.what), bay)
		if why != "":
			return why
		job.done = mini(int(job.done) + 1, int(job.n))
	job.left = int(job.left) - 1
	if String(job.what) == "goods":
		job.done = clampi((gone_by + 1 - C9.BAY_OPEN) / int(job.per), 0, int(job.n))
		if String(job.dir) == "out" and int(job.left) == C9.BAY_OPEN:
			_put_goods(w, train, car)
	return ""


## Everything in the car goes into this bunker's Storage; what does not fit goes up to the surface (it stays in the side's ledger, as a carrier's does).
static func _put_goods(w: SimWorld, train: Dictionary, car: Dictionary) -> void:
	var goods: Dictionary = car.goods
	car.goods = {}
	var ship: Dictionary = _tr()._ship(w, train)
	if not ship.is_empty():
		ship.goods = _tr().goods_of(train)                         # first: what is on its way is no surface stock, and Storage takes in no more than that
		ship.delivered = bool(ship.get("delivered", false)) or (ship.goods as Dictionary).is_empty()
	for key in _rail().sorted(goods):
		var n: int = SimWorld.Network13.Stock13.put(w, w.entities[int(train.at)], String(key), int(goods[key]))
		if n > 0:
			train.mag.put[key] = int(train.mag.put.get(key, 0)) + n


## The unit of this id while it still waits for this train, on a floor or in the hall; {} = it no longer comes.
static func _coming(w: SimWorld, train: Dictionary, entrance: Dictionary, id: int) -> Dictionary:
	var unit := Floor11.find_unit(entrance, id)
	if unit.is_empty():
		var x := _actor(_mag().terminal(w, int(entrance.id)), id)
		return x.get("unit", {})
	return unit if _tr()._called(train, unit) else {}


static func _actor(T: Dictionary, unit_id: int) -> Dictionary:
	for xid in _rail().sorted(T.get("actors", {})):
		if int(T.actors[xid].get("unit", {}).get("id", -1)) == unit_id:
			return T.actors[xid]
	return {}


## The next vehicle or soldier comes aboard. "" = done (or it does not come: struck off), else what the bay waits for.
static func _board(w: SimWorld, train: Dictionary, car: Dictionary, job: Dictionary, bay: String) -> String:
	var entrance: Dictionary = w.entities[int(train.at)]
	var plan: Dictionary = train.mag.plan[int(job.car)]
	if String(job.what) == "people":
		return _sq().board(w, train, car, int(plan.people))
	if String(job.what) == "craft":
		return _mod().board(w, train, car, int(plan.crafts[int(job.done)]))
	if String(job.what) == "squad":
		var id := int(plan.squad[int(job.done)])
		if bool(_mag().terminal(w, int(train.at)).get("hall", false)):
			return _mag().Yard13.soldier_on(w, _mag().terminal(w, int(train.at)), train, car, id, bay)
		for unit in U.bunked_infantry(entrance):
			if int(unit.id) == id:
				entrance.understrike_infantry.erase(unit)
				for key in ["understrike_floor_id", "understrike_march"]:
					unit.erase(key)
				car.squad.append(unit)
				U._track(w, entrance)
				break
		return ""
	var id := int(plan.ids[int(job.done)])
	var unit := _coming(w, train, entrance, id)
	if not (train.job.ids as Array).has(id) or unit.is_empty():
		_tr()._drop(w, train, id, {})
		return ""
	var T: Dictionary = _mag().terminal(w, int(train.at))
	var floor := Floor11.floor_of(entrance, unit)
	var ready: bool = not floor.is_empty() and not floor.has("raid") and not SimWorld.Network13.Trips13._in_lift(entrance, id) and (floor.vehicles as Array).any(func(u): return is_same(u, unit))
	var x := _actor(T, id)
	if bool(T.get("hall", false)):
		ready = not x.is_empty() and String(x.get("at_bay", "")) == bay
	if not ready:
		if w.tick < int(train.job.limit):
			return "Waiting for the %s." % _rail().unit_name(unit)
		_tr()._drop(w, train, id, unit)
		w.emit("Mag13Held", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": int(train.at), "link_id": -1, "reason": "The %s did not reach its bay in time." % _rail().unit_name(unit)})
		return ""
	if x.is_empty():
		_rail().lift_off(floor, unit)
		U._track(w, entrance)
	else:
		T.actors.erase(int(x.id))
		unit.erase(_tr().BOARD_KEY)
	car.units.append(unit)
	return ""


## The next vehicle or soldier leaves the car. "" = done, else why it waits aboard.
static func _get_off(w: SimWorld, train: Dictionary, car: Dictionary, what: String, bay: String) -> String:
	var bunker := int(train.at)
	var entrance: Dictionary = w.entities[bunker]
	if what == "people":
		return _sq().get_off(w, train, car)
	if what == "craft":
		return _mod().unboard(w, train, car)
	if what == "squad":
		var soldier: Dictionary = car.squad.pop_front()
		if bool(_mag().terminal(w, bunker).get("hall", false)):
			_mag().Yard13.soldier_off(w, _mag().terminal(w, bunker), bay, soldier)
			return ""
		if not entrance.has("understrike_infantry"):
			entrance.understrike_infantry = []
		soldier.pos = entrance.pos
		entrance.understrike_infantry.append(soldier)
		U._track(w, entrance)
		return ""
	var unit: Dictionary = car.units[0]
	var T: Dictionary = _mag().terminal(w, bunker)
	if bool(T.get("hall", false)):
		if _rail().sorted(T.actors).any(func(id): return String(T.actors[id].get("at_bay", "")) == bay):
			return "Waiting for the bay to clear."
		car.units.remove_at(0)
		var xid := w._new_id()
		T.actors[xid] = {"id": xid, "kind": "vehicle", "unit": unit, "at_bay": bay, "way": [], "i": 0, "goal": "", "wait": "", "since": w.tick}
		return ""
	var hold: Dictionary = train.get("reserve", {})
	var floor: Dictionary = U._floor(entrance, int(hold.floor_id)) if int(hold.get("entrance", -1)) == bunker else {}
	if floor.is_empty() or floor.has("raid") or not U.sector_operational(floor):
		floor = _bay_floor(w, bunker, _rail().bays_of(unit), -1, unit)
	if floor.is_empty():
		return "The %s waits aboard: %s has no free vehicle bay." % [_rail().unit_name(unit), _name(w, bunker)]
	if not _rail().point_clear(floor, Floor11.lift_at(floor)):
		return "The %s waits aboard until the lift is clear." % _rail().unit_name(unit)
	car.units.remove_at(0)
	_rail().set_down(w, train, int(train.id), bunker, floor, unit, Floor11.lift_at(floor))
	return ""


## Every car is served.
static func _done(w: SimWorld, train: Dictionary) -> void:
	var m: Dictionary = train.mag
	var dir := String(m.dir)
	var put: Dictionary = m.get("put", {})
	for key in ["dir", "stops", "stop", "plan", "put"]:
		m.erase(key)
	var ship: Dictionary = _tr()._ship(w, train)
	if dir == "in":
		if _empty(train):
			_give_up(w, train, "%s had nothing left to load." % _name(w, int(train.at)))
			return
		if not ship.is_empty():
			ship.state = "moving"
			ship.reason = ""
			w.emit("Network13ShipmentLoaded", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "building_id": int(ship.from)})
		train.leg = "dest"
		_say(w, train, "")
		_wait(w, train)
		return
	if not ship.is_empty():
		w.emit("Network13ShipmentDelivered", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "building_id": int(ship.to), "goods": put})
		SimWorld.Network13.Freight13._close(w, ship)
	_say(w, train, "")
	_go_home(w, train)


## The job ends early. What is aboard stays there and comes off here, when this is where it came from or its home, else at home. Nothing is lost.
static func _give_up(w: SimWorld, train: Dictionary, reason: String) -> void:
	var ship: Dictionary = _tr()._ship(w, train)
	if not ship.is_empty():
		w.emit("Network13ShipmentFailed", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "reason": reason, "goods_lost": {}})
		SimWorld.Network13.Freight13._close(w, ship)
	_tr()._call_off_boarding(w, train)
	_shut_bays(w, train)
	var from := int(train.job.get("from", -1))
	_go_home(w, train)
	_say(w, train, reason)
	if not _empty(train) and from == int(train.at) and String(train.berth) != "BY" and _here_error(w, train) == "":
		_begin_unload(w, train)


## Its work at the platform stops where it is.
static func _shut_bays(w: SimWorld, train: Dictionary) -> void:
	for id in _rail().sorted(_mag().state(w).terminals):
		var bays: Dictionary = _mag().state(w).terminals[id].bays
		for key in bays:
			if int(bays[key].job.get("train", -1)) == int(train.id):
				bays[key].job = {}
	for key in ["dir", "stops", "stop", "plan", "put", "make"]:
		train.mag.erase(key)


## A vehicle was struck off its list (an order of the player's, its loss): the bays that wait for it at the other end are free, and with nobody left the train goes home.
## Trains13._drop counts soldiers aboard as vehicles, so the booking is counted again here.
static func _keep_list(w: SimWorld, train: Dictionary) -> void:
	if not train.job.has("ids") or String(train.leg) != "source":
		return
	var list: Array = train.job.ids
	if (w.tick + int(train.id)) % C4.RETRY_TICKS == 0 and String(train.state) != "loading" and not list.is_empty() and w.entities.has(int(train.job.from)):
		for id in list.duplicate():
			if _coming(w, train, w.entities[int(train.job.from)], int(id)).is_empty():
				_tr()._drop(w, train, int(id), {})
	if list.size() == int(train.job.known):
		return
	train.job.known = list.size()
	var hold: Dictionary = train.get("reserve", {})
	if not hold.is_empty():
		var need := 0
		for car in train.cars:
			for unit in car.units:
				need += _rail().bays_of(unit)
				list = list.filter(func(id): return int(id) != int(unit.id))
		for id in list:
			need += _rail().bays_of(_coming(w, train, w.entities[int(train.job.from)], int(id)))
		_rail().hold_bays(w, train, int(train.id), int(hold.entrance), int(hold.floor_id), need)
	if (train.job.ids as Array).is_empty() and train.job.goods.is_empty() and train.job.squad.is_empty() and String(train.state) == "wait" and _docked(train):
		_give_up(w, train, "No vehicle waits for it any more.")


# ---------------------------------------------------------------- hooks of the shared files
## Trains13.vehicles_of: vehicles and soldiers aboard. Riders, population, count_check and a destroyed train all go through it.
static func units_of(train: Dictionary) -> Array:
	var out: Array = []
	for car in train.cars:
		out.append_array(_mag().car_units(car))
	return out


## Trains13.damage: percent of a hit that does not get through (rail: its armoured cars). A maglev has none.
static func armour(_train: Dictionary) -> int:
	return 0


## Trains13.pose, for the drawing: rail's fields, then the speed (milli-tiles a tick), its berth, and in a terminal how far it is from it (tiles) in which throat.
static func pose(train: Dictionary) -> Dictionary:
	var m: Dictionary = train.get("mag", {})
	var block: Variant = m.get("block", [])
	return {"kind": "maglev", "v": int(m.get("v", 0)), "mag_berth": String(m.get("berth", "")), "phase": String(m.get("phase", "")), "way": float(int(m.get("way", 0))) / 1000.0,
		"side": String(block[0][1]) if block is Array and not block.is_empty() else ""}


## Trains13._forget, through Maglev13.forget_train: the berths are free already. Its throats and bays too.
static func forgotten(w: SimWorld, train: Dictionary) -> void:
	for id in _rail().sorted(_mag().state(w).terminals):
		var T: Dictionary = _mag().state(w).terminals[id]
		for side in T.get("throats", {}):
			if int(T.throats[side].train) == int(train.id):
				T.throats[side].train = -1
	_shut_bays(w, train)
	_sq().lost(w, train)
	_mod().train_lost(w, train)


## Maglev13.on_entrance_destroyed, before the terminal and the trains in it go: bookings and reserves (Maglev13.lose_terminal takes the homes).
static func on_bunker_lost(w: SimWorld, entrance: Dictionary, _killer: int) -> void:
	var bunker := int(entrance.id)
	for id in ids(w):
		var train := _train(w, id)
		if int(train.at) != bunker:
			_forget_place(train, bunker)
		if int(train.get("reserve", {}).get("entrance", -1)) == bunker:
			train.erase("reserve")                                 # the floor goes too


static func _forget_place(train: Dictionary, bunker: int) -> void:
	if train.mag.get("reserve") is Dictionary:
		train.mag.reserve.erase(bunker)
	if train.mag.get("block") is Array:
		train.mag.block = train.mag.block.filter(func(b): return int(b[0]) != bunker)


## power13: the rows of the running trains (C9.TRAIN_POWER, MagPlan13.power_halves) in this bunker.
static func power_rows(w: SimWorld, bunker: int) -> Array:
	var out: Array = []
	var T: Dictionary = _mag().terminal(w, bunker)
	if T.is_empty():
		return out
	for id in ids(w):
		var train := _train(w, id)
		if int(train.lk) < 0:
			continue
		var track: Dictionary = w.sys_state.rail13.tracks[int(train.lk)]
		if int(train.owner) != int(T.owner) or not bunker in [int(track.a), int(track.b)]:
			continue
		var i := 0 if int(track.a) == bunker else 1
		var half: int = MagPlan13.power_halves(C9.TRAIN_POWER)[0 if bunker == mini(int(track.a), int(track.b)) else 1]
		out.append({"cls": "life" if int(train.mag.prio) <= MagPlan13.RANKS.find("life") else "production", "load": half, "type": "maglev train", "floor_id": int(T.floor_id),
			"floor": Floor11.floor_index(w.entities[bunker], int(T.floor_id)) + 1, "ref": train.mag.pw[i]})
	return out


# ---------------------------------------------------------------- read side
## Maglev13.page "trains": fresh rows, this side's only. order_errors: "" for each button that would be taken.
static func rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for id in ids(w):
		var train := _train(w, id)
		if int(train.owner) != fid:
			continue
		var orders := {}
		for o in ["hold", "go", "recall", "scrap"]:
			orders[o] = order_error(w, {"train_id": int(id), "issuer": fid, "order": o})
		var goal := _goal(train) if String(train.leg) != "" else -1
		out.append({"id": int(id), "name": String(train.name), "cars": types(train), "state": String(train.state), "leg": String(train.leg), "at": int(train.at), "home": int(train.home), "to": goal,
			"at_name": _name(w, int(train.at)) if int(train.at) >= 0 else "", "home_name": _name(w, int(train.home)) if int(train.home) >= 0 else "", "to_name": _name(w, goal) if goal >= 0 else "",
			"goods": _tr().goods_of(train), "vehicles": units_of(train).map(func(u): return _rail().unit_name(u)), "load": train.cars.slice(1).map(func(c): return {"type": String(c.type),
				"goods": (c.goods as Dictionary).duplicate(), "vehicles": (c.units as Array).map(func(u): return _rail().unit_name(u)), "soldiers": (c.squad as Array).size(), "crafts": _mod().car_crafts(c).duplicate(), "residents": _sq().seats_taken(c)}), "residents": _sq().residents(train),
			"hp": int(train.hp), "max_hp": int(train.max_hp), "hold": bool(train.hold), "reason": String(train.reason), "pose": _tr().pose(w, train), "order_errors": orders})
	return out


# ---------------------------------------------------------------- books
## Broken rules of the trains in plain words, [] when all is well.
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	var trains: Dictionary = w.sys_state.rail13.trains
	var homes := {}
	var stands := {}
	for id in ids(w):
		var t: Dictionary = trains[id]
		var m: Dictionary = t.mag
		homes[int(t.home)] = int(homes.get(int(t.home), 0)) + 1
		if int(t.home) >= 0 and int(homes[int(t.home)]) > C9.TRAINS_HOME:
			errors.append("Terminal %d is home to more than %d trains." % [int(t.home), C9.TRAINS_HOME])
		if int(m.v) < 0 or int(m.v) > int(C9.SPEED.top) or (int(m.v) != 0 and _docked(t)):
			errors.append("Train %d stands or runs at %d." % [int(id), int(m.v)])
		if String(m.get("phase", "")) != "" and int(m.v) > 0 and (m.block as Array).is_empty():
			errors.append("Train %d runs in a throat of terminal %d that is not kept for it." % [int(id), int(t.at)])
		if int(t.at) >= 0:
			var place := "%d %s" % [int(t.at), t.berth]
			if stands.has(place) and String(m.get("phase", "")) == "":
				errors.append("Trains %d and %d stand on one track." % [int(id), int(stands[place])])
			if String(m.get("phase", "")) == "":
				stands[place] = int(id)
			if not m.has("to") and int(_mag().terminal(w, int(t.at)).get("berths", {}).get(t.berth, int(id))) != int(id):
				errors.append("Train %d stands on %s of terminal %d, which is another's." % [int(id), t.berth, int(t.at)])
		for i in range(1, t.cars.size()):
			var car: Dictionary = t.cars[i]
			if (car.units as Array).size() > int(C9.CARS[car.type].get("vehicles", 0)) or (car.squad as Array).size() > int(C9.CARS[car.type].get("soldiers", 0)) \
					or car.goods.keys().any(func(k): return not _car_for(String(k)).has(String(car.type))) or _mod().car_crafts(car).size() > int(C9.CARS[car.type].get("crafts", 0)) \
					or int(car.craft_id) != int((_mod().car_crafts(car) + [-1])[0]):
				errors.append("Train %d has a load in its %s that does not belong there." % [int(id), car.type])
		errors.append_array(_sq().check(w, t))
	for id in _rail().sorted(_mag().state(w).terminals):
		var T: Dictionary = _mag().state(w).terminals[id]
		for b in ["A1", "A2", "BY"]:
			var t: Dictionary = trains.get(int(T.berths[b]), {})
			if not t.is_empty() and not (int(t.at) == int(id) and [String(t.berth), String(t.mag.get("to", ""))].has(b)) and String((t.mag.reserve as Dictionary).get(int(id), "")) != b:
				errors.append("Terminal %d keeps %s for train %d, which does not come." % [int(id), b, int(t.id)])
		for side in T.get("throats", {}):
			var t: Dictionary = trains.get(int(T.throats[side].train), {})
			if int(T.throats[side].train) >= 0 and (t.is_empty() or not (t.mag.block as Array).any(func(x): return int(x[0]) == int(id) and String(x[1]) == side)):
				errors.append("Throat %s of terminal %d is held by train %d, which does not use it." % [side, int(id), int(T.throats[side].train)])
		for key in T.bays:
			var t: Dictionary = trains.get(int(T.bays[key].job.get("train", -1)), {})
			if not T.bays[key].job.is_empty() and (t.is_empty() or int(t.at) != int(id) or not String(t.state) in ["loading", "unloading"]):
				errors.append("Bay %s of terminal %d works for a train that is not there." % [key, int(id)])
	for lid in _rail().sorted(w.sys_state.rail13.tracks):
		var track: Dictionary = w.sys_state.rail13.tracks[lid]
		var t: Dictionary = trains.get(int(track.lock), {})
		if _mag().is_maglev(track) and not t.is_empty() and not (t.route as Array).any(func(l): return int(l) == int(lid)):
			errors.append("Link %d is locked by train %d, which does not use it." % [int(lid), int(t.id)])
	return errors
