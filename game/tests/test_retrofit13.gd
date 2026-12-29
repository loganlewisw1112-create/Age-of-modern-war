extends "res://tests/rail13_base.gd"
## G13 slice 7 VEH-02: a saved design built in the War Factory and in the Workshop, and vehicles refitted in both Workshops: one at a time in the small one,
## by bays in the full one; what it costs and gives back, what stops it and what ends it, that a vehicle at work cannot be moved, and that its new size counts.
## Every tick of _run checks the books (count_check has Retrofit13.audit in it, Stock13.check the stocks).

const SaveSystem = preload("res://sim/save_system.gd")
const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const F := preload("res://sim/systems/fullfloor13.gd")
const CS7 := preload("res://sim/systems/content13_s7.gd")
const Command13 := preload("res://sim/systems/command13.gd")
const Production := preload("res://sim/systems/production.gd")
const BAD := "This order is not valid."
const PLATES := {"armour": "plates"}                    # 140 / 60 / 30, 300 ticks
const TANK := {"armour": "plates", "top": "mast"}       # 260 / 100 / 50, 540 ticks
const HELD := "is being refitted. Cancel the refit first."


# ================================================================ fixture
func _shop_world(extra := {}) -> SimWorld:
	var w := _world({"design13": true}.merged(extra, true))
	w.factions[0].stock.salvage = 50000
	return w


## A bunker with a small or a full Workshop on B1, power on B2 and Storage on B3.
func _shop(w: SimWorld, full := false) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0]
	if full:
		e.understrike_floors[0].room.full13 = "workshop"
	return e


func _refit(e: Dictionary, unit: Dictionary, packs: Dictionary) -> Dictionary:
	return {"type": "retrofit13_order", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(unit.get("id", -1)), "packs": packs}


func _cancel(e: Dictionary, unit: Dictionary) -> Dictionary:
	return {"type": "retrofit13_cancel", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(unit.id)}


func _order(w: SimWorld, e: Dictionary, unit: Dictionary, packs := PLATES) -> bool:
	return _ok(w, _refit(e, unit, packs), "refit %s" % unit.def)


func _do(w: SimWorld, cmd: Dictionary) -> String:
	return rejected_reason(do_cmd(w, int(cmd.get("issuer", 0)), cmd))


func _design(w: SimWorld, name: String, base: String, packs: Dictionary) -> int:
	check_eq(_do(w, {"type": "design13_save", "issuer": 0, "name": name, "base": base, "packs": packs}), "", "%s saved" % name)
	return int(w.sys_state.design13.next) - 1


func _job(w: SimWorld, unit: Dictionary) -> Dictionary:
	return w.sys_state.get("retrofit13", {}).get("jobs", {}).get(int(unit.id), {})


func _at_work(w: SimWorld, unit: Dictionary) -> bool:
	return String(_job(w, unit).get("phase", "")) == "work"


func _working(w: SimWorld, units: Array) -> int:
	return units.filter(func(u): return _at_work(w, u)).size()


## Order and start: the vehicle is at work afterwards.
func _start(w: SimWorld, e: Dictionary, unit: Dictionary, packs := PLATES) -> void:
	_order(w, e, unit, packs)
	_run(w, 40, func(): return _at_work(w, unit))
	check(_at_work(w, unit), "%s is at work: %s" % [unit.def, _job(w, unit).get("why", "no job")])


func _money(w: SimWorld) -> Dictionary:
	return {"credits": int(w.factions[0].credits), "salvage": int(w.factions[0].stock.salvage), "ore": int(w.factions[0].stock.ore)}


## What the refits of side 0 took and gave back, by the journal: {credits, salvage, ore}, negative = spent.
func _refit_book(w: SimWorld) -> Dictionary:
	var out := {"credits": 0, "salvage": 0, "ore": 0}
	for entry in w.factions[0].journal:
		if String(entry.cause).begins_with("retrofit13"):
			for k in out:
				out[k] += int(entry.get(k, 0))
	return out


func _sum(evs: Array, type: String, field: String) -> Dictionary:
	var out := {"credits": 0, "salvage": 0, "ore": 0}
	for ev in evs:
		if ev.type == type:
			for k in ev[field]:
				out[k] += int(ev[field][k])
	return out


func _types(evs: Array) -> Array:
	return evs.filter(func(ev): return String(ev.type).begins_with("Retrofit13")).map(func(ev): return String(ev.type).trim_prefix("Retrofit13"))


## A War Factory with two generators and a depot of its own.
func _factory(w: SimWorld) -> Dictionary:
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var out := {}
	for def in ["motor_pool", "generator", "generator", "depot"]:
		var id := -1
		for ring in range(5, 30):
			for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
				if id < 0 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell) == "":
					id = w.spawn_building(def, 0, cell, true)
		if out.is_empty():
			out = w.entities[id]
	w.step()
	return out


func _raid(w: SimWorld, floor: Dictionary) -> void:
	floor.raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": Vector2i(1, 1), "opens_at": w.tick + 1000000}


func _clean() -> void:
	check_eq(first_error, "", "the books balance after every tick")


