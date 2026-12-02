extends "res://tests/test_base.gd"

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")


func test_bunker_build_and_mid_excavation_save() -> void:
	var w := make_world()
	w.credit(0, {"credits": 2000, "salvage": 500, "ore": 500}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var origin := Vector2i(-1, -1)
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() \
				and Understrike.rock_at(w, cell, 2) != "fault":
			origin = cell
			break
	if not check(origin.x >= 0, "valid bunker site near HQ"):
		return
	var engineers := []
	for unit in w.units_of(0):
		if Content.unit(unit.def).get("can_build", false):
			engineers.append(unit.id)
	var build := {"type": "build", "issuer": 0, "def": Understrike.ENTRANCE,
		"origin": origin, "unit_ids": engineers}
	w.factions[0].stage = 7
	check(w.preview_command(build).contains("Stage 8"), "build is locked at Stage 7")
	w.factions[0].stage = 8
	check_eq(w.preview_command(build), "", "Stage 8 engineer can build")
	do_cmd(w, 0, build)
	var bunkers := w.buildings_of(0, Understrike.ENTRANCE)
	if not check_eq(bunkers.size(), 1, "normal build command creates a foundation"):
		return
	var bunker: Dictionary = bunkers[0]
	for i in 800:
		if bunker.built:
			break
		w.step()
	if not check(bunker.built, "engineers complete the entrance"):
		return
	check_eq(bunker.understrike_floors[0].origin, Vector3i(origin.x, -1, origin.y), "first floor origin")
	var expand := {"type": "understrike_expand_floor", "building_id": bunker.id, "issuer": 0}
	do_cmd(w, 0, expand)
	check(w.preview_command(expand).contains("in progress"), "duplicate excavation is blocked")
	var job: Dictionary = w.sys_state[Understrike.JOBS][bunker.id]
	var remaining: int = job.remaining_ticks
	var supply: int = w.factions[0].power_prod
	w.factions[0].power_prod = 0
	Understrike.tick(w)
	check_eq(job.remaining_ticks, remaining, "power outage pauses without consuming work")
	w.factions[0].power_prod = supply
	var path := "user://understrike11-excavation.sav"
	check_eq(SaveSystem.save(w, path), "", "mid-excavation save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "mid-excavation load"):
		return
	w.run_ticks(125)
	loaded.run_ticks(125)
	check_eq(w.state_hash(), loaded.state_hash(), "resumed excavation is deterministic")
	check_eq(bunker.understrike_floors.size(), 2, "exactly one floor was added")
	if bunker.understrike_floors.size() != 2:
		return
	_verify_workshop_and_lift(w, bunker)


func _verify_workshop_and_lift(w: SimWorld, bunker: Dictionary) -> void:
	var floor: Dictionary = bunker.understrike_floors[1]
	var room := {"type": "understrike_build_room", "building_id": bunker.id,
		"floor_id": floor.id, "room": "workshop"}
	do_cmd(w, 0, room)
	w.run_ticks(100)
	if not check_eq(floor.get("room", {}).get("remaining_ticks", -1), 0, "workshop completed"):
		return
	var points := Understrike._lift_positions(w, bunker)
	if not check(points.size() >= 2, "two boarding positions"):
		return
	var first := w.spawn_unit("ifv", 0, points[0])
	var second := w.spawn_unit("ifv", 0, points[1])
	w.entities[first].hp = 200.0
	var lift := {"type": "understrike_lift", "building_id": bunker.id, "floor_id": floor.id}
	do_cmd(w, 0, lift)
	w.run_ticks(51)
	if not check_eq(bunker.get("understrike_lift", {}).get("phase"), "travelling", "both IFVs boarded"):
		return
	var cabin: Dictionary = bunker.understrike_lift
	check(Understrike.borer_workshop(bunker).is_empty(), "a descending lift reserves the workshop bays")
	var remaining := int(cabin.ticks)
	var supply := int(w.factions[0].power_prod)
	w.factions[0].power_prod = 0
	Understrike.tick(w)
	check_eq(int(cabin.ticks), remaining, "an outage stops the lift mid-trip")
	check_eq(cabin.units.size(), 2, "an outage preserves both vehicles in the cabin")
	check(not w.entities.has(first) and not w.entities.has(second), "cargo stays off the surface during an outage")
	w.factions[0].power_prod = supply
	SimWorld.RenderSnap.build(w)
	check_eq(w.render_snap.get("understrike_shafts", []).size(), 1, "active lift has a surface render record")
	var path := "user://understrike11-lift.sav"
	check_eq(SaveSystem.save(w, path), "", "mid-trip save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "load mid-trip"):
		return
	w.run_ticks(105)
	loaded.run_ticks(105)
	check_eq(w.state_hash(), loaded.state_hash(), "mid-trip resume preserves floor and cargo state")
	var cargo: Array = floor.get("vehicles", [])
	if not check_eq(cargo.size(), 2, "both vehicles reached the floor"):
		return
	check(float(cargo[0].hp) > 200.0, "powered workshop repairs parked vehicles")
	var parked_pop := {0: 0}
	Understrike.add_parked_population(w, parked_pop)
	check_eq(parked_pop[0], 6, "parked IFVs still count toward population")
	var priority := {"type": "understrike_service", "building_id": bunker.id,
		"floor_id": floor.id, "vehicle_id": first}
	var before := float(cargo[0].hp)
	do_cmd(w, 0, priority)
	do_cmd(loaded, 0, priority)
	check(is_equal_approx(float(cargo[0].hp) - before, Understrike.repair_per_tick(cargo[0], true)),
		"priority service accelerates the chosen vehicle")
	check(Understrike.repair_per_tick({"def": "tank", "max_hp": 900}, false)
		< Understrike.repair_per_tick(cargo[0], false), "heavier vehicles take longer to repair")
	lift.up = true
	lift.vehicle_id = first
	do_cmd(w, 0, lift)
	do_cmd(loaded, 0, lift)
	w.run_ticks(125)
	loaded.run_ticks(125)
	check(w.entities.has(first) and not w.entities.has(second), "selected return leaves the other vehicle parked")
	lift.erase("vehicle_id")
	do_cmd(w, 0, lift)
	do_cmd(loaded, 0, lift)
	w.run_ticks(125)
	loaded.run_ticks(125)
	check_eq(w.state_hash(), loaded.state_hash(), "return is deterministic after reload")
	if not check(w.entities.has(first) and w.entities.has(second), "both original vehicle IDs returned"):
		return
	check(floor.get("vehicles", []).is_empty(), "return leaves no duplicate vehicles underground")
	check_eq(w.cell_of(w.entities[first].pos) == w.cell_of(w.entities[second].pos), false,
		"returned vehicles have distinct exit cells")


func test_other_factions_cannot_place_bunker() -> void:
	var w := make_world()
	for faction in ["human_b", "machine", "shadow_coalition"]:
		w.factions[1].faction_def = faction
		check_eq(w.spawn_building(Understrike.ENTRANCE, 1, Vector2i(1, 1), true), -1,
			"scenario placement rejects " + faction)
		check(Construction.placement_error(w, 1, Understrike.ENTRANCE, Vector2i(1, 1))
			.contains("another faction"), "construction rejects " + faction)


func test_surveyed_fault_can_be_stabilized() -> void:
	var w := make_world()
	w.credit(0, {"credits": 1000, "ore": 500}, "test")
	var origin := Vector2i(14, 11)
	while Understrike.rock_at(w, origin, 2) != "fault":
		origin.x += 1
	var id := w.spawn_building(Understrike.ENTRANCE, 0, origin, true)
	var bunker: Dictionary = w.entities[id]
	var first: Dictionary = bunker.understrike_floors[0]
	var expand := {"issuer": 0, "type": "understrike_expand_floor", "building_id": id}
	check(w.preview_command(expand).contains("Survey"), "a fault needs a stabilization survey")
	do_cmd(w, 0, {"type": "understrike_survey_sector", "building_id": id, "floor_id": first.id})
	var ore := int(w.factions[0].stock.ore)
	do_cmd(w, 0, expand)
	check_eq(int(w.factions[0].stock.ore), ore - int(Understrike.excavation_cost(2, "fault").ore),
		"reinforcement charges the surveyed cost once")
	var job: Dictionary = w.sys_state.get(Understrike.JOBS, {}).get(id, {})
	if not check(not job.is_empty(), "survey permits construction into the fault"):
		return
	var ticks := int(job.remaining_ticks)
	check(ticks > 120, "fault stabilization takes longer than hard rock")
	w.run_ticks(ticks)
	check_eq(bunker.understrike_floors.size(), 2, "fault no longer seals the entire shaft")
	for depth in range(3, Understrike.MAX_FLOORS + 1):
		bunker.understrike_floors.append(Understrike._new_floor(w, bunker, depth, "soft rock"))
	check(w.preview_command(expand).contains("floor limit"), "the same shaft still respects the fifteen-floor limit")


func test_service_template_and_utility_rooms() -> void:
	var w := make_world()
	w.credit(0, {"credits": 2000, "ore": 500}, "test")
	var site := Vector2i(20, 20)
	while Understrike.rock_at(w, site, 5) == "fault":
		site.x += 1
	var id := w.spawn_building(Understrike.ENTRANCE, 0, site, true)
	var bunker: Dictionary = w.entities[id]
	for depth in range(2, 5):
		bunker.understrike_floors.append(Understrike._new_floor(w, bunker, depth, "soft rock"))
	var template := {"type": "understrike_service_template", "issuer": 0, "building_id": id}
	w.step()
	check_eq(w.preview_command(template), "", "template available with vacant floors")
	do_cmd(w, 0, template)
	w.run_ticks(100)
	check(Understrike.room_online(bunker, "power") and Understrike.room_online(bunker, "workshop"),
		"template fits both modules")
	var surface_supply: int = w.factions[0].power_prod
	w.factions[0].power_prod = 0
	check(Understrike.bunker_has_power(w, bunker), "backup room supports bunker during grid outage")
	var toggle := {"type": "understrike_toggle_utility", "building_id": id,
		"floor_id": bunker.understrike_floors[0].id}
	do_cmd(w, 0, toggle)
	w.factions[0].power_prod = 0
	check(not Understrike.bunker_has_power(w, bunker), "disabled backup leaves bunker offline")
	do_cmd(w, 0, toggle)
	w.factions[0].power_prod = surface_supply
	for pair in [[2, "air"], [3, "storage"]]:
		do_cmd(w, 0, {"type": "understrike_build_room", "building_id": id,
			"floor_id": bunker.understrike_floors[pair[0]].id, "room": pair[1]})
	w.run_ticks(100)
	check(Understrike.room_online(bunker, "air") and Understrike.room_online(bunker, "storage"),
		"utility rooms complete through normal commands")
	check(w.preview_command(template).contains("unfitted"), "template preserves fitted floors")
	var salvage := int(w.factions[0].stock.salvage)
	do_cmd(w, 0, {"type": "understrike_expand_floor", "building_id": id})
	w.run_ticks(206)
	check_eq(bunker.understrike_floors.size(), 5, "ventilation speeds even hard rock excavation")
	check_eq(int(w.factions[0].stock.salvage) - salvage, 60, "storage recovers excavation salvage once")


func test_bunker_barracks_and_security() -> void:
	var w := make_world()
	w.credit(0, {"credits": 2000, "ore": 500}, "test")
	var id := w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)
	var bunker: Dictionary = w.entities[id]
	bunker.understrike_floors.append(Understrike._new_floor(w, bunker, 2, "soft rock"))
	var train := {"type": "queue_unit", "issuer": 0, "building_id": id, "item": "rifle_squad"}
	w.step()
	check(w.preview_command(train).contains("Barracks"), "training requires a finished barracks")
	check_eq(SimWorld.Garrison.cap_of(bunker), 0, "unfitted bunker has no guard positions")
	for i in 2:
		do_cmd(w, 0, {"type": "understrike_build_room", "building_id": id,
			"floor_id": bunker.understrike_floors[i].id, "room": ["barracks", "security"][i]})
	w.run_ticks(105)
	check_eq(w.preview_command(train), "", "finished barracks accepts standard production")
	check_eq(SimWorld.Garrison.cap_of(bunker), 4, "security adds four guard positions")
	var before := w.units_of(0).size()
	do_cmd(w, 0, train)
	w.run_ticks(ceili(float(Content.production("rifle_squad").train_time) / SimWorld.DT) + 2)
	check_eq(w.units_of(0).size(), before, "training does not spawn a squad on the surface")
	check_eq(Understrike.bunked_infantry(bunker).size(), 4, "training quarters four infantry inside")
	do_cmd(w, 0, {"type": "understrike_assign_guards", "building_id": id})
	check_eq(SimWorld.Garrison.occupants(w, id).size(), 4, "one command fills guards from barracks")
	do_cmd(w, 0, {"type": "ungarrison", "building_id": id})
	var guard := w.spawn_unit("rifleman", 0, Vector2(bunker.pos) + Vector2(2.0, 0))
	var order := {"type": "garrison", "issuer": 0, "building_id": id, "unit_ids": [guard]}
	check_eq(w.preview_command(order), "", "normal garrison command accepts guards")
	do_cmd(w, 0, order)
	w.run_ticks(45)
	check(SimWorld.Garrison.occupants(w, id).has(guard), "guard takes a position inside the entrance")
	var ready := w.spawn_unit("rifleman", 0, bunker.pos)
	Understrike.quarter_squad(w, bunker, [ready])
	var loaded := SimWorld.from_dict(w.to_dict().duplicate(true))
	var level: int = bunker.understrike_floors[1].id
	do_cmd(loaded, 0, {"type": "understrike_move_infantry", "building_id": id, "floor_id": level})
	check_eq(Understrike.infantry_on_floor(loaded.entities[id], level).size(), 0, "infantry do not teleport")
	loaded = SimWorld.from_dict(loaded.to_dict().duplicate(true))
	loaded.run_ticks(Understrike.INFANTRY_STAIR_TICKS)
	check_eq(Understrike.infantry_on_floor(loaded.entities[id], level).size(), 1, "infantry transfers to the chosen floor")
	loaded = SimWorld.from_dict(loaded.to_dict().duplicate(true))
	do_cmd(loaded, 0, {"type": "understrike_deploy_infantry", "building_id": id, "floor_id": level})
	check(loaded.entities.has(ready), "deployment restores the original infantry unit after reload")
	check(Understrike.bunked_infantry(loaded.entities[id]).is_empty(), "deployment leaves no duplicate underground")


func test_sector_occupation_recovery_after_reload() -> void:
	var w := make_world()
	var id := w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)
	var bunker: Dictionary = w.entities[id]
	var first: Dictionary = bunker.understrike_floors[0]
	first.raid = {"owner": 1, "strength": 4, "pressure": 14}
	first.room = {"type": "storage", "remaining_ticks": 0}
	bunker.understrike_floors.append(Understrike._new_floor(w, bunker, 2, "soft rock"))
	var stored := int(w.factions[0].stock.salvage)
	var raider_stock := int(w.factions[1].stock.salvage)
	w.run_ticks(20)
	check_eq(first.get("occupied_by"), 1, "the raiders take the undefended sector")
	check(not Understrike.room_online(bunker, "storage"), "the occupied room stops serving the bunker")
	check(not bunker.understrike_floors[1].has("occupied_by"), "occupation does not spread to the next floor")
	check_eq(w.factions[0].stock.salvage, stored - 40, "raid removes stock from captured storage")
	check_eq(w.factions[1].stock.salvage, raider_stock + 40, "raiders receive only the stock that was removed")
	var loaded := SimWorld.from_dict(w.to_dict().duplicate(true))
	var saved: Dictionary = loaded.entities[id]
	var ids := []
	for i in 4:
		ids.append(loaded.spawn_unit("rifleman", 0, saved.pos))
	Understrike.quarter_squad(loaded, saved, ids)
	do_cmd(loaded, 0, {"type": "understrike_move_infantry", "building_id": id, "floor_id": first.id})
	do_cmd(loaded, 0, {"type": "understrike_sector_defense", "building_id": id, "floor_id": first.id})
	loaded = SimWorld.from_dict(loaded.to_dict().duplicate(true))
	saved = loaded.entities[id]
	loaded.run_ticks(20)
	var recovered: Dictionary = saved.understrike_floors[0]
	check(not recovered.has("occupied_by"), "saved automatic defense retakes the sector")
	check(not Understrike.room_online(saved, "storage"), "the damaged module stays offline while crews restore it")
	var recovering := SimWorld.from_dict(loaded.to_dict().duplicate(true))
	loaded.run_ticks(Understrike.SECTOR_REPAIR_TICKS)
	recovering.run_ticks(Understrike.SECTOR_REPAIR_TICKS)
	check_eq(loaded.state_hash(), recovering.state_hash(), "structural repair persists across reload")
	check(Understrike.room_online(saved, "storage"), "structural repair brings the module back online")
	check(bool(saved.understrike_floors[0].get("auto_defense", false)), "defense policy stays active after recapture")
	check(not saved.understrike_floors[1].has("auto_defense"), "defense policy is floor-local")


func test_infantry_waits_for_blocked_stairwell_to_clear() -> void:
	var w := make_world()
	var id := w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)
	var bunker: Dictionary = w.entities[id]
	bunker.understrike_floors.append(Understrike._new_floor(w, bunker, 2, "soft rock"))
	bunker.understrike_floors.append(Understrike._new_floor(w, bunker, 3, "soft rock"))
	var intermediate: Dictionary = bunker.understrike_floors[1]
	var target: int = bunker.understrike_floors[2].id
	var unit_id := w.spawn_unit("rifleman", 0, bunker.pos)
	Understrike.quarter_squad(w, bunker, [unit_id])
	do_cmd(w, 0, {"type": "understrike_move_infantry", "building_id": id, "floor_id": target})
	intermediate.occupied_by = 1
	w.run_ticks(Understrike.INFANTRY_STAIR_TICKS + 1)
	check(Understrike.infantry_on_floor(bunker, target).is_empty(), "march cannot bypass hostile intermediate floor")
	intermediate.erase("occupied_by")
	w.step()
	check_eq(Understrike.infantry_on_floor(bunker, int(intermediate.id)).size(), 1, "march resumes via intermediate floor")
	w.run_ticks(Understrike.INFANTRY_STAIR_TICKS)
	check_eq(Understrike.infantry_on_floor(bunker, target).size(), 1, "march reaches requested floor")


