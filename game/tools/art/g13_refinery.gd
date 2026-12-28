extends "res://tools/art/g13_finds_vehicles.gd"
## G13 DISC-R1 / IND-01 - the Refinery module, 28 x 20 m (7 x 5 tiles), one storey. North row, left to right: tip hopper, jaw crusher, double
## screen, optical sorter, magnet drum. South row, right to left: two covered acid baths, wash and dryer, big bags. South-west corner: the
## sealed cell with a remote arm for finds of unknown nature. Sources and numbers: docs/g13/materials/MATERIALS.md.
## Slice 6 import (contract X9): the wing rules give the room one foot door towards the hall, in the middle tile of the south side (tile 3, 4) or of the
## east side (tile 6, 2). So the west roller door is left out in the game (INGAME), the filler and its pallets stand west of a free passage (x 3.05-4.05),
## and the pieces go over the east passage in a bucket elevator and a closed tube. Loop: 42 frames at 8 a second, no turning part repeats itself in a step.
const LOOP := 42
const TEAL := Color8(70, 132, 128)
const CREAM := Color8(206, 200, 176)


static func room(state := "work") -> Dictionary:
	KIND = "ore"
	return {"name": "refinery", "canvas": [760, 480], "org": [300, 110], "ground": _ground_ref, "hall": _ref, "machines": [], "sign": Vector2(3.6, 2.5),
		"lamps": [Vector2(1.5, 0.9), Vector2(3.6, 1.0), Vector2(5.8, 1.0), Vector2(5.6, 3.2), Vector2(3.6, 3.6), Vector2(1.3, 3.8)],
		"paint": rect_segs(0.1, 2.05, 6.95, 2.75, Color(0.95, 0.75, 0.2, 0.7), 0.4) + rect_segs(3.12, 2.75, 3.98, 4.95, Color(0.95, 0.75, 0.2, 0.7), 0.4)}


static func _ground_ref(img: Image) -> void:
	W = 7
	D = 5
	for y in range(-4, 9):
		for x in range(-4, 11):
			if x < 0 or y < 0:
				rock_tile(img, x, y, WH, 0.78, clampf(1.05 - 0.22 * maxi(-x, -y), 0.0, 1.0) * clampf((10 - x) / 3.0, 0.0, 1.0))
			elif x >= 7 or y >= 5:
				rock_tile(img, x, y, 0.0, 0.5, clampf(minf(10 - x, 8 - y) / 3.0, 0.0, 1.0))
	floor_tiles(img, 0, 7, 0, 5)
	back_walls(img, 0, 7, 0, 5)


static func belt_run(pt: Dictionary, a: Vector3, b: Vector3, wd: float, cols: Array, n: int, fast := 6.0) -> void:
	beam(pt, a, b, wd, 0.16, Color8(46, 46, 46))
	var d = (b - a)
	var sd = Vector3(-d.y, d.x, 0).normalized() * wd * 0.5 / 4.0
	for s in [-1.0, 1.0]:
		beam(pt, a + sd * s, b + sd * s, 0.1, 0.24, Color8(150, 154, 150))
	for i in 3:
		var p = a.lerp(b, (i + 0.5) / 3.0)
		if p.z > 0.5:
			rod(pt, Vector3(p.x, p.y, 0.0), Vector3(p.x, p.y, p.z - 0.1), 0.07, STEEL_D)
	if BSTAGE < 4 or WRECK or cols.is_empty():
		return
	for i in n:
		var p = a.lerp(b, fposmod((i + (PH * fast if moving() else 0.0)) / float(n), 1.0))
		bx(pt, p.x - 0.03, p.x + 0.03, p.y - 0.03, p.y + 0.03, p.z + 0.1, p.z + 0.3, cols[i % cols.size()])


