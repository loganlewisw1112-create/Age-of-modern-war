extends "res://tests/test_base.gd"
## G13 slice 9, job P1: the shared grid (sim/systems/grid_plan13.gd). U3-41: the six worked examples of docs/g13/POWER_GRID.md 3.3 to the unit, then random networks.

var P: GDScript = preload("res://sim/systems/grid_plan13.gd")   # a variable, so that the fault runner can put a broken copy here


func _row(id: int, make: int, battery: int, need := [40, 30, 50]) -> Dictionary:
	return {"id": id, "need": {"life": need[0], "defense": need[1], "production": need[2]}, "make": make, "battery": battery, "reserve": 100, "rate": 60}


func _line(id: int, a: int, b: int, limit := 200) -> Dictionary:
	return {"id": id, "a": a, "b": b, "limit": limit}


func test_example_1_full_and_poor() -> void:
	var r: Dictionary = P.share([_row(1, 200, 100), _row(2, 20, 0)], [_line(9, 1, 2)])
	check_eq(r.sent, {1: 80, 2: 0}, "A sends 80")
	check_eq(r.by_class[2], {"life": 20, "defense": 30, "production": 30}, "what B gets")
	check_eq(r.short[2], {"life": 0, "defense": 0, "production": 20}, "production is 20 short")
	check_eq(r.line_flow, {9: 80}, "the line carries 80 from A to B")


func test_example_2_small_spare() -> void:
	var r: Dictionary = P.share([_row(1, 150, 100), _row(2, 20, 0)], [_line(9, 1, 2)])
	check_eq(r.sent[1], 30, "A sends its 30 spare")
	check_eq(r.by_class[2], {"life": 20, "defense": 10, "production": 0}, "full life support, 10 of 30 defense, no production")
	check_eq(r.short[1], {"life": 0, "defense": 0, "production": 0}, "A loses nothing")
	check_eq(r.from_battery[1], 0, "nothing out of A's battery")


func test_example_3_fair() -> void:
	var r: Dictionary = P.share([_row(1, 170, 100), _row(2, 20, 0), _row(3, 20, 0)], [_line(8, 1, 2), _line(9, 1, 3)])
	check_eq(r.got, {1: 0, 2: 25, 3: 25}, "each gets 25")
	for id in [2, 3]:
		check_eq(r.by_class[id], {"life": 20, "defense": 5, "production": 0}, "full life support and 5 defense")


func test_example_4_cut() -> void:
	var r: Dictionary = P.share([_row(1, 200, 100), _row(2, 20, 0)], [])
	check_eq(r.sent, {1: 0, 2: 0}, "A sends nothing")
	check_eq(r.short[2].life, 20, "B is 20 short on life support")


func test_example_5_battery_down_to_reserve() -> void:
	var r: Dictionary = P.share([_row(1, 120, 140), _row(2, 80, 0)], [_line(9, 1, 2)])
	check_eq(r.sent[1], 40, "A sends 40")
	check_eq(r.from_battery[1], 40, "out of its battery, down to the reserve of 100")
	check_eq(r.short[2], {"life": 0, "defense": 0, "production": 0}, "B is fully fed")
	check_eq(P.share([_row(1, 120, 400), _row(2, 0, 0)], [_line(9, 1, 2)]).sent[1], 60, "a battery gives 60 a second at most")


func test_example_6_through_a_third() -> void:
	var r: Dictionary = P.share([_row(1, 200, 100), _row(2, 120, 0), _row(3, 80, 0)], [_line(8, 1, 2), _line(9, 2, 3, 30)])
	check_eq(r.got, {1: 0, 2: 0, 3: 30}, "C gets 30 through B")
	check_eq(r.short[3].production, 10, "and is 10 short on production")
	check_eq(r.line_use, {8: 30, 9: 30}, "both lines carry 30")


func test_importance_before_turn() -> void:
	# 2 is short on defense, 3 on life support: 3 is served first though its id is higher
	var rows := [_row(1, 140, 100), _row(2, 40, 0), _row(3, 20, 0)]
	var r: Dictionary = P.share(rows, [_line(8, 1, 2), _line(9, 1, 3)])
	check_eq(r.by_class[3].life, 20, "every life support shortage before any defense shortage")
	check_eq(r.got[2], 0, "nothing left for defense")
	rows[0].make = 150
	r = P.share(rows, [_line(8, 1, 2), _line(9, 1, 3)])
	check_eq([r.by_class[2].defense, r.by_class[3].defense], [5, 5], "then turns of 5 by id")


