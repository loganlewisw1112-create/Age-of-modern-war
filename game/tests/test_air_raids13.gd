extends "res://tests/air13d_base.gd"
## G13 slice 5 DEF-07: a side knows only the portals it has found, and what raiders do to the air wing once it has.

const AiController = preload("res://sim/ai/ai_controller.gd")
const AirRaids13 = preload("res://sim/systems/air_raids13.gd")


## Side 1 is this faction, played by the computer, and gives no orders of its own.
func _foe(w: SimWorld, faction: String) -> void:
	w.factions[1].faction_def = faction
	w.factions[1].stage = 10
	w.ai_state[1] = AiController.new_state(w, 1)
	w.ai_state[1].next_think_tick = 1 << 40


## `n` of them around `at`; they stand and take a lot.
func _raiders(w: SimWorld, at: Vector2, n: int, def := "rifleman") -> Array:
	var out: Array = []
	for i in n:
		var t: Dictionary = w.entities[w.spawn_unit(def, 1, at + Vector2(i * 0.6, 0.0))]
		t.stance = "hold"
		t.hp = 100000.0
		out.append(t)
	return out


## Just outside building `b`, `d` tiles from its rim, on the side away from the bunker.
func _beside(e: Dictionary, b: Dictionary, d: float) -> Vector2:
	var mid := Vector2(b.cell) + Vector2(b.size, b.size) / 2.0
	var dir := (mid - Vector2(e.pos)).normalized()
	dir = Vector2(signf(dir.x), 0.0) if absf(dir.x) > absf(dir.y) else Vector2(0.0, signf(dir.y))
	return mid + dir * (float(b.size) / 2.0 + d)


func _hold(e: Dictionary, floor: int, by := 1) -> Dictionary:
	var f: Dictionary = e.understrike_floors[floor]
	f.occupied_by = by
	f.occupation_strength = 3
	return f


func test_a_shut_portal_is_ground_to_the_other_side() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var tube := _tube(w, e)
	var cradle: Dictionary = w.entities[int(Basilisk13.ramp(w, _floor_id(e, Q)).portal)]
	var central: Dictionary = w.entities[int(tube.portal)]
	for b in [cradle, central]:
		w.entities[w.spawn_unit("recon", 1, _beside(e, b, 5.0))].stance = "hold"
	_go(w, 60)
	var mem: Dictionary = w.memory[1]
	check(not mem.has(int(cradle.id)) and not mem.has(int(central.id)), "they stand beside them and note nothing")
	check(AirRaids13.targets(w, 1, 0).all(func(t): return not int(t.id) in [int(cradle.id), int(central.id)]), "nor may they aim at them")
	_ok(w, _fly(_seraph(w, e), "move", {"target": _spot(w, e, 14)}), "it comes up")
	_until(w, 600, "the cradle portal opens before their eyes", func(): return AirTube13.found_by(w, 1, int(cradle.id)))
	_go(w, 40)
	check(w.memory[1].has(int(cradle.id)), "now it is in their memory")
	check(not w.memory[1].has(int(central.id)), "the other one is not: it stayed shut")
	check(AirRaids13.targets(w, 1, 0).any(func(t): return t.what == "cradle" and int(t.id) == int(cradle.id)), "and in their lists")


func test_who_watched_it_being_built_knows_it() -> void:
	for watched in [true, false]:
		var w := _air_world()
		var e := _full(w, [])
		AirTube13.build_floor_now(w, e, e.understrike_floors[Q], "air_seraph")
		var r := {}
		_until(w, 60, "it is begun", func(): return not Basilisk13.ramp(w, _floor_id(e, Q)).get("job", {}).is_empty())
		r = Basilisk13.ramp(w, _floor_id(e, Q))
		var spy := -1
		if watched:
			spy = w.spawn_unit("recon", 1, _beside(e, w.entities[int(r.job.site)], 5.0))
			w.entities[spy].stance = "hold"
			_go(w, 40)
			w.entities.erase(spy)
		_until(w, 1500, "it is built", func(): return int(r.portal) >= 0)
		_go(w, 20)
		check_eq(AirTube13.found_by(w, 1, int(r.portal)), watched, "watched %s" % watched)


