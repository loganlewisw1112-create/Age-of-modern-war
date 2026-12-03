extends "res://tests/test_base.gd"
## G12 "Tunnel Fleet": the twelve MB borers. One test per borer shows its one function changing an outcome
## (S1-05), one shows that no two borers grant the same benefit and that no code knows a borer by name, and one
## covers saves (S1-07): a bunker with the three G11.1 borers and a mid-bore save both resume identically.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Transport = preload("res://sim/systems/transport.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const NativeCore = preload("res://sim/native_core.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")

const BORERS := ["a_mb_wraith", "a_mb_needle", "a_mb_viper", "a_mb_delver", "a_mb_badger", "a_mb_striker",
	"a_mb_watchdog", "a_mb_ironclad", "a_mb_titan", "a_mb_leviathan", "a_mb_phantom", "a_mb_atlas"]


func _practice(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 10
	w.credit(0, {"credits": 20000, "ore": 8000, "salvage": 2000}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			var bid := w.spawn_building(Understrike.ENTRANCE, 0, cell, true)
			Understrike.setup_practice(w, w.entities[bid])
			w.step()
			return w.entities[bid]
	return {}


## Parks a new unit of `def` on `floor`, as if it had been built in the workshop there.
func _park(w: SimWorld, bunker: Dictionary, floor: Dictionary, def: String) -> Dictionary:
	var id := w.spawn_unit(def, 0, bunker.pos)
	var unit: Dictionary = w.entities[id]
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	w.entities.erase(id)
	w.cache.erase("sim_index")
	Transport._invalidate(w)
	Understrike._track(w, bunker)
	return unit


func _plan(bunker: Dictionary, floor: Dictionary, args: Dictionary) -> Dictionary:
	return {"type": "understrike_plan", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id}.merged(args)


func _bore(bunker: Dictionary, floor: Dictionary, args: Dictionary = {}) -> Dictionary:
	return {"type": "understrike_bore_exit", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id}.merged(args)


## A column of rock tiles from the hall wall up to and including the first fault on any floor: {floor, cells}.
func _first_fault(w: SimWorld, bunker: Dictionary) -> Dictionary:
	for floor in bunker.understrike_floors:
		for x in range(0, Works.NORTH_MAX_X + 1):
			var column: Array = []
			for y in range(-1, -Works.REACH - 1, -1):
				var c := Vector2i(x, y)
				if not Works.diggable(c):
					break
				column.append(c)
				if Works.cell_rock(w, bunker, floor, c) == "fault":
					return {"floor": floor, "cells": column}
	return {}


## Bores an exit on `floor` with `def` parked there (or with no borer when def is ""). Returns ticks until it opened.
func _bore_ticks(def: String) -> Dictionary:
	var w := make_world()
	var bunker := _practice(w)
	var floor: Dictionary = bunker.understrike_floors[2]
	if def != "":
		_park(w, bunker, floor, def)
	if not check_eq(w.preview_command(_bore(bunker, floor)), "", "a surface exit can be bored (%s)" % def):
		return {"ticks": -1}
	do_cmd(w, 0, _bore(bunker, floor))
	var n := 0
	while not floor.has("surface_exit") and n < 400:
		w.step()
		n += 1
	return {"ticks": n, "w": w, "bunker": bunker, "floor": floor}


# ---------------------------------------------------------------- the twelve
func test_wraith_shows_faults_before_a_plan_is_approved() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var site := _first_fault(w, bunker)
	if not check(not site.is_empty(), "the fixture has a fault within reach of a back wall"):
		return
	var floor: Dictionary = site.floor
	var dig := _plan(bunker, floor, {"kind": "corridor", "cells": site.cells, "from_hall": true})
	var blind: Dictionary = Works.plan(w, bunker, floor, dig)
	check((blind.faults as Array).is_empty(), "without a scout the plan does not know about the fault")
	_park(w, bunker, floor, "a_mb_wraith")
	var seen: Dictionary = Works.plan(w, bunker, floor, dig)
	check_eq(seen.faults, [site.cells.back()], "with a Wraith on the floor the plan shows the fault")
	check_eq(int(seen.cost.credits) - int(blind.cost.credits), int(Works.SHORING_COST.credits), "and prices its shoring up front")
	do_cmd(w, 0, dig)
	w.run_ticks(60 * site.cells.size())
	check_eq(String(floor.works[0].state), "done", "the shored plan runs through the fault without stopping")
	check_eq(Understrike._borer_support(floor, "survey_ticks"), 200, "the Wraith keeps its longer contact tracking")


func test_needle_gives_early_warning_on_its_floor_and_the_one_below() -> void:
	var cfg := SimWorld.default_config()
	cfg.sides[1].faction = "machine"
	cfg.sides[1].ai = true
	var opens := {}
	for with_needle in [false, true]:
		var w := SimWorld.new_match(cfg)
		var hq: Dictionary = w.buildings_of(0, "hq")[0]
		var id := w.spawn_building(Understrike.ENTRANCE, 0, hq.cell + Vector2i(4, 0), true)
		var bunker: Dictionary = w.entities[id]
		var floor: Dictionary = bunker.understrike_floors[0]
		if with_needle:
			_park(w, bunker, floor, "a_mb_needle")
		w.tick = 599
		w.step()
		var machine_def: String = w.units_of(1)[0].def
		for i in 3:
			w.spawn_unit(machine_def, 1, Vector2(bunker.pos) + Vector2(2.0, float(i) - 1.0))
		var n := 0
		while not floor.has("raid") and n < 60:
			w.step()
			n += 1
		if not check(floor.has("raid"), "the raid is detected (needle %s)" % with_needle):
			return
		opens[with_needle] = int(floor.raid.opens_at) - w.tick
	check_eq(int(opens[true]) - int(opens[false]), 60, "a Needle gives the defenders 60 more ticks before the raid opens")
	var w2 := make_world()
	var b2 := _practice(w2)
	var floors: Array = b2.understrike_floors
	_park(w2, b2, floors[0], "a_mb_needle")
	check_eq(Understrike._raid_warning(b2, floors[1]), 60, "the floor below is covered")
	check_eq(Understrike._raid_warning(b2, floors[2]), 0, "two floors down is not")


func test_viper_bores_a_fast_infantry_only_exit() -> void:
	var plain := _bore_ticks("")
	var viper := _bore_ticks("a_mb_viper")
	if int(plain.ticks) < 0 or int(viper.ticks) < 0:
		return
	check(int(viper.ticks) * 2 < int(plain.ticks) + 20, "a Viper bores in about half the plain time (%d against %d)" % [viper.ticks, plain.ticks])
	var w: SimWorld = viper.w
	var floor: Dictionary = viper.floor
	check_eq(int(floor.exit_clearance), 0, "its exit is infantry-only")
	var ifv := _park(w, viper.bunker, floor, "ifv")
	w.run_ticks(Understrike.EXIT_CLEARING_TICKS)
	check(w.preview_command({"type": "understrike_emerge_vehicle", "issuer": 0, "building_id": viper.bunker.id, "floor_id": floor.id,
		"vehicle_id": ifv.id}).contains("infantry-only"), "vehicles cannot use it")


func test_delver_digs_plans_faster() -> void:
	var done := {}
	for with_delver in [false, true]:
		var w := make_world()
		var bunker := _practice(w)
		var floor: Dictionary = bunker.understrike_floors[2]
		if with_delver:
			_park(w, bunker, floor, "a_mb_delver")
		do_cmd(w, 0, _plan(bunker, floor, {"kind": "corridor", "from_hall": true,
			"cells": [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3), Vector2i(6, -4)]}))
		floor.works[0].shored = (floor.works[0].cells as Array).duplicate()
		var n := 0
		while String(floor.works[0].state) != "done" and n < 400:
			w.step()
			n += 1
		done[with_delver] = n
	check(int(done[true]) * 3 <= int(done[false]) * 2, "a Delver on the floor digs a corridor faster (%d against %d ticks)" % [done[true], done[false]])
	check_eq(Understrike._borer_support({"vehicles": [{"def": "a_mb_delver"}]}, "hard_rock_work"), 1, "and keeps its hard-rock bonus")


func test_badger_carries_infantry_out_under_armour() -> void:
	var res := _bore_ticks("a_mb_delver")
	if int(res.ticks) < 0:
		return
	var w: SimWorld = res.w
	var bunker: Dictionary = res.bunker
	var floor: Dictionary = res.floor
	var badger := _park(w, bunker, floor, "a_mb_badger")
	var squad: Array = []
	for i in 6:
		squad.append(w.spawn_unit("rifleman", 0, bunker.pos))
	Understrike.quarter_squad(w, bunker, squad)
	for unit in Understrike.bunked_infantry(bunker):
		if squad.has(int(unit.id)):
			unit.understrike_floor_id = int(floor.id)
	w.run_ticks(Understrike.EXIT_CLEARING_TICKS)
	var emerge := {"type": "understrike_emerge_vehicle", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id, "vehicle_id": badger.id}
	if not check_eq(w.preview_command(emerge), "", "the Badger can leave by the vehicle exit"):
		return
	do_cmd(w, 0, emerge)
	check(w.entities.has(int(badger.id)), "the Badger is on the surface")
	check_eq((badger.get("cargo", []) as Array).size(), 6, "with the floor's six riflemen aboard")
	check(squad.all(func(id): return not w.entities.has(id)), "they are inside it, not on the ground")
	check(String(Content.unit("a_mb_badger").get("weapon", "")) != "", "and it is armed")


func test_striker_is_fastest_and_must_cool_down() -> void:
	var res := _bore_ticks("a_mb_striker")
	if int(res.ticks) < 0:
		return
	for other in BORERS:
		var d := Content.unit(other)
		if other != "a_mb_striker" and d.has("understrike_bore_ticks"):
			check(int(d.understrike_bore_ticks) > int(Content.unit("a_mb_striker").understrike_bore_ticks), "%s bores slower than a Striker" % other)
	check(int(res.ticks) <= 62, "a Striker breaks through in about 60 ticks (%d)" % res.ticks)
	var w: SimWorld = res.w
	var floor: Dictionary = res.floor
	var striker: Dictionary = floor.vehicles[0]
	check(Understrike._exit_borer(w, floor).is_empty(), "it cannot bore again while it cools")
	w.tick = int(striker.bore_ready_at)
	check_eq(int(Understrike._exit_borer(w, floor).id), int(striker.id), "and can once it has cooled")


func test_watchdog_weakens_and_fights_a_raid() -> void:
	var held := {}
	for with_dog in [false, true]:
		var w := make_world()
		var bunker := _practice(w)
		var floor: Dictionary = bunker.understrike_floors[2]
		if with_dog:
			_park(w, bunker, floor, "a_mb_watchdog")
		floor.raid = {"owner": 1, "strength": 3, "pressure": 0, "approach": bunker.cell, "opens_at": w.tick}
		for i in 12:
			Understrike._resolve_sector(w, bunker, floor)
		held[with_dog] = not floor.has("occupied_by")
	check(not held[false], "an undefended floor falls to the raid")
	check(held[true], "the same raid does not take a floor with a Watchdog parked on it")
	check(not Content.unit("a_mb_watchdog").has("understrike_bore_ticks"), "a Watchdog cannot bore an exit")


func test_ironclad_carries_a_vehicle_and_infantry_through_a_wide_exit() -> void:
	var res := _bore_ticks("a_mb_ironclad")
	if int(res.ticks) < 0:
		return
	var w: SimWorld = res.w
	var bunker: Dictionary = res.bunker
	var floor: Dictionary = res.floor
	check_eq(int(floor.exit_clearance), 2, "an Ironclad bores a wide exit")
	var ironclad: Dictionary = floor.vehicles[0]
	var ifv := _park(w, bunker, floor, "ifv")
	var squad: Array = []
	for i in 4:
		squad.append(w.spawn_unit("rifleman", 0, bunker.pos))
	Understrike.quarter_squad(w, bunker, squad)
	for unit in Understrike.bunked_infantry(bunker):
		if squad.has(int(unit.id)):
			unit.understrike_floor_id = int(floor.id)
	w.run_ticks(Understrike.EXIT_CLEARING_TICKS)
	w.factions[0].power_prod = 0   # the lift is out
	var emerge := {"type": "understrike_emerge_vehicle", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id, "vehicle_id": ironclad.id}
	if not check_eq(w.preview_command(emerge), "", "the Ironclad leaves by its wide exit with the lift out"):
		return
	do_cmd(w, 0, emerge)
	var cargo: Array = ironclad.get("cargo", [])
	check(cargo.any(func(u): return int(u.id) == int(ifv.id)), "it carries the parked IFV")
	check_eq(cargo.filter(func(u): return squad.has(int(u.id))).size(), 4, "and the four riflemen, in one trip")
	check((floor.get("vehicles", []) as Array).is_empty(), "nothing is left on the floor")
	floor.exit_clearance = 1
	floor.vehicles = [ironclad]
	check(w.preview_command(emerge).contains("Atlas-width"), "it does not fit a normal exit")


func test_titan_deepens_faster_and_shores_cheaper() -> void:
	var done := {}
	for with_titan in [false, true]:
		var w := make_world()
		var bunker := _practice(w)
		var floors: Array = bunker.understrike_floors
		if with_titan:
			_park(w, bunker, floors[2], "a_mb_titan")
		floors[2].next_stratum = Understrike.rock_at(w, bunker.cell, 4)
		do_cmd(w, 0, {"type": "understrike_expand_floor", "issuer": 0, "building_id": bunker.id})
		var n := 0
		var seen := []   # what the floor map is told about the job, tick by tick
		while floors.size() < 4 and n < 2000:
			w.step()
			n += 1
			var job: Dictionary = Understrike.deepening(w, bunker)
			if not job.is_empty():
				seen.append(job)
		check(seen.size() > 2 and float(seen[-1].done) > float(seen[0].done) and float(seen[-1].done) <= 1.0, "the floor map can show the new floor's progress")
		check(seen.all(func(j): return int(j.depth) == 4 and int(j.floor_id) == int(floors[2].id)), "the job is shown on the deepest floor, as B4")
		check(seen.all(func(j): return (int(j.borer) >= 0) == with_titan), "the Titan is named as the machine at the cut only when one is parked there")
		check(Understrike.deepening(w, bunker).is_empty(), "nothing is shown once the floor is finished")
		done[with_titan] = n
		if with_titan:
			check(int(Works.shoring_cost(floors[2]).credits) < int(Works.SHORING_COST.credits), "shoring a fault on a Titan's floor costs less")
	check(int(done[true]) * 3 <= int(done[false]) * 2, "a Titan on the deepest floor excavates the next one faster (%d against %d ticks)" % [done[true], done[false]])


func test_leviathan_digs_vehicle_galleries_and_fills_the_floor() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floor: Dictionary = bunker.understrike_floors[2]
	var cells := [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3)]
	var gallery := _plan(bunker, floor, {"kind": "gallery", "cells": cells, "from_hall": true})
	check(w.preview_command(gallery).contains("Leviathan"), "only a Leviathan-class borer digs a vehicle gallery")
	var lev := _park(w, bunker, floor, "a_mb_leviathan")
	check_eq(w.preview_command(gallery), "", "with one on the floor the gallery is a valid plan")
	do_cmd(w, 0, gallery)
	floor.works[0].shored = cells.duplicate()
	w.run_ticks(200)
	check_eq(String(floor.works[0].state), "done", "the gallery is dug")
	var g: Dictionary = Floor11._grid(floor)
	check(Floor11._enter(g, cells[2], true), "vehicles can drive into a gallery")
	do_cmd(w, 0, _plan(bunker, floor, {"kind": "corridor", "cells": [Vector2i(9, -1), Vector2i(9, -2)], "from_hall": true}))
	floor.works[1].shored = (floor.works[1].cells as Array).duplicate()
	w.run_ticks(120)
	check(not Floor11._enter(Floor11._grid(floor), Vector2i(9, -2), true), "an ordinary corridor stays infantry-only")
	check_eq(Understrike.bays_used(floor), 2, "a Leviathan takes both vehicle spaces")
	check(w.preview_command({"type": "understrike_lift", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id, "up": true,
		"vehicle_id": lev.id}).contains("too big"), "and does not fit the lift")


