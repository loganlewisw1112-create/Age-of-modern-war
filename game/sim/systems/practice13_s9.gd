extends RefCounted
## G13 PLAY-09: the slice 9 practice match (cfg.practice13_s9 on top of practice13, maglev13 and grid13; docs/g13/SLICE9_PLAY.md). Ten Modern Human bunkers at Stage 10:
##   Bunker 1   practice13's bunker by the headquarters, dug to all 15 floors: Workshop, barracks, the Leviathan's floor, the seven air floors, power, a Storage and, deepest,
##              a maglev terminal with every module. An Anvil Drop Facility and a Juggernaut stand above it.
##   Bunker 2   practice13's second bunker: two full trains, one for each track. Its first train sets out by itself with a load in every car.
##   Bunker 4   people and workshops, no Power room: it lives on what its neighbours send through its one line. The Machine has found that line.
##   Bunker 5   far away; Bunker 3: close by, with a train and two Wyverns; both on maglev from Bunker 1.   Bunkers 2, 6 and 9 and Bunkers 5, 7 and 8 are two rings.
##   Bunker 10  still on rail, its deepest floor dug and empty: here the player builds a terminal, takes the rail up and lays the maglev.
## The Machine holds its base all match long. Two things happen by themselves (state: network13.practice.s9): from CUT_AT on four of its scouts walk to the line of Bunker 4,
## and raid it by the game's own rules (practice13_s4's party: a lost one is sent again, TRIES in all; is there no way for them, the line is cut without them); and once
## that line is cold again for SUB_AFTER ticks, a short circuit wrecks the substation of Bunker 3. No random source. What found no room is listed in s9.missing.

