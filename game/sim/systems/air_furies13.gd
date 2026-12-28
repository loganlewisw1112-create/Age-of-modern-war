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

const Bank13 = preload("res://sim/systems/air_bank13.gd")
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
	return w.sys_state[KEY] if w.sys_state.has(KEY) else {"floors": {}, "flights": {}, "scan": {}}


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
		else:
			_fit(floors[id])


## The chain magazine, the lines' tools and the strip-down bench (owner's answers 15 and 17); a save from before them gets them empty. chain: of the drones in
## `stock`, how many hang loaded on the chain.
static func _fit(F: Dictionary) -> void:
	if not F.has("chain"):
		F.merge({"chain": each(0), "chain_t": 0, "recipe": each(2), "broken": each(0), "strip": 0, "strips": "", "sky": 0})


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
	var n := int(F.stock[type]) + int(F.worn[type]) + rounds(F).count(type)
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
		F.off = _wing().off_now(w, F)
		_fit(F)
		if int(F.feed.book) >= 0 or (w.tick + int(F.id)) % 5 == 0:
			_tick_feed(w, F)
		if F.mag.state == "fire":
			_tick_fire(w, F)   # canisters on their way up leave whatever becomes of the floor
		var power: bool = _wing().power(w, int(F.bunker))
		if F.off != "" or w.tick % 2 == 1 and not power:
			continue
		_tick_lines(w, F)
		_tick_serve(w, F)
		if F.strips != "" or w.tick % 20 < 2:
			_tick_bench(w, F)
		_tick_chain(w, F)
		if F.mag.state != "fire" and (F.mag.state != "ready" or not (F.orders as Array).is_empty()):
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
				line.t = int(L.ticks) + (0 if line.get("tool", line.type) == line.type else int(L.retool))
				line.tool = line.type   # the cell's fixtures are changed over first
			continue
		line.t = int(line.t) - 1
		if int(line.t) <= 0:
			F.stock[line.type] = int(F.stock[line.type]) + int(L.batch)
			F.made = int(F.made) + int(L.batch)
			_emit(w, "AirDronesBuilt", F, {"drone": line.type, "count": int(L.batch)})
			line.type = ""
	if w.tick % 20 < 2 and (F.queue as Array).is_empty():
		var best := ""
		var least := 1000
		for type in TYPES:   # who is furthest from its number; Halos before all when enemies are in the air
			if int(F.keep[type]) <= 0:
				continue
			var part := (of_type(w, F, type) + (F.lines as Array).filter(func(l): return l.type == type).size() * int(L.batch)) * 1000 / int(F.keep[type])
			if part < 1000 and type == "halo" and int(F.sky) > 0:
				part = -1
			if part < least and build_error(w, F, type, 1) == "":
				best = type
				least = part
		if best != "":
			_order(w, F, best, 1)


## Two damaged drones of a type make one whole one on the strip-down bench; the rest of them is scrap.
static func _tick_bench(w: SimWorld, F: Dictionary) -> void:
	if F.strips != "":
		F.strip = int(F.strip) - 1
		if int(F.strip) <= 0:
			F.worn[F.strips] = int(F.worn[F.strips]) + 1
			_emit(w, "AirDroneRebuilt", F, {"drone": String(F.strips)})
			F.strips = ""
		return
	if w.tick % 20 < 2:
		for type in TYPES:
			if int(F.broken[type]) >= 2:
				F.broken[type] = int(F.broken[type]) - 2
				F.lost = int(F.lost) + 1
				F.strips = type
				F.strip = int(C5.furies("store").strip)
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


## What a waiting order holds: [{type, nose, n, target_id}].
static func _parts(o: Dictionary) -> Array:
	return o.parts if o.has("parts") else [{"type": o.type, "nose": o.nose, "n": o.n, "target_id": o.target_id}]