func test_phantom_opens_its_exit_where_the_player_picks() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floor: Dictionary = bunker.understrike_floors[2]
	var auto := Understrike._breakthrough_site(w, bunker)
	var pick := Vector2i(-1, -1)
	for cell in Construction.ring_cells(bunker.cell, int(bunker.size), 3):
		if cell != auto and Terrain.buildable(w.terrain_at(cell)) and not Construction.building_at_cell(w, cell) \
				and w.is_visible(0, Vector2(cell) + Vector2(0.5, 0.5)):
			pick = cell
			break
	if not check(pick.x >= 0, "the fixture has a second legal exit site"):
		return
	check(w.preview_command(_bore(bunker, floor, {"cell": pick})).contains("Phantom"), "without a Phantom the site is automatic")
	_park(w, bunker, floor, "a_mb_phantom")
	check_eq(w.preview_command(_bore(bunker, floor, {"cell": pick})), "", "with a Phantom the player picks the site")
	do_cmd(w, 0, _bore(bunker, floor, {"cell": pick}))
	w.run_ticks(int(Content.unit("a_mb_phantom").understrike_bore_ticks) + 2)
	check_eq(floor.get("surface_exit"), pick, "the exit opens where it was picked")


func test_atlas_lines_what_it_bores() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var site := _first_fault(w, bunker)
	if not check(not site.is_empty(), "the fixture has a fault within reach of a back wall"):
		return
	var floor: Dictionary = site.floor
	var dig := _plan(bunker, floor, {"kind": "corridor", "cells": site.cells, "from_hall": true})
	var plain: Dictionary = Works.plan(w, bunker, floor, dig)
	_park(w, bunker, floor, "a_mb_atlas")
	var lined: Dictionary = Works.plan(w, bunker, floor, dig)
	check_eq(int(lined.cost.ore) - int(plain.cost.ore), site.cells.size(), "an Atlas charges extra ore per tile")
	do_cmd(w, 0, dig)
	w.run_ticks(60 * site.cells.size())
	check_eq(String(floor.works[0].state), "done", "its plan runs through an unknown fault without stopping")
	var res := _bore_ticks("a_mb_atlas")
	if int(res.ticks) >= 0:
		check_eq(int(res.floor.exit_clearance), 2, "and the exit it bores is wide")


