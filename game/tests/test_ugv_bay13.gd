extends "res://tests/test_base.gd"
## G13 slice 8 UGV-04 and UGV-05 (sim/systems/ugv_bay13.gd, ugv_tech13.gd): the UGV Bay with its slots, deck and lift, sortie, service,
## ramp and tunnel; the 27 role-track tiers and three global techs; Modern Human only; saves in the middle of each; picture states.

const SaveSystem = preload("res://sim/save_system.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const Bay13 = preload("res://sim/systems/ugv_bay13.gd")
const Tech13 = preload("res://sim/systems/ugv_tech13.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Combat = preload("res://sim/systems/combat.gd")
const G6Hooks = preload("res://sim/systems/g6_hooks.gd")
const Snap13 = preload("res://sim/systems/strike13_snap.gd")

const L := "a_ugv_l_picket"
const M := "a_ugv_m_picket"
const H := "a_ugv_h_picket"
const LS := "a_ugv_l_skyward"
const MS := "a_ugv_m_skyward"
const LB := "a_ugv_l_breaker"
const HB := "a_ugv_h_breaker"
const AT := Vector2i(30, 30)
const NEW_ORDERS := ["ugv_sortie", "ugv_deploy", "ugv_bay_auto", "ugv_bay_intake", "ugv_store", "ugv_silent", "ugv_fiber", "ugv_loiter"]


# ================================================================ helpers
func _field(extra := {}) -> SimWorld:
	var c := {"strike13": true}
	c.merge(extra, true)
	var w := make_world(c)
	var grass := PackedByteArray()
	grass.resize(w.map.terrain.size())
	grass.fill(Terrain.GRASS)
	w.map.terrain = grass
	for id in w.entities.keys():
		if w.entities[id].kind != "building":
			w.destroy(id, "test")
	Movement.on_terrain_changed(w)
	for fid in w.factions:
		w.factions[fid].pop = 0
		w.factions[fid].pop_cap_floor = 200
	w.credit(0, {"credits": 100000, "salvage": 100000, "ore": 100000, "ammo": 100000}, "test")
	w.run_ticks(2)
	return w


func _with_works(lvl := 1, extra := {}) -> Array:
	var w := _field(extra)
	for i in 3:
		w.spawn_building("generator", 0, Vector2i(20, 14 + 4 * i), true)
	w.spawn_building("motor_pool", 0, Vector2i(24, 14), true)
	var b: Dictionary = w.entities[w.spawn_building("a_ugv_works", 0, AT, true)]
	w.run_ticks(11)
	var row: Dictionary = w.sys_state.ugv13.works[int(b.id)]
	row.lvl = lvl
	while row.ln.size() < Ugv13.lines_at(lvl):
		row.ln.append({})
	return [w, b, row]


## [world, Works, Bay, Bay row]
func _with_bay(lvl := 1, works_lvl := 3, extra := {}) -> Array:
	var r := _with_works(works_lvl, extra)
	var w: SimWorld = r[0]
	var b: Dictionary = w.entities[w.spawn_building("a_ugv_bay", 0, AT + Vector2i(8, 0), true)]
	w.run_ticks(11)
	var row: Dictionary = w.sys_state.ugv13.bays[int(b.id)]
	row.lvl = lvl
	row.lift.top = int(lvl == 2)
	return [w, r[1], b, row]


## Puts n drones straight into the Bay (deck: L hulls upstairs).
func _fill(w: SimWorld, b: Dictionary, row: Dictionary, def: String, n: int, deck := false) -> Array:
	var ids := []
	for i in n:
		var e := _unit(w, def, 0, Vector2(50.5, 50.5))
		e.ugv13 = {"home": -1, "ln": true}
		Bay13.store(w, b, row, e)
		if deck:
			row.g.erase(e)
			row.d.append(e)
		ids.append(int(e.id))
	return ids


func _unit(w: SimWorld, def: String, fid: int, p: Vector2, order := "idle") -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_unit(def, fid, p)]
	e.order = {"type": order}
	return e


func _why(w: SimWorld, type: String, extra := {}, fid := 0) -> String:
	return w.preview_command({"type": type, "issuer": fid}.merged(extra))


func _do(w: SimWorld, type: String, extra := {}) -> String:
	var why := _why(w, type, extra)
	w.submit({"type": type, "issuer": 0}.merged(extra))
	w.step()
	return why


func _until(w: SimWorld, n: int, f: Callable) -> int:
	for i in n:
		if f.call():
			return i
		w.step()
	return n if f.call() else -1


func _events(w: SimWorld, n: int, type: String) -> Array:
	var out := []
	for i in n:
		w.step()
		for ev in w.events:
			if ev.type == type:
				out.append(ev.duplicate())
	return out


func _give(w: SimWorld, ids: Array, fid := 0) -> void:
	for id in ids:
		w.factions[fid].research.done.append(id)


## Every drone of side 0, wherever it is; fails when one is in two places.
func _all(w: SimWorld) -> Array:
	var ids := []
	for e in w.entities.values():
		if e.kind == "unit" and Ugv13.is_drone(e.def) and int(e.owner) == 0:
			ids.append(int(e.id))
	for e in Bay13.all_stored(w):
		ids.append(int(e.id))
	ids.sort()
	for i in range(1, ids.size()):
		check(ids[i] != ids[i - 1], "drone %d is in one place only" % ids[i])
	return ids


func _same_after_reload(w: SimWorld, n: int, what: String) -> void:
	var r := SaveSystem.decode_bytes(SaveSystem.encode_dict(w.to_dict()))
	var v: SimWorld = SimWorld.from_dict(r.get("body", r.get("dict", r)))
	if not check(v != null, "%s: loads" % what):
		return
	check_eq(v.state_hash(), w.state_hash(), "%s: loads equal" % what)
	for i in n:
		w.step()
		v.step()
		if v.state_hash() != w.state_hash():
			check(false, "%s: differs after %d ticks" % [what, i + 1])
			return


func check_near(got: float, want: float, eps: float, msg: String) -> void:
	check(absf(got - want) <= eps, "%s (got %s, expected %s)" % [msg, got, want])


# ================================================================ faction, off
func test_modern_human_only_and_off_without_the_rule() -> void:
	var off := _field({"strike13": false})
	for t in NEW_ORDERS:
		check_eq(_why(off, t), Strike13.NOT_ON, "%s: off" % t)
	check_eq(SimWorld.Construction.placement_error(off, 0, "a_ugv_bay", AT), Strike13.NOT_ON, "not placed")
	check_eq(off.spawn_building("a_ugv_bay", 0, AT, true), -1, "nor spawned")
	check(_why(off, "research", {"project": "ugv_mesh_relay"}) != "", "nor researched")
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	w.factions[1].faction_def = "machine"
	var foe := w.spawn_unit("mbt", 1, Vector2(90.5, 90.5))
	var post := w.spawn_building("generator", 1, Vector2i(90, 80), true)
	check(String(w.factions[1].faction_def) != "human_a", "side 1 is another faction")
	for t in NEW_ORDERS:
		var theirs: Dictionary = {"unit_ids": [foe]} if ["ugv_store", "ugv_silent", "ugv_fiber", "ugv_loiter"].has(t) else {"building_id": post}
		check_eq(_why(w, t, theirs, 1), Strike13.NOT_OURS, "%s: refused to another faction" % t)
	check_eq(SimWorld.Construction.placement_error(w, 1, "a_ugv_bay", AT), Strike13.NOT_OURS, "placing too")
	check_eq(w.spawn_building("a_ugv_bay", 1, Vector2i(60, 60), true), -1, "spawning too")
	check(_why(w, "research", {"project": "ugv_picket_weapon_t1"}, 1).contains("not available to your faction"), "research too")


func test_a_captured_bay_gives_the_taker_nothing() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	w.factions[1].faction_def = "machine"
	var ids := _fill(w, r[2], r[3], L, 4)
	r[2].owner = 1
	w.run_ticks(2)
	for id in ids:
		check(w.entities.has(id) and int(w.entities[id].owner) == 0, "drone %d is outside and still ours" % id)
		check_near(float(w.entities[id].hp), 95.0, 0.01, "at half health")
	check(not w.sys_state.ugv13.bays.has(int(r[2].id)), "the Bay has no row for them")
	for t in ["ugv_sortie", "ugv_deploy", "ugv_level"]:
		check_eq(_why(w, t, {"building_id": int(r[2].id), "exit_id": -1}, 1), Strike13.NOT_OURS, "%s refused" % t)


# ================================================================ placing
func test_placement_snaps_to_the_rollout_end_one_each() -> void:
	var r := _with_works()
	var w: SimWorld = r[0]
	w.fog[0].explored.fill(1)
	var C := SimWorld.Construction
	check_eq(C.placement_error(w, 0, "a_ugv_bay", AT + Vector2i(8, 0)), "", "on the +x end")
	for d in [Vector2i(9, 0), Vector2i(8, 1), Vector2i(-4, 0), Vector2i(0, 5)]:
		check_eq(C.placement_error(w, 0, "a_ugv_bay", AT + d), "The UGV Bay goes on the rollout end of a UGV Works.", "not at %s" % d)
	check_eq(Bay13.snap(w, 0, "a_ugv_bay", Vector2(41.0, 36.5)), AT + Vector2i(8, 0), "the ghost snaps from near by")
	check_eq(Bay13.snap(w, 0, "a_ugv_bay", Vector2(70.0, 70.0)), Vector2i(68, 68), "and follows the cursor far away")
	w.spawn_building("a_ugv_bay", 0, AT + Vector2i(8, 0), true)
	check_eq(C.placement_error(w, 0, "a_ugv_bay", AT + Vector2i(8, 0)), "This UGV Works already has a UGV Bay.", "one per Works")
	var none := _field()
	check_eq(C.placement_error(none, 0, "a_ugv_bay", AT), "Requires a completed UGV Works first.", "needs a Works")


# ================================================================ storing
func test_new_drones_roll_into_the_bay_and_count_once() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	w.submit({"type": "ugv_target", "issuer": 0, "building_id": int(r[1].id), "item": L, "count": 3})
	check(_until(w, 3000, func(): return r[3].g.size() == 3) >= 0, "three stored")
	w.run_ticks(600)
	check_eq(_all(w).size(), 3, "the stored ones count for the target: no fourth")
	check_eq(int(w.factions[0].pop), 3, "and for the population")
	check_eq(Bay13.used(r[3].g), 3, "three slots")
	_do(w, "ugv_bay_intake", {"building_id": int(r[2].id), "on": false})
	w.submit({"type": "ugv_target", "issuer": 0, "building_id": int(r[1].id), "item": L, "count": 4})
	check(_until(w, 1000, func(): return _all(w).size() == 4) >= 0, "a fourth is built")
	w.run_ticks(5)
	check_eq(r[3].g.size(), 3, "intake off: it stays outside")
	var out: Dictionary = w.entities[_all(w)[3]]
	check(not Rect2(Foot13.rect(r[2])).has_point(out.pos) and out.pos.x > 42.0, "it came out before the Bay's doors, not inside it")


func test_slots_and_a_full_ground_floor() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], H, 2)
	_fill(w, r[2], r[3], M, 2)
	check_eq(Bay13.used(r[3].g), 10, "2 x 3 + 2 x 2")
	var h := _unit(w, H, 0, Vector2(48.5, 32.5))
	var l := _unit(w, L, 0, Vector2(48.5, 34.5))
	w.run_ticks(11)
	check_eq(_why(w, "ugv_store", {"unit_ids": [int(h.id)]}), Bay13.W_FULL, "no 3 slots for an H")
	check_eq(_do(w, "ugv_store", {"unit_ids": [int(l.id)]}), "", "one for an L")
	check(_until(w, 200, func(): return not w.entities.has(int(l.id))) >= 0, "it drives in")
	check_eq(Bay13.used(r[3].g), 11, "one more slot")
	check(w.entities.has(int(h.id)), "the H stays outside")
	check_eq(_all(w).size(), 6, "nobody lost")


