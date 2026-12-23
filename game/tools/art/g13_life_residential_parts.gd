extends "res://tools/art/g13_life_residential_folk.gd"
## LIFE POP-04 residential quarters, part 1: the furniture. 30 cabins of four (two double bunks, a wet cell, lockers, a
## table) and 40 three-high berth racks. Walls are cut at 0.6 to 1.5 m so that every room can be looked into.
## Tiles; z in metres. References: docs/g13/life/residential/WRITEUP.md.

const PLY := Color8(196, 158, 108)        # birch plywood bunks and tables (the timber in the price)
const PLY_D := Color8(150, 114, 74)
const PANEL := Color8(214, 210, 196)      # partition panels
const CAP := Color8(92, 92, 86)           # cut line of a wall
const TILE_W := Color8(226, 234, 232)
const CREAM := Color8(216, 206, 164)      # steel berth racks
const ROWC := [Color8(64, 142, 142), Color8(214, 158, 56), Color8(188, 88, 64)]   # way-finding colour of the three cabin rows
const BLANK := [Color8(158, 78, 66), Color8(82, 120, 142), Color8(198, 164, 96), Color8(110, 136, 98), Color8(132, 104, 130), Color8(196, 190, 174), Color8(182, 116, 74), Color8(80, 88, 122)]
const RACKC := [Color8(76, 104, 122), Color8(150, 92, 66), Color8(108, 122, 84), Color8(98, 90, 122)]   # curtain and blanket of a rack row
const WARM := Color8(255, 214, 140)

const CW_ := 1.17                          # cabin width, tiles (4.7 m)
const CD_ := 1.05                          # cabin depth (4.2 m): 19.7 m2 for four people
const ROW_Y := [0.35, 2.15, 3.95]
const COL_X := [6.75, 13.2]
const RACK_Y := [8.0, 9.0, 10.0, 11.0]
const RACK_X := 13.95
const RACK_W := 0.545                      # 2.18 m berth
const TIER := 0.86

const WASH := [8.95, 13.1, 7.25, 9.85]
const LAUN := [8.95, 13.1, 10.3, 13.75]


static func hsh(i: int, k: int) -> int:
	return posmod(i * 73 + k * 151 + i * i * 7, 97)


static func night() -> bool:
	return LSTATE == "idle"


static func lit() -> bool:
	return BSTAGE >= 4 and LSTATE in ["work", "idle"]


## A low wall between two points with a dark cut line on top; alx = along x.
static func wall(pt: Dictionary, a: Vector2, b: Vector2, h: float, col := PANEL, t := 0.02) -> void:
	var alx := absf(b.x - a.x) > absf(b.y - a.y)
	var d := Vector2(0, t) if alx else Vector2(t, 0)
	bx(pt, minf(a.x, b.x) - d.x, maxf(a.x, b.x) + d.x, minf(a.y, b.y) - d.y, maxf(a.y, b.y) + d.y, 0.0, h, col)
	bx(pt, minf(a.x, b.x) - d.x, maxf(a.x, b.x) + d.x, minf(a.y, b.y) - d.y, maxf(a.y, b.y) + d.y, h, h + 0.07, CAP)


static func chair(pt: Dictionary, x: float, y: float, yaw: float, col := PLY) -> void:
	if REC_ONLY:
		return
	var T2 := M.sub(_T, w(Vector3(x, y, 0)), yaw)
	L.bx(pt, T2, -0.22, 0.22, -0.22, 0.22, 0.38, 0.45, L.rp(col))
	L.bx(pt, T2, -0.24, -0.18, -0.22, 0.22, 0.45, 0.88, L.rp(col))
	for p in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]:
		L.bx(pt, T2, p.x - 0.03, p.x + 0.03, p.y - 0.03, p.y + 0.03, 0.0, 0.38, L.rp(STEEL_D))


static func table(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, col := PLY, h := 0.74) -> void:
	bx(pt, x0, x1, y0, y1, h - 0.06, h, col)
	for x in [x0 + 0.02, x1 - 0.035]:
		for y in [y0 + 0.02, y1 - 0.035]:
			bx(pt, x, x + 0.015, y, y + 0.015, 0.0, h - 0.06, STEEL_D)


static func pot(pt: Dictionary, x: float, y: float, h := 0.9, z := 0.0) -> void:
	cz(pt, x, y, z, z + 0.32, 0.17, Color8(176, 96, 66), 8, 0.2)
	for i in 7:
		var a := i * 2.4
		rod(pt, Vector3(x, y, z + 0.3), Vector3(x + cos(a) * 0.07, y + sin(a) * 0.07, z + h * (0.7 + 0.1 * (i % 4))), 0.05, LEAF if i % 2 == 0 else LEAF_L)


# ------------------------------------------------------------------ cabins
## A plywood double bunk; along = "x" or "y"; (x, y) its low corner. Two mattresses, guard rail, ladder, reading lamps.
static func bunk(S: Array, x: float, y: float, along: String, n: int, state := [0, 0]) -> void:
	var pt := M.part(S, 1)
	var lx := 0.51 if along == "x" else 0.235
	var ly := 0.235 if along == "x" else 0.51
	for c in [Vector2(x, y), Vector2(x + lx - 0.018, y), Vector2(x, y + ly - 0.018), Vector2(x + lx - 0.018, y + ly - 0.018)]:
		bx(pt, c.x, c.x + 0.018, c.y, c.y + 0.018, 0.0, 1.62, PLY_D)
	for t in 2:
		var z: float = [0.28, 1.12][t]
		var q := M.part(S, 1, 0.02 * t)
		bx(q, x, x + lx, y, y + ly, z - 0.1, z, PLY)
		if t == 0:                                  # two drawers under the lower berth
			bx(q, x + 0.01, x + lx - 0.01, y + 0.01, y + ly - 0.01, 0.0, 0.18, PLY_D)
		bx(q, x + 0.012, x + lx - 0.012, y + 0.012, y + ly - 0.012, z, z + 0.14, Color8(236, 234, 224))
		var bl: Color = BLANK[hsh(n / 2, 5) % 8].lightened(0.16 * ((n + t) % 2))
		var st: int = state[t]
		var br := sin(TAU * (mq() * 6.0 + n * 0.37 + t * 0.21)) if lit() else 0.0
		if BSTAGE < 4:
			continue
		if along == "x":
			bx(q, x + 0.02, x + 0.1, y + 0.03, y + ly - 0.03, z + 0.14, z + 0.24, CWHITE)         # pillow
			if st == 1:
				sleeper(q, x + 0.09, y + ly * 0.5, z + 0.14, PI, who(n * 3 + t, t == 1 and n % 2 == 0), bl, br)
			elif st == 0:
				bx(q, x + 0.13, x + lx - 0.014, y + 0.008, y + ly - 0.008, z + 0.1, z + 0.18, bl)
				bx(q, x + 0.13, x + 0.17, y + 0.006, y + ly - 0.006, z + 0.1, z + 0.2, CWHITE)         # turned-down sheet
		else:
			bx(q, x + 0.03, x + lx - 0.03, y + 0.02, y + 0.1, z + 0.14, z + 0.24, CWHITE)
			if st == 1:
				sleeper(q, x + lx * 0.5, y + 0.09, z + 0.14, -PI * 0.5, who(n * 5 + t, t == 1 and n % 3 == 0), bl, br)
			elif st == 0:
				bx(q, x + 0.008, x + lx - 0.008, y + 0.13, y + ly - 0.014, z + 0.1, z + 0.18, bl)
				bx(q, x + 0.006, x + lx - 0.006, y + 0.13, y + 0.17, z + 0.1, z + 0.2, CWHITE)
	var g := M.part(S, 1, 0.06)
	if along == "x":
		bx(g, x + 0.13, x + lx, y + ly - 0.012, y + ly, 1.34, 1.42, PLY)
		for i in 4:
			ln(g, Vector3(x + lx - 0.1, y + ly + 0.004, 0.3 + 0.26 * i), Vector3(x + lx - 0.02, y + ly + 0.004, 0.3 + 0.26 * i), HIVIS, Vector3(0, 1, 0))
	else:
		bx(g, x + lx - 0.012, x + lx, y + 0.13, y + ly, 1.34, 1.42, PLY)
		for i in 4:
			ln(g, Vector3(x + lx + 0.004, y + ly - 0.1, 0.3 + 0.26 * i), Vector3(x + lx + 0.004, y + ly - 0.02, 0.3 + 0.26 * i), HIVIS, Vector3(1, 0, 0))


