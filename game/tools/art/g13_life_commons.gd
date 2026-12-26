extends "res://tools/art/g13_life_commons_parts.gd"
## POP-04 commons, a whole floor for 600 residents: canteen (300 seats, two sittings), kitchen and wash-up, classroom
## (30 places), recreation hall. Four stewards: cook, server, dish washer, teacher. The people without yellow tops are
## EXAMPLE residents for the design sheet (RESIDENTS); in the game the simulation draws its own, so GAME switches them off.
## Furniture and kitchen machines: g13_life_commons_parts.gd.

const Folk = preload("res://tools/art/g13_life_residential_folk.gd")   # the residents' figures: children for the class and the play corner

static var RESIDENTS := true
static var PAINTED: Array = []

const BEAC := [Vector3(5.45, 4.95, 0), Vector3(11.75, 4.95, 0), Vector3(19.75, 5.1, 0), Vector3(11.85, 7.35, 0), Vector3(19.75, 7.2, 0), Vector3(5.4, 7.15, 0)]
const SKIN := Color8(214, 164, 124)
const LOOK_COOK := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "cap", "hat": Color8(250, 250, 244), "boot": Color8(24, 24, 28), "glove": SKIN}
const LOOK_SERVE := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "cap", "hat": Color8(255, 110, 20), "boot": Color8(24, 24, 28), "glove": Color8(120, 200, 240)}
const LOOK_WASH := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "cap", "hat": Color8(70, 150, 244), "boot": Color8(24, 24, 28), "glove": Color8(236, 80, 60)}
const LOOK_TEACH := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "cap", "hat": Color8(232, 50, 34), "boot": Color8(24, 24, 28), "glove": SKIN}
const RES := [
	{"suit": Color8(92, 118, 150), "trousers": Color8(66, 60, 56), "head": "hair", "hat": Color8(60, 40, 28), "boot": Color8(40, 36, 34), "glove": SKIN},
	{"suit": Color8(150, 74, 72), "trousers": Color8(52, 60, 78), "head": "hair", "hat": Color8(28, 24, 24), "boot": Color8(40, 36, 34), "glove": Color8(150, 104, 74)},
	{"suit": Color8(98, 138, 96), "trousers": Color8(84, 78, 70), "head": "hair", "hat": Color8(176, 128, 66), "boot": Color8(40, 36, 34), "glove": SKIN},
	{"suit": Color8(168, 160, 146), "trousers": Color8(60, 66, 70), "head": "hair", "hat": Color8(120, 116, 112), "boot": Color8(40, 36, 34), "glove": SKIN},
	{"suit": Color8(120, 92, 138), "trousers": Color8(58, 54, 60), "head": "hair", "hat": Color8(40, 28, 24), "boot": Color8(40, 36, 34), "glove": Color8(120, 82, 58)},
	{"suit": Color8(74, 128, 136), "trousers": Color8(92, 78, 62), "head": "hair", "hat": Color8(150, 70, 40), "boot": Color8(40, 36, 34), "glove": SKIN},
]

const C_KET := Vector2(8.88, 9.17)
const C_CNT := Vector2(9.64, 9.3)
const SERVE := Vector2(9.62, 8.28)
const W_A := Vector2(6.68, 11.8)
const W_M := Vector2(7.3, 11.8)
const W_B := Vector2(8.05, 11.8)
const T_1 := Vector2(7.35, 0.38)
const T_2 := Vector2(8.35, 0.38)
const POSTN := [C_KET, SERVE, W_M, Vector2(7.85, 0.7)]
const LEDGE0 := 9.03
const LEDGE1 := 9.57


static func spec() -> Dictionary:
	return {
		"name": "COMMONS - CANTEEN, CLASSROOM AND HALL FOR 600 RESIDENTS", "file": "commons", "key": 0.42,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - 300 SEATS, TWO SITTINGS - RESIDENTS WITHOUT YELLOW TOPS ARE EXAMPLE FIGURES - PROVISIONAL",
		"paint": PAINTED, "hall": _hall_life, "bunker_fixtures": true, "worker_s": WS,
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [10.0, 12.0, -3.0, 0.0], "gate": [10, 12], "hd": 5.0, "build": _washroom},
			{"kind": "room", "axis": "w", "rect": [-2.5, 0.0, 7.0, 9.0], "gate": [7, 9], "hd": 5.0, "build": _food_in},
		],
		"lamps": [[8.0, 2.5], [15.5, 2.5], [8.0, 9.5], [13.5, 10.0], [17.5, 11.0]],
		"machines": [
			{"title": "SERVING COUNTER - FIVE WARM PANS, GLASS GUARD, TRAY RAIL", "at": [9.9, 9.0, 1.2], "size": [210, 160]},
			{"title": "KITCHEN - RANGE AND HOOD, TWO KETTLES, OVENS, PREPARATION TABLE", "at": [7.4, 8.9, 1.2], "size": [250, 170]},
			{"title": "WASH-UP - TRAY BELT, SPRAY SINK, HOOD MACHINE, PLATE DISPENSER", "at": [7.7, 12.1, 1.0], "size": [270, 170]},
			{"title": "TABLES FOR TEN - 3.6 X 0.8 M", "at": [15.0, 10.6, 0.8], "size": [220, 150]},
			{"title": "CLASSROOM - 30 PLACES", "at": [8.3, 2.3, 1.0], "size": [270, 170]},
			{"title": "LIBRARY AND CHESS TABLES", "at": [13.9, 1.2, 1.2], "size": [230, 150]},
			{"title": "TABLE TENNIS AND POOL TABLE", "at": [14.6, 3.2, 0.9], "size": [230, 140]},
			{"title": "SCREEN, SEATS AND PLAY CORNER", "at": [18.3, 2.4, 1.0], "size": [220, 170]},
			{"title": "DRY STORE AND REFRIGERATORS", "at": [4.5, 11.0, 1.0], "size": [200, 160]},
		],
		"posts": 4,
		"states": [
			["work", 4, "MEAL TIME - 300 SEATS, TWO SITTINGS"], ["idle", 4, "NIGHT - CHAIRS ON THE TABLES, NIGHT LIGHTS ONLY"],
			["power", 4, "NO POWER - KITCHEN COLD, TORCHES"], ["nocrew", 4, "NO STEWARDS - FOUR EMPTY POSTS, THE QUEUE WAITS"],
			["damaged", 4, "DAMAGED - RANGE ON FIRE, CEILING DOWN ON THE TABLES"], ["build", 1, "BUILD STAGE 1"], ["build", 2, "BUILD STAGE 2"], ["build", 3, "BUILD STAGE 3"],
		],
		"cycles": [
			{"id": "cook", "s": WS, "title": "COOK - STIRS THE KETTLE, FILLS A PAN, SWAPS IT FOR THE EMPTY ONE IN THE COUNTER", "at": [9.25, 9.15, 1.1], "size": [130, 100]},
			{"id": "server", "s": WS, "title": "SERVER - FILLS A PLATE EVERY SIX SECONDS AND HANDS IT UNDER THE GLASS", "at": [9.85, 8.35, 1.1], "size": [120, 100]},
			{"id": "dish_washer", "s": WS, "title": "DISH WASHER - LOADS AND SPRAYS A BASKET, PUSHES IT IN, HOOD DOWN, WASH, UNLOADS CLEAN PLATES", "at": [7.35, 11.6, 1.1], "size": [150, 104]},
			{"id": "teacher", "s": WS, "title": "TEACHER - WRITES ON THE BOARD, TURNS TO THE CLASS, TAKES AN ANSWER, WIPES THE BOARD", "at": [7.9, 1.0, 1.2], "size": [150, 104]},
		],
		"steps": [
			"FOOD COMES THROUGH THE WEST DOOR INTO THE DRY STORE AND THE REFRIGERATORS", "THE COOK FILLS PANS FROM THE KETTLES AND KEEPS THE COUNTER SUPPLIED",
			"RESIDENTS COME FROM THE WASHROOMS, TAKE A TRAY AND MOVE ALONG THE RAIL", "300 SEATS: 600 PEOPLE EAT IN TWO SITTINGS",
			"TRAYS GO BACK THROUGH THE HATCH; A BELT TAKES THEM TO THE WASH-UP", "CLASSES SHARE THE 30-PLACE ROOM IN TURNS; THE HALL IS OPEN IN FREE TIME",
		],
	}