func test_an_order_on_the_way_cancels_the_storing() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	var l := _unit(w, L, 0, Vector2(58.5, 32.5))
	w.run_ticks(11)
	_do(w, "ugv_store", {"unit_ids": [int(l.id)]})
	w.run_ticks(5)
	w.submit({"type": "move", "issuer": 0, "unit_ids": [int(l.id)], "target": Vector2(58.5, 40.5)})
	w.run_ticks(400)
	check(w.entities.has(int(l.id)) and not l.ugv13.has("bay"), "it went where it was told")


# ================================================================ deck and lift
func test_level_two_adds_the_deck_and_the_lift_fills_it() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	check_eq(_do(w, "ugv_level", {"building_id": int(r[2].id)}), "", "upgrade")
	check_eq(_why(w, "ugv_level", {"building_id": int(r[2].id)}), "An upgrade is already under way.", "once")
	w.run_ticks(40 * 20 + 1)
	check_eq(int(r[3].lvl), 2, "level 2 after 40 s")
	check_eq(Bay13.deck_bays(r[3]), 32, "32 bays")
	check_eq(_why(w, "ugv_level", {"building_id": int(r[2].id)}), "The UGV Bay is at its highest level.", "no level 3")
	_fill(w, r[2], r[3], L, 12)
	# ground full: down empty 6 s, up with two 6 s, until an H fits again (3 slots free)
	check_eq(_until(w, 2000, func(): return r[3].d.size() == 2), 2 * 120 + 1, "the first two are upstairs after two trips")
	w.run_ticks(1200)
	check_eq([r[3].g.size(), r[3].d.size()], [8, 4], "then the ground floor has room for an H hull")
	check_eq(_all(w).size(), 12, "all counted")


