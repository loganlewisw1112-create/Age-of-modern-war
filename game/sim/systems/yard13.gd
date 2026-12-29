extends RefCounted
## G13 slice 9 LOG-05d, the terminal hall: vehicles and soldiers between the main lift, the stairs and the bays, cranes and doors, transfer tables, the terminal lift (job S3; layout, ways
## and the rules that keep anybody from waiting for ever: yard_plan13). State: bays, tables, lanes, actors, lift of Maglev13's terminal record T. Trains and their bay work: mag_trains13.
##   T.hall true: this file brings units to the bays (Maglev13._finish sets it; without it a train takes them straight from the floors)   T.main_after: the main lift is left to others until then
##   T.actors[id] X {id, kind "vehicle" | "squad", unit {} (or units [soldiers]), at (place it stands in or left last), way [places], i, len, dist (milli-tiles of the leg), speed, goal, train, to_bay,
##      reserve? {entrance, floor_id, bays} (the bay it drives to, held like a train's: Rail13.hold_bays), deck (0 on its tray .. DECK on the car), at_bay (set while a train may take it, and by mag_trains13 for one that got off), rest (ticks on the stairs), ride {} | {id, to}, wait, since}
##   T.bays[b] and arm (0 at rest .. C9.BAY_OPEN at the car), shut (it shuts when its car is done)   T.tables[t].st "idle" | "to_siding" | "back" | "fetch" | "to_track", t: ticks left of this run
##   T.lift {at 0 hall | 1 surface, t (ticks above the hall), load, on}
## A unit is in ONE place: on its floor or in the main lift's cabin (Floor11's books; X.unit is empty then and X only keeps the landing), in X, in a car, or in w.entities.
## The main lift: called vehicles drive to their own floor's landing and join its queue (Floor11); the ride itself starts here, because this floor has no bays Floor11 could count: only with
## the landing LM free and a tray booked, so nobody comes down to a hall that has no place, and nobody at LM waits for one who is above.
## Events here (with owners): Mag13CarMoved {table, car, to}, Mag13Raised {unit_id}.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Content = preload("res://sim/content.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")
const P = preload("res://sim/systems/yard_plan13.gd")

const NOT_VALID := "This order is not valid."
const DECK := 20              # ticks a tray slides between lane and car (PROVISIONAL: C9.BAY_OPEN)
const SPEED := [80, 150]      # milli-tiles a tick, slowest and fastest in the hall: 24 to 43 km/h at 4 m a tile (PROVISIONAL)
const WALK := 60              # a soldier (PROVISIONAL)
const SQUAD := 8              # soldiers that walk together (Floor11.LIFT_INFANTRY)
const ASK := 10               # ticks between two tries for a goal: they search ways
const SQUADS_WALK := true    # soldiers walk from the stairs to the platform: on when mag_trains13 asks soldier_on / soldier_off
const STUCK := 600            # ticks after which one that waits for another in the hall is a fault (contract 7)
const CLEAR := "Waiting for the bay to clear."
const LANDING := "LM"
const LIFT := "LT"
const STAIRS := "stairs"
const BERTHS := ["A1", "A2"]


static func _mag() -> GDScript:
	return SimWorld.Network13.Maglev13


static func _rail() -> GDScript:
	return SimWorld.Network13.Rail13


static func _trains() -> GDScript:
	return SimWorld.Network13.Rail13.Trains13


static func _trips() -> GDScript:
	return SimWorld.Network13.Trips13


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _name(w: SimWorld, T: Dictionary) -> String:
	return _rail().name_of(w, int(T.bunker))


# ---------------------------------------------------------------- orders
## maglev13_bay / maglev13_table on this terminal; everything common is checked already.
static func command_error(w: SimWorld, cmd: Dictionary, T: Dictionary) -> String:
	if not _mag().MagModules13._ours(w, T):
		return _mag().MagModules13.NOT_YOURS
	if String(cmd.type) == "maglev13_bay":
		if _mag().held(w, T) != "":
			return _mag().held(w, T)
		return "" if T.bays.has(String(cmd.bay)) else "Choose a bay of this terminal."
	return table_error(w, T, String(cmd.table), cmd.car, String(cmd.to))


static func command(w: SimWorld, cmd: Dictionary, T: Dictionary) -> void:
	if String(cmd.type) == "maglev13_bay":
		var bay: Dictionary = T.bays[String(cmd.bay)]
		bay.erase("shut")
		if bool(cmd.open) or bay.job.is_empty():
			bay.open = bool(cmd.open)
		else:
			bay.shut = true
	else:
		_start_table(w, T, String(cmd.table), int(cmd.car), String(cmd.to))


## What the bay's button says beside its state; "" = nothing.
static func bay_note(T: Dictionary, bay: String) -> String:
	return "A car is being served: the bay shuts when it is done." if bool(T.bays.get(bay, {}).get("shut", false)) else ""


## The train that stands on this track, {} = none, or one that is on its way in or out.
static func _standing(w: SimWorld, T: Dictionary, track: String) -> Dictionary:
	var train: Dictionary = w.sys_state.rail13.trains.get(int(T.berths[track]), {})
	return train if not train.is_empty() and int(train.at) == int(T.bunker) and String(train.berth) == track and String(train.mag.get("phase", "")) == "" else {}


## `car`: its number behind the nose (to "siding"), or on the siding (to "track"), from 0.
static func table_error(w: SimWorld, T: Dictionary, table: String, car: Variant, to: String) -> String:
	if not typeof(car) in [TYPE_INT, TYPE_FLOAT] or float(car) != floorf(float(car)) or float(car) < 0.0 or float(car) > 99.0 or not to in ["siding", "track"]:
		return NOT_VALID
	if not T.tables.has(table):
		return "Choose table T1 or T2."
	var why: String = _mag().shut(w, T)
	if why == "":
		why = _mag().power_error(w, T)
	if why != "":
		return why
	var info := P.table(table)
	var tab: Dictionary = T.tables[table]
	if String(tab.st) != "idle":
		return "Table %s is moving: wait until it stands." % table
	var train := _standing(w, T, info.track)
	if train.is_empty() and int(T.berths[info.track]) >= 0:
		return "A train is coming in on this track."
	if not train.is_empty() and (String(train.state) != "idle" or not train.job.is_empty()):
		return "%s is at work: wait until it is done." % train.name
	var types: Array = [] if train.is_empty() else (train.cars as Array).slice(1).map(func(c): return String(c.type))
	var side: Array = T.siding[info.siding]
	if to == "siding":
		if train.is_empty():
			return "No train stands on track %s." % info.track
		if int(car) >= types.size():
			return "Choose a car of the train on track %s." % info.track
		if side.size() >= C9.SIDING_MAX:
			return "The siding is full."
		if types.size() < 2:
			return "A train needs one to six cars."
		return "" if _car_empty(train.cars[int(car) + 1]) else "Unload this car first."
	if int(car) >= side.size():
		return "Choose a car on siding %s." % info.siding
	return "" if train.is_empty() else _join_error(types, side[int(car)])


