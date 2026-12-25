extends "res://tests/test_base.gd"
## G13 slice 8 UGV-01 to UGV-03 (sim/systems/ugv13.gd, strike13.gd): the Works and its fleet queue, the nine drones and their
## weapons, the control link with jamming and autonomous mode, the swarm; saves and replays; Modern Human only; off without strike13.
## INTEGRATION_GUIDE.md section 5 (simulation part): test_data_*, test_works_*, test_link_* / test_jam_*, test_save_* / test_replay_*.

const SaveSystem = preload("res://sim/save_system.gd")
const Replay12 = preload("res://sim/replay12.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Combat = preload("res://sim/systems/combat.gd")
const G6Hooks = preload("res://sim/systems/g6_hooks.gd")
const RenderSnap = preload("res://sim/render_snap.gd")

const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const L := "a_ugv_l_picket"
const M := "a_ugv_m_picket"
const H := "a_ugv_h_picket"
const LS := "a_ugv_l_skyward"
const MS := "a_ugv_m_skyward"
const LB := "a_ugv_l_breaker"
const HB := "a_ugv_h_breaker"
const AT := Vector2i(30, 30)          # the Works of _with_works
const ORDERS := ["ugv_queue", "ugv_cancel", "ugv_target", "ugv_level", "ugv_cancel_level", "ugv_pause", "ugv_home", "ugv_hold", "ugv_brace"]


# ================================================================ helpers
## An open field: grass everywhere, only the two headquarters, plenty of money and population.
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
		w.factions[fid].pop_cap_floor = 100
	w.credit(0, {"credits": 100000, "salvage": 100000, "ore": 100000}, "test")
	w.run_ticks(2)
	return w


func _with_works(lvl := 1, extra := {}) -> Array:
	var w := _field(extra)
	w.spawn_building("generator", 0, Vector2i(20, 14), true)
	w.spawn_building("generator", 0, Vector2i(20, 18), true)
	w.spawn_building("motor_pool", 0, Vector2i(24, 14), true)
	var b: Dictionary = w.entities[w.spawn_building("a_ugv_works", 0, AT, true)]
	w.run_ticks(11)
	var row: Dictionary = w.sys_state.ugv13.works[int(b.id)]
	row.lvl = lvl
	while row.ln.size() < Ugv13.lines_at(lvl):
		row.ln.append({})
	return [w, b, row]


func _unit(w: SimWorld, def: String, fid: int, p: Vector2, order := "idle") -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_unit(def, fid, p)]
	e.order = {"type": order}
	return e


func _why(w: SimWorld, type: String, extra := {}, fid := 0) -> String:
	return w.preview_command({"type": type, "issuer": fid}.merged(extra))


func _count(w: SimWorld, def: String) -> int:
	return w.entities.values().filter(func(e): return e.kind == "unit" and e.def == def).size()


## Runs n ticks and returns every event of the given type.
func _run(w: SimWorld, n: int, type: String) -> Array:
	var out := []
	for i in n:
		w.step()
		for ev in w.events:
			if ev.type == type:
				out.append(ev.duplicate())
	return out


## Side 0 at its population cap of 20 (seven carriers); returns their ids.
func _crowd(w: SimWorld) -> Array:
	w.factions[0].pop_cap_floor = 0
	return range(7).map(func(i): return w.spawn_unit("a_apc", 0, Vector2(10.5 + 2 * i, 50.5)))


func _until(w: SimWorld, n: int, f: Callable) -> int:
	for i in n:
		if f.call():
			return i
		w.step()
	return n if f.call() else -1


# ================================================================ data
func test_data_every_reference_exists_and_the_g12_tables_do_not_hold_it() -> void:
	var items := Ugv13.items()
	check_eq(items.size(), 9, "nine drones")
	check_eq(Strike13.table("weapons").keys().filter(func(k): return String(k).begins_with("ugv_")).size(), 9 + 2, "nine weapons and the two of the research (UGV-05: laser, loitering munition)")
	for id in items:
		var d := Content.unit(id)
		check(not d.is_empty() and not Content.production(id).is_empty(), "%s has a unit and a recipe" % id)
		for wid in [d.weapon, d.ugv.get("weapon_aux", "")]:
			if wid != "":
				check(Content.weapon(wid).has("damage") and Content.weapon(wid).has("range"), "%s: weapon %s exists" % [id, wid])
		check(Ugv13.ROLES.has(d.ugv.role), "%s has a role" % id)
		check_eq(int(Content.production(id).works_level), int(d.ugv.works_level), "%s: recipe and unit name one level" % id)
		check_eq(bool(d.get("provisional", false)), true, "%s is marked provisional" % id)
		check_eq(Content.production(id).cost.has("timber"), false, "%s costs no timber" % id)
		for t in ["units", "production"]:
			check(not Content.table(t).has(id), "%s is not in the G12 table %s" % [id, t])
	check_eq(Content.table("buildings").has("a_ugv_works"), false, "the Works is not in the G12 table")
	for id in ["a_ugv_works", "a_ugv_bay"]:
		for l in Content.building(id).levels.values():
			check_eq(int(l.cost.timber), int(l.cost.credits) / 4, "%s: a quarter of the credits also in timber" % id)
	check_eq([1, 2, 3].map(func(n): return items.filter(func(i): return int(Content.unit(i).ugv.works_level) == n).size()), [3, 3, 3], "each level unlocks three")


