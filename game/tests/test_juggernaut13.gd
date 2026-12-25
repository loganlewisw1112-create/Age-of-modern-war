extends "res://tests/test_base.gd"
## G13 slice 8 JUG-01 to JUG-03 (sim/systems/jugg13.gd): the Juggernaut in the Heavy Battle Mech's place, its poses, weapons and
## defences, the three tiers, the R&D Hangar (assembly, repair), the Anvil carrying it; saves in the middle of everything; Modern Human
## only; nothing without the rule.

const SaveSystem = preload("res://sim/save_system.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Jugg13 = preload("res://sim/systems/jugg13.gd")
const Anvil13 = preload("res://sim/systems/anvil13.gd")
const Snap13 = preload("res://sim/systems/strike13_snap.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Combat = preload("res://sim/systems/combat.gd")
const View13 = preload("res://presentation/view/strike13_view.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const Comp13 = preload("res://presentation/art/composite13.gd")

const JUGG := "a_juggernaut"
const HANGAR := "a_juggernaut_hangar"
const MECH := "a_g71_heavy_mech"
const AT := Vector2i(24, 26)
const LANE := Vector2(31.5, 30.5)
const PAD := Vector2(33.5, 30.5)


func _field(extra := {}) -> SimWorld:
	var c := {"strike13": true, "practice13_s8": true}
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
		w.factions[fid].stage = 10
	w.credit(0, {"credits": 100000, "salvage": 100000, "ore": 100000, "fuel": 100000, "ammo": 100000}, "test")
	w.run_ticks(2)
	return w


func _power(w: SimWorld) -> void:
	for i in 4:
		w.spawn_building("generator", 0, Vector2i(16, 12 + 4 * i), true)


## [world, hangar, its row], powered.
func _hangar(extra := {}) -> Array:
	var w := _field(extra)
	_power(w)
	var b: Dictionary = w.entities[w.spawn_building(HANGAR, 0, AT, true)]
	w.run_ticks(2)
	return [w, b, w.sys_state.jugg13.hangars[int(b.id)]]


## [world, one Juggernaut].
func _jugg(extra := {}, at := Vector2(40.5, 44.5)) -> Array:
	var w := _field(extra)
	var id := w.spawn_unit(JUGG, 0, at)
	w.run_ticks(12)
	return [w, w.entities[id]]


func _do(w: SimWorld, type: String, args: Dictionary) -> String:
	var c := {"type": type, "issuer": 0}
	c.merge(args, true)
	var why := w.preview_command(c)
	if why == "":
		w.submit(c)
		w.run_ticks(1)
	return why


func _until(w: SimWorld, f: Callable, most := 1500) -> bool:
	for i in most:
		if f.call():
			return true
		w.run_ticks(1)
	return f.call()


## Every place unit id is held: on the map, in a ship, in a hangar. Always 1 for a living unit.
func _count(w: SimWorld, id: int) -> int:
	var n := int(w.entities.has(id))
	for k in w.entities:
		for u in w.entities[k].get("cargo", []):
			n += int(int(u.id) == id)
	for bid in w.sys_state.jugg13.hangars:
		var row: Dictionary = w.sys_state.jugg13.hangars[bid]
		n += int(row.has("in") and int(row["in"].id) == id)
	return n


func _again(w: SimWorld) -> SimWorld:
	var r := SaveSystem.decode_bytes(SaveSystem.encode_dict(w.to_dict()))
	return SimWorld.from_dict(r.get("body", r.get("dict", r)))


## The world and a save of it made now stay the same for n ticks.
func _same(w: SimWorld, n: int, what: String) -> void:
	var z := _again(w)
	check(z != null, what + ": the save loads")
	if z == null:
		return
	check_eq(z.state_hash(), w.state_hash(), what + ": same after loading")
	for i in 4:
		w.run_ticks(maxi(1, n / 4))
		z.run_ticks(maxi(1, n / 4))
		check_eq(z.state_hash(), w.state_hash(), what + ": same later (%d)" % i)


## An enemy that stands there and does not shoot.
func _tank(w: SimWorld, at: Vector2, hp := 60000.0, def := "mbt") -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_unit(def, 1, at)]
	e.hp = hp
	e.max_hp = maxf(hp, float(e.max_hp))
	e.ammo = 0
	e.comp.mobility = 0
	return e


## One of ours that sees what stands there.
func _spotter(w: SimWorld, at: Vector2) -> void:
	var e: Dictionary = w.entities[w.spawn_unit("rifleman", 0, at)]
	e.hp = 60000.0
	e.max_hp = 60000.0


## Shots by weapon id over n ticks.
func _shots(w: SimWorld, e: Dictionary, n: int) -> Dictionary:
	var seen := {}
	for i in n:
		w.run_ticks(1)
		for ev in w.events:
			if ev.type == "ShotFired" and int(ev.shooter) == int(e.id):
				seen[String(ev.weapon)] = int(seen.get(String(ev.weapon), 0)) + 1
	return seen


# ================================================================ JUG-00, JUG-01
func test_the_machine_tank_is_the_behemoth() -> void:
	check_eq(String(Content.unit("m_juggernaut").name), "Behemoth", "unit name")
	check_eq(String(Content.production("m_juggernaut").name), "Behemoth", "production name")
	check_eq(String(Content.unit(JUGG).name), "Juggernaut", "the walker keeps the name")
	check(FileAccess.get_file_as_string("res://tools/art/g12_catalog.gd").contains("M-11 BEHEMOTH"), "sheet label")
	check(FileAccess.get_file_as_string("res://tools/art/g12_catalog_models.gd").contains("M-11 BEHEMOTH"), "model label")


func test_it_replaces_the_heavy_battle_mech() -> void:
	var w := _field()
	var pool := w.spawn_building("motor_pool", 0, Vector2i(40, 40), true)
	check(Content.building("motor_pool").produces.has(MECH), "the G12 list itself is untouched")
	check(w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": pool, "item": MECH}).contains("Juggernaut R&D Hangar"), "says where it is built now")
	check(not Content.building("motor_pool").produces.has(JUGG), "and not there")
	check(w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": pool, "item": JUGG}) != "", "not by the ordinary queue either")
	var z := make_world({})
	z.factions[0].stage = 10
	z.credit(0, {"credits": 9000, "salvage": 9000, "ore": 9000}, "test")
	pool = z.spawn_building("motor_pool", 0, Vector2i(40, 40), true)
	check_eq(z.preview_command({"type": "queue_unit", "issuer": 0, "building_id": pool, "item": MECH}), "Heavy Battle Mech: Requires research: plasma_cannon.", "without the rule it is as on G12")
	check(not Strike13.may_own(z, 0, JUGG) and not Strike13.may_own(z, 0, HANGAR), "and no Juggernaut")
	check(not z.sys_state.has("jugg13"), "nor any state")


## U3-29: a save with a Heavy Battle Mech loads and plays on, with the rule on and off.
func test_old_mech_saves_play_on() -> void:
	for rule in [false, true]:
		var w := make_world({"strike13": true} if rule else {})
		var id := w.spawn_unit(MECH, 0, Vector2(w.entities[int(w.buildings_of(0)[0].id)].pos) + Vector2(6, 6))
		w.run_ticks(5)
		w.submit({"type": "move", "issuer": 0, "unit_ids": [id], "target": Vector2(w.entities[id].pos) + Vector2(5, 0)})
		w.run_ticks(5)
		var p0: Vector2 = w.entities[id].pos
		var z := _again(w)
		check(z != null and z.entities.has(id) and z.entities[id].def == MECH, "it is still a Heavy Battle Mech")
		z.run_ticks(60)
		w.run_ticks(60)
		check_eq(z.state_hash(), w.state_hash(), "plays on the same")
		check(Vector2(z.entities[id].pos).distance_to(p0) > 0.5, "and walks")


func test_the_two_limits_stay() -> void:
	var w := _field({"practice13_s8": false})
	w.spawn_building("motor_pool", 0, Vector2i(40, 40), true)
	check_eq(SimWorld.Construction.placement_error(w, 0, HANGAR, AT), Jugg13.R_LP, "refused")
	check_eq(Jugg13.place_reason(w, 0), Jugg13.R_LP, "only Last Protocol")
	w.sys_state.lp = {"base": {}}
	check_eq(Jugg13.place_reason(w, 0), "Requires research: Plasma cannon.", "and behind its research")
	SimWorld.Research71._st(w).done["plasma_cannon"] = true
	check_eq(Jugg13.place_reason(w, 0), "", "then it is open")


# ================================================================ JUG-03
func test_built_by_order() -> void:
	var w := _field()
	_power(w)
	w.credit(0, {"timber": 5000}, "test")
	var men := []
	for i in 4:
		men.append(w.spawn_unit("engineer", 0, Vector2(AT) + Vector2(2.5 + 6.0 * (i % 2), -0.8 + 10.6 * int(i / 2.0))))
	w.run_ticks(30)
	check(SimWorld.Construction.placement_error(w, 0, HANGAR, AT).contains("Motor Pool"), "needs a Motor Pool: " + SimWorld.Construction.placement_error(w, 0, HANGAR, AT))
	w.spawn_building("motor_pool", 0, Vector2i(50, 40), true)
	check_eq(SimWorld.Construction.placement_error(w, 0, HANGAR, AT), "", "then there is room for it")
	check_eq(_do(w, "build", {"def": HANGAR, "origin": AT, "unit_ids": men}), "", "ordered")
	check(_until(w, func(): return w.sys_state.jugg13.hangars.size() == 1, 6000), "built, and at work")
	check_eq(SimWorld.Construction.placement_error(w, 0, HANGAR, Vector2i(40, 30)) != "", true, "the only one")


func test_one_hangar_a_side() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	w.spawn_building("motor_pool", 0, Vector2i(50, 40), true)
	check_eq(SimWorld.Construction.placement_error(w, 0, HANGAR, Vector2i(40, 44)), Jugg13.R_ONE, "no second one")
	var cost: Dictionary = w.cost_of(0, HANGAR)
	if cost.has("timber"):
		check_eq(int(cost.timber), 1100, "a quarter of the credits in timber")
	var b2: Dictionary = w.entities[w.spawn_building(HANGAR, 0, Vector2i(24, 40), true)]   # by editor or capture
	w.run_ticks(3)
	check_eq(_do(w, "jugg_build", {"building_id": int(b2.id)}), Jugg13.W_SECOND, "a second one stands idle")
	check_eq(String(b2.status), Jugg13.W_SECOND, "and says so")
	check_eq(_do(w, "jugg_build", {"building_id": int(g[1].id)}), "", "the first one works")


func test_assembly_and_walk_out() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	var b: Dictionary = g[1]
	var had := int(w._balance(w.factions[0], "credits"))
	check_eq(_do(w, "jugg_build", {"building_id": int(b.id)}), "", "starts")
	check_eq(had - int(w._balance(w.factions[0], "credits")), 2200, "pays")
	check(_do(w, "jugg_build", {"building_id": int(b.id)}).contains("already"), "one at a time")
	check_eq(_do(w, "jugg_cancel", {"building_id": int(b.id)}), "", "can be stopped")
	check_eq(int(w._balance(w.factions[0], "credits")), had, "all of it comes back")
	_do(w, "jugg_build", {"building_id": int(b.id)})
	var seen := []
	for i in 1795:
		w.run_ticks(1)
		var s: String = Snap13.provide(w).b[int(b.id)].st if i % 50 == 0 else ""
		if s != "" and not seen.has(s):
			seen.append(s)
	check_eq(seen, ["asm1", "asm2", "asm3"], "three stages in the picture")
	check(w.units_of(0).all(func(u): return u.def != JUGG), "90 seconds, not less")
	check(_until(w, func(): return w.units_of(0).any(func(u): return u.def == JUGG), 10), "finished")
	var e: Dictionary = w.units_of(0).filter(func(u): return u.def == JUGG)[0]
	check(Vector2(e.pos).distance_to(LANE) < 0.2, "in the open door")
	check_eq(Snap13.provide(w).b[int(b.id)].st, "doors", "the doors are open")
	check(_until(w, func(): return Vector2(e.pos).distance_to(PAD) < 0.4, 200), "walks out to the pad")
	w.run_ticks(60)
	check_eq(Snap13.provide(w).b[int(b.id)].st, "idle", "and they shut")
	check_eq(int(w.factions[0].pop), 8, "counted once")
	var foe := _tank(w, Vector2(40.5, 30.5))
	check(not Movement.is_passable_e(w, foe, AT + Vector2i(9, 4)), "no enemy drives in")
	_do(w, "jugg_build", {"building_id": int(b.id)})
	w.run_ticks(1801)
	check_eq(String(b.status), Jugg13.W_LANE, "the next one waits while the pad is taken")
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(44.5, 44.5)})
	check(_until(w, func(): return w.units_of(0).filter(func(u): return u.def == JUGG).size() == 2, 300), "then comes out")


func test_assembly_needs_power_and_room() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	_do(w, "jugg_build", {"building_id": int(g[1].id)})
	for x in w.buildings_of(0, "generator"):
		w.destroy(int(x.id), "test")
	w.run_ticks(30)
	var left := int(g[2].b.left)
	w.run_ticks(20)
	check_eq(int(g[2].b.left), left, "stands still without power")
	check_eq(String(g[1].status), Anvil13.W_POWER, "and says why")
	_power(w)
	g[2].b.left = 3
	w.factions[0].pop_cap_floor = 0
	w.run_ticks(3)
	var fill := []
	while int(w.factions[0].pop_cap) - int(w.factions[0].pop) >= 8 and fill.size() < 60:
		fill.append(w.spawn_unit("mbt", 0, Vector2(44.5 + 2.0 * (fill.size() % 8), 40.5 + 2.0 * int(fill.size() / 8.0))))
		g[2].b.left = 3
		w.run_ticks(1)
	w.run_ticks(5)
	check_eq(String(g[1].status), Anvil13.W_POP, "waits for population")
	w.factions[0].pop_cap_floor = 200
	w.run_ticks(3)
	check(not g[2].has("b"), "and finishes")


func test_repair_and_rearm() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	var e: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Vector2(42.5, 34.5))]
	var id := int(e.id)
	w.spawn_unit("rifleman", 0, Vector2(20.5, 44.5))
	w.run_ticks(12)
	check(_do(w, "jugg_repair", {"unit_ids": [id]}).contains("good order"), "nothing to do")
	e.hp = 1800.0
	e.ammo = 20
	e.fuel = 100.0
	e.comp.weapon = 40
	e.jugg13.m = 2
	e.jugg13.era = 1
	e.jugg13.ml = 0
	var salvage := int(w._balance(w.factions[0], "salvage"))
	check_eq(_do(w, "jugg_repair", {"unit_ids": [id]}), "", "goes")
	check(_until(w, func(): return g[2].has("in"), 400), "walks in")
	check(not w.entities.has(id) and _count(w, id) == 1, "off the map, held once")
	w.run_ticks(70)
	check_eq(Snap13.provide(w).b[int(g[1].id)].st, "repair", "seen on the cradle")
	check_eq(int(w.factions[0].pop), 8 + 1, "still counts for population, beside the rifleman")
	check(_until(w, func(): return w.entities.has(id), 1200), "comes out by itself")
	e = w.entities[id]
	check(Jugg13.SimIndex.of(w, "unit").any(func(x): return int(x.id) == id), "every system finds it again")
	var order := w.entities.keys()
	order.sort()
	check(int(order[-1]) > id and w.entities.keys() == order, "in its old place in the list, as after loading a save")
	check_eq([float(e.hp), int(e.ammo), float(e.fuel), int(e.comp.weapon), int(e.jugg13.m), int(e.jugg13.era), int(e.jugg13.ml)], [2800.0, 120, 500.0, 100, 12, 6, 8], "whole and full")
	check_eq(salvage - int(w._balance(w.factions[0], "salvage")), 200, "20 salvage for 100 points, as every repair")
	check(_until(w, func(): return Vector2(e.pos).distance_to(PAD) < 0.5, 200), "out on the pad")
	# leaves early on order; short of salvage it waits and says so
	e.hp = 500.0
	_do(w, "jugg_repair", {"unit_ids": [id]})
	check(_until(w, func(): return g[2].has("in"), 200), "taken in again")
	w.factions[0].stock.salvage = 0
	w.run_ticks(45)
	check(String(g[1].status).contains("salvage"), "waits for salvage: %s" % g[1].status)
	check_eq(_do(w, "jugg_out", {"building_id": int(g[1].id)}), "", "out now")
	check(_until(w, func(): return w.entities.has(id), 5) and float(w.entities[id].hp) < 2800.0, "as it is")