func test_machine_raid_requires_visible_bunker_and_nearby_force() -> void:
	var cfg := SimWorld.default_config()
	cfg.sides[1].faction = "machine"
	cfg.sides[1].ai = true
	var w := SimWorld.new_match(cfg)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var id := w.spawn_building(Understrike.ENTRANCE, 0, hq.cell + Vector2i(4, 0), true)
	var entrance: Dictionary = w.entities[id]
	var floor: Dictionary = entrance.understrike_floors[0]
	w.tick = 599
	w.step()
	check(not floor.has("raid"), "A distant Machine side does not trigger a raid")
	var machine_def: String = w.units_of(1)[0].def
	for i in 3:
		w.spawn_unit(machine_def, 1, Vector2(entrance.pos) + Vector2(2.0, float(i) - 1.0))
	w.run_ticks(40)
	check_eq(floor.get("raid", {}).get("owner"), 1, "normal ticks detect the visible bunker and initiate a raid")
	var alternate := Understrike._new_floor(w, entrance, 2, "soft rock")
	var exit := Vector2i(-1, -1)
	for cell in SimWorld.Construction.ring_cells(entrance.cell, int(entrance.size), 6):
		if w.in_bounds(cell) and Understrike.Movement.is_passable(w, cell, "foot") \
				and not SimWorld.Construction.building_at_cell(w, cell):
			exit = cell
			break
	if not check(w.in_bounds(exit), "the fixture has an alternate surface approach"):
		return
	alternate.surface_exit = exit
	entrance.understrike_floors.append(alternate)
	for i in 3:
		w.spawn_unit(machine_def, 1, Vector2(exit) + Vector2(0.25 * i, 0.5))
	w.run_ticks(20)
	check_eq(alternate.get("raid", {}).get("approach"), exit, "a force at an alternate exit raids only its linked sector")


