extends RefCounted
## G13 slice 4 DEF-02 and DEF-04: what raiders do to rail once their side has found it (docs/G13_SCOPE.md DEF-02, DEF-04; decision 16).
## Link: a raid on a seen link (Raids13) breaks the track of a lined one too, fires on a train that passes, and reaches one that stands.
## Station and hub: raiders holding that floor (their raid found it) jam its freight lift, reach the trains standing there, and after a long hold
## wreck it. Sealed blast doors keep them out. Human B loots goods and leaves the train; the Machine destroys and never loots. Nothing changes hands.
## A side finds a link by its noise (Raids13.seen; trains and the track gang are heard too), a station or hub only by raiding that floor.
## Only with the slice 4 rule on. State: link_raids[..].trains {train id: tick it stood in reach}, floor.held13 {by, since, last},
## sys_state.rail13.found {side: {bunker: tick}}, .wrecked [bunkers whose hub was]. Every loop in ascending id order; the raid AI gets no order from here.

const U = preload("res://sim/systems/understrike11.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Lift13 = preload("res://sim/systems/lift13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")

const SCAN := 20            # Raids13.RAID_SCAN_TICKS
const REACH := 2            # Raids13.LOOT_CELLS
const LOOT_TICKS := 200     # Raids13.LOOT_TICKS
const VOLLEY := 50          # PROVISIONAL: Raids13.DAMAGE_PER_RAIDER, each SCAN, on a train that passes
const WRECK_TICKS := 2400   # PROVISIONAL: two minutes; four times what the full Storage's cage holds (Stock13.CAGE_HOLD_TICKS 600 is the anchor)


# ---------------------------------------------------------------- what a side has found (DEF-04)
static func _mark(w: SimWorld, fid: int, bunker: int) -> void:
	var st := Rail13.state(w)
	if not st.has("found"):
		st.found = {}
	if not st.found.has(fid):
		st.found[fid] = {}
	if not st.found[fid].has(bunker):
		st.found[fid][bunker] = w.tick


## True when side fid has found the rail works of this bunker: it raids or raided a floor they stand on.
static func found_bunker(w: SimWorld, fid: int, bunker: int) -> bool:
	return Rail13.on(w) and (Rail13.state(w).get("found", {}).get(fid, {}) as Dictionary).has(bunker)


## The rail assets of `victim` that side fid may aim at: Rail13.assets cut down to what fid has found.
static func targets(w: SimWorld, fid: int, victim: int) -> Array:
	return Rail13.assets(w, victim).filter(func(a):
		if int(a.get("link_id", -1)) >= 0:
			return SimWorld.Network13.Raids13.seen(w, fid, int(a.link_id))
		if String(a.what) in SimWorld.Network13.Maglev13.MagAttacks13.KINDS:   # slice 9: who knows the station does not know the terminal, nor the other way round
			return SimWorld.Network13.Maglev13.MagAttacks13.knows(w, fid, a)
		if String(a.what) == "train" and String(Rail13.state(w).trains[int(a.id)].get("kind", "")) == "maglev":
			return SimWorld.Network13.Maglev13.MagAttacks13.found(w, fid, int(a.bunker))
		return found_bunker(w, fid, int(a.get("bunker", -1))))


## Raids13._signature_cells: the cells of a link a train or the track gang is heard at.
static func signature(w: SimWorld, link: Dictionary) -> Array:
	var out: Array = []
	if not Rail13.on(w):
		return out
	var last := int(link.length)
	var track: Dictionary = Rail13.state(w).tracks.get(int(link.id), {})
	if bool(track.get("laying", false)) and String(track.get("pause", "")) == "":
		out.append(clampi(int(track.cut[0]) if not (track.cut as Array).is_empty() else int(track.done), 0, last))
	for id in Rail13.sorted(Rail13.state(w).trains):
		var train: Dictionary = Rail13.state(w).trains[id]
		if int(train.lk) == int(link.id):
			out.append(clampi(int(train.pos) / 1000, 0, last))
	return out


# ---------------------------------------------------------------- links (Raids13)
## Raids13._hit on a lined link: the lining stands, the track at the raiders' cell takes the charge.
static func hit_track(w: SimWorld, link: Dictionary, rec: Dictionary) -> void:
	if bool(link.get("lined", false)):
		if SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Maglev13.MagAttacks13.hit_line(w, link, rec):
			return   # slice 9: a maglev: power line, trough or throat took it
		Rail13.damage_track(w, int(link.id), int(rec.cell), VOLLEY * int(rec.strength), int(rec.owner))


## Network13.tick, after Rail13.
static func tick(w: SimWorld) -> void:
	var raids: Dictionary = w.sys_state.network13.get("link_raids", {})
	for lid in Rail13.sorted(raids):
		if w.tick % SCAN == int(lid) % SCAN:
			_link_trains(w, int(lid), raids[lid])
	var st := Rail13.state(w)
	for part in ["stations", "hubs"]:
		for id in Rail13.sorted(st[part]):
			if w.tick % SCAN == int(id) % SCAN and st[part].has(id):
				_node(w, st[part][id], part == "hubs")


static func _link_trains(w: SimWorld, lid: int, rec: Dictionary) -> void:
	var trains: Dictionary = Rail13.state(w).trains
	var was: Dictionary = rec.get("trains", {})
	var now := {}
	for id in Rail13.sorted(trains):
		var train: Dictionary = trains[id]
		if int(train.lk) != lid or absi(int(train.pos) / 1000 - int(rec.cell)) > REACH:
			continue
		if String(train.state) == "run":
			Trains13.damage(w, int(id), VOLLEY * int(rec.strength), int(rec.owner))
			continue
		now[id] = int(was.get(id, w.tick))
		if w.tick - int(now[id]) >= LOOT_TICKS:
			_take(w, int(id), int(rec.owner))
			now[id] = w.tick
			if not trains.has(id):
				now.erase(id)
	if now.is_empty():
		rec.erase("trains")
	else:
		rec.trains = now


## Raiders at a train that stands: the Machine destroys it, Human B empties it.
static func _take(w: SimWorld, train_id: int, by: int) -> void:
	if String(w.factions[by].faction_def) == "machine":
		Trains13.destroy(w, train_id, by, "The Machine destroyed it.")
	else:
		Trains13.loot(w, train_id, by)


# ---------------------------------------------------------------- stations and hubs
static func _trains_at(w: SimWorld, bunker: int, hub: bool) -> Array:
	var trains: Dictionary = Rail13.state(w).trains
	return Rail13.sorted(trains).filter(func(id): return String(trains[id].get("kind", "")) != "maglev" and int(trains[id].lk) < 0 and int(trains[id].at) == bunker and (String(trains[id].berth) == "hub") == hub)


static func _node(w: SimWorld, rec: Dictionary, hub: bool) -> void:
	var bunker := int(rec.bunker)
	var floor := Rail13.station_floor(w, rec)
	if floor.is_empty():
		return
	var by := int(floor.get("raid", {}).get("owner", floor.get("occupied_by", -1)))
	if by >= 0 and w.factions.has(by) and by != int(rec.owner) and not w.is_ally(by, int(rec.owner)):
		_mark(w, by, bunker)
	else:
		by = -1
	if by < 0 or not floor.has("occupied_by") or bool(floor.get("lockdown", false)):
		floor.erase("held13")
		return
	if not hub:
		Lift13.jam(w, bunker, SCAN + 1, by)
	if int(floor.get("held13", {}).get("by", -1)) != by:
		floor.held13 = {"by": by, "since": w.tick, "last": w.tick}
		w.emit("Rail13NodeHeld", {"owners": [int(rec.owner)], "building_id": bunker, "floor_id": int(floor.id), "hub": hub, "by": by})
	var held: Dictionary = floor.held13
	if w.tick - int(held.last) >= LOOT_TICKS:
		held.last = w.tick
		for id in _trains_at(w, bunker, hub):
			_take(w, int(id), by)
	if w.tick - int(held.since) >= WRECK_TICKS:
		floor.erase("held13")
		wreck(w, bunker, hub, by)


## The station (with its lift, what is in it and the trains standing there) or the hub is gone; the digging can start anew.
static func wreck(w: SimWorld, bunker: int, hub: bool, by: int) -> void:
	var st := Rail13.state(w)
	var rec: Dictionary = st["hubs" if hub else "stations"].get(bunker, {})
	var entrance := Rail13.entrance_of(w, bunker)
	var floor := Rail13.station_floor(w, rec)
	if rec.is_empty() or floor.is_empty():
		return
	var where := Rail13.name_of(w, bunker)
	for id in _trains_at(w, bunker, hub):
		Trains13.destroy(w, int(id), by, "It was destroyed with the %s of %s." % ["hub" if hub else "station", where])
	if hub:
		floor.erase("room")
		st.hubs.erase(bunker)
		if not st.has("wrecked"):
			st.wrecked = []
		if not st.wrecked.has(bunker):
			st.wrecked.append(bunker)
	else:
		for id in Rail13.sorted(st.trains):
			var train: Dictionary = st.trains[id]
			if String(train.get("kind", "")) == "maglev":   # slice 9: it calls the terminal home
				continue
			if int(train.home) == bunker:
				train.home = -1
			for part in ["book", "from_visit"]:
				if int(train[part]) == bunker:
					train[part] = -1
			if int(train.get("book_to", -1)) == bunker:
				train.erase("book_to")
			if int(train.get("reserve", {}).get("entrance", -1)) == bunker and int(train.reserve.floor_id) == int(floor.id):
				Rail13.free_bays(w, train, int(id))
		Lift13.on_bunker_lost(w, entrance, by)
		for work in (floor.get("works", []) as Array).duplicate():
			if String(work.get("template", "")) == C4.STATION:
				floor.works.erase(work)
				Rail13.on_filled(w, entrance, work)
	U._track(w, entrance)
	w.emit("Rail13NodeWrecked", {"owners": [int(rec.owner)], "building_id": bunker, "floor_id": int(floor.id), "hub": hub, "by": by, "name": where})


## Trains13: a train's goal is gone for good (another side's bunker, or no station left in it), or the hub on its way was wrecked: it turns back
## or gives up. A hub that is only shut keeps it waiting outside.
static func gone(w: SimWorld, bunker: int, owner: int, goal := true) -> bool:
	var st := Rail13.state(w)
	return Rail13.holder(w, bunker) != owner or (not st.stations.has(bunker) if goal else not st.hubs.has(bunker) and (st.get("wrecked", []) as Array).has(bunker))
