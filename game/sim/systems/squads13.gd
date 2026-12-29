extends RefCounted
## G13 slice 9 LOG-05g (job S6): what the network's own orders send by maglev, and the people who ride. Shipments and standing orders of Freight13, evacuations of Evac13, soldiers and residents
## in troop cars. The shared files call these functions only while the maglev is on; the trains, their bays and their ways are mag_trains13's.
##   car.people {} | a xeno12 place record (Evac13.move_group moves whole people between it and a bunker's) and from, to (the evacuation), dark (steps without power)
##   train.job.people: residents it was called for (as many as it has seats)   job.until: they wait for it no longer than this
##   evac13 job: by?, foot (tick at which the next group may walk), walk (why nobody of it takes a train any more), note (plain words for the page), wants (it waits for a free train)
## A resident is in ONE place: the record of a bunker or that of a car. Boarding and getting off move GROUP of them within a tick, so nobody is between the two.
## An evacuation takes a train when it is there before the last of them would be on foot, or when the player asked for it; those it has no seat for walk meanwhile.
## Events: Mag13PeopleLost {train_id, people}, Mag13RidersDied {train_id, people}, and Evac13's own.

const U = preload("res://sim/systems/understrike11.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Xeno = preload("res://sim/xeno12.gd")

const INVALID := "This order is not valid."
const MAGLEV := "maglev"
const GROUP := 12             # residents that board or get off together (PROVISIONAL: a car of 72 in six groups)
const RESIDENT_TICKS := 4     # each (PROVISIONAL: C9.SQUAD_TICKS)
const AIR_STEPS := 6          # population steps the air of a car lasts without power: a minute (PROVISIONAL)
const THROAT_TICKS := 25      # out of a berth or into it (PROVISIONAL, for the choice of the quickest way only)
const WALK := "%s: they walk."
const EVAC_FIRST := "Waiting: evacuation trains go first."


static func _mag() -> GDScript:
	return SimWorld.Network13.Maglev13


static func _trains() -> GDScript:
	return SimWorld.Network13.Maglev13.MagTrains13


static func _tr() -> GDScript:
	return SimWorld.Network13.Rail13.Trains13


static func _freight() -> GDScript:
	return SimWorld.Network13.Freight13


static func _evac() -> GDScript:
	return SimWorld.Life13.People13.Evac13


static func _people() -> GDScript:
	return SimWorld.Life13.People13


static func _name(w: SimWorld, bunker: int) -> String:
	return SimWorld.Network13.bunker_name(w, bunker)


# ---------------------------------------------------------------- the field `by`
static func by_ok(cmd: Dictionary) -> bool:
	return not cmd.has("by") or typeof(cmd.by) == TYPE_STRING and String(cmd.by) in ["", MAGLEV]


## Why this side sends nothing by maglev from here, whatever it is: Stage 10 first, then the terminal.
static func _gate(w: SimWorld, fid: int, from: int) -> String:
	if int(w.factions[fid].get("stage", 0)) < C9.STAGE:
		return C9.NEEDS_STAGE
	return _mag().BUILD_FIRST if _mag().terminal(w, from).is_empty() else ""


# ---------------------------------------------------------------- goods: network13_ship and the standing orders
## Freight13._ship_error: `other` is what road and rail said ("" = they take it). cmd.by "maglev": only the maglev's own answer counts.
static func ship_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary, other: String) -> String:
	var forced := String(cmd.get("by", "")) == MAGLEV
	if other == INVALID or not forced and not other.begins_with("No free carrier"):
		return other
	var fid := int(entrance.owner)
	var err := _gate(w, fid, int(entrance.id))
	if err == "":
		err = String(_trains().plan(w, fid, int(entrance.id), int(cmd.to_bunker), {"goods": {String(cmd.key): int(cmd.pallets) * _freight().pallet_size()}}).error)
	return err if forced or err == "" else other


