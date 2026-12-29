extends RefCounted
## G13 slice 3 LIFE-01c: shortages explained, and the automation that carries water and medicine between bunkers.
## One alert per cause per bunker: event supply13 {bunker_id, cause, supplies, what, why, next_step, cleared}, raised once
## when the cause appears and cleared once after it has been gone ALERT_CLEAR_STEPS population steps; another supply hit by
## an open cause sends the same line again with update = true and every supply named (the HUD replaces it by its key). sys_state.supply13 {"open": {bunker_id: {cause: {supplies, owner, quiet}}},
## "cut": {bunker_id: until tick}} is made on first use. The cut is the isolation run (practice13_s3_cut): while it lasts
## the bunker's entrance is shut to goods and water, its surface feed is dead and its links carry nothing.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Xeno = preload("res://sim/xeno12.gd")

const KEY := "supply13"


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


static func _state(w: SimWorld) -> Dictionary:
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"open": {}, "cut": {}}
	return w.sys_state[KEY]


# ---------------------------------------------------------------- the isolation run
static func cut(w: SimWorld, entrance_id: int, ticks: int) -> void:
	_state(w).cut[entrance_id] = w.tick + ticks


static func cut_off(w: SimWorld, entrance_id: int) -> bool:
	return w.sys_state.has(KEY) and int(w.sys_state[KEY].cut.get(entrance_id, 0)) > w.tick


