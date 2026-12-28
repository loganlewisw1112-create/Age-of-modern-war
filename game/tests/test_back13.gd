extends "res://tests/test_base.gd"
## G13 (sim/systems/back13.gd): a unit that was away from the map when the systems with a unit list looked at new units, or while its
## match was loaded, is on those lists again when it comes back: from the UGV Bay, its tunnel, the bunker lift, the R&D Hangar, the
## Anvil's hook. The match and its save stay the same. With G13 off nothing is added.

const BTest = preload("res://tests/test_ugv_bay13.gd")
const JTest = preload("res://tests/test_juggernaut13.gd")
const ATest = preload("res://tests/test_anvil13.gd")
const TTest = preload("res://tests/test_trips13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const G4bMech = preload("res://sim/systems/g4b_mech.gd")
const Airdef = preload("res://sim/systems/airdef.gd")
const LB := "a_ugv_l_breaker"
const HS := "a_ugv_h_skyward"


func _take(t) -> void:
	failures.append_array(t.failures)
	t.failures.clear()


func _again(w: SimWorld) -> SimWorld:
	return ATest.new()._again(w)


## Both matches run n ticks side by side.
func _both(w: SimWorld, z: SimWorld, n: int, what: String) -> void:
	for i in n:
		w.step()
		z.step()
		if z.state_hash() != w.state_hash():
			check(false, "%s: the loaded match differs after %d ticks" % [what, i + 1])
			return
	check(true, what)


func _listed(w: SimWorld, id: int) -> int:
	return G4bMech._state(w).ids.count(id)


## Out of the Bay, stopped, braced: does it stand on its legs and fire?
func _brace_and_fire(w: SimWorld, id: int, what: String) -> void:
	var e: Dictionary = w.entities[id]
	w.submit({"type": "stop", "issuer": 0, "unit_ids": [id]})
	w.run_ticks(3)
	w.submit({"type": "ugv_brace", "issuer": 0, "unit_ids": [id], "on": true})
	w.run_ticks(100)
	check(bool(e.get("deployed", false)), "%s: stands on its legs" % what)
	var foe: Dictionary = w.entities[w.spawn_unit("mbt", 1, Vector2(e.pos) + Vector2(5, 0))]
	foe.order = {"type": "hold"}
	var had := int(e.ammo)
	w.submit({"type": "attack", "issuer": 0, "unit_ids": [id], "target_id": int(foe.id)})
	w.run_ticks(120)
	check(int(e.ammo) < had, "%s: fires (%d rounds, %d before)" % [what, int(e.ammo), had])


func test_breaker_from_the_works_through_the_bay() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	w.submit({"type": "ugv_queue", "issuer": 0, "building_id": int(g[1].id), "item": LB})
	check(bt._until(w, 4000, func(): return not g[3].g.is_empty()) >= 0, "built and taken into the Bay")
	var id := int(g[3].g[0].id)
	w.run_ticks(5)
	var z := _again(w)
	for x in [w, z]:
		x.submit({"type": "ugv_sortie", "issuer": 0, "building_id": int(g[2].id)})
	_both(w, z, 200, "saved in the Bay")
	check(w.entities.has(id), "it is out")
	check_eq(_listed(w, id), 1, "listed once")
	_brace_and_fire(z, id, "loaded match")
	_brace_and_fire(w, id, "running match")
	_both(w, _again(w), 60, "saved after the fight")
	_take(bt)


func test_all_ways_out_of_the_bay() -> void:
	var bt := BTest.new()
	var g := bt._with_bay(2)
	var w: SimWorld = g[0]
	var x: Dictionary = w.entities[w.spawn_building("a_understrike_entrance", 0, Vector2i(48, 44), true)]
	var ids := bt._fill(w, g[2], g[3], LB, 3)
	ids.append_array(bt._fill(w, g[2], g[3], LB, 2, true))
	w.run_ticks(3)
	for id in ids:
		check_eq(_listed(w, id), 0, "not listed while it was never on the map")
	var c := {"type": "ugv_deploy", "issuer": 0, "building_id": int(g[2].id), "exit_id": int(x.id)}
	check_eq(w.preview_command(c), "", "through the tunnel")
	w.submit(c)
	check(bt._until(w, 3000, func(): return ids.any(func(i): return w.entities.has(i))) >= 0, "one came up at the exit")
	w.run_ticks(2)
	check(not ids.all(func(i): return w.entities.has(i)), "others are still inside")
	w.destroy(int(g[2].id), "test")   # they are thrown out
	bt._until(w, 1500, func(): return not w.sys_state.ugv13.has("tun"))
	w.run_ticks(2)
	for id in ids:
		check(w.entities.has(id), "%d is on the map" % id)
		check_eq(_listed(w, id), 1, "listed once")
	var list: Array = G4bMech._state(w).ids.duplicate()
	var sorted := list.duplicate()
	sorted.sort()
	check_eq(list, sorted, "in id order")
	_take(bt)


## A match saved before the fix: the legs' timer stands at its full number, nobody counts it down.
func test_an_old_save_heals() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	var e := bt._unit(w, LB, 0, Vector2(50.5, 40.5))
	w.run_ticks(12)
	e.deployed = false
	e.setup_left = 30
	w.cache.g4b_sub.ids.erase(int(e.id))   # as the running match was
	w.run_ticks(60)
	check(not bool(e.deployed), "the old match: for ever on the way down")
	var z := _again(w)
	z.run_ticks(60)
	check(bool(z.entities[int(e.id)].deployed), "loaded: it stands")
	_take(bt)


## Airdef drops an id the moment the unit is away: the heavy Skyward's radar was gone after a rest in the Bay.
func test_radar_after_the_bay_and_the_hook() -> void:
	var bt := BTest.new()
	var g := bt._with_bay()
	var w: SimWorld = g[0]
	var e := bt._unit(w, HS, 0, Vector2(50.5, 40.5))
	e.ugv13 = {"home": -1, "ln": true}
	w.run_ticks(3)
	check(Airdef.sub_list(w, "radar").has(int(e.id)), "a radar")
	SimWorld.Ugv13.Bay13.store(w, g[2], g[3], e)
	w.run_ticks(3)
	check(not Airdef.sub_list(w, "radar").has(int(e.id)), "none while it is in the Bay")
	SimWorld.Ugv13.Bay13.put_out(w, e, Vector2(50.5, 40.5))
	w.run_ticks(3)
	check_eq(Airdef.sub_list(w, "radar").count(int(e.id)), 1, "a radar again")
	_take(bt)
	var at := ATest.new()
	var y := at._yard()
	w = y[0]
	var t: Dictionary = w.entities[w.spawn_unit(HS, 0, Vector2(30.5, 44.5))]
	w.run_ticks(12)
	check_eq(at._do(w, "anvil_carry", {"unit_ids": [int(y[2].id)], "target_id": int(t.id), "target": Vector2(46.5, 44.5)}), "", "carried")
	check(at._until(w, func(): return not w.entities.has(int(t.id))), "on the hook")
	Airdef.sub_list(w, "radar")
	var z := _again(w)
	_both(w, z, 700, "saved on the hook")
	check(w.entities.has(int(t.id)), "set down")
	check_eq([Airdef.sub_list(w, "radar").count(int(t.id)), Airdef.sub_list(z, "radar").count(int(t.id))], [1, 1], "a radar in both matches")
	_take(at)


func test_juggernaut_saved_in_its_hangar() -> void:
	var jt := JTest.new()
	var g := jt._hangar()
	var w: SimWorld = g[0]
	var j: Dictionary = w.entities[w.spawn_unit("a_juggernaut", 0, Vector2(40.5, 44.5))]
	var id := int(j.id)
	w.run_ticks(3)
	check_eq(_listed(w, id), 1, "it crushes")
	j.hp = float(j.max_hp) - 200.0
	jt._do(w, "jugg_repair", {"unit_ids": [id], "building_id": int(g[1].id)})
	check(jt._until(w, func(): return g[2].has("in"), 3000), "in the hangar")
	var z := _again(w)
	z.run_ticks(1)
	w.run_ticks(1)
	check_eq(_listed(z, id), 0, "the loaded match does not see it in there")
	check(jt._until(w, func(): return w.entities.has(id), 6000), "out again")
	z.run_ticks(w.tick - z.tick)
	check_eq(z.state_hash(), w.state_hash(), "both the same")
	check_eq([_listed(w, id), _listed(z, id)], [1, 1], "it crushes in both")
	_take(jt)


func _lift_up(cfg: Dictionary) -> Array:
	var tt := TTest.new()
	var w: SimWorld = make_world(cfg)
	var a := tt._bunker(w, false)
	check(not a.is_empty(), "a bunker")
	var v := U.park_practice_vehicle(w, a, a.understrike_floors[0], "a_recon_car")
	w.run_ticks(5)
	w.submit({"type": "understrike_lift", "issuer": 0, "building_id": int(a.id), "floor_id": int(a.understrike_floors[0].id), "up": true})
	for i in 3000:
		w.step()
		if w.entities.has(int(v.id)):
			break
	check(w.entities.has(int(v.id)), "up on the lift")
	w.run_ticks(2)
	return [w, int(v.id)]


## Built in a bunker's workshop: its mine detector works on the surface. G12 matches stay as they were.
func test_from_the_bunker_lift() -> void:
	var g := _lift_up({"network13": true})
	check_eq(_listed(g[0], g[1]), 1, "listed with G13 on")
	g = _lift_up({})
	check_eq(_listed(g[0], g[1]), 0, "G13 off: as G12")


func _with(key: String) -> String:
	for id in Content.ids("units"):
		if Content.unit(id).has(key):
			return id
	return ""


## Every list, by hand: a unit it lost is on it again, once, when the unit comes back.
func test_each_list() -> void:
	var w := make_world({"strike13": true})
	var rows := [["g4b_sub", "detects_mines"], ["g5_sub", "heal_aura"], ["g5_sub", "drone_team"], ["g5_sub", "squad_size"], ["mg6_sub", "shield"],
		["airdef_sub", "jammer"], ["auras_scan", "aura"], ["bearer61", "ammo_bearer"]]
	var ids := []
	for r in rows:
		var def := _with(r[1])
		check(def != "", "a unit with %s" % r[1])
		ids.append(w.spawn_unit(def, 0, Vector2(20.5 + 2 * ids.size(), 40.5)))
	w.run_ticks(2)
	Airdef.sub_state(w)
	preload("res://sim/systems/ammo_bearer.gd")._ids(w)
	for i in rows.size():
		var st = w.cache.get(rows[i][0])
		if not check(st != null, "%s is kept" % rows[i][0]):
			continue
		var was := _lists_with(st, ids[i])
		check(not was.is_empty(), "%s holds the unit with %s" % rows[i])
		for l in was:
			l.erase(ids[i])
		var e: Dictionary = w.entities[ids[i]]
		w.entities.erase(ids[i])
		SimWorld.Transport._reinsert(w, [e])
		var now := _lists_with(st, ids[i])
		check_eq(now.size(), was.size(), "%s, %s: on every list again" % rows[i])
		for l in now:
			check_eq(l.count(ids[i]), 1, "once")
		SimWorld.Transport._reinsert(w, [e])
		check(_lists_with(st, ids[i]).all(func(l): return l.count(ids[i]) == 1), "still once the next time")


## The lists stay in id order whoever comes back first, and a unit that the systems have not looked at yet is left to them.
func test_order_and_new_units() -> void:
	var w := make_world({"strike13": true})
	var ids := []
	for i in 3:
		ids.append(w.spawn_unit(LB, 0, Vector2(20.5 + 3 * i, 40.5)))
	w.run_ticks(2)
	var l: Array = G4bMech._state(w).ids
	var all := l.duplicate()
	check(ids.all(func(i): return all.count(i) == 1), "all three listed")
	for k in [1, 0]:
		l.erase(ids[k])
		var e: Dictionary = w.entities[ids[k]]
		w.entities.erase(ids[k])
		SimWorld.Transport._reinsert(w, [e])
	check_eq(l, all, "in id order")
	var n := w.spawn_unit(LB, 0, Vector2(30.5, 44.5))
	var u: Dictionary = w.entities[n]
	w.entities.erase(n)
	SimWorld.Transport._reinsert(w, [u])   # made and back within one tick
	w.run_ticks(2)
	check_eq(_listed(w, n), 1, "a new one is listed once")


## The arrays inside a cache that hold id.
func _lists_with(st, id: int) -> Array:
	var out := []
	for v in st.values() if st is Dictionary else st:
		if v is Array and v.has(id):
			out.append(v)
		elif v is Dictionary or v is Array:
			out.append_array(_lists_with(v, id))
	return out


## Carried on the hook, saved there, set down in both matches: on every list exactly once and in id order, in the running match, in the
## loaded one (its lists are built while the drones hang in a cargo) and in a save made afterwards.
func test_once_on_every_list_after_the_hook_and_a_save() -> void:
	for def in [HS, LB]:
		var at := ATest.new()
		var y := at._yard()
		var w: SimWorld = y[0]
		var id := w.spawn_unit(def, 0, Vector2(30.5, 44.5))
		w.spawn_unit(def, 0, Vector2(30.5, 50.5))   # a later number on the same lists
		w.run_ticks(12)
		Airdef.sub_state(w)
		var was := _lists_of(w, id)
		check(not was.is_empty(), "%s is on a list" % def)
		check_eq(at._do(w, "anvil_carry", {"unit_ids": [int(y[2].id)], "target_id": id, "target": Vector2(46.5, 44.5)}), "", "carried")
		check(at._until(w, func(): return not w.entities.has(id)), "on the hook")
		var z := _again(w)
		_both(w, z, 700, "%s saved on the hook" % def)
		check(w.entities.has(id) and z.entities.has(id), "set down")
		var v := _again(w)
		v.run_ticks(1)
		for x in [w, z, v]:
			Airdef.sub_state(x)
			var now := _lists_of(x, id)
			check_eq(now.size(), was.size(), "%s: on as many lists as before" % def)
			for l in now:
				var sorted: Array = l.duplicate()
				sorted.sort()
				check(l.count(id) == 1 and l == sorted, "%s: once and in order: %s" % [def, l])
		_take(at)


func _lists_of(w: SimWorld, id: int) -> Array:
	var out := []
	for key in ["g4b_sub", "g5_sub", "mg6_sub", "airdef_sub", "auras_scan", "bearer61"]:
		if w.cache.has(key):
			out.append_array(_lists_with(w.cache[key], id))
	return out


## The wreck of an older one stands on the map when the match is saved: in the loaded match the new ones are on Airdef's lists as well
## (the wreck was asked first there and its empty answer was kept for the def). G12 has it too, with the few aircraft that leave a wreck.
func test_a_wreck_does_not_hide_the_next_one_after_a_load() -> void:
	for r in [["a_anvil_dropship", "air", {"strike13": true}], [HS, "radar", {"strike13": true}], ["g71_ucav", "air", {}]]:
		var w := make_world(r[2])
		var def: String = r[0]
		var old := w.spawn_unit(def, 0, Vector2(30.5, 30.5))
		w.run_ticks(3)
		w.destroy(old, "test")
		w.run_ticks(1)
		check(w.entities.values().any(func(e): return e.kind == "wreck" and e.def == def), "%s: its wreck lies there" % def)
		var id := w.spawn_unit(def, 0, Vector2(36.5, 30.5))
		w.run_ticks(3)
		var z := _again(w)
		_both(w, z, 30, "%s: saved beside the wreck" % def)
		var later := [w, z].map(func(x): return x.spawn_unit(def, 0, Vector2(40.5, 30.5)))
		for x in [w, z]:
			x.run_ticks(2)
			var l: Array = Airdef.sub_list(x, r[1])
			check_eq([l.count(id), l.count(later[0])], [1, 1], "%s: on the list %s, %s match" % [def, r[1], "running" if x == w else "loaded"])
