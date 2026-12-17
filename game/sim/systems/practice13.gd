extends RefCounted
## G13 NET-04: the slice 1 practice match, built from the match config (cfg.practice13) so a recorded match replays.
## Two Modern Human bunkers far apart and not linked, a portal at each, the Leviathan parked on A's B3, the resources and
## power to connect them, and one scripted cave-in on the SECOND trip (state: sys_state.network13.practice, C3).

const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")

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


static func _link_of(trip: Dictionary) -> int:
	var r: Array = trip.route
	return int(r[int(trip.leg)]) if int(trip.leg) < r.size() else -1
