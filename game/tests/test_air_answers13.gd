extends "res://tests/air13d_base.gd"
## G13 slice 5, the owner's 18 answers (docs/g13/AIR_WING_DESIGNS.md): what the later round built. 5, 6, 7, 8: energy bank and fuel tanks; 13: the hospital in
## depth; 15, 17: the chain magazine, mixed salvos, retooling cells, the strip-down bench. One test for each promise; every new state saved in its middle.

const Bank13 = preload("res://sim/systems/air_bank13.gd")
const Ward13 = preload("res://sim/systems/air_ward13.gd")


func _furies(n := 20) -> Array:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	for type in Furies13.TYPES:
		Furies13.stock_now(w, int(f.id), type, n)
	return [w, e, f]


func _launches(w: SimWorld, n: int, most: int) -> Array:
	var out: Array = []
	for i in most:
		_go(w, 1)
		for x in evs:
			if x.type == "AirDroneLaunched":
				out.append([w.tick, String(x.drone)])
		if out.size() >= n:
			break
	return out


# ---------------------------------------------------------------- 15: chain magazine and mixed salvos
func test_the_chain_holds_48_of_any_type_and_loads_itself() -> void:
	var r := _furies(40)
	var w: SimWorld = r[0]
	var f: Dictionary = r[2]
	_until(w, 900, "a full chain from 120 drones", func(): return Furies13.hung(f) == 48)
	f.chain = {"strix": 0, "harpy": 0, "halo": 0}
	_go(w, 100)
	var n := Furies13.hung(f)
	check(n >= 8 and n <= 20, "canister by canister (%d in five seconds)" % n)
	check(int(f.chain.halo) > 0 and int(f.chain.strix) > 0 and int(f.chain.harpy) > 0, "all three kinds side by side")
	_until(w, 900, "full again", func(): return Furies13.hung(f) == 48)
	check_eq(int(f.stock.strix) + int(f.stock.harpy) + int(f.stock.halo), 120, "the chain is part of the store")
	_books_ok()


func test_one_order_throws_out_a_mix() -> void:
	var r := _furies()
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var f: Dictionary = r[2]
	check(w.preview_command(_fl(e, F, "air_drone_mix", {"drone": "halo", "count": 3})) != "", "seven do not fit into six barrels")
	_ok(w, _fl(e, F, "air_drone_mix", {"drone": "harpy", "count": 1}), "one Harpy")
	_ok(w, _fl(e, F, "air_drone_mix", {"drone": "halo", "count": 3}), "three Halos")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "mix", "count": 2, "target": _spot(w, e, 10)}), "two mixed salvos")
	var out := _launches(w, 12, 900)
	if not check_eq(out.size(), 12, "twelve go"):
		return
	for part in [out.slice(0, 6), out.slice(6)]:
		var types: Array = part.map(func(x): return x[1])
		check_eq([types.count("strix"), types.count("harpy"), types.count("halo")], [2, 1, 3], "each salvo as it was chosen")
	check_eq(out[1][0] - out[0][0], C5.ticks("drone_gap"), "one a second")
	var gap: int = out[6][0] - out[5][0]
	check(gap >= 160 and gap < 220, "only the gas recharge lies between them (%d ticks)" % gap)
	_books_ok()


func test_a_mix_on_a_target_and_its_refusals() -> void:
	var r := _furies(6)
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var f: Dictionary = r[2]
	var t := _target(w, _spot(w, e, 12))
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "mix", "target_id": int(t.id)}), "on a building")
	var aims := {}
	for p in f.orders[0].parts if not (f.orders as Array).is_empty() else f.mag.order.parts:
		aims[p.type] = int(p.target_id)
	check_eq(aims, {"strix": int(t.id), "harpy": int(t.id), "halo": -1}, "the Halo looks for prey of its own")
	f.recipe = {"strix": 0, "harpy": 0, "halo": 6}
	f.stock.halo = 1
	check_eq(w.preview_command(_fl(e, F, "air_drone_launch", {"drone": "mix", "target": _spot(w, e, 10)})), "Not enough Halo ready in the store for this mix.", "says what is short")
	f.recipe.halo = 0
	check_eq(w.preview_command(_fl(e, F, "air_drone_launch", {"drone": "mix", "target": _spot(w, e, 10)})), "Choose what a mixed salvo holds first.", "nothing chosen")
	f.recipe = {"strix": 1, "harpy": 0, "halo": 0}
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "mix", "count": 7, "target": _spot(w, e, 10)}), "seven more")
	var free := 8 - (f.orders as Array).size()   # the first one may be in the barrels already
	check_eq(w.preview_command(_fl(e, F, "air_drone_launch", {"drone": "mix", "count": free + 1, "target": _spot(w, e, 10)})), "At most eight salvos can wait.", "eight at most")


