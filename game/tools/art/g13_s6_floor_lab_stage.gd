extends "res://tools/art/g13_floor_lab_rooms.gd"
## G13 FLR-02-R, slice 6: MAIN LAB floor, the DIG and FIT-OUT stages (hall and back rooms). Walls, doors, rooms and equipment spots are the finished floor's
## (g13_floor_lab.gd, g13_floor_lab_rooms.gd); what is finished already is drawn by their approved functions (STATE "shutdown").
## Run through tools/art/g13_s6_lab_sprites.gd -- --stages --type=lab --stage=dig|fit --view=hall|rooms.
## DIG: the test cell behind the west door is mucked out by the loader, skip handler and lift hopper of the Storage stage (g13_floor_storage_stage.gd, its
## "dig1" chain runs on lane y 8.5, inside this floor's west door); the containment suite behind the north door is drilled. FIT-OUT: clean room frame and panels
## going up, entry lobby walled, cold store, office and dispatch finished, containment suite and test cell part-installed.
const SS = preload("res://tools/art/g13_floor_storage_stage.gd")
const ST = preload("res://tools/art/g13_stage_storage.gd")
const SW = preload("res://tools/art/g13_stage_workshop.gd")
## A drive runs out from the hall wall (u = tiles outside it): corridor u 1-3 at the door's width g, then the room at its width v up to u1.
const HEADS := {"suite": {"ax": "n", "g": [8.0, 10.0], "v": [8.0, 19.0], "u1": 10.0}, "cell": {"ax": "w", "g": [7.4, 9.6], "v": [6.0, 13.0], "u1": 8.0}}
const PROG := {"suite": [0.6, 0.35], "cell": [0.786, 0.5]}      # part driven, part of that sprayed
static var STG := "dig"
static var VIEW := "hall"


static func is_dig() -> bool:
	return STG == "dig"


static func spec() -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--stage="):
			STG = String(a).substr(8)
		elif String(a).begins_with("--view="):
			VIEW = String(a).substr(7)
	_sync()
	var s: Dictionary = L0.spec() if VIEW == "hall" else load("res://tools/art/g13_floor_lab_rooms.gd").spec()
	_sync()
	s.file = "floor_lab_%s_%s" % [STG, VIEW]
	s.name = "LAB FLOOR - %s - %s" % ["DIG" if is_dig() else "FIT-OUT", "HALL" if VIEW == "hall" else "BACK ROOMS"]
	s.frames = 128 if is_dig() else 64
	if is_dig():
		s.paint = []
	s.hall = _stage_hall
	s.tubes = _tubes()
	s.closeups = []
	s.strip = []
	return s


## The Storage helpers run on their own stage clock; the lab's own functions draw the finished parts at rest.
static func _sync() -> void:
	SS.STG = "dig1" if is_dig() else "fit1"
	SS.VIEW = VIEW
	STATE = "shutdown"
	L0.STATE = "shutdown"


static func _tubes() -> Array:
	var t: Array = []
	if VIEW == "hall":
		t = [{"kind": "room", "axis": "n", "rect": [8.0, 10.0, -3.0, -1.0], "gate": [8, 10], "hd": 4.0, "build": _peek.bind("suite")},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 7.0, 10.0], "gate": [7, 10], "hd": 4.0, "build": _peek.bind("cell")}]
		for d in t:
			d["wall"] = ST.ROCKS[0] if is_dig() else Color8(70, 74, 72)
	else:
		t = [{"kind": "shaft", "axis": "n", "rect": NROOM, "gate": [8, 10], "deep": false, "build": _north_stage},
			{"kind": "shaft", "axis": "w", "rect": WROOM, "gate": [7, 10], "deep": false, "build": _west_stage}]
	if is_dig():      # the loader straddles the wall plane: whole in the cut, clipped at the wall in the hall
		t[1]["cross"] = _cross
	return t


static func _cross(S: Array) -> void:
	SS._lhd_cycle(S)


