extends RefCounted
## G13 slice 9 LOG-05e, the terminal's modules: storage, weapons lift room, air transfer hangar, vehicle service point (job S4). State: mods and jobs of Maglev13's terminal
## record T. Launch tubes: AirTube13.add_lane(w, bunker, SMALL or BIG, words). C9.MODULES: prices, times, power. Beside this file: AirWing13.move_craft and move_error.
##   T.mods[key] M {hp, on, down (wrecked: until it is half mended), dark (tick until which the grid leaves it without power), why (what it waits for, plain words), and
##     storage: cells [unit or {}] (CELLS), want [unit ids asked for], crane {st "idle" | "store" | "fetch" | "bring", t, total, cell, unit}
##     air: path (the aircraft on the way between the small tube and the crane, -1), stalls [id or -1] (re-winged, ready to launch), cradle (who rides the small tube, -1),
##          cart {at, to, dist, len, turn, load}, cross (it is on the gated crossing), call (a train wants the empty cart at the crane)}
##   T.jobs: {what "module", module, left, total, paid, pause} beside the train jobs of mag_trains13     T.errands {unit id: "RET" | "SV0" | "SV1"}: vehicles called out of their bays
## A vehicle is in ONE place: its floor, the main lift, Yard13's actors, a cell or the crane. An errand of an actor stands in x.errand; Yard13._vehicle asks errand() first.
## An aircraft that travels has state "car" and c.car {dir "out" | "in", ph, t, end, to (hangar floor it goes to, -1 none), from, train, go}:
##   out: hangar (still in its place) > down (small tube) > wings_off > cart > crane > car       in: car > cart > wings_on > stall > up (small tube) > out over the bunker
## Nobody waits in a circle: the path is given to an aircraft that goes out only while its own train stands at the crane, so no other train can need the path meanwhile.
## Events (with owners): Mag13ModuleBuilt, Mag13ModuleCancelled, Mag13ModuleHit, Mag13Stored, Mag13Fetched, Mag13Serviced, Mag13CraftAboard, Mag13CraftOff, Mag13CraftReady.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Content = preload("res://sim/content.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const P = preload("res://sim/systems/yard_plan13.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")

const NOT_BUILT := "Not built yet."
const NOT_VALID := "This order is not valid."
const NO_WING := "The air wing is not on in this match."
const NOT_YOURS := "Another side built this terminal: it obeys no orders of yours."
const IN_HANGAR := "This aircraft must stand in its hangar first."
const ONE_CAR := "A train takes one aircraft car: only one bay has the crane."
const SMALL := "maglev_small"
const BIG := "maglev_big"
const ORDER := ["storage", "weapons", "air", "service", "heavy"]
const ACTS := {"storage": ["in", "out"], "air": ["launch"]}
const HP := 600               # as the weapons lift; mended one a tick, it works again from half (PROVISIONAL)
const CELLS := 35             # vehicle cells: two racks of 5 x 4, without the returns lift (north, column 0) and the way out (south, column 2, lowest)
const HIGH_BAY := 800         # goods of each kind the pallet racks add to this bunker's Storage (half a full Storage floor, PROVISIONAL)
const CRANE := [40, 12, 16]   # ticks of a stacker run: hold and set down, a column, a tier (PROVISIONAL)
const FUEL_STEP := 10         # fuel a vehicle gets every FUEL_STEP ticks
const WINGS := 200            # ticks to take the wings off or put them on (PROVISIONAL)
const CART := 60              # milli-tiles a tick (PROVISIONAL: a walk)
const TURN := 40              # ticks of the turntable
const CRANE_TICKS := 60       # the aircraft crane, a lift (as C9.VEHICLE_TICKS)
const CRADLE := 20            # ticks the cradle needs for a floor on its way down
const ERRAND := -2            # Trains13.BOARD_KEY of a vehicle that waits for no train but for the hall


static func _mag() -> GDScript:
	return SimWorld.Network13.Maglev13


static func _rail() -> GDScript:
	return SimWorld.Network13.Rail13


static func _yard() -> GDScript:
	return SimWorld.Network13.Maglev13.Yard13


static func _wing() -> GDScript:
	return SimWorld.Network13.AirWing13


static func _tube() -> GDScript:
	return SimWorld.Network13.AirTube13


static func _stock() -> GDScript:
	return SimWorld.Network13.Stock13


static func _key() -> String:
	return SimWorld.Network13.Rail13.Trains13.BOARD_KEY


static func _word(module: String) -> String:   # in the middle of a sentence
	return String(C9.MODULES[module].name).to_lower()


static func _emit(w: SimWorld, T: Dictionary, type: String, data := {}) -> void:
	w.emit(type, {"owners": [int(T.owner)], "building_id": int(T.bunker), "floor_id": int(T.floor_id)}.merged(data))


static func _whole(v: Variant) -> bool:
	return (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT and is_finite(v) and float(int(v)) == v) and absf(float(v)) < 1e9


# ---------------------------------------------------------------- does it work
static func has(T: Dictionary, module: String) -> bool:
	return T.get("mods", {}).has(module)


## The ONE gate of a module: "" = it works, else why it stands still.
static func module_error(w: SimWorld, T: Dictionary, module: String) -> String:
	if T.is_empty():
		return _mag().BUILD_FIRST
	if not has(T, module):
		return "Build the %s first." % _word(module)
	var why: String = _mag().shut(w, T)
	if why == "":
		why = _mag().power_error(w, T)
	return why if why != "" else _own_error(w, T.mods[module], module)


static func _own_error(w: SimWorld, M: Dictionary, module: String) -> String:
	if not bool(M.on):
		return "The %s is switched off." % _word(module)
	if bool(M.down):
		return "The %s is damaged: crews are repairing it." % _word(module)
	return "The grid is short: no power for the %s." % _word(module) if w.tick < int(M.dark) else ""


## A side that captured the bunker gets nothing of the terminal: no orders, no refund, no list of what stands in it.
static func _ours(w: SimWorld, T: Dictionary) -> bool:
	return _rail().holder(w, int(T.bunker)) == int(T.owner)


static func _job(T: Dictionary) -> Dictionary:   # the module being built here, or {}
	for job in T.jobs:
		if String(job.what) == "module":
			return job
	return {}


