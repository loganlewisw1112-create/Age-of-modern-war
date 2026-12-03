extends "res://tests/test_base.gd"
## G12 slice 9: doctrine and formation identity (sim/systems/doctrine12.gd, match config key `doctrine`).

const D = preload("res://sim/systems/doctrine12.gd")
const Combat = preload("res://sim/systems/combat.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_doctrine12.sav"
const T := 20


func _match(doc = null) -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].ai = false
	if doc != null:
		c.doctrine = doc
	return SimWorld.new_match(c)


func test_off_keeps_nothing() -> void:
	var w := _match()
	for i in 60:
		w.step()
	check(not w.sys_state.has("doc12"), "no state without a doctrine")
	check_eq(D.formation_name(w, 0), "", "no formation name")
	var plain := SimWorld.new_match(SimWorld.default_config())
	var again := SimWorld.new_match(SimWorld.default_config())
	for i in 100:
		plain.step()
		again.step()
	check_eq(again.state_hash(), plain.state_hash(), "a match without the key hashes as before")
	var c := SimWorld.default_config()
	c.doctrine = {"0": "blitz"}
	check(SimWorld.validate_config(c).contains("unknown doctrine"), "an unknown doctrine is a config error")
	c.doctrine = {"zero": "armour"}
	check(SimWorld.validate_config(c).contains("side number"), "a key that is not a side number is a config error")
	c.doctrine = "armour"
	check(SimWorld.validate_config(c).contains("dictionary"), "a doctrine that is not a dictionary is a config error")
	check_eq(D.catalogue().size(), 5, "five doctrines")


func test_factors_by_class() -> void:
	var w := _match({"0": "armour", "1": "defence"})
	var mid := Vector2(w.map.w, w.map.h) * 0.5
	var tank: Dictionary = w.entities[w.spawn_unit("mbt", 0, mid)]
	var rifle: Dictionary = w.entities[w.spawn_unit("rifleman", 0, mid + Vector2(2, 0))]
	var foe: Dictionary = w.entities[w.spawn_unit("rifleman", 1, mid + Vector2(6, 0))]
	var bld: Dictionary = w.buildings_of(1)[0]
	check_eq(D.class_of(tank), "vehicle", "a tank is a vehicle")
	check_eq(D.class_of(rifle), "foot", "a rifleman is foot")
	check_eq(D.class_of(bld), "building", "a headquarters is a building")
	check_eq(D.speed_mult(w, tank), 1.10, "armour: vehicles are faster")
	check_eq(D.speed_mult(w, rifle), 1.0, "armour: foot speed unchanged")
	check_eq(D.acc_mult(w, rifle), 0.95, "armour: foot soldiers shoot worse")
	check_eq(D.acc_mult(w, tank), 1.0, "armour: vehicle accuracy unchanged")
	check(is_equal_approx(D.dmg_mult(w, rifle, bld), 0.85), "defence: a structure takes 15% less")
	check(is_equal_approx(D.dmg_mult(w, rifle, foe), 0.95), "defence: a foot soldier takes 5% less")
	check(is_equal_approx(D.dmg_mult(w, foe, tank), 0.92), "armour: a vehicle takes 8% less")
	check(is_equal_approx(Combat._g4_mult(w, rifle, {"damage": 10.0, "accuracy": 1.0}, bld), 0.85), "the combat damage factor carries it for a structure")
	check(String(D.info(w, tank)[0]).contains("Armoured Brigade"), "the unit card names the formation: %s" % String(D.info(w, tank)[0]))
	check(String(D.info(w, tank)[1]).contains("speed +10%") and String(D.info(w, tank)[1]).contains("damage taken -8%"), "and what the doctrine does to this unit: %s" % String(D.info(w, tank)[1]))
	# the speed factor reaches the unit's real movement factor
	for i in 3 * T:
		w.step()
	var plain := _match()
	var ptank: Dictionary = plain.entities[plain.spawn_unit("mbt", 0, mid)]
	for i in 3 * T:
		plain.step()
	check(float(tank.get("mvm", 1.0)) > float(ptank.get("mvm", 1.0)) * 1.05, "the tank's movement factor is higher than without the doctrine: %s vs %s" % [str(tank.get("mvm", 1.0)), str(ptank.get("mvm", 1.0))])


func test_formation_name_honours_and_save() -> void:
	var w := _match({"0": "infantry"})
	check(D.formation_name(w, 0).ends_with("Rifle Brigade"), "an infantry side is a rifle brigade: %s" % D.formation_name(w, 0))
	check_eq(D.formation_name(w, 1), "", "a side without a doctrine has no formation name")
	check_eq(D.formation_name(_match({"0": "infantry"}), 0), D.formation_name(w, 0), "the same match gives the same name")
	check(D.honours(w, 0).is_empty(), "no honours at the start")
	w.factions[0].stats.killed = 25
	for i in 11 * T:
		w.step()
	var ids := []
	for h in D.honours(w, 0):
		ids.append(String(h.id))
	check(ids.has("first_blood") and ids.has("clean"), "kills earn First Blood and Clean Sweep: %s" % str(ids))
	check(not ids.has("hundred") and not ids.has("steadfast"), "but not the ones not yet earned")
	var n := D.honours(w, 0).size()
	for i in 11 * T:
		w.step()
	check_eq(D.honours(w, 0).size(), n, "an honour is given once")
	check(String(D.report_lines(w, 0)[1]).begins_with("Battle honour"), "the report lists them")
	check_eq(SaveSystem.save(w, TMP), "", "saved")
	var w2: SimWorld = SaveSystem.load(TMP)
	check(w2 != null and D.honours(w2, 0).size() == n and D.formation_name(w2, 0) == D.formation_name(w, 0), "name and honours are in the save")
	if w2 != null:
		for i in 60:
			w.step()
			w2.step()
		check_eq(w2.state_hash(), w.state_hash(), "the loaded match runs the same")


## A computer side with no entry picks a doctrine itself, from its faction's list, the same one every time.
func test_computer_side_picks_a_doctrine() -> void:
	var c := SimWorld.default_config()
	c.doctrine = {"0": "infantry"}
	var w := SimWorld.new_match(c)
	var pick := D.doctrine_of(w, 1)
	var opts: Array = D.rules().ai_pick.get(String(w.factions[1].faction_def), [])
	check(opts.has(pick), "the computer side picked one of its faction's doctrines: '%s'" % pick)
	check(D.formation_name(w, 1) != "", "and fights as a named formation: %s" % D.formation_name(w, 1))
	check_eq(D.doctrine_of(SimWorld.new_match(c), 1), pick, "the same match picks the same doctrine")
	var seen := {}
	for s in 12:
		c.seed = 100 + s
		seen[D.doctrine_of(SimWorld.new_match(c), 1)] = true
	check(seen.size() >= 2, "different seeds give different picks (%d seen)" % seen.size())
	c.doctrine = {"0": "infantry", "1": "defence"}
	check_eq(D.doctrine_of(SimWorld.new_match(c), 1), "defence", "a doctrine given in the config is kept")
	var plain := SimWorld.new_match(SimWorld.default_config())
	check(not plain.sys_state.has("doc12"), "a match without doctrine still creates nothing")
