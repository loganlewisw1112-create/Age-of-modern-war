extends "res://tests/test_base.gd"
## G13 slice 9, job P1: the maglev yard's floor, ways and blocks (sim/systems/yard_plan13.gd, content13/maglev/yard.json). The rules behind U3-33.

var P: GDScript = preload("res://sim/systems/yard_plan13.gd")   # a variable, so that the fault runner can put a broken copy here
const FLOOR := "res://tools/art/g13_floor_maglev.gd"            # the approved drawing, loaded only where a test compares with it
const HALF := 460            # half the width of the APC (3.68 m), the widest vehicle a train takes
const FULL_DOWN := -1625     # the floor of the underpass, 6.5 m down
const VEHICLE_TRAYS := ["A1:0", "A1:1", "A2:0", "A2:1", "A2:5"]


## Every 100 milli-tiles along a way: [[x, y, z]].
func _along(a: String, b: String, step := 100) -> Array:
	var out: Array = []
	var n: int = P.length(a, b)
	for d in range(0, n, step):
		out.append(P.pose(a, b, d).at)
	out.append(P.pose(a, b, n).at)
	return out


func _in(p: Array, r: Array, grow := 0) -> bool:
	return p[0] > r[0] - grow and p[0] < r[2] + grow and p[1] > r[1] - grow and p[1] < r[3] + grow


func test_floor() -> void:
	check_eq(P.size(), [48000, 29000], "48 x 29 tiles: 4 m are 1 tile, f before r")
	check_eq(P.bays().size(), 12, "six bays on two tracks")
	check_eq(P.bay("A1:0"), {"track": "A1", "slot": 0, "x0": 2850, "x1": 7500, "use": "vehicle"}, "bay 0 from f 11.4 to 30 m")
	check_eq(P.bay("A1:5").use, "air", "the crane bay is on A1")
	check_eq(P.bay("A2:5").use, "vehicle", "on A2 bay 5 is a vehicle bay")
	check_eq(P.bay("A3:0"), {}, "no such bay")
	check_eq(P.car_at("A1", 5), [28425, 8275], "the aircraft car under the crane: f 113.7, r 33.1 m")
	check_eq(P.track_rect("A2"), [0, 19250, 48000, 20200], "A2: r 77 to 80.8 m, along the whole floor")
	check_eq(P.table("T1"), {"rect": [38000, 5125, 42650, 9250], "track": "A1", "siding": "H1"}, "table 1")
	check_eq(P.table("T2").siding, "H2", "table 2")
	check_eq(P.lift_rect("terminal"), [42500, 11250, 46500, 17250], "terminal lift 16 x 24 m")
	check_eq(P.lift_rect("main"), [1000, 1000, 5000, 5000], "the main lift stands on its fixed tiles 1 to 4")
	check_eq(P.place("LM").at, [5600, 3000, 0], "the main lift's landing: floor tile (5.6, 3.0)")
	check_eq(P.trays("A1:0", "out"), ["A1:0:out:0", "A1:0:out:1"], "two trays a side")
	check_eq(P.trays("A1:2", "in"), [], "no trays at a goods bay")


func test_data_is_the_approved_floor() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content13/maglev/yard.json"))
	var lay := FileAccess.get_file_as_string("res://docs/g13/maglev/layout_v7.json").replace("\r\n", "\n")
	check_eq(raw.source_sha256, lay.sha256_text(), "made from this very layout")
	var layout: Dictionary = JSON.parse_string(lay)
	for item in layout.items:
		var want := [roundi(item.f[0] * 250), roundi(item.r[0] * 250), roundi(item.f[1] * 250), roundi(item.r[1] * 250)]
		for where in [["W ramp N", "ramps", "RWN"], ["W ramp island", "ramps", "RWI"], ["W ramp S", "ramps", "RWS"], ["E ramp N", "ramps", "REN"], ["E ramp island", "ramps", "REI"], ["E ramp S", "ramps", "RES"],
				["W underpass", "under", "W underpass"], ["E underpass", "under", "E underpass"], ["aircraft crossing", "", "crossing"], ["heavy lift", "heavy", "heavy lift"], ["big launch tube", "heavy", "big launch tube"]]:
			if item.id == where[0]:
				var have: Array = raw[where[2]] if where[1] == "" else raw[where[1]][where[2]]
				check_eq(have.map(func(n): return int(n)), want, "%s as in the layout" % item.id)


