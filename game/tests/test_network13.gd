extends "res://tests/test_base.gd"
## G13 NET-01 / NET-02: the bunker network core (sys_state.network13, registry, common refusals, vehicle spaces,
## count-once checker, save) and the Links13 bodies WP1 owns (usable, eye, route, build_portal_now, cut).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")

const TYPES := ["network13_connect", "network13_line_link", "network13_reopen_link", "network13_send_vehicle", "network13_cancel_trip"]


func _on_world() -> SimWorld:
	return make_world({"network13": true})


## A built entrance for side fid near its HQ (first floor open), or {}.
func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


func _cmd(type: String, building_id: int) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": building_id, "portal_id": -1, "to_portal_id": -1, "link_id": -1,
		"vehicle_id": -1, "to_bunker": -1, "trip_id": -1}


func _net13_keys(d: Dictionary, path: String, out: Array) -> void:
	for k in d:
		if String(k).begins_with("net13"):
			out.append("%s.%s" % [path, k])
		if d[k] is Dictionary:
			_net13_keys(d[k], "%s.%s" % [path, k], out)
		elif d[k] is Array:
			for v in d[k]:
				if v is Dictionary:
					_net13_keys(v, "%s.%s[]" % [path, k], out)


# ---------------------------------------------------------------- switch
func test_off_creates_no_g13_state() -> void:
	var w := make_world()
	var bunker := _entrance(w, 0)
	if not check(not bunker.is_empty(), "a bunker site"):
		return
	Understrike.setup_practice(w, bunker)
	w.run_ticks(600)
	check(not w.sys_state.has("network13"), "no network13 state with G13 off")
	var found: Array = []
	for id in w.entities:
		_net13_keys(w.entities[id], "entity %d" % int(id), found)
	check_eq(found, [], "no net13 key on any entity, floor or unit")
	check_eq(SimWorld.validate_config(SimWorld.default_config().merged({"practice13": true}, true)), "practice13 needs network13.",
		"practice13 alone is refused")
	check_eq(SimWorld.validate_config(SimWorld.default_config().merged({"network13": 1}, true)), "network13 must be true or false.",
		"network13 must be a bool")
	check_eq(SimWorld.validate_config(SimWorld.default_config().merged({"network13": true, "practice13": true}, true)), "",
		"network13 with practice13 is a valid match")


func test_registers_and_names_human_a_bunkers_only() -> void:
	var w := _on_world()
	check(Network13.on(w), "network13 state when cfg.network13")
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if not check(not a.is_empty() and not b.is_empty(), "two bunker sites"):
		return
	var net: Dictionary = w.sys_state.network13
	check_eq(net.bunkers.size(), 2, "two bunkers registered")
	check_eq(int(net.named), 2, "named counts both")
	var lo := mini(int(a.id), int(b.id))
	var hi := maxi(int(a.id), int(b.id))
	check_eq(String(net.bunkers[lo].name), "Bunker 1", "first bunker by id")
	check_eq(String(net.bunkers[hi].name), "Bunker 2", "second bunker by id")
	check_eq(Network13.bunker_list(w, 0).map(func(r): return r.name), ["Bunker 1", "Bunker 2"], "bunker list sorted by id")
	check_eq(int(Network13.bunker_list(w, 0)[0].floors), 1, "bunker list shows floors")
	check_eq((Network13.page_data(w, 0).bunkers as Array).size(), 2, "the network page lists both")
	# a machine-owned entrance opened the same way is not registered
	var m := w.spawn_building(Understrike.ENTRANCE, 1, _entrance_cell(w, 1), false)
	if check(m >= 0, "an unbuilt entrance for side 1"):
		w.factions[1].faction_def = "machine"
		Understrike.open_first_floor(w, w.entities[m])
		check(not net.bunkers.has(m), "a machine bunker is not registered")
		check_eq(int(net.named), 2, "and takes no name")


func _entrance_cell(w: SimWorld, fid: int) -> Vector2i:
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
			return cell
	return Vector2i(-1, -1)


