extends RefCounted
## G13 NET-04: the slice 1 practice match, built from the match config (cfg.practice13) so a recorded match replays.
## Two Modern Human bunkers far apart and not linked, a portal at each, the Leviathan parked on A's B3, the resources and
## power to connect them, and one scripted cave-in on the SECOND trip (state: sys_state.network13.practice, C3).

const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Terrain = preload("res://sim/terrain.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const S6 = preload("res://sim/systems/practice13_s6.gd")
const S7 = preload("res://sim/systems/practice13_s7.gd")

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
const RAID_CLEAR := 9          # tiles the party's places keep from every bunker entrance (G12 floor raids start at 6)
const RAID_PASS := 7           # tiles the party's walks in and out keep from every place a G12 floor raid is counted from (6, A55e)
const RAID_CUT_AT := 60        # percent of the link, from the carrier's start end, where the party stands and cuts it (A55)
const RAID_REACH := 4          # tiles from that cut cell the party stands (Raids13 counts raiders within 6 of a link cell)
const RAID_SEEN_NEAR := 9.0    # tiles from the link within which the party may first come into the player's sight on its walk in
const RAID_BEND_SPAN := 12     # tiles round the cut cell a walk in may bend at (every second cell), to keep clear of a bunker in its way
const RAID_BEND_EDGES := 12    # the nearest edge cells for which bent walks are tried
const RAID_EDGE := 2         # cells in from the map border the party comes from and goes back to
const RAID_WALK_SLACK := 60    # ticks of slack on the walk in: the party waits at its place rather than come late
const SLOT_STEP := 0.25        # tiles between the candidate places of the scouts round the cut cell
const SLOT_SPAN := 22          # candidate places up to this many steps from the cut cell's middle (5.5 tiles: Raids13 counts within 6)
const SLOT_MARGIN := 0.3       # tiles a scout's place is nearer the cut cell than any other route cell
const SLOT_GAP := 1.0          # tiles between two scouts' places (a scout crawler's body is 0.9 across)
const SLOT_SNAP := 1.0         # tiles from its place within which an idle scout is settled on it
const SLOT_SAFE := 0.6         # tiles beyond the scouts' gun reach that every place keeps from the player's buildings
const RAID_ARM_PHASES := ["to_portal", "at_portal"]   # a carrier trip on its way to its own portal floor, to load there and drive into the link
const RAID_STAY := 400         # ticks the raiders stay after the link is cut, then they walk back out
const RAID_GIVE_UP := 3000     # ticks after the spawn at which they leave even if no raid began
const RAID_SPOT_NEAR := 1.5   # tiles from the spot at which a leaving scout turns for the edge (the steering stops bodies short of a shared goal)
const RAID_HOME_LIMIT := 1200  # ticks a retreat may take before they are removed where they stand (a stuck party only)
const RAID_STANCE := "hold_fire"   # B-169: G12's hold-fire order (SquadAI): a scout on it returns fire only and never picks a target itself
const RAID_CREW_TRIES := 8     # B-169: bent walks tried for one that keeps out of the scouts' gun reach of the player's unarmed units
const RAID_ANSWER_TICKS := 60  # B-205 (A57b): ticks after its last hit on a scout that the party may fire back at an unarmed unit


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
		if not S6.on(w) and not S7.on(w):   # slice 6 keeps B1 free for its lab, slice 7 for its Workshop: the portal lies deeper
			SimWorld.Network13.Links13.build_portal_now(w, b, b.understrike_floors[0], PORTAL_X)
	w.sys_state.network13["practice"] = {"cave_in": "armed", "first": -1}
	if bool(w.cfg.get("practice13_s2", false)) and not b.is_empty():
		_slice2(w, fid, a, b)
	if not b.is_empty() and preload("res://sim/systems/practice13_s4.gd").on(w):
		preload("res://sim/systems/practice13_s4.gd").setup(w, fid, a, b)   # slice 4 PLAY-04
	if not b.is_empty() and S7.on(w):
		S7.setup(w, fid, a, b)   # slice 7 PLAY-07
	if bool(w.cfg.get("practice13_s5", false)):
		preload("res://sim/systems/air_practice13.gd").setup(w, fid, a)   # slice 5: the air wing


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
			if S6.on(w) and not S6.holds(w, c):
				continue
			if S7.on(w) and not S7.holds(w, c, taken):   # slice 7: free ground for its template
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
	if p.has("s4"):
		preload("res://sim/systems/practice13_s4.gd").tick(w, p.s4)
	if p.has("s7"):
		S7.tick(w, p.s7)
	if p.has("s5"):
		preload("res://sim/systems/air_practice13.gd").tick(w, p.s5)   # slice 5: the Machine's flights
	if p.has("s6"):
		S6.tick(w, p.s6)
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


## B-153: the scripted raid is for a carrier that takes goods through the link: one that loads on its own portal floor first (load13)
## or already has goods aboard. An empty carrier passing a link on its way to a source is never raided.
static func _carries_goods(w: SimWorld, trip: Dictionary) -> bool:
	var T = SimWorld.Network13.Trips13
	return bool(trip.get("load13", false)) or trip.has("kneel") and String(trip.kneel.op) == "load" \
		or not (T.goods_of(T.carrier_unit(w, trip)) as Dictionary).is_empty()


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
	p.s2 = {"raid": "armed", "ids": [], "at": -1, "home": [0, 0], "cell": [0, 0], "spot": [0, 0], "trip": -1, "lead": 0, "side": fid}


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


## The scripted raid (Q21, A55), called from tick(). The first carrier trip that takes goods into a link is picked and the party's
## places are worked out: the cut cell RAID_CUT_AT percent of the way along from the carrier's start end, the map-edge cell out of the
## player's sight nearest it, and the place by the cut cell nearest that edge. While the carrier is on its way, no party exists. When
## the carrier's real state (its drive to the portal eye, kneel, load and rise) says it drives into the link soon enough, four Machine
## scouts appear on the edge cell, unseen, and walk to their place. Once there, and once the carrier is `lead` ticks short of the link,
## they find the link (Raids13's own mark); the raiders' rules do the rest: the raid starts on the link's next scan and the cut lands
## SABOTAGE_TICKS later, ahead of the carrier inside the link, which is held and turns back. RAID_STAY ticks after the cut they walk
## back to the edge and each one is removed once the player cannot see it. Nothing here uses the world random.
static func _tick_s2(w: SimWorld, net: Dictionary, s2: Dictionary) -> void:
	_old_keys(w, s2)
	match String(s2.raid):
		"armed":
			var ids: Array = net.trips.keys()
			ids.sort()
			for id in ids:
				var trip: Dictionary = net.trips[id]
				if (s2.get("skip", []) as Array).has(int(id)):   # A55d: let through, too late for the party
					continue
				if String(trip.get("kind", "")) == "carrier" and String(trip.phase) in RAID_ARM_PHASES and net.links.has(_link_of(trip)) and _carries_goods(w, trip):
					_plan(w, net, s2, trip)
					return
		"waiting":
			_wait_step(w, net, s2)
		"sent":
			_raid_step(w, net, s2)
		"leaving":
			_leave_step(w, s2)


## B-168 (A57a): a save from an earlier build of this branch holds fewer s2 keys. Every key setup() writes gets its default; a plan
## made by an older build is made again; a party sent by a build that kept no party record (all) walks home the way it came, and each
## scout is removed once out of the player's sight. A state this build wrote is left as it is (it has every key).
static func _old_keys(w: SimWorld, s2: Dictionary) -> void:
	var cell: Array = s2.get("cell", [0, 0])
	var defaults := {"raid": "done", "ids": [], "at": w.tick, "home": cell, "cell": cell, "spot": cell, "trip": -1, "lead": 0, "side": _human_a(w)}
	for key in defaults:
		if not s2.has(key):
			s2[key] = (defaults[key] as Array).duplicate() if defaults[key] is Array else defaults[key]
	match String(s2.raid):
		"waiting":
			if not s2.has("index"):
				s2.raid = "armed"
		"sent":
			if not s2.has("all"):
				s2.raid = "leaving"
				s2.left = w.tick
				s2.via = (s2.ids as Array).duplicate()   # straight home: an older party walked in on the straight line from its edge
		"leaving":
			if not s2.has("left"):
				s2.left = w.tick
			if not s2.has("via"):
				s2.via = (s2.ids as Array).duplicate()


static func _machine(w: SimWorld) -> int:
	var ids: Array = w.factions.keys()
	ids.sort()
	for fid in ids:
		if String(w.factions[fid].get("faction_def", "")) == "machine":
			return int(fid)
	return -1


## The party's places for this trip (nothing is spawned yet): cell = the cut cell, home = the edge cell, spot = where they stand.
## lead = ticks before the carrier drives into the link at which the party finds it: the cut then lands SABOTAGE_TICKS (plus half a
## scan) later, with the carrier half way from the link mouth to LOOT_CELLS + 1 short of the nearest cell the raiders may cut, at its own speed.
static func _plan(w: SimWorld, net: Dictionary, s2: Dictionary, trip: Dictionary) -> void:
	var link: Dictionary = net.links[_link_of(trip)]
	var route: Array = link.route
	var side := int(trip.owner)
	var first := (route.size() - 1) * RAID_CUT_AT / 100
	var run := -1
	var at := -1
	var places: Array = []
	var slots: Array = []
	for d in 2 * route.size() + 1:   # first, first - 1, first + 1, ...: the cell nearest RAID_CUT_AT with room for the party (map only; the
		# whole route is tried: from Bunker 2 the only room is 40% along, by Bunker 1's base)
		var r := first + (d + 1) / 2 * (1 if d % 2 == 0 else -1)
		if _machine(w) < 0 or r <= RAID_REACH + int(SimWorld.Network13.Raids13.LOOT_CELLS) + 1 or r >= route.size() - 1:
			continue
		var i := r if int(trip.portal) == int(link.a) else route.size() - 1 - r
		var p := _places(w, side, route, i)
		var s := [] if p.is_empty() else _slots(w, side, route, i, p[1])
		if not s.is_empty() and _slots_clear(w, route[i], p[2], p[1], s):
			run = r
			at = i
			places = p
			slots = s
			break
	if run < 0:
		s2.raid = "done"   # no Machine side in this match or nowhere to come from: no raid, nothing to wait for
		return
	var cut: Vector2i = route[at]
	var R = SimWorld.Network13.Raids13
	var gap: int = (run - RAID_REACH - int(R.LOOT_CELLS) - 1) * 1000 / 2   # milli-cells: half way from the link mouth to LOOT_CELLS + 1 short of the party's reach
	s2.trip = int(trip.id)
	s2.side = side
	s2.cell = [cut.x, cut.y]
	s2.home = [places[0].x, places[0].y]
	s2.spot = [places[1].x, places[1].y]
	s2.bend = [places[2].x, places[2].y]
	s2.index = at
	s2.slots = slots
	s2.lead = int(R.SABOTAGE_TICKS) + int(R.RAID_SCAN_TICKS) / 2 - gap / maxi(1, int(trip.step))
	# A55d: ticks the cut may land after the planned moment with the carrier still a cell short of the raiders' reach (LOOT_CELLS of the cut)
	s2.late = ((run - int(R.LOOT_CELLS) - 1) * 1000 - gap) / maxi(1, int(trip.step))
	s2.raid = "waiting"


## B-155 (keep 300 cut at cell 0): Raids13 puts the raid on the route cell nearest the most raiders (ties: the lower index), so four
## scouts spread over four cells tie with any one Machine unit near another cell, and the cut lands there. So each scout gets its own
## place, [i, j] SLOT_STEP tiles from the cut cell's middle, SLOT_GAP apart (the steering keeps bodies apart), out of its gun's reach
## of every building of side (B-156: a scout in reach fires on it, and the player gets a base alert). RAIDERS of them stand nearer
## the cut cell than any other route cell by SLOT_MARGIN tiles (the surest first, ties: nearest the spot); the last one stands where
## it may, nearest the spot. [] when there is no room for RAIDERS round this cell.
static func _slots(w: SimWorld, side: int, route: Array, at: int, spot: Vector2i) -> Array:
	var mid := Vector2(route[at]) + Vector2(0.5, 0.5)
	var aim := Vector2(spot) + Vector2(0.5, 0.5)
	var safe := _gun_range(w) + SLOT_SAFE
	var sure: Array = []
	var any: Array = []
	for j in range(-SLOT_SPAN, SLOT_SPAN + 1):
		for i in range(-SLOT_SPAN, SLOT_SPAN + 1):
			var p := mid + Vector2(i, j) * SLOT_STEP
			var c := Vector2i(p.floor())
			if p.distance_to(mid) > SLOT_SPAN * SLOT_STEP or not (w.in_bounds(c) and Terrain.passable(w.terrain_at(c), "foot")) or _clearance(w, side, p) < safe:
				continue
			var m := _margin(route, at, p)
			var near := int(round(p.distance_squared_to(aim) * 1000.0))
			any.append([near, j, i])
			if m >= SLOT_MARGIN:
				sure.append([-int(round(m * 20.0)), near, j, i])
	sure.sort()
	any.sort()
	var out: Array = []
	for start in sure.size():   # from the surest place first; the room can be a thin wedge, so when a first pick leaves no room for
		out = []                # RAIDERS (seen from Bunker 2, where the spot is another), the next place in the same order starts it
		for n in sure.size():
			var k: Array = sure[(start + n) % sure.size()]
			if out.size() < int(SimWorld.Network13.Raids13.RAIDERS) and _apart(out, int(k[3]), int(k[2])):
				out.append([int(k[3]), int(k[2])])
		if out.size() >= int(SimWorld.Network13.Raids13.RAIDERS):
			break
	if out.size() < int(SimWorld.Network13.Raids13.RAIDERS):
		return []
	for k in any:
		if out.size() < RAID_UNITS and _apart(out, int(k[2]), int(k[1])):
			out.append([int(k[2]), int(k[1])])
	return out


## Each scout's walk from the edge cell to its place, and from its place to the spot on the way out, is clear (A55e).
static func _slots_clear(w: SimWorld, cut: Vector2i, home: Vector2i, spot: Vector2i, slots: Array) -> bool:
	var h := Vector2(home) + Vector2(0.5, 0.5)
	var s := Vector2(spot) + Vector2(0.5, 0.5)
	for k in slots:
		var at := Vector2(cut) + Vector2(0.5, 0.5) + Vector2(int(k[0]), int(k[1])) * SLOT_STEP
		if not (_path_clear(w, h, at) and _path_clear(w, at, s)):
			return false
	return true


static func _apart(slots: Array, i: int, j: int) -> bool:
	return slots.all(func(s): return (Vector2(int(s[0]), int(s[1])) - Vector2(i, j)).length() * SLOT_STEP >= SLOT_GAP)


## Tiles from p to the nearest building footprint of side.
static func _clearance(w: SimWorld, side: int, p: Vector2) -> float:
	var best := 999.0
	for b in w.buildings_of(side, ""):
		var lo := Vector2(b.cell)
		var hi := lo + Vector2.ONE * float(b.get("size", 1))
		best = minf(best, p.distance_to(Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))))
	return best


