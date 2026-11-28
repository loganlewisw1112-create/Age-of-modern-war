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


func test_other_factions_cannot_place_bunker() -> void:
	var w := make_world()
	for faction in ["human_b", "machine", "shadow_coalition"]:
		w.factions[1].faction_def = faction
		check_eq(w.spawn_building(Understrike.ENTRANCE, 1, Vector2i(1, 1), true), -1,
			"scenario placement rejects " + faction)
		check(Construction.placement_error(w, 1, Understrike.ENTRANCE, Vector2i(1, 1))
			.contains("another faction"), "construction rejects " + faction)