# ---------------------------------------------------------------- the family
## Lift weight classes: a light borer shares the lift, a medium one rides alone, a heavy one rides alone at half speed.
func test_lift_weight_classes() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floor: Dictionary = bunker.understrike_floors[0]
	var want := {"a_mb_wraith": "light", "a_mb_needle": "light", "a_mb_viper": "light", "a_mb_phantom": "light",
		"a_mb_delver": "medium", "a_mb_badger": "medium", "a_mb_striker": "medium", "a_mb_watchdog": "medium",
		"a_mb_ironclad": "heavy", "a_mb_titan": "heavy", "a_mb_atlas": "heavy"}
	for id in want:
		check_eq(Understrike.lift_class(id), String(want[id]), "%s lift class" % id)
	check(bool(Content.unit("a_mb_leviathan").get("understrike_no_lift", false)), "the Leviathan is oversize: it never rides the lift")
	var up := {"type": "understrike_lift", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id, "up": true}
	var times := {}
	for pair in [["a_mb_wraith", "a_mb_needle"], ["a_mb_delver", "a_mb_needle"], ["a_mb_titan", "a_mb_needle"]]:
		var first := _park(w, bunker, floor, String(pair[0]))
		var second := _park(w, bunker, floor, String(pair[1]))
		var together := w.preview_command(up)
		if Understrike.lift_class(String(pair[0])) == "light":
			check_eq(together, "", "two light borers ride the lift together")
		else:
			check(together.contains("fills the lift"), "%s cannot share the lift: %s" % [pair[0], together])
		floor.vehicles.erase(second)
		check_eq(w.preview_command(up.merged({"vehicle_id": first.id})), "", "%s rides alone" % pair[0])
		do_cmd(w, 0, up.merged({"vehicle_id": first.id}))
		var n := 1
		while bunker.has("understrike_lift") and n < 600:
			w.step()
			n += 1
		check(not bunker.has("understrike_lift") and w.entities.has(int(first.id)), "%s reached the surface" % pair[0])
		times[Understrike.lift_class(String(pair[0]))] = n
		w.entities.erase(int(first.id))   # clear the lift exit for the next machine
		w.cache.erase("transport")
	check_eq(int(times.medium), int(times.light), "a medium borer travels at the normal lift speed")
	check_eq(int(times.heavy) - int(times.light), Understrike.TRAVEL_TICKS, "a heavy borer makes the lift take twice as long between floors")


