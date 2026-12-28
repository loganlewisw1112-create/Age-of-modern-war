extends "res://tests/wing13_base.gd"
## G13 slice 5 AIR-08 (hangars), AIR-09 (coming home: nothing lost or stuck), AIR-10 (unlock chains), readiness, orders, saves, tick cost.


## A craft out on a move mission, holding a few tiles off.
func _out(w: SimWorld, e: Dictionary, floor: int) -> Dictionary:
	var c := _craft(w, e, floor)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "move")
	_until(w, 1500, "it is out", func(): return c.state == "out" and c.leg == "hold")
	return c


func _home(w: SimWorld, c: Dictionary, n: int, what: String) -> bool:
	return _until(w, n, what, func(): return c.state == "stowed")


func test_factory_line_hangar_and_wing() -> void:
	var w := _air_world()
	var e := _base(w)
	w.factions[0].pop_cap = 400
	w.factions[0].pop_cap_floor = 400
	var f := _fac(w, e, W)
	var F := C5.factory("air_wyvern")
	var order := func(type: String, extra := {}): return _air(e, type, {"floor_id": int(f.id)}.merged(extra, true))
	var had := int(w.factions[0].credits)
	_ok(w, order.call("air_build", {"count": 2}), "two Wyverns")
	check_eq(had - int(w.factions[0].credits), 2600, "both are paid at the order")
	var began := w.tick
	_until(w, 1300, "the first is built", func(): return AirWing13.crafts_of(w, int(f.id)).size() == 1)
	check(absi(w.tick - began - int(F.cells) * int(F.cell_ticks)) <= int(F.cells) + 2, "five cells, one after the other (%d ticks)" % (w.tick - began))
	_until(w, int(F.cell_ticks) + 5, "the second is one cell behind", func(): return AirWing13.crafts_of(w, int(f.id)).size() == 2)
	check_eq(AirWing13.places(f).size(), 23, "7 jets in the hangar and 16 in the lower store")
	while AirWing13.free_place(w, f) >= 0:
		_craft(w, e, W)
	check(w.preview_command(order.call("air_build")).contains("no place"), "a full hangar takes no order")
	f.queue = 1   # paid for before it filled up
	_go(w, int(F.cells) * int(F.cell_ticks) + 50)
	check(String(f.why).contains("hangar is full"), "a finished one waits on the line, and says why: %s" % f.why)
	check_eq(AirWing13.crafts_of(w, int(f.id)).size(), 23, "nobody stands without a place")
	_ok(w, order.call("air_hangar"), "a hangar wing")
	_until(w, int(F.hangar.ticks) + 5, "the wing is built and the waiting one moves in", func(): return AirWing13.crafts_of(w, int(f.id)).size() == 24)
	check_eq(AirWing13.places(f).size(), 31, "eight places more")
	_books_ok()


func test_research_before_the_floor() -> void:
	var w := _air_world({}, false)
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 6)
	var floor_order := _air(e, "air_floor", {"floor_id": _floor_id(e, W), "floor_type": "air_wyvern"})
	var study := func(id: String): return {"type": "research", "issuer": 0, "project": id}
	check_eq(w.preview_command(study.call("ua_wyvern_airframe")), "Build a launch tube and its portal first.", "tube and portal come first")
	check(not w.preview_command(study.call("ua_basilisk_airframe")).contains("launch tube"), "the Basilisk has its own tube")
	AirTube13.build_now(w, e, 5, true)
	check_eq(w.preview_command(floor_order), "Requires research: VTOL Strike Airframe", "no floor without research")
	check(w.preview_command(study.call("ua_wyvern_lift")).contains("VTOL Strike Airframe"), "the second needs the first")
	for id in ["ua_wyvern_airframe", "ua_wyvern_lift"]:
		w.factions[0].research.done.append(id)
	check_eq(w.preview_command(floor_order), "Requires research: Slide-Out Launch Deck", "all three")
	w.factions[0].research.done.append("ua_wyvern_launch")
	check_eq(w.preview_command(floor_order), "", "then it can be built")
	var off := _world()
	check(SimWorld.Progression.research_list(off, 0).all(func(p): return not String(p.id).begins_with("ua_")), "nothing of it without the rule")
	check(off.preview_command(study.call("ua_wyvern_airframe")) != "", "nor by order")


