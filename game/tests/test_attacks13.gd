extends "res://tests/rail13_base.gd"
## G13 slice 4 DEF-02 and DEF-04: raiders on the railway. A side reaches only what it has found; a lined link's track is cut though its lining stands; trains in
## reach are looted by Human B and destroyed by the Machine; a held station or hub is wrecked; nothing changes hands.

const Attacks13 = preload("res://sim/systems/attacks13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")


## Side 1 is a live AI side of `faction` that does not think: its units stand where the test puts them.
func _enemy(faction: String) -> SimWorld:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = faction
	sides[1].ai = true
	var w := _world({"sides": sides})
	w.ai_state[1].next_think_tick = 1 << 40
	return w


func _cell(w: SimWorld, i: int) -> Vector2i:
	return Vector2i(int(w.map.w) / 2 - 20 + i, int(w.map.h) / 2)


## Two bunkers with stations on B1 and a railway of 40 tiles through the middle of the map; an idle train at A. B3 is Storage.
func _line(w: SimWorld, lined := false) -> Dictionary:
	var bs := _bunkers(w, 2)
	var lid := _link(w, bs[0], bs[1], 40)
	var link: Dictionary = w.sys_state.network13.links[lid]
	link.route = range(41).map(func(i): return _cell(w, i))
	link.lined = lined
	_station(w, bs[0])
	_station(w, bs[1])
	return {"a": bs[0], "b": bs[1], "lid": lid, "link": link, "train": _train(w, bs[0], FREIGHT), "track": w.sys_state.rail13.tracks[lid]}


func _raiders(w: SimWorld, i: int, n := 3) -> Array:
	var ids: Array = []
	for k in n:
		ids.append(w.spawn_unit(w.units_of(1)[0].def, 1, Vector2(_cell(w, i)) + Vector2(0.5, 0.5 + [1.0, -1.0, 2.0][k % 3])))
	return ids


func _ship(w: SimWorld, r: Dictionary) -> void:
	_fill(w, r.a, "ore", 200)
	_ok(w, _cmd("network13_ship", r.a, {"key": "ore", "pallets": 8, "to_bunker": int(r.b.id)}), "ship 200 ore")
	_run(w, 1500, func(): return int(r.train.lk) == int(r.lid))
	check_eq(Trains13.goods_of(r.train), {"ore": 200}, "200 ore are on the train")


func _hold(w: SimWorld, floor: Dictionary, by := 1) -> void:
	floor.occupied_by = by
	floor.occupation_strength = 8


# ---------------------------------------------------------------- found or not (DEF-04)
func test_a_quiet_railway_is_not_found_and_a_train_gives_it_away() -> void:
	var w := _enemy("human_b")
	var r := _line(w)
	_raiders(w, 20)
	_run(w, 700)
	check(not Raids13.seen(w, 1, r.lid), "raiders above a quiet line find nothing")
	check(r.track.cut.is_empty() and String(r.link.state) == "open", "and hit nothing")
	check_eq(Attacks13.targets(w, 1, 0), [], "nothing of the railway can be aimed at")
	check(Rail13.assets(w, 0).size() >= 4, "though there is a track, two stations and a train")
	_ship(w, r)
	_run(w, 600, func(): return Raids13.seen(w, 1, r.lid))
	check(Raids13.seen(w, 1, r.lid), "a train passing below is heard")
	var found: Array = Attacks13.targets(w, 1, 0).map(func(a): return a.what)
	check(found.has("track") and not found.has("station") and not found.has("hub"), "now the track is known, the stations are not: %s" % [found])
	_books_ok()


func test_the_track_gang_is_heard() -> void:
	var w := _enemy("machine")
	var r := _line(w)
	Rail13.cut_track(w, r.lid, [20], "test")
	r.track.laying = true
	check_eq(Attacks13.signature(w, r.link), [20], "the gang relays tile 20")
	r.track.laying = false
	check_eq(Attacks13.signature(w, r.link), [], "a resting gang is silent")
	r.track.laying = true
	r.track.pause = "No ore."
	check_eq(Attacks13.signature(w, r.link), [], "so is one that waits")


# ---------------------------------------------------------------- links (DEF-02)
func test_a_lined_links_track_is_cut_though_the_lining_stands() -> void:
	var w := _enemy("machine")
	var r := _line(w, true)
	Raids13._mark_seen(w, 1, r.lid)
	_raiders(w, 20)
	var evs := _run(w, 260, func(): return not r.track.cut.is_empty())
	check_eq(r.track.cut, [20], "three raiders cut the track at their cell with one charge")
	check_eq([String(r.link.state), int(r.link.owner)], ["open", 0], "the lined link stays open, and Human A's")
	check_eq(evs.filter(func(ev): return String(ev.type) == "Rail13TrackCut").map(func(ev): return int(ev.by)), [1], "the report names the side")
	_books_ok()