func test_a_full_chain_makes_room_for_what_is_ordered() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	Furies13.stock_now(w, int(f.id), "harpy", 60)
	Furies13.stock_now(w, int(f.id), "strix", 6)
	check_eq([int(f.chain.harpy), int(f.chain.strix)], [48, 0], "nothing but Harpies on it")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 6, "target": _spot(w, e, 10)}), "Strix")
	var most := 0
	var out: Array = []
	for i in 500:
		if out.size() < 6:
			out += _launches(w, 1, 1)
			most = maxi(most, Furies13.hung(f))
	check_eq(most, 48, "never more than 48 on it")
	check_eq(out.map(func(x): return x[1]), ["strix", "strix", "strix", "strix", "strix", "strix"], "they get their places")
	_books_ok()


func test_saved_in_a_mixed_salvo_and_a_lost_portal_gives_it_back() -> void:
	var r := _furies()
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var f: Dictionary = r[2]
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "mix", "target": _spot(w, e, 9)}), "a mix")
	_until(w, 400, "half of it out", func(): return f.mag.state == "fire" and int(f.mag.k) == 3)
	_saved_same(w, 300, "mix")
	_until(w, 400, "ready", func(): return f.mag.state == "ready")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "mix", "target": _spot(w, e, 9)}), "another")
	_until(w, 400, "two out", func(): return f.mag.state == "fire" and int(f.mag.k) == 2)
	w.destroy(int(AirTube13.tube_of(w, int(e.id)).portal), "test", 1)
	_until(w, 40, "put back", func(): return f.mag.state != "fire")
	var left := 0
	for p in f.orders[0].parts:
		left += int(p.n)
	check_eq(left, 4, "four of the order still stand")
	_books_ok()


func test_a_save_from_before_the_chain_loads() -> void:
	var r := _furies(12)
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	for key in ["chain", "chain_t", "recipe", "broken", "strip", "strips", "sky"]:
		r[2].erase(key)
	check(not Furies13.page(w, int(e.id), int(r[2].id), 0).is_empty(), "its page opens")
	_ok(w, _fl(e, F, "air_drone_launch", {"drone": "strix", "count": 6, "target": _spot(w, e, 10)}), "launch")
	check_eq(_launches(w, 6, 500).size(), 6, "six go once they hang on the chain")
	_books_ok()


# ---------------------------------------------------------------- 17: lines and bench
func test_cells_retool_and_the_emptiest_comes_first() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	f.auto = {"harpy": false, "halo": false}
	_ok(w, _fl(e, F, "air_drone_build", {"drone": "strix", "count": 1}), "Strix")
	_until(w, 400, "built", func(): return int(f.stock.strix) == 6)
	_ok(w, _fl(e, F, "air_drone_build", {"drone": "halo", "count": 2}), "Halos on both cells")
	_until(w, 400, "the untouched cell is through", func(): return int(f.stock.halo) == 6)
	var quick := w.tick
	_until(w, 400, "and the other", func(): return int(f.stock.halo) == 12)
	check_eq(w.tick - quick, int(C5.furies("lines").retool), "a cell that built another type is changed over first")
	var idle := func() -> void:
		f.queue = []
		for line in f.lines:
			line.type = ""
		w.tick = w.tick / 20 * 20
		Furies13._tick_lines(w, f)
	f.keep = {"strix": 8, "harpy": 12, "halo": 24}
	idle.call()
	check_eq(f.queue, ["harpy"], "the one furthest from its number")
	f.sky = 3
	idle.call()
	check_eq(f.queue, ["halo"], "enemies in the air: Halos before all")