func test_way_home_broken_tube_takes_the_pad() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _out(w, e, W)
	AirTube13.damage_part(w, int(e.id), 2, 99999)
	_go(w, 1)
	check(Craft13.tube_error(w, c) != "", "the tube is out")
	_ok(w, _to(c, "air_home"), "home")
	_go(w, 1500, func(): return c.state == "lift_down")
	check_eq(String(c.state), "lift_down", "it comes down on the pad lift")
	check_eq(_seen("AirLanded"), 0, "straight onto the lift, without standing on the pad first")
	_home(w, c, 1500, "stowed by the pad")
	_books_ok()


func test_way_home_jammed_portal_and_no_pad() -> void:
	var w := _air_world()
	var e := _base(w, false)
	var c := _out(w, e, W)
	var portal: Dictionary = w.entities[int(_tube(w, e).portal)]
	var jam := func(): portal.hp = float(portal.max_hp) * 0.05   # shot up again and again: crews never catch up
	_ok(w, _to(c, "air_home"), "home")
	for i in 200:
		jam.call()
		_go(w, 1)
	check(w.entities.has(int(c.id)) and String(c.why) != "", "it waits outside and says why: %s" % c.why)
	c.fuel = 15000
	for i in 2500:
		jam.call()
		_go(w, 1)
		if c.state == "field":
			break
	check_eq(String(c.state), "field", "it sets down on open ground before its fuel is gone")
	portal.hp = portal.max_hp
	_home(w, c, 3000, "home by itself once the portal opens")
	_books_ok()


func test_pad_first_type_and_the_other_way() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _out(w, e, G)
	_ok(w, _to(c, "air_home"), "home")
	_go(w, 1500, func(): return c.state in ["lift_down", "sink"])
	check_eq(String(c.state), "lift_down", "the Gryphon's own way is the pad")
	_home(w, c, 1500, "stowed")
	var d := _out(w, e, G)
	_tube(w, e).lift_down = true
	_ok(w, _to(d, "air_home"), "home")
	_go(w, 1500, func(): return d.state in ["lift_down", "sink", "pad"])
	check_eq(String(d.state), "sink", "with the lift out it takes the tube")
	_books_ok()


## Called away in the last second of its touchdown on the pad: it flies again, and enemy anti-air sees it do so.
func test_called_away_while_it_touches_down() -> void:
	for order in ["move", "tube", "rebase"]:
		var w := _air_world()
		var pair := _bunkers(w, 2)
		for x in pair:
			_fit(w, x)
		var c := _out(w, pair[0], G)
		_ok(w, _to(c, "air_home", {"way": "pad"}), "home by the pad")
		_until(w, 2500, "its wheels touch", func(): return c.state == "out" and bool(w.entities[int(c.id)].air_landed))
		if not check_eq(String(c.state), "out", "%s: caught in the touchdown" % order):
			return
		match order:
			"move":
				_ok(w, _fly(c, "move", {"target": _spot(w, pair[0], 14)}), "a new order")
			"tube":
				_ok(w, _to(c, "air_home", {"way": "tube"}), "the other way")
			"rebase":
				_ok(w, _to(c, "air_rebase", {"building_id": int(pair[1].id), "floor_id": _floor_id(pair[1], G)}), "another hangar")
		_go(w, 40)
		check(int(c.alt) > 0 and not bool(w.entities[int(c.id)].air_landed), "%s: it is up (%d) and flies" % [order, int(c.alt)])
		check(AirWing13.flying(w).has(int(c.id)) and w.entities[int(c.id)].has("band13"), "%s: enemy anti-air finds it" % order)
		_books_ok()


func test_held_below_a_break_and_lost_with_the_portal() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var d := _craft(w, e, W)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "move")
	_until(w, 1500, "it climbs", func(): return c.state == "launch" and c.has("moved") and Craft13.depth(w, c) < 4.0)
	AirTube13.damage_part(w, int(e.id), 2, 99999)
	_go(w, 150)
	check(c.state == "launch" and Craft13.depth(w, c) > 2.0, "it hovers below the broken section (%s, %.2f)" % [c.state, Craft13.depth(w, c)])
	_until(w, 6000, "and goes on once crews have mended it", func(): return c.state == "out")
	_ok(w, _fly(d, "move", {"target": _spot(w, e, 10)}), "move")
	_until(w, 1500, "the next one climbs", func(): return d.state == "launch" and d.has("moved") and Craft13.depth(w, d) < 4.0)
	w.destroy(int(_tube(w, e).portal), "test", 1)
	_go(w, 5)
	check(Craft13.craft(w, int(d.id)).is_empty(), "what climbs when the portal falls is lost")
	check(not Craft13.craft(w, int(c.id)).is_empty(), "the one outside is not")
	_books_ok()


