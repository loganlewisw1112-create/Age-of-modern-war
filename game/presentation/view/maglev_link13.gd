extends RefCounted
## G13 slice 9: what tunnel_holo13.gd shows of the player's maglev lines and of the trains on them, at the place the simulation has them (4 m a tile). A train that is with its nose in
## the throat has only the cars that are still under the open line. Only the viewer's own. Draws nothing itself.

const Rail13 = preload("res://sim/systems/rail13.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const NOSE := 5.0                # tiles of the engine car (20 m) and of a car with its gap (18.6 m)
const CAR := 4.65


## The side's maglev tracks: {id, cells, laid, cut: tile numbers, head: the tile a crew works at or -1, crew: is one at work, mend: at a cut}.
static func lines(w, fid: int) -> Array:
	var out: Array = []
	for id in Rail13.sorted(w.sys_state.rail13.tracks):
		var tk: Dictionary = w.sys_state.rail13.tracks[id]
		var link: Dictionary = w.sys_state.network13.links.get(int(id), {})
		if int(tk.owner) != fid or link.is_empty() or String(tk.kind) != "maglev" or (link.route as Array).is_empty():
			continue
		var n: int = (link.route as Array).size()
		var done := int(tk.done)
		var whole := done >= int(tk.length)
		var cut: Array = (tk.get("cut", []) as Array).map(func(i): return clampi(int(i), 0, n - 1))
		var from_a := int(tk.get("start", tk.from)) == int(tk.a)
		var laid: Array = []
		for i in mini(done + (1 if whole else 0), n):
			var k := i if from_a else n - 1 - i
			if not cut.has(k):
				laid.append(k)
		var head := -1
		if bool(tk.laying):
			head = int(cut[0]) if whole and not cut.is_empty() else (done if from_a else n - 1 - done)
		out.append({"id": int(id), "cells": (link.route as Array).duplicate(), "laid": laid, "cut": cut, "head": clampi(head, -1, n - 1), "mend": whole and not cut.is_empty()})
	return out


## The side's maglev trains inside links: at = tiles from end a, dir 1 = towards b.
static func trains(w, fid: int) -> Array:
	var out: Array = []
	for id in Rail13.sorted(w.sys_state.rail13.trains):
		var tr: Dictionary = w.sys_state.rail13.trains[id]
		if not Maglev13.is_maglev(tr) or int(tr.owner) != fid or int(tr.lk) < 0 or not w.sys_state.network13.links.has(int(tr.lk)):
			continue
		out.append({"id": int(id), "link": int(tr.lk), "at": float(tr.pos) / 1000.0, "dir": int(tr.dir), "held": String(tr.state) == "held",
			"loads": (tr.cars as Array).map(func(c): return loaded(c)), "cells": (w.sys_state.network13.links[int(tr.lk)].route as Array).duplicate()})
	return out


static func loaded(c: Dictionary) -> bool:
	return (c.goods as Dictionary).values().any(func(n): return int(n) > 0) or not (c.units as Array).is_empty() or not (c.squad as Array).is_empty() \
		or not Maglev13.MagModules13.car_crafts(c).is_empty() or int(Maglev13.Squads13.seats_taken(c)) > 0


## The pieces of a train on its line: [[from, to] in tiles, one a car, [] for one that is still or already in the throat].
static func pieces(at: float, dir: int, cars: int, n: int) -> Array:
	var out: Array = []
	var front := at
	for i in cars:
		var long := NOSE if i == 0 else CAR
		var a := clampf(front - 0.1 * dir, 0.0, n - 1.0)
		var b := clampf(front - (long - 0.1) * dir, 0.0, n - 1.0)
		out.append([a, b] if absf(a - b) > 0.05 else [])
		front -= long * dir
	return out
