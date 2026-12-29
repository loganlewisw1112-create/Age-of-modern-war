extends RefCounted
## G13 slice 2 DEF-01 raids on links (s2-contracts D12, D13; CONTRACTS C6, C7; decision 16). Only with G13 on (Network13.tick).
## Discovery: a side finds a link only by a signature cell under today's visibility rule (a raider within 6 tiles that sees the
## cell, as G12's _detect_raids sees an approach): the working face of a bore, lining or clearing; the cell under each trip in the
## link; or the link of a portal on a floor the side raids or holds. Nothing else reveals a link; seen never decays (slice 2).
## Raid: RAIDERS or more raiders of one side round a cell of a SEEN usable link -> every SABOTAGE_TICKS a hit: the first cuts it
## ("sabotage", blocked) or, lined, damages it (never below 1 hp); a blocked unlined link kept under attack collapses at 0 hp.
## A carrier held within LOOT_CELLS of the raid cell for LOOT_TICKS: Human B loots its goods and leaves it; the Machine destroys it
## and its cargo (one Network13UnitsLost). The raid AI never issues an order: this is the sim acting for the raiders' presence.
## State: network13.seen {fid: {link_id: tick}}, network13.link_raids {link_id: {owner, cell, since, strength, near}}.
## Scans run every RAID_SCAN_TICKS per link, staggered by link id; every loop is in ascending id order.
## Calls back into G13 through SimWorld.Network13 (no cyclic preload).

const Food12 = preload("res://sim/systems/food12.gd")

const KEY := "network13"
const RAID_SCAN_TICKS := 20   # PROVISIONAL (D12 PROPOSED)
const SABOTAGE_TICKS := 200   # PROVISIONAL (D12 PROPOSED); a multiple of RAID_SCAN_TICKS, so hits land on the link's scan ticks
const LOOT_TICKS := 200       # PROVISIONAL (D12 PROPOSED); counted from the first tick a carrier stands in reach, checked every tick
const RANGE_SQ := 36.0        # today's rule: _detect_raids' `distance := 36.0` (understrike11.gd:718)
const RAIDERS := 3            # _detect_raids starts a floor raid at 3 attackers of one side
const LOOT_CELLS := 2
const DAMAGE_PER_RAIDER := 50
const EARSHOT := 15.0         # tiles round a link beyond which no raider hears or hits it: more than the loudest borer's reach (Signature13: 9 tiles at 150 percent) and RANGE_SQ
const LOOTED := "network13_cargo_looted"


