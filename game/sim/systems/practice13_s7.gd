extends RefCounted
## G13 slice 7 PLAY-07: the practice match PLAY_G13_S7 (cfg.practice13_s7 on top of practice13 and design13; docs/g13/SLICE7_PLAY.md). Three Modern Human bunkers:
##   Bunker 1  practice13's bunker A by the headquarters: a small Workshop on B1 with a damaged IFV, a Barracks on B2, the Leviathan and the portal on B3, a
##             Storage on B4 with the carrier. An open link leads to Bunker 2.
##   Bunker 2  practice13's bunker B: a full Workshop on B1 with two tanks and two squads on guard, a Storage with the portal on B2, a Barracks and a Phantom borer on B3.
##             Around it lies free ground for the Works Yard, and four work crews wait there.
##   Bunker 3  only B1, empty: the place for a blueprint.
## By the headquarters stand a Barracks, a Motor Pool, a Company HQ and one company of two platoons.
## The scripted party (state: network13.practice.s7) is slice 6's: the Machine side holds its base (ai_controller asks quiet) until a refit in Bunker 2 is at work
## that lasts long enough. Then four scouts walk from the map edge to its door, and the raid on B1, where the Workshop is, is the game's own. No random source.

const U = preload("res://sim/systems/understrike11.gd")
const P = preload("res://sim/systems/practice13.gd")
const S4 = preload("res://sim/systems/practice13_s4.gd")
const S6 = preload("res://sim/systems/practice13_s6.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Terrain = preload("res://sim/terrain.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Companies = preload("res://sim/systems/companies.gd")

const KEY := "s7"
# Every number is PROVISIONAL, set against practice13's and practice13_s6's own.
const START := {"credits": 30000, "ore": 8000, "timber": 5000, "salvage": 6000, "fuel": 1000, "ammo": 400}   # on top of practice13.START
const STOCK := {"ore": 400, "salvage": 400}      # in the Storage of Bunker 1 and Bunker 2 (a small one holds 400 of each)
const SUPPLY := 250                               # practice13_s6 200: the company comes on top
const TANKS := ["mbt", "mbt"]                    # in the bays of the full Workshop
const PHANTOM := "a_mb_phantom"                 # the borer whose branch one can see at once: an exit up to 20 tiles away and not 14
const COMPANY := {"name": "First Company", "slots": [{"def": "mbt", "count": 10}, {"def": "ifv", "count": 6}]}   # 16: more than one platoon holds
const COMPANY_OFF := 14.0                        # tiles from Bunker 1: "Lower Nearby Vehicles" there must not take one of its tanks
const BASE := ["barracks", "motor_pool", "a_company_hq"]
const CREWS := 4
const CREW := "engineer"
const YARD := "works_yard"
const YARD_NEAR := 4                             # tiles the yard may lie off its best place by the entrance
const KNOWN := 20                                 # tiles around Bunker 2 that are explored: as far as its yard can lie
const LASTS := 900                                # ticks of work a refit must still have when the party sets out: its walk and the breaking in take about 550


static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("practice13_s7", false)) and SimWorld.Design13.on(w)


# ---------------------------------------------------------------- the place
## practice13._bunker_b: true when a Works Yard has free ground beside a bunker entrance at `cell`, whole with its roads: legal ground, no deposit, no building, and
## clear of the entrance and its landing. taken: Practice12._taken. What the player has not explored is not asked: the fog does not stand yet.
static func holds(w: SimWorld, cell: Vector2i, taken: Dictionary) -> bool:
	var middle := cell + Vector2i.ONE
	var door := Rect2i(cell, Vector2i(3, 3)).grow(2)
	for right in range(-YARD_NEAR, YARD_NEAR + 1):
		for down in range(-YARD_NEAR, YARD_NEAR + 1):
			for rot in 4:
				var pl: Dictionary = SimWorld.Template13.plan(YARD, rot)
				var origin: Vector2i = middle + Vector2i(right, down) - pl.middle
				if (pl.parts.map(func(p): return p.at) + pl.lanes).all(func(r): return _free(w, Rect2i(origin + r.position, r.size), door, taken)):
					return true
	return false


static func _free(w: SimWorld, r: Rect2i, door: Rect2i, taken: Dictionary) -> bool:
	if r.intersects(door):
		return false
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			if not w.in_bounds(c) or taken.has(c) or not Terrain.buildable(w.terrain_at(c)):
				return false
	return true