## Wet cell 1.3 x 1.3 m in the cabin's back right corner: toilet, basin with mirror, shower head, glass front.
static func wet_cell(S: Array, x: float, y: float, n: int) -> void:
	var pt := M.part(S, 1, -0.05)
	bx(pt, x, x + 0.325, y, y + 0.02, 0.0, 1.9, TILE_W)
	bx(pt, x, x + 0.02, y, y + 0.325, 0.0, 1.9, TILE_W.darkened(0.06))
	bx(pt, x, x + 0.325, y, y + 0.325, 0.0, 0.08, Color8(150, 186, 192))
	bx(pt, x, x + 0.325, y, y + 0.02, 1.9, 1.97, CAP)
	bx(pt, x, x + 0.02, y, y + 0.325, 1.9, 1.97, CAP)
	if BSTAGE < 4:
		return
	var q := M.part(S, 1)
	cz(q, x + 0.09, y + 0.11, 0.08, 0.42, 0.17, CWHITE, 8, 0.21)                      # toilet and cistern
	bx(q, x + 0.045, x + 0.135, y + 0.02, y + 0.06, 0.42, 0.85, CWHITE)
	bx(q, x + 0.19, x + 0.29, y + 0.02, y + 0.09, 0.78, 0.88, CWHITE)                 # basin, mirror, tap
	pg(q, [Vector3(x + 0.19, y + 0.022, 1.15), Vector3(x + 0.29, y + 0.022, 1.15), Vector3(x + 0.29, y + 0.022, 1.7), Vector3(x + 0.19, y + 0.022, 1.7)], Color8(140, 196, 214) if lit() else Color8(70, 92, 102), Vector3(0, 1, 0))
	rod(q, Vector3(x + 0.03, y + 0.24, 1.0), Vector3(x + 0.03, y + 0.24, 1.85), 0.03, SS)
	rod(q, Vector3(x + 0.03, y + 0.24, 1.85), Vector3(x + 0.1, y + 0.24, 1.8), 0.05, SS)
	if n % 7 == 2 and LSTATE == "work":
		for i in 6:
			var u := fposmod(mq() * 40.0 + i / 6.0, 1.0)
			ln(q, Vector3(x + 0.08 + 0.012 * (i % 3), y + 0.23 + 0.01 * (i % 2), 1.75 - 1.6 * u), Vector3(x + 0.08 + 0.012 * (i % 3), y + 0.23 + 0.01 * (i % 2), 1.6 - 1.5 * u), Color8(190, 230, 246))
	var g := M.part(S, 1, 0.1)
	bx(g, x, x + 0.325, y + 0.315, y + 0.33, 0.0, 0.3, TILE_W)
	bx(g, x + 0.315, x + 0.33, y, y + 0.33, 0.0, 0.3, TILE_W)
	pane(g, Vector2(x, y + 0.33), Vector2(x + 0.33, y + 0.33), 0.3, 1.5, Color(0.72, 0.9, 0.96, 0.22), false)
	pane(g, Vector2(x + 0.33, y), Vector2(x + 0.33, y + 0.33), 0.3, 1.5, Color(0.72, 0.9, 0.96, 0.3), false)
	rod(g, Vector3(x + 0.33, y + 0.33, 0.0), Vector3(x + 0.33, y + 0.33, 1.55), 0.04, SS_D)


## Tall lockers in a row on the left partition, front to +x; open >= 0: that door stands open and shows clothes.
static func lockers(pt: Dictionary, x: float, y: float, n: int, col: Color, open := -1, h := 1.5) -> void:
	for i in n:
		var a := y + 0.115 * i
		bx(pt, x, x + 0.115, a, a + 0.108, 0.0, h, col)
		for z in [h - 0.25, h - 0.34]:
			ln(pt, Vector3(x + 0.117, a + 0.025, z), Vector3(x + 0.117, a + 0.085, z), col.darkened(0.4), Vector3(1, 0, 0))
		if i == open:
			pg(pt, [Vector3(x + 0.118, a + 0.01, 0.12), Vector3(x + 0.118, a + 0.1, 0.12), Vector3(x + 0.118, a + 0.1, h - 0.1), Vector3(x + 0.118, a + 0.01, h - 0.1)], Color8(40, 38, 40), Vector3(1, 0, 0))
			for k in 3:
				ln(pt, Vector3(x + 0.12, a + 0.03 + 0.025 * k, h - 0.25), Vector3(x + 0.12, a + 0.03 + 0.025 * k, h - 0.85), TOPS[(k * 3 + i) % 8], Vector3(1, 0, 0))
			bx(pt, x + 0.115, x + 0.215, a - 0.008, a, 0.05, h, col.lightened(0.12))
		else:
			dot(pt, x + 0.118, a + 0.09, h * 0.5, HAZ_K)