# ---------------------------------------------------------------- common refusals
func test_common_refusals_for_every_network_order() -> void:
	var off := make_world()
	var off_bunker := _entrance(off, 0)
	var w := _on_world()
	var mine := _entrance(w, 0)
	var theirs := _entrance(w, 1)
	if not check(not off_bunker.is_empty() and not mine.is_empty() and not theirs.is_empty(), "bunker sites"):
		return
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for type in TYPES:
		check_eq(off.preview_command(_cmd(type, int(off_bunker.id))), "UNDERSTRIKE III is not on in this match.", "%s off" % type)
		check_eq(w.preview_command(_cmd(type, int(theirs.id))), "Not your building.", "%s: G12 speaks first for a foreign entrance" % type)
		check_eq(Network13.validate_command(w, _cmd(type, int(theirs.id))), "Select a bunker entrance you control.", "%s foreign entrance" % type)
		check_eq(w.preview_command(_cmd(type, int(hq.id))), "Select a bunker entrance you control.", "%s not an entrance" % type)
		w.factions[0].faction_def = "machine"
		check_eq(w.preview_command(_cmd(type, int(mine.id))), "Only Modern Human bunkers can do this.", "%s machine issuer" % type)
		w.factions[0].faction_def = "human_a"
		w.factions[0].alive = false
		check_eq(w.preview_command(_cmd(type, int(mine.id))), "Issuer is not an active side.", "%s defeated: G12 text through preview" % type)
		check_eq(Network13.validate_command(w, _cmd(type, int(mine.id))), "Your side has been defeated.", "%s defeated" % type)
		w.factions[0].alive = true
	# an entrance captured by a machine side: the bunker owner is not Modern Human
	w.factions[1].faction_def = "machine"
	var cmd := _cmd("network13_send_vehicle", int(theirs.id))
	cmd.issuer = 1
	check_eq(Network13.validate_command(w, cmd), "Only Modern Human bunkers can do this.", "a machine side's bunker")
	cmd.building_id = int(mine.id)   # refusal 3 speaks before 4: the issuer's own faction, whoever owns the bunker
	check_eq(Network13.validate_command(w, cmd), "Only Modern Human bunkers can do this.", "a machine issuer naming a Modern Human's bunker")
	w.factions[1].faction_def = "human_a"
	var no_floors := mine.duplicate()
	mine.understrike_floors = []
	check_eq(w.preview_command(_cmd("network13_connect", int(mine.id))), "Select a bunker entrance you control.", "an entrance without floors")
	mine.understrike_floors = no_floors.understrike_floors


## Slice review B, F1: an id that is not a number is refused and leaves nothing half-made.
func test_an_id_that_is_not_a_number_is_refused_and_changes_nothing() -> void:
	var w := _on_world()
	var mine := _entrance(w, 0)
	if not check(not mine.is_empty(), "bunker site"):
		return
	var before := w.state_hash()
	for type in TYPES:
		for field in ["portal_id", "to_portal_id", "link_id", "vehicle_id", "to_bunker", "trip_id", "building_id"]:
			for bad in [null, [], {}, Vector2.ONE, "7", true]:
				var cmd := _cmd(type, int(mine.id))
				cmd[field] = bad
				check_eq(Network13.validate_command(w, cmd), "This order is not valid.", "%s with %s = %s" % [type, field, str(bad)])
	check_eq(w.state_hash(), before, "nothing changed")


## NET-02: there is no bunker limit. Twelve stand, each in the network under its own name, and a thirteenth may still be placed.
func test_there_is_no_bunker_cap() -> void:
	var w := _on_world()
	w.credit(0, {"credits": 100000, "ore": 10000, "timber": 10000}, "test")
	for i in 12:
		if not check(not _entrance(w, 0).is_empty(), "bunker %d is placed by the normal rules" % (i + 1)):
			return
	w.run_ticks(45)
	var list := Network13.bunker_list(w, 0)
	check_eq(list.size(), 12, "all twelve are in the network")
	var names := {}
	for b in list:
		names[String(b.name)] = true
	check_eq(names.size(), 12, "each with its own name")
	check_eq(Network13.count_check(w), [], "the books balance")
	check(not _entrance(w, 0).is_empty(), "and a thirteenth is placed by the same rules")


