extends RefCounted
## G13 slice 9 LOG-05h, raids and damage on throats, power line, substation and terminal (job S7): DEF-02 and DEF-04 for the maglev.
## From above (Raids13, only on a link the side has found): the first charge takes the power line, the next the trough, and raiders who stay near an end of the link wreck the
## throat it runs into. On the terminal's floor: raiders who hold it (sealed doors keep them out) loot or destroy the trains that stand there, wreck substation and switches in
## 30 seconds and the terminal in two minutes. Nothing changes hands.
## A cut stops the trains of that link, a wrecked throat those of every link through it, a wrecked substation all that hangs on the terminal. Crews mend all of it without an order.
## State: T.hp, T.held_by, T.sub; only while they are needed T.hold {by, since, last}, T.hurt {"W"|"E": {hp, wreck?}}, T.found {side: tick}; track.line {hp, cut, done} and, after a cut,
## line.back (the tick the crews set out) and line.work (ticks at this tile). Events, for the owner: Mag13Lost {what, parts, reason}, Mag13Mended {what, reason}, Mag13Trip.
## `quiet` in an event: Grid13LineDown tells the same cause, no second alert.
## The shared files call every function here. Maglev13.lose_terminal ends a terminal.

const U = preload("res://sim/systems/understrike11.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const KINDS := ["throat", "line", "substation", "terminal"]
const SIDES := {"W": "west", "E": "east"}
const SCAN := 20             # Attacks13.SCAN
const HOLD_DAMAGE := 20      # PROVISIONAL, each SCAN: the terminal's 2400 hp last as long as a rail station (Attacks13.WRECK_TICKS)
const THROAT_HP := 600       # PROVISIONAL: as the substation
const THROAT_CELLS := 2      # PROVISIONAL: Attacks13.REACH, from the end of the link
const MEND := 10             # PROVISIONAL: Grid13.MEND, each SCAN: a wreck takes a minute
const TRIP_TICKS := 200      # PROVISIONAL: ten seconds after the last hit a substation that still stands switches itself on again
const CREW_TICKS := 1200     # PROVISIONAL: a minute after the last charge crews go into the tunnel, as long as a substation takes


static func _net() -> GDScript:
	return SimWorld.Network13


static func _name(w: SimWorld, bunker: int) -> String:
	return _net().Rail13.name_of(w, bunker)


# ---------------------------------------------------------------- what works
## Maglev13.shut, last: "" or why a damaged terminal does not work.
static func shut(w: SimWorld, T: Dictionary) -> String:
	return SimWorld.Network13.Grid13.sub_error(w, T)


## "" or why this throat lets nobody through. Wrecked: until it is whole again.
static func throat_error(w: SimWorld, T: Dictionary, side: String) -> String:
	return "the %s throat of %s is wrecked" % [SIDES[side], _name(w, int(T.bunker))] if (T.get("hurt", {}).get(side, {}) as Dictionary).has("wreck") else ""


## "" or why no train runs on this laid maglev track: the trough, the power line beside it, the throats at its ends.
static func line_error(w: SimWorld, track: Dictionary) -> String:
	if not (track.cut as Array).is_empty():
		return "the track is cut"
	if not (track.line.cut as Array).is_empty():
		return "the power line is cut"
	for i in 2:
		var T: Dictionary = _net().Maglev13.terminal(w, int(track.b) if i == 1 else int(track.a))
		var why := "" if T.is_empty() else throat_error(w, T, String(track.side[i]))
		if why != "":
			return why
	return ""


## Tiles no train runs over: trough or power line gone.
static func cuts(track: Dictionary) -> Array:
	return track.cut + track.line.cut


## MagTrains13.way_error when no way is open: the first fault on the shortest way there would be. "" = no laid track leads there.
static func fault_between(w: SimWorld, from: int, to: int) -> String:
	var tracks: Dictionary = w.sys_state.rail13.tracks
	var ids: Array = _net().Rail13.sorted(tracks).filter(func(id): return _net().Maglev13.is_maglev(tracks[id]) and int(tracks[id].done) >= int(tracks[id].length))
	var by := {from: -1}         # bunker -> the link it is reached by
	var next: Array = [from]
	while not next.is_empty() and not by.has(to):
		var here := int(next.pop_front())
		for id in ids:
			for ends in [[int(tracks[id].a), int(tracks[id].b)], [int(tracks[id].b), int(tracks[id].a)]]:
				if ends[0] == here and not by.has(ends[1]):
					by[ends[1]] = int(id)
					next.append(ends[1])
	if not by.has(to):
		return ""
	var found := ""
	var at := to
	while at != from:            # from the goal back: the last one found is the first on the way
		var track: Dictionary = tracks[by[at]]
		var why: String = _net().Maglev13.shut(w, _net().Maglev13.terminal(w, at)).trim_suffix(".")
		found = why if why != "" else found
		if not _net().Links13.usable(w, w.sys_state.network13.links.get(by[at], {})):
			found = "the tunnel is not open"
		why = line_error(w, track)
		found = "the line is cut" if why == "the track is cut" else why if why != "" else found
		at = int(track.b) if int(track.a) == at else int(track.a)
	return found if found != "" else "the line is cut"


# ---------------------------------------------------------------- who has found what (DEF-04)
## True when side fid has found this bunker's terminal: it raids or raided the floor it stands on.
static func found(w: SimWorld, fid: int, bunker: int) -> bool:
	return (_net().Maglev13.terminal(w, bunker).get("found", {}) as Dictionary).has(fid)


## Attacks13.targets: may side fid aim at this row of a terminal? A throat is also found with a link that runs into it.
static func knows(w: SimWorld, fid: int, row: Dictionary) -> bool:
	if found(w, fid, int(row.bunker)):
		return true
	return String(row.what) == "throat" and _links_at(w, int(row.bunker), String(row.side)).any(func(id): return _net().Raids13.seen(w, fid, id))


## Maglev links that end in this terminal, in this throat or ("") in any.
static func _links_at(w: SimWorld, bunker: int, side := "") -> Array:
	var tracks: Dictionary = w.sys_state.rail13.tracks
	return _net().Rail13.sorted(tracks).filter(func(id):
		var at: String = _net().Maglev13.throat(tracks[id], bunker) if _net().Maglev13.is_maglev(tracks[id]) else ""
		return at != "" and side in ["", at])


## Raiders on the terminal's floor see it, and the links that leave it.
static func _find(w: SimWorld, T: Dictionary, by: int) -> void:
	if not T.has("found"):
		T.found = {}
	if not T.found.has(by):
		T.found[by] = w.tick
	for id in _links_at(w, int(T.bunker)):
		if not _net().Raids13.seen(w, by, int(id)):
			_net().Raids13._mark_seen(w, by, int(id))


## Rail13.assets: what a raider may aim at beside tracks and trains, rows {what (KINDS), id, link_id or bunker, cells}. Attacks13.targets cuts them down to what the raider found.
static func assets(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	var tracks: Dictionary = w.sys_state.rail13.tracks
	for id in _net().Rail13.sorted(tracks):
		if int(tracks[id].owner) == fid and _net().Maglev13.is_maglev(tracks[id]):
			out.append({"what": "line", "id": int(id), "link_id": int(id), "cells": w.sys_state.network13.links.get(id, {}).get("route", [])})
	var terminals: Dictionary = _net().Maglev13.state(w).terminals
	for id in _net().Rail13.sorted(terminals):
		if int(terminals[id].owner) == fid:
			var row := {"id": int(id), "bunker": int(id), "cells": [_net().Rail13.entrance_of(w, int(id)).get("cell")]}
			for side in ["W", "E"]:
				out.append({"what": "throat", "side": side}.merged(row))
			for what in ["substation", "terminal"]:
				out.append({"what": what}.merged(row))
	return out


# ---------------------------------------------------------------- charges on a link (Raids13)
## Attacks13.hit_track, a charge at this cell of a lined link: true when this link carries a maglev, which then takes it. Power line, trough, throat, in this order.
static func hit_line(w: SimWorld, link: Dictionary, rec: Dictionary) -> bool:
	var id := int(link.id)
	var track: Dictionary = w.sys_state.rail13.tracks.get(id, {})
	if track.is_empty() or not _net().Maglev13.is_maglev(track):
		return false
	var last := int(track.length) - 1
	var tile := clampi(int(rec.cell), 0, last)                     # a route has one cell more than its track has tiles
	var amount: int = _net().Attacks13.VOLLEY * int(rec.strength)
	if track.line.has("back"):
		track.line.back = w.tick + CREW_TICKS                      # no crew comes while they are at it
	if tile >= int(track.done):
		return true                                                # nothing is laid here yet
	if not (track.line.cut as Array).has(tile):
		cut_line(w, id, tile, amount, int(rec.owner))
	elif not (track.cut as Array).has(tile):
		_net().Rail13.damage_track(w, id, tile, amount, int(rec.owner))
	elif mini(tile, last - tile) < THROAT_CELLS:
		var end := 0 if tile <= last - tile else 1
		var T: Dictionary = _net().Maglev13.terminal(w, int(track.b) if end == 1 else int(track.a))
		if not T.is_empty() and _hurt_throat(T, String(track.side[end]), amount):
			_tell(w, T, ["throat"], [String(track.side[end])], int(rec.owner))
	return true


## Entry point: `amount` damage to the power line at one tile. True when this hit cut it. (The trough: Rail13.damage_track and cut_track.)
static func cut_line(w: SimWorld, link_id: int, tile: int, amount: int, by := -1) -> bool:
	var track: Dictionary = w.sys_state.rail13.tracks.get(link_id, {})
	if track.is_empty() or not _net().Maglev13.is_maglev(track) or amount <= 0 or tile < 0 or tile >= int(track.line.done) or (track.line.cut as Array).has(tile):
		return false
	var hp: int = C9.LINE_HP
	for i in range((track.line.hp as Array).size() - 1, -1, -1):
		if int(track.line.hp[i][0]) == tile:
			hp = int(track.line.hp[i][1])
			track.line.hp.remove_at(i)
	hp -= amount
	if hp > 0:
		track.line.hp.append([tile, hp])
		track.line.hp.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		return false
	var quiet := grid_tells(w, [link_id])
	track.line.cut.append(tile)
	track.line.cut.sort()
	track.line.back = w.tick + CREW_TICKS
	w.emit("Mag13Lost", {"owners": [int(track.owner)], "what": "line", "parts": ["line"], "link_id": link_id, "tile": tile, "building_id": int(track.a), "by": by, "quiet": quiet,
		"reason": "The power line %s is cut: no train runs there. Crews go in a minute after the last charge." % _net().Rail13.line_name(w, track)})
	return true


## Rail13.cut_track on a maglev track: these tiles are gone. The power line beside them stands until something here cuts it. Crews relay them by themselves.
static func on_cut(w: SimWorld, track: Dictionary, _tiles: Array, _by: int) -> void:
	track.line.back = w.tick + CREW_TICKS


## Grid13LineDown will tell the owner of these links within a second: they are cold now, and one alert is enough.
static func grid_tells(w: SimWorld, links: Array) -> bool:
	return SimWorld.Network13.Grid13.on(w) and links.any(func(id): return bool(w.sys_state.grid13.lines.get(int(id), {}).get("live", false)))


# ---------------------------------------------------------------- crews in the tunnels
## Rail13._lay_step: "" or why no gang works in this link now.
static func gang_error(w: SimWorld, track: Dictionary) -> String:
	return "Paused: raiders are at this link." if (w.sys_state.network13.get("link_raids", {}) as Dictionary).has(int(track.link)) else ""


## Maglev13.tick: a minute after the last charge the track gang goes back to a cut trough by itself, and the power line is spliced, a tile in the time of a tile of track. The cable is
## in the price of the track; the trough costs its ore again.
static func tick(w: SimWorld) -> void:
	var tracks: Dictionary = w.sys_state.rail13.tracks
	for id in _net().Rail13.sorted(tracks):
		var track: Dictionary = tracks[id]
		if not _net().Maglev13.is_maglev(track) or not track.line.has("back") and (track.cut as Array).is_empty() and (track.line.cut as Array).is_empty():
			continue
		if not track.line.has("back"):                             # cut in a match saved before crews came by themselves
			track.line.back = w.tick + CREW_TICKS
		if cuts(track).is_empty():
			track.line.erase("back")
			track.line.erase("work")
			continue
		if w.tick < int(track.line.back) or gang_error(w, track) != "":
			continue
		var usable: bool = _net().Links13.usable(w, w.sys_state.network13.links.get(id, {}))
		var from := int(track.from) if usable else rescue_end(w, track)
		if from < 0:
			continue
		if not (track.cut as Array).is_empty() and (not bool(track.laying) or int(track.from) != from):
			track.laying = true
			track.from = from                                      # both ends are ours, else the link is not usable: any `from` will do
			track.pause = ""
		_splice(w, track)


## One end of this link is destroyed and a train of its owner stands in it: the bunker at the other end, from where crews mend the way home for it. -1 = no.
static func rescue_end(w: SimWorld, track: Dictionary) -> int:
	var ends: Array = [int(track.a), int(track.b)].filter(func(b): return w.entities.has(b))
	if ends.size() != 1 or _net().Rail13.holder(w, ends[0]) != int(track.owner) or not String(w.sys_state.network13.links.get(int(track.link), {}).get("state", "")) in ["open", "severed"]:
		return -1
	return ends[0] if w.sys_state.rail13.trains.values().any(func(t): return int(t.lk) == int(track.link) and int(t.owner) == int(track.owner)) else -1


static func _splice(w: SimWorld, track: Dictionary) -> void:
	var open: Array = (track.line.cut as Array).filter(func(t): return not (track.cut as Array).has(t))   # the others come back with the trough
	if open.is_empty():
		return
	track.line.work = int(track.line.get("work", 0)) + 1
	if int(track.line.work) < int(C4.kind("maglev").ticks):
		return
	track.line.work = 0
	track.line.cut.erase(open[0])
	if cuts(track).is_empty():
		_mended(w, int(track.owner), "line", int(track.a), int(track.link), "The power line %s is whole again." % _net().Rail13.line_name(w, track))


static func _mended(w: SimWorld, owner: int, what: String, bunker: int, link_id: int, reason: String) -> void:
	w.emit("Mag13Mended", {"owners": [owner], "what": what, "building_id": bunker, "link_id": link_id, "reason": reason})


# ---------------------------------------------------------------- the terminal
## The side that raids or holds the terminal's floor, -1 = nobody. Never its owner or an ally.
static func raider(w: SimWorld, T: Dictionary, floor: Dictionary) -> int:
	var by := int(floor.get("raid", {}).get("owner", floor.get("occupied_by", -1)))
	return by if by >= 0 and w.factions.has(by) and by != int(T.owner) and not w.is_ally(by, int(T.owner)) else -1


## Maglev13.tick: a raid on the terminal's floor (floor.raid, as Attacks13._node reads it), repairs, the substation's trip.
static func step(w: SimWorld, T: Dictionary) -> void:
	if w.tick % C3.GRID_TICKS == 0 and not SimWorld.Network13.Grid13.on(w):   # else Grid13.look does it
		var was: bool = T.sub.has("wreck") or int(T.sub.hp) <= 0
		SimWorld.Network13.Grid13.mend(w, T)
		if was and not T.sub.has("wreck"):
			_mended(w, int(T.owner), "substation", int(T.bunker), -1, "The substation of %s works again." % _name(w, int(T.bunker)))
	if w.tick % SCAN != int(T.bunker) % SCAN:
		return
	var floor: Dictionary = _net().Maglev13.floor_of(w, T)
	if floor.is_empty():
		return
	var by := raider(w, T, floor)
	if by >= 0:
		_find(w, T, by)
	if by < 0 or not floor.has("occupied_by") or bool(floor.get("lockdown", false)):
		if T.has("hold"):
			T.held_by = -1
			T.erase("hold")
		if not floor.has("raid") and not floor.has("occupied_by") and _net().Rail13.holder(w, int(T.bunker)) == int(T.owner):
			_mend(w, T)
		return
	T.held_by = by
	if int(T.get("hold", {}).get("by", -1)) != by:
		T.hold = {"by": by, "since": w.tick, "last": w.tick}
	if w.tick - int(T.hold.last) >= _net().Attacks13.LOOT_TICKS:
		T.hold.last = w.tick
		for id in standing(w, int(T.bunker)):
			_net().Attacks13._take(w, int(id), by)
	_held(w, T, floor, by)


## Trains that stand in a berth here: one that rolls in a throat is out of reach.
static func standing(w: SimWorld, bunker: int) -> Array:
	var trains: Dictionary = w.sys_state.rail13.trains
	return _net().Rail13.sorted(trains).filter(func(id):
		return _net().Maglev13.is_maglev(trains[id]) and int(trains[id].at) == bunker and int(trains[id].lk) < 0 and _net().Maglev13.MagTrains13._docked(trains[id]))


static func _held(w: SimWorld, T: Dictionary, floor: Dictionary, by: int) -> void:
	var parts: Array = []
	var sides: Array = []
	if hit_sub(w, T, HOLD_DAMAGE, by, false):
		parts.append("substation")
	for side in ["W", "E"]:
		if _hurt_throat(T, side, HOLD_DAMAGE):
			sides.append(side)
	if not sides.is_empty():
		parts.append("throat")
	if not parts.is_empty():
		_tell(w, T, parts, sides, by)
	for module in _net().Maglev13.MagModules13.ORDER:              # down in 30 seconds, as the substation
		_net().Maglev13.MagModules13.damage(w, T, module, HOLD_DAMAGE, by)
	T.hp = int(T.hp) - HOLD_DAMAGE
	if int(T.hp) <= 0:
		_net().Maglev13.lose_terminal(w, int(T.bunker), by, "Raiders held it for two minutes and blew it up.")
		floor.erase("room")
		U._track(w, _net().Rail13.entrance_of(w, int(T.bunker)))


## Entry point: `amount` damage to the substation. It trips, or is wrecked (true, once). `tell`: raise the event for it.
static func hit_sub(w: SimWorld, T: Dictionary, amount: int, by := -1, tell := true) -> bool:
	if amount <= 0 or int(T.sub.hp) <= 0:
		return false
	var quiet := grid_tells(w, _links_at(w, int(T.bunker)))
	var tripped := int(T.sub.trip_until) > w.tick
	T.sub.hp = maxi(0, int(T.sub.hp) - amount)
	T.sub.trip_until = w.tick + TRIP_TICKS
	if int(T.sub.hp) == 0:
		var fresh: bool = not T.sub.has("wreck")
		T.sub.wreck = true
		if fresh and tell:
			_tell(w, T, ["substation"], [], by)
		return fresh
	if tell and not tripped and not T.sub.has("wreck"):
		w.emit("Mag13Trip", {"owners": [int(T.owner)], "building_id": int(T.bunker), "by": by, "quiet": quiet, "reason": "%s substation has tripped. It switches itself on again in %d seconds." % [
			_name(w, int(T.bunker)), TRIP_TICKS / C3.GRID_TICKS]})
	return false


## True when this hit wrecked the throat.
static func _hurt_throat(T: Dictionary, side: String, amount: int) -> bool:
	if not T.has("hurt"):
		T.hurt = {}
	if not T.hurt.has(side):
		T.hurt[side] = {"hp": THROAT_HP}
	var rec: Dictionary = T.hurt[side]
	rec.hp = maxi(0, int(rec.hp) - amount)
	if int(rec.hp) > 0 or rec.has("wreck"):
		return false
	rec.wreck = true
	return true


## One event for all that was wrecked at once.
static func _tell(w: SimWorld, T: Dictionary, parts: Array, sides: Array, by: int) -> void:
	var words: Array = ["the substation"] if parts.has("substation") else []
	if not sides.is_empty():
		words.append("the %s throat%s" % [" and the ".join(sides.map(func(s): return SIDES[s])), "s" if sides.size() > 1 else ""])
	w.emit("Mag13Lost", {"owners": [int(T.owner)], "what": parts[0], "parts": parts, "sides": sides, "building_id": int(T.bunker), "floor_id": int(T.floor_id), "by": by,
		"quiet": parts == ["substation"] and grid_tells(w, _links_at(w, int(T.bunker))),
		"reason": "Raiders wrecked %s of %s. Crews mend it as soon as they are gone." % [" and ".join(words), _name(w, int(T.bunker))]})


## Each SCAN without raiders on the floor: hall and throats, all at once, as Grid13.mend does the substation.
static func _mend(w: SimWorld, T: Dictionary) -> void:
	T.hp = mini(C9.TERMINAL_HP, int(T.hp) + MEND)
	if not T.has("hurt"):
		return
	for side in ["W", "E"]:
		if not T.hurt.has(side) or _links_at(w, int(T.bunker), side).any(func(id): return gang_error(w, w.sys_state.rail13.tracks[id]) != ""):
			continue                                               # raiders are at a link that runs into it
		T.hurt[side].hp = int(T.hurt[side].hp) + MEND
		if int(T.hurt[side].hp) >= THROAT_HP:
			if T.hurt[side].has("wreck"):
				_mended(w, int(T.owner), "throat", int(T.bunker), -1, "The %s throat of %s works again." % [SIDES[side], _name(w, int(T.bunker))])
			T.hurt.erase(side)
	if T.hurt.is_empty():
		T.erase("hurt")


# ---------------------------------------------------------------- read side
## For Maglev13.page, a terminal: fresh values.
static func row(w: SimWorld, T: Dictionary) -> Dictionary:
	var out := {"held_by": int(T.held_by), "sub_hp": int(T.sub.hp), "sub_max": C9.SUB_HP, "sub_reason": SimWorld.Network13.Grid13.sub_error(w, T), "throats": {}}
	for side in ["W", "E"]:
		var why := throat_error(w, T, side)
		out.throats[side] = {"hp": int(T.get("hurt", {}).get(side, {}).get("hp", THROAT_HP)), "max_hp": THROAT_HP, "reason": "" if why == "" else why[0].to_upper() + why.substr(1) + "."}
	return out


## For Maglev13.page, a track: what is cut, why no train runs, and the seconds until crews go in (-1 = no crew is on its way).
static func track_row(w: SimWorld, track: Dictionary) -> Dictionary:
	if track.is_empty() or not _net().Maglev13.is_maglev(track):
		return {"line_cut": 0, "fault": "", "crew_in": -1}
	var left := maxi(0, int(track.line.back) - w.tick) if track.line.has("back") else -1
	return {"line_cut": (track.line.cut as Array).size(), "fault": line_error(w, track), "crew_in": -1 if left < 0 else (left + C3.GRID_TICKS - 1) / C3.GRID_TICKS}


static func check(w: SimWorld, T: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if int(T.hp) <= 0 or int(T.hp) > C9.TERMINAL_HP or int(T.sub.hp) < 0 or int(T.sub.hp) > C9.SUB_HP:
		errors.append("Terminal %d stands with %d hp, its substation with %d." % [int(T.bunker), int(T.hp), int(T.sub.hp)])
	for side in T.get("hurt", {}):
		if int(T.hurt[side].hp) < 0 or int(T.hurt[side].hp) >= THROAT_HP or int(T.hurt[side].hp) == 0 and not T.hurt[side].has("wreck"):
			errors.append("Throat %s of terminal %d has %d hp." % [side, int(T.bunker), int(T.hurt[side].hp)])
	if T.has("hold") and int(T.hold.by) != int(T.held_by):
		errors.append("Terminal %d is held by %d, its record says otherwise." % [int(T.bunker), int(T.held_by)])
	for id in _links_at(w, int(T.bunker)):
		var track: Dictionary = w.sys_state.rail13.tracks[id]
		if int(track.a) != int(T.bunker):
			continue
		var last := -1
		for tile in track.line.cut:
			if int(tile) <= last or int(tile) >= int(track.line.done):
				errors.append("The power line of link %d is cut at tile %d." % [int(id), int(tile)])
			last = int(tile)
		if not cuts(track).is_empty() and not track.line.has("back"):
			errors.append("Link %d is cut and no crew will ever come." % int(id))
	return errors
