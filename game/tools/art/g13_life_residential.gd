extends "res://tools/art/g13_life_residential_parts.gd"
## LIFE POP-04 residential quarters, a whole floor: homes for 240. North of the aisle three rows of ten family cabins (30 x 4
## = 120 berths), south of it four rows of ten three-high berth racks (40 x 3 = 120), a washhouse, a laundry, a common room,
## a store with mending tables and the floor's own ventilation. Furniture: g13_life_residential_parts.gd, people: _folk.gd.

const N := -PI * 0.5
const SOUTH := PI * 0.5
static var LAID: Array = []
static var TORCHES: Array = []     # power cut, design sheet: [x, y, radius px] of what each torch shows


static func spec() -> Dictionary:
	return {
		"name": "RESIDENTIAL QUARTERS - HOMES FOR 240", "file": "life_residential", "key": 0.3,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - A 1.8 M PERSON IS 18 PX - EVERY ONE OF THE 240 BERTHS IS DRAWN - ALL NUMBERS PROVISIONAL",
		"paint": LAID, "hall": _hall_life, "bunker_fixtures": true, "worker_s": 24.0,
		"tubes": [{"kind": "room", "axis": "w", "rect": [-1.5, 0.0, 7.0, 8.0], "gate": [7, 8], "hd": 3.0, "build": _lay}],
		"lamps": [[5.6, 5.0], [13.01, 1.75], [13.01, 5.15], [13.01, 10.08], [8.7, 11.0], [19.4, 6.0], [4.0, 12.4]],
		"machines": [
			{"title": "FAMILY CABINS - BUNKS, WET CELL, TABLE, AIR PIPE", "at": [9.1, 4.4, 0.9], "size": [280, 160]},
			{"title": "CABIN ROWS 1 AND 2 UNDER THE DAYLIGHT PANELS", "at": [15.6, 1.5, 1.6], "size": [280, 190]},
			{"title": "THREE-HIGH BERTH RACKS - LAMP, VENT, CURTAIN, STEP", "at": [15.6, 9.7, 1.3], "size": [280, 190]},
			{"title": "WASHHOUSE - TOILETS, SHOWERS, BASINS + HOT WATER", "at": [10.2, 8.4, 0.9], "size": [300, 180]},
			{"title": "LAUNDRY - WASHERS, DRYERS, LINES", "at": [11.0, 11.8, 0.9], "size": [280, 180]},
			{"title": "COMMON ROOM - SOFAS, TEA COUNTER, PLAY MAT", "at": [6.4, 11.3, 0.9], "size": [280, 190]},
			{"title": "STORE AND MENDING TABLES", "at": [16.7, 12.7, 0.9], "size": [280, 160]},
			{"title": "AIR UNIT - INTAKE, FILTERS, COIL, FAN, DUCT", "at": [1.9, 12.9, 1.8], "size": [220, 150]},
		],
		"posts": 0,
		"cycles": [
			{"id": "laundry", "s": 24.0, "title": "DOING THE LAUNDRY - TAKES DOWN TWO DRY SHIRTS, STORES THEM, EMPTIES THE WASHER, HANGS THE WET ONES", "at": [9.95, 11.75, 0.9], "size": [130, 116]},
			{"id": "bed_maker", "s": 24.0, "title": "MAKING THE BED (MIDDLE BERTH) - PUSHES THE BLANKET BACK, SHAKES THE PILLOW, SMOOTHS THE SHEET, PULLS THE BLANKET UP", "at": [16.4, 11.3, 1.1], "size": [110, 84]},
			{"id": "shift_worker", "s": 24.0, "title": "HOME FROM THE SHIFT - LIFT TO CABIN WITH THE TOOL BAG, A DRINK, BACK TO THE LIFT", "at": [6.3, 4.6, 0.9], "size": [130, 100]},
			{"id": "washing", "s": 24.0, "title": "AT THE BASIN - BRUSHES TEETH, BENDS AND RINSES, DRIES THE FACE", "at": [10.9, 8.35, 0.9], "size": [110, 84]},
			{"id": "child", "s": 24.0, "title": "CHILD ON THE PLAY MAT - PUSHES THE TRUCK TO THE TOWER, STACKS THREE BLOCKS, TAKES THEM DOWN, PUSHES IT BACK", "at": [5.3, 12.7, 0.5], "size": [120, 84]},
		],
		"steps": [
			"30 CABINS OF 4: TWO DOUBLE BUNKS, A TABLE OR DESK, LOCKERS AND THEIR OWN WET CELL, FOR FAMILIES AND ELDERS (120 PEOPLE)",
			"40 STEEL RACKS OF 3 BERTHS WITH LAMP, VENT AND CURTAIN FOR SINGLE RESIDENTS (120 PEOPLE): NOBODY SHARES A BED",
			"THREE SHIFTS: ABOUT A THIRD SLEEPS BEHIND DRAWN CURTAINS, A THIRD IS AT WORK ON OTHER FLOORS, A THIRD IS UP AND AT HOME",
			"THE AIR UNIT DRAWS HALL AIR THROUGH FILTERS AND A COIL; THE DUCT CARRIES IT OVER THE CORRIDORS AND A PIPE RUNS TO EVERY ROW: THE ORANGE RIBBONS BLOW",
			"TWO CYLINDERS HEAT WATER FOR THE WASHHOUSE (20 TOILETS, 18 SHOWERS, 20 BASINS) AND THE LAUNDRY",
			"EVERY CABIN AND RACK OPENS ON A CORRIDOR 3 M WIDE THAT LEADS TO THE AISLE, THE LIFT AND THE STAIRS",
		],
	}


## Where residents go (written into the game's manifest for POP-02). Way points lie on tiles people can walk to from the lift; from there on it is
## straight lines clear of furniture (tools/art/g13_life_residential_ways.gd checks them).
## Doorways, [x, y, way x, way y, room]: along x at the way point's y, then straight in.
static func doors() -> Array:
	var out: Array = []
	for n in 30:
		var at := Vector2(COL_X[(n / 5) % 2] + CW_ * (n % 5) + 0.64, ROW_Y[n / 10] + CD_)
		out.append([at.x, at.y, at.x, at.y + 0.25, "cabin %d" % n])
	out.append([WASH[1], WASH[2] + 1.25, 13.5, WASH[2] + 1.25, "washhouse"])
	out.append([WASH[0] + 1.9, WASH[3], 13.5, WASH[3] + 0.22, "washhouse"])
	out.append([LAUN[1], 12.55, 13.5, 12.55, "laundry"])
	out.append([6.5, 8.66, 6.5, 8.3, "common room"])
	out.append([4.0, 11.5, 3.5, 11.5, "common room"])
	out.append([13.9, 12.55, 13.5, 12.55, "store"])
	return out


## The 240 berths, [x, y, mattress height m, head (0 north, 3 west), stand x, stand y, way x, way y, room]. Cabins: from the doorway 0.09 in, along x to the
## stand's x, then along y. Racks: from the way point along x, at the stand's y.
static func berths() -> Array:
	var out: Array = []
	for n in 30:
		var c := Vector2(COL_X[(n / 5) % 2] + CW_ * (n % 5), ROW_Y[n / 10])
		for t in 2:
			var z: float = [0.42, 1.26][t]
			out.append([c.x + 0.15, c.y + 0.605, z, 0, c.x + 0.36, c.y + 0.6, c.x + 0.64, c.y + CD_ + 0.25, "cabin %d" % n])
			out.append([c.x + 0.54, c.y + 0.15, z, 3, c.x + 0.36, c.y + 0.36, c.x + 0.64, c.y + CD_ + 0.25, "cabin %d" % n])
	for n in 40:
		var y: float = RACK_Y[n / 10]
		var x := RACK_X + RACK_W * (n % 10) + RACK_W * 0.5
		for t in 3:
			out.append([x, y + 0.12, 0.35 + TIER * t, 3, x, y + 0.5, 13.5, y + 0.5, "rack %d" % n])
	return out


## Places to sit or stand by day, [x, y, looks (0 north, 1 south, 2 east, 3 west), way x, way y, room]: along x at the way point's y, then along y.
static func places() -> Array:
	var out: Array = []
	for x in [4.9, 5.15, 5.55, 5.8]:
		out.append([x, 9.36, 1, 6.5, 9.7, "common room"])
	for y in [9.8, 10.05, 10.45, 10.7]:
		out.append([4.5, y, 2, 6.5 if y < 10.2 else 5.5, 9.7 if y < 10.2 else 10.6, "common room"])
	for t in [[7.1, 10.85, 6.5, 10.6], [8.0, 10.85, 6.5, 10.6], [7.55, 11.4, 8.5, 11.15]]:
		out.append([t[0] - 0.19, t[1], 2, t[2], t[3], "common room"])
		out.append([t[0] + 0.19, t[1], 3, t[2], t[3], "common room"])
	out.append([7.12, 12.94, 2, 6.5, 12.94, "common room"])
	out.append([8.1, 12.94, 3, 8.5, 12.94, "common room"])
	for i in 10:
		out.append([WASH[0] + 0.62 + 0.32 * i, 8.52, 0, 13.5, 8.52, "washhouse"])
	for i in 14:
		if i != 10:                                 # a basket stands in front of the eleventh
			out.append([LAUN[0] + 0.168 + 0.185 * i, 10.72, 0, 10.5, 11.2, "laundry"])
	for t in 3:
		for d in [0.3, 0.72]:
			out.append([14.3 + 1.42 * t + d, 13.37, 0, 13.5, 13.62, "store"])
	out.append([19.1, 12.95, 0, 18.5, 12.68, "store"])
	return out


