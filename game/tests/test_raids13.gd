extends "res://tests/test_base.gd"
## G13 slice 2 WP10: raids on links (DEF-01 x1-x6; s2-contracts D12, D13; CONTRACTS C6, C7). A side finds a link only by a
## signature under today's visibility rule (a bore face, a trip passing under, a raided portal floor); three raiders on a seen
## link sabotage it (blocked; a lined link is damaged, never below 1 hp; an unlined one kept under attack collapses); a held
## carrier is looted by Human B and destroyed by the Machine; a capture never hands over the network. G13 off: nothing.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Content13 = preload("res://sim/systems/content13.gd")

const CARRIER := "a_g13_carrier"
const FUEL := 5000


## Side 1 is a live AI side of `faction` whose thinking is parked, so its units stand where the test puts them (the raider
## filter needs `w.ai_state`, as G12's _detect_raids does).
func _world(faction: String, g13 := true) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = faction
	c.sides[1].ai = true
	if g13:
		c.network13 = true
	var w := SimWorld.new_match(c)
	w.ai_state[1].next_think_tick = 1 << 40
	w.factions[0].stock["fuel"] = FUEL
	return w


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


## B3 holds a power room, or a Storage for the carrier tests (a send needs room for the goods at the far end, D7).
func _bunker(w: SimWorld, room := "power") -> Dictionary:
	var e := _entrance(w, 0)
	if e.is_empty():
		return e
	Understrike.setup_practice(w, e)
	e.understrike_floors[2].room = {"id": w._new_id(), "type": room, "remaining_ticks": 0}
	e.understrike_floors[0].vehicles = []
	return e


## The link's route runs west to east through the middle of the map, far from both bases (C3 record, hp 800).
func _length(w: SimWorld) -> int:
	return mini(60, int(w.map.w) - 8)


func _cell(w: SimWorld, i: int) -> Vector2i:
	return Vector2i(int(w.map.w) / 2 - _length(w) / 2 + i, int(w.map.h) / 2)