## A train held within two tiles of the raiders: Human B empties it and leaves it, the Machine destroys it and gains nothing.
func test_a_train_that_stands_in_reach() -> void:
	for faction in ["human_b", "machine"]:
		var w := _enemy(faction)
		var r := _line(w, true)
		_ship(w, r)
		_run(w, 600, func(): return int(r.train.pos) >= 12000)
		r.train.state = "held"
		r.train.hold = true
		Rail13.cut_track(w, r.lid, [int(r.train.pos) / 1000 + int(r.train.dir), int(r.train.pos) / 1000 - int(r.train.dir)], "test")
		Raids13._mark_seen(w, 1, r.lid)
		_raiders(w, int(r.train.pos) / 1000)
		var ore := int(w.factions[1].stock.get("ore", 0))
		var evs := _run(w, 190)
		check(_count(evs, "Rail13TrainLooted") + _count(evs, "Rail13TrainLost") == 0, "%s: not at once" % faction)
		evs = _run(w, 60)
		if faction == "human_b":
			check_eq(Trains13.goods_of(r.train), {"ore": 160}, "Human B takes 40 ore")
			check_eq(int(w.factions[1].stock.get("ore", 0)) - ore, 40, "and has them")
			_run(w, 900)
			check_eq(Trains13.goods_of(r.train), {}, "it empties the train in turns")
			check(w.sys_state.rail13.trains.has(int(r.train.id)) and int(r.train.owner) == 0, "and leaves it, still Human A's")
		else:
			check(w.sys_state.rail13.trains.is_empty(), "the Machine destroys the train")
			check_eq(int(w.factions[1].stock.get("ore", 0)), ore, "and gains nothing")
		_books_ok()


## The reports of a lost and a looted train say where: the link, or the bunker.
func test_the_reports_name_the_place() -> void:
	for in_link in [true, false]:
		var w := _enemy("human_b")
		var r := _line(w, true)
		if in_link:
			_ship(w, r)
			_run(w, 600, func(): return int(r.train.pos) >= 12000)
			r.train.state = "held"
			r.train.hold = true
		else:
			r.train.cars[1].goods = {"ore": 100}
			w.factions[0].stock.ore += 100
		var place := [int(r.lid), -1] if in_link else [-1, int(r.a.id)]
		check_eq(int(r.train.lk) >= 0, in_link, "it is where the case says")
		w.events = []
		var before := w.state_hash()
		w.emit("Rail13TrainLooted", {"owners": [0], "link_id": 1, "building_id": 2})
		check_eq(w.state_hash(), before, "a report changes no hash")
		w.events = []
		check(not Trains13.loot(w, int(r.train.id), 1).is_empty(), "looted")
		Trains13.destroy(w, int(r.train.id), 1, "test")
		for type in ["Rail13TrainLooted", "Rail13TrainLost"]:
			check_eq(w.events.filter(func(ev): return String(ev.type) == type).map(func(ev): return [int(ev.link_id), int(ev.building_id)]), [place], type)
		_books_ok()


func test_a_passing_train_takes_volleys() -> void:
	var w := _enemy("machine")
	var r := _line(w, true)
	_ship(w, r)
	w.sys_state.network13.link_raids = {r.lid: {"owner": 1, "cell": int(r.train.pos) / 1000, "since": w.tick, "strength": 3}}
	var hp := int(r.train.hp)
	Attacks13._link_trains(w, r.lid, w.sys_state.network13.link_raids[r.lid])
	check_eq(hp - int(r.train.hp), 150, "three raiders, 50 each")
	w.sys_state.network13.link_raids[r.lid].cell = int(r.train.pos) / 1000 + 3
	Attacks13._link_trains(w, r.lid, w.sys_state.network13.link_raids[r.lid])
	check_eq(hp - int(r.train.hp), 150, "three tiles away it is out of reach")


# ---------------------------------------------------------------- stations and hubs
func test_a_held_station_is_looted_jammed_and_wrecked() -> void:
	for faction in ["human_b", "machine"]:
		var w := _enemy(faction)
		var r := _line(w)
		r.train.cars[1].goods = {"ore": 100}
		w.factions[0].stock.ore += 100
		var floor: Dictionary = r.a.understrike_floors[0]
		var away := _train(w, r.b, FREIGHT)
		_hold(w, floor)
		var evs := _run(w, 240)
		check_eq(_count(evs, "Rail13NodeHeld"), 1, "%s: told once" % faction)
		check(Attacks13.found_bunker(w, 1, int(r.a.id)) and not Attacks13.found_bunker(w, 1, int(r.b.id)), "%s: it has found A's station, not B's" % faction)
		check(int(w.sys_state.rail13.lifts[int(r.a.id)].jam) > 0, "%s: the freight lift is jammed" % faction)
		if faction == "human_b":
			check_eq(Trains13.goods_of(r.train), {"ore": 60}, "Human B carries 40 ore off")
		else:
			check(not w.sys_state.rail13.trains.has(int(r.train.id)), "the Machine destroys the train")
		evs = _run(w, 2300, func(): return w.sys_state.rail13.stations.size() < 2)
		check_eq(_count(evs, "Rail13NodeWrecked"), 1, "%s: the station is wrecked in the end" % faction)
		check_eq([w.sys_state.rail13.stations.keys(), w.sys_state.rail13.lifts.keys()], [[int(r.b.id)], [int(r.b.id)]], "%s: only B's stands, lift too" % faction)
		check_eq(w.sys_state.rail13.trains.keys(), [int(away.id)], "%s: the train there is gone, the other is not" % faction)
		check(not (floor.works as Array).any(func(x): return String(x.get("template", "")) == "station"), "%s: the wing is gone" % faction)
		check_eq(int(r.a.owner), 0, "%s: the bunker is not handed over" % faction)
		floor.erase("occupied_by")
		floor.erase("occupation_strength")
		floor.repair_ticks = 0
		check(Rail13.build_station_now(w, r.a, floor), "%s: a new one can be dug" % faction)
		_books_ok()