# ================================================================ building a design
func test_a_design_is_built_in_the_war_factory() -> void:
	var w := _shop_world()
	var b := _factory(w)
	var did := _design(w, "Bastion", "mbt", TANK)
	var plain := _design(w, "Runner", "ifv", {"drive": "engine"})
	var q := {"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": "mbt", "design_id": did}
	check_eq(w.preview_command(q.merged({"design_id": 99}, true)), "That design is gone.", "no such design")
	check_eq(w.preview_command(q.merged({"design_id": plain}, true)), "This design is for the %s." % Content.unit("ifv").name, "another base")
	check_eq(w.preview_command(q.merged({"design_id": 1.0}, true)), BAD, "never converted")
	var cost: Dictionary = Content.production("mbt").cost
	w.factions[0].credits = int(cost.credits) + 259
	check_eq(w.preview_command(q), "Need 1 more credits.", "recipe and packages are one price")
	check_eq(w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": "mbt"}), "", "the plain tank could be paid")
	w.factions[0].credits = 50000
	var before := _money(w)
	check_eq(_do(w, q), "", "queued")
	var entry: Dictionary = b.queue[0]
	check_eq(entry.paid, {"credits": int(cost.credits) + 260, "salvage": int(cost.get("salvage", 0)) + 100, "ore": int(cost.get("ore", 0)) + 50}, "the whole price is in paid")
	check_eq(int(before.ore) - int(_money(w).ore), int(entry.paid.ore), "and was spent")
	check_eq(_do(w, {"type": "cancel_unit", "issuer": 0, "building_id": int(b.id), "index": 0}), "", "cancelled")
	check_eq(_money(w).ore, before.ore, "everything comes back")
	check_eq(_money(w).salvage, before.salvage, "salvage too")
	check_eq(_do(w, q), "", "queued again")
	check_eq(_do(w, {"type": "design13_delete", "issuer": 0, "design_id": did}), "", "the design is deleted meanwhile")
	var took := 0
	var evs: Array = []
	while took < 6000 and not b.queue.is_empty():
		w.step()
		evs.append_array(w.events)
		took += 1
	var want: int = int(float(Content.production("mbt").train_time) * 20) + 270
	check(absi(took - want) <= 3, "recipe and half the packages' ticks: %d of %d (%s)" % [took, want, b.status])
	var done: Array = evs.filter(func(ev): return ev.type == "ProductionCompleted" and ev.item == "mbt")
	if not check_eq(done.size(), 1, "one tank is built"):
		return
	var tank: Dictionary = w.entities[int(done[0].unit_ids[0])]
	check_eq(tank.design13, {"id": did, "name": "Bastion", "packs": TANK, "paid": {"credits": 260, "salvage": 100, "ore": 50}}, "it carries the packages that were paid")
	check_eq(int(w.sys_state.design13.n_sight), 1, "its mast is counted")
	check_eq(Network13.count_check(w), [], "the books balance")


func test_a_design_is_built_in_the_workshop() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var did := _design(w, "Echo", "a_mb_wraith", {"branch": "deep_echo", "drive": "quiet"})
	var q := {"type": "queue_unit", "issuer": 0, "building_id": int(e.id), "item": "a_mb_wraith", "design_id": did}
	_ok(w, q, "a borer with its branch")
	var price := D.price("a_mb_wraith", {"branch": "deep_echo", "drive": "quiet"})
	check_eq(int(e.queue[0].paid.credits), int(Content.production("a_mb_wraith").cost.credits) + int(price.credits), "price")
	_run(w, 9000, func(): return e.queue.is_empty())
	var there: Array = e.understrike_floors[0].vehicles
	check(there.size() == 1 and there[0].get("design13", {}).get("packs", {}) == {"branch": "deep_echo", "drive": "quiet"}, "parked in its bay with both packages")
	var carrier := _design(w, "Hauler", "a_g13_carrier", {"drive": "engine"})
	_ok(w, q.merged({"item": "a_g13_carrier", "design_id": carrier}, true), "a carrier")
	_run(w, 9000, func(): return e.queue.is_empty())
	check(there.size() == 2 and there[1].get("d13mv", 1.0) == 1.12, "the carrier has its engine")
	_clean()


## The factory changes hands with the order in it: another faction gets no packages.
func test_a_captured_queue_gives_a_plain_vehicle() -> void:
	var w := _shop_world()
	w.factions[1].faction_def = "machine"
	var unit: Dictionary = w.entities[w.spawn_unit("mbt", 1, Vector2(30, 30))]
	R.fit_new(w, unit, {"name": "x", "packs": TANK, "did": 1, "base": "mbt"})
	check(not unit.has("design13") and not unit.has("d13mv"), "nothing is fitted for a Machine side")


func test_who_may_not_build_a_design() -> void:
	var off := _world()
	var b := _factory(off)
	var q := {"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": "mbt", "design_id": 1}
	off.factions[0].stock.salvage = 5000
	check_eq(off.preview_command(q), "Vehicle designs are not on in this match.", "rule off")
	check_eq(_do(off, q), "Vehicle designs are not on in this match.", "and by order")
	check(b.queue.is_empty(), "nothing queued")
	var w := _shop_world()
	w.factions[1].faction_def = "machine"
	check_eq(R.build_error(w, 1, "mbt", 1), "Only Modern Human sides can design vehicles.", "another faction")
	var hunter := _design(w, "Hunter", "g71_hunter_tank", PLATES)
	check(R.build_error(w, 0, "mbt", hunter).begins_with("This design is for the"), "a base without a recipe is built by no recipe")


## Eleven bases have no recipe here: refitted yes, built no.
func test_bases_without_a_recipe_can_be_refitted() -> void:
	var names := ["a_g71_breacher", "a_g71_drone_ambulance", "a_g71_flame_tank", "a_g71_mlrs", "g71_hunter_tank", "g71_purge_bot", "g71_robot_mule", "g71_ugv_mg",
		"g7_cn_strike_apc", "g7_op_tactical_apc", "g8_cargo_carrier"]
	var w := _shop_world()
	var e := _shop(w)
	var unlocks: Array = SimWorld.Network13.Trips13.Content13.unlocks(w, Understrike.ENTRANCE)
	for def in names:
		check(not unlocks.has(def), "%s is not built in the bunker" % def)
		var packs := {"drive": "engine"}
		var unit := _park(w, e, def)
		w.step()
		check_eq(w.preview_command(_refit(e, unit, packs)), "", "%s can be refitted" % def)
		e.understrike_floors[0].vehicles.clear()
		w.cache.clear()


# ================================================================ the two Workshops
func test_the_small_workshop_refits_one_at_a_time() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	w.step()
	var offer := R.offer(w, 0, int(e.id), int(a.id), TANK)
	check_eq([offer.error, offer.cost, offer.ticks, offer.seconds, offer.full], ["", {"credits": 260, "salvage": 100, "ore": 50}, 540, 27, false], "price and time beforehand")
	var before := _money(w)
	_order(w, e, a, TANK)
	_order(w, e, b)
	_run(w, 30, func(): return _at_work(w, a))
	check(_at_work(w, a) and not _at_work(w, b), "the first works, the second waits")
	_run(w, 12)
	check_eq(R.job_of(w, int(b.id)).why, R.ONE_AT_A_TIME, "and says why")
	check_eq([R.job_of(w, int(a.id)).place, R.job_of(w, int(b.id)).place], [-1, 0], "places in line")
	check_eq(_refit_book(w), {"credits": -260, "salvage": -100, "ore": -50}, "only the one at work is paid")
	check(not a.has("design13"), "the old state stays until the end")
	var at := w.tick
	var left := int(_job(w, a).left)
	var evs := _run(w, 700, func(): return _job(w, a).is_empty())
	check_eq(w.tick - at, left, "one tick of work a tick")
	check_eq(a.get("design13"), {"id": -1, "name": "", "packs": TANK, "paid": {"credits": 260, "salvage": 100, "ore": 50}}, "fitted")
	check(not a.has("refit13") and _types(evs).has("Done"), "free again")
	_run(w, 12, func(): return _at_work(w, b))
	check(_at_work(w, b), "the second follows by itself")
	_run(w, 400, func(): return _job(w, b).is_empty())
	check(D.packs_of(b) == PLATES, "done")
	e.understrike_floors[0].vehicles.clear()
	_run(w, 11)
	check(not w.sys_state.has("retrofit13"), "no key is left behind when they have gone")
	check_eq(int(before.ore) - int(_money(w).ore), 80, "ore of both")
	_clean()


func test_the_full_workshop_refits_by_bays() -> void:
	var w := _shop_world()
	var e := _shop(w, true)
	var four: Array = []
	for def in ["mbt", "ifv", "a_apc", "a_old_tank"]:
		four.append(_park(w, e, def))
	var fifth := _park(w, e, "ifv", 1)
	_run(w, 5)
	for unit in four + [fifth]:
		_order(w, e, unit)
	_run(w, 30, func(): return _working(w, four) == 4)
	check_eq(_working(w, four), 4, "four at once")
	_run(w, 11)
	check_eq(R.job_of(w, int(fifth.id)).why, "Waiting for a repair bay: 0 ahead of it.", "the fifth waits, on its own floor")
	var page := R.page(w, int(e.id), int(e.understrike_floors[0].id), 0)
	check_eq([page.full, page.places, page.working, page.jobs.size()], [true, 4, 4, 5], "the Workshop's card")
	check_eq(int(R.job_of(w, int(four[0].id)).seconds) <= 10, true, "300 ticks at one and a half times the speed")
	var t0 := w.tick
	_run(w, 400, func(): return _job(w, four[0]).is_empty())
	check(w.tick - t0 < 200, "faster than the small one: %d" % (w.tick - t0))
	_run(w, 3000, func(): return _job(w, fifth).is_empty())
	check(D.packs_of(fifth) == PLATES, "a finished one makes room, the fifth gets its plates: %s" % _job(w, fifth))
	_clean()


func test_a_leviathan_takes_two_bays() -> void:
	var w := _shop_world()
	var e := _shop(w, true)
	var big := _park(w, e, "a_mb_leviathan")
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	_run(w, 5)
	_order(w, e, big, {"branch": "second_shift"})
	for unit in [a, b]:
		_order(w, e, unit)
	_run(w, 30, func(): return _working(w, [big, a, b]) == 3)
	check_eq(_working(w, [big, a, b]), 3, "all three work")
	check_eq(R.page(w, int(e.id), int(e.understrike_floors[0].id)).working, 4, "on four bays")
	var c := _park(w, e, "ifv", 1)
	_run(w, 5)
	_order(w, e, c)
	_run(w, 25)
	check(not _at_work(w, c) and Floor11.floor_of(e, c) == e.understrike_floors[1], "nobody else comes in")
	_clean()


## Vehicles on other floors are fetched in the order they were given; a finished one goes home when its bay is needed.
func test_twelve_vehicles_to_one_small_workshop() -> void:
	var w := _shop_world()
	var e := _shop(w)
	while e.understrike_floors.size() < 7:
		e.understrike_floors.append(Understrike._new_floor(w, e, e.understrike_floors.size() + 1, "stone"))
	var units: Array = []
	for i in 12:
		units.append(_park(w, e, ["ifv", "a_apc", "a_recon_car"][i % 3], 1 + i / 2))
	_run(w, 5)
	for unit in units:
		_order(w, e, unit, {"drive": "springs"})
	var done: Array = []
	var last := {}
	var evs := []
	for round in 12000:
		for ev in _run(w, 1):
			if ev.type == "Retrofit13Done":
				done.append(int(ev.vehicle_id))
				evs.append(w.tick)
		for unit in units:
			var job := _job(w, unit)
			if String(job.get("phase", "")) == "wait" and String(job.why) == "" and w.tick % 10 == 9:
				last[int(unit.id)] = int(last.get(int(unit.id), 0)) + 1
		if done.size() == 12:
			break
	check(done.size() == 12, "all twelve are done: %d (ticks %s)" % [done.size(), evs])
	for i in units.size():   # sent in the order given; two bays, so two may be under way at once, and the lift may bring the second of them first
		check(absi(done.find(int(units[i].id)) - i) <= 1, "number %d keeps its place: %s" % [i, done])
	check(last.values().all(func(n): return n <= 2), "none waits without a reason: %s" % last)
	_clean()


## Every floor full, a Leviathan in its two bays, a car in the fourth: the third is free. A Leviathan that came from the other end of the row lies across the bays and its
## hull (7.4 tiles) reaches into the third; it turns into its bays, so the next one comes in (random play 1 stood still for ever here).
func test_a_finished_one_across_the_bays_straightens_up() -> void:
	var w := _shop_world()
	var e := _shop(w, true)
	var shop: Dictionary = e.understrike_floors[0]
	var big := _park(w, e, "a_mb_leviathan")
	var next := _full_house(w, e)
	big.ufp = Vector2(18.6, 3.0)
	big.ufacing = -PI / 2
	_order(w, e, big, {"branch": "second_shift"})
	_run(w, 3000, func(): return _job(w, big).is_empty())
	check(big.ufp == Vector2(11.75, 3.0) and absf(cos(big.ufacing)) > 0.9, "it came from the other end of the row and lies across its bays: %s, %.2f" % [big.ufp, big.ufacing])
	var car := _park(w, e, "a_recon_car")
	car.ufp = Vector2(18.6, 3.0)
	car.ufacing = -PI / 2
	_order(w, e, next)
	_run(w, 2000, func(): return _job(w, next).is_empty())
	check_eq(D.packs_of(next), PLATES, "the next one was fitted: %s" % _job(w, next))
	check(shop.vehicles.has(big) and big.ufp == Vector2(11.75, 3.0) and absf(sin(big.ufacing)) > 0.99, "the Leviathan stands straight in the same bays")
	_clean()


## A finished one the player drove off its bays is a guest like any other: with no room on another floor it drives back into them.
func test_a_finished_one_off_its_bays_drives_into_them() -> void:
	var w := _shop_world()
	var e := _shop(w, true)
	var big := _park(w, e, "a_mb_leviathan")
	var next := _full_house(w, e)
	_start(w, e, big, {"branch": "second_shift"})
	_run(w, 3000, func(): return _job(w, big).is_empty())
	var car := _park(w, e, "a_recon_car")
	car.ufp = Vector2(18.6, 3.0)
	big.ufp = Vector2(15.9, 3.0)
	big.ufacing = -PI / 2
	check(not R._in_place(e.understrike_floors[0], big), "it stands between two runs of bays")
	_order(w, e, next)
	_run(w, 2000, func(): return _job(w, next).is_empty())
	check_eq(D.packs_of(next), PLATES, "the next one was fitted: %s" % _job(w, next))
	check(e.understrike_floors[0].vehicles.has(big) and R._in_place(e.understrike_floors[0], big), "the Leviathan stands in its own bays")
	_clean()


## An IFV on B2, and every bay of B2 and B3 taken.
func _full_house(w: SimWorld, e: Dictionary) -> Dictionary:
	var next := _park(w, e, "ifv", 1)
	for i in [1, 2, 2]:
		_park(w, e, "a_recon_car", i)
	_run(w, 5)
	return next


## The repair line of the full Workshop, no refit anywhere (the same fault, older than the refits): a free bay is found wherever a Leviathan stands, straight or
## across, also when it is not in the bays it keeps.
func test_the_repair_line_finds_the_free_bay() -> void:
	for face in [0.0, -PI / 2]:
		for x in [11.75, 14.5, 17.25]:
			var got := _line(x, face, false)
			check(got.there, "Leviathan at %.2f facing %.2f: the damaged one comes in" % [x, face])
			check(got.big.ufp == Vector2(x, 3.0), "the Leviathan does not leave its bays")
	var got := _line(11.75, 0.0, true)
	check(got.there and absf(sin(got.big.ufacing)) > 0.99, "only the third bay is free: the Leviathan turns for it")
	check(_line(11.75, -PI / 2, true).there, "it stands straight already")
	got = _line(11.75, 0.0, false)
	check(got.there and got.big.ufacing == 0.0, "the fourth bay is free too: nothing is turned")
	got = _line(11.75, 0.0, true, func(big): big.uorder = {"type": "hold"})
	check(not got.there and got.big.ufacing == 0.0, "on Hold it is not turned")
	got = _line(11.75, 0.0, true, func(big): big.refit13 = true)
	check(not got.there and got.big.ufacing == 0.0, "nor while it is being refitted")
	got = _line(11.75, 0.0, true, Callable(), Vector2(18.6, 4.0))
	check(not got.there and got.big.ufacing == 0.0, "a car on Hold in front of the fourth bay shuts it: turning would not help, so nothing turns")
	got = _line(11.75, 0.0, true, Callable(), Vector2(11.75, 5.5))
	check(not got.there and got.big.ufacing == 0.0, "a car on Hold right in front of the Leviathan: it does not turn into it")


## car: a second vehicle in the fourth bay; at another place (car_at) it is on Hold.
func _line(x: float, face: float, car: bool, mark := Callable(), car_at := Vector2(18.6, 3.0)) -> Dictionary:
	var w := _world({})
	var e := _shop(w, true)
	var shop: Dictionary = e.understrike_floors[0]
	var big := _park(w, e, "a_mb_leviathan")
	var next := _park(w, e, "ifv", 1)
	next.hp = 40.0
	_run(w, 3)
	big.ufp = Vector2(x, 3.0)
	big.ufacing = face
	if mark.is_valid():
		mark.call(big)
	if car:
		var other := _park(w, e, "a_recon_car")
		other.merge({"ufp": car_at, "ufacing": -PI / 2}, true)
		if car_at.y != 3.0:
			other.uorder = {"type": "hold"}
		if car_at.x < 15.0:
			shop.room.bays13 = {int(big.id): 0, int(other.id): 3}   # it keeps the fourth bay, so the third is the free one
	F.queue_repair(w, e, shop, next)
	for i in 300:
		w.step()
		if (shop.vehicles as Array).has(next) and not next.has("uorder") and not Floor11.in_cabin(e, int(next.id)):
			return {"there": F.in_repair_bay(shop, next), "big": big}
	return {"there": false, "big": big}


func test_only_new_packages_are_paid_and_the_old_ones_give_nothing_back() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "mbt")
	w.step()
	D.fit(w, unit, TANK, "Old", 3, D.price("mbt", TANK))
	var want := {"armour": "slat", "top": "mast", "systems": "optics"}
	var offer := R.offer(w, 0, int(e.id), int(unit.id), want)
	check_eq(offer.cost, {"credits": 200, "salvage": 80, "ore": 30}, "slats and optics; the mast is there")
	check_eq(offer.ticks, 200 + 240 + 300 / 4, "and a quarter of the plates' time to take them off")
	_start(w, e, unit, want)
	check_eq(D.packs_of(unit), TANK, "the old ones work until the end")
	_run(w, 700, func(): return _job(w, unit).is_empty())
	check_eq(unit.design13.paid, D.price("mbt", want), "its card holds the price of all it carries")
	check_eq(_refit_book(w), {"credits": -200, "salvage": -80, "ore": -30}, "nothing came back")
	check_eq(w.preview_command(_refit(e, unit, want)), "The Main Battle Tank already has these packages.", "again")
	_start(w, e, unit, {})
	check_eq(_job(w, unit).ticks, (200 + 240 + 240) / 4, "back to standard")
	_run(w, 300, func(): return _job(w, unit).is_empty())
	check(not unit.has("design13") and not unit.has("d13mv"), "a plain tank")
	check_eq(int(w.sys_state.design13.n_sight), 0, "no mast is counted")
	check_eq(_refit_book(w).credits, -200, "costs only time")
	_clean()