## The reach of the party's scouts' gun (tiles).
static func _gun_range(w: SimWorld) -> float:
	var def := Content.unit(Content.role(String(w.factions[_machine(w)].faction_def), "infantry"))
	return float(Content.weapon(String(def.get("weapon", ""))).get("range", 0.0))


## How much nearer point p is to route cell `at`'s middle than to any other route cell's (tiles; negative when another is nearer).
static func _margin(route: Array, at: int, p: Vector2) -> float:
	var own := p.distance_to(Vector2(route[at]) + Vector2(0.5, 0.5))
	var best := 99.0
	for i in route.size():
		if i != at:
			best = minf(best, p.distance_to(Vector2(route[i]) + Vector2(0.5, 0.5)) - own)
	return best


## The place of scout number n of the party (tile coordinates).
static func _slot_pos(s2: Dictionary, n: int) -> Vector2:
	var cell := Vector2(int(s2.cell[0]), int(s2.cell[1])) + Vector2(0.5, 0.5)
	var slots: Array = s2.get("slots", [])
	if slots.is_empty():
		return Vector2(int(s2.spot[0]), int(s2.spot[1])) + Vector2(0.5, 0.5)
	var s: Array = slots[n % slots.size()]
	return cell + Vector2(int(s[0]), int(s[1])) * SLOT_STEP