static func build_error(w: SimWorld, T: Dictionary, module: String) -> String:
	if has(T, module):
		return "This module is already built."
	if not _job(T).is_empty():
		return "Another module is being built here."
	if module == "heavy" and not _mag().MagHeavy13.has_method("built"):   # job S5 says there what a finished strip is
		return NOT_BUILT
	if module in ["weapons", "air"] and not w.sys_state.has("air_wing13"):
		return NO_WING
	var why: String = _mag().shut(w, T)
	if why != "":
		return why
	for work in _mag().floor_of(w, T).get("works", []):
		for c in work.get("cells", []):
			if FloorTypes13.back_room_at(C9.TERMINAL, Vector2i(c)) != "":
				return "Fill in the dug rooms behind the north wall first."
	return _stock().can_spend_at(w, w.entities[int(T.bunker)], C9.MODULES[module].cost)


# ---------------------------------------------------------------- orders
## maglev13_module / _service / _on on this terminal; everything common is checked already.
## maglev13_module {module}: build it. With `cancel`: stop building it. With `on`: switch it. With `act` and `unit_id`: storage "in" | "out" (a vehicle), air "launch" (an aircraft).
static func command_error(w: SimWorld, cmd: Dictionary, T: Dictionary) -> String:
	if cmd.has("unit_id") and not _whole(cmd.unit_id):
		return NOT_VALID
	if not _ours(w, T):
		return NOT_YOURS
	if _mag().held(w, T) != "":
		return _mag().held(w, T)
	match String(cmd.type):
		"maglev13_service":
			return service_error(w, T, int(cmd.unit_id))
		"maglev13_on":
			return "" if has(T, String(cmd.part)) or String(cmd.part) in ["lift", "sub"] else "Build the %s first." % _word(cmd.part) if C9.MODULES.has(String(cmd.part)) else NOT_VALID
	var module := String(cmd.module)
	if not C9.MODULES.has(module) or ["cancel", "on", "act"].filter(func(k): return cmd.has(k)).size() > 1 or cmd.has("act") != cmd.has("unit_id"):
		return NOT_VALID
	if cmd.has("cancel"):
		return "" if bool(cmd.cancel) and String(_job(T).get("module", "")) == module else "This module is not being built."
	if cmd.has("on"):
		return "" if has(T, module) else "Build the %s first." % _word(module)
	if cmd.has("act"):
		return _act_error(w, T, module, String(cmd.act), int(cmd.unit_id))
	return build_error(w, T, module)


static func command(w: SimWorld, cmd: Dictionary, T: Dictionary) -> void:
	match String(cmd.type):
		"maglev13_service":
			_call(w, T, int(cmd.unit_id), _bay_for(Floor11.find_unit(w.entities[int(T.bunker)], int(cmd.unit_id))))
			return
		"maglev13_on":
			var part: Dictionary = T.lift if String(cmd.part) == "lift" else T.sub if String(cmd.part) == "sub" else T.mods[String(cmd.part)]
			part.on = bool(cmd.on)
			return
	var module := String(cmd.module)
	if cmd.has("cancel"):
		_cancel(w, T)
	elif cmd.has("on"):
		T.mods[module].on = bool(cmd.on)
	elif cmd.has("act"):
		match String(cmd.act):
			"in":
				_call(w, T, int(cmd.unit_id), "RET")
			"out":
				T.mods.storage.want.append(int(cmd.unit_id))
			"launch":
				_wing().Craft13.craft(w, int(cmd.unit_id)).car.go = true
	elif _stock().spend_at(w, w.entities[int(T.bunker)], C9.MODULES[module].cost, "maglev13_module"):
		var ticks: int = 1 if SimWorld.Construction.instant(w) else int(C9.MODULES[module].ticks)
		T.jobs.append({"what": "module", "module": module, "left": ticks, "total": ticks, "paid": C9.MODULES[module].cost.duplicate(), "pause": ""})


static func _act_error(w: SimWorld, T: Dictionary, module: String, act: String, id: int) -> String:
	if not ACTS.get(module, []).has(act):
		return NOT_VALID
	if not has(T, module):
		return "Build the %s first." % _word(module)
	if act == "launch":
		return "" if (T.mods.air.stalls as Array).has(id) and id >= 0 else "Choose an aircraft that stands ready in the air transfer hangar."
	if act == "out":
		if (T.mods.storage.want as Array).has(id):
			return "It is on its way already."
		return "" if (T.mods.storage.cells as Array).any(func(u): return int(u.get("id", -1)) == id) else "Choose a vehicle that stands in the storage module."
	var why := _own_error(w, T.mods.storage, "storage")
	if why == "":
		why = _here_error(w, T, id)
	return why if why != "" else "" if free_cells(T) > 0 else "The storage module is full."


static func _cancel(w: SimWorld, T: Dictionary) -> void:
	var job := _job(T)
	var back := {}
	for key in job.paid:
		var n := int(job.paid[key]) * int(job.left) / int(job.total)
		if n > 0:
			back[key] = n
	T.jobs.erase(job)
	SimWorld.FullFloor13._refund(w, w.entities[int(T.bunker)], back, "maglev13_module_cancel")
	_emit(w, T, "Mag13ModuleCancelled", {"module": String(job.module), "refund": back})


# ---------------------------------------------------------------- tick
## Maglev13.tick, each terminal, after its hall.
static func step(w: SimWorld, T: Dictionary) -> void:
	if T.mods.is_empty() and _job(T).is_empty():
		return
	var stop: String = _mag().shut(w, T)
	if stop == "":
		stop = _mag().power_error(w, T)
	_tick_job(w, T, stop)
	for key in ORDER:
		if not has(T, key):
			continue
		var M: Dictionary = T.mods[key]
		if M.has("cut13"):                                         # power13 went without it: a grid step in the dark
			M.erase("cut13")
			M.dark = w.tick + SimWorld.Life13.C3.GRID_TICKS + 1
		if int(M.hp) < HP and stop == "":
			M.hp = int(M.hp) + 1
			if bool(M.down) and int(M.hp) * 2 >= HP:
				M.down = false
		M.why = stop if stop != "" else _own_error(w, M, key)
	if has(T, "storage"):
		_tick_crane(w, T, T.mods.storage)
	if has(T, "air"):
		_tick_air(w, T, T.mods.air)
	if T.has("errands"):
		_tick_errands(w, T, stop)


static func _tick_job(w: SimWorld, T: Dictionary, stop: String) -> void:
	var job := _job(T)
	if job.is_empty():
		return
	job.pause = stop
	if stop != "":
		return
	job.left = int(job.left) - 1
	if int(job.left) <= 0:
		T.jobs.erase(job)
		finish(w, T, String(job.module))