func test_two_damaged_drones_make_one() -> void:
	var r := _furies(6)
	var w: SimWorld = r[0]
	var f: Dictionary = r[2]
	f.auto = {"harpy": false, "halo": false}
	for i in 2:
		Drones13.launch(w, f, {"type": "strix", "nose": "bomblet", "target": _spot(w, r[1], 6), "target_id": -1}, i)
		f.stock.strix = int(f.stock.strix) - 1
		f.chain.strix = mini(int(f.chain.strix), int(f.stock.strix))
	var ids: Array = Furies13.state(w).flights.keys()
	w.entities[ids[0]].hp = 5.0
	Drones13.stow(w, f, ids[0])
	_go(w, 60)
	check_eq([int(f.broken.strix), int(f.worn.strix)], [1, 0], "one waits for a second")
	w.entities[ids[1]].hp = 5.0
	Drones13.stow(w, f, ids[1])
	_until(w, 40, "on the bench", func(): return f.strips == "strix")
	_saved_same(w, 100, "bench")
	_until(w, 300, "one whole one, armed again", func(): return int(f.stock.strix) == 5)
	check_eq(int(f.lost), 1, "the other is scrap")
	_books_ok()


# ---------------------------------------------------------------- 5, 6, 7, 8: the bank and the tanks
func _deep() -> Array:
	var w := _air_world()
	var e := _full(w, ["air_furies", "air_stores"])
	Stores13.fill_now(w, int(e.id))
	return [w, e, Stores13.of(w, int(e.id))]


func test_a_launch_is_paid_by_the_bank_and_an_empty_one_slows_it() -> void:
	var r := _deep()
	var w: SimWorld = r[0]
	var B: Dictionary = r[2]
	check_eq(int(B.bank.e), 1200, "charged")
	var c := _craft(w, r[1], W)
	_until(w, 1500, "loaded", func(): return Craft13.full(c))
	B.bank.e = 1200
	var t0 := w.tick
	_ok(w, _fly(c, "move", {"target": _spot(w, r[1], 15)}), "go")
	_until(w, 1500, "in the tube", func(): return c.state == "launch")
	var quick := w.tick - t0
	check(int(B.bank.e) <= 1200 - 60 + 8, "its surge comes out of the bank (%d left)" % int(B.bank.e))
	var d := _craft(w, r[1], W)
	_until(w, 1500, "a second one loaded", func(): return Craft13.full(d))
	t0 = w.tick
	_ok(w, _fly(d, "move", {"target": _spot(w, r[1], 15)}), "go")
	var said := false
	for i in 2500:
		B.bank.e = 0
		_go(w, 1)
		said = said or String(d.why) == Bank13.LOW
		if d.state == "launch":
			break
	check_eq(String(d.state), "launch", "an empty bank never stops it")
	check(said, "and it says why it waits")
	check(w.tick - t0 >= quick + 75, "about five seconds later (%d against %d ticks)" % [w.tick - t0, quick])


func test_the_bank_carries_the_wing_in_a_shortage() -> void:
	var r := _deep()
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var B: Dictionary = r[2]
	B.bank.e = 500
	Bank13.tick(w, B, e)
	check_eq(int(B.bank.e), 508, "it charges from the grid")
	for floor in e.understrike_floors:   # the bunker's own reactor, and every power plant outside
		if floor.has("room") and floor.room.get("type", "") == "power":
			floor.room.enabled = false
	for b in w.entities.values():
		if int(b.owner) == 0 and b.get("kind", "") == "building" and float(Content.building(String(b.def)).get("power", 0)) > 0:
			b.built = false
	_go(w, 2)
	B.bank.e = 508
	if not check(not AirWing13.U.bunker_has_power(w, e), "a shortage"):
		return
	Bank13.tick(w, B, e)
	w.cache.erase("air13_power")
	check(bool(B.bank.carry) and AirWing13.power(w, int(e.id)), "the air wing counts as Defense: it runs on")
	var n := 0
	while bool(B.bank.carry) and n < 100:
		Bank13.tick(w, B, e)
		n += 1
	w.cache.erase("air13_power")
	check(int(B.bank.e) >= 180 and int(B.bank.e) <= 204 and not AirWing13.power(w, int(e.id)), "until only the reserve for launches is left (%d)" % int(B.bank.e))
	B.bank.e = 1000
	_ok(w, _air(e, "air_bank", {"on": true}), "launches only")
	Bank13.tick(w, B, e)
	check(not bool(B.bank.carry) and int(B.bank.e) >= 1000, "nothing of it goes into the floors")
	_saved_same(w, 100, "bank")