## The route cell Raids13 would raid now from side fid's units ([index, raiders there, most raiders at any other cell]), counted as
## Raids13._forces counts them: each unit within its range once, at its nearest route cell that the side sees (ties: the lower index).
static func _raid_cell_now(w: SimWorld, link: Dictionary, fid: int) -> Array:
	var R = SimWorld.Network13.Raids13
	var route: Array = link.route
	var per := {}
	for unit in R._candidates(w).get(fid, []):
		var p := Vector2(unit.pos)
		var best := -1
		var dist: float = R.RANGE_SQ
		for i in route.size():
			var at := Vector2(route[i]) + Vector2(0.5, 0.5)
			var d := p.distance_squared_to(at)
			if d <= dist and (best < 0 or d < dist) and w.is_visible(fid, at):
				best = i
				dist = d
		if best >= 0:
			per[best] = int(per.get(best, 0)) + 1
	if per.is_empty():
		return [-1, 0, 0]
	var main: int = R._main_cell(per)
	var other := 0
	for i in per:
		if int(i) != main:
			other = maxi(other, int(per[i]))
	return [main, int(per[main]), other]


## [edge, spot, bend]: the edge cells out of side's sight, nearest the cut cell first; for each, the free place within RAID_REACH of the cut
## cell nearest it with a walk from the edge (straight, or bent at `bend`) that stays RAID_PASS from every bunker. [] when there is none.
static func _places(w: SimWorld, side: int, route: Array, at: int) -> Array:
	var cut: Vector2i = route[at]
	var crews := _crews(w, side)
	var spots: Array = []
	for dy in range(-RAID_REACH, RAID_REACH + 1):
		for dx in range(-RAID_REACH, RAID_REACH + 1):
			var c := cut + Vector2i(dx, dy)
			if dx * dx + dy * dy <= RAID_REACH * RAID_REACH and _standing(w, c) and absi(_nearest(route, c) - at) <= 2 and _off_base(w, side, c):
				spots.append(c)
	var n_edge := 0
	for edge in _edges(w, side, cut):
		var keyed: Array = []
		for c in spots:
			keyed.append([(c - edge).length_squared(), c.y, c.x])
		keyed.sort()
		for k in keyed:
			var c := Vector2i(int(k[2]), int(k[1]))
			var bend := _bend(w, side, route, at, edge, c, n_edge < RAID_BEND_EDGES, crews)
			if bend.x >= 0:
				return [edge, c, bend]
		n_edge += 1
	return []


