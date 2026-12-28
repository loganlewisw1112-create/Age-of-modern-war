extends RefCounted
## G13 PLAY-04: the slice 4 practice match (cfg.practice13_s4 on top of practice13 and rail13; docs/g13/SLICE4_PLAY.md). Three Modern Human bunkers on rail:
##   Bunker 1  practice13's bunker A by the HQ (Workshop B1, barracks B2, the Leviathan on B3), a Storage on B4 and the hub on B5: the lines to Bunkers 2 and 3
##             meet here. Its station is on B1 and holds a train of an engine, a freight car and a vehicle car.
##   Bunker 2  practice13's bunker B: a full Security + command floor on B1, soldiers and two fighting vehicles on B2 (with the station), a Storage on B3.
##   Bunker 3  far from the enemy, a station on B1 and a Storage on B2. No Machine unit is sent near it: the Machine does not know it.
## The scripted party (state: network13.practice.s4). Once a train first sets out with goods, four Machine scouts walk from the map edge to the line between
## Bunkers 1 and 2 and wait there, holding their fire, as slice 2's party does (its places, walks and stance). From here on the game's own rules act: they find
## the line only by a train that passes under them, raid it and cut it. STAY ticks after the cut they walk to Bunker 2's entrance, and the raid on its floor 1 is
## again the game's own. When it is over the scouts left alive go home and leave the map, as slice 2's do. A party lost on the way is sent again, TRIES times in
## all. No random source.

const U = preload("res://sim/systems/understrike11.gd")
const P = preload("res://sim/systems/practice13.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Construction = preload("res://sim/systems/construction.gd")

const KEY := "s4"
# Every number is PROVISIONAL, set against practice13's own.
const START := {"credits": 20000, "ore": 4000, "timber": 2000, "fuel": 1000, "ammo": 400}
const STOCK := {"ore": 400, "fuel": 400, "ammo": 200}   # in Bunker 1's Storage (a small one holds 400 of each)
const TRAIN := ["engine", "freight", "vehicle"]
const FORCE := ["ifv", "ifv"]                    # on Bunker 2's B2: the reaction force takes two vehicles
const SOLDIERS := 8                              # soldiers beside them: two squads of four
const RAIL_PORTAL_X := 3                        # column of a portal that shares its floor with the station (a line is served from its own floor)
const APART := 24                                # tiles between Bunker 3 and the other two (practice13 MIN_APART 30 between the first two)
const STAY := 400                                # ticks from the cut to the walk on (practice13 RAID_STAY)
const RESEND := 600                              # ticks until a lost party is replaced
const TRIES := 3
const DOOR := 3.0                                # tiles from the entrance they gather at (G12 counts raiders within 6)
const STORM_LIMIT := 3000                        # ticks they try to reach it


static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("practice13_s4", false)) and SimWorld.Network13.Rail13.on(w)


# ---------------------------------------------------------------- the setup
## practice13.setup, after its two bunkers stand.
static func setup(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> void:
	var Rail13 = SimWorld.Network13.Rail13
	w.credit(fid, START, "network13_practice")
	var fa: Array = a.understrike_floors
	while fa.size() < 5:
		fa.append(U._new_floor(w, a, fa.size() + 1, U.rock_at(w, a.cell, fa.size() + 1)))
	_room(w, fa[3], "storage")
	Rail13.build_hub_now(w, a, fa[4])
	Rail13.build_station_now(w, a, fa[0])
	var fb: Array = b.understrike_floors
	SimWorld.Network13.Command13.build_now(w, b)
	_room(w, fb[1], "barracks")
	_room(w, fb[2], "storage")
	var pb: int = SimWorld.Network13.Links13.build_portal_now(w, b, fb[1], RAIL_PORTAL_X)
	Rail13.build_station_now(w, b, fb[1])
	for def in FORCE:
		U.park_practice_vehicle(w, b, fb[1], def)
	_soldiers(w, b, fb[1])
	_line(w, a, _portal_of(w, a), pb)
	var c := _bunker_c(w, fid, a, b)
	if not c.is_empty():
		P._three_floors(w, c)
		var fc: Array = c.understrike_floors
		_room(w, fc[1], "storage")
		var pc: int = SimWorld.Network13.Links13.build_portal_now(w, c, fc[0], RAIL_PORTAL_X)
		Rail13.build_station_now(w, c, fc[0])
		_line(w, a, SimWorld.Network13.Links13.build_portal_now(w, a, fa[1], P.PORTAL_X), pc)
	if Rail13.state(w).stations.has(int(a.id)):
		Rail13.Trains13.add(w, Rail13.state(w).stations[int(a.id)], TRAIN)
	for e in [a, b, c]:
		if not e.is_empty():
			U._track(w, e)
	for key in ["ore", "fuel", "ammo"]:
		SimWorld.Stock13.put(w, a, key, int(STOCK[key]))
	var p: Dictionary = w.sys_state.network13.practice
	p.cave_in = "done"
	p[KEY] = {"raid": "armed", "ids": [], "at": 0, "tries": 0, "side": fid, "a": int(a.id), "b": int(b.id), "c": int(c.get("id", -1))}


static func _room(w: SimWorld, floor: Dictionary, type: String) -> void:
	floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}