## Also for tests and the practice builder.
static func finish(w: SimWorld, T: Dictionary, module: String) -> void:
	var M := {"hp": HP, "on": true, "down": false, "dark": 0, "why": ""}
	if module == "storage":
		var cells: Array = []
		for i in CELLS:
			cells.append({})
		M.merge({"cells": cells, "want": [], "crane": {"st": "idle", "t": 0, "total": 0, "cell": -1, "unit": {}}})
	elif module == "air":
		M.merge({"path": -1, "stalls": [-1, -1], "cradle": -1, "cross": false, "call": false, "cart": {"at": "RW", "to": "", "dist": 0, "len": 0, "turn": 0, "load": -1}})
		_tube().add_lane(w, int(T.bunker), SMALL, "small launch tube")
	T.mods[module] = M
	if module == "heavy" and _mag().MagHeavy13.has_method("built"):
		_mag().MagHeavy13.built(w, T)
	_emit(w, T, "Mag13ModuleBuilt", {"module": module})


## Entry point for attacks: this module loses `amount`; at 0 it stands still until crews have mended half of it. What stands in it stays there.
static func damage(w: SimWorld, T: Dictionary, module: String, amount: int, by := -1) -> bool:
	if not has(T, module) or amount <= 0:
		return false
	var M: Dictionary = T.mods[module]
	var was := [int(M.hp) < HP, bool(M.down)]
	M.hp = maxi(0, int(M.hp) - amount)
	M.down = bool(M.down) or int(M.hp) == 0
	if was != [int(M.hp) < HP, bool(M.down)]:                      # the first hit and the last one, not each second of a raid
		_emit(w, T, "Mag13ModuleHit", {"module": module, "hp": int(M.hp), "down": bool(M.down), "by": by})
	return true


## Maglev13.power_rows: a module draws while it is switched on and whole.
static func power_rows(w: SimWorld, T: Dictionary) -> Array:
	var out: Array = []
	for key in ORDER:
		if has(T, key) and bool(T.mods[key].on) and not bool(T.mods[key].down):
			out.append({"cls": "production", "load": int(C9.MODULES[key].power), "type": "maglev " + _word(key), "floor_id": int(T.floor_id),
				"floor": Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id)) + 1, "ref": T.mods[key]})
	return out


# ---------------------------------------------------------------- weapons lift room: a stop of the shared weapons lift (air_stores13 owns lift, rack and rounds)
## AirStores13._sync: the rack stands as long as the room does; whether the lift stops there now says stop_error.
static func weapons_stop(w: SimWorld, bunker: int) -> bool:
	return has(_mag().terminal(w, bunker), "weapons")


## AirStores13: why the shared lift does not stop at this floor; "" for every floor that is no terminal.
static func stop_error(w: SimWorld, bunker: int, floor_id: int) -> String:
	var T: Dictionary = _mag().terminal(w, bunker) if _mag().on(w) else {}
	return "" if T.is_empty() or int(T.floor_id) != floor_id else module_error(w, T, "weapons")


# ---------------------------------------------------------------- vehicles that come to the hall by themselves (storage, service)
## "" when this vehicle stands in a bay of this bunker, has nothing else to do and may drive in the hall.
static func _here_error(w: SimWorld, T: Dictionary, id: int) -> String:
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var unit := Floor11.find_unit(entrance, id)
	var trips := SimWorld.Network13.Trips13
	if unit.is_empty() or not Floor11.is_vehicle(entrance, unit) or Floor11.floor_of(entrance, unit).is_empty():
		return "Choose vehicles that stand in this bunker."
	var name: String = _rail().unit_name(unit)
	if _mag().MagTrains13.claim_error(w, unit) != "":
		return _mag().MagTrains13.claim_error(w, unit)
	if T.get("errands", {}).has(id):
		return "It is on its way already."
	if trips._in_lift(entrance, id) or trips.carrier_busy(w, id):
		return "The %s is busy: wait until it stands in a bay." % name
	if not Content13.CARRY_MEASURED.has(String(unit.def)):
		return "The %s has not been cleared for the terminal's hall." % name
	var size: Array = _mag().MagTrains13.size_of(unit)
	match P.hall_error(size[1], size[2]):
		"wide":
			return "The %s is too wide for the lanes of the hall." % name
		"high":
			return "The %s is too high for the underpasses of the hall." % name
	if not trips._lift_ok(unit):
		return "This machine cannot use the lift."
	var its: Dictionary = _rail().Trains13.train_of(w, unit)
	return "" if its.is_empty() else "It already waits for %s." % its.name


static func _call(w: SimWorld, T: Dictionary, id: int, goal: String) -> void:
	if not T.has("errands"):
		T.errands = {}
	T.errands[id] = goal
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var unit := Floor11.find_unit(entrance, id)
	Floor11._dequeue(entrance, id)
	unit.erase("uorder")
	unit[_key()] = ERRAND                                          # any order of the player's takes it off again (Trains13.let_go): then it stays
	U._track(w, entrance)


static func _tick_errands(w: SimWorld, T: Dictionary, stop: String) -> void:
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var up_first: bool = T.actors.values().any(func(x): return String(x.kind) == "vehicle" and int(x.get("train", -1)) < 0 and not x.has("errand") and "LM" in [String(x.goal), String(x.get("at", ""))])
	for id in _mag().sorted(T.errands):
		var unit := Floor11.find_unit(entrance, int(id))
		if unit.is_empty() or int(unit.get(_key(), -1)) != ERRAND:
			T.errands.erase(id)                                    # gone, or it has other orders
			continue
		var goal := String(T.errands[id])
		if stop != "" or _own_error(w, T.mods[_module(goal)], _module(goal)) != "" or Floor11.in_cabin(entrance, int(id)):
			continue
		var order: Dictionary = unit.get("uorder", {})
		if order.is_empty():
			if not up_first and not T.lanes.has("LM") and P.goal_blocks(goal).all(func(b): return not T.lanes.has(b)):
				unit.uorder = {"type": "move", "floor_id": int(T.floor_id), "target": Floor11.lift_at(_mag().floor_of(w, T)), "path": [], "phase": "plan", _key(): ERRAND}
				U._track(w, entrance)
		elif String(order.get("phase", "")) == "lift" and order.has(_key()) and _come_down(w, T, entrance, unit, goal):
			T.errands.erase(id)
	if T.errands.is_empty():
		T.erase("errands")


static func _module(goal: String) -> String:
	return "storage" if goal == "RET" else "service"


## As Yard13._come_down: the ride starts only when the landing and the goal are its own.
static func _come_down(w: SimWorld, T: Dictionary, entrance: Dictionary, unit: Dictionary, goal: String) -> bool:
	var Yard := _yard()
	if T.lanes.has("LM") or not Yard._cabin_free(w, T, entrance) or not Floor11.waiting_for_lift(entrance, int(unit.id)) or P.book_error(T.lanes, Yard._booked(T), -1, "LM", goal) != "":
		return false
	var x: Dictionary = Yard._actor(w, T, "vehicle", "LM")
	x.errand = goal
	x.speed = Yard.pace(unit)
	Yard._set_goal(T, x, goal)
	Yard._start_ride(w, T, entrance, x, unit, int(Floor11.floor_of(entrance, unit).id), int(T.floor_id))
	return true


