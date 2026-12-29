extends "res://tests/test_base.gd"
## G13 slice 6 found materials: the books of quartz and unclassified material, prices, freight, capture, loot, loss; the refinery wing; its orders and page.
## The machines and the digging: test_extract13.gd, which uses the static helpers here.

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const A = preload("res://tests/test_lab_addon13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const NONE: Array[String] = []


# ---------------------------------------------------------------- helpers (static: test_extract13 uses them too)
static func storage(w: SimWorld, floor: Dictionary, full := false) -> void:
	floor.room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	if full:
		floor.room.full13 = "storage"


## Goods as a refinery would have made them, in this bunker's Storage.
static func give(w: SimWorld, b: Dictionary, key: String, n: int) -> void:
	Refine13.book(w, int(b.owner), "made", key, n)
	Stock13.put(w, b, key, n)


## The side has proved a find of this kind (one that is worked out by now, on B1 of the first bunker).
static func support(w: SimWorld, kind: String, fid := 0) -> void:
	var b: Dictionary = w.entities[w.sys_state.network13.bunkers.keys().min()]
	var find := Finds13.make(w, {"where": "floor", "bunker": int(b.id), "floor_id": int(b.understrike_floors[0].id), "link_id": -1}, kind, Vector2i(4, -5))
	Finds13._know(w, fid, find)
	find.identity[fid] = 2
	find.state = "worked_out"


## A finished refinery on this floor, built by the player's own order.
static func refinery(w: SimWorld, b: Dictionary, floor: Dictionary) -> Dictionary:
	w.cfg.instant_build = true
	var r := w.submit(S.cmd(b, "understrike_plan", {"floor_id": int(floor.id), "kind": "wing", "template": "refinery", "x": 3, "y": -6}))
	for i in 600:
		if floor.get("works", []).is_empty() or String(floor.works[-1].state) != "done":
			w.step()   # a fault in the rock is shored up first
	w.cfg.erase("instant_build")
	if not r.ok or floor.get("works", []).is_empty() or String(floor.works[-1].state) != "done":
		push_error("no refinery: %s %s" % [str(r), str(floor.get("works", []))])
		return {}
	return floor.works[-1]


## {w, b, floor, store, work}: a bunker with people, a Storage on its last floor and a refinery with a full crew.
static func plant_scene(extra := {}) -> Dictionary:
	var s := S.scene(extra)
	s.floor = S.sound_floor(s.w, s.b)
	s.store = s.b.understrike_floors.filter(func(f): return f != s.floor)[-1]
	storage(s.w, s.store)
	T.people(s.w, s.b, 40)
	s.work = refinery(s.w, s.b, s.floor)
	T.crew_of(s.w, s.b, "refiner", 3)
	return s


## A floor of this bunker with nothing on it and sound rock where the refinery goes.
static func free_floor(w: SimWorld, b: Dictionary) -> Dictionary:
	for i in 30:
		var floor: Dictionary = b.understrike_floors[i] if i < b.understrike_floors.size() else S.add_floor(w, b)
		var good: bool = floor.get("works", []).is_empty() and not floor.has("room")
		for y in range(-6, 0):
			for x in range(3, 10):
				good = good and S.Works.cell_rock(w, b, floor, Vector2i(x, y)) != "fault"
		if good:
			return floor
	return {}


static func plant(s: Dictionary) -> Dictionary:
	return s.w.sys_state.refine13.get(int(s.b.id), {}).get("plants", {}).get(int(s.work.id), {"batch": 0, "left": 0, "pause": "", "line": ""})


## Steps with a full crew kept at its posts, until `pred` holds; how many ticks it took, -1 when it never did.
static func until(s: Dictionary, pred: Callable, limit: int, crew := 3) -> int:
	for i in limit:
		if pred.call():
			return i
		T.crew_of(s.w, s.b, "refiner", crew)
		s.w.step()
	return limit if pred.call() else -1


func _flip(s: Dictionary, fields: Dictionary) -> Dictionary:
	return S.cmd(s.b, "refine13_set", {"work_id": int(s.work.id)}.merged(fields, true))


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


func _books(w: SimWorld, what: String) -> void:
	check_eq(Stock13.check(w) + Network13.count_check(w), NONE, what)


# ---------------------------------------------------------------- the tables
func test_the_wing_is_the_one_of_the_picture() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_refinery/manifest.json"))
	var text := JSON.stringify(man)
	var size: Vector2i = C6.WINGS.refinery.size
	check_eq(size, Vector2i(7, 5), "contract section 2")
	var cells := {}
	for p in C6.REFINERY_BLOCKS:
		for x in range(int(p[1]), int(p[1]) + int(p[3])):
			for y in range(int(p[2]), int(p[2]) + int(p[4])):
				check(not cells.has(Vector2i(x, y)), "no two blocks on one cell")
				cells[Vector2i(x, y)] = true
	var drawn := {}
	for c in _find(man, "blocked"):
		drawn[Vector2i(int(c[0]), int(c[1]))] = true
	check(not drawn.is_empty() and text != "", "the picture names its blocked cells")
	check_eq(cells.size(), drawn.size(), "as many cells")
	check(drawn.keys().all(func(c): return cells.has(c)), "and the same ones")
	check_eq(int(C6.POSTS.refinery[0][1]), 3, "three posts")


func _find(v: Variant, key: String) -> Array:
	if v is Dictionary:
		if v.has(key):
			return v[key]
		for k in v:
			var got := _find(v[k], key)
			if not got.is_empty():
				return got
	return []


func test_rule_off_leaves_no_trace() -> void:
	var w := SimWorld.new_match(SimWorld.default_config().merged({"network13": true}, true))
	check(not w.sys_state.has("refine13") and not w.sys_state.has("refine13_books"), "no keys")
	check(not Stock13.all_keys(w).has("quartz") and not Stock13.keys_of(w, 0).has("exotics"), "no goods")
	check_eq(Refine13.page(w, 0, 1), {}, "no page")
	_say(w, S.cmd(S.bunker(w, 0), "refine13_set", {"work_id": 1, "on": true}), "Finds in the rock are not on in this match.", "no order")
	check_eq(Content.unit("a_g13_splitter").name, "Quartz Splitter-Loader", "a unit row can still be read")


# ---------------------------------------------------------------- the books
func test_a_project_is_paid_given_up_and_paid_again() -> void:
	for id in ["s6_ground_sensors", "s6_heat_wells", "s6_crucibles", "s6_long_tests"]:
		var price: Dictionary = C6.projects()[id].cost
		var key := "exotics" if price.has("exotics") else "quartz"
		var n := int(price[key])
		var s := A.geo_scene("")
		var w: SimWorld = s.w
		var slot := String(s.slot)
		storage(w, s.b.understrike_floors[2])
		support(w, "quartz_vein")
		support(w, "cut_stone")
		var go := S.cmd(s.b, "lab13_research", {"slot": slot, "project": id})
		give(w, s.b, key, n - 1)
		var why := w.preview_command(go)
		check(why.contains("%d here, %d needed" % [n - 1, n]) and why.contains(C6.MATERIAL_WORDS[key]) and not why.contains("exotics"), "%s, one short: %s" % [id, why])
		give(w, s.b, key, 6)
		_say(w, go, "", "%s: enough" % id)
		var had := S.money(w)
		do_cmd(w, 0, go)
		check_eq(Stock13.stock_of(w, s.b, key), 5, "%s: paid from this bunker" % id)
		check_eq([Refine13.booked(w, 0, "used", key), Refine13.booked(w, 0, "lost", key), Refine13.ledger(w, 0, key)], [n, 0, 5], "%s: used, not lost" % id)
		check_eq(int(had.credits) - int(w.factions[0].credits), int(price.credits), "%s: credits once" % id)
		_books(w, "%s: books after paying" % id)
		do_cmd(w, 0, S.cmd(s.b, "lab13_cancel", {"slot": slot}))
		check_eq([Stock13.stock_of(w, s.b, key), Refine13.booked(w, 0, "used", key), int(w.factions[0].credits)], [n + 5, 0, int(had.credits)], "%s: all of it back" % id)
		_books(w, "%s: books after giving up" % id)
		do_cmd(w, 0, go)
		check_eq(Stock13.stock_of(w, s.b, key), 5, "%s: paid again" % id)
		Lab13._slot(T.lab(w, s.b), slot).left = 1
		S.run(w, C6.LAB_STEP)
		check((w.sys_state.lab13.done[0] as Array).has(id), "%s: done" % id)
		check_eq([Refine13.booked(w, 0, "used", key), Stock13.stock_of(w, s.b, key)], [n, 5], "%s: and it stays used" % id)


func test_goods_of_another_bunker_do_not_pay() -> void:
	var s := A.geo_scene("")
	var w: SimWorld = s.w
	var far := S.bunker(w, 0, 2)
	S.run(w, 2)
	storage(w, far.understrike_floors[1])
	storage(w, s.b.understrike_floors[2])
	support(w, "quartz_vein")
	give(w, far, "quartz", 400)
	check_eq(Stock13.stock_of(w, far, "quartz"), 400, "far away")
	for p in C6.projects():
		if C6.projects()[p].cost.has("quartz") and String(C6.projects()[p].branch) == "geology":
			check(w.preview_command(S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": p})).contains("(0 here"), "%s needs it here" % p)


func test_a_loaded_carrier_keeps_the_books_and_a_lost_one_is_booked_lost() -> void:
	var s := S.scene()
	var w: SimWorld = s.w
	storage(w, s.b.understrike_floors[2])
	give(w, s.b, "quartz", 50)
	give(w, s.b, "exotics", 5)
	for other in ["human_b", "machine"]:
		w.factions[1].faction_def = other
		check(Stock13.keys_of(w, 0).has("quartz") and Stock13.keys_of(w, 0).has("exotics") and not Stock13.keys_of(w, 1).has("quartz") and not Stock13.keys_of(w, 1).has("exotics"), "goods of Modern Human only, not of %s" % other)
	check_eq(SimWorld.Network13.Freight13._words("exotics"), "unclassified material", "freight shows its name, never the key")
	check_eq(SimWorld.Network13.Freight13._words("rare_metals"), "rare metals", "the others as before")
	check(w.spend(0, {"quartz": 20, "exotics": 2}, "network13_cargo_lost"), "a lost load")
	Stock13._add(Stock13._rec(w, s.b), "stock", "quartz", -20)
	Stock13._add(Stock13._rec(w, s.b), "stock", "exotics", -2)
	check_eq([Refine13.booked(w, 0, "lost", "quartz"), Refine13.booked(w, 0, "lost", "exotics"), Refine13.ledger(w, 0, "quartz")], [20, 2, 30], "booked lost")
	_books(w, "books")


func test_a_destroyed_bunker_takes_its_goods_with_it() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	give(w, s.b, "quartz", 50)
	Refine13.add_raw(w, s.b, "quartz", 80)
	w.destroy(int(s.b.id), "test", 1)
	w.step()
	check_eq([Refine13.booked(w, 0, "lost", "quartz"), Refine13.ledger(w, 0, "quartz")], [50, 0], "refined goods are lost")
	check(not w.sys_state.refine13.has(int(s.b.id)), "and the raw pile")
	S.run(w, 25)
	check(not w.sys_state.refine13.has(int(s.b.id)), "for good")


func test_a_capture_freezes_goods_and_raw_and_gives_them_back() -> void:
	for other in ["human_a", "human_b", "machine"]:
		var s := plant_scene()
		var w: SimWorld = s.w
		w.factions[1].faction_def = other
		support(w, "quartz_vein")
		support(w, "quartz_vein", 1)
		give(w, s.b, "quartz", 50)
		give(w, s.b, "exotics", 3)
		Refine13.add_raw(w, s.b, "quartz", 20)
		check(until(s, func(): return int(plant(s).batch) == 8, 40) >= 0, "a batch in work")
		s.b.owner = 1
		S.run(w, 25)
		check_eq(Refine13.raw_of(w, s.b, "quartz"), 0, "%s has none of the old side's rock" % other)
		var rec: Dictionary = w.sys_state.refine13[int(s.b.id)]
		check_eq([int(rec.held.quartz), int(rec.held_by), int(rec.raw.quartz)], [20, 0, 0], "%s: all 20 frozen, with the batch" % other)
		check_eq([Stock13.stock_of(w, s.b, "quartz"), Refine13.ledger(w, 0, "quartz"), Refine13.ledger(w, 1, "quartz")], [0, 50, 0], "%s: refined goods frozen too" % other)
		check_eq(Refine13.page(w, 0, int(s.b.id)), {}, "%s: the old side sees no page" % other)
		if other != "human_a":
			check_eq(Refine13.page(w, 1, int(s.b.id)), {}, "%s: nor the new one" % other)
			_say(w, _flip(s, {"on": false, "issuer": 1}), "Only Modern Human bunkers can do this.", "%s: no order" % other)
			var c := S.reloaded(w)   # rock, crew and power put there by hand, in a copy
			var theirs: Dictionary = c.entities[int(s.b.id)]
			Refine13.add_raw(c, theirs, "quartz", 8)
			c.sys_state.power13[int(s.b.id)] = {"on": true}
			c.sys_state.people13[int(s.b.id)] = {"cohorts": {"adult:refiner": [1, 2, 3], "adult:idle": []}}
			for i in C6.LAB_STEP:
				c.tick += 1
				Refine13.tick(c)
			check_eq(Refine13.raw_of(c, theirs, "quartz"), 8, "%s: even with rock, crew and power the works stand" % other)
		S.run(w, 700)
		check_eq([Refine13.booked(w, 0, "made", "quartz"), Refine13.booked(w, 1, "made", "quartz")], [50, 0], "%s: nothing was refined" % other)
		_books(w, "%s: books" % other)
		s.b.owner = 0
		S.run(w, 25)
		check_eq([Refine13.raw_of(w, s.b, "quartz") + int(plant(s).batch), Stock13.stock_of(w, s.b, "quartz"), Stock13.stock_of(w, s.b, "exotics")], [20, 50, 3], "%s: all back" % other)


func test_raiders_take_quartz_at_once_and_the_cage_later() -> void:
	for full in [false, true]:
		var s := S.scene()
		var w: SimWorld = s.w
		w.factions[1].faction_def = "human_b"
		var floor: Dictionary = s.b.understrike_floors[2]
		storage(w, floor, full)
		for key in ["quartz", "exotics"]:
			give(w, s.b, key, 10)
		w.credit(0, {"rare_metals": 10}, "test")
		Stock13.put(w, s.b, "rare_metals", 10)
		floor.occupied_by = 1
		Stock13.loot(w, s.b, floor)
		var in_cage := 10 if full else 0
		check_eq([Stock13.stock_of(w, s.b, "quartz"), Stock13.stock_of(w, s.b, "exotics"), Stock13.stock_of(w, s.b, "rare_metals")], [0, in_cage, in_cage], "full %s: the open store goes" % full)
		if full:
			w.tick += Stock13.CAGE_HOLD_TICKS - 1
			Stock13.cage_tick(w, s.b, floor)
			check_eq(Stock13.stock_of(w, s.b, "exotics"), 10, "the cage holds")
			w.tick += 1
			Stock13.cage_tick(w, s.b, floor)
			check_eq([Stock13.stock_of(w, s.b, "exotics"), Stock13.stock_of(w, s.b, "rare_metals")], [0, 0], "until it is broken open")
		check_eq([Refine13.booked(w, 0, "lost", "quartz"), Refine13.booked(w, 0, "lost", "exotics"), Refine13.ledger(w, 0, "exotics")], [10, 10, 0], "booked lost")
		_books(w, "books")


# ---------------------------------------------------------------- the refinery
func test_eight_raw_give_four_in_thirty_seconds() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	S.run(w, C6.LAB_STEP)
	check_eq(String(plant(s).pause), "Waiting for raw quartz.", "nothing to do")
	Refine13.add_raw(w, s.b, "quartz", 21)
	check(until(s, func(): return int(plant(s).batch) > 0, 20) >= 0, "it loads")
	check_eq([int(plant(s).batch), Refine13.raw_of(w, s.b, "quartz")], [8, 13], "eight at a time")
	var took := until(s, func(): return Refine13.booked(w, 0, "made", "quartz") > 0, 700)
	check_eq(took, 600, "thirty seconds")
	check_eq([Stock13.stock_of(w, s.b, "quartz"), Refine13.booked(w, 0, "made", "quartz"), Refine13.raw_of(w, s.b, "quartz")], [4, 4, 5], "four refined, the next eight in work")
	check(until(s, func(): return Refine13.raw_of(w, s.b, "quartz") == 1 and int(plant(s).batch) == 4, 700) >= 0, "then the last four of five: whole steps only")
	check(until(s, func(): return int(plant(s).batch) == 0, 700) >= 0, "done")
	check_eq([Refine13.booked(w, 0, "made", "quartz"), Refine13.raw_of(w, s.b, "quartz")], [10, 1], "twenty raw gave ten, one is left lying: nothing rounded away")
	_books(w, "books")


func test_the_crew_and_the_crucibles_set_the_speed() -> void:
	for row in [[3, false, 600], [1, false, 1800], [2, false, 900], [3, true, 480]]:
		var s := plant_scene()
		var w: SimWorld = s.w
		if row[1]:
			w.sys_state.lab13.done[0] = ["s6_crucibles"]
		Refine13.add_raw(w, s.b, "quartz", 8)
		until(s, func(): return int(plant(s).batch) > 0, 20, int(row[0]))
		T.crew_of(w, s.b, "refiner", int(row[0]))
		var took := 0
		while Refine13.booked(w, 0, "made", "quartz") == 0 and took < 2000:   # the refinery alone: a population step would hire more people
			w.tick += 1
			took += 1
			Refine13.tick(w)
		check_eq(took, int(row[2]), "%d people, crucibles %s" % [row[0], row[1]])


func test_a_power_cut_keeps_the_batch() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	Refine13.add_raw(w, s.b, "quartz", 8)
	until(s, func(): return int(plant(s).batch) > 0 and int(plant(s).left) < 120000, 400)
	var left := int(plant(s).left)
	w.sys_state.power13[int(s.b.id)].on = false
	for i in 300:
		w.tick += 1
		Refine13.tick(w)
	check_eq([int(plant(s).left), int(plant(s).batch), String(plant(s).pause)], [left, 8, "No power for the refinery."], "it waits, the batch stays")
	check_eq(Refine13.page(w, 0, int(s.b.id)).plants[0].seconds, -1, "and the page says so")
	w.sys_state.power13[int(s.b.id)].on = true
	s.work.cut13 = true   # the grid has cut this wing alone (Power13)
	check(U.bunker_has_power(w, s.b), "the bunker has power")
	for i in 300:
		w.tick += 1
		Refine13.tick(w)
	check_eq([int(plant(s).left), int(plant(s).batch), String(plant(s).pause)], [left, 8, "No power for the refinery."], "cut off alone it waits too")
	s.work.erase("cut13")
	for i in 100:
		w.tick += 1
		Refine13.tick(w)
	check(int(plant(s).left) < left and String(plant(s).pause) == "", "and goes on")


## Nobody works at two places: the refiners are shared out in order.
func test_two_refineries_share_the_refiners() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	var second := refinery(w, s.b, free_floor(w, s.b))
	if not check(not second.is_empty(), "a second refinery"):
		return
	Refine13.add_raw(w, s.b, "quartz", 32)
	var wings := Refine13._wings(s.b)
	var ids := wings.map(func(wing): return int(wing.work.id))
	for p in [[2, [2, 0]], [3, [3, 0]], [4, [3, 1]], [6, [3, 3]]]:
		T.crew_of(w, s.b, "refiner", p[0])
		check_eq(Refine13._crews(w, s.b, wings), {ids[0]: p[1][0], ids[1]: p[1][1]}, "%d refiners" % p[0])
	T.crew_of(w, s.b, "refiner", 3)
	for i in 300:   # the refineries alone: in a whole step free adults would fill the other posts
		w.tick += 1
		Refine13.tick(w)
	var plants: Dictionary = w.sys_state.refine13[int(s.b.id)].plants
	check_eq([int(plants[ids[0]].batch), int(plants[ids[1]].batch)], [8, 0], "three run one of them")
	check_eq(String(plants[ids[1]].pause), "Nobody works in the refinery: build housing or free an adult.", "the other says why it stands")
	_books(w, "books")


# ---------------------------------------------------------------- a project given up, a bunker lost
func test_giving_up_half_way_pays_back_exactly_what_was_paid_once() -> void:
	var s := A.geo_scene("")
	var w: SimWorld = s.w
	var slot := String(s.slot)
	storage(w, s.b.understrike_floors[2])
	support(w, "quartz_vein")
	support(w, "cut_stone")
	give(w, s.b, "quartz", 60)
	var price: Dictionary = C6.projects().s6_heat_wells.cost
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": slot, "project": "s6_heat_wells"}))
	S.run(w, 333)
	var job: Dictionary = Lab13._slot(T.lab(w, s.b), slot)
	check(int(job.left) < int(job.total), "half way")
	check_eq((job.paid as Dictionary).values().map(func(n): return int(n)), [800, 100, 60], "what was paid: credits, ore, quartz")
	give(w, s.b, "quartz", Stock13.capacity(w, s.b, "quartz") - 10)   # the store has filled up since
	while (w.tick + 1) % 20 == 0:
		w.step()   # no income in the next tick
	var had := S.money(w)
	var quartz := Stock13.stock_of(w, s.b, "quartz")
	for i in 2:   # pressed twice in one tick
		w.submit(S.cmd(s.b, "lab13_cancel", {"slot": slot}))
	w.step()
	check_eq([int(w.factions[0].credits) - int(had.credits), int(w.factions[0].stock.ore) - int(had.ore), Stock13.stock_of(w, s.b, "quartz") - quartz],
		[int(price.credits), int(price.ore), int(price.quartz)], "each good once, no more than was paid")
	check_eq([Refine13.booked(w, 0, "used", "quartz"), Refine13.booked(w, 0, "lost", "quartz")], [0, 0], "nothing used, nothing lost")
	_say(w, S.cmd(s.b, "lab13_cancel", {"slot": slot}), "Nothing is being researched here.", "nothing more to give up")
	_books(w, "books")


## Raiders on the lab floor, another owner, a dead bunker, while a project paid with quartz runs: the books hold and a save goes on the same.
func test_a_lost_floor_and_a_lost_bunker_during_a_project() -> void:
	for how in ["floor", "capture", "entrance"]:
		var s := A.geo_scene("")
		var w: SimWorld = s.w
		storage(w, s.b.understrike_floors[2])
		support(w, "quartz_vein")
		support(w, "cut_stone")
		give(w, s.b, "quartz", 70)
		do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": s.slot, "project": "s6_heat_wells"}))
		do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": "main", "project": "combined_arms"}))
		S.run(w, 150)
		check_eq([Stock13.stock_of(w, s.b, "quartz"), Refine13.booked(w, 0, "used", "quartz")], [10, 60], "%s: paid" % how)
		match how:
			"floor": s.floor.raid = {"owner": 1, "strength": 8, "pressure": 15, "approach": s.b.cell, "opens_at": w.tick}
			"capture": s.b.owner = 1
			"entrance": w.destroy(int(s.b.id), "test", 1)
		var twin := S.reloaded(w)
		for part in [40, 700, 2000]:   # taken, the work lost, the lab wrecked
			for one in [w, twin]:
				S.run(one, part)
			check_eq(twin.state_hash(), w.state_hash(), "%s: the save goes on the same" % how)
			_books(w, "%s: books" % how)
		check(not (w.sys_state.lab13.done.get(0, []) as Array).has("s6_heat_wells"), "%s: nothing was found out" % how)
		if how == "floor":
			check(s.floor.has("occupied_by") and not s.floor.has("room"), "the lab is wrecked")
			check_eq([Stock13.stock_of(w, s.b, "quartz"), Refine13.booked(w, 0, "used", "quartz")], [10, 60], "the price is gone with it, the rest lies in the Storage")
		elif how == "entrance":
			check_eq([Refine13.ledger(w, 0, "quartz"), Refine13.booked(w, 0, "lost", "quartz")], [0, 10], "the ten in the Storage are lost with it")


func test_a_full_store_never_swallows_a_batch() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	var cap: int = Stock13.capacity(w, s.b, "quartz")
	Refine13.add_raw(w, s.b, "quartz", 16)
	until(s, func(): return int(plant(s).batch) > 0, 20)
	give(w, s.b, "quartz", cap - 1)
	until(s, func(): return false, 700)
	check_eq([int(plant(s).batch), Refine13.booked(w, 0, "made", "quartz")], [8, cap - 1], "the finished batch waits in the works")
	check(String(plant(s).pause).begins_with("Storage is full"), "with its reason: %s" % plant(s).pause)
	Stock13.take(w, s.b, "quartz", 40)
	Refine13.book(w, 0, "used", "quartz", 40)
	until(s, func(): return false, 20)
	check_eq(Stock13.stock_of(w, s.b, "quartz"), cap - 41 + 4, "and comes out as soon as there is room")
	s.store.erase("room")
	Refine13.add_raw(w, s.b, "quartz", 8)
	until(s, func(): return false, 1400)
	check(String(plant(s).pause).begins_with("Build a Storage first"), "no Storage at all: %s" % plant(s).pause)
	check_eq(Refine13.raw_of(w, s.b, "quartz") + int(plant(s).batch) + 2 * (Refine13.booked(w, 0, "made", "quartz") - cap + 1), 24, "no raw is lost")


func test_nothing_is_loaded_without_a_storage() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	s.store.erase("room")
	Refine13.add_raw(w, s.b, "quartz", 8)
	until(s, func(): return false, 40)
	check_eq([int(plant(s).batch), Refine13.raw_of(w, s.b, "quartz")], [0, 8], "the raw stays on the pile")
	check(String(plant(s).pause).begins_with("Build a Storage first"), "and says why: %s" % plant(s).pause)


func test_casks_are_opened_in_the_sealed_cell_only() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	Refine13.add_raw(w, s.b, "exotics", 2)
	_say(w, _flip(s, {"line": "cell"}), "Prove a find of unclassified material in a Geology Lab first.", "nobody knows what it is")
	until(s, func(): return false, 700)
	check_eq([Refine13.raw_of(w, s.b, "exotics"), Refine13.booked(w, 0, "made", "exotics")], [2, 0], "the quartz line never touches a cask")
	support(w, "ribs")
	do_cmd(w, 0, _flip(s, {"line": "cell"}))
	until(s, func(): return int(plant(s).batch) > 0, 20)
	check_eq([int(plant(s).batch), Refine13.raw_of(w, s.b, "exotics")], [1, 1], "one cask at a time")
	check_eq(until(s, func(): return Refine13.booked(w, 0, "made", "exotics") > 0, 1300), 1200, "a minute")
	check_eq([Stock13.stock_of(w, s.b, "exotics"), int(plant(s).batch)], [1, 1], "one unit, the next cask in work")
	_say(w, _flip(s, {"line": "quartz"}), "Prove a quartz find in a Geology Lab first.", "quartz has its own proof")
	support(w, "quartz_vein")
	do_cmd(w, 0, _flip(s, {"line": "quartz"}))
	check_eq([Refine13.raw_of(w, s.b, "exotics"), int(plant(s).batch)], [1, 0], "another line: the cask goes back on the pile")


func test_the_switch_a_filled_wing_and_raiders() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	Refine13.add_raw(w, s.b, "quartz", 8)
	until(s, func(): return int(plant(s).batch) > 0, 20)
	var asks := func(): return Lab13.load_rows(s.floor).filter(func(row): return String(row[2]) == "refinery wing" and bool(row[3].get("enabled", true))).size()
	check_eq(asks.call(), 1, "it asks for power")
	do_cmd(w, 0, _flip(s, {"on": false}))
	until(s, func(): return false, 20)
	check_eq([String(plant(s).pause), int(plant(s).batch)], ["The refinery is off.", 8], "off: the batch stays")
	check_eq(asks.call(), 0, "and it asks for none")
	do_cmd(w, 0, _flip(s, {"on": true}))
	check(not s.work.has("enabled"), "on again: no key left behind")
	s.floor.raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
	until(s, func(): return false, 20)
	check_eq([String(plant(s).pause), int(plant(s).batch)], ["Raiders are on this floor.", 8], "a raid only stops it")
	s.floor.erase("raid")
	s.floor.occupied_by = 1
	Refine13.tick(w)
	for i in C6.LAB_STEP:
		w.tick += 1
		Refine13.tick(w)
	check_eq([int(plant(s).batch), Refine13.raw_of(w, s.b, "quartz")], [0, 0], "raiders who hold the floor wreck the batch")
	s.floor.erase("occupied_by")
	Refine13.add_raw(w, s.b, "quartz", 8)
	until(s, func(): return int(plant(s).batch) > 0, 40)
	do_cmd(w, 0, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": int(s.work.id)}))
	S.run(w, 25)
	check(not w.sys_state.refine13[int(s.b.id)].plants.has(int(s.work.id)), "a filled refinery is forgotten")
	check_eq(Refine13.raw_of(w, s.b, "quartz"), 8, "and its batch lies on the pile")


# ---------------------------------------------------------------- orders, page, saves, cost
func test_every_order_is_refused_for_other_sides_and_wrong_fields() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	support(w, "quartz_vein")
	_say(w, _flip(s, {"on": false}), "", "a good order")
	_say(w, _flip(s, {"on": true}), "This is already set.", "nothing to change")
	_say(w, _flip(s, {"line": "quartz"}), "This is already set.", "nothing to change")
	for bad in [{}, {"on": 1}, {"on": "true"}, {"line": 3}, {"line": "gold"}, {"line": ""}, {"line": "gold", "on": false}, {"on": false, "work_id": "7"}]:
		_say(w, _flip(s, bad), "This order is not valid.", "wrong fields %s" % str(bad))
	_say(w, S.cmd(s.b, "refine13_set", {"on": false}), "Select a finished refinery.", "no wing named")
	_say(w, _flip(s, {"on": false, "work_id": 999999}), "Select a finished refinery.", "a wing that is not there")
	for other in ["human_b", "machine", "human_a"]:
		w.factions[1].faction_def = other
		_say(w, _flip(s, {"on": false, "issuer": 1}), "Not your building.", "issued by %s" % other)
	var before := w.state_hash()
	w.preview_command(_flip(s, {"on": false}))
	Refine13.page(w, 0, int(s.b.id))
	Refine13.page(w, 1, int(s.b.id))
	check_eq(w.state_hash(), before, "asking changes nothing")


func test_the_page() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	support(w, "quartz_vein")
	give(w, s.b, "quartz", 7)
	Refine13.add_raw(w, s.b, "quartz", 9)
	Refine13.add_raw(w, s.b, "exotics", 1)
	until(s, func(): return int(plant(s).batch) > 0 and int(plant(s).left) == 90000, 700)
	var page := Refine13.page(w, 0, int(s.b.id))
	check_eq([page.raw, page.stock, page.words.exotics], [{"quartz": 1, "exotics": 1}, {"quartz": 7, "exotics": 0}, "unclassified material"], "piles and stock")
	var p: Dictionary = page.plants[0]
	check_eq([int(p.work_id), int(p.floor_id), p.line, p.on, p.pause, p.batch, p.percent, p.seconds, p.posts, p.filled], [int(s.work.id), int(s.floor.id), "quartz", true, "", 8, 50, 15, 3, 3], "half way")
	check_eq(p.orders, {"quartz": "This is already set.", "cell": "Prove a find of unclassified material in a Geology Lab first.", "on": "This is already set.", "off": ""}, "what the buttons say")
	check_eq(Refine13.page(w, 1, int(s.b.id)), {}, "nothing for the other side")
	check(not str(page.plants).contains("exotics"), "no row shows the inner word")


func test_saves_in_the_middle_run_on_the_same() -> void:
	var s := plant_scene()
	var w: SimWorld = s.w
	T.build_now(w, s.b, s.b.understrike_floors.filter(func(f): return f != s.floor and f != s.store)[0])
	T.people(w, s.b, 100)
	A.geology(w, s.b)
	S.add_floor(w, s.b).room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}   # a lab, a geology lab and a refinery draw more than the surface feed
	support(w, "quartz_vein")
	give(w, s.b, "quartz", 100)
	Refine13.add_raw(w, s.b, "quartz", 31)
	do_cmd(w, 0, S.cmd(s.b, "lab13_research", {"slot": str(int(T.lab(w, s.b).addons[0].id)), "project": "s6_heat_wells"}))
	S.run(w, 333)
	check(int(plant(s).batch) == 8 and Refine13.booked(w, 0, "used", "quartz") > 0, "a batch and a paid project are in work: %s, used %d" % [str(plant(s)), Refine13.booked(w, 0, "used", "quartz")])
	var copy := S.reloaded(w)
	check_eq(copy.state_hash(), w.state_hash(), "the save holds the same world")
	for one in [w, copy]:
		S.run(one, 2000)
	check_eq(copy.state_hash(), w.state_hash(), "equal 2000 ticks later")
	check(Refine13.booked(w, 0, "made", "quartz") > 100, "and something was refined meanwhile")
	_books(w, "books")
