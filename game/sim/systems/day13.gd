extends RefCounted
## G13 slice 3 POP-02: what each resident of a bunker is doing at a tick. Pure reads for the view: nothing here changes
## state, draws a random number or is read by the sim. It follows from people13 (ids, jobs, homes), life13 (which posts
## are filled), the day plan in content13_s3 and, for an evacuation, evac13 (the group that leaves next).

const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Xeno = preload("res://sim/xeno12.gd")


## The activity of the day plan at a tick, with its start and length: {activity, start, length}.
static func plan(tick: int) -> Dictionary:
	var t: int = tick % C3.DAY_TICKS
	var out := {}
	for i in C3.DAY_PLAN.size():
		var start := int(C3.DAY_PLAN[i][0])
		if t >= start:
			var end: int = C3.DAY_TICKS if i + 1 == C3.DAY_PLAN.size() else int(C3.DAY_PLAN[i + 1][0])
			out = {"activity": String(C3.DAY_PLAN[i][1]), "start": start, "length": end - start}
	return out


## Who fills which post: {resident id: floor id}. The same order as Life13.modules, then the G12 rooms and wings.
static func work_floors(w: SimWorld, entrance: Dictionary, people: Dictionary, mods: Array) -> Dictionary:
	var out := {}
	var next := {}
	var take := func(job: String, n: int, floor_id: int) -> void:
		var ids: Array = people.cohorts.get(Xeno.cohort("adult", job), [])
		var from := int(next.get(job, 0))
		for i in range(from, mini(ids.size(), from + n)):
			out[ids[i]] = floor_id
		next[job] = from + n
	for m in mods:
		for p in m.posts:
			take.call(String(p.job), int(p.filled), int(m.floor_id))
	for floor in entrance.get("understrike_floors", []):
		if not U.sector_operational(floor):
			continue
		var room: Dictionary = floor.get("room", {})
		if not room.is_empty() and int(room.get("remaining_ticks", 0)) == 0 and Life13.floor_type(floor) == "" and SimWorld.Lab13.counts(room):
			for row in C3.room_jobs(String(room.get("type", ""))):
				take.call(String(row[0]), int(row[1]) * (C3.FULL_JOB_MULT if room.has("full13") else 1), int(floor.id))
		for row in SimWorld.Lab13.job_rows(floor):   # slice 6: add-on labs, refinery
			take.call(String(row[0]), int(row[1]), int(floor.id))
		for work in floor.get("works", []):
			var template := String(work.get("template", ""))
			if String(work.get("kind", "")) == "wing" and String(work.get("state", "")) == "done" \
					and C3.WING_JOBS.has(template) and not C3.WINGS.has(template):
				take.call(String(C3.WING_JOBS[template][0]), int(C3.WING_JOBS[template][1]), int(floor.id))
	return out


## The floor the bunker's portal to `to` stands on (any linked portal when none leads there), -1 with no portal.
static func portal_floor(w: SimWorld, entrance_id: int, to: int) -> int:
	var net: Dictionary = w.sys_state.network13
	var ids: Array = net.portals.keys()
	ids.sort()
	var best := -1
	for pid in ids:
		var portal: Dictionary = net.portals[pid]
		if int(portal.bunker) != entrance_id:
			continue
		var link: Dictionary = net.links.get(int(portal.get("link", -1)), {})
		var far := false
		for end in ([int(link.a), int(link.b)] if not link.is_empty() else []):
			far = far or (end != pid and int(net.portals.get(end, {}).get("bunker", -1)) == to)
		if best < 0 or far:
			best = pid
			if far:
				break
	return -1 if best < 0 else int(Links13._portal_floor(w, best).get("id", -1))


## The group on its way out of this bunker: {from, to, ids, phase, progress 0..100, from_floor, to_floor, left, reason}.
## {} when no evacuation runs here or it is not this side's. phase: "waiting" (no open link), "portal", "link", "arriving".
## They stay residents of `from` until they arrive, so nobody is ever between two books.
static func evacuation(w: SimWorld, fid: int, entrance_id: int, tick := -1) -> Dictionary:
	var job := Evac13.running(w, entrance_id)
	if job.is_empty() or not People13._mine(w, fid, entrance_id):
		return {}
	var to := int(job.to)
	var a := People13.record(w, entrance_id)
	if People13.record(w, to).is_empty():
		return {}
	var copy := {"cohorts": (a.cohorts as Dictionary).duplicate(true), "ledger": {}, "moved_out": 0, "health": int(a.health)}
	var there := {"cohorts": {}, "ledger": {}, "moved_in": 0, "health": 0}
	Evac13.move_group(copy, there, mini(int(job.left), C3.EVAC_GROUP))
	var ids: Array = []
	for k in there.cohorts:
		ids.append_array(there.cohorts[k])
	ids.sort()
	var phase := "waiting"
	var progress := 0
	var cost := Evac13._route(w, entrance_id, to)
	if cost >= 0 and String(job.reason) == "":
		var length: int = C3.EVAC_TICKS if int(job.moved) == 0 else maxi(C3.EVAC_TICKS, cost * C3.EVAC_TICKS_PER_CELL)   # the first group: evac13 waits EVAC_TICKS
		progress = clampi((length - (int(job.next) - (w.tick if tick < 0 else tick))) * 100 / length, 0, 100)
		phase = "portal" if progress < 34 else ("link" if progress < 67 else "arriving")
	return {"from": entrance_id, "to": to, "ids": ids, "phase": phase, "progress": progress,
		"from_floor": portal_floor(w, entrance_id, to), "to_floor": portal_floor(w, to, entrance_id),
		"left": int(job.left), "reason": String(job.reason)}