const U = preload("res://sim/systems/understrike11.gd")
const P = preload("res://sim/systems/practice13.gd")
const S4 = preload("res://sim/systems/practice13_s4.gd")
const S8 = preload("res://sim/systems/practice13_s8.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Construction = preload("res://sim/systems/construction.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")

const KEY := "s9"
# Every number is PROVISIONAL, set against practice13_s4's, practice13_s8's and air_practice13's own.
const START := {"credits": 40000, "ore": 10000, "timber": 6000, "fuel": 6000, "ammo": 4000, "salvage": 4000}   # on top of practice13.START
const SUPPLY := 500
## The bunkers after the first two, in the order they are dug and so numbered ("e" before "c": the scouts' place at the line to "c" is out of reach of its armed launch cradle): [key, dug from, tiles from it (Manhattan) at least, at most, joined to]. far: the farthest place first.
const MORE := [
	["e", "a", 12, 50, ["a"]], ["c", "a", 55, 110, ["a"]], ["d", "a", 40, 70, ["a"]], ["f", "b", 12, 50, ["b"]],
	["g", "e", 12, 50, ["e"]], ["h", "g", 12, 50, ["g", "e"]], ["i", "f", 12, 50, ["f", "b"]], ["j", "a", 12, 50, ["a"]],
]
const FAR := ["d"]
const RAIDED := "c"            # the line to this one needs open ground beside it for the scouts, and nothing dug near that place
const RAID_KEEP := 14.0        # tiles
const RAID_OUT := 38.0        # tiles from Bunker 1 to the scouts' place: its air buildings, dug after Bunker 4, stand nearer
const RAID_FAR := 25.0        # tiles they walk to it at least, where they can: the player shall see them come (practice13_s6.FAR)
const GUNS := 13.5            # tiles the scouts keep from every armed unit of the player: the Juggernaut's cannon reaches 12
const RAID_CELLS := 16        # places by the line, and map edge cells for each, that are tried
const RAID_EDGES := 24
const TUBED := ["e"]            # its launch tube comes up some way west of it: it needs room there
const OUTSIDE := ["c", "d"]     # these two lie farther out than the player could build now
const APART := 11             # tiles (Manhattan) between two entrances
## Rooms from B1 down; "" stays empty. The terminal, or for Bunker 10 an empty floor, comes below them.
const ROOMS := {
	"b": ["workshop", "barracks", "storage", "power", "power"],
	"c": ["workshop", "residential", "life_support", "water_plant", "commons", "barracks"],
	"d": ["", "storage"], "e": ["", "storage", "residential", "residential", "power", "air_wyvern"], "f": ["", "storage"], "g": ["", "storage"], "h": ["", "storage"], "i": ["", "storage"], "j": ["", "storage"],
}
const DEEP_A := ["power", "power", "power", "storage"]        # Bunker 1 below its air floors
const FULL := ["storage", "workshop"]                         # rooms of b that take a whole floor
const MODULES := {"a": ["storage", "weapons", "air", "service", "heavy"], "b": ["storage", "service"], "e": ["storage", "air"]}
const LINES := [["a", "b"], ["a", "c"], ["a", "d"], ["a", "e"], ["b", "f"], ["f", "i"], ["b", "i"], ["e", "g"], ["g", "h"], ["e", "h"]]
const RAIL := ["a", "j"]
const TRAINS := {
	"a": [["mag_vehicle", "mag_troop", "mag_supply", "mag_fuel"]],
	"b": [["mag_supply", "mag_supply", "mag_fuel", "mag_vehicle", "mag_troop", "mag_supply"], ["mag_supply", "mag_fuel", "mag_bulk", "mag_vehicle", "mag_vehicle", "mag_troop"]],
	"c": [["mag_troop", "mag_troop"]],
	"e": [["mag_supply", "mag_fuel", "mag_wyvern"]],
}
const CRAFTS := {"a": {"air_wyvern": 1, "air_basilisk": 2}, "e": {"air_wyvern": 2}}
const PARK := {"a": ["ifv", "mbt", "a_apc"], "b": ["ifv", "ifv", "a_apc"]}   # the tank is too wide for a car: the game says so
const SOLDIERS := {"a": 8, "b": 8}
const STOCK := {"a": {"ore": 400, "fuel": 400, "ammo": 400}, "b": {"ore": 1400, "fuel": 1000, "ammo": 400}, "d": {"ore": 200}}
const NEWCOMERS := {"adult": 60, "child": 14, "elder": 6}      # in Bunker 4, beside its founders (Life13.PRACTICE_EXTRA 40, 6, 2)
const FOOD := 4000                                            # no farm feeds this practice
const JUGG := "a_juggernaut"
const YARD := "a_anvil_drop_facility"
const FIRST := 60             # tick at which Bunker 2's first train is loaded (air_practice13.FIRST_PATROL)
const FIRST_GOODS := {"ore": 800, "fuel": 400}
const CUT_AT := 7200          # six minutes: the scouts set out
const RESEND := 600
const TRIES := 3
const STAY := 100             # ticks they stay after the line is down: one charge, not the whole trough
const HOLD_LIMIT := 3000      # ticks they may take to bring it down
const SUB_AFTER := 1200       # a minute after Bunker 4's line is live again
const PAD_ROOM := 5.0          # tiles round the middle of a pad of the heavy strip that nobody stands on at the start
const NEVER := 1 << 40


static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("practice13_s9", false)) and SimWorld.Network13.Maglev13.on(w) and SimWorld.Network13.Grid13.on(w)


# ---------------------------------------------------------------- the setup
## world.gd, once the practice bunkers stand.
static func setup(w: SimWorld) -> void:
	var net: Dictionary = w.sys_state.network13
	var ids: Array = net.bunkers.keys()
	ids.sort()
	if not on(w) or not net.has("practice") or ids.size() < 2:
		return
	var at := {"a": w.entities[ids[0]], "b": w.entities[ids[1]]}
	var fid := int(at.a.owner)
	net.practice.cave_in = "done"   # slice 1's scripted cave-in is not part of this practice
	w.credit(fid, START, "network13_practice")
	for key in ["pop_cap", "pop_cap_floor"]:
		w.factions[fid][key] = maxi(int(w.factions[fid].get(key, 0)), SUPPLY)
	if AirWing13.on(w):
		for id in AirWing13.projects(w, fid):
			if not (w.factions[fid].research.done as Array).has(id):
				w.factions[fid].research.done.append(id)
	var s9 := {"side": fid, "raid": "armed", "ids": [], "at": 0, "tries": 0, "sub": "armed", "live": -1, "missing": []}
	_fit(w, at.a, _air(w) + DEEP_A, "a", s9)
	_ramps(w, at.a)   # before anything else is dug: the armed cradle finds its place, and the scouts' way keeps clear of it
	_fit(w, at.b, ROOMS.b, "b", s9)
	if w.sys_state.has("strike13"):
		_strike(w, fid, at.a, s9)
	for row in MORE:
		var e := _dig(w, fid, at, row)
		if e.is_empty():
			s9.missing.append(row[0])
			continue
		at[row[0]] = e
		U.open_first_floor(w, e)
		_fit(w, e, ROOMS[row[0]], row[0], s9)
	for pair in LINES:
		if pair.all(func(k): return at.has(k)):
			_join(w, at[pair[0]], at[pair[1]], C9.MAGLEV, s9)
	if RAIL.all(func(k): return at.has(k)):
		_join(w, at[RAIL[0]], at[RAIL[1]], "rail", s9)
	for key in at:
		s9[key] = int(at[key].id)
		_fill(w, fid, at[key], key, s9)
		U._track(w, at[key])
	if at.has("c"):
		_people(w, at.c)
		var foe := P._machine(w)
		if foe >= 0 and w.is_enemy(fid, foe):
			SimWorld.Network13.Raids13._mark_seen(w, foe, _link(w, s9, "a", "c"))
		s9.merge({"a": int(at.a.id), "b": int(at.c.id)}, true)   # practice13_s4's party reads its two bunkers under these names
		s9.two = int(at.b.id)
	net.practice[KEY] = s9


