extends RefCounted
## G13 slice 5 AIR-07: the Furies floor: drone lines, the canister store, the revolver magazine, salvos, the recovery feed, and orders. The flight of the
## drones is air_drones13.gd. A stowed drone is a number in the store, never an entity, so a full store of 1000 costs nothing; only what flies is a unit.
## sys_state.air_furies13 = {ver, floors {floor id: F}, flights {unit id: R}, scan {area key: list}}, only when cfg.airwing13.
##   F {id, bunker, owner, stock {type: n}, worn {type: n} (home, waiting for ammo), lines [{type, t}], queue [type a batch], keep {type: n}, nose {type: its nose when it launches by itself},
##     auto {harpy, halo}, orders [{id, type, nose, n, target, target_id, auto}], mag {state ready | fire | cool | load, t, order, left, k, book, lane}, feed {book, lane, ids, k}, near, off, why,
##     made, used, lost, serve}
## Magazine (owner): six canisters, fired one at a time while it turns (one a second); then the gas recharges and six more are loaded, and only then the next
##   salvo goes. Halos need no folding: the fastest to load. A salvo leaves by the launch cells in the portal's collar (a lane of its own, "drone_cells"), and by the
##   central tube when the collar is broken; six at a time come home through the recovery cell ("drone_feed") straight into the reload feed.
## Harpies and Halos go up by themselves when ground troops, or drones and helicopters, come in range; Strix only by order. No recon, no perching.
## Books: made = stock + worn + in the magazine + flying + used + lost. Integer counts, ascending ids, no random source.
## Events: AirDronesBuilt, AirSalvoBooked, AirSalvoLoaded, AirDroneLaunched, AirDroneHome, AirDroneLost, AirDroneUsed (air_drones13).

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Stores13 = preload("res://sim/systems/air_stores13.gd")
const Drones13 = preload("res://sim/systems/air_drones13.gd")
const Attack13 = preload("res://sim/systems/air_attack13.gd")

const KEY := "air_furies13"
const TYPES := ["strix", "harpy", "halo"]
const CELLS := "drone_cells"
const FEED := "drone_feed"
const NAMES := {"strix": "Strix", "harpy": "Harpy", "halo": "Halo"}


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func T(type: String) -> Dictionary:
	return C5.furies("types")[type]


static func swarm(id: String) -> int:
	return int(C5.furies("swarm")[id])


static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "floors": {}, "flights": {}, "scan": {}}


static func state(w: SimWorld) -> Dictionary:
	return w.sys_state.get(KEY, {"floors": {}, "flights": {}, "scan": {}})


static func floor_of(w: SimWorld, id: int) -> Dictionary:
	return state(w).floors.get(id, {})


static func _emit(w: SimWorld, type: String, F: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(F.owner)], "building_id": int(F.bunker), "floor_id": int(F.id)}.merged(data, true))


static func each(v: Variant) -> Dictionary:
	return {"strix": v, "harpy": v, "halo": v}


# ---------------------------------------------------------------- records
static func _sync(w: SimWorld) -> void:
	var floors: Dictionary = state(w).floors
	var there := {}
	for bunker in _wing()._ids(w.sys_state[AirTube13.KEY].tubes):
		for floor in w.entities.get(bunker, {}).get("understrike_floors", []):
			if String(floor.get("room", {}).get("full13", "")) != "air_furies":
				continue
			var id := int(floor.id)
			there[id] = true
			if floors.has(id):
				continue
			floors[id] = {"id": id, "bunker": bunker, "owner": int(w.entities[bunker].owner), "stock": each(0), "worn": each(0), "lines": [], "queue": [], "keep": each(0),
				"nose": {"strix": "warhead", "harpy": "grenade", "halo": "charge"}, "auto": {"harpy": true, "halo": true}, "orders": [], "mag": {"state": "ready", "t": 0, "order": {}, "left": 0, "k": 0, "book": -1, "lane": ""},
				"feed": {"book": -1, "lane": "", "ids": [], "k": 0}, "near": -1, "off": "", "why": "", "made": 0, "used": 0, "lost": 0, "serve": 0}
			for i in int(C5.furies("lines").cells):
				floors[id].lines.append({"type": "", "t": 0})
			AirTube13.add_lane(w, bunker, CELLS, "drone cells", false)
			AirTube13.add_lane(w, bunker, FEED, "recovery cell", false)
	for id in _wing()._ids(floors):
		if not there.has(id):
			_drop(w, floors[id])