func test_another_order_ends_the_walk_to_the_hangar() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	var e: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Vector2(48.5, 34.5))]
	w.run_ticks(12)
	e.hp = 900.0
	_do(w, "jugg_repair", {"unit_ids": [int(e.id)]})
	w.run_ticks(20)
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(52.5, 44.5)})
	w.run_ticks(2)
	check(not e.jugg13.has("rp"), "forgotten")
	check(_until(w, func(): return Vector2(e.pos).distance_to(Vector2(52.5, 44.5)) < 1.0, 800), "goes where it is told")


func test_a_lost_hangar_gives_it_back() -> void:
	for taken in [false, true]:
		var g := _hangar()
		var w: SimWorld = g[0]
		var e: Dictionary = w.entities[w.spawn_unit(JUGG, 0, PAD)]
		w.run_ticks(12)
		e.fuel = 200.0
		_do(w, "jugg_repair", {"unit_ids": [int(e.id)]})
		w.run_ticks(3)
		check(g[2].has("in"), "inside")
		if taken:
			g[1].owner = 1
		else:
			w.destroy(int(g[1].id), "test")
		w.run_ticks(12)
		check_eq(_count(w, int(e.id)), 1, "one of it")
		check(w.entities.has(int(e.id)) and int(e.owner) == 0 and absf(float(e.hp) - 1400.0) < 1.0, "outside, ours, at half health")
		check((w.nav.get("gates", {}) as Dictionary).is_empty() or taken, "the gate goes with the building")
		check_eq(int(w.factions[0].pop), 8, "counted once")
		_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(46.5, 44.5)})
		check(_until(w, func(): return Vector2(e.pos).distance_to(Vector2(46.5, 44.5)) < 1.0, 900), "and walks away")