## The four ways the approved film really drives, and the aircraft cart: the rule's route is the same line.
func test_routes_are_the_drawn_ways() -> void:
	var F: GDScript = load(FLOOR)
	var drawn: Dictionary = F.paths()
	for q in [["swap_in", "uej", "A2:1:in:0", ["uej", "rei", "xm_s", "sw1", "sw2", "sw3", "A2:1:in:0"]], ["swap_out", "A2:1:out:0", "ues", ["A2:1:out:0", "sb2", "xs_w", "res", "ues"]],
			["stacker", "ST", "uen", ["ST", "nm2", "nm3", "xn_e", "ren", "uen"]], ["lift_out", "LT", "uwj", ["LT", "ne4", "ne3", "ne2", "ne1", "xm_c", "rwi", "uwj"]]]:
		var r: Dictionary = P.route(q[1], q[2])
		check_eq(r.get("nodes", []), q[3], "%s: the shortest way is the drawn one" % q[0])
		if r.is_empty():
			continue
		var line: Array = []
		for i in range(1, r.nodes.size()):
			line.append_array(_along(r.nodes[i - 1], r.nodes[i], 25))
		var near := 0
		var all := 0
		var worst := 0
		for p: Vector3 in drawn[q[0]].p:
			var at := [roundi(p.x * 250), roundi(p.y * 250), roundi(p.z * 250)]
			if at[2] <= FULL_DOWN + 100:        # the film ends where the slab runs in under the floor
				continue
			var best := 1 << 40
			for s in line:
				best = mini(best, (s[0] - at[0]) * (s[0] - at[0]) + (s[1] - at[1]) * (s[1] - at[1]))
			best = P.isqrt(best)
			worst = maxi(worst, best)
			all += 1
			if best <= 250:
				near += 1
		check(worst <= 500, "%s: the drawn way is never more than 2 m (a rounded corner) off the rule's line, got %d milli-tiles" % [q[0], worst])
		check(near * 10 >= all * 8, "%s: %d of %d drawn points lie within 1 m" % [q[0], near, all])
		# and the other way round: no place of the route lies beside the drawn line
		for id in r.nodes.slice(1, -1):
			var here: Array = P.place(id).at
			var gap := 1 << 40
			for m in range(0, int(drawn[q[0]].L) + 1):
				var c: Dictionary = F.at_path(drawn[q[0]], float(m))
				gap = mini(gap, (roundi(c.f * 250) - here[0]) * (roundi(c.f * 250) - here[0]) + (roundi(c.r * 250) - here[1]) * (roundi(c.r * 250) - here[1]))
			check(P.isqrt(gap) <= 500, "%s: %s stands %d milli-tiles beside the drawn way" % [q[0], id, P.isqrt(gap)])
	check_eq(P.place("AC").at, [roundi(F.C5 * 250), roundi(F.CART_R * 250), 0], "the cart waits under the crane")
	check_eq(P.place("TT").at, [roundi(F.TTC.x * 250), roundi(F.TTC.y * 250), 0], "the turntable")


func test_no_way_over_a_track() -> void:
	var rects: Array = ["A1", "A2", "BY", "H1", "H2"].map(func(t): return [t, P.track_rect(t)]) + ["T1", "T2"].map(func(t): return [t, P.table(t).rect])
	var under := 0
	for id in P.places():
		for t in rects:
			check(not _in(P.place(id).at, t[1], HALF) or P.place(id).at[2] <= FULL_DOWN, "place %s stands on %s" % [id, t[0]])
	for w in P.ways():
		var grow: int = 100 if P.who(w[0], w[1]) == "s" else HALF
		for p in _along(w[0], w[1]):
			for t in rects:
				if _in(p, t[1], grow):
					under += 1
					if not check(p[2] <= FULL_DOWN, "%s to %s crosses %s at floor level, at %s" % [w[0], w[1], t[0], p]):
						break
	check(under > 0, "the underpasses do run below the tracks")


