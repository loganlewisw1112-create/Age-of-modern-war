extends "res://tests/rail13_base.gd"
## G13 slice 4: a match saved in every state of a train and of the freight lift resumes to the same hash, now and 300 ticks on.

const SaveSystem = preload("res://sim/save_system.gd")


func _roundtrip(w: SimWorld, label: String) -> void:
	var path := "user://save13s4-%s.sav" % label
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(300)
	twin.run_ticks(300)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash 300 ticks on" % label)
	check_eq(Network13.count_check(loaded), [], "%s: all counted once" % label)
	check_eq(Stock13.check(loaded), [], "%s: the books balance" % label)


func test_saves_in_every_train_state() -> void:
	var w := _world()
	var bs := _bunkers(w, 3)
	var lid := _link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	var goods := _train(w, bs[0], FREIGHT)
	var autos := _train(w, bs[1], MOTORAIL)
	_fill(w, bs[0], "ore", 200)
	var tank := _park(w, bs[1], "mbt")
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 8, "to_bunker": int(bs[1].id)}), "ship")
	_ok(w, _cmd("network13_send_vehicle", bs[1], {"vehicle_id": int(tank.id), "to_bunker": int(bs[0].id), "by": "rail"}), "send")
	var seen := {}
	for i in 5000:
		w.step()
		for t in [goods, autos]:
			var key := "%s-%s" % [t.state, "autos" if t == autos else "goods"]
			if not seen.has(key):
				seen[key] = true
				_roundtrip(w, key)
		if w.tick % 50 == 0 and goods.state == "idle" and autos.state == "idle" and _on_floor(bs[0], int(tank.id)) >= 0:
			break
	for key in ["loading-goods", "run-goods", "unloading-goods", "boarding-autos", "loading-autos", "run-autos", "unloading-autos"]:
		check(seen.has(key), "saved in %s (%s)" % [key, seen.keys()])
	_ok(w, _cmd("network13_ship", bs[1], {"key": "ore", "pallets": 4, "to_bunker": int(bs[0].id)}), "ship back")
	_run(w, 1500, func(): return int(goods.lk) == lid and int(goods.pos) > 10000 and int(goods.pos) < 30000)
	Rail13.cut_track(w, lid, [3, 37], "sabotage")
	_run(w, 3)
	check_eq(String(goods.state), "held", "held in the tunnel")
	_roundtrip(w, "held-goods")
	_books_ok()


func test_saves_in_every_lift_state() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_station(w, e, 1)
	var tanks := [_park(w, e, "mbt", 1), _park(w, e, "ifv", 1)]
	_ok(w, _cmd("rail13_lift", e, {"vehicle_ids": tanks.map(func(u): return int(u.id)), "to": "surface"}), "up")
	var lift: Dictionary = w.sys_state.rail13.lifts[int(e.id)]
	var seen := {}
	for i in 2500:
		w.step()
		if not seen.has(lift.state):
			seen[String(lift.state)] = true
			_roundtrip(w, "lift-" + String(lift.state))
		if String(lift.state) == "idle":
			break
	for key in ["boarding", "moving", "leaving", "idle"]:
		check(seen.has(key), "saved while %s" % key)


func test_saves_while_laying_and_building() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 20, false)
	_station(w, bs[0])
	_ok(w, _cmd("rail13_lay", bs[0], {"link_id": lid}), "lay")
	_ok(w, _cmd("rail13_train", bs[0], {"train": FREIGHT}), "train")
	_run(w, 100)
	Rail13.damage_track(w, lid, 1, 40)
	Rail13.cut_track(w, lid, [0], "sabotage")
	_roundtrip(w, "laying")
	_books_ok()


## The command post: the force on the stairs, waiting for and in the lift, fighting and coming home, all three orders on, the blast lock half breached.
func test_saves_of_the_command_post() -> void:
	const Command13 = preload("res://sim/systems/command13.gd")
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	Command13.build_now(w, e)
	var men: Array = Understrike.bunked_infantry(e).map(func(u): return int(u.id))
	var car := _park(w, e, "ifv", 0)
	_ok(w, _cmd("command13_force", e, {"bunker_unit_ids": men + [int(car.id)], "on": true}), "force")
	for order in Command13.ORDERS:
		_ok(w, _cmd("command13_set", e, {"order": order, "on": true}), order)
	var fl: Array = e.understrike_floors
	fl[2].raid = {"owner": 1, "strength": 6, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick + 100000}
	var seen := {}
	for i in 2500:
		w.step()
		var unit := Floor11.find_unit(e, int(men[0]))
		var way := "-out" if w.sys_state.command13[int(e.id)].target >= 0 else "-home"
		var new: Array = [("stairs" if unit.has("ustair") else "walk") + way]
		if String(car.get("uorder", {}).get("phase", "")) == "lift":
			new.append(("cabin" if Floor11.in_cabin(e, int(car.id)) else "queue") + way)
		for key in new:
			if not seen.has(key):
				seen[key] = true
				_roundtrip(w, "command-" + key)
		if _on_floor(e, int(men[0])) == 2 and _on_floor(e, int(car.id)) == 2 and fl[2].has("raid"):
			_roundtrip(w, "command-fight")
			fl[2].erase("raid")
		if not fl[2].has("raid") and w.sys_state.command13[int(e.id)].out.is_empty() and w.sys_state.command13[int(e.id)].target < 0:
			break
	for key in ["stairs-out", "queue-out", "cabin-out", "cabin-home", "stairs-home"]:
		check(seen.has(key), "saved in %s (%s)" % [key, seen.keys()])
	fl[0].raid = {"owner": 1, "strength": 8, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick}
	e.understrike_infantry = []
	fl[0].vehicles = []
	_run(w, 200, func(): return int(fl[0].get("raid", {}).get("breach13", 0)) > 0)
	check(int(fl[0].raid.breach13) > 0 and int(fl[0].raid.breach13) < 16, "the lock is half breached: %s" % [fl[0].raid])
	_roundtrip(w, "command-breach")