func test_tanks_fill_and_feed_the_rigs() -> void:
	var r := _deep()
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var B: Dictionary = r[2]
	B.fuel = 0
	_ok(w, _air(e, "air_fuel", {"amount": 50}), "keep fifty")
	_go(w, 160)
	check_eq(int(B.fuel), 50, "filled up to what was ordered")
	_ok(w, _air(e, "air_fuel", {"amount": 0}), "and no more")
	var had := int(w.factions[0].stock.fuel)
	check_eq(Bank13.draw_fuel(w, int(e.id), 30), 30, "an aircraft takes thirty")
	check_eq([int(B.fuel), int(w.factions[0].stock.fuel)], [20, had], "from the tank, not from the stock")
	check_eq(Bank13.draw_fuel(w, int(e.id), 30), 20, "what is left")
	check_eq(w.preview_command(_air(e, "air_fuel", {"amount": 5000})), "The tanks hold 800 fuel.", "says how much fits")
	for floor in e.understrike_floors:
		if int(floor.id) == int(B.deep):
			floor.erase("room")
	Stores13._sync(w)
	check(not B.has("bank") and not B.has("fuel"), "both are lost with the floor")
	check_eq(w.preview_command(_air(e, "air_bank", {"on": true})), "This bunker has no deep stores floor.", "and the order says so")


## With the bunkers' own grids (slice 3) an air floor stands in the Defense class; cut off, the wing slows down unless the bank carries it.
func test_on_a_bunkers_own_grid_an_air_floor_is_defense() -> void:
	const Power13 = preload("res://sim/systems/power13.gd")
	var r := _deep()
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var rows := Power13.consumers(e).filter(func(c): return String(c.type).begins_with("air_"))
	if not check(rows.size() >= 2 and rows.all(func(c): return c.cls == "defense" and int(c.load) == int(C5.FLOORS[c.type].power) * 30 / 100), "every air floor draws as Defense (%d)" % rows.size()):
		return
	check(Bank13.grid_power(w, e), "nothing is cut")
	r[2].bank.e = 1200
	rows[0].ref.cut13 = true
	check(not Bank13.grid_power(w, e), "one of them cut: the wing is short of power")
	w.cache.erase("air13_power")
	r[2].bank.carry = false
	check(not AirWing13.power(w, int(e.id)), "it slows down")
	Bank13.tick(w, r[2], e)
	w.cache.erase("air13_power")
	check(bool(r[2].bank.carry) and AirWing13.power(w, int(e.id)), "and the bank carries it")


## Answer 3 with the approved floors, which are later: Wyvern five stations, Gryphon three, Basilisk five, the Seraph's module one jig.
func test_stations_of_the_build_lines() -> void:
	var want := {"air_basilisk": 5, "air_wyvern": 5, "air_gryphon": 3, "air_seraph": 1}
	for type in want:
		check_eq(int(C5.factory(type).cells), want[type], "%s: stations" % type)
	var w := _air_world()
	var e := _full(w)
	var f := _fac(w, e, B)
	check_eq((f.line as Array).size(), 5, "five on the Basilisk's line")
	_ok(w, _fl(e, B, "air_build", {"count": 1}), "one Basilisk")
	var seen := {}
	var t0 := w.tick
	_until(w, 700, "built", func():
		for i in 5:
			if int(f.line[i]) >= 0:
				seen[i] = true
		return AirWing13.crafts_of(w, int(f.id)).size() == 1)
	check_eq(seen.keys(), [0, 1, 2, 3, 4], "through every station")
	check(absi(w.tick - t0 - 600) <= 8, "in the Interceptor's 600 ticks (%d)" % (w.tick - t0))


func _rooms_in(w: SimWorld, e: Dictionary, types: Array) -> void:
	for floor in e.understrike_floors:
		if not types.is_empty() and not floor.has("room"):
			floor.room = {"id": w._new_id(), "type": types.pop_front(), "remaining_ticks": 0}
	check_eq(types, [], "every room found its floor")


