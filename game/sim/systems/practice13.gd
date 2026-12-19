extends RefCounted
## G13 NET-04: the slice 1 practice match, built from the match config (cfg.practice13) so a recorded match replays.
## Two Modern Human bunkers far apart and not linked, a portal at each, the Leviathan parked on A's B3, the resources and
## power to connect them, and one scripted cave-in on the SECOND trip (state: sys_state.network13.practice, C3).

const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Terrain = preload("res://sim/terrain.gd")

const HUMAN_A := "human_a"
const STAGE := 10
const START := {"credits": 20000, "ore": 8000, "timber": 3000}
const MIN_APART := 30          # Manhattan tiles between the two entrances
const MAX_APART := 70
const PORTAL_X := 7            # north-zone column of both portals (3..9)
const A_OFFSETS := [Vector2i(9, 3), Vector2i(-7, 6), Vector2i(6, -7), Vector2i(-6, -6), Vector2i(10, -2)]   # main.gd's practice bunker spots
const ENEMY_GAP := 18          # bunker B keeps this far from every building of another side
const CAVE_IN_PERCENT := 30    # the second trip is stopped when it has gone this far from its start end
const CAVE_IN_AT := 60         # percent of the link's length, from the trip's start end
const LEVIATHAN := "a_mb_leviathan"
# Slice 2 (practice13_s2, D1; Q21). Every number is PROPOSED (no source gives it) and PROVISIONAL until the balance pass.
const CARRIER := "a_g13_carrier"
const S2_START := {"fuel": 1000, "ammo": 400}        # on top of START: the ledger the located stock is part of
const S2_STOCK := {"fuel": 600, "ore": 400, "ammo": 200}   # put into Bunker 1 B4's small Storage; each key is capped by CAP_SMALL (400)
const S2_DAMAGED := ["ifv", "a_apc", "a_recon_car", "a_old_tank"]   # two on Bunker 2's B2, two on its B3 (all in Content13.CARRY_FITS)
const S2_HP_PERCENT := 40
const RAID_UNITS := 4          # Machine scouts; the raiders' filter needs 3 (Raids13.RAIDERS)
const RAID_CLEAR := 9         # tiles a raid party starts from every bunker entrance (G12 floor raids start at 6)
const RAID_REACH := 2         # tiles from the link's middle the party appears at: the bunkers are 10 tiles from it, so it starts at the middle and the cut lands there while the carrier is still short of it (A51a)
const RAID_ARM_PHASES := ["to_bay", "at_portal", "to_portal", "in_link"]   # a carrier trip on its way to a link, or in it (A51a)
const RAID_STAY := 400         # ticks the raiders stay after the link is cut, then they walk home and leave
const RAID_GIVE_UP := 3000     # ticks after the spawn at which they leave even if no raid began
const RAID_HOME_LIMIT := 1200  # ticks a retreat may take before they are removed where they stand


## Builds the practice for the lowest side that plays Human A. Does nothing when there is none or no room.
static func setup(w: SimWorld) -> void:
	var fid := _human_a(w)
	if fid < 0 or not w.sys_state.has("network13"):
		return
	w.factions[fid].stage = STAGE
	w.credit(fid, START, "network13_practice")
	var a := _bunker_a(w, fid)
	if a.is_empty():
		return
	_power(w, fid, a)
	var b := _bunker_b(w, fid, a)
	if not b.is_empty():
		_three_floors(w, b)
		SimWorld.Network13.Links13.build_portal_now(w, b, b.understrike_floors[0], PORTAL_X)
	w.sys_state.network13["practice"] = {"cave_in": "armed", "first": -1}
	if bool(w.cfg.get("practice13_s2", false)) and not b.is_empty():
		_slice2(w, fid, a, b)


static func _human_a(w: SimWorld) -> int:
	var ids: Array = w.factions.keys()
	ids.sort()
	for fid in ids:
		if String(w.factions[fid].get("faction_def", "")) == HUMAN_A:
			return int(fid)
	return -1