func _link(w: SimWorld, pa: int, pb: int) -> int:
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in _length(w) + 1:
		cells.append(_cell(w, i))
	net.links[lid] = {"id": lid, "owner": 0, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": _length(w),
		"state": "open", "hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


## A and B (side 0), portals on both B1, one open link. {a, b, pa, pb, lid}
func _pair(w: SimWorld, room := "power") -> Dictionary:
	var a := _bunker(w, room)
	var b := _bunker(w, room)
	if a.is_empty() or b.is_empty():
		return {}
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	return {"a": a, "b": b, "pa": pa, "pb": pb, "lid": _link(w, pa, pb)}


## `n` raiders of side 1 standing 1-2 tiles north and south of route cell i (all nearest to that cell).
func _raiders(w: SimWorld, i: int, n := 3) -> Array:
	var def: String = w.units_of(1)[0].def
	var ids: Array = []
	var at := Vector2(_cell(w, i)) + Vector2(0.5, 0.5)
	for k in n:
		ids.append(w.spawn_unit(def, 1, at + Vector2(0.0, [1.0, -1.0, 2.0, -2.0, 1.5][k % 5])))
	return ids


func _send(e: Dictionary, unit: Dictionary, to: Dictionary) -> Dictionary:
	return {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(unit.id), "to_bunker": int(to.id)}


func _step(w: SimWorld, events: Array, errors: Array) -> void:
	w.step()
	events.append_array(w.events)
	for e in Network13.count_check(w):
		errors.append("tick %d: %s" % [w.tick, e])


func _events(events: Array, type: String) -> Array:
	return events.filter(func(ev): return String(ev.type) == type)


func _run(w: SimWorld, n: int, events: Array, errors: Array) -> void:
	for i in n:
		_step(w, events, errors)


## Run until the trip is in the link at or past `permille` of its length.
func _run_to(w: SimWorld, tid: int, permille: int, events: Array, errors: Array) -> Dictionary:
	for i in 1500:
		var trip: Dictionary = w.sys_state.network13.trips.get(tid, {})
		if not trip.is_empty() and String(trip.phase) == "in_link":
			var span := _length(w) * 1000
			var done := int(trip.pos) if int(trip.dir) > 0 else span - int(trip.pos)
			if done * 1000 >= span * permille:
				return trip
		_step(w, events, errors)
	return {}


func _only_trip(w: SimWorld) -> Dictionary:
	var trips: Dictionary = w.sys_state.network13.trips
	return trips[trips.keys()[0]] if trips.size() == 1 else {}


# ---------------------------------------------------------------- x1: only with G13 on
func test_g13_off_nothing() -> void:
	var w := _world("human_b", false)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var def: String = w.units_of(1)[0].def
	for k in 3:
		w.spawn_unit(def, 1, Vector2(hq.pos) + Vector2(8.0, float(k)))
	var events: Array = []
	for i in 600:
		w.step()
		events.append_array(w.events)
	check(not w.sys_state.has("network13"), "G13 off: no network13 state after 600 ticks")
	check(events.filter(func(ev): return String(ev.type).begins_with("Network13")).is_empty(), "G13 off: no Network13 event")


# ---------------------------------------------------------------- x3, x4: never an unseen link
func test_unseen_link_is_never_targeted() -> void:
	var w := _world("human_b")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	_raiders(w, 20, 5)
	var events: Array = []
	var errors: Array = []
	_run(w, 2000, events, errors)
	var link: Dictionary = w.sys_state.network13.links[s.lid]
	check(not Raids13.seen(w, 1, s.lid), "no signature: the link stays unseen")
	check_eq(String(link.state), "open", "an unseen link is never sabotaged")
	check_eq(int(link.hp), 800, "an unseen link takes no damage")
	check(_events(events, "Network13LinkRaided").is_empty() and _events(events, "Network13LinkSeen").is_empty(), "no raid, no seen event")
	check(w.sys_state.network13.get("link_raids", {}).is_empty(), "no raid record")
	check_eq(errors, [], "counted once every tick")


# ---------------------------------------------------------------- x3: each signature alone
func test_seen_by_a_bore_face() -> void:
	var w := _world("human_b")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var link: Dictionary = w.sys_state.network13.links[s.lid]
	link.state = "boring"
	link.bore = {"from": int(link.a), "borer": -1, "done": 10, "ticks": 1000000, "pause": ""}
	var far := _raiders(w, 30)   # 20 tiles from the face: hears nothing
	var events: Array = []
	var errors: Array = []
	_run(w, 60, events, errors)
	check(not Raids13.seen(w, 1, s.lid), "raiders 20 tiles from the face do not find the link")
	for id in far:
		w.entities[id].pos = Vector2(_cell(w, 10)) + Vector2(0.5, 3.5)   # 3 tiles from the face
	_run(w, 60, events, errors)
	check(Raids13.seen(w, 1, s.lid), "raiders within 6 tiles of a visible bore face find the link")
	check_eq(_events(events, "Network13LinkSeen").size(), 1, "one LinkSeen event")
	check(not Raids13.seen(w, 0, s.lid), "only the side that heard it has seen it")


func test_seen_by_a_trip_passing_under() -> void:
	var w := _world("human_b")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var ifv := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "ifv")
	_raiders(w, 40, 2)   # two: too few to raid, enough to hear
	var events: Array = []
	var errors: Array = []
	_run(w, 100, events, errors)
	check(not Raids13.seen(w, 1, s.lid), "nothing in the link yet: unseen")
	var r := w.submit(_send(s.a, ifv, s.b))
	check(r.ok, "send accepted: %s" % r.get("reason", ""))
	_step(w, events, errors)
	var trip := _only_trip(w)
	if not check(not trip.is_empty(), "a trip"):
		return
	_run_to(w, int(trip.id), 300, events, errors)
	check(not Raids13.seen(w, 1, s.lid), "the trip is still far from the listeners")
	_run_to(w, int(trip.id), 800, events, errors)
	check(Raids13.seen(w, 1, s.lid), "a vehicle passing under the listeners reveals the link")
	check(_events(events, "Network13LinkRaided").is_empty(), "two raiders never raid")
	check_eq(errors, [], "counted once every tick")


func test_seen_by_a_raided_portal_floor() -> void:
	var w := _world("machine")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var events: Array = []
	var errors: Array = []
	_run(w, 60, events, errors)
	check(not Raids13.seen(w, 1, s.lid), "unseen before the raid")
	var floor: Dictionary = s.b.understrike_floors[0]
	floor.raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
	_run(w, 40, events, errors)
	check(Raids13.seen(w, 1, s.lid), "raiding the portal floor reveals its link")
	check(w.sys_state.network13.get("link_raids", {}).is_empty(), "seen is not a raid: no raider stands on the link")