## Cabin n (0..29) at its low corner. occ = [left low, left high, back low, back high]: 0 made, 1 asleep, 2 being used.
static func cabin(S: Array, n: int, x: float, y: float) -> void:
	if not seen(x + 0.5, y + 0.5, 0.8):
		return
	REC_SRC = "cabin %d" % n
	var row := n / 10
	var acc: Color = ROWC[row]
	if BSTAGE < 2:
		return
	var b := M.part(S, 1, -0.3)
	var rear := M.part(S, 1, -0.3)
	if BSTAGE == 2:
		for e in [[Vector2(x, y), Vector2(x + CW_, y)], [Vector2(x, y), Vector2(x, y + CD_)], [Vector2(x, y + CD_), Vector2(x + CW_, y + CD_)]]:
			wall(b, e[0], e[1], 0.1, STEEL_D)
		for c in [Vector2(x, y), Vector2(x + CW_, y), Vector2(x, y + CD_)]:
			rod(b, Vector3(c.x, c.y, 0), Vector3(c.x, c.y, 1.5), 0.05, STEEL_L)
		return
	# partitions: back 1.5 m with the supply-air pipe on it, left side stepped down toward the front
	wall(rear, Vector2(x, y), Vector2(x + CW_, y), 1.45)
	wall(b, Vector2(x, y + 0.02), Vector2(x, y + 0.6), 1.45)
	wall(b, Vector2(x, y + 0.6), Vector2(x, y + CD_), 0.85)
	var night_n := hsh(n, 9) % 10
	var a := [0, 0, 0, 0]
	if LSTATE == "idle":
		for i in 4:
			a[i] = 1 if hsh(n, 20 + i) % 10 < 8 else 0
	elif LSTATE == "work":                          # the night shift sleeps by day
		for i in 4:
			a[i] = 1 if hsh(n, 40 + i) % 10 < 2 and n != 22 else 0
	bunk(S, x + 0.035, y + 0.35, "y", n * 2, [a[0], a[1]])
	bunk(S, x + 0.285, y + 0.035, "x", n * 2 + 1, [a[2], a[3]])
	wet_cell(S, x + 0.825, y + 0.025, n)
	var pt := M.part(S, 1)
	# corner cupboard between the two bunks: shelf of books, a lamp
	bx(pt, x + 0.03, x + 0.25, y + 0.03, y + 0.32, 0.0, 0.95, PLY)
	if BSTAGE >= 4:
		for i in 5:
			bx(pt, x + 0.05 + 0.03 * i, x + 0.075 + 0.03 * i, y + 0.05, y + 0.12, 0.95, 1.16 + 0.05 * (i % 3), BLANK[hsh(n, i) % 8])
		cz(pt, x + 0.2, y + 0.24, 0.95, 1.12, 0.04, STEEL_D, 6)
		cz(pt, x + 0.2, y + 0.24, 1.12, 1.3, 0.16, WARM if lit() else Color8(110, 100, 84), 8, 0.09)
	var g := M.part(S, 1, 0.1)
	# front: panel with the row colour, number plate, a doorway 1 m wide and its sliding leaf with an air louvre
	wall(g, Vector2(x, y + CD_), Vector2(x + 0.5, y + CD_), 0.62, acc)
	wall(g, Vector2(x + 0.78, y + CD_), Vector2(x + CW_, y + CD_), 0.62, acc)
	bx(g, x + 0.33, x + 0.52, y + CD_ + 0.022, y + CD_ + 0.034, 0.0, 0.62, PLY)
	for k in 2:
		ln(g, Vector3(x + 0.37, y + CD_ + 0.036, 0.14 + 0.1 * k), Vector3(x + 0.48, y + CD_ + 0.036, 0.14 + 0.1 * k), PLY_D, Vector3(0, 1, 0))
	bx(g, x + 0.86, x + 0.98, y + CD_ + 0.02, y + CD_ + 0.026, 0.3, 0.54, CWHITE)
	for k in 1 + n % 3:
		dot(g, x + 0.89 + 0.03 * k, y + CD_ + 0.03, 0.42, HAZ_K)
	if n % 10 in [4, 9]:
		wall(g, Vector2(x + CW_, y), Vector2(x + CW_, y + CD_), 0.85)
	if BSTAGE < 4:
		return
	# the row's air pipe: a nozzle over every cabin, a paper ribbon shows the air
	cyh(rear, Vector3(x, y + 0.005, 1.6), Vector3(x + CW_, y + 0.005, 1.6), 0.09, SS, 8)
	cz(rear, x + 0.68, y + 0.03, 1.42, 1.58, 0.1, SS_D, 8)
	if moving() or night():
		var fl := 0.03 * sin(TAU * (mq() * 36.0 + n * 0.3))
		ln(rear, Vector3(x + 0.68, y + 0.05, 1.45), Vector3(x + 0.7 + fl, y + 0.09, 1.2), ORANGE)
	_cabin_life(S, n, x, y)
	if LSTATE == "idle" and night_n < 3:
		BRIGHT.append([x + 0.2, y + 0.3, 1.1, 30.0])
		SIGNS.append(func(Sx: Array) -> void: glow(M.part(Sx, 2), Vector3(x + 0.22, y + 0.3, 1.2), 1.6, Color(1.0, 0.8, 0.45, 0.3)))