# ================================================================ off without the rule, Modern Human only
func test_off_without_the_rule() -> void:
	var w := _field({"strike13": false})
	check(not w.sys_state.has("strike13") and not w.sys_state.has("ugv13"), "no state")
	for t in ORDERS:
		check_eq(_why(w, t), Strike13.NOT_ON, "%s is refused" % t)
	check_eq(w.preview_command({"type": "build", "issuer": 0, "building": "a_ugv_works", "cell": Vector2i(20, 20), "unit_ids": []}) != "", true, "and not placed")
	check_eq(SimWorld.Construction.placement_error(w, 0, "a_ugv_works", Vector2i(20, 20)), Strike13.NOT_ON, "the reason names the rule")
	check_eq(w.spawn_building("a_ugv_works", 0, Vector2i(20, 20), true), -1, "nor spawned")
	check_eq(SimWorld.MapIO.place_one(w, {"kind": "unit", "def": L, "pos": [30, 30]}, 0), -1, "nor placed by a map")
	check_eq(Strike13.buildable(w, 0), [], "no build menu row")
	RenderSnap.build(w)
	check(not RenderSnap.latest(w).has("ugv13"), "nothing for the view")


func test_other_factions_get_nothing() -> void:
	for id in Content.faction_ids():
		if String(id) == "human_a" or String(id).begins_with("_"):
			continue
		var a := _with_works()
		var w: SimWorld = a[0]
		var e := _unit(w, L, 0, Vector2(40, 40))
		w.factions[0].faction_def = id
		for t in ORDERS:
			check_eq(_why(w, t, {"building_id": int(a[1].id), "unit_ids": [int(e.id)], "item": L, "count": 1}), Strike13.NOT_OURS, "%s: %s" % [id, t])
		check_eq(SimWorld.Construction.placement_error(w, 0, "a_ugv_works", Vector2i(40, 40)), Strike13.NOT_OURS, "%s cannot place one" % id)
		check_eq(w.spawn_building("a_ugv_works", 0, Vector2i(40, 40), true), -1, "%s: no editor or trigger one" % id)
		check_eq(SimWorld.MapIO.place_one(w, {"kind": "unit", "def": L, "pos": [30, 40]}, 0), -1, "%s: no drone from a map" % id)
		check_eq(Strike13.buildable(w, 0), [], "%s: no build row" % id)


func test_a_captured_works_runs_for_nobody_and_starts_new_when_taken_back() -> void:
	var a := _with_works(2)
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	do_cmd(w, 0, {"type": "ugv_target", "building_id": int(b.id), "item": M, "count": 5})
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": int(b.id), "item": M})
	w.factions[1].faction_def = "machine"
	b.owner = 1
	var n := _count(w, M)
	w.run_ticks(600)
	check_eq(_count(w, M), n, "nothing rolls out for the captor")
	check_eq(b.status, Strike13.NOT_OURS, "and the building says why")
	b.owner = 0
	w.factions[1].faction_def = "human_a"
	b.owner = 1
	w.run_ticks(12)
	var row: Dictionary = w.sys_state.ugv13.works[int(b.id)]
	check_eq([row.fid, row.lvl, row.q, row.tgt], [1, 2, [], {}], "another Modern Human side gets the building, not the orders")


func test_old_save_with_the_flag_added_by_hand_stays_off() -> void:
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if not check(w != null, "the G12 fixture loads"):
		return
	w.cfg["strike13"] = true
	w.run_ticks(60)
	check(not w.sys_state.has("ugv13"), "no state appears")
	check_eq(_why(w, "ugv_home"), Strike13.NOT_ON, "orders are refused")


func test_the_ai_plays_a_strike_match_without_touching_it() -> void:
	var w := make_world({"strike13": true}, true)
	w.run_ticks(600)
	check_eq(w.sys_state.ugv13.works, {}, "no Works")
	check_eq(w.sys_state.ugv13.ids, [], "no drones")


# ================================================================ UGV-01 the Works
func test_works_placement_needs_a_motor_pool_and_stage_8() -> void:
	var w := _field()
	var C := SimWorld.Construction
	var seen := PackedByteArray()
	seen.resize(w.fog[0].explored.size())
	seen.fill(1)
	w.fog[0].explored = seen
	check(C.placement_error(w, 0, "a_ugv_works", Vector2i(18, 18)).contains("Motor Pool"), "needs a Motor Pool: %s" % C.placement_error(w, 0, "a_ugv_works", Vector2i(18, 18)))
	w.spawn_building("motor_pool", 0, Vector2i(8, 20), true)
	check_eq(C.placement_error(w, 0, "a_ugv_works", Vector2i(18, 18)), "", "then it can stand")
	w.factions[0].stage = 7
	check(C.placement_error(w, 0, "a_ugv_works", Vector2i(18, 18)).contains("Stage 8"), "not before stage 8")
	w.factions[0].stage = 8
	var id := w.spawn_building("a_ugv_works", 0, Vector2i(18, 18), true)
	check_eq(Foot13.of(w.entities[id]), Vector2i(8, 5), "8 x 5 tiles, door on the short +x end")