## The cell the walk between the edge cell and the spot bends at (the edge cell itself: a straight walk), so that it is clear both ways
## (A55e) and the party first comes into sight near the link (A55); (-1, -1) when there is none. Bends are tried only when `bends`.
## B-169: where it can, the walk keeps out of the scouts' gun reach of the player's unarmed units (`crews`, _crew_far): a straight walk
## that passes them is taken only when none of the first RAID_CREW_TRIES bends that keep clear of them is clear itself.
static func _bend(w: SimWorld, side: int, route: Array, at: int, edge: Vector2i, spot: Vector2i, bends: bool, crews: Array) -> Vector2i:
	var e := Vector2(edge) + Vector2(0.5, 0.5)
	var s := Vector2(spot) + Vector2(0.5, 0.5)
	var straight := _walk_clear(w, edge, spot) and _seen_near(w, side, route, _walk_points(w, e, s))
	if straight and (not bends or _crew_far(w, crews, s, _walk_points(w, e, s))):
		return edge
	if not bends:
		return Vector2i(-1, -1)
	var cut: Vector2i = route[at]
	var keyed: Array = []
	for dy in range(-RAID_BEND_SPAN, RAID_BEND_SPAN + 1, 2):
		for dx in range(-RAID_BEND_SPAN, RAID_BEND_SPAN + 1, 2):
			var c := cut + Vector2i(dx, dy)
			var m := Vector2(c) + Vector2(0.5, 0.5)
			if _standing(w, c) and _line_far(w, [e, m, s]) and _seen_near(w, side, route, [e, m, s]):   # cheap: the straight legs first
				keyed.append([int(round((e.distance_to(m) + m.distance_to(s)) * 100.0)), c.y, c.x])
	keyed.sort()
	var clear := {}   # bend cell: its walk is clear both ways and first seen near the link
	var tries := 0
	for k in keyed:   # B-169: the shortest walks that keep clear of the crews first
		var c := Vector2i(int(k[2]), int(k[1]))
		var m := Vector2(c) + Vector2(0.5, 0.5)
		if tries >= RAID_CREW_TRIES:
			break
		if not _crew_far(w, crews, s, [e, m, s]):
			continue
		tries += 1
		clear[c] = _bend_clear(w, side, route, edge, c, spot)
		if clear[c] and _crew_far(w, crews, s, _walk_points(w, e, m) + _walk_points(w, m, s)):
			return c
	if straight:
		return edge
	for k in keyed:
		var c := Vector2i(int(k[2]), int(k[1]))
		if clear.get(c, _bend_clear(w, side, route, edge, c, spot)):
			return c
	return Vector2i(-1, -1)


## The walk from the edge cell bent at c to the spot is clear both ways (A55e) and first comes into side's sight near the link (A55).
static func _bend_clear(w: SimWorld, side: int, route: Array, edge: Vector2i, c: Vector2i, spot: Vector2i) -> bool:
	var e := Vector2(edge) + Vector2(0.5, 0.5)
	var m := Vector2(c) + Vector2(0.5, 0.5)
	var s := Vector2(spot) + Vector2(0.5, 0.5)
	return _walk_clear(w, edge, c) and _walk_clear(w, c, spot) and _seen_near(w, side, route, _walk_points(w, e, m) + _walk_points(w, m, s))


## B-169 (A57b): a unit that is not armed for a fight: no weapon, or a Work Crew (it builds or gathers; Combat lets it only return fire).
static func _unarmed(unit: Dictionary) -> bool:
	var def := Content.unit(String(unit.get("def", "")))
	return String(def.get("weapon", "")) == "" or bool(def.get("can_build", false)) or bool(def.get("can_gather", false))


## Where side's unarmed units on the surface stand now (ascending id).
static func _crews(w: SimWorld, side: int) -> Array:
	var out: Array = []
	for unit in SimWorld.SimIndex.of(w, "unit"):
		if int(unit.owner) == side and _unarmed(unit):
			out.append([int(unit.id), Vector2(unit.pos)])
	out.sort()
	return out.map(func(k): return k[1])


## Every point of the walk through `points` (sampled every half tile) more than RAID_REACH from the spot (the party must come that near
## the link) keeps SLOT_SAFE beyond the scouts' gun reach from every crew.
static func _crew_far(w: SimWorld, crews: Array, spot: Vector2, points: Array) -> bool:
	if crews.is_empty():
		return true
	var reach := float(RAID_REACH)
	var keep := _gun_range(w) + SLOT_SAFE
	for k in range(1, points.size()):
		var p0 := Vector2(points[k - 1])
		var p1 := Vector2(points[k])
		var n := int(ceil(p0.distance_to(p1) * 2.0))
		for i in n + 1:
			var p := p0.lerp(p1, float(i) / float(maxi(1, n)))
			if p.distance_to(spot) > reach and crews.any(func(c): return p.distance_to(c) < keep):
				return false
	return true



## Cells RAID_EDGE in from the map border that a scout can stand on, clear of the bunkers and out of side's sight, nearest `to` first.
static func _edges(w: SimWorld, side: int, to: Vector2i) -> Array:
	var mw := int(w.map.w)
	var mh := int(w.map.h)
	var found := {}
	for x in range(RAID_EDGE, mw - RAID_EDGE):
		for y in [RAID_EDGE, mh - 1 - RAID_EDGE]:
			found[Vector2i(x, y)] = true
	for y in range(RAID_EDGE, mh - RAID_EDGE):
		for x in [RAID_EDGE, mw - 1 - RAID_EDGE]:
			found[Vector2i(x, y)] = true
	var keyed: Array = []
	for c in found.keys():
		if _standing(w, c) and range(RAID_UNITS).all(func(n): return not w.is_visible(side, _spawn_pos(c, n))):   # every scout appears unseen
			keyed.append([(c - to).length_squared(), c.y, c.x])
	keyed.sort()
	return keyed.map(func(k): return Vector2i(int(k[2]), int(k[1])))


static func _standing(w: SimWorld, c: Vector2i) -> bool:
	return w.in_bounds(c) and Terrain.passable(w.terrain_at(c), "foot") and _clear_of_bunkers(w, c, RAID_CLEAR)


## RAID_PASS tiles from the middle of every building of side: a party that waits by the player's base fights it instead.
static func _off_base(w: SimWorld, side: int, c: Vector2i) -> bool:
	for b in w.buildings_of(side, ""):
		var mid := Vector2(b.cell) + Vector2.ONE * float(b.get("size", 1)) / 2.0
		if mid.distance_to(Vector2(c) + Vector2(0.5, 0.5)) < RAID_PASS:
			return false
	return true


## The route index nearest cell c (ties: the lower index).
static func _nearest(route: Array, c: Vector2i) -> int:
	var best := 0
	for i in route.size():
		if (route[i] - c).length_squared() < (route[best] - c).length_squared():
			best = i
	return best