## The next canisters of an order, [type, nose, target_id] each, taken in turn from its parts, as far as the store has them.
static func _pull(F: Dictionary, o: Dictionary, most: int) -> Array:
	var out: Array = []
	var left: Dictionary = F.stock.duplicate()
	var rest := _parts(o).map(func(p): return int(p.n))
	var more := true
	while more and out.size() < most:
		more = false
		for i in rest.size():
			var p: Dictionary = _parts(o)[i]
			if out.size() < most and int(rest[i]) > 0 and int(left[p.type]) > 0:
				rest[i] = int(rest[i]) - 1
				left[p.type] = int(left[p.type]) - 1
				out.append([String(p.type), String(p.nose), int(p.target_id)])
				more = true
	return out


## The types still in the barrels, one entry for each canister.
static func rounds(F: Dictionary) -> Array:
	var M: Dictionary = F.mag
	if M.state != "fire":
		return []
	if M.has("list"):
		return (M.list as Array).slice(int(M.k)).map(func(x): return x[0])
	var out: Array = []
	out.resize(int(M.left))
	out.fill(String(M.order.get("type", "")))
	return out


static func hung(F: Dictionary) -> int:
	return TYPES.reduce(func(n, t): return n + int(F.chain[t]), 0)


## One canister at a time goes from the store onto the chain: first what the next salvo lacks (a full chain gives another type back for it), then an even mix.
static func _tick_chain(w: SimWorld, F: Dictionary) -> void:
	F.chain_t = int(F.chain_t) - 1
	if int(F.chain_t) > 0:
		return
	F.chain_t = 5
	var type := _next_canister(F)
	if type != "":
		F.chain[type] = int(F.chain[type]) + 1
		F.chain_t = int(T(type).canister)


static func _next_canister(F: Dictionary) -> String:
	var full := hung(F) >= int(C5.furies("magazine").chain)
	for o in F.orders:
		var list := _pull(F, o, int(C5.furies("magazine").salvo))
		if list.is_empty():
			continue
		var need := each(0)
		for x in list:
			need[x[0]] = int(need[x[0]]) + 1
		for type in TYPES:
			if int(F.chain[type]) >= int(need[type]):
				continue
			if full:
				var spare: Array = TYPES.filter(func(t): return int(F.chain[t]) > int(need[t]))
				spare.sort_custom(func(a, b): return int(F.chain[a]) > int(F.chain[b]) if int(F.chain[a]) != int(F.chain[b]) else TYPES.find(a) < TYPES.find(b))
				F.chain[spare[0]] = int(F.chain[spare[0]]) - 1
			return type
		break
	if full:
		return ""
	var best := ""
	for type in TYPES:
		if int(F.stock[type]) > int(F.chain[type]) and (best == "" or int(F.chain[type]) < int(F.chain[best])):
			best = type
	return best


## The pause between two salvos is the gas recharge alone (owner's answer 15): the chain is loaded all the while. ("load": a save from before.)
static func _tick_magazine(w: SimWorld, F: Dictionary) -> void:
	var M: Dictionary = F.mag
	if M.state in ["cool", "load"]:
		M.t = int(M.t) - 1
		if int(M.t) > 0:
			return
		M.state = "ready"
		M.order = {}
		M.erase("list")
		_emit(w, "AirSalvoLoaded", F)
	if M.state != "ready" or (F.orders as Array).is_empty():
		return
	F.orders = (F.orders as Array).filter(func(o): return int(o.n) > 0)
	for o in F.orders:
		var list := _pull(F, o, mini(int(C5.furies("magazine").salvo), swarm("most") - flying(w, F)))
		if list.is_empty():
			continue
		var err := launch_error(w, F)
		if err != "":
			F.why = err
			return
		if TYPES.any(func(t): return int(F.chain[t]) < list.filter(func(x): return x[0] == t).size()):
			return   # still being hung on the chain
		err = Bank13.surge_error(w, int(F.bunker), Bank13.rule("salvo"))
		if err != "":
			F.why = err
			return
		if _book(w, F, o, list):
			return