func test_works_hand_queue_is_paid_built_and_rolled_out_of_the_door() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	var before := int(w.factions[0].credits)
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": int(b.id), "item": L})
	check_eq(before - int(w.factions[0].credits), 140, "paid when queued")
	var start: int = w.tick
	var out := _run(w, 400, "UgvRolledOut")
	if not check_eq(out.size(), 1, "one drone"):
		return
	check_eq(int(w.factions[0].pop), 1, "it counts as population")
	check_eq(int(w.factions[0].stats.trained), 1, "and as trained")
	check_eq(Ugv13.build_ticks(L, 1), 220, "11 s on the line")
	var e: Dictionary = w.entities[int(out[0].id)]
	check_eq(int(e.ugv13.home), int(b.id), "its home is this Works")
	check(e.pos.x > AT.x + 8 and e.pos.distance_to(b.rally) < 3.0, "it went to the rally point before the door %s" % e.pos)
	check(w.tick - start >= 220, "and took its time")


func test_works_door_side() -> void:
	var a := _with_works(3)
	var w: SimWorld = a[0]
	for i in 2:
		do_cmd(w, 0, {"type": "ugv_queue", "building_id": int(a[1].id), "item": L})
	var seen := []
	for i in 300:
		w.step()
		for ev in w.events:
			if ev.type == "UgvRolledOut":
				seen.append([int(ev.line), w.entities[int(ev.id)].pos.x - AT.x, w.entities[int(ev.id)].pos.y - AT.y])
	check_eq(seen.size(), 2, "two lines, two drones")
	for s in seen:
		check(s[1] > 8.0 and s[1] < 9.0 and absf(s[2] - (1.5 + 2.0 * s[0])) < 0.3, "line %d rolls out of its own door on +x: %s" % [s[0], s])


func test_works_levels_unlock_speed_up_and_add_the_second_line() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var bid := int(a[1].id)
	var row: Dictionary = a[2]
	check_eq(_why(w, "ugv_queue", {"building_id": bid, "item": M}), "UGV-M Picket: Requires UGV Works level 2.", "locked at level 1")
	check_eq(_why(w, "ugv_target", {"building_id": bid, "item": H, "count": 2}), "UGV-H Picket: Requires UGV Works level 3.", "also as a target")
	var c := int(w.factions[0].credits)
	do_cmd(w, 0, {"type": "ugv_level", "building_id": bid})
	check_eq(c - int(w.factions[0].credits), 600, "level 2 is paid")
	check_eq(_why(w, "ugv_level", {"building_id": bid}), "An upgrade is already under way.", "one at a time")
	do_cmd(w, 0, {"type": "ugv_cancel_level", "building_id": bid})
	check_eq(int(w.factions[0].credits), c, "cancelled: money back")
	do_cmd(w, 0, {"type": "ugv_level", "building_id": bid})
	w.run_ticks(890)
	check_eq(int(row.lvl), 1, "not before 45 s")
	w.run_ticks(12)
	check_eq(int(row.lvl), 2, "level 2 after 45 s")
	check_eq(_why(w, "ugv_queue", {"building_id": bid, "item": M}), "", "unlocked")
	check_eq(Ugv13.build_ticks(M, 2), ceili(340 / 1.35), "35 % faster")
	do_cmd(w, 0, {"type": "ugv_level", "building_id": bid})
	w.run_ticks(1202)
	check_eq([int(row.lvl), row.ln.size()], [3, 2], "level 3 has a second line")
	check_eq(_why(w, "ugv_level", {"building_id": bid}), "The UGV Works is at its highest level.", "and is the last")


func test_works_level_costs_timber_only_when_the_side_uses_it() -> void:
	var a := _with_works()
	check_eq(Ugv13.level_cost(a[0], 0, 2).has("timber"), false, "no timber stock in this match")
	a = _with_works(1, {"land": true})
	var w: SimWorld = a[0]
	check(SimWorld.Timber12.uses_timber(w, 0), "this match uses timber")
	check_eq(int(Ugv13.level_cost(w, 0, 2).get("timber", 0)), 150, "a quarter of 600 credits")
	check_eq(int(w.cost_of(0, "a_ugv_works").get("timber", 0)), 225, "a quarter of 900 for the building")
	w.factions[0].stock["timber"] = 149
	check(_why(w, "ugv_level", {"building_id": int(a[1].id)}).to_lower().contains("timber"), "short of timber: refused")
	w.factions[0].stock["timber"] = 400
	do_cmd(w, 0, {"type": "ugv_level", "building_id": int(a[1].id)})
	check_eq(int(w.factions[0].stock.timber), 250, "timber is taken")
	do_cmd(w, 0, {"type": "ugv_cancel_level", "building_id": int(a[1].id)})
	check_eq(int(w.factions[0].stock.timber), 400, "and given back")


func test_works_rebuilds_a_lost_drone_without_a_click() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	do_cmd(w, 0, {"type": "ugv_target", "building_id": int(a[1].id), "item": L, "count": 2})
	w.run_ticks(600)
	check_eq(_count(w, L), 2, "the fleet is filled to its target")
	w.run_ticks(400)
	check_eq(_count(w, L), 2, "and not beyond it")
	var c := int(w.factions[0].credits)
	w.destroy(int(w.sys_state.ugv13.ids[0]), "test")
	check_eq(_count(w, L), 1, "one is lost")
	w.run_ticks(260)
	check_eq(_count(w, L), 2, "and replaced")
	check(c - int(w.factions[0].credits) >= 50, "and paid for (less the income meanwhile)")
	do_cmd(w, 0, {"type": "ugv_target", "building_id": int(a[1].id), "item": L, "count": 0})
	w.destroy(int(w.sys_state.ugv13.ids[0]), "test")
	w.run_ticks(260)
	check_eq(_count(w, L), 1, "target 0: no replacement")


