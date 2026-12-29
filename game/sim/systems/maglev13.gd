extends RefCounted
## G13 slice 9 LOG-05a / LOG-05b: the maglev terminal (a floor of its own) and maglev track in lined links. sys_state.maglev13 exists only when cfg.maglev13 is set (setup):
## with it absent every hook is one `has` check and the match hashes as slice 8. All loops run over sorted ids; integers only.
##   terminals {bunker_id: T}     layouts {fid: [{name, cars}]}
##   T {bunker, floor_id, owner, hp, held_by, berths {A1, A2, BY, H1, H2: train id or -1}, pool {car type: n}, siding {H1: [car], H2: [car]}, tables {T1: {st, t, car}, T2},
##      bays {"A1:0": {open, hold, job}}, lanes {block: actor id}, actors {id: X}, lift {at, t, load, on}, mods {}, heavy {}, jobs [], sub {hp, trip_until, on}}
##   car {type, goods {}, vehicle {} (always empty: rail code that asks for it finds none), units [vehicles], craft_id, squad [soldiers], people {}}: new_car makes it
## Tracks are rail13.tracks rows of kind "maglev" with two fields more: side [throat at end a, at end b] ("W" or "E", fixed when laid) and line {hp [[tile, hp]], cut [tiles], done}.
## Trains are rail13.trains rows of kind "maglev" (mag_trains13). Who fills what: mag_trains13 (trains), yard13 (hall), mag_modules13, mag_heavy13, squads13, mag_attacks13.
## Events here (each with owners): Mag13Started, Mag13Built, Mag13TrackDone, Mag13TakenUp, Mag13Lost {what "terminal"}.
## Other files reach this one through SimWorld.Network13.Maglev13.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const MagPlan13 = preload("res://sim/systems/mag_plan13.gd")
const MagTrains13 = preload("res://sim/systems/mag_trains13.gd")     # LOG-05c
const Yard13 = preload("res://sim/systems/yard13.gd")                # LOG-05d
const MagModules13 = preload("res://sim/systems/mag_modules13.gd")   # LOG-05e
const MagHeavy13 = preload("res://sim/systems/mag_heavy13.gd")       # LOG-05f
const Squads13 = preload("res://sim/systems/squads13.gd")            # LOG-05g
const MagAttacks13 = preload("res://sim/systems/mag_attacks13.gd")   # LOG-05h

const KEY := "maglev13"
const MAGLEV := "maglev"
const NOT_ON := "The maglev is not on in this match."
const NOT_VALID := "This order is not valid."
const BUILD_FIRST := "Build the maglev terminal first."
const DEEPEST := "The maglev terminal must be the deepest floor."
const STAY_DEEPEST := "The maglev terminal must stay the deepest floor."
const LOOK_TICKS := 20
const BERTHS := ["A1", "A2", "BY", "H1", "H2"]

## Every order: the fields it must have, and the ones it may have, each with its shape. num: a number (never a word); text; flag: true or false; list: words; dict.
const SHAPES := {
	"maglev13_build": [{"building_id": "num", "floor_id": "num"}, {}],
	"maglev13_take_up": [{"link_id": "num"}, {"building_id": "num"}],
	"maglev13_module": [{"building_id": "num", "module": "text"}, {"on": "flag", "cancel": "flag", "act": "text", "unit_id": "num"}],
	"maglev13_train": [{"building_id": "num", "cars": "list"}, {}],
	"maglev13_layout": [{"name": "text"}, {"cars": "list", "drop": "flag", "building_id": "num"}],
	"maglev13_send": [{"building_id": "num", "to": "num", "load": "dict"}, {"cars": "list"}],
	"maglev13_order": [{"train_id": "num", "act": "text"}, {"to": "num", "building_id": "num"}],
	"maglev13_bay": [{"building_id": "num", "bay": "text", "open": "flag"}, {}],
	"maglev13_table": [{"building_id": "num", "table": "text", "car": "num", "to": "text"}, {}],
	"maglev13_heavy": [{"building_id": "num", "act": "text"}, {"unit_id": "num"}],
	"maglev13_service": [{"building_id": "num", "unit_id": "num"}, {}],
	"maglev13_on": [{"building_id": "num", "part": "text", "on": "flag"}, {}],
}
const TRAIN_ORDERS := ["maglev13_train", "maglev13_layout", "maglev13_send", "maglev13_order"]
const YARD_ORDERS := ["maglev13_bay", "maglev13_table"]
const MODULE_ORDERS := ["maglev13_module", "maglev13_service", "maglev13_on"]