static func _lay_floor() -> void:
	PAINTED.clear()
	if BSTAGE >= 3:
		PAINTED.append_array(slab(5.62, 7.3, 9.78, 13.65, Color8(168, 178, 176), 0.05))
		PAINTED.append_array(slab(9.98, 7.2, 19.9, 13.8, Color8(150, 124, 98), 0.05))
		PAINTED.append_array(slab(3.55, 9.2, 5.5, 13.65, Color8(120, 128, 126), 0.05))
		PAINTED.append_array(slab(6.15, 0.4, 10.45, 4.75, Color8(104, 138, 142), 0.07))
		PAINTED.append_array(slab(12.0, 0.4, 16.75, 4.95, Color8(158, 122, 86), 0.08))
		PAINTED.append_array(slab(12.15, 1.15, 14.35, 2.3, Color8(142, 70, 66), 0.0))
		PAINTED.append_array(slab(16.85, 0.4, 19.9, 4.95, Color8(92, 100, 128), 0.05))
	PAINTED.append_array(lanes())


static func _washroom(S: Array, _t: Dictionary) -> void:
	_lay_floor()
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, 10.05, 11.95, -2.6, -2.5, 0.0, 3.0, TILE_W)
	for i in 4:
		bx(pt, 10.1 + 0.48 * i, 10.5 + 0.48 * i, -2.5, -2.3, 0.75, 0.95, CWHITE)
		bx(pt, 10.14 + 0.48 * i, 10.46 + 0.48 * i, -2.5, -2.49, 1.2, 2.0, Color8(150, 190, 204))


static func _food_in(S: Array, _t: Dictionary) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for j in 2:
		bx(pt, -1.6, -0.9, 7.2 + 0.85 * j, 7.85 + 0.85 * j, 0.0, 0.14, PALLET)
		for k in 3:
			for i in 2:
				bx(pt, -1.58, -0.92, 7.22 + 0.85 * j + 0.31 * i, 7.51 + 0.85 * j + 0.31 * i, 0.14 + 0.4 * k, 0.5 + 0.4 * k, [Color8(88, 160, 72), WOOD, CHAIR][(i + k + j) % 3])


# ------------------------------------------------------------------ the four stewards
static func carry_pan(S: Array, x: float, y: float, yaw: float, full: bool) -> void:
	if PROBE or REC_ONLY:
		return
	var a := face_k(yaw) * PI / 4.0
	var d := Vector2(cos(a), sin(a))
	_pan(M.part(S, 1, 0.06 if d.x + d.y > 0.0 else -0.06), x + d.x * 0.11, y + d.y * 0.11, 1.0, STEW, 0.8 if full else 0.0)


static func s_cook(S: Array) -> Array:
	var k := KET[1] as Vector2
	var stand := Vector3(9.17, 8.88, 0.9)
	# move a pan by both hands from a to b
	var mv := func(u, p: Vector2, yaw: float, a: Vector3, b: Vector3, full: bool) -> void:
		var q := a.lerp(b, ss(0.2, 0.8, u))
		q.z += 0.12 * sin(PI * ss(0.2, 0.8, u))
		var side := Vector3(0, 0.09, 0) if absf(cos(yaw)) > 0.5 else Vector3(0.06, 0, 0)
		person(S, p.x, p.y, yaw, LOOK_COOK, p_reach(p.x, p.y, yaw, q - side if yaw >= 0.0 else q - side, q + side, 0.0, 0.6))
		if not PROBE and not REC_ONLY:
			_pan(M.part(S, 1, 0.05), q.x, q.y, q.z, STEW, 0.8 if full else 0.0)
	var l0 := Vector3(CNT_X, LEDGE0, 0.96)
	var l1 := Vector3(CNT_X, LEDGE1, 0.96)
	var well := Vector3(CNT_X, 9.3, 0.93)
	var h := Vector3(C_CNT.x + 0.11, C_CNT.y, 1.0)
	var hk := Vector3(C_KET.x, C_KET.y - 0.11, 1.0)
	return [
		{"id": "stir", "w": 3.0, "f": func(u):
			var a: float = TAU * 3.0 * u
			var tip := Vector3(k.x + cos(a) * 0.07, k.y + sin(a) * 0.07, 1.08)
			var top := Vector3(k.x + cos(a) * 0.03 + 0.02, k.y + 0.16 + sin(a) * 0.03, 1.55)
			person(S, C_KET.x - 0.06, C_KET.y, N, LOOK_COOK, p_reach(C_KET.x - 0.06, C_KET.y, N, top, top.lerp(tip, 0.35), 0.0, 0.8))
			if not PROBE and not REC_ONLY:
				rod(M.part(S, 1, 0.1), tip, top + Vector3(0, 0.02, 0.1), 0.05, WOOD)},
		{"id": "fill", "w": 3.4, "f": func(u):   # three ladles from the kettle into the pan beside it
			var v := fposmod(u * 3.0, 1.0)
			var a := Vector3(k.x + 0.03, k.y, 1.12)
			var b := Vector3(stand.x, stand.y, 1.1)
			var q := a.lerp(b, ss(0.25, 0.55, v) - ss(0.75, 1.0, v))
			q.z += 0.2 * sin(PI * clampf((v - 0.2) / 0.4, 0.0, 1.0))
			var hand := q + Vector3(-0.02, 0.1, 0.32)
			person(S, C_KET.x, C_KET.y, N, LOOK_COOK, p_reach(C_KET.x, C_KET.y, N, Vector3(9.1, 9.0, 0.98), hand, 0.0, 0.7))
			if not PROBE and not REC_ONLY:
				var g := M.part(S, 1, 0.1)
				rod(g, hand, q, 0.035, SS.lightened(0.2))
				cz(g, q.x, q.y, q.z - 0.08, q.z + 0.03, 0.09, STEW if v > 0.15 and v < 0.65 else SS_D, 8)},
		{"id": "lift", "w": 0.8, "f": func(u): mv.call(u, C_KET, N, stand, hk, true)},
		{"id": "go", "walk": [C_KET, Vector2(9.25, 9.36), C_CNT], "prop": "hold", "carry": func(x, y, yaw): carry_pan(S, x, y, yaw, true)},
		{"id": "ledge", "w": 1.0, "f": func(u): mv.call(u, C_CNT, 0.0, h, l0, true)},
		{"id": "outw", "w": 1.0, "f": func(u): mv.call(u, C_CNT, 0.0, well, l1, false)},
		{"id": "inw", "w": 1.0, "f": func(u): mv.call(u, C_CNT, 0.0, l0, well, true)},
		{"id": "takee", "w": 0.8, "f": func(u): mv.call(u, C_CNT, 0.0, l1, h, false)},
		{"id": "back", "walk": [C_CNT, Vector2(9.25, 9.36), C_KET], "prop": "hold", "carry": func(x, y, yaw): carry_pan(S, x, y, yaw, false)},
		{"id": "put", "w": 0.8, "f": func(u): mv.call(u, C_KET, N, hk, stand, false)},
	]


