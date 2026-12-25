extends "res://tests/test_base.gd"
## G13 LOG-01b: Connect Bunkers (a Leviathan bores a link tile by tile, paid in ore at each tile's start), the Atlas
## lining, cut, damage, reopen (blocked and collapsed), the geology refusals and saves mid-bore and mid-lining.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")

const LEVIATHAN := "a_mb_leviathan"
const ATLAS := "a_mb_atlas"


## A G13 match on an all-grass map with two of side 0's bunkers 10-16 tiles apart, each with a portal on B1:
## {w, a, b, pa, pb} or {} when no site fits.
func _scene(x0 := 7) -> Dictionary:
	var w := make_world({"network13": true})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var a := {}
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if a.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				a = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if a.is_empty():
		return {}
	var b := {}
	for ring in [10, 12, 14, 16]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			var d: int = absi(cell.x - a.cell.x) + absi(cell.y - a.cell.y)
			if b.is_empty() and d >= 10 and d <= 16 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				b = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if b.is_empty():
		return {}
	w.factions[0].stock["ore"] = 5000
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], x0)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], x0)
	return {"w": w, "a": a, "b": b, "pa": pa, "pb": pb}


func _park(w: SimWorld, entrance: Dictionary, def: String) -> int:
	var unit := Understrike.park_practice_vehicle(w, entrance, entrance.understrike_floors[0], def)
	return int(unit.get("id", -1))


func _cmd(type: String, entrance: Dictionary, fields: Dictionary) -> Dictionary:
	var cmd := {"type": type, "issuer": 0, "building_id": int(entrance.id), "portal_id": -1, "to_portal_id": -1,
		"link_id": -1, "vehicle_id": -1}
	cmd.merge(fields, true)
	return cmd


## Step n ticks and return every event emitted on the way.
func _run(w: SimWorld, n: int) -> Array:
	var evs: Array = []
	for i in n:
		w.step()
		evs.append_array(w.events)
	return evs


func _count(evs: Array, type: String) -> int:
	return evs.filter(func(ev): return String(ev.type) == type).size()


## Side 0's ledger moves whose cause starts with `prefix`, summed by key.
func _paid(w: SimWorld, prefix: String) -> Dictionary:
	var out := {}
	for entry in w.factions[0].journal:
		if String(entry.cause).begins_with(prefix):
			for k in entry:
				if k != "tick" and k != "cause":
					out[k] = int(out.get(k, 0)) + int(entry[k])
	return out


func _ore(w: SimWorld) -> int:
	return int(w.factions[0].stock.get("ore", 0))


## Connect a -> b with a Leviathan parked on a's portal floor. Returns {lid, vid} ({} on failure).
func _connect(s: Dictionary) -> Dictionary:
	var w: SimWorld = s.w
	var vid := _park(w, s.a, LEVIATHAN)
	var cmd := _cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": s.pb, "vehicle_id": vid})
	if not check_eq(w.preview_command(cmd), "", "connect is accepted"):
		return {}
	do_cmd(w, 0, cmd)
	return {"lid": int(w.sys_state.network13.portals[s.pa].link), "vid": vid}


# ---------------------------------------------------------------- route and geology
func test_route_same_both_ways_and_geology_refusals() -> void:
	var w := make_world({"network13": true})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	var ab := Links13.route(w, Vector2i(4, 30), Vector2i(31, 17))
	var ba := Links13.route(w, Vector2i(31, 17), Vector2i(4, 30))
	var rev: Array = (ba.cells as Array).duplicate()
	rev.reverse()
	check_eq(ab.cells, rev, "route identical both ways")
	var ok := true
	for i in range(1, (ab.cells as Array).size()):
		var d: Vector2i = ab.cells[i] - ab.cells[i - 1]
		ok = ok and absi(d.x) + absi(d.y) == 1
	check(ok, "4-connected")
	check_eq(String(Links13.route(w, Vector2i(-1, 5), Vector2i(12, 5)).error), "The link would leave the map.", "off the map")
	check_eq(String(Links13.route(w, Vector2i(5, 5), Vector2i(8, 8)).error), "Too close: build the portals further apart.", "too close")
	if int(w.map.w) > 125:
		check_eq(String(Links13.route(w, Vector2i(0, 5), Vector2i(125, 5)).error), "Too far: a link can be 120 tiles at most.", "too far")
	w.map.terrain[9 * int(w.map.w) + 14] = Terrain.WATER
	check_eq(String(Links13.route(w, Vector2i(5, 9), Vector2i(25, 9)).error), "The link would cross water at 14, 9.", "water")


