extends RefCounted
## G13 slice 5 DEF-07: what raiders do to the air wing once their side has found it (docs/G13_SCOPE.md DEF-07, INT-01; the rules of raids13.gd and attacks13.gd).
## Found: a portal seen open, watched while it was built, met by troops right beside it, or by raiding the floor its tube stands at. Until then a side has only ground
##   there: Fog keeps it out of its memory, `targets` out of its lists, and raiders who walk over it do nothing to it.
## Surface: three raiders at a portal they know set a charge every ten seconds: it goes down into the tube below it; on the pad they stop every landing and
##   break the pad lift. The portals' own guns shoot at them (AirTube13._tick_guns, Basilisk13._tick_guns).
## Floors: raiders who hold an air floor sabotage its tube and its lift, and haul: Human B carries ammo and medical stores off and strips an aircraft of its
##   weapons; the Machine destroys what it finds, aircraft too. A floor held for two minutes is wrecked with all that stands in it. Nothing changes hands.
## No crew mends what raiders stand at (AirTube13.raided, held): the work goes on when they are gone.
## State only while it happens: tube.raid13 {building id: {by, since, last, strength}}, floor.air_held13 {by, since, last}. No orders to anybody, no random source.
## Events: AirSiteRaided, AirFloorHeld, AirFloorLooted, AirFloorWrecked.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func rule(id: String) -> int:
	return int(C5.hospital("raids")[id])


static func tick(w: SimWorld) -> void:
	var tubes: Dictionary = AirTube13.state(w).tubes
	var sides := {}
	var asked := false
	for id in _wing()._ids(tubes):
		if (w.tick + id) % rule("scan") != 0 or not tubes.has(id) or not AirTube13._holds(w, tubes[id]):
			continue
		if not asked:
			asked = true
			sides = SimWorld.Network13.Raids13._candidates(w)
		_sites(w, tubes[id], sides)
		for floor in (w.entities[id].understrike_floors as Array).duplicate():
			if C5.FLOORS.has(String(floor.get("room", {}).get("full13", ""))):
				_floor(w, tubes[id], floor)


# ---------------------------------------------------------------- the surface
## Its own tubes of a bunker: ramp and cradle records.
static func _ways(w: SimWorld, bunker: int) -> Array:
	var all: Dictionary = _wing().Basilisk13.all(w)
	return _wing()._ids(all).filter(func(id): return int(all[id].bunker) == bunker).map(func(id): return all[id])


## [building id, does side fid know it] of the portals and the pad.
static func _knows(w: SimWorld, fid: int, tube: Dictionary, building: int) -> bool:
	return building == int(tube.pad) or AirTube13.seen_by(w, fid, w.entities[building])


static func _sites(w: SimWorld, tube: Dictionary, sides: Dictionary) -> void:
	var raids: Dictionary = tube.get("raid13", {})
	var now := {}
	for id in [int(tube.portal), int(tube.pad)] + _ways(w, int(tube.bunker)).map(func(r): return int(r.portal)):
		if not w.entities.has(id):
			continue
		var b: Dictionary = w.entities[id]
		for fid in _wing()._ids(sides):
			if not w.is_enemy(int(fid), int(tube.owner)) or not _knows(w, int(fid), tube, id):
				continue
			var n := (sides[fid] as Array).filter(func(u): return w.entities.has(int(u.id)) and not bool(u.get("wounded", false)) and SimWorld.Construction.footprint_dist(u.pos, b.cell, int(b.size)) <= float(rule("near"))).size()
			if n < rule("raiders"):
				continue
			var rec: Dictionary = raids.get(id, {})
			if rec.is_empty() or int(rec.by) != int(fid):
				rec = {"by": int(fid), "since": w.tick, "last": w.tick, "strength": n}
				AirTube13._emit(w, "AirSiteRaided", tube, {"site": id, "by": int(fid)})
			rec.strength = mini(8, n)
			now[id] = rec
			break
	if now.is_empty():
		tube.erase("raid13")
		return
	tube.raid13 = now
	for id in _wing()._ids(now):
		if w.tick - int(now[id].last) >= rule("hit"):
			now[id].last = w.tick
			_charge(w, tube, id, rule("volley") * int(now[id].strength), int(now[id].by))


static func _charge(w: SimWorld, tube: Dictionary, building: int, amount: int, by: int) -> void:
	if building == int(tube.portal):
		AirTube13.damage_part(w, int(tube.bunker), 0, amount, by)
	elif building == int(tube.pad):
		AirTube13.damage_part(w, int(tube.bunker), "lift", amount, by)
	else:
		for r in _ways(w, int(tube.bunker)):
			if int(r.portal) == building:
				_wing().Basilisk13.damage_ramp(w, int(r.id), amount)


# ---------------------------------------------------------------- the floors
static func _floor(w: SimWorld, tube: Dictionary, floor: Dictionary) -> void:
	var by := int(floor.get("raid", {}).get("owner", floor.get("occupied_by", -1)))
	if by < 0 or not w.factions.has(by) or not w.is_enemy(by, int(tube.owner)):
		floor.erase("air_held13")
		return
	var r: Dictionary = _wing().Basilisk13.ramp(w, int(floor.id))
	if not r.is_empty() and w.entities.has(int(r.portal)):
		_wing().Basilisk13._mark_found(w, by, r)   # they stand at the foot of its tube
	if not floor.has("occupied_by") or bool(floor.get("lockdown", false)):
		floor.erase("air_held13")
		return
	if int(floor.get("air_held13", {}).get("by", -1)) != by:
		floor.air_held13 = {"by": by, "since": w.tick, "last": w.tick}
		AirTube13._emit(w, "AirFloorHeld", tube, {"floor_id": int(floor.id), "by": by})
	var held: Dictionary = floor.air_held13
	if w.tick - int(held.last) >= rule("hit"):
		held.last = w.tick
		_sabotage(w, tube, floor, r, rule("volley") * maxi(1, int(floor.get("occupation_strength", 1))), by)
		_haul(w, tube, floor, by)
	if w.tick - int(held.since) >= rule("wreck"):
		floor.erase("air_held13")
		wreck(w, tube, floor, by)