## Freight13._keep_error, after its own checks: a standing order by maglev needs Stage 10 and a terminal where the goods come from; the line may still be missing (a plan, no refusal).
static func keep_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if String(cmd.get("by", "")) != MAGLEV or int(cmd.amount) == 0:
		return ""
	if typeof(cmd.source) == TYPE_STRING:
		return "Choose another bunker of yours as the source."
	return _gate(w, int(entrance.owner), int(cmd.source))


## Freight13._apply_ship, before rail and road are asked: true when the maglev dealt with it (a train took it; or cmd.by is "maglev" and it said why none does).
static func ship(w: SimWorld, cmd: Dictionary, entrance: Dictionary, n: int) -> bool:
	var fid := int(entrance.owner)
	var forced := String(cmd.get("by", "")) == MAGLEV
	var err := _send_goods(w, fid, int(entrance.id), int(cmd.to_bunker), String(cmd.key), n, -1, forced)
	if err != "" and forced:
		w.emit("Network13ShipmentFailed", {"owners": [fid], "ship_id": -1, "reason": err, "goods_lost": {}})
	return err == "" or forced


const GO_ON := "-"   # plan(): the maglev does not take it: rail and road are asked


## Freight13._plan_text, the standing order's next load of `n`: "" when a maglev train took it, GO_ON, or (order.by "maglev") the plan in words.
static func plan(w: SimWorld, order: Dictionary, n: int) -> String:
	var forced := String(order.get("by", "")) == MAGLEV
	if forced and evac_waits(w, int(order.owner)):
		return EVAC_FIRST
	var err := _send_goods(w, int(order.owner), int(order.source), int(order.bunker), String(order.key), n, int(order.id), forced)
	return err if forced or err == "" else GO_ON


## "" when a maglev train took these goods. Not `forced`: only when it is the quicker way, and never the train an evacuation waits for.
static func _send_goods(w: SimWorld, fid: int, from: int, to: int, key: String, n: int, order_id: int, forced: bool) -> String:
	var err := _gate(w, fid, from)
	if err != "":
		return err
	if n <= 0 or not forced and evac_waits(w, fid):
		return GO_ON
	var opts := {"order": order_id, "prio": MagPlan13.RANKS.find("life" if _short(w, to, key, order_id >= 0) else "freight")}
	var p: Dictionary = _trains().plan(w, fid, from, to, {"goods": {key: n}}, opts)
	if String(p.error) != "":
		return String(p.error)
	if not forced and not _sooner(w, fid, from, to, n, p):
		return GO_ON
	_trains()._begin(w, p)
	return ""


## Food, water or medicine for a bunker that has too little of it (decision 53): below the player's own keep level, or below what the automation keeps there.
static func _short(w: SimWorld, to: int, key: String, ordered: bool) -> bool:
	if not _trains().LIFE_GOODS.has(key):
		return false
	if ordered:
		return true
	if key == "food":
		return Food12.short(w, int(w.entities[to].owner))
	return _people().on(w) and not _people().record(w, to).is_empty() \
		and SimWorld.Network13.Stock13.stock_of(w, w.entities[to], key) < _people().Supply13.reserve_level(w, w.entities[to], key)


## Less time for each unit moved than the best train on rails and the best carrier. Ticks from the order to the last pallet, as Trains13.offer_goods counts them.
static func _sooner(w: SimWorld, fid: int, from: int, to: int, n: int, p: Dictionary) -> bool:
	var cars: Array = p.cars if not (p.cars as Array).is_empty() else _trains().types(w.sys_state.rail13.trains[int(p.train)])
	var load: int = _tr().total(p.load.goods) - _tr().total(_trains().assign(cars, p.load).goods)
	var ticks := int(p.ticks) + 2 * (THROAT_TICKS + 2 * C9.BAY_OPEN + (load + C9.PALLET - 1) / C9.PALLET * C9.PALLET_TICKS)
	return _others(w, fid, from, to, n).all(func(o): return ticks * int(o[1]) < int(o[0]) * load)