func test_raiders_do_nothing_to_a_portal_they_do_not_know() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	var tube := _tube(w, e)
	var b: Dictionary = w.entities[int(tube.portal)]
	tube.guns.mode = "hold"
	var foes := _raiders(w, _beside(e, b, 3.6), 4)
	for t in foes:
		t.weapon_off = true
	_go(w, 260)
	check(not AirTube13.found_by(w, 1, int(e.id)), "nobody has found it")
	check(not tube.get("raid13", {}).has(int(tube.portal)), "no charge is set")
	AirTube13.mark_found(w, 1, int(e.id))
	_go(w, 25)
	check(tube.get("raid13", {}).has(int(tube.portal)), "once they know it they begin")
	var evs0 := _seen("AirSiteRaided")
	check(evs0 >= 1, "the owner is told")
	var hp := int(tube.sects[0])
	_go(w, 230)
	check(int(tube.sects[0]) < hp, "a charge goes down the tube")
	_until(w, 700, "they add up: nobody mends it under their eyes", func(): return int(tube.sects[0]) <= hp - 400)
	for t in foes:
		w.destroy(int(t.id), "test")
	_go(w, 25)
	check(not tube.has("raid13"), "gone when they are gone")
	_until(w, 900, "now it is mended", func(): return int(tube.sects[0]) == hp)


func test_two_raiders_are_too_few_and_their_owner_does_not_raid_himself() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	var tube := _tube(w, e)
	AirTube13.mark_found(w, 1, int(e.id))
	tube.guns.mode = "hold"   # under fire they would run
	_raiders(w, _beside(e, w.entities[int(tube.portal)], 3.0), 2)
	_go(w, 60)
	check(not tube.has("raid13"), "two do nothing")
	var at := _beside(e, w.entities[int(tube.portal)], 3.0)
	var down: Dictionary = _raiders(w, at + Vector2(-0.5, 0.0), 1)[0]
	down.wounded = true
	_go(w, 60)
	check(bool(down.get("wounded", false)) and not tube.has("raid13"), "nor do two and one who lies wounded")
	var third: Dictionary = _raiders(w, at + Vector2(0.3, 0.3), 1)[0]
	_go(w, 60)
	check(tube.has("raid13"), "three do")
	while (w.tick + int(e.id)) % AirRaids13.rule("scan") != 0:
		_go(w, 1)
	SimWorld.SimIndex.of(w, "unit")
	w.destroy(int(third.id), "test")   # he falls in the same tick in which they are counted
	AirRaids13.tick(w)
	check(not tube.has("raid13"), "one who has just fallen does not count")


func test_raiders_on_the_pad_stop_the_landings() -> void:
	var w := _air_world()
	_foe(w, "machine")
	var e := _medics(w, 1)
	var tube := _tube(w, e)
	check_eq(AirTube13.pad_error(w, int(e.id)), "", "open")
	tube.guns.mode = "hold"
	var pad: Dictionary = w.entities[int(tube.pad)]
	pad.hp = float(pad.max_hp) - 500.0
	_raiders(w, _beside(e, pad, 1.0), 3)
	_go(w, 25)
	check_eq(AirTube13.pad_error(w, int(e.id)), "Raiders hold the aircraft pad.", "nobody lands among them")
	_until(w, 2500, "the pad lift breaks", func(): return bool(tube.lift_down))
	check(w.entities.has(int(tube.pad)), "under a pad that still stands")
	check(float(pad.hp) <= float(pad.max_hp) - 480.0, "and that nobody mends (%d)" % int(pad.hp))


## Three men's charges are worth less than what the crews mend in that time: while they are there nobody mends.
func test_nobody_mends_where_raiders_are() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	AirTube13.build_floor_now(w, e, e.understrike_floors[B - 1], "air_stores")
	_go(w, 25)
	var tube := _tube(w, e)
	var ramp := Basilisk13.ramp(w, _floor_id(e, Q))
	var med: Dictionary = _hosp(w, e).cars[0]
	var arms: Dictionary = Stores13.of(w, int(e.id)).lifts.shared
	var broken := func(): return [int(tube.sects[G]) == 0, bool(ramp.broken), bool(med.down), bool(arms.down)]
	for floor in [G, Q, H7]:
		_hold(e, floor)
	_go(w, 1500)
	check(int(_fac(w, e, G).get("crew", 100)) < 100, "and hurt its crew")
	check_eq(broken.call(), [true, true, true, true], "three men break the tube, the cradle tube, a medical lift and the weapons lift")
	for floor in [G, Q, H7]:
		for key in ["occupied_by", "occupation_strength"]:
			e.understrike_floors[floor].erase(key)
	_go(w, 1500)
	check_eq(broken.call(), [false, false, false, false], "and all are mended when they are gone")


func test_the_portals_guns_shoot_at_raiders() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	var r := Basilisk13.ramp(w, _floor_id(e, Q))
	var b: Dictionary = w.entities[int(r.portal)]
	Basilisk13._mark_found(w, 1, r)
	var foes := _raiders(w, _beside(e, b, 3.5), 3)
	_go(w, 200)
	check(foes.any(func(t): return float(t.hp) < 100000.0), "they are hit")