func test_lost_bunker() -> void:
	var w := _air_world()
	var both := _bunkers(w, 2)
	_fit(w, both[0])
	_fit(w, both[1])
	var below := _craft(w, both[0], W)
	var c := _out(w, both[0], W)
	w.destroy(int(both[0].id), "test", 1)
	_go(w, 2)
	check(Craft13.craft(w, int(below.id)).is_empty(), "what stood below is lost with it")
	check_eq(int(c.bunker), int(both[1].id), "the one outside belongs to the other bunker now")
	_ok(w, _to(c, "air_home"), "home")
	_home(w, c, 3000, "stowed there")
	var d := _out(w, both[1], W)
	w.destroy(int(both[1].id), "test", 1)
	_ok(w, _to(d, "air_home"), "home, with no bunker left")
	_until(w, 9000, "it lands somewhere in the end", func(): return d.state == "field" or Craft13.craft(w, int(d.id)).is_empty())
	check(not Craft13.craft(w, int(d.id)).is_empty(), "and is not lost")
	_books_ok()


func test_damaged_goes_to_the_repair_bay() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _out(w, e, W)
	w.entities[int(c.id)].hp = 200.0
	_ok(w, _to(c, "air_home"), "home")
	_go(w, 2500, func(): return c.state == "repair")
	check_eq(String(c.state), "repair", "it goes into the repair bay by itself")
	check(w.preview_command(_fly(c, "move", {"target": _spot(w, e, 10)})).contains("repaired"), "and flies nowhere until that is done")
	_home(w, c, 2500, "whole and stowed")
	check_eq(float(c.unit.hp), float(c.unit.max_hp), "whole again")
	_books_ok()


## One repair bay: the second waits stowed until the cart fetches it.
func test_two_damaged_one_after_the_other() -> void:
	var w := _air_world()
	var e := _base(w)
	var both := [_out(w, e, W), _out(w, e, W)]
	for c in both:
		w.entities[int(c.id)].hp = 200.0
		_ok(w, _to(c, "air_home"), "home")
	_until(w, 4000, "one in the bay, one stowed and still damaged", func(): return both.any(func(c): return c.state == "repair") and both.any(func(c): return c.state in ["stowed", "service"] and c.has("repair")))
	_until(w, 5000, "both are whole", func(): return both.all(func(c): return c.state == "stowed" and not c.has("repair") and float(c.unit.hp) == float(c.unit.max_hp)))
	_books_ok()


func test_a_wing_while_the_line_is_empty() -> void:
	var w := _air_world({"instant_build": false})
	var e := _base(w)
	var f := _fac(w, e, W)
	_ok(w, _air(e, "air_hangar", {"floor_id": int(f.id)}), "a hangar wing")
	_until(w, int(C5.factory("air_wyvern").hangar.ticks) + 5, "it is built", func(): return int(f.halls) == 1)


func test_readiness_by_itself_and_locked() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var d := _craft(w, e, W)
	var foe: int = w.spawn_unit("logistics_truck", 1, _spot(w, e, 9))
	_until(w, 1200, "an enemy near the portal brings both on deck", func(): return c.state == "deck" and d.state == "deck" and bool(c.armed) and bool(d.armed))
	check_eq([c.level, d.level].count("alert"), 1, "one of the floor on alert")
	var began := w.tick
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "move")
	_until(w, 600, "it is out", func(): return c.state == "out")
	check(w.tick - began < 500, "from alert in %d ticks" % (w.tick - began))
	w.destroy(foe, "test", 0)
	_until(w, 1500, "calm: the other is stowed again", func(): return d.state == "stowed")
	_ok(w, _to(d, "air_ready", {"level": "ready", "lock": true}), "locked on ready")
	_until(w, 1200, "it stays up there", func(): return d.state == "deck" and bool(d.armed))
	_go(w, 800)
	check_eq(String(d.state), "deck", "for good")
	_books_ok()