## [[ticks, units]] of what else could take it now.
static func _others(w: SimWorld, fid: int, from: int, to: int, n: int) -> Array:
	var out: Array = []
	var rail: Dictionary = _tr().pick(w, fid, from, to, func(t): return _tr().room_goods(t) > 0 and _tr().goods_of(t).is_empty() and _tr().vehicles_of(t).is_empty())
	if not rail.is_empty():
		var m := mini(n, _tr().room_goods(rail.train))
		out.append([int(rail.ticks) + 2 * _tr().load_ticks(rail.train, m), m])
	var carrier: Dictionary = _freight().pick_carrier(w, fid, from)
	var road: int = _freight().route_cost(w, from, to)
	if not carrier.is_empty() and road >= 0:
		var k := mini(n, _freight().load_max())
		var speed := roundi(float(Content.unit(_freight().CARRIER).get("speed", 2.0)) * 1000.0) / SimWorld.TICK_RATE
		out.append([_tr()._road_ticks(road + maxi(0, _freight().route_cost(w, int(carrier.at), from)), speed) + C4.ROAD_GOODS + 2 * _freight().load_ticks(w, w.entities[from], k), k])
	return out


## Freight13.tick: the standing orders of this tick in the order they are planned (life goods first); it gets them by id.
static func order_ids(w: SimWorld, ids: Array) -> Array:
	var orders: Dictionary = w.sys_state.network13.orders
	return ids.filter(func(id): return _trains().LIFE_GOODS.has(String(orders[id].key))) + ids.filter(func(id): return not _trains().LIFE_GOODS.has(String(orders[id].key)))


## Freight13.inbound: this shipment rides on a maglev train, whose cars are filled and emptied one after another.
static func by_car(w: SimWorld, ship_rec: Dictionary) -> bool:
	return _mag().on(w) and _mag().is_maglev(w.sys_state.rail13.trains.get(int(ship_rec.train), {}))


# ---------------------------------------------------------------- soldiers
## Why this soldier does not go by train; "" = they do.
static func soldier_error(w: SimWorld, entrance: Dictionary, id: int) -> String:
	var unit := {}
	for u in U.bunked_infantry(entrance):
		if int(u.id) == id and not u.has("force13"):
			unit = u
	if unit.is_empty():
		return "Choose soldiers who rest in this bunker."
	for tid in _trains().ids(w):
		var train: Dictionary = w.sys_state.rail13.trains[tid]
		if String(train.leg) == "source" and (train.job.get("squad", []) as Array).has(id):
			return "These soldiers already wait for %s." % train.name
	var T: Dictionary = _mag().terminal(w, int(entrance.id))
	var why := way_error(entrance, U.infantry_floor(entrance, unit), int(T.floor_id))
	return "" if why == "" else "The soldiers do not get to the terminal: %s" % why


## Why nobody gets on foot from one floor to another.
static func way_error(entrance: Dictionary, from: int, to: int) -> String:
	return SimWorld.Network13.AirWing13.way_error(entrance, from, to)


# ---------------------------------------------------------------- residents in the cars
static func seats_taken(car: Dictionary) -> int:
	var people: Dictionary = car.get("people", {})
	return 0 if people.is_empty() else Xeno.place_total(people)


static func residents(train: Dictionary) -> int:
	var n := 0
	for car in train.cars:
		n += seats_taken(car)
	return n


## The trains of this evacuation that have not brought everybody there yet.
static func _of(w: SimWorld, job: Dictionary) -> Array:
	var out: Array = []
	for id in _trains().ids(w):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		if t.job.has("people") and int(t.owner) == int(job.owner) and int(t.job.from) == int(job.from) and int(t.job.to) == int(job.to):
			out.append(t)
	return out


## Residents who stay for a train that comes for them: they do not walk. One on Hold, or one that is long overdue, keeps nobody.
static func promised(w: SimWorld, job: Dictionary) -> int:
	var n := 0
	for t in _of(w, job):
		if String(t.leg) == "source" and not bool(t.hold) and (String(t.state) == "loading" or w.tick < int(t.job.until)):
			n += maxi(0, int(t.job.people) - residents(t))
	return n


