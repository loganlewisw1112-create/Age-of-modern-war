extends "res://tests/test_base.gd"
## G12 close-out (ai12): the computer player uses soldier depth (sim/ai/depth_ai12.gd through sim/ai/tactical12.gd).
## Side 1 is the computer, side 0 the player. Every check reads what the orders did (events, state), and that the
## computer's own Soldiers-page orders were never refused.

const Tac = preload("res://sim/ai/tactical12.gd")
const D = preload("res://sim/systems/depth12.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const TMP := "user://test_ai12_depth.sav"
const T := 20


func _match(extra := {}) -> SimWorld:
	var c := SimWorld.default_config()
	c.depth = true
	for k in extra:
		c[k] = extra[k]
	return SimWorld.new_match(c)


## Steps n ticks and returns {type: [events]} for the given side (events with that owner or issuer).
func _run(w: SimWorld, n: int, fid := 1) -> Dictionary:
	var out := {}
	for i in n:
		w.step()
		for ev in w.events:
			if int(ev.get("owner", ev.get("issuer", -9))) != fid:
				continue
			var ty := String(ev.type)
			if not out.has(ty):
				out[ty] = []
			out[ty].append(ev)
	return out


## Refusals of the kind the computer's own G12 orders could get (the rejection event does not carry the order type,
## so they are told apart by the reason text).
const MINE := ["No soldier here", "Already hardened", "Not a finished building", "No trained breacher", "A team is",
	"One of them is already", "No soldier here needs", "Already bought", "Needs a barracks", "A mission", "Too many missions",
	"Pick an enemy building", "Sabotage needs", "Pick a point", "That point is off", "No selected unit can reach",
	"No valid units selected", "Unknown"]


func _refused12(evs: Dictionary) -> Array:
	var bad: Array = []
	for ev in evs.get("CommandRejected", []):
		var why := String(ev.get("reason", ""))
		for m in MINE:
			if why.begins_with(String(m)):
				bad.append(why)
				break
	return bad


func _home_squad(w: SimWorld, n: int) -> Array:
	var ai: Dictionary = w.ai_state[1]
	var rally := Vector2(ai.rally)
	var ids: Array = []
	for i in n:
		ids.append(w.spawn_unit("rifleman", 1, rally + Vector2(float(i % 4) * 1.1, float(i / 4) * 1.1)))
	return ids


func test_state_only_when_wanted() -> void:
	var plain := SimWorld.new_match(SimWorld.default_config())
	check(not plain.sys_state.has("tac12"), "no options: no state")
	var w := _match()
	check(w.sys_state.has("tac12"), "soldier depth with a computer side: the layer's state exists")
	var c := SimWorld.default_config()
	c.depth = true
	c.sides[1].ai = false
	check(not SimWorld.new_match(c).sys_state.has("tac12"), "soldier depth with no computer side: no state")
	check(not Tac.drives_wave(w, 1), "without tactical_ai the layer never takes a wave")


func test_courses_kits_upgrades_and_teams() -> void:
	var w := _match()
	w.factions[1].credits = 6000
	var hq: Dictionary = w.buildings_of(1)[0]
	var has_barracks := false
	for b in w.buildings_of(1):
		has_barracks = has_barracks or D.is_facility(b)
	if not has_barracks:
		var rally := Vector2(w.ai_state[1].rally)
		var cell := Vector2i(rally.round()) + Vector2i(3, 3)
		w.spawn_building("barracks", 1, cell, true)
	var squad := _home_squad(w, 10)
	var evs := _run(w, 70 * T)
	check(evs.get("TrainingStarted", []).size() >= 2, "soldiers start courses (%d)" % evs.get("TrainingStarted", []).size())
	check(evs.get("CourseLearned", []).size() >= 1, "and finish them (%d)" % evs.get("CourseLearned", []).size())
	var breach := 0
	for ev in evs.get("TrainingStarted", []):
		if String(ev.course) == "breaching":
			breach += 1
	check(breach >= 1, "breaching is among the first courses (%d)" % breach)
	check(evs.get("KitIssued", []).size() >= 1, "kits are issued (%d)" % evs.get("KitIssued", []).size())
	check(evs.get("UpgradeBought", []).size() >= 1, "a side upgrade is bought (%d)" % evs.get("UpgradeBought", []).size())
	check(evs.get("TeamFormed", []).size() >= 1, "a shooter and spotter team is formed (%d)" % evs.get("TeamFormed", []).size())
	check_eq(_refused12(evs), [], "none of the computer's Soldiers-page orders was refused")
	var st := Tac.stats(w, 1)
	check(int(st.get("courses", 0)) >= 2 and int(st.get("kits", 0)) >= 1 and int(st.get("teams", 0)) >= 1, "counted: %s" % str(st))
	check(int(w.factions[1].credits) < 6000, "and paid for")
	check(squad.size() == 10, "squad spawned")


func test_team_marks_an_enemy() -> void:
	var w := _match()
	w.factions[1].credits = 4000
	var ai: Dictionary = w.ai_state[1]
	var p := Vector2(ai.rally)
	var a := w.spawn_unit("rifleman", 1, p)
	var b := w.spawn_unit("rifleman", 1, p + Vector2(1, 0))
	for i in 4:
		w.spawn_unit("rifleman", 1, p + Vector2(0, 2 + i))
	var evs := _run(w, 8 * T)
	check(evs.get("TeamFormed", []).size() >= 1, "a team is formed from soldiers standing together")
	var foe := w.spawn_unit("rifleman", 0, p + Vector2(8, 0))
	w.entities[foe].max_hp = 1.0e6
	w.entities[foe].hp = 1.0e6
	var evs2 := _run(w, 4 * T)
	check(evs2.get("TargetMarked", []).size() >= 1, "the team's spotter marks the enemy in sight")
	check(a >= 0 and b >= 0, "spawned")


func test_hardens_when_the_base_is_threatened() -> void:
	var w := _match()
	w.factions[1].credits = 3000
	var hq: Dictionary = w.buildings_of(1)[0]
	var raider := w.spawn_unit("rifleman", 0, (hq.pos as Vector2) + Vector2(float(hq.size) * 0.5 + 4.0, 0))
	w.entities[raider].max_hp = 1.0e6
	w.entities[raider].hp = 1.0e6
	var evs := _run(w, 6 * T)
	check(D.threat(w, 1) >= 1, "the base threat state is raised by the enemy at the door (%s)" % D.threat_name(w, 1))
	check(evs.get("BuildingHardened", []).size() >= 1, "and the computer hardens a building (%d)" % evs.get("BuildingHardened", []).size())
	check_eq(_refused12(evs), [], "no refused order")


func test_breaches_an_occupied_building() -> void:
	var w := _match()
	w.factions[1].credits = 3000
	var mid := Vector2(w.map.w, w.map.h) * 0.5
	var tw := w.spawn_building("guard_tower", 0, Vector2i(mid), true)
	var t: Dictionary = w.entities[tw]
	w.entities[tw].max_hp = 1.0e6
	w.entities[tw].hp = 1.0e6
	var s := w.spawn_unit("rifleman", 1, (t.pos as Vector2) + Vector2(float(t.size) * 0.5 + 1.5, 0))
	w.entities[s].max_hp = 1.0e6
	w.entities[s].hp = 1.0e6
	w.sys_state.depth12.kit[s] = "breacher"
	var evs := _run(w, 4 * T)
	check(evs.get("Breach", []).size() >= 1, "a breacher beside a manned enemy tower blows a charge")
	check_eq(_refused12(evs), [], "no refused order")


func test_save_and_determinism() -> void:
	var c := SimWorld.default_config()
	c.depth = true
	c.ops = true
	c.tactical_ai = true
	c.sides[0].ai = true
	c.seed = 5
	var a := SimWorld.new_match(c)
	var b := SimWorld.new_match(c)
	for i in 3000:
		a.step()
		b.step()
	check_eq(a.state_hash(), b.state_hash(), "two runs of the same match give the same hash")
	check_eq(SaveSystem.save(a, TMP), "", "saved")
	var l: SimWorld = SaveSystem.load(TMP)
	if check(l != null, "loaded"):
		for i in 1200:
			a.step()
			l.step()
		check_eq(l.state_hash(), a.state_hash(), "the loaded match runs on the same")
