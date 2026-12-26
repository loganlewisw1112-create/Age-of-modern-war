extends "res://tools/art/g13_finds_vehicles.gd"
## G13 DISC-R1 / IND-01 - the Refinery module, 28 x 20 m (7 x 5 tiles), one storey. North row, left to right: tip hopper, jaw crusher, double
## screen, optical sorter, magnet drum. South row, right to left: two covered acid baths, wash and dryer, big bags. South-west corner: the
## sealed cell with a remote arm for finds of unknown nature. Sources and numbers: docs/g13/materials/MATERIALS.md.
const TEAL := Color8(70, 132, 128)
const CREAM := Color8(206, 200, 176)


static func room(state := "work") -> Dictionary:
	KIND = "ore"
	return {"name": "refinery", "canvas": [760, 480], "org": [300, 110], "ground": _ground_ref, "hall": _ref, "machines": [], "sign": Vector2(3.6, 2.5),
		"lamps": [Vector2(1.5, 0.9), Vector2(3.6, 1.0), Vector2(5.8, 1.0), Vector2(5.6, 3.2), Vector2(3.6, 3.6), Vector2(1.3, 3.8)],
		"paint": rect_segs(0.1, 2.05, 5.6, 2.75, Color(0.95, 0.75, 0.2, 0.7), 0.4)}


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
		shard(pt, Vector3(0.02, 0.02, 0.0), Vector3(0.05, 0.05, 7.1), 0.9, 0.7, ST.ROCKS[1], 7, 0.3)
		ST.mound(pt, 5.6, 1.5, 0.9, 0.8, 1.8, 5, 0.0, 26)
		ST.lhd(S, 4.0, 1.9, 0.0, -0.2, 0.0, 0.0, ST.ORANGE_M, 0)
		ejector(S, at(2.0, 3.6, 0.0), 0.0, 0.0, 0.7)
		return
	for p in [[0.35, 1.45, 0.3, 1.5], [1.6, 2.5, 0.35, 1.3], [2.75, 3.7, 0.35, 1.3], [4.0, 5.1, 0.35, 1.3], [5.4, 6.4, 0.35, 1.4], [5.5, 6.6, 3.2, 4.5], [3.3, 5.2, 3.2, 4.4]]:
		plinth(S, p[0], p[1], p[2], p[3], 0.2)
	if BSTAGE == 2:
		ST.scaffold2(pt, 5.6, 6.5, 0.2, 0.9, 5.0)
		ST.wrapped_crate(pt, 2.0, 2.7, 2.2, 2.7, 1.6, 3)
		ST.wrapped_crate(pt, 3.6, 4.2, 2.2, 2.7, 1.3, 4)
		_man(S, 3.1, 2.5, 0.0)
		_man(S, 5.2, 1.8, PI)
		_cell(S, false)
		return
	_door(S)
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
	# closed pipe chute to the acid baths, along the east side
	belt_run(pt, Vector3(6.35, 1.0, 1.2), Vector3(6.35, 3.3, 2.6), 0.6, [QZ], 9)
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
	# 8 big-bag filler: a bag hangs open under the spout, full ones stand by
	for q in [[3.4, 3.4], [3.9, 3.4], [3.4, 4.0], [3.9, 4.0]]:
		rod(pt, Vector3(q[0], q[1], 0.2), Vector3(q[0], q[1], 3.2), 0.09, YEL)
	bx(pt, 3.35, 3.95, 3.35, 4.05, 3.2, 3.45, YEL)
	cz(pt, 3.65, 3.7, 2.3, 3.2, 0.2, STEEL_L, 8, 0.6)
	var fill = fposmod(PH * 2.0, 1.0) if run else 0.4
	if BSTAGE == 4:
		bx(pt, 3.5, 3.8, 3.55, 3.85, 0.4, 0.8 + 1.2 * fill, Color8(236, 236, 228))
		for q in [[2.75, 3.4], [2.75, 3.8], [2.75, 4.2], [3.1, 4.55], [2.75, 4.6]]:
			bx(pt, q[0] - 0.14, q[0] + 0.14, q[1] - 0.14, q[1] + 0.14, 0.1, 1.2, Color8(236, 236, 228))
			bx(pt, q[0] - 0.16, q[0] + 0.16, q[1] - 0.16, q[1] + 0.16, 0.0, 0.12, WOODC)
	_cell(S, true)
	cabinet(pt, 2.6, 3.3, 0.02, 0.16, 2.0, Color8(120, 130, 124))
	if BSTAGE == 4 and staffed() and not WRECK:
		_man(S, 3.05, 1.6, -PI / 2)
		_man(S, 4.35, 2.95, PI / 2)
		_man(S, 2.05, 3.7, PI, true)
	if BSTAGE == 3:
		_man(S, 3.05, 1.8, -PI / 2)
		_man(S, 5.0, 2.7, 0.0)
		ST.welder(S, 4.9, 2.2, 5.0, 2.0, 1.0, 3)
	if LSTATE == "damaged" and not WRECK:
		flames(S, 4.6, 3.7, 2.0, 0.8)
		smoke(S, 4.6, 3.7, 3.0)
		scorch(S, 4.7, 3.4, 0.35)
	if WRECK:
		for m in [[1.8, 1.7, 1.0, 0.6, 1.7], [4.6, 2.4, 1.3, 0.8, 2.1], [3.0, 3.2, 0.8, 0.6, 1.3], [6.1, 2.6, 0.6, 0.6, 1.5], [0.9, 1.6, 0.9, 0.7, 1.9], [5.9, 3.9, 0.8, 0.6, 2.4], [3.6, 3.8, 0.7, 0.6, 1.8], [3.2, 0.9, 0.9, 0.6, 2.3]]:
			ST.mound(pt, m[0], m[1], m[2], m[3], m[4], 8 + int(m[0]), 0.0, 24)
		beam(pt, Vector3(2.4, 1.9, 2.4), Vector3(4.9, 2.7, 0.4), 0.3, 0.4, Color8(110, 70, 50))
		beam(pt, Vector3(5.0, 1.6, 2.6), Vector3(5.6, 3.1, 0.3), 0.3, 0.4, Color8(110, 70, 50))
		smoke(S, 4.6, 3.7, 1.0)


const WOODC := Color8(150, 112, 66)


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
