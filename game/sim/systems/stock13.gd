extends RefCounted
## G13 slice 2 LOG-01c located stock (s2-contracts D4, D5). Located stock is a PART of the side ledger: it says where some
## of it is. The ledger (w.factions[fid].stock, food in Food12) stays the only place can_afford / spend / credit look.
## State, only when the network is on (sys_state.network13.bunkers[<entrance id>]):
##   stock {key: int} (this bunker's goods, owner = the record's owner), held {key: int} + held_by fid (goods frozen in a
##   bunker its owner lost). Absent = empty; written only here (and by Freight13 / D9 through put and take).
## Invariant L (check): per side and key, bunker stock + carrier cargo + held <= ledger. Surface pool = ledger - that sum.
## G12 files reach this file only through SimWorld.Stock13 (world.gd const).

const U = preload("res://sim/systems/understrike11.gd")
const Food12 = preload("res://sim/systems/food12.gd")

const KEY := "network13"
const HUMAN_A := "human_a"
## Every physical ledger key (world.gd LEDGER_KEYS minus credits) plus G12 food. New keys are appended here and nowhere else.
const KEYS := ["salvage", "ore", "fuel", "ammo", "rare_metals", "timber", "food"]
const CIVIL_KEYS := ["water", "medicine"]   # G13 civil13 located goods: life13 keeps their side books
const CAP_SMALL := 400          # per key in a small Storage (PROPOSED, Q6; PROVISIONAL until the balance pass)
const CAP_FULL := 1600          # a full Storage: four times (SRC FULL_FLOORS section 6; base PROPOSED)
const INTAKE_TICKS := 20        # surface intake step (PROPOSED, Q5)
const INTAKE_STEP := 10         # units a step: 10 a second (PROPOSED, Q5)
const LOOT_CAP := 40            # G12 raid loot cap per key (understrike11.gd storage loot block)
const SALVAGE_PER_DEPTH := 12   # G12 excavation recovery with a Storage online (understrike11.gd excavation)
const CAGED := ["rare_metals", "exotics"]   # what the secure cage of a full Storage holds (exotics: slice 6)
const CAGE_HOLD_TICKS := 600    # a full Storage's secure cage holds this long against raiders on the floor (Q12, PROPOSED)
const CARRIER := "a_g13_carrier"   # = Freight13.CARRIER; its carrier13 data holds the load times (Q7)


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## The network record of a bunker, or {} (G13 off, or not a network bunker).
static func _rec(w: SimWorld, entrance: Dictionary) -> Dictionary:
	if not on(w) or entrance.is_empty():
		return {}
	return w.sys_state[KEY].bunkers.get(int(entrance.id), {})


static func _human_a(w: SimWorld, fid: int) -> bool:
	return String(w.factions.get(fid, {}).get("faction_def", "")) == HUMAN_A


## The keys side fid can store: food only while it has G12 food (the Machine never).
static func keys_of(w: SimWorld, fid: int) -> Array:
	var out: Array = KEYS.duplicate()
	if not Food12.has_food(w, fid) or String(w.factions.get(fid, {}).get("faction_def", "")) == "machine":
		out.erase("food")
	if w.sys_state.has("life13") and _human_a(w, fid):
		out.append_array(CIVIL_KEYS)
	if w.sys_state.has("refine13") and _human_a(w, fid):
		out.append_array(SimWorld.Refine13.KEYS)   # slice 6: quartz and exotics, side books in refine13
	return out


static func all_keys(w: SimWorld) -> Array:
	var out: Array = KEYS + CIVIL_KEYS if w.sys_state.has("life13") else KEYS
	return out + SimWorld.Refine13.KEYS if w.sys_state.has("refine13") else out


static func ledger(w: SimWorld, fid: int, key: String) -> int:
	if key == "food":
		return Food12.stock(w, fid)
	if CIVIL_KEYS.has(key):
		return SimWorld.Life13.ledger(w, fid, key)
	if SimWorld.Refine13.KEYS.has(key):
		return SimWorld.Refine13.ledger(w, fid, key)
	if not w.factions.has(fid):
		return 0
	return int(w.factions[fid].stock.get(key, 0))


static func _amt(rec: Dictionary, part: String, key: String) -> int:
	return int(rec.get(part, {}).get(key, 0))


