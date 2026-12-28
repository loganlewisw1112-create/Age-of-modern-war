extends RefCounted
## G13 slice 4 LOG-04: the freight lift beside the main lift (plan/s4.md). One a bunker, built with its station; it runs between the surface and the station's floor.
## sys_state.rail13.lifts[bunker] = {id, bunker, owner, state idle | boarding | moving | leaving, up, run (id of this trip), want [unit ids], units [unit], pos, brake,
##   jam, limit, reason, reserve?, off?: {at, ids, points}: vehicles on the raised deck and where they drive at tick `at`}. pos: quarter ticks of travel from the surface (0) to the floor (_deep): 4 a tick with power, 1 without after the brakes held a while.
## A vehicle is on the floor or the map, or in `units`, never both. Whatever stops the lift, the vehicles stay in `units` until one of its two doors opens.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Transport = preload("res://sim/systems/transport.gd")

const SURFACE := "surface"
const DECK_X := [0.0, -0.95, 0.95]   # tiles from the middle of the deck on the surface, in the order of `units` (rail_surface13 draws them so)
const DECK_FACING := -PI / 2.0        # nose to the back of the hatch
const OFF_TICKS := 10                 # PROVISIONAL: half a second on the deck before they drive off
const RIDE_KEY := "rail13_lift"   # on a vehicle's floor order (up) or on the vehicle itself (down): the run it was called for


static func _rail() -> GDScript:
	return SimWorld.Network13.Rail13


static func add(w: SimWorld, bunker: int, owner: int) -> void:
	w.sys_state.rail13.lifts[bunker] = {"id": bunker, "bunker": bunker, "owner": owner, "state": "idle", "up": true, "run": -1, "want": [], "units": [], "pos": 0,
		"brake": 0, "jam": 0, "limit": 0, "reason": ""}


static func _station(w: SimWorld, lift: Dictionary) -> Dictionary:
	return w.sys_state.rail13.stations.get(int(lift.bunker), {})


static func _deep(w: SimWorld, lift: Dictionary) -> int:
	return 4 * C4.LIFT_FLOOR_TICKS * maxi(1, Floor11.floor_index(w.entities[int(lift.bunker)], int(_station(w, lift).floor_id)) + 1)


# ---------------------------------------------------------------- order
static func lift_error(w: SimWorld, bunker: int, ids: Variant, to: Variant) -> String:
	var lift: Dictionary = w.sys_state.rail13.lifts.get(bunker, {})
	if lift.is_empty():
		return "Build a rail station in this bunker first: the freight lift comes with it."
	var st := _station(w, lift)
	var shut: String = _rail().station_shut(w, st)
	if shut != "":
		return shut
	var up := typeof(to) == TYPE_STRING and String(to) == SURFACE
	if not up and (not typeof(to) in [TYPE_INT, TYPE_FLOAT] or int(to) != int(st.floor_id)):
		return "The freight lift runs between the surface and %s." % _rail().floor_name(w, bunker, int(st.floor_id))
	if String(lift.state) != "idle":
		return "The freight lift is in use."
	if int(lift.jam) > 0:
		return "Crews are freeing the freight lift."
	var entrance: Dictionary = w.entities[bunker]
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	if not (ids is Array) or (ids as Array).is_empty() or (ids as Array).any(func(i): return not typeof(i) in [TYPE_INT, TYPE_FLOAT]):
		return "Choose the vehicles."
	if ids.size() > C4.DECK.size():
		return "The freight lift takes %d vehicles at a time." % C4.DECK.size()
	var bays := 0
	var seen := {}
	for raw in ids:
		var id := int(raw)
		var unit := _find(w, bunker, st, id, up)
		if unit.is_empty() or seen.has(id):
			return "Park the vehicles on %s, the station's floor." % _rail().floor_name(w, bunker, int(st.floor_id)) if up \
				else "Choose ground vehicles of yours within %d tiles of the entrance." % int(C4.LIFT_REACH)
		seen[id] = true
		var err := _ride_error(w, unit, up)
		if err != "":
			return err
		bays += _rail().bays_of(unit)
	if up and _exits(w, entrance).size() < ids.size():
		return "Clear the ground round the entrance."
	if not up and not SimWorld.FullFloor13.fits(_rail().station_floor(w, st), bays):
		return "%s has too few free vehicle bays." % _rail().floor_name(w, bunker, int(st.floor_id))
	return ""


