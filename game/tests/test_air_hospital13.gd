extends "res://tests/air13d_base.gd"
## G13 slice 5 AIR-12: the hospital floor: triage, wards, medical stores, its three lifts, and what becomes of its patients when it is lost.


## Puts `n` wounded with `left` ticks of bleeding left straight into the hall.
func _bring(w: SimWorld, e: Dictionary, n: int, left: int) -> Array:
	var ids := _hurt(w, _spot(w, e, 6), n, left)
	for id in ids:
		var u: Dictionary = w.entities[id]
		u.left13 = left
		w.entities.erase(id)
		w.sys_state.medical.wounded.erase(id)
		Hospital13.admit(w, _hosp(w, e), u)
	return ids


func _ward(w: SimWorld, e: Dictionary, id: int) -> String:
	return String(_hosp(w, e).pats.get(id, {}).get("ward", "-"))


func test_triage_and_the_way_through() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	H.doses = 40
	H.want = 0
	var red: int = _bring(w, e, 1, 100)[0]
	var yellow: int = _bring(w, e, 1, 500)[0]
	var green: int = _bring(w, e, 1, 900)[0]
	check_eq([H.pats[red].tag, H.pats[yellow].tag, H.pats[green].tag], ["red", "yellow", "green"], "by the time they had left")
	_go(w, 21)
	check_eq([_ward(w, e, red), _ward(w, e, yellow), _ward(w, e, green)], ["theatre", "ward", "ward"], "each to his ward")
	check_eq(int(H.doses), 40 - 3 - 1 - 1, "medical stores used")
	var way := {}
	var done := {}
	for i in 1300:
		_go(w, 1)
		way[_ward(w, e, red)] = true
		for id in [red, yellow, green]:
			if _reserve(e, [id]).size() == 1 and not done.has(id):
				done[id] = w.tick
	check_eq(way.keys(), ["theatre", "icu", "ward", "-"], "theatre, intensive care, recovery, out")
	check(done.size() == 3 and done[green] < done[yellow] and done[yellow] < done[red], "the lighter the sooner")
	check_eq(int(H.doses), 40 - 3 - 2 - 1 - 1 - 1, "every stage takes its stores")


func test_beds_and_who_goes_first() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	H.doses = 100
	H.want = 0
	var ids := _bring(w, e, 4, 100)
	_go(w, 21)
	check_eq(ids.filter(func(id): return _ward(w, e, id) == "theatre").size(), 3, "three theatres")
	check_eq(_ward(w, e, ids[3]), "hall", "the fourth waits")
	check_eq(String(H.pats[ids[3]].why), "No bed is free.", "and why")
	var light := _bring(w, e, 1, 500)
	_go(w, 21)
	check_eq(_ward(w, e, light[0]), "ward", "a lighter case passes him: his ward is free")
	check(_reserve(e, ids + light).is_empty(), "nobody is out yet")
	_go(w, 1700)
	check_eq(_reserve(e, ids + light).size(), 5, "all healed in the end")


func test_stores_run_out_and_come_from_the_bunkers_stock() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	H.doses = 0
	H.want = 0
	var ids := _bring(w, e, 1, 500)
	_go(w, 200)
	check_eq(_ward(w, e, ids[0]), "hall", "he waits")
	check_eq(String(H.why), "Not enough medical stores.", "and the floor says why")
	_ok(w, _air(e, "air_medstock", {"amount": 8}), "keep eight")
	var seen := false
	var paid := 0
	for i in 400:
		var before := int(w.factions[0].credits)
		_go(w, 1)
		paid = maxi(paid, before - int(w.factions[0].credits))
		seen = seen or H.lift.what == "stores" and H.lift.state == "ride"
		if int(H.doses) > 0 or _ward(w, e, ids[0]) == "ward":
			break
	check(seen, "a crate came down the medical lift")
	check(paid >= 30, "paid from the stock")
	_go(w, 25)
	check_eq(_ward(w, e, ids[0]), "ward", "now he is treated")
	_go(w, 300)
	check(int(H.doses) <= 8, "no more than it is told to keep")
	check(w.preview_command(_air(e, "air_medstock", {"amount": 9999})) != "", "the shelves have an end")


