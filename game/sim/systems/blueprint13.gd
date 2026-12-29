extends RefCounted
## G13 slice 7 TPL-01, TPL-02 below ground: bunker blueprints (CONTRACTS_S7 section 7.5). A blueprint is the layout of a bunker as a list of parts; on another
## bunker it becomes a plan that issues the NORMAL orders one after the other (SimWorld.submit, so with their own checks, prices and refunds). A plan never pays,
## refunds, digs or places anything itself, and holds no money.
##   sys_state.blueprint13 {ver 1, next, sides {fid {bid {id, name, v, parts}}}, jobs {bunker_id {id, owner, bid, name, parts, state, quote, at, why, told, mode,
##   due}}}: made with the first blueprint or plan, so a match without one has no key.
##   part  {n (1, 2, ..), kind, floor (1 = B1), needs [n]} and, by kind: room, full, wing: type | wing, stair: x, y | corridor, gallery: cells [Vector2i] in dig
##         order, from_hall, to_hall | floor (dig B<floor>) and rear (the rear stairway from B<floor> down): nothing more
##   job.state, one word a part: open | work (ordered and being built) | done (built by the plan) | had (stood there before) | skip (left out by the player) | no
##         (could not be built when the plan was made) | cut (begun, then withdrawn by the player) | gone (built, then removed)
##   job.quote: the price of each part the player last saw. job.at: the part it works on or waits for. job.told: what it last reported.
## Not copied: links, portals, stations, stock, people, guards, switches, damage, exits, unfinished work.
## Hidden: the rock below the last surveyed floor is not known. check() then names the lowest price (`cost`) and the highest (`most`), and the plan surveys first.
## Names: SimWorld.Design13.plain_name. Unknown fields of a shared file: SimWorld.Design13.only_keys.

const CS7 = preload("res://sim/systems/content13_s7.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const KEY := "blueprint13"
const IMPORT_VER := 1
const PARTS_MAX := 600        # of one blueprint
const CHECK_EVERY := 20       # ticks between two looks of a waiting plan
const PRICE_RISE := 125       # percent of the price seen; above it the plan asks first
const SOFT := "soft rock"
const WORST := "fault"
const DIG_TICKS := {"soft rock": 40, "hard rock": 60, "fault": 90}   # Understrike11.apply_command, a floor of depth 1
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const FIELDS := {"floor": [], "rear": [], "room": ["type"], "full": ["type"], "wing": ["type", "x", "y"], "stair": ["x", "y"],
	"corridor": ["cells", "from_hall", "to_hall"], "gallery": ["cells", "from_hall", "to_hall"]}

const NAME_WORDS := "Give the blueprint a name of 1 to 24 letters."
const NAME_TAKEN := "You already have a blueprint with that name."
const GONE := "That blueprint is gone."
const NO_PLAN := "This bunker follows no plan."
const NOTHING := "Nothing of this blueprint can be built here."
const BY_HAND := "This floor is built by hand."
const TERMINAL_BY_HAND := "The maglev terminal, its modules and its tracks are built by hand."   # slice 9
const LEFT_OUT := "Left out."
const BUILDING := "Being built now."
const SURVEY := "Needs a survey first: the plan orders it. The rock below is not known, so the price can rise."
const NOT_A_FILE := "This is not a blueprint file."


# ================================================================ state
static func _plays(w: SimWorld, fid: int) -> bool:
	return SimWorld.Design13.plays(w, fid)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _state(w: SimWorld) -> Dictionary:
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"ver": 1, "next": 1, "sides": {}, "jobs": {}}
	return w.sys_state[KEY]


## Side fid's saved blueprints {bid: blueprint}. Read only.
static func _saved(w: SimWorld, fid: int) -> Dictionary:
	return w.sys_state.get(KEY, {}).get("sides", {}).get(fid, {}) if _plays(w, fid) else {}


## A copy of one blueprint {id, name, v, parts}: a saved one of side fid by its number, a built-in one by its word; {} when there is none.
static func blueprint(w: SimWorld, fid: int, bid: Variant) -> Dictionary:
	if bid is String:
		return ({"id": bid, "name": CS7.BUILT_IN[bid].name, "v": 1, "parts": CS7.BUILT_IN[bid].parts} as Dictionary).duplicate(true) if CS7.BUILT_IN.has(bid) else {}
	return (_saved(w, fid).get(bid, {}) as Dictionary).duplicate(true)