static func cook_state() -> Dictionary:
	if not posted(0):
		return {"stand": 0.0, "well": 2, "ledge": [], "stir": 0.0}
	var st := s_cook([])
	var on := func(id: String) -> float: return at_step(st, id)
	var well := 1
	if on.call("outw") > 0.0:
		well = 0
	if on.call("inw") >= 1.0:
		well = 2
	var ledge: Array = []
	if on.call("ledge") >= 1.0 and on.call("inw") <= 0.0:
		ledge.append([LEDGE0, true])
	if on.call("outw") >= 1.0 and on.call("takee") <= 0.0:
		ledge.append([LEDGE1, false])
	var stand := -1.0
	if on.call("lift") <= 0.0:
		stand = on.call("fill")
	elif on.call("put") >= 1.0:
		stand = 0.0
	# residents empty the pan between two swaps
	return {"stand": stand, "well": well, "ledge": ledge, "stir": TAU * 3.0 * on.call("stir")}


static func t6() -> float:
	return fposmod(WPH * WS, 6.0)


static func server(S: Array) -> void:
	var t := t6()
	var pan := Vector3(CNT_X, 8.14, 1.06)
	var hold := Vector3(9.76, 8.36, 1.18)      # plate in the left hand
	var give := Vector3(9.93, 8.3, 1.12)
	var pile := Vector3(9.82, 8.56, 1.02)
	var plate := pile
	if t < 1.0:
		plate = pile.lerp(hold, ss(0.4, 1.0, t))
	elif t < 3.4:
		plate = hold
	elif t < 4.6:
		plate = hold.lerp(give, ss(3.4, 4.2, t))
	else:
		plate = give.lerp(pile, ss(4.7, 5.8, t))
	var dip := ss(1.0, 1.4, t) - ss(1.9, 2.4, t)
	var tip := (pan + Vector3(0, 0, 0.14)).lerp(pan, dip).lerp(hold + Vector3(0, 0, 0.1), ss(2.1, 2.6, t) - ss(3.0, 3.6, t))
	var hand := tip + Vector3(-0.07, 0.0, 0.2)
	person(S, SERVE.x, SERVE.y, 0.0, LOOK_SERVE, p_reach(SERVE.x, SERVE.y, 0.0, hand, plate, 0.0, 0.5 + 0.5 * (ss(3.4, 4.2, t) - ss(4.7, 5.5, t))))
	var g := M.part(S, 1, 0.1)
	rod(g, hand, tip, 0.035, SS.lightened(0.2))
	cz(g, tip.x, tip.y, tip.z - 0.04, tip.z + 0.03, 0.07, STEW if t > 1.6 and t < 2.9 else SS_D, 8)
	if t > 0.4 and t < 4.6:
		cz(g, plate.x, plate.y, plate.z, plate.z + 0.03, 0.13, CWHITE, 10)
		if t > 2.8:
			cz(g, plate.x, plate.y, plate.z + 0.03, plate.z + 0.07, 0.07, STEW, 8)


static func plate_pile(S: Array) -> void:
	if BSTAGE < 4 or LSTATE == "idle":
		return
	var pt := M.part(S, 1)
	for k in 4:
		cz(pt, 9.82, 8.56, 0.94 + 0.022 * k, 0.957 + 0.022 * k, 0.13, CWHITE if k % 2 else STEEL_L, 10)