func test_only_l_hulls_ride_up_and_never_more_than_the_deck_holds() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], M, 5)
	_fill(w, r[2], r[3], L, 1)
	_fill(w, r[2], r[3], L, 32, true)
	w.run_ticks(600)
	check_eq(r[3].d.size(), 32, "a full deck takes no more")
	_do(w, "ugv_sortie", {"building_id": int(r[2].id), "role": "skyward"})
	r[3].d.pop_back()
	w.run_ticks(400)
	check_eq([r[3].d.size(), r[3].g.size()], [32, 5], "the L went up, the M hulls stay")
	check(r[3].d.all(func(e): return Bay13.hull(e) == "l"), "only L hulls on the deck")


func test_a_full_deck_leaves_in_the_time_of_the_spec() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], L, 32, true)
	w.submit({"type": "ugv_sortie", "issuer": 0, "building_id": int(r[2].id)})
	w.step()
	var trips := 0
	var was := 32
	var n := 0
	while Bay13.inside(r[3]).size() > 0 and n < 5000:
		w.step()
		n += 1
		if r[3].d.size() < was:
			trips += 1
			check(was - r[3].d.size() <= 2, "two a trip")
			was = r[3].d.size()
	check_eq(trips, 16, "16 trips down")
	check(n >= 31 * 120 and n <= 31 * 120 + 40, "31 trips of 6 s and the doors: %d ticks" % n)
	check_eq(_all(w).size(), 32, "all of them outside")


# ================================================================ sortie, ramp
func test_sortie_by_role_ground_floor_first() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], LS, 2)
	_fill(w, r[2], r[3], L, 2)
	var up := _fill(w, r[2], r[3], L, 2, true)
	check_eq(_why(w, "ugv_sortie", {"building_id": int(r[2].id), "role": "breaker"}), "No Breaker is stored here.", "none of that role")
	check_eq(_do(w, "ugv_sortie", {"building_id": int(r[2].id), "role": "picket"}), "", "Pickets out")
	check_eq(_why(w, "ugv_sortie", {"building_id": int(r[2].id), "role": "picket"}), "They are on their way out.", "asked twice")
	w.run_ticks(30)
	check_eq(r[3].g.map(func(e): return e.def), [LS, LS], "the ground Pickets are out, the Skywards stay")
	check(not w.entities.has(up[0]), "the deck waits for the lift")
	w.run_ticks(140)
	check(w.entities.has(up[0]) and w.entities.has(up[1]), "then comes down")
	w.run_ticks(400)
	for id in up:
		check(Vector2(w.entities[id].pos).distance_to(r[2].rally) < 3.0, "at the Bay's rally point")


func test_ramp_burst_only_at_level_two() -> void:
	for lvl in [1, 2]:
		var r := _with_bay(lvl)
		var w: SimWorld = r[0]
		w.spawn_building("a_ugv_works", 0, Vector2i(62, 36), true)   # keeps the link all the way
		w.run_ticks(11)
		r[2].rally = Vector2(80.5, 32.5)
		var id: int = _fill(w, r[2], r[3], H, 1)[0]
		w.submit({"type": "ugv_sortie", "issuer": 0, "building_id": int(r[2].id)})
		var plain := _unit(w, H, 0, Vector2(43.5, 42.5))
		w.submit({"type": "move", "issuer": 0, "unit_ids": [int(plain.id)], "target": Vector2(80.5, 42.5)})
		_until(w, 40, func(): return w.entities.has(id))
		var e: Dictionary = w.entities[id]
		w.run_ticks(15)
		var x0 := [float(e.pos.x), float(plain.pos.x)]
		w.run_ticks(20)
		check_near((e.pos.x - x0[0]) / (plain.pos.x - x0[1]), 1.6 if lvl == 2 else 1.0, 0.03, "level %d, against one on the open field" % lvl)
		e.ugv13.rb = w.tick + 1   # the 6 s are over
		w.run_ticks(2)
		check_eq(e.ugv13.has("rb"), false, "level %d: then it ends" % lvl)


