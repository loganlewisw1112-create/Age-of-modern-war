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