## B-040 / NET-02: with a bunker already standing, the real Build order for another is refused only for geology (ground),
## cost, technology (stage) or territory (build range), each in its own words, and accepted when none applies.
func test_a_second_bunker_is_refused_only_for_geology_cost_technology_or_territory() -> void:
	var w := _on_world()
	var first := _entrance(w, 0)
	if not check(not first.is_empty(), "the first bunker stands"):
		return
	var engineer := -1
	for id in _sorted_ids(w):
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "unit" and int(e.owner) == 0 and bool(Content.unit(String(e.def)).get("can_build", false)):
			engineer = int(id)
			break
	if not check(engineer >= 0, "an engineer"):
		return
	w.credit(0, {"credits": 100000, "ore": 10000, "timber": 10000}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var site := Vector2i(-1, -1)
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if site.x < 0 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				site = cell
	if not check(site.x >= 0, "a legal site for the second"):
		return
	var build := func(origin: Vector2i) -> String:
		return w.preview_command({"type": "build", "issuer": 0, "unit_ids": [engineer], "def": Understrike.ENTRANCE, "origin": origin})
	check_eq(build.call(site), "", "a second bunker is accepted when nothing in the four classes applies")
	var banned := ["already", "only one", "one bunker", "limit", "maximum", "cap"]
	var cases := {}   # class -> [reason]
	# technology: a low stage
	w.factions[0].stage = 1
	cases["technology"] = build.call(site)
	w.factions[0].stage = 8
	# geology: water under the footprint
	var idx := site.y * int(w.map.w) + site.x
	var kept: int = w.map.terrain[idx]
	w.map.terrain[idx] = Terrain.WATER
	cases["geology"] = build.call(site)
	w.map.terrain[idx] = kept
	# cost: no credits
	var stock := (w.factions[0].stock as Dictionary).duplicate()
	for k in stock:
		w.factions[0].stock[k] = 0
	cases["cost"] = build.call(site)
	w.factions[0].stock = stock
	# territory: far from every building of the side
	var far := Vector2i(int(w.map.w) - 8, int(w.map.h) - 8)
	for dy in 3:
		for dx in 3:
			w.map.terrain[(far.y + dy) * int(w.map.w) + far.x + dx] = Terrain.GRASS
			w.fog[0].explored[(far.y + dy) * int(w.map.w) + far.x + dx] = 1   # seen, so only the range is in question
	cases["territory"] = build.call(far)
	var wanted := {"technology": "Requires Stage", "geology": "Cannot build on water", "cost": "", "territory": "Too far from your base"}
	for cls in cases:
		var reason := String(cases[cls])
		check(reason != "", "%s: refused" % cls)
		if wanted[cls] != "":
			check(reason.contains(String(wanted[cls])), "%s: in its own words (%s)" % [cls, reason])
		for word in banned:
			check(not reason.to_lower().contains(word) or cls == "cost", "%s: no count rule in '%s' (%s)" % [cls, reason, word])
	check(not String(cases.cost).contains("Stage") and not String(cases.cost).contains("Too far"), "cost: the reason is about what is missing (%s)" % cases.cost)


func _sorted_ids(w: SimWorld) -> Array:
	var ids: Array = w.entities.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- vehicle spaces (C8)
func test_a_side_of_another_faction_that_captured_a_bunker_sees_no_network() -> void:   # B-008
	var w := _on_world()
	var e := _entrance(w, 0)
	check_eq(Network13.bunker_list(w, 0).size(), 1, "the Modern Human side lists its bunker")
	check(Network13.plays(w, 0), "and plays the network")
	e.owner = 1
	w.factions[1].faction_def = "machine"
	w.run_ticks(60)
	check(not Network13.plays(w, 1), "a Machine side does not play it")
	check_eq(Network13.bunker_list(w, 1), [], "its list stays empty after the capture")
	check_eq(Network13.page_data(w, 1), {"bunkers": [], "links": [], "trips": []}, "and so does its Network page")
	check_eq(Network13.bunker_list(w, 0), [], "the side that lost the bunker no longer lists it")


func test_vehicle_space_functions() -> void:
	var w := _on_world()
	var floor := {"id": 1}
	check_eq(Floor11.arrival_bays(floor), 2, "two arrival bays")
	check_eq(Floor11.arrival_free(floor), 2, "an empty floor has 2 free")
	check_eq(Floor11.reserved_bays(floor), 0, "nothing reserved")
	floor.vehicles = [{"id": 5, "def": "a_mb_leviathan", "owner": 0}]
	check_eq(Floor11.arrival_free(floor), 0, "a parked Leviathan-class borer fills the floor")
	floor.net13_reserved = {7: 1}
	check_eq(Floor11.arrival_free(floor), 0, "never below 0")
	floor.vehicles = []
	check_eq(Floor11.arrival_free(floor), 1, "one bay reserved on an empty floor leaves 1")
	check_eq(Floor11.reserved_bays(floor), 1, "reserved_bays sums the floor key")
	var plain := {"id": 2}
	check_eq(Floor11.vehicle_capacity(plain), 2, "vehicle_capacity unchanged: 2")
	plain.works = [{"kind": "wing", "template": "workshop", "state": "done"}]
	check_eq(Floor11.vehicle_capacity(plain), 3, "3 with a finished Workshop Wing")
	# the hard-coded sites respect a reservation (A5, A12)
	var bunker := _entrance(w, 0)
	if not check(not bunker.is_empty(), "a bunker site"):
		return
	Understrike.setup_practice(w, bunker)
	var b3: Dictionary = bunker.understrike_floors[2]
	b3.net13_reserved = {99: 2}
	check(Understrike.park_practice_vehicle(w, bunker, b3, "ifv").is_empty(), "a reserved floor takes no new vehicle")
	check(not Understrike.borer_workshop(bunker).is_empty(), "B1's workshop still has room")
	bunker.understrike_floors[0].net13_reserved = {98: 1}
	check(Understrike.borer_workshop(bunker).is_empty(), "a reservation fills the workshop floor for production")
	var down := {"type": "understrike_lift", "issuer": 0, "building_id": bunker.id, "floor_id": int(b3.id), "up": false}
	check_eq(w.preview_command(down), "A vehicle from another bunker is coming to this floor: use another floor.", "the surface lift respects a reservation")


# ---------------------------------------------------------------- sorted bunker loops (A13)
func _restore_order(network: bool) -> Array:
	var w := make_world({"network13": true}) if network else make_world()
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if a.is_empty() or b.is_empty():
		return []
	var lo: Dictionary = a if int(a.id) < int(b.id) else b
	var hi: Dictionary = b if int(a.id) < int(b.id) else a
	for e in [hi, lo]:
		e.understrike_floors[0].repair_ticks = 1
	w.sys_state[Understrike.OPERATIONS] = {int(hi.id): true, int(lo.id): true}   # inserted in descending id order
	w.step()
	var order: Array = []
	for ev in w.events:
		if String(ev.type) == "UnderstrikeSectorRestored":
			order.append(int(ev.building_id))
	return [order, [int(lo.id), int(hi.id)]]


func test_bunker_operations_run_in_id_order_when_on() -> void:
	var on := _restore_order(true)
	if check_eq(on.size(), 2, "probe world"):
		check_eq(on[0], on[1], "G13 on: bunkers inserted in descending order are visited ascending")
	var off := _restore_order(false)
	if check_eq(off.size(), 2, "probe world off"):
		var g12: Array = off[1].duplicate()
		g12.reverse()
		check_eq(off[0], g12, "G13 off: G12's insertion order is kept")


# ---------------------------------------------------------------- count-once checker
func test_count_check() -> void:
	var w := _on_world()
	var bunker := _entrance(w, 0)
	if not check(not bunker.is_empty(), "a bunker site"):
		return
	Understrike.setup_practice(w, bunker)
	w.step()
	check_eq(Network13.count_check(w), [], "a parked IFV is counted once")
	var floors: Array = bunker.understrike_floors
	var ifv: Dictionary = floors[0].vehicles[0]
	floors[1].vehicles = [ifv]
	var errors := Network13.count_check(w)
	check_eq(errors.size(), 1, "the same IFV on two floors is one error (%s)" % [errors])
	check(errors.size() == 1 and errors[0].contains(str(int(ifv.id))), "and the error names its id")
	floors[1].vehicles = []
	floors[2].net13_reserved = {12345: 1}
	check(Network13.count_check(w).any(func(e): return e.contains("reserved")), "a reservation without a trip is reported")
	floors[2].erase("net13_reserved")
	check_eq(Network13.count_check(w), [], "clean again")


# ---------------------------------------------------------------- save / load
func test_save_load_round_trip_with_network_on() -> void:
	var w := _on_world()
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if not check(not a.is_empty() and not b.is_empty(), "two bunker sites"):
		return
	Understrike.setup_practice(w, a)
	var pid := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	check(pid >= 0, "a portal for the save")
	w.run_ticks(40)
	var path := "user://network13-save.sav"
	check_eq(SaveSystem.save(w, path), "", "save with G13 on")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "the save loads"):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal state hash after load")
	check((loaded.sys_state.network13.bunkers as Dictionary).has(int(a.id)), "bunker keys are ints after load")
	w.run_ticks(200)
	loaded.run_ticks(200)
	check_eq(loaded.state_hash(), w.state_hash(), "and the same hash 200 ticks on")
	var d := SimWorld.from_dict(w.to_dict().duplicate(true))
	check_eq(d.state_hash(), w.state_hash(), "to_dict / from_dict round trip")


