extends RefCounted
## G13 slice 9 NET-05, distant bunkers on cheaper simulation (job N1). sys_state.far13 exists only when cfg.far13 is set:
##   bunkers {id: {far, since (tick of the last thing that happened there), below (units on its floors then)}}, books {id: population steps it took while far}.
## A bunker is far when for FAR_AFTER ticks nothing happened there: no enemy that its side sees within NEAR tiles of the entrance, no raider on a floor, no order that names it, nobody and
## nothing that came or went. That is read from the match alone, never from the camera, the open floor or the player: two players, a replay and a saved match agree on it.
## Far means: its residents are carried on as sums. What the population step works out from the floors and the posts (which modules run, with how many hands; which work there is) is kept
## and used again for as long as floors, posts and power are the same, and is not worked out anew from every room and every post. Each step still comes on its own tick, because the food,
## the water and the credits it takes are shared with bunkers that are near: people, goods, equipment, strength and every resident's name are the same on EVERY tick as with far13 off.
## The kept lists live in w.cache and never in a save: a loaded match works them out once more. The hall of a terminal in which nothing moves is left alone by Yard13._still, in every match.
## OFF everywhere (default, practice match, benches), because it does not pay: "the same on every tick" leaves only the two lists above to save. Measured at ten far bunkers and 2000 units
## (bench13_s9.gd, scene far10, busy laptop, 2026-12-29): it saves 0.005 to 0.007 ms a tick and costs 0.074; a version that looks for enemies only at the population step costs 0.009,
## which is still no gain. What makes many bunkers cheaper is the speed work in the other systems (slice 9 NET-06), which runs in every match. The rule stays, with its tests, for the day when a
## far bunker may be allowed to differ from a near one.
## near again: a raid, an order or an arrival counts on the tick it happens (note, tick), everything else at the next look (LOOK ticks) or before the next population step.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")

const KEY := "far13"
const FAR_AFTER := 600        # ticks (contract section 9)
const LOOK := 20              # ticks between two looks for enemies, as the raiders' own look
const NEAR := 12.0            # tiles round the entrance (PROVISIONAL: twice the reach of a raid)
const NAMES := ["building_id", "bunker_id", "bunker", "from", "to", "to_bunker", "source", "at"]      # fields of orders and events that name a bunker

const REPORTS := ["supply13", "Power13", "Grid13"]      # events that only tell how a bunker is doing (no bunks, no light, a grid line up): nothing came, went or was ordered