static func _join_error(types: Array, car: Dictionary) -> String:
	if types.size() >= C9.CARS_MAX:
		return "This train already has six cars."
	return "A train takes one aircraft car: only one bay has the crane." if MagPlan13.make_error(types + [String(car.type)], C9.CARS_MAX) == "air" else ""


static func _car_empty(car: Dictionary) -> bool:
	return car.goods.is_empty() and car.units.is_empty() and car.squad.is_empty() and car.people.is_empty() and int(car.craft_id) < 0


# ---------------------------------------------------------------- tick
## Maglev13.tick, each terminal in bunker order.
static func step(w: SimWorld, T: Dictionary) -> void:
	if not _still(w, T):
		_move(w, T)


static func _move(w: SimWorld, T: Dictionary) -> void:
	var shut: String = _mag().shut(w, T)
	var dark: String = shut if shut != "" else _mag().power_error(w, T)
	_tick_bays(w, T, dark)
	_tick_tables(w, T, dark)
	if not bool(T.get("hall", false)):
		return
	var calls := _calls(w, T)
	if T.actors.is_empty() and T.lanes.is_empty() and calls.is_empty():
		_tick_lift(w, T, dark)
		return
	for block in _sorted(T.lanes):                                 # whoever a train took aboard is out of the hall
		if not T.actors.has(int(T.lanes[block])):
			T.lanes.erase(block)
	for id in _sorted(T.actors):
		var x: Dictionary = T.actors[id]
		if not x.has("at"):
			_adopt(w, T, x)
		if not x.get("ride", {}).is_empty():
			_tick_ride(w, T, x, dark)
	for id in _sorted(T.actors):
		_tick_actor(w, T, T.actors[id], calls, shut, dark)
	if dark == "":
		_fetch(w, T, calls)
	_hold_bays(w, T)
	_tick_lift(w, T, dark)


## Nothing moves or waits in this hall, and no train loads here: none of the steps below would change anything (slice 9 NET-06: most halls, most of the time).
static func _still(w: SimWorld, T: Dictionary) -> bool:
	if not T.actors.is_empty() or not T.lanes.is_empty() or int(T.lift.load) != -1 or int(T.lift.t) > 0:
		return false
	for b in T.bays:
		var bay: Dictionary = T.bays[b]
		if not bay.job.is_empty() or int(bay.get("arm", 0)) != 0 or bay.has("shut"):
			return false
	for t in T.tables:
		if String(T.tables[t].st) != "idle":
			return false
	for track in BERTHS:
		if String(w.sys_state.rail13.trains.get(int(T.berths[track]), {}).get("state", "")) == "loading":
			return false
	return true


## Bays: a shut order that waited for its car, the arm or doors, and the cranes of a bunker where nobody lives any more.
static func _tick_bays(w: SimWorld, T: Dictionary, dark: String) -> void:
	for b in T.bays:
		var bay: Dictionary = T.bays[b]
		var idle: bool = bay.job.is_empty()
		if idle and bay.has("shut"):
			bay.erase("shut")
			bay.open = false
		var arm := int(bay.get("arm", 0))
		if dark != "" or idle and arm == 0:
			continue
		var to: int = 0 if idle else C9.BAY_OPEN
		if arm != to:
			bay.arm = arm + signi(to - arm)
		if not idle and String(bay.job.what) == "goods" and w.tick % 2 == 0 and int(bay.job.left) < int(bay.job.total) and crew_note(w, T) != "":
			bay.job.left = int(bay.job.left) + 1                   # every second tick does nothing


## Without residents the cranes run by themselves, at half their pace. "" = somebody lives there, or this match has no residents.
static func crew_note(w: SimWorld, T: Dictionary) -> String:
	if not SimWorld.People13.on(w):
		return ""
	var rec: Dictionary = SimWorld.People13.record(w, int(T.bunker))
	return "Nobody is left in %s: its cranes work at half speed." % _name(w, T) if not rec.is_empty() and SimWorld.People13.Xeno.place_total(rec) == 0 else ""


## What the loading trains here wait for at this stop: {unit id: [bay, train id]}, bays from the far end of each row first. Vehicles and soldiers.
static func _calls(w: SimWorld, T: Dictionary) -> Dictionary:
	var out := {}
	for track in BERTHS:
		var train := _standing(w, T, track)
		if train.is_empty() or String(train.state) != "loading" or not train.mag.has("plan") or not train.mag.has("stops") or int(train.mag.stop) >= (train.mag.stops as Array).size():
			continue
		var serve: Array = (train.mag.stops[int(train.mag.stop)].serve as Array).duplicate()
		serve.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
		for q in serve:
			var plan: Dictionary = train.mag.plan[int(q[0])]
			for id in plan.ids:
				if (train.job.ids as Array).has(id):
					out[int(id)] = ["%s:%d" % [track, int(q[1])], int(train.id)]
			for id in plan.squad:
				out[int(id)] = ["%s:%d" % [track, int(q[1])], int(train.id)]
	return out