func test_three_tiers_change_unit_and_building() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	var bid := int(g[1].id)
	var e: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Vector2(44.5, 44.5))]
	w.run_ticks(12)
	check(_do(w, "research", {"project": "jugg_t2", "building_id": bid}) != "", "in order")
	var pictures := [Snap13.provide(w).b[bid].tier]
	var speed := Jugg13.speed_mult(w, e)
	for i in 3:
		check_eq(_do(w, "research", {"project": "jugg_t%d" % (i + 1), "building_id": bid}), "", "tier %d starts" % (i + 1))
		check_eq(Snap13.provide(w).b[bid].st, "research", "seen on the building")
		w.factions[0].research.progress = 0.999
		w.run_ticks(60)
		check_eq(Jugg13.tier(w, 0), i + 1, "tier %d done" % (i + 1))
		pictures.append(Snap13.provide(w).b[bid].tier)
	check_eq(pictures, [1, 1, 2, 3], "the building of tiers 1, 2 and 3")
	check_eq([float(e.max_hp), float(e.hp)], [3360.0, 3360.0], "20 % more hit points on the one that stands there")
	check_eq(Jugg13.tiles_max(w, 0), 9, "three more tiles")
	check_eq(Jugg13.refresh_ticks(w, 0), 300, "launchers a quarter faster")
	check(Jugg13.speed_mult(w, e) > speed, "faster legs")
	check(absf(Jugg13.damage_mult(w, e, {"weapon": "jugg_cannon"}, {}) - 1.12) < 0.001, "harder cannon")
	var z := w.spawn_building(HANGAR, 1, Vector2i(50, 26), true) if String(w.factions[1].faction_def) == "human_a" else -1
	if z >= 0:
		check_eq(Jugg13.tier(w, 1), 0, "only for the side that did it")


