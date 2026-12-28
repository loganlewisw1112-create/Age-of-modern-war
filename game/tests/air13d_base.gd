extends "res://tests/air13c_base.gd"
## Shared fixture of the medevac and raid tests (AIR-06, AIR-12, DEF-07): the bunker of air13c_base with the Seraph floor on B4 and the hospital floor on B7.

const Seraph13 = preload("res://sim/systems/air_seraph13.gd")
const Hospital13 = preload("res://sim/systems/air_hospital13.gd")
const Attack13 = preload("res://sim/systems/air_attack13.gd")
const Medical = preload("res://sim/systems/medical.gd")
const Q := 3   # the Seraph floor
const H7 := 6  # the hospital floor


## A bunker with the wing, the Seraph floor with its portal and `n` aircraft, and with `beds` the hospital floor with full shelves.
func _medics(w: SimWorld, n := 2, beds := true, pad := true) -> Dictionary:
	var e := _full(w, [], pad)
	_dig(w, e, 7)
	AirTube13.build_floor_now(w, e, e.understrike_floors[Q], "air_seraph")
	AirWing13._sync(w)
	check(Basilisk13.ramp_now(w, _floor_id(e, Q)), "cradle portal placed")
	if beds:
		AirTube13.build_floor_now(w, e, e.understrike_floors[H7], "air_hospital")
		Hospital13.fill_now(w, int(e.id))
	_fac(w, e, Q).owed = 0
	for i in n:
		_craft(w, e, Q)
	return e


func _hosp(w: SimWorld, e: Dictionary) -> Dictionary:
	return Hospital13.of(w, int(e.id))


func _seraph(w: SimWorld, e: Dictionary, i := 0) -> Dictionary:
	return AirWing13.crafts_of(w, _floor_id(e, Q))[i]


## `n` wounded soldiers around `at`, in rows; their ids.
func _hurt(w: SimWorld, at: Vector2, n: int, left := -1, fid := 0) -> Array:
	var ids: Array = []
	for i in n:
		var id := w.spawn_unit("rifleman", fid, at + Vector2(i % 4, i / 4) * 0.8)
		w.entities[id].hp = 0.0
		check(Medical.on_zero_hp(w, w.entities[id]), "a soldier down is wounded, not dead")
		if left >= 0:
			w.sys_state.medical.wounded[id] = left
		ids.append(id)
	return ids


## Every place this soldier is in: exactly one while he lives.
func _where(w: SimWorld, id: int) -> Array:
	var out: Array = []
	if w.entities.has(id):
		out.append("outside")
	for c in w.sys_state[AirWing13.KEY].crafts.values():
		if (Craft13.unit_of(w, c).get("cargo", []) as Array).any(func(u): return int(u.id) == id):
			out.append("aboard")
	for u in Hospital13.units(w):
		if int(u.id) == id:
			out.append("hospital")
	for b in w.entities.values():
		if (b.get("understrike_infantry", []) as Array).any(func(u): return int(u.id) == id):
			out.append("reserve")
	return out


## Runs n ticks (or until done) and checks each tick that every one of `ids` is in one place, or died with an event. Returns the dead.
func _care(w: SimWorld, ids: Array, n: int, done := Callable()) -> Array:
	var dead: Array = []
	var all: Array = []
	evs = w.events.duplicate()   # what a test did to them just before
	for i in n + 1:
		if i > 0:
			_go(w, 1)
		all.append_array(evs)
		for ev in evs:
			if ev.type == "EntityDestroyed" and ids.has(int(ev.id)):
				dead.append(int(ev.id))
		for id in ids:
			var at := _where(w, id)
			if at.size() != (0 if dead.has(id) else 1):
				check(false, "soldier %d is in %s at tick %d (dead: %s)" % [id, at, w.tick, dead.has(id)])
				evs = all
				return dead
		if done.is_valid() and done.call():
			break
	evs = all
	return dead


## Those of `ids` who are in the bunker's reserve (its own guards are there too).
func _reserve(e: Dictionary, ids: Array) -> Array:
	return (e.get("understrike_infantry", []) as Array).map(func(u): return int(u.id)).filter(func(id): return ids.has(id))