func test_nearest_donor() -> void:
	# 4 is short; 1 is two lines away, 7 and 3 are one line away
	var rows := [_row(1, 200, 0), _row(3, 230, 0), _row(4, 100, 0), _row(5, 120, 0), _row(7, 230, 0)]
	var lines := [_line(20, 1, 5), _line(21, 5, 4), _line(22, 7, 4), _line(23, 3, 4)]
	var r: Dictionary = P.share(rows, lines)
	check_eq(r.sent, {1: 0, 3: 10, 4: 0, 5: 0, 7: 10}, "nearest first, then the lowest id (3 has 10 spare after filling its reserve)")
	check_eq(r.short[4].production, 0, "fed")
	rows[1].make = 240
	check_eq(P.share(rows, lines).sent, {1: 0, 3: 20, 4: 0, 5: 0, 7: 0}, "the lower id alone, when it has enough")


func test_rings_are_taken_off() -> void:
	# 5 units round 1 > 2 > 3 > 1 and 7 real ones from 1 to 3 (line 21 back from 3 to 1 is written from the lower id: -5)
	var net: Dictionary = P._net([1, 2, 3], [_line(20, 1, 2), _line(21, 3, 1), _line(22, 2, 3)])
	net.lines[0].flow = 12
	net.lines[1].flow = -5
	net.lines[2].flow = 12
	P._cancel_rings([1, 2, 3], net)
	check_eq(net.lines.map(func(l): return l.flow), [7, 0, 7], "the circle is gone, the 7 units still arrive")


func test_poor_bunker_gives_nothing() -> void:
	var row := _row(1, 0, 500)
	var o: Dictionary = P.own(row)
	check_eq(o.short, {"life": 0, "defense": 10, "production": 50}, "its own battery gives 60 a second: 40 to life support, 20 to defense")
	check_eq(int(o.spare_battery) + int(o.spare_make), 0, "a bunker with a shortage has no spare")
	check_eq(P.own(_row(1, 150, 40)).refill, 30, "what is left fills the battery first")
	check_eq(P.own(_row(1, 150, 40)).spare_make, 0, "so nothing is spare")
	check_eq(P.own(_row(1, 100, 130)), {"short": {"life": 0, "defense": 0, "production": 0}, "from_battery": 20, "refill": 0, "spare_make": 0, "spare_battery": 10}, "own use first, then 10 above the reserve")


func test_random_networks_with_loops() -> void:
	var rng := RandomNumberGenerator.new()
	var shared := 0
	var loops := 0
	for seed_no in 5:
		rng.seed = 9100 + seed_no
		for round_no in 240:
			var count := rng.randi_range(2, 10)
			var rows: Array = []
			for i in count:
				rows.append({"id": 3 + i * 7, "need": {"life": rng.randi_range(0, 60), "defense": rng.randi_range(0, 40), "production": rng.randi_range(0, 80)},
					"make": rng.randi_range(0, 320), "battery": rng.randi_range(0, 300), "reserve": rng.randi_range(0, 150), "rate": 60})
			var lines: Array = []
			for i in range(1, count):
				lines.append(_line(500 + i, 3 + i * 7, 3 + rng.randi_range(0, i - 1) * 7, rng.randi_range(0, 120)))
			for extra in rng.randi_range(0, 5):
				var a := rng.randi_range(0, count - 1)
				var b := rng.randi_range(0, count - 1)
				if a != b:
					lines.append(_line(600 + extra, 3 + a * 7, 3 + b * 7, rng.randi_range(0, 120)))
					loops += 1
			var r: Dictionary = P.share(rows, lines)
			shared += _check_share(rows, lines, r, "seed %d round %d" % [seed_no, round_no])
			# the same bunkers and lines in another order, and lines named from the other end
			var rows2 := rows.duplicate(true)
			var lines2 := lines.duplicate(true)
			for list in [rows2, lines2]:
				for i in range(list.size() - 1, 0, -1):
					var j := rng.randi_range(0, i)
					var keep = list[i]
					list[i] = list[j]
					list[j] = keep
			for l in lines2:
				if rng.randi_range(0, 1) == 1:
					var a = l.a
					l.a = l.b
					l.b = a
			check(var_to_bytes(P.share(rows2, lines2)) == var_to_bytes(r), "seed %d round %d: the order of the rows changes the answer" % [seed_no, round_no])
			if failures.size() > 10:
				return
	check(shared > 20000 and loops > 1000, "the networks really share (%d units) and have loops (%d)" % [shared, loops])


