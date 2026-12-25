extends "res://tests/test_base.gd"
## G13 slice 2 fix round 23 (B-308): the repair gate (Understrike11.repair_why) takes the Workshop's build state as it was before this tick's
## countdown: on the tick a Workshop finishes building, nothing is repaired yet, with G13 off (as G12) and with G13 on.

const Orders = preload("res://tests/test_orders13s2.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")


func _practice(w: SimWorld) -> Dictionary:
	w.factions[0].stage = 8
	w.credit(0, {"credits": 4000, "ore": 1000}, "test")
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			var bid := w.spawn_building(Understrike.ENTRANCE, 0, cell, true)
			Understrike.setup_practice(w, w.entities[bid])
			w.step()
			return w.entities[bid]
	return {}


## Steps once on the build-finish tick (hp must stay), then once more (hp must rise: the fixture really repairs).
func _finish_tick(w: SimWorld, room: Dictionary, unit: Dictionary, label: String) -> void:
	var hp := float(unit.hp)
	w.step()
	check_eq(int(room.get("remaining_ticks", -1)), 0, "%s: the Workshop finished building on this tick" % label)
	check_eq(float(unit.hp), hp, "%s: no repair on the tick the Workshop finishes building (G12 timing)" % label)
	w.step()
	check(float(unit.hp) > hp, "%s: it is repaired from the next tick (hp %s -> %s)" % [label, hp, unit.hp])


func test_b308_g13_off_no_repair_on_the_build_finish_tick() -> void:
	var w := make_world()
	check(not w.sys_state.has("network13"), "fixture: G13 is off")
	var bunker := _practice(w)
	if not check(not bunker.is_empty(), "fixture: a practice bunker"):
		return
	var floors: Array = bunker.understrike_floors
	var floor: Dictionary = floors[2]   # B3 is unfitted: nothing else repairs here
	var ifv: Dictionary = floors[0].vehicles[0]
	floors[0].vehicles.erase(ifv)
	floor.vehicles = [ifv]
	floor.erase("repair_ticks")
	floor.room = {"id": 7301, "type": "workshop", "remaining_ticks": 1}
	ifv.hp = float(ifv.max_hp) * 0.5
	check(Understrike.bunker_has_power(w, bunker), "fixture: the bunker has power")
	_finish_tick(w, floor.room, ifv, "G13 off")


func test_b308_g13_on_no_repair_on_the_build_finish_tick() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var u: Dictionary = o._park(w, a, "a_old_tank", 0)
	var home: Dictionary = Floor11.floor_of(a, u)
	home.room = {"id": 7302, "type": "workshop", "full13": "workshop", "remaining_ticks": 1}
	home.erase("repair_ticks")
	var pts: Array = SimWorld.FullFloor13.bay_points(home)
	if not check(not pts.is_empty(), "fixture: the full Workshop has repair bays"):
		return
	u.ufp = SimWorld.FullFloor13._run_spot(pts, 0, SimWorld.FullFloor13._size(u))
	u.erase("uorder")
	u.hp = 10
	check(SimWorld.FullFloor13.in_repair_bay(home, u), "fixture: it stands in a repair bay")
	check(Understrike.bunker_has_power(w, a), "fixture: the bunker has power")
	_finish_tick(w, home.room, u, "G13 on")