## Adds d to rec[part][key]; a zero key and an empty part are erased (absent = empty, D3).
static func _add(rec: Dictionary, part: String, key: String, d: int) -> void:
	if d == 0:
		return
	if not rec.has(part):
		rec[part] = {}
	var n := int(rec[part].get(key, 0)) + d
	if n == 0:
		rec[part].erase(key)
	else:
		rec[part][key] = n
	if (rec[part] as Dictionary).is_empty():
		rec.erase(part)


static func stock_of(w: SimWorld, entrance: Dictionary, key: String) -> int:
	return _amt(_rec(w, entrance), "stock", key)


# ---------------------------------------------------------------- capacity, pool, put, take (D4, D5)
## Sum over the bunker's floors: a finished small Storage CAP_SMALL, a full one CAP_FULL (not while off); a floor being
## fitted out holds nothing new but keeps what it had. 0 with G13 off or for a key the owner cannot store.
static func capacity(w: SimWorld, entrance: Dictionary, key: String) -> int:
	if _rec(w, entrance).is_empty() or not keys_of(w, int(entrance.owner)).has(key):
		return 0
	var cap := 0
	for floor in entrance.get("understrike_floors", []):
		var room: Dictionary = floor.get("room", {})
		if room.get("type") != "storage" or int(room.get("remaining_ticks", 0)) > 0:
			continue
		if String(room.get("up13", {}).get("phase", "")) == "fit":
			continue
		if String(room.get("full13", "")) == "storage":
			if not floor_off(room):
				cap += CAP_FULL
		else:
			cap += CAP_SMALL
	if w.sys_state.has("maglev13"):                                # slice 9: the pallet racks of the storage module
		cap += SimWorld.Network13.Maglev13.MagModules13.high_bay(w, int(entrance.id))
	return cap + (SimWorld.Life13.tank(entrance, key) if CIVIL_KEYS.has(key) else 0)


## B-232 (A54): a full floor is switched off by off13 or by the G12 `room.enabled = false`. A room that is not a full floor is never "off" here (G12 unchanged).
static func floor_off(room: Dictionary) -> bool:
	return room.has("full13") and (bool(room.get("off13", false)) or not bool(room.get("enabled", true)))


## What side fid's located goods of `key` add up to: bunker stock, held stock and goods on its carriers' jobs
## (shipment.goods mirrors carrier cargo.goods, D6; check() reads the cargo itself).
static func located(w: SimWorld, fid: int, key: String) -> int:
	if not on(w):
		return 0
	var net: Dictionary = w.sys_state[KEY]
	var n := 0
	for id in _sorted(net.bunkers):
		var rec: Dictionary = net.bunkers[id]
		if int(rec.owner) == fid:
			n += _amt(rec, "stock", key)
		if int(rec.get("held_by", -1)) == fid:
			n += _amt(rec, "held", key)
	var ships: Dictionary = net.get("shipments", {})
	for sid in _sorted(ships):
		if int(ships[sid].get("owner", -1)) == fid:
			n += int(ships[sid].get("goods", {}).get(key, 0))
	return n


## The part of the ledger that sits on the surface.
static func surface_pool(w: SimWorld, fid: int, key: String) -> int:
	return ledger(w, fid, key) - located(w, fid, key)


## Moves up to n of `key` from the surface pool into this bunker's Storage; returns what fit (capacity, surface pool).
static func put(w: SimWorld, entrance: Dictionary, key: String, n: int) -> int:
	var rec := _rec(w, entrance)
	if rec.is_empty() or n <= 0 or int(rec.owner) != int(entrance.owner) or not _human_a(w, int(rec.owner)):
		return 0
	var have := _amt(rec, "stock", key)
	var fit := mini(n, mini(capacity(w, entrance, key) - have, surface_pool(w, int(rec.owner), key)))
	if fit <= 0:
		return 0
	_add(rec, "stock", key, fit)
	return fit


## Moves up to n of `key` out of this bunker's Storage into the surface pool; returns what it took.
static func take(w: SimWorld, entrance: Dictionary, key: String, n: int) -> int:
	var rec := _rec(w, entrance)
	if rec.is_empty() or n <= 0:
		return 0
	var got := mini(n, _amt(rec, "stock", key))
	_add(rec, "stock", key, -got)
	return got