func test_orders_refused_in_plain_words() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var g := _craft(w, e, G)
	var at := _spot(w, e, 10)
	for pair in [[_fly(c, "drop", {"target": at}), "does not fly this mission"], [_fly(c, "strike", {"target_id": 99999}), "not visible"], [_fly(c, "move"), "Choose where"],
			[_to(c, "air_home"), "in its bunker"], [_to(c, "air_load", {"troop_ids": [1]}), "carries nobody"], [_to(c, "air_fire", {"target_id": 1}), "no launchers"],
			[_to(c, "air_rebase", {"floor_id": int(c.floor)}), "from the air"], [_to(g, "air_unload"), "nobody aboard"], [_to(g, "air_setup", {"setup": "troops"}), "that way already"],
			[_to(c, "air_ready", {"level": "high"}), "not valid"], [_to(c, "air_mission", {"kind": 3}), "not valid"], [{"type": "air_home", "issuer": 0, "craft_ids": [12345]}, "Select an aircraft"],
			[{"type": "air_home", "issuer": 1, "craft_ids": [int(c.id)]}, "Select an aircraft"], [_air(e, "air_build", {"floor_id": _floor_id(e, 0)}), "finished aircraft floor"],
			[_air(e, "air_build", {"floor_id": int(c.floor), "count": 50}), "can wait"], [_air(e, "air_unbuild", {"floor_id": int(c.floor)}), "Nothing is waiting"]]:
		var got := w.preview_command(pair[0])
		check(got.contains(pair[1]), "%s %s: '%s'" % [pair[0].type, pair[0].get("kind", ""), got])
	var off := _world()
	check_eq(off.preview_command({"type": "air_home", "issuer": 0, "craft_ids": [1]}), AirTube13.NOT_ON, "no rule, no orders")
	check(not off.sys_state.has(AirWing13.KEY), "and no state")


func test_saved_in_a_launch_a_mission_and_a_landing() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	var g := _craft(w, e, G)
	var ids := _squad(w, e, 6)
	var t := _target(w, _spot(w, e, 20))
	_ok(w, _to(g, "air_load", {"troop_ids": ids}), "load")
	_ok(w, _fly(g, "drop", {"target": _spot(w, e, 15)}), "drop")
	_ok(w, _fly(c, "strike", {"target_id": int(t.id)}), "strike")
	var marks := {"launch": func(): return c.state == "launch" and c.has("moved"), "mission": func(): return c.state == "out" and String(c.leg) in ["station", "run"], "drop": func(): return String(g.leg) == "jump",
		"landing": func(): return c.state == "sink" or g.state == "lift_down"}
	var saved := {}
	var hashes := {}   # tick -> hash of the match that is never saved, every 50 ticks
	for what in marks:
		for i in 4000:
			if marks[what].call():
				break
			_go(w, 1)
			if w.tick % 50 == 0:
				hashes[w.tick] = w.state_hash()
		if not check(marks[what].call(), "the match reaches a %s within 4000 ticks" % what):
			continue
		var path := "user://wing13-%s.sav" % what
		check_eq(SaveSystem.save(w, path), "", "save")
		var loaded: SimWorld = SaveSystem.load(path)
		DirAccess.remove_absolute(path)
		if not check(loaded != null, "loads"):
			return
		check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % what)
		saved[what] = loaded
	for i in 700:
		_go(w, 1)
		if w.tick % 50 == 0:
			hashes[w.tick] = w.state_hash()
	for what in saved:   # every loaded match against the one that was never saved
		var compared := 0
		while saved[what].tick < w.tick and first_error == "":
			saved[what].run_ticks(1)
			if hashes.has(saved[what].tick):
				compared += 1
				if not check_eq(saved[what].state_hash(), hashes[saved[what].tick], "%s: equal hash with the live match at tick %d" % [what, saved[what].tick]):
					break
		check(compared >= 14, "%s: compared %d times" % [what, compared])
		check_eq(Network13.count_check(saved[what]), [], "%s: sound" % what)
	_books_ok()


func test_tick_cost_with_full_hangars() -> void:
	var w := _air_world()
	var e := _base(w)
	for floor in [G, W]:
		_fac(w, e, floor).halls = 2
		while AirWing13.free_place(w, _fac(w, e, floor)) >= 0:
			_craft(w, e, floor)
	var n: int = w.sys_state[AirWing13.KEY].crafts.size()
	var crafts: Array = AirWing13.crafts_of(w, _floor_id(e, W)).slice(0, 6)
	for c in crafts:
		_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 15)}), "patrol")
	w.run_ticks(1500)
	var total := 0
	var worst := 0
	var each: Array = []
	for i in 1000:
		w.tick += 1
		var t0 := Time.get_ticks_usec()
		AirWing13.tick(w)
		t0 = Time.get_ticks_usec() - t0
		total += t0
		worst = maxi(worst, t0)
		each.append(t0)
	each.sort()
	print("WING13_COST tick average %.4f ms, median %.4f, 99 percent under %.3f, worst %.3f ms; %d aircraft, %d outside" % [total / 1000.0 / 1000.0, each[500] / 1000.0, each[990] / 1000.0, worst / 1000.0, n, AirWing13.flying(w).size()])
	check(total / 1000000.0 < 1.0, "under a millisecond on average")