func test_twelve_borers_one_job_each_and_no_names_in_code() -> void:
	var holders := {}
	for id in BORERS:
		var d := Content.unit(id)
		if not check(not d.is_empty() and bool(d.get("understrike_borer", false)), "%s is defined as a borer" % id):
			continue
		check(not Content.production(id).is_empty(), "%s has a production entry" % id)
		check(Content.building(Understrike.ENTRANCE).produces.has(id), "%s is built at the bunker" % id)
		for benefit in d.get("understrike_support", {}):
			check(not holders.has(benefit), "support '%s' is granted by %s and by %s" % [benefit, holders.get(benefit, ""), id])
			holders[benefit] = id
	var distinct := {}
	for id in BORERS:
		var d := Content.unit(id)
		var sig := [d.get("understrike_support", {}).keys(), d.get("understrike_bore_ticks", 0), bool(d.get("understrike_bore_infantry_only", false)),
			bool(d.get("understrike_bore_site", false)), d.has("understrike_bore_cooldown"), bool(d.get("understrike_bore_wide", false)),
			int(d.get("understrike_bays", 1)), d.get("cargo_slots", 0), d.get("weapon", "")]
		check(not distinct.has(str(sig)), "%s has the same abilities as %s" % [id, distinct.get(str(sig), "")])
		distinct[str(sig)] = id
	for path in ["res://sim/systems/understrike11.gd", "res://sim/systems/understrike_works11.gd", "res://sim/systems/understrike_floor11.gd",
			"res://sim/systems/production.gd", "res://presentation/hud/hud.gd", "res://presentation/hud/bunker_hud.gd",
			"res://presentation/view/under_floor_view.gd"]:
		var src := FileAccess.get_file_as_string(path)
		check(not src.contains("a_mb_"), "%s names a borer in code" % path)


