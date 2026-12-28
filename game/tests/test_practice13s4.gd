extends "res://tests/test_base.gd"
## G13 PLAY-04: the slice 4 practice match (practice13_s4, sim/systems/practice13_s4.gd) as PLAY_G13_S4.bat starts it: three bunkers on rail, a full Security +
## command floor in Bunker 2, a Machine party that has to find the line by itself; the owner's steps (docs/g13/SLICE4_PLAY.md) driven by real commands.

const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Attacks13 = preload("res://sim/systems/attacks13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Practice13 = preload("res://sim/systems/practice13.gd")
const SaveSystem = preload("res://sim/save_system.gd")

var seen_events: Array = []


func _world(s4 := true) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	for key in ["network13", "practice13", "rail13"]:
		c[key] = true
	if s4:
		c.practice13_s4 = true
	seen_events = []
	return SimWorld.new_match(c)


func _bunkers(w: SimWorld) -> Array:
	var p: Dictionary = w.sys_state.network13.practice.s4
	return [w.entities[int(p.a)], w.entities[int(p.b)], w.entities.get(int(p.c), {})]


func _link(w: SimWorld, a: Dictionary, b: Dictionary) -> Dictionary:
	for link in w.sys_state.network13.links.values():
		var ends := Rail13._ends(w, link)
		if ends.has(int(a.id)) and ends.has(int(b.id)):
			return link
	return {}


func _step(w: SimWorld) -> void:
	w.step()
	seen_events.append_array(w.events.filter(func(ev): return String(ev.type).contains("13") or String(ev.type).begins_with("Understrike")))


func _do(w: SimWorld, cmd: Dictionary, why: String) -> bool:
	cmd.issuer = 0
	if not check_eq(w.preview_command(cmd), "", "%s is allowed" % why) or not check(bool(w.submit(cmd).ok), "%s is queued" % why):
		return false
	_step(w)
	return check_eq(rejected_reason(w.events), "", "%s is applied" % why)


func _until(w: SimWorld, done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			return true
		_step(w)
		var bad: Array = Network13.count_check(w)
		bad.append_array(Stock13.check(w))
		if not bad.is_empty():
			return check(false, "the books broke at tick %d waiting for %s: %s" % [w.tick, why, str(bad)])
	return check(done.call(), "timed out after %d ticks waiting for %s" % [limit, why])


func _happened(type: String) -> bool:
	return seen_events.any(func(ev): return String(ev.type) == type)


func test_the_setup() -> void:
	var w := _world()
	var bs := _bunkers(w)
	if not check(not bs[2].is_empty() and w.sys_state.network13.bunkers.size() == 3, "three bunkers"):
		return
	var rail: Dictionary = w.sys_state.rail13
	for e in bs:
		check(rail.stations.has(int(e.id)), "%s has its station" % Network13.bunker_name(w, int(e.id)))
		check(e.understrike_floors.any(func(f): return String(f.get("room", {}).get("type", "")) == "storage"), "and a Storage")
	check(rail.hubs.has(int(bs[0].id)), "the hub is in Bunker 1")
	for e in [bs[1], bs[2]]:
		var link := _link(w, bs[0], e)
		if check(not link.is_empty(), "a line from Bunker 1 to %s" % Network13.bunker_name(w, int(e.id))):
			check(Network13.Links13.usable(w, link) and not bool(link.lined) and Rail13.whole(rail.tracks[int(link.id)]), "open, unlined, whole track")
	check_eq(rail.trains.values().map(func(t): return [int(t.at), t.cars.map(func(c): return c.type)]), [[int(bs[0].id), ["engine", "freight", "vehicle"]]], "one train, at Bunker 1")
	check(w.sys_state.command13.has(int(bs[1].id)) and Network13.Command13.strong(bs[1]), "the command post is in Bunker 2")
	check_eq(Understrike.bunked_infantry(bs[1]).size(), 8, "two squads there")
	check_eq((bs[1].understrike_floors[1].vehicles as Array).size(), 2, "and two fighting vehicles")
	check_eq(Stock13.stock_of(w, bs[0], "ore"), 400, "400 ore in Bunker 1")
	check_eq(Network13.count_check(w) + Stock13.check(w), [], "the books hold")
	for order in ["auto", "lock"]:
		check_eq(w.preview_command({"type": "command13_set", "issuer": 0, "bunker_id": int(bs[1].id), "order": order, "on": true}), "", "the standing order %s can be given" % order)
	check_eq(SimWorld.validate_config(SimWorld.default_config().merged({"practice13_s4": true}, true)), "practice13_s4 needs practice13 and rail13.", "the rule needs its two")


const Understrike = preload("res://sim/systems/understrike11.gd")


## The owner's list from end to end.
func test_the_owner_steps_play_through() -> void:
	var w := _world()
	var bs := _bunkers(w)
	if not check(not bs[2].is_empty(), "three bunkers"):
		return
	var quiet := _link(w, bs[0], bs[2])
	var loud := _link(w, bs[0], bs[1])
	var train: Dictionary = w.sys_state.rail13.trains.values()[0]
	# 1. freight by rail to Bunker 3
	if not _do(w, {"type": "network13_ship", "building_id": int(bs[0].id), "key": "ore", "pallets": 6, "to_bunker": int(bs[2].id)}, "150 ore to Bunker 3"):
		return
	_until(w, func(): return int(train.lk) == int(quiet.id), 1500, "the train in the line to Bunker 3")
	check_eq(Trains13.goods_of(train), {"ore": 150}, "the ore goes by train")
	_until(w, func(): return _at(w, bs[2], "ore") == 150, 3000, "the ore in Bunker 3")
	check(not (w.sys_state.network13.practice.s4.ids as Array).is_empty(), "the party is on its way")
	check(not Raids13.seen(w, 1, int(quiet.id)), "nobody heard that train")
	# 2. the reaction force and its standing orders
	var force: Array = Understrike.bunked_infantry(bs[1]).map(func(u): return int(u.id)) + bs[1].understrike_floors[1].vehicles.map(func(u): return int(u.id))
	_do(w, {"type": "command13_force", "bunker_id": int(bs[1].id), "bunker_unit_ids": force, "on": true}, "the reaction force")
	_do(w, {"type": "command13_set", "bunker_id": int(bs[1].id), "order": "send", "on": true}, "send it to raided floors")
	_do(w, {"type": "command13_set", "bunker_id": int(bs[1].id), "order": "auto", "on": true}, "auto-defend")
	# 3. freight to Bunker 2 until the Machine finds and cuts the line
	_until(w, func(): return String(train.state) == "idle" and int(train.at) == int(bs[0].id), 4000, "the train home again")
	var s4: Dictionary = w.sys_state.network13.practice.s4
	_until(w, func(): return String(s4.raid) != "sent" or (s4.ids as Array).all(func(id): return w.entities.has(int(id)) and (w.entities[int(id)].pos as Vector2).distance_to(Practice13._slot_pos(s4, (s4.all as Array).find(id))) < 1.5), 3000, "the party at its place")
	check(not Raids13.seen(w, 1, int(loud.id)), "they stand above a quiet line and know nothing")
	_do(w, {"type": "network13_ship", "building_id": int(bs[0].id), "key": "ore", "pallets": 6, "to_bunker": int(bs[1].id)}, "150 ore to Bunker 2")
	_until(w, func(): return Raids13.seen(w, 1, int(loud.id)), 2500, "the Machine hearing the train")
	_until(w, func(): return String(loud.state) == "blocked" or not (w.sys_state.rail13.tracks[int(loud.id)].cut as Array).is_empty(), 1500, "the line cut")
	check(_happened("Network13LinkRaided"), "with its alert")
	check(not Raids13.seen(w, 1, int(quiet.id)), "the line to Bunker 3 is still not found")
	check(Attacks13.targets(w, 1, 0).all(func(a): return int(a.get("bunker", -1)) != int(bs[2].id) and int(a.get("link_id", -1)) != int(quiet.id)), "nothing of it can be aimed at")
	# 4. raiders in the bunker with the command post
	_until(w, func(): return bs[1].understrike_floors[0].has("raid"), 4000, "the raid on Bunker 2, B1")
	_until(w, func(): return int(w.sys_state.command13.get(int(bs[1].id), {}).get("target", -1)) == int(bs[1].understrike_floors[0].id), 200, "the reaction force sent to B1")
	_do(w, {"type": "command13_set", "bunker_id": int(bs[1].id), "order": "lock", "on": true}, "lock down everything")
	check(bs[1].understrike_floors.all(func(f): return Floor11.locked(f)), "every floor is sealed with one button")
	_until(w, func(): return force.any(func(id): return _floor_no(bs[1], int(id)) == 0), 2500, "the force on B1")
	_until(w, func(): return not bs[1].understrike_floors[0].has("raid") and not bs[1].understrike_floors[0].has("occupied_by"), 3000, "the raid beaten back")
	check(_happened("UnderstrikeSectorSecured"), "with its alert")
	_until(w, func(): return String(s4.raid) == "done" and (s4.ids as Array).is_empty(), 3000, "the scouts gone home")
	# 5. open the line again
	_do(w, {"type": "command13_set", "bunker_id": int(bs[1].id), "order": "lock", "on": false}, "doors open")
	if String(loud.state) == "blocked":
		_do(w, {"type": "network13_reopen_link", "building_id": int(bs[0].id), "link_id": int(loud.id)}, "Reopen Link")
	_until(w, func(): return String(loud.state) == "open", 6000, "the road open again")
	if not Rail13.whole(w.sys_state.rail13.tracks[int(loud.id)]):   # the track is ordered on its own
		_do(w, {"type": "rail13_lay", "bunker_id": int(bs[0].id), "link_id": int(loud.id), "kind": "rail"}, "Lay Track")
	_until(w, func(): return String(loud.state) == "open" and Rail13.whole(w.sys_state.rail13.tracks[int(loud.id)]), 6000, "road and track whole again")
	_until(w, func(): return String(train.state) == "idle" and int(train.at) == int(bs[0].id), 6000, "the train home")
	_do(w, {"type": "network13_ship", "building_id": int(bs[0].id), "key": "fuel", "pallets": 4, "to_bunker": int(bs[1].id)}, "100 fuel to Bunker 2")
	_until(w, func(): return _at(w, bs[1], "fuel") == 100, 4000, "the fuel there")
	check(bs[2].understrike_floors.all(func(f): return not f.has("raid") and not f.has("occupied_by")) and w.entities.has(int(bs[2].id)), "Bunker 3 was never attacked")
	check(not _happened("Rail13TrainLost"), "no train was lost")


## Send by Train from Bunker 2 while the train stands in Bunker 1: the vehicle waits for it and arrives in Bunker 3.
func test_a_vehicle_waits_for_the_train_from_bunker_1() -> void:
	var w := _world()
	var bs := _bunkers(w)
	var train: Dictionary = w.sys_state.rail13.trains.values()[0]
	check_eq(int(train.at), int(bs[0].id), "the train stands in Bunker 1")
	var id := int(bs[1].understrike_floors[1].vehicles[0].id)
	_do(w, {"type": "network13_send_vehicle", "building_id": int(bs[1].id), "vehicle_id": id, "to_bunker": int(bs[2].id), "by": "rail"}, "Send by Train")
	_until(w, func(): return _floor_no(bs[2], id) >= 0, 3500, "the vehicle in Bunker 3")
	_until(w, func(): return String(train.state) == "idle", 2000, "the train home")
	check_eq(Network13.count_check(w), [], "all counted once")


func _at(w: SimWorld, e: Dictionary, key: String) -> int:
	return Stock13.stock_of(w, e, key)


func _floor_no(e: Dictionary, id: int) -> int:
	var unit := Floor11.find_unit(e, id)
	return -1 if unit.is_empty() else Floor11.floor_index(e, int(Floor11.floor_of(e, unit).get("id", -1)))


## A save in every state of the party plays on to the same hash.
func test_saves_while_the_party_is_out() -> void:
	var w := _world()
	var bs := _bunkers(w)
	var s4: Dictionary = w.sys_state.network13.practice.s4
	_do(w, {"type": "network13_ship", "building_id": int(bs[0].id), "key": "ore", "pallets": 6, "to_bunker": int(bs[1].id)}, "ore")
	_until(w, func(): return String(s4.raid) == "sent", 1500, "the party sent")
	w.run_ticks(60)
	for state in ["sent", "storm", "inside", "leave"]:
		s4.left = w.tick
		s4.raid = state
		s4.at = w.tick
		var path := "user://test_practice13s4.sav"
		check_eq(SaveSystem.save(w, path), "", "%s: saved" % state)
		var back: SimWorld = SaveSystem.load(path)
		if not check(back != null, "%s: loaded" % state):
			continue
		w.run_ticks(120)
		back.run_ticks(120)
		check_eq(back.state_hash(), w.state_hash(), "%s: the same 120 ticks later" % state)
		s4 = w.sys_state.network13.practice.s4
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_practice13s4.sav"))


func test_a_lost_party_is_replaced_twice_and_nothing_without_the_rule() -> void:
	const S4 = preload("res://sim/systems/practice13_s4.gd")
	var w := _world()
	var s4: Dictionary = w.sys_state.network13.practice.s4
	for i in S4.TRIES:
		S4._send(w, s4)
		if not check_eq([s4.raid, s4.ids.size(), s4.tries], ["sent", 4, i + 1], "party %d" % (i + 1)):
			return
		for id in s4.ids:
			w.destroy(int(id), "killed", 0)
		S4.tick(w, s4)
		check_eq(String(s4.raid), "lost" if i < S4.TRIES - 1 else "done", "party %d lost" % (i + 1))
	check(not _world(false).sys_state.network13.practice.has("s4"), "slice 1's practice has none of it")