static func _find(w: SimWorld, bunker: int, st: Dictionary, id: int, up: bool) -> Dictionary:
	if up:
		return _on_floor(_rail().station_floor(w, st), id)
	var unit: Dictionary = w.entities.get(id, {})
	if String(unit.get("kind", "")) != "unit" or int(unit.owner) != int(st.owner) or Content.unit(String(unit.def)).get("move_class") != "vehicle" \
			or unit.has("garrisoned_in") or unit.has("understrike_boarding") or Vector2(unit.pos).distance_to(Vector2(w.entities[bunker].pos)) > C4.LIFT_REACH:
		return {}
	return unit


static func _ride_error(w: SimWorld, unit: Dictionary, up: bool) -> String:
	var name: String = _rail().unit_name(unit)
	if not SimWorld.Network13.Trips13._lift_ok(unit) or _rail().bays_of(unit) >= C4.WIDE_BAYS:
		return "The %s is too big for the freight lift." % name
	if not up and unit.has(SimWorld.Ugv13.KEY) and not SimWorld.Ugv13.linked(w, unit[SimWorld.Ugv13.KEY]):
		return "The %s has no control link: it does not drive onto the lift. Bring it into range of a UGV Works or a command vehicle." % name
	if up and SimWorld.Network13.Trips13.carrier_busy(w, int(unit.id)):
		return "The %s is busy with another job." % name
	return ""


## Free ground round the entrance, from the far side of the list: the main lift takes the near side.
static func _exits(w: SimWorld, entrance: Dictionary) -> Array:
	var points := U._lift_positions(w, entrance, true)
	points.reverse()
	return points


static func start(w: SimWorld, bunker: int, ids: Array, to: Variant) -> void:
	var lift: Dictionary = w.sys_state.rail13.lifts[bunker]
	var st := _station(w, lift)
	var entrance: Dictionary = w.entities[bunker]
	lift.up = typeof(to) == TYPE_STRING
	lift.state = "boarding"
	lift.run = w._new_id()
	lift.want = ids.map(func(i): return int(i))
	lift.want.sort()
	lift.limit = w.tick + C4.BOARD_LIMIT
	lift.pos = _deep(w, lift) if bool(lift.up) else 0
	lift.brake = 0
	lift.reason = ""
	var points := U._lift_positions(w, entrance)
	points.reverse()
	var bays := 0
	for i in (lift.want as Array).size():
		var unit := _find(w, bunker, st, int(lift.want[i]), bool(lift.up))
		bays += _rail().bays_of(unit)
		if bool(lift.up):
			Floor11._dequeue(entrance, int(unit.id))
			_rail().Trains13.let_go(w, unit)   # it no longer waits for a train
			unit.uorder = {"type": "move", "floor_id": int(st.floor_id), "target": C4.LIFT_POINT, "path": [], "phase": "plan", RIDE_KEY: int(lift.run)}
		else:
			unit.order = {"type": "idle"}
			unit.target = -1
			unit.erase("patrol")
			unit.erase("guard")
			unit[RIDE_KEY] = int(lift.run)
			if not points.is_empty() and not _at_entrance(entrance, unit):
				Movement.order_path(w, unit, points[i % points.size()])
	if not bool(lift.up):
		_rail().hold_bays(w, lift, int(lift.run), bunker, int(st.floor_id), bays)
	U._track(w, entrance)


# ---------------------------------------------------------------- tick
static func tick(w: SimWorld, lift: Dictionary) -> void:
	if lift.has("off"):
		_tick_off(w, lift)
	if int(lift.jam) > 0:
		if U.bunker_has_power(w, w.entities[int(lift.bunker)]):
			lift.jam = int(lift.jam) - 1
		if String(lift.state) in ["moving", "leaving"]:
			_say(w, lift, "Crews are freeing the freight lift.")
			return
	match String(lift.state):
		"boarding":
			_tick_boarding(w, lift)
		"moving":
			_tick_moving(w, lift)
		"leaving":
			_tick_leaving(w, lift)