func test_saves_old_borers_and_mid_bore() -> void:
	var w := make_world()
	var bunker := _practice(w)
	var floors: Array = bunker.understrike_floors
	for def in ["a_mb_wraith", "a_mb_delver"]:
		_park(w, bunker, floors[1], def)
	_park(w, bunker, floors[2], "a_mb_atlas")
	# a G11.1 bore job has no borer or total recorded: it must still finish and open a wide exit under the Atlas
	floors[2].boring = {"cell": Understrike._breakthrough_site(w, bunker), "ticks": 90}
	var path := "user://borers12-g11_1-shape.sav"
	check_eq(SaveSystem.save(w, path), "", "save a bunker with the three G11.1 borers and an old-style bore job")
	var old: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(old != null, "it loads"):
		return
	w.run_ticks(120)
	old.run_ticks(120)
	check_eq(w.state_hash(), old.state_hash(), "and plays on identically")
	check_eq(int(old.entities[int(bunker.id)].understrike_floors[2].get("exit_clearance", 0)), 2, "the old job opens the Atlas-width exit it would have in G11.1")
	# a save taken in the middle of a G12 bore resumes with the same hash
	if Understrike.bays_used(floors[0]) < 2:
		_park(w, bunker, floors[0], "a_mb_striker")
	if not check_eq(w.preview_command(_bore(bunker, floors[1])), "", "a second exit can be bored"):
		return
	do_cmd(w, 0, _bore(bunker, floors[1]))
	w.run_ticks(40)
	check(floors[1].has("boring") and floors[1].boring.has("borer"), "the bore is under way and knows its machine")
	check_eq(SaveSystem.save(w, path), "", "save mid-bore")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "load it"):
		return
	w.run_ticks(300)
	loaded.run_ticks(300)
	check_eq(w.state_hash(), loaded.state_hash(), "the mid-bore save resumes with an identical state hash")
	check(floors[1].has("surface_exit"), "and the exit opens")


