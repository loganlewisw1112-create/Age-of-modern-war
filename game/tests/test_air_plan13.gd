extends "res://tests/test_base.gd"
## G13 slice 5 AIR-02, the timetable rules alone (air_plan13.gd): the owner's example, convoys, iris, hovering, and a property test: thousands of random
## requests with losses in between, judged by rules written here on their own. The same test must fail for every broken copy of the rules (MUTANTS).

const Plan = preload("res://sim/systems/air_plan13.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const PATH := "res://sim/systems/air_plan13.gd"
const MARGIN := 20
const LEAD := 10
const SEEDS := 20
const REQUESTS := 160

## [what is broken, the line, what it becomes]
const MUTANTS := [
	["no margin", "					var d := _push(c, t, w, m)", "					var d := _push(c, t, w, 0)"],
	["no floor between aircraft", "absi(c[0] - w[0]) == 1 and c[3] == 1", "false and c[3] == 1"],
	["deepest floor first", "a.floor < b.floor if", "a.floor > b.floor if"],
	["last asked first", "return a.req < b.req", "return a.req > b.req"],
	["hovering aircraft hold nobody up", "				todo.append(id)\n", "				held.erase(id)\n				break\n"],
	["nobody moves up after a loss", "		row.state = \"past\"\n	replan(lane, now)", "		row.state = \"past\""],
	["the iris is not waited for", "from = maxi(from, iris_ready(lane, now) - c[1])", "pass"],
	["a broken segment is entered", "if c[1] == now and c[3] == 1 and (lane.broken.has(c[0]) or", "if c[1] == now and c[3] == 1 and (false or"],
	["launched towards a broken segment", "		if lane.broken.has(c[0]):\n			return", "		if false:\n			return"],
	["repairs wake nobody", "		lane.broken = broken.duplicate()\n		replan(lane, now - 1)", "		lane.broken = broken.duplicate()\n		if not broken.is_empty():\n			replan(lane, now - 1)"],
	["a lost aircraft leaves no margin", "		row.end = now + 1\n		row.state = \"past\"", "		lane.rows.erase(id)"],
	["the margin is forgotten at the end", "row.state == \"past\" and row.end + m <= now", "row.state == \"past\" and row.end <= now"],
	["the iris shuts on them", "c[0] == PORTAL and c[2] > now and", "c[0] == PORTAL and c[1] > now + 12 and"],
]


func _lane() -> Dictionary:
	return Plan.new_lane("launch tube", true)


func _run_to(lane: Dictionary, from: int, to: int, broken := {}) -> void:
	for t in range(from + 1, to + 1):
		Plan.tick(lane, t, broken)


func test_the_owners_example() -> void:
	var lane := _lane()
	# asked in the wrong order: strike fighter on B8, transport on B6, six drones on B2
	var strike := Plan.add(lane, 1, "launch", 1, 7, Plan.launch(7), 0)
	var transport := Plan.add(lane, 2, "launch", 2, 5, Plan.launch(5), 0)
	var drones := Plan.add(lane, 3, "eject", 3, 1, Plan.eject(1, 6), 0)
	check_eq([drones.start, drones.end], [71, 191], "drones first: iris open at 3 s, first one through half a second later, all out 6 s on")
	check_eq([transport.start, transport.start + 60 + 120], [71, 251], "the transport's deck slides out with them; it reaches B2 a second after the last drone")
	check_eq([strike.start, strike.start + 60 + 160], [131, 351], "the strike fighter passes B6 a second after the deck is in, and is out at 17.5 s")
	check_eq(Plan.check(lane), [], "nobody meets")
	var opened := -1
	var shut := -1
	for t in range(1, 500):
		var out := Plan.tick(lane, t, {})
		if out.opened:
			check_eq(opened, -1, "the iris opens once")
			opened = t
		if out.shut:
			shut = t
	check_eq(opened, 60, "open half a second before the first drone")
	check_eq(shut, 351 + 59, "shut 3 s after the last aircraft is out")
	check(lane.rows.is_empty(), "all done and forgotten")


func test_convoy_and_way_back() -> void:
	var lane := _lane()
	var a := Plan.add(lane, 1, "launch", 1, 7, Plan.launch(7), 0)
	var b := Plan.add(lane, 2, "launch", 2, 9, Plan.launch(9), 0)
	check_eq(b.start + 60 + 20 * 2, a.start + 140 + 20, "B10's aircraft passes B8 when the deck there is in, with the margin")
	var near := 99.0
	for t in range(b.start + 60, a.end + 1):
		if t >= a.start + 60 and t < a.start + 60 + 160 and t < b.start + 60 + 200:
			near = minf(near, Plan.where(b, t).depth - Plan.where(a, t).depth)
	check(near >= 2.0, "a convoy, never less than a whole floor between the two (%.2f)" % near)
	var back := Plan.add(lane, 3, "return", 3, 3, Plan.descend(3), 5)
	check(back.start >= 0 and Plan.check(lane).is_empty(), "a descent finds its gap")
	check(back.claims[0][1] >= b.start + 60 + 200 + 20, "after the convoy has gone through the portal")
	var lane2 := _lane()
	Plan.add(lane2, 1, "launch", 1, 7, Plan.launch(7), 0, 1000)
	var early := Plan.add(lane2, 2, "return", 2, 3, Plan.descend(3), 5)
	check(not Plan.in_the_way(lane2, early), "there is time before a launch booked for 50 s on")
	var late := Plan.add(lane2, 3, "return", 3, 3, Plan.descend(3), 6, 900)
	check(Plan.in_the_way(lane2, late), "and none right before it")


func test_iris_stays_open_only_for_the_next_within_six_seconds() -> void:
	for gap in [100, 200]:
		var lane := _lane()
		var a := Plan.add(lane, 1, "eject", 1, 0, Plan.eject(0, 1), 0)
		Plan.add(lane, 2, "eject", 2, 0, Plan.eject(0, 1), 0, a.end + gap)
		var low := 60
		for t in range(1, a.end + gap + 1):
			Plan.tick(lane, t, {})
			if t > a.end:
				low = mini(low, lane.iris.pos)
		check_eq(low == 60, gap == 100, "gap of %d ticks: iris %s" % [gap, "stays open" if gap == 100 else "shuts and opens again"])
		check_eq(lane.iris.pos, 60, "open for the second")


func test_hovering_before_a_broken_section() -> void:
	var lane := _lane()
	var a := Plan.add(lane, 1, "launch", 1, 7, Plan.launch(7), 0)
	var b := Plan.add(lane, 2, "launch", 2, 9, Plan.launch(9), 0)
	var c := Plan.add(lane, 3, "launch", 3, 1, Plan.launch(1), 0)
	var t: int = a.start + 100   # the first is in B6, below the section that breaks
	_run_to(lane, 0, t)
	var end: int = a.end
	_run_to(lane, t, t + 400, {4: true})
	check_eq([Plan.where(a, t + 400).depth > 4.0, a.state], [true, "run"], "the first hovers below B5")
	check(Plan.where(b, t + 400).depth - Plan.where(a, t + 400).depth > 1.0, "the second behind it, a floor apart")
	check_eq(Plan.check(lane), [], "nobody meets")
	check(c.state == "past" or not lane.rows.has(3), "B2 above the break has launched")
	_run_to(lane, t + 400, t + 1200)
	check(lane.rows.is_empty() and end > 0, "both out after the repair")


# ---------------------------------------------------------------- the property test
class Judge:
	## Its own reading of the rules; it shares nothing with the planner but the lane's records.
	var last := {}      # segment -> [id, last tick it was held]
	var place := {}     # id -> segment it moved in last
	var error := ""

	func fail(text: String) -> void:
		if error == "":
			error = text

	func see(lane: Dictionary, now: int) -> void:
		var here := {}
		for id in lane.rows:
			var row: Dictionary = lane.rows[id]
			if row.state != "run":
				continue
			var at := -99
			for c in row.claims:
				if c[1] > now or now >= c[2]:
					continue
				if last.has(c[0]) and last[c[0]][0] != id and now - last[c[0]][1] <= MARGIN:
					fail("tick %d: %d holds segment %d, %d left it at %d" % [now, id, c[0], last[c[0]][0], last[c[0]][1]])
				last[c[0]] = [id, now]
				if c[3] == 1 and row.kind != "eject":
					at = maxi(at, c[0])
					if c[0] == -1 and lane.iris.pos < lane.iris.full:
						fail("tick %d: %d crosses a portal that is not open" % [now, id])
				if c[3] == 1 and row.kind == "eject" and c[0] == -1 and lane.iris.pos < lane.iris.full:
					fail("tick %d: drones of %d leave through a portal that is not open" % [now, id])
			if at > -99:
				if place.has(id) and absi(place[id] - at) > 1:
					fail("tick %d: %d jumps from %d to %d" % [now, id, place[id], at])
				if place.get(id, at) != at and lane.broken.has(at):
					fail("tick %d: %d enters broken segment %d" % [now, id, at])
				place[id] = at
				here[id] = at
		for a in here:
			for b in here:
				if a < b and absi(here[a] - here[b]) < 2:
					fail("tick %d: %d and %d are less than a floor apart" % [now, a, b])

	func meets(a: Array, at: int, b: Array) -> bool:
		for c in a:
			for d in b:
				if c[0] == d[0] and at + c[1] - d[2] < MARGIN and d[1] - at - c[2] < MARGIN:
					return true
				if absi(c[0] - d[0]) == 1 and c[3] + d[3] == 2 and at + c[1] < d[2] and d[1] < at + c[2]:
					return true
		return false

	func before(a: Dictionary, b: Dictionary) -> bool:
		return [a.req, a.floor, a.id] < [b.req, b.floor, b.id]

	## Each waiting row has the earliest start that is free beside those that fly and those before it in the order: nobody later delays it.
	func order(lane: Dictionary, now: int, open_at: int) -> void:
		var left := 6
		for id in lane.rows:
			var row: Dictionary = lane.rows[id]
			if row.state != "wait" or row.start < 0 or left == 0:
				continue
			left -= 1
			var ahead: Array = lane.rows.values().filter(func(o): return o.start >= 0 and (o.state != "wait" or before(o, row)))
			var cross := 0
			for c in row.rel:
				if c[0] == -1:
					cross = c[1]
			for t in range(maxi(maxi(now + 1, row.nb), open_at - cross), row.start + 1):
				var free: bool = t + cross >= open_at and not ahead.any(func(o): return meets(row.rel, t, o.claims))
				if free != (t == row.start):
					fail("tick %d: booking %d (asked %d, floor %d) starts at %d, free at %d" % [now, id, row.req, row.floor, row.start, t])
					return


## One random night at the tube. "" or the first broken rule.
func _night(P: GDScript, seed: int, requests: int, stats := {}) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lane: Dictionary = P.new_lane("launch tube", true)
	var judge := Judge.new()
	var broken := {}
	var next_id := 1
	var calm := 0
	var now := 0
	var idle := 0
	while next_id <= requests or not lane.rows.is_empty():
		now += 1
		var asking := next_id <= requests
		var stir := false
		if asking and rng.randi_range(0, 199) == 0:
			for n in rng.randi_range(1, 4):   # several in one tick, any floor first
				var floor := rng.randi_range(0, 9)
				var kind: String = ["launch", "launch", "return", "eject"][rng.randi_range(0, 3)]
				var rel: Array = P.launch(floor) if kind == "launch" else (P.descend(floor) if kind == "return" else P.eject(floor, rng.randi_range(1, 6)))
				P.add(lane, next_id, kind, next_id, floor, rel, now - 1, now + rng.randi_range(-50, 200) if rng.randi_range(0, 3) == 0 else 0)
				next_id += 1
			stir = true
		if asking and rng.randi_range(0, 299) == 0 and not lane.rows.is_empty():
			P.drop(lane, lane.rows.keys()[rng.randi_range(0, lane.rows.size() - 1)], now - 1)
			stats.lost = int(stats.get("lost", 0)) + 1
			stir = true
		if rng.randi_range(0, 499) == 0 and asking:
			broken[rng.randi_range(0, 9)] = now + rng.randi_range(20, 500)
			stats.broken = int(stats.get("broken", 0)) + 1
		if rng.randi_range(0, 799) == 0 and asking and not lane.iris.jam:
			lane.iris.jam = true
			P.replan(lane, now - 1)
			broken["iris"] = now + rng.randi_range(20, 300)
			stats.jams = int(stats.get("jams", 0)) + 1
		for s in broken.keys():
			if broken[s] <= now or not asking:
				broken.erase(s)
				if s is String:
					lane.iris.jam = false
					P.replan(lane, now - 1)
		lane.iris.slow = asking and (now / 700) % 4 == 3   # the power fails now and then
		var segs := {}
		for s in broken:
			if s is int:
				segs[s] = true
		calm = calm + 1 if broken.is_empty() and not lane.held and not lane.iris.slow else 0
		if stir and calm > 300:
			var open_at: int = now + (maxi(0, lane.iris.since + LEAD - now) if lane.iris.pos == lane.iris.full else lane.iris.full - lane.iris.pos + LEAD)
			judge.order(lane, now - 1, open_at)
			stats.judged = int(stats.get("judged", 0)) + 1
		for id in P.tick(lane, now, segs).began:
			for c in lane.rows[id].claims:
				if segs.has(c[0]):
					judge.fail("tick %d: %d is launched towards broken segment %d" % [now, id, c[0]])
		judge.see(lane, now)
		idle = 0 if asking else idle + 1
		if idle > 60000 or judge.error != "":
			break
	if judge.error == "" and not lane.rows.is_empty():
		judge.fail("%d bookings wait for ever" % lane.rows.size())
	stats.requests = int(stats.get("requests", 0)) + next_id - 1
	stats.ticks = int(stats.get("ticks", 0)) + now
	return judge.error


func test_thousands_of_random_requests_with_losses() -> void:
	var stats := {}
	for seed in range(1, SEEDS + 1):
		check_eq(_night(Plan, seed, REQUESTS, stats), "", "night %d" % seed)
	print("AIRPLAN %s" % stats)
	check(stats.requests >= 3000 and stats.lost > 50 and stats.broken > 50 and stats.jams > 20 and stats.judged > 200, "enough was asked, lost and judged: %s" % stats)


func test_every_broken_copy_of_the_rules_is_caught() -> void:
	var source := FileAccess.get_file_as_string(PATH).replace("\r\n", "\n")
	for m in MUTANTS:
		if not check(source.contains(m[1]), "%s: the line is there" % m[0]):
			continue
		var copy := GDScript.new()
		copy.source_code = source.replace(m[1], m[2])
		if not check_eq(copy.reload(), OK, "%s: compiles" % m[0]):
			continue
		var caught := ""
		for seed in range(1, SEEDS + 1):
			caught = _night(copy, seed, REQUESTS)
			if caught != "":
				break
		check(caught != "", "MUTANT SURVIVED: %s" % m[0])
		print("MUTANT %s: %s" % [m[0], caught])