static func _ref(S: Array) -> void:
	var pt = M.part(S, 1)
	var g = M.part(S, -0.5)
	if BSTAGE == 1:
		ST.rough_top(M.part(S, -1), 0.0, 7.0, 0.0, 5.0, -0.2, 0.08, 0.1, 12, ST.ROCKS)
		ST.rock_wall(M.part(S, 0), "y", 0.0, 0.0, 7.0, 0.0, 7.4, 71, ST.ROCKS)
		ST.rock_wall(M.part(S, 0), "x", 0.0, 0.0, 5.0, 0.0, 7.4, 72, ST.ROCKS)
		rock_corner(pt, ST.ROCKS, 7.4, 71, 72)
		ST.mound(pt, 5.6, 1.5, 0.9, 0.8, 1.8, 5, 0.0, 26)
		if INGAME:      # a foot wing: no vehicle gets in, the crew clears it by hand and with a small belt (contract X9)
			ST.mound(pt, 1.3, 3.5, 0.6, 0.5, 1.1, 9, 0.0, 18)
			ST.scaffold2(pt, 0.5, 1.5, 0.15, 0.8, 5.0)
			_man(S, 4.6, 2.3, -0.6)
			_man(S, 2.2, 3.5, PI)
			return
		ST.lhd(S, 4.0, 1.9, 0.0, -0.2, 0.0, 0.0, ST.ORANGE_M, 0)
		ejector(S, at(2.0, 3.6, 0.0), 0.0, 0.0, 0.7)
		return
	for p in [[0.35, 1.45, 0.3, 1.5], [1.6, 2.5, 0.35, 1.3], [2.75, 3.7, 0.35, 1.3], [4.0, 5.1, 0.35, 1.3], [5.4, 6.4, 0.35, 1.4], [5.5, 6.6, 3.2, 4.5], [4.08, 5.32, 3.3, 4.35], [2.3, 3.04, 3.1, 3.92]]:
		plinth(S, p[0], p[1], p[2], p[3], 0.2)
	if BSTAGE == 2:
		ST.scaffold2(pt, 5.6, 6.5, 0.2, 0.9, 5.0)
		ST.wrapped_crate(pt, 2.0, 2.7, 2.2, 2.7, 1.6, 3)
		ST.wrapped_crate(pt, 4.6, 5.2, 2.2, 2.7, 1.3, 4)
		_man(S, 3.1, 2.5, 0.0)
		_man(S, 5.45, 1.8, PI)
		_cell(S, false)
		return
	if not INGAME:
		_door(S)
	if WRECK:
		_ref_wreck(S)
		return
	var run = BSTAGE == 4 and moving()
	var shake = 0.03 * sin(TAU * PH * 60.0) if run else 0.0
	# 1 tip hopper with a bar grid
	for s in [[0.4, 1.4, 0.35, 0.45], [0.4, 1.4, 1.35, 1.45], [0.4, 0.5, 0.45, 1.35], [1.3, 1.4, 0.45, 1.35]]:
		bx(pt, s[0], s[1], s[2], s[3], 0.0, 1.0, BODY)
	bx(pt, 0.5, 1.3, 0.45, 1.35, 0.4, 0.5, Color8(40, 38, 36))
	for i in 5:
		rod(pt, Vector3(0.56 + 0.17 * i, 0.4, 1.0), Vector3(0.56 + 0.17 * i, 1.4, 1.0), 0.06, STEEL_D)
	if BSTAGE == 4 and not WRECK:
		boulders(pt, [[0.7, 0.7, 0.5], [1.0, 0.95, 0.6], [0.75, 1.1, 0.45], [1.15, 0.65, 0.4]], [QZ, Color8(200, 206, 202)])
	belt_run(pt, Vector3(1.35, 0.85, 0.6), Vector3(1.9, 0.85, 2.7), 0.8, [QZ, Color8(200, 206, 202)], 5)
	# 2 jaw crusher: the moving jaw rocks on its flywheel
	bx(pt, 1.75, 2.4, 0.5, 1.2, 0.2, 1.3, TEAL)
	bx(pt, 1.75, 1.95, 0.5, 1.2, 1.3, 2.4, TEAL)
	bx(pt, 2.25 + shake, 2.4 + shake, 0.55, 1.15, 1.3, 2.4, STEEL_D)
	for y in [0.45, 1.24]:
		cyh(pt, Vector3(2.2, y - 0.03, 1.7), Vector3(2.2, y + 0.03, 1.7), 0.75, YEL, 14)
	for k in 3:
		var a = TAU * (PH * 40.0 if run else 0.0) + TAU * k / 3.0
		ln(pt, Vector3(2.2, 1.28, 1.7), Vector3(2.2 + 0.16 * cos(a), 1.28, 1.7 + 0.64 * sin(a)), STEEL_D, Vector3(0, 1, 0))
	belt_run(pt, Vector3(2.35, 0.85, 0.5), Vector3(2.95, 0.85, 2.7), 0.7, [QZ, Color8(150, 146, 140), QZ], 6)
	# 3 double screen: slopes away, shakes on springs; fines drop into the bay below
	for z in [1.5, 2.1]:
		pg(pt, [Vector3(2.85, 0.5, z + 0.5 + shake), Vector3(3.6, 0.5, z + shake), Vector3(3.6, 1.2, z + shake), Vector3(2.85, 1.2, z + 0.5 + shake)], Color8(150, 154, 150), Vector3.ZERO)
	for y in [0.48, 1.22]:
		beam(pt, Vector3(2.85, y, 2.4 + shake), Vector3(3.6, y, 1.9 + shake), 0.1, 0.9, TEAL)
	for q in [[2.9, 0.5], [3.55, 0.5], [2.9, 1.2], [3.55, 1.2]]:
		rod(pt, Vector3(q[0], q[1], 0.2), Vector3(q[0], q[1], 1.6), 0.09, STEEL_D)
	ST.mound(pt, 3.2, 1.05, 0.26, 0.2, 0.7, 5, 0.2, 6)
	belt_run(pt, Vector3(3.6, 0.85, 1.5), Vector3(4.15, 0.85, 1.7), 0.7, [QZ, Color8(120, 104, 90), QZ, QZ], 5)
	# 4 optical sorter: camera hood over the belt, air jets throw dark pieces into the red bin
	bx(pt, 4.1, 5.0, 0.4, 1.3, 1.95, 2.9, CREAM)
	bx(pt, 4.1, 5.0, 0.45, 1.25, 0.2, 1.4, CREAM.darkened(0.2))
	bx(pt, 4.12, 4.98, 1.3, 1.32, 2.2, 2.7, lc(SCREEN))
	bx(pt, 4.45, 4.9, 1.3, 1.6, 0.0, 0.8, RED.darkened(0.1))
	if run:
		for i in 4:
			var u = fposmod(PH * 9.0 + i * 0.25, 1.0)
			bx(pt, 4.62, 4.68, 1.28 + 0.22 * u, 1.34 + 0.22 * u, 1.55 - 0.9 * u * u, 1.75 - 0.9 * u * u, Color8(90, 78, 66))
	belt_run(pt, Vector3(5.0, 0.85, 1.6), Vector3(5.55, 0.85, 1.9), 0.7, [QZ], 5)
	# 5 magnet drum
	bx(pt, 5.45, 6.35, 0.45, 1.35, 0.2, 1.1, TEAL)
	cyh(pt, Vector3(5.9, 0.45, 1.65), Vector3(5.9, 1.35, 1.65), 0.62, Color8(150, 60, 54), 14)
	for k in 4:
		var a = TAU * (PH * 12.0 if run else 0.0) + TAU * k / 4.0
		ln(pt, Vector3(5.9, 1.37, 1.65), Vector3(5.9 + 0.14 * cos(a), 1.37, 1.65 + 0.55 * sin(a)), STEEL_L, Vector3(0, 1, 0))
	# bucket elevator and a closed tube to the acid baths: 3 m over the floor, so people walk under it to the east door
	bx(pt, 6.42, 6.72, 1.36, 1.72, 0.2, 3.7, TEAL)
	bx(pt, 6.4, 6.74, 1.34, 1.74, 3.7, 3.9, STEEL_D)
	for i in 5:      # the buckets pass a window in the casing
		var bz = 0.5 + 0.6 * fposmod(i + (PH * 6.0 if run else 0.0), 5.0)
		if BSTAGE == 4:
			bx(pt, 6.5, 6.64, 1.72, 1.735, bz, bz + 0.3, QZ)
	SH.rod(pt, _T, w(Vector3(6.55, 1.6, 3.3)), w(Vector3(6.35, 3.75, 2.75)), 0.26, SH.rp(Color8(176, 182, 184)), 10)
	SH.rod(pt, _T, w(Vector3(6.44, 2.75, 3.0)), w(Vector3(6.43, 2.85, 2.98)), 0.32, SH.rp(STEEL_D), 10)
	# 6 two covered acid baths on a bund, own fume duct
	for x in [5.8, 6.35]:
		tank(S, x, 3.85, 0.95, 2.3, Color8(196, 200, 196), 0.7, Color8(196, 214, 90))
	for e in [[5.45, 6.65, 3.2, 3.26], [5.45, 6.65, 4.5, 4.56], [5.45, 5.5, 3.2, 4.56], [6.6, 6.65, 3.2, 4.56]]:
		bx(pt, e[0], e[1], e[2], e[3], 0.0, 0.7, Color8(196, 176, 90))
	if not WRECK:
		pipe(S, [Vector3(6.35, 3.85, 2.6), Vector3(6.35, 3.85, 3.5), Vector3(5.8, 3.85, 3.5), Vector3(5.8, 3.85, 6.6)], Color8(176, 182, 184), 0.24, false)      # up through the roof
	pg(pt, [Vector3(5.5, 3.26, 0.42), Vector3(6.6, 3.26, 0.42), Vector3(6.6, 4.5, 0.42), Vector3(5.5, 4.5, 0.42)], Color8(186, 200, 66)) if LSTATE == "damaged" else null
	# 7 wash screw and dryer drum
	cyh(pt, Vector3(4.1, 3.8, 1.5), Vector3(5.25, 3.8, 1.75), 0.72, Color8(200, 122, 60), 14)
	for x in [4.35, 5.0]:
		cyh(pt, Vector3(x - 0.05, 3.8, 1.55), Vector3(x + 0.05, 3.8, 1.55), 0.82, STEEL_D, 14)
		bx(pt, x - 0.1, x + 0.1, 3.6, 4.0, 0.2, 0.8, STEEL_D)
	if run:
		glow(pt, Vector3(5.28, 4.0, 1.7), 0.7, Color(1.0, 0.6, 0.2, 0.7))
	if not WRECK:
		pipe(S, [Vector3(4.05, 3.8, 2.2), Vector3(4.05, 3.8, 6.6)], Color8(176, 182, 184), 0.24, false)
	# 8 big-bag filler: a screw tube brings the grain over the passage; the bag hangs open under the spout on a shaking table, full ones stand by.
	# The bag's level stands still in the loop: how much is done shows in the full bags (STORE), so none comes from nowhere.
	SH.rod(pt, _T, w(Vector3(4.2, 3.66, 2.35)), w(Vector3(2.7, 3.5, 3.95)), 0.2, SH.rp(Color8(176, 182, 184)), 10)
	for q in [[2.42, 3.22], [2.98, 3.22], [2.42, 3.8], [2.98, 3.8]]:
		rod(pt, Vector3(q[0], q[1], 0.2), Vector3(q[0], q[1], 3.2), 0.09, YEL)
	bx(pt, 2.37, 3.03, 3.17, 3.85, 3.2, 3.45, YEL)
	cz(pt, 2.7, 3.5, 2.5, 3.2, 0.2, STEEL_L, 8, 0.6)
	if BSTAGE == 4:
		bx(pt, 2.55 + shake * 0.4, 2.85 + shake * 0.4, 3.35, 3.65, 0.42, 1.5, Color8(236, 236, 228))
		bx(pt, 2.58 + shake * 0.4, 2.82 + shake * 0.4, 3.38, 3.62, 1.5, 1.52, QZ.darkened(0.12))
		for q in [[2.55, 3.35], [2.85, 3.35], [2.55, 3.65], [2.85, 3.65]]:
			ln(pt, Vector3(q[0] + shake * 0.4, q[1], 1.5), Vector3(q[0], q[1], 3.2), Color8(60, 90, 150))
		if run:
			for i in 5:
				var fz = 2.5 - fposmod(PH * 9.0 + i * 0.2, 1.0)
				bx(pt, 2.67 + 0.02 * (i % 3), 2.71 + 0.02 * (i % 3), 3.49, 3.53, fz, fz + 0.16, QZ)
		for q in [[2.6, 4.2], [2.93, 4.2], [2.6, 4.62], [2.93, 4.62]].slice(0, 4 if STORE < 0.0 else int(round(STORE * 4.0))):
			bx(pt, q[0] - 0.14, q[0] + 0.14, q[1] - 0.14, q[1] + 0.14, 0.1, 1.2, Color8(236, 236, 228))
			bx(pt, q[0] - 0.16, q[0] + 0.16, q[1] - 0.16, q[1] + 0.16, 0.0, 0.12, WOODC)
	_cell(S, true)
	cabinet(pt, 2.6, 3.3, 0.02, 0.16, 2.0, Color8(120, 130, 124))
	if BSTAGE == 4:      # three posts; nobody stands there without power, in a fire or when the post is empty
		for i in 3:
			if posted(i):
				_hand(S, [3.05, 4.55, 2.2][i], [1.6, 2.95, 4.32][i], [-PI / 2, PI / 2, PI][i], i == 2, i)
	if BSTAGE == 3:
		_man(S, 3.05, 1.8, -PI / 2)
		_man(S, 5.0, 2.7, 0.0)
		ST.welder(S, 4.9, 2.2, 5.0, 2.0, 1.0, 3)
	if LSTATE == "damaged" and not WRECK:
		flames(S, 4.6, 3.7, 2.0, 0.8)
		smoke(S, 4.6, 3.7, 3.0)
		scorch(S, 4.7, 3.4, 0.35)