## BOR-06: boring can be seen. The floor map puts the working borer at its rock face and moves it up as the cut
## advances; the surface snapshot says which machine is coming up and how far; the catalog plays cutting frames,
## and a worm borer swings side to side on the level and up and down when it climbs.
func test_boring_is_shown_on_the_floor_map_and_the_surface() -> void:
	var view = load("res://presentation/view/under_floor_view.gd").new()
	# a surface exit
	var w := make_world()
	var bunker := _practice(w)
	var floor: Dictionary = bunker.understrike_floors[2]
	var phantom := _park(w, bunker, floor, "a_mb_phantom")
	check(view.borer_posts(floor).is_empty(), "a parked borer with no work stays in its bay")
	do_cmd(w, 0, _bore(bunker, floor))
	w.step()
	var first: Dictionary = view.borer_posts(floor).get(int(phantom.id), {})
	check_eq(String(first.get("boring", "")), "up", "the borer cutting an exit is shown boring upward")
	RenderSnap.build(w)
	var early: Dictionary = RenderSnap.latest(w).get("understrike_exits", [{}])[0]
	check_eq(String(early.get("def", "")), "a_mb_phantom", "the surface view knows which machine is coming up")
	for i in 60:
		w.step()
	var later: Dictionary = view.borer_posts(floor).get(int(phantom.id), {})
	check(not later.is_empty() and float(later.cell.y) < float(first.cell.y), "and it moves into the tunnel mouth as the bore advances")
	RenderSnap.build(w)
	var late: Dictionary = RenderSnap.latest(w).get("understrike_exits", [{}])[0]
	check(float(late.get("done", 0.0)) > float(early.get("done", 0.0)), "the surface view sees the bore getting closer")
	# a dug corridor
	var w2 := make_world()
	var bunker2 := _practice(w2)
	var floor2: Dictionary = bunker2.understrike_floors[2]
	var delver := _park(w2, bunker2, floor2, "a_mb_delver")
	_park(w2, bunker2, floor2, "a_mb_watchdog")
	do_cmd(w2, 0, _plan(bunker2, floor2, {"kind": "corridor", "from_hall": true,
		"cells": [Vector2i(6, -1), Vector2i(6, -2), Vector2i(6, -3), Vector2i(6, -4)]}))
	floor2.works[0].shored = (floor2.works[0].cells as Array).duplicate()
	var seen := {}
	var n := 0
	while String(floor2.works[0].state) != "done" and n < 400:
		w2.step()
		n += 1
		var posts: Dictionary = view.borer_posts(floor2)
		if posts.has(int(delver.id)):
			seen[posts[int(delver.id)].cell] = String(posts[int(delver.id)].boring)
		check_eq(posts.size(), 1 if posts.has(int(delver.id)) else 0, "only the works borer goes to the face, not the guard borer")
	check(seen.size() >= 3, "the works borer steps forward tile by tile as the corridor is cut (%d places)" % seen.size())
	check(seen.values().all(func(kind): return kind == "level"), "and is shown cutting level")
	check(view.borer_posts(floor2).is_empty(), "when the dig is done it goes back to its bay")
	view.free()
	# frames
	var man: Dictionary = ArtCatalog.manifest().get("vehicles", {})
	var worm: Array = man.get("a_mb_delver", {}).get("frames", [])
	var rigid: Array = man.get("a_mb_titan", {}).get("frames", [])
	var level := {}
	var up := {}
	var turn := {}
	for i in 12:
		level[worm[ArtCatalog.bore_frame(worm, "level", i / 8.0, 0)]] = true
		up[worm[ArtCatalog.bore_frame(worm, "up", i / 8.0, 0)]] = true
		turn[rigid[ArtCatalog.bore_frame(rigid, "up", i / 8.0, 0)]] = true
	check(level.size() == 6 and level.keys().all(func(f): return String(f).begins_with("worm_")), "a worm borer cutting level plays all six side-to-side frames")
	check(up.size() == 6 and up.keys().all(func(f): return String(f).begins_with("dive_")), "and all six up-and-down frames when it climbs")
	check(turn.size() == 3 and turn.keys().all(func(f): return String(f).begins_with("bore_")), "a rigid borer turns its cutter through three frames")
	var head: Array = man.get("a_mb_phantom", {}).get("frames", [])
	check(not head.has("worm_0") and not head.has("dive_0"), "the Phantom is rigid: it has no snaking frames")
	check(String(head[ArtCatalog.bore_frame(head, "level", 0.0, 0)]).begins_with("level_"), "the Phantom lays its head flat to cut level")
	check(String(head[ArtCatalog.bore_frame(head, "up", 0.0, 0)]).begins_with("bore_"), "and tilts it up to climb out")
	var still := ArtCatalog.entity_sprite({"id": 1, "def": "a_mb_delver", "kind": "unit", "facing": 0.0}, Color.RED, 0.0)
	var cutting := ArtCatalog.entity_sprite({"id": 1, "def": "a_mb_delver", "kind": "unit", "facing": 0.0, "boring": "level"}, Color.RED, 0.2)
	check(still.get("texture") != null and cutting.get("texture") != still.get("texture"), "the catalog draws a cutting borer with a different frame than a parked one")


