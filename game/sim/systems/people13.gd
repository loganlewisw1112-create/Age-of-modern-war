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
const Life13 = preload("res://sim/systems/life13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")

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
			Life13.forget(w, id)
	var live: Array = []
	for id in _sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty():
			people.erase(id)
			Life13.forget(w, id)
		elif Power13.runs(w, entrance):
			if people.has(id):
				if int(w.sys_state.network13.bunkers[id].owner) == int(entrance.owner):   # just changed hands: the stock follows at the next owner sync
					live.append(id)
			else:
				people[id] = _found(entrance)
				Life13.of(w, entrance)
	Evac13.tick(w)   # POP-05
	if w.tick % C3.PEOPLE_TICKS == 0 and SimWorld.Network13.Maglev13.on(w):
		SimWorld.Network13.Maglev13.Squads13.people_step(w)   # slice 9: who sits in a train eats and breathes there
	if w.tick % C3.PEOPLE_TICKS != 0 or live.is_empty():
		return
	if w.sys_state.has("far13"):
		SimWorld.Network13.Far13.before_people(w, live)   # slice 9: which of them are far now
	for id in live:
		_step(w, w.entities[id], people[id])
	for id in live:
		_refugees(w, id, live)
	for id in live:
		_settle(w, w.entities[id], people[id])
	Supply13.step(w, live)   # LIFE-01c: alerts, and water / medicine between bunkers


