extends RefCounted
## G13 slice 3 POP-01: the residents of each bunker. Only the links live here (bunkers, floors, jobs, food, power, network
## links); the population itself is sim/xeno12.gd "human residents" (cohorts, ids, ledger, audit). No second formula.
## sys_state.people13 exists only when cfg.civil13 is set. Per bunker id: the xeno12 place record
##   {no, cohorts, next_id, born, moved_in, died, moved_out, health, pressure, acc, ledger} plus home {id: floor_id},
##   jobs {job: wanted}, fed, air.
## Residents are never units and never soldiers; automation gives the jobs. A resident's name comes from the id.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Food12 = preload("res://sim/systems/food12.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const U = preload("res://sim/systems/understrike11.gd")

const KEY := "people13"


static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("civil13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


## Every tick: a new bunker gets its founding crew, a destroyed one is forgotten; residents step every PEOPLE_TICKS.
## A captured bunker is frozen: only a Human A owner runs it (Power13.runs).
static func tick(w: SimWorld) -> void:
	if not on(w):
		return
	var people: Dictionary = w.sys_state[KEY]
	for id in people.keys():
		if not w.sys_state.network13.bunkers.has(id):
			people.erase(id)
	var live: Array = []
	for id in _sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty():
			people.erase(id)
		elif Power13.runs(w, entrance):
			if people.has(id):
				live.append(id)
			else:
				people[id] = _found(entrance)
	if w.tick % C3.PEOPLE_TICKS != 0 or live.is_empty():
		return
	for id in live:
		_step(w, w.entities[id], people[id])
	for id in live:
		_refugees(w, id, live)
	for id in live:
		var rec: Dictionary = people[id]
		Xeno.place_assign(rec, rec.jobs)
		_house(w.entities[id], rec)


static func _found(entrance: Dictionary) -> Dictionary:
	var rec := Xeno.place_new(int(entrance.id))
	rec.merge({"home": {}, "jobs": jobs_for(entrance), "fed": true, "air": true})
	for band in Xeno.BANDS:
		Xeno.place_arrive(rec, band, "idle" if band == "adult" else "none", int(C3.FOUNDING[band]))
	Xeno.place_assign(rec, rec.jobs)
	_house(entrance, rec)
	return rec


static func capacity(entrance: Dictionary) -> int:
	return C3.HOUSING_PER_FLOOR * (entrance.get("understrike_floors", []) as Array).size()


## Workers this bunker's finished rooms and wings ask for, {job: count}.
static func jobs_for(entrance: Dictionary) -> Dictionary:
	var out := {}
	for floor in entrance.get("understrike_floors", []):
		if not U.sector_operational(floor):
			continue
		var room: Dictionary = floor.get("room", {})
		var rows: Array = []
		if not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0 and C3.ROOM_JOBS.has(String(room.get("type", ""))):
			var row: Array = C3.ROOM_JOBS[String(room.type)]
			rows.append([row[0], int(row[1]) * (C3.FULL_JOB_MULT if room.has("full13") else 1)])
		for work in floor.get("works", []):
			if String(work.get("kind", "")) == "wing" and String(work.get("state", "")) == "done" and C3.WING_JOBS.has(String(work.template)):
				rows.append(C3.WING_JOBS[String(work.template)])
		for r in rows:
			out[r[0]] = int(out.get(r[0], 0)) + int(r[1])
	return out


static func _step(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	var fid := int(entrance.owner)
	var total := Xeno.place_total(rec)
	var due := int(rec.acc.get("meal", 0)) + total * C3.MEAL_PPM
	var meal := due / Xeno.PPM
	rec.acc.meal = due % Xeno.PPM
	rec.fed = true
	if Food12.has_food(w, fid):   # the G12 stock: residents eat from it with the army (no second food key)
		rec.fed = not Food12.hungry(w, fid) and Food12.stock(w, fid) >= maxi(1, meal)
		var got := Food12.take(w, fid, meal, "residents")
		w.sys_state.food12.sides[fid].total_eaten += got   # the food stock's books: made - eaten - sold
	var st := Power13.record(w, int(entrance.id))
	rec.air = st.is_empty() or (bool(st.on) and int(st.served.life) >= int(st.want.life))
	var was := int(rec.pressure)
	Xeno.place_step(rec, C3.POP_RULES, {"fed": rec.fed, "air": rec.air, "room": maxi(0, capacity(entrance) - total)})
	rec.jobs = jobs_for(entrance)
	var line := int(C3.POP_RULES.pressure_at)
	if was < line and int(rec.pressure) >= line:
		w.emit("People13Refugees", {"building_id": int(entrance.id), "owner": fid, "people": Xeno.place_total(rec),
			"name": SimWorld.Network13.bunker_name(w, int(entrance.id)), "reason": shortage_text(rec)})


## Bunkers of the same side one usable link away, ascending id.
static func neighbours(w: SimWorld, id: int) -> Array:
	var out: Array = []
	var net: Dictionary = w.sys_state.network13
	for link_id in _sorted(net.links):
		var link: Dictionary = net.links[link_id]
		var a := int(net.portals.get(int(link.a), {}).get("bunker", -1))
		var b := int(net.portals.get(int(link.b), {}).get("bunker", -1))
		var other := b if a == id else (a if b == id else -1)
		if other >= 0 and other != id and not out.has(other) and Links13.usable(w, link):
			out.append(other)
	out.sort()
	return out


## Hungry or airless residents move to a linked bunker that is not under pressure and has bunks; else they stay.
static func _refugees(w: SimWorld, id: int, live: Array) -> void:
	var people: Dictionary = w.sys_state[KEY]
	var rec: Dictionary = people[id]
	var n := Xeno.place_refugees(rec, C3.POP_RULES)
	if n <= 0:
		return
	for other in neighbours(w, id):
		if not live.has(other) or int(w.entities[other].owner) != int(w.entities[id].owner):
			continue
		var to: Dictionary = people[other]
		var room: int = capacity(w.entities[other]) - Xeno.place_total(to)
		if int(to.pressure) < int(C3.POP_RULES.pressure_at) and room > 0:
			var moved := Xeno.place_move(rec, to, mini(n, room))
			w.emit("People13Moved", {"building_id": id, "to_bunker": other, "people": moved.size(), "owner": int(w.entities[id].owner)})
			return


## Homes: the dead and the gone lose theirs; a newcomer takes the floor with the fewest residents (highest floor wins a tie).
static func _house(entrance: Dictionary, rec: Dictionary) -> void:
	var here := {}
	for k in rec.cohorts:
		for id in rec.cohorts[k]:
			here[id] = true
	for id in rec.home.keys():
		if not here.has(id):
			rec.home.erase(id)
	var used := {}
	for floor in entrance.get("understrike_floors", []):
		used[int(floor.id)] = 0
	for id in rec.home:
		used[rec.home[id]] = int(used.get(rec.home[id], 0)) + 1
	for id in _sorted(here):
		if rec.home.has(id):
			continue
		var best := -1
		for floor in entrance.understrike_floors:
			if best < 0 or used[int(floor.id)] < used[best]:
				best = int(floor.id)
		rec.home[id] = best
		used[best] += 1


static func shortage_text(rec: Dictionary) -> String:
	var parts: Array = []
	if not bool(rec.fed):
		parts.append("Residents are hungry: build or work farms.")
	if not bool(rec.air):
		parts.append("Life support is short of power: " + C3.FIX)
	return " ".join(parts)


static func record(w: SimWorld, entrance_id: int) -> Dictionary:
	return w.sys_state[KEY].get(entrance_id, {}) if on(w) else {}


static func _mine(w: SimWorld, fid: int, entrance_id: int) -> bool:
	var entrance: Dictionary = w.entities.get(entrance_id, {})
	return not record(w, entrance_id).is_empty() and int(entrance.get("owner", -1)) == fid and Power13.runs(w, entrance)


static func resident_name(id: int) -> String:
	var n := id % Xeno.ID_SPAN + id / Xeno.ID_SPAN * 7
	return "%s %s" % [C3.FIRST_NAMES[(n * 5) % C3.FIRST_NAMES.size()], C3.LAST_NAMES[(n * 7 + n / 24) % C3.LAST_NAMES.size()]]


## One resident {id, name, band, job, home, floor, health}; {} when not this side's or not living there. Reads only.
static func resident(w: SimWorld, fid: int, entrance_id: int, id: int) -> Dictionary:
	if not _mine(w, fid, entrance_id):
		return {}
	var rec := record(w, entrance_id)
	for k in _sorted(rec.cohorts):
		if (rec.cohorts[k] as Array).has(id):
			var home := int(rec.home.get(id, -1))
			var floors: Array = w.entities[entrance_id].understrike_floors
			var index := 0
			for i in floors.size():
				if int(floors[i].id) == home:
					index = i + 1
			return {"id": id, "name": resident_name(id), "band": String(k).get_slice(":", 0), "job": String(k).get_slice(":", 1),
				"home": home, "floor": index, "health": int(rec.health)}
	return {}


## Everything a population page needs, for side fid. Changes nothing. {} when this side runs no residents there.
static func page(w: SimWorld, fid: int, entrance_id: int) -> Dictionary:
	if not _mine(w, fid, entrance_id):
		return {}
	var rec := record(w, entrance_id)
	var entrance: Dictionary = w.entities[entrance_id]
	var out := {"bunker": entrance_id, "name": SimWorld.Network13.bunker_name(w, entrance_id), "total": Xeno.place_total(rec),
		"capacity": capacity(entrance), "bands": {}, "jobs": [], "idle": (rec.cohorts.get(Xeno.IDLE, []) as Array).size(),
		"floors": [], "why": shortage_text(rec)}
	for key in ["health", "pressure", "born", "died", "moved_in", "moved_out", "fed", "air"]:
		out[key] = rec[key]
	for band in Xeno.BANDS:
		out.bands[band] = Xeno.band_total(rec, band)
	for job in _sorted(rec.jobs):
		out.jobs.append({"job": job, "wanted": int(rec.jobs[job]), "filled": (rec.cohorts.get(Xeno.cohort("adult", job), []) as Array).size()})
	var floors: Array = entrance.understrike_floors
	for i in floors.size():
		var ids: Array = []
		for id in _sorted(rec.home):
			if int(rec.home[id]) == int(floors[i].id):
				ids.append(id)
		out.floors.append({"floor_id": int(floors[i].id), "floor": i + 1, "residents": ids.size(), "ids": ids})
	return out
