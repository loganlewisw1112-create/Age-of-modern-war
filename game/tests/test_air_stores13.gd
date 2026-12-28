extends "res://tests/air13c_base.gd"
## G13 slice 5 AIR-11: the weapons lifts and the deep stores: loads that travel, a stopped, damaged or shut lift that stops the rearming, the books.


func _b(w: SimWorld, e: Dictionary) -> Dictionary:
	return Stores13.of(w, int(e.id))


func _rack(w: SimWorld, e: Dictionary, floor: int) -> Dictionary:
	return _b(w, e).racks[_floor_id(e, floor)]


func test_loads_leave_ride_and_arrive() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies", "air_stores"])
	_go(w, 5)
	var stores := _b(w, e)
	check_eq((stores.lifts as Dictionary).keys(), ["shared", "wyvern"], "the shared shaft and the Wyvern's own")
	var before := int(w.factions[0].stock.ammo) + Stores13.ammo_in(stores)
	var frames := Stores13.frames_in(stores)
	check_eq(frames, Stores13.rule("frames_deep"), "all frames")
	var left := {}
	var came := {}
	var full := false
	for i in 1500:
		_go(w, 1)
		for x in evs:
			if x.type == "AirLoadLeft" and not left.has(x.floor_id):
				left[x.floor_id] = w.tick
				if int(x.floor_id) == _floor_id(e, G):
					check_eq(int(_rack(w, e, G).ammo), 0, "it has left, and nothing is there yet")
			if x.type == "AirLoadArrived" and not came.has(x.floor_id):
				came[x.floor_id] = w.tick
		if int(w.factions[0].stock.ammo) + Stores13.ammo_in(stores) != before or Stores13.frames_in(stores) != frames:
			check(false, "ammo or frames are made or lost at tick %d" % w.tick)
			break
		for id in stores.racks:
			var coming := 0
			for lift in stores.lifts.values():
				coming += int(lift.ammo) if int(lift.to) == id else 0
			if int(stores.racks[id].ammo) + coming > int(C5.stores("racks")[stores.racks[id].type]):
				check(false, "more is on its way than the rack holds (tick %d)" % w.tick)
				return
		full = [G, W, F].all(func(x): return int(_rack(w, e, x).ammo) == int(C5.stores("racks")[_rack(w, e, x).type]))
		if full:
			break
	check(full, "every rack is filled")
	check(int(came[_floor_id(e, F)]) - int(left[_floor_id(e, F)]) >= 40 + 40, "one floor up takes its time")
	check(int(came[_floor_id(e, G)]) - int(left[_floor_id(e, G)]) >= 3 * 40 + 40, "three floors up three times as long")
	_books_ok()


func test_a_stopped_lift_stops_the_rearming() -> void:
	var w := _air_world()
	var e := _full(w, ["air_stores"])
	var c := _craft(w, e, G)
	_ok(w, _air(e, "air_lift", {"lift": "shared", "on": false}), "stop")
	check_eq(w.preview_command(_air(e, "air_lift", {"lift": "shared", "on": false})), "This order already stands.", "once")
	_go(w, 2)
	check_eq(int(_rack(w, e, G).ammo), 0, "nothing came up")
	check_eq(Stores13.draw(w, int(e.id), _floor_id(e, G), 10), "No load on its rack. The weapons lift is stopped by your order.", "and it says so")
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 6)}), "out")
	_until(w, 900, "outside", func(): return c.state == "out")
	c.am.minigun = 0
	_ok(w, _to(c, "air_home"), "home")
	_until(w, 1500, "in service", func(): return c.state == "service")
	_go(w, 400)
	check(int(c.am.minigun) == 0, "not armed")
	_ok(w, _air(e, "air_lift", {"lift": "shared", "on": true}), "go")
	_until(w, 900, "armed", func(): return int(c.am.minigun) > 0)


func test_a_damaged_lift_and_the_wyverns_second_way() -> void:
	var w := _air_world()
	var e := _full(w, ["air_stores"])
	_go(w, 60)
	check(not Stores13.damage_lift(w, int(e.id), "shared", 599), "hurt")
	check(Stores13.damage_lift(w, int(e.id), "shared", 20), "down")
	check_eq(_b(w, e).lifts.shared.down, true, "it stands")
	_rack(w, e, G).ammo = 0
	check(Stores13.draw(w, int(e.id), _floor_id(e, G), 10).contains("damaged"), "the reason")
	var at: Dictionary = _b(w, e).lifts.shared.duplicate()
	var brought := {}
	for i in 280:
		_go(w, 1)
		for x in evs:
			if x.type == "AirLoadArrived":
				brought[String(x.lift)] = true
	check_eq([int(_b(w, e).lifts.shared.t), int(_b(w, e).lifts.shared.ammo)], [int(at.t), int(at.ammo)], "it hangs where it was, with its load")
	check_eq(brought.keys(), ["wyvern"], "the Wyvern's own shaft goes on")
	_until(w, 100, "repaired by half", func(): return not bool(_b(w, e).lifts.shared.down))
	_until(w, 900, "and the Gryphons get theirs", func(): return int(_rack(w, e, G).ammo) > 0)


func test_a_shut_deep_floor_and_no_ammo() -> void:
	var w := _air_world()
	var e := _full(w, ["air_stores"])
	_go(w, 5)
	e.understrike_floors[S].room.enabled = false
	_go(w, 30)
	check(Stores13.draw(w, int(e.id), _floor_id(e, G), 10).contains("deep stores stand still"), "the floor below is switched off")
	e.understrike_floors[S].room.enabled = true
	w.factions[0].stock.ammo = 0
	SimWorld.Stock13.reconcile(w)
	_b(w, e).shelf = 0
	for lift in _b(w, e).lifts.values():
		lift.merge({"state": "idle", "ammo": 0, "frames": 0, "to": -1}, true)
	for id in _b(w, e).racks:
		_b(w, e).racks[id].merge({"ammo": 0, "frames": 0}, true)
	_go(w, 60)
	check(Stores13.draw(w, int(e.id), _floor_id(e, G), 10).contains("not enough ammo in stock"), "and an empty stock is said")