## Residents of this evacuation who sit in a train now, whatever it does with them (one that was called back brings them home).
static func aboard(w: SimWorld, job: Dictionary) -> int:
	var n := 0
	for id in _trains().ids(w):
		for car in w.sys_state.rail13.trains[id].cars:
			if seats_taken(car) > 0 and int(w.sys_state.rail13.trains[id].owner) == int(job.owner) and int(car.people.from) == int(job.from) and int(car.people.to) == int(job.to):
				n += seats_taken(car)
	return n


static func rides(w: SimWorld, job: Dictionary) -> bool:
	return aboard(w, job) > 0


static func _job_of(w: SimWorld, train: Dictionary) -> Dictionary:
	var job: Dictionary = _evac().running(w, int(train.job.get("from", -1))) if train.job.has("people") else {}
	return job if not job.is_empty() and int(job.to) == int(train.job.to) and int(job.owner) == int(train.owner) else {}


## mag_trains13._begin_load: how many of those it came for are still there.
static func still_here(w: SimWorld, train: Dictionary) -> int:
	var job := _job_of(w, train)
	if job.is_empty():
		return 0
	train.job.people = mini(int(train.job.people), mini(int(job.left), Xeno.place_total(_people().record(w, int(job.from)))))
	return int(train.job.people)


## mag_trains13._board: the next group takes its seats, `seats` of them in this car. Nobody comes when the evacuation is over: who sits here already still rides.
static func board(w: SimWorld, train: Dictionary, car: Dictionary, seats: int) -> String:
	var job := _job_of(w, train)
	if job.is_empty():
		return ""
	var from := int(job.from)
	var rec: Dictionary = _people().record(w, from)
	var n := mini(mini(GROUP, seats - seats_taken(car)), int(job.left))
	if rec.is_empty() or n <= 0:
		return ""
	if car.people.is_empty():
		car.people = Xeno.place_new(int(train.id))
		car.people.merge({"from": from, "to": int(job.to), "dark": 0})
	job.left = int(job.left) - _evac().move_group(rec, car.people, n)
	_evac().settle(w, w.entities[from], rec)
	return ""


## mag_trains13._get_off: the next group is at home in the bunker where the train stands.
static func get_off(w: SimWorld, train: Dictionary, car: Dictionary) -> String:
	var bunker := int(train.at)
	var rec: Dictionary = _people().record(w, bunker)
	if car.people.is_empty():
		return ""
	if rec.is_empty():
		return "The residents wait aboard: nobody can live in %s now." % _name(w, bunker)
	var n: int = _evac().move_group(car.people, rec, GROUP)
	var job: Dictionary = _evac().running(w, int(car.people.from))
	if not job.is_empty() and int(job.to) == int(car.people.to) and int(job.owner) == int(train.owner):
		if bunker == int(job.to):
			job.moved = int(job.moved) + n
		elif bunker == int(job.from):
			job.left = int(job.left) + n
			if not job.has("walk"):
				job.walk = WALK % "A train brought them back"
	if Xeno.place_total(car.people) == 0:
		car.people = {}
	_evac().settle(w, w.entities[bunker], rec)
	return ""


## MagTrains13.forgotten: a train that is destroyed takes its riders with it.
static func lost(w: SimWorld, train: Dictionary) -> void:
	var n := residents(train)
	if n > 0:
		w.emit("Mag13PeopleLost", {"owners": [int(train.owner)], "train_id": int(train.id), "name": String(train.name), "people": n}.merged(_tr().place_of(train)))


## People13 and Evac13.page: residents on trains bound for this bunker (they take a place there).
static func coming(w: SimWorld, bunker: int) -> int:
	var n := 0
	for id in _trains().ids(w):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		var riders := residents(t)
		if riders > 0 and bunker == (int(t.job.to) if t.job.has("people") else int(t.home) if String(t.leg) == "home" else int(t.at)):
			n += riders
	return n