# ---------------------------------------------------------------- who is in the hall
static func _actor(w: SimWorld, T: Dictionary, kind: String, at: String) -> Dictionary:
	var id := w._new_id()
	T.actors[id] = {"id": id, "kind": kind, "unit": {}, "units": [], "at": at, "way": [], "i": 0, "len": 0, "dist": 0, "speed": WALK, "goal": "", "train": -1, "to_bay": "", "deck": 0,
		"at_bay": "", "rest": 0, "ride": {}, "wait": "", "since": w.tick}
	var block := String(P.place(at).block)
	if block != "":
		T.lanes[block] = id
	return T.actors[id]


static func pace(unit: Dictionary) -> int:
	return clampi(int(float(Content.unit(String(unit.def)).get("speed", 2.0)) * 50.0), SPEED[0], SPEED[1])


static func _long(unit: Dictionary) -> bool:   # longer than a tray: it needs both of its bay
	return _mag().MagTrains13.size_of(unit)[0] > int(C9.CARRIER.tray)


## A free outer tray for one that gets off, "" = none. The one with the shortest way out first; beside a long vehicle nobody finds room.
static func _out_tray(T: Dictionary, bay: String, unit: Dictionary) -> String:
	var trays := P.trays(bay, "out")
	var taken := trays.filter(func(n): return T.lanes.has(P.place(n).block))
	if not taken.is_empty() and (taken.size() == trays.size() or _long(unit) or taken.any(func(n): return _long(T.actors.get(int(T.lanes[P.place(n).block]), {}).get("unit", {})))):
		return ""
	var best := ""
	for n in trays:
		if not taken.has(n) and (best == "" or _trays_before(n) < _trays_before(best)):
			best = n
	return best


static func _trays_before(tray: String) -> int:
	for way in P.ways():
		if way[0] == tray:
			return P.need(way[0], way[1]).filter(func(n): return P.block_kind(n) == "tray").size()
	return 0


## mag_trains13 let a vehicle off: it stands on the car's deck and its tray takes it to the lane. _hold_bays keeps the next one aboard until there is a tray for it.
static func _adopt(w: SimWorld, T: Dictionary, x: Dictionary) -> void:
	var tray := _out_tray(T, String(x.at_bay), x.unit)
	if tray == "":
		return
	x.merge({"units": [], "at": tray, "len": 0, "dist": 0, "speed": pace(x.unit), "train": -1, "to_bay": "", "deck": DECK, "rest": 0, "ride": {}})
	_take_over(w, T, x, w.sys_state.rail13.trains.get(int(T.bays[String(x.at_bay)].job.get("train", -1)), {}))
	x.at_bay = ""
	x.since = w.tick
	T.lanes[P.place(tray).block] = int(x.id)
	x.unit.erase(_trains().BOARD_KEY)


static func _hold_bays(w: SimWorld, T: Dictionary) -> void:
	for b in T.bays:
		var bay: Dictionary = T.bays[b]
		var job: Dictionary = bay.job
		var full := false
		if String(job.get("what", "")) == "vehicle" and String(job.dir) == "out" and int(job.done) < int(job.n):
			var aboard: Array = w.sys_state.rail13.trains.get(int(job.train), {}).get("cars", [])
			var units: Array = aboard[int(job.car) + 1].units if int(job.car) + 1 < aboard.size() else []
			full = not units.is_empty() and _out_tray(T, b, units[0]) == ""
		if full:
			bay.hold = CLEAR
		elif String(bay.hold) == CLEAR:
			bay.hold = ""


# ---------------------------------------------------------------- moving
## Vehicles under way {id: [goal, place]}, for P.book_error. One on the landing counts: it holds a block of the ring.
static func _booked(T: Dictionary) -> Dictionary:
	var out := {}
	for id in T.actors:
		var x: Dictionary = T.actors[id]
		if String(x.kind) == "vehicle" and x.has("at") and (String(x.goal) != "" or String(x.at) == LANDING):
			out[id] = [String(x.goal) if String(x.goal) != "" else LANDING, String(x.at)]
	return out


## Books a goal and its way; the reason stands in x.wait when it may not go yet.
static func _set_goal(T: Dictionary, x: Dictionary, to: String) -> bool:
	var kind := "s" if String(x.kind) == "squad" else "v"
	match P.book_error(T.lanes, _booked(T), int(x.id), String(x.at), to, kind):
		"full":
			x.wait = "Waiting: seven vehicles are under way in the hall."
		"taken":
			x.wait = "Waiting for a free place ahead."
		"no_way":
			x.wait = "No way leads there."
		_:
			x.goal = to
			x.way = P.route(String(x.at), to, kind).nodes
			x.i = 0
			x.len = 0
			x.dist = 0
			x.wait = ""
			return true
	return false


static func _drive(w: SimWorld, T: Dictionary, x: Dictionary) -> void:
	if int(x.len) == 0:
		var a := String(x.way[int(x.i)])
		var b := String(x.way[int(x.i) + 1])
		var by := P.blocked_by(T.lanes, int(x.id), a, b)
		if by >= 0:
			x.wait = "Waiting for the %s to pass." % _who(T, by)
			var line := _behind(T, x)
			if not line.is_empty() and not line.has(-1) and int(T.actors[line[-1]].get("len", 0)) == 0:
				x.since = int(x.since) + 1                             # the first of the line stands for something outside the lanes (a lift, a bay, its car) and says so
			return
		P.take(T.lanes, int(x.id), a, b)
		x.len = maxi(1, P.length(a, b))
		x.dist = 0
		x.wait = ""
	x.since = w.tick
	x.dist = int(x.dist) + int(x.speed)
	if int(x.dist) < int(x.len):
		return
	x.i = int(x.i) + 1
	x.len = 0
	x.dist = 0
	x.at = String(x.way[int(x.i)])
	P.arrive(T.lanes, int(x.id), String(x.at))
	if String(x.at) == String(x.goal):
		x.goal = ""
		x.way = []
		x.i = 0


static func _who(T: Dictionary, id: int) -> String:
	var x: Dictionary = T.actors.get(id, {})
	return "soldiers" if String(x.get("kind", "")) == "squad" else _rail().unit_name(x.unit) if not (x.get("unit", {}) as Dictionary).is_empty() else "one ahead"


