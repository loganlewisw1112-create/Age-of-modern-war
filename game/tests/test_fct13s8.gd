extends "res://tests/test_base.gd"
## G13 FCT-S8: the surface strike group belongs to Modern Human (human_a) only. Every unit, building, research project and order of it, against
## every other faction, read through the real command path; plus the editor's options, the hardest AI, a capture and an old save.

const Strike13 = preload("res://sim/systems/strike13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const MapIO13 = preload("res://sim/map_io.gd")
const PTest = preload("res://tests/test_practice13_s8.gd")
const FIXTURE := "res://tests/fixtures/g12_save13.sav"


func _others() -> Array:
	Content.load_all()
	var out: Array = Content.faction_ids().filter(func(id): return String(id) != "human_a" and not String(id).begins_with("_"))
	out.sort()
	return out


func _orders() -> Array:
	return SimWorld.COMMANDS.keys().filter(func(t): return ["ugv_", "anvil_", "jugg_"].any(func(p): return String(t).begins_with(p)))


## A payload that has everything any of the orders asks for.
func _give(w: SimWorld, type: String, fid: int, b: int, units: Array) -> String:
	return w.preview_command({"type": type, "issuer": fid, "building_id": b, "unit_ids": units, "target_id": units[0], "exit_id": b, "ship": 1, "on": true, "item": "a_ugv_l_picket", "count": 1, "target": Vector2(50, 50)})


func test_no_other_faction() -> void:
	var others := _others()
	check(others.size() == 3, "factions looked at: %s" % [others])
	check_eq(_orders().size(), 17 + 12 + 11, "orders looked at: %s" % [_orders()])
	var w := make_world({"strike13": true, "practice13_s8": true})
	var foe := w.spawn_unit("mbt", 1, Vector2(60.5, 60.5))
	var post := w.spawn_building("generator", 1, Vector2i(64, 60), true)
	w.factions[1].stage = 10
	for f in others:
		w.factions[1].faction_def = f
		for id in Strike13.table("units"):
			check(not Strike13.may_own(w, 1, id), "%s: no %s" % [f, id])
			check(w.preview_command({"type": "queue_unit", "issuer": 1, "building_id": post, "item": id}) != "", "%s: %s is not built" % [f, id])
		for id in Strike13.table("buildings"):
			check_eq(SimWorld.Construction.placement_error(w, 1, id, Vector2i(70, 70)), Strike13.NOT_OURS, "%s: no %s" % [f, id])
			check_eq(w.spawn_building(id, 1, Vector2i(70, 70), true), -1, "%s: %s is not made" % [f, id])
		for id in Strike13.table("units"):
			check_eq(SimWorld.MapIO.place_one(w, {"kind": "unit", "def": id, "pos": [70, 70]}, 1), -1, "%s: no %s from a map" % [f, id])
			var truck := SimWorld.MapIO.place_one(w, {"kind": "unit", "def": "a_apc", "pos": [80, 70], "cargo": [id]}, 1)
			check(truck < 0 or w.entities[truck].get("cargo", []).is_empty(), "%s: nor %s as cargo" % [f, id])
		check_eq(Strike13.buildable(w, 1), [], "%s: nothing in the build menu" % f)
		for id in Strike13.table("research"):
			check(w.preview_command({"type": "research", "issuer": 1, "project": id, "building_id": post}) != "", "%s: no research %s" % [f, id])
		for t in _orders():
			check_eq(_give(w, t, 1, post, [foe]), Strike13.NOT_OURS, "%s: %s" % [f, t])


## Orders on Modern Human things by another side, and a captured building: nothing of it works for the taker.
func test_capture() -> void:
	var w := SimWorld.new_match(PTest.new()._cfg())
	w.run_ticks(20)
	var p: Dictionary = w.sys_state.strike13.prac
	var own := w.spawn_unit("m_scout_crawler", 1, Vector2(90.5, 90.5))
	var ship: int = w.sys_state.anvil13.yards.values()[0].ships[0]
	for t in _orders():
		check(_give(w, t, 1, int(p.bay), [ship]) in [Strike13.NOT_OURS, "No valid units selected."], "%s on ours" % t)
	for id in [int(w.sys_state.anvil13.yards.keys()[0]), int(p.hangar), int(p.bay), int(SimWorld.Ugv13.Bay13.works_of(w, w.entities[p.bay]).id)]:
		w.entities[id].owner = 1
	w.run_ticks(60)
	for id in [int(p.hangar), int(p.bay)]:
		for t in _orders():
			check_eq(_give(w, t, 1, id, [own]), Strike13.NOT_OURS, "%s by the taker" % t)
	check(w.entities.values().all(func(e): return int(e.get("owner", -1)) != 1 or e.kind != "unit" or not Strike13.table("units").has(e.def)), "no unit of it for the taker")
	check(w.units_of(0).any(func(e): return e.has("ugv13")), "the stored drones are outside and ours")


func test_ai_editor_and_old_save() -> void:
	for f in _others():
		var c: Dictionary = PTest.new()._cfg({"ai_difficulty": Content.rules().ai_difficulties.keys().back() if Content.rules().ai_difficulties is Dictionary else Content.rules().ai_difficulties.back()})
		c.sides[1].faction = f
		c.sides[1].unlimited = true   # the map editor's option
		c.sides[1].ai = true
		if SimWorld.validate_config(c) != "":
			continue
		var w := SimWorld.new_match(c)
		w.run_ticks(400)
		check(w.entities.values().all(func(e): return int(e.get("owner", -1)) != 1 or not (Strike13.table("units").has(e.def) or Strike13.table("buildings").has(e.def))), "%s as the hardest, unlimited AI has none" % f)
	var old: SimWorld = SaveSystem.load(FIXTURE)
	if check(old != null, "the G12 fixture loads"):
		old.cfg.strike13 = true
		old.run_ticks(20)
		check(not Strike13.on(old), "a flag added by hand to a G12 save switches nothing on")


## A map file cannot hand a drone to another side inside a truck.
func test_map_cargo() -> void:
	var w := SimWorld.new_match(PTest.new()._cfg({}))
	for f in 2:
		var id := MapIO13.place_one(w, {"def": "a_apc", "pos": [20.5 + 6.0 * f, 20.5], "cargo": ["rifleman", "a_ugv_l_picket"]}, f)
		if check(id >= 0, "the carrier of side %d stands" % f):
			check_eq(w.entities[id].get("cargo", []).map(func(u): return u.def), ["rifleman", "a_ugv_l_picket"] if f == 0 else ["rifleman"], "side %d" % f)