# ---------------------------------------------------------------- the setup
## practice13.setup, after its two bunkers stand: a and b are their entrances (b is never {} here).
static func setup(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> void:
	w.credit(fid, START, "network13_practice")
	w.factions[fid].pop_cap_floor = maxi(int(w.factions[fid].get("pop_cap_floor", 0)), SUPPLY)
	_bunker_1(w, a)
	_bunker_2(w, b)
	P._open_link(w, fid, a, b)
	var c := S4._bunker_c(w, fid, a, b)
	if not c.is_empty():
		U.open_first_floor(w, c)
	for e in [a, b, c]:
		if not e.is_empty():
			U._track(w, e)
	for e in [a, b]:
		for key in STOCK:
			SimWorld.Stock13.put(w, e, key, int(STOCK[key]))
	_above(w, fid, a, b)
	var p: Dictionary = w.sys_state.network13.practice
	p.cave_in = "done"   # slice 1's scripted cave-in is not part of this practice
	p[KEY] = {"raid": "armed", "ids": [], "at": 0, "tries": 0, "side": fid, "a": int(a.id), "b": int(b.id), "c": int(c.get("id", -1)), "look": true}


static func _bunker_1(w: SimWorld, a: Dictionary) -> void:
	var floors: Array = a.understrike_floors
	floors.append(U._new_floor(w, a, floors.size() + 1, U.rock_at(w, a.cell, floors.size() + 1)))
	S4._room(w, floors[3], "storage")
	U.park_practice_vehicle(w, a, floors[3], P.CARRIER)


static func _bunker_2(w: SimWorld, b: Dictionary) -> void:
	var floors: Array = b.understrike_floors
	S4._room(w, floors[0], "workshop")
	floors[0].room.full13 = "workshop"
	for def in TANKS:
		U.park_practice_vehicle(w, b, floors[0], def)
	S4._room(w, floors[1], "storage")
	SimWorld.Network13.Links13.build_portal_now(w, b, floors[1], P.PORTAL_X)
	S4._room(w, floors[2], "barracks")
	S4._soldiers(w, b, floors[0])   # on guard where the raid comes: alone they hold the lock, "Secure Sector" wins it
	U.park_practice_vehicle(w, b, floors[2], PHANTOM)


## By the headquarters what the Works Yard and the company need, one after the other: each building asks for the one before it. The company stands on the far
## side of Bunker 1, out of the party's way: it would shoot the scouts before they reach Bunker 2. The crews wait by Bunker 2.
static func _above(w: SimWorld, fid: int, a: Dictionary, b: Dictionary) -> void:
	for def in BASE:
		_building(w, fid, String(def), a)
	var away := (Vector2(a.cell) - Vector2(b.cell)).normalized() * COMPANY_OFF
	var at := (Vector2(a.cell) + away).clamp(Vector2(4, 4), Vector2(int(w.map.w) - 5, int(w.map.h) - 5))
	Companies.spawn_company_at(w, fid, COMPANY, "company", Vector2i(at), at)
	for i in CREWS:
		w.spawn_unit(CREW, fid, Vector2(b.cell) + Vector2(float(i), 4.0))


static func _building(w: SimWorld, fid: int, def: String, near: Dictionary) -> void:
	var taken := Practice12._taken(w)
	var size := int(Content.building(def).get("size", 3))
	for ring in range(3, 16):
		for c in Construction.ring_cells(near.cell, int(near.get("size", 3)), ring):
			if Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP) and Construction.placement_error(w, fid, def, c).is_empty():
				w.spawn_building(def, fid, c, true)
				return


# ---------------------------------------------------------------- the party
## AiController.think: true while the Machine side of this practice holds its base: until the party has come and gone.
static func quiet(w: SimWorld) -> bool:
	return String(w.sys_state.get("network13", {}).get("practice", {}).get(KEY, {}).get("raid", "done")) != "done"


## practice13.tick, while network13.practice.s7 exists. The steps of the party are practice13_s6's own.
static func tick(w: SimWorld, s7: Dictionary) -> void:
	if s7.has("look"):   # the fog stands only after the setup: the ground of the Works Yard is known from the start
		_explore(w, int(s7.side), w.entities.get(int(s7.b), {}))
		s7.erase("look")
	match String(s7.raid):
		"done":
			return
		"armed":
			if w.tick % 10 == 0 and _long_refit(w, int(s7.b)):
				S6._send(w, s7)
		_:
			S6.tick(w, s7)


static func _explore(w: SimWorld, fid: int, b: Dictionary) -> void:
	if b.is_empty() or not w.fog.has(fid):
		return
	for y in range(maxi(0, b.cell.y - KNOWN), mini(int(w.map.h), b.cell.y + KNOWN + 1)):
		for x in range(maxi(0, b.cell.x - KNOWN), mini(int(w.map.w), b.cell.x + KNOWN + 1)):
			w.fog[fid].explored[y * int(w.map.w) + x] = 1


## A refit in this bunker is at work, and still will be when the party stands at the door.
static func _long_refit(w: SimWorld, bunker: int) -> bool:
	var jobs: Dictionary = w.sys_state.get("retrofit13", {}).get("jobs", {})
	return jobs.values().any(func(j): return int(j.bunker) == bunker and String(j.phase) == "work" and int(j.left) >= LASTS)