# ---------------------------------------------------------------- Links13 bodies WP1 owns (A11)
func _two_portals(w: SimWorld) -> Array:
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	if a.is_empty() or b.is_empty():
		return []
	return [a, b, Links13.build_portal_now(w, a, a.understrike_floors[0], 3), Links13.build_portal_now(w, b, b.understrike_floors[0], 8)]


func test_build_portal_now_and_eye() -> void:
	var off := make_world()
	var off_bunker := _entrance(off, 0)
	check_eq(Links13.build_portal_now(off, off_bunker, off_bunker.understrike_floors[0], 2), -1, "no portal with G13 off")
	check(not off_bunker.understrike_floors[0].has("works"), "and no work added")
	var w := _on_world()
	var bunker := _entrance(w, 0)
	var floor: Dictionary = bunker.understrike_floors[0]
	check_eq(Links13.build_portal_now(w, bunker, floor, 10), -1, "a portal past the north zone is refused")
	check_eq(Links13.build_portal_now(w, bunker, floor, 2), -1, "a portal in the cut-off corner is refused")
	var pid := Links13.build_portal_now(w, bunker, floor, 3)
	if not check(pid >= 0, "a portal at x = 3"):
		return
	check(w.events.any(func(ev): return String(ev.type) == "Network13PortalBuilt" and int(ev.portal_id) == pid), "Network13PortalBuilt")
	var rec: Dictionary = w.sys_state.network13.portals[pid]
	check_eq([int(rec.bunker), int(rec.floor_id), int(rec.link)], [int(bunker.id), int(floor.id), -1], "portal record")
	check_eq(Network13.portal_on(w, bunker, int(floor.id)), rec, "portal_on finds it")
	check_eq(Links13.eye(w, pid), Vector2(5.5, -5.2), "eye = origin + (2.5, 0.8)")
	check_eq(Links13.eye(w, 424242), Vector2(-1, -1), "no eye for an unknown portal")
	check(Floor11.walkable(floor, Vector2i(5, -5)), "vehicles can drive into the portal")
	check_eq(Links13.build_portal_now(w, bunker, floor, 4), -1, "a second portal cannot overlap the first")
	w.run_ticks(5)
	check_eq(Network13.count_check(w), [], "a portal leaves the network consistent")


