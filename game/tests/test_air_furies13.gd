extends "res://tests/air13c_base.gd"
## G13 slice 5 AIR-07: the Furies: lines, store, revolver magazine, salvos of six one at a time, the three types at work, the way home, the books, the tick.


func _drones(w: SimWorld) -> Array:
	return Furies13.state(w).flights.values()


func _legs(w: SimWorld, leg: String) -> int:
	return _drones(w).filter(func(R): return R.leg == leg).size()


func _soldier(w: SimWorld, at: Vector2, hp := 0.0, def := "rifleman") -> Dictionary:
	var t: Dictionary = w.entities[w.spawn_unit(def, 1, at)]
	t.stance = "hold"
	if hp > 0.0:
		t.hp = hp
		t.max_hp = hp
	return t


func test_lines_build_batches_of_six_and_keep() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	var before := int(w.factions[0].credits)
	_ok(w, _fl(e, F, "air_drone_build", {"drone": "harpy", "count": 3}), "three batches")
	_go(w, 1)
	check_eq(before - int(w.factions[0].credits), 3 * 6 * 80, "paid")
	_until(w, 260, "two lines, two batches", func(): return int(f.stock.harpy) == 12)
	_until(w, 260, "then the third", func(): return int(f.stock.harpy) == 18)
	check_eq(w.preview_command(_fl(e, F, "air_drone_keep", {"drone": "halo", "keep": 1001})), "Its store holds 1000 drones.", "no more than the store")
	_ok(w, _fl(e, F, "air_drone_keep", {"drone": "halo", "keep": 10}), "keep ten Halos")
	_until(w, 600, "it fills up by itself", func(): return int(f.stock.halo) == 12)
	_go(w, 300)
	check_eq(int(f.stock.halo), 12, "and stops there")
	Furies13.stock_now(w, int(f.id), "strix", 1000 - 30 - 5)
	check_eq(w.preview_command(_fl(e, F, "air_drone_build", {"drone": "harpy"})), "The canister store is full.", "full")
	_books_ok()


func test_salvo_of_six_then_the_pause() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 20)
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "nose": "bomblet", "count": 12, "target": _spot(w, e, 10)}), "twelve")
	var at: Array = []
	for i in 900:
		_go(w, 1)
		for x in evs:
			if x.type == "AirDroneLaunched":
				at.append(w.tick)
		if at.size() == 12:
			break
	if not check_eq(at.size(), 12, "all twelve go"):
		return
	for i in 11:
		if i != 5:
			check_eq(at[i + 1] - at[i], C5.ticks("drone_gap"), "one at a time")
	check(at[6] - at[5] >= 160 and at[6] - at[5] < 160 + 60, "the gas recharge alone holds the next salvo back (owner's answer 15) (%d ticks)" % (at[6] - at[5]))
	check_eq(int(f.stock.strix), 8, "out of the store")
	check(AirTube13.tube_of(w, int(e.id)).lanes[AirTube13.CENTRAL].rows.is_empty(), "by the cells in the collar, not the tube")
	_books_ok()


func test_halos_load_fastest_and_the_tube_is_the_second_way() -> void:
	var T := C5.furies("types")
	check(int(T.halo.canister) < int(T.strix.canister) and int(T.halo.canister) < int(T.harpy.canister), "no folding, the fastest reload")
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	Furies13.stock_now(w, _floor_id(e, F), "strix", 6)
	var portal: Dictionary = w.entities[int(AirTube13.tube_of(w, int(e.id)).portal)]
	portal.hp = float(portal.max_hp) * 0.5
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "target": _spot(w, e, 10)}), "launch")
	var lane := ""
	for i in 300:
		portal.hp = float(portal.max_hp) * 0.5
		_go(w, 1)
		if _fury(w, e).mag.state == "fire":
			lane = String(_fury(w, e).mag.lane)
	check_eq(lane, AirTube13.CENTRAL, "a broken collar: up the tube")
	check(_drones(w).size() == 6, "and out")


