extends RefCounted
## G13 slice 6 spoil: the rock that digging leaves, and the ejector truck that takes it to the full Storage floor (IND-R1). CONTRACTS_S6 sections 2, 4, 8.
## There is no yard on the surface (owner, 2026-12-25) and spoil is no stock key: a counter in each bunker, never in freight, ledger or top bar.
##   spoil13 {bunker_id: R}, a record from the first spoil or order on; R {owner, auto (free trucks haul by themselves), n (lies in the Storage floor),
##     wait {floor_id: n} (heaps on the floors), made, used, lost, trips {unit_id: T}, rest {unit_id: true} (the player's own order holds this truck),
##     fills {find_id: n} (tipped into a chamber so far)}
##   T {phase "back" (drives empty to its load) | "load" | "drive" | "dump", from, to (floor ids), spot (where it stands there), load, left (ticks), only (haul from this
##     floor alone, -1), find (the chamber it fills, -1), auto, yard (it has the one place in the Storage floor), pause}
## BOOKS (check): made = used + lost + n + heaps + loads on trucks, at every tick.
## MADE: C6.SPOIL_FLOOR a dug floor, C6.SPOIL_LINK a bored link, only in a bunker with a full Storage floor: without one the rock goes up the lift as before
## and counts nothing. NOBODY TAKES IT AWAY: a heap holds C6.SPOIL_HEAP; what comes on top goes up the lift and is lost. Nothing else suffers.
## USED: lining a link and reopening a cut one (up to half the ore), and filling the chamber of a find (one a tile).
## The truck drives by orders written straight into it (uorder.haul13), as Finds13's machines (contract X8). The player's next order to it ends its trip: it tips
## its load where it stands and rests until it is told to haul again.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "spoil13"
const COMMANDS := ["spoil13_auto", "haul13_order"]
const NOT_VALID := "This order is not valid."
const NO_TRUCK := "Select a parked Spoil Ejector Truck."
const NO_YARD := "Build a full Storage floor first."
const NO_WAY := "No way for a vehicle leads there."
const WAIT_YARD := "Waiting: another truck is in the Storage floor."
const FULL := "The Storage floor is full of spoil: line a link or fill a chamber."
const EMPTY := "No spoil lies in the Storage floor."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- the counter
static func _new_rec(owner: int) -> Dictionary:
	return {"owner": owner, "auto": true, "n": 0, "wait": {}, "made": 0, "used": 0, "lost": 0, "trips": {}, "rest": {}, "fills": {}}


