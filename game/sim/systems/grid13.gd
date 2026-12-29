extends RefCounted
## G13 slice 9 LOG-05i, one grid over the bunkers a maglev line joins (docs/g13/POWER_GRID.md; the sharing itself: grid_plan13). sys_state.grid13 exists only when
## cfg.grid13 is set:
##   bunkers {id: {owner, share, reserve (percent of its battery), out, bat (of `out` from the battery), in, from {donor: n}, by {class: n of `in`}, short {class: n}, told, turn}}
##   lines {link id: {a, b (bunkers), owner, on, live, cool_until (-1: warm), warm, pay [a's cooling row, b's], flow (+ from the lower bunker id to the higher), moved}}
## Once a second, before anybody is fed (Power13.tick): look() sees which lines are cold, Power13.read() what each bunker has and wants, step() shares what is spare; then
## each bunker feeds itself as ever, with what came in or without what went out. No line: nothing changes.
## Own needs first: a bunker that lacks anything, or draws on its own battery, gives nothing; emergency generators are never shared; what comes in never charges a battery.
## A line needs a whole track and two working substations, and it must be cold: 60 seconds of cooling, half of it paid at each end as life support. One end is enough to
## keep it cold, or a bunker without any power could never be joined again.
## Events, for the owner only: Grid13LineDown and Grid13LineUp {cause, building_id, links, reason} (one a cause, however many links), Grid13Import, Grid13Export, Grid13Short.