func test_a_shut_floor_gets_nothing_and_the_next_one_is_served() -> void:
	var w := _air_world()
	var e := _full(w, ["air_stores"])
	e.understrike_floors[G].room.enabled = false
	_until(w, 1500, "the Wyverns' rack is filled", func(): return int(_rack(w, e, W).ammo) == int(C5.stores("racks").air_wyvern))
	check_eq(int(_rack(w, e, G).ammo), 0, "nothing for a floor that is switched off")
	check(_b(w, e).lifts.values().all(func(lift): return int(lift.to) != _floor_id(e, G)), "and no lift waits before it")


## Two lifts serve the Wyverns: what one is bringing counts for the other.
func test_what_is_on_its_way_counts() -> void:
	var w := _air_world()
	var e := _full(w, ["air_stores"])
	_go(w, 5)
	var stores := _b(w, e)
	for lift in stores.lifts.values():
		lift.merge({"state": "idle", "ammo": 0, "frames": 0, "to": -1, "t": 0}, true)
	_rack(w, e, G).merge({"ammo": 120, "frames": 3}, true)
	_rack(w, e, W).merge({"ammo": 80, "frames": 3}, true)   # one of them empty
	stores.lifts.shared.merge({"state": "up", "t": 100, "to": _floor_id(e, W), "ammo": 80, "frames": 2}, true)
	stores.pool.deep = Stores13.rule("frames_deep") - 8
	_go(w, 60)
	check_eq(int(stores.lifts.wyvern.to), -1, "the other one stays below")
	_go(w, 200)
	check_eq(int(_rack(w, e, W).ammo), int(C5.stores("racks").air_wyvern), "full, and not more")


## No empty frame is left below: a car goes up for those that stand on a full rack.
func test_empty_frames_are_fetched_from_a_full_rack() -> void:
	var w := _air_world()
	var e := _full(w, ["air_stores"])
	_go(w, 5)
	var stores := _b(w, e)
	var F := Stores13.rule("frame")
	var all := Stores13.rule("frames_deep")
	for lift in stores.lifts.values():
		lift.merge({"state": "idle", "ammo": 0, "frames": 0, "to": -1, "t": 0}, true)
	var most := int(C5.stores("racks").air_gryphon)
	stores.pool.deep = 0
	_rack(w, e, G).merge({"ammo": most, "frames": all}, true)
	_rack(w, e, W).merge({"ammo": 0, "frames": 0}, true)
	_until(w, 600, "the empty frames go down and come up full", func(): return int(_rack(w, e, W).ammo) >= F)
	check_eq(int(_rack(w, e, G).ammo), most, "the full rack keeps its load")
	check_eq(Stores13.frames_in(stores), all, "no frame is lost")


func test_basilisk_magazine_from_above() -> void:
	var w := _air_world()
	var e := _full(w)
	_go(w, 20)
	check_eq((_b(w, e).lifts as Dictionary).keys(), ["basilisk"], "its own lift, no deep stores needed")
	_until(w, 1500, "its magazine is filled", func(): return int(_rack(w, e, B).ammo) >= 200)
	var had := int(_rack(w, e, B).ammo)
	check_eq(Stores13.draw(w, int(e.id), _floor_id(e, B), 34), "", "armed from it")
	check_eq(had - int(_rack(w, e, B).ammo), 34, "and it is less by that")
	_rack(w, e, B).ammo = 0
	Stores13.damage_lift(w, int(e.id), "basilisk", 9999)
	check(Stores13.draw(w, int(e.id), _floor_id(e, B), 34).contains("Basilisk weapons lift is damaged"), "never from the stock by hand")
	var stock := int(w.factions[0].stock.ammo)
	check_eq(Stores13.draw(w, int(e.id), _floor_id(e, G), 34), "", "a Gryphon without deep stores is armed by hand")
	check_eq(stock - int(w.factions[0].stock.ammo), 34, "out of the bunker's stock")


func test_orders_first_and_shelf() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies", "air_stores"])
	_ok(w, _fl(e, F, "air_first"), "first")
	check_eq(w.preview_command(_fl(e, S, "air_first")), "Choose a floor with a weapons lift room.", "not the stores themselves")
	check(w.preview_command(_air(e, "air_shelf", {"amount": 5000})).contains("2000"), "no more than it holds")
	_ok(w, _air(e, "air_shelf", {"amount": 80}), "keep eighty")
	var first := -1
	for i in 600:
		_go(w, 1)
		for x in evs:
			if first < 0 and x.type == "AirLoadLeft" and x.lift == "shared":
				first = int(x.floor_id)
	check_eq(first, _floor_id(e, F), "the Furies are served first")
	check(int(_b(w, e).shelf) <= 80, "the shelf is kept at eighty")
	var page := Stores13.page(w, int(e.id), 0)
	check_eq([page.lifts.size(), page.racks.size(), page.want], [2, 3, 80], "all of it on the page")
	check_eq(Stores13.page(w, int(e.id), 1), {}, "not for others")


func test_saved_with_loads_on_the_way() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk", "air_furies", "air_stores"])
	_until(w, 400, "loads are on the way", func(): return _b(w, e).lifts.values().all(func(l): return l.state == "up"))
	_saved_same(w, 600, "lifts")