static func _rec(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var st: Dictionary = w.sys_state[KEY]
	if not st.has(int(entrance.id)):
		st[int(entrance.id)] = _new_rec(int(entrance.owner))
	return st[int(entrance.id)]


## The record of a bunker for reading; a new one's values when it has none yet.
static func _look(w: SimWorld, entrance: Dictionary) -> Dictionary:
	return w.sys_state[KEY].get(int(entrance.id), _new_rec(int(entrance.owner)))


## The bunker's full Storage floor (the first one), or {}.
static func yard_of(entrance: Dictionary) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		if String(floor.get("room", {}).get("full13", "")) == "storage":
			return floor
	return {}


static func _shut(floor: Dictionary) -> bool:
	return floor.is_empty() or not U.sector_operational(floor) or floor.has("raid")


## "" or why nothing goes in or out of the Storage floor now.
static func _yard_why(yard: Dictionary) -> String:
	if yard.is_empty():
		return NO_YARD
	if _shut(yard):
		return "Secure the Storage floor first."
	return "The Storage floor is switched off." if Stock13.floor_off(yard.room) else ""


## n spoil comes to lie on this floor: in the Storage floor's own bunkers, elsewhere on its heap. What does not fit goes up the lift. True when some did not.
static func _lay(rec: Dictionary, entrance: Dictionary, floor_id: int, n: int) -> bool:
	var in_yard := int(yard_of(entrance).get("id", -1)) == floor_id
	var here := int(rec.n) if in_yard else int(rec.wait.get(floor_id, 0))
	var fit := clampi((C6.SPOIL_CAP if in_yard else C6.SPOIL_HEAP) - here, 0, n)
	rec.lost = int(rec.lost) + n - fit
	if in_yard:
		rec.n = here + fit
	elif here + fit > 0:
		rec.wait[floor_id] = here + fit
	return fit < n


## Digging has left n spoil on this floor of a Modern Human bunker (Understrike11: a new floor; bored: a link).
static func made(w: SimWorld, entrance: Dictionary, floor_id: int, n: int) -> void:
	if n <= 0 or not SimWorld.Network13.plays(w, int(entrance.owner)) or yard_of(entrance).is_empty():
		return
	var rec := _rec(w, entrance)
	var full := int(rec.wait.get(floor_id, 0)) >= C6.SPOIL_HEAP
	rec.made = int(rec.made) + n
	if _lay(rec, entrance, floor_id, n) and not full:
		w.emit("Spoil13HeapFull", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": floor_id})


## Links13._tick_bore: tile number `done` of a link was bored from the portal on this floor.
static func bored(w: SimWorld, entrance: Dictionary, floor_id: int, done: int) -> void:
	made(w, entrance, floor_id, done * int(C6.SPOIL_LINK[0]) / int(C6.SPOIL_LINK[1]) - (done - 1) * int(C6.SPOIL_LINK[0]) / int(C6.SPOIL_LINK[1]))


## Links13, lining and reopening: the ore that crushed spoil of this bunker saves of a price of `ore`: at most half.
static func saves(w: SimWorld, entrance: Dictionary, ore: int) -> int:
	if not on(w) or not w.sys_state[KEY].has(int(entrance.id)) or _yard_why(yard_of(entrance)) != "" or not SimWorld.Network13.plays(w, int(entrance.owner)):
		return 0
	return mini(ore / 2, int(w.sys_state[KEY][int(entrance.id)].n) / C6.SPOIL_ORE)


## The spoil for `ore` saved ore is used.
static func use(w: SimWorld, entrance: Dictionary, ore: int) -> void:
	if ore > 0:
		var rec := _rec(w, entrance)
		rec.n = int(rec.n) - ore * C6.SPOIL_ORE
		rec.used = int(rec.used) + ore * C6.SPOIL_ORE


static func _tiles(find: Dictionary) -> int:
	var size := C6.size_of(String(find.kind))
	return size.x * size.y


## Finds13.on_work_filled: the chamber is filled in, by trucks or by the crews alone: they take what lies in the Storage floor, one a tile, as far as it goes.
static func on_filled(w: SimWorld, find: Dictionary) -> void:
	var rec: Dictionary = w.sys_state[KEY].get(int(find.bunker), {})
	if rec.is_empty():
		return
	var n := clampi(_tiles(find) - int(rec.fills.get(int(find.id), 0)), 0, int(rec.n))
	rec.n = int(rec.n) - n
	rec.used = int(rec.used) + n
	rec.fills.erase(int(find.id))


## Every broken book in plain words. For tests: true at every tick.
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	for id in _sorted(w.sys_state.get(KEY, {})):
		var rec: Dictionary = w.sys_state[KEY][id]
		var sum := int(rec.used) + int(rec.lost) + int(rec.n)
		for floor_id in rec.wait:
			sum += int(rec.wait[floor_id])
			if int(rec.wait[floor_id]) <= 0 or int(rec.wait[floor_id]) > C6.SPOIL_HEAP:
				errors.append("Bunker %d: a heap of %d." % [int(id), int(rec.wait[floor_id])])
		for unit in rec.trips:
			sum += int(rec.trips[unit].load)
		if sum != int(rec.made) or int(rec.n) < 0 or int(rec.n) > C6.SPOIL_CAP:
			errors.append("Bunker %d: %d spoil made, %d accounted for, %d stored." % [int(id), int(rec.made), sum, int(rec.n)])
	return errors


# ---------------------------------------------------------------- trucks
## Network13.busy: true for a truck on a spoil trip.
static func hauls(w: SimWorld, unit_id: int) -> bool:
	if on(w):
		for id in w.sys_state[KEY]:   # yes or no: the order does not matter
			if w.sys_state[KEY][id].trips.has(unit_id):
				return true
	return false


## Trips13.player_command: an order of the player to this vehicle. A truck tips its load where it stands and rests.
static func ordered(w: SimWorld, entrance: Dictionary, cmd: Dictionary, unit_id: int) -> void:
	var rec: Dictionary = w.sys_state[KEY].get(int(entrance.id), {}) if on(w) else {}
	if rec.is_empty() or String(cmd.type) in ["haul13_order", "understrike_prioritize_lift", "network13_set_home"] or String(Floor11.find_unit(entrance, unit_id).get("def", "")) != C6.SPOIL_TRUCK:
		return
	_end(w, entrance, rec, unit_id)
	rec.rest[unit_id] = true


static func _stands_on(entrance: Dictionary, unit_id: int) -> Dictionary:
	return SimWorld.Finds13._stands_on(entrance, unit_id)


## The trip is over: its load comes to lie where the truck stands.
static func _end(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit_id: int) -> void:
	if not rec.trips.has(unit_id):
		return
	var load := int(rec.trips[unit_id].load)
	rec.trips.erase(unit_id)
	var floor := _stands_on(entrance, unit_id)
	if floor.is_empty():
		rec.lost = int(rec.lost) + load   # the truck is gone, and its load with it
		return
	_lay(rec, entrance, int(floor.id), load)
	var unit := Floor11.find_unit(entrance, unit_id)
	if (unit.get("uorder", {}) as Dictionary).has("haul13"):
		Floor11._dequeue(entrance, unit_id)
		unit.erase("uorder")
	U._track(w, entrance)


## A truck with nothing to do drives to a bay: on its home floor (Finds13.go_home), on its own floor, else on the first floor with one free, as FullFloor13 moves vehicles off a floor.
static func _park(w: SimWorld, entrance: Dictionary, unit: Dictionary) -> void:
	var here := _stands_on(entrance, int(unit.id))
	if here.is_empty() or Floor11.in_cabin(entrance, int(unit.id)) or unit.has("uorder"):
		return
	if SimWorld.Finds13.go_home(w, entrance, unit):
		return
	var Trips13 = SimWorld.Network13.Trips13
	if Floor11.vehicle_capacity(here) >= U.bays_used(here) and Floor11.vehicle_capacity(here) > 0:
		Trips13.clear_landing(w, entrance, here, unit)
		return
	for dest in entrance.understrike_floors:
		if is_same(dest, here) or _shut(dest) or SimWorld.FullFloor13._free_bays(entrance, dest) <= 0:
			continue
		var spot: Vector2 = SimWorld.FullFloor13._move_spot(entrance, dest, unit)
		if spot == Vector2.INF or not Trips13._spot_clear(dest, unit, spot, w):
			continue
		var cmd := {"type": "understrike_order", "issuer": int(entrance.owner), "building_id": int(entrance.id), "floor_id": int(dest.id), "order": "move",
			"bunker_unit_ids": [int(unit.id)], "target_x": spot.x, "target_y": spot.y}
		if Floor11.validate_command(w, cmd) == "":
			Floor11.apply_order(w, cmd)
			if unit.has("uorder"):
				unit.uorder[Trips13.PARK_KEY] = true
			return


## True when `unit` can drive to `spot` on `floor` now, on its floor or through the lift, and may stand there. `memo` {out}: whether it gets to the lift
## of its own floor, the same for every spot of one look.
static func _can(w: SimWorld, entrance: Dictionary, unit: Dictionary, floor: Dictionary, spot: Vector2, memo: Dictionary) -> bool:
	var Trips13 = SimWorld.Network13.Trips13
	var here := _stands_on(entrance, int(unit.id))
	if here.is_empty() or not unit.has("ufp") or Trips13.on_landing(unit, spot, floor) or not Trips13._spot_clear(floor, unit, spot, w):
		return false
	var from := Floor11.lift_at(floor)
	if int(here.id) == int(floor.id) and not Floor11.in_cabin(entrance, int(unit.id)):
		from = unit.ufp
		if from.distance_to(spot) < 0.05:
			return true
	elif not Floor11.in_cabin(entrance, int(unit.id)):
		if not memo.has("out"):
			memo.out = Trips13._lift_ok(unit) and not Floor11.find_path(here, unit.ufp, Floor11.lift_at(here), true).is_empty()
		if not bool(memo.out):
			return false
	var way := Floor11.find_path(floor, from, spot, true)
	return not way.is_empty() and (way.back() as Vector2).is_equal_approx(spot)


## Where a truck may stand on this floor for what it does there, the best first.
static func _spots(entrance: Dictionary, floor: Dictionary, find: Dictionary) -> Array:
	if not find.is_empty():   # in the hall, straight before the chamber's door
		var doors: Array = Works.find_work(floor, int(find.work_id)).get("doors", [])
		if doors.is_empty():
			return []
		var x := 0.5
		for c in doors:
			x += float(c.x) / doors.size()
		return C6.STAGE_Y.map(func(y): return Vector2(x, y)).filter(func(p): return SimWorld.Finds13._straight(floor, p, Vector2(x, -0.5)))
	return [C6.SPOIL_YARD] if int(yard_of(entrance).get("id", -1)) == int(floor.id) else C6.SPOIL_SPOTS


static func _spot(w: SimWorld, entrance: Dictionary, unit: Dictionary, floor: Dictionary, find: Dictionary, memo := {}) -> Vector2:
	for spot in _spots(entrance, floor, find):
		if _can(w, entrance, unit, floor, spot, memo):
			return spot
	return Vector2.INF


static func _find(w: SimWorld, id: int) -> Dictionary:
	return w.sys_state.finds13.finds.get(id, {})


## True while the chamber of this find stands and can be filled.
static func _hollow(find: Dictionary) -> bool:
	return String(find.get("where", "")) == "floor" and int(find.work_id) >= 0 and String(find.state) in ["open", "worked_out", "lost"]


## True while a borer digs a link from this floor: its heap still grows.
static func _grows(w: SimWorld, floor_id: int) -> bool:
	var net: Dictionary = w.sys_state.network13
	for id in net.links:   # yes or no: the order does not matter
		if net.links[id].has("bore") and int(net.portals.get(int(net.links[id].bore.from), {}).get("floor_id", -1)) == floor_id:
			return true
	return false


## The floor whose heap this truck takes next and where it stands there, [-1, INF]: none. The largest heap, less what other trucks are on their way to
## fetch; `only`: this floor or none. A truck that hauls by itself leaves less than a load where a borer is still at work.
static func _source(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary, only: int, auto: bool) -> Array:
	var heaps: Array = []   # [n, place among the floors]: the way is looked for from the largest down, for each look costs a path search
	var yard := int(yard_of(entrance).get("id", -1))
	for floor in entrance.understrike_floors:
		var id := int(floor.id)
		var n := int(rec.wait.get(id, 0))
		for other in rec.trips:
			var T: Dictionary = rec.trips[other]
			if int(other) != int(unit.id) and int(T.find) < 0 and int(T.from) == id and String(T.phase) in ["back", "load"]:
				n -= C6.SPOIL_LOAD
		if n <= 0 or id == yard or (only >= 0 and id != only) or (auto and n < C6.SPOIL_LOAD and _grows(w, id)) or _shut(floor):
			continue
		heaps.append([n, heaps.size(), floor])
	heaps.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var memo := {}
	for h in heaps:
		var spot := _spot(w, entrance, unit, h[2], {}, memo)
		if spot != Vector2.INF:
			return [int(h[2].id), spot]
	return [-1, Vector2.INF]


## `spot`: the place at the load that _source has just found, so that _aim does not look for it again.
static func _begin(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary, from: int, only: int, find_id: int, auto: bool, spot := Vector2.INF) -> void:
	rec.trips[int(unit.id)] = {"phase": "back", "from": from, "to": int(_find(w, find_id).floor_id) if find_id >= 0 else int(yard_of(entrance).id), "spot": Vector2.INF,
		"load": 0, "left": 0, "only": only, "find": find_id, "auto": auto, "yard": false, "pause": ""}
	_aim(w, entrance, rec, unit, spot)


static func _pause(w: SimWorld, entrance: Dictionary, unit_id: int, T: Dictionary, why: String) -> void:
	if String(T.pause) == why:
		return
	T.pause = why
	if why != "" and why != WAIT_YARD:
		w.emit("Spoil13Paused", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "unit_id": unit_id, "reason": why})


static func _at_load(T: Dictionary) -> bool:
	return String(T.phase) in ["back", "load"]


## True while another truck has the place in the Storage floor, or is still driving out after its last trip.
static func _yard_taken(rec: Dictionary, yard: Dictionary, unit_id: int) -> bool:
	return rec.trips.values().any(func(other): return bool(other.yard)) \
		or (yard.get("vehicles", []) as Array).any(func(v): return int(v.id) != unit_id and String(v.def) == C6.SPOIL_TRUCK and v.has("uorder"))


## Sends the truck to where its trip goes on; it says why when it cannot. Only one truck at a time goes to the Storage floor: there is one place.
static func _aim(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary, known := Vector2.INF) -> void:
	var T: Dictionary = rec.trips[int(unit.id)]
	var floor := U._floor(entrance, int(T.from) if _at_load(T) else int(T.to))
	var yard := yard_of(entrance)
	var to_yard := int(yard.get("id", -1)) == int(floor.get("id", -2))
	var why := ""
	if to_yard and _yard_why(yard) != "":
		why = "Paused: " + _yard_why(yard).to_lower().replace("storage", "Storage")
	elif _shut(floor):
		why = "Paused: secure B%d first." % (Floor11.floor_index(entrance, int(floor.get("id", -1))) + 1)
	elif to_yard and not bool(T.yard) and _yard_taken(rec, yard, int(unit.id)):
		why = WAIT_YARD
	if why == "":
		var spot := known if known != Vector2.INF else _spot(w, entrance, unit, floor, _find(w, int(T.find)) if not _at_load(T) else {})
		if spot == Vector2.INF:
			why = _no_way(entrance, unit, floor, _find(w, int(T.find)) if not _at_load(T) else {})
		else:
			T.spot = spot
			T.yard = bool(T.yard) or to_yard
			Floor11._dequeue(entrance, int(unit.id))
			unit.uorder = {"type": "move", "floor_id": int(floor.id), "target": spot, "path": [], "phase": "lift" if Floor11.in_cabin(entrance, int(unit.id)) else "plan", "haul13": 1}
			unit.erase(SimWorld.Network13.Trips13.PARK_WHY)
			unit.erase(SimWorld.Network13.Trips13.CABIN_WHY)
			U._track(w, entrance)
	_pause(w, entrance, int(unit.id), T, why)


## Why no way leads to the place before a chamber: the parked vehicle nearest to its door is named (review R3-1), for it is what the player can move.
static func _no_way(entrance: Dictionary, unit: Dictionary, floor: Dictionary, find: Dictionary) -> String:
	var spots := _spots(entrance, floor, find)
	var near := {}
	if not find.is_empty() and not spots.is_empty():
		for v in floor.get("vehicles", []):
			if int(v.id) != int(unit.id) and v.has("ufp") and (v.ufp as Vector2).distance_to(spots[0]) < (6.0 if near.is_empty() else (near.ufp as Vector2).distance_to(spots[0])):
				near = v
	if near.is_empty():
		return "Paused: no way for a vehicle leads there."
	return "Paused: the %s stands in the way on B%d. Move it out first." % [String(Content.unit(String(near.def)).name), Floor11.floor_index(entrance, int(floor.id)) + 1]


# ---------------------------------------------------------------- tick
## Network13.tick, after Refine13 (only with finds13 on).
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	for id in _sorted(st):
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty():
			continue
		var rec: Dictionary = st[id]
		if int(rec.owner) != int(entrance.owner):
			_captured(w, entrance, rec)
		if not SimWorld.Network13.plays(w, int(entrance.owner)):
			continue   # it lies there: nobody of that side can use it
		if (w.tick + int(id)) % C6.SCAN_TICKS == 0 and yard_of(entrance).is_empty():
			_no_yard(w, entrance, rec)
		for unit_id in _sorted(rec.trips):
			if (w.tick + int(unit_id)) % C6.SPOIL_STEP == 0:
				_tick_trip(w, entrance, rec, int(unit_id))
		var now := (w.tick + int(id)) % (C6.SCAN_TICKS * C6.SPOIL_STEP)
		if now % C6.SPOIL_STEP == 0:
			_call(w, entrance, rec, now / C6.SPOIL_STEP)


static func _captured(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	for unit_id in _sorted(rec.trips):
		_end(w, entrance, rec, int(unit_id))
	rec.owner = int(entrance.owner)
	rec.auto = true
	rec.rest = {}
	rec.fills = {}


## The Storage floor is gone (cleared or wrecked): what lay there and on the heaps goes up the lift.
static func _no_yard(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	for unit_id in _sorted(rec.trips):
		_end(w, entrance, rec, int(unit_id))
	for floor_id in rec.wait:
		rec.lost = int(rec.lost) + int(rec.wait[floor_id])
	rec.lost = int(rec.lost) + int(rec.n)
	rec.wait = {}
	rec.n = 0


## The trucks of a bunker, by id: parked ones and those on a trip.
static func _trucks(entrance: Dictionary) -> Array:
	var out: Array = []
	for floor in entrance.get("understrike_floors", []):
		for v in floor.get("vehicles", []):
			if String(v.def) == C6.SPOIL_TRUCK:
				out.append(v)
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## Free trucks go to work by themselves (auto); one that found no bay when it was done leaves the Storage floor as soon as there is one.
## `turn` 0 .. SCAN_TICKS - 1: the trucks take turns, SPOIL_STEP ticks apart, so that their path searches never fall into one tick (review F-3).
static func _call(w: SimWorld, entrance: Dictionary, rec: Dictionary, turn: int) -> void:
	var trucks := _trucks(entrance)
	if turn == 0:
		for unit_id in rec.rest.keys():
			if not trucks.any(func(v): return int(v.id) == int(unit_id)):
				rec.rest.erase(unit_id)
	var yard := yard_of(entrance)
	for i in range(turn, trucks.size(), C6.SCAN_TICKS):
		var unit: Dictionary = trucks[i]
		var id := int(unit.id)
		if unit.has("uorder") or Floor11.in_cabin(entrance, id) or SimWorld.Network13.busy(w, id):
			continue
		if bool(rec.auto) and not rec.rest.has(id) and _yard_why(yard) == "" and int(rec.n) < C6.SPOIL_CAP and not (rec.wait as Dictionary).is_empty():
			var from := _source(w, entrance, rec, unit, -1, true)
			if int(from[0]) >= 0:
				_begin(w, entrance, rec, unit, from[0], -1, -1, true, from[1])
				continue
		if is_same(_stands_on(entrance, id), yard):
			_park(w, entrance, unit)


static func _tick_trip(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit_id: int) -> void:
	var T: Dictionary = rec.trips[unit_id]
	var here := _stands_on(entrance, unit_id)
	if here.is_empty():
		_end(w, entrance, rec, unit_id)
		return
	var unit := Floor11.find_unit(entrance, unit_id)
	var order: Dictionary = unit.get("uorder", {})
	if not order.is_empty() and not order.has("haul13"):   # G13 itself moved it: off a floor in fit-out, to a repair bay
		_end(w, entrance, rec, unit_id)
		return
	var goal := int(T.from) if _at_load(T) else int(T.to)
	var yard := int(yard_of(entrance).get("id", -1))
	if bool(T.yard) and goal != yard and int(here.id) != yard:
		T.yard = false   # it has left the Storage floor: the next one may come
	if int(T.find) >= 0 and not _hollow(_find(w, int(T.find))):
		_finish(w, entrance, rec, unit)   # filled in or gone meanwhile
		return
	if not order.is_empty():
		_pause(w, entrance, unit_id, T, "")   # what holds it on its way stands in its own order (wait13)
		return
	if Floor11.in_cabin(entrance, unit_id):
		return
	if int(here.id) != goal or T.spot == Vector2.INF or (unit.ufp as Vector2).distance_to(T.spot) > C6.WORK_REACH:
		if (w.tick + unit_id) % C6.WORK_RETRY == 0:
			_aim(w, entrance, rec, unit)
		return
	var why := _yard_why(here) if goal == yard else "x" if _shut(here) else ""
	if why != "":
		_pause(w, entrance, unit_id, T, "Paused: secure B%d first." % (Floor11.floor_index(entrance, goal) + 1) if _shut(here) else "Paused: the Storage floor is switched off.")
		return
	_pause(w, entrance, unit_id, T, "")
	match String(T.phase):
		"back":
			T.phase = "load"
			T.left = C6.SPOIL_TICKS.load
		"load":
			T.left = maxi(0, int(T.left) - C6.SPOIL_STEP)
			if int(T.left) == 0:
				_load(w, entrance, rec, unit)
		"drive":
			T.phase = "dump"
			T.left = C6.SPOIL_TICKS.dump
		"dump":
			T.left = maxi(0, int(T.left) - C6.SPOIL_STEP)
			if int(T.left) == 0:
				_dump(w, entrance, rec, unit)


## What still fits into the Storage floor beside the loads on their way there.
static func _room(rec: Dictionary) -> int:
	var n := C6.SPOIL_CAP - int(rec.n)
	for id in rec.trips:
		if int(rec.trips[id].find) < 0:
			n -= int(rec.trips[id].load)
	return n


static func _load(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary) -> void:
	var T: Dictionary = rec.trips[int(unit.id)]
	if int(T.find) >= 0:
		var need := _tiles(_find(w, int(T.find))) - int(rec.fills.get(int(T.find), 0))
		T.load = clampi(mini(need, int(rec.n)), 0, C6.SPOIL_LOAD)
		rec.n = int(rec.n) - int(T.load)
		if int(T.load) == 0:
			_pause(w, entrance, int(unit.id), T, "Paused: " + EMPTY.to_lower().replace("storage", "Storage"))   # it waits for more
			return
	else:
		var room := _room(rec)
		if room <= 0:
			_pause(w, entrance, int(unit.id), T, "Paused: " + FULL.to_lower().replace("storage", "Storage"))
			return
		var n := mini(mini(C6.SPOIL_LOAD, int(rec.wait.get(int(T.from), 0))), room)
		if n == 0:   # another truck was quicker
			_next(w, entrance, rec, unit)
			return
		T.load = n
		rec.wait[int(T.from)] = int(rec.wait[int(T.from)]) - n
		if int(rec.wait[int(T.from)]) == 0:
			rec.wait.erase(int(T.from))
	T.phase = "drive"
	_aim(w, entrance, rec, unit)


static func _dump(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary) -> void:
	var T: Dictionary = rec.trips[int(unit.id)]
	var n := int(T.load)
	T.load = 0
	if int(T.find) < 0:
		_lay(rec, entrance, int(T.to), n)
	else:
		rec.used = int(rec.used) + n
		rec.fills[int(T.find)] = int(rec.fills.get(int(T.find), 0)) + n
	_next(w, entrance, rec, unit)


## The next load, or the end: the last one closes the chamber.
static func _next(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary) -> void:
	var T: Dictionary = rec.trips[int(unit.id)]
	var spot := Vector2.INF
	if int(T.find) >= 0:
		var find := _find(w, int(T.find))
		if int(rec.fills.get(int(T.find), 0)) >= _tiles(find):
			var floor := U._floor(entrance, int(find.floor_id))
			var why: String = SimWorld.FullFloor13._fill_error(w, entrance, floor, int(find.work_id))
			if why != "":
				_pause(w, entrance, int(unit.id), T, "Paused: " + why.left(1).to_lower() + why.substr(1))   # it looks again at its next step
				return
			var ev := {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": int(floor.id), "work_id": int(find.work_id)}
			var refund := Works.fill_in(w, entrance, floor, Works.find_work(floor, int(find.work_id)))
			w.emit("Network13WorkFilled", ev.merged({"refund": refund}))
			_finish(w, entrance, rec, unit)
			return
		T.from = int(yard_of(entrance).get("id", -1))
	else:
		var from := _source(w, entrance, rec, unit, int(T.only), bool(T.auto))
		if int(from[0]) < 0:
			_finish(w, entrance, rec, unit)
			return
		T.from = int(from[0])
		spot = from[1]
	T.phase = "back"
	T.left = 0
	_aim(w, entrance, rec, unit, spot)


static func _finish(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary) -> void:
	if not bool(rec.trips[int(unit.id)].auto):
		w.emit("Spoil13Done", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "unit_id": int(unit.id), "find_id": int(rec.trips[int(unit.id)].find)})
	_end(w, entrance, rec, int(unit.id))
	_park(w, entrance, unit)


## Network13.on_entrance_destroyed: spoil, trips and all go with the bunker.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary) -> void:
	w.sys_state[KEY].erase(int(entrance.id))


# ---------------------------------------------------------------- orders (contract section 4)
## spoil13_auto {on}: the free trucks of this bunker haul by themselves, or wait for orders.
## haul13_order {vehicle_id, on}: on true hauls every heap; with floor_id the heap of that floor alone; with find_id it fills that find's chamber.
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if typeof(cmd.get("on")) != TYPE_BOOL:
		return NOT_VALID
	var rec := _look(w, entrance)
	if String(cmd.type) == "spoil13_auto":
		return "This is already set." if bool(rec.auto) == bool(cmd.on) else ""
	var id := int(cmd.get("vehicle_id", -1))
	var unit := Floor11.find_unit(entrance, id)
	if String(unit.get("def", "")) != C6.SPOIL_TRUCK or _stands_on(entrance, id).is_empty():
		return NO_TRUCK
	if not bool(cmd.on):
		return "" if rec.trips.has(id) else "This truck hauls no spoil."
	if not SimWorld.Network13.trip_of(w, id).is_empty():
		return "This truck is on its way to another bunker."
	var yard := yard_of(entrance)
	if _yard_why(yard) != "":
		return _yard_why(yard)
	var find_id := int(cmd.get("find_id", -1))
	var only := int(cmd.get("floor_id", -1))
	var T: Dictionary = rec.trips.get(id, {})
	if not T.is_empty() and int(T.find) == find_id and int(T.only) == only and not bool(T.auto):
		return "This truck already does that."
	return _fill_error(w, entrance, rec, unit, yard, find_id) if cmd.has("find_id") else _haul_error(w, entrance, rec, unit, only)


static func _fill_error(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary, yard: Dictionary, find_id: int) -> String:
	var find: Dictionary = SimWorld.Finds13.here(w, int(entrance.owner), entrance, find_id)
	if find.is_empty():
		return SimWorld.Finds13.UNKNOWN
	if not _hollow(find):
		return "There is no chamber to fill here."
	if not (find.job as Dictionary).is_empty():
		return "Stop the machine that works here first."
	if int(rec.n) == 0 and int(rec.fills.get(find_id, 0)) < _tiles(find):
		return EMPTY
	var floor := U._floor(entrance, int(find.floor_id))
	if _shut(floor):
		return SimWorld.Finds13.SECURE
	return "" if _way(w, entrance, unit, yard, {}) and _way(w, entrance, unit, floor, find) else NO_WAY


static func _haul_error(w: SimWorld, entrance: Dictionary, rec: Dictionary, unit: Dictionary, only: int) -> String:
	if only >= 0 and U._floor(entrance, only).is_empty():
		return "Select an excavated floor."
	if (rec.wait as Dictionary).is_empty():
		return "No spoil waits in this bunker."
	if only >= 0 and not rec.wait.has(only):
		return "No spoil waits on this floor."
	if _room(rec) <= 0:
		return FULL
	if only >= 0 and _shut(U._floor(entrance, only)):
		return SimWorld.Finds13.SECURE
	if int(_source(w, entrance, rec, unit, only, false)[0]) < 0:
		var fetched: bool = rec.trips.keys().any(func(k): return int(k) != int(unit.id) and _at_load(rec.trips[k]))
		return "Other trucks already fetch what waits there." if fetched else NO_WAY
	return "" if _way(w, entrance, unit, yard_of(entrance), {}) else NO_WAY


## True when a way leads there, whoever stands on the place just now.
static func _way(w: SimWorld, entrance: Dictionary, unit: Dictionary, floor: Dictionary, find: Dictionary) -> bool:
	var empty := floor.duplicate()
	empty.vehicles = []
	return _spot(w, entrance, unit, floor, find) != Vector2.INF or _spots(entrance, floor, find).any(func(p):
		var way := Floor11.find_path(empty, Floor11.lift_at(floor), p, true)
		return not way.is_empty() and (way.back() as Vector2).is_equal_approx(p))


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	var rec := _rec(w, entrance)
	if String(cmd.type) == "spoil13_auto":
		rec.auto = bool(cmd.on)
		if not bool(cmd.on):   # a truck under way brings its load home first: _source finds nothing more for it
			for id in rec.trips:
				if bool(rec.trips[id].auto):
					rec.trips[id].only = 0
		return
	var unit := Floor11.find_unit(entrance, int(cmd.vehicle_id))
	_end(w, entrance, rec, int(unit.id))
	if not bool(cmd.on):
		rec.rest[int(unit.id)] = true
		_park(w, entrance, unit)
		return
	rec.rest.erase(int(unit.id))
	var find_id := int(cmd.get("find_id", -1))
	var only := int(cmd.get("floor_id", -1)) if find_id < 0 else -1
	var from: Array = [int(yard_of(entrance).id), Vector2.INF] if find_id >= 0 else _source(w, entrance, rec, unit, only, false)
	if int(from[0]) >= 0:
		_begin(w, entrance, rec, unit, from[0], only, find_id, false, from[1])


# ---------------------------------------------------------------- read functions (contract section 10): pure, {} for a side that may not see
## {yard (a full Storage floor stands), note, stored, capacity, auto, made, used, lost, heaps [{floor_id, n, full (nothing more fits)}],
##  trips {unit id: {phase, part 0..1000 of loading or tipping, load, full (a whole load)}},
##  trucks [{id, name, floor_id, text, rest, orders {haul, stop, here (the heap of its own floor)}}],
##  fills [{find_id, floor_id, done, need, confirm, orders {unit id: refusal}}], orders {auto_on, auto_off}}
static func page(w: SimWorld, fid: int, bunker_id: int) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	if not on(w) or not SimWorld.Network13.plays(w, fid) or int(entrance.get("owner", -1)) != fid or (entrance.get("understrike_floors", []) as Array).is_empty():
		return {}
	var rec := _look(w, entrance)
	var yard := yard_of(entrance)
	var out := {"yard": not yard.is_empty(), "note": _note(entrance, rec, yard), "stored": int(rec.n), "capacity": C6.SPOIL_CAP if not yard.is_empty() else 0,
		"auto": bool(rec.auto), "made": int(rec.made), "used": int(rec.used), "lost": int(rec.lost), "heaps": [], "trips": {}, "trucks": [], "fills": [], "orders": {}}
	var ask := {"issuer": fid, "building_id": bunker_id}
	out.orders = {"auto_on": validate(w, ask.merged({"type": "spoil13_auto", "on": true}), entrance), "auto_off": validate(w, ask.merged({"type": "spoil13_auto", "on": false}), entrance)}
	for floor in entrance.understrike_floors:
		if rec.wait.has(int(floor.id)):
			out.heaps.append({"floor_id": int(floor.id), "n": int(rec.wait[int(floor.id)]), "full": int(rec.wait[int(floor.id)]) >= C6.SPOIL_HEAP})
	var trucks := _trucks(entrance)
	ask.type = "haul13_order"
	for unit in trucks:
		var id := int(unit.id)
		var T: Dictionary = rec.trips.get(id, {})
		if not T.is_empty():
			var total := int(C6.SPOIL_TICKS.get(String(T.phase), 0))
			out.trips[id] = {"phase": String(T.phase), "part": (total - int(T.left)) * 1000 / total if total > 0 else 0, "load": int(T.load), "full": C6.SPOIL_LOAD}
		var here := int(_stands_on(entrance, id).id)
		out.trucks.append({"id": id, "name": String(C6.units()[C6.SPOIL_TRUCK].name), "floor_id": here, "text": _truck_text(entrance, rec, unit), "rest": rec.rest.has(id),
			"orders": {"haul": validate(w, ask.merged({"vehicle_id": id, "on": true}), entrance), "stop": validate(w, ask.merged({"vehicle_id": id, "on": false}), entrance),
				"here": validate(w, ask.merged({"vehicle_id": id, "on": true, "floor_id": here}), entrance)}})
	var finds: Dictionary = w.sys_state.finds13.finds
	for id in _sorted(finds):
		var find: Dictionary = SimWorld.Finds13.here(w, fid, entrance, int(id))
		if find.is_empty() or not _hollow(find):
			continue
		var row := {"find_id": int(id), "floor_id": int(find.floor_id), "done": int(rec.fills.get(int(id), 0)), "need": _tiles(find),
			"confirm": "Fill this chamber in? What is left in the rock is lost, and whatever lives there dies.", "orders": {}}
		for unit in trucks:
			row.orders[int(unit.id)] = validate(w, ask.merged({"vehicle_id": int(unit.id), "on": true, "find_id": int(id)}), entrance)
		out.fills.append(row)
	return out


static func _note(entrance: Dictionary, rec: Dictionary, yard: Dictionary) -> String:
	if yard.is_empty():
		return "Without a full Storage floor the rock goes up the lift and is of no use."
	for floor in entrance.understrike_floors:
		if int(rec.wait.get(int(floor.id), 0)) >= C6.SPOIL_HEAP:
			return "The heap on B%d is full: what is dug there now goes up the lift and is lost. Send a truck." % (Floor11.floor_index(entrance, int(floor.id)) + 1)
	if int(rec.n) >= C6.SPOIL_CAP:
		return FULL
	if not (rec.wait as Dictionary).is_empty() and _trucks(entrance).is_empty():
		return "Spoil waits for a truck: build a Spoil Ejector Truck in a Vehicle Workshop."
	return "Spoil saves up to half the ore when a link is lined or reopened, and it fills old chambers."


static func _truck_text(entrance: Dictionary, rec: Dictionary, unit: Dictionary) -> String:
	var T: Dictionary = rec.trips.get(int(unit.id), {})
	if T.is_empty():
		return "Rests: your last order holds it. Order it to haul spoil." if rec.rest.has(int(unit.id)) else \
			"Free: it fetches spoil by itself." if bool(rec.auto) else "Free: waits for your order."
	if String(T.pause) != "":
		return String(T.pause)
	var wait := String(unit.get("uorder", {}).get("wait13", ""))
	if wait != "":
		return wait
	var from := "B%d" % (Floor11.floor_index(entrance, int(T.from)) + 1)
	var to := "the chamber on B%d" % (Floor11.floor_index(entrance, int(T.to)) + 1) if int(T.find) >= 0 else "the Storage floor"
	match String(T.phase):
		"back":
			return "Drives to %s for spoil." % from
		"load":
			return "Is loaded with spoil on %s." % from
		"drive":
			return "Brings %d spoil to %s." % [int(T.load), to]
	return "Tips %d spoil into %s." % [int(T.load), to]