static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("far13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {"ver": 1, "bunkers": {}, "books": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func is_far(w: SimWorld, id: int) -> bool:
	return bool(w.sys_state.get(KEY, {}).get("bunkers", {}).get(id, {}).get("far", false))


## Something happened at this bunker.
static func _wake(w: SimWorld, id: Variant) -> void:
	var rec: Dictionary = w.sys_state[KEY].bunkers.get(int(id), {}) if typeof(id) in [TYPE_INT, TYPE_FLOAT] else {}
	if not rec.is_empty():
		rec.far = false
		rec.since = w.tick


## Every bunker that an order or an event names: itself, by a link, a train, a trip, a portal, a hangar's aircraft.
static func _wake_named(w: SimWorld, row: Dictionary) -> void:
	for field in NAMES:
		if row.has(field):
			_wake(w, row[field])
	var net: Dictionary = w.sys_state.network13
	for field in ["link_id", "portal_id", "to_portal_id", "train_id", "trip_id"]:
		if not typeof(row.get(field)) in [TYPE_INT, TYPE_FLOAT]:
			continue
		var id := int(row[field])
		match field:
			"link_id":
				for end in ["a", "b"]:
					_wake(w, net.portals.get(int(net.links.get(id, {}).get(end, -1)), {}).get("bunker", -1))
			"train_id":
				var train: Dictionary = w.sys_state.get("rail13", {}).get("trains", {}).get(id, {})
				_wake(w, train.get("at", -1))
				_wake(w, train.get("home", -1))
			"trip_id":
				_wake(w, net.trips.get(id, {}).get("from", -1))
				_wake(w, net.trips.get(id, {}).get("to", -1))
			_:
				_wake(w, net.portals.get(id, {}).get("bunker", -1))
	if typeof(row.get("craft_ids")) == TYPE_ARRAY:
		for id in row.craft_ids:
			if typeof(id) in [TYPE_INT, TYPE_FLOAT]:
				_wake(w, w.sys_state.get("air_wing13", {}).get("crafts", {}).get(int(id), {}).get("bunker", -1))


## SimWorld.step, after an order was carried out: a bunker it names is near again.
static func note(w: SimWorld, cmd: Dictionary) -> void:
	_wake_named(w, cmd)


## Network13.tick, last: what this tick's raids, trips and trains said, and every LOOK ticks who stands there.
static func tick(w: SimWorld) -> void:
	for e in w.events:
		if not REPORTS.any(func(r): return String(e.type).begins_with(r)):
			_wake_named(w, e)
	if w.tick % LOOK == 0:
		_look(w)


static func _look(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var bunkers: Dictionary = w.sys_state.network13.bunkers
	for id in st.bunkers.keys():
		if not bunkers.has(id) or not w.entities.has(id):
			st.bunkers.erase(id)
			st.books.erase(id)
	var ids: Array = bunkers.keys()
	ids.sort()
	var foes := {}   # side: [[position, reach]] of the enemies it sees; made when the first bunker asks
	for id in ids:
		if not w.entities.has(id):
			continue
		var entrance: Dictionary = w.entities[id]
		var below := _below(entrance)
		if not st.bunkers.has(id):
			st.bunkers[id] = {"far": false, "since": w.tick, "below": below}
		var rec: Dictionary = st.bunkers[id]
		if below != int(rec.below) or _raided(entrance) or _enemy_near(w, entrance, foes):
			rec.below = below
			_wake(w, id)
		rec.far = w.tick - int(rec.since) >= FAR_AFTER


## Units on its floors: one more or less is an arrival or a departure.
static func _below(entrance: Dictionary) -> int:
	var n := (entrance.get("understrike_infantry", []) as Array).size()
	for floor in entrance.get("understrike_floors", []):
		n += (floor.get("vehicles", []) as Array).size()
	return n


static func _raided(entrance: Dictionary) -> bool:
	for floor in entrance.get("understrike_floors", []):
		if floor.has("raid") or floor.has("occupied_by") or not (floor.get("raiders", []) as Array).is_empty():
			return true
	return false


static func _enemy_near(w: SimWorld, entrance: Dictionary, foes: Dictionary) -> bool:
	var fid := int(entrance.owner)
	if not foes.has(fid):
		var all := PackedVector2Array()
		var by_owner: Dictionary = SimWorld.SimIndex.units_by_owner(w)
		for other in by_owner:
			if w.is_enemy(fid, int(other)):
				for unit in by_owner[other]:
					if w.entities.has(int(unit.id)):      # the list keeps the dead for some ticks, and a loaded match makes it without them
						all.append(Vector2(unit.pos))
		foes[fid] = all
	var at := Vector2(entrance.pos)
	for p in foes[fid]:
		if p.distance_squared_to(at) <= NEAR * NEAR and w.is_visible(fid, p):
			return true
	return false


# ---------------------------------------------------------------- the population step of a far bunker
## People13.tick on the tick of a population step, before the first bunker steps.
static func before_people(w: SimWorld, ids: Array) -> void:
	_look(w)
	var books: Dictionary = w.sys_state[KEY].books
	for id in ids:
		if is_far(w, int(id)):
			books[id] = int(books.get(id, 0)) + 1


## What is kept of this bunker under `what`: [the look it had then, the list], or [] when it is near or looks different now.
static func _kept(w: SimWorld, id: int, what: String, look: Array) -> Variant:
	var row: Array = w.cache.get("far13", {}).get(id, {}).get(what, [])
	return row[1] if not row.is_empty() and row[0] == look else null


static func _keep(w: SimWorld, id: int, what: String, look: Array, list: Variant) -> void:
	if not w.cache.has("far13"):
		w.cache["far13"] = {}
	if not w.cache.far13.has(id):
		w.cache.far13[id] = {}
	w.cache.far13[id][what] = [look, list]


## Life13.modules for Life13.step, which only reads it.
static func modules(w: SimWorld, entrance: Dictionary, people: Dictionary) -> Array:
	var id := int(entrance.id)
	if not is_far(w, id):
		return SimWorld.Life13.modules(w, entrance, people)
	var posts := {}   # hands in each kind of work: all that the list takes from the people
	for k in people.cohorts:
		posts[k] = people.cohorts[k].size()
	var grid: Dictionary = w.sys_state.get("power13", {}).get(id, {})
	var look := [entrance.understrike_floors.hash(), posts.hash(), grid.is_empty() or bool(grid.on), SimWorld.Life13.record(w, id).get("held", {}).hash()]
	var list: Variant = _kept(w, id, "modules", look)
	if list == null:
		list = SimWorld.Life13.modules(w, entrance, people)
		_keep(w, id, "modules", look, list)
	return list


## People13.jobs_for; a fresh dictionary each time, it goes into the residents' record.
static func jobs(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var id := int(entrance.id)
	if not is_far(w, id):
		return SimWorld.People13.jobs_for(entrance)
	var look := [entrance.understrike_floors.hash()]
	var list: Variant = _kept(w, id, "jobs", look)
	if list == null:
		list = SimWorld.People13.jobs_for(entrance)
		_keep(w, id, "jobs", look, list)
	return list.duplicate()


static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	for id in w.sys_state[KEY].bunkers:
		var rec: Dictionary = w.sys_state[KEY].bunkers[id]
		if int(rec.since) > w.tick or bool(rec.far) and w.tick - int(rec.since) < FAR_AFTER:
			errors.append("Bunker %d is far, but something happened there at tick %d." % [int(id), int(rec.since)])
	return errors