## One resident's row. `place` = {floor, activity, from, to, progress}.
static func _row(rec: Dictionary, id: int, cohort: String, work: int, place: Dictionary) -> Dictionary:
	var job := cohort.get_slice(":", 1)
	var row := {"id": id, "name": People13.resident_name(id), "band": cohort.get_slice(":", 0),
		"job": "" if job in ["none", "idle"] else job, "home": int(rec.home.get(id, -1)), "work": work, "health": int(rec.health)}
	row.merge(place)
	return row


static func _place(floor_id: int, activity: String, from := -1, to := -1, progress := 0) -> Dictionary:
	return {"floor": floor_id, "activity": activity, "from": from, "to": to, "progress": progress}


## Every resident of this bunker at a tick, ascending id: [{id, name, band, job, home, work, health, floor, activity,
## from, to, progress}]. activity: sleep, way, work, meal, free. from / to are floor ids while on the way.
static func _day(w: SimWorld, entrance: Dictionary, tick: int) -> Array:
	var rec := People13.record(w, int(entrance.id))
	var mods := Life13.modules(w, entrance, rec)
	var works := work_floors(w, entrance, rec, mods)
	var commons := -1
	for m in mods:
		if m.type == "commons" and Life13._working(m):
			commons = int(m.floor_id)
			break
	var now := plan(tick)
	var progress: int = (tick % C3.DAY_TICKS - int(now.start)) * 100 / int(now.length)
	var who := {}
	for k in rec.cohorts:
		for id in rec.cohorts[k]:
			who[id] = String(k)
	var ids: Array = who.keys()
	ids.sort()
	var out: Array = []
	for id in ids:
		var home := int(rec.home.get(id, -1))
		var work := int(works.get(id, -1))
		var activity := String(now.activity)
		if work < 0 and activity in ["way", "work"]:
			activity = "free"
		var table: int = commons if commons >= 0 else home
		var place := _place(home, activity)
		match activity:
			"meal":
				place = _place(table, activity)
			"free":
				place = _place(table if id % 2 == 0 else home, activity)
			"way":
				place = _place(home if progress < 50 else work, activity, home, work, progress)
			"work":
				place = _place(work, activity)
		out.append(_row(rec, id, who[id], work, place))
	return out


## What the view draws on one floor at a tick (-1: now). {} when not this side's bunker.
##   filled: posts filled on this floor, workers: their resident ids (as many), wherever they are now;
##   residents: up to C3.DAY_OPEN who are on this floor, those at work first; rest: {activity: n} for the others;
##   total: all who are on this floor. A group leaving by evacuation is "evacuate" with phase and progress: on the portal
##   floor of its bunker while "waiting" or "portal", on the portal floor of the other one while "arriving".
static func floor_view(w: SimWorld, fid: int, entrance_id: int, floor_id: int, tick := -1) -> Dictionary:
	if not People13._mine(w, fid, entrance_id):
		return {}
	var t: int = w.tick if tick < 0 else tick
	var entrance: Dictionary = w.entities[entrance_id]
	var going := evacuation(w, fid, entrance_id, t)
	var leaving := {}
	for id in going.get("ids", []):
		leaving[id] = true
	var workers: Array = []
	var at_work: Array = []
	var others: Array = []
	for row in _day(w, entrance, t):
		if int(row.work) == floor_id:
			workers.append(row.id)
		if leaving.has(row.id):
			if going.phase in ["waiting", "portal"] and int(going.from_floor) == floor_id:
				row.merge(_place(floor_id, "evacuate", -1, -1, int(going.progress)), true)
				row["phase"] = going.phase
				others.append(row)
		elif int(row.floor) == floor_id:
			(at_work if row.activity == "work" else others).append(row)
	var net_ids: Array = w.sys_state.network13.bunkers.keys()
	net_ids.sort()
	for from in net_ids:   # groups on their way in
		if from == entrance_id or int(Evac13.running(w, from).get("to", -1)) != entrance_id:
			continue
		var coming := evacuation(w, fid, from, t)
		if coming.get("phase", "") != "arriving" or int(coming.to_floor) != floor_id:
			continue
		for row in _day(w, w.entities[from], t):
			if (coming.ids as Array).has(row.id):
				row.merge(_place(floor_id, "evacuate", -1, -1, int(coming.progress)), true)
				row["phase"] = "arriving"
				row.work = -1
				others.append(row)
	var here: Array = at_work + others
	var rest := {}
	for row in here.slice(C3.DAY_OPEN):
		rest[row.activity] = int(rest.get(row.activity, 0)) + 1
	return {"bunker": entrance_id, "floor_id": floor_id, "tick": t, "activity": String(plan(t).activity),
		"filled": workers.size(), "workers": workers, "residents": here.slice(0, C3.DAY_OPEN), "rest": rest, "total": here.size()}
