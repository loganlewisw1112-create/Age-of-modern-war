extends "res://tests/test_base.gd"
## G13 NET-04: the slice 1 practice match (sim/systems/practice13.gd) built from cfg.practice13: two unlinked bunkers, the
## Leviathan, a portal at each end, the cave-in on the second trip only, and the owner's play list through real commands.

const R = preload("res://sim/replay12.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Practice13 = preload("res://sim/systems/practice13.gd")
const Network13 = preload("res://sim/systems/network13.gd")

const CFG := {"network13": true, "practice13": true}


func _world(extra := {}) -> SimWorld:
	return make_world(CFG.merged(extra, true))


func _bunkers(w: SimWorld) -> Array:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var out: Array = []
	for id in ids:
		out.append(w.entities[int(id)])
	return out


func _portal_ids(w: SimWorld, entrance: Dictionary) -> Array:
	var net: Dictionary = w.sys_state.network13
	var out: Array = []
	var ids: Array = net.portals.keys()
	ids.sort()
	for pid in ids:
		if int(net.portals[pid].bunker) == int(entrance.id):
			out.append(int(pid))
	return out


func _cmd(type: String, building_id: int, extra := {}) -> Dictionary:
	var c := {"type": type, "issuer": 0, "building_id": building_id, "portal_id": -1, "to_portal_id": -1, "link_id": -1,
		"vehicle_id": -1, "to_bunker": -1, "trip_id": -1}
	c.merge(extra, true)
	return c


## Submits the command (it must be accepted) and steps once.
func _do(w: SimWorld, cmd: Dictionary, why: String) -> bool:
	var reason := w.preview_command(cmd)
	if not check(reason == "", "%s is refused: %s" % [why, reason]):
		return false
	var r := w.submit(cmd)
	if not check(r.ok, "%s was not accepted: %s" % [why, r.reason]):
		return false
	w.step()
	return true


## Steps until `done` is true; counts every tick's count-once check. Returns false (and records a failure) after `limit` ticks.
func _until(w: SimWorld, done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			return true
		w.step()
		var bad: Array = Network13.count_check(w)
		if not bad.is_empty():
			check(false, "count-once broke at tick %d while waiting for %s: %s" % [w.tick, why, str(bad)])
			return false
	return check(done.call(), "timed out after %d ticks waiting for %s" % [limit, why])


func _vehicle(entrance: Dictionary, floor_index: int, def: String) -> Dictionary:
	for u in entrance.understrike_floors[floor_index].get("vehicles", []):
		if String(u.def) == def:
			return u
	return {}


func _trip_ids(w: SimWorld) -> Array:
	var ids: Array = w.sys_state.network13.trips.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- the map
func test_two_bunkers_far_apart_and_not_linked() -> void:
	var w := _world()
	var both := _bunkers(w)
	if not check_eq(both.size(), 2, "two registered bunkers"):
		return
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var apart := absi(a.cell.x - b.cell.x) + absi(a.cell.y - b.cell.y)
	check(apart >= 30, "the entrances are %d tiles apart (30 at least)" % apart)
	check_eq(int(a.owner), int(b.owner), "both bunkers belong to one side")
	check_eq(String(w.factions[int(a.owner)].faction_def), "human_a", "that side is Human A")
	check_eq(Network13.bunker_name(w, int(a.id)), "Bunker 1", "A is Bunker 1")
	check_eq(Network13.bunker_name(w, int(b.id)), "Bunker 2", "B is Bunker 2")
	check(w.sys_state.network13.links.is_empty(), "no link yet")
	check_eq(a.understrike_floors.size(), 3, "A has three floors")
	check_eq(b.understrike_floors.size(), 3, "B has three floors")
	var route: Dictionary = Network13.Links13.route(w, a.cell, b.cell)
	check_eq(String(route.error), "", "the surface line between them is clean")
	check_eq(w.sys_state.network13.practice, {"cave_in": "armed", "first": -1}, "the cave-in is armed, no trip seen")
	check_eq(Network13.count_check(w), [], "count-once holds at the start")


func test_portals_leviathan_stage_and_stock() -> void:
	var w := _world()
	var both := _bunkers(w)
	if not check_eq(both.size(), 2, "two bunkers"):
		return
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var pa := _portal_ids(w, a)
	var pb := _portal_ids(w, b)
	check_eq(pa.size(), 1, "A has one portal")
	check_eq(pb.size(), 1, "B has one portal")
	if pa.is_empty() or pb.is_empty():
		return
	var net: Dictionary = w.sys_state.network13
	check_eq(int(net.portals[pa[0]].floor_id), int(a.understrike_floors[2].id), "A's portal is on its B3")
	check_eq(int(net.portals[pb[0]].floor_id), int(b.understrike_floors[0].id), "B's portal is on its B1")
	check_eq(int(net.portals[pa[0]].link), -1, "A's portal has no link")
	check_eq(int(net.portals[pb[0]].link), -1, "B's portal has no link")
	check(not _vehicle(a, 2, "a_mb_leviathan").is_empty(), "the Leviathan is parked on A's B3")
	check_eq(Floor11.arrival_free(b.understrike_floors[0]), 2, "B's B1 has two free bays")
	check(not _vehicle(a, 0, "ifv").is_empty(), "the damaged IFV waits on A's B1")
	check_eq(w.factions[int(a.owner)].stage, 10, "stage 10")
	var f: Dictionary = w.factions[int(a.owner)]
	check_eq(w.can_afford(int(a.owner), {"credits": 20000, "ore": 8000, "timber": 3000}), "", "credits, ore and timber are in the ledger")
	check(int(f.power_prod) >= int(f.power_use), "power %d covers use %d" % [int(f.power_prod), int(f.power_use)])
	check(Understrike.bunker_has_power(w, a), "bunker A has power")
	check_eq(Practice12.placement_errors(w), [], "the practice map has no placement fault")


func test_g13_off_adds_nothing() -> void:
	var off := make_world()
	var on := _world()
	check_eq(off.buildings_of(0, Understrike.ENTRANCE).size(), 0, "no entrance with G13 off")
	check_eq(on.buildings_of(0, Understrike.ENTRANCE).size(), 2, "two entrances in the practice")
	check(not off.sys_state.has("network13"), "no network13 state with G13 off")
	var net_only := make_world({"network13": true})
	check_eq(net_only.buildings_of(0, Understrike.ENTRANCE).size(), 0, "network13 alone builds no practice")
	check(not net_only.sys_state.network13.has("practice"), "and arms no cave-in")
	var again := _world()
	check_eq(again.state_hash(), on.state_hash(), "the same config builds the same practice (hash)")



func test_b038_bunker_b_goes_through_the_placement_check_of_a_real_build() -> void:
	var Construction = load("res://sim/systems/construction.gd")
	var w := make_world({"network13": true})
	w.fog.clear()   # the practice is built before the fog is first drawn
	w.factions[0].stage = Practice13.STAGE
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var a: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, hq.cell + Vector2i(9, 3), true)]
	# the plain search's first spot here is (hq + (-7, -11)); take it out with one water tile, so the next one is far
	# from every building of the side, where a real build is refused: "Too far from your base"
	var first: Vector2i = hq.cell + Vector2i(-7, -11)
	w.map.terrain[(first.y + 1) * int(w.map.w) + first.x + 1] = Terrain.WATER
	var far: Vector2i = first + Vector2i(32, 0)
	check_eq(Construction.placement_error(w, 0, Understrike.ENTRANCE, far).substr(0, 17), "Too far from your", "a real build is refused at %s, which is a free, clean spot" % str(far))
	var b: Dictionary = Practice13._bunker_b(w, 0, a)
	if not check(not b.is_empty(), "Bunker B is built"):
		return
	check(b.cell != far, "not at the spot a real build is refused (it is at %s)" % str(b.cell))
	var apart := absi(a.cell.x - b.cell.x) + absi(a.cell.y - b.cell.y)
	check(apart >= Practice13.MIN_APART and apart <= Practice13.MAX_APART, "%d tiles from A" % apart)
	var near := false
	for other in w.buildings_of(0):
		if int(other.id) != int(b.id) and (Vector2(b.cell) + Vector2(1.5, 1.5)).distance_to(Vector2(other.pos)) <= Construction.MAX_BUILD_RANGE:
			near = true
	check(near, "it is within build range of a building of the side, as a real build must be")


