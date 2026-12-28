extends "res://tests/wing13_base.gd"
## Shared fixture of the uncrewed aircraft tests: one bunker with the Basilisk floor on B2, and on demand Furies (B7) and deep stores (B8) under the Gryphon and Wyvern floors.

const Basilisk13 = preload("res://sim/systems/air_basilisk13.gd")
const Furies13 = preload("res://sim/systems/air_furies13.gd")
const Drones13 = preload("res://sim/systems/air_drones13.gd")
const Stores13 = preload("res://sim/systems/air_stores13.gd")
const Strikes = preload("res://sim/systems/strikes.gd")
const B := 3
const F := 6
const S := 7


## `floors`: which of "air_basilisk", "air_furies", "air_stores" it gets beside Gryphon and Wyvern.
func _full(w: SimWorld, floors := ["air_basilisk"], pad := true) -> Dictionary:
	var e := _base(w, pad)
	if floors.has("air_basilisk"):
		AirTube13.build_floor_now(w, e, e.understrike_floors[B], "air_basilisk")
		AirWing13._sync(w)
		check(Basilisk13.ramp_now(w, _floor_id(e, B)), "ramp portal placed")
	if floors.has("air_furies") or floors.has("air_stores"):
		_dig(w, e, 8)
		check(AirTube13.build_now(w, e, 6, pad), "tube down to B7")
		if floors.has("air_furies"):
			AirTube13.build_floor_now(w, e, e.understrike_floors[F], "air_furies")
			Furies13._sync(w)
		if floors.has("air_stores"):
			AirTube13.build_floor_now(w, e, e.understrike_floors[S], "air_stores")
			Stores13._sync(w)
	SimWorld.Movement.rebuild_nav(w)   # the fixture turned the map to grass after its paths were made; a loaded match makes them new
	w.factions[0].pop_cap = 500
	w.factions[0].pop_cap_floor = 500
	return e


## An order to a floor of the bunker.
func _fl(e: Dictionary, floor: int, type: String, extra := {}) -> Dictionary:
	return _air(e, type, {"floor_id": _floor_id(e, floor)}.merged(extra, true))


func _fury(w: SimWorld, e: Dictionary) -> Dictionary:
	return Furies13.floor_of(w, _floor_id(e, F))


func _hawks(w: SimWorld, e: Dictionary, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(_craft(w, e, B))
	return out


## Where two states differ first (for reading a failure).
func _diff(a: Variant, b: Variant, at: String) -> String:
	if typeof(a) != typeof(b):
		return "%s: %s | %s" % [at, str(a).left(200), str(b).left(200)]
	if a is Dictionary:
		for k in a.keys() + b.keys():
			if not a.has(k) or not b.has(k):
				return "%s/%s only in %s" % [at, k, "loaded" if a.has(k) else "live"]
			var d := _diff(a[k], b[k], "%s/%s" % [at, k])
			if d != "":
				return d
		return ""
	if a is Array:
		if a.size() != b.size():
			return "%s: sizes %d | %d" % [at, a.size(), b.size()]
		for i in a.size():
			var d := _diff(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s: %s | %s" % [at, str(a).left(200), str(b).left(200)]


## Runs this match and one loaded from a save made now side by side for n ticks; every hash must be the same.
func _saved_same(w: SimWorld, n: int, what: String) -> void:
	var path := "user://air13c-%s.sav" % what
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "loads"):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % what)
	for i in 25:   # tick by tick first, to see where they part
		_go(w, 1)
		loaded.run_ticks(1)
		if not check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash %d ticks on" % [what, i + 1]):
			print("AIR13C_DIFF ", _diff(loaded.to_dict().sys_state, w.to_dict().sys_state, ""), " || ", _diff(loaded.to_dict(), w.to_dict(), ""))
			return
	for i in n / 25:
		_go(w, 25)
		loaded.run_ticks(25)
		if not check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash %d ticks on" % [what, (i + 1) * 25]):
			print("AIR13C_DIFF ", _diff(loaded.to_dict(), w.to_dict(), ""))
			return
	check_eq(Network13.count_check(loaded), [], "%s: sound" % what)
