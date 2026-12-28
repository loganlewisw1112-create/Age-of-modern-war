extends "res://tests/air13_base.gd"
## Shared fixture of the aircraft tests (test_air_wing13*, later the other aircraft): a bunker with tube, portal and pad, the Gryphon floor on B5 and the Wyvern
## floor on B6. AirWing13.check runs with every tick's count_check.

const Craft13 = preload("res://sim/systems/air_craft13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const G := 4
const W := 5

var evs: Array = []


func _base(w: SimWorld, pad := true, at := -1) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0] if at < 0 else w.entities[at]
	_fit(w, e, pad)
	return e


func _fit(w: SimWorld, e: Dictionary, pad := true) -> void:
	_dig(w, e, 6)
	check(AirTube13.build_now(w, e, 5, pad), "tube placed")
	AirTube13.build_floor_now(w, e, e.understrike_floors[G], "air_gryphon")
	AirTube13.build_floor_now(w, e, e.understrike_floors[W], "air_wyvern")
	for key in ["ammo", "fuel"]:
		w.factions[0].stock[key] = int(w.factions[0].stock.get(key, 0)) + 20000
	AirWing13._sync(w)


func _fac(w: SimWorld, e: Dictionary, floor: int) -> Dictionary:
	return w.sys_state[AirWing13.KEY].floors[_floor_id(e, floor)]


func _craft(w: SimWorld, e: Dictionary, floor: int) -> Dictionary:
	var f := _fac(w, e, floor)
	return Craft13.add(w, f, String(C5.factory(String(f.type)).craft), AirWing13.free_place(w, f))


func _to(c: Dictionary, type: String, extra := {}) -> Dictionary:
	return {"type": type, "issuer": int(c.owner), "craft_ids": [int(c.id)]}.merged(extra, true)


func _fly(c: Dictionary, kind: String, extra := {}) -> Dictionary:
	return _to(c, "air_mission", {"kind": kind}.merged(extra, true))


func _go(w: SimWorld, n: int, done := Callable()) -> void:
	evs = _run(w, n, done)


func _seen(type: String) -> int:
	return _count(evs, type)


func _until(w: SimWorld, n: int, what: String, done: Callable) -> bool:
	_go(w, n, done)
	return check(done.call(), "%s within %d ticks" % [what, n])


## Open ground `d` tiles from the bunker toward the middle of the map.
func _spot(w: SimWorld, e: Dictionary, d: float) -> Vector2:
	var mid := Vector2(w.map.w, w.map.h) / 2.0
	var dir := (mid - Vector2(e.pos)).normalized()
	return Vector2(w.cell_of(Vector2(e.pos) + dir * d)) + Vector2(0.5, 0.5)


## An enemy building of side 1 there, with a watcher of side 0 so that it is seen.
func _target(w: SimWorld, at: Vector2, def := "generator", hp := 4000.0) -> Dictionary:
	var t: Dictionary = w.entities[w.spawn_building(def, 1, w.cell_of(at), true)]
	t.hp = hp
	t.max_hp = maxf(hp, float(t.max_hp))
	w.spawn_unit("recon", 0, at + Vector2(0, 6))
	w.run_ticks(2)
	return t


## [tick, state, act, leg] each time one of them changes.
func _track_states(w: SimWorld, c: Dictionary, n: int, done := Callable()) -> Array:
	var out: Array = []
	var last := ""
	for i in n:
		_go(w, 1)
		var now := "%s %s %s" % [c.state, c.act, c.leg]
		if now != last:
			out.append([w.tick, now])
			last = now
		if done.is_valid() and done.call():
			break
	return out


func _squad(w: SimWorld, e: Dictionary, n: int, def := "rifleman") -> Array:
	var ids: Array = []
	for i in n:
		ids.append(w.spawn_unit(def, 0, e.pos))
	Understrike.quarter_squad(w, e, ids)
	return ids