# ================================================================ service
func test_badly_hit_drones_come_home_and_are_repaired() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	var a := _unit(w, H, 0, Vector2(50.5, 32.5))
	var b := _unit(w, L, 0, Vector2(50.5, 36.5))
	var c := _unit(w, L, 0, Vector2(50.5, 40.5))
	w.run_ticks(11)
	a.hp = 200.0   # 31 %
	a.comp.mobility = 40
	b.ammo = 0
	c.hp = 100.0   # 53 %: not bad enough
	var stock := w._balance(w.factions[0], "ammo")
	check(_until(w, 400, func(): return not w.entities.has(int(a.id)) and not w.entities.has(int(b.id))) >= 0, "both drive in")
	check(w.entities.has(int(c.id)), "the third does not")
	_until(w, 2000, func(): return not r[3].g.any(func(e): return Bay13.needs(w, e)))
	check_eq([float(a.hp), int(a.comp.mobility), int(b.ammo)], [640.0, 100, 240], "whole again")
	check_eq(stock - w._balance(w.factions[0], "ammo"), 240, "the rounds came out of the stock")
	check_eq(r[3].g.size(), 2, "they wait inside for a sortie")


func test_two_arms_and_their_time() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], L, 3)
	for e in r[3].g:
		e.hp = 90.0
	w.step()
	check_eq(r[3].g.filter(func(e): return e.ugv13.has("sv")).size(), 2, "two arms at level 1")
	w.run_ticks(8 * 20 + 97)
	check(r[3].g[0].hp < 190.0, "8 s swap and 5 s repair at 20 hp a second")
	w.run_ticks(3)
	check_eq(float(r[3].g[0].hp), 190.0, "done after 13 s")
	r[3].lvl = 2
	check_eq(Bay13.arms(r[3]), 4, "four at level 2")


func test_automatic_return_is_a_switch_and_an_order_wins() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	_do(w, "ugv_bay_auto", {"building_id": int(r[2].id), "on": false})
	var a := _unit(w, L, 0, Vector2(56.5, 32.5))
	w.run_ticks(11)
	a.hp = 20.0
	w.run_ticks(100)
	check(w.entities.has(int(a.id)) and a.order.type == "idle", "switched off: it stays")
	_do(w, "ugv_bay_auto", {"building_id": int(r[2].id), "on": true})
	w.run_ticks(12)
	check(a.ugv13.has("bay"), "switched on: it goes")
	w.submit({"type": "move", "issuer": 0, "unit_ids": [int(a.id)], "target": Vector2(48.5, 40.5)})
	w.run_ticks(300)
	check(w.entities.has(int(a.id)) and Vector2(a.pos).distance_to(Vector2(48.5, 40.5)) < 1.5, "an order after that counts")


# ================================================================ loss
func test_a_lost_bay_puts_everyone_out_at_half_health() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	var ids := _fill(w, r[2], r[3], L, 5, true) + _fill(w, r[2], r[3], H, 2)
	r[3].g[0].hp = 100.0
	w.submit({"type": "ugv_sortie", "issuer": 0, "building_id": int(r[2].id), "role": "picket"})
	w.run_ticks(45)   # both H hulls outside, two L hulls in the lift car
	check_eq(r[3].lift.e.size(), 2, "two are in the car")
	w.destroy(int(r[2].id), "killed", 1)
	w.run_ticks(2)
	check_eq(_all(w), ids, "all seven are outside")
	for id in ids.slice(0, 5):
		check_near(float(w.entities[id].hp), 95.0, 0.01, "half health")
	check(w.sys_state.ugv13.bays.is_empty(), "no row left")
	var ruin: Array = w.entities.values().filter(func(e): return e.kind == "wreck" and e.def == "a_ugv_bay")
	check_eq(int(ruin[0].get("level", 1)), 2, "the ruin shows level 2")


func test_stored_drones_cannot_be_hit() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], L, 3)
	for i in 4:
		_unit(w, "rifleman", 1, Vector2(46.5, 31.5 + i))
	w.run_ticks(60)
	check(r[3].g.all(func(e): return float(e.hp) == 190.0), "safe inside")


# ================================================================ tunnel
func test_tunnel_deploy_needs_level_and_an_own_exit_in_reach() -> void:
	var r := _with_bay()
	var w: SimWorld = r[0]
	_fill(w, r[2], r[3], L, 2)
	var near := w.spawn_building("a_understrike_entrance", 0, Vector2i(60, 40), true)
	var far := w.spawn_building("a_understrike_entrance", 0, Vector2i(38, 93), true)
	var a := {"building_id": int(r[2].id), "exit_id": near}
	check_eq(_why(w, "ugv_deploy", a), "Requires UGV Bay level 2.", "level")
	r[3].lvl = 2
	check_eq(_why(w, "ugv_deploy", a), "", "then allowed")
	check_eq(_why(w, "ugv_deploy", {"building_id": int(r[2].id), "exit_id": far}), "Too far: the tunnel reaches 60 tiles.", "60 tiles")
	check_eq(_why(w, "ugv_deploy", {"building_id": int(r[2].id), "exit_id": int(r[1].id)}), "Pick one of your UNDERSTRIKE entrances or FOBs.", "not any building")
	check_eq(Bay13.exits(w, r[2]).map(func(x): return int(x.id)), [near], "the card lists the one in reach")