func test_separate_squads_can_defend_separate_floors() -> void:
	var w := make_world()
	var id := w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)
	var bunker: Dictionary = w.entities[id]
	var second := Understrike._new_floor(w, bunker, 2, "soft rock")
	var third := Understrike._new_floor(w, bunker, 3, "soft rock")
	bunker.understrike_floors.append_array([second, third])
	var ids := []
	for squad in 2:
		for member in 4:
			var unit_id := w.spawn_unit("rifleman", 0, bunker.pos)
			w.entities[unit_id].squad = squad + 1
			ids.append(unit_id)
	Understrike.quarter_squad(w, bunker, ids)
	do_cmd(w, 0, {"type": "understrike_move_infantry", "building_id": id, "floor_id": second.id})
	w.run_ticks(Understrike.INFANTRY_STAIR_TICKS)
	do_cmd(w, 0, {"type": "understrike_move_infantry", "building_id": id, "floor_id": third.id})
	w.run_ticks(2 * Understrike.INFANTRY_STAIR_TICKS)
	check_eq(Understrike.infantry_on_floor(bunker, int(second.id)).size(), 4, "the first squad keeps its post")
	check_eq(Understrike.infantry_on_floor(bunker, int(third.id)).size(), 4, "the second squad reaches the second post")


func test_breach_team_and_officer_train_and_counterattack() -> void:
	var w := make_world()
	w.credit(0, {"credits": 2000, "salvage": 500}, "test")
	var id := w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)
	var bunker: Dictionary = w.entities[id]
	var floor: Dictionary = bunker.understrike_floors[0]
	floor.room = {"type": "barracks", "remaining_ticks": 0}
	for item in ["a_tunnel_breach", "officer", "rifle_squad"]:
		do_cmd(w, 0, {"type": "queue_unit", "item": item, "building_id": id})
	var reason := w.preview_command({"issuer": 0, "type": "queue_unit", "item": "a_tunnel_breach", "building_id": id})
	check(reason.contains("quarters are full"), "the queue reserves the exact number of berths")
	w.run_ticks(605)
	var reserve := Understrike.infantry_on_floor(bunker, int(floor.id))
	check_eq(reserve.size(), 3, "breach specialists and their officer train inside the Barracks")
	floor.raid = {"owner": 1, "strength": 5, "pressure": 0}
	w.run_ticks(20)
	check(not floor.has("raid"), "the officer automatically leads the nearby breach team to repel a stronger raid")