## Bunker `which` of this practice: "a" to "j", {} when it found no room or is lost.
static func bunker(w: SimWorld, which: String) -> Dictionary:
	var s9: Dictionary = w.sys_state.get("network13", {}).get("practice", {}).get(KEY, {})
	return w.entities.get(int(s9.get("two" if which == "b" and s9.has("two") else which, -1)), {})


static func _air(w: SimWorld) -> Array:
	return C5.ORDER.duplicate() if AirWing13.on(w) else []


## The rooms of a bunker below what it has already, then its terminal with the modules. Bunker 10 keeps an empty floor there.
static func _fit(w: SimWorld, e: Dictionary, rooms: Array, key: String, s9: Dictionary) -> void:
	var floors: Array = e.understrike_floors
	var first := floors.size() if key == "a" else 0
	while floors.size() < first + rooms.size() + 1:
		var depth := floors.size() + 1
		floors.append(U._new_floor(w, e, depth, U.rock_at(w, e.cell, depth)))
	var air := range(rooms.size()).filter(func(i): return C5.FLOORS.has(rooms[i]))
	if not air.is_empty() and (not AirWing13.on(w) or not AirTube13.build_now(w, e, first + int(air.back()), true)):
		s9.missing.append("tube " + key)
		air = []
	for i in rooms.size():
		var floor: Dictionary = floors[first + i]
		var type := String(rooms[i])
		if C5.FLOORS.has(type):
			if air.has(i):
				AirTube13.build_floor_now(w, e, floor, type)
		elif type != "":
			floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": 0}
			if key == "b" and FULL.has(type):
				floor.room.full13 = type
	if key == "j":
		return
	var Maglev13: GDScript = SimWorld.Network13.Maglev13
	var T: Dictionary = Maglev13.build_now(w, e, floors.back())
	for m in MODULES.get(key, []):
		if m != "air" and m != "weapons" or AirWing13.on(w):
			Maglev13.MagModules13.finish(w, T, m)


static func _ramps(w: SimWorld, e: Dictionary) -> void:
	if not AirWing13.on(w):
		return
	AirWing13._sync(w)
	for f in w.sys_state[AirWing13.KEY].floors.values():
		if int(f.bunker) == int(e.id) and String(f.type) in ["air_basilisk", "air_seraph"]:
			AirWing13.Basilisk13.ramp_now(w, int(f.id))