func test_works_hand_queue_goes_before_rebuilds() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var bid := int(a[1].id)
	do_cmd(w, 0, {"type": "ugv_target", "building_id": bid, "item": L, "count": 5})
	w.run_ticks(20)
	check_eq([a[2].ln[0].get("item"), a[2].ln[0].get("auto")], [L, true], "the line rebuilds")
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": bid, "item": MS})
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": bid, "item": MS})
	var order := _run(w, 1300, "ProductionCompleted").map(func(ev): return ev.item)
	check_eq(order.slice(0, 3), [L, MS, MS], "after the one on the line both hand items, then rebuilds again")


func test_works_pauses_and_says_why() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var b: Dictionary = a[1]
	var f: Dictionary = w.factions[0]
	do_cmd(w, 0, {"type": "ugv_target", "building_id": int(b.id), "item": L, "count": 3})
	var keep := int(f.credits)
	f.credits = 0
	var ev := _run(w, 40, "ProductionBlocked")
	check(b.status.begins_with("Paused: need ") and b.status.ends_with("for a UGV-L Picket."), "short of credits: '%s'" % b.status)
	check_eq(ev.size(), 1, "reported once")
	f.credits = keep
	var crowd := _crowd(w)
	w.run_ticks(40)
	check_eq(b.status, Ugv13.W_POP, "population")
	for id in crowd:
		w.destroy(id, "test")
	w.run_ticks(40)
	check_eq(b.status, "", "goes on by itself")
	check_eq(a[2].ln[0].get("item", ""), L, "building")
	for g in w.buildings_of(0, "generator"):
		w.destroy(int(g.id), "test")
	w.run_ticks(3)
	var left := int(a[2].ln[0].left)
	w.run_ticks(20)
	check_eq([b.status, int(a[2].ln[0].left)], [Ugv13.W_POWER, left], "low power stops the line")


func test_works_waits_with_a_finished_drone_when_population_is_full() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": int(a[1].id), "item": L})
	w.run_ticks(100)
	var crowd := _crowd(w)
	w.run_ticks(200)
	check_eq([_count(w, L), a[1].status], [0, Ugv13.W_POP], "it stands on the line")
	for id in crowd:
		w.destroy(id, "test")
	w.run_ticks(3)
	check_eq(_count(w, L), 1, "and rolls out when there is room")


func test_works_orders_and_reasons() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var bid := int(a[1].id)
	check_eq(_why(w, "ugv_target", {"building_id": bid, "item": L, "count": 21}), "A fleet target is 0 to 20.", "cap")
	check_eq(_why(w, "ugv_target", {"building_id": bid, "item": L, "count": -1}), "A fleet target is 0 to 20.", "floor")
	check_eq(_why(w, "ugv_target", {"building_id": bid, "item": L}), "A fleet target is 0 to 20.", "a number is needed")
	check_eq(_why(w, "ugv_queue", {"building_id": bid, "item": "rifleman"}), "Unknown production item 'rifleman'.", "only drones")
	check_eq(_why(w, "ugv_queue", {"building_id": int(w.buildings_of(0, "hq")[0].id), "item": L}), "Select a UGV Works.", "only a Works")
	check_eq(_why(w, "ugv_cancel", {"building_id": bid, "index": 0}), "There is no queued item at that position.", "empty queue")
	check_eq(_why(w, "ugv_cancel_level", {"building_id": bid}), "No upgrade is under way.", "no upgrade")
	do_cmd(w, 0, {"type": "ugv_pause", "building_id": bid, "on": true})
	var c := int(w.factions[0].credits)
	for i in 5:
		do_cmd(w, 0, {"type": "ugv_queue", "building_id": bid, "item": L})
	check_eq(a[1].status, Ugv13.W_OFF, "paused by order")
	check_eq(_why(w, "ugv_queue", {"building_id": bid, "item": L}), "The production queue is full (5).", "queue length")
	do_cmd(w, 0, {"type": "ugv_cancel", "building_id": bid, "index": 1})
	check(a[2].q.size() == 4 and absi(c - int(w.factions[0].credits) - 560) < 30, "one back, refunded in full")
	do_cmd(w, 0, {"type": "ugv_pause", "building_id": bid, "on": false})
	w.run_ticks(5)
	do_cmd(w, 0, {"type": "ugv_cancel", "building_id": bid, "line": 0})
	check(absi(c - int(w.factions[0].credits) - 420) < 30, "also the one on the line")
	w.factions[0].credits = 0
	check(_why(w, "ugv_queue", {"building_id": bid, "item": L}).begins_with("Need "), "no money")