# ---------------------------------------------------------------- switch and small helpers
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("maglev13", false)) and w.sys_state.has("network13") and w.sys_state.has("rail13"):
		w.sys_state[KEY] = {"ver": 1, "terminals": {}, "layouts": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func state(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _rail() -> GDScript:
	return SimWorld.Network13.Rail13


static func sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## The terminal record of a bunker, or {}.
static func terminal(w: SimWorld, bunker: int) -> Dictionary:
	return w.sys_state.get(KEY, {}).get("terminals", {}).get(bunker, {})


static func floor_of(w: SimWorld, T: Dictionary) -> Dictionary:
	return U._floor(_rail().entrance_of(w, int(T.bunker)), int(T.floor_id)) if w.entities.has(int(T.bunker)) else {}


## An empty car of this type (trains, sidings, tables).
static func new_car(type: String) -> Dictionary:
	return {"type": type, "goods": {}, "vehicle": {}, "units": [], "craft_id": -1, "squad": [], "people": {}}


## The units that ride in a car: vehicles, then soldiers. (Aircraft stay in the air wing's own books.)
static func car_units(car: Dictionary) -> Array:
	return (car.get("units", []) as Array) + (car.get("squad", []) as Array)


static func is_maglev(row: Dictionary) -> bool:   # a track or a train
	return String(row.get("kind", "")) == MAGLEV


# ---------------------------------------------------------------- the ONE gate of a terminal
## "" = it works, else why no train moves here and nothing is shared. A captured terminal does nothing.
static func shut(w: SimWorld, T: Dictionary) -> String:
	if T.is_empty():
		return BUILD_FIRST
	var floor := floor_of(w, T)
	if floor.is_empty() or String(floor.get("room", {}).get("full13", "")) != C9.TERMINAL:
		return "The maglev terminal was destroyed."
	var bunker := int(T.bunker)
	if _rail().holder(w, bunker) != int(T.owner):
		return "%s is in enemy hands." % _rail().name_of(w, bunker)
	var where: String = _rail().floor_name(w, bunker, int(T.floor_id))
	if floor.has("raid") or floor.has("occupied_by") or int(T.held_by) >= 0:
		return "Raiders are on %s." % where
	if not U.sector_operational(floor):
		return "Crews are repairing %s." % where
	if Floor11.locked(floor):
		return "%s is locked down." % where
	if SimWorld.Network13.Stock13.floor_off(floor.room):
		return "%s is switched off." % where
	return MagAttacks13.shut(w, T)


## "" or why nothing in this terminal obeys its owner: raiders hold its floor. (Its trains outside and its lines still do.)
static func held(w: SimWorld, T: Dictionary) -> String:
	return shut(w, T) if floor_of(w, T).has("occupied_by") else ""


static func open(w: SimWorld, bunker: int) -> bool:
	return shut(w, terminal(w, bunker)) == ""


## "" or why the terminal has no power now (its floor was cut in a shortage, or the bunker has none). Not part of shut(): a line stays a line in a short blackout.
static func power_error(w: SimWorld, T: Dictionary) -> String:
	var floor := floor_of(w, T)
	if floor.is_empty() or not U.bunker_has_power(w, w.entities[int(T.bunker)]) or (floor.get("room", {}) as Dictionary).has("cut13"):
		return "No power in %s." % _rail().name_of(w, int(T.bunker))
	return ""


# ---------------------------------------------------------------- orders
static func _shape_ok(value: Variant, shape: String) -> bool:
	match shape:
		"num":
			return typeof(value) in [TYPE_INT, TYPE_FLOAT]
		"text":
			return typeof(value) == TYPE_STRING
		"flag":
			return typeof(value) == TYPE_BOOL
		"dict":
			return typeof(value) == TYPE_DICTIONARY
		"list":
			return typeof(value) == TYPE_ARRAY and (value as Array).all(func(v): return typeof(v) == TYPE_STRING)
	return false


## Every field of an order has its shape, before anything reads it. `shapes`: SHAPES, or Grid13's own.
static func shape_error(cmd: Dictionary, shapes: Dictionary) -> String:
	var row: Array = shapes.get(String(cmd.get("type", "")), [])
	if row.is_empty() or not _shape_ok(cmd.get("issuer", -1), "num"):
		return NOT_VALID
	for field in row[0]:
		if not cmd.has(field) or not _shape_ok(cmd[field], row[0][field]):
			return NOT_VALID
	for field in row[1]:
		if cmd.has(field) and not _shape_ok(cmd[field], row[1][field]):
			return NOT_VALID
	return ""


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return NOT_ON
	var err := shape_error(cmd, SHAPES)
	if err != "":
		return err
	var fid := int(cmd.get("issuer", -1))
	var bunker := _bunker_of(w, cmd)
	err = SimWorld.Network13.common_error(w, {"issuer": fid, "building_id": bunker})
	if err != "":
		return err
	if int(w.factions[fid].get("stage", 0)) < C9.STAGE:
		return C9.NEEDS_STAGE
	var type := String(cmd.type)
	if type == "maglev13_build":
		return build_error(w, bunker, int(cmd.floor_id))
	if type == "maglev13_take_up":
		return take_up_error(w, fid, int(cmd.link_id))
	if not type in ["maglev13_layout", "maglev13_order"] and terminal(w, bunker).is_empty():
		return BUILD_FIRST
	if type in TRAIN_ORDERS:
		return MagTrains13.command_error(w, cmd, bunker)
	if type in YARD_ORDERS:
		return Yard13.command_error(w, cmd, terminal(w, bunker))
	if type in MODULE_ORDERS:
		return MagModules13.command_error(w, cmd, terminal(w, bunker))
	return MagHeavy13.command_error(w, cmd, terminal(w, bunker))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var bunker := _bunker_of(w, cmd)
	var type := String(cmd.type)
	if type == "maglev13_build":
		_start(w, bunker, int(cmd.floor_id))
	elif type == "maglev13_take_up":
		_take_up(w, int(cmd.link_id), bunker)
	elif type in TRAIN_ORDERS:
		MagTrains13.command(w, cmd, bunker)
	elif type in YARD_ORDERS:
		Yard13.command(w, cmd, terminal(w, bunker))
	elif type in MODULE_ORDERS:
		MagModules13.command(w, cmd, terminal(w, bunker))
	else:
		MagHeavy13.command(w, cmd, terminal(w, bunker))


## The bunker an order speaks for: the one it names; for a track the issuer's end of the link; for a train where it stands, else its home; else any of the issuer's.
static func _bunker_of(w: SimWorld, cmd: Dictionary) -> int:
	var fid := int(cmd.get("issuer", -1))
	if cmd.has("building_id"):
		return int(cmd.building_id)
	var ends: Array = []
	if cmd.has("train_id"):
		var train: Dictionary = w.sys_state.rail13.trains.get(int(cmd.train_id), {})
		ends = [int(train.get("at", -1)), int(train.get("home", -1))]
	elif cmd.has("link_id"):
		ends = _rail()._ends(w, w.sys_state.network13.links.get(int(cmd.link_id), {}))
	for id in ends:
		if int(id) >= 0 and _rail().holder(w, int(id)) == fid:
			return int(id)
	return _rail()._first_bunker(w, fid)


# ---------------------------------------------------------------- the terminal floor (LOG-05a)
## Floors of the bunker that have a type of their own, those being fitted out too: {floor index: type}. FloorTypes13.bunker_view knows only finished ones.
static func types_in(entrance: Dictionary) -> Dictionary:
	var out := {}
	var floors: Array = entrance.get("understrike_floors", [])
	for i in floors.size():
		var room: Dictionary = floors[i].get("room", {})
		var type := String(room.get("full13", room.get("up13", {}).get("type", room.get("type", ""))))
		if room.has("full13") or room.has("up13") or type == C9.TERMINAL or FloorTypes13.C4.FLOORS.has(type) or FloorTypes13.C5.FLOORS.has(type):
			out[i] = type
	return out


## The floor of this bunker that is a terminal or is being fitted out as one, or {}.
static func terminal_floor(entrance: Dictionary) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		if String(floor.get("room", {}).get("type", "")) == C9.TERMINAL:
			return floor
	return {}


## Understrike11: why nothing is surveyed or dug under this bunker, "" = it may be.
static func dig_error(entrance: Dictionary) -> String:
	return "" if terminal_floor(entrance).is_empty() else STAY_DEEPEST


static func build_error(w: SimWorld, bunker: int, floor_id: int) -> String:
	var entrance: Dictionary = w.entities[bunker]
	if int(w.factions[int(entrance.owner)].get("stage", 0)) < C9.STAGE:
		return C9.NEEDS_STAGE
	var floor := U._floor(entrance, floor_id)
	if floor.is_empty():
		return "Select an excavated floor."
	if not terminal_floor(entrance).is_empty():
		return "A bunker has only 1 maglev terminal."
	var index := Floor11.floor_index(entrance, floor_id)
	if index != (entrance.understrike_floors as Array).size() - 1 or w.sys_state.get(U.JOBS, {}).has(bunker):   # a floor being dug under it counts
		return DEEPEST
	if floor.has("room"):
		return "The maglev terminal needs a whole floor: this one already has a room."
	if floor.has("raid") or not U.sector_operational(floor):
		return "Secure this sector first: it is raided, held or damaged."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	if not (floor.get("vehicles", []) as Array).is_empty() or Floor11.reserved_bays(floor) > 0:
		return "Move the vehicles off this floor first: the maglev terminal takes all of it."
	if Works.unfinished(floor).size() > 0:
		return "Finish digging this floor first."
	for work in floor.get("works", []):
		for c in work.get("cells", []):
			var room := FloorTypes13.back_room_at(C9.TERMINAL, Vector2i(c))
			if room != "":
				return "The maglev terminal's %s would stand in the %s: fill it in first." % [room, SimWorld.FullFloor13.work_name(work)]
	var view: Dictionary = FloorTypes13.bunker_view(w, entrance)
	view.floor_types = types_in(entrance)
	var err := FloorTypes13.clash(FloorTypes13.TYPES, view, index, C9.TERMINAL)
	return err if err != "" else SimWorld.Network13.Stock13.can_spend_at(w, entrance, C9.TERMINAL_FLOOR.cost)


static func _start(w: SimWorld, bunker: int, floor_id: int) -> void:
	var entrance: Dictionary = w.entities[bunker]
	if not SimWorld.Network13.Stock13.spend_at(w, entrance, C9.TERMINAL_FLOOR.cost, "maglev13_terminal"):
		return
	var floor := U._floor(entrance, floor_id)
	floor.room = {"id": w._new_id(), "type": C9.TERMINAL, "remaining_ticks": 1 if SimWorld.Construction.instant(w) else int(C9.TERMINAL_FLOOR.ticks)}
	_raise_shafts(w, entrance, Floor11.floor_index(entrance, floor_id))
	U._track(w, entrance)   # Understrike11 counts the fitting down, with power, as for any room
	w.emit("Mag13Started", {"owners": [int(entrance.owner)], "building_id": bunker, "floor_id": floor_id})


## The four shafts above the terminal are kept free from the day it is ordered, so a later module always fits.
static func _raise_shafts(w: SimWorld, entrance: Dictionary, index: int) -> void:
	var rec: Dictionary = w.sys_state.network13.bunkers.get(int(entrance.id), {})
	if not rec.has("shafts"):
		rec.shafts = []
	for sid in C9.TERMINAL_FLOOR.rises:
		var shaft := FloorTypes13.new_shaft(sid, 0, index, [index])
		if not (rec.shafts as Array).any(func(s): return String(s.name) == String(shaft.name)):
			rec.shafts.append(shaft)


static func _drop_shafts(w: SimWorld, bunker: int) -> void:
	var rec: Dictionary = w.sys_state.network13.bunkers.get(bunker, {})
	if rec.has("shafts"):
		var names: Array = C9.TERMINAL_FLOOR.rises.map(func(sid): return String(FloorTypes13.SHAFTS[sid].name))
		rec.shafts = (rec.shafts as Array).filter(func(s): return not names.has(String(s.name)))


## Tests and the practice builder.
static func build_now(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> Dictionary:
	floor.room = {"id": w._new_id(), "type": C9.TERMINAL, "remaining_ticks": 0}
	_raise_shafts(w, entrance, Floor11.floor_index(entrance, int(floor.id)))
	_finish(w, entrance, floor)
	return terminal(w, int(entrance.id))


static func _finish(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	floor.room.full13 = C9.TERMINAL
	var berths := {}
	for b in BERTHS:
		berths[b] = -1
	var bays := {}
	for track in ["A1", "A2"]:
		for i in C9.CARS_MAX:
			bays["%s:%d" % [track, i]] = {"open": true, "hold": "", "job": {}}
	state(w).terminals[int(entrance.id)] = {"bunker": int(entrance.id), "floor_id": int(floor.id), "owner": int(entrance.owner), "hp": C9.TERMINAL_HP, "held_by": -1, "hall": true,
		"berths": berths, "pool": {}, "siding": {"H1": [], "H2": []}, "tables": {"T1": {"st": "idle", "t": 0, "car": {}}, "T2": {"st": "idle", "t": 0, "car": {}}},
		"bays": bays, "lanes": {}, "actors": {}, "lift": {"at": 0, "t": 0, "load": -1, "on": true}, "mods": {}, "heavy": {}, "jobs": [],
		"sub": {"hp": C9.SUB_HP, "trip_until": 0, "on": true}}
	w.emit("Mag13Built", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": int(floor.id)})


## Once a second, over bunker records only: a terminal whose fitting has run out is opened; one whose floor was cleared or wrecked is gone, with its shafts.
static func _tick_floors(w: SimWorld) -> void:
	for id in sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		var floor := terminal_floor(entrance)
		if not floor.is_empty():
			if int(floor.room.get("remaining_ticks", 0)) == 0 and not floor.room.has("full13") and SimWorld.Network13.plays(w, int(entrance.owner)):
				_finish(w, entrance, floor)
		elif not entrance.is_empty():
			if not terminal(w, int(id)).is_empty():
				lose_terminal(w, int(id), -1, "Its floor was cleared.")
			elif (w.sys_state.network13.bunkers[id].get("shafts", []) as Array).any(func(s): return String(s.name) == String(FloorTypes13.SHAFTS.terminal_lift.name)):
				_drop_shafts(w, int(id))   # lost before it was finished


## Entry point (LOG-05h; a cleared floor comes here too): the terminal and all that stands in it are gone, once. The caller takes the floor's room away.
static func lose_terminal(w: SimWorld, bunker: int, by: int, reason: String) -> void:
	var T := terminal(w, bunker)
	if T.is_empty():
		return
	var trains: Dictionary = w.sys_state.rail13.trains
	for id in sorted(trains):
		if is_maglev(trains[id]) and int(trains[id].at) == bunker:
			SimWorld.Network13.Rail13.Trains13.destroy(w, int(id), by, reason)
	_lose_contents(w, T, _rail().entrance_of(w, bunker), by)
	_drop_shafts(w, bunker)
	w.emit("Mag13Lost", {"owners": [int(T.owner)], "building_id": bunker, "floor_id": int(T.floor_id), "what": "terminal", "reason": reason, "by": by})


## Vehicles, squads and cars in the hall die with it; goods in parked cars leave the ledger. The record goes first: nobody counts them twice.
static func _lose_contents(w: SimWorld, T: Dictionary, entrance: Dictionary, by: int) -> void:
	state(w).terminals.erase(int(T.bunker))
	Yard13.forget(w, T)
	MagModules13.lose_all(w, T, by)
	MagHeavy13.forget(w, T)
	for id in w.sys_state.rail13.trains:   # one that calls it home looks for another
		var train: Dictionary = w.sys_state.rail13.trains[id]
		if is_maglev(train) and int(train.home) == int(T.bunker):
			train.home = -1
	for car in parked_cars(T):
		for key in sorted(car.goods):
			SimWorld.Network13.Stock13._lose(w, int(T.owner), String(key), int(car.goods[key]), int(T.bunker), "destroyed")
	SimWorld.Network13.Rail13.Trains13.lose_units(w, MagHeavy13.with_riders(units_in(T)), Vector2(entrance.get("pos", Vector2.ZERO)), by, "maglev13_terminal_lost")


## Cars off a train: on the sidings and the transfer tables.
static func parked_cars(T: Dictionary) -> Array:
	var out: Array = []
	for side in ["H1", "H2"]:
		out.append_array(T.siding[side])
	for t in ["T1", "T2"]:
		if not (T.tables[t].car as Dictionary).is_empty():
			out.append(T.tables[t].car)
	return out


## Every unit inside a terminal: driving or walking in the hall, in parked cars, on the heavy strip.
static func units_in(T: Dictionary) -> Array:
	var out: Array = []
	for id in sorted(T.actors):
		if not (T.actors[id].get("unit", {}) as Dictionary).is_empty():
			out.append(T.actors[id].unit)
		out.append_array(T.actors[id].get("units", []))
	for car in parked_cars(T):
		out.append_array(car_units(car))
	out.append_array(MagModules13.units_in(T))
	out.append_array(MagHeavy13.units_in(T))
	return out


## FullFloor13: why the terminal's floor may not be cleared now, "" = it may.
static func clear_error(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var T := terminal(w, int(entrance.id))
	if T.is_empty() or int(T.floor_id) != int(floor.get("id", -2)):
		return ""
	if BERTHS.any(func(b): return int(T.berths[b]) >= 0):
		return "A train stands in the maglev terminal or is on its way to it."
	if not MagModules13.here(T).is_empty():
		return "Empty the maglev terminal first: aircraft stand in its air transfer hangar."
	return "" if units_in(T).is_empty() and parked_cars(T).is_empty() else "Empty the maglev terminal first: vehicles or cars stand in it."


## The page of the floor, on the button that clears it: what goes with the terminal and is not paid back, "" = nothing.
static func clear_loss(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var T := terminal(w, int(entrance.id)) if on(w) else {}
	if T.is_empty() or int(T.floor_id) != int(floor.get("id", -2)):
		return ""
	var out: Array = MagModules13.ORDER.filter(func(m): return MagModules13.has(T, m)).map(func(m): return String(C9.MODULES[m].name))
	for job in T.jobs:
		out.append("the train being made up" if String(job.what) == "train" else "%s, still being built" % C9.MODULES[job.module].name if job.has("module") else "work in progress")
	var spare := 0
	for type in T.pool:
		spare += int(T.pool[type])
	if spare > 0:
		out.append("%d spare %s" % [spare, "car" if spare == 1 else "cars"])
	return "" if out.is_empty() else "\nLost with it, nothing paid back: %s." % "; ".join(out)


# ---------------------------------------------------------------- track (LOG-05b). Rail13 lays, cuts and damages it; what only a maglev needs is here
## Rail13.lay_error, once the link is lined: both ends need a terminal of this side.
static func lay_error(w: SimWorld, fid: int, link: Dictionary) -> String:
	for end in _rail()._ends(w, link):
		var T := terminal(w, int(end))
		if T.is_empty() or int(T.owner) != fid:
			return "Both ends need a maglev terminal."
	return ""


## Rail13._lay, a new track: its throats, fixed now and never worked out anew, and its power line.
static func on_lay(w: SimWorld, track: Dictionary) -> void:
	track.side = [side_at(w, int(track.a), int(track.b), int(track.link)), side_at(w, int(track.b), int(track.a), int(track.link))]
	track.line = {"hp": [], "cut": [], "done": 0}


## By which throat a link comes into the terminal of `bunker`: where the other bunker lies.
static func side_at(w: SimWorld, bunker: int, other: int, link_id: int) -> String:
	var here := int(_rail().entrance_of(w, bunker).get("cell", Vector2i.ZERO).x)
	var there := int(_rail().entrance_of(w, other).get("cell", Vector2i.ZERO).x)
	var equal: Array = []
	for id in sorted(w.sys_state.network13.links):
		var ends: Array = _rail()._ends(w, w.sys_state.network13.links[id])
		if ends.has(bunker) and int(_rail().entrance_of(w, int(ends[0]) if int(ends[1]) == bunker else int(ends[1])).get("cell", Vector2i(-1, -1)).x) == there:
			equal.append(int(id))
	return MagPlan13.throat_side(here, there, link_id, equal)


## The throat of this terminal a laid track uses, "W" or "E"; "" when it does not end there.
static func throat(track: Dictionary, bunker: int) -> String:
	return String(track.side[0]) if int(track.a) == bunker else String(track.side[1]) if int(track.b) == bunker else ""


## Rail13._lay_step: a tile is laid or relaid; its piece of the power line is whole again.
static func on_tile(track: Dictionary, tile: int) -> void:
	track.line.done = int(track.done)
	track.line.cut.erase(tile)
	for i in range((track.line.hp as Array).size() - 1, -1, -1):
		if int(track.line.hp[i][0]) == tile:
			track.line.hp.remove_at(i)


static func track_done(w: SimWorld, track: Dictionary) -> void:
	w.emit("Mag13TrackDone", {"owners": [int(track.owner)], "link_id": int(track.link)})


## Rail13.passes for this kind (the track is whole already): an open terminal at both ends of the link. A train runs through one on its by-pass, without a stop.
static func passes(w: SimWorld, a: int, b: int) -> bool:
	return open(w, a) and open(w, b)


static func take_up_error(w: SimWorld, fid: int, link_id: int) -> String:
	var link: Dictionary = w.sys_state.network13.links.get(link_id, {})
	if not link.is_empty() and _rail().mag_secret(w, fid, link):
		return "This link carries no track."
	if not link.is_empty() and int(link.get("owner", fid)) != fid:
		return SimWorld.Network13.Links13.NOT_BORED_BY_YOU
	var track: Dictionary = w.sys_state.rail13.tracks.get(link_id, {})
	if link.is_empty() or track.is_empty():
		return "This link carries no track."
	if int(track.owner) != fid or not _rail()._ends(w, link).any(func(b): return int(b) >= 0 and _rail().holder(w, int(b)) == fid):
		return "This link does not end at a bunker of yours."
	if int(track.lock) >= 0 or _rail().in_link(w, link_id):
		return "A train is on this link: wait until it has left."
	return ""


## Rail or maglev: crews take it out at once, and half the ore of every standing tile comes back to the issuer's end (what its Storage cannot hold stays above ground).
static func _take_up(w: SimWorld, link_id: int, bunker: int) -> void:
	var track: Dictionary = w.sys_state.rail13.tracks[link_id]
	var ends: Array = _rail()._ends(w, w.sys_state.network13.links[link_id])
	if not ends.has(bunker) or _rail().holder(w, bunker) != int(track.owner):
		for id in ends:
			if int(id) >= 0 and _rail().holder(w, int(id)) == int(track.owner):
				bunker = int(id)
				break
	var ore := take_up_ore(track)
	w.sys_state.rail13.tracks.erase(link_id)
	if ore > 0:
		w.credit(int(track.owner), {"ore": ore}, "maglev13_take_up")
		SimWorld.Network13.Stock13.put(w, w.entities[bunker], "ore", ore)
	w.emit("Mag13TakenUp", {"owners": [int(track.owner)], "link_id": link_id, "building_id": bunker, "kind": String(track.kind), "ore": ore})


static func take_up_ore(track: Dictionary) -> int:
	return (int(track.done) - (track.cut as Array).size()) * int(FloorTypes13.C4.kind(String(track.kind)).ore) * C9.TAKE_UP_PCT / 100


# ---------------------------------------------------------------- tick and hooks
## Network13.tick, after the air wing.
static func tick(w: SimWorld) -> void:
	if w.tick % LOOK_TICKS == 0:
		_tick_floors(w)
	var terminals: Dictionary = state(w).terminals
	for id in sorted(terminals):
		if not terminals.has(id):
			continue
		var T: Dictionary = terminals[id]
		Yard13.step(w, T)
		MagModules13.step(w, T)
		MagHeavy13.step(w, T)
		MagAttacks13.step(w, T)
	MagAttacks13.tick(w)
	MagTrains13.tick(w)


## Network13.on_entrance_destroyed, before Rail13's line (which destroys the trains that stand there).
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	if not on(w):
		return
	MagTrains13.on_bunker_lost(w, entrance, killer)
	var T := terminal(w, int(entrance.id))
	if not T.is_empty():
		_lose_contents(w, T, entrance, killer)
		w.emit("Mag13Lost", {"owners": [int(T.owner)], "building_id": int(entrance.id), "floor_id": int(T.floor_id), "what": "terminal", "reason": "It was destroyed with its bunker.", "by": killer})


## Trains13._forget: the train is gone; every berth it holds or has booked is free.
static func forget_train(w: SimWorld, train: Dictionary) -> void:
	for id in sorted(state(w).terminals):
		var berths: Dictionary = state(w).terminals[id].berths
		for b in BERTHS:
			if int(berths[b]) == int(train.id):
				berths[b] = -1
	MagTrains13.forgotten(w, train)


## Units in the terminals (those in trains are Rail13.riders' own): [{unit, at}].
static func riders(w: SimWorld) -> Array:
	var out: Array = []
	if on(w):
		for id in sorted(state(w).terminals):
			for unit in units_in(state(w).terminals[id]):
				out.append({"unit": unit, "at": "maglev terminal:%d" % int(id)})
	return out


## power13: what the maglev draws in this bunker beside the terminal floor itself (consumers has that): rows {cls, load, type, floor_id, floor, ref}.
## ref: a dictionary of the state that gets `cut13` when the row goes without; whoever adds a row takes it off again.
static func power_rows(w: SimWorld, entrance: Dictionary) -> Array:
	if not on(w):
		return []
	var out: Array = MagTrains13.power_rows(w, int(entrance.id))
	var T := terminal(w, int(entrance.id))
	if not T.is_empty():
		out.append_array(MagModules13.power_rows(w, T))
		out.append_array(MagHeavy13.power_rows(w, T))
	return out


## Everything the maglev page shows for side fid; {} for a side without it. Fresh rows, nothing of the state itself.
static func page(w: SimWorld, fid: int) -> Dictionary:
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return {}
	var out := {"terminals": [], "building": [], "tracks": [], "trains": MagTrains13.rows(w, fid), "layouts": (state(w).layouts.get(fid, []) as Array).duplicate(true)}
	for id in sorted(w.sys_state.network13.bunkers):
		if _rail().holder(w, int(id)) != fid:
			continue
		var T := terminal(w, int(id))
		var floor := terminal_floor(w.entities[id])
		if not T.is_empty():
			out.terminals.append({"bunker": int(id), "name": _rail().name_of(w, int(id)), "floor_id": int(T.floor_id), "reason": shut(w, T), "power": power_error(w, T),
				"hp": int(T.hp), "max_hp": C9.TERMINAL_HP, "berths": T.berths.duplicate(), "pool": T.pool.duplicate(), "jobs": T.jobs.duplicate(true), "modules": MagModules13.rows(w, T)}.merged(MagAttacks13.row(w, T)))
		elif not floor.is_empty():
			out.building.append({"bunker": int(id), "name": _rail().name_of(w, int(id)), "floor_id": int(floor.id), "left": int(floor.room.get("remaining_ticks", 0)), "total": int(C9.TERMINAL_FLOOR.ticks)})
	for id in sorted(w.sys_state.network13.links):
		var link: Dictionary = w.sys_state.network13.links[id]
		if int(link.get("owner", fid)) != fid:
			continue
		var ends: Array = _rail()._ends(w, link)
		var track: Dictionary = w.sys_state.rail13.tracks.get(id, {})
		var bunker: int = ends[0] if int(ends[0]) >= 0 and _rail().holder(w, int(ends[0])) == fid else ends[1]
		out.tracks.append({"link_id": int(id), "a": int(ends[0]), "b": int(ends[1]), "a_name": _rail().name_of(w, int(ends[0])), "b_name": _rail().name_of(w, int(ends[1])), "kind": String(track.get("kind", "")),
			"done": int(track.get("done", 0)), "length": int(link.length), "cut": (track.get("cut", []) as Array).size(), "laying": bool(track.get("laying", false)), "reason": String(track.get("pause", "")),
			"train": int(track.get("lock", -1)), "lay_error": _rail().lay_error(w, fid, int(id), bunker, MAGLEV), "take_up_error": take_up_error(w, fid, int(id)), "take_up_ore": take_up_ore(track) if not track.is_empty() else 0}.merged(MagAttacks13.track_row(w, track)))
	return out


# ---------------------------------------------------------------- books
## Broken maglev rules in plain words, [] when all is well (joined into Network13.count_check).
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	var trains: Dictionary = w.sys_state.rail13.trains
	for id in sorted(state(w).terminals):
		var T: Dictionary = state(w).terminals[id]
		if int(T.bunker) != int(id) or not w.entities.has(id):
			errors.append("Terminal %d has no bunker." % int(id))
			continue
		if floor_of(w, T).is_empty():
			errors.append("Terminal %d has no floor." % int(id))
		var seen := {}
		for b in BERTHS:
			var train := int(T.berths[b])
			if train >= 0 and (not trains.has(train) or not is_maglev(trains[train])):
				errors.append("Terminal %d keeps %s for train %d, which is gone." % [int(id), b, train])
			if train >= 0 and seen.has(train):
				errors.append("Train %d holds two tracks of terminal %d." % [train, int(id)])
			seen[train] = true
		for side in ["H1", "H2"]:
			if (T.siding[side] as Array).size() > C9.SIDING_MAX:
				errors.append("Terminal %d has more than %d cars on %s." % [int(id), C9.SIDING_MAX, side])
		for type in T.pool:
			if int(T.pool[type]) < 0 or not C9.CARS.has(type):
				errors.append("Terminal %d has %d cars of %s." % [int(id), int(T.pool[type]), type])
		errors.append_array(Yard13.check(w, T))
		errors.append_array(MagModules13.check(w, T))
		errors.append_array(MagHeavy13.check(w, T))
		errors.append_array(MagAttacks13.check(w, T))
	for id in sorted(w.sys_state.rail13.tracks):
		var track: Dictionary = w.sys_state.rail13.tracks[id]
		if is_maglev(track) and (not track.has("side") or int(track.get("line", {}).get("done", -1)) != int(track.done)):
			errors.append("Maglev track %d has no throat, or its power line does not keep up with it." % int(id))
	errors.append_array(MagTrains13.check(w))
	return errors