## What a household has made of its 20 square metres: four furnishings, and the people at home.
static func _cabin_life(S: Array, n: int, x: float, y: float) -> void:
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	var kind: int = [0, 1, 2, 0, 3, 2, 1, 0, 3, 1][(n + n / 10 * 3) % 10]
	if n == 22:
		kind = 0
	var rug: Color = BLANK[hsh(n, 3) % 8]
	lockers(pt, x + 0.03, y + 0.88 - 0.0, 1, ROWC[n / 10].lightened(0.25), -1, 1.1)
	var home := LSTATE == "work" and hsh(n, 61) % 10 < 6
	var rx := x + 0.42
	var ry := y + 0.52
	pg(gm, [Vector3(rx, ry, 0.02), Vector3(rx + 0.5, ry, 0.02), Vector3(rx + 0.5, ry + 0.36, 0.02), Vector3(rx, ry + 0.36, 0.02)], rug.darkened(0.12))
	pg(gm, [Vector3(rx + 0.04, ry + 0.05, 0.025), Vector3(rx + 0.46, ry + 0.05, 0.025), Vector3(rx + 0.46, ry + 0.31, 0.025), Vector3(rx + 0.04, ry + 0.31, 0.025)], rug.lightened(0.16))
	match kind:
		0:                                          # family table with four chairs, a meal or homework on it
			table(pt, x + 0.62, x + 0.88, y + 0.58, y + 0.78)
			for c in [[0.55, 0.68, 0.0], [0.95, 0.68, PI], [0.75, 0.52, PI * 0.5], [0.75, 0.86, -PI * 0.5]]:
				chair(pt, x + c[0], y + c[1], c[2])
			for i in 3:
				cz(pt, x + 0.67 + 0.08 * i, y + 0.63 + 0.05 * (i % 2), 0.74, 0.8 + 0.06 * (i % 2), 0.07, [CWHITE, RED, HIVIS][i], 6)
			if home and n != 22:
				folk(S, x + 0.55, y + 0.68, 0.0, who(n * 4), p_sit(Vector3(2.8, -1.2, 2.6), Vector3(2.8, 1.2, 2.4 + 0.5 * sin(TAU * mq() * 6.0)), {"prop": "spoon"}))
				folk(S, x + 0.95, y + 0.68, PI, who(n * 4 + 1, n % 2 == 0), p_sit(Vector3(2.6, -1.0, 2.4), Vector3(2.6, 1.0, 2.6), {"prop": "book", "col": BLANK[n % 8]}))
		1:                                          # desk with a screen, bookshelf on the right
			table(pt, x + 0.86, x + 1.1, y + 0.52, y + 0.86)
			bx(pt, x + 1.03, x + 1.05, y + 0.6, y + 0.78, 0.8, 1.2, HAZ_K)
			pg(pt, [Vector3(x + 1.028, y + 0.61, 0.84), Vector3(x + 1.028, y + 0.77, 0.84), Vector3(x + 1.028, y + 0.77, 1.17), Vector3(x + 1.028, y + 0.61, 1.17)], SCREEN if lit() else HAZ_K, Vector3(-1, 0, 0))
			for i in 2:
				bx(pt, x + 0.9, x + 0.96, y + 0.55 + 0.2 * i, y + 0.62 + 0.2 * i, 0.74, 0.78, CWHITE)
			chair(pt, x + 0.74, y + 0.69, 0.0, BLANK[(n + 3) % 8])
			pot(pt, x + 0.5, y + 0.95, 0.9)
			if home:
				folk(S, x + 0.76, y + 0.69, 0.0, who(n * 4 + 2), p_sit(Vector3(3.2, -1.1, 2.3 + 0.3 * sin(TAU * mq() * 30.0)), Vector3(3.2, 1.1, 2.3 - 0.3 * sin(TAU * mq() * 30.0))))
		2:                                          # young family: cot with bars, play rug with blocks, low shelf
			bx(pt, x + 0.86, x + 1.1, y + 0.45, y + 0.6, 0.3, 0.42, CWHITE)
			for i in 5:
				ln(pt, Vector3(x + 0.86 + 0.06 * i, y + 0.605, 0.1), Vector3(x + 0.86 + 0.06 * i, y + 0.605, 0.85), PLY, Vector3(0, 1, 0))
			bx(pt, x + 0.86, x + 1.1, y + 0.595, y + 0.61, 0.8, 0.86, PLY)
			bx(pt, x + 1.09, x + 1.105, y + 0.45, y + 0.61, 0.1, 0.86, PLY)
			bx(pt, x + 0.9, x + 1.02, y + 0.48, y + 0.57, 0.42, 0.55, BLANK[2])
			for i in 5:
				bx(pt, x + 0.5 + 0.055 * i, x + 0.53 + 0.055 * i, y + 0.8 - 0.05 * (i % 3), y + 0.83 - 0.05 * (i % 3), 0.02, 0.16 + 0.12 * (i % 2), [RED, HIVIS, PERM, LEAF, ORANGE][i])
			bx(pt, x + 0.9, x + 1.1, y + 0.9, y + 1.0, 0.0, 0.5, PLY)
			if home:
				folk(S, x + 0.62, y + 0.68, PI * 0.25, who(n * 4 + 3, true), p_sit(Vector3(2.6, -1.4, 0.6), Vector3(2.8, 1.0, 0.8 + 0.6 * absf(sin(TAU * mq() * 6.0)))  , {"floor": true}))
				folk(S, x + 0.8, y + 0.72, PI, who(n * 4 + 1), p_stand(Vector3(2.2, -0.8, 1.6 + 0.4 * sin(TAU * mq() * 3.0)), Vector3(2.0, 1.0, 1.4)))
		3:                                          # elders: armchairs, side table, wall radio, a rug
			for c in [0.52, 0.92]:
				bx(pt, x + c, x + c + 0.17, y + 0.62, y + 0.8, 0.0, 0.42, BLANK[(n + 1) % 8])
				bx(pt, x + c, x + c + 0.17, y + 0.6, y + 0.64, 0.42, 0.95, BLANK[(n + 1) % 8].darkened(0.1))
				for d in [0.0, 0.145]:
					bx(pt, x + c + d, x + c + d + 0.025, y + 0.62, y + 0.8, 0.42, 0.62, PLY)
			table(pt, x + 0.73, x + 0.87, y + 0.66, y + 0.8, PLY_D, 0.5)
			cz(pt, x + 0.8, y + 0.73, 0.5, 0.72, 0.1, CWHITE, 8)
			pot(pt, x + 1.08, y + 0.95, 1.2)
			if home:
				folk(S, x + 0.605, y + 0.72, PI * 0.5, who(n * 4 + 2, false, true), p_sit(Vector3(2.4, -1.0, 2.2), Vector3(2.4, 1.0, 2.2), {"prop": "book", "col": BLANK[(n + 5) % 8]}))


# ------------------------------------------------------------------ berth racks (single residents)
## One steel rack: three berths one over the other with lamp, vent, curtain and a red folding step at each; locker drawers under.
static func rack3(S: Array, n: int, x: float, y: float) -> void:
	if BSTAGE < 2 or not seen(x + 0.3, y + 0.2, 1.3):
		return
	REC_SRC = "berth rack %d" % n
	var pt := M.part(S, 1)
	var d := 0.235
	for p in [x, x + RACK_W - 0.018]:
		bx(pt, p, p + 0.018, y, y + d, 0.0, 2.72 if BSTAGE >= 3 else 0.3, CREAM.darkened(0.12))
	if BSTAGE < 3:
		return
	bx(pt, x, x + RACK_W, y, y + 0.012, 0.0, 2.72, CREAM.darkened(0.22))
	bx(pt, x, x + RACK_W, y, y + d, 2.68, 2.75, CREAM.darkened(0.1))
	for t in 3:
		var z := 0.22 + TIER * t
		var q := M.part(S, 1, 0.03 * t)
		bx(q, x + 0.018, x + RACK_W - 0.018, y + 0.012, y + d, z - 0.13, z, CREAM)
		ln(q, Vector3(x + 0.27, y + d + 0.002, z - 0.17), Vector3(x + 0.27, y + d + 0.002, z - 0.02), CREAM.darkened(0.35), Vector3(0, 1, 0))
		bx(q, x + 0.025, x + RACK_W - 0.025, y + 0.02, y + d - 0.01, z, z + 0.12, Color8(236, 234, 224) if BSTAGE < 4 else Color8(196, 196, 188))
		if BSTAGE < 4:
			continue
		var k := hsh(n, t * 3 + 1)
		var asleep: bool = LSTATE == "work" and k % 10 < 3 or LSTATE == "idle" and k % 10 < 8
		if n == 34 and t == 1 and LSTATE == "work":     # the bed that is being made (g13_life_residential.gd)
			continue
		var rc: Color = RACKC[n / 10]
		var bl := rc.lightened(0.06 + 0.08 * (k % 3))
		var on := lit() and (LSTATE == "work" and not asleep and k % 3 != 1 or LSTATE == "idle" and k % 7 == 1)
		# the berth's lining: lamplit or dark, a shelf and a photograph at the head end
		pg(q, [Vector3(x + 0.03, y + 0.014, z + 0.13), Vector3(x + RACK_W - 0.03, y + 0.014, z + 0.13), Vector3(x + RACK_W - 0.03, y + 0.014, z + 0.66), Vector3(x + 0.03, y + 0.014, z + 0.66)],
			Color8(172, 140, 92) if on else Color8(58, 58, 58), Vector3(0, 1, 0))
		bx(q, x + 0.035, x + 0.11, y + 0.05, y + d - 0.05, z + 0.12, z + 0.2, Color8(204, 202, 190))
		if asleep:
			sleeper(q, x + 0.11, y + d * 0.52, z + 0.12, PI, who(n * 3 + t + 7), bl, sin(TAU * (mq() * 6.0 + k * 0.1)))
		else:
			bx(q, x + 0.15, x + RACK_W - 0.03, y + 0.02, y + d - 0.004, z + 0.06, z + 0.16, bl)
			bx(q, x + 0.15, x + 0.185, y + 0.02, y + d - 0.002, z + 0.06, z + 0.18, bl.lightened(0.3))
		bx(q, x + 0.05, x + 0.1, y + 0.014, y + 0.03, z + 0.52, z + 0.6, WARM if on else SS_D)
		if LSTATE == "idle" and on:
			BRIGHT.append([x + 0.2, y + d, z + 0.35, 11.0])
		# curtain on its rail: drawn over the foot half while someone sleeps, else pushed to the foot end
		var g := M.part(S, 1, 0.05 + 0.03 * t)
		var c0 := 0.3 if asleep else 0.485
		pg(g, [Vector3(x + c0, y + d + 0.004, z + 0.04), Vector3(x + RACK_W - 0.02, y + d + 0.004, z + 0.04), Vector3(x + RACK_W - 0.02, y + d + 0.004, z + 0.64), Vector3(x + c0, y + d + 0.004, z + 0.64)], rc, Vector3(0, 1, 0))
		if asleep:
			for f in [0.36, 0.44]:
				ln(g, Vector3(x + f, y + d + 0.006, z + 0.06), Vector3(x + f, y + d + 0.006, z + 0.6), rc.darkened(0.16), Vector3(0, 1, 0))
		ln(g, Vector3(x + 0.02, y + d + 0.006, z + 0.66), Vector3(x + RACK_W - 0.02, y + d + 0.006, z + 0.66), SS, Vector3(0, 1, 0))
		if t > 0:                                   # red step
			bx(g, x + 0.2, x + 0.27, y + d, y + d + 0.035, z - 0.34, z - 0.27, RED)
			for f in [0.205, 0.265]:
				ln(g, Vector3(x + f, y + d + 0.004, z - 0.3), Vector3(x + f, y + d + 0.004, z - 0.06), SS, Vector3(0, 1, 0))
		elif hsh(n, 77) % 3 != 0:                   # shoes under the lowest berth
			for f in [0.36, 0.4]:
				bx(g, x + f, x + f + 0.025, y + d + 0.03, y + d + 0.09, 0.0, 0.1, [HAZ_K, PLY_D, STEEL_D][n % 3])