## Goods pass the entrance while B1 is in working order and not raided. The lift always moves (power, or the G11.1
## emergency reserve, understrike11.gd RESERVE_DELAY), so it adds no condition.
static func entrance_open(w: SimWorld, entrance: Dictionary) -> bool:
	var floors: Array = entrance.get("understrike_floors", [])
	if floors.is_empty() or not w.entities.has(int(entrance.id)) or SimWorld.Supply13.cut_off(w, int(entrance.id)):
		return false
	return U.sector_operational(floors[0]) and not floors[0].has("raid")


# ---------------------------------------------------------------- bunker-local costs (D5, Q3)
## "" or why this bunker cannot pay: each physical key from its own stock first, the rest from the surface pool only while
## the entrance is open, never from another bunker's stock. Credits and every other case: the G12 can_afford text.
static func can_spend_at(w: SimWorld, entrance: Dictionary, cost: Dictionary) -> String:
	var fid := int(entrance.owner)
	var rec := _rec(w, entrance)
	if rec.is_empty():
		return w.can_afford(fid, cost)
	var open := entrance_open(w, entrance)
	for key in KEYS:
		var need := int(cost.get(key, 0))
		var here := _amt(rec, "stock", key)
		if key == "food" or need <= here:
			continue
		var words := String(key).replace("_", " ")
		if not open:
			return "Not enough %s in %s (%d here; the entrance is shut)." % [words, String(rec.name), here]
		var pool := maxi(0, surface_pool(w, fid, key))
		if need > here + pool and need <= ledger(w, fid, key):
			return "Not enough %s in %s (%d here, %d on the surface)." % [words, String(rec.name), here, pool]
	var why := SimWorld.Refine13.can_pay(w, entrance, cost) if w.sys_state.has("refine13") else ""   # slice 6: quartz and exotics, from this bunker's own stock
	return why if why != "" else w.can_afford(fid, cost)


## Pays a bunker-local cost: the whole cost leaves the ledger once (w.spend), and this bunker's stock is lowered by the
## part it gave. False (nothing changed) when can_spend_at refuses.
static func spend_at(w: SimWorld, entrance: Dictionary, cost: Dictionary, cause: String) -> bool:
	if can_spend_at(w, entrance, cost) != "":
		return false
	var rec := _rec(w, entrance)
	if rec.is_empty():
		return w.spend(int(entrance.owner), cost, cause)
	var local := {}
	for key in KEYS:
		if key != "food":
			local[key] = mini(int(cost.get(key, 0)), _amt(rec, "stock", key))
	if not w.spend(int(entrance.owner), SimWorld.Refine13.without(cost), cause):
		return false
	if w.sys_state.has("refine13"):
		SimWorld.Refine13.pay(w, entrance, cost)   # slice 6: its quartz and exotics are used, not lost
	for key in KEYS:
		if local.has(key) and int(local[key]) > 0:
			_add(rec, "stock", key, -int(local[key]))
	return true


# ---------------------------------------------------------------- reconcile, intake (Network13.tick step 0)
## When a ledger fell below the located sum (a surface spend, food eaten), the shortfall leaves bunker stock: the bunker
## holding most of that key first, ties lowest entrance id ("goods go up the lift", Q4). Cargo on the move is never taken.
## Held stock goes only when no bunker stock is left (the ledger has already lost it). One StockDrawn per bunker per change.
static func reconcile(w: SimWorld) -> void:
	var net: Dictionary = w.sys_state[KEY]
	var by_side := {}   # fid -> [bunker ids with stock or held]
	for id in _sorted(net.bunkers):
		var rec: Dictionary = net.bunkers[id]
		if rec.has("stock"):
			by_side[int(rec.owner)] = by_side.get(int(rec.owner), []) + [id]
		if rec.has("held"):
			by_side[int(rec.held_by)] = by_side.get(int(rec.held_by), []) + [id]
	if by_side.is_empty():
		return
	var sums := _all_located(net)
	for fid in _sorted(by_side):
		for key in KEYS:
			var there := int(sums.get(int(fid), {}).get(key, 0))
			var short := there - ledger(w, int(fid), key) if there > 0 else 0   # nothing located: nothing to draw from
			if short > 0:
				_draw(w, net, int(fid), key, short, by_side[fid])


