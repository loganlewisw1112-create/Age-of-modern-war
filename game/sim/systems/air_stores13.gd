extends RefCounted
## G13 slice 5 AIR-11: weapons lift rooms and the deep stores floor. Loads really travel: ammo leaves the bunker's stock for the shelves of the deep stores,
## is packed into frames, rides a weapons lift to a floor's rack, and only from there into an aircraft (Craft13.fill -> draw). Empty frames ride back down.
## Lifts (owner, 2026-12-10): the shared one serves Gryphon, Wyvern and Furies; the Wyvern has its own shaft to the stores as well; the Basilisk has its own
## magazine, filled from the top of the bunker. A bunker without a deep stores floor arms the three from its stock by hand, as before it was built.
## sys_state.air_stores13 = {ver, bunkers {bunker id: B}}, only when cfg.airwing13.
##   B {bunker, owner, deep (floor id, -1), shelf (ammo), want (what the shelf is kept at), pool {deep, basilisk: empty frames at the bottom}, racks {floor id: {type, ammo, frames}},
##     lifts {name: lift}, first (floor id served first, -1), why}
##   lift {name, hp, down, on (false: stopped by the player), state idle | load | up | unload | back, t, total, to (floor id), ammo, frames (in the car), why}
## A lift that is damaged, stopped or without a working floor below stands where it is, and so rearming stops, with the reason. No power: half pace.
## Events: AirLoadLeft, AirLoadArrived, AirWeaponsLiftDown, AirWeaponsLiftUp.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const Bank13 = preload("res://sim/systems/air_bank13.gd")
const KEY := "air_stores13"


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func rule(id: String) -> int:
	return int(C5.stores("rules")[id])


static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "bunkers": {}}


static func of(w: SimWorld, bunker: int) -> Dictionary:
	return w.sys_state.get(KEY, {}).get("bunkers", {}).get(bunker, {})


static func _emit(w: SimWorld, type: String, B: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(B.owner)], "building_id": int(B.bunker)}.merged(data, true))


# ---------------------------------------------------------------- records
static func _sync(w: SimWorld) -> void:
	var all: Dictionary = w.sys_state[KEY].bunkers
	for bunker in _wing()._ids(w.sys_state[AirTube13.KEY].tubes):
		if not w.entities.has(bunker):
			continue
		var deep := -1
		var there := {}
		for floor in w.entities[bunker].get("understrike_floors", []):
			var type := String(floor.get("room", {}).get("full13", ""))
			if type == "air_stores":
				deep = int(floor.id)
			elif C5.stores("racks").has(type) and (type != "maglev_terminal" or SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Maglev13.MagModules13.weapons_stop(w, bunker)):   # slice 9: with its weapons lift room
				there[int(floor.id)] = type
		if not all.has(bunker):
			if deep < 0 and not there.values().has("air_basilisk"):
				continue
			all[bunker] = {"bunker": bunker, "owner": int(w.entities[bunker].owner), "deep": -1, "shelf": 0, "want": rule("want"), "pool": {}, "racks": {}, "lifts": {}, "first": -1, "why": ""}
		_fit(all[bunker], deep, there)


static func _fit(B: Dictionary, deep: int, there: Dictionary) -> void:
	if deep >= 0 and int(B.deep) < 0:
		B.pool.deep = rule("frames_deep")
	if deep < 0 and int(B.deep) >= 0:
		B.shelf = 0   # lost with the floor
		B.pool.erase("deep")
	B.deep = deep
	Bank13.fit(B)
	for id in there:
		var own: bool = there[id] == "air_basilisk"
		if not B.racks.has(id) and (own or deep >= 0):
			B.racks[id] = {"type": there[id], "ammo": 0, "frames": 0}
			if own:
				B.pool.basilisk = rule("frames_basilisk")
	for id in _wing()._ids(B.racks):
		if not there.has(id):
			B.racks.erase(id)
	var types: Array = B.racks.values().map(func(r): return r.type)
	var L := C5.stores("lifts")
	for name in _wing()._ids(L):
		var works: bool = (L[name].floors as Array).any(func(t): return types.has(t)) and (deep >= 0 or L[name].from == "top")
		if works and not B.lifts.has(name):
			B.lifts[name] = {"name": name, "hp": rule("hp"), "down": false, "on": true, "state": "idle", "t": 0, "total": 0, "to": -1, "ammo": 0, "frames": 0, "why": ""}
		elif not works:
			B.lifts.erase(name)
	if not B.racks.has(int(B.first)):
		B.first = -1