# ---------------------------------------------------------------- the cave-in rule
func test_cave_in_fires_on_the_second_trip_only() -> void:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var net: Dictionary = w.sys_state.network13
	var lid := _open_link(w, _portal_ids(w, a)[0], _portal_ids(w, b)[0])
	var ifv := _vehicle(a, 0, "ifv")
	# first trip: the IFV goes across untouched
	if not _do(w, _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(ifv.id), "to_bunker": int(b.id)}), "first send"):
		return
	var first := int(_trip_ids(w)[0])
	if not _until(w, func(): return not net.trips.has(first), 4000, "the first trip to arrive"):
		return
	check_eq(String(net.links[lid].state), "open", "the first trip crossed an open link")
	check_eq(String(net.practice.cave_in), "armed", "still armed after the first trip")
	check_eq(int(net.practice.first), first, "the first trip is remembered")
	check(_in_bunker(b, "ifv"), "the IFV is in Bunker 2")
	# second trip (back again): stopped by the cave-in once it is 30 % along
	ifv = {}
	for i in b.understrike_floors.size():
		if not _vehicle(b, i, "ifv").is_empty():
			ifv = _vehicle(b, i, "ifv")
	if not _do(w, _cmd("network13_send_vehicle", int(b.id), {"vehicle_id": int(ifv.id), "to_bunker": int(a.id)}), "second send"):
		return
	var second := int(_trip_ids(w)[0])
	if not _until(w, func(): return String(net.links[lid].state) == "blocked", 4000, "the cave-in"):
		return
	var trip: Dictionary = net.trips[second]
	var length := int(net.links[lid].length)
	var gone := int(trip.pos) if int(trip.portal) == int(net.links[lid].a) else length * 1000 - int(trip.pos)
	check(gone * 100 >= length * 1000 * 30 and gone * 100 < length * 1000 * 50, "it fired about 30 %% along the second trip (%d of %d)" % [gone, length * 1000])
	check_eq(int(net.links[lid].cut.at), length - length * 60 / 100, "the cut is ahead of the trip, 60 % from its start end")
	check_eq(String(net.practice.cave_in), "done", "the cave-in is spent")
	check(String(trip.phase) == "held", "the trip is held, not crushed")