static func s_wash(S: Array) -> Array:
	var y := WASH_Y
	var hold := func(x: float, d := 0.1) -> Array: return [Vector3(x - d, y + 0.13, 0.98), Vector3(x + d, y + 0.13, 0.98)]
	var P := func(p: Vector2, l: Vector3, r: Vector3, lean := 0.5) -> void: person(S, p.x, p.y, N, LOOK_WASH, p_reach(p.x, p.y, N, l, r, 0.0, lean))
	var bar := func(u, down: bool) -> void:
		var hd := ss(0.2, 0.8, u) if down else 1.0 - ss(0.2, 0.8, u)
		var z := lerpf(1.62, 0.9, hd) + 0.1
		P.call(W_M, Vector3(7.2, y + 0.2, z), Vector3(7.4, y + 0.2, z), 0.2)
	return [
		{"id": "load", "w": 2.8, "f": func(u):   # plates from the belt end into the basket, one after another
			var v := fposmod(u * 3.0, 1.0)
			var q := Vector3(6.12, y + 0.06, 1.0).lerp(Vector3(6.66, y + 0.02, 1.12), ss(0.2, 0.6, v) - ss(0.7, 1.0, v))
			P.call(Vector2(6.42, 11.8), q, Vector3(6.72, y + 0.13, 0.98))
			if v > 0.15 and v < 0.65 and not PROBE and not REC_ONLY:
				cyh(M.part(S, 1, 0.1), q + Vector3(0.0, -0.02, 0.02), q + Vector3(0.006, -0.02, 0.02), 0.14, Color8(224, 196, 150), 12)},
		{"id": "spray", "w": 2.6, "f": func(u):
			var o: float = 0.07 * sin(TAU * 3.0 * u)
			var hd := Vector3(6.72 + o, y + 0.02, 1.4)
			P.call(Vector2(6.62, 11.8), Vector3(6.55, y + 0.13, 0.98), hd)
			if not PROBE and not REC_ONLY:
				var g := M.part(S, 1, 0.2)
				rod(g, Vector3(6.72, y - 0.05, 1.8), hd, 0.05, HAZ_K)
				for k in 7:
					var v := fposmod(u * 20.0 + k * 0.31, 1.0)
					dot(g, hd.x + (k - 3) * 0.02 * v, hd.y + 0.01, hd.z - 0.42 * v, Color8(190, 230, 250))},
		{"id": "push", "w": 1.2, "f": func(u):
			var x := lerpf(6.68, 7.3, ss(0.1, 0.95, u))
			var h: Array = hold.call(x)
			P.call(Vector2(lerpf(6.62, 7.3, ss(0.0, 1.0, u)), 11.8), h[0], h[1])},
		{"id": "down", "w": 0.8, "f": func(u): bar.call(u, true)},
		{"id": "wait", "w": 3.2, "f": func(u):   # wipes the clean table while it washes
			var o: float = 0.09 * sin(TAU * 3.0 * u)
			P.call(Vector2(7.62, 11.8), Vector3(7.62, y + 0.2, 0.92), Vector3(7.78 + o, y + 0.1, 0.92), 0.8)
			if not PROBE and not REC_ONLY:
				bx(M.part(S, 1, 0.1), 7.75 + o, 7.83 + o, y + 0.07, y + 0.12, 0.88, 0.91, HIVIS)},
		{"id": "up", "w": 0.8, "f": func(u): bar.call(u, false)},
		{"id": "pull", "w": 1.2, "f": func(u):
			var x := lerpf(7.3, 8.05, ss(0.1, 0.95, u))
			var h: Array = hold.call(x)
			P.call(Vector2(lerpf(7.4, 8.15, ss(0.0, 1.0, u)), 11.8), h[0], h[1])},
		{"id": "stack", "w": 2.8, "f": func(u):   # clean plates by the handful into the dispenser
			var v := fposmod(u * 2.0, 1.0)
			var q := Vector3(8.08, y + 0.02, 1.12).lerp(Vector3(8.72, y + 0.02, 1.2), ss(0.2, 0.6, v) - ss(0.72, 1.0, v))
			P.call(Vector2(8.4, 11.8), Vector3(8.12, y + 0.13, 0.98), q, 0.6)
			if v > 0.12 and v < 0.66 and not PROBE and not REC_ONLY:
				for k in 3:
					cz(M.part(S, 1, 0.1), q.x, q.y, q.z + 0.03 * k, q.z + 0.02 + 0.03 * k, 0.13, CWHITE, 10)},
		{"id": "home", "walk": [Vector2(8.15, 11.8), Vector2(8.0, 12.0), Vector2(6.8, 12.0), Vector2(6.62, 11.8)], "prop": "hold", "carry": func(x, yy, yaw):
			if not PROBE and not REC_ONLY:
				var a := face_k(yaw) * PI / 4.0
				_tray_b(M.part(S, 1, 0.05), x + cos(a) * 0.13, yy + sin(a) * 0.13)},
	]


static func _tray_b(pt: Dictionary, x: float, y: float) -> void:   # empty basket in the hands
	var c := Color8(60, 120, 190)
	bx(pt, x - 0.1, x + 0.1, y - 0.1, y + 0.1, 0.92, 0.95, c)
	for e in [[-0.1, 0.1, 0.09, 0.1], [-0.1, 0.1, -0.1, -0.09], [0.09, 0.1, -0.1, 0.1], [-0.1, -0.09, -0.1, 0.1]]:
		bx(pt, x + e[0], x + e[1], y + e[2], y + e[3], 0.95, 1.03, c)


static func wash_state() -> Dictionary:
	if not posted(2):
		return {"hood": 0.0, "basket": [6.68, 1.0, 7], "spray": false, "wash": false}
	var st := s_wash([])
	var on := func(id: String) -> float: return at_step(st, id)
	var x := lerpf(6.68, 7.3, ss(0.1, 0.95, on.call("push")))
	x = lerpf(x, 8.05, ss(0.1, 0.95, on.call("pull")))
	var plates := int(floorf(on.call("load") * 3.0 + 0.45)) * 3
	plates -= int(floorf(on.call("stack") * 2.0 + 0.85)) * 5 if on.call("stack") > 0.0 else 0
	var b: Array = [x, 1.0 - on.call("wait"), clampi(plates, 0, 9)]
	if on.call("home") > 0.0:
		b = []
	var sp: float = on.call("spray")
	var wa: float = on.call("wait")
	return {"hood": ss(0.2, 0.8, on.call("down")) - ss(0.2, 0.8, on.call("up")), "basket": b, "spray": sp > 0.0 and sp < 1.0, "wash": wa > 0.0 and wa < 1.0}


static func s_teach(S: Array) -> Array:
	var write := func(u, p: Vector2, i: int) -> void:
		var a: Array = LINES[i] if u < 0.5 else LINES[i + 1]
		var v := fposmod(u * 2.0, 1.0)
		var q := Vector3(lerpf(a[0], a[1], v), 0.2, a[2] + 0.06 * sin(TAU * 6.0 * v))
		person(S, p.x, p.y, N, LOOK_TEACH, p_reach(p.x, p.y, N, Vector3(p.x - 0.1, 0.36, 1.0), q, 0.0, 0.2))
	var wipe := func(u, p: Vector2, i: int) -> void:
		var a: Array = LINES[i]
		var q := Vector3(lerpf(a[0], a[1], 0.5 + 0.5 * sin(TAU * 2.0 * u - PI * 0.5)), 0.21, lerpf(2.15, 1.9, u))
		person(S, p.x, p.y, N, LOOK_TEACH, p_reach(p.x, p.y, N, Vector3(p.x - 0.1, 0.36, 1.0), q, 0.0, 0.2))
		if not PROBE and not REC_ONLY:
			bx(M.part(S, 1, 0.1), q.x - 0.03, q.x + 0.03, 0.19, 0.21, q.z - 0.05, q.z + 0.05, HIVIS)
	return [
		{"id": "w1", "w": 3.2, "f": func(u): write.call(u, T_1, 0)},
		{"id": "go", "walk": [T_1, T_2]},
		{"id": "w2", "w": 3.0, "f": func(u): write.call(u, T_2, 2)},
		{"id": "talk", "w": 3.2, "f": func(u): person(S, T_2.x, T_2.y, PI * 0.5, LOOK_TEACH, p_hands(2.4 + 0.8 * sin(TAU * 2.0 * u), -2.4, 2.4 + 1.4 * sin(TAU * 2.0 * u), 2.4, 2.4, 2.4 + 1.4 * cos(TAU * 2.0 * u)))},
		{"id": "ask", "w": 1.8, "f": func(u): person(S, T_2.x, T_2.y, PI * 0.5, LOOK_TEACH, p_hands(0.8, -2.8, 0.8, 3.0 + 2.4 * (ss(0.0, 0.3, u) - ss(0.75, 1.0, u)), 1.4, 1.4 + 3.6 * (ss(0.0, 0.3, u) - ss(0.75, 1.0, u))))},
		{"id": "x2", "w": 1.5, "f": func(u): wipe.call(u, T_2, 2)},
		{"id": "back", "walk": [T_2, T_1]},
		{"id": "x1", "w": 1.5, "f": func(u): wipe.call(u, T_1, 0)},
	]