func test_a_saved_design_is_copied_into_the_job() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "mbt")
	w.step()
	var did := _design(w, "Bastion", "mbt", TANK)
	var cmd := {"type": "retrofit13_order", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(unit.id), "design_id": did}
	_ok(w, cmd, "refit by design")
	_run(w, 100)
	_do(w, {"type": "design13_save", "issuer": 0, "name": "Bastion", "base": "mbt", "packs": {"drive": "engine"}, "design_id": did})
	_run(w, 50)
	_do(w, {"type": "design13_delete", "issuer": 0, "design_id": did})
	_run(w, 600, func(): return _job(w, unit).is_empty())
	check_eq([D.packs_of(unit), unit.design13.name, unit.design13.id], [TANK, "Bastion", did], "what was ordered and paid is what it gets")
	_clean()


# ================================================================ pauses
func test_a_stopped_workshop_keeps_progress_and_price() -> void:
	for full in [false, true]:
		var w := _shop_world()
		var e := _shop(w, full)
		var floor: Dictionary = e.understrike_floors[0]
		var unit := _park(w, e, "mbt")
		_run(w, 5)
		_start(w, e, unit)
		_run(w, 40)
		var use := int(w.factions[0].power_use)
		var stops := [
			["raid", "No repairs: this floor is not secure", func(): _raid(w, floor), func(): floor.erase("raid")],
			["held", "No repairs: this floor is not secure", func(): floor.occupied_by = 1, func(): floor.erase("occupied_by")],
			["repairs", "No repairs: this floor is not secure", func(): floor.repair_ticks = 100000, func(): floor.erase("repair_ticks")],
			["power", "No repairs: the bunker has no power", func(): e.understrike_floors[1].room.enabled = false, func(): e.understrike_floors[1].room.enabled = true],
			["off", "No repairs: the Workshop is switched off", func(): floor.room.off13 = true, func(): floor.room.erase("off13")],
			["fit-out", "No repairs: the Workshop is being fitted out", func(): floor.room.up13 = {"type": "workshop", "phase": "fit", "ticks": 100, "total": 200, "paid": {}, "owner": 1, "reason": ""},
				func(): floor.room.erase("up13")],
			["hold", "The Main Battle Tank is on Hold: take it off Hold first.", func(): unit.uorder = {"type": "hold"}, func(): unit.erase("uorder")],
		]
		var paid := _refit_book(w)
		for s in stops:
			if s[0] == "power":
				w.factions[0].power_use = 100000
			var left := int(_job(w, unit).left)
			(s[2] as Callable).call()
			var evs: Array = []
			for i in 30:
				if s[0] == "power":
					w.factions[0].power_use = 100000
				w.step()
				evs.append_array(w.events)
			check_eq([int(_job(w, unit).get("left", -1)), String(_job(w, unit).get("why", ""))], [left, s[1]], "%s: stands still and says why" % s[0])
			check_eq(evs.filter(func(ev): return ev.type == "Retrofit13Paused").map(func(ev): return ev.why), [s[1]], "%s: told once" % s[0])
			check(unit.has("refit13"), "%s: still in its bay" % s[0])
			(s[3] as Callable).call()
			w.factions[0].power_use = use
			_run(w, 6)
			check(int(_job(w, unit).left) < left and String(_job(w, unit).why) == "", "%s: goes on (%s)" % [s[0], _job(w, unit).get("why")])
		check_eq(_refit_book(w), paid, "never paid a second time")
		_run(w, 400, func(): return _job(w, unit).is_empty())
		check_eq(D.packs_of(unit), PLATES, "finished in the end")
		check_eq(_refit_book(w), {"credits": -140, "salvage": -60, "ore": -30}, "one price")
		_clean()