## Every population step (People13.tick): they eat from the side's stock like anybody, breathe the car's air while the power is gone, grow old. No child is born on a train.
static func people_step(w: SimWorld) -> void:
	for id in _trains().ids(w):
		var train: Dictionary = w.sys_state.rail13.trains[id]
		if residents(train) == 0:
			continue
		var dark := _dark(w, train)
		var died := 0
		for car in train.cars:
			if seats_taken(car) == 0:
				continue
			var rec: Dictionary = car.people
			var fid := int(train.owner)
			var due := int(rec.acc.get("meal", 0)) + Xeno.place_total(rec) * C3.MEAL_PPM
			var meal := due / Xeno.PPM
			rec.acc.meal = due % Xeno.PPM
			var fed := true
			if Food12.has_food(w, fid):
				fed = not Food12.hungry(w, fid) and Food12.stock(w, fid) >= maxi(1, meal)
				w.sys_state.food12.sides[fid].total_eaten += Food12.take(w, fid, meal, "residents")
			rec.dark = int(rec.dark) + 1 if dark else 0
			died += (Xeno.place_step(rec, C3.POP_RULES, {"fed": fed, "air": int(rec.dark) <= AIR_STEPS, "room": 0}).died as Array).size()
			if Xeno.place_total(rec) == 0:
				car.people = {}
		if died > 0:
			w.emit("Mag13RidersDied", {"owners": [int(train.owner)], "train_id": int(id), "name": String(train.name), "people": died})


static func _dark(w: SimWorld, train: Dictionary) -> bool:
	if int(train.lk) >= 0:
		return _trains()._dark_end(w, train, w.sys_state.rail13.tracks[int(train.lk)]) != ""
	return _mag().power_error(w, _mag().terminal(w, int(train.at))) != ""


# ---------------------------------------------------------------- evacuation
## Evac13.validate_command, after its own checks.
static func evac_error(w: SimWorld, cmd: Dictionary) -> String:
	if not by_ok(cmd):
		return INVALID
	return _gate(w, int(w.entities[int(cmd.from)].owner), int(cmd.from)) if String(cmd.get("by", "")) == MAGLEV else ""


## Evac13.tick, both bunkers held: true when nobody is left to go; the evacuation ends when the last train is empty.
static func last_riders(w: SimWorld, job: Dictionary) -> bool:
	if int(job.left) > 0 and Xeno.place_total(_people().record(w, int(job.from))) > 0:
		return false
	job.next = w.tick + C3.EVAC_TICKS
	job.reason = ""
	if rides(w, job):
		job.note = "The last of them are on the train."
	else:
		_evac().finish(w, job)
	return true


## Evac13.tick, both bunkers held and a way open: true when a train carries this group (the job is brought up to date here), false: they walk.
static func evac_step(w: SimWorld, job: Dictionary) -> bool:
	var from := int(job.from)
	var forced := String(job.get("by", "")) == MAGLEV
	job.erase("wants")
	job.erase("note")
	if _mag().terminal(w, from).is_empty() and _of(w, job).is_empty():
		if forced:
			job.note = WALK % ("%s has no maglev terminal" % _name(w, from))
		return false
	var pace := int(job.next) - w.tick                                # a group on foot takes this long
	var rest := _rest(w, job)
	if job.has("walk"):
		job.note = String(job.walk)
	elif rest > 0:
		_call_train(w, job, rest, pace, forced)
		rest = _rest(w, job)
	var foot := int(job.get("foot", 0))
	job.next = w.tick + C3.EVAC_TICKS
	if rest <= 0 or w.tick < foot:
		if foot > w.tick:
			job.next = mini(int(job.next), foot)
		return true
	job.foot = w.tick + pace
	job.next = mini(int(job.next), int(job.foot))
	return false


static func _rest(w: SimWorld, job: Dictionary) -> int:
	return mini(int(job.left), Xeno.place_total(_people().record(w, int(job.from)))) - promised(w, job)