func test_no_way_through_a_wall() -> void:
	var d: Dictionary = P._d()
	for w in P.ways():
		var grow: int = 100 if P.who(w[0], w[1]) == "s" else HALF
		for p in _along(w[0], w[1]):
			if p[2] == 0:
				for n in d.fixed:
					if not check(not _in(p, d.fixed[n], grow - 5), "%s to %s runs into %s at %s" % [w[0], w[1], n, p]):
						return
				for n in d.ramps:
					check(not _in(p, d.ramps[n], -5) , "%s to %s drives over the open ramp %s at %s" % [w[0], w[1], n, p])
			elif p[2] < 0:
				var ok := false
				for r in d.ramps.values() + d.under.values():
					ok = ok or _in(p, r, 5)
				check(ok, "%s to %s is under the floor outside ramp and underpass, at %s" % [w[0], w[1], p])


func test_blocks() -> void:
	var names: Array = P.block_names()
	check_eq(names[0], "REN", "ramps down come first")
	for down in [["REN", "UEN", "UEJ", "REI"], ["RES", "UES", "UEJ", "REI"], ["RWI", "UWJ", "UWN", "RWN"], ["RWI", "UWJ", "UWS", "RWS"]]:
		for i in range(1, down.size()):
			check(names.find(down[i - 1]) < names.find(down[i]), "ramp and underpass in rising order: %s before %s" % [down[i - 1], down[i]])
	var way_of := {}
	for w in P.ways():
		var own: String = P.place(w[1]).block
		var need: Array = P.need(w[0], w[1])
		check(own == "" or own == String(P.place(w[0]).block) or need.has(own), "%s to %s takes the block it ends in" % w)
		for n in need:
			check(names.has(n), "%s is a block" % n)
		for ramp in ["REN", "RES", "REI", "RWN", "RWS", "RWI"]:
			if String(P.place(w[1]).block) == ramp:
				way_of[ramp] = way_of.get(ramp, 0) + 1
	check_eq(way_of.size(), 6, "all six ramps are used")
	for w in P.ways():
		check(not (P.has_way(w[1], w[0]) and P.block_kind(P.place(w[0]).block) in ["ramp", "lane", "underpass"] and P.block_kind(P.place(w[1]).block) in ["ramp", "lane", "underpass"]), "%s and %s: a lane has one direction" % w)
	check_eq(P.MOVING_MAX, P.ring_min() - 1, "one actor fewer than the shortest ring of blocks")


func test_take_and_arrive() -> void:
	var lanes := {}
	check(P.take(lanes, 4, "sw3", "A2:1:in:0"), "free: it takes the way")
	check_eq(lanes, {"A2G": 4, "A2:0:in:0": 4, "A2:0:in:1": 4, "A2:1:in:0": 4}, "gate, the trays it passes and its own, all at once")
	lanes["SW3"] = 7
	check_eq(P.blocked_by(lanes, 7, "sw3", "A2:0:in:0"), 4, "the next one waits for actor 4")
	check(not P.take(lanes, 7, "sw3", "A2:0:in:0"), "and gets nothing")
	check_eq(lanes.values().count(7), 1, "not even a part of it")
	P.arrive(lanes, 4, "A2:1:in:0")
	check_eq(lanes, {"A2:1:in:0": 4, "SW3": 7}, "there: only its own tray stays taken")
	P.leave(lanes, 4)
	check_eq(lanes, {"SW3": 7}, "gone")
	check_eq(P.book_error({}, {}, 1, "LT", "A2:0:in:0"), "", "all free")
	check_eq(P.book_error({"A2:0:in:0": 9}, {}, 1, "LT", "A2:1:in:1"), "taken", "a tray it must pass is taken")
	check_eq(P.book_error({}, {2: ["A2:1:in:1", "nb1"]}, 1, "LT", "A2:0:in:0"), "taken", "nobody goes to a tray that another still has to pass")
	check_eq(P.book_error({}, {2: ["A2:1:in:1", "ne2"]}, 1, "LT", "A2:0:in:0"), "", "but it may follow the one who is ahead on the same way")
	check_eq(P.book_error({}, {2: ["A2:1:in:1", "LT"]}, 1, "ST", "A2:0:in:0"), "taken", "from another side it could be there first")
	check_eq(P.book_error({}, {2: ["A2:0:in:0", "sw1"]}, 1, "LT", "A2:1:in:1"), "taken", "nor to one behind a tray that will be taken")
	check_eq(P.book_error({}, {2: ["LT", "se1"]}, 1, "A2:0:out:0", "LT"), "taken", "one goal, one vehicle")
	check_eq(P.book_error({}, {2: ["LM", "nb1"]}, 1, "A2:0:out:0", "LM"), "", "the main lift's landing hands over at once")
	check_eq(P.book_error({}, {2: ["LM", "nb1"], 3: ["LM", "nb2"], 4: ["LM", "rwn"], 5: ["LM", "uwn"], 6: ["LM", "uwj"], 7: ["LM", "rwi"], 8: ["LM", "xm_c"]}, 1, "A2:0:out:0", "LT"), "full", "seven are under way")
	check_eq(P.book_error({}, {}, 1, "LT", "ST"), "no_way", "the stacker door only lets out")
	check(not P.crossing_open({}, 5, -1, 3000), "the crossing opens only with its block")
	check(not P.crossing_open({"XC": 5}, 5, 2000, 3000), "and not with a train inside its braking way")
	check(P.crossing_open({"XC": 5}, 5, 4000, 3000) and P.crossing_open({"XC": 5}, 5, -1, 3000), "else it does")


