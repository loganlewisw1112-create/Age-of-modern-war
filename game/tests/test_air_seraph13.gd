extends "res://tests/air13d_base.gd"
## G13 slice 5 AIR-06, AIR-08 and AIR-10 for the Seraph: its floor, cradle tube and module, how it fetches the wounded, and what happens to them when something goes wrong.


func test_the_floor_comes_with_two_and_a_cradle_portal() -> void:
	var w := _air_world()
	var e := _full(w, [])
	w.factions[0].pop_cap = int(w.factions[0].pop) + 8
	w.factions[0].pop_cap_floor = w.factions[0].pop_cap
	AirTube13.build_floor_now(w, e, e.understrike_floors[Q], "air_seraph")
	_until(w, 60, "the first of its two aircraft", func(): return AirWing13.crafts_of(w, _floor_id(e, Q)).size() == 1)
	_go(w, 100)
	check_eq(AirWing13.crafts_of(w, _floor_id(e, Q)).size(), 1, "the second waits for supply")
	w.factions[0].pop_cap = 500
	w.factions[0].pop_cap_floor = 500
	_go(w, 60)
	check_eq(AirWing13.crafts_of(w, _floor_id(e, Q)).size(), 2, "two aircraft")
	_go(w, 200)
	check_eq(AirWing13.crafts_of(w, _floor_id(e, Q)).size(), 2, "and no more")
	var r := Basilisk13.ramp(w, _floor_id(e, Q))
	check_eq(String(r.lane), "cradle", "its own tube")
	check(String(w.preview_command(_fly(_seraph(w, e), "move", {"target": _spot(w, e, 10)}))) != "x", "asked while it is built")
	_until(w, 1500, "its cradle portal is built", func(): return int(r.portal) >= 0)
	var b: Dictionary = w.entities[int(r.portal)]
	check_eq(String(b.def), C5.CRADLE, "a building of its own")
	check_eq(int(b.size) * 4, 32, "over a tube of 30 m")
	check(not SimWorld.Fog.entity_visible(w, 1, b), "side 1 does not see it")
	check(w.sys_state[Basilisk13.KEY].ramps.is_empty(), "and it is no ramp")


func test_it_fetches_the_wounded_by_itself_and_they_are_healed() -> void:
	var w := _air_world()
	var e := _medics(w)
	var ids := _hurt(w, _spot(w, e, 14), 5)
	var c := _seraph(w, e)
	var tube := AirTube13.tube_of(w, int(e.id))
	var used := {"cradle": false, "central": false, "landed": false, "open": false}
	var dead := _care(w, ids, 1500, func():
		used.cradle = used.cradle or not tube.lanes.cradle.rows.is_empty()
		used.central = used.central or not tube.lanes[AirTube13.CENTRAL].rows.is_empty()
		used.landed = used.landed or c.leg == "board" and int(c.alt) == 0
		return Hospital13.units(w).size() + _reserve(e, ids).size() == 5)
	check_eq(dead, [], "nobody died")
	check_eq(_seen("AirMedevac"), 1, "one aircraft for five")
	var healed := _seen("AirPatientHealed")
	check(used.cradle and not used.central, "up and down its own tube")
	check(used.landed, "it landed beside them")
	check(Hospital13.units(w).size() >= 3, "they are in the hospital floor")
	check(w.sys_state.medical.wounded.is_empty() and w.sys_state.medical.carriers.is_empty(), "the field books are clean")
	dead = _care(w, ids, 2500, func(): return _reserve(e, ids).size() == 5)
	check_eq(dead, [], "nobody died in here")
	check_eq(_reserve(e, ids).size(), 5, "all fit again, in the bunker's reserve")
	check_eq(healed + _seen("AirPatientHealed"), 5, "each told")
	var u: Dictionary = e.understrike_infantry[-1]
	check(not u.has("wounded") and not u.has("left13") and float(u.hp) > 1.0, "fit")
	check_eq(int(u.understrike_floor_id), _floor_id(e, H7), "on the hospital floor")