## Yard13._vehicle, first: true while this vehicle of the hall has something to do here. It stands (no goal).
static func errand(w: SimWorld, T: Dictionary, x: Dictionary, dark: String) -> bool:
	if not x.has("errand"):
		return false
	x.unit.erase(_key())
	var goal := String(x.errand)
	var module := _module(goal)
	if goal != "RET" and (not has(T, module) or not bool(T.mods[module].on) or bool(T.mods[module].down)):
		x.erase("errand")                                          # it drives back to a bay
		return false
	if String(x.at) != goal:
		if (w.tick + int(x.id)) % _yard().ASK == 0 and not _yard()._set_goal(T, x, goal) and P.route(String(x.at), goal).is_empty():
			x.erase("errand")
		return true
	var why: String = dark if dark != "" else _own_error(w, T.mods[module], module)
	x.wait = why
	x.since = w.tick                                               # nobody in the lanes holds it up
	if goal == "RET":
		if why == "":
			x.wait = "Waiting for the stacker."                    # _tick_crane takes it
	elif why == "" and _serve(w, T, x, goal):
		x.erase("errand")
	return true


## Yard13._vehicle: no bay of the bunker is free for it, but a cell of the storage module is.
static func take_in(w: SimWorld, T: Dictionary, x: Dictionary) -> bool:
	if x.has("out") or not has(T, "storage") or module_error(w, T, "storage") != "" or free_cells(T) <= 0 or not _yard()._set_goal(T, x, "RET"):
		return false
	x.errand = "RET"
	return true


# ---------------------------------------------------------------- vehicle service point: SV0 the lift bay (repairs), SV1 the charge and inspection bay (fuel)
static func _short_of_fuel(unit: Dictionary) -> int:
	return ceili(float(Content.unit(String(unit.def)).get("fuel_max", 0.0)) - float(unit.get("fuel", 0.0))) if unit.has("fuel") else 0


static func _hurt(unit: Dictionary) -> bool:
	return float(unit.hp) < float(unit.max_hp) or unit.has("parts13")


static func _bay_for(unit: Dictionary) -> String:
	return "SV0" if _hurt(unit) else "SV1" if _short_of_fuel(unit) > 0 else ""


static func service_error(w: SimWorld, T: Dictionary, id: int) -> String:
	if not has(T, "service"):
		return "Build the vehicle service point first."
	var why := module_error(w, T, "service")
	if why == "":
		why = _here_error(w, T, id)
	if why != "":
		return why
	var unit := Floor11.find_unit(w.entities[int(T.bunker)], id)
	var name: String = _rail().unit_name(unit)
	var bay := _bay_for(unit)
	if bay == "":
		return "The %s needs no service." % name
	var long: int = _mag().MagTrains13.size_of(unit)[0]
	return "" if P.service_error(bay, long) == "" else "The %s is %.1f m long: this service bay takes %.1f m." % [name, long / 1000.0, int(P.SERVICE_MM[bay]) / 1000.0]


## One tick in its bay; true when it is done here. After the repair it goes on to the other bay for fuel.
static func _serve(w: SimWorld, T: Dictionary, x: Dictionary, bay: String) -> bool:
	var unit: Dictionary = x.unit
	if bay == "SV0" and _hurt(unit):
		var heal := U.repair_per_tick(unit, true)
		unit.hp = minf(float(unit.max_hp), float(unit.hp) + heal)
		SimWorld.Network13.BorerParts13.repair(unit, heal)
		return false
	var fuel := _short_of_fuel(unit)
	if bay == "SV0" and fuel > 0 and P.service_error("SV1", _mag().MagTrains13.size_of(unit)[0]) == "":
		x.errand = "SV1"
		return false
	if bay == "SV1" and fuel > 0:
		if (w.tick + int(x.id)) % FUEL_STEP != 0:
			return false
		var n := mini(FUEL_STEP, fuel)
		if _stock().spend_at(w, w.entities[int(T.bunker)], {"fuel": n}, "maglev13_service"):
			unit.fuel = minf(float(Content.unit(String(unit.def)).fuel_max), float(unit.fuel) + n)
			return false
		T.mods.service.why = "Not enough fuel in stock."
	_emit(w, T, "Mag13Serviced", {"unit_id": int(unit.id), "full": _short_of_fuel(unit) == 0})
	return true


# ---------------------------------------------------------------- storage: cells for vehicles, racks for pallets
## Stock13.capacity: what the pallet racks add for each kind of good. The goods themselves stay in the bunker's one account.
static func high_bay(w: SimWorld, bunker: int) -> int:
	var T: Dictionary = _mag().terminal(w, bunker)
	return HIGH_BAY if has(T, "storage") and _own_error(w, T.mods.storage, "storage") == "" and _mag().shut(w, T) == "" else 0


## Cells nobody has and nobody is on his way to.
static func free_cells(T: Dictionary) -> int:
	if not has(T, "storage"):
		return 0
	var M: Dictionary = T.mods.storage
	var n: int = (M.cells as Array).count({}) - (1 if String(M.crane.st) == "store" else 0)
	for x in T.actors.values():
		n -= 1 if String(x.get("errand", "")) == "RET" else 0
	return n - T.get("errands", {}).values().count("RET")


## Where a cell is in the approved racks: [rack "south" | "north", column, tier], lowest tier first.
static func cell_place(i: int) -> Array:
	var n := 0
	for tier in 4:
		for rack in ["south", "north"]:
			for col in 5:
				if rack == "north" and col == 0 or rack == "south" and col == 2 and tier == 0:
					continue
				if n == i:
					return [rack, col, tier]
				n += 1
	return []


static func crane_ticks(cell: int, from: int) -> int:   # from: column of the returns lift (0) or of the way out (2)
	var p := cell_place(cell)
	return int(CRANE[0]) + int(CRANE[1]) * absi(int(p[1]) - from) + int(CRANE[2]) * int(p[2])


static func _run(C: Dictionary, st: String, cell: int, ticks: int) -> void:
	C.merge({"st": st, "cell": cell, "t": ticks, "total": ticks}, true)


