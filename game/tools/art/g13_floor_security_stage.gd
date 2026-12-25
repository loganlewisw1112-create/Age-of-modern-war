extends "res://tools/art/g13_floor_security_rooms.gd"
## G13 FLR-04: SECURITY + COMMAND, the DIG and FIT-OUT stages (hall and back rooms), generated from the approved security generators so walls, gates, rooms and
## equipment spots are the finished floor's. ART DIRECTOR PASS 2026-12-25, OWNER REVIEW PENDING (exporter STAGE_AD_PASS). Finished rooms are drawn by the approved functions without their
## people (_empty); a stage adds only what is under way and leaves out what is not built yet.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security_stage --stage=dig|fit --view=hall|rooms --frames=0-127 --out=<abs dir>
## The mucking chain is the accepted Storage stage's (g13_floor_storage_stage.gd), moved 3 tiles east onto this floor's gate at tiles 13-14 (K.shifted).
## DIG: the small security post works on; the filter plant's room is dug and half sprayed, its last heap loaded; the escape shaft's room is at three quarters.
## FIT: hall offline; blast tunnel, decontamination, cells, armory and ready room finished; the lock's inner door slab is lowered into its slot; the sally port's
## gate leaf is welded on trestles; command post and comms room on their raised floor, screens and racks part-installed.
## Photographs and what was taken from each: docs/g13/stages/RESEARCH.md, "Security + command".
const SS = preload("res://tools/art/g13_floor_storage_stage.gd")
const ST = preload("res://tools/art/g13_stage_storage.gd")
const SW = preload("res://tools/art/g13_stage_workshop.gd")
const WS = preload("res://tools/art/g13_floor_workshop_stage.gd")   # its crate carrier (B-151: a crate that never reads as a hat)
const DX := 3.0   # this floor's working gate (13-14) less the Storage chain's (10-11)
const HEADS := {"cbrn": {"g": [13.0, 14.0], "v": [11.5, 15.0]}, "esc": {"g": [16.0, 17.0], "v": [16.0, 19.5]}}
const U1 := 6.0   # both rooms end 6 tiles out from the hall wall
const PROG := {"cbrn": [1.0, 0.5], "esc": [0.75, 0.2]}   # driven fraction, sprayed fraction of the driven length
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


static func _sync() -> void:
	SS.STG = "dig2" if is_dig() else "fit1"
	SS.VIEW = VIEW


static func is_dig() -> bool:
	return STG == "dig"


static func nf() -> int:
	return 128 if is_dig() else 64


static func spec() -> Dictionary:
	_args()
	var s: Dictionary = (S0 if VIEW == "hall" else load("res://tools/art/g13_floor_security_rooms.gd")).spec()
	STATE = "shutdown"
	s.file = "floor_security_%s_%s" % [STG, VIEW]
	s.name = "SECURITY + COMMAND - %s - %s" % [("DIG" if is_dig() else "FIT-OUT"), ("HALL" if VIEW == "hall" else "BACK ROOMS")]
	s.frames = nf()
	s.key = 64 if is_dig() else 32
	if is_dig():
		s.paint = []
	s.hall = _stage_hall
	s.tubes = _tubes()
	s.sub = "ART DIRECTOR PASS - OWNER REVIEW PENDING - " + ("THE SMALL SECURITY POST WORKS ON WHILE CREWS DRIVE THE TWO BACK ROOMS THROUGH THEIR GATES" if is_dig()
		else "HALL OFFLINE: THE LOCK'S INNER DOOR GOES IN, COMMAND POST AND COMMS ON THEIR RAISED FLOOR")
	s.closeups = []
	s.strip = []
	return s


# ================================================================== tubes
static func _tubes() -> Array:
	var t: Array = []
	if VIEW == "hall":
		for key in HEADS:
			var g: Array = HEADS[key].g
			var d := {"kind": "room", "axis": "n", "rect": [g[0], g[1], -3.0, -1.0], "gate": [int(g[0]), int(g[1])], "hd": 4.0,
				"wall": ST.ROCKS[0] if is_dig() else Color8(70, 74, 72), "build": (_peek if is_dig() else _peek_fit).bind(key)}
			if is_dig() and key == "cbrn":
				d["cross"] = _cross
			t.append(d)
		return t
	t = [{"kind": "room", "axis": "n", "rect": [16.0, 17.0, -3.0, -1.0], "gate": [16, 17], "hd": 4.0, "build": _noop if is_dig() else _cor},
		{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [13, 14], "deep": false, "build": _north_stage}]
	if is_dig():
		t[1]["cross"] = _cross
	return t


static func _noop(_S: Array, _t: Dictionary) -> void:
	pass


static func _cross(S: Array) -> void:
	shifted(DX, SS._lhd_cycle.bind(S))


