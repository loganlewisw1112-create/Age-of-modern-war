extends "res://tests/test_base.gd"
## pass12 (sim/systems/timber12.gd lane_cells / _lanes): a wood building blocks every unit like any building. Only
## its lane (the park cell out to the open edge, a dead end) is open, and only to its own side's ground vehicles.
## An enemy tank and an own tank that is not the timber vehicle drive round it; the timber vehicle still parks.

const T12 = preload("res://sim/systems/timber12.gd")
const L = preload("res://sim/systems/land12.gd")
const Movement = preload("res://sim/systems/movement.gd")
const T := 20
const FACS := ["human_a", "human_b", "shadow_coalition"]


func _match(fac := "human_a") -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[0].faction = fac
	c.sides[1].ai = false
	c.land = true
	return SimWorld.new_match(c)


func _steps(w: SimWorld, n: int) -> void:
	for i in n:
		w.step()


## Top-left cell of free ground for an n x n building near side 0's headquarters, with `pad` free cells all round.
func _site(w: SimWorld, n: int, pad: int) -> Vector2i:
	var hq: Dictionary = w.buildings_of(0)[0]
	var c0 := Vector2i(hq.cell) + Vector2i(int(hq.size) / 2, int(hq.size) / 2)
	for r in range(5, 24):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c0 + Vector2i(dx, dy)
				if L.ground_free(w, o - Vector2i(pad, pad), n + 2 * pad):
					return o
	return Vector2i(-1, -1)


## A finished wood building of side 0 on open ground (its vehicle parked, its lane gate set).
func _yard(w: SimWorld) -> int:
	var def := T12.wood_building_for(w, 0)
	var o := _site(w, int(Content.building(def).size), 4)
	check(o.x >= 0, "%s: free ground found" % def)
	var bid := w.spawn_building(def, 0, o, true)
	_steps(w, T + 5)
	return bid


func _team(w: SimWorld, fid: int) -> int:
	return int((w.factions[fid] as Dictionary).get("team", fid))


func _rect(b: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size)))


func test_defs_have_no_passable_for() -> void:
	for def in ["a_timber_yard", "b_sawmill", "x_cutters_camp"]:
		check(not Content.building(def).has("passable_for"), "%s: no whole-footprint passable_for" % def)


func test_lane_cells_are_a_dead_end_inside_the_building() -> void:
	for fac in FACS:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var r := _rect(b)
		var cells := T12.lane_cells(w, b)
		var d := T12.dock(w, b)
		check(cells.size() >= 1 and cells.size() < int(b.size), "%s: %d lane cells, fewer than the width %d" % [fac, cells.size(), int(b.size)])
		check_eq(cells[0], Vector2i(floori(d.x), floori(d.y)), "%s: the lane starts on the park cell" % fac)
		for c in cells:
			check(r.has_point(c), "%s: lane cell %s inside the footprint" % [fac, str(c)])
		var last: Vector2i = cells[cells.size() - 1]
		var dir: Vector2i = last - cells[0] if cells.size() > 1 else Vector2i(1, 0)
		dir = Vector2i(signi(dir.x), signi(dir.y))
		check(not r.has_point(last + dir), "%s: the lane ends on the building's edge" % fac)
		var lanes: Array = w.sys_state.timber12.get("lanes", [])
		check_eq(lanes.size(), 1, "%s: one lane remembered" % fac)
		check_eq(int(lanes[0][0]), bid, "%s: for this building" % fac)
		check_eq(int(lanes[0][1]), _team(w, 0), "%s: owned by side 0's team" % fac)
		var own := _team(w, 0)
		var foe := _team(w, 1)
		# Owner 2026-12-08: the lane is shut while its vehicle is parked. Only the park cell stays a gate; the cells
		# out to the edge are building cells until the timber vehicle drives through.
		check(not T12.lane_open(w, bid), "%s: the lane is shut while the vehicle is parked" % fac)
		check_eq(Movement.gate_at(w, cells[0]).get("team", -9), own, "%s: the park cell stays a gate of the own team" % fac)
		for k in range(1, cells.size()):
			check(not Movement.is_passable(w, cells[k], "vehicle", own), "%s: shut lane cell %s blocks own vehicles" % [fac, str(cells[k])])
			check(not Movement.is_passable(w, cells[k], "vehicle", foe), "%s: shut lane cell %s blocks enemy vehicles" % [fac, str(cells[k])])
		T12._lane_set(w, b, true)
		check(T12.lane_open(w, bid), "%s: the lane opens for its vehicle" % fac)
		for c in cells:
			check_eq(Movement.gate_at(w, c).get("team", -9), own, "%s: gate of the own team on %s" % [fac, str(c)])
			check(Movement.is_passable(w, c, "vehicle", own), "%s: own vehicles may use lane cell %s" % [fac, str(c)])
			check(not Movement.is_passable(w, c, "vehicle", foe), "%s: enemy vehicles may not use lane cell %s" % [fac, str(c)])
			check(not Movement.is_passable(w, c, "foot", own), "%s: own soldiers may not use lane cell %s" % [fac, str(c)])
		var open := 0
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if cells.has(Vector2i(x, y)):
					continue
				if Movement.is_passable(w, Vector2i(x, y), "vehicle", own) or Movement.is_passable(w, Vector2i(x, y), "vehicle", foe):
					open += 1
		check_eq(open, 0, "%s: every other cell of the building blocks vehicles of both sides" % fac)
		var v: Dictionary = w.entities[int(T12.yard(w, bid).vehicle)]
		check((v.pos as Vector2).distance_to(d) <= 0.5, "%s: the timber vehicle still parks in its lane" % fac)