static func _lay(S: Array, _t: Dictionary) -> void:
	LAID.clear()
	if BSTAGE >= 3:
		var wood := Color8(158, 132, 100)
		var lino := Color8(126, 138, 134)
		for r in 3:
			for c in COL_X:
				LAID.append_array(slab(c, ROW_Y[r], c + CW_ * 5.0, ROW_Y[r] + CD_, wood, 0.05, false))
			LAID.append_array(rect_segs(6.75, ROW_Y[r] + CD_ + 0.1, 19.05, ROW_Y[r] + CD_ + 0.13, ROWC[r]))
		LAID.append_array(slab(RACK_X - 0.1, 7.95, RACK_X + RACK_W * 10 + 0.1, 11.85, lino, 0.05))
		LAID.append_array(slab(WASH[0], WASH[2], WASH[1], WASH[3], Color8(142, 172, 176), 0.1))
		LAID.append_array(slab(LAUN[0], LAUN[2], LAUN[1], LAUN[3], Color8(150, 158, 144), 0.06))
		LAID.append_array(slab(4.0, 8.85, 8.6, 11.75, Color8(146, 122, 96), 0.05))
		LAID.append_array(slab(6.6, 11.75, 8.6, 13.8, Color8(112, 132, 118), 0.05))
		LAID.append_array(slab(13.9, 11.95, 19.7, 13.8, Color8(140, 136, 124), 0.05))
	LAID.append_array(lanes())
	var pt := M.part(S, 1)                          # store behind the west door: spare mattresses
	for i in 5:
		bx(pt, -1.3, -0.5, 7.15, 7.8, 0.1 + 0.22 * i, 0.28 + 0.22 * i, Color8(226, 224, 212))


static func _hall_life(S: Array) -> void:
	WSEC = 24.0
	wall_services(S, [], [[7, 8]], false)
	door(S, "w", 7.0, 8.0, 0.8 if BSTAGE >= 3 else 0.0, 3.0, Color8(96, 130, 128), YEL)
	site(S, _marks())
	REC_SRC = "wall panels"
	_daylight(S)
	for r in 3:
		for c in 2:
			for i in 5:
				cabin(S, r * 10 + c * 5 + i, COL_X[c] + CW_ * i, ROW_Y[r])
	racks(S)
	ventilation(S)
	washhouse(S)
	hot_water(S)
	var ls := s_laundry()
	var work := LSTATE == "work" and living()
	laundry(S, laundry_hung(ls) if work else 2.0, (ss(0.0, 1.0, prog(ls, "open")) - ss(0.0, 1.0, prog(ls, "shut"))) if work else 0.0, 1.0 - prog(ls, "unload") if work else 0.0)
	_common_room(S)
	_store(S)
	_aisle_side(S)
	if BSTAGE >= 4:
		if LSTATE == "power":                          # red lamps with their own battery: two on duct posts, the others on poles
			_lamp_poles(S)
		_people(S)
		_state(S)
		_labels_life()


static func _lamp_poles(S: Array) -> void:
	var pt := M.part(S, 1)
	for p in spec().lamps:
		if absf(float(p[0]) - 13.01) > 0.01:
			rod(pt, Vector3(p[0], p[1], 0.0), Vector3(p[0], p[1], 2.9), 0.06, STEEL)
			cz(pt, p[0], p[1], 0.0, 0.06, 0.25, STEEL_D, 8)
		bx(pt, p[0] - 0.06, p[0] + 0.06, p[1] - 0.05, p[1] + 0.05, 2.72, 2.9, HAZ_K)


static func _marks() -> Array:
	var out: Array = [[WASH[0], WASH[1], WASH[2], WASH[3]], [LAUN[0], LAUN[1], LAUN[2], LAUN[3]], [4.0, 8.6, 8.85, 13.8], [0.4, 3.5, 12.55, 13.6], [13.9, 19.7, 11.95, 13.8]]
	for r in 3:
		for c in COL_X:
			for i in 5:
				out.append([c + CW_ * i, c + CW_ * (i + 1), ROW_Y[r], ROW_Y[r] + CD_])
	for y in RACK_Y:
		out.append([RACK_X, RACK_X + RACK_W * 10, y, y + 0.235])
	return out


## Light panels on the north wall that show the hour: a sky with hills by day, a dark sky with a moon at night.
static func _daylight(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, 5.35, 6.45, 0.1, 0.13, 2.0, 4.1, Color8(38, 86, 140))      # homes sign: a bed
	var wh := Color8(240, 244, 244)
	for q in [[5.5, 5.56, 2.4, 3.5], [5.5, 6.3, 2.7, 2.9], [6.24, 6.3, 2.4, 3.1], [5.6, 5.76, 2.95, 3.2], [5.8, 6.22, 2.95, 3.15]]:
		pg(pt, [Vector3(q[0], 0.135, q[2]), Vector3(q[1], 0.135, q[2]), Vector3(q[1], 0.135, q[3]), Vector3(q[0], 0.135, q[3])], wh, Vector3(0, 1, 0))
	for x in [7.0, 8.45, 9.9, 11.35, 13.4, 14.85, 16.3, 17.75]:
		bx(pt, x, x + 1.2, 0.1, 0.14, 1.85, 3.7, Color8(70, 76, 78))
		var on := lit()
		var sky := Color8(150, 206, 236) if not night() else Color8(24, 34, 74)
		if not on:
			sky = Color8(44, 50, 54)
		for k in 5:
			var z := 1.95 + 0.33 * k
			pg(pt, [Vector3(x + 0.04, 0.145, z), Vector3(x + 1.16, 0.145, z), Vector3(x + 1.16, 0.145, z + 0.34), Vector3(x + 0.04, 0.145, z + 0.34)], sky.lightened(0.3 - 0.07 * k) if on else sky, Vector3(0, 1, 0))
		var hill := (Color8(98, 146, 88) if not night() else Color8(18, 34, 40)) if on else Color8(38, 44, 46)
		var pts: Array = [Vector3(x + 0.04, 0.147, 1.95)]
		for i in 9:
			pts.append(Vector3(x + 0.04 + 0.14 * i, 0.147, 2.3 + 0.22 * sin(i * 0.9 + x * 2.3) + 0.1 * sin(i * 1.9 + x)))
		pts.append(Vector3(x + 1.16, 0.147, 1.95))
		pg(pt, pts, hill, Vector3(0, 1, 0))
		if on and (int(x) == 9 or int(x) == 16):
			cyh(pt, Vector3(x + 0.8, 0.146, 3.15), Vector3(x + 0.8, 0.15, 3.15), 0.24, Color8(255, 236, 160) if not night() else Color8(230, 234, 240), 12)
		if on and not night():
			glow(pt, Vector3(x + 0.6, 0.5, 1.7), 3.0, Color(0.7, 0.88, 1.0, 0.1))


# ------------------------------------------------------------------ common room
static func sofa(pt: Dictionary, x: float, y: float, along: String, col: Color) -> void:
	if along == "x":                                # back to the north, seat to +y
		bx(pt, x, x + 0.55, y, y + 0.22, 0.08, 0.42, col)
		bx(pt, x, x + 0.55, y, y + 0.06, 0.42, 0.88, col.darkened(0.1))
		for d in [0.0, 0.5]:
			bx(pt, x + d, x + d + 0.05, y, y + 0.22, 0.42, 0.62, col.darkened(0.15))
		for d in [0.19, 0.36]:
			ln(pt, Vector3(x + d, y + 0.06, 0.425), Vector3(x + d, y + 0.22, 0.425), col.darkened(0.35), Vector3(0, 0, 1))
	else:                                           # back to the west, seat to +x
		bx(pt, x, x + 0.22, y, y + 0.55, 0.08, 0.42, col)
		bx(pt, x, x + 0.06, y, y + 0.55, 0.42, 0.88, col.darkened(0.1))
		for d in [0.0, 0.5]:
			bx(pt, x, x + 0.22, y + d, y + d + 0.05, 0.42, 0.62, col.darkened(0.15))


