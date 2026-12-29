extends RefCounted
## G13 slice 3 PWR-01: each bunker's own grid (generation, battery, emergency backup, loss, load), shortage order life
## support, then defense, then production (Specs/03:42). Kept to decision 23's narrow scope: automated, no cables, no orders.
## sys_state.power13 exists only when cfg.civil13 is set; without it no hook does anything. State, per bunker id:
##   {gen, load, store, store_max, backup, loss, served: {life, defense, production}, want: {same}, on, short}   integers
## A cut is a real effect: the room or wing gets `cut13`, which understrike11.room_online / wing_online read, so the thing
## stops doing its job; `on` (the base load: lifts, lights, pumps) is what bunker_has_power answers.
## The side's surface power sum is read, never changed (economy.gd). Every number is in content13_s3.gd.

const U = preload("res://sim/systems/understrike11.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const C5 = preload("res://sim/systems/content13_s5.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const KEY := "power13"


static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("civil13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## Only a Human A side runs a grid: a captured bunker goes back to the G12 rule.
static func runs(w: SimWorld, entrance: Dictionary) -> bool:
	if not on(w) or entrance.is_empty() or (entrance.get("understrike_floors", []) as Array).is_empty():
		return false
	return String(w.factions.get(int(entrance.owner), {}).get("faction_def", "")) == "human_a"


## Every tick: a new bunker is wired at once, a lost one is dropped; the grid itself steps once a second.
static func tick(w: SimWorld) -> void:
	if not on(w):
		return
	var grid: Dictionary = w.sys_state[KEY]
	for id in grid.keys():
		if not w.sys_state.network13.bunkers.has(id):
			grid.erase(id)
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var shared: bool = SimWorld.Network13.Grid13.on(w) and w.tick % C3.GRID_TICKS == 0   # slice 9: all needs are read before anybody is fed
	var due: Array = []
	for id in ids:
		var entrance: Dictionary = w.entities.get(id, {})
		if not runs(w, entrance):
			if grid.has(id):
				_clear_cuts(entrance)
				grid.erase(id)
			continue
		var new := not grid.has(id)
		if new:
			grid[id] = {"gen": 0, "load": 0, "store": store_max(entrance), "store_max": store_max(entrance), "backup": 0,
				"loss": 0, "served": _zero(), "want": _zero(), "on": true, "short": false}
		if shared:
			due.append(int(id))
		elif new or w.tick % C3.GRID_TICKS == 0:
			_step(w, entrance, grid[id])
	if shared:
		var Grid13: GDScript = SimWorld.Network13.Grid13
		var reads := {}
		Grid13.look(w)
		for id in due:
			reads[id] = read(w, w.entities[id], grid[id])
		Grid13.step(w, reads)
		for id in due:
			_step(w, w.entities[id], grid[id], reads[id], Grid13.result(w, id))


static func _zero() -> Dictionary:
	return {"life": 0, "defense": 0, "production": 0}


static func _clear_cuts(entrance: Dictionary) -> void:
	for floor in entrance.get("understrike_floors", []):
		(floor.get("room", {}) as Dictionary).erase("cut13")
		for type in floor.get("room", {}).get("addons13", {}):   # slice 6
			floor.room.addons13[type].erase("cut13")
		for work in floor.get("works", []):
			work.erase("cut13")


## A room that is finished, held, switched on and not being fitted out: it draws power (or, a Power room, gives it).
static func _live(floor: Dictionary) -> bool:
	var room: Dictionary = floor.get("room", {})
	return not room.is_empty() and U.sector_operational(floor) and int(room.get("remaining_ticks", 0)) == 0 \
		and bool(room.get("enabled", true)) and not bool(room.get("off13", false)) and not Stock13.floor_off(room) \
		and String(room.get("up13", {}).get("phase", "")) != "fit" and SimWorld.Lab13.counts(room)


static func _wings(floor: Dictionary) -> Array:
	if not U.sector_operational(floor):
		return []
	return (floor.get("works", []) as Array).filter(func(k): return String(k.get("kind", "")) == "wing" and String(k.get("state", "")) == "done")


static func power_rooms(entrance: Dictionary) -> int:
	return (entrance.get("understrike_floors", []) as Array).filter(func(f): return _live(f) and f.room.get("type") == "power").size()


static func store_max(entrance: Dictionary) -> int:
	var total: int = C3.STORE_BASE + C3.STORE_PER_POWER_ROOM * power_rooms(entrance)
	for floor in entrance.get("understrike_floors", []):
		for work in _wings(floor):
			if String(work.template) == "utility":
				total += C3.STORE_PER_UTILITY_WING
	return total


## What can feed this bunker now: [{id, backup, output}]. A list on purpose: LOG-05i adds the shared grid as one more.
static func sources(w: SimWorld, entrance: Dictionary) -> Array:
	var side := U._has_power(w, int(entrance.owner)) and not SimWorld.CoalitionDark10.blackout_power_cut(w, int(entrance.id))
	side = side and not SimWorld.Supply13.cut_off(w, int(entrance.id))   # LIFE-01c isolation run
	var out: Array = [{"id": "surface", "backup": false, "output": C3.SURFACE_FEED if side else 0},
		{"id": "emergency", "backup": true, "output": C3.EMERGENCY_GEN * power_rooms(entrance)}]
	var heat: int = SimWorld.Lab13.heat(w, entrance)   # slice 6: opened hot ground
	if heat > 0:
		out.append({"id": "heat", "backup": false, "output": heat})
	if SimWorld.Network13.Grid13.on(w):
		out.append_array(SimWorld.Network13.Grid13.sources(w, entrance))   # slice 9
	return out


## Everything that draws, in shortage order (class, then floor): [{cls, load, type, floor_id, floor, ref}]. Reads only.
## `more`: slice 9's rows (trains, modules, what goes out to the shared grid), each after its class's own.
static func consumers(entrance: Dictionary, more: Array = []) -> Array:
	var by_class := {"life": [], "defense": [], "production": []}
	var floors: Array = entrance.get("understrike_floors", [])
	by_class.life.append({"cls": "life", "load": C3.BASE_LIFE + C3.LIFE_PER_FLOOR * floors.size(), "type": "base",
		"floor_id": -1, "floor": 0, "ref": {}})
	for i in floors.size():
		var floor: Dictionary = floors[i]
		var rows: Array = []
		if _live(floor):
			var room: Dictionary = floor.room
			var row: Array = C3.ROOM_LOADS.get(String(room.get("type", "")), C3.C6.LOADS.get(String(room.get("type", "")), []))
			if not row.is_empty():
				var full: Dictionary = FloorTypes13.TYPES.get(String(room.get("full13", "")), {})
				rows.append([row[0], int(full.get("power", row[1])), String(room.type), room])
			elif C5.FLOORS.has(String(room.get("type", ""))):
				rows.append(C5.grid_row(String(room.type)) + [String(room.type), room])   # G13 slice 5, answer 7
			elif C9.FLOORS.has(String(room.get("type", ""))):
				rows.append(C9.grid_row(String(room.type)) + [String(room.type), room])   # slice 9
		for work in _wings(floor):
			var row: Array = C3.WING_LOADS.get(String(work.template), [])
			if not row.is_empty() and bool(work.get("enabled", true)):   # G13 B-356: a switched-off clinic draws nothing
				rows.append([row[0], int(row[1]), String(work.template) + " wing", work])
		rows.append_array(SimWorld.Lab13.load_rows(floor))   # slice 6: add-on labs, refinery
		for r in rows:
			by_class[r[0]].append({"cls": r[0], "load": r[1], "type": r[2], "floor_id": int(floor.id), "floor": i + 1, "ref": r[3]})
	for c in more:
		by_class[c.cls].append(c)
	var out: Array = []
	for cls in C3.CLASSES:
		out.append_array(by_class[cls])
	return out


## The rows of slice 9 beside the rooms: trains, modules, the cooling of the power lines.
static func _more(w: SimWorld, entrance: Dictionary) -> Array:
	return SimWorld.Network13.Maglev13.power_rows(w, entrance) + SimWorld.Network13.Grid13.power_rows(w, entrance)


## What a bunker has and wants in this second, before anybody is fed. Changes nothing. avail: what its own feed and generators bring to its rooms, loss taken off;
## reserve: the part of the battery that is life support's alone.
static func read(w: SimWorld, entrance: Dictionary, st: Dictionary) -> Dictionary:
	var list := consumers(entrance, _more(w, entrance))
	var load := 0
	var want := _zero()
	for c in list:
		load += int(c.load)
		want[c.cls] += int(c.load)
	var pct: int = C3.LOSS_BASE_PCT + (entrance.understrike_floors as Array).size() / C3.LOSS_FLOORS_PER_PCT
	var gen := 0
	var spare := 0   # what the backup sources could give
	for s in sources(w, entrance):
		if String(s.id) == "grid":
			continue   # slice 9: it comes in behind the bunker's own feed, by class (_step)
		if bool(s.backup):
			spare += int(s.output)
		else:
			gen += int(s.output)
	var short_of := maxi(0, load - gen * (100 - pct) / 100)
	var backup := mini(spare, (short_of * 100 + (99 - pct)) / (100 - pct))
	var raw := gen + backup
	var most := store_max(entrance)
	return {"list": list, "load": load, "want": want, "gen": gen, "backup": backup, "loss": raw - raw * (100 - pct) / 100, "avail": raw * (100 - pct) / 100,
		"store": mini(int(st.store), most), "store_max": most, "reserve": most * C3.DEFENSE_RESERVE_PCT / 100}


## One second of a bunker. `own`: read(), when the caller has it. `flow`: Grid13.result(): `by` class what the shared grid brings, `out` what it takes, `bat` of that out of
## the battery. What comes in is used only where the bunker's own feed and battery end, and never charges the battery.
static func _step(w: SimWorld, entrance: Dictionary, st: Dictionary, own := {}, flow := {}) -> void:
	if own.is_empty():
		own = read(w, entrance, st)
	var list: Array = own.list
	var come: Dictionary = (flow.get("by", {}) as Dictionary).duplicate()
	var avail := int(own.avail)
	var store := int(own.store)
	st.store_max = int(own.store_max)
	var reserve := int(own.reserve)
	_clear_cuts(entrance)
	var served := _zero()
	var cut_from := 99   # class index of the highest class that already lost something: everything below it is off
	var powered := false
	for c in list:
		var ci: int = C3.CLASSES.find(c.cls)
		var battery := store if ci == 0 else (maxi(0, store - reserve) if ci == 1 else 0)
		var more := int(come.get(c.cls, 0))
		if ci <= cut_from and avail + battery + more >= int(c.load):
			var direct := mini(avail, int(c.load))
			var charge := mini(battery, int(c.load) - direct)
			avail -= direct
			store -= charge
			if more > 0:
				come[c.cls] = more - (int(c.load) - direct - charge)
			served[c.cls] += int(c.load)
			if c.type == "base":
				powered = true
		else:
			cut_from = mini(cut_from, ci)
			if c.type != "base":
				c.ref.cut13 = true
	var short := cut_from < 99
	store -= int(flow.get("bat", 0))
	avail -= int(flow.get("out", 0)) - int(flow.get("bat", 0))
	if not short:
		store += mini(avail, mini(C3.CHARGE_MAX, int(st.store_max) - store))
	var was := bool(st.short)
	st.merge({"gen": own.gen, "backup": own.backup, "loss": own.loss, "load": own.load, "store": store,
		"served": served, "want": own.want, "on": powered, "short": short}, true)
	if short != was:
		var bname := SimWorld.Network13.bunker_name(w, int(entrance.id))
		w.emit("Power13Shortage" if short else "Power13Restored", {"building_id": int(entrance.id), "owner": int(entrance.owner),
			"name": bname, "reason": _first_cut(list) + " " + C3.FIX if short else ""})


static func record(w: SimWorld, entrance_id: int) -> Dictionary:
	return w.sys_state[KEY].get(entrance_id, {}) if on(w) else {}


## Is this room type down only because the grid cut it (no other one of it runs)?
static func is_cut(entrance: Dictionary, type: String) -> bool:
	return not U.room_online(entrance, type) \
		and (entrance.get("understrike_floors", []) as Array).any(func(f): return f.get("room", {}).get("type") == type and f.room.has("cut13"))


## The plain reason for a cut room type or wing ("workshop", "security wing"), "" when nothing of it is cut.
static func why(entrance: Dictionary, type: String) -> String:
	for c in consumers(entrance):
		if c.type == type and (c.ref as Dictionary).has("cut13"):
			return _why_text(c)
	return ""


static func why_first(entrance: Dictionary) -> String:
	return _first_cut(consumers(entrance))


static func _first_cut(list: Array) -> String:
	for c in list:
		if (c.ref as Dictionary).has("cut13"):
			return _why_text(c)
	return "No power for the bunker: lifts, lights and pumps have stopped."


static func _why_text(c: Dictionary) -> String:
	if String(c.type) == "grid line":
		return SimWorld.Network13.Grid13.NO_COOLING   # slice 9
	if String(c.type) == "maglev train":
		return "No power for the maglev train on the line."
	if C9.FLOORS.has(String(c.type)):
		return C5.GRID_WHY % C9.FLOORS[c.type].name   # slice 9
	if C5.FLOORS.has(String(c.type)):
		return C5.GRID_WHY % C5.FLOORS[c.type].name
	var key := String(c.type).get_slice(" ", 0)
	var label := String(C3.NAMES.get(key, C3.C6.LABELS.get(key, key.capitalize())))
	if String(c.type).ends_with(" wing") and key != "utility":
		label += " Wing"
	return String(C3.WHY[c.cls]) % label


## Everything a power page needs, for side fid. Changes nothing. {} when this side runs no grid there.
static func page(w: SimWorld, fid: int, entrance_id: int) -> Dictionary:
	var st := record(w, entrance_id)
	var entrance: Dictionary = w.entities.get(entrance_id, {})
	if st.is_empty() or int(entrance.get("owner", -1)) != fid or not runs(w, entrance):
		return {}
	var out := st.duplicate(true)
	out.merge({"bunker": entrance_id, "name": SimWorld.Network13.bunker_name(w, entrance_id), "sources": sources(w, entrance),
		"rows": [], "fix": C3.FIX if bool(st.short) else ""})
	var shared: bool = SimWorld.Network13.Grid13.on(w)
	if shared:
		var r: Dictionary = SimWorld.Network13.Grid13.result(w, entrance_id)
		out.grid = {"in": int(r.get("in", 0)), "out": int(r.get("out", 0)), "words": SimWorld.Network13.Grid13.words(w, entrance_id)}
	for c in consumers(entrance, _more(w, entrance) if shared else []):
		var cut: bool = not bool(st.on) if c.type == "base" else (c.ref as Dictionary).has("cut13")
		out.rows.append({"floor_id": c.floor_id, "floor": c.floor, "type": c.type, "class": c.cls, "load": c.load, "on": not cut,
			"why": "" if not cut else (why_first({}) if c.type == "base" else _why_text(c))})
	return out
