extends RefCounted
## G13 PLAY-06: the slice 6 practice match (cfg.practice13_s6 on top of practice13 and finds13; docs/g13/SLICE6_PLAY.md). Bunker 1 is practice13's bunker A by
## the headquarters. Bunker 2 is the research bunker: nine floors, B1 empty for the main lab with its add-on strip, and the other eight in an order the rock decides:
##   two empty floors, one with a quartz vein and one with an ancient site behind the hall wall, a small Workshop, the portal floor of the open link to Bunker 1,
##   a full Storage, a Barracks with two squads, two Power rooms. Heaps of spoil lie on three floors, a Counter-Nanite facility stands on the surface.
## NO FIND IS PUT THERE BY HAND: the match rolls them (Finds13.roll_all). The practice only looks for a bunker place whose own rolls hold both (Finds13.peek).
## The scripted party (state: network13.practice.s6): the Machine side holds its base (ai_controller asks quiet) until the player's first find is proved. Then four
## scouts walk from the map edge to Bunker 2's door, holding their fire; the raid on B1, where the lab stands, is the game's own. When it is over they go home, and
## from then on the Machine plays as in any match. A party lost on the way is sent again, TRIES times in all. No random source.

const U = preload("res://sim/systems/understrike11.gd")
const P = preload("res://sim/systems/practice13.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Construction = preload("res://sim/systems/construction.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "s6"
# Every number is PROVISIONAL, set against practice13's and practice13_s4's own.
const START := {"credits": 15000, "ore": 4000, "timber": 3000, "salvage": 1000}   # on top of practice13.START
const SUPPLY := 200                               # as practice13_s8
const FLOORS := 9
const WANT := ["quartz_vein", "cut_stone"]       # what two floors of Bunker 2 must hold
const ROLES := ["portal", "workshop", "storage", "barracks", "power", "power"]   # the other floors from B2 down
const HEAPS := 2                                 # floors with spoil still lying on them
const WORKERS := 40                              # adults on top of the founding crew, as Life13.PRACTICE_EXTRA: every post is manned
const SOLDIERS := 8                              # two squads of four
const FACILITY := "a_cn_facility"
const FIRST_PROJECT := "g7_counter_nanite"       # what the packages need: all it asks for is researched, itself it is not: the main lab's first project
const RESEND := 600                              # ticks until a lost party is replaced (practice13_s4)
const TRIES := 3
const DOOR := 3.0                                # tiles from the entrance they gather at (G12 counts raiders within 6)
const FAR := 24                                  # tiles they walk at least, so that they are seen coming
const STORM_LIMIT := 3000                        # ticks they try to reach it


static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("practice13_s6", false)) and SimWorld.Finds13.on(w)


# ---------------------------------------------------------------- the place
## practice13._bunker_b: true when the rock below `cell` holds what this practice shows: nothing behind B1, a quartz vein and an ancient site below it, no more rare ones.
static func holds(w: SimWorld, cell: Vector2i) -> bool:
	var kinds: Array = range(1, FLOORS + 1).map(func(depth): return SimWorld.Finds13.peek(w, cell, depth))
	return kinds[0] == "" and WANT.all(func(k): return kinds.has(k)) and kinds.filter(func(k): return k != "" and C6.rare(k)).size() == 1


# ---------------------------------------------------------------- the setup
## new_match, after practice13.setup and its two bunkers.
static func setup(w: SimWorld) -> void:
	var net: Dictionary = w.sys_state.network13
	var ids: Array = net.bunkers.keys()
	ids.sort()
	if not on(w) or not net.has("practice") or ids.size() < 2:
		return
	var a: Dictionary = w.entities[ids[0]]
	var b: Dictionary = w.entities[ids[1]]
	var fid := int(b.owner)
	net.practice.cave_in = "done"   # slice 1's scripted cave-in is not part of this practice
	w.credit(fid, START, "network13_practice")
	w.factions[fid].pop_cap_floor = maxi(int(w.factions[fid].get("pop_cap_floor", 0)), SUPPLY)   # else the garrisons alone stop every workshop
	_research(w, fid, FIRST_PROJECT)
	_floors(w, b)
	P._open_link(w, fid, a, b)
	_people(w, b)
	_facility(w, fid, b)
	U._track(w, b)
	net.practice[KEY] = {"raid": "armed", "ids": [], "at": 0, "tries": 0, "side": fid, "b": int(b.id)}