# ================================================================== the drives (as the Workshop stage's _heading)
static func _heading(pt: Dictionary, key: String, seed: int) -> void:
	var h: Dictionary = HEADS[key]
	var ax: String = h.ax
	var u1: float = h.u1
	var g: Array = h.g
	var v: Array = h.v
	var uf: float = 1.0 + float(PROG[key][0]) * (u1 - 1.0)
	var ul: float = 1.0 + float(PROG[key][1]) * (uf - 1.0)
	SS._ub(pt, ax, 1.0, 3.0, g[0], g[1], -0.03, 0.03, SS.MUCKF)
	SS._ub(pt, ax, 3.0, uf, v[0], v[1], -0.03, 0.03, SS.MUCKF)
	SS._ub(pt, ax, uf, u1, v[0], v[1], 0.0, 2.6, ST.ROCKS[2])      # the rock still standing
	SS._mass(pt, ax, uf, u1, v[0], v[1], seed)
	SS._side(pt, ax, v[1], uf, u1, 0.0, 3.3, seed + 3, ST.ROCKS, 0.14)
	SS._wall(pt, ax, g[0], 1.0, 3.0, ul, seed)
	SS._side(pt, ax, g[1] + 0.5, 1.0, 3.0, 0.0, 0.6, seed + 9, ST.ROCKS, 0.1)
	SS._wall(pt, ax, v[0], 3.0, uf, ul, seed + 1)
	SS._side(pt, ax, v[1] + 0.5, 3.0, uf, 0.0, 0.6, seed + 11, ST.ROCKS, 0.1)
	for st in [[v[0], g[0]], [g[1], v[1]]]:
		if absf(float(st[1]) - float(st[0])) > 0.01:
			if ul >= 3.0:
				SS._shot_end(pt, ax, 3.0, st[0], st[1], 0.0, 3.8, seed + 2)
			else:
				SS._end(pt, ax, 3.0, st[0], st[1], 0.0, 3.8, seed + 2, ST.FRESH, 0.05)
	SS._end(pt, ax, uf, v[0], v[1], 0.0, 3.6, seed + 4, ST.FRESH, 0.2)
	SS._face_detail(pt, ax, uf, v[0], v[1], float(PROG[key][0]), seed)
	for u in [1.4, 1.9, 2.4, 2.9]:
		SS._sset(pt, ax, u, g[0], g[1])


