extends "res://tests/test_base.gd"
## G12 slice 5a (owner, 2026-12-03): the Gorilla Brute fights with its fists (sim/systems/brute12.gd, unit key slam12).

const Brute12 = preload("res://sim/systems/brute12.gd")
const Blast8 = preload("res://sim/systems/blast8.gd")


func _world() -> SimWorld:
	return SimWorld.new_match(SimWorld.default_config())


func _mid(w: SimWorld) -> Vector2:
	return Vector2(w.map.w, w.map.h) * 0.5


func test_brute_has_fists_and_no_ammunition() -> void:
	for id in ["g71_m_brute", "g71_m_brute_alpha"]:
		var d: Dictionary = Content.unit(id)
		check(not d.has("ammo_max"), "%s carries no ammunition" % id)
		check(float(d.get("slam12", {}).get("radius", 0.0)) > 0.0, "%s has a slam radius" % id)
		check(float(d.slam12.throw_m) > float(d.slam12.throw_edge), "%s throws furthest at the centre" % id)
	check(Brute12.rules_of("rifleman").is_empty(), "an ordinary unit has no slam")


func test_ground_slam_throws_enemy_soldiers_back() -> void:
	var w := _world()
	var mid := _mid(w)
	var b: int = w.spawn_unit("g71_m_brute", 1, mid)
	var near: Array = []
	for i in 4:
		near.append(w.spawn_unit("rifleman", 0, mid + Vector2(1.6, (i - 1.5) * 0.7)))
	var far: int = w.spawn_unit("rifleman", 0, mid + Vector2(9.0, 0.0))
	var friend: int = w.spawn_unit("m_scout_crawler", 1, mid + Vector2(1.2, 2.0))
	var slam := {}
	for i in 1200:
		w.step()
		for ev in w.events:
			if String(ev.type) == "BruteSlam" and String(ev.kind) == "ground" and int(ev.thrown) > 0:
				slam = ev
		if not slam.is_empty():
			break
	if not check(not slam.is_empty(), "the Brute slams the ground and throws someone"):
		return
	check_eq(int(slam.id), b, "the slam is the Brute's")
	var fl: Dictionary = w.sys_state.get("blast8", {}).get("fl", {})
	check(fl.size() >= 1, "thrown soldiers are in flight")
	check(not fl.has(far), "a soldier outside the radius stays put")
	check(not fl.has(friend), "the Brute's own side is not thrown")
	for id in fl:
		check(near.has(int(id)), "only soldiers near the impact fly (%d)" % int(id))
		var from := Vector2(float(fl[id][0]), float(fl[id][1]))
		var end := Vector2(float(fl[id][2]), float(fl[id][3]))
		var bp: Vector2 = w.entities[b].pos
		check(end.distance_to(bp) > from.distance_to(bp), "soldier %d lands further from the Brute" % int(id))


func test_wall_slam_throws_nobody() -> void:
	var w := _world()
	var mid := _mid(w)
	var b: int = w.spawn_unit("g71_m_brute", 1, mid)
	var s: int = w.spawn_unit("rifleman", 0, mid + Vector2(1.0, 0.0))
	var hq: Dictionary = w.buildings_of(0, Content.role(String(w.factions[0].faction_def), "hq"))[0]
	Brute12._slam(w, w.entities[b], hq)
	var got := {}
	for ev in w.events:
		if String(ev.type) == "BruteSlam":
			got = ev
	check_eq(String(got.get("kind", "")), "wall", "a blow on a building is a wall slam")
	check(not Blast8.flying(w, s), "a wall slam throws nobody")


func test_slam_event_carries_what_the_view_draws() -> void:
	var w := _world()
	var mid := _mid(w)
	var b: int = w.spawn_unit("g71_m_brute", 1, mid)
	var s: int = w.spawn_unit("rifleman", 0, mid + Vector2(1.5, 0.0))
	Brute12._slam(w, w.entities[b], w.entities[s])
	var got := {}
	for ev in w.events:
		if String(ev.type) == "BruteSlam":
			got = ev
	check_eq(String(got.get("kind", "")), "ground", "a blow on a unit is a ground slam")
	check_eq(float(got.get("radius", 0.0)), float(Content.unit("g71_m_brute").slam12.radius), "the event gives the ring its radius")
	check(got.get("pos") is Vector2, "the event says where the fists landed")
	var src := FileAccess.get_file_as_string("res://presentation/view/fx_layer.gd")
	check(src.contains('"BruteSlam": 1') and src.contains("slam12_made.ground += 1"), "the effects layer draws the slam")