func test_every_goal_can_be_reached() -> void:
	var inn: Array = []
	var out: Array = []
	for b in VEHICLE_TRAYS:
		inn.append_array(P.trays(b, "in"))
		out.append_array(P.trays(b, "out"))
	for from in ["LT", "LM", "ST"]:
		for to in inn:
			check(not P.route(from, to).is_empty(), "%s to %s" % [from, to])
	for from in out + inn:
		for to in ["LT", "LM", "RET", "SV0", "SV1"]:
			check(not P.route(from, to).is_empty(), "%s to %s" % [from, to])
	for q in [["A1:4", "stairs", "s"], ["A2:4", "stairs", "s"], ["stairs", "A2:4", "s"], ["AC", "RW", "a"], ["RW", "AC", "a"], ["PD", "WL", "c"], ["WL", "RET", "c"]]:
		check(not P.route(q[0], q[1], q[2]).is_empty(), "%s to %s" % [q[0], q[1]])
	check_eq(P.route("AC", "LT", "v"), {}, "a vehicle does not use the airframe cart's way")
	check_eq(P.route("sw3", "LT"), {}, "no way leads through a tray: whoever is on a west lane goes on to its goal first")


func test_sizes() -> void:
	check_eq(P.hall_error(3680, 2940), "", "the APC")
	check_eq(P.hall_error(4000, 2660), "", "the main battle tank has a 7 m lane for itself")
	check_eq(P.hall_error(4070, 9700), "high", "the aerostat truck does not fit under 4.6 m")
	check_eq(P.hall_error(6100, 2000), "wide", "too wide for a lane")
	check(P.may_pass(2720, 2720), "two real Strykers (2.72 m) could pass in one lane")
	check(not P.may_pass(3680, 3380), "an APC and an IFV could not: the lanes have one direction")
	check_eq(P.service_error("SV0", 11910), "long", "a main battle tank is longer than the lift bay")


func test_whole_numbers() -> void:
	var all: Array = [P.size(), P.ring_min(), P.track_rect("H1"), P.table("T2"), P.heavy_rect("heavy lift"), P.car_at("A2", 3), P.route("LT", "A1:1:in:1"), P.pose("LT", "ne4", 777)]
	for b in P.bays():
		all.append(P.bay(b))
	for w in P.ways():
		all.append([P.points(w[0], w[1]), P.length(w[0], w[1]), P.need(w[0], w[1])])
	var bad := _floats(all)
	check(bad == 0, "%d fractions in the answers" % bad)


func _floats(v: Variant) -> int:
	if v is Array:
		return v.reduce(func(n, x): return n + _floats(x), 0)
	if v is Dictionary:
		return _floats(v.keys()) + _floats(v.values())
	return 1 if typeof(v) == TYPE_FLOAT else 0