# ---------------------------------------------------------------- x2: the same raiders as G12
func test_raider_filter_equals_detect_raids() -> void:
	var w := _world("human_b")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var air := ""
	for id in Content.ids("units"):
		if String(Content.unit(String(id)).get("move_class", "")) == "air":
			air = String(id)
			break
	var ground: String = w.units_of(1)[0].def
	var spots: Array = []
	for k in 5:
		spots.append(Vector2(_cell(w, 5 + 12 * k)) + Vector2(0.5, 0.5))
	var ids := [w.spawn_unit(ground, 1, spots[0]), w.spawn_unit(air, 1, spots[1]), w.spawn_unit(ground, 1, spots[2]),
		w.spawn_unit("rifleman", 0, spots[3]), w.spawn_unit(ground, 1, spots[4])]
	w.entities[ids[2]].garrisoned_in = int(s.a.id)
	w.factions[1].faction_def = "human_b"
	w.run_ticks(40)   # the fog of side 1 is drawn round its new units
	var raiders := 0
	for id in ids:
		var unit: Dictionary = w.entities[id]
		var site := {"floor": {"id": -1, "raid_after": 0}, "pos": Vector2(unit.pos), "attackers": {}}
		Understrike._detect_raids(w, s.a, [site])
		var g12 := not (site.attackers as Dictionary).is_empty()
		check_eq(Raids13.is_raider(w, unit, 0), g12, "unit %d (%s, side %d): same verdict as _detect_raids" % [id, unit.def, int(unit.owner)])
		raiders += 1 if g12 else 0
	check_eq(raiders, 2, "two of five are raiders (air, garrisoned and own side left out)")
	# the whole world: every unit of the world gets the filter's verdict without error, and none of side 0 is a raider
	for unit in SimWorld.SimIndex.of(w, "unit"):
		if int(unit.owner) == 0:
			check(not Raids13.is_raider(w, unit, 0), "own side never raids")


# ---------------------------------------------------------------- x2: sabotage, damage, collapse
func test_sabotage_blocks_and_holds_trips() -> void:
	var logs: Array = []
	for run in 2:
		var w := _world("human_b")
		var s := _pair(w)
		if not check(not s.is_empty(), "two bunkers with portals"):
			return
		var ifv := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "ifv")
		var events: Array = []
		var errors: Array = []
		check(w.submit(_send(s.a, ifv, s.b)).ok, "send accepted")
		_step(w, events, errors)
		var trip := _only_trip(w)
		_run_to(w, int(trip.id), 50, events, errors)
		w.sys_state.network13.seen = {1: {int(s.lid): w.tick}}
		var x := _length(w) - 4
		_raiders(w, x)
		var link: Dictionary = w.sys_state.network13.links[s.lid]
		for i in 300:
			_step(w, events, errors)
			if String(link.state) != "open":
				break
		check_eq(String(link.state), "blocked", "three raiders for 200 ticks sabotage the link")
		check_eq(String(link.get("cut", {}).get("cause", "")), "sabotage", "cause sabotage")
		check_eq(int(link.get("cut", {}).get("at", -1)), x, "cut at the raid cell")
		var raided := _events(events, "Network13LinkRaided")
		check_eq(raided.size(), 1, "one LinkRaided event")
		check(not raided.is_empty() and (raided[0].owners as Array) == [0] and int(raided[0].attacker) == 1, "LinkRaided names owners and attacker")
		check_eq(String(trip.phase), "held", "the trip ahead of the cut is held, never crushed")
		check(String(trip.get("reason", "")).contains("sabotage"), "reason names sabotage: %s" % trip.get("reason", ""))
		check(w.entities.has(int(ifv.id)) or not (trip.unit as Dictionary).is_empty(), "the vehicle lives")
		check_eq(errors, [], "counted once every tick")
		logs.append(var_to_str([w.sys_state.network13.get("seen"), w.sys_state.network13.get("link_raids"), link.get("cut"),
			events.map(func(ev): return String(ev.type))]))
	check_eq(logs[0], logs[1], "two runs give the same raid record and events")


