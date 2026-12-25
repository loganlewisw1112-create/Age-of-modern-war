extends "res://tools/art/g13_floor_workshop_rooms.gd"
## G13 FLR-02-R: VEHICLE WORKSHOP, the DIG and FIT-OUT stages (hall and back rooms), generated from the approved workshop
## generators so walls, gates, rooms and equipment spots are the finished floor's. Finished equipment is drawn by the approved
## functions (STATE "shutdown"); a stage only adds what is not finished and leaves out what is not built yet.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop_stage --stage=dig|fit --view=hall|rooms --frames=0-127 --out=<abs dir>
## The mucking chain (loader, skip, skip handler, lift hopper) and the walkers, towers and forklifts are the Storage stage's
## (tools/art/g13_floor_storage_stage.gd, accepted 2026-12-18), called with its stage set to the matching timeline: the
## workshop's POL store gate (10-11) is where the Storage dust-room gate is, so the whole hall chain runs on the same, checked
## route. DIG: wash plant and compressor room lined, POL store dug and mucked out, weld shop face drilled, booth sprayed,
## electronics heading half driven, battery shop not started. FIT: hall offline, crane runway up and bridge A on its proof-load
## test, bridge B's girder on dunnage, bay pit, wash bay and shops part-installed; booth panels going up in the rooms.
const SS = preload("res://tools/art/g13_floor_storage_stage.gd")
const ST = preload("res://tools/art/g13_stage_storage.gd")
const SW = preload("res://tools/art/g13_stage_workshop.gd")
const HEADS := {
	"wash": {"ax": "n", "g": [7.0, 8.0], "v": [6.0, 8.5], "u1": 6.0},
	"pol": {"ax": "n", "g": [10.0, 11.0], "v": [9.0, 11.5], "u1": 7.0},
	"weld": {"ax": "n", "g": [13.0, 14.0], "v": [12.0, 15.5], "u1": 7.0},
	"battery": {"ax": "n", "g": [17.0, 18.0], "v": [16.0, 19.0], "u1": 6.0},
	"comp": {"ax": "w", "g": [1.0, 3.0], "v": [0.5, 3.5], "u1": 7.0},
	"booth": {"ax": "w", "g": [6.0, 8.0], "v": [4.5, 8.5], "u1": 8.5},
	"elec": {"ax": "w", "g": [10.0, 12.0], "v": [9.5, 12.5], "u1": 7.0}}
const PROG := {   # driven fraction, sprayed fraction of the driven length
	"wash": [1.0, 1.0], "pol": [1.0, 0.5], "weld": [0.9, 0.1], "battery": [0.0, 0.0],
	"comp": [1.0, 1.0], "booth": [1.0, 0.45], "elec": [0.5, 0.0]}
const GATES_N := [[7, 8], [10, 11], [13, 14], [17, 18]]
const GATES_W := [[1, 3], [6, 8], [10, 12]]
const ROOM_KEYS := ["wash", "pol", "weld", "battery", "comp", "booth", "elec"]
static var STG := "dig"
static var VIEW := "hall"


static func _args() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--stage="):
			STG = s.substr(8)
		elif s.begins_with("--view="):
			VIEW = s.substr(7)
	_sync()


## The Storage stage helpers run on their own stage clock: "dig2" (128 frames, the north-gate chain) or "fit1" (64 frames).
static func _sync() -> void:
	SS.STG = "dig2" if is_dig() else "fit1"
	SS.VIEW = VIEW


static func is_dig() -> bool:
	return STG == "dig"


static func nf() -> int:
	return 128 if is_dig() else 64


static func spec() -> Dictionary:
	_args()
	var s: Dictionary = (W0 if VIEW == "hall" else load("res://tools/art/g13_floor_workshop_rooms.gd")).spec()
	STATE = "shutdown"
	s.file = "floor_workshop_%s_%s" % [STG, VIEW]
	s.name = "VEHICLE WORKSHOP - %s - %s" % [("DIG" if is_dig() else "FIT-OUT"), ("HALL" if VIEW == "hall" else "BACK ROOMS")]
	s.frames = nf()
	s.key = 64 if is_dig() else 32
	if is_dig():
		s.paint = []
	s.hall = _stage_hall
	s.tubes = _tubes()
	s.sub = _sub()
	s.closeups = []
	s.strip = []
	return s


static func _sub() -> String:
	var a := "FIXED 20 X 14 HALL - 4 M TILE - SOLDIER 18 PX - SAME WALLS, GATES AND ROOMS AS THE FINISHED FLOOR - "
	if is_dig():
		return a + "DIG: THE SMALL WORKSHOP WORKS WHILE CREWS DRIVE THE SEVEN BACK SHOPS THROUGH THEIR GATES"
	return a + "FIT-OUT: HALL OFFLINE - CRANE RUNWAY UP, BRIDGE A ON ITS LOAD TEST, BAYS AND SHOPS PART-INSTALLED"


static func _vlog(n: String, x: float, y: float, yaw: float, extra := {}) -> void:
	SS._vlog(n, x, y, yaw, extra)


# ================================================================== tubes
static func _tubes() -> Array:
	var t: Array = []
	if VIEW == "hall":
		for key in ROOM_KEYS:
			var h: Dictionary = HEADS[key]
			var g: Array = h.g
			var rect: Array = [g[0], g[1], -3.0, -1.0] if h.ax == "n" else [-3.0, -1.0, g[0], g[1]]
			var d := {"kind": "room", "axis": h.ax, "rect": rect, "gate": [int(g[0]), int(g[1])], "hd": 4.0,
				"wall": ST.ROCKS[0] if is_dig() else Color8(70, 74, 72)}
			d["build"] = (_peek if is_dig() else _peek_fit).bind(key)
			if is_dig() and key == "pol":
				d["cross"] = _cross
			t.append(d)
		return t
	# rooms view: the approved structure (door peeks, then the two cuts)
	var dig := is_dig()
	t = [
		{"kind": "room", "axis": "n", "rect": [7.0, 8.0, -3.0, -1.0], "gate": [7, 8], "hd": 4.0, "build": _noop if dig else _cor_n},
		{"kind": "room", "axis": "n", "rect": [10.0, 11.0, -3.0, -1.0], "gate": [10, 11], "hd": 4.0, "build": _noop if dig else _cor_n},
		{"kind": "room", "axis": "n", "rect": [17.0, 18.0, -3.0, -1.0], "gate": [17, 18], "hd": 4.0, "build": _noop if dig else _cor_n},
		{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 1.0, 3.0], "gate": [1, 3], "hd": 4.0, "build": _noop if dig else _cor_w},
		{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 10.0, 12.0], "gate": [10, 12], "hd": 4.0, "build": _noop if dig else _cor_w},
		{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [13, 14], "deep": false, "build": _north_stage},
		{"kind": "shaft", "axis": "w", "rect": WCUT, "gate": [6, 8], "deep": false, "build": _west_stage}]
	if dig:   # the loader straddles the wall plane: whole in the north cut, clipped at the wall in the hall (Storage finding 1)
		t[5]["cross"] = _cross
	return t