## The walk in from the edge cell to the spot and the walk out from the spot back to it, each as a scout takes it, are clear (A55e).
static func _walk_clear(w: SimWorld, from: Vector2i, to: Vector2i) -> bool:
	var a := Vector2(from) + Vector2(0.5, 0.5)
	var b := Vector2(to) + Vector2(0.5, 0.5)
	return _line_far(w, [a, b]) and _path_clear(w, a, b) and _path_clear(w, b, a)


## A55e (s2-dbg10's walk out started a floor raid at t=760 on every keep): understrike11 _detect_raids counts a Machine unit within 6 tiles
## of a bunker's entrance (its middle, entrance.pos) or of a floor's surface exit, not of its corner cell. These are those places.
static func _raid_marks(w: SimWorld) -> Array:
	var out: Array = []
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	for id in ids:
		var e: Dictionary = w.entities.get(int(id), {})
		if e.is_empty():
			continue
		out.append(Vector2(e.pos))
		for floor in e.get("understrike_floors", []):
			if floor.has("surface_exit"):
				out.append(Vector2(floor.surface_exit) + Vector2(0.5, 0.5))
	return out


## The way a scout walks from a to b, as Movement.order_path takes it (a straight run when the line is clear, else the A* path), keeps RAID_PASS
## from every floor-raid place.
static func _path_clear(w: SimWorld, a: Vector2, b: Vector2) -> bool:
	return _line_far(w, _walk_points(w, a, b))


## The points of a scout's walk from a to b, as Movement.order_path takes it.
static func _walk_points(w: SimWorld, a: Vector2, b: Vector2) -> Array:
	var mc := String(Movement.udef(Content.role(String(w.factions[_machine(w)].faction_def), "infantry")).mc)
	if Movement._line_clear(w, mc, a, b):
		return [a, b]
	return [a] + Movement._compute(w, mc, Vector2i(a.floor()), Vector2i(b.floor()), b)


## A55: on the walk from a to b the party first comes into side's sight within RAID_SEEN_NEAR tiles of the link (or never), not out by the edge.
static func _seen_near(w: SimWorld, side: int, route: Array, points: Array) -> bool:
	for k in range(1, points.size()):
		var p0 := Vector2(points[k - 1])
		var p1 := Vector2(points[k])
		var n := int(ceil(p0.distance_to(p1) * 2.0))
		for i in n + 1:
			var p := p0.lerp(p1, float(i) / float(maxi(1, n)))
			if w.is_visible(side, p):
				return route.any(func(c): return p.distance_to(Vector2(c) + Vector2(0.5, 0.5)) <= RAID_SEEN_NEAR)
	return true


## Every point of the line through `points` (sampled every half tile) is RAID_PASS from every floor-raid place.
static func _line_far(w: SimWorld, points: Array) -> bool:
	var marks := _raid_marks(w)
	for k in range(1, points.size()):
		var p0 := Vector2(points[k - 1])
		var p1 := Vector2(points[k])
		var n := int(ceil(p0.distance_to(p1) * 2.0))
		for i in n + 1:
			var p := p0.lerp(p1, float(i) / float(maxi(1, n)))
			if marks.any(func(m): return p.distance_to(m) < RAID_PASS):
				return false
	return true


static func _clear_of_bunkers(w: SimWorld, c: Vector2i, clear: int) -> bool:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	for id in ids:
		var at: Vector2i = w.entities[int(id)].cell
		if Vector2(at - c).length() < clear:
			return false
	return true


## Ticks until the carrier trip drives into its link, from its real state: [ticks, known]. Known on its portal floor (the drive to the eye
## at its own speed, then kneel, load and rise) and while it kneels; before that (on its way to the portal floor) ticks is a lower bound.
static func _enter_in(w: SimWorld, trip: Dictionary) -> Array:
	var T = SimWorld.Network13.Trips13
	var rise := int(T.KNEEL_TICKS) + 1
	if String(trip.phase) in T.LINK_PHASES:
		return [0, true]
	if trip.has("kneel"):
		var k: Dictionary = trip.kneel
		var left := maxi(0, int(k.until) - w.tick)
		match String(k.stage):
			"kneel":
				return [left + int(T._stop_ticks(w, trip, "load")) + rise, true]
			"work":
				return [left + rise, true]
		return [left + 1, true]
	var work: int = int(T.KNEEL_TICKS) + int(T._stop_ticks(w, trip, "load")) + rise if bool(trip.get("load13", false)) else 1
	var entrance: Dictionary = T._portal_entrance(w, int(trip.portal))
	var unit := Floor11.find_unit(entrance, int(trip.unit_id)) if not entrance.is_empty() else {}
	if unit.is_empty() or int(Floor11.floor_of(entrance, unit).get("id", -1)) != int(T._portal_floor(w, int(trip.portal)).get("id", -2)):
		return [work, false]
	return [int(T.eye_ticks(w, trip, unit)) + work, true]   # B-219: along the way it was given (round a parked hull), not the straight line


## Ticks a scout takes from `from` to `to`, with half again for the way round.
static func _walk_ticks(w: SimWorld, from: Vector2i, to: Vector2i) -> int:
	var def := Content.unit(Content.role(String(w.factions[_machine(w)].faction_def), "infantry"))
	var speed := maxf(0.1, float(def.get("speed", 2.0)))
	return int(ceil(Vector2(to - from).length() * 1.5 * SimWorld.TICK_RATE / speed))