func test_lined_link_is_damaged_never_below_one() -> void:
	var w := _world("human_b")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var link: Dictionary = w.sys_state.network13.links[s.lid]
	link.lined = true
	w.sys_state.network13.seen = {1: {int(s.lid): 0}}
	_raiders(w, 30)
	var events: Array = []
	var errors: Array = []
	var low := 800
	for i in 2000:
		_step(w, events, errors)
		low = mini(low, int(link.hp))
	check_eq(String(link.state), "open", "a lined link never collapses")
	check(not link.has("cut"), "and is never cut")
	check_eq(low, 1, "kept under attack its hp falls to 1 and no lower")
	check_eq(_events(events, "Network13LinkCut").size(), 0, "no cut event")
	check_eq(errors, [], "counted once every tick")


func test_unlined_link_kept_under_attack_collapses() -> void:
	var w := _world("machine")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var link: Dictionary = w.sys_state.network13.links[s.lid]
	w.sys_state.network13.seen = {1: {int(s.lid): 0}}
	_raiders(w, 30)
	var events: Array = []
	var errors: Array = []
	_run(w, 2000, events, errors)
	check_eq(String(link.state), "collapsed", "blocked, then collapsed at 0 hp")
	check_eq(int(link.hp), 0, "hp 0")
	check_eq(int(link.cut.at), 30, "the collapse stays where the cut was")
	check_eq(_events(events, "Network13LinkRaided").size(), 1, "one raid alert for the whole raid")
	check_eq(errors, [], "counted once every tick")


# ---------------------------------------------------------------- x5: Human B loots, the Machine destroys
## A loaded carrier sent A -> B, stopped in the link by a sabotage cut right in front of it with three raiders there.
func _held_carrier(w: SimWorld, events: Array, errors: Array) -> Dictionary:
	var s := _pair(w, "storage")
	if s.is_empty():
		return {}
	var a: Dictionary = s.a
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], CARRIER)
	var ifv := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "ifv")
	if carrier.is_empty() or ifv.is_empty():
		return {}
	(a.understrike_floors[0].vehicles as Array).erase(ifv)
	carrier.cargo = {"goods": {"fuel": 200}, "vehicle": ifv}
	if not check(w.submit(_send(a, carrier, s.b)).ok, "carrier send accepted"):
		return {}
	_step(w, events, errors)
	var trip := _only_trip(w)
	if not check(not trip.is_empty(), "carrier trip started: %s" % [_events(events, "CommandRejected")]):
		return {}
	trip = _run_to(w, int(trip.id), 400, events, errors)
	if trip.is_empty():
		return {}
	var x := int(trip.pos) / 1000 + 1
	w.sys_state.network13.seen = {1: {int(s.lid): w.tick}}
	_raiders(w, x)
	check_eq(Links13.cut(w, int(s.lid), "sabotage", x), "", "the cut")
	w.sys_state.network13.link_raids = {int(s.lid): {"owner": 1, "cell": x, "since": w.tick, "strength": 3}}
	s.carrier = carrier
	s.ifv = ifv
	s.trip = trip
	s.x = x
	return s


func test_human_b_loots_a_held_carrier() -> void:
	var w := _world("human_b")
	var events: Array = []
	var errors: Array = []
	var s := _held_carrier(w, events, errors)
	if not check(not s.is_empty(), "a held carrier"):
		return
	check_eq(String(s.trip.phase), "held", "held at the cut")
	var fuel0 := int(w.factions[0].stock.get("fuel", 0))
	var fuel1 := int(w.factions[1].stock.get("fuel", 0))
	_run(w, Raids13.LOOT_TICKS + 40, events, errors)
	var looted := _events(events, "Network13CargoLooted")
	check_eq(looted.size(), 1, "one CargoLooted event")
	check(not looted.is_empty() and (looted[0].owners as Array) == [0] and int(looted[0].looter) == 1 and looted[0].goods == {"fuel": 200},
		"CargoLooted names owners, looter and goods")
	check_eq(int(w.factions[0].stock.get("fuel", 0)), fuel0 - 200, "the goods leave the owner's ledger")
	check_eq(int(w.factions[1].stock.get("fuel", 0)), fuel1 + 200, "and reach the looter's")
	check(Trips13.goods_of(s.carrier).is_empty(), "the cargo is empty")
	check(not Trips13.passenger_of(s.carrier).is_empty(), "Human B leaves the carrier and its passenger")
	check(_events(events, "Network13UnitsLost").is_empty(), "the carrier lives")
	_run(w, 400, events, errors)
	check_eq(_events(events, "Network13CargoLooted").size(), 1, "looted once")
	check_eq(errors, [], "counted once every tick")