static func _tick_crane(w: SimWorld, T: Dictionary, M: Dictionary) -> void:
	var C: Dictionary = M.crane
	M.want = (M.want as Array).filter(func(id): return M.cells.any(func(u): return int(u.get("id", -1)) == int(id)))
	if String(M.why) != "":
		return
	if int(C.t) > 0:
		C.t = int(C.t) - 1
		if int(C.t) > 0:
			return
	match String(C.st):
		"idle":
			_next_run(w, T, M)
		"store":
			M.cells[int(C.cell)] = C.unit
			_emit(w, T, "Mag13Stored", {"unit_id": int(C.unit.id), "cell": int(C.cell)})
			C.unit = {}
			_run(C, "idle", -1, 0)
		"fetch":
			C.unit = M.cells[int(C.cell)]
			M.cells[int(C.cell)] = {}
			M.want.erase(int(C.unit.id))
			_run(C, "bring", int(C.cell), crane_ticks(int(C.cell), 2))
		"bring":
			if T.lanes.has("ST"):
				M.why = "Waiting: a vehicle stands in the way out of the stacker."
				return
			var x: Dictionary = _yard()._actor(w, T, "vehicle", "ST")
			x.unit = C.unit
			x.speed = _yard().pace(C.unit)
			x.out = true                                           # it was asked for: it does not go back into a cell
			_emit(w, T, "Mag13Fetched", {"unit_id": int(C.unit.id)})
			C.unit = {}
			_run(C, "idle", -1, 0)


static func _next_run(w: SimWorld, T: Dictionary, M: Dictionary) -> void:
	if not M.want.is_empty() and not T.lanes.has("ST"):
		for i in CELLS:
			if int(M.cells[i].get("id", -1)) == int(M.want[0]):
				_run(M.crane, "fetch", i, crane_ticks(i, 2))
				return
	var id := int(T.lanes.get("RET", -1))
	var x: Dictionary = T.actors.get(id, {})
	if x.is_empty() or String(x.at) != "RET" or String(x.goal) != "" or (x.unit as Dictionary).is_empty():
		return
	var cell: int = M.cells.find({})
	if cell < 0:
		x.wait = "The storage module is full."
		return
	M.crane.unit = x.unit
	T.actors.erase(id)
	P.leave(T.lanes, id)
	_rail().free_bays(w, x, id)
	_run(M.crane, "store", cell, crane_ticks(cell, 0))


## Maglev13.units_in: vehicles in the cells and on the stacker.
static func units_in(T: Dictionary) -> Array:
	if not has(T, "storage"):
		return []
	var M: Dictionary = T.mods.storage
	return (M.cells + [M.crane.unit]).filter(func(u): return not (u as Dictionary).is_empty())


# ---------------------------------------------------------------- aircraft: what mag_trains13 asks
static func car_crafts(car: Dictionary) -> Array:   # ids aboard; `crafts` only while somebody is
	return car.get("crafts", [])


static func aboard(train: Dictionary) -> Array:
	var out: Array = []
	for car in train.get("cars", []):
		out.append_array(car_crafts(car))
	return out


static func _car_of(type: String) -> String:   # the car that takes this aircraft, "" = none
	for key in ["mag_wyvern", "mag_basilisk"]:
		if String(C9.CARS[key].air) == type:
			return key
	return ""


## Why these aircraft cannot go by maglev, "" = they can. Fills `air` with [id, car type].
static func load_error(w: SimWorld, fid: int, from: int, to: int, ids: Array, air: Array) -> String:
	if not w.sys_state.has("air_wing13"):
		return NO_WING
	var why := module_error(w, _mag().terminal(w, from), "air")
	if why != "":
		return why
	why = module_error(w, _mag().terminal(w, to), "air")
	if why != "":
		return "%s cannot take aircraft: %s" % [_rail().name_of(w, to), why]
	var places := {}
	for id in ids:
		var c: Dictionary = _wing().Craft13.craft(w, int(id))
		if c.is_empty() or int(c.owner) != fid:
			return "Choose aircraft of your air wing."
		var name := String(_wing().Craft13.kind(c).name)
		if _car_of(String(c.type)) == "":
			return "The %s fits no maglev car: it flies there itself." % name
		why = "" if int(c.bunker) == from else IN_HANGAR
		if why == "":
			why = _wing().move_error(w, c)
		if why != "":
			return why
		air.append([int(id), _car_of(String(c.type))])
		if air[0][1] != air[-1][1] or air.size() > int(C9.CARS[air[0][1]].crafts):
			return ONE_CAR
	return ""


## The hangar floor in that bunker that takes this aircraft, -1 = none: it waits in a stall for the launch order.
static func _floor_for(w: SimWorld, bunker: int, c: Dictionary) -> int:
	var floors: Dictionary = w.sys_state.air_wing13.floors
	for id in _mag().sorted(floors):
		if int(floors[id].bunker) == bunker and _home_ok(w, floors[id], c):
			return int(id)
	return -1


static func _home_ok(w: SimWorld, f: Dictionary, c: Dictionary) -> bool:
	return not f.is_empty() and int(f.owner) == int(c.owner) and String(f.type) == String(_wing().Craft13.kind(c).floor) and w.entities.has(int(f.bunker)) \
		and int(w.entities[int(f.bunker)].owner) == int(c.owner) and _wing().free_place(w, f) >= 0


## The train is theirs: they are on its list, and stay in their hangar until it stands at the crane.
static func ship(w: SimWorld, train: Dictionary, ids: Array, to: int) -> void:
	for id in ids:
		var c: Dictionary = _wing().Craft13.craft(w, int(id))
		if _wing().move_craft(w, int(id), _floor_for(w, to, c)) == "":
			c.car.train = int(train.id)


## Struck off: no train takes it now. Out of its hangar already, it turns round, gets its wings and flies home.
static func unship(w: SimWorld, id: int) -> void:
	var c: Dictionary = _wing().Craft13.craft(w, id)
	if c.is_empty() or String(c.state) != "car" or String(c.car.ph) == "car":
		return
	c.car.train = -1
	c.car.to = int(c.car.from)
	if String(c.car.ph) == "hangar":
		c.erase("car")
		c.state = "stowed"
		c.why = ""


## This aircraft still comes to this train.
static func coming(w: SimWorld, train: Dictionary, id: int) -> bool:
	var c: Dictionary = _wing().Craft13.craft(w, id) if w.sys_state.has("air_wing13") else {}
	return not c.is_empty() and String(c.state) == "car" and int(c.car.train) == int(train.id)


## mag_trains13._begin_load: [[id, car type]] of those on the train's list that still come.
static func waiting(w: SimWorld, train: Dictionary) -> Array:
	return train.job.crafts.filter(func(id): return coming(w, train, int(id))).map(func(id): return [int(id), _car_of(String(_wing().Craft13.craft(w, int(id)).type))])