static func ink() -> Array:
	if not posted(3):
		return [1.0, 1.0, 0.6, 0.0] if LSTATE != "idle" else [0.0, 0.0, 0.0, 0.0]
	var st := s_teach([])
	var a := at_step(st, "w1")
	var b := at_step(st, "w2")
	var x2 := at_step(st, "x2")
	var x1 := at_step(st, "x1")
	return [clampf(a * 2.0, 0, 1) * (1.0 - ss(0.0, 0.6, x1)), clampf(a * 2.0 - 1.0, 0, 1) * (1.0 - ss(0.4, 1.0, x1)),
		clampf(b * 2.0, 0, 1) * (1.0 - ss(0.0, 0.6, x2)), clampf(b * 2.0 - 1.0, 0, 1) * (1.0 - ss(0.4, 1.0, x2))]


static func stewards(S: Array) -> void:
	if BSTAGE < 4 or LSTATE in ["nocrew", "idle"]:
		return
	var loops := [func(Sx): route(Sx, LOOK_COOK, s_cook(Sx), WPH * WS, WS), func(Sx): server(Sx), func(Sx): route(Sx, LOOK_WASH, s_wash(Sx), WPH * WS, WS), func(Sx): route(Sx, LOOK_TEACH, s_teach(Sx), WPH * WS, WS)]
	if GAME:
		game_crew(S, loops, [
			func(Sx): person(Sx, C_KET.x, C_KET.y, PI * 0.25, LOOK_COOK, {}), func(Sx): person(Sx, SERVE.x, SERVE.y, 0.0, LOOK_SERVE, {}),
			func(Sx): person(Sx, W_M.x, W_M.y, PI * 0.25, LOOK_WASH, {}), func(Sx): person(Sx, 7.85, 0.6, PI * 0.5, LOOK_TEACH, {})])
		return
	match LSTATE:
		"work":
			for l in loops:
				(l as Callable).call(S)
		"power":
			torch(S, Vector3(8.98, 9.07, 1.2), Vector3(8.95, 8.75, 1.1), 3.4, func(Sx): person(Sx, C_KET.x, C_KET.y, N, LOOK_COOK, p_hands(2.6, -1.0, 3.0, 3.0, 1.0, 3.0, 0.0, 0.3)))
			torch(S, Vector3(9.74, 8.34, 1.2), Vector3(10.4, 8.4, 0.05), 5.0, func(Sx): person(Sx, SERVE.x, SERVE.y, 0.0, LOOK_SERVE, p_hands(3.0, -1.4, 3.2, 3.0, 1.4, 3.2)))
			torch(S, Vector3(11.4, 12.44, 1.2), Vector3(11.95, 12.55, 0.05), 5.0, func(Sx): person(Sx, 11.3, 12.4, 0.0, LOOK_WASH, p_hands(3.4, -1.0, 3.0, 3.4, 1.0, 3.4)))
			torch(S, Vector3(11.1, 4.5, 1.1), Vector3(11.2, 5.0, 0.05), 5.0, func(Sx): person(Sx, 11.2, 4.4, PI * 0.5, LOOK_TEACH, p_hands(0.8, -2.8, 0.8, 3.0, 1.2, 2.6)))
		"damaged":
			person(S, 7.0, 8.45, N, LOOK_COOK, p_hands(3.4, -1.0, 2.8, 3.8, 0.8, 3.2, 0.1, 0.5))
			spray(S, 7.0, 8.3, 1.3, Color8(236, 240, 240), 0.1, -0.6)
			person(S, 9.0, 9.9, PI, LOOK_SERVE, p_hands(1.0, -3.0, 0.8, 0.9, 1.7, 7.4, 0.0, 0.0, "radio"))
			person(S, 14.5, 9.6, 0.0, LOOK_WASH, p_hands(3.6, -1.0, 0.4, 3.8, 1.0, 0.6 + 0.5 * sin(TAU * PH * 3.0), 0.6, 0.9))
			person(S, 11.2, 4.6, PI * 0.5, LOOK_TEACH, p_hands(1.2, -3.6, 5.0 + sin(TAU * PH * 3.0), 1.0, 3.6, 5.4 + sin(TAU * PH * 3.0)))


# ------------------------------------------------------------------ example residents (design sheet only)
const SLOT_Y := [7.7, 8.3, 8.9, 9.5, 10.1]
const QX := 10.19
const RAIL_X := 10.03


static func my_tray(pt: Dictionary, x: float, y: float, z: float, n: int) -> void:   # n = how much is on it, 0..4
	bx(pt, x - 0.045, x + 0.045, y - 0.055, y + 0.055, z, z + 0.03, TRAYC)
	if n >= 1:
		cz(pt, x, y - 0.012, z + 0.03, z + 0.055, 0.12, CWHITE, 10)
		bx(pt, x - 0.015, x + 0.015, y - 0.03, y - 0.005, z + 0.055, z + 0.09, STEW)
	if n >= 2:
		bx(pt, x - 0.015, x + 0.015, y - 0.005, y + 0.012, z + 0.055, z + 0.08, PEAS)
	if n >= 3:
		cz(pt, x + 0.025, y + 0.04, z + 0.03, z + 0.08, 0.05, Color8(206, 142, 66), 7)
	if n >= 4:
		cz(pt, x - 0.025, y + 0.04, z + 0.03, z + 0.13, 0.045, Color8(44, 92, 170), 6)


