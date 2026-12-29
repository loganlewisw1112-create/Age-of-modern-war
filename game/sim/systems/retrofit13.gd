extends RefCounted
## G13 slice 7 VEH-02: a saved design built in a War Factory or a Workshop, and refit jobs in the Workshops (CONTRACTS_S7 sections 7.1 and 7.3).
##   sys_state.retrofit13 {ver, next, jobs {uid {id, n, owner, bunker, floor, from, packs, name, did, cost, paid, ticks, left, part, phase "wait"|"work", why,
##     group}}, guests {uid {bunker, floor, home}}}: made with the first job and gone with the last, so a match without a refit has no key.
##     n: its place in the one waiting line. from: the floor it came from (-1: it stood on the Workshop floor). left / ticks: whole ticks, part: hundredths.
##     guests: vehicles whose refit is done and that still stand in the Workshop; one makes room when the next in line finds no bay.
##   unit.refit13 = true exactly while its job is at work: the one mark everything that could move a vehicle looks at.
## The price is paid when work starts, from this bunker's own stock first; a waiting job holds no money. A cancelled job gives back paid x left / ticks.
## The old packages stay on until the last tick. Waiting jobs are looked at every LOOK ticks in the order they were given; integer rules only.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")

const KEY := "retrofit13"
const FLAG := "refit13"
const LOOK := 10             # ticks between two looks at the waiting line. PROVISIONAL
const OFF_SHARE := 4         # taking a package off costs a quarter of its ticks. PROVISIONAL
const BUILD_SHARE := 2       # fitted on the line, a package takes half its ticks. PROVISIONAL
const SMALL_PLACES := 1      # FULL_FLOORS section 7: the small Workshop refits one vehicle at a time
const STAY := ["understrike_service", "understrike_service_template", "network13_cancel_trip", "network13_set_home"]   # orders that leave a vehicle where it is

const HELD := "The %s is being refitted. Cancel the refit first."
const WAITS := "The %s waits for its refit. Cancel the refit first."
const IN_COMPANY := "The %s is in its company's refit. Cancel that refit first."
const NOT_SECURE := "No repairs: this floor is not secure"   # the repair loop's sentence (Understrike11.repair_why)
const ON_HOLD := "The %s is on Hold: take it off Hold first."
const IN_FORCE := "The %s is in the reaction force: take it off first."
const ON_TRIP := "The %s is on a trip."
const ONE_OF_TWO := "Choose a design or packages, not both."
const ON_WAY := "On its way to the Workshop."
const MOVING := "Waiting until it stands still."
const NO_BAY := "Waiting: no free bay on %s."
const AHEAD := "Waiting for the Workshop: %d ahead of it."
const ONE_AT_A_TIME := "Waiting: this Workshop refits one vehicle at a time."


# ================================================================ state
static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state.get(KEY, {})


static func _jobs(w: SimWorld) -> Dictionary:
	return _st(w).get("jobs", {})


static func _sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids


## The jobs in the order they were given.
static func _in_line(w: SimWorld) -> Array:
	var out: Array = _jobs(w).values()
	out.sort_custom(func(a, b): return int(a.n) < int(b.n))
	return out


static func _tidy(w: SimWorld) -> void:
	var st := _st(w)
	if st.has("guests") and (st.guests as Dictionary).is_empty():
		st.erase("guests")
	if not st.is_empty() and (st.jobs as Dictionary).is_empty() and not st.has("guests"):
		w.sys_state.erase(KEY)


