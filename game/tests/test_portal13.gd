extends "res://tests/test_base.gd"
## G13 LOG-01a (simulation): the link portal, a dig-zone wing in the north zone with a 3-tile vehicle door, costed
## partly in timber, registered as a portal when its fit-out ends. G13 off: the template does not exist for the player.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")


func _bunker(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 8
	w.credit(0, {"credits": 4000, "ore": 1000, "timber": 500}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			var bid := w.spawn_building(Understrike.ENTRANCE, 0, cell, true)
			w.step()
			return w.entities[bid]
	return {}


func _plan(bunker: Dictionary, floor: Dictionary, x: int, y := -6, template := "portal") -> Dictionary:
	return {"type": "understrike_plan", "issuer": 0, "building_id": bunker.id, "floor_id": floor.id, "kind": "wing",
		"template": template, "x": x, "y": y}


func test_off_has_no_portal() -> void:
	var w := make_world()
	var bunker := _bunker(w)
	if not check(not bunker.is_empty(), "a bunker"):
		return
	check_eq(w.preview_command(_plan(bunker, bunker.understrike_floors[0], 7)), "Choose a wing.", "G13 off: no portal template")
	check_eq(Works.template_def("workshop"), Works.TEMPLATES.workshop, "G12 templates read through template_def")


func test_portal_costs_timber_digs_with_a_three_tile_door_and_registers() -> void:
	var w := make_world({"network13": true})
	var bunker := _bunker(w)
	if not check(not bunker.is_empty(), "a bunker"):
		return
	var floor: Dictionary = bunker.understrike_floors[0]
	var cmd := _plan(bunker, floor, 7)
	var p := Works.plan(w, bunker, floor, cmd)
	check_eq(String(p.error), "", "a portal fits at x 7 against the north wall")
	check_eq(int(p.cost.get("timber", 0)), 100, "the portal costs 100 timber")
	check_eq([int(p.cost.credits), int(p.cost.ore)], [400, 90], "and 400 credits, 90 ore")
	check_eq(p.doors, [Vector2i(8, -1), Vector2i(9, -1), Vector2i(10, -1)], "3 door cells, the middle three")
	check_eq(p.size, Vector2i(5, 6), "5 x 6 footprint")
	var before := {"credits": int(w.factions[0].credits), "ore": int(w.factions[0].stock.ore), "timber": int(w.factions[0].stock.timber)}
	check_eq(w.preview_command(cmd), "", "plan accepted")
	var evs := do_cmd(w, 0, cmd)
	var spent := evs.filter(func(ev): return String(ev.type) == "LedgerChanged" and String(ev.cause) == "understrike_works")
	check_eq(spent.size(), 1, "one spend")
	if spent.size() == 1:
		check_eq(spent[0].delta, {"credits": -400, "ore": -90, "timber": -100}, "w.spend takes credits, ore and timber")
	check(int(w.factions[0].stock.timber) <= int(before.timber) - 100, "timber taken")
	var work: Dictionary = (floor.works as Array).back()
	work.shored = (work.cells as Array).duplicate()   # geology is seeded: no fault stop in this test
	check_eq(w.preview_command(_plan(bunker, floor, 3)), "This floor already has a portal.", "one portal a floor, even while digging")
	var built := 0
	for i in 4000:
		w.step()
		built += w.events.filter(func(ev): return String(ev.type) == "Network13PortalBuilt").size()
		if String(work.state) == "done":
			break
	check_eq(String(work.state), "done", "the portal is dug and fitted")
	check_eq(built, 1, "one Network13PortalBuilt")
	var rec: Dictionary = w.sys_state.network13.portals.get(int(work.id), {})
	check_eq([int(rec.get("bunker", -1)), int(rec.get("floor_id", -1)), int(rec.get("link", -2))], [int(bunker.id), int(floor.id), -1],
		"portal record with link -1")
	check_eq(w.preview_command(_plan(bunker, floor, 3)), "This floor already has a portal.", "a second portal is refused")
	var eye := Links13.eye(w, int(work.id))
	check_eq(eye, Vector2(9.5, -5.2), "eye at origin + (2.5, 0.8)")
	var path := Floor11.find_path(floor, Floor11.BAYS[0], eye, true)
	check(not path.is_empty(), "a vehicle can drive from bay 1 to the eye")
	check_eq(Network13.count_check(w), [], "network consistent")


func test_portal_placement_refusals() -> void:
	var w := make_world({"network13": true})
	var bunker := _bunker(w)
	if not check(not bunker.is_empty(), "a bunker"):
		return
	var floor: Dictionary = bunker.understrike_floors[0]
	var place := "Place the portal against the north wall, left of the surface exit."
	check_eq(w.preview_command(_plan(bunker, floor, 7, -5)), place, "not against the north zone's back")
	check_eq(w.preview_command(_plan(bunker, floor, 10)), place, "into the surface exit's rock")
	check_eq(w.preview_command(_plan(bunker, floor, 2)), place, "into the cut-off corner")
	check_eq(w.preview_command(_plan(bunker, floor, -6, 3)), place, "the west zone is not for portals in slice 1")
	check_eq(w.preview_command(_plan(bunker, floor, 9)), "", "x 9 is the last column that fits")
	check_eq(w.preview_command(_plan(bunker, floor, 3)), "", "x 3 is the first")


func test_only_modern_humans_build_portals() -> void:
	var w := make_world({"network13": true})
	var bunker := _bunker(w)
	if not check(not bunker.is_empty(), "a bunker"):
		return
	var floor: Dictionary = bunker.understrike_floors[0]
	w.factions[0].faction_def = "machine"
	check_eq(w.preview_command(_plan(bunker, floor, 7)), "Only Modern Human bunkers can do this.", "a non-Modern-Human side cannot")
	check_eq(w.preview_command(_plan(bunker, floor, 7, 0, "workshop").merged({"x": 0, "y": -4}, true)) != "Only Modern Human bunkers can do this.",
		true, "G12 wings keep their own checks")
	w.factions[0].faction_def = "human_a"
	check_eq(w.preview_command(_plan(bunker, floor, 7)), "", "Modern Humans can")


func test_g12_wing_keeps_its_two_tile_door() -> void:
	var w := make_world({"network13": true})
	var bunker := _bunker(w)
	if not check(not bunker.is_empty(), "a bunker"):
		return
	var p := Works.plan(w, bunker, bunker.understrike_floors[0], _plan(bunker, bunker.understrike_floors[0], 2, -4, "workshop"))
	check_eq(String(p.error), "", "a workshop wing fits")
	check_eq((p.doors as Array).size(), 2, "two door cells, as in G12")
	check(not p.cost.has("timber"), "no timber in a G12 wing's cost")