static func _common_room(S: Array) -> void:
	REC_SRC = "common room"
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	# book wall behind the sofas
	for k in 3:
		var x := 6.75 + 0.6 * k
		bx(pt, x, x + 0.58, 8.9, 8.98, 0.0, 1.75, PLY_D)
		for z in [0.05, 0.6, 1.15]:
			bx(pt, x, x + 0.58, 8.9, 9.02, z, z + 0.05, PLY)
			if BSTAGE >= 4:
				for i in 11:
					if hsh(i + k * 11, int(z * 9.0)) % 6 != 0:
						bx(pt, x + 0.02 + 0.05 * i, x + 0.06 + 0.05 * i, 8.98, 9.01, z + 0.05, z + 0.3 + 0.05 * (hsh(i, k) % 4), (BLANK + TOPS)[hsh(i + k * 7, int(z * 5.0)) % 16])
		bx(pt, x, x + 0.58, 8.9, 9.02, 1.72, 1.78, PLY)
	sofa(pt, 4.75, 9.25, "x", Color8(66, 116, 124))
	sofa(pt, 5.4, 9.25, "x", Color8(66, 116, 124))
	sofa(pt, 4.35, 9.65, "y", Color8(192, 112, 70))
	sofa(pt, 4.35, 10.3, "y", Color8(192, 112, 70))
	# tea counter: cupboards, sink, urn, mugs on the shelf, a serving hatch lamp
	cab(pt, 6.9, 8.5, 10.05, 10.22, 0.0, 0.9, PLY, 5)
	bx(pt, 6.88, 8.52, 10.03, 10.25, 0.9, 0.95, Color8(74, 84, 88))
	if BSTAGE < 4:
		return
	for i in 8:                                     # striped rug
		pg(gm, [Vector3(4.65, 9.55 + 0.16 * i, 0.02), Vector3(6.1, 9.55 + 0.16 * i, 0.02), Vector3(6.1, 9.71 + 0.16 * i, 0.02), Vector3(4.65, 9.71 + 0.16 * i, 0.02)], [Color8(128, 68, 58), Color8(186, 158, 118), Color8(92, 104, 104), Color8(186, 158, 118)][i % 4])
	table(pt, 5.05, 5.65, 9.98, 10.36, PLY_D, 0.45)
	bx(pt, 5.42, 5.58, 10.05, 10.25, 0.45, 0.48, Color8(222, 216, 196))
	bx(pt, 5.2, 5.3, 10.06, 10.12, 0.42, 0.46, RED)
	cz(pt, 5.45, 10.2, 0.42, 0.52, 0.12, CWHITE, 8)
	rod(pt, Vector3(6.2, 9.4, 0.0), Vector3(6.2, 9.4, 1.6), 0.04, STEEL_D)
	cz(pt, 6.2, 9.4, 1.5, 1.85, 0.28, WARM if lit() else Color8(120, 110, 90), 10, 0.16)
	pot(pt, 4.25, 9.3, 1.5)
	pot(pt, 6.35, 11.5, 1.3)
	bx(pt, 6.95, 7.15, 10.08, 10.2, 0.951, 0.96, SS)
	rod(pt, Vector3(7.05, 10.08, 0.95), Vector3(7.05, 10.08, 1.25), 0.03, SS)
	cz(pt, 7.45, 10.14, 0.95, 1.5, 0.2, SS, 12)
	cz(pt, 7.45, 10.14, 1.5, 1.58, 0.15, HAZ_K, 8, 0.05)
	dot(pt, 7.45, 10.2, 1.05, RED)
	if moving():
		var q := M.part(S, 2)
		for i in 4:
			var u := fposmod(mq() * 8.0 + i / 4.0, 1.0)
			glow(q, Vector3(7.45 + 0.05 * u, 10.12, 1.65 + 0.9 * u), 0.2 + 0.4 * u, Color(0.95, 0.96, 0.96, 0.32 * (1.0 - u)))
	for i in 6:
		cz(pt, 7.72 + 0.075 * i, 10.12, 0.95, 1.06, 0.09, [CWHITE, RED, PERM, HIVIS, CWHITE, LEAF][i], 6)
	bx(pt, 8.25, 8.42, 10.07, 10.2, 0.95, 1.25, Color8(60, 64, 66))
	# three small tables
	for t in [[7.1, 10.85], [8.0, 10.85], [7.55, 11.4]]:
		cz(pt, t[0], t[1], 0.0, 0.05, 0.25, STEEL_D, 8)
		cz(pt, t[0], t[1], 0.05, 0.7, 0.05, STEEL_D, 6)
		cz(pt, t[0], t[1], 0.7, 0.76, 0.45, PLY, 14)
		chair(pt, t[0] - 0.19, t[1], 0.0, BLANK[1])
		chair(pt, t[0] + 0.19, t[1], PI, BLANK[1])
	# play mat: puzzle tiles, a slide with a ladder, a shelf of toys, the block tower
	for i in 7:
		for j in 5:
			var x := 4.2 + 0.32 * i
			var y := 11.95 + 0.32 * j
			pg(gm, [Vector3(x, y, 0.02), Vector3(x + 0.31, y, 0.02), Vector3(x + 0.31, y + 0.31, 0.02), Vector3(x, y + 0.31, 0.02)], [Color8(92, 126, 138), Color8(184, 160, 104), Color8(158, 100, 84), Color8(110, 136, 104)][(i + j * 3) % 4])
	bx(pt, 4.25, 4.5, 12.0, 12.25, 1.12, 1.18, PLY)
	for c in [[4.26, 12.01], [4.475, 12.01], [4.26, 12.225], [4.475, 12.225]]:
		bx(pt, c[0], c[0] + 0.02, c[1], c[1] + 0.02, 0.0, 1.75, PLY_D)
	pg(pt, [Vector3(4.5, 12.02, 1.17), Vector3(5.1, 12.02, 0.12), Vector3(5.1, 12.23, 0.12), Vector3(4.5, 12.23, 1.17)], Color8(226, 178, 58), Vector3.ZERO)
	for y in [12.02, 12.23]:
		rod(pt, Vector3(4.5, y, 1.32), Vector3(5.1, y, 0.26), 0.05, RED)
	for i in 4:
		ln(pt, Vector3(4.28, 12.25, 0.22 + 0.26 * i), Vector3(4.47, 12.25, 0.22 + 0.26 * i), STEEL_L, Vector3(0, 1, 0))
	bx(pt, 5.55, 6.35, 11.82, 11.95, 0.0, 0.7, PLY)
	for i in 6:
		bx(pt, 5.6 + 0.12 * i, 5.68 + 0.12 * i, 11.95, 11.96, 0.12 + 0.3 * (i % 2), 0.32 + 0.3 * (i % 2), [RED, HIVIS, PERM, LEAF, ORANGE, Color8(150, 104, 150)][i])
	cz(pt, 5.75, 11.88, 0.7, 0.9, 0.12, ORANGE, 8)
	bx(pt, 6.0, 6.12, 11.85, 11.92, 0.7, 0.86, PERM)
	_tower(pt)
	# table tennis
	bx(pt, 7.27, 7.955, 12.75, 13.13, 0.7, 0.76, Color8(36, 92, 82))
	for e in [[7.27, 12.94, 7.955, 12.94], [7.27, 13.128, 7.955, 13.128], [7.953, 12.75, 7.953, 13.13]]:
		ln(pt, Vector3(e[0], e[1], 0.765), Vector3(e[2], e[3], 0.765), CWHITE, Vector3(0, 0, 1))
	pg(pt, [Vector3(7.61, 12.73, 0.77), Vector3(7.61, 13.15, 0.77), Vector3(7.61, 13.15, 0.94), Vector3(7.61, 12.73, 0.94)], Color(0.92, 0.94, 0.94, 0.75), Vector3.ZERO)
	for x in [7.33, 7.87]:
		for y in [12.8, 13.06]:
			bx(pt, x, x + 0.02, y, y + 0.02, 0.0, 0.7, STEEL_D)
	if LSTATE == "work" and living():
		var u := fposmod(mq() * 16.0, 1.0)
		var v := 1.0 - absf(2.0 * u - 1.0)
		dot(M.part(S, 2), 7.12 + 0.98 * v, 12.94 + 0.08 * sin(TAU * mq() * 8.0), 0.82 + 0.35 * absf(sin(TAU * v)), Color8(255, 250, 230))


# ------------------------------------------------------------------ store and mending tables
static func _store(S: Array) -> void:
	REC_SRC = "store and mending tables"
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	for b in 7:
		var x := 14.05 + 0.78 * b
		for c in [[x, 12.05], [x + 0.72, 12.05], [x, 12.24], [x + 0.72, 12.24]]:
			bx(pt, c[0], c[0] + 0.02, c[1], c[1] + 0.02, 0.0, 1.95, STEEL)
		if BSTAGE < 3:
			continue
		for t in 3:
			var z := 0.12 + 0.62 * t
			bx(pt, x, x + 0.74, 12.05, 12.26, z - 0.05, z, PLY)
			if BSTAGE < 4:
				continue
			if b % 2 == 0:                          # linen: folded piles
				for i in 6:
					var c: Color = [CWHITE, BLANK[(b + t) % 8], CWHITE.darkened(0.08), BLANK[(b + t + 3) % 8]][(i + t) % 4]
					var h := 0.14 + 0.08 * (hsh(i + t * 6, b) % 4)
					bx(pt, x + 0.03 + 0.115 * i, x + 0.13 + 0.115 * i, 12.08, 12.24, z, z + h, c)
					ln(pt, Vector3(x + 0.03 + 0.115 * i, 12.242, z + h * 0.5), Vector3(x + 0.13 + 0.115 * i, 12.242, z + h * 0.5), c.darkened(0.25), Vector3(0, 1, 0))
			else:                                   # residents' trunks and suitcases
				var at := x + 0.03
				for i in 3:
					var wd: float = [0.2, 0.25, 0.18][(i + t) % 3]
					var c2: Color = [Color8(120, 78, 50), Color8(58, 80, 96), Color8(140, 128, 92), Color8(124, 46, 42)][hsh(i + t * 3, b) % 4]
					bx(pt, at, at + wd, 12.07, 12.25, z, z + 0.36, c2)
					ln(pt, Vector3(at + 0.03, 12.252, z), Vector3(at + 0.03, 12.252, z + 0.36), c2.lightened(0.3), Vector3(0, 1, 0))
					ln(pt, Vector3(at + wd - 0.03, 12.252, z), Vector3(at + wd - 0.03, 12.252, z + 0.36), c2.lightened(0.3), Vector3(0, 1, 0))
					dot(pt, at + wd * 0.5, 12.253, z + 0.3, HIVIS)
					at += wd + 0.03
	if BSTAGE < 4:
		return
	_barber(S)
	for t in 3:
		var x := 14.3 + 1.42 * t
		table(pt, x, x + 1.0, 12.95, 13.2, PLY)
		match t:
			0:                                      # sewing machine and cloth
				bx(pt, x + 0.2, x + 0.42, 13.06, 13.14, 0.74, 0.8, HAZ_K)
				bx(pt, x + 0.37, x + 0.42, 13.07, 13.13, 0.8, 1.12, HAZ_K)
				bx(pt, x + 0.2, x + 0.42, 13.07, 13.13, 1.06, 1.15, HAZ_K)
				var nz := 0.06 * absf(sin(TAU * mq() * 48.0)) if LSTATE == "work" and living() else 0.0
				ln(pt, Vector3(x + 0.22, 13.11, 1.06), Vector3(x + 0.22, 13.11, 0.84 + nz), SS)
				bx(pt, x + 0.05, x + 0.3, 13.08, 13.22, 0.74, 0.77, BLANK[2])
				bx(pt, x + 0.62, x + 0.9, 13.04, 13.18, 0.74, 0.86, BLANK[1])
			1:                                      # shoe and tool repair
				bx(pt, x + 0.1, x + 0.36, 13.04, 13.12, 0.74, 0.95, RED)
				bx(pt, x + 0.55, x + 0.63, 13.1, 13.22, 0.74, 0.82, Color8(60, 42, 34))
				bx(pt, x + 0.68, x + 0.76, 13.1, 13.22, 0.74, 0.82, Color8(60, 42, 34))
				for i in 4:
					ln(pt, Vector3(x + 0.42 + 0.03 * i, 13.05, 0.76), Vector3(x + 0.42 + 0.03 * i, 13.12, 0.76), SS, Vector3(0, 0, 1))
			2:                                      # radio on the bench, lid off
				bx(pt, x + 0.35, x + 0.62, 13.06, 13.18, 0.74, 1.0, PLY_D)
				dot(pt, x + 0.42, 13.182, 0.88, lc(Color8(110, 230, 120)))
				rod(pt, Vector3(x + 0.6, 13.08, 1.0), Vector3(x + 0.7, 13.08, 1.5), 0.02, SS)
		chair(pt, x + 0.3, 13.37, N)
		chair(pt, x + 0.72, 13.37, N)
		rod(pt, Vector3(x + 0.95, 13.05, 0.74), Vector3(x + 0.95, 13.05, 1.4), 0.03, STEEL_D)
		cz(pt, x + 0.9, 13.08, 1.32, 1.42, 0.14, WARM if lit() else STEEL_D, 8, 0.06)