# ================================================================== headings
## One drive north (corridor to y -3, then the room) at progress q, as the Storage and Workshop headings.
static func _heading(pt: Dictionary, key: String, seed: int) -> void:
	var g: Array = HEADS[key].g
	var v: Array = HEADS[key].v
	var q: float = PROG[key][0]
	var uf := 1.0 + q * (U1 - 1.0)
	var ul := 1.0 + float(PROG[key][1]) * (uf - 1.0)
	SS._ub(pt, "n", 1.0, 3.0, g[0], g[1], -0.03, 0.03, SS.MUCKF)
	SS._ub(pt, "n", 3.0, uf, v[0], v[1], -0.03, 0.03, SS.MUCKF)
	if uf < U1:
		SS._ub(pt, "n", uf, U1, v[0], v[1], 0.0, 2.6, ST.ROCKS[2])
		SS._mass(pt, "n", uf, U1, v[0], v[1], seed)
		SS._side(pt, "n", v[1], uf, U1, 0.0, 3.3, seed + 3, ST.ROCKS, 0.14)
	SS._wall(pt, "n", g[0], 1.0, 3.0, ul, seed)
	SS._side(pt, "n", g[1] + 0.62, 1.0, 3.0, 0.0, 0.6, seed + 9, ST.ROCKS, 0.1)
	SS._wall(pt, "n", v[0], 3.0, uf, ul, seed + 1)
	SS._side(pt, "n", v[1] + 0.5, 3.0, uf, 0.0, 0.6, seed + 11, ST.ROCKS, 0.1)
	for st in [[v[0], g[0]], [g[1], v[1]]]:
		if float(st[1]) - float(st[0]) > 0.01:
			if ul >= 3.0:
				SS._shot_end(pt, "n", 3.0, st[0], st[1], 0.0, 3.8, seed + 2)
			else:
				SS._end(pt, "n", 3.0, st[0], st[1], 0.0, 3.8, seed + 2, ST.FRESH, 0.05)
	if q < 1.0:
		SS._end(pt, "n", uf, v[0], v[1], 0.0, 3.6, seed + 4, ST.FRESH, 0.2)
		SS._face_detail(pt, "n", uf, v[0], v[1], q, seed)
	for u in [1.4, 1.9, 2.4, 2.9]:   # steel sets in the corridor, two tiles ahead of the sprayed lining at most
		if u < ul + 1.0:
			SS._sset(pt, "n", u, g[0], g[1])


static func _peek(S: Array, _t: Dictionary, key: String) -> void:
	_heading(M.part(S, 1), key, 60)