## mag_trains13._board: "" = aboard or struck off, else what the bay waits for.
static func board(w: SimWorld, train: Dictionary, car: Dictionary, id: int) -> String:
	if not coming(w, train, id):
		return ""
	var c: Dictionary = _wing().Craft13.craft(w, id)
	if String(c.car.ph) != "crane":
		var name := String(_wing().Craft13.kind(c).name)
		if w.tick < int(train.job.limit):
			return "Waiting for the %s." % name
		unship(w, id)
		w.emit("Mag13Held", {"owners": [int(train.owner)], "train_id": int(train.id), "building_id": int(train.at), "link_id": -1, "reason": "The %s did not reach the crane in time." % name})
		return ""
	var why := module_error(w, _mag().terminal(w, int(train.at)), "air")
	if why != "":
		return why                                                 # it hangs where it is
	if not _count(c.car):
		return "The crane lifts the %s aboard." % _wing().Craft13.kind(c).name
	var M: Dictionary = _mag().terminal(w, int(train.at)).mods.air
	M.path = -1
	M.cart.load = -1
	c.car.ph = "car"
	c.why = "On its way by maglev."
	car.crafts = car_crafts(car) + [id]
	car.craft_id = int(car.crafts[0])
	_emit(w, _mag().terminal(w, int(train.at)), "Mag13CraftAboard", {"id": id, "train_id": int(train.id)})
	return ""


## mag_trains13._get_off: "" = the first one stands on the cart, else why it waits aboard.
static func unboard(w: SimWorld, train: Dictionary, car: Dictionary) -> String:
	var T: Dictionary = _mag().terminal(w, int(train.at))
	var id := int(car.crafts[0])
	var c: Dictionary = _wing().Craft13.craft(w, id)
	var why := module_error(w, T, "air")
	if why != "" and not c.is_empty():
		c.why = "The %s waits aboard: %s" % [_wing().Craft13.kind(c).name, why]
		return c.why
	var M: Dictionary = T.mods.air
	if not c.is_empty():
		if int(M.path) >= 0:
			return "Waiting for the airframe cart."
		if String(M.cart.at) != "AC" or int(M.cart.len) > 0:
			M.call = true
			return "Waiting for the airframe cart."
		M.path = id
		M.cart.load = id
		c.bunker = int(T.bunker)
		c.floor = int(T.floor_id)
		c.car.merge({"dir": "in", "ph": "cart", "train": -1}, true)
		if int(train.job.get("to", -1)) != int(T.bunker):          # it came back: home by itself from here
			c.car.to = int(c.car.from)
		_emit(w, T, "Mag13CraftOff", {"id": id, "train_id": int(train.id)})
	_off_list(car, id)
	return ""


static func _off_list(car: Dictionary, id: int) -> void:
	car.crafts.erase(id)
	car.craft_id = -1 if car.crafts.is_empty() else int(car.crafts[0])
	if car.crafts.is_empty():
		car.erase("crafts")


## MagTrains13.forgotten: the train is gone, and with it what stood in its cars; who only waited for it stays.
static func train_lost(w: SimWorld, train: Dictionary) -> void:
	for id in aboard(train):
		var c: Dictionary = _wing().Craft13.craft(w, int(id))
		if not c.is_empty():
			_wing().Craft13.lose(w, c, "maglev13_train_lost")
	for car in train.get("cars", []):
		if car.has("crafts"):
			car.erase("crafts")
			car.craft_id = -1
	for id in train.get("job", {}).get("crafts", []):
		if coming(w, train, int(id)):
			unship(w, int(id))


# ---------------------------------------------------------------- aircraft: from the hangar to the car and back into the air
static func here(T: Dictionary) -> Array:   # ids of the aircraft in this terminal's air transfer hangar
	if not has(T, "air"):
		return []
	var out: Array = []
	for id in [T.mods.air.path] + T.mods.air.stalls:
		if int(id) >= 0:
			out.append(int(id))
	return out


## Yard13.track_shut: no train comes to the crane's track while the cart is on the gated crossing.
static func crossing(T: Dictionary, track: String) -> bool:
	return track == "A1" and has(T, "air") and bool(T.mods.air.cross)


static func _tick_air(w: SimWorld, T: Dictionary, M: Dictionary) -> void:
	var Craft: GDScript = _wing().Craft13
	for id in here(T):                                             # lost with its side, by a test or an editor: its place is free
		if Craft.craft(w, id).is_empty():
			_free(M, id)
	if String(M.why) != "":                                        # everybody stands where he is, in the hangar or back in it
		for id in here(T):
			var c: Dictionary = Craft.craft(w, id)
			c.why = String(M.why)
			_off_cradle(w, M, c)
		if bool(M.cross):                                          # its battery brings the cart off the crossing, so that track A1 is not shut with the hangar
			_tick_cart(w, T, M)
		return
	_tick_cart(w, T, M)
	if int(M.path) >= 0:
		_on_path(w, T, M, Craft.craft(w, int(M.path)))
	else:
		_next_out(w, T, M)
	for id in M.stalls:
		if int(id) >= 0:
			_in_stall(w, T, M, Craft.craft(w, int(id)))


static func _free(M: Dictionary, id: int) -> void:
	if int(M.path) == id:
		M.path = -1
	if int(M.cradle) == id:
		M.cradle = -1
	if int(M.cart.load) == id:
		M.cart.load = -1
	if (M.stalls as Array).has(id):
		M.stalls[(M.stalls as Array).find(id)] = -1


## Its ride in the small tube ends here: back where it began. (One that goes down has left its hangar: it hangs in the cradle's room and rides again.)
static func _off_cradle(w: SimWorld, M: Dictionary, c: Dictionary) -> void:
	if int(M.cradle) != int(c.id):
		return
	_wing().Craft13._unbook(w, c)
	c.car.erase("end")
	if String(c.car.ph) == "up":
		c.car.ph = "stall"
		M.cradle = -1


## The first aircraft whose own train stands at the crane gets the path.
static func _next_out(w: SimWorld, T: Dictionary, M: Dictionary) -> void:
	var train: Dictionary = w.sys_state.rail13.trains.get(int(T.berths.A1), {})
	if train.is_empty() or int(train.at) != int(T.bunker) or String(train.state) != "loading" or String(train.berth) != "A1" or int(M.cradle) >= 0:
		return
	for id in train.job.get("crafts", []):
		var c: Dictionary = _wing().Craft13.craft(w, int(id))
		if not coming(w, train, int(id)) or String(c.car.ph) != "hangar":
			continue
		var entrance: Dictionary = w.entities[int(T.bunker)]
		var i := Floor11.floor_index(entrance, int(c.floor))
		c.why = _tube().gate_error(entrance, i) if i >= 0 else "It has no hangar here."
		if c.why != "":
			continue
		c.car.deep = i
		c.place = -1
		c.floor = int(T.floor_id)
		c.car.ph = "down"
		M.path = int(id)
		M.cradle = int(id)
		return