# ================================================================ JUG-02: poses
func test_siege_brace() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	var ids := [int(e.id)]
	check_eq(_do(w, "jugg_brace", {"unit_ids": ids, "on": true}), "", "braces")
	w.run_ticks(10)
	check_eq(Jugg13.settled(e), "", "not at once")
	w.run_ticks(15)
	check_eq(Jugg13.settled(e), "brace", "braced")
	var s: Dictionary = Combat.stats(e)
	check_eq([Jugg13.range_mult(w, e, s), Jugg13.acc_mult(w, e), Jugg13.damage_mult(w, {}, {}, e)], [1.25, 1.15, 0.85], "reaches further, aims better, takes less")
	check_eq(Jugg13.range_mult(w, e, {"weapon": "jugg_mg"}), 1.0, "only the cannon reaches further")
	var foe := _tank(w, Vector2(54.5, 44.5))   # 14 tiles: beyond 12, within 15
	_spotter(w, Vector2(50.5, 46.5))
	check(int(_shots(w, e, 200).get("jugg_cannon", 0)) >= 2, "the twin cannon hits at 14 tiles")
	check_eq(e.pos, Vector2(40.5, 44.5), "without a step")
	_do(w, "move", {"unit_ids": ids, "target": Vector2(34.5, 44.5)})
	w.run_ticks(15)
	check_eq(e.pos, Vector2(40.5, 44.5), "stands up first")
	check(_until(w, func(): return Vector2(e.pos).distance_to(Vector2(34.5, 44.5)) < 0.8, 300), "then goes")
	check_eq([Jugg13.settled(e), Jugg13.range_mult(w, e, s)], ["", 1.0], "no bonus any more")
	w.destroy(int(foe.id), "test")
	_do(w, "jugg_brace", {"unit_ids": ids, "on": true})
	w.run_ticks(30)
	_do(w, "stop", {"unit_ids": ids})
	w.run_ticks(5)
	check_eq(Jugg13.settled(e), "brace", "stop leaves it braced")
	_do(w, "jugg_brace", {"unit_ids": ids, "on": false})
	w.run_ticks(30)
	check_eq([String(e.jugg13.po), String(e.order.type)], ["", "idle"], "up again")


## An order to shoot something the braced cannon reaches is carried out from where it stands, before nearer targets.
func test_braced_it_shoots_what_it_is_told() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	var near := _tank(w, Vector2(47.5, 44.5))
	var far := _tank(w, Vector2(54.5, 42.5))
	_spotter(w, Vector2(50.5, 47.5))
	_do(w, "jugg_brace", {"unit_ids": [int(e.id)], "on": true})
	w.run_ticks(30)
	_do(w, "attack", {"unit_ids": [int(e.id)], "target_id": int(far.id)})
	w.run_ticks(90)   # shells on their way
	var at := {}
	for i in 330:
		w.run_ticks(1)
		for ev in w.events:
			if ev.type == "ShotFired" and int(ev.shooter) == int(e.id) and ev.weapon == "jugg_cannon":
				at[int(ev.target)] = int(at.get(int(ev.target), 0)) + 1
	check_eq([Jugg13.settled(e), e.pos], ["brace", Vector2(40.5, 44.5)], "stays braced")
	check(at.keys() == [int(far.id)] and at[int(far.id)] in [6, 7, 8, 9], "two shots every four seconds, all at it: %s" % at)
	w.destroy(int(far.id), "test")
	check(int(_shots(w, e, 120).get("jugg_cannon", 0)) > 0 and w.entities.has(int(near.id)), "then at what is near")


