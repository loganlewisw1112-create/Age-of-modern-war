extends "res://tests/air13c_base.gd"
## G13 slice 5 AIR-05: the Basilisk's own ramp, the catapult rhythm, the scramble, its hunts, the return track, and its own orders.


## An enemy aircraft of side 1 in the air there, seen by side 0.
func _bandit(w: SimWorld, at: Vector2, def := "g7_a_strike_drone", hp := 60.0) -> Dictionary:
	var t: Dictionary = w.entities[w.spawn_unit(def, 1, at)]
	t.hp = hp
	t.max_hp = maxf(hp, float(t.max_hp))
	t.stance = "hold"
	return t


func test_ramp_portal_comes_with_the_floor() -> void:
	var w := _air_world()
	var e := _base(w)
	AirTube13.build_floor_now(w, e, e.understrike_floors[B], "air_basilisk")
	_until(w, 40, "its ramp portal is begun", func(): return not Basilisk13.ramp(w, _floor_id(e, B)).get("job", {}).is_empty())
	var r := Basilisk13.ramp(w, _floor_id(e, B))
	var site: Dictionary = w.entities[int(r.job.site)]
	check(site.pos.y < e.pos.y, "north of the entrance")
	check(String(w.preview_command(_fl(e, B, "air_scramble"))).begins_with("The ramp portal is being built"), "no scramble without it")
	_until(w, 1500, "it is built", func(): return int(r.portal) >= 0)
	check(w.tick >= int(C5.part("ramp").ticks), "it took its time")
	check_eq(String(w.entities[int(r.portal)].def), C5.RAMP, "a building of its own")
	check(not AirTube13.found_by(w, 1, int(r.portal)), "nobody knows it yet")
	check(not SimWorld.Fog.entity_visible(w, 1, w.entities[int(r.portal)]), "and side 1 does not see it")


func test_catapult_every_four_seconds() -> void:
	var w := _air_world()
	var e := _full(w)
	var list := _hawks(w, e, 4)
	check_eq(w.preview_command(_fl(e, B, "air_scramble", {"count": 9, "target": _spot(w, e, 12)})), "", "more than there are: all of them")
	_ok(w, _fl(e, B, "air_scramble", {"target": _spot(w, e, 12)}), "scramble")
	var out := {}
	for i in 1200:
		_go(w, 1)
		for c in list:
			if not out.has(c.id) and c.state in ["rise", "out"]:
				out[c.id] = w.tick
		if out.size() == 4:
			break
	check_eq(out.size(), 4, "all four are shot out")
	var at: Array = out.values()
	at.sort()
	for i in 3:
		check_eq(int(at[i + 1]) - int(at[i]), 80, "one every four seconds")
	var tube := AirTube13.tube_of(w, int(e.id))
	check(tube.lanes[AirTube13.CENTRAL].rows.is_empty(), "the central tube is not used")
	_go(w, 100)
	check(list.all(func(c): return c.state == "out" and c.act == "mission"), "they patrol")
	check(int(list[0].alt) > 100, "up high")


func test_a_return_and_a_launch_side_by_side() -> void:
	var w := _air_world()
	var e := _full(w)
	var list := _hawks(w, e, 3)
	_ok(w, _fly(list[0], "patrol", {"target": _spot(w, e, 8)}), "patrol")
	_until(w, 600, "it is outside", func(): return list[0].state == "out")
	_go(w, 60)
	_ok(w, _to(list[0], "air_home"), "home")
	_until(w, 1200, "it comes in by the hatch", func(): return list[0].state == "sink")
	var started: int = w.tick
	_ok(w, _fl(e, B, "air_scramble", {"target": _spot(w, e, 8)}), "and the others go")
	var track := 0
	var both := false
	for i in 400:
		_go(w, 1)
		track = maxi(track, int(Basilisk13.page(w, list[0]).track))
		both = both or list[0].state == "sink" and list[1].state in ["launch", "rise"]
		if list[0].state in ["stowed", "service", "tow"] and list[1].state == "out":
			break
	check(track > 60, "its way down the return track is told (%d percent)" % track)
	check(not list[0].state in ["sink", "out"], "it is back in its store")
	check_eq(int(C5.craft("basilisk").catapult.sink) * 2 + int(C5.craft("basilisk").catapult.track), 120, "six seconds from the hatch to the store")
	check(w.tick - started < 400, "the return did not block the ramp")
	_until(w, 1500, "refuelled and rearmed", func(): return list[0].state == "stowed" and Craft13.can_fly(list[0]))
	check(int(list[0].am.missiles) == 4 and int(list[0].am.gun) == 200, "full")
	_books_ok()