## The floor is lost with all in it. What flies goes to another Furies floor of its side, or flies on until its charge is used up.
static func _drop(w: SimWorld, F: Dictionary) -> void:
	for name in [CELLS, FEED]:
		AirTube13.drop_lane(w, int(F.bunker), name)
	state(w).floors.erase(int(F.id))
	for id in _wing()._ids(state(w).flights):
		var R: Dictionary = state(w).flights[id]
		if int(R.floor) == int(F.id):
			find_home(w, R)


## The nearest own Furies floor takes over a drone (its counts too); true when there is one.
static func find_home(w: SimWorld, R: Dictionary) -> bool:
	var e: Dictionary = w.entities.get(int(R.id), {})
	var best := {}
	var near := INF
	for id in _wing()._ids(state(w).floors):
		var F: Dictionary = state(w).floors[id]
		if e.is_empty() or int(F.owner) != int(R.owner) or id == int(R.floor) or not holds(w, F) or count(w, F) >= int(C5.furies("store").places):
			continue
		var d := Vector2(e.pos).distance_to(w.entities[int(F.bunker)].pos)
		if d < near:
			near = d
			best = F
	var old := floor_of(w, int(R.floor))
	if best.is_empty():
		return false
	if not old.is_empty():
		old.made = int(old.made) - 1
	best.made = int(best.made) + 1
	R.floor = int(best.id)
	return true


static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, _killer: int) -> void:
	for id in _wing()._ids(state(w).floors):
		var F := floor_of(w, id)
		if int(F.bunker) == int(entrance.id):
			_drop(w, F)


static func holds(w: SimWorld, F: Dictionary) -> bool:
	return w.entities.has(int(F.bunker)) and int(w.entities[int(F.bunker)].owner) == int(F.owner)


static func flying(w: SimWorld, F: Dictionary) -> int:
	var n := 0
	for R in state(w).flights.values():
		n += 1 if int(R.floor) == int(F.id) else 0
	return n


## Drones that are its own now, wherever they are (used and lost ones are not).
static func count(w: SimWorld, F: Dictionary) -> int:
	return int(F.made) - int(F.used) - int(F.lost)


static func _coming(F: Dictionary) -> int:
	return ((F.queue as Array).size() + (F.lines as Array).filter(func(l): return l.type != "").size()) * int(C5.furies("lines").batch)


static func of_type(w: SimWorld, F: Dictionary, type: String) -> int:
	var n := int(F.stock[type]) + int(F.worn[type]) + (int(F.mag.left) if F.mag.state == "fire" and F.mag.order.get("type", "") == type else 0)
	for R in state(w).flights.values():
		n += 1 if int(R.floor) == int(F.id) and R.type == type else 0
	return n


# ---------------------------------------------------------------- tick (AirWing13.tick, last)
static func tick(w: SimWorld) -> void:
	if w.tick % 20 == 0:
		_sync(w)
	var S := state(w)
	if (S.floors as Dictionary).is_empty() and (S.flights as Dictionary).is_empty():
		return
	for id in _wing()._ids(S.floors):
		var F: Dictionary = S.floors[id]
		if not holds(w, F):
			_put_back(w, F)
			continue
		F.off = _wing().floor_off(w, F)
		_tick_feed(w, F)
		_tick_fire(w, F)   # canisters on their way up leave whatever becomes of the floor
		var power := U.bunker_has_power(w, w.entities[int(F.bunker)])
		if F.off != "" or w.tick % 2 == 1 and not power:
			continue
		_tick_lines(w, F)
		_tick_serve(w, F)
		_tick_magazine(w, F)
		if _wing().turn(w.tick + id, swarm("scan"), power):
			_tick_guard(w, F)
	Drones13.tick(w, S)