## One resident of the unbroken stream, tt seconds after leaving the washrooms: queue, five stops at the counter, a seat,
## the tray hatch, and out again. One starts every 6 s; three looks and three seats take turns, so the 18 s loop closes.
static func stream_one(S: Array, tt: float, id: int) -> void:
	var st: Dictionary = RES[id]
	var pt := M.part(S, 1, 0.04)
	var stroll := func(pts: Array, a: float, b: float, n: int) -> void:
		var q := along(pts, clampf((tt - a) / (b - a), 0.0, 1.0))
		var p: Vector2 = q.p
		person(S, p.x, p.y, float(q.yaw), st, p_walk(float(q.d) / STRIDE, "hold" if n >= 0 else ""))
		if n >= 0:
			var an := face_k(float(q.yaw)) * PI / 4.0
			my_tray(pt, p.x + cos(an) * 0.1, p.y + sin(an) * 0.1, 0.98, n)
	if tt < 25.75:   # arrives when the one before has moved on
		stroll.call([Vector2(10.85, -0.9), Vector2(10.85, 6.9), Vector2(QX, 7.7)], 0.0, 25.75, -1)
		return
	if tt < 54.0:
		var i := int((tt - 24.0) / 6.0)
		var t := tt - 24.0 - 6.0 * i
		var y: float = SLOT_Y[i]
		if i > 0 and t < 1.75:
			var v := t / 1.75
			y = lerpf(SLOT_Y[i - 1], SLOT_Y[i], v)
			person(S, QX, y, PI * 0.5, st, p_walk((y - 7.7) * 4.0 / STRIDE))
			my_tray(pt, RAIL_X, y, 0.88, i - 1)
			return
		if i == 0:   # takes a tray from the stack and sets it on the rail
			var k := ss(2.6, 4.2, t)
			var q := Vector3(10.04, 7.43, 0.95).lerp(Vector3(RAIL_X, 7.7, 0.88), k)
			person(S, QX, y, PI, st, p_reach(QX, y, PI, q + Vector3(0.04, 0.05, 0.05), q + Vector3(0.04, -0.05, 0.05), 0.0, 0.5) if t > 2.0 else {})
			if k > 0.0:
				my_tray(pt, q.x, q.y, q.z, 0)
			return
		var get := ss(3.0, 4.0, t) - ss(4.6, 5.4, t)
		var goods := Vector3(9.93, y, 1.12)
		person(S, QX, y, PI, st, p_reach(QX, y, PI, Vector3(RAIL_X + 0.04, y + 0.05, 0.93), Vector3(RAIL_X + 0.04, y - 0.05, 0.93).lerp(goods, get), 0.0, 0.3 + 0.7 * get))
		my_tray(pt, RAIL_X, y, 0.88, i if t > 4.6 else i - 1)
		return
	var cx: float = TAB_X[0]
	var cy: float = TAB_Y[4]
	var s := seat_at(cx, cy, 1 + id, true)
	var inp := [Vector2(QX, 10.1), Vector2(10.85, 10.75), Vector2(11.9, cy + 0.5), Vector2(s.x, cy + 0.5), Vector2(s.x, s.y + 0.05)]
	var arr := 54.0 + route_m(inp) / 1.4
	if tt < arr:
		stroll.call(inp, 54.0, arr, 4)
		return
	var outp := [Vector2(s.x, s.y + 0.05), Vector2(s.x, cy + 0.5), Vector2(11.6, cy + 0.62), Vector2(10.2, 12.87)]
	var dep := 78.0 - route_m(outp) / 1.4
	if tt < dep:
		seated(S, s, true, st, (tt - arr) / 3.0)
		meal(pt, s.x, cy + 0.05, 0.75, (tt - arr) / (dep - arr), id)
		return
	if tt < 78.0:
		stroll.call(outp, dep, 78.0, 1)
		return
	if tt < 80.0:
		var k := ss(0.1, 0.9, (tt - 78.0) / 2.0)
		var q := Vector3(10.1, 12.87, 0.98).lerp(Vector3(9.95, 12.87, 0.86), k)
		person(S, 10.2, 12.87, PI, st, p_reach(10.2, 12.87, PI, q + Vector3(0.04, 0.05, 0.05), q + Vector3(0.04, -0.05, 0.05), 0.0, 0.7 * k))
		_dirty_tray(pt, q.x, q.y, q.z)
		return
	stroll.call([Vector2(10.2, 12.87), Vector2(11.4, 11.9), Vector2(11.4, -0.9)], 80.0, 122.0, -1)


## Seated at a table and eating: the right hand goes to the mouth and back once per beat.
static func seated(S: Array, p: Vector2, south: bool, st: Dictionary, beat: float) -> void:
	var u := fposmod(beat, 1.0)
	var k := ss(0.25, 0.45, u) - ss(0.6, 0.8, u)
	person(S, p.x, p.y, N if south else PI * 0.5, st, p_hands(3.0, -1.3, 1.4, lerpf(3.2, 2.0, k), lerpf(1.4, 0.4, k), lerpf(1.4, 5.4, k), 0.95, 0.4))