static func _on_path(w: SimWorld, T: Dictionary, M: Dictionary, c: Dictionary) -> void:
	var K: Dictionary = c.car
	var train: Dictionary = w.sys_state.rail13.trains.get(int(K.train), {})
	if train.get("job", {}).has("limit") and String(K.ph) != "crane":
		train.job.limit = int(train.job.limit) + 1                 # it is on its way: its time does not run
	match String(K.ph):
		"down":
			if _ride(w, T, c, "return", _descent(int(K.deep), Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id)))):
				M.cradle = -1
				K.ph = "wings_off"
				K.t = WINGS
		"wings_off":
			if _count(K):
				if int(K.train) >= 0:
					K.ph = "cart"
				else:
					_wings_on(K)
		"cart":
			if int(M.cart.load) < 0 and String(M.cart.at) == ("RW" if String(K.dir) == "out" else "AC") and int(M.cart.len) == 0:
				M.cart.load = int(c.id)
			if int(M.cart.load) == int(c.id) and int(M.cart.len) == 0 and String(M.cart.at) == ("AC" if String(K.dir) == "out" else "RW"):
				if String(K.dir) == "out":
					K.ph = "crane"
					K.t = CRANE_TICKS
				else:
					M.cart.load = -1
					_wings_on(K)
		"crane":
			c.why = "Waiting for the crane." if int(K.t) == CRANE_TICKS else "The crane lifts it aboard."
			if int(K.train) < 0:                                   # nobody takes it: back to the bay
				K.dir = "in"
				K.ph = "cart"
		"wings_on":
			if _count(K):
				var place: int = (M.stalls as Array).find(-1)
				if place < 0:
					c.why = "Both stalls are taken: launch an aircraft that stands ready."
					return
				c.why = _wing().Craft13.fill(w, c)
				M.stalls[place] = int(c.id)
				M.path = -1
				K.ph = "stall"
				_emit(w, T, "Mag13CraftReady", {"id": int(c.id)})


static func _wings_on(K: Dictionary) -> void:
	K.dir = "in"
	K.ph = "wings_on"
	K.t = WINGS


static func _count(K: Dictionary) -> bool:
	K.t = maxi(0, int(K.t) - 1)
	return int(K.t) == 0


## Down the small tube, a floor every CRADLE ticks: no way through the iris.
static func _descent(from: int, to: int) -> Array:
	return range(from, to + 1).map(func(s): return [s, CRADLE * (s - from), CRADLE * (s - from + 1), 1])


## Its row in the small tube: booked when it has none, true when the ride is over (for a launch: when it is through the iris).
static func _ride(w: SimWorld, T: Dictionary, c: Dictionary, kind: String, segments: Array) -> bool:
	if c.car.has("end") and w.tick >= int(c.car.end):
		c.car.erase("end")
		c.book = -1
		return true
	if int(c.book) >= 0:
		var row: Dictionary = _tube().row_of(w, int(T.bunker), int(c.book))
		if row.is_empty():
			c.book = -1
			c.car.erase("end")
		elif row.state == "run":
			c.car.end = int(Plan.cross(row)[1]) if kind == "launch" else int(row.end)
			c.why = ""
		else:
			c.why = String(row.why)
	if int(c.book) < 0:
		var got: Dictionary = _tube().book(w, int(T.owner), int(T.bunker), kind, segments, {"who": int(c.id), "floor": Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id)), "lane": SMALL})
		c.book = int(got.id)
		c.why = String(got.error)
	return false


## Re-winged and armed: it launches by itself when its new hangar has a place for it, else by order.
static func _in_stall(w: SimWorld, T: Dictionary, M: Dictionary, c: Dictionary) -> void:
	var K: Dictionary = c.car
	var Craft: GDScript = _wing().Craft13
	if String(K.ph) == "stall":
		if not Craft.can_fly(c):
			if (w.tick + int(c.id)) % 100 == 0:
				c.why = Craft.fill(w, c)
			return
		var f: Dictionary = w.sys_state.air_wing13.floors.get(int(K.to), {})
		if not bool(K.go) and not _home_ok(w, f, c):
			c.why = "It stands ready: order its launch."
			return
		if int(M.cradle) >= 0:
			c.why = "Waiting for the small launch tube."
			return
		M.cradle = int(c.id)
		K.ph = "up"
	elif _ride(w, T, c, "launch", Plan.launch(Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id)))):
		_free(M, int(c.id))
		var f: Dictionary = w.sys_state.air_wing13.floors.get(int(K.to), {})
		c.erase("car")
		c.state = "stowed"
		if _home_ok(w, f, c):
			_wing()._move_home(w, c, f)
		else:
			_wing().find_home(w, c)
		Craft.emerge(w, c, w.entities[int(T.bunker)].pos, false)
		Craft._rise(w, c)


## The airframe cart: re-wing bay, turntable (it turns there), gated crossing, crane. It goes where its load wants to, or empty to whoever waits.
static func _tick_cart(w: SimWorld, T: Dictionary, M: Dictionary) -> void:
	var cart: Dictionary = M.cart
	if int(cart.len) > 0:
		cart.dist = int(cart.dist) + CART
		if int(cart.dist) >= int(cart.len):
			cart.merge({"at": String(cart.to), "to": "", "dist": 0, "len": 0, "turn": 0}, true)
			M.cross = false
		return
	var goal := "AC" if bool(M.call) else ""
	if int(M.path) >= 0:
		var K: Dictionary = _wing().Craft13.craft(w, int(M.path)).car
		if String(K.ph) in ["cart", "wings_off"]:
			goal = "RW" if (String(K.dir) == "out") == (int(cart.load) < 0) else "AC"
	if goal == "" or goal == String(cart.at):
		M.call = false
		return
	if String(cart.at) == "TT" and int(cart.turn) < TURN:
		cart.turn = int(cart.turn) + 1
		return
	var next := goal if String(cart.at) == "TT" else "TT"
	if "AC" in [next, String(cart.at)]:
		if not _crossing_clear(w, T):
			return
		M.cross = true
	cart.to = next
	cart.len = maxi(1, P.length(String(cart.at), next))
	cart.dist = 0