## Drives a tank of side fid from `a` to `z` (cells) and returns [reached, [tick, pos, path] for each tick inside the footprint].
func _drive_past(w: SimWorld, fid: int, r: Rect2i, a: Vector2i, z: Vector2i) -> Array:
	var start := Movement.nearest_free_cell(w, a, "vehicle", _team(w, fid))
	var goal := Movement.nearest_free_cell(w, z, "vehicle", _team(w, fid))
	var tid := w.spawn_unit("mbt", fid, Vector2(start) + Vector2(0.5, 0.5))
	var e: Dictionary = w.entities[tid]
	e.order = {"type": "move", "target": Vector2(goal) + Vector2(0.5, 0.5)}
	Movement.order_path(w, e, Vector2(goal) + Vector2(0.5, 0.5))
	var inside := []
	var reached := false
	for i in 1200:
		w.step()
		if not w.entities.has(tid):
			break
		e = w.entities[tid]
		if r.has_point(w.cell_of(e.pos)):
			inside.append([w.tick, e.pos, e.get("path", [])])
		if (e.pos as Vector2).distance_to(Vector2(goal) + Vector2(0.5, 0.5)) <= 1.0:
			reached = true
			break
	if w.entities.has(tid):
		w.destroy(tid, "test")
	return [reached, inside]


func test_enemy_and_own_tanks_go_around() -> void:
	for fac in FACS:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var r := _rect(b)
		var cells := T12.lane_cells(w, b)
		var lane_y := int(cells[0].y)
		var west := Vector2i(r.position.x - 3, lane_y)
		var east := Vector2i(r.end.x + 2, lane_y)
		for fid in [1, 0]:
			var who := "enemy" if fid == 1 else "own"
			for leg in [[west, east], [east, west]]:
				var res := _drive_past(w, fid, r, leg[0], leg[1])
				check(bool(res[0]), "%s: %s tank reaches %s from %s" % [fac, who, str(leg[1]), str(leg[0])])
				if fid == 1:
					check((res[1] as Array).is_empty(), "%s: enemy tank never inside the building (%s to %s): %s" % [fac, str(leg[0]), str(leg[1]), str(res[1]).left(400)])
					continue
				# The lane is open to the own side's vehicles, so an own tank may clip its mouth cell when that is
				# exactly as short as the cell beside it; it never stands on any other cell of the building.
				var off_lane := []
				for s in res[1]:
					if not cells.has(w.cell_of(s[1])):
						off_lane.append(s)
				check(off_lane.is_empty(), "%s: own tank never on a building cell outside the lane (%s to %s): %s" % [fac, str(leg[0]), str(leg[1]), str(off_lane).left(400)])
				check((res[1] as Array).size() <= 2 * T, "%s: own tank only passes the lane mouth (%d ticks inside)" % [fac, (res[1] as Array).size()])


func test_enemy_tank_sent_into_the_lane_stops_outside() -> void:
	for fac in FACS:
		var w := _match(fac)
		var bid := _yard(w)
		var b: Dictionary = w.entities[bid]
		var r := _rect(b)
		var y := T12.yard(w, bid)
		w.destroy(int(y.vehicle), "test")   # the lane is empty
		_steps(w, 2)
		var d := T12.dock(w, b)
		var start := Movement.nearest_free_cell(w, Vector2i(r.end.x + 3, floori(d.y)), "vehicle", _team(w, 1))
		var tid := w.spawn_unit("mbt", 1, Vector2(start) + Vector2(0.5, 0.5))
		var e: Dictionary = w.entities[tid]
		e.order = {"type": "move", "target": d}
		Movement.order_path(w, e, d)
		var inside := 0
		for i in 400:
			w.step()
			if not w.entities.has(tid):
				break
			if r.has_point(w.cell_of(w.entities[tid].pos)):
				inside += 1
		check_eq(inside, 0, "%s: an enemy tank sent to the park spot never enters the lane" % fac)


func test_lane_gate_goes_with_the_building() -> void:
	var w := _match()
	var bid := _yard(w)
	var b: Dictionary = w.entities[bid]
	var cells := T12.lane_cells(w, b)
	w.destroy(bid, "test")
	_steps(w, T + 2)
	for c in cells:
		check(Movement.gate_at(w, c).is_empty(), "no gate left on %s" % str(c))
	check_eq((w.sys_state.timber12.get("lanes", []) as Array).size(), 0, "no lane remembered")


func test_land_off_sets_no_lane() -> void:
	var w := SimWorld.new_match(SimWorld.default_config())
	_steps(w, 2 * T)
	check(not w.sys_state.has("timber12") or not (w.sys_state.timber12 as Dictionary).has("lanes"), "no lanes without land use")