## Every blueprint side fid can use, its own first: [{id, name, built_in, parts (how many), floors (how deep)}].
static func list(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not _plays(w, fid):
		return out
	for bid in _sorted(_saved(w, fid)) + CS7.BUILT_IN.keys():
		var b := blueprint(w, fid, bid)
		out.append({"id": bid, "name": b.name, "built_in": bid is String, "parts": b.parts.size(), "floors": _depth(b.parts)})
	return out


static func _depth(parts: Array) -> int:
	var deep := 1
	for p in parts:
		deep = maxi(deep, int(p.floor) + int(String(p.kind) in ["stair", "rear"]))
	return deep


## A copy of the plan of this bunker, or {}.
static func job_of(w: SimWorld, bunker_id: int) -> Dictionary:
	return (w.sys_state.get(KEY, {}).get("jobs", {}).get(bunker_id, {}) as Dictionary).duplicate(true)


# ================================================================ copying
## The finished layout of a bunker as parts, each after the parts it needs.
static func copy_parts(entrance: Dictionary) -> Array:
	var out: Array = []
	var floors: Array = entrance.get("understrike_floors", [])
	var left: Array = []   # [floor index, work], in the order they were dug
	for i in floors.size():
		for work in floors[i].get("works", []):
			if _copied(work):
				left.append([i, work])
	left.sort_custom(func(a, b): return int(a[1].id) < int(b[1].id))
	var base: Array = []   # the part that digs each floor, 0 for B1
	var dug: Array = []    # {cell: part} of each floor
	for i in floors.size():
		dug.append({})
		base.append(0 if i == 0 else _add(out, {"kind": "floor", "floor": i + 1}, [base[i - 1]]))
		var room: Dictionary = floors[i].get("room", {})
		if not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0:
			var n := _add(out, {"kind": "room", "floor": i + 1, "type": String(room.type)}, [base[i]])
			if (CS7.PART_ORDERS.full.types as Array).has(room.get("full13", "")):
				_add(out, {"kind": "full", "floor": i + 1, "type": String(room.full13)}, [n])
		if i > 0 and Floor11.rear_stair_ready(floors[i - 1]):
			_add(out, {"kind": "rear", "floor": i}, [base[i - 1], base[i]])
		var later: Array = []
		var shut := {}   # floors with a work that waits for the next floor: what was dug after it stays behind it
		for row in left:
			var at := int(row[0])
			var low := at + int(String(row[1].kind) == "stair")
			if low > i or shut.has(at) or shut.has(low):
				shut[at] = true
				shut[low] = true
				later.append(row)
			else:
				_copy_work(out, floors, base, dug, at, row[1])
		left = later
	return out


static func _copied(work: Dictionary) -> bool:
	match String(work.kind):
		"corridor", "gallery":
			return String(work.state) == "done" and not (work.cells as Array).is_empty()
		"wing":
			return String(work.state) == "done" and (CS7.PART_ORDERS.wing.types as Array).has(String(work.template))
		"stair":
			return String(work.state) == "done" and bool(work.get("linked", false))
	return false   # the foot of a stairway comes with the stairway


static func _add(out: Array, part: Dictionary, needs: Array) -> int:
	var need: Array = []
	for n in needs:
		if int(n) > 0 and not need.has(int(n)):
			need.append(int(n))
	need.sort()
	var row := {"n": out.size() + 1}
	row.merge(part)
	row.needs = need
	out.append(row)
	return out.size()


static func _copy_work(out: Array, floors: Array, base: Array, dug: Array, at: int, work: Dictionary) -> void:
	var cells: Array = work.cells
	var doors: Array = work.doors
	match String(work.kind):
		"wing":
			var n := _add(out, {"kind": "wing", "floor": at + 1, "type": String(work.template), "x": int(work.origin.x), "y": int(work.origin.y)},
				[base[at], 0 if not doors.is_empty() else _joint(dug[at], cells)])
			_mark(dug[at], cells, n)
		"stair":
			var foot: Dictionary = Works.find_work(floors[at + 1], int(work.get("link", -1)))
			var n := _add(out, {"kind": "stair", "floor": at + 1, "x": int(work.origin.x), "y": int(work.origin.y)},
				[base[at], base[at + 1], 0 if not doors.is_empty() else _joint(dug[at], cells),
				0 if not (foot.get("doors", []) as Array).is_empty() else _joint(dug[at + 1], foot.get("cells", []))])
			_mark(dug[at], cells, n)
			_mark(dug[at + 1], foot.get("cells", []), n)
		_:   # one straight run after the other: what a withdrawn wing leaves behind is no single line
			for run in _runs(cells):
				var from: bool = doors.has(run[0])
				var n := _add(out, {"kind": String(work.kind), "floor": at + 1, "cells": run, "from_hall": from, "to_hall": run.size() > 1 and doors.has(run.back())},
					[base[at], 0 if from else _joint(dug[at], run)])
				_mark(dug[at], run, n)


static func _mark(dug: Dictionary, cells: Array, n: int) -> void:
	for c in cells:
		dug[c] = n


## The first part a passage without a door of its own starts from, 0 when none was copied.
static func _joint(dug: Dictionary, cells: Array) -> int:
	var best := 0
	if not cells.is_empty():
		for d in DIRS:
			var n := int(dug.get(cells[0] + d, 0))
			if n > 0 and (best == 0 or n < best):
				best = n
	return best


static func _runs(cells: Array) -> Array:
	var out: Array = []
	for c in cells:
		if out.is_empty() or _apart(out.back().back(), c) != 1:
			out.append([])
		out.back().append(c)
	return out


static func _apart(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


# ================================================================ orders
static func _name_error(w: SimWorld, fid: int, name: String) -> String:
	if not SimWorld.Design13.plain_name(name):
		return NAME_WORDS
	var mine := name.strip_edges().to_lower()
	return NAME_TAKEN if list(w, fid).any(func(b): return String(b.name).to_lower() == mine) else ""


## Network13.validate_command for the blueprint13_* orders. entrance is {} for blueprint13_delete, the only one without a bunker.
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var job := job_of(w, int(entrance.get("id", -1)))
	match String(cmd.type):
		"blueprint13_copy":
			var err := _name_error(w, fid, cmd.name)
			if err != "":
				return err
			if _saved(w, fid).size() >= CS7.BLUEPRINTS_MAX:
				return "You can keep %d blueprints. Delete one first." % CS7.BLUEPRINTS_MAX
			var size := copy_parts(entrance).size()
			if size > PARTS_MAX:
				return "This bunker has too many works for one blueprint (%d parts at most)." % PARTS_MAX
			return "" if size > 0 else "This bunker has nothing to copy yet."
		"blueprint13_delete":
			if CS7.BUILT_IN.has(cmd.blueprint_id):
				return "A built-in blueprint cannot be deleted."
			return "" if _saved(w, fid).has(cmd.blueprint_id) else GONE
		"blueprint13_go":
			var b := blueprint(w, fid, cmd.blueprint_id)
			if b.is_empty():
				return GONE
			if not job.is_empty():
				return "This bunker already follows a plan. Cancel it first."
			return _start_error(w, entrance, b.parts, cmd.skip)
		"blueprint13_change":
			return NO_PLAN if job.is_empty() else _start_error(w, entrance, job.parts, cmd.skip)
		"blueprint13_cancel":
			return NO_PLAN if job.is_empty() else ""
	return "Unknown blueprint order."


static func _start_error(w: SimWorld, entrance: Dictionary, parts: Array, skip: Array) -> String:
	for n in skip:
		if int(n) < 1 or int(n) > parts.size():
			return "This blueprint has no part %d." % int(n)
	return "" if _check(w, entrance, parts, skip).parts.any(func(p): return String(p.state) in ["ready", "later"]) else NOTHING


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	var fid := int(cmd.issuer)
	var st := _state(w)
	var id := int(entrance.get("id", -1))
	match String(cmd.type):
		"blueprint13_copy":
			var bid := int(st.next)
			st.next = bid + 1
			if not st.sides.has(fid):
				st.sides[fid] = {}
			st.sides[fid][bid] = {"id": bid, "name": String(cmd.name).strip_edges(), "v": 1, "parts": copy_parts(entrance).duplicate(true)}
			w.emit("Blueprint13Copied", {"owners": [fid], "building_id": id, "blueprint_id": bid, "name": st.sides[fid][bid].name})
		"blueprint13_delete":
			var name := String(st.sides[fid][cmd.blueprint_id].name)
			st.sides[fid].erase(cmd.blueprint_id)
			if st.sides[fid].is_empty():
				st.sides.erase(fid)
			w.emit("Blueprint13Deleted", {"owners": [fid], "blueprint_id": cmd.blueprint_id, "name": name})
		"blueprint13_go":
			var b := blueprint(w, fid, cmd.blueprint_id)
			st.jobs[id] = {"id": id, "owner": fid, "bid": cmd.blueprint_id, "name": b.name, "parts": b.parts, "state": [], "quote": [], "at": 0, "why": "", "told": "",
				"mode": "", "due": 0}
			_take_on(w, entrance, st.jobs[id], cmd.skip, cmd.now)
		"blueprint13_change":
			_take_on(w, entrance, st.jobs[id], cmd.skip, cmd.now)
		"blueprint13_cancel":
			_stop(w, id, "cancelled")


## The plan as the player sees it now: what is left out, today's prices as the accepted ones; `now` false: nothing more is ordered.
static func _take_on(w: SimWorld, entrance: Dictionary, job: Dictionary, skip: Array, now: bool) -> void:
	var old: Array = job.state
	job.state = []
	job.quote = []
	for row in _check(w, entrance, job.parts, skip).parts:
		var i := int(row.n) - 1
		var word := "open"
		if row.state == "there":
			word = "done" if i < old.size() and old[i] in ["done", "work"] else "had"
		elif row.has("skip"):
			word = "skip"
		elif row.state == "no":
			word = "no"
		elif row.has("now") and i < old.size() and old[i] == "work":
			word = "work"
		job.state.append(word)
		job.quote.append((row.cost as Dictionary).duplicate())
	job.at = 0
	job.why = ""
	job.told = ""
	job.mode = "now" if now else "plan"
	job.due = w.tick
	w.emit("Blueprint13Started", {"owners": [int(job.owner)], "building_id": int(job.id), "name": job.name, "mode": job.mode, "changed": not old.is_empty()})


## The plan ends before its last part. What crews have begun goes on as normal work.
static func _stop(w: SimWorld, bunker_id: int, why: String) -> void:
	var jobs: Dictionary = w.sys_state.get(KEY, {}).get("jobs", {})
	if not jobs.has(bunker_id):
		return
	var job: Dictionary = jobs[bunker_id]
	jobs.erase(bunker_id)
	w.emit("Blueprint13Stopped", {"owners": [int(job.owner)], "building_id": bunker_id, "name": job.name, "why": why})


# ================================================================ the running plan
## Network13.tick, after Retrofit13.tick, only with design13 on.
static func tick(w: SimWorld) -> void:
	var jobs: Dictionary = w.sys_state.get(KEY, {}).get("jobs", {})
	if jobs.is_empty():
		return
	for id in _sorted(jobs):
		var job: Dictionary = jobs[id]
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty() or (entrance.get("understrike_floors", []) as Array).is_empty():
			_stop(w, id, "destroyed")
		elif int(entrance.owner) != int(job.owner) or not _plays(w, int(job.owner)) or not bool(w.factions[int(job.owner)].alive):
			_stop(w, id, "lost")
		elif job.mode == "now" and w.tick >= int(job.due):
			job.due = w.tick + CHECK_EVERY
			_run(w, entrance, job)


## One look: the part at work goes on, or the next part is ordered, or the plan says what it waits for.
static func _run(w: SimWorld, entrance: Dictionary, job: Dictionary) -> void:
	if int(job.at) > 0 and job.state[int(job.at) - 1] == "work":
		var here := _present(w, entrance, job.parts[int(job.at) - 1])
		if here.state == "now":
			_wait(w, job, int(job.at), here.why)
			return
	var skip: Array = []
	for i in job.state.size():
		if job.state[i] == "skip":
			skip.append(i + 1)
	var rows: Array = _check(w, entrance, job.parts, skip).parts
	var busy := {}
	for row in rows:
		var i := int(row.n) - 1
		var was := String(job.state[i])
		if row.state == "there":
			if was in ["open", "work", "no", "cut"]:
				job.state[i] = "done"
				w.emit("Blueprint13PartDone", {"owners": [int(job.owner)], "building_id": int(job.id), "n": int(row.n), "words": row.words})
			elif was == "gone":
				job.state[i] = "done"
		elif was == "skip":
			continue
		elif row.has("now"):
			job.state[i] = "work"
			if busy.is_empty():
				busy = row
		elif was == "work":
			job.state[i] = "cut"
		elif was in ["done", "had"]:
			job.state[i] = "gone"
	if not busy.is_empty():
		_wait(w, job, int(busy.n), "" if busy.why == BUILDING else busy.why)
		return
	_next(w, job, rows)


## Orders the first part that is ready. Money is kept for the first part that lacks it: no cheaper one overtakes it. A part that waits for something else is
## passed by for now and looked at again next time.
static func _next(w: SimWorld, job: Dictionary, rows: Array) -> void:
	var wait := {}
	var never := {}
	for row in rows:
		var i := int(row.n) - 1
		var why := ""
		match String(job.state[i]):
			"skip", "done", "had":
				continue
			"cut":
				why = "You withdrew part %d (%s). Order it again with Build Now, or leave it out." % [int(row.n), row.words]
			"gone":
				why = "Part %d (%s) was removed after it was built. Order it again with Build Now, or leave it out." % [int(row.n), row.words]
			"no":
				if row.state == "no":
					continue
				job.state[i] = "open"   # it can be built after all
				job.quote[i] = (row.cost as Dictionary).duplicate()
		if why == "" and row.state == "no":
			if never.is_empty():
				never = {"n": int(row.n), "why": "Part %d (%s) cannot be built now: %s Leave it out or cancel the plan." % [int(row.n), row.words, row.why]}
			continue
		if why == "" and risen(job.quote[i], row.cost):
			why = "Part %d (%s) now costs %s instead of %s. Accept it with Build Now, or leave it out." % [int(row.n), row.words, price_words(row.cost), price_words(job.quote[i])]
		if why == "" and (row.state == "ready" or row.has("survey")):
			w.submit(row.cmd)
			job.at = int(row.n)
			job.why = ""
			job.told = ""
			job.due = w.tick + 1
			return
		if wait.is_empty():
			wait = {"n": int(row.n), "why": why if why != "" else String(row.why)}
			if row.has("money"):
				wait.kind = "money"
		if why == "" and row.has("money"):
			break
	if wait.is_empty():
		wait = never
	if wait.is_empty():
		_done(w, job)
	else:
		_wait(w, job, int(wait.n), wait.why, String(wait.get("kind", wait.why)))


## Notes the reason a plan stands still ("" = it is at work) and reports it once.
static func _wait(w: SimWorld, job: Dictionary, n: int, why: String, kind := "") -> void:
	job.at = n
	job.why = why
	var told := "" if why == "" else "%d|%s" % [n, kind if kind != "" else why]
	if told != "" and told != String(job.told):
		w.emit("Blueprint13Waits", {"owners": [int(job.owner)], "building_id": int(job.id), "n": n, "why": why})
	job.told = told


static func _done(w: SimWorld, job: Dictionary) -> void:
	var words: Array = job.state
	w.emit("Blueprint13Done", {"owners": [int(job.owner)], "building_id": int(job.id), "name": job.name, "built": words.count("done"),
		"skipped": words.count("skip") + words.count("no")})
	w.sys_state[KEY].jobs.erase(int(job.id))


## True when a part costs more than PRICE_RISE percent of the price the player saw, in any good.
static func risen(seen: Dictionary, cost: Dictionary) -> bool:
	for k in cost:
		if int(cost[k]) * 100 > int(seen.get(k, 0)) * PRICE_RISE:
			return true
	return false


static func price_words(cost: Dictionary) -> String:
	var out: Array[String] = []
	for k in SimWorld.LEDGER_KEYS:
		if int(cost.get(k, 0)) > 0:
			out.append("%d %s" % [int(cost[k]), String(k).replace("_", " ")])
	return ", ".join(out) if not out.is_empty() else "nothing"


## Network13.on_entrance_destroyed, before its floors go.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, _killer: int) -> void:
	_stop(w, int(entrance.id), "destroyed")


## Network13.tick, when a bunker has a new owner.
static func on_capture(w: SimWorld, entrance: Dictionary, _from: int, _to: int) -> void:
	_stop(w, int(entrance.id), "lost")


# ================================================================ the check
## {parts [{n, kind, floor, words, state ready|later|there|no, why, cost, seconds}], cost, most, missing} of a blueprint on this bunker's ground. Pure.
## A row may also have: now (true: crews are at it; its cost is paid, seconds = what is left), skip (left out), money (only the price is missing), survey,
## most (highest price while the rock is unknown), cmd (the order the plan would give). cost, most: the parts still to be paid. missing: what the side lacks.
static func check(w: SimWorld, entrance: Dictionary, bp: Dictionary, skip: Array) -> Dictionary:
	return _check(w, entrance, bp.get("parts", []), skip)


static func _check(w: SimWorld, entrance: Dictionary, parts: Array, skip: Array) -> Dictionary:
	var out := {"parts": [], "cost": {}, "most": {}, "missing": {}}
	var fid := int(entrance.get("owner", -1))
	if not _plays(w, fid) or (entrance.get("understrike_floors", []) as Array).is_empty():
		return out
	var ahead := entrance.duplicate()   # the bunker as it will be when the parts so far stand: floors, rooms and works only
	ahead.understrike_floors = (entrance.understrike_floors as Array).map(func(f): return (f as Dictionary).merged({"works": (f.get("works", []) as Array).duplicate()}, true))
	for part in parts:
		var row := {"n": int(part.n), "kind": String(part.kind), "floor": int(part.floor), "words": words(part), "state": "no", "why": "", "cost": {}, "seconds": 0}
		var here := _present(w, entrance, part)
		if here.state == "there":
			row.state = "there"
			row.why = "Already there."
		elif skip.has(int(part.n)):
			row.why = LEFT_OUT
			row.skip = true
		elif here.state == "now":
			row.merge({"state": "later", "why": here.why if here.why != "" else BUILDING, "seconds": here.seconds, "now": true}, true)
			if part.kind == "floor":
				_dig_ahead(ahead, int(part.floor))
		else:
			_judge(w, entrance, ahead, part, row, out.parts)
		out.parts.append(row)
		if row.state in ["ready", "later"]:
			_sum(out.cost, row.cost)
			_sum(out.most, row.get("most", row.cost))
	if not w.factions[fid].has("unlimited"):
		for k in out.cost:
			var short: int = int(out.cost[k]) - w._balance(w.factions[fid], k)
			if short > 0:
				out.missing[k] = short
	return out


static func _sum(into: Dictionary, cost: Dictionary) -> void:
	for k in cost:
		into[k] = int(into.get(k, 0)) + int(cost[k])


## A floor that is not dug yet, for the parts that go onto it.
static func _dig_ahead(ahead: Dictionary, depth: int) -> void:
	if (ahead.understrike_floors as Array).size() == depth - 1:
		var at: Vector2i = ahead.cell
		ahead.understrike_floors.append({"id": -depth, "origin": Vector3i(at.x, -depth, at.y), "works": []})


## What stands of a part, or is being built: {state "there" | "now" | "", why (it stands still because), seconds left}.
static func _present(w: SimWorld, entrance: Dictionary, part: Dictionary) -> Dictionary:
	var floors: Array = entrance.understrike_floors
	var at := int(part.floor) - 1
	if part.kind == "floor":
		if at < floors.size():
			return _here("there")
		var job: Dictionary = w.sys_state.get(U.JOBS, {}).get(int(entrance.id), {})
		if job.is_empty() or int(job.depth) != at + 1:
			return _here("")
		var stop := ""
		if not U._shaft_operational(entrance):
			stop = "Excavation paused. Restore the damaged shaft."
		elif not U.bunker_has_power(w, entrance):
			stop = "Excavation paused. Restore surface power."
		return _here("now", stop, U._remaining_ticks(w, job))
	if at >= floors.size():
		return _here("")
	var floor: Dictionary = floors[at]
	var room: Dictionary = floor.get("room", {})
	match String(part.kind):
		"room":
			if room.get("type", "") != part.type:
				return _here("")
			var left := int(room.get("remaining_ticks", 0))
			return _here("there") if left == 0 else _here("now", _pause(w, entrance, floor), left)
		"full":
			if room.get("full13", "") == part.type:
				return _here("there")
			var up: Dictionary = room.get("up13", {})
			if up.get("type", "") != part.type:
				return _here("")
			return _here("now", String(up.get("reason", "")), int(up.ticks) + (int(up.total) / 3 if up.phase == "dig" else 0))
		"rear":
			if Floor11.rear_stair_ready(floor):
				return _here("there")
			return _here("now", _pause(w, entrance, floor), int(floor.rear_stair.remaining_ticks)) if floor.has("rear_stair") else _here("")
		"wing", "stair":
			for work in floor.get("works", []):
				if work.kind == part.kind and work.template == part.get("type", "") and work.origin == Vector2i(int(part.x), int(part.y)):
					return _work_here(w, entrance, floor, work)
			return _here("")
	var cells := _passage(floor, part.kind)
	var undug: Array = (part.cells as Array).filter(func(c): return int(cells.get(c, 0)) < 2)
	if undug.is_empty():
		return _here("there")
	if undug.all(func(c): return cells.has(c)):
		for work in floor.get("works", []):
			if work.state != "done" and (work.cells as Array).has(undug[0]):
				return _work_here(w, entrance, floor, work)
	return _here("")


static func _here(state: String, why := "", ticks := 0) -> Dictionary:
	return {"state": state, "why": why, "seconds": ceili(ticks * SimWorld.DT)}


## The cells of this floor's passages of one kind: 2 = dug, 1 = planned.
static func _passage(floor: Dictionary, kind: String) -> Dictionary:
	return Works.cells_state({"works": (floor.get("works", []) as Array).filter(func(work): return work.kind == kind)})


static func _work_here(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary) -> Dictionary:
	var pairs := [[floor, work]]
	if work.kind == "stair":
		if bool(work.get("linked", false)):
			return _here("there")
		var below: Dictionary = entrance.understrike_floors[Floor11.floor_index(entrance, int(floor.id)) + 1]
		pairs.append([below, Works.find_work(below, int(work.get("link", -1)))])
	elif work.state == "done":
		return _here("there")
	var why := ""
	var ticks := 0
	for pair in pairs:
		var item: Dictionary = pair[1]
		if item.is_empty():
			continue
		if item.state == "fault":
			why = "The crew has met a fault on B%d: approve the shoring there, or withdraw the work." % (Floor11.floor_index(entrance, int(pair[0].id)) + 1)
		elif why == "" and item.state != "done":
			why = _pause(w, entrance, pair[0])
		var left := ((item.cells as Array).size() - int(item.done)) * 16 + int(item.get("fit_ticks", 0))
		if item.state in ["digging", "fault"] and item.kind in ["wing", "stair", "foot"]:
			left += int(Works.template_def(item.template).fit_ticks) if item.kind == "wing" else Works.STAIR_FIT_TICKS
		ticks = maxi(ticks, left)
	return _here("now", why, ticks)


## Why crews on this floor stand still, "" when they work.
static func _pause(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	if floor.has("raid") or not U.sector_operational(floor):
		return "Paused: secure and repair B%d." % (Floor11.floor_index(entrance, int(floor.id)) + 1)
	if not U.bunker_has_power(w, entrance):
		return "Paused: restore bunker power."
	if U._shut13(floor.get("room", {})) and int(floor.get("room", {}).get("remaining_ticks", 0)) > 0:
		return "Paused: this floor is switched off."
	return ""


## State, reason, price and order of a part that does not stand yet. What can never be built here as things are is `no`; whatever else the game's own check of
## the order refuses is `later`, with its sentence.
static func _judge(w: SimWorld, entrance: Dictionary, ahead: Dictionary, part: Dictionary, row: Dictionary, rows: Array) -> void:
	var first := 0
	for n in part.needs:
		var need: Dictionary = rows[int(n) - 1]
		if need.state == "no":
			row.why = "Needs part %d." % int(n)
			return
		if first == 0 and need.state != "there":
			first = int(n)
	var at := int(part.floor) - 1
	var deep: int = ahead.understrike_floors.size()
	var lowest := at - 1 if part.kind == "floor" else at + int(part.kind in ["stair", "rear"])
	if lowest >= deep:
		row.why = "B%d is not dug." % (lowest + 1)
		return
	var cmd := {"type": CS7.PART_ORDERS[part.kind].order, "issuer": int(entrance.owner), "building_id": int(entrance.id)}
	var local := false   # paid from this bunker's own stock first
	var why := ""
	match String(part.kind):
		"floor":
			_judge_floor(w, entrance, ahead, part, row, cmd)
			if first > 0:
				row.why = "Part %d comes first." % first
				_unready(row)
			return
		"room":
			why = _room_error(w, ahead, at, part.type)
			cmd.room = part.type
			local = SimWorld.Life13.C3.FLOORS.has(part.type)
			if why == "":
				var def := U.room_def(part.type)
				row.cost = (def.cost as Dictionary).duplicate()
				row.seconds = ceili(int(def.get("ticks", U.ROOM_BUILD_TICKS)) * SimWorld.DT)
				ahead.understrike_floors[at].room = {"id": -1, "type": part.type, "remaining_ticks": 0}
		"full":
			why = _full_error(w, ahead, at, part.type)
			local = true
			if why == "":
				row.cost = (FloorTypes13.TYPES[part.type].cost as Dictionary).duplicate()
				row.seconds = ceili(int(FloorTypes13.TYPES[part.type].ticks) * SimWorld.DT)
				ahead.understrike_floors[at].room = (ahead.understrike_floors[at].room as Dictionary).merged({"full13": part.type}, true)
		"rear":
			var item := FloorTypes13.hall_item_at(_full_of(ahead.understrike_floors[at]), [float(Floor11.REAR.position.x), float(Floor11.REAR.position.y),
				float(Floor11.REAR.size.x), float(Floor11.REAR.size.y)])
			why = "The %s stands where the rear stairway goes." % item if item != "" else ""
			row.cost = (Floor11.STAIR_COST as Dictionary).duplicate()
			row.seconds = ceili(Floor11.STAIR_TICKS * SimWorld.DT)
		_:
			why = _judge_work(w, ahead, at, part, row, cmd)
	if why != "":
		row.why = why
		row.cost = {}
		row.seconds = 0
		return
	row.state = "later"
	var floors: Array = entrance.understrike_floors
	if first > 0:
		row.why = "Part %d comes first." % first
	elif lowest >= floors.size():
		row.why = "B%d must be dug first." % (lowest + 1)
	else:
		cmd.floor_id = int(floors[at].id)
		_ask(w, entrance, row, cmd, local)


## The game's own answer to the order.
static func _ask(w: SimWorld, entrance: Dictionary, row: Dictionary, cmd: Dictionary, local: bool) -> void:
	row.cmd = cmd
	row.why = w.preview_command(cmd)
	row.state = "ready" if row.why == "" else "later"
	if row.why != "" and row.why == (Stock13.can_spend_at(w, entrance, row.cost) if local else w.can_afford(int(entrance.owner), row.cost)):
		row.money = true


static func _unready(row: Dictionary) -> void:
	row.state = "later"
	for k in ["cmd", "money", "survey"]:
		row.erase(k)


static func _judge_floor(w: SimWorld, entrance: Dictionary, ahead: Dictionary, part: Dictionary, row: Dictionary, cmd: Dictionary) -> void:
	var depth := int(part.floor)
	var floors: Array = entrance.understrike_floors
	var next := depth == floors.size() + 1
	var rock := String(floors.back().get("next_stratum", "")) if next else ""
	row.state = "later"
	row.cost = U.excavation_cost(depth, rock if rock != "" else SOFT)
	row.seconds = ceili(int(DIG_TICKS[rock if rock != "" else SOFT]) * depth * SimWorld.DT)
	if rock == "":
		row.most = U.excavation_cost(depth, WORST)
	_dig_ahead(ahead, depth)
	if not next:
		row.why = "B%d must be dug first." % (depth - 1)
	elif rock != "":
		_ask(w, entrance, row, cmd, false)
	elif floors.back().has("raid") or floors.back().has("occupied_by"):
		row.why = "Secure B%d before crews survey the rock below it." % floors.size()
	else:
		cmd.type = CS7.PART_ORDERS.floor.survey
		cmd.floor_id = int(floors.back().id)
		var why := w.preview_command(cmd)
		row.why = why if why != "" else SURVEY
		if why == "":
			row.survey = true
			row.cmd = cmd


static func _full_of(floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	return String(room.get("full13", room.get("up13", {}).get("type", "")))


static func _room_error(w: SimWorld, ahead: Dictionary, at: int, type: String) -> String:
	if not (CS7.PART_ORDERS.room.types as Array).has(type):
		return TERMINAL_BY_HAND if type == SimWorld.Network13.Maglev13.C9.TERMINAL else BY_HAND
	if SimWorld.Life13.C3.FLOORS.has(type) and not SimWorld.Life13.on(w):
		return "Civilian floors are not part of this match."
	var floors: Array = ahead.understrike_floors
	if floors[at].has("room"):
		return "B%d already has a room: %s." % [at + 1, U.room_def(String(floors[at].room.type)).get("name", floors[at].room.type)]
	if type == "barracks" and floors.any(func(f): return f.get("room", {}).get("type", "") == "barracks"):
		return "This bunker already has a Barracks."
	return ""


static func _full_error(w: SimWorld, ahead: Dictionary, at: int, type: String) -> String:
	var name := String(U.room_def(type).get("name", type))
	if not SimWorld.FullFloor13.upgradable(w, type):
		return "A full %s floor is not part of this match." % name
	var floor: Dictionary = ahead.understrike_floors[at]
	if floor.get("room", {}).get("type", "") != type:
		return "B%d has no %s to enlarge." % [at + 1, name]
	var why: String = SimWorld.FullFloor13._in_the_way(w, floor, type)
	return why if why != "" else FloorTypes13.clash(FloorTypes13.TYPES, FloorTypes13.bunker_view(w, ahead), at, type)


## A wing, passage or stairway: fills row and cmd and puts the work into `ahead`. Returns why it can never be dug here.
static func _judge_work(w: SimWorld, ahead: Dictionary, at: int, part: Dictionary, row: Dictionary, cmd: Dictionary) -> String:
	var floors: Array = ahead.understrike_floors
	var floor: Dictionary = floors[at]
	cmd.kind = part.kind
	if part.kind == "wing":
		if not (CS7.PART_ORDERS.wing.types as Array).has(part.type):
			return "This wing is built by hand."
		if SimWorld.Life13.C3.WINGS.has(part.type) and not SimWorld.Life13.may_build(w, int(ahead.owner)):
			return "The %s is not part of this match." % Works.template_def(part.type).name
		cmd.template = part.type
	if part.has("cells"):
		var dug := _passage(floor, part.kind)
		cmd.cells = (part.cells as Array).filter(func(c): return not dug.has(c))   # the rest of one that was left half dug
		cmd.from_hall = part.from_hall
		cmd.to_hall = part.to_hall
	else:
		cmd.x = int(part.x)
		cmd.y = int(part.y)
	var by_hand: bool = part.kind == "gallery" and U._borer_support(floor, "vehicle_gallery") <= 0   # no Leviathan here: the way itself is judged all the same
	var p := Works.plan(w, ahead, floor, cmd.merged({"kind": "corridor"}, true) if by_hand else cmd)
	if p.error == "":
		p.error = SimWorld.Network13.Rail13.plan_error(w, ahead, floor, p)
	if p.error == "":
		p.error = SimWorld.Network13.AirTube13.plan_error(w, ahead, floor, p)
	if p.error == "":
		p.error = _room_cut(floor, p.cells)
	if p.error == "" and part.kind == "stair":
		p.error = _room_cut(floors[at + 1], p.lower.cells)
	if p.error != "":
		return p.error
	row.cost = p.cost if not by_hand else {"credits": int(Works.GALLERY_COST.credits) * p.cells.size(), "ore": int(Works.GALLERY_COST.ore) * p.cells.size()}
	row.seconds = int(p.seconds)
	var work := {"id": -int(part.n), "kind": part.kind, "template": p.template, "origin": p.origin, "size": p.size, "cells": p.cells, "doors": p.doors, "done": 0, "state": "digging"}
	floor.works.append(work)
	if part.kind == "stair":
		floors[at + 1].works.append(work.merged({"kind": "foot", "cells": p.lower.cells, "doors": p.lower.doors}, true))
	return ""


## The back room of a full floor that a passage would run through.
static func _room_cut(floor: Dictionary, cells: Array) -> String:
	var full := _full_of(floor)
	if full != "":
		for c in cells:
			var room := FloorTypes13.back_room_at(full, c)
			if room != "":
				return "This floor's %s stands there." % room
	return ""


# ================================================================ reads for the screens (pure)
## A part in words: "B2: Storage".
static func words(part: Dictionary) -> String:
	var at := "B%d" % int(part.floor)
	match String(part.kind):
		"floor":
			return "%s: dig the floor" % at
		"room":
			return "%s: %s" % [at, U.room_def(part.type).get("name", String(part.type).capitalize())]
		"full":
			return "%s: full %s floor" % [at, U.room_def(part.type).get("name", part.type)]
		"wing":
			return "%s: %s" % [at, Works.template_def(part.type).get("name", part.type)]
		"stair":
			return "%s to B%d: dug stairway" % [at, int(part.floor) + 1]
		"rear":
			return "%s to B%d: rear stairway" % [at, int(part.floor) + 1]
	return "%s: %s, %d tiles" % [at, "vehicle gallery" if part.kind == "gallery" else "corridor", part.cells.size()]


## The plan page of one bunker: {bunker_id, name, can_copy ("" or why not, the name aside), blueprints (list()), most, job}. job {} or {bid, name, mode, at, why,
## state [word a part], check (as check())}. {} when the bunker's side is not Modern Human or when `viewer` is another side.
static func page(w: SimWorld, bunker_id: int, viewer := -1) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	var fid := int(entrance.get("owner", -1))
	if entrance.get("def", "") != U.ENTRANCE or not _plays(w, fid) or (viewer >= 0 and viewer != fid):
		return {}
	var out := {"bunker_id": bunker_id, "name": SimWorld.Network13.bunker_name(w, bunker_id), "can_copy": "", "blueprints": list(w, fid), "most": CS7.BLUEPRINTS_MAX, "job": {}}
	var free := "New"
	while _name_error(w, fid, free) == NAME_TAKEN:
		free += "+"
	out.can_copy = validate(w, {"type": "blueprint13_copy", "issuer": fid, "name": free}, entrance)
	var job := job_of(w, bunker_id)
	if not job.is_empty():
		var skip: Array = range(1, job.state.size() + 1).filter(func(n): return job.state[n - 1] == "skip")
		out.job = {"bid": job.bid, "name": job.name, "mode": job.mode, "at": int(job.at), "why": job.why, "state": job.state, "check": _check(w, entrance, job.parts, skip)}
	return out


# ================================================================ shared files (G18) and the checker
## "" or why this data cannot become blueprints: {ver 1, faction "human_a", blueprints [{name, parts}]}. A price, an owner or anything else in it is refused:
## nothing comes in free. No screen calls it yet.
static func import_error(data: Variant) -> String:
	if not data is Dictionary:
		return NOT_A_FILE
	if typeof(data.get("ver")) != TYPE_INT or int(data.ver) != IMPORT_VER:
		return "This blueprint file is of an unknown version."
	if typeof(data.get("faction")) != TYPE_STRING or data.faction != SimWorld.Design13.HUMAN_A:
		return "Only Modern Human blueprints can be imported."
	var err: String = SimWorld.Design13.only_keys(data, ["ver", "faction", "blueprints"])
	if err != "":
		return err
	if not data.get("blueprints") is Array:
		return NOT_A_FILE
	if data.blueprints.size() > CS7.BLUEPRINTS_MAX:
		return "You can keep %d blueprints. Delete one first." % CS7.BLUEPRINTS_MAX
	var names := {}
	for b in data.blueprints:
		if not b is Dictionary or typeof(b.get("name")) != TYPE_STRING:
			return NOT_A_FILE
		err = SimWorld.Design13.only_keys(b, ["name", "parts"])
		if err == "" and not SimWorld.Design13.plain_name(b.name):
			err = NAME_WORDS
		if err == "" and names.has(b.name.strip_edges().to_lower()):
			err = NAME_TAKEN
		if err == "":
			err = parts_error(b.get("parts"))
		if err != "":
			return err
		names[b.name.strip_edges().to_lower()] = true
	return ""


## "" or the first fault of a list of parts: exact fields and types, known rooms and wings, cells inside the dig zones, each part after those it needs.
static func parts_error(parts: Variant) -> String:
	if not parts is Array or parts.is_empty() or parts.size() > PARTS_MAX:
		return NOT_A_FILE
	var once := {}
	for i in parts.size():
		var p = parts[i]
		if not p is Dictionary or typeof(p.get("kind")) != TYPE_STRING or not FIELDS.has(p.kind):
			return NOT_A_FILE
		var fields: Array = ["n", "kind", "floor", "needs"] + FIELDS[p.kind]
		var err: String = SimWorld.Design13.only_keys(p, fields)
		if err != "":
			return err
		var bad := "Part %d of this blueprint is not valid." % (i + 1)
		if not p.has_all(fields) or ["n", "floor", "x", "y"].any(func(k): return p.has(k) and typeof(p[k]) != TYPE_INT) or not p.needs is Array:
			return bad
		var two_floors: bool = p.kind in ["stair", "rear"]
		if p.n != i + 1 or p.floor < (2 if p.kind == "floor" else 1) or p.floor > U.MAX_FLOORS - int(two_floors) \
				or p.needs.any(func(n): return typeof(n) != TYPE_INT or n < 1 or n > i):
			return bad
		if p.kind in ["floor", "room", "full", "rear"]:
			if once.has([p.kind, p.floor]):
				return bad
			once[[p.kind, p.floor]] = true
		if p.has("type") and (typeof(p.type) != TYPE_STRING or not _known(p.kind, p.type)):
			return bad
		if p.has("x"):
			var rect := Rect2i(Vector2i(p.x, p.y), Works.STAIR_SIZE if p.kind == "stair" else Works.template_def(p.type).size)
			if absi(p.x) > Works.W or absi(p.y) > Works.W or Works._footprint_error({}, rect) != "":
				return bad
		if p.has("cells") and not _line(p):
			return bad
	return ""


static func _known(kind: String, type: String) -> bool:
	return not U.room_def(type).is_empty() if kind == "room" else (CS7.PART_ORDERS[kind].types as Array).has(type)


static func _line(p: Dictionary) -> bool:
	if not p.cells is Array or p.cells.is_empty() or p.cells.size() > Works.MAX_CORRIDOR or typeof(p.from_hall) != TYPE_BOOL or typeof(p.to_hall) != TYPE_BOOL:
		return false
	for i in p.cells.size():
		if typeof(p.cells[i]) != TYPE_VECTOR2I or not Works.diggable(p.cells[i]) or p.cells.find(p.cells[i]) != i or (i > 0 and _apart(p.cells[i - 1], p.cells[i]) != 1):
			return false
	return true


## Network13.count_check: broken rules in plain words.
static func audit(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	var st: Dictionary = w.sys_state.get(KEY, {})
	if st.is_empty():
		return errors
	for fid in _sorted(st.sides):
		var mine: Dictionary = st.sides[fid]
		if not _plays(w, fid) or mine.is_empty() or mine.size() > CS7.BLUEPRINTS_MAX:
			errors.append("Side %d has %d blueprints." % [int(fid), mine.size()])
		for bid in mine:
			if typeof(bid) != TYPE_INT or int(mine[bid].id) != bid or bid >= int(st.next) or parts_error(mine[bid].parts) != "":
				errors.append("Blueprint %s of side %d is damaged: %s" % [str(bid), int(fid), parts_error(mine[bid].parts)])
	for id in _sorted(st.jobs):
		var job: Dictionary = st.jobs[id]
		if int(job.id) != int(id) or w.entities.get(id, {}).get("def", "") != U.ENTRANCE:
			errors.append("A plan without its bunker %d." % int(id))
		if job.state.size() != job.parts.size() or job.quote.size() != job.parts.size() or int(job.at) < 0 or int(job.at) > job.parts.size() or parts_error(job.parts) != "":
			errors.append("The plan of bunker %d is damaged." % int(id))
		if not job.mode in ["now", "plan"] or (job.mode == "plan" and job.why != ""):
			errors.append("The plan of bunker %d has no valid mode." % int(id))
	return errors