func test_machine_destroys_a_held_carrier() -> void:
	var w := _world("machine")
	var events: Array = []
	var errors: Array = []
	var s := _held_carrier(w, events, errors)
	if not check(not s.is_empty(), "a held carrier"):
		return
	var fuel0 := int(w.factions[0].stock.get("fuel", 0))
	var fuel1 := int(w.factions[1].stock.get("fuel", 0))
	_run(w, Raids13.LOOT_TICKS + 40, events, errors)
	var lost := _events(events, "Network13UnitsLost")
	check_eq(lost.size(), 1, "one UnitsLost")
	check(not lost.is_empty() and int(lost[0].count) == 2, "the count includes the passenger")
	check(not lost.is_empty() and lost[0].get("goods_lost", {}) == {"fuel": 200}, "the alert names the goods")
	check_eq(int(w.factions[0].stock.get("fuel", 0)), fuel0 - 200, "the goods leave the ledger once")
	check_eq(int(w.factions[1].stock.get("fuel", 0)), fuel1, "the Machine never loots")
	check(not w.entities.has(int(s.carrier.id)) and not w.entities.has(int(s.ifv.id)), "carrier and passenger destroyed")
	check(_events(events, "Network13CargoLooted").is_empty(), "nothing looted")
	check(w.sys_state.network13.trips.is_empty(), "the trip is over")
	_run(w, 400, events, errors)
	check_eq(_events(events, "Network13UnitsLost").size(), 1, "lost once")
	check_eq(int(w.factions[0].stock.get("fuel", 0)), fuel0 - 200, "and the goods only once")
	check_eq(errors, [], "counted once every tick")


# ---------------------------------------------------------------- x6: a capture never hands over the network
func test_captured_portal_floor_makes_the_link_unusable() -> void:
	var w := _world("human_b")
	var s := _pair(w)
	if not check(not s.is_empty(), "two bunkers with portals"):
		return
	var floor: Dictionary = s.b.understrike_floors[0]
	floor.occupied_by = 1
	floor.occupation_strength = 3
	var events: Array = []
	var errors: Array = []
	_run(w, 40, events, errors)
	var net: Dictionary = w.sys_state.network13
	var link: Dictionary = net.links[s.lid]
	check(Raids13.seen(w, 1, s.lid), "the captor has seen the link of the floor it holds")
	check(not Links13.usable(w, link), "a held portal floor makes the link unusable")
	check_eq(int(link.owner), 0, "the link stays Human A's")
	check_eq(int(net.bunkers[int(s.b.id)].owner), 0, "the bunker record is not transferred")
	check(not Network13.plays(w, 1), "the raider side does not get the network")
	var ifv := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "ifv")
	check(Trips13.validate(w, _send(s.a, ifv, s.b), s.a) != "", "a send over the held link is refused")
	s.b.owner = 1   # the whole bunker taken
	_run(w, 40, events, errors)
	check(not Links13.usable(w, link), "a captured end: still unusable")
	check_eq(int(link.owner), 0, "and the link is still Human A's")
	check(not Network13.plays(w, 1), "a capture never transfers the network")
	check_eq(errors, [], "counted once every tick")


# ---------------------------------------------------------------- the AI never runs the network
func test_ai_never_issues_a_network13_command() -> void:
	var hits: Array = []
	var dirs := ["res://sim/ai"]
	while not dirs.is_empty():
		var dir := String(dirs.pop_back())
		var da := DirAccess.open(dir)
		if da == null:
			continue
		for sub in da.get_directories():
			dirs.append(dir + "/" + sub)
		for f in da.get_files():
			if f.ends_with(".gd") and FileAccess.get_file_as_string(dir + "/" + f).contains("network13_"):
				hits.append(dir + "/" + f)
	check(DirAccess.dir_exists_absolute("res://sim/ai"), "the AI folder exists")
	check_eq(hits, [], "no AI file names a network13_ order")
	var own := FileAccess.get_file_as_string("res://sim/systems/raids13.gd")
	check(not own.contains("submit(") and not own.contains("\"type\": \"network13_"), "Raids13 issues no order at all")