## A borer with worn and broken parts bores at full power, one waits in the workshop, a third drives hurt on the surface, and an exit is being heard.
func test_saves_of_damaged_borers() -> void:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = "human_b"
	sides[1].ai = true   # a side that raids
	var w := _world({"sides": sides})
	w.ai_state[1].next_think_tick = 1 << 40
	var bs := _bunkers(w, 2)
	var net: Dictionary = w.sys_state.network13
	var pa := _portal(w, bs[0])
	var pb := _portal(w, bs[1])
	var lev := _park(w, bs[0], "a_mb_leviathan", Floor11.floor_index(bs[0], int(net.portals[pa].floor_id)))
	_ok(w, _cmd("network13_connect", bs[0], {"portal_id": pa, "to_portal_id": pb, "vehicle_id": int(lev.id)}), "connect")
	_ok(w, {"type": "borer13_mode", "issuer": 0, "vehicle_id": int(lev.id), "mode": "fast"}, "full power")
	var link: Dictionary = net.links[int(net.portals[pa].link)]
	_run(w, 1500, func(): return int(link.bore.done) >= 1)
	var delver := _park(w, bs[1], "a_mb_delver", 0)
	delver.parts13 = {"n": 2, "lost": {"cutter": 100000, "armour": 50000}}
	_ok(w, {"type": "borer13_repair", "issuer": 0, "vehicle_id": int(delver.id), "part": "armour"}, "armour first")
	var out: Dictionary = w.entities[w.spawn_unit("a_mb_viper", 0, Vector2(20.5, 40.5))]
	SimWorld.Network13.BorerParts13.wear(w, out, "drive", 70000)
	do_cmd(w, 0, {"type": "move", "unit_ids": [int(out.id)], "target": Vector2(40.5, 40.5)})
	var floor: Dictionary = bs[1].understrike_floors[1]
	floor.boring = {"cell": Understrike._breakthrough_site(w, bs[1]), "ticks": 400, "total": 1300}
	for i in 3:
		w.spawn_unit("rifleman", 1, Vector2(floor.boring.cell) + Vector2(4.5 + i * 0.4, 0.5))
	_run(w, 40, func(): return w.sys_state.has("signature13"))
	check(w.sys_state.has("signature13") and lev.has("parts13") and delver.has("parts13") and out.has("b13mv"), "all of it is there to save: %s" % [[w.sys_state.has("signature13"), lev.get("parts13"), delver.get("parts13"), out.get("b13mv")]])
	_roundtrip(w, "borers")


## Raiders hold a station, and a train stands in reach of raiders on its link: the clocks and what the side has found are saved.
func test_saves_of_the_attacks() -> void:
	var w := _world()
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 40)
	_station(w, bs[0])
	_station(w, bs[1])
	var home := _train(w, bs[0], FREIGHT)
	bs[0].understrike_floors[0].occupied_by = 1
	bs[0].understrike_floors[0].occupation_strength = 8
	_run(w, 100)
	check(bs[0].understrike_floors[0].has("held13") and w.sys_state.rail13.found.has(1), "the clock runs")
	_roundtrip(w, "attack-held")
	var train := _train(w, bs[1], FREIGHT)
	w.sys_state.rail13.tracks[lid].lock = int(train.id)
	train.merge({"at": -1, "lk": lid, "pos": 20000, "state": "held", "route": [lid], "i": 0, "dir": -1, "hold": true, "leg": "home"}, true)
	Rail13.cut_track(w, lid, [18, 22], "test")
	w.sys_state.network13.link_raids = {lid: {"owner": 1, "cell": 20, "since": w.tick, "strength": 3}}
	SimWorld.Network13.Attacks13._link_trains(w, lid, w.sys_state.network13.link_raids[lid])
	check(w.sys_state.network13.link_raids[lid].trains.has(int(train.id)), "it stands in reach")
	_roundtrip(w, "attack-link")
	SimWorld.Network13.Attacks13.wreck(w, int(bs[0].id), false, 1)
	check(not w.sys_state.rail13.trains.has(int(home.id)), "wrecked")
	_roundtrip(w, "attack-wrecked")