# ---------------------------------------------------------------- alerts
## {cause: [supplies]} at this bunker now.
static func causes(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var id := int(entrance.id)
	var life := Life13.record(w, id)
	var people := People13.record(w, id)
	var why: Dictionary = life.get("why", {})
	var out := {}
	for s in Life13.SUPPLIES:
		if not why.has(s):
			continue
		var cause := String(why[s])
		if s == "food" and cause == "no_floor":
			cause = "no_food"
		out[cause] = (out.get(cause, []) as Array) + [s]
	if Xeno.place_total(people) > People13.capacity(entrance):
		out["crowded"] = ["housing"]
	if String(Evac13.running(w, id).get("reason", "")) != "":
		out["evac_cut"] = ["evacuation"]
	return out


## After a population step: raise what is new, clear what has stayed away. `live` = the bunkers that stepped.
static func step(w: SimWorld, live: Array) -> void:
	var open: Dictionary = w.sys_state.get(KEY, {}).get("open", {})
	for id in open.keys():
		if not w.sys_state.network13.bunkers.has(id):
			open.erase(id)
	for id in live:
		var now := causes(w, w.entities[id])
		if not now.is_empty():
			open = _state(w).open
		var mine: Dictionary = open.get(id, {})
		var owner := int(w.entities[id].owner)
		for cause in _sorted(now):
			if mine.has(cause):
				mine[cause].quiet = 0
				var joined := false
				for s in now[cause]:
					if not (mine[cause].supplies as Array).has(s):
						mine[cause].supplies.append(s)
						joined = true
				if joined:   # the same line (bunker and cause) now names every good
					_say(w, id, cause, mine[cause], false, true)
			else:
				mine[cause] = {"supplies": (now[cause] as Array).duplicate(), "owner": owner, "quiet": 0}
				_say(w, id, cause, mine[cause], false)
		for cause in _sorted(mine):
			if now.has(cause):
				continue
			mine[cause].quiet = int(mine[cause].quiet) + 1
			if int(mine[cause].quiet) >= C3.ALERT_CLEAR_STEPS:
				_say(w, id, cause, mine[cause], true)
				mine.erase(cause)
		if mine.is_empty():
			open.erase(id)
		else:
			open[id] = mine
	var maglev: bool = SimWorld.Network13.Maglev13.on(w)
	if maglev:
		SimWorld.Network13.Maglev13.MagTrains13.hold_ways(w)   # slice 9 NET-06: each load asks every bunker, and each of those asks which lines run
	for id in live:
		_ship(w, id, live)
	if maglev:
		SimWorld.Network13.Maglev13.MagTrains13.let_ways(w)


static func line(cause: String, supplies: Array) -> Dictionary:
	var what := ", ".join(supplies.map(func(s): return String(C3.ALERT_WHAT.get(s, Life13.SUPPLY_TEXT.get(s, s)))))
	var row: Array = C3.ALERTS[cause]
	return {"what": what, "why": row[0], "next_step": row[1]}


static func _say(w: SimWorld, id: int, cause: String, rec: Dictionary, cleared: bool, update := false) -> void:
	var data := {"owner": int(rec.owner), "owners": [int(rec.owner)], "building_id": id, "bunker_id": id, "cause": cause,
		"supplies": (rec.supplies as Array).duplicate(), "cleared": cleared, "name": SimWorld.Network13.bunker_name(w, id)}
	data.merge(line(cause, rec.supplies))
	if update:
		data["update"] = true
	w.emit("supply13", data)


## The open alerts of this bunker: [{cause, supplies, what, why, next_step}].
static func page(w: SimWorld, fid: int, entrance_id: int) -> Array:
	var out: Array = []
	if not Life13._mine(w, fid, entrance_id):
		return out
	var mine: Dictionary = w.sys_state.get(KEY, {}).get("open", {}).get(entrance_id, {})
	for cause in _sorted(mine):
		var row := {"cause": cause, "supplies": (mine[cause].supplies as Array).duplicate()}
		row.merge(line(cause, mine[cause].supplies))
		out.append(row)
	return out


# ---------------------------------------------------------------- water and medicine between bunkers (automation)
## What one day asks of a bunker's store of `key`; the automation tops a bunker up below this and gives from twice it.
static func reserve_level(w: SimWorld, entrance: Dictionary, key: String) -> int:
	var total := Xeno.place_total(People13.record(w, int(entrance.id)))
	if key == "medicine":
		return maxi(C3.MED_KEEP_MIN, total / C3.MED_KEEP_PER)
	var n := total
	for floor in entrance.get("understrike_floors", []):
		if Life13.floor_type(floor) == "hydroponics":
			n += C3.HYDRO_WATER_PER_DAY
	return maxi(1, n)


## One network13_ship order, checked like a player's, for the first short good this bunker has a linked source for.
## A player's keep order for that good here leaves it to the player; a source set to "hold" gives nothing.
static func _ship(w: SimWorld, to: int, live: Array) -> void:
	var Network13 = SimWorld.Network13
	var dest: Dictionary = w.entities[to]
	var fid := int(dest.owner)
	for key in Life13.CIVIL:
		if not Network13.Freight13.order_at(w, to, key).is_empty():
			continue
		var low := reserve_level(w, dest, key)
		var here: int = Network13.Stock13.stock_of(w, dest, key) + Network13.Freight13.inbound(w, to, key)
		if here >= low or Network13.Freight13._room(w, dest, key) < Network13.Freight13.pallet_size():   # no part loads
			continue
		var want: int = low * 2 - here
		for from in live:
			var src: Dictionary = w.entities[from]
			if from == to or int(src.owner) != fid or Network13.Stock13.stock_of(w, src, key) < Network13.Freight13.pallet_size() or Gov13.value(w, from, "supply") == "hold":
				continue
			var spare: int = Network13.Stock13.stock_of(w, src, key) - maxi(reserve_level(w, src, key) * 2,
				Network13.Freight13.keep_level(w, from, key))
			var pallet: int = Network13.Freight13.pallet_size()
			var pallets: int = mini(spare / pallet, mini((want + pallet - 1) / pallet, Network13.Freight13.PALLETS_MAX))
			if pallets < 1:
				continue
			var cmd := {"type": "network13_ship", "issuer": fid, "building_id": from, "to_bunker": to, "key": key, "pallets": pallets}
			if Network13.validate_command(w, cmd) == "":
				Network13.apply_command(w, cmd)
				return