static func _name(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


static func _b(entrance: Dictionary, floor_id: int) -> String:
	return "B%d" % (Floor11.floor_index(entrance, floor_id) + 1)


static func _is_full(floor: Dictionary) -> bool:
	return String(floor.get("room", {}).get("full13", "")) == "workshop"


static func _here(floor: Dictionary, uid: int) -> bool:
	return (floor.get("vehicles", []) as Array).any(func(v): return int(v.id) == uid)


# ================================================================ building a design (Production, section 7.1)
## "" or why side fid cannot build `item` as its design `did` now: the design, then the whole price. Production has checked everything about the recipe.
static func build_error(w: SimWorld, fid: int, item: String, did: int) -> String:
	var D = SimWorld.Design13
	var err: String = D.legal(w, fid, item, {}) if not D.plays(w, fid) else ""
	if err != "":
		return err
	var d: Dictionary = D.design(w, fid, did)
	if d.is_empty():
		return D.GONE
	if D.recipe_of(String(d.base)) != item:
		return "This design is for the %s." % String(Content.unit(String(d.base)).get("name", d.base))
	err = D.legal(w, fid, String(d.base), d.packs)
	return err if err != "" else w.can_afford(fid, build_cost(Content.production(item).cost, String(d.base), d.packs))


## What a queue entry keeps of a design: its own copy, so changing or deleting the design changes nothing that was paid for.
static func build_design(w: SimWorld, fid: int, did: int) -> Dictionary:
	var d: Dictionary = SimWorld.Design13.design(w, fid, did)
	return {"name": String(d.name), "packs": d.packs, "did": did, "base": String(d.base)}


## Recipe and packages together: what is spent, and what the entry's `paid` holds.
static func build_cost(cost: Dictionary, base: String, packs: Dictionary) -> Dictionary:
	var out := cost.duplicate()
	var more: Dictionary = SimWorld.Design13.price(base, packs)
	for k in more:
		if int(more[k]) > 0:
			out[k] = int(out.get(k, 0)) + int(more[k])
	return out


## Seconds the packages of a queue entry add to the recipe's time.
static func build_seconds(design: Dictionary) -> float:
	return SimWorld.Design13.ticks(String(design.base), design.packs) / float(BUILD_SHARE * SimWorld.TICK_RATE)


## Production._complete: the new vehicle gets its packages. A side that may not have them (a captured factory) gets the plain vehicle.
static func fit_new(w: SimWorld, unit: Dictionary, design: Dictionary) -> void:
	var D = SimWorld.Design13
	if D.legal(w, int(unit.owner), String(unit.def), design.packs) == "":
		D.fit(w, unit, design.packs, String(design.name), int(design.did), D.price(String(unit.def), design.packs))


# ================================================================ price and time of a refit
## Only packages the vehicle does not have yet are paid and fitted; one that comes off costs time and gives nothing back.
static func cost_of(unit: Dictionary, packs: Dictionary) -> Dictionary:
	return SimWorld.Design13.price(String(unit.def), _new(unit, packs))


static func ticks_of(unit: Dictionary, packs: Dictionary) -> int:
	var D = SimWorld.Design13
	var off := {}
	var old: Dictionary = D.packs_of(unit)
	for slot in old:
		if packs.get(slot, "") != old[slot]:
			off[slot] = old[slot]
	return maxi(1, D.ticks(String(unit.def), _new(unit, packs)) + D.ticks(String(unit.def), off) / OFF_SHARE)


static func _new(unit: Dictionary, packs: Dictionary) -> Dictionary:
	var old: Dictionary = SimWorld.Design13.packs_of(unit)
	var out := {}
	for slot in packs:
		if old.get(slot, "") != packs[slot]:
			out[slot] = packs[slot]
	return out


## The unused share of a job's price, rounded down.
static func refund_of(job: Dictionary) -> Dictionary:
	var out := {}
	for k in job.paid:
		var n := int(job.paid[k]) * int(job.left) / int(job.ticks)
		if n > 0:
			out[k] = n
	return out


# ================================================================ orders (Network13 has checked side, own bunker and field types)
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var uid := int(cmd.vehicle_id)
	if String(cmd.type) == "retrofit13_cancel":
		return "" if int(_jobs(w).get(uid, {}).get("bunker", -1)) == int(entrance.id) else "That vehicle is not being refitted."
	if cmd.has("design_id") and cmd.has("packs"):
		return ONE_OF_TWO
	if not cmd.has("design_id") and not cmd.has("packs"):
		return SimWorld.Network13.CS7.BAD_SHAPE   # one of the two says what it shall get
	var unit := _vehicle(entrance, uid)
	var packs: Dictionary = cmd.get("packs", {})
	if cmd.has("design_id"):
		var d: Dictionary = SimWorld.Design13.design(w, int(cmd.issuer), int(cmd.design_id))
		if d.is_empty():
			return SimWorld.Design13.GONE
		if not unit.is_empty() and String(unit.def) != String(d.base):
			return "This design is for the %s." % String(Content.unit(String(d.base)).get("name", d.base))
		packs = d.packs
	return order_error(w, entrance, unit, packs)


## "" or why this vehicle of the bunker cannot be given a refit to `packs`. Also for the screens and the company refit (Reorg13).
static func order_error(w: SimWorld, entrance: Dictionary, unit: Dictionary, packs: Dictionary) -> String:
	if unit.is_empty():
		return "Choose a vehicle in this bunker."
	var shop := _shop_for(entrance, unit)
	if shop.is_empty():
		return "This bunker has no Workshop."
	var err: String = SimWorld.Design13.legal(w, int(entrance.owner), String(unit.def), packs)
	if err != "":
		return err
	if SimWorld.Design13.tidy(packs) == SimWorld.Design13.packs_of(unit):
		return "The %s already has these packages." % _name(unit)
	if _jobs(w).has(int(unit.id)):
		return "The %s is already being refitted." % _name(unit)
	err = _taken(w, unit)
	if err != "":
		return err
	if unit.has(SimWorld.Network13.Command13.FLAG):
		return IN_FORCE % _name(unit)
	if not _here(shop, int(unit.id)) and not SimWorld.Network13.Trips13._lift_ok(unit):
		return "The %s is too big for the lift: it cannot reach the Workshop." % _name(unit)
	return ""


## An own vehicle standing or driving on a floor of this bunker, or {}.
static func _vehicle(entrance: Dictionary, uid: int) -> Dictionary:
	var unit := Floor11.find_unit(entrance, uid)
	if unit.is_empty() or not Floor11.is_vehicle(entrance, unit) or int(unit.owner) != int(entrance.owner) or Floor11.floor_of(entrance, unit).is_empty():
		return {}
	return unit


## "" or the job elsewhere that a vehicle has now: a trip, a train, a bore, a carrier's load, a find.
static func _taken(w: SimWorld, unit: Dictionary) -> String:
	var uid := int(unit.id)
	var N = SimWorld.Network13
	if not N.trip_of(w, uid).is_empty() or not N.Rail13.Trains13.train_of(w, unit).is_empty():
		return ON_TRIP % _name(unit)
	if N.Signature13.working(w, unit):
		return "The %s is boring." % _name(unit)
	if w.sys_state.network13.get("loads", {}).has(uid) or N.Trips13._boarding(w, uid):
		return "The %s is being loaded." % _name(unit)
	return "The %s is on another job." % _name(unit) if not unit.has(FLAG) and N.busy(w, uid) else ""


## The Workshop floor that refits this vehicle: the one it stands on, else the one a damaged vehicle would go to, else the first. {} = there is none.
static func _shop_for(entrance: Dictionary, unit: Dictionary) -> Dictionary:
	var shops: Array = (entrance.get("understrike_floors", []) as Array).filter(func(f): return _is_shop(f))
	for floor in shops:
		if _here(floor, int(unit.id)):
			return floor
	var best: Dictionary = SimWorld.FullFloor13.repair_floor(entrance, unit)
	if best.is_empty():
		best = SimWorld.FullFloor13.queue_floor(entrance)
	return best if not best.is_empty() or shops.is_empty() else shops[0]


static func _is_shop(floor: Dictionary) -> bool:
	return floor.get("room", {}).get("type", "") == "workshop" and int(floor.room.get("remaining_ticks", 0)) == 0


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	SimWorld.Network13.Trips13.player_command(w, cmd)   # B-303: every order of the player to a vehicle in a bunker ends its wait for a parking spot
	var uid := int(cmd.vehicle_id)
	if String(cmd.type) == "retrofit13_cancel":
		cancel(w, uid)
		return
	var d: Dictionary = SimWorld.Design13.design(w, int(cmd.issuer), int(cmd.design_id)) if cmd.has("design_id") else {"packs": cmd.packs, "name": "", "id": -1}
	order(w, entrance, _vehicle(entrance, uid), d.packs, String(d.name), int(d.id))


## Puts a vehicle in line (order_error has said ""). group: the company refit it belongs to (Reorg13), -1 for none.
static func order(w: SimWorld, entrance: Dictionary, unit: Dictionary, packs: Dictionary, name: String, did: int, group := -1) -> void:
	if not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"ver": 1, "next": 1, "jobs": {}}
	var st := _st(w)
	var shop := _shop_for(entrance, unit)
	var uid := int(unit.id)
	var here := _here(shop, uid)
	var n := ticks_of(unit, packs)
	st.jobs[uid] = {"id": uid, "n": int(st.next), "owner": int(entrance.owner), "bunker": int(entrance.id), "floor": int(shop.id),
		"from": -1 if here else int(Floor11.floor_of(entrance, unit).id), "packs": SimWorld.Design13.tidy(packs), "name": name, "did": did,
		"cost": cost_of(unit, packs), "paid": {}, "ticks": n, "left": n, "part": 0, "phase": "wait", "why": "", "group": group}
	st.next = int(st.next) + 1
	if st.get("guests", {}).has(uid):   # it stands there from an earlier refit: it still came from elsewhere
		st.jobs[uid].from = int(st.guests[uid].home)
		st.guests.erase(uid)
		_tidy(w)
	w.emit("Retrofit13Queued", _ev(st.jobs[uid]))


