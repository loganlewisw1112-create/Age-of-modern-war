extends RefCounted
## G13 slice 4 FLR-04: the full Security + command floor on floor 1 runs the bunker's defence (docs/G13_SCOPE.md 5, 6.5; docs/g13/FULL_FLOORS.md 9).
## Eight guard slots, a second step off the raiders' resistance, a blast lock raiders on floor 1 must breach before their pressure builds, a
## reaction force of up to two vehicles and two squads, and three standing orders for the whole bunker:
##   auto  every floor defends itself (as its own auto-defend), without writing the floor's own setting
##   send  the reaction force goes to the shallowest raided or held floor and comes back when it is safe; a closed way is named
##   lock  every floor's blast doors shut; a floor the player had locked stays locked afterwards, one the player opens stays open
## A post stands only with the slice 4 rule on (sys_state.rail13), and is made when the floor is finished: sys_state.command13
##   {bunker id: {bunker, floor_id, owner, auto, send, lock, sealed, own, members, out, target, why}}.
## The floor held by raiders, given up or captured: orders and force go with it, the doors it had shut open, single-floor settings stay.
## No power or switched off: the orders rest. Integer rules, bunkers and units in ascending id order, no random source.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")

const KEY := "command13"
const ROOM := "security"
const ORDERS := ["auto", "send", "lock"]
const FLAG := "force13"        # on a unit in the reaction force; on an order the force was given
const BY := "by13"             # on the room: the side that built the post; a capture hands nothing over
const GUARDS := 8              # G12 Security: 4
const STEP := 20               # ticks between two looks, as the sector rules
const LOCK_BREACH := 16        # PROVISIONAL: as much pressure again as holds a floor (Understrike11: 16)
const FORCE_VEHICLES := 2
const FORCE_SQUADS := 2
const SQUAD := 4               # loose soldiers count as squads of four
const FORCE_GUNS := 2          # PROVISIONAL: a vehicle fights like the MB-07 Watchdog's weapon station (raid_guns 2)
const AID_HP := 5              # each STEP to the guards: the Barracks Wing's 0.25 a tick
const EXPOSED := ["cn_exp", "wpunct", "cn_infect_t", "exposure", "cn_exposure"]
const POSTS := ["Gatehouse", "Inner spine", "West corner tower", "Tunnel mouth"]   # two guards each (layout_security_v2: P1 to P4)
const SHUT_IN := "%s is shut in on %s."
const STAY := ["understrike_service", "understrike_service_template", "network13_cancel_trip"]   # orders that leave a vehicle where it is
const NO_POST := "Build a full Security + command floor on floor 1 first."
const NOT_VALID := "This order is not valid."
const IN_FORCE := "%s is in the reaction force: take it off first."


static func _posts(w: SimWorld) -> Dictionary:
	return w.sys_state.get(KEY, {})


static func _sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids


## The post of a bunker, or {}.
static func post_of(w: SimWorld, bunker: int) -> Dictionary:
	return _posts(w).get(bunker, {})


static func _name(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


static func _b(entrance: Dictionary, floor_id: int) -> String:
	return "B%d" % (Floor11.floor_index(entrance, floor_id) + 1)


static func _hostile(floor: Dictionary) -> bool:
	return floor.has("raid") or floor.has("occupied_by")


static func _emit(w: SimWorld, type: String, post: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(post.owner)], "building_id": int(post.bunker), "floor_id": int(post.floor_id)}.merged(data, true))


