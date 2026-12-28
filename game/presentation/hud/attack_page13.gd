extends RefCounted
## G13 slice 4 DEF-02, DEF-04: attacks on the railway, as the player sees them. The rows and the card of an attack (what the raiders do, how long the place
## stands, what can be done), and ONE alert line for each attack: a cut track, a looted or lost train and a stopped lift of the same raid are told in
## the raid's own line. Reads only; the player is never told what the enemy has found (Raids13 D13), only what its raids have shown.

const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Attacks13 = preload("res://sim/systems/attacks13.gd")
const Command13 = preload("res://sim/systems/command13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const HIDDEN_LINK := "Trains and track crews in this link can be heard from the surface."
const HIDDEN_NODE := {true: "The enemy has found it: its raiders have been on this floor.", false: "The enemy has not found it: only raiders on this floor can."}


static func who(w: SimWorld, by: int) -> String:
	return NetworkPage13._force(w, by)


static func _machine(w: SimWorld, by: int) -> bool:
	return String(w.factions.get(by, {}).get("faction_def", "")) == "machine"


static func node_word(hub: bool) -> String:
	return "transport hub" if hub else "rail station"


## The raiders on a station's or hub's floor: {by, holds (they hold it with the doors open), left (ticks until it is wrecked, -1)}, or {}.
static func node_raid(w: SimWorld, rec: Dictionary) -> Dictionary:
	var floor: Dictionary = Rail13.station_floor(w, rec)
	var by := int(floor.get("raid", {}).get("owner", floor.get("occupied_by", -1)))
	if floor.is_empty() or by < 0 or by == int(rec.owner):
		return {}
	var held: Dictionary = floor.get("held13", {})
	return {"by": by, "floor": floor, "occupied": floor.has("occupied_by"), "holds": not held.is_empty(),
		"left": maxi(0, Attacks13.WRECK_TICKS - (w.tick - int(held.since))) if not held.is_empty() else -1}


## Every attack on the side's railway: {view: raid_link | raid_station | raid_hub, id}. Links by id, then stations, then hubs.
static func attacks(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	var raids: Dictionary = w.sys_state.network13.get("link_raids", {})
	for id in RailPage13.links(w, fid):
		if raids.has(id):
			out.append({"view": "raid_link", "id": int(id)})
	for part in ["stations", "hubs"]:
		for b in Rail13.sorted(w.sys_state.rail13[part]):
			var rec: Dictionary = w.sys_state.rail13[part][b]
			if int(rec.owner) == fid and not node_raid(w, rec).is_empty():
				out.append({"view": "raid_hub" if part == "hubs" else "raid_station", "id": int(b)})
	return out


static func rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for a in attacks(w, fid):
		var id := int(a.id)
		var title := "Attack: Track %s" % RailPage13.short(RailPage13.link_words(w, id)) if a.view == "raid_link" \
			else "Attack: %s %s" % ["Hub" if a.view == "raid_hub" else "Station", RailPage13.short(Rail13.name_of(w, id))]
		var words: String = _link_lines(w, fid, id)[0] if a.view == "raid_link" else _node_lines(w, a.view == "raid_hub", id)[0]
		out.append(RailPage13._b(title, "what to do", words, {"go": {"view": a.view, "id": id, "page": 0}}))
	return out


## Own trains standing or running in a link, by id.
static func trains_in(w: SimWorld, fid: int, link_id: int) -> Array:
	var trains: Dictionary = w.sys_state.rail13.trains
	return Rail13.sorted(trains).filter(func(t): return int(trains[t].lk) == link_id and int(trains[t].owner) == fid)


## Own trains at a station or in a hub whose way leads through this link and that can still be called back, by id.
static func trains_before(w: SimWorld, fid: int, link_id: int) -> Array:
	var trains: Dictionary = w.sys_state.rail13.trains
	return Rail13.sorted(trains).filter(func(i):
		var t: Dictionary = trains[i]
		return int(t.lk) < 0 and int(t.owner) == fid and Trains13.order_error(w, {"issuer": fid, "train_id": int(i), "order": "recall"}) == "" \
			and _way_on(w, t).any(func(l): return int(l) == link_id))


## The links a standing train still has to pass for its job: to where the load waits, and with it to where it goes.
static func _way_on(w: SimWorld, t: Dictionary) -> Array:
	var Trips13 = SimWorld.Network13.Trips13
	var out: Array = Trips13.find_route(w, int(t.at), Trains13._target(t), String(t.kind))
	return out + Trips13.find_route(w, int(t.job.from), int(t.job.to), String(t.kind)) if String(t.leg) == "source" else out


static func _trains_words(w: SimWorld, ids: Array) -> String:
	return ", ".join(ids.map(func(t): return String(w.sys_state.rail13.trains[t].name)))


static func _link_lines(w: SimWorld, fid: int, id: int) -> Array:
	var link: Dictionary = w.sys_state.network13.links[id]
	var rec: Dictionary = w.sys_state.network13.get("link_raids", {}).get(id, {})
	if rec.is_empty():
		return ["The raiders have left."]
	var out: Array = ["%s: %d of them, at tile %d of %d" % [who(w, int(rec.owner)), int(rec.strength), int(rec.cell), int(link.length)]]
	out.append("The lining holds, but they break the track" if bool(link.get("lined", false)) else "The link is not lined: they can bring it down")
	var info := RailPage13.track_info(w, id)
	if int(info.cut) > 0:
		out.append("Track cut at %d tile%s" % [int(info.cut), "" if int(info.cut) == 1 else "s"])
	var ids := trains_in(w, fid, id)
	if not ids.is_empty():
		out.append("In the link: %s. A train that stands beside them is %s" % [_trains_words(w, ids), "destroyed" if _machine(w, int(rec.owner)) else "looted"])
	return out


static func _node_lines(w: SimWorld, hub: bool, b: int) -> Array:
	var rec: Dictionary = w.sys_state.rail13["hubs" if hub else "stations"][b]
	var raid := node_raid(w, rec)
	if raid.is_empty():
		return ["The raiders have left."]
	var at: String = Rail13.floor_name(w, b, int(rec.floor_id))
	if not raid.occupied:
		return ["%s attack the floor of this %s (%s)" % [who(w, raid.by), node_word(hub), at]]
	if not raid.holds:
		return ["%s hold %s; the shut blast doors keep them out of the %s" % [who(w, raid.by), at, node_word(hub)]]
	var out: Array = ["%s hold the %s on %s" % [who(w, raid.by), node_word(hub), at], "They wreck it in %s unless you drive them out or shut the doors" % RailPage13.secs(int(raid.left))]
	if not hub and w.sys_state.rail13.lifts.has(b):
		out.append("The freight lift is jammed")
	var ids: Array = Attacks13._trains_at(w, b, hub)
	if not ids.is_empty():
		out.append("%s stand%s there and will be %s" % [_trains_words(w, ids), "s" if ids.size() == 1 else "", "destroyed" if _machine(w, raid.by) else "looted"])
	return out


## The card of one attack, {} when there is nothing of that id.
static func card(w: SimWorld, fid: int, view: String, id: int) -> Dictionary:
	if view == "raid_link":
		return _link_card(w, fid, id) if w.sys_state.network13.links.has(id) else {}
	var hub := view == "raid_hub"
	return _node_card(w, fid, id, hub) if w.sys_state.rail13["hubs" if hub else "stations"].has(id) else {}


static func _link_card(w: SimWorld, fid: int, id: int) -> Dictionary:
	var link: Dictionary = w.sys_state.network13.links[id]
	var rec: Dictionary = w.sys_state.network13.get("link_raids", {}).get(id, {})
	var out: Array = []
	if not rec.is_empty():
		var route: Array = link.route
		out.append(RailPage13._b("Show on Map", "send troops there", "Goes to the surface above the raiders. Three of them make a raid: with fewer left it ends.",
			{"map": Vector2(route[clampi(int(rec.cell), 0, route.size() - 1)]) + Vector2(0.5, 0.5)}))
	for t in trains_in(w, fid, id).slice(0, 2):   # in the tunnel a train can stop and go on, never turn back: Recall is for the ones that still stand before it
		var held := bool(w.sys_state.rail13.trains[t].hold)
		out.append(RailPage13._b("%s %s" % ["Go" if held else "Hold", w.sys_state.rail13.trains[t].name], "free · at once", "It goes on with its work." if held else "It stops where it is, clear of the raiders if it is not yet there. In the tunnel it cannot be called back.",
			{"cmd": {"type": "rail13_order", "train_id": int(t), "order": "go" if held else "hold"}}))
	for t in trains_before(w, fid, id).slice(0, 2):
		out.append(RailPage13._b("Recall %s" % w.sys_state.rail13.trains[t].name, "free · it stays out", "It does not go into this link: it comes home, its goods go back to where they came from.", {"cmd": {"type": "rail13_order", "train_id": int(t), "order": "recall"}}))
	if not bool(link.get("lined", false)):
		out.append(RailPage13._b("Line the Link", "on the Network page", "A lined link does not collapse. A borer with a lining kit does it.", {"page": "network"}))
	out.append(RailPage13._b("Track", "relay what is cut", "The track in this link.", RailPage13._go("track", id)))
	return {"title": "ATTACK  ·  %s" % RailPage13.link_words(w, id), "lines": _link_lines(w, fid, id), "buttons": out}


static func _node_card(w: SimWorld, _fid: int, b: int, hub: bool) -> Dictionary:
	var rec: Dictionary = w.sys_state.rail13["hubs" if hub else "stations"][b]
	var floor: Dictionary = Rail13.station_floor(w, rec)
	var place := {"building_id": b, "floor_id": int(floor.get("id", -1))}
	var out: Array = [RailPage13._b("Show the Floor", Rail13.floor_name(w, b, int(rec.floor_id)), "Goes to that floor.", {"floor": [b, int(rec.floor_id)]})]
	var shut: bool = Floor11.locked(floor)
	out.append(RailPage13._b("Open Blast Doors" if shut else "Shut Blast Doors", "free · at once", "Shut doors keep raiders out of the %s. Nothing passes them, your own neither." % node_word(hub), {"cmd": place.merged({"type": "understrike_lockdown"})}))
	out.append(RailPage13._b("Secure Sector", "free · soldiers on this floor", "The infantry on this floor drive the raiders out.", {"cmd": place.merged({"type": "understrike_secure_sector"})}))
	var post := Command13.page(w, b)
	if not post.is_empty() and not post.orders.send.on:
		out.append(RailPage13._b("Send Reaction Force", "standing order · free", "The command post sends the reaction force to the raided floor.", {"cmd": {"type": "command13_set", "bunker_id": b, "order": "send", "on": true}}))
	for t in Attacks13._trains_at(w, b, hub).slice(0, 2):
		var train: Dictionary = w.sys_state.rail13.trains[t]
		out.append(RailPage13._b(String(train.name), RailPage13.first_line(RailPage13.train_words(w, train)), "Send it away.", RailPage13._go("train", int(t))))
	out.append(RailPage13._b("Hub" if hub else "Station", "", "Its own card.", RailPage13._go("hub" if hub else "station", b)))
	return {"title": "ATTACK  ·  %s, %s" % [Rail13.name_of(w, b), "hub" if hub else "station"], "lines": _node_lines(w, hub, b), "buttons": out}


## The line on a track, station or hub card: under attack (first), else what is known of its being found (DEF-04).
static func note(w: SimWorld, kind: String, id: int) -> String:
	if kind == "track":
		return "RAIDERS ARE AT THIS LINK" if w.sys_state.network13.get("link_raids", {}).has(id) else HIDDEN_LINK
	var rec: Dictionary = w.sys_state.rail13["hubs" if kind == "hub" else "stations"].get(id, {})
	if not node_raid(w, rec).is_empty():
		return "RAIDERS ARE ON THIS FLOOR"
	return HIDDEN_NODE[found(w, int(rec.owner), id)]


static func found(w: SimWorld, owner: int, bunker: int) -> bool:
	return Rail13.sorted(w.factions).any(func(f): return int(f) != owner and not w.is_ally(int(f), owner) and Attacks13.found_bunker(w, int(f), bunker))


## The button of a track, station or hub card that leads to its attack, [] when there is none.
static func button(w: SimWorld, kind: String, id: int) -> Array:
	var there: bool = w.sys_state.network13.get("link_raids", {}).has(id) if kind == "track" else not node_raid(w, w.sys_state.rail13["hubs" if kind == "hub" else "stations"].get(id, {})).is_empty()
	return [RailPage13._b("Under Attack", "what to do", "What the raiders do here and what you can do.", RailPage13._go("raid_link" if kind == "track" else "raid_" + kind, id))] if there else []


## What a button of these cards does that is neither an order nor another card. True when it was one.
static func act(hud, b: Dictionary) -> bool:
	var sw = hud._bunker_switch()
	if b.has("map"):
		if sw != null and hud.bunker.active:
			sw.leave()
		hud.mv.center_camera_on(b.map)
		return true
	if b.has("floor"):
		if sw != null:
			sw.jump_to(int(b.floor[0]), int(b.floor[1]))
		hud.bunker.set_page(hud, "floor")
		return true
	if b.has("page"):
		hud.bunker.set_page(hud, String(b.page))
		return true
	return false


# ---------------------------------------------------------------- one alert line for each attack
static var _tale := {}                 # alert key -> {since, cut, lost: [names], looted: [names], text}
static var _tale_world: WeakRef = null
static var _tale_tick := 0


static func _sync(w: SimWorld) -> void:   # another match or a load, as NetworkPage13's trip names (B-120)
	if _tale_world == null or _tale_world.get_ref() != w or int(w.tick) < _tale_tick:
		_tale = {}
		_tale_world = weakref(w)
	_tale_tick = int(w.tick)


static func _told(key: String, since: int) -> Dictionary:
	if int(_tale.get(key, {}).get("since", -1)) != since:
		_tale[key] = {"since": since, "cut": false, "lost": [], "looted": []}
	return _tale[key]


static func _harm(tale: Dictionary) -> String:
	var parts: Array = []
	if bool(tale.cut):
		parts.append("track cut")
	if not (tale.looted as Array).is_empty():
		parts.append("%s looted" % ", ".join(tale.looted))
	if not (tale.lost as Array).is_empty():
		parts.append("%s destroyed" % ", ".join(tale.lost))
	return "" if parts.is_empty() else " Lost so far: %s." % "; ".join(parts)


static func _link_line(w: SimWorld, fid: int, id: int, tale: Dictionary) -> Dictionary:
	var rec: Dictionary = w.sys_state.network13.link_raids[id]
	var link: Dictionary = w.sys_state.network13.links[id]
	var held := trains_in(w, fid, id).size() + NetworkPage13._carriers_in(w.sys_state.network13, id, fid)
	return {"key": "raid:%d" % id, "color": "red", "building_id": -1, "floor_id": -1, "text": "%s attack the link %s at tile %d.%s%s Next: Rail tab, or send troops there%s." % [who(w, int(rec.owner)), RailPage13.link_words(w, id), int(rec.cell),
		_harm(tale), " %d in the link." % held if held > 0 else "", "" if bool(link.get("lined", false)) else ", or line the link"]}


static func _node_line(w: SimWorld, b: int, hub: bool, by: int, floor_id: int, tale: Dictionary) -> Dictionary:
	return {"key": node_key(b, floor_id), "color": "red", "building_id": b, "floor_id": floor_id, "text": "%s · %s: %s hold the %s.%s Next: shut the blast doors or drive them out  (Space: view)" % [Rail13.name_of(w, b),
		_deep(w, b, floor_id), who(w, by), node_word(hub), _harm(tale)]}


static func _deep(w: SimWorld, b: int, floor_id: int) -> String:
	return "B%d" % (Floor11.floor_index(w.entities.get(b, {}), floor_id) + 1)


static func node_key(b: int, floor_id: int) -> String:
	return "node:%d:%d" % [b, floor_id]


## The key of a G11 raid line (raid detected, occupied, secured) on a floor with a station or hub: the attack on it is told in the same line. "" elsewhere.
static func floor_key(w: SimWorld, ev: Dictionary) -> String:
	if not Rail13.on(w):
		return ""
	var b := int(ev.get("building_id", -1))
	for part in ["stations", "hubs"]:
		if int(w.sys_state.rail13[part].get(b, {}).get("floor_id", -2)) == int(ev.get("floor_id", -1)):
			return node_key(b, int(ev.floor_id))
	return ""


static func _raid_of(w: SimWorld, ev: Dictionary) -> Dictionary:
	var by := int(ev.get("by", -1))
	var train: Dictionary = w.sys_state.rail13.trains.get(int(ev.get("train_id", -1)), {})
	var link := int(ev.get("link_id", train.get("lk", -1)))
	if w.sys_state.network13.get("link_raids", {}).has(link):
		return {"link": link}
	var b := int(ev.get("building_id", train.get("at", -1)))
	for part in ["stations", "hubs"]:
		var rec: Dictionary = w.sys_state.rail13[part].get(b, {})
		if link < 0 and not rec.is_empty():
			var raid := node_raid(w, rec)
			if not raid.is_empty() and raid.holds and (by < 0 or by == int(raid.by)):
				return {"node": b, "hub": part == "hubs", "raid": raid}
	return {}


## The line for an event that belongs to an attack: {} when it does not (the caller's own line stands), {drop_event: true} when it is told already.
static func alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	if not Rail13.on(w) or not (ev.get("owners", []) as Array).has(fid):
		return {}
	_sync(w)
	var type := String(ev.type)
	if type == "Rail13NodeWrecked":
		var lost: Array = _tale.get(node_key(int(ev.building_id), int(ev.floor_id)), {}).get("lost", [])
		return {"key": node_key(int(ev.building_id), int(ev.floor_id)), "color": "red", "building_id": int(ev.building_id), "floor_id": int(ev.floor_id),
			"text": "%s: %s wrecked the %s.%s It has to be built again." % [ev.name, who(w, int(ev.by)), node_word(bool(ev.hub)), " %s went with it." % ", ".join(lost) if not lost.is_empty() else ""]}
	if not type in ["Network13LinkRaided", "Rail13TrackCut", "Rail13TrainLooted", "Rail13TrainLost", "Rail13TrainHeld", "Rail13LiftStopped", "Rail13NodeHeld"]:
		return {}
	var at := _raid_of(w, ev)
	if at.is_empty():
		return {}
	var tale := _told("raid:%d" % int(at.link), int(w.sys_state.network13.link_raids[int(at.link)].since)) if at.has("link") \
		else _told(node_key(int(at.node), int(at.raid.floor.id)), int(at.raid.floor.held13.since))
	var name := String(ev.get("name", w.sys_state.rail13.trains.get(int(ev.get("train_id", -1)), {}).get("name", "A train")))
	match type:
		"Rail13TrackCut":
			tale.cut = true
		"Rail13TrainLooted":
			if not tale.looted.has(name):
				tale.looted.append(name)
		"Rail13TrainLost":
			if not tale.lost.has(name):
				tale.lost.append(name)
			tale.looted.erase(name)
		"Rail13TrainHeld", "Rail13LiftStopped":
			return {"drop_event": true}   # its own card says it; the attack is told already
	return _link_line(w, fid, int(at.link), tale) if at.has("link") else _node_line(w, int(at.node), bool(at.hub), int(at.raid.by), int(at.raid.floor.id), tale)


## True for a failed shipment whose train is reported lost in the same events: the train's line tells it.
static func told_elsewhere(ev: Dictionary, events: Array) -> bool:
	return String(ev.type) == "Network13ShipmentFailed" and events.any(func(o): return String(o.get("type", "")) == "Rail13TrainLost" and o.reason == ev.reason and o.goods_lost == ev.goods_lost)