func test_practice_base() -> void:
	var w := make_world({"network13": true, "airwing13": true, "practice13": true, "practice13_s5": true, "seed": 1})
	var list := AirWing13.list(w, 0)
	for type in {"basilisk": 6, "wyvern": 3, "gryphon": 2, "seraph": 2}:
		check_eq(list.filter(func(x): return Craft13.craft(w, int(x.id)).type == type).size(), {"basilisk": 6, "wyvern": 3, "gryphon": 2, "seraph": 2}[type], "%ss in their hangar" % type)
	check_eq(w.sys_state[AirWing13.KEY].floors.size(), 4, "all four factories have their record")
	list = list.filter(func(x): return Craft13.craft(w, int(x.id)).type == "wyvern")
	var e: Dictionary = w.entities[int(list[0].building_id)]
	var c := Craft13.craft(w, int(list[0].id))
	check_eq(w.preview_command(_fly(c, "move", {"target": _spot(w, e, 10)})), "", "and they can be sent")
	for r in w.sys_state[AirWing13.Basilisk13.KEY].ramps.values():
		check(int(r.portal) >= 0, "the ramp portal stands")
	for f in AirWing13.Furies13.state(w).floors.values():
		check_eq(int(f.made), 120, "Furies in the store")
	check(int(AirWing13.Stores13.of(w, int(e.id)).shelf) > 0, "ammo in the deep stores")
	check(SimWorld.Airdef.radar_covers(w, 0, e.pos), "a radar watches the sky")
	check_eq(int(AirWing13.Hospital13.of(w, int(e.id)).doses), 40, "the hospital's shelves are full")
	check_eq(w.sys_state.medical.wounded.size(), 4, "four wounded in the field")
	var hurt: Array = w.sys_state.medical.wounded.keys()
	w.run_ticks(200)
	check_eq(Network13.count_check(w), [], "sound")
	for f in w.sys_state[AirWing13.KEY].floors.values():
		if String(f.type) != "air_seraph":   # those come only from the bought module
			check_eq(w.preview_command(_air(e, "air_build", {"floor_id": int(f.id), "count": 2})), "", "%s: there is supply to build more" % f.type)
	w.run_ticks(1700)
	check_eq(AirWing13.Hospital13.units(w).size() + (e.understrike_infantry as Array).filter(func(u): return hurt.has(int(u.id))).size(), 4, "a Seraph brings them in by itself")
	check(SimWorld.Airdef.radar_covers(w, 0, e.pos), "the radar has its power")


## A shallow floor's deck still slides in when its aircraft is out already (Plan.where).
func test_out_is_out_from_a_shallow_floor() -> void:
	var w := _air_world()
	var e := _base(w)
	var id := int(AirTube13.book(w, 0, int(e.id), "launch", Plan.launch(1), {"floor": 1}).id)
	var after := 0
	for i in 400:
		_go(w, 1)
		var b := AirTube13.booking(w, int(e.id), id)
		if not b.is_empty() and int(b.start) >= 0 and w.tick >= int(b.cross[1]) and w.tick < int(b.end):
			after += 1
			check_eq(float(b.depth), -1.0, "it is outside, not on its floor again")
	check(after > 0, "the deck runs on after the portal (%d ticks)" % after)


func test_no_power_is_half_pace_and_a_shut_floor_stands_still() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, W)
	_ok(w, _fly(c, "move", {"target": _spot(w, e, 10)}), "move")
	_until(w, 20, "the cart takes it", func(): return c.state == "tow")
	var left := int(c.t)
	_go(w, 20)
	check_eq(left - int(c.t), 20, "with power, tick by tick")
	e.understrike_floors[1].room.enabled = false
	for id in w.entities:
		var b: Dictionary = w.entities[id]
		if b.kind == "building" and int(b.owner) == 0 and int(Content.building(String(b.def)).get("power", 0)) > 0:
			b.built = false
	_go(w, 2)
	check(not Understrike.bunker_has_power(w, e), "the power is out")
	left = int(c.t)
	_go(w, 20)
	check_eq(left - int(c.t), 10, "without it, half pace, never a stop")
	e.understrike_floors[W].repair_ticks = 100000
	_go(w, 1)
	left = int(c.t)
	_go(w, 20)
	check_eq(int(c.t), left, "a damaged sector stands still")
	check(String(_fac(w, e, W).off) != "", "and says why: %s" % _fac(w, e, W).off)