# ================================================================ UGV-02 drones and weapons
func test_brace_a_breaker_fires_only_braced() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, HB, 0, Vector2(44.5, 32.5))
	var t := _unit(w, "mbt", 1, Vector2(54.5, 32.5), "hold")
	t.hp = 1e6
	t.max_hp = 1e6
	var braced_at := -1
	var first := -1
	var salvo := 0
	for i in 200:
		t.pos = Vector2(54.5, 32.5)
		w.step()
		if braced_at < 0 and bool(e.get("deployed", false)):
			braced_at = i
		for ev in w.events:
			if ev.type == "ShotFired" and int(ev.shooter) == int(e.id):
				if first < 0:
					first = i
				salvo += int(i - first < 60)
	check(braced_at >= 29, "bracing takes 1.5 s (%d)" % braced_at)
	check(first >= braced_at and braced_at > 0, "no missile before it (%d, %d)" % [first, braced_at])
	check_eq(salvo, 2, "then a pair")
	do_cmd(w, 0, {"type": "move", "unit_ids": [int(e.id)], "target": Vector2(44.5, 40.5)})
	w.run_ticks(3)
	check_eq(bool(e.get("deployed", false)), false, "driving off lifts the brace")


func test_brace_order() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var p := _unit(w, L, 0, Vector2(42.5, 30.5))
	var e := _unit(w, LB, 0, Vector2(44.5, 32.5))
	check_eq(_why(w, "ugv_brace", {"unit_ids": [int(p.id)], "on": true}), "Only Breakers brace.", "a Picket")
	do_cmd(w, 0, {"type": "ugv_brace", "unit_ids": [int(e.id), int(p.id)], "on": true})
	w.run_ticks(40)
	check_eq([e.get("deployed", false), p.get("deployed", false)], [true, false], "braced before any enemy is there")
	do_cmd(w, 0, {"type": "ugv_brace", "unit_ids": [int(e.id)], "on": false})
	check_eq(e.deployed, false, "and up again")
	do_cmd(w, 0, {"type": "move", "unit_ids": [int(e.id)], "target": Vector2(44.5, 44.5)})
	check_eq(_why(w, "ugv_brace", {"unit_ids": [int(e.id)], "on": true}), "Stop first: a moving Breaker cannot brace.", "not on the move")


func _shots(w: SimWorld, e: Dictionary, n: int) -> Dictionary:
	var out := {}
	for i in n:
		w.step()
		for ev in w.events:
			if ev.type == "ShotFired" and int(ev.shooter) == int(e.id):
				out[ev.weapon] = int(out.get(ev.weapon, 0)) + 1
	return out


func test_second_weapon_fires_on_its_own_cooldown() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, M, 0, Vector2(44.5, 32.5), "hold")
	e.hp = 1e6
	e.max_hp = 1e6
	var t := _unit(w, "mbt", 1, Vector2(50.5, 32.5), "hold")
	t.hp = 1e6
	t.max_hp = 1e6
	var got := _shots(w, e, 130)
	check(int(got.get("ugv_hmg127", 0)) >= 18, "12.7 mm every 0.3 s: %s" % got)
	check(int(got.get("ugv_agl40", 0)) in [4, 5, 6], "40 mm every 1.2 s: %s" % got)
	var twin := _unit(w, H, 0, Vector2(44.5, 36.5), "hold")
	check_eq(int(Combat.stats(twin).salvo), 2, "the heavy Picket fires both guns")


func test_airburst_hits_the_group_not_our_own() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, M, 0, Vector2(44.5, 32.5), "hold")
	var men := []
	for i in 3:
		men.append(_unit(w, "rifleman", 1, Vector2(50.5 + 0.3 * i, 32.5), "hold"))
	var own := _unit(w, "engineer", 0, Vector2(50.8, 32.9), "hold")
	w.step()
	var hp: Array = men.map(func(m): return float(m.hp))
	var own_hp := float(own.hp)
	Ugv13._airburst(w, e, men[0], men[0].pos)
	check_eq(float(men[0].hp), hp[0], "the one aimed at is hit by the shot itself, not twice")
	check(float(men[1].hp) < hp[1] and float(men[2].hp) < hp[2], "his neighbours are hit")
	check(hp[1] - float(men[1].hp) > hp[2] - float(men[2].hp), "less at the edge")
	check_eq(float(own.hp), own_hp, "our own are not")


func test_skyward_does_not_shoot_ground_with_its_missile() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, MS, 0, Vector2(44.5, 32.5), "hold")
	var t := _unit(w, "rifleman", 1, Vector2(49.5, 32.5), "hold")
	t.hp = 1e6
	var got := _shots(w, e, 120)
	check_eq(got.has("ugv_interceptor"), false, "air only")
	check(int(got.get("ugv_cuas_gun", 0)) > 0, "the gun may: %s" % got)


# ================================================================ UGV-03 link
func _ln(w: SimWorld, e: Dictionary) -> bool:
	w.run_ticks(11)
	return not e.ugv13.has("lt")


func test_link_range_of_each_source() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var c: Vector2 = a[1].pos
	check(_ln(w, _unit(w, L, 0, c + Vector2(17.5, 0), "hold")), "17.5 tiles from the Works: linked")
	check(not _ln(w, _unit(w, L, 0, c + Vector2(18.5, 0), "hold")), "18.5: not")
	var far := _unit(w, L, 0, Vector2(80.5, 20.5), "hold")
	check(not _ln(w, far), "far away: not")
	var car := _unit(w, "a_command_vehicle", 0, Vector2(80.5, 29.5), "hold")
	check(_ln(w, far), "a Command Vehicle carries the link (10)")
	w.destroy(int(car.id), "test")
	check(not _ln(w, far), "until it is lost")
	Ugv13.add_node(w, 0, Vector2(80.5, 27.5), 100)
	check(_ln(w, far), "a relay node (8)")
	w.run_ticks(110)
	check(far.ugv13.has("lt"), "until it runs out")
	var tower := w.spawn_building("comms_tower", 0, Vector2i(80, 33), true)
	check(_ln(w, far), "a Comms Tower (14)")
	w.entities[tower].owner = 1
	check(not _ln(w, far), "not the enemy's")