static func _peek_fit(S: Array, _t: Dictionary, key: String) -> void:
	var pt := M.part(S, 0)
	var g: Array = HEADS[key].g
	bx(pt, g[0], g[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
	ST.crate_b(pt, g[0] + 0.25, -2.6, 0.5, 0.5, 0.6, 1)


static func _north_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, NCUT[0], NCUT[1], NCUT[2], NCUT[3], -0.03, -0.01, ROCKF)
	if not is_dig():
		_north_fit(S, pt)
		return
	ST.rock_wall(pt, "y", NCUT[2] + 0.45, NCUT[0], NCUT[1], 0.0, WHM, 31, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "x", NCUT[0] + 0.3, NCUT[2], NCUT[3], 0.0, WHM, 32, ST.ROCKS, 0.1)
	_heading(pt, "cbrn", 40)
	_heading(pt, "esc", 50)
	# the filter plant's last heap on the loader's lane (x 13.5), a scaler bars its toe down, a spray crew lines the west side
	ST.muck_pile(pt, 13.6, -5.5, 0.85, 0.5, 1.3, 8, 18)
	SS._toe_rocks(pt, Vector2(13.5, -5.45), Vector2(0.0, 1.0))
	fig(S, ST.HAT, 12.35, -5.3, 2, "act_0")
	fig(S, ST.FITTER, 14.55, -3.55, 4, "idle")
	# the escape shaft's room: the jumbo drills the face from the corridor's line
	var uf := 1.0 + float(PROG.esc[0]) * (U1 - 1.0)
	ST.drill_marks(pt, "y", -uf, HEADS.esc.v[0], HEADS.esc.v[1], 0.0, 3.6)
	ST.jumbo(S, 16.55, -uf + 1.65, -PI / 2.0, 0.15, fposmod(PH * 2.0, 1.0), 0.0)
	ST.crew(S, ST.HIVIS, 17.6, -3.6, 6, fposmod(PH * 2.0, 1.0) < 0.5)


# ================================================================== the hall
static func _stage_hall(S: Array) -> void:
	_sync()
	if is_dig():
		_hall_dig(S)
	else:
		_hall_fit(S)
	wall_services(S, [[13, 14], [16, 17]], [], false)


## Clear of the moved muck chain's lanes.
static func _free(x: float, y: float) -> bool:
	return not SS._in_lane(Vector2(x - DX, y))


static func _hall_dig(S: Array) -> void:
	var pt := M.part(S, 1)
	for r in [SALLY, BAYS, READY, ARMORY, LOCK, DECON, CSC, REST, COMMS, CP]:   # survey: the finished rooms sprayed on the slab, a stake at two corners
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[0], r[3], r[1], r[3]], [r[0], r[2], r[0], r[3]]]:
			ln(pt, Vector3(e[0], e[1], 0.015), Vector3(e[2], e[3], 0.015), Color8(232, 110, 40), Vector3(0, 0, 1))
		for c in [[r[0] + 0.1, r[2] + 0.1], [r[1] - 0.1, r[3] - 0.1]]:
			if _free(c[0], c[1]):
				bx(pt, c[0] - 0.012, c[0] + 0.012, c[1] - 0.012, c[1] + 0.012, 0.0, 0.5, Color8(240, 230, 200))
				bx(pt, c[0], c[0] + 0.07, c[1] - 0.01, c[1] + 0.01, 0.35, 0.5, ST.CONE)
	_small_post(S, pt)
	var tm: Array = []
	for q in SS._lhd_route().p1:
		if (q as Vector2).y > 0.2:
			tm.append((q as Vector2) + Vector2(DX, 0.0))
	if tm.size() > 1:
		ST.tyre_marks(pt, tm)
	ST.tyre_marks(pt, SS._handler_path().map(func(p): return p + Vector2(DX, 0.0)), 0.1)
	shifted(DX, SS._handler.bind(S, []))
	_belt(S, pt)
	ST.compressor(pt, 19.2, 1.7)
	for gx in [13.5, 16.5]:
		ST.gate_works(pt, gx, 0.4, "n", Vector2(19.2, 1.7))
		ST.duct_fan(pt, gx - 1.2, 0.6, 0.5, 10.0)
		ST.duct(pt, Vector3(gx - 1.08, 0.6, 1.5), Vector3(gx - 1.08, 0.6, 3.6), 0.3)
		ST.duct(pt, Vector3(gx - 1.08, 0.6, 3.6), Vector3(gx - 0.48, 0.6, 3.6), 0.3)
		ST.duct(pt, Vector3(gx - 0.48, 0.6, 3.6), Vector3(gx - 0.48, -0.3, 3.6), 0.3)
	fig(S, ST.HIVIS, 11.6, 3.8, 0, "act_0")
	fig(S, ST.HAT, 15.3, 3.95, 0, "idle")
	SW.dunnage(pt, 6.3, 7.5, [11.6, 11.8, 12.0], 0.12)   # lining stock: steel sets, mesh sheets
	for k in 4:
		var y0 := 11.58 + k * 0.11
		bx(pt, 6.3, 7.5, y0, y0 + 0.08, 0.12, 0.15, ST.OXIDE)
		bx(pt, 6.3, 7.5, y0 + 0.03, y0 + 0.05, 0.15, 0.29, ST.OXIDE.darkened(0.2))
		bx(pt, 6.3, 7.5, y0, y0 + 0.08, 0.29, 0.32, ST.OXIDE)
	ST.cabin(pt, 17.0, 19.2, 12.85, 13.55)


## The muck's way from the hopper to the main lift: a low belt out of the hopper's pit, its head over a skip on the landing side.
static func _belt(S: Array, pt: Dictionary) -> void:
	var y := 2.55
	for s in 6:
		var x0 := 7.6 - s * 0.36
		var z0 := 0.12 + s * 0.24
		beam(pt, Vector3(x0, y - 0.13, z0), Vector3(x0 - 0.36, y - 0.13, z0 + 0.24), 0.05, 0.12, Color8(214, 168, 58))
		beam(pt, Vector3(x0, y + 0.13, z0), Vector3(x0 - 0.36, y + 0.13, z0 + 0.24), 0.05, 0.12, Color8(214, 168, 58))
		pg(pt, [Vector3(x0, y - 0.11, z0 + 0.08), Vector3(x0, y + 0.11, z0 + 0.08), Vector3(x0 - 0.36, y + 0.11, z0 + 0.32), Vector3(x0 - 0.36, y - 0.11, z0 + 0.32)], Color8(38, 38, 36))
	for lx in [6.6, 5.7]:
		var lz: float = 0.12 + (7.6 - lx) / 0.36 * 0.24
		for sy in [-0.14, 0.14]:
			rod(pt, Vector3(lx, y + sy, 0.0), Vector3(lx, y + sy, lz), 0.05, STEEL_D)
	for k in 8:   # broken rock riding up, one belt length a quarter of the loop
		var u := fposmod(PH * 4.0 + k / 8.0, 1.0)
		var bx0 := 7.55 - 2.1 * u
		bx(pt, bx0 - 0.04, bx0 + 0.04, y - 0.05 + 0.04 * (k % 2), y + 0.03 + 0.04 * (k % 2), 0.22 + 1.4 * u, 0.42 + 1.4 * u, ST.ROCKS[k % 5].lightened(0.08))
	ST.muck_skip(pt, 4.95, 5.4, 2.25, 2.85, 0.7)
	fig(S, ST.HAT, 5.9, 3.5, 6, "idle")