func test_a_return_makes_way_for_booked_launches() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _out(w, e, W)
	for i in 14:
		AirTube13.book(w, 0, int(e.id), "launch", Plan.launch(3), {"who": 9000 + i, "floor": 3, "not_before": w.tick + 60 + i * 120})
	_ok(w, _to(c, "air_home"), "home")
	_go(w, 1200, func(): return c.state in ["sink", "lift_down"])
	check_eq(String(c.state), "lift_down", "launches are booked: it takes the pad")
	_home(w, c, 1500, "stowed")
	_books_ok()


## The rounds of a floor (every 5 or 20 ticks) come once each, with power and without, when only the even ticks are worked.
func test_every_round_comes_once() -> void:
	for every in [5, 20]:
		for id in 4:
			for power in [true, false]:
				var rounds := {}
				for tick in 400:
					if (power or tick % 2 == 0) and AirWing13.turn(tick + id, every, power):
						var k: int = (tick + id) / every
						rounds[k] = int(rounds.get(k, 0)) + 1
				check(rounds.values().all(func(n): return n == 1) and rounds.size() >= 400 / every, "every %d, id %d, power %s: %d rounds" % [every, id, power, rounds.size()])


## What puts a hangar on alert is the nearest enemy its side sees.
func test_the_nearest_enemy_in_sight() -> void:
	var w := _air_world()
	var e := _base(w)
	var at := _spot(w, e, 10)
	w.spawn_unit("recon", 0, at)
	var far := w.spawn_unit("rifleman", 1, at + Vector2(6, 0))
	var near := w.spawn_unit("rifleman", 1, at + Vector2(3, 0))
	w.spawn_unit("rifleman", 0, at + Vector2(1, 0))
	w.run_ticks(2)
	var d := AirWing13.Attack13.closest(w, 0, at, 30.0)
	check(absf(d - at.distance_to(w.entities[near].pos)) < 0.01, "the near one: %.2f" % d)
	w.destroy(near, "test", 0)
	d = AirWing13.Attack13.closest(w, 0, at, 30.0)
	check(absf(d - at.distance_to(w.entities[far].pos)) < 0.01, "then the other: %.2f" % d)
	check_eq(AirWing13.Attack13.closest(w, 0, at, 2.0), INF, "nobody that close")


## Two Wyverns against one guarded-by-nobody building: both hover at stand-off range, each in a place where it can turn and fire.
func test_two_hover_and_both_fire() -> void:
	var w := _air_world()
	var e := _base(w)
	var t := _target(w, _spot(w, e, 22), "generator", 60000.0)
	var two := [_craft(w, e, W), _craft(w, e, W)]
	for c in two:
		_ok(w, _fly(c, "strike", {"target_id": int(t.id), "mode": "hover"}), "strike")
	var shots := {}
	_go(w, 1200, func():
		for ev in w.events:
			if ev.type == "ShotFired" and int(ev.target) == int(t.id):
				shots[int(ev.shooter)] = true
		return shots.size() == 2)
	check_eq(shots.size(), 2, "both fired (%s)" % [two.map(func(c): return [c.leg, c.v, w.entities.get(int(c.id), {}).get("pos")])])


func test_height_bands() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _out(w, e, G)
	var u: Dictionary = w.entities[int(c.id)]
	check_eq(AirWing13.flying(w), [int(c.id)], "enemy interceptors find it")
	check_eq(String(u.band13), "air_mid", "the Gryphon cruises in the middle band")
	var reach := func(gun: Dictionary) -> Array:
		return ["air_low", "air_mid", "air_high"].filter(func(band):
			u.band13 = band
			return SimWorld.Air.can_target(gun, u))
	check_eq(reach.call({"class": "small_arms", "anti_air_low": true}), ["air_low"], "rifle fire reaches the low band only")
	check_eq(reach.call({"class": "autocannon", "anti_air_low": true}), ["air_low", "air_mid"], "cannon the middle too")
	check_eq(reach.call({"class": "at", "anti_air": true, "anti_air_high": true}), ["air_low", "air_mid", "air_high"], "real anti-air every band")
	_ok(w, _to(c, "air_home"), "home")
	_home(w, c, 2500, "stowed")
	check_eq(AirWing13.flying(w), [], "and nobody finds it below")