func test_route_is_the_same_both_ways_and_refuses_plainly() -> void:
	var w := _on_world()
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	var a := Vector2i(3, 4)
	var b := Vector2i(20, 11)
	var ab := Links13.route(w, a, b)
	var ba := Links13.route(w, b, a)
	check_eq(String(ab.error), "", "a clear route")
	var rev: Array = (ba.cells as Array).duplicate()
	rev.reverse()
	check_eq(ab.cells, rev, "the same cells both ways")
	check_eq(ab.cells[0], a, "starts at a")
	check_eq(ab.cells.back(), b, "ends at b")
	check_eq((ab.cells as Array).size() - 1, 17 + 7, "length = |dx| + |dy| tiles")
	var steps_ok := true
	for i in range(1, (ab.cells as Array).size()):
		var d: Vector2i = ab.cells[i] - ab.cells[i - 1]
		steps_ok = steps_ok and absi(d.x) + absi(d.y) == 1
	check(steps_ok, "4-connected")
	check_eq(Links13.route(w, Vector2i(10, 10), Vector2i(10, 2)).cells, _reversed(Links13.route(w, Vector2i(10, 2), Vector2i(10, 10)).cells), "vertical routes reverse too")
	check_eq(String(Links13.route(w, Vector2i(-4, 5), Vector2i(10, 5)).error), "The link would leave the map.", "off the map")
	check_eq(String(Links13.route(w, Vector2i(5, 5), Vector2i(9, 7)).error), "Too close: build the portals further apart.", "too close")
	var far := Vector2i(mini(int(w.map.w) - 1, 130), mini(int(w.map.h) - 1, 130))
	if far.x + far.y > 120:
		check_eq(String(Links13.route(w, Vector2i(0, 0), far).error), "Too far: a link can be 120 tiles at most.", "too far")
	w.map.terrain[7 * int(w.map.w) + 12] = Terrain.WATER
	check_eq(String(Links13.route(w, Vector2i(3, 7), Vector2i(20, 7)).error), "The link would cross water at 12, 7.", "water")


func _reversed(a: Array) -> Array:
	var r := a.duplicate()
	r.reverse()
	return r