func test_a_waiting_job_says_what_is_missing_and_holds_no_money() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	w.step()
	w.factions[0].stock.ore = 10
	_order(w, e, a)
	_order(w, e, b, {"armour": "slat"})   # no ore
	_run(w, 25)
	check_eq(_job(w, a).why, "Need 20 more ore.", "it says what is missing")
	check(_at_work(w, b), "one that can be paid does not wait behind it")
	check_eq(_refit_book(w).ore, 0, "waiting costs nothing")
	w.factions[0].stock.ore = 500
	_run(w, 400, func(): return _at_work(w, a))
	check(_at_work(w, a), "it starts when the ore is there")
	_clean()


func test_the_bunkers_own_stock_pays_first() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "mbt")
	w.factions[0].stock.ore = 500   # there is ore on the surface too: the bunker's own goes first all the same
	_fill(w, e, "ore", 100)
	w.step()
	_start(w, e, unit)
	check_eq(Stock13.stock_of(w, e, "ore"), 70, "thirty of its own ore")
	check_eq(Stock13.surface_pool(w, 0, "ore"), 500, "none from the surface")
	_run(w, 100)
	_ok(w, _cancel(e, unit), "cancel")
	check(Stock13.stock_of(w, e, "ore") > 70 and Stock13.stock_of(w, e, "ore") < 100, "the unused share returns to it: %d" % Stock13.stock_of(w, e, "ore"))
	_clean()


