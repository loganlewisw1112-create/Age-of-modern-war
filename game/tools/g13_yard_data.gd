extends SceneTree
## G13 slice 9 (job P1): writes content13/maglev/yard.json, the maglev yard as whole numbers (milli-tiles, 4 m = 1 tile = 1000).
##   godot --headless --path . -s tools/g13_yard_data.gd -- [--check]
## Sources, both approved by the owner: docs/g13/maglev/layout_v7.json (rooms, tracks, bays) and the floor's own drawing script
## tools/art/g13_floor_maglev.gd (the lines its vehicles, trays, cart and signals really use). Nothing here is measured by eye: a lane's line is
## read from the drawn way of a vehicle. x = f (along the tracks, east +), y = r (across, south +), z = height (the underpass is below 0).
## --check: writes nothing, exit code 1 when the file on disk differs.
const F = preload("res://tools/art/g13_floor_maglev.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const OUT := "res://content13/maglev/yard.json"

var blocks: Array = []        # [name, kind], in the order in which they are asked for
var nodes := {}
var edges := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var text := JSON.stringify(build(), " ", false) + "\n"
	if args.has("--check"):
		var same := FileAccess.get_file_as_string(OUT).replace("\r\n", "\n") == text
		print("YARD CHECK ", "same" if same else "DIFFERS")
		quit(0 if same else 1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("YARD written: %d nodes, %d ways, %d blocks, sha256 %s" % [nodes.size(), edges.size(), blocks.size(), text.sha256_text()])
	quit(0)


static func mt(metres: float) -> int:
	return roundi(metres * 250.0)


static func rect(q: Array) -> Array:   # [f0, f1, r0, r1] m -> [x0, y0, x1, y1]
	return [mt(q[0]), mt(q[2]), mt(q[1]), mt(q[3])]


static func around(f: float, r: float, df: float, dr: float) -> Array:
	return rect([f - df, f + df, r - dr, r + dr])


## r of a drawn way where it passes f (its first pass).
static func r_at(path: Dictionary, f: float) -> float:
	var pts: Array = path.p
	for i in range(1, pts.size()):
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i]
		if a.x != b.x and (f - a.x) * (f - b.x) <= 0.0:
			return lerpf(a.y, b.y, (f - a.x) / (b.x - a.x))
	push_error("the drawn way never passes f %s" % f)
	return 0.0


func block(names: Array, kind: String) -> void:
	for n in names:
		blocks.append([n, kind])


## `stop`: a place where a way starts or ends; nobody drives through it.
func node(id: String, f: float, r: float, z: float, blk: String, stop := false) -> void:
	nodes[id] = {"at": [mt(f), mt(r), mt(z)], "block": blk, "stop": stop}


## One way from a to b. `need`: blocks that must all be free before it starts (held until b is reached); `pts`: corners [f, r, z] between a and b;
## `who`: v vehicle, s people on foot, c munition cart, a airframe cart.
func way(a: String, b: String, need: Array, pts: Array = [], who := "vc") -> void:
	var mid: Array = []
	for p in pts:
		mid.append([mt(p[0]), mt(p[1]), mt(p[2] if p.size() > 2 else 0.0)])
	edges[a + ">" + b] = {"need": need, "pts": mid, "who": who}


func build() -> Dictionary:
	var lay: Dictionary = F.lay()
	var ways: Dictionary = F.paths()
	var low := -float(F.RAMP_D)
	# the lines of the lanes, read from the drawn ways
	var module_r := r_at(ways.stacker, 66.0)
	var isl_n := r_at(ways.lift_out, 120.0)
	var isl_s := r_at(ways.swap_in, 50.0)
	var bay_s := r_at(ways.swap_out, 70.0)
	var bay_n := float(F.CART_R)
	var road := {}
	for s in lay.strips:
		road[String(s.id)] = [float(s.r[0]), float(s.r[1])]
	var isl_e: float = float(road["island lane S"][0]) + float(road["island lane S"][1]) - isl_s   # the other half of the same lane
	var r_n := r_at(ways.stacker, 100.0)
	var r_i := r_at(ways.swap_in, 100.0)
	var r_s := r_at(ways.swap_out, 100.0)
	var tray_in: float = float(F.A2) - (ways.swap_in.p[-1] as Vector3).y       # how far a tray slides out of the car
	var tray_out: float = (ways.swap_out.p[0] as Vector3).y - float(F.A2)
	var gate := gate_f(ways.swap_in)
	var wr: Array = F.item("W ramp N")
	var er: Array = F.item("E ramp N")
	var wu: Array = F.item("W underpass")
	var eu: Array = F.item("E underpass")
	var fw: float = (wu[0] + wu[1]) * 0.5
	var fe: float = (eu[0] + eu[1]) * 0.5
	var tl: Array = F.item("terminal lift")
	var lift := Vector2((tl[0] + tl[1]) * 0.5, (tl[2] + tl[3]) * 0.5)
	var wait := 6.5                                    # a vehicle that waits on a ramp stands this far from its end
	var slope: float = float(F.RAMP_D) / (wr[1] - wr[0])

	# ---- blocks. Ramp, underpass, ramp: ascending along the way, so nobody waits for a lower one there
	block(["REN", "RES", "RWI"], "ramp")
	block(["UEN", "UES", "UEJ", "UWJ", "UWN", "UWS"], "underpass")
	block(["REI", "RWN", "RWS"], "ramp")
	block(["XN", "XM", "XS", "XW", "XE"], "crossover")
	block(["LM", "NM1", "NM2", "NM3", "NB1", "NB2", "NB3", "NE4", "NE3", "NE2", "NE1", "NW1", "NW2", "NW3", "SW1", "SW2", "SW3", "SE1", "SE2", "SE3", "SE4", "SB1", "SB2", "SB3"], "lane")
	block(["A1G", "A2G", "A2G5"], "gate")
	block(["LT", "SV0", "SV1", "ST", "RET", "WL", "PD"], "place")
	block(["XC"], "crossing")
	block(["AC", "TT", "RW"], "air")

	# ---- north side, one way round: west ramp up, bay lane west, main lift, module lane east, east ramp down
	node("LM", 22.4, 12.0, 0.0, "LM")                  # the main lift's landing, floor tile (5.6, 3.0): vehicles come from and go to the Floor11 grid here
	node("nm1", 36.0, module_r, 0.0, "NM1")
	node("nm2", (ways.stacker.p[0] as Vector3).x, module_r, 0.0, "NM2")
	node("nm3", 68.0, module_r, 0.0, "NM3")
	node("xn_e", 80.0, module_r, 0.0, "XN")
	node("xn_w", 80.0, r_n, 0.0, "XN")
	node("nb1", 66.5, bay_n, 0.0, "NB1")
	node("nb2", 51.5, bay_n, 0.0, "NB2")
	node("nb3", 36.0, bay_n, 0.0, "NB3")
	node("ren", er[1] - wait, r_n, low + wait * slope, "REN")
	node("rwn", wr[1] - wait, r_n, -wait * slope, "RWN")
	way("LM", "nm1", ["NM1"], [[24.0, module_r]])
	way("nm1", "nm2", ["NM2"])
	way("nm2", "nm3", ["NM3"])
	way("nm3", "xn_e", ["XN"])
	way("xn_e", "ren", ["REN"], [[85.5, r_n], [er[0], r_n]])
	way("rwn", "xn_w", ["XN"], [[wr[1], r_n]])
	way("xn_w", "nb1", ["NB1"], [[80.0, bay_n]])
	way("nb1", "nb2", ["NB2"])
	way("nb2", "nb3", ["NB3"])
	way("nb3", "LM", ["LM"], [[24.0, bay_n]])
	node("ST", (ways.stacker.p[0] as Vector3).x, (ways.stacker.p[0] as Vector3).y, 0.0, "ST", true)      # out of the vehicle stacker
	way("ST", "nm2", ["NM2"])
	node("PD", 73.0, -5.0, 0.0, "PD", true)                                                              # pallet door
	way("PD", "xn_e", ["NM3", "XN"], [[73.0, module_r]], "c")
	node("WL", 24.0, -5.0, 0.0, "WL", true)                                                              # weapons lift room
	way("LM", "WL", ["WL"], [[24.0, 9.0]], "c")
	way("WL", "nm1", ["LM", "NM1"], [[24.0, module_r]], "c")

	# ---- underpasses
	node("uen", fe, 34.0, low, "UEN")
	node("ues", fe, 79.0, low, "UES")
	node("uej", fe, r_i, low, "UEJ")
	node("rei", er[0] + wait, r_i, -wait * slope, "REI")
	way("ren", "uen", ["UEN"], [[er[1], r_n, low], [fe, r_n, low]])
	way("uen", "uej", ["UEJ"])
	way("ues", "uej", ["UEJ"])
	way("uej", "rei", ["REI"], [[er[1], r_i, low]])
	node("rwi", wr[0] + wait, r_i, low + wait * slope, "RWI")
	node("uwj", fw, r_i, low, "UWJ")
	node("uwn", fw, 34.0, low, "UWN")
	node("uws", fw, 79.0, low, "UWS")
	node("rws", wr[1] - wait, r_s, -wait * slope, "RWS")
	way("rwi", "uwj", ["UWJ"], [[wr[0], r_i, low]])
	way("uwj", "uwn", ["UWN"])
	way("uwj", "uws", ["UWS"])
	way("uwn", "rwn", ["RWN"], [[fw, r_n, low], [wr[0], r_n, low]])
	way("uws", "rws", ["RWS"], [[fw, r_s, low], [wr[0], r_s, low]])
	var rl: Array = F.item("stacker returns lift")
	node("RET", (rl[0] + rl[1]) * 0.5, (rl[2] + rl[3]) * 0.5, low, "RET", true)                          # back into the stacker, by the spur 6.5 m down
	way("uwn", "RET", ["RET"], [[fw, (rl[2] + rl[3]) * 0.5, low]])

	# ---- the island: lane N goes west; lane S goes west beside the west bays and east beside the east bays
	node("xm_n", 80.0, isl_n, 0.0, "XM")
	node("xm_c", 80.0, r_i, 0.0, "XM")
	node("xm_s", 81.0, isl_s, 0.0, "XM")
	node("xm_e", 80.0, isl_e, 0.0, "XM")
	var ne := [96.0, 116.0, 137.0, 158.0]
	for i in 4:
		node("ne%d" % (i + 1), ne[i], isl_n, 0.0, "NE%d" % (i + 1))
		node("se%d" % (i + 1), ne[i], isl_e, 0.0, "SE%d" % (i + 1))
	var nw := [65.0, 47.0, 29.0]
	for i in 3:
		node("nw%d" % (i + 1), nw[i], isl_n, 0.0, "NW%d" % (i + 1))
		node("sw%d" % (i + 1), nw[i], isl_s, 0.0, "SW%d" % (i + 1))
	for i in [3, 2, 1]:
		way("ne%d" % (i + 1), "ne%d" % i, ["NE%d" % i])
		way("se%d" % i, "se%d" % (i + 1), ["SE%d" % (i + 1)])
	for i in [1, 2]:
		way("nw%d" % i, "nw%d" % (i + 1), ["NW%d" % (i + 1)])
		way("sw%d" % i, "sw%d" % (i + 1), ["SW%d" % (i + 1)])
	way("ne1", "xm_n", ["XM"])
	way("ne1", "xm_c", ["XM"], [[88.0, isl_n]])
	way("ne1", "xm_s", ["XM"], [[88.0, isl_n], [81.0, r_i]])
	way("ne1", "xm_e", ["XM"], [[88.0, isl_n], [80.0, r_i]])
	for q in ["xm_n", "xm_c", "xm_s"]:
		way("rei", q, ["XM"], [[er[0], r_i]])
	way("rei", "xm_e", ["XM"], [[er[0], r_i], [80.0, r_i]])
	way("xm_n", "nw1", ["NW1"])
	way("xm_c", "rwi", ["RWI"], [[wr[1], r_i]])
	way("xm_s", "sw1", ["SW1"])
	way("xm_e", "se1", ["SE1"])
	node("xe", ne[2], r_i, 0.0, "XE")
	way("se3", "xe", ["XE"])
	way("xe", "ne3", ["NE3"])
	node("LT", lift.x, lift.y, 0.0, "LT", true)                                                          # terminal lift
	way("se4", "LT", ["LT"], [[tl[0] - 2.0, isl_e]])
	way("LT", "ne4", ["NE4"], [[tl[0] - 2.0, isl_n]])
	node("SV0", 147.8, r_i, 0.0, "SV0", true)                                                            # service point: lift bay, charge and inspection bay
	node("SV1", 159.6, r_i, 0.0, "SV1", true)
	way("se3", "SV0", ["SE4", "SV0"], [[147.8, isl_e]], "v")
	way("SV0", "ne3", ["NE4", "NE3"], [[147.8, isl_n]], "v")
	way("se4", "SV1", ["SV1"], [[159.6, isl_e]], "v")
	way("SV1", "ne4", ["NE4"], [[159.6, isl_n]], "v")

	# ---- south side
	node("sb1", 42.15, bay_s, 0.0, "SB1")
	node("sb2", 62.0, bay_s, 0.0, "SB2")
	node("sb3", 92.0, bay_s, 0.0, "SB3")
	node("xs_w", 80.0, bay_s, 0.0, "XS")
	node("xs_e", 80.0, 93.0, 0.0, "XS")
	node("xs_u", 80.0, r_s, 0.0, "XS")
	node("res", er[1] - wait, r_s, low + wait * slope, "RES")
	way("sb1", "sb2", ["SB2"])
	way("sb2", "xs_w", ["XS"])
	way("sb3", "xs_e", ["XS"], [[82.0, bay_s]])
	way("rws", "xs_u", ["XS"], [[wr[1], r_s]])
	way("xs_w", "res", ["RES"], [[82.0, bay_s], [85.5, r_s], [er[0], r_s]])
	way("xs_e", "res", ["RES"], [[84.0, r_s], [er[0], r_s]])
	way("xs_u", "res", ["RES"], [[er[0], r_s]])
	way("res", "ues", ["UES"], [[er[1], r_s, low], [fe, r_s, low]])

	# ---- the vehicle bays: two trays a side. In from the island, out to the bay lane, as the drawn swap does it
	var trays := {}
	for q in [["A1", 0], ["A1", 1], ["A2", 0], ["A2", 1], ["A2", 5]]:
		var c: float = (float(lay.bays.f[q[1]][0]) + float(lay.bays.f[q[1]][1])) * 0.5
		for k in 2:
			for side in ["in", "out"]:
				var inner: bool = side == "in"
				var south: float = (1.0 if inner else -1.0) * (1.0 if q[0] == "A1" else -1.0)
				var id := "%s:%d:%s:%d" % [q[0], q[1], side, k]
				node(id, c + float(G.TRAY_F[k]), float(F.A1 if q[0] == "A1" else F.A2) + south * (tray_in if inner else tray_out), 0.0, id, true)
				trays[id] = Vector2(c + float(G.TRAY_F[k]), float(F.A1 if q[0] == "A1" else F.A2) + south * (tray_in if inner else tray_out))
	block(trays.keys(), "tray")
	for t in ["A1", "A2"]:
		var tr: float = trays[t + ":0:in:0"].y
		var lane: float = isl_n if t == "A1" else isl_s
		var row := [t + ":0:in:0", t + ":0:in:1", t + ":1:in:0", t + ":1:in:1"]   # one behind the other from the gate: the far ones fill first
		for i in 4:
			var pass_by: Array = [t + "G"] + row.slice(0, i + 1)
			way("nw3" if t == "A1" else "sw3", row[i], pass_by, [[gate, lane], [gate, tr]], "v")
			# back out again (its train was called off): everything up to the mid crossover in one go, against the lane's way
			var back: Array = [t + "G"] + row.slice(0, i) + (["NW3", "XW"] if t == "A1" else []) + ["SW3", "SW2", "SW1", "XM"]
			way(row[i], "xm_e", back, [[gate, tr], [gate, lane], [fw, 51.25], [fw, isl_e]] if t == "A1" else [[gate, tr], [gate, isl_e]], "v")
	var g5 := 123.5
	way("se2", "A2:5:in:1", ["A2G5", "A2:5:in:1"], [[g5, isl_e], [g5, trays["A2:5:in:1"].y]], "v")
	way("se2", "A2:5:in:0", ["A2G5", "A2:5:in:1", "A2:5:in:0"], [[g5, isl_e], [g5, trays["A2:5:in:1"].y]], "v")
	way("A2:5:in:1", "xe", ["A2G5", "SE2", "SE3", "XE"], [[g5, trays["A2:5:in:1"].y], [g5, isl_e], [ne[2], isl_e]], "v")
	way("A2:5:in:0", "xe", ["A2:5:in:1", "A2G5", "SE2", "SE3", "XE"], [[g5, trays["A2:5:in:1"].y], [g5, isl_e], [ne[2], isl_e]], "v")
	way("A1:0:out:0", "LM", ["LM"], [[18.0, bay_n], [24.0, bay_n]], "v")
	way("A1:0:out:1", "LM", ["LM"], [[24.0, bay_n]], "v")
	way("A1:1:out:0", "LM", ["NB3", "LM"], [[28.0, bay_n], [24.0, bay_n]], "v")
	way("A1:1:out:1", "nb3", ["A1:1:out:0", "NB3"], [], "v")
	way("A2:0:out:0", "sb1", ["A2:0:out:1", "SB1"], out_line(trays["A2:0:out:0"], 1.0, bay_s), "v")
	way("A2:0:out:1", "sb1", ["A2:1:out:0", "SB1"], out_line(trays["A2:0:out:1"], 1.0, bay_s).slice(0, 1), "v")
	way("A2:1:out:0", "sb2", ["A2:1:out:1", "SB2"], out_line(trays["A2:1:out:0"], 1.0, bay_s), "v")
	way("A2:1:out:1", "sb2", ["SB2"], [[52.0, bay_s]], "v")   # turns out at once: the supply dock starts at f 48.9
	way("A2:5:out:0", "sb3", ["SB3"], out_line(trays["A2:5:out:0"], -1.0, bay_s).slice(0, 1), "v")
	way("A2:5:out:1", "sb3", ["A2:5:out:0", "SB3"], out_line(trays["A2:5:out:1"], -1.0, bay_s), "v")

	# ---- the airframe cart: crane, gated crossing, turntable, re-wing bay
	node("AC", F.C5, bay_n, 0.0, "AC", true)
	node("TT", F.TTC.x, F.TTC.y, 0.0, "TT")
	node("RW", F.TTC.x, F.TTC.y - 23.0, 0.0, "RW", true)
	way("AC", "TT", ["XC", "TT"], [[F.TTC.x, bay_n]], "a")
	way("TT", "RW", ["RW"], [], "a")
	way("RW", "TT", ["TT"], [], "a")
	way("TT", "AC", ["XC", "AC"], [[F.TTC.x, bay_n]], "a")

	# ---- people on foot. Their walks hold any number; only where a lane is crossed do they take its blocks
	var walk_n := 43.1
	var walk_s := 71.2
	var door: float = (float(lay.bays.f[4][0]) + float(lay.bays.f[4][1])) * 0.5
	node("A1:4", door, walk_n, 0.0, "", true)
	node("A2:4", door, walk_s, 0.0, "", true)
	node("walk_n", 26.0, walk_n, 0.0, "")
	node("walk_s", 26.0, walk_s, 0.0, "")
	node("stairs", 13.0, walk_n, 0.0, "", true)
	for q in [["A1:4", "walk_n", []], ["A2:4", "walk_s", []], ["walk_n", "stairs", ["A1G"]], ["walk_s", "walk_n", ["XW", "NW3", "SW3"]]]:
		way(q[0], q[1], q[2], [], "s")
		way(q[1], q[0], q[2], [], "s")
	return pack(lay, tray_in, tray_out)


## f of the drawn gate: where the swap's way in leaves the island lane and crosses the walk to the tray zone.
static func gate_f(path: Dictionary) -> float:
	var f := 1e9
	for p: Vector3 in path.p:
		f = minf(f, p.x)
	return f


## The drawn way off an outer tray: 5 m straight on, then 12 m slanting onto the bay lane.
static func out_line(tray: Vector2, dir: float, lane: float) -> Array:
	return [[tray.x + 5.0 * dir, tray.y], [tray.x + 17.0 * dir, lane]]


func pack(lay: Dictionary, tray_in: float, tray_out: float) -> Dictionary:
	var out := {"_about": "Written by tools/g13_yard_data.gd from docs/g13/maglev/layout_v7.json and tools/art/g13_floor_maglev.gd: change those, not this file. Milli-tiles (4 m = 1000), x = f, y = r.",
		"ver": 1, "source_sha256": FileAccess.get_file_as_string(F.LAYOUT).replace("\r\n", "\n").sha256_text(),
		"size": [mt(lay.floor.f[1]), mt(lay.floor.r[1])], "heavy_y1": mt(lay.floor.with_heavy_r[1]), "pitch": mt(lay.car_pitch), "head_x": mt(F.HEAD), "tray_slide": [mt(tray_in), mt(tray_out)]}
	var tracks := {}
	var half: float = float(lay.trough_w) * 0.5
	for t in ["A1", "A2", "BY"]:
		tracks[t] = rect([0.0, float(lay.floor.f[1]), float(lay.tracks_r[t]) - half, float(lay.tracks_r[t]) + half])
	for t in ["H1", "H2"]:
		tracks[t] = rect(F.item(t + " holding siding"))
	out["tracks"] = tracks
	var bays := {}
	for t in ["A1", "A2"]:
		for i in 6:
			bays["%s:%d" % [t, i]] = {"x": [mt(lay.bays.f[i][0]), mt(lay.bays.f[i][1])], "use": ["vehicle", "vehicle", "supply", "bulk", "troop", "air" if t == "A1" else "vehicle"][i]}
	out["bays"] = bays
	out["tables"] = {"T1": {"rect": rect(F.item("T1 transfer table")), "track": "A1", "siding": "H1"}, "T2": {"rect": rect(F.item("T2 transfer table")), "track": "A2", "siding": "H2"}}
	var under := {}
	for n in ["W underpass", "E underpass", "stacker returns spur"]:
		under[n] = rect(F.item(n))
	out["under"] = under
	var ramps := {}
	for q in [["REN", "E ramp N"], ["REI", "E ramp island"], ["RES", "E ramp S"], ["RWN", "W ramp N"], ["RWI", "W ramp island"], ["RWS", "W ramp S"]]:
		ramps[q[0]] = rect(F.item(q[1]))
	out["ramps"] = ramps
	out["lifts"] = {"main": rect(F.item("main lift")), "terminal": rect(F.item("terminal lift"))}
	out["crossing"] = rect(F.item("aircraft crossing"))
	out["heavy"] = {}
	for n in ["heavy troughs", "heavy gantry", "SPMT lane", "heavy lift", "big launch tube"]:
		out.heavy[n] = rect(F.item(n))
	out["fixed"] = fixed(lay)
	var bl := {}
	for i in blocks.size():
		bl[blocks[i][0]] = {"n": i, "kind": blocks[i][1]}
	out["blocks"] = bl
	out["nodes"] = nodes
	out["ways"] = edges
	return out


## Everything a vehicle on the floor could drive into, as the owner's floor audit lists it (tools/art/g13_maglev_audit.gd).
func fixed(lay: Dictionary) -> Dictionary:
	var out := {}
	for n in ["main stairs", "main lift", "station control booth", "bridge support N", "bridge support island N", "bridge support island S", "bridge support S", "power substation"]:
		out[n] = rect(F.item(n))
	for f in [F.B0 - G.PITCH - 3.0, 126.0]:
		for t in ["A1", "A2", "BY"]:
			out["signal %s %d" % [t, int(f)]] = around(f, float(lay.tracks_r[t]) - G.TW - 1.3, 0.3, 0.25)
	for q in [[124.6, 4.9], [147.4, 4.9], [124.6, 25.6], [147.4, 25.6]]:
		out["gate post %d %d" % [int(q[0]), int(q[1])]] = around(q[0], q[1], 0.25, 0.25)
	for e in [-4.5, 4.5]:
		for r in [2.5, 37.5]:
			out["crane leg %d %d" % [int(F.C5 + e), int(r)]] = around(F.C5 + e, r, 1.4, 0.45)
	for n in ["inspection arch module lane", "inspection arch S bay lane"]:
		var a: Array = F.item(n)
		out[n + " N"] = rect([a[0], a[1], a[2], a[2] + 0.5])
		out[n + " S"] = rect([a[0], a[1], a[3] - 0.5, a[3]])
	var b2 := F.bay(1)
	var b4 := F.bay(3)
	for q in [["A1", F.A1], ["A2", F.A2]]:
		out["dock %s N" % q[0]] = rect([b2.x + 0.3, b2.y - 0.3, q[1] - G.TW - 2.4, q[1] - G.TW])
		out["dock %s S" % q[0]] = rect([b2.x + 0.3, b2.y - 0.3, q[1] + G.TW, q[1] + G.TW + 2.4])
	out["platform A1"] = rect([b4.x + 0.3, b4.y - 0.3, F.A1 + G.TW, F.A1 + G.TW + 4.0])
	out["platform A2"] = rect([b4.x + 0.3, b4.y - 0.3, F.A2 - G.TW - 4.0, F.A2 - G.TW])
	var c3: float = F.bay(2).x + G.PITCH * 0.5
	out["fuel rack A1"] = rect([c3 - 3.0, c3 + 3.0, F.A1 + G.TW + 0.5, F.A1 + G.TW + 4.5])
	out["fuel rack A2"] = rect([c3 - 3.0, c3 + 3.0, F.A2 - G.TW - 4.5, F.A2 - G.TW - 0.5])
	return out