static func _tick_lines(w: SimWorld, F: Dictionary) -> void:
	var L := C5.furies("lines")
	for line in F.lines:
		if line.type == "":
			if not (F.queue as Array).is_empty():
				line.type = F.queue.pop_front()
				line.t = int(L.ticks)
			continue
		line.t = int(line.t) - 1
		if int(line.t) <= 0:
			F.stock[line.type] = int(F.stock[line.type]) + int(L.batch)
			F.made = int(F.made) + int(L.batch)
			_emit(w, "AirDronesBuilt", F, {"drone": line.type, "count": int(L.batch)})
			line.type = ""
	if w.tick % 20 < 2 and (F.queue as Array).is_empty():
		for type in TYPES:
			if of_type(w, F, type) + (F.lines as Array).filter(func(l): return l.type == type).size() * int(L.batch) < int(F.keep[type]) and build_error(w, F, type, 1) == "":
				_order(w, F, type, 1)
				return


## Drones that came home get a new charge out of the floor's rack, one at a time.
static func _tick_serve(w: SimWorld, F: Dictionary) -> void:
	F.serve = maxi(0, int(F.serve) - 1)
	if int(F.serve) > 0:
		return
	F.why = ""
	for type in TYPES:
		if int(F.worn[type]) > 0:
			F.serve = int(C5.furies("store").service)
			var err := Stores13.draw(w, int(F.bunker), int(F.id), int(T(type).ammo))
			if err != "":
				F.why = err
				F.serve = 20
				return
			F.worn[type] = int(F.worn[type]) - 1
			F.stock[type] = int(F.stock[type]) + 1
			return


# ---------------------------------------------------------------- the revolver magazine
static func _index(w: SimWorld, F: Dictionary) -> int:
	return Floor11.floor_index(w.entities[int(F.bunker)], int(F.id))


## The way out now: {lane, why}. The cells stand in the portal's collar; with the collar broken the salvo takes the tube.
static func _way(w: SimWorld, F: Dictionary) -> Dictionary:
	var i := _index(w, F)
	var why := AirTube13.tube_error(w, int(F.bunker), i)
	if why != "":
		return {"lane": "", "why": why}
	var portal: Dictionary = w.entities[int(AirTube13.tube_of(w, int(F.bunker)).portal)]
	return {"lane": CELLS if AirTube13._percent(portal) >= int(C5.furies("store").collar_percent) else AirTube13.CENTRAL, "why": ""}


## The cells sit in the portal's collar: gone, or useless, with it (the tube tells its own bookings that).
static func _shut(w: SimWorld, F: Dictionary, lane: String) -> bool:
	return lane != AirTube13.CENTRAL and AirTube13.tube_error(w, int(F.bunker), _index(w, F)) != ""


static func launch_error(w: SimWorld, F: Dictionary) -> String:
	if SimWorld.Env12.storm(w):
		return "Grounded by the storm."
	return String(_way(w, F).why)


static func _tick_magazine(w: SimWorld, F: Dictionary) -> void:
	var M: Dictionary = F.mag
	if M.state in ["cool", "load"]:
		M.t = int(M.t) - 1
		if int(M.t) > 0:
			return
		if M.state == "cool":
			M.state = "load"
			M.t = int(C5.furies("magazine").salvo) * int(T(String(M.order.type)).canister)
			return
		M.state = "ready"
		M.order = {}
		_emit(w, "AirSalvoLoaded", F)
	if M.state != "ready" or (F.orders as Array).is_empty():
		return
	F.orders = (F.orders as Array).filter(func(o): return int(o.n) > 0)
	for o in F.orders:
		var n := mini(mini(int(o.n), int(C5.furies("magazine").salvo)), int(F.stock[o.type]))
		n = mini(n, swarm("most") - flying(w, F))
		if n <= 0:
			continue
		var err := launch_error(w, F)
		if err != "":
			F.why = err
			return
		if _book(w, F, o, n):
			return