# ================================================================ cancel
func test_cancel_gives_back_the_unused_share() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "mbt")
	w.step()
	_start(w, e, unit, TANK)
	_run(w, 600, func(): return int(_job(w, unit).left) <= 324)
	check_eq([int(_job(w, unit).left), int(_job(w, unit).ticks)], [324, 540], "at forty percent")
	check_eq(R.job_of(w, int(unit.id)).percent, 40, "the card says so")
	var said: Dictionary = R.job_of(w, int(unit.id)).refund
	var evs := do_cmd(w, 0, _cancel(e, unit))
	check_eq(_sum(evs, "Retrofit13Cancelled", "refund"), {"credits": 156, "salvage": 60, "ore": 30}, "sixty percent")
	check_eq(said, {"credits": 156, "salvage": 60, "ore": 30}, "as it was shown")
	check(not unit.has("design13") and not unit.has("refit13") and not w.sys_state.has("retrofit13"), "the vehicle is as before")
	check_eq(w.preview_command(_cancel(e, unit)), "That vehicle is not being refitted.", "only once")
	_clean()


func test_cancelling_a_hundred_times_never_gains() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "mbt")
	w.step()
	var before := _refit_book(w)
	for i in 100:
		_order(w, e, unit, {"armour": "plates"})
		_run(w, 11 + i % 7)
		check_eq(_do(w, _cancel(e, unit)), "", "cancel %d" % i)
		var now := _refit_book(w)
		check(now.credits <= before.credits and now.salvage <= before.salvage and now.ore <= before.ore, "round %d never gains: %s after %s" % [i, now, before])
		before = now
	check(int(before.credits) < 0 and int(before.ore) < 0, "and work that was done is paid: %s" % before)
	_clean()


func test_rounding_is_down() -> void:
	check_eq(R.refund_of({"paid": {"credits": 140, "salvage": 60, "ore": 30}, "left": 299, "ticks": 300}), {"credits": 139, "salvage": 59, "ore": 29}, "one tick of work")
	check_eq(R.refund_of({"paid": {"credits": 1}, "left": 1, "ticks": 2}), {}, "half a credit is none")


# ================================================================ a vehicle at work stays where it is
func test_no_order_takes_it_away() -> void:
	var w := _shop_world()
	var bs := _bunkers(w, 2)
	var e: Dictionary = bs[0]
	_link(w, bs[0], bs[1])
	var unit := _park(w, e, "a_apc")
	var other := _park(w, e, "ifv")
	_run(w, 3)
	_start(w, e, unit)
	var f0 := int(e.understrike_floors[0].id)
	var f1 := int(e.understrike_floors[1].id)
	var ids := [int(unit.id)]
	var where: Vector2 = unit.ufp
	var u := {"vehicle_id": ids[0]}
	for cmd in [
		_cmd("understrike_order", e, {"order": "move", "floor_id": f1, "bunker_unit_ids": ids, "target_x": 9.0, "target_y": 3.0}),
		_cmd("understrike_order", e, {"order": "move", "floor_id": f0, "bunker_unit_ids": [int(other.id)] + ids, "target_x": 9.0, "target_y": 6.0}),
		_cmd("understrike_order", e, {"order": "attack_move", "floor_id": f0, "bunker_unit_ids": ids, "target_x": 9.0, "target_y": 6.0}),
		_cmd("understrike_lift", e, u.merged({"floor_id": f0, "up": true})),
		_cmd("understrike_emerge_vehicle", e, u.merged({"floor_id": f0})),
		_cmd("network13_send_vehicle", e, u.merged({"to_bunker": int(bs[1].id)})),
		_cmd("network13_load_vehicle", e, u.merged({"carrier_id": int(other.id)})),
	]:
		var said := w.preview_command(cmd)
		if cmd.type == "understrike_emerge_vehicle":
			check(said != "", "%s is refused" % cmd.type)   # refused with the same words when it had an exit
		check(said.ends_with(HELD), "%s: %s" % [cmd.type, said])
		_do(w, cmd)
	_run(w, 60)
	check(_at_work(w, unit) and unit.ufp == where and Floor11.floor_of(e, unit) == e.understrike_floors[0], "it has not moved")
	check_eq(w.preview_command(_cmd("understrike_order", e, {"order": "stop", "bunker_unit_ids": ids})), "", "Stop is harmless")
	check_eq(w.preview_command(_cmd("understrike_order", e, {"order": "hold", "bunker_unit_ids": ids})), "", "so is Hold")
	_ok(w, _cancel(e, unit), "cancel")
	check_eq(w.preview_command(_cmd("network13_send_vehicle", e, u.merged({"to_bunker": int(bs[1].id)}))), "", "free afterwards")
	_clean()


## Raise All takes the others; with nobody else there it says why.
func test_raise_all_leaves_it_in_its_bay() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "ifv")
	w.step()
	_start(w, e, unit)
	var up := _cmd("understrike_lift", e, {"floor_id": int(e.understrike_floors[0].id), "up": true})
	check(w.preview_command(up).ends_with(HELD), "alone: %s" % w.preview_command(up))
	var other := _park(w, e, "a_recon_car")
	w.step()
	_ok(w, up, "Raise All")
	_run(w, 200, func(): return w.entities.has(int(other.id)))
	check(w.entities.has(int(other.id)) and _at_work(w, unit), "the other one went up")
	_clean()


## The lock itself: with it gone the order goes through (Command13.held_error asks Retrofit13.held_error first).
func test_the_lock_is_asked_by_every_bunker_order() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "a_mb_striker")
	_run(w, 3)
	var up := _cmd("understrike_lift", e, {"floor_id": int(e.understrike_floors[0].id), "up": true, "vehicle_id": int(unit.id)})
	var bore := _cmd("understrike_bore_exit", e, {"floor_id": int(e.understrike_floors[0].id), "vehicle_id": int(unit.id)})
	check_eq([Command13.held_error(w, e, up), Command13.held_error(w, e, bore)], ["", ""], "nothing holds it before")
	_order(w, e, unit, {"drive": "engine"})
	check_eq(Command13.held_error(w, e, up), "", "nor while it waits")
	_run(w, 40, func(): return _at_work(w, unit))
	for cmd in [up, bore]:
		check_eq(Command13.held_error(w, e, cmd), "The %s %s" % [Content.unit("a_mb_striker").name, HELD], "%s is held" % cmd.type)
		check(w.preview_command(cmd).ends_with(HELD), "%s in the match: %s" % [cmd.type, w.preview_command(cmd)])
	check_eq(Command13.held_error(w, e, _cmd("understrike_service", e, {"vehicle_id": int(unit.id)})), "", "an order that leaves it there passes")
	check(Understrike._exit_borer(w, e.understrike_floors[0]).is_empty(), "nor does it bore an exit when none is named")


## The traffic rule, the lift's guests, the fit-out and the full Workshop's line leave it alone.
func test_nothing_pushes_it_aside() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var floor: Dictionary = e.understrike_floors[0]
	var unit := _park(w, e, "ifv")
	w.step()
	_start(w, e, unit)
	check(Network13.busy(w, int(unit.id)) and Network13.Jam13._fixed(w, e, unit), "fixed for Jam13")
	Trips13._park_order(int(floor.id), unit, Vector2(12.5, 2.6))
	check(not unit.has("uorder"), "no park order is written")
	check_eq(F._move_off(w, e, floor), -1, "the fit-out does not send it off")
	check(not unit.has("uorder"), "and gave no order")
	check_eq(F._move_words(w, e, floor.vehicles), "Waiting: the %s is being refitted on this floor." % Content.unit("ifv").name, "it waits for it, in words")
	var side := 1.0 if (unit.ufp as Vector2).x < 8.0 else -1.0
	floor.raiders = [{"pos": (unit.ufp as Vector2) + Vector2(side * (Floor11.ENGAGE + 1.5 + Floor11.SIGHT) * 0.5, 0.0), "id": 1}]
	var at: Vector2 = unit.ufp
	for i in 5:
		Floor11._tick_unit(w, e, unit)
	check_eq(unit.ufp, at, "it does not drive at raiders either")
	unit.erase("refit13")
	for i in 5:
		Floor11._tick_unit(w, e, unit)
	check(unit.ufp != at, "as it would without its mark")
	unit.refit13 = true
	floor.erase("raiders")