static func _noop(_S: Array, _t: Dictionary) -> void:
	pass


static func _cross(S: Array) -> void:
	SS._lhd_cycle(S)


# ================================================================== headings (u runs out from the hall wall)
## One drive (corridor then room) at progress q, as the Storage heading, but the near-side berm of a room stands half way
## into the rock between it and the next room (the workshop's rooms are 0.5 tile apart, Storage's 1.5).
static func _heading(pt: Dictionary, key: String, q: float, lined: float, seed: int) -> void:
	var h: Dictionary = HEADS[key]
	var ax: String = h.ax
	var u1: float = h.u1
	var g: Array = h.g
	var v: Array = h.v
	var bo := _berm(key)
	var uf := 1.0 + q * (u1 - 1.0)
	var ul := 1.0 + lined * (uf - 1.0)
	SS._ub(pt, ax, 1.0, minf(uf, 3.0), g[0], g[1], -0.03, 0.03, SS.MUCKF)
	if uf > 3.0:
		SS._ub(pt, ax, 3.0, uf, v[0], v[1], -0.03, 0.03, SS.MUCKF)
	for sec in [[maxf(uf, 1.0), minf(3.0, u1), g], [maxf(uf, 3.0), u1, v]]:
		if sec[1] > sec[0] + 0.01:
			SS._ub(pt, ax, sec[0], sec[1], sec[2][0], sec[2][1], 0.0, 2.6, ST.ROCKS[2])
			SS._mass(pt, ax, sec[0], sec[1], sec[2][0], sec[2][1], seed)
			SS._side(pt, ax, sec[2][1], sec[0], sec[1], 0.0, 3.3, seed + 3, ST.ROCKS, 0.14)
	if q <= 0.0:
		return
	var ue := minf(uf, 3.0)
	SS._wall(pt, ax, g[0], 1.0, ue, ul, seed)
	SS._side(pt, ax, g[1] + 0.62, 1.0, ue, 0.0, 0.6, seed + 9, ST.ROCKS, 0.1)
	if uf > 3.0:
		SS._wall(pt, ax, v[0], 3.0, uf, ul, seed + 1)
		SS._side(pt, ax, v[1] + bo, 3.0, uf, 0.0, 0.6, seed + 11, ST.ROCKS, 0.1)
		for st in [[v[0], g[0]], [g[1], v[1]]]:
			if absf(float(st[1]) - float(st[0])) > 0.01:
				if ul >= 3.0:   # the sprayed shoulder: a lumpy skin over the rock, darker patches (Storage s2-art3l)
					SS._shot_end(pt, ax, 3.0, minf(st[0], st[1]), maxf(st[0], st[1]), 0.0, 3.8, seed + 2)
				else:
					SS._end(pt, ax, 3.0, minf(st[0], st[1]), maxf(st[0], st[1]), 0.0, 3.8, seed + 2, ST.FRESH, 0.05)
	var f0: float = (g[0] if uf <= 3.0 else v[0])
	var f1: float = (g[1] if uf <= 3.0 else v[1])
	if q < 1.0:
		SS._end(pt, ax, uf, f0, f1, 0.0, 3.6, seed + 4, ST.FRESH, 0.2)
		SS._face_detail(pt, ax, uf, f0, f1, q, seed)


## Half the rock between this room and the next one along its wall (at most the Storage 0.62).
static func _berm(key: String) -> float:
	var h: Dictionary = HEADS[key]
	var best := 0.62
	for k2 in ROOM_KEYS:
		var o: Dictionary = HEADS[k2]
		if k2 != key and o.ax == h.ax and float(o.v[0]) >= float(h.v[1]):
			best = minf(best, (float(o.v[0]) - float(h.v[1])) * 0.5)
	return best


static func _sets(pt: Dictionary, key: String) -> void:
	var h: Dictionary = HEADS[key]
	var p: Array = PROG[key]
	var uf := 1.0 + float(p[0]) * (float(h.u1) - 1.0)
	var um := 1.0 + float(p[1]) * (uf - 1.0) + 1.0
	for u in [1.4, 1.9, 2.4, 2.9]:
		if u < minf(uf, um):
			SS._sset(pt, h.ax, u, h.g[0], h.g[1])


## What the hall sees through a gate during the dig: the heading's mouth, or the closed face with drill marks.
static func _peek(S: Array, _t: Dictionary, key: String) -> void:
	var pt := M.part(S, 1)
	var p: Array = PROG[key]
	var h: Dictionary = HEADS[key]
	if float(p[0]) <= 0.0:
		SS._end(pt, h.ax, 1.0, h.g[0], h.g[1], 0.0, 3.6, 21, ST.FRESH, 0.05)
		ST.drill_marks(pt, "x" if h.ax == "w" else "y", -1.0, h.g[0], h.g[1], 0.0, 3.4)
	else:
		_heading(pt, key, float(p[0]), float(p[1]), 80)
		_sets(pt, key)


## Fit-out: the finished shops show their approved peek; the others a corridor floor with crates waiting.
static func _peek_fit(S: Array, t: Dictionary, key: String) -> void:
	match key:
		"wash": _peek_wash(S, t)
		"pol": _peek_pol(S, t)
		"comp": _peek_comp(S, t)
		_:
			var pt := M.part(S, 0)
			var h: Dictionary = HEADS[key]
			var c := (float(h.g[0]) + float(h.g[1])) * 0.5
			if h.ax == "n":
				bx(pt, h.g[0], h.g[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
				ST.crate_b(pt, c - 0.3, -2.6, 0.5, 0.5, 0.6, 1)
			else:
				bx(pt, -3.0, -1.0, h.g[0], h.g[1], -0.02, 0.0, Color8(150, 156, 160))
				ST.crate_b(pt, -2.6, c - 0.3, 0.5, 0.5, 0.6, 2)


# ================================================================== the cuts (rooms view)
static func _north_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, NCUT[0], NCUT[1], NCUT[2], NCUT[3], -0.03, -0.01, ROCKF)
	if not is_dig():
		_north_fit(S, pt)
		return
	ST.rock_wall(pt, "y", NCUT[2] + 0.45, NCUT[0], NCUT[1], 0.0, WHM, 31, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "x", NCUT[0] + 0.45, NCUT[2], NCUT[3], 0.0, WHM, 32, ST.ROCKS, 0.1)
	var sd := 40
	for key in ["wash", "pol", "weld", "battery"]:
		_heading(pt, key, float(PROG[key][0]), float(PROG[key][1]), sd)
		_sets(pt, key)
		sd += 10
	_north_work(S)


static func _west_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, WCUT[0], WCUT[1], WCUT[2], WCUT[3], -0.03, -0.01, ROCKF)
	if not is_dig():
		_west_fit(S, pt)
		return
	ST.rock_wall(pt, "x", WCUT[0] + 0.45, WCUT[2], WCUT[3], 0.0, WHM, 33, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "y", WCUT[2] + 0.45, WCUT[0], WCUT[1], 0.0, WHM, 34, ST.ROCKS, 0.1)
	var sd := 80
	for key in ["comp", "booth", "elec"]:
		_heading(pt, key, float(PROG[key][0]), float(PROG[key][1]), sd)
		_sets(pt, key)
		sd += 10
	_west_work(S)