func test_usable_cut_and_busy() -> void:
	var w := _on_world()
	var set := _two_portals(w)
	if not check(set.size() == 4 and int(set[2]) >= 0 and int(set[3]) >= 0, "two bunkers with portals"):
		return
	var a: Dictionary = set[0]
	var b: Dictionary = set[1]
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var link := {"id": lid, "a": int(set[2]), "b": int(set[3]), "route": [], "length": 20, "state": "open",
		"hp": 800, "max_hp": 800, "lined": false}
	net.links[lid] = link
	net.portals[int(set[2])].link = lid
	net.portals[int(set[3])].link = lid
	check_eq(Network13.count_check(w), [], "portal and link agree")
	check(Links13.usable(w, link), "an open link between two of my bunkers is usable")
	link.state = "boring"
	check(not Links13.usable(w, link), "a link being bored is not")
	link.state = "open"
	var b1: Dictionary = b.understrike_floors[0]
	b1.raid = {"owner": 1, "strength": 2}
	check(not Links13.usable(w, link), "a raid on a portal floor stops it")
	b1.erase("raid")
	b1.occupied_by = 1
	check(not Links13.usable(w, link), "an occupied portal floor stops it")
	b1.erase("occupied_by")
	b.owner = 1
	check(not Links13.usable(w, link), "ends owned by different sides: not usable")
	b.owner = 0
	w.factions[0].faction_def = "machine"
	check(not Links13.usable(w, link), "a non-Modern-Human owner: not usable")
	w.factions[0].faction_def = "human_a"
	check(Links13.usable(w, link), "usable again, with no order")
	# busy (A3): from state only
	check(not Network13.busy(w, 777), "an idle borer is not busy")
	link.bore = {"from": int(set[2]), "borer": 777, "done": 0, "ticks": 40, "pause": ""}
	check(Network13.busy(w, 777), "the borer of a bore record is busy")
	link.erase("bore")
	link.lining = {"atlas": 778, "from": int(set[2]), "done": 0, "ticks": 30, "pause": ""}
	check(Network13.busy(w, 778), "the Atlas of a lining record is busy")
	link.erase("lining")
	# cut
	link.lined = true
	check_eq(Links13.cut(w, lid, "cave_in"), "This link is lined and cannot collapse.", "a lined link cannot collapse")
	link.lined = false
	link.state = "boring"
	check_eq(Links13.cut(w, lid, "cave_in"), "This link is not open.", "only an open link is cut")
	link.state = "open"
	w.events = []
	check_eq(Links13.cut(w, lid, "cave_in"), "", "a cave-in cuts an open unlined link")
	check_eq(String(link.state), "blocked", "a cave-in blocks it")
	check_eq(int(link.cut.at), 10, "at the middle by default")
	check(w.events.any(func(ev): return String(ev.type) == "Network13LinkCut" and String(ev.state) == "blocked" and int(ev.at) == 10), "Network13LinkCut")
	check(not Links13.usable(w, link), "a blocked link is not usable")
	link.state = "open"
	link.erase("cut")
	check_eq(Links13.cut(w, lid, "damage", 3), "", "damage cuts it")
	check_eq([String(link.state), int(link.cut.at)], ["collapsed", 3], "damage collapses it at the given tile")
	check_eq(Links13.cut(w, 9999999, "cave_in"), "This link is not open.", "no such link")
	var page: Dictionary = Network13.page_data(w, 0)
	check_eq((page.links as Array).size(), 1, "the network page lists the link")
	check_eq(String(page.links[0].state), "collapsed", "with its state")
	# lane rule probe: a trip heading to this portal floor passes through it
	var tid := w._new_id()
	net.trips[tid] = {"id": tid, "owner": 0, "unit_id": 555, "from": int(a.id), "to": int(b.id), "route": [lid], "leg": 0,
		"portal": int(set[2]), "phase": "to_portal", "pos": 0, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": "", "unit": {}}
	var unit := {"id": 555, "def": "ifv", "owner": 0, "uorder": {"type": "move", "net13_trip": tid}}
	check(Network13.passing_to(w, unit, a.understrike_floors[0]), "a vehicle on its way to the portal floor passes the lift's space test")
	check(not Network13.passing_to(w, {"id": 556, "def": "ifv", "owner": 0, "uorder": {"type": "move"}}, a.understrike_floors[0]), "an ordinary vehicle does not")
	check(Network13.busy(w, 555), "a vehicle on a trip is busy")
	check_eq(Network13.trip_of(w, 555).id, tid, "trip_of")