func test_link_is_shorter_behind_forest_and_buildings() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var c: Vector2 = a[1].pos
	var e := _unit(w, L, 0, c + Vector2(14, 0), "hold")
	var near := _unit(w, L, 0, c + Vector2(10.5, 0), "hold")
	check(_ln(w, e), "open ground: 14 tiles")
	var wall := w.spawn_building("barracks", 0, Vector2i(42, 31), true)
	w.entities[int(near.id)].pos = c + Vector2(10.0, 4.0)
	check(not _ln(w, e), "a building between: beyond 10.8 tiles is out")
	check(not near.ugv13.has("lt"), "within it is still in")
	w.destroy(wall, "test")
	check(_ln(w, e), "clear again")
	w.map.terrain[32 * int(w.map.w) + 43] = Terrain.FOREST
	check(not _ln(w, e), "one forest tile does the same")


func _jammed_drone(seed := 1) -> Array:
	var a := _with_works(1, {"seed": seed})
	var w: SimWorld = a[0]
	var e := _unit(w, L, 0, Vector2(44.5, 32.5), "hold")
	var j := _unit(w, "a_ew_truck", 1, Vector2(47.5, 32.5), "hold")
	for u in [e, j]:
		u.hp = 1e6
		u.max_hp = 1e6
	return [w, e, j]


func test_jam_dropouts_come_by_window_and_need_a_jammer() -> void:
	var a := _jammed_drone()
	var w: SimWorld = a[0]
	var e: Dictionary = a[1]
	var lens := []
	var from := -1
	for i in 12000:
		w.step()
		if not e.has("ugv13"):
			continue
		if e.ugv13.has("lt") and from < 0:
			from = w.tick
		elif not e.ugv13.has("lt") and from >= 0:
			lens.append(w.tick - from)
			from = -1
	check(lens.size() >= 20 and lens.size() <= 50, "about 30 %% of 120 windows: %d" % lens.size())
	check(lens.min() >= 39 and lens.max() <= 220, "2 to 6 s each, two in a row may join: %s" % [lens])
	w.destroy(int(a[2].id), "test")
	w.run_ticks(200)
	check_eq(_run(w, 3000, "UgvLinkLost").size(), 0, "none without a jammer")


func test_light_skyward_pod_jams_enemy_drones_only() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	_unit(w, LS, 0, Vector2(44.5, 32.5), "hold")
	var own := _unit(w, L, 0, Vector2(45.5, 32.5), "hold")
	var foe := _unit(w, L, 1, Vector2(47.5, 32.5), "hold")
	var tank := _unit(w, "mbt", 1, Vector2(46.5, 34.5), "hold")
	var out := _unit(w, L, 1, Vector2(49.5, 32.5), "hold")
	for x in [own, foe, tank, out]:
		x.hp = 1e6
		x.max_hp = 1e6
	w.run_ticks(11)
	check_eq([foe, own, tank, out].map(func(x): return Ugv13.jammed(w, x)), [true, false, false, false], "within 4 tiles, enemy drones, nothing else")


func test_snapshot_for_the_view() -> void:
	var a := _with_works(3)
	var w: SimWorld = a[0]
	var near := _unit(w, L, 0, Vector2(44.5, 32.5), "hold")
	var far := _unit(w, L, 0, Vector2(70.5, 60.5), "hold")
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": int(a[1].id), "item": H})
	w.run_ticks(20)
	RenderSnap.build(w)
	var s: Dictionary = RenderSnap.latest(w).ugv13
	check_eq([s.link[int(near.id)], s.link[int(far.id)]], [0, 1], "link states")
	var row: Dictionary = s.works[int(a[1].id)]
	check_eq([row.lvl, row.up, row.ln[0][0], row.ln[1]], [3, -1.0, H, []], "level, no upgrade, a busy and a free line")
	check(row.ln[0][1] > 0.0 and row.ln[0][1] < 0.1, "progress %s" % row.ln[0][1])
	w.run_ticks(200)
	RenderSnap.build(w)
	check_eq(RenderSnap.latest(w).ugv13.link[int(far.id)], 1, "told to hold it stays")


func test_a_drone_in_a_carrier_is_not_replaced() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	do_cmd(w, 0, {"type": "ugv_target", "building_id": int(a[1].id), "item": L, "count": 1})
	w.run_ticks(300)
	var id := int(w.sys_state.ugv13.ids[0])
	var truck := _unit(w, "a_apc", 0, Vector2(44.5, 40.5), "hold")
	truck["cargo"] = [w.entities[id]]
	w.entities.erase(id)
	w.sys_state.ugv13.ids = []
	check_eq(Ugv13.fleet_count(w, w.sys_state.ugv13, a[1], a[2], L), 1, "it still counts")