static func _tick_actor(w: SimWorld, T: Dictionary, x: Dictionary, calls: Dictionary, shut: String, dark: String) -> void:
	if not x.has("at"):
		x.wait = CLEAR
		return
	if not (x.ride as Dictionary).is_empty():
		return
	if shut != "":
		x.wait = shut
		x.since = int(x.since) + 1                                 # everybody stands: that is no waiting for one another
		return
	if int(x.rest) > 0:
		x.rest = int(x.rest) - 1
		x.since = w.tick
		return
	if String(x.at) == LANDING and int(x.len) == 0 and int(x.train) >= 0 and not calls.has(int(x.unit.id)):
		x.goal = ""                                                # called off before it left the landing: it goes up again
	if String(x.goal) != "":
		_drive(w, T, x)
	elif String(x.kind) == "squad":
		_squad(w, T, x, calls)
	else:
		_vehicle(w, T, x, calls, dark)
		if String(x.goal) != "":
			x.since = w.tick                                           # it sets off now: what it waited for before was no waiting in the lanes


## A vehicle that stands: on a tray, on the landing or on the terminal lift.
static func _vehicle(w: SimWorld, T: Dictionary, x: Dictionary, calls: Dictionary, dark: String) -> void:
	if _mag().MagModules13.errand(w, T, x, dark):                  # LOG-05e: storage or service point
		return
	var call: Array = calls.get(int(x.unit.id), [])
	var wanted := not call.is_empty() and String(call[0]) == String(x.to_bay) and int(call[1]) == int(x.train)
	if String(x.at).contains(":"):
		var to := DECK if wanted and _serving(T, x) else 0
		if int(x.deck) != to:
			if dark != "":
				x.wait = dark
				return
			x.deck = int(x.deck) + signi(to - int(x.deck))
			x.since = w.tick
			x.wait = ""
		x.at_bay = String(x.to_bay) if wanted and int(x.deck) == DECK else ""
		if wanted or int(x.deck) > 0:
			if wanted and to == 0:
				x.wait = "Waiting for its car."
			elif wanted and int(x.deck) == DECK:
				var why := String(T.bays[String(x.to_bay)].job.get("pause", ""))   # the car waits for another one, or its bay is shut
				x.wait = why if why != "" else "On the car's deck: it rolls in when its turn comes."
			return
	if String(x.at) == LIFT:
		return                                                     # _tick_lift
	if int(x.train) >= 0:                                          # its train is gone or does not take it
		x.train = -1
		x.to_bay = ""
	x.unit.erase(_trains().BOARD_KEY)
	if String(x.at) == LANDING and dark == "" and _go_up(w, T, x):
		return
	if (w.tick + int(x.id)) % ASK != 0:
		return
	if _book_bay(w, T, x):
		if String(x.at) != LANDING:
			_set_goal(T, x, LANDING)
		else:
			x.wait = dark if dark != "" else "Waiting for the main lift."
	elif _mag().MagModules13.take_in(w, T, x):
		pass                                                       # LOG-05e: a cell of the storage module
	elif not bool(T.lift.on) or int(T.lift.t) > 0 or int(T.lift.load) >= 0:
		x.wait = "%s has no free vehicle bay: it waits for the terminal lift." % _name(w, T)
	else:
		_set_goal(T, x, LIFT)


## Its bay's doors are open for its train.
static func _serving(T: Dictionary, x: Dictionary) -> bool:
	var bay: Dictionary = T.bays[String(x.to_bay)]
	var job: Dictionary = bay.job
	return not job.is_empty() and int(job.train) == int(x.train) and String(job.dir) == "in" and bool(bay.open) and String(bay.hold) == "" and int(job.total) - int(job.left) >= C9.BAY_OPEN


## This vehicle of the hall holds a bay in its bunker: the one it has, else on the first floor with room, each vehicle for itself (they need no common floor). False = no floor has room.
static func _book_bay(w: SimWorld, T: Dictionary, x: Dictionary) -> bool:
	if not (x.get("reserve", {}) as Dictionary).is_empty():
		if _takes_in(U._floor(w.entities[int(T.bunker)], int(x.reserve.floor_id))):
			return true
		_rail().free_bays(w, x, int(x.id))                             # raided or wrecked since
	var floor := _floor_for(w, T, x.unit, {}, -1)
	if floor.is_empty():
		return false
	_rail().hold_bays(w, x, int(x.id), int(T.bunker), int(floor.id), int(_rail().bays_of(x.unit)))
	return true


## It gets off: the bays its train held for it are its own from now on.
static func _take_over(w: SimWorld, T: Dictionary, x: Dictionary, train: Dictionary) -> void:
	var hold: Dictionary = train.get("reserve", {})
	var bays := int(_rail().bays_of(x.unit))
	if int(hold.get("entrance", -1)) == int(T.bunker) and int(hold.bays) >= bays:
		_rail().hold_bays(w, train, int(train.id), int(T.bunker), int(hold.floor_id), int(hold.bays) - bays)
		_rail().hold_bays(w, x, int(x.id), int(T.bunker), int(hold.floor_id), bays)
	_book_bay(w, T, x)


## Rail13.add_holds (Network13.count_check): the bays held for vehicles in the halls.
static func add_holds(w: SimWorld, by_floor: Dictionary) -> void:
	for id in w.sys_state.get("maglev13", {}).get("terminals", {}):
		for x in w.sys_state.maglev13.terminals[id].actors.values():
			var hold: Dictionary = x.get("reserve", {})
			if not hold.is_empty():
				by_floor[int(hold.floor_id)] = int(by_floor.get(int(hold.floor_id), 0)) + int(hold.bays)


## The terminal is gone, and everybody in its hall: nobody comes for these bays.
static func forget(w: SimWorld, T: Dictionary) -> void:
	for id in _sorted(T.actors):
		_rail().free_bays(w, T.actors[id], int(id))


static func _takes_in(floor: Dictionary) -> bool:
	return not floor.is_empty() and not floor.has("raid") and U.sector_operational(floor)


## mag_trains13: every one of these vehicles finds a bay in this bunker, each on any floor. The bays that train `skip` holds count as free.
static func room_for(w: SimWorld, T: Dictionary, units: Array, skip: int) -> bool:
	var promised := {}
	var list := units.duplicate()
	list.sort_custom(func(a, b): return [-int(_rail().bays_of(a)), int(a.id)] < [-int(_rail().bays_of(b)), int(b.id)])   # the long ones first
	for unit in list:
		var floor := _floor_for(w, T, unit, promised, skip)
		if floor.is_empty():
			return false
		promised[int(floor.id)] = int(promised.get(int(floor.id), 0)) + int(_rail().bays_of(unit))
	return true