## A bunker with three air floors, every usual room and one Power room serves all of it; the whole wing needs two. Then the side's power fails: production goes first,
## the air floors are cut after the battery's share, work at half speed and say what to build.
func test_a_normal_air_bunker_is_not_dark() -> void:
	const Power13 = preload("res://sim/systems/power13.gd")
	var usual := ["air", "security", "workshop", "barracks", "storage"]
	var w := _air_world({"civil13": true})
	var e := _full(w)
	for floor in e.understrike_floors:
		if not C5.FLOORS.has(String(floor.get("room", {}).get("type", ""))):
			floor.erase("room")
	_dig(w, e, 9)
	_rooms_in(w, e, usual + ["power"])
	for i in 3:
		w.spawn_building(Content.role("human_a", "power"), 0, w.cell_of(_spot(w, e, 20)) + Vector2i(0, 5 * i), true)
	_go(w, 45)
	if not check(AirWing13.U._has_power(w, 0), "the side has power to send down"):
		return
	var p := Power13.page(w, 0, int(e.id))
	print("AIR13_POWER three air floors: feed %d + %d, load %d (defense %d), battery %d" % [p.gen, p.backup, p.load, p.want.defense, p.store_max])
	check_eq([p.served, bool(p.short)], [p.want, false], "three air floors and the usual rooms: everything is served")
	check_eq(int(p.want.defense), 10 + 3 * 15, "the security room and three air floors")
	var all := _air_world({"civil13": true, "practice13": true, "practice13_s5": true})
	var home: Dictionary = {}
	for b in all.entities.values():
		if (b.get("understrike_floors", []) as Array).size() >= 7 and int(b.owner) == 0:
			home = b
	all.run_ticks(45)
	p = Power13.page(all, 0, int(home.id))
	print("AIR13_POWER practice bunker, %d floors: feed %d + %d, load %d (defense %d), battery %d, rooms %s" % [home.understrike_floors.size(), p.gen, p.backup, p.load, p.want.defense, p.store_max, p.rows.map(func(r): return r.type)])
	check(not bool(p.short) and Bank13.grid_power(all, home), "the practice bunker with all seven runs on one Power room")
	_dig(all, home, 15)
	home.understrike_floors = home.understrike_floors.filter(func(f): return C5.FLOORS.has(String(f.get("room", {}).get("type", "")))) + home.understrike_floors.filter(func(f): return not C5.FLOORS.has(String(f.get("room", {}).get("type", ""))))
	for floor in home.understrike_floors:
		if not C5.FLOORS.has(String(floor.get("room", {}).get("type", ""))):
			floor.erase("room")
	_rooms_in(all, home, usual + ["power", "power"])
	var st: Dictionary = Power13.record(all, int(home.id))
	Power13._step(all, home, st)
	print("AIR13_POWER all seven and every usual room, two Power rooms: feed %d + %d, load %d, short %s" % [st.gen, st.backup, st.load, st.short])
	check(not bool(st.short), "with two Power rooms the whole wing and every usual room run")
	# the side's power fails
	for floor in e.understrike_floors:
		if floor.get("room", {}).get("type", "") == "power":
			floor.erase("room")
	for b in w.entities.values():
		if int(b.owner) == 0 and b.get("kind", "") == "building" and float(Content.building(String(b.def)).get("power", 0)) > 0:
			b.built = false
	w.run_ticks(2)
	st = Power13.record(w, int(e.id))
	Power13._step(w, e, st)
	check(e.understrike_floors.any(func(f): return f.get("room", {}).get("type", "") == "workshop" and f.room.has("cut13")) and Bank13.grid_power(w, e), "production first: the wing still runs on the battery")
	var n := 0
	while Bank13.grid_power(w, e) and n < 60:
		Power13._step(w, e, st)
		n += 1
	print("AIR13_POWER side dark: the air floors are cut after %d s" % n)
	check(n < 60 and AirWing13.U.bunker_has_power(w, e), "then the air floors, while the lights stay on")
	w.cache.erase("air13_power")
	check(not AirWing13.power(w, int(e.id)), "half speed")
	check_eq(Power13.why(e, "air_wyvern"), "Not enough power for the Wyvern floor: it works at half speed.", "and why")