# ---------------------------------------------------------------- the floor
## FullFloor13, a floor's upgrade is finished.
static func on_floor_done(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	if String(floor.room.get("full13", "")) != ROOM or not w.sys_state.has("rail13") or not SimWorld.Network13.plays(w, int(entrance.owner)):
		return
	floor.room[BY] = int(entrance.owner)
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {}
	w.sys_state[KEY][int(entrance.id)] = {"bunker": int(entrance.id), "floor_id": int(floor.id), "owner": int(entrance.owner),
		"auto": false, "send": false, "lock": false, "sealed": [], "own": [], "members": [], "out": [], "target": -1, "why": []}


## The finished floor at once (tests and practice setups).
static func build_now(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var floor: Dictionary = entrance.understrike_floors[0]
	floor.room = {"id": w._new_id(), "type": ROOM, "remaining_ticks": 0, "full13": ROOM}
	on_floor_done(w, entrance, floor)
	U._track(w, entrance)
	return post_of(w, int(entrance.id))


static func _floor1(entrance: Dictionary) -> Dictionary:
	var floors: Array = entrance.get("understrike_floors", [])
	return floors[0] if not floors.is_empty() else {}


## Eight guard positions, the second step and the blast lock: the full floor of its own builder, in working order.
static func strong(entrance: Dictionary) -> bool:
	var floor := _floor1(entrance)
	var room: Dictionary = floor.get("room", {})
	return String(room.get("full13", "")) == ROOM and int(room.get(BY, -1)) == int(entrance.get("owner", -2)) and U.sector_operational(floor) \
		and not SimWorld.Stock13.floor_off(room)


## "" while the post commands the bunker, else why not. A raid on floor 1 does not stop it; raiders holding it do.
static func shut(w: SimWorld, entrance: Dictionary) -> String:
	var floor := _floor1(entrance)
	if floor.has("occupied_by"):
		return "Raiders hold B1: the command post is lost."
	if not U.sector_operational(floor):
		return "Crews are repairing B1."
	if SimWorld.Stock13.floor_off(floor.get("room", {})):
		return "The Security + command floor is switched off."
	return "" if U.bunker_has_power(w, entrance) else "Restore bunker power."


static func _gone(entrance: Dictionary, post: Dictionary) -> bool:
	var floor := _floor1(entrance)
	return entrance.is_empty() or int(entrance.owner) != int(post.owner) or String(floor.get("room", {}).get("full13", "")) != ROOM


static func _commands(w: SimWorld, entrance: Dictionary, order: String) -> bool:
	var post := post_of(w, int(entrance.id))
	return not post.is_empty() and bool(post[order]) and not _gone(entrance, post) and shut(w, entrance) == ""


# ---------------------------------------------------------------- what the sector rules ask (Understrike11._resolve_sector)
## Standing order 1: this bunker's floors all defend themselves. A floor the reaction force stands on fights too.
static func defends(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> bool:
	return w.sys_state.has(KEY) and (_commands(w, entrance, "auto") or _commands(w, entrance, "send") \
		and (not fighters(w, entrance, floor).is_empty() or U.infantry_on_floor(entrance, int(floor.id)).any(func(u): return u.has(FLAG))))


## The force's vehicles standing on `floor` while the post sends them (none on Hold, waiting for the lift or in it).
static func fighters(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> Array:
	if not w.sys_state.has(KEY) or not _commands(w, entrance, "send"):
		return []
	return (floor.get("vehicles", []) as Array).filter(func(u): return u.has(FLAG) and u.has("ufp") \
		and not Floor11.in_cabin(entrance, int(u.id)) and not Floor11.waiting_for_lift(entrance, int(u.id)))


## Raiders on floor 1 breach the shut blast lock first: until then none of their gain counts.
static func at_lock(w: SimWorld, entrance: Dictionary, floor: Dictionary, raid: Dictionary, gain: int) -> int:
	if gain <= 0 or not w.sys_state.has(KEY) or floor != _floor1(entrance) or not Floor11.locked(floor) or not strong(entrance) \
			or int(raid.get("breach13", 0)) >= LOCK_BREACH:
		return gain
	raid.breach13 = int(raid.get("breach13", 0)) + gain
	if int(raid.breach13) >= LOCK_BREACH:
		w.emit("Command13LockBreached", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": int(floor.id)})
	return 0


## The return fire falls on the force's vehicles as on the infantry beside them.
static func hurt(w: SimWorld, entrance: Dictionary, floor: Dictionary, attacker: int, damage: float) -> void:
	for unit in fighters(w, entrance, floor):
		var hit: float = damage * SimWorld.Network13.BorerParts13.armour(unit)
		unit.hp = maxf(0.0, float(unit.hp) - hit)
		if float(unit.hp) > 0.0:
			SimWorld.Network13.BorerParts13.hit(w, unit, hit)   # DEF-05
			continue
		floor.vehicles.erase(unit)
		w.factions[int(unit.owner)].stats.lost += 1
		if w.factions.has(attacker):
			w.factions[attacker].stats.killed += 1
		w.emit("Command13VehicleLost", {"owners": [int(unit.owner)], "building_id": int(entrance.id), "floor_id": int(floor.id),
			"unit_id": int(unit.id), "def": String(unit.def)})
		U._track(w, entrance)


## The escape shaft: soldiers on a full Security + command floor reach the surface also when the entrance stairs are lost.
static func shaft(entrance: Dictionary, floor: Dictionary) -> bool:
	return floor == _floor1(entrance) and floor.get("room", {}).has(BY) and int(floor.room[BY]) == int(entrance.owner)


# ---------------------------------------------------------------- the reaction force
static func _member(entrance: Dictionary, id: int) -> Dictionary:
	return Floor11.find_unit(entrance, id)


## The units of `ids` still in the bunker, ascending.
static func _force(entrance: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var unit := _member(entrance, int(id))
		if not unit.is_empty():
			out.append(unit)
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## Squads among `units` (infantry): those of one squad number count as one, loose soldiers as one for each four.
static func _squads(entrance: Dictionary, units: Array) -> int:
	var known := {}
	var loose := 0
	for unit in units:
		if Floor11.is_vehicle(entrance, unit):
			continue
		if int(unit.get("squad", -1)) < 0:
			loose += 1
		else:
			known[int(unit.squad)] = true
	return known.size() + ceili(loose / float(SQUAD))


## Orders that may not take a member of the force out of the bunker or onto another job. "" when `cmd` takes none.
static func held_error(w: SimWorld, entrance: Dictionary, cmd: Dictionary) -> String:
	if w.sys_state.has("design13") and SimWorld.Retrofit13.held_error(w, entrance, cmd) != "":
		return SimWorld.Retrofit13.held_error(w, entrance, cmd)   # slice 7: nor one that is being refitted
	if not w.sys_state.has(KEY) or post_of(w, int(entrance.get("id", -1))).is_empty() or String(cmd.type) in STAY:
		return ""
	if String(cmd.type) == "understrike_deploy_infantry":
		var there := U.infantry_on_floor(entrance, int(cmd.get("floor_id", -1)))
		return IN_FORCE % "Every squad on this floor" if not there.is_empty() and there.all(func(u): return u.has(FLAG)) else ""
	var ids: Array = SimWorld.Network13.Trips13.command_vehicles(w, cmd)
	if cmd.get("vehicle_ids") is Array:
		ids.append_array((cmd.vehicle_ids as Array).filter(func(i): return typeof(i) in [TYPE_INT, TYPE_FLOAT]))
	for id in ids:
		var unit := _member(entrance, int(id))
		if unit.has(FLAG):
			return IN_FORCE % _name(unit)
	return ""


static func set_error(w: SimWorld, bunker: int, order: Variant, on: Variant) -> String:
	if typeof(order) != TYPE_STRING or not ORDERS.has(order) or typeof(on) != TYPE_BOOL:
		return NOT_VALID
	var post := post_of(w, bunker)
	var entrance: Dictionary = w.entities.get(bunker, {})
	if post.is_empty() or _gone(entrance, post):
		return NO_POST
	if bool(post[order]) == bool(on):
		return "This order already stands." if bool(on) else "This order is already off."
	if not bool(on) and order != "lock":
		return ""
	if order == "lock" and not U.bunker_has_power(w, entrance):
		return "Restore bunker power to operate the blast doors."
	if not bool(on):
		return ""
	var why := shut(w, entrance)
	if why == "" and order == "send" and (post.members as Array).is_empty():
		return "Choose the reaction force first."
	return why


static func force_error(w: SimWorld, bunker: int, ids: Variant, on: Variant) -> String:
	if not ids is Array or typeof(on) != TYPE_BOOL or (ids as Array).any(func(i): return not typeof(i) in [TYPE_INT, TYPE_FLOAT]):
		return NOT_VALID
	var post := post_of(w, bunker)
	var entrance: Dictionary = w.entities.get(bunker, {})
	if post.is_empty() or _gone(entrance, post):
		return NO_POST
	if (ids as Array).is_empty():
		return "Select units in this bunker."
	if bool(on) and shut(w, entrance) != "":
		return shut(w, entrance)
	var all: Array = (post.members as Array).duplicate()
	for i in ids:
		var id := int(i)
		var unit := _member(entrance, id)
		if unit.is_empty() or int(unit.owner) != int(post.owner):
			return "Those units are no longer in the bunker."
		if unit.has(FLAG) != (not bool(on)):
			return "%s is already in the reaction force." % _name(unit) if bool(on) else "%s is not in the reaction force." % _name(unit)
		if not bool(on):
			continue
		if Floor11.is_vehicle(entrance, unit):
			var def: Dictionary = Content.unit(String(unit.def))
			if bool(def.get("understrike_no_lift", false)):
				return "%s is too big for the lift: it cannot join the reaction force." % _name(unit)
			if not (def.get("weapon") or def.get("weapons")) or SimWorld.Network13.Trips13.is_carrier(unit):
				return "%s does not fight: it cannot join the reaction force." % _name(unit)
			if SimWorld.Network13.busy(w, id):
				return "%s is on a job in the network." % _name(unit)
		if not all.has(id):
			all.append(id)
	if bool(on):
		var force := _force(entrance, all)
		if force.filter(func(u): return Floor11.is_vehicle(entrance, u)).size() > FORCE_VEHICLES:
			return "The reaction force takes two vehicles."
		if _squads(entrance, force) > FORCE_SQUADS:
			return "The reaction force takes two squads."
	return ""


# ---------------------------------------------------------------- commands
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not w.sys_state.has("rail13"):
		return "The command post is not on in this match."
	for field in ["issuer", "bunker_id"]:
		if not typeof(cmd.get(field)) in [TYPE_INT, TYPE_FLOAT]:
			return NOT_VALID
	var err: String = SimWorld.Network13.common_error(w, {"issuer": int(cmd.issuer), "building_id": int(cmd.bunker_id)})
	if err != "":
		return err
	if String(cmd.type) == "command13_set":
		return set_error(w, int(cmd.bunker_id), cmd.get("order"), cmd.get("on"))
	return force_error(w, int(cmd.bunker_id), cmd.get("bunker_unit_ids"), cmd.get("on"))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var entrance: Dictionary = w.entities[int(cmd.bunker_id)]
	var post := post_of(w, int(entrance.id))
	if String(cmd.type) == "command13_force":
		for id in cmd.bunker_unit_ids:
			if bool(cmd.on):
				if SimWorld.Network13.Maglev13.on(w):                   # slice 9: it waits for no train and no module any more
					SimWorld.Network13.Rail13.Trains13.let_go(w, _member(entrance, int(id)))
					SimWorld.Network13.Trips13.leave_hall_way(w, entrance, _member(entrance, int(id)))
				_join(entrance, post, int(id))
			else:
				_leave(entrance, post, int(id))
		_emit(w, "Command13Force", post, {"count": (post.members as Array).size()})
		return
	var order := String(cmd.order)
	post[order] = bool(cmd.on)
	if order == "lock":
		if bool(cmd.on):
			_seal(w, entrance, post, true)
		else:
			_open(w, entrance, post)
	_emit(w, "Command13Order", post, {"order": order, "on": bool(cmd.on)})


static func _join(entrance: Dictionary, post: Dictionary, id: int) -> void:
	_member(entrance, id)[FLAG] = true
	if not post.members.has(id):
		post.members.append(id)
	if not post.out.has(id):
		post.out.append(id)   # it goes to its place on floor 1
	post.members.sort()
	post.out.sort()


static func _leave(entrance: Dictionary, post: Dictionary, id: int) -> void:
	var unit := _member(entrance, id)
	unit.erase(FLAG)
	if (unit.get("uorder", {}) as Dictionary).has(FLAG):
		unit.uorder.erase(FLAG)   # it finishes the way it is on, as the player's
	post.members.erase(id)
	post.out.erase(id)


# ---------------------------------------------------------------- the blast doors
static func _doors(w: SimWorld, entrance: Dictionary, floor: Dictionary, on: bool) -> void:
	w.emit("UnderstrikeLockdown", {"building_id": entrance.id, "floor_id": floor.id, "locked": on, "auto": true})


## Shuts every floor's doors. `first`: the floors the player had locked stay so afterwards. Later a new floor joins, and one the player has
## opened again is the player's.
static func _seal(w: SimWorld, entrance: Dictionary, post: Dictionary, first := false) -> void:
	for floor in entrance.understrike_floors:
		var id := int(floor.id)
		if post.sealed.has(id):
			if not Floor11.locked(floor):
				post.sealed.erase(id)
				post.own.append(id)
			continue
		if post.own.has(id):
			continue
		if first and Floor11.locked(floor) and not floor.has("lock_auto"):
			post.own.append(id)
			continue
		var was := Floor11.locked(floor)
		floor.lockdown = true
		floor.erase("lock_auto")
		post.sealed.append(id)
		if not was:
			_doors(w, entrance, floor, true)


## Opens what the post had shut. On a floor with raiders the doors stay shut until it is safe, as Security's own lockdown.
static func _open(w: SimWorld, entrance: Dictionary, post: Dictionary) -> void:
	for floor in entrance.get("understrike_floors", []):
		if not post.sealed.has(int(floor.id)) or not Floor11.locked(floor):
			continue
		if _hostile(floor):
			floor.lock_seen = true
			floor.lock_auto = true
			continue
		floor.erase("lockdown")
		_doors(w, entrance, floor, false)
	post.sealed = []
	post.own = []


# ---------------------------------------------------------------- tick (Network13.tick, last)
static func tick(w: SimWorld) -> void:
	for id in _sorted(_posts(w)):
		var post: Dictionary = w.sys_state[KEY][id]
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty() or _gone(entrance, post):
			_lose(w, entrance, post)
			w.sys_state[KEY].erase(id)
			continue
		if _floor1(entrance).has("occupied_by"):
			_lose(w, entrance, post)
			continue
		if shut(w, entrance) != "":
			continue
		if bool(post.lock):
			_seal(w, entrance, post)
		_note_fight(entrance, post)
		if (w.tick + int(id)) % STEP == 0:
			_aid(w, entrance)
			_send(w, entrance, post)


## Everything the post commanded ends with it.
static func _lose(w: SimWorld, entrance: Dictionary, post: Dictionary) -> void:
	var had: Array = ORDERS.filter(func(o): return bool(post[o]))
	if not entrance.is_empty():
		_open(w, entrance, post)
	for id in (post.members as Array).duplicate():
		if w.entities.has(id):
			w.entities[id].erase(FLAG)
		_leave(entrance, post, id)
	if not had.is_empty():
		_emit(w, "Command13Lost", post, {"orders": had})
	for order in ORDERS:
		post[order] = false
	post.target = -1
	post.why = []


## The aid post treats the guards on duty; the decontamination line cleans the soldiers on the floor.
static func _aid(w: SimWorld, entrance: Dictionary) -> void:
	for unit_id in SimWorld.Garrison.occupants(w, int(entrance.id)):
		var guard: Dictionary = w.entities.get(int(unit_id), {})
		if not guard.is_empty() and float(guard.hp) < float(guard.max_hp):
			guard.hp = minf(float(guard.max_hp), float(guard.hp) + AID_HP)
			SimWorld.HotState.touch(w, int(unit_id))
	for unit in U.infantry_on_floor(entrance, int(_floor1(entrance).id)):
		if EXPOSED.any(func(k): return unit.has(k)):
			SimWorld.CounterNanite.decontaminate(w, unit)
			for k in EXPOSED:
				unit.erase(k)


## A raid at home, however short: the force's vehicles drive out of their bays to fight without an order, and park again after it.
static func _note_fight(entrance: Dictionary, post: Dictionary) -> void:
	var home := _floor1(entrance)
	if not _hostile(home):
		return
	for unit in _force(entrance, post.members):
		if not post.out.has(int(unit.id)) and unit.get("uorder", {}).is_empty() and Floor11.is_vehicle(entrance, unit) and Floor11.floor_of(entrance, unit) == home:
			post.out.append(int(unit.id))
	post.out.sort()


## A vehicle of the force in the sally port or its bays while the gates are shut: raiders neither see it nor are shot at until the
## lock is breached. It counts in the defence all the same.
static func behind_gate(entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> bool:
	if not unit.has(FLAG) or not Floor11.locked(floor) or floor != _floor1(entrance) or String(floor.get("room", {}).get("full13", "")) != ROOM \
			or int(floor.get("raid", {}).get("breach13", 0)) >= LOCK_BREACH or not Floor11.is_vehicle(entrance, unit):
		return false
	for item in SimWorld.FullFloor13.FloorTypes13.TYPES[ROOM].hall_items:
		if item.name in ["sally port", "QRF vehicle bays"] and Rect2(item.rect[0], item.rect[1], item.rect[2], item.rect[3]).has_point(unit.ufp):
			return true
	return false


## The gate has shut on a vehicle that was on its way out to fight at home: it stands in the gateway, off its bay.
static func _caught(entrance: Dictionary, unit: Dictionary, here: Dictionary, order: Dictionary) -> bool:
	return order.is_empty() and _hostile(here) and behind_gate(entrance, here, unit) and not _in_bay(here, unit)


## Standing order 2, once a second.
static func _send(w: SimWorld, entrance: Dictionary, post: Dictionary) -> void:
	for id in (post.members as Array).duplicate():   # killed, or gone from the bunker
		if _member(entrance, id).is_empty():
			if w.entities.has(id):
				w.entities[id].erase(FLAG)
			post.members.erase(id)
			post.out.erase(id)
	var target := {}
	if bool(post.send):
		for floor in entrance.understrike_floors:
			if _hostile(floor) and (target.is_empty() or int(floor.id) == int(post.target)):
				target = floor
	var before := int(post.target)
	post.target = int(target.get("id", -1))
	var why: Array = []
	var sent := 0
	var force := _force(entrance, post.members)
	for k in force.size():
		var unit: Dictionary = force[k]
		var id := int(unit.id)
		var here := Floor11.floor_of(entrance, unit)
		if here.is_empty() or not unit.has("ufp") or unit.has("ustair") or unit.has("understrike_march") or Floor11.in_cabin(entrance, id):
			continue
		var order: Dictionary = unit.get("uorder", {})
		if String(order.get("type", "")) == "hold":
			if not target.is_empty():
				_say(why, "%s is on Hold." % _name(unit))
			continue
		if not order.is_empty() and not order.has(FLAG) or unit.has("rail13_board"):
			continue   # the player's order first (sent by train: Trains13.BOARD_KEY)
		if _caught(entrance, unit, here, order):   # back to its bay
			var full := _order(w, entrance, unit, here, "move", k)
			if full != "":
				_say(why, full)
			continue
		if target.is_empty() and here == _floor1(entrance) and _hostile(here):   # Send is off: it fights on at home
			continue
		if target.is_empty():
			if post.out.has(id) and _go_home(w, entrance, unit, here, order, k, why):
				post.out.erase(id)
			continue
		if here == target:
			continue
		var block := _way(w, entrance, unit, here, target)
		if int(order.get("floor_id", -1)) == int(target.id):   # on its way: only a closed way is news
			if block != "" or String(order.get("phase", "")) == "blocked":
				_say(why, block if block != "" else SHUT_IN % [_name(unit), _b(entrance, int(here.id))])
			continue
		if block == "":
			block = _order(w, entrance, unit, target, "attack_move", k)
		if block != "":
			_say(why, block)
			continue
		sent += 1
		if not post.out.has(id):
			post.out.append(id)
	post.out.sort()
	if sent > 0:
		U._track(w, entrance)
		_emit(w, "Command13Sent", post, {"floor_id": int(target.id), "count": sent})
	elif before >= 0 and target.is_empty() and not post.out.is_empty():
		_emit(w, "Command13Recalled", post, {"count": (post.out as Array).size()})
	if why != post.why and not why.is_empty():
		_emit(w, "Command13Blocked", post, {"reasons": why})
	post.why = why


static func _say(why: Array, text: String) -> void:
	if not why.has(text):
		why.append(text)


## Back to its place on floor 1. True when it is there (or has no place to take and stands on floor 1).
static func _go_home(w: SimWorld, entrance: Dictionary, unit: Dictionary, here: Dictionary, order: Dictionary, k: int, why: Array) -> bool:
	var home := _floor1(entrance)
	if int(order.get("floor_id", -1)) == int(home.id):
		if String(order.get("phase", "")) == "blocked":
			_say(why, SHUT_IN % [_name(unit), _b(entrance, int(here.id))])
		return false
	if here == home and order.is_empty():
		if Floor11.is_vehicle(entrance, unit):
			if _in_bay(home, unit):   # else it stands where the raid ended, the inner gate perhaps: on to a free bay
				return true
		elif (unit.ufp as Vector2).distance_to(_place(home, k, false)) < 0.8:
			return true
	elif here != home:
		var block := _way(w, entrance, unit, here, home)
		if block != "":
			_say(why, block)
			return false
	var err := _order(w, entrance, unit, home, "move", k)
	if err != "":
		_say(why, err)
	return false


## A vehicle stands in a run of bays of its size, or in the service bay.
static func _in_bay(floor: Dictionary, unit: Dictionary) -> bool:
	var F = SimWorld.FullFloor13
	var points: Array = F.bay_points(floor)
	var size: int = F._size(unit)
	var spots := range(points.size() - size + 1).map(func(b): return F._run_spot(points, b, size))
	spots.append(F.service_spot(floor))
	return spots.any(func(p): return (unit.ufp as Vector2).distance_to(p) < 0.8)


## Where the k-th soldier of the force stands: in the ready room, or on a raided floor in the open hall short of the module.
static func _place(floor: Dictionary, k: int, fight: bool) -> Vector2:
	if String(floor.get("room", {}).get("full13", "")) != ROOM:
		return Vector2(7.6 + (k % 4) * 0.8, 5.0 + float(k / 4) * 0.8) if fight else Vector2(5.6 + (k % 3) * 0.5, 5.4 + float(k / 3) * 0.5)
	return Vector2(4.6 + (k % 4) * 0.6, 7.0 + float(k / 4) * 0.7) if fight else Vector2(16.4 + (k % 3) * 0.5, 0.6 + float(k / 3) * 0.6)


## Gives the order; "" or why there is no room for it.
static func _order(w: SimWorld, entrance: Dictionary, unit: Dictionary, floor: Dictionary, type: String, k: int) -> String:
	if not Floor11.is_vehicle(entrance, unit):
		Floor11._dequeue(entrance, int(unit.id))
		unit.uorder = {"type": type, "floor_id": int(floor.id), "target": _place(floor, k, type == "attack_move"), "path": [], "phase": "plan",
			"reinforce": true, FLAG: true}
		return ""
	var spot: Vector2 = SimWorld.FullFloor13.claim_spot(entrance, floor, unit)
	if spot == Vector2.INF or not SimWorld.Network13.Trips13._spot_clear(floor, unit, spot, w):
		return "%s has no free vehicle bay for %s." % [_b(entrance, int(floor.id)), _name(unit)]
	Floor11._dequeue(entrance, int(unit.id))
	SimWorld.Network13.Trips13._park_order(int(floor.id), unit, spot, {"type": type, "reinforce": true, FLAG: true})
	return ""


## "" when `unit` can get from `here` to `there`, else the closed way, named.
static func _way(w: SimWorld, entrance: Dictionary, unit: Dictionary, here: Dictionary, there: Dictionary) -> String:
	var lift := ""
	if not U.bunker_has_power(w, entrance):
		lift = "the lift has no power"
	elif not U.sector_operational(there):
		lift = "the lift does not stop on %s" % _b(entrance, int(there.id))
	if Floor11.is_vehicle(entrance, unit):
		return "" if lift == "" else "%s cannot reach %s: %s." % [_name(unit), _b(entrance, int(there.id)), lift]
	var at := Floor11.floor_index(entrance, int(here.id))
	var to := Floor11.floor_index(entrance, int(there.id))
	while at != to:
		var link := Floor11.stair_link(w, entrance, at, to)
		if link.is_empty():
			var next := at + signi(to - at)
			return "The way from B%d to B%d is closed: %s, and %s." % [at + 1, next + 1,
				"raiders stand on the stairs" if _hostile(entrance.understrike_floors[next]) and next != to else "the stairs have collapsed", lift]
		if String(link.kind) == "lift":
			return ""
		at += signi(to - at)
	return ""


# ---------------------------------------------------------------- read side (the command card, tests)
## What the command card shows, or {} without a post: {floor_id, shut, orders: {auto|send|lock: {on, error}}, force: [{id, name, floor, vehicle,
## state}], vehicles, squads, vehicle_max, squad_max, target (floor id or -1), target_name, blocked: [texts], guards, guard_max, posts:
## [{name, guards}], breach: 0..100 or -1, sealed: [floor ids]}. state: ready | on its way | fighting | coming back | under orders | hold.
static func page(w: SimWorld, bunker: int) -> Dictionary:
	var post := post_of(w, bunker)
	var entrance: Dictionary = w.entities.get(bunker, {})
	if post.is_empty() or entrance.is_empty() or _gone(entrance, post):
		return {}
	var orders := {}
	for order in ORDERS:
		orders[order] = {"on": bool(post[order]), "error": set_error(w, bunker, order, not bool(post[order]))}
	var units := _force(entrance, post.members)
	var guards: int = SimWorld.Garrison.occupants(w, bunker).size()
	var raid: Dictionary = _floor1(entrance).get("raid", {})
	return {"floor_id": int(post.floor_id), "shut": shut(w, entrance), "orders": orders,
		"force": units.map(func(u): return {"id": int(u.id), "name": _name(u), "vehicle": Floor11.is_vehicle(entrance, u),
			"floor": int(Floor11.floor_of(entrance, u).get("id", -1)), "state": _state(entrance, post, u)}),
		"vehicles": units.filter(func(u): return Floor11.is_vehicle(entrance, u)).size(), "vehicle_max": FORCE_VEHICLES,
		"squads": _squads(entrance, units), "squad_max": FORCE_SQUADS, "target": int(post.target),
		"target_name": _b(entrance, int(post.target)) if int(post.target) >= 0 else "", "blocked": (post.why as Array).duplicate(),
		"guards": guards, "guard_max": SimWorld.Garrison.cap_of(entrance),
		"posts": range(POSTS.size()).map(func(i): return {"name": POSTS[i], "guards": clampi(guards / 4 + int(i < guards % 4), 0, 2)}),
		"breach": int(raid.get("breach13", 0)) * 100 / LOCK_BREACH if Floor11.locked(_floor1(entrance)) and not raid.is_empty() else -1,
		"sealed": (post.sealed as Array).duplicate()}


static func _state(entrance: Dictionary, post: Dictionary, unit: Dictionary) -> String:
	var order: Dictionary = unit.get("uorder", {})
	if String(order.get("type", "")) == "hold":
		return "hold"
	if not order.is_empty() and not order.has(FLAG) or unit.has("rail13_board"):
		return "under orders"
	if int(post.target) >= 0:
		return "fighting" if int(Floor11.floor_of(entrance, unit).get("id", -1)) == int(post.target) else ("on its way" if post.out.has(int(unit.id)) else "ready")
	if order.is_empty() and post.out.has(int(unit.id)) and _hostile(Floor11.floor_of(entrance, unit)):
		return "fighting"   # Send is off and the raid is at home
	return "coming back" if post.out.has(int(unit.id)) else "ready"


## True while the whole bunker is locked down: the floor's own look is the emergency one.
static func locked_down(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> bool:
	return w != null and w.sys_state.has(KEY) and floor.get("room", {}).has(BY) and _commands(w, entrance, "lock")