## Trips13._pick_bay for one vehicle, beside the bays `promised` to others {floor id: bays}: a damaged one to a workshop first. {} = no floor has room.
static func _floor_for(w: SimWorld, T: Dictionary, unit: Dictionary, promised: Dictionary, skip: int) -> Dictionary:
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var order: Array = [SimWorld.FullFloor13.repair_target(entrance, unit)]
	order.append_array(entrance.understrike_floors)
	for floor in order:
		if _takes_in(floor) and SimWorld.FullFloor13.fits(floor, int(_rail().bays_of(unit)) + int(promised.get(int(floor.id), 0)) + int(_trips()._riding_to(entrance, floor)), {}, skip):
			return floor
	return {}


# ---------------------------------------------------------------- the main lift
static func _cabin_free(w: SimWorld, T: Dictionary, entrance: Dictionary) -> bool:
	return w.tick >= int(T.get("main_after", 0)) and not Floor11.lift_busy(entrance)


## One ride with the cabin's own record: Floor11 counts it down, holds it without power and sets the vehicle down on a clear spot. Others in its queue get their turn before the next one.
static func _start_ride(w: SimWorld, T: Dictionary, entrance: Dictionary, x: Dictionary, unit: Dictionary, from: int, to: int) -> void:
	Floor11._dequeue(entrance, int(unit.id))
	var ticks: int = Floor11.TRANSFER_TICKS * maxi(1, absi(Floor11.floor_index(entrance, to) - Floor11.floor_index(entrance, from)))
	entrance.understrike_transfer = {"unit_ids": [int(unit.id)], "from": from, "to": to, "ticks": ticks, "total": ticks}
	T.main_after = w.tick + ticks + (entrance.get("understrike_transfer_queue", []) as Array).size() + 2
	x.ride = {"id": int(unit.id), "to": to}
	x.wait = ""
	x.since = w.tick
	U._track(w, entrance)


## From the landing to a floor with a free bay. False while the cabin is away or no floor has room.
static func _go_up(w: SimWorld, T: Dictionary, x: Dictionary) -> bool:
	var entrance: Dictionary = w.entities[int(T.bunker)]
	if not _cabin_free(w, T, entrance):
		return false
	if not _book_bay(w, T, x):
		return false
	var to := U._floor(entrance, int(x.reserve.floor_id))
	if not _landing_free(w, entrance, to):
		return false
	_rail().free_bays(w, x, int(x.id))                                 # from here on its order to that floor keeps the bay
	var here: Dictionary = _mag().floor_of(w, T)
	var unit: Dictionary = x.unit
	x.unit = {}
	unit.ufp = Floor11.lift_at(here)
	unit.ufloor = int(here.id)
	if not here.has("vehicles"):
		here.vehicles = []
	here.vehicles.append(unit)
	_trips()._park_order(int(to.id), unit, _trips()._bay_there(w, to, unit))
	unit.uorder.phase = "lift"
	_start_ride(w, T, entrance, x, unit, int(here.id), int(to.id))
	return true