## North crews: the POL store dug out, its last heap loaded by the loader (the cross part), the weld shop face drilled.
static func _north_work(S: Array) -> void:
	var pt := M.part(S, 1)
	var uw := 1.0 + float(PROG["weld"][0]) * 6.0
	ST.drill_marks(pt, "y", -uw, 12.0, 15.5, 0.0, 3.6)
	ST.jumbo(S, 14.4, -uw + 1.65, -PI / 2.0, 0.15, fposmod(PH * 2.0, 1.0), 0.0)
	_vlog("jumbo", 14.4, -uw + 1.65, -PI / 2.0, {"type": "jumbo"})
	ST.crew(S, ST.HIVIS, 12.55, -4.6, 6, fposmod(PH * 2.0, 1.0) < 0.5)
	# POL: the heap on the loader's lane (x 10.5), its toe that the bucket takes and the scaler bars down again
	ST.muck_pile(pt, 10.6, -5.55, 0.85, 0.7, 1.3, 8, 18)
	SS._toe_rocks(pt, Vector2(10.5, -5.5), Vector2(0.0, 1.0))
	fig(S, ST.HAT, 9.5, -5.35, 2, "act_0")
	fig(S, ST.FITTER, 11.2, -3.55, 4, "idle")


## West crews: the booth (the vehicle tunnel) being sprayed by the manipulator and a hand lance, the electronics heading
## at half its length with its muck and a scaler at the face.
static func _west_work(S: Array) -> void:
	var pt := M.part(S, 1)
	# the manipulator's boom stands on a turret on the carrier; it sprays the booth face 8.3 m ahead (art director finding 2)
	var hit := SW.manipulator(S, -6.4, 6.9, PI, sin(TAU * PH * 2.0), true, 8.3, int(PH * 128.0))
	_spray(pt, hit)
	ST.sprayer(S, -4.2, 6.0, -4.2, 4.95, 1.9, Vector2(-4.6, 7.6), true)
	var ue := 1.0 + float(PROG["elec"][0]) * 6.0
	fig(S, ST.HAT, -ue + 0.75, 11.45, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")   # the scaler bars loose rock off the face
	fig(S, ST.HIVIS, -3.3, 12.05, 4, "idle")
	ST.cone_b(pt, -1.6, 10.4)


## Rebound under the plume's hit point: grains drop off the face to the floor (one fall every 8 frames, staggered).
static func _spray(pt: Dictionary, hit: Vector3) -> void:
	for k in 5:
		var q := ST.hs(int(PH * 24.0), k, 5)
		var f := fposmod(PH * 16.0 + 0.2 * float(k), 1.0)
		var z := hit.z * (1.0 - f * f)
		var gx := hit.x + 0.03 + 0.05 * float(q % 3)
		var gy := hit.y - 0.12 + 0.06 * float(k)
		bx(pt, gx, gx + 0.03, gy, gy + 0.03, z, z + 0.08, ST.SHOT[0], Vector3.ZERO, {"edge": false})
	glow(pt, hit, 2.0, Color(0.7, 0.7, 0.68, 0.22))


# ================================================================== the hall
static func _stage_hall(S: Array) -> void:
	_sync()
	if is_dig():
		_hall_dig(S)
	else:
		_hall_fit(S)
	wall_services(S, GATES_N, GATES_W, false)


static func _hall_dig(S: Array) -> void:
	var pt := M.part(S, 1)
	# survey: the finished bays sprayed on the slab, stakes at two corners (none in a lane)
	for r in [WB, BAY1, BAY2, BAY34]:
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[0], r[3], r[1], r[3]], [r[0], r[2], r[0], r[3]]]:
			ln(pt, Vector3(e[0], e[1], 0.015), Vector3(e[2], e[3], 0.015), Color8(232, 110, 40), Vector3(0, 0, 1))
		for c in [[r[0] + 0.1, r[2] + 0.1], [r[1] - 0.1, r[3] - 0.1]]:
			if SS._in_lane(Vector2(c[0], c[1])):
				continue
			bx(pt, c[0] - 0.012, c[0] + 0.012, c[1] - 0.012, c[1] + 0.012, 0.0, 0.5, Color8(240, 230, 200))
			bx(pt, c[0], c[0] + 0.07, c[1] - 0.01, c[1] + 0.01, 0.35, 0.5, ST.CONE)
	_small_module(S, pt)
	# ---- the muck route (the Storage dig chain, same gate line): loader tips into the skip, the handler carries it full to
	# the hopper at the main lift and brings it back empty
	var r2 := SS._lhd_route()
	var tm: Array = []
	for q in r2.p1:
		if (q as Vector2).x > 0.2 and (q as Vector2).y > 0.2:
			tm.append(q)
	if tm.size() > 1:
		ST.tyre_marks(pt, tm)
	SS._handler(S, [])
	ST.tyre_marks(pt, SS._handler_path(), 0.1)
	# gate works at the two working north gates; fan and duct on the WEST jamb, the duct rising from the fan's mouth and run in
	# along the jamb, never over a vehicle lane (Storage s2-art3h, A50: the boom stands on the east post)
	ST.compressor(pt, 16.2, 1.7)
	for g in [[10.5, 0.5], [13.5, 0.5]]:
		ST.gate_works(pt, g[0], 0.4, "n", Vector2(16.8, 1.7))
		ST.duct_fan(pt, g[0] - 1.2, g[1] + 0.1, 0.5, 10.0)
		ST.duct(pt, Vector3(g[0] - 1.08, g[1] + 0.1, 1.5), Vector3(g[0] - 1.08, g[1] + 0.1, 3.6), 0.3)
		ST.duct(pt, Vector3(g[0] - 1.08, g[1] + 0.1, 3.6), Vector3(g[0] - 0.48, g[1] + 0.1, 3.6), 0.3)
		ST.duct(pt, Vector3(g[0] - 0.48, g[1] + 0.1, 3.6), Vector3(g[0] - 0.48, -0.3, 3.6), 0.3)
	fig(S, ST.HIVIS, 8.6, 3.7, 0, "act_0")    # banksman south of the handler lane, in sight of the tip
	# the handler's banksman: 1.4 tiles south of its lane, clear of it while it lifts the skip (it stands at x 11.5-12.0, y 2.55,
	# body +-0.16 tile), in the driver's view (art director finding 1; was y 2.95, drawn over the handler's nose)
	fig(S, ST.HAT, 12.3, 3.95, 0, "idle")
	# lining stock (B-167): steel sets and mesh sheets, each stack on three timber bearers; the sets are H-sections in two
	# layers with timber spacers; the mesh sheets are open steel wire (B-210b)
	SW.dunnage(pt, 6.3, 7.5, [9.6, 9.8, 10.0], 0.12)
	for ly in 2:
		var zl := 0.12 + float(ly) * 0.26
		for k in 4:
			var y0 := 9.58 + k * 0.11
			bx(pt, 6.3, 7.5, y0, y0 + 0.08, zl, zl + 0.03, ST.OXIDE)
			bx(pt, 6.3, 7.5, y0 + 0.03, y0 + 0.05, zl + 0.03, zl + 0.17, ST.OXIDE.darkened(0.2))
			bx(pt, 6.3, 7.5, y0, y0 + 0.08, zl + 0.17, zl + 0.2, ST.OXIDE)
		if ly == 0:
			for xs in [6.45, 7.35]:
				bx(pt, xs - 0.04, xs + 0.04, 9.56, 10.04, 0.32, 0.38, ST.TIMBER.darkened(0.15))
	# B-210b: four steel-grey mesh sheets, each open (edge bars and a welded wire grid, nothing solid), laid a little offset
	# from the one below so every layer's edge shows, on three timber bearers whose ends stand out past the stack
	SW.dunnage(pt, 5.88, 7.52, [10.47, 10.7, 10.93], 0.12)
	for k in 4:
		var ox := 0.035 * float(k % 2) - 0.02
		var oy := 0.03 * float((k + 1) % 2) - 0.015
		var mx0 := 6.0 + ox
		var mx1 := 7.4 + ox
		var my0 := 10.4 + oy
		var my1 := 11.0 + oy
		var mz := 0.12 + float(k) * 0.045
		var mc := Color8(150, 156, 162).darkened(0.1 * float(3 - k))
		bx(pt, mx0, mx1, my0, my0 + 0.02, mz, mz + 0.03, mc)
		bx(pt, mx0, mx1, my1 - 0.02, my1, mz, mz + 0.03, mc)
		bx(pt, mx0, mx0 + 0.02, my0, my1, mz, mz + 0.03, mc)
		bx(pt, mx1 - 0.02, mx1, my0, my1, mz, mz + 0.03, mc)
		for gx in range(1, 8):
			var wx := mx0 + (mx1 - mx0) * float(gx) / 8.0
			ln(pt, Vector3(wx, my0, mz + 0.03), Vector3(wx, my1, mz + 0.03), mc.darkened(0.15))
		for gy in range(1, 4):
			var wy := my0 + (my1 - my0) * float(gy) / 4.0
			ln(pt, Vector3(mx0, wy, mz + 0.03), Vector3(mx1, wy, mz + 0.03), mc.darkened(0.15))
	ST.cabin(pt, 17.0, 19.2, 12.85, 13.55)


