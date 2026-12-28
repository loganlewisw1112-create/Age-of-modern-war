extends RefCounted
## G13 slice 5, practice13_s5: Bunker 1 dug down with all air floors, tube, portal and pad, six Basilisks with their ramp
## portal, three Wyverns, two Gryphons and two Seraphs with their cradle portal in their hangars, a hospital floor with full shelves, Furies in the store, full
## weapons racks, a squad in reserve, a radar station (so that the Basilisks scramble by themselves) and four wounded in the field for the Seraphs to fetch.
## A base to test on; the full practice match comes later in the slice. Its numbers are PROVISIONAL.

const U = preload("res://sim/systems/understrike11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")

const START := {"credits": 20000, "ore": 4000, "fuel": 3000, "ammo": 1500, "timber": 1500}
const CRAFTS := {"air_basilisk": 6, "air_wyvern": 3, "air_gryphon": 2, "air_seraph": 2}
const DRONES := {"strix": 24, "harpy": 60, "halo": 36}
const SUPPLY := 500   # what stands here already takes 84, and a side starts with 20: room to build and to replace
const TROOPS := 8
const WOUNDED := 4
const FIELD := 16.0   # tiles from the bunker toward the middle of the map


static func setup(w: SimWorld, fid: int, a: Dictionary) -> void:
	w.factions[fid].stage = maxi(int(w.factions[fid].stage), C5.STAGE)
	w.credit(fid, START, "network13_practice")
	for key in ["pop_cap", "pop_cap_floor"]:   # the floor: Economy counts the supply buildings again every tick
		w.factions[fid][key] = maxi(int(w.factions[fid].get(key, 0)), SUPPLY)
	for id in AirWing13.projects(w, fid):
		if not (w.factions[fid].research.done as Array).has(id):
			w.factions[fid].research.done.append(id)
	var floors: Array = a.understrike_floors
	var first := floors.size()
	while floors.size() < first + C5.ORDER.size():
		var depth := floors.size() + 1
		floors.append(U._new_floor(w, a, depth, U.rock_at(w, a.cell, depth)))
	if not AirTube13.build_now(w, a, floors.size() - 1, true):
		return
	for i in C5.ORDER.size():
		AirTube13.build_floor_now(w, a, floors[first + i], C5.ORDER[i])
	if bool(w.cfg.get("civil13", false)):   # the bunker runs its own grid: seven air floors, the Workshop and the Barracks want one Power room (156 of 167 units)
		var deep := floors.size() + 1
		floors.append(U._new_floor(w, a, deep, U.rock_at(w, a.cell, deep)))
		floors.back().room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	AirWing13._sync(w)
	for type in C5.ORDER:
		for f in w.sys_state[AirWing13.KEY].floors.values():
			if String(f.type) == type:
				for i in int(CRAFTS.get(type, 0)):
					AirWing13.Craft13.add(w, f, String(C5.factory(type).craft), AirWing13.free_place(w, f))
	for f in w.sys_state[AirWing13.KEY].floors.values():
		if String(f.type) in ["air_basilisk", "air_seraph"]:
			AirWing13.Basilisk13.ramp_now(w, int(f.id))
		if f.has("owed"):
			f.owed = 0   # they stand here already
	AirWing13.Stores13.fill_now(w, int(a.id))
	AirWing13.Hospital13.fill_now(w, int(a.id))
	for type in DRONES:
		AirWing13.Furies13.stock_now(w, int(floors[first + C5.ORDER.find("air_furies")].id), type, int(DRONES[type]))
	var ids: Array = []
	for i in TROOPS:
		ids.append(w.spawn_unit("rifleman", fid, a.pos))
	U.quarter_squad(w, a, ids)
	_radar(w, fid, a)
	_wounded(w, fid, a)
	opponent(w, fid, a)


static func _radar(w: SimWorld, fid: int, a: Dictionary) -> void:
	var size := int(Content.building("a_radar_station").size)
	var home := Vector2i(a.cell) + Vector2i(-6, 4)
	var n := 2 * 10 + size
	var taken := AirTube13._taken(w, home - Vector2i(10, 10), n)
	for d in 11:
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				if maxi(absi(x), absi(y)) == d and AirTube13._free(taken, Vector2i(x + 10, y + 10), size, n):
					w.spawn_building("a_radar_station", fid, home + Vector2i(x, y), true)
					return


static func _wounded(w: SimWorld, fid: int, a: Dictionary) -> void:
	var at := Vector2(a.pos) + (Vector2(w.map.w, w.map.h) / 2.0 - Vector2(a.pos)).normalized() * FIELD
	for i in WOUNDED:
		var cell := SimWorld.Movement.nearest_free_cell(w, w.cell_of(at + Vector2(i % 2, i / 2) * 1.5), "foot")
		var u: Dictionary = w.entities[w.spawn_unit("rifleman", fid, Vector2(cell) + Vector2(0.5, 0.5))]
		u.hp = 0.0
		SimWorld.Medical.on_zero_hp(w, u)


## s5-play1: a Machine base with aircraft of its own, for the Basilisks, the portal guns and the raiders to meet.
static func opponent(_w: SimWorld, _fid: int, _a: Dictionary) -> void:
	pass