static func _book(w: SimWorld, F: Dictionary, o: Dictionary, list: Array) -> bool:
	var n := list.size()
	var way := _way(w, F)
	var i := _index(w, F)
	var rel := Plan.eject(i, n) if way.lane == AirTube13.CENTRAL else Plan.eject(-1, n)   # its own cells: only the rim is in use
	var got := AirTube13.book(w, int(F.owner), int(F.bunker), "eject", rel, {"who": int(F.id), "floor": i, "lane": String(way.lane)})
	if int(got.id) < 0 or String(got.error) != "":
		F.why = String(got.error)
		if int(got.id) >= 0:
			AirTube13.cancel(w, int(F.bunker), int(got.id))
		return false
	Bank13.pay(w, int(F.bunker), Bank13.rule("salvo"))
	o.n = int(o.n) - n
	for x in list:
		F.stock[x[0]] = int(F.stock[x[0]]) - 1
		F.chain[x[0]] = int(F.chain[x[0]]) - 1
		for p in o.get("parts", []):
			if p.type == x[0]:
				p.n = int(p.n) - 1
	F.mag.merge({"state": "fire", "t": 0, "order": o.duplicate(true), "left": n, "k": 0, "book": int(got.id), "lane": String(way.lane), "list": list}, true)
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
	var x: Array = M.list[int(M.k) - 1] if M.has("list") else [M.order.type, M.order.nose, M.order.target_id]
	Drones13.launch(w, F, (M.order as Dictionary).merged({"type": x[0], "nose": x[1], "target_id": x[2]}, true), int(M.k))
	if int(M.left) == 0:
		_cool(F)


static func _cool(F: Dictionary) -> void:
	F.mag.merge({"state": "cool", "t": int(C5.furies("magazine").cool), "left": 0, "book": -1}, true)


static func _put_back(w: SimWorld, F: Dictionary) -> void:
	var M: Dictionary = F.mag
	if M.state != "fire":
		return
	AirTube13.cancel(w, int(F.bunker), int(M.book))
	_fit(F)
	var back := rounds(F)
	for type in back:
		F.stock[type] = int(F.stock[type]) + 1
		if hung(F) < int(C5.furies("magazine").chain):
			F.chain[type] = int(F.chain[type]) + 1
	if not bool(M.order.get("auto", false)):
		var o: Dictionary = M.order.duplicate(true)
		o.n = back.size()
		for p in o.get("parts", []):
			p.n = back.count(p.type)
		F.orders.push_front(o)   # the player's order stands
	M.erase("list")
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
	F.sky = int(seen.halo)
	F.orders = (F.orders as Array).filter(func(o): return not bool(o.get("auto", false)) or int(o.n) > 0 and int(seen[o.type]) > 0)
	for type in ["halo", "harpy"]:
		if not bool(F.auto[type]) or int(seen[type]) == 0:
			continue
		var have := 0
		for R in state(w).flights.values():
			have += 1 if int(R.floor) == int(F.id) and R.type == type and bool(R.auto) and not R.leg in ["home", "wait"] else 0
		if F.mag.state == "fire" and bool(F.mag.order.get("auto", false)):
			have += rounds(F).count(type)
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
## air_drone_mix (drone, count: how many of it one mixed salvo holds, six in all), air_drone_launch with drone "mix" (count: how many such salvos),
## air_drone_nose (drone, nose: what it carries when it launches by itself, or in a mixed salvo). Drones outside are units: move and attack orders work on them as on any unit.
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
	if not TYPES.has(type) and not (type == "" and String(cmd.type) in ["air_drone_cancel", "air_drone_home"]) and not (type == "mix" and cmd.type == "air_drone_launch"):
		return "Choose Strix, Harpy or Halo."
	match String(cmd.type):
		"air_drone_build":
			return build_error(w, F, type, int(cmd.get("count", 1)))
		"air_drone_keep":
			return "" if int(cmd.get("keep", -1)) >= 0 and int(cmd.keep) <= int(C5.furies("store").places) else "Its store holds %d drones." % int(C5.furies("store").places)
		"air_drone_launch":
			return mix_error(w, F, cmd) if type == "mix" else salvo_error(w, F, type, cmd)
		"air_drone_mix":
			var n := int(cmd.get("count", -1))
			var now: Dictionary = F.get("recipe", each(2))
			if n < 0 or n - int(now[type]) + TYPES.reduce(func(sum, t): return sum + int(now[t]), 0) > int(C5.furies("magazine").salvo):
				return "A salvo is six canisters: take one of another type out first." if n > 0 else AirTube13.NOT_VALID
			return "This order already stands." if n == int(now[type]) else ""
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