## The small (G12) security room stays on duty in the south of the hall: its desk, monitors and two racks, a guard at each.
static func _small_post(S: Array, pt: Dictionary) -> void:
	bx(pt, 8.0, 8.9, 7.9, 8.15, 0.0, 0.85, C_DESK)
	for k in 3:
		bx(pt, 8.08 + k * 0.28, 8.3 + k * 0.28, 7.93, 7.97, 0.85, 1.3, Color8(36, 40, 46))
		pg(pt, [Vector3(8.1 + k * 0.28, 7.971, 0.9), Vector3(8.28 + k * 0.28, 7.971, 0.9), Vector3(8.28 + k * 0.28, 7.971, 1.26), Vector3(8.1 + k * 0.28, 7.971, 1.26)], Color8(80, 130, 140), Vector3(0, 1, 0))
	bx(pt, 12.3, 13.7, 7.35, 7.45, 0.6, 2.4, Color8(30, 34, 38))
	for gx in 4:
		for gz in 2:
			var on := int(PH * 4.0 + gx + gz * 2) % 3
			pg(pt, [Vector3(12.34 + gx * 0.34, 7.451, 0.7 + gz * 0.85), Vector3(12.64 + gx * 0.34, 7.451, 0.7 + gz * 0.85), Vector3(12.64 + gx * 0.34, 7.451, 1.45 + gz * 0.85),
				Vector3(12.34 + gx * 0.34, 7.451, 1.45 + gz * 0.85)], [Color8(80, 100, 96), Color8(96, 120, 130), Color8(110, 104, 90)][on], Vector3(0, 1, 0))
	for lx in [12.4, 13.6]:
		rod(pt, Vector3(lx, 7.4, 0.0), Vector3(lx, 7.4, 0.6), 0.05, STEEL_D)
	for rx in [16.8, 18.0]:
		bx(pt, rx, rx + 0.5, 7.35, 7.7, 0.0, 2.0, Color8(40, 44, 48))
		for k in 6:
			lamp(pt, rx + 0.08 + 0.07 * k, 7.71, 1.2 + 0.25 * (k % 3), true, (k + int(PH * 16.0)) % 4 != 0)
	fig(S, GUARD_SEC, 8.45, 8.4, 6, "act_0" if int(PH * 32.0) % 6 < 2 else "idle")
	fig(S, GUARD_SEC, 12.9, 8.1, 6, "idle")
	fig(S, GUARD_SEC, 4.0, 11.6, 0, "idle")   # the stairs' guard


# ------------------------------------------------------------------ fit-out hall
## An approved room without the people in it (a person is a sprite part).
static func _empty(S: Array, f: Callable) -> void:
	var tmp: Array = []
	f.call(tmp)
	for p in tmp:
		if not p.has("draw"):
			S.append(p)


