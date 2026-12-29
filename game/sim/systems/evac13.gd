extends RefCounted
## G13 slice 3 POP-05: one order moves a bunker's residents to another bunker over an open link, a group at a time.
## A group leaves and arrives in the same tick, so nobody is ever between two bunkers: nothing can lose or double them.
## Ids, names, cohorts and the move books are xeno12's; the destination's health is the average of both, by heads. A group
## takes children, adults and elders in the shares still to go, so households are not split by age.
## A cut route holds the rest where they are with a plain reason; it goes on by itself when the link is open again.
## sys_state.evac13 {from_id: {from, to, left, moved, next, reason}} exists only while an evacuation is running.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Xeno = preload("res://sim/xeno12.gd")

const KEY := "evac13"


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


static func running(w: SimWorld, from: int) -> Dictionary:
	return w.sys_state.get(KEY, {}).get(from, {})


static func _name(w: SimWorld, id: int) -> String:
	return SimWorld.Network13.bunker_name(w, id)


static func _route(w: SimWorld, from: int, to: int) -> int:
	return SimWorld.Network13.Freight13.route_cost(w, from, to)


static func _cut_text(w: SimWorld, from: int, to: int) -> String:
	return "No open link from %s to %s: reopen it and the rest follow." % [_name(w, from), _name(w, to)]


# ---------------------------------------------------------------- commands
## evac13_start {from, to, count or "all"}; evac13_stop {from}.
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var err: String = Life13.bunker_error(w, cmd, "from")
	if err != "":
		return err
	var from := int(cmd.from)
	if String(cmd.type) == "evac13_stop":
		return "No evacuation is running from this bunker." if running(w, from).is_empty() else ""
	err = Life13.bunker_error(w, cmd, "to")
	if err != "":
		return err
	var to := int(cmd.to)
	var count = cmd.get("count")
	if not (typeof(count) == TYPE_STRING and count == "all") \
			and not (typeof(count) in [TYPE_INT, TYPE_FLOAT] and int(count) >= 1):
		return "This order is not valid."
	if to == from:
		return "Choose another bunker to move to."
	if not running(w, from).is_empty():
		return "An evacuation is already running here: stop it first."
	if not running(w, to).is_empty():
		return "%s is being evacuated: stop that first." % _name(w, to)
	if Xeno.place_total(People13.record(w, from)) <= 0:
		return "Nobody lives in this bunker."
	if People13.record(w, to).is_empty():
		return "Choose another bunker to move to."
	if _route(w, from, to) < 0:
		return "There is no open link to %s." % _name(w, to)
	return SimWorld.Network13.Maglev13.Squads13.evac_error(w, cmd) if SimWorld.Network13.Maglev13.on(w) else ""   # slice 9: `by`, "maglev" or none


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var from := int(cmd.from)
	var owner := int(w.entities[from].owner)
	if String(cmd.type) == "evac13_stop":
		var job := running(w, from)
		_end(w, from)
		w.emit("Evac13", {"owner": owner, "building_id": from, "to_bunker": int(job.to), "moved": int(job.moved), "state": "stopped"})
		return
	var to := int(cmd.to)
	var total := Xeno.place_total(People13.record(w, from))
	var n: int = total if typeof(cmd.count) == TYPE_STRING else mini(total, int(cmd.count))
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {}
	w.sys_state[KEY][from] = {"from": from, "to": to, "left": n, "moved": 0, "next": w.tick + C3.EVAC_TICKS, "reason": "", "owner": owner}
	if cmd.has("by") and SimWorld.Network13.Maglev13.on(w):
		w.sys_state[KEY][from].by = String(cmd.by)   # slice 9
	w.emit("Evac13", {"owner": owner, "building_id": from, "to_bunker": to, "moved": 0, "state": "started"})


static func _end(w: SimWorld, from: int) -> void:
	var job := running(w, from)
	w.sys_state[KEY].erase(from)
	if (w.sys_state[KEY] as Dictionary).is_empty():
		w.sys_state.erase(KEY)
	if SimWorld.Network13.Maglev13.on(w):
		SimWorld.Network13.Maglev13.Squads13.evac_over(w, job)   # slice 9