## Goods, aircraft, vehicles, soldiers and trains, once every line lies.
static func _fill(w: SimWorld, fid: int, e: Dictionary, key: String, s9: Dictionary) -> void:
	for good in STOCK.get(key, {}):
		SimWorld.Stock13.put(w, e, good, int(STOCK[key][good]))
	if AirWing13.on(w) and CRAFTS.has(key):
		AirWing13._sync(w)
		for f in w.sys_state[AirWing13.KEY].floors.values():
			if int(f.bunker) != int(e.id):
				continue
			for i in int(CRAFTS[key].get(String(f.type), 0)):
				AirWing13.Craft13.add(w, f, String(C5.factory(String(f.type)).craft), AirWing13.free_place(w, f))
			if f.has("owed"):
				f.owed = 0   # they stand here already
		if key == "a":
			AirWing13.Stores13.fill_now(w, int(e.id))
			AirWing13.Hospital13.fill_now(w, int(e.id))
	for def in PARK.get(key, []):
		if not _park(w, e, def):
			s9.missing.append("%s %s" % [def, key])
	if SOLDIERS.has(key):
		var had: Array = e.get("understrike_infantry", []).map(func(u): return int(u.id))
		U.quarter_squad(w, e, range(int(SOLDIERS[key])).map(func(_i): return w.spawn_unit("rifleman", fid, e.pos)))
		var barracks: Array = e.understrike_floors.filter(func(floor): return String(floor.get("room", {}).get("type", "")) == "barracks")
		for unit in e.understrike_infantry:
			if not had.has(int(unit.id)) and not barracks.is_empty():
				unit.understrike_floor_id = int(barracks[0].id)
	for cars in TRAINS.get(key, []):
		if SimWorld.Network13.Maglev13.MagTrains13.add(w, int(e.id), cars.filter(func(c): return AirWing13.on(w) or not C9.CARS[c].has("air"))) < 0:
			s9.missing.append("train " + key)


## On the first floor with free bays; the air floors and the terminal have none of these.
static func _park(w: SimWorld, e: Dictionary, def: String) -> bool:
	for floor in e.understrike_floors:
		var type := String(floor.get("room", {}).get("type", ""))
		if type != C9.TERMINAL and not C5.FLOORS.has(type) and not U.park_practice_vehicle(w, e, floor, def).is_empty():
			return true
	return false


## The nearest legal place (for FAR the farthest) in its range from the bunker it is dug from, APART from every other entrance, away from the enemy, with a clean line to
## each bunker it is joined to.
static func _dig(w: SimWorld, fid: int, at: Dictionary, row: Array) -> Dictionary:
	if not at.has(row[1]) or not (row[4] as Array).all(func(k): return at.has(k)):
		return {}
	var taken := Practice12._taken(w)
	for r in _paved(w, fid):
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				taken[Vector2i(x, y)] = true
	var size := int(Content.building(U.ENTRANCE).get("size", 3))
	var mine: Array = []
	var others: Array = []
	for e in w.entities.values():
		if String(e.get("kind", "")) == "building" and int(e.owner) != fid:
			others.append(e.cell)
		elif String(e.get("def", "")) == U.ENTRANCE:
			mine.append(e.cell)
	var apart := func(c: Vector2i, list: Array, least: int) -> bool: return list.all(func(o): return absi(o.x - c.x) + absi(o.y - c.y) >= least)
	var raid: Array = []
	if at.has(RAIDED) and P._machine(w) >= 0:
		var cells: Array = SimWorld.Network13.Links13.route(w, at.a.cell, at[RAIDED].cell).cells
		var i := _raid_cell(w, fid, cells)
		if i >= 0:
			raid = _from_an_edge(w, cells[i], _all_guns(w, fid)).slice(0, 1).map(func(edge): return [Vector2(edge), Vector2(cells[i])])
	var steps := range(int(row[2]), int(row[3]) + 1)
	if FAR.has(row[0]):
		steps.reverse()
	var picky: bool = row[0] == RAIDED and P._machine(w) >= 0
	if picky:   # first a place with room for the scouts, then any
		steps += range(APART, int(row[3]) + 1)
	for n in steps.size():
		var d: int = steps[n]
		for c in P._ring(at[row[1]].cell, d):
			if not w.in_bounds(c) or not w.in_bounds(c + Vector2i(size, size)) or not apart.call(c, mine, APART) or not apart.call(c, others, P.ENEMY_GAP) or raid.any(func(o): return Geometry2D.get_closest_point_to_segment(Vector2(c), o[0], o[1]).distance_to(Vector2(c)) < RAID_KEEP) \
					or not Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP) or not _legal(w, fid, c, OUTSIDE.has(row[0])):
				continue
			if (row[4] as Array).any(func(k): return String(SimWorld.Network13.Links13.route(w, at[k].cell, c).error) != ""):
				continue
			if picky and n <= int(row[3]) - int(row[2]) and _raid_cell(w, fid, SimWorld.Network13.Links13.route(w, at.a.cell, c).cells) < 0:
				continue
			if TUBED.has(row[0]) and AirWing13.on(w) and not _tube_room(w, c):
				continue
			var id := w.spawn_building(U.ENTRANCE, fid, c, true)
			if id >= 0:
				return w.entities[id]
	return {}