func test_raiders_at_the_cradle_portal() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	var r := Basilisk13.ramp(w, _floor_id(e, Q))
	Basilisk13._mark_found(w, 1, r)
	_tube(w, e).guns.mode = "hold"
	_raiders(w, _beside(e, w.entities[int(r.portal)], 2.5), 3)
	_until(w, 900, "their charges add up: nobody mends the tube below them", func(): return int(r.tube) <= 350)


func test_human_b_holds_a_floor_sabotages_and_loots() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	AirTube13.build_floor_now(w, e, e.understrike_floors[B - 1], "air_stores")
	Stores13.fill_now(w, int(e.id))
	var g := _craft(w, e, G)
	for part in g.am:
		g.am[part] = 5
	var floor := _hold(e, G)
	_go(w, 25)
	check_eq(int(floor.get("air_held13", {}).get("by", -1)), 1, "they hold it")
	var credits := float(w.factions[1].stock.get("ammo", 0))
	var rack: Dictionary = Stores13.of(w, int(e.id)).racks.get(_floor_id(e, G), {})
	var ammo := int(rack.get("ammo", 0))
	_go(w, 200)
	check(int(rack.get("ammo", 0)) < ammo, "ammo is carried off (%d of %d left)" % [int(rack.get("ammo", 0)), ammo])
	check(float(w.factions[1].stock.get("ammo", 0)) > credits, "to their own stock")
	_go(w, 200)
	check(w.sys_state[AirWing13.KEY].crafts.has(int(g.id)), "the aircraft is left standing")
	check((g.am as Dictionary).values().all(func(n): return int(n) == 0), "but stripped of its load")
	check(_seen("AirFloorLooted") >= 1, "the owner is told")
	for key in ["occupied_by", "occupation_strength"]:
		floor.erase(key)
	_go(w, 25)
	check(not floor.has("air_held13"), "driven out: over")
	check_eq(Network13.count_check(w), [], "the books are right")


func test_the_machine_destroys_what_it_holds() -> void:
	var w := _air_world()
	_foe(w, "machine")
	var e := _medics(w, 2)
	var H := _hosp(w, e)
	var c := _seraph(w, e)
	_hold(e, Q)
	var before := int(w.factions[1].stock.get("ammo", 0))
	_go(w, 230)
	check(not w.sys_state[AirWing13.KEY].crafts.has(int(c.id)), "one aircraft is blown up")
	check_eq(AirWing13.crafts_of(w, _floor_id(e, Q)).size(), 1, "one at a time")
	check_eq(int(w.factions[1].stock.get("ammo", 0)), before, "it carries nothing off")
	check(AirTube13.found_by(w, 1, int(Basilisk13.ramp(w, _floor_id(e, Q)).portal)), "from inside it knows the cradle portal")
	_hold(e, H7)
	var doses := int(H.doses)
	_go(w, 230)
	check(int(H.doses) < doses, "medical stores are destroyed")
	check(bool(H.cars[0].down) or int(H.cars[0].hp) < int(C5.hospital("lift").hp), "and its lift is blown")


func test_a_held_floor_is_wrecked_after_two_minutes() -> void:
	var w := _air_world()
	_foe(w, "human_b")
	var e := _medics(w, 1)
	var ids := _hurt(w, _spot(w, e, 6), 3, 500)
	for id in ids:
		var u: Dictionary = w.entities[id]
		u.left13 = 500
		w.entities.erase(id)
		w.sys_state.medical.wounded.erase(id)
		Hospital13.admit(w, _hosp(w, e), u)
	var shafts := (w.sys_state.network13.bunkers[int(e.id)].shafts as Array).size()
	var floor := _hold(e, H7)
	var dead := _care(w, ids, 2500, func(): return not floor.has("room"))
	check(not floor.has("room"), "the floor is a bare cavern")
	check_eq(dead.size(), 3, "who lay in it is lost, each counted once")
	check(Hospital13.of(w, int(e.id)).is_empty(), "no hospital floor")
	var out := _seraph(w, e)
	_ok(w, _fly(out, "move", {"target": _spot(w, e, 14)}), "the Seraph goes out")
	_until(w, 600, "it is out", func(): return out.state == "out")
	var held := _hold(e, Q)
	var there: bool = _until(w, 3000, "its floor is wrecked too", func(): return not held.has("room"))
	check(there and Basilisk13.ramp(w, _floor_id(e, Q)).is_empty(), "its tube is filled")
	check((w.sys_state.network13.bunkers[int(e.id)].shafts as Array).size() < shafts, "and its shaft")
	check(not _tube(w, e).lanes.has("cradle"), "no lane left")
	_go(w, 60)
	check_eq(Network13.count_check(w), [], "the books are right")
	check(w.preview_command(_air(e, "air_floor", {"floor_id": _floor_id(e, H7), "floor_type": "air_hospital"})) != "This floor is in use.", "another one can be built there")