## The small (G12) workshop keeps working in the south of the hall (its props: gantry bay, benches, racks, engines, welder):
## a Viper on its tracks with two mechanics, an engine on its stand, the bench and the welding bay.
static func _small_module(S: Array, pt: Dictionary) -> void:
	veh(S, "mb03", Vector2(12.4, 11.7), 0.0)
	fig(S, MECH, 12.5, 12.3, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")      # at the track side
	fig(S, MECH, 13.95, 11.95, 4, "act_0" if int(PH * 32.0 + 2.0) % 6 < 3 else "idle")   # at the drill head
	bx(pt, 9.2, 9.8, 12.5, 12.9, 0.0, 0.6, Color8(220, 170, 40))        # engine stand
	bx(pt, 9.3, 9.7, 12.55, 12.85, 0.6, 1.4, Color8(70, 80, 70))        # engine on it
	# B-165: the bench stands clear of the site cabin (1.05 tile gap, so its east end shows clear of the cabin's near corner on screen (s2-art9: the 0.6 gap was still hidden behind the cabin)): a timber top on four steel legs, a shelf, a vice and
	# tools; the red tool cabinet stands west of it, clear of the cabin and in view
	for lx in [14.90, 15.85]:
		for ly in [13.03, 13.25]:
			bx(pt, lx, lx + 0.03, ly, ly + 0.03, 0.0, 0.84, Color8(70, 74, 80))
	bx(pt, 14.89, 15.91, 13.02, 13.3, 0.25, 0.29, Color8(110, 100, 84))          # shelf
	bx(pt, 14.85, 15.95, 13.0, 13.32, 0.84, 0.92, Color8(170, 136, 90))            # top
	bx(pt, 14.87, 14.97, 13.04, 13.14, 0.92, 1.1, Color8(60, 90, 140))           # vice
	bx(pt, 14.89, 14.95, 13.0, 13.04, 1.0, 1.06, Color8(60, 64, 68))
	bx(pt, 15.25, 15.45, 13.12, 13.22, 0.92, 0.98, Color8(200, 60, 50))            # tool tray
	bx(pt, 15.60, 15.75, 13.08, 13.12, 0.92, 0.95, Color8(80, 84, 90))            # spanner
	# the red tool chest: a plinth, five drawers on its south face with dark seams and a bright handle each, a lid
	bx(pt, 14.25, 14.65, 13.0, 13.3, 0.0, 1.4, Color8(200, 60, 50))
	bx(pt, 14.25, 14.65, 13.0, 13.3, 1.4, 1.43, Color8(150, 40, 34))
	bx(pt, 14.25, 14.65, 13.0, 13.31, 0.0, 0.1, Color8(50, 52, 56))
	for dz in [1.3, 1.12, 0.92, 0.68, 0.4]:
		ln(pt, Vector3(14.26, 13.305, dz), Vector3(14.64, 13.305, dz), Color8(90, 24, 20), Vector3(0, 1, 0))
		bx(pt, 14.33, 14.57, 13.3, 13.315, dz - 0.09, dz - 0.05, Color8(214, 216, 210))
	ST.rack_part(pt, 17.6, 19.6, 9.9, 10.3, 3.0, 2, 2, 5)
	ST.welder(S, 16.2, 10.9, 16.2, 10.55, 0.7, int(PH * 64.0))           # welding bay: a bracket on the bench, the arc
	bx(pt, 15.9, 16.5, 10.3, 10.6, 0.0, 0.7, Color8(80, 80, 80))
	for k in 3:   # tyre stack
		cz(pt, 18.8, 12.2, 0.0 + k * 0.32, 0.3 + k * 0.32, 0.55, Color8(36, 36, 34), 12)


# ------------------------------------------------------------------ fit-out hall
static func _hall_fit(S: Array) -> void:
	var pt := M.part(S, 1)
	# finished: the parts store and the office (approved functions, shutdown)
	parts_store(S)
	office(S)
	# the crane runway: all columns and both beams up (approved geometry); bridge A on its proof-load test over bay 2,
	# bridge B's girder and end trucks waiting on dunnage in bays 3 + 4
	for cx in COLS:
		for cy in [1.0, 5.0]:
			bx(pt, cx - 0.05, cx + 0.05, cy - 0.05, cy + 0.05, 0.0, CRANE_Z - 0.5, Color8(220, 170, 40))
	for cy in [1.0, 5.0]:
		bx(pt, COLS[0], COLS[COLS.size() - 1], cy - 0.06, cy + 0.06, CRANE_Z - 0.5, CRANE_Z, Color8(200, 150, 30))
	_load_test(S, pt)
	SW.dunnage(pt, 16.48, 16.96, [1.4, 2.6, 3.8])
	SW.girder_down(pt, 16.72, 0.98 + 0.25, 5.02 - 0.25, 0.2)
	SW.end_truck(pt, 18.3, 1.7)
	SW.end_truck(pt, 18.3, 4.1)
	ST.wrapped_crate(pt, 15.2, 15.8, 2.0, 2.6, 1.3, 3)   # bridge B's trolley, crated
	fig(S, MECH, 15.6, 3.6, 2, "idle")
	# bay 1: the inspection pit fitted out (approved pit), the reel bank's housing hung, its reels still crated; a fitter on
	# an access tower at the housing
	pg(pt, [Vector3(10.1, 1.4, 0.01), Vector3(10.65, 1.4, 0.01), Vector3(10.65, 4.7, 0.01), Vector3(10.1, 4.7, 0.01)], Color8(28, 30, 32))
	haz(pt, Vector3(10.1, 1.4, 0.02), Vector3(10.1, 4.7, 0.02), 14, Vector3(0, 0, 1))
	haz(pt, Vector3(10.65, 1.4, 0.02), Vector3(10.65, 4.7, 0.02), 14, Vector3(0, 0, 1))
	for st in 4:
		ln(pt, Vector3(10.15, 4.72 + st * 0.06, 0.02), Vector3(10.6, 4.72 + st * 0.06, 0.02), STEEL_L)
	bx(pt, 11.63, 11.87, 2.0, 3.0, 4.6, 5.3, Color8(70, 76, 82))
	ST.crate_b(pt, 11.05, 3.6, 0.45, 0.35, 0.6, 2)
	_mewp(S, pt, 11.75, 3.25, 0.0, true)   # B-162: in front of the housing, clear of the near runway beam
	# bay 2: the powerpack stand (approved)
	bx(pt, STAND.x - 0.22, STAND.x + 0.22, STAND.y - 0.17, STAND.y + 0.17, 0.0, 0.7, Color8(220, 170, 40))
	# wash bay: slab, drain and rails laid, the west splash screen up, the gantry's beam and posts waiting on dunnage
	bx(pt, WB[0], WB[1], WB[2], WB[3], 0.0, 0.02, Color8(120, 128, 134))
	for gy in [1.6, 2.4, 3.2, 4.0]:
		bx(pt, 6.9, 7.35, gy, gy + 0.5, 0.02, 0.03, Color8(50, 54, 56))
	bx(pt, WB[0] - 0.03, WB[0] + 0.03, WB[2], WB[3], 0.0, 3.0, Color8(176, 184, 188))
	for sx in [6.25, 8.0]:
		bx(pt, sx - 0.06, sx + 0.06, 1.2, 4.8, 0.0, 0.08, STEEL_D)
	SW.dunnage(pt, 6.55, 7.75, [2.2, 3.6], 0.15)
	bx(pt, 6.6, 7.7, 2.1, 2.3, 0.15, 0.35, STEEL_L)    # the gantry's top beam
	bx(pt, 6.6, 7.7, 3.5, 3.6, 0.15, 0.25, STEEL_L)    # its two posts
	bx(pt, 6.6, 7.7, 3.65, 3.75, 0.15, 0.25, STEEL_L)
	# powerpack shop: slab, low wall with glazing (approved), the two stands, the jib pillar without its arm
	bx(pt, PPS[0], PPS[1], PPS[2], PPS[3], 0.0, 0.02, Color8(132, 136, 130))
	wallx(pt, PPS[2], PPS[0], PPS[1], [[5.4, 6.4]], 2.4)
	for sd in [[5.0, 12.6], [6.7, 12.6]]:
		bx(pt, sd[0] - 0.4, sd[0] + 0.4, sd[1] - 0.3, sd[1] + 0.3, 0.0, 0.6, Color8(220, 170, 40))
	cz(pt, 5.85, 11.4, 0.0, 3.6, 0.2, Color8(220, 170, 40), 10)
	ST.crate_b(pt, 4.3, 10.4, 0.5, 0.6, 0.8, 1)
	# test cell: slab and side walls up, the window not glazed yet; the brake and the test bed under sheets
	bx(pt, CELL[0], CELL[1], CELL[2], CELL[3], 0.0, 0.02, Color8(110, 114, 116))
	for e in [CELL[0], CELL[1]]:
		bx(pt, e - 0.06, e + 0.06, CELL[2], CELL[3], 0.0, 3.2, Color8(150, 154, 150))
	bx(pt, CELL[0], CELL[1], CELL[2] - 0.06, CELL[2] + 0.06, 0.0, 1.0, Color8(150, 154, 150))
	ST.tarp(pt, 8.7, 9.6, 11.3, 12.0, 0.0, 1.5)
	ST.tarp(pt, 9.75, 10.2, 11.4, 11.9, 0.0, 1.2)
	# track + wheel shop: slab, the changer and the link press on skids under sheets, the cage posts up
	bx(pt, TRACK[0], TRACK[1], TRACK[2], TRACK[3], 0.0, 0.02, Color8(126, 128, 122))
	ST.tarp(pt, 16.1, 16.7, 10.0, 10.6, 0.0, 1.2)
	ST.tarp(pt, 18.6, 19.2, 10.3, 10.9, 0.0, 2.6)
	for px in [17.2, 18.0]:
		for py in [9.8, 10.6]:
			bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, 0.0, 2.0, Color8(200, 160, 40))
	# fit-out kit along the aisle edges (clear of the forklift lane y 7.2-8.0 and the walkers' lines)
	ST.cable_drum(pt, 4.6, 5.9, 0.5, Color8(24, 40, 88))
	ST.crate_b(pt, 17.6, 5.7, 0.5, 0.4, 0.6, 2)
	ST.crate_b(pt, 18.3, 5.7, 0.5, 0.4, 0.9, 1)
	ST.scaffold2(pt, 14.9, 16.1, 0.2, 0.6, 4.0)
	_fit_movers(S)