static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, _killer: int) -> void:
	w.sys_state[KEY].bunkers.erase(int(entrance.id))


# ---------------------------------------------------------------- what the floors take
## `n` ammo for an aircraft or a drone on this floor: "" when it got it, else why not. Whole loads only, from the floor's rack.
static func draw(w: SimWorld, bunker: int, floor_id: int, n: int) -> String:
	var B := of(w, bunker)
	var rack: Dictionary = B.get("racks", {}).get(floor_id, {})
	if not rack.is_empty() and int(rack.ammo) >= n:
		rack.ammo = int(rack.ammo) - n
		return ""
	if rack.is_empty() or int(B.deep) < 0 and rack.type != "air_basilisk":
		return "" if Stock13.spend_at(w, w.entities[bunker], {"ammo": n}, "air_service") else "Not enough ammo in stock to arm it."
	return "No load on its rack. " + wait_reason(w, B, floor_id)


## Why this floor's rack is not being filled now, in plain words.
static func wait_reason(w: SimWorld, B: Dictionary, floor_id: int) -> String:
	var rack: Dictionary = B.racks[floor_id]
	if _floor_error(w, B, floor_id) != "":
		return "No load comes here: this floor is raided, held, damaged or switched off."
	var why := ""
	for name in _wing()._ids(B.lifts):
		if not (C5.stores("lifts")[name].floors as Array).has(rack.type):
			continue
		var lift: Dictionary = B.lifts[name]
		var stop := lift_error(w, B, lift)
		if stop == "":
			if int(lift.to) == floor_id and lift.state in ["load", "up", "unload"]:
				return "The next one is on the %s." % C5.stores("lifts")[name].name
			return String(B.why) if String(B.why) != "" else "It waits for the %s." % C5.stores("lifts")[name].name
		if why == "":
			why = stop
	return why


## Why a lift stands still, or "".
static func lift_error(w: SimWorld, B: Dictionary, lift: Dictionary) -> String:
	var L: Dictionary = C5.stores("lifts")[lift.name]
	if bool(lift.down):
		return "The %s is damaged: crews are repairing it." % L.name
	if not bool(lift.on):
		return "The %s is stopped by your order." % L.name
	if L.from == "deep" and _floor_error(w, B, int(B.deep)) != "":
		return "The deep stores stand still: their floor is raided, held, damaged or switched off."
	return "" if int(lift.to) < 0 or _floor_error(w, B, int(lift.to)) == "" else "The %s waits: the floor it goes to is shut." % L.name


static func _floor_error(w: SimWorld, B: Dictionary, floor_id: int) -> String:
	var entrance: Dictionary = w.entities[int(B.bunker)]
	var i := Floor11.floor_index(entrance, floor_id)
	var why := AirTube13.gate_error(entrance, i) if i >= 0 else "There is no such floor."
	return why if why != "" or B.racks.get(floor_id, {}).get("type", "") != "maglev_terminal" else SimWorld.Network13.Maglev13.MagModules13.stop_error(w, int(B.bunker), floor_id)   # slice 9


# ---------------------------------------------------------------- tick
static func tick(w: SimWorld) -> void:
	var look := w.tick % 20 == 0
	if look:
		_sync(w)
	var all: Dictionary = w.sys_state[KEY].bunkers
	for bunker in _wing()._ids(all):
		var B: Dictionary = all[bunker]
		var entrance: Dictionary = w.entities[bunker]
		if int(entrance.owner) != int(B.owner):
			continue
		var power: bool = _wing().power(w, bunker)
		if w.tick % 2 == 1 and not power:
			continue
		if look:
			_intake(w, B, entrance)
			Bank13.tick(w, B, entrance)
		var asks: bool = _wing().turn(w.tick + int(B.bunker), 5, power)
		for name in _wing()._ids(B.lifts):
			var lift: Dictionary = B.lifts[name]
			if not asks and not look and lift.state == "idle":
				continue
			if look and int(lift.hp) < rule("hp"):
				_mend(w, B, lift)
			_tick_lift(w, B, lift, entrance, power)


static func _intake(w: SimWorld, B: Dictionary, entrance: Dictionary) -> void:
	B.why = ""
	if int(B.deep) < 0 or _floor_error(w, B, int(B.deep)) != "":
		return
	var n := mini(rule("intake"), int(B.want) - int(B.shelf))
	if n > 0 and Stock13.spend_at(w, entrance, {"ammo": n}, "air_stores"):
		B.shelf = int(B.shelf) + n
	elif n > 0 and int(B.shelf) < rule("frame"):
		B.why = "The deep stores are empty: not enough ammo in stock."