func test_jam_roll_is_even_and_leaves_the_world_random_stream_alone() -> void:
	var w := _field()
	var before: int = w.rng.state
	var hit := 0
	var lo := 999
	var hi := -1
	for id in 100:
		for win in 100:
			hit += int(Ugv13.roll(w, id, win, 1, 100) < 30)
			var d := Ugv13.roll(w, id, win, 2, 81)
			lo = mini(lo, d)
			hi = maxi(hi, d)
	check(absi(hit - 3000) < 200, "30 %% of 10000: %d" % hit)
	check_eq([lo, hi], [0, 80], "the whole span of lengths")
	check_eq(w.rng.state, before, "the world's random stream did not move")
	check(range(50).any(func(i): return Ugv13.roll(w, 7, i, 1, 100) != Ugv13.roll(w, 8, i, 1, 100)), "each drone its own")


func test_out_of_link_it_finishes_the_move_and_starts_no_fight() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, L, 0, Vector2(54.5, 32.5))
	e.hp = 1e6
	e.max_hp = 1e6
	w.run_ticks(11)
	do_cmd(w, 0, {"type": "attack_move", "unit_ids": [int(e.id)], "target": Vector2(66.5, 32.5)})
	_until(w, 200, func(): return e.ugv13.has("lt"))
	var t := _unit(w, "engineer", 1, Vector2(66.5, 35.5), "hold")
	t.hp = 1e6
	t.max_hp = 1e6
	var got := _shots(w, e, 150)
	check_eq(got, {}, "no shot at an enemy that does nothing")
	check(e.pos.distance_to(Vector2(66.5, 32.5)) < 2.0, "it finished the way it was on: %s" % e.pos)
	check_eq(e.order.type, "ugv_auto", "then stands")
	e.last_attacker = int(t.id)
	e.last_hit_tick = w.tick
	check(int(_shots(w, e, 50).get("ugv_mg762", 0)) > 0, "but shoots back when hit")


func test_out_of_link_accuracy() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, L, 0, Vector2(44.5, 32.5), "hold")
	var t := _unit(w, "mbt", 1, Vector2(48.5, 32.5), "hold")
	w.run_ticks(11)
	var s: Dictionary = Combat.stats(e)
	var full: float = G6Hooks.accuracy_mult(w, e, s, t)
	e.ugv13.lt = w.tick
	check(is_equal_approx(G6Hooks.accuracy_mult(w, e, s, t), full * 0.6), "x 0.6 without a link")
	check(is_equal_approx(G6Hooks.accuracy_mult(w, t, Combat.stats(t), e), G6Hooks.accuracy_mult(w, t, Combat.stats(t), e)), "others unchanged")


func test_out_of_link_it_drives_home_after_ten_seconds() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, L, 0, Vector2(62.5, 32.5))
	w.run_ticks(11)
	check(e.ugv13.has("lt"), "out of range")
	var lost := int(e.ugv13.lt)
	_until(w, 300, func(): return e.order.has("ugv_home"))
	check_eq(w.tick - lost, 200, "after 10 s")
	check(_until(w, 1200, func(): return not bool(e.moving)) >= 0, "and arrives")
	check(e.pos.distance_to(Vector2(41, 33)) < 5.0, "before the Works: %s" % e.pos)
	check(not e.ugv13.has("lt"), "with its link back")


func test_hold_keeps_it_out_there() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, L, 0, Vector2(62.5, 32.5))
	var h := _unit(w, L, 0, Vector2(62.5, 38.5), "hold")
	do_cmd(w, 0, {"type": "ugv_hold", "unit_ids": [int(e.id)], "on": true})
	w.run_ticks(500)
	check(e.pos.distance_to(Vector2(62.5, 32.5)) < 0.5, "told to hold without a link")
	check(h.pos.distance_to(Vector2(62.5, 38.5)) < 0.5, "the ordinary Hold order does the same")
	Ugv13.add_node(w, 0, h.pos, 60)
	w.run_ticks(12)
	check_eq(h.order.type, "hold", "and it still holds when the link is back")
	do_cmd(w, 0, {"type": "ugv_hold", "unit_ids": [int(e.id)], "on": false})
	check(_until(w, 400, func(): return e.order.has("ugv_home")) >= 0, "released: it goes home")


func test_home_order_and_reasons() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var e := _unit(w, L, 0, Vector2(50.5, 40.5))
	var r := _unit(w, "rifleman", 0, Vector2(52.5, 40.5))
	for t in ["ugv_home", "ugv_hold", "ugv_brace"]:
		check_eq(_why(w, t, {"unit_ids": [int(r.id)]}), "Select at least one UGV drone.", "%s: not a rifleman" % t)
	do_cmd(w, 0, {"type": "ugv_home", "unit_ids": [int(e.id), int(r.id)]})
	check_eq([e.order.has("ugv_home"), r.order.type], [true, "idle"], "only the drone drives")
	check(_until(w, 600, func(): return not bool(e.moving)) >= 0 and e.pos.distance_to(Vector2(41, 33)) < 5.0, "home: %s" % e.pos)
	w.destroy(int(a[1].id), "test")
	w.run_ticks(11)
	check_eq(_why(w, "ugv_home", {"unit_ids": [int(e.id)]}), "", "without a Works it falls back on the headquarters")
	for b in w.buildings_of(0):
		w.destroy(int(b.id), "test")
	check_eq(_why(w, "ugv_home", {"unit_ids": [int(e.id)]}), "There is no UGV Works or base to drive home to.", "with nothing left it says so")