## Bridge A, erected, lifts its test weights (proof load) off the dunnage and lowers them again: hoisted at most 0.15 m a
## frame (A47), hanging plumb under the trolley; a fitter watches with the pendant.
static func _load_test(S: Array, pt: Dictionary) -> void:
	var x := 13.1
	var y := 3.0
	var t := PH * float(nf())
	var z0 := 0.2 + 2.8 * (SS._tram(t, 4.0, 30.0) - SS._tram(t, 34.0, 60.0))
	var hook := z0 + 3.0   # B-150: the spreader hangs 0.9 m above the blocks on four sling legs, the hook 0.4 m above it
	SW.dunnage(pt, x - 0.3, x + 0.3, [y - 0.08, y + 0.08], 0.2)
	_bridge(pt, x, y, hook)
	for xe in [x - 0.03, x + 0.03]:   # the two falls of the hoist rope drawn two pixels wide (the approved rods are sub-pixel)
		for e in [0.0, 0.008]:
			ln(pt, Vector3(xe + e, y, CRANE_Z + 0.5), Vector3(xe + e, y, hook + 0.3), Color8(28, 28, 28))
	var src := REC_SRC
	REC_SRC = src + "/load"
	var boxes: Array = SW.test_weights(pt, x, y, z0, hook)
	REC_SRC = src
	_vlog("testload", x, y, 0.0, {"type": "load", "boxes": boxes})
	fig(S, MECH, 12.3, 4.25, 7, "act_0" if t > 4.0 and t < 60.0 else "idle")