## The aprons and runways of this side, in tiles, with a tile round them: no entrance is dug through them.
static func _paved(w: SimWorld, fid: int) -> Array:
	var out := []
	for e in w.buildings_of(fid):
		out.append_array(S8._paving(String(e.def), Vector2i(e.cell)).map(func(r): return (r as Rect2i).grow(1)))
	return out


static func _legal(w: SimWorld, fid: int, c: Vector2i, outside: bool) -> bool:
	var why := Construction.placement_error(w, fid, U.ENTRANCE, c)
	return why == "" or outside and why.begins_with("Too far from your base")


## The cell of this route where the scouts will find places, by the rules _way asks; nearest to where practice13_s4._send looks first. -1 = none.
## Their way there is worked out when they set out: no path is known yet while the match is set up.
static func _raid_cell(w: SimWorld, fid: int, route: Array) -> int:
	var guns := _all_guns(w, fid)
	for i in _from_the_middle(route):
		if (route[-1] - route[i]).length() >= P.RAID_CLEAR and (route[i] - route[0]).length() >= RAID_OUT and not _from_an_edge(w, route[i], guns).is_empty() \
				and not _places(w, fid, route, i, guns, GUNS + 4.0).is_empty():
			return i
	return -1


static func _all_guns(w: SimWorld, fid: int) -> Array:
	var guns := _guns(w, fid)
	for e in w.entities.values().filter(func(b): return String(b.get("def", "")) == YARD):
		guns += [e.pos + Vector2(-4, 0), e.pos + Vector2(4, 0)]   # its two Anvils stand there from the first tick on
	return guns


## The map edges, straight up, down, left or right of this cell, from where a straight way to it comes near no gun and no other bunker. (Rocks do not count: the scouts
## walk round them.) What is dug later stays away from the first of these ways.
static func _from_an_edge(w: SimWorld, c: Vector2i, guns: Array) -> Array:
	var far := Vector2i(int(w.map.w), int(w.map.h)) - Vector2i.ONE * (1 + P.RAID_EDGE)
	var marks: Array = P._raid_marks(w)
	return [Vector2i(c.x, P.RAID_EDGE), Vector2i(c.x, far.y), Vector2i(P.RAID_EDGE, c.y), Vector2i(far.x, c.y)].filter(func(edge): return _apart(edge, c, guns, GUNS + 2.0) and _apart(edge, c, marks, P.RAID_CLEAR))


## The straight line from a to b stays `keep` tiles away from every one of these places.
static func _apart(a: Vector2i, b: Vector2i, marks: Array, keep: float) -> bool:
	return marks.all(func(m): return Geometry2D.get_closest_point_to_segment(m, Vector2(a), Vector2(b)).distance_to(m) >= keep)


## The places by route cell `i` where the party can stand: [] when a bunker, a building or a gun of this side is too near.
static func _places(w: SimWorld, fid: int, route: Array, i: int, guns: Array, keep: float) -> Array:
	var c: Vector2i = route[i]
	var mid := Vector2(c) + Vector2(0.5, 0.5)
	if not P._standing(w, c) or not P._off_base(w, fid, c) or P._clearance(w, fid, mid) < P.RAID_REACH or not guns.all(func(g): return mid.distance_to(g) >= keep):
		return []
	var slots := P._slots(w, fid, route, i, c)
	return slots if slots.all(func(s): return guns.all(func(g): return g.distance_to(mid + Vector2(int(s[0]), int(s[1])) * P.SLOT_STEP) >= keep)) else []


## The cells of a route the party may stand at, the one RAID_CUT_AT percent along it first.
static func _from_the_middle(route: Array) -> Array:
	var mid := (route.size() - 1) * P.RAID_CUT_AT / 100
	return range(2 * route.size() + 1).map(func(d): return mid + (d + 1) / 2 * (1 if d % 2 == 0 else -1)).filter(func(i): return i > P.RAID_REACH and i < route.size() - P.RAID_REACH)


## Where the armed units and guns of this side stand on the surface.
static func _guns(w: SimWorld, fid: int) -> Array:
	return w.entities.values().filter(func(e): return int(e.get("owner", -1)) == fid and (String(e.kind) == "unit" and not P._unarmed(e) or String(e.kind) == "building" and (P._armed_building(e) or String(e.def) in [C5.PORTAL, C5.CRADLE]))).map(func(e): return Vector2(e.pos))