func test_contested_sector_survey_and_defender_damage() -> void:
	var w := make_world()
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var id := w.spawn_building(Understrike.ENTRANCE, 0, hq.cell + Vector2i(4, 0), true)
	var bunker: Dictionary = w.entities[id]
	var floor: Dictionary = bunker.understrike_floors[0]
	var survey := {"type": "understrike_survey_sector", "building_id": id, "floor_id": floor.id, "issuer": 0}
	do_cmd(w, 0, survey)
	check_eq(floor.get("next_stratum"), Understrike.rock_at(w, bunker.cell, 2),
		"surveying the deepest floor discovers the next stratum")
	floor.raid = {"owner": 1, "strength": 4, "pressure": 0}
	var defender := w.spawn_unit("rifleman", 0, bunker.pos)
	Understrike.quarter_squad(w, bunker, [defender])
	do_cmd(w, 0, {"type": "understrike_move_infantry", "building_id": id, "floor_id": floor.id})
	var unit: Dictionary = Understrike.infantry_on_floor(bunker, int(floor.id))[0]
	var initial_hp := float(unit.hp)
	do_cmd(w, 0, survey)
	check(int(floor.get("survey_until", 0)) > w.tick, "survey records a timed contact report")
	do_cmd(w, 0, {"type": "understrike_secure_sector", "building_id": id, "floor_id": floor.id})
	var loaded := SimWorld.from_dict(w.to_dict().duplicate(true))
	w.run_ticks(20)
	loaded.run_ticks(20)
	check_eq(w.state_hash(), loaded.state_hash(), "sector combat and intel resume deterministically")
	check(float(unit.hp) < initial_hp, "underground defenders take damage during the raid")
	check(int(floor.raid.strength) < 4, "an outmatched counterattack wears down the raiders")
	check_eq(floor.survey_strength, 4, "the contact report retains the last surveyed strength")