## The barber: a chair on a post, a mirror with lamps, a shelf of bottles; the scissors and the comb move.
static func _barber(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 18.72, 19.5, 12.42, 12.47, 0.0, 1.75, PLY)
	pg(pt, [Vector3(18.85, 12.475, 0.85), Vector3(19.37, 12.475, 0.85), Vector3(19.37, 12.475, 1.65), Vector3(18.85, 12.475, 1.65)], Color8(150, 200, 216) if lit() else Color8(66, 84, 92), Vector3(0, 1, 0))
	bx(pt, 18.78, 19.44, 12.47, 12.56, 0.68, 0.74, PLY_D)
	for i in 5:
		cz(pt, 18.84 + 0.08 * i, 12.52, 0.74, 0.9, 0.07, [PERM, RED, CWHITE, LEAF, HIVIS][i], 6)
	for i in 4:
		dot(pt, 18.8, 12.476, 0.95 + 0.2 * i, WARM if lit() else STEEL_D)
		dot(pt, 19.42, 12.476, 0.95 + 0.2 * i, WARM if lit() else STEEL_D)
	cz(pt, 19.1, 12.95, 0.0, 0.08, 0.3, SS, 12)
	cz(pt, 19.1, 12.95, 0.08, 0.4, 0.08, SS, 8)
	bx(pt, 19.03, 19.17, 12.88, 13.02, 0.4, 0.5, Color8(140, 44, 40))
	bx(pt, 19.03, 19.17, 13.0, 13.04, 0.5, 1.05, Color8(140, 44, 40))
	for d in [0.0, 0.14]:
		bx(pt, 19.02 + d, 19.04 + d, 12.88, 13.02, 0.62, 0.68, SS)
	var gm := M.part(S, -1)
	for i in 5:
		glow(gm, Vector3(19.0 + 0.09 * i, 13.12 + 0.05 * (i % 2), 0.02), 0.14, Color8(70, 50, 36))
	cz(pt, 19.62, 12.5, 0.9, 1.7, 0.09, CWHITE, 8)      # striped pole that turns
	for i in 4:
		var z := 0.95 + 0.2 * fposmod(i + mq() * 16.0, 4.0) if moving() else 0.95 + 0.2 * i
		ln(pt, Vector3(19.6, 12.53, minf(z, 1.68)), Vector3(19.645, 12.515, minf(z + 0.1, 1.68)), RED)
	bx(pt, 19.58, 19.66, 12.46, 12.54, 0.0, 0.9, STEEL_D)


## Benches, planters, a drinking fountain, the notice board and letter boxes along the aisle.
static func _aisle_side(S: Array) -> void:
	REC_SRC = "aisle side"
	if BSTAGE < 4:
		return
	var pt := M.part(S, 1)
	for i in 4:
		var x := 14.1 + 1.4 * i
		bx(pt, x, x + 0.5, 7.2, 7.32, 0.0, 0.5, PLY)
		for k in 9:
			var c := LEAF if k % 3 != 0 else LEAF_L
			cz(pt, x + 0.05 + 0.05 * k, 7.26 + 0.02 * sin(k * 2.0), 0.5, 0.85 + 0.2 * (hsh(k, i) % 3), 0.13, c, 6, 0.03)
			if k % 4 == 1:
				dot(pt, x + 0.05 + 0.05 * k, 7.31, 0.95, [RED, HIVIS, CWHITE, ORANGE][i])
		bx(pt, x + 0.62, x + 1.2, 7.2, 7.32, 0.38, 0.45, PLY)
		for d in [0.66, 1.12]:
			bx(pt, x + d, x + d + 0.03, 7.21, 7.31, 0.0, 0.38, STEEL_D)
	# letter boxes: 6 x 5 doors, one per cabin, and the notice board
	bx(pt, 4.05, 4.95, 8.62, 8.7, 0.35, 1.5, Color8(66, 112, 116))
	for d in [4.08, 4.88]:
		bx(pt, d, d + 0.04, 8.63, 8.68, 0.0, 0.35, STEEL_D)
	for i in 6:
		for j in 5:
			ln(pt, Vector3(4.09 + 0.145 * i, 8.703, 0.44 + 0.21 * j), Vector3(4.2 + 0.145 * i, 8.703, 0.44 + 0.21 * j), Color8(150, 190, 190), Vector3(0, 1, 0))
			dot(pt, 4.19 + 0.145 * i, 8.705, 0.52 + 0.21 * j, HIVIS if hsh(i, j) % 5 == 0 else HAZ_K)
	bx(pt, 5.3, 6.3, 8.64, 8.68, 0.75, 1.85, PLY_D)
	for d in [5.32, 6.24]:
		bx(pt, d, d + 0.04, 8.64, 8.68, 0.0, 0.75, PLY_D)
	for i in 7:
		var x := 5.36 + 0.13 * i
		var z := 0.9 + 0.42 * (i % 2)
		pg(pt, [Vector3(x, 8.685, z), Vector3(x + 0.1, 8.685, z), Vector3(x + 0.1, 8.685, z + 0.34), Vector3(x, 8.685, z + 0.34)], [CWHITE, HIVIS, CWHITE, Color8(170, 212, 220), Color8(232, 170, 150), CWHITE, HIVIS][i], Vector3(0, 1, 0))


# ------------------------------------------------------------------ people
const BASKET_AT := Vector2(10.36, 12.76)
const LINE_AT := Vector2(10.13, 12.8)
const CUP_AT := Vector2(9.62, 11.98)
const WASH_AT := Vector2(10.02, 10.79)
const BY_WASH := Vector2(10.24, 10.66)


const SET_U := 0.115        # share of the "store" step in which the basket is still (or again) in the hands