## The plan itself: who comes home leaves the ramp after two seconds, whatever the return track still does with it.
func test_the_return_track_leaves_the_ramp_free() -> void:
	var w := _air_world()
	var e := _full(w)
	var back := AirTube13.book(w, 0, int(e.id), "return", Basilisk13.return_rel(B), {"who": 1, "floor": B, "lane": Basilisk13.LANE})
	var next := AirTube13.book(w, 0, int(e.id), "return", Basilisk13.return_rel(B), {"who": 2, "floor": B, "lane": Basilisk13.LANE})
	var out := AirTube13.book(w, 0, int(e.id), "launch", Basilisk13.launch_rel(B), {"who": 3, "floor": B, "lane": Basilisk13.LANE})
	check(int(next.start) - int(back.start) <= 60, "the next one follows within three seconds (%d)" % (int(next.start) - int(back.start)))
	check(int(out.start) - int(next.start) <= 60, "and a launch right behind it (%d)" % (int(out.start) - int(next.start)))


func test_scramble_by_itself_kills_and_comes_home() -> void:
	var w := _air_world()
	var e := _full(w)
	var list := _hawks(w, e, 5)
	_go(w, 100)
	check(list.all(func(c): return c.state == "stowed"), "nothing flies without a threat")
	w.spawn_unit("recon", 0, _spot(w, e, 16))
	var t := _bandit(w, _spot(w, e, 18), "b_gunship", 200.0)
	_until(w, 60, "the scramble", func(): return _seen("AirScramble") > 0)
	check_eq(list.filter(func(c): return bool(c.go) or c.state != "stowed").size(), 2, "two for one threat")
	_until(w, 1500, "it is shot down", func(): return not w.entities.has(int(t.id)))
	_until(w, 3000, "all are home again", func(): return list.all(func(c): return c.state == "stowed"))
	check_eq(Basilisk13.ramp(w, _floor_id(e, B)).near, -1, "calm")
	_books_ok()


func test_rule_all_and_auto_off_and_locked() -> void:
	var w := _air_world()
	var e := _full(w)
	var list := _hawks(w, e, 5)
	check_eq(w.preview_command(_fl(e, B, "air_rule", {"rule": "match"})), "This order already stands.", "the rule stands")
	_ok(w, _fl(e, B, "air_rule", {"rule": "all"}), "all")
	_ok(w, _to(list[0], "air_ready", {"level": "stowed", "lock": true}), "one is held back")
	_ok(w, _fl(e, B, "air_auto", {"on": false}), "no scramble by itself")
	w.spawn_unit("recon", 0, _spot(w, e, 16))
	var t := _bandit(w, _spot(w, e, 18), "g7_a_strike_drone", 4000.0)
	_go(w, 100)
	check(list.all(func(c): return Craft13.below(c) and not bool(c.go)), "auto off: they stay")
	check_eq(int(Basilisk13.ramp(w, _floor_id(e, B)).seen), 1, "but the threat is told")
	_ok(w, _fl(e, B, "air_auto", {"on": true}), "auto on")
	_go(w, 40)
	check_eq(list.filter(func(c): return bool(c.go) or c.state != "stowed").size(), 4, "every ready one but the one held back")
	check(not bool(list[0].go), "it stays")
	w.destroy(int(t.id), "test", 0)


func test_missiles_on_their_way_are_shot_down() -> void:
	var w := _air_world()
	var e := _full(w)
	var list := _hawks(w, e, 2)
	_ok(w, _fly(list[0], "patrol", {"target": e.pos + Vector2(2, -2)}), "patrol")
	_ok(w, _fly(list[1], "patrol", {"target": e.pos + Vector2(-2, -2)}), "patrol")
	_until(w, 900, "both stand over the bunker", func(): return list.all(func(c): return c.state == "out" and c.act == "mission"))
	var src: Dictionary = w.entities[w.spawn_unit("rifleman", 1, _spot(w, e, 40))]
	var hits := 0
	for i in 6:
		Strikes._launch_shot(w, src, e.pos, "cruise", 200, "g5_drone_strike")
		_go(w, 210, func(): return w.events.any(func(x): return x.type == "StrikeIntercepted"))
		if _seen("StrikeIntercepted") > 0:
			hits += 1
			check((w.sys_state.strikes.shots as Array).is_empty(), "shot down, it flies no further")
		_go(w, 100)
	check(hits >= 2, "at least two of six missiles are stopped (%d)" % hits)
	check_eq(int(w.sys_state.strikes.intercepted), hits, "counted once each")