const WOODC := Color8(150, 112, 66)


## A post's worker: as _man, with the hands at the panel.
static func _hand(S: Array, x: float, y: float, yaw: float, suit: bool, i: int) -> void:
	var u = 0.5 * osc(2.0 + i, 0.2 * i)
	person(S, x, y, yaw, {"suit": Color8(238, 238, 230) if suit else Color8(236, 150, 44), "trousers": Color8(238, 238, 230) if suit else NAVY, "head": "hardhat",
		"hat": Color8(244, 244, 236), "boot": Color8(24, 24, 28), "glove": Color8(70, 120, 200) if suit else Color8(240, 200, 60)}, p_hands(2.8, -1.5, 2.8 + u, 2.8, 1.5, 2.8 - u, 0.0, 0.25 * u))


static func tf(x: float, y: float, z: float, yaw: float, pitch := 0.0, roll := 0.0) -> Dictionary:
	return M.sub(_T, w(Vector3(x, y, z)), yaw, pitch, roll)


## The room after the blast: every machine lies broken where it stood. Metres inside the machine frames (tf), as for the vehicles.
static func _ref_wreck(S: Array) -> void:
	var pt = M.part(S, 1)
	var g = M.part(S, -0.4)
	var soot = func(c: Color, k := 0.32) -> Color: return c.darkened(k).lerp(Color8(46, 40, 36), 0.25)
	var rust = Color8(112, 70, 50)
	for q in [[2.0, 1.1, 1.0, 0.6], [4.6, 3.6, 1.0, 0.7], [5.7, 1.2, 0.8, 0.5], [2.8, 3.8, 0.6, 0.5]]:      # burnt floor
		var ring: Array = []
		for i in 14:
			ring.append(Vector3(q[0] + q[2] * cos(TAU * i / 14.0) * (0.85 + 0.2 * sin(i * 2.3)), q[1] + q[3] * sin(TAU * i / 14.0) * (0.85 + 0.2 * cos(i * 1.7)), 0.02))
		pg(g, ring, Color(0.05, 0.045, 0.04, 0.72))
	for q in [[2.1, 6.2], [4.75, 7.0]]:      # soot up the north wall, over the crusher and the sorter: thin veils, thickest at the foot
		for k in 7:
			var e: Array = []
			for i in 12:
				var u := TAU * i / 12.0
				var rr := (0.3 + 0.085 * k) * (0.86 + 0.22 * float(ST.hs(i, k, 41) % 10) / 9.0)
				e.append(Vector3(q[0] + rr * cos(u), 0.012 + 0.0004 * k, maxf(0.2, 1.2 + 0.2 * k + (0.7 + 0.42 * k) * (q[1] / 6.6) * sin(u) * (1.25 if sin(u) > 0.0 else 0.6))))
			pg(M.part(S, 0), e, Color(0.05, 0.042, 0.036, 0.2), Vector3(0, 1, 0))
	for q in [[3.1, 6.3, 0.35], [5.6, 5.2, 0.28], [1.1, 4.6, 0.22]]:      # burst concrete with the bars showing, cracks running from it
		var e2: Array = []
		for i in 9:
			var u2 := TAU * i / 9.0
			e2.append(Vector3(q[0] + q[2] * cos(u2) * (0.7 + 0.06 * float(ST.hs(i, 43) % 9)), 0.02, q[1] + q[2] * 3.4 * sin(u2) * (0.7 + 0.06 * float(ST.hs(i, 47) % 9))))
		pg(M.part(S, 0), e2, Color8(96, 82, 70), Vector3(0, 1, 0))
		for i in 3:
			ln(M.part(S, 0), Vector3(q[0] - 0.12 + 0.12 * i, 0.024, q[1] - q[2] * 2.2), Vector3(q[0] - 0.12 + 0.12 * i, 0.024, q[1] + q[2] * 2.0), rust, Vector3(0, 1, 0))
		var last := Vector3(q[0], 0.022, q[1] - q[2] * 2.6)
		for i in 5:
			var nx := last + Vector3(0.09 * float(ST.hs(i, int(q[0] * 7.0), 51) % 5 - 2), 0.0, -0.62)
			ln(M.part(S, 0), last, nx, Color8(48, 44, 40), Vector3(0, 1, 0))
			last = nx
	# 1 the hopper: two sides burst outwards, the bars bent up
	bx(pt, 0.4, 0.5, 0.45, 1.35, 0.0, 0.95, soot.call(BODY))
	bx(pt, 0.4, 1.1, 0.35, 0.45, 0.0, 0.95, soot.call(BODY))
	lb(pt, tf(0.95, 1.62, 0.1, 0.12, 0.0, 1.25), Vector3(-2.0, -0.2, 0.0), Vector3(1.9, 0.2, 1.0), soot.call(BODY, 0.2))
	lb(pt, tf(1.62, 0.95, 0.05, 1.3, 0.0, 1.35), Vector3(-1.5, -0.2, 0.0), Vector3(1.5, 0.2, 0.9), soot.call(BODY, 0.4))
	for i in 4:
		rod(pt, Vector3(0.6 + 0.17 * i, 0.45, 0.9), Vector3(0.7 + 0.2 * i, 1.1, 0.5 + 0.5 * (i % 3)), 0.06, rust)
	boulders(pt, [[0.75, 0.8, 0.5], [1.05, 1.05, 0.55], [1.3, 1.5, 0.4], [0.7, 1.9, 0.3], [1.5, 1.9, 0.25]], [QZ.darkened(0.25), Color8(150, 154, 150)])
	# 2 the jaw crusher on its side, one flywheel flat on the floor, the other still on the shaft
	var c2 = tf(2.12, 0.95, 0.35, 0.3, 0.0, 0.62)
	lb(pt, c2, Vector3(-1.2, -1.3, 0.0), Vector3(1.2, 1.2, 1.1), soot.call(TEAL, 0.2))
	lb(pt, c2, Vector3(-1.2, -1.3, 1.1), Vector3(-0.4, 1.2, 2.2), soot.call(TEAL, 0.3))
	lb(pt, c2, Vector3(0.6, -1.1, 1.1), Vector3(1.1, 1.0, 2.0), soot.call(STEEL_D, 0.1))
	SH.cylr(pt, c2, 0.4, 1.5, -1.6, -1.4, 0.75, SH.rp(soot.call(YEL, 0.15)), 14)
	cz(pt, 2.55, 1.82, 0.0, 0.16, 0.76, soot.call(YEL, 0.1), 14)
	cz(pt, 2.55, 1.82, 0.16, 0.2, 0.55, Color8(40, 38, 36), 12)
	for k in 3:
		beam(pt, Vector3(2.55, 1.82, 0.2), Vector3(2.55 + 0.17 * cos(TAU * k / 3.0), 1.82 + 0.17 * sin(TAU * k / 3.0), 0.2), 0.14, 0.05, soot.call(YEL, 0.1))
	# belts snapped in two
	beam(pt, Vector3(1.45, 0.85, 0.6), Vector3(1.72, 0.85, 1.7), 0.8, 0.14, Color8(40, 40, 40))
	beam(pt, Vector3(2.7, 1.3, 0.12), Vector3(3.15, 1.75, 0.5), 0.7, 0.14, Color8(44, 44, 44))
	# 3 the screen: the low end torn off its springs, the decks hang on the floor
	for z in [0.0, 0.55]:
		pg(pt, [Vector3(2.9, 0.5, 1.7 + z), Vector3(3.62, 0.62, 0.12 + 0.35 * z), Vector3(3.62, 1.32, 0.12 + 0.2 * z), Vector3(2.9, 1.2, 1.5 + z)], Color8(112, 114, 110).darkened(0.25 * z), Vector3.ZERO)
	beam(pt, Vector3(2.88, 0.46, 2.0), Vector3(3.62, 0.56, 0.5), 0.1, 0.8, soot.call(TEAL))
	beam(pt, Vector3(2.86, 1.24, 1.9), Vector3(3.4, 1.4, 0.4), 0.1, 0.8, soot.call(TEAL, 0.15))
	for q in [[2.9, 0.5, 2.94, 1.6], [2.9, 1.2, 2.82, 1.5], [3.55, 0.5, 3.66, 0.6]]:
		rod(pt, Vector3(q[0], q[1], 0.2), Vector3(q[2], q[1] + 0.04, q[3]), 0.09, STEEL_D)
	# 4 the sorter: burst open, its hood lies in front of it, the bin is tipped over
	bx(pt, 4.1, 5.0, 0.45, 1.25, 0.2, 1.1, soot.call(CREAM, 0.4))
	bx(pt, 4.1, 4.35, 0.45, 1.25, 1.1, 2.5, soot.call(CREAM, 0.3))
	pg(pt, [Vector3(4.36, 0.5, 1.12), Vector3(4.96, 0.5, 1.12), Vector3(4.96, 1.22, 1.12), Vector3(4.36, 1.22, 1.12)], Color8(18, 16, 15))
	for i in 5:      # torn sheet and cables out of the open top
		rod(pt, Vector3(4.45 + 0.11 * i, 0.6 + 0.12 * (i % 3), 1.1), Vector3(4.4 + 0.16 * i, 0.55 + 0.17 * (i % 3), 1.7 + 0.35 * (i % 2)), 0.05, [rust, Color8(30, 30, 30), RED][i % 3])
	lb(pt, tf(4.62, 1.72, 0.1, 0.35, 0.22, 0.1), Vector3(-1.7, -1.0, 0.0), Vector3(1.6, 1.0, 0.55), soot.call(CREAM, 0.12))
	lb(pt, tf(4.62, 1.72, 0.1, 0.35, 0.22, 0.1), Vector3(-1.5, 1.0, 0.1), Vector3(-0.2, 1.04, 0.45), Color8(20, 26, 24))
	lb(pt, tf(5.32, 1.72, 0.05, -0.5, 0.0, 1.4), Vector3(-0.8, -0.6, 0.0), Vector3(0.8, 0.5, 1.1), soot.call(RED, 0.2))
	# 5 the magnet drum has rolled off its frame; the elevator broke at half height
	bx(pt, 5.45, 6.35, 0.45, 1.35, 0.2, 0.9, soot.call(TEAL, 0.35))
	pg(pt, [Vector3(5.6, 0.55, 0.92), Vector3(6.2, 0.55, 0.92), Vector3(6.2, 1.25, 0.92), Vector3(5.6, 1.25, 0.92)], Color8(20, 20, 20))
	cyh(pt, Vector3(5.75, 2.02, 0.62), Vector3(6.45, 1.78, 0.62), 0.62, soot.call(Color8(150, 60, 54), 0.12), 14)
	bx(pt, 6.42, 6.72, 1.36, 1.7, 0.2, 1.5, soot.call(TEAL, 0.2))
	beam(pt, Vector3(6.55, 1.5, 1.4), Vector3(6.3, 2.75, 0.55), 1.1, 1.1, soot.call(TEAL, 0.3))
	SH.rod(pt, _T, w(Vector3(6.75, 2.5, 0.25)), w(Vector3(6.5, 3.4, 0.9)), 0.26, SH.rp(Color8(130, 134, 134)), 10)
	# 6 the baths: one down across the bund wall, one split; the acid ran out over the floor
	var pool: Array = []
	for i in 18:
		var a = TAU * i / 18.0
		pool.append(Vector3(5.85 + 0.98 * cos(a) * (0.9 + 0.16 * sin(i * 2.1)), 3.95 + 0.88 * sin(a) * (0.9 + 0.14 * cos(i * 1.3)), 0.03))
	pg(g, pool, Color8(150, 166, 58))
	for i in 18:
		ln(g, pool[i], pool[(i + 1) % 18], Color8(96, 104, 46))
	for e in [[5.95, 6.65, 3.2, 3.26], [6.6, 6.65, 3.2, 4.56], [5.45, 5.5, 3.2, 3.7]]:
		bx(pt, e[0], e[1], e[2], e[3], 0.0, 0.7, soot.call(Color8(196, 176, 90), 0.2))
	cyh(pt, Vector3(5.2, 4.5, 0.75), Vector3(5.78, 4.12, 0.95), 0.72, Color8(150, 152, 146), 14)
	cz(pt, 6.3, 3.75, 0.0, 1.5, 0.95, Color8(156, 158, 152), 14)
	pg(pt, [Vector3(6.28, 3.99, 0.3), Vector3(6.44, 3.97, 0.2), Vector3(6.4, 3.97, 1.0), Vector3(6.34, 3.98, 1.5), Vector3(6.24, 3.99, 1.1)], Color8(16, 18, 12), Vector3.ZERO)
	for i in 5:
		rod(pt, Vector3(6.3 + 0.2 * cos(i * 1.2), 3.75 + 0.2 * sin(i * 1.2), 1.4), Vector3(6.3 + 0.27 * cos(i * 1.2), 3.75 + 0.27 * sin(i * 1.2), 1.8 + 0.25 * (i % 2)), 0.1, Color8(120, 122, 116))
	# 7 the dryer drum in two halves off its saddles
	for x in [4.35, 5.0]:
		bx(pt, x - 0.1, x + 0.1, 3.6, 4.0, 0.2, 0.7, STEEL_D)
	cyh(pt, Vector3(4.2, 3.9, 0.95), Vector3(4.66, 3.72, 1.5), 0.72, soot.call(Color8(200, 122, 60), 0.15), 14)
	cyh(pt, Vector3(4.72, 3.0, 0.72), Vector3(5.2, 3.22, 0.72), 0.72, soot.call(Color8(200, 122, 60), 0.3), 14)
	cyh(pt, Vector3(5.2, 3.22, 0.72), Vector3(5.215, 3.227, 0.72), 0.6, Color8(18, 16, 14), 14)
	# 8 the filler folded over, the bags burst
	for q in [[2.42, 3.22, 2.75, 3.3], [2.98, 3.22, 3.2, 3.35], [2.42, 3.8, 2.8, 3.95]]:
		rod(pt, Vector3(q[0], q[1], 0.2), Vector3(q[2], q[3], 1.5), 0.09, soot.call(YEL, 0.15))
	lb(pt, tf(2.98, 3.66, 1.3, 0.2, -0.5, 0.25), Vector3(-1.3, -1.3, 0.0), Vector3(1.3, 1.3, 0.22), soot.call(YEL, 0.15))
	for q in [[2.62, 4.3, 0.42], [2.95, 4.55, 0.34], [2.6, 3.55, 0.3]]:
		cz(pt, q[0], q[1], 0.0, 0.5, q[2] * 3.2, Color8(196, 200, 196), 10, 0.25)
		bx(pt, q[0] - 0.12, q[0] + 0.06, q[1] - 0.14, q[1] + 0.02, 0.0, 0.8, Color8(206, 204, 196))
	# 9 the cell: the front wall is gone, the arm is down, the casks lie about
	_cell(S, false)
	beam(pt, Vector3(0.42, 3.6, 2.9), Vector3(1.4, 4.25, 0.3), 0.16, 0.2, soot.call(YEL, 0.1))
	rod(pt, Vector3(0.38, 3.6, 0.0), Vector3(0.42, 3.6, 2.9), 0.09, soot.call(YEL, 0.1))
	beam(pt, Vector3(1.25, 4.1, 0.6), Vector3(1.62, 3.8, 0.15), 0.16, 0.18, soot.call(ORANGE, 0.15))
	for q in [[0.6, 3.4], [0.95, 3.42], [1.2, 3.85], [0.7, 4.4], [2.2, 4.62]]:
		cyh(pt, Vector3(q[0], q[1], 0.2), Vector3(q[0] + 0.1, q[1] + 0.05, 0.2), 0.2, soot.call(CASK, 0.1), 9)
	cyh(pt, Vector3(1.35, 4.5, 0.5), Vector3(1.58, 4.4, 0.5), 0.5, soot.call(CASK, 0.12), 12)
	# roof concrete and steel on top of it, clear of the passage in the middle
	for m in [[1.9, 0.6, 0.55, 0.4, 1.0], [3.5, 1.45, 0.5, 0.4, 0.8], [5.2, 0.8, 0.5, 0.4, 1.7], [5.1, 3.85, 0.45, 0.4, 0.7], [6.5, 4.4, 0.4, 0.4, 0.9], [2.2, 3.0, 0.4, 0.3, 0.6]]:
		ST.mound(pt, m[0], m[1], m[2], m[3], m[4], 8 + int(m[0]), 0.0, 16)
	for q in [[3.7, 1.0, 0.7, 0.5, 0.2], [5.55, 3.0, 0.4, -0.3, 0.9], [1.35, 2.5, 0.1, 0.2, 1.9]]:
		lb(pt, tf(q[0], q[1], q[2] * 0.4, q[4], q[3] * 0.5, 0.12), Vector3(-1.1, -0.7, 0.0), Vector3(1.1, 0.7, 0.35), Color8(146, 148, 140).darkened(0.15))
	beam(pt, Vector3(2.4, 2.15, 2.0), Vector3(4.4, 2.55, 0.35), 0.24, 0.36, rust)
	beam(pt, Vector3(5.0, 0.9, 2.6), Vector3(5.75, 2.9, 0.3), 0.24, 0.36, rust)
	smoke(S, 4.9, 3.2, 0.9)
	smoke(S, 2.1, 0.9, 1.7)