func test_tunnel_deploy_time_and_relay_node() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	var ids := _fill(w, r[2], r[3], L, 2)
	var x: Dictionary = w.entities[w.spawn_building("a_understrike_entrance", 0, Vector2i(80, 40), true)]
	var n := Bay13.transit_ticks(r[2], x)
	check_eq(n, roundi((20.0 + Vector2(x.pos).distance_to(r[2].pos) * 0.3333) * 20.0), "20 s and a third of a second a tile")
	_do(w, "ugv_deploy", {"building_id": int(r[2].id), "exit_id": int(x.id)})
	w.run_ticks(20)
	check_eq([Bay13.inside(r[3]).size(), w.sys_state.ugv13.tun.size()], [0, 2], "both in the tunnel")
	check_eq(_all(w).size(), 2, "counted once")
	w.run_ticks(n + 12)
	for id in ids:
		check(w.entities.has(id) and Vector2(w.entities[id].pos).distance_to(x.pos) < 5.0, "up at the exit")
		check(Ugv13.linked(w, w.entities[id].ugv13), "linked on arrival")
	check_eq(w.sys_state.ugv13.nodes.size(), 1, "by one relay node")
	w.run_ticks(90 * 20 + 20)
	check_eq(w.sys_state.ugv13.nodes.size(), 0, "for 90 s")


func test_a_lost_exit_brings_them_back() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	var id: int = _fill(w, r[2], r[3], L, 1)[0]
	var x := w.spawn_building("a_understrike_entrance", 0, Vector2i(80, 40), true)
	_do(w, "ugv_deploy", {"building_id": int(r[2].id), "exit_id": x})
	w.run_ticks(10)
	w.destroy(x, "killed", 1)
	w.run_ticks(800)
	check(w.entities.has(id) and Vector2(w.entities[id].pos).distance_to(Bay13.door(r[2], 0)) < 3.0, "out at the Bay's doors")


# ================================================================ research
func test_research_rows_match_the_spec() -> void:
	var rows := Strike13.table("research")
	var ids := rows.keys().filter(func(k): return String(k).begins_with("ugv_"))
	check_eq(ids.size(), 30, "27 tiers and 3 global techs")
	for r in Ugv13.ROLES:
		for t in Tech13.TRACKS:
			for i in [1, 2, 3]:
				var p: Dictionary = rows["ugv_%s_%s_t%d" % [r, t, i]]
				check_eq([p.role, p.track, int(p.tier), int(p.facility_level)], [r, t, i, i], "%s %s %d" % [r, t, i])
				check_eq(int(p.cost.credits), [200, 400, 700][i - 1], "cost")
				check_eq(int(p.time), [30, 45, 60][i - 1], "time")
				check(not (p.effect as Dictionary).is_empty() and String(p.desc) != "", "has an effect and a description")
	for id in ids:
		check(not Content.table("research").has(id), "%s is not in the G12 table" % id)


func test_research_runs_in_the_works() -> void:
	var r := _with_works(1)
	var w: SimWorld = r[0]
	var bid := int(r[1].id)
	check_eq(_why(w, "research", {"project": "ugv_picket_armor_t2"}), "Requires research: Picket armour 1: Net kit", "the chain")
	check_eq(_why(w, "research", {"project": "ugv_mesh_relay", "building_id": bid}), "Requires UGV Works level 3.", "the level")
	check_eq(_do(w, "research", {"project": "ugv_picket_armor_t1", "building_id": bid}), "", "tier 1")
	check(_why(w, "research", {"project": "ugv_picket_weapon_t1", "building_id": bid}).begins_with("Already researching"), "one at a time")
	w.run_ticks(300)
	r[1].built = false   # the only Works is out: it pauses
	w.run_ticks(5)
	var p := float(w.factions[0].research.progress)
	w.run_ticks(20)
	check_eq(float(w.factions[0].research.progress), p, "paused without a Works")
	r[1].built = true
	w.run_ticks(320)
	check(w.factions[0].research.done.has("ugv_picket_armor_t1"), "done after 30 s of work")


