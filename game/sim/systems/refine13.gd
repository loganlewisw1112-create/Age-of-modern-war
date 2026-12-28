extends RefCounted
## G13 slice 6 found materials: books of quartz and exotics, raw piles, the refinery wing (DISC-R1, DISC-03, IND-01). CONTRACTS_S6 sections 2, 4, 7, 8.
## sys_state.refine13 and refine13_books exist only when cfg.finds13 is set (setup).
##   refine13 {bunker_id: R}; R {owner, raw {quartz: n, exotics: n}, plants {work_id: P}} and, while another side has the bunker, held + held_by (raw goods
##     frozen for the side that lost it, as Stock13 freezes stock)
##   P {line "quartz" | "cell", left (work points), batch (raw units in work, already off the pile), pause}; whether it is on: work.enabled, as every wing
##   refine13_books {fid: {made, used, lost: {key: n}}}; a side's ledger of a key = made - used - lost = what lies in its bunkers and on its carriers
## Raw goods are a pile in the bunker: no stock, no freight, no price. Refined goods are made only when Storage has room for them, so none is ever lost
## to a full store. EXOTICS ARE SHOWN AS "unclassified material" (C6.MATERIAL_WORDS), never by their key.
## G12 files reach this file only through SimWorld.Refine13.

const U = preload("res://sim/systems/understrike11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "refine13"
const BOOKS := "refine13_books"
const KEYS := ["quartz", "exotics"]
const COMMANDS := ["refine13_set"]
const WING := "refinery"
const INVALID := "This order is not valid."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {}
		w.sys_state[BOOKS] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- books (as Life13's of water and medicine)
static func book(w: SimWorld, fid: int, what: String, key: String, n: int) -> void:
	if n == 0:
		return
	if not w.sys_state[BOOKS].has(fid):
		w.sys_state[BOOKS][fid] = {"made": {}, "used": {}, "lost": {}}
	var row: Dictionary = w.sys_state[BOOKS][fid][what]
	row[key] = int(row.get(key, 0)) + n


static func booked(w: SimWorld, fid: int, what: String, key: String) -> int:
	return int(w.sys_state.get(BOOKS, {}).get(fid, {}).get(what, {}).get(key, 0))


static func ledger(w: SimWorld, fid: int, key: String) -> int:
	return booked(w, fid, "made", key) - booked(w, fid, "used", key) - booked(w, fid, "lost", key)


## world.gd spend, after Life13.spent: quartz and exotics that left a side's ledger other than by a price (a lost or looted load, a destroyed bunker).
static func spent(w: SimWorld, fid: int, cost: Dictionary) -> void:
	for key in KEYS:
		book(w, fid, "lost", key, int(cost.get(key, 0)))


## A price without its quartz and exotics: what world.spend takes (Stock13.spend_at; `pay` takes the rest).
static func without(cost: Dictionary) -> Dictionary:
	if not KEYS.any(func(k): return cost.has(k)):
		return cost
	var out := cost.duplicate()
	for key in KEYS:
		out.erase(key)
	return out


## "" or why this bunker cannot pay the quartz and exotics of a price: from its own stock only.
static func can_pay(w: SimWorld, entrance: Dictionary, cost: Dictionary) -> String:
	for key in KEYS:
		var here: int = Stock13.stock_of(w, entrance, key)
		if int(cost.get(key, 0)) > here:
			return "Not enough %s in %s (%d here, %d needed)." % [C6.MATERIAL_WORDS[key], SimWorld.Network13.bunker_name(w, int(entrance.id)), here, int(cost[key])]
	return ""


## Stock13.spend_at, once can_pay said "": the quartz and exotics of a price are used.
static func pay(w: SimWorld, entrance: Dictionary, cost: Dictionary) -> void:
	for key in KEYS:
		book(w, int(entrance.owner), "used", key, Stock13.take(w, entrance, key, int(cost.get(key, 0))))


## A project given up: its quartz and exotics come back where they came from, also into a full Storage.
static func refund(w: SimWorld, entrance: Dictionary, paid: Dictionary) -> void:
	var rec := Stock13._rec(w, entrance)
	if rec.is_empty():
		return
	for key in KEYS:
		Stock13._add(rec, "stock", key, int(paid.get(key, 0)))
		book(w, int(entrance.owner), "used", key, -int(paid.get(key, 0)))


# ---------------------------------------------------------------- the raw pile
## The record of a bunker, made on first use and brought up to its owner. Not for read functions.
static func _rec(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var st: Dictionary = w.sys_state[KEY]
	var id := int(entrance.id)
	if not st.has(id):
		st[id] = {"owner": int(entrance.owner), "raw": _none(), "plants": {}}
	elif int(st[id].owner) != int(entrance.owner):
		_captured(st[id], int(entrance.owner))
	return st[id]


static func _none() -> Dictionary:
	return {"quartz": 0, "exotics": 0}


## The bunker changed hands: the old side's pile, with what was in work, is frozen for it; a side that takes its bunker back has its pile again.
static func _captured(rec: Dictionary, owner: int) -> void:
	for id in rec.plants:
		_put_back(rec, rec.plants[id])
	var pile: Dictionary = rec.raw
	if not rec.has("held"):   # a third side's own pile is not kept beside the first one's
		rec.held = pile
		rec.held_by = int(rec.owner)
	rec.raw = _none()
	rec.owner = owner
	if int(rec.held_by) == owner:
		rec.raw = rec.held
		rec.erase("held")
		rec.erase("held_by")


## Finds13: a cycle's raw goods.
static func add_raw(w: SimWorld, entrance: Dictionary, key: String, n: int) -> void:
	var rec := _rec(w, entrance)
	rec.raw[key] = int(rec.raw[key]) + n


static func raw_of(w: SimWorld, entrance: Dictionary, key: String) -> int:
	var rec: Dictionary = w.sys_state[KEY].get(int(entrance.id), {})
	return int(rec.raw[key]) if int(rec.get("owner", -1)) == int(entrance.owner) else 0


static func _put_back(rec: Dictionary, plant: Dictionary) -> void:
	var key := String(C6.LINES[plant.line].raw)
	rec.raw[key] = int(rec.raw[key]) + int(plant.batch)
	plant.batch = 0
	plant.left = 0


# ---------------------------------------------------------------- the wing
## Finished refineries of a bunker: [{floor, work}], floors from B1 down.
static func _wings(entrance: Dictionary) -> Array:
	var out: Array = []
	for floor in entrance.get("understrike_floors", []):
		for work in floor.get("works", []):
			if String(work.template) == WING and String(work.kind) == "wing" and String(work.state) == "done":
				out.append({"floor": floor, "work": work})
	return out


static func _wing(entrance: Dictionary, work_id: int) -> Dictionary:
	for wing in _wings(entrance):
		if int(wing.work.id) == work_id:
			return wing
	return {}


static func _new_plant() -> Dictionary:
	return {"line": "quartz", "left": 0, "batch": 0, "pause": ""}


## Refiners at work in the bunker, shared out to its refineries in order: {work_id: posts filled}.
static func _crews(w: SimWorld, entrance: Dictionary, wings: Array) -> Dictionary:
	var row: Array = C6.POSTS[WING][0]
	var left: int = (w.sys_state.get("people13", {}).get(int(entrance.id), {}).get("cohorts", {}).get("adult:" + String(row[0]), []) as Array).size()
	var out := {}
	for wing in wings:
		var n := mini(int(row[1]), left) if bool(wing.work.get("enabled", true)) and U.sector_operational(wing.floor) else 0   # People13 asks nobody for the others
		out[int(wing.work.id)] = n
		left -= n
	return out


## "" or why this refinery stands still, whatever lies on the pile.
static func _down(w: SimWorld, entrance: Dictionary, wing: Dictionary, filled: int) -> String:
	if wing.floor.has("raid") or wing.floor.has("occupied_by"):
		return "Raiders are on this floor."
	if not U.sector_operational(wing.floor):
		return "Crews are repairing this floor."
	if not bool(wing.work.get("enabled", true)):
		return "The refinery is off."
	if not U.bunker_has_power(w, entrance) or wing.work.has("cut13"):
		return "No power for the refinery."
	return "" if filled > 0 else "Nobody works in the refinery: build housing or free an adult."


## "" or why this bunker cannot take `n` refined goods.
static func _no_room(w: SimWorld, entrance: Dictionary, key: String, n: int) -> String:
	var cap := Stock13.capacity(w, entrance, key)
	if cap <= 0:
		return "Build a Storage first: there is nowhere to put what is refined."
	return "" if Stock13.stock_of(w, entrance, key) + n <= cap else "Storage is full: use some %s or send it to another bunker." % C6.MATERIAL_WORDS[key]


static func _out(line: Dictionary, batch: int) -> int:
	return batch / int(line.step)


## The next batch goes from the pile into the works. "" or why there is none.
static func _load(w: SimWorld, entrance: Dictionary, rec: Dictionary, plant: Dictionary) -> String:
	var line: Dictionary = C6.LINES[plant.line]
	var key := String(line.raw)
	var n := mini(int(line["in"]), int(rec.raw[key])) / int(line.step) * int(line.step)
	if n == 0:
		return "Waiting for a full cask." if String(plant.line) == "cell" else "Waiting for raw quartz."
	var why := _no_room(w, entrance, key, _out(line, n))
	if why != "":
		return why
	rec.raw[key] = int(rec.raw[key]) - n
	plant.batch = n
	plant.left = _points_of(plant)
	return ""


## Work points of a batch: C6.LAB_POINTS for each tick and post, so that a third of the crew is no broken number.
static func _points_of(plant: Dictionary) -> int:
	return int(C6.LINES[plant.line].ticks) * C6.LAB_POINTS * int(C6.POSTS[WING][0][1])


## Work points a step: C6.LAB_POINTS for each tick and refiner, and a quarter more with quartz crucibles.
static func _points(w: SimWorld, fid: int, filled: int) -> int:
	return C6.LAB_STEP * filled * C6.LAB_POINTS * (100 + SimWorld.Lab13.effect(w, fid, "refine_faster")) / 100


## One plant, once every C6.LAB_STEP ticks. A batch that is loaded works from the next step on, so a run takes exactly its time.
static func _run(w: SimWorld, entrance: Dictionary, rec: Dictionary, wing: Dictionary, plant: Dictionary, filled: int) -> String:
	if wing.floor.has("occupied_by") and int(plant.batch) > 0:   # contract section 9: the raiders wreck what is in the works; the pile stays
		plant.batch = 0
		plant.left = 0
	var why := _down(w, entrance, wing, filled)
	if why != "":
		return why
	if int(plant.batch) == 0:
		return _load(w, entrance, rec, plant)
	plant.left = maxi(0, int(plant.left) - _points(w, int(entrance.owner), filled))
	if int(plant.left) > 0:
		return ""
	var line: Dictionary = C6.LINES[plant.line]
	var key := String(line.raw)
	var n := _out(line, int(plant.batch))
	why = _no_room(w, entrance, key, n)
	if why != "":
		return why   # the finished batch waits in the works
	book(w, int(entrance.owner), "made", key, n)
	Stock13.put(w, entrance, key, n)
	plant.batch = 0
	w.emit("Refine13Done", {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": int(wing.floor.id), "work_id": int(wing.work.id),
		"key": key, "amount": n})
	return _load(w, entrance, rec, plant)


## Network13.tick, after Lab13 (only with finds13 on): each bunker once every C6.LAB_STEP ticks, on its own tick.
static func tick(w: SimWorld) -> void:
	for id in _sorted(w.sys_state.network13.bunkers):
		if (w.tick + int(id)) % C6.LAB_STEP != 0:
			continue
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty():
			continue
		var wings := _wings(entrance)
		if wings.is_empty() and not w.sys_state[KEY].has(id):
			continue
		var rec := _rec(w, entrance)
		if not SimWorld.Network13.plays(w, int(entrance.owner)) or int(w.sys_state.network13.bunkers[id].owner) != int(entrance.owner):
			continue   # taken by a side that cannot use it: all of it stands (or taken this very second: Network13 has not turned its stock over yet)
		var crews := _crews(w, entrance, wings)
		for work_id in _sorted(rec.plants):
			if not crews.has(work_id):   # filled in or wrecked: what was in work lies on the pile again
				_put_back(rec, rec.plants[work_id])
				rec.plants.erase(work_id)
		for wing in wings:
			var work_id := int(wing.work.id)
			if not rec.plants.has(work_id):
				rec.plants[work_id] = _new_plant()
			rec.plants[work_id].pause = _run(w, entrance, rec, wing, rec.plants[work_id], int(crews[work_id]))


## Network13.on_entrance_destroyed: the raw pile goes with the bunker (it is in no book); refined goods: Stock13.on_destroyed.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary) -> void:
	w.sys_state[KEY].erase(int(entrance.id))


# ---------------------------------------------------------------- orders
## True when this side has proved a find that gives `material`.
static func supported(w: SimWorld, fid: int, material: String) -> bool:
	return C6.KINDS.keys().any(func(kind): return String(C6.KINDS[kind].material) == material and SimWorld.Finds13._supports(w, fid, kind))


## refine13_set {work_id, line, on}: one of line and on, or both.
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var wing := _wing(entrance, int(cmd.get("work_id", -1)))
	if wing.is_empty():
		return "Select a finished refinery."
	if not cmd.has("line") and not cmd.has("on") or (cmd.has("line") and not C6.LINES.has(cmd.line)):
		return INVALID
	var line := _line(w, entrance, wing)
	var to := String(cmd.get("line", line))
	if to != line and not supported(w, int(cmd.issuer), String(C6.LINES[to].raw)):
		return "Prove a quartz find in a Geology Lab first." if to == "quartz" else "Prove a find of unclassified material in a Geology Lab first."
	if to == line and bool(cmd.get("on", _is_on(wing))) == _is_on(wing):
		return "This is already set."
	return ""


static func _is_on(wing: Dictionary) -> bool:
	return bool(wing.work.get("enabled", true))


static func _line(w: SimWorld, entrance: Dictionary, wing: Dictionary) -> String:
	return String(w.sys_state[KEY].get(int(entrance.id), {}).get("plants", {}).get(int(wing.work.id), _new_plant()).line)


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	var wing := _wing(entrance, int(cmd.work_id))
	var rec := _rec(w, entrance)
	var work_id := int(wing.work.id)
	if not rec.plants.has(work_id):
		rec.plants[work_id] = _new_plant()
	var plant: Dictionary = rec.plants[work_id]
	if String(cmd.get("line", plant.line)) != String(plant.line):
		_put_back(rec, plant)   # another line: what was in work goes back on the pile
		plant.line = String(cmd.line)
	if cmd.has("on"):
		wing.work.erase("enabled")
		if not bool(cmd.on):
			wing.work.enabled = false


# ---------------------------------------------------------------- read functions: pure, {} for a side that may not see
## {raw {quartz, exotics}, stock {..}, room {..: what Storage takes}, words {key: name}, machines [{id, def, name, floor_id, find_id (-1: free)}],
##  plants [{work_id, floor_id, line, line_name, on, pause, batch, percent, seconds (-1 while it stands), posts, filled, orders {"quartz", "cell", "on", "off"}}]}
static func page(w: SimWorld, fid: int, bunker_id: int) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	if not on(w) or not SimWorld.Network13.plays(w, fid) or int(entrance.get("owner", -1)) != fid:
		return {}
	var out := {"raw": {}, "stock": {}, "room": {}, "words": {}, "machines": SimWorld.Finds13.machines(w, entrance), "plants": []}
	for key in KEYS:
		out.raw[key] = raw_of(w, entrance, key)
		out.stock[key] = Stock13.stock_of(w, entrance, key)
		out.room[key] = Stock13.capacity(w, entrance, key)
		out.words[key] = C6.MATERIAL_WORDS[key]
	var wings := _wings(entrance)
	var crews := _crews(w, entrance, wings)
	var plants: Dictionary = w.sys_state[KEY].get(bunker_id, {}).get("plants", {})
	for wing in wings:
		var id := int(wing.work.id)
		var plant: Dictionary = plants.get(id, _new_plant())
		var why := _down(w, entrance, wing, int(crews[id]))
		why = why if why != "" else String(plant.pause)
		var line: Dictionary = C6.LINES[plant.line]
		var total := _points_of(plant)
		var ask := {"type": "refine13_set", "issuer": fid, "building_id": bunker_id, "work_id": id}
		out.plants.append({"work_id": id, "floor_id": int(wing.floor.id), "line": String(plant.line), "line_name": String(line.name), "on": _is_on(wing), "pause": why,
			"batch": int(plant.batch), "percent": (total - int(plant.left)) * 100 / total if int(plant.batch) > 0 else 0,
			"seconds": -1 if why != "" or int(plant.batch) == 0 else ceili(float(plant.left) / maxi(1, _points(w, fid, int(crews[id]))) * C6.LAB_STEP * SimWorld.DT),
			"posts": int(C6.POSTS[WING][0][1]), "filled": int(crews[id]),
			"orders": {"quartz": validate(w, ask.merged({"line": "quartz"}), entrance), "cell": validate(w, ask.merged({"line": "cell"}), entrance),
				"on": validate(w, ask.merged({"on": true}), entrance), "off": validate(w, ask.merged({"on": false}), entrance)}})
	return out