## Sealed cell: thick walls, one lead-glass window to the aisle, a remote arm on a rail, a cask port in the south wall and a shelf of samples.
static func _cell(S: Array, full: bool) -> void:
	var pt = M.part(S, 1)
	var c = Color8(188, 190, 180)
	pg(M.part(S, -0.4), [Vector3(0.3, 3.2, 0.03), Vector3(1.8, 3.2, 0.03), Vector3(1.8, 4.7, 0.03), Vector3(0.3, 4.7, 0.03)], Color8(206, 214, 216))
	bx(pt, 0.2, 1.9, 3.05, 3.2, 0.0, 1.9, c)      # all walls are cut low in the picture: the real cell is closed, 3.2 m high
	bx(pt, 0.2, 0.32, 3.2, 4.7, 0.0, 1.9, c)
	bx(pt, 1.78, 1.9, 3.2, 4.7, 0.0, 0.9, c)       # near walls cut low so that the inside can be seen
	bx(pt, 0.2, 1.9, 4.7, 4.82, 0.0, 0.9, c)
	haz(pt, Vector3(0.3, 4.83, 0.7), Vector3(1.8, 4.83, 0.7), 14, Vector3(0, 1, 0))
	if not full:
		return
	for k in 4:
		pg(pt, [Vector3(1.91, 3.35 + 0.3 * k, 1.0), Vector3(1.91, 3.6 + 0.3 * k, 1.0), Vector3(1.91, 3.6 + 0.3 * k, 2.0), Vector3(1.91, 3.35 + 0.3 * k, 2.0)], Color(0.62, 0.8, 0.5, 0.45), Vector3(1, 0, 0))
	for z in [0.5, 1.25]:      # shelf: small casks, no two contents alike
		bx(pt, 0.4, 1.7, 3.22, 3.36, z, z + 0.08, STEEL_D)
		for i in 5:
			cz(pt, 0.55 + 0.25 * i, 3.29, z + 0.08, z + 0.5, 0.2, CASK if (i + int(z * 5.0)) % 3 != 0 else STEEL_L, 8)
	bx(pt, 0.7, 1.3, 3.8, 4.3, 0.0, 0.85, STEEL_L)     # cutting table with the block
	if BSTAGE == 4:
		bx(pt, 0.88, 1.08, 3.95, 4.13, 0.85, 1.55, PLATE)
	var sw = 0.12 * sin(TAU * PH * 3.0) if moving() and BSTAGE == 4 else 0.0
	for x in [0.38, 1.72]:
		rod(pt, Vector3(x, 3.6, 0.0), Vector3(x, 3.6, 3.0), 0.09, YEL)
	beam(pt, Vector3(0.35, 3.6, 3.0), Vector3(1.75, 3.6, 3.0), 0.16, 0.2, YEL)
	var a = Vector3(1.0 + sw, 3.6, 2.9)
	var e = Vector3(1.35 + sw, 3.85, 2.3)
	var h = Vector3(1.05 + sw * 0.4, 4.02, 1.65)
	beam(pt, a, e, 0.16, 0.18, ORANGE)
	beam(pt, e, h, 0.13, 0.15, ORANGE)
	if BSTAGE == 4 and moving():
		glow(pt, h, 0.35, Color(0.7, 0.9, 1.0, 0.9))
	cz(pt, 1.5, 4.5, 0.0, 1.05, 0.5, CASK, 12)
	bx(pt, 1.9, 2.05, 4.1, 4.55, 1.0, 1.7, Color8(70, 80, 86))      # operator's desk outside the glass
	bx(pt, 2.05, 2.07, 4.15, 4.5, 1.15, 1.6, lc(SCREEN))