## located() of every side and good in one pass: {fid: {key: n}} (slice 9 NET-06: reconcile runs twice a tick).
static func _all_located(net: Dictionary) -> Dictionary:
	var sums := {}
	var add := func(fid: int, goods: Dictionary) -> void:
		if goods.is_empty():
			return
		if not sums.has(fid):
			sums[fid] = {}
		var mine: Dictionary = sums[fid]
		for key in goods:
			mine[key] = int(mine.get(key, 0)) + int(goods[key])
	for rec in net.bunkers.values():
		add.call(int(rec.owner), rec.get("stock", {}))
		if rec.has("held"):
			add.call(int(rec.get("held_by", -1)), rec.held)
	for ship in net.get("shipments", {}).values():
		add.call(int(ship.get("owner", -1)), ship.get("goods", {}))
	return sums


static func _draw(w: SimWorld, net: Dictionary, fid: int, key: String, short: int, ids: Array) -> void:
	var drawn := {}   # bunker id -> amount
	for part in ["stock", "held"]:
		while short > 0:
			var best := -1
			var most := 0
			for id in ids:   # ascending: a tie keeps the lowest id
				var rec: Dictionary = net.bunkers[id]
				var owner := int(rec.owner) if part == "stock" else int(rec.get("held_by", -1))
				if owner == fid and _amt(rec, part, key) > most:
					most = _amt(rec, part, key)
					best = int(id)
			if best < 0:
				break
			var n := mini(short, most)
			_add(net.bunkers[best], part, key, -n)
			drawn[best] = int(drawn.get(best, 0)) + n
			short -= n
	for id in _sorted(drawn):
		w.emit("Network13StockDrawn", {"owner": fid, "owners": [fid], "key": key, "amount": int(drawn[id]), "building_id": int(id)})


## Standing orders with source "surface" fill their bunker through its own entrance (Q5; orders are Freight13's, D3).
static func intake(w: SimWorld) -> void:
	var orders: Dictionary = w.sys_state[KEY].get("orders", {})
	for oid in _sorted(orders):
		var order: Dictionary = orders[oid]
		if typeof(order.get("source")) != TYPE_STRING or String(order.source) != "surface":
			continue
		var entrance: Dictionary = w.entities.get(int(order.get("bunker", -1)), {})
		if entrance.is_empty() or int(entrance.owner) != int(order.get("owner", -1)):
			continue
		var key := String(order.get("key", ""))
		intake_step(w, entrance, key, int(order.get("amount", 0)) - stock_of(w, entrance, key))


## One intake step for a bunker (every INTAKE_TICKS, staggered by entrance id, while the entrance is open): up to
## min(INTAKE_STEP, limit) units from the surface pool into the bunker. Returns what moved.
static func intake_step(w: SimWorld, entrance: Dictionary, key: String, limit: int) -> int:
	if limit <= 0 or (w.tick + int(entrance.id)) % INTAKE_TICKS != 0 or not entrance_open(w, entrance):
		return 0
	return put(w, entrance, key, mini(INTAKE_STEP, limit))


# ---------------------------------------------------------------- capture, destruction, loot, digging (D5, D9, Q15, Q16)
## Network13 owner sync, before the record takes the new owner: the old owner's stock is frozen as held; a bunker
## retaken by the side that held it gets its held stock back up to capacity (the rest stays in the surface pool).
static func on_capture(w: SimWorld, entrance: Dictionary, old_owner: int, new_owner: int) -> void:
	var rec := _rec(w, entrance)
	if rec.is_empty():
		return
	if rec.has("stock"):
		if rec.has("held") and int(rec.held_by) != old_owner:
			rec.erase("held")   # cannot happen: a side that captured a bunker never holds stock there
		for key in all_keys(w):
			_add(rec, "held", key, _amt(rec, "stock", key))
		rec.held_by = old_owner
		rec.erase("stock")
	if rec.has("held") and int(rec.held_by) == new_owner:
		var cap := {}
		for key in all_keys(w):
			cap[key] = capacity(w, entrance, key)
		for key in all_keys(w):
			_add(rec, "stock", key, mini(_amt(rec, "held", key), int(cap[key])))
		rec.erase("held")
		rec.erase("held_by")
	elif not rec.has("held"):
		rec.erase("held_by")


## Network13.on_entrance_destroyed, first: stock and held stock leave their side's ledger (Network13StockLost).
static func on_destroyed(w: SimWorld, entrance: Dictionary) -> void:
	var rec := _rec(w, entrance)
	if rec.is_empty():
		return
	for part in ["stock", "held"]:
		var fid := int(rec.owner) if part == "stock" else int(rec.get("held_by", -1))
		for key in all_keys(w):
			var n := _amt(rec, part, key)
			if n > 0:
				_lose(w, fid, key, n, int(entrance.id), "destroyed")
		rec.erase(part)
	rec.erase("held_by")