static func s_laundry() -> Array:
	var reach := func(u: float) -> Dictionary:     # both hands up at the line, then down into the basket
		var d := ss(0.45, 0.85, u)
		return p_stand(Vector3(1.8 + 0.8 * d, -1.4 + 1.0 * d, 8.6 - 9.0 * d), Vector3(1.8 + 0.8 * d, 1.4 + 1.0 * d, 8.6 - 9.0 * d), {"prop": "cloth" if u > 0.25 and u < 0.85 else "", "t": 5.0 - 3.0 * d, "col": BLANK[3], "crouch": 0.55 * d, "lean": 0.9 * d})
	var hang := func(u: float) -> Dictionary:
		var d := 1.0 - ss(0.12, 0.45, u)
		return p_stand(Vector3(1.8 + 0.8 * d, -1.4 + 1.0 * d, 8.6 - 9.0 * d), Vector3(1.8 + 0.8 * d, 1.4 + 1.0 * d, 8.6 - 9.0 * d), {"prop": "cloth" if u > 0.12 and u < 0.6 else "", "t": 2.0 + 3.0 * (1.0 - d), "col": BLANK[3], "crouch": 0.55 * d, "lean": 0.9 * d})
	var both := func(z: float, more: Dictionary) -> Dictionary: return p_stand(Vector3(2.6, -1.7, z), Vector3(2.6, 1.7, z), more)
	var bask := func(t: float) -> Dictionary: return {"prop": "basket", "t": t, "lh": Vector3(2.4, -1.8, 1.6), "rh": Vector3(2.4, 1.8, 1.6)}
	var w1 := {"id": "to_cup", "walk": [LINE_AT, Vector2(9.58, 12.72), CUP_AT]}
	w1.merge(bask.call(0.5))
	var w2 := {"id": "to_wash", "walk": [CUP_AT, Vector2(9.95, 11.6), WASH_AT]}
	w2.merge(bask.call(0.0))
	var w3 := {"id": "to_line", "walk": [WASH_AT, Vector2(9.62, 11.6), Vector2(9.58, 12.72), LINE_AT]}
	w3.merge(bask.call(1.0))
	return [
		{"id": "down1", "w": 1.3, "at": LINE_AT, "yaw": N, "p": reach}, {"id": "down2", "w": 1.3, "at": LINE_AT, "yaw": N, "p": reach},
		{"id": "lift1", "w": 0.5, "at": LINE_AT, "yaw": 0.0, "p": func(u): return both.call(-3.0 + 4.6 * u, {"crouch": 0.8 * (1.0 - u), "lean": 1.0 * (1.0 - u), "prop": "basket" if u > 0.3 else "", "t": 0.5})},
		w1,
		{"id": "store", "w": 2.2, "at": CUP_AT, "yaw": PI, "p": func(u):   # basket down beside the feet, two shirts to the cupboard, basket up
			var b := ss(0.0, 0.12, u) - ss(0.12, 0.24, u) + ss(0.78, 0.89, u) - ss(0.89, 1.0, u)
			if u < SET_U or u > 1.0 - SET_U:
				return p_stand(Vector3(2.4, -1.8, 1.6 - 4.6 * b), Vector3(2.4, 1.8, 1.6 - 4.6 * b), {"crouch": 0.8 * b, "lean": 1.0 * b, "prop": "basket", "t": 0.5 if u < 0.5 else 0.0})
			var c := fposmod((u - 0.24) / 0.27, 1.0)
			var r := sin(PI * c) if u > 0.24 and u < 0.78 else 0.0
			return p_stand(Vector3(2.0 + 2.2 * r, -1.2, 1.2 - 3.0 * b + 3.2 * r), Vector3(2.0 + 2.2 * r, 1.2, 1.2 - 3.0 * b + 3.2 * r), {"crouch": 0.7 * b, "lean": 0.8 * b, "prop": "pile" if u > 0.24 and u < 0.78 and c < 0.5 else "", "col": BLANK[3]})},
		w2,
		{"id": "drop", "w": 0.5, "at": WASH_AT, "yaw": 0.0, "p": func(u): return both.call(1.6 - 4.6 * u, {"crouch": 0.8 * u, "lean": 1.0 * u, "prop": "basket" if u < 0.7 else ""})},
		{"id": "open", "w": 0.5, "at": WASH_AT, "yaw": N, "p": func(u): return p_stand(Vector3(3.0, -1.0 - 1.5 * u, -1.0), Vector3(1.0, 2.6, 0.4), {"crouch": 0.5, "lean": 0.9})},
		{"id": "unload", "w": 2.6, "at": WASH_AT, "yaw": N, "p": func(u):
			var c := sin(PI * fposmod(u * 4.0, 1.0))
			return p_stand(Vector3(3.6 - 1.6 * c, -0.6 + 2.6 * c, -0.6 - 0.6 * c), Vector3(3.6 - 1.4 * c, 0.6 + 3.4 * c, -0.6 - 0.8 * c), {"crouch": 0.75, "lean": 1.3 - 0.4 * c, "prop": "cloth" if c > 0.2 else "", "t": 1.6, "col": TOPS[int(u * 3.99) * 3 % 8]})},
		{"id": "shut", "w": 0.4, "at": WASH_AT, "yaw": N, "p": func(u): return p_stand(Vector3(3.0, -2.5 + 1.5 * u, -1.0), Vector3(1.0, 2.6, 0.4), {"crouch": 0.5 * (1.0 - u), "lean": 0.9 * (1.0 - u)})},
		{"id": "lift2", "w": 0.5, "at": WASH_AT, "yaw": 0.0, "p": func(u): return both.call(-3.0 + 4.6 * u, {"crouch": 0.8 * (1.0 - u), "lean": 1.0 * (1.0 - u), "prop": "basket" if u > 0.3 else "", "t": 1.0})},
		w3,
		{"id": "set", "w": 0.5, "at": LINE_AT, "yaw": 0.0, "p": func(u): return both.call(1.6 - 4.6 * u, {"crouch": 0.8 * u, "lean": 1.0 * u, "prop": "basket" if u < 0.7 else "", "t": 1.0})},
		{"id": "up1", "w": 1.6, "at": LINE_AT, "yaw": N, "p": hang}, {"id": "up2", "w": 1.6, "at": LINE_AT, "yaw": N, "p": hang},
	]


## How many of the two shirts hang on the line (0..2; the fraction is the one being let down).
static func laundry_hung(st: Array) -> float:
	var up := ss(0.4, 0.6, prog(st, "up1")) + ss(0.4, 0.6, prog(st, "up2"))
	if prog(st, "to_line") > 0.0:
		return up
	return 2.0 - (1.0 if prog(st, "down1") > 0.25 else 0.0) - (1.0 if prog(st, "down2") > 0.25 else 0.0)


## The one basket of the loop where it stands on the floor, and the linen cupboard with its door.
static func _laundry_things(S: Array, st: Array) -> void:
	var pt := M.part(S, 1)
	var o := sin(PI * prog(st, "store")) if LSTATE == "work" and living() else 0.0
	bx(pt, 9.1, 9.36, 11.8, 12.2, 0.0, 1.7, PLY)
	for i in 2:
		bx(pt, 9.36, 9.37, 11.82 + 0.19 * i, 11.99 + 0.19 * i, 0.06, 1.64, PLY.lightened(0.12))
	if o > 0.1:
		pg(pt, [Vector3(9.372, 12.01, 0.06), Vector3(9.372, 12.18, 0.06), Vector3(9.372, 12.18, 1.64), Vector3(9.372, 12.01, 1.64)], Color8(56, 46, 40), Vector3(1, 0, 0))
		for k in 3:
			ln(pt, Vector3(9.374, 12.03, 0.5 + 0.45 * k), Vector3(9.374, 12.16, 0.5 + 0.45 * k), CWHITE, Vector3(1, 0, 0))
		bx(pt, 9.37, 9.37 + 0.17 * o, 12.18, 12.19, 0.06, 1.64, PLY.lightened(0.12))
	if LSTATE != "work" or not living():
		basket(pt, BASKET_AT.x, BASKET_AT.y - 0.06, 0.0)
		return
	if prog(st, "lift1") <= 0.3:
		basket(pt, BASKET_AT.x - 0.04, BASKET_AT.y, 0.25 * float(int(prog(st, "down1") > 0.8)) + 0.25 * float(int(prog(st, "down2") > 0.8)))
	elif prog(st, "store") >= SET_U and prog(st, "store") <= 1.0 - SET_U:
		var s := prog(st, "store")
		basket(pt, CUP_AT.x + 0.04, CUP_AT.y + 0.1, 0.5 - 0.25 * float(int(s > 0.28)) - 0.25 * float(int(s > 0.55)))
	elif prog(st, "set") >= 0.7:
		basket(pt, BASKET_AT.x - 0.04, BASKET_AT.y, 1.0 - 0.5 * float(int(prog(st, "up1") > 0.15)) - 0.5 * float(int(prog(st, "up2") > 0.15)))
	elif prog(st, "drop") >= 0.7 and prog(st, "lift2") <= 0.3:
		basket(pt, BY_WASH.x, BY_WASH.y + 0.02, prog(st, "unload"))


const BED_X := RACK_X + RACK_W * 4.0               # rack 34 (front row), its middle berth
const BED_Y := 11.0
const BED_AT := Vector2(BED_X + 0.3, BED_Y + 0.4)
const BED_PIL := Vector2(BED_X + 0.13, BED_Y + 0.4)


static func s_bed() -> Array:
	var h := func(a: float, b: float, z: float, lean := 0.7, more := {}) -> Dictionary: return p_stand(Vector3(3.0, a, z), Vector3(3.0, b, z), {"lean": lean}.merged(more))
	return [
		{"id": "back", "w": 1.8, "at": BED_AT, "yaw": N, "p": func(u): return h.call(-2.8 + 4.0 * u, -1.2 + 4.0 * u, 3.4 + 0.6 * sin(PI * u))},
		{"id": "to_pil", "walk": [BED_AT, BED_PIL]},
		{"id": "take", "w": 0.8, "at": BED_PIL, "yaw": N, "p": func(u): return h.call(-1.0, 1.0, 3.2 + 0.6 * u, 0.8 * (1.0 - u), {"prop": "pillow" if u > 0.3 else ""})},
		{"id": "shake", "w": 2.0, "at": BED_PIL, "yaw": PI * 0.25, "p": func(u): return p_stand(Vector3(2.4, -1.2, 3.2 + 1.4 * sin(TAU * u * 5.0)), Vector3(2.4, 1.2, 3.2 + 1.4 * sin(TAU * u * 5.0)), {"prop": "pillow"})},
		{"id": "lay", "w": 0.8, "at": BED_PIL, "yaw": N, "p": func(u): return h.call(-1.0, 1.0, 3.8 - 0.6 * u, 0.8 * u, {"prop": "pillow" if u < 0.7 else ""})},
		{"id": "to_mid", "walk": [BED_PIL, BED_AT]},
		{"id": "smooth", "w": 2.4, "at": BED_AT, "yaw": N, "p": func(u): return h.call(-1.0 + 2.0 * sin(TAU * u * 2.0), 1.0 + 2.0 * sin(TAU * u * 2.0), 3.2, 0.8)},
		{"id": "pull", "w": 1.8, "at": BED_AT, "yaw": N, "p": func(u): return h.call(1.2 - 4.0 * u, 2.8 - 4.0 * u, 3.4 + 0.6 * sin(PI * u))},
		{"id": "pat", "w": 1.4, "at": BED_AT, "yaw": N, "p": func(u): return p_stand(Vector3(3.0, -1.6, 3.2 + 1.2 * absf(sin(TAU * u * 1.5))), Vector3(3.0, 0.6, 3.2 + 1.2 * absf(cos(TAU * u * 1.5))), {"lean": 0.5})},
		{"id": "rest", "w": 1.4, "at": BED_AT, "yaw": PI * 0.25, "p": func(u): return p_stand(Vector3(0.6, -3.2, 1.6), Vector3(0.6 + 1.6 * sin(PI * u), 3.0 - 1.0 * sin(PI * u), 1.6 + 5.0 * sin(PI * u)))},
	]


