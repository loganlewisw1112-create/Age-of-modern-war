extends "res://tools/art/g13_life_support_fx.gd"
## POP-04 commons floor, part 1: furniture and kitchen machines. Coordinates: tiles, z in metres. 18 s loop.
## References and sizes: docs/g13/life/commons/WRITEUP.md.

const WOOD := Color8(198, 156, 104)
const WOOD_D := Color8(142, 100, 62)
const CHAIR := Color8(226, 92, 44)
const TRAYC := Color8(120, 186, 214)
const TILE_W := Color8(222, 228, 224)
const INOX := Color8(188, 196, 200)
const STEW := Color8(226, 104, 34)
const MASH := Color8(240, 206, 96)
const PEAS := Color8(92, 170, 62)
const FELT := Color8(34, 128, 74)
const TT := Color8(28, 96, 156)

const TAB_X := [12.75, 14.1, 15.45, 16.8, 18.15]     # 5 x 6 tables, each 3.6 x 0.8 m with ten chairs
const TAB_Y := [8.05, 9.07, 10.09, 11.11, 12.13, 13.15]
const TW := 0.45
const TD := 0.1
const SEAT_DY := 0.185
const CNT_X := 9.86                                  # middle of the serving counter
const KET := [Vector2(7.95, 8.85), Vector2(8.75, 8.85)]
const WASH_Y := 11.45
const HATCH_X := 9.74                                # wall between wash-up and dining, in line with the counter
const DESK_X := [6.7, 7.5, 8.3, 9.1, 9.9]
const DESK_Y := [2.05, 2.95, 3.85]


