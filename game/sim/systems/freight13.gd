extends RefCounted
## G13 slice 2 LOG-01e freight: standing orders (network13_keep), shipments (network13_ship), suggested plans (D3, D7, D15).
## Flow71 pattern: an order is a stored toggle ("keep X of a good at bunker B, from S") the planner acts on every
## ORDER_TICKS; nothing moves per click. A shipment is a carrier job: Trips13 drives the carrier and calls on_trip_event,
## this file moves the goods (take-then-put through Stock13, so invariant L holds in every tick).
## Surface intake for orders with source "surface" runs in Stock13.intake (Network13.tick); this file only says why it
## stalls. Every stall is a plain plan line on the order (D15): nothing moves silently (Specs/05:18).
## Trips13 is reached through SimWorld.Network13.Trips13 (no preload: network13 preloads this file).

const Stock13 = preload("res://sim/systems/stock13.gd")

const KEY := "network13"
const CARRIER := "a_g13_carrier"
const SURFACE := "surface"
const INVALID := "This order is not valid."
const ORDER_TICKS := 100        # planner pass per order, staggered by order id (D15; PROPOSED, PROVISIONAL)
const ETA_TICKS_PER_CELL := 8   # rough carrier time per link cell for "next one free in about %d s" (PROVISIONAL)
const PALLETS_MAX := 18         # network13_ship pallets 1..18 (D7; the carrier's 3 x 6 deck)
const BEFORE_DELIVERY := ["assigned", "to_source", "loading", "moving", "held"]

## Test-only stand-in for Trips13 until WP8a lands (null in every match).
static var fake_trips: Object = null


static func _carrier_busy(w: SimWorld, unit_id: int) -> bool:
	return fake_trips.carrier_busy(w, unit_id) if fake_trips != null else SimWorld.Network13.Trips13.carrier_busy(w, unit_id)


static func _home_of(w: SimWorld, unit: Dictionary, here: int) -> int:
	return fake_trips.home_of(w, unit, here) if fake_trips != null else SimWorld.Network13.Trips13.home_of(w, unit, here)


static func _carrier_unit(w: SimWorld, trip: Dictionary) -> Dictionary:
	return fake_trips.carrier_unit(w, trip) if fake_trips != null else SimWorld.Network13.Trips13.carrier_unit(w, trip)


static func _start_carrier(w: SimWorld, ship: Dictionary) -> String:
	return fake_trips.start_carrier(w, ship) if fake_trips != null else SimWorld.Network13.Trips13.start_carrier(w, ship)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _net(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _name(w: SimWorld, entrance_id: int) -> String:
	return String(_net(w).bunkers.get(entrance_id, {}).get("name", "Bunker"))


static func _words(key: String) -> String:
	return SimWorld.Network13.Content13.C6.MATERIAL_WORDS.get(key, key.replace("_", " "))   # slice 6: "unclassified material"


static func _whole(v) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_finite(v) and float(int(v)) == v)


## carrier13 data of the carrier (units13.json): pallets, pallet, load_ticks_pallet, load_ticks_staged.
static func carrier_data() -> Dictionary:
	return Content.unit(CARRIER).get("carrier13", {})


static func pallet_size() -> int:
	return maxi(1, int(carrier_data().get("pallet", 25)))


static func load_max() -> int:
	return int(carrier_data().get("pallets", PALLETS_MAX)) * pallet_size()


## Ticks to load or unload n goods at this bunker (D9): Stock13's rule, staged with a full Storage, else picking a pallet at a time.
static func load_ticks(w: SimWorld, entrance: Dictionary, n: int) -> int:
	return Stock13.load_ticks(w, entrance, n)


# ---------------------------------------------------------------- orders and shipments, read side
static func _entrance(w: SimWorld, id: int, fid: int) -> Dictionary:
	var e: Dictionary = w.entities.get(id, {})
	if e.is_empty() or int(e.owner) != fid or not _net(w).bunkers.has(id):
		return {}
	return e