static func _say(w: SimWorld, lift: Dictionary, reason: String) -> void:
	if String(lift.reason) == reason:
		return
	lift.reason = reason
	if reason != "":
		w.emit("Rail13LiftStopped", {"owners": [int(lift.owner)], "building_id": int(lift.bunker), "count": (lift.units as Array).size(), "reason": reason})


## The bunker changed hands: the lift only goes up now, and only to let its owner's vehicles out.
static func _lost_hands(w: SimWorld, lift: Dictionary) -> bool:
	return _rail().holder(w, int(lift.bunker)) != int(lift.owner)


static func _tick_boarding(w: SimWorld, lift: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(lift.bunker)]
	var st := _station(w, lift)
	var floor: Dictionary = _rail().station_floor(w, st)
	var late: bool = w.tick >= int(lift.limit) or _rail().station_shut(w, st) != ""
	var coming := false
	for id in (lift.want as Array).duplicate():
		if _aboard(lift, int(id)):
			continue
		var unit: Dictionary = _on_floor(floor, int(id)) if bool(lift.up) else w.entities.get(int(id), {})
		if unit.is_empty() or late or not _still_called(lift, unit):
			_let_go(w, lift, unit, int(id))
		elif bool(lift.up) and unit.has("ufp") and (unit.ufp as Vector2).distance_to(C4.LIFT_POINT) <= C4.AT_POINT:
			_rail().lift_off(floor, unit)
			lift.units.append(unit)
		elif not bool(lift.up) and _at_entrance(entrance, unit):
			Movement.stop_path(unit)
			w.entities.erase(int(unit.id))
			unit.erase(RIDE_KEY)
			lift.units.append(unit)
			Transport._invalidate(w)
			w.cache.erase("transport")
		else:
			coming = true
	if coming:
		return
	if (lift.units as Array).is_empty():
		_done(w, lift)
	else:
		lift.state = "moving"


static func _aboard(lift: Dictionary, id: int) -> bool:
	return (lift.units as Array).any(func(u): return int(u.id) == id)


static func _on_floor(floor: Dictionary, id: int) -> Dictionary:
	for unit in floor.get("vehicles", []):
		if int(unit.id) == id:
			return unit
	return {}


## The player ordering the vehicle elsewhere takes it off the list.
static func _still_called(lift: Dictionary, unit: Dictionary) -> bool:
	if bool(lift.up):
		return int(unit.get("uorder", {}).get(RIDE_KEY, -1)) == int(lift.run)
	return int(unit.get(RIDE_KEY, -1)) == int(lift.run) and String(unit.get("order", {}).get("type", "idle")) in ["idle", "move"]


static func _at_entrance(entrance: Dictionary, unit: Dictionary) -> bool:
	return Vector2(unit.pos).distance_to(Vector2(entrance.pos)) <= float(entrance.size) * 0.5 + 1.6


static func _let_go(w: SimWorld, lift: Dictionary, unit: Dictionary, id: int) -> void:
	lift.want.erase(id)
	if int(unit.get("uorder", {}).get(RIDE_KEY, -1)) == int(lift.run):
		unit.erase("uorder")
	unit.erase(RIDE_KEY)
	var hold: Dictionary = lift.get("reserve", {})
	if hold.is_empty():
		return
	var need := 0   # the bays held below are those of the vehicles still coming and aboard
	for u in lift.units:
		need += _rail().bays_of(u)
	for other in lift.want:
		if not _aboard(lift, int(other)) and w.entities.has(int(other)):
			need += _rail().bays_of(w.entities[int(other)])
	_rail().hold_bays(w, lift, int(lift.run), int(hold.entrance), int(hold.floor_id), need)


static func _tick_moving(w: SimWorld, lift: Dictionary) -> void:
	if _lost_hands(w, lift):
		lift.up = true
	var step := 4
	if U.bunker_has_power(w, w.entities[int(lift.bunker)]):
		lift.brake = 0
		if String(lift.reason).begins_with("No power") or String(lift.reason).begins_with("Crews"):
			_say(w, lift, "")
	else:
		lift.brake = int(lift.brake) + 1
		if int(lift.brake) <= C4.LIFT_BRAKE_TICKS:
			_say(w, lift, "No power: the brakes hold the freight lift.")
			return
		_say(w, lift, "No power: crews wind the freight lift to the next door by hand.")
		step = 1
	var goal := 0 if bool(lift.up) else _deep(w, lift)
	lift.pos = maxi(goal, int(lift.pos) - step) if bool(lift.up) else mini(goal, int(lift.pos) + step)
	if int(lift.pos) == goal:
		lift.state = "leaving"


