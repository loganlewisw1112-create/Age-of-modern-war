extends RefCounted
## G13 slice 4 LOG-03 / LOG-04: rail on bored links, stations, hubs (plan/s4.md). sys_state.rail13 exists only when cfg.rail13 is set (setup):
## with it absent every hook is one `has` check and the match hashes as slice 2. All loops run over sorted ids; integers only.
##   tracks   {link_id: {link, kind, owner, a, b (end bunkers), length, done, ticks, from, laying, pause, cut [tiles], hp [[tile, hp]], lock train id or -1}}
##   stations {bunker_id: {id, bunker, work, floor_id, owner, home train id or -1, visitor train id or -1, build {cars, ticks, total, pause}?}}
##   hubs     {bunker_id: {bunker, floor_id, owner}}
##   trains   trains13.gd     lifts    lift13.gd
## Events (each with owners): Rail13TrackStarted, Rail13TrackPaused, Rail13TrackLaid, Rail13TrackCut, Rail13StationBuilt, Rail13HubStarted, Rail13HubBuilt,
##   Rail13TrainOrdered, Rail13TrainBuilt, Rail13TrainHeld, Rail13TrainLost, Rail13TrainLooted, Rail13VehicleSent, Rail13VehiclesArrived, Rail13VehiclesLeft, Rail13LiftArrived, Rail13LiftStopped, Rail13LiftLost.
## Other G13 files reach this one through SimWorld.Network13.Rail13; trains13 and lift13 are preloaded here and come back the same way.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Lift13 = preload("res://sim/systems/lift13.gd")

const KEY := "rail13"
const NOT_ON := "Rail is not on in this match."
const NOT_VALID := "This order is not valid."
const ID_FIELDS := ["issuer", "bunker_id", "building_id", "link_id", "train_id", "floor_id"]