## Room for the launch portal of an entrance at `c`, and for the pad right where it wants to be, south of it.
static func _tube_room(w: SimWorld, c: Vector2i) -> bool:
	w.cache.erase("air13_site")   # it remembers by entrance id, and this one has none yet
	var at := AirTube13._site(w, {"id": -1, "cell": c}, C5.PORTAL, null)
	if at == Vector2i.MAX:
		return false
	var portal := AirTube13._size(C5.PORTAL)
	if Rect2i(at, Vector2i(portal, portal)).intersects(Rect2i(c, Vector2i(3, 3)).grow(1)):
		return false   # the entrance itself will stand there
	var pad := AirTube13._size(C5.PAD)
	var home := at + Vector2i((portal - pad) / 2, portal + 1)
	return not Rect2i(home, Vector2i(pad, pad)).intersects(Rect2i(c, Vector2i(3, 3)).grow(1)) and AirTube13._free(AirTube13._taken(w, home, pad), Vector2i.ZERO, pad, pad)


## An open, lined link with whole track in it, its power line cold.
static func _join(w: SimWorld, a: Dictionary, b: Dictionary, kind: String, s9: Dictionary) -> void:
	var pa := _portal(w, a)
	var pb := _portal(w, b)
	if pa < 0 or pb < 0:
		s9.missing.append("link %d %d" % [int(a.id), int(b.id)])
		return
	var Rail13: GDScript = SimWorld.Network13.Rail13
	var link: Dictionary = SimWorld.Network13.Links13._new_link(w, a, pa, pb)
	link.erase("bore")
	link.state = "open"
	link.lined = true
	Rail13._lay(w, int(link.id), int(a.id), kind)
	var track: Dictionary = Rail13.state(w).tracks[int(link.id)]
	track.done = int(link.length)
	track.laying = false
	if kind == C9.MAGLEV:
		track.line.done = int(track.done)
		var line: Dictionary = SimWorld.Network13.Grid13._line(w, track)
		line.live = true
		line.cool_until = 0


static func _portal(w: SimWorld, e: Dictionary) -> int:
	var id := S4._portal_of(w, e)
	if id >= 0:
		return id
	for floor in e.understrike_floors:
		var type := String(floor.get("room", {}).get("type", ""))
		if type == C9.TERMINAL or C5.FLOORS.has(type):
			continue
		for x in [P.PORTAL_X, S4.RAIL_PORTAL_X]:
			id = SimWorld.Network13.Links13.build_portal_now(w, e, floor, x)
			if id >= 0:
				return id
	return -1


## People for whom Bunker 4 is a home, and food for the whole side.
static func _people(w: SimWorld, b: Dictionary) -> void:
	var People13: GDScript = SimWorld.People13
	SimWorld.Life13.of(w, b).civilian = true
	var rec: Dictionary = People13._found(b)
	w.sys_state[People13.KEY][int(b.id)] = rec
	for band in NEWCOMERS:
		People13.Xeno.place_arrive(rec, band, "idle" if band == "adult" else "none", int(NEWCOMERS[band]))
	People13.assign(w, b, rec)
	People13._house(b, rec)
	var larder = SimWorld.Life13.Food12._side(w, int(b.owner))
	if larder != null:
		larder.food = maxi(int(larder.food), FOOD)


## The Drop Facility with its two Anvils and one Juggernaut, near Bunker 1, and the power stations they need.
static func _strike(w: SimWorld, fid: int, a: Dictionary, s9: Dictionary) -> void:
	var cells := S8._cells(w, a.cell)
	S8._needs(w, fid, YARD, cells, s9)
	S8._put(w, fid, YARD, cells, s9)
	S8._power(w, fid, cells, s9)
	var used: Array = w.entities.values().filter(func(e): return e.kind == "building").map(func(e): return Rect2i(S8.Foot13.rect(e)).grow(1))
	for c in cells:
		var r := Rect2i(c - Vector2i(3, 3), Vector2i(7, 7))
		if S8._open(w, r) and not used.any(func(u): return (u as Rect2i).intersects(r)):
			w.spawn_unit(JUGG, fid, Vector2(c) + Vector2(0.5, 0.5))
			return
	s9.missing.append(JUGG)


static func _link(w: SimWorld, s9: Dictionary, one: String, two: String) -> int:
	for id in SimWorld.Network13._sorted(w.sys_state.network13.links):
		var ends: Array = SimWorld.Network13.Rail13._ends(w, w.sys_state.network13.links[id])
		if ends.has(int(s9.get(one, -1))) and ends.has(int(s9.get(two, -1))):
			return int(id)
	return -1