static func _book(w: SimWorld, F: Dictionary, o: Dictionary, n: int) -> bool:
	var way := _way(w, F)
	var i := _index(w, F)
	var rel := Plan.eject(i, n) if way.lane == AirTube13.CENTRAL else Plan.eject(-1, n)   # its own cells: only the rim is in use
	var got := AirTube13.book(w, int(F.owner), int(F.bunker), "eject", rel, {"who": int(F.id), "floor": i, "lane": String(way.lane)})
	if int(got.id) < 0 or String(got.error) != "":
		F.why = String(got.error)
		if int(got.id) >= 0:
			AirTube13.cancel(w, int(F.bunker), int(got.id))
		return false
	o.n = int(o.n) - n
	F.stock[o.type] = int(F.stock[o.type]) - n
	F.mag.merge({"state": "fire", "t": 0, "order": o.duplicate(true), "left": n, "k": 0, "book": int(got.id), "lane": String(way.lane)}, true)
	_emit(w, "AirSalvoBooked", F, {"drone": o.type, "nose": o.nose, "count": n, "booking": int(got.id), "lane": String(way.lane), "start": int(got.start)})
	return true


## One canister a second while the booking runs; what has not left when the way is lost goes back into the store.
static func _tick_fire(w: SimWorld, F: Dictionary) -> void:
	var M: Dictionary = F.mag
	if M.state != "fire":
		return
	var b := AirTube13.booking(w, int(F.bunker), int(M.book))
	if b.is_empty() or b.state == "wait" and String(b.error) != "" or _shut(w, F, String(M.lane)):
		_put_back(w, F)
		return
	if b.state == "wait" or int(M.left) <= 0:
		return
	if w.tick < int(b.start) + int(M.k) * C5.ticks("drone_gap") + C5.ticks("drone_out"):
		return
	M.k = int(M.k) + 1
	M.left = int(M.left) - 1
	Drones13.launch(w, F, M.order, int(M.k))
	if int(M.left) == 0:
		_cool(F)


static func _cool(F: Dictionary) -> void:
	F.mag.merge({"state": "cool", "t": int(C5.furies("magazine").cool), "left": 0, "book": -1}, true)


static func _put_back(w: SimWorld, F: Dictionary) -> void:
	var M: Dictionary = F.mag
	if M.state != "fire":
		return
	AirTube13.cancel(w, int(F.bunker), int(M.book))
	F.stock[M.order.type] = int(F.stock[M.order.type]) + int(M.left)
	if not bool(M.order.get("auto", false)):
		var o: Dictionary = M.order.duplicate(true)
		o.n = int(M.left)
		F.orders.push_front(o)   # the player's order stands
	if int(M.k) > 0:
		_cool(F)
	else:
		F.mag.merge({"state": "ready", "t": 0, "order": {}, "left": 0, "book": -1}, true)