# ---------------------------------------------------------------- switch and small helpers
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("rail13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {"ver": 1, "named": 0, "tracks": {}, "stations": {}, "hubs": {}, "trains": {}, "lifts": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func state(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func name_of(w: SimWorld, bunker_id: int) -> String:
	var name := SimWorld.Network13.bunker_name(w, bunker_id)
	return name if name != "" else "a lost bunker"


## "B2 of Bunker 1".
static func floor_name(w: SimWorld, bunker_id: int, floor_id: int) -> String:
	return "B%d of %s" % [Floor11.floor_index(w.entities.get(bunker_id, {}), floor_id) + 1, name_of(w, bunker_id)]


static func line_name(w: SimWorld, track: Dictionary) -> String:
	return "%s - %s" % [name_of(w, int(track.a)), name_of(w, int(track.b))]


static func entrance_of(w: SimWorld, bunker_id: int) -> Dictionary:
	return w.entities.get(bunker_id, {})


static func holder(w: SimWorld, bunker_id: int) -> int:
	return int(entrance_of(w, bunker_id).get("owner", -1))


# ---------------------------------------------------------------- orders
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return NOT_ON
	for field in ID_FIELDS:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return NOT_VALID
	var fid := int(cmd.get("issuer", -1))
	var bunker := _bunker_of(w, cmd)
	var err: String = SimWorld.Network13.common_error(w, {"issuer": fid, "building_id": bunker})
	if err != "":
		return err
	match String(cmd.type):
		"rail13_lay":
			return NOT_VALID if typeof(cmd.get("kind", "rail")) != TYPE_STRING else lay_error(w, fid, int(cmd.get("link_id", -1)), bunker, String(cmd.get("kind", "rail")))
		"rail13_hub":
			return hub_error(w, bunker, int(cmd.get("floor_id", -1)))
		"rail13_train":
			return Trains13.make_error(w, bunker, cmd.get("train"))
		"rail13_order":
			return Trains13.order_error(w, cmd)
		"rail13_lift":
			var held: String = SimWorld.Network13.Command13.held_error(w, w.entities[bunker], cmd)
			return held if held != "" else Lift13.lift_error(w, bunker, cmd.get("vehicle_ids"), cmd.get("to"))
	return NOT_VALID


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var bunker := _bunker_of(w, cmd)
	match String(cmd.type):
		"rail13_lay":
			_lay(w, int(cmd.link_id), bunker, String(cmd.get("kind", "rail")))
		"rail13_hub":
			_start_hub(w, bunker, int(cmd.floor_id))
		"rail13_train":
			Trains13.make(w, bunker, cmd.train)
		"rail13_order":
			Trains13.order(w, cmd)
		"rail13_lift":
			Lift13.start(w, bunker, cmd.vehicle_ids, cmd.to)


## The bunker an order speaks for: the one it names; for a track the issuer's end of the link; for a train where it stands, else its home,
## else any bunker of the issuer (a train in the tunnel still takes orders).
static func _bunker_of(w: SimWorld, cmd: Dictionary) -> int:
	var fid := int(cmd.get("issuer", -1))
	if String(cmd.type) == "rail13_order":
		var train: Dictionary = state(w).trains.get(int(cmd.get("train_id", -1)), {})
		for id in [int(train.get("at", -1)), int(train.get("home", -1))]:
			if id >= 0 and holder(w, id) == fid:
				return id
		return _first_bunker(w, fid)
	if cmd.has("bunker_id") or cmd.has("building_id"):
		return int(cmd.get("bunker_id", cmd.get("building_id", -1)))
	if String(cmd.type) == "rail13_lay":
		for id in _ends(w, w.sys_state.network13.links.get(int(cmd.get("link_id", -1)), {})):
			if id >= 0 and holder(w, id) == fid:
				return id
		return _first_bunker(w, fid)
	return -1


static func _first_bunker(w: SimWorld, fid: int) -> int:
	for id in sorted(w.sys_state.network13.bunkers):
		if holder(w, int(id)) == fid:
			return int(id)
	return -1


## The bunkers at a link's two ends, a then b (-1: that portal is gone).
static func _ends(w: SimWorld, link: Dictionary) -> Array:
	var portals: Dictionary = w.sys_state.network13.portals
	return [int(portals.get(int(link.get("a", -1)), {}).get("bunker", -1)), int(portals.get(int(link.get("b", -1)), {}).get("bunker", -1))]


static func _stage_error(w: SimWorld, fid: int, stage: int) -> String:
	return "Reach Stage %d first." % stage if int(w.factions[fid].get("stage", 0)) < stage else ""


# ---------------------------------------------------------------- track (LOG-03)
static func whole(track: Dictionary) -> bool:
	return int(track.done) >= int(track.length) and (track.cut as Array).is_empty()


## Slice 9, with the maglev on: a link of another side that this one has neither found nor holds an end of. No refusal may tell that it is there.
static func mag_secret(w: SimWorld, fid: int, link: Dictionary) -> bool:
	if int(link.get("owner", fid)) == fid or not SimWorld.Network13.Maglev13.on(w):
		return false
	return not SimWorld.Network13.Raids13.seen(w, fid, int(link.id)) and not _ends(w, link).any(func(b): return int(b) >= 0 and holder(w, int(b)) == fid)


static func lay_error(w: SimWorld, fid: int, link_id: int, bunker: int, kind := "rail") -> String:
	var link: Dictionary = w.sys_state.network13.links.get(link_id, {})
	if link.is_empty():
		return "Choose an open link."
	if mag_secret(w, fid, link):
		return "Choose an open link."   # slice 9: as for a link that is not there
	if int(link.get("owner", fid)) != fid:
		return SimWorld.Network13.Links13.NOT_BORED_BY_YOU
	if not _ends(w, link).has(bunker):
		return "This link does not end at this bunker."
	var k := C4.kind(kind)
	var mag: bool = kind == "maglev"
	if k.is_empty() or mag and not SimWorld.Network13.Maglev13.on(w):
		return "Choose a kind of track."
	var err := _stage_error(w, fid, int(k.stage))
	if mag and err != "":
		return C4.C9.NEEDS_STAGE   # slice 9
	if err != "":
		return err
	var track: Dictionary = state(w).tracks.get(link_id, {})
	if not track.is_empty():
		if String(track.kind) != kind:
			return "This link already carries %s: beside its road a link takes one kind of track. Take up the %s first." % [C4.kind(String(track.kind)).get("line", track.kind), track.kind]
		if bool(track.laying):
			return "Crews are already laying track in this link."
		if whole(track):
			return "This link already has a whole track."
	if not SimWorld.Network13.Links13.usable(w, link):
		return "Reopen the link first: it is %s." % String(link.state) if String(link.state) != "open" else "Secure both ends of the link first."
	if bool(k.needs_lined) and not bool(link.get("lined", false)):
		return "Line this link first: %s needs a lined tunnel." % k.name
	if mag:   # slice 9: a terminal at each end
		err = SimWorld.Network13.Maglev13.lay_error(w, fid, link)
		if err != "":
			return err
	if not U.bunker_has_power(w, entrance_of(w, bunker)):
		return "Restore bunker power."
	if SimWorld.Network13.Stock13.can_spend_at(w, entrance_of(w, bunker), {"ore": int(k.ore)}) != "":
		return "Not enough ore for the first tile (%d)." % int(k.ore)
	return ""


## start: the bunker the first tile was laid from, for the picture; `from` follows the last order (saves from before it have no start).
## A new track, or the crews go back to one that is unfinished or cut: only what is missing is laid (rail.gd's rule).
static func _lay(w: SimWorld, link_id: int, bunker: int, kind: String) -> void:
	var link: Dictionary = w.sys_state.network13.links[link_id]
	var tracks: Dictionary = state(w).tracks
	var ends := _ends(w, link)
	if not tracks.has(link_id):
		tracks[link_id] = {"link": link_id, "kind": kind, "owner": int(link.owner) if link.has("owner") else holder(w, bunker), "a": ends[0], "b": ends[1],
			"length": int(link.length), "done": 0, "ticks": 0, "from": bunker, "start": bunker, "laying": false, "pause": "", "cut": [], "hp": [], "lock": -1}
		if kind == "maglev":
			SimWorld.Network13.Maglev13.on_lay(w, tracks[link_id])   # slice 9: its throats and its power line
	var track: Dictionary = tracks[link_id]
	track.laying = true
	track.from = bunker
	track.pause = ""
	w.emit("Rail13TrackStarted", {"owners": [int(track.owner)], "link_id": link_id, "building_id": bunker, "kind": kind, "left": _missing(track)})


static func _missing(track: Dictionary) -> int:
	return int(track.length) - int(track.done) + (track.cut as Array).size()


static func _tick_track(w: SimWorld, track: Dictionary) -> void:
	if not bool(track.laying):
		return
	var why := _lay_step(w, track)
	if why == "tile" or why == "":
		why = ""
		if _missing(track) == 0:
			track.laying = false
			if String(track.kind) == "maglev":
				SimWorld.Network13.Maglev13.track_done(w, track)   # slice 9: its own event
			else:
				w.emit("Rail13TrackLaid", {"owners": [int(track.owner)], "link_id": int(track.link), "kind": String(track.kind)})
	if String(track.pause) != why:
		track.pause = why
		if why != "":
			w.emit("Rail13TrackPaused", {"owners": [int(track.owner)], "link_id": int(track.link), "building_id": int(track.from), "reason": why})


## One tick of the track gang: a tile is paid when it is begun, cut tiles first. "" working, "tile" one finished, else the pause.
static func _lay_step(w: SimWorld, track: Dictionary) -> String:
	var link: Dictionary = w.sys_state.network13.links.get(int(track.link), {})
	if holder(w, int(track.from)) != int(track.owner):
		return "Paused: %s is not yours. Order the track from the other end." % name_of(w, int(track.from))
	var rescue: bool = String(track.kind) == "maglev" and SimWorld.Network13.Maglev13.MagAttacks13.rescue_end(w, track) == int(track.from)   # slice 9: a train waits in it for the way home
	if not rescue and not SimWorld.Network13.Links13.usable(w, link):
		return "Paused: the link is %s." % String(link.get("state", "gone")) if String(link.get("state", "")) != "open" else "Paused: an end of the link is not secure."
	if not U.bunker_has_power(w, entrance_of(w, int(track.from))):
		return "Paused: no power in %s." % name_of(w, int(track.from))
	if String(track.kind) == "maglev" and SimWorld.Network13.Maglev13.MagAttacks13.gang_error(w, track) != "":   # slice 9: crews go back by themselves, not among raiders
		return SimWorld.Network13.Maglev13.MagAttacks13.gang_error(w, track)
	var k := C4.kind(String(track.kind))
	if int(track.ticks) <= 0:
		if not SimWorld.Network13.Stock13.spend_at(w, entrance_of(w, int(track.from)), {"ore": int(k.ore)}, "rail13_track"):
			return "Paused: not enough ore (%d a tile)." % int(k.ore)
		track.ticks = 1 if SimWorld.Construction.instant(w) else int(k.ticks)
	track.ticks = int(track.ticks) - 1
	if int(track.ticks) > 0:
		return ""
	var tile := int(track.done)
	if not (track.cut as Array).is_empty():
		tile = int(track.cut[0])
		track.cut.remove_at(0)
	else:
		track.done = int(track.done) + 1
	if String(track.kind) == "maglev":
		SimWorld.Network13.Maglev13.on_tile(track, tile)   # slice 9: the power line goes with it
	return "tile"


## Entry point (DEF-02; a cave-in comes here too): the laid tiles of `tiles` are gone until crews relay them. True when any was cut.
static func cut_track(w: SimWorld, link_id: int, tiles: Array, cause: String, by := -1) -> bool:
	var track: Dictionary = state(w).tracks.get(link_id, {}) if on(w) else {}
	if track.is_empty():
		return false
	var hit := -1
	for t in tiles:
		var tile := int(t)
		if tile < 0 or tile >= int(track.done) or (track.cut as Array).has(tile):
			continue
		track.cut.append(tile)
		_set_hp(track, tile, -1)
		hit = tile
	if hit < 0:
		return false
	track.cut.sort()
	var ev := {"owners": [int(track.owner)], "link_id": link_id, "tile": hit, "cause": cause, "by": by}
	if String(track.kind) == "maglev":   # slice 9
		SimWorld.Network13.Maglev13.MagAttacks13.on_cut(w, track, tiles, by)
		ev.merge({"kind": "maglev", "quiet": SimWorld.Network13.Maglev13.MagAttacks13.grid_tells(w, [link_id])})
	w.emit("Rail13TrackCut", ev)
	return true


## Entry point (DEF-02): `amount` damage to one tile of track, as rail.gd counts it. True when this hit cut it. A lined link's track can be cut too.
static func damage_track(w: SimWorld, link_id: int, tile: int, amount: int, by := -1) -> bool:
	var track: Dictionary = state(w).tracks.get(link_id, {}) if on(w) else {}
	if track.is_empty() or amount <= 0 or tile < 0 or tile >= int(track.done) or (track.cut as Array).has(tile):
		return false
	var hp := int(C4.kind(String(track.kind)).tile_hp)
	for row in track.hp:
		if int(row[0]) == tile:
			hp = int(row[1])
	hp -= amount
	if hp > 0:
		_set_hp(track, tile, hp)
		return false
	return cut_track(w, link_id, [tile], "sabotage", by)


static func _set_hp(track: Dictionary, tile: int, hp: int) -> void:
	for i in (track.hp as Array).size():
		if int(track.hp[i][0]) == tile:
			track.hp.remove_at(i)
			break
	if hp >= 0:
		track.hp.append([tile, hp])
		track.hp.sort_custom(func(a, b): return int(a[0]) < int(b[0]))


# ---------------------------------------------------------------- route rules (Trips13.find_route asks per link and direction)
## A train of `kind` on its way `from` -> `to` may run this link from bunker `a` to bunker `b`: whole track, a station that serves the link at the first and
## last stop, a hub at every stop between (and at the first, for a train that already stands in one).
static func passes(w: SimWorld, link: Dictionary, a: int, b: int, from: int, to: int, kind: String) -> bool:
	var track: Dictionary = state(w).tracks.get(int(link.id), {})
	if track.is_empty() or String(track.kind) != kind or not whole(track):
		return false
	if kind == "maglev":
		return SimWorld.Network13.Maglev13.MagAttacks13.line_error(w, track) == "" and SimWorld.Network13.Maglev13.passes(w, a, b)   # slice 9: terminals instead of stations and hubs
	if a == from and not serves(w, a, link) and not hub_open(w, a):   # a stop between was asked for its hub on the way in
		return false
	return serves(w, b, link) if b == to else hub_open(w, b)


## The bunker's station is open and the link comes in on its floor, or on any floor when a hub joins them.
static func serves(w: SimWorld, bunker: int, link: Dictionary) -> bool:
	if String(state(w).tracks.get(int(link.get("id", -1)), {}).get("kind", "")) == "maglev":
		return SimWorld.Network13.Maglev13.open(w, bunker)   # slice 9
	var st: Dictionary = state(w).stations.get(bunker, {})
	if st.is_empty() or station_shut(w, st) != "":
		return false
	return hub_open(w, bunker) or on_station_floor(w, bunker, link)


## The link comes in on the floor of the bunker's station: no hub is needed between them.
static func on_station_floor(w: SimWorld, bunker: int, link: Dictionary) -> bool:
	var st: Dictionary = state(w).stations.get(bunker, {})
	if st.is_empty() or link.is_empty():
		return false
	var portals: Dictionary = w.sys_state.network13.portals
	for end in [int(link.a), int(link.b)]:
		if portals.has(end) and int(portals[end].bunker) == bunker:
			return int(portals[end].floor_id) == int(st.floor_id)
	return false


static func hub_open(w: SimWorld, bunker: int) -> bool:
	var hub: Dictionary = state(w).hubs.get(bunker, {})
	if hub.is_empty() or holder(w, bunker) != int(hub.owner):
		return false
	var floor := U._floor(entrance_of(w, bunker), int(hub.floor_id))
	return not floor.is_empty() and floor.get("room", {}).get("full13", "") == C4.HUB and U.sector_operational(floor) and not floor.has("raid") \
		and not SimWorld.Network13.Stock13.floor_off(floor.room)


## Trains standing in the hub of this bunker (not at its station).
static func standing(w: SimWorld, bunker: int) -> int:
	var n := 0
	for id in state(w).trains:
		var t: Dictionary = state(w).trains[id]
		if int(t.at) == bunker and String(t.berth) == "hub":
			n += 1
	return n


# ---------------------------------------------------------------- vehicles by train (network13_send_vehicle, Network13's hooks)
## `road`: the road's own refusal of this order. cmd.by: "" the sooner of the two, "road", or "rail" (then the reason is the railway's).
static func send_error(w: SimWorld, cmd: Dictionary, entrance: Dictionary, road: String) -> String:
	if not on(w) or String(cmd.type) != "network13_send_vehicle" or str(cmd.get("by", "")) == "road":
		return road
	if typeof(cmd.get("by", "")) != TYPE_STRING:
		return NOT_VALID
	var by_rail := str(cmd.get("by", "")) == "rail"
	if SimWorld.Network13.Maglev13.on(w) and not by_rail:   # slice 9: asked for, or the quickest way
		var mag: String = SimWorld.Network13.Maglev13.MagTrains13.send_error(w, cmd, entrance)
		if str(cmd.get("by", "")) == "maglev" or mag == "":
			return mag
	if road == "" and not by_rail:
		return ""
	var fid := int(cmd.issuer)
	var to := int(cmd.get("to_bunker", -1))
	var unit := Floor11.find_unit(entrance, int(cmd.get("vehicle_id", -1)))
	var trips := SimWorld.Network13.Trips13
	if unit.is_empty() or not Floor11.is_vehicle(entrance, unit) or Floor11.floor_of(entrance, unit).is_empty() or trips._in_lift(entrance, int(unit.id)) \
			or trips.carrier_busy(w, int(unit.id)) or to == int(entrance.id) or not state_net(w).bunkers.has(to) or holder(w, to) != fid:
		return road if road != "" else NOT_VALID   # the road's words for what neither can do
	var err := Trains13.vehicle_error(w, fid, int(entrance.id), to, unit)
	if err == "" and Trains13.offer_vehicle(w, fid, int(entrance.id), to, unit, "rail only").is_empty():
		err = "No train with a free vehicle car is ready: wait for one to come home."
	return err if by_rail or err == "" else road


## True when a train took the order.
static func send(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> bool:
	if not on(w) or String(cmd.type) != "network13_send_vehicle" or str(cmd.get("by", "")) == "road":
		return false
	var forced: bool = str(cmd.get("by", "")) == "maglev"
	if SimWorld.Network13.Maglev13.on(w) and str(cmd.get("by", "")) != "rail" and (SimWorld.Network13.Maglev13.MagTrains13.send(w, cmd, entrance, forced) or forced):
		return true   # slice 9
	var unit := Floor11.find_unit(entrance, int(cmd.vehicle_id))
	var road := "rail only" if str(cmd.get("by", "")) == "rail" else String(SimWorld.Network13.Trips13.validate(w, cmd, entrance))
	SimWorld.Network13.Trips13.player_command(w, cmd)
	return Trains13.send_vehicle(w, int(cmd.issuer), int(entrance.id), int(cmd.to_bunker), unit, road)


static func state_net(w: SimWorld) -> Dictionary:
	return w.sys_state.network13


## Trips13's gate at the portal: this machine fills the gallery and a train has the link.
static func fills(w: SimWorld, link_id: int, unit: Dictionary) -> bool:
	return on(w) and bays_of(unit) >= C4.WIDE_BAYS and int(state(w).tracks.get(link_id, {}).get("lock", -1)) >= 0


## FullFloor13: why a hub floor may not be cleared now: a train stands in it or is on its way to it; "" = it may.
static func hub_busy(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	if not on(w) or int(state(w).hubs.get(int(entrance.id), {}).get("floor_id", -1)) != int(floor.get("id", -2)):
		return ""
	if standing(w, int(entrance.id)) > 0:
		return "A train stands in this hub."
	for id in sorted(state(w).trains):
		if String(state(w).trains[id].get("kind", "")) != "maglev" and Trains13.needs_hub(w, state(w).trains[id], int(entrance.id)):
			return "%s is on its way to this hub: wait until it is through." % state(w).trains[id].name
	return ""


# ---------------------------------------------------------------- station (LOG-04): a wing, fixed beside the main lift
static func station_floor(w: SimWorld, st: Dictionary) -> Dictionary:
	return U._floor(entrance_of(w, int(st.bunker)), int(st.floor_id)) if w.entities.has(int(st.bunker)) else {}


## The ONE gate of a station and its lift (FLR-04's lock-down included): "" = it works, else why nothing moves there.
static func station_shut(w: SimWorld, st: Dictionary) -> String:
	if st.is_empty():
		return "There is no station."
	var floor := station_floor(w, st)
	if floor.is_empty():
		return "The station was destroyed."
	if holder(w, int(st.bunker)) != int(st.owner):
		return "%s is in enemy hands." % name_of(w, int(st.bunker))
	var where := floor_name(w, int(st.bunker), int(st.floor_id))
	if floor.has("raid") or floor.has("occupied_by"):
		return "Raiders are on %s." % where
	if not U.sector_operational(floor):
		return "Crews are repairing %s." % where
	if Floor11.locked(floor):
		return "%s is locked down." % where
	return ""


## UnderstrikeWorks11.validate_command, for every plan while rail is on: why a station cannot stand here, or why something else cannot stand in a freight shaft.
static func plan_error(w: SimWorld, entrance: Dictionary, floor: Dictionary, p: Dictionary) -> String:
	if not on(w):
		return "Choose a wing." if String(p.get("template", "")) == C4.STATION else ""
	var bunker := int(entrance.id)
	var index := Floor11.floor_index(entrance, int(floor.id))
	if String(p.get("template", "")) != C4.STATION:
		var lift_floor := _shaft_bottom(w, entrance)
		for i in [index, index + 1]:   # a stairway digs on the floor below too
			var cells: Array = p.cells if i == index else p.lower.get("cells", [])
			if i < lift_floor and cells.any(func(c): return _in_shaft(c)):
				return "The freight lift's shaft runs here."
		return ""
	var err := _stage_error(w, int(entrance.owner), C4.STAGE)
	if err != "":
		return err
	if state(w).stations.has(bunker) or _shaft_bottom(w, entrance) >= 0:
		return "This bunker already has a station."
	if Vector2i(p.origin) != C4.STATION_AT:
		return "Place the station against the west wall, right beside the main lift."
	return _under_error(w, entrance, floor, index)


static func _in_shaft(c: Vector2i) -> bool:
	return Rect2i(int(C4.SHAFT.rect[0]), int(C4.SHAFT.rect[1]), int(C4.SHAFT.rect[2]), int(C4.SHAFT.rect[3])).has_point(c)


## Index of the floor a station stands or is being dug on (its shaft passes every floor above), or -1.
static func _shaft_bottom(_w: SimWorld, entrance: Dictionary) -> int:
	var floors: Array = entrance.get("understrike_floors", [])
	for i in floors.size():
		for work in floors[i].get("works", []):
			if String(work.get("template", "")) == C4.STATION:
				return i
	return -1


## The station's own floor and the floors its shaft would cut.
static func _under_error(w: SimWorld, entrance: Dictionary, floor: Dictionary, index: int) -> String:
	var types := SimWorld.FullFloor13.FloorTypes13
	var full := String(floor.get("room", {}).get("full13", floor.get("room", {}).get("up13", {}).get("type", "")))
	for y in 9:
		for x in 6:
			var room: String = types.back_room_at(full, C4.STATION_AT + Vector2i(x, y))
			if room != "":
				return "This floor's %s stands there." % room
	var floors: Array = entrance.understrike_floors
	for i in index:
		for work in floors[i].get("works", []):
			if (work.cells as Array).any(func(c): return _in_shaft(Vector2i(c))):
				return "The freight lift's shaft would cut the %s on B%d: fill it in first." % [SimWorld.FullFloor13.work_name(work), i + 1]
	return types.shaft_clash(types.TYPES, types.bunker_view(w, entrance), _shaft(index))


static func _shaft(index: int) -> Dictionary:
	var s: Dictionary = C4.SHAFT.duplicate(true)
	s.merge({"top": 0, "bottom": index, "own": [index]})
	return s


## UnderstrikeWorks11._finished: the station is ready.
static func on_station_built(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary) -> void:
	var id := int(entrance.id)
	if not on(w) or not SimWorld.Network13.plays(w, int(entrance.owner)) or state(w).stations.has(id):
		return
	state(w).stations[id] = {"id": id, "bunker": id, "work": int(work.id), "floor_id": int(floor.id), "owner": int(entrance.owner), "home": -1, "visitor": -1}
	Lift13.add(w, id, int(entrance.owner))
	var rec: Dictionary = w.sys_state.network13.bunkers.get(id, {})
	if rec.has("shafts"):
		rec.shafts.append(_shaft(Floor11.floor_index(entrance, int(floor.id))))
	w.emit("Rail13StationBuilt", {"owners": [int(entrance.owner)], "building_id": id, "floor_id": int(floor.id)})


## Tests and the practice builder: a finished station on `floor`, registered as if dug. False when it does not fit.
static func build_station_now(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> bool:
	var p := Works.plan(w, entrance, floor, {"kind": "wing", "template": C4.STATION, "x": C4.STATION_AT.x, "y": C4.STATION_AT.y})
	if String(p.error) != "" or plan_error(w, entrance, floor, p) != "":
		return false
	if not floor.has("works"):
		floor.works = []
	var work := {"id": w._new_id(), "kind": "wing", "template": C4.STATION, "origin": p.origin, "size": p.size, "cells": p.cells, "doors": p.doors,
		"done": (p.cells as Array).size(), "state": "done", "shored": []}
	floor.works.append(work)
	on_station_built(w, entrance, floor, work)
	return true


## FullFloor13 fill-in: "" when this wing may be filled in.
static func fill_error(w: SimWorld, entrance: Dictionary, work: Dictionary) -> String:
	if not on(w) or String(work.get("template", "")) != C4.STATION:
		return ""
	var st: Dictionary = state(w).stations.get(int(entrance.id), {})
	if st.is_empty():
		return ""
	if st.has("build"):
		return "A train is being made up here."
	if int(st.home) >= 0 or int(st.visitor) >= 0:
		return "A train belongs here or is expected: send it to another station first."
	if String(state(w).lifts.get(int(entrance.id), {}).get("state", "idle")) != "idle":
		return "The freight lift is in use."
	return ""


static func on_filled(w: SimWorld, entrance: Dictionary, work: Dictionary) -> void:
	if on(w) and String(work.get("template", "")) == C4.STATION:
		_drop_station(w, int(entrance.id))
		var rec: Dictionary = w.sys_state.network13.bunkers.get(int(entrance.id), {})
		rec.shafts = (rec.get("shafts", []) as Array).filter(func(s): return String(s.name) != String(C4.SHAFT.name))


static func _drop_station(w: SimWorld, bunker: int) -> void:
	state(w).stations.erase(bunker)
	var lift: Dictionary = state(w).lifts.get(bunker, {})
	free_bays(w, lift, int(lift.get("run", -1)))   # wrecked while it goes down: nobody comes for the bays it held
	state(w).lifts.erase(bunker)


# ---------------------------------------------------------------- hub (LOG-04): a whole floor
static func hub_error(w: SimWorld, bunker: int, floor_id: int) -> String:
	var entrance := entrance_of(w, bunker)
	var floor := U._floor(entrance, floor_id)
	if floor.is_empty():
		return "Select an excavated floor."
	var err := _stage_error(w, int(entrance.owner), C4.STAGE)
	if err != "":
		return err
	if floor.has("room"):
		return "A hub needs a whole floor: this one already has a room."
	for other in entrance.understrike_floors:
		if other.get("room", {}).get("type", "") == C4.HUB:
			return "This bunker already has a hub."
	if floor.has("raid") or not U.sector_operational(floor):
		return "Secure this sector first: it is raided, held or damaged."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	if not (floor.get("vehicles", []) as Array).is_empty() or Floor11.reserved_bays(floor) > 0:
		return "Move the vehicles off this floor first: a hub has no parking."
	if Works.unfinished(floor).size() > 0:
		return "Let crews finish digging on this floor first."
	var types := SimWorld.FullFloor13.FloorTypes13
	err = types.clash(types.TYPES, types.bunker_view(w, entrance), Floor11.floor_index(entrance, floor_id), C4.HUB)
	return err if err != "" else SimWorld.Network13.Stock13.can_spend_at(w, entrance, C4.HUB_FLOOR.cost)


static func _start_hub(w: SimWorld, bunker: int, floor_id: int) -> void:
	var entrance := entrance_of(w, bunker)
	if not SimWorld.Network13.Stock13.spend_at(w, entrance, C4.HUB_FLOOR.cost, "rail13_hub"):
		return
	U._floor(entrance, floor_id).room = {"id": w._new_id(), "type": C4.HUB, "remaining_ticks": 1 if SimWorld.Construction.instant(w) else int(C4.HUB_FLOOR.ticks)}
	U._track(w, entrance)   # Understrike11 counts the fitting down, with power, as for any room
	w.emit("Rail13HubStarted", {"owners": [int(entrance.owner)], "building_id": bunker, "floor_id": floor_id})


## Tests and the practice builder.
static func build_hub_now(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	floor.room = {"id": w._new_id(), "type": C4.HUB, "remaining_ticks": 0}
	_finish_hub(w, entrance, floor)


static func _finish_hub(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	floor.room.full13 = C4.HUB
	state(w).hubs[int(entrance.id)] = {"bunker": int(entrance.id), "floor_id": int(floor.id), "owner": int(entrance.owner)}
	w.emit("Rail13HubBuilt", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": int(floor.id)})


## Hub floors whose fitting has run out are opened; one whose floor was cleared is forgotten. Once a second, over bunker records only.
static func _tick_hubs(w: SimWorld) -> void:
	for id in sorted(w.sys_state.network13.bunkers):
		var entrance := entrance_of(w, int(id))
		for floor in entrance.get("understrike_floors", []):
			var room: Dictionary = floor.get("room", {})
			if room.get("type", "") == C4.HUB and int(room.get("remaining_ticks", 0)) == 0 and not room.has("full13") and SimWorld.Network13.plays(w, int(entrance.owner)):
				_finish_hub(w, entrance, floor)
	for id in sorted(state(w).hubs):
		var floor := U._floor(entrance_of(w, int(id)), int(state(w).hubs[id].floor_id)) if w.entities.has(int(id)) else {}
		if floor.get("room", {}).get("type", "") != C4.HUB:
			state(w).hubs.erase(id)


# ---------------------------------------------------------------- tick and hooks
static func tick(w: SimWorld) -> void:
	var st := state(w)
	for id in sorted(st.tracks):
		_tick_track(w, st.tracks[id])
	if w.tick % C4.RETRY_TICKS == 0:
		_tick_hubs(w)
	Trains13.tick(w)
	for id in sorted(st.lifts):
		Lift13.tick(w, st.lifts[id])


## Links13.cut: the track under a cave-in goes with the road; a collapse takes its whole span.
static func on_link_cut(w: SimWorld, link: Dictionary, at: int) -> void:
	if not on(w):
		return
	var half := int(Content13.rule("COLLAPSE_SPAN")) / 2 if String(link.state) == "collapsed" else 0
	var last := int(link.length) - 1
	cut_track(w, int(link.id), range(clampi(at, 0, last) - half, clampi(at, 0, last) + half + 1), String(link.get("cut", {}).get("cause", "cave_in")))


## Links13._tick_severed: a link with a train in it stays until the train has backed out.
static func in_link(w: SimWorld, link_id: int) -> bool:
	if not on(w):
		return false
	for id in state(w).trains:
		if int(state(w).trains[id].lk) == link_id:
			return true
	return false


## Links13._lose: the link is gone, its track and every train still in it with it.
static func on_link_lost(w: SimWorld, link_id: int) -> void:
	if not on(w):
		return
	for id in sorted(state(w).trains):
		if state(w).trains.has(id) and int(state(w).trains[id].lk) == link_id:
			Trains13.destroy(w, int(id), -1, "Both ends of its tunnel were destroyed.")
	state(w).tracks.erase(link_id)


## Network13.on_entrance_destroyed, before the portals and floors go.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	if not on(w):
		return
	var id := int(entrance.id)
	Trains13.on_bunker_lost(w, entrance, killer)
	Lift13.on_bunker_lost(w, entrance, killer)
	_drop_station(w, id)
	state(w).hubs.erase(id)


## Units inside trains and freight lifts, by id of the train or bunker: [{unit, at}].
static func riders(w: SimWorld) -> Array:
	var out: Array = []
	if not on(w):
		return out
	for id in sorted(state(w).trains):
		if String(state(w).trains[id].get("kind", "")) == "maglev":   # slice 9: vehicles and soldiers
			for unit in Trains13.vehicles_of(state(w).trains[id]):
				out.append({"unit": unit, "at": "train:%d" % int(id)})
			continue
		for c in state(w).trains[id].cars:
			if not (c.vehicle as Dictionary).is_empty():
				out.append({"unit": c.vehicle, "at": "train:%d" % int(id)})
	for id in sorted(state(w).lifts):
		for unit in state(w).lifts[id].units:
			out.append({"unit": unit, "at": "freight lift:%d" % int(id)})
	out.append_array(SimWorld.Network13.Maglev13.riders(w))   # slice 9: in the terminals
	return out


static func rider_units(w: SimWorld) -> Array:
	return riders(w).map(func(r): return r.unit)


## Stock13._cargoes: goods in freight cars are part of the ledger (invariant L).
static func cargoes(w: SimWorld) -> Array:
	var out: Array = []
	if on(w):
		for id in sorted(state(w).trains):
			var goods := Trains13.goods_of(state(w).trains[id])
			if not goods.is_empty():
				out.append({"owner": int(state(w).trains[id].owner), "goods": goods})
	return out


## Network13.count_check: bays held for trains and lifts, added to the trips' own ({floor id: bays}).
static func add_holds(w: SimWorld, by_floor: Dictionary) -> void:
	if not on(w):
		return
	for part in ["trains", "lifts"]:
		for id in sorted(state(w)[part]):
			var hold: Dictionary = state(w)[part][id].get("reserve", {})
			if not hold.is_empty():
				by_floor[int(hold.floor_id)] = int(by_floor.get(int(hold.floor_id), 0)) + int(hold.bays)
	SimWorld.Network13.Maglev13.Yard13.add_holds(w, by_floor)   # slice 9: for vehicles that drive through a hall


## Bays held on a floor for a train or lift (`key`: an id of its own, never a trip's).
static func hold_bays(w: SimWorld, who: Dictionary, key: int, bunker: int, floor_id: int, bays: int) -> void:
	free_bays(w, who, key)
	var floor := U._floor(entrance_of(w, bunker), floor_id)
	if bays <= 0 or floor.is_empty():
		return
	if not floor.has("net13_reserved"):
		floor.net13_reserved = {}
	floor.net13_reserved[key] = bays
	who.reserve = {"entrance": bunker, "floor_id": floor_id, "bays": bays}


static func free_bays(w: SimWorld, who: Dictionary, key: int) -> void:
	var hold: Dictionary = who.get("reserve", {})
	who.erase("reserve")
	if hold.is_empty() or not w.entities.has(int(hold.entrance)):
		return
	var floor := U._floor(entrance_of(w, int(hold.entrance)), int(hold.floor_id))
	if floor.has("net13_reserved"):
		floor.net13_reserved.erase(key)
		if (floor.net13_reserved as Dictionary).is_empty():
			floor.erase("net13_reserved")


## A vehicle comes onto a station's floor at `at` and drives to a bay of its own. Its hold shrinks by the bays it takes.
static func set_down(w: SimWorld, who: Dictionary, key: int, bunker: int, floor: Dictionary, unit: Dictionary, at: Vector2) -> void:
	var hold: Dictionary = who.get("reserve", {})
	if not hold.is_empty():
		hold_bays(w, who, key, bunker, int(hold.floor_id), int(hold.bays) - bays_of(unit))
	var entrance := entrance_of(w, bunker)
	unit.erase("uorder")
	unit.ufp = at
	unit.ufloor = int(floor.id)
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	var trips := SimWorld.Network13.Trips13
	trips._park_order(int(floor.id), unit, trips._park_spot(entrance, floor, unit, w))
	U._track(w, entrance)


## A vehicle leaves its floor for a train or lift.
static func lift_off(floor: Dictionary, unit: Dictionary) -> void:
	floor.vehicles.erase(unit)
	if int(floor.get("room", {}).get("priority_vehicle", -1)) == int(unit.id):
		floor.room.erase("priority_vehicle")
	for key in ["uorder", "ufp", "ufloor", Trains13.BOARD_KEY]:
		unit.erase(key)


static func bays_of(unit: Dictionary) -> int:
	return int(Content.unit(String(unit.def)).get("understrike_bays", 1))


static func unit_name(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


## Nobody already stands where a vehicle is to be set down.
static func point_clear(floor: Dictionary, at: Vector2, gap := 2.2) -> bool:
	for unit in floor.get("vehicles", []):
		if unit.has("ufp") and int(unit.get("ufloor", floor.id)) == int(floor.id) and (unit.ufp as Vector2).distance_to(at) < gap:
			return false
	return true


# ---------------------------------------------------------------- read side (pure)
## Button texts: "" when the order would be taken (lay_error and hub_error above).
static func train_error(w: SimWorld, bunker: int, cars: Variant) -> String:
	return Trains13.make_error(w, bunker, cars)


static func order_error(w: SimWorld, cmd: Dictionary) -> String:
	return Trains13.order_error(w, cmd)


static func lift_error(w: SimWorld, bunker: int, vehicle_ids: Variant, to: Variant) -> String:
	return Lift13.lift_error(w, bunker, vehicle_ids, to)


## Everything the Rail screens show for side fid; {} for a side without the network.
static func page(w: SimWorld, fid: int) -> Dictionary:
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return {}
	var st := state(w)
	var out := {"tracks": [], "stations": [], "hubs": [], "trains": [], "lifts": []}
	for id in sorted(w.sys_state.network13.links):
		var link: Dictionary = w.sys_state.network13.links[id]
		if int(link.get("owner", fid)) != fid:
			continue
		var ends := _ends(w, link)
		var track: Dictionary = st.tracks.get(id, {})
		var bunker: int = ends[0] if ends[0] >= 0 and holder(w, ends[0]) == fid else ends[1]
		out.tracks.append({"link_id": int(id), "a_name": name_of(w, ends[0]), "b_name": name_of(w, ends[1]), "kind": String(track.get("kind", "")),
			"done": int(track.get("done", 0)), "length": int(link.length), "cut": (track.get("cut", []) as Array).size(), "laying": bool(track.get("laying", false)),
			"reason": String(track.get("pause", "")), "train": int(track.get("lock", -1)), "lay_error": lay_error(w, fid, int(id), bunker)})
	for id in sorted(st.stations):
		if int(st.stations[id].owner) == fid:
			var row: Dictionary = st.stations[id].duplicate(true)
			row.name = name_of(w, int(id))
			row.reason = station_shut(w, st.stations[id])
			out.stations.append(row)
	for id in sorted(st.hubs):
		if int(st.hubs[id].owner) == fid:
			out.hubs.append({"bunker": int(id), "name": name_of(w, int(id)), "floor_id": int(st.hubs[id].floor_id), "open": hub_open(w, int(id)), "standing": standing(w, int(id))})
	for id in sorted(st.trains):
		if int(st.trains[id].owner) == fid and String(st.trains[id].get("kind", "")) != "maglev":   # those are Maglev13.page's
			out.trains.append(Trains13.row(w, st.trains[id]))
	for id in sorted(st.lifts):
		if int(st.lifts[id].owner) == fid:
			out.lifts.append(Lift13.row(w, st.lifts[id]))
	return out


## DEF-04: every rail asset of side fid with the surface cells above it, so a raider's choice can be cut down to what its side has found.
static func assets(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var st := state(w)
	for id in sorted(st.tracks):
		if int(st.tracks[id].owner) == fid:
			out.append({"what": "track", "id": int(id), "link_id": int(id), "cells": w.sys_state.network13.links.get(id, {}).get("route", [])})
	for part in [["station", "stations"], ["hub", "hubs"]]:
		for id in sorted(st[part[1]]):
			if int(st[part[1]][id].owner) == fid:
				out.append({"what": part[0], "id": int(id), "bunker": int(id), "cells": [entrance_of(w, int(id)).get("cell")]})
	for id in sorted(st.trains):
		var t: Dictionary = st.trains[id]
		if int(t.owner) == fid:
			out.append({"what": "train", "id": int(id), "link_id": int(t.lk), "bunker": int(t.at), "cells": [Trains13.cell_of(w, t)]})
	if SimWorld.Network13.Maglev13.on(w):
		out.append_array(SimWorld.Network13.Maglev13.MagAttacks13.assets(w, fid))   # slice 9: throats, power line, substation, terminal
	return out


# ---------------------------------------------------------------- books
## Broken rail rules in plain words, [] when all is well (joined into Network13.count_check).
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	var st := state(w)
	var at_home := {}
	for id in sorted(st.trains):
		var t: Dictionary = st.trains[id]
		if (int(t.lk) >= 0) == (int(t.at) >= 0):
			errors.append("Train %d is in link %d and at bunker %d." % [int(id), int(t.lk), int(t.at)])
		if int(t.lk) >= 0 and int(st.tracks.get(int(t.lk), {}).get("lock", -1)) != int(id):
			errors.append("Train %d is in link %d without its lock." % [int(id), int(t.lk)])
		if int(t.home) >= 0 and String(t.get("kind", "")) != "maglev":   # a terminal keeps more than one train: MagTrains13.check
			if at_home.has(int(t.home)):
				errors.append("Two trains call station %d home." % int(t.home))
			at_home[int(t.home)] = int(id)
			if int(st.stations.get(int(t.home), {}).get("home", -1)) != int(id):
				errors.append("Station %d does not know its train %d." % [int(t.home), int(id)])
		for c in t.cars:
			if Trains13.total(c.goods) > int(C4.car(String(c.type)).get("goods", 0)) or (not (c.vehicle as Dictionary).is_empty() and String(c.type) != "vehicle"):
				errors.append("Train %d has an overfull %s." % [int(id), String(c.type)])
	for id in sorted(st.tracks):
		var lock := int(st.tracks[id].lock)
		if lock >= 0 and not st.trains.has(lock):
			errors.append("Link %d is locked by train %d, which is gone." % [int(id), lock])
	for id in sorted(st.stations):
		for part in ["home", "visitor"]:
			if int(st.stations[id][part]) >= 0 and not st.trains.has(int(st.stations[id][part])):
				errors.append("Station %d keeps a berth for train %d, which is gone." % [int(id), int(st.stations[id][part])])
		var t: Dictionary = st.trains.get(int(st.stations[id].visitor), {})
		if not t.is_empty() and not (int(t.at) == int(id) and String(t.berth) == "visitor") and not [int(t.book), int(t.from_visit), int(t.get("book_to", -1))].has(int(id)):
			errors.append("Station %d keeps its visitors' track for train %d, which does not come." % [int(id), int(t.id)])
	return errors