## The four rack rows with their end panels (row letter bars, air riser, extinguisher).
static func racks(S: Array) -> void:
	for r in 4:
		for i in 10:
			rack3(S, r * 10 + i, RACK_X + RACK_W * i, RACK_Y[r])
		if BSTAGE < 3:
			continue
		var pt := M.part(S, 1)
		var x := RACK_X + RACK_W * 10
		var y: float = RACK_Y[r]
		bx(pt, x, x + 0.03, y, y + 0.235, 0.0, 2.75, CREAM.darkened(0.05))
		for k in r + 1:
			bx(pt, x + 0.03, x + 0.034, y + 0.04 + 0.05 * k, y + 0.07 + 0.05 * k, 1.7, 2.2, ROWC[1])
		rod(pt, Vector3(x + 0.07, y + 0.19, 0.0), Vector3(x + 0.07, y + 0.19, 2.75), 0.09, SS)
		cz(pt, x + 0.09, y + 0.08, 0.5, 1.05, 0.09, RED, 8)
		rod(pt, Vector3(RACK_X, y + 0.05, 2.86), Vector3(x + 0.07, y + 0.05, 2.86), 0.09, SS)


# ------------------------------------------------------------------ washhouse: 20 toilets, 20 showers, 20 basins for the 120 in the racks
static func washhouse(S: Array) -> void:
	REC_SRC = "washhouse"
	if BSTAGE < 2:
		return
	var x0: float = WASH[0]
	var x1: float = WASH[1]
	var y0: float = WASH[2]
	var y1: float = WASH[3]
	var b := M.part(S, 1, -0.3)
	var hh := 1.9 if BSTAGE >= 3 else 0.12
	wall(b, Vector2(x0, y0), Vector2(x1, y0), hh, TILE_W)
	wall(b, Vector2(x0, y0), Vector2(x0, y1), minf(hh, 1.2), TILE_W)
	if BSTAGE < 3:
		return
	for row in 2:
		var ry: float = [y0 + 0.03, y0 + 1.62][row]
		if row == 1:
			wall(b, Vector2(x0 + 0.02, ry), Vector2(x1 - 0.35, ry), 1.3, TILE_W)
		for i in 20:
			if row == 1 and i >= 18:
				continue
			_stall(S, x0 + 0.03 + 0.203 * i, ry, i < 10, row * 20 + i)
	# basins: a trough back to back on a low wall, ten taps a side, mirrors on the wall
	var pt := M.part(S, 1)
	var by := y0 + 1.02
	bx(pt, x0 + 0.5, x1 - 0.5, by - 0.13, by + 0.13, 0.55, 0.72, CWHITE)
	bx(pt, x0 + 0.5, x1 - 0.5, by - 0.02, by + 0.02, 0.0, 1.35, TILE_W)
	bx(pt, x0 + 0.5, x1 - 0.5, by - 0.02, by + 0.02, 1.35, 1.42, CAP)
	for i in 10:
		var x := x0 + 0.62 + 0.32 * i
		if BSTAGE < 4:
			continue
		pg(pt, [Vector3(x - 0.1, by + 0.022, 0.9), Vector3(x + 0.1, by + 0.022, 0.9), Vector3(x + 0.1, by + 0.022, 1.3), Vector3(x - 0.1, by + 0.022, 1.3)], Color8(150, 206, 224) if lit() else Color8(66, 86, 96), Vector3(0, 1, 0))
		cz(pt, x, by + 0.085, 0.7, 0.725, 0.15, Color8(116, 158, 172), 8)
		ln(pt, Vector3(x, by + 0.03, 0.86), Vector3(x, by + 0.07, 0.86), SS)
		if LSTATE == "work" and i in [2, 4, 7]:
			ln(pt, Vector3(x, by + 0.08, 0.84), Vector3(x, by + 0.08, 0.73), Color8(200, 236, 250))
	grate(S, x0 + 0.4, x1 - 0.4, by + 0.32, by + 0.38)
	var g := M.part(S, 1, 0.1)
	wall(g, Vector2(x0, y1), Vector2(x0 + 1.6, y1), 0.5, TILE_W)
	wall(g, Vector2(x0 + 2.2, y1), Vector2(x1, y1), 0.5, TILE_W)
	wall(g, Vector2(x1, y0), Vector2(x1, y0 + 0.75), 0.9, TILE_W)
	wall(g, Vector2(x1, y0 + 1.35), Vector2(x1, y1), 0.7, TILE_W)