## At a door, once a second: it opens, or the lift turns to the other one; with both shut it stands here and says so.
static func _tick_leaving(w: SimWorld, lift: Dictionary) -> void:
	if (w.tick + int(lift.bunker)) % C4.RETRY_TICKS != 0:
		return
	var above := "" if _exits(w, w.entities[int(lift.bunker)]).size() >= (lift.units as Array).size() else "the ground round the entrance is blocked."
	var below := _open_below(w, lift)
	var why := above if bool(lift.up) else below
	if why == "":
		if bool(lift.up):
			_drive_out(w, lift)
		else:
			_drive_in(w, lift)
	elif (below if bool(lift.up) else above) == "":
		lift.up = not bool(lift.up)
		lift.state = "moving"
		_say(w, lift, "The freight lift turns back: %s" % why)
	else:
		_say(w, lift, "The freight lift waits: %s" % why)


## "" when the vehicles can drive off below: the station works and there is a bay for each (held, or free now).
static func _open_below(w: SimWorld, lift: Dictionary) -> String:
	var st := _station(w, lift)
	var shut: String = _rail().station_shut(w, st)
	if shut != "":
		return shut
	var bays := 0
	for unit in lift.units:
		bays += _rail().bays_of(unit)
	var floor: Dictionary = _rail().station_floor(w, st)
	if not SimWorld.FullFloor13.fits(floor, bays, {}, int(lift.run)):
		return "%s has too few free vehicle bays." % _rail().floor_name(w, int(lift.bunker), int(floor.id))
	return "" if (C4.DECK as Array).slice(0, (lift.units as Array).size()).all(func(p): return _rail().point_clear(floor, p, 0.8)) else "a vehicle stands on the deck's place."


## Where the hatch lies: the first free 3 x 3 place that touches the entrance, on the side where the lift sets vehicles down; (-1, -1) when there is none.
static func hatch_cell(w: SimWorld, e: Dictionary) -> Vector2i:
	var n := int(e.size)
	var c: Vector2i = e.cell
	var mid := (n - 3) / 2
	for at in [c + Vector2i(mid, n), c + Vector2i(n, mid), c + Vector2i(-3, mid), c + Vector2i(mid, -3), c + Vector2i(n, n), c + Vector2i(-3, n),
			c + Vector2i(n, -3), c + Vector2i(-3, -3)]:
		var ok := true
		for i in 9:
			var q: Vector2i = at + Vector2i(i % 3, i / 3)
			ok = ok and w.in_bounds(q) and not SimWorld.Construction.building_at_cell(w, q) and Movement.is_passable(w, q, "vehicle")
		if ok:
			return at
	return Vector2i(-1, -1)


## The vehicles' places on the raised deck, as the picture shows them; [] without a hatch or when something stands there (then they come out at the ring).
static func deck_places(w: SimWorld, entrance: Dictionary, count: int) -> Array:
	var at := hatch_cell(w, entrance)
	if at == Vector2i(-1, -1):
		return []
	var out := range(count).map(func(i): return Vector2(at) + Vector2(1.5 + float(DECK_X[i % DECK_X.size()]), 1.6))
	for unit in SimWorld.SimIndex.of(w, "unit"):
		if out.any(func(p): return (unit.pos as Vector2).distance_squared_to(p) < 0.64):   # 0.8 of a tile: closer than two on the deck
			return []
	return out


static func _drive_out(w: SimWorld, lift: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(lift.bunker)]
	var points := _exits(w, entrance)
	var units: Array = lift.units
	lift.units = []
	var deck := deck_places(w, entrance, units.size())
	if not deck.is_empty():
		for unit in units:
			unit.facing = DECK_FACING
	U._return_vehicles(w, units, points if deck.is_empty() else deck)
	for unit in units:
		unit.order = {"type": "idle"}
	if deck.is_empty():
		_drive_off(w, entrance, units, points)
	else:
		lift.off = {"at": w.tick + OFF_TICKS, "ids": units.map(func(u): return int(u.id)), "points": points.slice(0, units.size())}
	_arrived(w, lift, units.size())


