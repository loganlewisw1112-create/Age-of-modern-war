extends "res://tests/test_base.gd"
## G13 slice 8 (test_back13 for every unit there is): each unit is made and put away in the same tick and comes back in mixed order; every
## system's lists then equal lists built from nothing. From the second code review of 2026-12-25.
const KEYS := ["g4b_sub", "g5_sub", "mg6_sub", "airdef_sub", "auras_scan", "bearer61"]
const Airdef = preload("res://sim/systems/airdef.gd")
const Bearer = preload("res://sim/systems/ammo_bearer.gd")


func _lists(w: SimWorld) -> Dictionary:
	Airdef.sub_state(w)
	Bearer._ids(w)
	var out := {}
	for k in KEYS:
		var st = w.cache.get(k)
		if st == null:
			continue
		for f in st:
			if not f in ["defs", "charges", "heal", "fullcd", "next_id", "next", "nid"]:
				var v = st[f]
				if f == "act":   # a set: its order is no result, the tick sorts it or not is checked by reading
					v = v.keys()
					v.sort()
				out[k + "." + String(f)] = str(v)
	return out


func test_every_unit_comes_back_into_every_list() -> void:
	var w := make_world({"strike13": true})
	w.spawn_unit("mbt", 0, Vector2(10.5, 10.5))
	w.run_ticks(2)
	var all := []
	var i := 0
	for def in Content.ids("units"):
		var id := w.spawn_unit(def, 0, Vector2(8.5 + 2 * (i % 24), 14.5 + 2 * (i / 24)))
		var e = w.entities.get(id)
		i += 1
		if e == null:
			continue
		if Content.unit(def).has("drone_team"):
			e.infil_until = 999999
		all.append(e)
	for e in all:
		w.entities.erase(int(e.id))
	SimWorld.Transport._invalidate(w)
	w.run_ticks(2)
	_lists(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in range(all.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var t = all[k]
		all[k] = all[j]
		all[j] = t
	for e in all:
		SimWorld.Transport._reinsert(w, [e])
	var had := _lists(w)
	for k in KEYS:
		w.cache.erase(k)
	w.run_ticks(1)
	var fresh := _lists(w)
	check(all.size() > 100 and fresh.values().filter(func(x): return x.length() > 4).size() > 10, "%d units, lists that hold something" % all.size())
	for k in fresh:
		check(had.get(k) == fresh[k], "%s: %s, from nothing %s" % [k, str(had.get(k)).left(150), str(fresh[k]).left(150)])