func test_strix_warheads_on_a_target() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 6)
	var t := _target(w, _spot(w, e, 22), "generator", 4000.0)
	check_eq(w.preview_command(_fl(e, F, "air_drone_launch", {"drone": "halo", "target_id": int(t.id)})), "No Halo is ready in the store.", "none made")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 3, "target_id": int(t.id)}), "three")
	_until(w, 900, "all three are used up", func(): return int(f.used) == 3)
	check(4000.0 - float(t.hp) >= 450.0, "and hit hard (%d)" % int(4000.0 - float(t.hp)))
	check_eq(_drones(w).size(), 0, "none left")
	_books_ok()


func test_strix_bomblets_go_home_and_are_rearmed() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies", "air_stores"])
	var f := _fury(w, e)
	Stores13.fill_now(w, int(e.id))
	Stores13.of(w, int(e.id)).lifts.shared.on = false
	var rack: Dictionary = Stores13.of(w, int(e.id)).racks[int(f.id)]
	Furies13.stock_now(w, int(f.id), "strix", 6)
	var t := _target(w, _spot(w, e, 16), "generator", 4000.0)
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "nose": "bomblet", "count": 6, "target_id": int(t.id)}), "six")
	_until(w, 900, "one drops all it has", func(): return _drones(w).any(func(R): return int(R.n) == 0))
	var ammo := int(rack.ammo)
	var least := [0]
	_until(w, 2000, "six home and rearmed", func():
		for R in _drones(w):
			least[0] = mini(least[0], int(R.n))
		return int(f.stock.strix) == 6)
	check_eq(least[0], 0, "nobody drops more than it carries")
	check_eq(ammo - int(rack.ammo), 12, "two ammo each, from the rack")
	check(float(t.hp) < 4000.0, "it was hit")
	check_eq([int(f.used), int(f.lost)], [0, 0], "none lost")
	_books_ok()


func test_harpies_go_up_by_themselves() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "harpy", 30)
	Furies13.stock_now(w, int(f.id), "halo", 30)
	_go(w, 200)
	check_eq(_drones(w).size(), 0, "no idle drones outside")
	var foes: Array = []
	for i in 3:
		foes.append(_soldier(w, _spot(w, e, 8) + Vector2(i, 0)))
	_until(w, 200, "the first is up", func(): return _drones(w).size() > 0)
	_until(w, 1200, "the swarm kills them", func(): return foes.all(func(t): return not w.entities.has(int(t.id))))
	check(_drones(w).all(func(R): return R.type == "harpy"), "only Harpies")
	_until(w, 100, "at once they turn for home", func(): return _legs(w, "go") + _legs(w, "work") + _legs(w, "out") == 0)
	_until(w, 1800, "and all go home", func(): return _drones(w).is_empty())
	_until(w, 600, "rearmed", func(): return int(f.worn.harpy) == 0)
	check_eq(int(f.stock.harpy) + int(f.lost), 30, "every one is counted")
	_ok(w, _fl(e, F, "air_drone_auto", {"drone": "harpy", "on": false}), "off")
	check_eq(w.preview_command(_fl(e, F, "air_drone_auto", {"drone": "strix", "on": true})), "A Strix only launches on your order.", "never by itself")
	_soldier(w, _spot(w, e, 8))
	_go(w, 200)
	check_eq(_drones(w).size(), 0, "off is off")
	_books_ok()


func test_halos_hunt_drones() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "halo", 12)
	var foes: Array = []
	for i in 2:
		foes.append(_soldier(w, _spot(w, e, 8) + Vector2(4 * i, 0), 0.0, "g7_a_strike_drone"))
	_until(w, 1200, "both are down", func(): return foes.all(func(t): return not w.entities.has(int(t.id))))
	check(int(f.used) >= 1, "by a charge that is used up")
	_until(w, 1500, "the rest go home", func(): return _drones(w).is_empty())
	check_eq(int(f.made), 12, "books")
	_books_ok()