static func _ev(job: Dictionary, more := {}) -> Dictionary:
	return {"owners": [int(job.owner)], "building_id": int(job.bunker), "vehicle_id": int(job.id), "name": String(job.name)}.merged(more)


## Ends a job at the player's word: the unused share comes back. {} when nothing was paid.
static func cancel(w: SimWorld, uid: int) -> void:
	var job: Dictionary = _jobs(w).get(uid, {})
	if not job.is_empty():
		_give_up(w, job, "")


## Ends a job with its unused share paid back into this bunker.
static func _give_up(w: SimWorld, job: Dictionary, why: String) -> void:
	var entrance: Dictionary = w.entities.get(int(job.bunker), {})
	var back := refund_of(job)
	SimWorld.FullFloor13._refund(w, entrance, back, "retrofit13_cancel")
	_end(w, job)
	w.emit("Retrofit13Cancelled", _ev(job, {"refund": back, "why": why}))


## Ends a job and its price with it (the vehicle, the bunker or the side is gone).
static func _lose(w: SimWorld, job: Dictionary) -> void:
	_end(w, job)
	w.emit("Retrofit13Lost", _ev(job, {"paid": (job.paid as Dictionary).duplicate()}))


static func _end(w: SimWorld, job: Dictionary) -> void:
	var uid := int(job.id)
	_jobs(w).erase(uid)
	SimWorld.Design13.find_unit(w, uid).erase(FLAG)
	SimWorld.Reorg13.unit_of(w, uid).erase(FLAG)   # aboard a carrier or an aircraft: a mark left behind would keep it from every repair
	for floor in w.entities.get(int(job.bunker), {}).get("understrike_floors", []):   # out of the full Workshop's line, unless it waits there for repairs too
		var q: Array = floor.get("room", {}).get("queue13", [])
		var unit := Floor11.find_unit(w.entities[int(job.bunker)], uid)
		if q.has(uid) and (unit.is_empty() or not SimWorld.Network13.BorerParts13.hurt(unit)):
			q.erase(uid)
			if q.is_empty():
				floor.room.erase("queue13")
	_tidy(w)