## The keep level of `key` at bunker id (its order's amount), 0 without an order.
static func keep_level(w: SimWorld, bunker_id: int, key: String) -> int:
	var order := order_at(w, bunker_id, key)
	return int(order.get("amount", 0))


static func order_at(w: SimWorld, bunker_id: int, key: String) -> Dictionary:
	var orders: Dictionary = _net(w).get("orders", {})
	for oid in _sorted(orders):
		if int(orders[oid].bunker) == bunker_id and String(orders[oid].key) == key:
			return orders[oid]
	return {}


## Goods of `key` on their way to bunker id: what the jobs asked for until they unload there.
static func inbound(w: SimWorld, bunker_id: int, key: String) -> int:
	var ships: Dictionary = _net(w).get("shipments", {})
	var n := 0
	for sid in _sorted(ships):
		var ship: Dictionary = ships[sid]
		var by_car := ship.has("train") and String(ship.state) in ["loading", "unloading"] and SimWorld.Network13.Maglev13.Squads13.by_car(w, ship)   # slice 9
		if int(ship.to) != bunker_id or bool(ship.get("delivered", false)) or not (BEFORE_DELIVERY.has(String(ship.state)) or by_car):
			continue
		var goods: Dictionary = ship.get("goods", {})
		if by_car and String(ship.state) == "loading":
			goods = {}   # its cars are filled one after another: all that was asked for is on its way
		n += int(goods.get(key, 0)) if not goods.is_empty() else int(ship.get("want", {}).get(key, 0))
	return n


static func _in_job(w: SimWorld, unit_id: int) -> bool:
	var ships: Dictionary = _net(w).get("shipments", {})
	for sid in _sorted(ships):
		if int(ships[sid].carrier) == unit_id:
			return true
	return false