## No train is in a throat of this terminal: one that comes later waits outside (crossing).
static func _crossing_clear(w: SimWorld, T: Dictionary) -> bool:
	return not w.sys_state.rail13.trains.values().any(func(t): return _mag().is_maglev(t) and (t.mag.get("block", []) as Array).any(func(b): return int(b[0]) == int(T.bunker)))


## Maglev13._lose_contents: the terminal is gone, and every aircraft in it, once. Vehicles go with Maglev13.units_in.
static func lose_all(w: SimWorld, T: Dictionary, by: int) -> void:
	for id in here(T):
		var c: Dictionary = _wing().Craft13.craft(w, id)
		if not c.is_empty():
			_wing().Craft13.lose(w, c, "maglev13_terminal_lost", by)
	if has(T, "air"):
		_tube().drop_lane(w, int(T.bunker), SMALL)


# ---------------------------------------------------------------- read side: fresh rows
## Maglev13.page: one row a module, built or not, and what is in it.
static func rows(w: SimWorld, T: Dictionary) -> Array:
	var out: Array = []
	if not _ours(w, T):
		return out
	var job := _job(T)
	for key in ORDER:
		var row := {"module": key, "name": String(C9.MODULES[key].name), "built": has(T, key), "cost": C9.MODULES[key].cost.duplicate(), "ticks": int(C9.MODULES[key].ticks), "power": int(C9.MODULES[key].power),
			"left": int(job.left) if String(job.get("module", "")) == key else 0, "pause": String(job.pause) if String(job.get("module", "")) == key else ""}
		if not has(T, key):
			row.build_error = build_error(w, T, key)
			out.append(row)
			continue
		var M: Dictionary = T.mods[key]
		row.merge({"on": bool(M.on), "hp": int(M.hp), "max_hp": HP, "down": bool(M.down), "error": module_error(w, T, key), "why": String(M.why)})
		match key:
			"heavy":
				row.merge(_mag().MagHeavy13.row(w, T))
			"storage":
				row.merge({"cells": CELLS, "free": free_cells(T), "high_bay": high_bay(w, int(T.bunker)), "want": (M.want as Array).duplicate(), "stored": stored(T), "crane": {"st": String(M.crane.st), "t": int(M.crane.t),
					"total": int(M.crane.total), "place": cell_place(int(M.crane.cell)), "unit_id": int(M.crane.unit.get("id", -1)), "def": String(M.crane.unit.get("def", ""))}})
			"weapons":
				var B: Dictionary = _wing().Stores13.of(w, int(T.bunker))
				var rack: Dictionary = B.get("racks", {}).get(int(T.floor_id), {})
				row.merge({"rounds": int(rack.get("ammo", 0)), "note": "" if not rack.is_empty() else "It has no deep stores to draw from: aircraft are armed from the bunker's stock."})
			"air":
				row.merge({"crafts": here(T).map(func(id): return craft_row(w, id)), "cart": {"pose": _cart_pose(M.cart), "turn": int(M.cart.turn), "turn_total": TURN, "load": int(M.cart.load), "at": String(M.cart.at), "to": String(M.cart.to)},
					"cradle": int(M.cradle), "crossing": bool(M.cross), "wing_ticks": WINGS})
			"service":
				row.bays = ["SV0", "SV1"].map(func(b):
					var x: Dictionary = T.actors.get(int(T.lanes.get(b, -1)), {})
					var unit: Dictionary = x.get("unit", {})
					return {"bay": b, "does": "repair" if b == "SV0" else "fuel", "unit_id": int(unit.get("id", -1)) if String(x.get("at", "")) == b else -1})
		out.append(row)
	return out


static func stored(T: Dictionary) -> Array:
	var out: Array = []
	for i in CELLS:
		var unit: Dictionary = T.mods.storage.cells[i]
		if not unit.is_empty():
			out.append({"unit_id": int(unit.id), "def": String(unit.def), "name": _rail().unit_name(unit), "cell": i, "place": cell_place(i)})
	return out


static func craft_row(w: SimWorld, id: int) -> Dictionary:
	var c: Dictionary = _wing().Craft13.craft(w, id)
	return {"id": id, "type": String(c.type), "name": String(_wing().Craft13.kind(c).name), "phase": String(c.car.ph), "dir": String(c.car.dir), "t": int(c.car.t), "why": String(c.why)}


static func _cart_pose(cart: Dictionary) -> Array:
	return P.pose(String(cart.at), String(cart.to), int(cart.dist)).at if int(cart.len) > 0 else P.place(String(cart.at)).at.duplicate()


# ---------------------------------------------------------------- books
## Maglev13.check: broken rules in plain words.
static func check(w: SimWorld, T: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var where := "Modules of terminal %d: " % int(T.bunker)
	if (T.jobs as Array).filter(func(j): return String(j.what) == "module").size() > 1:
		errors.append(where + "two are being built.")
	for key in T.mods:
		var M: Dictionary = T.mods[key]
		if not C9.MODULES.has(key) or int(M.hp) < 0 or int(M.hp) > HP or not bool(M.down) and int(M.hp) == 0:
			errors.append(where + "%s is broken in its books." % key)
	if has(T, "storage"):
		var C: Dictionary = T.mods.storage.crane
		if (T.mods.storage.cells as Array).size() != CELLS or (C.unit as Dictionary).is_empty() == (String(C.st) in ["store", "bring"]):
			errors.append(where + "the stacker is %s with the wrong load." % C.st)
	if not w.sys_state.has("air_wing13"):
		return errors
	var seen := {}
	for id in here(T):
		var c: Dictionary = _wing().Craft13.craft(w, id)
		if seen.has(id) or not c.is_empty() and (String(c.state) != "car" or int(c.bunker) != int(T.bunker) or int(c.floor) != int(T.floor_id) or String(c.car.ph) in ["hangar", "car"]):
			errors.append(where + "aircraft %d is not where the hangar says." % id)
		seen[id] = true
	for id in _mag().sorted(w.sys_state.air_wing13.crafts):
		var c: Dictionary = w.sys_state.air_wing13.crafts[id]
		if String(c.state) != "car" or int(c.bunker) != int(T.bunker):
			continue
		var riding := 0
		for train in w.sys_state.rail13.trains.values():
			riding += aboard(train).count(int(id)) if _mag().is_maglev(train) else 0
		var ph := String(c.car.ph)
		if riding != (1 if ph == "car" else 0) or seen.has(int(id)) != (not ph in ["hangar", "car"]) or ph == "hangar" and not w.sys_state.air_wing13.floors.has(int(c.floor)):
			errors.append(where + "aircraft %d travels (%s) but is in %d cars and %s the hangar." % [int(id), ph, riding, "in" if seen.has(int(id)) else "not in"])
	return errors