## Bunker A: beside the HQ, B1 workshop with the damaged IFV, B2 barracks, B3 dug and holding the Leviathan, portal on B3.
static func _bunker_a(w: SimWorld, fid: int) -> Dictionary:
	var hqs := w.buildings_of(fid, Content.role(String(w.factions[fid].faction_def), "hq"))
	if hqs.is_empty():
		return {}
	var hq: Dictionary = hqs[0]
	var cells: Array = []
	for off in A_OFFSETS:
		cells.append(hq.cell + off)
	for ring in [4, 6, 8, 10]:
		cells.append_array(Construction.ring_cells(hq.cell, int(hq.size), ring))
	for cell in cells:
		if not w.in_bounds(cell) or not w.in_bounds(cell + Vector2i(3, 3)):
			continue
		if not Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
			continue
		var id := w.spawn_building(U.ENTRANCE, fid, cell, true)
		if id < 0:
			continue
		var a: Dictionary = w.entities[id]
		U.setup_practice(w, a)
		U.park_practice_vehicle(w, a, a.understrike_floors[2], LEVIATHAN)
		SimWorld.Network13.Links13.build_portal_now(w, a, a.understrike_floors[2], PORTAL_X)
		return a
	return {}


## Six power plants near A (the bunkers, workshop and portals draw power; the same pattern as G12's Tunnel Fleet).
static func _power(w: SimWorld, fid: int, a: Dictionary) -> void:
	var def := Content.role(String(w.factions[fid].faction_def), "power")
	var size := int(Content.building(def).get("size", 2))
	var taken := Practice12._taken(w)
	var cells := Practice12._cells_by_distance(w, a.cell + Vector2i(12, -4))
	var placed := 0
	for c in cells:
		if placed >= Practice12.POWER_PLANTS:
			break
		if Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP) and w.spawn_building(def, fid, c, true) >= 0:
			Practice12._reserve(taken, c, size, Practice12.BUILDING_GAP)
			placed += 1


## Bunker B: the first candidate (distance, then y, then x) at least MIN_APART from A on clear ground, away from other
## sides, legal for a real build (Construction.placement_error), whose surface line to A is clean. Three floors, no rooms, a portal on B1. Not linked.
static func _bunker_b(w: SimWorld, fid: int, a: Dictionary) -> Dictionary:
	var taken := Practice12._taken(w)
	var size := int(Content.building(U.ENTRANCE).get("size", 3))
	var others: Array = []
	for e in w.entities.values():
		if String(e.get("kind", "")) == "building" and int(e.owner) != fid:
			others.append(e.cell)
	for d in range(MIN_APART, MAX_APART + 1):
		for c in _ring(a.cell, d):
			if not w.in_bounds(c) or not w.in_bounds(c + Vector2i(size, size)):
				continue
			if not Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP):
				continue
			if others.any(func(o): return absi(o.x - c.x) + absi(o.y - c.y) < ENEMY_GAP):
				continue
			if not Construction.placement_error(w, fid, U.ENTRANCE, c).is_empty():   # B-038: the check a real build faces
				continue
			if not String(SimWorld.Network13.Links13.route(w, a.cell, c).error).is_empty():
				continue
			var id := w.spawn_building(U.ENTRANCE, fid, c, true)
			if id >= 0:
				return w.entities[id]
	return {}


## Cells at Manhattan distance d from `origin`, sorted by y then x.
static func _ring(origin: Vector2i, d: int) -> Array:
	var out: Array = []
	for dy in range(-d, d + 1):
		var dx := d - absi(dy)
		out.append(origin + Vector2i(-dx, dy))
		if dx != 0:
			out.append(origin + Vector2i(dx, dy))
	return out


static func _three_floors(w: SimWorld, entrance: Dictionary) -> void:
	U.open_first_floor(w, entrance)
	var floors: Array = entrance.understrike_floors
	while floors.size() < 3:
		var depth := floors.size() + 1
		floors.append(U._new_floor(w, entrance, depth, U.rock_at(w, entrance.cell, depth)))
	U._track(w, entrance)


## Network13.tick, after trips: while armed, the first trip seen in its link is let through; the cave-in lands in any
## other trip's link once that trip is CAVE_IN_PERCENT of the way along from its start end (A18: "done" only when cut says "").
static func tick(w: SimWorld) -> void:
	var net: Dictionary = w.sys_state.network13
	var p: Dictionary = net.practice
	if p.has("s2"):
		_tick_s2(w, net, p.s2)
	if String(p.cave_in) != "armed":
		return
	var ids: Array = net.trips.keys()
	ids.sort()
	for id in ids:
		var trip: Dictionary = net.trips[id]
		if String(trip.phase) != "in_link":
			continue
		if int(p.first) < 0:
			p.first = int(id)
			continue
		if int(id) == int(p.first):
			continue
		var link: Dictionary = net.links.get(_link_of(trip), {})
		if link.is_empty():
			continue
		var length := int(link.length)
		var from_a := int(trip.portal) == int(link.a)
		var gone := int(trip.pos) if from_a else length * 1000 - int(trip.pos)
		if gone * 100 < length * 1000 * CAVE_IN_PERCENT:
			continue
		var run := length * CAVE_IN_AT / 100
		var at := run if from_a else length - run
		if SimWorld.Network13.Links13.cut(w, int(link.id), "cave_in", at).is_empty():
			p.cave_in = "done"
		return