func _check_share(rows: Array, lines: Array, r: Dictionary, name: String) -> int:
	var sent := 0
	var got := 0
	var flow := {}
	for row in rows:
		var id: int = row.id
		var own: Dictionary = P.own(row)
		sent += r.sent[id]
		got += r.got[id]
		flow[id] = r.got[id] - r.sent[id]
		check(r.sent[id] == 0 or r.got[id] == 0, "%s: %d sends and gets" % [name, id])
		check(r.sent[id] >= 0 and r.got[id] >= 0, "%s: nothing below zero" % name)
		var missing := 0
		for c in ["life", "defense", "production"]:
			missing += own.short[c]
			check_eq(r.short[id][c] + r.by_class[id][c], own.short[c], "%s: %d %s: what came and what is missing" % [name, id, c])
			check(r.short[id][c] >= 0, "%s: %d gets no more %s than it lacks" % [name, id, c])
		if r.sent[id] > 0:
			check_eq(missing, 0, "%s: donor %d has a shortage of its own" % [name, id])
			var out: int = r.from_battery[id]
			check(row.battery - own.from_battery - out >= row.reserve or out == 0, "%s: donor %d falls below its reserve" % [name, id])
			check(own.from_battery + out <= 60, "%s: the battery of %d gives more than 60" % [name, id])
			check(r.sent[id] - out <= own.spare_make, "%s: donor %d sends more than it makes" % [name, id])
			check(row.make + own.from_battery + out == row.need.life + row.need.defense + row.need.production + own.refill + (own.spare_make - (r.sent[id] - out)) + r.sent[id],
				"%s: the books of donor %d" % [name, id])
	check_eq(sent, got, "%s: sent = received" % name)
	var goes := {}
	for l in lines:
		var f: int = r.line_flow[l.id]
		check(absi(f) <= l.limit and absi(f) == r.line_use[l.id], "%s: line %d carries %d of %d" % [name, l.id, f, l.limit])
		var low := mini(l.a, l.b)
		var high := maxi(l.a, l.b)
		flow[low] += f
		flow[high] -= f
		if f != 0:
			var from := low if f > 0 else high
			goes[from] = goes.get(from, []) + [high if f > 0 else low]
	for id in flow:
		check_eq(flow[id], 0, "%s: what runs in and out of %d" % [name, id])
	# no circles: take away again and again every bunker that nothing leaves
	var again := true
	while again:
		again = false
		for id in goes.keys():
			goes[id] = goes[id].filter(func(t): return goes.has(t))
			if goes[id].is_empty():
				goes.erase(id)
				again = true
	check(goes.is_empty(), "%s: units run in a circle" % name)
	# nobody is short while a donor with spare could still reach it
	for row in rows:
		var o: Dictionary = P.own(row)
		if o.spare_make + o.spare_battery - r.sent[row.id] > 0:
			var seen := {row.id: true}
			var line := [row.id]
			while not line.is_empty():
				var here = line.pop_front()
				for l in lines:
					if here != l.a and here != l.b:
						continue
					var there = l.b if here == l.a else l.a
					var used: int = r.line_flow[l.id] * (1 if here < there else -1)
					if not seen.has(there) and l.limit - used > 0:
						seen[there] = true
						line.append(there)
						for c in ["life", "defense", "production"]:
							check(r.short[there][c] == 0, "%s: %d is short though %d could still send" % [name, there, row.id])
	return sent


func test_whole_numbers() -> void:
	var r: Dictionary = P.share([_row(1, 200, 100), _row(2, 20, 0)], [_line(9, 1, 2)])
	check(not var_to_str(r).contains("."), "no fractions in the answer")