## Nobody stands at that floor's landing. One this hall has called there goes back to a bay first: it waits for the cabin, which could not set anybody down beside it.
## So does one that stands there with no order at all: called for a train or into the hall while it drove off the landing, it would wait for the lift that waits for it.
static func _landing_free(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> bool:
	for unit in floor.get("vehicles", []):
		var order: Dictionary = unit.get("uorder", {})
		if order.has(_trains().BOARD_KEY) or order.is_empty() and not _rail().point_clear({"id": floor.id, "vehicles": [unit]}, Floor11.lift_at(floor)):
			Floor11._dequeue(entrance, int(unit.id))
			unit.erase("uorder")
			_trips().clear_landing(w, entrance, floor, unit)
	return _rail().point_clear(floor, Floor11.lift_at(floor))


## The cabin has set it down: here it is the hall's from now on; on any other floor the hall forgets it.
static func _tick_ride(w: SimWorld, T: Dictionary, x: Dictionary, dark: String) -> void:
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var unit := Floor11.find_unit(entrance, int(x.ride.id))
	if not unit.is_empty() and Floor11.in_cabin(entrance, int(unit.id)):
		x.wait = dark
		if dark == "":
			x.since = w.tick
		return
	var floor := Floor11.floor_of(entrance, unit) if not unit.is_empty() else {}
	if floor.is_empty() or int(floor.id) != int(T.floor_id):
		T.actors.erase(int(x.id))
		P.leave(T.lanes, int(x.id))
		return
	floor.vehicles.erase(unit)
	for key in ["uorder", "ufp", "ufloor"]:
		unit.erase(key)
	x.unit = unit
	x.speed = pace(unit)
	x.ride = {}
	x.wait = ""
	x.since = w.tick


## Called vehicles come to the main lift and ride down as soon as a tray and the landing are theirs; soldiers come down the stairs. While something moves for a train its time does not run.
static func _fetch(w: SimWorld, T: Dictionary, calls: Dictionary) -> void:
	if calls.is_empty():
		return
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var up_first: bool = T.actors.values().any(func(x): return String(x.kind) == "vehicle" and int(x.get("train", -1)) < 0 and LANDING in [String(x.goal), String(x.get("at", ""))])
	var riding: bool = int(entrance.get("understrike_transfer", {}).get("ticks", 0)) > 0
	var moved := {}
	for xid in T.actors:
		var x: Dictionary = T.actors[xid]
		if int(x.get("train", -1)) >= 0 and int(x.since) == w.tick:
			moved[int(x.train)] = true
	var men := {}
	for id in calls:
		var unit := Floor11.find_unit(entrance, int(id))
		if unit.is_empty():
			continue
		var train := int(calls[id][1])
		if not Floor11.is_vehicle(entrance, unit):
			var key := "%s %d" % [calls[id][0], Floor11.floor_index(entrance, U.infantry_floor(entrance, unit))]
			if SQUADS_WALK and _mag().Squads13.way_error(entrance, U.infantry_floor(entrance, unit), int(T.floor_id)) == "" and not unit.has("understrike_march") and not unit.has("ustair") and not _trips()._in_lift(entrance, int(id)) and (men.get(key, []) as Array).size() < SQUAD:
				men[key] = men.get(key, []) + [unit]
			continue
		if int(unit.get(_trains().BOARD_KEY, -1)) != train or Floor11.in_cabin(entrance, int(id)):
			continue
		var order: Dictionary = unit.get("uorder", {})
		if order.is_empty() and up_first:
			moved[train] = true                                    # one from the hall takes the lift first
		elif order.is_empty():
			unit.uorder = {"type": "move", "floor_id": int(T.floor_id), "target": Floor11.lift_at(_mag().floor_of(w, T)), "path": [], "phase": "plan", _trains().BOARD_KEY: train}
			U._track(w, entrance)
			moved[train] = true
		elif String(order.get("phase", "")) != "lift":
			if String(order.get("phase", "")) in ["plan", "exit", "final"] and String(order.get("wait13", "")) == "":
				moved[train] = true
		elif order.has(_trains().BOARD_KEY) and _come_down(w, T, entrance, unit, calls[id]) or riding:
			moved[train] = true
	for key in men:
		_walk_down(w, T, entrance, men[key], calls[int(men[key][0].id)])
		moved[int(calls[int(men[key][0].id)][1])] = true
	for train in moved:
		var job: Dictionary = w.sys_state.rail13.trains.get(train, {}).get("job", {})
		if job.has("limit"):
			job.limit = int(job.limit) + 1


static func _come_down(w: SimWorld, T: Dictionary, entrance: Dictionary, unit: Dictionary, call: Array) -> bool:
	if T.lanes.has(LANDING) or not _cabin_free(w, T, entrance) or not Floor11.waiting_for_lift(entrance, int(unit.id)):
		return false
	var trays := P.trays(String(call[0]), "in")
	trays.sort_custom(func(a, b): return P.goal_blocks(a).size() > P.goal_blocks(b).size())   # the far tray first
	if _long(unit) and trays.any(func(n): return T.lanes.has(P.place(n).block)):
		return false
	var booked := _booked(T)
	for tray in trays:
		if P.book_error(T.lanes, booked, -1, LANDING, tray) == "":
			var x := _actor(w, T, "vehicle", LANDING)
			x.train = int(call[1])
			x.to_bay = String(call[0])
			x.speed = pace(unit)
			_set_goal(T, x, tray)
			_start_ride(w, T, entrance, x, unit, int(Floor11.floor_of(entrance, unit).id), int(T.floor_id))
			return true
	return false


# ---------------------------------------------------------------- soldiers
static func _walk_down(w: SimWorld, T: Dictionary, entrance: Dictionary, units: Array, call: Array) -> void:
	var x := _actor(w, T, "squad", STAIRS)
	x.train = int(call[1])
	x.to_bay = String(call[0])
	x.rest = U.INFANTRY_STAIR_TICKS * maxi(1, Floor11.floor_index(entrance, int(T.floor_id)) - Floor11.floor_index(entrance, U.infantry_floor(entrance, units[0])))
	for unit in units:
		entrance.understrike_infantry.erase(unit)
		for key in ["understrike_floor_id", "uorder", "ufp", "ufloor"]:
			unit.erase(key)
		x.units.append(unit)
	U._track(w, entrance)


## Soldiers that stand: at the foot of the stairs or at the platform doors of their bay.
static func _squad(w: SimWorld, T: Dictionary, x: Dictionary, calls: Dictionary) -> void:
	var wanted: bool = int(x.train) >= 0 and x.units.any(func(u): return calls.has(int(u.id)) and int(calls[int(u.id)][1]) == int(x.train) and String(calls[int(u.id)][0]) == String(x.to_bay))
	if wanted:
		if String(x.at) == STAIRS:
			_set_goal(T, x, String(x.to_bay))
		else:
			x.at_bay = String(x.to_bay)
			x.wait = "Waiting for its car."
		return
	x.at_bay = ""
	x.train = -1
	if String(x.at) == STAIRS:
		var entrance: Dictionary = w.entities[int(T.bunker)]
		if not entrance.has("understrike_infantry"):
			entrance.understrike_infantry = []
		var beds := U.infantry_floor(entrance, {})
		for unit in x.units:
			if _mag().Squads13.way_error(entrance, int(T.floor_id), beds) != "":
				unit.understrike_floor_id = int(T.floor_id)            # no way up now: they stay on this floor
			unit.pos = entrance.pos
			entrance.understrike_infantry.append(unit)
		U._track(w, entrance)
		T.actors.erase(int(x.id))
		return
	var job: Dictionary = T.bays[String(x.at)].job
	if x.units.size() >= SQUAD or String(job.get("what", "")) != "squad" or String(job.dir) != "out" or int(job.done) >= int(job.n):
		_set_goal(T, x, STAIRS)


## mag_trains13._board: this soldier comes aboard from the platform. "" = aboard, or struck off; else what the bay waits for.
static func soldier_on(w: SimWorld, T: Dictionary, train: Dictionary, car: Dictionary, id: int, bay: String) -> String:
	for xid in _sorted(T.actors):
		var x: Dictionary = T.actors[xid]
		for unit in x.get("units", []):
			if int(unit.id) != id:
				continue
			if String(x.at_bay) != bay:
				return _late(w, train, id)
			x.units.erase(unit)
			car.squad.append(unit)
			if x.units.is_empty():
				T.actors.erase(xid)
			return ""
	for unit in U.bunked_infantry(w.entities[int(T.bunker)]):
		if int(unit.id) == id:
			return _late(w, train, id)
	return ""


static func _late(w: SimWorld, train: Dictionary, id: int) -> String:
	if w.tick < int(train.job.limit):
		return "Waiting for the soldiers."
	train.job.squad.erase(id)
	return ""


## mag_trains13._get_off: a soldier steps onto the platform; they walk to the stairs together.
static func soldier_off(w: SimWorld, T: Dictionary, bay: String, unit: Dictionary) -> void:
	for xid in _sorted(T.actors):
		var x: Dictionary = T.actors[xid]
		if String(x.kind) == "squad" and int(x.train) < 0 and String(x.at) == bay and String(x.goal) == "" and x.units.size() < SQUAD:
			x.units.append(unit)
			return
	_actor(w, T, "squad", bay).units.append(unit)


# ---------------------------------------------------------------- the terminal lift
static func _rise_ticks(w: SimWorld, T: Dictionary) -> int:
	return C4.LIFT_FLOOR_TICKS * (Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id)) + 1)