## One cubicle 0.8 m wide: a toilet behind a door, or a shower behind a curtain.
static func _stall(S: Array, x: float, y: float, wc: bool, n: int) -> void:
	if not seen(x, y, 1.0):
		return
	var pt := M.part(S, 1)
	var h := 0.8                                    # cut low, so that the toilets and trays show; curtains hang from a rail
	bx(pt, x, x + 0.012, y, y + 0.32, 0.1, h, Color8(196, 212, 214))
	if n % 20 in [9, 17, 19]:
		bx(pt, x + 0.203, x + 0.215, y, y + 0.32, 0.1, h, Color8(196, 212, 214))
	if BSTAGE < 4:
		return
	var k := hsh(n, 5) % 10
	var busy: bool = LSTATE == "work" and k < 4
	if wc:
		cz(pt, x + 0.1, y + 0.13, 0.0, 0.42, 0.15, CWHITE, 8, 0.2)
		bx(pt, x + 0.055, x + 0.15, y + 0.01, y + 0.05, 0.42, 0.95, CWHITE)
		var col := Color8(72, 128, 168) if n < 20 else Color8(204, 104, 88)
		if busy:
			bx(pt, x + 0.012, x + 0.203, y + 0.31, y + 0.325, 0.15, h, col)
			bx(pt, x + 0.15, x + 0.18, y + 0.325, y + 0.33, 0.5, 0.65, RED)
		else:                                       # door swung in, the toilet shows
			bx(pt, x + 0.188, x + 0.203, y + 0.14, y + 0.325, 0.15, h, col)
	else:
		bx(pt, x + 0.012, x + 0.203, y, y + 0.32, 0.0, 0.06, Color8(132, 176, 186))
		rod(pt, Vector3(x + 0.1, y + 0.02, 0.9), Vector3(x + 0.1, y + 0.02, 1.8), 0.03, SS)
		rod(pt, Vector3(x + 0.1, y + 0.02, 1.8), Vector3(x + 0.1, y + 0.08, 1.75), 0.07, SS)
		dot(pt, x + 0.08, y + 0.03, 1.0, RED)
		dot(pt, x + 0.13, y + 0.03, 1.0, PERM)
		ln(pt, Vector3(x, y + 0.322, 1.53), Vector3(x + 0.21, y + 0.322, 1.53), SS)
		if busy:                                    # curtain drawn, water and steam
			pg(pt, [Vector3(x + 0.014, y + 0.32, 0.25), Vector3(x + 0.2, y + 0.32, 0.25), Vector3(x + 0.2, y + 0.32, 1.5), Vector3(x + 0.014, y + 0.32, 1.5)], Color8(236, 226, 190) if n % 2 == 0 else Color8(150, 200, 206), Vector3(0, 1, 0))
			for i in 3:
				ln(pt, Vector3(x + 0.05 + 0.05 * i, y + 0.322, 0.27), Vector3(x + 0.05 + 0.05 * i, y + 0.322, 1.48), Color8(120, 140, 136), Vector3(0, 1, 0))
			var q := M.part(S, 2)
			for i in 3:
				var u := fposmod(mq() * 8.0 + i / 3.0 + n * 0.13, 1.0)
				glow(q, Vector3(x + 0.1 + 0.05 * u, y + 0.14, 1.6 + 1.1 * u), 0.35 + 0.4 * u, Color(0.92, 0.96, 0.98, 0.3 * (1.0 - u)))
		else:
			bx(pt, x + 0.17, x + 0.2, y + 0.3, y + 0.325, 0.25, 1.5, Color8(236, 226, 190))


## Two hot-water cylinders, pump and mixing valve; a red and a blue pipe to the washhouse and the laundry.
static func hot_water(S: Array) -> void:
	REC_SRC = "hot water plant"
	plinth(S, 7.35, 8.65, 7.35, 8.05, 0.15)
	if BSTAGE < 3:
		return
	for i in 2:
		var x := 7.65 + 0.62 * i
		var pt := M.part(S, 1)
		cz(pt, x, 7.7, 0.15, 2.2, 0.85, Color8(196, 98, 62), 16)
		cz(pt, x, 7.7, 2.2, 2.45, 0.85, Color8(176, 86, 54), 16, 0.4)
		for z in [0.5, 1.9]:
			ringz(pt, x, 7.7, z, 0.88, SS_D)
		gauge(pt, x + 0.05, 7.93, 1.45, 0.2)
		bx(pt, x - 0.03, x + 0.03, 7.9, 7.93, 0.55, 0.95, lc(Color8(255, 150, 60)) if LSTATE != "idle" else Color8(255, 150, 60))
	pipe(S, [Vector3(7.65, 7.7, 2.5), Vector3(7.65, 7.7, 2.75), Vector3(8.8, 7.7, 2.75), Vector3(8.8, 7.7, 1.98), Vector3(8.95, 7.7, 1.98)], RED, 0.09)
	pipe(S, [Vector3(8.27, 7.7, 2.5), Vector3(8.27, 7.7, 2.75)], RED, 0.09, false)
	pipe(S, [Vector3(7.05, 8.35, 0.35), Vector3(8.8, 8.35, 0.35), Vector3(8.8, 8.35, 0.9), Vector3(8.95, 8.35, 0.9)], PERM, 0.09)
	pipe(S, [Vector3(7.65, 7.95, 0.35), Vector3(7.65, 8.35, 0.35)], PERM, 0.08, false)
	pipe(S, [Vector3(8.27, 7.95, 0.35), Vector3(8.27, 8.35, 0.35)], PERM, 0.08, false)
	pump(S, 7.05, 8.35, PUMPB, 0.45, true)


# ------------------------------------------------------------------ laundry
const LINES_Y := [12.35, 12.75, 13.15]
const HER_X := 9.75                                # west end and y of the short line
const HER_Y := 12.62
const TUB := Vector2(10.1, 10.42)          # the washer the resident empties (its door's middle)