## An open, bored link between two portals through the same fixture the link tests use.
func _open_link(w: SimWorld, pa: int, pb: int) -> int:
	var net: Dictionary = w.sys_state.network13
	var a: Dictionary = w.entities[int(net.portals[pa].bunker)]
	var b: Dictionary = w.entities[int(net.portals[pb].bunker)]
	var r: Dictionary = Network13.Links13.route(w, a.cell, b.cell)
	var lid := w._new_id()
	var lo := mini(pa, pb)
	var hi := maxi(pa, pb)
	net.links[lid] = {"id": lid, "a": lo, "b": hi, "route": r.cells, "length": (r.cells as Array).size() - 1, "state": "open", "hp": 100,
		"max_hp": 100, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	return lid


# ---------------------------------------------------------------- the owner's play list (s1.md steps 2-5)
## Every Network13 event seen while stepping (type, data), for the notes below.
var seen: Array = []


func _step_seen(w: SimWorld) -> void:
	w.step()
	for ev in w.events:
		if String(ev.type).begins_with("Network13"):
			seen.append(ev)


func _events_of(type: String) -> Array:
	return seen.filter(func(ev): return String(ev.type) == type)


## Steps until `done`, keeping the events; the count-once check runs after every tick.
func _watch(w: SimWorld, done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			return true
		_step_seen(w)
		var bad: Array = Network13.count_check(w)
		if not bad.is_empty():
			check(false, "count-once broke at tick %d while waiting for %s: %s" % [w.tick, why, str(bad)])
			return false
	return check(done.call(), "timed out after %d ticks waiting for %s" % [limit, why])


func _in_bunker(entrance: Dictionary, def: String) -> bool:
	for i in entrance.understrike_floors.size():
		if not _vehicle(entrance, i, def).is_empty():
			return true
	return false


## Plays steps 2 to 5 with real commands: Connect, build and send an Atlas, send the IFV into the cave-in, Reopen, send again.
func _play_owner(w: SimWorld) -> bool:
	var net: Dictionary = w.sys_state.network13
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var pa: int = _portal_ids(w, a)[0]
	var pb: int = _portal_ids(w, b)[0]
	var lev := _vehicle(a, 2, "a_mb_leviathan")
	# 2. Connect to Bunker 2: the Leviathan bores the link and it opens by itself.
	if not _do(w, _cmd("network13_connect", int(a.id), {"portal_id": pa, "to_portal_id": pb, "vehicle_id": int(lev.id)}), "Connect"):
		return false
	if not _watch(w, func(): return net.links.size() == 1 and String(net.links[net.links.keys()[0]].state) == "open", 9000, "the link to open"):
		return false
	var lid := int(net.links.keys()[0])
	check(not _events_of("Network13LinkOpened").is_empty(), "the opening was announced")
	check_eq(String(net.practice.cave_in), "armed", "the cave-in waits while the link is bored")
	# 3. Build an Atlas in A's workshop (B1) and send it to Bunker 2.
	if not _do(w, {"type": "queue_unit", "issuer": 0, "building_id": int(a.id), "item": "a_mb_atlas"}, "build an Atlas"):
		return false
	if not _watch(w, func(): return not _vehicle(a, 0, "a_mb_atlas").is_empty(), 4000, "the Atlas to be built"):
		return false
	var atlas := _vehicle(a, 0, "a_mb_atlas")
	if not _do(w, _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(atlas.id), "to_bunker": int(b.id)}), "Send the Atlas"):
		return false
	var first_id := int(_trip_ids(w)[0])
	# 4. It drives to the portal, through the link and parks in Bunker 2.
	if not _watch(w, func(): return not net.trips.has(first_id), 9000, "the Atlas trip to end"):
		return false
	check(_in_bunker(b, "a_mb_atlas"), "the Atlas is parked in Bunker 2")
	check(not _in_bunker(a, "a_mb_atlas"), "and no longer in Bunker 1")
	check_eq(String(net.links[lid].state), "open", "the first trip is not stopped")
	check_eq(String(net.practice.cave_in), "armed", "the cave-in is still armed after the first trip")
	check_eq(int(net.practice.first), first_id, "the first trip is the Atlas")
	check(not _events_of("Network13TripArrived").is_empty(), "arrival was announced")
	# 5. Send the IFV: the scripted cave-in stops it, it turns back; Reopen Link; it goes on.
	var ifv := _vehicle(a, 0, "ifv")
	if not _do(w, _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(ifv.id), "to_bunker": int(b.id)}), "Send the IFV"):
		return false
	var second_id := int(_trip_ids(w)[0])
	if not _watch(w, func(): return String(net.links[lid].state) == "blocked", 4000, "the cave-in"):
		return false
	check_eq(String(net.practice.cave_in), "done", "the cave-in is spent")
	check_eq(String(net.links[lid].cut.cause), "cave_in", "the cut is a cave-in")
	var trip: Dictionary = net.trips.get(second_id, {})
	check(String(trip.get("reason", "")).begins_with("Stopped: the link is blocked ahead"), "the stopped trip says why: %s" % String(trip.get("reason", "")))
	check_eq(net.trips.size(), 1, "the Network page has one trip")
	if not _watch(w, func(): return not net.trips.has(second_id), 4000, "the IFV to turn back and park"):
		return false
	check(_in_bunker(a, "ifv") and not _in_bunker(b, "ifv"), "the IFV turned back to Bunker 1")
	var ended := _events_of("Network13TripEnded").filter(func(ev): return int(ev.get("trip_id", -1)) == second_id)
	check(not ended.is_empty() and String(ended[0].result) == "returned", "the turn back is reported as returned")
	if not _do(w, _cmd("network13_reopen_link", int(a.id), {"link_id": lid}), "Reopen Link"):
		return false
	if not _watch(w, func(): return String(net.links[lid].state) == "open", 4000, "the link to reopen"):
		return false
	ifv = _vehicle(a, 0, "ifv")
	if ifv.is_empty():
		for i in a.understrike_floors.size():
			if not _vehicle(a, i, "ifv").is_empty():
				ifv = _vehicle(a, i, "ifv")
	if not _do(w, _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(ifv.id), "to_bunker": int(b.id)}), "Send the IFV again"):
		return false
	var third_id := int(_trip_ids(w)[0])
	if not _watch(w, func(): return not net.trips.has(third_id), 9000, "the second try to arrive"):
		return false
	check(_in_bunker(b, "ifv"), "the IFV reached Bunker 2 after the reopen")
	check_eq(String(net.links[lid].state), "open", "no second cave-in")
	check_eq(String(net.practice.cave_in), "done", "the cave-in stays spent")
	check_eq(Network13.count_check(w), [], "every unit counted once at the end")
	return true