func test_it_stands_its_ground() -> void:
	var g := _jugg()
	_tank(g[0], Vector2(46.5, 44.5))
	g[0].run_ticks(100)
	check_eq(g[1].pos, Vector2(40.5, 44.5), "no stepping back from a tank")


func test_a_far_target_gets_it_up() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	var foe := _tank(w, Vector2(62.5, 44.5))
	_spotter(w, Vector2(60.5, 47.5))
	_do(w, "jugg_brace", {"unit_ids": [int(e.id)], "on": true})
	w.run_ticks(30)
	_do(w, "attack", {"unit_ids": [int(e.id)], "target_id": int(foe.id)})
	check(_until(w, func(): return Vector2(e.pos).x > 42.0, 200), "gets up and closes in")
	check_eq([String(e.order.type), int(e.order.get("target_id", -1))], ["attack", int(foe.id)], "with the same order")


func test_crouch_and_hatch() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	_do(w, "jugg_crouch", {"unit_ids": [int(e.id)], "on": true})
	w.run_ticks(26)
	check_eq(Jugg13.settled(e), "crouch", "down")
	check_eq(Jugg13.damage_mult(w, {}, {}, e), 0.85, "harder to hurt")
	_do(w, "jugg_crouch", {"unit_ids": [int(e.id)], "on": false})
	w.run_ticks(26)
	var men := [w.spawn_unit("rifleman", 0, Vector2(44.5, 44.5)), w.spawn_unit("rifleman", 0, Vector2(44.5, 45.5)), w.spawn_unit("rifleman", 0, Vector2(44.5, 46.5))]
	check_eq(_do(w, "load", {"unit_ids": men, "carrier": int(e.id)}), "", "soldiers may ride along")
	var early := false
	for i in 400:
		w.run_ticks(1)
		early = early or (not (e.get("cargo", []) as Array).is_empty() and Jugg13.settled(e) != "hatch" and String(e.jugg13.po) != "hatch")
		if (e.get("cargo", []) as Array).size() == 2:
			break
	check(not early, "only up the stair")
	check_eq((e.cargo as Array).size(), 2, "two seats")
	check(_until(w, func(): return String(e.jugg13.po) == "", 200), "the hatch shuts by itself")
	check(_do(w, "jugg_repair", {"unit_ids": [int(e.id)]}) != "", "not into the hangar with men aboard")
	check_eq(_do(w, "unload", {"carrier": int(e.id)}), "", "out")
	check_eq((e.cargo as Array).size(), 2, "not before the stair is down")
	check(_until(w, func(): return (e.get("cargo", []) as Array).is_empty(), 60), "then they climb out")
	check(men.all(func(i): return _count(w, i) == 1), "nobody lost")
	check(_until(w, func(): return String(e.jugg13.po) == "", 200), "and it stands")


func test_no_cannon_from_a_crouch() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	_do(w, "jugg_crouch", {"unit_ids": [int(e.id)], "on": true})
	w.run_ticks(26)
	_tank(w, Vector2(46.5, 44.5))
	var seen := _shots(w, e, 200)
	check_eq(int(seen.get("jugg_cannon", 0)) + int(seen.get("jugg_missile", 0)) + int(seen.get("jugg_pod", 0)), 0, "only the small guns: %s" % seen)
	check(int(seen.get("jugg_mg", 0)) > 0, "the leg guns fire on")


func test_stomp_and_crush() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	var ids := [int(e.id)]
	var car := _tank(w, Vector2(42.5, 44.5), 9000.0, "a_apc")
	var far := _tank(w, Vector2(47.5, 44.5), 9000.0, "a_apc")
	var own := w.spawn_unit("mbt", 0, Vector2(38.4, 44.5))
	w.run_ticks(2)
	var own_hp := float(w.entities[own].hp)
	check_eq(_do(w, "jugg_stomp", {"unit_ids": ids}), "", "lifts a leg")
	var hit := 0.0
	var by := func(id: int) -> float:
		return w.events.reduce(func(m, ev): return m + (float(ev.get("amount", ev.get("damage", 1.0))) if ev.type == "Damage" and String(ev.get("weapon", "")) == "jugg_stomp" and int(ev.get("target", ev.get("id", -1))) == id else 0.0), 0.0)
	var n := 0
	var missed := 0.0
	for i in 25:
		w.run_ticks(1)
		hit += by.call(int(car.id))
		missed += by.call(int(far.id))
		n += w.events.filter(func(ev): return ev.type == "JuggStomp" and int(ev.hits) == 1).size()
	check_eq(n, 1, "one vehicle under it")
	check(hit > 200.0, "badly hurt: %s" % hit)
	check_eq(missed, 0.0, "not the far one")
	check_eq(float(w.entities[own].hp), own_hp, "no friend is hurt")
	check(_do(w, "jugg_stomp", {"unit_ids": ids}).contains("recover"), "not at once again")
	w.run_ticks(170)
	check_eq(_do(w, "jugg_stomp", {"unit_ids": ids}), "", "after eight seconds")
	w.run_ticks(25)
	_do(w, "jugg_brace", {"unit_ids": ids, "on": true})
	e.jugg13.erase("st")
	check(_do(w, "jugg_stomp", {"unit_ids": ids}).contains("planted"), "not while braced")
	_do(w, "jugg_brace", {"unit_ids": ids, "on": false})
	w.run_ticks(30)
	# crush: walking over a soldier; the guns are kept silent for this
	w.destroy(int(car.id), "test")
	w.destroy(int(far.id), "test")
	var man: Dictionary = w.entities[w.spawn_unit("rifleman", 1, Vector2(41.5, 44.5))]
	man.hp = 60000.0
	man.max_hp = 60000.0
	w.run_ticks(1)
	var was := float(man.hp)
	SimWorld.G4bMech._crush_step(w, e)
	check(float(man.hp) < was, "soldiers under its feet are crushed")
	check(int(SimWorld.G4bMech._state(w).defs.get(JUGG, 0)) & SimWorld.G4bMech.M_CRUSH != 0, "while it walks, by itself")