## Lift `name` ends at floors of this type, or is loaded there.
static func serves(name: String, type: String) -> bool:
	var L: Dictionary = C5.stores("lifts")[name]
	return (L.floors as Array).has(type) or type == "air_stores" and L.from == "deep"


static func _mend(w: SimWorld, B: Dictionary, lift: Dictionary) -> void:
	for floor in w.entities[int(B.bunker)].understrike_floors:
		if floor.has("air_held13") and serves(String(lift.name), String(floor.get("room", {}).get("full13", ""))):
			return
	lift.hp = mini(rule("hp"), int(lift.hp) + rule("mend"))
	if bool(lift.down) and int(lift.hp) * 2 >= rule("hp"):
		lift.down = false
		_emit(w, "AirWeaponsLiftUp", B, {"lift": String(lift.name)})


static func damage_lift(w: SimWorld, bunker: int, name: String, amount: int, by := -1) -> bool:
	var B := of(w, bunker)
	var lift: Dictionary = B.get("lifts", {}).get(name, {})
	if lift.is_empty() or amount <= 0 or int(lift.hp) <= 0:
		return false
	lift.hp = maxi(0, int(lift.hp) - amount)
	if int(lift.hp) > 0 or bool(lift.down):
		return false
	lift.down = true
	_emit(w, "AirWeaponsLiftDown", B, {"lift": name, "by": by})
	return true


## Floors between the place its loads come from and floor `to`.
static func _way(entrance: Dictionary, B: Dictionary, lift: Dictionary, to: int) -> int:
	var i := Floor11.floor_index(entrance, to)
	return i + 1 if C5.stores("lifts")[lift.name].from == "top" else absi(Floor11.floor_index(entrance, int(B.deep)) - i)


static func _go(lift: Dictionary, state: String, ticks: int) -> void:
	lift.state = state
	lift.t = ticks
	lift.total = ticks


## Within the tick, from what the gates have just found: nothing stands in this lift's way. False: lift_error says what.
static func _runs(w: SimWorld, B: Dictionary, lift: Dictionary) -> bool:
	var found := AirTube13.found_now(w, int(B.bunker))
	return not bool(lift.down) and bool(lift.on) and (found.has(int(B.deep)) or C5.stores("lifts")[lift.name].from != "deep") and (int(lift.to) < 0 or found.has(int(lift.to)))


static func _tick_lift(w: SimWorld, B: Dictionary, lift: Dictionary, entrance: Dictionary, power: bool) -> void:
	var idle: bool = lift.state == "idle"
	if idle and not _wing().turn(w.tick + int(B.bunker), 5, power):
		return
	lift.why = "" if _runs(w, B, lift) else lift_error(w, B, lift)
	if lift.why != "":
		return   # it stands where it is, with what it carries
	if idle:
		_pick(w, B, lift, entrance)
		return
	if lift.state != "back" and B.racks.get(int(lift.to), {}).get("type", "") == "maglev_terminal" and _floor_error(w, B, int(lift.to)) != "":
		_go(lift, "back", rule("ride") * maxi(1, _way(entrance, B, lift, int(lift.to))))   # slice 9: that room is off or wrecked: the load goes back, the other floors want theirs
		return
	lift.t = int(lift.t) - 1
	if int(lift.t) > 0:
		return
	var rack: Dictionary = B.racks.get(int(lift.to), {})
	var ride := rule("ride") * maxi(1, _way(entrance, B, lift, int(lift.to)))
	match String(lift.state):
		"load":
			_go(lift, "up", ride)
			_emit(w, "AirLoadLeft", B, {"lift": String(lift.name), "floor_id": int(lift.to), "ammo": int(lift.ammo)})
		"up":
			_go(lift, "unload", rule("load"))
		"unload":
			if not rack.is_empty():
				rack.ammo = int(rack.ammo) + int(lift.ammo)
				rack.frames = int(rack.frames) + int(lift.frames)
				_emit(w, "AirLoadArrived", B, {"lift": String(lift.name), "floor_id": int(lift.to), "ammo": int(lift.ammo)})
				lift.ammo = 0
				lift.frames = mini(rule("car"), spent(rack))
				rack.frames = int(rack.frames) - int(lift.frames)
			_go(lift, "back", ride)
		"back":
			var pool := _pool(lift)
			B.pool[pool] = int(B.pool.get(pool, 0)) + int(lift.frames)
			if pool == "deep":
				B.shelf = int(B.shelf) + int(lift.ammo)   # its floor was gone: the load comes back
			lift.frames = 0
			lift.ammo = 0
			lift.to = -1
			_go(lift, "idle", 0)