func test_by_order_only_when_auto_is_off() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_ok(w, _fl(e, Q, "air_auto", {"on": false}), "auto off")
	var ids := _hurt(w, _spot(w, e, 12), 4)
	_go(w, 200)
	var c := _seraph(w, e)
	check(Craft13.below(c) and not bool(c.go), "it stays")
	check_eq(w.preview_command(_fly(c, "medevac", {"target": _spot(w, e, 34)})), "No wounded of yours wait there.", "nobody there")
	_ok(w, _fly(c, "medevac", {"unit_ids": [ids[2]]}), "go for one")
	_care(w, ids, 900, func(): return c.state == "out" and c.act == "home")
	check_eq(Seraph13.patients(w, c).map(func(u): return int(u.id)).has(ids[2]), true, "he is aboard")
	check(not Medical._state(w).wounded.is_empty(), "wounded on the books")
	_until(w, 1500, "home", func(): return c.state == "stowed" and Seraph13.patients(w, c).is_empty())
	var near := _hurt(w, _spot(w, e, 6), 1, 100000)[0] as int
	var far := _hurt(w, _spot(w, e, 26), 1, 100000)[0] as int
	_ok(w, _fly(c, "medevac", {"unit_ids": [far]}), "go for the far one")
	_care(w, [near, far], 2500, func(): return c.state == "out" and c.act == "home")
	check_eq(Seraph13.patients(w, c).map(func(u): return int(u.id)), [far], "him alone: it does not stop at the one it passes")


func test_the_order_for_a_place_takes_all_who_lie_there() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_fac(w, e, Q).auto = false
	var here := _hurt(w, _spot(w, e, 12), 3)
	var c := _seraph(w, e)
	_ok(w, _fly(c, "medevac", {"target": _spot(w, e, 12)}), "to that place")
	_care(w, here, 1200, func(): return c.state == "out" and c.act == "home")
	check_eq(Seraph13.patients(w, c).size(), 3, "all three aboard")


func test_sixteen_stretchers_and_the_rest_later() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var ids := _hurt(w, _spot(w, e, 8), 18, 100000)
	var c := _seraph(w, e)
	var most := 0
	for i in 3000:   # two teams need about a minute for sixteen
		_go(w, 1)
		most = maxi(most, Seraph13.patients(w, c).size())
		if c.state == "sink":
			break
	check_eq(most, 16, "sixteen, no more")
	check_eq(Seraph13.waiting(w, 0).size(), 2, "two lie there still")
	check_eq(w.preview_command(_fly(c, "medevac", {"target": _spot(w, e, 8)})) != "", true, "not while it carries sixteen")
	var dead := _care(w, ids, 9000, func(): return _reserve(e, ids).size() == 18)
	check_eq(dead, [], "nobody died")
	check_eq(_reserve(e, ids).size(), 18, "it went again for the two; all are healed")


func test_the_hoist_under_fire_and_the_landing_without() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_fac(w, e, Q).auto = false
	var at := _spot(w, e, 12)
	var ids := _hurt(w, at, 2, 100000)
	var foe := w.spawn_unit("recon", 1, at + Vector2(5, 0))
	w.entities[foe].stance = "hold"
	w.entities[foe].hp = 100000.0
	var c := _seraph(w, e)
	_ok(w, _fly(c, "medevac", {"target": at}), "go")
	var low := 9999
	var hoisted := false
	for i in 1200:
		_go(w, 1)
		if c.state == "out" and c.act == "mission" and c.leg == "hoist":
			hoisted = true
			low = mini(low, int(c.alt))
		if Seraph13.patients(w, c).size() == 2:
			break
	check(hoisted, "it winches them up")
	check_eq(low, Seraph13.HOIST_ALT, "from six metres, it does not touch down")
	check_eq(Seraph13.patients(w, c).size(), 2, "both aboard")
	check(ids.size() == 2, "two")


func test_it_does_not_fly_for_those_it_cannot_reach_in_time() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var ids := _hurt(w, _spot(w, e, 14), 2, 200)
	_go(w, 60)
	var c := _seraph(w, e)
	check(not bool(c.go), "too late for them: it stays")
	check(Seraph13.eta(w, c, _spot(w, e, 14)) > 200, "the way takes longer")
	check_eq(int(Seraph13.floor_page(w, int(e.id), _floor_id(e, Q), 0).waiting), 2, "the page tells of them")
	check_eq(w.preview_command(_fly(c, "medevac", {"unit_ids": ids})), "", "by order it tries")