func test_stomp_goes_on_with_the_order() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(50.5, 44.5)})
	w.run_ticks(20)
	_do(w, "jugg_stomp", {"unit_ids": [int(e.id)]})
	var p: Vector2 = e.pos
	w.run_ticks(15)
	check_eq(e.pos, p, "stands for the stomp")
	check(_until(w, func(): return Vector2(e.pos).distance_to(Vector2(50.5, 44.5)) < 0.8, 400), "and walks on")


# ================================================================ JUG-02: weapons and defences
func test_all_weapons_fire() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	_tank(w, Vector2(46.5, 44.5))
	var bay := {}
	var seen := {}
	for i in 700:
		var s := _shots(w, e, 1)
		for k in s:
			seen[k] = int(seen.get(k, 0)) + int(s[k])
		if e.jugg13.has("bay"):
			bay[e.jugg13.bay.ph] = true
	for wid in ["jugg_cannon", "jugg_missile", "jugg_pod", "jugg_mg"]:
		check(int(seen.get(wid, 0)) > 0, "%s fires: %s" % [wid, seen])
	check(not seen.has("jugg_ciws"), "the close-in gun is for the air")
	check_eq(bay.keys(), ["rise", "fire", "in"], "the pods rise, fire and go in")
	check_eq(int(e.jugg13.m), 0, "twelve pod rockets, then only the hangar has more")
	check_eq(int(seen.jugg_missile), 16, "eight launcher rounds, a refresh of 20 s, eight more")


func test_launchers_and_pods_are_held_and_refresh() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	_do(w, "jugg_launchers", {"unit_ids": [int(e.id)], "on": false})
	_do(w, "jugg_pods", {"unit_ids": [int(e.id)], "on": false})
	var foe := _tank(w, Vector2(46.5, 44.5))
	var seen := _shots(w, e, 150)
	check(not seen.has("jugg_missile") and not seen.has("jugg_pod"), "held: %s" % seen)
	_do(w, "jugg_launchers", {"unit_ids": [int(e.id)], "on": true})
	_until(w, func(): return int(e.jugg13.ml) <= 5, 200)
	w.destroy(int(foe.id), "test")
	w.run_ticks(180)
	check(int(e.jugg13.ml) < 8 and not e.jugg13.has("lr"), "keeps the rest for a while")
	w.run_ticks(430)
	check_eq(int(e.jugg13.ml), 8, "then refreshes by itself")


func test_close_in_gun_and_reactive_tiles() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	var foe := _tank(w, Vector2(70.5, 20.5))
	var missile := {"weapon": "t", "cls": "at", "guided": true, "indirect": false, "damage": 100.0, "splash": 0.0}
	var rocket := {"weapon": "t", "cls": "at", "guided": false, "indirect": false, "damage": 100.0, "splash": 0.0}
	var hooks := SimWorld.G6Hooks
	check(hooks.active(w) & hooks.G6_SHOT != 0 and hooks.active(w) & hooks.G6_RANGE != 0, "Combat asks")
	var hp := float(e.hp)
	check(hooks.shot_blocked(w, foe, missile, e, e.pos), "a missile is shot down")
	check_eq([float(e.hp), int(e.jugg13.era)], [hp, 6], "no scratch")
	check(hooks.shot_blocked(w, foe, missile, e, e.pos), "the next one meets a tile")
	check(float(e.hp) < hp and int(e.jugg13.era) == 5, "which takes most of it")
	var lost := hp - float(e.hp)
	hp = float(e.hp)
	SimWorld.Combat.Damage.apply_hit(w, foe, e, rocket, true)
	check(absf(lost / (hp - float(e.hp)) - 0.35) < 0.02, "a third gets through")
	check(not hooks.shot_blocked(w, foe, rocket, e, Vector2(e.pos) + Vector2(1, 0)), "a miss costs no tile")
	check(not hooks.shot_blocked(w, foe, {"weapon": "t", "cls": "small_arms", "guided": false, "damage": 5.0}, e, e.pos), "nor does a bullet")
	e.jugg13.era = 0
	check(not hooks.shot_blocked(w, foe, rocket, e, e.pos), "none left")
	w.run_ticks(81)
	check(hooks.shot_blocked(w, foe, missile, e, e.pos), "the gun is ready after four seconds")
	check(not hooks.shot_blocked(w, foe, missile, w.entities[w.spawn_unit("mbt", 0, Vector2(44.5, 44.5))], Vector2(44.5, 44.5)), "it covers only itself")


func test_smoke() -> void:
	var g := _jugg()
	var w: SimWorld = g[0]
	var e: Dictionary = g[1]
	check_eq(_do(w, "jugg_smoke", {"unit_ids": [int(e.id)]}), "", "by order")
	check_eq([int(e.jugg13.sm), w.sys_state.senses7.smoke.size()], [2, 1], "a real cloud")
	check(_do(w, "jugg_smoke", {"unit_ids": [int(e.id)]}) != "", "not two at once")
	w.run_ticks(620)
	check_eq(int(e.jugg13.sm), 3, "the charge comes back")
	e.hp = 1000.0
	w.run_ticks(5)
	check_eq(int(e.jugg13.sm), 3, "not without a hit")
	e.last_hit_tick = w.tick
	w.run_ticks(2)
	check_eq(int(e.jugg13.sm), 2, "hit below 40 %: by itself")