## Hit by a drone that comes after it in the same tick: its record goes with it, in every tick.
func test_no_record_without_a_drone() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	for i in 3:   # theirs, whose own bunker is gone
		Drones13.launch(w, {"id": -5, "owner": 1, "bunker": int(e.id)}, {"type": "strix", "nose": "bomblet", "target": _spot(w, e, 12), "target_id": -1}, i)
	var foes: Array = w.sys_state[Furies13.KEY].flights.keys()
	Furies13.stock_now(w, int(f.id), "halo", 12)
	var bad: Array = []
	_until(w, 1500, "one of them is down", func():
		bad.append_array(Furies13.check(w))
		return foes.any(func(id): return not w.entities.has(id)) and int(f.used) > 0)
	check_eq(bad, [], "the books are right in every tick")


func test_jammer_noses() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 2)
	var at := _spot(w, e, 12)
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "nose": "jammer", "count": 1, "target": at}), "a jammer")
	_until(w, 600, "it stands over its area", func(): return _legs(w, "work") == 1 and w.entities[int(_drones(w)[0].id)].pos.distance_to(at) < 5.0)
	var foe := _soldier(w, w.entities[int(_drones(w)[0].id)].pos, 0.0, "m_micro_drone")
	_until(w, 200, "an enemy drone in it drops", func(): return not w.entities.has(int(foe.id)))
	_ok(w, _fl(e, F, "air_drone_home"), "home")
	_until(w, 900, "back", func(): return _drones(w).is_empty())
	check_eq(w.preview_command(_fl(e, F, "air_drone_home")), "None of them is outside.", "none outside")
	check(not w.sys_state[AirWing13.KEY].floors.has(int(f.id)), "it is no aircraft factory")


func test_shot_down_is_counted_and_orders_outside() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 6)
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 6, "target": _spot(w, e, 10)}), "six")
	_until(w, 400, "six outside", func(): return _drones(w).size() == 6)
	w.destroy(int(_drones(w)[0].id), "test", 1)
	_go(w, 3)
	check_eq([_drones(w).size(), int(f.lost)], [5, 1], "one lost, in the books")
	var ids: Array = Furies13.state(w).flights.keys()
	var to := _spot(w, e, 20)
	_ok(w, {"type": "move", "issuer": 0, "unit_ids": ids, "target": to}, "an ordinary move order")
	_go(w, 8)
	var got: Array = _drones(w).map(func(R): return [snappedf(Vector2(R.at).distance_to(to), 0.1), w.entities[int(R.id)].order.type])
	check(got.all(func(x): return x[0] < 4.0 and x[1] == "idle"), "they take it as their new area, each its own spot of the group (%s)" % [got])
	_until(w, 500, "they follow it", func(): return ids.all(func(id): return w.entities.has(id) and w.entities[id].pos.distance_to(to) < 6.0))
	_until(w, 1800, "with little charge left they fly home", func(): return int(f.stock.strix) == 5)
	_books_ok()


func test_lost_portal_and_lost_bunker() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 12)
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 6, "target": _spot(w, e, 10)}), "six")
	_until(w, 300, "three are out", func(): return _drones(w).size() == 3)
	w.destroy(int(AirTube13.tube_of(w, int(e.id)).portal), "test", 1)
	_go(w, 100)
	check(_drones(w).size() <= 4, "the rest stay below (%d out)" % _drones(w).size())
	check_eq(int(f.stock.strix) + _drones(w).size(), 12, "back in the store")
	check(Furies13.page(w, int(e.id), int(f.id), 0).why != "", "with a reason")
	check_eq(String(f.mag.state), "cool", "a broken-off salvo has used its gas too")
	_books_ok()
	w.destroy(int(e.id), "test", 1)
	_go(w, 1900)
	check_eq(_drones(w).size(), 0, "without a bunker they fly until the charge is gone")
	check_eq(Network13.count_check(w), [], "sound")