## A damaged vehicle at work in the small Workshop is also in the line of a full one below: it is not fetched away, and the next one is.
func test_the_repair_line_passes_it_by() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var full: Dictionary = Understrike._new_floor(w, e, 4, "stone")
	full.room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0, "full13": "workshop"}
	e.understrike_floors.append(full)
	var unit := _park(w, e, "ifv")
	var next := _park(w, e, "a_apc", 1)
	_run(w, 3)
	_start(w, e, unit)
	for v in [unit, next]:
		v.hp = 100.0
		F.queue_repair(w, e, full, v)
	_run(w, 5)
	check(not unit.has("uorder") and _at_work(w, unit), "it stays")
	check_eq(int(next.get("uorder", {}).get("floor_id", -1)), int(full.id), "the one behind it goes")
	var hp := float(unit.hp)
	_run(w, 20)
	check_eq(float(unit.hp), hp, "no repair and refit at the same time")
	check_eq(Understrike.repair_why(w, e, e.understrike_floors[0], unit), "No repairs: this vehicle is being refitted", "and it says so")
	_ok(w, _cancel(e, unit), "cancel")
	_run(w, 10)
	check(float(unit.hp) > hp or unit.has("uorder"), "repairs go on")
	_clean()


## The small Workshop becomes a full one while a refit runs: the fit-out waits for it, then the waiting one is done in the new bays.
func test_an_upgrade_waits_for_the_refit() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var floor: Dictionary = e.understrike_floors[0]
	var a := _park(w, e, "ifv")
	var b := _park(w, e, "a_apc")
	_run(w, 3)
	_start(w, e, a, TANK if D.table_error("ifv", TANK) == "" else PLATES)
	_order(w, e, b)
	floor.room.up13 = {"type": "workshop", "phase": "dig", "ticks": 5, "total": 200, "paid": {}, "owner": 0, "reason": ""}
	_run(w, 60)
	check(_at_work(w, a) and String(floor.room.up13.reason).contains("is being refitted"), "waits: %s" % floor.room.up13.reason)
	_run(w, 12000, func(): return _job(w, a).is_empty() and _job(w, b).is_empty())
	check(floor.room.has("full13") and D.packs_of(b) == PLATES, "both are done: %s" % _job(w, b))
	_clean()


# ================================================================ size
func test_the_new_size_counts_for_carrier_and_train() -> void:
	var w := _shop_world()
	var bs := _bunkers(w, 2)
	_link(w, bs[0], bs[1])
	_station(w, bs[0])
	_station(w, bs[1])
	_train(w, bs[0], MOTORAIL)
	var carrier := _park(w, bs[0], "a_g13_carrier")
	var unit := _park(w, bs[0], "a_apc")
	_run(w, 3)
	var load := _cmd("network13_load_vehicle", bs[0], {"carrier_id": int(carrier.id), "vehicle_id": int(unit.id)})
	check_eq(w.preview_command(load), "", "a plain APC rides the carrier")
	D.fit(w, unit, PLATES, "", -1, {})
	check_eq(w.preview_command(load), "%s does not fit on the carrier with its packages." % Trips13._unit_name(unit), "with plates it is too wide")
	check_eq(Trains13.vehicle_error(w, 0, int(bs[0].id), int(bs[1].id), unit), "", "the train takes it")
	check_eq(w.preview_command(_cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(unit.id), "to_bunker": int(bs[1].id)})), "", "and it can drive through the link")
	D.fit(w, unit, {}, "", -1, {})
	unit.def = "mbt"
	check_eq(Trains13.vehicle_error(w, 0, int(bs[0].id), int(bs[1].id), unit), "", "a plain main battle tank goes by rail")
	D.fit(w, unit, PLATES, "", -1, {})
	var said := Trains13.vehicle_error(w, 0, int(bs[0].id), int(bs[1].id), unit)
	check(said.ends_with("m wide: a train takes 4.0 m.") and said.contains("4.2"), "with plates it does not: %s" % said)
	var send := _cmd("network13_send_vehicle", bs[0], {"vehicle_id": int(unit.id), "to_bunker": int(bs[1].id), "by": "rail"})
	check_eq(w.preview_command(send), said, "refused before the trip")
	check_eq(C4.gauge_error("x", {"x": Vector3(7.0, 4.04, 3.0)}, "Truck"), "The Truck is 4.04 m wide: a train takes 4.0 m.", "never 'is 4.0, takes 4.0'")


# ================================================================ refusals
func test_refusals_in_words() -> void:
	var w := _shop_world()
	var bs := _bunkers(w, 2)
	var e: Dictionary = bs[0]
	_link(w, bs[0], bs[1])
	var unit := _park(w, e, "mbt")
	_run(w, 3)
	var ids := {"id": int(unit.id)}
	check_eq(w.preview_command(_refit(e, {"id": 99999}, PLATES)), "Choose a vehicle in this bunker.", "nobody")
	check_eq(w.preview_command(_refit(bs[1], unit, PLATES)), "Choose a vehicle in this bunker.", "in another bunker")
	var soldier: Dictionary = Understrike.bunked_infantry(e)[0]
	check_eq(w.preview_command(_refit(e, soldier, PLATES)), "Choose a vehicle in this bunker.", "a soldier")
	check_eq(w.preview_command(_refit(e, ids, {"front": "plates"})), "The Armour Plates does not fit the Main Battle Tank.", "wrong place")
	check_eq(w.preview_command(_refit(e, ids, {"branch": "ram_prow"})), "The Main Battle Tank has no branch place.", "no such place")
	check_eq(w.preview_command(_refit(e, ids, {})), "The Main Battle Tank already has these packages.", "standard already")
	check_eq(w.preview_command(_refit(e, ids, PLATES).merged({"design_id": 1})), "Choose a design or packages, not both.", "a design and packages")
	var none := _refit(e, ids, PLATES)
	none.erase("packs")
	check_eq(w.preview_command(none), BAD, "neither")
	check_eq(w.preview_command(none.merged({"design_id": 7})), "That design is gone.", "no such design")
	var did := _design(w, "Runner", "ifv", {"drive": "engine"})
	check_eq(w.preview_command(none.merged({"design_id": did})), "This design is for the %s." % Content.unit("ifv").name, "for another base")
	for v in [1.0, "1", null, [1], true]:
		check_eq(w.preview_command(_refit(e, unit, PLATES).merged({"vehicle_id": v}, true)), BAD, "vehicle_id %s" % var_to_str(v))
		if v is not Dictionary:
			check_eq(w.preview_command(_refit(e, unit, PLATES).merged({"packs": v}, true)), BAD, "packs %s" % var_to_str(v))
	check_eq(w.preview_command(_cancel(e, unit)), "That vehicle is not being refitted.", "nothing to cancel")
	var room: Dictionary = e.understrike_floors[0].room
	e.understrike_floors[0].erase("room")
	check_eq(w.preview_command(_refit(e, unit, PLATES)), "This bunker has no Workshop.", "no Workshop")
	e.understrike_floors[0].room = room
	unit[Command13.FLAG] = true
	check_eq(w.preview_command(_refit(e, unit, PLATES)), "The Main Battle Tank is in the reaction force: take it off first.", "reaction force")
	unit.erase(Command13.FLAG)
	e.understrike_floors[2].boring = {"borer": int(unit.id), "ticks": 100, "cell": e.cell}
	check_eq(w.preview_command(_refit(e, unit, PLATES)), "The Main Battle Tank is boring.", "boring")
	e.understrike_floors[2].erase("boring")
	_order(w, e, unit)
	check_eq(w.preview_command(_refit(e, unit, TANK)), "The Main Battle Tank is already being refitted.", "twice")
	check_eq(w.preview_command(_cancel(bs[1], unit)), "That vehicle is not being refitted.", "cancelled from the wrong bunker")
	_ok(w, _cancel(e, unit), "cancel")
	_ok(w, _cmd("network13_send_vehicle", e, {"vehicle_id": int(unit.id), "to_bunker": int(bs[1].id)}), "send it off")
	check_eq(w.preview_command(_refit(e, unit, PLATES)), "The Main Battle Tank is on a trip.", "on a trip")
	var other := _refit(e, unit, PLATES)
	other.issuer = 1
	check(w.preview_command(other) != "" and _do(w, other) != "", "another side")
	w.factions[0].faction_def = "machine"
	check_eq(w.preview_command(_refit(e, unit, PLATES)), "Only Modern Human sides can do this.", "another faction")
	check_eq(R.offer(w, 0, int(e.id), int(unit.id), PLATES), {}, "nor does it see an offer")
	check_eq(R.page(w, int(e.id), int(e.understrike_floors[0].id)), {}, "or a page")