## Every carrier of side fid parked in one of its bunkers: [{unit, at}] by bunker id, then floor order.
static func _parked(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	var bunkers: Dictionary = _net(w).bunkers
	for id in _sorted(bunkers):
		var e := _entrance(w, int(id), fid)
		if e.is_empty():
			continue
		for floor in e.get("understrike_floors", []):
			for unit in floor.get("vehicles", []):
				if String(unit.get("def", "")) == CARRIER and int(unit.owner) == fid:
					out.append({"unit": unit, "at": int(id)})
	return out


static func _free(w: SimWorld, unit: Dictionary) -> bool:
	var cargo = unit.get("cargo", {})
	if cargo is Dictionary and (not (cargo.get("goods", {}) as Dictionary).is_empty() or not (cargo.get("vehicle", {}) as Dictionary).is_empty()):
		return false
	return not unit.has("rail13_board") and not _in_job(w, int(unit.id)) and not _carrier_busy(w, int(unit.id))


## Sum of link lengths of the current route from -> to; 0 in the same bunker, -1 without a route.
static func route_cost(w: SimWorld, from: int, to: int) -> int:
	if from == to:
		return 0
	var route: Array = SimWorld.Network13.Trips13.find_route(w, from, to)
	if route.is_empty():
		return -1
	var cost := 0
	for lid in route:
		cost += int(_net(w).links[int(lid)].length)
	return cost


## The carrier a job from `source` takes: free (parked, not on a trip, no cargo, no job), home = source first, then the
## nearest by route, ties by unit id. {unit, at} or {}. B-335 (orch round26c): never one on Hold; `held` true: the one it would take if it were not on Hold.
static func pick_carrier(w: SimWorld, fid: int, source: int, held := false) -> Dictionary:
	var best := {}
	var best_key: Array = []
	for c in _parked(w, fid):
		if not _free(w, c.unit) or SimWorld.Network13.Trips13.on_hold(c.unit) != held:
			continue
		var cost := route_cost(w, int(c.at), source)
		if cost < 0:
			continue
		var home := _home_of(w, c.unit, int(c.at))
		var k := [0 if home == source else 1, cost, int(c.unit.id)]
		if best.is_empty() or _less(k, best_key):
			best = c
			best_key = k
	return best


## B-335: "the <name> is on Hold. Take it off Hold." while the only free carriers for a job from `source` stand on Hold, else "".
static func _held_note(w: SimWorld, fid: int, source: int) -> String:
	var c := pick_carrier(w, fid, source, true)
	return "" if c.is_empty() else "the %s is on Hold. Take it off Hold." % String(Content.unit(String(c.unit.def)).get("name", c.unit.def))


## Why no carrier comes: none is built, none finds a way here, or all are at work (it always said "build one").
static func _none_note(w: SimWorld, fid: int) -> String:
	var all := _parked(w, fid)
	if all.any(func(c): return _free(w, c.unit)):
		return "no open link leads here from where your free carriers stand."
	var trips: Dictionary = _net(w).get("trips", {})
	if not all.is_empty() or trips.values().any(func(t): return int(t.owner) == fid and String(t.get("unit", {}).get("def", "")) == CARRIER):
		return "they are all at work. Wait for one to come back, or build another."
	return "build one in the workshop."


static func _less(a: Array, b: Array) -> bool:
	for i in a.size():
		if int(a[i]) != int(b[i]):
			return int(a[i]) < int(b[i])
	return false


## True when any link, in any state, joins the two bunkers through others (a cut link is a plan, not a refusal).
static func ever_joined(w: SimWorld, from: int, to: int) -> bool:
	var net := _net(w)
	var seen := {from: true}
	var todo: Array = [from]
	while not todo.is_empty():
		var here: int = todo.pop_front()
		if here == to:
			return true
		for lid in _sorted(net.links):
			var link: Dictionary = net.links[lid]
			var ba := int(net.portals.get(int(link.a), {}).get("bunker", -1))
			var bb := int(net.portals.get(int(link.b), {}).get("bunker", -1))
			for pair in [[ba, bb], [bb, ba]]:
				if pair[0] == here and pair[1] >= 0 and not seen.has(pair[1]):
					seen[pair[1]] = true
					todo.append(pair[1])
	return false


## "Bunker 1 - Bunker 2" of the link to reopen between from and to: the lowest-id link that is not open joining them,
## else the lowest-id one that is not open touching either.
static func _broken_link(w: SimWorld, from: int, to: int) -> String:
	var net := _net(w)
	var lid := broken_link_id(w, from, to)
	if lid < 0:
		return "%s - %s" % [_name(w, from), _name(w, to)]
	var link: Dictionary = net.links[lid]
	return "%s - %s" % [_name(w, int(net.portals.get(int(link.a), {}).get("bunker", -1))), _name(w, int(net.portals.get(int(link.b), {}).get("bunker", -1)))]


## The id of the link _broken_link names, or -1 when no link is closed (B-225: the HUD asks the same question).
static func broken_link_id(w: SimWorld, from: int, to: int) -> int:
	var net := _net(w)
	var touching := -1
	for lid in _sorted(net.links):
		var link: Dictionary = net.links[lid]
		if String(link.get("state", "")) == "open":
			continue
		var ba := int(net.portals.get(int(link.a), {}).get("bunker", -1))
		var bb := int(net.portals.get(int(link.b), {}).get("bunker", -1))
		if (ba == from and bb == to) or (ba == to and bb == from):
			return int(lid)
		if touching < 0 and ([from, to].has(ba) or [from, to].has(bb)):
			touching = int(lid)
	return touching


## B-225: the order's plan is "No open link" and its own side's crews are clearing the link it names.
static func _clearing_needed(w: SimWorld, order: Dictionary, text: String) -> bool:
	if not text.begins_with("No open link") or typeof(order.source) == TYPE_STRING:
		return false
	var lid := broken_link_id(w, int(order.source), int(order.bunker))
	var link: Dictionary = _net(w).links.get(lid, {})
	return link.has("clear") and (not link.has("owner") or int(link.owner) == int(order.owner))


# ---------------------------------------------------------------- commands (D7)
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var mag: bool = SimWorld.Network13.Maglev13.on(w)   # slice 9: `by`, "maglev" or none
	if mag and (not SimWorld.Network13.Maglev13.Squads13.by_ok(cmd) or cmd.has("to_bunker") and not _whole(cmd.to_bunker)):
		return INVALID
	if String(cmd.get("type", "")) == "network13_keep":
		var why := _keep_error(w, cmd, entrance)
		return SimWorld.Network13.Maglev13.Squads13.keep_error(w, cmd, entrance) if why == "" and mag else why
	var err := _ship_error(w, cmd, entrance)
	return SimWorld.Network13.Maglev13.Squads13.ship_error(w, cmd, entrance, err) if mag else err


static func _keep_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var source = cmd.get("source", null)
	if typeof(cmd.get("key")) != TYPE_STRING or not _whole(cmd.get("amount")) or int(cmd.amount) < 0:
		return INVALID
	var removing := int(cmd.amount) == 0 and source == null
	if not removing and not ((typeof(source) == TYPE_STRING and String(source) == SURFACE) or _whole(source)):
		return INVALID
	var fid := int(entrance.owner)
	var key := String(cmd.key)
	if not Stock13.keys_of(w, fid).has(key):
		return "Choose a stored good."
	var amount := int(cmd.amount)
	if amount == 0:
		return ""
	var cap := Stock13.capacity(w, entrance, key)
	if cap <= 0:
		return "This bunker has no Storage: build one to hold goods."
	if amount > cap:
		return "Keep at most %d %s here: that is this bunker's Storage." % [cap, _words(key)]
	if typeof(source) == TYPE_STRING:
		return ""
	var src := int(source)
	if src == int(entrance.id) or _entrance(w, src, fid).is_empty():
		return "Choose another bunker of yours as the source."
	if not ever_joined(w, src, int(entrance.id)):
		return "There is no open link to %s." % _name(w, src)
	return ""


static func _ship_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if typeof(cmd.get("key")) != TYPE_STRING or not cmd.has("to_bunker") or not _whole(cmd.get("pallets")) \
			or int(cmd.pallets) < 1 or int(cmd.pallets) > PALLETS_MAX:
		return INVALID
	var fid := int(entrance.owner)
	var key := String(cmd.key)
	if not Stock13.keys_of(w, fid).has(key):
		return "Choose a stored good."
	var to := int(cmd.to_bunker)
	if to == int(entrance.id) or _entrance(w, to, fid).is_empty():
		return "Choose another bunker of yours as the destination."
	var here := Stock13.stock_of(w, entrance, key)
	if here <= 0:
		return "Only %d %s is stored here." % [here, _words(key)]
	var dest: Dictionary = w.entities[to]
	if _room(w, dest, key) <= 0:
		return "%s has no room for %s." % [_name(w, to), _words(key)]
	if pick_carrier(w, fid, int(entrance.id)).is_empty() and SimWorld.Network13.Rail13.Trains13.offer_goods(w, fid, int(entrance.id), to, here).is_empty():   # slice 4: or a train
		var held := _held_note(w, fid, int(entrance.id))
		if held != "":
			return "No free carrier in %s: %s" % [_name(w, int(entrance.id)), held]
		return "No free carrier in %s: %s" % [_name(w, int(entrance.id)), _none_note(w, fid)]
	if route_cost(w, int(entrance.id), to) < 0:
		return "There is no open link to %s." % _name(w, to)
	return ""


## Free Storage for `key` at a bunker, counting goods already on their way.
static func _room(w: SimWorld, entrance: Dictionary, key: String) -> int:
	return Stock13.capacity(w, entrance, key) - Stock13.stock_of(w, entrance, key) - inbound(w, int(entrance.id), key)


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if String(cmd.get("type", "")) == "network13_keep":
		_apply_keep(w, cmd, entrance)
	else:
		_apply_ship(w, cmd, entrance)


## One order per bunker and good: Keep sets it, Keep 0 removes it. Jobs already on the way finish (no order behind them).
static func _apply_keep(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	var net := _net(w)
	var fid := int(entrance.owner)
	var key := String(cmd.key)
	var amount := int(cmd.amount)
	var source = SURFACE if typeof(cmd.get("source")) == TYPE_STRING else (int(cmd.source) if cmd.get("source") != null else -1)
	var old := order_at(w, int(entrance.id), key)
	var oid := int(old.get("id", -1))
	if amount == 0:
		if old.is_empty():
			return
		net.orders.erase(oid)
		if (net.orders as Dictionary).is_empty():
			net.erase("orders")
		var ships: Dictionary = net.get("shipments", {})
		for sid in _sorted(ships):
			if int(ships[sid].order) == oid:
				ships[sid].order = -1
	else:
		if oid < 0:
			oid = w._new_id()
		var order := {"id": oid, "owner": fid, "bunker": int(entrance.id), "key": key, "amount": amount, "source": source,
			"plan": String(old.get("plan", ""))}
		if old.has("plan_clear"):
			order.plan_clear = true
		if String(cmd.get("by", "")) == "maglev" and SimWorld.Network13.Maglev13.on(w):
			order.by = "maglev"   # slice 9
		if not net.has("orders"):
			net.orders = {}
		net.orders[oid] = order
	w.emit("Network13OrderSet", {"owner": fid, "owners": [fid], "order_id": oid, "building_id": int(entrance.id), "key": key,
		"amount": amount, "source": source})


static func _apply_ship(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	var key := String(cmd.key)
	var dest: Dictionary = w.entities[int(cmd.to_bunker)]
	var n := mini(mini(int(cmd.pallets) * pallet_size(), load_max()), mini(Stock13.stock_of(w, entrance, key), _room(w, dest, key)))
	if SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Maglev13.Squads13.ship(w, cmd, entrance, n):
		return   # slice 9: a maglev train took it
	if SimWorld.Network13.Rail13.Trains13.ship_goods(w, int(entrance.owner), -1, int(entrance.id), int(dest.id), key, n):
		return   # slice 4: a train took it
	var carrier := pick_carrier(w, int(entrance.owner), int(entrance.id))
	if n <= 0 or carrier.is_empty():
		return
	var err := _start(w, int(entrance.owner), -1, int(entrance.id), int(dest.id), int(carrier.unit.id), key, n)
	if err != "":
		w.emit("Network13ShipmentFailed", {"owners": [int(entrance.owner)], "ship_id": -1, "reason": err, "goods_lost": {}})


## Builds the whole job, asks Trips13 to start the carrier and stores the job only when it starts. "" or the refusal.
static func _start(w: SimWorld, fid: int, oid: int, from: int, to: int, carrier_id: int, key: String, n: int) -> String:
	var net := _net(w)
	var sid := w._new_id()
	var ship := {"id": sid, "owner": fid, "order": oid, "from": from, "to": to, "carrier": carrier_id, "trip": -1,
		"state": "assigned", "goods": {}, "want": {key: n}, "ticks": 0, "reason": ""}
	var err := _start_carrier(w, ship)
	if err != "":
		return err
	if not net.has("shipments"):
		net.shipments = {}
	net.shipments[sid] = ship
	w.emit("Network13ShipmentStarted", {"owners": [fid], "ship_id": sid, "from": from, "to": to, "goods": {key: n}})
	return ""


# ---------------------------------------------------------------- planner (D15)
## Network13.tick, after the slice 1 steps (only when the network is on). Each order is planned on its own tick of
## every ORDER_TICKS (staggered by id), in id order.
static func tick(w: SimWorld) -> void:
	var net := _net(w)
	if not net.has("orders"):
		return
	var orders: Dictionary = net.orders
	for oid in (SimWorld.Network13.Maglev13.Squads13.order_ids(w, _sorted(orders)) if SimWorld.Network13.Maglev13.on(w) else _sorted(orders)):   # slice 9: life goods first
		if (w.tick + int(oid)) % ORDER_TICKS == 0 and orders.has(oid):
			_plan(w, orders[oid])


static func _plan(w: SimWorld, order: Dictionary) -> void:
	var dest := _entrance(w, int(order.bunker), int(order.owner))
	if dest.is_empty():
		return   # lost or destroyed: the order waits (a retaken bunker plans again)
	var text := _plan_text(w, order, dest)
	var clearing := _clearing_needed(w, order, text)
	if text != String(order.get("plan", "")) or clearing != bool(order.get("plan_clear", false)):
		order.plan = text
		if clearing:
			order.plan_clear = true   # B-225: the same words are said again when crews start or stop clearing the link it names
		else:
			order.erase("plan_clear")
		w.emit("Network13OrderPlan", {"owner": int(order.owner), "owners": [int(order.owner)], "order_id": int(order.id),
			"building_id": int(order.bunker), "text": text})


## "" while the order is met or goods are on the way; else the one suggested plan (D15). Starts a job when it can.
static func _plan_text(w: SimWorld, order: Dictionary, dest: Dictionary) -> String:
	var key := String(order.key)
	var to := int(order.bunker)
	var deficit := int(order.amount) - Stock13.stock_of(w, dest, key) - inbound(w, to, key)
	if deficit <= 0:
		return ""
	if _room(w, dest, key) <= 0:
		return "%s's Storage is full." % _name(w, to)
	if typeof(order.source) == TYPE_STRING:
		if not Stock13.entrance_open(w, dest):
			return "%s's entrance is shut: goods cannot come down." % _name(w, to)
		if Stock13.surface_pool(w, int(order.owner), key) <= 0:
			return "The surface has no %s left." % _words(key)
		return ""   # Stock13.intake brings it down
	var from := int(order.source)
	var src := _entrance(w, from, int(order.owner))
	if src.is_empty() or route_cost(w, from, to) < 0:
		return "No open link from %s to %s: reopen %s." % [_name(w, from), _name(w, to), _broken_link(w, from, to)]
	var spare := Stock13.stock_of(w, src, key) - keep_level(w, from, key)
	if spare <= 0:
		return "%s has only %d %s above its own keep level." % [_name(w, from), maxi(0, spare), _words(key)]
	if SimWorld.Network13.Maglev13.on(w):   # slice 9
		var mag: String = SimWorld.Network13.Maglev13.Squads13.plan(w, order, mini(mini(deficit, spare), _room(w, dest, key)))
		if mag != SimWorld.Network13.Maglev13.Squads13.GO_ON:
			return mag
	if SimWorld.Network13.Rail13.Trains13.ship_goods(w, int(order.owner), int(order.id), from, to, key, mini(mini(deficit, spare), _room(w, dest, key))):
		return ""   # slice 4: a train took it
	var carrier := pick_carrier(w, int(order.owner), from)
	if carrier.is_empty():
		var held := _held_note(w, int(order.owner), from)
		if held != "":
			return "Waiting: %s" % held
		if _parked(w, int(order.owner)).is_empty() and not _any_job(w, int(order.owner)):
			return "No carrier in %s: build one in its workshop." % _name(w, from)
		return "All carriers are busy: next one free in about %d s." % _eta_seconds(w, int(order.owner))
	var n := mini(mini(deficit, spare), mini(_room(w, dest, key), load_max()))
	return _start(w, int(order.owner), int(order.id), from, to, int(carrier.unit.id), key, n)


static func _any_job(w: SimWorld, fid: int) -> bool:
	var ships: Dictionary = _net(w).get("shipments", {})
	for sid in _sorted(ships):
		if int(ships[sid].owner) == fid:
			return true
	return false


## Rough seconds until the first of side fid's busy carriers is free: legs left x route length, plus loading (PROVISIONAL).
static func _eta_seconds(w: SimWorld, fid: int) -> int:
	var ships: Dictionary = _net(w).get("shipments", {})
	var best := -1
	for sid in _sorted(ships):
		var ship: Dictionary = ships[sid]
		if int(ship.owner) != fid:
			continue
		var legs := 3 if ["assigned", "to_source"].has(String(ship.state)) else (1 if bool(ship.get("delivered", false)) else 2)
		var cells := maxi(1, route_cost(w, int(ship.from), int(ship.to)))
		var t := legs * cells * ETA_TICKS_PER_CELL + maxi(0, int(ship.get("ticks", 0)))
		if best < 0 or t < best:
			best = t
	return maxi(1, ceili(float(maxi(best, 0)) / float(SimWorld.TICK_RATE)))


# ---------------------------------------------------------------- trip events (WP8a calls these)
## Trips13 tells the job of a carrier trip what happened: "arrived_source", "loaded", "arrived_dest", "unloaded",
## "home", "held", "failed". Goods move here, take-then-put in one call.
static func on_trip_event(w: SimWorld, trip: Dictionary, what: String) -> void:
	var ships: Dictionary = _net(w).get("shipments", {})
	var ship: Dictionary = ships.get(int(trip.get("job", -1)), {})
	if ship.is_empty():
		return
	var owners := [int(ship.owner)]
	match what:
		"arrived_source":
			_load(w, ship, trip)
		"loaded":
			ship.state = "moving"
			ship.reason = ""
			w.emit("Network13ShipmentLoaded", {"owners": owners, "ship_id": int(ship.id), "building_id": int(ship.from)})
		"arrived_dest":
			_unload(w, ship, trip)
		"unloaded":
			ship.state = "returning"
			ship.reason = ""
		"held":
			var reason := String(trip.get("reason", ""))
			if String(ship.state) != "held" or String(ship.reason) != reason:
				ship.state = "held"
				ship.reason = reason
				w.emit("Network13ShipmentHeld", {"owners": owners, "ship_id": int(ship.id), "reason": reason})
		"failed":
			ship.goods = {}   # Trips13 already put the goods back or took them off the ledger (trip.lost)
			w.emit("Network13ShipmentFailed", {"owners": owners, "ship_id": int(ship.id), "reason": String(trip.get("reason", "")),
				"goods_lost": (trip.get("lost", {}) as Dictionary).duplicate()})
			_close(w, ship)
		"home":
			_close(w, ship)


## At the source: the asked goods leave its Storage and go on the carrier (never more than it holds).
static func _load(w: SimWorld, ship: Dictionary, trip: Dictionary) -> void:
	ship.state = "loading"
	ship.reason = ""
	var src: Dictionary = w.entities.get(int(ship.from), {})
	var unit := _carrier_unit(w, trip)
	if src.is_empty() or unit.is_empty():
		ship.ticks = 0
		return
	var goods := {}
	for key in _sorted(ship.want):
		var got := Stock13.take(w, src, String(key), int(ship.want[key]))
		if got > 0:
			goods[key] = got
	_set_cargo(unit, goods)
	ship.goods = goods.duplicate()
	ship.ticks = load_ticks(w, src, _total(goods))


## At the destination: the goods leave the carrier and go into its Storage; what does not fit stays on the surface.
static func _unload(w: SimWorld, ship: Dictionary, trip: Dictionary) -> void:
	ship.state = "unloading"
	ship.reason = ""
	var dest: Dictionary = w.entities.get(int(ship.to), {})
	var unit := _carrier_unit(w, trip)
	var goods: Dictionary = ship.goods.duplicate()
	if not unit.is_empty():
		_set_cargo(unit, {})
	ship.goods = {}
	ship.delivered = true
	var put := {}
	for key in _sorted(goods):
		var n := Stock13.put(w, dest, String(key), int(goods[key])) if not dest.is_empty() else 0
		if n > 0:
			put[key] = n
	ship.ticks = load_ticks(w, dest, _total(goods))
	w.emit("Network13ShipmentDelivered", {"owners": [int(ship.owner)], "ship_id": int(ship.id), "building_id": int(ship.to), "goods": put})


static func _set_cargo(unit: Dictionary, goods: Dictionary) -> void:
	var cargo = unit.get("cargo", {})
	if not (cargo is Dictionary):
		cargo = {}
	if goods.is_empty():
		cargo.erase("goods")
	else:
		cargo.goods = goods.duplicate()
	if cargo.is_empty():
		unit.erase("cargo")
	else:
		unit.cargo = cargo


static func _total(goods: Dictionary) -> int:
	var n := 0
	for key in goods:
		n += int(goods[key])
	return n


static func _close(w: SimWorld, ship: Dictionary) -> void:
	var net := _net(w)
	net.shipments.erase(int(ship.id))
	if (net.shipments as Dictionary).is_empty():
		net.erase("shipments")
