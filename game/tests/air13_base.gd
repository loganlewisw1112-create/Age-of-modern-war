extends "res://tests/rail13_base.gd"
## Shared fixture of the slice 5 tests: the slice 4 bunkers (grass, Stage 10, money) with the air wing on, and deeper floors on demand.

const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const FT = preload("res://sim/systems/floor_types13.gd")


const AirWing13 = preload("res://sim/systems/air_wing13.gd")


## `known`: side 0 has done all the air wing's research (AIR-10 has its own tests).
func _air_world(overrides := {}, known := true) -> SimWorld:
	var w := _world({"airwing13": true}.merged(overrides, true))
	if known:
		w.factions[0].research.done.append_array(AirWing13.projects(w, 0))
	return w


## Digs bunker `e` down to `n` floors, at once.
func _dig(w: SimWorld, e: Dictionary, n: int) -> void:
	while (e.understrike_floors as Array).size() < n:
		var depth: int = e.understrike_floors.size() + 1
		e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))


func _tube(w: SimWorld, e: Dictionary) -> Dictionary:
	return AirTube13.tube_of(w, int(e.id))


func _air(e: Dictionary, type: String, extra := {}) -> Dictionary:
	return {"type": type, "issuer": int(e.owner), "building_id": int(e.id)}.merged(extra, true)


func _floor_id(e: Dictionary, i: int) -> int:
	return int(e.understrike_floors[i].id)