# ---------------------------------------------------------------- the review's B1: Stop Building
## Pays back what is not built: sections that are done stay and are paid for, the one in work gives half, the rest all. Also after a save in the middle.
func test_stop_building_pays_back_only_what_is_not_built() -> void:
	var P: Dictionary = C5.part("portal").cost
	var S: Dictionary = C5.part("section").cost
	for how in ["at once", "in the third section", "in the last section", "in the portal"]:
		var w := _air_world({"instant_build": false})
		var e: Dictionary = _bunkers(w, 1)[0]
		_dig(w, e, 5)
		_ok(w, _air(e, "air_tube", {"floor_id": _floor_id(e, 4)}), "a tube down to B5")
		var done: int = {"at once": 0, "in the third section": 2, "in the last section": 4, "in the portal": 5}[how]
		_until(w, 6000, how, func(): return int(_tube(w, e).bottom) >= done - 1)
		if done == 2:
			SaveSystem.save(w, "user://air_answers13_stop.json")
			w = SaveSystem.load("user://air_answers13_stop.json")
			e = w.entities[int(e.id)]
		_go(w, 20)
		var had: Dictionary = w.factions[0].stock.duplicate()
		var money := int(w.factions[0].credits)
		var want := {}
		for k in P:
			want[k] = int(P[k]) / 2 if done == 5 else int(P[k]) + int(S.get(k, 0)) * (4 - done) + int(S.get(k, 0)) / 2
		check_eq(AirTube13.back_of(_tube(w, e)), want, "%s: %d sections are done" % [how, done])
		_ok(w, _air(e, "air_cancel"), "called off")
		var got := int(w.factions[0].credits) - money
		check(got >= int(want.credits) and got < int(want.credits) + 50, "%s: %d credits back (%d)" % [how, got, int(want.credits)])
		check(int(w.factions[0].stock.get("ore", 0)) - int(had.get("ore", 0)) <= int(want.ore), "%s: not more ore than that" % how)
		check_eq([int(_tube(w, e).bottom), (_tube(w, e).job as Dictionary).is_empty()], [done - 1, true], "the finished sections stay")


# ---------------------------------------------------------------- 13: the hospital in depth
func _patient(w: SimWorld, e: Dictionary, left: int, more := {}) -> Dictionary:
	var id := int(_hurt(w, _spot(w, e, 5), 1)[0])
	var u: Dictionary = w.entities[id]
	w.sys_state.medical.wounded.erase(id)
	w.entities.erase(id)
	SimWorld.HotState.touch(w, id)
	u.left13 = left
	u.merge(more, true)
	var H := _hosp(w, e)
	Hospital13.admit(w, H, u)
	return H.pats[id]


func _ward_day() -> Array:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	H.doses = 100
	H.want = 0
	H.blood = 60
	H.blood_want = 0
	return [w, e, H]


## The rooms he lay in, until he is fit.
func _rooms(w: SimWorld, H: Dictionary, P: Dictionary, most := 3000) -> Array:
	var out: Array = []
	for i in most:
		if out.is_empty() or out.back() != P.ward:
			out.append(String(P.ward))
		if not H.pats.has(int(P.unit.id)):
			break
		_go(w, 1)
	return out


func test_an_infected_one_goes_through_quarantine() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	var H: Dictionary = r[2]
	var P := _patient(w, r[1], 500, {"cn_exp": 0.8})
	var more := [_patient(w, r[1], 500, {"cn_exp": 0.8}), _patient(w, r[1], 500, {"cn_exp": 0.8})]
	_go(w, 25)
	check_eq([P.ward, more[0].ward, more[1].ward], ["quarantine", "quarantine", "hall"], "two behind the airlock, the third waits")
	_saved_same(w, 100, "quarantine")
	check_eq(_rooms(w, H, P), ["quarantine", "ward"], "then to his bed")
	check(not P.unit.has("cn_exp") and not bool(P.unit.get("wounded", false)), "clean and fit")


func test_without_quarantine_the_next_bed_falls_ill() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	var H: Dictionary = r[2]
	_ok(w, _air(r[1], "air_quarantine", {"on": false}), "quarantine off")
	var P := _patient(w, r[1], 500, {"cn_exp": 0.8})
	_go(w, 100)
	var q := _patient(w, r[1], 500)
	var t0 := w.tick
	_until(w, 700, "the infected one is fit", func(): return not H.pats.has(int(P.unit.id)))
	check(q.has("caught"), "he has passed it on")
	_until(w, 1200, "the other too", func(): return not H.pats.has(int(q.unit.id)))
	check(w.tick - t0 >= 300 + Ward13.rule("caught"), "who stays ten seconds longer (%d ticks)" % (w.tick - t0))


func test_a_lost_limb_is_fitted_before_he_goes_back() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	var H: Dictionary = r[2]
	var P := _patient(w, r[1], 200, {"wz": {"leg_l": 2}})
	var q := _patient(w, r[1], 200, {"wz": {"leg_l": 1, "head": 2}})
	check(not q.has("path"), "one hit in the leg is no lost leg")
	check_eq(_rooms(w, H, P), ["hall", "theatre", "icu", "ward", "fitting"], "the whole way, then the fitting chair")


