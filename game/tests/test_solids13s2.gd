extends "res://tests/test_base.gd"
## B-353: with vehicles parked in the bays of the full Workshop, no way in or out of a bay leads a hull through what is drawn on the floor (crane legs,
## wash bay, shops, hall walls) or a neighbour, the floor's own straight way is taken where it is clear, and there is a way wherever there was one.
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Workshop = preload("res://tests/test_workshop13.gd")
const HULLS := ["ifv", "a_mb_striker", "a_mb_atlas"]   # the shortest, a middle and the longest hull that rides the lift
const NOSE_IN := -PI * 0.5

var help := Workshop.new()


func _solids() -> Dictionary:
	var out: Dictionary = help._solids("workshop")
	out["west wall"] = [-1.0, 0.0, 1.0, 14.0]
	out["east wall"] = [20.0, 0.0, 1.0, 14.0]
	out["north wall"] = [0.0, -1.0, 20.0, 1.0]
	out["south wall"] = [0.0, 14.0, 20.0, 1.0]
	return out


## [world, bunker, full Workshop] with nobody on any floor.
func _shop() -> Array:
	var r: Array = help._shop(true, true)
	if not r.is_empty():
		for f in r[1].understrike_floors:
			f.vehicles = []
	return r


func _car(id: int, def: String, at: Vector2, face: float, floor: Dictionary) -> Dictionary:
	return {"id": id, "def": def, "ufp": at, "ufacing": face, "ufloor": int(floor.id)}


## The floor's own way as a vehicle under a plain order drives it (before B-353: find_path alone).
func _own_way(floor: Dictionary, unit: Dictionary, from: Vector2, to: Vector2) -> Array:
	var sim: GDScript = Trips13
	if sim.get_script_method_list().any(func(m): return m.name == "floor_way"):
		return sim.call("floor_way", floor, unit, from, to)
	return Floor11.find_path(floor, from, to, true)


## What the hull of `unit` meets on `way` from where it stands, posed every 0.05 tiles, nose along each leg; "" when nothing.
func _meets(solids: Dictionary, still: Array, unit: Dictionary, way: Array) -> String:
	var at: Vector2 = unit.ufp
	for p in way:
		var n := maxi(1, ceili(at.distance_to(p) / 0.05))
		for k in n + 1 if at.distance_to(p) > 0.001 else 0:
			var pose := at.lerp(p, float(k) / n)
			var hit: String = help._hits(solids, unit, pose, ((p as Vector2) - at).angle())
			if hit != "":
				return hit
			for v in still:
				if Trips13._box_gap(pose, (p - at).angle(), Trips13._hull_half(unit), v.ufp, v.ufacing, Trips13._hull_half(v)) < -0.001:
					return "%s in a parked %s at %s" % [unit.def, v.def, str(pose.snappedf(0.01))]
		at = p
	return ""


## Every bay, every set of neighbours (short ones, then the longest; driven in, or as put there at the start: PARKED_FACING), in and out.
## All sizes that ride the lift: --only=test_solids13s2 -- --wide=1
func test_b353_no_way_past_parked_neighbours_meets_a_solid() -> void:
	var r := _shop()
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var floor: Dictionary = r[2]
	var solids := _solids()
	var bays: Array = FullFloor13.bay_points(floor)
	var lift := Floor11.lift_at(floor)
	var bad := {}
	var ways := 0
	var worst := 0
	var hulls: Array = HULLS
	if "--wide=1" in OS.get_cmdline_user_args():
		hulls = Trips13.HALF_LEN.keys().filter(func(d): return Trips13._lift_ok({"def": d}))
	for def in hulls:
		for other in ["ifv", "a_mb_atlas", "ifv askew"]:
			for b in bays.size():
				for mask in 1 << bays.size():
					if mask & (1 << b):
						continue
					for to in [lift, bays[b]]:
						var from: Vector2 = bays[b] if to == lift else lift
						var unit := _car(900, def, from, NOSE_IN if to == lift else 0.0, floor)
						floor.vehicles = [unit]
						for k in bays.size():
							if mask & (1 << k):
								floor.vehicles.append(_car(901 + k, other.get_slice(" ", 0), bays[k], NOSE_IN if not other.ends_with("askew") else Trips13.PARKED_FACING, floor))
						var still: Array = floor.vehicles.slice(1)
						var plain := _own_way(floor, unit, from, to)
						var t := Time.get_ticks_usec()
						var way := Trips13._hull_way(w, floor, unit, from, to, -1)
						worst = maxi(worst, Time.get_ticks_usec() - t)
						var given: Array = way.path if not (way.path as Array).is_empty() else plain
						var hit := "shut in" if bool(way.blocked) else _meets(solids, still, unit, given)
						if hit == "" and given != plain and Trips13._hull_room([from] + plain, still, unit) >= Trips13.ROOM_GAP:
							hit = "a way round although the straight way is clear"
						var last := from
						for p in given:   # in and out by the bay's own front, never through the next one
							for k in 21:
								var at: Vector2 = last.lerp(p, k / 20.0)
								if hit == "" and at.y < 4.9 and absf(at.x - (bays[b] as Vector2).x) > 1.4:
									hit = "drives through the next bay at %s" % str(at.snappedf(0.01))
							last = p
						if hit == "" and (given[-1] as Vector2).distance_to(to) > 0.01:
							hit = "ends elsewhere"
						ways += 1
						if hit != "":
							bad["%s bay %d, %s in bays %s, %s" % [def, b + 1, other, String.num_int64(mask, 2).pad_zeros(4).reverse(), "out" if to == lift else "in"]] = hit
	print("B353 ways %d bad %d worst search %.1f ms" % [ways, bad.size(), worst / 1000.0])
	for k in bad.keys().slice(0, 400):
		print("B353 BAD %s: %s" % [k, bad[k]])
	check_eq(ways, hulls.size() * 3 * 4 * 8 * 2, "every bay, every set of neighbours, both ways")
	check_eq(bad.size(), 0, "ways with a fault, first %s" % (str(bad.keys()[0]) + ": " + str(bad.values()[0]) if not bad.is_empty() else ""))


