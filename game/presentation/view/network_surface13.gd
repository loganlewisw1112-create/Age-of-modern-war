extends RefCounted
## G13 LOG-01a: what is known of the player's bored links for the map (CONTRACTS C13, C11): which tiles are dug and lined, where a link is cut, what drives in it, and the middle line of its
## route. Draws nothing itself: tunnel_holo13.gd shows it while the player has the tunnel map on.

const KEY := "network13"


## What one side has: [{id, ends: the bunkers at a and b, cells: Array[Vector2i], dug: int, state, lined, head: int, cut: int}].
## `dug` = how many route cells (from `from_end`) are bored; head = index of the growing end (-1 when none); cut = index or -1.
static func segments(w, fid: int) -> Array:
	var out: Array = []
	if w == null or not w.sys_state.has(KEY):
		return out
	var net: Dictionary = w.sys_state[KEY]
	var ids: Array = net.links.keys()
	ids.sort()
	for id in ids:
		var link: Dictionary = net.links[id]
		var pa: Dictionary = net.portals.get(int(link.a), {})
		var ea: Dictionary = w.entities.get(int(pa.get("bunker", -1)), {})
		var pb: Dictionary = net.portals.get(int(link.b), {})
		var eb: Dictionary = w.entities.get(int(pb.get("bunker", -1)), {})
		if not ((not ea.is_empty() and int(ea.owner) == fid) or (not eb.is_empty() and int(eb.owner) == fid)):
			continue
		var cells: Array = link.route
		var n := cells.size()
		var state := String(link.state)
		var rec := {"id": int(id), "ends": [int(pa.get("bunker", -1)), int(pb.get("bunker", -1))], "cells": cells, "dug": n, "state": state, "lined": bool(link.get("lined", false)), "head": -1, "cut": -1, "from_b": false,
			"lined_n": n if bool(link.get("lined", false)) else 0, "lined_from_b": false, "riders": riders(w, int(id), fid)}
		if state == "open" and link.has("lining"):   # B-029: the lined part grows tile by tile from the end the Atlas started at
			rec.lined_n = clampi(int(link.lining.get("done", 0)), 0, n)
			rec.lined_from_b = int(link.lining.get("from", -1)) == int(link.b)
		if state == "boring" and link.has("bore"):
			var bore: Dictionary = link.bore
			var from_b := int(bore.from) == int(link.b)
			var done := clampi(int(bore.done), 0, n)
			rec.from_b = from_b
			if bore.has("span"):   # a re-bore: the line is dug except the span, which grows
				rec.dug = n
				rec.head = clampi(done, 0, n - 1)
			else:
				rec.dug = done + 1
				rec.head = clampi(done, 0, n - 1) if not from_b else clampi(n - 1 - done, 0, n - 1)
		if link.has("cut"):
			rec.cut = clampi(int(link.cut.get("at", n / 2)), 0, n - 1)
		out.append(rec)
	return out


## B-146: the side's vehicles inside link `link_id` now: [{id: the trip, at: 0..1000 along the route from end a, held: bool, loaded: bool, toward_b: bool}].
static func riders(w, link_id: int, fid: int) -> Array:
	var out: Array = []
	var net: Dictionary = w.sys_state[KEY]
	var link: Dictionary = net.links.get(link_id, {})
	var span := maxi(1, int(link.get("length", 1)) * 1000)
	var ids: Array = net.get("trips", {}).keys()
	ids.sort()
	for id in ids:
		var trip: Dictionary = net.trips[id]
		if int(trip.owner) != fid or not String(trip.phase) in ["in_link", "held", "returning"] or (trip.get("unit", {}) as Dictionary).is_empty() \
				or SimWorld.Network13.Trips13.link_of(trip) != link_id:
			continue
		var cargo: Dictionary = SimWorld.Network13.Trips13.goods_of(trip.unit)
		out.append({"id": int(id), "at": clampi(int(trip.pos) * 1000 / span, 0, 1000), "held": String(trip.phase) == "held", "loaded": not cargo.is_empty(),
			"toward_b": int(trip.dir) > 0})
	return out


## Indexes of the route cells to draw as bored: the first `dug` from the start end (or the last `dug` for a bore from b).
static func dug_indexes(rec: Dictionary) -> Array:
	var n: int = (rec.cells as Array).size()
	var out: Array = []
	for i in mini(int(rec.dug), n):
		out.append(n - 1 - i if bool(rec.from_b) else i)
	return out


## Indexes of the route cells drawn lined: the whole line once lined, else the first `lined_n` from the end the lining started at.
static func lined_indexes(rec: Dictionary) -> Array:
	var n: int = (rec.cells as Array).size()
	var out: Array = []
	for i in mini(int(rec.get("lined_n", n if bool(rec.get("lined", false)) else 0)), n):
		out.append(n - 1 - i if bool(rec.get("lined_from_b", false)) else i)
	return out


## The route is a 4-connected staircase; drawn as it is, it zigzags on screen. The centre line is the staircase averaged
## three times over shrinking windows of cells (ends pinned on the entrances): a gentle bend that still follows the tiles.
static func smooth(cells: Array) -> Array:
	var pts: Array = []
	for c in cells:
		pts.append(Vector2(c) + Vector2(0.5, 0.5))
	for win in [7, 5, 4]:
		pts = _avg(pts, win)
	return pts


static func _avg(pts: Array, win: int) -> Array:
	var n := pts.size()
	var out: Array = []
	for i in n:
		var k := mini(win, mini(i, n - 1 - i))   # symmetric, so the ends stay pinned
		var sum := Vector2.ZERO
		for j in range(i - k, i + k + 1):
			sum += pts[j] as Vector2
		out.append(sum / float(2 * k + 1))
	return out