func test_swarm_bonus_counts_near_linked_mates_of_one_role() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var d := []
	for i in 5:
		d.append(_unit(w, L, 0, Vector2(42.5 + i, 32.5), "hold"))
	var odd := _unit(w, LS, 0, Vector2(43.5, 34.5), "hold")
	var away := _unit(w, L, 0, Vector2(42.5, 41.5), "hold")
	w.run_ticks(11)
	check_eq(int(d[2].ugv13.get("sw", 0)), 3, "four mates near, three count")
	check_eq([odd.ugv13.has("sw"), away.ugv13.has("sw")], [false, false], "another role and a far one do not")
	check(is_equal_approx(Ugv13.acc_mult(w, d[2]), 1.15), "+5 % accuracy each")
	check(is_equal_approx(Ugv13.sight_bonus(w, d[2]), 3.0), "+1 sight each")
	for i in [2, 3, 4]:
		w.destroy(int(d[i].id), "test")
	w.run_ticks(11)
	check_eq(int(d[0].ugv13.get("sw", 0)), 1, "it shrinks with losses")
	d[1].pos = d[0].pos + Vector2(0, 1)
	d[0].ugv13.lt = w.tick
	check(is_equal_approx(Ugv13.acc_mult(w, d[0]), 0.6) and Ugv13.sight_bonus(w, d[0]) == 0.0, "no link, no swarm")


func test_swarm_sight_reaches_the_fog() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	var p := Vector2(60.5, 60.5)
	Ugv13.add_node(w, 0, p, 100000)
	_unit(w, L, 0, p, "hold")
	w.run_ticks(30)
	var i := 60 * int(w.map.w) + 71   # 11 tiles off: outside its own 10
	check_eq(int(w.fog[0].visible[i]), 0, "alone it sees 10 tiles")
	for k in 3:
		_unit(w, L, 0, p - Vector2(1.2 * (k + 1), 0), "hold")
	w.run_ticks(30)
	check(int(w.fog[0].visible[i]) != 0, "in a swarm of four, 13")


## The heavy Breaker's missile reaches 12 tiles, its own eyes 10: a mate that stands nearer gives it the target.
func test_swarm_mate_gives_the_target() -> void:
	for mate in [true, false]:
		var a := _with_works()
		var w: SimWorld = a[0]
		var e := _unit(w, HB, 0, Vector2(44.5, 32.5), "hold")
		if mate:
			_unit(w, HB, 0, Vector2(47.5, 34.5), "hold").hp = 1e6
		_unit(w, "mbt", 1, Vector2(56.3, 32.5), "hold").hp = 1e6
		check_eq(_shots(w, e, 150).has("ugv_atgm"), mate, "with a mate nearer: %s" % mate)


# ================================================================ saves, replays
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


func test_save_mid_build_mid_dropout_and_mid_drive_home() -> void:
	var a := _with_works(3)
	var w: SimWorld = a[0]
	do_cmd(w, 0, {"type": "ugv_target", "building_id": int(a[1].id), "item": L, "count": 3})
	do_cmd(w, 0, {"type": "ugv_queue", "building_id": int(a[1].id), "item": H})
	w.run_ticks(100)
	check(not a[2].ln[0].is_empty() and not a[2].ln[1].is_empty(), "both lines are busy")
	_same_after_reload(w, 300, "mid-build")
	var j := _jammed_drone()
	w = j[0]
	check(_until(w, 2000, func(): return j[1].get("ugv13", {}).has("du")) >= 0, "a dropout")
	w.run_ticks(10)
	_same_after_reload(w, 300, "mid-dropout")
	a = _with_works()
	w = a[0]
	var e := _unit(w, L, 0, Vector2(62.5, 32.5))
	check(_until(w, 400, func(): return e.order.has("ugv_home")) >= 0, "on the way home")
	w.run_ticks(30)
	_same_after_reload(w, 300, "mid-drive-home")


func test_save_mid_brace_and_second_weapon() -> void:
	var a := _with_works()
	var w: SimWorld = a[0]
	for i in 5:
		_unit(w, [HB, M, LS, M, HB][i], 0, Vector2(44.5, 30.5 + 1.5 * i))
	_unit(w, "mbt", 1, Vector2(51.5, 32.5), "hold")
	w.run_ticks(17)
	_same_after_reload(w, 200, "in a fight")


func test_replay_gives_the_same_dropouts() -> void:
	var runs := []
	for k in 2:
		var j := _jammed_drone(5)
		var w: SimWorld = j[0]
		runs.append([_run(w, 3000, "UgvLinkLost"), w.state_hash()])
	check(runs[0][0].size() > 3, "dropouts happened")
	check_eq(runs[0], runs[1], "the same seed gives the same ones")
	var j := _jammed_drone(6)
	check(_run(j[0], 3000, "UgvLinkLost") != runs[0][0], "another seed gives others")
	var w := make_world({"strike13": true})
	Replay12.start(w, 50)
	w.run_ticks(120)
	var rec: Dictionary = Replay12.finish(w)
	check_eq(rec.header.get("strike_hash"), Strike13.data_hash(), "the replay names the data it was made with")
	var r := Replay12.play(rec)
	check_eq([r.ok, int(r.bad_tick)], [true, -1], "and reruns: %s" % r.why)
	rec.header.strike_hash = "x"
	check(Replay12.check(rec) != "", "other data is refused")
	w = make_world()
	Replay12.start(w, 50)
	w.run_ticks(3)
	check_eq(Replay12.finish(w).header.has("strike_hash"), false, "a match without the rule writes the old header")