static func _soldiers(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	U.quarter_squad(w, entrance, range(SOLDIERS).map(func(_i): return w.spawn_unit("rifleman", int(entrance.owner), entrance.pos)))
	for unit in entrance.understrike_infantry:
		unit.understrike_floor_id = int(floor.id)


static func _portal_of(w: SimWorld, entrance: Dictionary) -> int:
	var portals: Dictionary = w.sys_state.network13.portals
	for id in SimWorld.Network13._sorted(portals):
		if int(portals[id].bunker) == int(entrance.id) and int(portals[id].link) < 0:
			return int(id)
	return -1


## An open, unlined link with whole track in it, as the bore and the track gang leave it.
static func _line(w: SimWorld, a: Dictionary, pa: int, pb: int) -> void:
	if pa < 0 or pb < 0:
		return
	var link: Dictionary = SimWorld.Network13.Links13._new_link(w, a, pa, pb)
	link.erase("bore")
	link.state = "open"
	SimWorld.Network13.Rail13._lay(w, int(link.id), int(a.id), "rail")
	var track: Dictionary = SimWorld.Network13.Rail13.state(w).tracks[int(link.id)]
	track.done = int(link.length)
	track.laying = false


## Bunker 3: the nearest legal place at least APART from both others whose line to Bunker 1 is clean, and farther from every enemy building than both.
static func _bunker_c(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> Dictionary:
	var taken := Practice12._taken(w)
	var size := int(Content.building(U.ENTRANCE).get("size", 3))
	var others: Array = []
	for e in w.entities.values():
		if String(e.get("kind", "")) == "building" and int(e.owner) != fid and int(e.owner) >= 0:
			others.append(e.cell)
	var gap := func(c: Vector2i) -> int: return others.reduce(func(best, o): return mini(best, absi(o.x - c.x) + absi(o.y - c.y)), 1 << 20)
	var need: int = maxi(P.ENEMY_GAP, maxi(gap.call(a.cell), gap.call(b.cell)))
	for safe in [need, P.ENEMY_GAP]:
		for d in range(APART, P.MAX_APART + 1):
			for c in P._ring(a.cell, d):
				if not w.in_bounds(c) or not w.in_bounds(c + Vector2i(size, size)) or absi(c.x - b.cell.x) + absi(c.y - b.cell.y) < APART or int(gap.call(c)) < int(safe):
					continue
				if not Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP) or not Construction.placement_error(w, fid, U.ENTRANCE, c).is_empty():
					continue
				if not String(SimWorld.Network13.Links13.route(w, a.cell, c).error).is_empty():
					continue
				var id := w.spawn_building(U.ENTRANCE, fid, c, true)
				if id >= 0:
					return w.entities[id]
	return {}


# ---------------------------------------------------------------- the party
## practice13.tick.
static func tick(w: SimWorld, s4: Dictionary) -> void:
	if String(s4.raid) == "done":
		return
	var ids := P._alive(w, s4.ids)
	if not (s4.ids as Array).is_empty() and ids.is_empty():
		s4.ids = []
		s4.at = w.tick
		s4.raid = "lost" if int(s4.tries) < TRIES and not String(s4.raid) in ["inside", "leave"] else "done"
	s4.ids = ids
	match String(s4.raid):
		"armed":
			if _train_out(w):
				_send(w, s4)
		"lost":
			if w.tick - int(s4.at) >= RESEND:
				_send(w, s4)
		"sent":
			_at_the_line(w, s4, ids)
		"storm":
			_at_the_door(w, s4, ids)
		"inside":
			_while_it_runs(w, s4, ids)
		"leave":
			P._leave_step(w, s4)


static func _train_out(w: SimWorld) -> bool:
	var trains: Dictionary = SimWorld.Network13.Rail13.state(w).trains
	return trains.values().any(func(t): return int(t.lk) >= 0 and not SimWorld.Network13.Rail13.Trains13.goods_of(t).is_empty())


static func _link(w: SimWorld, s4: Dictionary) -> Dictionary:
	for link in w.sys_state.network13.links.values():
		var ends: Array = SimWorld.Network13.Rail13._ends(w, link)
		if ends.has(int(s4.a)) and ends.has(int(s4.b)):
			return link
	return {}


## Four scouts on the map edge, unseen, with a way to their places by the line; none when no place fits.
static func _send(w: SimWorld, s4: Dictionary) -> void:
	var raider := P._machine(w)
	var link := _link(w, s4)
	s4.raid = "done"
	s4.tries = int(s4.tries) + 1
	if raider < 0 or link.is_empty():
		return
	var route: Array = link.route
	var mid := (route.size() - 1) * P.RAID_CUT_AT / 100
	for d in 2 * route.size() + 1:   # practice13._plan: the cell nearest 60 % of the way with room for the party
		var i := mid + (d + 1) / 2 * (1 if d % 2 == 0 else -1)
		if i <= P.RAID_REACH or i >= route.size() - P.RAID_REACH:
			continue
		var places := P._places(w, int(s4.side), route, i)
		var slots: Array = [] if places.is_empty() else P._slots(w, int(s4.side), route, i, places[1])
		if slots.is_empty() or not P._slots_clear(w, route[i], places[2], places[1], slots):
			continue
		s4.merge({"cell": [route[i].x, route[i].y], "home": [places[0].x, places[0].y], "spot": [places[1].x, places[1].y], "bend": [places[2].x, places[2].y],
			"slots": slots, "raid": "sent", "at": w.tick, "bent": [], "ids": []}, true)
		s4.erase("cut")
		var def := Content.role(String(w.factions[raider].faction_def), "infantry")
		for n in P.RAID_UNITS:
			s4.ids.append(w.spawn_unit(def, raider, P._spawn_pos(places[0], n)))
		s4.all = s4.ids.duplicate()
		return


## Scouts walk by the bend to their places and wait on hold-fire. The raid and the cut are Raids13's and Attacks13's.
static func _at_the_line(w: SimWorld, s4: Dictionary, ids: Array) -> void:
	P._hold_fire(w, s4, ids)
	var raider := P._machine(w)
	if w.tick % 20 == 0:
		for id in ids:
			var to: Vector2 = P._slot_pos(s4, (s4.all as Array).find(id))
			if not (s4.bent as Array).has(id):
				var bend := Vector2(P._bend_of(s4)) + Vector2(0.5, 0.5)
				if P._past(w, int(id), bend):
					s4.bent.append(id)
				else:
					to = bend
			var unit: Dictionary = w.entities[int(id)]
			if P._still(unit) and (unit.pos as Vector2).distance_to(to) > P.SLOT_SNAP:
				P._order_at(w, raider, [id], "move", to)
	var link := _link(w, s4)
	var track: Dictionary = SimWorld.Network13.Rail13.state(w).tracks.get(int(link.get("id", -1)), {})
	if not s4.has("cut") and SimWorld.Network13.Raids13.seen(w, raider, int(link.get("id", -1))) \
			and (String(link.state) != "open" or not (track.get("cut", []) as Array).is_empty()):
		s4.cut = w.tick
	if s4.has("cut") and w.tick - int(s4.cut) >= STAY:
		s4.raid = "storm"
		s4.at = w.tick


static func _raided(b: Dictionary) -> bool:
	return b.get("understrike_floors", []).any(func(floor): return floor.has("raid") or floor.has("occupied_by"))


## On to Bunker 2's entrance until the raid on a floor of it runs; home when they cannot get there.
static func _at_the_door(w: SimWorld, s4: Dictionary, ids: Array) -> void:
	var b: Dictionary = w.entities.get(int(s4.b), {})
	if _raided(b) or b.is_empty() or w.tick - int(s4.at) > STORM_LIMIT:
		s4.raid = "inside"
		s4.at = w.tick
		return
	P._hold_fire(w, s4, ids)
	if w.tick % 20 != 0:
		return
	var mid := Vector2(b.cell) + Vector2.ONE * float(b.get("size", 3)) / 2.0
	for id in ids:
		var unit: Dictionary = w.entities[int(id)]
		if P._still(unit) and (unit.pos as Vector2).distance_to(mid) > DOOR + 1.0:
			P._order_at(w, P._machine(w), [id], "move", mid + ((unit.pos as Vector2) - mid).normalized() * DOOR)


## They stay at the door while the raid runs or the floor is held, then go home.
static func _while_it_runs(w: SimWorld, s4: Dictionary, ids: Array) -> void:
	P._hold_fire(w, s4, ids)
	if _raided(w.entities.get(int(s4.b), {})) and w.tick - int(s4.at) <= STORM_LIMIT:
		return
	s4.raid = "leave"
	s4.left = w.tick