## The way in: a roller door in the west wall, 3.6 m wide and 4.2 m high, at the end of the lane. Shut when the room is dark, on fire or lost.
static func _door(S: Array) -> void:
	var pt = M.part(S, 1)
	var open = LSTATE == "work" or LSTATE == "build"
	pg(pt, [Vector3(0.012, 1.95, 0.0), Vector3(0.012, 2.85, 0.0), Vector3(0.012, 2.85, 4.2), Vector3(0.012, 1.95, 4.2)], Color8(18, 19, 20) if open else Color8(92, 98, 96), Vector3(1, 0, 0))
	if open:
		pg(pt, [Vector3(0.014, 1.95, 0.0), Vector3(0.014, 2.85, 0.0), Vector3(0.014, 2.62, 1.2), Vector3(0.014, 2.1, 1.2)], Color8(84, 86, 84), Vector3(1, 0, 0))
		bx(pt, 0.0, 0.1, 1.95, 2.85, 3.7, 4.2, Color8(120, 126, 122))
	else:
		for i in 8:
			ln(pt, Vector3(0.016, 1.95, 0.5 * i + 0.3), Vector3(0.016, 2.85, 0.5 * i + 0.3), Color8(66, 72, 70), Vector3(1, 0, 0))
	for y in [1.88, 2.85]:
		bx(pt, 0.0, 0.08, y, y + 0.08, 0.0, 4.4, STEEL_D)
	bx(pt, 0.0, 0.1, 1.88, 2.93, 4.2, 4.6, STEEL_D)
	bx(pt, 0.1, 0.12, 2.35, 2.45, 4.3, 4.5, Color8(90, 220, 120) if open else RED)