func test_owner_steps() -> void:
	var w := _world()
	check(_play_owner(w), "the owner's steps 2 to 5 play through")


## Cave-in order in the replay test: records the scripted connect and two sends, replays it, compares hash marks.
func test_recorded_practice_replays_identically() -> void:
	var w := _world()
	var rec := R.start(w, 100)
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var pa: int = _portal_ids(w, a)[0]
	var pb: int = _portal_ids(w, b)[0]
	var lev := _vehicle(a, 2, "a_mb_leviathan")
	var ifv := _vehicle(a, 0, "ifv")
	var accepted := 0
	for i in 2600:
		var cmd := {}
		if i == 5:
			cmd = _cmd("network13_connect", int(a.id), {"portal_id": pa, "to_portal_id": pb, "vehicle_id": int(lev.id)})
		elif i == 6:
			cmd = {"type": "queue_unit", "issuer": 0, "building_id": int(a.id), "item": "a_mb_atlas"}
		elif i == 1400:
			cmd = _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(ifv.id), "to_bunker": int(b.id)})
		elif i == 1500 and not _vehicle(a, 0, "a_mb_atlas").is_empty():
			cmd = _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(_vehicle(a, 0, "a_mb_atlas").id), "to_bunker": int(b.id)})
		if not cmd.is_empty() and bool(w.submit(cmd).ok):
			accepted += 1
		w.step()
	R.finish(w)
	check_eq(accepted, 4, "the connect, the Atlas order and both sends were accepted")
	check_eq((rec.cmds as Array).size(), 4, "four player orders recorded")
	check_eq(String(w.sys_state.network13.practice.cave_in), "done", "the cave-in fired in the recorded match")
	var out := R.play(rec)
	check(bool(out.ok), "the rerun matches: %s" % String(out.why))
	check(int(out.checked) >= 25, "%d hash marks compared" % int(out.checked))
	check_eq((out.world as SimWorld).state_hash(), w.state_hash(), "the replay ends in the same state")
	check_eq((out.world as SimWorld).sys_state.network13.practice, w.sys_state.network13.practice, "and the same practice state")


func test_an_atlas_can_line_the_link() -> void:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var pa: int = _portal_ids(w, a)[0]
	var pb: int = _portal_ids(w, b)[0]
	var lid := _open_link(w, pa, pb)
	# Line Link asks for an Atlas parked on the portal floor of the bunker where it is ordered (here Bunker 2, B1)
	var atlas := Understrike.park_practice_vehicle(w, b, b.understrike_floors[0], "a_mb_atlas")
	check(not atlas.is_empty(), "an Atlas parks on B's portal floor")
	check_eq(w.preview_command(_cmd("network13_line_link", int(b.id), {"link_id": lid, "vehicle_id": int(atlas.id)})), "", "Line Link is allowed from Bunker 2 with an Atlas on its portal floor")