## The berth that is being made: the blanket slides under the hands, the pillow is gone while it is shaken.
static func _bed_made(S: Array, st: Array) -> void:
	if LSTATE != "work" or not living():
		return
	var q := M.part(S, 1, 0.03)
	var x := BED_X
	var z := 0.22 + TIER
	var b := 1.0 - ss(0.0, 1.0, prog(st, "back")) + ss(0.0, 1.0, prog(st, "pull"))
	bx(q, x + 0.022, x + RACK_W - 0.022, BED_Y + 0.02, BED_Y + 0.229, z, z + 0.13, SHEET)
	pg(q, [Vector3(x + 0.03, BED_Y + 0.014, z + 0.13), Vector3(x + RACK_W - 0.03, BED_Y + 0.014, z + 0.13), Vector3(x + RACK_W - 0.03, BED_Y + 0.014, z + 0.66), Vector3(x + 0.03, BED_Y + 0.014, z + 0.66)], Color8(124, 98, 62), Vector3(0, 1, 0))
	if prog(st, "take") <= 0.3 or prog(st, "lay") >= 0.7:
		bx(q, x + 0.035, x + 0.12, BED_Y + 0.04, BED_Y + 0.2, z + 0.12, z + 0.23, CWHITE)
	var x0 := lerpf(x + 0.43, x + 0.16, b)
	var c: Color = RED.lightened(0.1)
	bx(q, x0, x + RACK_W - 0.03, BED_Y + 0.015, BED_Y + 0.236, z + 0.06, z + 0.17 + 0.14 * (1.0 - b), c)
	bx(q, x0, x0 + 0.04, BED_Y + 0.015, BED_Y + 0.238, z + 0.06, z + 0.19 + 0.14 * (1.0 - b), CWHITE)


static func s_shift() -> Array:
	var at := Vector2(7.45, 4.76)
	var gate := Vector2(5.45, 4.25)
	var way := [gate, Vector2(5.85, 5.16), Vector2(7.45, 5.16), at]
	var back := way.duplicate()
	back.reverse()
	var bag := {"prop": "toolbag", "col": Color8(206, 110, 44), "rh": Vector3(0.4, 3.2, -0.4)}
	var w1 := {"id": "in", "walk": way}
	w1.merge(bag)
	var w2 := {"id": "out", "walk": back}
	w2.merge(bag)
	return [
		{"id": "call", "w": 1.0, "at": gate, "yaw": PI, "p": func(u): return p_stand(Vector3(0.6 + 2.6 * sin(PI * u), -2.6, 1.0 + 3.4 * sin(PI * u)), bag.rh, {"prop": "toolbag", "col": bag.col})},
		w1,
		{"id": "down", "w": 0.7, "at": at, "yaw": 0.0, "p": func(u): return p_stand(Vector3(0.6, -3.0, 0.6), Vector3(0.6 + 1.6 * u, 3.0, -0.4 - 2.6 * u), {"crouch": 0.7 * u, "lean": 0.8 * u, "prop": "toolbag" if u < 0.8 else "", "col": bag.col})},
		{"id": "grab", "w": 0.6, "at": at, "yaw": 0.0, "p": func(u): return p_stand(Vector3(0.6, -3.0, 0.6), Vector3(0.6 + 4.6 * sin(PI * minf(u, 0.5)), 3.0 - 2.4 * sin(PI * minf(u, 0.5)), 0.4), {"lean": 1.0 * sin(PI * u), "prop": "mug" if u > 0.5 else "", "col": RED})},
		{"id": "drink", "w": 2.0, "at": at, "yaw": PI * 0.25, "p": func(u):
			var l := ss(0.1, 0.35, u) - ss(0.7, 0.95, u)
			return p_stand(Vector3(0.6, -3.0, 0.6), Vector3(2.4 - 0.4 * l, 1.8 - 1.2 * l, 2.2 + 4.2 * l), {"prop": "mug", "col": RED})},
		{"id": "putm", "w": 0.6, "at": at, "yaw": 0.0, "p": func(u): return p_stand(Vector3(0.6, -3.0, 0.6), Vector3(0.6 + 4.6 * sin(PI * maxf(u, 0.5)), 3.0 - 2.4 * sin(PI * maxf(u, 0.5)), 0.4), {"lean": 1.0 * sin(PI * u), "prop": "mug" if u < 0.5 else "", "col": RED})},
		{"id": "take", "w": 0.7, "at": at, "yaw": 0.0, "p": func(u): return p_stand(Vector3(0.6, -3.0, 0.6), Vector3(2.2 - 1.8 * u, 3.0, -3.0 + 2.6 * u), {"crouch": 0.7 * (1.0 - u), "lean": 0.8 * (1.0 - u), "prop": "toolbag" if u > 0.2 else "", "col": bag.col})},
		w2,
	]


## The shift worker's mug on the desk while nobody drinks, and the tool bag on the cabin floor while the hands are free.
static func _shift_things(S: Array) -> void:
	var st := s_shift()
	var busy := LSTATE == "work" and living()
	var pt := M.part(S, 1)
	if not busy or prog(st, "grab") <= 0.5 or prog(st, "putm") >= 0.5:
		cz(pt, 7.632, 4.765, 0.74, 0.86, 0.075, RED, 6)
	if busy and prog(st, "down") >= 0.8 and prog(st, "take") <= 0.2:
		bx(pt, 7.47, 7.6, 4.86, 4.92, 0.0, 0.3, Color8(206, 110, 44))


static func s_washing() -> Array:
	var at := Vector2(10.85, 8.51)
	return [
		{"id": "brush", "w": 3.4, "at": at, "yaw": -PI * 0.25, "p": func(u): return p_stand(Vector3(2.4, -1.6, 2.2), Vector3(2.0 + 0.3 * sin(TAU * u * 14.0), 1.4 + 0.7 * sin(TAU * u * 14.0), 6.2), {"prop": "brush", "lean": 0.3})},
		{"id": "bend", "w": 0.6, "at": at, "yaw": N, "p": func(u): return p_stand(Vector3(2.6, -1.2, 2.2 - 0.6 * u), Vector3(2.4, 1.4, 6.0 - 4.2 * u), {"lean": 0.3 + 1.7 * u})},
		{"id": "rinse", "w": 2.0, "at": at, "yaw": N, "p": func(u): return p_stand(Vector3(2.4, -0.7, 1.4 + 3.4 * absf(sin(TAU * u * 1.5))), Vector3(2.4, 0.7, 1.4 + 3.4 * absf(sin(TAU * u * 1.5))), {"lean": 2.0})},
		{"id": "rise", "w": 0.6, "at": at, "yaw": N, "p": func(u): return p_stand(Vector3(2.0, -1.4, 1.6), Vector3(2.0 - 0.8 * u, 1.6 + 1.6 * u, 1.6), {"lean": 2.0 - 1.8 * u})},
		{"id": "dry", "w": 2.4, "at": at, "yaw": PI * 0.25, "p": func(u): return p_stand(Vector3(2.2, -1.1, 6.0 + 0.7 * sin(TAU * u * 4.0)), Vector3(2.2, 1.1, 6.0 + 0.7 * sin(TAU * u * 4.0 + 1.0)), {"prop": "cloth", "t": 3.4, "col": BLANK[4]})},
		{"id": "away", "w": 1.0, "at": at, "yaw": PI * 0.25, "p": func(u): return p_stand(Vector3(2.2 - 1.6 * u, -1.1 - 2.0 * u, 6.0 - 5.0 * u), Vector3(2.2 - 1.6 * u, 1.1 + 2.0 * u, 6.0 - 5.0 * u))},
	]


const KID_A := Vector2(4.75, 13.3)
const KID_B := Vector2(5.72, 12.98)
const TOWER := Vector2(5.92, 12.82)


static func s_child() -> Array:
	var push := {"crouch": 0.75, "lean": 1.8, "prop": "truck", "lh": Vector3(2.4, -1.4, -1.6), "rh": Vector3(2.8, 1.2, -2.2)}
	var a := {"id": "go", "walk": [KID_A, Vector2(5.3, 13.35), KID_B]}
	a.merge(push)
	var b := {"id": "home", "walk": [KID_B, Vector2(5.3, 13.35), KID_A]}
	b.merge(push)
	var yaw := (TOWER - KID_B).angle()
	var stack := func(u: float) -> Dictionary:
		var c := fposmod(u * 3.0, 1.0)
		var l := ss(0.25, 0.6, c)
		return p_stand(Vector3(1.6, -1.8, -1.0), Vector3(2.8 + 0.6 * l, 1.8 - 1.4 * l, -3.0 + (3.0 + 1.4 * floorf(u * 2.99)) * l), {"crouch": 0.7, "lean": 0.8, "prop": "truck" if false else ""})
	return [
		{"id": "wait", "w": 1.0, "at": KID_A, "yaw": 0.0, "p": func(u): return p_sit(Vector3(2.2, -1.4, 0.6), Vector3(2.6 + 0.6 * sin(TAU * u * 3.0), 1.2, 0.0), {"floor": true, "prop": "truck"})},
		a,
		{"id": "stack", "w": 3.0, "at": KID_B, "yaw": yaw, "p": stack},
		{"id": "clap", "w": 1.0, "at": KID_B, "yaw": yaw, "p": func(u): return p_stand(Vector3(2.0, -0.4 - 1.4 * absf(sin(TAU * u * 2.0)), 4.6), Vector3(2.0, 0.4 + 1.4 * absf(sin(TAU * u * 2.0)), 4.6))},
		{"id": "unstack", "w": 2.0, "at": KID_B, "yaw": yaw, "p": func(u): return stack.call(0.999 - u * 0.999)},
		b,
	]