## Jobs and homes. Both change nothing when they have just been done, so a bunker in which nobody came, went, grew up or changed work, and no floor changed, is left as it is
## (slice 9 NET-06: homes were half of the time of this step). What it looked like then is kept in w.cache only: after a load it is done once more, to the same result.
static func _settle(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	if not w.cache.has("people13_settled"):
		w.cache["people13_settled"] = {}
	var known: Dictionary = w.cache["people13_settled"]
	var manual: Dictionary = Life13.of(w, entrance).manual
	if known.get(int(entrance.id), []) == _looks(entrance, rec, manual):
		return
	assign(w, entrance, rec)
	_house(entrance, rec)
	known[int(entrance.id)] = _looks(entrance, rec, manual)


## All that assign and _house read: who does what, the work there is, the homes, the player's choices, the floors.
static func _looks(entrance: Dictionary, rec: Dictionary, manual: Dictionary) -> Array:
	return [rec.cohorts.hash(), rec.jobs.hash(), rec.home.hash(), manual.hash(), entrance.get("understrike_floors", []).hash()]


## Automation places the adults, life-critical jobs first when there are too few; the player's choices stay (civil13_job).
static func assign(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	var manual: Dictionary = Life13.of(w, entrance).manual
	var ids: Array = manual.keys()
	ids.sort()
	for id in ids:
		var now := ""
		for k in rec.cohorts:
			if String(k).begins_with("adult:") and (rec.cohorts[k] as Array).has(id):
				now = String(k)
		var job := String(manual[id])
		if now != "" and job != "idle" and not rec.jobs.has(job) and Life13.off_jobs(entrance).has(job):
			if now != Xeno.IDLE:   # its floor is switched off: the choice waits, the resident is free meanwhile
				Xeno._retask(rec, now, Xeno.IDLE, id)
		elif now == "" or (job != "idle" and not rec.jobs.has(job)):
			manual.erase(id)   # gone, grown old, or the module is: back to the automation
		elif now != Xeno.cohort("adult", job):
			Xeno._retask(rec, now, Xeno.cohort("adult", job), id)
	var left := Xeno.band_total(rec, "adult")
	var want := {}
	var order: Array = C3.JOB_ORDER.duplicate()
	for job in _sorted(rec.jobs):
		if not order.has(job):
			order.append(job)
	for job in order:
		if rec.jobs.has(job):
			want[job] = mini(int(rec.jobs[job]), left)
			left -= int(want[job])
	Xeno.place_assign(rec, want, manual)


static func _found(entrance: Dictionary) -> Dictionary:
	var rec := Xeno.place_new(int(entrance.id))
	rec.merge({"home": {}, "jobs": jobs_for(entrance), "fed": true, "air": true})
	for band in Xeno.BANDS:
		Xeno.place_arrive(rec, band, "idle" if band == "adult" else "none", int(C3.FOUNDING[band]))
	Xeno.place_assign(rec, rec.jobs)
	_house(entrance, rec)
	return rec


## Beds: a residential floor's quarters, none on the other civil floors, a G12 floor's bunks everywhere else.
static func capacity(entrance: Dictionary) -> int:
	var n := Life13.beds(entrance)
	for floor in entrance.get("understrike_floors", []):
		if Life13.floor_type(floor) == "":
			n += C3.HOUSING_PER_FLOOR
	return n


## Workers this bunker's finished rooms and wings ask for, {job: count}. A floor with no crew (residential) asks for none.
static func jobs_for(entrance: Dictionary) -> Dictionary:
	var out := {}
	for floor in entrance.get("understrike_floors", []):
		if not U.sector_operational(floor):
			continue
		var room: Dictionary = floor.get("room", {})
		var rows: Array = []
		if not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0 \
				and (bool(room.get("enabled", true)) or Life13.floor_type(floor) == "") \
				and SimWorld.Lab13.counts(room):   # a switched-off civil floor has no crew, nor has a lab floor that is off or not finished
			for row in C3.room_jobs(String(room.get("type", ""))):
				rows.append([row[0], int(row[1]) * (C3.FULL_JOB_MULT if room.has("full13") else 1)])
		for work in floor.get("works", []):
			if String(work.get("kind", "")) == "wing" and String(work.get("state", "")) == "done" and C3.WING_JOBS.has(String(work.template)):
				rows.append(C3.WING_JOBS[String(work.template)])
		rows.append_array(SimWorld.Lab13.job_rows(floor))   # slice 6: add-on labs, refinery
		for r in rows:
			out[r[0]] = int(out.get(r[0], 0)) + int(r[1])
	return out


static func _step(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	var fid := int(entrance.owner)
	var total := Xeno.place_total(rec)
	var due := int(rec.acc.get("meal", 0)) + total * C3.MEAL_PPM * int(Gov13.effect(w, int(entrance.id), "rations").meals) / 100
	var meal := due / Xeno.PPM
	rec.acc.meal = due % Xeno.PPM
	rec.fed = true
	var got := 0
	if Food12.has_food(w, fid):   # the G12 stock: residents eat from it with the army (no second food key)
		rec.fed = not Food12.hungry(w, fid) and Food12.stock(w, fid) >= maxi(1, meal)
		got = Food12.take(w, fid, meal, "residents")
		w.sys_state.food12.sides[fid].total_eaten += got   # the food stock's books: made - eaten - sold
	Life13.of(w, entrance).used.food += got
	var life := Life13.step(w, entrance, rec)
	rec.air = life.air
	var was := int(rec.pressure)
	Xeno.place_step(rec, C3.POP_RULES, life.merged({"fed": rec.fed, "room": maxi(0, capacity(entrance) - total)}))
	rec.jobs = SimWorld.Network13.Far13.jobs(w, entrance) if w.sys_state.has("far13") else jobs_for(entrance)
	var line := int(C3.POP_RULES.pressure_at)
	if was < line and int(rec.pressure) >= line:
		w.emit("People13Refugees", {"building_id": int(entrance.id), "owner": fid, "people": Xeno.place_total(rec),
			"name": SimWorld.Network13.bunker_name(w, int(entrance.id)), "reason": shortage_text(rec, Life13.of(w, entrance).why)})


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
		if not live.has(other) or int(w.entities[other].owner) != int(w.entities[id].owner) \
				or Gov13.value(w, other, "refuge") == "closed" or not Evac13.running(w, other).is_empty():
			continue
		var to: Dictionary = people[other]
		var room: int = capacity(w.entities[other]) - Xeno.place_total(to)
		if SimWorld.Network13.Maglev13.on(w):
			room -= SimWorld.Network13.Maglev13.Squads13.coming(w, other)   # slice 9: who sits in a train has a place there
		if int(to.pressure) < int(C3.POP_RULES.pressure_at) and room > 0:
			var moved := Xeno.place_move(rec, to, mini(n, room))
			w.emit("People13Moved", {"building_id": id, "to_bunker": other, "people": moved.size(), "owner": int(w.entities[id].owner)})
			return


## Homes: the dead and the gone lose theirs. A bunk on a working Residential floor comes first, whoever else holds one on
## another floor moves in as soon as it is free; then the bunks of the plain floors; with every bunk taken the rest sleep
## crowded. Ascending id; a resident with a place of the best kind keeps it; a newcomer takes the emptiest floor (highest
## floor wins a tie).
static func _house(entrance: Dictionary, rec: Dictionary) -> void:
	var here := {}
	for k in rec.cohorts:
		for id in rec.cohorts[k]:
			here[id] = true
	for id in rec.home.keys():
		if not here.has(id):
			rec.home.erase(id)
	var quarters := {}   # floor id -> bunks, in floor order
	var plain := {}
	var open := {}       # any floor in working order
	for floor in entrance.get("understrike_floors", []):
		if Life13.floor_beds(floor) > 0:
			quarters[int(floor.id)] = Life13.floor_beds(floor)
		elif Life13.floor_type(floor) == "" and U.sector_operational(floor):
			plain[int(floor.id)] = C3.HOUSING_PER_FLOOR
		if U.sector_operational(floor):
			open[int(floor.id)] = 0
	var used := {}
	var rest: Array = _sorted(here)
	for caps in [quarters, plain]:
		rest = _bunk(rec.home, caps, used, rest)
	if rest.is_empty():
		return
	# crowded: over the bunks of the bunk floors; a lost floor takes nobody while another stands
	var spare := quarters.merged(plain)
	if spare.is_empty():
		spare = open
	if spare.is_empty():
		for floor in entrance.get("understrike_floors", []):
			spare[int(floor.id)] = 0
	var later: Array = []
	for id in rest:
		var home := int(rec.home.get(id, -1))
		if spare.has(home):
			used[home] = int(used.get(home, 0)) + 1
		else:
			later.append(id)
	for id in later:
		rec.home[id] = _emptiest(spare, used, false)
		used[rec.home[id]] = int(used.get(rec.home[id], 0)) + 1


## Fills one kind of bunk: first those who already sleep there, then the others. Returns who is still without one.
static func _bunk(home: Dictionary, caps: Dictionary, used: Dictionary, ids: Array) -> Array:
	var others: Array = []
	for id in ids:
		var at := int(home.get(id, -1))
		if caps.has(at) and int(used.get(at, 0)) < int(caps[at]):
			used[at] = int(used.get(at, 0)) + 1
		else:
			others.append(id)
	var rest: Array = []
	for id in others:
		var at := _emptiest(caps, used, true)
		if at < 0:
			rest.append(id)
		else:
			home[id] = at
			used[at] = int(used.get(at, 0)) + 1
	return rest


static func _emptiest(caps: Dictionary, used: Dictionary, with_room: bool) -> int:
	var best := -1
	for floor_id in caps:
		var n := int(used.get(floor_id, 0))
		if with_room and n >= int(caps[floor_id]):
			continue
		if best < 0 or n < int(used.get(best, 0)):
			best = floor_id
	return best


## why: life13's {supply: cause}; supplies short for one cause share one line.
static func shortage_text(rec: Dictionary, why: Dictionary = {}) -> String:
	var parts: Array = []
	if not bool(rec.fed):
		parts.append("Residents are hungry: build or work farms.")
	var harm := why.duplicate()
	harm.erase("medicine")   # it slows recovery, it drives nobody out: Life13.page reports it
	parts.append_array(Life13.shortage_lines(harm))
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
		"floors": [], "why": shortage_text(rec, Life13.record(w, entrance_id).get("why", {}))}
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