## One more train for `rest` of them, when it is worth it or asked for.
static func _call_train(w: SimWorld, job: Dictionary, rest: int, pace: int, forced: bool) -> void:
	var from := int(job.from)
	var to := int(job.to)
	var p: Dictionary = _trains().plan(w, int(job.owner), from, to, {}, {"people": rest, "prio": 0})
	var on_foot := maxi(0, int(job.get("foot", 0)) - w.tick) + (rest - 1) / C3.EVAC_GROUP * pace   # the first group goes at once, or when the one before it is through
	if String(p.error) == "":
		if forced or _trip(int(p.ticks), rest) < on_foot:
			_trains()._begin(w, p)
		return
	var none_free := String(p.error).begins_with("No free train") or String(p.error).begins_with("You have no maglev train")
	if String(p.error).contains("the next one is back") and (forced or _trip(_trains().way_ticks(w, _trains().route(w, from, to)), rest) < on_foot):
		job.wants = true
	if forced:
		job.note = "No free train: they walk." if none_free else "%s They walk." % p.error


## From the order until the first car of them is out again. `way`: the ticks on the line.
static func _trip(way: int, n: int) -> int:
	var groups := (mini(n, int(C9.CARS.mag_troop.residents)) + GROUP - 1) / GROUP
	return way + 2 * (THROAT_TICKS + 2 * C9.BAY_OPEN + groups * GROUP * RESIDENT_TICKS)


## An evacuation of this side has nobody free to carry it: freight leaves it the next train.
static func evac_waits(w: SimWorld, fid: int) -> bool:
	var jobs: Dictionary = w.sys_state.get("evac13", {})
	return jobs.values().any(func(j): return int(j.owner) == fid and bool(j.get("wants", false)))


## Evac13._end: the evacuation is over or stopped: who already sits in a train still arrives. A train on its way here learns it when it stands at the platform (mag_trains13._begin_load).
static func evac_over(w: SimWorld, job: Dictionary) -> void:
	if job.is_empty():
		return
	for t in _of(w, job):
		if String(t.leg) == "source" and residents(t) == 0 and _trains()._docked(t):
			_trains()._give_up(w, t, "The evacuation is over.")


## The player calls a train of an evacuation back: the others go on foot.
static func recalled(w: SimWorld, train: Dictionary) -> void:
	var job := _job_of(w, train)
	if not job.is_empty():
		job.walk = WALK % "The train was called back"


## Evac13.page: how many sit in trains, whether they go by maglev, and why not.
static func evac_page(w: SimWorld, job: Dictionary, out: Dictionary) -> void:
	out.by = String(job.get("by", ""))
	out.aboard = aboard(w, job)
	out.trains = _of(w, job).map(func(t): return int(t.id))
	out.note = String(job.get("note", ""))
	if String(out.reason) == "":
		out.reason = out.note


# ---------------------------------------------------------------- books
## MagTrains13.check: broken rules of the riders of one train.
static func check(w: SimWorld, train: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var seen := {}
	for car in train.cars:
		var people: Dictionary = car.get("people", {})
		if people.is_empty():
			continue
		var n := seats_taken(car)
		if n == 0 or n > int(C9.CARS[car.type].get("residents", 0)) or not (car.squad as Array).is_empty():
			errors.append("Train %d has %d residents in its %s." % [int(train.id), n, car.type])
		for key in people.cohorts:
			for id in people.cohorts[key]:
				seen[id] = int(seen.get(id, 0)) + 1
		if int(people.moved_in) - int(people.moved_out) - int(people.died) != n:
			errors.append("Train %d has lost count of its residents." % int(train.id))
	if not seen.is_empty():
		var records: Dictionary = w.sys_state.get("people13", {})
		for bunker in records:
			for key in records[bunker].cohorts:
				for id in records[bunker].cohorts[key]:
					if seen.has(id):
						seen[id] = int(seen[id]) + 1
		for id in seen:
			if int(seen[id]) != 1:
				errors.append("Resident %d is there %d times." % [int(id), int(seen[id])])
	return errors