func test_sealed_doors_and_a_short_hold_save_the_station() -> void:
	var w := _enemy("machine")
	var r := _line(w)
	var floor: Dictionary = r.a.understrike_floors[0]
	floor.lockdown = true
	_hold(w, floor)
	_run(w, 600)
	check(w.sys_state.rail13.trains.has(int(r.train.id)), "behind sealed doors the train stands safe")
	check(not floor.has("held13"), "and the time does not run")
	floor.erase("lockdown")
	_run(w, 100)
	check(floor.has("held13"), "open doors: it runs")
	floor.erase("occupied_by")
	floor.erase("occupation_strength")
	_run(w, 40)
	check(not floor.has("held13") and w.sys_state.rail13.trains.has(int(r.train.id)), "raiders thrown out in time took nothing")
	_books_ok()


func test_a_held_hub_is_wrecked() -> void:
	var w := _enemy("machine")
	var bs := _bunkers(w, 1)
	_hub(w, bs[0])
	_hold(w, bs[0].understrike_floors[3])
	var evs := _run(w, 2450)
	check_eq(evs.filter(func(ev): return String(ev.type) == "Rail13NodeWrecked").map(func(ev): return bool(ev.hub)), [true], "the hub is wrecked once")
	check(w.sys_state.rail13.hubs.is_empty() and not bs[0].understrike_floors[3].has("room"), "the floor is bare")


## A hub wrecked under a train on its way through sends it back; one that is only shut keeps it waiting (test_hub13).
func test_a_wrecked_hub_sends_the_train_back() -> void:
	var w := _enemy("machine")
	var bs := _bunkers(w, 3)
	var first := _link(w, bs[0], bs[1], 40)
	_link(w, bs[1], bs[2])
	_station(w, bs[0])
	_station(w, bs[2])
	_hub(w, bs[1])
	var train := _train(w, bs[0], FREIGHT)
	_fill(w, bs[0], "ore", 100)
	_ok(w, _cmd("network13_ship", bs[0], {"key": "ore", "pallets": 4, "to_bunker": int(bs[2].id)}), "ship to C")
	_run(w, 1000, func(): return int(train.lk) == first and int(train.pos) > 5000)
	Attacks13.wreck(w, int(bs[1].id), true, 1)
	_run(w, 1500, func(): return int(train.lk) < 0)
	check_eq(int(train.at), int(bs[0].id), "back at A: %s" % train.reason)
	check_eq(Trains13.goods_of(train), {"ore": 100}, "with its load")
	_hub(w, bs[1])
	_run(w, 2500, func(): return Stock13.stock_of(w, bs[2], "ore") == 100)
	check_eq(Stock13.stock_of(w, bs[2], "ore"), 100, "through a new hub it is delivered")
	_books_ok()


## The goal of a train is wrecked while it is on its way: it turns back with its load, and one that called it home looks for another.
func test_a_train_whose_goal_is_wrecked_comes_back() -> void:
	var w := _enemy("machine")
	var r := _line(w)
	_ship(w, r)
	_run(w, 600, func(): return int(r.train.pos) >= 10000)
	Attacks13.wreck(w, int(r.b.id), false, 1)
	_run(w, 3000, func(): return int(r.train.lk) < 0 and String(r.train.state) == "idle")
	_run(w, 60)
	check_eq([int(r.train.at), String(r.train.state)], [int(r.a.id), "idle"], "it is back at A: %s" % r.train.reason)
	check_eq(Trains13.goods_of(r.train), {}, "unloaded there")
	check_eq(Stock13.stock_of(w, r.a, "ore"), 200, "the goods are back in A's Storage")
	_books_ok()
	var v := _enemy("machine")
	var q := _line(v)
	_ship(v, q)
	_run(v, 600, func(): return int(q.train.pos) >= 10000)
	Attacks13.wreck(v, int(q.a.id), false, 1)
	_run(v, 3000, func(): return int(q.train.home) == int(q.b.id) and String(q.train.state) == "idle")
	check_eq([int(q.train.at), int(q.train.home)], [int(q.b.id), int(q.b.id)], "its home wrecked, it stays at B: %s" % q.train.reason)
	_books_ok()