## No party yet: it is sent once the carrier is due in the link within lead + the walk + slack (a lower bound sends it early, never late).
## When the Machine already knows the link (its own units heard an earlier trip in it, as an empty carrier on its way from Bunker 1 to a
## load at Bunker 2), Raids13 starts the raid as soon as the party is round the link, not when it finds it: then it is sent at lead.
static func _wait_step(w: SimWorld, net: Dictionary, s2: Dictionary) -> void:
	var trip: Dictionary = net.trips.get(int(s2.trip), {})
	if trip.is_empty():
		s2.raid = "armed"   # the trip ended or was cancelled before the party set off: wait for the next one
		return
	var home := Vector2i(int(s2.home[0]), int(s2.home[1]))
	var spot := Vector2i(int(s2.spot[0]), int(s2.spot[1]))
	var known: bool = SimWorld.Network13.Raids13.seen(w, _machine(w), _link_of(trip))
	var enter := _enter_in(w, trip)
	if known and not bool(enter[1]):   # a known link is raided as soon as the party is round it: only a known entry time may send it
		return
	var bend := _bend_of(s2)
	var walk_in := _walk_ticks(w, home, bend) + _walk_ticks(w, bend, spot)
	if int(enter[0]) > int(s2.lead) + (0 if known else walk_in + RAID_WALK_SLACK):
		return
	if range(RAID_UNITS).any(func(n): return w.is_visible(int(s2.side), _spawn_pos(home, n))):   # the player has come to see that edge since: choose again
		var link: Dictionary = net.links.get(_link_of(trip), {})
		var places := [] if link.is_empty() else _places(w, int(s2.side), link.route, _nearest(link.route, Vector2i(int(s2.cell[0]), int(s2.cell[1]))))
		var slots := [] if places.is_empty() else _slots(w, int(s2.side), link.route, int(s2.index), places[1])
		if not slots.is_empty() and not _slots_clear(w, link.route[int(s2.index)], places[2], places[1], slots):
			slots = []
		if slots.is_empty():
			return
		home = places[0]
		spot = places[1]
		s2.home = [home.x, home.y]
		s2.spot = [spot.x, spot.y]
		s2.bend = [places[2].x, places[2].y]
		s2.slots = slots
		walk_in = _walk_ticks(w, home, places[2]) + _walk_ticks(w, places[2], spot)   # B-170: the new edge's walk is timed below
	# A55d (keep 1 from Bunker 2: loaded 127 ticks before the link, lead 190, the carrier was held in reach and destroyed): a party that
	# must still walk to its spot (link known or not) would cut it too late for this carrier, so this trip is let through and the raid waits for the next one.
	var walk := walk_in   # orch ruling (practice13.let_through): the party always walks to its spot, known link or not
	if bool(enter[1]) and int(s2.lead) + walk - int(enter[0]) > int(s2.get("late", 0)):
		var skip: Array = s2.get("skip", [])
		skip.append(int(trip.id))
		s2.skip = skip
		s2.raid = "armed"
		return
	_spawn_raiders(w, net, s2, home, spot)


static func _spawn_raiders(w: SimWorld, net: Dictionary, s2: Dictionary, home: Vector2i, spot: Vector2i) -> void:
	var raider := _machine(w)
	var def := Content.role(String(w.factions[raider].faction_def), "infantry")
	var first := w.spawn_unit(def, raider, _spawn_pos(home, 0))
	if first < 0 or not Movement.can_reach(w, w.entities[first], Vector2(spot) + Vector2(0.5, 0.5)):
		if first >= 0:
			w.entities.erase(first)
			w.cache.erase("sim_index")
		s2.raid = "done"   # no way from the edge to the link: no raid
		return
	var ids: Array = [first]
	for i in range(1, RAID_UNITS):
		ids.append(w.spawn_unit(def, raider, _spawn_pos(home, i)))
	s2.ids = ids
	s2.all = ids.duplicate()   # the party in spawn order: scout n keeps place n
	s2.at = w.tick
	s2.raid = "sent"
	s2.bent = []   # scouts past the bend of the walk in (at once when the walk is straight: the bend is the edge cell)
	for n in ids.size():   # a plain move: an attack-move stops to fight the first base it passes
		_order_at(w, raider, [ids[n]], "move", _slot_pos(s2, n) if _bend_of(s2) == home else Vector2(_bend_of(s2)) + Vector2(0.5, 0.5))


## The cell the party's walk bends at (the edge cell when it is straight; saves from before A55e have none).
static func _bend_of(s2: Dictionary) -> Vector2i:
	var b: Array = s2.get("bend", s2.home)
	return Vector2i(int(b[0]), int(b[1]))


## Scout id, ordered to bend (tile coordinates) and not yet past it: true once it is within RAID_SPOT_NEAR of it (or idle within twice that).
static func _past(w: SimWorld, id: int, bend: Vector2) -> bool:
	var unit: Dictionary = w.entities[id]
	var d := Vector2(unit.pos).distance_to(bend)
	return d <= RAID_SPOT_NEAR or _still(unit) and d <= 2.0 * RAID_SPOT_NEAR


## Standing without an order of its own: idle, or on the party's hold-fire order (B-169).
static func _still(unit: Dictionary) -> bool:
	return String(unit.order.get("type", "")) in ["idle", RAID_STANCE]


## Where scout n of the party appears on the edge cell `home` (a 2 x 2 block, 0.7 tiles apart).
static func _spawn_pos(home: Vector2i, n: int) -> Vector2:
	return Vector2(home) + Vector2(0.5 + 0.7 * (n % 2), 0.5 + 0.7 * (n / 2))


static func _order(w: SimWorld, fid: int, ids: Array, type: String, to: Vector2i) -> void:
	_order_at(w, fid, ids, type, Vector2(to) + Vector2(0.5, 0.5))


static func _order_at(w: SimWorld, fid: int, ids: Array, type: String, to: Vector2) -> void:
	Movement.apply_command(w, {"type": type, "issuer": fid, "unit_ids": ids.duplicate(), "target": to})


static func _alive(w: SimWorld, ids: Array) -> Array:
	return ids.filter(func(id): return w.entities.has(int(id)))