## Everything this project asks for, and what that asks for, is done.
static func _research(w: SimWorld, fid: int, id: String) -> void:
	var done: Array = w.factions[fid].research.done
	for need in SimWorld.Lab13.PData.project(id).get("requires_research", []):
		if not done.has(String(need)):
			_research(w, fid, String(need))
			done.append(String(need))


static func _floors(w: SimWorld, b: Dictionary) -> void:
	var floors: Array = b.understrike_floors
	while floors.size() < FLOORS:
		floors.append(U._new_floor(w, b, floors.size() + 1, U.rock_at(w, b.cell, floors.size() + 1)))
	var left := WANT.duplicate()
	var roles := ROLES.duplicate()
	var heaps := HEAPS
	for i in range(1, FLOORS):
		var kind: String = SimWorld.Finds13.peek(w, b.cell, i + 1)
		if left.has(kind):
			left.erase(kind)   # the find's own floor stays empty
			continue
		var role: String = "" if roles.is_empty() else roles.pop_front()
		match role:
			"":
				pass
			"portal":
				SimWorld.Network13.Links13.build_portal_now(w, b, floors[i], P.PORTAL_X)
				floors[i].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}   # three in all: two leave the second refinery dark
			"storage":
				floors[i].room = {"id": w._new_id(), "type": role, "remaining_ticks": 0, "full13": role}
			_:
				floors[i].room = {"id": w._new_id(), "type": role, "remaining_ticks": 0}
				if role == "barracks":
					_soldiers(w, b, floors[i])
	for floor in floors:   # once the Storage stands: without one the rock goes up the lift
		if heaps > 0 and not floor.has("room") and floor != floors[0]:
			SimWorld.Spoil13.made(w, b, int(floor.id), C6.SPOIL_FLOOR)
			heaps -= 1


static func _soldiers(w: SimWorld, b: Dictionary, floor: Dictionary) -> void:
	U.quarter_squad(w, b, range(SOLDIERS).map(func(_i): return w.spawn_unit("rifleman", int(b.owner), b.pos)))
	for unit in b.understrike_infantry:
		unit.understrike_floor_id = int(floor.id)


## The founding crew, as People13 would make it on the first tick, and enough adults for every post of this practice.
static func _people(w: SimWorld, b: Dictionary) -> void:
	var People13 = SimWorld.People13
	SimWorld.Life13.of(w, b)
	var rec: Dictionary = People13._found(b)
	w.sys_state[People13.KEY][int(b.id)] = rec
	People13.Xeno.place_arrive(rec, "adult", "idle", WORKERS)
	People13.assign(w, b, rec)
	People13._house(b, rec)


## The surface facility that takes the lab's packages: the legal place nearest Bunker 2 on the side of the headquarters.
static func _facility(w: SimWorld, fid: int, b: Dictionary) -> void:
	var taken := Practice12._taken(w)
	var size := int(Content.building(FACILITY).get("size", 2))
	var hq: Dictionary = w.buildings_of(fid, Content.role(String(w.factions[fid].faction_def), "hq"))[0]
	for c in Practice12._cells_by_distance(w, hq.cell + Vector2i(4, 4)):
		if Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP) and w.spawn_building(FACILITY, fid, c, true) >= 0:
			return


# ---------------------------------------------------------------- the party
## AiController.think: true while the Machine side of this practice holds its base: until the party has come and gone.
static func quiet(w: SimWorld) -> bool:
	return String(w.sys_state.get("network13", {}).get("practice", {}).get(KEY, {}).get("raid", "done")) != "done"