# ---------------------------------------------------------------- connect
func test_connect_refusals() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0 and int(s.pb) >= 0, "two bunkers with portals"):
		return
	var w: SimWorld = s.w
	var cmd := _cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": s.pb, "vehicle_id": -1})
	check_eq(w.preview_command(cmd), "Park a Leviathan-class borer on B1, the portal's floor.", "no Leviathan-class borer")
	var ifv := _park(w, s.a, "ifv")
	cmd.vehicle_id = ifv
	check_eq(w.preview_command(cmd), "Park a Leviathan-class borer on B1, the portal's floor.", "an IFV is not a Leviathan")
	check_eq(w.preview_command(_cmd("network13_connect", s.a, {"portal_id": s.pb, "to_portal_id": s.pa})),
		"Choose a finished portal in this bunker.", "the portal must be in this bunker")
	check_eq(w.preview_command(_cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": s.pa})),
		"The two portals are in the same bunker.", "same bunker")
	check_eq(w.preview_command(_cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": 987654})),
		"Choose a finished portal in another bunker.", "no far portal")
	check_eq(w.preview_command(_cmd("network13_line_link", s.a, {"link_id": 987654})), "Only an open, unlined link can be lined.", "line: no link")
	check_eq(w.preview_command(_cmd("network13_reopen_link", s.a, {"link_id": 987654})), "This link is not blocked.", "reopen: no link")


func test_bore_pays_ore_per_tile_and_opens_by_itself() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	w.factions[0].stock["timber"] = 300
	var ore0 := _ore(w)
	var job := _connect(s)
	if job.is_empty():
		return
	var link: Dictionary = w.sys_state.network13.links[job.lid]
	var length := int(link.length)
	check(length >= 8 and length <= 120, "a link of %d tiles" % length)
	check_eq([String(link.state), int(link.hp), int(link.max_hp), bool(link.lined)], ["boring", 400 + 20 * length, 400 + 20 * length, false], "new link record")
	check_eq(int(w.sys_state.network13.portals[s.pb].link), int(job.lid), "both portals name the link")
	check_eq(_ore(w), ore0, "nothing is paid up front")
	check(Network13.busy(w, job.vid), "the Leviathan is busy")
	var evs: Array = []
	var bad := ""
	for i in 3000:
		w.step()
		evs.append_array(w.events)
		if not w.sys_state.network13.links[job.lid].has("bore"):
			break
		var bore: Dictionary = link.bore
		var started := int(bore.done) + (1 if int(bore.ticks) < 40 else 0)
		if bad == "" and ore0 - _ore(w) != 8 * started:
			bad = "tick %d: %d ore spent for %d tiles started" % [w.tick, ore0 - _ore(w), started]
	check_eq(bad, "", "ore is paid 8 a tile at each tile's start")
	check_eq(String(link.state), "open", "the link opens by itself")
	check_eq(ore0 - _ore(w), 8 * length, "8 ore for every tile")
	check_eq(_paid(w, "network13"), {"ore": -8 * length}, "the bore paid ore only: no credits, no timber")
	check_eq(_count(evs, "Network13LinkOpened"), 1, "exactly one Network13LinkOpened")
	check_eq(_count(evs, "Network13BoreProgress"), length, "one progress event per tile")
	var lev := Floor11.find_unit(s.a, job.vid)
	var order: Dictionary = lev.get("uorder", {})
	var home := Trips13._park_spot(s.a, s.a.understrike_floors[0], lev)   # B-260: the park every G13 path uses
	check(not order.is_empty() and order.target == home and not order.has("net13_bore"), "the Leviathan is sent back to its bay")
	if Floor11.bay_points(s.a.understrike_floors[0]) == Floor11.BAYS:   # B-260 (B-249): on G12's two bays a two-bay borer parks across both
		check_eq(order.get("target"), Trips13._two_bay_spot(), "B-260: the Leviathan back from its bore parks across both bays")
	check(not Network13.busy(w, job.vid), "and is no longer busy")
	check_eq(Network13.count_check(w), [], "network consistent")
	check(Links13.usable(w, link), "the open link is usable")
	check_eq(w.preview_command(_cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": s.pb, "vehicle_id": job.vid})),
		"That portal already has a link.", "one link a portal")


func test_borer_moved_away_pauses_then_connect_resumes() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var job := _connect(s)
	if job.is_empty():
		return
	var link: Dictionary = w.sys_state.network13.links[job.lid]
	for i in 2000:
		w.step()
		if int(link.bore.done) >= 2:
			break
	var lev := Floor11.find_unit(s.a, job.vid)
	lev.uorder = {"type": "move", "floor_id": int(s.a.understrike_floors[0].id), "target": Vector2(4.0, 10.0), "path": [], "phase": "plan"}
	var evs := _run(w, 60)
	var done := int(link.bore.done)
	var ore := _ore(w)
	evs.append_array(_run(w, 200))
	check_eq(String(link.bore.pause), "Paused: the Leviathan was lost. Park another on B1 and order Connect again.", "pause text")
	check_eq(int(link.bore.borer), -1, "the borer is released")
	check_eq([int(link.bore.done), _ore(w)], [done, ore], "no progress and no ore while paused")
	check_eq(_count(evs, "Network13BorePaused"), 1, "one pause event")
	var cmd := _cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": -1, "vehicle_id": job.vid})
	check_eq(w.preview_command(cmd), "", "the same connect order resumes it")
	do_cmd(w, 0, cmd)
	check_eq(int(link.bore.done), done, "it resumes from done")
	_run(w, 3000 if link.has("bore") else 0)
	check_eq(String(link.state), "open", "and finishes")
	check_eq(Network13.count_check(w), [], "network consistent")


func test_borer_destroyed_mid_bore_keeps_what_was_paid() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var ore0 := _ore(w)
	var job := _connect(s)
	if job.is_empty():
		return
	var link: Dictionary = w.sys_state.network13.links[job.lid]
	for i in 2000:
		w.step()
		if int(link.bore.done) >= 1 and int(link.bore.ticks) < 40:
			break
	var paid := ore0 - _ore(w)
	var floor: Dictionary = s.a.understrike_floors[0]
	(floor.vehicles as Array).erase(Floor11.find_unit(s.a, job.vid))
	_run(w, 50)
	check_eq(int(link.bore.borer), -1, "borer -1")
	check(String(link.bore.pause).begins_with("Paused: the Leviathan was lost."), "lost pause text")
	check_eq(ore0 - _ore(w), paid, "no refund and nothing more spent")
	check(paid > 0, "tiles were paid")


func test_far_bunker_destroyed_mid_bore() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var job := _connect(s)
	if job.is_empty():
		return
	_run(w, 200)
	var ore := _ore(w)
	var name := Network13.bunker_name(w, int(s.b.id))
	w.destroy(int(s.b.id), "test", 1)
	var evs: Array = w.events.duplicate()
	evs.append_array(_run(w, 5))
	check(not w.sys_state.network13.links.has(job.lid), "link erased")
	check_eq(int(w.sys_state.network13.portals[s.pa].link), -1, "the live portal is free again")
	check_eq(_count(evs, "Network13BoreFailed"), 1, "one Network13BoreFailed")
	var failed := evs.filter(func(ev): return String(ev.type) == "Network13BoreFailed")
	if failed.size() == 1:
		check_eq([int(failed[0].building_id), String(failed[0].reason)], [int(s.a.id), "%s was destroyed." % name], "on the live bunker, naming the dead one")
		check_eq(failed[0].get("owners", []), [0], "for the side whose bore it was (B-015)")
	check(_ore(w) <= ore, "no refund")
	check(not Network13.busy(w, job.vid), "the Leviathan is free")
	check_eq(Network13.count_check(w), [], "network consistent")


# ---------------------------------------------------------------- lining, cut, damage, reopen
## An open link a <-> b written straight into state (as Connect leaves it).
func _open_link(s: Dictionary) -> Dictionary:
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var cells: Array = Links13.route(w, Vector2i(s.a.cell), Vector2i(s.b.cell)).cells
	var lid := w._new_id()
	var length := cells.size() - 1
	var link := {"id": lid, "a": mini(s.pa, s.pb), "b": maxi(s.pa, s.pb), "route": cells, "length": length,
		"state": "open", "hp": 400 + 20 * length, "max_hp": 400 + 20 * length, "lined": false}
	net.links[lid] = link
	net.portals[s.pa].link = lid
	net.portals[s.pb].link = lid
	return link


func test_atlas_lines_a_link_for_ore_and_it_cannot_collapse() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var link := _open_link(s)
	var cmd := _cmd("network13_line_link", s.b, {"link_id": int(link.id), "vehicle_id": -1})
	check_eq(w.preview_command(cmd), "Park an Atlas-class borer on B1, the floor of this link's portal.", "no Atlas")
	var atlas := _park(w, s.b, ATLAS)
	cmd.vehicle_id = atlas
	check_eq(w.preview_command(cmd), "", "line accepted")
	w.factions[0].stock["timber"] = 50
	var ore0 := _ore(w)
	do_cmd(w, 0, cmd)
	check_eq(w.preview_command(cmd), "This link is already being lined.", "already being lined")
	var evs := _run(w, 3000)
	check(bool(link.lined), "lined")
	check(not link.has("lining"), "lining record gone")
	check_eq(ore0 - _ore(w), 6 * int(link.length), "6 ore a tile")
	check_eq(_paid(w, "network13_line"), {"ore": -6 * int(link.length)}, "the lining paid ore only: no credits, no timber")
	check_eq(_count(evs, "Network13LinkLined"), 1, "one Network13LinkLined")
	check(Links13.usable(w, link), "traffic kept running")
	check_eq(Links13.cut(w, int(link.id), "cave_in"), "This link is lined and cannot collapse.", "a lined link cannot collapse")
	Links13.damage(w, int(link.id), 100000, "test")
	check_eq([int(link.hp), String(link.state)], [1, "open"], "a lined link holds at 1 hp")
	check_eq(w.preview_command(cmd), "Only an open, unlined link can be lined.", "only unlined links")
	check_eq(Network13.count_check(w), [], "network consistent")


func test_reopen_a_blocked_link() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var link := _open_link(s)
	var cmd := _cmd("network13_reopen_link", s.a, {"link_id": int(link.id)})
	check_eq(w.preview_command(cmd), "This link is not blocked.", "an open link needs no reopening")
	check_eq(Links13.cut(w, int(link.id), "cave_in"), "", "cave-in")
	var ore0 := _ore(w)
	check_eq(w.preview_command(cmd), "", "reopen accepted")
	do_cmd(w, 0, cmd)
	check_eq([ore0 - _ore(w), _paid(w, "network13_reopen")], [70, {"ore": -70}], "70 ore, no credits, no timber")
	check_eq(w.preview_command(cmd), "Crews are already clearing this link.", "already clearing")
	var evs := _run(w, 398)
	check_eq(String(link.state), "blocked", "still blocked before 400 powered ticks")
	evs.append_array(_run(w, 2))
	check_eq(String(link.state), "open", "open after 400 powered ticks")
	check(not link.has("cut") and not link.has("clear"), "cut and clear erased")
	check_eq(_count(evs, "Network13LinkReopened"), 1, "one Network13LinkReopened")


func test_damage_collapses_and_rebore_reopens() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var link := _open_link(s)
	Links13.damage(w, int(link.id), int(link.hp) - 1, "test")
	check_eq(String(link.state), "open", "still open at 1 hp")
	Links13.damage(w, int(link.id), 5, "test")
	check_eq([String(link.state), int(link.hp)], ["collapsed", 0], "damage to 0 collapses an unlined link")
	var cmd := _cmd("network13_reopen_link", s.a, {"link_id": int(link.id), "vehicle_id": -1})
	check_eq(w.preview_command(cmd), "A collapsed link must be re-bored: park a Leviathan-class borer on B1.", "needs a Leviathan")
	cmd.vehicle_id = _park(w, s.a, LEVIATHAN)
	check_eq(w.preview_command(cmd), "", "re-bore accepted")
	var ore0 := _ore(w)
	do_cmd(w, 0, cmd)
	check_eq(String(link.state), "boring", "the span is being re-bored")
	check_eq((link.bore.span as Array).size(), 2, "with a span")
	check_eq(int(link.bore.span[1]) - int(link.bore.span[0]) + 1, 3, "of 3 tiles")
	var evs := _run(w, 2500)
	check_eq(String(link.state), "open", "open again")
	check_eq(ore0 - _ore(w), 24, "3 tiles at 8 ore")
	check_eq(int(link.hp), int(link.max_hp), "whole again")
	check_eq(_count(evs, "Network13LinkReopened"), 1, "one Network13LinkReopened")
	check_eq(Network13.count_check(w), [], "network consistent")


# ---------------------------------------------------------------- save and load
func _save_check(w: SimWorld, what: String) -> void:
	var path := "user://links13-%s.sav" % what
	check_eq(SaveSystem.save(w, path), "", "save %s" % what)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "the save loads (%s)" % what):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "equal hash after load (%s)" % what)
	w.run_ticks(300)
	loaded.run_ticks(300)
	check_eq(loaded.state_hash(), w.state_hash(), "equal hash 300 ticks on (%s)" % what)


func test_save_mid_bore_and_mid_lining() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var job := _connect(s)
	if job.is_empty():
		return
	_run(w, 400)
	check(w.sys_state.network13.links[job.lid].has("bore"), "mid-bore")
	_save_check(w, "bore")
	var s2 := _scene()
	var w2: SimWorld = s2.w
	var link := _open_link(s2)
	var atlas := _park(w2, s2.b, ATLAS)
	do_cmd(w2, 0, _cmd("network13_line_link", s2.b, {"link_id": int(link.id), "vehicle_id": atlas}))
	_run(w2, 300)
	check(link.has("lining"), "mid-lining")
	_save_check(w2, "lining")


# ---------------------------------------------------------------- fix round (BUGS B-002..B-006, CONTRACTS R14)
## A borer put straight on a bunker's B1 (over the bay count; only to test refusals).
func _extra_borer(w: SimWorld, entrance: Dictionary, def: String) -> int:
	var id := w.spawn_unit(def, int(entrance.owner), entrance.pos)
	var unit: Dictionary = w.entities[id]
	w.entities.erase(id)
	var floor: Dictionary = entrance.understrike_floors[0]
	unit.ufp = Vector2(4.0, 10.0)
	unit.ufloor = int(floor.id)
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	return id


func _bore_until(w: SimWorld, link: Dictionary, tiles: int) -> void:
	for i in 3000:
		w.step()
		if not link.has("bore") or (int(link.bore.done) >= tiles and String(link.bore.pause) == ""):
			return


func test_b003_a_trip_waiting_at_the_portal_does_not_keep_a_severed_link() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var link := _open_link(s)
	var uid := w.spawn_unit("ifv", 0, s.a.pos)
	var unit: Dictionary = w.entities[uid]
	w.entities.erase(uid)
	var tid := w._new_id()
	w.sys_state.network13.trips[tid] = {"id": tid, "owner": 0, "unit_id": uid, "from": int(s.b.id), "to": int(s.a.id),
		"route": [int(link.id)], "leg": 0, "portal": s.pa, "phase": "at_portal", "pos": 0, "dir": -1, "step": 20,
		"wait_until": 0, "reserve": {}, "reason": "Waiting at the portal: no free bay on B1.", "unit": unit}
	w.destroy(int(s.b.id), "test", 1)
	_run(w, 3)
	check(not w.sys_state.network13.links.has(int(link.id)), "the severed link is erased: nobody is inside it")
	check_eq(int(w.sys_state.network13.portals[s.pa].link), -1, "the live portal can be linked again")


func test_b004_connect_again_never_steals_a_working_bore() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var job := _connect(s)
	if job.is_empty():
		return
	var link: Dictionary = w.sys_state.network13.links[job.lid]
	_bore_until(w, link, 1)
	var other := _extra_borer(w, s.a, LEVIATHAN)
	check_eq(w.preview_command(_cmd("network13_connect", s.a, {"portal_id": s.pa, "vehicle_id": other})),
		"The Leviathan is already boring this link.", "a second borer cannot take a working bore")
	check_eq(w.preview_command(_cmd("network13_connect", s.a, {"portal_id": s.pa, "vehicle_id": job.vid})),
		"The Leviathan is already boring this link.", "nor can the same order restart it")
	var far := _extra_borer(w, s.b, LEVIATHAN)
	check_eq(w.preview_command(_cmd("network13_connect", s.b, {"portal_id": s.pb, "vehicle_id": far})),
		"This link is being bored from %s." % Network13.bunker_name(w, int(s.a.id)), "the other bunker cannot take it over")
	check_eq(int(link.bore.from), int(s.pa), "the bore still runs from where it started")


func test_b005_capture_during_a_bore_or_a_lining() -> void:
	for captured in ["near", "far", "both"]:
		var s := _scene()
		if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
			return
		var w: SimWorld = s.w
		var job := _connect(s)
		if job.is_empty():
			return
		var link: Dictionary = w.sys_state.network13.links[job.lid]
		_bore_until(w, link, 1)
		var name := Network13.bunker_name(w, int((s.b if captured == "far" else s.a).id))
		w.factions[1].stock["ore"] = 500
		if captured != "far":
			s.a.owner = 1
		if captured != "near":
			s.b.owner = 1
		var evs := _run(w, 3)
		var failed := evs.filter(func(ev): return String(ev.type) == "Network13BoreFailed")
		check_eq(failed.size(), 1, "%s captured: the first bore fails" % captured)
		if failed.size() == 1:
			check_eq(String(failed[0].reason), "%s was captured." % name, "%s captured: names the captured bunker" % captured)
			check_eq(failed[0].get("owners", []), [0], "%s captured: the captor is not told of a bore that was never theirs" % captured)
		_run(w, 100)
		check_eq(int(w.factions[1].stock.ore), 500, "%s captured: the captor pays nothing" % captured)
	# a lining whose bunker is captured is dropped
	var s2 := _scene()
	var w2: SimWorld = s2.w
	var link2 := _open_link(s2)
	var atlas := _park(w2, s2.b, ATLAS)
	do_cmd(w2, 0, _cmd("network13_line_link", s2.b, {"link_id": int(link2.id), "vehicle_id": atlas}))
	_run(w2, 200)
	w2.factions[1].stock["ore"] = 500
	s2.a.owner = 1
	s2.b.owner = 1
	_run(w2, 400)
	check(not link2.has("lining"), "a captured lining is dropped")
	check_eq(int(w2.factions[1].stock.ore), 500, "and the captor pays nothing")


func test_b015_a_lost_link_names_its_side() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	_open_link(s)
	w.destroy(int(s.b.id), "test", 1)
	var evs: Array = w.events.duplicate()
	evs.append_array(_run(w, 5))
	var lost := evs.filter(func(ev): return String(ev.type) == "Network13LinkLost")
	check_eq(lost.size(), 1, "one Network13LinkLost")
	if lost.size() == 1:
		check_eq(lost[0].get("owners", []), [0], "for the owner only, not the side that destroyed the bunker")


func test_b006_damage_to_a_blocked_link_collapses_it() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var link := _open_link(s)
	check_eq(Links13.cut(w, int(link.id), "cave_in", 4), "", "cave-in")
	do_cmd(w, 0, _cmd("network13_reopen_link", s.a, {"link_id": int(link.id)}))
	check(link.has("clear"), "crews clearing")
	Links13.damage(w, int(link.id), int(link.hp) + 10, "test")
	check_eq([String(link.state), int(link.hp), int(link.cut.at), link.has("clear")], ["collapsed", 0, 4, false],
		"collapsed, clearing stopped, the cut where it was")


## B-037: a portal dig that a Modern Human side began is withdrawn, not finished or registered, once the bunker belongs to a
## side that is not Modern Human. What was dug stays as a plain passage, and nobody is paid back for the rest.
func _portal_site() -> Dictionary:
	var F = load("res://tests/test_fct13.gd").new()
	var w := make_world({"network13": true})
	var e: Dictionary = F._entrance(w, 0)
	if e.is_empty():
		return {}
	e.understrike_floors[0].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	w.factions[0].stock["ore"] = 5000
	var r := w.submit(F._plan(0, e))
	w.step()
	return {"w": w, "e": e, "ok": bool(r.ok)}


func _portal_works(e: Dictionary) -> Array:
	return (e.understrike_floors[0].get("works", []) as Array).filter(func(x): return String(x.template) == "portal")


func _refunds(w: SimWorld) -> int:
	var n := 0
	for fid in w.factions:
		for entry in w.factions[fid].journal:
			if String(entry.cause) == "understrike_works_refund":
				n += 1
	return n


## Steps until the portal work is in `state` (digging that reaches a fault waits for a decision).
func _dig_to(w: SimWorld, e: Dictionary, state: String) -> Dictionary:
	for i in 3000:
		var ws := _portal_works(e)
		if not ws.is_empty() and String(ws[0].state) == state:
			return ws[0]
		w.step()
	return {}


func test_b037_a_portal_dig_does_not_finish_for_a_side_that_is_not_modern_human() -> void:
	for at_state in ["digging", "fault"]:
		var s := _portal_site()
		if not check(not s.is_empty() and bool(s.ok), "%s: a portal dig was planned" % at_state):
			return
		var w: SimWorld = s.w
		var e: Dictionary = s.e
		check_eq(_portal_works(e).size(), 1, "%s: one portal work is under way" % at_state)
		for i in (200 if at_state == "digging" else 0):
			w.step()
		var work := _dig_to(w, e, at_state)
		if not check(not work.is_empty(), "%s: the dig reached that state" % at_state):
			return
		var dug := int(work.done)
		check(dug > 0 and dug < (work.cells as Array).size(), "%s: some tiles are dug and not all (%d of %d)" % [at_state, dug, (work.cells as Array).size()])
		var refunds_before := _refunds(w)
		w.factions[1].faction_def = "machine"   # the bunker is taken by a Machine side
		e.owner = 1
		var evs := _run(w, 3000)
		check_eq(_count(evs, "Network13PortalBuilt"), 0, "%s: no portal is built for it" % at_state)
		check_eq(_count(evs, "UnderstrikeWorkDone"), 0, "%s: no work is reported finished" % at_state)
		check_eq(_count(evs, "UnderstrikeWorkCancelled"), 1, "%s: the dig is withdrawn once" % at_state)
		check_eq((w.sys_state.network13.portals as Dictionary).size(), 0, "%s: no half-registered portal" % at_state)
		check(_portal_works(e).is_empty(), "%s: no portal work is left to stick" % at_state)
		var left: Array = (e.understrike_floors[0].works as Array).filter(func(x): return int(x.id) == int(work.id))
		check(left.size() == 1 and String(left[0].state) == "done" and String(left[0].kind) == "corridor", "%s: only a plain passage remains (%s)" % [at_state, str(left.map(func(x): return [x.state, x.kind]))])
		if left.size() == 1:
			check_eq((left[0].cells as Array).size(), dug, "%s: of exactly the tiles already dug" % at_state)
		check_eq(_refunds(w), refunds_before, "%s: nobody is paid back for the undug tiles" % at_state)
		check_eq(Network13.count_check(w), [], "%s: the books balance" % at_state)


func test_b037_control_the_same_dig_finishes_for_a_modern_human_side() -> void:
	var s := _portal_site()
	if not check(not s.is_empty() and bool(s.ok), "a portal dig was planned"):
		return
	var w: SimWorld = s.w
	var e: Dictionary = s.e
	var work := _dig_to(w, e, "fault")
	if work.is_empty():
		return
	do_cmd(w, 0, {"type": "understrike_work_decision", "issuer": 0, "building_id": int(e.id), "floor_id": int(e.understrike_floors[0].id),
		"work_id": int(work.id), "choice": "approve"})
	var evs := _run(w, 6000)
	check_eq(_count(evs, "Network13PortalBuilt"), 1, "left with its side it builds the portal")
	check_eq((w.sys_state.network13.portals as Dictionary).size(), 1, "and registers it")

func test_b002_emergency_lift_does_not_count_a_vehicles_own_reservation() -> void:
	var w := make_world({"network13": true})
	var s := _scene()
	var e: Dictionary = s.a
	w = s.w
	Understrike.setup_practice(w, e)
	var floors: Array = e.understrike_floors
	floors[0].vehicles = []
	var unit := Understrike.park_practice_vehicle(w, e, floors[0], "ifv")
	var tid := 424242
	floors[2].net13_reserved = {tid: 2}   # B3: both arrival bays held for this very vehicle
	unit.uorder = {"type": "move", "floor_id": int(floors[2].id), "target": Vector2(8.5, 2.6), "path": [], "phase": "lift", "net13_trip": tid}
	var t := {"from": int(floors[0].id), "to": int(floors[2].id), "unit_ids": [int(unit.id)], "ticks": 1, "total": 100}
	check(Floor11._engage_reserve(e, t), "the reserve engages")
	check_eq(int(t.to), int(floors[2].id), "it unloads at the floor reserved for it")
	floors[2].net13_reserved = {tid + 1: 2}   # held for another vehicle: this one may not unload there
	var t2 := {"from": int(floors[0].id), "to": int(floors[2].id), "unit_ids": [int(unit.id)], "ticks": 1, "total": 100}
	Floor11._engage_reserve(e, t2)
	check(int(t2.to) != int(floors[2].id), "another trip's reservation still counts")


# ---------------------------------------------------------------- B-036, A23: a capture never hands over the link
func test_a_link_is_usable_only_for_the_side_that_bored_it() -> void:
	var sc := _scene()
	if not check(not sc.is_empty() and int(sc.pa) >= 0 and int(sc.pb) >= 0, "scene"):
		return
	var w: SimWorld = sc.w
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var link := {"id": lid, "owner": 0, "a": mini(int(sc.pa), int(sc.pb)), "b": maxi(int(sc.pa), int(sc.pb)), "route": [], "length": 20,
		"state": "open", "hp": 800, "max_hp": 800, "lined": false}
	net.links[lid] = link
	net.portals[int(sc.pa)].link = lid
	net.portals[int(sc.pb)].link = lid
	check(Links13.usable(w, link), "the side that bored it uses it")
	w.factions[1].faction_def = "human_a"
	sc.a.owner = 1
	sc.b.owner = 1
	check(not Links13.usable(w, link), "another Human A side holding both ends does not")
	link.owner = 1
	check(Links13.usable(w, link), "a link that side bored itself works (control)")


# ---------------------------------------------------------------- A24: an arrival and a borer working at the same mouth
## An Atlas lines an open link from B's portal while (when `arrival`) an IFV is sent from A to B. Returns {lined_at, waits, overlap, moved,
## trip_done, errors, atlas_floor_pos_at_lined}.
func _lining_run(arrival: bool) -> Dictionary:
	var s := _scene()
	if s.is_empty() or int(s.pa) < 0 or int(s.pb) < 0:
		return {}
	var w: SimWorld = s.w
	var link := _open_link(s)
	var atlas := Understrike.park_practice_vehicle(w, s.b, s.b.understrike_floors[0], ATLAS)
	var ifv := Understrike.park_practice_vehicle(w, s.a, s.a.understrike_floors[0], "ifv")
	w.factions[0].stock["timber"] = 50
	do_cmd(w, 0, _cmd("network13_line_link", s.b, {"link_id": int(link.id), "vehicle_id": int(atlas.id)}))
	if arrival:
		do_cmd(w, 0, {"type": "network13_send_vehicle", "issuer": 0, "building_id": int(s.a.id), "vehicle_id": int(ifv.id), "to_bunker": int(s.b.id)})
	var out := {"lined_at": -1, "waits": [], "overlap": 0.0, "trip_done": false, "errors": [], "atlas_moved": 0.0, "arrived_at": -1}
	var eye := Links13.eye(w, int(s.pb))
	var floor_b: Dictionary = s.b.understrike_floors[0]
	var worked := false
	for i in 4000:
		w.step()
		for ev in w.events:
			if String(ev.type) == "Network13LinkLined" and int(out.lined_at) < 0:
				out.lined_at = w.tick
			if String(ev.type) == "Network13TripWaiting":
				(out.waits as Array).append(String(ev.reason))
			if String(ev.type) == "Network13TripArrived" and int(out.arrived_at) < 0:
				out.arrived_at = w.tick
		out.errors.append_array(Network13.count_check(w))
		if int(out.lined_at) < 0 and (floor_b.vehicles as Array).has(atlas) and (atlas.get("ufp", Vector2(-99, -99)) as Vector2).distance_to(eye) < 1.0:
			worked = true
		elif worked and int(out.lined_at) < 0:
			out.atlas_moved = maxf(float(out.atlas_moved), (atlas.get("ufp", Vector2.ZERO) as Vector2).distance_to(eye))
		if arrival and (floor_b.vehicles as Array).has(atlas) and (floor_b.vehicles as Array).has(ifv):
			var over := Trips13.body_radius(atlas) + Trips13.body_radius(ifv) - (atlas.ufp as Vector2).distance_to(ifv.ufp)
			if int(out.lined_at) < 0:
				out.overlap = maxf(float(out.overlap), over)
		if int(out.lined_at) >= 0 and w.sys_state.network13.trips.is_empty():
			out.trip_done = true
			break
	return out


func test_an_arrival_waits_for_a_borer_lining_at_its_mouth_and_never_drives_through_it() -> void:
	var with := _lining_run(true)
	var without := _lining_run(false)
	if not check(not with.is_empty() and not without.is_empty(), "scene"):
		return
	check(int(without.lined_at) > 0, "the lining finishes with no arrival (tick %d)" % int(without.lined_at))
	check_eq(int(with.lined_at), int(without.lined_at), "the lining finishes on the same tick with an arrival")
	check((with.waits as Array).has("Waiting at the portal: the %s is working at the mouth." % String(Content.unit("a_mb_atlas").name)), "the arrival says why it waits: %s" % str(with.waits))
	check(float(with.overlap) <= 0.0, "the arrival never drives through the machine (overlap %.2f tiles)" % float(with.overlap))
	check(float(with.atlas_moved) < 0.5, "the Atlas is never moved off its work (%.2f tiles)" % float(with.atlas_moved))
	check(bool(with.trip_done) and int(with.arrived_at) >= int(with.lined_at), "the arrival comes out once the lining is done (arrived %d, lined %d)" % [int(with.arrived_at), int(with.lined_at)])
	check_eq(with.errors, [], "count check clean with the arrival")


# ---------------------------------------------------------------- B-081: the last run onto the eye is along the eye's own axis
## The north wing of portal `pid` turned into a west wing (x and y swapped), as test_trips13 `_make_west`.
func _swap_wing(entrance: Dictionary, pid: int) -> void:
	var work := Works.find_work(entrance.understrike_floors[0], pid)
	var swap := func(c): return Vector2i(c.y, c.x)
	work.origin = swap.call(work.origin)
	work.size = swap.call(work.size)
	work.cells = (work.cells as Array).map(swap)
	work.doors = (work.doors as Array).map(swap)


## Drives `def` to portal A's eye with the order the sim gives a borer or liner; the fixed-size notes of the last 1.5 tiles.
func _eye_run(x0: int, west: bool, def: String, job: String) -> Dictionary:
	var s := _scene(x0)
	if s.is_empty() or int(s.pa) < 0:
		return {"err": "no scene"}
	var w: SimWorld = s.w
	if west:
		_swap_wing(s.a, int(s.pa))
	var vid := _park(w, s.a, def)
	var unit := Floor11.find_unit(s.a, vid)
	if unit.is_empty():
		return {"err": "no vehicle"}
	var eye := Links13.eye(w, int(s.pa))
	for i in 3:
		w.step()   # the floor places a parked vehicle in its bay
	if not unit.has("ufp"):
		return {"err": "the vehicle was not placed"}
	var perp := 1 if west else 0   # the coordinate that must stay on the eye's axis: x for a north wing, y for a west one
	Links13._send_to_eye(w, s.a, int(s.pa), vid, job, 0)
	var last := unit.ufp as Vector2
	var worst_off := 0.0
	var worst_side := 0.0
	var near := 0
	var ticks := 0
	var order: Dictionary = unit.get("uorder", {})
	while ticks < 900 and unit.has("uorder"):
		w.step()
		ticks += 1
		var p := unit.ufp as Vector2
		if p.distance_to(eye) <= 1.5:
			near += 1
			worst_off = maxf(worst_off, absf(p[perp] - eye[perp]))
			worst_side = maxf(worst_side, absf(p[perp] - last[perp]))
		last = p
	return {"err": "", "ticks": ticks, "near": near, "off": worst_off, "side": worst_side, "end": last.distance_to(eye), "eye": eye,
		"first": (order.get("path", []) as Array).size()}


func test_b081_a_borer_and_a_liner_come_in_along_the_eyes_own_axis() -> void:
	for west in [false, true]:
		for x0 in [3, 4, 5, 6, 7, 8, 9]:
			for pair in [[LEVIATHAN, "net13_bore"], [ATLAS, "net13_line"]]:
				var r := _eye_run(x0, west, pair[0], pair[1])
				var tag := "%s x0 %d %s" % ["w" if west else "n", x0, pair[0]]
				if not check(String(r.err) == "", "%s: fixture (%s)" % [tag, r.err]):
					continue
				check(int(r.near) > 3 and float(r.end) <= 0.05, "%s: it reaches the eye (%d ticks, %d in the last 1.5 tiles, ends %.3f off)" % [tag, r.ticks, r.near, r.end])
				check(float(r.off) <= 0.05, "%s: the last 1.5 tiles stay within 0.05 of the axis (worst %.3f)" % [tag, r.off])
				check(float(r.side) <= 0.001, "%s: it never moves sideways at the eye (worst %.4f in a tick)" % [tag, r.side])