# ---------------------------------------------------------------- tick (People13.tick)
static func tick(w: SimWorld) -> void:
	if not w.sys_state.has(KEY):
		return
	for from in _sorted(w.sys_state[KEY]):
		var job := running(w, from)
		if job.is_empty() or w.tick < int(job.next):
			continue
		var to := int(job.to)
		var src: Dictionary = w.entities.get(from, {})
		var dst: Dictionary = w.entities.get(to, {})
		var owner := int(job.owner)
		if src.is_empty() or dst.is_empty() or int(src.owner) != owner or int(dst.owner) != owner \
				or People13.record(w, from).is_empty() or People13.record(w, to).is_empty():
			_end(w, from)   # one of the two is lost: whoever has not left stays
			w.emit("Evac13", {"owner": owner, "building_id": from, "to_bunker": to, "moved": int(job.moved), "state": "lost"})
			continue
		if SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Maglev13.Squads13.last_riders(w, job):
			continue   # slice 9: nobody is left to go, the last ones are on their way
		var cost := _route(w, from, to)
		job.next = w.tick + maxi(C3.EVAC_TICKS, cost * C3.EVAC_TICKS_PER_CELL)
		if cost < 0:
			job.reason = _cut_text(w, from, to)
			continue
		job.reason = ""
		if SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Maglev13.Squads13.evac_step(w, job):
			continue   # slice 9: a train carries this group
		var a := People13.record(w, from)
		var b := People13.record(w, to)
		var kept: int = SimWorld.Network13.Maglev13.Squads13.promised(w, job) if SimWorld.Network13.Maglev13.on(w) else 0   # slice 9: a train comes for these
		var moved := move_group(a, b, mini(int(job.left) - kept, C3.EVAC_GROUP))
		job.moved = int(job.moved) + moved
		job.left = int(job.left) - moved
		settle(w, src, a)
		settle(w, dst, b)
		if (int(job.left) <= 0 or Xeno.place_total(a) == 0) and not (SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Maglev13.Squads13.rides(w, job)):
			finish(w, job)


## Everybody is there (or nobody is left to move).
static func finish(w: SimWorld, job: Dictionary) -> void:
	_end(w, int(job.from))
	w.emit("Evac13", {"owner": int(job.owner), "building_id": int(job.from), "to_bunker": int(job.to), "moved": int(job.moved), "state": "done"})


## Residents came or went: work and beds anew.
static func settle(w: SimWorld, entrance: Dictionary, rec: Dictionary) -> void:
	rec.jobs = People13.jobs_for(entrance)
	People13.assign(w, entrance, rec)
	People13._house(entrance, rec)


## Moves up to n residents from place a to place b: each band in its share of those still here, the longest idle first.
static func move_group(a: Dictionary, b: Dictionary, n: int) -> int:
	var total := Xeno.place_total(a)
	n = mini(n, total)
	if n <= 0:
		return 0
	var share := {}
	var given := 0
	for band in Xeno.BANDS:
		share[band] = Xeno.band_total(a, band) * n / total
		given += int(share[band])
	for band in ["adult", "child", "elder", "adult", "child", "elder"]:   # what the rounding left over
		if given < n and int(share[band]) < Xeno.band_total(a, band):
			share[band] += 1
			given += 1
	var before := Xeno.place_total(b)
	var moved := 0
	for band in Xeno.BANDS:
		var keys: Array = _sorted(a.cohorts).filter(func(k): return String(k).begins_with(band + ":"))
		if keys.has(Xeno.IDLE):
			keys.erase(Xeno.IDLE)
			keys.push_front(Xeno.IDLE)
		var want := int(share[band])
		for k in keys:
			while want > 0 and a.cohorts.has(k):
				var id: int = (a.cohorts[k] as Array).back()
				Xeno._drop(a, k, id)
				Xeno._put(b, k, id)
				Xeno._book(a, k, "moved_out", 1)
				Xeno._book(b, k, "moved_in", 1)
				want -= 1
				moved += 1
	a.moved_out = int(a.moved_out) + moved
	b.moved_in = int(b.moved_in) + moved
	b.health = (int(b.health) * before + int(a.health) * moved) / maxi(1, before + moved)
	return moved


## {from, to, to_name, left, moved, reason, over, effect} of the evacuation from this bunker, {} when none or not theirs.
static func page(w: SimWorld, fid: int, entrance_id: int) -> Dictionary:
	if not Life13._mine(w, fid, entrance_id):
		return {}
	var job := running(w, entrance_id)
	if job.is_empty():
		return {}
	var to := int(job.to)
	var aboard: int = SimWorld.Network13.Maglev13.Squads13.coming(w, to) if SimWorld.Network13.Maglev13.on(w) else 0   # slice 9
	var over: int = maxi(0, aboard + Xeno.place_total(People13.record(w, to)) + int(job.left) - People13.capacity(w.entities[to]))
	var out := {"from": entrance_id, "to": to, "to_name": _name(w, to), "left": int(job.left), "moved": int(job.moved),
		"reason": String(job.reason), "over": over, "effect": "" if over == 0 else C3.CROWD_TEXT % [_name(w, to), over]}
	if SimWorld.Network13.Maglev13.on(w):
		SimWorld.Network13.Maglev13.Squads13.evac_page(w, job, out)   # slice 9
	return out