func test_blood_is_bought_used_and_missed() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	var e: Dictionary = r[1]
	var H: Dictionary = r[2]
	var P := _patient(w, e, 200)
	_go(w, 21)
	check_eq([P.ward, int(H.blood)], ["theatre", 58], "two bags for an operation")
	H.blood = 0
	var q := _patient(w, e, 200)
	_go(w, 21)
	check(q.has("dry") and int(q.t) > 700, "none left: twice as long (%d ticks)" % int(q.t))
	_ok(w, _air(e, "air_blood", {"amount": 5}), "keep five")
	_go(w, 200)
	check_eq(int(H.blood), 5, "bought bag by bag")
	check_eq(w.preview_command(_air(e, "air_blood", {"amount": 500})), "The blood bank holds 60 bags.", "says how many fit")


func test_the_surgical_robot_takes_the_dying_one_at_a_time() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	var a := _patient(w, r[1], 40)
	var b := _patient(w, r[1], 40)
	var c := _patient(w, r[1], 200)
	_go(w, 21)
	check_eq([a.ward, b.ward, c.ward], ["theatre", "hall", "theatre"], "one robot, three tables")
	check_eq(String(b.why), "The surgical robot is at work on another.", "says so")
	b.since = w.tick - 5000   # however long he waits
	_go(w, 21)
	check_eq([String(b.ward), int(r[2].dead)], ["hall", 0], "he keeps his place")
	_go(w, 1500)
	check_eq(int(r[2].dead), 0, "but in quiet times nobody is given up")


func test_many_wounded_the_light_walk_the_dying_wait() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	var H: Dictionary = r[2]
	_ok(w, _air(r[1], "air_mass", {"on": true}), "mass-casualty mode")
	var light := _patient(w, r[1], Medical.bleed_ticks() - 10)
	for i in 5:
		_patient(w, r[1], 40)
	var red := _patient(w, r[1], 200)
	_go(w, 21)
	check(not H.pats.has(int(light.unit.id)) and absf(float(light.unit.hp) - float(light.unit.max_hp) * 0.6) < 0.01, "back to duty at once, at 60 percent")
	check_eq(String(red.ward), "theatre", "who can be saved goes first")
	_saved_same(w, 100, "mass")
	_until(w, 1600, "one dies in the hall", func(): return int(H.dead) > 0)
	_go(w, 600)
	check(int(H.dead) < 5, "the robot saved some (%d died)" % int(H.dead))


func test_old_saves_and_pages() -> void:
	var r := _ward_day()
	var w: SimWorld = r[0]
	for key in ["blood", "blood_want", "isolate", "dead", "early"]:
		r[2].erase(key)
	var p := Hospital13.page(w, int(r[1].id), 0)
	check(p.has("blood") and p.wards.has("quarantine") and p.wards.has("fitting"), "the page has the new rooms")
	var H: Dictionary = r[2]
	var P := _patient(w, r[1], 500)
	H.pats.erase(int(P.unit.id))
	H.erase("cars")
	H.lift.merge({"state": "ride", "t": 10, "total": 40, "what": "stretchers", "units": [P.unit]}, true)   # the one lift of an older save, with a man in it
	check_eq([(Hospital13.page(w, int(r[1].id), 0).cars as Array).size(), Hospital13.units(w).size()], [0, 1], "it opens, and he is counted")
	_go(w, 21)
	check(H.has("blood") and (H.get("cars", []) as Array).size() == 2, "and the record gets them, and its casualty lifts")
	_go(w, 100)
	check(H.pats.has(int(P.unit.id)), "the services lift still delivers him")


# ---------------------------------------------------------------- 1: crews, 10: loadouts, 11: squad and armoury
const Squad13 = preload("res://sim/systems/air_squad13.gd")


func test_lost_crews_slow_a_floor_and_never_stop_it() -> void:
	var w := _air_world()
	var e := _base(w)
	var f := _fac(w, e, W)
	var ticks := func(crew: int) -> int:
		f.line[0] = 5000
		for i in 100:
			if i % 20 == 0:
				f.crew = crew
			_go(w, 1)
		var done := 5000 - int(f.line[0])
		f.line[0] = -1
		return done
	var quick: int = ticks.call(90)
	var slow: int = ticks.call(20)
	check(quick >= 95 and absi(slow * 2 - quick) <= 4, "half speed below half the crew (%d against %d)" % [slow, quick])
	f.crew = 97
	_go(w, 100)
	check(not f.has("crew"), "new people come down")
	Squad13.hit(w, int(f.id))
	check_eq(int(AirWing13.page(w, int(e.id), int(f.id), 0).crew), 75, "a raid's charge costs a quarter, and the page shows it")
	_saved_same(w, 60, "crew")