## Joining the reaction force, a trip or a train while waiting: the job waits with that reason and ends when the vehicle has left.
func test_a_waiting_vehicle_is_free_to_go() -> void:
	var w := _shop_world()
	var bs := _bunkers(w, 2)
	var e: Dictionary = bs[0]
	_link(w, bs[0], bs[1])
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	_run(w, 3)
	_start(w, e, a, TANK)
	_order(w, e, b)
	_ok(w, _cmd("network13_send_vehicle", e, {"vehicle_id": int(b.id), "to_bunker": int(bs[1].id)}), "the waiting one is sent away")
	_run(w, 11)
	check_eq(_job(w, b).get("why", ""), "The %s is on a trip." % Content.unit("ifv").name, "why it waits")
	var evs := _run(w, 3000, func(): return _job(w, b).is_empty())
	check(_types(evs).has("Cancelled") or _types(evs).has("Done"), "the job ends: %s" % [_types(evs)])
	check_eq(_refit_book(w).credits, -260, "and cost nothing")
	_clean()


# ================================================================ losses
## B-303: an order of the player ends a vehicle's wait for a parking spot, so nothing parks it elsewhere while it waits for its refit.
func test_an_order_ends_the_wait_for_a_spot() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var unit := _park(w, e, "ifv", 1)
	w.step()
	for cmd in [_refit(e, unit, PLATES), _cancel(e, unit)]:
		unit[Trips13.PARK_WHY] = "Waiting: test."
		check_eq(R.validate(w, cmd, e), "", "%s is allowed" % cmd.type)
		R.apply(w, cmd, e)
		check(not unit.has(Trips13.PARK_WHY), "%s ends the wait" % cmd.type)
	check(not w.sys_state.has("retrofit13"), "ordered and cancelled")
	_clean()


func test_bunker_destroyed() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	w.step()
	_start(w, e, a)
	_order(w, e, b)
	w.destroy(int(e.id), "test", 1)
	check(not w.sys_state.has("retrofit13") and w.events.any(func(ev): return ev.type == "Retrofit13Lost"), "its jobs end in the same moment")
	var evs: Array = w.events.duplicate()
	evs.append_array(_run(w, 30))
	check(not w.sys_state.has("retrofit13"), "no job is left")
	check_eq(_refit_book(w).credits, -140, "the price is lost")
	check_eq(int(w.sys_state.design13.n_sight), 0, "nothing was fitted")
	check(not w.entities.has(int(a.id)) and not w.entities.has(int(b.id)), "the vehicles went with it")
	_clean()


func test_bunker_captured() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	var done := _park(w, e, "ifv")
	w.step()
	_start(w, e, done)
	_run(w, 400, func(): return _job(w, done).is_empty())
	_start(w, e, a)
	check(w.sys_state.retrofit13.guests.has(int(done.id)), "fixture: a finished one still stands in the Workshop")
	var before: int = _refit_book(w).credits
	e.owner = 1
	var evs: Array = []
	for i in 40:
		w.step()
		evs.append_array(w.events)
	check(not w.sys_state.has("retrofit13") and not a.has("refit13") and not a.has("design13"), "the job is dropped, the vehicle as before; the finished one is nobody's guest")
	check_eq(_sum(evs, "Retrofit13Lost", "paid").credits, 140, "and the loss is named")
	check_eq(evs.filter(func(ev): return ev.type == "Retrofit13Lost")[0].owners, [0], "to the side that paid")
	check_eq(_refit_book(w).credits, before, "nothing comes back")
	check_eq(D.packs_of(done), PLATES, "what was finished stays on")


func test_vehicle_destroyed_at_work() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	w.step()
	_start(w, e, a)
	_order(w, e, b)
	e.understrike_floors[0].vehicles.erase(a)
	var evs := _run(w, 25)
	check_eq(_sum(evs, "Retrofit13Lost", "paid"), {"credits": 140, "salvage": 60, "ore": 30}, "its price is lost and named")
	check(_at_work(w, b), "the next one starts")
	_clean()


func test_workshop_removed() -> void:
	for gone in ["room", "floor"]:
		var w := _shop_world()
		var e := _shop(w)
		var a := _park(w, e, "mbt")
		w.step()
		_start(w, e, a)
		_run(w, 600, func(): return int(_job(w, a).left) == 150)
		if gone == "room":
			e.understrike_floors[0].erase("room")
		else:
			e.understrike_floors[1].vehicles.append(a)
			e.understrike_floors.remove_at(0)
		var evs: Array = []
		for i in 3:
			w.step()
			evs.append_array(w.events)
		check_eq(_sum(evs, "Retrofit13Cancelled", "refund"), {"credits": 70, "salvage": 30, "ore": 15}, "%s gone: the unused half returns" % gone)
		check(not a.has("refit13") and not w.sys_state.has("retrofit13"), "%s gone: the vehicle is free" % gone)


func test_the_audit_sees_what_is_wrong() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	var b := _park(w, e, "ifv")
	w.step()
	_start(w, e, a)
	_order(w, e, b)
	check_eq(R.audit(w), [], "clean")
	var good := var_to_str(w.sys_state.retrofit13)
	for wrong in [
		func(): a.erase("refit13"), func(): b.refit13 = true, func(): _job(w, a).paid = {}, func(): _job(w, b).paid = {"ore": 1},
		func(): _job(w, a).left = 0, func(): _job(w, b).left = 7, func(): _job(w, b).n = _job(w, a).n, func(): _job(w, a).floor = 1,
	]:
		(wrong as Callable).call()
		check(not R.audit(w).is_empty(), "a planted fault is seen")
		w.sys_state.retrofit13 = str_to_var(good)
		a.refit13 = true
		b.erase("refit13")
	w.sys_state.retrofit13.jobs.clear()
	check(not R.audit(w).is_empty(), "a mark without a job")


# ================================================================ saves, off, reading
func _roundtrip(w: SimWorld, label: String, ticks: int) -> void:
	var path := "user://retrofit13-%s.sav" % label.replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(ticks)
	twin.run_ticks(ticks)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash %d ticks on" % [label, ticks])
	check_eq(Network13.count_check(loaded), [], "%s: the books balance" % label)