# ---------------------------------------------------------------- what happens by itself
## Network13.tick, while the rule is on.
static func tick(w: SimWorld) -> void:
	var s9: Dictionary = w.sys_state.network13.practice.get(KEY, {})
	if s9.is_empty():
		return
	var foe := P._machine(w)
	if w.ai_state.has(foe) and int(w.ai_state[foe].get("next_think_tick", 0)) < NEVER:
		w.ai_state[foe].next_think_tick = NEVER   # the Machine side holds its base
	if w.tick == 1:
		_clear_pads(w, s9)
	if w.tick == FIRST:
		_first_train(w, s9)
	if s9.has("two"):
		_party(w, s9)
		_short_circuit(w, s9)


## The start army stands round the headquarters, where the pads of the heavy strip lie: whoever would keep the heavy lift shut walks aside.
static func _clear_pads(w: SimWorld, s9: Dictionary) -> void:
	var a := bunker(w, "a")
	var T: Dictionary = {} if a.is_empty() else SimWorld.Network13.Maglev13.terminal(w, int(a.id))
	var pads: Array = T.get("heavy", {}).get("pads", {}).values().filter(func(p): return not p.is_empty()).map(func(p): return Vector2(float(p[0]) + 0.5, float(p[1]) + 0.5))
	var there := w.units_of(int(s9.side)).filter(func(u): return not u.has("anvil13") and pads.any(func(p): return u.pos.distance_to(p) < PAD_ROOM))
	if there.is_empty():
		return
	for c in S8._cells(w, a.cell):
		var to := Vector2(c) + Vector2(0.5, 0.5)
		if S8._open(w, Rect2i(c - Vector2i(2, 2), Vector2i(5, 5))) and pads.all(func(p): return to.distance_to(p) >= 2.0 * PAD_ROOM):
			w.submit({"type": "move", "issuer": int(s9.side), "unit_ids": there.map(func(u): return int(u.id)), "target": to})
			return


## Bunker 2's first train, all six cars: goods, fuel, two vehicles and a squad, to Bunker 1. A normal order.
static func _first_train(w: SimWorld, s9: Dictionary) -> void:
	var b := bunker(w, "b")
	if b.is_empty():
		return
	var load := {"goods": FIRST_GOODS.duplicate(), "vehicles": [], "squads": b.get("understrike_infantry", []).slice(0, 4).map(func(u): return int(u.id))}
	for floor in b.understrike_floors:
		for unit in floor.get("vehicles", []):
			if load.vehicles.size() < 2:
				load.vehicles.append(int(unit.id))
	w.submit({"type": "maglev13_send", "issuer": int(s9.side), "building_id": int(b.id), "to": int(s9.a), "load": load})


## The four scouts at Bunker 4's line. States of s9.raid: armed, sent, leave, lost, done.
static func _party(w: SimWorld, s9: Dictionary) -> void:
	if String(s9.raid) == "done":
		return
	var ids := P._alive(w, s9.ids)
	if not (s9.ids as Array).is_empty() and ids.is_empty():
		s9.at = w.tick
		s9.raid = "lost" if String(s9.raid) == "sent" and int(s9.tries) < TRIES else "done"
	s9.ids = ids
	match String(s9.raid):
		"armed":
			if w.tick >= CUT_AT:
				_send(w, s9)
		"lost":
			if w.tick - int(s9.at) >= RESEND:
				_send(w, s9)
		"sent":
			S4._at_the_line(w, s9, ids)
			s9.raid = "sent"   # its own way on to the bunker's door is not this party's
			if not s9.has("down") and _is_cut(w, s9):
				s9.down = w.tick
			if s9.has("down") and w.tick - int(s9.down) >= STAY or w.tick - int(s9.at) > HOLD_LIMIT:
				s9.raid = "leave"
				s9.left = w.tick
		"leave":
			P._leave_step(w, s9)