static func _net(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## Network13.tick, after Freight13 and FullFloor13 (only when the network is on).
static func tick(w: SimWorld) -> void:
	if not w.sys_state.has(KEY):
		return
	var net := _net(w)
	if net.links.is_empty():
		return
	var scan: Array = []
	for lid in _sorted(net.links):
		if w.tick % RAID_SCAN_TICKS == int(lid) % RAID_SCAN_TICKS:
			scan.append(lid)
	if not scan.is_empty():
		var sides := _near(w, scan.map(func(lid): return _reach_box(net.links[lid].get("route", []))))
		for lid in scan:
			if net.links.has(lid):
				_scan(w, net.links[lid], sides)
	if not net.get("link_raids", {}).is_empty():
		_tick_carriers(w, net)


## True when side fid has found link link_id (sys_state.network13.seen[fid][link_id]).
static func seen(w: SimWorld, fid: int, link_id: int) -> bool:
	return w.sys_state.get("network13", {}).get("seen", {}).get(fid, {}).has(link_id)


# ---------------------------------------------------------------- raiders: the filter of _detect_raids
## The same unit filter as Understrike11._detect_raids (understrike11.gd:708-716), copied: a unit of a live AI side of Human B
## or the Machine, not allied to the victim, not air, not garrisoned. test_raids13 compares both on one world.
static func is_raider(w: SimWorld, unit: Dictionary, victim: int) -> bool:
	var fid := int(unit.owner)
	if not w.ai_state.has(fid) or w.is_ally(fid, victim):
		return false
	return _candidate(w, unit)


static func _candidate(w: SimWorld, unit: Dictionary) -> bool:
	var fid := int(unit.owner)
	if not w.ai_state.has(fid) or not w.factions.has(fid):
		return false
	if w.factions[fid].faction_def not in ["human_b", "machine"]:
		return false
	var def := Content.unit(unit.def)
	return def.get("move_class") != "air" and not unit.has("garrisoned_in")


## {fid: [unit]} of every unit that passes the filter before the victim's ally check (once per scanning tick).
static func _candidates(w: SimWorld) -> Dictionary:
	var sides := {}
	for unit in SimWorld.SimIndex.of(w, "unit"):
		if _candidate(w, unit):
			var fid := int(unit.owner)
			if not sides.has(fid):
				sides[fid] = []
			sides[fid].append(unit)
	return sides


## Everything within EARSHOT of a route.
static func _reach_box(route: Array) -> Rect2:
	if route.is_empty():
		return Rect2()
	var lo := Vector2(route[0])
	var hi := lo
	for c in route:
		lo = lo.min(Vector2(c))
		hi = hi.max(Vector2(c))
	return Rect2(lo, hi - lo + Vector2.ONE).grow(EARSHOT)


## _candidates, but only the units that stand in one of the boxes (slice 9 NET-06: at ten bunkers each scan went through a thousand units that no link could hear).
static func _near(w: SimWorld, boxes: Array) -> Dictionary:
	var sides := {}
	var all := Rect2()
	for box in boxes:
		if box.has_area():
			all = all.merge(box) if all.has_area() else box
	if not all.has_area():
		return sides
	var by_owner: Dictionary = SimWorld.SimIndex.units_by_owner(w)
	for fid in by_owner:
		if not w.ai_state.has(fid) or not w.factions.has(fid) or not String(w.factions[fid].faction_def) in ["human_b", "machine"]:
			continue
		var list: Array = []
		for unit in by_owner[fid]:
			var p: Vector2 = unit.pos
			if all.has_point(p) and boxes.any(func(box): return box.has_point(p)) and _candidate(w, unit):
				list.append(unit)
		if not list.is_empty():
			sides[int(fid)] = list
	return sides


static func _owner(w: SimWorld, link: Dictionary) -> int:
	if link.has("owner"):
		return int(link.owner)
	var portal: Dictionary = _net(w).portals.get(int(link.a), {})
	return int(w.entities.get(int(portal.get("bunker", -1)), {}).get("owner", -1))


static func _center(link: Dictionary, i: int) -> Vector2:
	return Vector2(link.route[i]) + Vector2(0.5, 0.5)


# ---------------------------------------------------------------- one link's scan
static func _scan(w: SimWorld, link: Dictionary, sides: Dictionary) -> void:
	var route: Array = link.get("route", [])
	if route.is_empty() or String(link.get("state", "")) == "severed":
		return
	var owner := _owner(w, link)
	_seen_by_floors(w, link, owner)
	var cells := _signature_cells(w, link)
	for fid in _sorted(sides):
		if int(fid) == owner or w.is_ally(int(fid), owner) or seen(w, int(fid), int(link.id)) or cells.is_empty():
			continue
		if _hears(w, int(fid), sides[fid], link, cells):
			_mark_seen(w, int(fid), int(link.id))
	_raid(w, link, owner, sides)


## Signature (c): the link of a portal on a floor that side raids or holds.
static func _seen_by_floors(w: SimWorld, link: Dictionary, owner: int) -> void:
	for end in [int(link.a), int(link.b)]:
		var floor := _portal_floor(w, end)
		var by := int(floor.get("raid", {}).get("owner", floor.get("occupied_by", -1)))
		if by >= 0 and by != owner and w.factions.has(by) and not seen(w, by, int(link.id)):
			_mark_seen(w, by, int(link.id))


static func _portal_floor(w: SimWorld, portal_id: int) -> Dictionary:
	var portal: Dictionary = _net(w).portals.get(portal_id, {})
	var entrance: Dictionary = w.entities.get(int(portal.get("bunker", -1)), {})
	if entrance.is_empty():
		return {}
	for floor in entrance.get("understrike_floors", []):
		if int(floor.id) == int(portal.floor_id):
			return floor
	return {}


## Route indices that make noise now: (a) the working face of a bore, re-bore, lining or clearing; (b) the cell under each
## trip inside the link. Sorted, no repeats.
static func _signature_cells(w: SimWorld, link: Dictionary) -> Array:
	var last := int(link.length)
	var cells := {}
	if link.has("bore"):
		var bore: Dictionary = link.bore
		var done := int(bore.done)
		cells[clampi(done if bore.has("span") or int(bore.from) == int(link.a) else last - done, 0, last)] = true
	if link.has("lining"):
		var done := int(link.lining.done)
		cells[clampi(done if int(link.lining.from) == int(link.a) else last - done, 0, last)] = true
	if link.has("clear") and link.has("cut"):
		cells[clampi(int(link.cut.at), 0, last)] = true
	var trips: Dictionary = _net(w).trips
	var Trips13 = SimWorld.Network13.Trips13
	for tid in _sorted(trips):
		var trip: Dictionary = trips[tid]
		if String(trip.get("phase", "")) in Trips13.LINK_PHASES and Trips13.link_of(trip) == int(link.id):
			cells[clampi(int(trip.pos) / 1000, 0, last)] = true
	for i in SimWorld.Network13.Attacks13.signature(w, link):   # slice 4: (c) trains and the track gang
		cells[i] = true
	var out := cells.keys()
	out.sort()
	return out


## Some raider of the side within 6 tiles of a signature cell that its side sees (today's rule).
static func _hears(w: SimWorld, fid: int, units: Array, link: Dictionary, cells: Array) -> bool:
	var reach: Array = SimWorld.Network13.Signature13.reaches(w, link, cells)   # slice 4 DEF-06: a borer's own; RANGE_SQ for all else
	for k in cells.size():
		var at := _center(link, int(cells[k]))
		if not w.is_visible(fid, at):
			continue
		for unit in units:
			if Vector2(unit.pos).distance_squared_to(at) <= float(reach[k]):
				return true
	return false


static func _mark_seen(w: SimWorld, fid: int, link_id: int) -> void:
	var net := _net(w)
	if not net.has("seen"):
		net.seen = {}
	if not net.seen.has(fid):
		net.seen[fid] = {}
	net.seen[fid][link_id] = w.tick
	w.emit("Network13LinkSeen", {"link_id": link_id, "by": fid})   # no owners: the victims do not know (D13)


# ---------------------------------------------------------------- raids
## {fid: {strength, cells: {index: raiders}}} of the raiders within 6 tiles of a visible cell of the link, each counted once at
## its nearest cell (ties: the lower index). Only sides that have seen the link.
static func _forces(w: SimWorld, link: Dictionary, owner: int, sides: Dictionary) -> Dictionary:
	var route: Array = link.route
	var lo := Vector2(route[0])
	var hi := lo
	for c in route:
		lo = Vector2(minf(lo.x, c.x), minf(lo.y, c.y))
		hi = Vector2(maxf(hi.x, c.x), maxf(hi.y, c.y))
	var box := Rect2(lo - Vector2(6.5, 6.5), hi - lo + Vector2(14.0, 14.0))
	var at := PackedVector2Array()
	for i in route.size():
		at.append(_center(link, i))
	var out := {}
	for fid in _sorted(sides):
		if int(fid) == owner or w.is_ally(int(fid), owner) or not seen(w, int(fid), int(link.id)):
			continue
		var per := {}
		var n := 0
		var sees := {}   # route index -> the side sees that cell; asked at most once a scan
		for unit in sides[fid]:
			var p := Vector2(unit.pos)
			if not box.has_point(p):
				continue
			var best := -1
			var dist := RANGE_SQ
			for i in at.size():
				var d := p.distance_squared_to(at[i])
				if d <= dist and (best < 0 or d < dist):
					if not sees.has(i):
						sees[i] = w.is_visible(int(fid), at[i])
					if sees[i]:
						best = i
						dist = d
			if best >= 0:
				per[best] = int(per.get(best, 0)) + 1
				n += 1
		if n > 0:
			out[fid] = {"strength": n, "cells": per}
	return out


static func _raid(w: SimWorld, link: Dictionary, owner: int, sides: Dictionary) -> void:
	var net := _net(w)
	var lid := int(link.id)
	var raids: Dictionary = net.get("link_raids", {})
	var forces := _forces(w, link, owner, sides) if not sides.is_empty() else {}
	if raids.has(lid):
		var rec: Dictionary = raids[lid]
		var force: Dictionary = forces.get(int(rec.owner), {})
		if int(force.get("strength", 0)) < RAIDERS or not (String(link.state) in ["open", "blocked"]):
			raids.erase(lid)   # the raiders left or there is nothing left to hit
			if raids.is_empty():
				net.erase("link_raids")
			return
		rec.strength = int(force.strength)
		if w.tick > int(rec.since) and (w.tick - int(rec.since)) % SABOTAGE_TICKS == 0:
			_hit(w, link, rec)
		return
	if not SimWorld.Network13.Links13.usable(w, link):
		return
	for fid in _sorted(forces):
		if int(forces[fid].strength) < RAIDERS:
			continue
		var cell := _main_cell(forces[fid].cells)
		if not net.has("link_raids"):
			net.link_raids = {}
		net.link_raids[lid] = {"owner": int(fid), "cell": cell, "since": w.tick, "strength": int(forces[fid].strength)}
		w.emit("Network13LinkRaided", {"owners": [owner], "link_id": lid, "attacker": int(fid), "cell": cell})
		return


## The cell with the most raiders (ties: the lower index).
static func _main_cell(per: Dictionary) -> int:
	var best := -1
	for i in _sorted(per):
		if best < 0 or int(per[i]) > int(per[best]):
			best = int(i)
	return best


## One sabotage hit: an open unlined link is cut at the raid cell (blocked; trips ahead held, C7); a lined one, or one already
## blocked, takes DAMAGE_PER_RAIDER x raiders (Links13.damage floors a lined link at 1 hp and collapses an unlined one at 0).
static func _hit(w: SimWorld, link: Dictionary, rec: Dictionary) -> void:
	var Links13 = SimWorld.Network13.Links13
	if String(link.state) == "open" and not bool(link.get("lined", false)):
		Links13.cut(w, int(link.id), "sabotage", int(rec.cell))
	else:
		Links13.damage(w, int(link.id), DAMAGE_PER_RAIDER * int(rec.strength), "sabotage")
		SimWorld.Network13.Attacks13.hit_track(w, link, rec)   # slice 4


# ---------------------------------------------------------------- carriers in reach of a raid
## Every tick while a raid lasts: a carrier inside the raided link within LOOT_CELLS of the raid cell is in reach; after
## LOOT_TICKS in reach Human B loots its goods (once: an empty carrier is left alone), the Machine destroys it and its cargo.
static func _tick_carriers(w: SimWorld, net: Dictionary) -> void:
	var Trips13 = SimWorld.Network13.Trips13
	var raids: Dictionary = net.link_raids
	for lid in _sorted(raids):
		var rec: Dictionary = raids.get(lid, {})
		var link: Dictionary = net.links.get(lid, {})
		if rec.is_empty() or link.is_empty():
			continue
		var near: Dictionary = rec.get("near", {})
		var now := {}
		for tid in _sorted(net.trips):
			var trip: Dictionary = net.trips.get(tid, {})
			if trip.is_empty() or not (String(trip.get("phase", "")) in Trips13.LINK_PHASES) or Trips13.link_of(trip) != int(lid):
				continue
			var unit: Dictionary = trip.get("unit", {})
			if not Trips13.is_carrier(unit) or absi(int(trip.pos) / 1000 - int(rec.cell)) > LOOT_CELLS:
				continue
			now[tid] = int(near.get(tid, w.tick))
			if w.tick - int(now[tid]) >= LOOT_TICKS:
				if _raid_carrier(w, trip, link, rec):
					now.erase(tid)
		if now.is_empty():
			rec.erase("near")
		else:
			rec.near = now


## True when the carrier was destroyed (its trip is gone).
static func _raid_carrier(w: SimWorld, trip: Dictionary, link: Dictionary, rec: Dictionary) -> bool:
	var Trips13 = SimWorld.Network13.Trips13
	var raider := int(rec.owner)
	var unit: Dictionary = trip.unit
	if String(w.factions[raider].faction_def) == "machine":   # decision 16: destroys, never loots or uses (Q15)
		Trips13.destroy_in_link(w, trip, raider, "The Machine destroyed it in the link.", Trips13.RAID_CAUSE)   # A43; link.load kept (D3)
		return true
	var goods: Dictionary = Trips13.goods_of(unit).duplicate()
	if goods.is_empty():
		return false
	var fid := int(unit.owner)
	var taken := {}
	for key in _sorted(goods):
		var n := mini(int(goods[key]), SimWorld.Stock13.ledger(w, fid, String(key)))
		if n <= 0:
			continue
		if String(key) == "food":
			n = Food12.take(w, fid, n, LOOTED)
			Food12.add(w, raider, n, "loot")
		elif w.spend(fid, {String(key): n}, LOOTED):
			w.credit(raider, {String(key): n}, LOOTED)
		else:
			continue
		taken[String(key)] = n
	Trips13.empty_cargo(w, trip)   # the cargo is emptied whatever the ledger held (D6: one truth)
	w.emit("Network13CargoLooted", {"owners": [fid], "trip_id": int(trip.id), "looter": raider, "goods": taken, "link_id": int(link.id)})
	return false