func test_upgrade_numbers() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var p := _unit(w, L, 0, Vector2(50.5, 32.5))
	var s := _unit(w, MS, 0, Vector2(50.5, 36.5))
	var ls := _unit(w, LS, 0, Vector2(50.5, 38.5))
	var b := _unit(w, HB, 0, Vector2(50.5, 40.5))
	var tank := _unit(w, "mbt", 1, Vector2(100.5, 100.5))
	w.run_ticks(11)
	var acc := Ugv13.acc_mult(w, p)
	var ps := Combat.stats(p)
	var bs := Combat.stats(b)
	check_eq([G6Hooks.damage_mult(w, p, ps, tank), Tech13.speed_mult(w, p), Tech13.ammo_use(w, p), Ugv13.brace_ticks(w, b)], [1.0, 1.0, 1.0, 30], "nothing before")
	_give(w, ["ugv_picket_weapon_t1", "ugv_picket_weapon_t2", "ugv_picket_mobility_t1", "ugv_picket_mobility_t3", "ugv_breaker_weapon_t1", "ugv_breaker_weapon_t2",
		"ugv_skyward_weapon_t1", "ugv_picket_armor_t1", "ugv_picket_armor_t2"])
	check_near(Ugv13.acc_mult(w, p) / acc, 1.15, 1e-6, "accuracy + 15 %")
	check_near(G6Hooks.damage_mult(w, p, ps, tank), 1.2, 1e-6, "damage + 20 %")
	check_near(Tech13.ammo_use(w, p), 1.0 / 1.5, 1e-6, "ammunition + 50 %")
	check_near(Tech13.speed_mult(w, p), 1.1, 1e-6, "speed + 10 %")
	check_eq(Ugv13.auto_acc(w, p), 0.8, "autonomy kit")
	check_eq(Ugv13.brace_ticks(w, b), 15, "braces in half the time")
	check_near(Tech13.damage_mult(w, b, bs, tank), 1.25, 1e-6, "tandem warhead on heavy armour")
	check_eq(Tech13.damage_mult(w, b, bs, p), 1.0, "not on a light hull")
	check_near(Combat._rm(w, s, Combat.stats(s)), 1.2, 1e-6, "Skyward missile 10 + 2 tiles")
	check_eq(Tech13.range_mult(w, ls, Combat.stats(ls)), 1.0, "its gun keeps 7 tiles for ground targets")
	check_near(Tech13.damage_mult(w, tank, {"indirect": true, "cls": "artillery"}, p), 0.7, 1e-6, "net kit against shells")
	check_eq(Tech13.damage_mult(w, tank, {"indirect": false, "cls": "at"}, p), 1.0, "not against a flat shot")
	p.hp = 95.0
	w.run_ticks(11)
	check_eq([float(p.max_hp), float(p.hp)], [228.0, 114.0], "reactive tiles: 20 % more, same share")
	w.run_ticks(30)
	check_eq(float(p.max_hp), 228.0, "once")
	check_eq(Tech13.tech(w, 1).picket, {}, "the other side has nothing")


func test_quick_brace_and_belts_in_the_match() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	_give(w, ["ugv_breaker_weapon_t1", "ugv_picket_weapon_t2"])
	var b := _unit(w, LB, 0, Vector2(50.5, 40.5))
	w.run_ticks(11)
	_do(w, "ugv_brace", {"unit_ids": [int(b.id)]})
	check(_until(w, 40, func(): return bool(b.get("deployed", false))) <= 16, "braced after 15 ticks")
	var p := _unit(w, L, 0, Vector2(50.5, 32.5))
	var s := _unit(w, LS, 0, Vector2(50.5, 34.5))
	w.run_ticks(11)
	p.ammo = 240
	s.ammo = 240
	for i in 30:
		SimWorld.Supply.on_shot(w, p)
		SimWorld.Supply.on_shot(w, s)
	check_near(float(240 - int(p.ammo)) / float(240 - int(s.ammo)), 2.0 / 3.0, 0.05, "three shots use the rounds of two")


func test_extra_guns_of_weapon_tier_three() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var p := _unit(w, L, 0, Vector2(50.5, 32.5))
	var m := _unit(w, M, 0, Vector2(50.5, 34.5))
	var s := _unit(w, MS, 0, Vector2(50.5, 36.5))
	check_eq(Ugv13.aux_list(w, p), [], "the L Picket has one gun")
	_give(w, ["ugv_picket_weapon_t3", "ugv_skyward_weapon_t3"])
	check_eq([Ugv13.aux_list(w, p), Ugv13.aux_list(w, m), Ugv13.aux_list(w, s)], [["ugv_agl40"], ["ugv_agl40"], ["ugv_cuas_gun", "ugv_laser"]], "after tier 3")
	var foe := _unit(w, "a_uav", 1, Vector2(53.5, 36.5))
	foe.hp = 100000.0
	foe.ammo = 0
	s.ammo = 0
	var back := 0
	for i in 40:   # it steps back from the aircraft by itself: the laser goes on firing
		w.step()
		if s.order.has("sq"):
			back += w.events.filter(func(ev): return ev.type == "ShotFired" and int(ev.shooter) == int(s.id)).size()
	check(back > 0, "the laser fires while the drone steps back")
	s.pos = Vector2(50.5, 36.5)
	foe.pos = Vector2(53.5, 36.5)
	w.submit({"type": "hold", "issuer": 0, "unit_ids": [int(s.id)]})
	var shots := _events(w, 100, "ShotFired").filter(func(ev): return int(ev.shooter) == int(s.id))
	check(shots.size() > 10 and shots.all(func(ev): return ev.weapon == "ugv_laser"), "the laser fires without ammunition (%d shots)" % shots.size())
	check_eq(int(s.ammo), 0, "and uses none")


func test_active_protection() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var l := _unit(w, L, 0, Vector2(50.5, 32.5))
	var h := _unit(w, H, 0, Vector2(50.5, 36.5))
	var foe := _unit(w, "mbt", 1, Vector2(100.5, 100.5))
	w.run_ticks(11)
	var gun := {"cls": "small_arms", "guided": false}
	var at := {"cls": "at", "guided": true}
	check(not Tech13.shot_blocked(w, foe, at, h, h.pos), "nothing before")
	_give(w, ["ugv_picket_armor_t3"])
	w.step()
	check(G6Hooks.active(w) & G6Hooks.G6_SHOT != 0, "the shot hook runs")
	check(not Tech13.shot_blocked(w, foe, gun, h, h.pos), "bullets pass")
	check(G6Hooks.shot_blocked(w, foe, at, h, h.pos), "one missile is stopped")
	check(not Tech13.shot_blocked(w, foe, at, h, h.pos), "the next one is not")
	w.run_ticks(240)
	check(Tech13.shot_blocked(w, foe, at, h, h.pos), "again after 12 s")
	check(Tech13.shot_blocked(w, foe, gun, l, l.pos), "an L hull: one free miss, of anything")
	w.run_ticks(399)
	check(not Tech13.shot_blocked(w, foe, gun, l, l.pos), "not before 20 s")