static func _hall_fit(S: Array) -> void:
	var pt := M.part(S, 1)
	for f in [tunnel, holding, vestibule, decon, armory, ready_room, aid_post, gatehouse]:
		_empty(S, f)
	_empty(S, sangar.bind(P2, "n", Vector2(3.5, 10.5), Vector2(6.2, 4.2), false))
	for r in [SPINE_A, SPINE_B, LINK]:
		floor_of(pt, r, Color8(150, 156, 160))
	_lock_fit(S, pt)
	_sally_fit(S, pt)
	_command_fit(S, pt)
	_comms_fit(S, pt)
	# security control: floor, walls, the video wall's frame with its first two columns of screens, the desk still sheeted
	floor_of(pt, [11.15, CSC[1], 8.0, CSC[3]], Color8(96, 100, 108))
	wallxh(pt, 10.0, CSC[0], CSC[1], [[13.2, 13.8]])
	wally(pt, CSC[1], 7.5, 10.0)
	_screens(pt, 11.3, 12.75, 8.02, 0.8, 2.8, 4, 3, 2)
	ST.tarp(pt, 11.5, 13.4, 8.6, 8.95, 0.0, 0.9)
	# guard rest and guard mount: floors and walls, lockers and bunks in their packing
	floor_of(pt, REST, Color8(110, 104, 96))
	wallxh(pt, 10.0, REST[0], REST[1], [[15.4, 16.0]])
	wally(pt, REST[1], 7.5, 10.0, [[8.4, 9.2]])
	ST.wrapped_crate(pt, 14.3, 15.1, 7.7, 8.1, 1.9, 2)
	ST.wrapped_crate(pt, 16.4, 17.2, 7.8, 8.3, 0.9, 4)
	floor_of(pt, MOUNT, Color8(104, 108, 100))
	wally(pt, MOUNT[0], MOUNT[2], MOUNT[3], [[5.5, 6.3]])
	wallxh(pt, MOUNT[3], MOUNT[0], MOUNT[1])
	# vehicle bays: slab, one charging post up, the other in its crate; stores stand here while the floor is fitted out
	floor_of(pt, BAYS, Color8(110, 108, 100))
	bx(pt, 12.35, 12.65, 0.08, 0.3, 0.0, 1.7, Color8(60, 70, 80))
	ST.crate_b(pt, 14.5, 0.5, 0.35, 0.35, 0.9, 1)
	ST.cable_drum(pt, 12.4, 2.6, 0.5, Color8(24, 40, 88))
	ST.crate_b(pt, 14.8, 2.6, 0.5, 0.4, 0.6, 2)
	# the overwatch tower: legs and deck up, a scaffold round its front, the parapet blocks on the floor
	for c in [[P3[0] + 0.05, P3[2] + 0.05], [P3[1] - 0.05, P3[2] + 0.05], [P3[0] + 0.05, P3[3] - 0.05], [P3[1] - 0.05, P3[3] - 0.05]]:
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 2.4), 0.12, STEEL_D)
	bx(pt, P3[0], P3[1], P3[2], P3[3], 2.4, 2.55, Color8(110, 112, 110))
	ST.scaffold2(pt, 1.6, 2.2, 6.0, 7.5, 3.6)
	# P1, the sangar on the lift door: front wall cast, its sandbags on a pallet beside it
	bx(pt, P1[0], P1[1], P1[2] + 0.02, P1[2] + 0.1, 0.0, 1.3, C_SAND)
	SW.dunnage(pt, 6.7, 7.4, [5.0, 5.3], 0.1)
	for k in 4:
		bx(pt, 6.72, 7.38, 4.95, 5.35, 0.1 + 0.2 * k, 0.28 + 0.2 * k, C_SAND.darkened(0.06 * (k % 2)))
	_movers(S)


## The blast lock: north wall, jambs and door slots cast, the outer door in and shut, the inner door's slab lowered into its slot from a gantry on the finished floor.
static func _lock_fit(S: Array, pt: Dictionary) -> void:
	floor_of(pt, LOCK, Color8(120, 118, 110))
	bx(pt, LOCK[0], LOCK[1], 4.375, 4.5, 0.0, 4.0, C_CONC)
	bx(pt, OUTER_X + 0.25, INNER_X - 0.05, 6.5, 6.625, 0.0, 1.1, C_CONC)
	for x0 in [OUTER_X, INNER_X]:
		bx(pt, x0, x0 + 0.2, 4.5, DOOR_Y0, 0.0, 4.0, C_CONC)
		bx(pt, x0 - 0.05, x0 - 0.02, DOOR_Y0 + 1.5, 8.0, 0.0, 1.1, C_CONC)
		bx(pt, x0 + 0.22, x0 + 0.25, DOOR_Y0 + 1.5, 8.0, 0.0, 1.1, C_CONC)
	_slab(pt, OUTER_X, 0.0)
	var t := PH * float(nf())
	var z := 0.05 + 2.2 * (SS._tram(t, 34.0, 60.0) + 1.0 - SS._tram(t, 4.0, 30.0))
	var ym := DOOR_Y0 + 0.75
	_slab(pt, INNER_X, z)
	gantry(pt, INNER_X + 0.1, 4.05, 8.35, 7.2, ym, z + 3.9)
	for sy in [-0.55, 0.55]:   # two sling legs to the lugs on the slab's top edge
		ln(pt, Vector3(INNER_X + 0.1, ym, z + 3.9), Vector3(INNER_X + 0.1, ym + sy, z + 3.0), Color8(30, 30, 30))
	fig(S, ST.HAT, INNER_X - 0.6, 5.5, 0, "act_0" if t > 4.0 and t < 60.0 else "idle")
	fig(S, ST.HIVIS, 13.55, 5.0, 4, "idle")


## One door slab, 6 x 3 m, as the approved lock draws it (hazard edge, three bolts), standing z above the floor.
static func _slab(pt: Dictionary, x0: float, z: float) -> void:
	bx(pt, x0 + 0.01, x0 + 0.19, DOOR_Y0, DOOR_Y0 + 1.5, z, z + 3.0, Color8(120, 126, 130))
	haz(pt, Vector3(x0 + 0.191, DOOR_Y0 + 0.05, z + 2.8), Vector3(x0 + 0.191, DOOR_Y0 + 1.45, z + 2.8), 6, Vector3(1, 0, 0))
	for hy in [0.4, 0.75, 1.1]:
		cz(pt, x0 + 0.2, DOOR_Y0 + hy, z + 1.5, z + 1.65, 0.12, Color8(200, 200, 196), 8)