static func laundry(S: Array, hung := 1.0, wash_open := 0.0, load := 0.0) -> void:
	REC_SRC = "laundry"
	if BSTAGE < 2:
		return
	var x0: float = LAUN[0]
	var x1: float = LAUN[1]
	var y0: float = LAUN[2]
	var y1: float = LAUN[3]
	var b := M.part(S, 1, -0.3)
	wall(b, Vector2(x0, y0), Vector2(x1, y0), 1.3 if BSTAGE >= 3 else 0.12, Color8(196, 206, 196))
	wall(b, Vector2(x0, y0), Vector2(x0, y1), 0.8 if BSTAGE >= 3 else 0.12, Color8(196, 206, 196))
	if BSTAGE < 3:
		return
	for i in 14:
		_washer(S, x0 + 0.08 + 0.185 * i, y0 + 0.04, i, wash_open if i == 5 else 0.0, load if i == 5 else 1.0)
	var pt := M.part(S, 1)
	# drying cabinets, stacked two high, with a fan grille
	for i in 5:
		var x := x0 + 2.8 + 0.25 * i
		bx(pt, x, x + 0.24, y0 + 0.04, y0 + 0.26, 0.0, 1.75, CWHITE)
		for z in [0.42, 1.28]:
			_port(pt, x + 0.12, y0 + 0.263, z, 0.3, Color8(150, 92, 60) if moving() else Color8(60, 58, 56), i + int(z * 3.0), true)
		bx(pt, x + 0.02, x + 0.22, y0 + 0.262, y0 + 0.266, 0.82, 0.9, lc(Color8(255, 170, 70)))
	if BSTAGE < 4:
		return
	# folding table with piles, an ironing board, wheeled baskets
	table(pt, x0 + 2.55, x0 + 3.55, y0 + 1.0, y0 + 1.3)
	for i in 7:
		bx(pt, x0 + 2.6 + 0.13 * i, x0 + 2.69 + 0.13 * i, y0 + 1.05, y0 + 1.2, 0.74, 0.86 + 0.09 * (hsh(i, 2) % 4), BLANK[(i * 3) % 8])
	bx(pt, x0 + 0.35, x0 + 0.72, y0 + 1.12, y0 + 1.21, 0.86, 0.92, Color8(150, 176, 190))
	for d in [[0.42, 0.62], [0.62, 0.42]]:
		rod(pt, Vector3(x0 + d[0], y0 + 1.16, 0.86), Vector3(x0 + d[1], y0 + 1.16, 0.0), 0.04, STEEL_D)
	for i in 3:
		basket(pt, x0 + 1.95 + 0.0 * i + [0.0, 1.75, 1.95][i], y0 + [0.62, 0.62, 1.55][i], [0.7, 0.4, 0.9][i])
	# drying lines on steel frames: sheets, shirts, trousers, socks
	for r in 3:
		var y: float = LINES_Y[r]
		for x in [x0 + 2.15, x0 + 3.95]:
			rod(pt, Vector3(x, y, 0.0), Vector3(x, y, 1.75), 0.05, STEEL_L)
		ln(pt, Vector3(x0 + 2.15, y, 1.72), Vector3(x0 + 3.95, y, 1.72), CWHITE)
		var x := x0 + 2.22
		var i := 0
		while x < x0 + 3.72:
			var wd: float = [0.3, 0.14, 0.1, 0.14, 0.24][hsh(i, r) % 5]
			garment(S, x, y, wd, hsh(i, r + 3), r)
			x += wd + 0.05
			i += 1
	# the short line of the laundry loop: a towel that stays and two shirts that come and go
	for x in [HER_X, HER_X + 1.15]:
		rod(pt, Vector3(x, HER_Y, 0.0), Vector3(x, HER_Y, 1.75), 0.05, STEEL_L)
	ln(pt, Vector3(HER_X, HER_Y, 1.72), Vector3(HER_X + 1.15, HER_Y, 1.72), CWHITE)
	garment(S, HER_X + 0.78, HER_Y, 0.24, 7, 1)
	for k in 2:
		if hung > float(k):
			garment(S, HER_X + 0.12 + 0.28 * k, HER_Y, 0.16, 11 + 9 * k, 0, minf(1.0, hung - k))


## A piece of washing on a line; it sways a little in the air from the duct. drop 0..1 = still being hung.
static func garment(S: Array, x: float, y: float, wd: float, k: int, r: int, drop := 1.0) -> void:
	if not seen(x, y, 1.0):
		return
	var pt := M.part(S, 1, 0.02)
	var c: Color = (BLANK + TOPS)[k % 16]
	var sw := (0.018 * sin(TAU * (mq() * 9.0 + x * 0.7 + r * 0.2)) if moving() else 0.0)
	var ln_ := (1.15 if wd > 0.22 else (0.72 if wd > 0.12 else 0.85)) * drop
	var top := 1.7
	if wd > 0.12 and wd < 0.22:                     # shirt: sleeves out at the shoulders
		pg(pt, [Vector3(x - 0.03, y, top), Vector3(x + wd + 0.03, y, top), Vector3(x + wd + 0.05, y, top - 0.3 * drop), Vector3(x - 0.05, y, top - 0.3 * drop)], c.darkened(0.12), Vector3(0, 1, 0))
	if wd <= 0.12:                                  # trousers
		for d in [0.0, 0.055]:
			pg(pt, [Vector3(x + d, y, top), Vector3(x + d + 0.045, y, top), Vector3(x + d + 0.045, y + sw, top - ln_), Vector3(x + d, y + sw, top - ln_)], c.darkened(0.3), Vector3(0, 1, 0))
	else:
		pg(pt, [Vector3(x, y, top), Vector3(x + wd, y, top), Vector3(x + wd, y + sw, top - ln_), Vector3(x, y + sw, top - ln_)], c, Vector3(0, 1, 0))
		ln(pt, Vector3(x + wd * 0.35, y + 0.003, top - 0.1), Vector3(x + wd * 0.35, y + sw + 0.003, top - ln_), c.darkened(0.2), Vector3(0, 1, 0))
		if wd > 0.22:
			ln(pt, Vector3(x, y + sw + 0.003, top - ln_ + 0.12), Vector3(x + wd, y + sw + 0.003, top - ln_ + 0.12), c.lightened(0.35), Vector3(0, 1, 0))
	for d in [0.02, wd - 0.02]:
		dot(pt, x + d, y + 0.004, top + 0.03, HIVIS)


static func basket(pt: Dictionary, x: float, y: float, fill: float) -> void:
	bx(pt, x, x + 0.17, y, y + 0.13, 0.1, 0.55, Color8(214, 206, 180))
	for i in 3:
		ln(pt, Vector3(x + 0.03 + 0.05 * i, y + 0.132, 0.14), Vector3(x + 0.03 + 0.05 * i, y + 0.132, 0.5), Color8(150, 140, 112), Vector3(0, 1, 0))
	for i in int(6 * fill):
		cz(pt, x + 0.04 + 0.045 * (i % 3), y + 0.04 + 0.05 * (i / 3), 0.55, 0.62 + 0.05 * (i % 2), 0.12, TOPS[(i * 3) % 8], 6, 0.05)


## A round machine door on a +y face: ring, glass, clothes tumbling inside.
static func _port(pt: Dictionary, x: float, y: float, z: float, r: float, inside: Color, n: int, run: bool) -> void:
	var disc := func(rr: float, dy: float, c: Color) -> void:
		var pts: Array = []
		for i in 12:
			pts.append(Vector3(x + cos(TAU * i / 12.0) * rr / 4.0, y + dy, z + sin(TAU * i / 12.0) * rr))
		pg(pt, pts, c, Vector3(0, 1, 0))
	disc.call(r, 0.001, SS)
	disc.call(r * 0.72, 0.002, inside)
	if run and moving():
		for i in 3:
			var a := TAU * (mq() * 24.0 + i / 3.0 + n * 0.17)
			dot(pt, x + cos(a) * r * 0.42 / 4.0, y + 0.003, z + sin(a) * r * 0.42, TOPS[(n + i * 3) % 8])