const C3 = preload("res://sim/systems/content13_s3.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const GridPlan13 = preload("res://sim/systems/grid_plan13.gd")

const KEY := "grid13"
const NOT_ON := "The shared grid is not on in this match."
const NOT_VALID := "This order is not valid."
const RESERVE_RANGE := "The reserve is 0 to 100 percent of the battery."
const ONLY_MAGLEV := "Only a maglev link carries a power line."
const NOT_DAMAGED := "The substation is not damaged."
const ON_THE_WAY := "Crews are already on their way to it."
const NO_COOLING := "No power to cool the maglev line at this end."
const BACK := " Once it works again the line cools for %d seconds and comes back by itself."
const SHAPES := {
	"grid13_set": [{"building_id": "num"}, {"share": "flag", "reserve": "num"}],
	"grid13_line": [{"link_id": "num", "on": "flag"}, {}],
	"grid13_repair": [{"building_id": "num"}, {}],
}
const WARM_STEPS := 5     # PROVISIONAL: seconds without any cooling before a line trips; no anchor
const TELL_STEPS := 3     # PROVISIONAL: seconds a change must last before the player is told: a short dip raises no alert
const MEND := 10          # PROVISIONAL: substation hp a second by the crews that are there anyway: 60 seconds for a wreck, as the cool-down
const MEND_ORDERED := 30  # PROVISIONAL: with every crew sent to it (grid13_repair)


static func _mag() -> GDScript:
	return SimWorld.Network13.Maglev13


static func _name(w: SimWorld, bunker: int) -> String:
	return SimWorld.Network13.Rail13.name_of(w, bunker)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _none() -> Dictionary:
	return {"life": 0, "defense": 0, "production": 0}


static func _sum(d: Dictionary) -> int:
	return int(d.life) + int(d.defense) + int(d.production)


## new_match, after power13's setup.
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("grid13", false)) and w.sys_state.has("network13") and w.sys_state.has("power13"):
		w.sys_state[KEY] = {"ver": 1, "bunkers": {}, "lines": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## A bunker's record, made when it is first needed, and anew for a new owner.
static func _rec(w: SimWorld, id: int) -> Dictionary:
	var all: Dictionary = w.sys_state[KEY].bunkers
	var fid: int = SimWorld.Network13.Rail13.holder(w, id)
	if not all.has(id) or int(all[id].owner) != fid:
		all[id] = {"owner": fid, "share": true, "reserve": C3.DEFENSE_RESERVE_PCT, "out": 0, "bat": 0, "in": 0, "from": {}, "by": _none(), "short": _none(), "told": "", "turn": 0}
	return all[id]


static func _line(w: SimWorld, track: Dictionary) -> Dictionary:
	var all: Dictionary = w.sys_state[KEY].lines
	var id := int(track.link)
	if not all.has(id):
		all[id] = {"a": int(track.a), "b": int(track.b), "owner": int(track.owner), "on": true, "live": false, "cool_until": -1, "warm": 0, "pay": [{}, {}], "flow": 0, "moved": 0}
	return all[id]


# ---------------------------------------------------------------- orders
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return NOT_ON
	var err: String = _mag().shape_error(cmd, SHAPES)
	if err != "":
		return err
	var fid := int(cmd.get("issuer", -1))
	var bunker := _bunker_of(w, cmd)
	err = SimWorld.Network13.common_error(w, {"issuer": fid, "building_id": bunker})
	if err != "":
		return err
	if int(w.factions[fid].get("stage", 0)) < C9.STAGE:
		return C9.NEEDS_STAGE
	if String(cmd.type) == "grid13_line":
		return line_error(w, fid, int(cmd.link_id))
	if not _has_terminal(w, bunker, fid):
		return _mag().BUILD_FIRST
	if String(cmd.type) == "grid13_set" and _mag().held(w, _mag().terminal(w, bunker)) != "":
		return _mag().held(w, _mag().terminal(w, bunker))
	return set_error(cmd) if String(cmd.type) == "grid13_set" else repair_error(w, bunker)


## A terminal this side built: a captured one does nothing for the captor.
static func _has_terminal(w: SimWorld, bunker: int, fid: int) -> bool:
	return int(_mag().terminal(w, bunker).get("owner", -1)) == fid


static func set_error(cmd: Dictionary) -> String:
	if not cmd.has("share") and not cmd.has("reserve"):
		return NOT_VALID
	if cmd.has("reserve") and not (float(cmd.reserve) >= 0.0 and float(cmd.reserve) <= 100.0):   # so written that "not a number" is refused too
		return RESERVE_RANGE
	return ""


## The same words for a link without a maglev, one that is not there and one of another side: an order must not find out which.
static func line_error(w: SimWorld, fid: int, link_id: int) -> String:
	var track: Dictionary = w.sys_state.get("rail13", {}).get("tracks", {}).get(link_id, {})
	return "" if not track.is_empty() and _mag().is_maglev(track) and int(track.owner) == fid else ONLY_MAGLEV


static func repair_error(w: SimWorld, bunker: int) -> String:
	var sub: Dictionary = _mag().terminal(w, bunker).get("sub", {})
	if sub.is_empty() or int(sub.hp) >= C9.SUB_HP and not sub.has("wreck"):
		return NOT_DAMAGED
	return ON_THE_WAY if sub.has("crew") else ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	match String(cmd.type):
		"grid13_set":
			var rec := _rec(w, int(cmd.building_id))
			rec.share = bool(cmd.get("share", rec.share))
			rec.reserve = int(cmd.get("reserve", rec.reserve))
		"grid13_line":
			_line(w, w.sys_state.rail13.tracks[int(cmd.link_id)]).on = bool(cmd.on)
		"grid13_repair":
			_mag().terminal(w, int(cmd.building_id)).sub.crew = true


static func _bunker_of(w: SimWorld, cmd: Dictionary) -> int:
	return _mag()._bunker_of(w, cmd) if w.sys_state.has("rail13") else int(cmd.get("building_id", -1))


# ---------------------------------------------------------------- substations and lines
## "" or why the substation of this terminal carries nothing. Wrecked: until it is whole again.
static func sub_error(w: SimWorld, T: Dictionary) -> String:
	var sub: Dictionary = T.get("sub", {})
	if int(sub.get("hp", 0)) <= 0 or sub.has("wreck"):
		return "%s substation is wrecked." % _name(w, int(T.bunker))
	if int(sub.get("trip_until", 0)) > w.tick:
		return "%s substation has tripped." % _name(w, int(T.bunker))
	return "" if bool(sub.get("on", true)) else "%s substation is switched off." % _name(w, int(T.bunker))


## Once a second a terminal: crews mend its substation by themselves, not under the eyes of raiders. look() calls it; with grid13 off whoever damages it does.
static func mend(w: SimWorld, T: Dictionary) -> void:
	var sub: Dictionary = T.sub
	if int(sub.hp) >= C9.SUB_HP and not sub.has("wreck"):
		return
	if int(sub.hp) <= 0:
		sub.wreck = true
	var floor: Dictionary = _mag().floor_of(w, T)
	if floor.is_empty() or floor.has("raid") or floor.has("occupied_by") or int(T.held_by) >= 0 or SimWorld.Network13.Rail13.holder(w, int(T.bunker)) != int(T.owner):
		return
	sub.hp = mini(C9.SUB_HP, maxi(0, int(sub.hp)) + (MEND_ORDERED if sub.has("crew") else MEND))
	if int(sub.hp) >= C9.SUB_HP:
		sub.erase("wreck")
		sub.erase("crew")


static func _between(w: SimWorld, line: Dictionary) -> String:   # a line or its track
	return "%s - %s" % [_name(w, int(line.a)), _name(w, int(line.b))]


## Why this line cannot carry anything, {} when it can (cold or not): {code, at (the bunker, or the link), text}. `ends`: what was found at a bunker in this call of look().
static func fault(w: SimWorld, track: Dictionary, ends := {}) -> Dictionary:
	var id := int(track.link)
	var link: Dictionary = w.sys_state.network13.links.get(id, {})
	if String(link.get("state", "")) != "open":
		return {"code": "tunnel", "at": id, "text": "the tunnel %s is blocked." % _between(w, track)}
	if not (track.cut as Array).is_empty() or not (track.get("line", {}).get("cut", []) as Array).is_empty():
		return {"code": "cut", "at": id, "text": "the line %s is cut." % _between(w, track)}
	if int(track.done) < int(track.length):
		return {"code": "laying", "at": id, "text": "the line %s is not finished." % _between(w, track)}
	for bunker in [mini(int(track.a), int(track.b)), maxi(int(track.a), int(track.b))]:
		if not ends.has(bunker):
			ends[bunker] = _end_fault(w, bunker, int(track.owner))
		if not (ends[bunker] as Dictionary).is_empty():
			return ends[bunker]
	return {}


static func _end_fault(w: SimWorld, bunker: int, owner: int) -> Dictionary:  
	var T: Dictionary = _mag().terminal(w, bunker)
	var err := "" if T.is_empty() else sub_error(w, T)
	if err != "":
		return {"code": "substation", "at": bunker, "text": err}
	err = _mag().shut(w, T) if T.is_empty() or int(T.owner) == owner else "%s is in enemy hands." % _name(w, bunker)
	return {} if err == "" else {"code": "terminal", "at": bunker, "text": err}


## Power13.tick, first: which lines are cold now. What was not paid for in the last second stands in `pay` as cut13.
static func look(w: SimWorld) -> void:
	var told := {}   # "Grid13LineDown:cause:place" -> event
	var lines: Dictionary = w.sys_state[KEY].lines
	var tracks: Dictionary = w.sys_state.get("rail13", {}).get("tracks", {})
	if _mag().on(w):
		for id in _sorted(_mag().state(w).terminals):
			mend(w, _mag().state(w).terminals[id])
	for id in _sorted(lines):
		var l: Dictionary = lines[id]
		var track: Dictionary = tracks.get(id, {})
		if track.is_empty() or not _mag().is_maglev(track):
			if bool(l.live) and not w.sys_state.network13.links.has(id):   # taken up by order: nothing to tell
				_tell_line(told, "Grid13LineDown", l, int(id), _gone(w, l, int(id)))
			lines.erase(id)
	var ends := {}   # owner -> {bunker: what is wrong there}
	for id in _sorted(tracks):
		if _mag().is_maglev(tracks[id]):
			if not ends.has(int(tracks[id].owner)):
				ends[int(tracks[id].owner)] = {}
			_look_line(w, _line(w, tracks[id]), int(id), fault(w, tracks[id], ends[int(tracks[id].owner)]), told)
	for key in told:
		w.emit(String(key).get_slice(":", 0), told[key])


static func _gone(w: SimWorld, l: Dictionary, id: int) -> Dictionary:
	for bunker in [int(l.a), int(l.b)]:
		if not w.entities.has(bunker):
			return {"code": "lost", "at": bunker, "text": "a bunker was lost. The others share without it."}
	return {"code": "lost", "at": id, "text": "the tunnel %s is lost." % _between(w, l)}


static func _look_line(w: SimWorld, l: Dictionary, id: int, why: Dictionary, told: Dictionary) -> void:
	var paid: bool = (l.pay as Array).any(func(p): return not p.has("cut13"))
	for p in l.pay:
		p.erase("cut13")
	if not why.is_empty() or not bool(l.on):
		if bool(l.live) and bool(l.on) and String(why.code) != "laying":   # switched off, or taken up and laid anew, by order: nothing to tell
			_tell_line(told, "Grid13LineDown", l, id, why)
		_warm(l, -1)
	elif int(l.cool_until) < 0:
		l.cool_until = w.tick + int(C9.GRID.cool_down)
	elif paid:
		l.warm = 0
		if not bool(l.live) and w.tick >= int(l.cool_until):
			l.live = true
			_tell_line(told, "Grid13LineUp", l, id, {"code": "cold", "at": -1, "text": _between(w, l) + "."})
	elif bool(l.live) and int(l.warm) + 1 < WARM_STEPS:
		l.warm += 1
	else:
		if bool(l.live):
			_tell_line(told, "Grid13LineDown", l, id, {"code": "cooling", "at": id, "text": "no power to cool the line %s at either end." % _between(w, l)})
		_warm(l, w.tick + int(C9.GRID.cool_down))   # begins anew, and again every second until somebody pays


static func _warm(l: Dictionary, until: int) -> void:
	l.live = false
	l.warm = 0
	l.cool_until = until


## One event for one cause: a wrecked substation takes down every link of its terminal at once.
static func _tell_line(told: Dictionary, type: String, l: Dictionary, id: int, why: Dictionary) -> void:
	var key := "%s:%s:%d:%d" % [type, why.code, int(why.at), int(l.owner)]
	if not told.has(key):
		var at_bunker := String(why.code) in ["substation", "terminal"]
		var text := ("Grid link up: " if type == "Grid13LineUp" else "Grid link down: ") + String(why.text)
		if type == "Grid13LineDown" and String(why.code) != "lost":
			text += BACK % (int(C9.GRID.cool_down) / C3.GRID_TICKS)
		told[key] = {"owners": [int(l.owner)], "building_id": int(why.at) if at_bunker else mini(int(l.a), int(l.b)), "cause": String(why.code), "links": [], "reason": text}
	told[key].links.append(id)
	if type == "Grid13LineUp" and told[key].links.size() > 1:
		told[key].reason = "%d grid links up." % told[key].links.size()


# ---------------------------------------------------------------- sharing
## Power13.read: what this bunker pays for the cooling of its lines, cold ones and those cooling down: rows of Power13.consumers. A row that goes without marks `ref`.
static func power_rows(w: SimWorld, entrance: Dictionary) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var id := int(entrance.id)
	var lines: Dictionary = w.sys_state[KEY].lines
	for lid in _sorted(lines):
		var l: Dictionary = lines[lid]
		if int(l.cool_until) >= 0 and id in [int(l.a), int(l.b)]:
			var end := 0 if id == int(l.a) else 1
			out.append({"cls": "life", "load": int(C9.GRID.cooling[end]), "type": "grid line", "floor_id": -1, "floor": 0, "ref": l.pay[end]})
	return out


## Power13.tick, after look() and before the bunkers' own steps. reads {bunker id: Power13.read()}, in ascending order: every bunker that has a grid.
static func step(w: SimWorld, reads: Dictionary) -> void:
	var S: Dictionary = w.sys_state[KEY]
	for id in _sorted(S.bunkers):
		if not reads.has(id):
			S.bunkers.erase(id)
	var rows: Array = []
	for id in reads:
		rows.append(row_of(int(id), reads[id], _rec(w, int(id))))
	var live: Array = []
	var joined := {}
	for id in _sorted(S.lines):
		var l: Dictionary = S.lines[id]
		if bool(l.live) and reads.has(int(l.a)) and reads.has(int(l.b)):
			live.append({"id": int(id), "a": int(l.a), "b": int(l.b), "limit": int(C9.GRID.limit)})
			joined[int(l.a)] = true
			joined[int(l.b)] = true
	var r: Dictionary = GridPlan13.share(rows, live, int(C9.GRID.turn))
	for id in _sorted(S.lines):
		S.lines[id].flow = int(r.line_flow.get(int(id), 0))
		S.lines[id].moved += absi(int(S.lines[id].flow))
	for id in reads:
		var rec: Dictionary = S.bunkers[id]
		rec.out = int(r.sent[id])
		rec.bat = int(r.from_battery[id])
		rec["in"] = int(r.got[id])
		rec.from = {}
		for donor in _sorted(r.from[id]):
			rec.from[int(donor)] = int(r.from[id][donor])
		for c in C3.CLASSES:
			rec.by[c] = int(r.by_class[id][c])
			rec.short[c] = int(r.short[id][c])
		_tell(w, int(id), rec, joined.has(id))


## One bunker for GridPlan13.share, after it has fed itself the way Power13._step will: life support may empty its battery, defense may not go below the reserve that
## power13 keeps for life support, production gets nothing from it. So `need` is what it lacks, `make` and `battery` what it can spare.
static func row_of(id: int, own: Dictionary, rec: Dictionary) -> Dictionary:
	var avail := int(own.avail)
	var store := int(own.store)
	var lack := _none()
	var drawn := 0
	for c in C3.CLASSES:
		var want := int(own.want[c])
		var fed := mini(want, avail)
		avail -= fed
		var battery := store if c == "life" else (maxi(0, store - int(own.reserve)) if c == "defense" else 0)
		var more := mini(battery, want - fed)
		store -= more
		drawn += more
		lack[c] = want - fed - more
	var row := {"id": id, "need": lack, "make": 0, "battery": 0, "reserve": 0, "rate": int(C9.GRID.battery)}
	if _sum(lack) == 0 and bool(rec.share):
		var kept := keep(int(own.store_max), int(rec.reserve))
		if int(own.backup) == 0:   # what a generator makes too much stays here
			row.make = avail - clampi(kept - store, 0, mini(avail, C3.CHARGE_MAX))
		if drawn == 0:             # it lives on its battery: the charge is not spare, or its own defense would go dark a minute later
			row.battery = maxi(0, store - kept)
	return row


## Units of its battery a bunker never gives away.
static func keep(store_max: int, percent: int) -> int:
	return mini(store_max, maxi(int(C9.GRID.reserve), store_max * percent / 100))


## What Power13._step adds and takes for this bunker in this second: {by {class: n}, out, bat}.
static func result(w: SimWorld, id: int) -> Dictionary:
	return w.sys_state[KEY].bunkers.get(id, {})


## Power13.sources, for the page: what the grid gives this bunker.
static func sources(w: SimWorld, entrance: Dictionary) -> Array:
	var got := int(result(w, int(entrance.id)).get("in", 0))
	return [{"id": "grid", "backup": false, "output": got}] if got > 0 else []


## A change that has lasted is told once.
static func _tell(w: SimWorld, id: int, rec: Dictionary, joined: bool) -> void:
	var now := ""
	if joined:
		now = "Short" if _sum(rec.short) > 0 else "Import" if int(rec["in"]) > 0 else "Export" if int(rec.out) > 0 else ""
	if now == String(rec.told):
		rec.turn = 0
		return
	rec.turn += 1
	if int(rec.turn) < TELL_STEPS:
		return
	rec.told = now
	rec.turn = 0
	if now != "":
		w.emit("Grid13" + now, {"owners": [SimWorld.Network13.Rail13.holder(w, id)], "building_id": id, "name": _name(w, id), "from": rec.from.keys(),
			"n": int(rec.out) if now == "Export" else int(rec["in"]), "short": _sum(rec.short), "reason": "%s: %s" % [_name(w, id), _flow_words(w, rec)]})


# ---------------------------------------------------------------- books
## Broken rules of the grid in plain words, [] when all is well. The numbers are those of the last shared second.
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	var S: Dictionary = w.sys_state[KEY]
	var net := {}
	var sent := 0
	var got := 0
	for id in _sorted(S.bunkers):
		var rec: Dictionary = S.bunkers[id]
		sent += int(rec.out)
		got += int(rec["in"])
		net[int(id)] = int(rec.out) - int(rec["in"])
		var from := 0
		for donor in rec.from:
			from += int(rec.from[donor])
		if from != int(rec["in"]) or _sum(rec.by) != int(rec["in"]):
			errors.append("Bunker %d gets %d units of shared power: %d by donor, %d by class." % [int(id), int(rec["in"]), from, _sum(rec.by)])
		if int(rec.out) > 0 and (int(rec["in"]) > 0 or _sum(rec.short) > 0):
			errors.append("Bunker %d shares power though it is short itself." % int(id))
		if int(rec.out) < 0 or int(rec["in"]) < 0 or int(rec.bat) < 0 or int(rec.bat) > mini(int(rec.out), int(C9.GRID.battery)):
			errors.append("Bunker %d shares %d units, %d of them out of its battery." % [int(id), int(rec.out), int(rec.bat)])
	if sent != got:
		errors.append("The shared grid sends %d units and delivers %d." % [sent, got])
	for id in _sorted(S.lines):
		var l: Dictionary = S.lines[id]
		if absi(int(l.flow)) > int(C9.GRID.limit) or int(l.flow) != 0 and not bool(l.live):
			errors.append("Power line %d carries %d units." % [int(id), int(l.flow)])
		var low := mini(int(l.a), int(l.b))
		var high := maxi(int(l.a), int(l.b))
		net[low] = int(net.get(low, 0)) - int(l.flow)
		net[high] = int(net.get(high, 0)) + int(l.flow)
	for id in net:
		if int(net[id]) != 0:
			errors.append("Bunker %d: %d units of shared power do not add up with its lines." % [int(id), int(net[id])])
	return errors


# ---------------------------------------------------------------- read side
static func _flow_words(w: SimWorld, rec: Dictionary) -> String:
	var lack := _sum(rec.short)
	if int(rec["in"]) > 0:
		return "Importing %d from %s%s" % [int(rec["in"]), ", ".join(rec.from.keys().map(func(id): return _name(w, int(id)))), ", still %d short." % lack if lack > 0 else "."]
	if int(rec.out) > 0:
		return "Sharing %d." % int(rec.out)
	return "No bunker on its grid has power to spare: %d short." % lack if lack > 0 else ""


## The one line under a bunker's power, "" when there is nothing to say.
static func words(w: SimWorld, id: int) -> String:
	var rec := result(w, id)
	if rec.is_empty():
		return ""
	if int(rec["in"]) > 0 or int(rec.out) > 0:
		return _flow_words(w, rec)
	var joined := false
	var down := ""
	for lid in _sorted(w.sys_state[KEY].lines):
		var l: Dictionary = w.sys_state[KEY].lines[lid]
		if not id in [int(l.a), int(l.b)] or int(l.owner) != int(rec.owner):   # a captured bunker says nothing of the lines it had
			continue
		joined = joined or bool(l.live)
		var why := line_row(w, int(lid))
		if down == "" and String(why.state) in ["down", "cooling"] and String(why.cause) != "laying":
			down = "Grid link down: " + String(why.reason)
	return down if down != "" else _flow_words(w, rec) if joined else ""


## A power line for the pages: state "live", "cooling", "down" or "off"; left: seconds until it is cold.
static func line_row(w: SimWorld, id: int) -> Dictionary:
	var l: Dictionary = w.sys_state[KEY].lines[id]
	var track: Dictionary = w.sys_state.rail13.tracks.get(id, {})
	var why := {"code": "lost", "at": id, "text": "the line is gone."} if track.is_empty() else fault(w, track)
	var out := {"link_id": id, "a": int(l.a), "b": int(l.b), "a_name": _name(w, int(l.a)), "b_name": _name(w, int(l.b)), "on": bool(l.on), "state": "live", "cause": "", "reason": "", "left": 0,
		"flow": absi(int(l.flow)), "from": -1, "to": -1, "limit": int(C9.GRID.limit), "moved": int(l.moved)}
	if int(l.flow) != 0:
		out.from = mini(int(l.a), int(l.b)) if int(l.flow) > 0 else maxi(int(l.a), int(l.b))
		out.to = maxi(int(l.a), int(l.b)) if int(l.flow) > 0 else mini(int(l.a), int(l.b))
	if not bool(l.on):
		out.merge({"state": "off", "cause": "off", "reason": "The line is switched off."}, true)
	elif not why.is_empty():
		out.merge({"state": "down", "cause": why.code, "reason": why.text}, true)
	elif not bool(l.live):
		var left := int(C9.GRID.cool_down) if int(l.cool_until) < 0 else maxi(0, int(l.cool_until) - w.tick)
		out.left = (left + C3.GRID_TICKS - 1) / C3.GRID_TICKS
		out.merge({"state": "cooling", "cause": "cooling", "reason": "the line is cooling down, %d seconds to go." % int(out.left)}, true)
	return out


## What the grid page shows for side fid, {} for a side without it. Fresh rows.
static func page(w: SimWorld, fid: int) -> Dictionary:
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return {}
	var S: Dictionary = w.sys_state[KEY]
	var out := {"bunkers": [], "lines": []}
	for id in _sorted(S.bunkers):
		if SimWorld.Network13.Rail13.holder(w, int(id)) != fid:
			continue
		var rec: Dictionary = S.bunkers[id]
		var own: Dictionary = SimWorld.Power13.record(w, int(id))
		var T: Dictionary = _mag().terminal(w, int(id)) if _has_terminal(w, int(id), fid) else {}
		var classes := {}
		for c in C3.CLASSES:   # "10 of 30": units, where power13 switches whole rooms
			var want := int(own.get("want", {}).get(c, 0))
			classes[c] = {"want": want, "has": maxi(0, want - int(rec.short[c])), "import": int(rec.by[c])}
		out.bunkers.append({"bunker": int(id), "name": _name(w, int(id)), "share": bool(rec.share), "reserve": int(rec.reserve), "keep": keep(int(own.get("store_max", 0)), int(rec.reserve)),
			"store": int(own.get("store", 0)), "store_max": int(own.get("store_max", 0)), "out": int(rec.out), "from_battery": int(rec.bat), "in": int(rec["in"]), "from": rec.from.duplicate(),
			"classes": classes, "short": _sum(rec.short), "words": words(w, int(id)), "terminal": not T.is_empty(), "sub_hp": int(T.get("sub", {}).get("hp", 0)), "sub_max": C9.SUB_HP,
			"sub_reason": sub_error(w, T) if not T.is_empty() else "", "repair_error": repair_error(w, int(id)) if not T.is_empty() else String(_mag().BUILD_FIRST)})
	for id in _sorted(S.lines):
		if int(S.lines[id].owner) == fid:
			out.lines.append(line_row(w, int(id)))
	return out