## Charges in the tube at this floor and in the lift that ends here.
static func _sabotage(w: SimWorld, tube: Dictionary, floor: Dictionary, r: Dictionary, amount: int, by: int) -> void:
	var bunker := int(tube.bunker)
	var type := String(floor.room.full13)
	if not r.is_empty():
		_wing().Basilisk13.damage_ramp(w, int(floor.id), amount)
	elif bool(C5.FLOORS[type].get("tube", false)):
		AirTube13.damage_part(w, bunker, Floor11.floor_index(w.entities[bunker], int(floor.id)), amount, by)
	_wing().Squad13.hit(w, int(floor.id))
	if type == "air_hospital":
		_wing().Hospital13.damage_lift(w, bunker, amount, by)
	for name in C5.stores("lifts"):
		if _wing().Stores13.serves(name, type):
			_wing().Stores13.damage_lift(w, bunker, name, amount, by)


## What can be carried off or broken in ten seconds.
static func _haul(w: SimWorld, tube: Dictionary, floor: Dictionary, by: int) -> void:
	var machine := String(w.factions[by].faction_def) == "machine"
	var B: Dictionary = _wing().Stores13.of(w, int(tube.bunker))
	var H: Dictionary = _wing().Hospital13.of(w, int(tube.bunker))
	var out := {"ammo": 0, "stores": 0, "craft": -1}
	var rack: Dictionary = B.get("racks", {}).get(int(floor.id), {})
	if not rack.is_empty():
		out.ammo = mini(rule("haul"), int(rack.ammo))
		rack.ammo = int(rack.ammo) - int(out.ammo)
	elif int(B.get("deep", -1)) == int(floor.id):
		out.ammo = mini(rule("haul"), int(B.shelf))
		B.shelf = int(B.shelf) - int(out.ammo)
	if not machine and int(out.ammo) > 0:
		w.credit(by, {"ammo": int(out.ammo)}, "air_looted")
	if int(H.get("id", -1)) == int(floor.id):
		out.stores = mini(int(C5.hospital("stores").doses), int(H.doses))
		H.doses = int(H.doses) - int(out.stores)
	var K: Variant = _wing().Craft13
	for c in _wing().crafts_of(w, int(floor.id)):
		if not c.state in ["stowed", "service", "repair", "tow", "deck"]:
			continue
		if machine:
			out.craft = int(c.id)
			K.lose(w, c, "sabotage", by)
			break
		if (c.am as Dictionary).values().any(func(n): return int(n) > 0):
			out.craft = int(c.id)
			for part in c.am:
				c.am[part] = 0
			c.armed = false
			break
	if int(out.ammo) > 0 or int(out.stores) > 0 or int(out.craft) >= 0:
		AirTube13._emit(w, "AirFloorLooted", tube, {"floor_id": int(floor.id), "by": by, "destroyed": machine}.merged(out))


## The floor is a bare cavern again; what stood and lay in it is lost, and its shaft is filled. Aircraft outside look for another home.
static func wreck(w: SimWorld, tube: Dictionary, floor: Dictionary, by: int) -> void:
	var type := String(floor.room.full13)
	var entrance: Dictionary = w.entities[int(tube.bunker)]
	var S: Dictionary = w.sys_state[_wing().KEY].floors
	var H: Dictionary = _wing().Hospital13.of(w, int(tube.bunker))
	if S.has(int(floor.id)):
		_wing()._drop_floor(w, S[int(floor.id)], by)
	if int(H.get("id", -1)) == int(floor.id):
		_wing().Hospital13._drop(w, H, by)
	floor.erase("room")
	var rec: Dictionary = w.sys_state.network13.bunkers.get(int(tube.bunker), {})
	for sid in C5.FLOORS[type].get("rises", []):
		if rec.has("shafts"):
			rec.shafts = (rec.shafts as Array).filter(func(s): return String(s.name) != String(FloorTypes13.SHAFTS[sid].name))
	for part in [_wing().Basilisk13, _wing().Stores13, _wing().Furies13, _wing().Hospital13]:
		part._sync(w)
	AirTube13._sync_shaft(w, tube)
	U._track(w, entrance)
	AirTube13._emit(w, "AirFloorWrecked", tube, {"floor_id": int(floor.id), "floor_type": type, "by": by})


# ---------------------------------------------------------------- read side
## What of `victim`'s air wing side fid may aim at: only what it has found. [{what, id, bunker, cells}].
static func targets(w: SimWorld, fid: int, victim: int) -> Array:
	var out := AirTube13.targets(w, fid, victim)
	if not _wing().on(w):
		return out
	var ways: Dictionary = _wing().Basilisk13.all(w)
	for id in _wing()._ids(ways):
		var r: Dictionary = ways[id]
		if int(r.owner) == victim and w.entities.has(int(r.portal)) and AirTube13.seen_by(w, fid, w.entities[int(r.portal)]):
			out.append({"what": String(r.lane), "id": int(r.portal), "bunker": int(r.bunker), "cells": [w.entities[int(r.portal)].cell]})
	return out