## Up to the surface with a vehicle that found no bay, and down again empty.
static func _tick_lift(w: SimWorld, T: Dictionary, dark: String) -> void:
	var L: Dictionary = T.lift
	var x: Dictionary = T.actors.get(int(L.load), {})
	if x.is_empty():
		L.load = -1
		if int(L.t) > 0:
			if dark == "":
				L.t = int(L.t) - 1
				L.at = 0
			return
		var id := int(T.lanes.get(LIFT, -1))
		if id < 0 or not T.actors.has(id) or String(T.actors[id].at) != LIFT:
			return
		x = T.actors[id]
		if dark != "" or not bool(L.on):
			x.wait = dark if dark != "" else "The terminal lift is switched off."
			return
		L.load = id
	if dark != "":
		x.wait = dark
		return
	if int(L.t) < _rise_ticks(w, T):
		L.t = int(L.t) + 1
		x.since = w.tick
		x.wait = ""
		return
	L.at = 1
	if (w.tick + int(x.id)) % ASK != 0:
		return
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var points: Array = _rail().Lift13._exits(w, entrance)
	if points.is_empty():
		x.wait = "The ground round the entrance is blocked."
		return
	var unit: Dictionary = x.unit
	T.actors.erase(int(x.id))
	P.leave(T.lanes, int(x.id))
	L.load = -1
	U._return_vehicles(w, [unit], points.slice(0, 1))
	unit.order = {"type": "idle"}
	_rail().Lift13._drive_off(w, entrance, [unit], points)
	w.emit("Mag13Raised", {"owners": [int(T.owner)], "building_id": int(T.bunker), "unit_id": int(unit.id)})


# ---------------------------------------------------------------- transfer tables
## A table is a piece of its track: while it moves nobody comes in, leaves or changes there (mag_trains13._clear_berth).
static func track_shut(T: Dictionary, track: String) -> bool:
	return _mag().MagModules13.crossing(T, track) or ["T1", "T2"].any(func(t): return String(T.tables[t].st) != "idle" and String(P.table(t).track) == track)


static func _start_table(w: SimWorld, T: Dictionary, table: String, car: int, to: String) -> void:
	var tab: Dictionary = T.tables[table]
	var info := P.table(table)
	tab.t = C9.TABLE_TICKS
	if to == "siding":
		var train := _standing(w, T, info.track)
		tab.st = "to_siding"
		tab.car = train.cars.pop_at(car + 1)
		_hull(train, -int(C9.CARS[tab.car.type].hp))
	else:
		tab.st = "fetch"
		tab.car = T.siding[info.siding].pop_at(car)


static func _hull(train: Dictionary, more: int) -> void:   # what it has lost stays lost
	var hurt := int(train.max_hp) - int(train.hp)
	train.max_hp = int(train.max_hp) + more
	train.hp = maxi(1, int(train.max_hp) - hurt)


static func _tick_tables(w: SimWorld, T: Dictionary, dark: String) -> void:
	for table in ["T1", "T2"]:
		var tab: Dictionary = T.tables[table]
		if String(tab.st) == "idle" or dark != "":
			continue
		tab.t = int(tab.t) - 1
		if int(tab.t) > 0:
			continue
		match String(tab.st):
			"to_siding":
				var side := String(P.table(table).siding)
				T.siding[side].append(tab.car)
				_moved(w, T, table, tab.car, side)
				tab.car = {}
				tab.st = "back"
				tab.t = C9.TABLE_TICKS
			"fetch":
				tab.st = "to_track"
				tab.t = C9.TABLE_TICKS
			"to_track":
				_put_on(w, T, table)
				tab.st = "idle"
			_:
				tab.st = "idle"


static func _moved(w: SimWorld, T: Dictionary, table: String, car: Dictionary, to: String) -> void:
	w.emit("Mag13CarMoved", {"owners": [int(T.owner)], "building_id": int(T.bunker), "table": table, "car": String(car.type), "to": to})


## The car joins the train that stands there, in its place by the bays; without one, or when that one has other work by now, it stands ready in the terminal.
static func _put_on(w: SimWorld, T: Dictionary, table: String) -> void:
	var tab: Dictionary = T.tables[table]
	var car: Dictionary = tab.car
	var track := String(P.table(table).track)
	var train := _standing(w, T, track)
	tab.car = {}
	if train.is_empty() or String(train.state) != "idle" or not train.job.is_empty() or _join_error((train.cars as Array).slice(1).map(func(c): return String(c.type)), car) != "":
		T.pool[String(car.type)] = int(T.pool.get(String(car.type), 0)) + 1
		_moved(w, T, table, car, "terminal")
		return
	var left: Array = (train.cars as Array).slice(1) + [car]
	var line: Array = [train.cars[0]]
	for type in MagPlan13.make_up(left.map(func(c): return String(c.type)), track):
		for i in left.size():
			if String(left[i].type) == String(type):
				line.append(left.pop_at(i))
				break
	train.cars = line
	_hull(train, int(C9.CARS[car.type].hp))
	_moved(w, T, table, car, track)


# ---------------------------------------------------------------- read side: fresh rows, for the view and the page (with the world at rest)
## Where an actor is: [x, y, z] in milli-tiles.
static func pose(T: Dictionary, x: Dictionary) -> Array:
	if not x.has("at"):
		var b := P.bay(String(x.at_bay))
		var c := P.car_at(b.track, b.slot)
		return [c[0], c[1], 0]
	if int(x.len) > 0:
		return P.pose(String(x.way[int(x.i)]), String(x.way[int(x.i) + 1]), int(x.dist)).at
	var p: Array = P.place(String(x.at)).at.duplicate()
	if int(x.deck) > 0:
		p[1] += (int(P.car_at(String(x.at).get_slice(":", 0), 0)[1]) - int(p[1])) * int(x.deck) / DECK
	return p