## A53: a freight carrier loads kneeling on the portal floor, so the scripted raid is armed only once its goods are going aboard (the work stage of
## the load) or are aboard: the cut lands SABOTAGE_TICKS later, with the carrier in the link and still short of the raid cell (A51a).
static func _loaded_and_driving(trip: Dictionary) -> bool:
	if trip.has("kneel"):
		return String(trip.kneel.op) == "load" and String(trip.kneel.stage) in ["work", "rise"]
	return not bool(trip.get("load13", false))


static func _link_of(trip: Dictionary) -> int:
	var r: Array = trip.route
	return int(r[int(trip.leg)]) if int(trip.leg) < r.size() else -1


# ---------------------------------------------------------------- slice 2 (practice13_s2, D1)
## Slice 1's two bunkers plus: the link between them already bored and open (unlined); Bunker 1 with B4 dug and a small
## Storage on it (B1 is G12's small Workshop), the Dray carrier parked on its B2, 600 fuel / 400 ore / 200 ammo asked
## of its Storage; Bunker 2 with a small Storage on B2 and four vehicles at 40 % hp (two on B2, two on B3). The slice 1
## cave-in is switched off (the raid is this practice's trouble on the link). State: practice.s2 (raid script).
static func _slice2(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> void:
	w.credit(fid, S2_START, "network13_practice")
	var floors_a: Array = a.understrike_floors
	floors_a.append(U._new_floor(w, a, floors_a.size() + 1, U.rock_at(w, a.cell, floors_a.size() + 1)))
	floors_a[3].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	U.park_practice_vehicle(w, a, floors_a[1], CARRIER)
	U._track(w, a)
	var floors_b: Array = b.understrike_floors
	floors_b[1].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	for i in S2_DAMAGED.size():
		var floor: Dictionary = floors_b[1 + i / 2]
		var unit := U.park_practice_vehicle(w, b, floor, String(S2_DAMAGED[i]))
		if not unit.is_empty():
			unit.hp = float(unit.max_hp) * S2_HP_PERCENT / 100.0
	_open_link(w, fid, a, b)
	for key in ["fuel", "ore", "ammo"]:
		SimWorld.Stock13.put(w, a, key, int(S2_STOCK[key]))
	var p: Dictionary = w.sys_state.network13.practice
	p.cave_in = "done"
	p.s2 = {"raid": "armed", "ids": [], "at": -1, "home": [0, 0], "cell": [0, 0]}


## The link from Bunker 1's portal to Bunker 2's, as a finished bore leaves it: open, unlined, full hp, no bore record.
static func _open_link(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> void:
	var net: Dictionary = w.sys_state.network13
	var pa := -1
	var pb := -1
	var ids: Array = net.portals.keys()
	ids.sort()
	for id in ids:
		if int(net.portals[id].bunker) == int(a.id):
			pa = int(id)
		elif int(net.portals[id].bunker) == int(b.id):
			pb = int(id)
	if pa < 0 or pb < 0:
		return
	var link: Dictionary = SimWorld.Network13.Links13._new_link(w, a, pa, pb)
	link.erase("bore")
	link.state = "open"


## The scripted raid (Q21), called from tick(): when the first carrier trip is assigned to a link, four Machine scouts appear at the
## map edge nearest the link's middle and attack-move over it. The raiders' own rules do the rest (Raids13: they hear the passing
## carrier, three of them within 6 tiles for SABOTAGE_TICKS cut the link). Once the link is cut they stay RAID_STAY ticks, walk back
## to where they came from and are removed, so the owner can reopen the link (play list step 3). Nothing here uses the world random.
static func _tick_s2(w: SimWorld, net: Dictionary, s2: Dictionary) -> void:
	match String(s2.raid):
		"armed":
			var ids: Array = net.trips.keys()
			ids.sort()
			for id in ids:
				var trip: Dictionary = net.trips[id]
				if String(trip.get("kind", "")) == "carrier" and String(trip.phase) in RAID_ARM_PHASES and net.links.has(_link_of(trip)) and _loaded_and_driving(trip):
					_spawn_raiders(w, net, s2, trip)
					return
		"sent":
			_raid_step(w, net, s2)
		"leaving":
			_leave_step(w, s2)


static func _machine(w: SimWorld) -> int:
	var ids: Array = w.factions.keys()
	ids.sort()
	for fid in ids:
		if String(w.factions[fid].get("faction_def", "")) == "machine":
			return int(fid)
	return -1


static func _spawn_raiders(w: SimWorld, net: Dictionary, s2: Dictionary, trip: Dictionary) -> void:
	var link: Dictionary = net.links.get(_link_of(trip), {})
	var raider := _machine(w)
	if link.is_empty() or raider < 0:
		s2.raid = "done"   # no Machine side in this match: no raid, nothing to wait for
		return
	var route: Array = link.route
	var mid: Vector2i = route[route.size() / 2]
	var def := Content.role(String(w.factions[raider].faction_def), "infantry")
	var edge := Vector2i(-1, -1)
	var ids: Array = []
	for c in _approach_cells(w, _edge_cell(w, mid), mid):   # the first standing place from which a scout can walk to the middle
		var id := w.spawn_unit(def, raider, Vector2(c) + Vector2(0.5, 0.5))
		if Movement.can_reach(w, w.entities[id], Vector2(mid) + Vector2(0.5, 0.5)):
			edge = c
			ids.append(id)
			break
		w.entities.erase(id)
		w.cache.erase("sim_index")
	if edge.x < 0:
		s2.raid = "done"   # nowhere to come from: no raid
		return
	for i in range(1, RAID_UNITS):
		ids.append(w.spawn_unit(def, raider, Vector2(edge) + Vector2(0.5 + 0.7 * (i % 2), 0.5 + 0.7 * (i / 2))))
	s2.ids = ids
	s2.at = w.tick
	s2.home = [edge.x, edge.y]
	s2.cell = [mid.x, mid.y]
	s2.raid = "sent"
	# A51a: the sim hears a link only once a carrier is in it, and a cut lands SABOTAGE_TICKS after that, behind a carrier that is
	# in the link for about as long. The scripted scouts therefore know the link from the start (Raids13's own mark), are sent
	# the moment the trip is assigned, and are round its middle before the carrier gets there: the cut lands ahead of it.
	SimWorld.Network13.Raids13._mark_seen(w, raider, int(link.id))
	_order(w, raider, ids, "move", mid)   # a plain move: an attack-move stops to fight the first base it passes


## The walkable cell on a map edge nearest `cell`, walked in toward it until a foot unit can stand there, and at least
## RAID_CLEAR tiles from every bunker entrance (a party that close would raid the bunker's floor, which is not this script's job).
## Edges are tried nearest first (ties: left, right, top, bottom); the nearest edge cell is the fallback.
static func _edge_cell(w: SimWorld, cell: Vector2i) -> Vector2i:
	var edges := [[cell.x, Vector2i(2, cell.y)], [int(w.map.w) - 1 - cell.x, Vector2i(int(w.map.w) - 3, cell.y)],
		[cell.y, Vector2i(cell.x, 2)], [int(w.map.h) - 1 - cell.y, Vector2i(cell.x, int(w.map.h) - 3)]]
	edges.sort_custom(func(p, q): return int(p[0]) < int(q[0]))   # stable for ties is not promised: break them by the edge cell
	var first := Vector2i(-1, -1)
	for e in edges:
		var edge := e[1] as Vector2i
		var step := (Vector2(cell) - Vector2(edge)).normalized()
		for i in 40:
			var c := Vector2i((Vector2(edge) + step * float(i)).round())
			if not (w.in_bounds(c) and Terrain.passable(w.terrain_at(c), "foot")):
				continue
			if first.x < 0:
				first = c
			if _clear_of_bunkers(w, c):
				return c
			break
	return first if first.x >= 0 else (edges[0][1] as Vector2i)


## From the edge cell, in toward `mid` until it is RAID_REACH tiles away: a party that starts any further off would reach the
## link after the carrier has passed, and an unheard link is never found (Raids13, D12). The party still comes in from the edge side.
static func _approach_cells(w: SimWorld, edge: Vector2i, mid: Vector2i) -> Array:
	var span := Vector2(mid - edge)
	var aim := Vector2i((Vector2(mid) - span.normalized() * RAID_REACH).round()) if span.length() > RAID_REACH else edge
	var found: Array = []   # [distance squared, y, x] so the sort is total
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var c := aim + Vector2i(dx, dy)
			if w.in_bounds(c) and Terrain.passable(w.terrain_at(c), "foot") and _clear_of_bunkers(w, c):
				found.append([dx * dx + dy * dy, c.y, c.x])
	found.sort()
	var out: Array = found.map(func(f): return Vector2i(int(f[2]), int(f[1])))
	out.append(edge)
	return out


static func _clear_of_bunkers(w: SimWorld, c: Vector2i) -> bool:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	for id in ids:
		var at: Vector2i = w.entities[int(id)].cell
		if Vector2(at - c).length() < RAID_CLEAR:
			return false
	return true


static func _order(w: SimWorld, fid: int, ids: Array, type: String, to: Vector2i) -> void:
	Movement.apply_command(w, {"type": type, "issuer": fid, "unit_ids": ids.duplicate(), "target": Vector2(to) + Vector2(0.5, 0.5)})


static func _alive(w: SimWorld, ids: Array) -> Array:
	return ids.filter(func(id): return w.entities.has(int(id)))


static func _raid_step(w: SimWorld, net: Dictionary, s2: Dictionary) -> void:
	var alive := _alive(w, s2.ids)
	s2.ids = alive
	var link: Dictionary = net.links.get(_link_at(net, Vector2i(int(s2.cell[0]), int(s2.cell[1]))), {})
	var cut := not link.is_empty() and String(link.state) != "open"
	if alive.is_empty():
		s2.raid = "done"
		return
	if cut and int(s2.get("cut", -1)) < 0:
		s2.cut = w.tick
	var stay := int(s2.get("cut", -1)) >= 0 and w.tick - int(s2.cut) >= RAID_STAY
	if stay or w.tick - int(s2.at) >= RAID_GIVE_UP:
		s2.raid = "leaving"
		s2.left = w.tick
		_order(w, int(w.entities[int(alive[0])].owner), alive, "move", Vector2i(int(s2.home[0]), int(s2.home[1])))
		return
	if w.tick % 40 == 0:   # the Machine's own thinking may give them other orders: bring idle ones back to the link
		var idle: Array = alive.filter(func(id): return String(w.entities[int(id)].order.get("type", "")) == "idle")
		if not idle.is_empty() and not cut:
			_order(w, int(w.entities[int(alive[0])].owner), idle, "move", Vector2i(int(s2.cell[0]), int(s2.cell[1])))


static func _leave_step(w: SimWorld, s2: Dictionary) -> void:
	var alive := _alive(w, s2.ids)
	var home := Vector2(int(s2.home[0]), int(s2.home[1])) + Vector2(0.5, 0.5)
	var timed_out := w.tick - int(s2.left) >= RAID_HOME_LIMIT
	var astray: Array = alive.filter(func(id): return _target_of(w, int(id)).distance_to(home) > 1.0)
	if not astray.is_empty():   # the Machine's own thinking sends idle units to its base, past the bunkers: put them back on the way home
		_order(w, int(w.entities[int(alive[0])].owner), astray, "move", Vector2i(int(s2.home[0]), int(s2.home[1])))
	for id in alive:
		if timed_out or Vector2(w.entities[int(id)].pos).distance_to(home) <= 3.0:
			w.entities.erase(int(id))   # they leave the map (no kill, no loot, no event)
	if not alive.is_empty():
		w.cache.erase("sim_index")
	s2.ids = _alive(w, s2.ids)
	if (s2.ids as Array).is_empty():
		s2.raid = "done"


static func _target_of(w: SimWorld, id: int) -> Vector2:
	var order: Dictionary = w.entities[id].order
	return Vector2(order.get("target", Vector2(-99, -99)))


## The link that holds the route cell `cell` (the middle cell the raiders were sent to).
static func _link_at(net: Dictionary, cell: Vector2i) -> int:
	var ids: Array = net.links.keys()
	ids.sort()
	for id in ids:
		if (net.links[id].route as Array).has(cell):
			return int(id)
	return -1