static func _peek(S: Array, _t: Dictionary, key: String) -> void:
	var pt := M.part(S, 1)
	if is_dig():
		_heading(pt, key, 40 if key == "suite" else 70)
		return
	var h: Dictionary = HEADS[key]
	if h.ax == "n":
		bx(pt, 8.0, 10.0, -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
		ST.wrapped_crate(pt, 8.25, 8.85, -2.9, -2.3, 1.7, 5)
	else:
		bx(pt, -3.0, -1.0, 7.0, 10.0, -0.02, 0.0, Color8(150, 156, 160))
		ST.wrapped_crate(pt, -2.9, -2.3, 7.5, 8.1, 1.6, 6)


static func _north_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, NROOM[0], NROOM[1], NROOM[2], NROOM[3], -0.3, -0.2, ROCKF)
	if not is_dig():
		_suite_fit(S, pt)
		return
	ST.rock_wall(pt, "y", NROOM[2] + 0.45, NROOM[0], NROOM[1], 0.0, WHM, 31, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "x", NROOM[0] + 0.02, NROOM[2], NROOM[3], 0.0, WHM, 32, ST.ROCKS, 0.1)
	_heading(pt, "suite", 40)
	var uf: float = 1.0 + float(PROG.suite[0]) * 9.0
	ST.drill_marks(pt, "y", -uf, 9.0, 18.5, 0.0, 3.6)
	ST.jumbo(S, 13.6, -uf + 1.65, -PI / 2.0, 0.15, fposmod(PH * 2.0, 1.0), 0.0)
	ST.crew(S, ST.HIVIS, 11.9, -uf + 0.6, 6, fposmod(PH * 2.0, 1.0) < 0.5)
	ST.shotcrete_rig(S, 9.6, -3.9, PI, sin(TAU * PH * 2.0), true)      # the west wall gets its first concrete
	ST.sprayer(S, 16.8, -3.9, 16.8, -4.7, 1.9, Vector2(15.4, -3.6), true)
	ST.muck_pile(pt, 17.4, -uf + 0.75, 1.1, 0.7, 1.3, 8, 18)
	ST.lamp_string(pt, Vector3(8.4, -3.2, 3.9), Vector3(18.6, -3.2, 3.9), 0.9)
	fig(S, ST.HAT, 18.2, -4.4, 4, "idle")
	fig(S, ST.FITTER, 12.4, -3.7, 2, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")


static func _west_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, WROOM[0], WROOM[1], WROOM[2], WROOM[3], -0.3, -0.2, ROCKF)
	if not is_dig():
		_cell_fit(S, pt)
		return
	ST.rock_wall(pt, "x", WROOM[0] + 0.45, WROOM[2], WROOM[3], 0.0, WHM, 33, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "y", WROOM[2] + 0.02, WROOM[0], WROOM[1], 0.0, WHM, 34, ST.ROCKS, 0.1)
	_heading(pt, "cell", 70)
	var uf: float = 1.0 + float(PROG.cell[0]) * 7.0
	ST.muck_pile(pt, -(uf - 0.25), 8.5, 0.7, 0.9, 1.3, 8, 18)
	SS._toe_rocks(pt, Vector2(-(uf - 0.3), 8.5), Vector2(1.0, 0.0))
	ST.jumbo(S, -(uf - 1.65), 11.0, PI, 0.15, fposmod(PH * 2.0, 1.0))
	ST.crew(S, ST.HIVIS, -uf + 0.45, 10.35, 2, fposmod(PH * 2.0, 1.0) < 0.5)
	fig(S, ST.HAT, -uf + 0.75, 9.75, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")      # the scaler
	ST.sprayer(S, -4.4, 7.1, -4.4, 6.3, 1.9, Vector2(-3.4, 7.1), true)
	ST.cone_b(pt, -3.3, 9.9)


# ================================================================== the hall
static func _stage_hall(S: Array) -> void:
	_sync()
	if is_dig():
		_hall_dig(S)
	else:
		_hall_fit(S)
	wall_services(S, [[8, 10]], [[7, 10]], false)


static func _hall_dig(S: Array) -> void:
	var pt := M.part(S, 1)
	for r in [LOBBY, GOWN, ASH, CR, CRG, DISP, COLDS, COMP, OFFICE, BAY]:      # the finished rooms, sprayed on the slab, stakes at two corners
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[0], r[3], r[1], r[3]], [r[0], r[2], r[0], r[3]]]:
			ln(pt, Vector3(e[0], e[1], 0.015), Vector3(e[2], e[3], 0.015), Color8(232, 110, 40), Vector3(0, 0, 1))
		for c in [[r[0] + 0.1, r[2] + 0.1], [r[1] - 0.1, r[3] - 0.1]]:
			if SS._in_lane(Vector2(c[0], c[1])):
				continue
			bx(pt, c[0] - 0.012, c[0] + 0.012, c[1] - 0.012, c[1] + 0.012, 0.0, 0.5, Color8(240, 230, 200))
			bx(pt, c[0], c[0] + 0.07, c[1] - 0.01, c[1] + 0.01, 0.35, 0.5, ST.CONE)
	var tm: Array = SS._lhd_route().p1.filter(func(q): return q.x > 0.2 and q.y > 0.2)
	if tm.size() > 1:
		ST.tyre_marks(pt, tm)
	SS._handler(S, [])
	ST.tyre_marks(pt, SS._handler_path(), 0.1)
	# west door: fan and duct on the north jamb, beside the loader's lane
	ST.barrier_rail(pt, Vector2(0.3, 11.3), Vector2(3.0, 11.3))
	ST.compressor(pt, 0.95, 5.75)
	ST.gate_works(pt, 0.4, 8.5, "w", Vector2(1.5, 5.9))
	ST.duct_fan(pt, 0.9, 7.05, 0.5, 10.0)
	ST.duct(pt, Vector3(1.02, 7.05, 1.5), Vector3(1.02, 7.05, 3.6), 0.3)
	ST.duct(pt, Vector3(1.02, 7.05, 3.6), Vector3(1.02, 7.5, 3.6), 0.3)
	ST.duct(pt, Vector3(1.02, 7.5, 3.6), Vector3(-0.3, 7.5, 3.6), 0.3)
	# north door: its own compressor, hoses and fan
	ST.compressor(pt, 12.4, 1.6)
	ST.gate_works(pt, 9.0, 0.4, "n", Vector2(13.0, 1.7))
	ST.duct_fan(pt, 7.5, 0.6, 0.5, 10.0)
	ST.duct(pt, Vector3(7.62, 0.6, 1.5), Vector3(7.62, 0.6, 3.6), 0.3)
	ST.duct(pt, Vector3(7.62, 0.6, 3.6), Vector3(8.3, 0.6, 3.6), 0.3)
	ST.duct(pt, Vector3(8.3, 0.6, 3.6), Vector3(8.3, -0.3, 3.6), 0.3)
	fig(S, ST.HIVIS, 1.0, 10.35, 1, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	fig(S, ST.HAT, 9.6, 1.9, 0, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	fig(S, ST.FITTER, 11.4, 9.2, 2, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	# lining stock on timber, and the site office
	SW.dunnage(pt, 9.6, 10.8, [9.75, 9.95, 10.15], 0.12)
	for ly in 2:
		for k in 4:
			bx(pt, 9.6, 10.8, 9.7 + k * 0.13, 9.78 + k * 0.13, 0.12 + 0.22 * ly, 0.3 + 0.22 * ly, ST.OXIDE.darkened(0.08 * k))
	SW.dunnage(pt, 9.5, 11.0, [11.0, 11.25, 11.5], 0.12)
	for k in 4:
		bx(pt, 9.55 + 0.03 * k, 10.95 + 0.03 * k, 10.95, 11.55, 0.12 + 0.05 * k, 0.15 + 0.05 * k, Color8(150, 156, 162).darkened(0.1 * (3 - k)))
	for x in 3:
		ST.cable_drum(pt, 14.2 + 0.7 * x, 5.0, 0.6, [Color8(24, 40, 88), Color8(200, 90, 40), Color8(60, 60, 60)][x])
	ST.wrapped_crate(pt, 16.8, 17.8, 4.4, 5.3, 1.7, 2)
	ST.crate_b(pt, 18.3, 5.4, 0.7, 0.6, 1.0, 4)
	ST.cabin(pt, 16.4, 18.8, 11.8, 12.6)
	for c in [[4.2, 11.2], [4.8, 9.4], [7.6, 2.0], [10.6, 2.0]]:
		ST.cone_b(pt, c[0], c[1])


static func _hall_fit(S: Array) -> void:
	var pt := M.part(S, 1)
	# finished: cold store, office, dispatch, reagent bay (approved functions, at rest)
	cold_store(S)
	office(S)
	utilities(S)
	# clean room: slab and base rail all round, the frame up, the back panels on, the front open; filter units wait in stacks
	bx(pt, CR[0], CR[1], CR[2], CR[3], 0.0, 0.03, CLEANF)
	wallx(pt, CR[2], CR[0], CR[1], [], 2.8)
	wally(pt, CR[0], CR[2], CR[3], [[2.6, 3.4], [5.9, 7.3]], 2.8)
	bx(pt, CR[0], CR[1], CR[3] - 0.03, CR[3] + 0.03, 0.0, 0.12, STEEL_L)
	for i in 5:
		var x: float = CR[0] + 0.05 + (CR[1] - CR[0] - 0.1) * i / 4.0
		for y in [CR[2] + 0.05, CR[3]]:
			bx(pt, x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.0, 3.4, STEEL_L)
		bx(pt, x - 0.03, x + 0.03, CR[2], CR[3], 3.3, 3.4, STEEL_L)
	for i in 3:      # panels lean on a rack, one is being set
		bx(pt, 17.2 + 0.09 * i, 17.24 + 0.09 * i, 5.6, 7.0, 0.05, 2.6, WALLC.darkened(0.04 * i))
	for i in 4:
		bx(pt, 16.2, 16.9, 2.6, 3.3, 0.03 + 0.36 * i, 0.34 + 0.36 * i, Color8(226, 230, 230).darkened(0.05 * (i % 2)))
	ST.wrapped_crate(pt, 11.2, 12.2, 2.8, 3.8, 2.4, 3)      # the reactors
	ST.wrapped_crate(pt, 13.0, 14.0, 2.8, 3.8, 2.4, 4)
	SW.dunnage(pt, 11.4, 15.2, [6.35, 6.85], 0.15)          # the filling line's conveyor, still in two pieces
	bx(pt, 11.4, 13.2, 6.4, 6.8, 0.15, 0.6, STEEL_L)
	bx(pt, 13.5, 15.2, 6.4, 6.8, 0.15, 0.6, STEEL_L)
	SS._tower(S, pt, 15.4, 4.9, 0.0)
	SS._scissor(S, pt, 11.8, 4.6, 5.6, 0.5 + 0.5 * sin(TAU * PH))
	ST.welder(S, 11.4, 7.75, 11.0, 7.5, 1.6, int(PH * 64.0))
	SS._room_walk(S, Vector2(9.2, 8.2), Vector2(13.2, 8.2), 0.2, ST.HIVIS, "panel")
	# entry lobby: walls up, the badge gates and the air shower still in their crates
	bx(pt, LOBBY[0], GOWN[1], LOBBY[2], LOBBY[3], 0.0, 0.02, Color8(150, 156, 160))
	wallx(pt, LOBBY[2], LOBBY[0], GOWN[1], [], 0.0)
	wally(pt, LOBBY[1], LOBBY[2], LOBBY[3], [[1.8, 2.8]], 2.6)
	wallx(pt, GOWN[3], GOWN[0], GOWN[1], [[7.4, 8.1]], 2.6)
	ST.crate_b(pt, 5.4, 2.0, 0.6, 0.5, 1.1, 2)
	ST.wrapped_crate(pt, 7.3, 8.2, 3.8, 4.7, 2.2, 7)
	fig(S, ST.FITTER, 6.3, 3.4, 2, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	# compute room: raised floor laid by half, racks wrapped, cable pulled in
	bx(pt, COMP[0], COMP[1], COMP[2], COMP[3], 0.0, 0.02, Color8(104, 108, 112))
	for x in range(10, 14):
		for y in range(9, 13):
			if y < 11 or x < 12 and y < 12:
				bx(pt, x + 0.03, x + 0.97, y + 0.03, y + 0.97, 0.02, 0.22, Color8(168, 172, 176))
	wallx(pt, COMP[2], COMP[0], COMP[1], [[11.6, 12.5]], 2.6)
	for i in 3:
		ST.wrapped_crate(pt, 10.4 + 1.2 * i, 11.1 + 1.2 * i, 9.5, 10.1, 2.2, 10 + i)
	ST.cable_drum(pt, 13.2, 12.2, 0.7, Color8(24, 40, 88))
	SS._room_walk(S, Vector2(12.6, 11.6), Vector2(10.6, 12.5), 0.55, ST.FITTER, "cable")
	# dispatch: racks up, empty; autoclave on its skid before its place
	ST.rack_part(pt, DISP[0] + 0.2, DISP[1] - 0.2, 8.7, 9.2, 3.0, 3, 0, 5)
	ST.wrapped_crate(pt, 13.2, 14.4, 0.5, 1.2, 2.0, 15)
	fig(S, ST.HIVIS, 12.7, 1.2, 0, "act_0" if int(PH * 16.0) % 6 < 3 else "idle")
	ST.cone_b(pt, 9.3, 5.0)


# ================================================================== the back rooms in the fit-out
## Containment suite: floors laid, partitions up, gloveboxes, tanks and filter houses wrapped or on skids.
static func _suite_fit(S: Array, pt: Dictionary) -> void:
	for c in [[8.0, 9.5], [13.0, 16.0]]:
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
		wally(pt, c[1], -3.0, -1.0, [], 0.0)
	bx(pt, 8.0, 13.0, -5.0, -3.0, -0.02, 0.0, CLEANF)
	bx(pt, 8.0, 16.0, -10.0, -5.0, -0.02, 0.0, Color8(176, 186, 196))
	bx(pt, 16.0, 19.0, -10.0, -3.0, -0.02, 0.0, Color8(100, 104, 100))
	bx(pt, 13.0, 16.0, -5.0, -3.0, -0.02, 0.0, Color8(120, 126, 128))
	ST.rock_wall(pt, "y", NROOM[2] + 0.05, NROOM[0], NROOM[1], 0.0, WHM, 31, ST.SHOT, 0.05)      # sprayed rock, not yet panelled
	ST.rock_wall(pt, "x", NROOM[0] + 0.02, NROOM[2], NROOM[3], 0.0, WHM, 32, ST.SHOT, 0.05)
	wallx(pt, -5.0, 8.0, 13.0, [[12.2, 12.8]], 2.6)
	for x in [9.5, 10.5, 12.0]:
		wally(pt, x, -5.0, -3.0, [[-4.3, -3.7]], 2.6)
	wally(pt, 13.0, -5.0, -3.0, [], 2.6)
	bx(pt, 15.97, 16.03, -10.0, -3.0, 0.0, 0.12, STEEL_L)      # the suite's east wall: rail and studs, half of its panels on
	for i in 8:
		bx(pt, 15.97, 16.03, -9.95 + i, -9.9 + i, 0.0, 2.8, STEEL_L)
	bx(pt, 15.98, 16.02, -10.0, -7.0, 0.1, 2.7, WALLC)
	for i in 3:      # glovebox lines: benches stand, the boxes are still wrapped on two of them
		var x := 9.0 + 2.2 * i
		bx(pt, x, x + 1.6, -8.6, -8.0, 0.0, 0.8, STEEL_L)
		if i == 0:
			bx(pt, x, x + 1.6, -8.6, -8.0, 0.8, 1.7, Color8(130, 170, 190))
		else:
			ST.wrapped_crate(pt, x + 0.1, x + 1.5, -8.55, -8.05, 1.6, 20 + i)
	for i in 4:      # air hose rail
		rod(pt, Vector3(8.4 + 2.2 * i, -6.4, 0.0), Vector3(8.4 + 2.2 * i, -6.4, 3.2), 0.06, STEEL_L)
	rod(pt, Vector3(8.4, -6.4, 3.2), Vector3(15.0, -6.4, 3.2), 0.07, HOSE)
	for i in 2:      # effluent tanks, one set, one on its skid
		cz(pt, 17.0 + 1.2 * i, -4.2, 0.1 + 0.2 * i, 2.4 + 0.2 * i, 1.7, Color8(176, 182, 184), 14)
	ST.wrapped_crate(pt, 16.6, 18.4, -9.4, -8.4, 2.6, 25)      # filter house
	ST.scaffold2(pt, 16.5, 18.6, -7.6, -6.9, 4.4)
	ST.welder(S, 17.8, -5.9, 17.4, -5.2, 1.6, int(PH * 64.0))
	SS._tower(S, pt, 12.2, -7.0, 0.3)
	SS._room_walk(S, Vector2(8.8, -5.7), Vector2(14.6, -5.7), 0.1, ST.FITTER, "suite")
	fig(S, ST.HIVIS, 14.4, -3.9, 4, "act_0" if int(PH * 16.0) % 6 < 3 else "idle")
	ST.cable_drum(pt, 15.2, -3.6, 0.6, Color8(200, 90, 40))
	SS._corr_walk(S, "n", 8.7, 0.4)


## Test cell: thick walls cast to half height, the turntable's ring in the floor, the robot arm in its crate, the window frame empty.
static func _cell_fit(S: Array, pt: Dictionary) -> void:
	bx(pt, -3.0, -1.0, 7.4, 9.6, -0.02, 0.0, Color8(150, 156, 160))
	ST.rock_wall(pt, "x", WROOM[0] + 0.02, WROOM[2], WROOM[3], 0.0, WHM, 33, ST.SHOT, 0.05)
	ST.rock_wall(pt, "y", WROOM[2] + 0.02, WROOM[0], WROOM[1], 0.0, WHM, 34, ST.SHOT, 0.05)
	bx(pt, -8.0, -3.0, 6.0, 11.0, -0.02, 0.0, Color8(96, 100, 106))
	bx(pt, -8.0, -3.0, 11.0, 13.0, -0.02, 0.0, Color8(110, 104, 92))
	var con := Color8(150, 154, 150)
	bx(pt, -8.0, -3.0, 10.94, 11.06, 0.0, 1.0, con)      # window wall: sill cast, posts up, no glass yet
	for i in 6:
		bx(pt, -8.0 + i - 0.02, -7.94 + i, 10.95, 11.05, 1.0, 2.6, STEEL_L)
	for q in [[6.0, 7.4], [9.6, 11.0]]:
		bx(pt, -3.06, -2.94, q[0], q[1], 0.0, 1.7, con)
		for i in 5:      # starter bars stick out of the pour
			rod(pt, Vector3(-3.0, q[0] + 0.15 + 0.26 * i, 1.7), Vector3(-3.0, q[0] + 0.15 + 0.26 * i, 2.3), 0.04, ST.OXIDE)
	cz(pt, -5.5, 8.5, 0.0, 0.06, 2.0, STEEL_D, 18)
	cz(pt, -5.5, 8.5, 0.06, 0.1, 1.5, Color8(40, 44, 48), 18)
	ST.wrapped_crate(pt, -7.6, -6.8, 6.5, 7.3, 2.2, 31)
	ST.wrapped_crate(pt, -4.2, -3.5, 10.0, 10.6, 1.6, 32)
	ST.crate_b(pt, -7.3, 12.0, 0.8, 0.6, 1.0, 3)
	SS._tower(S, pt, -6.6, 10.2, 0.6)
	ST.welder(S, -4.2, 7.2, -4.7, 7.8, 0.4, int(PH * 64.0 + 9.0))
	SS._cable_pull(S, pt, "w", 8.0, 0.25)
	SS._room_walk(S, Vector2(-7.2, 11.6), Vector2(-3.8, 11.6), 0.7, ST.HIVIS, "ctrl")