## The sally port: slab and south wall, the two gates' posts; the first leaf lies on trestles, its bars welded on.
static func _sally_fit(S: Array, pt: Dictionary) -> void:
	floor_of(pt, [SALLY[0], SALLY[1], SALLY[2], 3.87], Color8(118, 118, 112))
	bx(pt, SALLY[0], SALLY[1], 3.87, 4.0, 0.0, 1.1, C_CONC)
	for gx in [SALLY[0], SALLY[1]]:
		for gy in [0.15, 3.7]:
			bx(pt, gx - 0.06, gx + 0.06, gy - 0.06, gy + 0.06, 0.0, 4.6, STEEL_D)
			haz(pt, Vector3(gx - 0.061, gy, 0.1), Vector3(gx - 0.061, gy, 1.6), 5, Vector3(-1, 0, 0))
	for tx in [8.5, 9.5, 10.5]:   # trestles
		for ty in [1.55, 2.35]:
			rod(pt, Vector3(tx, ty, 0.0), Vector3(tx, ty, 0.75), 0.05, STEEL_D)
		bx(pt, tx - 0.03, tx + 0.03, 1.5, 2.4, 0.75, 0.85, STEEL_D)
	for y in [1.5, 1.94, 2.36]:
		bx(pt, 8.2, 10.8, y, y + 0.06, 0.85, 0.97, Color8(110, 116, 120))
	for k in 14:
		var x := 8.2 + k * 0.2
		if k < 9 or k == 13:   # the last bars are still to be laid
			bx(pt, x, x + 0.05, 1.5, 2.42, 0.97, 1.03, Color8(134, 140, 144))
	ST.welder(S, 9.9, 2.75, 9.85, 2.38, 1.0, int(PH * 64.0))


## A screen wall's frame, its first `done` columns of screens in.
static func _screens(pt: Dictionary, x0: float, x1: float, y: float, z0: float, z1: float, cols: int, rows: int, done: int) -> void:
	var cw := (x1 - x0) / float(cols)
	var rh := (z1 - z0) / float(rows)
	for c in cols + 1:
		bx(pt, x0 + c * cw - 0.02, x0 + c * cw + 0.02, y, y + 0.06, 0.0, z1, Color8(90, 96, 102))
	for r in rows + 1:
		bx(pt, x0, x1, y, y + 0.06, z0 + r * rh - 0.04, z0 + r * rh + 0.04, Color8(90, 96, 102))
	for c in done:
		for r in rows:
			bx(pt, x0 + c * cw + 0.03, x0 + (c + 1) * cw - 0.03, y + 0.06, y + 0.1, z0 + r * rh + 0.06, z0 + (r + 1) * rh - 0.06, Color8(26, 32, 38))


## The command post: its raised floor laid from the west, pedestals and cables open in the east; the screen wall three columns in; the first consoles set.
static func _command_fit(S: Array, pt: Dictionary) -> void:
	floor_of(pt, CP, Color8(84, 84, 80))
	wallxh(pt, CP[2], CP[0], CP[1], [[13.8, 14.6]])
	for ix in 7:   # laid tiles with their joints
		for iy in 5:
			var x := 13.6 + ix * 0.5
			var y := 11.3 + iy * 0.5
			bx(pt, x + 0.01, x + 0.49, y + 0.01, y + 0.49, 0.0, 0.3, Color8(112, 118, 126) if (ix + iy) % 2 == 0 else Color8(104, 110, 118))
	for ix in 6:   # pedestals still open
		for iy in 6:
			var px := 17.3 + ix * 0.5
			var py := 11.35 + iy * 0.5
			rod(pt, Vector3(px, py, 0.0), Vector3(px, py, 0.28), 0.04, STEEL_L)
	for k in 4:   # the cable runs under the floor to the consoles
		var col: Color = [Color8(30, 30, 30), Color8(200, 110, 40), Color8(60, 120, 60), Color8(60, 90, 160)][k]
		ln(pt, Vector3(17.1, 12.1 + k * 0.06, 0.05), Vector3(19.8, 12.1 + k * 0.06, 0.05), col, Vector3(0, 0, 1))
	_screens(pt, 15.0, 19.6, 11.08, 0.6, 3.4, 5, 2, 3)
	for ox in [14.9, 15.7, 16.5]:   # three consoles on the laid floor, the last one's screen still off its stand
		bx(pt, ox - 0.35, ox + 0.35, 12.0, 12.25, 0.3, 1.1, Color8(70, 78, 88))
		if ox < 16.4:
			bx(pt, ox - 0.18, ox + 0.18, 12.02, 12.07, 1.1, 1.42, Color8(40, 44, 48))
	for k in 5:   # floor tiles waiting on a pallet
		bx(pt, 14.0, 14.5, 13.3, 13.8, 0.4 + k * 0.05, 0.44 + k * 0.05, Color8(112, 118, 126).darkened(0.08 * (k % 2)))
	ST.wrapped_crate(pt, 18.6, 19.4, 13.2, 13.7, 1.2, 3)
	ST.scaffold2(pt, 17.9, 19.4, 11.35, 11.75, 2.0)
	fig(S, ST.FITTER, 17.0, 12.7, 0, "act_0" if int(PH * 16.0) % 4 < 2 else "idle", 0.3)   # lays the next tile at the open edge
	fig(S, ST.HIVIS, 15.7, 12.6, 6, "act_0" if int(PH * 32.0) % 6 < 2 else "idle", 0.3)