func test_silent_drive() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var e := _unit(w, L, 0, Vector2(70.5, 32.5))
	var foe := _unit(w, "mbt", 1, Vector2(76.5, 32.5), "hold")
	foe.ammo = 0
	w.factions[1].ammo = 0
	w.run_ticks(11)
	var a := {"unit_ids": [int(e.id)]}
	check_eq(_why(w, "ugv_silent", a), "Requires research: Silent Drive.", "needs the project")
	_give(w, ["ugv_picket_mobility_t1", "ugv_picket_mobility_t2"])
	e.order = {"type": "move", "target": e.pos}   # holds its fire
	e.last_fired_tick = -1000
	check_eq(_do(w, "ugv_silent", a), "", "then allowed")
	var sight := float(Combat.stats(foe).sight)
	check(sight * 0.5 < 6.0, "the tank stands beyond half its sight (%s)" % sight)
	check(not G6Hooks.visible_to(w, 1, e), "not seen at 6 tiles")
	check_near(Tech13.speed_mult(w, e), 1.21, 1e-6, "10 % faster on top")
	foe.pos = Vector2(72.5, 32.5)
	w.run_ticks(10)
	check(G6Hooks.visible_to(w, 1, e), "seen close by")
	check(_why(w, "ugv_silent", a).begins_with("Silent Drive recharges"), "recharges")
	w.run_ticks(300)
	check(not e.ugv13.has("sd"), "over after 15 s")


func test_mesh_relay_chains_the_link() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var list := []
	for x in [50.5, 55.5, 60.5, 74.5]:
		list.append(_unit(w, L, 0, Vector2(x, 32.5), "hold"))
	w.run_ticks(11)
	check_eq(list.map(func(e): return bool(e.ugv13.ln)), [true, false, false, false], "18 tiles from the Works")
	_give(w, ["ugv_mesh_relay"])
	w.run_ticks(11)
	check_eq(list.map(func(e): return bool(e.ugv13.ln)), [true, true, true, false], "each passes it on 6 tiles; a gap of 14 is too wide")


func test_fiber_spool() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var e := _unit(w, L, 0, Vector2(44.5, 32.5), "hold")
	w.run_ticks(11)
	var a := {"unit_ids": [int(e.id)], "on": true}
	check_eq(_why(w, "ugv_fiber", a), "Requires research: Fiber-Optic Spool.", "needs the project")
	_give(w, ["ugv_fiber_spool"])
	check_eq(_do(w, "ugv_fiber", a), "", "then allowed")
	e.jammed_until = w.tick + 100000
	var lost := _events(w, 1500, "UgvLinkLost")
	check_eq(lost.size(), 0, "no dropout on the cable")
	e.pos = Vector2(50.5, 32.5)   # 16 tiles from the Works: radio would reach, the cable does not
	w.run_ticks(11)
	check(e.ugv13.has("lt"), "the cable ends after 12 tiles")
	_do(w, "ugv_fiber", {"unit_ids": [int(e.id)], "on": false})
	e.erase("jammed_until")
	w.run_ticks(130)
	check(not e.ugv13.has("lt"), "off: back on radio")
	# rough ground
	w.map.terrain.fill(Terrain.FOREST)
	var cut := 0
	for i in 400:
		e.ugv13.fb = {"at": Vector2(44.5, 32.5), "m": 9.5, "p": Vector2(43.5, 32.5)}
		e.pos = Vector2(44.5, 32.5)
		w.tick += 1
		cut += int(not Tech13.cable(w, e, e.ugv13))
	check(cut >= 8 and cut <= 36, "about 5 %% of the cables break every 10 rough tiles (%d of 400)" % cut)


func test_swarm_ai() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var list := []
	for i in 7:
		list.append(_unit(w, L, 0, Vector2(46.5 + 0.8 * i, 32.5), "hold"))
	w.run_ticks(11)
	check_eq(int(list[3].ugv13.sw), 3, "three count")
	_give(w, ["ugv_swarm_ai"])
	w.run_ticks(10)
	check_eq(int(list[3].ugv13.sw), 5, "five count")
	check_near(Ugv13.acc_mult(w, list[3]), 1.25, 1e-6, "5 x 5 %")
	list[3].ugv13.sh = 1
	check_near(Ugv13.acc_mult(w, list[3]), 1.35, 1e-6, "a shared target: 10 % more")


func test_loitering_munitions() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var b := _unit(w, LB, 0, Vector2(50.5, 32.5), "hold")
	var foe := _unit(w, "mbt", 1, Vector2(68.5, 32.5), "hold")
	foe.hp = 5000.0
	w.run_ticks(11)
	var a := {"unit_ids": [int(b.id)], "target": Vector2(68.5, 32.5)}
	check_eq(_why(w, "ugv_loiter", a), "Requires research: Loitering munitions.", "needs the project")
	_give(w, ["ugv_breaker_weapon_t3"])
	check_eq(_why(w, "ugv_loiter", {"unit_ids": [int(b.id)], "target": Vector2(75.5, 32.5)}), "Out of range (20 tiles).", "range")
	check_eq(_do(w, "ugv_loiter", a), "", "then allowed")
	check_eq(w.sys_state.ugv13.loiter.size(), 2, "two in the air")
	check(_why(w, "ugv_loiter", a).begins_with("Reloading: 90 s"), "reloads: %s" % _why(w, "ugv_loiter", a))
	_same_after_reload(w, 30, "munitions in the air")
	var hits := _events(w, 100, "Damage").filter(func(ev): return ev.weapon == "ugv_loiter")
	check_eq(hits.map(func(ev): return int(ev.target)), [int(foe.id), int(foe.id)], "both hit the tank")
	check(not w.sys_state.ugv13.has("loiter"), "nothing left over")