static func residents(S: Array) -> void:
	if not RESIDENTS or GAME or BSTAGE < 4:
		return
	if LSTATE == "nocrew":
		for i in 6:
			person(S, QX + (0.55 if i == 5 else 0.0), 7.7 + 0.42 * mini(i, 4), PI, RES[i], {} if i % 2 else p_hands(1.4, -1.2, 1.6, 1.4, 1.2, 1.6))
		return
	if LSTATE != "work":
		return
	var now := WPH * WS
	for k in 21:
		var tt := k * 6.0 + fposmod(now, 6.0)
		if tt < 122.0:
			stream_one(S, tt, posmod(k - int(floorf(now / 6.0)), 3))
	# 40 more at the tables
	var pt := M.part(S, 1, 0.04)
	var n := 0
	for c in 5:
		for r in 6:
			for s in 10:
				var h := (c * 37 + r * 61 + s * 23 + c * r * 7) % 29
				if h >= 4 or (c == 0 and r == 4 and s >= 5):
					continue
				var p := seat_at(TAB_X[c], TAB_Y[r], s % 5, s >= 5)
				seated(S, p, s >= 5, RES[(c + r * 2 + s) % 6], WPH * (6.0 if h % 2 else 5.0) + h * 0.27)
				meal(pt, p.x, TAB_Y[r] + (0.05 if s >= 5 else -0.05), 0.75, 0.2, h)
				n += 1
	# the class: writing; hands go up when the teacher asks
	var st := s_teach([])
	var ask := ss(0.5, 0.65, at_step(st, "talk")) - ss(0.65, 0.95, at_step(st, "ask"))
	for i in 5:
		for j in 3:
			for d in 2:
				var q := i * 6 + j * 2 + d
				if q in [5, 17, 22, 28]:
					continue
				var x: float = DESK_X[i] + (-0.09 if d == 0 else 0.09)
				var up := ask if q in [3, 8, 15, 20, 26] else 0.0
				var po := p_hands(3.0, -1.2, 2.6, lerpf(3.0 + 0.4 * sin(TAU * (WPH * 24.0 + q * 0.3)), 0.8, up), lerpf(1.0, 2.6, up), lerpf(2.6, 13.6, up), 0.0, 0.5 * (1.0 - up))
				po["sit"] = true
				Folk.folk(S, x, DESK_Y[j] + 0.18, N, Folk.who(q * 5 + j, true), po, 0.14)
	# the play corner: two build with blocks on the mat, one watches from the play house
	for q in [[18.5, 4.24, N, 3], [18.02, 3.99, 0.0, 12]]:
		var lift := 0.5 + 0.5 * sin(TAU * (WPH * 5.0 + q[3] * 0.21))
		var po := p_hands(2.6, -1.2, 0.8 + 0.6 * lift, 3.0, 0.9, 0.8 + 2.4 * lift, 0.0, 0.7)
		po["sit"] = true
		po["floor"] = true
		Folk.folk(S, q[0], q[1], q[2], Folk.who(q[3], true), po, 0.05)
	Folk.folk(S, 17.8, 3.84, PI * 0.25, Folk.who(20, true), p_hands(0.8, -2.8, 0.8 + 0.3 * sin(TAU * WPH * 4.0), 0.9, 2.6, 0.9), 0.05)
	# hall: table tennis, chess, pool, readers, the film
	for m in 2:
		var x: float = TTX[m]
		var u := fposmod(WPH * 15.0 + 0.3 * m, 1.0)          # one rally there and back every 1.2 s
		var go := u * 2.0 if u < 0.5 else 2.0 - u * 2.0
		var leg := fposmod(u * 2.0, 1.0)
		var bz := 1.05 + 0.18 * sin(PI * leg) if leg < 0.7 else 0.8 + 0.25 * (leg - 0.7) / 0.3
		var by := TTY + 0.1 * sin(TAU * (WPH * 3.0 + m * 0.4))
		cz(M.part(S, 1, 0.3), x + lerpf(-0.36, 0.36, go), by, bz, bz + 0.09, 0.06, CWHITE, 6)
		for d in [-1.0, 1.0]:
			var hit: float = ss(0.75, 1.0, go if d > 0.0 else 1.0 - go)
			var px: float = x + d * 0.48
			var yaw: float = PI if d > 0.0 else 0.0
			var hand := Vector3(px - d * (0.06 + 0.05 * hit), by * 0.6 + TTY * 0.4, 0.95 + 0.15 * hit)
			person(S, px, TTY + 0.04 * d, yaw, RES[m * 2 + (0 if d > 0.0 else 1)], p_reach(px, TTY + 0.04 * d, yaw, hand if d > 0.0 else Vector3(px + 0.03, TTY - 0.12, 1.0), hand if d < 0.0 else Vector3(px - 0.03, TTY + 0.12, 1.0), 0.25, 0.5))
			cyh(M.part(S, 1, 0.1), hand + Vector3(-0.004 - d * 0.02, 0, 0.06), hand + Vector3(0.004 - d * 0.02, 0, 0.06), 0.09, RED, 8)
	var cue := sin(TAU * WPH * 6.0)
	person(S, 15.86, 2.9, N, RES[3], p_reach(15.86, 2.9, N, Vector3(15.84, 2.72, 0.92), Vector3(15.92, 2.94 + 0.03 * cue, 1.05), 0.1, 1.6))
	rod(M.part(S, 1, 0.1), Vector3(15.93, 3.05 + 0.03 * cue, 1.1), Vector3(15.82, 2.6 + 0.03 * cue, 0.9), 0.035, WOOD)
	person(S, 16.45, 2.6, PI, RES[5], p_hands(1.6, -0.6, 3.0, 1.6, 0.6, 2.2))
	for q in [[14.95, 0.98, PI * 0.5, 0], [14.95, 1.42, N, 4], [15.75, 1.42, N, 2], [15.75, 0.98, PI * 0.5, 3]]:
		var k := ss(0.4, 0.5, fposmod(WPH * 3.0 + q[3] * 0.25, 1.0)) - ss(0.6, 0.7, fposmod(WPH * 3.0 + q[3] * 0.25, 1.0))
		person(S, q[0], q[1], q[2], RES[q[3]], p_hands(2.0, -1.2, 1.2, 2.0 + 2.4 * k, 1.0 - 0.6 * k, 1.4 + 0.8 * k, 0.95, 0.5 * k))
	for q in [[12.45, 2.0, 1], [12.7, 2.0, 5], [13.5, 2.0, 0]]:
		person(S, q[0], q[1], N, RES[q[2]], p_hands(2.6, -0.9, 2.4, 2.6, 0.9, 2.4 + 0.3 * sin(TAU * WPH * 3.0 + q[2]), 0.95, 0.0, "tablet"))
	for k in 9:
		var r := 0 if k < 4 else 1
		person(S, 17.25 + 0.28 * ([1, 3, 4, 6, 0, 2, 3, 5, 7][k]), 1.74 + 0.5 * r, N, RES[(k * 5 + 1) % 6], p_hands(1.6, -1.2, 0.6, 1.6, 1.2, 0.6 + 0.3 * sin(TAU * WPH * 6.0 + k), 0.95))


# ------------------------------------------------------------------ the hall
static func _hall_life(S: Array) -> void:
	wall_services(S, [[10, 12]], [[7, 9]], false)
	var marks: Array = [[5.62, 9.74, 7.3, 10.8], [5.62, 9.74, 10.9, 13.65], [3.7, 5.4, 9.4, 12.6], [6.15, 10.45, 0.45, 4.75], [12.0, 16.7, 0.45, 4.9], [16.9, 19.85, 0.45, 4.9]]
	for c in 5:
		marks.append([TAB_X[c] - TW, TAB_X[c] + TW, 7.75, 13.45])
	site(S, marks)
	if BSTAGE == 2:   # bases and drains of the fixed kitchen machines, rails of the counter, furniture still on pallets
		var g := M.part(S, 1)
		for e in [[5.85, 7.45, 7.5, 7.9], [7.7, 8.2, 8.7, 9.0], [8.5, 9.0, 8.7, 9.0], [5.7, 5.95, 7.96, 9.2], [9.76, 9.95, 7.55, 11.0], [7.07, 7.53, 11.28, 11.62], [3.75, 5.36, 9.47, 9.75], [3.75, 5.36, 10.5, 10.8], [11.73, 11.97, 8.3, 10.4]]:
			bx(g, e[0], e[1], e[2], e[3], 0.0, 0.12, STEEL_D)
		for e in [[6.2, 9.4, 9.3], [6.2, 9.4, 12.2]]:
			bx(g, e[0], e[1], e[2], e[2] + 0.08, 0.0, 0.02, SS_D)
		for i in 5:
			var px := 12.8 + 1.3 * i
			bx(g, px - 0.3, px + 0.3, 9.85, 10.35, 0.0, 0.14, PALLET)
			for k in 4:
				bx(g, px - 0.28, px + 0.28, 9.87, 10.33, 0.16 + 0.16 * k, 0.28 + 0.16 * k, WOOD if i % 2 else CHAIR)
	pads(S, [C_KET, C_CNT, SERVE, W_M, W_B, Vector2(6.62, 11.8)], Color8(64, 74, 80))
	var co := cook_state()
	var wa := wash_state()
	for part in [["serving counter", func(Sx):
				counter(Sx, co.well, 0.65, co.ledge)
				plate_pile(Sx)],
			["kitchen", func(Sx):
				kitchen(Sx, co.stir)
				if BSTAGE >= 4 and co.stand >= 0.0 and LSTATE != "idle":
					_pan(M.part(Sx, 1), 9.17, 8.88, 0.9, STEW, 0.8 * co.stand)],
			["wash-up", func(Sx): wash_line(Sx, wa.hood, wa.basket if BSTAGE >= 4 and LSTATE != "idle" else [], wa.spray, wa.wash)],
			["classroom", func(Sx): classroom(Sx, ink())], ["recreation hall", hall],
			["tables", func(Sx):
				for c in 5:
					for r in 6:
						if LSTATE == "damaged" and c in [2, 3] and r in [2, 3]:
							continue
						table(Sx, TAB_X[c], TAB_Y[r], LSTATE == "idle")],
			["salad bar", func(Sx): salad_bar(Sx, 11.85, 8.3, 10.4)], ["kitchen floor", kitchen_floor], ["stores", stores], ["plants", func(Sx):
				planter(Sx, 12.3, 14.6, 7.32)
				planter(Sx, 15.4, 17.7, 7.32)
				planter(Sx, 18.3, 19.3, 7.32)
				planter(Sx, 12.2, 14.2, 4.85)
				planter(Sx, 14.8, 16.6, 4.85)],
			["Workers", stewards], ["residents", residents]]:
		REC_SRC = part[0]
		(part[1] as Callable).call(S)
	REC_SRC = ""
	if LSTATE == "idle":
		night(S)
	else:
		beacons(S, BEAC)
	_state(S)
	_labels_life()