# ---------------------------------------------------------------- the recovery feed
## Six at a time through the recovery cell (or down the tube), one every half second, into the reload feed.
static func _tick_feed(w: SimWorld, F: Dictionary) -> void:
	var D: Dictionary = F.feed
	if int(D.book) >= 0:
		var b := AirTube13.booking(w, int(F.bunker), int(D.book))
		if b.is_empty() or b.state == "wait" and String(b.error) != "" or _shut(w, F, String(D.lane)):
			AirTube13.cancel(w, int(F.bunker), int(D.book))
			D.merge({"book": -1, "ids": [], "k": 0}, true)   # they wait outside and ask again
		elif b.state != "wait" and int(D.k) < (D.ids as Array).size() and w.tick >= int(b.start) + (int(D.k) + 1) * int(C5.furies("store").feed_gap):
			var id := int(D.ids[int(D.k)])
			D.k = int(D.k) + 1
			if state(w).flights.has(id) and w.entities.has(id):
				Drones13.stow(w, F, id)
			if int(D.k) == (D.ids as Array).size():
				D.merge({"book": -1, "ids": [], "k": 0}, true)
		return
	if (w.tick + int(F.id)) % 5 != 0:
		return
	var waiting: Array = _wing()._ids(state(w).flights).filter(func(id): return state(w).flights[id].leg == "wait" and int(state(w).flights[id].floor) == int(F.id))
	if waiting.is_empty() or _way(w, F).why != "":
		return
	waiting = waiting.slice(0, int(C5.furies("magazine").salvo))
	var way := _way(w, F)
	var i := _index(w, F)
	var span: int = (waiting.size() + 1) * int(C5.furies("store").feed_gap)
	var rel: Array = range(-1, i + 1 if way.lane == AirTube13.CENTRAL else 0).map(func(s): return [s, 0, span, 1])
	var got := AirTube13.book(w, int(F.owner), int(F.bunker), "return", rel, {"who": int(F.id), "floor": i, "lane": AirTube13.CENTRAL if way.lane == AirTube13.CENTRAL else FEED})
	if int(got.id) >= 0:
		D.merge({"book": int(got.id), "lane": AirTube13.CENTRAL if way.lane == AirTube13.CENTRAL else FEED, "ids": waiting, "k": 0}, true)


# ---------------------------------------------------------------- the standing defence
## Harpies against ground troops, Halos against drones and helicopters, as many as the threat asks for; a rest between scans, no idle drones outside.
static func _tick_guard(w: SimWorld, F: Dictionary) -> void:
	var at: Vector2 = w.entities[int(F.bunker)].pos
	var seen := {"harpy": Drones13.scan(w, int(F.owner), at, swarm("ground_range"), "ground").size(), "halo": Drones13.scan(w, int(F.owner), at, swarm("air_range"), "sky").size()}
	if int(seen.harpy) + int(seen.halo) > 0:
		F.near = w.tick
	F.orders = (F.orders as Array).filter(func(o): return not bool(o.get("auto", false)) or int(o.n) > 0 and int(seen[o.type]) > 0)
	for type in ["halo", "harpy"]:
		if not bool(F.auto[type]) or int(seen[type]) == 0:
			continue
		var have := 0
		for R in state(w).flights.values():
			have += 1 if int(R.floor) == int(F.id) and R.type == type and bool(R.auto) and not R.leg in ["home", "wait"] else 0
		if F.mag.state == "fire" and F.mag.order.type == type:
			have += int(F.mag.left)
		var want := mini(int(seen[type]) * swarm("per_air" if type == "halo" else "per_ground"), swarm("most")) - have
		var mine := (F.orders as Array).filter(func(o): return bool(o.get("auto", false)) and o.type == type)
		want = mini(maxi(0, want), int(F.stock[type]))
		if not mine.is_empty():
			mine[0].n = want
		elif want > 0:
			var o := {"id": w._new_id(), "type": type, "nose": String(F.nose[type]), "n": want, "target": at, "target_id": -1, "auto": true}
			if type == "halo":
				F.orders.push_front(o)   # what flies is here first
			else:
				F.orders.append(o)