func test_not_by_itself_under_enemy_anti_air() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var at := _spot(w, e, 16)
	w.entities[w.spawn_unit("ifv", 1, at + Vector2(0, -4))].stance = "hold"
	w.spawn_unit("recon", 0, at + Vector2(0, 5))
	w.run_ticks(2)
	_hurt(w, at, 2)
	check(AirWing13.aa_covers(w, 0, at), "the place is covered")
	_go(w, 100)
	var c := _seraph(w, e)
	check(not bool(c.go), "it stays")
	check_eq(int(Seraph13.floor_page(w, int(e.id), _floor_id(e, Q), 0).covered) >= 2, true, "and says why")
	_ok(w, _fly(c, "medevac", {"target": at}), "the player may order it")


func test_somebody_else_fetches_them() -> void:
	var w := _air_world()
	var e := _medics(w)
	var ids := _hurt(w, _spot(w, e, 12), 1)
	w.sys_state.medical.evac[999999] = {"cur": ids[0]}
	check_eq(Seraph13.waiting(w, 0), [], "an ambulance is on its way to him")
	w.sys_state.medical.evac.erase(999999)
	check_eq(Seraph13.waiting(w, 0).size(), 1, "now nobody is")
	_seraph(w, e, 1).pick = ids[0]
	check_eq(Seraph13.waiting(w, 0, int(_seraph(w, e, 0).id)), [], "the other Seraph is")
	check_eq(Seraph13.waiting(w, 0, int(_seraph(w, e, 1).id)).size(), 1, "which counts him as its own")