## Vehicles and soldiers in the hall. riding: it is in the main lift's cabin, the landing waits for it. raised: ticks of `rise` above the hall on the terminal lift.
static func rows(w: SimWorld, T: Dictionary) -> Array:   # ride_def: who sits in the main lift now, "" = nobody
	var out: Array = []
	for id in _sorted(T.actors):
		var x: Dictionary = T.actors[id]
		var dir := [0, 0]
		if int(x.get("len", 0)) > 0:
			dir = P.pose(String(x.way[int(x.i)]), String(x.way[int(x.i) + 1]), int(x.dist)).dir
		out.append({"id": int(id), "kind": String(x.kind), "unit_id": int(x.unit.get("id", x.get("ride", {}).get("id", -1))), "def": String(x.unit.get("def", "")), "ride_def": _ride_def(w, T, x), "count": maxi(1, (x.get("units", []) as Array).size()),
			"at": pose(T, x), "dir": dir, "place": String(x.get("at", "")), "goal": String(x.goal), "bay": String(x.get("to_bay", "")), "deck": int(x.get("deck", DECK)), "resting": int(x.get("rest", 0)) > 0,
			"riding": not (x.get("ride", {}) as Dictionary).is_empty(), "raised": int(T.lift.t) if int(T.lift.load) == int(id) else 0, "wait": String(x.wait)})
	return out


## Bays with their cranes, doors and trays; tables: `way` 0 at the track .. C9.TABLE_TICKS at the siding; the terminal lift.
static func machines(w: SimWorld, T: Dictionary) -> Dictionary:
	var out := {"bays": [], "tables": [], "lift": {"t": int(T.lift.t), "rise": _rise_ticks(w, T), "load": int(T.lift.load), "on": bool(T.lift.on), "why": _stop(w, T)}, "note": crew_note(w, T)}
	for id in P.bays():
		var bay: Dictionary = T.bays[id]
		var job: Dictionary = bay.job
		out.bays.append({"id": id, "use": P.bay(id).use, "open": bool(bay.open), "note": bay_note(T, id), "arm": int(bay.get("arm", 0)), "reach": C9.BAY_OPEN, "train": int(job.get("train", -1)), "what": String(job.get("what", "")),
			"dir": String(job.get("dir", "")), "done": int(job.get("done", 0)), "n": int(job.get("n", 0)), "gone": int(job.get("total", 0)) - int(job.get("left", 0)), "per": int(job.get("per", 0)),
			"reason": String(job.get("pause", ""))})
	for t in ["T1", "T2"]:
		var tab: Dictionary = T.tables[t]
		out.tables.append({"id": t, "st": String(tab.st), "way": table_way(tab), "car": String(tab.car.get("type", ""))})
	return out


static func _stop(w: SimWorld, T: Dictionary) -> String:
	return _mag().shut(w, T) if _mag().shut(w, T) != "" else _mag().power_error(w, T)


static func _ride_def(w: SimWorld, T: Dictionary, x: Dictionary) -> String:
	return "" if (x.get("ride", {}) as Dictionary).is_empty() else String(Floor11.find_unit(w.entities[int(T.bunker)], int(x.ride.id)).get("def", ""))


static func table_way(tab: Dictionary) -> int:
	match String(tab.st):
		"to_siding", "fetch":
			return C9.TABLE_TICKS - int(tab.t)
		"back", "to_track":
			return int(tab.t)
	return 0


# ---------------------------------------------------------------- books
## Maglev13.check: broken rules of the hall in plain words.
static func check(w: SimWorld, T: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var where := "Hall %d: " % int(T.bunker)
	for t in ["T1", "T2"]:
		if (T.tables[t].car as Dictionary).is_empty() != (String(T.tables[t].st) in ["idle", "back"]):
			errors.append(where + "table %s is %s with the wrong load." % [t, T.tables[t].st])
	if int(T.lift.load) >= 0 and not T.actors.has(int(T.lift.load)):
		errors.append(where + "the terminal lift carries %d, who is not there." % int(T.lift.load))
	for id in _sorted(T.actors):
		var x: Dictionary = T.actors[id]
		var empty: bool = (x.unit as Dictionary).is_empty() and (x.get("units", []) as Array).is_empty()
		if empty == (x.get("ride", {}) as Dictionary).is_empty():
			errors.append(where + "actor %d carries nobody, or is in the hall and in the main lift." % int(id))
		if not x.has("at"):
			continue
		var block := String(P.place(String(x.at)).block)
		if block != "" and int(T.lanes.get(block, -1)) != int(id):
			errors.append(where + "actor %d stands in %s, which is %d's." % [int(id), block, int(T.lanes.get(block, -1))])
		if String(x.at_bay) != "" and String(x.kind) == "vehicle" and int(x.deck) != DECK:
			errors.append(where + "actor %d is ready for its car but not on its deck." % int(id))
		var line := _behind(T, x)
		if line.has(-1):
			errors.append(where + "%s wait for each other." % str(line))
		elif not line.is_empty() and w.tick - int(x.since) > STUCK and int(T.actors[line[-1]].get("len", 0)) > 0:
			errors.append(where + "actor %d has waited %d ticks behind %d." % [int(id), w.tick - int(x.since), int(line[-1])])
	return errors


## Whom this actor waits for in the lanes, and whom that one waits for, to the first who does not; -1 at the end = a circle.
static func _behind(T: Dictionary, x: Dictionary) -> Array:
	var out: Array = []
	var here := x
	while String(here.get("goal", "")) != "" and int(here.len) == 0 and (here.ride as Dictionary).is_empty():
		var by := P.blocked_by(T.lanes, int(here.id), String(here.way[int(here.i)]), String(here.way[int(here.i) + 1]))
		if by < 0 or not T.actors.has(by):
			break
		if out.has(by) or by == int(x.id):
			return out + [-1]
		out.append(by)
		here = T.actors[by]
	return out