static func _pool(lift: Dictionary) -> String:
	return "basilisk" if lift.name == "basilisk" else "deep"


## Empty frames on a floor.
static func spent(rack: Dictionary) -> int:
	return int(rack.frames) - ceili(int(rack.ammo) / float(rule("frame")))


## The next floor: the player's first choice, else the emptiest rack; what another lift already brings counts. An empty car goes for empty frames only when none are left below.
static func _pick(w: SimWorld, B: Dictionary, lift: Dictionary, entrance: Dictionary) -> void:
	var F := rule("frame")
	var pool := _pool(lift)
	var best := -1
	var least := 1000
	var fetch := -1
	var serves: Array = C5.stores("lifts")[lift.name].floors
	var found := AirTube13.found_now(w, int(B.bunker))
	var on_way := {}
	for other in B.lifts.values():
		on_way[int(other.to)] = int(on_way.get(int(other.to), 0)) + int(other.ammo)
	for id in _wing()._ids(B.racks):
		var rack: Dictionary = B.racks[id]
		if not serves.has(rack.type):
			continue
		var cap := int(C5.stores("racks")[rack.type])
		var coming: int = on_way.get(id, 0)
		var full := int(rack.ammo) + coming + F > cap
		var empties := spent(rack) > 0
		if full and not empties or (not found.has(id) or rack.type == "maglev_terminal") and _floor_error(w, B, id) != "":
			continue   # the floor last: finding it costs the most, and a full rack wants nothing
		if empties:
			fetch = id
		if full:
			continue
		var part := (int(rack.ammo) + coming) * 100 / cap
		if id == int(B.first):
			part = -1
		if part < least:
			least = part
			best = id
	if best < 0:
		return
	var frames := int(B.pool.get(pool, 0))
	if frames <= 0:
		if fetch >= 0:
			lift.to = fetch
			_go(lift, "load", 1)   # up with nothing, down with empty frames
		return
	var cap := int(C5.stores("racks")[B.racks[best].type])
	var n := mini(mini(rule("car"), frames), (cap - int(B.racks[best].ammo)) / F)
	if pool == "deep":
		n = mini(n, int(B.shelf) / F)
	elif Stock13.can_spend_at(w, entrance, {"ammo": n * F}) != "":
		n = 1
	if n <= 0 or pool == "basilisk" and not Stock13.spend_at(w, entrance, {"ammo": n * F}, "air_stores"):
		if pool == "basilisk":
			B.why = "Not enough ammo in stock for its magazine."
		return
	if pool == "deep":
		B.shelf = int(B.shelf) - n * F
	B.pool[pool] = frames - n
	lift.frames = n
	lift.ammo = n * F
	lift.to = best
	_go(lift, "load", rule("load"))


# ---------------------------------------------------------------- orders
## {type, issuer, building_id}: air_lift (lift, on), air_first (floor_id, or -1 for none), air_shelf (amount: what the deep stores are kept at).
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not _wing().on(w):
		return AirTube13.NOT_ON
	for field in ["building_id", "floor_id", "amount"]:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return AirTube13.NOT_VALID
	var err: String = SimWorld.Network13.common_error(w, cmd)
	if err != "":
		return err
	var B := of(w, int(cmd.building_id))
	if cmd.type in ["air_fuel", "air_bank"] and not B.has("bank"):
		return Bank13.order_error(B, cmd)
	if B.is_empty() or (B.lifts as Dictionary).is_empty() and not B.has("bank"):
		return "This bunker has no weapons lift."
	if int(B.owner) != int(cmd.issuer):
		return "This floor was built by another side: it does not work for you."
	match String(cmd.type):
		"air_fuel", "air_bank":
			return Bank13.order_error(B, cmd)
		"air_lift":
			if typeof(cmd.get("lift")) != TYPE_STRING or not B.lifts.has(cmd.lift) or typeof(cmd.get("on")) != TYPE_BOOL:
				return AirTube13.NOT_VALID
			return "This order already stands." if bool(cmd.on) == bool(B.lifts[cmd.lift].on) else ""
		"air_first":
			var id := int(cmd.get("floor_id", -1))
			if id != -1 and not B.racks.has(id):
				return "Choose a floor with a weapons lift room."
			return "This order already stands." if id == int(B.first) else ""
		"air_shelf":
			if int(B.deep) < 0:
				return "Build a deep stores floor first."
			var n := int(cmd.get("amount", -1))
			return "" if n >= 0 and n <= rule("shelf") else "The deep stores hold %d ammo." % rule("shelf")
	return AirTube13.NOT_VALID


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var B := of(w, int(cmd.building_id))
	match String(cmd.type):
		"air_fuel", "air_bank":
			Bank13.apply(B, cmd)
		"air_lift":
			B.lifts[cmd.lift].on = bool(cmd.on)
		"air_first":
			B.first = int(cmd.get("floor_id", -1))
		"air_shelf":
			B.want = int(cmd.amount)