func test_tactics_by_target() -> void:
	var c := {"id": 4, "alt": 600}
	var e := {"pos": Vector2(10, 10)}
	var t := {"pos": Vector2(20, 10), "alt": 100, "facing": PI, "fast": true, "moving": true}
	check_eq(Basilisk13.tactic(c, e, t), "head", "a fast one: head-on, then off")
	t.fast = false
	check_eq(Basilisk13.tactic(c, e, t), "dive", "a slow one ahead, far below: a dive")
	t.facing = 0.0
	check_eq(Basilisk13.tactic(c, e, t), "tail", "a slow one that flies away: from behind")
	c.alt = 200
	t.facing = PI
	check_eq(Basilisk13.tactic(c, e, t), "tail", "too low for a dive: around it, from behind")


func test_intercept_order_and_what_it_refuses() -> void:
	var w := _air_world()
	var e := _full(w)
	var c: Dictionary = _hawks(w, e, 1)[0]
	_ok(w, _fl(e, B, "air_auto", {"on": false}), "by hand")
	var at := _spot(w, e, 14)
	w.spawn_unit("recon", 0, at + Vector2(0, 5))
	var ground: Dictionary = w.entities[w.spawn_unit("rifleman", 1, at)]
	ground.hp = 100000.0
	var t := _bandit(w, at + Vector2(1, 0), "a_interceptor", 500.0)
	w.run_ticks(5)
	check_eq(w.preview_command(_fly(c, "intercept", {"target_id": int(ground.id)})), "The Basilisk only attacks what flies.", "not a soldier")
	check(String(w.preview_command(_fly(c, "strafe", {"target": at}))) != "", "no attack on the ground")
	_ok(w, _fly(c, "intercept", {"target_id": int(t.id)}), "intercept")
	var legs := {}
	var stray := 0
	for i in 2500:
		_go(w, 1)
		stray += evs.filter(func(x): return x.type == "ShotFired" and int(x.shooter) == int(c.id) and int(x.target) == int(ground.id)).size()
		legs[String(c.leg)] = true
		if not w.entities.has(int(t.id)):
			break
	check(not w.entities.has(int(t.id)) or int(t.hp) < 500, "hit")
	check(legs.has("head") and legs.has("break"), "head-on and off to the side (%s)" % [legs.keys()])
	check_eq(stray, 0, "the soldier was left alone")


func test_ramp_lost_jammed_broken_and_built_again() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk"], false)
	var list := _hawks(w, e, 2)
	var id := _floor_id(e, B)
	var r := Basilisk13.ramp(w, id)
	check(not Basilisk13.damage_ramp(w, id, 700), "not yet")
	check(Basilisk13.damage_ramp(w, id, 200), "the ramp tube breaks")
	_ok(w, _fly(list[0], "patrol", {"target": _spot(w, e, 8)}), "an order still stands")
	_go(w, 200)
	check(Craft13.below(list[0]) and list[0].state != "launch", "nothing is shot out of a broken ramp")
	_until(w, 400, "mended by half", func(): return not bool(r.broken))
	_until(w, 600, "and out", func(): return list[0].state == "out")
	w.entities[int(r.portal)].hp = 600.0
	_go(w, 2)
	check(bool(r.low), "under a third: jammed")
	w.destroy(int(r.portal), "test", 1)
	_go(w, 2)
	check_eq(int(r.portal), -1, "lost")
	check_eq(w.preview_command(_fl(e, B, "air_scramble", {"target": _spot(w, e, 8)})), "The ramp portal is not built.", "and said")
	_ok(w, _to(list[0], "air_home"), "home")
	_go(w, 400)
	check(list[0].state != "stowed", "it cannot get in there")
	var before := int(w.factions[0].credits)
	_ok(w, _fl(e, B, "air_ramp"), "build it again")
	_go(w, 2)
	check(before - int(w.factions[0].credits) >= 690, "paid")
	check_eq(w.preview_command(_fl(e, B, "air_ramp")), "Crews are already building it.", "once")
	_until(w, 1600, "it stands again", func(): return int(r.portal) >= 0)
	_until(w, 2500, "and the aircraft is home", func(): return Craft13.below(list[0]) or not w.sys_state[AirWing13.KEY].crafts.has(int(list[0].id)))
	_books_ok()