# ================================================================ tick
## Network13.tick, after Design13.tick, only with design13 on.
static func tick(w: SimWorld) -> void:
	if not w.sys_state.has(KEY):
		return
	var look: bool = w.tick % LOOK == 0
	var line := {}   # floor id -> waiting jobs so far
	var full := {}   # floor id -> nobody passes the first in line there; true: it finds no bay, so a guest goes
	for job in _in_line(w):
		var entrance: Dictionary = w.entities.get(int(job.bunker), {})
		if entrance.is_empty() or int(entrance.owner) != int(job.owner):
			_lose(w, job)
			continue
		var unit := _vehicle(entrance, int(job.id))
		if unit.is_empty():
			if String(job.phase) == "work" and SimWorld.Design13.find_unit(w, int(job.id)).is_empty():
				_lose(w, job)
			else:
				_give_up(w, job, "It left this bunker.")
			continue
		var floor := U._floor(entrance, int(job.floor))
		if String(job.phase) == "work":
			if floor.is_empty() or not _is_shop(floor) or not _here(floor, int(job.id)):
				_give_up(w, job, "The Workshop is gone.")
			else:
				_work(w, entrance, floor, unit, job)
		elif look:
			if floor.is_empty() or not _is_shop(floor):
				floor = _shop_for(entrance, unit)
				if floor.is_empty():
					_give_up(w, job, "This bunker has no Workshop.")
					continue
				job.floor = int(floor.id)
			var ahead := int(line.get(int(floor.id), 0))
			line[int(floor.id)] = ahead + 1
			job.why = _wait(w, entrance, floor, unit, job, ahead, full)
	if look and w.sys_state.has(KEY):
		_send_guests(w, full)
		_tidy(w)


static func _work(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, job: Dictionary) -> void:
	var stop := why(w, entrance, floor, unit)
	if stop != String(job.why):
		job.why = stop
		if stop != "":
			w.emit("Retrofit13Paused", _ev(job, {"why": stop}))
	if stop != "":
		return
	job.part = int(job.part) + SimWorld.FullFloor13.repair_mult(floor)
	job.left = maxi(0, int(job.left) - int(job.part) / 100)
	job.part = int(job.part) % 100
	if int(job.left) > 0:
		return
	SimWorld.Design13.fit(w, unit, job.packs, String(job.name), int(job.did), SimWorld.Design13.price(String(unit.def), job.packs))
	var st := _st(w)
	if not st.has("guests"):
		st.guests = {}
	st.guests[int(job.id)] = {"bunker": int(job.bunker), "floor": int(job.floor), "home": int(job.from)}
	_end(w, job)
	w.emit("Retrofit13Done", _ev(job))