## B-162: a scissor lift (mobile elevating work platform) for the fitter: chassis on four wheels, two pairs of X arms with
## pins at each crossing, a deck with toe boards and a two-rail guard; the deck rises 0.9 to 2.8 m and back over the loop.
## ax: the long axis runs along x. The fitter faces north to the work (the bay 1 reel bank housing).
static func _mewp(S: Array, pt: Dictionary, x: float, y: float, ph: float, ax: bool) -> void:
	var up := 0.5 - 0.5 * cos(TAU * (PH + ph))
	var zd := 0.9 + 1.9 * up
	var yel := Color8(222, 190, 60)
	var stl := Color8(58, 62, 68)   # B-166: dark steel arms, so they read against the white booth panels
	var P := func(a: float, b: float, z: float) -> Vector3: return Vector3(x + a, y + b, z) if ax else Vector3(x + b, y + a, z)
	var Bx := func(a0: float, a1: float, b0: float, b1: float, z0: float, z1: float, col: Color) -> void:
		var q0: Vector3 = P.call(a0, b0, z0)
		var q1: Vector3 = P.call(a1, b1, z1)
		bx(pt, minf(q0.x, q1.x), maxf(q0.x, q1.x), minf(q0.y, q1.y), maxf(q0.y, q1.y), z0, z1, col)
	for wa in [-0.2, 0.2]:
		for wb in [-0.12, 0.12]:
			var c: Vector3 = P.call(wa, wb, 0.0)
			cz(pt, c.x, c.y, 0.0, 0.3, 0.2, Color8(40, 40, 40), 8)
	Bx.call(-0.27, 0.27, -0.11, 0.11, 0.25, 0.55, yel)
	var n := 3
	var dz := (zd - 0.55) / float(n)
	for sb in [-0.11, 0.11]:
		for k in n:
			var z0 := 0.55 + float(k) * dz
			rod(pt, P.call(-0.22, sb, z0), P.call(0.22, sb, z0 + dz), 0.06, stl)
			rod(pt, P.call(0.22, sb, z0), P.call(-0.22, sb, z0 + dz), 0.06, stl)
			var m: Vector3 = P.call(0.0, sb, z0 + dz * 0.5)
			bx(pt, m.x - 0.02, m.x + 0.02, m.y - 0.02, m.y + 0.02, m.z - 0.05, m.z + 0.05, Color8(222, 190, 60))
	Bx.call(-0.28, 0.28, -0.15, 0.15, zd, zd + 0.1, yel)
	for ca in [-0.27, 0.27]:
		for cb in [-0.14, 0.14]:
			Bx.call(ca - 0.012, ca + 0.012, cb - 0.012, cb + 0.012, zd + 0.1, zd + 1.1, yel)
	var cr := [[-0.27, -0.14, 0.27, -0.14], [0.27, -0.14, 0.27, 0.14], [0.27, 0.14, -0.27, 0.14], [-0.27, 0.14, -0.27, -0.14]]
	for e in cr:
		for zr in [0.55, 1.1]:
			ln(pt, P.call(e[0], e[1], zd + 0.1 + zr), P.call(e[2], e[3], zd + 0.1 + zr), yel)
	fig(S, ST.FITTER, x, y, 6, "act_0" if int(PH * 16.0) % 4 < 2 else "idle", zd + 0.1)
	SS._vlog("tower", x, y, 0.0)

## People and the forklift on the fit-out floor: crates carried along the aisle, a crate run on the forklift.
static func _fit_movers(S: Array) -> void:
	_crate_walk(S, Vector2(5.6, 6.3), Vector2(9.1, 6.3), 0.0, ST.FITTER, "aisle_w")
	_crate_walk(S, Vector2(13.2, 9.0), Vector2(16.7, 9.0), 0.5, ST.HIVIS, "aisle_s")
	# B-161: in 4-27, forks down 27-30 (the crate lands on its bearers), reverses 1.5 m 30-34 leaving it, waits 34-37,
	# drives back in 37-41, lifts it 41-44 and takes it back 44-64 (at most 0.8 m a frame)
	var t := PH * float(nf())
	var x := 15.0 - 3.5 * (SS._tram(t, 4.0, 27.0, 0.12) - SS._tram(t, 44.0, 64.0, 0.12))
	x += 0.375 * (SS._tram(t, 30.0, 34.0, 0.5) - SS._tram(t, 37.0, 41.0, 0.5))
	var fz := 0.6 - 0.55 * (SS._tram(t, 27.0, 30.0, 0.5) - SS._tram(t, 41.0, 44.0, 0.5))
	var held := t < 30.0 or t >= 41.0
	SS._forklift(S, x, 7.6, PI, fz, false, false, "fit_forklift", "crate" if held else "")
	SS._fork_crate(S, x if held else 11.5, 7.6, PI, fz + 0.06 if held else 0.11)