func test_wraith_builds_inside_workshop() -> void:
	var w := make_world()
	w.credit(0, {"credits": 2000, "ore": 500}, "test")
	var id := w.spawn_building(Understrike.ENTRANCE, 0, Vector2i(14, 11), true)
	var bunker: Dictionary = w.entities[id]
	var floor: Dictionary = bunker.understrike_floors[0]
	var train := {"type": "queue_unit", "issuer": 0, "building_id": id, "item": "a_mb_wraith"}
	w.step()
	check(w.preview_command(train).contains("Workshop"), "borers require an underground workshop")
	do_cmd(w, 0, {"type": "understrike_build_room", "building_id": id, "floor_id": floor.id, "room": "workshop"})
	w.run_ticks(105)
	check_eq(w.preview_command(train), "", "Wraith is available at Stage 8")
	do_cmd(w, 0, train)
	w.run_ticks(405)
	var units: Array = floor.get("vehicles", [])
	if check_eq(units.size(), 1, "Wraith finishes in a workshop bay"):
		check_eq(units[0].def, "a_mb_wraith", "correct borer was produced")
		check(not w.entities.has(units[0].id), "the Wraith is parked underground")
		check_eq(Understrike._borer_support(floor, "survey_ticks"), 200, "Wraith extends contact tracking")


func test_borer_support_is_local_to_the_sector() -> void:
	var floor := {"vehicles": [{"def": "a_mb_delver"}, {"def": "a_mb_atlas"}]}
	check_eq(Understrike._borer_support(floor, "hard_rock_work"), 1, "Delver accelerates hard rock excavation")
	check_eq(Understrike._borer_support(floor, "exit_clearance"), 1, "Atlas clears a wider exit")
	check_eq(Understrike._borer_support(floor, "survey_ticks"), 0, "survey support requires a Wraith")
	floor.occupied_by = 1
	check_eq(Understrike._borer_support(floor, "hard_rock_work"), 0, "occupation disables local support")