## Night is not a stop: no board over the lift; the lamps burn low and warm, the exit lights stay on.
static func night(S: Array) -> void:
	var pt := M.part(S, 1)
	for p in BEAC:
		rod(pt, Vector3(p.x, p.y, 0.0), Vector3(p.x, p.y, 2.9), 0.08, STEEL_D)
		cz(pt, p.x, p.y, 2.9, 3.5, 0.28, Color8(255, 214, 140), 8)
		cz(pt, p.x, p.y, 3.5, 3.65, 0.32, STEEL_D, 8)
		glow(pt, Vector3(p.x, p.y, 3.2), 2.6, Color(1.0, 0.8, 0.45, 0.35))
		glow(pt, Vector3(p.x, p.y, 0.05), 5.0, Color(1.0, 0.8, 0.45, 0.22))
		BRIGHT.append([p.x, p.y, 1.0, 62.0])
	cz(pt, 11.2, 12.2, 0.0, 0.35, 0.3, HIVIS, 12)      # mop bucket on the clean floor
	rod(pt, Vector3(11.2, 12.2, 0.3), Vector3(11.3, 12.15, 1.7), 0.05, WOOD)
	bx(pt, 11.55, 11.75, 11.6, 11.64, 0.0, 0.75, HIVIS)


static func _state(S: Array) -> void:
	match LSTATE:
		"nocrew":
			empty_posts(S, POSTN)
		"damaged":
			scorch(S, 6.7, 8.1, 3.0)
			var room := Rect2(5.7, 7.38, 4.04, 3.38)      # the light of the fire stays inside the kitchen walls
			fire(S, 6.3, 7.75, 1.0, 1.4, room)
			fire(S, 6.9, 7.75, 1.0, 1.2, room)
			fire(S, 7.2, 8.0, 0.0, 0.8, room)
			smoke(S, 6.6, 7.7, 3.0)
			puddle(S, 8.5, 9.4, 1.2, 0.4, Color(0.8, 0.4, 0.15, 0.7))
			scorch(S, 16.1, 10.6, 4.0)
			var pt := M.part(S, 1)
			# a lattice of the ceiling with its lamps lies across four tables
			for d in [-0.12, 0.12]:
				beam(pt, Vector3(14.9, 9.7 + d, 0.2), Vector3(17.6, 11.3 + d, 0.9), 0.1, 0.1, STEEL_L)
				beam(pt, Vector3(14.9, 9.7 + d, 0.75), Vector3(17.6, 11.3 + d, 1.45), 0.1, 0.1, STEEL_L)
			for i in 10:
				var a := Vector3(14.9, 9.7, 0.2).lerp(Vector3(17.6, 11.3, 0.9), i / 9.0)
				rod(pt, a + Vector3(0, -0.12, 0), a + Vector3(0.12, 0.12, 0.55), 0.05, STEEL)
				rod(pt, a + Vector3(0, 0.12, 0), a + Vector3(0.12, 0.12, 0.55), 0.05, STEEL)
			for i in 3:
				bx(pt, 15.3 + 0.8 * i, 15.6 + 0.8 * i, 10.1 + 0.45 * i, 10.2 + 0.45 * i, 0.1, 0.3, CWHITE)
			for i in 26:   # overturned chairs, table halves, broken plaster
				var x := 15.0 + 2.3 * fposmod(i * 0.618, 1.0)
				var y := 9.7 + 1.8 * fposmod(i * 0.377, 1.0)
				if i % 3 == 0:
					bx(pt, x, x + 0.11, y, y + 0.02, 0.0, 0.42, CHAIR)
					bx(pt, x, x + 0.11, y, y + 0.1, 0.0, 0.05, CHAIR.darkened(0.1))
				else:
					bx(pt, x, x + 0.1 + 0.03 * (i % 4), y, y + 0.09, 0.0, 0.1 + 0.05 * (i % 3), Color8(150, 146, 136))
			for e in [[15.0, 10.5], [16.8, 9.95]]:
				pg(pt, [Vector3(e[0], e[1], 0.02), Vector3(e[0] + 0.8, e[1] + 0.1, 0.02), Vector3(e[0] + 0.8, e[1] - 0.05, 0.75), Vector3(e[0], e[1] - 0.15, 0.75)], WOOD, Vector3(0, 1, 0))


static func _labels_life() -> void:
	if BSTAGE < 4:
		return
	mark(1, 11.0, -0.2, 5.0, "WASHROOMS")
	mark(2, 7.2, 0.3, 3.4, "CLASSROOM, 30 PLACES")
	mark(3, 13.4, 0.4, 3.4, "LIBRARY")
	mark(4, 15.4, 1.0, 2.6, "CHESS TABLES")
	mark(5, 18.3, 0.3, 4.0, "SCREEN AND SEATS")
	mark(6, 14.0, 3.6, 2.6, "TABLE TENNIS (2)")
	mark(7, 16.4, 2.4, 2.4, "POOL TABLE")
	mark(8, 19.2, 3.5, 2.6, "PLAY CORNER")
	mark(9, 6.6, 7.5, 4.0, "RANGE UNDER ITS HOOD")
	mark(10, 8.35, 8.7, 2.9, "TWO TILTING KETTLES")
	mark(11, 5.8, 9.1, 3.0, "BAKING OVENS (3)")
	mark(12, 9.9, 8.0, 3.0, "SERVING COUNTER AND TRAY RAIL")
	mark(13, 10.0, 12.9, 3.0, "TRAY HATCH")
	mark(14, 7.3, 11.4, 3.2, "WASH-UP: HOOD MACHINE")
	mark(15, 4.5, 9.6, 3.2, "DRY STORE")
	mark(16, 4.5, 12.3, 3.0, "REFRIGERATORS (3)")
	mark(17, 0.9, 12.8, 2.4, "SPARE CHAIRS AND TABLES")
	mark(18, 15.45, 8.05, 2.8, "30 TABLES FOR TEN = 300 SEATS")
	mark(19, -0.6, 8.0, 3.0, "FOOD FROM THE FARM FLOORS")
	mark(20, 11.85, 9.3, 2.6, "SALAD AND BREAD BAR")