## On the way in and at their places. They find the link on its scan tick once the raid would be on the cut cell and the carrier is
## `lead` ticks short of the link (known), or is already in it, or is gone. B-170 (A57c): until the raid has begun, a party too late
## for this trip (A55d) does not cut it: it walks home, the trip is let through, and the raid waits for the next trip with goods.
static func _raid_step(w: SimWorld, net: Dictionary, s2: Dictionary) -> void:
	var alive := _alive(w, s2.ids)
	s2.ids = alive
	if alive.is_empty():
		s2.raid = "done"
		return
	_hold_fire(w, s2, alive)
	var raider := int(w.entities[int(alive[0])].owner)
	var link: Dictionary = net.links.get(_link_at(net, Vector2i(int(s2.cell[0]), int(s2.cell[1]))), {})
	var R = SimWorld.Network13.Raids13
	if not _begun(net, s2, link) and _too_late(w, net, s2):
		var skip: Array = s2.get("skip", [])
		skip.append(int(s2.trip))
		s2.skip = skip
		s2.again = true
		_leave(w, s2, alive, raider, true)
		return
	if not s2.has("seen") and not link.is_empty() and w.tick % int(R.RAID_SCAN_TICKS) == int(link.id) % int(R.RAID_SCAN_TICKS):
		var trip: Dictionary = net.trips.get(int(s2.trip), {})
		var due := trip.is_empty()
		if not due:
			var enter := _enter_in(w, trip)
			due = bool(enter[1]) and int(enter[0]) <= int(s2.lead)
		# B-155: found only on the link's own scan tick (Raids13 runs after this in the same tick, so the raid starts now on the cells
		# counted here) and only when the raid would be on the cut cell: RAIDERS of them nearest it, more than at any other cell.
		var now := _raid_cell_now(w, link, raider)
		if due and int(now[0]) == int(s2.get("index", -1)) and int(now[1]) >= int(R.RAIDERS) and int(now[1]) > int(now[2]):
			s2.seen = w.tick
			R._mark_seen(w, raider, int(link.id))
	var cut := not link.is_empty() and String(link.state) != "open"
	if cut and int(s2.get("cut", -1)) < 0:
		s2.cut = w.tick
	var stay := int(s2.get("cut", -1)) >= 0 and w.tick - int(s2.cut) >= RAID_STAY
	if stay or w.tick - int(s2.at) >= RAID_GIVE_UP:
		_leave(w, s2, alive, raider)
		return
	var ids: Array = s2.get("all", alive)
	var bend := _bend_of(s2)
	var bent: Array = s2.get("bent", ids)
	for n in ids.size():
		if not w.entities.has(int(ids[n])):
			continue
		if not bent.has(ids[n]) and bend != Vector2i(int(s2.home[0]), int(s2.home[1])):   # A55e: round the bunker in the way first
			var b := Vector2(bend) + Vector2(0.5, 0.5)
			if _past(w, int(ids[n]), b):
				bent.append(ids[n])
				s2.bent = bent
				_order_at(w, raider, [ids[n]], "move", _slot_pos(s2, n))
			elif w.tick % 10 == 0 and _astray(w, int(ids[n]), b):
				_order_at(w, raider, [ids[n]], "move", b)
			continue
		var at := _slot_pos(s2, n)
		var unit: Dictionary = w.entities[int(ids[n])]
		var near := Vector2(unit.pos).distance_to(at) <= SLOT_SNAP and Vector2(unit.pos) != at
		if near and (_still(unit) or _target_of(w, int(ids[n])).distance_to(at) <= 0.2):
			# arrived: settle on the place itself (the steering stops a body up to 0.7 tiles short of its goal), on hold fire before the
			# move ends (B-169: an idle scout picks the nearest target itself, a Work Crew too)
			unit.pos = at
			unit.order = {"type": RAID_STANCE}
			unit.target = -1
			Movement.stop_path(unit)
			SimWorld.HotState.touch(w, int(ids[n]))   # B-212: the native held steering re-reads the new pos, as a loaded world does
			w.cache.erase("sim_index")
		elif w.tick % 10 == 0 and _astray(w, int(ids[n]), at):   # the Machine's own thinking gives idle units other orders (to its base)
			_order_at(w, raider, [ids[n]], "move", at)


## Back out: RAID_STAY ticks after the cut or after RAID_GIVE_UP, from their places by way of the spot; or, too late for the trip (B-170),
## from where they are on the walk in: back to the bend (past it) or straight to the edge cell (not yet past it), clear of the link.
static func _leave(w: SimWorld, s2: Dictionary, alive: Array, raider: int, late := false) -> void:
	s2.raid = "leaving"
	s2.left = w.tick
	s2.via = []   # scouts back at the spot: from there they take the walk in's own way out, which keeps RAID_PASS from every bunker
	if late:
		var bent: Array = s2.get("bent", alive)
		s2.via = alive.duplicate()
		s2.out = alive.filter(func(id): return not bent.has(id))
		return
	_order(w, raider, alive, "move", Vector2i(int(s2.spot[0]), int(s2.spot[1])))



## The raid on the party's link has begun (found by the party or by the Machine's own units, or cut): from then on it runs as planned.
static func _begun(net: Dictionary, s2: Dictionary, link: Dictionary) -> bool:
	if link.is_empty() or s2.has("seen") or String(link.state) != "open":
		return true
	return (net.get("link_raids", {}) as Dictionary).has(int(link.id))


## B-170 (A57c): A55d after the party is sent: the trip is due in the link so soon that a cut found now would land with the carrier in
## the raiders' reach (lead - the ticks left > late, as _wait_step's let-through counts it). A trip that has ended is never too late.
static func _too_late(w: SimWorld, net: Dictionary, s2: Dictionary) -> bool:
	var trip: Dictionary = net.trips.get(int(s2.trip), {})
	if trip.is_empty():
		return false
	var enter := _enter_in(w, trip)
	return bool(enter[1]) and int(s2.lead) - int(enter[0]) > int(s2.get("late", 0))


## B-169 / B-205 / B-215 (A57b): the party never starts firing at an unarmed unit or a building of side; it may fire back at one that hit a scout in the last
## RAID_ANSWER_TICKS ticks. Run before Combat each tick. A scout left without an order, or on one that picks its own target (hold,
## attack_move: the Machine's own thinking), stands on RAID_STANCE (G12 hold fire: return fire only); an attack order on, a target or a
## last attacker that is an unarmed unit (or a building) which has not hit the party is dropped. The hits are kept by the tick they landed (`_hits`), so
## a crew hitting a scout earlier in Combat's pass (a lower id) and one hitting it later (a higher id) are both answered: Combat returns
## fire within the same 60 ticks of the hit, and the filter allows exactly those. Neither the id order nor the tick order decides it.
static func _hold_fire(w: SimWorld, s2: Dictionary, ids: Array) -> void:
	var side := int(s2.side)
	var hits := _hits(w, s2, ids)
	for id in ids:
		var unit: Dictionary = w.entities[int(id)]
		var order: Dictionary = unit.order
		var type := String(order.get("type", ""))
		if type in ["idle", "hold"]:
			unit.order = {"type": RAID_STANCE}
			unit.target = -1
		elif type == "attack" and not _may_shoot(w, hits, side, int(order.get("target_id", -1))):
			unit.order = {"type": RAID_STANCE}
			unit.target = -1
			Movement.stop_path(unit)   # no chase after it
		elif type == "attack_move":
			_order_at(w, int(unit.owner), [id], "move", Vector2(order.target))
		if not _may_shoot(w, hits, side, int(unit.get("last_attacker", -1))):
			unit.erase("last_attacker")
		if not _may_shoot(w, hits, side, int(unit.get("target", -1))):
			unit.target = -1