# ================================================================ the Anvil carries it (U3-28)
func _ship(w: SimWorld) -> Dictionary:
	_power(w)
	var y := w.spawn_building("a_anvil_drop_facility", 0, Vector2i(24, 10), true)
	w.run_ticks(2)
	return w.entities[int(w.sys_state.anvil13.yards[y].ships[0])]


func test_the_anvil_carries_it_crouched() -> void:
	var g := _jugg({}, Vector2(30.5, 44.5))
	var w: SimWorld = g[0]
	var u: Dictionary = g[1]
	var e := _ship(w)
	var id := int(u.id)
	w.run_ticks(12)
	var pop := int(w.factions[0].pop)
	var goal := Vector2(50.5, 45.5)
	_do(w, "jugg_brace", {"unit_ids": [id], "on": true})
	w.run_ticks(30)
	check_eq(_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": id, "target": goal}), "", "one order")
	check(_until(w, func(): return e.anvil13.ph == "clamp"), "comes down over it")
	check_eq(Jugg13.settled(u), "crouch", "and clamps only when it is down")
	var hung := false
	for i in 2500:
		w.run_ticks(1)
		if _count(w, id) != 1:
			check_eq(_count(w, id), 1, "counted once at tick %d" % w.tick)
			return
		if i % 37 == 0:
			w.cache.erase("eco_pop")
			w.run_ticks(1)
			check_eq(int(w.factions[0].pop), pop, "the population stays the same")
		if not hung and Anvil13.load_of(e) != null and e.anvil13.ph == "air":
			hung = true
			var x: Dictionary = Snap13.provide(w).u[int(e.id)].load
			check_eq([x.kind, x.off, x.crouch, x.def], ["mech", -5.95, true, JUGG], "drawn crouched below the ship")
			_same(w, 40, "a save in mid-carry")
			check_eq(_count(_again(w), id), 1, "counted once in the save too")
		if hung and w.entities.has(id):
			break
	check(hung and w.entities.has(id), "carried and set down")
	check(Vector2(u.pos).distance_to(goal) < 0.01 and w.entities[id] == u, "exactly there")
	check(_until(w, func(): return String(u.jugg13.po) == "", 80), "stands up by itself")
	_do(w, "move", {"unit_ids": [id], "target": Vector2(46.5, 48.5)})
	check(_until(w, func(): return Vector2(u.pos).distance_to(Vector2(46.5, 48.5)) < 1.0, 600), "and walks on")


func test_broken_off_pickup_lets_it_stand() -> void:
	var g := _jugg({}, Vector2(30.5, 44.5))
	var w: SimWorld = g[0]
	var u: Dictionary = g[1]
	var e := _ship(w)
	_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": int(u.id)})
	check(_until(w, func(): return Jugg13.settled(u) == "crouch"), "crouches for the ship")
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(50.5, 20.5)})
	check(_until(w, func(): return String(u.jugg13.po) == "" and String(u.order.type) == "idle", 120), "stands up when it leaves")


func test_a_disabled_one_is_flown_to_the_hangar() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	var u: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Vector2(50.5, 44.5))]
	var id := int(u.id)
	var e := _ship(w)
	w.run_ticks(12)
	u.comp.mobility = 0
	u.hp = 700.0
	check(_do(w, "jugg_repair", {"unit_ids": [id]}).contains("Anvil"), "cannot walk there")
	var tank := w.spawn_unit("mbt", 0, Vector2(46.5, 46.5))
	check(_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank, "building_id": int(g[1].id)}).contains("Only a Juggernaut"), "no tanks on that pad")
	check_eq(_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": id, "building_id": int(g[1].id)}), "", "to the hangar's pad")
	check(_until(w, func(): return not w.entities.has(id)) and _until(w, func(): return w.entities.has(id)), "flown there")
	check(Vector2(u.pos).distance_to(PAD) < 0.01, "on the pad")
	check_eq(_do(w, "jugg_repair", {"unit_ids": [id]}), "", "the crane takes it in")
	check(_until(w, func(): return g[2].has("in"), 100), "inside")
	check(_until(w, func(): return w.entities.has(id), 1500), "repaired")
	check_eq([int(u.comp.mobility), float(u.hp)], [100, 2800.0], "walks again")


# ================================================================ FCT-S8, SAFE-S8
func test_saves_in_the_middle() -> void:
	var g := _hangar()
	var w: SimWorld = g[0]
	var e: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Vector2(42.5, 40.5))]
	var ids := [int(e.id)]
	_do(w, "jugg_build", {"building_id": int(g[1].id)})
	w.run_ticks(12)
	_same(w, 60, "mid-assembly")
	_do(w, "jugg_brace", {"unit_ids": ids, "on": true})
	w.run_ticks(9)
	_same(w, 40, "half braced")
	_tank(w, Vector2(50.5, 40.5))
	w.run_ticks(25)
	_same(w, 80, "in a fight")
	_do(w, "move", {"unit_ids": ids, "target": Vector2(44.5, 44.5)})
	w.run_ticks(5)
	_same(w, 60, "standing up with an order waiting")
	_do(w, "jugg_stomp", {"unit_ids": ids})
	w.run_ticks(4)
	_same(w, 40, "in a stomp")
	e.hp = 900.0
	_do(w, "jugg_repair", {"unit_ids": ids})
	w.run_ticks(20)
	_same(w, 40, "on the way to the hangar")
	check(_until(w, func(): return g[2].has("in"), 800), "inside")
	w.run_ticks(30)
	_same(w, 60, "under repair")
	g[2].b.left = 4
	_same(w, 400, "out again, the next one done")