## Tests and the practice builder: shelves and racks full, their frames taken from the pools.
static func fill_now(w: SimWorld, bunker: int) -> void:
	_sync(w)
	var B := of(w, bunker)
	B.shelf = int(B.want) if int(B.deep) >= 0 else 0
	if B.has("bank"):
		B.bank.e = Bank13.rule("full")
		B.fuel = int(B.fuel_want)
	for id in _wing()._ids(B.racks):
		var rack: Dictionary = B.racks[id]
		var pool := "basilisk" if rack.type == "air_basilisk" else "deep"
		var n := mini(int(C5.stores("racks")[rack.type]) / rule("frame"), int(B.pool[pool]))
		rack.ammo = int(rack.ammo) + n * rule("frame")
		rack.frames = int(rack.frames) + n
		B.pool[pool] = int(B.pool[pool]) - n


# ---------------------------------------------------------------- read side (pure)
static func page(w: SimWorld, building: int, fid: int) -> Dictionary:
	var B := of(w, building)
	if B.is_empty() or int(B.owner) != fid or not w.entities.has(building):
		return {}
	var lifts: Array = []
	for name in _wing()._ids(B.lifts):
		var lift: Dictionary = B.lifts[name]
		lifts.append(lift.merged({"title": String(C5.stores("lifts")[name].name), "why": lift_error(w, B, lift), "percent": 100 - int(lift.t) * 100 / maxi(1, int(lift.total))}, true))
	var racks: Array = []
	for id in _wing()._ids(B.racks):
		racks.append({"floor_id": id, "type": B.racks[id].type, "ammo": int(B.racks[id].ammo), "cap": int(C5.stores("racks")[B.racks[id].type]), "spent": spent(B.racks[id]), "wait": "" if int(C5.stores("racks")[B.racks[id].type]) - int(B.racks[id].ammo) < rule("frame") else wait_reason(w, B, id)})   # loads are whole frames: with less than one missing it waits for nothing
	return {"deep": int(B.deep), "shelf": int(B.shelf), "want": int(B.want), "shelf_cap": rule("shelf"), "first": int(B.first), "lifts": lifts, "racks": racks, "pool": (B.pool as Dictionary).duplicate(), "why": String(B.why)}.merged(Bank13.page(B))


## All ammo of a bunker's stores, wherever it is on its way (tests, check).
static func ammo_in(B: Dictionary) -> int:
	var n := int(B.shelf)
	for x in (B.racks as Dictionary).values() + (B.lifts as Dictionary).values():
		n += int(x.ammo)
	return n


static func frames_in(B: Dictionary) -> int:
	var n := 0
	for k in B.pool:
		n += int(B.pool[k])
	for x in (B.racks as Dictionary).values() + (B.lifts as Dictionary).values():
		n += int(x.frames)
	return n


static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	for id in _wing()._ids(w.sys_state[KEY].bunkers):
		var B := of(w, id)
		if frames_in(B) > rule("frames_deep") + rule("frames_basilisk"):
			errors.append("stores of bunker %d: more frames than were made" % id)
		errors.append_array(Bank13.check(B))
		if int(B.shelf) < 0 or B.pool.values().any(func(n): return int(n) < 0):
			errors.append("stores of bunker %d: less than nothing on a shelf" % id)
		for f in B.racks:
			if int(B.racks[f].ammo) < 0 or spent(B.racks[f]) < 0:
				errors.append("rack of floor %d: %d ammo in %d frames" % [f, B.racks[f].ammo, B.racks[f].frames])
	return errors
