extends "res://tests/test_base.gd"
## G13 slice 9, job P1: the pure rules of the maglev trains (sim/systems/mag_plan13.gd). U3-43 (speeds) and the choices behind U3-33.

var P: GDScript = preload("res://sim/systems/mag_plan13.gd")   # a variable, so that the fault runner can put a broken copy here
const N := {"end": 240, "top": 960, "gain": 12}
const RAIL := 240


func _run(tiles: int) -> Dictionary:
	var v := 240
	var left := tiles * 1000
	var t := 0
	var top := 0
	var worst := 0
	var first := v
	while left > 0 and t < 5000:
		first = v
		v = P.next_speed(v, left, false, N)
		if v < 1 or v > left:
			break
		worst = maxi(worst, absi(v - first)) if left - v > 0 else worst
		left -= v
		top = maxi(top, v)
		t += 1
	return {"t": t, "top": top, "left": left, "last": v, "step": worst}


func test_speed_table() -> void:
	var want := {10: 31, 20: 52, 40: 83, 80: 129, 150: 202, 300: 358, 600: 671}   # the plan's table (section 6), worked out there with a rounded root
	for tiles in want:
		var r := _run(tiles)
		check_eq(r.left, 0, "%d tiles: the train arrives exactly at the end" % tiles)
		check(absi(r.t - want[tiles]) <= 2, "%d tiles in %d ticks, the plan says %d" % [tiles, r.t, want[tiles]])
		check_eq(P.trip_ticks(tiles * 1000, N), r.t, "%d tiles: trip_ticks is the real run" % tiles)
		check(r.last <= 240, "%d tiles: it enters the throat at 240 at most, got %d" % [tiles, r.last])
		check(r.step <= 12, "%d tiles: speed changes by 12 a tick at most, got %d" % [tiles, r.step])
	check_eq(_run(300).top, 960, "top speed 960 on a long link")
	check_eq(_run(600).top, 960, "top speed 960 on a very long link")
	check(_run(10).top < 600, "a short link never sees the top speed")


func test_against_rail() -> void:
	var rail := func(tiles: int) -> int: return (tiles * 1000 + RAIL - 1) / RAIL
	check(rail.call(300) >= 3 * int(P.trip_ticks(300000, N)), "300 tiles: at least 3 times as fast as rail")
	check(rail.call(10) * 2 <= 3 * int(P.trip_ticks(10000, N)), "10 tiles: at most 1.5 times as fast")
	check(rail.call(10) >= int(P.trip_ticks(10000, N)), "10 tiles: not slower than rail")


func test_never_past_the_berth() -> void:
	for start in [0, 1, 11, 12, 13, 239, 240, 500, 953, 960]:
		for target in [0, 240]:
			for way in [1, 7, 239, 241, 2400, 2401, 9999, 38400, 40001]:
				var v: int = start
				var left: int = way
				var t := 0
				while left > 0 and t < 4000:
					var next: int = P.next_speed(v, left, false, N, target)
					if next < 1 or next > left or next > 960:
						break
					if left - next > 0 and way >= start + P.brake_way(start, target, N):
						check(v - next <= 12, "from %d, %d to go: brakes by 12 at most (%d to %d)" % [start, left, v, next])
					v = next
					left -= v
					t += 1
				check_eq(left, 0, "from %d over %d to a stop at %d: arrives exactly" % [start, way, target])
				if target == 0 and way >= start + P.brake_way(start, 0, N) and way > 200:
					check(v <= 24, "from %d over %d: rolls in slowly, last step %d" % [start, way, v])
	check_eq(P.next_speed(500, 0, false, N), 0, "at the end it stands")
	check_eq(P.brake_way(240, 0, N), 2280, "braking way from 240 to a stand")


func test_held_train_stops() -> void:
	var v := 960
	var t := 0
	while v > 0 and t < 200:
		var next: int = P.next_speed(v, 500000, true, N)
		check_eq(next, v - 12, "a held train brakes by 12")
		v = next
		t += 1
	check_eq(t, 80, "from top speed to a stand")
	check_eq(P.next_speed(0, 500000, true, N), 0, "and stays there")
	check_eq(P.next_speed(0, 500000, false, N), 12, "let go again, it starts slowly")
	check(P.next_speed(960, 300, true, N) <= 300, "a cut 300 milli-tiles ahead: it does not run past it")


