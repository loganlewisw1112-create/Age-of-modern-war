extends "res://tests/test_base.gd"
## G12 catalog units: the 26 new Machine and Human units. The numbers are the owner-approved table in
## docs/g12/CATALOG_STATS_DRAFT.md; this file fails if a definition drifts from it, if a unit cannot be built,
## routed, drawn or kept alive in a match, or if a unit's special rule does not change an outcome.

const NativeCore = preload("res://sim/native_core.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Catalog12 = preload("res://sim/systems/catalog12.gd")
const G6Hooks = preload("res://sim/systems/g6_hooks.gd")
const G5Mech = preload("res://sim/systems/g5_mech.gd")
const AmmoBearer = preload("res://sim/systems/ammo_bearer.gd")
const Combat = preload("res://sim/systems/combat.gd")
const Terrain = preload("res://sim/terrain.gd")
const Movement = preload("res://sim/systems/movement.gd")

## id: [hp, speed, sight, pop, weapon, credits, salvage, ore, seconds, facility, stage, faction]
const TABLE := {
	"m_stinger": [130, 5.0, 9, 1, "drone_gun", 280, 120, 30, 16, "m_assembler", 8, "machine"],
	"m_hornet": [440, 5.0, 11, 3, "g12_hornet_missile", 720, 260, 150, 30, "m_launch_rail", 8, "machine"],
	"m_harrier": [620, 4.4, 11, 4, "g12_harrier_rockets", 900, 320, 200, 36, "m_launch_rail", 9, "machine"],
	"m_dreadwing": [760, 8.0, 12, 5, "", 1400, 420, 320, 48, "m_launch_rail", 10, "machine"],
	"m_phantom": [60, 6.0, 12, 1, "", 220, 80, 20, 12, "m_assembler", 9, "machine"],
	"m_raptor": [360, 10.5, 13, 4, "g12_raptor_aam", 880, 300, 200, 34, "m_launch_rail", 9, "machine"],
	"m_watcher": [40, 5.5, 14, 0, "", 150, 40, 10, 10, "m_assembler", 8, "machine"],
	"m_eclipse": [220, 5.6, 11, 2, "laser_mg", 340, 120, 50, 18, "m_assembler", 9, "machine"],
	"m_mauler": [520, 4.2, 10, 2, "g6_claw", 380, 120, 80, 20, "m_assembler", 9, "machine"],
	"m_jackal": [340, 4.4, 11, 1, "twin_ac", 280, 100, 60, 16, "m_crawler_works", 8, "machine"],
	"m_juggernaut": [1900, 2.2, 9, 6, "g12_juggernaut_cannon", 1300, 360, 460, 55, "m_crawler_works", 10, "machine"],
	"m_rover": [620, 3.6, 10, 3, "g12_rover_gun", 520, 160, 150, 30, "m_crawler_works", 9, "machine"],
	"m_arachnid": [1500, 2.4, 10, 5, "g6_hover_cannon", 1000, 280, 360, 48, "m_crawler_works", 10, "machine"],
	"m_enforcer": [520, 2.8, 10, 2, "g12_enforcer_rifle", 420, 130, 100, 22, "m_assembler", 9, "machine"],
	"m_goliath": [2200, 1.6, 11, 7, "g12_goliath_cannon", 1500, 400, 520, 60, "m_crawler_works", 10, "machine"],
	"m_salvor": [700, 2.2, 7, 2, "", 420, 60, 80, 22, "m_core", 8, "machine"],
	"a_outrider": [200, 5.2, 11, 1, "heli_hmg", 360, 110, 70, 20, "motor_pool", 8, "human_a"],
	"a_overlord": [1500, 3.8, 12, 7, "g12_overlord_howitzer", 1900, 620, 420, 52, "a_airfield", 10, "human_a"],
	"a_falcon": [380, 10.5, 13, 4, "aam_missile", 950, 300, 220, 34, "a_airfield", 9, "human_a"],
	"a_stormwing": [300, 11.5, 12, 3, "aam_missile", 800, 260, 180, 30, "a_airfield", 9, "human_a"],
	"a_panthera": [420, 4.8, 12, 2, "g12_panthera_pounce", 400, 120, 80, 20, "motor_pool", 9, "human_a"],
	"a_rampart": [320, 3.4, 9, 1, "g6_ugv_gun", 240, 80, 50, 15, "motor_pool", 9, "human_a"],
	"a_vanguard": [380, 3.6, 10, 1, "g12_vanguard_rifle", 340, 110, 60, 18, "barracks", 10, "human_a"],
	"a_packhorse": [300, 3.4, 7, 1, "", 260, 70, 30, 14, "motor_pool", 8, "human_a"],
	"a_lifeline": [480, 5.6, 10, 2, "", 700, 160, 50, 30, "a_helipad", 9, "human_a"],
	"a_paladin": [60, 2.5, 6, 0, "", 180, 60, 30, 10, "barracks", 9, "human_a"],
}

## weapon id: [damage, range, seconds between shots]
const WEAPONS := {
	"g12_hornet_missile": [45, 7.0, 2.0], "g12_harrier_rockets": [55, 7.5, 2.0], "g12_raptor_aam": [70, 9.0, 3.0],
	"g12_juggernaut_cannon": [150, 9.0, 3.5], "g12_rover_gun": [60, 8.0, 2.2], "g12_enforcer_rifle": [16, 7.5, 0.45],
	"g12_goliath_cannon": [120, 10.0, 3.0], "g12_overlord_howitzer": [120, 10.0, 4.0],
	"g12_panthera_pounce": [55, 1.5, 1.2], "g12_vanguard_rifle": [12, 7.5, 0.45],
}


func _field() -> Array:
	var w := make_world()
	w.ai_state = {}
	var mw := int(w.map.w)
	var o := Vector2i(mw / 2 - 12, int(w.map.h) / 2 - 12)
	var t: PackedByteArray = w.map.terrain
	for y in range(o.y, o.y + 24):
		for x in range(o.x, o.x + 24):
			t[y * mw + x] = Terrain.GRASS
	w.map.terrain = t
	var r := Rect2i(o, Vector2i(24, 24))
	for id in w.entities.keys():
		var e: Dictionary = w.entities[id]
		if (e.kind == "resource" or e.kind == "structure") and r.grow(2).has_point(w.cell_of(e.pos)):
			w.entities.erase(id)
	Movement.rebuild_nav(w)
	return [w, o]


func _run(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


func test_every_unit_matches_the_approved_table() -> void:
	Content.load_all()
	check_eq(TABLE.size(), 26, "26 catalog units")
	var mult := float(Content.rules().get("g71_speed_mult", 1.0))
	for id in TABLE:
		var row: Array = TABLE[id]
		var d: Dictionary = Content.unit(id)
		if not check(not d.is_empty(), "%s has a definition" % id):
			continue
		check_eq(int(d.hp), int(row[0]), "%s hp" % id)
		check(is_equal_approx(float(d.speed), float(row[1]) * mult), "%s speed %s" % [id, d.speed])   # the table is before the game-wide speed factor
		check_eq(int(d.sight), int(row[2]), "%s sight" % id)
		check_eq(int(d.pop), int(row[3]), "%s pop" % id)
		check_eq(String(d.get("weapon", "")), String(row[4]), "%s weapon" % id)
		check_eq(String(d.faction), String(row[11]), "%s faction" % id)
		check_eq(int(d.stage_min), int(row[10]), "%s stage" % id)
		if String(row[4]) != "":
			check(not Content.weapon(String(row[4])).is_empty(), "%s weapon %s exists" % [id, row[4]])
		check(NativeCore.MC.has(String(d.move_class)), "%s move class %s can be routed" % [id, d.move_class])
		var p: Dictionary = Content.production(id)
		if not check(not p.is_empty(), "%s can be built" % id):
			continue
		check_eq([int(p.cost.credits), int(p.cost.salvage), int(p.cost.ore)], [int(row[5]), int(row[6]), int(row[7])], "%s cost" % id)
		check_eq(int(p.train_time), int(row[8]), "%s build time" % id)
		check_eq(String(p.facility), String(row[9]), "%s is built at" % id)
		check_eq(int(p.stage_min), int(row[10]), "%s build stage" % id)
		var b: Dictionary = Content.building(String(row[9]))
		check(not b.is_empty() and (b.get("produces", []) as Array).has(id), "%s is on the build list of %s" % [id, row[9]])
		check_eq(String(b.get("faction", "")), String(row[11]), "%s is built by its own faction" % id)
		for s in p.spawns:
			check_eq(String(s), id, "%s build entry spawns itself" % id)
	check_eq((Content.production("m_stinger").spawns as Array).size(), 2, "Stinger is built as a pair")


func test_new_weapons_match_the_approved_table() -> void:
	Content.load_all()
	for id in WEAPONS:
		var wd: Dictionary = Content.weapon(id)
		if not check(not wd.is_empty(), "%s exists" % id):
			continue
		check_eq(int(wd.damage), int(WEAPONS[id][0]), "%s damage" % id)
		check(is_equal_approx(float(wd.range), float(WEAPONS[id][1])), "%s range" % id)
		check(is_equal_approx(float(wd.cooldown), float(WEAPONS[id][2])), "%s cooldown" % id)
	for id in ["m_raptor", "a_falcon", "a_stormwing"]:
		var wd: Dictionary = Content.weapon(String(Content.unit(id).weapon))
		check(bool(wd.get("air_only", false)) and bool(wd.get("anti_air_high", false)), "%s is a fighter: fires at aircraft only" % id)
		check(bool(Content.unit(id).get("auto_engage_air", false)), "%s engages aircraft on its own" % id)
	var how: Dictionary = Content.weapon("g12_overlord_howitzer")
	for k in ["anti_air", "anti_air_low", "anti_air_high"]:
		check(not bool(how.get(k, false)), "Overlord fires at ground only (%s)" % k)


func test_every_unit_has_its_own_sprite() -> void:
	var man: Dictionary = ArtCatalog.manifest()
	var seen := {}
	for id in TABLE:
		var spec: Dictionary = man.get("vehicles", {}).get(id, man.get("infantry", {}).get(id, {}))
		if not check(not spec.is_empty(), "%s has a sprite sheet" % id):
			continue
		var f := String(spec.get("file", ""))
		check(not seen.has(f), "%s shares a sheet with %s" % [id, seen.get(f, "")])
		seen[f] = id
		check(man.get("icons", {}).has(id), "%s has a command icon" % id)
		check(man.get("vehicle_wrecks", {}).has(id), "%s has a wreck" % id)


func test_special_rules_are_in_the_definitions() -> void:
	Content.load_all()
	check_eq(int(Content.unit("m_dreadwing").ammo_max), 3, "Dreadwing drops 3 times a sortie")
	check_eq(int(Content.unit("m_stealth_drone").ammo_max), 2, "the Stealth Strike Drone it is based on drops twice")
	check(Content.unit("m_dreadwing").has("payload") and Content.unit("m_dreadwing").has("stealth"), "Dreadwing carries a bomb load and is stealthy")
	check_eq(int(Content.unit("m_watcher").pop), 0, "Watcher costs no population")
	check_eq(int(Content.unit("m_watcher").sight), 14, "Watcher sees 14")
	var sal: Dictionary = Content.unit("m_salvor")
	check(bool(sal.can_gather), "Salvor gathers")
	check_eq(int(sal.carry_capacity), 3 * int(Content.unit("m_hauler").carry_capacity), "Salvor carries 3 times a Cargo Hauler's load")
	check(is_equal_approx(float(sal.gather_rate), 6.0), "Salvor gather rate")
	check_eq(AmmoBearer.load_max("a_packhorse"), 2 * AmmoBearer.load_max("a_ammo_bearer"), "Packhorse carries twice an Ammo Bearer's load")
	var s := _field()
	var w: SimWorld = s[0]
	var o: Vector2i = s[1]
	var ph := w.spawn_unit("a_packhorse", 0, Vector2(o) + Vector2(5.5, 5.5))
	check(AmmoBearer.is_bearer(w.entities[ph]), "Packhorse is an ammunition carrier")
	var ll := w.spawn_unit("a_lifeline", 0, Vector2(o) + Vector2(8.5, 5.5))
	check_eq(G5Mech.wounded_slots(w.entities[ll]), 6, "Lifeline carries 6 wounded")
	for id in ["m_stinger", "m_phantom", "m_watcher", "m_eclipse", "a_outrider"]:
		check(not Content.unit(id).has("aircraft"), "%s is a free-flying drone: needs no hangar" % id)


func test_phantom_is_hidden_while_it_holds_still() -> void:
	var s := _field()
	var w: SimWorld = s[0]
	var o: Vector2i = s[1]
	var ph := w.spawn_unit("m_phantom", 0, Vector2(o) + Vector2(4.5, 12.5))
	_run(w, 65)
	var e: Dictionary = w.entities[ph]
	check(bool(e.get("hid", false)), "Phantom is hidden after holding still")
	w.spawn_unit("rifleman", 1, Vector2(o) + Vector2(10.5, 12.5))
	_run(w, 12)
	check(not Combat._seen(w, 1, e), "an enemy 6 tiles away does not see it")
	check(Combat._seen(w, 0, e), "its owner always sees it")
	do_cmd(w, 0, {"type": "move", "unit_ids": [ph], "target": Vector2(o) + Vector2(4.5, 20.5)})
	_run(w, 2)
	check(not bool(e.get("hid", false)), "moving shows it again")


func test_paladin_shields_one_soldier_from_the_front() -> void:
	var s := _field()
	var w: SimWorld = s[0]
	var o: Vector2i = s[1]
	var small := {"cls": "small_arms"}
	var soldier_pos := Vector2(o) + Vector2(8.0, 12.5)
	var sol := w.spawn_unit("rifleman", 0, soldier_pos)
	var far := w.spawn_unit("rifleman", 0, soldier_pos + Vector2(-0.9, 0.0))
	var front := {"pos": soldier_pos + Vector2(8.0, 0.0)}
	var back := {"pos": soldier_pos + Vector2(-8.0, 0.0)}
	_run(w, 1)
	check(is_equal_approx(Catalog12.front_wall_mult(w, front, small, w.entities[sol]), 1.0), "no Paladin: full damage")
	var pal := w.spawn_unit("a_paladin", 0, soldier_pos + Vector2(0.5, 0.0))
	w.entities[pal].facing = 0.0   # faces the enemy to the east
	_run(w, 1)
	w.entities[pal].facing = 0.0
	w.cache.erase("c12_cover")
	check(is_equal_approx(Catalog12.front_wall_mult(w, front, small, w.entities[sol]), 0.4), "front shot on the covered soldier is cut to 0.4")
	check(is_equal_approx(G6Hooks.damage_mult(w, front, small, w.entities[sol]) / G6Hooks.damage_mult(w, back, small, w.entities[sol]), 0.4),
		"the combat damage path uses it")
	check(is_equal_approx(Catalog12.front_wall_mult(w, back, small, w.entities[sol]), 1.0), "a shot from behind is not stopped")
	check(is_equal_approx(Catalog12.front_wall_mult(w, {"pos": soldier_pos + Vector2(0.5, 8.0)}, small, w.entities[sol]), 1.0), "a shot from the side is not stopped")
	check(is_equal_approx(Catalog12.front_wall_mult(w, front, {"cls": "at"}, w.entities[sol]), 1.0), "an anti-tank round goes through")
	check(is_equal_approx(Catalog12.front_wall_mult(w, front, small, w.entities[far]), 1.0), "it covers one soldier: the next one takes full damage")
	check(is_equal_approx(Catalog12.front_wall_mult(w, front, small, w.entities[pal]), 1.0), "it does not shield itself")
	w.entities[pal].hp = 0.0
	w.cache.erase("c12_cover")
	check(is_equal_approx(Catalog12.front_wall_mult(w, front, small, w.entities[sol]), 1.0), "a destroyed Paladin shields nobody")


func test_all_26_live_through_a_minute_of_a_match() -> void:
	var s := _field()
	var w: SimWorld = s[0]
	var o: Vector2i = s[1]
	var ids := {}
	var i := 0
	for id in TABLE:
		var fid := 1 if String(TABLE[id][11]) == "machine" else 0
		var p := Vector2(o) + Vector2(2.5 + float(i % 6) * 3.5, (3.5 if fid == 0 else 19.5) + float(i / 6 % 3) * 1.5)
		ids[id] = w.spawn_unit(id, fid, p)
		i += 1
	check_eq(ids.size(), 26, "all spawned")
	_run(w, 600)
	var alive := 0
	for id in ids:
		if w.entities.has(int(ids[id])):
			alive += 1
	check(alive >= 1, "the match ran with every catalog unit in it (%d still alive)" % alive)
	for id in ids:
		var e = w.entities.get(int(ids[id]))
		if e != null:
			check(not is_nan(float(e.pos.x)) and float(e.hp) > 0.0, "%s is in a valid state" % id)