## practice13.tick.
static func tick(w: SimWorld, s6: Dictionary) -> void:
	if String(s6.raid) == "done":
		return
	var ids := P._alive(w, s6.ids)
	if not (s6.ids as Array).is_empty() and ids.is_empty():
		s6.at = w.tick
		s6.raid = "lost" if int(s6.tries) < TRIES and String(s6.raid) == "storm" else "done"
	s6.ids = ids
	match String(s6.raid):
		"armed":
			if w.tick % C6.SCAN_TICKS == 0 and _proved(w, int(s6.side)):
				_send(w, s6)
		"lost":
			if w.tick - int(s6.at) >= RESEND:
				_send(w, s6)
		"storm":
			_at_the_door(w, s6, ids)
		"inside":
			_while_it_runs(w, s6, ids)
		"leave":
			P._leave_step(w, s6)


## The player's first full study is done.
static func _proved(w: SimWorld, fid: int) -> bool:
	var finds: Dictionary = w.sys_state.finds13.finds
	return finds.keys().any(func(id): return int(finds[id].identity.get(fid, 0)) == 2)


static func _door(b: Dictionary) -> Vector2:
	return Vector2(b.cell) + Vector2.ONE * float(b.get("size", 3)) / 2.0


## Four scouts on the unseen map edge cell nearest Bunker 2, but FAR from it, whose way there passes no other bunker; none when there is no such cell.
static func _send(w: SimWorld, s6: Dictionary) -> void:
	var raider := P._machine(w)
	var b: Dictionary = w.entities.get(int(s6.b), {})
	s6.raid = "done"
	s6.tries = int(s6.tries) + 1
	if raider < 0 or b.is_empty():
		return
	var edges: Array = P._edges(w, int(s6.side), b.cell)
	var far := edges.filter(func(c): return Vector2(c).distance_to(Vector2(b.cell)) >= FAR)
	for edge in far + edges:   # near ones only when no far one has a way
		if not _way(w, edge, b):
			continue
		s6.merge({"home": [edge.x, edge.y], "spot": [edge.x, edge.y], "cell": [b.cell.x, b.cell.y], "raid": "storm", "at": w.tick, "ids": []}, true)
		var def := Content.role(String(w.factions[raider].faction_def), "infantry")
		for n in P.RAID_UNITS:
			s6.ids.append(w.spawn_unit(def, raider, P._spawn_pos(edge, n)))
		s6.all = s6.ids.duplicate()
		return


## True when a scout's walk from the edge cell ends at the door and keeps RAID_PASS from every other bunker.
static func _way(w: SimWorld, edge: Vector2i, b: Dictionary) -> bool:
	var door := _door(b)
	var points: Array = P._walk_points(w, Vector2(edge) + Vector2(0.5, 0.5), door)
	if points.size() < 2 or (points.back() as Vector2).distance_to(door) > DOOR + 1.0:
		return false
	var others: Array = P._raid_marks(w).filter(func(m): return m.distance_to(b.pos) > 1.0)
	for k in range(1, points.size()):
		for m in others:
			if Geometry2D.get_closest_point_to_segment(m, points[k - 1], points[k]).distance_to(m) < P.RAID_PASS:
				return false
	return true


static func _raided(b: Dictionary) -> bool:
	return b.get("understrike_floors", []).any(func(floor): return floor.has("raid") or floor.has("occupied_by"))


## On to the door until the raid on a floor runs; home when they cannot get there.
static func _at_the_door(w: SimWorld, s6: Dictionary, ids: Array) -> void:
	var b: Dictionary = w.entities.get(int(s6.b), {})
	if b.is_empty() or _raided(b) or w.tick - int(s6.at) > STORM_LIMIT:
		s6.raid = "inside"
		s6.at = w.tick
		return
	P._hold_fire(w, s6, ids)
	if w.tick % 20 != 0:
		return
	var mid := _door(b)
	for id in ids:
		var unit: Dictionary = w.entities[int(id)]
		if P._still(unit) and (unit.pos as Vector2).distance_to(mid) > DOOR + 1.0:
			P._order_at(w, P._machine(w), [id], "move", mid + ((unit.pos as Vector2) - mid).normalized() * DOOR)


## They stay at the door while the raid runs or the floor is held, then go home.
static func _while_it_runs(w: SimWorld, s6: Dictionary, ids: Array) -> void:
	P._hold_fire(w, s6, ids)
	if _raided(w.entities.get(int(s6.b), {})) and w.tick - int(s6.at) <= STORM_LIMIT:
		return
	s6.raid = "leave"
	s6.left = w.tick