## Comms: the first rack row in and lit for its test, the second as open frames; the tray over them half filled, a drum at the door.
static func _comms_fit(S: Array, pt: Dictionary) -> void:
	floor_of(pt, COMMS, Color8(104, 108, 112))
	wallxh(pt, COMMS[2], COMMS[0], COMMS[1], [[12.0, 12.6]])
	wally(pt, COMMS[1], COMMS[2], COMMS[3])
	bx(pt, 11.6, 13.3, 11.9, 12.2, 0.0, 2.2, Color8(40, 44, 48))
	for k in 9:
		lamp(pt, 11.7 + k * 0.18, 12.21, 1.2 + 0.3 * (k % 3), true, (k * 7 + int(PH * 16.0)) % 4 != 0)
	for k in 5:   # empty 19 inch frames
		for fy in [12.9, 13.17]:
			bx(pt, 11.6 + k * 0.42, 11.63 + k * 0.42, fy, fy + 0.03, 0.0, 2.2, Color8(120, 126, 132))
		if k < 4:
			for fz in [0.05, 1.1, 2.15]:
				bx(pt, 11.6 + k * 0.42, 12.05 + k * 0.42, 13.17, 13.2, fz, fz + 0.05, Color8(120, 126, 132))
	bx(pt, 11.5, 13.35, 12.45, 12.65, 2.5, 2.55, Color8(150, 156, 160))
	for px in [11.55, 13.3]:
		rod(pt, Vector3(px, 12.55, 0.0), Vector3(px, 12.55, 2.5), 0.04, STEEL_D)
	for k in 3:
		ln(pt, Vector3(11.5, 12.5 + k * 0.05, 2.57), Vector3(12.6, 12.5 + k * 0.05, 2.57), [Color8(30, 30, 30), Color8(200, 110, 40), Color8(60, 90, 160)][k], Vector3(0, 0, 1))
	ST.cable_drum(pt, 11.6, 13.5, 0.4, Color8(150, 90, 40))
	fig(S, ST.FITTER, 12.6, 13.5, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


## People and the forklift: it sets a crated scanner down in the screening hall and takes it up again (the Workshop stage's run, 7 tiles west); crates are carried
## along the two spines.
static func _movers(S: Array) -> void:
	var t := PH * float(nf())
	var x := 8.0 - 3.5 * (SS._tram(t, 4.0, 27.0, 0.12) - SS._tram(t, 44.0, 64.0, 0.12))
	x += 0.375 * (SS._tram(t, 30.0, 34.0, 0.5) - SS._tram(t, 37.0, 41.0, 0.5))
	var fz := 0.6 - 0.55 * (SS._tram(t, 27.0, 30.0, 0.5) - SS._tram(t, 41.0, 44.0, 0.5))
	var held := t < 30.0 or t >= 41.0
	SS._forklift(S, x, 8.6, PI, fz, false, false, "fit_forklift", "crate" if held else "")
	SS._fork_crate(S, x if held else 4.5, 8.6, PI, fz + 0.06 if held else 0.11)
	for q in [[Vector2(15.0, 4.0), Vector2(18.5, 4.0), 0.0, ST.FITTER], [Vector2(15.0, 10.5), Vector2(18.5, 10.5), 0.5, ST.HIVIS]]:
		WS._crate_walk(S, q[0], q[1], q[2], q[3], "spine")


# ------------------------------------------------------------------ fit-out rooms
static func _north_fit(S: Array, pt: Dictionary) -> void:
	for c in [[13.0, 14.0], [16.0, 17.0]]:
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
	# CBRN filter plant: intake and blast valve in; two canisters on the skid, the third on its trolley; the header duct in pieces with black rubber sleeves; one fan set,
	# the other in its crate
	var r: Array = CBRN
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(104, 108, 104))
	room_walls(pt, r, 13.0, 14.0)
	rod(pt, Vector3(11.85, -5.75, 3.4), Vector3(11.85, -5.75, 7.5), 0.2, Color8(150, 156, 160))
	bx(pt, 11.6, 12.15, -5.95, -5.5, 2.4, 3.4, Color8(90, 96, 100))
	rod(pt, Vector3(11.85, -5.75, 0.0), Vector3(11.85, -5.75, 2.4), 0.06, STEEL_D)
	bx(pt, 12.95, 14.45, -5.95, -5.3, 0.0, 0.2, Color8(80, 84, 86))
	for i in 2:
		_canister(pt, 13.2 + i * 0.5, -5.62, 0.2)
		cz(pt, 13.2 + i * 0.5, -5.62, 1.95, 2.2, 0.09, Color8(28, 28, 28), 8)   # rubber sleeve to the header
	bx(pt, 12.85, 13.95, -5.75, -5.5, 2.2, 2.45, Color8(150, 156, 160))
	bx(pt, 13.55, 14.05, -4.65, -4.3, 0.12, 0.2, Color8(200, 180, 60))
	for wx in [13.62, 13.98]:
		cz(pt, wx, -4.48, 0.0, 0.12, 0.07, Color8(40, 40, 40), 8)
	_canister(pt, 13.8, -4.48, 0.2)
	fan(pt, 14.3, 14.85, -5.05, -4.5, false)
	ST.crate_b(pt, 14.5, -3.8, 0.5, 0.5, 0.9, 1)
	for k in 3:   # spiral duct lengths on bearers
		rod(pt, Vector3(11.9, -4.3 + k * 0.22, 0.28), Vector3(13.0, -4.3 + k * 0.22, 0.28), 0.2, Color8(170, 176, 180))
	SW.dunnage(pt, 12.0, 12.9, [-4.35, -3.8], 0.08)
	fig(S, ST.FITTER, 13.35, -4.5, 0, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	fig(S, OPER, 13.4, -5.05, 6, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	# escape shaft: the collar cast, its ladder up to the first cage hoops, a scaffold beside it; the cable vault's trays up, two of four board panels set
	r = ESC
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(110, 108, 104))
	room_walls(pt, r, 16.0, 17.0)
	bx(pt, 16.1, 17.35, -5.97, -5.87, 0.0, 4.0, Color8(130, 126, 118))
	bx(pt, 16.1, 16.2, -5.87, -4.7, 0.0, 4.0, Color8(130, 126, 118))
	bx(pt, 17.25, 17.35, -5.87, -4.7, 0.0, 1.1, Color8(130, 126, 118))
	for side in [16.5, 16.9]:
		rod(pt, Vector3(side, -5.8, 0.0), Vector3(side, -5.8, 4.2), 0.03, STEEL_L)
	for st in 14:
		ln(pt, Vector3(16.5, -5.8, 0.3 * st), Vector3(16.9, -5.8, 0.3 * st), STEEL_L, Vector3(0, 1, 0))
	bx(pt, 17.0, 17.04, -4.6, -4.12, 0.0, 2.1, Color8(120, 126, 130))   # the armoured door leans at the shaft, not hung yet
	fig(S, ST.HAT, 16.7, -5.15, 6, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	bx(pt, 18.2, 18.6, -5.97, -5.9, 1.0, 3.2, Color8(90, 96, 100))
	for tz in [1.2, 1.8, 2.4]:
		bx(pt, 17.5, 18.6, -5.88, -5.6, tz, tz + 0.05, Color8(150, 156, 160))
	for c in 4:
		ln(pt, Vector3(17.55, -5.84 + c * 0.06, 1.28), Vector3(18.55, -5.84 + c * 0.06, 1.28), [Color8(30, 30, 30), Color8(200, 110, 40), Color8(60, 60, 60), Color8(60, 120, 60)][c])
	bx(pt, 17.5, 18.05, -4.3, -4.0, 0.0, 2.0, Color8(80, 88, 96))
	ST.wrapped_crate(pt, 18.15, 18.6, -4.3, -4.0, 1.9, 2)
	ST.cable_drum(pt, 17.55, -4.75, 0.4, Color8(24, 40, 88))
	SS._cable_pull(S, pt, "n", 16.5, 0.6)


## A gas filter canister (the approved unit's size and green) with its yellow handling band and two lifting lugs, as in the shelter photograph.
static func _canister(pt: Dictionary, x: float, y: float, z: float) -> void:
	cz(pt, x, y, z, z + 1.7, 0.2, Color8(70, 110, 80), 12)
	cz(pt, x, y, z + 1.15, z + 1.27, 0.205, Color8(226, 196, 50), 12)
	bx(pt, x - 0.03, x + 0.03, y + 0.05, y + 0.06, z + 0.7, z + 0.95, Color8(150, 156, 160))