## Real drives tick by tick, the other three bays taken: down to B2 and back up into each bay, the shortest and the longest hull.
func test_b353_real_drives_between_parked_neighbours() -> void:
	var solids := _solids()
	for def in ["ifv", "a_mb_atlas"]:
		for other in ["ifv", "a_mb_atlas"]:
			var r := _shop()
			if not check(not r.is_empty(), "a bunker site"):
				return
			var w: SimWorld = r[0]
			var shop: Dictionary = r[2]
			var low: Dictionary = r[1].understrike_floors[1]
			var bays: Array = FullFloor13.bay_points(shop)
			for b in bays.size():
				shop.vehicles = []
				low.vehicles = []
				for k in bays.size():
					var o: Dictionary = help._park(w, r[1], shop, other if k != b else def)
					o.ufp = bays[k]
					o.ufloor = int(shop.id)
					o.ufacing = NOSE_IN
				var v: Dictionary = shop.vehicles[b]
				var others: Array = shop.vehicles.filter(func(o): return not is_same(o, v))
				for to in [[low, Vector2(8.5, 2.6)], [shop, bays[b]]]:
					help._order(w, r[1], v, to[0], to[1])
					var hit := ""
					var took := -1
					for i in 1500:
						w.step()
						if hit == "" and Floor11.floor_of(r[1], v) == shop and not Floor11.in_cabin(r[1], int(v.id)):
							hit = help._hits(solids, v, v.ufp, float(v.ufacing))
							for o in others:
								if hit == "" and Trips13._box_gap(v.ufp, v.ufacing, Trips13._hull_half(v), o.ufp, o.ufacing, Trips13._hull_half(o)) < -0.001:
									hit = "in a parked %s at %s" % [o.def, str(v.ufp)]
						if Floor11.floor_of(r[1], v) == to[0] and (v.ufp as Vector2).distance_to(to[1]) < 0.05 and not v.has("uorder"):
							took = i
							break
					var label := "%s, bay %d, beside three %s, to floor %d" % [def, b + 1, other, int(to[0].id)]
					check(took >= 0, "%s: arrives (stands at %s, %s)" % [label, str(v.ufp), str(v.get("uorder", {}))])
					check_eq(hit, "", label)


## An older save can have left a vehicle in or beside a solid, or between two bays: it still gets out past the parked neighbours.
func test_b353_one_that_stands_in_a_solid_gets_out() -> void:
	var r := _shop()
	if not check(not r.is_empty(), "a bunker site"):
		return
	var w: SimWorld = r[0]
	var shop: Dictionary = r[2]
	var bays: Array = FullFloor13.bay_points(shop)
	var solids := _solids()
	for def in ["ifv", "a_mb_atlas"]:
		for at in [[Vector2(9.3, 3.5), NOSE_IN], [Vector2(17.6, 5.4), 0.0], [Vector2(16.4, 3.0), NOSE_IN], [Vector2(11.5, 5.6), PI * 0.25], [Vector2(19.5, 3.0), NOSE_IN], [Vector2(7.1, 5.3), NOSE_IN], [Vector2(14.4, 9.3), 0.0]]:
			shop.vehicles = []
			for k in bays.size():
				var o: Dictionary = help._park(w, r[1], shop, "ifv")
				o.ufp = bays[k]
				o.ufloor = int(shop.id)
				o.ufacing = NOSE_IN
			var v: Dictionary = help._park(w, r[1], shop, def)
			if v.is_empty():   # no room in the list for a fifth: it stands in place of the nearest one
				var near := 0
				for k in bays.size():
					if (bays[k] as Vector2).distance_to(at[0]) < (bays[near] as Vector2).distance_to(at[0]):
						near = k
				v = shop.vehicles[near]
				v.def = def
			v.ufp = at[0]
			v.ufloor = int(shop.id)
			v.ufacing = at[1]
			v.erase("uorder")
			var from := help._hits(solids, v, v.ufp, v.ufacing) as String
			var low: Dictionary = r[1].understrike_floors[1]
			low.vehicles = []
			help._order(w, r[1], v, low, Vector2(8.5, 2.6))
			for i in 1500:
				w.step()
				if Floor11.floor_of(r[1], v) == low and not v.has("uorder"):
					break
			check(Floor11.floor_of(r[1], v) == low, "%s at %s (%s) gets down to B2, stands at %s %s" % [def, str(at[0]), from, str(v.ufp), str(v.get("uorder", {}))])
