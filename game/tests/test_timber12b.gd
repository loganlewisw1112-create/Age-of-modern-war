extends "res://tests/test_base.gd"
## G12 "Still not done", timber lane (timber12b, docs/g12/close12/timber12b.md):
## 1. the park cell of a wood building's lane is the timber vehicle's own: while the vehicle is off it and the lane is
##    shut, it is a building cell for everyone; a unit standing on it is sent out first, never walled in;
## 2. every order type that paths an own ground vehicle (move, attack_move, patrol, guard, attack, the morale retreat,
##    an order the computer sets straight on the unit) is sent round a wood building, never onto its lane cells.

const T12 = preload("res://sim/systems/timber12.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Small = preload("res://tests/test_small12z.gd")
const T := 20
const FACS := ["human_a", "human_b", "shadow_coalition"]

var _s = null


func _h():
	if _s == null:
		_s = Small.new()
	return _s


func _team(w: SimWorld) -> int:
	return int((w.factions[0] as Dictionary).get("team", 0))


func _rect(b: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(b.cell), Vector2i(int(b.size), int(b.size)))


func _ctr(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.5)


## A free cell for an own tank about `d` tiles out from the porch of building b.
func _start(w: SimWorld, b: Dictionary, d: float) -> Vector2:
	var p := T12.porch(w, b)
	var out := p + (p - T12.dock(w, b)).normalized() * d
	return _ctr(Movement.nearest_free_cell(w, w.cell_of(out), "vehicle", _team(w)))


## Drives the timber vehicle (no driver) out of its lane and waits until the park cell is closed. Returns its id.
func _vehicle_out(w: SimWorld, bid: int, fac: String) -> int:
	var b: Dictionary = w.entities[bid]
	var vid := int(T12.yard(w, bid).vehicle)
	var out := _start(w, b, 10.0)
	check_eq(_h()._do(w, {"type": "move", "unit_ids": [vid], "target": out}), "", "%s: move order to the vehicle" % fac)
	check(_h()._vehicle_at(w, vid, out, 40 * T), "%s: the vehicle drives out" % fac)
	_h()._steps(w, 2 * T)
	return vid


## Steps n ticks and counts the ticks unit uid stands inside rect r (and the ticks the vehicle vid is not alone there).
func _count_inside(w: SimWorld, uid: int, r: Rect2i, n: int) -> int:
	var inside := 0
	for i in n:
		w.step()
		if not w.entities.has(uid):
			break
		if r.has_point(w.cell_of(w.entities[uid].pos)):
			inside += 1
	return inside


func test_timber12b_park_cell_is_the_vehicles_own() -> void:
	for fac in FACS:
		var w: SimWorld = _h()._match(fac)
		var bid: int = _h()._yard(w)
		var b: Dictionary = w.entities[bid]
		var park: Vector2i = T12.lane_cells(w, b)[0]
		var own := _team(w)
		var r := _rect(b)
		check(Movement.is_passable(w, park, "vehicle", own), "%s: parked: the park cell %s is open (the vehicle stands on it)" % [fac, str(park)])
		var vid := _vehicle_out(w, bid, fac)
		check(T12.park_closed(w, bid), "%s: vehicle away: the park cell is closed" % fac)
		check(not Movement.is_passable(w, park, "vehicle", own), "%s: vehicle away: the park cell is a building cell for own vehicles" % fac)
		# an own tank ordered onto the park cell never gets into the building
		var tid := w.spawn_unit("mbt", 0, _start(w, b, 5.0))
		_h()._do(w, {"type": "move", "unit_ids": [tid], "target": _ctr(park)})
		check_eq(_count_inside(w, tid, r, 15 * T), 0, "%s: a tank ordered onto the closed park cell never enters" % fac)
		w.destroy(tid, "test")
		# the vehicle still gets home: ordered to its park spot it drives into its lane and stands on its park cell
		var dk := T12.dock(w, b)
		check_eq(_h()._do(w, {"type": "move", "unit_ids": [vid], "target": dk}), "", "%s: move order back to the park spot" % fac)
		check(_h()._vehicle_at(w, vid, dk, 40 * T), "%s: the vehicle drives back onto its park cell (at %s, dock %s)" % [fac, str(w.entities[vid].pos), str(dk)])
		_h()._steps(w, 2 * T)
		check(not T12.park_closed(w, bid), "%s: parked again: the park cell is open for it" % fac)
		check(not T12.lane_open(w, bid), "%s: parked again: the lane is shut" % fac)


func test_timber12b_a_unit_on_the_park_cell_is_not_trapped() -> void:
	for fac in FACS:
		var w: SimWorld = _h()._match(fac)
		var bid: int = _h()._yard(w)
		var b: Dictionary = w.entities[bid]
		var park: Vector2i = T12.lane_cells(w, b)[0]
		var r := _rect(b)
		_vehicle_out(w, bid, fac)
		# the moment the vehicle has just left: the park cell still open, an own tank standing idle on it
		T12._park_set(w, b, true)
		var tid := w.spawn_unit("mbt", 0, _ctr(park))
		var e: Dictionary = w.entities[tid]
		var left := -1
		var moved := 0.0
		var last: Vector2 = e.pos
		for i in 6 * T:
			w.step()
			moved = maxf(moved, (e.pos as Vector2).distance_to(last))
			last = e.pos
			if left < 0 and not r.has_point(w.cell_of(e.pos)):
				left = i
		check(left >= 0 and left <= 3 * T, "%s: the tank drives out of the building (tick %d)" % [fac, left])
		check(moved <= 0.6, "%s: it drives out, it is not thrown out (largest step %.2f tiles)" % [fac, moved])
		check(T12.park_closed(w, bid), "%s: the park cell closes once the tank has left" % fac)
		check(not r.has_point(w.cell_of(e.pos)), "%s: the tank stays outside" % fac)


## One own tank, one order: ticks it spends on a cell of the wood building.
func _order_inside(w: SimWorld, b: Dictionary, order: Dictionary, direct: bool) -> int:
	var tid := w.spawn_unit("mbt", 0, _start(w, b, 7.0))
	var e: Dictionary = w.entities[tid]
	if direct:   # the computer player's way: the order set on the unit and pathed, no command
		e.order = order
		Movement.order_path(w, e, order.target)
	else:
		var cmd := order.duplicate()
		cmd["unit_ids"] = [tid]
		check_eq(_h()._do(w, cmd), "", "order %s accepted" % String(order.type))
	var n := _count_inside(w, tid, _rect(b), 20 * T)
	if w.entities.has(tid):
		w.destroy(tid, "test")
	return n


func test_timber12b_every_order_goes_round_the_building() -> void:
	for fac in FACS:
		var w: SimWorld = _h()._match(fac)
		var bid: int = _h()._yard(w)
		var b: Dictionary = w.entities[bid]
		var park: Vector2i = T12.lane_cells(w, b)[0]
		var pk := _ctr(park)
		var far := _start(w, b, 14.0)
		# parked: the park cell is open for its vehicle, so the goal of any own order into the building could snap onto it
		check(not T12.park_closed(w, bid), "%s: parked vehicle: the park cell is open" % fac)
		var cases := [
			["move", {"type": "move", "target": pk}, false],
			["attack_move", {"type": "attack_move", "target": pk}, false],
			["patrol", {"type": "patrol", "points": [pk, far]}, false],
			["guard", {"type": "guard", "target_id": bid}, false],
			["computer attack_move", {"type": "attack_move", "target": pk, "engaged": false}, true],
			["computer move", {"type": "move", "target": pk}, true],
			["morale retreat", {"type": "retreat", "target": pk}, true],
		]
		for cs in cases:
			check_eq(_order_inside(w, b, cs[1], cs[2]), 0, "%s: %s: an own tank never stands on a building cell" % [fac, cs[0]])
		# the vehicle still owns its cell: no tank pushed it off its park cell
		var vid := int(T12.yard(w, bid).vehicle)
		check_eq(w.cell_of(w.entities[vid].pos), park, "%s: the vehicle is still on its park cell" % fac)
		# an attack on an enemy tank standing at the lane's mouth: the attacker does not drive in either
		var en := w.spawn_unit("mbt", 1, _ctr(w.cell_of(T12.porch(w, b))))
		w.entities[en].hp = 1.0e9
		check_eq(_order_inside(w, b, {"type": "attack", "target_id": en}, false), 0, "%s: attack: an own tank never stands on a building cell" % fac)
		w.destroy(en, "test")


## An order given right beside the lane is kept off the building at once (when the command is applied), not a second
## later: a tank on the porch ordered onto the park cell never gets onto a building cell.
func test_timber12b_order_beside_the_lane_is_kept_out_at_once() -> void:
	for fac in FACS:
		var w: SimWorld = _h()._match(fac)
		var bid: int = _h()._yard(w)
		var b: Dictionary = w.entities[bid]
		var pk := _ctr(T12.lane_cells(w, b)[0])
		for ot in ["attack_move", "patrol"]:
			var tid := w.spawn_unit("mbt", 0, _ctr(w.cell_of(T12.porch(w, b))))
			var cmd := {"type": ot, "unit_ids": [tid], "target": pk} if ot != "patrol" else {"type": ot, "unit_ids": [tid], "points": [pk, _start(w, b, 12.0)]}
			check_eq(_h()._do(w, cmd), "", "%s: %s accepted" % [fac, ot])
			check_eq(_count_inside(w, tid, _rect(b), 4 * T), 0, "%s: %s from the porch: never on a building cell" % [fac, ot])
			w.destroy(tid, "test")