## From the deck or the ring to open ground clear of the ramp; off the deck in any case.
static func _drive_off(w: SimWorld, entrance: Dictionary, units: Array, points: Array) -> void:
	for i in units.size():
		var unit: Dictionary = units[i]
		var goal: Vector2 = points[i] + (Vector2(points[i]) - Vector2(entrance.pos)).normalized() * 2.0
		if w.in_bounds(w.cell_of(goal)) and Movement.is_passable_e(w, unit, w.cell_of(goal)):
			Movement.order_path(w, unit, goal)
		elif Vector2(unit.pos).distance_to(points[i]) > 0.5:
			Movement.order_path(w, unit, points[i])


## The vehicles that stood a moment on the deck drive off it, but for those the player ordered elsewhere meanwhile.
static func _tick_off(w: SimWorld, lift: Dictionary) -> void:
	if w.tick < int(lift.off.at):
		return
	var units: Array = []
	var points: Array = []
	for i in (lift.off.ids as Array).size():
		var unit: Dictionary = w.entities.get(int(lift.off.ids[i]), {})
		if not unit.is_empty() and String(unit.order.get("type", "")) == "idle" and not bool(unit.get("moving", false)) and not unit.has(RIDE_KEY):
			units.append(unit)
			points.append(lift.off.points[i])
	lift.erase("off")
	_drive_off(w, w.entities[int(lift.bunker)], units, points)


static func _drive_in(w: SimWorld, lift: Dictionary) -> void:
	var units: Array = lift.units
	lift.units = []
	var floor: Dictionary = _rail().station_floor(w, _station(w, lift))
	for i in units.size():
		_rail().set_down(w, lift, int(lift.run), int(lift.bunker), floor, units[i], C4.DECK[i])
	_arrived(w, lift, units.size())


static func _arrived(w: SimWorld, lift: Dictionary, count: int) -> void:
	w.emit("Rail13LiftArrived", {"owners": [int(lift.owner)], "building_id": int(lift.bunker), "up": bool(lift.up), "count": count})
	_done(w, lift)


static func _done(w: SimWorld, lift: Dictionary) -> void:
	_rail().free_bays(w, lift, int(lift.run))
	lift.state = "idle"
	lift.want = []
	lift.run = -1
	lift.reason = ""


# ---------------------------------------------------------------- attacks and losses
## Entry point (DEF-02): a hit jams the lift for a while; the brakes hold it where it is, with all aboard.
static func jam(w: SimWorld, bunker: int, ticks := C4.LIFT_JAM, _by := -1) -> bool:
	var lift: Dictionary = w.sys_state.rail13.lifts.get(bunker, {}) if w.sys_state.has("rail13") else {}
	if lift.is_empty() or ticks <= 0:
		return false
	lift.jam = maxi(int(lift.jam), ticks)
	return true


## The bunker is destroyed: the vehicles in the lift go with it, as those in the main lift and on the floors.
static func on_bunker_lost(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var bunker := int(entrance.id)
	var lift: Dictionary = w.sys_state.rail13.lifts.get(bunker, {})
	if lift.is_empty():
		return
	for id in lift.want:
		if w.entities.has(int(id)):
			w.entities[int(id)].erase(RIDE_KEY)
	var units: Array = lift.units
	lift.units = []
	if not units.is_empty():
		_rail().Trains13.lose_units(w, units, entrance.pos, killer, "bunker_entrance_destroyed")
		w.emit("Rail13LiftLost", {"owners": [int(lift.owner)], "building_id": bunker, "count": units.size()})


# ---------------------------------------------------------------- read side (pure)
## 0 at the surface, 1 at the station's floor.
static func depth(w: SimWorld, lift: Dictionary) -> float:
	return float(lift.pos) / float(_deep(w, lift))


static func row(w: SimWorld, lift: Dictionary) -> Dictionary:
	return {"bunker": int(lift.bunker), "name": _rail().name_of(w, int(lift.bunker)), "state": String(lift.state), "up": bool(lift.up), "depth": depth(w, lift),
		"aboard": (lift.units as Array).map(func(u): return _rail().unit_name(u)), "coming": (lift.want as Array).size() - (lift.units as Array).size(), "reason": String(lift.reason)}