func test_follow_me_without_a_link() -> void:
	for kit in [false, true]:
		var r := _with_works(3)
		var w: SimWorld = r[0]
		if kit:
			_give(w, ["ugv_picket_mobility_t3"])
		var e := _unit(w, L, 0, Vector2(70.5, 32.5))
		var ward := _unit(w, "mbt", 0, Vector2(70.5, 34.5))
		w.submit({"type": "guard", "issuer": 0, "unit_ids": [int(e.id)], "target_id": int(ward.id)})
		w.run_ticks(20)
		check(e.ugv13.has("lt"), "no link out here")
		w.submit({"type": "move", "issuer": 0, "unit_ids": [int(ward.id)], "target": Vector2(100.5, 34.5)})
		w.run_ticks(500)
		check_eq(Vector2(e.pos).distance_to(ward.pos) < 8.0, kit, "autonomy kit %s" % kit)


# ================================================================ saves
func test_save_mid_lift_mid_ramp_mid_tunnel_mid_service() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	w.spawn_building("a_understrike_entrance", 0, Vector2i(80, 40), true)
	var x: int = Bay13.exits(w, r[2])[0].id
	_fill(w, r[2], r[3], L, 6, true)
	_fill(w, r[2], r[3], LS, 2)
	r[3].g[0].hp = 60.0
	w.submit({"type": "ugv_sortie", "issuer": 0, "building_id": int(r[2].id), "role": "picket"})
	w.run_ticks(30)
	check(int(r[3].lift.left) > 0 and r[3].lift.e.size() == 2, "mid-lift")
	check(r[3].g[0].ugv13.has("sv"), "mid-service")
	_same_after_reload(w, 90, "mid-lift")
	_until(w, 200, func(): return w.sys_state.ugv13.ids.any(func(i): return w.entities.has(i) and w.entities[i].ugv13.has("rb")))
	check(w.sys_state.ugv13.bays[int(r[2].id)].has("an"), "mid-ramp")
	_same_after_reload(w, 90, "mid-ramp")
	w.submit({"type": "ugv_deploy", "issuer": 0, "building_id": int(r[2].id), "exit_id": x, "role": "skyward"})
	w.run_ticks(300)
	check(w.sys_state.ugv13.has("tun"), "mid-tunnel")
	_same_after_reload(w, 500, "mid-tunnel")
	_same_after_reload(w, 400, "after arrival, relay node standing")


# ================================================================ pictures
func test_picture_states() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	var bid := int(r[2].id)
	check_eq(Snap13.provide(w).b[bid], {"lvl": 2}, "idle")
	r[3].lift.merge({"left": 60, "e": [_unit(w, L, 0, Vector2(50.5, 50.5))], "up": 1}, true)
	var x: Dictionary = Snap13.provide(w).b[bid]
	check_eq([x.st, x.k], ["lift", 0.5], "lift going up")
	r[3].lift.erase("up")
	r[3].lift.left = 30
	check_near(float(Snap13.provide(w).b[bid].k), 0.25, 1e-6, "going down it runs backwards")
	r[3].lift = {"top": 1, "left": 0, "e": []}
	for what in ["doors", "ramp", "hatch"]:
		r[3].erase("an")
		Bay13._motion(w, r[3], what)
		w.tick += 6
		x = Snap13.provide(w).b[bid]
		check_eq([x.st, x.k], [what, 0.5], "%s half open" % what)
		w.tick += 30
	r[3].up = {"to": 2, "left": 200, "total": 800, "paid": {}}
	check_eq(Snap13.provide(w).b[bid].up, 0.75, "building the deck")
	var wid := int(r[1].id)
	w.sys_state.ugv13.works[wid].ln[1] = {"item": HB, "left": 25, "total": 100, "paid": {}, "auto": false}
	check_eq(Snap13.provide(w).b[wid], {"lvl": 3, "lines": [[2, "breaker", 0.75]]}, "second line")


func test_picture_states_of_drones() -> void:
	var r := _with_works(3)
	var w: SimWorld = r[0]
	var e := _unit(w, LB, 0, Vector2(50.5, 32.5))
	w.run_ticks(11)
	var u := func() -> Dictionary: return Snap13.provide(w).u.get(int(e.id), {})
	check_eq(u.call(), {}, "nothing special")
	e.setup_left = 15
	check_eq(u.call(), {"st": "brace", "k": 0.5}, "bracing")
	e.setup_left = 0
	e.ugv13.lt = 1
	check_eq(u.call(), {"st": "jam"}, "no link")
	e.ugv13.rb = w.tick + 114
	check_eq(u.call(), {"st": "launch", "k": 0.5}, "off the ramp")
	e.ugv13.erase("rb")
	e.ugv13.erase("lt")
	_give(w, ["ugv_breaker_weapon_t3", "ugv_breaker_armor_t3"])
	check_eq(u.call(), {"w3": true, "a3": true}, "tier 3 shows")


# ================================================================ cost
func test_cost_with_sixty_drones() -> void:
	var r := _with_bay(2)
	var w: SimWorld = r[0]
	_give(w, Strike13.table("research").keys().filter(func(k): return String(k).begins_with("ugv_")))
	_fill(w, r[2], r[3], L, 30, true)
	for i in 60:
		_unit(w, Ugv13.items()[i % 9], 0, Vector2(46.5 + i % 10, 36.5 + i / 10))
	w.run_ticks(20)
	var us := 0
	for i in 200:
		var t0 := Time.get_ticks_usec()
		Ugv13.begin(w)
		Ugv13.tick(w)
		us += Time.get_ticks_usec() - t0
		w.step()
	print("  60 drones outside, 30 stored, all research: %.2f ms a tick" % (us / 200000.0))
	check(us / 200 < 4000, "under 4 ms a tick (%d us)" % (us / 200))
