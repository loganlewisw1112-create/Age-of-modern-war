extends "res://tests/test_base.gd"
## G13 SAFE-S8: one match, saved in the middle of a carry, a drop, an assembly, a drone sortie (doors, lift, ramp), a tunnel run and a link dropout:
## every save loads and goes on with the same hash. Without the rule no state and no key of the strike group exists.

const Strike13 = preload("res://sim/systems/strike13.gd")
const ATest = preload("res://tests/test_anvil13.gd")
const PTest = preload("res://tests/test_practice13_s8.gd")


func _same(w: SimWorld, n: int, what: String) -> void:
	var a := ATest.new()
	a._same(w, n, what)
	failures.append_array(a.failures)


func _until(w: SimWorld, cond: Callable, limit := 6000) -> bool:
	for i in limit:
		if cond.call():
			return true
		w.run_ticks(1)
	return false


func test_saves_in_the_middle_of_everything() -> void:
	var w := SimWorld.new_match(PTest.new()._cfg())
	w.run_ticks(20)
	var p: Dictionary = w.sys_state.strike13.prac
	var A = SimWorld.Anvil13
	var ship: Dictionary = w.entities[int(w.sys_state.anvil13.yards.values()[0].ships[0])]
	var bay: Dictionary = w.sys_state.ugv13.bays[p.bay]
	var tank: Dictionary = w.units_of(0).filter(func(e): return e.def == "mbt")[0]
	var give := func(c: Dictionary) -> void:
		c.issuer = 0
		check_eq(w.preview_command(c), "", "%s allowed" % c.type)
		w.submit(c)
	check(SimWorld.Jugg13.row_of(w, w.entities[p.hangar]).has("b"), "assembly under way")
	_same(w, 40, "mid-assembly")
	give.call({"type": "ugv_sortie", "building_id": int(p.bay)})
	give.call({"type": "anvil_carry", "unit_ids": [int(ship.id)], "target_id": int(tank.id)})
	check(_until(w, func(): return bay.has("an"), 400), "the doors move")
	_same(w, 40, "mid-sortie")
	check(_until(w, func(): return ship.anvil13.ph == "clamp"), "clamping")
	_same(w, 40, "clamping")
	check(_until(w, func(): return A.load_of(ship) != null and ship.anvil13.ph == "air"), "carried")
	_same(w, 40, "mid-carry")
	var at := Vector2(-1, -1)
	for r in range(5, 25):
		for k in 16:
			var q: Vector2 = Vector2(ship.pos) + Vector2.from_angle(k * PI / 8.0) * r
			if at.x < 0 and w.preview_command({"type": "anvil_drop", "issuer": 0, "unit_ids": [int(ship.id)], "target": q}) == "":
				at = q
	give.call({"type": "anvil_drop", "unit_ids": [int(ship.id)], "target": at})
	check(_until(w, func(): return ship.anvil13.ph != "air" and A.load_of(ship) != null), "going down with it")
	_same(w, 40, "mid-drop")
	var out := w.units_of(0).filter(func(e): return e.has("ugv13"))
	check(out.size() >= 2, "drones outside")
	out[0].pos = Vector2(100.5, 20.5)
	SimWorld.Movement.stop_path(out[0])
	w.run_ticks(30)
	check(out[0].ugv13.has("lt"), "without a link")
	_same(w, 60, "mid-dropout")
	if bay.g.is_empty():
		w.submit({"type": "ugv_store", "issuer": 0, "unit_ids": [int(out[1].id)]})
		check(_until(w, func(): return not bay.g.is_empty()), "one in the Bay")
	give.call({"type": "ugv_deploy", "building_id": int(p.bay), "exit_id": int(p.exit)})
	check(_until(w, func(): return not w.sys_state.ugv13.get("tun", []).is_empty(), 1200), "in the tunnel")
	_same(w, 400, "mid-tunnel")


func test_nothing_without_the_rule() -> void:
	var w := make_world({})
	w.run_ticks(200)
	for k in ["strike13", "ugv13", "anvil13", "jugg13"]:
		check(not w.sys_state.has(k), "no state %s" % k)
		check(w.entities.values().all(func(e): return not e.has(k)), "no key %s" % k)
	for id in Strike13.table("units"):
		check(not Strike13.may_own(w, 0, id), "%s: maps, scenarios and triggers ask this first" % id)
	for id in Strike13.table("buildings"):
		check_eq(w.spawn_building(id, 0, Vector2i(40, 40), true), -1, "%s is not made" % id)
	check(not w.entities.values().any(func(e): return e.has("fp13")), "no oblong footprint")