func test_throat() -> void:
	check_eq(P.throat_side(50, 20, 7), "W", "the other bunker lies west")
	check_eq(P.throat_side(50, 80, 7), "E", "the other bunker lies east")
	check_eq(P.throat_side(50, 50, 7, [7, 9]), "W", "same x: the smaller link id is west")
	check_eq(P.throat_side(50, 50, 9, [9, 7]), "E", "same x: the other one is east")
	check_eq(P.switches("BY"), {"s1": "by", "s2": ""}, "a through train takes the bypass at S1")
	check_eq(P.switches("A2"), {"s1": "main", "s2": "A2"}, "A2")
	check_eq(P.switches("H1"), {}, "no train runs into a siding")
	var now := {"s1": "main", "s2": "A2"}
	check_eq(P.switch_wait(now, "A2", 20), 0, "nothing to throw")
	check_eq(P.switch_wait(now, "A1", 20), 20, "S2 throws")
	check_eq(P.switch_wait(now, "BY", 20), 20, "S1 throws")
	check_eq(P.switch_wait({"s1": "by", "s2": "A2"}, "A1", 20), 20, "both throw at the same time")
	check_eq(P.switch_set(now, "BY"), {"s1": "by", "s2": "A2"}, "a through train leaves S2 alone")
	check_eq(P.switch_set({"s1": "by", "s2": "A2"}, "A1"), {"s1": "main", "s2": "A1"}, "both lie right for A1")
	check_eq(P.power_halves(15), [8, 7], "15 units in two halves: nothing lost")


func test_berths() -> void:
	var free := {"A1": -1, "A2": -1, "BY": -1, "H1": -1, "H2": -1}
	check_eq(P.berth(["mag_wyvern"], false, free), "A1", "aircraft: the crane stands at A1")
	check_eq(P.berth(["mag_vehicle", "mag_air_ammo"], false, free), "A1", "an air car decides, not the vehicles")
	check_eq(P.berth(["mag_vehicle"], false, free), "A2", "vehicles: A2 first")
	check_eq(P.berth(["mag_supply"], false, free), "A1", "goods: the first free one")
	check_eq(P.berth(["mag_supply"], true, free), "BY", "a through train")
	var full := {"A1": 5, "A2": -1, "BY": 6, "H1": -1, "H2": -1}
	check_eq(P.berth(["mag_basilisk"], false, full), "", "aircraft never go to A2")
	check_eq(P.berth(["mag_vehicle"], false, {"A1": -1, "A2": 4}), "A1", "vehicles: A1 when A2 is taken")
	check_eq(P.berth(["mag_supply"], false, full), "A2", "goods: A2 when A1 is taken")
	check_eq(P.berth(["mag_supply"], true, full), "", "through trains never stop on A1 or A2")
	check_eq(P.berth(["mag_supply"], true, {"A1": -1, "A2": -1, "BY": 6}), "", "not even when both are free")
	check_eq(P.berth(["mag_furies"], false, full, 5), "A1", "its own berth counts as free")
	check_eq(P.berth(["mag_supply"], false, {"A1": 1, "A2": 2, "H1": -1, "H2": -1}), "", "a siding takes no train")
	var rows := [{"id": 9, "rank": "freight"}, {"id": 4, "rank": "people"}, {"id": 8, "rank": "evacuation"}, {"id": 3, "rank": "people"}, {"id": 1, "rank": "life"}]
	check_eq(P.queue(rows), [8, 1, 3, 4, 9], "evacuation, life goods, troops and vehicles, freight; then the lower id")
	rows.reverse()
	check_eq(P.queue(rows), [8, 1, 3, 4, 9], "the order of the rows does not matter")