## PLAY-01 (owner, 2026-12-03: no unit, vehicle or building placement issues): the practice match puts every
## display building and unit on clear ground, and nothing on the map overlaps, hangs off the map or stands where
## it cannot move.
func test_practice_match_places_everything_cleanly() -> void:
	for id in Content.ids("units"):   # a unit whose movement class the pathfinder does not know cannot be placed or routed
		var mc := String(Content.unit(id).get("move_class", "foot"))
		check(NativeCore.MC.has(mc), "%s has movement class '%s', which the pathfinder does not know" % [id, mc])
	var w := make_world()
	check(Practice12.placement_errors(w).is_empty(), "a fresh match has no placement faults: %s" % str(Practice12.placement_errors(w).slice(0, 3)))
	var bunker := _practice(w)
	var show_b: Array = []
	var show_u: Array = []
	for id in Content.ids("buildings"):
		if String(id).begins_with("a_cg_"):
			show_b.append(String(id))
	for id in Content.ids("units"):
		if String(id).begins_with("a_cg_") or bool(Content.unit(id).get("g12", false)):   # + the 26 G12 catalog units
			show_u.append(String(id))
	show_b.sort()
	show_u.sort()
	var before := w.entities.size()
	var placed: Dictionary = Practice12.setup(w, 0, bunker, show_b, show_u, "generator")
	check_eq(placed.skipped, [], "every display building and unit found clear ground")
	check_eq(int(placed.buildings), show_b.size() + Practice12.POWER_PLANTS, "all the display buildings and power plants are placed")
	check_eq(int(placed.units), show_u.size(), "all the display units are placed")
	check_eq(w.entities.size() - before, int(placed.buildings) + int(placed.units), "and nothing else was added to the map")
	var faults: Array = Practice12.placement_errors(w)
	check(faults.is_empty(), "nothing overlaps or stands where it cannot be (%d faults): %s" % [faults.size(), str(faults.slice(0, 4))])
	check_eq((bunker.understrike_floors[2].get("vehicles", []) as Array).size(), 2, "a works borer and a pick-the-site borer are parked on B3")
	var b3: Dictionary = bunker.understrike_floors[2]
	do_cmd(w, 0, _bore(bunker, b3))
	var n := 0
	while not b3.has("surface_exit") and n < 400:
		w.step()
		n += 1
	check(b3.has("surface_exit"), "the bunker still has power with the display base built: an exit bores through")
	faults = Practice12.placement_errors(w)
	check(faults.is_empty(), "still clean after the match has run for a while (%d faults): %s" % [faults.size(), str(faults.slice(0, 4))])
	# the checker does catch a fault
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	w.spawn_unit("rifleman", 0, Vector2(hq.cell) + Vector2(0.5, 0.5))
	check(not Practice12.placement_errors(w).is_empty(), "the checker reports a unit standing inside a building")