func test_storm_keeps_them_in() -> void:
	var w := _air_world({"env": {"season": "summer"}})
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "strix", 6)
	if not check(w.sys_state.has("env12"), "weather is on"):
		return
	w.sys_state.env12.storm_until = w.tick + 200
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "target": _spot(w, e, 10)}), "the order stands")
	_go(w, 150)
	check_eq(_drones(w).size(), 0, "not in a storm")
	check_eq(String(f.why), "Grounded by the storm.", "and it says so")
	w.sys_state.env12.storm_until = w.tick
	_until(w, 100, "afterwards they go", func(): return _drones(w).size() > 0)


func test_saved_in_the_middle_of_a_salvo() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies", "air_stores"])
	var f := _fury(w, e)
	Stores13.fill_now(w, int(e.id))
	for type in Furies13.TYPES:
		Furies13.stock_now(w, int(f.id), type, 30)
	for i in 4:
		_soldier(w, _spot(w, e, 9) + Vector2(i, 0), 400.0)
	_soldier(w, _spot(w, e, 10), 200.0, "g7_a_strike_drone")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "nose": "bomblet", "count": 6, "target": _spot(w, e, 9)}), "a salvo")
	_until(w, 700, "half a salvo is out", func(): return f.mag.state == "fire" and int(f.mag.k) == 3)
	_saved_same(w, 1000, "salvo")
	_books_ok()


## A store of 1000 and 60 drones outside, enemies in range: what a tick of the whole air wing costs.
func test_tick_cost_with_a_full_store_and_sixty_out() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	for type in Furies13.TYPES:
		Furies13.stock_now(w, int(f.id), type, 330)
	var cost := {}
	for foes in [0, 60]:
		for i in foes:
			_soldier(w, _spot(w, e, 12) + Vector2(i % 10, i / 10), 100000.0)
		w.run_ticks(5)
		var k := 0
		while _drones(w).size() < 60:
			k += 1
			Drones13.launch(w, f, {"type": Furies13.TYPES[k % 2], "nose": ["bomblet", "grenade"][k % 2], "target": _spot(w, e, 12), "target_id": -1}, k)
			f.stock[Furies13.TYPES[k % 2]] = int(f.stock[Furies13.TYPES[k % 2]]) - 1
		w.run_ticks(60)
		var each: Array = []
		var out := 0
		for i in 400:
			for R in _drones(w):
				R.t = 1500
				R.n = 4
				R.idle = 0
				R.leg = "go" if R.leg in ["home", "wait"] else R.leg
			w.run_ticks(1)
			out += _drones(w).size()
			w.tick += 1
			var t0 := Time.get_ticks_usec()
			Furies13.tick(w)
			each.append(Time.get_ticks_usec() - t0)
			w.tick -= 1
		each.sort()
		var sum := 0
		for x in each:
			sum += x
		cost[foes] = sum / 400000.0
		print("FURY13_COST %d enemies near: tick average %.4f ms, median %.4f, 99 percent under %.3f, worst %.3f ms; %.1f drones outside, %d in the store" % [foes, sum / 400000.0, each[200] / 1000.0, each[396] / 1000.0, each[399] / 1000.0, out / 400.0, int(f.stock.strix) + int(f.stock.harpy) + int(f.stock.halo)])
	check(cost[60] < 2.0, "sixty drones at work cost under two milliseconds")
	for id in Furies13.state(w).flights.keys():
		Drones13._gone(w, Furies13.state(w).flights[id], false, "test")
	var t1 := Time.get_ticks_usec()
	for i in 400:
		Furies13.tick(w)
	print("FURY13_COST full store, none outside: %.4f ms" % ((Time.get_ticks_usec() - t1) / 400000.0))