# ---------------------------------------------------------------- orders
## {type, issuer, building_id, floor_id} and: air_drone_build (drone, count: batches of six), air_drone_keep (drone, keep: how many it holds itself at), air_drone_launch (drone, nose,
## count, target or target_id), air_drone_cancel (order_id, or -1: every waiting salvo), air_drone_home (all that fly; or drone: that type), air_drone_auto (drone harpy | halo, on),
## air_drone_nose (drone, nose: what it carries when it launches by itself). Drones outside are units: move and attack orders work on them as on any unit.
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not _wing().on(w):
		return AirTube13.NOT_ON
	for field in ["building_id", "floor_id", "count", "keep", "target_id", "order_id"]:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return AirTube13.NOT_VALID
	for field in ["drone", "nose"]:
		if cmd.has(field) and typeof(cmd[field]) != TYPE_STRING:
			return AirTube13.NOT_VALID
	var err: String = SimWorld.Network13.common_error(w, cmd)
	if err != "":
		return err
	var F := floor_of(w, int(cmd.get("floor_id", -1)))
	if F.is_empty() or int(F.bunker) != int(cmd.building_id):
		return "Select a finished Furies floor."
	if int(F.owner) != int(cmd.issuer):
		return "This floor was built by another side: it does not work for you."
	var type := String(cmd.get("drone", ""))
	if not TYPES.has(type) and not (type == "" and String(cmd.type) in ["air_drone_cancel", "air_drone_home"]):
		return "Choose Strix, Harpy or Halo."
	match String(cmd.type):
		"air_drone_build":
			return build_error(w, F, type, int(cmd.get("count", 1)))
		"air_drone_keep":
			return "" if int(cmd.get("keep", -1)) >= 0 and int(cmd.keep) <= int(C5.furies("store").places) else "Its store holds %d drones." % int(C5.furies("store").places)
		"air_drone_launch":
			return salvo_error(w, F, type, cmd)
		"air_drone_cancel":
			return "" if (F.orders as Array).any(func(o): return int(cmd.get("order_id", -1)) in [-1, int(o.id)]) else "No salvo is waiting."
		"air_drone_home":
			return "" if state(w).flights.values().any(func(R): return int(R.floor) == int(F.id) and (type == "" or R.type == type) and not R.leg in ["home", "wait"]) else "None of them is outside."
		"air_drone_auto":
			if not F.auto.has(type):
				return "A Strix only launches on your order."
			return AirTube13.NOT_VALID if typeof(cmd.get("on")) != TYPE_BOOL else "This order already stands." if bool(cmd.on) == bool(F.auto[type]) else ""
		"air_drone_nose":
			return AirTube13.NOT_VALID if not (T(type).noses as Array).has(cmd.get("nose", "")) else "This order already stands." if F.nose[type] == cmd.nose else ""
	return AirTube13.NOT_VALID


static func build_error(w: SimWorld, F: Dictionary, type: String, batches: int) -> String:
	if batches < 1:
		return AirTube13.NOT_VALID
	var off: String = _wing().floor_off(w, F)
	if off != "":
		return off
	var L := C5.furies("lines")
	if (F.queue as Array).size() + batches > int(L.queue):
		return "At most %d batches can wait for the lines." % int(L.queue)
	if count(w, F) + _coming(F) + batches * int(L.batch) > int(C5.furies("store").places):
		return "The canister store is full."
	return Stock13.can_spend_at(w, w.entities[int(F.bunker)], _cost(type, batches))


static func _cost(type: String, batches: int) -> Dictionary:
	var out := {}
	for k in T(type).cost:
		out[k] = int(T(type).cost[k]) * batches * int(C5.furies("lines").batch)
	return out


static func _order(w: SimWorld, F: Dictionary, type: String, batches: int) -> void:
	if Stock13.spend_at(w, w.entities[int(F.bunker)], _cost(type, batches), "air_build"):
		for i in batches:
			F.queue.append(type)