# ------------------------------------------------------------------ fit-out rooms
static func _north_fit(S: Array, pt: Dictionary) -> void:
	for c in GATES_N:   # corridors through to the hall (approved)
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
	_wash_plant(S, pt)
	_pol(S, pt)
	# weld + fabrication: the plasma table set with its gantry parked; the first welding bay's screens up, the second's
	# panels on a pallet; the press brake on its skid under a sheet; a welder fixing the screen brackets
	var r: Array = WELD
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(96, 98, 100))
	room_walls(pt, r, "s", 13.0, 14.0)
	bx(pt, 12.3, 14.0, -6.8, -5.8, 0.0, 0.85, Color8(70, 70, 70))
	bx(pt, 12.35, 13.95, -6.75, -5.85, 0.85, 0.88, Color8(150, 150, 146))
	for gy in [-6.85, -5.75]:
		bx(pt, 12.4, 12.5, gy - 0.03, gy + 0.03, 0.85, 1.6, Color8(220, 170, 40))
	bx(pt, 12.39, 12.51, -6.85, -5.75, 1.6, 1.7, Color8(220, 170, 40))
	bx(pt, 14.15, 14.2, -6.8, -5.6, 0.0, 1.9, Color8(180, 50, 40))
	bx(pt, 14.2, 15.45, -5.63, -5.6, 0.0, 1.9, Color8(180, 50, 40))
	bx(pt, 14.6, 15.2, -6.6, -6.2, 0.0, 0.85, Color8(80, 80, 80))
	SW.dunnage(pt, 14.4, 15.3, [-4.9, -4.7], 0.1)
	for k in 4:
		bx(pt, 14.45, 15.25, -4.95, -4.65, 0.1 + k * 0.04, 0.13 + k * 0.04, Color8(180, 50, 40))
	ST.tarp(pt, 12.3, 13.6, -4.6, -4.2, 0.0, 2.4)
	ST.welder(S, 14.9, -5.95, 14.9, -5.66, 1.2, int(PH * 64.0))
	# battery shop: charger racks up, batteries still in their crates; the hydrogen fan's housing hung
	r = BATT
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(100, 106, 110))
	room_walls(pt, r, "s", 17.0, 18.0)
	# B-167: three charger racks: steel posts and three shelves, two chargers on each upper shelf with their status lights,
	# leads looped down to the floor; the hydrogen extract fan's housing on the north wall, with its grille and outlet
	for i in 3:
		var rx := 16.3 + i * 0.85
		for px in [rx, rx + 0.67]:
			for py in [-5.8, -5.43]:
				bx(pt, px, px + 0.03, py, py + 0.03, 0.0, 1.8, Color8(60, 66, 72))
		for zs in [0.1, 0.75, 1.4]:
			bx(pt, rx, rx + 0.7, -5.8, -5.4, zs, zs + 0.05, Color8(84, 90, 96))
		for zs in [0.75, 1.4]:
			for cx in [rx + 0.05, rx + 0.37]:
				bx(pt, cx, cx + 0.28, -5.76, -5.44, zs + 0.05, zs + 0.38, Color8(176, 182, 186))
				bx(pt, cx + 0.04, cx + 0.12, -5.44, -5.42, zs + 0.24, zs + 0.31, Color8(70, 220, 90) if (i + int(zs)) % 3 != 1 else Color8(240, 170, 40))
				ln(pt, Vector3(cx + 0.2, -5.43, zs + 0.1), Vector3(cx + 0.22, -5.3, 0.02), Color8(24, 24, 24))
	# B-209: the extract fan housing stands on its own floor frame against the west wall (clear of the racks), low enough
	# for the cut-down 1.1 m wall to carry it: four steel legs and a top frame, the yellow housing 0.5-1.05 m, its grille
	# facing into the room, and a short square duct with a flange from the housing's back into the wall face
	for fx in [16.12, 16.41]:
		for fy in [-4.97, -4.58]:
			bx(pt, fx, fx + 0.03, fy, fy + 0.03, 0.0, 0.45, Color8(60, 66, 72))
	bx(pt, 16.12, 16.44, -4.97, -4.55, 0.45, 0.5, Color8(60, 66, 72))
	bx(pt, 16.14, 16.42, -4.95, -4.57, 0.5, 1.05, Color8(206, 170, 50))
	bx(pt, 16.42, 16.425, -4.9, -4.62, 0.56, 0.99, Color8(40, 42, 44))
	for g in 4:
		bx(pt, 16.425, 16.43, -4.9, -4.62, 0.6 + g * 0.1, 0.63 + g * 0.1, Color8(150, 156, 160), Vector3.ZERO, {"edge": false})
	bx(pt, 16.03, 16.14, -4.84, -4.68, 0.62, 0.92, Color8(150, 156, 160))
	bx(pt, 16.03, 16.05, -4.87, -4.65, 0.59, 0.95, Color8(96, 100, 106))
	ST.crate_b(pt, 18.35, -4.2, 0.45, 0.4, 0.7, 1)
	ST.crate_b(pt, 18.35, -3.7, 0.45, 0.4, 0.7, 2)
	SS._room_walk(S, Vector2(17.5, -3.4), Vector2(17.5, -4.9), 0.25, ST.FITTER, "batt")
	SS._corr_walk(S, "n", 13.5, 0.0)
	SS._cable_pull(S, pt, "n", 17.5, 0.6)