static func _tower(pt: Dictionary) -> void:
	var st := s_child()
	var n := 3
	if LSTATE == "work" and living():
		n = int(floor(prog(st, "stack") * 3.0 + 0.4)) - int(floor(prog(st, "unstack") * 3.0 + 0.6))
	var cols := [RED, HIVIS, PERM]
	bx(pt, TOWER.x - 0.05, TOWER.x + 0.05, TOWER.y - 0.05, TOWER.y + 0.05, 0.02, 0.26, LEAF)
	for i in 3:
		if i < n:
			bx(pt, TOWER.x - 0.04, TOWER.x + 0.04, TOWER.y - 0.04, TOWER.y + 0.04, 0.26 + 0.22 * i, 0.47 + 0.22 * i, cols[i])
		else:
			bx(pt, 5.98 + 0.1 * i, 6.05 + 0.1 * i, 13.08 + 0.05 * (i % 2), 13.15 + 0.05 * (i % 2), 0.02, 0.23, cols[i])


static func _people(S: Array) -> void:
	REC_SRC = "residents"
	var ls := s_laundry()
	var bs := s_bed()
	_laundry_things(S, ls)
	_bed_made(S, bs)
	_shift_things(S)
	if not living():
		return
	if LSTATE == "work":
		actor(S, who(2), ls)
		actor(S, who(5), bs)
		actor(S, {"top": Color8(230, 150, 50), "legs": NAVY, "skin": SKINS[1], "hair": HAIRS[1], "style": "short", "sc": 1.0}, s_shift())
		actor(S, who(3), s_washing())
		actor(S, {"top": Color8(244, 244, 238), "legs": Color8(44, 50, 84), "skin": SKINS[0], "hair": Color8(70, 40, 26), "style": "short", "sc": 0.66}, s_child())
		var g := sin(TAU * mq() * 5.0)
		var h := sin(TAU * mq() * 4.0 + 1.0)
		# common room
		folk(S, 4.92, 9.36, SOUTH, who(21), p_sit(Vector3(2.4, -1.0, 2.2), Vector3(2.4, 1.0, 2.2), {"prop": "book", "col": BLANK[0]}))
		folk(S, 5.62, 9.36, SOUTH, who(22), p_sit(Vector3(2.2 + 0.8 * g, -1.8, 2.6 + g), Vector3(2.0, 1.6, 1.2)))
		folk(S, 5.8, 9.36, SOUTH, who(23, false, true), p_sit(Vector3(1.8, -1.4, 1.2), Vector3(2.2, 1.4, 2.4 + 0.6 * h), {"prop": "mug"}))
		folk(S, 4.47, 10.5, 0.0, who(24), p_sit(Vector3(2.0, -1.6, 1.2), Vector3(2.4, 1.0, 2.8 + 0.5 * h), {"prop": "mug", "col": HIVIS}))
		folk(S, 7.75, 10.42, N, who(26), p_stand(Vector3(2.8, -1.2, 3.0), Vector3(2.8, 1.2, 3.0 + 0.3 * h), {"prop": "mug"}))
		for t in [[7.1, 10.85, 27], [8.0, 10.85, 29], [7.55, 11.4, 31]]:
			folk(S, t[0] - 0.19, t[1], 0.0, who(t[2]), p_sit(Vector3(2.8, -1.2, 2.6), Vector3(2.8, 1.2, 2.6 + 0.8 * maxf(0.0, sin(TAU * mq() * 3.0 + t[2]))), {"prop": "mug", "col": PERM}))
			if t[2] != 29:
				folk(S, t[0] + 0.19, t[1], PI, who(t[2] + 1, t[2] == 31), p_sit(Vector3(2.8, -1.4, 2.4 + 0.6 * h), Vector3(2.6, 1.4, 2.4)))
		var u := mq() * 8.0
		folk(S, 7.1, 12.96, 0.0, who(34), p_stand(Vector3(1.0, -2.6, 1.6), Vector3(2.4 + 0.9 * cos(TAU * u), 1.6 - 1.4 * sin(TAU * u), 2.6), {"prop": "spoon", "crouch": 0.25, "lean": 0.5}))
		folk(S, 8.14, 12.92, PI, who(37), p_stand(Vector3(1.0, -2.6, 1.6), Vector3(2.4 - 0.9 * cos(TAU * u), 1.6 + 1.4 * sin(TAU * u), 2.6), {"prop": "spoon", "crouch": 0.25, "lean": 0.5}))
		folk(S, 4.38, 12.6, 0.0, who(38), p_stand(Vector3(1.8, -1.2, 2.4), Vector3(1.6, 1.4, 1.2 + 0.4 * g)))
		# mending tables
		folk(S, 14.6, 13.37, N, who(41), p_sit(Vector3(2.8, -1.3, 2.4), Vector3(2.8 + 0.3 * g, 1.3, 2.4)))
		folk(S, 16.44, 13.37, N, who(42), p_sit(Vector3(2.8, -1.0, 2.4), Vector3(2.8, 0.8, 3.2 + 0.7 * sin(TAU * mq() * 24.0)), {"prop": "swab", "col": STEEL_D}))
		folk(S, 17.44, 13.37, N, who(44, false, true), p_sit(Vector3(2.8, -1.0, 2.6), Vector3(3.0, 1.0, 2.6 + 0.2 * h)))
		folk(S, 19.1, 12.95, N, who(63), p_sit(Vector3(1.0, -1.6, 0.8), Vector3(1.0, 1.6, 0.8)))
		folk(S, 19.1, 13.17, N, {"top": Color8(232, 234, 230), "legs": NAVY, "skin": SKINS[2], "hair": HAIRS[1], "style": "short", "sc": 1.0}, p_stand(Vector3(2.4, -1.4, 5.2 + 0.3 * h), Vector3(2.4 + 0.4 * g, 1.3, 5.4), {"prop": "swab", "col": SS_D}))
		# benches and basins
		folk(S, 15.0, 7.28, SOUTH, who(46), p_sit(Vector3(2.2, -1.0, 2.0), Vector3(2.2, 1.0, 2.0), {"prop": "tablet"}))
		folk(S, 17.75, 7.28, SOUTH, who(47, false, true), p_sit())
		folk(S, 17.95, 7.28, SOUTH, who(48, true), p_sit(Vector3(2.0, -1.4, 1.4 + g), Vector3(2.0, 1.4, 1.4)))
		folk(S, 10.21, 8.51, N, who(49), p_stand(Vector3(2.6, -1.0, 1.4 + h), Vector3(2.6, 1.0, 1.4 - h), {"lean": 1.0}))
		folk(S, 11.81, 8.51, N, who(50), p_stand(Vector3(1.6, -1.0, 6.8), Vector3(1.4, 1.2, 6.8 + 0.4 * g), {"lean": 0.4}))
		folk(S, 12.1, 11.8, N, who(51), p_stand(Vector3(3.0, -1.6 + 0.8 * g, 1.4), Vector3(3.0, 1.6 - 0.8 * g, 1.4), {"lean": 0.7, "prop": "cloth", "t": 1.4, "col": BLANK[1]}))
		# in the corridors
		stroll(S, who(52), [Vector2(8.0, 1.78), Vector2(11.6, 1.78)], 0.1, {"prop": "pile", "lh": Vector3(2.4, -1.5, 1.8), "rh": Vector3(2.4, 1.5, 1.8), "col": BLANK[7]})
		stroll(S, who(53), [Vector2(18.2, 1.8), Vector2(14.7, 1.8)], 0.45)
		stroll(S, who(54, true), [Vector2(11.8, 3.6), Vector2(8.6, 3.6)], 0.7)
		stroll(S, who(56), [Vector2(14.4, 3.58), Vector2(18.0, 3.58)], 0.25, {"prop": "toolbag", "col": Color8(70, 90, 130), "rh": Vector3(0.4, 3.2, -0.4)})
		stroll(S, who(57), [Vector2(13.55, 11.2), Vector2(13.55, 7.6)], 0.3)
		stroll(S, who(58), [Vector2(18.9, 8.62), Vector2(15.4, 8.62)], 0.6, {"prop": "cloth", "t": 3.0, "col": CWHITE, "lh": Vector3(2.0, -1.2, 2.6), "rh": Vector3(2.0, 1.2, 2.6)})
		stroll(S, who(59), [Vector2(14.4, 10.62), Vector2(17.8, 10.62)], 0.85)
		stroll(S, who(60), [Vector2(18.3, 5.9), Vector2(14.8, 6.1)], 0.15, {"prop": "toolbag", "col": Color8(90, 110, 70), "rh": Vector3(0.4, 3.2, -0.4)})
		stroll(S, who(61), [Vector2(4.2, 7.4), Vector2(7.5, 6.5)], 0.55)
	elif LSTATE == "idle":                          # night: one parent up, one reader, the late shift coming home
		folk(S, 6.0, 5.16, 0.0, who(12), {"walk": 0.2, "prop": "toolbag", "col": Color8(206, 110, 44), "rh": Vector3(0.4, 3.2, -0.4)})
		folk(S, 5.62, 9.36, SOUTH, who(22), p_sit(Vector3(2.4, -1.0, 2.2), Vector3(2.4, 1.0, 2.2), {"prop": "book", "col": BLANK[0]}))
		folk(S, 10.21, 8.51, N, who(49), p_stand(Vector3(2.6, -1.0, 1.4), Vector3(2.6, 1.0, 1.4), {"lean": 1.0}))
	elif LSTATE == "power":                         # up with torches, gathering on the aisle
		for p in [[6.4, 5.2, 0.3, 4], [7.4, 5.95, PI, 6], [10.4, 5.2, 0.8, 9], [13.2, 6.3, 2.6, 13], [12.85, 7.3, N, 15], [15.6, 5.9, PI, 17], [5.6, 8.0, 0.0, 19], [13.5, 9.6, N, 24]]:
			folk(S, p[0], p[1], p[2], who(p[3]), p_stand(Vector3(0.6, -3.0, 0.6), Vector3(2.8, 1.8, 2.6), {"prop": "torch"}))
			var a := face_k(p[2]) * PI / 4.0
			var f := Vector2(cos(a), sin(a))
			var c := Vector2(p[0], p[1]) + f * 0.62
			TORCHES.append(Vector3(c.x, c.y, 26.0))        # the sheet lights the spot after the dark is laid on
	elif LSTATE == "damaged":                       # evacuating by the aisle; two fight the fire
		for p in [[8.2, 5.7, PI, 4], [9.0, 6.1, PI, 6], [9.3, 6.2, PI, 9], [11.4, 5.8, PI, 13], [13.0, 6.2, PI, 15], [6.4, 5.8, PI, 19]]:
			folk(S, p[0], p[1], p[2], who(p[3], p[3] == 9), {"walk": fposmod(p[0] * 0.7, 1.0), "lean": 0.6})
		for p in [[15.2, 3.5, -2.3], [16.2, 3.55, -2.0]]:
			folk(S, p[0], p[1], p[2], who(int(p[0] * 3)), p_stand(Vector3(2.4, -1.4, 0.4), Vector3(3.0, 1.0, 1.6), {"lean": 0.4}))
			var pt := M.part(S, 1)                  # extinguisher in the arm, its jet on the fire
			var hx: float = p[0] - 0.06
			cz(pt, hx, p[1] - 0.07, 0.75, 1.2, 0.08, RED, 8)
			var q := M.part(S, 2)
			for i in 7:
				var u := (i + fposmod(PH * 6.0, 1.0)) / 7.0
				glow(q, Vector3(lerpf(hx, 15.85, u), lerpf(p[1] - 0.1, 2.62, u), 1.2 - 0.4 * u), 0.14 + 0.5 * u, Color(0.93, 0.95, 0.96, 0.55 * (1.0 - 0.6 * u)))


