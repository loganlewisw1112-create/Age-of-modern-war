extends "res://tests/test_base.gd"
## G13 slice 7, speed: Trips13._covers saves the search for the way to a spot that a parked hull shuts at every facing. The answer of _spot_clear is the
## one it gave without it, for any hulls at any place; and a repair line that is shut costs less than one search for a way.

const T = preload("res://tests/test_retrofit13.gd")
const F := preload("res://sim/systems/fullfloor13.gd")
const Tr := preload("res://sim/systems/trips13.gd")


## A full Workshop with a vehicle waiting for it, and `defs` parked there.
func _hall(defs: Array) -> Dictionary:
	var h := T.new()
	var w: SimWorld = h._world({})
	var e: Dictionary = h._shop(w, true)
	var out := {"w": w, "e": e, "shop": e.understrike_floors[0], "parked": [], "next": {}}
	for def in defs:
		out.parked.append(h._park(w, e, def))
	out.next = h._park(w, e, "ifv", 1)
	w.run_ticks(3)
	return out


## _spot_clear for hulls that stand still, as it was before: the facing is always searched.
static func _plain(floor: Dictionary, unit: Dictionary, spot: Vector2, w: SimWorld) -> bool:
	var half := Tr._hull_half(unit)
	var fa := NAN
	for v in Tr._hulls(floor, unit, w):
		var vh := Tr._hull_half(v)
		if (v.ufp as Vector2).distance_to(spot) < half.length() + vh.length() + 0.01:
			if is_nan(fa):
				fa = Tr._stop_facing(floor, unit, spot)
			if Tr._box_gap(spot, fa, half, v.ufp, float(v.ufacing), vh) < 0.0:
				return false
	return true


func test_the_answer_is_the_same_for_any_hulls() -> void:
	var s := _hall(["a_mb_leviathan", "a_recon_car"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := {true: 0, false: 0}
	var short := 0
	for i in 1500:
		for v in s.parked:
			v.ufp = Vector2(rng.randf_range(8.0, 20.0), rng.randf_range(1.0, 7.0))
			v.ufacing = rng.randf_range(-PI, PI)
		var spot := Vector2(rng.randf_range(9.0, 19.0), rng.randf_range(2.0, 5.0))
		var want := _plain(s.shop, s.next, spot, s.w)
		n[want] += 1
		if s.parked.any(func(v): return Tr._covers(v.ufp, v.ufacing, Tr._hull_half(v), spot, Tr._hull_half(s.next))):
			short += 1
		if not check_eq(Tr._spot_clear(s.shop, s.next, spot, s.w), want, "spot %s, hulls %s" % [spot, str(s.parked.map(func(v): return [v.ufp, v.ufacing]))]):
			return
	print("    clear %d, shut %d, of these %d without a search" % [n[true], n[false], short])
	check(n[true] > 100 and n[false] > 100 and short * 2 > n[false], "both answers were met, most of the shut ones at once")


func test_a_shut_repair_line_costs_less_than_one_search() -> void:
	var s := _hall(["a_mb_leviathan", "a_recon_car"])
	s.parked[0].merge({"ufp": Vector2(11.75, 3.0), "ufacing": 0.0}, true)
	s.parked[1].merge({"ufp": Vector2(18.6, 4.0), "ufacing": -PI / 2, "uorder": {"type": "hold"}}, true)
	var times := [INF, INF]   # the best of five rounds each: another program may hold one up
	for round in 5:
		var t := Time.get_ticks_usec()
		for i in 100:
			s.w.tick += 1
			check(F.line_spot(s.w, s.e, s.shop, s.next) == Vector2.INF, "the line is shut") if i == 0 else F.line_spot(s.w, s.e, s.shop, s.next)
		times[0] = minf(times[0], Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
		for i in 100:
			Tr._stop_facing(s.shop, s.next, Vector2(11.75, 3.0))
		times[1] = minf(times[1], Time.get_ticks_usec() - t)
	print("    line %.0f us a tick, one search %.0f us" % [times[0] / 100.0, times[1] / 100.0])
	check(times[0] < times[1] * 0.5, "%.0f against %.0f us" % [times[0] / 100.0, times[1] / 100.0])