## With its ramp portal gone it comes down by the pad lift, where there is one.
func test_the_pad_is_its_second_way_home() -> void:
	var w := _air_world()
	var e := _full(w)
	var c: Dictionary = _hawks(w, e, 1)[0]
	_ok(w, _fly(c, "patrol", {"target": _spot(w, e, 8)}), "patrol")
	_until(w, 600, "out", func(): return c.state == "out")
	w.destroy(int(Basilisk13.ramp(w, _floor_id(e, B)).portal), "test", 1)
	_ok(w, _to(c, "air_home"), "home")
	_until(w, 1500, "on the pad lift", func(): return c.state == "lift_down")
	_until(w, 1500, "in its store", func(): return c.state in ["stowed", "service"])
	_books_ok()


func test_found_only_when_open_or_from_close_by() -> void:
	var w := _air_world()
	var e := _full(w)
	var c: Dictionary = _hawks(w, e, 1)[0]
	var r := Basilisk13.ramp(w, _floor_id(e, B))
	var hatch: Dictionary = w.entities[int(r.portal)]
	hatch.hp = hatch.max_hp
	var scout: Dictionary = w.entities[w.spawn_unit("recon", 1, hatch.pos + (Vector2(w.map.w, w.map.h) / 2.0 - hatch.pos).normalized() * 13.0)]
	scout.stance = "hold"
	scout.hp = 100000.0
	_go(w, 60)
	var close: Dictionary = w.entities[w.spawn_unit("recon", 1, hatch.pos + (scout.pos - hatch.pos).normalized() * 7.0)]
	close.stance = "hold"
	close.hp = 100000.0
	w.run_ticks(10)
	check(w.is_visible(1, hatch.pos), "side 1 sees the ground it lies in")
	check(not SimWorld.Fog.entity_visible(w, 1, hatch), "but not the hatch")
	check(not AirTube13.found_by(w, 1, int(r.portal)), "a shut hatch is not seen from afar")
	_ok(w, _fly(c, "patrol", {"target": e.pos + Vector2(8, 8)}), "patrol")
	_until(w, 900, "an open one is", func(): return AirTube13.found_by(w, 1, int(r.portal)))
	check(not AirTube13.found_by(w, 1, int(e.id)), "the launch portal is still unknown")


func test_only_modern_humans_and_only_when_on() -> void:
	var w := _world()
	check(not w.sys_state.has(Basilisk13.KEY) and not w.sys_state.has(Stores13.KEY) and not w.sys_state.has(Furies13.KEY), "off: no state at all")
	for type in ["air_ramp", "air_scramble", "air_rule", "air_drone_build", "air_drone_launch", "air_lift", "air_first", "air_shelf"]:
		check(w.preview_command({"type": type, "issuer": 0, "building_id": 1, "floor_id": 1}) != "", "%s refused" % type)
	w = _air_world()
	var e := _full(w)
	w.factions[0].faction_def = "human_b"
	for type in ["air_ramp", "air_scramble", "air_rule", "air_drone_build", "air_drone_launch", "air_lift", "air_first", "air_shelf"]:
		check_eq(w.preview_command(_fl(e, B, type)), "Only Modern Human bunkers can do this.", type)


func test_saved_in_the_middle_of_a_catapult_shot() -> void:
	var w := _air_world()
	var e := _full(w)
	var list := _hawks(w, e, 4)
	w.spawn_unit("recon", 0, _spot(w, e, 16))
	_bandit(w, _spot(w, e, 18), "g7_a_strike_drone", 900.0)
	_ok(w, _fl(e, B, "air_scramble", {"target": _spot(w, e, 10)}), "scramble")
	_until(w, 600, "one is on the sled", func(): return list.any(func(c): return c.state == "launch" and c.has("moved")))
	check(list.any(func(c): return c.state in ["deck", "launch"] and not c.has("moved")), "others wait behind it")
	_saved_same(w, 800, "catapult")
	_books_ok()


func test_lost_with_its_bunker() -> void:
	var w := _air_world()
	var e := _full(w)
	_hawks(w, e, 2)
	var portal := int(Basilisk13.ramp(w, _floor_id(e, B)).portal)
	_go(w, 5)
	w.destroy(int(e.id), "test", 1)
	_go(w, 40)
	check(not w.entities.has(portal), "the ramp portal goes with the bunker")
	check(w.sys_state[Basilisk13.KEY].ramps.is_empty() and w.sys_state[Stores13.KEY].bunkers.is_empty(), "nothing is left in the state")
	check_eq(Network13.count_check(w), [], "sound")