## One look at a waiting job: brings its vehicle to the Workshop, or starts. Returns why it still waits ("" = it is at work now).
static func _wait(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, job: Dictionary, ahead: int, full: Dictionary) -> String:
	var fid := int(floor.id)
	var stop := _taken(w, unit)
	if stop == "" and unit.has(SimWorld.Network13.Command13.FLAG):
		stop = IN_FORCE % _name(unit)
	if stop == "" and SimWorld.Network13.Trips13.on_hold(unit):
		stop = ON_HOLD % _name(unit)
	if stop == "":
		stop = _shop_stop(w, entrance, floor, unit)
	if stop != "":
		return stop
	if not _still(entrance, unit):
		if Floor11.waiting_for_lift(entrance, int(unit.id)) and not _room_for(entrance, floor, unit):
			full[fid] = true   # others took its bay while it made way at the landing: the lift holds it until one goes
			return NO_BAY % _b(entrance, fid)
		if bool(unit.get("uorder", {}).get(SimWorld.Network13.Trips13.WAY_KEY, false)) and not full.has(fid):
			full[fid] = false   # it lets a rider off the lift before it goes on: its bay is not promised meanwhile, so nobody passes it
		return MOVING if _here(floor, int(unit.id)) else ON_WAY
	if not _here(floor, int(unit.id)):
		if _is_full(floor):
			SimWorld.FullFloor13.queue_repair(w, entrance, floor, unit)   # the full Workshop's own line brings it in (FullFloor13._tick_queue)
			if not bool(full.get(fid, false)) and _spot(w, entrance, floor, unit) == Vector2.INF:
				full[fid] = true
			return SimWorld.FullFloor13.queue_text(floor, int(unit.id))
		if full.has(fid):
			return AHEAD % ahead
		var way := _drive(w, entrance, floor, unit)
		if way != ON_WAY:
			full[fid] = true
		return way
	if not _in_place(floor, unit):
		return _drive(w, entrance, floor, unit)
	return _start(w, entrance, floor, unit, job)


static func _start(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, job: Dictionary) -> String:
	var short: String = SimWorld.Stock13.can_spend_at(w, entrance, job.cost)   # first: that is what the player can do something about
	if short == "" and not _is_full(floor) and _at_work(w, floor) >= SMALL_PLACES:
		short = ONE_AT_A_TIME
	if short != "" or not SimWorld.Stock13.spend_at(w, entrance, job.cost, "retrofit13"):
		return short
	job.paid = (job.cost as Dictionary).duplicate()
	job.phase = "work"
	unit[FLAG] = true
	unit.erase(SimWorld.Network13.Trips13.PARK_WHY)   # it stands where it is worked on
	w.emit("Retrofit13Started", _ev(job, {"paid": job.paid.duplicate(), "ticks": int(job.ticks)}))
	return ""


## Jobs at work on this floor.
static func _at_work(w: SimWorld, floor: Dictionary) -> int:
	return _jobs(w).values().filter(func(j): return String(j.phase) == "work" and int(j.floor) == int(floor.id)).size()


static func _bays(unit: Dictionary) -> int:
	return SimWorld.FullFloor13._size(unit)