func test_breakthrough_resumes_and_deploys_infantry() -> void:
	var w := make_world()
	w.credit(0, {"credits": 1000, "ore": 300}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var site: Vector2i = hq.cell + Vector2i(4, 0)
	var id := w.spawn_building(Understrike.ENTRANCE, 0, site, true)
	var bunker: Dictionary = w.entities[id]
	var level: Dictionary = bunker.understrike_floors[0]
	w.run_ticks(20)
	var order := {"type": "understrike_bore_exit", "issuer": 0, "building_id": id, "floor_id": level.id}
	if not check_eq(w.preview_command(order), "", "surface exit has a legal site"):
		return
	do_cmd(w, 0, order)
	w.run_ticks(75)
	var loaded := SimWorld.from_dict(w.to_dict().duplicate(true))
	w.run_ticks(130)
	loaded.run_ticks(130)
	check_eq(w.state_hash(), loaded.state_hash(), "boring resumes identically after reload")
	if not check(level.has("surface_exit"), "completed job opens an alternate exit"):
		return
	var soldier := w.spawn_unit("rifleman", 0, bunker.pos)
	Understrike.quarter_squad(w, bunker, [soldier])
	var deploy := {"type": "understrike_deploy_infantry", "issuer": 0, "building_id": id, "floor_id": level.id}
	check(w.preview_command(deploy).contains("clearing"), "new exit gives a visible warning before deployment")
	w.run_ticks(Understrike.EXIT_CLEARING_TICKS)
	do_cmd(w, 0, deploy)
	if check(w.entities.has(soldier), "infantry return to surface"):
		check(Vector2(level.surface_exit).distance_to(w.entities[soldier].pos) < 3.0,
			"infantry emerge from the alternate exit")
	var vehicle := w.spawn_unit("ifv", 0, bunker.pos)
	level.vehicles = [w.entities[vehicle]]
	w.entities.erase(vehicle)
	w.cache.erase("sim_index")
	Understrike._track(w, bunker)
	do_cmd(w, 0, {"type": "understrike_emerge_vehicle", "building_id": id, "floor_id": level.id,
		"vehicle_id": vehicle})
	if check(w.entities.has(vehicle), "vehicle emerges with its original ID"):
		check(Vector2(level.surface_exit).distance_to(w.entities[vehicle].pos) < 3.0,
			"vehicle emerges from the alternate exit")
	check(level.vehicles.is_empty(), "the parked vehicle is removed from the floor")
	var atlas := w.spawn_unit("a_mb_atlas", 0, bunker.pos)
	level.vehicles = [w.entities[atlas]]
	w.entities.erase(atlas)
	w.cache.erase("sim_index")
	var emerge := {"type": "understrike_emerge_vehicle", "issuer": 0, "building_id": id,
		"floor_id": level.id, "vehicle_id": atlas}
	check(w.preview_command(emerge).contains("Atlas-width"), "Atlas cannot emerge through a narrow opening")
	level.exit_clearance = 2
	check_eq(w.preview_command(emerge), "", "Atlas fits a widened clear opening")


## G11.1: the PLAY_G11_1.bat practice bunker is three floors with live units, and its parked IFV can ride the lift up.
func test_practice_bunker_is_playable() -> void:
	var w := make_world()
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var origin := Vector2i(-1, -1)
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			origin = cell
			break
	if not check(origin.x >= 0, "valid bunker site near HQ"):
		return
	var bid := w.spawn_building(Understrike.ENTRANCE, 0, origin, true)
	var bunker: Dictionary = w.entities[bid]
	Understrike.setup_practice(w, bunker)
	var floors: Array = bunker.understrike_floors
	check_eq(floors.size(), 3, "three floors")
	check_eq(String(floors[0].room.type), "workshop", "B1 workshop")
	check_eq(String(floors[1].room.type), "barracks", "B2 barracks")
	check(not floors[2].has("room"), "B3 unfitted")
	check_eq(floors[0].vehicles.size(), 1, "an IFV parked on B1")
	check(not w.entities.has(int(floors[0].vehicles[0].id)), "parked IFV left the surface")
	check_eq(Understrike.infantry_on_floor(bunker, int(floors[1].id)).size(), 4, "rifle squad stationed on B2")
	var room := {"type": "understrike_build_room", "issuer": 0, "building_id": bid, "floor_id": int(floors[2].id), "room": "power"}
	w.credit(0, {"credits": 2000, "ore": 500}, "test")
	check_eq(w.preview_command(room), "", "a module can be fitted on B3")
	var lift := {"type": "understrike_lift", "issuer": 0, "building_id": bid, "floor_id": int(floors[0].id),
		"up": true, "vehicle_id": int(floors[0].vehicles[0].id)}
	check_eq(w.preview_command(lift), "", "the parked IFV can be sent up from the bunker screen")


# ---------------------------------------------------------------- G11.1 floor map
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")


func _practice(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 8
	w.credit(0, {"credits": 4000, "ore": 1000}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			var bid := w.spawn_building(Understrike.ENTRANCE, 0, cell, true)
			Understrike.setup_practice(w, w.entities[bid])
			w.step()
			return w.entities[bid]
	return {}


func test_bunker_units_move_on_the_floor_map() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var ifv: Dictionary = floors[0].vehicles[0]
	check(ifv.has("ufp"), "parked vehicles get a floor position")
	var order := {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [ifv.id],
		"order": "move", "floor_id": floors[0].id, "target_x": 15.5, "target_y": 4.5}
	check_eq(w.preview_command(order), "", "move order on the floor map is valid")
	do_cmd(w, 0, order)
	w.run_ticks(200)
	check((ifv.ufp as Vector2).distance_to(Vector2(14.3, 4.5)) < 0.6, "the IFV drives to the precise destination (%s)" % [ifv.ufp])
	check(not ifv.has("uorder"), "arrived units drop the order")
	var path := Floor11.find_path(floors[0], Vector2(5.5, 5.5), Vector2(9.5, 10.5))
	check(not path.is_empty(), "the room is reachable through its door")
	for p in path:
		var c := Vector2i(floori(p.x), floori(p.y))
		check(Floor11.walkable(floors[0], c), "path avoids blocked cells")


func test_squad_crosses_floors_and_uses_the_rear_stairway() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var squad := Understrike.infantry_on_floor(bunker, int(floors[1].id))
	var ids: Array = []
	for u in squad:
		ids.append(int(u.id))
	var stair := {"type": "understrike_build_stairway", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id}
	check_eq(w.preview_command(stair), "", "B1 can build a rear stairway to B2")
	do_cmd(w, 0, stair)
	check(w.preview_command(stair).contains("already"), "one rear stairway per floor")
	w.run_ticks(Floor11.STAIR_TICKS + 5)
	check(Floor11.rear_link(bunker, 0, 1), "the rear stairway links B1 and B2")
	floors[0].raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": bunker.cell}
	var move := {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": ids,
		"order": "move", "floor_id": floors[0].id, "target_x": 15.0, "target_y": 5.0}
	do_cmd(w, 0, move)
	var used_rear := false
	for i in 900:
		w.step()
		for u in squad:
			if String(u.get("uorder", {}).get("stair", "")) == "rear":
				used_rear = true
		if squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[0].id) and not u.has("uorder")):
			break
	check(used_rear, "with the main landing contested the squad routes through the rear stairway")
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[0].id)), "the squad reached B1")
	check(squad.any(func(u): return (u.ufp as Vector2).distance_to(Vector2(15.0, 5.0)) < 2.5), "the squad stands at the precise destination")
	check(floors[0].has("raiders") and not (floors[0].raiders as Array).is_empty(), "raiders are visible on the floor map")