func test_a_full_hospital_sends_it_to_one_on_the_surface() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var H := _hosp(w, e)
	H.lift.on = false
	var surf: Dictionary = w.entities[w.spawn_building("a_hospital", 0, w.cell_of(_spot(w, e, 20)) + Vector2i(0, 8), true)]
	var ids := _hurt(w, _spot(w, e, 12), 2)
	var c := _seraph(w, e)
	_care(w, ids, 1500, func(): return String(c.get("note", "")) != "")
	check(String(c.note).begins_with("The medical services lift is stopped by your order. It takes them to the "), "it says why and where: %s" % c.get("note", ""))
	check_eq(_seen("AirHospitalFull"), 1, "and tells the player")
	var dead := _care(w, ids, 3000, func(): return ids.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")))
	check_eq(dead, [], "nobody died")
	check(ids.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")), "healed on the surface")
	check(Vector2(w.entities[ids[0]].pos).distance_to(surf.pos) < 8.0, "at that hospital")
	_until(w, 1500, "it is home", func(): return Craft13.below(c))


func test_no_hospital_anywhere_keeps_them_stable_aboard() -> void:
	var w := _air_world()
	var e := _medics(w, 1, false)
	var ids := _hurt(w, _spot(w, e, 10), 2)
	var c := _seraph(w, e)
	_care(w, ids, 1500, func(): return c.state == "stowed" and Seraph13.patients(w, c).size() == 2)
	check(String(c.note).ends_with("they stay aboard, stable."), "it says so: %s" % c.note)
	var dead := _care(w, ids, 1600)
	check_eq(dead, [], "longer than a bleeding man has, and nobody died")
	check_eq(w.preview_command(_fly(c, "move", {"target": _spot(w, e, 10)})), "Its stretchers are not unloaded yet.", "it does not leave with them")
	AirTube13.build_floor_now(w, e, e.understrike_floors[H7], "air_hospital")
	dead = _care(w, ids, 3000, func(): return _reserve(e, ids).size() == 2)
	check_eq(dead, [], "nobody died")
	check_eq(_reserve(e, ids).size(), 2, "the new hospital floor takes them")


func test_without_a_hospital_floor_it_brings_them_out_when_one_stands_outside() -> void:
	var w := _air_world()
	var e := _medics(w, 1, false)
	var ids := _hurt(w, _spot(w, e, 10), 2)
	var c := _seraph(w, e)
	_care(w, ids, 1500, func(): return c.state == "stowed" and Seraph13.patients(w, c).size() == 2)
	w.spawn_building("a_hospital", 0, w.cell_of(_spot(w, e, 20)) + Vector2i(0, 8), true)
	var dead := _care(w, ids, 3000, func(): return ids.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")))
	check_eq(dead, [], "nobody died")
	check(ids.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")), "delivered and healed")


func test_shot_down_with_stretchers_aboard() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var ids := _hurt(w, _spot(w, e, 14), 4)
	var c := _seraph(w, e)
	_care(w, ids, 1500, func(): return c.state == "out" and c.act == "home")
	check_eq(Seraph13.patients(w, c).size(), 4, "four aboard")
	var pop := int(w.factions[0].pop)
	w.destroy(int(c.id), "shot", 1)
	_care(w, ids, 1)
	check(ids.all(func(id): return _where(w, id) == ["outside"] and w.entities[id].has("wounded") and not w.entities[id].has("evac_by")), "they lie on the ground again")
	check(ids.all(func(id): return w.sys_state.medical.wounded.has(id)), "and bleed")
	check(not w.sys_state.medical.carriers.has(int(c.id)), "no ghost carrier")
	_go(w, 2)
	check(int(w.factions[0].pop) <= pop - 8, "the aircraft's own supply is free")
	var dead := _care(w, ids, 1300)
	check_eq(dead.size(), 4, "with no other Seraph and no hospital in reach they die, each counted once")


func test_its_tube_destroyed_with_patients_on_the_way_down() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var ids := _hurt(w, _spot(w, e, 10), 3)
	var c := _seraph(w, e)
	_care(w, ids, 1800, func(): return c.state == "sink" and int(c.t) < 60)
	check_eq(Seraph13.patients(w, c).size(), 3, "three aboard, in the tube")
	w.destroy(int(Basilisk13.ramp(w, _floor_id(e, Q)).portal), "shot", 1)
	var dead := _care(w, ids, 25)
	check_eq(dead.size(), 3, "lost with it, each counted once")
	check(not w.sys_state[AirWing13.KEY].crafts.has(int(c.id)), "the aircraft too")
	check_eq(Network13.count_check(w), [], "the books are right")


func test_its_tube_broken_with_patients_on_the_way_down() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var ids := _hurt(w, _spot(w, e, 10), 3)
	var c := _seraph(w, e)
	_care(w, ids, 1800, func(): return c.state == "sink" and int(c.t) < 60)
	Basilisk13.damage_ramp(w, _floor_id(e, Q), 100000)
	var dead := _care(w, ids, 3000, func(): return _reserve(e, ids).size() == 3)
	check_eq(dead, [], "nobody is lost when it breaks below him")
	check_eq(_reserve(e, ids).size(), 3, "they get to their beds when it is mended or as it was")


func test_the_module_is_bought_on_its_own() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var f := _fac(w, e, Q)
	var room: Dictionary = e.understrike_floors[Q].room
	var build := _fl(e, Q, "air_build", {"count": 1})
	check_eq(w.preview_command(build), AirWing13.LOCKED, "no line without it")
	check_eq(w.preview_command(_fl(e, Q, "air_keep", {"keep": 2})), AirWing13.LOCKED, "nor a standing order")
	check_eq(AirWing13.places(f).size(), 2, "room for two")
	var cost: Dictionary = C5.factory("air_seraph").hangar.cost
	check(int(cost.credits) >= 1.8 * int(C5.FLOORS.air_seraph.cost.credits) and int(cost.credits) <= 2.2 * int(C5.FLOORS.air_seraph.cost.credits), "about double the floor")
	var before := int(w.factions[0].credits)
	_ok(w, _fl(e, Q, "air_hangar"), "buy it")
	check(not room.has("module13"), "not there yet")
	check_eq(w.preview_command(build), AirWing13.LOCKED, "still locked while it is built")
	check(before - int(w.factions[0].credits) >= int(cost.credits), "paid")
	_until(w, int(C5.factory("air_seraph").hangar.ticks) + 60, "it is built", func(): return int(f.halls) == 1)
	check_eq(room.get("module13"), true, "the floor shows it")
	check_eq(w.preview_command(_fl(e, Q, "air_hangar")), "The build module stands already.", "one only")
	check_eq(AirWing13.places(f).size(), 4, "it stores two more")
	_ok(w, build, "now it builds")
	_until(w, 2600, "a new Seraph", func(): return AirWing13.crafts_of(w, _floor_id(e, Q)).size() == 2)


func test_what_it_does_not_do() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var c := _seraph(w, e)
	_squad(w, e, 2)
	check(w.preview_command(_to(c, "air_load", {"unit_ids": (e.understrike_infantry as Array).map(func(u): return int(u.id))})) != "", "no troops")
	check(w.preview_command(_fly(c, "attack", {"target": _spot(w, e, 10)})) != "", "no attack")
	_ok(w, _fly(c, "land", {"target": _spot(w, e, 10)}), "it lands where it is told")
	_until(w, 1200, "it stands there", func(): return c.state == "field" and int(c.alt) == 0 and w.entities[int(c.id)].air_landed)
	check(do_cmd(w, 0, {"type": "set_auto_evac", "unit_id": int(c.id), "on": true}).any(func(ev): return ev.type == "CommandRejected"), "medical.gd does not steer it")
	_ok(w, _to(c, "air_home"), "home")
	_until(w, 1200, "it is home", func(): return Craft13.below(c))


func test_pages() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var before := w.state_hash()
	var c := _seraph(w, e)
	var page := AirWing13.craft_page(w, int(c.id), 0)
	for key in ["stretchers", "slots", "note", "goal", "hoist", "crew"]:
		check(page.has(key), "craft page: %s" % key)
	check_eq(int(page.slots), 16, "sixteen")
	check_eq(page.crew, [4, 6, 2], "four crew, six medics, two guards")
	var floor := Seraph13.floor_page(w, int(e.id), _floor_id(e, Q), 0)
	check_eq(floor.module, "locked", "module")
	check_eq(floor.orders.module, "", "can be bought")
	check_eq(floor.orders.portal, "The cradle portal stands.", "portal")
	check_eq(Seraph13.floor_page(w, int(e.id), _floor_id(e, Q), 1), {}, "nothing for the other side")
	check_eq(w.state_hash(), before, "reading changes nothing")


func test_a_lost_cradle_portal_is_built_again() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	var r := Basilisk13.ramp(w, _floor_id(e, Q))
	w.destroy(int(r.portal), "shot", 1)
	_go(w, 25)
	var c := _seraph(w, e)
	check(Basilisk13.door_error(w, _floor_id(e, Q)) != "", "shut")
	_ok(w, _fl(e, Q, "air_ramp"), "a new one")
	_until(w, int(C5.part("cradle").ticks) + 100, "it stands", func(): return int(r.portal) >= 0)
	check_eq(Basilisk13.door_error(w, _floor_id(e, Q)), "", "open again")
	check(Craft13.below(c), "still there")


## Units of any side inside the outline of a landed Seraph, a tile around it included.
func _under(w: SimWorld, c: Dictionary) -> Array:
	var e: Dictionary = w.entities[int(c.id)]
	var nose := Vector2.from_angle(float(e.facing))
	return w.entities.values().filter(func(u): return u.kind == "unit" and int(u.id) != int(c.id) and not u.has("evac_by") and absf((Vector2(u.pos) - e.pos).dot(nose)) < 4.0 and absf((Vector2(u.pos) - e.pos).cross(nose)) < 2.35)


func test_it_lands_beside_them_and_fetches_one_after_the_other() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_fac(w, e, Q).auto = false
	var at := _spot(w, e, 14)
	var ids := _hurt(w, at, 6, 100000)
	var c := _seraph(w, e)
	_ok(w, _fly(c, "medevac", {"target": at}), "go")
	_until(w, 1200, "it is down", func(): return c.state == "out" and c.leg == "board")
	check_eq(_under(w, c), [], "nobody inside its outline")
	var u: Dictionary = w.entities[int(c.id)]
	var left := Vector2.from_angle(float(u.facing) - PI / 2.0)
	var mid := Vector2.ZERO
	for id in ids:
		mid += w.entities[id].pos / 6.0
	check((mid - u.pos).normalized().dot(left) > 0.95, "its door side is towards them")
	var last := 6
	var steps: Array = []
	var teams := 0
	var legs := {}
	var jumped := false
	var was := {}
	var first := []
	for i in 1500:
		_go(w, 1)
		var lie := ids.filter(func(id): return not w.entities[id].has("evac_by")).size()
		if lie != last:
			steps.append(last - lie)
			last = lie
		var now := {}
		for L in AirWing13.craft_page(w, int(c.id), 0).litters:
			if not was.has(L.id):
				first.append(w.tick)
			legs[L.leg] = true
			now[L.id] = L.pos
			check(int(L.progress) >= 0 and int(L.progress) <= 100, "progress in percent")
			check_eq(L.loaded, w.entities[int(L.id)].has("evac_by"), "somebody on the stretcher and not on the ground")
			jumped = jumped or was.has(L.id) and Vector2(was[L.id]).distance_to(L.pos) > 0.2
		was = now
		teams = maxi(teams, now.size())
		if c.leg != "board":
			break
	check_eq(steps, [1, 1, 1, 1, 1, 1], "the group on the ground gets smaller one by one")
	check_eq(teams, 2, "two teams")
	check(int(first[1]) - int(first[0]) >= int(Craft13.kind(c).stagger), "the second sets out after the first (%s)" % [first])
	check_eq(legs.size(), 3, "out, onto the stretcher, in")
	check(not jumped, "they walk, they do not jump")
	check_eq(Seraph13.patients(w, c).size(), 6, "all aboard when it leaves")


func test_somebody_walks_in_while_it_comes_down() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_fac(w, e, Q).auto = false
	var at := _spot(w, e, 14)
	_hurt(w, at, 2, 100000)
	var c := _seraph(w, e)
	_ok(w, _fly(c, "medevac", {"target": at}), "go")
	_until(w, 1200, "it comes down", func(): return c.state == "out" and c.leg == "down" and int(c.alt) < 15)
	var spot := Vector2(c.at)
	var man: Dictionary = w.entities[w.spawn_unit("rifleman", 0, spot)]
	man.stance = "hold"
	_until(w, 40, "it goes up again", func(): return c.leg == "flare" and int(c.alt) == Seraph13.LOW)
	_go(w, 60)
	check_eq(int(c.alt), Seraph13.LOW, "it waits above")
	check_eq(String(c.why), Seraph13.BLOCKED, "and says why")
	check_eq(Vector2(c.at), spot, "over the same place")
	_go(w, 200, func(): return c.leg == "go" or Vector2(c.at) != spot)
	check(Vector2(c.at) != spot, "after a while it takes another place")
	_until(w, 600, "it lands there", func(): return c.leg == "board")
	check_eq(_under(w, c), [], "where nobody stands")
	check(w.entities.has(int(man.id)), "nobody was crushed")


func test_no_free_ground_beside_them_and_it_says_so() -> void:
	var w := _air_world()
	var e := _medics(w, 1)
	_fac(w, e, Q).auto = false
	var at := _spot(w, e, 20)
	for y in range(-6, 7):
		for x in range(-6, 7):
			w.entities[w.spawn_unit("rifleman", 0, at + Vector2(x, y) * 2.2)].stance = "hold"
	var ids := _hurt(w, at + Vector2(1.1, 1.1), 1, 100000)
	var c := _seraph(w, e)
	_ok(w, _fly(c, "medevac", {"unit_ids": ids}), "go")
	_until(w, 1200, "it winches him up", func(): return c.state == "out" and c.leg == "hoist")
	check_eq(String(c.note), Seraph13.NO_GROUND, "and says why")


## The whole wing at work: every floor, eleven aircraft, two Seraphs under way, a full hospital, drones up, raiders at the portal.
func test_tick_cost_with_everything_at_work() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk", "air_furies", "air_stores"])
	_dig(w, e, 9)
	AirTube13.build_floor_now(w, e, e.understrike_floors[2], "air_seraph")
	AirTube13.build_floor_now(w, e, e.understrike_floors[8], "air_hospital")
	AirWing13._sync(w)
	Basilisk13.ramp_now(w, _floor_id(e, 2))
	Hospital13.fill_now(w, int(e.id))
	Stores13.fill_now(w, int(e.id))
	Furies13.stock_now(w, _floor_id(e, F), "harpy", 60)
	for i in 6:
		_ok(w, _fly(_craft(w, e, B), "patrol", {"target": _spot(w, e, 12)}), "patrol")
	for i in 3:
		_ok(w, _fly(_craft(w, e, W), "move", {"target": _spot(w, e, 10)}), "move")
	for i in 2:
		_ok(w, _fly(_craft(w, e, G), "move", {"target": _spot(w, e, 8)}), "move")
	_fac(w, e, 2).owed = 2
	_hurt(w, _spot(w, e, 14), 20, 100000)
	for i in 30:
		w.spawn_unit("rifleman", 1, _spot(w, e, 26) + Vector2(i % 6, i / 6))
	_go(w, 700)
	for i in 15:
		var u: Dictionary = w.entities[_hurt(w, _spot(w, e, 6), 1, 500)[0]]
		w.entities.erase(int(u.id))
		w.sys_state.medical.wounded.erase(int(u.id))
		u.left13 = 300
		Hospital13.admit(w, _hosp(w, e), u)
	var sum := 0
	var worst := 0
	var out := 0
	for i in 400:
		w.run_ticks(1)
		out += w.sys_state[AirWing13.KEY].crafts.values().filter(func(c): return not Craft13.below(c)).size()
		w.tick += 1
		var t0 := Time.get_ticks_usec()
		AirTube13.tick(w)
		AirWing13.tick(w)
		var t := Time.get_ticks_usec() - t0
		sum += t
		worst = maxi(worst, t)
		w.tick -= 1
	print("SERAPH13_COST tick average %.4f ms, worst %.3f ms; %.1f aircraft outside, %d patients" % [sum / 400000.0, worst / 1000.0, out / 400.0, Hospital13.units(w).size()])
	check(out / 400.0 > 6.0, "most of them fly")
	check(sum / 400000.0 < 1.0, "under a millisecond on average")


func test_numbers_nobody_gave_are_marked() -> void:
	for file in DirAccess.get_files_at("res://content13/air"):
		if file.ends_with(".json"):
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content13/air/" + file))
			check(String(data.get("_note", "")).contains("PROVISIONAL"), "%s says which numbers are provisional" % file)
	for id in C5.units():
		check_eq(C5.units()[id].get("provisional"), true, "%s is marked" % id)


## Only a Field Aid Station outside, and aboard who has lain too long for it: it does not fly there and back for nothing.
func test_a_field_station_for_the_light_ones_only() -> void:
	var w := _air_world()
	var e := _medics(w, 1, false)
	var ids := _hurt(w, _spot(w, e, 10), 2, 9000)
	var c := _seraph(w, e)
	var dead := _care(w, ids, 2500, func(): return Seraph13.patients(w, c).size() == 2)
	for id in ids:
		w.sys_state.medical.wounded[id] = Medical.light_ticks() - 1
	w.spawn_building("a_field_hospital", 0, w.cell_of(_spot(w, e, 20)) + Vector2i(0, 8), true)
	dead += _care(w, ids, 2500, func(): return c.state == "stowed")
	check_eq(String(c.get("note", "")), "%s The Field Aid Station takes only the lightly wounded: they stay aboard, stable." % Hospital13.room_error(w, int(e.id)), "why they stay aboard")
	var out := [false]
	dead += _care(w, ids, 1200, func():
		out[0] = out[0] or c.state != "stowed" and c.state != "service"
		return false)
	check(not out[0], "it stays below with them")
	for u in Seraph13.patients(w, c):
		u.left13 = 9000
	dead += _care(w, ids, 4000, func(): return ids.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")))
	check(ids.all(func(id): return w.entities.has(id) and not w.entities[id].has("wounded")), "light ones it brings there")
	check_eq(dead, [], "nobody died")