func test_its_own_lift() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var H := _hosp(w, e)
	var ids := _hurt(w, _spot(w, e, 8), 6)
	var c := _seraph(w, e)
	_care(w, ids, 1500, func(): return H.cars[0].state == "ride")
	var rides := func(): return H.cars.map(func(x): return (x.units as Array).size())
	check_eq([rides.call(), Seraph13.patients(w, c).size()], [[4, 2], 0], "four stretchers in one casualty lift, two in the other: nobody waits aboard")
	check_eq(Hospital13.free_beds(H), 9, "their beds are kept")
	H.want = int(H.doses) + 8
	_care(w, ids, 10)
	check_eq([String(H.lift.what), rides.call()], ["stores", [4, 2]], "the services lift fetches its crate at the same time")
	_ok(w, _air(e, "air_medlift", {"on": false}), "all three stop")
	var held: Array = Hospital13.lifts(H).map(func(x): return [String(x.state), int(x.t)])
	_care(w, ids, 20)
	check_eq(Hospital13.lifts(H).map(func(x): return [String(x.state), int(x.t)]), held, "by one order")
	_ok(w, _air(e, "air_medlift", {"on": true}), "and go on")
	for name in C5.stores("lifts"):
		Stores13.damage_lift(w, int(e.id), name, 100000)
	Hospital13.damage_lift(w, int(e.id), 100000)
	check_eq(H.cars.map(func(x): return bool(x.down)) + [bool(H.lift.down)], [true, false, false], "one is damaged")
	check_eq(Hospital13.room_error(w, int(e.id)), "", "the other still runs")
	Hospital13.damage_lift(w, int(e.id), 100000)
	check_eq(H.cars.map(func(x): return bool(x.down)) + [bool(H.lift.down)], [true, true, false], "both")
	var stood: Array = H.cars.map(func(x): return [String(x.state), int(x.t)])
	_care(w, ids, 20)
	check_eq(H.cars.map(func(x): return [String(x.state), int(x.t)]), stood, "they do not go on")
	_care(w, ids, 100)
	check_eq(rides.call(), [4, 2], "they stand where they are, with those in them")
	check(H.lift.state != "idle" or int(H.doses) >= int(H.want), "the services lift goes its way")
	check_eq(Hospital13.room_error(w, int(e.id)), "Both casualty lifts are damaged: crews are repairing them.", "and it says so")
	var dead := _care(w, ids, 1500, func(): return Hospital13.units(w).size() == 6 and rides.call() == [0, 0])
	check_eq(dead, [], "nobody died")
	check(not bool(H.cars[0].down) and not bool(H.cars[1].down), "mended")
	check_eq(Hospital13.units(w).size() + _reserve(e, ids).size(), 6, "all six are down")


func test_mass_casualty_mode() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	H.doses = 100
	H.want = 0
	check_eq(Hospital13.beds(H), 15, "three, six and six")
	var ids := _bring(w, e, 15, 500)
	check_eq(Hospital13.room_error(w, int(e.id)), "The hospital floor is full.", "full")
	_ok(w, _air(e, "air_mass", {"on": true}), "mass-casualty mode")
	check_eq(Hospital13.free_beds(H), 6, "six more")
	_go(w, 25)
	check_eq(ids.filter(func(id): return _ward(w, e, id) == "ward").size(), 12, "twelve recovery beds")
	check_eq(Hospital13.stage_ticks(H, H.pats[ids[0]], "ward"), 375, "a quarter slower")
	check(w.preview_command(_air(e, "air_mass", {"on": true})) != "", "it stands already")
	check_eq(w.preview_command(_air(e, "air_mass", {"on": false})), "", "nine beds of 21 left over: it can be ended" if Hospital13.free_beds(H) >= 6 else "ended")
	_bring(w, e, 3, 500)
	check_eq(w.preview_command(_air(e, "air_mass", {"on": false})), "The extra beds are taken: they are folded away when they are free.", "not with 18 inside")