static func salvo_error(w: SimWorld, F: Dictionary, type: String, cmd: Dictionary) -> String:
	if not (T(type).noses as Array).has(cmd.get("nose", F.nose[type])) or int(cmd.get("count", 6)) < 1:
		return AirTube13.NOT_VALID
	var off: String = _wing().floor_off(w, F)
	if off != "":
		return off
	if (F.orders as Array).size() >= 8:
		return "Eight salvos are waiting already."
	if int(F.stock[type]) < 1:
		return "No %s is ready in the store." % NAMES[type]
	if cmd.has("target_id"):
		return Drones13.target_error(w, int(F.owner), type, w.entities.get(int(cmd.target_id), {}))
	return Attack13.point_error(w, {"target": cmd.get("target")})


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var F := floor_of(w, int(cmd.floor_id))
	var type := String(cmd.get("drone", ""))
	match String(cmd.type):
		"air_drone_build":
			_order(w, F, type, int(cmd.get("count", 1)))
		"air_drone_keep":
			F.keep[type] = int(cmd.keep)
		"air_drone_launch":
			var id := int(cmd.get("target_id", -1))
			F.orders.append({"id": w._new_id(), "type": type, "nose": String(cmd.get("nose", F.nose[type])), "n": mini(int(cmd.get("count", 6)), int(F.stock[type])), "target": Vector2(w.entities[id].pos) if id >= 0 else Vector2(cmd.target),
				"target_id": id, "auto": false})
		"air_drone_cancel":
			F.orders = (F.orders as Array).filter(func(o): return not int(cmd.get("order_id", -1)) in [-1, int(o.id)])
		"air_drone_home":
			for R in state(w).flights.values():
				if int(R.floor) == int(F.id) and (type == "" or R.type == type) and R.leg != "wait":
					Drones13.go_home(R)
		"air_drone_auto":
			F.auto[type] = bool(cmd.on)
		"air_drone_nose":
			F.nose[type] = String(cmd.nose)


# ---------------------------------------------------------------- read side (pure)
## Tests and the practice builder.
static func stock_now(w: SimWorld, floor_id: int, type: String, n: int) -> void:
	_sync(w)
	var F := floor_of(w, floor_id)
	F.stock[type] = int(F.stock[type]) + n
	F.made = int(F.made) + n


static func page(w: SimWorld, building: int, floor_id: int, fid: int) -> Dictionary:
	var F := floor_of(w, floor_id)
	if F.is_empty() or int(F.bunker) != building or int(F.owner) != fid or not w.entities.has(building):
		return {}
	var out := each(0)
	for R in state(w).flights.values():
		if int(R.floor) == floor_id:
			out[R.type] = int(out[R.type]) + 1
	var costs := {}
	var errors := {}
	for type in TYPES:
		costs[type] = _cost(type, 1)
		errors[type] = build_error(w, F, type, 1)
	return {"stock": F.stock.duplicate(), "worn": F.worn.duplicate(), "out": out, "places": int(C5.furies("store").places), "held": count(w, F), "lines": F.lines.duplicate(true), "queue": F.queue.duplicate(), "keep": F.keep.duplicate(),
		"nose": F.nose.duplicate(), "auto": F.auto.duplicate(), "orders": F.orders.duplicate(true), "magazine": F.mag.duplicate(true), "feed": (F.feed.ids as Array).size(), "most": swarm("most"), "costs": costs, "build_errors": errors,
		"batch": int(C5.furies("lines").batch), "off": String(F.off), "why": String(F.why) if String(F.why) != "" else launch_error(w, F)}


static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	for id in _wing()._ids(state(w).floors):
		var F := floor_of(w, id)
		var n := int(F.mag.left) if F.mag.state == "fire" else 0
		for type in TYPES:
			n += int(F.stock[type]) + int(F.worn[type])
			if int(F.stock[type]) < 0 or int(F.worn[type]) < 0:
				errors.append("Furies floor %d: less than no %s" % [id, type])
		n += flying(w, F)
		if n + int(F.used) + int(F.lost) != int(F.made):
			errors.append("Furies floor %d: %d drones made, %d here, %d used, %d lost" % [id, F.made, n, F.used, F.lost])
	for id in _wing()._ids(state(w).flights):
		if not w.entities.has(id):
			errors.append("drone %d flies nowhere" % id)
	return errors