func test_vehicle_rides_the_lift_between_floors_and_save_resumes() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var ifv: Dictionary = floors[0].vehicles[0]
	var move := {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [ifv.id],
		"order": "move", "floor_id": floors[2].id, "target_x": 9.0, "target_y": 3.0}
	check_eq(w.preview_command(move), "", "vehicles can be ordered to another floor")
	do_cmd(w, 0, move)
	w.run_ticks(60)
	var path := "user://understrike11-floor-map.sav"
	check_eq(SaveSystem.save(w, path), "", "save during a floor-to-floor move")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	w.run_ticks(400)
	loaded.run_ticks(400)
	check_eq(w.state_hash(), loaded.state_hash(), "floor-map movement resumes deterministically after load")
	check((floors[2].get("vehicles", []) as Array).has(ifv), "the IFV moved to B3 by lift")
	check(not (floors[0].get("vehicles", []) as Array).has(ifv), "and left B1")
	check((ifv.ufp as Vector2).distance_to(Vector2(7.8, 3.0)) < 1.0, "it parked at the ordered spot on B3 (%s)" % [ifv.ufp])
	var full := {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": [ifv.id],
		"order": "move", "floor_id": floors[1].id, "target_x": 9.0, "target_y": 3.0}
	floors[1].vehicles = [{"id": 99001, "def": "ifv"}, {"id": 99002, "def": "ifv"}]
	check(w.preview_command(full).contains("free vehicle bay"), "a full floor refuses more vehicles")
	floors[1].vehicles = []


func _squad_ids(bunker: Dictionary) -> Array:
	var ids: Array = []
	for u in Understrike.bunked_infantry(bunker):
		ids.append(int(u.id))
	return ids


func test_contested_floor_blocks_stairs_and_squad_takes_lift_or_rear_stairs() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var squad := Understrike.bunked_infantry(bunker)
	for u in squad:
		u.understrike_floor_id = int(floors[2].id)   # start on B3
	w.step()
	floors[1].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	check_eq(Floor11.stair_route(w, bunker, 2, 0), "lift", "a contested floor in between sends infantry to the lift")
	var supply: int = w.factions[0].power_prod
	w.factions[0].power_prod = 0
	check_eq(Floor11.stair_route(w, bunker, 2, 0), "", "without power there is no way past the contested floor")
	w.factions[0].power_prod = supply
	floors[0].occupied_by = 1   # the destination sector is lost: the lift cannot unload there either
	floors[0].occupation_strength = 2
	var move := {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker),
		"order": "move", "floor_id": floors[0].id, "target_x": 9.0, "target_y": 5.0}
	do_cmd(w, 0, move)
	w.run_ticks(60)
	check(squad.all(func(u): return String(u.uorder.phase) == "blocked"), "the squad holds on B3 while the route is blocked")
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[2].id)), "and stays on B3")
	floors[0].erase("occupied_by")
	floors[0].erase("occupation_strength")
	w.run_ticks(600)
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[0].id)), "once B1 is retaken the squad rides the lift there")
	check(squad.all(func(u): return not u.has("uorder")), "and finishes its move there")
	# rear stairways on B1 and B2 make a walking route past the contested floor
	floors[0].rear_stair = {"remaining_ticks": 0}
	floors[1].rear_stair = {"remaining_ticks": 0}
	check_eq(Floor11.stair_route(w, bunker, 0, 2), "rear", "rear stairways bypass the contested floor on foot")
	move.floor_id = floors[2].id
	do_cmd(w, 0, move)
	w.run_ticks(900)
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[2].id)), "the squad walks B1 to B3 by the rear stairways")
	check(not bunker.has("understrike_transfer_queue") and not bunker.has("understrike_transfer"), "without using the lift")