## Removes n of key from side fid's ledger (food through Food12) and says so. Returns what left.
static func _lose(w: SimWorld, fid: int, key: String, n: int, building_id: int, cause: String) -> int:
	var amount := mini(n, ledger(w, fid, key))
	if amount <= 0:
		return 0
	if key == "food":
		Food12.take(w, fid, amount, "network13_stock_lost")
	elif not w.spend(fid, {key: amount}, "network13_stock_lost"):
		return 0
	w.emit("Network13StockLost", {"owner": fid, "owners": [fid], "key": key, "amount": amount, "building_id": building_id, "cause": cause})
	return amount


## Hook in Understrike11's sector occupation (G13 on): raiders who took an open Storage floor. Each key up to LOOT_CAP
## from this bunker's stock (salvage as in G12: the surface pool makes up the rest). Human B gains it; the Machine destroys
## it and never loots (Q15, decision 16). A sealed store is not looted. A full Storage keeps rare metals in its secure
## cage: the open store goes now, the cage only once the floor has been held CAGE_HOLD_TICKS (floor.cage13, cage_tick; D9).
static func loot(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var raider := int(floor.get("occupied_by", -1))
	var room: Dictionary = floor.get("room", {})
	if room.get("type") != "storage" or not w.factions.has(raider) or bool(floor.get("lockdown", false)):
		return
	var owner := int(entrance.owner)
	var rec := _rec(w, entrance)
	if rec.is_empty() or int(rec.owner) != owner:   # not a network bunker: the G12 lines, unchanged
		var salvage := mini(LOOT_CAP, int(w.factions[owner].stock.get("salvage", 0)))
		if salvage > 0 and w.spend(owner, {"salvage": salvage}, "understrike_raid_loot"):
			w.credit(raider, {"salvage": salvage}, "understrike_raid_loot")
		return
	var cage := String(room.get("full13", "")) == "storage"
	for key in keys_of(w, owner):
		if cage and CAGED.has(key):
			continue
		_loot_key(w, entrance, rec, raider, key)
	if cage:
		floor.cage13 = {"since": w.tick, "by": raider}


## FullFloor13.tick (G13 on), each floor with a cage hold: the hold ends when the raiders lose the floor; once it has lasted
## CAGE_HOLD_TICKS with the same raiders still there (and the floor not sealed), the cage's rare metals go by the loot rule.
static func cage_tick(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var cage: Dictionary = floor.cage13
	if int(floor.get("occupied_by", -1)) != int(cage.get("by", -1)) or String(floor.get("room", {}).get("full13", "")) != "storage":
		floor.erase("cage13")
		return
	if bool(floor.get("lockdown", false)) or w.tick < int(cage.since) + CAGE_HOLD_TICKS:
		return
	floor.erase("cage13")
	var rec := _rec(w, entrance)
	if not rec.is_empty() and int(rec.owner) == int(entrance.owner) and w.factions.has(int(cage.by)):
		for key in CAGED:
			if key != "exotics" or w.sys_state.has("refine13"):
				_loot_key(w, entrance, rec, int(cage.by), key)


## One key of a raid: up to LOOT_CAP leaves the owner's ledger and this bunker's stock in the same tick (salvage tops up from
## the surface pool, G12); Human B gains it, the Machine destroys it.
static func _loot_key(w: SimWorld, entrance: Dictionary, rec: Dictionary, raider: int, key: String) -> void:
	var owner := int(entrance.owner)
	var machine := String(w.factions[raider].faction_def) == "machine"
	var here := _amt(rec, "stock", key)
	var amount := mini(LOOT_CAP, here)
	if key == "salvage":
		amount = mini(LOOT_CAP, here + maxi(0, surface_pool(w, owner, key)))
	if amount <= 0:
		return
	var local := mini(amount, here)
	if key == "food":
		amount = Food12.take(w, owner, amount, "understrike_raid_loot")
	elif not w.spend(owner, {key: amount}, "understrike_raid_loot"):
		return
	_add(rec, "stock", key, -mini(local, amount))
	if not machine:
		if key == "food":
			Food12.add(w, raider, amount, "loot")
		else:
			w.credit(raider, {key: amount}, "understrike_raid_loot")
	w.emit("Network13StockLost", {"owner": owner, "owners": [owner], "key": key, "amount": amount,
		"building_id": int(entrance.id), "cause": "destroyed" if machine else "looted", "attacker": raider})


# ---------------------------------------------------------------- staged loads (D9, Q7)
## A finished full Storage in working order and switched on in this bunker: the next load is staged ahead (s2).
static func staged(_w: SimWorld, entrance: Dictionary) -> bool:
	for floor in entrance.get("understrike_floors", []):
		var room: Dictionary = floor.get("room", {})
		if String(room.get("full13", "")) == "storage" and not floor_off(room) and not room.has("up13") \
				and U.sector_operational(floor):
			return true
	return false


## Ticks a carrier takes to load or unload n goods at this bunker (D9): load_ticks_staged (100) with a full Storage staging,
## else picking, load_ticks_pallet (20) a pallet. 0 when there is nothing to move. Freight13.load_ticks returns this.
static func load_ticks(w: SimWorld, entrance: Dictionary, n: int) -> int:
	if n <= 0:
		return 0
	var c: Dictionary = Content.unit(CARRIER).get("carrier13", {})
	if staged(w, entrance):
		return int(c.get("load_ticks_staged", 100))
	var pallet := maxi(1, int(c.get("pallet", 25)))
	return ((n + pallet - 1) / pallet) * int(c.get("load_ticks_pallet", 20))


## A new floor was dug (body for FullFloor13.on_floor_dug until WP9b): the G12 recovery with a Storage online goes to the
## ledger, and into this bunker's Storage as far as it fits (the rest stays in the surface pool).
static func floor_dug(w: SimWorld, entrance: Dictionary, depth: int) -> void:
	if not U.room_online(entrance, "storage"):
		return
	var n := SALVAGE_PER_DEPTH * depth
	w.credit(int(entrance.owner), {"salvage": n}, "understrike_excavation_recovery")
	put(w, entrance, "salvage", n)


# ---------------------------------------------------------------- invariant L (joined into Network13.count_check)
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	var net: Dictionary = w.sys_state[KEY]
	var sums := {}   # fid -> {key: n}
	for id in _sorted(net.bunkers):
		var rec: Dictionary = net.bunkers[id]
		for part in ["stock", "held"]:
			if not rec.has(part):
				continue
			var fid := int(rec.owner) if part == "stock" else int(rec.get("held_by", -1))
			if part == "stock" and not _human_a(w, fid):
				errors.append("Bunker %d keeps stock for side %d, which has no network." % [int(id), fid])
			for key in rec[part]:
				var n = rec[part][key]
				if not all_keys(w).has(String(key)) or typeof(n) != TYPE_INT or int(n) <= 0:
					errors.append("Bunker %d %s has %s = %s." % [int(id), part, str(key), str(n)])
					continue
				_sum(sums, fid, String(key), int(n))
	for cargo in _cargoes(w):
		for key in cargo.goods:
			_sum(sums, int(cargo.owner), String(key), int(cargo.goods[key]))
	for fid in _sorted(sums):
		for key in all_keys(w):
			var n := int(sums[fid].get(key, 0))
			if n > ledger(w, int(fid), key):
				errors.append("Side %d has %d %s located in bunkers and carriers, more than its ledger's %d." \
					% [int(fid), n, key, ledger(w, int(fid), key)])
	return errors


static func _sum(sums: Dictionary, fid: int, key: String, n: int) -> void:
	if not sums.has(fid):
		sums[fid] = {}
	sums[fid][key] = int(sums[fid].get(key, 0)) + n


## Every carrier load of goods: [{owner, goods}], from units on the surface, on floors, on lifts and in trips.
static func _cargoes(w: SimWorld) -> Array:
	var out: Array = []
	var units: Array = []
	for id in _sorted(w.entities):
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "unit":
			units.append(e)
		for floor in e.get("understrike_floors", []):
			units.append_array(floor.get("vehicles", []))
		units.append_array(e.get("understrike_lift", {}).get("units", []))
	var trips: Dictionary = w.sys_state[KEY].get("trips", {})
	for tid in _sorted(trips):
		if not trips[tid].get("unit", {}).is_empty():
			units.append(trips[tid].unit)
	for unit in units:
		var cargo = unit.get("cargo", null)
		if cargo is Dictionary and not (cargo.get("goods", {}) as Dictionary).is_empty():
			out.append({"owner": int(unit.owner), "goods": cargo.goods})
	return out + SimWorld.Network13.Rail13.cargoes(w)   # slice 4: freight cars
