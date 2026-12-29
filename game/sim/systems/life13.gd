extends RefCounted
## G13 slice 3 LIFE-01a / POP-04: each bunker's air, heat, water, food and medicine, its housing and services, and the
## residents' morale. All numbers are in content13_s3.gd (PROVISIONAL); the population itself stays in people13 / xeno12,
## which calls step() once per population step, so there is no second population pass and no per-resident loop here.
## sys_state.life13 exists only when cfg.civil13 is set. Per bunker id:
##   {civilian, manual {resident id: job}, morale, parts {food, housing, recreation, clinic, power, policy}, sick, treated,
##    air, heat (reserves), start {supply: n}, air_ok, heat_ok, water_ok,
##    made / used / lost {supply: total}, rate {supply: [made, used, demand] last step}, why {supply: cause},
##    held {floor id: "no_input" | "store_full"}, acc {remainders}}
## Books, per bunker: air, heat, water, medicine: reserve = start + made - used - lost (water and medicine: plus what
## freight brought, less what it took). Food is the side's G12 stock
## (no second key, no bunker reserve); made / used here are what this bunker put into it and ate from it.
## Water and medicine are located goods (POP-03 round): the only amount is the bunker's stock13 stock, so freight carries
## them. Their side ledger is sys_state.civil13_books {fid: {made, used, lost: {key: n}}}; ledger = made - used - lost =
## bunker stock + held + on carriers + what waits on the surface.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Xeno = preload("res://sim/xeno12.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")

const KEY := "life13"
const SUPPLIES := ["air", "heat", "water", "food", "medicine"]
const STORED := ["air", "heat", "water", "medicine"]
const CIVIL := ["water", "medicine"]   # located goods: stock13 holds the amount
const BOOKS := "civil13_books"
## The worst cause first: one shortage names one cause.
const CAUSES := ["damaged", "no_power", "no_crew", "no_input", "off", "store_full", "no_floor"]
const CAUSE_TEXT := {
	"damaged": "the floor or entrance that supplies it is damaged or raided. Secure and repair it.",
	"no_power": "its floor has no power. " + C3.FIX,
	"no_crew": "its floor has too few workers. Build housing or free an adult.",
	"no_input": "its floor lacks water or money for feedstock.",
	"off": "its floor is switched off. Switch it on.",
	"store_full": "its store is full.",
	"no_floor": "the bunker has too little of the floor that makes it. Build one.",
}
const SUPPLY_TEXT := {"air": "Not enough air", "heat": "The bunker is cold", "water": "Not enough water",
	"food": "Not enough food", "medicine": "No medicine for the sick"}
const MAKER := {"air": "life_support", "heat": "life_support", "water": "water_plant", "food": "hydroponics",
	"medicine": "medicine_lab"}