func test_patients_cost_supply_and_die_with_their_floor() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_go(w, 5)
	var pop := int(w.factions[0].pop)
	var ids := _bring(w, e, 4, 500)
	_go(w, 5)
	check_eq(int(w.factions[0].pop), pop + 4 * int(Content.unit("rifleman").get("pop", 1)), "patients are still the side's soldiers")
	check_eq(Network13.count_check(w), [], "counted")
	var H := _hosp(w, e)
	var riding: Dictionary = H.pats[ids[3]].unit
	H.pats.erase(ids[3])
	H.cars[1].merge({"state": "ride", "t": 30, "total": 40, "what": "stretchers", "units": [riding]}, true)
	w.destroy(int(e.id), "shot", 1)
	var dead := _care(w, ids, 2)
	check_eq(dead.size(), 4, "the bunker is lost and they with it, in their beds and in the lift, each counted once")
	check(Hospital13._floors(w).is_empty(), "no floor left behind")
	_go(w, 2)
	check_eq(int(w.factions[0].pop) < pop, true, "their supply is free")


func test_a_floor_torn_out() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var ids := _bring(w, e, 2, 500)
	e.understrike_floors[H7].erase("room")
	var dead := _care(w, ids, 25)
	check_eq(dead.size(), 2, "lost with it")
	check_eq(Hospital13.room_error(w, int(e.id)), "This bunker has no hospital floor.", "gone")


func test_a_captured_bunker_stands_still() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	var ids := _bring(w, e, 2, 500)
	_go(w, 25)
	var t := int(H.pats[ids[0]].t)
	e.owner = 1
	_go(w, 60)
	check_eq(int(H.pats[ids[0]].t), t, "nobody is treated")
	check(w.preview_command(_air(e, "air_mass", {"on": true}).merged({"issuer": 1}, true)) != "", "not for the new holder")
	check(w.preview_command(_air(e, "air_mass", {"on": true}).merged({"issuer": 0}, true)) != "", "nor for the old one")
	check(not Hospital13.serves(w, 0) and not Hospital13.serves(w, 1), "it serves nobody")
	e.owner = 0
	_go(w, 400)
	check_eq(_reserve(e, ids).size(), 2, "won back, it goes on")


func test_no_power_half_pace() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	var H := _hosp(w, e)
	H.doses = 40
	var ids := _bring(w, e, 1, 500)
	_go(w, 21)
	var t := int(H.pats[ids[0]].t)
	_go(w, 40)
	check_eq(t - int(H.pats[ids[0]].t), 40, "full pace")
	e.understrike_floors[1].room.enabled = false   # the bunker's own reactor, and every power plant outside
	for b in w.entities.values():
		if int(b.owner) == 0 and b.get("kind", "") == "building" and float(Content.building(String(b.def)).get("power", 0)) > 0:
			b.built = false
	_go(w, 2)
	if not check(not Understrike.bunker_has_power(w, e), "the power is out"):
		return
	t = int(H.pats[ids[0]].t)
	_go(w, 40)
	check_eq(t - int(H.pats[ids[0]].t), 20, "half pace")


func test_the_side_can_treat_its_wounded() -> void:
	var w := _air_world()
	var e := _full(w, [])
	check(not Medical.has_medical(w, 0), "no medics on this side")
	AirTube13.build_floor_now(w, e, e.understrike_floors[H7 - 1 if e.understrike_floors.size() < 7 else H7], "air_hospital")
	Hospital13._sync(w)
	w.step()
	check(Hospital13.serves(w, 0), "a hospital floor serves")
	check(not Hospital13.serves(w, 1), "its own side only")
	check(Medical.has_medical(w, 0), "so its soldiers are wounded, not dead")


func test_page() -> void:
	var w := _air_world()
	var e := _medics(w, 0)
	_bring(w, e, 2, 100)
	_go(w, 21)
	var before := w.state_hash()
	var page := Hospital13.page(w, int(e.id), 0)
	check_eq(int(page.wards.theatre.taken), 2, "two in theatre")
	check_eq((page.patients as Array).size(), 2, "listed")
	check_eq(int(page.beds), 15, "beds")
	check_eq(page.orders.mass, "", "the order can be given")
	check_eq(Hospital13.page(w, int(e.id), 1), {}, "nothing for the other side")
	check_eq(w.state_hash(), before, "reading changes nothing")