## Four scouts on an unseen map edge cell, with the places by the line they walk to. practice13's own rule, that a party is first seen near the link, cannot hold here:
## ten bunkers see far.
static func _send(w: SimWorld, s9: Dictionary) -> void:
	s9.raid = "done"
	s9.tries = int(s9.tries) + 1
	var raider := P._machine(w)
	var link: Dictionary = S4._link(w, s9)
	if raider >= 0 and not link.is_empty():
		for keep in [GUNS, 0.0]:   # a way under the player's guns only when there is no other
			var way := _way(w, int(s9.side), link.route, keep)
			if way.is_empty():
				continue
			var edge: Vector2i = way[0]
			s9.merge({"home": [edge.x, edge.y], "bend": [edge.x, edge.y], "cell": [way[1].x, way[1].y], "spot": [way[1].x, way[1].y], "slots": way[2], "raid": "sent", "at": w.tick, "bent": [], "ids": []}, true)
			var def := Content.role(String(w.factions[raider].faction_def), "infantry")
			for n in P.RAID_UNITS:
				s9.ids.append(w.spawn_unit(def, raider, P._spawn_pos(edge, n)))
			s9.all = s9.ids.duplicate()
			return
	if int(s9.tries) == 1:   # no way for them, or nobody plays the Machine
		var track: Dictionary = SimWorld.Network13.Rail13.state(w).tracks.get(_link(w, s9, "a", "b"), {})
		if not track.is_empty():
			SimWorld.Network13.Maglev13.MagAttacks13.cut_line(w, int(track.link), int(track.length) / 2, C9.LINE_HP)


## [edge cell, cell of the line, places round it]: a walk clear both ways of every bunker (else a raid on its floors would start) and `keep` tiles from the player's guns.
static func _way(w: SimWorld, side: int, route: Array, keep: float) -> Array:
	var guns := _guns(w, side) if keep > 0.0 else []
	var safe := func(p: Vector2) -> bool: return guns.all(func(g): return p.distance_to(g) >= keep)
	var marks: Array = P._raid_marks(w)
	var tried := 0
	for i in _from_the_middle(route):
		var c: Vector2i = route[i]
		var mid := Vector2(c) + Vector2(0.5, 0.5)
		var slots := _places(w, side, route, i, guns, keep)
		if slots.is_empty():
			continue
		var edges := P._edges(w, side, c).filter(func(e): return _apart(e, c, guns, keep) and _apart(e, c, marks, P.RAID_PASS))
		var far := edges.filter(func(e): return Vector2(e).distance_to(mid) >= RAID_FAR)
		for edge in far.slice(0, RAID_EDGES) + edges.slice(0, RAID_EDGES):
			var points := P._walk_points(w, Vector2(edge) + Vector2(0.5, 0.5), mid)
			if points.size() < 2 or (points.back() as Vector2).distance_to(mid) > 1.0 or not _clear_of_guns(points, safe):
				continue
			if P._walk_clear(w, edge, c) and P._slots_clear(w, c, edge, c, slots):
				return [edge, c, slots]
		tried += 1
		if tried >= RAID_CELLS:
			break
	return []


static func _clear_of_guns(points: Array, safe: Callable) -> bool:
	for k in range(1, points.size()):
		var n := int(ceil((points[k - 1] as Vector2).distance_to(points[k])))
		if not range(n + 1).all(func(i): return safe.call((points[k - 1] as Vector2).lerp(points[k], float(i) / float(maxi(1, n))))):
			return false
	return true


static func _is_cut(w: SimWorld, s9: Dictionary) -> bool:
	var track: Dictionary = SimWorld.Network13.Rail13.state(w).tracks.get(_link(w, s9, "a", "b"), {})
	return track.has("line") and not SimWorld.Network13.Maglev13.MagAttacks13.cuts(track).is_empty()


## Once Bunker 4's line has been down and is live again for a while: the substation of Bunker 3 burns out, and its crews mend it.
static func _short_circuit(w: SimWorld, s9: Dictionary) -> void:
	if String(s9.sub) != "armed" or String(s9.raid) != "done" or w.tick % 20 != 0:
		return
	var line: Dictionary = w.sys_state.grid13.lines.get(_link(w, s9, "a", "b"), {})
	if not bool(line.get("live", false)):
		s9.live = -1
		return
	if int(s9.live) < 0:
		s9.live = w.tick
	if w.tick - int(s9.live) >= SUB_AFTER:
		s9.sub = "done"
		var T: Dictionary = SimWorld.Network13.Maglev13.terminal(w, int(s9.get("e", -1)))
		if not T.is_empty():
			SimWorld.Network13.Maglev13.MagAttacks13.hit_sub(w, T, C9.SUB_HP)