static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("civil13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func record(w: SimWorld, entrance_id: int) -> Dictionary:
	return w.sys_state[KEY].get(entrance_id, {}) if on(w) else {}


static func forget(w: SimWorld, entrance_id: int) -> void:
	if on(w):
		w.sys_state[KEY].erase(entrance_id)


## The bunker's record, made on first use with full air and heat and the floors' header tanks full.
static func of(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var all: Dictionary = w.sys_state[KEY]
	var id := int(entrance.id)
	if not all.has(id):
		var floors: int = (entrance.understrike_floors as Array).size()
		var start := {"air": floors * C3.AIR_PER_FLOOR, "heat": floors * C3.HEAT_PER_FLOOR,
			"water": floors * C3.WATER_PER_FLOOR, "medicine": 0}
		all[id] = {"civilian": false, "manual": {}, "morale": 50, "parts": {}, "sick": 0, "treated": 0, "start": start,
			"made": _zero(), "used": _zero(), "lost": _zero(), "rate": {}, "why": {}, "held": {}, "acc": {},
			"air_ok": true, "heat_ok": true, "water_ok": true}
		all[id].merge({"air": start.air, "heat": start.heat})
		for s in CIVIL:   # the header tanks arrive full: booked as made
			_put_stock(w, entrance, s, int(start[s]))
			book(w, int(entrance.owner), "made", s, int(start[s]))
	return all[id]


# ---------------------------------------------------------------- water and medicine: stock and side books
## What the bunker holds of a stored supply.
static func level(w: SimWorld, entrance: Dictionary, s: String) -> int:
	if CIVIL.has(s):
		return Stock13.stock_of(w, entrance, s)
	return int(record(w, int(entrance.id)).get(s, 0))


static func _put_stock(w: SimWorld, entrance: Dictionary, s: String, d: int) -> void:
	var rec := Stock13._rec(w, entrance)
	if not rec.is_empty():
		Stock13._add(rec, "stock", s, d)


static func book(w: SimWorld, fid: int, what: String, key: String, n: int) -> void:
	if n == 0:
		return
	if not w.sys_state.has(BOOKS):
		w.sys_state[BOOKS] = {}
	if not w.sys_state[BOOKS].has(fid):
		w.sys_state[BOOKS][fid] = {"made": {}, "used": {}, "lost": {}}
	var row: Dictionary = w.sys_state[BOOKS][fid][what]
	row[key] = int(row.get(key, 0)) + n


static func booked(w: SimWorld, fid: int, what: String, key: String) -> int:
	return int(w.sys_state.get(BOOKS, {}).get(fid, {}).get(what, {}).get(key, 0))


static func ledger(w: SimWorld, fid: int, key: String) -> int:
	return booked(w, fid, "made", key) - booked(w, fid, "used", key) - booked(w, fid, "lost", key)


## world.spend hook: water or medicine that left a side's ledger (a lost or looted load, a destroyed bunker).
static func spent(w: SimWorld, fid: int, cost: Dictionary) -> void:
	for s in CIVIL:
		book(w, fid, "lost", s, int(cost.get(s, 0)))


## The water and medicine this floor set holds by itself (header tanks, plant tank, cold rack); Storage floors add to it.
static func tank(entrance: Dictionary, supply: String) -> int:
	var floors: Array = entrance.get("understrike_floors", [])
	var n: int = floors.size() * C3.WATER_PER_FLOOR if supply == "water" else 0
	for floor in floors:
		if floor_type(floor) != "" and int(floor.room.get("remaining_ticks", 0)) == 0:
			if supply == "water" and floor.room.type == "water_plant":
				n += C3.WATER_TANK
			elif supply == "medicine" and floor.room.type == "medicine_lab":
				n += C3.MED_STORE_LAB
		for work in floor.get("works", []):
			if supply == "medicine" and String(work.get("kind", "")) == "wing" and String(work.get("state", "")) == "done" \
					and String(work.template) == "clinic":
				n += C3.MED_STORE_CLINIC
	return n


static func _zero() -> Dictionary:
	return {"air": 0, "heat": 0, "water": 0, "food": 0, "medicine": 0}


static func floor_type(floor: Dictionary) -> String:
	var type := String(floor.get("room", {}).get("type", ""))
	return type if C3.FLOORS.has(type) else ""


## "dig", "fit" or "done" for a civil floor's room (2/3 dig, 1/3 fit, as the G13 full floors).
static func stage(room: Dictionary) -> String:
	var left := int(room.get("remaining_ticks", 0))
	if left == 0:
		return "done"
	return "dig" if left * 3 > int(room.get("total13", 0)) else "fit"


# ---------------------------------------------------------------- modules (read only)
## Every civil floor and clinic wing, floor by floor: [{floor_id, floor, type, posts [{job, crew, filled}], crew, filled,
## state}]. Workers of a job fill the higher floors first. state: run, fit, damaged, off, no_power, no_crew, no_input,
## store_full.
static func modules(w: SimWorld, entrance: Dictionary, people: Dictionary) -> Array:
	var rec := record(w, int(entrance.id))
	var grid := Power13.record(w, int(entrance.id))
	var lit: bool = grid.is_empty() or bool(grid.on)
	var left := {}
	var out: Array = []
	var floors: Array = entrance.get("understrike_floors", [])
	for i in floors.size():
		var floor: Dictionary = floors[i]
		var rows: Array = []
		if floor_type(floor) != "":
			var type := floor_type(floor)
			rows.append([type, C3.room_jobs(type), floor.room, int(floor.room.get("remaining_ticks", 0)) > 0])
		for work in floor.get("works", []):
			if String(work.get("kind", "")) == "wing" and String(work.get("state", "")) == "done" and C3.WINGS.has(String(work.template)):
				rows.append([String(work.template), [C3.WING_JOBS[String(work.template)]], work, false])
		for r in rows:
			var posts: Array = []
			var crew := 0
			var filled := 0
			for p in r[1]:
				var job := String(p[0])
				if not left.has(job):
					left[job] = (people.get("cohorts", {}).get(Xeno.cohort("adult", job), []) as Array).size()
				posts.append({"job": job, "crew": int(p[1]), "filled": mini(int(p[1]), int(left[job]))})
				crew += int(p[1])
				filled += int(posts.back().filled)
			var state := "run"
			if bool(r[3]):
				state = "fit"
			elif not U.sector_operational(floor) or floor.has("raid"):
				state = "damaged"
			elif not bool((r[2] as Dictionary).get("enabled", true)):
				state = "off"
			elif not lit or (r[2] as Dictionary).has("cut13"):
				state = "no_power"
			elif crew > 0 and filled == 0:
				state = "no_crew"
			elif rec.get("held", {}).has(int(floor.id)):
				state = String(rec.held[int(floor.id)])
			var idle: bool = state in ["fit", "damaged", "off", "no_power"]
			for p in posts:
				if idle:
					p.filled = 0
				left[p.job] = int(left[p.job]) - int(p.filled)
			out.append({"floor_id": int(floor.id), "floor": i + 1, "type": r[0], "posts": posts, "crew": crew,
				"filled": 0 if idle else filled, "state": state})
	return out


static func _working(m: Dictionary) -> bool:
	return not String(m.state) in ["fit", "damaged", "off", "no_power", "no_crew"]


static func capacity(entrance: Dictionary, supply: String, mods: Array) -> int:
	var floors: int = (entrance.get("understrike_floors", []) as Array).size()
	var built := {}
	for m in mods:
		if m.state != "fit":
			built[m.type] = int(built.get(m.type, 0)) + 1
	match supply:
		"air":
			return floors * C3.AIR_PER_FLOOR + int(built.get("life_support", 0)) * C3.AIR_TANKS
		"heat":
			return floors * C3.HEAT_PER_FLOOR + int(built.get("life_support", 0)) * C3.HEAT_TANKS
		"water":
			return floors * C3.WATER_PER_FLOOR + int(built.get("water_plant", 0)) * C3.WATER_TANK
		"medicine":
			return int(built.get("medicine_lab", 0)) * C3.MED_STORE_LAB + int(built.get("clinic", 0)) * C3.MED_STORE_CLINIC
	return 0


# ---------------------------------------------------------------- one population step
## Whole units due from num / den, the remainder carried.
static func _whole(rec: Dictionary, what: String, num: int, den: int) -> int:
	var v := int(rec.acc.get(what, 0)) + num
	rec.acc[what] = v % den
	return v / den


## A crewed module's output this step for a day's `per_day`: by filled posts, morale and the share of residents not sick.
static func _made_by(rec: Dictionary, what: String, m: Dictionary, per_step_num: int, per_step_den: int, factor: int) -> int:
	return _whole(rec, "%s:%d" % [what, m.floor_id], per_step_num * int(m.filled) * factor, per_step_den * maxi(1, int(m.crew)) * 200)


## Output of a worn-out crew: 100 at full health, C3.WORK_HEALTH_FLOOR at health 0.
static func work_percent(health: int) -> int:
	return C3.WORK_HEALTH_FLOOR + (100 - C3.WORK_HEALTH_FLOOR) * health / 100


## Called by People13 before the residents' step. Returns what the residents get: {air, warm, water, morale}.
static func step(w: SimWorld, entrance: Dictionary, people: Dictionary) -> Dictionary:
	var rec := of(w, entrance)
	var fid := int(entrance.owner)
	var total := Xeno.place_total(people)
	var steps: int = C3.DAY_TICKS / C3.PEOPLE_TICKS
	rec.held = {}
	var mods: Array = SimWorld.Network13.Far13.modules(w, entrance, people) if w.sys_state.has("far13") else modules(w, entrance, people)   # slice 9: a far bunker's list is kept
	var grid := Power13.record(w, int(entrance.id))
	var served: bool = grid.is_empty() or (bool(grid.on) and int(grid.served.life) >= int(grid.want.life))
	var shut: bool = Supply13.cut_off(w, int(entrance.id))
	var surface: bool = served and Stock13.entrance_open(w, entrance)
	_raided(w, entrance, rec, mods)
	var cap := {}
	for s in STORED:
		cap[s] = Stock13.capacity(w, entrance, s) if CIVIL.has(s) else capacity(entrance, s, mods)
		var over := level(w, entrance, s) - int(cap[s])
		if over > 0:   # a floor was lost: what no longer fits is gone
			rec.lost[s] += over
			if CIVIL.has(s):
				_put_stock(w, entrance, s, -over)
				book(w, fid, "lost", s, over)
			else:
				rec[s] = int(cap[s])
	# 200 = the plain rate (morale 50, nobody sick)
	var factor: int = (150 + int(rec.morale)) * (total - mini(total, int(rec.sick))) / maxi(1, total)
	factor = factor * int(Gov13.effect(w, int(entrance.id), "shifts").output) / 100
	factor = factor * work_percent(int(people.health)) / 100

	# air and heat: the entrance's fans, G12 Air rooms (air only), life support floors
	var air: int = C3.SURFACE_SERVED if surface else 0
	var heat: int = air
	for floor in entrance.get("understrike_floors", []):
		var room: Dictionary = floor.get("room", {})
		if room.get("type") == "air" and U.sector_operational(floor) and int(room.get("remaining_ticks", 0)) == 0 \
				and bool(room.get("enabled", true)) and not room.has("cut13"):
			air += C3.AIR_ROOM_SERVES
	for m in mods:
		if m.type == "life_support" and _working(m):
			var out := _made_by(rec, "life", m, C3.LIFE_SUPPORT_SERVES, 1, factor)
			air += out
			heat += out
	_close(w, entrance, rec, "air", air, _draw(int(rec.air), air, total), total, cap.air)
	_close(w, entrance, rec, "heat", heat, _draw(int(rec.heat), heat, total), total, cap.heat)

	# water: residents drink first, then the hydroponic racks, then the medicine lab
	var water: int = C3.WATER_SURFACE_REFILL if surface else 0
	for m in mods:
		if m.type == "water_plant" and _working(m):
			water += _made_by(rec, "water", m, C3.WATER_PER_DAY, steps, factor)
	var drink := _whole(rec, "drink", total, steps)
	var demand := drink
	var held := level(w, entrance, "water")
	var used := mini(drink, held + water)
	var drunk_short := drink - used
	var food := 0
	for m in mods:
		if m.type != "hydroponics" or not _working(m) or not Food12.has_food(w, fid):
			continue
		var need: int = C3.HYDRO_WATER_PER_DAY / steps
		demand += need
		if held + water - used < need:
			rec.held[m.floor_id] = "no_input"
			continue
		used += need
		food += _made_by(rec, "food", m, C3.HYDRO_FOOD_PER_DAY, steps, factor)
	if food > 0:
		Food12.add(w, fid, food, "hydroponics")
		rec.made.food += food
	var medicine := 0
	for m in mods:
		if m.type != "medicine_lab" or not _working(m):
			continue
		var room: int = int(cap.medicine) - level(w, entrance, "medicine") - medicine
		if room <= 0:
			rec.held[m.floor_id] = "store_full"
			continue
		var due := mini(room, _made_by(rec, "medicine", m, C3.MED_PER_DAY, steps, factor))
		var n: int = mini(due, mini((held + water - used) / C3.MED_WATER, int(w.factions[fid].credits) / C3.MED_CREDITS))
		if shut:   # cut off: no feedstock comes in
			n = 0
		if shut or held + water - used < C3.MED_WATER or int(w.factions[fid].credits) < C3.MED_CREDITS:
			rec.held[m.floor_id] = "no_input"
		if n > 0 and w.spend(fid, {"credits": n * C3.MED_CREDITS}, "life13_medicine"):
			used += n * C3.MED_WATER
			demand += n * C3.MED_WATER
			medicine += n
	_close(w, entrance, rec, "water", water, used, demand, cap.water)
	rec.water_ok = drunk_short == 0

	_treat(w, entrance, rec, people, mods, medicine, cap.medicine, total, steps)
	rec.air_ok = int(rec.rate.air[1]) >= total
	rec.heat_ok = int(rec.rate.heat[1]) >= total
	_morale(w, rec, entrance, people, mods, total, grid)
	_causes(w, entrance, rec, mods, surface, served, bool(people.fed))
	return {"air": rec.air_ok, "warm": rec.heat_ok, "water": rec.water_ok, "morale": int(rec.morale)}


## What the residents take from a reserve that gets `income` this step.
static func _draw(reserve: int, income: int, demand: int) -> int:
	return mini(demand, reserve + income)


## Books one stored supply for a step: what did not fit was never made (the plant throttles back).
static func _close(w: SimWorld, entrance: Dictionary, rec: Dictionary, supply: String, income: int, used: int,
		demand: int, cap: int) -> void:
	var now := level(w, entrance, supply)
	var after := now + income - used
	var made := income - maxi(0, after - cap)
	if CIVIL.has(supply):
		_put_stock(w, entrance, supply, mini(after, cap) - now)
		book(w, int(entrance.owner), "made", supply, made)
		book(w, int(entrance.owner), "used", supply, used)
	else:
		rec[supply] = mini(after, cap)
	rec.made[supply] += made
	rec.used[supply] += used
	rec.rate[supply] = [made, used, demand]


## The sick: with a medicine each, recovery takes a day on average (half that with a staffed clinic); without, three.
## Nobody dies for want of medicine alone.
static func _treat(w: SimWorld, entrance: Dictionary, rec: Dictionary, people: Dictionary, mods: Array, income: int,
		cap: int, total: int, steps: int) -> void:
	var ppm: int = C3.SICK_PPM * (3 if int(people.health) < 60 else 1)
	rec.sick = mini(total, int(rec.sick) + _whole(rec, "sick", total * ppm, Xeno.PPM * steps))
	rec.treated = mini(int(rec.treated), int(rec.sick))
	var waiting := int(rec.sick) - int(rec.treated)
	var given := mini(waiting, level(w, entrance, "medicine") + income)
	rec.treated = int(rec.treated) + given
	_close(w, entrance, rec, "medicine", income, given, waiting, cap)
	var clinic := mods.any(func(m): return m.type == "clinic" and _working(m))
	var well := mini(int(rec.sick), _whole(rec, "heal", int(rec.treated) * (6 if clinic else 3) + int(rec.sick) - int(rec.treated), C3.SICK_STEPS))
	rec.sick = int(rec.sick) - well
	rec.treated = int(rec.treated) - mini(well, int(rec.treated))


static func beds(entrance: Dictionary) -> int:
	var n := 0
	for floor in entrance.get("understrike_floors", []):
		n += floor_beds(floor)
	return n


## The bunks of one floor's quarters: none unless it is a finished, switched-on Residential floor in working order.
static func floor_beds(floor: Dictionary) -> int:
	if floor_type(floor) == "residential" and U.sector_operational(floor) and int(floor.room.get("remaining_ticks", 0)) == 0 \
			and bool(floor.room.get("enabled", true)):
		return C3.BEDS_RESIDENTIAL
	return 0


static func served_by(mods: Array, type: String, each: int) -> int:
	var n := 0
	for m in mods:
		if m.type == type and _working(m):
			n += each * int(m.filled) / maxi(1, int(m.crew))
	return n


## Morale's five parts, 0..20 each; morale moves MORALE_STEP a step toward their sum.
static func _morale(w: SimWorld, rec: Dictionary, entrance: Dictionary, people: Dictionary, mods: Array, total: int,
		grid: Dictionary) -> void:
	var n := maxi(1, total)
	var canteen := mini(n, served_by(mods, "commons", C3.CANTEEN_SERVES))
	var clinic := mini(n, served_by(mods, "clinic", C3.CLINIC_SERVES))
	var bunks := beds(entrance)
	var power := 20
	if not grid.is_empty() and bool(grid.short):
		power = 0 if not bool(grid.on) or int(grid.served.life) < int(grid.want.life) else 10
	rec.parts = {
		"food": 0 if not bool(people.fed) else 14 + 6 * canteen / n,
		"housing": 20 if bunks >= n else 10 + 10 * bunks / n,
		"recreation": 20 * canteen / n,
		"clinic": 20 * clinic / n,
		"power": power,   # 20 the grid serves everything, 10 something is cut, 0 life support is cut
	}
	var policy: int = int(Gov13.effect(w, int(entrance.id), "rations").morale) + int(Gov13.effect(w, int(entrance.id), "shifts").morale)
	if total > People13.capacity(entrance):
		policy += C3.CROWD_MORALE
	if policy != 0:
		rec.parts.policy = policy   # rations, shifts, crowding
	var target := 0
	for k in rec.parts:
		target += int(rec.parts[k])
	target = clampi(target, 0, 100)
	rec.morale = int(rec.morale) + clampi(target - int(rec.morale), -C3.MORALE_STEP, C3.MORALE_STEP)


## A Machine raider holding a floor destroys what that floor stores or grows; it never takes it (decision 16).
static func _raided(w: SimWorld, entrance: Dictionary, rec: Dictionary, mods: Array) -> void:
	for floor in entrance.get("understrike_floors", []):
		var raider := int(floor.get("occupied_by", -1))
		if not w.factions.has(raider) or String(w.factions[raider].faction_def) != "machine":
			continue
		for m in mods:
			if m.floor_id != int(floor.id):
				continue
			var supply: String = "water" if m.type == "water_plant" else ("medicine" if m.type in ["medicine_lab", "clinic"] else "")
			if supply != "":
				var n := mini(C3.RAID_DESTROYS, level(w, entrance, supply))
				_put_stock(w, entrance, supply, -n)
				book(w, int(entrance.owner), "lost", supply, n)
				rec.lost[supply] += n
			elif m.type == "hydroponics":
				rec.lost.food += Food12.take(w, int(entrance.owner), C3.RAID_DESTROYS, "life13_destroyed")


## Why each short supply is short: the worst thing wrong with what makes it; all well means there is too little of it.
static func _causes(w: SimWorld, entrance: Dictionary, rec: Dictionary, mods: Array, surface: bool, served: bool, fed: bool) -> void:
	var short := {"air": not bool(rec.air_ok), "heat": not bool(rec.heat_ok), "water": not bool(rec.water_ok),
		"food": not fed, "medicine": int(rec.sick) > int(rec.treated)}
	rec.why = {}
	for s in SUPPLIES:
		if not short[s]:
			continue
		var worst := CAUSES.size() - 1
		var made_here := false
		for m in mods:
			if m.type != MAKER[s]:
				continue
			made_here = true
			var cause := String(rec.held.get(m.floor_id, m.state))
			if cause == "run" and int(m.filled) < int(m.crew):
				cause = "no_crew"
			if CAUSES.has(cause):
				worst = mini(worst, CAUSES.find(cause))
		# with no floor of its own, air, heat and water came from the surface: say why that stopped
		if not made_here and not surface and s in ["air", "heat", "water"]:
			worst = CAUSES.find("no_power" if not served else "damaged")
		rec.why[s] = CAUSES[worst]


## One plain line per cause, never one per supply: supplies short for the same reason share it.
static func shortage_lines(why: Dictionary) -> Array:
	var by_cause := {}
	for s in SUPPLIES:
		if why.has(s) and not (s == "food" and why[s] == "no_floor"):   # hunger has people13's own line
			by_cause[why[s]] = (by_cause.get(why[s], []) as Array) + [s]
	var out: Array = []
	for cause in CAUSES:
		if not by_cause.has(cause):
			continue
		var names: Array = by_cause[cause]
		if cause == "no_power" and names.has("air"):
			out.append("Life support is short of power: " + C3.FIX)
		else:
			out.append("%s: %s" % [", ".join(names.map(func(s): return SUPPLY_TEXT[s])), CAUSE_TEXT[cause]])
	return out


# ---------------------------------------------------------------- building a civil floor
static func may_build(w: SimWorld, fid: int) -> bool:
	return on(w) and String(w.factions.get(fid, {}).get("faction_def", "")) == "human_a"


## "" or why side fid cannot build civil floor `type` on this floor (understrike_build_room).
static func build_error(w: SimWorld, fid: int, entrance: Dictionary, floor: Dictionary, type: String) -> String:
	if not on(w):
		return "Civilian floors are not part of this match."
	if not may_build(w, fid) or int(entrance.get("owner", -1)) != fid:
		return "Only Modern Human bunkers can do this."
	if floor.is_empty():
		return "Select an excavated floor and a room."
	if not U.sector_operational(floor) or floor.has("raid"):
		return "Secure this sector and let crews restore it before fitting a module."
	if floor.has("room"):
		return "This floor already has a room."
	if not (floor.get("vehicles", []) as Array).is_empty():
		return "Move the vehicles off this floor first: a full floor leaves no bays."
	if SimWorld.FullFloor13.expects(entrance, floor):
		return "A vehicle is on its way to this floor: a full floor leaves no bays."
	var t: Dictionary = C3.FLOORS[type]
	if int(w.factions[fid].get("stage", 0)) < int(t.unlock_stage):
		return "Reach Stage %d first." % int(t.unlock_stage)
	return Stock13.can_spend_at(w, entrance, t.cost)


static func apply_build(w: SimWorld, entrance: Dictionary, floor: Dictionary, type: String) -> void:
	var t: Dictionary = C3.FLOORS[type]
	if not Stock13.spend_at(w, entrance, t.cost, "understrike_room"):
		return
	var ticks := 0 if SimWorld.Construction.instant(w) else int(t.ticks)
	floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": ticks, "total13": ticks}
	U._track(w, entrance)


# ---------------------------------------------------------------- switching a floor (understrike_toggle_utility)
## A civil floor was switched off or on: its posts go or come back now, not at the next population step.
static func switched(w: SimWorld, entrance: Dictionary, room: Dictionary) -> void:
	var people := People13.record(w, int(entrance.id))
	if people.is_empty() or not C3.FLOORS.has(room.get("type", "")):
		return
	people.jobs = People13.jobs_for(entrance)
	People13.assign(w, entrance, people)


## "" or why this clinic wing cannot be switched off or on (understrike_toggle_utility with work_id).
static func wing_switch_error(w: SimWorld, fid: int, entrance: Dictionary, cmd: Dictionary) -> String:
	var work := _wing_work(entrance, cmd)
	if not may_build(w, fid) or String(work.get("template", "")) != "clinic":
		return "Select a clinic."
	return "" if String(work.state) == "done" else "The clinic is not finished."


static func wing_switch(w: SimWorld, entrance: Dictionary, cmd: Dictionary) -> void:
	var work := _wing_work(entrance, cmd)
	work.enabled = not bool(work.get("enabled", true))   # its medics keep the job and stand by
	w.emit("UnderstrikeUtilityChanged", {"building_id": int(entrance.id), "floor_id": int(cmd.floor_id), "module": "clinic", "enabled": work.enabled})


static func _wing_work(entrance: Dictionary, cmd: Dictionary) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		if int(floor.id) == int(cmd.get("floor_id", -1)):
			for work in floor.get("works", []):
				if int(work.id) == int(cmd.get("work_id", -1)) and String(work.get("kind", "")) == "wing":
					return work
	return {}


## The jobs of the civil floors that are switched off: a player's choice of one waits for the floor.
static func off_jobs(entrance: Dictionary) -> Array:
	var out: Array = []
	for floor in entrance.get("understrike_floors", []):
		if floor_type(floor) != "" and not bool(floor.room.get("enabled", true)):
			for row in C3.room_jobs(floor_type(floor)):
				out.append(row[0])
	return out


# ---------------------------------------------------------------- commands
## "" or why this side cannot order anything for the bunker named by cmd[field] (FCT-S3: the one check of every
## slice 3 order).
static func bunker_error(w: SimWorld, cmd: Dictionary, field: String) -> String:
	if not on(w):
		return "Civilian rules are not part of this match."
	var fid := int(cmd.get("issuer", -1))
	if not may_build(w, fid):
		return "Only Modern Human bunkers can do this."
	if not typeof(cmd.get(field)) in [TYPE_INT, TYPE_FLOAT]:
		return "This order is not valid."
	var entrance: Dictionary = w.entities.get(int(cmd[field]), {})
	if entrance.is_empty() or int(entrance.get("owner", -1)) != fid or not Power13.runs(w, entrance):
		return "Select a bunker entrance you control."
	return ""


## civil13_set {bunker_id, on}; civil13_job {bunker_id, resident_id, job} (job "" gives the resident back).
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var err := bunker_error(w, cmd, "bunker_id")
	if err != "":
		return err
	var entrance: Dictionary = w.entities[int(cmd.bunker_id)]
	if String(cmd.type) == "civil13_set":
		return "" if typeof(cmd.get("on")) == TYPE_BOOL else "This order is not valid."
	if not typeof(cmd.get("resident_id")) in [TYPE_INT, TYPE_FLOAT] or typeof(cmd.get("job")) != TYPE_STRING:
		return "This order is not valid."
	var people := People13.record(w, int(entrance.id))
	var id := int(cmd.resident_id)
	var cohort := _cohort_of(people, id)
	if cohort == "":
		return "That resident does not live in this bunker."
	if not cohort.begins_with("adult:"):
		return "Only adults can work."
	var job := String(cmd.job)
	if job != "" and job != "idle" and not People13.jobs_for(entrance).has(job):
		return "No finished module in this bunker needs that job."
	return ""


static func _cohort_of(people: Dictionary, id: int) -> String:
	for k in people.get("cohorts", {}):
		if (people.cohorts[k] as Array).has(id):
			return String(k)
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(cmd.bunker_id)]
	var rec := of(w, entrance)
	if String(cmd.type) == "civil13_set":
		rec.civilian = bool(cmd.on)
		w.emit("Civil13Set", {"owner": int(entrance.owner), "building_id": int(entrance.id), "on": rec.civilian})
		return
	var id := int(cmd.resident_id)
	if String(cmd.job) == "":
		rec.manual.erase(id)
	else:
		rec.manual[id] = String(cmd.job)
	var people := People13.record(w, int(entrance.id))
	people.jobs = People13.jobs_for(entrance)   # a module finished since the last step counts
	People13.assign(w, entrance, people)
	w.emit("Civil13Job", {"owner": int(entrance.owner), "building_id": int(entrance.id), "resident_id": id, "job": String(cmd.job)})


# ---------------------------------------------------------------- pages (read only)
static func _mine(w: SimWorld, fid: int, entrance_id: int) -> bool:
	var entrance: Dictionary = w.entities.get(entrance_id, {})
	return not record(w, entrance_id).is_empty() and int(entrance.get("owner", -1)) == fid and Power13.runs(w, entrance)


## LIFE-01b's data: per supply what is made, used and held in reserve, days of reserve (in tenths), and why it is short.
static func page(w: SimWorld, fid: int, entrance_id: int) -> Dictionary:
	if not _mine(w, fid, entrance_id):
		return {}
	var rec := record(w, entrance_id)
	var entrance: Dictionary = w.entities[entrance_id]
	var people := People13.record(w, entrance_id)
	var mods := modules(w, entrance, people)
	var steps: int = C3.DAY_TICKS / C3.PEOPLE_TICKS
	var out := {"bunker": entrance_id, "name": SimWorld.Network13.bunker_name(w, entrance_id), "civilian": bool(rec.civilian),
		"sick": int(rec.sick), "treated": int(rec.treated), "modules": mods, "lines": shortage_lines(rec.why), "supplies": []}
	for s in SUPPLIES:
		var rate: Array = (rec.rate.get(s, [0, 0, 0]) as Array).duplicate()
		var row := {"supply": s, "made": rate[0], "used": rate[1], "demand": rate[2], "made_total": int(rec.made[s]),
			"used_total": int(rec.used[s]), "cause": String(rec.why.get(s, ""))}
		if s == "food":
			row.merge({"reserve": Food12.stock(w, fid), "capacity": -1, "tracked": Food12.has_food(w, fid)})
		else:
			row.merge({"reserve": level(w, entrance, s), "capacity": Stock13.capacity(w, entrance, s) if CIVIL.has(s) \
				else capacity(entrance, s, mods), "tracked": true})
		var daily: int = Xeno.place_total(people) * (C3.MEAL_PPM * steps) / Xeno.PPM if s == "food" else \
			Xeno.place_total(people) * (steps if s in ["air", "heat"] else 1)
		row.days_tenths = -1 if daily <= 0 or s == "medicine" else int(row.reserve) * 10 / daily
		row.missing = []   # the posts of this supply's floors that nobody fills
		for m in mods:
			if m.type == MAKER[s] and not m.state in ["fit", "damaged", "off", "no_power"]:
				row.missing.append_array(m.posts.filter(func(p): return p.filled < p.crew).map(func(p): return p.job))
		out.supplies.append(row)
	return out


## POP-04's data: housing and each part of morale.
static func services(w: SimWorld, fid: int, entrance_id: int) -> Dictionary:
	if not _mine(w, fid, entrance_id):
		return {}
	var rec := record(w, entrance_id)
	var entrance: Dictionary = w.entities[entrance_id]
	var people := People13.record(w, entrance_id)
	var mods := modules(w, entrance, people)
	# births stop while anyone lacks food, air, water or heat, or there is no free bunk (xeno12 place_step)
	var births := 0
	if bool(people.fed) and bool(rec.air_ok) and bool(rec.water_ok) and bool(rec.heat_ok) \
			and Xeno.place_total(people) < People13.capacity(entrance):
		births = (50 + int(rec.morale)) * int(people.health) / 100
	return {"bunker": entrance_id, "civilian": bool(rec.civilian), "morale": int(rec.morale), "parts": (rec.parts as Dictionary).duplicate(),
		"health": int(people.health),
		"residents": Xeno.place_total(people), "capacity": People13.capacity(entrance), "residential_beds": beds(entrance),
		"canteen_serves": served_by(mods, "commons", C3.CANTEEN_SERVES), "clinic_serves": served_by(mods, "clinic", C3.CLINIC_SERVES),
		"births_percent": births, "output_percent": (150 + int(rec.morale)) * work_percent(int(people.health)) / 200,
		"manual": (rec.manual as Dictionary).duplicate()}


## The build list for one dug floor: [{type, name, function, cost, ticks, why}] (why "" = can be ordered now).
static func floors_page(w: SimWorld, fid: int, entrance_id: int, floor_id: int) -> Array:
	var entrance: Dictionary = w.entities.get(entrance_id, {})
	var out: Array = []
	if not may_build(w, fid) or int(entrance.get("owner", -1)) != fid:
		return out
	var floor := U._floor(entrance, floor_id)
	for type in C3.FLOORS:
		var t: Dictionary = C3.FLOORS[type]
		out.append({"type": type, "name": t.name, "function": t.function, "cost": (t.cost as Dictionary).duplicate(),
			"ticks": int(t.ticks), "why": build_error(w, fid, entrance, floor, type)})
	return out


# ---------------------------------------------------------------- practice13_s3
## Residents on top of the founding crew, so that every post of the practice bunker is manned.
const PRACTICE_EXTRA := {"adult": 40, "child": 6, "elder": 2}
const PRACTICE_FLOORS := ["power", "residential", "life_support", "water_plant", "medicine_lab", "hydroponics", "commons"]
## The isolation run starts stocked and powered: one Power room cannot carry every civil floor once the surface feed is dead.
const PRACTICE_CUT_FLOORS := ["power", "power"]   # PROVISIONAL: two more Power rooms (load about 118; one generator gives 60)
const PRACTICE_CUT_FOOD := 600            # PROVISIONAL: about six days of meals for the 84 founders and newcomers
const PRACTICE_CUT_MEDICINE := 40         # PROVISIONAL: a nearly full cold rack (MED_STORE_LAB 48); no feedstock comes in while cut off


## The two practice bunkers, linked, the second set civilian with one of each civil floor below its portal floor, a Power
## room and a clinic wing on B1. State only; nothing here runs outside a practice13_s3 match.
static func setup_practice(w: SimWorld) -> void:
	if not on(w):
		return
	var net: Dictionary = w.sys_state.network13
	var ids: Array = net.bunkers.keys()
	ids.sort()
	if ids.size() < 2:
		return
	var a: Dictionary = w.entities[ids[0]]
	var b: Dictionary = w.entities[ids[1]]
	var fid := int(b.owner)
	if not may_build(w, fid):
		return
	var floors: Array = b.understrike_floors
	var plan: Array = PRACTICE_FLOORS.duplicate()
	if bool(w.cfg.get("practice13_s3_cut", false)):
		plan.append_array(PRACTICE_CUT_FLOORS)
		var larder = Food12._side(w, fid)
		if larder != null:
			larder.food = maxi(int(larder.food), PRACTICE_CUT_FOOD)
	while floors.size() < plan.size() + 1:
		var depth := floors.size() + 1
		floors.append(U._new_floor(w, b, depth, U.rock_at(w, b.cell, depth)))
	for i in plan.size():
		var floor: Dictionary = floors[i + 1]
		floor.erase("vehicles")
		floor.room = {"id": w._new_id(), "type": plan[i], "remaining_ticks": 0}
	_clinic_now(w, floors[0])
	if bool(w.cfg.get("practice13_s3_cut", false)):   # the isolation run (LIFE-01c)
		Supply13.cut(w, int(b.id), int(w.cfg.get("practice13_s3_days", 30)) * C3.DAY_TICKS)
	U._track(w, b)
	if net.has("practice"):
		net.practice.cave_in = "done"   # slice 1's scripted cave-in is not part of this practice
	if net.links.is_empty():
		preload("res://sim/systems/practice13.gd")._open_link(w, fid, a, b)
	if not bool(w.cfg.get("practice13_s2", false)):   # one carrier in the other bunker, so water and medicine can move
		for floor in a.understrike_floors:
			if not U.park_practice_vehicle(w, a, floor, SimWorld.Network13.Freight13.CARRIER).is_empty():
				break
	of(w, b).civilian = true
	var people: Dictionary = w.sys_state[People13.KEY]
	people[int(b.id)] = People13._found(b)
	for band in Xeno.BANDS:
		Xeno.place_arrive(people[int(b.id)], band, "idle" if band == "adult" else "none", int(PRACTICE_EXTRA[band]))
	if bool(w.cfg.get("practice13_s3_cut", false)):
		book(w, fid, "made", "medicine", PRACTICE_CUT_MEDICINE)
		_put_stock(w, b, "medicine", PRACTICE_CUT_MEDICINE)
	People13.assign(w, b, people[int(b.id)])
	People13._house(b, people[int(b.id)])


## A finished clinic wing in the west dig zone of this floor, as if crews had dug it.
static func _clinic_now(w: SimWorld, floor: Dictionary) -> void:
	var def: Dictionary = C3.WINGS.clinic
	var rect := Rect2i(Vector2i(-int(def.size.x), 2), def.size)
	var cells: Array = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	if not floor.has("works"):
		floor.works = []
	floor.works.append({"id": w._new_id(), "kind": "wing", "template": "clinic", "origin": rect.position, "size": rect.size,
		"cells": cells, "doors": [Vector2i(-1, 3)], "done": cells.size(), "state": "done", "shored": []})