func test_saves_in_every_state() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var b := _factory(w)
	var did := _design(w, "Bastion", "mbt", TANK)
	_do(w, {"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": "mbt", "design_id": did})
	var a := _park(w, e, "mbt")
	var c := _park(w, e, "ifv", 1)
	var d := _park(w, e, "a_apc", 1)
	_run(w, 3)
	_ok(w, {"type": "retrofit13_order", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(a.id), "design_id": did}, "by design")
	_order(w, e, c)
	_order(w, e, d)
	_roundtrip(w, "waiting", 2000)
	_run(w, 40, func(): return _at_work(w, a))
	_run(w, 33)
	check(_at_work(w, a), "at work")
	_roundtrip(w, "working", 2000)
	_raid(w, e.understrike_floors[0])
	_run(w, 15)
	_roundtrip(w, "paused", 300)
	e.understrike_floors[0].erase("raid")
	_run(w, 700, func(): return w.sys_state.retrofit13.has("guests"))
	check(D.packs_of(a) == TANK, "done")
	_run(w, 3000, func(): return D.packs_of(c) == PLATES)
	check(w.sys_state.get("retrofit13", {}).has("guests"), "a guest is noted")
	_roundtrip(w, "guests", 2000)
	_clean()


func test_saves_in_the_full_workshop() -> void:
	var w := _shop_world()
	var e := _shop(w, true)
	var units: Array = []
	for i in 4:
		units.append(_park(w, e, ["mbt", "ifv", "a_apc", "a_old_tank"][i]))
	units.append(_park(w, e, "a_recon_car", 1))
	_run(w, 5)
	for i in units.size():
		_order(w, e, units[i], {"drive": "engine"} if i % 2 == 0 else PLATES)
	_run(w, 57)
	_roundtrip(w, "full", 2000)
	_clean()


func test_off_writes_nothing() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	var unit := _park(w, e, "mbt")
	w.step()
	check(_do(w, _refit(e, unit, PLATES)) != "" and _do(w, _cancel(e, unit)) != "", "both orders are refused")
	_run(w, 100)
	check(not w.sys_state.has("retrofit13") and not unit.has("refit13"), "no key")
	check_eq([R.page(w, int(e.id), int(e.understrike_floors[0].id)), R.job_of(w, int(unit.id)), R.offer(w, 0, int(e.id), int(unit.id), PLATES)], [{}, {}, {}], "nothing to read")


func test_reading_changes_nothing() -> void:
	var w := _shop_world()
	var e := _shop(w)
	var a := _park(w, e, "mbt")
	w.step()
	_start(w, e, a, TANK)
	var before := w.state_hash()
	var page := R.page(w, int(e.id), int(e.understrike_floors[0].id))
	check_eq([page.jobs[0].vehicle, page.jobs[0].words], ["Main Battle Tank", ["Armour Plates", "Sensor Mast"]], "the card")
	page.jobs[0].packs.clear()
	R.job_of(w, int(a.id)).paid.clear()
	R.offer(w, 0, int(e.id), int(a.id), PLATES).cost.clear()
	check_eq(w.state_hash(), before, "a copy every time")
	check_eq(R.page(w, int(e.id), int(e.understrike_floors[0].id), 1), {}, "the other side sees nothing")


# ================================================================ random play
## Random orders, raids, power cuts and switches in a bunker with both Workshops: the money of the refits equals what the events say, every vehicle is there
## once, and when the player stops, every job comes to its end.
func _random(seed: int) -> void:
	var w := _shop_world({"seed": seed})
	var bs := _bunkers(w, 2)
	var e: Dictionary = bs[0]
	_link(w, bs[0], bs[1])
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0, "full13": "workshop"}
	e.understrike_floors.append(Understrike._new_floor(w, e, 4, "stone"))
	var units: Array = []
	for p in [["mbt", 0], ["ifv", 1], ["a_apc", 1], ["a_mb_leviathan", 2], ["a_recon_car", 2], ["a_old_tank", 3]]:
		units.append(_park(w, e, p[0], p[1]))
	_run(w, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919
	var evs: Array = []
	var done := 0
	for step in 220:
		var unit: Dictionary = units[rng.randi() % units.size()]
		var offered := D.offered(w, 0, String(unit.def))
		var packs := {}
		for slot in offered:
			if not offered[slot].is_empty() and rng.randf() < 0.5:
				packs[slot] = offered[slot][rng.randi() % offered[slot].size()]
		var floor: Dictionary = e.understrike_floors[[0, 2][rng.randi() % 2]]
		var cmd := {}
		match rng.randi() % 9:
			0, 1, 2, 3: cmd = _refit(e, unit, packs)
			4: cmd = _cancel(e, unit)
			5: cmd = _cmd("understrike_order", e, {"order": ["move", "stop", "hold"][rng.randi() % 3], "floor_id": int(e.understrike_floors[rng.randi() % 4].id),
				"bunker_unit_ids": [int(unit.id)], "target_x": 8.5 + rng.randi() % 5, "target_y": 3.0})
			6:
				if floor.has("raid"):
					floor.erase("raid")
				else:
					_raid(w, floor)
			7:
				if floor.room.has("off13"):
					floor.room.erase("off13")
				else:
					floor.room.off13 = true
			8: unit.hp = maxf(50.0, float(unit.hp) * 0.7)
		if not cmd.is_empty() and w.preview_command(cmd) == "":
			evs.append_array(do_cmd(w, 0, cmd))
		evs.append_array(_run(w, 1 + rng.randi() % 60))
	for f in e.understrike_floors:
		f.erase("raid")
		f.get("room", {}).erase("off13")
	for unit in units:
		if Trips13.on_hold(unit):
			unit.erase("uorder")
	for round in 12:
		evs.append_array(_run(w, 1500, func(): return w.sys_state.get("retrofit13", {}).get("jobs", {}).is_empty()))
		if w.sys_state.get("retrofit13", {}).get("jobs", {}).is_empty():
			break
		for unit in units:   # a vehicle the random orders parked in a Workshop, and that nobody refitted, is the player's: he moves it when the card says no bay is free
			var at := Floor11.floor_of(e, unit)
			if R._is_shop(at) and _job(w, unit).is_empty() and unit.get("uorder", {}).is_empty() and Trips13._lift_ok(unit):
				var to: Dictionary = e.understrike_floors[1 if F.fits(e.understrike_floors[1], 1, e) else 3]
				var spot := F.claim_spot(e, to, unit)
				if spot != Vector2.INF:
					evs.append_array(do_cmd(w, 0, _cmd("understrike_order", e, {"order": "move", "floor_id": int(to.id), "bunker_unit_ids": [int(unit.id)],
						"target_x": spot.x, "target_y": spot.y})))
					break
	var left: Dictionary = w.sys_state.get("retrofit13", {}).get("jobs", {})
	check(left.is_empty(), "seed %d: no job is stuck: %s" % [seed, left.values().map(func(j): return [j.id, j.phase, j.why])])
	var paid := _sum(evs, "Retrofit13Started", "paid")
	var back := _sum(evs, "Retrofit13Cancelled", "refund")
	var book := _refit_book(w)
	for k in paid:
		check_eq(int(book[k]), int(back[k]) - int(paid[k]), "seed %d: %s of the events and of the journal" % [seed, k])
	done = _types(evs).count("Done")
	check(done >= 5, "seed %d: refits were finished: %d" % [seed, done])
	for unit in units:
		check(not unit.has("refit13"), "seed %d: no mark is left" % seed)
	_clean()


func test_random_play_1() -> void:
	_random(1)


func test_random_play_2() -> void:
	_random(2)


func test_random_play_3() -> void:
	_random(3)


func test_random_play_4() -> void:
	_random(4)


func test_random_play_5() -> void:
	_random(5)