func test_other_sides_get_nothing() -> void:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	for def in ["human_b", "machine"]:
		sides[1].faction = def
		sides[1].ai = false
		var g := _hangar({"sides": sides})
		var w: SimWorld = g[0]
		check_eq(String(w.factions[1].faction_def), def, "the other side")
		w.credit(1, {"credits": 100000, "salvage": 100000, "ore": 100000}, "test")
		check(not Strike13.may_own(w, 1, JUGG) and not Strike13.may_own(w, 1, HANGAR), "not by editor or trigger")
		check_eq(w.spawn_building(HANGAR, 1, Vector2i(44, 44), true), -1, "not by an old map")
		check_eq(SimWorld.Construction.placement_error(w, 1, HANGAR, Vector2i(44, 44)), Strike13.NOT_OURS, "not by building")
		_do(w, "jugg_build", {"building_id": int(g[1].id)})
		var e: Dictionary = w.entities[w.spawn_unit(JUGG, 0, Vector2(44.5, 44.5))]
		w.run_ticks(12)
		g[1].owner = 1
		e.owner = 1
		w.run_ticks(3)
		for c in [{"type": "jugg_build", "building_id": int(g[1].id)}, {"type": "jugg_brace", "unit_ids": [int(e.id)]}, {"type": "jugg_repair", "unit_ids": [int(e.id)]}, {"type": "research", "project": "jugg_t1", "building_id": int(g[1].id)}]:
			c.issuer = 1
			check(w.preview_command(c) != "", "%s is refused" % c.type)
		check_eq(w.preview_command({"type": "jugg_brace", "issuer": 1, "unit_ids": [int(e.id)]}), Strike13.NOT_OURS, "with the reason")
		check(not w.sys_state.jugg13.hangars.has(int(g[1].id)), "a taken hangar does nothing")
		check((w.nav.get("gates", {}) as Dictionary).is_empty(), "and its apron is shut")


func test_off_there_is_nothing() -> void:
	var w := make_world({})
	w.run_ticks(5)
	check(not w.sys_state.has("jugg13"), "no state")
	check_eq(w.preview_command({"type": "jugg_build", "issuer": 0, "building_id": int(w.buildings_of(0)[0].id)}), Strike13.NOT_ON, "no orders")
	check(not Content.ids("units").has(JUGG) and not Content.ids("production").has(JUGG) and not Content.ids("buildings").has(HANGAR), "in no list")


# ================================================================ pictures
func test_frames_follow_it() -> void:
	var x := {"jugg": 0, "po": "", "p": 0.0, "smoke": false, "night": false}
	var name := func(more: Dictionary, fl := 0, hp := 1.0) -> String:
		var y := x.duplicate()
		y.merge(more, true)
		return View13.jugg_frame(y, fl, hp)
	check_eq(name.call({}), "", "standing: the ordinary choice")
	check_eq(name.call({"smoke": true, "ev": ["ml", 0.5]}, RenderSnap.FLAG_MOVING), "", "walking: the ordinary legs")
	check_eq([name.call({"po": "brace", "p": 0.3}), name.call({"po": "brace", "p": 1.0}), name.call({"po": "brace", "p": 1.0}, RenderSnap.FLAG_FIRING)], ["brace12_1", "brace", "brace_fire"], "brace")
	check_eq([name.call({"po": "crouch", "p": 0.9}), name.call({"po": "crouch", "p": 1.0})], ["crouch12_3", "crouch"], "crouch")
	check_eq([name.call({"po": "hatch", "p": 0.0}), name.call({"po": "hatch", "p": 1.0})], ["board12_0", "board"], "hatch")
	check_eq(name.call({"po": "stomp", "p": 0.6}), "stomp12_2", "stomp")
	check_eq([name.call({"bay": ["rise", 0.5]}), name.call({"bay": ["fire", 0.0]}), name.call({"bay": ["in", 0.9]})], ["pods12_2", "pods_fire", "pods12_0"], "flank pods")
	check_eq([name.call({"ev": ["ml", 0.5]}), name.call({"ev": ["mlr", 0.9]}), name.call({"ev": ["ciws", 0.5]}), name.call({"ev": ["mg", 0.1]}), name.call({"ev": ["era", 0.1]})], ["ml12_2", "mlr12_3", "ciws12_1", "mg", "era"], "weapons")
	check_eq([name.call({"smoke": true}), name.call({"night": true}), name.call({}, 0, 0.6), name.call({}, 0, 0.1)], ["smoke", "lights", "dmg1", "critical"], "smoke, lights, damage")
	var frames: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_juggernaut/manifest.json")).vehicles.a_juggernaut.frames
	for f in ["brace12_0", "brace12_3", "crouch12_0", "board12_3", "stomp12_3", "pods12_0", "pods12_3", "ml12_3", "mlr12_3", "ciws12_2", "lights", "critical", "era", "mg", "smoke", "crouch"]:
		check(frames.has(f), "the sheet has " + f)


## Two of the four camera turns look at the hangar from behind: there its hall is drawn in front of what stands on the apron, and what
## stands on the camera's side of the hall is drawn in front of that.
func test_the_hall_hides_the_apron_behind_it() -> void:
	var was := ViewUtil.view_facing
	var seen := []
	for f in 4:
		ViewUtil.view_facing = f
		var l := Comp13.hall_line()
		seen.append(l.size())
		var c := ViewUtil.iso(Vector2.ZERO)
		var lane_y := (ViewUtil.iso(Vector2(1.5, 0.0)) - c).y
		if l.is_empty():
			check(lane_y > Comp13.strip_depth(Vector2i(12, 9), 0.0, true), "in front: a walker in the lane is drawn on the picture")
			continue
		check(l[0].x < l[1].x and l[1].x < l[2].x, "left to right")
		var x := (ViewUtil.iso(Vector2(1.5, 0.0)) - c).x
		var i := 0 if x < l[1].x else 1
		check(lane_y < lerpf(l[i].y, l[i + 1].y, (x - l[i].x) / (l[i + 1].x - l[i].x)), "behind: the hall comes after a walker in the lane")
	ViewUtil.view_facing = was
	seen.sort()
	check_eq(seen, [0, 0, 3, 3], "two views from the front, two from behind")