func test_another_loadout_is_another_pack() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	_until(w, 1000, "loaded", func(): return Craft13.full(c))
	var P: Dictionary = Craft13.kind(c).pack.missiles
	var had := int(w.factions[0].stock.ammo)
	_ok(w, _to(c, "air_pack", {"pack": "cluster"}), "fragments")
	check_eq(int(w.factions[0].stock.ammo) - had, int(P.ammo), "the full pack goes back into the stock")
	check_eq(int(c.am.missiles), 0, "the old pack is out")
	check_eq(w.preview_command(_to(c, "air_pack", {"pack": "cluster"})), "This order already stands.", "it stands")
	_until(w, 1500, "the new one is in", func(): return Craft13.full(c))
	check_eq(int(c.am.missiles), int(P.n), "one pack, no more")
	var t := _target(w, _spot(w, e, 12))
	_ok(w, _fly(c, "strike", {"target_id": int(t.id)}), "strike")
	var shot := []
	for i in 3000:
		_go(w, 1)
		for x in evs:
			if x.type == "ShotFired" and int(x.shooter) == int(c.id):
				shot.append(String(x.weapon))
		if shot.has("ua_wyvern_cluster"):
			break
	check(shot.has("ua_wyvern_cluster") and not shot.has("ua_wyvern_missile"), "and that is what it fires")
	check(w.preview_command(_to(c, "air_pack", {"pack": ""})) != "", "not in the air")
	_saved_same(w, 100, "pack")


func _soldiers_below(w: SimWorld, e: Dictionary, n: int) -> Array:
	var ids: Array = []
	if not e.has("understrike_infantry"):
		e.understrike_infantry = []
	for i in n:
		var id := w.spawn_unit("rifleman", 0, e.pos)
		var u: Dictionary = w.entities[id]
		w.entities.erase(id)
		SimWorld.HotState.touch(w, id)
		u.understrike_floor_id = _floor_id(e, G)
		e.understrike_infantry.append(u)
		ids.append(id)
	SimWorld.Transport._invalidate(w)
	return ids


func test_a_squad_sits_aboard_on_alert_only() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var ids := _soldiers_below(w, e, 6)
	_fac(w, e, G).auto = false
	check_eq(w.preview_command(_to(c, "air_squad", {"troop_ids": [int(c.id)]})), "None of these can board it.", "only soldiers of this bunker")
	_ok(w, _to(c, "air_squad", {"troop_ids": ids.slice(0, 4)}), "four of them are its squad")
	_go(w, 100)
	check((c.unit.get("cargo", []) as Array).is_empty(), "they wait in the ready room")
	_ok(w, _to(c, "air_ready", {"level": "alert"}), "alert")
	_until(w, 1500, "aboard", func(): return (c.unit.get("cargo", []) as Array).size() == 4)
	_saved_same(w, 60, "squad")
	_ok(w, _to(c, "air_ready", {"level": "stowed"}), "stand down")
	_until(w, 1500, "off again", func(): return (c.unit.get("cargo", []) as Array).is_empty())
	check_eq(Squad13.alive(w, c), 4, "still its squad")
	_ok(w, _to(c, "air_squad", {"troop_ids": []}), "dismissed")
	check(not c.has("squad"), "gone")
	_books_ok()


func test_the_armoury_fills_their_magazines() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var ids := _soldiers_below(w, e, 2)
	var most := int(Content.unit("rifleman").get("ammo_max", 0))
	if not check(most > 0, "a rifleman carries ammunition"):
		return
	for u in e.understrike_infantry:
		u.ammo = 1
	_ok(w, _to(c, "air_load", {"troop_ids": ids}), "aboard")
	var had := int(w.factions[0].stock.ammo)
	AirWing13.disembark(w, c)
	var mine: Array = e.understrike_infantry.filter(func(u): return ids.has(int(u.id)))
	check(mine.size() == 2 and mine.all(func(u): return int(u.ammo) == most), "full magazines")
	check_eq(had - int(w.factions[0].stock.ammo), 2 * C5.wing_rule("rearm"), "out of the stock")
	_books_ok()