## Who of a mixed salvo cannot attack the target you click flies there and looks for one of its own.
static func mix_error(w: SimWorld, F: Dictionary, cmd: Dictionary) -> String:
	var n := int(cmd.get("count", 1))
	if n < 1 or n > 8:
		return AirTube13.NOT_VALID
	var off: String = _wing().floor_off(w, F)
	if off != "":
		return off
	if (F.orders as Array).size() + n > 8:
		return "At most eight salvos can wait."
	var now: Dictionary = F.get("recipe", each(2))
	var types: Array = TYPES.filter(func(t): return int(now[t]) > 0)
	if types.is_empty():
		return "Choose what a mixed salvo holds first."
	for t in types:
		if int(F.stock[t]) < int(now[t]):
			return "Not enough %s ready in the store for this mix." % NAMES[t]
	if not cmd.has("target_id"):
		return Attack13.point_error(w, {"target": cmd.get("target")})
	var why := ""
	for t in types:
		var err := Drones13.target_error(w, int(F.owner), t, w.entities.get(int(cmd.target_id), {}))
		if err == "":
			return ""
		why = err if why == "" else why
	return why


## Each salvo is an order of its own: each comes out as it was chosen.
static func _mix(w: SimWorld, F: Dictionary, cmd: Dictionary) -> void:
	for i in int(cmd.get("count", 1)):
		_mix_one(w, F, cmd)


static func _mix_one(w: SimWorld, F: Dictionary, cmd: Dictionary) -> void:
	var id := int(cmd.get("target_id", -1))
	var parts: Array = []
	var n := 0
	for t in TYPES:
		var k := mini(int(F.recipe[t]), int(F.stock[t]))
		if k > 0:
			parts.append({"type": t, "nose": String(F.nose[t]), "n": k, "target_id": id if id >= 0 and Drones13.target_error(w, int(F.owner), t, w.entities[id]) == "" else -1})
			n += k
	F.orders.append({"id": w._new_id(), "type": parts[0].type, "nose": parts[0].nose, "n": n, "target": Vector2(w.entities[id].pos) if id >= 0 else Vector2(cmd.target), "target_id": id, "auto": false, "parts": parts})


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var F := floor_of(w, int(cmd.floor_id))
	var type := String(cmd.get("drone", ""))
	_fit(F)
	if type == "mix":
		_mix(w, F, cmd)
		return
	match String(cmd.type):
		"air_drone_mix":
			F.recipe[type] = int(cmd.count)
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
	while _next_canister(F) == type:
		F.chain[type] = int(F.chain[type]) + 1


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
		"chain": F.get("chain", each(0)).duplicate(), "chain_places": int(C5.furies("magazine").chain), "recipe": F.get("recipe", each(2)).duplicate(), "broken": F.get("broken", each(0)).duplicate(), "bench": String(F.get("strips", "")),
		"batch": int(C5.furies("lines").batch), "off": String(F.off), "why": String(F.why) if String(F.why) != "" else launch_error(w, F)}


static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	for id in _wing()._ids(state(w).floors):
		var F := floor_of(w, id)
		var n := (int(F.mag.left) if F.mag.state == "fire" else 0) + (1 if F.get("strips", "") != "" else 0)
		for type in TYPES:
			n += int(F.stock[type]) + int(F.worn[type]) + int(F.get("broken", {}).get(type, 0))
			if int(F.get("chain", {}).get(type, 0)) > int(F.stock[type]) or int(F.get("chain", {}).get(type, 0)) < 0:
				errors.append("Furies floor %d: more %s on the chain than in the store" % [id, type])
			if int(F.stock[type]) < 0 or int(F.worn[type]) < 0:
				errors.append("Furies floor %d: less than no %s" % [id, type])
		n += flying(w, F)
		if n + int(F.used) + int(F.lost) != int(F.made):
			errors.append("Furies floor %d: %d drones made, %d here, %d used, %d lost" % [id, F.made, n, F.used, F.lost])
	for id in _wing()._ids(state(w).flights):
		if not w.entities.has(id):
			errors.append("drone %d flies nowhere" % id)
	return errors