## B-205: s2.hit_by {unit id: tick of its last hit on a scout} for side's unarmed units, saved, pruned after RAID_ANSWER_TICKS (absent
## when empty: an old save has none). Each scout's own last hit (Damage: last_attacker, last_hit_tick) is added before Combat runs.
static func _hits(w: SimWorld, s2: Dictionary, ids: Array) -> Dictionary:
	var side := int(s2.side)
	var hits: Dictionary = s2.get("hit_by", {})
	for id in ids:
		var unit: Dictionary = w.entities[int(id)]
		var att := int(unit.get("last_attacker", -1))
		var at := int(unit.get("last_hit_tick", -100000))
		if w.tick - at <= RAID_ANSWER_TICKS and _shielded(w.entities.get(att, {}), side) and at > int(hits.get(att, -100000)):
			hits[att] = at
	var keys: Array = hits.keys()
	keys.sort()
	for key in keys:
		if w.tick - int(hits[key]) > RAID_ANSWER_TICKS or not w.entities.has(int(key)):
			hits.erase(key)
	if hits.is_empty():
		s2.erase("hit_by")
	else:
		s2.hit_by = hits
	return hits


## The party may shoot entity tid: anything but an unarmed unit or a building of side, or one of those that hit a scout in the last
## RAID_ANSWER_TICKS ticks. A57(c) (B-226): a building recorded in `hits` is answered however it fired, since a building that is not armed cannot make
## a hit (a turret, CIWS, or a `strike` block such as a_cruise_battery). The record is the gate; `_armed_building` is no gate on it.
static func _may_shoot(w: SimWorld, hits: Dictionary, side: int, tid: int) -> bool:
	var e: Dictionary = w.entities.get(tid, {})
	if not _shielded(e, side):
		return true
	return w.tick - int(hits.get(tid, -100000)) <= RAID_ANSWER_TICKS


## B-216 / B-226: a building is armed when something fires from it, by what Combat, the turret systems and Strikes read: Combat.stats gives it a
## weapon (a def.weapon tower), or it is a Turrets7 turret (the def's t7 block holds the weapon) or a Turrets71 turret (t71) or a Ciws7 mount, or its
## def has a `strike` block (Strikes._impact hits with the battery as shooter). A garrison building (a_fob) and a farm are not: their fire, if any,
## comes from units that are shielded on their own account. This names the fire sources; answering a hit is decided by the record in _may_shoot.
static func _armed_building(e: Dictionary) -> bool:
	var def := String(e.get("def", ""))
	return String(SimWorld.Combat.stats(e).weapon) != "" or SimWorld.Turrets7.is_turret(def) or SimWorld.Turrets71.is_t71(def) or SimWorld.Ciws7.is_mount(e) \
			or Content.building(def).has("strike")


## e is an unarmed unit or a building of side: what the party never starts firing at.
static func _shielded(e: Dictionary, side: int) -> bool:
	if e.is_empty() or int(e.get("owner", -1)) != side:
		return false
	return String(e.get("kind", "")) == "building" or (String(e.get("kind", "")) == "unit" and _unarmed(e))


## Back out to the edge the way they came: first to the spot, then on to the edge cell (B-155: a straight walk from a place beside the
## link to the edge can pass a bunker within the G12 floor-raid range and start a floor raid, A49b). Each scout is removed once the player
## cannot see it (or, stuck, after RAID_HOME_LIMIT).
static func _leave_step(w: SimWorld, s2: Dictionary) -> void:
	var alive := _alive(w, s2.ids)
	var home := Vector2(int(s2.home[0]), int(s2.home[1])) + Vector2(0.5, 0.5)
	var spot := Vector2(int(s2.spot[0]), int(s2.spot[1])) + Vector2(0.5, 0.5)
	var via: Array = s2.get("via", [])
	var bend := Vector2(_bend_of(s2)) + Vector2(0.5, 0.5)
	var out: Array = s2.get("out", [])   # past the bend on the way out (A55e: the walk in's own way, round the bunker in the way)
	var timed_out := w.tick - int(s2.left) >= RAID_HOME_LIMIT
	var away: Dictionary = s2.get("away", {})
	var owner := int(w.entities[int(alive[0])].owner) if not alive.is_empty() else -1
	_hold_fire(w, s2, alive)
	for id in alive:
		var unit: Dictionary = w.entities[int(id)]
		if not via.has(id) and _past(w, int(id), spot):
			via.append(id)
		if via.has(id) and not out.has(id) and (bend == home or _past(w, int(id), bend)):
			out.append(id)
		var goal := home if out.has(id) else (bend if via.has(id) else spot)
		if out.has(id):
			goal = _away(w, s2, away, int(id), goal)
		if _target_of(w, int(id)).distance_to(goal) > 1.0:   # the Machine's own thinking sends idle units to its base, past the bunkers
			_order_at(w, owner, [id], "move", goal)
	s2.via = via
	s2.out = out
	if not away.is_empty():
		s2.away = away
	for id in alive:
		if timed_out or not w.is_visible(int(s2.get("side", 0)), Vector2(w.entities[int(id)].pos)):
			if timed_out:
				s2.stuck = int(s2.get("stuck", 0)) + 1
			w.entities.erase(int(id))   # they leave the map (no kill, no loot, no event)
	if not alive.is_empty():
		w.cache.erase("sim_index")
	s2.ids = _alive(w, s2.ids)
	if (s2.ids as Array).is_empty():
		s2.raid = "done"
		if bool(s2.get("again", false)):   # B-170: gave up a trip it came too late for: the raid waits for the next trip with goods
			for key in ["all", "bent", "seen", "cut", "left", "via", "out", "again"]:
				s2.erase(key)
			s2.raid = "armed"

## B-168: the edge cell a scout on its way out walks to: `home`, or, once it stands there in the player's sight (a unit of the player has
## followed the party out: the edge was chosen out of sight), the nearest edge cell out of sight from where it stands, kept in `away`.
static func _away(w: SimWorld, s2: Dictionary, away: Dictionary, id: int, home: Vector2) -> Vector2:
	var unit: Dictionary = w.entities[id]
	var goal: Vector2 = Vector2(int(away[id][0]), int(away[id][1])) + Vector2(0.5, 0.5) if away.has(id) else home
	var side := int(s2.get("side", 0))
	if w.tick % 10 == 0 and Vector2(unit.pos).distance_to(goal) <= 2.0 * RAID_SPOT_NEAR and w.is_visible(side, Vector2(unit.pos)):
		var edges := _edges(w, side, Vector2i(Vector2(unit.pos).floor()))
		if not edges.is_empty():
			away[id] = [edges[0].x, edges[0].y]
			goal = Vector2(edges[0]) + Vector2(0.5, 0.5)
	return goal


## Not on its way to `at` (another order, or idle away from it: half a tile, so it stays nearest the cut cell).

static func _astray(w: SimWorld, id: int, at: Vector2) -> bool:
	var unit: Dictionary = w.entities[id]
	if _still(unit):
		return Vector2(unit.pos).distance_to(at) > 0.5

	return _target_of(w, id).distance_to(at) > 0.2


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
