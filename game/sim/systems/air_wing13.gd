extends RefCounted
## G13 slice 5: the air wing's factories, hangars, orders and unlocks (AIR-03, 04, 08, 09, 10). The aircraft themselves: air_craft13.gd (board fact s5.aircraft).
## sys_state.air_wing13 = {ver, crafts {id: craft}, floors {floor id: factory}}, only when cfg.airwing13.
##   factory {id, bunker, owner, type, line [ticks left in each cell, -1 empty], queue (paid for), keep (the number it holds itself at), halls, hall_t, cart (craft on the tow cart, -1),
##     repair (craft in the repair bay, -1), deck [craft or -1, ...], auto (readiness by itself), near (tick an enemy was last near), alarm ("" | ready | alert), off, why}
## An aircraft keeps its hangar place for as long as it lives, so one that comes home always has room. Nothing below moves while its floor is raided or held;
## without power everything goes at half pace (owner: slows, never stops).

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const Attack13 = preload("res://sim/systems/air_attack13.gd")
const Lift13 = preload("res://sim/systems/air_lift13.gd")
const Basilisk13 = preload("res://sim/systems/air_basilisk13.gd")
const Stores13 = preload("res://sim/systems/air_stores13.gd")
const Furies13 = preload("res://sim/systems/air_furies13.gd")
const Seraph13 = preload("res://sim/systems/air_seraph13.gd")
const Hospital13 = preload("res://sim/systems/air_hospital13.gd")
const AirRaids13 = preload("res://sim/systems/air_raids13.gd")
const Combat = preload("res://sim/systems/combat.gd")

const Squad13 = preload("res://sim/systems/air_squad13.gd")
const KEY := "air_wing13"
const NOT_VALID := "This order is not valid."
const FLOOR_ORDERS := ["air_build", "air_unbuild", "air_keep", "air_hangar", "air_auto"]
const LOCKED := "Its roll door is locked: buy the build-and-storage module first."
const LEVELS := ["stowed", "ready", "alert"]
const TURNS := ["", "service", "repair", "pit"]