func test_lift_carries_vehicles_with_infantry_and_prioritize_reorders() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var ifv: Dictionary = floors[0].vehicles[0]
	var squad := Understrike.bunked_infantry(bunker)
	Floor11._queue_transfer(bunker, ifv, int(floors[0].id), int(floors[2].id))
	ifv.uorder = {"type": "move", "floor_id": int(floors[2].id), "target": Vector2(9, 3), "path": [], "phase": "lift"}
	for u in squad:
		Floor11._queue_transfer(bunker, u, int(floors[1].id), int(floors[2].id))
		u.uorder = {"type": "move", "floor_id": int(floors[2].id), "target": Vector2(4, 7), "path": [], "phase": "lift"}
	var prio := {"type": "understrike_prioritize_lift", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker)}
	check_eq(w.preview_command(prio), "", "waiting units can be prioritized")
	do_cmd(w, 0, prio)
	check_eq((bunker.get("understrike_transfer", {}).get("unit_ids", []) as Array).size(), 4, "the prioritized squad boards the next trip together")
	check_eq(int(bunker.understrike_transfer_queue[0].id), int(ifv.id), "and the IFV waits for the trip after")
	check(w.preview_command({"type": "understrike_lift", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id,
		"up": true, "vehicle_id": ifv.id}).contains("between floors"), "the surface lift waits for floor transfers")
	w.run_ticks(400)
	check(squad.all(func(u): return Understrike.infantry_floor(bunker, u) == int(floors[2].id)), "the squad arrived on B3")
	check((floors[2].get("vehicles", []) as Array).has(ifv), "the IFV followed on the next trip")
	check(w.preview_command(prio).contains("waiting for the lift"), "nothing left to prioritize")
	# one trip carries vehicles and infantry together
	Floor11._queue_transfer(bunker, ifv, int(floors[2].id), int(floors[0].id))
	for u in squad:
		Floor11._queue_transfer(bunker, u, int(floors[2].id), int(floors[0].id))
	w.step()
	check_eq((bunker.understrike_transfer.unit_ids as Array).size(), 5, "one trip takes the IFV and the squad together")


func test_lockdown_seals_the_module_room() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	var squad := Understrike.infantry_on_floor(bunker, int(floors[1].id))
	check_eq(Floor11.sealed_units(bunker, floors[1]).size(), 4, "the squad stands inside the barracks")
	var lock := {"type": "understrike_lockdown", "issuer": 0, "building_id": bunker.id, "floor_id": floors[1].id}
	check_eq(w.preview_command(lock), "", "lockdown is available with power")
	do_cmd(w, 0, lock)
	check(Floor11.locked(floors[1]), "the blast doors are sealed")
	check(Floor11.find_path(floors[1], Vector2(5.5, 5.5), Vector2(10.5, 10.5)).is_empty(), "no path through sealed doors")
	var move := {"type": "understrike_order", "issuer": 0, "building_id": bunker.id, "bunker_unit_ids": _squad_ids(bunker),
		"order": "move", "floor_id": floors[1].id, "target_x": 4.0, "target_y": 6.0}
	do_cmd(w, 0, move)
	w.run_ticks(40)
	check(squad.all(func(u): return Floor11.in_room(u.ufp)), "sealed-in units stay in the room")
	do_cmd(w, 0, lock)
	check(not Floor11.locked(floors[1]), "the override reopens the doors")
	check(not Floor11.find_path(floors[1], Vector2(5.5, 5.5), Vector2(10.5, 10.5)).is_empty(), "and the route is open again")
	# automatic lockdown needs a Security module
	floors[2].room = {"id": 99100, "type": "security", "remaining_ticks": 0}
	floors[0].raid = {"owner": 1, "strength": 2, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick + 100000}
	w.step()
	check(Floor11.locked(floors[0]) and floors[0].has("lock_auto"), "Security seals a raided floor automatically")
	do_cmd(w, 0, {"type": "understrike_lockdown", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id})
	w.run_ticks(5)
	check(not Floor11.locked(floors[0]), "a manual override holds for the rest of the raid")
	do_cmd(w, 0, {"type": "understrike_lockdown", "issuer": 0, "building_id": bunker.id, "floor_id": floors[0].id})
	floors[0].erase("raid")
	w.run_ticks(3)
	check(Floor11.locked(floors[0]), "a manual lockdown stays after the raid ends")