static func _west_fit(S: Array, pt: Dictionary) -> void:
	for c in GATES_W:
		bx(pt, -3.0, -1.0, c[0], c[1], -0.02, 0.0, Color8(150, 156, 160))
	_compressors(S, pt)
	# paint + blast booth going up: floor grates and the far-end filter bank in, the back wall's panels hung to x -5.5 (posts
	# beyond), the ceiling plenum frame over the hung part; a fitter on an access tower hangs the next panel
	var r: Array = BOOTH
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(90, 92, 98))
	room_walls(pt, r, "e", 6.0, 8.0)
	for k in 9:
		bx(pt, -8.2 + k * 0.6, -7.9 + k * 0.6, 5.0, 8.0, 0.0, 0.005, Color8(50, 54, 56))
	SW.filter_bank(pt, -8.12, 5.0, 8.0, 3.6)
	SW.booth_wall(pt, 4.56, -8.0, -3.5, -5.5)
	SW.booth_wall(pt, 8.38, -8.0, -3.5, -8.0)
	SW.plenum(pt, -8.0, -5.5, 4.6, 8.4)
	_mewp(S, pt, -5.2, 5.0, 0.0, false)
	# B-166: the next panel (blue protective film still on) stands in its slot at x -5.5..-4.95, held off the posts by two
	# clamps; the fitter on the lift fixes it, working up it as the deck rises and down again
	bx(pt, -5.5, -4.95, 4.62, 4.66, 0.05, 3.5, Color8(150, 188, 214))
	# B-210a: the two clamps sit on the panel's free (east) edge, clear of the lift deck: a red G-frame round the edge, dark
	# jaw pads and a bright screw bar standing out toward the aisle, so they read at 3x
	for cz0 in [1.1, 2.5]:
		bx(pt, -5.0, -4.9, 4.55, 4.73, cz0, cz0 + 0.22, Color8(200, 40, 36))
		bx(pt, -4.99, -4.91, 4.73, 4.76, cz0 + 0.04, cz0 + 0.18, Color8(40, 42, 44))
		bx(pt, -4.975, -4.925, 4.76, 4.86, cz0 + 0.08, cz0 + 0.14, Color8(210, 212, 206))
	ln(pt, Vector3(-5.5, 4.66, 0.05), Vector3(-5.5, 4.66, 3.5), Color8(90, 120, 140))
	ln(pt, Vector3(-4.95, 4.66, 0.05), Vector3(-4.95, 4.66, 3.5), Color8(90, 120, 140))
	bx(pt, -4.3, -3.7, 7.6, 7.95, 0.0, 0.12, ST.TIMBER.darkened(0.2))
	for k in 5:
		bx(pt, -4.28, -3.72, 7.62, 7.93, 0.12 + k * 0.05, 0.16 + k * 0.05, SW.BOOTH_W.darkened(0.04 * (k % 2)))
	# electronics + calibration: benches set (scopes still crated), racks in, the turret stand not yet
	r = ELEC
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(120, 110, 96))
	room_walls(pt, r, "e", 10.0, 12.0)
	# B-167: the benches on legs with a shelf, ESD-blue tops and their first instruments (a monitor, a power supply with its
	# lights, a meter); the scopes still crated. Three 19-inch racks with their units and lights.
	for bi in 3:
		var bxx: float = [-6.6, -5.4, -4.2][bi]
		for lx in [bxx - 0.44, bxx + 0.41]:
			for ly in [9.66, 9.91]:
				bx(pt, lx, lx + 0.03, ly, ly + 0.03, 0.0, 0.85, Color8(70, 74, 80))
		bx(pt, bxx - 0.44, bxx + 0.44, 9.66, 9.94, 0.2, 0.24, Color8(120, 112, 98))
		bx(pt, bxx - 0.45, bxx + 0.45, 9.65, 9.95, 0.85, 0.9, Color8(70, 110, 160))
		bx(pt, bxx - 0.3, bxx - 0.05, 9.68, 9.74, 0.9, 1.5, Color8(30, 32, 36))       # monitor
		bx(pt, bxx - 0.2, bxx - 0.15, 9.72, 9.8, 0.9, 1.0, Color8(60, 64, 68))
		bx(pt, bxx - 0.28, bxx - 0.07, 9.741, 9.75, 0.95, 1.45, Color8(70, 130, 170) if bi != 1 else Color8(90, 160, 110), Vector3.ZERO, {"edge": false})
		bx(pt, bxx + 0.05, bxx + 0.3, 9.7, 9.86, 0.9, 1.08, Color8(170, 172, 168))     # power supply
		bx(pt, bxx + 0.08, bxx + 0.14, 9.86, 9.87, 0.98, 1.03, Color8(230, 60, 40))
		bx(pt, bxx + 0.18, bxx + 0.24, 9.86, 9.87, 0.98, 1.03, Color8(70, 220, 90))
		if bi != 2:
			bx(pt, bxx + 0.33, bxx + 0.42, 9.78, 9.88, 0.9, 1.0, Color8(230, 180, 40))  # meter
	for ri in 3:
		var y0 := 10.5 + ri * 0.6
		bx(pt, -6.9, -6.5, y0, y0 + 0.56, 0.0, 2.0, Color8(46, 50, 56))
		for u in 6:
			var zu := 0.25 + u * 0.28
			bx(pt, -6.5, -6.48, y0 + 0.05, y0 + 0.51, zu, zu + 0.2, Color8(104, 110, 118))
			bx(pt, -6.48, -6.475, y0 + 0.08, y0 + 0.13, zu + 0.08, zu + 0.13, Color8(70, 220, 90) if (u + ri) % 4 != 0 else Color8(240, 170, 40))
	ST.crate_b(pt, -5.6, 11.4, 0.4, 0.4, 0.5, 2)
	ST.crate_b(pt, -4.9, 11.9, 0.4, 0.35, 0.5, 0)
	fig(S, TECH, -5.4, 10.25, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	SS._corr_walk(S, "w", 7.0, 0.25)
	SS._cable_pull(S, pt, "w", 11.0, 0.6)


## A fitter carrying a crate along the aisle (B-151): the Storage kit's walk (same path, pose and log name "walk_<tag>"), with
## the crate held in front at chest height (1.0-1.3 m), a blue-grey crate with dark slats, both forearms under it in the
## suit colour, so it never reads as a head or a hat.
static func _crate_walk(S: Array, a: Vector2, b: Vector2, ph: float, kit: Dictionary, tag: String) -> void:
	var wp: Dictionary = SS._walk_pose(a, b, ph)
	var p: Vector2 = wp.p
	var k: int = wp.k
	var rec := REC_ON
	REC_ON = false
	fig(S, kit, p.x, p.y, k, ("walk_%d" % (int(float(wp.d) / 0.55) % 6)) if bool(wp.moving) else "idle")
	var pt := M.part(S, 1)
	var fw := Vector2.from_angle(float(k) * PI / 4.0)
	var c := p + fw * 0.11
	var sv: Color = kit.get("suit", Color8(244, 108, 30))
	for sd in [-1.0, 1.0]:   # forearms from the body to under the crate's far edge
		var o: Vector2 = Vector2(-fw.y, fw.x) * (0.055 * float(sd))
		var a0: Vector2 = p + fw * 0.03 + o
		var a1: Vector2 = c + fw * 0.05 + o
		bx(pt, minf(a0.x, a1.x) - 0.012, maxf(a0.x, a1.x) + 0.012, minf(a0.y, a1.y) - 0.012, maxf(a0.y, a1.y) + 0.012, 0.95, 1.02, sv.darkened(0.15))
	var cc: Color = ST.CRATE_C[2]
	bx(pt, c.x - 0.065, c.x + 0.065, c.y - 0.065, c.y + 0.065, 1.02, 1.3, cc)
	for zz in [1.1, 1.22]:   # slats
		bx(pt, c.x - 0.067, c.x + 0.067, c.y - 0.067, c.y + 0.067, zz, zz + 0.02, cc.darkened(0.35), Vector3.ZERO, {"edge": false})
	REC_ON = rec
	SS._vlog("walk_" + tag, p.x, p.y, float(k) * PI / 4.0, {"type": "person"})