# ---------------------------------------------------------------- state
static func setup(w: SimWorld) -> void:
	if AirTube13.on(w):
		w.sys_state[KEY] = {"ver": 1, "crafts": {}, "floors": {}}
		for part in [Basilisk13, Stores13, Furies13, Hospital13]:
			part.setup(w)


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _ids(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func crafts_of(w: SimWorld, floor_id: int) -> Array:
	var all: Dictionary = Craft13.state(w).crafts
	var out: Array = []
	for id in _ids(all):   # asked all the time: a plain loop, half the price of filter and map
		if int(all[id].floor) == floor_id:
			out.append(all[id])
	return out


## Ids of the wing's aircraft in the air, ascending (Air: enemy interceptors look for them here).
static func flying(w: SimWorld) -> Array:
	if not on(w):
		return []
	return _ids(w.sys_state[KEY].crafts).filter(func(id): return w.entities.has(id) and not bool(w.entities[id].get("air_landed", false)))


static func units_below(w: SimWorld) -> Array:
	if not on(w):
		return []
	var all: Dictionary = w.sys_state[KEY].crafts
	return _ids(all).filter(func(id): return Craft13.below(all[id])).map(func(id): return all[id].unit) + Hospital13.units(w)


# ---------------------------------------------------------------- unlocks (AIR-10): plain research projects until slice 6
static func projects(w: SimWorld, fid: int) -> Array:
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return []
	return C5.research().keys().filter(func(id): return not String(id).begins_with("_"))


static func research_error(w: SimWorld, fid: int, p: Dictionary) -> String:
	if not on(w):
		return AirTube13.NOT_ON
	if not SimWorld.Network13.plays(w, fid):
		return "Only Modern Humans can research this."
	if bool(p.get("own_tube", false)):
		return ""
	var tubes: Dictionary = AirTube13.state(w).tubes
	for id in _ids(tubes):
		if int(tubes[id].owner) == fid and int(tubes[id].bottom) >= 0 and w.entities.has(int(tubes[id].portal)):
			return ""
	return "Build a launch tube and its portal first."


## Why side fid may not build this air floor yet, or "": all three projects of its aircraft (the hospital and the stores need none).
static func unlock_error(w: SimWorld, fid: int, type: String) -> String:
	var done: Array = w.factions[fid].research.done
	for id in projects(w, fid):
		var p := Content.research(id)
		if "air_" + String(p.craft) == type and not done.has(id):
			return "Requires research: %s" % p.name
	return ""


# ---------------------------------------------------------------- factory records
static func _new_factory(entrance: Dictionary, floor: Dictionary, type: String) -> Dictionary:
	var F := C5.factory(type)
	var line: Array = []
	line.resize(int(F.cells))
	line.fill(-1)
	var deck: Array = []
	deck.resize(int(F.deck))
	deck.fill(-1)
	var owed := {"owed": int(F.comes_with)} if F.has("comes_with") else {}   # aircraft that belong to the floor and are still to come
	return owed.merged({"id": int(floor.id), "bunker": int(entrance.id), "owner": int(entrance.owner), "type": type, "line": line, "queue": 0, "keep": 0, "halls": 0, "hall_t": 0, "cart": -1,
		"repair": -1, "deck": deck, "auto": true, "near": -1, "alarm": "", "off": "", "why": ""})


## A finished air floor gets its record; one that is gone takes with it what stood on it.
static func _sync(w: SimWorld) -> void:
	var S: Dictionary = w.sys_state[KEY]
	var tubes: Dictionary = AirTube13.state(w).tubes
	var there := {}
	for bunker in _ids(tubes):
		if not w.entities.has(bunker):
			continue
		var entrance: Dictionary = w.entities[bunker]
		for floor in entrance.get("understrike_floors", []):
			var type := String(floor.get("room", {}).get("full13", ""))
			if C5.factory(type).is_empty():
				continue
			there[int(floor.id)] = true
			if not S.floors.has(int(floor.id)):
				S.floors[int(floor.id)] = _new_factory(entrance, floor, type)
	for id in _ids(S.floors):
		if not there.has(id):
			_drop_floor(w, S.floors[id], SimWorld.NEUTRAL)


static func _drop_floor(w: SimWorld, f: Dictionary, killer: int) -> void:
	var crafts := crafts_of(w, int(f.id))
	for c in crafts:
		if Craft13.below(c):
			Craft13.lose(w, c, "bunker_lost", killer)
	w.sys_state[KEY].floors.erase(int(f.id))
	for c in crafts:
		if w.sys_state[KEY].crafts.has(int(c.id)):
			c.book = -1
			c.erase("aim")
			c.erase("moved")
			if String(c.state) == "lift_up":
				Craft13._rise(w, c)
			find_home(w, c)


static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	if not on(w):
		return
	for id in _ids(w.sys_state[KEY].floors):
		var f: Dictionary = w.sys_state[KEY].floors.get(id, {})
		if not f.is_empty() and int(f.bunker) == int(entrance.id):
			_drop_floor(w, f, killer)
	for part in [Basilisk13, Stores13, Furies13, Hospital13]:
		part.on_entrance_destroyed(w, entrance, killer)


## All hangar places in the order they are given out: the hangar, its added wings, the lower store.
static func places(f: Dictionary) -> Array:
	var F := C5.factory(String(f.type))
	var first := int(F.bays) + int(F.store)
	return range(int(F.bays)) + range(first, first + int(f.halls) * int(F.hangar.bays)) + range(int(F.bays), first)


static func free_place(w: SimWorld, f: Dictionary) -> int:
	var taken := crafts_of(w, int(f.id)).map(func(c): return int(c.place))
	for p in places(f):
		if not taken.has(p):
			return p
	return -1


## Aircraft it has, on the line and paid for.
static func _count(w: SimWorld, f: Dictionary) -> int:
	return crafts_of(w, int(f.id)).size() + (f.line as Array).filter(func(t): return int(t) >= 0).size() + int(f.queue)


## Its hangar is lost: the nearest own bunker with a free place for its type takes it. True when it has a home again.
static func find_home(w: SimWorld, c: Dictionary) -> bool:
	var e := Craft13.unit_of(w, c)
	var floors: Dictionary = w.sys_state[KEY].floors
	var best := {}
	var near := INF
	for id in _ids(floors):
		var f: Dictionary = floors[id]
		if int(f.owner) != int(c.owner) or String(f.type) != String(Craft13.kind(c).floor) or not w.entities.has(int(f.bunker)) or int(w.entities[int(f.bunker)].owner) != int(c.owner) or free_place(w, f) < 0:
			continue
		var d := Vector2(e.pos).distance_to(w.entities[int(f.bunker)].pos)
		if d < near:
			near = d
			best = f
	if best.is_empty():
		return false
	_move_home(w, c, best)
	return true


static func _move_home(w: SimWorld, c: Dictionary, f: Dictionary) -> void:
	Craft13._unbook(w, c)
	Craft13.leave_deck(w, c)
	c.place = free_place(w, f)
	c.bunker = int(f.bunker)
	c.floor = int(f.id)
	c.way = ""
	c.erase("aim")
	Craft13._emit(w, "AirRebased", c)


## Entry point (slice 9, LOG-05e): a stowed aircraft goes to another floor by way of the maglev (state "car" while it is on its way). "" or why not. Body: job S4, on _move_home.
static func move_craft(w: SimWorld, craft_id: int, to_floor_id: int) -> String:
	var c := Craft13.craft(w, craft_id)
	var why := move_error(w, c)
	if why != "":
		return why
	c.merge({"state": "car", "t": 0, "go": false, "lock": false, "level": "stowed", "armed": false, "mission": {}, "again": {}, "why": "Waiting for its train."}, true)
	c.car = {"dir": "out", "ph": "hangar", "t": 0, "to": to_floor_id, "from": int(c.floor), "train": -1, "go": false}   # MagModules13 moves it on
	return ""


static func move_error(w: SimWorld, c: Dictionary) -> String:
	if c.is_empty() or not Craft13.below(c) or not _at_home(w, c) or c.state != "stowed" or c.has("repair") or int(c.get("hold", 0)) > 0:
		return "This aircraft must stand in its hangar first."
	return "" if (c.unit.get("cargo", []) as Array).is_empty() else "Let its troops get off first."


## Where an aircraft without any bunker waits: over the nearest building of its side.
static func rally(w: SimWorld, fid: int, from: Vector2) -> Vector2:
	var best := from
	var near := INF
	for b in w.buildings_of(fid):
		var d := from.distance_squared_to(b.pos)
		if d < near:
			near = d
			best = b.pos
	return best


## True when an enemy weapon that side fid can see reaches aircraft over this point (with a small margin).
static func aa_covers(w: SimWorld, fid: int, at: Vector2) -> bool:
	var known: Dictionary = w.cache.get("air13_aa", {})
	if int(known.get("tick", -1)) != w.tick:
		known = {"tick": w.tick, "by": {}}
		w.cache["air13_aa"] = known
	if not known.by.has(fid):
		var list: Array = []
		for what in ["unit", "building"]:
			for t in SimWorld.SimIndex.of(w, what):
				if w.entities.has(int(t.id)) and w.is_enemy(fid, int(t.owner)):
					var s := Combat.stats(t)
					if bool(s.aa) and s.weapon != "" and String(s.cls) != "small_arms" and Attack13.seen(w, fid, t):
						list.append([t.pos, float(s.range) + C5.wing_rule("aa_near")])
		known.by[fid] = list
	return (known.by[fid] as Array).any(func(a): return at.distance_to(a[0]) <= a[1])


static func shot_blocked(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> bool:
	var c := Craft13.craft(w, int(t.id))
	if c.is_empty() or bool(t.get("air_landed", false)) or not Craft13.module(c).has_method("shot_blocked"):
		return false
	return Craft13.module(c).shot_blocked(w, c, src, s)


# ---------------------------------------------------------------- tick
static func tick(w: SimWorld) -> void:
	if not on(w):
		return
	var S: Dictionary = w.sys_state[KEY]
	if w.tick % 20 == 0:
		_sync(w)
	Basilisk13.tick_ramps(w)
	Stores13.tick(w)
	Hospital13.tick(w)
	var floors: Dictionary = S.floors
	var crafts: Dictionary = S.crafts
	var order := _ids(floors)
	var even := w.tick % 2 == 0
	var work := {}
	var bunker := -1
	var found := {}
	for id in order:
		var f: Dictionary = floors[id]
		if int(f.bunker) != bunker:
			bunker = int(f.bunker)
			found = AirTube13.found_now(w, bunker)
		f.off = "" if found.has(id) and int(w.entities[bunker].owner) == int(f.owner) else off_now(w, f)
		work[id] = f.off == "" and (even or quick(w, f))
	for id in _ids(crafts):
		if crafts.has(id):
			var c: Dictionary = crafts[id]
			Craft13.tick_one(w, c, work.get(int(c.floor), false))
	for id in order:
		if work[id] and floors.has(id):
			var f: Dictionary = floors[id]
			_tick_line(w, f)
			var n: int = w.tick + id
			if n % 5 < 2:   # no round below falls on another tick
				if turn(n, 20, quick(w, f)):
					Squad13.tick_floor(w, f)
					_tick_ready(w, f)
					_tick_service(w, f)
				if int(f.cart) < 0 and turn(n, 5, quick(w, f)):
					_tick_cart(w, f)
			if (f.deck as Array).max() >= 0:
				Craft13.launch_deck(w, f)
	Furies13.tick(w)
	AirRaids13.tick(w)   # DEF-07: last, on what this tick has left standing


## This bunker has power in this tick: half a dozen systems of the wing ask, and the answer goes through all its floors.
static func power(w: SimWorld, bunker: int) -> bool:
	var known: Variant = w.cache.get("air13_power")
	if known == null or known.tick != w.tick:
		known = {"tick": w.tick}
		w.cache["air13_power"] = known
	if not known.has(bunker):
		known[bunker] = Stores13.Bank13.grid_power(w, w.entities[bunker]) or Stores13.Bank13.carries(w, bunker)
	return known[bunker]


## Full speed: power, and half of its crew at least.
static func quick(w: SimWorld, f: Dictionary) -> bool:
	return Squad13.enough(f) and power(w, int(f.bunker))


## Once every `every` ticks. Without power only every second tick is worked: the round that falls on the other one comes a tick later.
static func turn(n: int, every: int, powered: bool) -> bool:
	return n % every == 0 or not powered and n % every == 1


## Why a factory floor stands still, or "".
static func floor_off(w: SimWorld, f: Dictionary) -> String:
	var entrance: Dictionary = w.entities[int(f.bunker)]
	if int(entrance.owner) != int(f.owner):
		return "Another side holds this bunker."
	var floor := U._floor(entrance, int(f.id))
	if AirTube13.floor_works(floor):
		return ""
	return "This sector is raided, held or damaged." if floor.has("raid") or not U.sector_operational(floor) else "This floor is switched off."


## The same within the tick, from what the gates have just found.
static func off_now(w: SimWorld, f: Dictionary) -> String:
	return "" if int(w.entities[int(f.bunker)].owner) == int(f.owner) and AirTube13.works_now(w, int(f.bunker), int(f.id)) else floor_off(w, f)


static func _tick_line(w: SimWorld, f: Dictionary) -> void:
	var line: Array = f.line
	f.why = ""
	if int(f.queue) == 0 and int(f.hall_t) == 0 and (int(f.keep) == 0 or w.tick % 20 != 0) and line.count(-1) == line.size():
		return   # nothing on the line, nothing to come
	var F := C5.factory(String(f.type))
	for i in range(line.size() - 1, -1, -1):
		if int(line[i]) > 0:
			line[i] = int(line[i]) - 1
		if int(line[i]) != 0:
			continue
		if i < line.size() - 1:
			if int(line[i + 1]) < 0:
				line[i + 1] = int(F.cell_ticks)
				line[i] = -1
			continue
		var place := free_place(w, f)
		if place < 0:
			f.why = "The hangar is full: the finished aircraft waits on the line."
			continue
		line[i] = -1
		var c := Craft13.add(w, f, String(F.craft), place)
		Craft13._emit(w, "AirCraftBuilt", c)
	if int(f.queue) > 0 and int(line[0]) < 0:
		f.queue = int(f.queue) - 1
		line[0] = int(F.cell_ticks)
	if int(f.hall_t) > 0:
		f.hall_t = int(f.hall_t) - 1
		if int(f.hall_t) == 0:
			f.halls = int(f.halls) + 1
			if F.has("locked"):
				U._floor(w.entities[int(f.bunker)], int(f.id)).room.module13 = true   # the floor view shows it from now on
			w.emit("AirHangarBuilt", {"owners": [int(f.owner)], "building_id": int(f.bunker), "floor_id": int(f.id), "halls": int(f.halls)})
	if int(f.keep) > 0 and w.tick % 20 == 0 and _count(w, f) < int(f.keep) and build_error(w, f, 1) == "":
		_order(w, f, 1)


## Readiness by itself: enemies near the portal bring the first aircraft up to Ready, close ones the very first to Alert; when it is calm they go back.
static func _tick_ready(w: SimWorld, f: Dictionary) -> void:
	if f.type == "air_basilisk":
		Basilisk13.tick_floor(w, f)   # it does not wait on deck: it scrambles
		return
	if f.type == "air_seraph":
		Seraph13.tick_floor(w, f)   # it goes when somebody lies wounded, not when enemies are near
		return
	if f.type == "air_gryphon":
		Seraph13.tend(w, f)
	var at := Craft13.portal_pos(w, int(f.bunker))
	var close: float = Attack13.closest(w, int(f.owner), at, float(C5.wing_rule("ready_range")))
	if close < INF:
		f.near = w.tick
		f.alarm = "alert" if close <= float(C5.wing_rule("alert_range")) or f.alarm == "alert" else "ready"
	elif int(f.near) >= 0 and w.tick - int(f.near) > C5.wing_rule("calm"):
		f.near = -1
		f.alarm = ""
	var room := (f.deck as Array).size()
	var alert := crafts_of(w, int(f.id)).any(func(c): return bool(c.lock) and c.level == "alert")
	for c in crafts_of(w, int(f.id)):
		if c.state == "car":
			continue
		if bool(c.lock):
			room -= 1 if c.level != "stowed" else 0
			continue
		if not bool(f.auto):
			continue
		var level := "stowed"
		if f.alarm != "" and room > 0 and Craft13.below(c) and not c.has("repair") and Craft13.can_fly(c):
			level = "alert" if f.alarm == "alert" and not alert else "ready"
			alert = alert or level == "alert"
			room -= 1
		c.level = level


## Every aircraft standing in its place gets its load and fuel back.
static func _tick_service(w: SimWorld, f: Dictionary) -> void:
	for c in crafts_of(w, int(f.id)):
		if c.state == "stowed" and not c.has("repair") and not bool(c.go) and not Craft13.full(c) and w.tick >= int(c.get("again_at", 0)):
			c.state = "service"
			c.t = int(Craft13.kind(c).service)
			c.again_at = w.tick + int(c.t) + 200   # out of stock: it asks again later


## The one tow cart of the floor: off the deck first, then up to it, then into the repair bay.
static func _tick_cart(w: SimWorld, f: Dictionary) -> void:
	var idle: bool = (f.deck as Array).max() < 0
	if idle:
		var id := int(f.id)
		for c in w.sys_state[KEY].crafts.values():
			if int(c.floor) == id and (bool(c.go) or c.level != "stowed" or c.has("repair")):
				idle = false
				break
	if idle:
		return   # nobody on the deck, nobody wants up or into the repair bay
	var all := crafts_of(w, int(f.id))
	var deck := (f.deck as Array).filter(func(id): return int(id) >= 0).map(func(id): return Craft13.craft(w, id)).filter(func(c): return c.get("state", "") == "deck")
	var free := (f.deck as Array).count(-1)
	var coming := all.filter(func(c): return c.state == "out" and c.act == "home" and int(c.book) < 0 and String(Craft13.kind(c).home) == "tube" and not (f.deck as Array).has(int(c.id))).size()
	var wanted := all.filter(func(c): return bool(c.go) and c.state in ["stowed", "service"] and not c.has("repair"))
	wanted.sort_custom(func(a, b): return a.id < b.id if a.asked == b.asked else a.asked < b.asked)
	for c in deck:
		if bool(c.go) and not c.has("leave") or int(c.get("hold", 0)) > 0:
			continue
		var make_room: bool = free == 0 and (coming > 0 or not wanted.is_empty())
		if not c.has("leave") and c.level != "stowed" and not make_room:
			continue
		var to := "repair" if c.has("repair") and int(f.repair) < 0 else "bay"
		if to == "repair":
			f.repair = int(c.id)
		c.erase("leave")
		c.armed = false
		Craft13.leave_deck(w, c)
		Craft13.tow(w, c, to)
		return
	if free > coming:
		var up := wanted
		if up.is_empty():
			up = all.filter(func(c): return c.level != "stowed" and c.state == "stowed" and not c.has("repair") and int(c.get("hold", 0)) == 0)
		for c in up:
			if int(c.get("hold", 0)) == 0 and Craft13.take_deck(f, int(c.id)):
				Craft13.tow(w, c, "deck")
				return
	if int(f.repair) < 0:
		for c in all:
			if c.has("repair") and c.state in ["stowed", "service"]:
				f.repair = int(c.id)
				Craft13.tow(w, c, "repair")
				return


# ---------------------------------------------------------------- orders
## Orders for a factory: {type, issuer, building_id, floor_id} and count (air_build), keep (air_keep), on (air_auto).
## Orders for aircraft: {type, issuer, craft_ids} and kind, target, target_id, mode, unit_ids (air_mission), way (air_home), level, lock (air_ready), turn (air_turn),
## building_id, floor_id (air_rebase), setup (air_setup), troop_ids, vehicle_id (air_load: those in the bunker; unit_ids are units outside), target_id, missile (air_fire). An order goes to every aircraft that can take it.
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return AirTube13.NOT_ON
	var fid := int(cmd.get("issuer", -1))
	for field in ["building_id", "floor_id", "count", "keep", "target_id", "vehicle_id"]:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return NOT_VALID
	for field in ["craft_ids", "unit_ids", "troop_ids"]:
		if cmd.has(field) and (typeof(cmd[field]) != TYPE_ARRAY or (cmd[field] as Array).any(func(id): return not typeof(id) in [TYPE_INT, TYPE_FLOAT])):
			return NOT_VALID
	for field in ["kind", "mode", "way", "level", "turn", "setup", "missile"]:
		if cmd.has(field) and typeof(cmd[field]) != TYPE_STRING:
			return NOT_VALID
	for field in ["lock", "on"]:
		if cmd.has(field) and typeof(cmd[field]) != TYPE_BOOL:
			return NOT_VALID
	if FLOOR_ORDERS.has(String(cmd.type)):
		var err: String = SimWorld.Network13.common_error(w, cmd)
		return err if err != "" else _floor_order_error(w, cmd)
	if not w.factions.has(fid) or not bool(w.factions[fid].alive):
		return "Your side has been defeated."
	if String(w.factions[fid].faction_def) != SimWorld.Network13.HUMAN_A:
		return "Only Modern Human bunkers can do this."   # FCT-S5: also with aircraft from an old save or the editor
	var why := "Select an aircraft of your air wing."
	for id in cmd.get("craft_ids", []):
		var c := Craft13.craft(w, int(id))
		if c.is_empty() or int(c.owner) != fid:
			continue
		why = craft_error(w, c, cmd)
		if why == "":
			return ""
	return why


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	if FLOOR_ORDERS.has(String(cmd.type)):
		_apply_floor(w, cmd)
		return
	var ids: Array = (cmd.craft_ids as Array).map(func(id): return int(id))
	ids.sort()
	var last := -1
	for id in ids:
		var c := Craft13.craft(w, id)
		if id != last and not c.is_empty() and int(c.owner) == int(cmd.issuer) and craft_error(w, c, cmd) == "":
			_apply_craft(w, c, cmd)
		last = id


static func _floor_order_error(w: SimWorld, cmd: Dictionary) -> String:
	var f: Dictionary = w.sys_state[KEY].floors.get(int(cmd.get("floor_id", -1)), {})
	if f.is_empty() or int(f.bunker) != int(cmd.building_id):
		return "Select a finished aircraft floor."
	if int(f.owner) != int(cmd.issuer):
		return "This floor was built by another side: it does not work for you."
	var F := C5.factory(String(f.type))
	match String(cmd.type):
		"air_build":
			return build_error(w, f, int(cmd.get("count", 1)))
		"air_unbuild":
			return "" if int(f.queue) > 0 else "Nothing is waiting: what is on the line is finished."
		"air_keep":
			if locked(f):
				return LOCKED
			return "" if int(cmd.get("keep", -1)) >= 0 and int(cmd.keep) <= places(f).size() else "Its hangar holds %d aircraft." % places(f).size()
		"air_auto":
			return NOT_VALID if not cmd.has("on") else "This order already stands." if bool(cmd.on) == bool(f.auto) else ""
	if int(f.hall_t) > 0:
		return "A hangar wing is being built already."
	if int(f.halls) >= int(F.hangar.most):
		return "The build module stands already." if F.has("locked") else "This floor has no room for another hangar wing."
	return Stock13.can_spend_at(w, w.entities[int(f.bunker)], F.hangar.cost)


## AIR-06 (owner): the Seraph's build line stands in a module that is bought on its own; until then its roll door is locked.
static func locked(f: Dictionary) -> bool:
	return C5.factory(String(f.type)).has("locked") and int(f.halls) == 0


static func build_error(w: SimWorld, f: Dictionary, count: int) -> String:
	var type := String(C5.factory(String(f.type)).craft)
	var T := C5.craft(type)
	if count < 1:
		return NOT_VALID
	if locked(f):
		return LOCKED
	var off := floor_off(w, f)
	if off != "":
		return off
	if int(f.queue) + count > C5.wing_rule("queue"):
		return "At most %d aircraft can wait for the line." % C5.wing_rule("queue")
	if _count(w, f) + count > places(f).size():
		return "Its hangar has no place for more: add a hangar wing."
	var side: Dictionary = w.factions[int(f.owner)]
	var pop := int(Content.unit(String(T.unit)).pop)
	if int(side.pop) + _building(w, int(f.owner)) + pop * count > int(side.pop_cap):
		return "Not enough supply for more units."
	var cost := {}
	for key in T.cost:
		cost[key] = int(T.cost[key]) * count
	return Stock13.can_spend_at(w, w.entities[int(f.bunker)], cost)


## Supply that aircraft on the lines and in the queues of a side will need.
static func _building(w: SimWorld, fid: int) -> int:
	var n := 0
	for id in _ids(w.sys_state[KEY].floors):
		var f: Dictionary = w.sys_state[KEY].floors[id]
		if int(f.owner) == fid:
			n += (_count(w, f) - crafts_of(w, id).size()) * int(Content.unit(String(C5.craft(String(C5.factory(String(f.type)).craft)).unit)).pop)
	return n


static func _order(w: SimWorld, f: Dictionary, count: int) -> void:
	for i in count:
		if Stock13.spend_at(w, w.entities[int(f.bunker)], C5.craft(String(C5.factory(String(f.type)).craft)).cost, "air_build"):
			f.queue = int(f.queue) + 1


static func _apply_floor(w: SimWorld, cmd: Dictionary) -> void:
	var f: Dictionary = w.sys_state[KEY].floors[int(cmd.floor_id)]
	var F := C5.factory(String(f.type))
	match String(cmd.type):
		"air_build":
			_order(w, f, int(cmd.get("count", 1)))
		"air_unbuild":
			f.queue = int(f.queue) - 1
			f.keep = mini(int(f.keep), _count(w, f))
			w.credit(int(f.owner), C5.craft(String(F.craft)).cost, "refund")
		"air_keep":
			f.keep = int(cmd.keep)
		"air_auto":
			f.auto = bool(cmd.on)
		"air_hangar":
			if Stock13.spend_at(w, w.entities[int(f.bunker)], F.hangar.cost, "air_hangar"):
				f.hall_t = int(F.hangar.ticks)


static func _mission(cmd: Dictionary) -> Dictionary:
	var m := {"kind": String(cmd.get("kind", ""))}
	for key in ["target", "mode"]:
		if cmd.has(key):
			m[key] = cmd[key]
	if cmd.has("target_id"):
		m.target_id = int(cmd.target_id)
	if cmd.has("unit_ids"):
		m.unit_ids = (cmd.unit_ids as Array).map(func(id): return int(id))
	return m


## In its hangar or on its deck, and not on its way out.
static func _at_home(w: SimWorld, c: Dictionary) -> bool:
	return Craft13.below(c) and Craft13.has_home(w, c) and c.state in ["stowed", "service", "deck"] and not bool(c.go)


static func craft_error(w: SimWorld, c: Dictionary, cmd: Dictionary) -> String:
	var T := Craft13.kind(c)
	var below := Craft13.below(c)
	if c.state == "car":                                           # slice 9
		return "It is travelling by maglev."
	if below and not Craft13.has_home(w, c):
		return "Another side holds its bunker."
	match String(cmd.type):
		"air_mission":
			if not (T.missions as Array).has(cmd.get("kind", "")):
				return "The %s does not fly this mission." % T.name
			if below and c.has("repair"):
				return "It is being repaired."
			return Craft13.module(c).mission_error(w, c, _mission(cmd))
		"air_home":
			if not String(cmd.get("way", "")) in ["", "tube", "pad"]:
				return NOT_VALID
			return "" if not below or bool(c.go) and not c.has("moved") else "It is in its bunker."
		"air_ready":
			if not LEVELS.has(cmd.get("level", "")):
				return NOT_VALID
			var others := crafts_of(w, int(c.floor)).filter(func(o): return o != c and bool(o.lock))
			if cmd.level == "alert" and others.any(func(o): return o.level == "alert"):
				return "Only one aircraft of a floor can stand on alert."
			if cmd.level != "stowed" and others.filter(func(o): return o.level != "stowed").size() >= int(C5.factory(String(T.floor)).deck):
				return "Its launch deck has no room for another one."
			return ""
		"air_turn":
			return "" if TURNS.has(cmd.get("turn", "?")) else NOT_VALID
		"air_rebase":
			if below:
				return "Send it up first: it changes its hangar from the air."
			var f: Dictionary = w.sys_state[KEY].floors.get(int(cmd.get("floor_id", -1)), {})
			if f.is_empty() or int(f.owner) != int(c.owner) or String(f.type) != String(T.floor) or int(w.entities[int(f.bunker)].owner) != int(c.owner):
				return "Choose a %s floor of yours." % T.name
			if int(f.id) == int(c.floor):
				return "This is its hangar already."
			return "" if free_place(w, f) >= 0 else "That hangar is full."
		"air_setup":
			if not T.has("caps") or not T.caps.has(cmd.get("setup", "")):
				return NOT_VALID
			if not _at_home(w, c):
				return "Its cabin is changed over in the hangar."
			if String(c.setup) == String(cmd.setup):
				return "It is set up that way already."
			return "" if (c.unit.get("cargo", []) as Array).is_empty() else "Let its troops get off first."
		"air_load":
			if not T.has("caps"):
				return "It carries nobody."
			if not _at_home(w, c):
				return "Outside, troops board on the ground with its ramp down."
			var held := SimWorld.Retrofit13.held_error(w, w.entities[int(c.bunker)], cmd) if cmd.has("vehicle_id") else ""   # slice 7: not one that is being refitted
			if held != "":
				return held
			return "" if not _boarding(w, c, cmd).is_empty() else "None of these can board it."
		"air_unload":
			if not T.has("caps") or Craft13.unit_of(w, c).get("cargo", []).is_empty():
				return "It has nobody aboard."
			if Craft13.below(c) and (c.unit.cargo as Array).all(func(u): return bool(u.get("wounded", false))):
				return Lift13.LOADED
			return "" if _at_home(w, c) or c.state in ["pad", "field"] else "Give it a landing zone to drop its load."
		"air_fire":
			if not Craft13.module(c).has_method("fire_error"):
				return "It has no launchers to aim."
			return Craft13.module(c).fire_error(w, c, int(cmd.get("target_id", -1)), String(cmd.get("missile", "at")))
		"air_pack":
			return Squad13.pack_error(w, c, cmd)
		"air_squad":
			return Squad13.squad_error(w, c, cmd)
	return NOT_VALID


static func _apply_craft(w: SimWorld, c: Dictionary, cmd: Dictionary) -> void:
	match String(cmd.type):
		"air_mission":
			send(w, c, _mission(cmd))
		"air_home":
			if Craft13.below(c):
				if String(c.state) in ["launch", "lift_up"]:
					Craft13._unbook(w, c)
					c.book = -1
					c.state = "deck"
				c.go = false
				c.mission = {}
				c.why = ""
				return
			c.way = String(cmd.get("way", ""))
			c.erase("aim")
			if String(c.act) != "home":
				Craft13.send_home(w, c)
			elif int(c.book) >= 0:
				Craft13._unbook(w, c)   # overhead already: it takes the other way
				Craft13.leave_deck(w, c)
		"air_ready":
			c.lock = bool(cmd.get("lock", true))
			c.level = String(cmd.level)
		"air_turn":
			c.turn = String(cmd.turn)
			if String(cmd.turn) == "repair" and Craft13.below(c) and _at_home(w, c) and float(c.unit.hp) < float(c.unit.max_hp):
				c.repair = true
				c.turn = ""
				if c.state == "deck":
					c.leave = true
		"air_rebase":
			_move_home(w, c, w.sys_state[KEY].floors[int(cmd.floor_id)])
		"air_setup":
			c.setup = String(cmd.setup)
			c.unit.wing13.cap = (Craft13.kind(c).caps[c.setup] as Dictionary).duplicate()
			c.hold = int(Craft13.kind(c).swap)
		"air_load":
			_load(w, c, _boarding(w, c, cmd))
		"air_unload":
			if Craft13.below(c):
				disembark(w, c)
			else:
				var e: Dictionary = w.entities[int(c.id)]
				SimWorld.Transport.unload(w, e, (e.cargo as Array).map(func(u): return int(u.id)), e.pos, "unload")
		"air_fire":
			Craft13.module(c).fire(w, c, int(cmd.target_id), String(cmd.get("missile", "at")))
		"air_pack":
			Squad13.set_pack(w, c, String(cmd.pack))
		"air_squad":
			Squad13.set_squad(w, c, cmd)


## A mission for an aircraft wherever it is: below, it is brought to the deck and launched when its turn comes.
static func send(w: SimWorld, c: Dictionary, m: Dictionary) -> void:
	c.why = ""
	if not Craft13.below(c):
		if String(c.state) == "lift_up":
			c.mission = m
		else:
			Craft13.start_mission(w, c, m)
		return
	if String(c.state) in ["sink", "lift_down"]:
		c.again = m   # coming home: a pit stop, and out again
		return
	c.mission = m
	c.again = {}
	if not bool(c.go):
		c.go = true
		c.asked = w.tick
		c.erase("leave")
		if m.kind == "pad":
			c.way = "pad"
		if c.state == "deck" and bool(c.armed):
			c.t = 0 if c.level == "alert" else int(Craft13.kind(c).spool)


# ---------------------------------------------------------------- troops and vehicles below
## [[unit, its floor or {}], ...] of the ordered soldiers and the vehicle that can get to it and fit, in order.
static func _boarding(w: SimWorld, c: Dictionary, cmd: Dictionary) -> Array:
	var entrance: Dictionary = w.entities[int(c.bunker)]
	var ids: Array = (cmd.get("troop_ids", []) as Array).map(func(id): return int(id))
	var cap: Dictionary = c.unit.wing13.cap
	var used: Dictionary = SimWorld.Transport.group_load(c.unit)
	var foot := int(used.get("foot", 0))
	var vehicles := int(used.get("vehicle", 0))
	var out: Array = []
	for u in U.bunked_infantry(entrance):
		var n: int = SimWorld.Transport._count_of(String(u.def))
		if ids.has(int(u.id)) and not u.has("force13") and foot + n <= int(cap.foot) and way_error(entrance, U.infantry_floor(entrance, u), int(c.floor)) == "":
			foot += n
			out.append([u, {}])
	for floor in entrance.understrike_floors:
		for u in floor.get("vehicles", []):
			if cmd.has("vehicle_id") and int(u.id) == int(cmd.vehicle_id) and not u.has("force13") and not u.has("refit13") and vehicles < int(cap.vehicle) \
					and Lift13.light(String(u.def)) and way_error(entrance, int(floor.id), int(c.floor)) == "":
				vehicles += 1
				out.append([u, floor])
	return out


## Nothing gets past a raided, held or cut-off floor.
static func way_error(entrance: Dictionary, from: int, to: int) -> String:
	var a := Floor11.floor_index(entrance, from)
	var b := Floor11.floor_index(entrance, to)
	if a < 0 or b < 0:
		return "There is no way there."
	for i in range(mini(a, b), maxi(a, b) + 1):
		var floor: Dictionary = entrance.understrike_floors[i]
		if floor.has("raid") or floor.has("occupied_by") or i < maxi(a, b) and floor.has("blockage"):
			return "The way through B%d is blocked." % (i + 1)
	return ""


static func _load(w: SimWorld, c: Dictionary, list: Array) -> void:
	var entrance: Dictionary = w.entities[int(c.bunker)]
	var here := Floor11.floor_index(entrance, int(c.floor))
	var wait := C5.wing_rule("board")
	if not c.unit.has("cargo"):
		c.unit.cargo = []
	for pair in list:
		var u: Dictionary = pair[0]
		var from: Dictionary = pair[1]
		if from.is_empty():
			wait = maxi(wait, C5.wing_rule("board") + U.INFANTRY_STAIR_TICKS * absi(here - Floor11.floor_index(entrance, U.infantry_floor(entrance, u))))
			U.bunked_infantry(entrance).erase(u)
			for key in ["understrike_floor_id", "understrike_march", "uorder", "ustair", "ufp"]:
				u.erase(key)
		else:
			wait = maxi(wait, C5.wing_rule("tow_vehicle"))
			from.vehicles.erase(u)
			if int(from.get("room", {}).get("priority_vehicle", -1)) == int(u.id):
				from.room.erase("priority_vehicle")
		c.unit.cargo.append(u)
	c.unit.cargo.sort_custom(func(a, b): return int(a.id) < int(b.id))
	c.hold = maxi(int(c.get("hold", 0)), wait)
	Craft13._emit(w, "AirBoarding", c, {"count": list.size(), "ticks": wait})


## Back in its hangar: soldiers go to the bunker's reserve on this floor, a vehicle to the nearest free bay; one without a bay stays aboard.
static func disembark(w: SimWorld, c: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(c.bunker)]
	var stay: Array = []
	for u in c.unit.get("cargo", []):
		u.pos = entrance.pos
		if bool(u.get("wounded", false)):
			stay.append(u)   # the medical lift takes these (Hospital13._pick)
			continue
		if not Lift13.has_vehicle([u]):
			if not entrance.has("understrike_infantry"):
				entrance.understrike_infantry = []
			u.understrike_floor_id = int(c.floor)
			Squad13.rearm(w, c, u)
			entrance.understrike_infantry.append(u)
			continue
		var at := {}
		for floor in entrance.understrike_floors:
			if (floor.get("vehicles", []) as Array).size() + Floor11.reserved_bays(floor) < Floor11.arrival_bays(floor) and way_error(entrance, int(floor.id), int(c.floor)) == "":
				at = floor
				break
		if at.is_empty():
			stay.append(u)
			continue
		if not at.has("vehicles"):
			at.vehicles = []
		at.vehicles.append(u)
	U._track(w, entrance)
	c.unit.cargo = stay
	if Lift13.has_vehicle(stay):
		c.why = "Its vehicle stays aboard: this bunker has no free bay."


# ---------------------------------------------------------------- read side (pure): board fact s5.read.wing
## One aircraft for a view or a screen, wherever it is; {} for another side's.
static func craft_page(w: SimWorld, id: int, fid: int) -> Dictionary:
	var c := Craft13.craft(w, id)
	if c.is_empty() or int(c.owner) != fid:
		return {}
	var e := Craft13.unit_of(w, c)
	var T := Craft13.kind(c)
	var loads := {}
	for p in T.get("pack", {}):
		loads[p] = [int(c.am[p]), int(T.pack[p].n)]
	return {"id": id, "type": String(c.type), "name": String(T.name), "unit": String(T.unit), "building_id": int(c.bunker), "floor_id": int(c.floor), "state": String(c.state), "act": String(c.act), "leg": String(c.leg),
		"t": int(c.t), "to": String(c.to), "place": int(c.place), "level": String(c.level), "lock": bool(c.lock), "go": bool(c.go), "armed": bool(c.armed), "hold": int(c.get("hold", 0)), "leave": c.has("leave"),
		"repair": c.has("repair"), "hp": float(e.get("hp", 0.0)), "max_hp": float(e.get("max_hp", 1.0)), "fuel": int(c.fuel) / 1000, "fuel_max": int(T.fuel), "loads": loads, "mission": (c.mission as Dictionary).duplicate(true),
		"again": not (c.again as Dictionary).is_empty(), "way": String(c.way), "turn": String(c.turn), "why": String(c.why), "depth": Craft13.depth(w, c), "outside": not Craft13.below(c), "missions": T.missions}.merged(Craft13.module(c).page(w, c)).merged({"pack": String(c.get("pack", "")), "squad": Squad13.alive(w, c)})


## A factory floor for its screen and its view; {} when it is not one, or not fid's.
static func page(w: SimWorld, building: int, floor_id: int, fid: int) -> Dictionary:
	var f: Dictionary = Craft13.state(w).floors.get(floor_id, {})
	if f.is_empty() or int(f.bunker) != building or int(f.owner) != fid or not w.entities.has(building):
		return {}
	var F := C5.factory(String(f.type))
	return {"type": String(f.type), "craft": String(F.craft), "cost": C5.craft(String(F.craft)).cost, "line": (f.line as Array).duplicate(), "cell_ticks": int(F.cell_ticks), "queue": int(f.queue), "keep": int(f.keep),
		"places": places(f).size(), "bays": int(F.bays), "store": int(F.store), "halls": int(f.halls), "halls_most": int(F.hangar.most), "hall_ticks": int(f.hall_t), "hall_cost": F.hangar.cost, "deck": (f.deck as Array).duplicate(),
		"cart": int(f.cart), "repair": int(f.repair), "auto": bool(f.auto), "alarm": String(f.alarm), "crew": Squad13.crew(f), "off": String(f.off), "why": String(f.why), "build_error": build_error(w, f, 1), "locked": locked(f),
		"crafts": crafts_of(w, floor_id).map(func(c): return craft_page(w, int(c.id), fid))}


## Every aircraft of a side, by id.
static func list(w: SimWorld, fid: int) -> Array:
	return _ids(Craft13.state(w).crafts).map(func(id): return craft_page(w, id, fid)).filter(func(p): return not p.is_empty())


## Broken rules, for tests and Network13.check.
static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	var S: Dictionary = w.sys_state[KEY]
	var taken := {}
	for id in _ids(S.crafts):
		var c: Dictionary = S.crafts[id]
		var below := Craft13.below(c)
		if below == w.entities.has(id):
			errors.append("aircraft %d is %s" % [id, "in two places" if below else "nowhere"])
		if below != Craft13.BELOW.has(String(c.state)) and String(c.state) != "lift_up":
			errors.append("aircraft %d: state %s does not fit where it is" % [id, c.state])
		if not S.floors.has(int(c.floor)):
			if below and c.state != "car":                         # slice 9: MagModules13.check
				errors.append("aircraft %d stands on no floor" % id)
			continue
		var f: Dictionary = S.floors[int(c.floor)]
		var key := "%d:%d" % [c.floor, c.place]
		if taken.has(key) or not places(f).has(int(c.place)):
			errors.append("aircraft %d: hangar place %s is taken or missing" % [id, key])
		taken[key] = true
		if c.state == "tow" and int(f.cart) != id:
			errors.append("aircraft %d is towed by nobody" % id)
		if c.state in ["deck", "sink"] and not (f.deck as Array).has(id):
			errors.append("aircraft %d is not on its deck" % id)
	for id in _ids(S.floors):
		var f: Dictionary = S.floors[id]
		for who in (f.deck as Array) + [f.cart, f.repair]:
			if int(who) >= 0 and (not S.crafts.has(int(who)) or int(S.crafts[int(who)].floor) != id):
				errors.append("floor %d holds aircraft %d, which is not its own" % [id, who])
	for part in [Basilisk13, Stores13, Furies13, Hospital13]:
		errors.append_array(part.check(w))
	return errors