# ---------------------------------------------------------------- the crowd: all six bays of both tracks at work
func test_crowd_five_seeds() -> void:
	for seed_no in 5:
		var r := crowd(4100 + seed_no, 6000)
		var name := "seed %d" % seed_no
		for f in r.faults:
			check(false, "%s: %s" % [name, f])
		check_eq(r.idle_bays, [], "%s: every tray had a vehicle in work" % name)
		check(r.done >= 30, "%s: %d trips were finished" % [name, r.done])
		check(r.longest <= 900, "%s: nobody under way waits longer than 45 s, got %d ticks" % [name, r.longest])
		check(r.squads >= 4 and r.carts >= 4, "%s: %d squads and %d airframes got through" % [name, r.squads, r.carts])
		if seed_no == 0:
			check_eq(var_to_bytes(crowd(4100, 1500)), var_to_bytes(crowd(4100, 1500)), "the same seed gives the same yard")
		print("crowd %s: trips %d, squads %d, airframes %d, longest wait %d, called off %d, most under way %d" % [name, r.done, r.squads, r.carts, r.longest, r.back, r.most])


## actor {kind, at place, nodes, i, dist, len, speed, goal, rest (ticks it stays), wait}.
func crowd(seed_no: int, ticks: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var lanes := {}
	var actors := {}
	var out := {"faults": [], "done": 0, "longest": 0, "squads": 0, "carts": 0, "back": 0, "most": 0, "idle_bays": []}
	var used := {}
	var rects: Array = ["A1", "A2", "BY", "H1", "H2"].map(func(t): return P.track_rect(t))
	var next := 1
	var inn: Array = []
	var outer: Array = []
	var turn := 0
	var rows := [["A1:1:in:1", "A1:1:in:0", "A1:0:in:1", "A1:0:in:0"], ["A2:1:in:1", "A2:1:in:0", "A2:0:in:1", "A2:0:in:0"], ["A2:5:in:0", "A2:5:in:1"]]
	for b in VEHICLE_TRAYS:
		inn.append_array(P.trays(b, "in"))
		outer.append_array(P.trays(b, "out"))
	next = _add(actors, lanes, next, "a", "AC", 40, rng)
	for t in ticks:
		# trains unload onto free outer trays, lifts and stacker bring vehicles for the inner trays
		if t % 5 == 0:
			var tray: String = outer[rng.randi_range(0, outer.size() - 1)]
			if not lanes.has(tray):
				used[tray] = true
				next = _add(actors, lanes, next, "v", tray, rng.randi_range(10, 60), rng)
				actors[next - 1].want = ["LT", "LM", "RET", "SV0", "SV1"][rng.randi_range(0, 4)]
			var from: String = ["LT", "LM", "ST"][rng.randi_range(0, 2)]
			turn = (turn + 1) % rows.size()                       # one row of trays after the other, in each the far tray first
			for to in rows[turn] if not lanes.has(P.place(from).block) else []:
				if P.book_error(lanes, _booked(actors), next, from, to) == "":
					next = _add(actors, lanes, next, "v", from, 0, rng)
					_send(actors[next - 1], to)
					break
		if t % 400 == 50:
			next = _add(actors, lanes, next, "s", ["A1:4", "A2:4", "stairs"][rng.randi_range(0, 2)], 0, rng)
			var s: Dictionary = actors[next - 1]
			_send(s, "stairs" if s.at != "stairs" else ["A1:4", "A2:4"][rng.randi_range(0, 1)])
		if t % 900 == 100 and not lanes.has("PD") and P.book_error(lanes, _booked(actors), next, "PD", "WL", "c") == "":
			next = _add(actors, lanes, next, "c", "PD", 0, rng)
			_send(actors[next - 1], "WL")
		var ids := actors.keys()
		ids.sort()
		for id in ids:
			_step(actors, lanes, id, rng, out, used)
		out.most = maxi(out.most, _booked(actors).size())
		if t % 4 == 0:
			_look(actors, rects, t, out)
		if out.faults.size() > 5:
			break
	for b in inn + outer:
		if not used.has(b):
			out.idle_bays.append(b)
	return out


func _booked(actors: Dictionary) -> Dictionary:
	var out := {}
	for id in actors:
		if actors[id].goal != "" and actors[id].kind != "s":
			out[id] = [actors[id].goal, actors[id].at]
	return out


func _add(actors: Dictionary, lanes: Dictionary, id: int, kind: String, at: String, rest: int, rng: RandomNumberGenerator) -> int:
	actors[id] = {"kind": kind, "at": at, "nodes": [], "i": 0, "dist": 0, "len": 0, "speed": rng.randi_range(120, 180) if kind != "s" else 40, "goal": "", "want": "", "rest": rest, "wait": 0}
	if P.place(at).block != "":
		lanes[P.place(at).block] = id
	return id + 1


func _send(a: Dictionary, to: String) -> void:
	a.goal = to
	a.want = ""
	a.nodes = P.route(a.at, to, a.kind).nodes
	a.i = 0
	a.len = 0
	a.wait = 0


func _step(actors: Dictionary, lanes: Dictionary, id: int, rng: RandomNumberGenerator, out: Dictionary, used: Dictionary) -> void:
	var a: Dictionary = actors[id]
	if a.goal == "":                                # it stands at a place: loading, being served, on a lift
		a.rest -= 1
		if a.rest > 0 or (a.want != "" and a.rest % 10 != 0):   # asks again every half second
			return
		if a.want != "" and P.book_error(lanes, _booked(actors), id, a.at, a.want, a.kind) == "":
			_send(a, a.want)
		elif a.want == "" and a.kind == "a":
			a.want = "RW" if a.at == "AC" else "AC"
		elif a.want == "":
			if String(a.at).begins_with("SV"):
				a.want = "LT"
			elif String(a.at).contains(":in:") and rng.randi_range(0, 9) == 0:
				a.want = "LT"                        # its train was called off: out again
				out.back += 1
			else:                                    # into the car, up the lift, into the stacker
				P.leave(lanes, id)
				actors.erase(id)
		return
	if a.len == 0:
		if not P.take(lanes, id, a.nodes[a.i], a.nodes[a.i + 1]):
			a.wait += 1
			out.longest = maxi(out.longest, a.wait if a.i > 0 and a.kind != "s" else 0)
			return
		a.wait = 0
		a.dist = 0
		a.len = P.length(a.nodes[a.i], a.nodes[a.i + 1])
	a.dist += a.speed
	if a.dist < a.len:
		return
	a.i += 1
	a.len = 0
	a.at = a.nodes[a.i]
	P.arrive(lanes, id, a.at)
	if a.at != a.goal:
		return
	a.goal = ""
	used[a.at] = true
	out.done += 1 if a.kind == "v" else 0
	out.carts += 1 if a.kind == "a" else 0
	if a.kind == "s":
		out.squads += 1
		actors.erase(id)
	elif a.at == "LM":                               # handed over to the floor grid
		P.leave(lanes, id)
		actors.erase(id)
	else:
		a.rest = {"LT": 200, "RET": 60, "SV0": 240, "SV1": 240, "WL": 40}.get(a.at, rng.randi_range(60, 200))


## What a watcher on the floor would see wrong: somebody on a track, two in one place.
func _look(actors: Dictionary, rects: Array, t: int, out: Dictionary) -> void:
	var at := {}
	for id in actors:
		var a: Dictionary = actors[id]
		at[id] = P.pose(a.nodes[a.i], a.nodes[a.i + 1], a.dist).at if a.len > 0 else P.place(a.at).at
		if at[id][2] > FULL_DOWN:
			for r in rects:
				if _in(at[id], r, HALF if a.kind != "s" else 100):
					out.faults.append("tick %d: actor %d stands on a track at %s" % [t, id, at[id]])
	var ids := at.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var p: Array = at[ids[i]]
			var q: Array = at[ids[j]]
			var foot: int = int(actors[ids[i]].kind == "s") + int(actors[ids[j]].kind == "s")
			var gap: int = [920, 550, 0][foot]
			if absi(p[0] - q[0]) < gap and absi(p[1] - q[1]) < gap and absi(p[2] - q[2]) < 1150:
				if (p[0] - q[0]) * (p[0] - q[0]) + (p[1] - q[1]) * (p[1] - q[1]) < gap * gap:
					out.faults.append("tick %d: %d (%s to %s) and %d (%s to %s) in one place, %s and %s" % [t, ids[i], actors[ids[i]].at, actors[ids[i]].goal, ids[j], actors[ids[j]].at, actors[ids[j]].goal, p, q])