## Front-loading washer 0.7 m wide; open 0..1 swings the door, load = washing still in the drum.
static func _washer(S: Array, x: float, y: float, n: int, open := 0.0, load := 1.0) -> void:
	if not seen(x, y, 0.5):
		return
	var pt := M.part(S, 1)
	bx(pt, x, x + 0.175, y, y + 0.18, 0.0, 0.98, CWHITE)
	bx(pt, x + 0.01, x + 0.165, y + 0.18, y + 0.184, 0.8, 0.94, Color8(92, 120, 134))
	dot(pt, x + 0.13, y + 0.187, 0.87, lc(Color8(100, 230, 120)) if n % 4 != 3 else SS)
	bx(pt, x + 0.02, x + 0.06, y + 0.184, y + 0.187, 0.83, 0.91, CWHITE)
	var run := n % 4 != 3 and open <= 0.0 and n != 5
	_port(pt, x + 0.088, y + 0.182, 0.42, 0.27, Color8(70, 130, 160) if run and moving() else Color8(40, 48, 54), n, run)
	if n == 5 and load > 0.0:
		for i in int(ceil(load * 4.0)):
			dot(pt, x + 0.06 + 0.016 * i, y + 0.186, 0.34 + 0.04 * (i % 2), TOPS[(i * 3) % 8])
	if open > 0.0:
		var a := open * 1.7
		var hx := x + 0.02
		pg(pt, [Vector3(hx, y + 0.186, 0.2), Vector3(hx + cos(a) * 0.13, y + 0.186 + sin(a) * 0.13, 0.2), Vector3(hx + cos(a) * 0.13, y + 0.186 + sin(a) * 0.13, 0.66), Vector3(hx, y + 0.186, 0.66)], Color8(176, 196, 204), Vector3.ZERO)


# ------------------------------------------------------------------ ventilation
const DUCT_Z := 4.95


## The floor's air: unit in the south-west corner, main duct on the two back walls, one branch over the cross corridor.
static func ventilation(S: Array) -> void:
	REC_SRC = "ventilation"
	plinth(S, 0.4, 3.5, 12.55, 13.6, 0.2)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var g := Color8(120, 156, 142)
	var secs := [[0.45, 1.1], [1.1, 1.75], [1.75, 2.45], [2.45, 3.4]]
	for i in 4:
		bx(pt, secs[i][0], secs[i][1] - 0.02, 12.65, 13.5, 0.2, 2.1, [g, g.lightened(0.12), g, g.lightened(0.06)][i])
		for e in [[0.06, 0.4], [0.06, 1.95]]:
			ln(pt, Vector3(secs[i][0] + e[0], 13.502, e[1]), Vector3(secs[i][1] - 0.08, 13.502, e[1]), g.darkened(0.4), Vector3(0, 1, 0))
		bx(pt, secs[i][1] - 0.14, secs[i][1] - 0.1, 13.5, 13.53, 1.0, 1.35, HAZ_K)
	bx(pt, 0.45, 3.38, 12.65, 13.5, 2.1, 2.2, g.darkened(0.25))
	for k in 7:                                     # louvred intake on the +x end
		ln(pt, Vector3(3.382, 12.72, 0.5 + 0.2 * k), Vector3(3.382, 13.43, 0.5 + 0.2 * k), HAZ_K, Vector3(1, 0, 0))
	for k in 5:                                     # filter bags behind an inspection window
		bx(pt, 2.55 + 0.13 * k, 2.63 + 0.13 * k, 13.5, 13.51, 0.6, 1.5, Color8(232, 226, 196))
	# coil: hot and chilled pipes
	for k in 2:
		rod(pt, Vector3(1.95 + 0.2 * k, 13.55, 0.2), Vector3(1.95 + 0.2 * k, 13.55, 1.5), 0.09, [RED, PERM][k])
	# fan behind a round guard: blades turn
	var c := Vector3(0.78, 13.505, 1.15)
	var ring: Array = []
	for i in 14:
		ring.append(c + Vector3(cos(TAU * i / 14.0) * 0.17, 0.0, sin(TAU * i / 14.0) * 0.62))
	pg(pt, ring, Color8(34, 40, 42), Vector3(0, 1, 0))
	var on := moving() or night()
	for i in 5:
		var a := TAU * ((WPH * 60.0 if on else 0.1) + i / 5.0)
		pg(pt, [c + Vector3(0, 0.002, 0), c + Vector3(cos(a) * 0.15, 0.002, sin(a) * 0.56), c + Vector3(cos(a + 0.5) * 0.15, 0.002, sin(a + 0.5) * 0.56)], SS, Vector3(0, 1, 0))
	for i in 14:
		ln(pt, ring[i] + Vector3(0, 0.004, 0), ring[(i + 1) % 14] + Vector3(0, 0.004, 0), HIVIS)
	panel(S, 3.6, 3.95, 13.5, 1.7)
	if BSTAGE < 4:
		return
	var q := M.part(S, 1)
	var col := Color8(188, 194, 192)
	bx(q, 0.62, 1.0, 12.85, 13.25, 2.2, DUCT_Z + 0.3, col)
	_duct(q, Vector3(0.62, 13.05, DUCT_Z), Vector3(0.3, 13.05, DUCT_Z), col)
	_duct(q, Vector3(0.3, 13.05, DUCT_Z), Vector3(0.3, 0.3, DUCT_Z), col)
	_duct(q, Vector3(0.3, 0.3, DUCT_Z), Vector3(19.4, 0.3, DUCT_Z), col)
	var bxx := 12.92
	var br := M.part(S, 2)
	_duct(br, Vector3(bxx, 0.5, DUCT_Z), Vector3(bxx, 13.3, DUCT_Z), col, 0.26)
	for y in [1.75, 5.15, 7.05, 10.08, 13.2]:
		rod(q, Vector3(bxx + 0.09, y, 0.0), Vector3(bxx + 0.09, y, DUCT_Z), 0.07, STEEL_D)
		rod(q, Vector3(bxx - 0.09, y, DUCT_Z - 0.32), Vector3(bxx + 0.09, y, DUCT_Z - 0.32), 0.07, STEEL_D)
	for y in [1.0, 2.8, 4.6, 6.3, 8.0, 9.4, 11.0, 12.4]:
		bx(br, bxx + 0.065, bxx + 0.08, y - 0.12, y + 0.12, DUCT_Z - 0.16, DUCT_Z + 0.16, HAZ_K)
		for k in 2:
			ln(br, Vector3(bxx + 0.082, y - 0.1, DUCT_Z - 0.08 + 0.13 * k), Vector3(bxx + 0.082, y + 0.1, DUCT_Z - 0.08 + 0.13 * k), SS)
		if on:
			var a := 0.05 * sin(TAU * (mq() * 30.0 + y))
			ln(br, Vector3(bxx + 0.085, y, DUCT_Z - 0.1), Vector3(bxx + 0.22, y + a, DUCT_Z - 0.35 + a * 2.0), ORANGE)
	for r in 3:                                     # each row's own pipe drops from the branch
		rod(q, Vector3(bxx, ROW_Y[r] + 0.005, 1.6), Vector3(bxx, ROW_Y[r] + 0.005, DUCT_Z - 0.2), 0.09, SS)
		cyh(q, Vector3(12.6, ROW_Y[r] + 0.005, 1.6), Vector3(13.2, ROW_Y[r] + 0.005, 1.6), 0.09, SS, 8)


static func _duct(pt: Dictionary, a: Vector3, b: Vector3, col: Color, r := 0.3) -> void:
	cyh(pt, a, b, r, col, 10)
	var n := int(a.distance_to(b) / 1.0)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		cyh(pt, p, p + (b - a).normalized() * 0.03, r + 0.05, col.darkened(0.25), 10)