## The Workshop itself stops: a raid, the enemy, no power, switched off, being fitted out. The sentences are the repair loop's.
static func _shop_stop(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> String:
	if floor.has("raid"):
		return NOT_SECURE
	var stop: String = U.shop_why(w, entrance, floor, unit)
	return "" if stop == U.REPAIR_NOT_IN_BAY else stop


## No order drives it, it waits for no spot and no cabin holds it.
static func _still(entrance: Dictionary, unit: Dictionary) -> bool:
	return unit.has("ufp") and (unit.get("uorder", {}) as Dictionary).is_empty() and not unit.has("understrike_march") \
		and not Floor11.in_cabin(entrance, int(unit.id)) and not Floor11.waiting_for_lift(entrance, int(unit.id))


## It stands where it can be worked on: in a run of bays it fits; in a small Workshop also anywhere clear of the lift landing.
static func _in_place(floor: Dictionary, unit: Dictionary) -> bool:
	if _is_full(floor):
		return SimWorld.FullFloor13.in_repair_bay(floor, unit)
	return _run_near(floor, unit, unit.ufp) or not SimWorld.Network13.Trips13.on_landing(unit, unit.ufp, floor)


static func _run_near(floor: Dictionary, unit: Dictionary, at: Vector2) -> bool:
	var F = SimWorld.FullFloor13
	var taken: Array = []
	taken.resize(F.bays(floor))
	taken.fill(false)
	return F._run_at(F.bay_points(floor), taken, _bays(unit), at) >= 0


## A free spot of `floor` for this vehicle that no hull covers: in a full Workshop a run of repair bays, never its wing's service bay. Vector2.INF when there
## is none.
static func _spot(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> Vector2:
	var F = SimWorld.FullFloor13
	if not _here(floor, int(unit.id)) and not F.fits(floor, _bays(unit), entrance):
		return Vector2.INF
	if _is_full(floor):
		return F.line_spot(w, entrance, floor, unit)
	var spot: Vector2 = F.claim_spot(entrance, floor, unit)
	return spot if spot != Vector2.INF and SimWorld.Network13.Trips13._spot_clear(floor, unit, spot, w) else Vector2.INF


## True while `floor` has bays for this vehicle beside all that stand there or are promised, its own promise left out.
static func _room_for(entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> bool:
	var c: Dictionary = SimWorld.FullFloor13.claims(floor, entrance, -1, unit)
	return not bool(c.over) and SimWorld.FullFloor13._first_run(c.taken, _bays(unit)) >= 0


## Orders a standing vehicle to a free bay of `floor` (the lift takes it there), as FullFloor13._tick_queue does. Returns ON_WAY, or why it cannot go now.
static func _drive(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> String:
	var T = SimWorld.Network13.Trips13
	var spot := _spot(w, entrance, floor, unit)
	if spot == Vector2.INF:
		return NO_BAY % _b(entrance, int(floor.id))
	var cmd := {"type": "understrike_order", "issuer": int(entrance.owner), "building_id": int(entrance.id),
		"floor_id": int(floor.id), "order": "move", "bunker_unit_ids": [int(unit.id)], "target_x": spot.x, "target_y": spot.y}
	var err: String = Floor11.validate_command(w, cmd)
	if err != "":
		return err
	Floor11.apply_order(w, cmd)
	unit.erase(T.PARK_WHY)
	if unit.has("uorder"):
		unit.uorder[T.PARK_KEY] = true   # its target is the bay itself, checked again once it is on that floor (B-304)
	return ON_WAY


## Vehicles whose refit is done: one leaves a Workshop where the first in line finds no bay, back to the floor it came from or the first other one with
## room. A damaged one stays for its repair, one the player has given an order is his.
static func _send_guests(w: SimWorld, full: Dictionary) -> void:
	var guests: Dictionary = _st(w).get("guests", {})
	for uid in _sorted(guests):
		var g: Dictionary = guests[uid]
		var entrance: Dictionary = w.entities.get(int(g.bunker), {})
		var floor := U._floor(entrance, int(g.floor)) if not entrance.is_empty() else {}
		if floor.is_empty() or not _here(floor, int(uid)):
			guests.erase(uid)
			continue
		var unit := Floor11.find_unit(entrance, int(uid))
		if not bool(full.get(int(floor.id), false)) or not _still(entrance, unit) or _taken(w, unit) != "" or SimWorld.Network13.BorerParts13.hurt(unit) or floor.has("raid"):
			continue
		if not _in_place(floor, unit) and _drive(w, entrance, floor, unit) == ON_WAY:
			full.erase(int(floor.id))   # it stood across the bays: into its own is enough
			continue
		var ways: Array = (entrance.understrike_floors as Array).filter(func(f): return int(f.id) == int(g.home))
		ways.append_array((entrance.understrike_floors as Array).filter(func(f): return int(f.id) != int(g.home) and int(f.id) != int(floor.id) and not _is_shop(f)))
		for dest in ways:
			if U.sector_operational(dest) and not dest.has("raid") and _drive(w, entrance, dest, unit) == ON_WAY:
				full.erase(int(floor.id))   # one is enough for the first in line
				break


# ================================================================ what others ask
## Network13.busy: true while this vehicle is being worked on (Jam13 leaves it alone).
static func busy(w: SimWorld, unit_id: int) -> bool:
	return String(_jobs(w).get(unit_id, {}).get("phase", "")) == "work"


## Slice 9, the maglev and its terminal: "" or why they may not take this vehicle: its refit is at work or waits for it, or a company refit has not let go of it.
static func claim_error(w: SimWorld, unit: Dictionary) -> String:
	var uid := int(unit.id)
	if _jobs(w).has(uid):
		return (HELD if busy(w, uid) else WAITS) % _name(unit)
	return IN_COMPANY % _name(unit) if SimWorld.Reorg13.in_refit(w, uid) else ""


## First line of Command13.held_error, which every bunker order passes (Network13, Rail13 and Understrike11 ask it), and Floor11.validate_command for orders on
## the floors: "" or why a vehicle named in it may not leave. Own orders that must stay possible (retrofit13_*) do not come here.
static func held_error(w: SimWorld, entrance: Dictionary, cmd: Dictionary) -> String:
	if not w.sys_state.has(KEY) or STAY.has(String(cmd.type)):
		return ""
	if String(cmd.type) == "understrike_order" and String(cmd.get("order", "move")) in ["hold", "stop"]:
		return ""
	var ids: Array = SimWorld.Network13.Trips13.command_vehicles(w, cmd)
	if cmd.get("vehicle_ids") is Array:
		ids.append_array((cmd.vehicle_ids as Array).filter(func(i): return typeof(i) in [TYPE_INT, TYPE_FLOAT]))
	for id in ids:
		if busy(w, int(id)):
			return HELD % _name(SimWorld.Design13.find_unit(w, int(id)))
	if ids.is_empty() or ids == [-1]:   # Raise All, Drive Out All: those that can go do; when every one is held it says so
		if String(cmd.type) == "understrike_emerge_vehicle" or (String(cmd.type) == "understrike_lift" and cmd.get("up", false) is bool and cmd.get("up", false)):
			var there: Array = U._floor(entrance, int(cmd.get("floor_id", -1))).get("vehicles", [])
			if there.any(func(v): return v.has(FLAG)) and U._return_load({"vehicles": there}, -1).is_empty():
				return HELD % _name(there.filter(func(v): return v.has(FLAG))[0])
	return ""


## The fit-out of a floor waits for the vehicles on it (FullFloor13._move_words): the first of them that is being refitted, or "".
static func fit_out_note(parked: Array) -> String:
	for v in parked:
		if v.has(FLAG):
			return "Waiting: the %s is being refitted on this floor." % _name(v)
	return ""


## Network13.on_entrance_destroyed, before its floors and vehicles go.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, _killer: int) -> void:
	_drop_bunker(w, int(entrance.id))


## Network13.tick, when a bunker has a new owner (checked every OWNER_SYNC_TICKS).
static func on_capture(w: SimWorld, entrance: Dictionary, _from: int, _to: int) -> void:
	_drop_bunker(w, int(entrance.id))


static func _drop_bunker(w: SimWorld, bunker: int) -> void:
	for job in _in_line(w):
		if int(job.bunker) == bunker:
			_lose(w, job)
	var guests: Dictionary = _st(w).get("guests", {})
	for uid in _sorted(guests):
		if int(guests[uid].bunker) == bunker:
			guests.erase(uid)
	_tidy(w)


## "" or why the vehicle at work on this floor is not worked on now.
static func why(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> String:
	var stop := _shop_stop(w, entrance, floor, unit)
	if stop == "" and SimWorld.Network13.Trips13.on_hold(unit):
		stop = ON_HOLD % _name(unit)
	if stop == "" and not _still(entrance, unit):
		stop = MOVING
	return stop


# ================================================================ reads for the screens (pure)
## A copy of the job of this vehicle, or {}. More: percent (0 to 100), seconds (of work left at this Workshop's rate), place (0 = next in line, -1 = at work),
## refund (what Cancel gives back now).
static func job_of(w: SimWorld, uid: int) -> Dictionary:
	var job: Dictionary = _jobs(w).get(uid, {})
	if job.is_empty():
		return {}
	var out := job.duplicate(true)
	var floor := U._floor(w.entities.get(int(job.bunker), {"understrike_floors": []}), int(job.floor))
	out.percent = (int(job.ticks) - int(job.left)) * 100 / int(job.ticks)
	out.seconds = _seconds(int(job.left), floor)
	out.refund = refund_of(job)
	out.place = -1
	if String(job.phase) == "wait":
		out.place = _in_line(w).filter(func(j): return String(j.phase) == "wait" and int(j.floor) == int(job.floor) and int(j.n) < int(job.n)).size()
	return out


static func _seconds(ticks: int, floor: Dictionary) -> int:
	var rate: int = SimWorld.FullFloor13.REPAIR_FULL if _is_full(floor) else 100
	return ceili(ticks * 100.0 / (rate * SimWorld.TICK_RATE))


## Time and price before the order: {error, cost, ticks, seconds, full, floor}. {} when side fid does not own the bunker.
static func offer(w: SimWorld, fid: int, bunker_id: int, uid: int, packs: Dictionary) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	if not SimWorld.Design13.plays(w, fid) or int(entrance.get("owner", -1)) != fid or String(entrance.get("def", "")) != U.ENTRANCE:
		return {}
	var unit := _vehicle(entrance, uid)
	var out := {"error": order_error(w, entrance, unit, packs), "cost": {}, "ticks": 0, "seconds": 0, "full": false, "floor": -1}
	if unit.is_empty() or SimWorld.Design13.table_error(String(unit.def), packs) != "":
		return out
	var shop := _shop_for(entrance, unit)
	out.cost = cost_of(unit, packs)
	out.ticks = ticks_of(unit, packs)
	out.seconds = _seconds(int(out.ticks), shop)
	out.full = _is_full(shop)
	out.floor = int(shop.get("id", -1))
	return out


## The jobs of one Workshop for its card, {} for a side that may not see them: {full, places, working (bays, or vehicles in a small one), jobs [job_of + vehicle
## (name), words]}. fid: the side that looks; left out = the owner's own screen.
static func page(w: SimWorld, bunker_id: int, floor_id: int, fid := -1) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	if not SimWorld.Design13.on(w) or entrance.is_empty() or (fid >= 0 and int(entrance.owner) != fid) or not SimWorld.Design13.plays(w, int(entrance.owner)):
		return {}
	var floor := U._floor(entrance, floor_id)
	if not _is_shop(floor):
		return {}
	var out := {"full": _is_full(floor), "places": SimWorld.FullFloor13.bays(floor) if _is_full(floor) else SMALL_PLACES, "working": 0, "jobs": []}
	for job in _in_line(w):
		if int(job.bunker) != bunker_id or int(job.floor) != floor_id:
			continue
		var unit := Floor11.find_unit(entrance, int(job.id))
		if unit.is_empty():
			continue
		if String(job.phase) == "work":
			out.working += _bays(unit) if out.full else 1
		var row := job_of(w, int(job.id))
		row.vehicle = _name(unit)
		row.words = SimWorld.Design13.pack_words(job.packs)
		out.jobs.append(row)
	return out


# ================================================================ checker
## Network13.count_check: broken rules in plain words.
static func audit(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	var marked := {}
	for id in _sorted(w.sys_state.get("network13", {}).get("bunkers", {})):
		for floor in w.entities.get(id, {}).get("understrike_floors", []):
			for unit in floor.get("vehicles", []):
				if unit.has(FLAG):
					marked[int(unit.id)] = floor
	for id in w.entities:
		if w.entities[id].has(FLAG):
			errors.append("Unit %d is marked as being refitted on the map." % int(id))
	var st := _st(w)
	if st.is_empty():
		if not marked.is_empty():
			errors.append("Units %s are marked as being refitted and there is no job." % str(marked.keys()))
		return errors
	var seen := {}
	var bays := {}
	for uid in _sorted(st.jobs):
		var job: Dictionary = st.jobs[uid]
		var work := String(job.phase) == "work"
		if int(job.id) != int(uid) or seen.has(int(job.n)) or int(job.n) >= int(st.next):
			errors.append("Refit job %d has a wrong number." % int(uid))
		seen[int(job.n)] = true
		if int(job.left) < 1 or int(job.left) > int(job.ticks) or (not work and int(job.left) != int(job.ticks)):
			errors.append("Refit job %d has %d of %d ticks left." % [int(uid), int(job.left), int(job.ticks)])
		if (job.paid != job.cost) if work else not (job.paid as Dictionary).is_empty():
			errors.append("Refit job %d (%s) has paid %s of %s." % [int(uid), job.phase, job.paid, job.cost])
		if work != marked.has(int(uid)):
			errors.append("Refit job %d (%s) and its vehicle's mark disagree." % [int(uid), job.phase])
		elif work:
			var floor: Dictionary = marked[int(uid)]
			if int(floor.id) != int(job.floor):
				errors.append("Unit %d is refitted on floor %d and stands on %d." % [int(uid), int(job.floor), int(floor.id)])
			var unit: Dictionary = floor.vehicles.filter(func(v): return int(v.id) == int(uid))[0]
			bays[int(floor.id)] = int(bays.get(int(floor.id), 0)) + (_bays(unit) if _is_full(floor) else 1)
			if int(bays[int(floor.id)]) > (SimWorld.FullFloor13.bays(floor) if _is_full(floor) else SMALL_PLACES):
				errors.append("Floor %d refits more than it has places." % int(floor.id))
		marked.erase(int(uid))
	if not marked.is_empty():
		errors.append("Units %s are marked as being refitted and have no job." % str(marked.keys()))
	return errors