func test_make_up() -> void:
	var full := ["mag_vehicle", "mag_troop", "mag_wyvern", "mag_supply", "mag_vehicle", "mag_fuel"]
	var a1: Array = P.make_up(full, "A1")
	check_eq(a1, ["mag_wyvern", "mag_troop", "mag_fuel", "mag_supply", "mag_vehicle", "mag_vehicle"], "a full A1 train in the order of the bays")
	var s: Array = P.stops(a1, "A1")
	check_eq(s.size(), 1, "one stop serves all six")
	check_eq(s[0], {"first": 5, "serve": [[0, 5], [1, 4], [2, 3], [3, 2], [4, 1], [5, 0]]}, "each car at its bay, the aircraft at bay 5")
	var a2: Array = P.make_up(["mag_vehicle", "mag_vehicle", "mag_vehicle", "mag_troop", "mag_bulk", "mag_supply"], "A2")
	check_eq(P.stops(a2, "A2").size(), 1, "three vehicle cars on A2: bay 5 takes the third")
	var gap: Array = P.stops(["mag_troop", "mag_supply"], "A1")
	check_eq(gap, [{"first": 4, "serve": [[0, 4]]}, {"first": 3, "serve": [[1, 2]]}], "a car is missing between: the train moves up by one")
	for cars in [["mag_supply", "mag_supply", "mag_supply"], ["mag_troop", "mag_troop"], ["mag_vehicle", "mag_vehicle", "mag_vehicle", "mag_vehicle", "mag_vehicle", "mag_vehicle"]]:
		for track in ["A1", "A2"]:
			var seen := {}
			for q in P.stops(P.make_up(cars, track), track):
				for pair in q.serve:
					check(not seen.has(pair[0]), "a car is served once")
					seen[pair[0]] = true
			check_eq(seen.size(), cars.size(), "every car of %s is served on %s" % [cars, track])
	check_eq(P.stops(["mag_wyvern"], "A2"), [], "no crane on A2")
	check_eq(P.make_error([], 6), "count", "no cars")
	check_eq(P.make_error(["mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply"], 6), "count", "seven cars")
	check_eq(P.make_error(["mag_nose"], 6), "type", "the nose is no car")
	check_eq(P.make_error([3], 6), "type", "a number is no car")
	check_eq(P.make_error(["mag_wyvern", "mag_furies"], 6), "air", "one crane bay, one air car")
	check_eq(P.make_error(full, 6), "", "a full train")


func test_cars_for_a_load() -> void:
	var room := {"mag_supply": 650, "mag_fuel": 600, "mag_troop": 48, "mag_vehicle": 2, "mag_wyvern": 1}
	check_eq(P.cars_for({"mag_supply": 651, "mag_troop": 48}, room, 6), {"cars": ["mag_troop", "mag_supply", "mag_supply"], "over": {}}, "651 goods need a second car")
	check_eq(P.cars_for({"mag_supply": 650}, room, 6).cars.size(), 1, "650 goods fill one")
	var much: Dictionary = P.cars_for({"mag_vehicle": 9, "mag_fuel": 3000, "mag_wyvern": 2}, room, 6)
	check_eq(much.cars.size(), 6, "never more than six cars")
	check_eq(much.cars.count("mag_wyvern"), 1, "one air car a train")
	check_eq(much.over, {"mag_wyvern": 1, "mag_fuel": 1200, "mag_vehicle": 5}, "what found no room is named to the unit")
	var g := {"width": 3700, "height": 3600, "tray": 8500, "deck": 12000}
	var apc := [7050, 3680, 2940]
	check_eq(P.carrier_takes([apc, apc, apc], g), 2, "two vehicles that fit a tray each")
	check_eq(P.carrier_takes([[9540, 3400, 2320], apc], g), 1, "a long one needs both trays")
	check_eq(P.carrier_takes([apc, [9540, 3400, 2320]], g), 1, "a long one does not fit behind another")
	check_eq(P.carrier_takes([[11910, 4000, 2660]], g), 0, "a main battle tank is too wide")
	check_eq(P.carrier_takes([[6200, 3000, 9700]], g), 0, "an aerostat truck is too high")
	for a in P.BAY_USE:
		for i in 6:
			check_eq(P.BAY_USE[a][i], preload("res://sim/systems/yard_plan13.gd").bay("%s:%d" % [a, i]).use, "bay %s:%d as in the yard data" % [a, i])