static func at_step(steps: Array, id: String) -> float:
	var tm := route_times(steps, WS)
	for i in steps.size():
		if String(steps[i].get("id", "")) == id:
			return clampf((WPH * WS - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
	push_error("route: no step " + id)
	return 0.0


static func seat_at(cx: float, cy: float, k: int, south: bool) -> Vector2:
	return Vector2(cx - 0.36 + 0.18 * k, cy + (SEAT_DY if south else -SEAT_DY))


## Every seat of the floor for whoever draws residents: [x, y, looks (0 north, 1 south), way x, way y, room]. The way point lies on a tile
## that people can walk on; from there it is a straight, free line along y to the seat's x, then one step on to the seat.
static func seats() -> Array:
	var out: Array = []
	for c in TAB_X.size():
		for cy in TAB_Y:
			for s in 10:
				var p := seat_at(TAB_X[c], cy, s % 5, s >= 5)
				out.append([p.x, p.y, 0 if s >= 5 else 1, 13.42 if c < 3 else 17.47, cy + (0.45 if s >= 5 else -0.45), "canteen"])
	for x in DESK_X:
		for y in DESK_Y:
			for d in [-0.09, 0.09]:
				out.append([x + d, y + 0.18, 0, 9.5, y + 0.44, "classroom"])
	for x in [14.95, 15.75]:
		for y in [0.98, 1.42]:
			out.append([x, y, 1 if y < 1.2 else 0, 14.5 if x < 15.0 and y > 1.2 else 16.5, 0.72 if y < 1.2 else 1.7, "hall"])
	for r in 2:
		for k in 8:
			out.append([17.25 + 0.28 * k, 1.74 + 0.5 * r, 0, 19.5, 1.5 + 0.5 * r, "hall"])
	for x in [12.45, 12.7, 13.35, 13.6]:
		out.append([x, 2.0, 0, 14.5, 1.8, "hall"])
	return out


# ------------------------------------------------------------------ dining
static func chair(pt: Dictionary, x: float, y: float, d: float, col := CHAIR) -> void:   # d = +1: back rest on the +y side
	for q in [[-0.045, -0.045], [0.045, -0.045], [-0.045, 0.045], [0.045, 0.045]]:
		bx(pt, x + q[0] - 0.006, x + q[0] + 0.006, y + q[1] - 0.006, y + q[1] + 0.006, 0.0, 0.42, STEEL_L)
	bx(pt, x - 0.055, x + 0.055, y - 0.055, y + 0.055, 0.42, 0.48, col)
	bx(pt, x - 0.055, x + 0.055, y + d * 0.055 - 0.008, y + d * 0.055 + 0.008, 0.6, 0.88, col.lightened(0.08))


static func meal(pt: Dictionary, x: float, y: float, z: float, eaten := 0.0, k := 0) -> void:   # light-blue tray, plate, cup
	bx(pt, x - 0.055, x + 0.055, y - 0.04, y + 0.04, z, z + 0.03, TRAYC)
	cz(pt, x - 0.012, y, z + 0.03, z + 0.055, 0.12, CWHITE, 10)
	if eaten < 0.95:
		bx(pt, x - 0.03, x - 0.008, y - 0.014, y + 0.014, z + 0.055, z + 0.09, [STEW, MASH][k % 2])
		bx(pt, x - 0.006, x + 0.01, y - 0.014, y + 0.014, z + 0.055, z + 0.08, [MASH, PEAS][k % 2])
	cz(pt, x + 0.038, y - 0.02, z + 0.03, z + 0.13, 0.045, Color8(44, 92, 170), 6)


static func table(S: Array, cx: float, cy: float, up := false) -> void:   # up: chairs stacked on the top for the night
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, cx - TW, cx + TW, cy - TD, cy + TD, 0.7, 0.75, WOOD)
	bx(pt, cx - TW - 0.008, cx + TW + 0.008, cy - TD - 0.008, cy + TD + 0.008, 0.66, 0.7, HAZ_K)
	for x in [cx - TW + 0.06, cx + TW - 0.06]:
		bx(pt, x - 0.012, x + 0.012, cy - 0.012, cy + 0.012, 0.05, 0.66, STEEL_D)
		bx(pt, x - 0.015, x + 0.015, cy - 0.09, cy + 0.09, 0.0, 0.05, STEEL_D)
	if up:
		for k in 5:
			for d in [-1.0, 1.0]:
				var x := cx - 0.36 + 0.18 * k
				var y: float = cy + d * 0.05
				bx(pt, x - 0.055, x + 0.055, y - 0.04, y + 0.04, 0.76, 0.82, CHAIR)
				for q in [[-0.045, -0.03], [0.045, -0.03], [-0.045, 0.03], [0.045, 0.03]]:
					bx(pt, x + q[0] - 0.006, x + q[0] + 0.006, y + q[1] - 0.006, y + q[1] + 0.006, 0.82, 1.22, STEEL_L)
		return
	# condiments in the middle
	bx(pt, cx - 0.03, cx + 0.03, cy - 0.016, cy + 0.016, 0.75, 0.82, WOOD_D)
	cz(pt, cx - 0.015, cy, 0.8, 0.94, 0.05, RED, 6)
	cz(pt, cx + 0.015, cy, 0.8, 0.9, 0.05, CWHITE, 6)
	for k in 5:
		for d in [-1.0, 1.0]:
			chair(pt, cx - 0.36 + 0.18 * k, cy + d * (SEAT_DY + 0.005), d)


## Steel counter with five pans in warm wells, glass guard on posts, tube rail for the trays, lamps over the pans.
static func counter(S: Array, well: int, level: float, ledge: Array) -> void:   # well: 0 none, 1 empty, 2 full pan at the cook's well
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x0 := 9.76
	var x1 := 9.95
	bx(pt, x0 + 0.02, x1 - 0.02, 7.6, 10.95, 0.0, 0.12, STEEL_D)
	bx(pt, x0, x1, 7.55, 11.0, 0.12, 0.9, INOX)
	bx(pt, x0 - 0.01, x1 + 0.01, 7.53, 11.02, 0.9, 0.94, INOX.lightened(0.15))
	for i in 8:   # door seams with handles on the diners' side
		var y := 7.55 + 0.43 * i
		ln(pt, Vector3(x1 + 0.002, y, 0.16), Vector3(x1 + 0.002, y, 0.86), SS_D, Vector3(1, 0, 0))
		ln(pt, Vector3(x1 + 0.004, y + 0.3, 0.55), Vector3(x1 + 0.004, y + 0.38, 0.55), HAZ_K, Vector3(1, 0, 0))
	bx(pt, x1, x1 + 0.005, 7.6, 10.95, 0.3, 0.4, CHAIR)
	var foods := [MASH, STEW, PEAS, STEW]
	for i in 4:
		var y: float = [7.85, 8.14, 8.42, 8.7][i]
		_pan(pt, CNT_X, y, 0.93, foods[i] if BSTAGE >= 4 and LSTATE != "idle" else SS_D, (level if i == 1 else 0.7))
	if BSTAGE >= 4 and LSTATE != "idle":
		if well > 0:
			_pan(pt, CNT_X, 9.3, 0.93, STEW, 0.8 if well == 2 else 0.0)
		else:
			bx(pt, CNT_X - 0.06, CNT_X + 0.06, 9.2, 9.4, 0.941, 0.945, HAZ_K)
		for l in ledge:   # [y, full]
			_pan(pt, CNT_X, l[0], 0.96, STEW, 0.8 if l[1] else 0.0)
		for i in 6:   # bread rolls, fruit
			cz(pt, 9.82 + 0.06 * (i % 2), 9.78 + 0.05 * (i / 2), 0.94, 1.06, 0.1, Color8(206, 142, 66), 7)
	for i in 2:   # drink urns with taps
		cz(pt, CNT_X, 10.1 + 0.25 * i, 0.94, 1.5, 0.3, INOX.lightened(0.1), 14)
		cz(pt, CNT_X, 10.1 + 0.25 * i, 1.5, 1.6, 0.18, HAZ_K, 10)
		bx(pt, CNT_X + 0.07, CNT_X + 0.1, 10.09 + 0.25 * i, 10.12 + 0.25 * i, 1.08, 1.14, RED if i == 0 else BLUE)
	for k in 3:   # cups, cutlery boxes
		for j in 3:
			cz(pt, 9.81 + 0.045 * j, 10.57 + 0.05 * k, 0.94, 1.05, 0.05, Color8(44, 92, 170), 6)
		bx(pt, 9.8, 9.92, 10.75 + 0.08 * k, 10.81 + 0.08 * k, 0.94, 1.1, WOOD_D)
	var q := M.part(S, 1, 0.3)
	for y in [7.6, 8.45, 9.6]:
		bx(q, x1 - 0.01, x1 + 0.01, y, y + 0.02, 0.94, 1.7, SS)
	pane(q, Vector2(x1, 7.62), Vector2(x1, 9.62), 1.32, 1.68, Color(0.75, 0.92, 0.98, 0.22), false)
	bx(q, x1 - 0.012, x1 + 0.012, 7.58, 9.64, 1.68, 1.72, INOX.lightened(0.1))
	for i in 4:
		if BSTAGE >= 4 and LSTATE in ["work", "nocrew"]:
			glow(q, Vector3(CNT_X, 7.85 + 0.45 * i, 1.0), 0.8, Color(1.0, 0.7, 0.3, 0.22))
	for d in [0.03, 0.07, 0.11]:
		rod(q, Vector3(x1 + d, 7.55, 0.86), Vector3(x1 + d, 11.0, 0.86), 0.035, SS.lightened(0.2))
	# trays to take, at the start
	for k in 8:
		bx(pt, 9.98, 10.1, 7.36, 7.5, 0.12 + 0.1 * k, 0.18 + 0.1 * k, TRAYC.darkened(0.08 * (k % 2)))
	bx(pt, 9.95, 10.13, 7.33, 7.53, 0.0, 0.12, STEEL_D)


static func _pan(pt: Dictionary, x: float, y: float, z: float, col: Color, level: float) -> void:
	bx(pt, x - 0.065, x + 0.065, y - 0.1, y + 0.1, z - 0.02, z + 0.07, INOX.lightened(0.25))
	bx(pt, x - 0.052, x + 0.052, y - 0.085, y + 0.085, z + 0.07, z + 0.075, SS_D.darkened(0.2))
	if level > 0.05:
		bx(pt, x - 0.05, x + 0.05, y - 0.083, y + 0.083, z + 0.074, z + 0.08 + 0.05 * level, col)
		for k in 3:
			dot(pt, x - 0.03 + 0.03 * k, y - 0.05 + 0.05 * k, z + 0.09 + 0.05 * level, col.lightened(0.35))


# ------------------------------------------------------------------ kitchen
static func kitchen(S: Array, stir: float) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	# white tiled half walls round the kitchen
	var h := 1.05 if BSTAGE >= 3 else 0.2
	# doorways: to the dry store (y 9.25-9.98) and to the wash-up (x 9.0-9.74), one person and a trolley wide
	for e in [[5.62, 9.6, 7.3, 7.36], [5.62, 5.68, 7.3, 9.25], [5.62, 5.68, 9.98, 13.65], [5.62, 9.0, 10.78, 10.84]]:
		bx(pt, e[0], e[1], e[2], e[3], 0.0, h, TILE_W)
		bx(pt, e[0] - 0.01, e[1] + 0.01, e[2] - 0.01, e[3] + 0.01, h, h + 0.05, SS_D)
	if BSTAGE < 3:
		return
	# cooking range, six gas rings, pots; the hood on its two posts behind
	bx(pt, 5.85, 7.45, 7.5, 7.9, 0.0, 0.88, INOX)
	bx(pt, 5.85, 7.45, 7.5, 7.9, 0.88, 0.92, Color8(40, 44, 48))
	for i in 4:
		var x := 5.88 + 0.4 * i
		bx(pt, x, x + 0.35, 7.9, 7.905, 0.15, 0.68, Color8(40, 44, 48))
		ln(pt, Vector3(x + 0.05, 7.91, 0.62), Vector3(x + 0.3, 7.91, 0.62), SS.lightened(0.3), Vector3(0, 1, 0))
		for k in 2:
			dot(pt, x + 0.1 + 0.12 * k, 7.905, 0.79, RED)
	for i in 4:
		var x := 6.05 + 0.4 * i
		if LSTATE in ["work", "nocrew"] and BSTAGE >= 4:
			cz(pt, x, 7.7, 0.92, 0.96, 0.36, Color8(80, 150, 255), 10)
		cz(pt, x, 7.7, 0.95, 1.3, 0.3, [INOX, STEEL_L, INOX, STEEL_L][i], 12)
		cz(pt, x, 7.7, 1.3, 1.31, 0.25, [STEW, PEAS, MASH, STEW][i] if BSTAGE >= 4 and LSTATE != "idle" else SS_D, 10)
		if LSTATE == "work" and BSTAGE >= 4:
			var u := fposmod(PH * 3.0 + i * 0.27, 1.0)
			glow(pt, Vector3(x, 7.7, 1.4 + 0.7 * u), 0.7, Color(1, 1, 1, 0.22 * (1.0 - u)))
	for x in [5.8, 7.5]:
		bx(pt, x - 0.015, x + 0.015, 7.42, 7.45, 0.0, 2.7, SS_D)
	bx(pt, 5.78, 7.52, 7.4, 7.72, 2.5, 2.85, INOX)
	bx(pt, 5.78, 7.52, 7.72, 7.725, 2.5, 2.58, HAZ_K)
	bx(pt, 6.4, 6.9, 7.42, 7.6, 2.85, 3.5, ZINC_D)
	# two tilting kettles: a deep bright bowl with a dark rim between two posts, lid up behind it, red tilting wheel, tap
	for i in 2:
		var x: float = KET[i].x
		var y: float = KET[i].y
		var steel := Color8(226, 234, 238)
		for d in [-0.19, 0.19]:
			cz(pt, x + d, y, 0.0, 0.06, 0.16, STEEL_D, 8)
			cz(pt, x + d, y, 0.06, 0.8, 0.07, Color8(62, 70, 78), 6)
		cz(pt, x, y, 0.16, 0.42, 0.34, steel.darkened(0.12), 20, 0.66)
		cz(pt, x, y, 0.42, 0.98, 0.66, steel, 20)
		cz(pt, x, y, 0.98, 1.08, 0.7, Color8(62, 70, 78), 20)
		cyh(pt, Vector3(x + 0.04, y + 0.13, 0.4), Vector3(x + 0.05, y + 0.22, 0.4), 0.07, Color8(62, 70, 78), 8)      # tap with its red lever
		bx(pt, x + 0.03, x + 0.07, y + 0.19, y + 0.22, 0.47, 0.6, RED)
		for d in [-0.06, 0.06]:   # the lid stands open on its hinge
			rod(pt, Vector3(x + d, y - 0.16, 0.95), Vector3(x + d, y - 0.19, 1.3), 0.05, SS_D)
		cyh(pt, Vector3(x, y - 0.2, 1.68), Vector3(x, y - 0.185, 1.68), 0.62, Color8(62, 70, 78), 20)
		cyh(pt, Vector3(x, y - 0.185, 1.68), Vector3(x, y - 0.175, 1.68), 0.54, steel, 20)
		bx(pt, x - 0.05, x + 0.05, y - 0.175, y - 0.155, 1.64, 1.72, Color8(62, 70, 78))
		cz(pt, x, y, 1.08, 1.085, 0.58, STEW if i == 1 and BSTAGE >= 4 and LSTATE != "idle" else (MASH if BSTAGE >= 4 and LSTATE != "idle" else SS_D), 16)
		wheel(M.part(S, 1, 0.1), x + 0.23, y + 0.05, 0.78, 0.24, 0.3, RED)
		if i == 1 and BSTAGE >= 4 and LSTATE == "work":   # the swirl follows the paddle
			var a := stir
			for k in 5:
				dot(pt, x + cos(a - 0.35 * k) * 0.075, y + sin(a - 0.35 * k) * 0.075, 1.09, STEW.lightened(0.45 - 0.07 * k))
		if LSTATE == "work" and BSTAGE >= 4:
			var u := fposmod(PH * 2.0 + i * 0.5, 1.0)
			soft(pt, Vector3(x, y, 1.2 + 0.9 * u), 1.1, Color(1, 1, 1, 0.34 * (1.0 - u)))
	bx(pt, 9.05, 9.3, 8.72, 9.05, 0.82, 0.88, INOX)     # stand for the pan beside the kettle
	for q in [[9.06, 8.73], [9.27, 8.73], [9.06, 9.02], [9.27, 9.02]]:
		bx(pt, q[0], q[0] + 0.02, q[1], q[1] + 0.02, 0.0, 0.82, SS_D)
	# combi ovens along the west wall: glass doors, racks of loaves
	for i in 3:
		var y := 7.96 + 0.42 * i
		bx(pt, 5.7, 5.95, y, y + 0.38, 0.0, 1.95, INOX)
		pg(pt, [Vector3(5.953, y + 0.05, 0.6), Vector3(5.953, y + 0.33, 0.6), Vector3(5.953, y + 0.33, 1.6), Vector3(5.953, y + 0.05, 1.6)], Color8(250, 150, 50) if LSTATE == "work" and BSTAGE >= 4 and i < 2 else Color8(34, 34, 36), Vector3(1, 0, 0))
		for k in 4:
			ln(pt, Vector3(5.957, y + 0.06, 0.72 + 0.22 * k), Vector3(5.957, y + 0.32, 0.72 + 0.22 * k), Color8(120, 62, 24), Vector3(1, 0, 0))
		ln(pt, Vector3(5.957, y + 0.36, 0.8), Vector3(5.957, y + 0.36, 1.4), HAZ_K, Vector3(1, 0, 0))
		screen(pt, 5.951, 5.952, y + 0.2, 1.7, 1.85)
		dot(pt, 5.956, y + 0.1, 1.77, lc(Color8(100, 220, 110)))
	# preparation island: boards, vegetables, a planetary mixer, pans on the shelf below
	bx(pt, 6.35, 8.2, 9.75, 10.15, 0.84, 0.9, INOX)
	bx(pt, 6.4, 8.15, 9.8, 10.1, 0.25, 0.29, SS_D)
	for q in [[6.37, 9.77], [8.15, 9.77], [6.37, 10.1], [8.15, 10.1]]:
		bx(pt, q[0], q[0] + 0.03, q[1], q[1] + 0.03, 0.0, 0.84, SS_D)
	for i in 5:
		cz(pt, 6.55 + 0.32 * i, 9.95, 0.29, 0.6, 0.35, [INOX, STEEL_L][i % 2], 12)
	if BSTAGE < 4:
		return
	for i in 2:
		bx(pt, 6.45 + 0.5 * i, 6.75 + 0.5 * i, 9.85, 10.08, 0.9, 0.93, [CWHITE, WOOD][i])
	for i in 5:
		bx(pt, 6.48 + 0.05 * i, 6.51 + 0.05 * i, 9.88, 10.02, 0.93, 0.98, Color8(240, 128, 36))
		dot(pt, 6.48 + 0.05 * i, 9.87, 0.98, PEAS)
	for i in 3:
		cz(pt, 7.02 + 0.09 * i, 9.95 + 0.04 * (i % 2), 0.93, 1.08, 0.15, Color8(150, 204, 92), 9)
	for i in 4:
		bx(pt, 7.42 + 0.09 * i, 7.49 + 0.09 * i, 9.82, 10.05, 0.9, 1.0, Color8(210, 148, 70))
	bx(pt, 7.92, 8.12, 9.82, 10.05, 0.9, 1.0, CWHITE)
	bx(pt, 7.97, 8.07, 9.82, 9.88, 1.0, 1.5, CWHITE)
	bx(pt, 7.95, 8.09, 9.82, 10.05, 1.45, 1.62, RED)
	cz(pt, 8.02, 9.98, 1.0, 1.22, 0.24, INOX.lightened(0.2), 12)


const ZINC_D := Color8(150, 158, 162)


## Wash line: sink table with a spray arm, hood machine (hood 0 = up, 1 = down), clean table, plate dispenser; the belt
## that brings the trays from the return hatch. basket = [x, dirt, plates] or [].
static func wash_line(S: Array, hood: float, basket: Array, spraying: bool, washing: bool) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var y := WASH_Y
	bx(pt, 6.2, 7.05, y - 0.17, y + 0.17, 0.82, 0.88, INOX)
	bx(pt, 6.24, 6.52, y - 0.12, y + 0.12, 0.88, 0.885, SS_D.darkened(0.2))
	bx(pt, 7.55, 8.45, y - 0.17, y + 0.17, 0.82, 0.88, INOX)
	for x in [6.22, 6.98, 7.62, 8.4]:
		for d in [-0.15, 0.12]:
			bx(pt, x, x + 0.025, y + d, y + d + 0.025, 0.0, 0.82, SS_D)
	bx(pt, 6.24, 7.0, y - 0.14, y + 0.14, 0.25, 0.28, SS_D)
	for i in 3:
		bx(pt, 6.3 + 0.23 * i, 6.48 + 0.23 * i, y - 0.1, y + 0.1, 0.28, 0.46, Color8(60, 120, 190))
	# spray arm on its spring
	rod(pt, Vector3(6.6, y - 0.15, 0.88), Vector3(6.6, y - 0.15, 1.9), 0.05, SS.lightened(0.2))
	rod(pt, Vector3(6.6, y - 0.15, 1.9), Vector3(6.72, y - 0.05, 1.8), 0.05, SS.lightened(0.2))
	if not spraying:
		rod(pt, Vector3(6.72, y - 0.05, 1.8), Vector3(6.72, y - 0.05, 1.45), 0.06, HAZ_K)
	# the machine
	bx(pt, 7.07, 7.53, y - 0.17, y + 0.17, 0.0, 0.88, INOX.darkened(0.08))
	bx(pt, 7.12, 7.48, y + 0.17, y + 0.175, 0.15, 0.62, SS_D)
	screen(pt, 7.3, 7.44, y + 0.178, 0.68, 0.8)
	dot(pt, 7.16, y + 0.178, 0.74, lc(Color8(100, 220, 110)))
	bx(pt, 7.07, 7.53, y - 0.2, y - 0.16, 0.88, 2.35, INOX)
	if basket.size() == 3:
		_basket(pt, basket[0], y, basket[1], basket[2])
	var hz := lerpf(1.62, 0.9, hood)
	var q := M.part(S, 1, 0.1)
	bx(q, 7.09, 7.51, y - 0.15, y + 0.15, hz, hz + 0.72, INOX.lightened(0.14))
	bx(q, 7.09, 7.51, y + 0.15, y + 0.155, hz + 0.05, hz + 0.12, CHAIR)
	rod(q, Vector3(7.05, y + 0.2, hz + 0.1), Vector3(7.55, y + 0.2, hz + 0.1), 0.05, HAZ_K)
	for x in [7.07, 7.53]:
		rod(q, Vector3(x, y - 0.1, hz + 0.3), Vector3(x, y + 0.2, hz + 0.1), 0.04, SS_D)
	if washing:
		for k in 3:
			var u := fposmod(PH * 4.0 + k / 3.0, 1.0)
			glow(q, Vector3(7.2 + 0.1 * k, y + 0.1, 1.6 + 0.8 * u), 0.8, Color(1, 1, 1, 0.3 * (1.0 - u)))
	# clean side: dispenser for plates on castors, clean cups in racks
	bx(pt, 8.62, 9.0, y - 0.17, y + 0.17, 0.1, 0.85, INOX)
	for i in 2:
		cz(pt, 8.72 + 0.18 * i, y, 0.85, 1.12, 0.12, CWHITE, 12)
		for k in 3:
			cz(pt, 8.72 + 0.18 * i, y, 0.9 + 0.08 * k, 0.92 + 0.08 * k, 0.125, STEEL_L, 12)
	var yc := 13.4      # rack of clean cups, out of the doorway
	bx(pt, 9.12, 9.42, yc - 0.17, yc + 0.17, 0.0, 0.1, STEEL_D)
	for k in 4:
		bx(pt, 9.13, 9.41, yc - 0.15, yc + 0.15, 0.1 + 0.3 * k, 0.32 + 0.3 * k, Color8(60, 120, 190))
		for i in 3:
			cz(pt, 9.18 + 0.09 * i, yc + 0.08, 0.3 + 0.3 * k, 0.38 + 0.3 * k, 0.05, CWHITE, 6)
	# belt from the hatch
	for e in [[5.8, 9.95, 12.75, 13.0]]:
		bx(pt, e[0], e[1], e[2], e[3], 0.78, 0.84, Color8(46, 50, 54))
		for x in [6.0, 7.2, 8.4, 9.6]:
			bx(pt, x, x + 0.03, 12.77, 12.8, 0.0, 0.78, SS_D)
			bx(pt, x, x + 0.03, 12.95, 12.98, 0.0, 0.78, SS_D)
		bx(pt, e[0], e[1], e[3], e[3] + 0.015, 0.74, 0.88, INOX)
		bx(pt, e[0], e[1], e[2] - 0.015, e[2], 0.74, 0.88, INOX)
	bx(pt, 5.8, 6.05, 11.35, 12.75, 0.78, 0.84, Color8(46, 50, 54))
	bx(pt, 6.05, 6.065, 11.62, 12.75, 0.74, 0.88, INOX)
	for yy in [11.5, 12.4]:
		bx(pt, 6.02, 6.05, yy, yy + 0.03, 0.0, 0.78, SS_D)
	# hatch wall with the opening for the trays
	var hx := HATCH_X
	bx(pt, hx, hx + 0.06, 11.02, 12.62, 0.0, 1.05, TILE_W)
	bx(pt, hx, hx + 0.06, 13.12, 13.65, 0.0, 1.05, TILE_W)
	bx(pt, hx - 0.01, hx + 0.07, 12.6, 12.66, 0.0, 1.9, INOX)
	bx(pt, hx - 0.01, hx + 0.07, 13.1, 13.16, 0.0, 1.9, INOX)
	bx(pt, hx - 0.01, hx + 0.07, 12.6, 13.16, 1.75, 2.1, CHAIR)
	arrow_w(pt)
	if BSTAGE < 4 or LSTATE == "idle":
		return
	var path := [Vector2(9.95, 12.87), Vector2(5.92, 12.87), Vector2(5.92, 11.45)]
	var n := 7
	for i in n:   # one tray every 6 s, 0.8 tile apart
		var d := (float(i) + (fposmod(WPH * 3.0 - 0.33, 1.0) if moving() else 0.5)) * 0.8 / 5.45
		if d < 0.995:
			var p: Vector2 = along(path, clampf(d, 0.0, 1.0)).p
			_dirty_tray(pt, p.x, p.y, 0.84)


static func arrow_w(pt: Dictionary) -> void:
	for k in 3:
		ln(pt, Vector3(HATCH_X + 0.073, 12.78, 1.88 + 0.03 * k), Vector3(HATCH_X + 0.073, 12.98, 1.88 + 0.03 * k), CWHITE, Vector3(1, 0, 0))
	pg(pt, [Vector3(HATCH_X + 0.073, 12.72, 1.92), Vector3(HATCH_X + 0.073, 12.82, 2.05), Vector3(HATCH_X + 0.073, 12.82, 1.8)], CWHITE, Vector3(1, 0, 0))


static func _dirty_tray(pt: Dictionary, x: float, y: float, z: float) -> void:
	bx(pt, x - 0.055, x + 0.055, y - 0.045, y + 0.045, z, z + 0.03, TRAYC.darkened(0.1))
	cz(pt, x - 0.012, y, z + 0.03, z + 0.055, 0.12, Color8(226, 214, 190), 10)
	dot(pt, x - 0.02, y, z + 0.06, STEW)
	cz(pt, x + 0.038, y - 0.02, z + 0.03, z + 0.13, 0.045, Color8(44, 92, 170), 6)


static func _basket(pt: Dictionary, x: float, y: float, dirt: float, plates: int) -> void:
	var c := Color8(60, 120, 190)
	bx(pt, x - 0.12, x + 0.12, y - 0.12, y + 0.12, 0.89, 0.92, c)
	for k in plates:   # plates stand on edge
		var px := x - 0.09 + 0.026 * k
		cyh(pt, Vector3(px, y, 1.06), Vector3(px + 0.006, y, 1.06), 0.14, CWHITE.lerp(Color8(196, 150, 90), dirt * (0.9 if k % 2 == 0 else 0.5)), 12)
	bx(pt, x - 0.12, x + 0.12, y + 0.112, y + 0.12, 0.92, 1.0, c)
	bx(pt, x + 0.112, x + 0.12, y - 0.12, y + 0.12, 0.92, 1.0, c)


## Salad and bread bar on castors in the free strip before the tables, under a glass roof on two posts.
static func salad_bar(S: Array, x: float, y0: float, y1: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.12, x + 0.12, y0, y1, 0.1, 0.8, WOOD)
	bx(pt, x - 0.14, x + 0.14, y0 - 0.02, y1 + 0.02, 0.8, 0.86, INOX)
	for i in 4:
		ln(pt, Vector3(x + 0.121, lerpf(y0, y1, i / 4.0), 0.15), Vector3(x + 0.121, lerpf(y0, y1, i / 4.0), 0.78), WOOD_D, Vector3(1, 0, 0))
	if BSTAGE >= 4 and LSTATE != "idle":
		for i in 8:
			var y := lerpf(y0 + 0.1, y1 - 0.1, i / 7.0)
			for d in [-0.055, 0.055]:
				cz(pt, x + d, y, 0.86, 0.94, 0.17, CWHITE, 10)
				cz(pt, x + d, y, 0.94, 0.99, 0.13, [PEAS, Color8(226, 60, 46), Color8(240, 150, 50), MASH, Color8(150, 204, 92), Color8(206, 142, 66)][(i * 2 + (1 if d > 0.0 else 0)) % 6], 8)
	var q := M.part(S, 1, 0.2)
	for y in [y0 + 0.03, y1 - 0.05]:
		bx(q, x - 0.01, x + 0.01, y, y + 0.02, 0.86, 1.6, SS)
	pg(q, [Vector3(x - 0.13, y0, 1.6), Vector3(x + 0.13, y0, 1.6), Vector3(x + 0.13, y1, 1.6), Vector3(x - 0.13, y1, 1.6)], Color(0.75, 0.92, 0.98, 0.3), Vector3(0, 0, 1))
	for e in [[x - 0.13, y0, x + 0.13, y0], [x + 0.13, y0, x + 0.13, y1], [x + 0.13, y1, x - 0.13, y1], [x - 0.13, y1, x - 0.13, y0]]:
		ln(q, Vector3(e[0], e[1], 1.61), Vector3(e[2], e[3], 1.61), SS.lightened(0.3))


## Things that stand about in a working kitchen: bun trolley, flour bins, tray trolleys, detergent by the wash line.
static func kitchen_floor(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for q in [[6.75, 8.75], [6.98, 8.75], [6.75, 8.97], [6.98, 8.97]]:
		bx(pt, q[0], q[0] + 0.02, q[1], q[1] + 0.02, 0.08, 1.75, SS_D)
	for k in 6:
		bx(pt, 6.75, 7.0, 8.75, 8.99, 0.25 + 0.27 * k, 0.28 + 0.27 * k, INOX)
		if BSTAGE >= 4 and LSTATE != "idle":
			for i in 3:
				cz(pt, 6.79 + 0.08 * i, 8.94, 0.28 + 0.27 * k, 0.38 + 0.27 * k, 0.11, Color8(206, 142, 66), 7)
	for i in 3:
		cz(pt, 5.86 + 0.24 * i, 10.5, 0.0, 0.62, 0.4, CWHITE, 12)
		cz(pt, 5.86 + 0.24 * i, 10.5, 0.62, 0.7, 0.42, [CHAIR, BLUE, PEAS][i], 12)
	for j in 3:   # trolleys full of clean trays
		var x := 7.0 + 0.62 * j
		bx(pt, x, x + 0.42, 13.28, 13.52, 0.1, 0.16, STEEL_D)
		for k in 9:
			bx(pt, x + 0.03, x + 0.2, 13.3, 13.5, 0.17 + 0.08 * k, 0.22 + 0.08 * k, TRAYC.darkened(0.12 * (k % 2)))
			bx(pt, x + 0.23, x + 0.4, 13.3, 13.5, 0.17 + 0.08 * k, 0.22 + 0.08 * k, TRAYC.darkened(0.12 * ((k + 1) % 2)))
		for d in [0.0, 0.4]:
			bx(pt, x + d, x + d + 0.02, 13.28, 13.3, 0.1, 1.1, SS)
	for i in 4:
		bx(pt, 5.85 + 0.2 * i, 6.0 + 0.2 * i, 13.3, 13.46, 0.0, 0.42, [BLUE, CWHITE, BLUE, HIVIS][i])
		cz(pt, 5.925 + 0.2 * i, 13.38, 0.42, 0.5, 0.07, RED, 6)


# ------------------------------------------------------------------ classroom
const LINES := [[7.2, 7.55, 2.15], [7.2, 7.5, 1.92], [8.2, 8.55, 2.15], [8.2, 8.5, 1.92]]


static func classroom(S: Array, ink: Array) -> void:
	if BSTAGE < 2:
		return
	# open along the board wall (y 0-1): the way past the board, also for a load from a portal behind this wall
	glazing(S, Vector2(6.15, 1.0), Vector2(6.15, 4.75), 1.05, 0.45)
	glazing(S, Vector2(6.15, 4.75), Vector2(9.0, 4.75), 1.05, 0.45)
	glazing(S, Vector2(10.45, 1.0), Vector2(10.45, 4.75), 1.05, 0.45)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	# green board in a wooden frame, chalk rail; world map and letters beside it
	bx(pt, 6.9, 9.15, 0.14, 0.18, 1.0, 2.4, WOOD)
	pg(pt, [Vector3(6.95, 0.183, 1.06), Vector3(9.1, 0.183, 1.06), Vector3(9.1, 0.183, 2.34), Vector3(6.95, 0.183, 2.34)], Color8(30, 84, 66), Vector3(0, 1, 0))
	bx(pt, 6.9, 9.15, 0.18, 0.24, 0.96, 1.0, WOOD_D)
	for i in 4:
		var e: Array = LINES[i]
		var k: float = ink[i]
		if BSTAGE >= 4 and k > 0.02:
			var n := int(ceil((e[1] - e[0]) / 0.055 * k))
			for j in n:   # joined writing: a zigzag of short strokes
				var a: float = e[0] + 0.055 * j
				ln(pt, Vector3(a, 0.186, e[2] - 0.03), Vector3(a + 0.025, 0.186, e[2] + 0.08 * (1.0 if j % 3 else 1.7)), CWHITE, Vector3(0, 1, 0))
				ln(pt, Vector3(a + 0.025, 0.186, e[2] + 0.06), Vector3(a + 0.05, 0.186, e[2] - 0.03), CWHITE, Vector3(0, 1, 0))
	if BSTAGE >= 4:   # a drawn triangle and a circle that stay
		for e in [[7.15, 1.2, 7.6, 1.2], [7.6, 1.2, 7.15, 1.65], [7.15, 1.65, 7.15, 1.2]]:
			ln(pt, Vector3(e[0], 0.186, e[1]), Vector3(e[2], 0.186, e[3]), HIVIS, Vector3(0, 1, 0))
		for j in 12:
			var a0 := TAU * j / 12.0
			var a1 := TAU * (j + 1) / 12.0
			ln(pt, Vector3(8.5 + cos(a0) * 0.07, 0.186, 1.42 + sin(a0) * 0.26), Vector3(8.5 + cos(a1) * 0.07, 0.186, 1.42 + sin(a1) * 0.26), Color8(255, 160, 170), Vector3(0, 1, 0))
	bx(pt, 9.3, 10.3, 0.14, 0.16, 1.1, 2.3, CWHITE)      # map
	pg(pt, [Vector3(9.34, 0.163, 1.16), Vector3(10.26, 0.163, 1.16), Vector3(10.26, 0.163, 2.24), Vector3(9.34, 0.163, 2.24)], Color8(120, 180, 214), Vector3(0, 1, 0))
	for m in [[9.42, 1.8, 0.16, 0.34], [9.5, 1.35, 0.1, 0.4], [9.75, 1.75, 0.14, 0.36], [9.8, 1.35, 0.12, 0.38], [9.95, 1.85, 0.24, 0.3], [10.12, 1.3, 0.1, 0.16]]:
		pg(pt, [Vector3(m[0], 0.166, m[1]), Vector3(m[0] + m[2], 0.166, m[1] + 0.05), Vector3(m[0] + m[2] * 0.8, 0.166, m[1] + m[3]), Vector3(m[0] + 0.02, 0.166, m[1] + m[3] * 0.8)], Color8(96, 156, 74), Vector3(0, 1, 0))
	# teacher's table with books and a globe
	bx(pt, 9.6, 10.15, 0.9, 1.15, 0.7, 0.75, WOOD)
	bx(pt, 9.62, 9.66, 0.92, 1.13, 0.0, 0.7, WOOD_D)
	bx(pt, 9.92, 10.13, 0.92, 1.13, 0.0, 0.7, WOOD_D)
	for i in 3:
		bx(pt, 9.65, 9.78, 0.95, 1.05, 0.75 + 0.05 * i, 0.79 + 0.05 * i, [RED, BLUE, HIVIS][i])
	cz(pt, 10.02, 1.02, 0.75, 0.82, 0.12, WOOD_D, 8)
	cz(pt, 10.02, 1.02, 0.86, 1.0, 0.12, Color8(80, 160, 220), 10, 0.19)
	cz(pt, 10.02, 1.02, 1.0, 1.16, 0.19, Color8(96, 170, 120), 10, 0.1)
	for i in 5:   # pupils' desks for two, chairs behind
		for j in 3:
			var x: float = DESK_X[i]
			var y: float = DESK_Y[j]
			bx(pt, x - 0.19, x + 0.19, y - 0.075, y + 0.075, 0.66, 0.7, WOOD)
			for d in [-0.17, 0.17]:
				bx(pt, x + d - 0.01, x + d + 0.01, y - 0.06, y + 0.06, 0.0, 0.66, STEEL_L)
			for d in [-0.09, 0.09]:
				if LSTATE == "idle":
					bx(pt, x + d - 0.055, x + d + 0.055, y - 0.04, y + 0.04, 0.71, 0.77, Color8(64, 140, 200))
					for q in [[-0.045, -0.03], [0.045, -0.03], [-0.045, 0.03], [0.045, 0.03]]:
						bx(pt, x + d + q[0] - 0.006, x + d + q[0] + 0.006, y + q[1] - 0.006, y + q[1] + 0.006, 0.77, 1.15, STEEL_L)
				else:
					chair(pt, x + d, y + 0.185, 1.0, Color8(64, 140, 200))
					if BSTAGE >= 4:
						pg(pt, [Vector3(x + d - 0.045, y - 0.03, 0.705), Vector3(x + d + 0.045, y - 0.03, 0.705), Vector3(x + d + 0.045, y + 0.045, 0.705), Vector3(x + d - 0.045, y + 0.045, 0.705)], CWHITE, Vector3(0, 0, 1))
	# low book case along the west glass
	bx(pt, 6.2, 6.34, 1.2, 4.3, 0.0, 0.8, WOOD_D)
	for i in 24:
		bx(pt, 6.34, 6.35, 1.26 + 0.125 * i, 1.35 + 0.125 * i, 0.12, 0.62, [RED, BLUE, HIVIS, PEAS, CWHITE, CHAIR][(i * 5) % 6])


# ------------------------------------------------------------------ recreation hall
static func sofa(pt: Dictionary, x: float, y: float, wx: float, col: Color, d := 1.0) -> void:   # back at +y when d = 1
	bx(pt, x, x + wx, y - 0.1, y + 0.1, 0.08, 0.42, col)
	bx(pt, x, x + wx, y + d * 0.1 - 0.025, y + d * 0.1 + 0.025, 0.42, 0.85, col.lightened(0.08))
	for e in [x - 0.03, x + wx - 0.01]:
		bx(pt, e, e + 0.04, y - 0.1, y + 0.1, 0.08, 0.6, col.darkened(0.12))


static func hall(S: Array) -> void:
	if BSTAGE < 2:
		return
	if BSTAGE < 3:
		var g := M.part(S, 1)
		for e in [[12.0, 14.6, 0.5, 0.75], [15.0, 15.7, 2.6, 3.0], [12.6, 13.3, 3.3, 3.7], [17.0, 19.6, 0.4, 0.5]]:
			bx(g, e[0], e[1], e[2], e[3], 0.0, 0.12, STEEL_D)
		return
	var pt := M.part(S, 1)
	# library: five cases of books, a ladder, a rug with arm chairs and a low table
	for i in 5:
		var x := 12.2 + 0.52 * i
		bx(pt, x, x + 0.5, 0.35, 0.5, 0.0, 2.3, WOOD_D)
		for k in 5:
			bx(pt, x + 0.02, x + 0.48, 0.5, 0.505, 0.15 + 0.42 * k, 0.5 + 0.42 * k, Color8(58, 40, 26))
			var a := x + 0.03
			var j := 0
			while a < x + 0.44:
				var bw := 0.03 + 0.012 * ((i * 7 + k * 5 + j * 3) % 3)
				bx(pt, a, a + bw - 0.006, 0.5, 0.515, 0.16 + 0.42 * k, 0.38 + 0.42 * k + 0.03 * ((j * 7 + k) % 4), [RED, BLUE, HIVIS, PEAS, CWHITE, CHAIR, TRAYC, WOOD][(i * 3 + k * 5 + j * 3) % 8])
				a += bw
				j += 1
	rod(pt, Vector3(14.2, 0.95, 0.0), Vector3(14.2, 0.55, 2.2), 0.05, WOOD)
	rod(pt, Vector3(14.35, 0.95, 0.0), Vector3(14.35, 0.55, 2.2), 0.05, WOOD)
	for k in 5:
		rod(pt, Vector3(14.2, 0.89 - 0.065 * k, 0.35 + 0.37 * k), Vector3(14.35, 0.89 - 0.065 * k, 0.35 + 0.37 * k), 0.04, WOOD)
	sofa(pt, 12.3, 2.05, 0.55, Color8(52, 120, 128))
	sofa(pt, 13.2, 2.05, 0.55, Color8(52, 120, 128))
	bx(pt, 12.75, 13.15, 1.45, 1.65, 0.38, 0.43, WOOD)
	bx(pt, 12.8, 12.84, 1.5, 1.6, 0.0, 0.38, WOOD_D)
	bx(pt, 13.06, 13.1, 1.5, 1.6, 0.0, 0.38, WOOD_D)
	bx(pt, 12.85, 12.95, 1.5, 1.58, 0.43, 0.46, RED)
	# two chess tables
	for x in [14.95, 15.75]:
		cz(pt, x, 1.2, 0.0, 0.7, 0.07, STEEL_D, 8)
		cz(pt, x, 1.2, 0.7, 0.75, 0.42, WOOD, 16)
		for i in 4:
			for j in 4:
				bx(pt, x - 0.05 + 0.025 * i, x - 0.025 + 0.025 * i, 1.15 + 0.025 * j, 1.175 + 0.025 * j, 0.75, 0.755, HAZ_K if (i + j) % 2 else CWHITE)
		for d in [-1.0, 1.0]:
			chair(pt, x, 1.2 + d * 0.22, d, Color8(52, 120, 128))
	# two table-tennis tables, 2.74 x 1.52 m
	for x in TTX:
		var y := TTY
		bx(pt, x - 0.34, x + 0.34, y - 0.19, y + 0.19, 0.72, 0.76, TT)
		for e in [[-0.34, -0.19, 0.34, -0.19], [0.34, -0.19, 0.34, 0.19], [0.34, 0.19, -0.34, 0.19], [-0.34, 0.19, -0.34, -0.19], [-0.34, 0.0, 0.34, 0.0]]:
			ln(pt, Vector3(x + e[0], y + e[1], 0.765), Vector3(x + e[2], y + e[3], 0.765), CWHITE, Vector3(0, 0, 1))
		for q in [[-0.25, -0.15], [0.25, -0.15], [-0.25, 0.15], [0.25, 0.15]]:
			bx(pt, x + q[0] - 0.012, x + q[0] + 0.012, y + q[1] - 0.012, y + q[1] + 0.012, 0.0, 0.72, HAZ_K)
		pane(pt, Vector2(x, y - 0.21), Vector2(x, y + 0.21), 0.77, 0.92, Color(0.9, 0.95, 0.95, 0.6), false)
	# pool table under its lamp
	bx(pt, 15.55, 16.2, 2.35, 2.72, 0.62, 0.84, WOOD_D)
	bx(pt, 15.58, 16.17, 2.38, 2.69, 0.84, 0.845, FELT)
	for q in [[15.6, 2.38], [16.12, 2.38], [15.6, 2.65], [16.12, 2.65]]:
		bx(pt, q[0], q[0] + 0.04, q[1], q[1] + 0.04, 0.0, 0.62, WOOD_D)
		dot(pt, q[0] + 0.01, q[1] + 0.02, 0.85, HAZ_K)
	for i in 6:
		dot(pt, 15.7 + 0.075 * i, 2.45 + 0.045 * ((i * 5) % 5), 0.88, [RED, HIVIS, CWHITE, BLUE, CHAIR, PEAS][i])
	# the big screen, a low stage, three rows of seats
	bx(pt, 17.05, 19.55, 0.3, 0.75, 0.0, 0.3, WOOD_D)
	bx(pt, 17.2, 19.4, 0.22, 0.3, 0.95, 3.0, HAZ_K)
	var on := BSTAGE >= 4 and LSTATE in ["work", "nocrew"]
	var film := int(floorf(PH * 3.0)) % 3
	pg(pt, [Vector3(17.26, 0.304, 1.03), Vector3(19.34, 0.304, 1.03), Vector3(19.34, 0.304, 2.92), Vector3(17.26, 0.304, 2.92)], [Color8(96, 176, 226), Color8(236, 160, 90), Color8(96, 176, 226)][film] if on else Color8(26, 30, 34), Vector3(0, 1, 0))
	if on:   # a film: hills, a sun, a lake
		pg(pt, [Vector3(17.26, 0.306, 1.03), Vector3(19.34, 0.306, 1.03), Vector3(19.34, 0.306, 1.7), Vector3(18.7, 0.306, 2.1), Vector3(18.1, 0.306, 1.6), Vector3(17.7, 0.306, 1.95), Vector3(17.26, 0.306, 1.6)], Color8(66, 130, 70), Vector3(0, 1, 0))
		pg(pt, [Vector3(17.26, 0.308, 1.03), Vector3(19.34, 0.308, 1.03), Vector3(18.9, 0.308, 1.35), Vector3(17.6, 0.308, 1.3)], Color8(60, 120, 190), Vector3(0, 1, 0))
		cyh(pt, Vector3(17.6 + 0.3 * sin(TAU * PH), 0.306, 2.55), Vector3(17.6 + 0.3 * sin(TAU * PH), 0.31, 2.55), 0.22, HIVIS, 12)
		glow(pt, Vector3(18.3, 1.3, 0.05), 4.5, Color(0.5, 0.75, 1.0, 0.16))
	for r in 2:
		for k in 8:
			chair(pt, 17.25 + 0.28 * k, 1.75 + 0.5 * r, 1.0, Color8(196, 60, 60))
	# play corner: soft mat, slide, building blocks, a play house behind a low fence
	for i in 5:
		for j in 3:
			bx(pt, 17.35 + 0.45 * i, 17.79 + 0.45 * i, 3.3 + 0.45 * j, 3.74 + 0.45 * j, 0.0, 0.05, [Color8(240, 200, 60), Color8(90, 180, 200), Color8(236, 110, 80), Color8(130, 190, 90)][(i + j * 2) % 4])
	bx(pt, 19.1, 19.4, 3.35, 3.6, 0.05, 1.05, RED)
	bx(pt, 19.13, 19.37, 3.35, 3.6, 1.05, 1.1, HIVIS)
	pg(pt, [Vector3(19.14, 3.6, 1.05), Vector3(19.36, 3.6, 1.05), Vector3(19.36, 4.25, 0.12), Vector3(19.14, 4.25, 0.12)], Color8(90, 180, 220), Vector3(0, 0.6, 0.8))
	for x in [19.13, 19.37]:
		rod(pt, Vector3(x, 3.6, 1.12), Vector3(x, 4.25, 0.2), 0.05, HIVIS)
		rod(pt, Vector3(x, 3.37, 1.05), Vector3(x, 3.37, 1.6), 0.04, HIVIS)
	bx(pt, 17.5, 17.9, 3.4, 3.7, 0.05, 0.9, Color8(250, 226, 150))
	bx(pt, 17.46, 17.94, 3.36, 3.74, 0.9, 1.0, CHAIR)
	bx(pt, 17.62, 17.76, 3.7, 3.705, 0.05, 0.65, WOOD_D)
	for i in 9:
		bx(pt, 18.2 + 0.1 * (i % 3), 18.29 + 0.1 * (i % 3), 3.95, 4.04, 0.05 + 0.13 * (i / 3), 0.17 + 0.13 * (i / 3), [RED, BLUE, HIVIS, PEAS][(i * 3) % 4])
	for i in 6:
		cz(pt, 17.65 + 0.17 * (i % 3), 4.25 + 0.1 * (i / 3), 0.05, 0.22, 0.1, [HIVIS, RED, BLUE][i % 3], 8)


const TTX := [12.95, 14.95]
const TTY := 3.75


# ------------------------------------------------------------------ stores, plants, small things
static func planter(S: Array, x0: float, x1: float, y: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x0, x1, y - 0.07, y + 0.07, 0.0, 0.55, WOOD_D)
	bx(pt, x0 + 0.02, x1 - 0.02, y - 0.05, y + 0.05, 0.55, 0.57, Color8(60, 42, 28))
	if BSTAGE < 4:
		return
	var n := int((x1 - x0) / 0.09)
	for i in n:
		var x := x0 + 0.06 + 0.09 * i
		cz(pt, x, y + 0.02 * (i % 3 - 1), 0.55, 0.85 + 0.12 * ((i * 5) % 4), 0.17, [Color8(70, 140, 62), Color8(96, 168, 74), Color8(52, 116, 58)][i % 3], 7, 0.05)


static func stores(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	# dry store west of the kitchen: three racks of tins, sacks and crates, two tall refrigerators
	for r in 2:
		var y := 9.6 + 1.05 * r
		for x in [3.75, 4.55, 5.33]:
			for d in [-0.13, 0.13]:
				bx(pt, x, x + 0.025, y + d, y + d + 0.025, 0.0, 2.2, SS_D)
		for k in 3:
			bx(pt, 3.75, 5.36, y - 0.13, y + 0.155, 0.2 + 0.68 * k, 0.25 + 0.68 * k, INOX)
			if BSTAGE >= 4:
				for i in 7:
					var x := 3.8 + 0.22 * i
					match (i + k * 2 + r) % 3:
						0:
							for j in 2:
								cz(pt, x + 0.05 + 0.09 * j, y + 0.03, 0.25 + 0.68 * k, 0.55 + 0.68 * k, 0.16, [CHAIR, CWHITE][j], 9)
								cz(pt, x + 0.05 + 0.09 * j, y + 0.03, 0.35 + 0.68 * k, 0.45 + 0.68 * k, 0.165, [CWHITE, PEAS][j], 9)
						1: bx(pt, x, x + 0.19, y - 0.1, y + 0.12, 0.25 + 0.68 * k, 0.6 + 0.68 * k, Color8(206, 186, 148))
						_:
							bx(pt, x, x + 0.19, y - 0.1, y + 0.12, 0.25 + 0.68 * k, 0.48 + 0.68 * k, WOOD)
							for j in 3:
								cz(pt, x + 0.04 + 0.055 * j, y + 0.05, 0.48 + 0.68 * k, 0.57 + 0.68 * k, 0.1, [PEAS, Color8(220, 60, 46), Color8(240, 150, 50)][(i + k) % 3], 7)
	for i in 3:
		cab(pt, 3.75 + 0.55 * i, 4.27 + 0.55 * i, 12.2, 12.55, 0.0, 2.15, INOX, 1)
		screen(pt, 3.92 + 0.55 * i, 4.1 + 0.55 * i, 12.553, 1.9, 2.05)
	# chairs and folding tables for assemblies, the cleaner's cart, sacks of flour
	for i in 3:
		var x := 0.6 + 0.4 * i
		for k in 7:
			bx(pt, x, x + 0.12, 12.75, 12.88, 0.45 + 0.13 * k, 0.51 + 0.13 * k, CHAIR)
		for q in [[0.0, 12.75], [0.11, 12.75], [0.0, 12.87], [0.11, 12.87]]:
			bx(pt, x + q[0], x + q[0] + 0.012, q[1], q[1] + 0.012, 0.0, 1.3, STEEL_L)
	for i in 5:
		bx(pt, 1.9 + 0.05 * i, 1.93 + 0.05 * i, 12.6, 13.05, 0.05, 1.0, WOOD if i % 2 else WOOD_D)
	bx(pt, 1.86, 2.2, 12.58, 13.07, 0.0, 0.06, STEEL_D)
	bx(pt, 2.6, 2.95, 12.7, 12.95, 0.12, 0.6, HIVIS)
	bx(pt, 2.6, 2.95, 12.7, 12.95, 0.6, 0.65, HAZ_K)
	rod(pt, Vector3(2.65, 12.8, 0.6), Vector3(2.62, 12.8, 1.7), 0.05, WOOD)
	cz(pt, 2.85, 12.82, 0.65, 0.85, 0.12, BLUE, 8)
	for i in 5:
		bx(pt, 3.8 + 0.27 * (i % 3), 4.04 + 0.27 * (i % 3), 13.15, 13.45, 0.14 + 0.2 * (i / 3), 0.33 + 0.2 * (i / 3), Color8(226, 214, 186))
	bx(pt, 3.75, 4.65, 13.1, 13.5, 0.0, 0.14, PALLET)
	# drinking fountain and waste sorting by the dining entrance
	for i in 3:
		cz(pt, 19.55, 7.65 + 0.28 * i, 0.0, 0.85, 0.36, [PEAS, BLUE, HIVIS][i], 12)
		cz(pt, 19.55, 7.65 + 0.28 * i, 0.85, 0.93, 0.38, HAZ_K, 12)
