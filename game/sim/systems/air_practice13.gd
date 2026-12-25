extends RefCounted
## G13 slice 5, practice13_s5: Bunker 1 dug down with all air floors, tube, portal and pad, three Wyverns and two Gryphons in their hangars and a squad in reserve.
## A base to test on; the full practice match comes later in the slice. Its numbers are PROVISIONAL.

const U = preload("res://sim/systems/understrike11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")

const START := {"credits": 20000, "ore": 4000, "fuel": 3000, "ammo": 1500, "timber": 1500}
const CRAFTS := {"air_wyvern": 3, "air_gryphon": 2}
const TROOPS := 8


static func setup(w: SimWorld, fid: int, a: Dictionary) -> void:
	w.factions[fid].stage = maxi(int(w.factions[fid].stage), C5.STAGE)
	w.credit(fid, START, "network13_practice")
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
	AirWing13._sync(w)
	for type in C5.ORDER:
		for f in w.sys_state[AirWing13.KEY].floors.values():
			if String(f.type) == type:
				for i in int(CRAFTS.get(type, 0)):
					AirWing13.Craft13.add(w, f, String(C5.factory(type).craft), AirWing13.free_place(w, f))
	var ids: Array = []
	for i in TROOPS:
		ids.append(w.spawn_unit("rifleman", fid, a.pos))
	U.quarter_squad(w, a, ids)