# ------------------------------------------------------------------ states
## The burst main: a jet out of the basin pipe, the washhouse floor under water that runs out of its door into the corridor.
static func _burst(S: Array) -> void:
	var gm := M.part(S, -1)
	var deep := Color8(62, 132, 190)
	for r in [[8.99, 13.02, 7.63, 8.13], [8.99, 13.02, 8.41, 8.86], [12.72, 13.5, 8.02, 8.6]]:
		pg(gm, [Vector3(r[0], r[2], 0.03), Vector3(r[1], r[2], 0.03), Vector3(r[1], r[3], 0.03), Vector3(r[0], r[3], 0.03)], deep, Vector3.ZERO)
	for i in 14:                                    # light on the moving water
		var x := 9.1 + 0.28 * i
		var y := 7.75 + 0.13 * (i % 3) if i % 2 == 0 else 8.5 + 0.12 * (i % 3)
		var d := 0.06 * sin(TAU * (PH * 2.0 + i * 0.3))
		ln(gm, Vector3(x + d, y, 0.035), Vector3(x + 0.16 + d, y, 0.035), Color8(170, 220, 244))
	var q := M.part(S, 2)
	var o := Vector3(11.2, 8.3, 0.9)
	for j in 7:
		var a := TAU * j / 7.0 + 0.3
		var last := o
		for k in range(1, 9):
			var u := k / 8.0
			var p := o + Vector3(cos(a) * 0.34 * u, sin(a) * 0.24 * u, 5.6 * u - 6.4 * u * u)
			ln(q, last, p, Color8(196, 232, 250) if (k + j + int(PH * 24.0)) % 3 != 0 else CWHITE)
			ln(q, last + Vector3(0.02, 0, 0), p + Vector3(0.02, 0, 0), Color8(120, 190, 232))
			last = p
	for k in 3:
		rod(q, o + Vector3(0.015 * (k - 1), 0, -0.1), o + Vector3(0.03 * (k - 1), 0, 1.15), 0.05, Color8(214, 240, 252))
	for i in 5:
		glow(q, o + Vector3(0.05 * (i - 2), 0.05, 1.1 + 0.12 * (i % 2)), 0.32, Color(0.9, 0.97, 1.0, 0.35))


static func _state(S: Array) -> void:
	SIGNS.append(func(Sx: Array) -> void:
		if LSTATE in ["power", "damaged"]:          # night is a normal state of a home: no sign
			state_sign(Sx)
			aisle_lights(Sx))
	if LSTATE == "idle":
		BRIGHT.append([5.7, 9.7, 1.0, 58.0])
		BRIGHT.append([10.4, 8.4, 0.8, 50.0])
		SIGNS.append(func(Sx: Array) -> void:       # low amber lights that mark the way to the lift
			var g := M.part(Sx, -1)
			for r in 3:
				for i in 12:
					glow(g, Vector3(6.9 + 1.05 * i, ROW_Y[r] + CD_ + 0.12, 0.03), 0.45, Color(1.0, 0.72, 0.3, 0.55))
			for y in RACK_Y:
				for i in 6:
					glow(g, Vector3(14.1 + 1.0 * i, y + 0.34, 0.03), 0.45, Color(1.0, 0.72, 0.3, 0.55))
			for i in 14:
				glow(g, Vector3(5.6 + 1.05 * i, 5.42, 0.03), 0.45, Color(1.0, 0.72, 0.3, 0.55)))
	if LSTATE == "damaged":
		scorch(S, 15.9, 2.6, 5.0)
		flames(S, 15.75, 2.45, 0.9, 1.1)
		flames(S, 16.2, 2.6, 0.4, 0.8)
		smoke(S, 15.9, 2.4, 1.8)
		_burst(S)
		var pt := M.part(S, 1)                      # the missing length of the duct, down on the corridor, both ends torn open
		_duct(pt, Vector3(13.32, 5.95, 0.3), Vector3(13.62, 7.85, 0.3), Color8(188, 194, 192), 0.26)
		cyh(pt, Vector3(13.62, 7.85, 0.3), Vector3(13.624, 7.87, 0.3), 0.24, HAZ_K, 10)
		for i in 7:
			bx(pt, 13.2 + 0.09 * i, 13.26 + 0.09 * i, 8.02 + 0.07 * (i % 3), 8.07 + 0.07 * (i % 3), 0.0, 0.1, SS_D, Vector3(0.2, 0.0, i))
		for i in 6:
			bx(pt, 15.3 + 0.2 * i, 15.4 + 0.2 * i, 3.35 + 0.1 * (i % 3), 3.42 + 0.1 * (i % 3), 0.0, 0.12 + 0.06 * (i % 2), Color8(70, 58, 46), Vector3(0.2, 0.0, i))


static func _labels_life() -> void:
	mark(1, 15.0, 1.6, 2.2, "FAMILY CABINS: 30 ROOMS OF 4.7 X 4.2 M, 4 PEOPLE EACH")
	mark(2, 6.7, 4.1, 1.4, "CABIN: TWO DOUBLE BUNKS, WET CELL, TABLE OR DESK, LOCKER")
	mark(3, 12.0, 0.2, 3.0, "DAYLIGHT PANELS: SKY BY DAY, MOON AT NIGHT")
	mark(4, 19.4, 9.0, 2.6, "BERTH RACKS: 40 RACKS X 3 BERTHS, LAMP, VENT, CURTAIN, STEP")
	mark(5, 12.7, 7.6, 1.4, "WASHHOUSE: TOILETS BLUE AND CORAL, SHOWERS, BASINS")
	mark(6, 7.95, 7.6, 3.0, "HOT WATER: TWO CYLINDERS, PUMP, RED AND BLUE PIPES")
	mark(7, 12.7, 10.4, 2.2, "LAUNDRY: 14 WASHERS, 10 DRYERS, FOLDING TABLE, LINES")
	mark(8, 4.5, 9.2, 1.9, "COMMON ROOM: SOFAS, BOOKS, TEA COUNTER")
	mark(9, 4.3, 13.4, 0.6, "PLAY MAT WITH SLIDE; TABLE TENNIS")
	mark(10, 1.4, 13.0, 2.9, "AIR UNIT: INTAKE, FILTERS, COIL, FAN")
	mark(11, 12.92, 11.6, 5.3, "DUCT WITH GRILLES OVER THE CROSS CORRIDOR")
	mark(12, 19.5, 12.3, 1.6, "STORE FOR LINEN AND LUGGAGE, MENDING TABLES")
	mark(13, 14.4, 7.2, 1.3, "BENCHES AND PLANTERS ON THE AISLE")
	mark(14, 4.4, 8.65, 1.9, "LETTER BOXES AND NOTICE BOARD BY THE STAIRS")
